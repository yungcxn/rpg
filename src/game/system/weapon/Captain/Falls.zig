//! the balls that fall out of the sky: each on its spot, landing on its tick whatever he does

const std = @import("std");
const sky_ball = @import("../../../art/form/pirate/captain/sky_ball.zig");

const Falls = @This();

const most = 8;
const frame_ticks = 2;

/// what a ball is: it sets its size, its harm, what it leaves
pub const Kind = enum {
    /// the stab's own, the small ones after it
    stab,
    small,
    /// on the spyglass's spot
    glass,
    /// into the arms' hands at the third level
    comet,
};

pub const Fall = struct {
    live: bool = false,
    kind: Kind = .stab,
    /// how many balls of the same call come before it
    nth: u8 = 0,
    level: u2 = 1,
    /// the tick it begins to fall, its warning with it
    tick: u32 = 0,
    /// strip frames it falls
    frames: u8 = 11,
    /// field px
    at: [2]f32 = .{ 0, 0 },
    /// it comes from over his right shoulder
    left: bool = false,

    /// strip frames it is old, null: not yet or down already
    pub fn age(one: *const Fall, tick: u32) ?u32 {
        if (!one.live or tick < one.tick) return null;
        const passed = (tick - one.tick) / frame_ticks;
        return if (passed <= one.frames) passed else null;
    }

    pub fn lands_at(one: *const Fall) u32 {
        return one.tick + one.frames * frame_ticks;
    }

    /// as its drawing asks for it, `soles` px down the screen
    pub fn shown(one: *const Fall, soles: f64) sky_ball.Ball {
        return .{
            .level = one.level,
            .at = .{ one.at[0], one.at[1] + soles },
            .frames = one.frames,
            .size = switch (one.kind) {
                .stab => 1.05,
                .small => 0.5,
                .glass, .comet => 1.25,
            },
            .left = one.left,
        };
    }
};

list: [most]Fall = @splat(.{}),

/// null: `most` are in the air, that ball does not come (the masher says it never happens)
pub fn room(falls: *Falls) ?*Fall {
    for (&falls.list) |*one| if (!one.live) return one;
    return null;
}

test "falls: a ball waits, falls, is down on its tick" {
    const t = std.testing;
    const one: Fall = .{ .live = true, .tick = 10 };
    try t.expectEqual(null, one.age(9));
    try t.expectEqual(0, one.age(10));
    try t.expectEqual(11, one.age(one.lands_at()));
    try t.expectEqual(null, one.age(one.lands_at() + frame_ticks));
}
