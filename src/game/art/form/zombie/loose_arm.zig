//! the zombie's own arm once it is off him: where its joints are, held, falling, on its fingers

// the rule is agent/workfiles/art/zombie/game/limb.py; its cases: test_loose_arm.txt. a frame
// is two ticks
const std = @import("std");
const trig = @import("engine:trig.zig");
const number = @import("../../base/number.zig");
const zombie_pack = @import("pack.zig");

const levels = zombie_pack.levels;
const deg = std.math.pi / 180.0;

const most_bones = 4;
const lengths = [levels][]const f64{ &.{ 7.5, 7 }, &.{ 8.5, 8, 7.5 }, &.{ 10, 9.5, 9, 8 } };
/// px from the wrist to the longest finger's tip
pub const hand_long = [levels]f64{ 8, 11, 15.5 };
/// degrees each joint is off the last, to and fro: an elbow too many, it never lies in one bow
const kinks = [levels]f64{ 17, 13, 9 };
/// what goes toward us is that long on the screen
const slant = 0.6;

/// its joints, the torn shoulder end first, the wrist last: px of the screen on the ground, y
/// toward us, and px over it
pub const Joints = struct {
    room: [most_bones + 1][3]f64,
    bones: u3,

    pub fn all(joints: *const Joints) []const [3]f64 {
        return joints.room[0 .. @as(usize, joints.bones) + 1];
    }

    pub fn root(joints: *const Joints) [3]f64 {
        return joints.room[0];
    }

    pub fn wrist(joints: *const Joints) [3]f64 {
        return joints.room[joints.bones];
    }

    /// 0 to 1 of the way from `old`, as it comes into his hand or leaves it
    pub fn blend(old: *const Joints, new: *const Joints, share: f64) Joints {
        const capped = @min(1, share);
        const eased = capped * capped * (3 - 2 * capped);
        var out = new.*;
        for (&out.room, &old.room, &new.room) |*own, from, to| {
            for (own, from, to) |*axis, a, b| axis.* = number.mix(a, b, eased);
        }
        return out;
    }

    pub fn moved(joints: *const Joints, by: [2]f64) Joints {
        var out = joints.*;
        for (&out.room) |*own| {
            own[0] += by[0];
            own[1] += by[1];
        }
        return out;
    }
};

fn count_of(level: u2) u3 {
    return @intCast(lengths[level - 1].len);
}

/// px from its shoulder end to the wrist, drawn out
pub fn long(level: u2) f64 {
    var out: f64 = 0;
    for (lengths[level - 1]) |own| out += own;
    return out;
}

/// an angle for the shoulder end, the middle and the wrist: the one `share` along it
fn along(angles: [3]f64, share: f64) f64 {
    return if (share < 0.5)
        number.mix(angles[0], angles[1], share * 2)
    else
        number.mix(angles[1], angles[2], share * 2 - 1);
}

fn share_of(nth: usize, bones: usize) f64 {
    return @as(f64, @floatFromInt(nth)) / @as(f64, @floatFromInt(bones - 1));
}

fn kinked(level: u2, nth: usize) f64 {
    return if (nth % 2 == 0) kinks[level - 1] else -kinks[level - 1];
}

/// held at its root; `way` on the ground, 0 to the right, 90 toward us; angles over the ground,
/// 90 up
pub fn lay(level: u2, root: [3]f64, way: f64, angles: [3]f64) Joints {
    const across = trig.cos(way * deg);
    const near = trig.sin(way * deg) * slant;
    var out: Joints = .{ .room = @splat(@splat(0)), .bones = count_of(level) };
    out.room[0] = root;
    for (lengths[level - 1], 0..) |own, nth| {
        const angle = (along(angles, share_of(nth, out.bones)) + kinked(level, nth)) * deg;
        const flat = trig.cos(angle) * own;
        const from = out.room[nth];
        out.room[nth + 1] = .{
            from[0] + flat * across,
            from[1] + flat * near,
            @max(1, from[2] + trig.sin(angle) * own),
        };
    }
    return out;
}

/// low on its fingers, or up on them
pub const Stance = enum { crouched, tall };

/// on its fingers in the grass, the rest behind it; `way` is from the shoulder to the hand
pub fn stand(
    level: u2,
    wrist: [2]f64,
    way: f64,
    frame: f64,
    step: f64,
    stance: Stance,
) Joints {
    const angles: [3]f64, const up: f64 = switch (stance) {
        .crouched => .{ .{ 38, 0, -44 }, 0 },
        .tall => .{ .{ 62, 0, -72 }, ([levels]f64{ 0.5, 0.8, 1.1 })[level - 1] },
    };
    const across = trig.cos(way * deg);
    const near = trig.sin(way * deg) * slant;
    const bones = count_of(level);
    var out: Joints = .{ .room = @splat(@splat(0)), .bones = bones };
    const bobs = trig.sin(frame * 0.5) * 0.6 * step;
    const back_up = ([levels]f64{ 3.4, 4.6, 6.6 })[level - 1] + up;
    out.room[bones] = .{ wrist[0], wrist[1], back_up + bobs };
    var nth: usize = bones;
    while (nth > 0) {
        nth -= 1;
        const own = lengths[level - 1][nth];
        const angle = (along(angles, share_of(nth, bones)) + kinked(level, nth) * 0.7) * deg;
        const flat = trig.cos(angle) * own;
        const from = out.room[nth + 1];
        out.room[nth] = .{
            from[0] - flat * across,
            from[1] - flat * near,
            @max(1, from[2] - trig.sin(angle) * own),
        };
    }
    return out;
}

/// no hand holds all of it: each joint by its own weight, a step a tick
pub const Fall = struct {
    now: Joints,
    was: Joints,

    /// what holds an end of it
    pub const Pins = struct {
        root: ?[3]f64 = null,
        hand: ?[3]f64 = null,
        /// he has the other end; else his own arm keeps its elbow up
        his: bool = true,
        /// px a tick it is pushed to the right, so that it does not hide him it trails after
        aside: f64 = 0,
    };

    const falls = 0.36;
    const keeps_in_air = 0.955;
    const keeps_on_grass = 0.611;
    /// on the ground: px over it and less
    const lies_at = 1.2;
    const rounds = 12;
    /// no bone folds shorter than that share of it
    const shortest = 0.7;

    pub fn from(joints: Joints) Fall {
        return .{ .now = joints, .was = joints };
    }

    pub fn tick(fall: *Fall, level: u2, pins: Pins) void {
        const bones: usize = fall.now.bones;
        var next = fall.now;
        for (next.room[0 .. bones + 1], fall.was.room[0 .. bones + 1]) |*own, was| {
            const drags: f64 = if (own[2] <= lies_at) keeps_on_grass else 1;
            own.* = .{
                own[0] + (own[0] - was[0]) * keeps_in_air * drags + pins.aside,
                own[1] + (own[1] - was[1]) * keeps_in_air * drags,
                @max(1, own[2] + (own[2] - was[2]) * keeps_in_air - falls),
            };
        }
        for (0..rounds) |_| {
            if (pins.root) |at| next.room[0] = at;
            if (pins.hand) |at| next.room[bones] = at;
            for (lengths[level - 1], 0..) |own, nth| {
                const a_free = nth > 0 or pins.root == null;
                const b_free = nth + 1 < bones or pins.hand == null;
                keep_long(&next.room[nth], &next.room[nth + 1], own, a_free, b_free);
            }
            if (level == 1 and pins.hand != null and !pins.his) {
                next.room[1][2] = @max(next.room[1][2], next.room[bones][2] + 6);
            }
            const last = if (pins.hand != null) bones else bones + 1;
            for (next.room[1..last]) |*own| own[2] = @max(1, own[2]);
        }
        fall.was = fall.now;
        fall.now = next;
    }

    // both ends give by halves, one that is held not
    fn keep_long(a: *[3]f64, b: *[3]f64, own: f64, a_free: bool, b_free: bool) void {
        const free = @as(f64, @floatFromInt(@intFromBool(a_free))) +
            @as(f64, @floatFromInt(@intFromBool(b_free)));
        if (free == 0) return;
        const off = [3]f64{ b[0] - a[0], (b[1] - a[1]) / slant, b[2] - a[2] };
        const gap = @sqrt(off[0] * off[0] + off[1] * off[1] + off[2] * off[2]);
        const is = if (gap == 0) 0.01 else gap;
        const share = (is - @min(own, @max(own * shortest, is))) / is / free;
        if (share == 0) return;
        const step = [3]f64{ off[0] * share, off[1] * slant * share, off[2] * share };
        for (a, b, step) |*start, *end, by| {
            if (a_free) start.* += by;
            if (b_free) end.* -= by;
        }
    }
};

/// where its hand points on the screen: degrees, y down; and which side its thumb is on
pub const Pointing = struct {
    degrees: f64,
    side: Side,

    pub const Side = enum(i2) {
        left = -1,
        right = 1,

        fn of(degrees: f64) Side {
            return if (trig.cos(degrees * deg) >= -0.05) .right else .left;
        }
    };

    /// `bend` degrees its wrist is bent, `way` it is held in
    pub fn of(joints: *const Joints, bend: f64, way: f64) Pointing {
        const a = joints.room[joints.bones - 1];
        const b = joints.wrist();
        const straight = trig.atan2(b[1] - b[2] - a[1] + a[2], b[0] - a[0]) / deg;
        const bent: f64 = if (trig.cos(way * deg) >= 0) bend else -bend;
        return .at(straight - bent);
    }

    pub fn at(degrees: f64) Pointing {
        return .{ .degrees = degrees, .side = .of(degrees) };
    }

    /// a tick nearer to where it wants to point
    pub fn eased(own: Pointing, to: f64) Pointing {
        const off = number.past(to - own.degrees + 180, 360) - 180;
        return .at(own.degrees + std.math.clamp(off * 0.535, -21, 21));
    }
};

/// where on a foe the hand shuts: foot, belt, throat
const Hold = struct { out: f64, up: f64, degrees: f64 };
const on_small = [3]Hold{
    .{ .out = 12, .up = 4, .degrees = -4 },
    .{ .out = 11, .up = 11, .degrees = 8 },
    .{ .out = 5, .up = 23, .degrees = 62 },
};
const on_big = [3]Hold{
    .{ .out = 11, .up = 4, .degrees = -4 },
    .{ .out = 11, .up = 14, .degrees = 4 },
    .{ .out = 10, .up = 27, .degrees = 28 },
};

pub const Grip = struct { at: [3]f64, hand: Pointing };

/// from the foe's feet; `climbed` 0 foot, 1 belt, 2 throat; `way` from the foe to him on the
/// screen's ground. he above or below it: from the belt on it hangs at the foe's side, else it
/// hides his face
pub fn on_foe(level: u2, big: bool, climbed: f64, way: [2]f64) Grip {
    const holds = if (big) &on_big else &on_small;
    const first: usize = @min(1, @as(usize, @intFromFloat(climbed)));
    const share = climbed - @as(f64, @floatFromInt(first));
    const a = holds[first];
    const b = holds[first + 1];
    const deeper: f64 = if (climbed < 1.6) 0.45 else 0.7;
    const longer = (hand_long[level - 1] - hand_long[0]) * deeper;
    const hops = trig.sin(number.past(climbed, 1) * std.math.pi) * 1.5;
    const far = number.mix(a.out, b.out, share) + longer + hops;
    const up = number.mix(a.up, b.up, share) + @as(f64, if (climbed > 1.3) longer * 0.6 else 0);

    var to = unit(.{ way[0], way[1] / slant });
    const turns = @min(1, climbed) * @abs(to[1]);
    const beside: f64 = if (to[1] < 0) -0.95 else 0.95;
    to = unit(.{ number.mix(to[0], beside, turns), number.mix(to[1], to[1] * 0.3, turns) });

    const angle = number.mix(a.degrees, b.degrees, share) * deg;
    const across = trig.cos(angle);
    const degrees = trig.atan2(-to[1] * slant * across + trig.sin(angle), -to[0] * across) / deg;
    return .{
        .at = .{ to[0] * far, to[1] * slant * far + 1, @max(2, up) },
        .hand = .{ .degrees = degrees, .side = if (to[0] <= 0) .right else .left },
    };
}

fn unit(way: [2]f64) [2]f64 {
    const gap = trig.hypot(way[0], way[1]);
    const is = if (gap == 0) 1 else gap;
    return .{ way[0] / is, way[1] / is };
}

test {
    _ = @import("test_loose_arm.zig");
}
