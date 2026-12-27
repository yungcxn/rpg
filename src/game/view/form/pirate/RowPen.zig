//! `Layer.Pen` for sheets laid a row at a time: the same px, up to 64 of a row in one go

const std = @import("std");
const palette = @import("palette");
const layout = @import("engine:shader/layout.zig");
const Layer = @import("../../fight/Layer.zig");
const Weave = @import("../../../art/form/pirate/flag/Cloth/Weave.zig");
const Color = palette.Color;

layer: *Layer,
remap: ?*const [16]Color = null,
// the light of the hour falls on it
lit: bool = false,
// but on this one: foam
burns: Color = .clear,

const RowPen = @This();

const columns = layout.max_art[0];
const rows = layout.max_art[1];
// a px of the layer: its color, and this
const lit_bit = 16;
const shade_bit: u8 = Layer.shade_bit;
const word = Weave.word;

pub fn in_light(pen: RowPen, burning: []const Color) RowPen {
    std.debug.assert(burning.len <= 1);
    var out = pen;
    out.lit = true;
    out.burns = if (burning.len == 1) burning[0] else .clear;
    return out;
}

pub fn put(pen: RowPen, x: f64, y: f64, color: Color) void {
    const column = Weave.px_of(x) - pen.layer.corner[0];
    const line = Weave.px_of(y) - pen.layer.corner[1];
    if (color == .clear) return;
    if (column < 0 or column >= columns or line < 0 or line >= rows) return;
    const at: usize = @intCast(column);
    const shown = if (pen.remap) |map| map[@backingInt(color)] else color;
    const row = pen.reached(@intCast(line), at, at);
    row[at] = @backingInt(shown) | if (shown == pen.burns) 0 else pen.light();
}

/// as Layer.Pen
pub fn shade(pen: RowPen, x: f64, y: f64) void {
    pen.shade_row(.{ Weave.px_of(x), Weave.px_of(y) }, 1);
}

/// `shade` on the px of `mask`, the lowest at `at`
pub fn shade_row(pen: RowPen, at: [2]i32, mask: u64) void {
    const line = at[1] - pen.layer.corner[1];
    const from = at[0] - pen.layer.corner[0];
    if (line < 0 or line >= rows or from <= -word or from >= columns) return;
    const start = std.math.clamp(from, 0, columns - word);
    const past = @abs(start - from);
    const shown = if (start > from) mask >> @intCast(past) else mask << @intCast(past);
    if (shown == 0) return;
    const first: usize = @intCast(start);
    const row = pen.reached(@intCast(line), first + @ctz(shown), first + word - 1 - @clz(shown));
    const px = row[first..][0..word];
    const is_shown: @Vector(word, bool) = @bitCast(shown);
    const own: @Vector(word, u8) = px.*;
    pen.layer.shades = true;
    px.* = @select(u8, is_shown, own | @as(@Vector(word, u8), @splat(shade_bit)), own);
}

/// as Weave.put_row asks
pub fn put_row(pen: RowPen, at: [2]i32, mask: u64, given: *const [word]u8) void {
    const line = at[1] - pen.layer.corner[1];
    const from = at[0] - pen.layer.corner[0];
    if (line < 0 or line >= rows or from <= -word or from >= columns) return;
    // over an edge of the view: shifted in, what is past it falls away
    const start = std.math.clamp(from, 0, columns - word);
    var colors: @Vector(word, u8) = given.*;
    var shown = mask;
    if (start != from) {
        var wide: [3 * word]u8 = @splat(0);
        wide[word..][0..word].* = given.*;
        colors = wide[@intCast(word + start - from)..][0..word].*;
        const past = @abs(start - from);
        shown = if (start > from) mask >> @intCast(past) else mask << @intCast(past);
    }
    if (shown == 0) return;
    if (pen.remap) |map| {
        const drawn = colors;
        for (map, 0..) |to, own| {
            if (@backingInt(to) == own) continue;
            const is = drawn == @as(@Vector(word, u8), @splat(@intCast(own)));
            colors = @select(u8, is, @as(@Vector(word, u8), @splat(@backingInt(to))), colors);
        }
    }
    const first: usize = @intCast(start);
    const row = pen.reached(@intCast(line), first + @ctz(shown), first + word - 1 - @clz(shown));
    const px = row[first..][0..word];
    const is_shown: @Vector(word, bool) = @bitCast(shown);
    const burnt = colors == @as(@Vector(word, u8), @splat(@backingInt(pen.burns)));
    const none: @Vector(word, u8) = @splat(0);
    const hour: @Vector(word, u8) = @splat(pen.light());
    const light_of = @select(u8, burnt, none, hour);
    px.* = @select(u8, is_shown, colors | light_of, @as(@Vector(word, u8), px.*));
}

fn light(pen: RowPen) u8 {
    return if (pen.lit) lit_bit else 0;
}

// a row of the layer, clean as it is first drawn on, drawn from one px to another
fn reached(pen: RowPen, line: usize, from: usize, to: usize) *[columns]u8 {
    const row: *[columns]u8 = @ptrCast(&pen.layer.px[line]);
    const span = &pen.layer.spans[line];
    if (span.from > span.to) row.* = @splat(0);
    span.from = @min(span.from, @as(u16, @intCast(from)));
    span.to = @max(span.to, @as(u16, @intCast(to)));
    return row;
}

test "pen: a sheet laid by rows is the one laid px by px, over every edge, on grass and sand" {
    const t = std.testing;
    const number = @import("../../../art/base/number.zig");
    const bare_ground = @import("bare_ground.zig");
    const game_overworld = @import("../../../overworld.zig");
    const surfaces = &game_overworld.grids.surface;
    const sand = game_overworld.tile_corner(std.mem.indexOfScalar(
        @TypeOf(surfaces[0]),
        surfaces,
        .sand,
    ).?);
    var rolls: number.Rolls = .init(3);
    var weave: Weave = undefined;
    var by_row: Layer = .{};
    var by_px: Layer = .{};
    for ([_][2]f64{ .{ -60, -9 }, .{ 200, 50 }, .{ columns - 90, rows - 20 } }) |at| {
        weave.begin(at, .{ at[0] + 170, at[1] + 40 });
        for (0..3000) |i| {
            const color: Color = @fromBackingInt(@as(u4, @intCast(1 + rolls.below(15))));
            const x = at[0] + rolls.between(0, 170);
            weave.put(x, at[1] + rolls.between(0, 40), color, i % 2 == 0);
        }
        const on_grass: RowPen = .{ .layer = &by_row };
        for ([_]RowPen{ on_grass, bare_ground.on(on_grass, .{ sand[0], sand[1] }) }) |pen| {
            const plain: Layer.Pen = .{ .layer = &by_px, .remap = pen.remap };
            const burning: []const Color = if (at[0] < 0) &.{} else &.{.snow};
            by_row.begin(.{ 0, 0 });
            by_px.begin(.{ 0, 0 });
            weave.lay(pen.in_light(burning), pen, .ink, Weave.no_floor);
            weave.lay(plain.in_light(burning), plain, .ink, Weave.no_floor);
            try t.expectEqualDeep(by_px.spans, by_row.spans);
            var drawn: usize = 0;
            for (&by_px.px, &by_row.px, by_px.spans) |*want, *got, span| {
                if (span.from > span.to) continue;
                drawn += 1;
                try t.expectEqualSlices(u6, want, got);
            }
            try t.expect(drawn > 15);
        }
    }
}
