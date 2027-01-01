//! the frame's lights: lantern, lamps, windows, Glowy's lamp, flares, shots, cable, eyes, glows

const fixed = @import("engine:fixed.zig");
const std = @import("std");
const camera = @import("../camera.zig");
const game_overworld = @import("../../overworld.zig");
const Game = @import("../../Game.zig");
const GameView = @import("../../View.zig");
const lantern = @import("../../system/world/lantern.zig");
const view_form = @import("../form.zig");
const view_player_boot_fire = @import("../player/boot_fire.zig");
const view_form_pirate_gun = @import("../form/pirate/gun.zig");
const view_form_pirate_cutlass = @import("../form/pirate/cutlass.zig");
const cyborg_arms = @import("../form/cyborg/arms.zig");
const view_form_cyborg_holo = @import("../form/cyborg/holo.zig");
const pulse_gate_drawn = @import("../form/zombie/pulse_gate_drawn.zig");
const alien_glow = @import("../form/alien/glow.zig");
const stored = @import("../../art/base/stored.zig");
const view_form_pirate_captain = @import("../form/pirate/captain.zig");
const candelabra_drawn = @import("../form/zombie/candelabra_drawn.zig");
const door_light = @import("../form/zombie/door_light.zig");
const plough_drawn = @import("../form/zombie/plough_drawn.zig");
const fight_form = @import("../../fight/form.zig");
const system_fx_particle = @import("../../system/fx/particle.zig");
const zap = @import("../fight/zap.zig");
const lighting = @import("../../world/lighting.zig");
const item_catalog = @import("../../item/catalog.zig");
const ambience = @import("../../world/ambience.zig");
const view_mob_tripod = @import("../mob/tripod.zig");
const view_mob = @import("../mob.zig");
const view_mob_loose = @import("../mob/loose.zig");
const world_night = @import("night.zig");
const place_air = @import("place_air.zig");
const moving = @import("moving.zig");
const WorldStand = @import("Stand.zig");
const Uses = @import("../../item/Uses.zig");
const art_ground = @import("../../art/ground.zig");
const cull = @import("engine:cull.zig");
const layout = @import("engine:shader/layout.zig");
const daylight = @import("engine:daylight.zig");
const Shots = @import("../../entity/Shots.zig");
const Glowy = @import("../../system/weapon/Glowy.zig");
const baked = @import("../../overworld/baked.zig");
const woods = @import("../../overworld/woods.zig");
const player_look = @import("../../player/look.zig");

const ShotLight = struct { radius: f32, color: u32 };
const shot_lights = std.EnumArray(Shots.Kind, ShotLight).init(.{
    .inferno = .{ .radius = 30, .color = 0xffa040 },
    .fire_ball = .{ .radius = 16, .color = 0xff9038 },
    // its lamp flies with it (the lamp's light, below)
    .glowy = .{ .radius = 0, .color = 0 },
    .bullet = .{ .radius = 0, .color = 0 },
    .pellet = .{ .radius = 0, .color = 0 },
    .slug = .{ .radius = 0, .color = 0 },
    .arrow = .{ .radius = 0, .color = 0 },
    // Ebur's light arrows glow warm sand (the user 2026-12-18, page ebur)
    .light_arrow = .{ .radius = 12, .color = 0xffd890 },
    .fan_arrow = .{ .radius = 0, .color = 0 },
    .fan_ember_arrow = .{ .radius = 0, .color = 0 },
    // a point each, so the fan's lights stay apart along its arc
    .fan_light_arrow = .{ .radius = 5, .color = 0xffd890 },
    .piercing = .{ .radius = 0, .color = 0 },
    .piercing_slow = .{ .radius = 0, .color = 0 },
    .light_piercing = .{ .radius = 18, .color = 0xffd890 },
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

const lantern_radius = 44;
const lantern_height = 14;
const beacon_radius = 40;
const beacon_height = 4;
const beacon_color = 0xff7040;

const arc_flash_ticks = 4;
const arc_light_radius = 26;
const arc_color = 0xd0f0ff;
const arc_height = 3;

const sunflower_head_height = 23;
const sunflower_px = 2 * layout.tile_px;
// how many that nobody planted glow in one view
const most_wild = 16;

// a burning flare's light breathes a little, each flare out of step with the others
const flare_flicker = 0.06;
const flare_rate = 0.23;
const flare_phase = 37;

fn arc_flash(tick: u32) ?f32 {
    for (1..arc_flash_ticks + 1) |ago| if (ambience.cable_spark(tick -% @as(
        u32,
        @intCast(ago),
    ))) {
        const left: f32 = @floatFromInt(arc_flash_ticks + 1 - ago);
        return arc_light_radius * left / arc_flash_ticks;
    };

    return null;
}

// the lights of one frame, dropping any past the room the frame has
const List = struct {
    out: []layout.Light,
    n: usize = 0,

    // a light out by day adds nothing: the shader would march its radius for 0
    fn add(list: *List, light: layout.Light) void {
        if (light.color == 0 or list.n == list.out.len) return;
        list.out[list.n] = light;
        list.n += 1;
    }

    fn add_near(list: *List, light: layout.Light, cam: [2]f32, view: [2]f32) void {
        if (cull.near(light.x, light.y, light.radius, cam, view)) list.add(light);
    }
};

// the stone lanterns' flames, the mast's red lamp while it is on
fn moving_lights(lit: *List, tick: u32, cam: [2]f32, view: [2]f32, sun: [3]f32) void {
    for (game_overworld.built.moving.flames) |flame| lit.add_near(by_night(.{
        .x = flame[0],
        .y = flame[1],
        .radius = lantern_radius,
        .color = world_night.lamp_color,
        .height = lantern_height,
    }, sun), cam, view);
    if (!moving.lamp_is_on(tick)) return;
    const at = moving.lamp_middle;
    lit.add_near(by_night(.{
        .x = at[0],
        .y = at[1],
        .radius = beacon_radius,
        .color = beacon_color,
        .height = beacon_height,
    }, sun), cam, view);
}

fn by_night(light: layout.Light, sun: [3]f32) layout.Light {
    var out = light;
    out.color = daylight.by_night(light.color, sun);
    return out;
}

pub fn lights(
    out: []layout.Light,
    game: *const Game,
    look: GameView,
    cam: [2]f32,
    view: [2]f32,
) []layout.Light {
    var lit: List = .{ .out = out };
    const hour = game.hour();
    const sun = lighting.sun(hour);
    const figure = player_look.sprite_at(&game.player, look.draw_t);
    const held_lantern = if (game.player.shape().lantern) game.inventory.light() else null;
    if (held_lantern) |held| {
        const lamp = lantern.held(&game.player, &game.inventory, &game.lamp, figure);
        const set_down = if (game.lamp.spot != null) lamp else null;
        const ground = if (set_down) |on_ground| [2]f32{
            on_ground.x + lantern.flame_at[0],
            cull.bottom(on_ground) - foot_row,
        } else [2]f32{
            figure.x + layout.tile_px / 2,
            cull.bottom(figure) - foot_row,
        };
        const height = if (lamp) |shown|
            ground[1] - (shown.y + lantern.flame_at[1])
        else
            layout.tile_px;
        const color = daylight.by_night(held.color, sun);
        lit.add(.{
            .x = ground[0],
            .y = ground[1],
            .radius = held.radius,
            .color = color,
            .height = height,
        });
    }

    for (game_overworld.built.lamps) |lamp| {
        if (!cull.near(lamp[0], lamp[1], world_night.lamp_light_radius, cam, view)) continue;
        lit.add(.{
            .x = lamp[0],
            .y = lamp[1],
            .radius = world_night.lamp_light_radius,
            .color = daylight.by_night(world_night.lamp_color, sun),
            .height = baked.lamp_height,
        });
    }

    moving_lights(&lit, game.tick, cam, view, sun);

    if (game.ring.kind == .fire and game.ring.age < fire_flash_ticks) {
        const ring_at = fixed.px_float(game.ring.at);
        lit.add(.{
            .x = ring_at[0],
            .y = ring_at[1],
            .radius = fire_light_radius,
            .color = fire_color,
        });
    }
    // the ring burns on: its glow fades in daylight as a lamp's does (at noon it dithered dots)
    if (game.runs.fire.on) {
        const feet = fixed.to_float(fixed.middle(game.player.feet()));
        const color = daylight.by_night(fire_color, sun);
        lit.add(.{ .x = feet[0], .y = feet[1], .radius = circle_light_radius, .color = color });
    }
    if (game.runs.thunder.flash_left > 0) {
        const flash = fixed.to_float(game.runs.thunder.flash_at);
        lit.add(.{
            .x = flash[0],
            .y = flash[1],
            .radius = strike_light_radius,
            .color = strike_color,
        });
    }
    for (game.runs.thunder.zaps.arcs.items) |arc| if (zap.light(arc)) |light| lit.add(light);
    inline for (comptime std.enums.values(fight_form.Id)) |form_id| {
        if (view_form.light(form_id, &game.player, sun, figure)) |light| lit.add(light);
    }

    lit.add_near(view_form_cyborg_holo.light(sun), cam, view);
    if (pulse_gate_drawn.light(game, sun)) |shines| lit.add_near(shines, cam, view);
    lit.n += cyborg_arms.lights(game, sun, lit.out[lit.n..]);
    lit.n += view_player_boot_fire.lights(game, sun, lit.out[lit.n..]);
    lit.n += view_form_pirate_gun.lights(game, sun, lit.out[lit.n..]);
    lit.n += view_form_pirate_cutlass.lights(game, sun, lit.out[lit.n..]);
    lit.n += alien_glow.lights(game, stored.stand(figure), sun, lit.out[lit.n..]);
    lit.n += view_form_pirate_captain.lights(game, sun, lit.out[lit.n..]);
    const his = stored.stand(figure);
    lit.n += candelabra_drawn.lights(game, his, sun, cam, view, lit.out[lit.n..]);
    lit.n += door_light.lights(game, his, sun, lit.out[lit.n..]);
    if (plough_drawn.light(game, sun)) |light| lit.add(light);

    const flying = Glowy.thrown(&game.shots);
    if (game.player.weapon == .glowy or flying != null) {
        // the lamp flies with the thrown blade, lighting the ground under it (it scouts the dark)
        const held = @Vector(2, f32){
            figure.x + layout.tile_px / 2,
            cull.bottom(figure) - foot_row,
        };
        const at = if (flying) |shot| fixed.px_float(game.shots.ground(shot)) else held;
        lit.add(.{
            .x = at[0],
            .y = at[1],
            .radius = glowy_light_radius,
            .color = daylight.by_night(glowy_color, sun),
            .height = layout.tile_px,
        });
    }

    for (game.uses.flares.items, 0..) |flare, index| {
        const radius = Uses.flare_light.radius;
        const at = fixed.px_float(flare.at);
        if (flare.left == 0 or !cull.near(at[0], at[1], radius, cam, view)) continue;
        const phase: f32 = @floatFromInt(game.tick + index * flare_phase);
        const flicker = 1 + flare_flicker * @sin(phase * flare_rate) *
            @sin(phase * flare_rate * 2.7);
        lit.add(.{
            .x = at[0],
            .y = at[1],
            .radius = radius * flicker,
            .color = daylight.by_night(Uses.flare_light.color, sun),
            .height = Uses.flare_height,
        });
    }

    for (0..game.shots.n) |i| {
        const kind = game.shots.kind[i];
        if (shot_lights.getPtrConst(kind).radius == 0) continue;
        const lift: f32 = @floatFromInt(Shots.specs.getPtrConst(kind).up);
        const ground = fixed.px_float(game.shots.ground(i));
        lit.add(.{
            .x = ground[0],
            .y = ground[1],
            .radius = shot_lights.getPtrConst(kind).radius,
            .color = shot_lights.getPtrConst(kind).color,
            .height = lift,
        });
    }

    if (arc_flash(game.tick)) |radius| for (game_overworld.built.buzz) |cable| {
        const end = [2]f32{
            cable[0] + system_fx_particle.cable_end[0],
            cable[1] + system_fx_particle.cable_end[1],
        };
        if (!cull.near(end[0], end[1], radius, cam, view)) continue;
        lit.add(.{
            .x = end[0],
            .y = end[1],
            .radius = radius,
            .color = arc_color,
            .height = arc_height,
        });
    };

    for (0..game.mobs.n) |i| {
        const mob_table = &game.mobs;
        const awake = !game.statuses.is_stunned(.mob(i));
        if (mob_table.row(i).beam != null and awake) {
            lit.n += view_mob_tripod.lights(lit.out[lit.n..], mob_table, i, sun);
        }
        if (view_mob.own_light(game, i)) |own| lit.add_near(by_night(own, sun), cam, view);
        lit.add(view_mob.eye_light(&game.mobs, &game.statuses, sun, i) orelse continue);
    }

    for (0..game.loose.n) |k| {
        const at = fixed.px_float(game.loose.at[k]);
        const own = view_mob_loose.light(&game.loose, k, game.tick, at) orelse continue;
        lit.add_near(by_night(own, sun), cam, view);
    }

    const sunflower_color = daylight.by_night(lighting.sunflower_glow.color, sun);
    const placed = WorldStand.keyed(cam[1], cam[1] + view[1] + sunflower_px);
    if (sunflower_color != 0) for (game_overworld.built.standing[placed[0]..placed[1]]) |prop| {
        const sunflower = prop.cell == art_ground.props.sunflower;
        if (!sunflower or !cull.visible(prop, cam, view)) continue;
        lit.add(glow_of(prop, sunflower_color));
    };
    var wild: [most_wild]woods.Item = undefined;
    if (sunflower_color != 0) {
        const seen: woods.Rect = .of_view(cam, view, .{ 0, 0 });
        for (woods.sunflowers(&game_overworld.grids.woods, seen, &wild)) |item| {
            lit.add(glow_of(woods.sprite(item), sunflower_color));
        }
    }

    var flies: [world_night.max_fireflies][2]f32 = undefined;
    for (world_night.fireflies(hour, game.tick, look, cam, view, &flies)) |fly| {
        lit.add(.{
            .x = fly[0] + world_night.firefly_glow_dy,
            .y = fly[1] + world_night.firefly_glow_dy + world_night.firefly_height,
            .radius = world_night.firefly_light_radius,
            .color = world_night.firefly_color,
            .height = world_night.firefly_height,
        });
    }

    lit.n += place_air.shafts(lit.out[lit.n..], game, cam, view);
    return lit.out[0..lit.n];
}

fn glow_of(sunflower: layout.Sprite, color: u32) layout.Light {
    return .{
        .x = sunflower.x + layout.tile_px / 2,
        .y = cull.bottom(sunflower) - foot_row,
        .height = sunflower_head_height,
        .radius = lighting.sunflower_glow.radius,
        .color = color,
    };
}

test "lights: a burning flare lights its spot by night, none once burnt out" {
    var game = Game.init_plain();
    game.counters.day_tick = 0;
    var buf: [layout.max_lights]layout.Light = undefined;
    const view = [2]f32{ 427, 180 };
    const cam = camera.corner(&game.player, .{}, view);
    const without = lights(&buf, &game, .{}, cam, view).len;
    const spot = fixed.middle(game.player.feet());
    game.uses.flares.items[2] = .{ .at = spot, .left = 10 };
    const at = fixed.px_float(spot);
    const lit = lights(&buf, &game, .{}, cam, view);
    try std.testing.expectEqual(without + 1, lit.len);
    var found = false;
    for (lit) |light| if (light.x == at[0] and light.y == at[1]) {
        found = true;
        const radius = Uses.flare_light.radius;
        const near_radius = light.radius > radius * 0.9 and light.radius < radius * 1.1;
        try std.testing.expect(near_radius and light.color != 0);
    };
    try std.testing.expect(found);
    game.uses.flares.items[2].left = 0;
    try std.testing.expectEqual(without, lights(&buf, &game, .{}, cam, view).len);
}

test "lights: a fire ring flashes where it burst (it lit 256x off, at the map corner)" {
    var game = Game.init_plain();
    var buf: [layout.max_lights]layout.Light = undefined;
    const view = [2]f32{ 427, 180 };
    const cam = camera.corner(&game.player, .{}, view);
    const spot = fixed.middle(game.player.feet());
    game.ring.start(spot, .fire);
    const at = fixed.px_float(spot);
    var found = false;
    for (lights(&buf, &game, .{}, cam, view)) |light| {
        const here = light.x == at[0] and light.y == at[1];
        found = found or (here and light.radius == fire_light_radius);
    }
    try std.testing.expect(found);
}

test "lights: the lantern only while held, first; only visible sunflowers" {
    var game = Game.init();
    const test_util = @import("../../system/test_util.zig");
    test_util.feet_at(&game, test_util.by_well());
    game.counters.day_tick = 21 * lighting.ticks_per_hour;
    var buf: [layout.max_lights]layout.Light = undefined;
    const view = [2]f32{ 427, 180 };
    const cam = camera.corner(&game.player, .{}, view);
    const without = lights(&buf, &game, .{}, cam, view).len;
    _ = game.inventory.add(.lantern, 1);
    game.inventory.put_left(.lantern);
    const lit = lights(&buf, &game, .{}, cam, view);
    try std.testing.expectEqual(without + 1, lit.len);
    try std.testing.expectEqual(item_catalog.table.get(.lantern).light.?.radius, lit[0].radius);
    // five were planted round the well
    try std.testing.expect(lit.len >= 1 + 5);
    for (lit[1..]) |light| {
        const on_screen =
            light.x > cam[0] - layout.tile_px and light.x < cam[0] + view[0] +
                layout.tile_px;
        try std.testing.expect(on_screen);
    }
    game.inventory.cycle_held();
    try std.testing.expectEqual(without, lights(&buf, &game, .{}, cam, view).len);
}

test "lights: the fire circle glows by night, not at noon (it dithered dots on the ground)" {
    var buf: [layout.max_lights]layout.Light = undefined;
    const view = [2]f32{ 427, 180 };
    var colors: [2]u32 = @splat(0);
    for ([_]f32{ 0, 12 }, &colors) |hour, *color| {
        var game = Game.init_plain();
        game.counters.set_hour(hour);
        game.runs.fire.on = true;
        const cam = camera.corner(&game.player, .{}, view);
        const at = fixed.to_float(fixed.middle(game.player.feet()));
        for (lights(&buf, &game, .{}, cam, view)) |light| {
            const here = light.x == at[0] and light.y == at[1];
            if (here and light.radius == circle_light_radius) color.* = light.color;
        }
    }
    try std.testing.expect(colors[0] != 0);
    try std.testing.expectEqual(@as(u32, 0), colors[1]);
}

test "lights: the cable's crackle flashes its end, shrinking, then goes out" {
    var tick: u32 = 0;
    while (!ambience.cable_spark(tick)) tick += 1;
    try std.testing.expectEqual(null, arc_flash(tick));
    try std.testing.expectEqual(@as(?f32, arc_light_radius), arc_flash(tick + 1));
    try std.testing.expect(arc_flash(tick + arc_flash_ticks).? < arc_light_radius / 2);
    try std.testing.expectEqual(null, arc_flash(tick + arc_flash_ticks + 1));
}

test "lights: Glowy's lamp glows from the player at night, every shot in flight" {
    var game = Game.init();
    game.counters.day_tick = 21 * lighting.ticks_per_hour;
    var buf: [layout.max_lights]layout.Light = undefined;
    const view = [2]f32{ 427, 180 };
    const cam = camera.corner(&game.player, .{}, view);
    const without = lights(&buf, &game, .{}, cam, view).len;
    game.player.weapon = .glowy;
    const at = fixed.from_px(.{ 100, 100 });
    game.shots.spawn(.fire_ball, .player, at, .{ fixed.one, 0 }, 10);
    const lit = lights(&buf, &game, .{}, cam, view);
    try std.testing.expectEqual(without + 2, lit.len);
    var lamp = false;
    for (lit) |light| lamp = lamp or (light.radius == glowy_light_radius and light.color != 0);
    try std.testing.expect(lamp);
}

const foot_row = 1;
