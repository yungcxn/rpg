//! the blade overlay cell: the body's 48 px frame plus the room blades and smears reach into

// px past the frame on a right facing cell, the left facing draws it mirrored; hit effects
// are particles (the user 2026-12-07), so the room holds blade and smear only: one 80 px cell
// for every blade, sized for the largest level look (kb/design.txt blade room; Reach c l10 r22,
// Boulderhead c and Well Chain c d17, agent/crew/weapon-look-4/sizes.txt), stored packed; the
// old three's level 3 up facing swings reach 2 px over the frame; up at least 9 so a box down
// to the cell's bottom keeps its feet within Size.feet_up (kb/blade-atlas.txt)
pub const frame_px = 48;
pub const left = 10;
pub const right = 22;
pub const up = 12;
pub const down = 20;
pub const cell_px = [2]u32{ frame_px + left + right, frame_px + up + down };
// the body's feet in the right facing cell, px from its corner: mid frame, 8 px over its bottom
pub const feet = [2]i32{ left + frame_px / 2, up + frame_px - 8 };
// Well Chain's head starts this far from the hand along a frame's angle; the links between are
// drawn live (tools/art/blade_looks.zig chain looks, view/fight/wellchain.zig)
pub const wellchain_len = 21;

comptime {
    for (cell_px) |side| if (side % 16 != 0) @compileError("the cell is whole sheet tiles");
}
