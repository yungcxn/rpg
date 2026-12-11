//! the lights of the frame: lantern, lamps, windows, Wren's lamp, flares, shots, cable, eyes, glows

const std = @import("std");
const art = @import("../../art/art.zig");
const scene = @import("../scene.zig");
const tile_px = art.tile_px;
const overworld = @import("../../world/overworld.zig");
const Game = @import("../../Game.zig");
const View = @import("../View.zig");
const Lantern = @import("../../Game/forms/Lantern.zig");
const VampireChange = @import("../../Game/forms/VampireChange.zig");
const Leopard = @import("../../Game/forms/Leopard.zig");
const zaps = @import("../fight/zaps.zig");
const lighting = @import("../../world/lighting.zig");
const items = @import("../../player/items.zig");
const ambience = @import("../../audio/ambience.zig");
const tripod = @import("../mobs/tripod.zig");
const cull = @import("engine").cull;
const mob = @import("../mobs.zig");
const hud = @import("../ui/hud.zig");
const player = @import("../player.zig");
const night = @import("night.zig");
const Uses = @import("../../Game/world/Uses.zig");

const ShotLight = struct { radius: f32, color: u32 };
const shot_lights = std.EnumArray(Game.Shots.Kind, ShotLight).init(.{
    .moon = .{ .radius = 18, .color = 0xc8e0ff },
    .mist_thin = .{ .radius = 0, .color = 0 },
    .mist = .{ .radius = 0, .color = 0 },
    .inferno = .{ .radius = 30, .color = 0xffa040 },
    .fire_ball = .{ .radius = 16, .color = 0xff9038 },
});

const wren_light_radius = 44;
// a fire nova's or the inferno's ring lights the ground warm for its first ticks
const fire_flash_ticks = 6;
const fire_light_radius = 48;
const fire_color = 0xffa040;
const circle_light_radius = 40;
// a thunder strike lights the ground white blue for its flash
const strike_light_radius = 72;
const strike_color = 0xd8f0ff;
const wren_color = 0xb0f0ff;

const arc_flash_ticks = 4;
const arc_light_radius = 26;
const arc_color = 0xd0f0ff;
const arc_height = 3;

const stress_light_radius = 48;
const stress_light_color = 0x604830;
const stress_walk = [2]f32{ 97, 61 };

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

// FIXME: each of the dozen light sources repeats the room check (n == out.len, n < out.len) and
// the out[n] = ...; n += 1 pair: a small Lights list with add() that drops past the cap (as
// Sorted does for sprites) leaves each source its one line of light
pub fn lights(
    out: []art.Light,
    game: *const Game,
    look: View,
    cam: [2]f32,
    view: [2]f32,
    stress: scene.Stress,
) []art.Light {
    if (out.len == 0) return out[0..0];
    var n: usize = 0;
    const me = game.player.sprite_at(look.draw_t);
    const lantern = if (game.player.shape().lantern) game.inventory.light() else null;
    if (lantern) |held| {
        const ground = [2]f32{ me.x + tile_px / 2, overworld.bottom(me) - foot_row };
        const height = if (Lantern.held_lantern(game, me)) |s|
            ground[1] - (s.y + Lantern.flame[1])
        else
            tile_px;
        const color = lighting.by_night(held.color, game.hour());
        out[0] = .{
            .x = ground[0],
            .y = ground[1],
            .radius = held.radius,
            .color = color,
            .height = height,
        };
        n = 1;
    }

    for (game.world.lamps) |lamp| {
        if (n == out.len) break;
        if (!cull.near(lamp[0], lamp[1], night.lamp_light_radius, cam, view)) continue;
        out[n] = .{
            .x = lamp[0],
            .y = lamp[1],
            .radius = night.lamp_light_radius,
            .color = lighting.by_night(night.lamp_color, game.hour()),
            .height = overworld.lamp_height,
        };
        n += 1;
    }

    houses: for (game.world.houses) |house| for (house.windows) |win| {
        if (n == out.len) break :houses;
        const radius: f32 = @floatFromInt(win.radius);
        const x = house.at[0] + @as(f32, @floatFromInt(win.light[0]));
        const y = house.at[1] + @as(f32, @floatFromInt(win.light[1]));
        const light_height: f32 = @floatFromInt(win.light[2]);
        if (!cull.near_below(x, y, radius, light_height, cam, view)) continue;
        out[n] = .{
            .x = x,
            .y = y,
            .radius = radius,
            .color = lighting.by_night(night.window_color, game.hour()),
            .height = @floatFromInt(win.light[2]),
        };
        n += 1;
    };

    if (game.ring.fire and game.ring.age < fire_flash_ticks and n < out.len) {
        out[n] = .{
            .x = game.ring.at[0],
            .y = game.ring.at[1],
            .radius = fire_light_radius,
            .color = fire_color,
        };
        n += 1;
    }
    if (game.fire_circle.on and n < out.len) {
        const f = game.player.feet_middle();
        out[n] = .{ .x = f[0], .y = f[1], .radius = circle_light_radius, .color = fire_color };
        n += 1;
    }
    if (game.thunder.flash_left > 0 and n < out.len) {
        out[n] = .{
            .x = game.thunder.flash_at[0],
            .y = game.thunder.flash_at[1],
            .radius = strike_light_radius,
            .color = strike_color,
        };
        n += 1;
    }
    for (game.zaps.arcs.items) |a| if (zaps.light(a)) |l| if (n < out.len) {
        out[n] = l;
        n += 1;
    };
    if (VampireChange.light(game, me)) |l| if (n < out.len) {
        out[n] = l;
        n += 1;
    };
    if (Leopard.light(game, me)) |l| if (n < out.len) {
        out[n] = l;
        n += 1;
    };

    if (game.player.weapon == .wren and n < out.len) {
        out[n] = .{
            .x = me.x + tile_px / 2,
            .y = overworld.bottom(me) - foot_row,
            .radius = wren_light_radius,
            .color = lighting.by_night(wren_color, game.hour()),
            .height = tile_px,
        };
        n += 1;
    }

    for (game.uses.flares.items, 0..) |f, k| {
        if (n == out.len) break;
        const radius = Uses.flare_light.radius;
        if (f.left == 0 or !cull.near(f.at[0], f.at[1], radius, cam, view)) continue;
        const t: f32 = @floatFromInt(game.tick + k * flare_phase);
        const flicker = 1 + flare_flicker * @sin(t * flare_rate) * @sin(t * flare_rate * 2.7);
        out[n] = .{
            .x = f.at[0],
            .y = f.at[1],
            .radius = radius * flicker,
            .color = lighting.by_night(Uses.flare_light.color, game.hour()),
            .height = Uses.flare_height,
        };
        n += 1;
    }

    for (0..game.shots.n) |i| {
        if (n == out.len) break;
        const kind = game.shots.kind[i];
        if (shot_lights.get(kind).radius == 0) continue;
        const lift = Game.Shots.specs.get(kind).up;
        const b = game.shots.pos[i];
        out[n] = .{
            .x = b[0],
            .y = b[1] + lift,
            .radius = shot_lights.get(kind).radius,
            .color = shot_lights.get(kind).color,
            .height = lift,
        };
        n += 1;
    }

    if (arc_flash(game.tick)) |radius| for (game.world.buzz) |b| {
        if (n == out.len) break;
        const end = [2]f32{ b[0] + Game.cable_end[0], b[1] + Game.cable_end[1] };
        if (!cull.near(end[0], end[1], radius, cam, view)) continue;
        out[n] = .{
            .x = end[0],
            .y = end[1],
            .radius = radius,
            .color = arc_color,
            .height = arc_height,
        };
        n += 1;
    };

    for (0..game.mobs.n) |i| {
        if (n == out.len) break;
        const mobs = &game.mobs;
        const lit = !game.statuses.is_stunned(.mob(i));
        if (mobs.kind[i] == .tripod and lit) n += tripod.lights(out[n..], mobs, i, game.hour());
        if (n == out.len) break;
        out[n] = mob.eye_light(game, i) orelse continue;
        n += 1;
    }

    var flies: [night.max_fireflies][2]f32 = undefined;
    for (night.fireflies(game, look, &flies)) |fly| {
        if (n == out.len) break;
        out[n] = .{
            .x = fly[0] + night.firefly_glow_dy,
            .y = fly[1] + night.firefly_glow_dy + night.firefly_height,
            .radius = night.firefly_light_radius,
            .color = night.firefly_color,
            .height = night.firefly_height,
        };
        n += 1;
    }

    for (game.world.props) |prop| {
        if (n == out.len) break;
        if (prop.cell != art.props.sunflower or !cull.visible(prop, cam, view)) continue;
        out[n] = .{
            .x = prop.x + tile_px / 2,
            .y = overworld.bottom(prop) - foot_row,
            .height = sunflower_head_height,
            .radius = lighting.sunflower_glow.radius,
            .color = lighting.by_night(lighting.sunflower_glow.color, game.hour()),
        };
        n += 1;
    }

    for (0..stress.lights) |i| {
        if (n == out.len) break;
        const fi: f32 = @floatFromInt(i);
        out[n] = .{
            .x = cam[0] + @mod(fi * stress_walk[0], view[0]),
            .y = cam[1] + @mod(fi * stress_walk[1], view[1]),
            .radius = stress_light_radius,
            .color = stress_light_color,
        };
        n += 1;
    }

    return out[0..n];
}

test "lights: a burning flare lights its spot by night, none once burnt out" {
    var g = Game.init_plain(&overworld.baked);
    g.day_tick = 0;
    var buf: [art.max_lights]art.Light = undefined;
    const view = [2]f32{ 427, 180 };
    const cam = scene.camera(scene.focus(&g, .{}), view);
    const without = lights(&buf, &g, .{}, cam, view, .{}).len;
    const at = g.player.feet_middle();
    g.uses.flares.items[2] = .{ .at = at, .left = 10 };
    const ls = lights(&buf, &g, .{}, cam, view, .{});
    try std.testing.expectEqual(without + 1, ls.len);
    var found = false;
    for (ls) |l| if (l.x == at[0] and l.y == at[1]) {
        found = true;
        const r = Uses.flare_light.radius;
        try std.testing.expect(l.radius > r * 0.9 and l.radius < r * 1.1 and l.color != 0);
    };
    try std.testing.expect(found);
    g.uses.flares.items[2].left = 0;
    try std.testing.expectEqual(without, lights(&buf, &g, .{}, cam, view, .{}).len);
}

test "lights: the lantern only while held, first; only visible sunflowers" {
    var g = Game.init(&overworld.baked);
    var buf: [art.max_lights]art.Light = undefined;
    const view = [2]f32{ 427, 180 };
    const cam = scene.camera(scene.focus(&g, .{}), view);
    const without = lights(&buf, &g, .{}, cam, view, .{}).len;
    _ = g.inventory.add(.lantern, 1);
    g.inventory.put_left(.lantern);
    const ls = lights(&buf, &g, .{}, cam, view, .{});
    try std.testing.expectEqual(without + 1, ls.len);
    try std.testing.expectEqual(items.info.get(.lantern).light.?.radius, ls[0].radius);
    try std.testing.expect(ls.len >= 4);
    for (ls[1..]) |l| {
        const on_screen = l.x > cam[0] - tile_px and l.x < cam[0] + view[0] + tile_px;
        try std.testing.expect(on_screen);
    }
    g.inventory.cycle_held();
    try std.testing.expectEqual(without, lights(&buf, &g, .{}, cam, view, .{}).len);
}

test "lights: the cable's crackle flashes its end, shrinking, then goes out" {
    var t: u32 = 0;
    while (!ambience.cable_spark(t)) t += 1;
    try std.testing.expectEqual(null, arc_flash(t));
    try std.testing.expectEqual(@as(?f32, arc_light_radius), arc_flash(t + 1));
    try std.testing.expect(arc_flash(t + arc_flash_ticks).? < arc_light_radius / 2);
    try std.testing.expectEqual(null, arc_flash(t + arc_flash_ticks + 1));
}

test "lights: Wren's lamp glows from the player at night, every shot in flight" {
    var g = Game.init(&overworld.baked);
    g.day_tick = 21 * lighting.ticks_per_hour;
    var buf: [art.max_lights]art.Light = undefined;
    const view = [2]f32{ 427, 180 };
    const cam = scene.camera(scene.focus(&g, .{}), view);
    const without = lights(&buf, &g, .{}, cam, view, .{}).len;
    g.player.weapon = .wren;
    g.shots.spawn(.fire_ball, .player, .{ 100, 100 }, .{ 1, 0 }, 1);
    const ls = lights(&buf, &g, .{}, cam, view, .{});
    try std.testing.expectEqual(without + 2, ls.len);
    var lamp = false;
    for (ls) |l| lamp = lamp or (l.radius == wren_light_radius and l.color != 0);
    try std.testing.expect(lamp);
}

test "stress adds sprites before the hud and lights up to the cap" {
    const g = Game.init(&overworld.baked);
    const view = [2]f32{ 427, 180 };
    const cam = scene.camera(scene.focus(&g, .{}), view);
    var sbuf: [2048]art.Sprite = undefined;
    const plain = scene.sprites(&sbuf, &g, .{}, cam, view, &.{}, .{}).len;
    const loaded = scene.sprites(&sbuf, &g, .{}, cam, view, &.{}, .{ .sprites = 100 });
    try std.testing.expectEqual(plain + 100, loaded.len);
    const last: art.Size = @bitCast(loaded[loaded.len - 1].size);
    try std.testing.expect(last.screen);
    var lbuf: [art.max_lights]art.Light = undefined;
    const many = lights(&lbuf, &g, .{}, cam, view, .{ .lights = 99 });
    try std.testing.expectEqual(art.max_lights, many.len);
}

const foot_row = 1;
