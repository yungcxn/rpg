//! plates of light opened like a hand of cards: a flick, a shot sent home, one great wave

const std = @import("std");
const fit = @import("fit.zig");
const Canvas = @import("../../Canvas.zig");
const Color = fit.Color;
const Key = fit.Key;
const float = fit.float;
const since = fit.since;
const ground = fit.ground;

const embers = [_]Color{ .snow, .peach, .peach, .red };
const bands = [_]Color{ .snow, .snow, .peach, .red, .wine };
const wind = [_]Color{ .snow, .snow, .peach, .peach, .pink, .wine };

const keys = [_]Key{
    .{ .move = "idle", .hold = 6, .deg = -62 },
    .{ .move = "st_fan", .frame = 0, .hold = 11, .deg = -62 },
    .{ .move = "st_fan", .frame = 2, .hold = 6, .x = 40, .deg = -150 },
    .{ .move = "st_fan", .frame = 1, .hold = 3, .x = 54, .deg = -6, .out = .expo },
    .{ .move = "st_fan", .frame = 1, .hold = 8, .deg = -10 },
    .{ .move = "st_fan", .frame = 3, .hold = 9, .x = 50, .deg = -4 },
    .{ .move = "st_top_d", .hold = 2, .deg = 60 },
    .{ .move = "st_top", .hold = 2, .deg = 180, .flip = true },
    .{ .move = "st_top_u", .hold = 2, .deg = 250 },
    .{ .move = "st_fan", .frame = 1, .hold = 9, .x = 56, .deg = 345, .out = .expo },
    .{ .move = "st_fan", .frame = 4, .hold = 11, .x = 48, .deg = 178, .out = .cubic },
    .{ .move = "st_fan", .frame = 5, .hold = 3, .x = 54, .deg = 300 },
    .{ .move = "st_fan", .frame = 5, .hold = 15, .x = 49, .deg = 312, .out = .cubic },
    .{ .move = "st_fan", .frame = 6, .hold = 12, .deg = 290 },
    .{ .move = "idle", .hold = 33, .deg = 298 },
};
const flick_at = fit.start_of(&keys, 3) + 1;
const guard_at = fit.start_of(&keys, 5);
const caught_at = guard_at + 6;
const home_at = fit.start_of(&keys, 9);
const wave_at = fit.start_of(&keys, 11);
const shut_at = fit.start_of(&keys, 13) + 6;
const near_mob = 84;
const far_mob = 150;
const spat_at = caught_at - 16;
const back_at = home_at + 7;

pub fn draw(cast: fit.Cast, out: []Canvas) !void {
    const poses = fit.plan(.{ 34, ground }, -62, &keys);
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const waved = since(t, wave_at);
        if (waved) |age| pressed_grass(c, age);
        if (t > 6 and t < shut_at + 4) fit.glow(c, pose.x + 6, ground, 14);
        const front = if (waved) |age| wave_x(age) else 0;
        // the wave takes each crab as it comes by
        const near_gone = wave_at + 3;
        const far_gone = wave_at + 11;
        _ = fit.crab(c, cast, t, .{ .x = near_mob }, &.{
            .{ .at = flick_at + 1, .push = 9, .hop = 3 },
            .{ .at = near_gone, .push = 104, .hop = 26, .quarters = 7, .time = 26 },
        });
        const spits = t >= spat_at - 3 and t < spat_at + 2;
        _ = fit.crab(c, cast, t, .{ .x = far_mob + if (spits) @as(f64, 2) else 0 }, &.{
            .{ .at = back_at, .push = 5, .hop = 2 },
            .{ .at = far_gone, .push = 60, .hop = 22, .quarters = 5, .time = 18 },
        });
        if (waved) |age| if (age < 26) wave(c, front, age);
        const full = spread(t);
        const big: f64 = if (since(t, wave_at - 8)) |age| @min(28, 17 + float(age) * 1.7) else 17;
        const r = if (t > wave_at + 14) @max(15, big - float(t - wave_at - 14) * 1.6) else big;
        const grip = fit.hand(cast, pose, "fist");
        const behind = t >= wave_at - 11;
        if (behind) fan(c, grip, pose.deg, full, r, t);
        fit.body(c, cast, pose, null);
        if (t >= flick_at and t < flick_at + 6) flick(c, grip, t - flick_at);
        if (since(t, home_at)) |age| if (age < 6) fit.sweep(c, .{
            .at = .{ pose.x, ground - 10 },
            .rx = 29,
            .ry = 14,
            .tilt = -12,
            .a0 = -200,
            .a1 = 20,
            .thick = 13 - float(age),
            .strands = true,
            .eat = float(age) * 0.17,
            .bands = &bands,
            .side = .all,
        });
        if (waved) |age| if (age < 7) fit.sweep(c, .{
            .at = .{ poses[wave_at].x + 2, ground - 14 },
            .rx = 38,
            .ry = 36,
            .a0 = 170,
            .a1 = -62,
            .thick = 20 - float(age) * 2,
            .strands = true,
            .eat = @max(0, float(age) - 1) * 0.17,
            .bands = &wind,
        });
        if (!behind) fan(c, grip, pose.deg, full, r, t);
        shot(c, grip, t);
        if (since(t, flick_at + 1)) |age| {
            fit.rays(c, .{ near_mob - 4, ground - 9 }, age, 7, 7, &bands);
            fit.bits(c, age, .{
                .at = .{ near_mob - 4, ground - 9 },
                .n = 8,
                .dir = -30,
                .ramp = &embers,
            });
        }
        if (waved) |age| {
            leaves(c, age);
            fit.dust(c, 50, ground, age, 3.4, -12, 3);
        }
    }
}

/// how far the hand of plates is open
fn spread(t: usize) f64 {
    const Turn = struct { at: usize, to: f64, over: f64 };
    const turns = [_]Turn{
        .{ .at = 7, .to = 1, .over = 7 },
        .{ .at = 17, .to = 0.08, .over = 3 },
        .{ .at = flick_at, .to = 1.12, .over = 2 },
        .{ .at = flick_at + 8, .to = 0.95, .over = 3 },
        .{ .at = home_at + 6, .to = 0.08, .over = 4 },
        .{ .at = wave_at - 9, .to = 1.15, .over = 7 },
        .{ .at = shut_at, .to = 0, .over = 6 },
    };
    var now: f64 = 0;
    for (turns) |turn| if (since(t, turn.at)) |age| {
        now += (turn.to - now) * @min(1, float(age + 1) / turn.over);
    };
    return now;
}

// six plates on one pin, their rims lit, a red band painted across them all
fn fan(c: Canvas, at: [2]f64, deg: f64, open: f64, r: f64, t: usize) void {
    if (open <= 0) return;
    if (open < 0.14) return fit.blade(c, at, deg, .{
        .len = r * @min(1, open * 14),
        .half = &.{ 1, 1.8, 2, 1.8 },
        .ramp = &.{ .wine, .peach },
        .flat_end = true,
    });
    const plates = 6;
    const total = 140 * open;
    var y = @floor(at[1] - r - 2);
    while (y <= @min(ground + 1, at[1] + r + 2)) : (y += 1) {
        var x = @floor(at[0] - r - 2);
        while (x <= at[0] + r + 2) : (x += 1) {
            const u = std.math.hypot(x - at[0], y - at[1]);
            const toward = std.math.radiansToDegrees(std.math.atan2(y - at[1], x - at[0]));
            const off = @mod(toward - deg + 180, 360) - 180 + total / 2;
            if (off < 0 or off > total or u < 1) continue;
            const slot = off / total * plates;
            const plate = @min(plates - 1, @trunc(slot));
            const across = slot - plate - 0.5;
            const rim = r - @abs(across) * r * 0.2;
            if (u > rim) continue;
            const seam = (0.5 - @abs(across)) * total / plates * std.math.pi / 180.0 * u;
            const lit = @mod(plate + @trunc(float(t) / 2), plates) == 0;
            const paper: Color = if (@mod(plate, 2) == 0 or lit) .snow else .peach;
            const share = u / r;
            const color: Color = pick: {
                if (u > rim - 1) break :pick .wine;
                if (across > 0 and seam < 0.8 and u > 4) break :pick .wine;
                if (share > 0.58 and share < 0.72) break :pick .red;
                if (share < 0.3) break :pick .wine;
                break :pick paper;
            };
            c.put(x, y, color);
        }
    }
    c.put(at[0], at[1], .sand);
}

// the plates it opened through still stand in the air ahead of it
fn flick(c: Canvas, at: [2]f64, age: usize) void {
    for (0..5) |k| {
        const deg = -58 + float(k) * 27;
        const from = 19 + float(age) * 2.6;
        fit.blade(c, fit.tip(at, deg, from), deg, .{
            .len = 9 - float(age) * 1.3,
            .half = &.{ 0.5, 1.6, 0.5 },
            .ramp = &.{bands[@min(4, age)]},
        });
    }
}

// the crab's stone: caught on the plates, round with him, home faster than it came
fn shot(c: Canvas, grip: [2]f64, t: usize) void {
    if (t < spat_at or t > back_at + 16) return;
    var at: [2]f64 = undefined;
    var trail: f64 = 1;
    if (t < caught_at) {
        const u = float(t - spat_at) / float(caught_at - spat_at);
        at = .{ far_mob - 10 - (far_mob - 78) * u, ground - 9 - 10 * u * (1 - u) };
    } else if (t < home_at) {
        const age = t - caught_at;
        if (age < 3) fit.rays(c, .{ grip[0] + 17, grip[1] }, age, 7, 6, &bands);
        const a = std.math.degreesToRadians(if (age < 3) @as(f64, 0) else float(age - 3) * 52);
        at = .{ grip[0] + @cos(a) * 19, ground - 10 + @sin(a) * 8 };
    } else if (t < back_at) {
        const u = float(t - home_at + 1) / 7;
        at = .{ 78 + (far_mob - 82) * u, ground - 10 };
        trail = -1;
        for (0..3) |k| {
            const y = at[1] + float(k) * 2 - 2;
            c.line(at[0] - 4, y, at[0] - 22 + float(k % 2) * 7, y, &.{bands[k + 1]});
        }
    } else {
        const age = t - back_at;
        const hit: [2]f64 = .{ far_mob - 4, ground - 10 };
        fit.rays(c, hit, age, 8, 9, &bands);
        return fit.bits(c, age, .{
            .at = hit,
            .n = 10,
            .dir = 200,
            .spread = 70,
            .far = 22,
            .fall = 0.25,
            .ramp = &.{ .sky, .blue, .navy },
            .shape = .chip,
        });
    }
    fit.blade(c, .{ at[0] - 3, at[1] }, 0, .{
        .len = 6,
        .half = &.{ 1.5, 3, 3, 1.5 },
        .ramp = &.{ .ink, .blue, .sky },
    });
    c.put(at[0] - 1, at[1] - 1, .snow);
    if (t < caught_at and t % 2 == 0) c.line(at[0] + 5, at[1], at[0] + 9, at[1], &.{.sky});
}

fn wave_x(age: usize) f64 {
    return 62 + 7.2 * float(age);
}

// a wall of air as tall as three men: crest behind crest, the first the whitest, hooks at the top
fn wave(c: Canvas, x: f64, age: usize) void {
    const grown = @min(1, float(age + 2) / 6);
    for (0..4) |i| {
        const k = 3 - i;
        const back = float(k) * 11;
        if (x - back < 58) continue;
        const tall = (46 - float(k) * 7) * grown;
        const lean = @sin(float(t_of(age, k)) * 0.5) * 2;
        fit.sweep(c, .{
            .at = .{ x - back - 14 + lean, ground - tall * 0.5 + 1 },
            .rx = 15,
            .ry = tall * 0.52,
            .tilt = 9,
            .a0 = 88,
            .a1 = -150,
            .thick = 11 - float(k) * 2.2,
            .strands = true,
            .comb = 0.3,
            .bands = wind[@min(3, k)..],
            .seed = age / 2 + k,
        });
    }
    for (0..7) |k| {
        const y = ground - 4 - float(k) * 6 * grown;
        const lag = 16 + fit.noise(k, age / 3) * 30;
        const to = x - 12 - lag * 0.4;
        if (to - lag > 56) c.line(to - lag, y, to, y, &.{if (k % 2 == 0) .snow else .peach});
    }
}

fn t_of(age: usize, k: usize) usize {
    return age + k * 3;
}

// every blade of grass lies down ahead and comes up again long after
fn pressed_grass(c: Canvas, age: usize) void {
    const front = @min(176, wave_x(age));
    for (0..90) |k| {
        const x = 58 + fit.noise(k, 1) * 118;
        const y = ground - 5 + fit.noise(k, 2) * 12;
        const passed = (front - x) / 7.2;
        if (passed < 0 or passed > 30 + fit.noise(k, 3) * 12) continue;
        const flat: f64 = if (passed < 22) 4 else 2;
        c.line(x, y, x + flat, y - if (passed < 22) @as(f64, 0) else 2, &.{.lime});
        if (passed < 14) c.line(x, y + 1, x + flat - 1, y + 1, &.{.navy});
    }
}

fn leaves(c: Canvas, age: usize) void {
    for (0..22) |k| {
        const born = fit.noise(k, 11) * 12;
        const life = float(age) - born;
        if (life < 0 or life > 26) continue;
        const from = 60 + born * 7.2;
        const x = from + life * (5.4 - fit.noise(k, 12) * 2.6);
        const rise = fit.noise(k, 13) * 34;
        const y = ground - rise * @sin(@min(1, life / 16) * 1.9) - @sin(life * 0.7 + float(k)) * 2;
        const turn = (age + k) % 4;
        const lean = ([4][2]f64{ .{ 1, 0 }, .{ 1, 1 }, .{ 0, 1 }, .{ 1, -1 } })[turn];
        const color: Color = if (k % 5 == 0) .red else .lime;
        c.line(x - lean[0], y - lean[1], x + lean[0], y + lean[1], &.{color});
        c.put(x + lean[0], y + lean[1] + 1, .navy);
        c.put(x - lean[0], y - lean[1] + 1, .navy);
    }
}
