//! the loose smear: the chop's light comes off the blade and rolls on through the crabs

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const hew = @import("hew.zig");

const float = hew.float;
const since = hew.since;
const ground = hew.ground;

const beats = hew.rest(1) ++ [_]hew.Beat{
    .{ .move = "hv_smear", .frame = 0, .hold = 6, .go = -3, .lean = -5 },
    .{ .move = "hv_smear", .frame = 1, .hold = 9, .go = -1, .lean = -8 },
    .{ .move = "hv_smear", .frame = 2, .hold = 5, .go = 12, .lean = 10, .out = .quart },
    .{ .move = "hv_smear", .frame = 3, .hold = 7, .go = 2, .lean = 8 },
    .{ .move = "hv_smear", .frame = 4, .hold = 15, .go = -3, .lean = 3, .out = .cubic },
    .{ .move = "hv_stored", .frame = 4, .hold = 19, .lean = -1 },
} ++ hew.rest(4);

const chop = hew.start_of(&beats, 3);
const loose = chop + 4;
const crabs = [3]f64{ 78, 105, 131 };
const rolls = 50;
const falls = loose + rolls;
const out_at = falls + 17;
const relit = out_at + 2;

const Hoop = struct { x: f64, lift: f64, r: f64, thick: f64, turn: f64 };

// it bites into each crab, slows, hops off it smaller and thinner
fn hoop_at(from: f64, t: usize) Hoop {
    var h: Hoop = .{ .x = from, .lift = 0, .r = 17, .thick = 0.62, .turn = 0 };
    var speed: f64 = 3.4;
    var climb: f64 = 0;
    var next: usize = 0;
    for (loose..@max(loose, @min(t, falls))) |_| {
        h.x += speed;
        h.turn += speed / h.r / hew.rad * 1.6;
        climb -= 0.34;
        h.lift = @max(0, h.lift + climb);
        if (h.lift == 0) climb = 0;
        if (next < crabs.len and h.x > crabs[next] - 8) {
            next += 1;
            climb = 2.5;
            speed *= 0.84;
            h.r -= 2.4;
            h.thick -= 0.15;
        }
        speed *= 0.988;
    }
    // it comes off the blade as wide as the cut was, and draws together
    h.r += 9 * @exp(-float(t -| loose) / 3);
    return h;
}

fn met(from: f64, k: usize) usize {
    for (loose..falls) |t| if (hoop_at(from, t).x > crabs[k] - 9) return t;
    return falls;
}

pub fn draw(cast: hew.Cast, out: []Canvas) !void {
    const poses = hew.plan(38, &beats);
    const from = poses[loose].x + 14;
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const h = hoop_at(from, t);
        if (t >= chop and t < out_at) {
            hew.glow(c, if (t < loose) from else h.x, 16 + h.r, 0.9 * (1 - hew.part(t, falls, 17)));
        }
        track(c, from, h.x, t);
        for (crabs, 0..) |x, k| {
            const hit = met(from, k);
            const fly = hew.part(t, hit, 14);
            hew.crab(c, cast, t, .{
                .x = x - 5 * hew.eased(.cubic, t, hit, 14),
                .lift = (22 - float(k) * 5) * 4 * fly * (1 - fly),
                .turn = -fly * hew.tau,
                .hurt = if (t >= hit and t < hit + 24) 1 else null,
                .solid = if (t >= hit and t < hit + 3) .snow else null,
            });
            if (since(t, hit)) |age| {
                hew.splinters(c, .{ x - 3, ground - 8 }, age, -60, 13 - float(k) * 2, k + 4);
                hew.spray(c, .{
                    .x = x - 3,
                    .y = ground - 8,
                    .age = age,
                    .count = 12,
                    .deg = -65,
                    .fan = 50,
                    .speed = 4.4,
                    .life = 18,
                    .seed = k + 2,
                });
                if (since(t, hit + 14)) |down| hew.dust(c, x - 5, down, 0, 2.4, k);
            }
        }
        hew.body(c, cast, pose, null);
        const at = hew.hand(cast, pose, "hand");
        if (since(t, chop)) |age| if (age < 5) {
            const top = try hew.sheet(cast, c);
            hew.crescent(top, .{
                .x = pose.x + 3,
                .y = ground - 15,
                .rx = 29,
                .ry = 26,
                .a0 = -205,
                .a1 = 62,
                .thick = 0.62,
                .eat = ([5]f64{ 0, 0, 0.2, 0.45, 0.7 })[age],
                .cool = ([5]f64{ -0.2, 0, 0.1, 0.2, 0.3 })[age],
                .seed = age,
                .floor = ground + 2,
            });
            hew.lay(c, top, .wine);
        };
        if (t < chop) {
            const deg = 150 + 14 * hew.eased(.cubic, t, chop - 9, 8);
            try hew.blade(c, cast, at, if (t < 12) hew.over_shoulder else deg, 14);
        } else if (t < loose) {
            try hew.blade(c, cast, at, 32, 14);
        } else if (t < relit) {
            // the hilt is empty as long as its light is out there
            if (t % 5 < 2) form_fx.star(c, at[0] + 1, at[1] - 2, 2, 1, &.{ .pink, .wine });
        } else {
            const grown = hew.eased(.cubic, t, relit, 6);
            try hew.blade(c, cast, at, hew.over_shoulder, 14 * grown);
            if (grown < 1) form_fx.star(c, at[0], at[1] - 2, 5, 5, &.{ .snow, .pink });
        }
        if (since(t, chop)) |age| {
            hew.dust(c, poses[loose].x + 24, age, 1, 3, 9);
            hew.spray(c, .{
                .x = poses[loose].x + 24,
                .y = ground,
                .age = age,
                .count = 10,
                .deg = -70,
                .fan = 50,
                .speed = 3,
                .fall = 0.13,
                .life = 26,
                .bit = .grass,
                .seed = 17,
            });
        }
        if (t >= loose and t < falls) try roll(cast, c, h, t);
        if (since(t, falls)) |age| if (age < 17) try coin(cast, c, h, age);
        for (0..12) |k| if (since(t, loose + k * 4)) |age| {
            if (loose + k * 4 >= falls) break;
            const spot = hoop_at(from, loose + k * 4);
            if (spot.lift < 2) hew.spray(c, .{
                .x = spot.x - 3,
                .y = ground,
                .age = age,
                .count = 4,
                .deg = -145,
                .fan = 25,
                .speed = 2.8,
                .life = 15,
                .seed = k + 40,
            });
        };
    }
}

fn roll(cast: hew.Cast, c: Canvas, h: Hoop, t: usize) !void {
    const y = ground + 1 - h.r - h.lift;
    const top = try hew.sheet(cast, c);
    hew.crescent(top, .{
        .x = @round(h.x),
        .y = @round(y),
        .rx = h.r,
        .ry = h.r,
        .a0 = h.turn + 40,
        .a1 = h.turn + 345,
        .thick = h.thick,
        .eat = 0.08,
        .seed = t / 3,
    });
    hew.lay(c, top, .wine);
    // shreds of it hang behind where it was
    for (1..4) |k| {
        const back = float(k) * 4;
        c.line(h.x - h.r - back, y - 5 + back, h.x - h.r - back - 4, y - 5 + back, &.{.pink});
        c.line(h.x - h.r - back + 3, y + 6, h.x - h.r - back, y + 6, &.{.wine});
    }
}

// out of push it falls over like a coin: round and round, flatter each time
fn coin(cast: hew.Cast, c: Canvas, h: Hoop, age: usize) !void {
    const u = float(age) / 17;
    const wobble = @abs(@cos(float(age) * (0.7 + u)));
    const ry = @max(0.8, h.r * (1 - u) * (0.35 + 0.65 * wobble));
    const top = try hew.sheet(cast, c);
    hew.crescent(top, .{
        .x = @round(h.x + float(age) * 0.4),
        .y = @round(ground + 1 - ry),
        .rx = h.r * (1 - u * 0.3),
        .ry = ry,
        .a0 = float(age) * 75,
        .a1 = float(age) * 75 + 330 - u * 160,
        .thick = @min(0.9, h.thick + 1.6 / ry),
        .cool = u * 0.4,
        .tilt = (1 - u) * 24 * @sin(float(age) * 1.3),
        .seed = age,
    });
    hew.lay(c, top, .wine);
}

fn track(c: Canvas, from: f64, to: f64, t: usize) void {
    if (t < loose) return;
    const healed = hew.part(t, 112, 18);
    var x = from;
    while (x < to) : (x += 1) {
        const old = (to - x) / 3 + float(t -| falls);
        if (!Canvas.keep_at(x, ground, 1.05 - healed)) continue;
        c.put(x, ground + 1, pick: {
            if (old < 4) break :pick .sand;
            if (old < 12) break :pick .red;
            break :pick .wine;
        });
        if (hew.noise(@intFromFloat(x), 3) > 0.4) c.put(x, ground + 2, .ink);
        if (@mod(x, 4) < 1) c.put(x - 1, ground, if (old < 8) .red else .navy);
    }
}
