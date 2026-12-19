//! the frame's lights: lantern, lamps, windows, Glowy's lamp, flares, shots, cable, eyes, glows

const engine_fixed = @import("engine:fixed.zig");
const std = @import("std");
const camera = @import("../camera.zig");
const overworld = @import("../../overworld.zig");
const Game = @import("../../Game.zig");
const View = @import("../../View.zig");
const system_world_lantern = @import("../../system/world/lantern.zig");
const form = @import("../form.zig");
const fight_form = @import("../../fight/form.zig");
const system_fx_particle = @import("../../system/fx/particle.zig");
const fight_zap = @import("../fight/zap.zig");
const world_lighting = @import("../../world/lighting.zig");
const item_catalog = @import("../../item/catalog.zig");
const world_ambience = @import("../../world/ambience.zig");
const mob_tripod = @import("../mob/tripod.zig");
const mob = @import("../mob.zig");
const night = @import("night.zig");
const ItemUses = @import("../../item/Uses.zig");
const art_ground = @import("../../art/ground.zig");
const engine_cull = @import("engine:cull.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_daylight = @import("engine:daylight.zig");
const EntityShots = @import("../../entity/Shots.zig");
const SystemWeaponGlowy = @import("../../system/weapon/Glowy.zig");
const overworld_baked = @import("../../overworld/baked.zig");
const player_look = @import("../../player/look.zig");

const ShotLight = struct { radius: f32, color: u32 };
const shot_lights = std.EnumArray(EntityShots.Kind, ShotLight).init(.{
    .moon = .{ .radius = 18, .color = 0xc8e0ff },
    .mist_thin = .{ .radius = 0, .color = 0 },
    .mist = .{ .radius = 0, .color = 0 },
    .wake = .{ .radius = 0, .color = 0 },
    .inferno = .{ .radius = 30, .color = 0xffa040 },
    .fire_ball = .{ .radius = 16, .color = 0xff9038 },
    // its lamp flies with it (the lamp's light, below)
    .glowy = .{ .radius = 0, .color = 0 },
    .bullet = .{ .radius = 0, .color = 0 },
    .pellet = .{ .radius = 0, .color = 0 },
    .slug = .{ .radius = 0, .color = 0 },
    .arrow = .{ .radius = 0, .color = 0 },
    .arrow_slow = .{ .radius = 0, .color = 0 },
    // Ebur's light arrows glow warm sand (the user 2026-12-18, page ebur)
    .light_arrow = .{ .radius = 12, .color = 0xffd890 },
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

const arc_flash_ticks = 4;
const arc_light_radius = 26;
const arc_color = 0xd0f0ff;
const arc_height = 3;

const sunflower_head_height = 23;

// a burning flare's light breathes a little, each flare out of step with the others
const flare_flicker = 0.06;
const flare_rate = 0.23;
const flare_phase = 37;

// the whole px a sim point lies in
fn whole(at: engine_fixed.Vec) @Vector(2, f32) {
    return @floatFromInt(engine_fixed.px(at));
}

fn arc_flash(tick: u32) ?f32 {
    for (1..arc_flash_ticks + 1) |ago| if (world_ambience.cable_spark(tick -% @as(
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
    out: []engine_shader_layout.Light,
    n: usize = 0,

    // a light out by day adds nothing: the shader would march its radius for 0
    fn add(list: *List, light: engine_shader_layout.Light) void {
        if (light.color == 0 or list.n == list.out.len) return;
        list.out[list.n] = light;
        list.n += 1;
    }
};

pub fn lights(
    out: []engine_shader_layout.Light,
    game: *const Game,
    look: View,
    cam: [2]f32,
    view: [2]f32,
) []engine_shader_layout.Light {
    var lit: List = .{ .out = out };
    const hour = game.hour();
    const sun = world_lighting.sun(hour);
    const figure = player_look.sprite_at(&game.player, look.draw_t);
    const lantern = if (game.player.shape().lantern) game.inventory.light() else null;
    if (lantern) |held| {
        const ground = [2]f32{
            figure.x + engine_shader_layout.tile_px / 2,
            engine_cull.bottom(figure) - foot_row,
        };
        const height = if (system_world_lantern.held(
            &game.player,
            &game.inventory,
            figure,
        )) |held_sprite|
            ground[1] - (held_sprite.y + system_world_lantern.flame_at[1])
        else
            engine_shader_layout.tile_px;
        const color = engine_daylight.by_night(held.color, sun);
        lit.add(.{
            .x = ground[0],
            .y = ground[1],
            .radius = held.radius,
            .color = color,
            .height = height,
        });
    }

    for (overworld.baked.lamps) |lamp| {
        if (!engine_cull.near(lamp[0], lamp[1], night.lamp_light_radius, cam, view)) continue;
        lit.add(.{
            .x = lamp[0],
            .y = lamp[1],
            .radius = night.lamp_light_radius,
            .color = engine_daylight.by_night(night.lamp_color, sun),
            .height = overworld_baked.lamp_height,
        });
    }

    for (overworld.baked.houses) |house| for (house.windows) |window| {
        const radius: f32 = @floatFromInt(window.radius);
        const x = house.at[0] + @as(f32, @floatFromInt(window.light[0]));
        const y = house.at[1] + @as(f32, @floatFromInt(window.light[1]));
        const light_height: f32 = @floatFromInt(window.light[2]);
        if (!engine_cull.near_below(x, y, radius, light_height, cam, view)) continue;
        lit.add(.{
            .x = x,
            .y = y,
            .radius = radius,
            .color = engine_daylight.by_night(night.window_color, sun),
            .height = @floatFromInt(window.light[2]),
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
    if (game.runs.fire.on) {
        const feet = engine_fixed.to_float(engine_fixed.middle(game.player.feet()));
        const color = engine_daylight.by_night(fire_color, sun);
        lit.add(.{ .x = feet[0], .y = feet[1], .radius = circle_light_radius, .color = color });
    }
    if (game.runs.thunder.flash_left > 0) {
        const flash = engine_fixed.to_float(game.runs.thunder.flash_at);
        lit.add(.{
            .x = flash[0],
            .y = flash[1],
            .radius = strike_light_radius,
            .color = strike_color,
        });
    }
    for (game.runs.thunder.zaps.arcs.items) |arc| if (fight_zap.light(arc)) |light| lit.add(light);
    inline for (comptime std.enums.values(fight_form.Id)) |form_id| {
        if (form.light(form_id, &game.player, hour, figure)) |light| lit.add(light);
    }

    const flying = SystemWeaponGlowy.thrown(&game.shots);
    if (game.player.weapon == .glowy or flying != null) {
        // the lamp flies with the thrown blade, lighting the ground under it (it scouts the dark)
        const held = @Vector(2, f32){
            figure.x + engine_shader_layout.tile_px / 2,
            engine_cull.bottom(figure) - foot_row,
        };
        const at = if (flying) |shot| whole(game.shots.ground(shot)) else held;
        lit.add(.{
            .x = at[0],
            .y = at[1],
            .radius = glowy_light_radius,
            .color = engine_daylight.by_night(glowy_color, sun),
            .height = engine_shader_layout.tile_px,
        });
    }

    for (game.uses.flares.items, 0..) |flare, index| {
        const radius = ItemUses.flare_light.radius;
        const burnt_out = flare.left == 0;
        if (burnt_out or !engine_cull.near(flare.at[0], flare.at[1], radius, cam, view)) continue;
        const phase: f32 = @floatFromInt(game.tick + index * flare_phase);
        const flicker = 1 + flare_flicker * @sin(phase * flare_rate) *
            @sin(phase * flare_rate * 2.7);
        lit.add(.{
            .x = flare.at[0],
            .y = flare.at[1],
            .radius = radius * flicker,
            .color = engine_daylight.by_night(ItemUses.flare_light.color, sun),
            .height = ItemUses.flare_height,
        });
    }

    for (0..game.shots.n) |i| {
        const kind = game.shots.kind[i];
        if (shot_lights.getPtrConst(kind).radius == 0) continue;
        const lift: f32 = @floatFromInt(EntityShots.specs.getPtrConst(kind).up);
        const ground = whole(game.shots.ground(i));
        lit.add(.{
            .x = ground[0],
            .y = ground[1],
            .radius = shot_lights.getPtrConst(kind).radius,
            .color = shot_lights.getPtrConst(kind).color,
            .height = lift,
        });
    }

    if (arc_flash(game.tick)) |radius| for (overworld.baked.buzz) |cable| {
        const end = [2]f32{
            cable[0] + system_fx_particle.cable_end[0],
            cable[1] + system_fx_particle.cable_end[1],
        };
        if (!engine_cull.near(end[0], end[1], radius, cam, view)) continue;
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
            lit.n += mob_tripod.lights(lit.out[lit.n..], mob_table, i, hour);
        }
        lit.add(mob.eye_light(&game.mobs, &game.statuses, hour, i) orelse continue);
    }

    var flies: [night.max_fireflies][2]f32 = undefined;
    for (night.fireflies(hour, game.tick, look, &flies)) |fly| {
        lit.add(.{
            .x = fly[0] + night.firefly_glow_dy,
            .y = fly[1] + night.firefly_glow_dy + night.firefly_height,
            .radius = night.firefly_light_radius,
            .color = night.firefly_color,
            .height = night.firefly_height,
        });
    }

    const sunflower_color = engine_daylight.by_night(world_lighting.sunflower_glow.color, sun);
    if (sunflower_color != 0) for (overworld.baked.props) |prop| {
        const sunflower = prop.cell == art_ground.props.sunflower;
        if (!sunflower or !engine_cull.visible(prop, cam, view)) continue;
        lit.add(.{
            .x = prop.x + engine_shader_layout.tile_px / 2,
            .y = engine_cull.bottom(prop) - foot_row,
            .height = sunflower_head_height,
            .radius = world_lighting.sunflower_glow.radius,
            .color = sunflower_color,
        });
    };

    return lit.out[0..lit.n];
}

test "lights: a burning flare lights its spot by night, none once burnt out" {
    var game = Game.init_plain();
    game.day_tick = 0;
    var buf: [engine_shader_layout.max_lights]engine_shader_layout.Light = undefined;
    const view = [2]f32{ 427, 180 };
    const cam = camera.corner(&game.player, .{}, view);
    const without = lights(&buf, &game, .{}, cam, view).len;
    const at = engine_fixed.to_float(engine_fixed.middle(game.player.feet()));
    game.uses.flares.items[2] = .{ .at = at, .left = 10 };
    const lit = lights(&buf, &game, .{}, cam, view);
    try std.testing.expectEqual(without + 1, lit.len);
    var found = false;
    for (lit) |light| if (light.x == at[0] and light.y == at[1]) {
        found = true;
        const radius = ItemUses.flare_light.radius;
        const near_radius = light.radius > radius * 0.9 and light.radius < radius * 1.1;
        try std.testing.expect(near_radius and light.color != 0);
    };
    try std.testing.expect(found);
    game.uses.flares.items[2].left = 0;
    try std.testing.expectEqual(without, lights(&buf, &game, .{}, cam, view).len);
}

test "lights: the lantern only while held, first; only visible sunflowers" {
    var game = Game.init();
    game.day_tick = 21 * world_lighting.ticks_per_hour;
    var buf: [engine_shader_layout.max_lights]engine_shader_layout.Light = undefined;
    const view = [2]f32{ 427, 180 };
    const cam = camera.corner(&game.player, .{}, view);
    const without = lights(&buf, &game, .{}, cam, view).len;
    _ = game.inventory.add(.lantern, 1);
    game.inventory.put_left(.lantern);
    const lit = lights(&buf, &game, .{}, cam, view);
    try std.testing.expectEqual(without + 1, lit.len);
    try std.testing.expectEqual(item_catalog.table.get(.lantern).light.?.radius, lit[0].radius);
    try std.testing.expect(lit.len >= 4);
    for (lit[1..]) |light| {
        const on_screen =
            light.x > cam[0] - engine_shader_layout.tile_px and light.x < cam[0] + view[0] +
                engine_shader_layout.tile_px;
        try std.testing.expect(on_screen);
    }
    game.inventory.cycle_held();
    try std.testing.expectEqual(without, lights(&buf, &game, .{}, cam, view).len);
}

test "lights: the fire circle glows by night, not at noon (it dithered dots on the ground)" {
    var buf: [engine_shader_layout.max_lights]engine_shader_layout.Light = undefined;
    const view = [2]f32{ 427, 180 };
    var colors: [2]u32 = @splat(0);
    for ([_]f32{ 0, 12 }, &colors) |hour, *color| {
        var game = Game.init_plain();
        game.set_hour(hour);
        game.runs.fire.on = true;
        const cam = camera.corner(&game.player, .{}, view);
        const at = engine_fixed.to_float(engine_fixed.middle(game.player.feet()));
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
    while (!world_ambience.cable_spark(tick)) tick += 1;
    try std.testing.expectEqual(null, arc_flash(tick));
    try std.testing.expectEqual(@as(?f32, arc_light_radius), arc_flash(tick + 1));
    try std.testing.expect(arc_flash(tick + arc_flash_ticks).? < arc_light_radius / 2);
    try std.testing.expectEqual(null, arc_flash(tick + arc_flash_ticks + 1));
}

test "lights: Glowy's lamp glows from the player at night, every shot in flight" {
    var game = Game.init();
    game.day_tick = 21 * world_lighting.ticks_per_hour;
    var buf: [engine_shader_layout.max_lights]engine_shader_layout.Light = undefined;
    const view = [2]f32{ 427, 180 };
    const cam = camera.corner(&game.player, .{}, view);
    const without = lights(&buf, &game, .{}, cam, view).len;
    game.player.weapon = .glowy;
    const at = engine_fixed.from_px(.{ 100, 100 });
    game.shots.spawn(.fire_ball, .player, at, .{ engine_fixed.one, 0 }, 10);
    const lit = lights(&buf, &game, .{}, cam, view);
    try std.testing.expectEqual(without + 2, lit.len);
    var lamp = false;
    for (lit) |light| lamp = lamp or (light.radius == glowy_light_radius and light.color != 0);
    try std.testing.expect(lamp);
}

const foot_row = 1;
