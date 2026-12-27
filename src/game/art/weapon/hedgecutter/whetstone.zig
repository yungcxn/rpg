//! the whetstone on the blade and his free arm out to it

// ported from agent/workfiles/art/weapons/hedgecutter.py Hedge.draw and arm
const std = @import("std");
const Color = @import("palette").Color;
const Cutout = @import("../Cutout.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const art_weapon_hedgecutter = @import("../hedgecutter.zig");

pub const Seen = struct {
    level: u2,
    /// the blade's turn on the screen, he drawn facing right
    degrees: f64,
    /// how far up the blade it is, on it or lifted off
    along: f64,
    on: bool,
    /// px from between his feet to the hand that holds the blade
    hand: [2]f64,
    dir: SheetStrip.Dir,
};

/// px from the hand up the blade to the stone
pub fn far(level: u2, along: f64) f64 {
    return 8 + 0.8 * along * (art_weapon_hedgecutter.reach[level] - 8);
}

/// over the blade, round the hand that holds it
pub fn draw(out: *Cutout, seen: Seen) void {
    const turn: Cutout.Turn = .of(seen.degrees);
    const toothed: f64 = if (seen.level == 2) 1 else 0;
    const lifted: f64 = if (seen.on) 3 else 8;
    const at = turn.at(far(seen.level, seen.along), -lifted - toothed);

    var arm: Cutout = undefined;
    arm.begin();
    sleeve(&arm, seen, .{ @as(f64, @floatFromInt(at[0])) - 1, @as(f64, @floatFromInt(at[1])) - 2 });
    arm.outline();
    out.lay(&arm);
    var stone: Cutout = undefined;
    stone.begin();
    const box: Cutout.Box = .{ .from = -5.5, .to = 5.5, .across = 3 };
    stone.shape(turn, box, Stone{ .level = seen.level });
    out.lay_at(&stone, at);
}

const Stone = struct {
    level: u2,

    pub fn color(self: Stone, along: f64, across: f64) Color {
        if (@abs(along) > 5.5 or @abs(across) > 3) return .clear;
        if (@abs(along) > 4.5 or @abs(across) > 2) return .ink;
        if (across < 0) return if (self.level > 0) .sand else .sky;
        return if (self.level == 0) .navy else .orange;
    }
};

const bends = 40;

fn sleeve(out: *Cutout, seen: Seen, to: [2]f64) void {
    // px from between his feet
    const shoulder: [2]f64 = switch (seen.dir) {
        .right, .left => .{ 2, -11 },
        .down => .{ 4, -9 },
        .up => .{ -4, -9 },
    };
    const from = [2]f64{ shoulder[0] - seen.hand[0], shoulder[1] - seen.hand[1] };
    const elbow = [2]f64{ (from[0] + to[0]) / 2, @max(from[1], to[1]) + 2 };
    for (0..bends + 1) |i| {
        const share = @as(f64, @floatFromInt(i)) / bends;
        const rest = 1 - share;
        var at: [2]i32 = undefined;
        for (&at, from, elbow, to) |*px, start, middle, end| {
            const place = rest * rest * start + 2 * share * rest * middle + share * share * end;
            px.* = @intFromFloat(@round(place));
        }
        const skin = share > 0.8;
        out.set(at, if (skin) .sand else .red);
        out.set(.{ at[0], at[1] + 1 }, if (skin) .sand else .wine);
    }
}

test "the stone lies on the blade, its arm goes back to him" {
    for (0..3) |level| for ([_]SheetStrip.Dir{ .right, .down, .up }) |dir| {
        var cutout: Cutout = .{};
        draw(&cutout, .{
            .level = @intCast(level),
            .degrees = 0,
            .along = 1,
            .on = true,
            .hand = .{ 9, -7 },
            .dir = dir,
        });
        const on_blade: i32 = @intFromFloat(@round(far(@intCast(level), 1)));
        try std.testing.expect(cutout.get(.{ on_blade, -3 }) != .clear);
        try std.testing.expect(cutout.from[1] < Cutout.middle);
    };
}
