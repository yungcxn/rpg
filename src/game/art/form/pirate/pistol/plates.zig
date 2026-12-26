//! the banger's plates, beaten off by balls of the volley: they fly the way of the shot and lie

const std = @import("std");
const cyborg_ink = @import("../../cyborg/ink.zig");
const crumbs = @import("../gun/piece/crumbs.zig");
const coin = @import("coin.zig");
const stamp = @import("stamp.zig");
const Tumble = @import("Tumble.zig");
const Turns = @import("Turns.zig");
const underfoot = @import("underfoot.zig");

pub const life = 72;

const plate = stamp.inked(&.{
    ".....y.",
    "..yyyyb",
    "yyyyybb",
    "yyyyb..",
    ".y.....",
});
const picture: Turns = .of(&plate, stamp.middle_of(&plate));

/// `at` his place, `up` where the ball went in, `way` the shot's: one of the four
pub const Off = struct {
    at: [2]f64,
    up: f64,
    way: [2]f64,
    count: u2,

    fn plate_at(off: *const Off, i: usize) Tumble {
        const nth = cyborg_ink.float(i);
        const from = coin.thrown(off.way, 3 * nth - 3, 2);
        return .{
            .flight = .{
                .at = .{ off.at[0] + from[0], off.at[1] + from[1] },
                .up = off.up + 3,
                .drift = coin.thrown(off.way, 1.2 + 0.9 * nth, 0.1 * nth),
                .rise = 2.8 + 0.5 * nth,
                .falls = 0.3,
                .bounce = Tumble.bounce,
            },
            .spin = 0.2,
            .rest = 18,
        };
    }
};

pub fn draw(pen: anytype, off: *const Off, which: crumbs.Which, age: u32) void {
    if (age >= life) return;
    for (0..off.count) |i| {
        const place = off.plate_at(i).after(which, age + 1) orelse continue;
        place.lay(cyborg_ink.in_light(pen, &.{}), &picture);
    }
}

/// under them as they fly, flat
pub fn shade(pen: anytype, off: *const Off, age: u32) void {
    if (age >= life) return;
    for (0..off.count) |i| {
        const place = off.plate_at(i).flight.after(age + 1);
        if (place.lain != null or place.up >= underfoot.highest) continue;
        underfoot.oval(pen, place.at, 4);
    }
}

test "plates: each flies the way of the shot, lies, and none is left at the end" {
    const t = std.testing;
    for ([_][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |way| for (1..4) |count| {
        const off: Off = .{ .at = .{ 0, 0 }, .up = 12, .way = way, .count = @intCast(count) };
        for (0..count) |i| {
            const one = off.plate_at(i);
            const ends = one.flight.after(life);
            try t.expect(ends.lain != null);
            try t.expect(ends.at[0] * way[0] + ends.at[1] * way[1] > 8);
            try t.expectEqual(null, one.after(.lying, life + 1));
        }
    };
}
