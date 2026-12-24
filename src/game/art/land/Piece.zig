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
    // the other way round, for the map: a map cell has no flip
    mirrored: bool = false,
    // a ground tile's marks this many px right and down, what runs out comes in again
    moved: [2]u4 = .{ 0, 0 },
    // the high land's ground, drawn into what an edge of it leaves open
    high: ?High = null,
    // without the px another piece beside it hides, by assets/land_elevation.png
    behind: ?Behind = null,

    pub fn is_plain(paint: Paint) bool {
        const is_drawn_so = paint.swaps.len == 0 and !paint.mirrored and
            paint.moved[0] == 0 and paint.moved[1] == 0;
        return is_drawn_so and paint.high == null and paint.behind == null;
    }
};

pub const High = struct {
    ground: Piece,
    swaps: []const Swap,
    // which clear px are high: the ones assets/land_elevation.png gives a height, or a row's px
    // right of its rock
    where: enum { given, right_of_rock },
};

pub const Behind = struct {
    of: Piece,
    // px its top left lies right of and below this one's, as painted
    x: u8,
    y: u8,
};
