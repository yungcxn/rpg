//! a blow on the open cloth: kept, its light runs out over the front; or only stopped

const std = @import("std");
const ease = @import("engine:ease.zig");
const cyborg_ink = @import("../ink.zig");
const Scratch = @import("../Scratch.zig");
const cloth = @import("cloth.zig");
const umbrella_glow = @import("glow.zig");

const float = cyborg_ink.float;
const bar = cyborg_ink.bar;
const polar = cyborg_ink.polar;

const no_floor = std.math.inf(f64);

pub const Blow = struct {
    // his feet
    feet: [2]f64,
    // the way he holds it, one of the four, and its angle
    along: [2]f64,
    heading: f64,
    age: usize,
    seed: usize,
    size: f64,
    level: usize,
};

const ring_frames = 9;

/// taut: the blow is swallowed at `spot`, a crescent runs out, its light stays on the cloth
pub fn kept(pen: anytype, scratch: *Scratch, spot: [2]f64, how: Blow) void {
    if (how.age < ring_frames) ring(pen, scratch, spot, how);
    if (how.age < 4) umbrella_glow.pop(pen, scratch, spot, how.age, .{
        .ground = how.feet[1],
        .seed = how.seed,
        .size = how.size,
        .colors = &cloth.dew,
        .level = how.level,
    });
    for ([2]f64{ -100, 112 }) |aim| cyborg_ink.sparks(pen, spot, how.age, how.seed, .{
        .ground = how.feet[1],
        .n = 4,
        .aim = how.heading + aim,
        .fan = 30,
        .speed = 5,
        .colors = &cloth.dew,
    });
}

fn ring(pen: anytype, scratch: *Scratch, at: [2]f64, how: Blow) void {
    const now = how.age;
    const u = ease.out(.cubic, float(now + 1) / ring_frames);
    const r = how.size + 13 * u;
    const middle = [2]f64{ at[0] - 7 * how.along[0], at[1] - 7 * how.along[1] };
    var a: f64 = -74;
    while (a <= 74) : (a += 2) {
        const horn = 1 - @abs(a) / 76;
        const thick = 3.6 * horn * (1 - u) + 0.6;
        const worn = float(now -| 4) * 0.2;
        if (cyborg_ink.noise(@intFromFloat(a + 80), now / 2) < worn) continue;
        const outer = polar(middle, how.heading + a, r);
        const inner = polar(middle, how.heading + a, r - thick);
        bar(scratch, inner, outer, 1, 1, &.{ .snow, .sky });
    }
    scratch.lay(pen, .blue, no_floor);
}

/// slack: his heels plough back, earth flies from them; apart from `stopped`, it lies behind him
pub fn ploughed(pen: anytype, how: Blow) void {
    const now = float(how.age);
    const heel = behind(how, 3);
    cyborg_ink.clods(pen, heel, how.age, how.seed, .{
        .ground = @max(heel[1], how.feet[1]),
        .n = 6,
        .up = 2,
        .out = 1,
        .lean = -1.3 * how.along[0],
        .grass = true,
        .rest = 8,
    });
    // seen from the front or from behind each heel has its own furrow
    const apart: f64 = if (how.along[0] == 0) 7 + now * 0.5 else 0;
    for (0..3) |k| {
        const at = behind(how, 3 + float(k) * 4 + now * 0.5);
        const x = at[0] + if (k == 1) apart else -apart;
        const floor = at[1] + 1;
        cyborg_ink.puff(pen, x, at[1] - 2, 3, how.age + k, 16, how.seed + k, floor);
    }
}

/// slack: no light, the blow splinters on the cloth and costs him sweat
pub fn stopped(pen: anytype, scratch: *Scratch, spot: [2]f64, how: Blow) void {
    const now = float(how.age);
    if (how.age < 5) for ([_]f64{ -62, -20, 24, 60 }) |aim| {
        const a = polar(spot, how.heading + aim, 3 + now * 2);
        const b = polar(spot, how.heading + aim, 3 + how.size * 0.5 + now * 2);
        bar(scratch, a, b, 1.6, 0.6, &.{ .peach, .rust });
    };
    scratch.lay(pen, .wine, no_floor);
    if (how.age >= 12) return;
    const back: f64 = if (how.along[0] < 0) 1 else -1;
    for (0..2) |k| {
        const x = @round(how.feet[0] + back * (6 + now * (0.7 + 0.5 * float(k))));
        const y = @round(how.feet[1] - 17 - (1.7 - 0.6 * float(k)) * now + 0.16 * now * now);
        cyborg_ink.disc(pen, x, y, 1.6, .navy, 1);
        pen.put(x, y, .snow);
        pen.put(x, y + 1, .sky);
    }
}

fn behind(how: Blow, far: f64) [2]f64 {
    return .{ how.feet[0] - far * how.along[0], how.feet[1] - far * how.along[1] };
}
