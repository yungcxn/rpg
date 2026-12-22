//! the hung ball: a gyroscope set into the air, then struck by the ionized fist, three levels

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const ease = @import("engine:ease.zig");
const pieces = @import("pieces.zig");

const Color = palette.Color;
const Cast = cyborg_ideas.Cast;
const Key = cyborg_ideas.Key;
const float = form_fx.float;
const noise = form_fx.noise;
const since = cyborg_ideas.since;
const ground = form_fx.ground;

const push_keys = [_]Key{
    .{ .move = "idle", .hold = 4 },
    .{ .move = "cn_push", .frame = 0, .hold = 7, .go = -2 },
    .{ .move = "cn_push", .frame = 1, .hold = 6, .go = 3, .out = .cubic },
    .{ .move = "cn_push", .frame = 2, .hold = 7 },
};
const pushed = 2;
const struck = 7;

const straight_keys = push_keys ++ [_]Key{
    .{ .move = "idle", .hold = 6, .go = -7 },
    .{ .move = "cn_jab", .frame = 0, .hold = 12, .go = -2 },
    .{ .move = "cn_jab", .frame = 1, .hold = 7, .go = -1 },
    .{ .move = "cn_jab", .frame = 2, .hold = 6, .go = 8, .out = .expo },
    .{ .move = "cn_jab", .frame = 3, .hold = 8 },
    .{ .move = "cn_jab", .frame = 4, .hold = 6 },
} ++ cyborg_ideas.stand("idle", 6);

const back_keys = push_keys ++ [_]Key{
    .{ .move = "idle", .hold = 6, .go = -7 },
    .{ .move = "cn_backfist", .frame = 0, .hold = 10, .go = -2 },
    .{ .move = "cn_backfist", .frame = 1, .hold = 7, .go = -1 },
    .{ .move = "cn_backfist", .frame = 2, .hold = 4, .go = 9, .out = .expo },
    .{ .move = "cn_backfist", .frame = 3, .hold = 12, .go = -1 },
    .{ .move = "cn_push", .frame = 2, .hold = 6 },
} ++ cyborg_ideas.stand("idle", 6);

const deep_keys = push_keys ++ [_]Key{
    .{ .move = "idle", .hold = 6, .go = -8 },
    .{ .move = "cn_deep", .frame = 0, .hold = 14, .go = -2 },
    .{ .move = "cn_deep", .frame = 1, .hold = 10, .go = -2 },
    .{ .move = "cn_deep", .frame = 2, .hold = 5, .go = 11, .out = .expo },
    .{ .move = "cn_deep", .frame = 3, .hold = 12 },
    .{ .move = "cn_push", .frame = 2, .hold = 6 },
} ++ cyborg_ideas.stand("idle", 6);

const Set = struct { keys: []const Key, r: f64, start: f64 };
const sets = [3]Set{
    .{ .keys = &straight_keys, .r = 6, .start = 28 },
    .{ .keys = &back_keys, .r = 8, .start = 28 },
    .{ .keys = &deep_keys, .r = 11, .start = 26 },
};

pub fn at_level(comptime level: usize) fn (Cast, []Canvas) anyerror!void {
    return struct {
        fn draw(cast: Cast, out: []Canvas) !void {
            const set = sets[level - 1];
            const poses = cyborg_ideas.plan(set.start, set.keys);
            const born = cyborg_ideas.start_of(set.keys, pushed);
            const hit = cyborg_ideas.start_of(set.keys, struck);
            const muzzle = cast.mark("fist", poses[born + 1]);
            const fist = cast.mark("fist", poses[hit + 2]);
            const hang = [2]f64{ fist[0] + set.r * 0.5 + 3, @min(fist[1], ground - set.r - 3) };
            for (out, 0..) |c, t| {
                const pose = poses[t];
                const filling = since(t, cyborg_ideas.start_of(set.keys, struck - 2));
                const after = since(t, hit);
                const power = pick: {
                    if (after) |age| break :pick 1 - float(age) / 14;
                    if (filling) |age| break :pick @min(1, float(age + 1) / 14);
                    break :pick 0;
                };
                const charge: pieces.Charge = .{ .power = @max(0, power) };
                const scene: Scene = .{
                    .cast = cast,
                    .t = t,
                    .hang = hang,
                    .hit = hit,
                    .born = born,
                    .from = .{ muzzle[0] + 3, muzzle[1] },
                };
                try under[level - 1](c, scene);
                if (after == null or after.? > 2) pieces.ion_back(c, cast, pose, t, charge);
                if (pose.x > 0) cyborg_ideas.body(c, cast, pose, pieces.tint(cast, pose, charge));
                if (t < born and t >= 5) gather(c, cast.mark("fist", pose), t);
                if (t >= born and t < born + 3) form_fx.star(
                    c,
                    muzzle[0] + 4,
                    muzzle[1],
                    7 - float(t - born) * 2,
                    4 - float(t - born),
                    &.{ .snow, .sky },
                );
                try over[level - 1](c, scene);
                if (after) |age| pieces.streak(c, .{
                    hang[0] - set.r * 0.5, @max(hang[1], fist[1]) + 1,
                }, 16 + set.r, age, pieces.violet);
                pieces.ion_front(c, cast, pose, t, charge);
                skid(c, pose.x, after);
            }
        }
    }.draw;
}

const Scene = struct { cast: Cast, t: usize, hang: [2]f64, hit: usize, born: usize, from: [2]f64 };

const under = [3]fn (Canvas, Scene) anyerror!void{ under_needle, under_stone, under_storm };
const over = [3]fn (Canvas, Scene) anyerror!void{ needle, stone, storm };

fn gather(c: Canvas, at: [2]f64, t: usize) void {
    form_fx.converge(c, t, 4, 6, 9, at[0], at[1], 3, &.{ .snow, .sky }, 4);
    c.disc(at[0], at[1], 1.4, .sky, 1);
    c.put(at[0], at[1], .snow);
}

// the feet are planted: they only grind the earth out behind them
fn skid(c: Canvas, x: f64, after: ?usize) void {
    const age = after orelse return;
    if (age > 14) return;
    for (0..3) |k| {
        const back = 4 + float(k) * 3 + float(age) * (0.5 + 0.2 * float(k));
        const rise = float(k) * 0.8 + float(age) * 0.12;
        const spent = float(age) / 15;
        pieces.puff(c, x - back, ground - 1 - rise, 2.6 - float(k) * 0.4, spent, pieces.earth);
    }
}

/// where the ball stands while it hangs: shot out fast, slowing, a slow breath
fn standing(s: Scene) [2]f64 {
    const age = s.t - s.born;
    const u = ease.out(.cubic, @min(1, float(age + 1) / 12));
    const breath = if (age > 12) @round(@sin(float(age - 12) * 0.2) * 1.2) else 0;
    return .{ pieces.mix(s.from[0], s.hang[0], u), pieces.mix(s.from[1], s.hang[1], u) + breath };
}

fn core(c: Canvas, at: [2]f64, r: f64, t: usize) void {
    const beat: f64 = if (t % 4 < 2) 0.5 else 0;
    c.disc(at[0], at[1], r + 1, .navy, 1);
    c.disc(at[0], at[1], r, .blue, 1);
    c.disc(at[0] - 0.4, at[1] - 0.4, r * 0.66 + beat, .sky, 1);
    c.disc(at[0] - 0.5, at[1] - 0.5, r * 0.36 + beat, .snow, 1);
}

// level 1: one ring round a small core; the core leaves as a needle, the ring stays behind and
// comes to rest like a coin

const lone_mob = 128;
const needle_speed = 13;

fn needle_hits(s: Scene) usize {
    return s.hit + 2 + @as(usize, @intFromFloat((lone_mob - 10 - s.hang[0]) / needle_speed));
}

fn under_needle(c: Canvas, s: Scene) !void {
    if (s.t >= s.born and s.t < s.hit) pieces.shine(c, standing(s)[0], 14, .sky);
    const hit = needle_hits(s);
    const blows: []const cyborg_ideas.Blow = &.{.{ .at = hit, .push = 9 }};
    const x = try cyborg_ideas.crab(c, s.cast, s.t, lone_mob, blows);
    if (since(s.t, hit)) |age| if (age < 20 and age > 2) {
        const at = [2]f64{ x, ground - 8 };
        pieces.crackle(c, at, age, if (age < 10) 3 else 1, &.{ .snow, .sky });
    };
}

fn needle(c: Canvas, s: Scene) !void {
    if (s.t < s.born) return;
    const age = since(s.t, s.hit) orelse {
        const at = standing(s);
        const how: pieces.Ring = .{
            .r = 7.5,
            .turn = float(s.t) * 0.23,
            .tilt = 0.5,
            .thick = 2,
        };
        pieces.ring(c, at[0], at[1], how, .back);
        core(c, at, 3.2, s.t);
        pieces.ring(c, at[0], at[1], how, .front);
        return;
    };
    coin(c, s.hang, age);
    const hit = needle_hits(s);
    if (age < 2) {
        form_fx.oval(c, s.hang[0], s.hang[1], 3.4, 10, .navy, 1);
        form_fx.oval(c, s.hang[0], s.hang[1], 2.4, 8.6, .sky, 1);
        form_fx.oval(c, s.hang[0], s.hang[1], 1.4, 7, .snow, 1);
        return;
    }
    // it goes in, stands still a breath, and leaves on the far side
    const inside = s.t >= hit and s.t < hit + 3;
    const flown = age - 1 - @min(3, s.t -| hit);
    const x = s.hang[0] + float(flown) * needle_speed;
    if (!inside and x < 230) dart(c, x, s.hang[1], @min(38, x - s.hang[0]), s.t);
    if (age < 12) for (0..5) |k| {
        if (age < 3 + k or age > 7 + k) continue;
        const from = s.hang[0] + 8 + float(k) * 13;
        const y = s.hang[1] + pieces.jitter(k, 2) * 2;
        const skin: Color = if (age > 5 + k) .navy else .blue;
        pieces.bolt(c, .{ from, y }, .{ from + 10, y }, s.t / 2 + k, 3, &.{ .sky, skin });
    };
    if (since(s.t, hit)) |gone| pierced(c, .{ lone_mob - 9, s.hang[1] }, gone);
}

/// a needle of light, its front clean, its rear a comb
fn dart(c: Canvas, x: f64, y: f64, long: f64, t: usize) void {
    for (0..7) |row| {
        const dy = float(row) - 3;
        const off = @abs(dy);
        const front = 3 - off * off * 1.1;
        const rear = long * (1 - off * 0.24) * (0.55 + 0.45 * noise(row, t));
        var d: f64 = 0;
        while (d < rear) : (d += 1) {
            const deep = off + d / long * 2.6;
            const shade: usize = @intFromFloat(@min(3, @max(0, deep - 0.4)));
            c.put(x + front - d, y + dy, pieces.ion[shade]);
        }
    }
}

/// the hit of the needle: out of the far side in a fan of splinters
fn pierced(c: Canvas, at: [2]f64, age: usize) void {
    if (age > 9) return;
    const go = ease.out(.cubic, float(age + 1) / 9);
    for (0..7) |k| {
        const a = -0.7 + float(k) * 0.23 + pieces.jitter(k, 4) * 0.1;
        const long = (if (k % 3 == 0) @as(f64, 11) else 6) * (1 - go * 0.8);
        const d = 16 + go * (12 + 8 * noise(k, 9));
        const x = at[0] + @cos(a) * d;
        const y = at[1] + @sin(a) * d;
        if (y > ground) continue;
        form_fx.ray(c, x, y, a, long, &.{ .sky, .snow });
    }
    if (age < 3) form_fx.star(c, at[0], at[1], 9 - float(age) * 3, 11 - float(age) * 3, &.{
        .snow, .snow, .sky, .blue,
    });
}

/// the ring knocked off its core: up, down, a bounce, a spin that sinks and rattles out
fn coin(c: Canvas, from: [2]f64, age: usize) void {
    const fall = 9;
    const hop = 8;
    const a = float(age);
    const lying = 62;
    if (age > lying + 12) return;
    const r = 7.5;
    var x = from[0] + 6 + @min(a, fall + hop) * 0.7;
    var y = from[1];
    var tilt: f64 = 0.4 + a * 0.5;
    if (age < fall) {
        y += -1.6 * a + 0.32 * a * a;
        y = @min(y, ground - 4);
    } else if (age < fall + hop) {
        const u = (a - fall) / hop;
        y = ground - 5 - 14 * u * (1 - u);
    } else {
        const u = @min(1, (a - fall - hop) / (lying - fall - hop));
        tilt = std.math.pi / 2.0 * ease.out(.cubic, u) * 0.96;
        y = ground - 1 - @cos(tilt) * 6;
        x += @sin(a * (0.2 + u * 0.5)) * 1.2 * (1 - u);
    }
    if (age > lying and noise(age, 2) < 0.4) return;
    const spin = if (age < fall + hop) a * 0.4 else a * (0.45 + 0.5 * a / lying);
    const how: pieces.Ring = .{ .r = r, .turn = spin, .tilt = tilt, .thick = 2 };
    form_fx.shade(c, x, ground + 1, 5);
    pieces.ring(c, x, y, how, .back);
    pieces.ring(c, x, y, how, .front);
}

// level 2: two rings; the backfist claps them shut into a toothed wheel, it skips off the ground,
// off one crab and down on the next, and the current jumps back between the two

const near_mob = 98;
const far_mob = 146;
const bounce = 5;
const first = 9;
const second = 26;

fn under_stone(c: Canvas, s: Scene) !void {
    if (s.t >= s.born and s.t < s.hit) pieces.shine(c, standing(s)[0], 18, .sky);
    if (since(s.t, s.hit)) |age| {
        if (age > bounce and age < 50) scorch(c, stone_at(s, bounce)[0], 5, age - bounce);
        if (age > second and age < 60) scorch(c, far_mob - 2, 8, age - second);
    }
    const one = [_]cyborg_ideas.Blow{
        .{ .at = s.hit + first, .push = 5 }, .{ .at = s.hit + second + 7, .push = 3 },
    };
    const two = [_]cyborg_ideas.Blow{.{ .at = s.hit + second, .push = 6 }};
    _ = try cyborg_ideas.crab(c, s.cast, s.t, near_mob, &one);
    _ = try cyborg_ideas.crab(c, s.cast, s.t, far_mob, &two);
}

fn scorch(c: Canvas, x: f64, half: f64, age: usize) void {
    const hot: Color = if (age < 5) .sky else .navy;
    var d = -half;
    while (d <= half) : (d += 1) {
        const w = 1 - @abs(d) / half;
        const seed: usize = @intFromFloat(d + half);
        if (noise(seed, 5) + w * 0.8 < float(age) / 34) continue;
        c.put(x + d, ground, if (w > 0.3) hot else .rust);
        if (w > 0.4) c.put(x + d + 1, ground + 1, .wine);
    }
}

fn stone_at(s: Scene, age: usize) [2]f64 {
    const a = float(age);
    const low = ground - 7;
    const touch = near_mob - 28;
    if (age <= bounce) {
        const u = a / bounce;
        return .{ pieces.mix(s.hang[0], touch, u), pieces.mix(s.hang[1], low, u * u) };
    }
    if (age <= first) {
        const u = (a - bounce) / (first - bounce);
        return .{ pieces.mix(touch, near_mob - 9, u), pieces.mix(low, ground - 15, u) };
    }
    const u = (a - first) / (second - first);
    const rise = 4 * u * (1 - u);
    // up fast, a long hang, down fast
    const over_x = pieces.mix(u, ease.out(.cubic, u), 0.35);
    return .{
        pieces.mix(near_mob - 9, far_mob - 2, over_x),
        pieces.mix(ground - 15, ground - 16, u) - 25 * std.math.pow(f64, rise, 0.75),
    };
}

fn stone(c: Canvas, s: Scene) !void {
    if (s.t < s.born) return;
    const age = since(s.t, s.hit) orelse {
        const at = standing(s);
        cage(c, at, s.t, 9.5, .back);
        core(c, at, 4, s.t);
        for (0..2) |k| {
            const a = float(s.t / 2) * 1.9 + float(k) * 2.6;
            const to = [2]f64{ at[0] + @cos(a) * 9, at[1] + @sin(a) * 9 };
            pieces.bolt(c, at, to, s.t / 2 + k, 2.5, &.{ .snow, .sky });
        }
        cage(c, at, s.t, 9.5, .front);
        return;
    };
    if (age < second) {
        for (1..6) |k| {
            const back = 6 - k;
            if (age < back + 2) continue;
            const on = stone_at(s, age - back);
            const next = stone_at(s, age - back + 1);
            const skin: Color = if (back > 3) .navy else .blue;
            pieces.bolt(c, on, next, k + s.t, 2, &.{ if (back > 2) .blue else .sky, skin });
            if (back < 3) form_fx.loop(c, on[0], on[1], 7.5, 7.5, skin, 7, float(s.t + k));
        }
        const pressed: f64 = if (age == bounce or age == bounce + 1) 1.25 else 1;
        const flat: f64 = if (age < 2) 0.45 else pressed;
        wheel(c, stone_at(s, age), age, flat);
    }
    for ([3]usize{ bounce, first, second }, 0..) |at, k| if (since(age, at)) |gone| {
        const on = stone_at(s, at);
        const foot = if (k == 1) on[1] else ground;
        splash(c, .{ on[0], foot }, gone, if (k == 2) 17 else 9, k);
        if (k != 1) pieces.clods(c, .{ on[0], ground - 1 }, gone, 4 + k * 2, 2.6, 7 + k);
    };
    if (since(age, second)) |gone| {
        if (gone < 24) pieces.crackle(c, .{ far_mob + 4, ground - 8 }, gone, 2, &.{ .snow, .sky });
        // the current looks for the crab it left
        if (gone > 4 and gone < 13) {
            const from = [2]f64{ far_mob - 6, ground - 12 };
            const to = [2]f64{ near_mob + 10, ground - 12 };
            const lanes: []const Color = if (gone < 11) &.{ .snow, .sky } else &.{ .sky, .blue };
            pieces.bolt(c, from, to, gone / 2, 7, lanes);
            if (gone < 9) pieces.bolt(c, from, to, gone / 2 + 40, 9, &.{ .sky, .blue });
        }
        if (gone > 6 and gone < 22) {
            pieces.crackle(c, .{ near_mob + 7, ground - 8 }, gone, 2, &.{ .snow, .sky });
        }
        for (0..2) |k| {
            const side: f64 = if (k == 0) -1.9 else -0.9;
            const go = pieces.flung(.{ far_mob, ground - 18 }, side, 3.2, 0.3, float(gone));
            if (go.lies and gone > 34 + k * 5) continue;
            const how: pieces.Ring = .{
                .r = 9 - float(k) * 3,
                .turn = float(gone) * 0.5,
                .tilt = if (go.lies) 1.45 else float(gone) * 0.6,
                .thick = 2,
            };
            const y = if (go.lies) ground - 1 else @min(go.at[1], ground - 4);
            pieces.ring(c, go.at[0], y, how, .back);
            pieces.ring(c, go.at[0], y, how, .front);
        }
    }
}

fn cage(c: Canvas, at: [2]f64, t: usize, r: f64, side: pieces.Side) void {
    const outer: pieces.Ring = .{ .r = r, .turn = float(t) * 0.16, .tilt = 0.7, .thick = 2 };
    const inner: pieces.Ring = .{
        .r = r - 3.2,
        .turn = -float(t) * 0.27,
        .tilt = -0.8,
        .lit = .{ .snow, .orange },
    };
    pieces.ring(c, at[0], at[1], outer, side);
    pieces.ring(c, at[0], at[1], inner, side);
}

/// the rings clapped shut: a saw of brass, its teeth raked, the core its hub
fn wheel(c: Canvas, at: [2]f64, age: usize, flat: f64) void {
    const turn = float(age) * 0.55;
    const tall = if (flat < 1) 1.15 else 1 / flat;
    form_fx.oval(c, at[0], at[1], 8.2 * flat, 8.2 * tall, .ink, 1);
    for (0..7) |k| {
        const a = turn + float(k) * std.math.tau / 7;
        for (0..4) |d| {
            const r = 7 + float(d) * 1.2;
            const b = a - float(d) * 0.14;
            const x = at[0] + @cos(b) * r * flat;
            const y = at[1] + @sin(b) * r * tall;
            c.put(x, y, if (d == 3) .snow else .orange);
            c.put(x + 1, y, if (d > 1) .orange else .rust);
        }
    }
    form_fx.oval(c, at[0], at[1], 6.8 * flat, 6.8 * tall, .rust, 1);
    form_fx.oval(c, at[0] - 0.7, at[1] - 0.7, 5.8 * flat, 5.8 * tall, .orange, 1);
    form_fx.oval(c, at[0], at[1], 4.8 * flat, 4.8 * tall, .navy, 1);
    form_fx.oval(c, at[0], at[1], 4 * flat, 4 * tall, .blue, 1);
    for (0..3) |k| {
        const a = turn * 1.4 + float(k) * std.math.tau / 3;
        form_fx.ray(c, at[0], at[1], a, 5 * flat, &.{ .snow, .sky });
    }
    c.disc(at[0], at[1], 1.5, .snow, 1);
}

/// current thrown off a blow: unequal forks out of one point, whole for two frames, then eaten
/// from the root
fn splash(c: Canvas, at: [2]f64, age: usize, reach: f64, seed: usize) void {
    if (age > 7) return;
    const eaten = float(age -| 2) / 6;
    for (0..7) |k| {
        const a = -std.math.pi * (0.06 + 0.88 * float(k) / 6) + pieces.jitter(k, seed) * 0.12;
        const long = reach * (0.55 + noise(k, seed + 3)) * (1 + float(age) * 0.07);
        const from = [2]f64{ at[0] + @cos(a) * long * eaten, at[1] + @sin(a) * long * eaten };
        const to = [2]f64{ at[0] + @cos(a) * long, at[1] + @sin(a) * long };
        const lanes: []const Color = if (age < 4) &.{ .snow, .sky } else &.{ .sky, .blue };
        pieces.bolt(c, from, to, seed + k + age / 2, 2.2, lanes);
    }
    if (age < 2) c.disc(at[0], at[1] - 1, reach * 0.3, .snow, 1);
}

// level 3: a caught storm in three rings; the hook bursts them, the storm rolls out slow, then
// faster and faster on legs of lightning, through all three, and goes off as a tree of light

const herd = [3]f64{ 96, 124, 152 };
const rolled = 22;
const eye = [3]Color{ .pink, .purple, .navy };

fn rolled_to(s: Scene, age: usize) f64 {
    const u = @min(1, float(age) / rolled);
    return s.hang[0] + (herd[2] + 2 - s.hang[0]) * (0.12 * u + 0.88 * u * u * u);
}

fn passes(s: Scene, x: f64) usize {
    var age: usize = 0;
    while (rolled_to(s, age) < x - 8 and age < rolled) age += 1;
    return s.hit + age;
}

fn under_storm(c: Canvas, s: Scene) !void {
    const swell = @min(1, float(s.t -| s.born) / 26);
    if (s.t >= s.born) if (since(s.t, s.hit)) |age| {
        const x = rolled_to(s, @min(age, rolled));
        const left = if (age > rolled + 14) 1 - float(age - rolled - 14) / 14 else 1;
        if (left > 0) pieces.gloom(c, x, 34 * left);
        furrow(c, s.hang[0] - 2, x, age);
        shards(c, s.hang, age, true);
    } else {
        const x = standing(s)[0];
        pieces.gloom(c, x, 30 * swell);
        lifted(c, .{ x, s.hang[1] }, s.t, swell, false);
    };
    for (herd) |x| {
        const at = passes(s, x);
        const last = s.hit + rolled + 1;
        const both = [_]cyborg_ideas.Blow{
            .{ .at = at, .push = 5 },
            .{ .at = @max(last, at + 9), .push = if (x == herd[2]) 9 else 3 },
        };
        _ = try cyborg_ideas.crab(c, s.cast, s.t, x, &both);
    }
}

fn furrow(c: Canvas, from: f64, to: f64, age: usize) void {
    var x = from;
    while (x < to) : (x += 1) {
        const seed: usize = @intFromFloat(@max(0, x));
        const rough = noise(seed / 2, 8);
        if (rough + 0.8 < float(age) / 40) continue;
        c.put(x, ground, .wine);
        c.put(x, ground + 1, if (rough > 0.4) .rust else .wine);
        if (rough > 0.6) c.put(x, ground - 1, .rust);
        if (rough > 0.5 and age < 34) c.put(x, ground + 2, .wine);
    }
}

/// grass and lumps of earth carried round and up; `front` those before the ball
fn lifted(c: Canvas, at: [2]f64, t: usize, swell: f64, front: bool) void {
    for (0..11) |k| {
        const climb = @mod(float(t) * 0.022 + float(k) / 11, 1);
        const a = float(t) * 0.17 + float(k) * 2.4;
        if ((@sin(a) > 0) != front) continue;
        const wide = (17 - climb * 7) * swell;
        const x = at[0] + @cos(a) * wide;
        const y = ground - climb * 34 * swell + @sin(a) * 3;
        if (k % 3 == 0) {
            pieces.clod(c, .{ x, y }, k + t / 4, k % 2 == 0);
        } else {
            pieces.sliver(c, .{ x, y }, a * 1.7, 3, &.{ .navy, .lime });
        }
    }
}

fn thunderhead(c: Canvas, at: [2]f64, t: usize, r: f64) void {
    for (0..7) |k| {
        const a = float(k) * std.math.tau / 7 + float(t) * 0.11;
        const w = r * (0.42 + 0.14 * noise(k, 3));
        pieces.puff(c, at[0] + @cos(a) * r * 0.62, at[1] + @sin(a) * r * 0.6, w, 0, eye);
    }
    pieces.puff(c, at[0], at[1], r * 0.72, 0, .{ .pink, .purple, .purple });
    const flash = noise(t / 2, 6) > 0.45;
    c.disc(at[0], at[1], r * 0.36, .pink, 1);
    c.disc(at[0], at[1], r * (if (flash) @as(f64, 0.3) else 0.2), .peach, 1);
    c.disc(at[0], at[1], r * (if (flash) @as(f64, 0.22) else 0.1), .snow, 1);
    for (0..3) |k| {
        const a = noise(k, t / 2) * std.math.tau;
        const to = [2]f64{ at[0] + @cos(a) * r * 1.05, at[1] + @sin(a) * r };
        pieces.bolt(c, at, to, t / 2 + k, 3, &.{ .snow, .pink });
    }
}

fn triple(c: Canvas, at: [2]f64, t: usize, side: pieces.Side) void {
    for (0..3) |k| {
        const how: pieces.Ring = .{
            .r = 13 - float(k) * 2.6,
            .turn = float(t) * ([3]f64{ 0.13, -0.19, 0.27 })[k],
            .tilt = ([3]f64{ 0.35, 1.0, -0.6 })[k],
            .thick = if (k == 2) 1 else 2,
            .lit = if (k == 1) .{ .snow, .orange } else .{ .snow, .sand },
        };
        pieces.ring(c, at[0], at[1], how, side);
    }
}

fn storm(c: Canvas, s: Scene) !void {
    if (s.t < s.born) return;
    const swell = @min(1, float(s.t - s.born) / 26);
    const age = since(s.t, s.hit) orelse {
        const at = standing(s);
        const r = 4 + 5.5 * swell;
        if (s.t % 7 < 3 and swell > 0.4) {
            const beat = s.t / 7;
            const to = [2]f64{ at[0] + pieces.jitter(beat, 1) * 20, ground };
            pieces.bolt(c, at, to, beat + s.t % 7 / 2, 5, &.{ .snow, .pink });
            form_fx.star(c, to[0], to[1], 4, 2, &.{ .snow, .peach });
        }
        triple(c, at, s.t, .back);
        thunderhead(c, at, s.t, r);
        triple(c, at, s.t, .front);
        lifted(c, .{ at[0], s.hang[1] }, s.t, swell, true);
        return;
    };
    shards(c, s.hang, age, false);
    if (age < 3) {
        form_fx.oval(c, s.hang[0], s.hang[1], 7, 17, .purple, 1);
        form_fx.oval(c, s.hang[0], s.hang[1], 5.5, 15, .pink, 1);
        form_fx.oval(c, s.hang[0], s.hang[1], 4, 12.5, .snow, 1);
        for (0..6) |k| {
            const a = -1.2 + float(k) * 0.48;
            const to = [2]f64{ s.hang[0] + @cos(a) * 26, s.hang[1] + @sin(a) * 24 };
            pieces.bolt(c, s.hang, to, k + age, 4, &.{ .snow, .peach });
        }
        return;
    }
    if (age <= rolled) {
        const x = rolled_to(s, age);
        const speed = x - rolled_to(s, age - 1);
        const r = 10 + float(age) * 0.12;
        const at = [2]f64{ x, ground - 15 };
        for (0..9) |k| {
            const back = 5 + float(k) * (1.5 + speed * 0.35);
            if (x - back < s.hang[0]) continue;
            const y = at[1] + pieces.jitter(k, 4) * 6 + 2;
            const w = 5.5 - float(k) * 0.4;
            pieces.puff(c, x - back, y, w, 0.3 + float(k) * 0.08, eye);
        }
        thunderhead(c, at, s.t, r);
        // it walks on lightning
        for (0..3) |k| {
            const beat = age / 2;
            const foot = x + ([3]f64{ -13, 3, 15 })[(k + beat) % 3] + pieces.jitter(beat, k) * 3;
            const lanes: []const Color = if (k == 2) &.{ .peach, .purple } else &.{ .snow, .pink };
            const hip = [2]f64{ x + (foot - x) * 0.3, at[1] + 6 };
            pieces.bolt(c, hip, .{ foot, ground }, beat + k, 3, lanes);
            c.put(foot - 1, ground, .snow);
            c.put(foot + 1, ground, .snow);
        }
        pieces.clods(c, .{ x - 8, ground - 1 }, age % 6, 3, 2.4, age / 6);
    }
    for (herd) |mob| if (since(s.t, passes(s, mob))) |gone| if (gone < 6) {
        const seed: usize = @intFromFloat(mob);
        const lanes: []const Color = if (gone < 3) &.{ .snow, .peach } else &.{ .pink, .purple };
        const sky = [2]f64{ mob + pieces.jitter(seed, 1) * 8, 0 };
        pieces.bolt(c, sky, .{ mob, ground - 8 }, seed + gone / 2, 5, lanes);
        const beside = [2]f64{ mob + 1, ground - 8 };
        if (gone < 3) pieces.bolt(c, .{ sky[0] + 1, 0 }, beside, seed + gone / 2, 5, &.{.snow});
    };
    if (since(age, rolled + 1)) |gone| tree(c, .{ herd[2] + 2, ground }, gone);
}

/// the storm let go of at once: a trunk of light up out of the ground, its boughs, then clouds
fn tree(c: Canvas, at: [2]f64, age: usize) void {
    if (age < 9) for (0..9) |k| {
        const a = -std.math.pi / 2.0 + (float(k) - 4) * 0.36;
        const tall = (if (k % 2 == 0) @as(f64, 50) else 32) * (1 - 0.35 * @abs(float(k) - 4) / 4);
        const eaten = float(age -| 3) / 6;
        const lanes: []const Color = if (age < 4) &.{ .snow, .peach } else &.{ .peach, .purple };
        const from = [2]f64{ at[0] + @cos(a) * tall * eaten, at[1] + @sin(a) * tall * eaten };
        const to = [2]f64{ at[0] + @cos(a) * tall, at[1] + @sin(a) * tall };
        pieces.bolt(c, from, to, k + age / 2, 5, lanes);
    };
    if (age < 4) pieces.spikes(c, .{ at[0], at[1] - 8 }, 21 - float(age) * 3, age / 2, &.{
        .snow, .snow, .peach, .pink, .purple,
    });
    if (age >= 3 and age < 32) for (0..9) |k| {
        const go = ease.out(.cubic, @min(1, float(age - 2) / 16));
        const a = -std.math.pi * noise(k, 14);
        const far = 5 + go * (9 + 15 * noise(k, 15));
        const x = at[0] + @cos(a) * far;
        const y = at[1] - 3 + @sin(a) * far * 0.8 - float(age) * 0.3;
        const spent = float(age) / 34 + 0.25 * noise(k, 2);
        pieces.puff(c, x, y, 3 + 4 * noise(k, 16), spent, eye);
    };
    pieces.clods(c, .{ at[0], at[1] - 2 }, age, 9, 4.2, 3);
}

/// the three rings in pieces: thrown ahead, turning, they come down and stand in the ground
fn shards(c: Canvas, from: [2]f64, age: usize, lying: bool) void {
    for (0..7) |k| {
        const angle = -1.6 + 1.35 * noise(k, 11);
        const go = pieces.flung(from, angle, 3.6 + 4 * noise(11, k), 0.26, float(age));
        if (go.lies != lying or (lying and age > 44 + k * 4)) continue;
        const turn = if (lying) -0.9 + 1.7 * noise(k, 1) else float(age) * 0.5 + float(k);
        const y = if (lying) ground - 1 - 2 * noise(k, 6) else go.at[1];
        const r = 5 + 4 * noise(k, 9);
        pieces.shell(c, .{ go.at[0], y }, turn, r, .{ .snow, .sand, .wine });
    }
}
