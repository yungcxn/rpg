//! windblown leaves over the view in a windy spell

const std = @import("std");
const camera = @import("../camera.zig");
const Game = @import("../../Game.zig");
const prop = @import("../../art/prop.zig");
const Rng = @import("engine:Rng.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const vecmath = @import("engine:vecmath.zig");

const max_leaves = 36;
const spread = 4096;
const margin = 16.0;
const drift_px = 2.5;
const bob_px = 6.0;
const bob_rate = 0.08;
const fall_ratio = 6;
const tumble_ticks = 5;

pub fn leaves(
    out: []layout.Sprite,
    windy: f32,
    time: f32,
    cam: [2]f32,
    view: [2]f32,
) usize {
    const count = @min(out.len, @as(usize, @intFromFloat(@round(windy * max_leaves))));
    const span = [2]f32{ view[0] + 2 * margin, view[1] + 2 * margin };
    const per_span = [2]f32{ 1 / span[0], 1 / span[1] };
    const drift = [2]f32{
        @mod(-time * drift_px, span[0]),
        @mod(time * drift_px / fall_ratio, span[1]),
    };
    for (out[0..count], 0..) |*sprite, i| {
        const phase: f32 = @floatFromInt(i);
        const start_x: f32 = @floatFromInt(Rng.mix(@intCast(i), 3) % spread);
        const start_y: f32 = @floatFromInt(Rng.mix(@intCast(i), 4) % spread);
        const x = vecmath.wrap(start_x + drift[0], span[0], per_span[0]);
        const fall = vecmath.wrap(start_y + drift[1], span[1], per_span[1]);
        const y = fall + @sin(time * bob_rate + phase) * bob_px;
        const tumble = @as(usize, @intFromFloat(time)) / tumble_ticks;
        const turn = (tumble + i) % prop.weather.leaf_frames;
        const column = prop.weather.leaf[i % 2] + turn;
        const leaf = cell.at(@intCast(column), prop.weather.leaf_ty);
        var sheet_cell: layout.Cell = @bitCast(leaf);
        sheet_cell.flip = i % 3 == 0;
        const at = [2]f32{ @floor(cam[0] - margin + x), @floor(cam[1] - margin + y) };
        sprite.* =
            cell.flat(cell.sprite(at[0], at[1], @bitCast(sheet_cell), 1, 1));
    }

    return count;
}

test "leaves fly only in a windy spell" {
    const view_scene = @import("../scene.zig");
    const t = std.testing;
    var game = Game.init();
    game.weather_forced = .{};
    var buf: [2432]layout.Sprite = undefined;
    const view = [2]f32{ 427, 180 };
    const cam = camera.corner(&game.player, .{}, view);
    const count = struct {
        fn leaves_in(list: []const layout.Sprite) usize {
            var found: usize = 0;
            for (list) |sprite| {
                const sheet_cell: layout.Cell = @bitCast(sprite.cell);
                const leaf_row = sheet_cell.ty == prop.weather.leaf_ty;
                const in_strip = sheet_cell.tx >= prop.weather.leaf[0] and
                    sheet_cell.tx < prop.weather.leaf[1] + prop.weather.leaf_frames;
                found += @intFromBool(leaf_row and in_strip);
            }
            return found;
        }
    }.leaves_in;
    const calm = count(view_scene.sprites(&buf, &game, .{}, cam, view, &.{}, &.{}));
    try t.expectEqual(@as(usize, 0), calm);
    game.weather_forced = .{ .kind = .windy, .strength = 1 };
    const windy = count(view_scene.sprites(&buf, &game, .{}, cam, view, &.{}, &.{}));
    try t.expectEqual(@as(usize, max_leaves), windy);
}
