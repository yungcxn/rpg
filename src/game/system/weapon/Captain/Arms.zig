//! the arms of the deep he has called: what each is about, whom it holds

const std = @import("std");
const Kraken = @import("../../../art/form/pirate/captain/Kraken.zig");
const shackle = @import("../../../art/form/pirate/captain/kraken/shackle.zig");

const Arms = @This();

/// two rounds of big ones tied by the butt, a third butt, two swings, two of the ship
const most = 10;
const frame_ticks = 2;

pub const Deed = enum {
    /// drawn back, then all its length along the grass
    slams,
    /// round a small one, up with it, down with it
    lifts,
    /// up with a small one till the comet or the salvo falls
    holds_up,
    /// low round a big one's shins
    ties,
    /// it has done all and goes back into the ground
    sinks,
};

/// which call of his brought it
pub const By = enum { swing, glass, butt, ship };

pub const Arm = struct {
    live: bool = false,
    deed: Deed = .slams,
    by: By = .swing,
    level: u2 = 1,
    /// the tick it was called: slabs, splash and hole begin there
    tick: u32 = 0,
    /// its drawing's own state in field px, a strip frame a step; the rules set its pose
    kraken: Kraken = undefined,
    /// whom it is after or holds; the slot of a dead one is let go of at once
    mob: ?u8 = null,
    /// the tick it closed round that one; that it let go again: the bands go down
    closed: ?u32 = null,
    freed: ?u32 = null,
    /// the feet of who is tied, where he was last: he may be gone by now
    feet: [2]f32 = .{ 0, 0 },
    /// where who hangs in it has his feet, and px over the field: Kraken.middle, once a step
    hangs: [2]f32 = .{ 0, 0 },
    lift: f32 = 0,
    /// blows a tied one has taken since it closed
    blows: u8 = 0,
    /// strip frames it is drawn back on, falls or closes on, lies for
    rears: u8 = 0,
    does: u8 = 0,
    lies: u8 = 0,
    /// where a tied one was and looked as it closed, subpixels
    kept: @Vector(2, i32) = .{ 0, 0 },
    faces: @Vector(2, i32) = .{ 0, 0 },

    /// the bands round a big one's shins, null: none are seen
    pub fn bands(arm: *const Arm, tick: u32, soles: f64) ?shackle.Hold {
        if (!arm.live or arm.deed == .slams or arm.deed == .lifts or arm.deed == .holds_up)
            return null;
        const closed = arm.closed orelse return null;
        const freed: ?u32 = if (arm.freed) |then| (tick -| then) / frame_ticks else null;
        if (freed) |frames| if (frames >= shackle.falls) return null;
        return .{
            .at = .{ arm.feet[0], arm.feet[1] + soles },
            .left = arm.kraken.look[0] < 0,
            .held = (tick -| closed) / frame_ticks,
            .freed = freed,
        };
    }
};

list: [most]Arm = @splat(.{}),
// how many came so far: no two sway alike
count: u32 = 0,

/// a slot for one more; none free: the oldest that sinks gives its up, else none comes
pub fn room(arms: *Arms) ?*Arm {
    var slot: ?*Arm = null;
    for (&arms.list) |*arm| {
        if (!arm.live) return arm;
        if (arm.deed != .sinks) continue;
        if (slot == null or arm.tick < slot.?.tick) slot = arm;
    }
    return slot;
}

/// the arm that is after foe `mob` or holds it, null: none
pub fn of(arms: *Arms, mob: u8) ?*Arm {
    for (&arms.list) |*arm| if (arm.live and arm.mob == mob) return arm;
    return null;
}

/// an arm has closed round foe `mob`
pub fn holds(arms: *Arms, mob: u8) bool {
    const arm = arms.of(mob) orelse return false;
    return arm.closed != null;
}

/// px foe i hangs over the field in an arm, null: none holds it up
pub fn lift_of(arms: *const Arms, i: usize) ?f32 {
    for (&arms.list) |*arm| {
        if (!arm.live or arm.closed == null or arm.freed != null) continue;
        if (arm.deed != .lifts and arm.deed != .holds_up) continue;
        if (arm.mob == @as(u8, @intCast(i))) return arm.lift;
    }
    return null;
}

pub fn any(arms: *const Arms) bool {
    for (&arms.list) |*arm| if (arm.live) return true;
    return false;
}

test "arms: one too many takes the place of the oldest that sinks, never of one at work" {
    const t = std.testing;
    var arms: Arms = .{};
    for (&arms.list, 0..) |*arm, i| arm.* = .{ .live = true, .tick = @intCast(i) };
    try t.expectEqual(null, arms.room());
    arms.list[4].deed = .sinks;
    arms.list[3].deed = .sinks;
    try t.expectEqual(&arms.list[3], arms.room());
}

test "arms: who hangs is lifted, who is tied has bands till they are down" {
    const t = std.testing;
    var arms: Arms = .{};
    const arm = &arms.list[0];
    arm.* = .{
        .live = true,
        .deed = .holds_up,
        .kraken = .init(.{ 0, 0 }, .{ 1, 0 }, 3, 1, 0),
        .mob = 7,
        .closed = 100,
        .lift = 30,
    };
    try t.expectEqual(30, arms.lift_of(7));
    try t.expectEqual(null, arms.lift_of(6));
    try t.expectEqual(null, arm.bands(120, 4));
    arm.deed = .ties;
    try t.expectEqual(null, arms.lift_of(7));
    try t.expectEqual(10, arm.bands(120, 4).?.held);
    arm.deed = .sinks;
    arm.freed = 120;
    try t.expect(arm.bands(120 + shackle.falls * frame_ticks - 1, 4) != null);
    try t.expectEqual(null, arm.bands(120 + shackle.falls * frame_ticks, 4));
}
