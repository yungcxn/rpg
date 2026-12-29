//! the pieces the plough's furrow is laid of: its bed, the clods turned out of it, the wheat in it

// the rule: agent/workfiles/art/zombie/game/furrow_moves.py, which wrote sheet furrow
const std = @import("std");
const form_pack = @import("form_pack");
const zombie_pack = @import("pack.zig");

const Tables = zombie_pack.Tables;
pub const Strips = Tables.Of(.furrow);
const levels = zombie_pack.levels;

/// px along the furrow each of the four clods is wide
pub const clods = [levels][4]u8{ .{ 6, 8, 9, 11 }, .{ 8, 10, 12, 14 }, .{ 6, 8, 9, 11 } };
/// px from the middle of a furrow to its rim
pub const deep = [levels]f64{ 3.2, 3.8, 2.2 };
/// furrows side by side, px apart
pub const rows = [levels]u8{ 1, 1, 3 };
pub const rows_most = 3;
pub const apart = 9;

/// how far across from the plough's own the `nth` furrow lies
pub fn row_off(level: u2, nth: usize) f64 {
    if (rows[level - 1] == 1) return 0;
    return (@as(f64, @floatFromInt(nth)) - 1) * apart;
}

/// a picture of the sheet: the packer keeps those alike one after the other once, for longer
pub fn picture(
    move: Strips.Move,
    level: u2,
    side: form_pack.Facing,
    nth: usize,
) *const Tables.Frame {
    const own = &kept[@backingInt(move)][level - 1][@backingInt(side)];
    std.debug.assert(own[nth] != none);
    return &Tables.frames[Strips.strip(move, level, side).first + own[nth]];
}

const pictures_most = 88;
const picture_ticks = 2;
const none = 0xff;
const moves = std.enums.values(Strips.Move).len;
const kept: [moves][levels][form_pack.facings][pictures_most]u8 = blk: {
    @setEvalBranchQuota(1_000_000);
    var out: [moves][levels][form_pack.facings][pictures_most]u8 = undefined;
    for (&out, 0..) |*by_level, move| for (by_level, 1..) |*by_side, level| {
        for (by_side, 0..) |*all, side| {
            all.* = @splat(none);
            const strip = Strips.strip(@fromBackingInt(move), level, @fromBackingInt(side));
            var nth = 0;
            for (Tables.frames[strip.first..][0..strip.count], 0..) |*frame, at| {
                for (0..frame.ticks / picture_ticks) |_| {
                    all[nth] = at;
                    nth += 1;
                }
            }
        }
    };
    break :blk out;
};

test "plough furrow: every picture the furrow is laid of is in the sheet" {
    const t = std.testing;
    const grown = [levels]usize{ 5, 7, 8 };
    const fresh = [levels]usize{ 9, 11, 12 };
    for (std.enums.values(Strips.Move)) |move| for (1..levels + 1) |level| {
        const wants: usize = switch (move) {
            .bed0, .bed1, .bed2, .bed3, .beda, .bedb => 7,
            .clod0, .clod1, .clod2, .clod3, .cloda, .clodb => 16,
            .wheat0, .wheat1, .wheat2 => 11 * grown[level - 1],
            .fresh0, .fresh1, .fresh2 => fresh[level - 1],
            .tips0, .tips1 => 14,
            .dead0, .dead1, .dead2 => 24,
        };
        const runs_down = wants == 7 or wants == 16;
        for ([_]form_pack.Facing{ .right, .down }) |side| {
            if (side == .down and !runs_down) continue;
            const own = &kept[@backingInt(move)][level - 1][@backingInt(side)];
            try t.expect(std.mem.indexOfScalar(u8, own[0..wants], none) == null);
            if (wants < own.len) try t.expectEqual(none, own[wants]);
        }
    };
}
