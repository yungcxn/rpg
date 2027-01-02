//! a small picture round his feet a limb is drawn into, then outlined and laid on the world

cells: [rows][columns]u8,
// the columns drawn in each row, empty: untouched, its cells are stale
spans: [rows]Span,
// the rows drawn, first and past the last
from: u16,
to: u16,
/// px all of it lies further down than it was drawn
lowered: i32,

const Shape = @This();

const std = @import("std");
const palette = @import("palette");
const number = @import("../../base/number.zig");

const columns = 192;
const rows = 160;
/// the cell his feet stand on
const feet = [2]i32{ 96, 120 };
// a px of the edge being drawn: no edge grows from it
const fresh = 0x80;

const Span = struct { from: u8 = columns - 1, to: u8 = 0 };

/// clean: nothing drawn
pub fn clear(shape: *Shape) void {
    for (&shape.spans) |*span| span.* = .{};
    shape.from = rows;
    shape.to = 0;
    shape.lowered = 0;
}

/// what lies there, clear: nothing
pub fn at(shape: *const Shape, x: i32, y: i32) palette.Color {
    const column = x + feet[0];
    const row = y + feet[1];
    if (column < 0 or column >= columns or row < 0 or row >= rows) return .clear;
    const span = shape.spans[@intCast(row)];
    if (span.from > span.to) return .clear;
    return @fromBackingInt(@intCast(shape.cells[@intCast(row)][@intCast(column)]));
}

/// x to the right of his feet, y down; past the picture nothing
pub fn put(shape: *Shape, x: i32, y: i32, color: palette.Color) void {
    const column = x + feet[0];
    const row = y + feet[1];
    if (column < 0 or column >= columns or row < 0 or row >= rows) return;
    shape.set(@intCast(column), @intCast(row), @backingInt(color));
}

pub fn put_at(shape: *Shape, x: f64, y: f64, color: palette.Color) void {
    const column: i32 = @intFromFloat(number.half_even(x));
    shape.put(column, @intFromFloat(number.half_even(y)), color);
}

/// nothing is drawn at that px
pub fn is_free(shape: *const Shape, x: i32, y: i32) bool {
    const column = x + feet[0];
    const row = y + feet[1];
    if (column < 0 or column >= columns or row < 0 or row >= rows) return true;
    const span = shape.spans[@intCast(row)];
    return column < span.from or column > span.to or
        shape.cells[@intCast(row)][@intCast(column)] == 0;
}

fn set(shape: *Shape, column: u8, row: u8, own: u8) void {
    const span = &shape.spans[row];
    if (span.from > span.to) shape.cells[row] = @splat(0);
    shape.cells[row][column] = own;
    span.* = .{ .from = @min(span.from, column), .to = @max(span.to, column) };
    shape.from = @min(shape.from, row);
    shape.to = @max(shape.to, row + 1);
}

/// nothing stays under `y`
pub fn cut_below(shape: *Shape, y: f64) void {
    const under = @as(i32, @intFromFloat(@floor(y))) + feet[1] + 1;
    const first: u16 = @intCast(std.math.clamp(under, 0, rows));
    if (first >= shape.to) return;
    for (shape.spans[first..shape.to]) |*span| span.* = .{};
    shape.to = first;
}

/// only those px `stays` says yes to, round his feet
pub fn keep(
    shape: *Shape,
    context: anytype,
    comptime stays: fn (@TypeOf(context), x: i32, y: i32) bool,
) void {
    for (shape.from..@max(shape.from, shape.to)) |row| {
        const span = shape.spans[row];
        if (span.from > span.to) continue;
        const y = @as(i32, @intCast(row)) - feet[1];
        for (span.from..@as(usize, span.to) + 1) |column| {
            if (shape.cells[row][column] == 0) continue;
            const x = @as(i32, @intCast(column)) - feet[0];
            if (!stays(context, x, y)) shape.cells[row][column] = 0;
        }
    }
}

/// a line of `color` round it; what has that color already needs none
pub fn outline(shape: *Shape, color: palette.Color) void {
    shape.grow(color, color);
}

/// a line of `color` round all of it
pub fn edge(shape: *Shape, color: palette.Color) void {
    shape.grow(color, .clear);
}

fn grow(shape: *Shape, color: palette.Color, but: palette.Color) void {
    const to = shape.to;
    for (shape.from..@max(shape.from, to)) |row| {
        const span = shape.spans[row];
        if (span.from > span.to) continue;
        for (span.from..@as(usize, span.to) + 1) |column| {
            const own = shape.cells[row][column];
            if (own == 0 or own & fresh != 0 or own == @backingInt(but)) continue;
            if (column > 0) shape.edge_px(column - 1, row, color);
            if (column + 1 < columns) shape.edge_px(column + 1, row, color);
            if (row > 0) shape.edge_px(column, row - 1, color);
            if (row + 1 < rows) shape.edge_px(column, row + 1, color);
        }
    }
    for (shape.from..@max(shape.from, shape.to)) |row| {
        const span = shape.spans[row];
        if (span.from > span.to) continue;
        for (shape.cells[row][span.from..][0 .. @as(usize, span.to - span.from) + 1]) |*own| {
            own.* &= ~@as(u8, fresh);
        }
    }
}

fn edge_px(shape: *Shape, column: usize, row: usize, color: palette.Color) void {
    const span = shape.spans[row];
    if (span.from <= span.to and shape.cells[row][column] != 0) return;
    shape.set(@intCast(column), @intCast(row), @as(u8, @backingInt(color)) | fresh);
}

/// all of it `px` further down
pub fn lower(shape: *Shape, px: i32) void {
    shape.lowered += px;
}

/// `over` on top of it
pub fn lay(shape: *Shape, over: *const Shape) void {
    var each = over.drawn();
    while (each.next()) |own| shape.put(own.x, own.y, own.color);
}

pub const Px = struct { x: i32, y: i32, color: palette.Color };

pub fn drawn(shape: *const Shape) Drawn {
    return .{ .shape = shape, .column = 0, .row = shape.from };
}

/// its px, row by row
pub const Drawn = struct {
    shape: *const Shape,
    column: u16,
    row: u16,

    pub fn next(each: *Drawn) ?Px {
        const shape = each.shape;
        while (each.row < shape.to) : (each.row += 1) {
            const span = shape.spans[each.row];
            each.column = @max(each.column, span.from);
            while (each.column <= span.to) {
                const column = each.column;
                each.column += 1;
                const own = shape.cells[each.row][column];
                if (own == 0) continue;
                return .{
                    .x = @as(i32, column) - feet[0],
                    .y = @as(i32, each.row) - feet[1] + shape.lowered,
                    .color = @fromBackingInt(@intCast(own)),
                };
            }
            each.column = 0;
        }
        return null;
    }
};

test "a line goes round what is drawn, not round itself, and clean is clean" {
    const t = std.testing;
    var shape: Shape = undefined;
    shape.clear();
    shape.put(0, 0, .red);
    shape.put(4, 0, .ink);
    shape.outline(.ink);
    var count: usize = 0;
    var each = shape.drawn();
    while (each.next()) |_| count += 1;
    try t.expectEqual(@as(usize, 6), count);
    shape.lower(3);
    each = shape.drawn();
    try t.expectEqual(@as(i32, 2), each.next().?.y);
    shape.clear();
    each = shape.drawn();
    try t.expectEqual(@as(?Px, null), each.next());
    // a row drawn anew holds nothing of what was there
    shape.put(2, 3, .red);
    each = shape.drawn();
    _ = each.next();
    try t.expectEqual(@as(?Px, null), each.next());
}
