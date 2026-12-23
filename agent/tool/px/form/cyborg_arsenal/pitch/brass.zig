//! the tuning fork itself, he with it in his arm, the trail of its two prongs

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const ease = @import("engine:ease.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const overtone = @import("overtone.zig");

const float = form_fx.float;
const ground = form_fx.ground;
const since = cyborg_ideas.since;
const Cast = cyborg_ideas.Cast;
const Color = palette.Color;
const pi = std.math.pi;

pub const long = 17;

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

/// the arm opens into the fork from `opens` on, closes once it is silent
pub fn opened(t: usize, opens: usize, closes: usize) f64 {
    const out = ease.out(.cubic, overtone.part(t, opens, opens + 5));
    return out * (1 - overtone.part(t, closes, closes + 6));
}

/// 0 on the ground, up and down over the frames between
pub fn hop(t: usize, from: usize, to: usize, up: f64) f64 {
    if (t < from or t >= to) return 0;
    const u = float(t - from) / float(to - from);
    return up * 4 * u * (1 - u);
}

/// how far the prong ends stand out: wide after a blow, slower and smaller, then still
pub fn rung(t: usize, blows: []const usize) f64 {
    var out: f64 = 0;
    for (blows) |at| if (since(t, at)) |age| {
        out = if (age > 18) 0 else @cos(float(age) * pi / 2.5) * 1.25 * @exp(-float(age) / 7);
    };
    return out;
}

pub const Fork = struct {
    swing: f64 = 0,
    grown: f64 = 1,
    floor: f64 = ground + 1,
    hot: bool = false,
    level: usize = 1,
};

/// collar, stem, bow and two prongs, cut from one shape turned to any angle, `at` the stem's foot
pub fn fork(c: Canvas, at: [2]f64, degrees: f64, how: Fork) void {
    if (how.grown <= 0.1) return;
    const a = std.math.degreesToRadians(degrees);
    const cos = @cos(a);
    const sin = @sin(a);
    const lit: f64 = if (cos - 0.35 * sin >= 0) -1 else 1;
    const swing = how.swing;
    for ([_]bool{ true, false }) |edge| {
        var y = @floor(at[1]) - long - 4;
        while (y <= @min(how.floor, at[1] + long + 4)) : (y += 1) {
            var x = @floor(at[0]) - long - 4;
            while (x <= at[0] + long + 4) : (x += 1) {
                if (edge) {
                    const near = brass_at(.{ x + 1, y }, at, cos, sin, swing, how.grown, lit) orelse
                        brass_at(.{ x - 1, y }, at, cos, sin, swing, how.grown, lit) orelse
                        brass_at(.{ x, y + 1 }, at, cos, sin, swing, how.grown, lit) orelse
                        brass_at(.{ x, y - 1 }, at, cos, sin, swing, how.grown, lit);
                    if (near != null) c.put(x, y, .ink);
                } else if (brass_at(.{ x, y }, at, cos, sin, swing, how.grown, lit)) |tone| {
                    c.put(x, y, tuned(tone, .{ x, y }, at, cos, sin, how));
                }
            }
        }
    }
}

fn brass_at(p: [2]f64, at: [2]f64, cos: f64, sin: f64, swing: f64, grown: f64, lit: f64) ?Color {
    const dx = p[0] - at[0];
    const dy = p[1] - at[1];
    const u = dx * cos + dy * sin + (1 - grown) * long;
    const v = (-dx * sin + dy * cos) * lit;
    if (u < (1 - grown) * long or u > long) return null;
    if (u < 3) return if (@abs(v) < 2) (if (v < 0) .orange else .rust) else null;
    if (u < 5) return if (@abs(v) < 1.1) (if (v < 0) .sand else .rust) else null;
    const open = @min(3.1, @sqrt(@max(0, u - 4.2)) * 2.3) +
        swing * @max(0, u - 8) * (u - 8) / 45;
    const in = open - @abs(v);
    if (u < 7) return if (in > -0.9) (if (v < 0) .sand else .orange) else null;
    if (@abs(in) > 0.95) return null;
    if (v < 0) return if (in < 0 or u > long - 1.5) .snow else .sand;
    return if (in > 0) .sand else .orange;
}

// the level's own ramp sits at the prong ends and round the collar
fn tuned(tone: Color, p: [2]f64, at: [2]f64, cos: f64, sin: f64, how: Fork) Color {
    if (how.hot and tone != .rust) return .snow;
    if (how.level == 1) return tone;
    const u = (p[0] - at[0]) * cos + (p[1] - at[1]) * sin + (1 - how.grown) * long;
    const voice = overtone.voices[how.level - 1];
    const capped = u > long - 4 - float(how.level) or u < 2.5;
    if (!capped) return tone;
    return if (tone == .snow or tone == .sand) voice.rim else voice.low;
}

pub fn tip(at: [2]f64, degrees: f64) [2]f64 {
    return kit.polar(at, degrees, long);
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
    sinks: ?Sink = null,
};

pub const Sink = struct {
    at: usize,
    waves: f64,
    // frames from one wave to the next
    each: usize = 5,

    /// how many waves the ground has taken
    pub fn taken(sink: Sink, t: usize) f64 {
        return @min(sink.waves, float(t -| (sink.at + 1)) / float(sink.each));
    }

    pub fn done(sink: Sink) usize {
        return sink.at + 1 + sink.each * @as(usize, @intFromFloat(sink.waves));
    }
};

pub const Held = struct { hand: [2]f64, degrees: f64, tip: [2]f64 };

pub fn held(cast: Cast, pose: cyborg_ideas.Pose, how: Hero) Held {
    const m = cast.rig(pose.move).mark("fist", pose.frame, pose.x, ground - how.lift);
    const hand = [2]f64{ @round(m.x), @round(m.y) };
    return .{ .hand = hand, .degrees = m.angle, .tip = tip(hand, m.angle) };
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
pub fn carried(cast: Cast, poses: []const cyborg_ideas.Pose, t: usize, how: Hero) Held {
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
    now.tip = tip(now.hand, now.degrees);
    return now;
}

/// he and his fork, and the double smear of its two prongs in the frames after a swing
pub fn hero(c: Canvas, cast: Cast, poses: []const cyborg_ideas.Pose, t: usize, how: Hero) Held {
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
        smear(c, from, now, pose.age, how.level);
    }
    kit.figure(c, cast, pose, .{ .lift = how.lift });
    if (!cyborg_ideas.is(pose.move, "idle")) fork(c, now.hand, now.degrees, .{
        .swing = rung(t, how.rung) + how.bent,
        .grown = how.grown,
        .hot = swung and pose.age < 2,
        .floor = how.floor,
        .level = how.level,
    });
    // what falls off the fork falls from where the fork was then
    const then = carried(cast, poses, t - @min(t, how.pitch.age), how);
    overtone.fallen(c, then.hand, then.degrees, how.level, how.pitch);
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

// two ribbons side by side, thin at the start of the swing, the start eaten first. the outer one
// runs smooth, then in ripples with a blue one between, then as a saw with crystals for teeth
fn smear(c: Canvas, from: Held, to: Held, age: usize, level: usize) void {
    var a0 = from.degrees;
    const a1 = to.degrees;
    const down = to.hand[1] > from.hand[1] + 1 or a1 > -10;
    while (a0 > a1 and down) a0 -= 360;
    while (a0 < a1 and !down) a0 += 360;
    if (@abs(a1 - a0) < 40 or @abs(a1 - a0) > 300) return thrust(c, to, age, level);
    const eaten = ([5]f64{ 0, 0.1, 0.38, 0.62, 0.84 })[age];
    const voice = overtone.voices[level - 1];
    for ([_]f64{ long - 3, long - 7, long + 1 }, 0..) |r, lane| {
        if (lane == 0 and level < 2) continue;
        var u: f64 = eaten;
        while (u <= 1) : (u += 0.003) {
            const a = a0 + (a1 - a0) * u;
            const full = (u - eaten) / (1 - eaten);
            const swell = 0.6 + 2.8 * full;
            const tooth = @mod(u * @abs(a1 - a0) / 17, 1);
            const off = switch (level) {
                1 => 0,
                2 => @sin(u * @abs(a1 - a0) * 0.3 + float(lane) * 2) * 1.6 * full,
                else => if (lane == 2) (1 - tooth) * 5 * full else 0,
            };
            const wide = if (lane == 0) 1.2 else swell + (if (level == 3 and lane == 2) off else 0);
            var w: f64 = -0.8;
            while (w <= wide) : (w += 0.6) {
                const ripples = if (level == 2) off else 0;
                const p = kit.polar(kit.mix(from.hand, to.hand, u), a, r - w + ripples +
                    (if (level == 3) off else 0));
                const rim = w < 0 or w + 0.6 > wide;
                const cool = if (age < 2) voice.rim else voice.low;
                const warm: Color = if (age < 2) .orange else .rust;
                const brass_rim = if (level == 1) warm else voice.low;
                const inner: Color = if (lane == 2 and age < 2) .snow else .sand;
                const mid: Color = if (lane == 0) voice.rim else inner;
                const outer_rim = if (lane == 2) cool else brass_rim;
                const own_rim = if (lane == 0) voice.low else outer_rim;
                c.put(p[0], @min(ground + 2, p[1]), if (rim) own_rim else mid);
            }
        }
    }
}

fn thrust(c: Canvas, to: Held, age: usize, level: usize) void {
    if (age > 3) return;
    const a = to.degrees;
    const voice = overtone.voices[level - 1];
    for ([_]f64{ -5, -2, 3, 6 }, 0..) |off, k| {
        const far = float(age) * 5;
        const p = kit.polar(kit.polar(to.tip, a + 90, off), a, -far - float(k % 2) * 4);
        const lines = 18 - float(age) * 4 - float(k) * 2;
        const light: Color = if (age < 2) .snow else .sand;
        var d: f64 = 0;
        while (d < lines) : (d += 0.5) {
            const bent = switch (level) {
                1 => 0,
                2 => @sin(d * 0.7 + float(k)) * 1.2,
                else => @abs(@mod(d, 6) - 3) - 1.5,
            };
            const q = kit.polar(kit.polar(p, a, -d), a + 90, bent);
            c.put(q[0], q[1] + 1, if (level == 1) .orange else voice.low);
            c.put(q[0], q[1], if (level > 1 and k % 2 == 1) voice.rim else light);
        }
    }
}
