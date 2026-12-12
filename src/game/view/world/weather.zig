//! rain streaks and splashes, puddles and windblown leaves over the view

const std = @import("std");
const overworld = @import("../../world/overworld.zig");
const Game = @import("../../Game.zig");
const scene = @import("../scene.zig");
const art_props = @import("../../art/props.zig");
const engine = @import("engine");

pub const max_drops = 90;
pub const storm_pour = 1.6;
const rain_spread = 4096;
const rain_sideways = 3;
const rain_margin = 16.0;

const splash_scale = 1024;
const cell_id_x = 7919;
const cell_id_y = 104729;
const splash_cell = 32;
const splash_share = 0.7;
const splash_ticks = 8;
const fall_px = 5.0;

pub const max_leaves = 36;
const leaf_px = 2.5;
const leaf_bob = 6.0;
const tumble_ticks = 5;
const leaf_fall_ratio = 6;
const leaf_bob_rate = 0.08;

fn rain_hash(i: usize, salt: u32) u32 {
    var v = @as(u32, @intCast(i)) *% 0x9E3779B1 +% salt *% 0x85EBCA77;
    v = (v ^ v >> 15) *% 0x2C1B3C6D;
    return v ^ v >> 12;
}

pub fn drops(out: []engine.layout.Sprite, rain: f32, t: f32, cam: [2]f32, view: [2]f32) usize {
    const count = @min(out.len, @as(usize, @intFromFloat(@round(rain * max_drops))));
    const span = [2]f32{ view[0] + 2 * rain_margin, view[1] + 2 * rain_margin };
    for (out[0..count], 0..) |*s, i| {
        const x0: f32 = @floatFromInt(rain_hash(i, 1) % rain_spread);
        const y0: f32 = @floatFromInt(rain_hash(i, 2) % rain_spread);
        const x = @mod(x0 - t * fall_px / rain_sideways, span[0]);
        const y = @mod(y0 + t * fall_px, span[1]);
        const at = [2]f32{ cam[0] - rain_margin + x, cam[1] - rain_margin + y };
        s.* = engine.cell.flat(engine.cell.sprite(at[0], at[1], art_props.weather.drop, 1, 1));
    }

    return count;
}

pub fn splashes(
    out: []engine.layout.Sprite,
    rain: f32,
    tick: u32,
    cam: [2]f32,
    view: [2]f32,
) usize {
    if (rain <= 0) return 0;
    const cell: f32 = splash_cell;
    const first = [2]i32{
        @intFromFloat(@floor((cam[0] - engine.layout.tile_px) / cell)),
        @intFromFloat(@floor((cam[1] - engine.layout.tile_px) / cell)),
    };

    const last = [2]i32{
        @intFromFloat(@floor((cam[0] + view[0]) / cell)),
        @intFromFloat(@floor((cam[1] + view[1]) / cell)),
    };

    const share: u32 = @intFromFloat(rain * splash_share * splash_scale);
    var n: usize = 0;
    var cy = first[1];
    while (cy <= last[1]) : (cy += 1) {
        var cx = first[0];
        while (cx <= last[0]) : (cx += 1) {
            if (n == out.len) return n;
            const id_x = @as(u32, @bitCast(cx)) *% cell_id_x;
            const id: usize = id_x +% @as(u32, @bitCast(cy)) *% cell_id_y;
            const life = tick + rain_hash(id, 6) % splash_ticks;
            const spot = life / splash_ticks;
            if (rain_hash(id, spot +% 13) % splash_scale >= share) continue;
            const x: f32 = @floatFromInt(rain_hash(id, spot) % splash_cell);
            const y: f32 = @floatFromInt(rain_hash(id, spot +% 7) % splash_cell);
            const phase = life % splash_ticks * art_props.weather.splash.len / splash_ticks;
            const corner = [2]f32{ @floatFromInt(cx), @floatFromInt(cy) };
            const at = [2]f32{ corner[0] * cell + x, corner[1] * cell + y };
            out[n] = engine.cell.flat(
                engine.cell.sprite(at[0], at[1], art_props.weather.splash[phase], 1, 1),
            );
            n += 1;
        }
    }

    return n;
}

pub fn puddles(out: []engine.layout.Sprite, game: *const Game, cam: [2]f32, view: [2]f32) usize {
    var n: usize = 0;
    const w = game.overworld;
    for (w.puddle_pos, w.puddle_fill, 0..) |p, fill, i| {
        if (n == out.len) break;
        if (game.vitals.wetness < fill) continue;
        const c = art_props.weather.puddle[i % art_props.weather.puddle.len];
        const s = engine.cell.flat(engine.cell.sprite(p[0], p[1], c, 1, 1));
        if (!engine.cull.visible(s, cam, view)) continue;
        out[n] = s;
        n += 1;
    }

    return n;
}

pub fn leaves(out: []engine.layout.Sprite, windy: f32, t: f32, cam: [2]f32, view: [2]f32) usize {
    const count = @min(out.len, @as(usize, @intFromFloat(@round(windy * max_leaves))));
    const span = [2]f32{ view[0] + 2 * rain_margin, view[1] + 2 * rain_margin };
    for (out[0..count], 0..) |*s, i| {
        const fi: f32 = @floatFromInt(i);
        const x0: f32 = @floatFromInt(rain_hash(i, 3) % rain_spread);
        const y0: f32 = @floatFromInt(rain_hash(i, 4) % rain_spread);
        const x = @mod(x0 - t * leaf_px, span[0]);
        const fall = @mod(y0 + t * leaf_px / leaf_fall_ratio, span[1]);
        const y = fall + @sin(t * leaf_bob_rate + fi) * leaf_bob;
        const turn = (@as(
            usize,
            @intFromFloat(t),
        ) / tumble_ticks + i) % art_props.weather.leaf_frames;
        const tx = art_props.weather.leaf[i % 2] + turn;
        var c: engine.layout.Cell = @bitCast(
            engine.cell.at(@intCast(tx), art_props.weather.leaf_ty),
        );
        c.flip = i % 3 == 0;
        const at = [2]f32{ @floor(cam[0] - rain_margin + x), @floor(cam[1] - rain_margin + y) };
        s.* = engine.cell.flat(engine.cell.sprite(at[0], at[1], @bitCast(c), 1, 1));
    }

    return count;
}

test "rain falls as drops over the view and splashes on the ground, none when clear" {
    const t = std.testing;
    var g = Game.init(&overworld.baked);
    var buf: [2048]engine.layout.Sprite = undefined;
    const view = [2]f32{ 427, 180 };
    const cam = overworld.camera(scene.focus(&g, .{}), view);
    const count = struct {
        fn f(list: []const engine.layout.Sprite, c: u32) usize {
            var n: usize = 0;
            for (list) |s| n += @intFromBool(s.cell == c);
            return n;
        }
    }.f;
    g.weather_forced = .{};
    const dry = scene.sprites(&buf, &g, .{}, cam, view, &.{}, &.{});
    try t.expectEqual(@as(usize, 0), count(dry, art_props.weather.drop));
    g.weather_forced = .{ .kind = .rain, .strength = 1 };
    const wet = scene.sprites(&buf, &g, .{}, cam, view, &.{}, &.{});
    try t.expectEqual(@as(usize, max_drops), count(wet, art_props.weather.drop));
    var splashed: usize = 0;
    for (art_props.weather.splash) |c| splashed += count(wet, c);
    try t.expect(splashed > 20 and splashed < 100);
    for (wet) |s| if (s.cell == art_props.weather.drop) {
        try t.expect(s.x >= cam[0] - rain_margin and s.x < cam[0] + view[0] + rain_margin);
        try t.expect(engine.cull.is_flat(s));
    };
    var a: [256]engine.layout.Sprite = undefined;
    var b: [256]engine.layout.Sprite = undefined;
    const here = a[0..splashes(&a, 1, 50, .{ 300, 300 }, view)];
    const there = b[0..splashes(&b, 1, 50, .{ 307, 296 }, view)];
    var kept: usize = 0;
    for (here) |s| for (there) |o| {
        kept += @intFromBool(s.x == o.x and s.y == o.y and s.cell == o.cell);
    };
    try t.expect(kept + 12 > here.len and kept > 20);
}

test "puddles fill with the wet, leaves fly only in a windy spell" {
    const t = std.testing;
    var g = Game.init(&overworld.baked);
    g.weather_forced = .{};
    var buf: [2432]engine.layout.Sprite = undefined;
    const view = [2]f32{ 4000, 4000 };
    const cam = [2]f32{ 0, 0 };
    const count = struct {
        fn f(list: []const engine.layout.Sprite) usize {
            var n: usize = 0;
            for (list) |s| for (art_props.weather.puddle) |c| {
                n += @intFromBool(s.cell == c);
            };
            return n;
        }
    }.f;
    const dry = scene.sprites(&buf, &g, .{}, cam, view, &.{}, &.{});
    try t.expectEqual(@as(usize, 0), count(dry));
    g.vitals.wetness = 0.5;
    const some = count(scene.sprites(&buf, &g, .{}, cam, view, &.{}, &.{}));
    g.vitals.wetness = 1;
    const all = count(scene.sprites(&buf, &g, .{}, cam, view, &.{}, &.{}));
    try t.expect(some > 0 and some < all and all == overworld.baked.puddle_pos.len);
    var leaves_seen: usize = 0;
    for (scene.sprites(&buf, &g, .{}, cam, view, &.{}, &.{})) |s| {
        const c: engine.layout.Cell = @bitCast(s.cell);
        const leaf_row = c.ty == art_props.weather.leaf_ty;
        const in_strip = c.tx >= art_props.weather.leaf[0] and
            c.tx < art_props.weather.leaf[1] + art_props.weather.leaf_frames;
        leaves_seen += @intFromBool(leaf_row and in_strip);
    }
    try t.expectEqual(@as(usize, 0), leaves_seen);
    g.weather_forced = .{ .kind = .windy, .strength = 1 };
    leaves_seen = 0;
    for (scene.sprites(&buf, &g, .{}, cam, view, &.{}, &.{})) |s| {
        const c: engine.layout.Cell = @bitCast(s.cell);
        const leaf_row = c.ty == art_props.weather.leaf_ty;
        const in_strip = c.tx >= art_props.weather.leaf[0] and
            c.tx < art_props.weather.leaf[1] + art_props.weather.leaf_frames;
        leaves_seen += @intFromBool(leaf_row and in_strip);
    }
    try t.expectEqual(@as(usize, max_leaves), leaves_seen);
}
