//! a layer put out in fewer sprites: a run goes on under what lies on it, in the painter's order

// what lies between two px of a color costs a sprite for itself, none for the second half of what
// it lies on, and what a nearer layer hides is any color: drawn it is px on px as run by run, in a
// third fewer sprites (cloud, hull, fire)
const std = @import("std");
const Sorted = @import("engine:Sorted.zig");
const layout = @import("engine:shader/layout.zig");
const Layer = @import("../../../fight/Layer.zig");
const base_run = @import("../../../../art/base/run.zig");

const columns = layout.max_art[0];
const word = 64;

/// the light of the hour on nothing: no px is that
const hidden = 16;

const Run = struct { from: u16, own: u6 };

/// the px of the view a nearer layer has drawn on: all of them begin at its corner
pub const Covered = struct {
    rows: [layout.max_art[1]][words]u64 = @splat(@splat(0)),

    const words = std.math.divCeil(usize, columns, word) catch unreachable;

    pub fn begin(covered: *Covered) void {
        // a word down a column: along the rows they would become a call
        for (0..words) |i| for (&covered.rows) |*line| {
            line[i] = 0;
        };
    }
};

const Row = struct {
    layer: *const Layer,
    covered: ?*Covered,
    sorted: *Sorted,
    key: f32,
    row: usize,
    // where the layer's first column and this row are shown
    left: i32,
    top: f32,
    count: usize = 0,
    // one more than there are runs: where the last one ends
    runs: [columns + 1]Run,

    fn read(row: *Row, from: usize, to: usize) void {
        const px: *const [columns]u8 = @ptrCast(&row.layer.px[row.row]);
        row.count = 0;
        var shown: [columns]u8 = undefined;
        const bytes = switch (row.hides(px, &shown, from, to)) {
            .nothing => px,
            .some => &shown,
            .all => return,
        };
        row.runs[0] = .{ .from = @intCast(from), .own = @intCast(bytes[from]) };
        row.count = 1;
        var at = from;
        while (at < to) {
            const here = @min(at, columns - word - 1);
            const own: @Vector(word, u8) = bytes[here..][0..word].*;
            const next: @Vector(word, u8) = bytes[here + 1 ..][0..word].*;
            var ends = @as(u64, @bitCast(own != next)) & ~@as(u64, 0) << @intCast(at - here);
            if (to - here < word) ends &= (@as(u64, 1) << @intCast(to - here)) - 1;
            while (ends != 0) : (ends &= ends - 1) {
                const start = here + @ctz(ends) + 1;
                row.runs[row.count] = .{ .from = @intCast(start), .own = @intCast(bytes[start]) };
                row.count += 1;
            }
            at = here + word;
        }
        row.runs[row.count] = .{ .from = @intCast(to + 1), .own = 0 };
    }

    // what of it nearer ones hide; what it draws hides what lies under it from now on
    fn hides(
        row: *Row,
        px: *const [columns]u8,
        shown: *[columns]u8,
        from: usize,
        to: usize,
    ) enum { nothing, some, all } {
        const covered = row.covered orelse return .nothing;
        const line = &covered.rows[row.row];
        const over = line.*;
        var hid: u64 = 0;
        var left: u64 = 0;
        for (from / word..to / word + 1) |i| {
            // the last word is no whole one
            const at = @min(i * word, columns - word);
            const past: u6 = @intCast(i * word - at);
            const own: @Vector(word, u8) = px[at..][0..word].*;
            const inside = ~@as(u64, 0) >> past;
            const seen = @as(u64, @bitCast(own != @as(@Vector(word, u8), @splat(0)))) >> past;
            const drawn = seen & within(i, from, to) & inside;
            line[i] |= drawn;
            hid |= over[i];
            left |= drawn & ~over[i];
        }
        if (left == 0) return .all;
        if (hid == 0) return .nothing;
        for (from / word..to / word + 1) |i| {
            const at = @min(i * word, columns - word);
            const past: u6 = @intCast(i * word - at);
            const before: u64 = if (past == 0) 0 else over[i - 1] >> @intCast(word - @as(u7, past));
            const is_over: @Vector(word, bool) = @bitCast(over[i] << past | before);
            const own: @Vector(word, u8) = px[at..][0..word].*;
            const no_px: @Vector(word, u8) = @splat(hidden);
            shown[at..][0..word].* = @select(u8, is_over, no_px, own);
        }
        return .some;
    }

    // the px of word i that lie from `from` to `to`
    fn within(i: usize, from: usize, to: usize) u64 {
        var out = ~@as(u64, 0);
        if (i == from / word) out &= ~@as(u64, 0) << @intCast(from % word);
        if (i == to / word) out &= ~@as(u64, 0) >> @intCast(word - 1 - to % word);
        return out;
    }

    // the ground's own shade is seen through no color: laid first, from then on nothing is there
    fn lay_shades(row: *Row) void {
        for (row.runs[0..row.count], row.runs[1 .. row.count + 1]) |*run, next| {
            if (run.own != Layer.shade_bit) continue;
            run.own = 0;
            var from: usize = run.from;
            while (from < next.from) : (from += base_run.lengths) {
                const long = @min(base_run.lengths, next.from - from);
                row.sorted.add_ground(row.layer.sprite(from, row.row, long, Layer.shade_bit));
            }
        }
    }

    // the runs `low` to before `high`, all of `under` among them drawn already
    fn lay(row: *Row, low: usize, high: usize, under: u6) void {
        var i = low;
        while (i < high) {
            const own = row.runs[i].own;
            if (own == 0 or own == hidden or own == under) {
                i += 1;
                continue;
            }
            const from = row.runs[i].from;
            const reach = from + base_run.lengths;
            if (row.runs[i + 1].from > reach) {
                row.put(from, base_run.lengths, own);
                row.runs[i].from = reach;
                continue;
            }
            var last = i;
            var k = i + 1;
            while (k < high and row.runs[k].from < reach and row.runs[k].own != 0) : (k += 1) {
                if (row.runs[k].own == own) last = k;
            }
            const end = @min(row.runs[last + 1].from, reach);
            row.put(from, end - from, own);
            if (last > i) row.lay(i + 1, last, own);
            i = last;
            if (row.runs[last + 1].from > reach) row.runs[last].from = reach else i += 1;
        }
    }

    fn put(row: *const Row, from: usize, long: usize, own: u6) void {
        const look = &looks[@intFromBool(row.layer.floats)][own];
        const sprite: layout.Sprite = .{
            .x = @floatFromInt(row.left + @as(i32, @intCast(from))),
            .y = row.top,
            // the runs lie side by side on the sheet by how long they are
            .cell = look.cell + @as(u32, @intCast(long - 1)),
            .size = look.size,
        };
        row.sorted.add_keyed(sprite, row.key);
    }
};

// a run of one px in each color, light and shade, at 0, 0: standing, then afloat
const looks = blk: {
    @setEvalBranchQuota(10_000);
    var out: [2][Layer.px_count]layout.Sprite = undefined;
    for (&out, [2]bool{ false, true }) |*own_looks, floats| {
        const layer: Layer = .{ .floats = floats };
        for (own_looks, 0..) |*look, own| look.* = layer.sprite(0, 0, 1, @intCast(own));
    }
    break :blk out;
};

/// as Layer.put; the layers come nearest first where they share a `covered`
pub fn put(layer: *const Layer, covered: ?*Covered, sorted: *Sorted, key: f32) void {
    var row: Row = undefined;
    row.layer = layer;
    row.covered = covered;
    row.sorted = sorted;
    row.key = key;
    row.left = layer.corner[0] + layer.off[0];
    const first = layer.corner[1] + layer.off[1];
    for (&layer.spans, 0..) |span, line| {
        if (layer.is_under(line)) return;
        if (span.from > span.to) continue;
        row.row = line;
        row.top = looks[0][0].y + @as(f32, @floatFromInt(first + @as(i32, @intCast(line))));
        row.read(span.from, span.to);
        if (layer.shades) row.lay_shades();
        row.lay(0, row.count, 0);
    }
}

// few colors in short runs with holes between them, to both edges of the view
fn speckled(layer: *Layer, rolls: *number.Rolls, holes: u8) void {
    for (0..test_rows) |y| {
        var x: usize = 0;
        while (x < columns) {
            const color: palette.Color = @fromBackingInt(@as(u4, @intCast(1 + rolls.below(3))));
            const long: usize = 1 + rolls.below(if (y % 7 == 0) 40 else 6);
            const pen = if (y % 5 == 0) layer.pen() else layer.lit_pen();
            defer x += long;
            if (rolls.below(holes) == 0) continue;
            for (x..@min(columns, x + long)) |column| pen.put(
                @floatFromInt(column),
                @floatFromInt(y),
                color,
            );
        }
    }
}
const test_rows = 60;
const number = @import("../../../../art/base/number.zig");
const palette = @import("palette");

test "nested runs: two layers drawn one after the other are the same px on px, in fewer sprites" {
    const t = std.testing;
    var layers: [2]Layer = .{ .{}, .{} };
    var plain: Sorted.Buffers(30_000, 0) = .{};
    var nested: Sorted.Buffers(30_000, 0) = .{};
    var rolls: number.Rolls = .init(9);
    for ([_]u8{ 2, 5, 12 }) |holes| {
        for (&layers) |*layer| layer.begin(.{ 0, 0 });
        speckled(&layers[0], &rolls, 12);
        speckled(&layers[1], &rolls, holes);
        var by_run = plain.sorted();
        var by_nest = nested.sorted();
        var covered: Covered = .{};
        for ([2]usize{ 1, 0 }) |i| {
            layers[i].put(&by_run, @floatFromInt(i));
            put(&layers[i], &covered, &by_nest, @floatFromInt(i));
        }
        try t.expect(by_nest.n * 100 < by_run.n * 75);
        by_run.sort();
        by_nest.sort();
        var pictures: [2][test_rows][columns]u5 = @splat(@splat(@splat(0)));
        for (&pictures, [2]*const Sorted{ &by_run, &by_nest }) |*picture, list| {
            for (list.items[0..list.n]) |item| {
                const shown: layout.Cell = @bitCast(item.s.cell);
                const size: layout.Size = @bitCast(item.s.size);
                const from: usize = @intFromFloat(item.s.x);
                const line: usize = @intFromFloat(item.s.y + base_run.row);
                const lit: u5 = if (size.unlit) 0 else 16;
                const long = shown.tx - base_run.tx + 1;
                for (picture[line][from..][0..long]) |*px| px.* = size.tint | lit;
            }
        }
        for (&pictures[0], &pictures[1]) |*want, *got| try t.expectEqualSlices(u5, want, got);
    }
}

test "nested runs: a color ends at the ground's own shade" {
    const t = std.testing;
    var layer: Layer = .{};
    var buffers: Sorted.Buffers(16, 16) = .{};
    var sorted = buffers.sorted();
    layer.begin(.{ 0, 0 });
    const pen = layer.lit_pen();
    for (2..5) |x| pen.put(@floatFromInt(x), 3, .sand);
    for (5..12) |x| pen.shade(@floatFromInt(x), 3);
    pen.put(8, 3, .red);
    for (12..14) |x| pen.put(@floatFromInt(x), 3, .sand);
    put(&layer, null, &sorted, 0);
    try t.expectEqual(@as(usize, 3), sorted.n);
    try t.expectEqual(@as(usize, 2), sorted.n_ground);
    for (sorted.ground[0..2], [2]f32{ 5, 9 }) |mark, x| try t.expectEqual(x, mark.x);
}

test "nested runs: a layer afloat is flat in every run, one that stands in none" {
    const t = std.testing;
    var layer: Layer = .{};
    var rolls: number.Rolls = .init(4);
    for ([2]bool{ false, true }) |floats| {
        var buffers: Sorted.Buffers(30_000, 0) = .{};
        var sorted = buffers.sorted();
        layer.begin(.{ 0, 0 });
        speckled(&layer, &rolls, 5);
        layer.floats = floats;
        put(&layer, null, &sorted, 1);
        try t.expect(sorted.n > 0);
        for (sorted.items[0..sorted.n]) |item|
            try t.expectEqual(floats, @as(layout.Size, @bitCast(item.s.size)).flat);
    }
}
