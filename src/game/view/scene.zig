//! what the renderer sees each frame: camera and the y sorted sprite list

const std = @import("std");
const engine_cull = @import("engine:cull.zig");
const engine_draw = @import("engine:draw.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const palette = @import("palette");
const world_lighting = @import("../world/lighting.zig");
const world_weather = @import("../world/weather.zig");
const overworld = @import("../overworld.zig");
const Game = @import("../Game.zig");
const input_control = @import("../input/control.zig");
const fx_particle = @import("../fx/particle.zig");
const world_flora = @import("../world/flora.zig");
const mob_tripod = @import("mob/tripod.zig");
const fight_glove = @import("fight/glove.zig");
const fight_zap = @import("fight/zap.zig");
const fight_thunder = @import("fight/thunder.zig");
const EngineSorted = @import("engine:Sorted.zig");
const key_bias = @import("key_bias.zig");
const camera = @import("camera.zig");
const form_vampire = @import("form/vampire.zig");
const fight_wellchain = @import("fight/wellchain.zig");
const fight_rewind = @import("fight/rewind.zig");
const entity_mob = @import("../entity/mob.zig");
const world_rain = @import("world/rain.zig");
const world_leaf = @import("world/leaf.zig");
const mob_kite = @import("mob/kite.zig");
const mob = @import("mob.zig");
const fight_fatigue = @import("fight/fatigue.zig");
const fight_numbers = @import("fight/numbers.zig");
const fight_status = @import("fight/status.zig");
const ui_hud = @import("ui/hud.zig");
const ui_window = @import("ui/window.zig");
const ui_skilltree_menu = @import("ui/skilltree_menu.zig");
const ui_binder = @import("ui/binder.zig");
const player = @import("player.zig");
const world_night = @import("world/night.zig");
const world_light = @import("world/light.zig");
const world_cloud = @import("world/cloud.zig");
const fight_effect = @import("fight/effect.zig");
const fight = @import("fight.zig");
const world_thing = @import("world/thing.zig");
const world_onlooker = @import("world/onlooker.zig");
const View = @import("../View.zig");
const art_prop = @import("../art/prop.zig");
const art_base_sheet = @import("../art/base/sheet.zig");
const world_grid = @import("../world/grid.zig");
const fight_hp = @import("../fight/hp.zig");
const FxJuice = @import("../fx/Juice.zig");
const Player = @import("../Player.zig");
const EntityMobs = @import("../entity/Mobs.zig");

pub const max_ui = 980;

// the frame's sorted list holds every drawer's most at once; the ground list the rewind's line
// over a kite's wire
const most_sorted = 192 + fx_particle.max + fx_particle.line_dots_most +
    entity_mob.max * (2 * mob.bar_w + 2) +
    entity_mob.max * fight_fatigue.sprites_most + mob_tripod.max_sprites +
    form_vampire.max_sprites + fight_zap.max_sprites + fight_wellchain.max_sprites +
    fight_glove.max_sprites + fight_numbers.max_sprites;
const most_ground = 192 + fight_thunder.max_sprites + fight_glove.max_ground;

comptime {
    std.debug.assert(mob_kite.max_wire_dots + 1 + fight_rewind.max_sprites <= most_ground);
}

pub fn shake(juice: *const FxJuice) [2]f32 {
    if (juice.shake == 0) return .{ 0, 0 };
    const side: f32 = if (juice.shake % 2 == 0) 1 else -1;
    return .{ side, if (juice.shake > 3) side * 0.5 else 0 };
}

// FIXME perf: decision (the user 2026-12-18): with uncapped frames the view rebuilds every sprite
//   from tick only state fps / 60 times a tick (50 identical rebuilds a tick at 3000 fps): the
//   scene build (0.055 ms) becomes the main cpu cost of a window frame
//   fix: build the tick only sprites (world, mobs, shots, effects, ui that reads tick state) once a
//   tick into a list kept on View, keyed by the tick; each frame copies that list and adds only the
//   interpolated parts (player blend, afterimages, rain, leaves, fireflies, the camera's sub pixel
//   offset), then sorts; the light list the same way (view/world/light.zig); after the art
//   resolution change, check what still moves between ticks; dump and restore never store the cache
//   (rebuilt on the next frame)
//   gain: the scene part at high fps drops to the per frame share; measure a window run's scene
//   part avg and p99 at uncapped fps before and after
pub fn sprites(
    out: []engine_shader_layout.Sprite,
    game: *const Game,
    look: View,
    cam: [2]f32,
    view: [2]f32,
    blocks: []const engine_shader_layout.Sprite,
    // sprites a dev tool lays over the world, before the hud (dev/stress.zig)
    extra: []const engine_shader_layout.Sprite,
) []engine_shader_layout.Sprite {
    if (game.windows.open(.skilltree)) {
        return out[0..ui_skilltree_menu.draw(out, &game.windows.skilltree, &game.skilltree, view)];
    }
    if (game.windows.open(.cards)) {
        return out[0..ui_binder.draw(out, &game.windows.cards, &game.cards, view)];
    }
    // FIXME perf: 116316 B of buffers: debug fills them with 0xaa every frame (~1.7 us,
    //   probe/micro-view/own), release opens a 121 KB stack frame; most_sorted (5175) is above what
    //   the frame can ever send (layout.max_sprites 4096 minus max_ui and cut_in_most)
    //   fix: a file level static var (sprites() is not reentrant, like Session.sprite_buf) and
    //   most_sorted capped at the reachable room
    //   gain: ~1.7 us a debug frame; release a smaller stack
    var buffers: EngineSorted.Buffers(most_sorted, most_ground) = .{};
    var sorted = buffers.sorted();
    const fight_seen = fight.seen(game, cam, view);
    const wade = player.add(&sorted, game, look, fight_seen);
    fight_effect.add_shots(&sorted, game);
    fight_effect.add_nova(&sorted, &game.ring);
    player.add_ripple(&sorted, &game.player, look);
    world_thing.add_objects(&sorted, &game.progress, &game.carry, cam, view);
    fight.add(&sorted, fight_seen);
    world_thing.add_dummy(&sorted, &game.dummy, cam, view);
    add_mobs(&sorted, game, cam, view);
    fight_numbers.add(&sorted, &game.mobs, &game.numbers, game.tick);
    world_thing.add_loose(&sorted, &game.parts, &game.carry, cam, view);
    world_thing.add_interactables(&sorted, &game.progress, cam, view);
    add_fireflies(&sorted, game.hour(), game.tick, look);
    world_thing.add_pickups(&sorted, &game.progress, cam, view);
    world_thing.add_laid(&sorted, &game.uses, cam, view);
    world_thing.add_heart_pieces(&sorted, &game.progress, cam, view);
    world_onlooker.add_princess(&sorted, &game.princess, &game.player, game.talk != null);
    sorted.sort();

    const room = out.len - max_ui - fight_glove.cut_in_most;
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
    n += world_cloud.draw(out[n..room], &game.clouds, &game.player, cam, view);

    const pour = sky.of(.rain) + sky.of(.storm) * world_rain.storm_pour;
    const now = @as(f32, @floatFromInt(game.tick)) + look.world_t;
    n += world_rain.drops(out[n..room], pour, now, cam, view);
    n += world_leaf.leaves(out[n..room], sky.of(.windy), now, cam, view);
    n += add_blocks(out[n..room], blocks, cam, view);
    const laid = @min(extra.len, room - n);
    @memcpy(out[n..][0..laid], extra[0..laid]);
    n += laid;
    n += add_markers(out[n..room], &game.mobs, game.tick, cam, view);
    n += fight_glove.add_cut_in(out[n..], &game.runs.glove, game.juice.hit_stop, view);

    n += ui_hud.draw(out[n..], game, look.pad_glyphs, view[1]);
    if (look.fps) |rate| n += ui_hud.fps(out[n..], view[0], rate);
    n += ui_window.draw(out[n..], game, look, view);
    return out[0..n];
}

// FIXME perf: flashed, limp_dy (a find), mob.sprite (kind switch, strips, runtime divs) and tinted
//   (6 finds) run for every mob before the casts_in cull below, though only a few of the up to 16
//   are near the view (the per tick list, FIXME at sprites, makes this once a tick)
//   fix: cull first from mobs.pos and a comptime per kind box, then build, tint and sag
//   gain: ~70 finds a frame for ~12 mobs off view: ~2.4 us release today, 0.1-0.2 us after the
//   Status fix
fn add_mobs(sorted: *EngineSorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    for (0..game.mobs.n) |i| {
        const flashed = game.runs.dreck.flashes(i);
        const sag = fight_status.limp_dy(&game.mobs, &game.statuses, game.tick, i);
        if (game.mobs.row(i).beam != null) {
            var chunks: [mob_tripod.max_sprites]engine_shader_layout.Sprite = undefined;
            const n_chunks, const beam_key = mob_tripod.beam_sprites(
                &chunks,
                &game.mobs,
                i,
                game.tick,
                sag,
            );
            for (chunks[0..n_chunks]) |chunk| sorted.add_keyed(chunk, beam_key);
            const drawn = mob_tripod.drawn(&game.mobs, game.tick, i);
            if (!engine_cull.casts_in(drawn.legs, cam, view)) continue;
            const key = engine_cull.feet(drawn.legs);
            sorted.add_keyed(
                fight_status.tinted(&game.statuses, game.tick, i, flashed, drawn.legs),
                key,
            );
            if (drawn.head) |head| {
                var sagged = fight_status.tinted(&game.statuses, game.tick, i, flashed, head);
                sagged.y += sag;
                sorted.add_keyed(sagged, key + key_bias.tripod_head);
            }
            if (drawn.lens) |lens| {
                var sagged = lens;
                sagged.y += sag;
                sorted.add_keyed(sagged, key + key_bias.tripod_lens);
            }
            mob.poise_bar(sorted, &game.mobs, i, key);
            fight_fatigue.add(sorted, &game.mobs, i, key, game.tick);
            fight_status.add(sorted, &game.mobs, &game.statuses, game.tick, i, key);
            continue;
        }
        const plain = mob.sprite(game, i);
        var sprite = fight_status.tinted(&game.statuses, game.tick, i, flashed, plain);
        if (!engine_cull.casts_in(sprite, cam, view)) continue;
        const key = engine_cull.feet(sprite);
        sprite.y += sag;
        sorted.add_keyed(sprite, key);
        mob.poise_bar(sorted, &game.mobs, i, key);
        fight_fatigue.add(sorted, &game.mobs, i, key, game.tick);
        fight_status.add(sorted, &game.mobs, &game.statuses, game.tick, i, key);
        if (game.mobs.row(i).winding) mob_kite.add_flight(sorted, &game.mobs, game.tick, i);
    }
}

fn add_fireflies(sorted: *EngineSorted, hour: f32, tick: u32, look: View) void {
    var flies: [world_night.max_fireflies][2]f32 = undefined;
    for (world_night.fireflies(hour, tick, look, &flies)) |fly| {
        sorted.add(engine_sheet_cell.sprite(fly[0], fly[1], art_prop.things.firefly, 1, 1));
    }
}

// FIXME perf: all 1037 baked props are walked twice a frame (flats, then standing), each paying
//   is_flat (an unpredictable branch: flats and standing interleave in bottom order) and casts_in,
//   though only 167-431 are in reach; the props are sorted by bottom already (overworld/bake.zig);
//   measured 1.1 us release, 16 us debug
//   fix: bake.zig writes flat_props and standing_props, each sorted by bottom; merge_world takes
//   each one's band: std.sort.partitionPoint for the first bottom past cam_y - cast_reach_y, stop
//   at bottom >= cam_y + view_y + reach_y + the tallest prop (80, asserted at bake); the merge
//   stays; add_blocks below walks all terrain blocks every frame: sort them by y once and band them
//   too; flats are culled with casts_in's 400 x 128 px reach though a flat's shadow reaches ~12 px:
//   cull flats by the view grown one tile (96-264 flats sent where 20-75 would do; the sprite list
//   in goldens changes, pixels not)
//   gain: 0.5-1 us release, 6-10 us debug; fewer instances in both passes
fn merge_world(
    out: []engine_shader_layout.Sprite,
    sorted: *const EngineSorted,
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
    n += world_rain.splashes(out[n..], rain, tick, cam, view);
    n += world_rain.puddles(out[n..], wetness, cam, view);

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
    out: []engine_shader_layout.Sprite,
    blocks: []const engine_shader_layout.Sprite,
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
    out: []engine_shader_layout.Sprite,
    the_mobs: *const EntityMobs,
    tick: u32,
    cam: [2]f32,
    view: [2]f32,
) usize {
    var n: usize = 0;
    for (0..the_mobs.n) |i| {
        if (n == out.len or the_mobs.kind[i] != .tripod) continue;
        const marker = mob_tripod.marker(the_mobs, i, cam, view, tick) orelse continue;
        out[n] = marker;
        n += 1;
    }
    return n;
}

test "props just outside the view stay in the list for their sun shadows" {
    var game = Game.init();
    game.teleport(56, 24);
    var buf: [2048]engine_shader_layout.Sprite = undefined;
    const view = [2]f32{ 329, 180 };
    const cam = camera.corner(&game.player, .{}, view);
    var off_screen: usize = 0;
    for (sprites(&buf, &game, .{}, cam, view, &.{}, &.{})) |sprite| {
        if (@as(engine_shader_layout.Size, @bitCast(sprite.size)).screen) continue;
        try std.testing.expect(engine_cull.casts_in(sprite, cam, view));
        off_screen += @intFromBool(!engine_cull.visible(sprite, cam, view));
    }
    try std.testing.expect(off_screen > 0);
}

test "camera clamps and centers" {
    const t = std.testing;
    const map_w: f32 = world_grid.w * engine_shader_layout.tile_px;
    try t.expectEqual([2]f32{ 0, 0 }, overworld.camera(.{ 10, 10 }, .{ 320, 180 }));
    try t.expectEqual([2]f32{ map_w - 320, 0 }, overworld.camera(.{ map_w, 0 }, .{ 320, 180 }));
    try t.expectEqual(
        [2]f32{ 500.5 - 160, 400 - 90 },
        overworld.camera(.{ 500.5, 400 }, .{ 320, 180 }),
    );
    try t.expectEqual((map_w - 4000) / 2, overworld.camera(.{ 0, 0 }, .{ 4000, 180 })[0]);
}

// a calm scene has no flat sprite drawn after the ground part (particles, rain, leaves): one
// there is ground drawn out of order
fn expect_ground_first(
    list: []const engine_shader_layout.Sprite,
) !struct { flats: usize, world_part: usize } {
    var world_part: usize = 0;
    for (list) |sprite| {
        const size: engine_shader_layout.Size = @bitCast(sprite.size);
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
    var buf: [2048]engine_shader_layout.Sprite = undefined;
    const view = [2]f32{ 427, 180 };
    const cam = camera.corner(&game.player, .{}, view);
    const list = sprites(&buf, &game, .{}, cam, view, &.{}, &.{});
    const order = try expect_ground_first(list);
    const flats, const world_part = .{ order.flats, order.world_part };
    const hearts = game.skilltree.max_health / fight_hp.heart;
    const hud_count = hearts + 6 * ui_hud.bar_pieces(game.skilltree.vessel) + 4 +
        art_prop.items.pips.len;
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
    var buf: [2048]engine_shader_layout.Sprite = undefined;
    const view = [2]f32{ 427, 180 };
    const cam = camera.corner(&game.player, .{}, view);
    const list = sprites(&buf, &game, .{}, cam, view, &.{}, &.{});
    const flats = (try expect_ground_first(list)).flats;
    const wire: engine_shader_layout.Cell = @bitCast(fx_particle.shape_cell(.dot, .snow, false));
    var wire_dots: usize = 0;
    for (list[0..flats]) |sprite| {
        const cell: engine_shader_layout.Cell = @bitCast(sprite.cell);
        const wire_cell = cell.tx == wire.tx and cell.ty == wire.ty;
        wire_dots += @intFromBool(engine_cull.is_flat(sprite) and wire_cell);
    }
    try std.testing.expect(wire_dots > 0);
}

test "particles draw with the world, keyed by their ground y, inside the view" {
    var game = Game.init();
    game.weather_forced = .{};
    game.teleport(24, 30);
    var run: input_control.Actions = .empty;
    run.insert(.right);
    run.insert(.run);
    for (0..40) |_| game.step(run);
    try std.testing.expect(game.parts.n > 0);
    var buf: [2048]engine_shader_layout.Sprite = undefined;
    const view = [2]f32{ 320, 180 };
    const cam = camera.corner(&game.player, .{}, view);
    var drawn: usize = 0;
    for (sprites(&buf, &game, .{}, cam, view, &.{}, &.{})) |sprite| {
        const cell: engine_shader_layout.Cell = @bitCast(sprite.cell);
        const size: engine_shader_layout.Size = @bitCast(sprite.size);
        if (cell.ty < 6 or cell.ty > 9 or size.screen) continue;
        drawn += 1;
    }
    try std.testing.expect(drawn > 0);
}

test {
    _ = world_cloud;
    _ = ui_skilltree_menu;
    _ = ui_binder;
    _ = mob;
    _ = fight_fatigue;
    _ = @import("form.zig");
    _ = fight;
    _ = world_light;
}

/// focused on the player, shaken by hits
pub fn frame_cam(
    the_player: *const Player,
    juice: *const FxJuice,
    look: View,
    view: [2]f32,
) [2]f32 {
    const still = camera.corner(the_player, look, view);
    const jolt = shake(juice);
    return .{ still[0] + jolt[0], still[1] + jolt[1] };
}

/// the frame the renderer draws: the sky's and the weather's light, the given sprites and
/// lights, the effect switches
pub fn frame(
    game: *const Game,
    cam: [2]f32,
    sprite_list: []const engine_shader_layout.Sprite,
    light_list: []const engine_shader_layout.Light,
    fx: Fx,
) engine_draw.Frame {
    const sky = game.weather();
    const day = .{ world_lighting.ambient(game.hour()), world_lighting.sun(game.hour()) };
    const lit = world_weather.light(sky, game.tick, day[0], day[1]);
    // the full count's cut in dims the world under its banner: no sun (by day a ramp step down,
    // the mockup's dark palette), no lamps
    const dimmed = game.runs.glove.cut_in;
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
        .sun = if (fx.sun and !dimmed) lit.sun else .{ 0, 0, 0 },
        .sun_shadow = world_lighting.sun_shadow(game.hour()),
        .lights = if (dimmed) &.{} else light_list,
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
