//! the vampire's Bloodslash as drawn, through a pen as ink.zig's fx (frames of two ticks)

// the flying sword, the great sword and its circle, the whirl of blades; a flight's time runs in
// frames too, halves between them. `way`: the unit way a move runs along on the screen

const std = @import("std");
const palette = @import("palette");
const vampire_ink = @import("ink.zig");
const trig = @import("trig.zig");

const float = vampire_ink.float;
const noise = vampire_ink.noise;
const tau = std.math.tau;

/// the sword's look: blade length and width, a saber's curve, a wavy edge, a serrated back,
/// the guard's half width and its ends, the grip's length, a burning core
pub const Blade = struct {
    length: f64,
    width: f64,
    curve: f64 = 0,
    wave: f64 = 0,
    teeth: bool = false,
    guard: f64,
    wings: bool = false,
    grip: f64,
    core: bool = false,
};

/// by level: 1 a curved fang with curled quillons; 2 a longsword with a serrated back and a
/// guard of thorns; 3 a wavy heartblade, a winged guard, a burning core
pub fn blade_of(level: u2) Blade {
    return switch (level) {
        0, 1 => .{ .length = 14, .width = 1.6, .curve = 1, .guard = 3, .grip = 4 },
        2 => .{ .length = 18, .width = 2, .teeth = true, .guard = 4, .grip = 5 },
        3 => .{
            .length = 22,
            .width = 2.4,
            .wave = 1,
            .guard = 5,
            .wings = true,
            .grip = 5,
            .core = true,
        },
    };
}

pub const great_blade: Blade = .{
    .length = 40,
    .width = 4.5,
    .wave = 0.6,
    .teeth = true,
    .guard = 9,
    .wings = true,
    .grip = 8,
};

/// a sword scaled whole: grip, guard, width and length together
pub fn scaled(b: Blade, size: f64) Blade {
    var out = b;
    out.length *= size;
    out.width = @max(0.8, b.width * size);
    out.guard *= size;
    out.grip = @max(1.5, b.grip * size);
    return out;
}

/// `d` along `dir` from `at`, `s` to its side
pub fn along(at: [2]f64, dir: [2]f64, d: f64, s: f64) [2]f64 {
    return .{ at[0] + dir[0] * d - dir[1] * s, at[1] + dir[1] * d + dir[0] * s };
}

fn put_keep(pen: anytype, p: [2]f64, color: palette.Color, keep: f64) void {
    if (keep < 1 and !pen.kept(p[0], p[1], keep)) return;
    pen.put(p[0], p[1], color);
}

/// a sword of blood, its hilt (the guard's middle) at `at`, the blade along `angle`: a grip
/// two px thick wrapped in ink, a ruby pommel, the guard by level, the blade lit pink on its
/// edge, wine on its back, a fuller or a snow core, a snow tip; `keep` thins it (ghosts)
pub fn sword(pen: anytype, at: [2]f64, angle: f64, b: Blade, t: usize, keep: f64) void {
    const dir = [2]f64{ trig.cos(angle), trig.sin(angle) };
    var d: f64 = -b.grip;
    while (d < 0) : (d += 0.5) {
        const band: palette.Color = if (d - @floor(d / 2) * 2 < 0.7) .ink else .wine;
        put_keep(pen, along(at, dir, d, -0.5), band, keep);
        put_keep(pen, along(at, dir, d, 0.5), .wine, keep);
    }
    const pommel = along(at, dir, -b.grip - 1, 0);
    put_keep(pen, pommel, .red, keep);
    put_keep(pen, .{ pommel[0] - dir[0], pommel[1] - dir[1] }, .wine, keep);
    put_keep(pen, .{ pommel[0] - dir[1] * 0.8, pommel[1] + dir[0] * 0.8 }, .red, keep);
    put_keep(pen, .{ pommel[0] + dir[1] * 0.8, pommel[1] - dir[0] * 0.8 }, .pink, keep);
    guard(pen, at, dir, b, keep);
    blade_px(pen, at, dir, b, t, keep);
    put_keep(pen, along(at, dir, b.length + 0.5, -b.curve * b.length * 0.18), .snow, keep);
    const fall = (t * 3) % 16;
    if (fall < 8 and keep >= 1) pen.put(at[0] + 1, at[1] + 2 + float(fall), .red);
}

fn guard(pen: anytype, at: [2]f64, dir: [2]f64, b: Blade, keep: f64) void {
    var g: f64 = -b.guard;
    while (g <= b.guard) : (g += 0.5) {
        const end = @abs(g) > b.guard - 1;
        const rise = if (b.wings) (g / b.guard) * (g / b.guard) * 3 else 0;
        put_keep(pen, along(at, dir, rise, g), if (end) .ink else .wine, keep);
        put_keep(pen, along(at, dir, rise + 0.6, g), if (end) .wine else .red, keep);
    }
    for ([_]f64{ -1, 1 }) |side| {
        const tip = side * b.guard;
        if (b.teeth) {
            put_keep(pen, along(at, dir, 1.5, tip), .ink, keep);
            put_keep(pen, along(at, dir, 2.5, tip), .snow, keep);
        } else if (b.wings) {
            put_keep(pen, along(at, dir, 4, tip * 1.1), .snow, keep);
        } else {
            put_keep(pen, along(at, dir, -1, tip), .ink, keep);
            put_keep(pen, along(at, dir, -1.5, tip * 0.8), .wine, keep);
        }
    }
}

fn blade_px(pen: anytype, at: [2]f64, dir: [2]f64, b: Blade, t: usize, keep: f64) void {
    const fuller: f64 = if (b.width > 3) 0.9 else 0.4;
    var d: f64 = 1;
    while (d <= b.length) : (d += 0.5) {
        const u = d / b.length;
        const half = b.width * (1 - u * u * u * 0.85);
        const bend = b.curve * u * u * b.length * 0.18 +
            b.wave * trig.sin(u * std.math.pi * 4) * 0.8;
        const glints = (t + @as(usize, @intFromFloat(d))) % 9 == 0;
        const lit: palette.Color = if (glints) .snow else .pink;
        const core: palette.Color = if (b.core) lit else .wine;
        var s: f64 = -half;
        while (s <= half) : (s += 0.5) {
            const middle = @abs(s) < fuller and u > 0.08 and u < 0.8;
            const inner: palette.Color = if (middle) core else .red;
            const body: palette.Color = if (s < -half + 0.6) .wine else inner;
            const color: palette.Color = if (s > half - 0.6) .pink else body;
            put_keep(pen, along(at, dir, d, s - bend), color, keep);
        }
        if (b.teeth and d - @floor(d / 3) * 3 < 0.5 and u < 0.85) {
            put_keep(pen, along(at, dir, d + 0.5, -half - 1 - bend), .wine, keep);
        }
    }
}

/// a key of a flight path: the frame, the hilt's spot
pub const Key = struct { t: f64, x: f64, y: f64 };

/// the living sword's swings, facing right, off his feet: from the shoulder a slash down across
/// the front, a curl up, a backhand, drawn back level, a thrust out to the reach's end, home
pub const swings_right = [_]Key{
    .{ .t = 0, .x = -10, .y = -22 },  .{ .t = 5, .x = -4, .y = -27 },
    .{ .t = 9, .x = 12, .y = -31 },   .{ .t = 12, .x = 30, .y = -18 },
    .{ .t = 15, .x = 44, .y = -8 },   .{ .t = 18, .x = 42, .y = -27 },
    .{ .t = 21, .x = 28, .y = -13 },  .{ .t = 24, .x = 10, .y = -19 },
    .{ .t = 27, .x = 46, .y = -16 },  .{ .t = 29, .x = 50, .y = -16 },
    .{ .t = 34, .x = 22, .y = -27 },  .{ .t = 39, .x = -10, .y = -22 },
    .{ .t = 56, .x = -10, .y = -22 },
};

// facing the viewer the same swings cross in front of him: over from his right down to his left,
// back again, the thrust straight at the viewer
const swings_down = [_]Key{
    .{ .t = 5, .x = -8, .y = -28 },   .{ .t = 9, .x = -26, .y = -10 },
    .{ .t = 12, .x = -12, .y = 20 },  .{ .t = 15, .x = 16, .y = 24 },
    .{ .t = 18, .x = 28, .y = 6 },    .{ .t = 21, .x = 6, .y = 26 },
    .{ .t = 24, .x = -14, .y = 8 },   .{ .t = 27, .x = 0, .y = 36 },
    .{ .t = 29, .x = 0, .y = 42 },    .{ .t = 34, .x = -14, .y = -6 },
    .{ .t = 39, .x = -10, .y = -24 },
};
const swings_up = [_]Key{
    .{ .t = 5, .x = 8, .y = -27 },    .{ .t = 9, .x = 26, .y = -18 },
    .{ .t = 12, .x = 12, .y = -44 },  .{ .t = 15, .x = -16, .y = -50 },
    .{ .t = 18, .x = -28, .y = -34 }, .{ .t = 21, .x = -6, .y = -52 },
    .{ .t = 24, .x = 14, .y = -36 },  .{ .t = 27, .x = 0, .y = -64 },
    .{ .t = 29, .x = 0, .y = -70 },   .{ .t = 34, .x = 14, .y = -34 },
    .{ .t = 39, .x = 10, .y = -24 },
};

/// the swings a tap flies out of those: over, then home; back, and with the thrust, then home
pub const Tap = enum { over, back, back_thrust };
pub const Side = enum { side, down, up };

fn tap_keys(comptime all: []const Key, comptime tap: Tap) []const Key {
    const from = if (all[0].t == 0) 1 else 0;
    const home = all[from + 9 ..][0..2].*;
    return switch (tap) {
        .over => all[from..][0..4] ++ &later(home, -13),
        .back => all[from + 3 ..][0..4] ++ &drawn_in(all[from + 6], home[1]),
        .back_thrust => all[from + 3 ..][0..8],
    };
}

// from the backhand's end straight on home, a little lifted on the way
fn drawn_in(comptime last: Key, comptime home: Key) [2]Key {
    const middle = [2]f64{ (last.x + home.x) / 2, (last.y + home.y) / 2 - 4 };
    return .{
        .{ .t = last.t + 5, .x = middle[0], .y = middle[1] },
        .{ .t = last.t + 10, .x = home.x, .y = home.y },
    };
}

fn later(comptime keys: [2]Key, comptime by: f64) [2]Key {
    var out = keys;
    for (&out) |*key| key.t += by;
    return out;
}

const flown = blk: {
    var out: std.EnumArray(Side, std.EnumArray(Tap, []const Key)) = .initUndefined();
    for (.{ &swings_right, &swings_down, &swings_up }, std.enums.values(Side)) |all, side| {
        for (std.enums.values(Tap)) |tap| out.getPtr(side).set(tap, tap_keys(all, tap));
    }
    break :blk out;
};

pub fn keys_of(side: Side, tap: Tap) []const Key {
    return flown.getPtrConst(side).get(tap);
}

/// a flight: its keys off `origin`; `off`: how far off them the sword was at frame `since` (it
/// came from its last swing), made good over the next frames
pub const Flight = struct {
    keys: []const Key,
    origin: [2]f64,
    off: [2]f64 = .{ 0, 0 },
    since: f64 = 0,

    const settle = 6;

    /// the hilt at frame `t`, on a smooth path through the keys (catmull-rom)
    pub fn at(self: Flight, t: f64) [2]f64 {
        const keys = self.keys;
        const p = if (t <= keys[0].t) self.spot(0) else p: {
            var i: usize = 0;
            while (i + 2 < keys.len and t > keys[i + 1].t) i += 1;
            break :p self.between(i, t);
        };
        const left = 1 - vampire_ink.ease_in_out((t - self.since) / settle);
        if (left <= 0) return p;
        return .{ p[0] + self.off[0] * left, p[1] + self.off[1] * left };
    }

    fn spot(self: Flight, i: usize) [2]f64 {
        return .{ self.origin[0] + self.keys[i].x, self.origin[1] + self.keys[i].y };
    }

    fn between(self: Flight, i: usize, t: f64) [2]f64 {
        const keys = self.keys;
        const from = self.spot(i);
        const to = self.spot(i + 1);
        const before = if (i > 0) self.spot(i - 1) else from;
        const after = if (i + 2 < keys.len) self.spot(i + 2) else to;
        const span = @max(0.001, keys[i + 1].t - keys[i].t);
        const u = std.math.clamp((t - keys[i].t) / span, 0, 1);
        const uu = u * u;
        const uuu = uu * u;
        var p: [2]f64 = undefined;
        for (&p, before, from, to, after) |*axis, p0, p1, p2, p3| {
            axis.* = 0.5 * (2 * p1 + (-p0 + p2) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * uu +
                (-p0 + 3 * p1 - 3 * p2 + p3) * uuu);
        }
        return p;
    }

    pub const Seen = struct { at: [2]f64, angle: f64, speed: f64 };

    /// where the living sword is and where its tip points: tip first along its flight, upright
    /// and swaying while it rests
    pub fn seen(self: Flight, t: f64) Seen {
        const here = self.at(t);
        const ahead = self.at(t + 0.6);
        const behind = self.at(t - 0.6);
        const vx = ahead[0] - behind[0];
        const vy = ahead[1] - behind[1];
        const speed = trig.hypot(vx, vy) / 1.2;
        const idle = -1.57 + trig.sin(t * 0.35) * 0.15;
        const heading = trig.atan2(vy, vx);
        const blend = std.math.clamp((speed - 0.6) / 2, 0, 1);
        var diff = heading - idle;
        while (diff > std.math.pi) diff -= tau;
        while (diff < -std.math.pi) diff += tau;
        return .{ .at = here, .angle = idle + diff * blend, .speed = speed };
    }
};

/// the smear of a fast blade: ribbons between where its tip and its middle were over the
/// last frames, snow at the lead, pink, red, wine at the tail
pub fn flight_smear(pen: anytype, flight: Flight, t: f64, b: Blade) void {
    var k: f64 = 0;
    while (k < 3) : (k += 0.25) {
        const f = flight.seen(t - k);
        if (f.speed < 3) continue;
        const dir = [2]f64{ trig.cos(f.angle), trig.sin(f.angle) };
        var d: f64 = b.length * 0.35;
        while (d <= b.length) : (d += 1) {
            const p = along(f.at, dir, d, 0);
            const tail: palette.Color = if (k < 2) .red else .wine;
            const lead: palette.Color = if (k < 1.2) .pink else tail;
            const color: palette.Color = if (k < 0.5) .snow else lead;
            if (k < 2 or pen.kept(p[0], p[1], 0.5)) pen.put(p[0], p[1], color);
        }
    }
}

/// drops shed along the flight (level 2 on), falling to the `ground` under it
pub fn flight_drips(pen: anytype, flight: Flight, now: f64, t: usize, ground: f64) void {
    for (0..4) |k| {
        const age = (t + k * 3) % 10;
        const was = flight.at(now - float(age));
        const y = was[1] + float(age * age) * 0.12 + 2;
        if (y < ground) pen.put(was[0], y, if (age < 4) .red else .wine);
    }
}

/// the thread of blood from the conducting hand to the hilt
pub fn flight_thread(pen: anytype, hand: [2]f64, hilt: [2]f64, t: usize) void {
    const pulse = (t / 2) % 5;
    for (0..5) |k| {
        const u = float(k) / 5;
        const p = vampire_ink.arc_at(hand, hilt, -6, u);
        if (k == pulse) {
            pen.put(p[0], p[1], .pink);
        } else if (k % 2 == 0) put_keep(pen, p, .wine, 0.7);
    }
}

/// a small shadow under a sword in the air
pub fn flight_shadow(pen: anytype, x: f64, ground: f64) void {
    put_keep(pen, .{ x - 1, ground }, .navy, 0.6);
    put_keep(pen, .{ x, ground }, .navy, 0.8);
    put_keep(pen, .{ x + 1, ground }, .navy, 0.6);
}

/// a stack paid: a drop leaves the shield's rim and flies into the casting hand
pub fn spend(pen: anytype, rim: [2]f64, hand: [2]f64, age: usize) void {
    if (age > 8) return;
    vampire_ink.drop_home(pen, rim, hand, vampire_ink.ease_in(float(age) / 8), 6);
    if (age < 3) vampire_ink.pop(pen, rim[0], rim[1], age + 2);
}

/// a blow opening a body wide: a white star, a cracked ring opening upward, drops thrown
pub fn crack(pen: anytype, x: f64, y: f64, gy: f64, age: usize, seed: usize) void {
    vampire_ink.hit(pen, x, y, age, true);
    if (age < 5) {
        const r = 3 + float(age) * 2.4;
        var a: f64 = -2.6;
        while (a <= -0.5) : (a += 0.18) {
            const color: palette.Color = switch (age) {
                0, 1 => .pink,
                2, 3 => .red,
                else => .wine,
            };
            pen.put(x + trig.cos(a) * r, y + trig.sin(a) * r * 0.8, color);
            pen.put(x - trig.cos(a) * r * 0.6, y + trig.sin(a) * r * 0.5 + 1, .red);
        }
    }
    vampire_ink.spray(pen, x, y, gy, age, seed, 7, -1.2, 1.7);
}

/// blood bursting off a hit: a crown of drops thrown up, a crack, splats
pub fn splash(pen: anytype, x: f64, y: f64, gy: f64, age: usize, seed: usize, power: f64) void {
    crack(pen, x, y, gy, age, seed);
    if (age < 10) vampire_ink.gout(pen, x, y, gy, age, seed + 3, power);
}

fn ray(pen: anytype, x: f64, y: f64, a: f64, len: f64, colors: []const palette.Color) void {
    var d: f64 = 0;
    while (d <= len) : (d += 0.5) {
        const share = @trunc(d / (len + 0.01) * float(colors.len));
        const i = @min(colors.len - 1, @as(usize, @intFromFloat(share)));
        pen.put(x + trig.cos(a) * d, y + trig.sin(a) * d, colors[i]);
    }
}

/// a four point star, `w` to its sides and `h` up and down, its colors from the middle out
pub fn star(pen: anytype, at: [2]f64, w: f64, h: f64, colors: []const palette.Color) void {
    ray(pen, at[0], at[1], 0, w, colors);
    ray(pen, at[0], at[1], std.math.pi, w, colors);
    ray(pen, at[0], at[1], std.math.pi / 2.0, h, colors);
    ray(pen, at[0], at[1], -std.math.pi / 2.0, h, colors);
}

pub fn twinkle(pen: anytype, x: f64, y: f64, color: palette.Color) void {
    pen.put(x - 1, y, color);
    pen.put(x + 1, y, color);
    pen.put(x, y - 1, color);
    pen.put(x, y + 1, color);
    pen.put(x, y, .snow);
}

pub fn oval(pen: anytype, at: [2]f64, rx: f64, ry: f64, color: palette.Color, keep: f64) void {
    if (rx <= 0 or ry <= 0) return;
    var y = @floor(at[1] - ry - 1);
    while (y <= at[1] + ry + 1) : (y += 1) {
        var x = @floor(at[0] - rx - 1);
        while (x <= at[0] + rx + 1) : (x += 1) {
            const dx = (x - at[0]) / rx;
            const dy = (y - at[1]) / ry;
            if (dx * dx + dy * dy > 1) continue;
            if (keep >= 1 or pen.kept(x, y, keep)) pen.put(x, y, color);
        }
    }
}

// the forge

/// the great sword's size while it grows, `grow` 0 to 1 of the charge
pub fn forge_size(grow: f64) f64 {
    return 0.18 + 0.82 * grow * grow * (3 - 2 * grow);
}

/// the circle's half height over the charge
pub fn forge_radius(grow: f64) f64 {
    return 2 + 9 * vampire_ink.ease_out(grow);
}

/// frames the thrown great sword flies, and the one it comes apart from
const forge_flight = 9;
pub const forge_apart = 6;

pub const Thrown = struct { out: f64, climb: f64, tilt: f64 };

/// the thrown great sword `age` frames after the throw: the px its hilt is out (of `far`), the px
/// it climbed, the tilt up into the sky as it slows
pub fn forge_thrown(age: f64, from: f64, far: f64) Thrown {
    const u = std.math.clamp(age / forge_flight, 0, 1);
    const share = 1 - (1 - u) * (1 - u);
    const climb = std.math.clamp((share - 0.55) / 0.45, 0, 1);
    return .{
        .out = vampire_ink.lerp(from, far, share),
        .climb = climb * climb * 26,
        .tilt = -climb * 0.5,
    };
}

/// the great sword coming apart in the air: the blade thins from the tip back while it sheds
/// blood drops and motes that fly on along `way`, spread and fall, snow glints among them
pub fn sword_dissolve(
    pen: anytype,
    at: [2]f64,
    angle: f64,
    b: Blade,
    way: [2]f64,
    age: usize,
    t: usize,
) void {
    const a = float(age);
    const left = 1 - std.math.clamp(a / 7, 0, 1);
    if (left > 0) {
        var part = b;
        part.length *= left;
        sword(pen, at, angle, part, t, 0.5 + left * 0.5);
    }
    const dir = [2]f64{ trig.cos(angle), trig.sin(angle) };
    for (0..26) |k| {
        const d = noise(k, 3) * b.length;
        const born = (1 - d / b.length) * 7;
        if (a < born) continue;
        const life = a - born;
        if (life > 10) continue;
        const start = along(at, dir, d, (noise(k, 4) - 0.5) * b.width * 2);
        const vx = 1.2 + noise(k, 5) * 1.6;
        const vy = (noise(k, 6) - 0.6) * 1.6;
        const drifted = along(start, way, vx * life, vy * life);
        const p = [2]f64{ drifted[0], drifted[1] + 0.08 * life * life };
        const shades = [_]palette.Color{ .pink, .red, .wine };
        const color = shades[@as(usize, @intFromBool(life >= 3)) + @intFromBool(life >= 6)];
        if (k % 7 == 0 and life < 4) {
            twinkle(pen, p[0], p[1], .snow);
        } else pen.put(p[0], p[1], color);
        if (k % 3 == 0 and life < 7) pen.put(p[0] - 1, p[1], .wine);
    }
}

/// the forge's circle: a ring of blood standing in front of the vampire at neck height, seen
/// edge on (narrow along `way`), its eight runes lit one by one as the charge fills, a wine haze
/// inside, sparks running round its rim; `r` its half height
pub fn forge_circle(pen: anytype, at: [2]f64, way: [2]f64, r: f64, charge: f64, t: usize) void {
    if (r < 1) return;
    const level = way[1] == 0;
    const rx = if (level) r * 0.42 else r;
    const ry = if (level) r else r * 0.42;
    const haze = 0.3 + charge * 0.3;
    const inset: [2]f64 = if (level) .{ 0.5, 1 } else .{ 1, 0.5 };
    if (r > 3) oval(pen, at, rx - inset[0], ry - inset[1], .wine, haze);
    const steps: usize = @intFromFloat(@round(r * 7));
    for (0..steps) |s| {
        const a = float(s) / float(steps) * tau;
        const x = at[0] + trig.cos(a) * rx;
        const y = at[1] + trig.sin(a) * ry;
        const lit = trig.cos(a) < -0.3 and trig.sin(a) < 0.2;
        pen.put(x, y, if (lit) .pink else .red);
        if (trig.cos(a) > 0.4) pen.put(x + 1, y, .wine);
    }
    for (0..8) |k| {
        const a = float(k) / 8 * tau - 1.57;
        const on = charge * 8 > float(k);
        const x = at[0] + trig.cos(a) * (rx + 1.5);
        const y = at[1] + trig.sin(a) * (ry + 1.5);
        const lit: palette.Color = if ((t + k) % 6 == 0) .snow else .pink;
        pen.put(x, y, if (on) lit else .wine);
    }
    for (0..3) |k| {
        const a = float(t) * 0.45 + float(k) * tau / 3;
        pen.put(at[0] + trig.cos(a) * rx, at[1] + trig.sin(a) * ry, .snow);
    }
}

/// blood drawn into the growing circle, every third drop out of the shield's rim, the rest out
/// of the grass round `feet`
pub fn forge_streams(
    pen: anytype,
    feet: [2]f64,
    circle: [2]f64,
    way: [2]f64,
    r: f64,
    grow: f64,
    t: usize,
) void {
    const level = way[1] == 0;
    const rx = if (level) r * 0.42 else r;
    const ry = if (level) r else r * 0.42;
    for (0..@as(usize, @intFromFloat(6 + grow * 12))) |k| {
        const life = (t + k * 3) % 10;
        const u = float(life) / 10;
        const from: [2]f64 = if (k % 3 == 0)
            .{ feet[0] - 9, feet[1] - 14 }
        else
            .{ feet[0] + (noise(k, t / 10) - 0.5) * 70, feet[1] + 1 };
        const swirl = [2]f64{
            circle[0] + trig.cos(float(t) * 0.5 + float(k)) * rx * (1 - u),
            circle[1] + trig.sin(float(t) * 0.5 + float(k)) * ry * (1 - u),
        };
        const p = vampire_ink.arc_at(from, swirl, 10, vampire_ink.ease_in(u));
        pen.put(p[0], p[1], if (k % 3 == 0) .pink else .red);
        if (life < 6) pen.put(p[0], p[1] + 1, .wine);
    }
}

/// a spark at the growing sword's tip, a rune running along its core
pub fn forge_sparks(pen: anytype, hilt: [2]f64, way: [2]f64, length: f64, t: usize) void {
    const end = along(hilt, way, length, 0);
    for (0..4) |k| {
        const a = noise(k, t) * tau;
        const color: palette.Color = if (k % 2 == 0) .snow else .pink;
        pen.put(end[0] + trig.cos(a) * 2.5, end[1] + trig.sin(a) * 2.5, color);
    }
    const run = @max(1, length);
    const past = float(t) * 2;
    const rune = along(hilt, way, past - @floor(past / run) * run, 0);
    pen.put(rune[0], rune[1], .snow);
}

/// the full charge's bling: a snow glint sweeping from the guard to the tip, a four point star
/// flaring at the tip, twinkles popping along the blade, a ring of light out of the circle
pub fn forge_bling(
    pen: anytype,
    hilt: [2]f64,
    circle: [2]f64,
    way: [2]f64,
    length: f64,
    age: usize,
) void {
    if (age > 7) return;
    const sweep = float(age) / 4 * length;
    var d: f64 = sweep - 4;
    while (d <= sweep) : (d += 1) {
        if (d < 1 or d > length) continue;
        const edge = along(hilt, way, d, -1);
        const core = along(hilt, way, d, 0);
        pen.put(edge[0], edge[1], .snow);
        pen.put(core[0], core[1], if (d > sweep - 1.5) .snow else .pink);
    }
    const level = way[1] == 0;
    if (age >= 3 and age < 7) {
        const tip = along(hilt, way, length + 1, 0);
        const size = 3 + float(6 - @min(age, 6)) * 1.5;
        const wide = if (level) size + 3 else size;
        const tall = if (level) size else size + 3;
        star(pen, tip, wide, tall, &.{ .snow, .peach, .pink });
    }
    for (0..5) |k| {
        if ((age + k) % 3 != 0) continue;
        const out = 4 + noise(k, 71) * (length - 4);
        const at = along(hilt, way, out, -4 + noise(k, 72) * 8);
        twinkle(pen, at[0], at[1], .pink);
    }
    if (age >= 5) return;
    const thin = 4 + float(age) * 4;
    const broad = 8 + float(age) * 5;
    vampire_ink.loop(
        pen,
        circle[0],
        circle[1],
        if (level) thin else broad,
        if (level) broad else thin,
        if (age < 2) palette.Color.snow else .pink,
        if (age < 2) 0 else 3,
        0,
    );
}

/// the streak from the circle to the flying great sword's hilt, `out` px long
pub fn forge_streak(pen: anytype, circle: [2]f64, way: [2]f64, out: f64, age: usize) void {
    var d: f64 = 2;
    while (d < out) : (d += 1) {
        const keep = (0.95 - (out - d) / 120) * (1 - float(age) / 10);
        put_keep(pen, along(circle, way, d, 0), .red, keep);
        put_keep(pen, along(circle, way, d, -1), .pink, keep * 0.6);
        put_keep(pen, along(circle, way, d, 1), .wine, keep * 0.7);
    }
}

// the whirl

/// the whirl by level: its blades (in tiers), the orbit, its top spin (radians a frame), how long
/// it spins (frames), the ghosts after each blade
pub const Whirl = struct {
    level: u2,
    blades: usize,
    radius: f64,
    top_spin: f64,
    spin_for: usize,
    ghosts: usize,
    // the blades one ring is parted for while another joins it (0: all of them, as they are)
    parted: f64 = 0,

    /// the blades a tier holds and its radius share (level 3 an inner tier spinning the other way)
    pub fn tier(whirl: Whirl, k: usize) struct { r: f64, turn: f64, slot: f64 } {
        if (whirl.parted > 0) return .{ .r = 1, .turn = 1, .slot = float(k) / whirl.parted };
        if (whirl.level == 3 and k >= 3) return .{
            .r = 0.6,
            .turn = -1,
            .slot = float(k - 3) / 3 + 1.0 / 6.0,
        };
        const count: usize = if (whirl.level == 3) 3 else whirl.blades;
        return .{ .r = 1, .turn = 1, .slot = float(k) / float(count) };
    }

    pub const Spot = struct { at: [2]f64, angle: f64, r: f64, near: bool };

    /// where blade `k` is `s` frames into the spin: on a tilted orbit round the body (`feet` its
    /// ground), swinging out as it spins up, tip trailing along the orbit, a little bob; `widen`
    /// adds to the orbit (the held whirl); near: on the half before the body
    pub fn blade_at(whirl: Whirl, k: usize, s: f64, widen: f64, feet: [2]f64) Spot {
        const ring = whirl.tier(k);
        const turn = eased_turn(s, whirl.top_spin) * ring.turn;
        const a = turn + ring.slot * tau;
        const out = vampire_ink.ease_out(std.math.clamp(s / spin_up, 0, 1));
        const r = (whirl.radius * ring.r + widen) * out + 6;
        const bob = trig.sin(s * 0.4 + float(k)) * 1.2;
        const at = [2]f64{
            feet[0] + trig.cos(a) * r,
            feet[1] - 13 + trig.sin(a) * r * orbit_tilt + bob - float(k % 2) * 2,
        };
        const tangent = trig.atan2(
            trig.cos(a) * r * orbit_tilt * ring.turn,
            -trig.sin(a) * r * ring.turn,
        );
        const angle = tangent - 0.35 * ring.turn;
        return .{ .at = at, .angle = angle, .r = r, .near = trig.sin(a) > 0 };
    }
};

pub const orbit_tilt = 0.3;
/// frames the spin takes to its top
pub const spin_up = 12;
pub const whirl_blades_most = 9;

pub fn whirl_of(level: u2) Whirl {
    return switch (level) {
        0, 1 => .{
            .level = 1,
            .blades = 3,
            .radius = 28,
            .top_spin = 0.5,
            .spin_for = 22,
            .ghosts = 0,
        },
        2 => .{
            .level = 2,
            .blades = 4,
            .radius = 36,
            .top_spin = 0.6,
            .spin_for = 24,
            .ghosts = 0,
        },
        3 => .{
            .level = 3,
            .blades = 6,
            .radius = 44,
            .top_spin = 0.7,
            .spin_for = 26,
            .ghosts = 1,
        },
    };
}

/// the whirl's slim blade: the light sword's look of the level, half as wide, a smaller guard
pub fn whirl_blade(level: u2) Blade {
    var b = blade_of(level);
    b.length *= 0.85;
    b.width *= 0.45;
    b.guard *= 0.6;
    b.grip -= 2;
    return b;
}

/// the spin's turned angle after `s` frames: the speed eases up from rest (smoothstep), then
/// holds; the integral of the speed, so the blades never jerk
pub fn eased_turn(s: f64, top: f64) f64 {
    const ramp = spin_up;
    if (s <= 0) return 0;
    const cube = s * s * s;
    if (s < ramp) return top * (cube / (ramp * ramp) - cube * s / (2 * ramp * ramp * ramp));
    return top * (ramp / 2 + (s - ramp));
}

/// the color of the first band `v` falls short of, the last past them all
pub fn banded(v: f64, limits: []const f64, colors: []const palette.Color) palette.Color {
    for (limits, 0..) |limit, k| if (v < limit) return colors[k];
    return colors[limits.len];
}

/// the crescent a blade of the whirl cuts out of the air behind it: snow at its edge, then pink,
/// red and wine, broad where the blade is and thin where it was; the part on its `near` half
pub fn orbit_ribbon(
    pen: anytype,
    whirl: Whirl,
    k: usize,
    s: f64,
    widen: f64,
    feet: [2]f64,
    b: Blade,
    near: bool,
) void {
    const count = if (whirl.level == 3 and whirl.parted == 0) 3 else whirl.blades;
    // most of the way back to the blade behind it
    const long = @min(@min(5, s), tau / float(count) / whirl.top_spin * ribbon_share);
    if (long < 0.1) return;
    var was = ribbon_edge(whirl, k, s, widen, feet, b, 0);
    for (1..ribbon_parts + 1) |part| {
        const u = float(part) / ribbon_parts;
        const now = ribbon_edge(whirl, k, s - u * long, widen, feet, b, u);
        defer was = now;
        if (now.near != near) continue;
        // px by px between the two, no trig
        const far = @max(@abs(now.tip[0] - was.tip[0]), @abs(now.tip[1] - was.tip[1]));
        const slices: usize = @intFromFloat(@ceil(far * 1.2) + 1);
        const slice = 1 / float(slices);
        for (0..slices) |n| {
            const share = float(n) * slice;
            const tip = between_points(was.tip, now.tip, share);
            const root = between_points(was.root, now.root, share);
            slash(pen, tip, root, u - (1 - share) / ribbon_parts);
        }
    }
}

const ribbon_parts = 12;

const Edge = struct { tip: [2]f64, root: [2]f64, near: bool };

fn ribbon_edge(
    whirl: Whirl,
    k: usize,
    s: f64,
    widen: f64,
    feet: [2]f64,
    b: Blade,
    u: f64,
) Edge {
    const p = whirl.blade_at(k, s, widen, feet);
    const dir = [2]f64{ trig.cos(p.angle), trig.sin(p.angle) };
    return .{
        .tip = along(p.at, dir, b.length * (0.95 - 0.05 * u), 0),
        .root = along(p.at, dir, b.length * (0.52 + 0.4 * u), 0),
        .near = p.near,
    };
}

fn between_points(a: [2]f64, b: [2]f64, u: f64) [2]f64 {
    return .{ a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u };
}

// one line of a cut from its edge in, `u` of its age: snow, pink, red, wine, then thinning out
fn slash(pen: anytype, tip: [2]f64, root: [2]f64, u: f64) void {
    const deep = @max(@abs(root[0] - tip[0]), @abs(root[1] - tip[1]));
    const px: usize = @intFromFloat(@ceil(deep));
    const step = 1 / @max(1, deep);
    const faint: f64 = if (u < 0.8) 1 else 0.5;
    for (0..px + 1) |n| {
        const p = between_points(tip, root, @min(1, float(n) * step));
        const lead: palette.Color = if (n == 0) .snow else .pink;
        const middle: palette.Color = if (n == 0) .pink else .red;
        const color: palette.Color = banded(u, &.{ 0.12, 0.5 }, &.{ lead, middle, .wine });
        put_keep(pen, p, color, faint);
    }
}

const ribbon_share = 0.72;

/// what a blade of the whirl sheds: a glint running up its edge, a star at its tip now and then,
/// from level 2 drops thrown off the tip that fall in an arc and spatter; its shadow on the ground
pub fn orbit_sheds(
    pen: anytype,
    whirl: Whirl,
    k: usize,
    s: f64,
    widen: f64,
    feet: [2]f64,
    b: Blade,
    t: usize,
) void {
    const now = whirl.blade_at(k, s, widen, feet);
    const dir = [2]f64{ trig.cos(now.angle), trig.sin(now.angle) };
    flight_shadow(pen, now.at[0], feet[1] + 1 + (now.at[1] - feet[1] + 13) * 0.8);
    const run = (t * 3 + k * 7) % 26;
    if (float(run) < b.length) {
        const glint = along(now.at, dir, float(run), b.width * 0.6);
        pen.put(glint[0], glint[1], .snow);
        pen.put(glint[0] - dir[0], glint[1] - dir[1], .peach);
    }
    const tip = along(now.at, dir, b.length, 0);
    if ((t + k * 4) % 11 < 2) twinkle(pen, tip[0], tip[1], .pink);
    if (whirl.level == 1 and widen == 0) return;
    for (0..shed_drops) |n| {
        const age = (t + n * 4 + k * 3) % shed_frames;
        const then = s - float(age);
        if (then < 0) continue;
        const was = whirl.blade_at(k, then, widen, feet);
        const off = [2]f64{ trig.cos(was.angle), trig.sin(was.angle) };
        const from = along(was.at, off, b.length, 0);
        const a = float(age);
        const x = from[0] + off[0] * a * 1.9;
        const floor = feet[1] + 2 + (was.at[1] - feet[1] + 13);
        const y = from[1] + off[1] * a * 0.8 - a * 0.7 + a * a * 0.22;
        if (y >= floor) {
            pen.put(x, floor, .wine);
            pen.put(x + 1, floor, .wine);
            continue;
        }
        pen.put(x, y, if (age < 4) .pink else .red);
        pen.put(x - off[0], y - off[1], .wine);
    }
}

const shed_drops = 3;
const shed_frames = 11;

/// the held whirl's threads: blood strung from blade to blade round the orbit, thicker as it
/// charges, a bright bead running through them; the part on the `near` half
pub fn orbit_threads(
    pen: anytype,
    whirl: Whirl,
    s: f64,
    widen: f64,
    feet: [2]f64,
    charge: f64,
    near: bool,
) void {
    const r = whirl.blade_at(0, s, widen, feet).r;
    const steps: usize = @intFromFloat(@round(r * 5));
    const bead = s * whirl.top_spin * 2;
    for (0..steps) |k| {
        const a = float(k) / float(steps) * tau;
        const down = trig.sin(a);
        if ((down > 0) != near) continue;
        const sway = trig.sin(a * 6 + s * 0.8) * 1.5;
        const x = feet[0] + trig.cos(a) * r;
        const y = feet[1] - 13 + down * r * orbit_tilt + sway;
        const past = (bead - a) / tau;
        const behind = past - @floor(past);
        const color: palette.Color = banded(behind, &.{ 0.03, 0.12 }, &.{ .snow, .pink, .red });
        // dashes growing into one another as it charges
        const dash = float(k % thread_dash) / thread_dash;
        if (behind >= 0.12 and dash > 0.25 + charge * 0.6) continue;
        pen.put(x, y, color);
    }
}

const thread_dash = 12;

/// a blade of the full whirl burning: tongues of blood licking up off it
pub fn orbit_burns(pen: anytype, at: [2]f64, angle: f64, b: Blade, t: usize, seed: usize) void {
    const dir = [2]f64{ trig.cos(angle), trig.sin(angle) };
    for (0..5) |k| {
        const life = (t + k * 2 + seed * 3) % 7;
        const d = noise(k + seed * 5, (t + k * 2 + seed * 3) / 7) * b.length;
        const from = along(at, dir, d, 0);
        const rise = float(life) * 1.4;
        const x = from[0] + trig.sin(float(life) + float(k)) * 1.2;
        const color: palette.Color = switch (life) {
            0, 1 => .peach,
            2, 3 => .pink,
            4 => .red,
            else => .wine,
        };
        pen.put(x, from[1] - rise, color);
        if (life < 4) pen.put(x, from[1] - rise + 1, .red);
    }
}

/// a blade gone: it bursts into drops flung along its way and a pink flash, three frames
pub fn blade_burst(
    pen: anytype,
    at: [2]f64,
    angle: f64,
    ground: f64,
    age: usize,
    seed: usize,
) void {
    if (age > 8) return;
    if (age < 2) twinkle(pen, at[0], at[1], .pink);
    vampire_ink.spray(pen, at[0], at[1], ground, age, seed, 6, angle, 1.6);
}

/// the ground under the whirl: a thin ring of blood turning, drops flung off it, grass flecks
pub fn whirl_ground(pen: anytype, feet: [2]f64, r: f64, s: f64, keep: f64) void {
    for (0..56) |k| {
        const a = float(k) / 56 * tau - s * 0.3;
        if (!pen.kept(float(k), s, keep * 0.75)) continue;
        const color: palette.Color = if (k % 5 == 0) .red else .wine;
        pen.put(feet[0] + trig.cos(a) * r, feet[1] + 1 + trig.sin(a) * r * 0.22, color);
    }
    for (0..6) |k| {
        const life = (@as(usize, @intFromFloat(s)) + k * 3) % 8;
        const a = float(k) / 6 * tau - s * 0.3;
        const fly = float(life) * 1.6;
        const x = feet[0] + trig.cos(a) * (r + fly);
        const up = float(life) * (4 - float(life) * 0.5) * 0.5;
        const y = feet[1] + trig.sin(a) * r * 0.22 - up;
        if (keep > 0.3) pen.put(x, y, if (life < 3) .pink else .red);
    }
}

/// the held whirl's charge: specks of blood spiralling in from far out, more as it fills
pub fn whirl_motes(pen: anytype, feet: [2]f64, charge: f64, t: usize) void {
    const count: usize = 6 + @as(usize, @intFromFloat(charge * 14));
    for (0..count) |k| {
        const life = (t + k * 5) % 10;
        const a = noise(k, (t + k * 5) / 10) * tau + float(life) * 0.2;
        const r = (70 - 14 * charge) * (1 - float(life) / 10) + 4;
        const color: palette.Color = switch (k % 4) {
            0 => .pink,
            1 => .red,
            else => .wine,
        };
        pen.put(feet[0] + trig.cos(a) * r, feet[1] - 14 + trig.sin(a) * r * 0.45, color);
    }
}

/// the held whirl full: a ring of light out of him, a star on his chest
pub fn whirl_full(pen: anytype, feet: [2]f64, age: usize) void {
    if (age >= 6) return;
    vampire_ink.loop(
        pen,
        feet[0],
        feet[1] - 14,
        6 + float(age) * 6,
        4 + float(age) * 3,
        if (age < 2) palette.Color.snow else .pink,
        if (age < 2) 0 else 4,
        0,
    );
    if (age < 3) vampire_ink.hit(pen, feet[0], feet[1] - 16, age, true);
}

/// the blades let fly: a flat ring of light under them
pub fn whirl_flung(pen: anytype, feet: [2]f64, age: usize) void {
    if (age >= 5) return;
    vampire_ink.loop(
        pen,
        feet[0],
        feet[1] - 13,
        6 + float(age) * 10,
        3 + float(age) * 3,
        if (age < 2) palette.Color.snow else .red,
        if (age < 2) 0 else 3,
        0,
    );
}

/// the streak behind a blade shot out, `r` px from where it orbited: a hot core in a red wake, two
/// strands of drops winding round it
pub fn flung_streak(pen: anytype, at: [2]f64, angle: f64, r: f64, age: f64) void {
    const back = [2]f64{ -trig.cos(angle), -trig.sin(angle) };
    var d: f64 = 4;
    while (d < @min(r, 52)) : (d += 1) {
        const keep = (1 - d / 52) * (1 - age / 14);
        const core: palette.Color = banded(d, &.{ 10, 24 }, &.{ .snow, .pink, .red });
        put_keep(pen, along(at, back, d, 0), core, keep * 1.4);
        put_keep(pen, along(at, back, d, 1), .red, keep);
        put_keep(pen, along(at, back, d, -1), .wine, keep);
        const wound = trig.sin(d * 0.55 - age * 1.3) * (1.5 + d * 0.08);
        if (@as(usize, @intFromFloat(d)) % 2 == 0) {
            put_keep(pen, along(at, back, d, wound), .pink, keep * 1.2);
            put_keep(pen, along(at, back, d, -wound), .red, keep * 1.2);
        }
    }
}

test "blades: a sword flies tip first through its keys, from where it was to where they lead" {
    const t = std.testing;
    const from = [2]f64{ 100, 50 };
    const flight: Flight = .{ .keys = &swings_right, .origin = from, .off = .{ 9, 3 } };
    try t.expectEqual([2]f64{ 99, 31 }, flight.at(0));
    try t.expectEqual([2]f64{ 144, 42 }, flight.at(15));
    try t.expect(@abs(flight.seen(26).angle) < 0.3);
    for (std.enums.values(Side)) |side| for (std.enums.values(Tap)) |tap| {
        const keys = keys_of(side, tap);
        for (keys[0 .. keys.len - 1], keys[1..]) |a, b| try t.expect(a.t < b.t);
    };
}

test "blades: the whirl opens to its radius and the thrown sword ends at its reach" {
    const t = std.testing;
    for ([_]u2{ 1, 2, 3 }) |level| {
        const whirl = whirl_of(level);
        const near = whirl.blade_at(0, 0, 0, .{ 0, 0 });
        const wide = whirl.blade_at(0, spin_up, 0, .{ 0, 0 });
        try t.expectEqual(@as(f64, 6), near.r);
        try t.expectEqual(whirl.radius + 6, wide.r);
    }
    try t.expectEqual(@as(f64, 19), forge_thrown(0, 19, 132).out);
    try t.expectEqual(@as(f64, 132), forge_thrown(forge_flight, 19, 132).out);
}
