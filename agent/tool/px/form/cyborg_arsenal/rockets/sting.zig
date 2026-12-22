//! flat into the crab: they stick, burn down to the nose and go off one by one behind his back

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const flight = @import("flight.zig");
const burst = @import("burst.zig");
const mount = @import("mount.zig");
const salvo = @import("salvo.zig");

const Color = palette.Color;
const Key = cyborg_ideas.Key;
const float = form_fx.float;
const noise = form_fx.noise;
const since = cyborg_ideas.since;
const ground = form_fx.ground;

const looks = [3]flight.Look{
    .{
        .long = 8,
        .half = 0.9,
        .nose = 4,
        .fin = 1.3,
        .hull = .{ .sky, .blue },
        .tip = .snow,
        .vane = .red,
    },
    .{
        .long = 10,
        .half = 0.9,
        .nose = 5,
        .fin = 1.8,
        .hull = .{ .sky, .blue },
        .tip = .snow,
        .vane = .red,
        .band = .sand,
    },
    .{
        .long = 12,
        .half = 1.4,
        .nose = 6,
        .fin = 1.8,
        .sweep = 2,
        .hull = .{ .sky, .blue },
        .tip = .snow,
        .vane = .red,
        .band = .orange,
    },
};

const gap = 4;
const fly = 11;
// where in the shell each one sits, from the crab's middle and the ground, and its heading
const seats = [5][3]f64{
    .{ -10, 9, 0 }, .{ -7, 14, 22.5 }, .{ -8, 5, 0 }, .{ -9, 8, 0 }, .{ -6, 13, 22.5 },
};
const boom_from = [3]usize{ 76, 80, 85 };
const boom_after = [5]usize{ 0, 6, 11, 15, 18 };

fn keys(comptime level: usize) []const Key {
    const count = mount.counts(level);
    var out: []const Key = &mount.opening;
    out = out ++ &[_]Key{.{ .move = "rk_low", .frame = 0, .hold = 4 }};
    for (0..count) |_| out = out ++ &[_]Key{
        .{ .move = "rk_low", .frame = 1, .hold = 2 },
        .{ .move = "rk_low", .frame = 2, .hold = gap - 2, .go = -1 },
    };
    out = out ++ &[_]Key{
        .{ .move = "rk_low", .frame = 2, .hold = 5 },
        .{ .move = "rk_low", .frame = 3, .hold = 5 },
    };
    return out;
}

const away = [_]Key{
    .{ .move = "walk", .frame = 1, .hold = 4, .go = -4 },
    .{ .move = "walk", .frame = 2, .hold = 4, .go = -3 },
};

// he stands with his back to it until the last has gone, then turns and comes back
fn plan(comptime level: usize) []const Key {
    const count = mount.counts(level);
    const before = keys(level) ++ &away;
    const until = boom_from[level - 1] + boom_after[count - 1] + 9;
    const stood = cyborg_ideas.start_of(before, before.len);
    const home = float(count) + 7;
    const blown = boom_from[level - 1] - stood;
    return before ++ &[_]Key{
        .{ .move = "idle", .frame = 0, .hold = blown },
        .{ .move = "rk_low", .frame = 4, .hold = until - stood - blown, .go = -2 },
        .{ .move = "walk", .frame = 1, .hold = 4, .go = home / 2 },
        .{ .move = "walk", .frame = 2, .hold = 4, .go = home / 2 + 2 },
    } ++ &cyborg_ideas.stand("idle", 6);
}

pub fn draw(comptime level: usize) fn (cyborg_ideas.Cast, []Canvas) anyerror!void {
    return struct {
        const count = mount.counts(level);
        const look = looks[level - 1];

        fn draw(cast: cyborg_ideas.Cast, out: []Canvas) anyerror!void {
            const moves = comptime plan(level);
            const first = mount.ready + 4;
            const turned = comptime cyborg_ideas.start_of(moves, keys(level).len);
            const back = comptime cyborg_ideas.start_of(moves, keys(level).len + away.len + 2);
            var spent: [count]usize = undefined;
            for (&spent, 0..) |*gone, i| gone.* = first + i * gap;
            var act: mount.Act = .{
                .cast = cast,
                .level = level,
                .poses = cyborg_ideas.plan(mount.home, moves),
                .spent = &spent,
                .last = spent[count - 1],
            };
            const arena = cast.env.arena;
            const fire = mount.fires[level - 1];
            const fist = cast.mark("fist", act.poses[first]);
            const mouth = [2]f64{ fist[0] + 4, @max(fist[1], ground - 9) };
            var shots: [count]flight.Shot = undefined;
            var bursts: [count]burst.Blast = undefined;
            var smoke: [count]flight.Smoke = undefined;
            var blows = [2]std.ArrayList(mount.Knock){ .empty, .empty };
            try blows[0].append(arena, .{ .at = mount.cut_at, .to = .{ 3.4, 0 } });
            for (&shots, 0..) |*shot, i| {
                const whose = whose_of(i);
                const long: usize = if (whose == 0) fly else fly + 5;
                shot.* = .{ .born = spent[i], .lit = spent[i], .hit = spent[i] + long };
                // the bite shoves it, the blast throws it, each higher
                try blows[whose].append(arena, .{
                    .at = shot.hit,
                    .to = .{ 0.8, 0 },
                });
            }
            for (0..count) |i| {
                const rise = 1.5 + 0.3 * float(level) + float(i) * 0.12;
                const last = level == 3 and i + 2 >= count;
                try blows[whose_of(i)].append(arena, .{
                    .at = boom(i),
                    .to = if (last) .{ 5.2, 3.2 } else .{ 0.35, rise },
                    .spin = pick: {
                        if (level == 1) break :pick 0;
                        if (i == 0) break :pick -4;
                        break :pick -11;
                    },
                });
            }
            const crabs = [2][mount.frames]mount.Tumble{
                mount.tumble(mount.near_x, blows[0].items, 100),
                mount.tumble(mount.far_x, blows[1].items, 100),
            };
            for (&shots, &bursts, &smoke, 0..) |*shot, *b, *trail, i| {
                const crab = crabs[whose_of(i)];
                const seat = seats[i];
                const goal = [2]f64{ crab[shot.hit].x + seat[0], ground - seat[1] };
                const low = if (whose_of(i) == 0) goal[1] + 1 else ground - 1;
                for (shot.born..shot.hit + 1) |t| {
                    const u = float(t - shot.born) / float(shot.hit - shot.born);
                    const w = 0.3 * u + 0.7 * u * u;
                    const x = mouth[0] + (goal[0] - mouth[0]) * w;
                    const settle = @min(1, w * 3);
                    const rise = @max(0, w * 5 - 4);
                    const y = mouth[1] + (low - mouth[1]) * settle + (goal[1] - low) * rise;
                    shot.at[t] = .{ x, y };
                }
                shot.head();
                const at = boom(i);
                const top = i + 1 == count and level > 1;
                b.* = .{
                    .at = .{ crab[at].x + seat[0] + 5, ground - seat[1] - crab[at].up + 2 },
                    .size = 4 + 1.6 * float(level) + float(i) * 0.5 + @as(f64, if (top) 3 else 0),
                    .ramp = fire,
                    .seed = i * 9 + 5,
                    .cone = 0.85,
                    .tongues = 7 + level,
                    .plates = level + 2,
                    .clods = level,
                };
                trail.* = .{
                    .thick = 0.5 + 0.1 * float(level),
                    .swell = 1.4,
                    .life = 13 + 2 * float(level),
                    .curl = 2.5,
                    .wave = 15,
                    .rise = 0.2,
                    .tones = .{ .rust, .rust, .wine, .wine },
                    .seed = i + 1,
                    .glow = fire[1..3],
                };
            }
            const volley: salvo.Order = .{
                .arena = arena,
                .shots = &shots,
                .bursts = &bursts,
                .look = look,
                .smoke = &smoke,
                .fire = fire,
                .big = 1 + 0.12 * float(level),
                .choke = 1,
                .first = 1.4,
                .crabs = crabs,
                .fused = true,
            };
            for (out, 0..) |c, t| {
                for (bursts, 0..) |b, i| if (since(t, boom(i))) |age| {
                    if (age < 5) burst.light(c, b.at[0], b.size * 3, .sand);
                    burst.scorch(c, b.at[0], b.size * 1.1, age, mount.cooled(boom(i)), i);
                };
                for (&shots, 0..) |*shot, i| furrow(c, shot, t, i);
                const shaken = [2]f64{ shake(0, t, &shots), shake(1, t, &shots) };
                for (crabs, shaken) |crab, off| {
                    var now = crab[t];
                    now.x += off;
                    mount.crab(c, cast, t, now);
                }
                const flip = t >= turned and t < back;
                try act.draw(c, t, flip);
                try volley.over(c, t);
                for (&shots, 0..) |*shot, i| if (since(t, shot.hit)) |age| {
                    if (t >= boom(i)) continue;
                    var now = crabs[whose_of(i)][t];
                    now.x += shaken[whose_of(i)];
                    stuck(c, now, seats[i], age, boom(i) - shot.hit, t, fire);
                };
                for (&shots, 0..) |*shot, i| if (since(t, shot.hit)) |age| {
                    if (age < 4) bite(c, shot.at[shot.hit], age, i);
                };
                for ([2]burst.Part{ .cloud, .fire }) |part| for (bursts, 0..) |b, i| {
                    const age = since(t, boom(i)) orelse continue;
                    try burst.blast(arena, c, b, age, part);
                    if (part == .fire) {
                        burst.dust(c, b.at[0], ground + 2, 0.3 + b.size * 0.055, age, volley.dust);
                    }
                };
            }
        }

        fn whose_of(i: usize) usize {
            return if (count > 3 and (i == 1 or i == 3)) 1 else 0;
        }

        fn boom(i: usize) usize {
            return boom_from[level - 1] + boom_after[i];
        }

        // it can not shake them off: harder the nearer the first blast
        fn shake(whose: usize, t: usize, shots: []const flight.Shot) f64 {
            if (t >= boom_from[level - 1]) return 0;
            for (shots, 0..) |shot, i| {
                if (whose_of(i) != whose or t < shot.hit + 8) continue;
                const left = boom_from[level - 1] - t;
                const beat: usize = if (left < 10) 1 else 2;
                return if (t / beat % 2 == 0) -1 else 1;
            }
            return 0;
        }

        /// the hull burns away from its tail, the nose blinks quicker and quicker
        fn stuck(
            c: Canvas,
            crab: mount.Tumble,
            seat: [3]f64,
            age: usize,
            fuse: usize,
            t: usize,
            fire: []const Color,
        ) void {
            const part = float(age) / float(fuse);
            var short = look;
            short.long = look.long - (look.long - 4) * part;
            short.fin = if (part > 0.25) 0 else look.fin;
            short.sweep = if (part > 0.25) 0 else look.sweep;
            short.nose = 1;
            const left = fuse - age;
            const beat: usize = pick: {
                if (left < 7) break :pick 2;
                if (left < 16) break :pick 4;
                break :pick 8;
            };
            const blink = left % beat < beat / 2;
            short.tip = if (blink) .snow else .red;
            const a = std.math.degreesToRadians(seat[2]);
            const sink = (short.long - look.long) / 2 + 2;
            const at = [2]f64{
                crab.x + seat[0] - @cos(a) * (short.long / 2 - 3) + sink * 0.1,
                ground - seat[1] - crab.up - @sin(a) * (short.long / 2 - 3),
            };
            const big = 0.55 + 0.5 * part;
            flight.flame(c, short, at, seat[2], t, big, fire);
            flight.rocket(c, short, at, seat[2]);
            const tail = [2]f64{
                at[0] - @cos(a) * short.long / 2,
                at[1] - @sin(a) * short.long / 2,
            };
            // soot off the burning end, and sparks spat back in clusters
            for (0..5) |k| {
                const life = (t + k * 3) % 15;
                const up = float(life);
                const r = 1.5 - up * 0.08;
                const x = tail[0] - 2 - up * 0.35 + @sin(up * 0.6 + float(k)) * 1.4;
                const y = tail[1] - 2 - up * 0.9;
                if (life >= age) continue;
                c.disc(x, y, r + 0.7, .wine, 1);
                const lit: Color = if (life < 4) .orange else .rust;
                if (life < 11) c.disc(x - 0.3, y - 0.3, r * 0.6, lit, 1);
            }
            for (0..4) |k| {
                const life = float((t * 2 + k * 3) % 8);
                const off = a + std.math.pi + (noise(k, t / 4) - 0.5) * 1.6;
                const far = 3 + life * 1.3;
                const x = tail[0] + @cos(off) * far;
                const y = tail[1] + @sin(off) * far + 0.08 * life * life;
                const tone: Color = pick: {
                    if (life < 3) break :pick .snow;
                    if (life < 6) break :pick .sand;
                    break :pick .orange;
                };
                c.line(x, y, x + @cos(off) * 1.5, y + @sin(off) * 1.5, &.{tone});
            }
            if (blink) form_fx.star(c, crab.x + seat[0] + 2, at[1], 2, 2, &.{ .snow, fire[2] });
        }
    }.draw;
}

/// the point goes in: chips of shell thrown back along its way
fn bite(c: Canvas, at: [2]f64, age: usize, seed: usize) void {
    const k = float(age);
    for (0..5) |i| {
        const a = std.math.pi + (float(i) - 2) * 0.5 + noise(i, seed) * 0.3;
        const from = 2 + k * 2;
        const long: f64 = if (i % 2 == 0) 7 else 4;
        const tone: Color = if (age < 2) .snow else .sand;
        burst.thorn(c, .{ at[0] + 3, at[1] }, a, from, from + long - k, 1.3 - k * 0.3, tone);
    }
}

/// the grass torn open under its way, turf thrown up on both sides
fn furrow(c: Canvas, shot: *const flight.Shot, t: usize, seed: usize) void {
    if (t < shot.born) return;
    const until = shot.at[@min(t, shot.hit)][0] - 3;
    var x = shot.at[shot.born][0] + 8;
    const low = ground + 1 + float(seed % 3) * 1.5;
    while (x < until) : (x += 1) {
        const cell: usize = @intFromFloat(x);
        const passed = for (shot.born..shot.hit + 1) |f| {
            if (shot.at[f][0] - 3 >= x) break f;
        } else shot.hit;
        const age = t -| passed;
        if (age > 46) continue;
        const kept = 1.7 - float(age) / 28;
        const y = low + @round(noise(cell / 5, seed) * 1.4 - 0.7);
        if (Canvas.keep_at(x, y, kept)) c.put(x, y, if (age < 3) .rust else .wine);
        if (cell % 7 < 4 and Canvas.keep_at(x, y + 1, kept)) c.put(x, y + 1, .ink);
        // blades bent away along the lips
        if (cell % 3 == 0 and age < 40) {
            c.put(x - 1, y - 1, .navy);
            c.put(x - 2, y - 2, .lime);
        }
        if (cell % 6 == 0) {
            burst.turf(c, x, y, float(age), cell + seed * 13, if (cell % 4 < 2) -1 else 0.6);
        }
    }
}
