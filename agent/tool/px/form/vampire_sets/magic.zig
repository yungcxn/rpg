//! set e, blood magic, the spender: options per slot, exsanguinate charged (round 3 page)

const std = @import("std");
const palette = @import("palette");
const Env = @import("../Env.zig");
const Canvas = @import("../Canvas.zig");
const FormStrip = @import("../Strip.zig");
const form_fx = @import("../fx.zig");
const vampire_sets = @import("../vampire_sets.zig");

const float = form_fx.float;
const noise = form_fx.noise;
const gy = vampire_sets.side_ground;
const tau = std.math.tau;

/// a stack paid: a drop leaves the shield's rim and flies into the casting hand
fn spend(c: Canvas, cx: f64, hand: [2]f64, age: usize) void {
    if (age > 8) return;
    const rim = [2]f64{ cx - 9, gy - 14 };
    vampire_sets.drop_home(c, rim, hand, vampire_sets.ease_in(float(age) / 8), 6);
    if (age < 3) vampire_sets.pop(c, rim[0], rim[1], age + 2);
}

/// an orb of blood: a wine rim, red body, pink heart and a snow glint
fn orb(c: Canvas, x: f64, y: f64, r: f64) void {
    c.disc(x, y, r + 0.6, .wine, 1);
    c.disc(x, y, r, .red, 1);
    c.disc(x - r * 0.25, y - r * 0.25, r * 0.5, .pink, 1);
    c.put(x - r * 0.4, y - r * 0.5, .snow);
}

/// blood bursting off a hit: a crown of drops thrown up, a crack, splats
fn splash(c: Canvas, x: f64, y: f64, age: usize, seed: usize, power: f64) void {
    vampire_sets.crack(c, x, y, gy, age, seed);
    if (age < 10) vampire_sets.gout(c, x, y, gy, age, seed + 3, power);
}

const bolt_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 1, 3 }, .{ 2, 3 }, .{ 3, 4 }, .{ 1, 3 }, .{ 2, 3 }, .{ 3, 4 }, .{ 1, 3 },
    .{ 2, 3 }, .{ 3, 6 }, .{ 7, 4 }, .{ 9, 1 },
});
const bolts = [_]usize{ 6, 19, 32 };
const bolt_speed: f64 = 7;

/// blood bolt (light a): a palm thrust; an orb of blood shot from it with a spiral of drops
/// behind, it bursts on the crab in a crown of blood; three casts
fn bolt(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "drain");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 40;
    const mob_x: f64 = 140;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(61);
        const frame = bolt_keys[t];
        const hand_mark = cast.vampire.mark("hand", 2, cx, gy);
        const hand = [2]f64{ hand_mark.x + 2, hand_mark.y };
        const travel = (mob_x - 8 - hand[0]) / bolt_speed;
        var struck: ?usize = null;
        for (bolts) |b| if (vampire_sets.since(t, b)) |a| {
            if (float(a) >= travel) struck = @intFromFloat(float(a) - travel);
        };
        vampire_sets.shield(c.*, cx, gy, 2, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = mob_x + (if (struck) |a| @min(4, float(a)) else 0),
            .gy = gy,
            .hurt = if (struck) |a| (if (a < 6) a / 2 else null) else null,
            .flash = struck == 0,
            .dark = 0.1 * float(@min(3, t / 16)),
        });
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        for (bolts, 0..) |b, k| {
            const a = vampire_sets.since(t, b) orelse continue;
            const fa = float(a);
            if (fa < travel) {
                const x = hand[0] + fa * bolt_speed;
                const y = hand[1] + @sin(fa * 0.5) * 1.5;
                for (1..6) |d| {
                    const back = float(d) * 2.5;
                    const turn = fa * 1.4 - float(d) * 0.9;
                    c.put(x - back, y + @sin(turn) * 2.5, if (d < 3) .red else .wine);
                }
                orb(c.*, x, y, 2.4);
                if (a < 3) {
                    c.ring(hand[0], hand[1], 2 + fa * 2, if (a == 0) .snow else .pink, 0.7);
                }
            } else splash(c.*, mob_x - 7, hand[1] + 1, @intFromFloat(fa - travel), k * 5 + 1, 0.9);
        }
    }
    return out;
}

const needle_keys = vampire_sets.timeline(&.{
    .{ 0, 4 }, .{ 1, 4 }, .{ 2, 3 }, .{ 3, 8 }, .{ 1, 4 }, .{ 2, 3 }, .{ 3, 8 }, .{ 4, 6 },
    .{ 5, 1 },
});
const needle_casts = [_]usize{ 8, 23 };
const needle_speed: f64 = 9;

fn needle_color(s: usize) palette.Color {
    return switch (s) {
        0 => .snow,
        1, 2 => .red,
        else => .wine,
    };
}

/// needle fan (light b): a flick of the fingers throws a fan of three thin needles of blood;
/// they stick quivering in the crabs, then run off as drops; two casts
fn needles(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "flick");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 40;
    const crabs = [_]f64{ 112, 146 };
    const spread = [_]f64{ -0.14, 0, 0.12 };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(62);
        const frame = needle_keys[t];
        const hand_mark = cast.vampire.mark("hand", 2, cx, gy);
        const hand = [2]f64{ hand_mark.x + 2, hand_mark.y };
        vampire_sets.shield(c.*, cx, gy, 2, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        var hits: [2]?usize = .{ null, null };
        for (needle_casts) |nc| if (vampire_sets.since(t, nc)) |a| {
            for (crabs, 0..) |mx, k| {
                const travel = (mx - 8 - hand[0]) / needle_speed;
                if (float(a) >= travel) hits[k] = @intFromFloat(float(a) - travel);
            }
        };
        for (crabs, hits) |mx, struck| {
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx,
                .gy = gy,
                .hurt = if (struck) |a| (if (a < 4) a / 2 else null) else null,
                .flash = struck == 0,
            });
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        for (needle_casts) |nc| {
            const a = vampire_sets.since(t, nc) orelse continue;
            for (spread, 0..) |ang, k| {
                const target = crabs[k % 2];
                const run = float(a) * needle_speed;
                const stop = (target - 8 - hand[0]) / @cos(ang);
                const d = @min(run, stop);
                const x = hand[0] + @cos(ang) * d;
                const y = hand[1] + @sin(ang) * d;
                const stuck = run >= stop;
                const stuck_for: usize = if (stuck) @intFromFloat(
                    (run - stop) / needle_speed,
                ) else 0;
                if (stuck and stuck_for > 14) continue;
                const len: f64 = if (stuck) 4 else 7;
                const quiver: f64 = if (stuck and stuck_for < 6 and t % 2 == 0) 1 else 0;
                for (0..@as(usize, @intFromFloat(len))) |s| {
                    const back = float(s);
                    c.put(
                        x - @cos(ang) * back,
                        y - @sin(ang) * back + quiver * back * 0.2,
                        needle_color(s),
                    );
                }
                if (stuck and stuck_for > 6) {
                    const drip = float(stuck_for - 6);
                    c.put(x - 2, y + drip, .red);
                }
            }
            if (a < 3) c.ring(hand[0], hand[1], 2 + float(a) * 1.5, .pink, 0.6);
        }
        for (crabs, hits, 0..) |mx, struck, k| {
            const a = struck orelse continue;
            vampire_sets.hit(c.*, mx - 8, gy - 12, a, false);
            vampire_sets.spray(c.*, mx - 8, gy - 12, gy, a, k * 3 + 7, 3, -2, 1);
        }
    }
    return out;
}

const sickle_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 1, 4 }, .{ 2, 3 }, .{ 3, 4 }, .{ 4, 26 }, .{ 1, 3 }, .{ 2, 3 }, .{ 4, 9 },
    .{ 5, 1 },
});
const sickle_out = 8;
const sickle_turn = 14;
const sickle_home = 24;

/// where the sickle is at frame t: out along the facing, a turn, back to the hand
fn sickle_at(t: usize, hand: [2]f64) ?[2]f64 {
    const a = vampire_sets.since(t, sickle_out) orelse return null;
    const far: f64 = 96;
    if (a < sickle_turn) {
        const u = vampire_sets.ease_out(float(a) / sickle_turn);
        return .{ hand[0] + far * u, hand[1] - @sin(u * std.math.pi) * 6 };
    }
    if (a < sickle_home) {
        const u = vampire_sets.ease_in(float(a - sickle_turn) / float(sickle_home - sickle_turn));
        return .{ hand[0] + far * (1 - u), hand[1] + @sin(u * std.math.pi) * 5 };
    }
    return null;
}

/// a spinning sickle of blood: a crescent turned by `spin`, red with a snow edge
fn sickle_shape(c: Canvas, x: f64, y: f64, spin: f64) void {
    var a: f64 = 0;
    while (a < 2.6) : (a += 0.15) {
        const r = 5 - @abs(a - 1.3) * 1.2;
        const ang = spin + a;
        c.put(x + @cos(ang) * r, y + @sin(ang) * r * 0.8, if (a > 1.0 and a < 1.6) .snow else .red);
        c.put(x + @cos(ang) * (r - 1), y + @sin(ang) * (r - 1) * 0.8, .wine);
    }
}

/// blood sickle (light c): a backhand throws a spinning sickle of blood out along the facing;
/// it cuts the crab on its way out and again on its way back to the hand, dripping a trail
fn sickle(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "swipe");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 40;
    const mob_x: f64 = 118;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(63);
        const frame = sickle_keys[t];
        const hand_mark = cast.vampire.mark("hand", 2, cx, gy);
        const hand = [2]f64{ hand_mark.x + 2, hand_mark.y - 2 };
        var struck: ?usize = null;
        var at: usize = sickle_out;
        var crossed = false;
        while (at <= t) : (at += 1) {
            const p = sickle_at(at, hand) orelse continue;
            const near = @abs(p[0] - (mob_x - 4)) < 6;
            if (near and !crossed) {
                struck = t - at;
                crossed = true;
            } else if (!near) crossed = false;
        }
        vampire_sets.shield(c.*, cx, gy, 2, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = mob_x,
            .gy = gy,
            .hurt = if (struck) |a| (if (a < 6) a / 2 else null) else null,
            .flash = struck == 0,
            .dark = if (t > sickle_out + sickle_turn) 0.2 else 0,
        });
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        if (sickle_at(t, hand)) |p| {
            for (1..4) |k| if (sickle_at(t -| k, hand)) |q| {
                if (Canvas.keep_at(q[0], q[1], 0.8 - float(k) * 0.2)) c.put(q[0], q[1] + 2, .red);
            };
            sickle_shape(c.*, p[0], p[1], float(t) * 1.1);
            if (t % 3 == 0) c.put(p[0], p[1] + 4, .red);
        }
        if (struck) |a| {
            vampire_sets.talon_cuts(c.*, .{ mob_x - 12, gy - 14 }, .{ mob_x + 2, gy - 8 }, 1, a, 2);
            vampire_sets.spray(
                c.*,
                mob_x - 4,
                gy - 10,
                gy,
                a,
                @as(usize, @intFromBool(t > 30)) * 9 + 3,
                6,
                -1.1,
                1.6,
            );
        }
        if (vampire_sets.since(t, sickle_out + sickle_home)) |a| if (a < 3) {
            c.ring(hand[0], hand[1], 2 + float(a) * 2, .pink, 0.7);
        };
    }
    return out;
}

const boil_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 1, 4 }, .{ 2, 30 }, .{ 3, 3 }, .{ 7, 6 }, .{ 12, 1 },
});
const boil_from = 7;
const boil_burst = 37;

/// boil (light hold a): a stack paid, the fist clenched and held at the crab: its blood boils,
/// bubbles rise and pop on its shell, it reddens and shakes harder; the fist opens and it
/// bursts in a gout and a spray
fn boil(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "bind");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 44;
    const mob_x: f64 = 126;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(64);
        const frame = boil_keys[t];
        const heat = std.math.clamp(float(t -| boil_from) / float(boil_burst - boil_from), 0, 1);
        const popped = vampire_sets.since(t, boil_burst);
        const stacks: f64 = if (t >= boil_from + 8) 1 else 2;
        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        const shake: f64 = if (t >= boil_from and popped == null and t % 2 == 0) heat * 2 else 0;
        const simmer: ?usize = if (heat > 0.5) (t / 2) % 2 else null;
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = mob_x + shake + (if (popped) |a| @min(4, float(a)) else 0),
            .gy = gy,
            .hurt = if (popped) |a| (if (a < 12) 2 else null) else simmer,
            .flash = popped == 0,
            .pale = if (popped == null) heat * 0.5 else 0,
            .dark = if (popped != null) 0.45 else 0,
        });
        if (heat > 0 and popped == null) {
            try cast.crab.put(
                env.arena,
                c.*,
                0,
                mob_x + shake,
                gy,
                .{ .flip = true, .keep = heat * 0.45, .recolor = .red },
            );
            for (0..@as(usize, @intFromFloat(2 + heat * 7))) |k| {
                const life: usize = 6;
                const age = (t + k * 3) % life;
                const x = mob_x - 10 + noise(k, (t + k * 3) / life) * 18;
                const y = gy - 6 - float(age) * 1.4 - noise(k + 4, (t + k * 3) / life) * 6;
                if (age + 1 == life) {
                    form_fx.hoop(c.*, x, y, .pink);
                } else {
                    c.put(x, y, if (age < 2) .red else .pink);
                    if (heat > 0.6) c.put(x + 1, y, .red);
                }
            }
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        const hand_mark = cast.vampire.mark("hand", frame, cx, gy);
        const hand = [2]f64{ hand_mark.x + 1, hand_mark.y };
        if (vampire_sets.since(t, boil_from)) |a| spend(c.*, cx, hand, a);
        if (popped == null and t >= boil_from) {
            vampire_sets.eyes_flare(c.*, cast.vampire.mark("face", frame, cx, gy), t);
            for (0..4) |k| {
                const u = @mod(float(t) * 0.08 + float(k) / 4, 1.0);
                c.put(
                    vampire_sets.lerp(hand[0] + 3, mob_x - 8, u),
                    hand[1] - @sin(u * std.math.pi) * 5,
                    if (k % 2 == 0) .red else .wine,
                );
            }
        }
        if (popped) |a| {
            splash(c.*, mob_x - 4, gy - 10, a, 11, 1.6);
            vampire_sets.spray(c.*, mob_x - 4, gy - 10, gy, a, 13, 14, -1.57, 2.2);
            if (a < 6) c.ring(
                mob_x - 4,
                gy - 10,
                4 + float(a) * 3,
                if (a < 2) .snow else .pink,
                0.6,
            );
        }
        vampire_sets.shield(c.*, cx, gy, stacks, t, .front);
    }
    return out;
}

const rain_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 1, 4 }, .{ 2, 36 }, .{ 4, 6 }, .{ 5, 1 },
});
const cloud_form = 7;
const rain_from = 15;
const rain_to = 41;
const cloud_x: f64 = 134;
const cloud_y: f64 = 26;

/// blood rain (light hold b): a stack paid, the fist raised; a red cloud gathers over the crabs
/// and rains needles of blood while held; each crab under it is pricked again and again, the
/// ground under it spotted red
fn rain(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "slam");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 40;
    const crabs = [_]f64{ 116, 150 };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(65);
        const frame = rain_keys[t];
        const grown = std.math.clamp(
            float(t -| cloud_form) / 8,
            0,
            1,
        ) * (if (t > rain_to) @max(0, 1 - float(t - rain_to) / 8) else 1);
        const stacks: f64 = if (t >= cloud_form + 8) 1 else 2;
        if (t > rain_from) for (0..@min(30, (t - rain_from) * 2)) |k| {
            const x = cloud_x - 30 + noise(k, 71) * 60;
            vampire_sets.splat(c.*, x, gy + noise(k, 72) * 3 - 1, 0.5, t - rain_from - k / 2);
        };
        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        for (crabs, 0..) |mx, k| {
            const pricked = t > rain_from and t < rain_to and (t + k * 3) % 5 == 0;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx,
                .gy = gy,
                .hurt = if (t > rain_from and t < rain_to) (t / 3 + k) % 2 else null,
                .flash = pricked,
                .dark = if (t > rain_from) @min(0.3, float(t - rain_from) / 80) else 0,
            });
            if (pricked) vampire_sets.hit(c.*, mx - 4 + float(k), gy - 12, 0, false);
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        const hand_mark = cast.vampire.mark("hand", 2, cx, gy);
        const hand = [2]f64{ hand_mark.x, hand_mark.y };
        if (vampire_sets.since(t, cloud_form)) |a| spend(c.*, cx, hand, a);
        if (t >= cloud_form and t < rain_to) {
            const u = @mod(float(t) * 0.1, 1.0);
            vampire_sets.drop_home(c.*, hand, .{ cloud_x - 20, cloud_y }, u, 10);
        }
        if (grown > 0) {
            for (0..11) |k| {
                const dx = (float(k) - 5) * 5.5 + (noise(k, 4) - 0.5) * 3;
                const dy = (noise(k, 5) - 0.5) * 5 - @abs(float(k) - 5) * -0.6;
                const r = (4 + noise(k, 3) * 4) * grown;
                const bob = @sin(float(t) * 0.3 + float(k)) * 1;
                c.disc(cloud_x + dx, cloud_y + dy + bob + 1.5, r, .wine, 1);
            }
            for (0..11) |k| {
                const dx = (float(k) - 5) * 5.5 + (noise(k, 4) - 0.5) * 3;
                const dy = (noise(k, 5) - 0.5) * 5 - @abs(float(k) - 5) * -0.6;
                const r = (4 + noise(k, 3) * 4) * grown;
                const bob = @sin(float(t) * 0.3 + float(k)) * 1;
                c.disc(cloud_x + dx, cloud_y + dy + bob - 1, r * 0.75, .red, 1);
                if (k % 3 == 0) c.put(cloud_x + dx - r * 0.3, cloud_y + dy + bob - r * 0.6, .pink);
            }
        }
        if (t >= rain_from and t < rain_to + 4) for (0..14) |k| {
            const life: usize = 6;
            const age = (t + k * 5) % life;
            const round = (t + k * 5) / life;
            if (t >= rain_to and age == 0) continue;
            const x = cloud_x - 28 + noise(k, round) * 56;
            const y = cloud_y + 6 + float(age) * 9;
            if (y > gy) continue;
            c.put(x, y, .red);
            c.put(x, y - 1, .red);
            c.put(x, y - 2, .wine);
            if (age == 0) c.put(x, y + 1, .snow);
        };
        vampire_sets.shield(c.*, cx, gy, stacks, t, .front);
    }
    return out;
}

const geyser_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 1, 10 }, .{ 2, 30 }, .{ 11, 6 }, .{ 0, 1 },
});
const mark_at = 5;
const erupt_at = 15;
const erupt_frames = 18;

/// geyser (light hold c): a stack paid, the palm held low; the ground under the crab cracks
/// and glows red, the palm lifts and a column of blood erupts there, throwing the crab high;
/// it falls in the blood raining back
fn geyser(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "magic");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 44;
    const mob_x: f64 = 128;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(66);
        const frame = geyser_keys[t];
        const erupted = vampire_sets.since(t, erupt_at);
        const stacks: f64 = if (t >= mark_at + 8) 1 else 2;
        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        if (t >= mark_at and (erupted == null or erupted.? < erupt_frames)) {
            const glow = std.math.clamp(float(t - mark_at) / 8, 0, 1);
            for (0..9) |k| {
                const a = float(k) / 9 * tau + noise(k, 5);
                const len = (3 + noise(k, 6) * 6) * glow;
                var d: f64 = 1;
                while (d < len) : (d += 1) c.put(
                    mob_x - 4 + @cos(a) * d * 1.5,
                    gy + 1 + @sin(a) * d * 0.4,
                    if ((t / 2 + k) % 3 == 0) .pink else .red,
                );
            }
            form_fx.oval(c.*, mob_x - 4, gy + 1, 3 * glow + 1, 1.2, .red, 0.7);
        }
        const quake: ?usize = if (t > mark_at) (t / 3) % 2 else null;
        const lift: f64 = if (erupted) |a| blk: {
            const tt = float(a);
            const arc = 3.2 * tt - 0.13 * tt * tt;
            break :blk @max(0, arc * 3);
        } else 0;
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = mob_x,
            .gy = gy,
            .lift = lift,
            .hurt = if (erupted) |a| (if (a < 26) 2 else null) else quake,
            .flash = erupted == 0,
            .dark = if (erupted != null) 0.3 else 0,
        });
        if (erupted) |a| {
            if (a < erupt_frames) {
                const height = @min(1, float(a) / 3) * 52 * (1 - @max(0, float(a) - 12) / 6);
                const half: f64 = 5 + @sin(float(t)) * 0.6;
                var y = gy;
                while (y > gy - height) : (y -= 1) {
                    const wob = @sin(y * 0.5 + float(t)) * 1;
                    var x = -half;
                    while (x <= half) : (x += 1) {
                        const edge = @abs(x) > half - 1.5;
                        const core = @abs(x + wob) < 1.5;
                        const rim: palette.Color = if (edge) .wine else .red;
                        c.put(
                            mob_x - 4 + x + wob,
                            y,
                            if (core) .pink else rim,
                        );
                    }
                }
                vampire_sets.spray(c.*, mob_x - 4, gy - height, gy, a, 17, 12, -1.57, 2.4);
                for (0..5) |k| c.put(mob_x - 4 + (float(k) - 2) * 2, gy - height - 1, .snow);
            }
            if (a > 8) for (0..12) |k| {
                const land = 8 + k * 2;
                if (a >= land + 10) continue;
                const fall = float(a - 8) - float(k) * 0.5;
                if (fall < 0) continue;
                const x = mob_x - 24 + noise(k, 91) * 40;
                const y = gy - 50 + fall * fall * 0.35;
                if (y < gy) vampire_sets.drop(c.*, x, y, 0, 1) else vampire_sets.splat(
                    c.*,
                    x,
                    gy,
                    0.8,
                    a - 8,
                );
            };
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        const hand_mark = cast.vampire.mark("hand", frame, cx, gy);
        if (vampire_sets.since(t, mark_at)) |a| spend(c.*, cx, .{ hand_mark.x, hand_mark.y }, a);
        if (t >= mark_at and t < erupt_at) vampire_sets.eyes_flare(
            c.*,
            cast.vampire.mark("face", frame, cx, gy),
            t,
        );
        vampire_sets.shield(c.*, cx, gy, stacks, t, .front);
    }
    return out;
}

const nova_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 6, 4 }, .{ 7, 8 }, .{ 8, 3 }, .{ 9, 8 }, .{ 10, 8 }, .{ 11, 6 }, .{ 0, 1 },
});
const nova_gather = 7;
const nova_out = 15;
const nova_back = 27;

/// nova (heavy a): two stacks paid, curled deep while blood gathers; flung open, a ring of
/// blood rushes out round the vampire with a crown of drops, throwing the crabs on both sides
/// back; then it turns and rushes home, every drop it tore out coming with it (a heal)
fn nova(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "magic");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 104;
    const crabs = [_]f64{ 50, 72, 140, 164 };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(67);
        const frame = nova_keys[t];
        const out_r = if (vampire_sets.since(t, nova_out)) |a| vampire_sets.ease_out(
            float(a) / 8,
        ) * 70 else 0;
        const r = if (vampire_sets.since(
            t,
            nova_back,
        )) |a| (1 - vampire_sets.ease_in(float(a) / 8)) * 70 else out_r;
        const stacks: f64 = if (t >= nova_gather + 4) 1 else 3;
        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        if (r > 1) nova_ring(c.*, cx, r, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        for (crabs, 0..) |mx, k| {
            const left = mx < cx;
            const reach = @abs(mx - cx) - 6;
            var struck: ?usize = null;
            if (vampire_sets.since(t, nova_out)) |a| {
                var at: usize = 0;
                while (at <= a) : (at += 1) {
                    if (vampire_sets.ease_out(float(at) / 8) * 70 >= reach) {
                        struck = a - at;
                        break;
                    }
                }
            }
            const push = if (struck) |a| vampire_sets.ease_out(float(a) / 6) * 10 else 0;
            const x = if (left) mx - push else mx + push;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = x,
                .gy = gy,
                .flip = !left,
                .hurt = if (struck) |a| (if (a < 10) a / 3 else null) else null,
                .flash = struck == 0,
                .dark = if (struck != null) 0.25 else 0,
            });
            if (struck) |a| {
                vampire_sets.hit(c.*, x, gy - 10, a, true);
                vampire_sets.spray(
                    c.*,
                    x,
                    gy - 10,
                    gy,
                    a,
                    k * 7 + 61,
                    6,
                    if (left) -2.3 else -0.8,
                    1.7,
                );
                if (vampire_sets.since(t, nova_back)) |b| vampire_sets.drop_home(
                    c.*,
                    .{ x, gy - 10 },
                    .{ cx, gy - 14 },
                    vampire_sets.ease_in(float(b) / 10),
                    14,
                );
            }
        }
        if (t >= nova_gather and t < nova_out) {
            form_fx.aura(c.*, cast.vampire, frame, cx, gy, t, &.{ .red, .wine, .pink }, 1, 2, 0.6);
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        if (vampire_sets.since(t, nova_gather)) |a| {
            const hand = cast.vampire.mark("hand", frame, cx, gy);
            spend(c.*, cx, .{ hand.x, hand.y }, a);
            spend(c.*, cx, .{ hand.x, hand.y }, a -| 3);
        }
        if (t >= nova_gather and t < nova_out) form_fx.converge(
            c.*,
            t,
            12,
            7,
            18,
            cx,
            gy - 14,
            0,
            &.{ .red, .pink, .wine },
            9,
        );
        if (r > 1) nova_ring(c.*, cx, r, t, .front);
        if (vampire_sets.since(t, nova_back + 8)) |a| if (a < 10) {
            for (0..4) |k| {
                const y = gy - 18 - float((a + k * 3) % 10);
                form_fx.hoop(c.*, cx - 6 + float(k) * 4, y, .pink);
            }
        };
        vampire_sets.shield(c.*, cx, gy, stacks, t, .front);
    }
    return out;
}

const RingHalf = enum { back, front };

/// the nova's ring on the ground: a thick band of blood seen flat, a crown of drops on its rim
fn nova_ring(c: Canvas, cx: f64, r: f64, t: usize, half: RingHalf) void {
    const steps: usize = @intFromFloat(@round(r * 5) + 12);
    for (0..steps) |s| {
        const a = float(s) / float(steps) * tau;
        if ((@sin(a) > 0) != (half == .front)) continue;
        const x = cx + @cos(a) * r;
        const y = gy - 4 + @sin(a) * r * 0.22;
        c.put(x, y, .red);
        c.put(x, y + 1, .wine);
        c.put(x, y - 1, if (s % 3 == 0) .pink else .red);
        if (s % 6 == (t / 2) % 6) {
            c.put(x, y - 3, .red);
            c.put(x, y - 4, .pink);
        }
    }
}

const moon_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 2, 4 }, .{ 3, 18 }, .{ 5, 10 }, .{ 7, 6 }, .{ 8, 1 },
});
const moon_rise = 5;
const moon_fall = 25;
const moon_land = 33;

/// blood moon (heavy b): two stacks paid, arms raised; a red moon swells above the vampire,
/// craters and a halo; the arms swing down and it falls on the crabs in an arc and bursts in a
/// wave of blood, a ring of shock and dust
fn moon(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "canopy");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 40;
    const spot = [2]f64{ 136, gy - 6 };
    const crabs = [_]f64{ 118, 140, 162 };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(68);
        const frame = moon_keys[t];
        const landed = vampire_sets.since(t, moon_land);
        const stacks: f64 = if (t >= moon_rise + 8) 1 else 3;
        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        if (landed) |a| {
            vampire_sets.dust(c.*, spot[0], gy, a, 26);
            for (0..14) |k| if (a > 3) vampire_sets.splat(
                c.*,
                spot[0] - 30 + noise(k, 81) * 60,
                gy + noise(k, 82) * 3,
                1,
                a - 3,
            );
        }
        for (crabs, 0..) |mx, k| {
            const away = if (landed) |a| vampire_sets.ease_out(
                float(a) / 6,
            ) * (mx - spot[0]) * 0.3 else 0;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx + away,
                .gy = gy,
                .lift = if (landed) |a| (if (a < 6) @sin(
                    float(a) / 6 * std.math.pi,
                ) * 6 else 0) else 0,
                .hurt = if (landed) |a| (if (a < 14) 2 else null) else null,
                .flash = landed == 0,
                .dark = if (landed != null) 0.35 else 0,
            });
            if (landed) |a| vampire_sets.spray(
                c.*,
                mx + away,
                gy - 10,
                gy,
                a,
                k * 5 + 83,
                8,
                -1.57 + (mx - spot[0]) * 0.02,
                2,
            );
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        if (vampire_sets.since(t, moon_rise)) |a| {
            const hand = cast.vampire.mark("hand", frame, cx, gy);
            spend(c.*, cx, .{ hand.x, hand.y }, a);
            spend(c.*, cx, .{ hand.x, hand.y }, a -| 3);
        }
        if (t >= moon_rise and landed == null) {
            const size = std.math.clamp(float(t - moon_rise) / 14, 0, 1) * 7 + 1;
            const above = [2]f64{ cx + 2, gy - 52 };
            const at = if (vampire_sets.since(t, moon_fall)) |a| vampire_sets.arc_at(
                above,
                spot,
                18,
                vampire_sets.ease_in(float(a) / float(moon_land - moon_fall)),
            ) else above;
            c.ring(at[0], at[1], size + 3 + @sin(float(t) * 0.5), .wine, 0.35);
            orb(c.*, at[0], at[1], size);
            c.put(at[0] + size * 0.3, at[1] + size * 0.2, .wine);
            c.put(at[0] - size * 0.1, at[1] + size * 0.4, .wine);
            if (t < moon_fall) form_fx.converge(
                c.*,
                t,
                10,
                8,
                14,
                at[0],
                at[1],
                0,
                &.{ .red, .pink },
                10,
            );
            if (vampire_sets.since(t, moon_fall)) |a| for (1..4) |k| {
                const back = vampire_sets.arc_at(
                    above,
                    spot,
                    18,
                    vampire_sets.ease_in(float(a -| k) / float(moon_land - moon_fall)),
                );
                c.disc(
                    back[0],
                    back[1],
                    size * (1 - float(k) * 0.25),
                    if (k == 1) .red else .wine,
                    0.6,
                );
            };
        }
        if (landed) |a| {
            if (a < 8) c.ring(spot[0], spot[1], 4 + float(a) * 5, if (a < 2) .snow else .pink, 0.7);
            if (a < 10) vampire_sets.gout(c.*, spot[0], spot[1], gy, a, 7, 2);
            vampire_sets.hit(c.*, spot[0], spot[1] - 4, a, true);
        }
        vampire_sets.shield(c.*, cx, gy, stacks, t, .front);
    }
    return out;
}

const pact_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 3, 8 }, .{ 4, 14 }, .{ 5, 18 }, .{ 11, 6 }, .{ 0, 1 },
});
const pact_cut = 6;
const pact_halo = 11;
const pact_launch = 25;
const daggers = 6;

/// blood pact (heavy c): paid in health, not stacks: the palm is cut (a snow flash, the
/// vampire flinches, blood runs); it rises into a halo of six daggers turning round the body;
/// pushed out, they fly one after another at every crab, both sides
fn pact(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "magic");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 100;
    const crabs = [_]f64{ 44, 70, 136, 162 };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(69);
        const frame = pact_keys[t];
        vampire_sets.shield(c.*, cx, gy, 2, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        var hit_at: [4]?usize = .{ null, null, null, null };
        for (0..daggers) |d| {
            const target = d % crabs.len;
            const launch = pact_launch + d * 2;
            const a = vampire_sets.since(t, launch + 6) orelse continue;
            if (hit_at[target] == null or a < hit_at[target].?) hit_at[target] = a;
        }
        for (crabs, hit_at, 0..) |mx, struck, k| {
            const left = mx < cx;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx + (if (struck) |a| (if (left) -@min(
                    4,
                    float(a),
                ) else @min(4, float(a))) else 0),
                .gy = gy,
                .flip = !left,
                .hurt = if (struck) |a| (if (a < 8) a / 3 else null) else null,
                .flash = struck == 0,
                .dark = if (struck != null) 0.2 else 0,
            });
            if (struck) |a| splash(
                c.*,
                mx + (if (left) @as(f64, 4) else -4),
                gy - 10,
                a,
                k * 3 + 90,
                0.8,
            );
        }
        const halo_turn = float(t) * 0.18;
        for (0..daggers) |d| {
            const a = float(d) / daggers * tau + halo_turn;
            if (t >= pact_halo and t < pact_launch + d * 2 and @sin(a) < 0) dagger_on_halo(
                c.*,
                cx,
                a,
                t,
            );
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        const hand_mark = cast.vampire.mark("hand", frame, cx, gy);
        const hand = [2]f64{ hand_mark.x, hand_mark.y };
        if (vampire_sets.since(t, pact_cut)) |a| {
            if (a < 3) {
                vampire_sets.hit(c.*, hand[0], hand[1], a, false);
                c.put(hand[0] - 1, hand[1] - 1, .snow);
            }
            if (a < 20) {
                const fall = (a * 2) % 12;
                c.put(hand[0], hand[1] + 1 + float(fall), .red);
            }
            if (a > 2 and a < 10) vampire_sets.drop_home(
                c.*,
                hand,
                .{ cx, gy - 30 },
                float(a - 2) / 8,
                4,
            );
            if (a < 6) c.put(cx - 3, gy - 34 - float(a), .red);
        }
        for (0..daggers) |d| {
            const a = float(d) / daggers * tau + halo_turn;
            const launch = pact_launch + d * 2;
            if (t >= pact_halo and t < launch and @sin(a) >= 0) dagger_on_halo(c.*, cx, a, t);
            const flight = vampire_sets.since(t, launch) orelse continue;
            if (flight >= 6) continue;
            const target = crabs[d % crabs.len];
            const start = [2]f64{ cx + @cos(a) * 16, gy - 14 + @sin(a) * 5 };
            const end = [2]f64{ target + (if (target < cx) @as(f64, 4) else -4), gy - 10 };
            const u = vampire_sets.ease_in(float(flight) / 6);
            const x = vampire_sets.lerp(start[0], end[0], u);
            const y = vampire_sets.lerp(start[1], end[1], u);
            const dir = std.math.atan2(end[1] - start[1], end[0] - start[0]);
            dagger(c.*, x, y, dir);
            for (1..4) |k| c.put(
                x - @cos(dir) * float(k) * 3,
                y - @sin(dir) * float(k) * 3,
                if (k < 2) .red else .wine,
            );
        }
        vampire_sets.shield(c.*, cx, gy, 2, t, .front);
    }
    return out;
}

fn dagger_on_halo(c: Canvas, cx: f64, a: f64, t: usize) void {
    const x = cx + @cos(a) * 16;
    const y = gy - 14 + @sin(a) * 5 + @sin(float(t) * 0.4 + a) * 1;
    dagger(c, x, y, a);
}

/// a dagger of blood pointing along `dir`: a snow point, red blade, wine hilt
fn dagger(c: Canvas, x: f64, y: f64, dir: f64) void {
    for (0..6) |k| {
        const back = float(k);
        const color: palette.Color = switch (k) {
            0 => .snow,
            1, 2, 3 => .red,
            else => .wine,
        };
        c.put(x - @cos(dir) * back, y - @sin(dir) * back, color);
    }
    c.put(x - @cos(dir) * 4 - @sin(dir), y - @sin(dir) * 4 + @cos(dir), .wine);
    c.put(x - @cos(dir) * 4 + @sin(dir), y - @sin(dir) * 4 - @cos(dir), .wine);
}

const burst_keys = vampire_sets.timeline(&.{
    .{ 0, 4 }, .{ 1, 4 }, .{ 2, 6 }, .{ 3, 8 }, .{ 4, 2 },
    .{ 5, 4 }, .{ 6, 8 }, .{ 7, 6 }, .{ 8, 1 },
});
const gather_at = 8;
const burst_at = 22;

const stages = [_]usize{ 11, 15, 19 };

/// exsanguinate (heavy hold, facing down; the user's pick, now blood magic's full charge): held,
/// the charge climbs three stages, each a pulse off the body as the stacks are drawn in; at
/// full all five are spent in one burst: a ring of blood thorns and a red shock, every crab
/// struck by the stacks spent; blood rains after; the shield is gone
fn burst(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "burst");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 104;
    const ground = vampire_sets.front_ground;
    const crabs = [_][3]f64{ .{ 48, 58, 0 }, .{ 160, 60, 1 }, .{ 110, 90, 1 } };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(34);
        const frame = burst_keys[t];
        const drawn = vampire_sets.ease_in(float(t -| gather_at) / float(burst_at - gather_at));
        const stacks: f64 = if (t < burst_at) 5 * (1 - drawn) else 0;
        const spent = vampire_sets.since(t, burst_at);
        if (spent) |a| if (a > 6) for (0..14) |k| {
            const land = 8 + k * 2;
            if (a < land) continue;
            const x = 24 + noise(k, 41) * 160;
            const y = 40 + noise(k, 42) * 52;
            vampire_sets.splat(c.*, x, y, 1, a - land);
        };
        for (crabs) |m| {
            const dist = std.math.hypot(m[0] - cx, (m[1] - ground) * 1.6);
            const reached = if (spent) |a| float(a) * 6.5 >= dist - 6 else false;
            const age: ?usize = if (reached) spent.? -| @as(
                usize,
                @intFromFloat((dist - 6) / 6.5),
            ) else null;
            const away = if (age) |a| vampire_sets.ease_out(float(a) / 6) * 7 else 0;
            const dx = (m[0] - cx) / dist;
            const dy = (m[1] - ground) / dist;
            const x = m[0] + dx * away;
            const y = m[1] + dy * away * 0.6;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = x,
                .gy = y,
                .flip = m[2] > 0,
                .hurt = if (age) |a| (if (a < 9) a / 3 else null) else null,
                .flash = age == 0,
            });
            if (age) |a| {
                vampire_sets.hit(c.*, x - 3, y - 9, a, true);
                if (a < 12) vampire_sets.gout(c.*, x - 3, y - 9, y, a, @intFromFloat(m[0]), 1);
            }
        }
        vampire_sets.shield(c.*, cx, ground, stacks, t, .back);
        vampire_sets.fx_shadow(c.*, cx, ground, 7);
        if (t >= gather_at and t < burst_at + 2) {
            form_fx.aura(
                c.*,
                cast.vampire,
                frame,
                cx,
                ground,
                t,
                &.{ .red, .wine, .pink },
                1,
                2 + drawn * 3,
                0.4 + drawn * 0.5,
            );
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, ground, .{});
        for (stages, 0..) |at, k| if (vampire_sets.since(t, at)) |a| if (a < 4) {
            const rr = 6 + float(a) * (4 + float(k) * 2);
            form_fx.loop(c.*, cx, ground - 6, rr, rr * 0.5, if (a < 2) .snow else .pink, 0, 0);
            if (a == 0) form_fx.loop(c.*, cx, ground - 6, rr - 2, rr * 0.5 - 1, .red, 0, 0);
        };
        if (t >= gather_at and t < burst_at) {
            for (0..10) |k| {
                const a = float(k) / 10 * std.math.tau + float(t) * 0.3;
                const r = (1 - drawn) * (14 + float(k % 3) * 3) + 2;
                c.put(
                    cx + @cos(a) * r,
                    ground - 12 + @sin(a) * r * 0.6,
                    if (k % 3 == 0) .pink else .red,
                );
            }
        }
        if (spent) |a| {
            for (0..2) |ring| {
                const rr = float(a) * 6.5 - float(ring) * 5;
                if (rr <= 0 or a > 14) continue;
                const color: palette.Color = switch (a) {
                    0...2 => .snow,
                    3...6 => .pink,
                    else => .red,
                };
                form_fx.loop(
                    c.*,
                    cx,
                    ground - 6,
                    rr,
                    rr * 0.55,
                    color,
                    if (a > 8) 6 else 0,
                    float(a) * 0.2,
                );
            }
            if (a < 14) for (0..16) |k| {
                const ang = float(k) / 16 * std.math.tau + 0.2;
                const base = 6 + float(a) * 3.4;
                const reach = base + 10 - float(a) * 0.5;
                const from = [2]f64{ cx + @cos(ang) * base, ground - 10 + @sin(ang) * base * 0.6 };
                const to = [2]f64{ cx + @cos(ang) * reach, ground - 10 + @sin(ang) * reach * 0.6 };
                const lanes: []const palette.Color = switch (a) {
                    0...3 => &.{ .pink, .snow },
                    4...8 => &.{ .wine, .red },
                    else => &.{.wine},
                };
                c.line(from[0], from[1], to[0], to[1], lanes);
                if (a < 8) c.put(to[0], to[1], if (a < 4) .snow else .pink);
            };
            if (a > 5) for (0..14) |k| {
                const land = 8 + k * 2;
                if (a >= land) continue;
                const x = 24 + noise(k, 41) * 160;
                const y = 40 + noise(k, 42) * 52;
                const fall = float(land - a);
                vampire_sets.drop(c.*, x, y - fall * 9, 0, 1);
            };
        }
        vampire_sets.shield(c.*, cx, ground, stacks, t, .front);
    }
    return out;
}

// round 4 (the user 2026-12-20): the light is a sword of blood that flies beside the vampire,
// never in its hand, conducted by it, swinging with a smear; charged fully it is cast as a
// great sword flying tip first; the heavy is the nova, exsanguinate its charged form
const SwordLook = struct { length: f64, width: f64 };

/// a sword of blood at hilt `at` pointing along `angle`: a wine grip, an ink and wine guard
/// across it, a red blade with a pink edge on its upper side, a snow line down its middle
/// when big, a drip hanging off the guard now and then
fn blood_sword(c: Canvas, at: [2]f64, angle: f64, look: SwordLook, t: usize) void {
    const dir = [2]f64{ @cos(angle), @sin(angle) };
    const nrm = [2]f64{ -dir[1], dir[0] };
    c.put(at[0] - dir[0] * 2, at[1] - dir[1] * 2, .red);
    var d: f64 = -1;
    while (d < 3) : (d += 0.5) c.put(at[0] + dir[0] * d, at[1] + dir[1] * d, .wine);
    var g: f64 = -look.width - 2;
    while (g <= look.width + 2) : (g += 0.5) {
        c.put(
            at[0] + dir[0] * 3 + nrm[0] * g,
            at[1] + dir[1] * 3 + nrm[1] * g,
            if (@abs(g) > look.width + 1) .ink else .wine,
        );
    }
    d = 4;
    while (d <= look.length) : (d += 0.5) {
        const u = (d - 4) / (look.length - 4);
        const half = look.width * (1 - u * u * 0.85);
        var across: f64 = -half;
        while (across <= half) : (across += 0.5) {
            const x = at[0] + dir[0] * d + nrm[0] * across;
            const y = at[1] + dir[1] * d + nrm[1] * across;
            const edge = across > half - 0.6;
            const back = across < -half + 0.6;
            const core = look.width > 1.5 and @abs(across) < 0.4;
            const middle: palette.Color = if (core) .snow else .red;
            const side: palette.Color = if (back) .wine else middle;
            const color: palette.Color = if (edge) .pink else side;
            c.put(x, y, color);
        }
    }
    const tip = [2]f64{ at[0] + dir[0] * look.length, at[1] + dir[1] * look.length };
    c.put(tip[0], tip[1], .snow);
    const fall = (t * 3) % 14;
    if (fall < 8) c.put(at[0] + dir[0] * 3, at[1] + dir[1] * 3 + 2 + float(fall), .red);
}

/// the sword's smear: the crescent its blade swept between two headings, thick near the tip,
/// snow at the lead edge, pink, red, then dithered wine at the tail
fn sword_smear(c: Canvas, at: [2]f64, from: f64, to: f64, length: f64, age: usize) void {
    if (age > 2) return;
    const span = to - from;
    const steps: usize = @intFromFloat(@abs(span) * 40 + 4);
    for (0..steps + 1) |k| {
        const u = float(k) / float(steps);
        const a = from + span * u;
        const thick = (2 + u * length * 0.45) * (1 - float(age) * 0.3);
        var r = length - thick;
        while (r <= length + 0.5) : (r += 0.5) {
            const x = at[0] + @cos(a) * r;
            const y = at[1] + @sin(a) * r;
            const lead = u > 0.86;
            const glint = age == 0 and lead and r > length - 1.5;
            const body: palette.Color = if (u > 0.4) .red else .wine;
            const front: palette.Color = if (lead) .pink else body;
            const color: palette.Color = if (glint) .snow else front;
            if (age > 0 and !Canvas.keep_at(x, y, 1 - float(age) * 0.35 - (1 - u) * 0.3)) continue;
            c.put(x, y, color);
        }
    }
}

const sword_keys = vampire_sets.timeline(&.{
    .{ 0, 4 }, .{ 1, 6 }, .{ 2, 6 }, .{ 3, 8 }, .{ 2, 8 }, .{ 4, 10 }, .{ 7, 14 },
});
// the swings: start frame, from and to heading (y down: negative is up)
const sword_swings = [_][3]f64{ .{ 9, -2.3, 0.9 }, .{ 19, 0.9, -2.2 }, .{ 29, -2.0, 1.0 } };
const sword_len: f64 = 17;

/// where the hovering sword's hilt is and its heading: at rest beside the shoulder, tip up,
/// bobbing; it flies out to its swing spot ahead and back again
fn sword_place(t: usize, cx: f64) struct { at: [2]f64, angle: f64 } {
    const rest = [2]f64{ cx - 9, gy - 20 + @sin(float(t) * 0.25) * 1.5 };
    const spot = [2]f64{ cx + 18, gy - 13 };
    const out_u = std.math.clamp(float(t -| 5) / 4, 0, 1);
    const back_u = std.math.clamp(float(t -| 36) / 6, 0, 1);
    const u = vampire_sets.ease_out(out_u) * (1 - vampire_sets.ease_in(back_u));
    var angle: f64 = vampire_sets.lerp(-1.75, -2.3, out_u);
    for (sword_swings) |sw| {
        const start: usize = @intFromFloat(sw[0]);
        if (t < start) break;
        const k = std.math.clamp(float(t - start) / 3, 0, 1);
        const eased = k * k * (3 - 2 * k);
        angle = vampire_sets.lerp(sw[1], sw[2], eased);
    }
    if (t >= 36) angle = vampire_sets.lerp(angle, -1.75, back_u);
    return .{ .at = .{ vampire_sets.lerp(
        rest[0],
        spot[0],
        u,
    ), vampire_sets.lerp(rest[1], spot[1], u) }, .angle = angle };
}

/// the blood sword (light): it hangs beside the vampire, flies out ahead at a gesture and
/// swings as the hand conducts it: down, back up, down again, each with its smear; it cuts
/// the crab in reach each time, then glides back to the shoulder
fn sword(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "conduct");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 50;
    const mob_x: f64 = 104;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(71);
        const frame = sword_keys[t];
        var cut: ?usize = null;
        var cuts: f64 = 0;
        for (sword_swings) |sw| if (vampire_sets.since(
            t,
            @as(usize, @intFromFloat(sw[0])) + 1,
        )) |a| {
            cut = a;
            cuts += 1;
        };
        vampire_sets.shield(c.*, cx, gy, cuts / 3, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = mob_x + cuts * 2 + (if (cut) |a| @min(2, float(a)) else 0),
            .gy = gy,
            .hurt = if (cut) |a| (if (a < 6) a / 2 else null) else null,
            .flash = cut == 0,
            .dark = 0.1 * cuts,
        });
        const place = sword_place(t, cx);
        if (place.at[0] < cx) blood_sword(
            c.*,
            place.at,
            place.angle,
            .{ .length = sword_len, .width = 1.5 },
            t,
        );
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        const hand = cast.vampire.mark("hand", frame, cx, gy);
        for (sword_swings) |sw| if (vampire_sets.since(t, @as(usize, @intFromFloat(sw[0])))) |a| {
            if (a >= 1 and a < 4) sword_smear(
                c.*,
                place.at,
                sw[1],
                place.angle,
                sword_len + 1,
                a - 1,
            );
        };
        if (place.at[0] >= cx) blood_sword(
            c.*,
            place.at,
            place.angle,
            .{ .length = sword_len, .width = 1.5 },
            t,
        );
        if (t >= 5 and t < 36) {
            const pull = (t / 2) % 4;
            const u = float(pull) / 4;
            c.put(
                vampire_sets.lerp(hand.x + 2, place.at[0], u),
                vampire_sets.lerp(hand.y, place.at[1], u) - 1,
                if (pull % 2 == 0) .pink else .red,
            );
        }
        for (sword_swings, 0..) |sw, k| if (vampire_sets.since(
            t,
            @as(usize, @intFromFloat(sw[0])) + 1,
        )) |a| {
            vampire_sets.hit(c.*, mob_x - 6 + float(k), gy - 11, a, k == 2);
            const dir: f64 = if (sw[2] > sw[1]) -0.4 else -2.0;
            vampire_sets.spray(c.*, mob_x - 6, gy - 10, gy, a, k * 13 + 3, 7, dir, 1.7);
        };
        vampire_sets.shield(c.*, cx, gy, cuts / 3, t, .front);
    }
    return out;
}

const great_frames = 64;
const great_full = 34;
const great_cast = 38;

/// the great sword (light hold, only at full charge): the hand raised, the sword rises over
/// the head and grows into a great sword as blood streams into it from the shield and the
/// ground; full: a glint runs its edge; the hand points, the sword turns tip first and flies
/// flat across the field, through every crab in its line, a long red streak and mist behind
fn great_sword(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "conduct");
    const out = try env.arena.alloc(Canvas, great_frames);
    const cx: f64 = 40;
    const crabs = [_]f64{ 100, 132, 164 };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(72);
        const frame: usize = switch (t) {
            0...2 => 0,
            3...great_cast - 1 => 5,
            great_cast...great_cast + 11 => 6,
            great_cast + 12...great_cast + 17 => 4,
            else => 7,
        };
        const grow = std.math.clamp(float(t -| 4) / float(great_full - 4), 0, 1);
        const flying = vampire_sets.since(t, great_cast);
        const length = 17 + 27 * vampire_sets.ease_out(grow);
        const width = 1.5 + 2.2 * grow;
        var at = [2]f64{ cx - 2, gy - 30 - grow * 4 + @sin(float(t) * 0.3) };
        var angle: f64 = -1.57;
        if (flying) |a| {
            const turn = @min(1, float(a) / 3);
            angle = vampire_sets.lerp(-1.57, 0, vampire_sets.ease_out(turn));
            const fly_x = if (a > 2) float(a - 2) * 4 + float((a - 2) * (a - 2)) * 0.6 else 0;
            at = .{ cx - 2 + fly_x, vampire_sets.lerp(
                gy - 34,
                gy - 14,
                vampire_sets.ease_out(turn),
            ) };
        }
        const tip_x = at[0] + @cos(angle) * length;
        const stacks: f64 = 3 - grow * 1.5;
        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        if (flying) |a| if (a > 2) {
            var x = cx + 4;
            while (x < at[0]) : (x += 1) {
                const keep = 0.9 - (at[0] - x) / 140 - float(a) * 0.01;
                if (Canvas.keep_at(x, gy - 14, keep)) c.put(x, gy - 14, .red);
                if (Canvas.keep_at(x, gy - 15, keep * 0.6)) c.put(x, gy - 15, .pink);
                if (Canvas.keep_at(x, gy - 13, keep * 0.7)) c.put(x, gy - 13, .wine);
                if (Canvas.keep_at(x + 1, gy + 1, keep * 0.4)) c.put(x, gy + 1, .wine);
            }
        };
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        for (crabs, 0..) |mx, k| {
            var struck: ?usize = null;
            if (flying) |a| {
                var s_at: usize = 3;
                while (s_at <= a) : (s_at += 1) {
                    const steps_in = s_at - 2;
                    const sq = float(steps_in * steps_in);
                    const reach_x = cx - 2 + float(steps_in) * 4 + sq * 0.6 + length;
                    if (reach_x >= mx - 8) {
                        struck = a - s_at;
                        break;
                    }
                }
            }
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx + (if (struck) |a| vampire_sets.ease_out(float(a) / 5) * 8 else 0),
                .gy = gy,
                .hurt = if (struck) |a| (if (a < 10) a / 3 else null) else null,
                .flash = struck == 0,
                .dark = if (struck != null) 0.3 else 0,
            });
            if (struck) |a| {
                splash(c.*, mx - 4, gy - 12, a, k * 11 + 5, 1.5);
                vampire_sets.spray(c.*, mx - 2, gy - 12, gy, a, k * 7 + 81, 10, -0.3, 2.6);
            }
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        const hand = cast.vampire.mark("hand", frame, cx, gy);
        if (t >= 4 and flying == null) {
            for (0..@as(usize, @intFromFloat(4 + grow * 10))) |k| {
                const life = (t + k * 3) % 9;
                const u = float(life) / 9;
                const from: [2]f64 = if (k % 2 == 0) .{ cx - 9, gy - 14 } else .{ cx + (noise(
                    k,
                    t / 9,
                ) - 0.5) * 50, gy + 1 };
                const to = [2]f64{ at[0], at[1] - length * (0.3 + noise(k, 3) * 0.6) };
                const p = vampire_sets.arc_at(from, to, 6, vampire_sets.ease_in(u));
                c.put(p[0], p[1], if (k % 3 == 0) .pink else .red);
                if (life < 5) c.put(p[0], p[1] + 1, .wine);
            }
            vampire_sets.eyes_flare(c.*, cast.vampire.mark("face", frame, cx, gy), t);
            c.put(hand.x + 1, hand.y - 1, .pink);
        }
        if (vampire_sets.since(t, great_full)) |a| if (a < 4) {
            const g = at[1] - length * (0.2 + float(a) * 0.25);
            c.put(at[0] + 1, g, .snow);
            c.put(at[0] + 2, g, .snow);
            vampire_sets.hit(c.*, at[0], at[1] - length, a, true);
        };
        if (tip_x < 230) blood_sword(c.*, at, angle, .{ .length = length, .width = width }, t);
        if (flying) |a| if (a > 2 and a < 20) for (0..4) |k| {
            const life = (t + k * 2) % 6;
            c.put(
                at[0] - float(life) * 3,
                at[1] - 3 + float(k) * 2 + float(life) * 0.6,
                if (life < 3) .pink else .wine,
            );
        };
        vampire_sets.shield(c.*, cx, gy, stacks, t, .front);
    }
    return out;
}

const exs_frames = 84;
const exs_pulses = [_]usize{ 14, 24, 34 };
const exs_full = 42;
const exs_burst = 45;
const exs_home = 64;
const exs_reach: f64 = 74;

/// exsanguinate in the nova's style (heavy hold, the nova's full charge): curled deep while
/// held, three pulses, each a ring of blood rushing in from far out over the ground into the
/// body while a stack after another is drawn out of the shield; full: a flash, flung open: the
/// ring rushes out, a crown of thorns of blood bursts up along it, the crabs on both sides
/// are speared and lifted, blood rains; then the ring rushes home with every drop it tore out
fn exsanguinate(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "magic");
    const out = try env.arena.alloc(Canvas, exs_frames);
    const cx: f64 = 104;
    const crabs = [_]f64{ 42, 66, 142, 166 };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(73);
        const frame: usize = switch (t) {
            0...2 => 0,
            3...6 => 6,
            7...exs_burst - 1 => 7,
            exs_burst...exs_burst + 2 => 8,
            exs_burst + 3...exs_home + 3 => 9,
            exs_home + 4...exs_home + 11 => 10,
            else => 11,
        };
        const lift: f64 = if (t >= exs_burst and t < exs_home + 4) 3 else 0;
        var stacks: f64 = 5;
        for (exs_pulses) |p| if (vampire_sets.since(t, p)) |a| {
            stacks -= @min(1.66, float(a) / 4 * 1.66);
        };
        if (t >= exs_home + 8) stacks = @min(4, float(t - exs_home - 8) / 3);
        const out_r = if (vampire_sets.since(
            t,
            exs_burst,
        )) |a| vampire_sets.ease_out(float(a) / 7) * exs_reach else 0;
        const r = if (vampire_sets.since(
            t,
            exs_home,
        )) |a| (1 - vampire_sets.ease_in(float(a) / 8)) * exs_reach else out_r;
        vampire_sets.shield(c.*, cx, gy - lift, stacks, t, .back);
        var pulse_r: f64 = 0;
        for (exs_pulses) |p| if (vampire_sets.since(t, p)) |a| if (a < 7) {
            pulse_r = (1 - vampire_sets.ease_in(float(a) / 7)) * 60;
        };
        if (pulse_r > 2) nova_ring(c.*, cx, pulse_r, t, .back);
        if (r > 1) nova_ring(c.*, cx, r, t, .back);
        const thorn_age = vampire_sets.since(t, exs_burst + 6);
        if (thorn_age) |a| if (t < exs_home) thorns(c.*, cx, exs_reach, a, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        for (crabs, 0..) |mx, k| {
            const left = mx < cx;
            const reach = @abs(mx - cx) - 6;
            var struck: ?usize = null;
            if (vampire_sets.since(t, exs_burst)) |a| {
                var at: usize = 0;
                while (at <= a) : (at += 1) {
                    if (vampire_sets.ease_out(float(at) / 7) * exs_reach >= reach) {
                        struck = a - at;
                        break;
                    }
                }
            }
            const speared = if (thorn_age) |a| (if (t < exs_home) @min(9, float(a) * 2) else @max(
                0,
                9 - float(t - exs_home) * 2,
            )) else 0;
            const near_ring = @abs(reach - exs_reach) < 30;
            const push = if (struck) |a| vampire_sets.ease_out(float(a) / 6) * 6 else 0;
            const x = if (left) mx - push else mx + push;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = x,
                .gy = gy,
                .lift = if (near_ring) speared else 0,
                .flip = !left,
                .hurt = if (struck) |a| (if (a < 24) (a / 3) % 3 else null) else null,
                .flash = struck == 0,
                .dark = if (struck) |a| @min(0.55, 0.2 + float(a) * 0.015) else 0,
                .pale = if (struck) |a| @min(0.4, float(a) * 0.02) else 0,
            });
            if (struck) |a| {
                vampire_sets.hit(c.*, x, gy - 10, a, true);
                vampire_sets.spray(
                    c.*,
                    x,
                    gy - 10 - speared,
                    gy,
                    a,
                    k * 7 + 61,
                    9,
                    if (left) -2.2 else -0.9,
                    2.0,
                );
                if (a < 12) vampire_sets.gout(c.*, x, gy - 10 - speared, gy, a, k + 3, 1.2);
                if (vampire_sets.since(t, exs_home)) |b| for (0..3) |d| vampire_sets.drop_home(
                    c.*,
                    .{ x, gy - 10 - speared },
                    .{ cx, gy - 14 },
                    vampire_sets.ease_in(float(b -| d * 2) / 10),
                    12 + float(d) * 4,
                );
            }
        }
        if (t >= 7 and t < exs_burst) {
            const charge = float(t - 7) / float(exs_burst - 7);
            form_fx.aura(
                c.*,
                cast.vampire,
                frame,
                cx,
                gy,
                t,
                &.{ .red, .wine, .pink },
                1,
                2,
                0.4 + charge * 0.5,
            );
            form_fx.oval(
                c.*,
                cx,
                gy + 1,
                6 + 14 * charge,
                1.5 + 3 * charge,
                .wine,
                0.2 + 0.3 * charge,
            );
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy - lift, .{});
        const hand = cast.vampire.mark("hand", frame, cx, gy - lift);
        for (exs_pulses) |p| if (vampire_sets.since(t, p)) |a| {
            spend(c.*, cx, .{ hand.x, hand.y }, a);
            spend(c.*, cx, .{ hand.x, hand.y }, a -| 3);
            if (a < 3) vampire_sets.hit(c.*, cx, gy - 14, a, false);
        };
        if (t >= 7 and t < exs_burst) {
            form_fx.converge(c.*, t, 14, 7, 26, cx, gy - 14, 0, &.{ .red, .pink, .wine }, 9);
            vampire_sets.eyes_flare(c.*, cast.vampire.mark("face", frame, cx, gy), t);
        }
        if (vampire_sets.since(t, exs_full)) |a| if (a < 5) {
            form_fx.loop(
                c.*,
                cx,
                gy - 12,
                6 + float(a) * 6,
                5 + float(a) * 4,
                if (a < 2) .snow else .pink,
                if (a < 2) 0 else 3,
                0,
            );
            vampire_sets.hit(c.*, cx, gy - 16, a, true);
        };
        if (pulse_r > 2) nova_ring(c.*, cx, pulse_r, t, .front);
        if (r > 1) nova_ring(c.*, cx, r, t, .front);
        if (thorn_age) |a| if (t < exs_home) thorns(c.*, cx, exs_reach, a, t, .front);
        if (vampire_sets.since(t, exs_burst + 8)) |a| if (a < 22) for (0..14) |k| {
            const x = 8 + noise(k, 5) * 192;
            const fall = @mod(float(a) * 4 + noise(k, 6) * 60, 70);
            const y = fall + 4;
            if (y < gy) {
                c.put(x, y, .red);
                c.put(x, y - 1, .wine);
                c.put(x, y - 2, .wine);
            } else vampire_sets.splat(c.*, x, gy + 1, 0.6, a);
        };
        if (vampire_sets.since(t, exs_home + 8)) |a| if (a < 12) for (0..4) |k| {
            const y = gy - 18 - float((a + k * 3) % 10);
            form_fx.hoop(c.*, cx - 6 + float(k) * 4, y, .pink);
        };
        vampire_sets.shield(c.*, cx, gy - lift, stacks, t, .front);
    }
    return out;
}

/// a crown of thorns of blood bursting up along the nova's ring: spikes growing, wine at the
/// root, red, a pink then snow tip; crumbling back to drops
fn thorns(c: Canvas, cx: f64, r: f64, age: usize, t: usize, half: RingHalf) void {
    const count = 22;
    const grow = @min(1, float(age) / 3);
    for (0..count) |k| {
        const a = float(k) / count * tau + 0.13;
        if ((@sin(a) > 0) != (half == .front)) continue;
        const x = cx + @cos(a) * r * (0.9 + noise(k, 2) * 0.1);
        const base = gy - 4 + @sin(a) * r * 0.22;
        const height = (8 + noise(k, 4) * 10) * grow;
        const lean = (noise(k, 6) - 0.5) * 0.4 + @cos(a) * 0.25;
        var d: f64 = 0;
        while (d < height) : (d += 1) {
            const u = d / height;
            const tip: palette.Color = if (u > 0.9) .snow else .pink;
            const body: palette.Color = if (u < 0.2) .wine else .red;
            const color = if (u > 0.75) tip else body;
            c.put(x + lean * d, base - d, color);
            if (u < 0.5) c.put(x + lean * d + 1, base - d, .wine);
        }
        if (t % 4 == k % 4 and grow >= 1) c.put(x + lean * height, base - height - 1, .snow);
    }
}

fn sword_great(env: Env) ![]Canvas {
    return great_sword(env);
}

const w = vampire_sets.side_w;
const h = vampire_sets.side_h;
const n = vampire_sets.frames;

pub const strips = [_]FormStrip{
    .{ .name = "set_sword", .frames = vampire_sets.frames, .make = sword, .w = w, .h = h },
    .{ .name = "set_great_sword", .frames = great_frames, .make = sword_great, .w = w, .h = h },
    .{ .name = "set_exsanguinate", .frames = exs_frames, .make = exsanguinate, .w = w, .h = h },
    .{ .name = "set_bolt", .frames = n, .make = bolt, .w = w, .h = h },
    .{ .name = "set_needles", .frames = n, .make = needles, .w = w, .h = h },
    .{ .name = "set_sickle", .frames = n, .make = sickle, .w = w, .h = h },
    .{ .name = "set_boil", .frames = n, .make = boil, .w = w, .h = h },
    .{ .name = "set_rain", .frames = n, .make = rain, .w = w, .h = h },
    .{ .name = "set_geyser", .frames = n, .make = geyser, .w = w, .h = h },
    .{ .name = "set_nova", .frames = n, .make = nova, .w = w, .h = h },
    .{ .name = "set_moon", .frames = n, .make = moon, .w = w, .h = h },
    .{ .name = "set_pact", .frames = n, .make = pact, .w = w, .h = h },
    .{ .name = "set_burst", .frames = n, .make = burst, .w = w, .h = h },
};
