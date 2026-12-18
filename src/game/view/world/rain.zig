//! rain streaks and splashes, and puddles over the view

const std = @import("std");
const overworld = @import("../../overworld.zig");
const Game = @import("../../Game.zig");
const camera = @import("../camera.zig");
const art_prop = @import("../../art/prop.zig");
const EngineRng = @import("engine:Rng.zig");
const engine_cull = @import("engine:cull.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");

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

fn rain_hash(i: usize, salt: u32) u32 {
    return EngineRng.mix(@intCast(i), salt);
}

pub fn drops(
    out: []engine_shader_layout.Sprite,
    rain: f32,
    time: f32,
    cam: [2]f32,
    view: [2]f32,
) usize {
    const count = @min(out.len, @as(usize, @intFromFloat(@round(rain * max_drops))));
    const span = [2]f32{ view[0] + 2 * rain_margin, view[1] + 2 * rain_margin };
    for (out[0..count], 0..) |*sprite, i| {
        const start_x: f32 = @floatFromInt(rain_hash(i, 1) % rain_spread);
        const start_y: f32 = @floatFromInt(rain_hash(i, 2) % rain_spread);
        // FIXME perf: an f32 @mod is a compiler_rt fmodf call (call fmodf@PLT in the asm), 2 a drop
        //   (144 in a storm), and fmodf slows as the tick grows: measured 144 drops release 10.2k
        //   tsc at tick 100, 14.5k at 3 h (2.6-3.7 us); the floor form 0.67k
        //   fix: wrap the time term once a frame (off = @mod(time * k, span)), per drop v = start +
        //   off; v - @floor(v * inv_span) * span with the reciprocal hoisted; the same in leaf.zig
        //   gain: 2-3.5 us a rain frame (4-7 % of the scene build), ~0.6 us windy; only sub px
        //   rounding moves: check the rain and leaf goldens
        const x = @mod(start_x - time * fall_px / rain_sideways, span[0]);
        const y = @mod(start_y + time * fall_px, span[1]);
        const at = [2]f32{ cam[0] - rain_margin + x, cam[1] - rain_margin + y };
        sprite.* = engine_sheet_cell.flat(engine_sheet_cell.sprite(
            at[0],
            at[1],
            art_prop.weather.drop,
            1,
            1,
        ));
    }

    return count;
}

pub fn splashes(
    out: []engine_shader_layout.Sprite,
    rain: f32,
    tick: u32,
    cam: [2]f32,
    view: [2]f32,
) usize {
    if (rain <= 0) return 0;
    const cell_px: f32 = splash_cell;
    const first = [2]i32{
        @intFromFloat(@floor((cam[0] - engine_shader_layout.tile_px) / cell_px)),
        @intFromFloat(@floor((cam[1] - engine_shader_layout.tile_px) / cell_px)),
    };

    const last = [2]i32{
        @intFromFloat(@floor((cam[0] + view[0]) / cell_px)),
        @intFromFloat(@floor((cam[1] + view[1]) / cell_px)),
    };

    const share: u32 = @intFromFloat(rain * splash_share * splash_scale);
    var n: usize = 0;
    var row = first[1];
    while (row <= last[1]) : (row += 1) {
        var column = first[0];
        while (column <= last[0]) : (column += 1) {
            if (n == out.len) return n;
            const id_x = @as(u32, @bitCast(column)) *% cell_id_x;
            const id: usize = id_x +% @as(u32, @bitCast(row)) *% cell_id_y;
            const life = tick + rain_hash(id, 6) % splash_ticks;
            const spot = life / splash_ticks;
            if (rain_hash(id, spot +% 13) % splash_scale >= share) continue;
            const x: f32 = @floatFromInt(rain_hash(id, spot) % splash_cell);
            const y: f32 = @floatFromInt(rain_hash(id, spot +% 7) % splash_cell);
            const phase = life % splash_ticks * art_prop.weather.splash.len / splash_ticks;
            const corner = [2]f32{ @floatFromInt(column), @floatFromInt(row) };
            const at = [2]f32{ corner[0] * cell_px + x, corner[1] * cell_px + y };
            out[n] = engine_sheet_cell.flat(
                engine_sheet_cell.sprite(at[0], at[1], art_prop.weather.splash[phase], 1, 1),
            );
            n += 1;
        }
    }

    return n;
}

pub fn puddles(out: []engine_shader_layout.Sprite, wetness: f32, cam: [2]f32, view: [2]f32) usize {
    var n: usize = 0;
    const baked = &overworld.baked;
    for (baked.puddle_pos, baked.puddle_fill, 0..) |pos, fill, i| {
        if (n == out.len) break;
        if (wetness < fill) continue;
        const cell = art_prop.weather.puddle[i % art_prop.weather.puddle.len];
        const sprite = engine_sheet_cell.flat(engine_sheet_cell.sprite(pos[0], pos[1], cell, 1, 1));
        if (!engine_cull.visible(sprite, cam, view)) continue;
        out[n] = sprite;
        n += 1;
    }

    return n;
}

test "rain falls as drops over the view and splashes on the ground, none when clear" {
    const scene = @import("../scene.zig");
    const t = std.testing;
    var game = Game.init();
    var buf: [2048]engine_shader_layout.Sprite = undefined;
    const view = [2]f32{ 427, 180 };
    const cam = camera.corner(&game.player, .{}, view);
    const count = struct {
        fn cells_in(list: []const engine_shader_layout.Sprite, cell: u32) usize {
            var found: usize = 0;
            for (list) |sprite| found += @intFromBool(sprite.cell == cell);
            return found;
        }
    }.cells_in;
    game.weather_forced = .{};
    const dry = scene.sprites(&buf, &game, .{}, cam, view, &.{}, &.{});
    try t.expectEqual(@as(usize, 0), count(dry, art_prop.weather.drop));
    game.weather_forced = .{ .kind = .rain, .strength = 1 };
    const wet = scene.sprites(&buf, &game, .{}, cam, view, &.{}, &.{});
    try t.expectEqual(@as(usize, max_drops), count(wet, art_prop.weather.drop));
    var splashed: usize = 0;
    for (art_prop.weather.splash) |cell| splashed += count(wet, cell);
    try t.expect(splashed > 20 and splashed < 100);
    for (wet) |sprite| if (sprite.cell == art_prop.weather.drop) {
        const past_left = sprite.x >= cam[0] - rain_margin;
        try t.expect(past_left and sprite.x < cam[0] + view[0] + rain_margin);
        try t.expect(engine_cull.is_flat(sprite));
    };
    var here_buf: [256]engine_shader_layout.Sprite = undefined;
    var there_buf: [256]engine_shader_layout.Sprite = undefined;
    const here = here_buf[0..splashes(&here_buf, 1, 50, .{ 300, 300 }, view)];
    const there = there_buf[0..splashes(&there_buf, 1, 50, .{ 307, 296 }, view)];
    var kept: usize = 0;
    for (here) |sprite| for (there) |other| {
        const same_spot = sprite.x == other.x and sprite.y == other.y;
        kept += @intFromBool(same_spot and sprite.cell == other.cell);
    };
    try t.expect(kept + 12 > here.len and kept > 20);
}

test "puddles fill with the wet" {
    const scene = @import("../scene.zig");
    const t = std.testing;
    var game = Game.init();
    game.weather_forced = .{};
    var buf: [2432]engine_shader_layout.Sprite = undefined;
    const view = [2]f32{ 4000, 4000 };
    const cam = [2]f32{ 0, 0 };
    const count = struct {
        fn puddles_in(list: []const engine_shader_layout.Sprite) usize {
            var found: usize = 0;
            for (list) |sprite| for (art_prop.weather.puddle) |cell| {
                found += @intFromBool(sprite.cell == cell);
            };
            return found;
        }
    }.puddles_in;
    const dry = scene.sprites(&buf, &game, .{}, cam, view, &.{}, &.{});
    try t.expectEqual(@as(usize, 0), count(dry));
    game.vitals.wetness = 0.5;
    const some = count(scene.sprites(&buf, &game, .{}, cam, view, &.{}, &.{}));
    game.vitals.wetness = 1;
    const all = count(scene.sprites(&buf, &game, .{}, cam, view, &.{}, &.{}));
    try t.expect(some > 0 and some < all and all == overworld.baked.puddle_pos.len);
}
