//! the px nearer drawings cover: what lies behind them costs no sprite of its own

bits: [rows][words]u64,
// the columns covered in each row; empty: its bits are stale
spans: [rows]Span,

const Cover = @This();

const layout = @import("engine:shader/layout.zig");
const Layer = @import("../../../fight/Layer.zig");
const base_sheet = @import("../../../../art/base/sheet.zig");

const rows = @typeInfo(@FieldType(Layer, "px")).array.len;
const columns = @typeInfo(@typeInfo(@FieldType(Layer, "px")).array.child).array.len;
const words = (columns + 63) / 64;
const Span = struct { from: u16 = columns, to: u16 = 0 };

/// set in place: nothing is covered yet
pub fn begin(cover: *Cover) void {
    for (&cover.spans) |*span| span.* = .{};
}

/// `layer` lies before all that is hidden from now on
pub fn add(cover: *Cover, layer: *const Layer) void {
    for (&layer.px, &layer.spans, &cover.bits, 0..) |*line, span, *row, y| {
        if (span.from > span.to) continue;
        cover.reaches(y, span.from, span.to);
        for (line[span.from .. span.to + 1], span.from..) |color, x| {
            row[x / 64] |= @as(u64, @intFromBool(color != 0)) << @intCast(x % 64);
        }
    }
}

fn reaches(cover: *Cover, y: usize, from: usize, to: usize) void {
    const span = &cover.spans[y];
    if (span.from > span.to) cover.bits[y] = @splat(0);
    span.from = @min(span.from, @as(u16, @intCast(from)));
    span.to = @max(span.to, @as(u16, @intCast(to)));
}

/// he stands before it, `body` his sprite as it is drawn
pub fn add_body(cover: *Cover, layer: *const Layer, body: layout.Sprite) void {
    const shown: layout.Cell = @bitCast(body.cell);
    const size: layout.Size = @bitCast(body.size);
    const left = @as(i32, @intFromFloat(@floor(body.x))) - layer.corner[0];
    const top = @as(i32, @intFromFloat(@floor(body.y))) - layer.corner[1];
    const wide = @as(usize, size.w) * layout.tile_px;
    for (0..@as(usize, size.h) * layout.tile_px) |down| {
        const row = top + @as(i32, @intCast(down));
        if (row < 0 or row >= rows) continue;
        for (0..wide) |along| {
            const x = left + @as(i32, @intCast(along));
            if (x < 0 or x >= columns) continue;
            const at: usize = @intCast(x);
            const across = if (shown.flip) wide - 1 - along else along;
            const color = base_sheet.pixel(
                @as(usize, shown.tx) * layout.tile_px + across,
                @as(usize, shown.ty) * layout.tile_px + down,
            );
            if (color == 0) continue;
            cover.reaches(@intCast(row), at, at);
            cover.bits[@intCast(row)][at / 64] |= @as(u64, 1) << @intCast(at % 64);
        }
    }
}

/// a covered px of `layer` is never seen: it goes on in the color left of it, so that runs meet
pub fn hides(cover: *const Cover, layer: *Layer) void {
    for (&layer.px, &layer.spans, &cover.bits, &cover.spans) |*line, span, *row, covered| {
        if (span.from > covered.to or span.to < covered.from) continue;
        var last: u5 = 0;
        for (line[span.from .. span.to + 1], span.from..) |*own, x| {
            if (row[x / 64] >> @intCast(x % 64) & 1 != 0) own.* = last;
            last = own.*;
        }
    }
}

test "cover: a px behind is no sprite, a run goes on under what covers it, the rest is as drawn" {
    const t = @import("std").testing;
    const thin = @import("../thin.zig");
    var layer: Layer = .{};
    var cover: Cover = undefined;
    cover.begin();
    layer.begin(.{ 0, 0 });
    for (70..76) |x| layer.pen().put(@floatFromInt(x), 9, .red);
    cover.add(&layer);
    layer.begin(.{ 0, 0 });
    for (60..80) |x| layer.pen().put(@floatFromInt(x), 9, if (x % 2 == 0) .sand else .rust);
    for (78..80) |x| layer.pen().put(@floatFromInt(x), 9, .sand);
    for (71..74) |x| layer.pen().put(@floatFromInt(x), 12, .sand);
    cover.hides(&layer);
    // ten lone px before it, the last goes on to its end; two lone after it, a run of two; the row
    // under it stays
    try t.expectEqual(10 + 2 + 1 + 1, thin.runs(&layer));
    try t.expectEqual(layer.px[9][69], layer.px[9][75]);
    try t.expect(layer.px[9][76] != layer.px[9][75]);
}
