//! set c, the blood vein: lash into vein, sever; heavy and heavy hold options (round 3 page)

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

/// the whip at a lash frame (0 stand .. 8 stand): the wind ups and the cracks; the frames
/// after a crack draw no whip, the cracked whip has become the vein
fn lash_whip(c: Canvas, frame: usize, hand: [2]f64, t: usize) void {
    const ft = float(t);
    switch (frame) {
        1 => whip(c, hand, -2.3, 20, 2.5, ft * 0.9, -2, false),
        2 => whip(c, hand, -0.05, 46, 1.2, ft * 1.4, 1, true),
        4 => whip(c, hand, 2.8, 24, 3, ft * 0.8, 4, false),
        5 => whip(c, hand, 0.08, 82, 1.5, ft * 1.4, 2, true),
        else => {},
    }
}

/// a vein settling out of a cracked whip `age` frames ago: it writhes, then hangs and pumps
fn settled(c: Canvas, chest: [2]f64, hand: [2]f64, age: usize, t: usize, sag: f64) void {
    if (age < 1) return;
    const calm = @min(1, float(age - 1) / 5);
    vampire_sets.vein(c, chest, hand, sag * calm, t, 1, 4 * (1 - calm));
}

/// two lashes 3 tiles out, over and across; each crack splashes blood off the crab and the
/// whip goes slack and turns into a vein rooted in it, pumping into the hand; the second hit
/// gives a stack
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
        for ([2]f64{ near_x, far_x }, [2]?usize{ near_hit, far_hit }) |mx, struck| {
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx + (if (struck) |a| @min(3, float(a)) else 0),
                .gy = gy,
                .hurt = if (struck) |a| (if (a < 6) a / 2 else null) else null,
                .flash = struck == 0,
                .pale = if (struck) |a| @min(0.3, float(a) / 60) else 0,
            });
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        const hand_mark = cast.vampire.mark("hand", frame, cx, gy);
        const hand = [2]f64{ hand_mark.x + 1, hand_mark.y };
        if (near_hit) |a| settled(c.*, .{ near_x + @min(3, float(a)) - 6, gy - 9 }, hand, a, t, 3);
        if (far_hit) |a| settled(
            c.*,
            .{ far_x + @min(3, float(a)) - 6, gy - 9 },
            hand,
            a,
            t + 5,
            5,
        );
        lash_whip(c.*, frame, hand, t);
        if (near_hit) |a| vampire_sets.crack(c.*, near_x - 8, gy - 10, gy, a, 3);
        if (far_hit) |a| vampire_sets.crack(c.*, far_x - 8, gy - 10, gy, a, 4);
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

// the crabs flinch in the pulls while the veins are taut
fn jerk(t: usize) ?usize {
    const taut = t >= taut_at and t < cut_at;
    return if (taut and (t - taut_at) % 6 < 3) 0 else null;
}

/// sever: three veined crabs; pulled taut (they jerk closer, the veins thrum), then cut: each
/// vein snaps and whips back writhing, each crab bursts a gout and a spray, each vein's blood
/// flies home, a stack each
fn sever(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "sever");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 40;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(32);
        const frame = sever_keys[t];
        var stacks: f64 = 1;
        for (0..3) |k| if (t >= cut_at + 4 + k * 3 + 12) {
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
            const opened = if (cut) |a| (if (a >= k + 1) a - k - 1 else null) else null;
            if (opened) |a| vampire_sets.spray(c.*, x - 6, gy - 10, gy, a, k * 17 + 2, 10, -1.3, 2);
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = x,
                .gy = gy,
                .hurt = if (opened) |a| (if (a < 8) a / 3 else null) else jerk(t),
                .flash = opened == 0,
                .dark = if (opened != null) 0.3 else 0,
            });
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        const hand_mark = cast.vampire.mark("hand", frame, cx, gy);
        const hand = [2]f64{ hand_mark.x + 1, hand_mark.y };
        for (crab_rows, 0..) |mx, k| {
            const x = mx - (if (t >= taut_at) pulled else 0);
            const chest = [2]f64{ x - 6, gy - 9 };
            if (cut) |a| {
                if (a < 8) {
                    const left = 1 - vampire_sets.ease_out(float(a) / 7);
                    const end = [2]f64{
                        vampire_sets.lerp(chest[0], hand[0] + 10, left),
                        vampire_sets.lerp(chest[1], hand[1], left),
                    };
                    vampire_sets.vein(c.*, chest, end, 2 + float(a), t, 1, 3 + float(a) * 0.5);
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
                if (home < 12) {
                    vampire_sets.drop_home(
                        c.*,
                        chest,
                        .{ cx + 2, gy - 13 },
                        16 + float(k) * 4,
                        vampire_sets.ease_in(float(home) / 12),
                    );
                } else vampire_sets.pop(c.*, cx + 2, gy - 13, home - 12);
            } else {
                const taut = t >= taut_at;
                const sag: f64 = if (taut) @max(0, 4 - float(t - taut_at)) else 4 + float(k);
                const thrum: f64 = if (taut and t % 2 == 0) 0.8 else 0;
                vampire_sets.vein(c.*, chest, hand, sag, t + k * 4, 1, thrum);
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

const bind_keys = vampire_sets.timeline(&.{
    .{ 0, 4 }, .{ 1, 5 }, .{ 2, 5 }, .{ 3, 2 },  .{ 4, 4 },  .{ 5, 6 },  .{ 6, 4 },
    .{ 7, 4 }, .{ 8, 4 }, .{ 9, 3 }, .{ 10, 5 }, .{ 11, 4 }, .{ 12, 1 },
});
const tear_at = 14;
const bind_crack = 38;
const wave_step = 3;
// the bind shot's frames as lash frames: its last five are the lash's up, crack, low, ready
const bind_lash = [_]usize{ 0, 0, 0, 0, 0, 0, 0, 0, 1, 2, 3, 7, 0 };

/// bind (heavy a): the veins tear off the hand and harden into a chain between the crabs,
/// glinting as they set; a lash on the first runs along the chain as a red pulse and cracks
/// every bound crab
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
                .dark = if (struck != null) 0.25 else 0,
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
            const end = [2]f64{
                vampire_sets.lerp(chest[0], hand[0], fade),
                vampire_sets.lerp(chest[1], hand[1], fade),
            };
            vampire_sets.vein(
                c.*,
                chest,
                end,
                if (held) 1 else 4 + float(k),
                t + k * 3,
                1,
                if (t >= tear_at) 3 else 0,
            );
        };
        if (vampire_sets.since(t, tear_at)) |a| {
            const grown = vampire_sets.ease_out(float(a) / 5);
            chain(c.*, chests[0], chests[1], grown, t);
            chain(c.*, chests[1], chests[2], grown, t);
            if (a < 3) for (chests) |chest| vampire_sets.hit(c.*, chest[0], chest[1], a, false);
            if (a < 10) for (0..6) |k| {
                const u = noise(k, a);
                const pair: usize = k % 2;
                const x = vampire_sets.lerp(chests[pair][0], chests[pair + 1][0], u);
                const y = vampire_sets.lerp(
                    chests[pair][1],
                    chests[pair + 1][1],
                    u,
                ) + @sin(u * std.math.pi) * 3;
                form_fx.twinkle(c.*, x, y - 2, .pink);
            };
        }
        lash_whip(c.*, bind_lash[frame], hand, t);
        for (chests, 0..) |chest, k| {
            const a = vampire_sets.since(t, bind_crack + k * wave_step) orelse continue;
            vampire_sets.crack(c.*, chest[0], chest[1], gy, a, k + 20);
            if (k + 1 < chests.len and a < wave_step) {
                const u = float(a) / wave_step;
                const next = chests[k + 1];
                const x = vampire_sets.lerp(chest[0], next[0], u);
                const y = vampire_sets.lerp(chest[1], next[1], u) + @sin(u * std.math.pi) * 2;
                c.disc(x, y, 2.2, .red, 1);
                c.disc(x, y, 1.2, .pink, 1);
                c.put(x, y, .snow);
                c.put(x - 3, y, .pink);
                c.put(x - 5, y, .red);
            }
        }
        vampire_sets.shield(c.*, cx, gy, 1, t, .front);
    }
    return out;
}

const heave_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 1, 8 }, .{ 2, 3 }, .{ 3, 12 }, .{ 4, 8 }, .{ 5, 1 },
});
const heave_at = 11;
const heave_hit = 17;

/// heave (heavy b): both hands grip the veins, one haul back: the three veined crabs are
/// dragged in, faster and faster, and smash into each other in a heap before the vampire;
/// the veins snap at the crash, a drop flies home
fn heave(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "heave");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 36;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(35);
        const frame = heave_keys[t];
        const drag = vampire_sets.ease_in(float(t -| heave_at) / float(heave_hit - heave_at));
        const crashed = vampire_sets.since(t, heave_hit);
        const stacks: f64 = if (crashed) |a| (if (a > 14) 2 else 1) else 1;
        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        var spots: [3]f64 = undefined;
        const dragged: ?usize = if (drag > 0) 1 else jerk(t + 8);
        for (crab_rows, 0..) |mx, k| {
            const heap = 76 + float(k) * 7;
            const bounce: f64 = if (crashed) |a| (if (a < 6) @sin(
                float(a) / 6 * std.math.pi,
            ) * 3 else 0) else 0;
            spots[k] = vampire_sets.lerp(mx, heap, drag);
            if (t < heave_at) spots[k] = mx - (if (t >= 3) @sin(
                float(t) * 1.4 + float(k),
            ) * 0.8 else 0);
            if (drag > 0 and crashed == null) {
                vampire_sets.dust(c.*, spots[k] + 6, gy, (t - heave_at) % 5, 4);
                for (0..3) |line| c.put(
                    spots[k] + 12 + float(line) * 3,
                    gy - 4 - float(line * 3 % 7),
                    .snow,
                );
            }
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = spots[k],
                .gy = gy,
                .lift = bounce * (1 + float(k % 2)),
                .hurt = if (crashed) |a| (if (a < 14) 2 else null) else dragged,
                .flash = crashed == 0,
                .flip = !(crashed != null and k == 1),
                .dark = if (crashed != null) 0.3 else 0,
            });
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        const hands = [2][]const u8{ "hand", "hand_l" };
        for (spots, 0..) |x, k| {
            const hand_mark = cast.vampire.mark(hands[k % 2], frame, cx, gy);
            const hand = [2]f64{ hand_mark.x + 1, hand_mark.y };
            const chest = [2]f64{ x - 6, gy - 9 };
            if (crashed) |a| {
                if (a < 6) vampire_sets.vein(
                    c.*,
                    chest,
                    .{ vampire_sets.lerp(hand[0], chest[0], float(a) / 6), hand[1] },
                    2,
                    t,
                    1,
                    4,
                );
            } else vampire_sets.vein(
                c.*,
                chest,
                hand,
                if (t >= heave_at) 0 else 4,
                t + k * 3,
                1,
                if (t >= heave_at) 1 else 0,
            );
        }
        if (crashed) |a| {
            vampire_sets.dust(c.*, 84, gy, a, 18);
            vampire_sets.hit(c.*, 80, gy - 12, a, true);
            vampire_sets.hit(c.*, 88, gy - 8, a -| 1, true);
            vampire_sets.spray(c.*, 84, gy - 12, gy, a, 71, 14, -1.57, 2.2);
            vampire_sets.drop_home(
                c.*,
                .{ 80, gy - 12 },
                .{ cx + 2, gy - 13 },
                14,
                vampire_sets.ease_in(float(a -| 2) / 12),
            );
            if (vampire_sets.since(a, 14)) |p| vampire_sets.pop(c.*, cx + 2, gy - 13, p);
            if (a > 4 and a < 30) for (0..3) |k| {
                const turn = float(t) * 0.5 + float(k) * std.math.tau / 3;
                form_fx.twinkle(
                    c.*,
                    84 + @cos(turn) * 7,
                    gy - 22 + @sin(turn) * 2,
                    if (k == 0) .sand else .snow,
                );
            };
        }
        vampire_sets.shield(c.*, cx, gy, stacks, t, .front);
    }
    return out;
}

const thorn_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 1, 4 }, .{ 2, 9 }, .{ 3, 18 }, .{ 4, 8 }, .{ 5, 1 },
});
const thorn_charge = 7;
const thorn_slam = 16;
const thorn_fall = 36;

/// thorn vein (heavy c): the fist rises, the veins glow and pump faster; slammed down, thorns
/// burst along every vein from the hand out and spike through the crabs from inside; then
/// they crumble to red flecks
fn thorn(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "slam");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 40;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(36);
        const frame = thorn_keys[t];
        const slammed = vampire_sets.since(t, thorn_slam);
        vampire_sets.shield(c.*, cx, gy, 1, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        for (crab_rows, 0..) |mx, k| {
            const pierced = if (slammed) |a| vampire_sets.since(a, 3 + k * 2) else null;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx,
                .gy = gy,
                .hurt = if (pierced) |a| (if (a < 10) a / 4 else null) else null,
                .flash = pierced == 0,
                .dark = if (pierced != null) 0.3 else 0,
            });
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        const hand_mark = cast.vampire.mark("hand", frame, cx, gy);
        const hand = [2]f64{ hand_mark.x + 1, hand_mark.y };
        const charging = t >= thorn_charge and t < thorn_slam;
        if (charging) {
            form_fx.converge(c.*, t, 8, 6, 10, hand[0], hand[1], 0, &.{ .red, .pink, .wine }, 5);
            vampire_sets.eyes_flare(c.*, cast.vampire.mark("face", frame, cx, gy), t);
        }
        for (crab_rows, 0..) |mx, k| {
            const chest = [2]f64{ mx - 6, gy - 9 };
            const sag: f64 = if (slammed != null) 1 else 3 + float(k);
            if (slammed == null or slammed.? < thorn_fall - thorn_slam) {
                vampire_sets.vein(c.*, chest, hand, sag, if (charging) t * 2 else t + k * 3, 1, 0);
            }
            const a = slammed orelse continue;
            thorns(c.*, chest, hand, sag, a, k);
            const pierced = if (a >= 3 + k * 2) a - 3 - k * 2 else continue;
            if (t < thorn_fall + 4) spikes_through(c.*, chest[0] + 6, gy - 8, pierced);
            if (pierced < 10) vampire_sets.gout(
                c.*,
                chest[0] + 4,
                chest[1] - 2,
                gy,
                pierced,
                k * 5 + 9,
                1.1,
            );
            if (pierced < 2) vampire_sets.hit(c.*, chest[0] + 4, chest[1], pierced, true);
        }
        if (slammed) |a| if (a < 4) {
            vampire_sets.dust(c.*, hand[0] + 4, gy, a, 8);
        };
        vampire_sets.shield(c.*, cx, gy, 1, t, .front);
    }
    return out;
}

/// thorns along a vein `age` frames after the slam: they grow out from the hand end, alternate
/// sides, snow tipped while fresh, then wine, then crumble into falling flecks
fn thorns(c: Canvas, from: [2]f64, to: [2]f64, sag: f64, age: usize, seed: usize) void {
    const len = std.math.hypot(to[0] - from[0], to[1] - from[1]);
    const count: usize = @intFromFloat(@round(len / 5));
    const crumble = age >= thorn_fall - thorn_slam;
    for (0..count) |k| {
        const u = 1 - (float(k) + 0.5) / float(count);
        const born = float(k) * 0.6;
        if (float(age) < born) continue;
        const grow = @min(1, (float(age) - born) / 2);
        const x = vampire_sets.lerp(from[0], to[0], u);
        const y = vampire_sets.lerp(from[1], to[1], u) + @sin(u * std.math.pi) * sag;
        const up: f64 = if ((k + seed) % 2 == 0) -1 else 1;
        const length = (5 + noise(k, seed) * 4) * grow;
        if (crumble) {
            const fall = float(age - (thorn_fall - thorn_slam));
            for (0..3) |f| c.put(
                x + float(f) - 1,
                y + up * float(f) + fall * fall * 0.15,
                if (f == 0) .red else .wine,
            );
            continue;
        }
        var d: f64 = 1;
        while (d <= length) : (d += 1) {
            const tip = d + 1 > length;
            const fresh = float(age) < born + 4;
            const tip_color: palette.Color = if (fresh) .snow else .pink;
            const body_color: palette.Color = if (d < 2) .red else .wine;
            const color = if (tip) tip_color else body_color;
            c.put(x + up * d * 0.35, y + up * d, color);
        }
    }
}

/// thorns bursting out of a crab's back from inside: three spikes fanning up
fn spikes_through(c: Canvas, x: f64, y: f64, age: usize) void {
    const grow = @min(1, float(age) / 2);
    for (0..3) |k| {
        const a = -std.math.pi / 2.0 + (float(k) - 1) * 0.55;
        const length = (6 + float(k % 2) * 3) * grow;
        var d: f64 = 0;
        while (d <= length) : (d += 1) {
            const tip = d + 1 > length;
            const tip_color: palette.Color = if (age < 6) .snow else .pink;
            c.put(
                x + @cos(a) * d,
                y + @sin(a) * d,
                if (tip) tip_color else .red,
            );
            if (d < length - 1) c.put(x + @cos(a) * d + 1, y + @sin(a) * d, .wine);
        }
    }
}

const reel_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 1, 3 },  .{ 2, 3 }, .{ 3, 3 }, .{ 2, 3 }, .{ 3, 3 }, .{ 2, 3 }, .{ 3, 3 },
    .{ 4, 3 }, .{ 5, 10 }, .{ 6, 1 },
});
const reel_spin = 6;
const reel_sweep = 24;
const reel_wide = 8;

/// the crimson reel (heavy hold a): the whip circles overhead, the loop growing each turn and
/// throwing drops; let go, it drops to the waist and sweeps out in a full ring round the
/// vampire, cracking every crab on both sides and leaving a vein in each
fn reel(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "reel");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 104;
    const crabs = [_]f64{ 40, 66, 146, 172 };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(37);
        const frame = reel_keys[t];
        const swept = vampire_sets.since(t, reel_sweep);
        const ring_r = if (swept) |a| vampire_sets.ease_out(float(a) / reel_wide) * 72 else 0;
        vampire_sets.shield(c.*, cx, gy, if (swept) |a| (if (a > 12) 2 else 0) else 0, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        var hit_at: [4]?usize = .{ null, null, null, null };
        for (crabs, 0..) |mx, k| {
            const reach = @abs(mx - cx) - 8;
            if (swept) |a| {
                var at: usize = 0;
                while (at <= a) : (at += 1) {
                    if (vampire_sets.ease_out(float(at) / reel_wide) * 72 >= reach) {
                        hit_at[k] = a - at;
                        break;
                    }
                }
            }
            const left = mx < cx;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx + (if (hit_at[k]) |a| (if (left) -@min(
                    3,
                    float(a),
                ) else @min(3, float(a))) else 0),
                .gy = gy,
                .flip = !left,
                .hurt = if (hit_at[k]) |a| (if (a < 6) a / 2 else null) else null,
                .flash = hit_at[k] == 0,
            });
        }
        if (swept) |a| if (a < reel_wide + 2) ring(c.*, cx, gy - 8, ring_r, 9, t, .back);
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        const hand_mark = cast.vampire.mark("hand", frame, cx, gy);
        const hand = [2]f64{ hand_mark.x, hand_mark.y };
        if (t >= reel_spin and t < reel_sweep) {
            const turns = float(t - reel_spin) / float(reel_sweep - reel_spin);
            const r = 6 + turns * 10;
            ring(c.*, hand[0] - 2, hand[1] - 3, r, 2.5, t, .whole);
            const a = float(t) * 0.7;
            vampire_sets.spray(
                c.*,
                hand[0] + @cos(a) * r,
                hand[1] - 3,
                gy,
                (t - reel_spin) % 8,
                t,
                2,
                a,
                1.2,
            );
        }
        if (swept) |a| if (a < reel_wide + 2) ring(c.*, cx, gy - 8, ring_r, 9, t, .front);
        for (crabs, hit_at, 0..) |mx, struck, k| {
            const a = struck orelse continue;
            const left = mx < cx;
            const chest = [2]f64{ mx + (if (left) @as(f64, 6) else -6), gy - 9 };
            vampire_sets.crack(c.*, chest[0], chest[1], gy, a, k + 30);
            settled(c.*, chest, hand, a, t + k * 2, 4);
            if (a > 3) vampire_sets.drop_home(
                c.*,
                chest,
                .{ cx + 2, gy - 13 },
                12,
                vampire_sets.ease_in(float(a - 3) / 12),
            );
        }
        vampire_sets.shield(c.*, cx, gy, if (swept) |a| (if (a > 12) 2 else 0) else 0, t, .front);
    }
    return out;
}

const Half = enum { back, front, whole };

/// the whip as a loop seen from the side: an ellipse of red rope, lit pink, a snow glint
/// racing round it; drawn by halves so the vampire stands inside it
fn ring(c: Canvas, x: f64, y: f64, rx: f64, ry: f64, t: usize, half: Half) void {
    if (rx < 1) return;
    const steps: usize = @intFromFloat(@round(rx * 6) + 12);
    const glint = @mod(float(t) * 0.9, std.math.tau);
    for (0..steps) |s| {
        const a = float(s) / float(steps) * std.math.tau;
        const front = @sin(a) > 0;
        switch (half) {
            .back => if (front) continue,
            .front => if (!front) continue,
            .whole => {},
        }
        const px = x + @cos(a) * rx;
        const py = y + @sin(a) * ry;
        const near = @abs(a - glint) < 0.25;
        c.put(px, py + 1, .wine);
        const rope: palette.Color = if (s % 7 == 0) .pink else .red;
        c.put(px, py, if (near) .snow else rope);
    }
}

const lance_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 1, 4 }, .{ 2, 16 }, .{ 3, 3 }, .{ 4, 8 }, .{ 5, 1 },
});
const lance_draw = 7;
const lance_hurl = 23;
const lance_speed: f64 = 10;

/// the vein lance (heavy hold b): the arm drawn back, the veins pump blood out of the crabs into
/// the hand where it grows into a long lance; hurled, it flies flat through the line: a veined
/// crab it passes bursts, the rest are pierced; a red streak hangs behind it
fn lance(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "lance");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 40;
    const crabs = [_]f64{ 100, 130, 168 };
    const veined = [_]bool{ true, true, false };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(38);
        const frame = lance_keys[t];
        const drawing = t >= lance_draw and t < lance_hurl;
        const grown = std.math.clamp(float(t -| lance_draw) / float(lance_hurl - lance_draw), 0, 1);
        const flying = vampire_sets.since(t, lance_hurl);
        const release = cast.vampire.mark("hand", 3, cx, gy);
        const tip_x = if (flying) |a| release.x + 20 + float(a) * lance_speed else 0;
        vampire_sets.shield(c.*, cx, gy, 1, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        for (crabs, veined, 0..) |mx, has_vein, k| {
            const tugged: ?usize = if (drawing and has_vein) (t / 3) % 2 else null;
            const pierced = if (flying != null and tip_x > mx - 8) @as(
                ?usize,
                @intFromFloat((tip_x - (mx - 8)) / lance_speed),
            ) else null;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx + (if (pierced) |a| @min(5, float(a) * 2) else 0),
                .gy = gy,
                .hurt = if (pierced) |a| (if (a < 10) a / 3 else null) else tugged,
                .flash = pierced == 0,
                .pale = if (has_vein) grown * 0.4 else 0,
                .dark = if (pierced != null) 0.35 else 0,
            });
            if (pierced) |a| {
                vampire_sets.crack(c.*, mx - 6, gy - 10, gy, a, k + 40);
                if (has_vein and a < 12) {
                    vampire_sets.gout(c.*, mx - 6, gy - 10, gy, a, k * 3 + 1, 1.6);
                    vampire_sets.spray(c.*, mx - 4, gy - 10, gy, a, k * 9 + 3, 12, -1.0, 2.4);
                }
            }
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        const hand_mark = cast.vampire.mark("hand", frame, cx, gy);
        const hand = [2]f64{ hand_mark.x, hand_mark.y };
        if (flying == null) for (crabs, veined, 0..) |mx, has_vein, k| {
            if (!has_vein) continue;
            vampire_sets.vein(
                c.*,
                .{ mx - 6, gy - 9 },
                hand,
                if (drawing) 1 else 4,
                if (drawing) t * 2 + k * 3 else t + k * 3,
                1,
                0,
            );
        };
        if (drawing) {
            const grip = [2]f64{ cx - 2, gy - 27 };
            spear(
                c.*,
                .{ grip[0] - 14 * grown, grip[1] + 2 },
                .{ grip[0] + 12 * grown, grip[1] - 2 },
                grown,
            );
            form_fx.converge(c.*, t, 10, 5, 12, grip[0], grip[1], 0, &.{ .red, .pink }, 8);
            vampire_sets.drop_home(c.*, hand, grip, 4, float(t % 5) / 5);
        }
        if (flying) |a| {
            const y = release.y - 1;
            var x = release.x + 4;
            while (x < tip_x - 24) : (x += 1) {
                if (Canvas.keep_at(x, y, 0.7 - float(a) * 0.08)) c.put(
                    x,
                    y,
                    if (@mod(x, 3) < 1) .pink else .red,
                );
            }
            spear(c.*, .{ tip_x - 26, y }, .{ tip_x, y }, 1);
        }
        vampire_sets.shield(c.*, cx, gy, 1, t, .front);
    }
    return out;
}

/// a lance of blood from `back` to `tip`: a wine shaft lit red and pink, a snow point
fn spear(c: Canvas, back: [2]f64, tip: [2]f64, grown: f64) void {
    const len = std.math.hypot(tip[0] - back[0], tip[1] - back[1]);
    if (len < 1) return;
    const steps: usize = @intFromFloat(@round(len * 1.5));
    for (0..steps + 1) |s| {
        const u = float(s) / float(steps);
        const x = vampire_sets.lerp(back[0], tip[0], u);
        const y = vampire_sets.lerp(back[1], tip[1], u);
        c.put(x, y + 1, .wine);
        c.put(x, y, if (s % 4 == 1) .pink else .red);
        if (u > 0.82) c.put(x, y - 1, .red);
    }
    if (grown > 0.5) {
        c.put(tip[0], tip[1], .snow);
        c.put(tip[0] + 1, tip[1], .snow);
        c.put(tip[0] - 1, tip[1] - 1, .pink);
        c.put(tip[0] - 1, tip[1] + 1, .pink);
    }
}

const web_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 1, 4 }, .{ 2, 22 }, .{ 3, 3 }, .{ 4, 10 }, .{ 5, 6 }, .{ 6, 1 },
});
const web_shoot = 8;
const web_haul = 29;

/// the web (heavy hold c): arms flung wide, veins shoot to every crab in reach at once, both
/// sides, and thinner strands knit them into a web; held, it pumps; hauled, the crabs are
/// dragged a step in and each sends a drop home, a stack each
fn web(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "web");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 100;
    const crabs = [_]f64{ 34, 62, 140, 166, 194 };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(39);
        const frame = web_keys[t];
        const shot = vampire_sets.since(t, web_shoot);
        const hauled = vampire_sets.since(t, web_haul);
        var stacks: f64 = 0;
        if (hauled) |a| stacks = @min(5, @floor(float(a -| 10) / 2));
        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        var chests: [5][2]f64 = undefined;
        for (crabs, 0..) |mx, k| {
            const left = mx < cx;
            const pull = if (hauled) |a| vampire_sets.ease_out(float(a) / 4) * 7 else 0;
            const x = if (left) mx + pull else mx - pull;
            chests[k] = .{ x + (if (left) @as(f64, 6) else -6), gy - 9 };
            const struck = if (shot) |a| vampire_sets.since(a, 3) else null;
            const flinch: ?usize = if (struck) |a| (if (a < 5) a / 2 else null) else null;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = x,
                .gy = gy,
                .flip = !left,
                .hurt = if (hauled) |a| (if (a < 8) 2 else null) else flinch,
                .flash = struck == 0,
                .pale = if (hauled) |a| @min(0.4, float(a) / 30) else 0,
            });
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        const hands = [2][]const u8{ "hand", "hand_l" };
        if (shot) |a| {
            const grown = vampire_sets.ease_out(float(a) / 3);
            if (a > 4) {
                const knit = std.math.clamp(float(a - 4) / 5, 0, 1);
                for ([_][2]usize{ .{ 0, 1 }, .{ 2, 3 }, .{ 3, 4 } }) |pair| {
                    vampire_sets.thread(c.*, chests[pair[0]], .{
                        vampire_sets.lerp(chests[pair[0]][0], chests[pair[1]][0], knit),
                        vampire_sets.lerp(chests[pair[0]][1], chests[pair[1]][1], knit),
                    }, 5, t, false);
                }
                for (0..3) |k| {
                    const r = 16 + float(k) * 14;
                    if (knit < 1) continue;
                    var ang: f64 = -2.8;
                    while (ang <= -0.3) : (ang += 0.08) {
                        if (@mod(ang * 10 + float(k), 3) < 1) continue;
                        c.put(
                            cx + @cos(ang) * r * 1.6,
                            gy - 12 + @sin(ang) * r * 0.5,
                            if (k == 1) .red else .wine,
                        );
                    }
                }
            }
            for (chests, 0..) |chest, k| {
                const left = chest[0] < cx;
                const hand_mark = cast.vampire.mark(hands[@intFromBool(left)], frame, cx, gy);
                const hand = [2]f64{ hand_mark.x, hand_mark.y };
                const taut = hauled != null;
                vampire_sets.vein(
                    c.*,
                    chest,
                    hand,
                    if (taut) 0.5 else 3,
                    t * @as(usize, if (taut) 2 else 1) + k * 3,
                    grown,
                    if (taut and t % 2 == 0) 0.7 else 0,
                );
                if (a >= 3 and a < 6) vampire_sets.crack(
                    c.*,
                    chest[0],
                    chest[1],
                    gy,
                    a - 3,
                    k + 50,
                );
                if (hauled) |pull_age| {
                    const lag = k * 2;
                    vampire_sets.drop_home(
                        c.*,
                        chest,
                        hand,
                        4,
                        vampire_sets.ease_in(float(pull_age -| lag) / 10),
                    );
                    if (pull_age < 10 and pull_age >= 1) vampire_sets.gout(
                        c.*,
                        chest[0],
                        chest[1],
                        gy,
                        pull_age - 1,
                        k * 7,
                        0.7,
                    );
                }
            }
        }
        if (hauled) |a| {
            var k: usize = 0;
            while (k < 5) : (k += 1) {
                if (vampire_sets.since(a, 10 + k * 2)) |p| vampire_sets.pop(
                    c.*,
                    cx + 2,
                    gy - 13,
                    p,
                );
            }
        }
        vampire_sets.shield(c.*, cx, gy, stacks, t, .front);
    }
    return out;
}

const w = vampire_sets.side_w;
const h = vampire_sets.side_h;
const n = vampire_sets.frames;

pub const strips = [_]FormStrip{
    .{ .name = "set_lash", .frames = n, .make = lash, .w = w, .h = h },
    .{ .name = "set_sever", .frames = n, .make = sever, .w = w, .h = h },
    .{ .name = "set_bind", .frames = n, .make = bind, .w = w, .h = h },
    .{ .name = "set_heave", .frames = n, .make = heave, .w = w, .h = h },
    .{ .name = "set_thorn", .frames = n, .make = thorn, .w = w, .h = h },
    .{ .name = "set_reel", .frames = n, .make = reel, .w = w, .h = h },
    .{ .name = "set_lance", .frames = n, .make = lance, .w = w, .h = h },
    .{ .name = "set_web", .frames = n, .make = web, .w = w, .h = h },
};
