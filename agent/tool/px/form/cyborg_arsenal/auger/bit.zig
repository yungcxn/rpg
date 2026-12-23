//! the drill as an object: dark metal whose thread is an edge of light, in three builds

const std = @import("std");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const twist = @import("twist.zig");

const float = kit.float;
const Color = kit.Color;

/// a long cone; dark rings on a rod of light; a spindle in a loose coil
pub const Look = enum { lance, steps, coil };

pub const Drill = struct {
    look: Look = .lance,
    level: usize = 0,
    aim: f64 = 0,
    // radians it has turned
    turn: f64 = 0,
    // 0 inside the sleeve, 1 out
    out: f64 = 1,
    // how far the coil has left its spindle, 0 to 1
    apart: f64 = 0,
    // 0 at rest, 1 it bores: the light runs over into the metal
    heat: f64 = 0,
    // the rings on the rod, the first is the foremost
    on: [3]bool = @splat(true),
    floor: f64 = 63,
};

pub fn length(look: Look) f64 {
    return switch (look) {
        .lance => 25,
        .steps => 24,
        .coil => 23,
    };
}

pub fn tip(at: [2]f64, bit: Drill) [2]f64 {
    return kit.polar(at, bit.aim, length(bit.look) * bit.out + bit.apart * 3);
}

pub fn draw(c: Canvas, layer: Canvas, hand: [2]f64, bit: Drill) void {
    const at = [2]f64{ @round(hand[0]), @round(hand[1]) };
    if (bit.look == .coil) coil(layer, at, bit, .behind);
    const a = std.math.degreesToRadians(bit.aim);
    const along = [2]f64{ @cos(a), @sin(a) };
    const long = length(bit.look) * bit.out + bit.apart * 3;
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
            const tone = switch (bit.look) {
                .lance => lance(bit, u, v, long, lit),
                .steps => steps(bit, u, v, lit),
                .coil => spindle(u, v, long, lit),
            } orelse continue;
            layer.put(at[0] + dx, at[1] + dy, tone);
        }
    }
    if (bit.look == .coil) coil(layer, at, bit, .front);
    kit.lay(c, layer, .ink, bit.floor);
}

fn collar(u: f64, v: f64, half: f64, lit: bool) ?Color {
    if (@abs(v) > half) return null;
    if (u < -2.5) return if (lit) .sand else .rust;
    return if (@abs(v) < half - 0.6) (if (lit) .sand else .orange) else .rust;
}

fn metal(v: f64, half: f64, lit: bool) Color {
    if (lit and @abs(v) > half - 1.5 and half > 2) return .sky;
    return if (lit and @abs(v) > 0.5) .blue else .navy;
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
    if (phase > gap - 0.35) return .ink;
    if (!thread) return if (lit and @abs(v) > half - 1.6 and @abs(v) < half - 0.4) .blue else .navy;
    const ramp = twist.threads[bit.level];
    if (phase < wide * 0.35 and @abs(v) < half * 0.75) return .snow;
    return if (phase < wide * 0.8) ramp[1] else ramp[2];
}

const seat = 6.4;

/// where ring `ring` sits on the rod, px from the hand: the foremost is shot first
pub fn seat_at(level: usize, ring: usize) f64 {
    return shank + 0.6 + seat * float(level - ring) + 2.5;
}

// a rod of light in dark rings, a ring a level; a ring that is shot leaves the rod bare
fn steps(bit: Drill, u: f64, v: f64, lit: bool) ?Color {
    if (u < shank) return core(bit, u, v);
    // the front ring takes the reach with it
    const long = length(.steps) * bit.out * (if (bit.on[0]) @as(f64, 1) else 0.68);
    for (0..bit.level + 1) |ring| {
        const at = u - (seat_at(bit.level, ring) - 2.5) * bit.out;
        const half = 6.4 - 1.1 * float(bit.level - ring);
        if (!bit.on[ring] or at < 0 or at >= seat - 1.4 or @abs(v) > half) continue;
        const ramp = twist.threads[ring];
        // three claws of light run round it, each ring against the next
        const way: f64 = if (ring % 2 == 0) 1 else -1;
        const seen = std.math.asin(std.math.clamp(v / (half + 0.3), -1, 1));
        const round = @mod(seen * way - bit.turn + at * 0.2 + float(ring), kit.tau / 3.0);
        if (round < 0.62 + 0.2 * bit.heat) return if (at > 2) ramp[0] else ramp[1];
        if (@abs(v) > half - 1) return if (lit) .blue else .navy;
        return if (lit and at < 1) .blue else .navy;
    }
    const ramp = twist.threads[bit.level];
    const half = @min(1.7, (long - u) * 0.45);
    if (@abs(v) > half) return null;
    if (@abs(v) < 0.8) return .snow;
    return if (lit) ramp[1] else ramp[2];
}

fn spindle(u: f64, v: f64, long: f64, lit: bool) ?Color {
    if (u < 0) return collar(u, v, 4, lit);
    const half = if (u < 3) @as(f64, 3) else 1.5 * (1 - u / long) + 0.6;
    if (@abs(v) > half) return null;
    if (u > long - 3) return .snow;
    return metal(v, half, lit);
}

fn coil(layer: Canvas, at: [2]f64, bit: Drill, side: twist.Side) void {
    const from = kit.polar(at, bit.aim, 2);
    const to = tip(at, bit);
    const wound = 1 - bit.apart;
    if (wound < 0.1) return;
    const wound_threads: usize = if (bit.level == 0) 1 else 2;
    for (0..wound_threads) |k| twist.helix(layer, .{
        .a = from,
        .b = to,
        .r0 = 5.4,
        .r1 = 2.4,
        .turns = if (bit.level == 0) 2.3 else 1.5,
        .phase = -bit.turn + float(k) * std.math.pi,
        .to = wound,
        .thick = 1.9,
        .ramp = twist.threads[if (k == 1) bit.level else 0],
        .open = 0.45,
        .floor = bit.floor,
    }, side);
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
