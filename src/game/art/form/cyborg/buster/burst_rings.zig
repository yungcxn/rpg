//! the end of the buster's heavy: the sphere bursts, its rings fly out as blades, fire or lightning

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

const Blade = struct { lean: f64, size: f64 };
const blades = [3][]const Blade{
    &.{ .{ .lean = -3, .size = 4.2 }, .{ .lean = 232, .size = 4.2 } },
    &.{
        .{ .lean = -3, .size = 4.6 },  .{ .lean = -36, .size = 4.6 },
        .{ .lean = 214, .size = 4.6 }, .{ .lean = 246, .size = 4.6 },
    },
    &.{ .{ .lean = -8, .size = 6.6 }, .{ .lean = 278, .size = 3.4 }, .{ .lean = 207, .size = 5 } },
};

/// `foes`: the middles of those beside it, three rings' lightning finds them
pub fn burst(
    to: anytype,
    at: [2]f64,
    age: usize,
    rings: usize,
    foes: []const [2]f64,
) void {
    const pen = to.pen;
    const accent = hung.accents[rings - 1];
    const colors = [_]Color{ .snow, accent[2], accent[1], accent[0] };
    const size = 19 + float(rings) * 2;
    if (age < 8) cyborg_ink.burst(pen, at, age, rings * 5 + 4, size, &colors);
    switch (rings) {
        1 => splinters(pen, at, age, to.floor),
        2 => embers(pen, at, age, to.floor),
        else => tree(pen, at, age, foes, to.floor),
    }
    flotsam.clods(pen, .{ at[0] + 4, to.floor - 1 }, age, .{
        .count = 5 + rings,
        .speed = 3.2,
        .seed = 3,
        .floor = to.floor,
    });
    if (age > 2) for (0..2) |k| {
        const side: f64 = if (k == 0) -1 else 1;
        const x = at[0] + side * (8 + float(age) * 0.7);
        cyborg_ink.puff(pen, x, to.floor - 2, 3, age - 3, 16, k + 5, to.floor + 1);
    };
    for (blades[rings - 1], 0..) |one, k| hoops.blade(to.way, at, .{
        .lean = one.lean,
        .size = one.size,
        .age = age -| k / 2,
        .ramp = accent,
    }, to.under);
}

/// a sphere without a ring: on a foe it bursts like a drop, at its way's end it only runs out
pub fn bare(to: anytype, at: [2]f64, age: usize, met: bool) void {
    const ramp = hung.accents[0];
    const colors = [_]Color{ .snow, ramp[2], ramp[1], ramp[0] };
    const size: f64 = if (met) 15 else 9;
    if (age < 7) cyborg_ink.burst(to.pen, at, age, 4, size, &colors);
    cyborg_ink.sparks(to.pen, at, age, 9, .{
        .n = if (met) 9 else 5,
        .aim = to.back,
        .fan = 80,
        .speed = 3.4,
        .life = 9,
        .colors = &colors,
        .ground = to.floor,
    });
}

/// the scorched dish under it
pub fn dish(on: anytype, x: f64, floor: f64, age: usize, light: Color) void {
    const pen = cyborg_ink.in_light(on, if (age < 8) &.{light} else &.{});
    var d: f64 = -13;
    while (d <= 13) : (d += 1) {
        const w = 1 - @abs(d) / 13;
        const seed: usize = @intFromFloat(d + 13);
        if (noise(seed, 7) + w * 0.7 < float(age) / 30) continue;
        pen.put(x + d, floor, if (age < 8 and w > 0.35) light else .wine);
        if (w > 0.35) pen.put(x + d, floor + 1, .wine);
    }
}

/// one ring: clean steel light, long splinters
fn splinters(pen: anytype, at: [2]f64, age: usize, floor: f64) void {
    if (age >= 12) return;
    const go = ease.out(.cubic, float(age + 1) / 12);
    for (0..9) |k| {
        const aim = 150 + float(k) * 30;
        const from = cyborg_ink.polar(at, aim, 10 + go * (20 + 14 * noise(k, 9)));
        const long = (if (k % 3 == 0) @as(f64, 10) else 6) * (1 - go * 0.7);
        const tip = cyborg_ink.polar(from, aim, long);
        if (tip[1] >= floor) continue;
        const tone: Color = if (age < 6) .snow else .sky;
        cyborg_ink.line(pen, from[0], from[1], tip[0], tip[1], &.{ tone, .blue });
    }
}

/// two rings: burning crumbs on arcs, each with its tail, small fires where they come down
fn embers(pen: anytype, at: [2]f64, age: usize, floor: f64) void {
    if (age > 38) return;
    for (0..9) |k| {
        const angle = -2.8 + 2.5 * noise(k, 21);
        const speed = 2.6 + 2.6 * noise(3, k);
        const go = flotsam.flung(at, angle, speed, 0.26, age, floor);
        if (go.lies) {
            if (age > 22 + k * 2) continue;
            const x = go.at[0];
            const tall = 2 + 3 * noise(k, age / 2);
            cyborg_ink.bar(pen, .{ x, floor }, .{ x + 0.5, floor - tall }, 3, 0.8, &.{.red});
            pen.put(x, floor - 1, .sand);
            pen.put(x, floor, .orange);
            continue;
        }
        const was = flotsam.trailed(at, angle, speed, 0.26, age, floor);
        cyborg_ink.bar(pen, go.at, was.at, 2.6, 0.8, &.{ .orange, .red });
        pen.put(go.at[0], go.at[1], .snow);
    }
    if (age > 1) for (0..3) |k| {
        curl(pen, .{ at[0] - 11 + float(k) * 6, floor - 3 }, age - 2, k);
    };
}

/// a strand of dark red smoke out of the hole: it climbs, bends over, thins from below
fn curl(on: anytype, from: [2]f64, age: usize, k: usize) void {
    const pen = cyborg_ink.in_light(on, &.{});
    const life: f64 = 11;
    const high = 17 + 5 * noise(k, 61);
    const head = float(age) / life * 1.5;
    for ([2]Color{ .wine, .rust }, 0..) |tone, pass| {
        var u: f64 = @max(0, head - 0.5);
        while (u < @min(1, head)) : (u += 0.03) {
            const wide = (1.2 + 2 * u) * (1.1 - float(age) / life);
            const sway = trig.sin(u * 5 + float(k) * 2 + float(age) * 0.12);
            const x = from[0] + sway * (1 + 3 * u);
            const lit = float(pass);
            const y = from[1] - u * high - lit * 0.7;
            cyborg_ink.disc(pen, x - lit * 0.7, y, wide - lit, tone, 1);
        }
    }
}

/// three rings: a tree of lightning out of the ground, its boughs reach every foe
fn tree(pen: anytype, at: [2]f64, age: usize, foes: []const [2]f64, floor: f64) void {
    if (age > 1 and age < 10) for (0..3) |k| {
        const aim = 270 + (float(k) - 1) * 34;
        const tall: f64 = if (k == 1) 50 else 38;
        const eaten = float(age -| 5) / 5;
        const bright: []const Color = if (age < 6) &.{ .snow, .peach } else &.{ .pink, .purple };
        const root = cyborg_ink.polar(at, aim, tall * eaten);
        flotsam.bolt(pen, root, cyborg_ink.polar(at, aim, tall), k + age / 2, 5, bright);
    };
    if (age > 2 and age < 9) for (foes, 0..) |foe, index| {
        const bright: []const Color = if (age < 6) &.{ .snow, .pink } else &.{ .pink, .purple };
        flotsam.bolt(pen, at, foe, index * 14 + age / 2, 6, bright);
        flotsam.crackle(pen, foe, age, 2, &.{ .snow, .pink });
    };
    if (age > 5 and age < 26) for (0..5) |k| {
        const go = ease.out(.cubic, @min(1, float(age - 2) / 16));
        const far = 5 + go * (8 + 13 * noise(k, 15));
        const on = cyborg_ink.polar(at, -180 * noise(k, 14), far);
        const spent = 0.3 + float(age) / 34 + 0.2 * noise(k, 2);
        const up = float(age) * 0.3;
        const r = 2.4 + 2 * noise(k, 16);
        flotsam.puff(pen, .{ on[0], on[1] - up }, r, spent, .{ .pink, .purple, .navy }, floor);
    };
    if (age >= 26) return;
    const count: usize = if (age < 14) 2 else 1;
    flotsam.crackle(pen, .{ at[0] + 4, floor - 5 }, age, count, &.{ .peach, .purple });
}
