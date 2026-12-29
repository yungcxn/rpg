//! what of the zombie's own arm his moves and his picture go by: where it is, who hangs on it

const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../fight/combat.zig");
const fight_form_zombie_arm = @import("../fight/form/zombie/arm.zig");

const ZombieArm = @This();

where: Where = .in_hand,
/// who it hangs on is small and near enough to get hold of its loose end
in_reach: bool = false,
/// it has somebody too big for him to lift
on_big: bool = false,
/// after his shoulder his head
butts_next: bool = false,
/// the way he looked as he began to swing round who it has
swung_from: SheetStrip.Dir = .right,
/// ticks since it climbed back into his hand
since_home: u16 = never,

const never = 0xffff;

pub const Where = enum {
    in_hand,
    /// it hangs on somebody by itself
    on_foe,
    /// he has its other end, who it hangs on comes along
    dragged,
    /// it fell off, or comes home on its fingers
    away,
};

pub fn step(self: *ZombieArm) void {
    self.since_home +|= 1;
}

/// it is his again, whatever it was at
pub fn returns(self: *ZombieArm) void {
    self.* = .{ .since_home = self.since_home };
}

/// it climbed back up into his hand
pub fn comes_home(self: *ZombieArm) void {
    self.* = .{ .since_home = 0 };
}

/// the move a press starts as things stand
pub fn pressed(self: *const ZombieArm, move: combat.Move) combat.Move {
    if (move != .light1 and move != .heavy) return move;
    const light = move == .light1;
    if (light) return switch (self.where) {
        .in_hand => move,
        .on_foe, .dragged, .away => if (self.butts_next)
            fight_form_zombie_arm.butts
        else
            fight_form_zombie_arm.shoulders,
    };
    return switch (self.where) {
        .in_hand => move,
        .on_foe => {
            if (!self.in_reach) return fight_form_zombie_arm.calls;
            // it leaves the big one and takes hold of a small one
            return if (self.on_big) move else fight_form_zombie_arm.smashes;
        },
        .dragged, .away => fight_form_zombie_arm.calls,
    };
}

/// the light key still held goes on into the drag
pub fn drags(self: *const ZombieArm) bool {
    return self.where == .on_foe and self.in_reach and !self.on_big;
}

test "arm: a press does what is left to him, by where his arm is" {
    const t = @import("std").testing;
    var own: ZombieArm = .{};
    try t.expectEqual(.light1, own.pressed(.light1));
    try t.expectEqual(.heavy, own.pressed(.heavy));
    try t.expect(!own.drags());
    own.where = .on_foe;
    try t.expectEqual(fight_form_zombie_arm.shoulders, own.pressed(.light1));
    try t.expectEqual(fight_form_zombie_arm.calls, own.pressed(.heavy));
    own.in_reach = true;
    try t.expectEqual(fight_form_zombie_arm.smashes, own.pressed(.heavy));
    try t.expect(own.drags());
    own.on_big = true;
    try t.expectEqual(.heavy, own.pressed(.heavy));
    try t.expect(!own.drags());
    own.butts_next = true;
    try t.expectEqual(fight_form_zombie_arm.butts, own.pressed(.light1));
    own.returns();
    try t.expectEqual(.light1, own.pressed(.light1));
}
