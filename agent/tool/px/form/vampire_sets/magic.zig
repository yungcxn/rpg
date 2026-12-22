//! set e, blood magic, the spender: the living sword by level, the forge, the whirl of blades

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
const tau = std.math.tau;

/// a stack paid out of the shield's rim
fn spend(c: Canvas, cx: f64, hand: [2]f64, age: usize) void {
    blades.spend(c, .{ cx - 9, gy - 14 }, hand, age);
}

/// an orb of blood: a wine rim, red body, pink heart and a snow glint
fn orb(c: Canvas, x: f64, y: f64, r: f64) void {
    c.disc(x, y, r + 0.6, .wine, 1);
    c.disc(x, y, r, .red, 1);
    c.disc(x - r * 0.25, y - r * 0.25, r * 0.5, .pink, 1);
    c.put(x - r * 0.4, y - r * 0.5, .snow);
}

fn splash(c: Canvas, x: f64, y: f64, age: usize, seed: usize, power: f64) void {
    blades.splash(c, x, y, gy, age, seed, power);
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
        const out_r = if (ink.since(t, nova_out)) |a| ink.ease_out(
            float(a) / 8,
        ) * 70 else 0;
        const r = if (ink.since(
            t,
            nova_back,
        )) |a| (1 - ink.ease_in(float(a) / 8)) * 70 else out_r;
        const stacks: f64 = if (t >= nova_gather + 4) 1 else 3;
        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        if (r > 1) nova_ring(c.*, cx, r, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        for (crabs, 0..) |mx, k| {
            const left = mx < cx;
            const reach = @abs(mx - cx) - 6;
            var struck: ?usize = null;
            if (ink.since(t, nova_out)) |a| {
                var at: usize = 0;
                while (at <= a) : (at += 1) {
                    if (ink.ease_out(float(at) / 8) * 70 >= reach) {
                        struck = a - at;
                        break;
                    }
                }
            }
            const push = if (struck) |a| ink.ease_out(float(a) / 6) * 10 else 0;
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
                ink.hit(c.*, x, gy - 10, a, true);
                ink.spray(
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
                if (ink.since(t, nova_back)) |b| ink.drop_home(
                    c.*,
                    .{ x, gy - 10 },
                    .{ cx, gy - 14 },
                    ink.ease_in(float(b) / 10),
                    14,
                );
            }
        }
        if (t >= nova_gather and t < nova_out) {
            form_fx.aura(c.*, cast.vampire, frame, cx, gy, t, &.{ .red, .wine, .pink }, 1, 2, 0.6);
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        if (ink.since(t, nova_gather)) |a| {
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
        if (ink.since(t, nova_back + 8)) |a| if (a < 10) {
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
        for (exs_pulses) |p| if (ink.since(t, p)) |a| {
            stacks -= @min(1.66, float(a) / 4 * 1.66);
        };
        if (t >= exs_home + 8) stacks = @min(4, float(t - exs_home - 8) / 3);
        const out_r = if (ink.since(
            t,
            exs_burst,
        )) |a| ink.ease_out(float(a) / 7) * exs_reach else 0;
        const r = if (ink.since(
            t,
            exs_home,
        )) |a| (1 - ink.ease_in(float(a) / 8)) * exs_reach else out_r;
        vampire_sets.shield(c.*, cx, gy - lift, stacks, t, .back);
        var pulse_r: f64 = 0;
        for (exs_pulses) |p| if (ink.since(t, p)) |a| if (a < 7) {
            pulse_r = (1 - ink.ease_in(float(a) / 7)) * 60;
        };
        if (pulse_r > 2) nova_ring(c.*, cx, pulse_r, t, .back);
        if (r > 1) nova_ring(c.*, cx, r, t, .back);
        const thorn_age = ink.since(t, exs_burst + 6);
        if (thorn_age) |a| if (t < exs_home) thorns(c.*, cx, exs_reach, a, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        for (crabs, 0..) |mx, k| {
            const left = mx < cx;
            const reach = @abs(mx - cx) - 6;
            var struck: ?usize = null;
            if (ink.since(t, exs_burst)) |a| {
                var at: usize = 0;
                while (at <= a) : (at += 1) {
                    if (ink.ease_out(float(at) / 7) * exs_reach >= reach) {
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
            const push = if (struck) |a| ink.ease_out(float(a) / 6) * 6 else 0;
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
                ink.hit(c.*, x, gy - 10, a, true);
                ink.spray(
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
                if (a < 12) ink.gout(c.*, x, gy - 10 - speared, gy, a, k + 3, 1.2);
                if (ink.since(t, exs_home)) |b| for (0..3) |d| ink.drop_home(
                    c.*,
                    .{ x, gy - 10 - speared },
                    .{ cx, gy - 14 },
                    ink.ease_in(float(b -| d * 2) / 10),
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
        for (exs_pulses) |p| if (ink.since(t, p)) |a| {
            spend(c.*, cx, .{ hand.x, hand.y }, a);
            spend(c.*, cx, .{ hand.x, hand.y }, a -| 3);
            if (a < 3) ink.hit(c.*, cx, gy - 14, a, false);
        };
        if (t >= 7 and t < exs_burst) {
            form_fx.converge(c.*, t, 14, 7, 26, cx, gy - 14, 0, &.{ .red, .pink, .wine }, 9);
            vampire_sets.eyes_flare(c.*, cast.vampire, frame, cx, gy - lift);
        }
        if (ink.since(t, exs_full)) |a| if (a < 5) {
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
            ink.hit(c.*, cx, gy - 16, a, true);
        };
        if (pulse_r > 2) nova_ring(c.*, cx, pulse_r, t, .front);
        if (r > 1) nova_ring(c.*, cx, r, t, .front);
        if (thorn_age) |a| if (t < exs_home) thorns(c.*, cx, exs_reach, a, t, .front);
        if (ink.since(t, exs_burst + 8)) |a| if (a < 22) for (0..14) |k| {
            const x = 8 + noise(k, 5) * 192;
            const fall = @mod(float(a) * 4 + noise(k, 6) * 60, 70);
            const y = fall + 4;
            if (y < gy) {
                c.put(x, y, .red);
                c.put(x, y - 1, .wine);
                c.put(x, y - 2, .wine);
            } else ink.splat(c.*, x, gy + 1, 0.6, a);
        };
        if (ink.since(t, exs_home + 8)) |a| if (a < 12) for (0..4) |k| {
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
const light_flight: blades.Flight = .{
    .keys = &blades.swings_right,
    .origin = .{ light_cx, gy },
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
    const b = blades.blade_of(level);
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(81);
        const tf = float(t);
        var cut: ?usize = null;
        var cuts: f64 = 0;
        for (strikes) |s| if (ink.since(t, s)) |a| {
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
        const f = light_flight.seen(tf);
        const ground_y = gy + 1;
        if (f.at[1] < gy - 4) {
            const sx = f.at[0] + @cos(f.angle) * b.length * 0.5;
            blades.flight_shadow(c.*, sx, ground_y);
        }
        if (t >= 4 and t < 52) {
            const hand = cast.vampire.mark("hand", frame, light_cx, gy);
            blades.flight_thread(c.*, .{ hand.x + 2, hand.y }, f.at, t);
        }
        blades.flight_smear(c.*, light_flight, tf, b);
        if (level == 3) for ([_]f64{ 2, 1 }) |lag| {
            const ghost = light_flight.seen(tf - lag);
            blades.sword(c.*, ghost.at, ghost.angle, b, t, 0.55 - lag * 0.2);
        };
        if (level >= 2) blades.flight_drips(c.*, light_flight, tf, t, ground_y);
        blades.sword(c.*, f.at, f.angle, b, t, 1);
        for (strikes, 0..) |s, k| if (ink.since(t, s)) |a| {
            ink.hit(c.*, light_mob - 6 + float(k), gy - 11, a, k == 2 or level == 3);
            ink.spray(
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
            if (a < 3) blades.star(
                c.*,
                .{ light_mob - 6, gy - 11 },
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
const forge_dissolve = 48;
const forge_cx: f64 = 36;
const forge_far_x: f64 = 168;

/// where the thrown great sword's hilt is `age` frames after the throw: flat at neck height
/// through the crabs, tilting up into the sky as it slows
fn forge_path(circle: [2]f64, age: usize) struct { at: [2]f64, angle: f64 } {
    const thrown = blades.forge_thrown(float(age), circle[0], forge_far_x);
    return .{ .at = .{ thrown.out, circle[1] - thrown.climb }, .angle = thrown.tilt };
}

const ahead = [2]f64{ 1, 0 };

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
        var circle_r = blades.forge_radius(grow);
        if (ink.since(t, forge_launch)) |a| {
            circle_r *= 1 - ink.ease_in(std.math.clamp(float(a) / 5, 0, 1));
        }
        const b = blades.scaled(blades.great_blade, blades.forge_size(grow));
        var at = [2]f64{ circle[0] - b.grip * 0.2, circle[1] };
        var angle: f64 = 0;
        const thrown = ink.since(t, forge_launch);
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
                    if (forge_path(circle, s).at[0] + blades.great_blade.length >= mx - 6) {
                        struck = a - s;
                        break;
                    }
                }
            }
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx + (if (struck) |a| ink.ease_out(float(a) / 5) * 8 else 0),
                .gy = gy,
                .hurt = if (struck) |a| (if (a < 10) a / 3 else null) else null,
                .flash = struck == 0,
                .dark = if (struck != null) 0.3 else 0,
            });
            if (struck) |a| {
                splash(c.*, mx - 4, gy - 14, a, k * 11 + 5, 1.5);
                ink.spray(c.*, mx - 2, gy - 14, gy, a, k * 7 + 81, 12, -0.4, 2.6);
            }
        }
        try cast.vampire.put(env.arena, c.*, frame, forge_cx, gy, .{});
        if (t >= 4 and t < forge_launch) {
            vampire_sets.eyes_flare(c.*, cast.vampire, frame, forge_cx, gy);
            const feet = [2]f64{ forge_cx, gy };
            blades.forge_streams(c.*, feet, circle, ahead, circle_r, grow, t);
        }
        if (thrown) |a| if (t < forge_dissolve + 2) {
            blades.forge_streak(c.*, circle, ahead, at[0] - circle[0], a);
        };
        if (t < forge_launch + 6) blades.forge_circle(c.*, circle, ahead, circle_r, grow, t);
        if (thrown) |a| if (a < 6) {
            blades.star(c.*, circle, 6 - float(a), 9 - float(a), &.{ .snow, .pink });
            ink.spray(c.*, circle[0], circle[1], gy, a, 91, 8, -1.6, 1.4);
        };
        if (ink.since(t, forge_dissolve)) |a| {
            blades.sword_dissolve(c.*, at, angle, b, ahead, a, t);
        } else blades.sword(c.*, at, angle, b, t, 1);
        if (t >= forge_open + 2 and t < forge_full) {
            blades.forge_sparks(c.*, at, ahead, b.length, t);
        }
        if (ink.since(t, forge_full)) |a| {
            blades.forge_bling(c.*, at, circle, ahead, b.length, a);
        }
        if (ink.since(t, forge_dissolve + 8)) |a| {
            var p: usize = 0;
            while (p < 5) : (p += 1) {
                const u = ink.ease_in(std.math.clamp(
                    (float(a) - float(p) * 2) / 12,
                    0,
                    1,
                ));
                ink.drop_home(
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

const heavy_feet = [2]f64{ heavy_cx, gy };

/// the frames since a whirl blade's tip first and last swept past the crab at `mx`
const Swept = struct { first: ?usize = null, last: ?usize = null };

fn whirl_struck(
    whirl: blades.Whirl,
    t: usize,
    mx: f64,
    widen_at: anytype,
    end: usize,
    cx: f64,
) Swept {
    var swept = Swept{};
    const reach = blades.whirl_blade(whirl.level).length * 0.6;
    var at: usize = whirl_gather + 1;
    while (at <= @min(t, end)) : (at += 1) {
        const s = float(at - whirl_gather);
        for (0..whirl.blades) |k| {
            const now = whirl.blade_at(k, s, widen_at.at(at), .{ cx, gy });
            const was = whirl.blade_at(k, s - 1, widen_at.at(at - 1), .{ cx, gy });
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
    const whirl = blades.whirl_of(level);
    const b = blades.whirl_blade(level);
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
            blades.whirl_ground(c.*, heavy_feet, whirl.radius + 6, s, fade);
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
                ink.hit(c.*, x, gy - 10, a, level == 3);
                ink.spray(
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
        if (ink.since(t, whirl_gather)) |a| {
            const hand = cast.vampire.mark("hand", frame, heavy_cx, gy);
            spend(c.*, heavy_cx, .{ hand.x, hand.y }, a);
            if (a < 14) vampire_sets.eyes_flare(c.*, cast.vampire, frame, heavy_cx, gy);
        }
        if (t >= whirl_gather and t < end) for (0..whirl.blades) |k| {
            for ([_]bool{ false, true }) |near| {
                blades.orbit_ribbon(c.*, whirl, k, s, 0, heavy_feet, b, near);
            }
            for (1..whirl.ghosts + 1) |g| {
                const ghost = whirl.blade_at(k, s - float(g) * 1.2, 0, heavy_feet);
                blades.sword(c.*, ghost.at, ghost.angle, b, t + k, 0.5 - float(g) * 0.15);
            }
            const p = whirl.blade_at(k, s, 0, heavy_feet);
            blades.sword(c.*, p.at, p.angle, b, t + k, 1);
        };
        if (ink.since(t, end)) |a| for (0..whirl.blades) |k| {
            const p = whirl.blade_at(k, float(whirl.spin_for), 0, heavy_feet);
            blades.blade_burst(c.*, p.at, p.angle, gy, a, k * 5 + 3);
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

const hold_frames = 74;
const hold_full = 42;
const hold_fling = 44;
const hold_burst = 54;
const hold_blades_max = 9;
/// the whirl's crabs and two farther out, past the orbit, for the blades shot out at the end
const hold_crabs = heavy_crabs ++ [_]f64{ 20, 190 };

/// the held whirl: a new blade joins every 5 frames while it charges, up to nine
fn hold_blades(t: usize) usize {
    if (t < whirl_gather) return 0;
    return @min(hold_blades_max, 3 + (t - whirl_gather) / 5);
}

const HoldWiden = struct {
    fn at(_: HoldWiden, t: usize) f64 {
        const span = float(hold_full - whirl_gather);
        const grow = std.math.clamp(float(t -| whirl_gather) / span, 0, 1);
        return 4 + grow * 14;
    }
};

const Flung = struct { at: [2]f64, angle: f64, r: f64 };

/// the held whirl's blade `k` shot out at the fling (round 6: "the end should just shoot out in
/// all directions where they were"): from its spot on the orbit straight outward, tip first,
/// fast, stopped where it hits a crab, else on off the screen
fn flung_at(whirl: blades.Whirl, k: usize, t: usize, cx: f64) ?Flung {
    const age = ink.since(t, hold_fling) orelse return null;
    const from = whirl.blade_at(
        k,
        float(hold_fling - whirl_gather),
        (HoldWiden{}).at(hold_fling),
        .{ cx, gy },
    ).at;
    const out = [2]f64{ from[0] - cx, from[1] - (gy - 13) };
    const len = @max(0.001, std.math.hypot(out[0], out[1]));
    const ux = out[0] / len;
    const uy = out[1] / len;
    var reach = ink.ease_in(std.math.clamp(float(age) / 5, 0, 1)) * 130;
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
    const whirl = blades.whirl_of(3);
    var wide = whirl;
    wide.blades = hold_blades_max;
    wide.level = 1;
    const b = blades.whirl_blade(3);
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(84);
        const joined = hold_blades(t);
        wide.blades = joined;
        const s = float(t -| whirl_gather);
        const widen = (HoldWiden{}).at(t);
        const span = float(hold_full - whirl_gather);
        const charge = std.math.clamp(float(t -| whirl_gather) / span, 0, 1);
        const lift: f64 = if (t >= 10 and t < hold_burst) 3 + @sin(float(t) * 0.3) * 1 else 0;
        const frame: usize = switch (t) {
            0...2 => 0,
            3...hold_fling - 1 => if ((t / 8) % 2 == 0) 4 else 9,
            hold_fling...hold_fling + 6 => 8,
            else => 11,
        };
        const stacks: f64 = 3 - charge * 2;
        vampire_sets.shield(c.*, heavy_cx, gy, stacks, t, .back);
        if (t >= whirl_gather and t < hold_fling + 2) blades.whirl_ground(
            c.*,
            heavy_feet,
            30 + widen,
            s,
            0.6 + charge * 0.4,
        );
        if (t >= whirl_gather and t < hold_fling) blades.oval(
            c.*,
            .{ heavy_cx, gy + 1 },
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
            const push = if (impaled) |a| ink.ease_out(float(a) / 5) * 8 else nudge;
            const x = if (left) mx - push else mx + push;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = x,
                .gy = gy,
                .flip = !left,
                .hurt = if (struck) |a| (if (a < 8) a / 3 else null) else null,
                .flash = first_hit,
                .dark = if (impaled != null) 0.4 else nudge * 0.07,
            });
            if (struck) |a| ink.spray(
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
        vampire_sets.eyes_flare(c.*, cast.vampire, frame, heavy_cx, gy - lift);
        const hand = cast.vampire.mark("hand", frame, heavy_cx, gy - lift);
        if (ink.since(t, whirl_gather)) |a| spend(c.*, heavy_cx, .{ hand.x, hand.y }, a);

        // a blade forged: a drop leaves the shield and opens into a blade on the orbit
        if (t >= whirl_gather and t < hold_full) {
            var k: usize = 3;
            while (k < joined + 1 and k < hold_blades_max) : (k += 1) {
                const born = whirl_gather + (k - 3) * 5 + 5;
                const age = ink.since(t + 4, born) orelse continue;
                if (age > 4) continue;
                const goal = wide.blade_at(
                    k,
                    float(born - whirl_gather),
                    (HoldWiden{}).at(born),
                    heavy_feet,
                );
                ink.drop_home(c.*, .{ heavy_cx - 9, gy - 14 }, goal.at, float(age) / 4, 8);
            }
        }
        if (t >= whirl_gather and t < hold_fling) for (0..joined) |k| {
            const born = if (k < 3) whirl_gather else whirl_gather + (k - 3) * 5 + 5;
            const age = t -| born;
            const p = wide.blade_at(k, s, widen, heavy_feet);
            if (age < 2) {
                blades.twinkle(c.*, p.at[0], p.at[1], .pink);
                continue;
            }
            for ([_]bool{ false, true }) |near| {
                blades.orbit_ribbon(c.*, wide, k, s, widen, heavy_feet, b, near);
            }
            blades.sword(c.*, p.at, p.angle, b, t + k, 1);
        };

        // charge motes: specks of blood spiralling in from far out, more as it fills
        if (t >= whirl_gather and t < hold_full) {
            blades.whirl_motes(c.*, heavy_feet, charge, t);
        }
        if (ink.since(t, hold_full)) |a| blades.whirl_full(c.*, heavy_feet, a);

        // the fling: every blade out tip first, a ring of light, the blades standing, bursting
        if (ink.since(t, hold_fling)) |a| {
            blades.whirl_flung(c.*, heavy_feet, a);
            for (0..hold_blades_max) |k| {
                const f = flung_at(wide, k, t, heavy_cx) orelse continue;
                if (t < hold_burst) {
                    blades.flung_streak(c.*, f.at, f.angle, f.r, float(a));
                    blades.sword(c.*, f.at, f.angle, b, t + k, 1);
                } else blades.blade_burst(c.*, f.at, f.angle, gy, t - hold_burst, k * 7 + 1);
            }
        }
        if (ink.since(t, hold_burst + 4)) |a| {
            for (hold_crabs, 0..) |mx, k| ink.drop_home(
                c.*,
                .{ mx, gy - 10 },
                .{ heavy_cx, gy - 14 },
                ink.ease_in(std.math.clamp((float(a) - float(k) * 2) / 12, 0, 1)),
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
    if (t < hold_full) return ink.ease_in(float(t - half) / float(hold_full - half));
    if (t < hold_burst) return 1;
    return 1 - std.math.clamp(float(t - hold_burst) / 8, 0, 1);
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
