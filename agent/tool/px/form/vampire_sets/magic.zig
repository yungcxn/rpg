//! set e, blood magic, the spender: the living sword by level, the forge, heavy and hold ideas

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

// round 5 (the user 2026-12-20, round 4 verdict): the sword "should move way more and cleaner
// and fly through the sky ... that it has its own life", "change across levels", "a thicker
// handle and a sword not just looking like a popsicle"; the great sword was boring; the heavy
// and heavy hold get "more of that sword stuff", the blood rain a seen source

/// the sword's look: blade length and width, a saber's curve, a wavy edge, a serrated back,
/// the guard's half width and its ends, the grip's length, a burning core
const Blade = struct {
    length: f64,
    width: f64,
    curve: f64 = 0,
    wave: f64 = 0,
    teeth: bool = false,
    guard: f64,
    wings: bool = false,
    grip: f64,
    core: bool = false,
};

/// by level: 1 a curved fang with curled quillons; 2 a longsword with a serrated back and a
/// guard of thorns; 3 a wavy heartblade, a winged guard, a burning core
fn blade_of(level: u2) Blade {
    return switch (level) {
        0, 1 => .{ .length = 14, .width = 1.6, .curve = 1, .guard = 3, .grip = 4 },
        2 => .{ .length = 18, .width = 2, .teeth = true, .guard = 4, .grip = 5 },
        3 => .{
            .length = 22,
            .width = 2.4,
            .wave = 1,
            .guard = 5,
            .wings = true,
            .grip = 5,
            .core = true,
        },
    };
}

const great_blade = Blade{
    .length = 40,
    .width = 4.5,
    .wave = 0.6,
    .teeth = true,
    .guard = 9,
    .wings = true,
    .grip = 8,
};

fn along(at: [2]f64, dir: [2]f64, d: f64, s: f64) [2]f64 {
    return .{ at[0] + dir[0] * d - dir[1] * s, at[1] + dir[1] * d + dir[0] * s };
}

fn put_keep(c: Canvas, p: [2]f64, color: palette.Color, keep: f64) void {
    if (keep < 1 and !Canvas.keep_at(p[0], p[1], keep)) return;
    c.put(p[0], p[1], color);
}

/// a sword of blood, its hilt (the guard's middle) at `at`, the blade along `angle`: a grip
/// two px thick wrapped in ink, a ruby pommel, the guard by level, the blade lit pink on its
/// edge, wine on its back, a fuller or a snow core, a snow tip; `keep` thins it (ghosts)
fn sword_art(c: Canvas, at: [2]f64, angle: f64, b: Blade, t: usize, keep: f64) void {
    const dir = [2]f64{ @cos(angle), @sin(angle) };
    var d: f64 = -b.grip;
    while (d < 0) : (d += 0.5) {
        const band: palette.Color = if (@mod(d, 2) < 0.7) .ink else .wine;
        put_keep(c, along(at, dir, d, -0.5), band, keep);
        put_keep(c, along(at, dir, d, 0.5), .wine, keep);
    }
    const pommel = along(at, dir, -b.grip - 1, 0);
    put_keep(c, pommel, .red, keep);
    put_keep(c, .{ pommel[0] - dir[0], pommel[1] - dir[1] }, .wine, keep);
    put_keep(c, .{ pommel[0] - dir[1] * 0.8, pommel[1] + dir[0] * 0.8 }, .red, keep);
    put_keep(c, .{ pommel[0] + dir[1] * 0.8, pommel[1] - dir[0] * 0.8 }, .pink, keep);
    var g: f64 = -b.guard;
    while (g <= b.guard) : (g += 0.5) {
        const end = @abs(g) > b.guard - 1;
        const rise = if (b.wings) (g / b.guard) * (g / b.guard) * 3 else 0;
        put_keep(c, along(at, dir, rise, g), if (end) .ink else .wine, keep);
        put_keep(c, along(at, dir, rise + 0.6, g), if (end) .wine else .red, keep);
    }
    for ([_]f64{ -1, 1 }) |side| {
        const tip = side * b.guard;
        if (b.teeth) {
            put_keep(c, along(at, dir, 1.5, tip), .ink, keep);
            put_keep(c, along(at, dir, 2.5, tip), .snow, keep);
        } else if (b.wings) {
            put_keep(c, along(at, dir, 4, tip * 1.1), .snow, keep);
        } else {
            put_keep(c, along(at, dir, -1, tip), .ink, keep);
            put_keep(c, along(at, dir, -1.5, tip * 0.8), .wine, keep);
        }
    }
    d = 1;
    while (d <= b.length) : (d += 0.5) {
        const u = d / b.length;
        const half = b.width * (1 - u * u * u * 0.85);
        const bend = b.curve * u * u * b.length * 0.18 + b.wave * @sin(u * std.math.pi * 4) * 0.8;
        var s: f64 = -half;
        while (s <= half) : (s += 0.5) {
            const edge = s > half - 0.6;
            const back = s < -half + 0.6;
            const fuller: f64 = if (b.width > 3) 0.9 else 0.4;
            const middle = @abs(s) < fuller and u > 0.08 and u < 0.8;
            const core: palette.Color = if (b.core) (if ((t + @as(
                usize,
                @intFromFloat(d),
            )) % 9 == 0)
                .snow
            else
                .pink) else .wine;
            const inner: palette.Color = if (middle) core else .red;
            const body: palette.Color = if (back) .wine else inner;
            const color: palette.Color = if (edge) .pink else body;
            put_keep(c, along(at, dir, d, s - bend), color, keep);
        }
        if (b.teeth and @mod(d, 3) < 0.5 and u < 0.85) {
            put_keep(c, along(at, dir, d + 0.5, -half - 1 - bend), .wine, keep);
        }
    }
    put_keep(c, along(at, dir, b.length + 0.5, -b.curve * b.length * 0.18), .snow, keep);
    const fall = (t * 3) % 16;
    if (fall < 8 and keep >= 1) c.put(at[0] + 1, at[1] + 2 + float(fall), .red);
}

/// a key of a flight path: the frame, the hilt's spot
const Key = struct { t: f64, x: f64, y: f64 };

/// the hilt on a smooth path through its keys (catmull-rom)
fn path_at(keys: []const Key, t: f64) [2]f64 {
    if (t <= keys[0].t) return .{ keys[0].x, keys[0].y };
    var i: usize = 0;
    while (i + 2 < keys.len and t > keys[i + 1].t) i += 1;
    const k1 = keys[i];
    const k2 = keys[i + 1];
    const k0 = if (i > 0) keys[i - 1] else k1;
    const k3 = if (i + 2 < keys.len) keys[i + 2] else k2;
    const u = std.math.clamp((t - k1.t) / @max(0.001, k2.t - k1.t), 0, 1);
    const uu = u * u;
    const uuu = uu * u;
    var p: [2]f64 = undefined;
    inline for (0..2) |a| {
        const p0 = if (a == 0) k0.x else k0.y;
        const p1 = if (a == 0) k1.x else k1.y;
        const p2 = if (a == 0) k2.x else k2.y;
        const p3 = if (a == 0) k3.x else k3.y;
        p[a] = 0.5 * (2 * p1 + (-p0 + p2) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * uu +
            (-p0 + 3 * p1 - 3 * p2 + p3) * uuu);
    }
    return p;
}

/// where the living sword is and where its tip points: tip first along its flight, upright
/// and swaying while it rests
fn flight(keys: []const Key, t: f64, rest: f64) struct { at: [2]f64, angle: f64, speed: f64 } {
    const at = path_at(keys, t);
    const ahead = path_at(keys, t + 0.6);
    const behind = path_at(keys, t - 0.6);
    const vx = ahead[0] - behind[0];
    const vy = ahead[1] - behind[1];
    const speed = std.math.hypot(vx, vy) / 1.2;
    const idle = rest + @sin(t * 0.35) * 0.15;
    const heading = std.math.atan2(vy, vx);
    const blend = std.math.clamp((speed - 0.6) / 2, 0, 1);
    var diff = heading - idle;
    while (diff > std.math.pi) diff -= tau;
    while (diff < -std.math.pi) diff += tau;
    return .{ .at = at, .angle = idle + diff * blend, .speed = speed };
}

/// the smear of a fast blade: ribbons between where its tip and its middle were over the
/// last frames, snow at the lead, pink, red, wine at the tail
fn flight_smear(c: Canvas, keys: []const Key, t: f64, b: Blade) void {
    var k: f64 = 0;
    while (k < 3) : (k += 0.25) {
        const f = flight(keys, t - k, -1.57);
        if (f.speed < 3) continue;
        const dir = [2]f64{ @cos(f.angle), @sin(f.angle) };
        var d: f64 = b.length * 0.35;
        while (d <= b.length) : (d += 1) {
            const p = along(f.at, dir, d, 0);
            const tail: palette.Color = if (k < 2) .red else .wine;
            const lead: palette.Color = if (k < 1.2) .pink else tail;
            const color: palette.Color = if (k < 0.5) .snow else lead;
            if (k < 2 or Canvas.keep_at(p[0], p[1], 0.5)) c.put(p[0], p[1], color);
        }
    }
}

const light_frames = vampire_sets.frames;
const light_cx: f64 = 40;
const light_mob: f64 = 124;
const strikes = [_]usize{ 15, 27, 37 };

/// the light's flight (the same for every level, so the levels compare): it rests at the
/// shoulder, rises, soars into the sky over the crab, dives on it, swoops low past it, loops
/// up behind, cuts down in front, flies back, winds up, thrusts through, overshoots, arcs
/// high round and settles at the shoulder again
const light_keys = [_]Key{
    .{ .t = 0, .x = light_cx - 10, .y = gy - 24 },
    .{ .t = 5, .x = light_cx - 6, .y = gy - 32 },
    .{ .t = 9, .x = light_cx + 26, .y = gy - 54 },
    .{ .t = 12, .x = light_mob - 18, .y = gy - 50 },
    .{ .t = 15, .x = light_mob - 8, .y = gy - 14 },
    .{ .t = 18, .x = light_mob + 14, .y = gy - 8 },
    .{ .t = 21, .x = light_mob + 24, .y = gy - 34 },
    .{ .t = 24, .x = light_mob + 2, .y = gy - 50 },
    .{ .t = 27, .x = light_mob - 8, .y = gy - 14 },
    .{ .t = 31, .x = light_mob - 34, .y = gy - 20 },
    .{ .t = 34, .x = light_mob - 46, .y = gy - 28 },
    .{ .t = 37, .x = light_mob + 2, .y = gy - 14 },
    .{ .t = 40, .x = light_mob + 26, .y = gy - 20 },
    .{ .t = 45, .x = light_cx + 44, .y = gy - 52 },
    .{ .t = 50, .x = light_cx + 2, .y = gy - 40 },
    .{ .t = 54, .x = light_cx - 10, .y = gy - 24 },
    .{ .t = 60, .x = light_cx - 10, .y = gy - 24 },
};

const light_pose = vampire_sets.timeline(&.{
    .{ 0, 4 }, .{ 1, 9 }, .{ 2, 5 }, .{ 3, 8 }, .{ 2, 5 }, .{ 3, 4 }, .{ 6, 6 }, .{ 4, 10 },
    .{ 7, 5 },
});

/// the living sword (light) by level: conducted, never in the hand; a thread of blood from the
/// fingers to the hilt, drops shed along its flight; level 2 a drip trail, level 3 two ghosts
/// of it following and a burning core
fn living_sword(env: Env, comptime level: u2) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "conduct");
    const out = try env.arena.alloc(Canvas, light_frames);
    const b = blade_of(level);
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(81);
        const tf = float(t);
        var cut: ?usize = null;
        var cuts: f64 = 0;
        for (strikes) |s| if (vampire_sets.since(t, s)) |a| {
            cut = a;
            cuts += 1;
        };
        vampire_sets.shield(c.*, light_cx, gy, cuts / 3, t, .back);
        vampire_sets.fx_shadow(c.*, light_cx, gy, 6);
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = light_mob + cuts * 2 + (if (cut) |a| @min(2, float(a)) else 0),
            .gy = gy,
            .hurt = if (cut) |a| (if (a < 6) a / 2 else null) else null,
            .flash = cut == 0,
            .dark = 0.1 * cuts,
        });
        const frame = light_pose[t];
        try cast.vampire.put(env.arena, c.*, frame, light_cx, gy, .{});
        const f = flight(&light_keys, tf, -1.57);
        const ground_y = gy + 1;
        if (f.at[1] < gy - 4) {
            const sx = f.at[0] + @cos(f.angle) * b.length * 0.5;
            put_keep(c.*, .{ sx - 1, ground_y }, .navy, 0.6);
            put_keep(c.*, .{ sx, ground_y }, .navy, 0.8);
            put_keep(c.*, .{ sx + 1, ground_y }, .navy, 0.6);
        }
        if (t >= 4 and t < 52) {
            const hand = cast.vampire.mark("hand", frame, light_cx, gy);
            const pulse = (t / 2) % 5;
            for (0..5) |k| {
                const u = float(k) / 5;
                const p = vampire_sets.arc_at(.{ hand.x + 2, hand.y }, f.at, -6, u);
                if (k == pulse) c.put(p[0], p[1], .pink) else if (k % 2 == 0) put_keep(
                    c.*,
                    p,
                    .wine,
                    0.7,
                );
            }
        }
        flight_smear(c.*, &light_keys, tf, b);
        if (level == 3) for ([_]f64{ 2, 1 }) |lag| {
            const ghost = flight(&light_keys, tf - lag, -1.57);
            sword_art(c.*, ghost.at, ghost.angle, b, t, 0.55 - lag * 0.2);
        };
        if (level >= 2) for (0..4) |k| {
            const age = (t + k * 3) % 10;
            const was = path_at(&light_keys, tf - float(age));
            const y = was[1] + float(age * age) * 0.12 + 2;
            if (y < ground_y) c.put(was[0], y, if (age < 4) .red else .wine);
        };
        sword_art(c.*, f.at, f.angle, b, t, 1);
        for (strikes, 0..) |s, k| if (vampire_sets.since(t, s)) |a| {
            vampire_sets.hit(c.*, light_mob - 6 + float(k), gy - 11, a, k == 2 or level == 3);
            vampire_sets.spray(
                c.*,
                light_mob - 6,
                gy - 10,
                gy,
                a,
                k * 13 + 3,
                5 + 2 * @as(usize, level),
                -1.2 - float(k) * 0.4,
                1.8,
            );
            if (a < 3) form_fx.star(
                c.*,
                light_mob - 6,
                gy - 11,
                4 + float(level) * 2,
                3,
                &.{ .snow, .pink, .red },
            );
        };
        vampire_sets.shield(c.*, light_cx, gy, cuts / 3, t, .front);
    }
    return out;
}

fn sword1(env: Env) ![]Canvas {
    return living_sword(env, 1);
}

fn sword2(env: Env) ![]Canvas {
    return living_sword(env, 2);
}

fn sword3(env: Env) ![]Canvas {
    return living_sword(env, 3);
}

const forge_frames = 72;
const forge_full = 34;
const forge_spin = 38;
const forge_launch = 42;
const forge_stick = 50;
const forge_melt = 60;
const forge_cx: f64 = 36;

/// the great sword (light hold, full charge only), forged: blood streams up out of the shield
/// and the grass into a whirl over the head; the hilt forms first, then the blade grows out of
/// it a section at a time, sparks at its growing end, runes running up its core; full: a
/// flash, it spins once overhead, turns tip first and rockets through the crabs, then buries
/// itself in the ground beyond: a fan of blood thorns bursts round it, a shock ring; it stands
/// quivering, then melts into drops that fly home
fn forge(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "conduct");
    const out = try env.arena.alloc(Canvas, forge_frames);
    const crabs = [_]f64{ 96, 126, 156 };
    const stick_x: f64 = 186;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(82);
        const frame: usize = switch (t) {
            0...2 => 0,
            3...forge_launch - 1 => 5,
            forge_launch...forge_launch + 9 => 6,
            else => 4,
        };
        const grow = std.math.clamp(float(t -| 6) / float(forge_full - 6), 0, 1);
        var b = great_blade;
        b.length = 4 + 36 * vampire_sets.ease_out(grow);
        var at = [2]f64{ forge_cx + 2, gy - 34 + @sin(float(t) * 0.3) };
        var angle: f64 = -1.57;
        if (vampire_sets.since(t, forge_spin)) |a| {
            const spin = std.math.clamp(float(a) / 4, 0, 1);
            angle = -1.57 + spin * (tau + 1.57 + 0.12);
        }
        var flown: f64 = 0;
        if (vampire_sets.since(t, forge_launch)) |a| {
            const u = std.math.clamp(float(a) / float(forge_stick - forge_launch), 0, 1);
            flown = u * u;
            at = .{ vampire_sets.lerp(
                forge_cx + 2,
                stick_x - 30,
                flown,
            ), vampire_sets.lerp(gy - 34, gy - 18, flown) };
            angle = 0.12 + flown * 0.5;
        }
        const stuck = vampire_sets.since(t, forge_stick);
        if (stuck) |a| {
            at = .{ stick_x - 22, gy - 34 };
            angle = 1.1 + @sin(float(a) * 1.7) * 0.06 * @max(0, 1 - float(a) / 8);
        }
        const stacks: f64 = 3 - grow * 2;
        vampire_sets.shield(c.*, forge_cx, gy, stacks, t, .back);
        vampire_sets.fx_shadow(c.*, forge_cx, gy, 6);
        if (stuck) |a| {
            thorn_fan(c.*, stick_x, a);
            if (a < 7) form_fx.loop(
                c.*,
                stick_x,
                gy + 1,
                6 + float(a) * 7,
                1.5 + float(a) * 1.6,
                if (a < 2) .snow else .red,
                if (a < 2) 0 else 2,
                0,
            );
            if (a < 10) vampire_sets.dust(c.*, stick_x, gy, a, 18);
        }
        for (crabs, 0..) |mx, k| {
            var struck: ?usize = null;
            if (vampire_sets.since(t, forge_launch)) |a| {
                var s: usize = 0;
                while (s <= a) : (s += 1) {
                    const u = std.math.clamp(float(s) / float(forge_stick - forge_launch), 0, 1);
                    const tip = vampire_sets.lerp(forge_cx + 2, stick_x - 30, u * u) + 40;
                    if (tip >= mx - 6) {
                        struck = a - s;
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
                vampire_sets.spray(c.*, mx - 2, gy - 12, gy, a, k * 7 + 81, 12, -0.4, 2.6);
            }
        }
        try cast.vampire.put(env.arena, c.*, frame, forge_cx, gy, .{});
        if (t >= 4 and t < forge_launch) {
            vampire_sets.eyes_flare(c.*, cast.vampire.mark("face", frame, forge_cx, gy), t);
            for (0..@as(usize, @intFromFloat(6 + grow * 12))) |k| {
                const life = (t + k * 3) % 10;
                const u = float(life) / 10;
                const from: [2]f64 = if (k % 3 == 0) .{
                    forge_cx - 9,
                    gy - 14,
                } else .{ forge_cx + (noise(
                    k,
                    t / 10,
                ) - 0.5) * 70, gy + 1 };
                const spiral = [2]f64{
                    at[0] + @cos(float(t) * 0.5 + float(k)) * 8 * (1 - u),
                    at[1] - b.length * 0.5,
                };
                const p = vampire_sets.arc_at(from, spiral, 10, vampire_sets.ease_in(u));
                c.put(p[0], p[1], if (k % 3 == 0) .pink else .red);
                if (life < 6) c.put(p[0], p[1] + 1, .wine);
            }
        }
        if (flown > 0 and stuck == null) {
            var x = forge_cx + 4;
            while (x < at[0]) : (x += 1) {
                const y = vampire_sets.lerp(
                    gy - 34,
                    gy - 18,
                    (x - forge_cx) / (stick_x - forge_cx),
                );
                const keep = 0.95 - (at[0] - x) / 120;
                put_keep(c.*, .{ x, y }, .red, keep);
                put_keep(c.*, .{ x, y - 1 }, .pink, keep * 0.6);
                put_keep(c.*, .{ x, y + 1 }, .wine, keep * 0.7);
            }
        }
        const melt = if (vampire_sets.since(t, forge_melt)) |a| 1 - float(a) / 8 else 1;
        if (melt > 0) sword_art(c.*, at, angle, b, t, melt);
        if (t >= 6 and t < forge_full) {
            const dir = [2]f64{ @cos(angle), @sin(angle) };
            const end = along(at, dir, b.length, 0);
            for (0..4) |k| {
                const a = noise(k, t) * tau;
                c.put(
                    end[0] + @cos(a) * 2.5,
                    end[1] + @sin(a) * 2.5,
                    if (k % 2 == 0) .snow else .pink,
                );
            }
            const rune = @mod(float(t) * 2, b.length);
            c.put(at[0], at[1] - rune, .snow);
        }
        if (vampire_sets.since(t, forge_full)) |a| if (a < 4) {
            form_fx.star(c.*, at[0], at[1] - 20, 12, 18, &.{ .snow, .pink, .red });
            form_fx.loop(c.*, at[0], at[1] - 20, 8 + float(a) * 5, 8 + float(a) * 5, .pink, 3, 0);
        };
        if (vampire_sets.since(t, forge_melt)) |a| {
            var p: usize = 0;
            while (p < 5) : (p += 1) {
                const u = vampire_sets.ease_in(std.math.clamp(
                    (float(a) - float(p) * 2) / 12,
                    0,
                    1,
                ));
                vampire_sets.drop_home(
                    c.*,
                    .{ stick_x - 10, gy - 20 },
                    .{ forge_cx + 2, gy - 13 },
                    u,
                    24,
                );
            }
        }
        vampire_sets.shield(c.*, forge_cx, gy, stacks, t, .front);
    }
    return out;
}

fn thorn_color(rise: f64, height: f64) palette.Color {
    if (rise > height - 1.5) return .snow;
    return if (rise > height - 4) .pink else .red;
}

/// blood thorns bursting up round a buried blade, leaning out, lit at their tips, sinking back
fn thorn_fan(c: Canvas, x: f64, age: usize) void {
    if (age > 22) return;
    const grow = @min(1, float(age) / 3) * (1 - std.math.clamp(float(age -| 14) / 8, 0, 1));
    for (0..9) |k| {
        const off = (float(k) - 4) * 5;
        const height = (6 + noise(k, 41) * 10) * grow;
        const lean = off * 0.06;
        var rise: f64 = 0;
        while (rise < height) : (rise += 1) {
            const px = x + off + lean * rise;
            const py = gy - rise;
            c.put(
                px,
                py,
                thorn_color(rise, height),
            );
            if (rise < height * 0.5) c.put(px + 1, py, .wine);
        }
    }
}

// heavy ideas (the user: "suggest multiple ideas for both heavy and heavy hold to fit with
// the light ones"): a a halo of swords, the nova in blades; b a whirl of blades round the
// body; c the sword falls out of the sky with its phantoms
const Heavy = enum { halo, whirl, fall };
const heavy_crabs = [_]f64{ 48, 72, 138, 162 };
const heavy_cx: f64 = 104;
const heavy_gather = 6;
const heavy_out = 16;
const heavy_back = 30;
const halo_swords = 8;

/// the halo's ring: out to the nova's reach, then home
fn halo_r(t: usize) f64 {
    if (t >= heavy_back) return 74 * (1 - vampire_sets.ease_in(float(t - heavy_back) / 8));
    return 16 + vampire_sets.ease_out(float(t -| heavy_out) / 7) * 58;
}

/// where halo sword `k` is: formed round the body, flung out to the nova's reach, held, home
fn halo_at(t: usize, k: usize) ?struct { at: [2]f64, angle: f64 } {
    if (t < heavy_gather + k / 2) return null;
    const a = float(k) / halo_swords * tau + float(t) * (if (t < heavy_out) @as(
        f64,
        0.08,
    ) else 0.02);
    var r: f64 = 16;
    if (vampire_sets.since(t, heavy_out)) |s| r = 16 + vampire_sets.ease_out(float(s) / 7) * 58;
    if (vampire_sets.since(t, heavy_back)) |s| {
        const home = vampire_sets.ease_in(float(s) / 8);
        if (home >= 1) return null;
        r = 74 * (1 - home);
    }
    const at = [2]f64{ heavy_cx + @cos(a) * r, gy - 14 + @sin(a) * r * 0.3 };
    const out_angle = std.math.atan2(@sin(a) * 0.3, @cos(a));
    return .{ .at = at, .angle = if (t >= heavy_back) out_angle + std.math.pi else out_angle };
}

/// where whirl sword `k` is: orbiting the body, faster and wider, then folding back together
fn whirl_at(t: usize, k: usize) ?struct { at: [2]f64, angle: f64 } {
    if (t < heavy_gather) return null;
    const s = float(t - heavy_gather);
    const spin = s * s * 0.012 + s * 0.25 + float(k) * tau / 4;
    var r = 10 + @min(1, s / 18) * 34;
    if (vampire_sets.since(t, heavy_back + 4)) |b| {
        const fold = vampire_sets.ease_in(float(b) / 8);
        if (fold >= 1) return null;
        r *= 1 - fold;
    }
    const at = [2]f64{
        heavy_cx + @cos(spin) * r,
        gy - 14 + @sin(spin) * r * 0.32 - float(k % 2) * 3,
    };
    return .{ .at = at, .angle = spin + std.math.pi / 2.0 };
}

/// where fall sword `k` is (k 0 the real one, 1..5 its phantoms): up off the top of the screen,
/// a glint, then down in a column onto the spot ahead, stuck, gone
fn fall_at(t: usize, k: usize) ?struct { at: [2]f64, angle: f64, keep: f64 } {
    const spot = 136 + (float(k) - 2.5) * 9 * (if (k == 0) @as(f64, 0) else 1);
    if (t < heavy_gather) return null;
    if (t < heavy_out) {
        if (k != 0) return null;
        const u = float(t - heavy_gather) / float(heavy_out - heavy_gather);
        return .{ .at = .{ heavy_cx + 4, gy - 30 - u * u * 80 }, .angle = -1.57, .keep = 1 };
    }
    const drop = float(t -| (heavy_out + 4 + k));
    if (t < heavy_out + 4 + k) return null;
    const y = @min(gy - 26, -20 + drop * drop * 2.5);
    if (t > heavy_back + 10) return null;
    return .{ .at = .{ spot, y }, .angle = 1.57, .keep = if (k == 0) 1 else 0.7 };
}

fn heavy_strip(env: Env, comptime kind: Heavy) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "magic");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const b = blade_of(2);
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(83);
        const frame: usize = switch (t) {
            0...2 => 0,
            3...heavy_out - 1 => if (kind == .fall) 2 else 4,
            heavy_out...heavy_back - 1 => if (kind == .fall) 3 else 5,
            else => 11,
        };
        const stacks: f64 = if (t >= heavy_gather + 4) 1 else 3;
        vampire_sets.shield(c.*, heavy_cx, gy, stacks, t, .back);
        if (kind == .halo and t >= heavy_out) {
            const r = halo_r(t);
            if (r > 2) nova_ring(c.*, heavy_cx, r, t, .back);
        }
        if (kind == .whirl and t >= heavy_gather and t < heavy_back + 12) {
            const s = float(t - heavy_gather);
            const r = 10 + @min(1, s / 18) * 34;
            for (0..48) |k| {
                const a = float(k) / 48 * tau - s * 0.3;
                if ((k + t) % 3 == 0) continue;
                c.put(
                    heavy_cx + @cos(a) * r,
                    gy + 1 + @sin(a) * r * 0.22,
                    if (k % 4 == 0) .red else .wine,
                );
            }
        }
        vampire_sets.fx_shadow(c.*, heavy_cx, gy, 6);
        for (heavy_crabs, 0..) |mx, k| {
            const left = mx < heavy_cx;
            const struck = heavy_struck(kind, t, mx);
            const push = if (struck) |a| vampire_sets.ease_out(float(a) / 6) * 8 else 0;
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
                    7,
                    if (left) -2.3 else -0.8,
                    1.8,
                );
                vampire_sets.drop_home(
                    c.*,
                    .{ x, gy - 10 },
                    .{ heavy_cx, gy - 14 },
                    vampire_sets.ease_in(float(a -| 8) / 12),
                    14,
                );
            }
        }
        try cast.vampire.put(env.arena, c.*, frame, heavy_cx, gy, .{});
        if (vampire_sets.since(t, heavy_gather)) |a| {
            const hand = cast.vampire.mark("hand", frame, heavy_cx, gy);
            spend(c.*, heavy_cx, .{ hand.x, hand.y }, a);
            if (a < 10) vampire_sets.eyes_flare(
                c.*,
                cast.vampire.mark("face", frame, heavy_cx, gy),
                t,
            );
        }
        switch (kind) {
            .halo => for (0..halo_swords) |k| {
                const s = halo_at(t, k) orelse continue;
                sword_art(c.*, s.at, s.angle, b, t + k, 1);
            },
            .whirl => {
                for (0..4) |k| {
                    const s = whirl_at(t, k) orelse continue;
                    for (1..4) |lag| if (whirl_at(t -| lag, k)) |g| {
                        const dir = [2]f64{ @cos(g.angle), @sin(g.angle) };
                        const p = along(g.at, dir, b.length * 0.7, 0);
                        put_keep(c.*, p, if (lag == 1) .pink else .red, 1 - float(lag) * 0.25);
                    };
                    sword_art(c.*, s.at, s.angle, b, t + k, 1);
                }
            },
            .fall => {
                if (t >= heavy_out - 2 and t < heavy_out + 4) form_fx.star(
                    c.*,
                    136,
                    6,
                    6,
                    4,
                    &.{ .snow, .pink },
                );
                for (0..6) |k| {
                    const s = fall_at(t, k) orelse continue;
                    var trail: f64 = 4;
                    while (trail < 22) : (trail += 1) put_keep(
                        c.*,
                        .{ s.at[0], s.at[1] - trail },
                        if (trail < 10) .pink else .red,
                        (1 - trail / 22) * s.keep,
                    );
                    sword_art(c.*, s.at, s.angle, b, t + k, s.keep);
                }
                if (vampire_sets.since(t, heavy_out + 8)) |a| {
                    thorn_fan(c.*, 136, a);
                    if (a < 6) form_fx.loop(
                        c.*,
                        136,
                        gy + 1,
                        6 + float(a) * 6,
                        1.5 + float(a) * 1.4,
                        if (a < 2) .snow else .red,
                        if (a < 2) 0 else 2,
                        0,
                    );
                }
            },
        }
        if (kind == .halo and t >= heavy_out) {
            const r = halo_r(t);
            if (r > 2) nova_ring(c.*, heavy_cx, r, t, .front);
        }
        vampire_sets.shield(c.*, heavy_cx, gy, stacks, t, .front);
    }
    return out;
}

/// the frames since a heavy struck the crab at `mx`, or null
fn heavy_struck(kind: Heavy, t: usize, mx: f64) ?usize {
    var at: usize = heavy_gather;
    while (at <= t) : (at += 1) {
        const hit = switch (kind) {
            .halo => at >= heavy_out and halo_r(at) >= @abs(mx - heavy_cx) - 6,
            .whirl => blk: {
                const s = float(at - heavy_gather);
                break :blk 10 + @min(1, s / 18) * 34 + 18 >= @abs(mx - heavy_cx);
            },
            .fall => at >= heavy_out + 8 and @abs(mx - 136) < 30,
        };
        if (hit) return t - at;
    }
    return null;
}

fn heavy_halo(env: Env) ![]Canvas {
    return heavy_strip(env, .halo);
}

fn heavy_whirl(env: Env) ![]Canvas {
    return heavy_strip(env, .whirl);
}

fn heavy_fall(env: Env) ![]Canvas {
    return heavy_strip(env, .fall);
}

// heavy hold ideas (exsanguinate in the nova's style, with swords, the rain from a seen
// source): a a cathedral of swords raised in three rings, flung up into a moon of blood that
// bursts into the rain, the swords falling with it; b the blood of every crab drawn into one
// giant sword over them that falls and shatters into the rain; c a storm cloud of blades
// gathered overhead that pours swords and blood
const Hold = enum { cathedral, giant, storm };
const hold_frames = 90;
const hold_pulses = [_]usize{ 12, 22, 32 };
const hold_full = 40;
const hold_release = 44;
const hold_rain = 56;
const hold_home = 74;
const hold_cx: f64 = 56;
const hold_crabs = [_]f64{ 108, 132, 158, 182 };
const source = [2]f64{ 140, 16 };

/// the rain out of its source: drops falling from the source's underside over the crabs,
/// splashing; `power` 0..1 its strength
fn blood_rain(c: Canvas, from_y: f64, x0: f64, x1: f64, t: usize, power: f64) void {
    const count: usize = @intFromFloat(power * 40);
    for (0..count) |k| {
        const period: usize = 9 + k % 4;
        const age = (t + k * 5) % period;
        const lane = (t + k * 5) / period;
        const x = x0 + noise(k, lane) * (x1 - x0);
        const y = from_y + float(age) / float(period) * (gy - from_y);
        c.put(x, y, .red);
        c.put(x, y - 1, .red);
        c.put(x, y - 2, .wine);
        if (age + 1 == period) {
            c.put(x - 1, gy, .red);
            c.put(x + 1, gy, .red);
            c.put(x, gy - 1, .pink);
        }
    }
}

fn hold_strip(env: Env, comptime kind: Hold) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "magic");
    const out = try env.arena.alloc(Canvas, hold_frames);
    const b = blade_of(2);
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(84);
        const frame: usize = switch (t) {
            0...2 => 0,
            3...6 => 6,
            7...hold_full - 1 => 7,
            hold_full...hold_release + 2 => 8,
            hold_release + 3...hold_home => 9,
            hold_home + 1...hold_home + 8 => 10,
            else => 11,
        };
        var stacks: f64 = 5;
        for (hold_pulses) |p| if (vampire_sets.since(t, p)) |a| {
            stacks -= @min(1.66, float(a) / 4 * 1.66);
        };
        if (t > hold_home) stacks = @min(5, float(t - hold_home) / 3);
        vampire_sets.shield(c.*, hold_cx, gy, stacks, t, .back);
        const charge = std.math.clamp(float(t -| 6) / float(hold_full - 6), 0, 1);
        const raining = t >= hold_rain and t < hold_home;
        const rain_power: f64 = if (raining) @min(
            1,
            float(t - hold_rain) / 4,
        ) * (1 - std.math.clamp(
            float(t -| (hold_home - 6)) / 6,
            0,
            1,
        )) else 0;
        if (raining) blood_rain(
            c.*,
            if (kind == .giant) 30 else source[1] + 10,
            96,
            196,
            t,
            rain_power,
        );
        vampire_sets.fx_shadow(c.*, hold_cx, gy, 6);

        // the crabs: drained, speared and lifted, soaked
        for (hold_crabs, 0..) |mx, k| {
            const struck = vampire_sets.since(t, hold_rain + k * 2);
            const pale = if (kind == .giant) charge * 0.6 else 0;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx + (if (kind == .giant and t < hold_full and t > 8 and t % 3 == 0) @as(
                    f64,
                    1,
                ) else 0),
                .gy = gy,
                .pale = pale,
                .hurt = if (struck) |a| (if (a < 12) a / 4 else null) else null,
                .flash = struck == 0,
                .dark = if (struck != null) 0.35 else 0,
            });
            if (struck) |a| if (a < 14) {
                vampire_sets.hit(c.*, mx - 2, gy - 10, a, a < 2);
                vampire_sets.spray(c.*, mx - 2, gy - 10, gy, a, k * 9 + 3, 6, -1.57, 1.6);
            };
            if (kind == .giant and t >= 8 and t < hold_full) {
                const top = [2]f64{ 140, 26 + (1 - charge) * 10 };
                const pulse = @mod(float(t) * 0.12 + float(k) * 0.25, 1.0);
                const from = [2]f64{ mx - 2, gy - 12 };
                var u: f64 = 0;
                while (u <= 1) : (u += 0.04) {
                    const p = vampire_sets.arc_at(from, top, 10, u);
                    const near = @abs(u - pulse) < 0.06;
                    if (near or Canvas.keep_at(p[0], p[1], 0.55)) c.put(
                        p[0],
                        p[1],
                        if (near) .pink else .red,
                    );
                }
            }
            if (t >= hold_home - 4) {
                const u = vampire_sets.ease_in(std.math.clamp(
                    float(t - (hold_home - 4)) / 12,
                    0,
                    1,
                ));
                vampire_sets.drop_home(c.*, .{ mx - 2, gy - 10 }, .{ hold_cx + 2, gy - 13 }, u, 16);
            }
        }
        try cast.vampire.put(env.arena, c.*, frame, hold_cx, gy, .{});
        if (t >= 6 and t < hold_release) vampire_sets.eyes_flare(
            c.*,
            cast.vampire.mark("face", frame, hold_cx, gy),
            t,
        );
        for (hold_pulses) |p| if (vampire_sets.since(t, p)) |a| {
            const hand = cast.vampire.mark("hand", frame, hold_cx, gy);
            spend(c.*, hold_cx, .{ hand.x, hand.y }, a);
            if (a < 6) form_fx.loop(
                c.*,
                hold_cx,
                gy - 12,
                30 - float(a) * 5,
                9 - float(a) * 1.5,
                .red,
                3,
                float(t),
            );
        };
        if (vampire_sets.since(t, hold_full)) |a| if (a < 4) {
            form_fx.star(c.*, hold_cx, gy - 14, 14, 10, &.{ .snow, .pink, .red });
        };

        switch (kind) {
            .cathedral => cathedral(c.*, t, b),
            .giant => giant(c.*, t, charge),
            .storm => storm(c.*, t, charge, b),
        }
        vampire_sets.shield(c.*, hold_cx, gy, stacks, t, .front);
    }
    return out;
}

/// idea a: three rings of swords rise round the body with the pulses, tips up; full: flung up
/// into a moon of blood over the crabs that swells, beats and bursts into the rain, the swords
/// falling out of it onto the crabs
fn cathedral(c: Canvas, t: usize, b: Blade) void {
    const moon = source;
    for (hold_pulses, 0..) |p, ring| {
        const risen = vampire_sets.since(t, p) orelse continue;
        for (0..6) |k| {
            const a = float(k) / 6 * tau + float(ring) * 0.5;
            const r = 22 + float(ring) * 14;
            const base = [2]f64{ hold_cx + @cos(a) * r, gy + 1 + @sin(a) * r * 0.24 };
            const up = @min(1, float(risen) / 4);
            var at = [2]f64{ base[0], base[1] - 6 * up };
            var angle: f64 = -1.57;
            var keep: f64 = 1;
            if (vampire_sets.since(t, hold_release)) |f| {
                const u = vampire_sets.ease_in(std.math.clamp(float(f) / 8, 0, 1));
                at = .{ vampire_sets.lerp(base[0], moon[0], u), vampire_sets.lerp(
                    base[1] - 6,
                    moon[1],
                    u,
                ) };
                if (u >= 1) keep = 0;
            }
            if (vampire_sets.since(t, hold_rain)) |f| {
                const i = ring * 6 + k;
                const delay = (i * 7) % 12;
                const lane = 102 + noise(i, 7) * 90;
                const fall = float(f) - float(delay);
                if (fall < 0) {
                    keep = 0;
                } else {
                    const u = std.math.clamp(fall / 7, 0, 1);
                    at = .{ vampire_sets.lerp(moon[0], lane, u), vampire_sets.lerp(
                        moon[1] + 6,
                        gy - 17,
                        u * u,
                    ) };
                    angle = 1.57 + (lane - moon[0]) * 0.004 * (1 - u);
                    keep = if (t > hold_home) 0 else 0.95;
                }
            }
            if (keep > 0) sword_art(c, at, angle, b, t + k, keep);
        }
    }
    if (t >= hold_release + 6 and t < hold_rain + 4) {
        const beat = @abs(@sin(float(t) * 0.6));
        const r = 4 + float(@min(t - hold_release - 6, 8)) * 0.8 + beat * 2;
        blood_moon(c, moon, r, t);
    }
    if (vampire_sets.since(t, hold_rain)) |a| if (a < 10) {
        form_fx.loop(
            c,
            moon[0],
            moon[1],
            8 + float(a) * 6,
            6 + float(a) * 4,
            if (a < 2) .snow else .red,
            if (a < 2) 0 else 3,
            0,
        );
        vampire_sets.gout(c, moon[0], moon[1], gy, a, 7, 2);
    };
}

/// a moon of blood swelling over the crabs: a wine rim, a red body, a pink lit crescent, a
/// halo, drops dripping off its underside
fn blood_moon(c: Canvas, at: [2]f64, r: f64, t: usize) void {
    orb(c, at[0], at[1], r);
    form_fx.hoop(c, at[0], at[1], .pink);
    for (0..3) |k| {
        const fall = (t * 2 + k * 5) % 14;
        c.put(at[0] - r * 0.5 + float(k) * r * 0.5, at[1] + r + float(fall), .red);
    }
}

/// idea b: the crabs' blood drawn up in streams into one giant sword forming tip down over
/// them; full: it falls, splits the ground and shatters, the shards and blood thrown up and
/// raining down
fn giant(c: Canvas, t: usize, charge: f64) void {
    var b = great_blade;
    b.length = 6 + 44 * charge;
    if (t < hold_rain) {
        var at = [2]f64{ 140, 26 - 6 };
        if (vampire_sets.since(t, hold_release)) |f| {
            const u = std.math.clamp(float(f) / float(hold_rain - hold_release), 0, 1);
            at[1] = vampire_sets.lerp(20, gy - 50, u * u);
        }
        if (t >= 8) sword_art(c, at, 1.57, b, t, 1);
    }
    if (vampire_sets.since(t, hold_rain)) |a| {
        if (a < 30) for (0..9) |k| {
            const off = (float(k) - 4) * 6;
            var d: f64 = 0;
            while (d < @min(float(a) * 4, 10 + noise(k, 2) * 14)) : (d += 1) c.put(
                140 + off * d * 0.12 + off * 0.2,
                gy + 1 + float(k % 3) * 0.3,
                .ink,
            );
        };
        if (a < 14) for (0..12) |k| {
            const ang = -std.math.pi * (0.1 + 0.8 * noise(k, 9));
            const v = 2 + noise(k, 10) * 2.5;
            const x = 140 + @cos(ang) * v * float(a);
            const y = gy - 20 + @sin(ang) * v * float(a) + 0.25 * float(a * a);
            if (y < gy) {
                c.put(x, y, if (k % 3 == 0) .snow else .red);
                c.put(x + 1, y, .pink);
            }
        };
        if (a < 6) form_fx.star(c, 140, gy - 16, 20, 16, &.{ .snow, .pink, .red });
        if (a < 8) form_fx.loop(c, 140, gy + 1, 8 + float(a) * 8, 2 + float(a) * 2, .red, 2, 0);
        thorn_fan(c, 140, a);
    }
}

/// idea c: a storm cloud of blood gathering over the crabs, blades whirling in it, red
/// lightning; full: it pours a downpour of falling swords and blood, then thins away
fn storm(c: Canvas, t: usize, charge: f64, b: Blade) void {
    if (t < 6 or t > hold_home + 6) return;
    const thin = std.math.clamp(float(t -| hold_home) / 6, 0, 1);
    const size = (0.3 + 0.7 * charge) * (1 - thin);
    const cx = source[0];
    const cy = source[1];
    red_cloud(c, cx, cy, 38 * size, 9 * size, t);
    red_cloud(c, cx - 22 * size, cy + 3, 18 * size, 6 * size, t + 5);
    red_cloud(c, cx + 24 * size, cy + 2, 18 * size, 6 * size, t + 9);
    for (0..18) |k| {
        if (!Canvas.keep_at(cx, cy, 1)) break;
        const x = cx + (noise(k, 20) - 0.5) * 70 * size;
        const y = cy + (noise(k, 21) - 0.5) * 14 * size;
        if (Canvas.keep_at(x, y, 0.6)) c.put(x, y, if (k % 2 == 0) .red else .wine);
    }
    if (t < hold_rain) for (0..3) |k| {
        const a = float(t) * 0.5 + float(k) * tau / 3;
        sword_art(
            c,
            .{ cx + @cos(a) * 22 * size, cy + @sin(a) * 4 * size },
            a + std.math.pi / 2.0,
            blade_of(1),
            t + k,
            0.8,
        );
    };
    if (t % 7 < 2 and charge > 0.4) {
        var y = cy + 6;
        var x = cx + (noise(t / 7, 5) - 0.5) * 50;
        while (y < cy + 20) : (y += 1) {
            x += (noise(@intFromFloat(y), t) - 0.5) * 3;
            c.put(x, y, if (y < cy + 10) .snow else .pink);
        }
    }
    if (vampire_sets.since(t, hold_rain)) |a| if (t < hold_home) for (0..7) |k| {
        const period: usize = 8;
        const age = (a + k * 3) % period;
        const lane = (a + k * 3) / period;
        const x = 100 + noise(k, lane) * 92;
        const y = cy + 8 + float(age) / float(period) * (gy - cy - 14);
        sword_art(c, .{ x, y }, 1.57, b, t + k, 0.9);
        if (age + 1 == period) thorn_fan(c, x, 2);
    };
}

/// a billow of the storm cloud: wine below, red in the middle, pink lit tops, churning
fn red_cloud(c: Canvas, cx: f64, cy: f64, rx: f64, ry: f64, t: usize) void {
    if (rx < 1) return;
    var y = @floor(cy - ry);
    while (y <= cy + ry) : (y += 1) {
        var x = @floor(cx - rx);
        while (x <= cx + rx) : (x += 1) {
            const dx = (x - cx) / rx;
            const dy = (y - cy) / ry;
            const ft = float(t);
            const lump = 0.15 * @sin(x * 0.4 + ft * 0.2) + 0.1 * @sin(x * 0.17 - ft * 0.1);
            const d = dx * dx + dy * dy;
            if (d > 1 + lump) continue;
            if (!Canvas.keep_at(
                x + float(t / 3),
                y,
                if (d > 0.7) @as(f64, 0.55) else 0.9,
            )) continue;
            const under: palette.Color = if (dy > 0.35) .wine else .red;
            const color: palette.Color = if (dy < -0.5) .pink else under;
            c.put(x, y, color);
        }
    }
}

fn hold_cathedral(env: Env) ![]Canvas {
    return hold_strip(env, .cathedral);
}

fn hold_giant(env: Env) ![]Canvas {
    return hold_strip(env, .giant);
}

fn hold_storm(env: Env) ![]Canvas {
    return hold_strip(env, .storm);
}

const w = vampire_sets.side_w;
const h = vampire_sets.side_h;
const n = vampire_sets.frames;

pub const strips = [_]FormStrip{
    .{ .name = "set_sword1", .frames = n, .make = sword1, .w = w, .h = h },
    .{ .name = "set_sword2", .frames = n, .make = sword2, .w = w, .h = h },
    .{ .name = "set_sword3", .frames = n, .make = sword3, .w = w, .h = h },
    .{ .name = "set_forge", .frames = forge_frames, .make = forge, .w = w, .h = h },
    .{ .name = "set_heavy_halo", .frames = n, .make = heavy_halo, .w = w, .h = h },
    .{ .name = "set_heavy_whirl", .frames = n, .make = heavy_whirl, .w = w, .h = h },
    .{ .name = "set_heavy_fall", .frames = n, .make = heavy_fall, .w = w, .h = h },
    .{
        .name = "set_hold_cathedral",
        .frames = hold_frames,
        .make = hold_cathedral,
        .w = w,
        .h = h,
    },
    .{ .name = "set_hold_giant", .frames = hold_frames, .make = hold_giant, .w = w, .h = h },
    .{ .name = "set_hold_storm", .frames = hold_frames, .make = hold_storm, .w = w, .h = h },
    .{ .name = "set_nova", .frames = n, .make = nova, .w = w, .h = h },
    .{ .name = "set_exsanguinate", .frames = exs_frames, .make = exsanguinate, .w = w, .h = h },
};
