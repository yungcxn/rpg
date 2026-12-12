//! the blade cell: the body's 48 px frame plus the room blades reach into; looks, the hit cell

// px past the frame on a right facing cell, the left facing draws it mirrored; hit effects
// are particles (the user 2026-12-07), so the room holds blade and smear only: one 80 px cell
// for every blade, sized for the largest level look (kb/design/weapons.txt blade room; Reach c l10
// r22, Boulderhead c and Well Chain c d17), stored packed; the old three's level 3 up facing swings
// reach 2 px over the frame; up at least 9 so a box down to the cell's bottom keeps its feet within
// Size.feet_up (kb/blade-atlas.txt)
pub const frame_px = 48;
pub const Room = struct { left: usize = 0, right: usize = 0, up: usize = 0, down: usize = 0 };
pub const room: Room = .{ .left = 10, .right = 22, .up = 12, .down = 20 };
pub const cell_px = [2]u32{ frame_px + room.left + room.right, frame_px + room.up + room.down };
// the body's feet in the right facing cell, px from its corner: mid frame, 8 px over its bottom
pub const feet = [2]i32{ room.left + frame_px / 2, room.up + frame_px - 8 };
// Well Chain's head starts this far from the hand along a frame's angle; the links between are
// drawn live (tools/art/blade/wellchain.zig, view/fight/wellchain.zig)
pub const wellchain_len = 21;

comptime {
    for (cell_px) |side| if (side % 16 != 0) @compileError("the cell is whole sheet tiles");
}

/// a blade's level looks (kb/design/weapons.txt blade levels)
pub const looks = 3;
pub const Look = @import("std").math.IntFittingRange(0, looks - 1);

/// each look's hit: frames around the contact at the middle of a square cell
pub const hit_frames = 3;
pub const hit_cell_px = 48;
