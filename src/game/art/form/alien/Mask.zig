//! which px a figure covers round his feet, a bit a px: what is asked of all is asked a row at once

const std = @import("std");
const stored = @import("../../base/stored.zig");
const form_pack = @import("form_pack");
const palette = @import("palette");

const Mask = @This();

pub const columns = 208;
pub const rows = 176;
/// the px his feet stand on
pub const feet = [2]i32{ 104, 132 };
/// px that stay free at every edge: rows and px beside him are looked at unasked
pub const margin = 5;

comptime {
    std.debug.assert(columns <= 256);
}

his: [rows]u256,
/// px left, top, right, bottom of him, the last two past it
box: [4]i32,
/// the rows that are this figure's, the last one past it
clean: [2]usize,

/// rows asked for above and below one of his (Coat.zig)
const beside_rows = 9;

pub fn bit(x: i32) u256 {
    return @as(u256, 1) << @intCast(x);
}

/// those of row `y` of `whole` beside which one is missing
pub fn edge(whole: *const [rows]u256, y: usize) u256 {
    const own = whole[y];
    return own & ~(own << 1 & own >> 1 & whole[y - 1] & whole[y + 1]);
}

/// clean, in place: a row is wiped as the first px comes near it
pub fn begin(mask: *Mask) void {
    mask.box = .{ columns, rows, 0, 0 };
    mask.clean = .{ rows, 0 };
}

// row `y` and those beside it, and all between it and the clean ones
fn clears(mask: *Mask, y: usize) void {
    if (mask.clean[1] == 0) mask.clean = .{ y, y };
    while (mask.clean[0] > y -| beside_rows) {
        mask.clean[0] -= 1;
        mask.his[mask.clean[0]] = 0;
    }
    while (mask.clean[1] < @min(rows, y + beside_rows + 1)) : (mask.clean[1] += 1) {
        mask.his[mask.clean[1]] = 0;
    }
}

/// a picture of him, `at` px off where it stands
pub fn take(mask: *Mask, piece: form_pack.Piece, at: [2]i32) void {
    var px: stored.Px = undefined;
    px.read(@intCast(piece.body), piece.foot);
    const from = -feet[1] - at[1];
    px.draw(Taker{ .mask = mask, .at = at }, &as_is, from, from + rows);
}

/// every color as it is
pub const as_is: [16]palette.Color = blk: {
    var out: [16]palette.Color = undefined;
    for (&out, 0..) |*to, from| to.* = @fromBackingInt(@intCast(from));
    break :blk out;
};

const Taker = struct {
    mask: *Mask,
    at: [2]i32,

    pub fn put(self: Taker, x: f64, y: f64, _: palette.Color) void {
        self.mask.put(
            self.at[0] + @as(i32, @intFromFloat(x)),
            self.at[1] + @as(i32, @intFromFloat(y)),
        );
    }
};

/// px round his feet: ahead, down
pub fn put(mask: *Mask, x: i32, y: i32) void {
    const at = [2]i32{ x + feet[0], y + feet[1] };
    if (at[0] < margin or at[0] >= columns - margin) return;
    if (at[1] < margin or at[1] >= rows - margin) return;
    const row: usize = @intCast(at[1]);
    if (at[1] < mask.box[1] or at[1] >= mask.box[3]) mask.clears(row);
    mask.his[row] |= bit(at[0]);
    mask.box = .{
        @min(mask.box[0], at[0]),     @min(mask.box[1], at[1]),
        @max(mask.box[2], at[0] + 1), @max(mask.box[3], at[1] + 1),
    };
}

pub fn has(mask: *const Mask, x: i32, y: i32) bool {
    return mask.his[@intCast(y)] & bit(x) != 0;
}
