//! the tuning fork itself, the trail of its two prongs

const std = @import("std");
const palette = @import("palette");
const ease = @import("engine:ease.zig");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const overtone = @import("overtone.zig");

const float = cyborg_ink.float;
const since = cyborg_ink.since;
const Color = palette.Color;
const pi = std.math.pi;

pub const long = 17;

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
        out = if (age > 18) 0 else trig.cos(float(age) * pi / 2.5) * 1.25 * dies[age];
    };
    return out;
}

const dies: [19]f64 = blk: {
    @setEvalBranchQuota(20_000);
    var left: [19]f64 = undefined;
    for (&left, 0..) |*share, age| share.* = @exp(-@as(f64, @floatFromInt(age)) / 7);
    break :blk left;
};

pub const Fork = struct {
    swing: f64 = 0,
    grown: f64 = 1,
    floor: f64 = overtone.strip_ground + 1,
    hot: bool = false,
    level: usize = 1,
};

/// collar, stem, bow and two prongs, cut from one shape turned to any angle, `at` the stem's foot
pub fn fork(on: anytype, at: [2]f64, degrees: f64, how: Fork) void {
    const pen = cyborg_ink.in_light(on, if (how.hot) &.{.snow} else &.{});
    if (how.grown <= 0.1) return;
    const a = std.math.degreesToRadians(degrees);
    const cos = trig.cos(a);
    const sin = trig.sin(a);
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
                    if (near != null) pen.put(x, y, .ink);
                } else if (brass_at(.{ x, y }, at, cos, sin, swing, how.grown, lit)) |tone| {
                    pen.put(x, y, tuned(tone, .{ x, y }, at, cos, sin, how));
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
    return cyborg_ink.polar(at, degrees, long);
}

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

/// `step`: how fine the ribbons are walked, 0.003 a strip's; nothing under `ground`
pub const Trail = struct { level: usize, step: f64 = 0.003, ground: f64 = overtone.strip_ground };

// two ribbons side by side, thin at the start of the swing, the start eaten first. the outer one
// runs smooth, then in ripples with a blue one between, then as a saw with crystals for teeth
pub fn smear(pen: anytype, from: Held, to: Held, age: usize, how: Trail) void {
    const level = how.level;
    var a0 = from.degrees;
    const a1 = to.degrees;
    const down = to.hand[1] > from.hand[1] + 1 or a1 > -10;
    while (a0 > a1 and down) a0 -= 360;
    while (a0 < a1 and !down) a0 += 360;
    if (@abs(a1 - a0) < 40 or @abs(a1 - a0) > 300) return thrust(pen, to, age, level);
    const eaten = ([5]f64{ 0, 0.1, 0.38, 0.62, 0.84 })[age];
    const voice = overtone.voices[level - 1];
    for ([_]f64{ long - 3, long - 7, long + 1 }, 0..) |r, lane| {
        if (lane == 0 and level < 2) continue;
        var u: f64 = eaten;
        while (u <= 1) : (u += how.step) {
            const a = a0 + (a1 - a0) * u;
            const full = (u - eaten) / (1 - eaten);
            const swell = 0.6 + 2.8 * full;
            const tooth = cyborg_ink.wrap(u * @abs(a1 - a0) / 17, 1);
            const off = switch (level) {
                1 => 0,
                2 => trig.sin(u * @abs(a1 - a0) * 0.3 + float(lane) * 2) * 1.6 * full,
                else => if (lane == 2) (1 - tooth) * 5 * full else 0,
            };
            const wide = if (lane == 0) 1.2 else swell + (if (level == 3 and lane == 2) off else 0);
            var w: f64 = -0.8;
            while (w <= wide) : (w += 0.6) {
                const ripples = if (level == 2) off else 0;
                const hand = cyborg_ink.mix(from.hand, to.hand, u);
                const p = cyborg_ink.polar(hand, a, r - w + ripples +
                    (if (level == 3) off else 0));
                const rim = w < 0 or w + 0.6 > wide;
                const cool = if (age < 2) voice.rim else voice.low;
                const warm: Color = if (age < 2) .orange else .rust;
                const brass_rim = if (level == 1) warm else voice.low;
                const inner: Color = if (lane == 2 and age < 2) .snow else .sand;
                const mid: Color = if (lane == 0) voice.rim else inner;
                const outer_rim = if (lane == 2) cool else brass_rim;
                const own_rim = if (lane == 0) voice.low else outer_rim;
                pen.put(p[0], @min(how.ground + 2, p[1]), if (rim) own_rim else mid);
            }
        }
    }
}

fn thrust(pen: anytype, to: Held, age: usize, level: usize) void {
    if (age > 3) return;
    const a = to.degrees;
    const voice = overtone.voices[level - 1];
    for ([_]f64{ -5, -2, 3, 6 }, 0..) |off, k| {
        const far = float(age) * 5;
        const p = cyborg_ink.polar(
            cyborg_ink.polar(to.tip, a + 90, off),
            a,
            -far - float(k % 2) * 4,
        );
        const lines = 18 - float(age) * 4 - float(k) * 2;
        const light: Color = if (age < 2) .snow else .sand;
        var d: f64 = 0;
        while (d < lines) : (d += 0.5) {
            const bent = switch (level) {
                1 => 0,
                2 => trig.sin(d * 0.7 + float(k)) * 1.2,
                else => @abs(cyborg_ink.wrap(d, 6) - 3) - 1.5,
            };
            const q = cyborg_ink.polar(cyborg_ink.polar(p, a, -d), a + 90, bent);
            pen.put(q[0], q[1] + 1, if (level == 1) .orange else voice.low);
            pen.put(q[0], q[1], if (level > 1 and k % 2 == 1) voice.rim else light);
        }
    }
}
