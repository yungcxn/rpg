//! the wind before a duel: dust and blades of grass low over the turf, toward him, and then none

const std = @import("std");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const Drifting = @import("Drifting.zig");
const coin = @import("coin.zig");

pub const life = 10;

/// `grass` is the ground's own shade
pub const What = enum { dust, grass };

/// `feet` his, `look` his: it comes from there, as his thumb throws the coin
pub fn draw(on: anytype, feet: [2]f64, look: [2]f64, what: What, age: u32, seed: u32) void {
    if (age >= life) return;
    const pen = cyborg_ink.in_light(on, &.{});
    var rolls: number.Rolls = .init(seed);
    for (0..16) |i| {
        const ahead = rolls.between(20, 130);
        const aside = rolls.between(-14, 20);
        const off = coin.thrown(look, ahead, aside);
        const grass = i % 3 == 0;
        const mote: Drifting = .{
            .at = .{ feet[0] + off[0], feet[1] + off[1] },
            .up = rolls.between(1, 7),
            .drift = coin.thrown(look, -rolls.between(2.2, 3.8), 0),
            .rise = 0.1,
            .falls = 0.015,
            .sways = 0.2,
            .life = @intCast(number.count_of(11 * rolls.between(0.5, 0.95))),
            .phase = rolls.unit() * 6,
            .colors = if (grass) &.{ .lime, .green, .green } else &.{ .snow, .sky, .sky, .snow },
            .shape = if (grass) .quill else .dot,
            .long = if (grass) 0 else 7,
        };
        if (grass == (what == .grass)) mote.draw(pen, .flying, age + 1);
    }
}

test "gust: it keeps the px compared with the picked strips' own drawing" {
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for ([_][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |look| for (0..life) |n| {
        for ([_]What{ .dust, .grass }) |what| {
            draw(pen, .{ 60.4, 70.6 }, look, what, @intCast(n), 5);
        }
    };
    try std.testing.expectEqual(@as(u64, 7335204508592029903), sum);
}
