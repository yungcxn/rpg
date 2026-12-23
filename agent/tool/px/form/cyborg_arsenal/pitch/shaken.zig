//! what the tone does to a foe: it shivers, loses a plate, is taken apart

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const ease = @import("engine:ease.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const overtone = @import("overtone.zig");

const float = form_fx.float;
const ground = form_fx.ground;
const since = cyborg_ideas.since;
const Cast = cyborg_ideas.Cast;
const Color = palette.Color;
const part = overtone.part;
const torn = overtone.torn;

pub const Mob = struct {
    level: usize = 1,
    ringing: f64 = 0,
    flash: bool = false,
    hurt: bool = false,
    walks: bool = false,
    lift: f64 = 0,
    turn: f64 = 0,
    heavy: bool = false,
    // a frame of the claw's blow: reared 0 1, struck down 2, drawn back 3
    jab: ?usize = null,
};

// a coordinate between two pixels always falls to the same side, or a turned row is lost
fn cell(at: f64) f64 {
    return @floor(at + 0.5);
}

/// a foe the tone is in: it shivers between two brass outlines of itself
pub fn foe(c: Canvas, cast: Cast, t: usize, x: f64, how: Mob) !void {
    const way: f64 = if (t % 2 == 0) 1 else -1;
    const wide = @round(how.ringing * 2);
    const voice = overtone.voices[how.level - 1];
    if (wide >= 1 and how.turn == 0) for ([_]f64{ -1, 1 }) |side| {
        const under = try kit.fresh(cast);
        try drawn(under, cast, t, x, how);
        for (0..under.h) |y| for (0..under.w) |col| {
            const index = under.px[y * under.w + col];
            if (index == 0 or !Canvas.keep_at(float(col), float(y), 0.6)) continue;
            c.put(float(col) + side * wide, float(y), if (side == way) voice.light else voice.rim);
        };
    };
    form_fx.shade(c, x, ground + 1, @max(3, 7 - how.lift * 0.12));
    if (how.turn == 0) return drawn(c, cast, t, x + @round(how.ringing * 0.6) * way, how);
    const under = try kit.fresh(cast);
    try drawn(under, cast, t, 88, .{
        .hurt = how.jab == null,
        .jab = how.jab,
        .flash = how.flash,
        .heavy = how.heavy,
    });
    const cos = @cos(std.math.degreesToRadians(how.turn));
    const sin = @sin(std.math.degreesToRadians(how.turn));
    var dy: f64 = -20;
    while (dy <= 20) : (dy += 1) {
        var dx: f64 = -20;
        while (dx <= 20) : (dx += 1) {
            const across = cell(88 + dx * cos + dy * sin);
            const down = cell(ground - 8 - dx * sin + dy * cos);
            const index = under.index_at(across, down) orelse 0;
            c.put_raw(cell(x) + dx, cell(ground - 8 - how.lift) + dy, index);
        }
    }
}

fn drawn(c: Canvas, cast: Cast, t: usize, x: f64, how: Mob) !void {
    if (!how.flash) return plain(c, cast, t, x, how);
    const under = try kit.fresh(cast);
    try plain(under, cast, t, x, how);
    for (c.px, under.px) |*to, index| {
        if (index == 0) continue;
        to.* = if (index == @backingInt(Color.ink)) index else @backingInt(Color.snow);
    }
}

fn plain(c: Canvas, cast: Cast, t: usize, x: f64, how: Mob) !void {
    const hurt: ?usize = if (how.hurt or how.ringing > 0) (t / 3) % 3 else null;
    if (how.heavy) return kit.banger(c, cast, t, x, .{ .hurt = hurt, .walks = how.walks });
    if (how.jab) |frame| {
        const rig = try cast.env.rig("crab_jab", cast.crab_idle.spec);
        return rig.put(cast.env.arena, c, frame, x, ground - how.lift, .{
            .flip = true,
        });
    }
    try kit.crab(c, cast, t, x, .{
        .lift = how.lift,
        .hurt = hurt,
        .walk = if (how.walks) t / 3 else null,
        .floor_shade = false,
    });
}

pub const Hit = struct { at: usize, push: f64 = 4 };

/// where the blows have moved it, whether it is white or still reeling
pub fn moved(t: usize, x: f64, hits: []const Hit) struct { x: f64, flash: bool, hurt: bool } {
    var at = x;
    var flash = false;
    var hurt = false;
    for (hits) |hit| if (since(t, hit.at)) |age| {
        at += hit.push * ease.out(.cubic, @min(1, float(age + 1) / 8));
        flash = flash or age == 0;
        hurt = hurt or age < 10;
    };
    return .{ .x = @round(at), .flash = flash, .hurt = hurt };
}

/// one bent plate off a big one's shell: flung turning, it bounces once and stays where it fell
pub fn plate(c: Canvas, from: [2]f64, age: usize, out: f64) void {
    const air = 22;
    const now = float(age);
    const bounce = part(age, air, air + 10);
    const lies = age >= air + 10;
    const high = if (age < air)
        (ground - from[1]) * (1 - now / air) + 96 * (now / air) * (1 - now / air)
    else
        20 * bounce * (1 - bounce);
    const at = [2]f64{
        from[0] + out * @min(1, now / air) + out * 0.2 * bounce,
        ground - 1 - high,
    };
    const turn: f64 = if (lies) 0 else now * 31;
    const a = std.math.degreesToRadians(turn);
    for ([_]bool{ true, false }) |edge| {
        var dy: f64 = -7;
        while (dy <= 7) : (dy += 1) {
            var dx: f64 = -7;
            while (dx <= 7) : (dx += 1) {
                const u = dx * @cos(a) + dy * @sin(a);
                const v = -dx * @sin(a) + dy * @cos(a) - u * u / 16 + 1;
                const grow: f64 = if (edge) 1.2 else 0;
                if (@abs(u) > 4.6 + grow or @abs(v) > 1.6 + grow) continue;
                const under: Color = if (v < 0.8) .orange else .rust;
                const tone: Color = if (v < -0.4) .sand else under;
                c.put(cell(at[0]) + dx, cell(at[1]) + dy, if (edge) .ink else tone);
            }
        }
    }
}

const seeds = [_][2]f64{
    .{ -9, -13 }, .{ -8, -7 }, .{ -1, -11 }, .{ 5, -10 },
    .{ -2, -5 },  .{ 5, -5 },  .{ -6, -1 },  .{ 9, -2 },
};

// the crystals that grow out of its heart: which way, how far
const growth = [_][2]f64{ .{ -152, 6 }, .{ -28, 5 }, .{ -76, 9 }, .{ -112, 6 }, .{ -48, 8 } };

/// a crab taken apart like a drawing of a machine: every part hangs humming in its place for
/// `hang` frames, then drops, or is batted at `at`, arriving one after another. 1: the parts alone;
/// 2: they hang on blue strings; 3: crystals grow out of its heart, drive them apart and shatter
pub const Apart = struct { level: usize, hang: usize, at: ?[2]f64 = null };

pub fn apart(c: Canvas, cast: Cast, x0: f64, age: usize, how: Apart) !void {
    const hang = how.hang;
    const at = how.at;
    const voice = overtone.voices[how.level - 1];
    const heart = [2]f64{ x0, ground - 11 };
    const whole = try kit.fresh(cast);
    try kit.crab(whole, cast, 0, 88, .{ .floor_shade = false });
    const open = ease.out(.quart, @min(1, float(age + 1) / 7));
    if (age < hang + 24 and (at == null or age < hang)) {
        form_fx.shade(c, x0, ground + 1, 7 + open * 6);
    }
    if (how.level == 3 and age < hang) for (growth, 0..) |spike, k| {
        const long = spike[1] * ease.out(.cubic, part(age, k / 2, k / 2 + 5));
        if (long > 1) overtone.crystal(c, kit.polar(heart, spike[0], long * 0.9), spike[0], long, .{
            .slim = if (age + 2 >= hang) 0.4 else 0.27,
            .cold = k == 2,
        });
    };
    if (how.level == 3) if (since(age, hang)) |shattered| {
        overtone.chips(c, heart, shattered, 5, .{ .n = 7, .fan = 88, .speed = 3, .level = 3 });
    };
    for (seeds, 0..) |seed, k| {
        const down = float(age -| (hang + k % 3));
        const hum: f64 = if (age < hang) (if ((age + k) % 2 == 0) 0.6 else -0.6) else 0;
        var base = [2]f64{
            x0 + seed[0] * (1 + open * 0.95),
            ground - 9 + (seed[1] + 7) * (1 + open * 1.5) - open * 5,
        };
        const lowest = ground + 1 + float(k % 3);
        var y0 = base[1] + down * down * 0.22;
        if (y0 > lowest - 2) y0 = lowest - 2 - @abs(@sin(down * 0.55)) * 5 * @max(0, 1 - down / 14);
        var gone = (down - 14) / 10;
        if (at) |target| if (age >= hang) {
            const flown = float(age - hang) / (4 + float(k) * 0.7);
            if (flown > 1) continue;
            const from = base;
            base = kit.mix(from, target, flown);
            y0 = base[1];
            gone = 0;
            for ([_]f64{ -1, 1 }) |off| c.line(
                kit.mix(from, target, flown * 0.4)[0],
                kit.mix(from, target, flown * 0.4)[1] + off,
                base[0],
                base[1] + off,
                &.{if (off < 0) voice.light else voice.rim},
            );
        };
        var y: f64 = ground - 24;
        while (y < ground + 2) : (y += 1) {
            var x: f64 = 72;
            while (x < 104) : (x += 1) {
                const index = whole.index_at(x, y) orelse continue;
                if (index == 0 or nearest(x - 88, y - ground) != k) continue;
                if (torn(x, y, 2, gone)) continue;
                const px = cell(base[0] + hum) + x - 88 - seed[0];
                const py = cell(y0) + y - ground - seed[1];
                const inked = index == @backingInt(Color.ink);
                const shown = if (age < 1 and !inked) @backingInt(Color.snow) else index;
                c.put_raw(px, @min(py, lowest + 2), shown);
            }
        }
        if (how.level == 2 and age < hang and age > 4) thread(c, heart, base, age + k * 2);
    }
    if (at == null) if (since(age, hang + 6)) |landed| for ([_]f64{ -9, 0, 9 }, 0..) |off, k| {
        kit.puff(c, x0 + off, ground, 3, landed, 16, k);
    };
    if (how.level == 1) overtone.chips(c, heart, age, 8, .{
        .n = 7,
        .fan = 80,
        .speed = 3.4,
        .level = 1,
    });
}

fn thread(c: Canvas, a: [2]f64, b: [2]f64, t: usize) void {
    const far = std.math.hypot(b[0] - a[0], b[1] - a[1]);
    var d: f64 = 3;
    while (d < far - 2) : (d += 0.5) {
        const p = kit.mix(a, b, d / far);
        const off = @sin(d / far * std.math.pi * 2) * @cos(float(t) * 1.3) * 1.4;
        const lit = @mod(d - float(t) * 1.5, 9) < 2.5;
        const x = p[0] - (b[1] - a[1]) / far * off;
        c.put(x, p[1] + (b[0] - a[0]) / far * off, if (lit) .snow else .sky);
    }
}

fn nearest(x: f64, y: f64) usize {
    var best: usize = 0;
    var least: f64 = 1000;
    for (seeds, 0..) |seed, k| {
        const d = std.math.hypot(x - seed[0], y - seed[1]);
        if (d < least) {
            least = d;
            best = k;
        }
    }
    return best;
}
