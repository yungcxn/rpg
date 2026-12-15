//! what the renderer sees each frame: camera and the y sorted sprite list

const std = @import("std");
const engine_cull = @import("engine:cull.zig");
const engine_frame = @import("engine:frame.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const palette = @import("palette");
const world_lighting = @import("../world/lighting.zig");
const world_weather = @import("../world/weather.zig");
const overworld = @import("../overworld.zig");
const Game = @import("../Game.zig");
const input_controls = @import("../input/controls.zig");
const fx_particles = @import("../fx/particles.zig");
const world_flora = @import("../world/flora.zig");
const mobs_tripod = @import("mobs/tripod.zig");
const fight_zaps = @import("fight/zaps.zig");
const fight_thunder = @import("fight/thunder.zig");
const Sorted = @import("Sorted.zig");
const camera = @import("camera.zig");
const player_vampire = @import("player/vampire.zig");
const fight_wellchain = @import("fight/wellchain.zig");
const fight_rewind = @import("fight/rewind.zig");
const entities_mobs_types = @import("../entities/mobs/types.zig");
const weather = @import("world/weather.zig");
const mobs_kite = @import("mobs/kite.zig");
const mobs = @import("mobs.zig");
const fight_fatigue = @import("fight/fatigue.zig");
const fight_status = @import("fight/status.zig");
const ui_hud = @import("ui/hud.zig");
const ui_windows = @import("ui/windows.zig");
const ui_skilltree_menu = @import("ui/skilltree_menu.zig");
const ui_binder = @import("ui/binder.zig");
const player = @import("player.zig");
const world_night = @import("world/night.zig");
const world_lights = @import("world/lights.zig");
const world_clouds = @import("world/clouds.zig");
const fight_effects = @import("fight/effects.zig");
const fight_hedge = @import("fight/hedge.zig");
const fight_boulderhead = @import("fight/boulderhead.zig");
const world_things = @import("world/things.zig");
const world_onlooker = @import("world/onlooker.zig");
const View = @import("../View.zig");
const art_props = @import("../art/props.zig");
const art_base_sheet = @import("../art/base/sheet.zig");
const world_grid = @import("../world/grid.zig");
const fight_hp = @import("../fight/hp.zig");
const FxJuice = @import("../fx/Juice.zig");
const Player = @import("../Player.zig");
const EntitiesMobs = @import("../entities/Mobs.zig");

pub const max_ui = 980;

// the frame's sorted list holds every drawer's most at once; the ground list the rewind's line
// over a kite's wire
const most_sorted = 192 + fx_particles.max + entities_mobs_types.max * (2 * mobs.bar_w + 2) +
    entities_mobs_types.max * fight_fatigue.sprites_most + mobs_tripod.max_sprites +
    player_vampire.max_sprites + fight_zaps.max_sprites + fight_wellchain.max_sprites;
const most_ground = 192 + fight_thunder.max_sprites;

comptime {
    std.debug.assert(mobs_kite.max_wire_dots + 1 + fight_rewind.max_sprites <= most_ground);
}

pub fn shake(juice: *const FxJuice) [2]f32 {
    if (juice.shake == 0) return .{ 0, 0 };
    const side: f32 = if (juice.shake % 2 == 0) 1 else -1;
    return .{ side, if (juice.shake > 3) side * 0.5 else 0 };
}

pub fn sprites(
    out: []engine_shaders_layout.Sprite,
    game: *const Game,
    look: View,
    cam: [2]f32,
    view: [2]f32,
    blocks: []const engine_shaders_layout.Sprite,
    // sprites a dev tool lays over the world, before the hud (dev/stress.zig)
    extra: []const engine_shaders_layout.Sprite,
) []engine_shaders_layout.Sprite {
    if (game.windows.open(.skilltree)) {
        return out[0..ui_skilltree_menu.draw(out, &game.windows.skilltree, &game.skilltree, view)];
    }
    if (game.windows.open(.cards)) {
        return out[0..ui_binder.draw(out, &game.windows.cards, &game.cards, view)];
    }
    var buffers: Sorted.Buffers(most_sorted, most_ground) = .{};
    var sorted = buffers.sorted();
    const wade = player.add(&sorted, game, look);
    fight_effects.add_shots(&sorted, game);
    fight_effects.add_nova(&sorted, &game.ring);
    player.add_ripple(&sorted, &game.player, look);
    world_things.add_objects(&sorted, &game.progress, &game.carry, cam, view);
    fight_hedge.add_hedges(&sorted, &game.runs.hedgecutter, cam, view);
    fight_boulderhead.add_spikes(&sorted, &game.runs.boulderhead, cam, view);
    fight_boulderhead.add_roll(&sorted, &game.runs.boulderhead, &game.player, cam, view);
    fight_zaps.add(&sorted, &game.runs.thunder.zaps);
    fight_thunder.add(&sorted, game);
    fight_effects.add_fire_circle(&sorted, &game.runs.fire, &game.player, game.tick);
    world_things.add_dummy(&sorted, &game.dummy, cam, view);
    add_mobs(&sorted, game, cam, view);
    world_things.add_loose(&sorted, &game.parts, &game.carry, cam, view);
    world_things.add_interactables(&sorted, &game.progress, cam, view);
    add_fireflies(&sorted, game.hour(), game.tick, look);
    world_things.add_pickups(&sorted, &game.progress, cam, view);
    world_things.add_laid(&sorted, &game.uses, cam, view);
    world_things.add_heart_pieces(&sorted, &game.progress, cam, view);
    world_onlooker.add_princess(&sorted, &game.princess, &game.player, game.talk != null);
    sorted.sort();

    const room = out.len - max_ui;
    const sky = game.weather();
    var n = merge_world(
        out[0..room],
        &sorted,
        game.hour(),
        game.tick,
        game.vitals.wetness,
        wade,
        sky.rain(),
        cam,
        view,
    );
    n += world_clouds.draw(out[n..room], &game.clouds, &game.player, cam, view);

    const pour = sky.of(.rain) + sky.of(.storm) * weather.storm_pour;
    const now = @as(f32, @floatFromInt(game.tick)) + look.world_t;
    n += weather.drops(out[n..room], pour, now, cam, view);
    n += weather.leaves(out[n..room], sky.of(.windy), now, cam, view);
    n += add_blocks(out[n..room], blocks, cam, view);
    const laid = @min(extra.len, room - n);
    @memcpy(out[n..][0..laid], extra[0..laid]);
    n += laid;
    n += add_markers(out[n..room], &game.mobs, game.tick, cam, view);

    n += ui_hud.draw(out[n..], game, look.pad_glyphs, view[1]);
    if (look.fps) |rate| n += ui_hud.fps(out[n..], view[0], rate);
    n += ui_windows.draw(out[n..], game, look, view);
    return out[0..n];
}

fn add_mobs(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    for (0..game.mobs.n) |i| {
        if (game.mobs.kind[i] == .tripod) {
            var chunks: [mobs_tripod.max_sprites]engine_shaders_layout.Sprite = undefined;
            const n_chunks, const beam_key = mobs_tripod.beam_sprites(
                &chunks,
                &game.mobs,
                i,
                game.tick,
            );
            for (chunks[0..n_chunks]) |chunk| sorted.add_keyed(chunk, beam_key);
            const drawn = mobs_tripod.drawn(&game.mobs, game.tick, i);
            if (!engine_cull.casts_in(drawn.legs, cam, view)) continue;
            const key = engine_cull.feet(drawn.legs);
            sorted.add_keyed(fight_status.tinted(&game.statuses, game.tick, i, drawn.legs), key);
            if (drawn.head) |head| {
                sorted.add_keyed(
                    fight_status.tinted(&game.statuses, game.tick, i, head),
                    key + Sorted.key_bias.tripod_head,
                );
            }
            if (drawn.lens) |lens| sorted.add_keyed(lens, key + Sorted.key_bias.tripod_lens);
            mobs.poise_bar(sorted, &game.mobs, i, key);
            fight_fatigue.add(sorted, &game.mobs, i, key, game.tick);
            fight_status.add(sorted, &game.mobs, &game.statuses, game.tick, i, key);
            continue;
        }
        const sprite = fight_status.tinted(&game.statuses, game.tick, i, mobs.sprite(game, i));
        if (!engine_cull.casts_in(sprite, cam, view)) continue;
        const key = engine_cull.feet(sprite);
        sorted.add_keyed(sprite, key);
        mobs.poise_bar(sorted, &game.mobs, i, key);
        fight_fatigue.add(sorted, &game.mobs, i, key, game.tick);
        fight_status.add(sorted, &game.mobs, &game.statuses, game.tick, i, key);
        if (game.mobs.kind[i] == .kite) mobs_kite.add_flight(sorted, &game.mobs, game.tick, i);
    }
}

fn add_fireflies(sorted: *Sorted, hour: f32, tick: u32, look: View) void {
    var flies: [world_night.max_fireflies][2]f32 = undefined;
    for (world_night.fireflies(hour, tick, look, &flies)) |fly| {
        sorted.add(engine_sheet_cell.sprite(fly[0], fly[1], art_props.things.firefly, 1, 1));
    }
}

fn merge_world(
    out: []engine_shaders_layout.Sprite,
    sorted: *const Sorted,
    hour: f32,
    tick: u32,
    wetness: f32,
    wade: world_flora.Wade,
    rain: f32,
    cam: [2]f32,
    view: [2]f32,
) usize {
    var n: usize = 0;
    var next_sorted: usize = 0;
    for (overworld.baked.props) |prop| {
        if (n == out.len) break;
        if (!engine_cull.is_flat(prop) or !engine_cull.casts_in(prop, cam, view)) continue;
        out[n] = prop;
        n += 1;
    }
    for (sorted.ground[0..@min(sorted.n_ground, out.len - n)]) |sprite| {
        out[n] = sprite;
        n += 1;
    }

    n += world_night.window_glass(out[n..], hour, cam, view);
    n += weather.splashes(out[n..], rain, tick, cam, view);
    n += weather.puddles(out[n..], wetness, cam, view);

    for (overworld.baked.props) |prop| {
        if (n == out.len) break;
        if (engine_cull.is_flat(prop) or !engine_cull.casts_in(prop, cam, view)) continue;
        const drawn = world_flora.shown(prop, wade) orelse continue;
        while (next_sorted < sorted.n and n < out.len and
            sorted.items[next_sorted].key <= engine_cull.bottom(prop))
        {
            out[n] = sorted.items[next_sorted].s;
            n += 1;
            next_sorted += 1;
        }
        if (n == out.len) break;
        out[n] = drawn;
        n += 1;
    }

    while (next_sorted < sorted.n and n < out.len) : (next_sorted += 1) {
        out[n] = sorted.items[next_sorted].s;
        n += 1;
    }
    return n;
}

fn add_blocks(
    out: []engine_shaders_layout.Sprite,
    blocks: []const engine_shaders_layout.Sprite,
    cam: [2]f32,
    view: [2]f32,
) usize {
    var n: usize = 0;
    for (blocks) |block| {
        if (n == out.len) break;
        if (!engine_cull.block_casts_in(block, cam, view)) continue;
        out[n] = block;
        n += 1;
    }
    return n;
}

fn add_markers(
    out: []engine_shaders_layout.Sprite,
    the_mobs: *const EntitiesMobs,
    tick: u32,
    cam: [2]f32,
    view: [2]f32,
) usize {
    var n: usize = 0;
    for (0..the_mobs.n) |i| {
        if (n == out.len or the_mobs.kind[i] != .tripod) continue;
        const marker = mobs_tripod.marker(the_mobs, i, cam, view, tick) orelse continue;
        out[n] = marker;
        n += 1;
    }
    return n;
}

test "props just outside the view stay in the list for their sun shadows" {
    var game = Game.init();
    game.teleport(56, 24);
    var buf: [2048]engine_shaders_layout.Sprite = undefined;
    const view = [2]f32{ 329, 180 };
    const cam = overworld.camera(camera.focus(&game.player, .{}), view);
    var off_screen: usize = 0;
    for (sprites(&buf, &game, .{}, cam, view, &.{}, &.{})) |sprite| {
        if (@as(engine_shaders_layout.Size, @bitCast(sprite.size)).screen) continue;
        try std.testing.expect(engine_cull.casts_in(sprite, cam, view));
        off_screen += @intFromBool(!engine_cull.visible(sprite, cam, view));
    }
    try std.testing.expect(off_screen > 0);
}

test "camera clamps and centers" {
    const t = std.testing;
    const map_w: f32 = world_grid.w * engine_shaders_layout.tile_px;
    try t.expectEqual([2]f32{ 0, 0 }, overworld.camera(.{ 10, 10 }, .{ 320, 180 }));
    try t.expectEqual([2]f32{ map_w - 320, 0 }, overworld.camera(.{ map_w, 0 }, .{ 320, 180 }));
    try t.expectEqual(
        [2]f32{ 500.5 - 160, 400 - 90 },
        overworld.camera(.{ 500.5, 400 }, .{ 320, 180 }),
    );
    try t.expectEqual((map_w - 4000) / 2, overworld.camera(.{ 0, 0 }, .{ 4000, 180 })[0]);
}

fn expect_flat_first(
    list: []const engine_shaders_layout.Sprite,
) !struct { flats: usize, world_part: usize } {
    var world_part: usize = 0;
    for (list) |sprite| {
        const size: engine_shaders_layout.Size = @bitCast(sprite.size);
        if (size.screen) break;
        world_part += 1;
    }
    var flats: usize = 0;
    while (flats < world_part and engine_cull.is_flat(list[flats])) flats += 1;
    try std.testing.expect(flats > 0);
    for (list[flats..world_part]) |sprite| try std.testing.expect(!engine_cull.is_flat(sprite));
    return .{ .flats = flats, .world_part = world_part };
}

test "sprites: flat ground first, standing back to front, the hud last" {
    var game = Game.init();
    game.weather_forced = .{};
    var buf: [2048]engine_shaders_layout.Sprite = undefined;
    const view = [2]f32{ 427, 180 };
    const cam = overworld.camera(camera.focus(&game.player, .{}), view);
    const list = sprites(&buf, &game, .{}, cam, view, &.{}, &.{});
    const order = try expect_flat_first(list);
    const flats, const world_part = .{ order.flats, order.world_part };
    const hearts = game.skilltree.max_health / fight_hp.heart;
    const hud_count = hearts + 6 * ui_hud.bar_pieces(game.skilltree.vessel) + 4 +
        art_props.items.pips.len;
    try std.testing.expectEqual(list.len - hud_count, world_part);
    for (flats + 1..world_part) |i|
        try std.testing.expect(engine_cull.bottom(list[i - 1]) <= engine_cull.bottom(list[i]));
}

test "sprites: a kite in the cast reach keeps its shadow and wire dots in the order" {
    var game = Game.init();
    game.weather_forced = .{};
    const kite_at = for (overworld.baked.mob_kinds, 0..) |kind, i| {
        if (kind == .kite) break game.mobs.middle(i);
    } else return error.NoKite;
    game.player.place(.{ kite_at[0] + 20, kite_at[1] - 26 });
    var buf: [2048]engine_shaders_layout.Sprite = undefined;
    const view = [2]f32{ 427, 180 };
    const cam = overworld.camera(camera.focus(&game.player, .{}), view);
    const list = sprites(&buf, &game, .{}, cam, view, &.{}, &.{});
    const flats = (try expect_flat_first(list)).flats;
    const wire: engine_shaders_layout.Cell = @bitCast(fx_particles.shape_cell(.dot, .snow, false));
    var wire_dots: usize = 0;
    for (list[0..flats]) |sprite| {
        const cell: engine_shaders_layout.Cell = @bitCast(sprite.cell);
        const wire_cell = cell.tx == wire.tx and cell.ty == wire.ty;
        wire_dots += @intFromBool(engine_cull.is_flat(sprite) and wire_cell);
    }
    try std.testing.expect(wire_dots > 0);
}

test "particles draw with the world, keyed by their ground y, inside the view" {
    var game = Game.init();
    game.weather_forced = .{};
    game.teleport(24, 30);
    var run: input_controls.Actions = .empty;
    run.insert(.right);
    run.insert(.run);
    for (0..40) |_| game.step(run);
    try std.testing.expect(game.parts.n > 0);
    var buf: [2048]engine_shaders_layout.Sprite = undefined;
    const view = [2]f32{ 320, 180 };
    const cam = overworld.camera(camera.focus(&game.player, .{}), view);
    var drawn: usize = 0;
    for (sprites(&buf, &game, .{}, cam, view, &.{}, &.{})) |sprite| {
        const cell: engine_shaders_layout.Cell = @bitCast(sprite.cell);
        const size: engine_shaders_layout.Size = @bitCast(sprite.size);
        if (cell.ty < 6 or cell.ty > 9 or size.screen) continue;
        drawn += 1;
    }
    try std.testing.expect(drawn > 0);
}

test {
    _ = world_clouds;
    _ = ui_skilltree_menu;
    _ = ui_binder;
    _ = mobs;
    _ = fight_fatigue;
    _ = @import("player/vampire.zig");
    _ = @import("fight/wellchain.zig");
    _ = world_lights;
}

/// the camera this frame: the focus on the player, shaken by hits
pub fn frame_cam(
    the_player: *const Player,
    juice: *const FxJuice,
    look: View,
    view: [2]f32,
) [2]f32 {
    const still = overworld.camera(camera.focus(the_player, look), view);
    const jolt = shake(juice);
    return .{ still[0] + jolt[0], still[1] + jolt[1] };
}

/// the frame the renderer draws: the sky's and the weather's light, the given sprites and
/// lights, the effect switches
pub fn frame(
    game: *const Game,
    cam: [2]f32,
    sprite_list: []const engine_shaders_layout.Sprite,
    light_list: []const engine_shaders_layout.Light,
    fx: Fx,
) engine_frame.Frame {
    const sky = game.weather();
    const day = .{ world_lighting.ambient(game.hour()), world_lighting.sun(game.hour()) };
    const lit = world_weather.light(sky, game.tick, day[0], day[1]);
    return .{
        .cam = cam,
        .time = game.tick,
        .palette = &palette.rgb,
        .ramps = &art_base_sheet.ramps,
        .glow = art_base_sheet.glow_mask,
        .warm = &art_base_sheet.warm,
        .clear_color = @backingInt(palette.Color.ink),
        .sprites = sprite_list,
        .ambient = lit.sky,
        .sun = if (fx.sun) lit.sun else .{ 0, 0, 0 },
        .sun_shadow = world_lighting.sun_shadow(game.hour()),
        .lights = light_list,
        .shadows = fx.shadows,
        .normals = fx.normals,
        .clouds = fx.clouds,
        .wind = fx.wind,
        .impact = fx.impact and game.juice.impact > 0,
        .fog = sky.of(.fog),
        .gust = sky.gusts(),
    };
}

/// the render effects a frame shows, all on in play (ctl fx switches them)
pub const Fx = struct {
    shadows: bool = true,
    normals: bool = true,
    sun: bool = true,
    clouds: bool = true,
    wind: bool = true,
    // impact frames on big hits (off for photosensitive players and frame tests)
    impact: bool = true,
};
