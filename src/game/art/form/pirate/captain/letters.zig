//! small drawings kept as rows of letters, a px a letter

const cyborg_ink = @import("../../cyborg/ink.zig");
const cloth_px = @import("../flag/Cloth/cloth_px.zig");

/// his level 3 ball's skull and the one at his ship's bow: k the holes in it, . nothing
pub const skull = [_][]const u8{
    ".WWWW..", "WWWWWW.", "WkWWkW.", "WkWWkWW", ".WWWWW.", "..WkWk.", "..W.W..",
};

/// its left and top on the whole px `at`
pub fn stamp(pen: anytype, rows: []const []const u8, at: [2]f64) void {
    for (rows, 0..) |row, y| for (row, 0..) |own, x| if (own != '.') pen.put(
        at[0] + cyborg_ink.float(x),
        at[1] + cyborg_ink.float(y),
        cloth_px.color_of(own),
    );
}
