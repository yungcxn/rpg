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

// the shadow's heavy is one charge ladder (round 5): the coat opens into wings at the hold's
// start; let go before level 3 and they throw the fragmented crescent (round 6 pick); held to
// full at level 3 he dives into a pool of night and a shadow beast leaps out at the crabs
const ladder_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 1, 4 }, .{ 2, 8 }, .{ 3, 12 }, .{ 4, 2 }, .{ 5, 4 }, .{ 6, 8 }, .{ 7, 6 },
    .{ 8, 6 }, .{ 9, 3 },
});
const wings_from = 7;
const stage_full = 24;
const ladder_release = 27;
const ladder_crabs = [_]f64{ 118, 150, 178 };

/// the coat opened into wings (round 6: "the coat should open and transform into the wings,
/// winging heavily once when shooting"): open 0 the hanging coat .. 1 spread; wing 0 cloth ..
/// 1 membrane and bones; beat -0.35 drawn back .. 0 held still .. 1 swept forward round him
const WingPose = struct { open: f64, wing: f64, beat: f64 };

/// the coat flares open over 6 frames and turns into wings, held still while charging (no
/// flapping); from `release`: a short draw back, one heavy beat forward, a hold, the fold
/// back into the coat (an up stroke first, so they close behind him)
fn coat_wings(t: usize, release: usize) WingPose {
    if (t < wings_from) return .{ .open = 0, .wing = 0, .beat = 0 };
    const open = vampire_sets.ease_out(@min(1, float(t - wings_from) / 6));
    const wing_u = std.math.clamp(float(t -| (wings_from + 3)) / 6, 0, 1);
    if (t < release) return .{ .open = open, .wing = wing_u, .beat = 0 };
    const after = float(t - release);
    if (after < 2) return .{ .open = 1, .wing = 1, .beat = -0.35 * (after + 1) / 2 };
    if (after < 5) return .{
        .open = 1,
        .wing = 1,
        .beat = vampire_sets.lerp(-0.35, 1, vampire_sets.ease_in((after - 2) / 3)),
    };
    if (after < 8) return .{ .open = 1, .wing = 1, .beat = 1 };
    if (after < 13) return .{
        .open = 1,
        .wing = 1,
        .beat = 1 - vampire_sets.ease_out((after - 8) / 5),
    };
    const fold = std.math.clamp((after - 13) / 6, 0, 1);
    return .{ .open = 1 - fold, .wing = 1 - fold, .beat = 0 };
}

/// a wing's skeleton from the shoulder: tips[0..3] the finger tips, tips[3] where the membrane
/// meets the body; both wings rake up and back from the shoulders (the far one higher, behind
/// the head; the near one lower, over his back); hanging (open 0) they lie down his back as
/// the coat; the beat is a downstroke turning them over the top to the front
const Skeleton = struct { shoulder: [2]f64, wrist: [2]f64, tips: [4][2]f64 };

const far_spread = [5][2]f64{ .{ -6, -12 }, .{ 0, -25 }, .{ -12, -24 }, .{ -22, -15 }, .{ -2, 3 } };
const far_hang = [5][2]f64{ .{ -2, 3 }, .{ -2, 7 }, .{ -3, 11 }, .{ -3, 14 }, .{ 0, 13 } };
const near_spread = [5][2]f64{
    .{ -10, -5 }, .{ -9, -19 }, .{ -20, -16 }, .{ -26, -4 }, .{ -1, 10 },
};
const near_hang = [5][2]f64{ .{ -2, 4 }, .{ -3, 8 }, .{ -4, 13 }, .{ -3, 17 }, .{ 0, 16 } };

fn wing_skeleton(shoulder: [2]f64, pose: WingPose, far: bool) Skeleton {
    const spread = if (far) far_spread else near_spread;
    const hang = if (far) far_hang else near_hang;
    const turn = pose.beat * 2.4;
    const cos = @cos(turn);
    const sin = @sin(turn);
    var points: [5][2]f64 = undefined;
    for (&points, spread, hang) |*point, a, b| {
        const x = vampire_sets.lerp(b[0], a[0] * 1.3, pose.open);
        const y = vampire_sets.lerp(b[1], a[1], pose.open);
        point.* = .{ shoulder[0] + x * cos - y * sin, shoulder[1] + x * sin + y * cos };
    }
    return .{ .shoulder = shoulder, .wrist = points[0], .tips = points[1..5].* };
}

const Membrane = struct {
    sk: Skeleton,
    scallop: f64,

    fn in(m: Membrane, dx: f64, dy: f64) bool {
        const sk = m.sk;
        const p = [2]f64{ sk.shoulder[0] + dx, sk.shoulder[1] + dy };
        var inside = triangle(p, sk.shoulder, sk.wrist, sk.tips[3]);
        for (0..3) |k| inside = inside or triangle(p, sk.wrist, sk.tips[k], sk.tips[k + 1]);
        if (!inside) return false;
        if (m.scallop <= 0) return true;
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
            const bite = half * 0.8 * m.scallop;
            if (std.math.hypot(p[0] - center[0], p[1] - center[1]) < bite) return false;
        }
        return true;
    }
};

/// the coat turning into a wing: as cloth an ink panel with a navy hem and, on the near side,
/// the wine lining showing; as it turns the hem scallops, the lining sinks into night, purple
/// bones and snow knuckles push through, red veins pulse in the near wing; held still, only a
/// few drips fall off the tips; the heavy beat throws a gust of wind arcs and grass
fn wing(c: Canvas, shoulder: [2]f64, pose: WingPose, t: usize, far: bool) void {
    if (pose.open <= 0.05) return;
    const sk = wing_skeleton(shoulder, pose, far);
    const shape = Membrane{ .sk = sk, .scallop = pose.wing };
    var py = @floor(shoulder[1] - 30);
    while (py <= shoulder[1] + 24) : (py += 1) {
        var px = @floor(shoulder[0] - 30);
        while (px <= shoulder[0] + 30) : (px += 1) {
            const dx = px - shoulder[0];
            const dy = py - shoulder[1];
            if (!shape.in(dx, dy)) continue;
            const top = !shape.in(dx, dy - 1);
            const rim = top or !shape.in(dx, dy + 1) or !shape.in(dx + 1, dy) or
                !shape.in(dx - 1, dy);
            const night: palette.Color = if (Canvas.keep_at(px, py, 0.06)) .navy else .ink;
            const inner: palette.Color = if (!far and pose.wing < 0.45) .wine else night;
            const hem: palette.Color = if (top and pose.wing > 0.5) .purple else .navy;
            c.put(px, py, if (rim) hem else inner);
        }
    }
    if (pose.wing < 0.45) for (sk.tips[0..3]) |tip| {
        bone_line(c, .{ shoulder[0] - 1, shoulder[1] + 2 }, tip, if (far) .navy else .ink);
    };
    if (pose.wing > 0.4) {
        const bone: palette.Color = if (far) .navy else .purple;
        bone_line(c, shoulder, sk.wrist, bone);
        for (sk.tips[0..3]) |tip| {
            bone_line(c, sk.wrist, tip, bone);
            c.put(tip[0], tip[1], if (far) .purple else .snow);
        }
        c.put(sk.wrist[0], sk.wrist[1] - 1, if (far) .purple else .snow);
    }
    if (far or pose.wing < 0.7) return;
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
    for (0..2) |k| {
        const age = (t + k * 7) % 14;
        const tip = sk.tips[k + 1];
        if (age < 8) c.put(tip[0], tip[1] + 2 + float(age) * 1.2, if (age < 4) .purple else .navy);
    }
    if (pose.beat > 0.6) {
        for (0..3) |k| {
            const tip = sk.tips[k];
            var s: f64 = -1;
            while (s <= 1) : (s += 0.5) c.put(
                tip[0] + 4 + @abs(s) * 1.5,
                tip[1] + s * 3 + float(k),
                if (k == 1) .navy else .purple,
            );
        }
        for (0..5) |k| c.put(
            shoulder[0] - 10 + float(k) * 7,
            gy - float((t + k) % 3),
            if (k % 2 == 0) .lime else .green,
        );
    }
}

const Clouds = struct {
    size: f64,
    t: usize,

    fn in(cl: Clouds, dx: f64, dy: f64) bool {
        const puffs = [_][3]f64{
            .{ -13, -3, 4 },  .{ -20, -7, 5 },   .{ -28, -3, 4.5 }, .{ -34, -9, 4 },
            .{ -25, -13, 4 }, .{ -40, -4, 3.5 }, .{ -16, -11, 3 },
        };
        for (puffs, 0..) |pf, k| {
            const swell = 1 + 0.15 * @sin(float(cl.t) * 0.25 + float(k) * 1.9);
            const r = pf[2] * cl.size * swell;
            if (r < 0.8) continue;
            const drift = float(cl.t % 40) * 0.05 * float(k % 3);
            const px = pf[0] * (0.5 + 0.5 * cl.size) - drift;
            if (ellipse(dx, dy, px, pf[1] * cl.size, r * 1.3, r)) {
                return true;
            }
        }
        return false;
    }
};

/// shadow clouds behind him while the coat wings are spread (round 6: "shadow clouds behind the
/// player"): billows of night swelling with the charge; at the beat they are swept forward
/// into the throw and shrink away
fn shadow_clouds(c: Canvas, cx: f64, charge: f64, swept: ?usize, t: usize) void {
    var size = charge;
    var x = cx;
    if (swept) |age| {
        const u = std.math.clamp(float(age) / 6, 0, 1);
        size *= 1 - u;
        x += vampire_sets.ease_in(u) * 30;
    }
    if (size < 0.08) return;
    const shape = Clouds{ .size = size, .t = t };
    var py = gy - 30;
    while (py <= gy + 1) : (py += 1) {
        var px = @floor(x - 50);
        while (px <= x) : (px += 1) {
            const dx = px - x;
            const dy = py - gy;
            if (!shape.in(dx, dy)) continue;
            const top = !shape.in(dx, dy - 1) or !shape.in(dx, dy - 2);
            const under = !shape.in(dx, dy + 1) or !shape.in(dx - 1, dy + 1);
            const body: palette.Color = if (under) .ink else .navy;
            c.put(px, py, if (top) .purple else body);
        }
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

/// the fragmented crescent (picked round 6, "a bit more shadowy"): a crescent of night thrown
/// flat, broken into seven thick ink shards with gaps, a purple lit front edge, each wobbling
/// and drifting apart as it flies and trailing smoke of night that rises; it passes through
/// every crab; past 18 frames the shards fly apart and burst into smoke
fn shards(c: Canvas, from: [2]f64, age: usize, t: usize) void {
    const front = from[0] + shard_front(age);
    const apart = float(age) * 0.18;
    const r: f64 = 15;
    const center = [2]f64{ front - r, from[1] + 4 };
    for (0..shard_count) |k| {
        const mid = (float(k) / float(shard_count - 1) - 0.5) * 2.1;
        const scatter = if (age > 18) float(age - 18) else 0;
        const wobble = (noise(k, t / 2) - 0.5) * apart;
        const drift_x = scatter * (1.5 + noise(k, 9) * 2);
        const drift_y = scatter * mid * 2.2 + scatter * scatter * 0.06;
        const rr = r + wobble + @abs(mid) * apart;
        const head = [2]f64{
            center[0] + @cos(mid) * rr + drift_x,
            center[1] + @sin(mid) * rr * 1.1 + drift_y,
        };
        for (0..3) |m| {
            const back = float(m + 1) * 4.5 + float(t % 2);
            const rise = float(m) * 1.2;
            if (scatter < 4) vampire_sets.puff(c, head[0] - back - 2, head[1] - rise, m);
        }
        if (age > 18) {
            if (scatter < 6) vampire_sets.puff(c, head[0], head[1] - scatter * 0.5, age / 3 % 3);
            if (!Canvas.keep_at(float(k), float(t), 1 - scatter / 4)) continue;
        }
        const thick = 3.4 - @abs(mid) * 0.8;
        var a = mid - 0.12;
        while (a <= mid + 0.12) : (a += 0.03) {
            var d: f64 = -thick;
            while (d <= 0.5) : (d += 1) {
                const x = center[0] + @cos(a) * (rr + d) + drift_x;
                const y = center[1] + @sin(a) * (rr + d) * 1.1 + drift_y;
                const edge = d > -0.5;
                const lit: palette.Color = if (@abs(a - mid) < 0.04 and age < 6) .snow else .purple;
                const body: palette.Color = if (d < -thick + 1) .navy else .ink;
                c.put(x, y, if (edge) lit else body);
            }
        }
    }
}

/// the shadow's heavy below level 3: the coat opens into wings and holds still while the
/// clouds of night swell behind him; let go and the wings beat forward once and throw the
/// fragmented crescent, the clouds swept into it
fn ladder(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "wingshot");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 44;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(51);
        const frame = ladder_keys[t];
        const pose = coat_wings(t, ladder_release);
        const neck = cast.vampire.mark("neck", frame, cx, gy);
        const shoulder = [2]f64{ neck.x - 1, neck.y + 3 };
        const hand_mark = cast.vampire.mark("hand", frame, cx, gy);
        const span = float(stage_full - wings_from);
        const charge = std.math.clamp(float(t -| wings_from) / span, 0, 1);
        shadow_clouds(c.*, cx, charge, vampire_sets.since(t, ladder_release + 3), t);
        heavy_charge(c.*, cx, .{ hand_mark.x, hand_mark.y }, t, stage_full + 1);
        wing(c.*, shoulder, pose, t, true);

        for (ladder_crabs, 0..) |mx, k| {
            const struck = ladder_struck(k, t);
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx,
                .gy = gy,
                .hurt = if (struck) |a| (if (a < 8) a / 3 else null) else null,
                .flash = struck == 0,
                .dark = if (struck != null) 0.25 else 0,
            });
            if (struck) |a| {
                if (a < 12) vampire_sets.spray(c.*, mx - 3, gy - 9, gy, a, 23 + k, 7, -1.4, 1.7);
                if (a < 9) ink_burst(c.*, mx - 2, gy - 8, a, k + 13);
                if (a < 3) vampire_sets.hit(c.*, mx - 4, gy - 10, a, true);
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
        const age = vampire_sets.since(t, ladder_release + shot_after) orelse continue;
        shards(c.*, .{ shoulder[0] + 12, shoulder[1] }, age, t);
    }
    return out;
}

/// frames from the release to the throw: the draw back and the beat
const shot_after = 4;

/// the frames since the crescent struck crab `k`, or null
fn ladder_struck(k: usize, t: usize) ?usize {
    const age = vampire_sets.since(t, ladder_release + shot_after) orelse return null;
    var at: usize = 0;
    while (at <= age) : (at += 1) {
        if (60 + shard_front(at) >= ladder_crabs[k] - 8) return age - at;
    }
    return null;
}

/// the shadow beast of the abyss (round 6: "it should leap out like a fish clapping once on
/// the ground"): a long sleek body of night along a bent spine, head forward (local +x), a
/// horned wolfish head with open jaws, spines down the back, forelegs reaching, a forked fin
/// for a tail; `angle` turns it along its flight, `bend` arches the spine (a leaping fish),
/// flat at the clap
const Leaper = struct {
    angle: f64,
    bend: f64,
    jaw: f64,

    const half: f64 = 24;
    const radii = [_]f64{ 0.8, 1.4, 2.2, 3.2, 4.4, 5.4, 6, 5.6, 4.2, 3.4, 4.2, 3.6, 2.2 };

    fn spine(l: Leaper, u: f64) [2]f64 {
        return .{ u * half, -l.bend * half * (1 - u * u) };
    }

    fn local(l: Leaper, dx: f64, dy: f64) [2]f64 {
        const cos = @cos(l.angle);
        const sin = @sin(l.angle);
        return .{ dx * cos + dy * sin, -dx * sin + dy * cos };
    }

    fn screen(l: Leaper, at: [2]f64, p: [2]f64) [2]f64 {
        const cos = @cos(l.angle);
        const sin = @sin(l.angle);
        return .{ at[0] + p[0] * cos - p[1] * sin, at[1] + p[0] * sin + p[1] * cos };
    }

    fn in(l: Leaper, dx: f64, dy: f64) bool {
        const p = l.local(dx, dy);
        const segments = radii.len - 1;
        for (0..segments) |k| {
            const from = float(k) / float(segments) * 2 - 1;
            const to = float(k + 1) / float(segments) * 2 - 1;
            const r = (radii[k] + radii[k + 1]) / 2;
            if (capsule(p[0], p[1], l.spine(from), l.spine(to), r)) return true;
        }
        const tail = l.spine(-1);
        const fork = [2]f64{ tail[0] - 3, tail[1] };
        if (triangle(p, tail, .{ tail[0] - 8, tail[1] - 7 }, fork)) return true;
        if (triangle(p, tail, .{ tail[0] - 7, tail[1] + 6 }, fork)) return true;
        for (0..5) |k| {
            const u = -0.45 + float(k) * 0.2;
            const back = l.spine(u);
            const top = back[1] - (radii[@intFromFloat((u + 1) / 2 * 12)] - 0.5);
            const tall = 3.5 - @abs(u - 0.05) * 2;
            if (triangle(p, .{ back[0] - 2, top + 1 }, .{ back[0] + 1.5, top + 1 }, .{
                back[0] - 4,
                top - tall,
            })) return true;
        }
        const head = l.spine(0.78);
        const horn = [2][2]f64{ .{ head[0] - 1, head[1] - 3 }, .{ head[0] - 7, head[1] - 8 } };
        if (capsule(p[0], p[1], horn[0], horn[1], 1.1)) return true;
        if (capsule(p[0], p[1], .{ head[0] + 3, head[1] + 2 }, .{
            head[0] + 9,
            head[1] + 2 + l.jaw * 5,
        }, 1.4)) return true;
        const chest = l.spine(0.25);
        for (0..2) |k| {
            const reach = float(k) * 3;
            if (capsule(p[0], p[1], .{ chest[0] - reach, chest[1] + 4 }, .{
                chest[0] + 7 - reach,
                chest[1] + 10,
            }, 1.4)) return true;
        }
        return false;
    }
};

/// cuts a shape at the ground (what is under it stays unseen)
fn Above(comptime Shape: type) type {
    return struct {
        shape: Shape,
        cut: f64,

        fn in(a: @This(), dx: f64, dy: f64) bool {
            return dy <= a.cut and a.shape.in(dx, dy);
        }
    };
}

/// the beast at `at` with its eyes, fangs, claws and the vampire's eyes faint in its chest;
/// `sink` lowers it into its pool (cut at the ground)
fn leaper(c: Canvas, at: [2]f64, l: Leaper, sink: f64, t: usize) void {
    const center = [2]f64{ at[0], at[1] + sink };
    const cut = gy + 1 - center[1];
    fill_shape(c, center[0], center[1], .{ -44, -40, 44, 40 }, Above(Leaper){
        .shape = l,
        .cut = cut,
    }, 0.12, 1);
    const head = l.spine(0.78);
    for (0..3) |k| {
        const spot = [2]f64{ head[0] + float(k) * 1.6, head[1] - 1.5 + float(k % 2) * 0.5 };
        const eye = l.screen(center, spot);
        if (eye[1] <= gy) c.put(eye[0], eye[1], .red);
    }
    var f: f64 = 3;
    while (f <= 8) : (f += 2) {
        const top = l.screen(center, .{ head[0] + f, head[1] + 2.5 });
        const bottom = l.screen(center, .{ head[0] + f, head[1] + 3 + l.jaw * 4 });
        if (top[1] <= gy) c.put(top[0], top[1], .snow);
        if (bottom[1] <= gy) c.put(bottom[0], bottom[1], .snow);
    }
    const chest = l.spine(0.25);
    for (0..2) |k| {
        const claw = l.screen(center, .{ chest[0] + 7 - float(k) * 3, chest[1] + 10.5 });
        if (claw[1] <= gy + 1) c.put(claw[0], claw[1], .snow);
    }
    const heart = l.screen(center, chest);
    if (heart[1] <= gy and (t / 3) % 4 != 0) {
        c.put(heart[0] - 1, heart[1], .red);
        c.put(heart[0] + 1, heart[1], .red);
    }
}

/// liquid night thrown up where something breaks the pool or the ground: a crown of spikes
/// round the rim, a jet rising in the middle and breaking into drops, drops flying out and
/// falling, ripple rings on the ground
fn splash(c: Canvas, x: f64, age: usize, seed: usize, size: f64) void {
    if (age > 16) return;
    const a = float(age);
    if (age < 7) for (0..12) |k| {
        const ang = float(k) / 12 * tau + noise(k, seed) * 0.4;
        const rim = [2]f64{ x + @cos(ang) * 8 * size, gy + 1 + @sin(ang) * 2.2 * size };
        const tall = @sin(std.math.pi * a / 7) * (5 + noise(k + 5, seed) * 6) * size;
        const lean = @cos(ang) * 0.35;
        var d: f64 = 0;
        while (d < tall) : (d += 1) {
            c.put(rim[0] + lean * d, rim[1] - d, if (d + 1 >= tall) .purple else .ink);
        }
    };
    if (age >= 2 and age < 11) {
        const rise = @sin(std.math.pi * (a - 2) / 9) * 15 * size;
        var d: f64 = 0;
        while (d < rise) : (d += 1) {
            const wide: f64 = if (d < rise * 0.6) 1 else 0;
            c.put(x, gy - d, if (d + 2 >= rise) .purple else .ink);
            if (wide > 0) c.put(x + 1, gy - d, .navy);
        }
        if (age > 6) for (0..3) |k| {
            c.put(x + float(k) - 1, gy - rise - 2 - float(k % 2) * 2, .purple);
        };
    }
    for (0..16) |k| {
        const ang = std.math.pi * (0.1 + 0.8 * noise(k, seed));
        const v = (1.2 + noise(k + 3, seed) * 1.4) * size;
        const px = x + @cos(ang) * v * a * 1.4;
        const py = gy - @sin(ang) * v * a * 1.9 + 0.3 * a * a;
        if (py > gy + 1 or a < 2) continue;
        c.put(px, py, if (k % 3 == 0) .purple else .ink);
        c.put(px + 1, py, .ink);
        c.put(px, py + 1, .navy);
    }
    if (age < 12) for (0..2) |k| {
        const r = (5 + a * 2.6 - float(k) * 5) * size;
        if (r > 1) form_fx.loop(c, x, gy + 1, r, r * 0.25, if (k == 0) .purple else .navy, 2, 0);
    };
}

/// the beast's fin cutting through the ground toward the crabs: a swept fin of night with a
/// purple leading edge, two red eyes under it, a v of torn ground opening behind
fn fin(c: Canvas, x: f64, t: usize) void {
    var y: f64 = 0;
    while (y < 10) : (y += 1) {
        const lean = y * 0.8;
        var dx: f64 = -9 + lean;
        while (dx <= 1 - y * 0.2) : (dx += 1) {
            c.put(x + dx - lean, gy - y, if (dx > -y * 0.3) .purple else .ink);
        }
    }
    c.put(x + 1, gy + 1, .red);
    c.put(x + 3, gy + 1, .red);
    var d: f64 = 3;
    while (d < 26) : (d += 1) {
        if ((@as(usize, @intFromFloat(d)) + t) % 4 == 0) continue;
        const spread = d * 0.16;
        const color: palette.Color = if (d < 12) .ink else .navy;
        c.put(x - d, gy + 1 - spread, color);
        c.put(x - d, gy + 2 + spread, color);
    }
    if (t % 2 == 0) for (0..3) |k| c.put(
        x - 2 - float(k) * 2,
        gy - 1 - float((t + k) % 3),
        if (k == 1) .lime else .green,
    );
}

/// a rig frame drawn head down (the dive into the pool), cut where it passes the ground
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

const Dart = struct {
    len: f64,

    fn in(d: Dart, dx: f64, dy: f64) bool {
        if (dy < -1 or dy > d.len) return false;
        const half_w = 5.5 * @sin(std.math.pi * std.math.clamp((dy + 1) / (d.len + 1), 0, 1));
        return @abs(dx) <= half_w;
    }
};

const abyss_frames = 128;
const abyss_full = 30;
const abyss_release = 31;
const abyss_apex = 39;
const abyss_plunge = 41;
const abyss_impact = 44;
const abyss_wake = 48;
const abyss_burst = 61;
const abyss_clap = 76;
const abyss_melt = 86;
const abyss_rise = 98;
const abyss_crabs = [_]f64{ 128, 154, 182 };
const cx_abyss: f64 = 44;
const burst_x: f64 = 98;
const clap_x: f64 = 152;

fn abyss_focus(t: usize) f64 {
    if (t < 14) return 0;
    if (t < abyss_full) return vampire_sets.ease_in(float(t - 14) / float(abyss_full - 14));
    if (t < abyss_rise + 8) return 1;
    return 1 - std.math.clamp(float(t - abyss_rise - 8) / 14, 0, 1);
}

/// the vampire's lift off the ground: sprung up by the beat, hanging at the top, the plunge
fn abyss_lift(t: usize) f64 {
    if (t < abyss_release + 2) return 0;
    if (t < abyss_apex) return vampire_sets.ease_out(float(t - abyss_release - 2) / 6) * 26;
    if (t < abyss_plunge) return 26;
    const u = vampire_sets.ease_in(float(t - abyss_plunge) / float(abyss_impact - abyss_plunge));
    return vampire_sets.lerp(26, -30, u);
}

/// the beast's flight from the burst to the clap: out of the ground in an arc like a fish, its
/// body along the arc and arched, flattening as it comes down for the slap
fn leap_at(t: usize) struct { at: [2]f64, leaper: Leaper } {
    const span = float(abyss_clap - abyss_burst);
    const u = std.math.clamp(float(t -| abyss_burst) / span, 0, 1);
    const height = 4 * 34 * u * (1 - u) - (1 - u) * 14;
    const slope = -(4 * 34 * (1 - 2 * u) + 14) / (clap_x - burst_x);
    const flat = std.math.clamp((u - 0.75) / 0.25, 0, 1);
    const angle = std.math.atan(-slope) * -1;
    return .{
        .at = .{ vampire_sets.lerp(burst_x, clap_x, u), gy - 6 - height },
        .leaper = .{
            .angle = vampire_sets.lerp(angle, 0, flat),
            .bend = vampire_sets.lerp(0.22, -0.06, flat),
            .jaw = vampire_sets.lerp(1, 0.3, flat),
        },
    };
}

/// the shadow's heavy held to full (level 3): the coat opens into wings and holds still, the
/// clouds of night swell behind him and the pool eats the grass under him while the night focus
/// closes in; at full the wings beat once and spring him high, fold round him into a dart, and
/// he plunges head first into the pool with a splash of night; a fin of shadow cuts through
/// the ground to the crabs; the beast bursts out and leaps like a fish, slaps flat once on
/// the crabs (the clap), lies a beat, melts into a pool, and he rises out of it
fn abyss(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "wingshot");
    const out = try env.arena.alloc(Canvas, abyss_frames);
    const cx = cx_abyss;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(52);
        const frame: usize = switch (t) {
            0...2 => 0,
            3...6 => 1,
            7...14 => 2,
            else => 3,
        };
        const pose = coat_wings(t, abyss_release);
        const lift = abyss_lift(t);
        const neck = cast.vampire.mark("neck", frame, cx, gy - lift);
        const shoulder = [2]f64{ neck.x - 1, neck.y + 3 };
        const span = float(abyss_full - wings_from);
        const charge = std.math.clamp(float(t -| wings_from) / span, 0, 1);

        // the pool under him: eating the grass while charging, rippling after the plunge
        var pool_rx = charge * 14;
        if (vampire_sets.since(t, abyss_impact)) |a| {
            pool_rx = 14 * (1 - std.math.clamp(float(a) / 14, 0, 1));
        }
        hungry_pool(c.*, cx, pool_rx, t);
        shadow_clouds(c.*, cx, charge, vampire_sets.since(t, abyss_release + 3), t);
        if (t < abyss_full) heavy_charge(c.*, cx, .{ shoulder[0], shoulder[1] }, t, abyss_full);

        // the crabs: they lose him while he is under, are slapped at the clap
        const clapped = vampire_sets.since(t, abyss_clap);
        for (abyss_crabs, 0..) |mx, k| {
            var x = mx;
            var up: f64 = 0;
            if (clapped) |a| {
                const u = std.math.clamp(float(a) / 12, 0, 1);
                const side: f64 = if (mx < clap_x) -1 else 1;
                x += side * vampire_sets.ease_out(u) * (10 + float(k) * 4);
                up = @sin(u * std.math.pi) * (8 + float(k) * 3);
            }
            const lost = t >= abyss_impact + 2 and t < abyss_burst;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = x,
                .gy = gy,
                .lift = up,
                .flip = !(lost and (t / 6 + k) % 2 == 0),
                .hurt = if (clapped) |a| (if (a < 16) @min(2, a / 3) else null) else null,
                .flash = clapped == 0,
                .dark = if (clapped != null) 0.45 else 0,
            });
            if (lost and (t / 4) % 2 == 0) for (0..3) |q| c.put(
                mx - 3 + float(q) * 3,
                gy - 22,
                .sky,
            );
        }

        vampire_sets.focus(c.*, focus_center(t), focus_clear(t), abyss_focus(t), .night, t);

        // him: winged and held, sprung up by the beat, the dart, the plunge
        if (t < abyss_apex) {
            wing(c.*, shoulder, pose, t, true);
            vampire_sets.fx_shadow(c.*, cx, gy, @max(2, 6 - lift / 5));
            try cast.vampire.put(env.arena, c.*, frame, cx, gy - lift, .{});
            wing(c.*, shoulder, pose, t, false);
            vampire_sets.eyes_flare(c.*, cast.vampire.mark("face", frame, cx, gy - lift), t);
        } else if (t < abyss_impact) {
            const top = gy - lift - 26;
            put_inverted(c.*, cast.vampire, 3, cx, top, gy + 1);
            fill_shape(c.*, cx, top, .{ -8, -2, 8, 22 }, Above(Dart){
                .shape = .{ .len = 18 },
                .cut = gy + 1 - top,
            }, 0.08, 1);
            if (t >= abyss_plunge) {
                for (0..4) |k| {
                    var y = top - 4 - float(k % 2) * 3;
                    const x = cx - 4.5 + float(k) * 3;
                    while (y > top - 14) : (y -= 1) c.put(x, y, if (k % 2 == 0) .navy else .ink);
                }
            } else for (0..6) |k| {
                const a = float(k) / 6 * tau + float(t);
                c.put(cx + @cos(a) * 9, top + 8 + @sin(a) * 6, if (k % 2 == 0) .purple else .navy);
            }
        }
        if (vampire_sets.since(t, abyss_impact)) |a| splash(c.*, cx, a, 7, 1);

        // under: the fin races to the crabs
        if (t >= abyss_wake and t < abyss_burst) {
            const u = vampire_sets.ease_in(float(t - abyss_wake) / float(abyss_burst - abyss_wake));
            fin(c.*, vampire_sets.lerp(cx + 6, burst_x, u), t);
        }

        // the leap, the clap, the melt
        if (t >= abyss_burst and t < abyss_rise + 4) {
            const leap = leap_at(t);
            const melt = if (vampire_sets.since(t, abyss_melt)) |a| float(a) / 12 else 0;
            const sink = vampire_sets.ease_in(@min(1, melt)) * 16;
            if (vampire_sets.since(t, abyss_clap)) |a| {
                const spread = std.math.clamp(float(a) / 4, 0, 1);
                hungry_pool(c.*, clap_x, 8 + 12 * spread * (1 - sink / 20), t);
            }
            leaper(c.*, leap.at, leap.leaper, sink, t);
            if (t < abyss_clap) for (0..4) |k| {
                const back = leap_at(t -| (k + 1));
                const tail_x = back.at[0] - 18 - float(k) * 2;
                if (back.at[1] < gy) vampire_sets.puff(c.*, tail_x, back.at[1] + 2, k / 2 + 1);
            };
        }
        if (vampire_sets.since(t, abyss_burst)) |a| splash(c.*, burst_x, a, 11, 1.2);

        // the clap: flash, shock ring, cracks, night thrown out under the body
        if (clapped) |a| {
            if (a < 7) form_fx.loop(
                c.*,
                clap_x,
                gy + 1,
                14 + float(a) * 9,
                3 + float(a) * 2,
                if (a < 2) .snow else .purple,
                if (a < 2) 0 else 2,
                0,
            );
            if (a < 2) form_fx.star(c.*, clap_x + 20, gy - 4, 14, 6, &.{ .snow, .peach, .purple });
            if (a < 2) form_fx.star(c.*, clap_x - 22, gy - 3, 12, 5, &.{ .snow, .peach, .purple });
            if (a < 30) for (0..9) |k| {
                const ang = std.math.pi * (float(k) / 8) + (noise(k, 5) - 0.5) * 0.4;
                const len = @min(float(a) * 3, 12 + noise(k, 6) * 14);
                var d: f64 = 8;
                while (d < 8 + len) : (d += 1) c.put(
                    clap_x + @cos(ang) * d * 1.6,
                    gy + 1 + @sin(ang) * d * 0.25,
                    .ink,
                );
            };
            splash(c.*, clap_x - 12, a, 21, 1.1);
            splash(c.*, clap_x + 12, a, 22, 1.1);
            for (abyss_crabs, 0..) |mx, k| if (a < 16) {
                vampire_sets.spray(c.*, mx, gy - 10, gy, a, 41 + k, 10, -1.6 + float(k) * 0.4, 2.2);
                if (a < 3) vampire_sets.hit(c.*, mx, gy - 10, a, true);
            };
        }

        // back: he rises out of the pool the beast melted into
        if (vampire_sets.since(t, abyss_rise)) |a| {
            const climb = vampire_sets.ease_out(float(a) / 10);
            const frame_back: usize = if (a < 16) 8 else 9;
            const stand_gy = gy + (1 - climb) * 26;
            vampire_sets.fx_shadow(c.*, clap_x, gy, 2 + 4 * climb);
            vampire_sets.body_above(
                c.*,
                cast.vampire,
                frame_back,
                clap_x,
                stand_gy,
                gy + 1,
                null,
                false,
            );
            if (a < 6) ink_burst(c.*, clap_x, gy - 3, a, 33);
            if (a < 26) vampire_sets.eyes_flare(
                c.*,
                cast.vampire.mark("face", frame_back, clap_x, stand_gy),
                t,
            );
        }
    }
    return out;
}

/// the dark focus follows him, the fin, the beast, then him again
fn focus_center(t: usize) [2]f64 {
    if (t < abyss_wake) return .{ cx_abyss, gy - 14 - abyss_lift(t) * 0.5 };
    if (t < abyss_burst) {
        const u = float(t - abyss_wake) / float(abyss_burst - abyss_wake);
        return .{ vampire_sets.lerp(cx_abyss, burst_x, u), gy - 8 };
    }
    const u = std.math.clamp(float(t - abyss_burst) / 15, 0, 1);
    return .{ vampire_sets.lerp(burst_x, clap_x, u), gy - 16 };
}

/// the clear ring: round him, wide enough for the leap and the crabs it slaps
fn focus_clear(t: usize) f64 {
    if (t < abyss_burst) return vampire_sets.focus_pad;
    const u = std.math.clamp(float(t - abyss_burst) / 8, 0, 1);
    return vampire_sets.lerp(vampire_sets.focus_pad, 46, u);
}

const w = vampire_sets.side_w;
const h = vampire_sets.side_h;
const n = vampire_sets.frames;

pub const strips = [_]FormStrip{
    .{ .name = "set_jaws", .frames = n, .make = jaws, .w = w, .h = h },
    .{ .name = "set_jaws_hold", .frames = n, .make = jaws_hold, .w = w, .h = h },
    .{ .name = "set_ladder", .frames = n, .make = ladder, .w = w, .h = h },
    .{ .name = "set_abyss", .frames = abyss_frames, .make = abyss, .w = w, .h = h },
};
