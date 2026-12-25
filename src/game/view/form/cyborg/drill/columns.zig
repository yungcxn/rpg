//! what stands or lies up the screen paid by the column: a flat run is a sprite a row

const std = @import("std");
const palette = @import("palette");
const Sorted = @import("engine:Sorted.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const Layer = @import("../../../fight/Layer.zig");
const chunk = @import("../../../../art/base/chunk.zig");
const Purse = @import("../Purse.zig");

// a chunk that rises by nothing: its px stand in the tile's first column
const steep = 1;
const lit_bit = 16;

/// the runs of `purse`'s layer that repeat row under row go out at `key` as columns, where that is
/// less; the rest stays in the layer
pub fn pay(purse: *Purse, key: f32) void {
    const layer = purse.layer;
    for (0..layer.px.len) |row| {
        const span = layer.spans[row];
        if (span.from > span.to) continue;
        var x: usize = span.from;
        while (x <= span.to) {
            const own = layer.px[row][x];
            const wide = wide_at(layer, row, x);
            defer x += wide;
            if (own == 0) continue;
            var high: usize = 1;
            while (repeats(layer, row + high, x, wide, own)) high += 1;
            const cost = wide * ((high + chunk.len - 1) / chunk.len);
            if (cost >= high or cost > purse.left) continue;
            stands(purse, .{ x, row }, .{ wide, high }, key);
        }
    }
}

fn wide_at(layer: *const Layer, row: usize, x: usize) usize {
    const line = layer.px[row][x .. layer.spans[row].to + 1];
    var wide: usize = 1;
    while (wide < line.len and line[wide] == line[0]) wide += 1;
    return wide;
}

// the same run and no px more of its color in `row`
fn repeats(layer: *const Layer, row: usize, x: usize, wide: usize, own: u5) bool {
    if (row >= layer.px.len) return false;
    const span = layer.spans[row];
    if (span.from > x or span.to + 1 < x + wide) return false;
    const line = &layer.px[row];
    if (x > span.from and line[x - 1] == own) return false;
    if (x + wide <= span.to and line[x + wide] == own) return false;
    for (line[x..][0..wide]) |color| if (color != own) return false;
    return true;
}

fn stands(purse: *Purse, at: [2]usize, size: [2]usize, key: f32) void {
    const layer = purse.layer;
    const own = layer.px[at[1]][at[0]];
    for (0..size[0]) |column| {
        for (0..size[1]) |row| layer.px[at[1] + row][at[0] + column] = 0;
        var from: usize = 0;
        while (from < size[1]) : (from += chunk.len) {
            const long = @min(chunk.len, size[1] - from);
            const left: f32 = @floatFromInt(layer.corner[0] + @as(i32, @intCast(at[0] + column)));
            const top: f32 = @floatFromInt(layer.corner[1] + @as(i32, @intCast(at[1] + from)));
            const line = cell.sprite(left, top, cell.at(chunk.tx, chunk.ty + steep), 1, 1);
            const cut = cell.buried(cell.feet_up(line, @intCast(chunk.len - long)));
            const shown = cell.tinted(cut, @truncate(own));
            const lit = own & lit_bit != 0;
            purse.sorted.add_keyed(if (lit) shown else cell.unlit(shown), key);
            purse.left -= 1;
        }
    }
}

test "columns: a pole is a sprite a column and 16 px, what lies stays, no px more or less" {
    const t = std.testing;
    var layer: Layer = .{};
    var buffers: Sorted.Buffers(64, 0) = .{};
    var sorted = buffers.sorted();
    layer.begin(.{ 100, 50 });
    var purse: Purse = .{ .sorted = &sorted, .layer = &layer, .left = 40 };
    for (0..20) |y| for (0..2) |x| {
        layer.pen().put(110 + @as(f64, @floatFromInt(x)), 60 + @as(f64, @floatFromInt(y)), .red);
    };
    for (0..9) |x| layer.lit_pen().put(120 + @as(f64, @floatFromInt(x)), 60, .red);
    for (0..2) |y| layer.pen().put(130, 60 + @as(f64, @floatFromInt(y)), .red);
    pay(&purse, 7);
    // two columns of 16 and 4, the pole of two rows at 130 is one
    try t.expectEqual(5, sorted.n);
    try t.expectEqual(35, purse.left);
    var px: usize = 0;
    for (sorted.items[0..sorted.n]) |item| {
        const size: layout.Size = @bitCast(item.s.size);
        const shown: layout.Cell = @bitCast(item.s.cell);
        try t.expect(shown.axis_y and size.unlit and size.tint == @backingInt(palette.Color.red));
        px += chunk.len - @as(usize, @intCast(size.feet_up));
    }
    try t.expectEqual(2 * 20 + 2, px);
    purse.pay(7, 100, .{});
    try t.expectEqual(6, sorted.n);
}
