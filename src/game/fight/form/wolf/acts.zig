//! which of a weapon's own acts one of the game's moves is

const std = @import("std");
const combat = @import("../../combat.zig");

/// the other way round of `moves`, the move each act goes by
pub fn Of(comptime Act: type, comptime moves: std.EnumArray(Act, combat.Move)) type {
    const table = blk: {
        var out: std.EnumArray(combat.Move, ?Act) = .initFill(null);
        for (std.enums.values(Act)) |act| {
            const move = moves.get(act);
            if (out.get(move) != null) @compileError(@tagName(act) ++ ": a move of two acts");
            out.set(move, act);
        }
        break :blk out;
    };
    return struct {
        /// null: no move of this weapon
        pub fn act(move: combat.Move) ?Act {
            return table.getPtrConst(move).*;
        }
    };
}

test "each act is found again by its move, any other move is none" {
    const t = std.testing;
    const Act = enum { cuts, waits };
    const own = Of(Act, .init(.{ .cuts = .light1, .waits = .arm_heavy2 }));
    try t.expectEqual(.cuts, own.act(.light1));
    try t.expectEqual(.waits, own.act(.arm_heavy2));
    try t.expectEqual(null, own.act(.heavy));
}
