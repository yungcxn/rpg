//! set e, blood magic, the spender: the living sword by level, the forge, the whirl of blades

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
const light_mob: f64 = 76;
const light_far: f64 = 142;
const strikes = [_]usize{ 13, 21, 26 };

/// the light's swings (the same for every level, so the levels compare; round 5: never from
/// above; round 6: "should not autotarget enemy and work in a certain range but swing in front
/// of the player"): from the shoulder a slash down across the front, a curl up, a backhand, drawn
/// back level, a thrust out to the reach's end (about 50 px), home; a crab past the reach is
/// never touched
const light_keys = [_]Key{
    .{ .t = 0, .x = light_cx - 10, .y = gy - 22 },
    .{ .t = 5, .x = light_cx - 4, .y = gy - 27 },
    .{ .t = 9, .x = light_cx + 12, .y = gy - 31 },
    .{ .t = 12, .x = light_cx + 30, .y = gy - 18 },
    .{ .t = 15, .x = light_cx + 44, .y = gy - 8 },
    .{ .t = 18, .x = light_cx + 42, .y = gy - 27 },
    .{ .t = 21, .x = light_cx + 28, .y = gy - 13 },
    .{ .t = 24, .x = light_cx + 10, .y = gy - 19 },
    .{ .t = 27, .x = light_cx + 46, .y = gy - 16 },
    .{ .t = 29, .x = light_cx + 50, .y = gy - 16 },
    .{ .t = 34, .x = light_cx + 22, .y = gy - 27 },
    .{ .t = 39, .x = light_cx - 10, .y = gy - 22 },
    .{ .t = 56, .x = light_cx - 10, .y = gy - 22 },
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
        try vampire_sets.crab(c.*, env.arena, cast, t, .{ .x = light_far, .gy = gy });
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
const forge_open = 4;
const forge_full = 34;
const forge_launch = 42;
const forge_flight = 9;
const forge_dissolve = 48;
const forge_cx: f64 = 36;
const forge_far_x: f64 = 168;

/// the great sword scaled whole (round 6: "it could grow as a whole bigger and not just its
/// blade longer"): grip, guard, width and length together
fn scaled(b: Blade, size: f64) Blade {
    var out = b;
    out.length *= size;
    out.width = @max(0.8, b.width * size);
    out.guard *= size;
    out.grip = @max(1.5, b.grip * size);
    return out;
}

/// where the thrown great sword's hilt is `age` frames after the throw: flat at neck height
/// through the crabs, tilting up into the sky as it slows
fn forge_path(circle: [2]f64, age: usize) struct { at: [2]f64, angle: f64 } {
    const u = std.math.clamp(float(age) / forge_flight, 0, 1);
    const flown = 1 - (1 - u) * (1 - u);
    const climb = std.math.clamp((flown - 0.55) / 0.45, 0, 1);
    return .{
        .at = .{ vampire_sets.lerp(circle[0], forge_far_x, flown), circle[1] - climb * climb * 26 },
        .angle = -climb * 0.5,
    };
}

/// the great sword coming apart in the air (round 6: "its landing should not be displayed, it
/// should disintegrate in the sky"): the blade thins from the tip back while it sheds blood
/// drops and motes that fly on, spread and fall, snow glints among them
fn sword_dissolve(c: Canvas, at: [2]f64, angle: f64, b: Blade, age: usize, t: usize) void {
    const a = float(age);
    const left = 1 - std.math.clamp(a / 7, 0, 1);
    if (left > 0) {
        var part = b;
        part.length *= left;
        sword_art(c, at, angle, part, t, 0.5 + left * 0.5);
    }
    const dir = [2]f64{ @cos(angle), @sin(angle) };
    for (0..26) |k| {
        const d = noise(k, 3) * b.length;
        const born = (1 - d / b.length) * 7;
        if (a < born) continue;
        const life = a - born;
        if (life > 10) continue;
        const start = along(at, dir, d, (noise(k, 4) - 0.5) * b.width * 2);
        const vx = 1.2 + noise(k, 5) * 1.6;
        const vy = (noise(k, 6) - 0.6) * 1.6;
        const p = [2]f64{ start[0] + vx * life, start[1] + vy * life + 0.08 * life * life };
        const shades = [_]palette.Color{ .pink, .red, .wine };
        const color = shades[@as(usize, @intFromBool(life >= 3)) + @intFromBool(life >= 6)];
        if (k % 7 == 0 and life < 4) {
            form_fx.twinkle(c, p[0], p[1], .snow);
        } else c.put(p[0], p[1], color);
        if (k % 3 == 0 and life < 7) c.put(p[0] - 1, p[1], .wine);
    }
}

/// the forge's circle: a ring of blood standing in front of the vampire at neck height, seen
/// edge on (narrow), its eight runes lit one by one as the charge fills, a wine haze inside,
/// sparks running round its rim; `r` its height
fn forge_circle(c: Canvas, at: [2]f64, r: f64, charge: f64, t: usize) void {
    if (r < 1) return;
    const rx = r * 0.42;
    if (r > 3) form_fx.oval(c, at[0], at[1], rx - 0.5, r - 1, .wine, 0.3 + charge * 0.3);
    const steps: usize = @intFromFloat(@round(r * 7));
    for (0..steps) |s| {
        const a = float(s) / float(steps) * tau;
        const x = at[0] + @cos(a) * rx;
        const y = at[1] + @sin(a) * r;
        const lit = @cos(a) < -0.3 and @sin(a) < 0.2;
        c.put(x, y, if (lit) .pink else .red);
        if (@cos(a) > 0.4) c.put(x + 1, y, .wine);
    }
    for (0..8) |k| {
        const a = float(k) / 8 * tau - 1.57;
        const on = charge * 8 > float(k);
        const x = at[0] + @cos(a) * (rx + 1.5);
        const y = at[1] + @sin(a) * (r + 1.5);
        c.put(x, y, if (on) (if ((t + k) % 6 == 0) .snow else .pink) else .wine);
    }
    for (0..3) |k| {
        const a = float(t) * 0.45 + float(k) * tau / 3;
        c.put(at[0] + @cos(a) * rx, at[1] + @sin(a) * r, .snow);
    }
}

/// the full charge's bling (round 5: "an extra bling effect with extra sound"): a snow glint
/// sweeping from the guard to the tip, a four point star flaring at the tip, twinkles popping
/// along the blade, a ring of light out of the circle
fn forge_bling(c: Canvas, hilt: [2]f64, circle: [2]f64, length: f64, age: usize) void {
    if (age > 7) return;
    const sweep = float(age) / 4 * length;
    var d: f64 = sweep - 4;
    while (d <= sweep) : (d += 1) {
        if (d < 1 or d > length) continue;
        c.put(hilt[0] + d, hilt[1] - 1, .snow);
        c.put(hilt[0] + d, hilt[1], if (d > sweep - 1.5) .snow else .pink);
    }
    if (age >= 3 and age < 7) {
        const tip = [2]f64{ hilt[0] + length + 1, hilt[1] };
        const size = 3 + float(6 - @min(age, 6)) * 1.5;
        form_fx.star(c, tip[0], tip[1], size + 3, size, &.{ .snow, .peach, .pink });
    }
    for (0..5) |k| {
        if ((age + k) % 3 != 0) continue;
        const along_x = hilt[0] + 4 + noise(k, 71) * (length - 4);
        const y = hilt[1] - 4 + noise(k, 72) * 8;
        form_fx.twinkle(c, along_x, y, .pink);
    }
    if (age < 5) form_fx.loop(
        c,
        circle[0],
        circle[1],
        4 + float(age) * 4,
        8 + float(age) * 5,
        if (age < 2) .snow else .pink,
        if (age < 2) 0 else 3,
        0,
    );
}

/// the great sword (light hold, full charge only; round 5: from a circle at neck height; round
/// 6: grows whole, no landing): a circle of blood opens in front of him at neck height and
/// grows, blood streaming into it from the shield and the grass; the sword sits in it, small,
/// and grows whole, a spark at its tip, runes along its core; full: the bling; let go, it
/// shoots flat through the crabs, tilts up into the sky and comes apart there, its blood
/// flying home
fn forge(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "conduct");
    const out = try env.arena.alloc(Canvas, forge_frames);
    const crabs = [_]f64{ 118, 145, 172 };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(82);
        const frame: usize = switch (t) {
            0...2 => 0,
            3...5 => 1,
            6...forge_launch - 1 => 4,
            forge_launch...forge_launch + 9 => 6,
            else => 4,
        };
        const neck = cast.vampire.mark("neck", 4, forge_cx, gy);
        const circle = [2]f64{ forge_cx + 19, neck.y + 1 };
        const grow = std.math.clamp(
            float(t -| forge_open) / float(forge_full - forge_open),
            0,
            1,
        );
        var circle_r = 2 + 9 * vampire_sets.ease_out(grow);
        if (vampire_sets.since(t, forge_launch)) |a| {
            circle_r *= 1 - vampire_sets.ease_in(std.math.clamp(float(a) / 5, 0, 1));
        }
        const b = scaled(great_blade, 0.18 + 0.82 * grow * grow * (3 - 2 * grow));
        var at = [2]f64{ circle[0] - b.grip * 0.2, circle[1] };
        var angle: f64 = 0;
        const thrown = vampire_sets.since(t, forge_launch);
        if (thrown) |a| {
            const path = forge_path(circle, a);
            at = path.at;
            angle = path.angle;
        }
        const stacks: f64 = 3 - grow * 2;
        vampire_sets.shield(c.*, forge_cx, gy, stacks, t, .back);
        vampire_sets.fx_shadow(c.*, forge_cx, gy, 6);
        for (crabs, 0..) |mx, k| {
            var struck: ?usize = null;
            if (thrown) |a| {
                var s: usize = 0;
                while (s <= a) : (s += 1) {
                    if (forge_path(circle, s).at[0] + great_blade.length >= mx - 6) {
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
                splash(c.*, mx - 4, gy - 14, a, k * 11 + 5, 1.5);
                vampire_sets.spray(c.*, mx - 2, gy - 14, gy, a, k * 7 + 81, 12, -0.4, 2.6);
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
                } else .{ forge_cx + (noise(k, t / 10) - 0.5) * 70, gy + 1 };
                const swirl = [2]f64{
                    circle[0] + @cos(float(t) * 0.5 + float(k)) * circle_r * 0.42 * (1 - u),
                    circle[1] + @sin(float(t) * 0.5 + float(k)) * circle_r * (1 - u),
                };
                const p = vampire_sets.arc_at(from, swirl, 10, vampire_sets.ease_in(u));
                c.put(p[0], p[1], if (k % 3 == 0) .pink else .red);
                if (life < 6) c.put(p[0], p[1] + 1, .wine);
            }
        }
        if (thrown) |a| if (t < forge_dissolve + 2) {
            var x = circle[0] + 2;
            while (x < at[0]) : (x += 1) {
                const keep = (0.95 - (at[0] - x) / 120) * (1 - float(a) / 10);
                put_keep(c.*, .{ x, circle[1] }, .red, keep);
                put_keep(c.*, .{ x, circle[1] - 1 }, .pink, keep * 0.6);
                put_keep(c.*, .{ x, circle[1] + 1 }, .wine, keep * 0.7);
            }
        };
        if (t < forge_launch + 6) forge_circle(c.*, circle, circle_r, grow, t);
        if (thrown) |a| if (a < 6) {
            form_fx.star(c.*, circle[0], circle[1], 6 - float(a), 9 - float(a), &.{ .snow, .pink });
            vampire_sets.spray(c.*, circle[0], circle[1], gy, a, 91, 8, -1.6, 1.4);
        };
        if (vampire_sets.since(t, forge_dissolve)) |a| {
            sword_dissolve(c.*, at, angle, b, a, t);
        } else sword_art(c.*, at, angle, b, t, 1);
        if (t >= forge_open + 2 and t < forge_full) {
            const end = [2]f64{ at[0] + b.length, at[1] };
            for (0..4) |k| {
                const a = noise(k, t) * tau;
                c.put(
                    end[0] + @cos(a) * 2.5,
                    end[1] + @sin(a) * 2.5,
                    if (k % 2 == 0) .snow else .pink,
                );
            }
            const rune = @mod(float(t) * 2, @max(1, b.length));
            c.put(at[0] + rune, at[1], .snow);
        }
        if (vampire_sets.since(t, forge_full)) |a| forge_bling(c.*, at, circle, b.length, a);
        if (vampire_sets.since(t, forge_dissolve + 8)) |a| {
            var p: usize = 0;
            while (p < 5) : (p += 1) {
                const u = vampire_sets.ease_in(std.math.clamp(
                    (float(a) - float(p) * 2) / 12,
                    0,
                    1,
                ));
                vampire_sets.drop_home(
                    c.*,
                    .{ forge_far_x + 10, circle[1] - 10 },
                    .{ forge_cx + 2, gy - 13 },
                    u,
                    20,
                );
            }
        }
        vampire_sets.shield(c.*, forge_cx, gy, stacks, t, .front);
    }
    return out;
}

// the heavy is the whirl of blades by level (round 5); the heavy hold the whirl held longer, its
// blades shot out at the end (round 6)
const heavy_crabs = [_]f64{ 48, 72, 138, 162 };
const heavy_cx: f64 = 104;
const whirl_gather = 6;

/// the whirl by level: its blades (in tiers), the orbit, its top spin, how long it spins
const Whirl = struct {
    level: u2,
    blades: usize,
    radius: f64,
    top_spin: f64,
    spin_for: usize,
    ghosts: usize,

    /// the blades a tier holds and its radius share (level 3 an inner tier spinning the other way)
    fn tier(whirl: Whirl, k: usize) struct { r: f64, turn: f64, slot: f64 } {
        if (whirl.level == 3 and k >= 3) return .{
            .r = 0.6,
            .turn = -1,
            .slot = float(k - 3) / 3 + 1.0 / 6.0,
        };
        const count: usize = if (whirl.level == 3) 3 else whirl.blades;
        return .{ .r = 1, .turn = 1, .slot = float(k) / float(count) };
    }
};

fn whirl_of(level: u2) Whirl {
    return switch (level) {
        0, 1 => .{
            .level = 1,
            .blades = 3,
            .radius = 28,
            .top_spin = 0.5,
            .spin_for = 22,
            .ghosts = 0,
        },
        2 => .{
            .level = 2,
            .blades = 4,
            .radius = 36,
            .top_spin = 0.6,
            .spin_for = 24,
            .ghosts = 0,
        },
        3 => .{
            .level = 3,
            .blades = 6,
            .radius = 44,
            .top_spin = 0.7,
            .spin_for = 26,
            .ghosts = 1,
        },
    };
}

/// the whirl's slim blade: the light sword's look of the level, half as wide, a smaller guard
fn whirl_blade(level: u2) Blade {
    var b = blade_of(level);
    b.length *= 0.85;
    b.width *= 0.45;
    b.guard *= 0.6;
    b.grip -= 2;
    return b;
}

/// the spin's turned angle after `s` frames: the speed eases up from rest over `ramp` frames
/// (smoothstep), then holds; the integral of the speed, so the blades never jerk
fn eased_turn(s: f64, top: f64, ramp: f64) f64 {
    if (s <= 0) return 0;
    const cube = s * s * s;
    if (s < ramp) return top * (cube / (ramp * ramp) - cube * s / (2 * ramp * ramp * ramp));
    return top * (ramp / 2 + (s - ramp));
}

const WhirlAt = struct { at: [2]f64, angle: f64, r: f64 };

/// where blade `k` is `s` frames into the spin: on a tilted orbit round the body, swinging out
/// as it spins up, tip trailing along the orbit, a little bob; `widen` adds to the orbit (the
/// held whirl), `cx` its middle
fn whirl_blade_at(whirl: Whirl, k: usize, s: f64, widen: f64, cx: f64) WhirlAt {
    const tier = whirl.tier(k);
    const turn = eased_turn(s, whirl.top_spin, 12) * tier.turn;
    const a = turn + tier.slot * tau;
    const out = vampire_sets.ease_out(std.math.clamp(s / 12, 0, 1));
    const r = (whirl.radius * tier.r + widen) * out + 6;
    const bob = @sin(s * 0.4 + float(k)) * 1.2;
    const at = [2]f64{ cx + @cos(a) * r, gy - 13 + @sin(a) * r * 0.3 + bob - float(k % 2) * 2 };
    const tangent = std.math.atan2(@cos(a) * r * 0.3 * tier.turn, -@sin(a) * r * tier.turn);
    return .{ .at = at, .angle = tangent - 0.35 * tier.turn, .r = r };
}

/// a blade's smear along its orbit: the tip's last positions, snow at the lead, pink, red, wine
fn orbit_smear(c: Canvas, whirl: Whirl, k: usize, s: f64, widen: f64, cx: f64, b: Blade) void {
    var lag: f64 = 0.25;
    while (lag <= 2.5) : (lag += 0.25) {
        if (s - lag < 0) break;
        const p = whirl_blade_at(whirl, k, s - lag, widen, cx);
        const dir = [2]f64{ @cos(p.angle), @sin(p.angle) };
        const tip = along(p.at, dir, b.length * 0.8, 0);
        const ramp = [_]palette.Color{ .snow, .pink, .red, .wine };
        const color = ramp[@min(3, @as(usize, @intFromFloat(lag / 0.65)))];
        put_keep(c, tip, color, 1.1 - lag / 2.5);
    }
}

/// a blade gone: it bursts into drops flung along its orbit and a pink flash, three frames
fn blade_burst(c: Canvas, p: WhirlAt, age: usize, seed: usize) void {
    if (age > 8) return;
    if (age < 2) form_fx.twinkle(c, p.at[0], p.at[1], .pink);
    vampire_sets.spray(c, p.at[0], p.at[1], gy, age, seed, 6, p.angle, 1.6);
}

/// the ground under the whirl: a thin ring of blood turning, drops flung off it, grass flecks
fn whirl_ground(c: Canvas, cx: f64, r: f64, s: f64, keep: f64) void {
    for (0..56) |k| {
        const a = float(k) / 56 * tau - s * 0.3;
        if (!Canvas.keep_at(float(k), s, keep * 0.75)) continue;
        c.put(cx + @cos(a) * r, gy + 1 + @sin(a) * r * 0.22, if (k % 5 == 0) .red else .wine);
    }
    for (0..6) |k| {
        const life = (@as(usize, @intFromFloat(s)) + k * 3) % 8;
        const a = float(k) / 6 * tau - s * 0.3;
        const fly = float(life) * 1.6;
        const x = cx + @cos(a) * (r + fly);
        const y = gy + @sin(a) * r * 0.22 - float(life) * (4 - float(life) * 0.5) * 0.5;
        if (keep > 0.3) c.put(x, y, if (life < 3) .pink else .red);
    }
}

/// the frames since a whirl blade's tip first and last swept past the crab at `mx`
const Swept = struct { first: ?usize = null, last: ?usize = null };

fn whirl_struck(whirl: Whirl, t: usize, mx: f64, widen_at: anytype, end: usize, cx: f64) Swept {
    var swept = Swept{};
    const reach = whirl_blade(whirl.level).length * 0.6;
    var at: usize = whirl_gather + 1;
    while (at <= @min(t, end)) : (at += 1) {
        const s = float(at - whirl_gather);
        for (0..whirl.blades) |k| {
            const now = whirl_blade_at(whirl, k, s, widen_at.at(at), cx);
            const was = whirl_blade_at(whirl, k, s - 1, widen_at.at(at - 1), cx);
            const reach_now = now.at[0] + @cos(now.angle) * reach;
            const reach_was = was.at[0] + @cos(was.angle) * reach;
            const crossed = (reach_now - mx) * (reach_was - mx) <= 0;
            if (!crossed or now.r <= 0.7 * (whirl.radius * whirl.tier(k).r + 6)) continue;
            if (swept.first == null) swept.first = t - at;
            swept.last = t - at;
        }
    }
    return swept;
}

const NoWiden = struct {
    fn at(_: NoWiden, _: usize) f64 {
        return 0;
    }
};

/// the whirl of blades (heavy) by level: a stack paid, the blades form out of drops at the body
/// and swing out round him as the spin eases up; slim swords of the level's look on a tilted
/// orbit with smears along it; every crab a tip sweeps is cut; at the end each blade bursts
/// into drops at once; level 1 three blades, level 2 four, wider, a ghost, level 3 six in two
/// tiers turning against each other, two ghosts, the ground ring
fn heavy_whirl_strip(env: Env, comptime level: u2) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "magic");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const whirl = whirl_of(level);
    const b = whirl_blade(level);
    const end = whirl_gather + whirl.spin_for;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(83);
        const frame: usize = switch (t) {
            0...2 => 0,
            3...whirl_gather + 3 => 4,
            whirl_gather + 4...whirl_gather + 20 => 5,
            else => 11,
        };
        const stacks: f64 = if (t >= whirl_gather + 4) 1 else 3;
        const s = float(t -| whirl_gather);
        vampire_sets.shield(c.*, heavy_cx, gy, stacks, t, .back);
        if (level >= 2 and t >= whirl_gather and t < end + 4) {
            const fade = if (t > end) 1 - float(t - end) / 4 else 1;
            whirl_ground(c.*, heavy_cx, whirl.radius + 6, s, fade);
        }
        vampire_sets.fx_shadow(c.*, heavy_cx, gy, 6);
        for (heavy_crabs, 0..) |mx, k| {
            const left = mx < heavy_cx;
            const swept = whirl_struck(whirl, t, mx, NoWiden{}, end, heavy_cx);
            const struck = swept.last;
            const push = if (struck != null) @as(f64, 3) else 0;
            const x = if (left) mx - push else mx + push;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = x,
                .gy = gy,
                .flip = !left,
                .hurt = if (struck) |a| (if (a < 6) a / 2 else null) else null,
                .flash = swept.first == 0,
                .dark = if (struck != null) 0.25 else 0,
            });
            if (struck) |a| {
                vampire_sets.hit(c.*, x, gy - 10, a, level == 3);
                vampire_sets.spray(
                    c.*,
                    x,
                    gy - 10,
                    gy,
                    a,
                    k * 7 + 61 + t / 6,
                    5,
                    if (left) -2.3 else -0.8,
                    1.6,
                );
            }
        }
        try cast.vampire.put(env.arena, c.*, frame, heavy_cx, gy, .{});
        if (vampire_sets.since(t, whirl_gather)) |a| {
            const hand = cast.vampire.mark("hand", frame, heavy_cx, gy);
            spend(c.*, heavy_cx, .{ hand.x, hand.y }, a);
            if (a < 14) vampire_sets.eyes_flare(
                c.*,
                cast.vampire.mark("face", frame, heavy_cx, gy),
                t,
            );
        }
        if (t >= whirl_gather and t < end) for (0..whirl.blades) |k| {
            orbit_smear(c.*, whirl, k, s, 0, heavy_cx, b);
            for (1..whirl.ghosts + 1) |g| {
                const ghost = whirl_blade_at(whirl, k, s - float(g) * 1.2, 0, heavy_cx);
                sword_art(c.*, ghost.at, ghost.angle, b, t + k, 0.5 - float(g) * 0.15);
            }
            const p = whirl_blade_at(whirl, k, s, 0, heavy_cx);
            sword_art(c.*, p.at, p.angle, b, t + k, 1);
        };
        if (vampire_sets.since(t, end)) |a| for (0..whirl.blades) |k| {
            blade_burst(
                c.*,
                whirl_blade_at(whirl, k, float(whirl.spin_for), 0, heavy_cx),
                a,
                k * 5 + 3,
            );
        };
        vampire_sets.shield(c.*, heavy_cx, gy, stacks, t, .front);
    }
    return out;
}

fn heavy_whirl1(env: Env) ![]Canvas {
    return heavy_whirl_strip(env, 1);
}

fn heavy_whirl2(env: Env) ![]Canvas {
    return heavy_whirl_strip(env, 2);
}

fn heavy_whirl3(env: Env) ![]Canvas {
    return heavy_whirl_strip(env, 3);
}

const hold_frames = 104;
const hold_full = 62;
const hold_fling = 66;
const hold_burst = 78;
const hold_blades_max = 9;
/// the whirl's crabs and two farther out, past the orbit, for the blades shot out at the end
const hold_crabs = heavy_crabs ++ [_]f64{ 20, 190 };

/// the held whirl: a new blade joins every 7 frames while it charges, up to nine
fn hold_blades(t: usize) usize {
    if (t < whirl_gather) return 0;
    return @min(hold_blades_max, 3 + (t - whirl_gather) / 7);
}

const HoldWiden = struct {
    fn at(_: HoldWiden, t: usize) f64 {
        const span = float(hold_full - whirl_gather);
        const grow = std.math.clamp(float(t -| whirl_gather) / span, 0, 1);
        return 4 + grow * 14;
    }
};

/// the held whirl's blade `k` shot out at the fling (round 6: "the end should just shoot out in
/// all directions where they were"): from its spot on the orbit straight outward, tip first,
/// fast, stopped where it hits a crab, else on off the screen
fn flung_at(whirl: Whirl, k: usize, t: usize, cx: f64) ?WhirlAt {
    const age = vampire_sets.since(t, hold_fling) orelse return null;
    const from = whirl_blade_at(
        whirl,
        k,
        float(hold_fling - whirl_gather),
        (HoldWiden{}).at(hold_fling),
        cx,
    ).at;
    const out = [2]f64{ from[0] - cx, from[1] - (gy - 13) };
    const len = @max(0.001, std.math.hypot(out[0], out[1]));
    const ux = out[0] / len;
    const uy = out[1] / len;
    var reach = vampire_sets.ease_in(std.math.clamp(float(age) / 5, 0, 1)) * 130;
    for (hold_crabs) |mx| {
        if (@abs(ux) < 0.2) continue;
        const near_side: f64 = if (ux > 0) 4 else -4;
        const along_x = (mx - near_side - from[0]) / ux;
        const hit_y = from[1] + uy * along_x;
        if (along_x > 0 and along_x < reach and @abs(hit_y - (gy - 10)) < 9) reach = along_x;
    }
    return .{
        .at = .{ from[0] + ux * reach, from[1] + uy * reach },
        .angle = std.math.atan2(uy, ux),
        .r = reach,
    };
}

/// the whirl held (heavy hold, level 3 look): the whirl keeps spinning while held, a blade joins
/// every few frames (forged out of a drop from the shield) to nine, the orbit widens, he lifts
/// off the ground and the red dark focus closes in; blood motes drawn in, the ground ring
/// thickening; full: the bling; then every blade shoots straight out from where it orbits, tip
/// first, impaling the crabs in its line; they stand a moment and burst into drops that fly home
fn whirl_hold(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "magic");
    const out = try env.arena.alloc(Canvas, hold_frames);
    const whirl = whirl_of(3);
    var wide = whirl;
    wide.blades = hold_blades_max;
    wide.level = 1;
    const b = whirl_blade(3);
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(84);
        const blades = hold_blades(t);
        wide.blades = blades;
        const s = float(t -| whirl_gather);
        const widen = (HoldWiden{}).at(t);
        const span = float(hold_full - whirl_gather);
        const charge = std.math.clamp(float(t -| whirl_gather) / span, 0, 1);
        const lift: f64 = if (t >= 10 and t < hold_burst) 3 + @sin(float(t) * 0.3) * 1 else 0;
        const frame: usize = switch (t) {
            0...2 => 0,
            3...hold_fling - 1 => if ((t / 8) % 2 == 0) 4 else 9,
            hold_fling...hold_fling + 10 => 8,
            else => 11,
        };
        const stacks: f64 = 3 - charge * 2;
        vampire_sets.shield(c.*, heavy_cx, gy, stacks, t, .back);
        if (t >= whirl_gather and t < hold_fling + 2) whirl_ground(
            c.*,
            heavy_cx,
            30 + widen,
            s,
            0.6 + charge * 0.4,
        );
        if (t >= whirl_gather and t < hold_fling) form_fx.oval(
            c.*,
            heavy_cx,
            gy + 1,
            8 + charge * 10,
            2 + charge * 2,
            .wine,
            0.15 + charge * 0.25,
        );
        vampire_sets.fx_shadow(c.*, heavy_cx, gy, 6 - lift * 0.5);
        for (hold_crabs, 0..) |mx, k| {
            const left = mx < heavy_cx;
            const swept = whirl_struck(wide, t, mx, HoldWiden{}, hold_fling, heavy_cx);
            var struck = swept.last;
            var impaled: ?usize = null;
            for (0..hold_blades_max) |q| if (flung_at(wide, q, t, heavy_cx)) |f| {
                if (@abs(f.at[0] - mx) < 7 and f.r < 128) {
                    var first: usize = hold_fling;
                    while (first <= t) : (first += 1) if (flung_at(wide, q, first, heavy_cx)) |e| {
                        if (@abs(e.at[0] - mx) < 7) break;
                    };
                    impaled = t - first;
                }
            };
            if (impaled) |a| struck = a;
            const first_hit = swept.first == 0 or impaled == 0;
            const nudge: f64 = if (struck != null) 3 else 0;
            const push = if (impaled) |a| vampire_sets.ease_out(float(a) / 5) * 8 else nudge;
            const x = if (left) mx - push else mx + push;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = x,
                .gy = gy,
                .flip = !left,
                .hurt = if (struck) |a| (if (a < 8) a / 3 else null) else null,
                .flash = first_hit,
                .dark = if (impaled != null) 0.4 else nudge * 0.07,
            });
            if (struck) |a| vampire_sets.spray(
                c.*,
                x,
                gy - 10,
                gy,
                a,
                k * 7 + 91 + t / 6,
                if (impaled != null) 10 else 4,
                if (left) -2.3 else -0.8,
                if (impaled != null) 2.2 else 1.4,
            );
            if (impaled) |a| if (a < 9) splash(c.*, x, gy - 11, a, k * 3 + 7, 1.2);
        }

        const opened = std.math.clamp(float(t -| hold_fling) / 4, 0, 1);
        vampire_sets.focus(
            c.*,
            .{ heavy_cx, gy - 14 },
            46 + 44 * opened,
            hold_focus_strength(t),
            .blood,
            t,
        );

        try cast.vampire.put(env.arena, c.*, frame, heavy_cx, gy - lift, .{});
        vampire_sets.eyes_flare(c.*, cast.vampire.mark("face", frame, heavy_cx, gy - lift), t);
        const hand = cast.vampire.mark("hand", frame, heavy_cx, gy - lift);
        if (vampire_sets.since(t, whirl_gather)) |a| spend(c.*, heavy_cx, .{ hand.x, hand.y }, a);

        // a blade forged: a drop leaves the shield and opens into a blade on the orbit
        if (t >= whirl_gather and t < hold_full) {
            var k: usize = 3;
            while (k < blades + 1 and k < hold_blades_max) : (k += 1) {
                const born = whirl_gather + (k - 3) * 7 + 7;
                const age = vampire_sets.since(t + 4, born) orelse continue;
                if (age > 4) continue;
                const goal = whirl_blade_at(
                    wide,
                    k,
                    float(born - whirl_gather),
                    (HoldWiden{}).at(born),
                    heavy_cx,
                );
                vampire_sets.drop_home(c.*, .{ heavy_cx - 9, gy - 14 }, goal.at, float(age) / 4, 8);
            }
        }
        if (t >= whirl_gather and t < hold_fling) for (0..blades) |k| {
            const born = if (k < 3) whirl_gather else whirl_gather + (k - 3) * 7 + 7;
            const age = t -| born;
            const p = whirl_blade_at(wide, k, s, widen, heavy_cx);
            if (age < 2) {
                form_fx.twinkle(c.*, p.at[0], p.at[1], .pink);
                continue;
            }
            orbit_smear(c.*, wide, k, s, widen, heavy_cx, b);
            sword_art(c.*, p.at, p.angle, b, t + k, 1);
        };

        // charge motes: specks of blood spiralling in from far out, more as it fills
        if (t >= whirl_gather and t < hold_full) {
            const count: usize = 6 + @as(usize, @intFromFloat(charge * 14));
            for (0..count) |k| {
                const life = (t + k * 5) % 10;
                const a = noise(k, (t + k * 5) / 10) * tau + float(life) * 0.2;
                const r = (70 - 14 * charge) * (1 - float(life) / 10) + 4;
                const color: palette.Color = switch (k % 4) {
                    0 => .pink,
                    1 => .red,
                    else => .wine,
                };
                c.put(heavy_cx + @cos(a) * r, gy - 14 + @sin(a) * r * 0.45, color);
            }
        }
        if (vampire_sets.since(t, hold_full)) |a| if (a < 6) {
            form_fx.loop(
                c.*,
                heavy_cx,
                gy - 14,
                6 + float(a) * 6,
                4 + float(a) * 3,
                if (a < 2) .snow else .pink,
                if (a < 2) 0 else 4,
                0,
            );
            if (a < 3) vampire_sets.hit(c.*, heavy_cx, gy - 16, a, true);
        };

        // the fling: every blade out tip first, a ring of light, the blades standing, bursting
        if (vampire_sets.since(t, hold_fling)) |a| {
            if (a < 5) form_fx.loop(
                c.*,
                heavy_cx,
                gy - 13,
                6 + float(a) * 10,
                3 + float(a) * 3,
                if (a < 2) .snow else .red,
                if (a < 2) 0 else 3,
                0,
            );
            for (0..hold_blades_max) |k| {
                const f = flung_at(wide, k, t, heavy_cx) orelse continue;
                if (t < hold_burst) {
                    var d: f64 = 6;
                    while (d < @min(f.r, 40)) : (d += 1) {
                        const p = [2]f64{
                            f.at[0] - @cos(f.angle) * d,
                            f.at[1] - @sin(f.angle) * d,
                        };
                        put_keep(
                            c.*,
                            p,
                            if (d < 14) .pink else .red,
                            (1 - d / 40) * (1 - float(a) / 14),
                        );
                    }
                    sword_art(c.*, f.at, f.angle, b, t + k, 1);
                } else blade_burst(c.*, f, t - hold_burst, k * 7 + 1);
            }
        }
        if (vampire_sets.since(t, hold_burst + 4)) |a| {
            for (hold_crabs, 0..) |mx, k| vampire_sets.drop_home(
                c.*,
                .{ mx, gy - 10 },
                .{ heavy_cx, gy - 14 },
                vampire_sets.ease_in(std.math.clamp((float(a) - float(k) * 2) / 12, 0, 1)),
                14,
            );
        }
        vampire_sets.shield(c.*, heavy_cx, gy, stacks, t, .front);
    }
    return out;
}

/// the red focus: closing in over the charge's second half, held through the fling, then open
fn hold_focus_strength(t: usize) f64 {
    const half = (whirl_gather + hold_full) / 2;
    if (t < half) return 0;
    if (t < hold_full) return vampire_sets.ease_in(float(t - half) / float(hold_full - half));
    if (t < hold_burst) return 1;
    return 1 - std.math.clamp(float(t - hold_burst) / 14, 0, 1);
}

const w = vampire_sets.side_w;
const h = vampire_sets.side_h;
const n = vampire_sets.frames;

pub const strips = [_]FormStrip{
    .{ .name = "set_sword1", .frames = n, .make = sword1, .w = w, .h = h },
    .{ .name = "set_sword2", .frames = n, .make = sword2, .w = w, .h = h },
    .{ .name = "set_sword3", .frames = n, .make = sword3, .w = w, .h = h },
    .{ .name = "set_forge", .frames = forge_frames, .make = forge, .w = w, .h = h },
    .{ .name = "set_whirl1", .frames = n, .make = heavy_whirl1, .w = w, .h = h },
    .{ .name = "set_whirl2", .frames = n, .make = heavy_whirl2, .w = w, .h = h },
    .{ .name = "set_whirl3", .frames = n, .make = heavy_whirl3, .w = w, .h = h },
    .{ .name = "set_whirl_hold", .frames = hold_frames, .make = whirl_hold, .w = w, .h = h },
    .{ .name = "set_nova", .frames = n, .make = nova, .w = w, .h = h },
    .{ .name = "set_exsanguinate", .frames = exs_frames, .make = exsanguinate, .w = w, .h = h },
};
