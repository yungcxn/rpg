//! a hanged one as it is seen now: its places in px of the view, which way it looks, how awake

/// px round the picture's middle, the rope's from the hook on, then its limbs (`of`), then hem and
/// hair or the end of its cloth
at: []const [2]f64,
/// rope places before its neck
knots: usize,
/// 1 right, -1 left
faces: f64,
/// 0 it hangs, 1 its head is up and its mouth open
awake: f64,
/// 0 its head hangs off the rope, 1 it goes ahead of its trunk
leads: f64,
/// its hands are at something
reaches: bool,
/// frames of 2 ticks
frame: u32,

const pen = @import("pen.zig");
const Seen = @This();

/// the places past the rope: the left ones, then the right ones
pub const Limb = enum(u4) {
    hip,
    elbow_l,
    hand_l,
    knee_l,
    foot_l,
    elbow_r,
    hand_r,
    knee_r,
    foot_r,
};
const limbs = 9;

pub const Side = struct { elbow: Limb, hand: Limb, knee: Limb, foot: Limb };
const left: Side = .{ .elbow = .elbow_l, .hand = .hand_l, .knee = .knee_l, .foot = .foot_l };
const right: Side = .{ .elbow = .elbow_r, .hand = .hand_r, .knee = .knee_r, .foot = .foot_r };

pub fn of(self: *const Seen, which: Limb) [2]f64 {
    return self.at[self.knots + 1 + @backingInt(which)];
}

/// the `nth` place past its limbs
pub fn past(self: *const Seen, nth: usize) [2]f64 {
    return self.at[self.knots + 1 + limbs + nth];
}

pub fn neck(self: *const Seen) [2]f64 {
    return self.at[self.knots];
}

pub fn near(self: *const Seen) Side {
    return if (self.faces > 0) right else left;
}

pub fn far(self: *const Seen) Side {
    return if (self.faces > 0) left else right;
}

/// its trunk: how long, down it, across it to the right
pub const Trunk = struct { long: f64, down: [2]f64, across: [2]f64 };

pub fn trunk(self: *const Seen) Trunk {
    const from = self.neck();
    const to = self.of(.hip);
    const gap = pen.far_of(from, to);
    const long = if (gap == 0) 1 else gap;
    const down = [2]f64{ (to[0] - from[0]) / long, (to[1] - from[1]) / long };
    const to_right = -down[1] >= 0;
    return .{
        .long = long,
        .down = down,
        .across = if (to_right) .{ -down[1], down[0] } else .{ down[1], -down[0] },
    };
}

/// `at` moved `off` px across the trunk
pub fn aside(at: [2]f64, own: Trunk, off: f64) [2]f64 {
    return .{ at[0] + own.across[0] * off, at[1] + own.across[1] * off };
}
