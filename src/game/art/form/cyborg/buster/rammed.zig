//! the buster's heavy after the blow: the sphere's way with its rings behind, its hammers in a foe

const palette = @import("palette");
const ease = @import("engine:ease.zig");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const hoops = @import("hoops.zig");
const hung = @import("hung.zig");
const flotsam = @import("flotsam.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const noise = cyborg_ink.noise;

const radius = hung.radius;

/// where the rings fly beside it: px along its way and to its side
const lanes = [3][2]f64{ .{ -3, -17 }, .{ -25, -9 }, .{ -46, -17 } };
/// seen from the front and behind they fly beside its path, clear of him who sent it
const lanes_beside = [3][2]f64{ .{ -4, -19 }, .{ -14, 19 }, .{ -30, -19 } };
/// the sphere stops and they fly on: over the foe, the next one lowest
const waits = [3][2]f64{ .{ -11, -21 }, .{ 9, -25 }, .{ -4, -33 } };
const waits_beside = [3][2]f64{ .{ -10, -21 }, .{ -12, 21 }, .{ -26, -19 } };

/// where ring k flies, from the sphere, for the upright pen
fn lane_of(to: anytype, k: usize) [2]f64 {
    if (to.ahead[1] == 0) return lanes[k];
    return to.upright(.{ 0, 0 }, lanes_beside[k]);
}

fn wait_of(to: anytype, k: usize) [2]f64 {
    if (to.ahead[1] == 0) return waits[k];
    return to.upright(.{ 0, 0 }, waits_beside[k]);
}

pub const Flown = struct {
    at: [2]f64,
    /// px gone since the blow, px a frame, frames since it left the fist
    far: f64,
    speed: f64,
    age: usize,
    rings: usize,
    /// how big it is: left to itself it keeps the size its rings gave it
    r: f64 = radius,
    t: usize,
};

fn hoop_of(rings: usize, k: usize, t: usize) hoops.Hoop {
    const sway = trig.sin(float(t) * 0.5 + float(k) * 2) * 0.12;
    return .{
        .r = 9,
        .flat = 0.45,
        .lean = ([3]f64{ -0.5, 0.3, -0.15 })[k] + sway,
        .spin = float(t) * 0.42 + float(k),
        .toothed = k > 0,
        .bites = 3.4,
        .edge = if (rings == 1) .rust else hung.accents[rings - 1][1],
    };
}

const calms = blk: {
    @setEvalBranchQuota(20_000);
    var out: [64]f64 = undefined;
    for (&out, 0..) |*share, age| share.* = @exp(-@as(f64, @floatFromInt(age)) / 9);
    break :blk out;
};

/// left to itself: it wobbles off with the rings it has on, its tail grows with its speed
pub fn creeps(to: anytype, how: Flown) void {
    const accent = hung.accent_of(how.rings);
    const wobble = 1 + 0.3 * trig.cos(float(how.age) * 0.8) * calms[@min(how.age, 63)];
    if (how.speed > 0.8) {
        const strength = how.speed * 0.4;
        if (how.rings > 0) hung.flames(to.way, how.at, how.r, how.t, 180, strength, to.under);
        for ([3]f64{ 1, 0.8, 0.5 }, 0..) |part, k| {
            const tail = [2]f64{ how.at[0] - (6 + how.speed * 5) * part, how.at[1] - 1 };
            const wide = ([3]f64{ 12, 9, 5 })[k];
            const tone = ([3]Color{ accent[0], accent[1], .sky })[k];
            cyborg_ink.bar(to.way, how.at, tail, wide, 0.8, &.{tone});
        }
    }
    const worn: hung.Girdle = .{
        .rings = how.rings,
        .level = @max(1, how.rings),
        .r = how.r,
        .t = how.t,
        .floor = to.floor,
    };
    hung.girdle(to.pen, how.at, worn, .back);
    hung.ball(to.pen, how.at, .{
        .r = how.r,
        .wide = wobble,
        .rings = how.rings,
        .t = how.t,
        .floor = to.floor,
    });
    hung.girdle(to.pen, how.at, worn, .front);
}

/// flat on the great fist, its rings still round it; `dent` as the blow gives (great_blow.zig)
pub fn struck(to: anytype, at: [2]f64, rings: usize, t: usize, dent: f64) void {
    const worn: hung.Girdle = .{ .rings = rings, .level = rings, .t = t, .floor = to.floor };
    hung.girdle(to.pen, at, worn, .back);
    hung.ball(to.pen, at, .{
        .wide = hung.squeezed(to, dent),
        .heat = 1,
        .rings = rings,
        .t = t,
        .floor = to.floor,
    });
    hung.girdle(to.pen, at, worn, .front);
}

pub fn flies(to: anytype, how: Flown) void {
    const at = how.at;
    const speed = how.speed;
    const rings = how.rings;
    const accent = hung.accents[rings - 1];
    const opened = ease.out(.cubic, @min(1, float(how.age + 1) / 4));
    // the tail: a dark skin, blue light, its rings' own matter torn off it
    const long = @min(how.far + 8, 14 + speed * 2.4);
    if (rings == 2) hung.flames(to.way, at, radius, how.t, 180, 1.4 + speed * 0.1, to.under);
    for ([4]f64{ 1, 0.86, 0.66, 0.4 }, 0..) |part, k| {
        const wide = ([4]f64{ 14, 11, 7.5, 4 })[k];
        const tone = ([4]Color{ accent[0], accent[1], .sky, .snow })[k];
        const waver: f64 = if (how.t % 2 == 0) 1 else 0.88;
        const tail = [2]f64{ at[0] - long * part * waver, at[1] - 1 };
        cyborg_ink.bar(to.way, at, tail, wide, 0.8, &.{tone});
    }
    if (rings == 1) for (0..5) |k| {
        const back = 9 + cyborg_ink.wrap(float(how.t) * 3 + float(k) * 7, 26);
        if (back > how.far) continue;
        const y = at[1] + flotsam.jitter(k, 5) * 8;
        const tone: Color = if (k % 2 == 0) .snow else .sky;
        cyborg_ink.line(to.way, at[0] - back - 5, y, at[0] - back, y, &.{tone});
    };
    for (0..rings) |j| {
        const k = rings - 1 - j;
        const lane = if (to.ahead[1] == 0) lanes[k] else lanes_beside[k];
        const along = @max(at[0] + lane[0] * opened, at[0] - how.far + 4);
        const across = at[1] + lane[1] * opened;
        const drag = @min(9, speed);
        for ([2]f64{ -4, 4 }) |y| {
            const from = [2]f64{ along - 5 - drag, across + y };
            cyborg_ink.line(to.way, from[0], from[1], along - 4, from[1], &.{accent[1]});
        }
        const on = to.upright(at, .{ along, across });
        hoops.hoop(to.pen, on, hoop_of(rings, k, how.t), to.under);
        if (rings == 3 and (how.t / 2 + k) % 2 == 0) {
            flotsam.bolt(to.pen, at, on, how.t / 2 + k * 7, 3, &.{ .snow, .pink });
        }
    }
    hung.ball(to.pen, at, .{ .rings = rings, .t = how.t, .floor = to.floor });
    const press = @min(1.1, speed / 7);
    var a: f64 = -press;
    while (a <= press) : (a += 0.1) {
        to.way.put(at[0] + trig.cos(a) * 9.5, at[1] + trig.sin(a) * 9.5, .snow);
    }
    if (rings == 3) hung.crawling(to.pen, at, radius + 2, how.t, to.floor);
}

pub const In = struct {
    at: [2]f64,
    rings: usize,
    /// rings slammed shut so far, frames since the last one or the touch, and to the next or the
    /// burst
    step: usize,
    age: usize,
    left: usize,
    t: usize,
};

const on_edge = -1.35;
/// frames a ring stays shut round it before it breaks
pub const whole = 2;

fn shut_ring(how: In) ?hoops.Hoop {
    if (how.step == 0 or how.age >= whole) return null;
    var out = hoop_of(how.rings, how.step - 1, how.t);
    out.lean = on_edge;
    out.toothed = true;
    out.bites = 3;
    out.hot = how.age == 0;
    out.r = if (how.age == 0) 10 else 9;
    return out;
}

/// in the foe, the half of a shut ring that lies behind it
pub fn hammered_behind(to: anytype, how: In) void {
    if (shut_ring(how)) |one| hoops.hoop(to.way, how.at, one, to.under);
}

/// in the foe: a ring at a time comes down on it like jaws, presses it smaller, deeper, hotter
pub fn hammered(to: anytype, how: In) void {
    const pen = to.pen;
    const at = how.at;
    const step = how.step;
    const rings = how.rings;
    const accent = hung.accents[rings - 1];
    const last = step == rings;
    const glows: usize = if (last) 2 else 1;
    const swell: f64 = if (last) @max(0, 5 - float(how.left)) * 1.2 else 0;
    const r = radius - float(step) * 0.9 + swell;
    if (rings == 2 and step > 0) {
        hung.flames(pen, at, r, how.t, to.back, 0.5 + float(step) * 0.3, to.floor);
    }
    if (swell > 0) for (0..7) |k| {
        const aim = 95 + float(k) * 32;
        const reach = r + 3 + swell * (if (k % 2 == 0) @as(f64, 1.4) else 0.7);
        const tip = cyborg_ink.polar(at, aim, reach);
        cyborg_ink.bar(to.way, at, tip, 5, 0.8, &.{accent[1 + k % 2]});
    };
    hung.ball(pen, at, .{
        .r = r,
        .wide = if (how.age < 2) hung.squeezed(to, 0.78) else 1,
        .heat = if (step == 0) 0 else glows,
        .rings = rings,
        .t = how.t,
        .floor = to.floor,
    });
    if (rings == 3 and step > 0) hung.crawling(pen, at, r + 2, how.t, to.floor);
    if (shut_ring(how)) |one| {
        var near = one;
        near.near = true;
        hoops.hoop(to.way, at, near, to.under);
    }
    if (step == 0 and how.age < 2) {
        cyborg_ink.star(to.way, at[0] + radius, at[1], 6, 13, &.{ .snow, accent[2] });
    }
    if (step > 0) driven(to, how, accent);
    for (step..rings) |k| waiting(to, how, k, accent);
}

/// what a blow throws back, and what it presses out of the foe behind
fn driven(to: anytype, how: In, accent: [4]Color) void {
    const at = how.at;
    const from_ring = [2]f64{ at[0] - 9 * to.ahead[0], at[1] - 9 * to.ahead[1] };
    cyborg_ink.sparks(to.pen, from_ring, how.age, how.step * 5 + 2, .{
        .n = 6,
        .aim = to.back - 35,
        .fan = 65,
        .speed = 4,
        .life = 7,
        .colors = &.{ .snow, accent[2], accent[1], accent[0] },
        .ground = to.floor,
    });
    if (how.age < 5) for (0..3) |k| {
        const lean = -38 + float(k) * 26;
        const from = cyborg_ink.polar(.{ at[0] + 24, at[1] }, lean, 4 + float(how.age) * 2.6);
        const tip = cyborg_ink.polar(from, lean, 7 - float(how.age));
        const hot: Color = if (how.age < 2) .snow else accent[2];
        cyborg_ink.line(to.way, from[0], from[1], tip[0], tip[1], &.{ hot, accent[1] });
    };
}

/// ring k still to come: high over the foe, the next one swings down on it
fn waiting(to: anytype, how: In, k: usize, accent: [4]Color) void {
    const at = how.at;
    var one = hoop_of(how.rings, k, how.t);
    const was = if (how.step == 0) lane_of(to, k) else wait_of(to, k + 1 - how.step);
    const now = cyborg_ink.mix(was, wait_of(to, k - how.step), @min(1, float(how.age + 1) / 5));
    const hold = [2]f64{ at[0] + now[0], at[1] + now[1] };
    if (k > how.step or how.left > 3) return hoops.hoop(to.pen, hold, one, to.under);
    const u = 1 - (float(how.left) - 1) / 3;
    one.lean = on_edge;
    one.r = 11;
    // from over the foe back behind the sphere and along its way onto it
    const from = to.along(at, hold);
    const pull = [2]f64{ at[0] - 26, at[1] - 9 };
    const on = cyborg_ink.bend(from, pull, .{ at[0] - 5, at[1] }, u * u);
    for ([3]f64{ -7, 0, 7 }) |y| {
        const line = [2]f64{ on[1] + y - 2, on[1] + y };
        cyborg_ink.line(to.way, on[0] - 13, line[0], on[0] - 4, line[1], &.{accent[2]});
    }
    hoops.hoop(to.way, on, one, to.under);
}

/// the rut its foe is driven along, from where it was met; `over`: 0 to 1 it closes again
pub fn furrow(on: anytype, from: f64, to: f64, line: f64, over: f64) void {
    const pen = cyborg_ink.in_light(on, &.{});
    var x = from;
    while (x < to) : (x += 1) {
        const seed: usize = @intFromFloat(@abs(x));
        if (noise(seed / 2, 8) + 0.3 < over) continue;
        pen.put(x, line, .wine);
        pen.put(x, line + 1, if (noise(seed, 3) > 0.4) .rust else .wine);
    }
}

/// what each step leaves under a big foe driven back: its heel's rut, earth pushed up behind it
pub fn heel(to: anytype, at: [2]f64, age: usize, seed: usize) void {
    if (age > 40) return;
    const pen = cyborg_ink.in_light(to.way, &.{});
    for (0..5) |k| {
        if (noise(k, seed) * 30 < float(age) - 10) continue;
        const x = at[0] + 3 + float(k);
        pen.put(x, at[1] + 1, if (k == 4) .rust else .wine);
        if (k > 2) pen.put(x, at[1], .rust);
    }
    const pushed = to.upright(at, .{ at[0] + 10, at[1] });
    cyborg_ink.puff(to.pen, pushed[0], pushed[1] - 2, 2.6, age, 12, seed + 3, pushed[1] + 1);
    cyborg_ink.clods(to.pen, .{ pushed[0] - 1, pushed[1] }, age, seed * 5 + 1, .{
        .n = 4,
        .up = 2.2,
        .lean = 1.2,
        .out = 1,
        .ground = pushed[1],
    });
}
