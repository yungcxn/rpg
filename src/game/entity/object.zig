//! what lies in the way: pots and rocks to lift and throw, bushes to cut, statues to break

const fixed = @import("engine:fixed.zig");

pub const max = 64;

pub const Id = enum(u8) {
    pot,
    rock,
    bush,
    // a gargoyle's (system/fight/statue.zig)
    statue,

    pub fn liftable(self: Id) bool {
        return switch (self) {
            .pot, .rock => true,
            .bush, .statue => false,
        };
    }
};

/// how a statue stands: the way it looks, its claw raised or not
pub const Statue = extern struct {
    way: enum(u8) { down, right, left } = .down,
    raised: bool = false,

    /// the way out of its front
    pub fn out(self: Statue) @Vector(2, i32) {
        return switch (self.way) {
            .down => .{ 0, fixed.one },
            .right => .{ fixed.one, 0 },
            .left => .{ -fixed.one, 0 },
        };
    }
};
