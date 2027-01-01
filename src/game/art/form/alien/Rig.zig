//! his limbs from tick to tick: a strip's own ways, eased from how they were, led to his foe

const Rig = @This();

/// the strip shown and the frame of it, to see where one begins
strip: u32 = none,
at: u8 = 0,
level: u2 = 1,
flip: bool = false,
arms: [most]Arm = @splat(.{}),
legs: [most]Leg = @splat(.{}),
legs_shown: u8 = 0,
fire: Fire = .{},

const std = @import("std");
const trig = @import("engine:trig.zig");
const number = @import("../../base/number.zig");
const limb = @import("limb.zig");
const alien_limbs = @import("limbs.zig");

const mix = number.mix;

pub const most = 6;
const none = std.math.maxInt(u32);
/// a strip's frame in ticks
const frame_ticks = 2;

/// of what was left between how he hung and how the strip has him, each tick
const arm_eases = 0.82;
const foot_eases = 0.8;
const fire_eases = 0.62;

pub const Arm = struct {
    now: limb.Arm.Way = @splat(.{ 0, 0 }),
    /// px still to go to the strip's own way
    off: limb.Arm.Way = @splat(.{ 0, 0 }),
    /// its last frames, the newest last
    seen: [limb.seen_frames]limb.Seen = @splat(.{ .way = @splat(.{ 0, 0 }), .flies = false }),
    front: bool = false,

    fn keep(arm: *Arm, smears: bool, fresh: bool, frame_new: bool) void {
        const last = limb.seen_frames - 1;
        if (fresh) arm.seen = @splat(.{ .way = arm.now, .flies = false });
        if (frame_new) std.mem.copyForwards(limb.Seen, arm.seen[0..last], arm.seen[1..]);
        arm.seen[last] = .{ .way = arm.now, .flies = smears and !fresh };
    }
};

pub const Leg = struct {
    now: limb.Leg = .{ .hip = .{ 0, 0 }, .foot = .{ 0, 0 }, .up = 0, .led = false, .near = false },
    over: bool = false,
    /// it stands where it was put down, whatever he does over it
    planted: bool = false,
    off: [2]f64 = .{ 0, 0 },
    lift: f64 = 0,
    /// ticks its step still has, and what it had to go
    step: u8 = 0,
    from: [2]f64 = .{ 0, 0 },
    /// where its end was the last frames, the newest last, while it lashes
    past: [lash_frames][2]f64 = @splat(.{ 0, 0 }),
    /// frames since it lashed out
    since: u8 = std.math.maxInt(u8),

    pub fn end(leg: *const Leg) [2]f64 {
        return .{ leg.now.foot[0], leg.now.foot[1] - leg.now.up };
    }

    pub fn streaks(leg: *const Leg) bool {
        return leg.since < streak_frames;
    }
};
const lash_frames = 4;
const streak_frames = 3;

/// the fire at an arm's end, px from his feet, y down
pub const Fire = struct {
    lit: bool = false,
    holder: u8 = 0,
    at: [2]f64 = .{ 0, 0 },
    off: [2]f64 = .{ 0, 0 },
    was: [2]f64 = .{ 0, 0 },
    /// px it went in the last frame
    goes: [2]f64 = .{ 0, 0 },

    const flies_from = 4;

    /// so fast that it is a comet
    pub fn flies(fire: *const Fire) bool {
        return trig.hypot(fire.goes[0], fire.goes[1]) > flies_from;
    }
};

/// a post's blow: where he stands whom it strikes and how high it meets him, px from his feet
pub const Lash = struct {
    on: [2]f64,
    up: f64,
    ticks: u8,

    const back_ticks = 4;
    pub const hits_at = back_ticks;
    const beyond_until = 10;
    pub const ticks_long = 18;
};

pub const Given = struct {
    now: alien_limbs.Frame,
    strip: u32,
    at: u8,
    level: u2,
    /// he faces left: all of it drawn mirrored
    flip: bool,
    /// px he went this tick
    moved: [2]f64,
    /// his feet stay where they are put down
    stands: bool,
    /// the middle of the foes he strikes, before and behind him: px from his feet, heights up
    foes: [2]?[2]f64 = @splat(null),
    /// the arm that has the fire, null: none
    holder: ?u8,
    lashes: [most]?Lash = @splat(null),
};

/// it has been stepped: there is something to draw
pub fn known(rig: *const Rig) bool {
    return rig.strip != none;
}

/// he is gone: the next step starts anew, `step` itself sets all else
pub fn forget(rig: *Rig) void {
    rig.strip = none;
    rig.flip = false;
    rig.legs_shown = 0;
    rig.fire = .{};
    for (&rig.legs) |*leg| {
        leg.lift = 0;
        leg.step = 0;
        leg.since = std.math.maxInt(u8);
    }
}

/// a tick; `given` is turned over where he faces left
pub fn step(rig: *Rig, given: *Given) void {
    if (given.flip) turn_given(given);
    const fresh = rig.strip == none or rig.level != given.level;
    const turns = rig.flip != given.flip;
    if (!fresh and turns) rig.turn();
    const goes_on = !fresh and !turns and rig.strip == given.strip and
        (given.at == rig.at or given.at == rig.at + 1);
    const frame_new = fresh or rig.strip != given.strip or rig.at != given.at;
    rig.strip = given.strip;
    rig.at = given.at;
    rig.level = given.level;
    rig.flip = given.flip;
    rig.legs_shown = @intCast(given.now.legs());

    for (rig.arms[0..given.now.arms()], 0..) |*arm, j| {
        const wanted = aimed(given.now.arm(j), &given.foes, given.level);
        const way = wanted.way();
        arm.front = wanted.front;
        for (&arm.now, &arm.off, way) |*now, *off, to| for (now, off, to) |*n, *o, w| {
            const left = if (goes_on) o.* * arm_eases else n.* - w;
            o.* = if (fresh) 0 else left;
            n.* = w + o.*;
        };
        arm.keep(wanted.smears, fresh, frame_new);
    }
    for (rig.legs[0..given.now.legs()], 0..) |*leg, j| {
        const own = given.now.leg(j);
        leg.over = own.over;
        if (fresh) leg.off = .{ 0, 0 } else if (!goes_on) {
            for (&leg.off, leg.now.foot, own.leg.foot) |*off, now, to| off.* = now - to;
            leg.lift = leg.now.up - own.leg.up;
        }
        rig.go(j, own.leg, given);
        leg.now = own.leg;
        for (&leg.now.foot, leg.off) |*px, off| px.* += off;
        leg.now.up = @max(0, leg.now.up + leg.lift);
        leg.now.led = leg.now.led or given.lashes[j] != null;
        if (frame_new or fresh) {
            std.mem.copyForwards([2]f64, leg.past[0 .. lash_frames - 1], leg.past[1..]);
            leg.since +|= 1;
        }
        leg.past[lash_frames - 1] = leg.end();
    }
    rig.carry(given.holder, frame_new);
}

fn turn_given(given: *Given) void {
    given.moved[0] = -given.moved[0];
    for (&given.foes) |*slot| if (slot.*) |*foe| {
        foe[0] = -foe[0];
    };
    for (&given.lashes) |*slot| if (slot.*) |*lash| {
        lash.on[0] = -lash.on[0];
    };
}

// he faces the other way: what is drawn stays where it is in the world
fn turn(rig: *Rig) void {
    for (&rig.arms) |*arm| {
        for (&arm.now, &arm.off) |*now, *off| {
            now[0] = -now[0];
            off[0] = -off[0];
        }
        for (&arm.seen) |*seen| for (&seen.way) |*point| {
            point[0] = -point[0];
        };
    }
    for (&rig.legs) |*leg| {
        for ([_]*[2]f64{ &leg.now.foot, &leg.off, &leg.from }) |point| point[0] = -point[0];
        for (&leg.past) |*point| point[0] = -point[0];
    }
    const fire = &rig.fire;
    for ([_]*[2]f64{ &fire.at, &fire.off, &fire.was, &fire.goes }) |point| point[0] = -point[0];
}

// a blow drawn for a foe at the full reach, led to where one is on its side
fn aimed(own: limb.Arm, foes: *const [2]?[2]f64, level: u2) limb.Arm {
    if (own.aimed == 0) return own;
    const drawn = [2]f64{ own.aim[0] - own.root[0], own.aim[1] - own.root[1] };
    const over = for (foes) |slot| {
        const foe = slot orelse continue;
        const way = [2]f64{ foe[0] - own.root[0], foe[1] - own.root[1] };
        if (drawn[0] * way[0] + drawn[1] * way[1] > 0) break way;
    } else return own;
    const far = @max(1, trig.hypot(over[0], over[1]));
    const share = @min(1, reaches[level - 1] / far);
    const slack = @max(0, square(own.length * bent) - square(far * share));
    const own_bow = own.bow / @max(1, trig.hypot(drawn[0], drawn[1]));
    const bow = far * share * std.math.clamp(own_bow, least_bow, most_bow);
    var out = own;
    out.aim = .{ own.root[0] + over[0] * share, own.root[1] + over[1] * share };
    // nearer than it is long: what is left of it goes up in a bow
    out.bow = if (own.bow < 0) bow else @max(bow, bowed * @sqrt(slack));
    return out;
}
/// px an arm gets to from its root
const reaches = [3]f64{ 34.5, 44.9, 57.5 };
const bent = 0.8;
/// shares of its way an arm bends off it, down or up
const least_bow = -0.3;
const most_bow = 0.7;
const bowed = 0.55;

const step_ticks = 12;
const hurried_ticks = 8;
/// ticks before its end a step lets the feet beside it go
const lets_go = 4;
const step_high = 6;
/// px from where it belongs it is not worth a step, and too far for one
const near_enough = 3;
const lost = 44;
/// up and down the picture a way looks shorter
const deep = 1.6;

fn go(rig: *Rig, j: usize, own: limb.Leg, given: *const Given) void {
    const leg = &rig.legs[j];
    leg.planted = false;
    if (given.lashes[j]) |*lash| return leg_lashes(leg, own, lash);
    if (!given.stands) {
        for (&leg.off) |*off| off.* *= foot_eases;
        leg.lift *= foot_eases;
        leg.step = 0;
        return;
    }
    const speed = trig.hypot(given.moved[0], given.moved[1]);
    if (leg.step > 0) return leg_steps(leg, given.moved, speed);
    leg.planted = true;
    for (&leg.off, given.moved) |*off, moved| off.* -= moved;
    leg.lift *= foot_eases;
    const far = trig.hypot(leg.off[0], leg.off[1] * deep);
    if (far > lost) {
        leg.off = .{ 0, 0 };
        return;
    }
    const least: f64 = if (speed > 0) 2 * near_enough else near_enough;
    if (far <= least or !rig.may_step(j, given.now.legs())) return;
    leg.step = if (speed > 1) hurried_ticks else step_ticks;
    leg.from = leg.off;
}

fn may_step(rig: *const Rig, j: usize, count: usize) bool {
    const before = &rig.legs[(if (j == 0) count else j) - 1];
    const after = &rig.legs[if (j + 1 == count) 0 else j + 1];
    return before.step <= lets_go and after.step <= lets_go;
}

// to where he will be, not where he is
fn leg_steps(leg: *Leg, moved: [2]f64, speed: f64) void {
    leg.step -= 1;
    const whole: f64 = if (speed > 1) hurried_ticks else step_ticks;
    const share = @max(0, 1 - @as(f64, @floatFromInt(leg.step)) / whole);
    const eased = share * share * (3 - 2 * share);
    const lead: f64 = if (speed > 0) @min(9, 11 * speed) / speed else 0;
    for (&leg.off, leg.from, moved, [_]f64{ 1, 0.6 }) |*off, from, way, seen| {
        off.* = mix(from, way * lead * seen, eased);
    }
    leg.lift = step_high * trig.sin(share * std.math.pi);
}

// back and up, onto him, past him, home
fn leg_lashes(leg: *Leg, own: limb.Leg, lash: *const Lash) void {
    const way: f64 = if (lash.on[0] < own.foot[0]) -1 else 1;
    const ticks = lash.ticks;
    var to = [2]f64{ own.foot[0] - 4 * way, own.foot[1] };
    var up: f64 = 8 + @as(f64, @floatFromInt(ticks)) * 2;
    var rate: f64 = 0.5;
    if (ticks == Lash.hits_at) {
        to = lash.on;
        up = lash.up;
        rate = 1;
    } else if (ticks > Lash.hits_at and ticks < Lash.beyond_until) {
        to = .{ lash.on[0] + 5 * way, lash.on[1] };
        up = 7;
        rate = 0.3;
    } else if (ticks >= Lash.beyond_until) {
        to = own.foot;
        up = @floatFromInt(Lash.ticks_long -| ticks);
        rate = 0.45;
    }
    for (&leg.off, to, own.foot) |*off, goal, home| off.* = mix(off.*, goal - home, rate);
    leg.lift = mix(leg.lift, up - own.up, rate);
    leg.step = 0;
    if (ticks >= Lash.hits_at and ticks < Lash.hits_at + frame_ticks) leg.since = 0;
}

fn carry(rig: *Rig, holder: ?u8, frame_new: bool) void {
    const fire = &rig.fire;
    const j = holder orelse {
        fire.* = .{};
        return;
    };
    const end = rig.arms[j].now[limb.Arm.joints - 1];
    const to = [2]f64{ end[0], -end[1] };
    const handed = fire.lit and fire.holder != j;
    for (&fire.off, fire.at, to) |*off, at, goal| {
        const left = if (handed) at - goal else off.* * fire_eases;
        off.* = if (fire.lit) left else 0;
    }
    for (&fire.at, to, fire.off) |*at, goal, off| at.* = goal + off;
    if (!fire.lit) fire.was = fire.at;
    if (frame_new) {
        for (&fire.goes, fire.at, fire.was) |*goes, at, was| goes.* = at - was;
        fire.was = fire.at;
    }
    fire.lit = true;
    fire.holder = j;
}

fn square(value: f64) f64 {
    return value * value;
}
