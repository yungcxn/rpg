//! his blade in the turf: it trembles as it goes in, stands while he shoots, earth round it

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const crumbs = @import("../gun/piece/crumbs.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const cutlass_blade = @import("cutlass_blade.zig");

const Stuck = @This();

level: u2,
/// his sword hand as he lets go: over the ground `at`, `up` px
at: [2]f64,
up: f64,
/// as the marks give it, on the screen
degrees: f64 = 99,
left: bool = false,
turned: bool = false,

/// where the blade goes into the ground, whole px from under the hilt
fn foot(stuck: *const Stuck) f64 {
    const aim = std.math.degreesToRadians(stuck.degrees);
    return number.half_even(stuck.up * trig.cos(aim) / trig.sin(aim));
}

/// `age`: strip frames since it went in
pub fn draw(stuck: *const Stuck, pen: anytype, age: u32, t: u32) void {
    const over = number.half_even(stuck.at[1] - 1);
    const dies = @max(0, 1 - cyborg_ink.float(age) * 0.125);
    const swings = 6 * trig.sin(cyborg_ink.float(age) * 2.1) * dies;
    cutlass_blade.draw(pen, .{
        .level = stuck.level,
        .hand = .{ number.half_even(stuck.at[0]), over - number.half_even(stuck.up) },
        .degrees = stuck.degrees + if (stuck.left) -swings else swings,
        .left = stuck.left,
        .turned = stuck.turned,
        .t = t,
        .floor = over + 1,
    });
}

/// the earth it threw up round itself, over the blade; its green is the ground's
pub fn mound(stuck: *const Stuck, on: anytype) void {
    if (!cyborg_ink.has_earth(on, stuck.at)) return;
    const pen = cyborg_ink.in_light(on, &.{});
    const mirror: f64 = if (stuck.left) -1 else 1;
    const x = number.half_even(stuck.at[0]) + stuck.foot();
    const y = number.half_even(stuck.at[1] - 1);
    for ([3][]const u8{ ".uu.uu.", "uwwuwwu", ".gwwwg." }, 0..) |row, down| {
        for (row, 0..) |letter, i| {
            const across = (cyborg_ink.float(i) - 3) * mirror;
            pen.put(x + across, y + cyborg_ink.float(down), switch (letter) {
                'u' => .rust,
                'w' => .wine,
                'g' => .green,
                else => continue,
            });
        }
    }
}

/// the ground's own shade at its foot, under all
pub fn shade(stuck: *const Stuck, on: anytype) void {
    const pen = cyborg_ink.in_light(on, &.{});
    const mirror: f64 = if (stuck.left) -1 else 1;
    const x = number.half_even(stuck.at[0]) + stuck.foot();
    const y = number.half_even(stuck.at[1]);
    for ([4]i32{ 4, 6, 6, 4 }, 0..) |half, down| {
        var i = -half;
        while (i <= half) : (i += 1) {
            pen.put(x + cyborg_ink.float(i) * mirror, y + cyborg_ink.float(down), .green);
        }
    }
}

/// it goes in; his hand pulls it out; his heel kicks it up
pub const Moment = enum { goes_in, pulled, kicked };
pub const earth_life = 46;

/// clods off its foot
pub fn earth(
    pen: anytype,
    at: [2]f64,
    moment: Moment,
    which: crumbs.Which,
    age: u32,
    seed: u32,
) void {
    if (age >= earth_life) return;
    var throw: crumbs.Throw = switch (moment) {
        .goes_in => .{ .kind = .dirt, .count = 8, .power = 1.7, .up = 1, .lift = 2.2, .life = 20 },
        .pulled => .{ .kind = .dirt, .count = 6, .power = 1.6, .up = 2, .lift = 2.2, .life = 20 },
        .kicked => .{ .kind = .dirt, .count = 9, .power = 2.2, .up = 3, .lift = 3, .life = 22 },
    };
    throw.rest = 10;
    const down: f64 = if (moment == .pulled) 0 else 1;
    crumbs.draw(pen, .{ at[0], at[1] + down }, throw, which, age + 1, seed);
}

test "stuck: it stands, trembles and throws earth as the px compared with the strips" {
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (1..4) |level| for ([_]bool{ false, true }) |left| for (0..12) |n| {
        const age: u32 = @intCast(n);
        const stuck: Stuck = .{
            .level = @intCast(level),
            .at = .{ 40.4, 70.6 },
            .up = 13 + 2.5 * cyborg_ink.float(level),
            .degrees = if (left) 81 else 99,
            .left = left,
        };
        stuck.shade(pen);
        stuck.draw(pen, age, age);
        stuck.mound(pen);
        for (std.enums.values(Moment)) |moment| {
            earth(pen, stuck.at, moment, .flying, age * 2, 5);
        }
    };
    try std.testing.expectEqual(@as(u64, 11036527920321497143), sum);
}

test "stuck: no px of the blade is under the turf, and its earth is gone at its time" {
    const t = std.testing;
    const Lowest = struct {
        y: *f64,
        pub fn put(self: @This(), _: f64, y: f64, _: palette.Color) void {
            self.y.* = @max(self.y.*, y);
        }
    };
    for (1..4) |level| for (0..12) |n| {
        var lowest: f64 = 0;
        const stuck: Stuck = .{ .level = @intCast(level), .at = .{ 40, 70 }, .up = 16 };
        stuck.draw(Lowest{ .y = &lowest }, @intCast(n), 0);
        try t.expectEqual(70, lowest);
    };
    for (std.enums.values(Moment)) |moment| for (0..300) |seed| {
        var sum: u64 = 0;
        const pen: PxSum = .{ .sum = &sum };
        for (0..8) |over| {
            const age: u32 = @intCast(earth_life + over);
            crumbs.draw(pen, .{ 40, 70 }, .{
                .kind = .dirt,
                .count = 9,
                .power = 2.2,
                .up = 3,
                .lift = 3,
                .life = 22,
                .rest = 10,
            }, .lying, age + 1, @intCast(seed));
            earth(pen, .{ 40, 70 }, moment, .lying, age, @intCast(seed));
        }
        try t.expectEqual(0, sum);
    };
}
