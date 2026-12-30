//! an fx drawn px by px: each px kept once, the last color wins, put out as flat runs of sprites

// a wing or a swarm drawn dot by dot is thousands of sprites (view/fight/DotPen.zig); a layer is a
// run a color a row, filled one at a time: begin, draw through a Pen, put;
// a px: its palette index, 0 nothing, lit_bit where the light of the hour falls on it, shade_bit
// where something shades it; that alone shades what lies there on the ground, whatever it is
px: [rows][columns]u6 = undefined,
// the columns drawn in each row, empty: untouched (its px are stale)
spans: [rows]Span = @splat(.{}),
corner: [2]i32 = .{ 0, 0 },
/// something in it shades the ground
shades: bool = false,
/// px it is shown away from where it was drawn; `begin` takes it back to none
off: [2]i32 = .{ 0, 0 },
/// the world's row from which on nothing of it is shown: under water; `begin` takes it back
below: i32 = std.math.maxInt(i32),
/// it is on water or over it: deep water hides none of its rows; `begin` takes it back
floats: bool = false,
/// it is torn out of the ground: water has none of it; `begin` takes it back
is_earth: bool = false,

const Layer = @This();

const std = @import("std");
const palette = @import("palette");
const Sorted = @import("engine:Sorted.zig");
const layout = @import("engine:shader/layout.zig");
const dither = @import("engine:shader/dither.zig");
const cell = @import("engine:sheet/cell.zig");
const base_run = @import("../../art/base/run.zig");
const particle_kind = @import("../../fx/particle/kind.zig");
const DotPen = @import("DotPen.zig");

const columns = layout.max_art[0];
const rows = layout.max_art[1];
const lit_bit: u6 = 16;
/// no color with it: a shade on the ground itself
pub const shade_bit: u6 = 32;
/// how many a px can say
pub const px_count = 2 * @as(usize, shade_bit);
const Span = struct { from: u16 = columns, to: u16 = 0 };

/// a clean layer over the view whose top left world px is `cam`
pub fn begin(self: *Layer, cam: [2]f32) void {
    for (&self.spans) |*span| span.* = .{};
    self.corner = .{ @intFromFloat(@floor(cam[0])), @intFromFloat(@floor(cam[1])) };
    self.off = .{ 0, 0 };
    self.below = std.math.maxInt(i32);
    self.floats = false;
    self.is_earth = false;
    self.shades = false;
}

/// draws as art/form/vampire/ink.zig asks of a pen
pub const Pen = struct {
    layer: *Layer,
    remap: ?*const [16]palette.Color = null,
    // drawn as if he faced right, turned over about this x (he faces left)
    mirror: ?f64 = null,
    // what does not burn: steel, wood, a shell
    lit: bool = false,
    // the colors that burn all the same: heat in the steel, light in the arm
    burning: std.EnumSet(palette.Color) = .empty,

    pub fn put(self: Pen, x: f64, y: f64, color: palette.Color) void {
        const shown = if (self.remap) |map| map[@backingInt(color)] else color;
        const across = if (self.mirror) |middle| 2 * middle - x else x;
        self.layer.set(DotPen.half_even(across), DotPen.half_even(y), shown, self.lit and
            !self.burning.contains(shown));
    }

    /// what is there already, else the ground, a step darker
    pub fn shade(self: Pen, x: f64, y: f64) void {
        const across = if (self.mirror) |middle| 2 * middle - x else x;
        const px = self.layer.reach(DotPen.half_even(across), DotPen.half_even(y)) orelse return;
        px.* |= shade_bit;
        self.layer.shades = true;
    }

    /// this pen for what the light of the hour falls on, all but `burning` of it
    pub fn in_light(self: Pen, burning: []const palette.Color) Pen {
        var out = self;
        out.lit = true;
        out.burning = .initMany(burning);
        return out;
    }

    /// the 4x4 dither keeps `share` at a px
    pub fn kept(_: Pen, x: f64, y: f64, share: f64) bool {
        const column: u32 = @intCast(@mod(@as(i64, @intFromFloat(@trunc(x))), 4));
        const row: u32 = @intCast(@mod(@as(i64, @intFromFloat(@trunc(y))), 4));
        return @as(f64, @floatFromInt(dither.bayer4(column, row))) < share * 16;
    }
};

pub fn pen(self: *Layer) Pen {
    return .{ .layer = self };
}

/// a pen of what the light of the hour falls on
pub fn lit_pen(self: *Layer) Pen {
    return self.pen().in_light(&.{});
}

/// a pen whose blood is what the mob bleeds
pub fn bleeding(self: *Layer, bleeds: particle_kind.Bleed) Pen {
    return .{ .layer = self, .remap = DotPen.remap_of(bleeds) };
}

fn set(self: *Layer, x: f32, y: f32, color: palette.Color, lit: bool) void {
    if (color == .clear) return;
    const px = self.reach(x, y) orelse return;
    px.* = @backingInt(color) | if (lit) lit_bit else 0;
}

// a px of the view to draw on, its row clean as it is first drawn on
fn reach(self: *Layer, x: f32, y: f32) ?*u6 {
    const column = @as(i32, @intFromFloat(x)) - self.corner[0];
    const row = @as(i32, @intFromFloat(y)) - self.corner[1];
    if (column < 0 or column >= columns or row < 0 or row >= rows) return null;
    const at: usize = @intCast(column);
    const line = &self.px[@intCast(row)];
    const span = &self.spans[@intCast(row)];
    if (span.from > span.to) line.* = @splat(0);
    span.from = @min(span.from, @as(u16, @intCast(at)));
    span.to = @max(span.to, @as(u16, @intCast(at)));
    return &line[at];
}

pub fn is_under(self: *const Layer, row: usize) bool {
    return self.corner[1] + self.off[1] + @as(i32, @intCast(row)) >= self.below;
}

/// the layer's runs on the sorted list at `key`, its shades on the ground under all that stands
pub fn put(self: *const Layer, sorted: *Sorted, key: f32) void {
    for (&self.px, &self.spans, 0..) |*line, span, row| {
        if (span.from > span.to) continue;
        if (self.is_under(row)) return;
        // where runs end is read off 64 px at a time: how long each is no branch can foresee
        const bytes: *const [columns]u8 = @ptrCast(line);
        var from: usize = span.from;
        var at: usize = span.from;
        while (at < span.to) {
            const here = @min(at, columns - word - 1);
            const own: @Vector(word, u8) = bytes[here..][0..word].*;
            const next: @Vector(word, u8) = bytes[here + 1 ..][0..word].*;
            var ends = @as(u64, @bitCast(own != next)) & ~@as(u64, 0) << @intCast(at - here);
            if (span.to - here < word) ends &= (@as(u64, 1) << @intCast(span.to - here)) - 1;
            while (ends != 0) : (ends &= ends - 1) {
                const end = here + @ctz(ends);
                self.put_run(sorted, key, row, from, end);
                from = end + 1;
            }
            at = here + word;
        }
        self.put_run(sorted, key, row, from, span.to);
    }
}
const word = 64;

inline fn put_run(
    self: *const Layer,
    sorted: *Sorted,
    key: f32,
    row: usize,
    from: usize,
    to: usize,
) void {
    const own = self.px[row][from];
    if (own == 0) return;
    var x = from;
    while (x <= to) : (x += base_run.lengths) {
        const run = self.sprite(x, row, @min(base_run.lengths, to + 1 - x), own);
        if (own == shade_bit) sorted.add_ground(run) else sorted.add_keyed(run, key);
    }
}

/// a flat run of the layer as it is drawn
pub fn sprite(self: *const Layer, x: usize, row: usize, len: usize, own: u6) layout.Sprite {
    const left: f32 = @floatFromInt(self.corner[0] + self.off[0] + @as(i32, @intCast(x)));
    const line = self.corner[1] + self.off[1] + @as(i32, @intCast(row));
    const top: f32 = @floatFromInt(line - base_run.row);
    const flat_run = cell.at(@intCast(base_run.tx + len - 1), base_run.ty);
    const plain = cell.sprite(left, top, flat_run, 1, 1);
    if (own == shade_bit) return cell.flat(cell.shading(plain));
    const color: u4 = @truncate(own);
    const darker = @backingInt(palette.ramps[color].down);
    const tinted = cell.tinted(plain, if (own & shade_bit != 0) darker else color);
    const laid = if (self.is_earth) cell.of_earth(tinted) else tinted;
    const run = if (self.floats) cell.flat(laid) else laid;
    if (own & lit_bit != 0) return run;
    // in its own color whatever the light, as his dusk body (view/player.zig): a river of night or
    // blood lit by the night is all ink, and the dark focus leaves it be
    return cell.unlit(run);
}

test "layer: a px once in its last color, a flat row one sprite, off the view nothing" {
    const t = std.testing;
    var layer: Layer = .{};
    var buffers: Sorted.Buffers(64, 0) = .{};
    var sorted = buffers.sorted();
    layer.begin(.{ 100.7, 50.2 });
    const ink = layer.pen();
    for (0..20) |x| ink.put(110 + @as(f64, @floatFromInt(x)), 60, .red);
    ink.put(115, 60, .snow);
    ink.put(90, 60, .red);
    ink.put(110, 3000, .red);
    layer.put(&sorted, 7);
    // 5 red, 1 snow, 14 red
    try t.expectEqual(@as(usize, 3), sorted.n);
    const first = sorted.items[0].s;
    try t.expectEqual([2]f32{ 110, 60 - base_run.row }, .{ first.x, first.y });
    const cells: layout.Cell = @bitCast(first.cell);
    try t.expectEqual(@as(u8, base_run.tx + 4), cells.tx);
    layer.begin(.{ 0, 0 });
    sorted.n = 0;
    layer.put(&sorted, 7);
    try t.expectEqual(@as(usize, 0), sorted.n);
}

test "layer: lit and burning px of one color are two runs, only the burning one unlit" {
    const t = std.testing;
    var layer: Layer = .{};
    var buffers: Sorted.Buffers(64, 0) = .{};
    var sorted = buffers.sorted();
    layer.begin(.{ 0, 0 });
    for (10..14) |x| layer.lit_pen().put(@floatFromInt(x), 20, .sand);
    for (12..14) |x| layer.pen().put(@floatFromInt(x), 20, .sand);
    layer.put(&sorted, 1);
    try t.expectEqual(@as(usize, 2), sorted.n);
    for (sorted.items[0..2], [2]bool{ false, true }) |item, burns| {
        const size: layout.Size = @bitCast(item.s.size);
        try t.expectEqual(burns, size.unlit);
        try t.expectEqual(@backingInt(palette.Color.sand), size.tint);
    }
}

test "layer: a pen in the light keeps what burns of its colors unlit, turned over as it was" {
    const t = std.testing;
    var layer: Layer = .{};
    var buffers: Sorted.Buffers(64, 0) = .{};
    var sorted = buffers.sorted();
    layer.begin(.{ 0, 0 });
    var turned = layer.pen();
    turned.mirror = 50;
    const steel = turned.in_light(&.{.snow});
    steel.put(40, 20, .sky);
    steel.put(41, 20, .snow);
    layer.put(&sorted, 1);
    try t.expectEqual(@as(usize, 2), sorted.n);
    for (sorted.items[0..2], [2]f32{ 59, 60 }, [2]bool{ true, false }) |item, x, burns| {
        const size: layout.Size = @bitCast(item.s.size);
        try t.expectEqual(x, item.s.x);
        try t.expectEqual(burns, size.unlit);
    }
}

test "layer: a shade is on the ground for itself, on a color that color darker, a color hides it" {
    const t = std.testing;
    var layer: Layer = .{};
    var buffers: Sorted.Buffers(64, 8) = .{};
    var sorted = buffers.sorted();
    layer.begin(.{ 0, 0 });
    const ink = layer.lit_pen();
    for (10..14) |x| ink.put(@floatFromInt(x), 20, .sand);
    // twice as dark is as dark
    for (0..2) |_| for (4..20) |x| ink.shade(@floatFromInt(x), 20);
    ink.put(18, 20, .snow);
    layer.put(&sorted, 1);
    try t.expectEqual(@as(usize, 2), sorted.n);
    const dark_sand = palette.ramps[@backingInt(palette.Color.sand)].down;
    for (sorted.items[0..2], [2]palette.Color{ dark_sand, .snow }) |item, color| {
        try t.expectEqual(@backingInt(color), @as(layout.Size, @bitCast(item.s.size)).tint);
    }
    // left of the sand, between it and the snow, past the snow
    try t.expectEqual(@as(usize, 3), sorted.n_ground);
    for (sorted.ground[0..3], [3]f32{ 4, 14, 19 }) |mark, x| {
        try t.expectEqual(x, mark.x);
        try t.expect(@as(layout.Cell, @bitCast(mark.cell)).shimmer);
    }
}
