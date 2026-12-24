//! rain streaks and splashes, and puddles over the view

const std = @import("std");
const game_overworld = @import("../../overworld.zig");
const weather = @import("../../world/weather.zig");
const Game = @import("../../Game.zig");
const camera = @import("../camera.zig");
const prop = @import("../../art/prop.zig");
const Rng = @import("engine:Rng.zig");
const cull = @import("engine:cull.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const vecmath = @import("engine:vecmath.zig");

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
    return Rng.mix(@intCast(i), salt);
}

pub fn drops(
    out: []layout.Sprite,
    rain: f32,
    time: f32,
    cam: [2]f32,
    view: [2]f32,
) usize {
    const count = @min(out.len, @as(usize, @intFromFloat(@round(rain * max_drops))));
    const span = [2]f32{ view[0] + 2 * rain_margin, view[1] + 2 * rain_margin };
    const per_span = [2]f32{ 1 / span[0], 1 / span[1] };
    const drift = [2]f32{
        @mod(-time * fall_px / rain_sideways, span[0]),
        @mod(time * fall_px, span[1]),
    };
    for (out[0..count], 0..) |*sprite, i| {
        const start_x: f32 = @floatFromInt(rain_hash(i, 1) % rain_spread);
        const start_y: f32 = @floatFromInt(rain_hash(i, 2) % rain_spread);
        const x = vecmath.wrap(start_x + drift[0], span[0], per_span[0]);
        const y = vecmath.wrap(start_y + drift[1], span[1], per_span[1]);
        const at = [2]f32{ cam[0] - rain_margin + x, cam[1] - rain_margin + y };
        sprite.* = cell.flat(cell.sprite(
            at[0],
            at[1],
            prop.weather.drop,
            1,
            1,
        ));
    }

    return count;
}

pub fn splashes(
    out: []layout.Sprite,
    rain: f32,
    tick: u32,
    cam: [2]f32,
    view: [2]f32,
) usize {
    if (rain <= 0) return 0;
    const cell_px: f32 = splash_cell;
    const first = [2]i32{
        @intFromFloat(@floor((cam[0] - layout.tile_px) / cell_px)),
        @intFromFloat(@floor((cam[1] - layout.tile_px) / cell_px)),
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
            const phase = life % splash_ticks * prop.weather.splash.len / splash_ticks;
            const corner = [2]f32{ @floatFromInt(column), @floatFromInt(row) };
            const at = [2]f32{ corner[0] * cell_px + x, corner[1] * cell_px + y };
            out[n] = cell.flat(
                cell.sprite(at[0], at[1], prop.weather.splash[phase], 1, 1),
            );
            n += 1;
        }
    }

    return n;
}

pub fn puddles(out: []layout.Sprite, wetness: f32, cam: [2]f32, view: [2]f32) usize {
    var n: usize = 0;
    const baked = &game_overworld.built;
    const from, const to = cull.rows(baked.puddle_pos, cam[1] - layout.tile_px, cam[1] + view[1]);
    for (baked.puddle_pos[from..to], baked.puddle_fill[from..to], from..) |pos, fill, i| {
        if (n == out.len) break;
        if (wetness < fill) continue;
        const sheet_cell = prop.weather.puddle[i % prop.weather.puddle.len];
        const sprite = cell.flat(cell.sprite(pos[0], pos[1], sheet_cell, 1, 1));
        if (!cull.visible(sprite, cam, view)) continue;
        out[n] = sprite;
        n += 1;
    }

    return n;
}

test "rain falls as drops over the view and splashes on the ground, none when clear" {
    const view_scene = @import("../scene.zig");
    const t = std.testing;
    var game = Game.init();
    var buf: [2048]layout.Sprite = undefined;
    const view = [2]f32{ 427, 180 };
    const cam = camera.corner(&game.player, .{}, view);
    const count = struct {
        fn cells_in(list: []const layout.Sprite, sheet_cell: u32) usize {
            var found: usize = 0;
            for (list) |sprite| found += @intFromBool(sprite.cell == sheet_cell);
            return found;
        }
    }.cells_in;
    game.weather_forced = .{};
    const dry = view_scene.sprites(&buf, &game, .{}, cam, view, &.{}, &.{});
    try t.expectEqual(@as(usize, 0), count(dry, prop.weather.drop));
    game.weather_forced = .{ .kind = .rain, .strength = 1 };
    const wet = view_scene.sprites(&buf, &game, .{}, cam, view, &.{}, &.{});
    try t.expectEqual(@as(usize, max_drops), count(wet, prop.weather.drop));
    var splashed: usize = 0;
    for (prop.weather.splash) |sheet_cell| splashed += count(wet, sheet_cell);
    try t.expect(splashed > 20 and splashed < 100);
    for (wet) |sprite| if (sprite.cell == prop.weather.drop) {
        const past_left = sprite.x >= cam[0] - rain_margin;
        try t.expect(past_left and sprite.x < cam[0] + view[0] + rain_margin);
        try t.expect(cull.is_flat(sprite));
    };
    var here_buf: [256]layout.Sprite = undefined;
    var there_buf: [256]layout.Sprite = undefined;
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
    const view_scene = @import("../scene.zig");
    const t = std.testing;
    var game = Game.init();
    game.weather_forced = .{};
    var buf: [2432]layout.Sprite = undefined;
    const view = [2]f32{ 4000, 4000 };
    const cam = [2]f32{ 0, 0 };
    const count = struct {
        fn puddles_in(list: []const layout.Sprite) usize {
            var found: usize = 0;
            for (list) |sprite| for (prop.weather.puddle) |sheet_cell| {
                found += @intFromBool(sprite.cell == sheet_cell);
            };
            return found;
        }
    }.puddles_in;
    const dry = view_scene.sprites(&buf, &game, .{}, cam, view, &.{}, &.{});
    try t.expectEqual(@as(usize, 0), count(dry));
    game.counters.wetness = weather.wet_full / 2;
    const some = count(view_scene.sprites(&buf, &game, .{}, cam, view, &.{}, &.{}));
    game.counters.wetness = weather.wet_full;
    const all = count(view_scene.sprites(&buf, &game, .{}, cam, view, &.{}, &.{}));
    try t.expect(some > 0 and some < all and all == game_overworld.built.puddle_pos.len);
}
