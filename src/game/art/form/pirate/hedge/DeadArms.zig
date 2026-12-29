//! the hedge's twelve arms and all they do: they bar the way, grab, fling, feel boots, bow, part

const std = @import("std");
const HedgeArm = @import("Arm.zig");
const Hand = HedgeArm.Hand;

all: [count]HedgeArm = resting,

const DeadArms = @This();

pub const count = 2 * each_side;
const each_side = 6;

// from the thicket's edge inward: px the root is in from the edge and down, its sleeve, where the
// wrist hangs, the way of the elbow, the hand's angle, on the left; the right is turned over
const Root = struct { in: f64, down: f64, sleeve: u2, x: f64, up: f64, elbow: f64, angle: f64 };
const roots = [each_side]Root{
    .{ .in = -1, .down = 54, .sleeve = 1, .x = 8, .up = 19, .elbow = 1, .angle = -65 },
    .{ .in = 6, .down = 56, .sleeve = 0, .x = 13, .up = 15, .elbow = -1, .angle = -100 },
    .{ .in = 15, .down = 58, .sleeve = 2, .x = 11, .up = 17, .elbow = 1, .angle = -75 },
    .{ .in = 2, .down = 61, .sleeve = 1, .x = 18, .up = 9, .elbow = -1, .angle = -45 },
    .{ .in = 10, .down = 63, .sleeve = 0, .x = 14, .up = 11, .elbow = 1, .angle = -110 },
    .{ .in = 16, .down = 65, .sleeve = 1, .x = 14, .up = 6, .elbow = -1, .angle = -35 },
};
// each one's own, as in the picked strip
const beats = [count]f64{
    5.606, 6.676, 7.157, 8.482, 6.659, 8.301, 0.261, 4.191, 8.49, 5.841, 8.108, 1.019,
};
/// px the edges of the way stand off its middle
const half_way = 28;
/// the row of the picked strip the hedge's middle lies on
pub const foot_row = 68;

pub const Side = enum { left, right };

const Place = struct {
    root: *const Root,
    side: Side,
    nth: usize,

    fn of(k: usize) Place {
        const nth = k % each_side;
        return .{ .root = &roots[nth], .side = if (k < each_side) .left else .right, .nth = nth };
    }

    fn way(place: Place) f64 {
        return if (place.side == .left) 1 else -1;
    }

    /// an angle as the left has it
    fn angle(place: Place, left: f64) f64 {
        return if (place.side == .left) left else -180 - left;
    }

    fn bars(place: Place) Hand {
        const higher: f64 = if (place.side == .left) 0 else 2;
        return .{
            .x = place.way() * place.root.x,
            .y = -place.root.up - higher,
            .angle = place.angle(place.root.angle),
            .curl = 0.12,
            .elbow = place.root.elbow * place.way(),
        };
    }
};

fn index(side: Side, nth: usize) usize {
    return if (side == .left) nth else each_side + nth;
}

pub const resting: [count]HedgeArm = blk: {
    var out: [count]HedgeArm = undefined;
    for (&out, 0..) |*arm, k| {
        const place: Place = .of(k);
        const lower: f64 = if (place.side == .left) 0 else 1;
        const sleeve = (@as(usize, place.root.sleeve) + @as(usize, @intFromFloat(lower))) % 3;
        arm.* = .{
            .root = .{
                -place.way() * (half_way - place.root.in),
                place.root.down + lower - foot_row,
            },
            .sleeve = @fromBackingInt(@intCast(sleeve)),
            .side = place.way(),
            .beat = beats[k],
            .at = place.bars(),
            .wants = place.bars(),
        };
        rests(arm);
    }
    break :blk out;
};

fn rests(arm: *HedgeArm) void {
    arm.pull = 0.3;
    arm.keep = 0.6;
    arm.sway = 1.6;
    arm.grope = 0.3;
    arm.shivers = false;
    arm.before = 0;
}

fn bar_one(arms: *DeadArms, k: usize) void {
    arms.all[k].wants = Place.of(k).bars();
    rests(&arms.all[k]);
}

pub fn step(arms: *DeadArms) void {
    for (&arms.all) |*arm| arm.tick();
}

/// they close the way
pub fn bar(arms: *DeadArms) void {
    for (0..count) |k| arms.bar_one(k);
}

/// somebody comes: every hand up and open
pub fn stir(arms: *DeadArms) void {
    for (&arms.all, 0..) |*arm, k| {
        const place: Place = .of(k);
        const bars = place.bars();
        arm.wants = .{
            .x = bars.x - place.way() * 7,
            .y = bars.y - 5,
            .angle = bars.angle,
            .curl = 0,
            .elbow = bars.elbow,
        };
        arm.sway = 0.5;
        arm.pull = 0.35;
        arm.keep = 0.6;
        arm.grope = 0;
    }
}

// what the three that grab have of him: px off his feet, up from them, the angle
const Hold = struct { arm: usize, x: f64, up: f64, angle: f64 };
const holds = [_]Hold{
    .{ .arm = index(.left, 5), .x = -8, .up = 8, .angle = 20 },
    .{ .arm = index(.right, 5), .x = 8, .up = 8, .angle = 160 },
    .{ .arm = index(.right, 2), .x = 2, .up = 20, .angle = 150 },
};
/// px a hand on him lies before him
const on_him = 24;

fn aim(arms: *DeadArms, hold: Hold, feet: [2]f64, curl: f64) void {
    const arm = &arms.all[hold.arm];
    arm.wants = .{
        .x = feet[0] + hold.x - arm.root[0],
        .y = feet[1] - arm.root[1] - hold.up,
        .angle = hold.angle,
        .curl = curl,
        .elbow = -Place.of(hold.arm).way(),
    };
}

/// all go for him, three will have him; `feet`: his, px off the hedge's middle
pub fn lunge(arms: *DeadArms, feet: [2]f64) void {
    for (&arms.all, 0..) |*arm, k| {
        const place: Place = .of(k);
        arm.pull = 0.6;
        arm.keep = 0.62;
        arm.before = 0;
        arm.wants = .{
            .x = place.way() * 18,
            .y = if (place.nth % 2 == 1) -8 else -14,
            .angle = if (place.side == .left) 30 else 150,
            .curl = 0.3,
            .elbow = place.root.elbow * place.way(),
        };
    }
    for (holds) |hold| {
        arms.all[hold.arm].before = on_him;
        arms.aim(hold, feet, 0.2);
    }
}

/// their hands are on him this very frame, and shut
pub fn snatch(arms: *DeadArms) void {
    for (holds) |hold| arms.all[hold.arm].at = arms.all[hold.arm].wants;
}

pub fn shake(arms: *DeadArms, feet: [2]f64) void {
    for (holds) |hold| arms.aim(hold, feet, 0.9);
}

pub fn fling(arms: *DeadArms) void {
    for (holds) |hold| {
        const place: Place = .of(hold.arm);
        const arm = &arms.all[hold.arm];
        arm.before = 0;
        arm.wants = .{
            .x = place.way() * (3 - @as(f64, @floatFromInt(place.nth % 3))),
            .y = -19,
            .angle = if (place.side == .left) -75 else -105,
            .curl = 0,
            .elbow = place.way(),
        };
    }
}

// the two that feel his boots, px off them; then what their fingers do, a frame each
const feelers = [_]Hold{
    .{ .arm = index(.left, 5), .x = -13, .up = 0, .angle = 10 },
    .{ .arm = index(.right, 5), .x = 13, .up = 0, .angle = 170 },
};
const Touch = struct { in: f64, up: f64, curl: f64 };
const touches = [_]Touch{
    .{ .in = 0, .up = 0, .curl = 0.8 }, .{ .in = 1, .up = 0, .curl = 0.8 },
    .{ .in = 2, .up = 1, .curl = 0.2 }, .{ .in = 2, .up = 1, .curl = 0.2 },
    .{ .in = 1, .up = 0, .curl = 0.9 }, .{ .in = 1, .up = 0, .curl = 0.9 },
    .{ .in = 0, .up = 0, .curl = 0.2 }, .{ .in = 1, .up = 1, .curl = 0.9 },
    .{ .in = 1, .up = 0, .curl = 0.9 },
};
pub const feel_frames = touches.len;

/// they go for him as for the man, two only for his boots
pub fn reach(arms: *DeadArms, feet: [2]f64) void {
    for (&arms.all, 0..) |*arm, k| {
        const place: Place = .of(k);
        arm.pull = 0.6;
        arm.keep = 0.62;
        arm.wants = .{
            .x = place.way() * 14,
            .y = if (place.nth % 2 == 1) -14 else -17,
            .angle = if (place.side == .left) 20 else 160,
            .curl = 0.3,
            .elbow = place.root.elbow * place.way(),
        };
    }
    for (feelers) |feeler| {
        const arm = &arms.all[feeler.arm];
        arms.aim(feeler, feet, 0.2);
        arm.wants.elbow = Place.of(feeler.arm).way();
        arm.before = on_him;
        arm.keep = 0.48;
    }
}

pub fn feel(arms: *DeadArms, feet: [2]f64, frame: usize) void {
    const touch = touches[frame];
    for (feelers) |feeler| {
        const way = Place.of(feeler.arm).way();
        var hold = feeler;
        hold.x += touch.in * way;
        hold.up = touch.up;
        arms.aim(hold, feet, touch.curl);
        arms.all[feeler.arm].wants.elbow = way;
    }
}

const bowed = [each_side]f64{ 15, 17, 13, 16, 14, 12 };

/// they know him: every wrist drops
pub fn bow(arms: *DeadArms) void {
    for (&arms.all, 0..) |*arm, k| {
        const place: Place = .of(k);
        arm.sway = 0;
        arm.pull = 0.6;
        arm.keep = 0.6;
        arm.shivers = true;
        arm.wants = .{
            .x = place.way() * (4 + @as(f64, @floatFromInt(place.nth % 3))),
            .y = -bowed[place.nth],
            .angle = if (place.side == .left) 75 else 105,
            .curl = 0.35,
            .elbow = -place.way(),
        };
    }
}

pub fn let_go(arms: *DeadArms) void {
    for (&arms.all) |*arm| arm.before = 0;
}

pub fn be_still(arms: *DeadArms) void {
    for (&arms.all) |*arm| arm.shivers = false;
}

/// they lie down in three goes, and get up again in three
pub const goes = 3;
const lies_down = [each_side]u2{ 2, 1, 0, 1, 1, 0 };
const gets_up = [each_side]u2{ 0, 1, 2, 1, 1, 2 };
const lies = [each_side][2]f64{
    .{ 19, 8 }, .{ 17, 5 }, .{ 20, 4 }, .{ 18, 6 }, .{ 20, 2 }, .{ 19, 1 },
};

pub fn part(arms: *DeadArms, go: usize) void {
    for (&arms.all, 0..) |*arm, k| {
        const place: Place = .of(k);
        if (lies_down[place.nth] != go) continue;
        arm.pull = 0.16;
        arm.keep = 0.74;
        arm.wants = .{
            .x = -place.way() * lies[place.nth][0],
            .y = -lies[place.nth][1],
            .angle = if (place.side == .left) 175 else 5,
            .curl = 0.3,
            .elbow = place.way(),
        };
    }
}

// behind him one still salutes, and his neighbour pulls him down
const late = index(.right, 0);
const pal = index(.right, 2);

pub fn close(arms: *DeadArms, go: usize) void {
    for (0..count) |k| {
        if (gets_up[Place.of(k).nth] == go and k != late and k != pal) arms.bar_one(k);
    }
}

pub fn salute_late(arms: *DeadArms) void {
    const arm = &arms.all[late];
    arm.wants = .{ .x = 3, .y = -18, .angle = -100, .curl = 0.1, .elbow = 1 };
    arm.pull = 0.3;
    arms.bar_one(pal);
}

/// how far the late one's hand is over the pal's root, px
fn between(arms: *const DeadArms) f64 {
    return arms.all[late].root[0] - arms.all[pal].root[0];
}

pub fn catch_late(arms: *DeadArms, curl: f64) void {
    const arm = &arms.all[pal];
    arm.pull = 0.5;
    arm.grope = 0;
    arm.before = 3;
    arm.wants = .{ .x = arms.between(), .y = -17, .angle = -70, .curl = curl, .elbow = -1 };
}

pub fn pull_down(arms: *DeadArms, share: f64) void {
    const arm = &arms.all[late];
    arm.pull = 0.5;
    arm.wants = .{
        .x = -8 * share,
        .y = -20 + 6 * share,
        .angle = -100 - 50 * share,
        .curl = 0.2,
        .elbow = -1,
    };
    arms.all[pal].wants = .{
        .x = arms.between() - 7 * share,
        .y = -17 + 6 * share,
        .angle = -70,
        .curl = 1,
        .elbow = -1,
    };
}

test "the arms bar the way from both sides, part to both sides, and all get up again" {
    const t = std.testing;
    var arms: DeadArms = .{};
    for (0..4 * HedgeArm.round) |_| arms.step();
    for (arms.all, resting) |now, then| try t.expectEqual(then.at, now.at);
    for (0..goes) |go| arms.part(go);
    for (arms.all) |arm| try t.expect(arm.wants.x * arm.root[0] > 0);
    for (0..goes) |go| arms.close(go);
    arms.bar();
    for (0..200) |_| arms.step();
    for (arms.all, resting) |now, then| {
        try t.expectApproxEqAbs(then.at.x, now.at.x, 0.01);
        try t.expectEqual(then.wants, now.wants);
    }
}
