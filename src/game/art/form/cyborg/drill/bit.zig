//! the drill's bit: dark metal round a heart of light, every level opens the shell further

const std = @import("std");
const palette = @import("palette");
const ease = @import("engine:ease.zig");
const trig = @import("engine:trig.zig");
const Scratch = @import("../Scratch.zig");
const cyborg_ink = @import("../ink.zig");
const fang_blade = @import("../fangs/fang_blade.zig");
const cloth = @import("../umbrella/cloth.zig");
const thread = @import("thread.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const wrap = cyborg_ink.wrap;
const pi = std.math.pi;
const tau = std.math.tau;

pub const Drill = struct {
    level: usize = 0,
    // seen from its side: degrees on the screen
    aim: f64 = 0,
    // seen from its tip or its root in place of that
    end: ?End = null,
    // radians it has turned
    turn: f64 = 0,
    // 0 inside the sleeve, 1 out
    out: f64 = 1,
    // 0 at rest, 1 it bores: the light runs over into the metal
    heat: f64 = 0,
    floor: f64,
};

/// the bit along the line of sight: `down` px of the screen its tip lies below its root for each
/// px of its length, `round` how much of a circle is seen; toward us its tip is before its root
pub const End = struct { down: f64, round: f64, toward: bool };

pub const length = 25;

const Dot = struct { x: f64, y: f64, tone: Color };
/// the px of the heart: they burn whatever the hour, the metal does not
const Heart = struct {
    dots: [640]Dot,
    n: usize,

    fn put(heart: *Heart, x: f64, y: f64, tone: Color) void {
        if (heart.n == heart.dots.len) return;
        heart.dots[heart.n] = .{ .x = x, .y = y, .tone = tone };
        heart.n += 1;
    }
};

const Tone = struct { color: Color, burns: bool = false };

pub fn tip(at: [2]f64, bit: Drill) [2]f64 {
    if (bit.end) |end| return .{ at[0], at[1] + end.down * length * bit.out };
    return cyborg_ink.polar(at, bit.aim, length * bit.out);
}

pub fn draw(pen: anytype, scratch: *Scratch, hand: [2]f64, bit: Drill) void {
    const at = [2]f64{ @round(hand[0]), @round(hand[1]) };
    // a default would write all of it
    var heart: Heart = undefined;
    heart.n = 0;
    if (bit.end) |end| from_end(scratch, &heart, at, bit, end) else from_side(
        scratch,
        &heart,
        at,
        bit,
    );
    scratch.lay(cyborg_ink.in_light(pen, &.{}), .ink, bit.floor);
    for (heart.dots[0..heart.n]) |dot| pen.put(dot.x, dot.y, dot.tone);
}

fn from_side(scratch: *Scratch, heart: *Heart, at: [2]f64, bit: Drill) void {
    const a = std.math.degreesToRadians(bit.aim);
    const along = [2]f64{ trig.cos(a), trig.sin(a) };
    const long = length * bit.out;
    // the box round its axis
    const wide = 8;
    const box = [2][2]f64{
        .{ @floor(@min(0, along[0] * long)) - wide, @ceil(@max(0, along[0] * long)) + wide },
        .{ @floor(@min(0, along[1] * long)) - wide, @ceil(@max(0, along[1] * long)) + wide },
    };
    var dy = box[1][0];
    while (dy <= box[1][1]) : (dy += 1) {
        if (at[1] + dy > bit.floor) break;
        var dx = box[0][0];
        while (dx <= box[0][1]) : (dx += 1) {
            const u = dx * along[0] + dy * along[1];
            const v = dy * along[0] - dx * along[1];
            if (u < -4 or u > long) continue;
            // above or left of the axis lies in the light
            const lit = if (@abs(along[0]) > 0.35) v * along[0] < 0 else v * along[1] > 0;
            const tone = lance(bit, u, v, long, lit) orelse continue;
            scratch.put(at[0] + dx, at[1] + dy, tone.color);
            if (tone.burns) heart.put(at[0] + dx, at[1] + dy, tone.color);
        }
    }
}

const collar = [3]Color{ .sand, .orange, .rust };

/// the core at the collar: a lens of light in a brass ring, where the shell begins
fn core(bit: Drill, u: f64, v: f64) ?Tone {
    if (u < -2) {
        if (@abs(v) > 3.4) return null;
        return .{ .color = collar[thread.tier(v, &.{ -1, 2 })] };
    }
    return lens(bit, trig.hypot(u - 1.2, v));
}

fn lens(bit: Drill, far: f64) ?Tone {
    if (far > 4.6) return null;
    if (far > 3.5) return .{ .color = .ink };
    const ramp = thread.threads[bit.level];
    const tone = thread.tier(far, &.{ 1.5 + 0.6 * bit.heat, 2.7 });
    return .{ .color = ramp[tone], .burns = true };
}

const shank = 4;
const swells = fang_blade.powers(0.72);
const winds = fang_blade.powers(1.3);

fn half_at(part: f64) f64 {
    return 5.2 * fang_blade.powered(&swells, 1 - part) + 0.4;
}

fn lance(bit: Drill, u: f64, v: f64, long: f64, lit: bool) ?Tone {
    if (u < shank) return core(bit, u, v);
    const part = (u - shank) / (long - shank);
    const half = half_at(part);
    if (@abs(v) > half) {
        // the edge of the thread at level 1, 2 and 3 stands a px proud of the cone
        if (@abs(v) > half + 0.9 or !proud(bit, part, v, half)) return null;
    }
    if (u > long - 2.5) return .{ .color = .snow, .burns = true };
    const round = cloth.asin(std.math.clamp(v / (half + 0.9), -1, 1));
    return shell(bit, part, half, round, @abs(v) / (half + 0.4), lit);
}

fn proud(bit: Drill, part: f64, v: f64, half: f64) bool {
    const single = bit.level == 0;
    const turns = (if (single) @as(f64, 2.3) else 1.35) * part * @sqrt(part);
    const gap: f64 = if (single) tau else pi;
    const round = cloth.asin(std.math.clamp(v / (half + 0.9), -1, 1));
    const wide = (if (single) @as(f64, 1.55) else 0.85) + 0.15 * bit.heat;
    return wrap(turns * tau - bit.turn - round * 1.25, gap) < wide;
}

/// level 1 a shell with one slit, level 2 half open, level 3 three ribs round a bare heart
fn shell(bit: Drill, part: f64, half: f64, round: f64, deep: f64, lit: bool) Tone {
    const level = bit.level;
    const gap = ([3]f64{ tau, pi, tau / 3.0 })[level];
    const share = ([3]f64{ 0.27, 0.52, 0.7 })[level];
    const turns = ([3]f64{ 1.5, 0.95, 0.6 })[level];
    const wound = turns * tau * fang_blade.powered(&winds, part) - bit.turn - round * 1.25;
    const at = wrap(wound, gap) / gap;
    if (at < share) {
        // light has no surface: it is whitest in the middle of the cone, whatever turns over it
        const white = ([3]f64{ 0.3, 0.42, 0.55 })[level] + 0.12 * bit.heat;
        const tone = thread.tier(deep, &.{ white, 0.8 });
        return .{ .color = thread.threads[level][tone], .burns = true };
    }
    const edge = 0.9 / (half * gap) + 0.02;
    if (at > 1 - edge or at < share + edge * 0.7) return .{ .color = .ink };
    return .{ .color = if (lit and deep > 0.35) .blue else .navy };
}

/// slices of it laid one before the other, the farthest first
fn from_end(scratch: *Scratch, heart: *Heart, at: [2]f64, bit: Drill, end: End) void {
    const long = length * bit.out;
    const step = 0.5;
    const count: usize = @intFromFloat(@max(0, long - shank) / step);
    if (end.toward) socket(scratch, heart, at, bit, end);
    // the px a slice hides are no heart any more
    var shown: Shown = undefined;
    for (&shown.halves) |*half| half.* = -1;
    for (0..count + 1) |n| {
        const k = if (end.toward) n else count - n;
        const part = float(k) / float(@max(1, count));
        slice(&shown, bit, end, part, long);
    }
    for (&shown.px, &shown.halves, 0..) |*row, half, j| for (0..slab) |i| {
        const dx = float(i) - slab / 2;
        if (@abs(dx) > half) continue;
        const index = row[i];
        const x = at[0] + dx;
        const y = at[1] + float(j) - slab / 2;
        const color: Color = @fromBackingInt(@intCast(index & 15));
        scratch.put(x, y, color);
        if (index & burns_bit != 0 and y <= bit.floor) heart.put(x, y, color);
    };
    if (!end.toward) socket(scratch, heart, at, bit, end);
}

const slab = 72;
const burns_bit = 16;

/// every slice lies round the one axis: a row is drawn as far as `halves` to both sides
const Shown = struct { px: [slab][slab]u8, halves: [slab]f64 };

fn slice(shown: *Shown, bit: Drill, end: End, part: f64, long: f64) void {
    const half = half_at(part);
    const r = half + 0.4;
    const high = @max(0.6, r * end.round);
    const y0 = end.down * (shank + part * (long - shank));
    const white = part > 1 - 2.5 / (long - shank);
    var y = @ceil(y0 - high);
    while (y <= y0 + high) : (y += 1) {
        const across = (y - y0) / high;
        const wide = r * @sqrt(@max(0, 1 - across * across));
        const row = y + slab / 2;
        if (row < 0 or row >= slab) continue;
        const half_drawn = &shown.halves[@intFromFloat(row)];
        half_drawn.* = @max(half_drawn.*, @floor(wide));
        var x = @ceil(-wide);
        while (x <= wide) : (x += 1) {
            const column = x + slab / 2;
            const round = trig.atan2(across, x / r);
            // from the end no side of it is turned away: the light comes from up and left
            const lit = x + across * r < -0.35 * r;
            const tone: Tone = if (white) .{ .color = .snow, .burns = true } else shell(
                bit,
                part,
                half,
                round / 1.25,
                part * 0.9,
                lit,
            );
            shown.px[@intFromFloat(row)][@intFromFloat(column)] =
                @backingInt(tone.color) | if (tone.burns) @as(u8, burns_bit) else 0;
        }
    }
}

/// its root seen from the end: the heart as a disc in its ring, the ribs over it as they turn
fn socket(scratch: *Scratch, heart: *Heart, at: [2]f64, bit: Drill, end: End) void {
    const r: f64 = 5.6;
    const squash = @max(0.35, end.round);
    var dy = -@ceil(r);
    while (dy <= r) : (dy += 1) {
        var dx = -@ceil(r);
        while (dx <= r) : (dx += 1) {
            const far = trig.hypot(dx, dy / squash);
            if (far > r) continue;
            const spot = [2]f64{ at[0] + dx, at[1] + dy };
            const ribs = float(bit.level + 1);
            const spoke = wrap(trig.atan2(dy / squash, dx) + bit.turn, tau / ribs);
            const tone: Tone = pick: {
                if (far > 4.4) break :pick .{ .color = collar[thread.tier(dx + dy, &.{ -2, 3 })] };
                if (far > 1.4 and spoke * far < 1.5) break :pick .{ .color = .ink };
                break :pick lens(bit, far * 0.78).?;
            };
            scratch.put(spot[0], spot[1], tone.color);
            if (tone.burns and spot[1] <= bit.floor) heart.put(spot[0], spot[1], tone.color);
        }
    }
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
    return ease.out(.quart, @min(1, u)) + 0.12 * trig.sin(@min(1.4, u) / 1.4 * pi);
}

/// a fast turn leaves the way of the tip: a sickle that opens toward the bit; `turned` degrees up
/// to where it is now, `ground` the line it is cut at
pub fn sickle(
    pen: anytype,
    scratch: *Scratch,
    at: [2]f64,
    bit: Drill,
    turned: f64,
    ground: f64,
) void {
    if (@abs(turned) < 18) return;
    const long = length * bit.out;
    const ramp = thread.threads[bit.level];
    var u: f64 = 0;
    while (u <= 1) : (u += 0.015) {
        const wide = 1 + 8 * u;
        var r: f64 = long - wide;
        while (r <= long) : (r += 0.7) {
            const p = cyborg_ink.polar(at, bit.aim - turned + turned * u, r);
            const in = (long - r) / wide;
            if (p[1] < ground) scratch.put(p[0], p[1], ramp[thread.tier(in, &.{ 0.35, 0.7 })]);
        }
    }
    scratch.lay(pen, ramp[3], bit.floor);
}
