//! Bloodslash's light as constant slashes, three ideas (the user 2026-12-22): duel, storm, script

const std = @import("std");
const palette = @import("palette");
const Env = @import("../Env.zig");
const Canvas = @import("../Canvas.zig");
const FormStrip = @import("../Strip.zig");
const form_fx = @import("../fx.zig");
const vampire_sets = @import("../vampire_sets.zig");
const vampire_drawn = @import("vampire_drawn");
const ink = vampire_drawn.ink;
const blades = vampire_drawn.blades;

const float = form_fx.float;
const noise = form_fx.noise;
const gy = vampire_sets.side_ground;
const frames = vampire_sets.frames;
const w = vampire_sets.side_w;
const h = vampire_sets.side_h;
const cx: f64 = 40;
const near: f64 = 78;
const far: f64 = 108;
const pi = std.math.pi;

const poses = [_]u8{ 2, 3, 6, 4 };

const Hit = struct { at: usize, mob: usize, big: bool = false };

/// he, two crabs, their hurt and blood by `hits`; what is drawn over them comes after
fn stage(
    env: Env,
    cast: vampire_sets.Cast,
    c: Canvas,
    t: usize,
    frame: usize,
    hits: []const Hit,
) !void {
    vampire_sets.fx_shadow(c, cx, gy, 6);
    for ([_]f64{ near, far }, 0..) |x, m| {
        var last: ?usize = null;
        var count: usize = 0;
        for (hits) |hit| if (hit.mob == m and t >= hit.at) {
            last = t - hit.at;
            count += 1;
        };
        const jolt = [_]f64{ 2, -1, 1, 0 };
        try vampire_sets.crab(c, env.arena, cast, t, .{
            .x = x + (if (last) |a| jolt[@min(a, 3)] else 0),
            .gy = gy,
            .hurt = if (last) |a| (if (a < 5) a / 2 else null) else null,
            .dark = @min(0.4, 0.07 * float(count)),
        });
    }
    try cast.vampire.put(env.arena, c, frame, cx, gy, .{});
}

fn bleed(c: Canvas, t: usize, hits: []const Hit) void {
    for (hits, 0..) |hit, k| {
        const age = ink.since(t, hit.at) orelse continue;
        const x = if (hit.mob == 0) near else far;
        const from = [2]f64{ x - 5 + noise(k, 5) * 8, gy - 13 + noise(k, 6) * 8 };
        ink.hit(c, from[0], from[1], age, hit.big);
        const count: usize = if (hit.big) 12 else 4;
        ink.spray(c, from[0], from[1], gy, age, k * 7 + 3, count, -1.1 - noise(k, 7), 1.8);
    }
}

/// a cut along a bowed line, drawn from one end to the other in a frame, fat in its middle: snow,
/// pink, red, wine, gone after `life` frames
fn cut(c: Canvas, from: [2]f64, to: [2]f64, bow: f64, thick: f64, age: usize, life: usize) void {
    if (age >= life) return;
    const dx = to[0] - from[0];
    const dy = to[1] - from[1];
    const len = std.math.hypot(dx, dy);
    const side = [2]f64{ -dy / len, dx / len };
    const old = float(age) / float(life);
    const steps: usize = @intFromFloat(len * 1.6);
    for (0..steps + 1) |s| {
        const u = float(s) / float(steps);
        // it withers from where it began
        if (u < old * 0.7) continue;
        if (age == 0 and u > 0.75) continue;
        const swell = @sin(u * pi);
        const fat = thick * swell * (1 - old * 0.8);
        var o: f64 = -fat;
        while (o <= fat) : (o += 0.6) {
            const off = bow * swell + o;
            const x = from[0] + dx * u + side[0] * off;
            const y = from[1] + dy * u + side[1] * off;
            const edge = o > fat - 0.8;
            const color: palette.Color = switch (age) {
                0 => .snow,
                1 => if (edge) .pink else .snow,
                2 => if (edge) .red else .pink,
                3, 4 => if (edge) .wine else .red,
                else => .wine,
            };
            c.put(x, y, color);
        }
    }
}

fn along(at: [2]f64, a: f64, d: f64) [2]f64 {
    return .{ at[0] + @cos(a) * d, at[1] + @sin(a) * d };
}

// ---- a, the duel: two swords that never rest, one falls while the other rises

const duel_from = 5;
const duel_to = 45;
const beat = 4;

const Swing = struct { hilt: [2]f64, angle: f64 };

fn duelling(tf: f64, second: bool) Swing {
    const s = (tf - duel_from) / beat + @as(f64, if (second) 1 else 0);
    const turn = @floor(s);
    const u = s - turn;
    const falls = @mod(turn, 2) == 0;
    // quick through the middle, a breath at the ends
    const e = u * u * u * (u * (u * 6 - 15) + 10);
    const share = if (falls) e else 1 - e;
    const lean: f64 = if (second) 5 else 0;
    return .{
        .hilt = .{ cx + 17 + lean + @sin(share * pi) * 11, gy - 32 + share * 20 },
        .angle = -1.75 + share * 2.45,
    };
}

fn duel(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "conduct");
    const out = try env.arena.alloc(Canvas, frames);
    const b = blades.blade_of(3);
    var hits: [11]Hit = undefined;
    for (&hits, 0..) |*hit, k| hit.* = .{ .at = duel_from + 2 + k * beat, .mob = 0, .big = k == 9 };
    const seen = hits[0..10];
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(81);
        const tf = float(t);
        const live = t >= duel_from and t < duel_to;
        const swings: usize = if ((t -| duel_from) / beat % 2 == 0) 2 else 3;
        const frame = if (live) swings else 0;
        vampire_sets.shield(c.*, cx, gy, 3, t, .back);
        try stage(env, cast, c.*, t, frame, seen);
        if (live) {
            const hand = cast.vampire.mark("hand", frame, cx, gy);
            for ([_]bool{ true, false }) |second| {
                const now = duelling(tf, second);
                blades.flight_thread(c.*, .{ hand.x + 2, hand.y }, now.hilt, t);
                var lag: f64 = 2.4;
                while (lag > 0) : (lag -= 0.012) {
                    const was = duelling(@max(duel_from, tf - lag), second);
                    const u = lag / 2.4;
                    var d = b.length * 0.97;
                    while (d > b.length * (0.35 + 0.5 * u)) : (d -= 0.7) {
                        const p = along(was.hilt, was.angle, d);
                        const rim = d > b.length * 0.97 - 1.5;
                        const lead: palette.Color = if (rim) .snow else .pink;
                        const mid: palette.Color = if (rim) .pink else .red;
                        const shades = &.{ lead, mid, .wine };
                        c.put(p[0], p[1], blades.banded(u, &.{ 0.3, 0.65 }, shades));
                    }
                }
                blades.sword(c.*, now.hilt, now.angle, b, t, 1);
            }
            // where they cross they ring
            const age = (t - duel_from + 2) % beat;
            const wide = 6 - float(age) * 2;
            const ring = &.{ .snow, .peach, .pink };
            if (age < 2) blades.star(c.*, .{ cx + 40, gy - 17 }, wide, 6, ring);
        } else for ([_]bool{ true, false }) |second| {
            const rest = duelling(if (t < duel_from) duel_from else duel_to, second);
            const age = if (t < duel_from) (duel_from - 1 - t) else t - duel_to;
            if (t < duel_from) {
                if (age < 3) blades.sword(c.*, rest.hilt, rest.angle, b, t, 1 - float(age) * 0.3);
                if (age < 4) blades.twinkle(c.*, rest.hilt[0], rest.hilt[1], .pink);
            } else blades.blade_burst(c.*, rest.hilt, rest.angle, gy, age, 5);
        }
        bleed(c.*, t, seen);
        vampire_sets.shield(c.*, cx, gy, 3, t, .front);
    }
    return out;
}

// ---- b, the storm: faster than the eye, only its cuts are seen

const Cut = struct { at: usize, mid: [2]f64, a: f64, len: f64, bow: f64, thick: f64 };

// the gaps close as he goes on, from one cut in four frames to one a frame
const storm = blk: {
    @setEvalBranchQuota(20_000);
    const gaps = [_]u8{ 4, 4, 3, 3, 2, 2, 2, 1, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1 };
    var out: [gaps.len]Cut = undefined;
    var at: usize = 4;
    for (&out, gaps, 0..) |*one, gap, k| {
        // turned well away from the last one every time
        const a = float(k) * 2.4 + noise(k, 3) * 0.5;
        const wide = float(k) / float(gaps.len);
        one.* = .{
            .at = at,
            .mid = .{
                cx + 38 + (noise(k, 1) - 0.4) * (14 + 26 * wide),
                gy - 13 + (noise(k, 2) - 0.5) * 14,
            },
            .a = a,
            .len = 26 + noise(k, 4) * 12 + wide * 12,
            .bow = if (k % 2 == 0) 5 else -5,
            .thick = 0.9 + wide * 0.6,
        };
        at += gap;
    }
    break :blk out;
};
const storm_ends = 40;

fn storming(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "conduct");
    const out = try env.arena.alloc(Canvas, frames);
    const b = blades.blade_of(3);
    var hits: [storm.len + 2]Hit = undefined;
    for (hits[0..storm.len], storm, 0..) |*hit, one, k| hit.* = .{
        .at = one.at + 1,
        .mob = @intFromBool(k > 7 and k % 2 == 1),
    };
    hits[storm.len] = .{ .at = storm_ends, .mob = 0, .big = true };
    hits[storm.len + 1] = .{ .at = storm_ends, .mob = 1, .big = true };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(81);
        const live = t >= 3 and t < storm_ends;
        var made: usize = 0;
        for (storm) |one| made += @intFromBool(t >= one.at);
        const ends: usize = if (t < 46) 6 else 0;
        const frame: usize = if (live) poses[made % poses.len] else ends;
        vampire_sets.shield(c.*, cx, gy, 3, t, .back);
        try stage(env, cast, c.*, t, frame, &hits);
        for (storm, 0..) |one, k| {
            const age = ink.since(t, one.at) orelse continue;
            const from = along(one.mid, one.a + pi, one.len / 2);
            const to = along(one.mid, one.a, one.len / 2);
            cut(c.*, from, to, one.bow, one.thick, age, 6);
            // the sword flickers at the end of its cut, gone the next frame
            if (age == 0) blades.sword(c.*, to, one.a, blades.scaled(b, 0.6), t, 0.6);
            if (age < 2) blades.twinkle(c.*, to[0], to[1], .pink);
            if (age < 9) {
                const drift = along(to, one.a, float(age) * 1.8);
                c.put(drift[0], drift[1] + float(age * age) * 0.1, if (k % 2 == 0) .red else .pink);
            }
        }
        // the last one: a cross through both, the sword seen again beside him
        if (ink.since(t, storm_ends)) |age| {
            cut(c.*, .{ cx + 12, gy - 34 }, .{ far + 14, gy - 2 }, -5, 2.2, age, 8);
            cut(c.*, .{ cx + 14, gy }, .{ far + 12, gy - 32 }, 5, 2.2, age -| 1, 8);
            const keep = if (age < 9) 1 else 1 - float(age - 9) / 6;
            const turned = -1.2 + float(age) * 0.02;
            if (keep > 0) blades.sword(c.*, .{ cx + 14, gy - 20 }, turned, b, t, keep);
        }
        bleed(c.*, t, &hits);
        vampire_sets.shield(c.*, cx, gy, 3, t, .front);
    }
    return out;
}

// ---- c, the script: every cut stays in the air as he wrote it, then all fall shut at once

// a pinwheel round one middle, each a wide turn from the last
const written = blk: {
    const turns = [_]f64{ 0.3, 1.87, 0.82, 2.4, 1.35, 2.92 };
    var out: [turns.len]Cut = undefined;
    for (&out, turns, 0..) |*one, a, k| one.* = .{
        .at = 4 + k * 5,
        .mid = .{ cx + 39, gy - 15 },
        .a = if (k % 2 == 0) a else a + pi,
        .len = 44,
        .bow = if (k % 2 == 0) 6 else -6,
        .thick = 1.3,
    };
    break :blk out;
};
const shut_at = 39;

fn script(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "conduct");
    const out = try env.arena.alloc(Canvas, frames);
    const b = blades.blade_of(3);
    var hits: [written.len + 2]Hit = undefined;
    for (hits[0..written.len], written) |*hit, one| hit.* = .{ .at = one.at + 1, .mob = 0 };
    hits[written.len] = .{ .at = shut_at + 1, .mob = 0, .big = true };
    hits[written.len + 1] = .{ .at = shut_at + 2, .mob = 1, .big = true };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(81);
        var made: usize = 0;
        for (written) |one| made += @intFromBool(t + 1 >= one.at);
        const closes = t >= shut_at - 3 and t < shut_at + 6;
        const rests = made == 0 or t > shut_at;
        const writes: usize = if (rests) 0 else poses[made % 2];
        const frame: usize = if (closes) 6 else writes;
        vampire_sets.shield(c.*, cx, gy, 3, t, .back);
        try stage(env, cast, c.*, t, frame, &hits);
        for (written, 0..) |one, k| {
            const age = ink.since(t, one.at) orelse continue;
            const from = along(one.mid, one.a + pi, one.len / 2);
            const to = along(one.mid, one.a, one.len / 2);
            if (t < shut_at) {
                hanging(c.*, from, to, one, age, t, k);
                if (age < 5) {
                    // the sword that wrote it flies on to where the next one starts
                    const u = ink.ease_out(float(age) / 4);
                    const at = along(from, one.a, one.len * u);
                    blades.sword(c.*, at, one.a, blades.scaled(b, 0.75), t, 1);
                }
                continue;
            }
            // shut: white, then all shards fly out
            const gone = t - shut_at;
            if (gone < 2) cut(c.*, from, to, one.bow, one.thick + 1, 1, 6);
            if (gone >= 2 and gone < 9) cut(c.*, from, to, one.bow, one.thick, gone, 9);
            if (gone >= 1 and gone < 12) for (0..7) |n| {
                const u = float(n) / 6 - 0.5;
                const start = along(one.mid, one.a, one.len * u);
                const way = std.math.atan2(start[1] - (gy - 15), start[0] - (cx + 40));
                const p = along(start, way + noise(n, k) - 0.5, float(gone) * (1.4 + noise(k, n)));
                const y = p[1] + float(gone * gone) * 0.09;
                const shades = &.{ .snow, .pink, .red };
                if (y < gy + 2) c.put(p[0], y, blades.banded(float(gone), &.{ 4, 7 }, shades));
            };
        }
        if (ink.since(t, shut_at)) |age| {
            if (age < 5) form_fx.loop(
                c.*,
                cx + 40,
                gy - 15,
                10 + float(age) * 8,
                8 + float(age) * 5,
                if (age < 2) .snow else .red,
                if (age < 2) 0 else 4,
                0,
            );
        }
        bleed(c.*, t, &hits);
        vampire_sets.shield(c.*, cx, gy, 3, t, .front);
    }
    return out;
}

// a cut hanging in the air: written snow, then a red line that breathes and drips
fn hanging(c: Canvas, from: [2]f64, to: [2]f64, one: Cut, age: usize, t: usize, k: usize) void {
    if (age < 2) return cut(c, from, to, one.bow, one.thick, age, 6);
    const len = one.len;
    const side = [2]f64{ -@sin(one.a), @cos(one.a) };
    const steps: usize = @intFromFloat(len * 1.5);
    const run = @mod(float(t) * 0.09 + float(k) * 0.3, 1.3);
    for (0..steps + 1) |s| {
        const u = float(s) / float(steps);
        const swell = @sin(u * pi);
        const p = along(from, one.a, len * u);
        const x = p[0] + side[0] * one.bow * swell;
        const y = p[1] + side[1] * one.bow * swell;
        const bright = @abs(u - run) < 0.08;
        c.put(x, y + 1, .wine);
        const lit: palette.Color = if (swell > 0.75) .pink else .red;
        c.put(x, y, if (bright) .snow else lit);
        if (swell > 0.6) c.put(x, y - 1, .red);
    }
    const fall = (t + k * 5) % 12;
    const drip = along(from, one.a, len * (0.3 + 0.4 * noise(k, t / 12)));
    if (fall < 9) c.put(drip[0], drip[1] + 2 + float(fall * fall) * 0.2, .red);
}

pub const strips = [_]FormStrip{
    .{ .name = "set_slash_duel", .frames = frames, .make = duel, .w = w, .h = h },
    .{ .name = "set_slash_storm", .frames = frames, .make = storming, .w = w, .h = h },
    .{ .name = "set_slash_script", .frames = frames, .make = script, .w = w, .h = h },
};
