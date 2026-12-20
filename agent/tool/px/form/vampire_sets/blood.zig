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
                vampire_sets.ease_in(float(a -| 2) / 12),
                14,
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
                vampire_sets.ease_in(float(a - 3) / 12),
                12,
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
            vampire_sets.drop_home(c.*, hand, grip, float(t % 5) / 5, 4);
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
                        vampire_sets.ease_in(float(pull_age -| lag) / 10),
                        4,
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

// round 4 (the user 2026-12-20): the lash is a weapon, not a lock on: a press swings a fixed
// arc; it hits what is in reach or cracks in the air
const lash4_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 1, 4 },  .{ 2, 2 }, .{ 3, 4 }, .{ 7, 7 }, .{ 0, 7 }, .{ 1, 4 }, .{ 2, 2 },
    .{ 3, 4 }, .{ 7, 19 },
});
const swing_miss = 7;
const swing_hit = 31;
const lash_reach: f64 = 54;

/// the whip's heading and length through one swing, `age` frames from its start (wind 0..3,
/// the sweep 4..5 cracking at 5, the follow 6..8)
fn swing_pose(age: usize) struct { angle: f64, length: f64 } {
    return switch (age) {
        0...3 => .{ .angle = -2.4 + float(age) * 0.05, .length = 18 + float(age) },
        4 => .{ .angle = -0.9, .length = lash_reach * 0.8 },
        5 => .{ .angle = -0.05, .length = lash_reach },
        else => .{ .angle = 0.3 + float(age - 6) * 0.12, .length = lash_reach * 0.92 },
    };
}

/// the sweep's smear: a thin crescent the whip's tip end cut, pink at its lead, red, then
/// wine at its tail
fn lash_smear(c: Canvas, hand: [2]f64, from: f64, to: f64, length: f64, age: usize) void {
    if (age > 1) return;
    var a = from;
    while (a <= to) : (a += 0.025) {
        const lead = (a - from) / @max(0.01, to - from);
        const thick = 1 + lead * 2;
        var r = length - thick;
        while (r <= length) : (r += 1) {
            const x = hand[0] + @cos(a) * r;
            const y = hand[1] + @sin(a) * r * 0.7;
            if (age == 1 and !Canvas.keep_at(x, y, 0.5)) continue;
            const tail: palette.Color = if (lead > 0.35) .red else .wine;
            const color: palette.Color = if (lead > 0.8) .pink else tail;
            c.put(x, y, color);
        }
    }
}

/// a press is a swing of fixed reach, no lock on: the first is swung at a crab standing just
/// out of reach and cracks in the air (a puff of blood, the whip recoils into the hand); the
/// crab walks in, the second sweeps through it, cracks on it, and the whip goes slack into
/// the vein (its overshoot curls into the shell), pumping into the hand
fn lash4(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "lash");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 44;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(31);
        const frame = lash4_keys[t];
        const struck = vampire_sets.since(t, swing_hit + 5);
        const walk = std.math.clamp(float(t -| 16) / 12, 0, 1);
        const mob_x = vampire_sets.lerp(
            128,
            100,
            walk,
        ) + (if (struck) |a| @min(3, float(a)) else 0);
        const stacks: f64 = if (struck) |a| @min(1, float(a) / 16) else 0;
        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        const walking = walk > 0 and walk < 1;
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = mob_x,
            .gy = gy - (if (walking and t % 4 < 2) @as(f64, 1) else 0),
            .hurt = if (struck) |a| (if (a < 6) a / 2 else null) else null,
            .flash = struck == 0,
            .pale = if (struck) |a| @min(0.3, float(a) / 60) else 0,
        });
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        const hand_mark = cast.vampire.mark("hand", frame, cx, gy);
        const hand = [2]f64{ hand_mark.x + 1, hand_mark.y };
        const chest = [2]f64{ mob_x - 6, gy - 9 };

        for ([2]usize{ swing_miss, swing_hit }, 0..) |start, k| {
            const age = vampire_sets.since(t, start) orelse continue;
            if (age > 8 or (k == 0 and age > 5) or (k == 1 and age > 5)) continue;
            const pose = swing_pose(age);
            if (age == 5 or age == 6) lash_smear(c.*, hand, -1.0, pose.angle, pose.length, age - 5);
            whip(
                c.*,
                hand,
                pose.angle,
                pose.length,
                if (age < 4) 2.5 else 1.2,
                float(t) * 1.4,
                if (age < 4) -2 else 1,
                age == 5,
            );
        }
        if (vampire_sets.since(t, swing_miss + 5)) |age| {
            const tip = [2]f64{ hand[0] + lash_reach * 0.99, hand[1] - 2 };
            if (age < 3) vampire_sets.hit(c.*, tip[0], tip[1], age, false);
            if (age < 16) vampire_sets.spray(c.*, tip[0], tip[1], gy, age, 61, 7, -1.6, 1.1);
            if (age >= 1 and age < 9) {
                const back = vampire_sets.ease_in(float(age - 1) / 8);
                whip(
                    c.*,
                    hand,
                    0.2 + back * 0.9,
                    lash_reach * (1 - back) + 2,
                    3 * (1 - back),
                    float(t) * 1.8,
                    5 * (1 - back),
                    false,
                );
            }
            if (age < 5) {
                var d: f64 = 0;
                while (d < 4) : (d += 1) {
                    c.put(tip[0] + 3 + d, tip[1] - 3 - d, .snow);
                    c.put(tip[0] + 3 + d, tip[1] + 3 + d, .snow);
                }
            }
        }
        if (struck) |a| {
            if (a < 4) {
                const grow = float(a) / 4;
                const over = lash_reach * (1 - grow) * 0.25;
                const dir = std.math.atan2(chest[1] - hand[1], chest[0] - hand[0]);
                const len = std.math.hypot(chest[0] - hand[0], chest[1] - hand[1]);
                whip(c.*, hand, dir, len + over, 1.5 * (1 - grow), float(t) * 1.4, 1, false);
                vampire_sets.vein(c.*, chest, hand, 1 + grow * 2, t, grow, 0);
            } else settled(c.*, chest, hand, a - 3, t, 3);
            vampire_sets.crack(c.*, chest[0] - 2, chest[1] - 1, gy, a, 3);
            if (a > 6) {
                const u = @mod(float(a - 6) * 0.07, 1.0);
                vampire_sets.drop_home(c.*, chest, hand, vampire_sets.ease_in(u), 3);
            }
        }
        vampire_sets.shield(c.*, cx, gy, stacks, t, .front);
    }
    return out;
}

const haul_keys = vampire_sets.timeline(&.{
    .{ 6, 6 }, .{ 1, 4 }, .{ 2, 6 }, .{ 3, 4 }, .{ 4, 10 }, .{ 5, 6 }, .{ 6, 14 }, .{ 7, 6 },
});
const haul_up = 10;
const haul_top = 16;
const haul_slam = 20;
const haul_land = 22;
const haul_height: f64 = 24;

/// the heavy on a light mob: the veined crab is hauled up off its feet into the sky on its
/// vein, hangs kicking at the top, then is slammed down before the vampire: dust, a split in
/// the ground, a burst of blood; the vein stays and pumps harder
fn haul(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "haul");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 52;
    const mob_home: f64 = 112;
    const slam_x: f64 = 82;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(32);
        const frame = haul_keys[t];
        var mob_x = mob_home;
        var lift: f64 = 0;
        if (t >= haul_up and t < haul_top) {
            const u = vampire_sets.ease_out(float(t - haul_up) / float(haul_top - haul_up));
            mob_x = vampire_sets.lerp(mob_home, slam_x + 6, u);
            lift = u * haul_height;
        } else if (t >= haul_top and t < haul_slam) {
            mob_x = slam_x + 6 - float(t - haul_top);
            lift = haul_height + @sin(float(t - haul_top) / 4 * std.math.pi) * 3;
        } else if (t >= haul_slam and t < haul_land) {
            mob_x = slam_x;
            lift = haul_height * (1 - float(t - haul_slam + 1) / 2);
        } else if (t >= haul_land) mob_x = slam_x;
        const landed = vampire_sets.since(t, haul_land);
        const stacks: f64 = if (landed) |a| @min(2, float(a) / 12) else 0.5;
        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        if (landed) |a| blood_print(c.*, slam_x, gy, a, 0);
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = mob_x,
            .gy = gy,
            .lift = lift,
            .hurt = haul_hurt(t, landed),
            .flash = landed == 0,
            .pale = 0.2,
            .dark = if (landed) |a| @min(0.4, 0.15 + float(a) / 60) else 0.15,
        });
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        const hand_mark = cast.vampire.mark("hand", frame, cx, gy);
        const hand = [2]f64{ hand_mark.x + 1, hand_mark.y };
        const chest = [2]f64{ mob_x - 6, gy - lift - 9 };
        const taut = t >= haul_up - 4 and t < haul_land + 2;
        vampire_sets.vein(c.*, chest, hand, if (taut) 0 else 3, t, 1, if (taut) 0.6 else 0);
        if (t >= haul_up and t < haul_land) {
            const rise = float(t - haul_up);
            for (0..4) |k| c.put(
                mob_x - 4 + float(k) * 3,
                gy - lift + 3 + @mod(rise + float(k) * 2, 6),
                if (k % 2 == 0) .sand else .lime,
            );
        }
        if (t >= haul_slam and t < haul_land) {
            for (0..5) |k| {
                const lx = mob_x - 9 + float(k) * 4;
                var d: f64 = 0;
                while (d < 10 + float(k % 2) * 6) : (d += 1) {
                    c.put(
                        lx,
                        gy - lift - 14 - d - float(k % 3) * 2,
                        if (k % 2 == 0) .snow else .sky,
                    );
                }
            }
        }
        if (landed) |a| {
            slam_burst(c.*, slam_x, a, 71);
            var d: usize = 0;
            while (d < 3) : (d += 1) {
                const u = @mod(float(a) * 0.1 + float(d) / 3, 1.0);
                vampire_sets.drop_home(c.*, chest, hand, vampire_sets.ease_in(u), 4);
            }
        }
        vampire_sets.shield(c.*, cx, gy, stacks, t, .front);
    }
    return out;
}

/// the slam (the user 2026-12-20: "more dramatic"): a white flash, a shock ring of dust, clods
/// and blood thrown up and out, a gout from the crab
fn slam_burst(c: Canvas, x: f64, age: usize, seed: usize) void {
    vampire_sets.dust(c, x, gy, age, 24);
    if (age < 3) vampire_sets.hit(c, x - 2, gy - 6, age, true);
    if (age < 2) form_fx.star(c, x, gy - 4, 14, 6, &.{ .snow, .peach, .pink });
    if (age < 6) form_fx.loop(
        c,
        x,
        gy + 1,
        6 + float(age) * 6,
        1.5 + float(age) * 1.3,
        if (age < 2) .snow else .sand,
        if (age < 2) 0 else 2,
        0,
    );
    if (age < 18) vampire_sets.spray(c, x, gy - 6, gy, age, seed, 20, -1.57, 2.8);
    if (age < 14) vampire_sets.spray(c, x - 3, gy - 2, gy, age, seed + 3, 8, -2.6, 2.2);
    if (age < 14) vampire_sets.spray(c, x + 3, gy - 2, gy, age, seed + 5, 8, -0.5, 2.2);
    if (age < 12) vampire_sets.gout(c, x - 4, gy - 8, gy, age, 4, 1.6);
    if (age < 12) for (0..6) |k| {
        const side: f64 = if (k % 2 == 0) -1 else 1;
        const v = 1.2 + noise(k, seed) * 1.4;
        const a = float(age);
        const cx = x + side * v * a * 1.3;
        const cy = gy - 2 - v * a * 1.6 + 0.3 * a * a;
        if (cy > gy) continue;
        c.put(cx, cy, if (k % 3 == 0) .ink else .rust);
        c.put(cx + 1, cy, .rust);
    };
}

/// the print a slammed mob leaves (the user 2026-12-20: "a print in the ground full of blood"):
/// a crater pressed in the shape of the body, its rim cracked, filled with blood that welled up
/// and splashed out in rays along the ground; it stays, drying from red to wine
fn blood_print(c: Canvas, x: f64, gy_: f64, age: usize, seed: usize) void {
    const open = @min(1, float(age) / 3);
    const fill = @min(1, float(age) / 10);
    const dry = @min(1, float(age -| 20) / 30);
    const rx = 13 * open;
    const ry = 3.2 * open;
    var py = @floor(gy_ - ry);
    while (py <= gy_ + ry + 1) : (py += 1) {
        var px = @floor(x - rx - 1);
        while (px <= x + rx + 1) : (px += 1) {
            const dx = (px - x) / @max(rx, 0.1);
            const dy = (py - gy_ - 0.5) / @max(ry, 0.1);
            const d = dx * dx + dy * dy;
            if (d > 1.15) continue;
            if (d > 0.75) {
                c.put(px, py, if (dy < 0) .ink else .wine);
                continue;
            }
            const wet = noise(@intFromFloat(px + 300), @intFromFloat(py + 300)) < fill;
            const legs = @abs(@mod(px - x + 1, 5)) < 1 and @abs(dy) < 0.6;
            const fresh: palette.Color = if (d < 0.2 and age < 30) .pink else .red;
            const pool: palette.Color = if (dry > 0.5) .wine else fresh;
            const color: palette.Color = if (!wet or legs) .ink else pool;
            c.put(px, py, color);
        }
    }
    for (0..7) |k| {
        const a = std.math.pi * (float(k) / 6) + (noise(k, seed) - 0.5) * 0.3;
        const len = (8 + noise(k + 3, seed) * 10) * @min(1, float(age) / 4);
        var d: f64 = rx * 0.8;
        while (d < rx * 0.8 + len) : (d += 1) {
            const ray_x = x + @cos(a) * d;
            const ray_y = gy_ + 1 + @sin(a) * d * 0.22;
            const thin = (d - rx * 0.8) / len;
            if (!Canvas.keep_at(ray_x, ray_y, 1.1 - thin)) continue;
            const wet_ray = dry <= 0.5 and thin < 0.4;
            c.put(ray_x, ray_y, if (wet_ray) .red else .wine);
        }
        if (age < 12) {
            const crack_len = 4 + noise(k, seed + 9) * 4;
            var e: f64 = 0;
            while (e < crack_len) : (e += 1) {
                c.put(x + @cos(a + 0.5) * (rx + e), gy_ - 1 + @sin(a + 0.5) * (ry + e * 0.3), .ink);
            }
        }
    }
}

const mixed_keys = vampire_sets.timeline(&.{
    .{ 0, 2 }, .{ 1, 5 }, .{ 2, 5 }, .{ 3, 6 }, .{ 4, 4 }, .{ 5, 10 }, .{ 6, 6 }, .{ 7, 8 },
    .{ 8, 8 }, .{ 9, 2 },
});
const mixed_up = 7;
const mixed_top = 12;
const mixed_land = 16;

/// one heavy on two veined mobs at once (the user 2026-12-20: light and heavy mobs together):
/// the pull runs down both veins; the crab is light, comes off its feet, is swung up and
/// over and slammed into a print of blood before the vampire, while the banger will not come:
/// the strain, the slip, the brace, and its vein is torn out; the light and the heavy answer
/// share the pull's frames, so any mix of mobs is struck by the one press
fn vein_heavy(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "tear");
    const banger = try env.rig("banger_walk", banger_spec);
    const banger_hurt = try env.rig("banger_hurt", banger_spec);
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const banger_x: f64 = 170;
    const crab_home: f64 = 126;
    const slam_x: f64 = 98;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(34);
        const frame = mixed_keys[t];
        var cx: f64 = 54;
        if (vampire_sets.since(t, tear_slip)) |a| cx += vampire_sets.ease_out(float(a) / 3) * 7;
        if (vampire_sets.since(t, tear_rip)) |a| cx -= vampire_sets.ease_out(float(a) / 5) * 13;
        const ripped = vampire_sets.since(t, tear_rip);
        const landed = vampire_sets.since(t, mixed_land);
        const strain = t >= tear_pull and ripped == null;
        var stacks: f64 = 0.5;
        if (landed) |a| stacks += @min(1, float(a) / 12);
        if (ripped) |a| stacks += @min(1.5, float(a) / 8);
        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        vampire_sets.fx_shadow(c.*, banger_x, gy, 10);
        if (landed) |a| blood_print(c.*, slam_x, gy, a, 3);

        // the crab: up off its feet, swung over in an arc, slammed down
        var crab_x = crab_home;
        var lift: f64 = 0;
        if (t >= mixed_up and t < mixed_land) {
            const u = float(t - mixed_up) / float(mixed_land - mixed_up);
            const swing = if (u < 0.6) vampire_sets.ease_out(u / 0.6) else 1;
            crab_x = vampire_sets.lerp(crab_home, slam_x, vampire_sets.ease_in(u));
            lift = if (u < 0.6) swing * haul_height else haul_height * (1 - (u - 0.6) / 0.4);
        } else if (landed) |a| {
            const bounce = float(@min(a, 8)) / 8;
            crab_x = slam_x + vampire_sets.ease_out(bounce) * 18;
            lift = @sin(bounce * std.math.pi) * 6;
        }
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = crab_x,
            .gy = gy,
            .lift = lift,
            .hurt = haul_hurt_at(t, mixed_up, mixed_land, landed),
            .flash = landed == 0,
            .pale = 0.2,
            .dark = if (landed) |a| @min(0.45, 0.2 + float(a) / 50) else 0.15,
        });

        const reel_back = if (ripped) |a| vampire_sets.ease_out(float(a) / 5) * 5 else 0;
        const lean: f64 = if (t >= tear_brace and ripped == null) 1 else 0;
        if (ripped) |a| {
            if (a < 9) {
                try banger_hurt.put(
                    env.arena,
                    c.*,
                    0,
                    banger_x + reel_back,
                    gy,
                    .{ .flip = true, .recolor = if (a < 2) .snow else null },
                );
            } else try banger.put(env.arena, c.*, 0, banger_x + reel_back, gy, .{ .flip = true });
        } else try banger.put(
            env.arena,
            c.*,
            if (strain) (t / 3) % 2 else 0,
            banger_x - lean,
            gy,
            .{ .flip = true },
        );
        try cast.vampire.put(
            env.arena,
            c.*,
            frame,
            cx + (if (strain and t % 2 == 0) @as(f64, 1) else 0),
            gy,
            .{},
        );
        const hand_mark = cast.vampire.mark("hand", frame, cx, gy);
        const hand = [2]f64{ hand_mark.x + 1, hand_mark.y };
        const crab_chest = [2]f64{ crab_x - 6, gy - lift - 9 };
        const taut = t >= mixed_up - 2 and t < mixed_land + 2;
        vampire_sets.vein(c.*, crab_chest, hand, if (taut) 0 else 3, t, 1, if (taut) 0.6 else 0);
        if (t >= mixed_up and t < mixed_land) {
            const rise = float(t - mixed_up);
            for (0..4) |k| c.put(
                crab_x - 4 + float(k) * 3,
                gy - lift + 3 + @mod(rise + float(k) * 2, 6),
                if (k % 2 == 0) .sand else .lime,
            );
        }
        if (landed) |a| {
            slam_burst(c.*, slam_x, a, 77);
            var d: usize = 0;
            while (d < 3) : (d += 1) {
                const u = @mod(float(a) * 0.1 + float(d) / 3, 1.0);
                vampire_sets.drop_home(c.*, crab_chest, hand, vampire_sets.ease_in(u), 4);
            }
        }

        const chest = [2]f64{ banger_x - 4 - lean, gy - 17 };
        if (ripped) |a| {
            if (a < 10) {
                const back = vampire_sets.ease_out(float(a) / 8);
                const end = [2]f64{
                    vampire_sets.lerp(chest[0], hand[0] + 8, back),
                    vampire_sets.lerp(chest[1], hand[1] - 6, back) + @sin(float(a)) * 4,
                };
                whip(
                    c.*,
                    hand,
                    std.math.atan2(end[1] - hand[1], end[0] - hand[0]),
                    std.math.hypot(end[0] - hand[0], end[1] - hand[1]),
                    3 * (1 - back),
                    float(t) * 2,
                    2,
                    false,
                );
            }
            if (a < 3) vampire_sets.hit(c.*, chest[0] + reel_back, chest[1], a, true);
            if (a < 18) vampire_sets.spray(
                c.*,
                chest[0] + reel_back,
                chest[1],
                gy,
                a,
                91,
                16,
                -0.4,
                2.6,
            );
            if (a < 12) vampire_sets.gout(
                c.*,
                chest[0] + reel_back + 1,
                chest[1] + 1,
                gy,
                a,
                6,
                1.6,
            );
            if (a > 2) vampire_sets.wound(c.*, chest[0] + reel_back, chest[1] + 2, gy, t, 9);
        } else {
            const thrum: f64 = if (strain) @sin(float(t) * 2.2) * (if (t >= tear_brace) @as(
                f64,
                1.3,
            ) else 0.7) else 0;
            vampire_sets.vein(c.*, chest, hand, if (t < tear_pull) 3 else thrum, t, 1, 0);
            if (t >= tear_brace) {
                const glow = float(t - tear_brace) / float(tear_rip - tear_brace);
                const len = std.math.hypot(chest[0] - hand[0], chest[1] - hand[1]);
                var d: f64 = 3;
                while (d < len - 3) : (d += 1) {
                    const u = d / len;
                    const x = vampire_sets.lerp(hand[0], chest[0], u);
                    const y = vampire_sets.lerp(
                        hand[1],
                        chest[1],
                        u,
                    ) + thrum * @sin(u * std.math.pi);
                    if (Canvas.keep_at(x, y - 1, glow * 0.8)) c.put(x, y - 1, .pink);
                    if (Canvas.keep_at(x + 1, y + 2, glow * 0.5)) c.put(x, y + 2, .red);
                }
            }
        }
        if (vampire_sets.since(t, tear_slip)) |a| if (a < 6) vampire_sets.dust(
            c.*,
            cx - 2,
            gy,
            a,
            7,
        );
        vampire_sets.shield(c.*, cx, gy, stacks, t, .front);
    }
    return out;
}

fn haul_hurt_at(t: usize, up: usize, land: usize, landed: ?usize) ?usize {
    if (t >= up and t < land) return (t / 2) % 3;
    const a = landed orelse return null;
    return if (a < 10) 2 else null;
}

/// the hauled crab's hurt frame: kicking in the air, then flat a while after the slam
fn haul_hurt(t: usize, landed: ?usize) ?usize {
    if (t >= haul_up and t < haul_land) return (t / 2) % 3;
    const a = landed orelse return null;
    return if (a < 10) 2 else null;
}

/// a split in the ground where a mob was slammed: ink cracks running out, sand lifted at their
/// edges, closing to a scar
fn ground_split(c: Canvas, x: f64, gy_: f64, age: usize) void {
    const open = @min(1, float(age) / 3);
    for (0..5) |k| {
        const a = std.math.pi * (float(k) / 4) + 0.1;
        const len = (6 + noise(k, 7) * 8) * open;
        var d: f64 = 0;
        while (d < len) : (d += 1) {
            const px = x + @cos(a) * d * 1.4;
            const py = gy_ + 1 + @sin(a) * d * 0.25 + @sin(d * 1.3 + float(k)) * 0.5;
            c.put(px, py, .ink);
            if (age < 12 and @mod(d, 3) < 1) c.put(px, py - 1, .sand);
        }
    }
}

const tear_keys = vampire_sets.timeline(&.{
    .{ 0, 2 }, .{ 1, 5 }, .{ 2, 5 }, .{ 3, 6 }, .{ 4, 4 }, .{ 5, 10 }, .{ 6, 6 }, .{ 7, 8 },
    .{ 8, 8 }, .{ 9, 2 },
});
const tear_pull = 7;
const tear_slip = 18;
const tear_brace = 22;
const tear_rip = 32;

pub const banger_spec: @import("../Rig.zig").Spec = .{
    .frame_w = 64,
    .center = 32,
    .ground = 30,
    .mark_dx = 0,
    .mark_dy = 0,
};

/// the heavy on a heavy mob (the banger): it will not come; the vampire hauls, strains, is
/// dragged a step toward it (too hard to pull), plants its feet, the vein bulging and
/// glowing, and tears it out of the banger: a burst of blood, the banger reels, the torn vein
/// whips back and the vampire staggers
fn tear(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "tear");
    const banger = try env.rig("banger_walk", banger_spec);
    const banger_hurt = try env.rig("banger_hurt", banger_spec);
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const mob_x: f64 = 132;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(33);
        const frame = tear_keys[t];
        var cx: f64 = 54;
        if (vampire_sets.since(t, tear_slip)) |a| cx += vampire_sets.ease_out(float(a) / 3) * 7;
        if (vampire_sets.since(t, tear_rip)) |a| cx -= vampire_sets.ease_out(float(a) / 5) * 13;
        const ripped = vampire_sets.since(t, tear_rip);
        const strain = t >= tear_pull and ripped == null;
        const stacks: f64 = if (ripped) |a| @min(2, float(a) / 8) else 0.5;
        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        vampire_sets.fx_shadow(c.*, mob_x, gy, 10);
        const reel_back = if (ripped) |a| vampire_sets.ease_out(float(a) / 5) * 5 else 0;
        const lean: f64 = if (t >= tear_brace and ripped == null) 1 else 0;
        if (ripped) |a| {
            if (a < 9) {
                try banger_hurt.put(
                    env.arena,
                    c.*,
                    0,
                    mob_x + reel_back,
                    gy,
                    .{ .flip = true, .recolor = if (a < 2) .snow else null },
                );
            } else try banger.put(env.arena, c.*, 0, mob_x + reel_back, gy, .{ .flip = true });
        } else try banger.put(
            env.arena,
            c.*,
            if (strain) (t / 3) % 2 else 0,
            mob_x - lean,
            gy,
            .{ .flip = true },
        );
        try cast.vampire.put(
            env.arena,
            c.*,
            frame,
            cx + (if (strain and t % 2 == 0) @as(f64, 1) else 0),
            gy,
            .{},
        );
        const hand_mark = cast.vampire.mark("hand", frame, cx, gy);
        const hand = [2]f64{ hand_mark.x + 1, hand_mark.y };
        const chest = [2]f64{ mob_x - 4 - lean, gy - 17 };
        if (ripped) |a| {
            if (a < 10) {
                const back = vampire_sets.ease_out(float(a) / 8);
                const end = [2]f64{ vampire_sets.lerp(
                    chest[0],
                    hand[0] + 8,
                    back,
                ), vampire_sets.lerp(chest[1], hand[1] - 6, back) + @sin(float(a)) * 4 };
                whip(
                    c.*,
                    hand,
                    std.math.atan2(end[1] - hand[1], end[0] - hand[0]),
                    std.math.hypot(end[0] - hand[0], end[1] - hand[1]),
                    3 * (1 - back),
                    float(t) * 2,
                    2,
                    false,
                );
            }
            if (a < 3) vampire_sets.hit(c.*, chest[0] + reel_back, chest[1], a, true);
            if (a < 18) vampire_sets.spray(
                c.*,
                chest[0] + reel_back,
                chest[1],
                gy,
                a,
                91,
                16,
                -0.4,
                2.6,
            );
            if (a < 12) vampire_sets.gout(
                c.*,
                chest[0] + reel_back + 1,
                chest[1] + 1,
                gy,
                a,
                6,
                1.6,
            );
            if (a > 2) vampire_sets.wound(c.*, chest[0] + reel_back, chest[1] + 2, gy, t, 9);
            var p: usize = 8;
            while (p < 30) : (p += 8) if (vampire_sets.since(a, p)) |pa| vampire_sets.pop(
                c.*,
                cx + 2,
                gy - 13,
                pa,
            );
        } else {
            const thrum: f64 = if (strain) @sin(float(t) * 2.2) * (if (t >= tear_brace) @as(
                f64,
                1.3,
            ) else 0.7) else 0;
            vampire_sets.vein(c.*, chest, hand, if (t < tear_pull) 3 else thrum, t, 1, 0);
            if (t >= tear_brace) {
                const glow = float(t - tear_brace) / float(tear_rip - tear_brace);
                const len = std.math.hypot(chest[0] - hand[0], chest[1] - hand[1]);
                var d: f64 = 3;
                while (d < len - 3) : (d += 1) {
                    const u = d / len;
                    const x = vampire_sets.lerp(hand[0], chest[0], u);
                    const y = vampire_sets.lerp(
                        hand[1],
                        chest[1],
                        u,
                    ) + thrum * @sin(u * std.math.pi);
                    if (Canvas.keep_at(x, y - 1, glow * 0.8)) c.put(x, y - 1, .pink);
                    if (Canvas.keep_at(x + 1, y + 2, glow * 0.5)) c.put(x, y + 2, .red);
                }
                for (0..3) |k| {
                    const life = (t + k * 3) % 7;
                    c.put(
                        chest[0] + 2 + float(life),
                        chest[1] - 3 + float(k) * 2 - float(life) * 0.6,
                        .red,
                    );
                }
            }
            if (strain) {
                const face = cast.vampire.mark("face", frame, cx, gy);
                if ((t / 3) % 2 == 0) {
                    c.put(face.x - 3, face.y - 4, .snow);
                    c.put(face.x - 4, face.y - 6, .sky);
                    c.put(face.x + 3, face.y - 5, .snow);
                }
                const feet = cx - 2;
                if (t % 3 == 0) {
                    c.put(feet - 3 - float(t % 5), gy, .sand);
                    c.put(feet - 5 - float(t % 4), gy - 1, .sand);
                }
            }
        }
        if (vampire_sets.since(t, tear_slip)) |a| if (a < 6) vampire_sets.dust(
            c.*,
            cx - 2,
            gy,
            a,
            7,
        );
        vampire_sets.shield(c.*, cx, gy, stacks, t, .front);
    }
    return out;
}

const reel4_frames = 72;

/// the reel's rig frame: stand, ready, the lasso turning while held; let go early, ready then
/// stand; at full the sweep, the follow, stand
fn reel_frame(t: usize, let_go: usize, full: bool) usize {
    if (t < 2) return 0;
    if (t < 4) return 1;
    if (t < let_go) return 2 + (t / 3) % 2;
    const after = t - let_go;
    if (!full) return if (after < 10) 1 else 6;
    if (after < 3) return 4;
    return if (after < 14) 5 else 6;
}
const reel4_full = 44;
const reel4_early = 26;

/// the crimson reel, only at full charge (the user 2026-12-20: "before that nothing should
/// happen, to be rewarding"): the whip circles overhead, the loop widening, drops drawn into
/// it, the ring brightening; let go early it slows, sags and coils back into the hand: nothing;
/// held to full: a flash, then the full ring sweep round the body, a vein into every crab
fn reel4(env: Env, comptime full: bool) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "reel");
    const out = try env.arena.alloc(Canvas, reel4_frames);
    const cx: f64 = 104;
    const crabs = [_]f64{ 40, 66, 146, 172 };
    const let_go: usize = if (full) reel4_full + 2 else reel4_early;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(37);
        const frame = reel_frame(t, let_go, full);
        const swept = if (full) vampire_sets.since(t, let_go + 1) else null;
        const ring_r = if (swept) |a| vampire_sets.ease_out(float(a) / reel_wide) * 72 else 0;
        const fed: f64 = if (swept) |a| (if (a > 14) 2 else 0) else 0;
        vampire_sets.shield(c.*, cx, gy, fed, t, .back);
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
        const charge = std.math.clamp(float(t -| 4) / float(reel4_full - 4), 0, 1);
        if (t >= 4 and t < let_go) {
            const r = 6 + charge * 12;
            ring(c.*, hand[0] - 2, hand[1] - 3, r, 2.5 + charge, t, .whole);
            if (charge > 0.5) ring(c.*, hand[0] - 2, hand[1] - 4, r - 2, 2 + charge, t + 3, .front);
            for (0..@as(usize, @intFromFloat(4 + charge * 8))) |k| {
                const life = (t + k * 3) % 8;
                const a = noise(k, (t + k * 3) / 8) * std.math.tau;
                const d = 26 * (1 - float(life) / 8) + 2;
                c.put(
                    hand[0] - 2 + @cos(a) * d,
                    hand[1] - 3 + @sin(a) * d * 0.5,
                    if (k % 3 == 0) .pink else .red,
                );
            }
            if (charge > 0.3) vampire_sets.eyes_flare(
                c.*,
                cast.vampire.mark("face", frame, cx, gy),
                t,
            );
            for (0..3) |k| {
                const rise = float((t + k * 4) % 10);
                c.put(cx - 4 + float(k) * 4, gy - rise * 0.8, if (rise < 5) .wine else .red);
            }
        }
        if (full) if (vampire_sets.since(t, reel4_full)) |a| if (a < 5) {
            form_fx.loop(
                c.*,
                hand[0] - 2,
                hand[1] - 3,
                8 + float(a) * 5,
                4 + float(a) * 2.5,
                if (a < 2) .snow else .pink,
                if (a < 2) 0 else 3,
                0,
            );
            if (a < 3) vampire_sets.hit(c.*, hand[0] - 2, hand[1] - 4, a, true);
        };
        if (!full) if (vampire_sets.since(t, let_go)) |a| if (a < 12) {
            const sag = vampire_sets.ease_in(float(a) / 12);
            const r = (6 + charge * 12) * (1 - sag);
            ring(c.*, hand[0] - 2, hand[1] - 3 + sag * 8, r, 2 * (1 - sag) + 0.5, t, .whole);
            if (a < 8) vampire_sets.spray(c.*, hand[0], hand[1], gy, a, 7, 4, 1.4, 0.6);
        };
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
                vampire_sets.ease_in(float(a - 3) / 12),
                12,
            );
        }
        vampire_sets.shield(c.*, cx, gy, fed, t, .front);
    }
    return out;
}

fn reel_full(env: Env) ![]Canvas {
    return reel4(env, true);
}

fn reel_early(env: Env) ![]Canvas {
    return reel4(env, false);
}

const w = vampire_sets.side_w;
const h = vampire_sets.side_h;
const n = vampire_sets.frames;

pub const strips = [_]FormStrip{
    .{ .name = "set_lash4", .frames = vampire_sets.frames, .make = lash4, .w = w, .h = h },
    .{ .name = "set_haul", .frames = vampire_sets.frames, .make = haul, .w = w, .h = h },
    .{ .name = "set_tear", .frames = vampire_sets.frames, .make = tear, .w = w, .h = h },
    .{
        .name = "set_vein_heavy",
        .frames = vampire_sets.frames,
        .make = vein_heavy,
        .w = w,
        .h = h,
    },
    .{ .name = "set_reel_full", .frames = reel4_frames, .make = reel_full, .w = w, .h = h },
    .{ .name = "set_reel_early", .frames = reel4_frames, .make = reel_early, .w = w, .h = h },
    .{ .name = "set_lash", .frames = n, .make = lash, .w = w, .h = h },
    .{ .name = "set_sever", .frames = n, .make = sever, .w = w, .h = h },
    .{ .name = "set_bind", .frames = n, .make = bind, .w = w, .h = h },
    .{ .name = "set_heave", .frames = n, .make = heave, .w = w, .h = h },
    .{ .name = "set_thorn", .frames = n, .make = thorn, .w = w, .h = h },
    .{ .name = "set_reel", .frames = n, .make = reel, .w = w, .h = h },
    .{ .name = "set_lance", .frames = n, .make = lance, .w = w, .h = h },
    .{ .name = "set_web", .frames = n, .make = web, .w = w, .h = h },
};
