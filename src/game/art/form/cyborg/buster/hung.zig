//! the buster's heavy before the blow: a sphere hung in the air, a jaw closing, its rings on

const std = @import("std");
const palette = @import("palette");
const ease = @import("engine:ease.zig");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const hoops = @import("hoops.zig");
const flotsam = @import("flotsam.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const noise = cyborg_ink.noise;
const tau = std.math.tau;

pub const radius = 7;
const water = [4]Color{ .navy, .blue, .sky, .snow };
/// the light of a sphere by its rings, one, two, three: it stays blue, its edge, trail, sparks
/// and blades take this one
pub const accents = [3][4]Color{
    water,
    .{ .wine, .red, .orange, .snow },
    .{ .purple, .pink, .peach, .snow },
};

/// frames his fist stays in it with every press
pub const stopped = 2;
/// frames a press is seen to run out
const shock_seen = 9;

pub fn accent_of(rings: usize) [4]Color {
    return accents[@max(1, rings) - 1];
}

pub const Ball = struct {
    r: f64 = radius,
    /// across, against its height: under 1 it is pressed flat
    wide: f64 = 1,
    /// 0 blue, 1 its rings' light, 2 white
    heat: usize = 0,
    rings: usize,
    t: usize,
    floor: f64,
};

/// a big ball of light: dark rim, bands that turn, a white heart
pub fn ball(pen: anytype, on: [2]f64, how: Ball) void {
    const at = [2]f64{ @round(on[0]), @round(on[1]) };
    const r = how.r;
    const wide = how.wide;
    const accent = accent_of(how.rings);
    const ramp = if (how.heat == 0) water else accent;
    const turn = float(how.t) * 0.24;
    var dy = -@ceil(r) - 2;
    while (dy <= r + 2) : (dy += 1) {
        if (at[1] + dy > how.floor + 1) break;
        var dx = -@ceil(r * wide) - 2;
        while (dx <= r * wide + 2) : (dx += 1) {
            const nx = dx / (r * wide);
            const ny = dy * wide / r;
            const d = trig.hypot(nx, ny);
            if (d > 1 + 1.2 / r) continue;
            if (d > 1) {
                pen.put(at[0] + dx, at[1] + dy, .ink);
                continue;
            }
            const nz = @sqrt(@max(0, 1 - d * d));
            const around = trig.atan2(nx, nz + 0.2) + turn;
            const band = trig.sin(around * 2 + ny * 4 + trig.sin(ny * 5 + turn) * 0.8);
            const lit = nz * 1.5 - ny * 0.9 - nx * 0.5 + band * 0.55 + float(how.heat) * 0.7;
            const rim = d > 1 - 1.4 / r and ny > -0.2;
            const shade: usize = @intFromFloat(std.math.clamp(@round(lit + 0.3), 0, 3));
            const tone = if (rim) accent[@min(2, 1 + how.heat)] else ramp[shade];
            pen.put(at[0] + dx, at[1] + dy, tone);
        }
    }
    const beat: f64 = if (how.t % 4 < 2) 0.6 else 0;
    const heart = r * 0.3 + beat + float(how.heat) * 0.6;
    cyborg_ink.disc(pen, at[0] + 0.5, at[1] - 0.5, heart, .snow, 1);
}

pub const Girdle = struct {
    rings: usize,
    /// the weapon's level: from the second on the edge of a ring burns
    level: usize,
    /// frames since the newest ring went on
    fresh: usize = 9,
    r: f64 = radius,
    t: usize,
    floor: f64,
};

/// the rings round it, brass, each turning its own way
pub fn girdle(pen: anytype, at: [2]f64, how: Girdle, side: flotsam.Side) void {
    const accent = accents[how.level - 1];
    for (0..how.rings) |k| {
        const newest = k + 1 == how.rings and how.fresh < 4;
        const brass = cyborg_ink.in_light(pen, if (newest) &.{.snow} else &.{});
        const one: flotsam.Ring = .{
            .r = how.r + 4.4 + float(k) * 3.4,
            .turn = float(how.t) * ([3]f64{ 0.17, -0.13, 0.1 })[k],
            .tilt = ([3]f64{ 0.5, -0.7, 0.9 })[k],
            .thick = 2,
            .lit = if (newest) .{ .snow, .snow } else .{ .sand, .orange },
            .dark = .{ .rust, .wine },
        };
        if (side == .front) for ([2]f64{ 1, -2 }) |off| {
            var edge = one;
            edge.r = one.r + off;
            edge.thick = 1;
            const light = if (how.level > 1 and off < 0) accent[1] else Color.ink;
            edge.lit = .{ light, light };
            flotsam.ring(pen, at, edge, side);
        };
        flotsam.ring(brass, at, one, side);
        // from the second ring on it has teeth
        if (k > 0) for (0..6) |j| {
            const a = one.turn * 1.6 + float(j) * tau / 6;
            if ((trig.sin(a + one.turn) > 0) != (side == .front)) continue;
            const cos = trig.cos(a);
            const sin = trig.sin(a);
            const root = [2]f64{
                at[0] + cos * one.r * 0.86,
                at[1] + sin * one.r * trig.cos(one.tilt),
            };
            const point = [2]f64{ root[0] + cos * 3.6, root[1] + sin * 3.6 };
            if (point[1] > how.floor + 1) continue;
            cyborg_ink.bar(brass, root, point, 3.6, 1.4, &.{.ink});
            cyborg_ink.bar(brass, root, point, 1.8, 0.6, &.{if (newest) .snow else .sand});
        };
    }
}

pub const Look = struct {
    at: [2]f64,
    t: usize,
    /// the weapon's level, so many rings it can wear, and those on it
    level: usize,
    rings: usize,
    /// frames since it was born, since the last ring went on
    age: usize,
    fresh: usize,
    /// the jaw that closes on it now
    jaw: ?Closing = null,

    pub const Closing = struct {
        nth: usize,
        /// 0 as it opens, 1 as it touches, over 1 late
        ripe: f64,
        locked: ?usize = null,
        birth: f64,
    };

    // hammered flat while the blow is held, then it bulges past its new size and settles
    fn swollen(hung: Look) f64 {
        const rings = hung.rings;
        const own = full(rings, hung.level);
        if (rings == 0) {
            return 1.4 + (own - 1.4) * ease.out(.cubic, @min(1, float(hung.age + 1) / 9));
        }
        const since_press = float(hung.fresh);
        const bulge = if (hung.fresh < bulges.len)
            trig.sin(since_press * 0.9) * 1.4 * bulges[hung.fresh]
        else
            0;
        const was = full(rings - 1, hung.level);
        return was + (own - was) * ease.out(.cubic, @min(1, since_press / 3)) + bulge;
    }
};

/// how big it is with so many rings on: each press swells it, the last to its full size
pub fn full(rings: usize, level: usize) f64 {
    return if (rings == level) radius else 4.6 + 0.9 * float(rings);
}

const bulges = blk: {
    var out: [9]f64 = undefined;
    for (&out, 0..) |*share, age| share.* = @exp(-@as(f64, @floatFromInt(age)) / 4);
    break :blk out;
};

/// it hangs before him: what is behind it, or it and what is before it
pub fn hanging(to: anytype, hung: Look, side: flotsam.Side) void {
    const pen = to.pen;
    const at = hung.at;
    const rings = hung.rings;
    const accent = accent_of(rings);
    const r = hung.swollen();
    const fresh = if (rings == 0) 99 else hung.fresh;
    const worn: Girdle = .{
        .rings = rings,
        .level = hung.level,
        .fresh = fresh,
        .r = r,
        .t = hung.t,
        .floor = to.floor,
    };
    if (side == .back) {
        closing(to, hung, r, side);
        girdle(pen, at, worn, side);
        if (rings == 3) lifted(pen, at, hung.t, to.floor, side);
        // as he faces us the shock too runs out behind him
        const shocks = to.ahead[1] > 0 and fresh >= stopped and fresh < shock_seen;
        if (shocks) torn_bows(pen, at, r, fresh - stopped, accent, rings);
        return;
    }
    if (rings == 2) flames(pen, at, r, hung.t, 270, 0.5, to.floor);
    const pressed = fresh < stopped;
    const bitten = if (hung.jaw) |now| now.locked else null;
    ball(pen, at, .{
        .r = r,
        .wide = if (pressed) squeezed(to, 0.74) else 1,
        .heat = if (bitten) |frames|
            @as(usize, if (frames < bite_flash) 2 else 1)
        else
            @as(usize, @intFromBool(fresh < 5)) + @intFromBool(pressed),
        .rings = rings,
        .t = hung.t,
        .floor = to.floor,
    });
    girdle(pen, at, worn, side);
    if (rings == 3) {
        lifted(pen, at, hung.t, to.floor, side);
        crawling(pen, at, r + 2, hung.t, to.floor);
    }
    closing(to, hung, r, side);
    if (bitten) |frames| snapped_in(pen, at, r, frames);
    if (fresh < shock_seen) pressed_on(to, at, r, fresh, accent, rings);
}

/// flat against a blow along the way it goes
pub fn squeezed(to: anytype, wide: f64) f64 {
    return if (to.ahead[0] != 0) wide else 1 / wide;
}

const widest = 27;

/// px the jaw stands off the sphere's middle, over the rings it wears
fn stands_off(hung: Look, r: f64, ripe: f64) f64 {
    const home = r + 3 + 3.4 * float(hung.rings);
    return home + (widest - home) * (1 - ripe);
}

/// where the claws of a jaw stood that broke at `ripe` of its way
pub fn broken_at(rings: usize, ripe: f64) f64 {
    const home = 13 + 3.4 * float(rings -| 2);
    return home + (widest - home) * (1 - @min(1, ripe));
}

/// the sign of the press: a jaw of light that closes evenly and turns; as it touches, its four
/// claws stand on the sphere and lock
fn closing(to: anytype, hung: Look, r: f64, side: flotsam.Side) void {
    const now = hung.jaw orelse return;
    const wide = stands_off(hung, r, now.ripe);
    // as he faces us it closes behind him: never over his face
    const over = wide < 19 and to.ahead[1] <= 0;
    if (over != (side == .front)) return;
    hoops.jaw(to.pen, hung.at, .{
        .r = @max(3, wide),
        .turn = std.math.pi / 4.0 + (1 - now.ripe) * 1.7,
        .birth = now.birth,
        .ripe = now.ripe,
        .ramp = accents[now.nth],
        .locked = now.locked,
    });
}

/// frames it stands white as the claws bite
const bite_flash = 3;

/// the bite: a ring of light falls in on it, as fast as the jaw was slow
fn snapped_in(pen: anytype, at: [2]f64, r: f64, frames: usize) void {
    if (frames >= bite_flash) return;
    const far = r + 11 - 4 * float(frames);
    const wide = 1.4 - 0.7 * float(frames);
    var d: f64 = 0;
    while (d <= @max(0, wide)) : (d += 0.7) {
        const steps: usize = @intFromFloat((far + d) * 7);
        for (0..steps) |s| {
            const a = float(s) / float(steps) * tau;
            pen.put(at[0] + trig.cos(a) * (far + d), at[1] + trig.sin(a) * (far + d), .snow);
        }
    }
}

/// a press in time: white, claws home, the blow runs out through air and grass
fn pressed_on(to: anytype, at: [2]f64, r: f64, age: usize, ramp: [4]Color, rings: usize) void {
    const pen = to.pen;
    if (age < stopped) {
        const long = 9 + float(rings) * 2 + float(age) * 2;
        for (0..4) |k| {
            const aim = 45 + float(k) * 90;
            const root = cyborg_ink.polar(at, aim, r + 1);
            const tip = cyborg_ink.polar(at, aim, r + long);
            cyborg_ink.bar(pen, root, tip, 6, 1, &.{ramp[0]});
            cyborg_ink.bar(pen, root, tip, 4, 0.8, &.{ramp[2]});
            cyborg_ink.bar(pen, root, cyborg_ink.mix(root, tip, 0.8), 2, 0.6, &.{.snow});
        }
        cyborg_ink.star(to.way, at[0] - r, at[1], 5, 11, &.{ .snow, ramp[2] });
    } else if (to.ahead[1] <= 0) torn_bows(pen, at, r, age - stopped, ramp, rings);
    cyborg_ink.sparks(pen, .{ at[0] + 3 * to.ahead[0], at[1] + 3 * to.ahead[1] }, age, rings * 7, .{
        .n = 5 + rings * 2,
        .aim = to.fore,
        .fan = 70,
        .speed = 3.4,
        .life = 8,
        .colors = &.{ .snow, ramp[2], ramp[1], ramp[0] },
        .ground = to.floor,
    });
    // the grass under it lies flat and springs up again
    const flat = 8 + ease.out(.cubic, @min(1, float(age + 1) / 5)) * 12;
    const lit = cyborg_ink.in_light(pen, if (age < 3) &.{ramp[2]} else &.{});
    for (0..9) |k| {
        const side = float(k) - 4;
        if (noise(k, rings) * 9 < float(age) - 2) continue;
        const x = at[0] + side / 4 * flat;
        const lean: f64 = if (side < 0) -3 else 3;
        const tone: Color = if (age < 3) ramp[2] else .rust;
        cyborg_ink.line(lit, x, to.floor + 1, x + lean, to.floor, &.{tone});
    }
    flotsam.clods(pen, .{ at[0], to.floor - 1 }, age, .{
        .count = rings + 3,
        .speed = 1.8,
        .seed = 3,
        .floor = to.floor,
    });
}

/// the shock: three torn bows, thin at their ends, going out and breaking up
fn torn_bows(pen: anytype, at: [2]f64, r: f64, age: usize, ramp: [4]Color, rings: usize) void {
    const go = float(age);
    const far = r + 6 + ease.out(.cubic, @min(1, (go + 1) / 6)) * (12 + float(rings) * 2);
    for (0..3) |k| {
        const middle = float(k) * tau / 3 - 0.5 + float(rings);
        var a: f64 = -0.62;
        while (a <= 0.62) : (a += 0.03) {
            const fat = (1 - @abs(a) / 0.62) * (3.4 - go * 0.5);
            const aim = std.math.radiansToDegrees(middle + a);
            var d: f64 = 0;
            while (d < fat) : (d += 0.7) {
                const on = cyborg_ink.polar(at, aim, far - d);
                const hot: Color = if (age < 3) .snow else ramp[2];
                pen.put(on[0], on[1], if (d < 0.7) ramp[1] else hot);
            }
        }
    }
}

/// two rings' own: tongues of fire torn off it, toward `away` degrees
pub fn flames(
    pen: anytype,
    at: [2]f64,
    r: f64,
    t: usize,
    away: f64,
    strength: f64,
    floor: f64,
) void {
    for (0..7) |k| {
        const side = float(k) - 3;
        const aim = away + side * 24;
        const wave = 0.55 + 0.45 * noise(k, t / 2);
        const long = (r * 0.7 + 7 * strength * (1 - @abs(side) / 5)) * wave;
        const root = cyborg_ink.polar(at, aim, r - 1);
        const lean = away + side * 9 + 14 * trig.sin(float(t + k * 2) * 0.8);
        const lick = cyborg_ink.polar(root, lean, long);
        if (lick[1] > floor + 1) continue;
        cyborg_ink.bar(pen, root, lick, 5, 1, &.{.wine});
        cyborg_ink.bar(pen, root, cyborg_ink.mix(root, lick, 0.85), 3.6, 0.8, &.{.red});
        cyborg_ink.bar(pen, root, cyborg_ink.mix(root, lick, 0.5), 2, 0.6, &.{.orange});
        const ember = cyborg_ink.wrap(float(t) * 1.3 + float(k) * 4.3, 14);
        const off = cyborg_ink.polar(lick, away + side * 7, ember);
        const tone: Color = if (ember < 7) .orange else .red;
        flotsam.sliver(pen, off, float(k) + ember * 0.4, 2.6, &.{ tone, .wine });
    }
}

/// three rings' own: current that crawls over it
pub fn crawling(pen: anytype, at: [2]f64, r: f64, t: usize, floor: f64) void {
    for (0..2) |k| {
        const a = noise(k, t / 2) * tau;
        const b = a + 0.9 + noise(t / 2, k);
        const from = [2]f64{ at[0] + trig.cos(a) * r, at[1] + trig.sin(a) * r };
        const to = [2]f64{ at[0] + trig.cos(b) * (r + 5), at[1] + trig.sin(b) * (r + 5) };
        if (@max(from[1], to[1]) > floor) continue;
        flotsam.bolt(pen, from, to, t / 2 + k * 5, 2.6, &.{ .snow, .pink });
    }
}

/// clods of the ground that rise round it
fn lifted(pen: anytype, at: [2]f64, t: usize, floor: f64, side: flotsam.Side) void {
    for (0..9) |k| {
        const climb = cyborg_ink.wrap(float(t) * 0.024 + float(k) / 9, 1);
        const a = float(t) * 0.17 + float(k) * 2.4;
        if ((trig.sin(a) > 0) != (side == .front)) continue;
        const x = at[0] + trig.cos(a) * (19 - climb * 6);
        const y = floor - climb * 34 + trig.sin(a) * 3;
        flotsam.clod(pen, .{ x, y }, k + t / 4, k % 3 == 0);
    }
}
