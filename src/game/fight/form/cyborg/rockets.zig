//! the rockets on his back, a passive of every arm: how many make a row, when each goes, its blow

pub const row_most = 5;
/// the fins of a full row by level
pub const rows = [3]u8{ 1, 3, 5 };

/// ticks a held move that goes on hitting counts as one more swing
pub const held_beat = 30;
/// ticks after its swing began a blow is still that swing's: all that an arm sends out is home
pub const owed_most = 120;

/// ticks from the blow until its fin is out, and a full row stands before the first goes
pub const snap = 2;
pub const stands = [3]u32{ 16, 18, 16 };
/// from one kick to the next, by the place in the row
pub const kicks = [3][row_most]u32{
    .{ 0, 8, 8, 8, 8 },
    .{ 0, 8, 8, 8, 8 },
    .{ 0, 6, 6, 8, 6 },
};
/// ticks from the first kick to its bang, then from bang to bang
pub const first_bang = [3]u32{ 56, 62, 56 };
pub const bangs = [3][row_most]u32{
    .{ 0, 12, 12, 12, 12 },
    .{ 0, 12, 12, 12, 12 },
    .{ 0, 18, 18, 18, 12 },
};
/// no two bangs of a row nearer than this, however long a way was
pub const bangs_least = 8;
/// it hangs so long before it can light
pub const hang_least = 20;

/// a fifth to a half of what the arm in his hand deals (test_rockets.zig plays each)
pub const harm = [3]u16{ 3, 4, 5 };
pub const poise = [3]u8{ 1, 1, 2 };
/// a small one is thrown over: px aside, px up, ticks
pub const throws = [3]struct { px: f32, up: f32, ticks: u16 }{
    .{ .px = 7, .up = 9, .ticks = 26 },
    .{ .px = 7, .up = 11, .ticks = 28 },
    .{ .px = 8, .up = 13, .ticks = 30 },
};

/// he sees so far each way, px from his feet: what the narrowest view shows, less its rim
pub const seen_px = @Vector(2, i32){ 150, 80 };
/// px a tick its goal follows a foe: before the nose tips over, and after
pub const follows = [2]f32{ 8, 4 };
/// px round the point it hits that a foe's feet must be in
pub const hits_px = 14;

/// px over the ground at its highest: low over one near, high over one far, no two ways cross
pub fn top_over(level: u2, far: f32) f32 {
    const tall = talls[level];
    const low = lows[level];
    const share = @min(1, @max(0, (far - near_px) / (far_px - near_px)));
    return low + (tall - low) * share;
}

// two strands are the widest smoke: their ways lie farther apart
const talls = [3]f32{ 52, 60, 52 };
const lows = [3]f32{ 52, 35, 32.5 };
const near_px = 50;
const far_px = 130;

/// where it hangs: px ahead of him, under the top of its way
pub const beside = [3][row_most][2]f32{
    .{ .{ -14, 13 }, .{ -9, 12 }, .{ -24, 10 }, .{ 2, 9 }, .{ -30, 13 } },
    .{ .{ -24, 10 }, .{ 2, 4 }, .{ -14, 5 }, .{ -32, 6 }, .{ -8, 12 } },
    .{ .{ -18, 1 }, .{ -31, 1 }, .{ -44, 2 }, .{ -27, 14 }, .{ -40, 9 } },
};
/// facing down or up they hang to both sides of him: px across, under the top
pub const about = [3][row_most][2]f32{
    .{ .{ -24, 18 }, .{ 24, 17 }, .{ -26, 10 }, .{ 26, 9 }, .{ -38, 10 } },
    .{ .{ -18, 10 }, .{ 18, 4 }, .{ -31, 5 }, .{ 31, 6 }, .{ -44, 12 } },
    .{ .{ -20, 6 }, .{ 20, 0.5 }, .{ -34, 1 }, .{ 34, 1.5 }, .{ -48, 5.5 } },
};

test "a level never brings fewer, softer or lighter ones than the one before" {
    const t = @import("std").testing;
    for (1..rows.len) |level| {
        try t.expect(rows[level] > rows[level - 1]);
        try t.expect(harm[level] >= harm[level - 1]);
        try t.expect(poise[level] >= poise[level - 1]);
        try t.expect(throws[level].up >= throws[level - 1].up);
    }
    try t.expectEqual(row_most, rows[rows.len - 1]);
    try t.expect(top_over(2, 30) < top_over(2, 70) and top_over(2, 70) < top_over(2, 200));
}
