//! a figure's px round his feet as rows of bits: what is asked of every px is asked a row at once

const std = @import("std");
const palette = @import("palette");

pub const columns = 208;
pub const rows = 176;
/// the px his feet stand on
pub const feet = [2]i32{ 104, 132 };
/// px that stay free at every edge: rows and px beside him are looked at unasked
pub const margin = 5;

comptime {
    std.debug.assert(columns <= 256);
}

pub fn bit(x: i32) u256 {
    return @as(u256, 1) << @intCast(x);
}

/// those of row `y` of `whole` beside which one is missing
pub fn edge(whole: *const [rows]u256, y: usize) u256 {
    const own = whole[y];
    return own & ~(own << 1 & own >> 1 & whole[y - 1] & whole[y + 1]);
}

/// every color as it is
pub const as_is: [16]palette.Color = blk: {
    var out: [16]palette.Color = undefined;
    for (&out, 0..) |*to, from| to.* = @fromBackingInt(@intCast(from));
    break :blk out;
};
