//! one drawn piece of the land: its tiles on assets/land.png, and what the build paints from it

const palette = @import("palette");

const Piece = @This();

tx: u8,
ty: u8,
w: u8,
h: u8,
// the px row its feet stand on, from its top; null: it lies flat, or is laid by what it hangs on
stands: ?u8 = null,
// ground: lit like it, no bevel
flat: bool = false,

pub const Swap = struct { palette.Color, palette.Color };

/// the piece in other colours, all swaps at once
pub const Paint = struct {
    of: Piece,
    swaps: []const Swap,
    // ink beside an empty px stays ink
    outline: bool = false,
};
