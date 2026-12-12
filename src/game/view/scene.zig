//! what the renderer sees each frame: camera and the y sorted sprite list

const std = @import("std");
const engine = @import("engine");
const palette = @import("palette");
const lighting = @import("../world/lighting.zig");
const weather_light = @import("../world/weather.zig");
const overworld = @import("../world/overworld.zig");
const Game = @import("../Game.zig");
const controls = @import("../input/controls.zig");
const particles = @import("../fx/particles.zig");
const flora = @import("../world/flora.zig");
const tripod = @import("mobs/tripod.zig");
const zaps = @import("fight/zaps.zig");
const wellchain = @import("fight/wellchain.zig");
const thunder = @import("fight/thunder.zig");
const Sorted = @import("Sorted.zig");
const weather = @import("world/weather.zig");
const kite = @import("mobs/kite.zig");
const mob = @import("mobs.zig");
const fatigue = @import("fight/fatigue.zig");
const status = @import("fight/status.zig");
const lettering = @import("ui/lettering.zig");
const hud = @import("ui/hud.zig");
const windows = @import("ui/windows.zig");
const skilltree_menu = @import("ui/skilltree_menu.zig");
const binder = @import("ui/binder.zig");
const player_sprites = @import("player.zig");
const night = @import("world/night.zig");
const lights = @import("world/lights.zig");
const clouds = @import("world/clouds.zig");
const effects = @import("fight/effects.zig");
const hedge_view = @import("fight/hedge.zig");
const boulderhead_view = @import("fight/boulderhead.zig");
const things = @import("world/things.zig");
const princess = @import("world/princess.zig");

const View = @import("../View.zig");

pub const min_view_w = @import("engine").frame.base_view[0];
pub const view_h = 180;

pub const max_ui = 960;

pub fn shake(game: *const Game) [2]f32 {
    if (game.shake == 0) return .{ 0, 0 };
    const side: f32 = if (game.shake % 2 == 0) 1 else -1;
    return .{ side, if (game.shake > 3) side * 0.5 else 0 };
}

pub fn focus(game: *const Game, look: View) [2]f32 {
    const p = player_look.sprite_at(&game.player, look.draw_t);
    return .{ p.x + engine.layout.tile_px / 2, p.y + engine.layout.tile_px };
}

pub fn sprites(
    out: []engine.layout.Sprite,
    game: *const Game,
    look: View,
    cam: [2]f32,
    view: [2]f32,
    blocks: []const engine.layout.Sprite,
    // sprites a dev tool lays over the world, before the hud (dev/stress.zig)
    extra: []const engine.layout.Sprite,
) []engine.layout.Sprite {
    if (game.open(.skilltree)) return out[0..skilltree_menu.draw(out, game, view)];
    if (game.open(.cards)) return out[0..binder.draw(out, game, view)];
    var sorted: Sorted = .{};
    const wade = player_sprites.add(&sorted, game, look);
    effects.add_shots(&sorted, game);
    effects.add_nova(&sorted, game);
    player_sprites.add_ripple(&sorted, game, look);
    things.add_objects(&sorted, game, cam, view);
    hedge_view.add_hedges(&sorted, game, cam, view);
    boulderhead_view.add_spikes(&sorted, game, cam, view);
    boulderhead_view.add_roll(&sorted, game, cam, view);
    zaps.add(&sorted, game);
    thunder.add(&sorted, game);
    effects.add_fire_circle(&sorted, game);
    things.add_dummy(&sorted, game, cam, view);
    add_mobs(&sorted, game, cam, view);
    things.add_loose(&sorted, game, cam, view);
    things.add_interactables(&sorted, game, cam, view);
    add_fireflies(&sorted, game, look);
    things.add_pickups(&sorted, game, cam, view);
    things.add_laid(&sorted, game, cam, view);
    things.add_heart_pieces(&sorted, game, cam, view);
    princess.add_princess(&sorted, game);
    sorted.sort();

    const room = out.len - max_ui;
    const sky = game.weather();
    var n = merge_world(out[0..room], &sorted, game, wade, sky.rain(), cam, view);
    n += clouds.draw(out[n..room], game, cam, view);

    const pour = sky.of(.rain) + sky.of(.storm) * weather.storm_pour;
    const now = @as(f32, @floatFromInt(game.tick)) + look.world_t;
    n += weather.drops(out[n..room], pour, now, cam, view);
    n += weather.leaves(out[n..room], sky.of(.windy), now, cam, view);
    n += add_blocks(out[n..room], blocks, cam, view);
    const laid = @min(extra.len, room - n);
    @memcpy(out[n..][0..laid], extra[0..laid]);
    n += laid;
    n += add_markers(out[n..room], game, cam, view);

    n += hud.draw(out[n..], game, look.pad_glyphs, view[1]);
    if (look.fps) |rate| n += hud.fps(out[n..], view[0], rate);
    n += windows.draw(out[n..], game, look, view);
    return out[0..n];
}

// the moon sword's mist: puffs spread across the cloud, sinking a little; they go from snow to
// sky to a dithered blue with a purple underside, the outer ones fading out first

// px from a spike cell's top down to its foot (the drawn cells stand on it)

// px the stone rolls a furrow turn, its cell's top over its foot, its eye over the ground, the
// hands ahead of and over the feet
// the stone rolls along the spikes' line: it and its rope sort over every one of the run's,
// the tall ones nearest the viewer too, read in front
const art_hud = @import("../art/hud.zig");
const art_props = @import("../art/props.zig");
const art_sheet = @import("../art/base/sheet.zig");
const combat = @import("../fight/combat.zig");
const terrain = @import("../world/overworld/terrain.zig");
const grid = @import("../world/overworld/grid.zig");
const player_look = @import("../player/look.zig");

fn add_mobs(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    for (0..game.mobs.n) |i| {
        if (game.mobs.kind[i] == .tripod) {
            var chunks: [tripod.max_sprites]engine.layout.Sprite = undefined;
            const r = &game.mobs;
            const n_chunks, const beam_key = tripod.beam_sprites(&chunks, r, i, game.tick);
            for (chunks[0..n_chunks]) |s| sorted.add_keyed(s, beam_key);
            const drawn = tripod.drawn(game, i);
            if (!engine.cull.casts_in(drawn.legs, cam, view)) continue;
            const key = engine.cull.feet(drawn.legs);
            sorted.add_keyed(status.tinted(game, i, drawn.legs), key);
            if (drawn.head) |h| {
                sorted.add_keyed(status.tinted(game, i, h), key + Sorted.key_bias.tripod_head);
            }
            if (drawn.lens) |l| sorted.add_keyed(l, key + Sorted.key_bias.tripod_lens);
            mob.poise_bar(sorted, &game.mobs, i, key);
            fatigue.add(sorted, &game.mobs, i, key, game.tick);
            status.add(sorted, game, i, key);
            continue;
        }
        const sp = status.tinted(game, i, mob.sprite(game, i));
        if (!engine.cull.casts_in(sp, cam, view)) continue;
        sorted.add_keyed(sp, engine.cull.feet(sp));
        mob.poise_bar(sorted, &game.mobs, i, engine.cull.feet(sp));
        fatigue.add(sorted, &game.mobs, i, engine.cull.feet(sp), game.tick);
        status.add(sorted, game, i, engine.cull.feet(sp));
        if (game.mobs.kind[i] == .kite) kite.add_flight(sorted, game, i);
    }
}

fn add_fireflies(sorted: *Sorted, game: *const Game, look: View) void {
    var flies: [night.max_fireflies][2]f32 = undefined;
    for (night.fireflies(game, look, &flies)) |fly| {
        sorted.add(engine.cell.sprite(fly[0], fly[1], art_props.things.firefly, 1, 1));
    }
}

fn merge_world(
    out: []engine.layout.Sprite,
    sorted: *const Sorted,
    game: *const Game,
    wade: flora.Wade,
    rain: f32,
    cam: [2]f32,
    view: [2]f32,
) usize {
    var n: usize = 0;
    var dyn_next: usize = 0;
    for (game.overworld.props) |prop| {
        if (n == out.len) break;
        if (!engine.cull.is_flat(prop) or !engine.cull.casts_in(prop, cam, view)) continue;
        out[n] = prop;
        n += 1;
    }
    for (sorted.ground[0..@min(sorted.n_ground, out.len - n)]) |s| {
        out[n] = s;
        n += 1;
    }

    n += night.window_glass(out[n..], game, cam, view);
    n += weather.splashes(out[n..], rain, game.tick, cam, view);
    n += weather.puddles(out[n..], game, cam, view);

    for (game.overworld.props) |prop| {
        if (n == out.len) break;
        if (engine.cull.is_flat(prop) or !engine.cull.casts_in(prop, cam, view)) continue;
        const drawn = flora.shown(prop, wade) orelse continue;
        while (dyn_next < sorted.n and n < out.len and
            sorted.items[dyn_next].key <= engine.cull.bottom(prop))
        {
            out[n] = sorted.items[dyn_next].s;
            n += 1;
            dyn_next += 1;
        }
        if (n == out.len) break;
        out[n] = drawn;
        n += 1;
    }

    while (dyn_next < sorted.n and n < out.len) : (dyn_next += 1) {
        out[n] = sorted.items[dyn_next].s;
        n += 1;
    }
    return n;
}

fn add_blocks(
    out: []engine.layout.Sprite,
    blocks: []const engine.layout.Sprite,
    cam: [2]f32,
    view: [2]f32,
) usize {
    var n: usize = 0;
    for (blocks) |b| {
        if (n == out.len) break;
        if (!engine.cull.block_casts_in(b, cam, view)) continue;
        out[n] = b;
        n += 1;
    }
    return n;
}

fn add_markers(out: []engine.layout.Sprite, game: *const Game, cam: [2]f32, view: [2]f32) usize {
    var n: usize = 0;
    for (0..game.mobs.n) |i| {
        if (n == out.len or game.mobs.kind[i] != .tripod) continue;
        const s = tripod.marker(&game.mobs, i, cam, view, game.tick) orelse continue;
        out[n] = s;
        n += 1;
    }
    return n;
}

test "props just outside the view stay in the list for their sun shadows" {
    var g = Game.init(&overworld.baked);
    g.teleport(56, 24);
    var buf: [2048]engine.layout.Sprite = undefined;
    const view = [2]f32{ 329, 180 };
    const cam = overworld.camera(focus(&g, .{}), view);
    var off_screen: usize = 0;
    for (sprites(&buf, &g, .{}, cam, view, &.{}, &.{})) |s| {
        if (@as(engine.layout.Size, @bitCast(s.size)).screen) continue;
        try std.testing.expect(engine.cull.casts_in(s, cam, view));
        off_screen += @intFromBool(!engine.cull.visible(s, cam, view));
    }
    try std.testing.expect(off_screen > 0);
}

test "camera clamps and centers" {
    const t = std.testing;
    const map_w: f32 = grid.w * engine.layout.tile_px;
    try t.expectEqual([2]f32{ 0, 0 }, overworld.camera(.{ 10, 10 }, .{ 320, 180 }));
    try t.expectEqual([2]f32{ map_w - 320, 0 }, overworld.camera(.{ map_w, 0 }, .{ 320, 180 }));
    try t.expectEqual(
        [2]f32{ 500.5 - 160, 400 - 90 },
        overworld.camera(.{ 500.5, 400 }, .{ 320, 180 }),
    );
    try t.expectEqual((map_w - 4000) / 2, overworld.camera(.{ 0, 0 }, .{ 4000, 180 })[0]);
}

fn expect_flat_first(
    list: []const engine.layout.Sprite,
) !struct { flats: usize, world_part: usize } {
    var world_part: usize = 0;
    for (list) |s| {
        const size: engine.layout.Size = @bitCast(s.size);
        if (size.screen) break;
        world_part += 1;
    }
    var flats: usize = 0;
    while (flats < world_part and engine.cull.is_flat(list[flats])) flats += 1;
    try std.testing.expect(flats > 0);
    for (list[flats..world_part]) |sp| try std.testing.expect(!engine.cull.is_flat(sp));
    return .{ .flats = flats, .world_part = world_part };
}

test "sprites: flat ground first, standing back to front, the hud last" {
    var g = Game.init(&overworld.baked);
    g.weather_forced = .{};
    var buf: [2048]engine.layout.Sprite = undefined;
    const view = [2]f32{ 427, 180 };
    const list = sprites(&buf, &g, .{}, overworld.camera(focus(&g, .{}), view), view, &.{}, &.{});
    const order = try expect_flat_first(list);
    const flats, const world_part = .{ order.flats, order.world_part };
    const hearts = g.skilltree.max_health / 2;
    const hud_count = hearts + 2 * hud.bar_pieces(
        g.skilltree.stamina_max,
    ) + 4 * art_hud.stamina.pieces +
        4 + art_props.items.pips.len;
    try std.testing.expectEqual(list.len - hud_count, world_part);
    for (flats + 1..world_part) |i|
        try std.testing.expect(engine.cull.bottom(list[i - 1]) <= engine.cull.bottom(list[i]));
}

test "sprites: a kite in the cast reach keeps its shadow and wire dots in the order" {
    var g = Game.init(&overworld.baked);
    g.weather_forced = .{};
    const kite_at = for (overworld.baked.mob_kinds, 0..) |kind, i| {
        if (kind == .kite) break g.mobs.middle(i);
    } else return error.NoKite;
    g.player.place(.{ kite_at[0] + 20, kite_at[1] - 26 });
    var buf: [2048]engine.layout.Sprite = undefined;
    const view = [2]f32{ 427, 180 };
    const list = sprites(&buf, &g, .{}, overworld.camera(focus(&g, .{}), view), view, &.{}, &.{});
    const flats = (try expect_flat_first(list)).flats;
    const wire: engine.layout.Cell = @bitCast(particles.shape_cell(.dot, .snow, false));
    var wire_dots: usize = 0;
    for (list[0..flats]) |sp| {
        const c: engine.layout.Cell = @bitCast(sp.cell);
        wire_dots += @intFromBool(engine.cull.is_flat(sp) and c.tx == wire.tx and c.ty == wire.ty);
    }
    try std.testing.expect(wire_dots > 0);
}

test "particles draw with the world, keyed by their ground y, inside the view" {
    var g = Game.init(&overworld.baked);
    g.weather_forced = .{};
    g.teleport(24, 30);
    var run: controls.Actions = .empty;
    run.insert(.right);
    run.insert(.run);
    for (0..40) |_| g.step(run);
    try std.testing.expect(g.parts.n > 0);
    var buf: [2048]engine.layout.Sprite = undefined;
    const view = [2]f32{ 320, 180 };
    const cam = overworld.camera(focus(&g, .{}), view);
    var drawn: usize = 0;
    for (sprites(&buf, &g, .{}, cam, view, &.{}, &.{})) |s| {
        const c: engine.layout.Cell = @bitCast(s.cell);
        if (c.ty < 6 or c.ty > 9 or @as(engine.layout.Size, @bitCast(s.size)).screen) continue;
        drawn += 1;
    }
    try std.testing.expect(drawn > 0);
}

test {
    _ = clouds;
    _ = skilltree_menu;
    _ = binder;
    _ = mob;
    _ = fatigue;
    _ = @import("player/vampire.zig");
    _ = @import("fight/wellchain.zig");
    _ = lights;
}

/// the camera this frame: the focus on the player, shaken by hits
pub fn frame_cam(game: *const Game, look: View, view: [2]f32) [2]f32 {
    const still = overworld.camera(focus(game, look), view);
    const jolt = shake(game);
    return .{ still[0] + jolt[0], still[1] + jolt[1] };
}

/// the frame the renderer draws: the sky's and the weather's light, the given sprites and
/// lights, the effect switches
pub fn frame(
    game: *const Game,
    cam: [2]f32,
    sprite_list: []const engine.layout.Sprite,
    light_list: []const engine.layout.Light,
    fx: Fx,
) engine.frame.Frame {
    const wx = game.weather();
    const day = .{ lighting.ambient(game.hour()), lighting.sun(game.hour()) };
    const lit = weather_light.light(wx, game.tick, day[0], day[1]);
    return .{
        .cam = cam,
        .time = game.tick,
        .palette = &palette.rgb,
        .ramps = &art_sheet.ramps,
        .glow = art_sheet.glow_mask,
        .warm = &art_sheet.warm,
        .clear_color = @backingInt(palette.Color.ink),
        .sprites = sprite_list,
        .ambient = lit.sky,
        .sun = if (fx.sun) lit.sun else .{ 0, 0, 0 },
        .sun_shadow = lighting.sun_shadow(game.hour()),
        .lights = light_list,
        .shadows = fx.shadows,
        .normals = fx.normals,
        .clouds = fx.clouds,
        .wind = fx.wind,
        .impact = fx.impact and game.impact > 0,
        .fog = wx.of(.fog),
        .gust = wx.gusts(),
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
