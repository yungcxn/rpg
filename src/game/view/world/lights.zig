//! the frame's lights: lantern, lamps, windows, Glowy's lamp, flares, shots, cable, eyes, glows

const std = @import("std");
const scene = @import("../scene.zig");
const overworld = @import("../../world/overworld.zig");
const Game = @import("../../Game.zig");
const View = @import("../../View.zig");
const world_lantern = @import("../../systems/world/lantern.zig");
const vampire_change = @import("../../systems/forms/vampire_change.zig");
const leopard = @import("../../systems/forms/leopard.zig");
const particles = @import("../../systems/fx/particles.zig");
const zaps = @import("../fight/zaps.zig");
const lighting = @import("../../world/lighting.zig");
const catalog = @import("../../items/catalog.zig");
const ambience = @import("../../audio/ambience.zig");
const tripod = @import("../mobs/tripod.zig");
const view_mobs = @import("../mobs.zig");
const player = @import("../player.zig");
const night = @import("night.zig");
const Uses = @import("../../systems/world/Uses.zig");
const art_ground = @import("../../art/ground.zig");
const engine = @import("engine");
const Shots = @import("../../systems/fight/Shots.zig");
const Glowy = @import("../../systems/weapons/Glowy.zig");
const overworld_types = @import("../../world/overworld/types.zig");
const player_look = @import("../../player/look.zig");

const ShotLight = struct { radius: f32, color: u32 };
const shot_lights = std.EnumArray(Shots.Kind, ShotLight).init(.{
    .moon = .{ .radius = 18, .color = 0xc8e0ff },
    .mist_thin = .{ .radius = 0, .color = 0 },
    .mist = .{ .radius = 0, .color = 0 },
    .wake = .{ .radius = 0, .color = 0 },
    .inferno = .{ .radius = 30, .color = 0xffa040 },
    .fire_ball = .{ .radius = 16, .color = 0xff9038 },
    // its lamp flies with it (the lamp's light, below)
    .glowy = .{ .radius = 0, .color = 0 },
});

const glowy_light_radius = 44;
// a fire nova's or the inferno's ring lights the ground warm for its first ticks
const fire_flash_ticks = 6;
const fire_light_radius = 48;
const fire_color = 0xffa040;
const circle_light_radius = 40;
// a thunder strike lights the ground white blue for its flash
const strike_light_radius = 72;
const strike_color = 0xd8f0ff;
const glowy_color = 0xb0f0ff;

const arc_flash_ticks = 4;
const arc_light_radius = 26;
const arc_color = 0xd0f0ff;
const arc_height = 3;

const sunflower_head_height = 23;

// a burning flare's light breathes a little, each flare out of step with the others
const flare_flicker = 0.06;
const flare_rate = 0.23;
const flare_phase = 37;

fn arc_flash(tick: u32) ?f32 {
    for (1..arc_flash_ticks + 1) |k| if (ambience.cable_spark(tick -% @as(u32, @intCast(k)))) {
        const left: f32 = @floatFromInt(arc_flash_ticks + 1 - k);
        return arc_light_radius * left / arc_flash_ticks;
    };

    return null;
}

// the lights of one frame, dropping any past the room the frame has
const List = struct {
    out: []engine.layout.Light,
    n: usize = 0,

    fn add(l: *List, light: engine.layout.Light) void {
        if (l.n == l.out.len) return;
        l.out[l.n] = light;
        l.n += 1;
    }
};

pub fn lights(
    out: []engine.layout.Light,
    game: *const Game,
    look: View,
    cam: [2]f32,
    view: [2]f32,
) []engine.layout.Light {
    var lit: List = .{ .out = out };
    const me = player_look.sprite_at(&game.player, look.draw_t);
    const lantern = if (game.player.shape().lantern) game.inventory.light() else null;
    if (lantern) |held| {
        const ground = [2]f32{
            me.x + engine.layout.tile_px / 2,
            engine.cull.bottom(me) - foot_row,
        };
        const height = if (world_lantern.held(game, me)) |s|
            ground[1] - (s.y + world_lantern.flame_at[1])
        else
            engine.layout.tile_px;
        const color = lighting.by_night(held.color, game.hour());
        lit.add(.{
            .x = ground[0],
            .y = ground[1],
            .radius = held.radius,
            .color = color,
            .height = height,
        });
    }

    for (overworld.baked.lamps) |lamp| {
        if (!engine.cull.near(lamp[0], lamp[1], night.lamp_light_radius, cam, view)) continue;
        lit.add(.{
            .x = lamp[0],
            .y = lamp[1],
            .radius = night.lamp_light_radius,
            .color = lighting.by_night(night.lamp_color, game.hour()),
            .height = overworld_types.lamp_height,
        });
    }

    for (overworld.baked.houses) |house| for (house.windows) |win| {
        const radius: f32 = @floatFromInt(win.radius);
        const x = house.at[0] + @as(f32, @floatFromInt(win.light[0]));
        const y = house.at[1] + @as(f32, @floatFromInt(win.light[1]));
        const light_height: f32 = @floatFromInt(win.light[2]);
        if (!engine.cull.near_below(x, y, radius, light_height, cam, view)) continue;
        lit.add(.{
            .x = x,
            .y = y,
            .radius = radius,
            .color = lighting.by_night(night.window_color, game.hour()),
            .height = @floatFromInt(win.light[2]),
        });
    };

    if (game.ring.kind == .fire and game.ring.age < fire_flash_ticks) {
        lit.add(.{
            .x = game.ring.at[0],
            .y = game.ring.at[1],
            .radius = fire_light_radius,
            .color = fire_color,
        });
    }
    // the ring burns on: its glow fades in daylight as a lamp's does (at noon it dithered dots)
    if (game.fire_circle.on) {
        const f = game.player.feet_middle();
        const color = lighting.by_night(fire_color, game.hour());
        lit.add(.{ .x = f[0], .y = f[1], .radius = circle_light_radius, .color = color });
    }
    if (game.thunder.flash_left > 0) {
        lit.add(.{
            .x = game.thunder.flash_at[0],
            .y = game.thunder.flash_at[1],
            .radius = strike_light_radius,
            .color = strike_color,
        });
    }
    for (game.zaps.arcs.items) |a| if (zaps.light(a)) |light| lit.add(light);
    if (vampire_change.light(game, me)) |light| lit.add(light);
    if (leopard.light(game, me)) |light| lit.add(light);

    const flying = Glowy.thrown(game);
    if (game.player.weapon == .glowy or flying != null) {
        // the lamp flies with the thrown blade, lighting the ground under it (it scouts the dark)
        const held = [2]f32{ me.x + engine.layout.tile_px / 2, engine.cull.bottom(me) - foot_row };
        const at = if (flying) |i| [2]f32{
            game.shots.pos[i][0],
            game.shots.pos[i][1] + Shots.specs.get(.glowy).up,
        } else held;
        lit.add(.{
            .x = at[0],
            .y = at[1],
            .radius = glowy_light_radius,
            .color = lighting.by_night(glowy_color, game.hour()),
            .height = engine.layout.tile_px,
        });
    }

    for (game.uses.flares.items, 0..) |f, k| {
        const radius = Uses.flare_light.radius;
        if (f.left == 0 or !engine.cull.near(f.at[0], f.at[1], radius, cam, view)) continue;
        const t: f32 = @floatFromInt(game.tick + k * flare_phase);
        const flicker = 1 + flare_flicker * @sin(t * flare_rate) * @sin(t * flare_rate * 2.7);
        lit.add(.{
            .x = f.at[0],
            .y = f.at[1],
            .radius = radius * flicker,
            .color = lighting.by_night(Uses.flare_light.color, game.hour()),
            .height = Uses.flare_height,
        });
    }

    for (0..game.shots.n) |i| {
        const kind = game.shots.kind[i];
        if (shot_lights.get(kind).radius == 0) continue;
        const lift = Shots.specs.get(kind).up;
        const b = game.shots.pos[i];
        lit.add(.{
            .x = b[0],
            .y = b[1] + lift,
            .radius = shot_lights.get(kind).radius,
            .color = shot_lights.get(kind).color,
            .height = lift,
        });
    }

    if (arc_flash(game.tick)) |radius| for (overworld.baked.buzz) |b| {
        const end = [2]f32{ b[0] + particles.cable_end[0], b[1] + particles.cable_end[1] };
        if (!engine.cull.near(end[0], end[1], radius, cam, view)) continue;
        lit.add(.{
            .x = end[0],
            .y = end[1],
            .radius = radius,
            .color = arc_color,
            .height = arc_height,
        });
    };

    for (0..game.mobs.n) |i| {
        const mobs = &game.mobs;
        const awake = !game.statuses.is_stunned(.mob(i));
        if (mobs.kind[i] == .tripod and awake) {
            lit.n += tripod.lights(lit.out[lit.n..], mobs, i, game.hour());
        }
        lit.add(view_mobs.eye_light(game, i) orelse continue);
    }

    var flies: [night.max_fireflies][2]f32 = undefined;
    for (night.fireflies(game, look, &flies)) |fly| {
        lit.add(.{
            .x = fly[0] + night.firefly_glow_dy,
            .y = fly[1] + night.firefly_glow_dy + night.firefly_height,
            .radius = night.firefly_light_radius,
            .color = night.firefly_color,
            .height = night.firefly_height,
        });
    }

    for (overworld.baked.props) |prop| {
        if (prop.cell != art_ground.props.sunflower or !engine.cull.visible(
            prop,
            cam,
            view,
        )) continue;
        lit.add(.{
            .x = prop.x + engine.layout.tile_px / 2,
            .y = engine.cull.bottom(prop) - foot_row,
            .height = sunflower_head_height,
            .radius = lighting.sunflower_glow.radius,
            .color = lighting.by_night(lighting.sunflower_glow.color, game.hour()),
        });
    }

    return lit.out[0..lit.n];
}

test "lights: a burning flare lights its spot by night, none once burnt out" {
    var g = Game.init_plain();
    g.day_tick = 0;
    var buf: [engine.layout.max_lights]engine.layout.Light = undefined;
    const view = [2]f32{ 427, 180 };
    const cam = overworld.camera(scene.focus(&g, .{}), view);
    const without = lights(&buf, &g, .{}, cam, view).len;
    const at = g.player.feet_middle();
    g.uses.flares.items[2] = .{ .at = at, .left = 10 };
    const ls = lights(&buf, &g, .{}, cam, view);
    try std.testing.expectEqual(without + 1, ls.len);
    var found = false;
    for (ls) |l| if (l.x == at[0] and l.y == at[1]) {
        found = true;
        const r = Uses.flare_light.radius;
        try std.testing.expect(l.radius > r * 0.9 and l.radius < r * 1.1 and l.color != 0);
    };
    try std.testing.expect(found);
    g.uses.flares.items[2].left = 0;
    try std.testing.expectEqual(without, lights(&buf, &g, .{}, cam, view).len);
}

test "lights: the lantern only while held, first; only visible sunflowers" {
    var g = Game.init();
    var buf: [engine.layout.max_lights]engine.layout.Light = undefined;
    const view = [2]f32{ 427, 180 };
    const cam = overworld.camera(scene.focus(&g, .{}), view);
    const without = lights(&buf, &g, .{}, cam, view).len;
    _ = g.inventory.add(.lantern, 1);
    g.inventory.put_left(.lantern);
    const ls = lights(&buf, &g, .{}, cam, view);
    try std.testing.expectEqual(without + 1, ls.len);
    try std.testing.expectEqual(catalog.table.get(.lantern).light.?.radius, ls[0].radius);
    try std.testing.expect(ls.len >= 4);
    for (ls[1..]) |l| {
        const on_screen = l.x > cam[0] - engine.layout.tile_px and l.x < cam[0] + view[0] +
            engine.layout.tile_px;
        try std.testing.expect(on_screen);
    }
    g.inventory.cycle_held();
    try std.testing.expectEqual(without, lights(&buf, &g, .{}, cam, view).len);
}

test "lights: the fire circle glows by night, not at noon (it dithered dots on the ground)" {
    var buf: [engine.layout.max_lights]engine.layout.Light = undefined;
    const view = [2]f32{ 427, 180 };
    var colors: [2]u32 = @splat(0xdead);
    for ([_]f32{ 0, 12 }, &colors) |hour, *color| {
        var g = Game.init_plain();
        g.set_hour(hour);
        g.fire_circle.on = true;
        const cam = overworld.camera(scene.focus(&g, .{}), view);
        const at = g.player.feet_middle();
        for (lights(&buf, &g, .{}, cam, view)) |l| {
            const ring = l.x == at[0] and l.y == at[1] and l.radius == circle_light_radius;
            if (ring) color.* = l.color;
        }
    }
    try std.testing.expect(colors[0] != 0);
    try std.testing.expectEqual(@as(u32, 0), colors[1]);
}

test "lights: the cable's crackle flashes its end, shrinking, then goes out" {
    var t: u32 = 0;
    while (!ambience.cable_spark(t)) t += 1;
    try std.testing.expectEqual(null, arc_flash(t));
    try std.testing.expectEqual(@as(?f32, arc_light_radius), arc_flash(t + 1));
    try std.testing.expect(arc_flash(t + arc_flash_ticks).? < arc_light_radius / 2);
    try std.testing.expectEqual(null, arc_flash(t + arc_flash_ticks + 1));
}

test "lights: Glowy's lamp glows from the player at night, every shot in flight" {
    var g = Game.init();
    g.day_tick = 21 * lighting.ticks_per_hour;
    var buf: [engine.layout.max_lights]engine.layout.Light = undefined;
    const view = [2]f32{ 427, 180 };
    const cam = overworld.camera(scene.focus(&g, .{}), view);
    const without = lights(&buf, &g, .{}, cam, view).len;
    g.player.weapon = .glowy;
    g.shots.spawn(.fire_ball, .player, .{ 100, 100 }, .{ 1, 0 }, 10);
    const ls = lights(&buf, &g, .{}, cam, view);
    try std.testing.expectEqual(without + 2, ls.len);
    var lamp = false;
    for (ls) |l| lamp = lamp or (l.radius == glowy_light_radius and l.color != 0);
    try std.testing.expect(lamp);
}

const foot_row = 1;
