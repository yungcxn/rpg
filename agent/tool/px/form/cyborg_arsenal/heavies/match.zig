//! the match: the saber struck off his own metal arm, the next cut burns white, once

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const hew = @import("hew.zig");

const float = hew.float;
const since = hew.since;
const ground = hew.ground;

const beats = hew.rest(1) ++ [_]hew.Beat{
    .{ .move = "hv_match", .frame = 0, .hold = 11, .go = -2, .lean = -2 },
    .{ .move = "hv_match", .frame = 1, .hold = 2, .lean = 2 },
    .{ .move = "hv_match", .frame = 2, .hold = 6, .go = 1, .lean = 5 },
    .{ .move = "hv_match", .frame = 3, .hold = 16, .go = -4, .lean = -8 },
    .{ .move = "hv_match", .frame = 4, .hold = 6, .go = 20, .lean = 11, .out = .quart },
    .{ .move = "hv_match", .frame = 5, .hold = 12, .go = 2, .lean = 9 },
    .{ .move = "hv_match", .frame = 6, .hold = 24, .go = -5, .lean = -1, .out = .cubic },
} ++ hew.rest(3);

const strike = hew.start_of(&beats, 2);
const cut = hew.start_of(&beats, 5);
const spent = hew.start_of(&beats, 7);
const crabs = [2]f64{ 100, 128 };
const flame = [_]hew.Color{ .snow, .sand, .orange, .red };

pub fn draw(cast: hew.Cast, out: []Canvas) !void {
    const poses = hew.plan(46, &beats);
    const mid = [2]f64{ poses[cut + 4].x + 6, ground - 16 };
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const left_at = hew.hand(cast, pose, "hand_l");
        const right_at = hew.hand(cast, pose, "hand");
        const burning = t >= strike + 2 and t < cut + 8;
        if (burning) hew.glow(
            c,
            pose.x + 4,
            44 + 4 * hew.noise(t / 2, 1),
            0.95 * hew.part(t, strike, 6),
        );
        if (t >= cut) scorched(c, mid[0], t);
        if (since(t, cut)) |age| if (age < 15) try sheet_of_fire(cast, c, mid, age);
        for (crabs, 0..) |x, k| {
            const hit = cut + 1 + k * 3;
            const fly = hew.part(t, hit, 16);
            const far: f64 = 14 + float(k) * 8;
            const lift = 26 * 4 * fly * (1 - fly);
            const now = x + far * hew.eased(.cubic, t, hit, 17);
            const white: hew.Color = if (t < hit + 3) .ink else .sand;
            hew.crab(c, cast, t, .{
                .x = now,
                .lift = lift,
                .turn = fly * hew.tau,
                .hurt = if (t >= hit and t < hit + 34) 1 else null,
                .solid = if (t >= hit and t < hit + 4) white else null,
            });
            if (since(t, hit)) |age| if (age < 34) for (0..5) |i| {
                const dx = (float(i) - 2) * 4;
                const tall = 8 * hew.noise(i, t / 2 + k) * (1 - float(age) / 34);
                tongue(c, now + dx, ground - lift - 8, tall, i + t);
            };
            if (since(t, hit + 16)) |down| hew.dust(c, x + far, down, 0, 2.8, k);
        }
        hew.body(c, cast, pose, null);
        const deg: f64 = switch (pose.key) {
            1 => -150,
            2 => -60,
            3 => -40 + float(pose.age) * 3,
            4 => 188 - 12 * hew.noise(t / 3, 5),
            5, 6 => 34,
            7 => -40 + 10 * @sin(float(pose.age) * 1.4) * (1 - hew.part(t, spent, 12)),
            else => hew.over_shoulder,
        };
        const at = if (pose.key >= 1 and pose.key <= 7) left_at else right_at;
        if (burning) try fire_blade(cast, c, at, deg, t) else if (t < spent or t >= spent + 24) {
            const grown = if (t < spent) 1 else hew.eased(.cubic, t, spent + 24, 5);
            try hew.blade(c, cast, at, deg, 14 * grown);
        } else smoke(c, hew.point(at, deg, 5), t - spent);
        if (since(t, strike)) |age| {
            // the match's own streak, down the metal from elbow to fist
            if (age < 5) {
                const fist = hew.hand(cast, poses[strike], "hand");
                const from = float(age) * 2.5;
                c.line(fist[0] - 11 + from, fist[1] - 3, fist[0] + 3, fist[1] - 2, &.{
                    .sand,
                    .snow,
                });
                const far = 13 - float(age) * 2;
                form_fx.star(c, fist[0] + 2, fist[1] - 3, far, far * 0.8, flame[0..3]);
            }
            hew.spray(c, .{
                .x = left_at[0],
                .y = left_at[1] - 2,
                .age = age,
                .count = 30,
                .deg = -20,
                .fan = 42,
                .speed = 5,
                .fall = 0.2,
                .life = 20,
                .ramp = &.{ .snow, .sand, .sand, .orange, .rust },
                .seed = 9,
            });
        }
    }
}

fn tongue(c: Canvas, x: f64, y: f64, tall: f64, seed: usize) void {
    if (tall < 1) return;
    var d: f64 = 0;
    while (d < tall) : (d += 1) {
        const u = d / tall;
        const sway = @sin(float(seed) * 0.8 + d * 0.7) * u * 1.6;
        c.put(x + sway, y - d, flame[@intFromFloat(u * 3.9)]);
        if (u < 0.5) c.put(x + sway + 1, y - d, flame[@intFromFloat(u * 3.9 + 1)]);
    }
}

fn fire_blade(cast: hew.Cast, c: Canvas, at: [2]f64, deg: f64, t: usize) !void {
    const long = 17.0;
    const top = try hew.sheet(cast, c);
    for (0..15) |i| {
        const p = hew.point(at, deg, 2 + float(i) * long / 15);
        tongue(top, p[0], p[1], 3 + 8 * hew.noise(i, t / 2) * float(i + 4) / 15, i * 3 + t);
    }
    var points: [40][3]f64 = undefined;
    for (&points, 0..) |*p, i| {
        const u = float(i) / 39;
        const q = hew.point(at, deg, 1 + u * long);
        p.* = .{ q[0], q[1], 2.2 * @min(1, (1 - u) * 4) + 0.3 };
    }
    hew.stroke(top, &points, &.{ .snow, .snow, .sand });
    hew.lay(c, top, .red);
    for (0..4) |k| {
        const life = (t + k * 5) % 14;
        const p = hew.point(at, deg, 5 + float(k) * 4);
        const x = p[0] + @sin(float(life) * 0.5 + float(k)) * 2 - float(life) * 0.3;
        const y = p[1] - 6 - float(life) * 1.1;
        c.line(x, y, x + 1, y - 1, &.{flame[@min(3, 1 + life / 5)]});
    }
}

// one white slab, then holes burn through it from the tail and rags of it rise
fn sheet_of_fire(cast: hew.Cast, c: Canvas, mid: [2]f64, age: usize) !void {
    const top = try hew.sheet(cast, c);
    const old = float(age);
    hew.crescent(top, .{
        .x = mid[0],
        .y = mid[1] - old * 0.35,
        .rx = 46,
        .ry = 30,
        .a0 = -212,
        .a1 = 50,
        .thick = 0.74 - old * 0.015,
        .ramp = if (age < 2) &.{ .snow, .snow, .snow, .sand } else &flame,
        .cool = if (age < 2) 0 else -0.3 + old * 0.07,
        .eat = @max(0, old - 3) * 0.06,
        .seed = age / 2,
        .floor = ground + 3,
    });
    if (age > 2) for (0..top.h) |y| for (0..top.w) |x| {
        const slot = &top.px[y * top.w + x];
        if (slot.* == 0) continue;
        const px = float(x);
        const py = float(y) + old * 0.5;
        const across = @sin(px * 0.41 + 2 * @sin(py * 0.23));
        const swirl = across + @sin(py * 0.57 + 1.6 * @sin(px * 0.19));
        const spot = 0.5 + swirl * 0.24 + (hew.noise(x / 2, y / 2) - 0.5) * 0.12;
        const limit = (old - 2) / 13;
        if (spot < limit) {
            slot.* = 0;
        } else if (spot < limit + 0.1) slot.* = @backingInt(hew.Color.orange);
    };
    hew.lay(c, top, if (age < 6) .red else .wine);
}

fn scorched(c: Canvas, x: f64, t: usize) void {
    const age = float(t - cut);
    const healed = hew.part(t, 112, 18);
    var d: f64 = -4;
    while (d < 46) : (d += 1) {
        const seed: usize = @intFromFloat(d + 4);
        if (!Canvas.keep_at(x + d, ground, 1.05 - healed)) continue;
        const cold: hew.Color = if (age < 34) .rust else .ink;
        const hot: hew.Color = if (age < 6) .snow else .orange;
        c.put(x + d, ground + 1 + hew.noise(seed / 3, 2) * 1.6, if (age < 18) hot else cold);
        c.put(x + d, ground + 3, if (hew.noise(seed, 8) > 0.5) .ink else .wine);
        const tall = 7 * hew.noise(seed, t / 3) - age * 0.22;
        if (seed % 4 == 0) tongue(c, x + d, ground + 1, tall, seed + t);
    }
}

fn smoke(c: Canvas, at: [2]f64, age: usize) void {
    for (0..6) |k| {
        const born = k * 3;
        if (age < born) continue;
        const u = float(age - born) / 16;
        if (u >= 1) continue;
        const x = at[0] + @sin(u * 6 + float(k)) * 2.5 * u - u * 5;
        const y = at[1] - u * 17;
        const r = 1 + 2.2 * @sqrt(u) - u * 1.6;
        form_fx.ragged(c, x, y, r + 0.6, 0.5, .ink, k + age / 4, 1.3 - u);
        form_fx.ragged(c, x - 0.5, y - 0.6, r - 0.4, 0.5, .wine, k + age / 4, 1.3 - u);
    }
    if (age < 8) c.disc(at[0], at[1], 1, if (age < 4) .orange else .red, 1);
}
