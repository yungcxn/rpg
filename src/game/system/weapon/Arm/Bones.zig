//! where the zombie's own arm is from tick to tick: in his hand, on somebody, fallen, on its way

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const Player = @import("../../../Player.zig");
const loose_arm = @import("../../../art/form/zombie/loose_arm.zig");
const number = @import("../../../art/base/number.zig");
const player_form_zombie = @import("../../../player/form/zombie.zig");
const player_form_zombie_arm = @import("../../../player/form/zombie/arm.zig");

const Bones = @This();
const Joints = loose_arm.Joints;
pub const How = enum { in_hand, on_foe, dragged, fallen, crawls };

how: How = .in_hand,
/// it was drawn somewhere before: from there it glides
known: bool = false,
/// px of the world
joints: Joints = nowhere,
hand: loose_arm.Pointing = .{ .degrees = 0, .side = .right },
/// how far its fingers are open
open: f64 = 0.8,
/// it is before him, not behind
over: bool = true,
/// where it was as it changed hands, and how much of the way from there it has gone
from: Joints = nowhere,
glided: f64 = 1,
fall: loose_arm.Fall = .from(nowhere),
/// the strip it was last held in
strip: u32 = 0,
/// where its shoulder end was as he bent for it, and how much of the way up it is
loose_end: [3]f64 = .{ 0, 0, 0 },
pulled: f64 = 0,
/// the way it goes on its fingers, degrees on the ground
way: f64 = 0,
/// ticks it has been as it is
ticks: u16 = 0,

const nowhere: Joints = .{ .room = @splat(@splat(0)), .bones = 2 };

const slant = 0.6;
const deg = std.math.pi / 180.0;

/// it is let go of, or taken: from here on it is `how`
pub fn turns(self: *Bones, how: How) void {
    self.how = how;
    self.from = self.joints;
    self.glided = 0;
    self.ticks = 0;
    self.fall = .from(self.joints);
    if (how == .dragged) {
        self.loose_end = self.joints.root();
        self.pulled = 0;
    }
}

fn palm_of(player: *const Player) [3]f64 {
    const feet = fixed.to_float(player.feet_middle());
    const mark = player_form_zombie.shown(player).frame().mark(.hand);
    return player_form_zombie_arm.palm(.{ feet[0], feet[1] }, mark, player.dir == .left);
}

/// as his picture has it; what jumps from one strip to the next glides
pub fn held(self: *Bones, player: *const Player) void {
    const glides_by = 1.0 / 4.6;
    const jumps_px = 3;
    const own = player_form_zombie_arm.held(player) orelse return;
    const now = own.joints(palm_of(player));
    if (self.known and own.strip.first != self.strip and self.glided >= 1) {
        const a = self.joints.wrist();
        const b = now.wrist();
        if (@abs(a[0] - b[0]) + @abs(a[1] - a[2] - b[1] + b[2]) > jumps_px) {
            self.from = self.joints;
            self.glided = 0;
        }
    }
    self.strip = own.strip.first;
    self.over = own.is_over();
    if (!self.known) self.glided = 1;
    if (self.glided < 1) {
        self.glided += glides_by;
        self.joints = .blend(&self.from, &now, self.glided);
        const side = own.hand().side;
        self.hand = self.hand.eased(own.hand().degrees);
        self.hand.side = side;
        self.open += (own.open() - self.open) * 0.37;
    } else {
        self.joints = now;
        self.hand = own.hand();
        self.open = own.open();
    }
    self.known = true;
}

/// its hand shut on somebody at `grip`, its other end hangs, or is in his hand
pub fn hangs(
    self: *Bones,
    level: u2,
    grip: loose_arm.Grip,
    climbs: bool,
    his: ?*const Player,
    aside: f64,
) void {
    // it jumps on who it takes in so many ticks
    const jumps_in = 6;
    const pulls_by = 0.07;
    self.ticks +|= 1;
    var at = grip.at;
    if (self.how == .on_foe and self.ticks < jumps_in) {
        const share = @as(f64, @floatFromInt(self.ticks)) / jumps_in;
        for (&at, self.from.wrist()) |*axis, was| axis.* = number.mix(was, axis.*, share);
    }
    var root: ?[3]f64 = null;
    if (his) |player| {
        self.pulled = @min(1, self.pulled + pulls_by);
        var end = palm_of(player);
        for (&end, self.loose_end) |*axis, was| axis.* = number.mix(was, axis.*, self.pulled);
        root = end;
    }
    self.fall.tick(level, .{ .root = root, .hand = at, .his = his != null, .aside = aside });
    self.joints = self.fall.now;
    self.hand = self.hand.eased(grip.hand.degrees);
    self.hand.side = grip.hand.side;
    self.open += (@as(f64, if (climbs) 1 else 0.34) - self.open) * 0.29;
}

/// nobody has it
pub fn falls(self: *Bones, level: u2) void {
    self.ticks +|= 1;
    self.fall.tick(level, .{});
    self.joints = self.fall.now;
    self.hand = self.hand.eased(loose_arm.Pointing.of(&self.joints, 0, 0).degrees);
    self.open += (0.35 - self.open) * 0.16;
}

/// a tick nearer to `goal`, px of the world, at `speed`; true: it is there
pub fn crawls(self: *Bones, level: u2, goal: [2]f64, speed: f64) bool {
    const gets_up_in = 10;
    const at = self.joints.wrist();
    const off = [2]f64{ goal[0] - at[0], (goal[1] - at[1]) / slant };
    const far = trig.hypot(off[0], off[1]);
    const toward = trig.atan2(off[1], off[0]) / deg;
    if (self.ticks == 0) self.way = toward;
    self.ticks +|= 1;
    self.way += (number.past(toward - self.way + 180, 360) - 180) * 0.1;
    if (far <= speed) return true;
    const goes = [2]f64{ off[0] / far * speed, off[1] / far * speed * slant };
    const wrist = [2]f64{ at[0] + goes[0], at[1] + goes[1] };
    const now = loose_arm.stand(level, wrist, self.way, self.frame(), 1, .crouched);
    if (self.ticks < gets_up_in) {
        // where it lay comes along with it
        const share = @as(f64, @floatFromInt(self.ticks)) / gets_up_in;
        self.from = self.from.moved(goes);
        self.joints = .blend(&self.from, &now, share);
        // the hand goes its own way, however the rest gets up
        const last = self.joints.bones;
        self.joints.room[last][0] = wrist[0];
        self.joints.room[last][1] = wrist[1];
    } else self.joints = now;
    self.hand = .of(&self.joints, 0, 0);
    self.open = 1;
    return false;
}

/// it is up on its fingers
pub fn is_up(self: *const Bones) bool {
    return self.how == .crawls and self.ticks > 6;
}

/// frames of its own clock
pub fn frame(self: *const Bones) f64 {
    return @floatFromInt(self.ticks / 2);
}

test "bones: it falls, gets up on its fingers and goes where it is called, no joint jumps" {
    const t = std.testing;
    for (1..4) |level| {
        var own: Bones = .{};
        own.joints = loose_arm.lay(@intCast(level), .{ 0, 0, 14 }, 0, .{ 40, 10, -20 });
        own.turns(.fallen);
        for (0..40) |_| own.falls(@intCast(level));
        for (own.joints.all()) |at| try t.expect(at[2] < 3);
        own.turns(.crawls);
        var ticks: usize = 0;
        while (ticks < 200) : (ticks += 1) {
            const before = own.joints.wrist();
            if (own.crawls(@intCast(level), .{ -80, 30 }, 1.3)) break;
            const now = own.joints.wrist();
            try t.expect(@abs(now[0] - before[0]) <= 1.31 and @abs(now[1] - before[1]) <= 0.8);
        }
        try t.expect(ticks > 40 and ticks < 120);
    }
}
