//! a layer brought down to the sprites it may cost: its loneliest px go first, never its shapes

const std = @import("std");
const palette = @import("palette");
const layout = @import("engine:shader/layout.zig");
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
    var changed: Changed = undefined;
    for (1..rounds + 1) |round| {
        if (runs(layer) <= room) return;
        joined(layer, kept, &changed, @intCast(round));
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
        const bytes = std.mem.asBytes(line);
        const end = @as(usize, span.to) + 1;
        var from: usize = span.from;
        var x = from + 1;
        while (x + lanes <= columns and x < end) : (x += lanes) {
            const own: @Vector(lanes, u8) = bytes[x..][0..lanes].*;
            const before: @Vector(lanes, u8) = bytes[x - 1 ..][0..lanes].*;
            var turns: u32 = @bitCast(own != before);
            while (turns != 0) : (turns &= turns - 1) {
                const at = x + @ctz(turns);
                if (at >= end) break;
                n += pieces(line[from], at - from);
                from = at;
            }
        }
        while (x < end) : (x += 1) if (line[x] != line[x - 1]) {
            n += pieces(line[from], x - from);
            from = x;
        };
        n += pieces(line[from], end - from);
    }
    return n;
}

// a run of one color is a sprite each so many px
fn pieces(color: u6, px: usize) usize {
    return if (color == 0) 0 else (px + base_run.lengths - 1) / base_run.lengths;
}

fn blocks(layer: *Layer, wide: usize) void {
    for (&layer.px, &layer.spans) |*line, span| {
        if (span.from > span.to) continue;
        var last: u6 = 0;
        for (line[span.from .. span.to + 1], span.from..) |*own, x| {
            if (x % wide == 0 or own.* == 0 or last == 0) last = own.*;
            own.* = last;
        }
    }
}

const columns = layout.max_art[0];
const rows = layout.max_art[1];
// the round each px last changed in, 0: none; an empty row's are stale
const Changed = [rows][columns]u8;
const lanes = 32;

// each px takes the color most of the px round it have, in place: grain runs together into round
// patches, the outline stays
fn joined(layer: *Layer, kept: Kept, changed: *Changed, round: u8) void {
    if (round == 1) for (&layer.spans, changed) |span, *own| {
        if (span.from <= span.to) own.* = @splat(0);
    };
    for (&layer.spans, 0..) |span, row| {
        if (span.from >= span.to) continue;
        var at: usize = span.from;
        while (at <= span.to) {
            // one a column of the edge has none beside it to look at in a sweep
            const last = @min(at + lanes, span.to + 1);
            var left = restless(layer, changed, row, at, round);
            if (last - at < lanes) left &= (@as(u32, 1) << @intCast(last - at)) - 1;
            while (left != 0) : (left &= left - 1) {
                const x = at + @ctz(left);
                const own = layer.px[row][x];
                if (own == 0 or held(layer, kept, x, row)) continue;
                const most = most_round(layer, x, row, own);
                if (most == own) continue;
                layer.px[row][x] = most;
                changed[row][x] = round;
                // the next one sees it at once
                if (x + 1 < last) left |= @as(u32, 2) << @intCast(x - at);
            }
            at = last;
        }
    }
}

// which of 32 px from `at` on may change: half of the nine round it at most have its color, though
// the one before it just took another, and one of them changed since it was looked at
fn restless(layer: *const Layer, changed: *const Changed, row: usize, at: usize, round: u8) u32 {
    if (at == 0 or at + lanes >= columns or row == 0 or row + 1 == rows) return ~@as(u32, 0);
    const own: @Vector(lanes, u8) = std.mem.asBytes(&layer.px[row])[at..][0..lanes].*;
    var same: @Vector(lanes, u8) = @splat(0);
    var latest: @Vector(lanes, u8) = @splat(0);
    for (row - 1..row + 2) |near| {
        if (layer.spans[near].from > layer.spans[near].to) continue;
        const line = std.mem.asBytes(&layer.px[near]);
        inline for (.{ at - 1, at, at + 1 }) |from| {
            const other: @Vector(lanes, u8) = line[from..][0..lanes].*;
            same += @intFromBool(other == own);
            latest = @max(latest, @as(@Vector(lanes, u8), changed[near][from..][0..lanes].*));
        }
    }
    const nothing: @Vector(lanes, u8) = @splat(0);
    const few: @Vector(lanes, u8) = @splat(6);
    const since: @Vector(lanes, u8) = @splat(round - 1);
    return @bitCast((own != nothing) & (same < few) & (latest >= since));
}

fn most_round(layer: *const Layer, x: usize, row: usize, own: u6) u6 {
    var counts: [Layer.px_count]u8 = @splat(0);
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
    return most;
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

// as `joined`, every px looked at in every round
fn joined_plainly(layer: *Layer) void {
    for (&layer.spans, 0..) |span, row| {
        if (span.from >= span.to) continue;
        for (span.from..span.to + 1) |x| {
            const own = layer.px[row][x];
            if (own != 0) layer.px[row][x] = most_round(layer, x, row, own);
        }
    }
}

test "thin: swept many px at once, only by what changed, it is as looked at one by one" {
    const t = std.testing;
    var rng = std.Random.DefaultPrng.init(5);
    const random = rng.random();
    var swept: Layer = .{};
    for ([_]usize{ 2, 3, 6 }) |colors| for ([_][2]usize{ .{ 0, 0 }, .{ 200, 90 } }) |corner| {
        swept.begin(.{ 0, 0 });
        const pen = swept.pen();
        for (0..60) |y| for (0..90) |x| {
            const patch = (x / 7 + y / 5) % colors;
            const grain = random.uintLessThan(u8, 4) == 0;
            const tone = if (grain) random.uintLessThan(usize, colors) else patch;
            if (random.uintLessThan(u8, 9) == 0) continue;
            pen.put(
                @floatFromInt(corner[0] + x),
                @floatFromInt(corner[1] + y),
                @fromBackingInt(@intCast(tone + 1)),
            );
        };
        var plain = swept;
        var changed: Changed = undefined;
        for (1..rounds + 1) |round| {
            joined(&swept, .{}, &changed, @intCast(round));
            joined_plainly(&plain);
            var n: usize = 0;
            for (&swept.px, &plain.px, &swept.spans) |*a, *b, span| {
                if (span.from > span.to) continue;
                const end = span.to + 1;
                try t.expectEqualSlices(u6, b[span.from..end], a[span.from..end]);
                for (span.from..span.to + 1) |x| {
                    const starts = x == span.from or a[x] != a[x - 1];
                    n += @intFromBool(starts and a[x] != 0);
                }
            }
            // none is long enough to be two
            try t.expect(runs(&swept) >= n and runs(&swept) < n + n / 50 + 1);
        }
    };
}
