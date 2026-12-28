//! a ball falls on water: a hole with a torn rim, it claps shut, a rope of water, one round drop

/// 1 a gun's ball, half of that a light one
size: f64,
/// no two alike
seed: u16,

const Hole = @This();

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const grain = @import("../../../base/grain.zig");
const hot_shot = @import("../captain/hot_shot.zig");
const Weave = @import("../flag/Cloth/Weave.zig");
const water_crown = @import("crown.zig");
const Color = palette.Color;

pub const frame_ticks = 2;

/// how high over its width the hole is seen
const flat = 0.46;
const needle_frames = 18;
/// of the longest one, from the clap on
const foam_frames = 33;
const most_drops = 9;
// a light blow's ball is no iron: nothing of it is seen in its hole
const smallest_iron = 0.8;

// px the torn rim gets from the spot, and the rope up from it
const rim_reach = [2]f64{ 26, 24 };
const rope_reach = 54;

pub fn opens(hole: Hole) u32 {
    return whole(3 + hole.size);
}

/// the frame the walls clap shut
pub fn claps_at(hole: Hole) u32 {
    return hole.stands() + 1;
}

/// the frame the drop is back
pub fn drop_at(hole: Hole) u32 {
    var frame = hole.claps_at() + 5;
    while (hole.drop_up(frame) > 0) frame += 1;
    return frame;
}

pub fn gone_at(hole: Hole) u32 {
    return hole.drop_at() + foam_frames;
}

// frames it stands open, and those till it is shut
fn stands(hole: Hole) u32 {
    return whole(13 * @sqrt(hole.size));
}

const shuts = 3;

fn tall(hole: Hole) f64 {
    return 48 * number.power(0.8, hole.size);
}

/// what lies flat on the water: the hole and its walls, foam
pub fn lies(hole: Hole, pen: anytype, at: [2]f64, frame: u32) void {
    if (frame <= hole.stands() + shuts) hole.walls(pen, at, frame);
    if (hole.size > smallest_iron) sinking(pen, at, frame);
    const claps = hole.claps_at();
    if (frame >= claps) hole.foam(pen, at, frame - claps, 0.9, 0);
    const drop = hole.drop_at();
    if (frame >= drop) hole.foam(pen, at, frame - drop, 0.55, 1);
}

pub const Side = enum { behind, before };

/// what stands: the rim behind the hole and before it, then the rope of water and all that falls
pub fn rises(hole: Hole, pen: anytype, at: [2]f64, frame: u32, side: Side) void {
    if (frame <= hole.stands() + shuts) hole.lip(pen, at, frame, side);
    if (side == .behind or frame < hole.claps_at()) return;
    const since = frame - hole.claps_at();
    if (since < needle_frames) hole.needle(pen, at, since);
    if (since >= 1 and frame < hole.drop_at()) hole.round_drop(pen, at, frame);
    hole.drops(pen, at, since, .{ .count = 8 * hole.size, .up = 2, .power = 1.8, .lift = 2.4 }, 0);
    if (frame < hole.drop_at()) return;
    const fell = frame - hole.drop_at();
    const few: Thrown = .{ .count = 6 * hole.size + 1, .up = 1, .power = 1.1, .lift = 1.9 };
    hole.drops(pen, at, fell, few, 1);
    plop(pen, at, fell, 2 * hole.size);
}

/// px from its middle to its rim along x, standing open
pub fn rim(hole: Hole) f64 {
    return 17 * number.power(0.75, hole.size);
}

/// px from its middle to its rim along x, 0 and less as it is shut
pub fn radius(hole: Hole, frame: u32) f64 {
    const now = float(frame);
    const stood = float(hole.stands());
    const begins = 1 - @min(1, (now + 1) / float(hole.opens()));
    const closes = std.math.clamp((now - stood) / (shuts + 0.5), 0, 1);
    const breathes = if (frame >= hole.opens() and now <= stood) 0.6 * trig.sin(now * 1.3) else 0;
    return hole.rim() * (1 - begins * begins) * (1 - closes * @sqrt(closes)) + breathes;
}

// down the far wall toward us: pale at the rim, black at its foot
fn walls(hole: Hole, pen: anytype, at: [2]f64, frame: u32) void {
    const r = hole.radius(frame);
    const wide = @max(1, r);
    const high = @max(1, r * flat);
    const across: i32 = whole_signed(r) + 2;
    const down: i32 = whole_signed(r * flat) + 2;
    var b = -down;
    while (b <= down) : (b += 1) {
        var a = -across;
        while (a <= across) : (a += 1) {
            const x = float(a) / wide;
            if (trig.hypot(float(a), float(b) / flat) > wide) continue;
            const depth = (float(b) + r * flat * @sqrt(@max(0, 1 - x * x))) / high;
            const slides = @divFloor(b - @as(i32, @intCast(frame)), 3);
            const rough = (grain.at(a, slides, hole.seed) - 0.5) * 0.3;
            const place = depth + rough - @as(f64, if (a > 0) 0.12 else 0);
            const deep: Color = if (place < 0.86) .navy else .ink;
            const lit: Color = if (place < 0.16) .sky else .blue;
            const shown = if (place < 0.5) lit else deep;
            pen.put(at[0] + float(a), at[1] + float(b), shown);
        }
    }
}

// the ball goes down in it, smaller and colder till the deep has it
fn sinking(pen: anytype, at: [2]f64, frame: u32) void {
    const radii = [_]f64{ 3, 3, 3, 2, 2, 1, 1, 1 };
    if (frame >= radii.len) return;
    const place: [2]f64 = .{ at[0], at[1] + 1 };
    if (frame < 4) return hot_shot.hot(pen, place, radii[frame]);
    hot_shot.hot(Cooling(@TypeOf(pen)){ .pen = pen }, place, radii[frame]);
}

// what glows, a step colder
fn Cooling(comptime Pen: type) type {
    return struct {
        pen: Pen,

        pub fn put(cooling: @This(), x: f64, y: f64, color: Color) void {
            cooling.pen.put(x, y, switch (color) {
                .snow => .sand,
                .sand => .orange,
                .orange => .red,
                .red => .wine,
                .clear, .ink, .wine, .navy, .rust, .green, .lime, .purple, .blue => color,
                .pink, .sky, .peach => color,
            });
        }
    };
}

// one torn tongue a step of `along`, no two alike
fn tooth(hole: Hole, along: f64) f64 {
    const step = @floor(along);
    const i: i32 = @intFromFloat(step);
    const middle = 0.35 + 0.3 * grain.at(i, 5, hole.seed);
    const off = @max(0, 1 - @abs(along - step - middle) * 2.1);
    return number.power(1.4, grain.at(i, 3, hole.seed)) * number.power(1.3, off);
}

fn lip(hole: Hole, pen: anytype, at: [2]f64, frame: u32, side: Side) void {
    const r = hole.radius(frame);
    const grown = @min(1, float(frame + 2) / float(hole.opens()));
    const high: f64 = if (frame < hole.stands()) 5 else 9;
    const up = high * @sqrt(hole.size) * grown;
    var weave: Weave = undefined;
    weave.begin(.{ -rim_reach[0], -rim_reach[1] }, rim_reach);
    const parts: usize = @max(1, whole(@max(0, r * 7)));
    for (0..parts) |i| {
        const turn = float(i) / float(parts) * std.math.tau;
        const across = trig.cos(turn);
        const x = across * (r + 0.5);
        const y = trig.sin(turn) * (r * flat + 0.5);
        if ((y > 0) != (side == .before)) continue;
        const own = up * (0.3 + 1.25 * hole.tooth(turn * 2.1 + float(hole.seed)));
        const foot: f64 = if (side == .before) 1 else -1;
        for (0..whole(own) + 1) |j| {
            const v = float(j);
            const wall: Color = if (j > 0 or across < 0.4) .sky else .blue;
            const shown: Color = if (v > own * 0.4 or across < -0.45) .snow else wall;
            weave.put(x + across * v * 0.45, y + foot - v * 0.8, shown, true);
        }
    }
    lay(&weave, pen, at);
}

// thin as a rope, its tip a knob; coming down it breaks
fn needle(hole: Hole, pen: anytype, at: [2]f64, since: u32) void {
    const now = float(since);
    const grows = [_]f64{ 0.4, 0.78, 0.97, 1.02, 1, 0.97 };
    const falls = if (since < grows.len) 0 else (now - 5) / 12;
    const high = hole.tall() *
        if (since < grows.len) grows[since] else 0.97 * (1 - number.power(1.7, falls));
    var weave: Weave = undefined;
    weave.begin(.{ -10, -rope_reach }, .{ 10, 2 });
    for (0..whole(high) + 1) |up| {
        const b: i32 = @intCast(up);
        const share = float(up) / @max(1, high);
        const at_foot = @max(0, 1 - float(up) / (16 * hole.size));
        const rough = grain.at(1, @divFloor(b - @as(i32, @intCast(since * 3)), 4), hole.seed) - 0.3;
        const knob: f64 = if (since < grows.len) 1.3 * @max(0, share - 0.84) / 0.16 else 0;
        const half = @sqrt(hole.size) *
            (0.9 + 2.6 * at_foot * @sqrt(at_foot) + 0.7 * rough + knob);
        const tears = grain.at(0, @divFloor(b + @as(i32, @intCast(since * 3)), 4), hole.seed);
        if (since > 5 and share > 0.5 and tears < 0.25 + (now - 6) * 0.06) continue;
        const sways = trig.sin(float(up) * 0.13 + now * 0.3 + float(hole.seed)) * 1.5 * share *
            (1 + 0.3 * falls);
        var a: f64 = -6;
        while (a <= 6) : (a += 1) {
            const off = a - sways;
            if (@abs(off) > half) continue;
            const round: Color = if (off < half * 0.8) .sky else .blue;
            const shown: Color = if (off < half * 0.3) .snow else round;
            weave.put(a, 1 - float(up), shown, true);
        }
    }
    lay(&weave, pen, at);
}

// px over the water: with the rope's tip up, it hangs, comes down
fn drop_up(hole: Hole, frame: u32) f64 {
    const since = frame - hole.claps_at();
    const rides = [_]f64{ 0, 0.78, 0.97, 1.02, 1.05 };
    if (since < rides.len) return hole.tall() * rides[since];
    const free = float(since - rides.len);
    return hole.tall() * 1.06 + 1.2 * free - 0.2 * free * free;
}

fn round_drop(hole: Hole, pen: anytype, at: [2]f64, frame: u32) void {
    const r = 3.3 * @sqrt(hole.size);
    const swells = 0.12 * trig.sin(float(frame - hole.claps_at()));
    const middle = 1 - number.half_even(hole.drop_up(frame) + r);
    var weave: Weave = undefined;
    weave.begin(.{ -5, middle - 5 }, .{ 5, middle + 5 });
    for (0..9) |j| for (0..9) |i| {
        const a = float(i) - 4;
        const b = float(j) - 4;
        if (trig.hypot(a * (1 + swells), b * (1 - swells)) >= r) continue;
        const round: Color = if (a + b < r * 0.8) .sky else .blue;
        const shown: Color = if (a + b < -r * 0.3) .snow else round;
        weave.put(a, middle + b, shown, true);
    };
    lay(&weave, pen, at);
}

// torn flat over the water: it runs out, frays into scraps and is gone, never a ring
fn foam(hole: Hole, pen: anytype, at: [2]f64, since: u32, share: f64, nth: u8) void {
    const spread = if (nth == 0) number.power(0.6, hole.size) else number.power(0.5, hole.size);
    const size = share * spread;
    const share_gone = float(since) / @max(1, number.half_even(34 * @sqrt(size)));
    if (share_gone > 1) return;
    const left = 1 - share_gone;
    const r = (5 + 15 * (1 - left * left * left)) * size;
    const across = whole_signed(r) + 2;
    const down = whole_signed(r * 0.42) + 2;
    const own = float(hole.seed + nth);
    var b = -down;
    while (b <= down) : (b += 1) {
        var a = -across;
        while (a <= across) : (a += 1) {
            const e = trig.hypot(float(a), float(b) / 0.42) / r;
            const thick = grain.soft(float(a) * 0.8 + own, float(b) * 1.7 + own, hole.seed + nth);
            if (e >= 1.05 - 0.3 * thick or thick <= 0.1 + share_gone * 0.8 - e * 0.12) continue;
            const thin: Color = if (thick > 0.2 + share_gone * 0.76) .sky else .blue;
            const shown: Color = if (thick > 0.34 + share_gone * 0.72) .snow else thin;
            pen.put(at[0] + float(a), at[1] + float(b), shown);
        }
    }
}

const Thrown = struct { count: f64, up: f64, power: f64, lift: f64 };

// drops with a weight: each that comes down makes a small splash of its own
fn drops(hole: Hole, pen: anytype, at: [2]f64, since: u32, is: Thrown, nth: u8) void {
    var rolls: number.Rolls = .init(@as(u32, hole.seed) * 977 + nth);
    const count = @min(most_drops, whole(is.count));
    for (0..count) |i| {
        const turn = float(i) / float(count) * std.math.tau + rolls.between(-0.3, 0.3);
        const power = is.power * rolls.between(0.4, 1.1);
        const from = is.up + rolls.between(-1, 2);
        const lift = is.lift * rolls.between(0.5, 1.2);
        const thick = rolls.unit() < 0.4;
        // it slows by .3 a frame: how many frames till it is back
        const push = lift + 0.15;
        const lands = whole(@ceil((push + @sqrt(push * push + 0.6 * from)) / 0.3));
        const flies = float(@min(since, lands));
        const x = at[0] + trig.cos(turn) * (2 + power * flies);
        const y = at[1] + trig.sin(turn) * power * 0.4 * flies;
        if (since >= lands) {
            plop(pen, .{ x, y }, since - lands, if (thick) 0.8 else 0.5);
            continue;
        }
        const up = from + lift * flies - 0.15 * flies * (flies - 1);
        const speed = lift - 0.3 * flies;
        const long = std.math.clamp(whole(@abs(speed)), 1, 4);
        for (0..long) |j| {
            const along = if (speed < 0) -float(j) else float(j);
            pen.put(x, y - up + along, if (j < 2) .snow else .sky);
        }
        if (thick) {
            pen.put(x + 1, y - up, .sky);
            pen.put(x + 1, y - up - 1, .snow);
        }
    }
}

// one comes back: two short arms of water and a blink of foam
fn plop(pen: anytype, at: [2]f64, since: u32, size: f64) void {
    const arms = [_]f64{ 2, 4, 4, 3, 1, 0 };
    if (since >= arms.len) return;
    const now = float(since);
    const high = arms[since] * size;
    for ([_]f64{ -1, 1 }) |hand| for (0..whole(high) + 1) |j| {
        const v = float(j);
        const x = hand * (1 + v * 0.5 + now * 0.5);
        pen.put(at[0] + number.half_even(x), at[1] - v, if (v > high - 2) .snow else .sky);
    };
    const wide = whole_signed(2 + now * 0.7);
    var a = -wide;
    while (a <= wide) : (a += 1) {
        if (@mod(a + @as(i32, @intCast(since)), 4) != 0) pen.put(at[0] + float(a), at[1], .snow);
    }
}

fn lay(weave: *Weave, pen: anytype, at: [2]f64) void {
    const shown: water_crown.Shifted(@TypeOf(pen)) = .{ .pen = pen, .at = at };
    weave.lay(shown, shown, .ink, Weave.no_floor);
}

fn whole(value: f64) u32 {
    return @intFromFloat(number.half_even(value));
}

fn whole_signed(value: f64) i32 {
    return @intFromFloat(number.half_even(value));
}

fn float(n: anytype) f64 {
    return @floatFromInt(n);
}

test "a hole in water: it claps and drops on the frames its sounds were cut to, then all is gone" {
    const t = std.testing;
    const great: Hole = .{ .size = 1, .seed = 7 };
    const light: Hole = .{ .size = 0.5, .seed = 30 };
    try t.expectEqual(14, great.claps_at());
    try t.expectEqual(39, great.drop_at());
    try t.expectEqual(10, light.claps_at());
    try t.expectEqual(31, light.drop_at());
    const Seen = struct {
        px: *usize,

        pub fn put(seen: @This(), x: f64, y: f64, _: Color) void {
            std.debug.assert(@abs(x) <= 50 and y >= -60 and y <= 18);
            seen.px.* += 1;
        }
    };
    for (0..100) |i| for ([_]f64{ 1, 0.5 }) |size| {
        const hole: Hole = .{ .size = size, .seed = @intCast(i * 653) };
        for (0..hole.gone_at() + 3) |frame| {
            var px: usize = 0;
            const seen: Seen = .{ .px = &px };
            const now: u32 = @intCast(frame);
            hole.lies(seen, .{ 0, 0 }, now);
            hole.rises(seen, .{ 0, 0 }, now, .behind);
            hole.rises(seen, .{ 0, 0 }, now, .before);
            if (now <= hole.drop_at()) try t.expect(px > 8);
            if (now >= hole.gone_at()) try t.expectEqual(0, px);
        }
    };
}
