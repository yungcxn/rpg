//! set d, the shadow: jaws (light), the heavy ladder: wings, their projectile, the abyss beast

const std = @import("std");
const palette = @import("palette");
const art = @import("art");
const Env = @import("../Env.zig");
const Canvas = @import("../Canvas.zig");
const Rig = @import("../Rig.zig");
const FormStrip = @import("../Strip.zig");
const form_fx = @import("../fx.zig");
const vampire_sets = @import("../vampire_sets.zig");

const float = form_fx.float;
const noise = form_fx.noise;
const gy = vampire_sets.side_ground;
const tau = std.math.tau;

/// motes of night lifting off a patch of ground and drifting up into the sky, fading
fn motes(c: Canvas, cx: f64, rx: f64, t: usize, count: usize, seed: usize) void {
    for (0..count) |k| {
        const life: usize = 18 + k % 7;
        const age = (t + k * 7 + seed) % life;
        const round = (t + k * 7 + seed) / life;
        const x = cx + (noise(k, round + seed) - 0.5) * 2 * rx + @sin(
            float(age) * 0.4 + float(k),
        ) * 1.5;
        const y = gy - float(age) * (1.2 + noise(k + 3, round) * 1.4);
        const keep = 1 - float(age) / float(life);
        if (!Canvas.keep_at(x, y, keep + 0.2)) continue;
        const color: palette.Color = switch (age) {
            0...4 => .purple,
            5...10 => .navy,
            else => .ink,
        };
        c.put(x, y, color);
        if (k % 4 == 0 and age < 8) c.put(x, y + 1, .navy);
    }
}

/// the vampire's shadow running along the ground from `from_x` to its front at `to_x`: a
/// dark band with a purple edge, flecks thrown off it
fn streak(c: Canvas, from_x: f64, to_x: f64, t: usize) void {
    const lo = @min(from_x, to_x);
    const hi = @max(from_x, to_x);
    var x = lo;
    while (x <= hi) : (x += 1) {
        const u = (x - lo) / @max(1, hi - lo);
        const near_front = if (to_x > from_x) u else 1 - u;
        c.put(x, gy + 1, .ink);
        if (Canvas.keep_at(x, gy, 0.4 + near_front * 0.6)) c.put(x, gy, .navy);
        if (near_front > 0.85) c.put(x, gy - 1, .purple);
    }
    for (0..4) |k| {
        const age = (t + k * 3) % 6;
        c.put(
            to_x - float(age) * 2 * (if (to_x > from_x) @as(f64, 1) else -1),
            gy - 1 - float(age),
            if (age < 3) .purple else .navy,
        );
    }
}

/// a jaw of night snapping up out of the ground round a mob's legs: two fanged arcs closing,
/// ink with a purple rim, snow fangs; `bite` 0 open .. 1 shut
fn jaw(c: Canvas, x: f64, bite: f64, t: usize) void {
    const gap = 9 * (1 - bite) + 2;
    for (0..2) |side| {
        const s: f64 = if (side == 0) -1 else 1;
        var dx: f64 = -9;
        while (dx <= 9) : (dx += 1) {
            const arc = (1 - (dx / 9) * (dx / 9)) * gap;
            const y = gy - 2 - arc * 0.6 + (if (s > 0) @as(f64, 0) else -arc * 0.4);
            const px = x + dx * (if (s > 0) @as(f64, 1) else -1) * 0.95;
            c.put(px, y, .ink);
            c.put(px, y + 1, if (Canvas.keep_at(px, y + 1, 0.6)) .navy else .ink);
            c.put(px, y - 1, .purple);
            if (@mod(dx + float(side) * 2, 4) < 1) c.put(
                px,
                y + (if (s > 0) @as(f64, -2) else 2),
                .snow,
            );
        }
    }
    if (bite > 0.9 and t % 2 == 0) c.put(x, gy - 4, .snow);
}

/// a mob's silhouette as a shadow: the rig frame filled ink, a purple top edge, red eyes
fn silhouette(c: Canvas, rig: Rig, frame: usize, cx: f64, ground: f64, flip: bool, keep: f64) void {
    const rows = rig.frames[frame];
    const ox = @round(cx - rig.spec.center);
    const oy = @round(ground - rig.spec.ground);
    const width = rows[0].len;
    for (rows, 0..) |row, j| for (row, 0..) |g, i| {
        if (g == @backingInt(palette.Color.clear)) continue;
        const col = if (flip) width - 1 - i else i;
        const x = ox + float(col);
        const y = oy + float(j);
        if (!Canvas.keep_at(x, y, keep)) continue;
        const top = j == 0 or rows[j - 1][i] == @backingInt(palette.Color.clear);
        c.put(x, y, if (top) .purple else .ink);
    };
    const eye_x = ox + float(if (flip) width - 1 - 26 else 26);
    c.put(eye_x, oy + 14, .red);
    c.put(eye_x + 2, oy + 14, .red);
}

const point_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 1, 4 }, .{ 2, 3 }, .{ 3, 12 }, .{ 4, 6 }, .{ 5, 1 },
});
const jaw_run = 7;
const jaw_snap = 13;

/// jaws, light: a point at the crab; the vampire's shadow races along the ground under it,
/// opens into a pool and a jaw of night snaps up round its legs: a bite from below, the crab
/// jolted up, motes thrown up
fn jaws(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "point");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 44;
    const mob_x: f64 = 124;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(41);
        const snapped = vampire_sets.since(t, jaw_snap);
        const run = vampire_sets.ease_in(float(t -| jaw_run) / float(jaw_snap - jaw_run));
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        if (t >= jaw_run and (snapped == null or snapped.? < 14)) {
            const front = vampire_sets.lerp(cx + 4, mob_x - 4, run);
            const tail = if (snapped) |a| vampire_sets.lerp(
                cx + 4,
                mob_x - 10,
                float(a) / 10,
            ) else cx + 4;
            streak(c.*, tail, front, t);
        }
        if (snapped) |a| if (a < 16) {
            vampire_sets.pool_of_night(
                c.*,
                mob_x - 2,
                gy + 1,
                if (a < 12) 10 else 10 - float(a - 12) * 2.5,
                t,
            );
            motes(c.*, mob_x - 2, 8, t, if (a < 10) 8 else 3, 3);
        };
        const jolt: f64 = if (snapped) |a| (if (a < 6) @sin(
            float(a) / 6 * std.math.pi,
        ) * 5 else 0) else 0;
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = mob_x,
            .gy = gy,
            .lift = jolt,
            .hurt = if (snapped) |a| (if (a < 9) a / 3 else null) else null,
            .flash = snapped == 0,
            .dark = if (snapped != null) 0.2 else 0,
        });
        if (snapped) |a| if (a < 10) {
            jaw(c.*, mob_x - 2, if (a < 2) float(a) / 2 else 1 - float(a - 2) / 8, t);
            vampire_sets.hit(c.*, mob_x - 4, gy - 6, a, true);
            vampire_sets.spray(c.*, mob_x - 3, gy - 6, gy, a, 17, 6, -1.57, 1.6);
        };
        try cast.vampire.put(env.arena, c.*, point_keys[t], cx, gy, .{});
        if (t >= jaw_run and t < jaw_snap + 2) vampire_sets.eyes_flare(
            c.*,
            cast.vampire.mark("face", point_keys[t], cx, gy),
            t,
        );
    }
    return out;
}

const kneel_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 1, 3 }, .{ 2, 38 }, .{ 3, 6 }, .{ 4, 1 },
});
const hold_reach = 8;
const hold_sunk = 15;
const hold_free = 42;

/// jaws, light hold: knelt, a palm flat on the ground; the pool spreads from the hand to the
/// crab and under it, it sinks knee deep, fangs close round its legs and it struggles, held,
/// bitten now and then, while motes rise; let go, it climbs out
fn jaws_hold(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "kneel");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 44;
    const mob_x: f64 = 120;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(42);
        const frame = kneel_keys[t];
        const hand = cast.vampire.mark("hand", 2, cx, gy);
        const reach = vampire_sets.ease_out(float(t -| hold_reach) / 7);
        const held = t >= hold_sunk and t < hold_free;
        const sinking = @min(5, float(t -| hold_sunk));
        const sunk: f64 = if (t < hold_free) sinking else @max(0, 5 - float(t - hold_free));
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        if (t >= hold_reach and t < hold_free + 6) {
            const front = vampire_sets.lerp(hand.x, mob_x - 2, reach);
            streak(c.*, hand.x, front, t);
        }
        const bitten = held and (t - hold_sunk) % 9 < 2;
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = mob_x + (if (held and t % 2 == 0) @as(f64, 1) else 0),
            .gy = gy + sunk,
            .hurt = if (held) (t / 3) % 3 else null,
            .flash = bitten and (t - hold_sunk) % 9 == 0,
            .dark = sunk * 0.06,
        });
        if (t >= hold_sunk - 2 and t < hold_free + 6) {
            const rx: f64 = if (t < hold_free) 12 else 12 - float(t - hold_free) * 2;
            vampire_sets.pool_of_night(c.*, mob_x - 2, gy + 1, rx, t);
            motes(c.*, mob_x - 2, 10, t, 10, 5);
            if (held) {
                for (0..6) |k| {
                    const dx = (float(k) - 2.5) * 3.4;
                    const up = 2 + float((k + t / 3) % 3);
                    c.put(mob_x - 2 + dx, gy + 1 - up, .ink);
                    c.put(mob_x - 2 + dx, gy - up, .snow);
                }
            }
            if (bitten) vampire_sets.hit(c.*, mob_x - 2, gy - 3, (t - hold_sunk) % 9, false);
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        if (held) {
            vampire_sets.eyes_flare(c.*, cast.vampire.mark("face", frame, cx, gy), t);
            c.put(hand.x, hand.y + 1, .purple);
            c.put(hand.x + 1, hand.y + 1, .purple);
        }
    }
    return out;
}

/// the pool of nightfall eating its ground: a ragged dark edge that keeps spreading, grass
/// flecks at its rim dragged in and darkened, motes streaming up into the sky
fn hungry_pool(c: Canvas, cx: f64, rx: f64, t: usize) void {
    if (rx < 1) return;
    vampire_sets.pool_of_night(c, cx, gy + 1, rx, t);
    const ry = @max(1.5, rx * 0.3);
    for (0..24) |k| {
        const a = float(k) / 24 * tau;
        const bite = noise(k, t / 3) * 3;
        const x = cx + @cos(a) * (rx + 1 + bite);
        const y = gy + 1 + @sin(a) * (ry + 0.6 + bite * 0.3);
        c.put(x, y, if ((k + t) % 3 == 0) .purple else .navy);
    }
    for (0..8) |k| {
        const age = (t + k * 4) % 10;
        const a = float(k) / 8 * tau + 0.4;
        const d = rx + 8 - float(age) * 0.9;
        const color: palette.Color = switch (age) {
            0...3 => .lime,
            4...6 => .green,
            else => .navy,
        };
        c.put(cx + @cos(a) * d, gy + 1 + @sin(a) * d * 0.3 - float(age % 3), color);
    }
    motes(c, cx, rx * 0.8, t, @intFromFloat(@min(28, 6 + rx * 0.6)), 31);
}

/// a beast of shadow leaping (facing right): a hunched body and head, jaws open by `open`
/// with snow fangs, a red eye, forelegs thrown out with snow claws, wisps trailing behind
/// the charge before a heavy: ground darkening under the feet into a small pool, motes drawn
/// to the hand, purple sparks off it, the eyes lit
fn heavy_charge(c: Canvas, cx: f64, hand: [2]f64, t: usize, until: usize) void {
    if (t < 3 or t >= until) return;
    const u = float(t - 3) / float(until - 3);
    form_fx.oval(c, cx, gy + 1, 5 + 8 * u, 1.5 + 2 * u, .ink, 0.3 + 0.4 * u);
    for (0..@as(usize, @intFromFloat(6 + u * 10))) |k| {
        const life = (t + k * 3) % 8;
        const a = noise(k, (t + k * 3) / 8) * tau;
        const r = 22 * (1 - float(life) / 8) + 2;
        c.put(
            hand[0] + @cos(a) * r,
            hand[1] + @sin(a) * r * 0.6,
            if (k % 3 == 0) .purple else .navy,
        );
    }
    if (t % 3 == 0) form_fx.twinkle(c, hand[0] + 2, hand[1] - 3, .purple);
}

/// an ink burst where shadow strikes: a ragged blot growing, purple flecks flung, smoke
fn ink_burst(c: Canvas, x: f64, y: f64, age: usize, seed: usize) void {
    if (age > 9) return;
    const t = float(age);
    vampire_sets.murk(c, x, y, 3 + t * 1.3, 2 + t * 0.9, 0.95 - t * 0.09, float(seed));
    for (0..8) |k| {
        const a = noise(k, seed) * tau;
        const v = 1.2 + noise(k + 2, seed) * 1.5;
        c.put(
            x + @cos(a) * v * t,
            y + @sin(a) * v * t * 0.7 + 0.1 * t * t,
            if (k % 2 == 0) .purple else .ink,
        );
    }
}

fn ellipse(dx: f64, dy: f64, cx: f64, cy: f64, rx: f64, ry: f64) bool {
    const u = (dx - cx) / rx;
    const v = (dy - cy) / ry;
    return u * u + v * v <= 1;
}

fn capsule(dx: f64, dy: f64, a: [2]f64, b: [2]f64, r: f64) bool {
    const vx = b[0] - a[0];
    const vy = b[1] - a[1];
    const wx = dx - a[0];
    const wy = dy - a[1];
    const u = std.math.clamp((wx * vx + wy * vy) / @max(0.001, vx * vx + vy * vy), 0, 1);
    const ex = wx - vx * u;
    const ey = wy - vy * u;
    return ex * ex + ey * ey <= r * r;
}

fn triangle(p: [2]f64, a: [2]f64, b: [2]f64, c: [2]f64) bool {
    const d1 = (p[0] - b[0]) * (a[1] - b[1]) - (a[0] - b[0]) * (p[1] - b[1]);
    const d2 = (p[0] - c[0]) * (b[1] - c[1]) - (b[0] - c[0]) * (p[1] - c[1]);
    const d3 = (p[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (p[1] - a[1]);
    const neg = d1 < 0 or d2 < 0 or d3 < 0;
    const pos = d1 > 0 or d2 > 0 or d3 > 0;
    return !(neg and pos);
}

/// fills a shape (`shape.in(dx, dy)` round x, y, within `reach` x0 y0 x1 y1): ink, a purple
/// rim on top, navy at the other edges, a navy dither inside; `keep` thins it as it dissolves
fn fill_shape(
    c: Canvas,
    x: f64,
    y: f64,
    reach: [4]f64,
    shape: anytype,
    dither: f64,
    keep: f64,
) void {
    var py = @floor(y + reach[1]);
    while (py <= y + reach[3]) : (py += 1) {
        var px = @floor(x + reach[0]);
        while (px <= x + reach[2]) : (px += 1) {
            const dx = px - x;
            const dy = py - y;
            if (!shape.in(dx, dy)) continue;
            if (keep < 1 and !Canvas.keep_at(px, py, keep)) continue;
            const top = !shape.in(dx, dy - 1);
            const rim = !shape.in(dx, dy + 1) or !shape.in(dx + 1, dy) or !shape.in(dx - 1, dy);
            const inner: palette.Color = if (Canvas.keep_at(px, py, dither)) .navy else .ink;
            const side: palette.Color = if (rim) .navy else inner;
            c.put(px, py, if (top) .purple else side);
        }
    }
}

// round 6 (the user 2026-12-20, round 5 verdict): the shadow's heavy is one charge ladder: the
// wings open at the hold's start, refined (lower, broader, flapping all the while); let go there
// (levels 1 and 2) and the wings throw the projectile, three new ideas ("not those three": a
// fragmented crescent, single shadow beams, a fissure of spikes); held to full at level 3 the
// vampire dives head first into a hole of night, the hole slides under the crabs and a shadow
// beast crawls out of it, himself inside its chest
const Shot = enum { shards, beams, fissure };

const ladder_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 1, 4 }, .{ 2, 8 }, .{ 3, 12 }, .{ 4, 2 }, .{ 5, 4 }, .{ 6, 8 }, .{ 7, 6 },
    .{ 8, 6 }, .{ 9, 3 },
});
const wings_from = 7;
const stage_full = 24;
const ladder_release = 27;
const ladder_crabs = [_]f64{ 118, 150, 178 };

/// how far the wings are open (0 folded .. 1 spread) and beaten (-1 up .. 1 down), wrapped
/// round the body (0 .. 1)
const WingPose = struct { open: f64, beat: f64, wrap: f64 = 0 };

/// open over 10 frames, then a slow full flap while held; let go: one hard down beat that
/// throws, then folded away
fn ladder_wings(t: usize) WingPose {
    if (t < wings_from) return .{ .open = 0, .beat = 0 };
    if (t < ladder_release) {
        const open = vampire_sets.ease_out(float(t - wings_from) / 10);
        return .{ .open = open, .beat = @sin(float(t - wings_from) * 0.55 - 1.2) * 0.55 * open };
    }
    const after = float(t - ladder_release);
    if (after < 2) return .{ .open = 1, .beat = -0.9 };
    if (after < 7) return .{ .open = 1, .beat = vampire_sets.lerp(-0.9, 1, (after - 2) / 2) };
    const fold = std.math.clamp((after - 7) / 14, 0, 1);
    return .{ .open = 1 - fold, .beat = 1 - fold };
}

/// a bat wing's skeleton from the shoulder (round 5: "not so huge to the sky ... broader"):
/// the near wing spreads back, the far wing forward past the chest, both held flat and wide,
/// the fingers lifting and dipping with the beat far more than the wrist
const Skeleton = struct { shoulder: [2]f64, wrist: [2]f64, tips: [4][2]f64 };

fn wing_skeleton(shoulder: [2]f64, pose: WingPose, far: bool) Skeleton {
    const o = pose.open;
    const b = pose.beat;
    const dir: f64 = if (far) 1 else -1;
    const span: f64 = if (far) 0.72 else 1;
    const wrist = [2]f64{ shoulder[0] + dir * 9 * o * span, shoulder[1] - 5 * o + b * 3 };
    var sk = Skeleton{ .shoulder = shoulder, .wrist = wrist, .tips = .{
        .{ wrist[0] + dir * 6 * o * span, wrist[1] - 8 * o + b * 6 },
        .{ wrist[0] + dir * 17 * o * span, wrist[1] - 3 * o + b * 9 },
        .{ wrist[0] + dir * 21 * o * span, wrist[1] + 6 * o + b * 8 },
        .{ shoulder[0] + dir * 3 * span, shoulder[1] + 10 },
    } };
    if (pose.wrap > 0) {
        const goal = [2]f64{ shoulder[0] + 6, shoulder[1] + 4 };
        sk.wrist = .{
            vampire_sets.lerp(sk.wrist[0], goal[0], pose.wrap),
            vampire_sets.lerp(sk.wrist[1], goal[1] - 7, pose.wrap),
        };
        for (&sk.tips, 0..) |*tip, k| {
            const to = [2]f64{ goal[0] + 1 - dir, goal[1] - 6 + float(k) * 5 };
            tip.* = .{
                vampire_sets.lerp(tip[0], to[0], pose.wrap),
                vampire_sets.lerp(tip[1], to[1], pose.wrap),
            };
        }
    }
    return sk;
}

const Membrane = struct {
    sk: Skeleton,

    fn in(m: Membrane, dx: f64, dy: f64) bool {
        const sk = m.sk;
        const p = [2]f64{ sk.shoulder[0] + dx, sk.shoulder[1] + dy };
        var inside = triangle(p, sk.shoulder, sk.wrist, sk.tips[3]);
        for (0..3) |k| inside = inside or triangle(p, sk.wrist, sk.tips[k], sk.tips[k + 1]);
        if (!inside) return false;
        for (0..3) |k| {
            const a = sk.tips[k];
            const b = sk.tips[k + 1];
            const mid = [2]f64{ (a[0] + b[0]) / 2, (a[1] + b[1]) / 2 };
            const out = [2]f64{ mid[0] - sk.wrist[0], mid[1] - sk.wrist[1] };
            const len = @max(0.001, std.math.hypot(out[0], out[1]));
            const half = std.math.hypot(b[0] - a[0], b[1] - a[1]) / 2;
            const center = [2]f64{
                mid[0] + out[0] / len * half * 0.45,
                mid[1] + out[1] / len * half * 0.45,
            };
            if (std.math.hypot(p[0] - center[0], p[1] - center[1]) < half * 0.8) return false;
        }
        return true;
    }
};

/// bat wings of night on a finger skeleton: the bones lit purple, snow at the knuckles and tips,
/// the scalloped edges dripping, red veins pulsing in the near wing; a down beat throws a gust
/// of wind arcs and grass under it
fn wing(c: Canvas, shoulder: [2]f64, pose: WingPose, t: usize, far: bool) void {
    if (pose.open <= 0.02 and pose.wrap <= 0) return;
    const sk = wing_skeleton(shoulder, pose, far);
    fill_shape(c, shoulder[0], shoulder[1], .{ -30, -26, 30, 20 }, Membrane{ .sk = sk }, 0.06, 1);
    const bone: palette.Color = if (far) .navy else .purple;
    bone_line(c, shoulder, sk.wrist, bone);
    for (sk.tips[0..3]) |tip| {
        bone_line(c, sk.wrist, tip, bone);
        c.put(tip[0], tip[1], if (far) .purple else .snow);
    }
    c.put(sk.wrist[0], sk.wrist[1] - 1, if (far) .purple else .snow);
    if (far) return;
    for (0..2) |k| {
        const from = sk.tips[k];
        const to = sk.tips[k + 1];
        var u: f64 = 0.3;
        while (u <= 0.7) : (u += 0.08) {
            const x = vampire_sets.lerp(sk.wrist[0], vampire_sets.lerp(from[0], to[0], u), 0.55);
            const y = vampire_sets.lerp(sk.wrist[1], vampire_sets.lerp(from[1], to[1], u), 0.55);
            c.put(x, y, if ((t / 3 + k) % 4 != 0) .wine else .red);
        }
    }
    for (0..3) |k| {
        const age = (t + k * 5) % 12;
        const tip = sk.tips[k + 1];
        c.put(tip[0] + 1, tip[1] + 2 + float(age) * 1.2, if (age < 5) .purple else .navy);
    }
    if (pose.beat > 0.25 and pose.wrap <= 0) {
        const push = pose.beat;
        for (0..3) |k| {
            const tip = sk.tips[k];
            var s: f64 = -1;
            while (s <= 1) : (s += 0.5) c.put(
                tip[0] + s * 3,
                tip[1] + 4 + push * 3 + float(k) + @abs(s) * 1.5,
                if (k == 1) .navy else .purple,
            );
        }
        for (0..4) |k| c.put(
            shoulder[0] - 14 + float(k) * 7,
            gy - float((t + k) % 3),
            if (k % 2 == 0) .lime else .green,
        );
    }
}

fn bone_line(c: Canvas, from: [2]f64, to: [2]f64, color: palette.Color) void {
    var s: f64 = 0;
    while (s <= 1) : (s += 0.06) {
        c.put(vampire_sets.lerp(from[0], to[0], s), vampire_sets.lerp(from[1], to[1], s), color);
    }
}

const shard_count = 7;

/// the crescent's front `age` frames after the throw: fast out of the wings, slowing a little
fn shard_front(age: usize) f64 {
    return float(age) * 6.5 - float(age * age) * 0.06;
}

/// idea a, the fragmented crescent: a crescent of night thrown flat, broken into seven shards
/// with gaps between, each wobbling on its own and drifting apart as it flies; two afterimages
/// behind, purple and snow sparks shed; it passes through every crab; past 18 frames the shards
/// fly apart and blink out
fn shards(c: Canvas, from: [2]f64, age: usize, t: usize) void {
    const front = from[0] + shard_front(age);
    const apart = float(age) * 0.18;
    const r: f64 = 15;
    const center = [2]f64{ front - r, from[1] + 4 };
    for (0..3) |ghost_k| {
        const behind = float(ghost_k) * 5;
        if (ghost_k > 0 and age < ghost_k) continue;
        for (0..shard_count) |k| {
            const mid = (float(k) / float(shard_count - 1) - 0.5) * 2.1;
            const scatter = if (age > 18) float(age - 18) else 0;
            const wobble = (noise(k, t / 2) - 0.5) * apart;
            const drift_x = scatter * (1.5 + noise(k, 9) * 2);
            const drift_y = scatter * mid * 2.2 + scatter * scatter * 0.06;
            if (age > 18 and !Canvas.keep_at(float(k), float(t), 1 - scatter / 8)) continue;
            const thick = 2.6 - @abs(mid) * 0.7;
            var a = mid - 0.11;
            while (a <= mid + 0.11) : (a += 0.035) {
                const rr = r + wobble + @abs(mid) * apart;
                var d: f64 = -thick;
                while (d <= 0.5) : (d += 1) {
                    const x = center[0] + @cos(a) * (rr + d) - behind + drift_x;
                    const y = center[1] + @sin(a) * (rr + d) * 1.1 + drift_y;
                    if (ghost_k > 0) {
                        if (Canvas.keep_at(x, y, 0.4 - float(ghost_k) * 0.15)) c.put(x, y, .navy);
                        continue;
                    }
                    const edge = d > -0.5;
                    const lit: palette.Color = if (@abs(a - mid) < 0.05) .snow else .purple;
                    const body: palette.Color = if (d < -thick + 1) .navy else .ink;
                    c.put(x, y, if (edge) lit else body);
                }
            }
            if (ghost_k == 0) for (0..2) |m| {
                const life = (t + k * 2 + m * 3) % 6;
                const sx = center[0] + @cos(mid) * (r - 3) - float(life) * 2.5 + drift_x;
                const sy = center[1] + @sin(mid) * r * 1.1 + float(life) * 0.6 + drift_y;
                const fleck: palette.Color = if (life < 2) .snow else .purple;
                if (Canvas.keep_at(sx, sy, 1 - float(life) / 7)) c.put(sx, sy, fleck);
            };
        }
    }
}

const beam_count = 9;

/// beam `k`: the frame it fires, its crab and height
const Beam = struct { at: usize, crab: usize, height: f64 };

fn beam_of(k: usize) Beam {
    return .{
        .at = ladder_release + k * 4 / 3,
        .crab = (k * 2 + k / 3) % ladder_crabs.len,
        .height = 6 + noise(k, 41) * 9,
    };
}

/// idea b, single shadow beams: the wings hold open and fire a burst of nine thin beams of
/// night, one after the other from the forward wing's finger tips, each a single line: a snow
/// head racing out over two frames, one frame whole (a purple core over an ink shadow), then
/// it frays into rising motes; each lands on a crab in a small ink burst
fn beams(c: Canvas, sk: Skeleton, t: usize) void {
    for (0..beam_count) |k| {
        const b = beam_of(k);
        const age = vampire_sets.since(t, b.at) orelse continue;
        if (age > 6) continue;
        const from = sk.tips[k % 3];
        const to = [2]f64{ ladder_crabs[b.crab] - 6, gy - b.height };
        const reach = std.math.clamp(float(age + 1) / 2, 0, 1);
        const len = std.math.hypot(to[0] - from[0], to[1] - from[1]);
        const steps: usize = @intFromFloat(@round(len));
        for (0..steps + 1) |s| {
            const u = float(s) / float(@max(1, steps));
            if (u > reach) break;
            const x = vampire_sets.lerp(from[0], to[0], u);
            const y = vampire_sets.lerp(from[1], to[1], u);
            const head = reach < 1 and u > reach - 0.08;
            if (age < 3) {
                if (age == 2) c.put(x, y + 1, .ink);
                c.put(x, y, if (head) .snow else .purple);
            } else if (Canvas.keep_at(x + float(age), y, 0.8 - float(age - 3) * 0.25)) {
                c.put(x, y - float(age - 2) * 0.8, if (s % 3 == 0) .purple else .navy);
            }
        }
        if (age < 2) {
            form_fx.hoop(c, from[0], from[1], .purple);
            c.put(from[0], from[1], .snow);
        }
        if (age >= 2) ink_burst(c, to[0], to[1], age - 2, k + 50);
        if (age >= 2 and age < 4) vampire_sets.hit(c, to[0], to[1], age - 2, false);
    }
}

fn fissure_front(age: usize) f64 {
    return 58 + float(age) * 8;
}

/// idea c, the fissure: the wings beat down and the vampire's shadow cracks the ground, a jagged
/// crack racing out ahead of him; spikes of night burst up out of it one after another behind
/// its front, grow in two frames, stand, crumble into motes; under each crab a great spike
/// skewers it up
fn fissure(c: Canvas, age: usize) void {
    const front = @min(fissure_front(age), 214);
    const fade = 1 - std.math.clamp(float(age -| 18) / 10, 0, 1);
    var x: f64 = 52;
    while (x < front) : (x += 1) {
        const seed: usize = @intFromFloat(x);
        const jag = (noise(seed / 3, 61) - 0.5) * 2;
        if (!Canvas.keep_at(x, gy + 1, fade + 0.2)) continue;
        c.put(x, gy + 1 + jag, .ink);
        if (seed % 4 == 0) c.put(x, gy + 2 + jag, .navy);
        if (front - x < 4) c.put(x, gy + jag, .purple);
    }
    var k: usize = 0;
    while (k < 26) : (k += 1) {
        const sx = 60 + float(k) * 6 + noise(k, 62) * 3;
        if (sx > front) break;
        var born: usize = 0;
        while (fissure_front(born) < sx) born += 1;
        const life = age - born;
        if (life > 10) continue;
        const great = for (ladder_crabs) |mx| {
            if (@abs(sx - (mx - 2)) < 3.5) break true;
        } else false;
        const tall_max: f64 = if (great) 18 else 6 + noise(k, 63) * 6;
        const grow = std.math.clamp(float(life + 1) / 2, 0, 1);
        const crumble = if (life > 5) float(life - 5) / 5 else 0;
        spike(c, sx, tall_max * grow, 1.5 + tall_max * 0.12, crumble, k);
    }
}

/// a spike of night out of the ground: a narrow ink triangle, purple lit on its left, a snow
/// tip; `crumble` (0..1) breaks it into falling motes
fn spike(c: Canvas, x: f64, tall: f64, half: f64, crumble: f64, seed: usize) void {
    if (tall < 1) return;
    var y: f64 = 0;
    while (y < tall) : (y += 1) {
        const wide = half * (1 - y / tall);
        var dx = -@ceil(wide);
        while (dx <= @ceil(wide)) : (dx += 1) {
            if (@abs(dx) > wide + 0.3) continue;
            const px = x + dx;
            const py = gy - y;
            if (crumble > 0 and !Canvas.keep_at(px, py, 1 - crumble)) {
                if (Canvas.keep_at(px, py, 0.2)) c.put(px + crumble * 2, py + crumble * 6, .navy);
                continue;
            }
            c.put(px, py, if (dx < 0) .purple else .ink);
        }
    }
    if (crumble < 0.4) c.put(x, gy - tall, .snow);
    if (seed % 2 == 0 and crumble < 0.2) c.put(x - 1, gy - tall + 2, .pink);
}

fn ladder_strip(env: Env, comptime kind: Shot) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "wingshot");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 44;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(51);
        const frame = ladder_keys[t];
        var pose = ladder_wings(t);
        if (kind == .beams and t >= ladder_release and t < ladder_release + 12) {
            pose = .{ .open = 1, .beat = -0.2 + @sin(float(t) * 1.3) * 0.15 };
        }
        const neck = cast.vampire.mark("neck", frame, cx, gy);
        const shoulder = [2]f64{ neck.x - 1, neck.y + 3 };
        const hand_mark = cast.vampire.mark("hand", frame, cx, gy);
        heavy_charge(c.*, cx, .{ hand_mark.x, hand_mark.y }, t, stage_full + 1);
        wing(c.*, shoulder, pose, t, true);

        for (ladder_crabs, 0..) |mx, k| {
            const struck = ladder_struck(kind, k, t);
            const skewer: f64 = if (kind == .fissure) if (struck) |a| (if (a < 6)
                @sin(float(a) / 6 * std.math.pi) * 7
            else
                0) else 0 else 0;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx,
                .gy = gy,
                .lift = skewer,
                .hurt = if (struck) |a| (if (a < 8) a / 3 else null) else null,
                .flash = struck == 0 and kind != .beams,
                .dark = if (struck != null) 0.25 else 0,
            });
            if (struck) |a| {
                if (a < 12) vampire_sets.spray(
                    c.*,
                    mx - 3,
                    gy - 9 - skewer,
                    gy,
                    a,
                    23 + k,
                    7,
                    -1.4,
                    1.7,
                );
                if (kind == .shards and a < 9) ink_burst(c.*, mx - 2, gy - 8, a, k + 13);
                if (kind != .beams and a < 3) vampire_sets.hit(c.*, mx - 4, gy - 10, a, true);
            }
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        wing(c.*, shoulder, pose, t, false);
        if (t >= wings_from) vampire_sets.eyes_flare(
            c.*,
            cast.vampire.mark("face", frame, cx, gy),
            t,
        );
        if (vampire_sets.since(t, stage_full)) |a| if (a < 4) {
            form_fx.loop(
                c.*,
                shoulder[0],
                shoulder[1] - 4,
                6 + float(a) * 5,
                4 + float(a) * 3,
                if (a < 2) .snow else .purple,
                if (a < 2) 0 else 3,
                0,
            );
        };

        const age = vampire_sets.since(t, ladder_release) orelse continue;
        switch (kind) {
            .shards => if (age >= 3) shards(c.*, .{ shoulder[0] + 12, shoulder[1] }, age - 3, t),
            .beams => beams(c.*, wing_skeleton(shoulder, pose, true), t),
            .fissure => {
                if (age >= 4) fissure(c.*, age - 4);
                if (age >= 4 and age < 10) vampire_sets.dust(c.*, cx, gy, age - 4, 16);
            },
        }
    }
    return out;
}

/// the frames since projectile `kind` struck crab `k`, or null
fn ladder_struck(kind: Shot, k: usize, t: usize) ?usize {
    const age = vampire_sets.since(t, ladder_release) orelse return null;
    const mx = ladder_crabs[k];
    switch (kind) {
        .shards => {
            if (age < 3) return null;
            var at: usize = 0;
            while (at <= age - 3) : (at += 1) {
                if (60 + shard_front(at) >= mx - 8) return age - 3 - at;
            }
            return null;
        },
        .beams => {
            var last: ?usize = null;
            for (0..beam_count) |q| {
                const b = beam_of(q);
                if (b.crab != k) continue;
                if (vampire_sets.since(t, b.at + 2)) |a| last = if (last) |l| @min(l, a) else a;
            }
            return last;
        },
        .fissure => {
            if (age < 4) return null;
            var at: usize = 0;
            while (at <= age - 4) : (at += 1) if (fissure_front(at) >= mx - 2) {
                return age - 4 - at;
            };
            return null;
        },
    }
}

fn ladder_shards(env: Env) ![]Canvas {
    return ladder_strip(env, .shards);
}

fn ladder_beams(env: Env) ![]Canvas {
    return ladder_strip(env, .beams);
}

fn ladder_fissure(env: Env) ![]Canvas {
    return ladder_strip(env, .fissure);
}

/// the shadow beast (level 3, round 5: "a shadow beast, not a cute dragon ... that crawls out of
/// the hole"): a hulking torso with a hunched hump of shoulders and spines, a low horned head
/// with three red eyes, two long arms with clawed hands; everything below the ground is cut, so
/// it climbs out of its hole as `rise` (0 under .. 1 out to the waist) grows; hands are placed
/// on the ground on their own (relative to the hole's middle), the elbows bend up as it hauls
const Beast = struct {
    rise: f64,
    jaw: f64,
    hunch: f64,
    near_hand: [2]f64,
    far_hand: [2]f64,

    fn sink(b: Beast) f64 {
        return (1 - b.rise) * 46;
    }

    fn shoulder(b: Beast, far: bool) [2]f64 {
        const x: f64 = if (far) 1 else 5;
        const y: f64 = if (far) -30 else -28;
        return .{ x + b.hunch * 4, y + b.sink() };
    }

    fn head(b: Beast) [2]f64 {
        return .{ 15 + b.hunch * 6, -31 + b.sink() + b.hunch * 4 };
    }

    fn elbow(b: Beast, far: bool) [2]f64 {
        const s = b.shoulder(far);
        const hand = if (far) b.far_hand else b.near_hand;
        const mid = [2]f64{ (s[0] + hand[0]) / 2, (s[1] + hand[1]) / 2 };
        const len = @max(0.001, std.math.hypot(hand[0] - s[0], hand[1] - s[1]));
        const bend = @max(2, (40 - len) * 0.45);
        var px = -(hand[1] - s[1]) / len;
        var py = (hand[0] - s[0]) / len;
        if (py > 0) {
            px = -px;
            py = -py;
        }
        return .{ mid[0] + px * bend, mid[1] + py * bend };
    }

    fn arm_in(b: Beast, dx: f64, dy: f64, far: bool) bool {
        if (dy > 1) return false;
        const s = b.shoulder(far);
        const e = b.elbow(far);
        const hand = if (far) b.far_hand else b.near_hand;
        return capsule(dx, dy, s, e, 3.6) or capsule(dx, dy, e, hand, 2.6) or
            ellipse(dx, dy, hand[0], hand[1] - 1, 3.6, 2.6);
    }

    /// the body without the arms: a torso leaning forward from the hole, a hump of shoulders
    /// with four spines raking back, a neck reaching forward and down to a low horned head
    fn body_in(b: Beast, dx: f64, dy: f64) bool {
        if (dy > 1) return false;
        const sink_y = b.sink();
        const lean = b.hunch * 3;
        if (capsule(dx, dy, .{ -3, 2 + sink_y }, .{ 3 + lean, -20 + sink_y }, 8.5)) return true;
        if (ellipse(dx, dy, 1 + lean, -25 + sink_y, 10, 6.5)) return true;
        for (0..4) |k| {
            const sx = -7 + float(k) * 4 + lean;
            const rise_k = 3 - @abs(float(k) - 1.2) * 1.2;
            const base_y = -29 + sink_y;
            if (triangle(
                .{ dx, dy },
                .{ sx - 1.8, base_y + 2 },
                .{ sx + 1.8, base_y + 2 },
                .{ sx - 4, base_y - 3 - rise_k },
            )) return true;
        }
        const hd = b.head();
        if (capsule(dx, dy, .{ 6 + lean, -24 + sink_y }, hd, 4)) return true;
        if (ellipse(dx, dy, hd[0], hd[1], 5.5, 4.5)) return true;
        if (capsule(dx, dy, .{ hd[0] + 3, hd[1] + 1 }, .{ hd[0] + 9, hd[1] + 2 }, 2.4)) return true;
        if (capsule(
            dx,
            dy,
            .{ hd[0] + 2, hd[1] + 4 },
            .{ hd[0] + 8, hd[1] + 4 + b.jaw * 5 },
            1.6,
        )) return true;
        if (capsule(dx, dy, .{ hd[0] - 2, hd[1] - 3 }, .{ hd[0] - 8, hd[1] - 8 }, 1.3)) return true;
        return capsule(dx, dy, .{ hd[0] + 1, hd[1] - 4 }, .{ hd[0] - 3, hd[1] - 10 }, 1.1);
    }
};

const BeastPart = struct {
    beast: Beast,
    part: enum { far_arm, body, near_arm },

    fn in(p: BeastPart, dx: f64, dy: f64) bool {
        return switch (p.part) {
            .far_arm => p.beast.arm_in(dx, dy, true),
            .body => p.beast.body_in(dx, dy),
            .near_arm => p.beast.arm_in(dx, dy, false),
        };
    }
};

/// the beast drawn over its hole (x, the ground) in three passes, the far arm, the body, the
/// near arm, so each limb keeps its rim; the vampire faint inside its chest, three red eyes
/// (snow while it roars), snow fangs and claws, night peeling off its back, smoke where it
/// leaves the hole
fn shadow_beast(c: Canvas, rig: Rig, x: f64, b: Beast, t: usize, keep: f64, roar: bool) void {
    const ground = gy + 1;
    const reach = [4]f64{ -36, -64, 50, 1 };
    fill_shape(c, x, ground, reach, BeastPart{ .beast = b, .part = .far_arm }, 0.08, keep);
    fill_shape(c, x, ground, reach, BeastPart{ .beast = b, .part = .body }, 0.16, keep);
    if (b.rise > 0.6 and keep > 0.5) {
        const inside_gy = ground - 3 + b.sink();
        vampire_sets.body_above(c, rig, 1, x + 1, inside_gy, ground, .navy, false);
        const face = rig.mark("face", 1, x + 1, inside_gy);
        c.put(face.x + 1, face.y, .red);
    }
    fill_shape(c, x, ground, reach, BeastPart{ .beast = b, .part = .near_arm }, 0.2, keep);
    if (keep < 0.3) return;
    const hd = b.head();
    if (hd[1] < 0) {
        for (0..3) |k| {
            const ex = x + hd[0] + float(k) * 2;
            const ey = ground + hd[1] - 1 - float(k % 2);
            c.put(ex, ey, if (roar) .snow else .red);
            if (k == 1) c.put(ex, ey - 1, .pink);
        }
        var fx: f64 = 4;
        while (fx <= 10) : (fx += 2) {
            c.put(x + fx + hd[0], ground + hd[1] + 3, .snow);
            c.put(x + fx + hd[0] - 1, ground + hd[1] + 4 + b.jaw * 4, .snow);
        }
    }
    for ([2][2]f64{ b.near_hand, b.far_hand }, 0..) |hand, side| {
        if (hand[1] > 1) continue;
        for (0..3) |k| {
            const cx = x + hand[0] + 2 + float(k) * 1.5;
            c.put(cx, ground + hand[1] - 2 + float(k), if (side == 0) .snow else .sky);
            c.put(cx + 1, ground + hand[1] - 1 + float(k), if (side == 0) .snow else .sky);
        }
    }
    if (b.rise > 0.1) for (0..12) |k| {
        const age = (t + k * 3) % 12;
        const bx = x - 12 + noise(k, (t + k * 3) / 12) * 22;
        const by = ground - 32 + b.sink() - float(age) * 1.5;
        if (by > ground) continue;
        if (!Canvas.keep_at(bx, by, (1 - float(age) / 12) * keep + 0.1)) continue;
        c.put(bx, by, if (age < 4) .purple else .navy);
    };
    vampire_sets.murk(c, x, ground - 2, 13, 3.5, 0.6 * keep, float(t) * 0.4);
}

/// the hole's near rim over the beast's waist: a purple lit arc, ink under it
fn rim_front(c: Canvas, x: f64, rx: f64) void {
    if (rx < 2) return;
    const ry = @max(1.5, rx * 0.3);
    var a: f64 = 0.15;
    while (a < std.math.pi - 0.15) : (a += 0.06) {
        c.put(x + @cos(a) * rx, gy + 1 + @sin(a) * ry, .purple);
        c.put(x + @cos(a) * rx, gy + 2 + @sin(a) * ry, .ink);
    }
}

/// a rig frame drawn head down (the dive into the hole), cut where it passes the ground
fn put_inverted(c: Canvas, rig: Rig, frame: usize, cx: f64, top: f64, cut: f64) void {
    const rows = rig.frames[frame];
    const ox = @round(cx - rig.spec.center);
    const h_rows = rows.len;
    for (rows, 0..) |row, j| for (row, 0..) |g, i| {
        if (g == @backingInt(palette.Color.clear) or g == art.Grid.hole) continue;
        const y = top + float(h_rows - 1 - j) - (float(h_rows) - rig.spec.ground);
        if (y >= cut) continue;
        c.put_raw(ox + float(i), y, g);
    };
}

const abyss_frames = 150;
const abyss_wrap = 27;
const abyss_rise = 41;
const abyss_flip = 45;
const abyss_under = 52;
const abyss_slide = 55;
const abyss_widen = 66;
const abyss_claw = 72;
const abyss_haul = 81;
const abyss_roar = 96;
const abyss_raise = 104;
const abyss_slam = 110;
const abyss_sink = 122;
const abyss_back = 132;
const abyss_crabs = [_]f64{ 128, 154, 182 };
const beast_x: f64 = 86;

fn abyss_focus(t: usize) f64 {
    if (t < 30) return 0;
    if (t < 46) return vampire_sets.ease_in(float(t - 30) / 16);
    if (t < abyss_back) return 1;
    return 1 - std.math.clamp(float(t - abyss_back) / 14, 0, 1);
}

/// where the hole is: under the vampire, sliding under the ground toward the crabs, then still
fn hole_x(t: usize) f64 {
    if (t < abyss_slide) return 44;
    const u = vampire_sets.ease_out(float(t - abyss_slide) / float(abyss_widen - abyss_slide));
    return vampire_sets.lerp(44, beast_x, u);
}

fn hole_rx(t: usize) f64 {
    if (t < abyss_slide) return vampire_sets.ease_out(float(t -| abyss_wrap) / 14) * 16;
    if (t < abyss_widen) return vampire_sets.lerp(16, 6, float(t - abyss_slide) / 4);
    if (t < abyss_sink) {
        return vampire_sets.lerp(6, 20, vampire_sets.ease_out(float(t - abyss_widen) / 6));
    }
    return 20 * (1 - vampire_sets.ease_in(float(t - abyss_sink) / 20));
}

/// the beast at frame t: its hands clawing up out of the hole onto the rim, the haul (a heave,
/// a dip, the rest), the roar, the arms raised, the slam onto the crabs, the sink
fn beast_at(t: usize) Beast {
    const claw_u = std.math.clamp(float(t -| abyss_claw) / 5, 0, 1);
    const far_u = std.math.clamp(float(t -| (abyss_claw + 2)) / 5, 0, 1);
    var b = Beast{
        .rise = 0,
        .jaw = 0.2,
        .hunch = 1,
        .near_hand = .{ 19, vampire_sets.lerp(14, 0, vampire_sets.ease_out(claw_u)) },
        .far_hand = .{ 10, vampire_sets.lerp(14, -1, vampire_sets.ease_out(far_u)) },
    };
    if (t >= abyss_haul) {
        const a = float(t - abyss_haul);
        b.rise = switch (t - abyss_haul) {
            0...4 => vampire_sets.ease_out(a / 5) * 0.42,
            5...7 => 0.42 - @sin((a - 5) / 3 * std.math.pi) * 0.05,
            else => vampire_sets.lerp(0.42, 0.86, vampire_sets.ease_out((a - 8) / 6)),
        };
        b.hunch = vampire_sets.lerp(1, 0.35, a / 14);
    }
    if (t >= abyss_roar) b.jaw = if (t < abyss_raise) 1 else 0.5;
    if (t >= abyss_raise) {
        const u = vampire_sets.ease_out(float(t - abyss_raise) / 5);
        b.rise = vampire_sets.lerp(0.86, 0.95, u);
        b.hunch = vampire_sets.lerp(0.35, 0, u);
        b.near_hand = .{ vampire_sets.lerp(19, 8, u), vampire_sets.lerp(0, -50, u) };
        b.far_hand = .{ vampire_sets.lerp(10, 1, u), vampire_sets.lerp(-1, -47, u) };
    }
    if (t >= abyss_slam) {
        const u = vampire_sets.ease_in(float(t - abyss_slam) / 2);
        b.hunch = vampire_sets.lerp(0, 1.2, u);
        b.jaw = 0.9;
        b.near_hand = .{ vampire_sets.lerp(8, 40, u), vampire_sets.lerp(-50, 0, u) };
        b.far_hand = .{ vampire_sets.lerp(1, 33, u), vampire_sets.lerp(-47, -1, u) };
    }
    if (t >= abyss_sink) {
        const u = vampire_sets.ease_in(float(t - abyss_sink) / 10);
        b.rise = vampire_sets.lerp(0.95, 0, u);
        b.jaw = 0.2;
        b.near_hand[1] = vampire_sets.lerp(0, 12, std.math.clamp(u * 1.5 - 0.5, 0, 1));
        b.far_hand[1] = vampire_sets.lerp(-1, 12, std.math.clamp(u * 1.5 - 0.5, 0, 1));
    }
    return b;
}

/// the shadow's heavy held to full (level 3): the wings open and flap (stage 1), held on they
/// wrap the body as a hole of night eats the grass under it and the dark focus closes in; he
/// rises, turns head down and dives in (no hitbox); the hole slides under the ground toward the
/// crabs with his eyes in it, widens, two clawed hands grip its rim and a shadow beast hauls
/// itself out (him inside its chest), roars, raises both arms and slams them on the crabs, then
/// sinks back; he climbs out of the closing hole
fn abyss(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "wingshot");
    const out = try env.arena.alloc(Canvas, abyss_frames);
    const cx: f64 = 44;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(52);
        const frame: usize = switch (t) {
            0...2 => 0,
            3...6 => 1,
            7...14 => 2,
            else => 3,
        };
        var pose = ladder_wings(@min(t, ladder_release - 1));
        if (t >= abyss_wrap) pose.wrap = vampire_sets.ease_out(float(t - abyss_wrap) / 10);
        const rising = t >= abyss_rise and t < abyss_flip;
        const lift: f64 = if (rising) vampire_sets.ease_out(float(t - abyss_rise) / 4) * 8 else 0;
        const neck = cast.vampire.mark("neck", frame, cx, gy - lift);
        const shoulder = [2]f64{ neck.x - 1, neck.y + 3 };
        const hx = hole_x(t);
        const rx = hole_rx(t);
        hungry_pool(c.*, hx, rx, t);
        if (t >= abyss_slide and t < abyss_widen + 10) {
            const fade = 1 - float(t -| abyss_widen) / 10;
            if (fade > 0.3) streak(c.*, cx, hx, t);
        }
        if (t < abyss_wrap + 2) heavy_charge(c.*, cx, .{ shoulder[0], shoulder[1] }, t, abyss_wrap);
        if (t >= abyss_widen and t < abyss_claw + 4) {
            const rumble = float(t - abyss_widen) / float(abyss_claw + 4 - abyss_widen);
            for (0..5) |k| {
                const a = float(k) * 1.3 + 0.3;
                const len = rumble * (6 + float(k) * 2);
                var d: f64 = rx;
                while (d < rx + len) : (d += 1) c.put(
                    hx + @cos(a) * d * 1.3,
                    gy + 1 + @sin(a) * d * 0.25,
                    .ink,
                );
            }
        }

        // the crabs: they lose him while he is under, tremble at the roar, are slammed
        const slammed = vampire_sets.since(t, abyss_slam + 2);
        for (abyss_crabs, 0..) |mx, k| {
            var x = mx;
            var up: f64 = 0;
            if (slammed) |a| if (k != 0) {
                const u = std.math.clamp(float(a) / 12, 0, 1);
                x += vampire_sets.ease_out(u) * (14 + float(k) * 6);
                up = @sin(u * std.math.pi) * (10 + float(k) * 4);
            };
            const lost = t >= abyss_under + 4 and t < abyss_roar;
            const tremble: f64 = if (t >= abyss_roar and t < abyss_slam and t % 2 == 0) 1 else 0;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = x + tremble,
                .gy = gy,
                .lift = up,
                .flip = !(lost and (t / 6 + k) % 2 == 0),
                .hurt = if (slammed) |a| (if (a < 16) @min(2, a / 3) else null) else null,
                .flash = slammed == 0,
                .dark = if (slammed != null) 0.4 else 0,
            });
            if (lost and (t / 4) % 2 == 0) for (0..3) |q| c.put(
                mx - 3 + float(q) * 3,
                gy - 22,
                .sky,
            );
        }

        vampire_sets.focus(c.*, focus_center(t), focus_clear(t), abyss_focus(t), .night, t);

        // the vampire: winged, wrapped, risen, head down into the hole, his eyes in it as it
        // slides, then out of the closing hole at the end
        if (t < abyss_flip) {
            wing(c.*, shoulder, pose, t, true);
            vampire_sets.fx_shadow(c.*, cx, gy, 6);
            try cast.vampire.put(env.arena, c.*, frame, cx, gy - lift, .{});
            if (pose.wrap > 0.3) {
                const shut = (pose.wrap - 0.3) / 0.7;
                try cast.vampire.put(env.arena, c.*, frame, cx, gy - lift, .{
                    .keep = shut * 0.85,
                    .recolor = .ink,
                });
            }
            wing(c.*, shoulder, pose, t, false);
            vampire_sets.eyes_flare(c.*, cast.vampire.mark("face", frame, cx, gy - lift), t);
        } else if (t < abyss_under) {
            const u = vampire_sets.ease_in(float(t - abyss_flip) / float(abyss_under - abyss_flip));
            const top = vampire_sets.lerp(gy - 40, gy + 30, u);
            put_inverted(c.*, cast.vampire, 3, cx, top, gy + 1);
            for (0..5) |k| c.put(cx - 4 + float(k) * 2, top - 32 - float(k % 2) * 3, .navy);
        } else if (t < abyss_claw) {
            c.put(hx - 1, gy, .red);
            c.put(hx + 2, gy, .red);
            if (t % 5 < 2) c.put(hx + 2, gy - 1, .pink);
        }
        if (vampire_sets.since(t, abyss_under)) |a| if (a < 10) {
            ink_burst(c.*, cx, gy - 2, a, 3);
            ink_burst(c.*, cx + 5, gy - 4, a -| 1, 4);
            form_fx.loop(c.*, cx, gy + 1, 6 + float(a) * 3, 1.5 + float(a) * 0.8, .purple, 3, 0);
        };

        // the beast
        if (t >= abyss_claw and t < abyss_back) {
            const b = beast_at(t);
            const fade = if (t >= abyss_sink) 1 - float(t - abyss_sink) / 12 else 1;
            const roar = t >= abyss_roar and t < abyss_raise;
            shadow_beast(c.*, cast.vampire, beast_x, b, t, fade, roar);
            rim_front(c.*, beast_x, rx);
            if (roar) for (0..3) |k| {
                const r = float(t - abyss_roar) * 4 + float(k) * 5;
                const hd = b.head();
                const mouth = [2]f64{ beast_x + hd[0] + 10, gy + 1 + hd[1] + 3 };
                var s: f64 = -0.7;
                while (s <= 0.7) : (s += 0.14) c.put(
                    mouth[0] + @cos(s) * r,
                    mouth[1] + @sin(s) * r * 0.8,
                    if (k == 0) .snow else .sky,
                );
            };
        }
        for ([2]usize{ abyss_claw + 4, abyss_claw + 6 }, 0..) |at, side| {
            const a = vampire_sets.since(t, at) orelse continue;
            if (a > 9) continue;
            const hand_x = beast_x + (if (side == 0) @as(f64, 21) else 12);
            vampire_sets.dust(c.*, hand_x, gy, a, 7);
            if (a < 3) for (0..4) |k| c.put(hand_x - 3 + float(k) * 2, gy - 1 - float(a), .ink);
        }

        // the slam: the flash, the shock ring, cracks, the crabs crushed and thrown
        if (slammed) |a| {
            const at_x = beast_x + 40;
            if (a < 7) form_fx.loop(
                c.*,
                at_x,
                gy + 1,
                8 + float(a) * 9,
                2 + float(a) * 2,
                if (a < 2) .snow else .purple,
                if (a < 2) 0 else 2,
                0,
            );
            if (a < 3) form_fx.star(c.*, at_x, gy - 6, 16, 8, &.{ .snow, .peach, .purple });
            if (a < 30) for (0..7) |k| {
                const ang = std.math.pi * (float(k) / 6) + (noise(k, 5) - 0.5) * 0.4;
                const len = @min(float(a) * 3, 10 + noise(k, 6) * 12);
                var d: f64 = 5;
                while (d < 5 + len) : (d += 1) c.put(
                    at_x + @cos(ang) * d * 1.4,
                    gy + 1 + @sin(ang) * d * 0.25,
                    .ink,
                );
            };
            if (a < 12) {
                ink_burst(c.*, at_x - 6, gy - 4, a, 21);
                ink_burst(c.*, at_x + 10, gy - 4, a, 22);
                vampire_sets.dust(c.*, at_x, gy, a, 24);
            }
            for (abyss_crabs, 0..) |mx, k| if (a < 16) {
                vampire_sets.spray(c.*, mx, gy - 10, gy, a, 41 + k, 10, -1.6 + float(k) * 0.4, 2.2);
                if (a < 3) vampire_sets.hit(c.*, mx, gy - 10, a, true);
            };
            if (vampire_sets.since(a, 3)) |r| vampire_sets.claws(
                c.*,
                .{ at_x - 8, gy - 16 },
                .{ at_x + 8, gy + 1 },
                -3,
                r,
                4,
                3,
                vampire_sets.night_ramp,
            );
        }

        // back: he climbs out of the closing hole where the beast sank
        if (vampire_sets.since(t, abyss_sink + 6)) |a| {
            const climb = vampire_sets.ease_out(float(a) / 10);
            const frame_back: usize = if (a < 16) 8 else 9;
            const stand_gy = gy + (1 - climb) * 26;
            vampire_sets.fx_shadow(c.*, beast_x, gy, 2 + 4 * climb);
            vampire_sets.body_above(
                c.*,
                cast.vampire,
                frame_back,
                beast_x,
                stand_gy,
                gy + 1,
                null,
                false,
            );
            if (a < 6) ink_burst(c.*, beast_x, gy - 3, a, 33);
            if (a < 26) vampire_sets.eyes_flare(
                c.*,
                cast.vampire.mark("face", frame_back, beast_x, stand_gy),
                t,
            );
        }
    }
    return out;
}

/// the dark focus follows him, the sliding hole, the beast's chest, then him again
fn focus_center(t: usize) [2]f64 {
    if (t < abyss_under) return .{ 44, gy - 14 };
    if (t < abyss_claw) return .{ hole_x(t), gy - 8 };
    return .{ beast_x + 16, gy - 20 };
}

/// the clear ring: round him, wide enough for the beast and the crabs it slams
fn focus_clear(t: usize) f64 {
    if (t < abyss_claw) return vampire_sets.focus_pad;
    return vampire_sets.lerp(vampire_sets.focus_pad, 44, float(t - abyss_claw) / 8);
}

const w = vampire_sets.side_w;
const h = vampire_sets.side_h;
const n = vampire_sets.frames;

pub const strips = [_]FormStrip{
    .{ .name = "set_jaws", .frames = n, .make = jaws, .w = w, .h = h },
    .{ .name = "set_jaws_hold", .frames = n, .make = jaws_hold, .w = w, .h = h },
    .{ .name = "set_ladder_shards", .frames = n, .make = ladder_shards, .w = w, .h = h },
    .{ .name = "set_ladder_beams", .frames = n, .make = ladder_beams, .w = w, .h = h },
    .{ .name = "set_ladder_fissure", .frames = n, .make = ladder_fissure, .w = w, .h = h },
    .{ .name = "set_abyss", .frames = abyss_frames, .make = abyss, .w = w, .h = h },
};
