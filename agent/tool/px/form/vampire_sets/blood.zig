//! set c, the blood (mid range, threads, the spender): lash, sever, bind, exsanguinate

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

/// a whip of blood out of the hand: `angle` its heading, a wave running out along it, the
/// slack sagging; a red rope lit pink on top, wine under it, the tip snow when it cracks
fn whip(
    c: Canvas,
    hand: [2]f64,
    angle: f64,
    length: f64,
    amp: f64,
    phase: f64,
    sag: f64,
    crack: bool,
) void {
    const dir = [2]f64{ @cos(angle), @sin(angle) };
    const normal = [2]f64{ -dir[1], dir[0] };
    const steps: usize = @intFromFloat(@round(length * 1.6) + 2);
    var tip_x = hand[0];
    var tip_y = hand[1];
    for (0..steps + 1) |s| {
        const u = float(s) / float(steps);
        const wave = @sin(u * 7 - phase) * amp * (0.3 + u);
        const x = hand[0] + dir[0] * u * length + normal[0] * wave;
        const y = hand[1] + dir[1] * u * length + normal[1] * wave + sag * u * u;
        c.put(x, y + 1, .wine);
        if (u < 0.55) c.put(x, y - 1, .red);
        c.put(x, y, if (s % 6 == 3) .pink else .red);
        tip_x = x;
        tip_y = y;
    }
    c.put(tip_x, tip_y, if (crack) .snow else .pink);
    if (crack) {
        c.put(tip_x + 1, tip_y, .peach);
        c.put(tip_x, tip_y - 1, .pink);
    }
}

const lash_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 1, 5 }, .{ 2, 2 }, .{ 3, 4 }, .{ 4, 5 },
    .{ 5, 2 }, .{ 6, 4 }, .{ 7, 4 }, .{ 8, 1 },
});
const crack_at = 8;
const across_at = 19;

/// the whip at a lash frame (0 stand .. 8 stand), its age in that frame; the tip
fn lash_whip(c: Canvas, frame: usize, hand: [2]f64, t: usize) void {
    const ft = float(t);
    switch (frame) {
        1 => whip(c, hand, -2.3, 20, 2.5, ft * 0.9, -2, false),
        2 => whip(c, hand, -0.05, 46, 1.2, ft * 1.4, 1, true),
        3 => whip(c, hand, 0.3, 36, 3.5, ft * 1.1, 6, false),
        4 => whip(c, hand, 2.8, 24, 3, ft * 0.8, 4, false),
        5 => whip(c, hand, 0.08, 68, 1.5, ft * 1.4, 2, true),
        6 => whip(c, hand, 0.2, 54, 3.5, ft * 1.0, 7, false),
        7 => whip(c, hand, 0.9, 16, 2, ft * 0.6, 6, false),
        else => {},
    }
}

/// two lashes 3 tiles out, over and across; each hit ties a blood thread from the crab to the
/// hand; the second hit gives a stack
fn lash(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "lash");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 44;
    const near_x: f64 = 98;
    const far_x: f64 = 134;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(31);
        const frame = lash_keys[t];
        const stacks: f64 = if (t >= across_at + 3) 1 else 0;
        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        const near_hit = vampire_sets.since(t, crack_at);
        const far_hit = vampire_sets.since(t, across_at);
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = near_x,
            .gy = gy,
            .hurt = if (near_hit) |a| (if (a < 6) a / 2 else null) else null,
            .flash = near_hit == 0,
        });
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = far_x,
            .gy = gy,
            .hurt = if (far_hit) |a| (if (a < 6) a / 2 else null) else null,
            .flash = far_hit == 0,
        });
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        const hand_mark = cast.vampire.mark("hand", frame, cx, gy);
        const hand = [2]f64{ hand_mark.x + 1, hand_mark.y };
        if (near_hit) |a| if (a >= 2) vampire_sets.thread(
            c.*,
            .{ near_x - 6, gy - 9 },
            hand,
            3,
            t,
            false,
        );
        if (far_hit) |a| if (a >= 2) vampire_sets.thread(
            c.*,
            .{ far_x - 6, gy - 9 },
            hand,
            4,
            t + 5,
            false,
        );
        lash_whip(c.*, frame, hand, t);
        if (near_hit) |a| vampire_sets.hit(c.*, near_x - 8, gy - 10, a, true);
        if (far_hit) |a| vampire_sets.hit(c.*, far_x - 8, gy - 10, a, true);
        if (far_hit) |a| vampire_sets.pop(c.*, cx + 2, gy - 13, a -| 3);
        vampire_sets.shield(c.*, cx, gy, stacks, t, .front);
    }
    return out;
}

const sever_keys = vampire_sets.timeline(&.{
    .{ 0, 4 }, .{ 1, 4 }, .{ 2, 4 }, .{ 3, 6 }, .{ 4, 6 },
    .{ 5, 2 }, .{ 6, 4 }, .{ 7, 6 }, .{ 8, 6 }, .{ 9, 1 },
});
const taut_at = 8;
const pull_two = 14;
const cut_at = 24;
const crab_rows = [_]f64{ 92, 120, 148 };

/// sever: three threaded crabs; pulled taut (they jerk closer), then cut: each thread
/// snaps and whips back, each crab bursts a gout, each thread's blood flies home, a stack each
fn sever(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "sever");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 40;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(32);
        const frame = sever_keys[t];
        var stacks: f64 = 1;
        for (0..3) |k| if (t >= cut_at + 4 + k * 3 + 9) {
            stacks += 1;
        };
        const pulled = vampire_sets.ease_out(float(t -| taut_at) / 3) * 4 + vampire_sets.ease_out(
            float(t -| pull_two) / 3,
        ) * 4;
        const cut = vampire_sets.since(t, cut_at);
        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        for (crab_rows, 0..) |mx, k| {
            const x = mx - (if (t >= taut_at) pulled else 0);
            if (cut) |a| if (a > k) for (0..4) |s| vampire_sets.splat(
                c.*,
                x - 6 + float(s) * 4,
                gy + 1,
                1.2,
                a - k,
            );
            const opened = if (cut) |a| (if (a >= k + 1) a - k - 1 else null) else null;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = x,
                .gy = gy,
                .hurt = if (opened) |a| (if (a < 8) a / 3 else null) else jerk(t),
                .flash = opened == 0,
            });
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        const hand_mark = cast.vampire.mark("hand", frame, cx, gy);
        const hand = [2]f64{ hand_mark.x + 1, hand_mark.y };
        for (crab_rows, 0..) |mx, k| {
            const x = mx - (if (t >= taut_at) pulled else 0);
            const chest = [2]f64{ x - 6, gy - 9 };
            if (cut) |a| {
                if (a < 7) {
                    const left = 1 - vampire_sets.ease_out(float(a) / 6);
                    const end = [2]f64{ vampire_sets.lerp(
                        chest[0],
                        hand[0] + 10,
                        left,
                    ), vampire_sets.lerp(chest[1], hand[1], left) + @sin(
                        float(a) * 2.1 + float(k),
                    ) * 3 };
                    vampire_sets.thread(c.*, chest, end, 2 + float(a), t, a < 2);
                }
                if (a >= k + 1) vampire_sets.gout(
                    c.*,
                    chest[0],
                    chest[1] - 2,
                    gy,
                    a - k - 1,
                    k * 11 + 1,
                    1.3,
                );
                const home = vampire_sets.since(a, 4 + k * 3) orelse continue;
                if (home < 9) {
                    vampire_sets.arc_drop(
                        c.*,
                        chest,
                        .{ cx + 2, gy - 13 },
                        16 + float(k) * 4,
                        vampire_sets.ease_in(float(home) / 9),
                    );
                } else vampire_sets.pop(c.*, cx + 2, gy - 13, home - 9);
            } else {
                const taut = t >= taut_at;
                const sag: f64 = if (taut) @max(0, 4 - float(t - taut_at)) else 4 + float(k);
                vampire_sets.thread(c.*, chest, hand, sag, t + k * 4, taut);
            }
        }
        if (cut) |a| if (a < 4) {
            const r: f64 = 13;
            const lanes = [_]palette.Color{ .snow, .pink, .red, .wine };
            var deg: f64 = -70;
            while (deg <= 60) : (deg += 3) {
                const rad = std.math.degreesToRadians(deg);
                const fresh = (deg + 70) / 130;
                if (fresh > float(a + 1) * 0.5) continue;
                for (0..2) |lane| {
                    const rr = r - float(lane);
                    c.put(
                        hand[0] + @cos(rad) * rr,
                        hand[1] + @sin(rad) * rr,
                        lanes[@min(3, lane + a)],
                    );
                }
            }
        };
        vampire_sets.shield(c.*, cx, gy, stacks, t, .front);
    }
    return out;
}

const bind_keys = vampire_sets.timeline(&.{
    .{ 0, 4 }, .{ 1, 5 }, .{ 2, 5 }, .{ 3, 2 },  .{ 4, 4 },  .{ 5, 6 },  .{ 6, 4 },
    .{ 7, 4 }, .{ 8, 4 }, .{ 9, 3 }, .{ 10, 5 }, .{ 11, 4 }, .{ 12, 1 },
});
const tear_at = 14;
const bind_crack = 38;
const wave_step = 3;
// the bind shot's frames as lash frames: its last five are the lash's up, crack, low, ready
const bind_lash = [_]usize{ 0, 0, 0, 0, 0, 0, 0, 0, 1, 2, 3, 7, 0 };

/// a chain of hardened blood between two crabs: inked links, red, a pulse running along
fn chain(c: Canvas, a: [2]f64, b: [2]f64, grown: f64, t: usize) void {
    const len = std.math.hypot(b[0] - a[0], b[1] - a[1]);
    const links: usize = @intFromFloat(@round(len / 4));
    for (0..links) |k| {
        const u = float(k) / float(links);
        if (u > grown) break;
        const x = vampire_sets.lerp(a[0], b[0], u);
        const y = vampire_sets.lerp(a[1], b[1], u) + @sin(u * std.math.pi) * 3;
        const lit = (k + t / 2) % 5 == 0;
        if (k % 2 == 0) {
            form_fx.stamp(c, link_flat, x, y, 1);
            if (lit) c.put(x, y - 1, .snow);
        } else {
            form_fx.stamp(c, link_edge, x, y, 1);
            if (lit) c.put(x, y, .pink);
        }
    }
}

const link_flat = Canvas.rows(&.{ ".kkk.", "krrrk", "kwwwk", ".kkk." });
const link_edge = Canvas.rows(&.{ "k", "r", "r", "k" });

// the crabs flinch in the pulls while the threads are taut
fn jerk(t: usize) ?usize {
    const taut = t >= taut_at and t < cut_at;
    return if (taut and (t - taut_at) % 6 < 3) 0 else null;
}

/// bind: the threads leave the hand and harden into a chain between the crabs; a lash on
/// the first runs along the chain and strikes every bound crab
fn bind(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "bind");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 40;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(33);
        const frame = bind_keys[t];
        vampire_sets.shield(c.*, cx, gy, 1, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        for (crab_rows, 0..) |mx, k| {
            const struck = vampire_sets.since(t, bind_crack + k * wave_step);
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx,
                .gy = gy,
                .hurt = if (struck) |a| (if (a < 6) a / 2 else null) else null,
                .flash = struck == 0,
            });
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        const hand_mark = cast.vampire.mark("hand", frame, cx, gy);
        const hand = [2]f64{ hand_mark.x + 1, hand_mark.y };
        var chests: [3][2]f64 = undefined;
        for (&chests, crab_rows) |*chest, mx| chest.* = .{ mx - 6, gy - 9 };
        if (t < tear_at + 3) for (chests, 0..) |chest, k| {
            const held = t >= 4;
            const fade = if (t >= tear_at) 1 - float(t - tear_at) / 3 else 1;
            if (fade <= 0) continue;
            const end = [2]f64{ vampire_sets.lerp(
                chest[0],
                hand[0],
                fade,
            ), vampire_sets.lerp(chest[1], hand[1], fade) };
            vampire_sets.thread(c.*, chest, end, if (held) 1 else 4 + float(k), t + k * 3, held);
        };
        if (vampire_sets.since(t, tear_at)) |a| {
            const grown = vampire_sets.ease_out(float(a) / 5);
            chain(c.*, chests[0], chests[1], grown, t);
            chain(c.*, chests[1], chests[2], grown, t);
            if (a < 3) for (chests) |chest| vampire_sets.hit(c.*, chest[0], chest[1], a, false);
        }
        lash_whip(c.*, bind_lash[frame], hand, t);
        for (chests, 0..) |chest, k| {
            const a = vampire_sets.since(t, bind_crack + k * wave_step) orelse continue;
            vampire_sets.hit(c.*, chest[0], chest[1], a, k == 0);
            if (k + 1 < chests.len and a < wave_step) {
                const u = float(a) / wave_step;
                const next = chests[k + 1];
                const x = vampire_sets.lerp(chest[0], next[0], u);
                const y = vampire_sets.lerp(chest[1], next[1], u) + @sin(u * std.math.pi) * 2;
                c.disc(x, y, 1.6, .pink, 1);
                c.put(x, y, .snow);
            }
        }
        vampire_sets.shield(c.*, cx, gy, 1, t, .front);
    }
    return out;
}

const burst_keys = vampire_sets.timeline(&.{
    .{ 0, 4 }, .{ 1, 4 }, .{ 2, 6 }, .{ 3, 8 }, .{ 4, 2 },
    .{ 5, 4 }, .{ 6, 8 }, .{ 7, 6 }, .{ 8, 1 },
});
const gather_at = 8;
const burst_at = 22;

/// exsanguinate (facing down): all five stacks drawn into the body, then spent in one burst:
/// a ring of blood thorns and a red shock; every crab struck by the stacks spent; blood
/// rains after; the shield is gone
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

const w = vampire_sets.side_w;
const h = vampire_sets.side_h;

pub const strips = [_]FormStrip{
    .{ .name = "set_lash", .frames = vampire_sets.frames, .make = lash, .w = w, .h = h },
    .{ .name = "set_sever", .frames = vampire_sets.frames, .make = sever, .w = w, .h = h },
    .{ .name = "set_bind", .frames = vampire_sets.frames, .make = bind, .w = w, .h = h },
    .{ .name = "set_burst", .frames = vampire_sets.frames, .make = burst, .w = w, .h = h },
};
