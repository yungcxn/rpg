//! set d, the shadow: jaws (light), the heavy ladder: wings, their projectile, the abyss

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

/// a long arm of shadow from `from` (on the ground) out to its claw at `to`: an ink band
/// tapering, writhing, three snow tipped claws at the end, flecks off it
fn shade_arm(c: Canvas, from: [2]f64, to: [2]f64, t: usize, seed: usize) void {
    const len = std.math.hypot(to[0] - from[0], to[1] - from[1]);
    const steps: usize = @intFromFloat(@round(len * 1.5) + 2);
    for (0..steps + 1) |s| {
        const u = float(s) / float(steps);
        const writhe = @sin(u * 8 - float(t) * 0.9 + float(seed)) * 1.5 * u;
        const x = vampire_sets.lerp(from[0], to[0], u);
        const y = vampire_sets.lerp(from[1], to[1], u) + writhe;
        const thick: f64 = if (u < 0.6) 2 else 1;
        c.put(x, y, .ink);
        if (thick > 1) c.put(x, y + 1, .navy);
        c.put(x, y - 1, if (s % 5 == 0) .purple else .navy);
    }
    const dir = std.math.atan2(to[1] - from[1], to[0] - from[0]);
    for (0..3) |k| {
        const a = dir + (float(k) - 1) * 0.5;
        for (1..5) |d| {
            const tip = d == 4;
            c.put(
                to[0] + @cos(a) * float(d),
                to[1] + @sin(a) * float(d) - float(d) * 0.3,
                if (tip) .snow else .ink,
            );
        }
    }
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

// round 5 (the user 2026-12-20, round 4 verdict): the shadow's heavy is one charge ladder: the
// wings open at the hold's start; let go there (levels 1 and 2) and the wings throw the shadow
// projectile; held to full at level 3 the vampire dives head first into a hole of night and
// leaps out of it as a great beast, himself inside its shape; three wing and projectile ideas
// (the old wings and crescent bat were "way too boring"): a rending wings and a volley of
// quills; b wings of smoke with moth eyes folding into a howling maw; c crescent wings of
// night sky sweeping a tide along the ground with hands reaching out of it
const Wings = enum { rend, smoke, crescent };

const ladder_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 1, 4 }, .{ 2, 8 }, .{ 3, 12 }, .{ 4, 2 }, .{ 5, 4 }, .{ 6, 8 }, .{ 7, 6 },
    .{ 8, 6 }, .{ 9, 3 },
});
const wings_from = 7;
const stage_full = 24;
const ladder_release = 27;
const ladder_crabs = [_]f64{ 118, 150, 178 };

/// how far the wings are open (0 folded .. 1 spread) and beaten (-1 up .. 1 down, forward)
const WingPose = struct { open: f64, beat: f64, wrap: f64 = 0 };

fn ladder_wings(t: usize) WingPose {
    if (t < wings_from) return .{ .open = 0, .beat = 0 };
    if (t < ladder_release) {
        const open = vampire_sets.ease_out(float(t - wings_from) / 12);
        return .{ .open = open, .beat = -0.4 * open + @sin(float(t) * 0.5) * 0.08 };
    }
    const after = float(t - ladder_release);
    if (after < 6) return .{ .open = 1, .beat = vampire_sets.ease_out(after / 2) };
    const fold = std.math.clamp((after - 6) / 18, 0, 1);
    return .{ .open = 1 - fold, .beat = 1 - fold * 1.3 };
}

/// a bat wing's skeleton from the shoulder: the wrist, three finger tips fanned up and back,
/// the root at the flank; `far` the other wing peeking up past the head
const Skeleton = struct { shoulder: [2]f64, wrist: [2]f64, tips: [4][2]f64 };

fn wing_skeleton(shoulder: [2]f64, pose: WingPose, far: bool) Skeleton {
    const o = pose.open;
    const b = pose.beat;
    const lean: f64 = if (far) 7 else 0;
    const wrist = [2]f64{
        shoulder[0] - 3 - 5 * o + b * 8 + lean * 0.4,
        shoulder[1] - 6 - 9 * o + b * 12,
    };
    var sk = Skeleton{ .shoulder = shoulder, .wrist = wrist, .tips = .{
        .{ wrist[0] + (2 + lean) * o + b * 6, wrist[1] - 12 * o + b * 8 },
        .{ wrist[0] + (-14 + lean) * o + b * 8, wrist[1] - 8 * o + b * 10 },
        .{ wrist[0] + (-20 + lean * 0.5) * o + b * 6, wrist[1] + 5 * o + b * 8 },
        .{ shoulder[0] - 6 + lean * 0.3, shoulder[1] + 10 },
    } };
    if (pose.wrap > 0) {
        const goal = [2]f64{ shoulder[0] + 7, shoulder[1] + 4 };
        sk.wrist = .{
            vampire_sets.lerp(sk.wrist[0], goal[0], pose.wrap),
            vampire_sets.lerp(sk.wrist[1], goal[1] - 6, pose.wrap),
        };
        for (&sk.tips, 0..) |*tip, k| {
            const to = [2]f64{ goal[0] + 1, goal[1] - 4 + float(k) * 5 };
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

/// idea a: bat wings of night on a finger skeleton: the bones lit purple, snow at the knuckles
/// and tips, the scalloped edges dripping, red veins pulsing in the near wing
fn rend_wing(c: Canvas, shoulder: [2]f64, pose: WingPose, t: usize, far: bool) void {
    if (pose.open <= 0.02 and pose.wrap <= 0) return;
    const sk = wing_skeleton(shoulder, pose, far);
    fill_shape(c, shoulder[0], shoulder[1], .{ -40, -44, 30, 20 }, Membrane{ .sk = sk }, 0.06, 1);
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
}

fn bone_line(c: Canvas, from: [2]f64, to: [2]f64, color: palette.Color) void {
    var s: f64 = 0;
    while (s <= 1) : (s += 0.06) {
        c.put(vampire_sets.lerp(from[0], to[0], s), vampire_sets.lerp(from[1], to[1], s), color);
    }
}

/// idea b: wings of smoke billowing out of the shoulders, a moth's eye of red in each, wisps
/// curling off the top
fn smoke_wing(c: Canvas, shoulder: [2]f64, pose: WingPose, t: usize, far: bool) void {
    if (pose.open <= 0.02) return;
    const at = shoulder;
    const sk = wing_skeleton(shoulder, pose, far);
    const tips = sk.tips;
    const m = Membrane{ .sk = sk };
    var py = @floor(at[1] - 40);
    while (py <= at[1] + 24) : (py += 1) {
        var px = @floor(at[0] - 44);
        while (px <= at[0] + 24) : (px += 1) {
            if (!m.in(px - at[0], py - at[1])) continue;
            const drift = @sin(py * 0.5 + float(t) * 0.3) * 0.25;
            if (!Canvas.keep_at(
                px + float(t / 2),
                py,
                (if (far) @as(f64, 0.45) else 0.7) + drift,
            )) continue;
            const edge = !m.in(px - at[0], py - 2 - at[1]);
            const smoke: palette.Color = if (Canvas.keep_at(px, py, 0.4)) .navy else .ink;
            c.put(px, py, if (edge) .purple else smoke);
        }
    }
    for (tips, 0..) |tip, k| vampire_sets.murk(
        c,
        tip[0],
        tip[1],
        3,
        2.5,
        0.8,
        float(t) * 0.3 + float(k) * 3,
    );
    if (far) return;
    const eye = [2]f64{
        (tips[0][0] + tips[1][0]) / 2 * 0.7 + at[0] * 0.3,
        (tips[0][1] + tips[1][1]) / 2 * 0.7 + at[1] * 0.3,
    };
    if (pose.open > 0.5) {
        form_fx.hoop(c, eye[0], eye[1], .wine);
        c.put(eye[0], eye[1], .red);
        c.put(eye[0] + 1, eye[1], .red);
        c.put(eye[0], eye[1] - 1, .pink);
    }
    for (0..5) |k| {
        const age = (t + k * 3) % 10;
        const tip = tips[k % 2];
        c.put(
            tip[0] + @sin(float(age) * 0.7 + float(k)) * 2,
            tip[1] - float(age) * 1.3,
            if (age < 4) .purple else .navy,
        );
    }
}

/// idea c: crescent wings of night sky rising from the shoulders like two blades, stars
/// twinkling in them
fn crescent_wing(c: Canvas, shoulder: [2]f64, pose: WingPose, t: usize, far: bool) void {
    if (pose.open <= 0.02) return;
    const at = if (far) [2]f64{ shoulder[0] - 3, shoulder[1] - 1 } else shoulder;
    const o = pose.open;
    const b = pose.beat;
    const center = [2]f64{ at[0] - 8 * o + b * 10, at[1] - 12 * o + b * 12 };
    const r = 4 + 13 * o;
    const Crescent = struct {
        r: f64,
        b: f64,

        fn in(s: @This(), dx: f64, dy: f64) bool {
            const outer = dx * dx + dy * dy <= s.r * s.r;
            const cut = [2]f64{ s.r * 0.45 + s.b * 3, s.r * 0.35 - s.b * 2 };
            const ix = dx - cut[0];
            const iy = dy - cut[1];
            return outer and ix * ix + iy * iy > s.r * s.r * 0.72;
        }
    };
    const shape = Crescent{ .r = r, .b = b };
    fill_shape(c, center[0], center[1], .{ -r - 1, -r - 1, r + 1, r + 1 }, shape, 0.15, 1);
    if (far) return;
    for (0..7) |k| {
        const a = noise(k, 3) * tau;
        const d = noise(k, 4) * r;
        const x = center[0] + @cos(a) * d;
        const y = center[1] + @sin(a) * d;
        if (!shape.in(x - center[0], y - center[1])) continue;
        const twinkle = (t + k * 3) % 9;
        if (twinkle < 5) c.put(x, y, if (k % 3 == 0) .pink else .snow);
    }
}

fn draw_wing(kind: Wings, c: Canvas, shoulder: [2]f64, pose: WingPose, t: usize, far: bool) void {
    switch (kind) {
        .rend => rend_wing(c, shoulder, pose, t, far),
        .smoke => smoke_wing(c, shoulder, pose, t, far),
        .crescent => crescent_wing(c, shoulder, pose, t, far),
    }
}

/// a quill of night (idea a): a blade 6 px long, purple on top, a snow tip, a short wake
fn quill(c: Canvas, at: [2]f64, angle: f64) void {
    const dx = @cos(angle);
    const dy = @sin(angle);
    for (0..13) |k| {
        const d = float(k) - 9;
        const x = at[0] + dx * d;
        const y = at[1] + dy * d;
        if (d < -3) {
            if (Canvas.keep_at(x, y, 0.5)) c.put(x, y, .navy);
            continue;
        }
        c.put(x, y, if (k >= 11) .snow else .ink);
        if (d > -3 and d < 2) c.put(x, y - 1, .purple);
        if (d > -2 and d < 1) c.put(x, y + 1, .navy);
    }
}

const quill_count = 9;
const quill_speed: f64 = 7;

/// where quill `k` is `age` frames after the beat, and whether it has stuck in a crab
fn quill_at(k: usize, age: usize, from: [2]f64) struct { at: [2]f64, angle: f64, stuck: ?usize } {
    const angle = -0.32 + float(k) / float(quill_count - 1) * 0.64 + 0.08;
    var at = from;
    var stuck: ?usize = null;
    for (0..age) |s| {
        const next = [2]f64{ at[0] + @cos(angle) * quill_speed, at[1] + @sin(angle) * quill_speed };
        for (ladder_crabs) |mx| {
            if (stuck == null and next[0] >= mx - 8 and next[1] > gy - 18 and next[1] < gy) {
                stuck = age - s;
            }
        }
        if (stuck != null or next[1] >= gy) break;
        at = next;
    }
    return .{ .at = at, .angle = angle, .stuck = stuck };
}

/// the howling maw (idea b): a skull of smoke with snapping jaws, red eyes, fangs
const Maw = struct {
    jaw: f64,

    fn in(m: Maw, dx: f64, dy: f64) bool {
        if (ellipse(dx, dy, -2, -2, 7, 6)) return true;
        if (capsule(dx, dy, .{ 2, -3 }, .{ 10, -1 }, 2.4)) return true;
        return capsule(dx, dy, .{ 1, 2 }, .{ 9, 2 + m.jaw * 5 }, 1.8);
    }
};

fn maw(c: Canvas, at: [2]f64, open: f64, t: usize) void {
    for (0..4) |k| {
        const back = float(k) * 5 + 6;
        vampire_sets.murk(
            c,
            at[0] - back,
            at[1] + @sin(float(t + k)) * 1.5,
            5 - float(k),
            3.5 - float(k) * 0.6,
            0.8 - float(k) * 0.15,
            float(t + k * 4),
        );
    }
    fill_shape(c, at[0], at[1], .{ -10, -9, 12, 10 }, Maw{ .jaw = open }, 0.25, 1);
    c.put(at[0] + 1, at[1] - 4, .red);
    c.put(at[0] + 2, at[1] - 4, .red);
    c.put(at[0] + 2, at[1] - 5, .pink);
    var fx: f64 = 4;
    while (fx <= 9) : (fx += 2) {
        c.put(at[0] + fx, at[1] - 0.5, .snow);
        c.put(at[0] + fx - 1, at[1] + 1 + open * 4, .snow);
    }
}

/// the tide (idea c): a wave of night rolling along the ground, its crest curling forward,
/// foam of stars on it, thinning behind
fn tide(c: Canvas, from: f64, front: f64, t: usize, fade: f64) void {
    var x = from;
    while (x <= front) : (x += 1) {
        const behind = front - x;
        const height = if (behind < 7) 4 + behind * 1.8 else @max(1, 16 - (behind - 7) * 0.3);
        const keep = (1 - behind / 90) * fade;
        if (keep <= 0) continue;
        var y = gy + 1;
        while (y >= gy + 1 - height) : (y -= 1) {
            if (!Canvas.keep_at(x, y, keep)) continue;
            const top = y < gy + 2 - height;
            const deep: palette.Color = if (Canvas.keep_at(x, y, 0.3)) .navy else .ink;
            c.put(x, y, if (top) .purple else deep);
        }
        if (behind < 8 and (@as(usize, @intFromFloat(x)) + t) % 3 == 0) {
            c.put(x + 1, gy - height - 1, if (behind < 3) .snow else .pink);
        }
    }
    for (0..3) |k| {
        const cx = front - 1 + float(k);
        c.put(cx, gy - 9 - float(k) * 0.5, .purple);
    }
}

fn ladder_strip(env: Env, comptime kind: Wings) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "wingshot");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 44;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(51);
        const frame = ladder_keys[t];
        const pose = ladder_wings(t);
        const neck = cast.vampire.mark("neck", frame, cx, gy);
        const shoulder = [2]f64{ neck.x - 2, neck.y + 3 };
        const hand_mark = cast.vampire.mark("hand", frame, cx, gy);
        heavy_charge(c.*, cx, .{ hand_mark.x, hand_mark.y }, t, stage_full + 1);
        draw_wing(kind, c.*, shoulder, pose, t, true);

        // the crabs: struck by the quills, the maw, the tide
        for (ladder_crabs, 0..) |mx, k| {
            const struck = ladder_struck(kind, k, t, shoulder);
            const sunk: f64 = if (kind == .crescent) if (struck) |a| (if (a < 10)
                @min(3, float(a))
            else
                @max(0, 3 - float(a - 10))) else 0 else 0;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx + (if (kind == .smoke) pushed(struck) else 0),
                .gy = gy + sunk,
                .hurt = if (struck) |a| (if (a < 8) a / 3 else null) else null,
                .flash = struck == 0,
                .dark = if (struck != null) 0.25 else 0,
            });
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        draw_wing(kind, c.*, shoulder, pose, t, false);
        if (t >= wings_from) vampire_sets.eyes_flare(
            c.*,
            cast.vampire.mark("face", frame, cx, gy),
            t,
        );
        if (vampire_sets.since(t, stage_full)) |a| if (a < 4) {
            form_fx.loop(
                c.*,
                shoulder[0] - 6,
                shoulder[1] - 6,
                6 + float(a) * 5,
                4 + float(a) * 3,
                if (a < 2) .snow else .purple,
                if (a < 2) 0 else 3,
                0,
            );
        };

        const from = [2]f64{ shoulder[0] + 10, shoulder[1] + 4 };
        const age = vampire_sets.since(t, ladder_release) orelse continue;
        switch (kind) {
            .rend => for (0..quill_count) |k| {
                const q = quill_at(k, age, from);
                if (q.stuck) |s| {
                    if (s < 3) quill(c.*, q.at, q.angle);
                    ink_burst(c.*, q.at[0], q.at[1], s, k + 7);
                    if (s < 3) vampire_sets.hit(c.*, q.at[0], q.at[1], s, false);
                } else if (q.at[1] >= gy - 1) {
                    const sink = float(age) - (gy - from[1]) / (quill_speed * 0.3);
                    if (sink < 6) quill(c.*, .{ q.at[0], q.at[1] }, q.angle);
                } else quill(c.*, q.at, q.angle);
            },
            .smoke => {
                const x = maw_x(t);
                if (x < 214) {
                    const bite = @abs(@sin(float(t) * 0.8));
                    if (age < 4) vampire_sets.murk(
                        c.*,
                        from[0],
                        from[1],
                        6 - float(age),
                        5 - float(age),
                        0.9,
                        float(t),
                    );
                    maw(c.*, .{ x, gy - 11 }, bite, t);
                }
                for (ladder_crabs, 0..) |mx, k| if (ladder_struck(kind, k, t, shoulder)) |a| {
                    if (a < 3) vampire_sets.hit(c.*, mx - 4, gy - 10, a, true);
                    if (a < 12) vampire_sets.spray(
                        c.*,
                        mx - 3,
                        gy - 9,
                        gy,
                        a,
                        23 + k,
                        8,
                        -1.2,
                        1.8,
                    );
                    if (a < 9) ink_burst(c.*, mx - 2, gy - 8, a, k + 13);
                };
            },
            .crescent => {
                const front = tide_front(t);
                tide(
                    c.*,
                    from[0] + 6,
                    @min(front, 214),
                    t,
                    1 - std.math.clamp(float(age -| 16) / 10, 0, 1),
                );
                for (ladder_crabs, 0..) |mx, k| if (ladder_struck(kind, k, t, shoulder)) |a| {
                    if (a < 12) shade_arm(
                        c.*,
                        .{ mx - 8, gy + 1 },
                        .{ mx - 3, gy - 6 + float(@min(a, 6)) * 0.5 },
                        t,
                        k,
                    );
                    if (a < 12) shade_arm(
                        c.*,
                        .{ mx + 6, gy + 1 },
                        .{ mx + 2, gy - 5 + float(@min(a, 6)) * 0.5 },
                        t,
                        k + 3,
                    );
                    if (a < 3) vampire_sets.hit(c.*, mx - 2, gy - 6, a, false);
                    if (a < 10) motes(c.*, mx, 6, t, 6, k * 5);
                };
            },
        }
    }
    return out;
}

/// a crab knocked back by the maw's bite
fn pushed(struck: ?usize) f64 {
    const a = struck orelse return 0;
    return vampire_sets.ease_out(float(a) / 5) * 6;
}

fn maw_x(t: usize) f64 {
    return 70 + float(t -| ladder_release) * 6;
}

fn tide_front(t: usize) f64 {
    return 58 + vampire_sets.ease_out(float(t -| ladder_release) / 16) * 150;
}

/// the frames since projectile `kind` struck crab `k`, or null
fn ladder_struck(kind: Wings, k: usize, t: usize, shoulder: [2]f64) ?usize {
    const age = vampire_sets.since(t, ladder_release) orelse return null;
    const mx = ladder_crabs[k];
    switch (kind) {
        .rend => {
            var first: ?usize = null;
            const from = [2]f64{ shoulder[0] + 10, shoulder[1] + 4 };
            for (0..quill_count) |q| if (quill_at(q, age, from).stuck) |s| {
                const tip = quill_at(q, age, from).at;
                if (@abs(tip[0] - (mx - 8)) < 10) first = @max(first orelse 0, s);
            };
            return first;
        },
        .smoke => {
            var at: usize = ladder_release;
            while (at <= t) : (at += 1) if (maw_x(at) >= mx - 10) return t - at;
            return null;
        },
        .crescent => {
            var at: usize = ladder_release;
            while (at <= t) : (at += 1) if (tide_front(at) >= mx - 6) return t - at;
            return null;
        },
    }
}

fn ladder_rend(env: Env) ![]Canvas {
    return ladder_strip(env, .rend);
}

fn ladder_smoke(env: Env) ![]Canvas {
    return ladder_strip(env, .smoke);
}

fn ladder_crescent(env: Env) ![]Canvas {
    return ladder_strip(env, .crescent);
}

/// the great beast (level 3): a wolf of night with bat wings, the size of three crabs; `stretch`
/// 0 crouched .. 1 leaping, `jaw` 0 shut .. 1 open, `beat` its wings up .. down
const Beast = struct {
    stretch: f64,
    jaw: f64,
    beat: f64,

    fn head(b: Beast) [2]f64 {
        return .{ 24 + 4 * b.stretch, -10 + 3 * b.stretch };
    }

    fn paw(b: Beast) [2]f64 {
        return .{ vampire_sets.lerp(14, 34, b.stretch), vampire_sets.lerp(13, 6, b.stretch) };
    }

    fn wing(b: Beast) Skeleton {
        return .{
            .shoulder = .{ 2, -12 },
            .wrist = .{ -4, -26 + b.beat * 8 },
            .tips = .{
                .{ 0, -42 + b.beat * 16 },
                .{ -20, -36 + b.beat * 14 },
                .{ -34, -20 + b.beat * 10 },
                .{ -14, -6 },
            },
        };
    }

    fn in(b: Beast, dx: f64, dy: f64) bool {
        const s = b.stretch;
        if (ellipse(dx, dy, -6, 0, 22 + 4 * s, 11 - 2 * s)) return true;
        if (ellipse(dx, dy, 8, -5, 13, 12)) return true;
        const hd = b.head();
        if (ellipse(dx, dy, hd[0], hd[1], 9, 7)) return true;
        if (capsule(dx, dy, .{ 14, -6 }, hd, 6)) return true;
        if (capsule(
            dx,
            dy,
            .{ hd[0] + 4, hd[1] - 1 },
            .{ hd[0] + 13, hd[1] + 1 },
            2.8,
        )) return true;
        const drop = b.jaw * 6;
        if (capsule(
            dx,
            dy,
            .{ hd[0] + 3, hd[1] + 4 },
            .{ hd[0] + 11, hd[1] + 4 + drop },
            2,
        )) return true;
        if (capsule(
            dx,
            dy,
            .{ hd[0] - 3, hd[1] - 5 },
            .{ hd[0] - 9, hd[1] - 15 },
            1.6,
        )) return true;
        if (capsule(
            dx,
            dy,
            .{ hd[0] + 1, hd[1] - 6 },
            .{ hd[0] - 3, hd[1] - 16 },
            1.4,
        )) return true;
        const p = b.paw();
        if (capsule(dx, dy, .{ 10, 2 }, p, 3.6)) return true;
        if (capsule(dx, dy, .{ 4, 3 }, .{ p[0] - 6, p[1] + 2 }, 3.2)) return true;
        const hind = [2]f64{ vampire_sets.lerp(-20, -36, s), vampire_sets.lerp(13, 8, s) };
        if (capsule(dx, dy, .{ -18, 3 }, hind, 4)) return true;
        if (capsule(dx, dy, .{ -26, -2 }, .{ -40, -8 + 4 * s }, 2.2)) return true;
        const m = Membrane{ .sk = b.wing() };
        const shoulder = m.sk.shoulder;
        return m.in(dx - shoulder[0], dy - shoulder[1]);
    }
};

/// the beast drawn round its middle (x, y), the vampire inside its chest as a lit silhouette
/// (the user: "the beast is outside of the shape with the vampire in it"), red eyes, snow
/// fangs and claws, night peeling off its back; `keep` dissolves it
fn great_beast(
    c: Canvas,
    rig: Rig,
    frame: usize,
    x: f64,
    y: f64,
    b: Beast,
    t: usize,
    keep: f64,
) void {
    fill_shape(c, x, y, .{ -44, -44, 44, 18 }, b, 0.18, keep);
    vampire_sets.body_above(c, rig, frame, x + 4, y + 11, 999, .blue, false);
    if (keep < 0.3) return;
    const sk = b.wing();
    const root = [2]f64{ x + sk.shoulder[0], y + sk.shoulder[1] };
    const wrist = [2]f64{ x + sk.wrist[0], y + sk.wrist[1] };
    bone_line(c, root, wrist, .purple);
    for (sk.tips[0..3]) |tip| {
        bone_line(c, wrist, .{ x + tip[0], y + tip[1] }, .purple);
        c.put(x + tip[0], y + tip[1], .snow);
    }
    const hd = b.head();
    c.put(x + hd[0] + 2, y + hd[1] - 2, .red);
    c.put(x + hd[0] + 3, y + hd[1] - 2, .red);
    c.put(x + hd[0] + 3, y + hd[1] - 3, .pink);
    c.put(x + hd[0] + 2, y + hd[1] - 1, .wine);
    var fx: f64 = 5;
    while (fx <= 12) : (fx += 2) {
        c.put(x + hd[0] + fx, y + hd[1] + 2, .snow);
        c.put(x + hd[0] + fx - 1, y + hd[1] + 3 + b.jaw * 5, .snow);
    }
    const p = b.paw();
    for (0..3) |k| {
        c.put(x + p[0] + 3, y + p[1] - 1 + float(k) * 1.5, .snow);
        c.put(x + p[0] + 4, y + p[1] + float(k) * 1.5, .snow);
    }
    for (0..14) |k| {
        const age = (t + k * 3) % 12;
        const bx = x - 30 + noise(k, (t + k * 3) / 12) * 56;
        const by = y - 12 - float(age) * 1.6 - (if (bx < x) (x - bx) * 0.3 else 0);
        if (!Canvas.keep_at(bx, by, (1 - float(age) / 12) * keep + 0.1)) continue;
        c.put(bx, by, if (age < 4) .purple else .navy);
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

const abyss_frames = 120;
const abyss_wrap = 27;
const abyss_stage2 = 40;
const abyss_rise = 41;
const abyss_flip = 45;
const abyss_under = 52;
const abyss_leap = 66;
const abyss_land = 78;
const abyss_fade = 92;
const abyss_back = 104;
const abyss_crabs = [_]f64{ 126, 152, 180 };
const abyss_land_x: f64 = 150;

/// the shadow's heavy held to full (level 3): the wings open (stage 1, idea a drawn: any picked
/// wings), held on they wrap the body as the ground under it turns to a hole of night eating
/// the grass (stage 2), the vampire rises, turns head down and dives into it (no hitbox), the
/// pool churns with his eyes in it, then it erupts: a great beast of night leaps out with the
/// vampire inside its chest, lands on the crabs (a shock ring, cracks, the crabs thrown), roars
/// and rakes, and dissolves upward, leaving the vampire standing where it landed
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
        const shoulder = [2]f64{ neck.x - 2, neck.y + 3 };

        // the hole: opens under the wrapped body, grows, eats the grass; closes after the leap
        var rx: f64 = 0;
        if (t >= abyss_wrap) rx = vampire_sets.ease_out(float(t - abyss_wrap) / 14) * 18;
        if (t >= abyss_leap) rx *= 1 - vampire_sets.ease_in(float(t - abyss_leap) / 14);
        hungry_pool(c.*, cx, rx, t);
        if (t < abyss_wrap + 2) heavy_charge(c.*, cx, .{ shoulder[0], shoulder[1] }, t, abyss_wrap);

        // the crabs: they wander in, lose him while he is under, are crushed and thrown
        for (abyss_crabs, 0..) |mx, k| {
            const landed = vampire_sets.since(t, abyss_land);
            const side: f64 = if (mx < abyss_land_x) -1 else 1;
            const thrown = k != 1;
            var x = mx;
            var up: f64 = 0;
            if (landed) |a| if (thrown) {
                const u = std.math.clamp(float(a) / 12, 0, 1);
                x += side * vampire_sets.ease_out(u) * 22;
                up = @sin(u * std.math.pi) * 16;
            };
            const lost = t >= abyss_under + 4 and landed == null;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = x,
                .gy = gy,
                .lift = up,
                .flip = !(lost and (t / 6 + k) % 2 == 0),
                .hurt = if (landed) |a| (if (a < 16) @min(2, a / 3) else null) else null,
                .flash = landed == 0,
                .dark = if (landed != null) 0.4 else 0,
            });
            if (lost and (t / 4) % 2 == 0) for (0..3) |q| c.put(
                mx - 3 + float(q) * 3,
                gy - 22,
                .sky,
            );
        }

        // the vampire: winged, wrapped, risen, head down into the hole, gone, back at the end
        if (t < abyss_flip) {
            draw_wing(.rend, c.*, shoulder, pose, t, true);
            vampire_sets.fx_shadow(c.*, cx, gy, 6);
            try cast.vampire.put(env.arena, c.*, frame, cx, gy - lift, .{});
            if (pose.wrap > 0.3) {
                const shut = (pose.wrap - 0.3) / 0.7;
                try cast.vampire.put(env.arena, c.*, frame, cx, gy - lift, .{
                    .keep = shut * 0.85,
                    .recolor = .ink,
                });
            }
            draw_wing(.rend, c.*, shoulder, pose, t, false);
            vampire_sets.eyes_flare(c.*, cast.vampire.mark("face", frame, cx, gy - lift), t);
        } else if (t < abyss_under) {
            const u = vampire_sets.ease_in(float(t - abyss_flip) / float(abyss_under - abyss_flip));
            const top = vampire_sets.lerp(gy - 40, gy + 30, u);
            put_inverted(c.*, cast.vampire, 3, cx, top, gy + 1);
            for (0..5) |k| c.put(cx - 4 + float(k) * 2, top - 32 - float(k % 2) * 3, .navy);
        } else if (t < abyss_leap) {
            c.put(cx - 1, gy, .red);
            c.put(cx + 2, gy, .red);
            if (t % 5 < 2) c.put(cx + 2, gy - 1, .pink);
        }
        if (vampire_sets.since(t, abyss_under)) |a| if (a < 10) {
            ink_burst(c.*, cx, gy - 2, a, 3);
            ink_burst(c.*, cx + 5, gy - 4, a -| 1, 4);
            form_fx.loop(c.*, cx, gy + 1, 6 + float(a) * 3, 1.5 + float(a) * 0.8, .purple, 3, 0);
        };
        if (t >= abyss_under and t < abyss_leap) {
            const rumble = float(t - abyss_under) / float(abyss_leap - abyss_under);
            for (0..4) |k| {
                const a = float(k) * 1.6 + 0.3;
                const len = rumble * (6 + float(k) * 2);
                var d: f64 = rx;
                while (d < rx + len) : (d += 1) c.put(
                    cx + @cos(a) * d * 1.3,
                    gy + 1 + @sin(a) * d * 0.25,
                    .ink,
                );
            }
        }

        // the beast: out of the hole in an arc, the landing, the roar, the rake, the fade
        if (vampire_sets.since(t, abyss_leap)) |a| if (t < abyss_back) {
            const air = std.math.clamp(float(a) / float(abyss_land - abyss_leap), 0, 1);
            const in_air = t < abyss_land;
            const at = if (in_air)
                vampire_sets.arc_at(
                    .{ cx + 4, gy - 10 },
                    .{ abyss_land_x, gy - 14 },
                    30,
                    vampire_sets.ease_out(air),
                )
            else
                [2]f64{ abyss_land_x, gy - 14 };
            if (a < 4) {
                vampire_sets.murk(
                    c.*,
                    cx + 2,
                    gy - 4,
                    10 + float(a) * 3,
                    5 + float(a),
                    0.9,
                    float(t),
                );
                ink_burst(c.*, cx - 6, gy - 6, a, 8);
                ink_burst(c.*, cx + 10, gy - 6, a, 9);
            }
            const on_ground = t - @min(t, abyss_land);
            const roar: f64 = if (on_ground > 3 and on_ground < 12) 1 else 0.3;
            const b = Beast{
                .stretch = if (in_air) 1 else @max(0, 1 - float(on_ground) / 2),
                .jaw = if (in_air) 0.8 else roar,
                .beat = if (in_air) -0.6 + 0.6 * @sin(float(t) * 0.7) else -0.4,
            };
            const fade_len = float(abyss_back - abyss_fade);
            const fade = if (t >= abyss_fade) 1 - float(t - abyss_fade) / fade_len else 1;
            if (in_air) for (0..6) |k| {
                const back = float(k) * 6 + 12;
                c.put(
                    at[0] - back,
                    at[1] + @sin(float(t + k)) * 3,
                    if (k % 2 == 0) .purple else .navy,
                );
            };
            great_beast(c.*, cast.vampire, 1, at[0], at[1], b, t, fade);
            if (!in_air and on_ground > 3 and on_ground < 12) for (0..3) |k| {
                const r = float(on_ground - 3) * 4 + float(k) * 5;
                const hd = b.head();
                const mouth = [2]f64{ at[0] + hd[0] + 10, at[1] + hd[1] + 2 };
                var s: f64 = -0.6;
                while (s <= 0.6) : (s += 0.15) c.put(
                    mouth[0] + @cos(s) * r,
                    mouth[1] + @sin(s) * r * 0.8,
                    if (k == 0) .snow else .sky,
                );
            };
        };
        if (vampire_sets.since(t, abyss_land)) |a| {
            if (a < 7) form_fx.loop(
                c.*,
                abyss_land_x,
                gy + 1,
                8 + float(a) * 9,
                2 + float(a) * 2,
                if (a < 2) .snow else .purple,
                if (a < 2) 0 else 2,
                0,
            );
            if (a < 3) form_fx.star(
                c.*,
                abyss_land_x + 10,
                gy - 8,
                16,
                8,
                &.{ .snow, .peach, .purple },
            );
            if (a < 30) for (0..7) |k| {
                const ang = std.math.pi * (float(k) / 6) + (noise(k, 5) - 0.5) * 0.4;
                const len = @min(float(a) * 3, 10 + noise(k, 6) * 12);
                var d: f64 = 6;
                while (d < 6 + len) : (d += 1) c.put(
                    abyss_land_x + @cos(ang) * d * 1.4,
                    gy + 1 + @sin(ang) * d * 0.25,
                    .ink,
                );
            };
            if (a < 12) {
                ink_burst(c.*, abyss_land_x - 14, gy - 4, a, 21);
                ink_burst(c.*, abyss_land_x + 16, gy - 4, a, 22);
                vampire_sets.dust(c.*, abyss_land_x, gy, a, 26);
            }
            for (abyss_crabs, 0..) |mx, k| if (k != 1 and a < 16) {
                vampire_sets.spray(
                    c.*,
                    mx,
                    gy - 10,
                    gy,
                    a,
                    41 + k,
                    10,
                    if (mx < abyss_land_x) -2.4 else -0.7,
                    2.4,
                );
                if (a < 3) vampire_sets.hit(c.*, mx, gy - 10, a, true);
            };
            if (vampire_sets.since(a, 8)) |r| vampire_sets.claws(
                c.*,
                .{ abyss_land_x + 14, gy - 22 },
                .{ abyss_land_x + 34, gy - 2 },
                -3,
                r,
                4,
                3,
                vampire_sets.night_ramp,
            );
        }
        if (t >= abyss_fade) {
            const u = std.math.clamp(float(t - abyss_fade) / float(abyss_back - abyss_fade), 0, 1);
            const frame_back: usize = if (t < abyss_back + 6) 8 else 9;
            vampire_sets.fx_shadow(c.*, abyss_land_x + 4, gy, 6);
            try cast.vampire.put(
                env.arena,
                c.*,
                frame_back,
                abyss_land_x + 4,
                gy,
                .{ .keep = 0.3 + 0.7 * u },
            );
            if (t < abyss_back + 10) vampire_sets.eyes_flare(
                c.*,
                cast.vampire.mark("face", frame_back, abyss_land_x + 4, gy),
                t,
            );
        }
    }
    return out;
}

const w = vampire_sets.side_w;
const h = vampire_sets.side_h;
const n = vampire_sets.frames;

pub const strips = [_]FormStrip{
    .{ .name = "set_jaws", .frames = n, .make = jaws, .w = w, .h = h },
    .{ .name = "set_jaws_hold", .frames = n, .make = jaws_hold, .w = w, .h = h },
    .{ .name = "set_ladder_rend", .frames = n, .make = ladder_rend, .w = w, .h = h },
    .{ .name = "set_ladder_smoke", .frames = n, .make = ladder_smoke, .w = w, .h = h },
    .{ .name = "set_ladder_crescent", .frames = n, .make = ladder_crescent, .w = w, .h = h },
    .{ .name = "set_abyss", .frames = abyss_frames, .make = abyss, .w = w, .h = h },
};
