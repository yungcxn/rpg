//! what comes off him by itself while he stands or runs: a puff, feathers, embers, ash, a coin

const std = @import("std");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const crumbs = @import("../gun/piece/crumbs.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const Puff = @import("../gun/piece/Puff.zig");
const Drifting = @import("Drifting.zig");
const coin = @import("coin.zig");

/// where each comes off: his pistol's mouth; the silk's end; 5 px ahead of his pistol hand and 4
/// over it, both; his blade's point
pub const Kind = enum {
    puff,
    feather,
    ember,
    ash,
    coin,

    pub fn life(kind: Kind) u32 {
        return switch (kind) {
            .puff => 16,
            .feather => 32,
            .ember, .ash => 17,
            .coin => 60,
        };
    }
};

/// whether one comes off on this strip frame, not while he fights
pub fn due(kind: Kind, level: u2, t: u32) bool {
    return switch (kind) {
        .puff => level == 1 and t % 7 == 0,
        .feather => (level == 2 and t % 9 == 0) or (level == 3 and t % 13 == 0),
        .ember => level == 3 and t % 8 == 4,
        .ash => level == 3 and t % 8 == 0,
        .coin => level == 3 and t % 24 == 12,
    };
}

pub const Off = struct {
    kind: Kind,
    /// where it came off, not where he is now: on the ground, over it
    at: [2]f64,
    up: f64,
    left: bool = false,
};

pub fn draw(on: anytype, off: *const Off, which: crumbs.Which, age: u32, seed: u32) void {
    if (age >= off.kind.life()) return;
    const ahead: f64 = if (off.left) -1 else 1;
    const lit = cyborg_ink.in_light(on, &.{});
    var rolls: number.Rolls = .init(seed);
    switch (off.kind) {
        .puff => if (which == .flying) {
            const puff: Puff = .{
                .at = .{ off.at[0] + ahead, off.at[1] },
                .up = off.up + 1,
                .radius = 1.8,
                .ramp = &.{ .snow, .sky, .blue },
                .life = 16,
                .drift = .{ -0.12 * ahead, 0 },
                .rise = 0.35,
                .grows = 1.3,
            };
            puff.draw(lit, age, seed);
        },
        .feather => {
            const mote: Drifting = .{
                .at = .{ off.at[0], off.at[1] + 1 },
                .up = off.up,
                .drift = .{ -0.5 * ahead, 0.02 },
                .rise = 0.2,
                .falls = 0.02,
                .sways = 0.3,
                .phase = rolls.unit() * 6,
                .life = 24,
                .rest = 8,
                .colors = &.{ .red, .red, .wine },
                .shape = .quill,
            };
            mote.draw(lit, which, age + 1);
        },
        .ember, .ash => {
            const burns = off.kind == .ember;
            const mote: Drifting = .{
                .at = off.at,
                .up = off.up,
                .drift = .{ -0.25 * ahead, 0 },
                .rise = 0.5,
                .keeps = 0.97,
                .sways = 0.35,
                .phase = rolls.unit() * 6,
                .life = 18,
                .colors = if (burns)
                    &.{ .sand, .orange, .red, .wine }
                else
                    &.{ .navy, .blue, .navy },
                .shape = if (burns) .chip else .flake,
            };
            mote.draw(if (burns) on else lit, which, age + 1);
        },
        .coin => coin.toss(on, &.{
            .flight = .{
                .at = .{ off.at[0], off.at[1] + 1 },
                .up = off.up,
                .drift = .{ -0.2 * ahead, 0.02 },
                .rise = 0.4,
                .falls = 0.1,
                .bounce = coin.bounce,
            },
            .radius = 1,
            .rest = 5,
            .spin = 0.5,
            .turn = rolls.below(6),
        }, which, age),
    }
}

test "living: each thing off him keeps the px compared with the strips, for its life" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (std.enums.values(Kind)) |kind| for ([_]bool{ false, true }) |left| {
        const off: Off = .{ .kind = kind, .at = .{ 60.4, 70.6 }, .up = 14, .left = left };
        for (0..kind.life() + 4) |n| for ([_]crumbs.Which{ .flying, .lying }) |which| {
            const before = sum;
            draw(pen, &off, which, @intCast(n), 5);
            if (n == 0 and which == .flying) try t.expect(sum != before);
            if (n >= kind.life()) try t.expectEqual(before, sum);
        };
    };
    try t.expectEqual(@as(u64, 9861578692936901247), sum);
}

test "living: no level does what another does, and each does its own" {
    var counts: [4][5]u32 = @splat(@splat(0));
    for (1..4) |level| for (0..24 * 7 * 13) |t| for (std.enums.values(Kind), 0..) |kind, i| {
        counts[level][i] += @intFromBool(due(kind, @intCast(level), @intCast(t)));
    };
    try std.testing.expectEqual([5]u32{ 312, 0, 0, 0, 0 }, counts[1]);
    try std.testing.expectEqual([5]u32{ 0, 243, 0, 0, 0 }, counts[2]);
    try std.testing.expectEqual([5]u32{ 0, 168, 273, 273, 91 }, counts[3]);
}
