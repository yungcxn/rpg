//! where the anchor is and how it lies: one thing, always there, at his back or out there

const Whereabouts = @This();

const Turn = @import("../../../art/form/pirate/anchor/forged/Turn.zig");
const head_wake = @import("../../../art/form/pirate/anchor/head_wake.zig");

pub const Where = enum {
    /// stands on its crown at his back, his hands are free
    back,
    /// swung or carried on the chain out of his hand
    hand,
    /// lies out there or comes home by itself
    out,
    /// ploughs behind him as he goes
    towed,
    /// under the grass, a hump is all there is of it
    under,
    /// thrown up out of the ground, on its way down
    risen,
};

/// one strip frame of its way, for its smear
pub const Past = struct { at: [2]f32, up: f32, turn: Turn, hand: ?[3]f32 };

where: Where = .back,
/// the ground under its ring, the hump's middle while it is under; field px as `feet_middle` is
at: [2]f32 = .{ 0, 0 },
/// px the ring is over the ground
up: f32 = 0,
turn: Turn = .{ .yaw = 0, .pitch = -90 },
/// he looked left as it left him: it lies mirrored
left: bool = false,
/// behind him on the screen, not before him
behind: bool = false,
/// laid by the bodies' marks: `turn` is Turn.seen, `at` and `up` are a place on the screen
marked: bool = false,
/// it tears the ground where it goes
ploughs: bool = false,
/// its head draws its smear through the air
smears: bool = false,
/// its last strip frames, the newest last, `pasts` of them
past: [head_wake.ways]Past = undefined,
pasts: u2 = 0,
