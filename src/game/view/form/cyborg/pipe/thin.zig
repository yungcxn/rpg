//! a layer brought down to the sprites it may cost: its loneliest px go first, never its shapes

const base_run = @import("../../../../art/base/run.zig");
const Layer = @import("../../../fight/Layer.zig");

/// left as drawn: the px round the hand and what it holds
pub const Kept = struct { x: f64 = 0, y: f64 = 0, near: f64 = -1 };

const Pass = enum { inside, haze_rows, edges, haze };

/// until it is `room` sprites or nothing is left to thin
pub fn to(layer: *Layer, room: usize, kept: Kept) void {
    for ([_]Pass{ .inside, .haze_rows, .edges, .haze }) |pass| {
        if (runs(layer) <= room) return;
        thinned(layer, pass, kept);
    }
    // the outline stays, its colours run together in ever wider blocks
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

fn thinned(layer: *Layer, pass: Pass, kept: Kept) void {
    for (&layer.px, &layer.spans, 0..) |*line, span, row| {
        if (span.from >= span.to) continue;
        const y = @as(f64, @floatFromInt(layer.corner[1])) + @as(f64, @floatFromInt(row));
        const by_hand = @abs(y - kept.y) <= kept.near;
        const left = @as(f64, @floatFromInt(layer.corner[0]));
        for (span.from + 1..span.to) |x| {
            const own = line[x];
            const before = line[x - 1];
            const after = line[x + 1];
            if (own == 0 or before == own or after == own) continue;
            if (by_hand and @abs(left + @as(f64, @floatFromInt(x)) - kept.x) <= kept.near) continue;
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
