//! the tuning fork itself, he with it in his arm, the trail of its two prongs

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const ease = @import("engine:ease.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const drawn_fork = @import("cyborg_drawn").fork_brass;
const overtone = @import("cyborg_drawn").overtone;

const float = form_fx.float;
const ground = form_fx.ground;
const since = cyborg_ideas.since;
const Cast = cyborg_ideas.Cast;
const Color = palette.Color;
const pi = std.math.pi;

const long = drawn_fork.long;

/// the frame the nth key of that pose starts on
pub fn beat(
    comptime keys: []const cyborg_ideas.Key,
    move: []const u8,
    frame: u8,
    nth: usize,
) usize {
    var t: usize = 0;
    var left = nth;
    for (keys) |key| {
        if (cyborg_ideas.is(key.move, move) and key.frame == frame) {
            if (left == 0) return t;
            left -= 1;
        }
        t += key.hold;
    }
    unreachable;
}

pub const Hero = struct {
    level: usize,
    // the blows that make his fork ring
    rung: []const usize = &.{},
    grown: f64 = 1,
    lift: f64 = 0,
    floor: f64 = ground + 1,
    // the prong ends pulled apart by the string
    bent: f64 = 0,
    pitch: overtone.Pitch,
    // the string runs to a foe, or the tone is in the earth: none is seen on the fork
    given: bool = false,
    // driven into the ground its waves run off the prong ends into the grass
    sinks: ?drawn_fork.Sink = null,
};

pub fn held(cast: Cast, pose: cyborg_ideas.Pose, how: Hero) drawn_fork.Held {
    const m = cast.rig(pose.move).mark("fist", pose.frame, pose.x, ground - how.lift);
    const hand = [2]f64{ @round(m.x), @round(m.y) };
    return .{ .hand = hand, .degrees = m.angle, .tip = drawn_fork.tip(hand, m.angle) };
}

const calm = [_][]const u8{ "fk_press", "fk_hold", "fk_listen", "fk_carry", "fk_plow", "fk_reach" };

fn strikes(poses: []const cyborg_ideas.Pose, t: usize) bool {
    const pose = poses[t];
    for (calm) |move| if (cyborg_ideas.is(pose.move, move)) return false;
    const before = poses[t -| (pose.age + 1)];
    return pose.frame == 1 and pose.key > 0 and before.frame == 0 and
        cyborg_ideas.is(before.move, pose.move);
}

/// where hand and fork are at `t`: between two poses the fork turns on its collar, never jumps
pub fn carried(cast: Cast, poses: []const cyborg_ideas.Pose, t: usize, how: Hero) drawn_fork.Held {
    const pose = poses[t];
    var now = held(cast, pose, how);
    const first = t - @min(t, pose.age);
    if (first == 0 or strikes(poses, t)) return now;
    const before = poses[first - 1];
    if (cyborg_ideas.is(before.move, "idle")) return now;
    const off = @mod(now.degrees - held(cast, before, how).degrees + 180, 360) - 180;
    const steps = @min(6, @ceil(@abs(off) / 24));
    const left = @max(0, 1 - float(pose.age + 1) / @max(1, steps));
    now.degrees -= off * left;
    now.tip = drawn_fork.tip(now.hand, now.degrees);
    return now;
}

/// he and his fork, and the double smear of its two prongs in the frames after a swing
pub fn hero(
    c: Canvas,
    cast: Cast,
    poses: []const cyborg_ideas.Pose,
    t: usize,
    how: Hero,
) drawn_fork.Held {
    const pose = poses[t];
    const now = carried(cast, poses, t, how);
    const swung = strikes(poses, t) and pose.age < 5 and how.grown == 1;
    const before = poses[t -| (pose.age + 1)];
    if (swung) {
        const from = held(cast, .{
            .move = pose.move,
            .frame = 0,
            .x = before.x,
            .key = 0,
            .age = 0,
        }, how);
        drawn_fork.smear(c, from, now, pose.age, .{ .level = how.level });
    }
    kit.figure(c, cast, pose, .{ .lift = how.lift });
    if (!cyborg_ideas.is(pose.move, "idle")) drawn_fork.fork(c, now.hand, now.degrees, .{
        .swing = drawn_fork.rung(t, how.rung) + how.bent,
        .grown = how.grown,
        .hot = swung and pose.age < 2,
        .floor = how.floor,
        .level = how.level,
    });
    // what falls off the fork falls from where the fork was then
    const then = carried(cast, poses, t - @min(t, how.pitch.age), how);
    overtone.fallen(c, then.hand, then.degrees, how.level, how.pitch, ground);
    if (how.grown < 0.6) return now;
    const lands = swung and pose.age < 3;
    if (how.sinks) |sink| if (t + 1 >= sink.at and t < sink.done()) {
        // the string stands behind the prongs as it was swung, and is drawn in after them
        const sways = 9 * @cos(float(t) * 1.25);
        overtone.waves(c, .{
            .at = .{ now.tip[0] + 1, @min(now.tip[1], ground) },
            .degrees = -100 + sways + 16 * overtone.part(t, sink.at - 1, sink.at + 5),
            .out = 1,
        }, .{ .level = how.level, .n = sink.waves, .eaten = sink.taken(t) * overtone.eyed });
    };
    if (!how.given and !lands) overtone.hum(c, .{
        .at = now.hand,
        .degrees = now.degrees,
    }, t, how.level, how.pitch);
    overtone.rise(c, now.tip, now.degrees, how.pitch, how.level);
    return now;
}
