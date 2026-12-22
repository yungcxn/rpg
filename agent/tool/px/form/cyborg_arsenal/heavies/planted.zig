//! planted: the blade driven into the ground and turned like a key, a crab a turn

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const hew = @import("hew.zig");

const float = hew.float;
const since = hew.since;
const ground = hew.ground;

const beats = hew.rest(1) ++ [_]hew.Beat{
    .{ .move = "hv_planted", .frame = 0, .hold = 7, .lean = 3, .go = -2 },
    .{
        .move = "hv_planted",
        .frame = 1,
        .hold = 7,
        .go = 9,
        .lift = 25,
        .lean = -4,
        .out = .cubic,
    },
    .{
        .move = "hv_planted",
        .frame = 2,
        .hold = 6,
        .go = 3,
        .lift = 28,
        .lean = -2,
        .out = .cubic,
    },
    .{ .move = "hv_planted", .frame = 3, .hold = 3, .go = 4, .lean = 6 },
    .{ .move = "hv_planted", .frame = 4, .hold = 11, .lean = 5 },
    .{ .move = "hv_planted", .frame = 5, .hold = 10, .lean = 1 },
    .{ .move = "hv_planted", .frame = 6, .hold = 10, .lean = 7 },
    .{ .move = "hv_planted", .frame = 5, .hold = 10, .lean = 0 },
    .{ .move = "hv_planted", .frame = 4, .hold = 12, .lean = 3 },
    .{ .move = "hv_planted", .frame = 7, .hold = 11, .go = -5, .lean = -7, .out = .cubic },
} ++ hew.rest(3);

const struck = hew.start_of(&beats, 5);
const pulled = hew.start_of(&beats, 10);
const crabs = [3]f64{ 82, 116, 150 };
const run = 6;
const start_x = 34.0;

fn turned(k: usize) usize {
    return hew.start_of(&beats, 6 + k);
}

pub fn draw(cast: hew.Cast, out: []Canvas) !void {
    const poses = hew.plan(start_x, &beats);
    const planted = hew.hand(cast, poses[struck + 1], "hand");
    const root = planted[0] + 2;
    for (out, 0..) |c, t| {
        const pose = poses[t];
        if (t >= struck and t < pulled + 8) hew.glow(
            c,
            root,
            20,
            0.7 * (1 - hew.part(t, pulled, 8)),
        );
        for (crabs, 0..) |x, k| {
            const up = turned(k) + run;
            if (t >= up) hew.glow(c, x, 25, 0.9 * (1 - hew.part(t, pulled, 8)));
        }
        if (t >= struck) for (0..3) |k| crack(c, root, k, t);
        for (crabs, 0..) |x, k| try stand(cast, c, x, k, t);
        if (t > hew.start_of(&beats, 2) and t < struck) hew.echoes(c, cast, &poses, t, 21, 2);
        hew.body(c, cast, pose, null);
        const at = hew.hand(cast, pose, "hand");
        if (t >= struck and t < pulled) {
            key(c, at, root, t);
        } else {
            const deg: f64 = switch (pose.key) {
                1 => 150,
                2 => -70 - float(pose.age) * 14,
                3 => 200 - float(pose.age) * 22,
                4 => 88,
                10 => -80 - float(pose.age) * 6,
                else => hew.over_shoulder,
            };
            if (pose.key == 4) c.line(at[0], at[1] - 24, at[0], at[1], &.{ .red, .pink, .red });
            try hew.blade(c, cast, at, deg, 14);
        }
        if (since(t, struck)) |age| {
            hew.splinters(c, .{ root, ground - 1 }, age, -90, 12, 2);
            hew.dust(c, root, age, 0, 3.6, 3);
            hew.spray(c, .{
                .x = root,
                .y = ground,
                .age = age,
                .count = 12,
                .deg = -90,
                .fan = 65,
                .speed = 3.2,
                .life = 24,
                .bit = .clod,
                .seed = 4,
            });
        }
        if (since(t, pulled)) |age| hew.spray(c, .{
            .x = root,
            .y = ground,
            .age = age,
            .count = 8,
            .deg = -100,
            .fan = 40,
            .speed = 3.4,
            .life = 18,
            .seed = 61,
        });
    }
}

// both hands on the hilt; the blade is under the grass, a tick of light at each turn
fn key(c: Canvas, at: [2]f64, root: f64, t: usize) void {
    c.line(at[0], at[1], root, ground, &.{ .wine, .red, .pink, .snow, .pink, .red, .wine });
    c.line(at[0] - 3, at[1] - 1, at[0] + 3, at[1] - 1, &.{.ink});
    for (0..3) |k| if (since(t, turned(k))) |age| if (age < 6) {
        const way: f64 = if (k % 2 == 0) 1 else -1;
        for (0..9) |i| {
            const a = (float(i) * 13 * way + float(age) * 20 * way - 90) * hew.rad;
            const r = 8 + float(age) * 0.7;
            const color: hew.Color = pick: {
                if (i > 5) break :pick .snow;
                if (i > 2) break :pick .pink;
                break :pick .red;
            };
            c.put(at[0] + @cos(a) * r, at[1] - 2 + @sin(a) * r * 0.45, color);
        }
    };
}

fn vein(k: usize, root: f64, u: f64) [2]f64 {
    const from = if (k == 0) root else crabs[k - 1];
    const steps = 9.0;
    const cell = @floor(u * steps);
    const part = u * steps - cell;
    const seed = k * 40;
    const a = hew.noise(@intFromFloat(cell), seed + 1) * 6 - 2;
    const b = hew.noise(@intFromFloat(cell + 1), seed + 1) * 6 - 2;
    const ends = @min(1, @min(u, 1 - u) * 6);
    return .{ from + (crabs[k] - from) * u, ground + 2 + (a + (b - a) * part) * ends };
}

fn crack(c: Canvas, root: f64, k: usize, t: usize) void {
    const age = since(t, turned(k)) orelse return;
    const head = @min(1, float(age + 1) / run);
    const cold = hew.part(t, pulled, 14);
    const healed = hew.part(t, pulled + 18, 14);
    var u: f64 = 0;
    while (u <= head) : (u += 0.008) {
        const p = vein(k, root, u);
        if (!Canvas.keep_at(p[0], p[1], 1.05 - healed)) continue;
        c.put(p[0], p[1] + 1, .ink);
        c.put(p[0], p[1] - 1, .ink);
        const lit = float(age) - u * run;
        const pulse = @mod(u * 2 - float(t) * 0.16, 1);
        const beat: hew.Color = if (pulse > 0.4) .pink else .red;
        const alive = if (lit < 3 or pulse > 0.8) .snow else beat;
        c.put(p[0], p[1], pick: {
            if (cold >= 1) break :pick .ink;
            if (cold > 0.4) break :pick .wine;
            break :pick alive;
        });
    }
    for (1..5) |i| {
        const at = float(i) / 5 + 0.04;
        if (at > head) break;
        const p = vein(k, root, at);
        const way: f64 = if (i % 2 == 0) 1 else -1;
        const long = 3 + 4 * hew.noise(i, k + 70);
        const color: hew.Color = if (cold < 0.5) .red else .ink;
        if (healed < 0.5) c.line(p[0], p[1], p[0] + long, p[1] + way * long * 0.5, &.{color});
    }
}

const high = 15.0;

// foot, length, slant: one blade, then a crossed pair, then the crown; the last stands in front
const stands = [3][]const [3]f64{
    &.{ .{ -3, 37, 9 }, .{ 7, 13, 30 } },
    &.{ .{ -9, 36, 24 }, .{ 9, 38, -20 }, .{ -8, 12, -34 } },
    &.{ .{ -9, 31, -20 }, .{ 11, 29, 24 }, .{ 1, 47, 3 }, .{ -14, 14, -46 } },
};

fn stand(cast: hew.Cast, c: Canvas, x: f64, k: usize, t: usize) !void {
    const up = turned(k) + run;
    const falls = since(t, pulled + k * 2);
    const age = since(t, up) orelse {
        // it feels the ground go
        const near = t >= turned(k) + 2;
        hew.crab(c, cast, t, .{ .x = x, .lift = if (near and t % 2 == 0) 1 else 0 });
        return;
    };
    const swift = float(@min(age + 1, 12));
    const grown = 1 - @exp(-swift * 0.9) * @cos(swift * 0.9);
    const long = if (falls) |f| 1 - hew.part(f, 0, 12) else 1;
    const shards = stands[k];
    const back = try hew.sheet(cast, c);
    for (shards[0 .. shards.len - 1], k * 5..) |s, seed| {
        shard(back, x + s[0], s[1] * grown, s[2], long, seed);
    }
    hew.lay(c, back, .wine);
    const fallen = if (falls) |f| 0.35 * float(f) * float(f) else 0;
    const drop = if (falls != null) @max(0, high - fallen) else high * @min(1.15, grown);
    const twitch: f64 = if (falls == null and age % 9 < 2 and age > 8) 1 else 0;
    const tilt: f64 = if (k == 1) 0.35 else -0.3;
    hew.crab(c, cast, t, .{
        .x = x + twitch,
        .lift = drop - @min(3, float(age) * 0.08) * @min(1, drop),
        .turn = if (falls) |f| tilt * (1 - hew.part(f, 0, 7)) else tilt * @min(1, grown),
        .hurt = if (falls != null and falls.? > 22) null else 1 + (age / 7) % 2,
        .solid = if (age < 3) .snow else null,
    });
    const front = try hew.sheet(cast, c);
    const last = shards[shards.len - 1];
    shard(front, x + last[0], last[1] * grown, last[2], long, 4 + k * 5);
    hew.lay(c, front, .wine);
    hew.spray(c, .{
        .x = x,
        .y = ground,
        .age = age,
        .count = 13,
        .deg = -90,
        .fan = 45,
        .speed = 4.4,
        .life = 24,
        .bit = .clod,
        .seed = k + 20,
    });
    hew.spray(c, .{
        .x = x,
        .y = ground - 8,
        .age = age,
        .count = 9,
        .deg = -90,
        .fan = 70,
        .speed = 4.6,
        .life = 17,
        .seed = k + 30,
    });
    if (falls) |f| {
        hew.spray(c, .{
            .x = x,
            .y = ground - 20,
            .age = f,
            .count = 12,
            .deg = -90,
            .fan = 150,
            .speed = 1.6,
            .life = 22,
            .bit = .chip,
            .seed = k + 40,
        });
        if (since(f, 7)) |down| hew.dust(c, x, down, 0, 2.8, k + 6);
    }
}

/// a blade of light out of the earth, faceted; going out it dies from the point, core first
fn shard(c: Canvas, x: f64, long: f64, deg: f64, alive: f64, seed: usize) void {
    if (alive <= 0) return;
    const sin = @sin(deg * hew.rad);
    const cos = @cos(deg * hew.rad);
    const base = 1.6 + long * 0.075;
    const shown = long * alive;
    var s: f64 = -1;
    while (s <= shown) : (s += 0.4) {
        const u = @max(0, s / long);
        const notch = if (hew.noise(@intFromFloat(u * 7), seed + 9) > 0.62) @as(f64, 0.8) else 0;
        const wide = @max(0.2, base * 1.15 * std.math.pow(f64, 1 - u, 0.95) - notch);
        var d = -wide;
        while (d <= wide) : (d += 0.4) {
            const side = d / wide;
            const px = x + sin * s + cos * d;
            const py = ground + 1 - cos * s + sin * d;
            const cooled: usize = pick: {
                if (alive < 0.45) break :pick 2;
                if (alive < 0.98) break :pick 1;
                break :pick 0;
            };
            const tone: usize = pick: {
                if (side < -0.15) break :pick 0;
                if (side < 0.35) break :pick 1;
                break :pick 2;
            };
            const root: usize = if (u < 0.12) 1 else 0;
            c.put(px, py, hew.red_light[@min(3, tone + cooled + root)]);
        }
    }
}
