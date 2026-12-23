//! the drill as an object: a long cone of dark metal and light

const std = @import("std");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const lance_skins = @import("lance_skins.zig");
const twist = @import("twist.zig");

const float = kit.float;
const Color = kit.Color;

pub const Drill = struct {
    skin: lance_skins.Skin = .thread,
    level: usize = 0,
    aim: f64 = 0,
    // radians it has turned
    turn: f64 = 0,
    // 0 inside the sleeve, 1 out
    out: f64 = 1,
    // 0 at rest, 1 it bores: the light runs over into the metal
    heat: f64 = 0,
    floor: f64 = 63,
};

pub const length = 25;

pub fn tip(at: [2]f64, bit: Drill) [2]f64 {
    return kit.polar(at, bit.aim, length * bit.out);
}

pub fn draw(c: Canvas, layer: Canvas, hand: [2]f64, bit: Drill) void {
    const at = [2]f64{ @round(hand[0]), @round(hand[1]) };
    const a = std.math.degreesToRadians(bit.aim);
    const along = [2]f64{ @cos(a), @sin(a) };
    const long = length * bit.out;
    const reach = @ceil(long) + 6;
    var dy: f64 = -reach;
    while (dy <= reach) : (dy += 1) {
        if (at[1] + dy > bit.floor) break;
        var dx: f64 = -reach;
        while (dx <= reach) : (dx += 1) {
            const u = dx * along[0] + dy * along[1];
            const v = dy * along[0] - dx * along[1];
            if (u < -4 or u > long) continue;
            // above or left of the axis lies in the light
            const lit = if (@abs(along[0]) > 0.35) v * along[0] < 0 else v * along[1] > 0;
            const tone = lance(bit, u, v, long, lit) orelse continue;
            layer.put(at[0] + dx, at[1] + dy, tone);
        }
    }
    kit.lay(c, layer, .ink, bit.floor);
}

/// the core at the collar: a lens of light in a brass ring, where the thread begins
fn core(bit: Drill, u: f64, v: f64) ?Color {
    const ramp = twist.threads[bit.level];
    if (u < -2) {
        if (@abs(v) > 3.4) return null;
        return ([_]Color{ .sand, .orange, .rust })[twist.tier(v, &.{ -1, 2 })];
    }
    const far = std.math.hypot(u - 1.2, v);
    if (far > 4.6) return null;
    if (far > 3.5) return .ink;
    return ramp[twist.tier(far, &.{ 1.5 + 0.6 * bit.heat, 2.7 })];
}

const shank = 4;

// dark metal under an edge of light: long at the collar, tight at the tip, a px proud of the cone;
// one thread at level 1, two from level 2
fn lance(bit: Drill, u: f64, v: f64, long: f64, lit: bool) ?Color {
    if (u < shank) return core(bit, u, v);
    const part = (u - shank) / (long - shank);
    const half = 5.2 * std.math.pow(f64, 1 - part, 0.72) + 0.4;
    const single = bit.level == 0;
    const turns = (if (single) @as(f64, 2.3) else 1.35) * std.math.pow(f64, part, 1.5);
    const gap: f64 = if (single) kit.tau else std.math.pi;
    const seen = std.math.asin(std.math.clamp(v / (half + 0.9), -1, 1));
    const phase = @mod(turns * kit.tau - bit.turn - seen * 1.25, gap);
    const wide = (if (single) @as(f64, 1.55) else 0.85) + 0.15 * bit.heat;
    const thread = phase < wide;
    if (@abs(v) > half + (if (thread) @as(f64, 0.9) else 0)) return null;
    if (u > long - 2.5) return .snow;
    if (bit.skin != .thread) return lance_skins.tone(bit.skin, bit.level, .{
        .part = part,
        .v = v,
        .half = half,
        .turn = bit.turn,
        .heat = bit.heat,
        .lit = lit,
    });
    if (phase > gap - 0.35) return .ink;
    if (!thread) return if (lit and @abs(v) > half - 1.6 and @abs(v) < half - 0.4) .blue else .navy;
    const ramp = twist.threads[bit.level];
    if (phase < wide * 0.35 and @abs(v) < half * 0.75) return .snow;
    return if (phase < wide * 0.8) ramp[1] else ramp[2];
}

/// it snaps into the sleeve while the elbow is back, and is out past its length a frame after `at`
pub fn shot(t: usize, at: usize) f64 {
    const outs = [_]f64{ 0.7, 0.4, 0.62, 1.16, 1.08, 1.03 };
    return if (t + 2 >= at and t + 2 - at < outs.len) outs[t + 2 - at] else 1;
}

/// screwed out of the sleeve: slow, then past its length, then home
pub fn grown(age: usize) f64 {
    const u = float(age + 1) / 7;
    if (u >= 1.4) return 1;
    return ease.out(.quart, @min(1, u)) + 0.12 * @sin(@min(1.4, u) / 1.4 * std.math.pi);
}
