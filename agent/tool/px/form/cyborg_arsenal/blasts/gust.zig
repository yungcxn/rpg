//! the cannon's heavies without a shot: the clap of air, the marble that draws the world in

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
const start_of = cyborg_ideas.start_of;
const ground = form_fx.ground;

const clap_keys = [_]Key{
    .{ .move = "idle", .hold = 10 },
    .{ .move = "cn_push", .frame = 0, .hold = 6 },
    .{ .move = "cn_clap", .frame = 0, .hold = 14, .go = -2 },
    .{ .move = "cn_clap", .frame = 1, .hold = 3, .go = 4 },
    .{ .move = "cn_clap", .frame = 2, .hold = 9, .go = -13, .out = .cubic },
    .{ .move = "cn_clap", .frame = 3, .hold = 4, .go = -1 },
    .{ .move = "cn_clap", .frame = 2, .hold = 7, .go = -7, .out = .cubic },
    .{ .move = "cn_clap", .frame = 3, .hold = 10 },
    .{ .move = "cn_push", .frame = 2, .hold = 6 },
} ++ cyborg_ideas.stand("idle", 5);

/// nothing is shot but the air: the tall grass leans to him while he draws breath, then lies down
/// in a widening wedge and takes the crabs with it; he slides back two steps
pub fn clap(cast: Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(48, &clap_keys);
    const bang = start_of(&clap_keys, 3) + 1;
    const hand = cast.mark("fist", poses[bang]);
    const mouth = [2]f64{ hand[0] + 3, hand[1] };
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const gone = since(t, bang);
        meadow(c, mouth, t, bang, false);
        for ([2]f64{ 96, 128 }, 0..) |x, k| {
            const struck = bang + 2 + k * 2;
            const age = since(t, struck);
            const u = if (age) |a| @min(1, float(a + 1) / 20) else 0;
            const hop = 20 - 6 * float(k);
            try pieces.mob(c, cast, t, .{
                .x = x + (34 - 6 * float(k)) * ease.out(.cubic, u),
                .lift = hop * 4 * u * (1 - u),
                .hurt = if (age) |a| (if (a < 36) a / 4 else null) else null,
                .flash = if (age) |a| a < 2 else false,
            });
        }
        cyborg_ideas.body(c, cast, pose, null);
        if (t >= 16 and gone == null) {
            const at = cast.mark("fist", pose);
            for (0..6) |k| {
                const u = @mod(float(t) * 0.11 + float(k) / 6, 1);
                const a = -0.8 + 1.5 * noise(k, 91);
                const d = 34 * (1 - u) + 4;
                const long = 3 + 7 * (1 - u);
                form_fx.ray(c, at[0] + @cos(a) * d, at[1] + @sin(a) * d * 0.7, a * 0.7, long, &.{
                    .snow, .sky,
                });
            }
        }
        if (gone) |age| {
            front(c, mouth, age);
            for (0..14) |k| {
                const angle = -0.55 + 0.7 * noise(k, 93);
                const go = pieces.flung(mouth, angle, 7 + 9 * noise(k, 94), 0.1, float(age));
                if (go.lies and age > 40 + k) continue;
                const flutter = if (go.lies) 0 else @sin(float(age) * 0.7 + float(k)) * 1.5;
                const color: Color = ([3]Color{ .orange, .red, .lime })[k % 3];
                const on = [2]f64{ go.at[0], go.at[1] + flutter };
                pieces.sliver(c, on, float(age) * 0.4 + float(k), 3, &.{
                    color, .wine,
                });
            }
            pieces.clods(c, .{ mouth[0] + 4, ground - 1 }, age, 6, 3, 95);
            const heel = pose.x - 5;
            const slides = age >= 2 and age < 26;
            if (slides) for (0..3) |k| {
                const spent = float(age) / 26 + float(k) * 0.12;
                const x = heel - 2 - float(k) * 3;
                pieces.puff(c, x, ground - 1 - float(k), 3.4 - float(k) * 0.6, spent, pieces.earth);
            };
            if (age < 60) {
                var x = pose.x + 1;
                while (x < poses[bang].x + 1) : (x += 1) {
                    if (@mod(x, 9) < 2 + float(age) / 12) continue;
                    c.put(x, ground, .wine);
                    c.put(x - 2, ground + 2, .rust);
                }
            }
        }
        meadow(c, mouth, t, bang, true);
    }
}

fn reached(age: usize) f64 {
    return 150 * ease.out(.cubic, @min(1, float(age + 1) / 13));
}

/// the tall grass: a blade leans to the mouth on the breath, lies flat behind the front, gets up
fn meadow(c: Canvas, mouth: [2]f64, t: usize, bang: usize, near: bool) void {
    for (0..66) |k| {
        const x = 4 + float(k) * 2.6 + pieces.jitter(k, 96) * 3;
        const y = 40 + 23 * noise(k, 97);
        if ((y > ground + 1) != near) continue;
        const dx = x - mouth[0];
        const wide = 5 + dx * 0.16;
        const inside = dx > 2 and @abs(y - ground + 1) < wide + 4;
        const drawn = if (t < bang) @max(0, float(t) - 16) / 14 else 0;
        const breeze = @sin(float(t) * 0.12 + x * 0.1) * 0.15;
        var lean = breeze - drawn * @max(0, 1 - @abs(dx) / 90) * 0.9;
        if (since(t, bang)) |age| if (inside and reached(age) > dx) {
            const since_hit = float(age) - dx / 14;
            const up = std.math.clamp((since_hit - 44 - 10 * noise(k, 98)) / 14, 0, 1);
            lean = 1.5 * (1 - up) + 0.12 * @sin(since_hit * 1.6) * (1 - up);
        };
        const tall = 5 + 3 * noise(k, 99);
        for (0..3) |blade| {
            const a = lean + (float(blade) - 1) * 0.35 * (1 - @min(1, @abs(lean)) * 0.7);
            const long = tall * (if (blade == 1) @as(f64, 1) else 0.7);
            const tip = [2]f64{ x + @sin(a) * long, y - @cos(a) * long };
            c.line(x + float(blade) - 1, y, tip[0], tip[1], &.{if (blade == 0) .navy else .lime});
            if (lean > 1 and blade == 1) c.put(tip[0], tip[1], .sand);
        }
        c.put(x, y + 1, .navy);
    }
}

/// the cone of pressure: bowed lines, thick at the bow, broken, running out one after another,
/// torn streaks between them
fn front(c: Canvas, at: [2]f64, age: usize) void {
    if (age < 3) pieces.spikes(c, at, 12 - float(age) * 2, age, pieces.steam[0..2]);
    for (0..5) |k| {
        const born = k * 2;
        const own = since(age, born) orelse continue;
        if (own > 11) continue;
        const d = 8 + reached(own) * (0.95 - float(k) * 0.09);
        const open = 0.62;
        const steps: usize = @intFromFloat(d * 2.4 + 8);
        for (0..steps) |s| {
            const u = float(s) / float(steps - 1) * 2 - 1;
            const cell: usize = @intFromFloat((u + 1) * 7);
            if (noise(cell, k + 101) < (float(own) - 3) / 8) continue;
            const a = u * open;
            const thick = @round((1 - u * u) * 5.4 * (1 - float(own) / 13));
            var w: f64 = 0;
            while (w <= thick) : (w += 1) {
                const x = at[0] + @cos(a) * d - w;
                const y = at[1] + @sin(a) * d * 0.62;
                if (y > ground + 5) continue;
                c.put(x, y, pick: {
                    if (w < 1) break :pick .snow;
                    if (w < 3) break :pick .sky;
                    break :pick .blue;
                });
            }
        }
    }
    if (age < 14) for (0..10) |k| {
        const a = -0.5 + float(k) * 0.11;
        const d = reached(age) * (0.3 + 0.6 * noise(k, 103));
        const from = [2]f64{ at[0] + @cos(a) * d, at[1] + @sin(a) * d * 0.62 };
        const long = 14 * (1 - float(age) / 15);
        if (from[1] < ground + 4) form_fx.ray(c, from[0], from[1], a * 0.62, long, &.{
            .sky, .snow,
        });
    };
}

const marble_keys = [_]Key{
    .{ .move = "idle", .hold = 6 },
    .{ .move = "cn_flick", .frame = 0, .hold = 12 },
    .{ .move = "cn_flick", .frame = 1, .hold = 9 },
    .{ .move = "cn_flick", .frame = 2, .hold = 24 },
    .{ .move = "cn_flick", .frame = 1, .hold = 4 },
    .{ .move = "cn_flick", .frame = 2, .hold = 20 },
    .{ .move = "cn_flick", .frame = 3, .hold = 15, .go = -3, .out = .cubic },
} ++ cyborg_ideas.stand("idle", 4);

/// a black marble, slow as a snail: ground, grass and crabs bend round it and are wound in; his
/// fist closes, it goes out to a point and throws all of it back
pub fn marble(cast: Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(28, &marble_keys);
    const sent = start_of(&marble_keys, 2);
    const shut = start_of(&marble_keys, 6);
    const pop = shut + 6;
    const hand = cast.mark("fist", poses[sent]);
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const run = @min(1, float(t -| sent) / float(shut - sent));
        const at = pieces.between(.{ hand[0] + 4, hand[1] }, .{ 112, ground - 13 }, run);
        const pull = std.math.pow(f64, run, 2.2);
        const out_age = since(t, pop);
        for ([2]f64{ 92, 136 }, 0..) |home, k| {
            const side: f64 = if (k == 0) -1 else 1;
            const back = if (out_age) |age| ease.out(.cubic, @min(1, float(age + 1) / 16)) else 0;
            const u = if (out_age) |age| @min(1, float(age + 1) / 18) else 0;
            const drawn = pieces.mix(home, at[0] + side * 9, pull);
            try pieces.mob(c, cast, t, .{
                .x = if (out_age != null) at[0] + side * (9 + 27 * back) else drawn,
                .lift = if (out_age != null) 14 * (1 - u) + 40 * u * (1 - u) else pull * 11,
                .hurt = pick: {
                    if (out_age) |age| break :pick (if (age < 34) age / 4 else null);
                    if (pull > 0.12) break :pick 3 + (t / 4) % 3;
                    break :pick null;
                },
                .flash = if (out_age) |age| age < 3 else false,
            });
        }
        if (t >= sent and out_age == null) {
            const closing = if (since(t, shut)) |age| float(age + 1) / 6 else 0;
            const reach = 10 + 30 * pull;
            pieces.gloom(c, at[0], reach * 1.1);
            scraps(c, at, t, reach, pull, false);
            wind_in(c, cast.env.arena, at, reach, 4.6 * pull + 0.6, closing);
            arms(c, at, t, reach * (1 - closing * 0.7), pull);
            scraps(c, at, t, reach, pull, true);
            const r = 1.6 + 3 * pull * (1 - closing);
            c.disc(at[0], at[1], r + 2, .purple, 1);
            c.disc(at[0], at[1], r + 1, if (closing > 0 and t % 2 == 0) .snow else .pink, 1);
            c.disc(at[0], at[1], r, .ink, 1);
            c.put(at[0] - r * 0.4, at[1] - r * 0.5, .snow);
        }
        cyborg_ideas.body(c, cast, pose, null);
        if (t >= 6 and t < sent) {
            const held = cast.mark("fist", pose);
            const grow = @min(1.6, float(t - 6) * 0.2);
            c.disc(held[0] + 2, held[1] - 4, grow + 1, .pink, 1);
            c.disc(held[0] + 2, held[1] - 4, grow, .ink, 1);
        }
        if (out_age) |age| burst(c, at, age);
    }
}

/// what is drawn near the marble, wound round it: each px is taken from further out and behind
fn wind_in(
    c: Canvas,
    arena: std.mem.Allocator,
    at: [2]f64,
    reach: f64,
    turn: f64,
    closing: f64,
) void {
    const from = arena.dupe(u8, c.px) catch @panic("oom");
    for (0..c.h) |row| for (0..c.w) |col| {
        const dx = float(col) - at[0];
        const dy = float(row) - at[1];
        const d = std.math.hypot(dx, dy) / reach;
        if (d >= 1) continue;
        const a = std.math.atan2(dy, dx) - turn * std.math.pow(f64, 1 - d, 2.4);
        const far = std.math.pow(f64, d, 1 - 0.35 * @min(1, turn / 5) - 0.4 * closing) * reach;
        const x: i64 = @intFromFloat(@round(at[0] + @cos(a) * far));
        const y: i64 = @intFromFloat(@round(at[1] + @sin(a) * far));
        if (x < 0 or y < 0 or x >= c.w or y >= c.h) continue;
        c.px[row * c.w + col] = from[@as(usize, @intCast(y)) * c.w + @as(usize, @intCast(x))];
    };
}

fn arms(c: Canvas, at: [2]f64, t: usize, reach: f64, pull: f64) void {
    if (pull < 0.03) return;
    const colors = [_]Color{ .snow, .peach, .pink, .purple, .purple };
    for (0..3) |k| {
        const steps: usize = @intFromFloat(reach * 2);
        for (0..steps) |s| {
            const u = float(s) / float(steps);
            if (u > 0.4 and noise(s / 4 + t / 2, k) < u - 0.2) continue;
            const a = float(k) * std.math.tau / 3 - float(t) * 0.3 + u * 3.4;
            const r = 4 + u * reach * 0.8;
            const x = at[0] + @cos(a) * r;
            const y = at[1] + @sin(a) * r * 0.8;
            c.put(x, y, colors[@intFromFloat(u * 4.9)]);
            if (u < 0.5) c.put(x, y + 1, .purple);
        }
    }
}

fn scraps(c: Canvas, at: [2]f64, t: usize, reach: f64, pull: f64, before: bool) void {
    if (pull < 0.05) return;
    for (0..12) |k| {
        const u = @mod(float(t) * 0.02 + float(k) / 12, 1);
        const a = float(k) * 2.4 - float(t) * (0.1 + 0.2 * u);
        if ((@sin(a) > 0) != before) continue;
        const r = reach * (1.05 - u * 0.85);
        const on = [2]f64{ at[0] + @cos(a) * r, at[1] + @sin(a) * r * 0.6 };
        if (k % 3 == 0) {
            pieces.clod(c, on, k + t / 4, u < 0.5);
        } else pieces.sliver(c, on, a + 1.6, 4 - u * 2, &.{ .navy, .lime });
    }
}

fn burst(c: Canvas, at: [2]f64, age: usize) void {
    if (age < 5) pieces.spikes(c, at, 30 - float(age) * 4.5, age / 2, &.{
        .snow, .snow, .peach, .pink, .purple,
    });
    if (age >= 1 and age < 12) for (0..3) |k| {
        const r = 14 + 26 * ease.out(.cubic, float(age) / 12) - float(k) * 3;
        for (0..5) |part| {
            const a = float(part) * 1.257 + 0.5 * noise(part, k) + float(k) * 0.3;
            const long = 0.75 * (1 - float(age) / 12);
            for (0..12) |s| {
                const b = a + float(s) / 12 * long;
                const y = at[1] + @sin(b) * r * 0.8;
                if (y > ground + 4) continue;
                c.put(at[0] + @cos(b) * r, y, ([3]Color{ .snow, .pink, .purple })[k]);
            }
        }
    };
    if (age > 3) pieces.clods(c, at, age - 2, 14, 5, 111);
    for (0..10) |k| {
        const go = pieces.flung(at, noise(k, 112) * std.math.tau, 5, 0.2, float(age));
        if (age < 3 or (go.lies and age > 34 + k)) continue;
        pieces.sliver(c, go.at, if (go.lies) 0.2 else float(age + k) * 0.5, 4, &.{ .lime, .navy });
    }
}
