//! a layer brought down to the sprites it may cost: its loneliest px go first, never its shapes

const palette = @import("palette");
const base_run = @import("../../../art/base/run.zig");
const Layer = @import("../../fight/Layer.zig");

/// left as drawn: the px round the hand and what it holds
pub const Kept = struct { x: f64 = 0, y: f64 = 0, near: f64 = -1 };

const Pass = enum { inside, haze_rows, edges, haze };

// rounds of the smoothing below, each joins what the one before left
const rounds = 4;

/// until it is `room` sprites or nothing is left to thin
pub fn to(layer: *Layer, room: usize, kept: Kept) void {
    if (runs(layer) <= room) return;
    thinned(layer, .inside, kept);
    for (0..rounds) |_| {
        if (runs(layer) <= room) return;
        joined(layer, kept);
    }
    for ([_]Pass{ .haze_rows, .edges, .haze }) |pass| {
        if (runs(layer) <= room) return;
        thinned(layer, pass, kept);
    }
    // the last way out: the outline stays, its colours stand in ever wider blocks
    for ([_]usize{ 2, 4, 8 }) |wide| {
        if (runs(layer) <= room) return;
        blocks(layer, wide);
    }
}

pub fn runs(layer: *const Layer) usize {
    var n: usize = 0;
    for (&layer.px, &layer.spans) |*line, span| {
        if (span.from > span.to) continue;
        var last: u5 = 0;
        var long: usize = 0;
        for (line[span.from .. span.to + 1]) |color| {
            long = if (color == last and long < base_run.lengths) long + 1 else 1;
            n += @intFromBool(color != 0 and long == 1);
            last = color;
        }
    }
    return n;
}

fn blocks(layer: *Layer, wide: usize) void {
    for (&layer.px, &layer.spans) |*line, span| {
        if (span.from > span.to) continue;
        var last: u5 = 0;
        for (line[span.from .. span.to + 1], span.from..) |*own, x| {
            if (x % wide == 0 or own.* == 0 or last == 0) last = own.*;
            own.* = last;
        }
    }
}

// each px takes the color most of the px round it have, in place: grain runs together into round
// patches, the outline stays
fn joined(layer: *Layer, kept: Kept) void {
    for (&layer.spans, 0..) |span, row| {
        if (span.from >= span.to) continue;
        for (span.from..span.to + 1) |x| {
            const own = layer.px[row][x];
            if (own == 0 or held(layer, kept, x, row)) continue;
            var counts: [32]u8 = @splat(0);
            // a tie stays as it is
            counts[own] = 1;
            var most = own;
            for (row -| 1..@min(row + 2, layer.px.len)) |near| {
                if (layer.spans[near].from > layer.spans[near].to) continue;
                for (layer.px[near][x -| 1..@min(x + 2, layer.px[near].len)]) |color| {
                    counts[color] += 2;
                    if (color != 0 and counts[color] > counts[most]) most = color;
                }
            }
            layer.px[row][x] = most;
        }
    }
}

// a px near what the hand holds
fn held(layer: *const Layer, kept: Kept, x: usize, row: usize) bool {
    const at_x = layer.corner[0] + @as(i32, @intCast(x));
    const at_y = layer.corner[1] + @as(i32, @intCast(row));
    return @abs(@as(f64, @floatFromInt(at_x)) - kept.x) <= kept.near and
        @abs(@as(f64, @floatFromInt(at_y)) - kept.y) <= kept.near;
}

fn thinned(layer: *Layer, pass: Pass, kept: Kept) void {
    for (&layer.px, &layer.spans, 0..) |*line, span, row| {
        if (span.from >= span.to) continue;
        for (span.from + 1..span.to) |x| {
            const own = line[x];
            const before = line[x - 1];
            const after = line[x + 1];
            if (own == 0 or before == own or after == own) continue;
            if (held(layer, kept, x, row)) continue;
            const lone = before == 0 and after == 0;
            line[x] = switch (pass) {
                .inside => if (before == after and before != 0) before else own,
                .haze_rows => if (lone and row % 2 == 0) 0 else own,
                .edges => if (before != 0 and after != 0) before else own,
                .haze => if (lone) 0 else own,
            };
        }
    }
}

test "thin: a speck in a flat row goes first, the row stays, what the hand holds is left" {
    const t = @import("std").testing;
    var layer: Layer = .{};
    layer.begin(.{ 0, 0 });
    const pen = layer.pen();
    for ([2]f64{ 10, 40 }) |y| {
        for (0..9) |x| pen.put(@as(f64, @floatFromInt(x)) + 20, y, .red);
        pen.put(24, y, .snow);
    }
    try t.expectEqual(@as(usize, 6), runs(&layer));
    to(&layer, 4, .{ .x = 24, .y = 40, .near = 5 });
    try t.expectEqual(@as(usize, 4), runs(&layer));
    try t.expectEqual(layer.px[10][23], layer.px[10][24]);
    try t.expect(layer.px[40][23] != layer.px[40][24]);
}

test "thin: grain in a round shape runs together, its outline stays, nothing in bars" {
    const t = @import("std").testing;
    var layer: Layer = .{};
    layer.begin(.{ 0, 0 });
    const pen = layer.pen();
    for (0..24) |y| for (0..24) |x| {
        const smooth: palette.Color = if (x < 12) .red else .sand;
        const color = if ((x * 7 + y * 5) % 11 == 0) .orange else smooth;
        pen.put(@floatFromInt(x + 20), @floatFromInt(y + 20), color);
    };
    to(&layer, 60, .{});
    try t.expect(runs(&layer) <= 60);
    for (layer.px[20..44], layer.spans[20..44]) |*line, span| {
        try t.expectEqual([2]u16{ 20, 43 }, .{ span.from, span.to });
        for (line[20..44]) |color| try t.expect(color != 0);
        try t.expectEqual(line[21], line[24]);
        try t.expect(line[24] != line[40]);
    }
}
