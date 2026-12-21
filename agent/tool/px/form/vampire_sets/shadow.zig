//! set d, the shadow: jaws (light), the heavy ladder: wings, their projectile, the abyss beast

const std = @import("std");
const palette = @import("palette");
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
        if (t >= jaw_run and t < jaw_snap + 2) {
            vampire_sets.eyes_flare(c.*, cast.vampire, point_keys[t], cx, gy);
        }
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
            vampire_sets.eyes_flare(c.*, cast.vampire, frame, cx, gy);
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

/// inside a triangle; a flat one (its corners on a line) holds nothing, else every point of
/// that line, far past its corners, would count as inside
fn triangle(p: [2]f64, a: [2]f64, b: [2]f64, c: [2]f64) bool {
    const area = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]);
    if (@abs(area) < 1e-9) return false;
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
const wings_from = 4;
const stage_full = 18;
const ladder_release = 20;
const ladder_crabs = [_]f64{ 118, 150, 178 };

/// the coat flung open into wings (round 7: "why is the vampire not opening his coat?"): open
/// 0 the coat down his back .. 1 spread; wing 0 a plain hem .. 1 scalloped, fingered; stroke
/// -1 cocked back .. 0 spread and held .. 1 struck forward round him; back 0 struck .. 1 worn
/// again as the coat; ripple the wave running out through the cloth at `phase`; twist the rope
/// it is wound into (rope)
const WingPose = struct {
    open: f64,
    wing: f64,
    stroke: f64,
    back: f64 = 0,
    ripple: f64 = 0,
    phase: f64 = 0,
    twist: f64 = 0,
};

/// the frames from the release: the cock back, the stroke (the crescent leaves at `shot_after`),
/// the struck hold to `struck_until`, then the way back
const shot_after = 2;
const struck_until = 3;

/// the frames the coat takes to unfurl into the wings (round 10: "make the coat to wing part a
/// bit more detailed and slower, it directly shows just the wings": 3 frames popped them in)
const unfurl_frames = 8;

/// how the coat becomes the wings (round 12 picked the whip: "still boring and clipping the
/// ground. use whip as base"), three takes: wave, flung back at shoulder height, a wave running
/// out through the cloth to the tips, then snapped taut; over, whipped up high over his head
/// first, then cracked open back and down; rope, wound into a rope lashed out behind him that
/// cracks at its tip, then unrolls finger by finger, the lining showing in the twist
const Unfurl = enum { wave, over, rope };

/// how the coat is worn again after the stroke (round 12: "why does he hold it weirdly in
/// front of him?"): toss, bunched and thrown up over his head, it falls down his back; turn,
/// he spins once on the spot and the coat whirls round him like a cape, slowing into the coat;
/// fold, the wings fold shut like a bat's, then tuck back over his shoulder and hang
const Back = enum { toss, turn, fold };

/// the frames each way back takes, from the struck hold to the coat on the rig
fn back_frames(back: Back) f64 {
    return switch (back) {
        .toss => 7,
        .turn => 7,
        .fold => 7,
    };
}

/// the near wing stays behind him while the coat still hangs round his back
const near_front_from: f64 = 0.55;

/// the coat stays clear of the grass (round 12: "clipping the ground")
const ground_clear: f64 = 4;

/// the fingers and the scalloped hem cut into the cloth only once it is half spread
fn wing_of(open: f64) f64 {
    return vampire_sets.ease_in_out(std.math.clamp((open - 0.35) / 0.65, 0, 1));
}

/// the coat unfurls into wings held still while charging (no flapping: the wave dies out a few
/// frames after the snap); from `release` one heavy stroke (raised a frame, down in two), then
/// the way back
fn coat_wings(t: usize, release: usize, style: Unfurl, back: Back) WingPose {
    if (t < wings_from) return .{ .open = 0, .wing = 0, .stroke = 0 };
    const since_from = float(t - wings_from);
    const open = @min(1, (since_from + 1) / (unfurl_frames + 1));
    const settled = std.math.clamp((since_from + 1 - (unfurl_frames + 1)) / 4, 0, 1);
    const swell = if (open < 1) @sqrt(@sin(std.math.pi * open)) else 0.55 * (1 - settled);
    const rope_wave = std.math.clamp((open - rope_end) / 0.3, 0, 1);
    var pose = WingPose{
        .open = open,
        .wing = wing_of(open),
        .stroke = 0,
        .ripple = 0.34 * if (style == .rope) @min(swell, rope_wave * 2) else swell,
        .phase = since_from * 1.5,
        .twist = if (style == .rope) 1 - vampire_sets.ease_in_out(rope_wave) else 0,
    };
    if (t < release) return pose;
    const after = t - release;
    pose.ripple = 0;
    pose.twist = 0;
    pose.stroke = switch (after) {
        0 => -1,
        1 => 0.45,
        else => 1,
    };
    pose.back = std.math.clamp(float(after -| struck_until) / back_frames(back), 0, 1);
    if (back == .toss) pose.ripple = 0.3 * @sin(std.math.pi * pose.back);
    return pose;
}

fn near_in_front(pose: WingPose, back: Back) bool {
    if (pose.back > 0) return switch (back) {
        .toss => pose.back < 0.3,
        .turn => true,
        .fold => pose.back < 0.5,
    };
    return pose.stroke <= 0 and pose.open >= near_front_from;
}

/// a wing's points round the shoulder: the wrist (a short arm), four finger tips top to bottom
/// and the hem where the membrane meets the body (round 7: "a bigger wing area, not so huge
/// arms"); the coat hangs down his back, spread it is a broad membrane from above his head
/// down to the old hem, cocked back before the stroke, struck a fan thrown forward round him
/// (each finger turned about as far, so the fan keeps its shape through the stroke)
/// hanging it is the rig's closed coat: the collar up behind his head, the back down to the hem
const wing_hang = [6][2]f64{
    .{ -4, -12 }, .{ -6, -7 }, .{ -7, -2 }, .{ -7, 3 }, .{ -7, 7 }, .{ -1, 9 },
};
const wing_spread = [6][2]f64{
    .{ -6, -9 }, .{ -14, -22 }, .{ -26, -16 }, .{ -31, -4 }, .{ -26, 8 }, .{ -6, 15 },
};
const wing_cocked = [6][2]f64{
    .{ -9, -6 }, .{ -21, -16 }, .{ -30, -6 }, .{ -30, 7 }, .{ -22, 16 }, .{ -6, 15 },
};
const wing_struck = [6][2]f64{
    .{ 7, 4 }, .{ 15, 10 }, .{ 21, 2 }, .{ 21, -7 }, .{ 14, -13 }, .{ 4, 14 },
};

/// wave: the coat flung straight back at shoulder height, half way through the fling
const wing_streamed = [6][2]f64{
    .{ -9, -9 }, .{ -22, -13 }, .{ -29, -8 }, .{ -31, -2 }, .{ -26, 4 }, .{ -6, 11 },
};
/// over: the coat whipped up high over his head, a tall narrow sheet
const wing_raised = [6][2]f64{
    .{ -4, -11 }, .{ 0, -30 }, .{ -9, -31 }, .{ -17, -27 }, .{ -21, -19 }, .{ -3, 10 },
};
/// rope: the coat wound into a rope lashed out behind him, longer than the spread
const wing_rope = [6][2]f64{
    .{ -12, -7 }, .{ -33, -7 }, .{ -35, -6 }, .{ -36, -5 }, .{ -34, -4 }, .{ -9, -4 },
};
/// the open fraction where the rope is out and cracks, and where each finger unrolls
const rope_end: f64 = 0.4;
const rope_unroll = [6]f64{ 0.4, 0.4, 0.48, 0.56, 0.64, 0.64 };
const rope_unroll_len: f64 = 0.32;
/// the lag of each point behind the wrist, so the hem trails as a wave
const whip_lag = [6]f64{ 0, 0.07, 0.14, 0.2, 0.26, 0.26 };

/// toss: thrown up over his head, bunched, the hem still at his back
const wing_tossed = [6][2]f64{
    .{ -3, -13 }, .{ -6, -29 }, .{ -10, -28 }, .{ -13, -26 }, .{ -15, -23 }, .{ -3, 6 },
};
/// fold: the fingers closed along the wrist's line, each a little longer and lower
const fold_reach = [6]f64{ 10, 20, 22, 24, 25, 8 };
const fold_fan = [6]f64{ 0, -0.16, -0.05, 0.06, 0.17, 0.6 };
/// the closed wing first stands up over his shoulder, then tucks back down his back
const fold_up_angle: f64 = -1.1;
const fold_back_angle: f64 = -2.3;

/// a point turned round the shoulder by `u` from `from` to `to` (the short way), its reach
/// eased along; past 1 it overshoots
fn turn(from: [2]f64, to: [2]f64, u: f64) [2]f64 {
    const a0 = std.math.atan2(from[1], from[0]);
    var a1 = std.math.atan2(to[1], to[0]);
    if (@abs(a1 - a0) > std.math.pi) a1 += if (a1 < a0) tau else -tau;
    const r0 = std.math.hypot(from[0], from[1]);
    const r = r0 + (std.math.hypot(to[0], to[1]) - r0) * @min(1, u);
    const a = a0 + (a1 - a0) * u;
    return .{ @cos(a) * r, @sin(a) * r };
}

/// eased out past 1 and back (a cloth snapping taut)
fn back_out(u: f64) f64 {
    const v = std.math.clamp(u, 0, 1) - 1;
    return 1 + 2.4 * v * v * v + 1.4 * v * v;
}

/// a wing point while the coat unfurls (`open` below 1), hanging at 0
fn unfurled(style: Unfurl, k: usize, open: f64, to: [2]f64) [2]f64 {
    const hang = wing_hang[k];
    switch (style) {
        .wave, .over => {
            const via = if (style == .wave) wing_streamed[k] else wing_raised[k];
            const out: f64 = if (style == .wave) 0.4 else 0.45;
            const u = std.math.clamp((open - whip_lag[k]) / (1 - whip_lag[k]), 0, 1);
            if (u < out) return turn(hang, via, vampire_sets.ease_out(u / out));
            return turn(via, to, back_out((u - out) / (1 - out)));
        },
        .rope => {
            const rope = wing_rope[k];
            if (open < rope_end) return turn(hang, rope, vampire_sets.ease_out(open / rope_end));
            return turn(rope, to, back_out((open - rope_unroll[k]) / rope_unroll_len));
        },
    }
}

/// the fold's point `k` with the closed wing pointing along `angle` round the shoulder
fn folded(k: usize, angle: f64) [2]f64 {
    const a = angle + fold_fan[k];
    return .{ @cos(a) * fold_reach[k], @sin(a) * fold_reach[k] };
}

/// a wing point on the way back from the struck fan (`u` 0) to the hanging coat (1)
fn worn(back: Back, k: usize, u: f64) [2]f64 {
    const struck = wing_struck[k];
    switch (back) {
        .toss => {
            if (u < 0.5) return turn(struck, wing_tossed[k], vampire_sets.ease_out(u / 0.5));
            return turn(wing_tossed[k], wing_hang[k], back_out((u - 0.5) / 0.5));
        },
        .turn => return struck,
        .fold => {
            const up = fold_up_angle;
            if (u < 0.35) return turn(struck, folded(k, up), vampire_sets.ease_out(u / 0.35));
            if (u < 0.75) {
                const v = vampire_sets.ease_in_out((u - 0.35) / 0.4);
                return folded(k, vampire_sets.lerp(up, fold_back_angle, v));
            }
            return turn(folded(k, fold_back_angle), wing_hang[k], back_out((u - 0.75) / 0.25));
        },
    }
}

/// the stroke turns each point round the shoulder (over the top, never straight across the
/// body)
fn swing(from: [2]f64, to: [2]f64, u: f64, over_top: bool) [2]f64 {
    const a0 = std.math.atan2(from[1], from[0]);
    var a1 = std.math.atan2(to[1], to[0]);
    if (over_top and a1 < a0) a1 += tau;
    if (!over_top and @abs(a1 - a0) > std.math.pi) a1 += if (a1 < a0) tau else -tau;
    const a = vampire_sets.lerp(a0, a1, u);
    const r = vampire_sets.lerp(std.math.hypot(from[0], from[1]), std.math.hypot(to[0], to[1]), u);
    return .{ @cos(a) * r, @sin(a) * r };
}

/// the wave's turn round the shoulder at reach `r`: none at the root, growing to the tips, a
/// crest running outward as `phase` grows
fn bend(pose: WingPose, r: f64) f64 {
    return pose.ripple * (r / 30) * @sin(r * 0.32 - pose.phase);
}

/// a point round the shoulder turned by the wave
fn rippled(pose: WingPose, shoulder: [2]f64, p: [2]f64) [2]f64 {
    const d = [2]f64{ p[0] - shoulder[0], p[1] - shoulder[1] };
    const a = bend(pose, std.math.hypot(d[0], d[1]));
    return .{
        shoulder[0] + d[0] * @cos(a) - d[1] * @sin(a),
        shoulder[1] + d[0] * @sin(a) + d[1] * @cos(a),
    };
}

const Skeleton = struct { shoulder: [2]f64, points: [6][2]f64 };

/// the far wing turned up behind the near one, so both read (a v of two wings)
const far_turn: f64 = 0.42;

fn wing_skeleton(
    shoulder: [2]f64,
    pose: WingPose,
    style: Unfurl,
    back: Back,
    far: bool,
) Skeleton {
    var out: Skeleton = .{ .shoulder = shoulder, .points = undefined };
    for (&out.points, 0..) |*p, k| {
        const s0 = wing_spread[k];
        const k0 = wing_struck[k];
        const finger = if (pose.stroke < 0)
            swing(s0, wing_cocked[k], -pose.stroke, false)
        else
            swing(s0, k0, pose.stroke, true);
        const hem = [2]f64{ vampire_sets.lerp(s0[0], k0[0], @max(0, pose.stroke)), s0[1] };
        const flung = if (k == 5) hem else finger;
        const held = if (pose.open >= 1) flung else unfurled(style, k, pose.open, flung);
        var q = if (pose.back > 0) worn(back, k, pose.back) else held;
        if (far and k < 5) {
            const lift = far_turn * pose.open * (1 - pose.back);
            q = .{ q[0] * @cos(lift) - q[1] * @sin(lift), q[0] * @sin(lift) + q[1] * @cos(lift) };
        }
        p.* = .{ shoulder[0] + q[0], @min(gy - ground_clear, shoulder[1] + q[1]) };
    }
    return out;
}

const Membrane = struct {
    sk: Skeleton,
    scallop: f64,
    pose: WingPose,

    fn in(m: Membrane, dx: f64, dy: f64) bool {
        const s = m.sk.shoulder;
        const a = -bend(m.pose, std.math.hypot(dx, dy));
        const p = [2]f64{
            s[0] + dx * @cos(a) - dy * @sin(a),
            s[1] + dx * @sin(a) + dy * @cos(a),
        };
        const q = m.sk.points;
        var inside = triangle(p, s, q[0], q[5]);
        for (1..5) |k| inside = inside or triangle(p, q[0], q[k], q[k + 1]);
        if (!inside) return false;
        if (m.scallop <= 0) return true;
        for (1..4) |k| {
            const from = q[k];
            const to = q[k + 1];
            const mid = [2]f64{ (from[0] + to[0]) / 2, (from[1] + to[1]) / 2 };
            const out = [2]f64{ mid[0] - q[0][0], mid[1] - q[0][1] };
            const len = @max(0.001, std.math.hypot(out[0], out[1]));
            const half = std.math.hypot(to[0] - from[0], to[1] - from[1]) / 2;
            const center = [2]f64{
                mid[0] + out[0] / len * half * 0.5,
                mid[1] + out[1] / len * half * 0.5,
            };
            const bite = half * 0.9 * m.scallop;
            if (std.math.hypot(p[0] - center[0], p[1] - center[1]) < bite) return false;
        }
        return true;
    }
};

/// the scallops close as the coat is bunched, folded or worn again
fn scallop_of(pose: WingPose, back: Back) f64 {
    if (pose.back <= 0) return pose.wing;
    const shut: f64 = switch (back) {
        .toss => 0.35,
        .turn => 0.2,
        .fold => 0.3,
    };
    return pose.wing * (1 - std.math.clamp(pose.back / shut, 0, 1));
}

/// the opened coat as a wing: one broad membrane of night, its hem scalloped deep between the
/// pointed fingers; the near wing lit purple along its leading edge (shoulder, wrist, top
/// finger), navy folds that become its fingers as it spreads, a snow thumb claw at the wrist, a
/// navy rim; the coat's wine lining shows (round 11 pick): a trim turned out along the near
/// wing's edges and the far wing's inside, bands of it where the rope twists; struck, wind
/// arcs off the tips and grass
/// thrown
fn wing(
    c: Canvas,
    shoulder: [2]f64,
    pose: WingPose,
    style: Unfurl,
    back: Back,
    t: usize,
    far: bool,
) void {
    if (pose.open <= 0 or pose.back >= 1) return;
    if (back == .turn and pose.back > 0) return;
    const sk = wing_skeleton(shoulder, pose, style, back, far);
    const q = sk.points;
    const shape = Membrane{ .sk = sk, .scallop = scallop_of(pose, back), .pose = pose };
    const inside: palette.Color = if (far) .wine else .ink;
    var py = @floor(shoulder[1] - 34);
    while (py <= gy - ground_clear + 1) : (py += 1) {
        var px = @floor(shoulder[0] - 40);
        while (px <= shoulder[0] + 32) : (px += 1) {
            const dx = px - shoulder[0];
            const dy = py - shoulder[1];
            if (!shape.in(dx, dy)) continue;
            const rim = !shape.in(dx, dy - 1) or !shape.in(dx, dy + 1) or
                !shape.in(dx + 1, dy) or !shape.in(dx - 1, dy);
            const leading = capsule(px, py, shoulder, q[0], 0.8) or
                capsule(px, py, q[0], q[1], 0.8);
            const edge: palette.Color = if (leading and !far) .purple else .navy;
            const near_edge = !shape.in(dx - 2, dy) or !shape.in(dx + 2, dy) or
                !shape.in(dx, dy - 2) or !shape.in(dx, dy + 2);
            const lined = near_edge and !far and pose.back < 0.5;
            const band = pose.twist > 0.05 and
                @mod(dx * 0.8 + dy * 1.4 + float(t) * 2, 5) < 2.2 * pose.twist;
            const fill: palette.Color = if (lined or band) .wine else inside;
            c.put(px, py, if (rim) edge else fill);
        }
    }
    if (far) return;

    // the coat's folds hang from the shoulder; spread they gather at the wrist as its fingers
    const root = [2]f64{
        vampire_sets.lerp(shoulder[0], q[0][0], pose.wing),
        vampire_sets.lerp(shoulder[1], q[0][1], pose.wing),
    };
    for (q[2..5]) |tip| {
        var s: f64 = 0.15;
        while (s <= 0.85) : (s += 0.07) {
            const fold = rippled(pose, shoulder, .{
                vampire_sets.lerp(root[0], tip[0], s),
                vampire_sets.lerp(root[1], tip[1], s),
            });
            const on = shape.in(fold[0] - shoulder[0], fold[1] - shoulder[1]);
            if (on) c.put(fold[0], fold[1], .navy);
        }
    }
    const thumb = rippled(pose, shoulder, q[0]);
    c.put(thumb[0], thumb[1] - 1, .snow);
    if (pose.back == 0 and pose.open < 1) unfurl_fx(c, shoulder, q, pose, style);
    if (pose.stroke > 0.9 and pose.back < 0.15) {
        for (q[1..4], 0..) |tip, k| {
            var s: f64 = -1;
            while (s <= 1) : (s += 0.5) c.put(
                tip[0] + 3 + @abs(s) * 1.5,
                tip[1] + s * 3,
                if (k == 1) .navy else .purple,
            );
        }
        for (0..5) |k| c.put(
            shoulder[0] - 6 + float(k) * 6,
            gy - float((t + k) % 3),
            if (k % 2 == 0) .lime else .green,
        );
    }
}

/// the crack of air off the tips as the cloth snaps taut (wave, over) or as the rope's end
/// cracks (rope): a small arc of snow and sky past each tip, along its reach
fn unfurl_fx(c: Canvas, shoulder: [2]f64, q: [6][2]f64, pose: WingPose, style: Unfurl) void {
    const step = 1.0 / float(unfurl_frames + 1);
    const at: f64 = switch (style) {
        .wave => 0.7,
        .over => 0.74,
        .rope => rope_end,
    };
    if (pose.open < at or pose.open >= at + step) return;
    const tips = if (style == .rope) q[2..3] else q[1..4];
    for (tips, 0..) |tip_at, k| {
        const tip = rippled(pose, shoulder, tip_at);
        const out = [2]f64{ tip[0] - shoulder[0], tip[1] - shoulder[1] };
        const len = @max(0.001, std.math.hypot(out[0], out[1]));
        const dir = [2]f64{ out[0] / len, out[1] / len };
        const size: f64 = if (style == .rope) 2.5 else 1.5;
        var s: f64 = -size;
        while (s <= size) : (s += 1) c.put(
            tip[0] + dir[0] * (3 - @abs(s) * 0.6) - dir[1] * s,
            tip[1] + dir[1] * (3 - @abs(s) * 0.6) + dir[0] * s,
            if (k == 1 or style == .rope) .snow else .sky,
        );
        if (style == .rope) for (0..4) |m| {
            const a = float(m) * tau / 4 + 0.4;
            const x = tip[0] + dir[0] * 4 + @cos(a) * 4;
            c.put(x, tip[1] + dir[1] * 4 + @sin(a) * 3, .sky);
        };
    }
}

/// turn: the coat whirled round him as he spins, a cape flared from his shoulders into a cone,
/// its hem lifted by the spin, the folds and the scallops of the hem running round it; `front`
/// draws the near side over him, else the far side and the lining inside it behind him
fn whirl(c: Canvas, shoulder: [2]f64, u: f64, front: bool) void {
    const slow = vampire_sets.ease_out(u);
    const rx = vampire_sets.lerp(16, 6, vampire_sets.ease_in_out(u));
    const ry = rx * 0.4;
    const rw: f64 = 3.5;
    const cx = shoulder[0] - 1;
    const top = shoulder[1] - 1;
    const hem = gy - 1 - ry - (rx - 6) * 0.2;
    const spin = slow * tau * 1.25;
    const Cone = struct {
        cx: f64,
        top: f64,
        hem: f64,
        rx: f64,
        ry: f64,
        rw: f64,
        spin: f64,

        /// the hem's drop at `x`: the scallops between the fingers, running round as it spins
        fn hem_at(k: @This(), x: f64, far: bool) f64 {
            const across = std.math.clamp((x - k.cx) / k.rx, -1, 1);
            const round = @sqrt(1 - across * across);
            const angle = std.math.acos(across) * (if (far) @as(f64, -1) else 1);
            const scallop = 1.8 * @max(0, @cos(6 * (angle - k.spin)));
            return k.hem + (if (far) -k.ry else k.ry) * round - scallop;
        }

        fn side(k: @This(), x: f64, y: f64) bool {
            const s = std.math.clamp((y - k.top) / (k.hem - k.top), 0, 1);
            return @abs(x - k.cx) <= flare(k.rw, k.rx, s) and y >= k.top and y <= k.hem;
        }

        fn near(k: @This(), x: f64, y: f64) bool {
            const below = y > k.hem and @abs(x - k.cx) <= k.rx;
            return (k.side(x, y) or below) and y <= k.hem_at(x, false);
        }

        fn lining(k: @This(), x: f64, y: f64) bool {
            return @abs(x - k.cx) <= k.rx and y >= k.hem_at(x, true) and y <= k.hem_at(x, false);
        }
    };
    const cone = Cone{
        .cx = cx,
        .top = top,
        .hem = hem,
        .rx = rx,
        .ry = ry,
        .rw = rw,
        .spin = spin,
    };
    var py = @floor(top);
    while (py <= gy) : (py += 1) {
        var px = @floor(cx - rx - 1);
        while (px <= cx + rx + 1) : (px += 1) {
            if (front) {
                if (!cone.near(px, py)) continue;
                const lit = !cone.near(px - 1, py) and px < cx;
                const rim = !cone.near(px + 1, py) or !cone.near(px, py + 1);
                const trim = !cone.near(px, py + 2);
                const s = std.math.clamp((py - top) / (hem - top), 0, 1);
                const across = std.math.clamp((px - cx) / flare(rw, rx, s), -1, 1);
                const fold = @abs(@sin(6 * (std.math.acos(across) - spin) / 2)) < 0.2;
                const color: palette.Color = blk: {
                    if (lit) break :blk .purple;
                    if (rim or fold) break :blk .navy;
                    if (trim) break :blk .wine;
                    break :blk .ink;
                };
                c.put(px, py, color);
            } else {
                const lining = cone.lining(px, py);
                if (!lining and !cone.side(px, py)) continue;
                const far_hem = lining and !cone.lining(px, py - 1);
                const color: palette.Color = blk: {
                    if (far_hem) break :blk .navy;
                    if (lining) break :blk .wine;
                    break :blk .ink;
                };
                c.put(px, py, color);
            }
        }
    }
}

/// the cape's half width down from the shoulders (`s` 0) to the hem (1): a bell, narrow at
/// the top, flared at the hem
fn flare(top: f64, hem: f64, s: f64) f64 {
    return top + (hem - top) * std.math.pow(f64, s, 1.5);
}

/// turn: him seen from the front, the left and the back as he spins (`u` the way back), else
/// null (his own side frames)
fn turn_rig(turned: [3]Rig, u: f64) ?Rig {
    if (u <= 0.1 or u >= 0.55) return null;
    return turned[@min(2, @as(usize, @intFromFloat((u - 0.1) / 0.15)))];
}

/// the stroke's smear: the arc the wing's fingers sweep through this frame, round the shoulder
/// at their reach, purple at the front, navy behind; the crescent leaves along it
fn stroke_smear(c: Canvas, shoulder: [2]f64, from: f64, to: f64) void {
    const p0 = swing(wing_spread[2], wing_struck[2], @max(0, from), true);
    const p1 = swing(wing_spread[2], wing_struck[2], to, true);
    const a0 = std.math.atan2(p0[1], p0[0]);
    var a1 = std.math.atan2(p1[1], p1[0]);
    if (a1 < a0) a1 += tau;
    var a = a0;
    while (a <= a1) : (a += 0.04) {
        const front = (a - a0) / @max(0.001, a1 - a0);
        for (0..3) |k| {
            const r = crescent_r - float(k) * 1.5;
            const x = shoulder[0] + @cos(a) * r;
            const y = shoulder[1] + @sin(a) * r * crescent_squash;
            if (y > gy + 1 or !Canvas.keep_at(x, y, 0.4 + front * 0.6)) continue;
            c.put(x, y, if (k == 0 and front > 0.6) .purple else .navy);
        }
    }
}

/// shadow clouds (round 7: "smaller particles not baked to the player"): specks and little
/// puffs of night born loose in the air behind and above him, each at its own spot, rising and
/// drifting back as they fade, more as the charge grows; at the stroke they are swept forward
/// into the throw and thin out
fn shadow_clouds(c: Canvas, cx: f64, charge: f64, swept: ?usize, t: usize) void {
    const count: usize = @intFromFloat(@round(charge * 26));
    for (0..count) |k| {
        const life: usize = 12 + k % 6;
        const age = (t + k * 5) % life;
        const round = (t + k * 5) / life;
        const u = float(age) / float(life);
        var x = cx - 6 - noise(k, round) * 34 - float(age) * 0.35;
        var y = gy - 3 - noise(k + 11, round) * 30 - float(age) * 0.5;
        var keep = 1 - u * 0.8;
        if (swept) |a| {
            const s = float(a);
            x += s * s * 0.9 + s * 2;
            y += (gy - 14 - y) * @min(1, s / 5);
            keep *= 1 - std.math.clamp(s / 6, 0, 1);
        }
        if (keep <= 0.05 or !Canvas.keep_at(float(k), float(round), keep + 0.1)) continue;
        if (k % 4 == 0 and u < 0.5) {
            vampire_sets.puff(c, x, y, 1 + @as(usize, @intFromBool(u > 0.25)));
            continue;
        }
        const shades = [_]palette.Color{ .purple, .navy, .ink };
        const color = shades[@as(usize, @intFromBool(u >= 0.3)) + @intFromBool(u >= 0.65)];
        c.put(x, y, color);
        if (k % 3 == 0 and u < 0.6) c.put(x + 1, y, .ink);
    }
}

const shard_count = 7;
/// the crescent leaves along the stroke's arc: its radius round the shoulder, squashed flat
const crescent_r: f64 = 22;
const crescent_squash: f64 = 0.72;

/// the crescent's front `age` frames after the throw: fast out of the stroke, slowing a little
fn shard_front(age: usize) f64 {
    return float(age) * 7 - float(age * age) * 0.06;
}

/// the fragmented crescent (picked round 6, "a bit more shadowy"): the stroke's arc torn off the
/// wing (round 7: aligned with the stroke), seven thick ink shards with gaps, a purple lit front
/// edge, each wobbling and drifting apart as it flies and trailing smoke of night that rises;
/// it passes through every crab; past 18 frames the shards fly apart and burst into smoke
fn shards(c: Canvas, shoulder: [2]f64, age: usize, t: usize) void {
    const center = [2]f64{ shoulder[0] + shard_front(age), shoulder[1] };
    const apart = float(age) * 0.18;
    for (0..shard_count) |k| {
        const mid = (float(k) / float(shard_count - 1) - 0.5) * 2.1;
        const scatter = if (age > 18) float(age - 18) else 0;
        const wobble = (noise(k, t / 2) - 0.5) * apart;
        const drift_x = scatter * (1.5 + noise(k, 9) * 2);
        const drift_y = scatter * mid * 2.2 + scatter * scatter * 0.06;
        const rr = crescent_r + wobble + @abs(mid) * apart;
        const head = [2]f64{
            center[0] + @cos(mid) * rr + drift_x,
            center[1] + @sin(mid) * rr * crescent_squash + drift_y,
        };
        if (age > 0) for (0..3) |m| {
            const back = float(m + 1) * 4.5 + float(t % 2);
            const rise = float(m) * 1.2;
            if (scatter < 4) vampire_sets.puff(c, head[0] - back - 2, head[1] - rise, m);
        };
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
                const y = center[1] + @sin(a) * (rr + d) * crescent_squash + drift_y;
                if (y > gy + 1) continue;
                const edge = d > -0.5;
                const lit: palette.Color = if (@abs(a - mid) < 0.04 and age < 6) .snow else .purple;
                const body: palette.Color = if (d < -thick + 1) .navy else .ink;
                c.put(x, y, if (edge) lit else body);
            }
        }
    }
}

/// the rig frames a strip frame shows: the grip, the fling, the hold, the draw, the stroke and
/// its follow through, then the way back's own (the toss throws his arms back with the coat;
/// the coat is on the rig from the frame the way back ends, release + struck_until + its frames)
fn ladder_keys(comptime back: Back) [vampire_sets.frames]u8 {
    const strike = [_][2]u8{ .{ 0, 2 }, .{ 1, 2 }, .{ 2, 2 }, .{ 3, 14 }, .{ 4, 1 }, .{ 5, 2 } };
    const stand = [_][2]u8{ .{ 9, 2 }, .{ 10, 21 } };
    const way_back = switch (back) {
        .toss => [_][2]u8{ .{ 6, 2 }, .{ 2, 3 }, .{ 7, 2 }, .{ 8, 6 } },
        .turn => [_][2]u8{ .{ 6, 2 }, .{ 7, 5 }, .{ 8, 6 }, .{ 8, 0 } },
        .fold => [_][2]u8{ .{ 6, 2 }, .{ 7, 5 }, .{ 8, 6 }, .{ 8, 0 } },
    };
    return vampire_sets.timeline(&(strike ++ way_back ++ stand));
}

/// the shadow's heavy below level 3: he takes the coat at the chest and flings it open, it
/// becomes the wings and holds still while clouds of night gather in the air behind him; let
/// go and the wings strike forward once, the crescent torn off the stroke, the clouds swept in;
/// then the coat is worn again (`back`)
fn ladder(env: Env, style: Unfurl, comptime back: Back) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "wingshot");
    const turned = [3]Rig{
        try env.rig("set_turn_down", Env.vampire_spec),
        try env.rig("set_turn_left", Env.vampire_spec),
        try env.rig("set_turn_up", Env.vampire_spec),
    };
    const keys = ladder_keys(back);
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 44;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(51);
        const pose = coat_wings(t, ladder_release, style, back);
        const spun = if (back == .turn) turn_rig(turned, pose.back) else null;
        const body = spun orelse cast.vampire;
        const frame: usize = if (spun != null) 0 else keys[t];
        const neck = body.mark("neck", frame, cx, gy);
        const shoulder = [2]f64{ neck.x - 1, neck.y + 3 };
        const hand_mark = cast.vampire.mark("hand", keys[t], cx, gy);
        const span = float(stage_full - wings_from);
        const charge = std.math.clamp(float(t -| wings_from) / span, 0, 1);
        const whirling = back == .turn and pose.back > 0 and pose.back < 1;
        shadow_clouds(c.*, cx, charge, vampire_sets.since(t, ladder_release + 1), t);
        heavy_charge(c.*, cx, .{ hand_mark.x, hand_mark.y }, t, stage_full + 1);
        wing(c.*, shoulder, pose, style, back, t, true);
        const near_front = near_in_front(pose, back);
        if (!near_front) wing(c.*, shoulder, pose, style, back, t, false);
        if (whirling) whirl(c.*, shoulder, pose.back, false);

        for (ladder_crabs, 0..) |mx, k| {
            const hit_age = ladder_struck(k, t, shoulder[0]);
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx,
                .gy = gy,
                .hurt = if (hit_age) |a| (if (a < 8) a / 3 else null) else null,
                .flash = hit_age == 0,
                .dark = if (hit_age != null) 0.25 else 0,
            });
            if (hit_age) |a| {
                if (a < 12) vampire_sets.spray(c.*, mx - 3, gy - 9, gy, a, 23 + k, 7, -1.4, 1.7);
                if (a < 9) ink_burst(c.*, mx - 2, gy - 8, a, k + 13);
                if (a < 3) vampire_sets.hit(c.*, mx - 4, gy - 10, a, true);
            }
        }
        try body.put(env.arena, c.*, frame, cx, gy, .{});
        if (near_front) wing(c.*, shoulder, pose, style, back, t, false);
        if (whirling) whirl(c.*, shoulder, pose.back, true);
        if (t >= wings_from and spun == null) {
            vampire_sets.eyes_flare(c.*, cast.vampire, frame, cx, gy);
        }
        if (vampire_sets.since(t, stage_full)) |a| if (a < 2) {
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
        if (t == ladder_release + 1 or t == ladder_release + 2) stroke_smear(
            c.*,
            shoulder,
            coat_wings(t - 1, ladder_release, style, back).stroke,
            pose.stroke,
        );
        const age = vampire_sets.since(t, ladder_release + shot_after) orelse continue;
        shards(c.*, shoulder, age, t);
    }
    return out;
}

/// the frames since the crescent struck crab `k`, or null
fn ladder_struck(k: usize, t: usize, from_x: f64) ?usize {
    const age = vampire_sets.since(t, ladder_release + shot_after) orelse return null;
    var at: usize = 0;
    while (at <= age) : (at += 1) {
        if (from_x + crescent_r + shard_front(at) >= ladder_crabs[k] - 8) return age - at;
    }
    return null;
}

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

/// the shadow beast of the abyss (round 6: "it should leap out like a fish clapping once on
/// the ground"): a long sleek body of night round a spine of points from the forked tail fin
/// to the snout, a horned wolfish head with open jaws, spines down the back, forelegs reaching;
/// the spine lies on the beast's own path through the air (round 12: "the jump is still
/// uncanny"), so it turns as it flies and never pivots round a point
const Beast = struct {
    /// the spine from the tail (0) to the snout (last), screen px
    spine: [count][2]f64,
    jaw: f64,

    const count = 13;
    /// between two spine points: the body is 48 px long
    const gap: f64 = 4;
    /// round 8: "the fish like beast could be a bit fatter"
    const radii = [count]f64{ 1, 1.9, 3, 4.3, 5.8, 7, 7.8, 7.3, 5.6, 4.5, 5.4, 4.6, 2.8 };

    const Frame = struct { at: [2]f64, along: [2]f64 };

    /// the spine's point and heading at `u` (-1 the tail .. 1 the snout)
    fn frame(b: Beast, u: f64) Frame {
        const f = std.math.clamp((u + 1) / 2 * (count - 1), 0, count - 1);
        const k = @min(count - 2, @as(usize, @intFromFloat(f)));
        const s = f - float(k);
        const from = b.spine[k];
        const to = b.spine[k + 1];
        const d = [2]f64{ to[0] - from[0], to[1] - from[1] };
        const len = @max(0.001, std.math.hypot(d[0], d[1]));
        return .{
            .at = .{ from[0] + d[0] * s, from[1] + d[1] * s },
            .along = .{ d[0] / len, d[1] / len },
        };
    }

    /// a point `dx` ahead along the spine at `u` and `dy` below it
    fn local(b: Beast, u: f64, dx: f64, dy: f64) [2]f64 {
        const f = b.frame(u);
        return .{
            f.at[0] + f.along[0] * dx - f.along[1] * dy,
            f.at[1] + f.along[1] * dx + f.along[0] * dy,
        };
    }

    /// the lower jaw's tip, the beast's lowest point head down
    fn jaw_tip(b: Beast) [2]f64 {
        return b.local(head_u, 9, 2 + b.jaw * 5);
    }

    fn in(b: Beast, x: f64, y: f64) bool {
        for (0..count - 1) |k| {
            const r = (radii[k] + radii[k + 1]) / 2;
            if (capsule(x, y, b.spine[k], b.spine[k + 1], r)) return true;
        }
        const p = [2]f64{ x, y };
        const tail = b.spine[0];
        const fork = b.local(-1, -3, 0);
        if (triangle(p, tail, b.local(-1, -8, -7), fork)) return true;
        if (triangle(p, tail, b.local(-1, -7, 6), fork)) return true;
        for (0..5) |k| {
            const u = -0.45 + float(k) * 0.2;
            const top = radii[@intFromFloat((u + 1) / 2 * (count - 1))] - 0.5;
            const tall = 3.5 - @abs(u - 0.05) * 2;
            const spike = [3][2]f64{
                b.local(u, -2, -top + 1), b.local(u, 1.5, -top + 1), b.local(u, -4, -top - tall),
            };
            if (triangle(p, spike[0], spike[1], spike[2])) return true;
        }
        if (capsule(x, y, b.local(head_u, -1, -3), b.local(head_u, -7, -8), 1.1)) return true;
        if (capsule(x, y, b.local(head_u, 3, 2), b.jaw_tip(), 1.4)) return true;
        for (0..2) |k| {
            const reach = float(k) * 3;
            const foreleg = [2][2]f64{
                b.local(chest_u, -reach, 4), b.local(chest_u, 7 - reach, 10),
            };
            if (capsule(x, y, foreleg[0], foreleg[1], 1.4)) return true;
        }
        return false;
    }

    /// where the head and the chest sit along the spine
    const head_u: f64 = 0.78;
    const chest_u: f64 = 0.25;
};

/// the beast with its eyes, fangs, claws and the vampire's eyes faint in its chest, cut at
/// `cut` (the ground, or lower as it sinks)
fn beast(c: Canvas, b: Beast, cut: f64, t: usize) void {
    var box = [4]f64{ b.spine[0][0], b.spine[0][1], b.spine[0][0], b.spine[0][1] };
    for (b.spine) |p| box = .{
        @min(box[0], p[0]), @min(box[1], p[1]), @max(box[2], p[0]), @max(box[3], p[1]),
    };
    fill_shape(c, 0, 0, .{ box[0] - 14, box[1] - 14, box[2] + 14, box[3] + 14 }, Above(Beast){
        .shape = b,
        .cut = cut,
    }, 0.12, 1);
    for (0..3) |k| {
        const eye = b.local(Beast.head_u, float(k) * 1.6, -1.5 + float(k % 2) * 0.5);
        if (eye[1] <= cut - 1) c.put(eye[0], eye[1], .red);
    }
    var f: f64 = 3;
    while (f <= 8) : (f += 2) {
        const top = b.local(Beast.head_u, f, 2.5);
        const bottom = b.local(Beast.head_u, f, 3 + b.jaw * 4);
        if (top[1] <= cut - 1) c.put(top[0], top[1], .snow);
        if (bottom[1] <= cut - 1) c.put(bottom[0], bottom[1], .snow);
    }
    for (0..2) |k| {
        const claw = b.local(Beast.chest_u, 7 - float(k) * 3, 10.5);
        if (claw[1] <= cut) c.put(claw[0], claw[1], .snow);
    }
    const heart = b.local(Beast.chest_u, 0, 0);
    if (heart[1] <= cut - 1 and (t / 3) % 4 != 0) {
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

/// the vampire folded into his wings for the dive: a sleek dart of night, head first along
/// `angle`, rounded at the head, the two wing tips flared out at the tail
const Dart = struct {
    angle: f64,
    /// the dive's dart; wrapped standing it is his height
    len: f64 = 22,

    fn local(d: Dart, dx: f64, dy: f64) [2]f64 {
        const along = dx * @cos(d.angle) + dy * @sin(d.angle);
        return .{ (along + d.len / 2) / d.len, -dx * @sin(d.angle) + dy * @cos(d.angle) };
    }

    fn in(d: Dart, dx: f64, dy: f64) bool {
        const p = d.local(dx, dy);
        if (p[0] < 0 or p[0] > 1) return false;
        if (@abs(p[1]) <= 5 * @sin(std.math.pi * std.math.pow(f64, p[0], 0.7))) return true;
        const spike = (0.24 - p[0]) * 28;
        return p[0] < 0.24 and @abs(p[1]) <= spike and @abs(p[1]) >= spike - 2;
    }

    fn at_head(d: Dart, at: [2]f64, back: f64) [2]f64 {
        const r = d.len / 2 - back;
        return .{ at[0] + @cos(d.angle) * r, at[1] + @sin(d.angle) * r };
    }

    /// the dart cut at the ground, his pale hair at the head, an eye on the face side
    fn draw(d: Dart, c: Canvas, at: [2]f64) void {
        fill_shape(c, at[0], at[1], .{ -14, -14, 14, 14 }, Above(Dart){
            .shape = d,
            .cut = gy + 1 - at[1],
        }, 0.1, 1);
        for ([_]f64{ 0, 1, 2 }) |back| {
            const hair = d.at_head(at, back);
            if (hair[1] <= gy) c.put(hair[0], hair[1], if (back < 1) .snow else .sky);
        }
        const eye = d.at_head(at, 4);
        const face_x = eye[0] - @sin(d.angle);
        const face_y = eye[1] + @cos(d.angle);
        if (face_y <= gy) c.put(face_x, face_y, .red);
    }
};

const abyss_frames = 73;
const abyss_full = 22;
const abyss_release = 23;
const abyss_dart = 26;
const abyss_entry = 30;
const abyss_burst = 33;
/// the head reaches the ground (the dive's end, the skid's and the pounce's touch down)
const abyss_land = 43;
/// the frames he takes to rise out of the hole, standing up as he comes
const rise_frames = 5;
const cx_abyss: f64 = 44;
const entry_x: f64 = 62;
/// the splash area (round 7: "not with autotarget, a close splash area destination"): a set
/// spot in front of him, everything inside the radius is slapped, nothing outside
const splash_x: f64 = 124;
const splash_r: f64 = 24;
/// round 10: the swim under the grass cut short, so the leap runs long to the same spot
const burst_x: f64 = entry_x + 4;
const abyss_crabs = [_]f64{ 100, 146, 182 };

/// how the beast's leap ends (round 12: "stopping its not clean at all"): dive, head first
/// back into the ground through the hole it tears, like a fish into water, the tail fin
/// slapping the grass as it goes under (the clap); skid, a flat belly slap (the clap), a short
/// skid to a dead stop, then it drains down into the hole; pounce, the forelegs plant, the back
/// half slams down behind them (the clap), a crouched snarl, then it drains into the hole; he
/// rises out of the hole after each, in his coat
const Landing = enum { dive, skid, pounce };

const Stop = struct {
    /// where the head touches down and the arc's height over the ground
    land_x: f64,
    height: f64,
    clap: usize,
    /// the hole opens (the dive tears it as the head goes in)
    torn: usize,
    /// it drains down into the hole from here (the dive is gone already)
    sink: ?usize,
    rise: usize,
};

fn stop_of(landing: Landing) Stop {
    return switch (landing) {
        .dive => .{
            .land_x = splash_x,
            .height = 32,
            .clap = 46,
            .torn = abyss_land,
            .sink = null,
            .rise = 48,
        },
        .skid => .{
            .land_x = splash_x + 18,
            .height = 26,
            .clap = 45,
            .torn = 45,
            .sink = 50,
            .rise = 54,
        },
        .pounce => .{
            .land_x = splash_x + 14,
            .height = 30,
            .clap = 45,
            .torn = 45,
            .sink = 50,
            .rise = 54,
        },
    };
}

const sink_frames = 4;
/// the dive speeds up once it is in its own element
const dive_speed_up: f64 = 1.4;
/// how far the spine bends to the path (0 a straight body along its chord, 1 every point on
/// the path): a fish is stiff, it turns along its arc and bends only a little
const flex: f64 = 0.5;

/// the head's path, a thrown arc out of the ground at the burst down to the touch down, carried
/// on under the ground both ways (what is under is cut)
fn path_y(stop: Stop, x: f64) f64 {
    const v = (x - burst_x) / (stop.land_x - burst_x);
    return gy - 2 - 4 * stop.height * v * (1 - v);
}

/// the spine laid back along the path from the snout at `head_x`, a point every gap, then
/// stiffened toward its chord
fn on_path(stop: Stop, snout_x: f64) [Beast.count][2]f64 {
    var out: [Beast.count][2]f64 = undefined;
    var x = snout_x;
    var at = [2]f64{ x, path_y(stop, x) };
    out[Beast.count - 1] = at;
    var k: usize = Beast.count - 1;
    while (k > 0) {
        x -= 0.25;
        const p = [2]f64{ x, path_y(stop, x) };
        if (std.math.hypot(p[0] - at[0], p[1] - at[1]) < Beast.gap) continue;
        k -= 1;
        out[k] = p;
        at = p;
    }
    const mid = out[Beast.count / 2];
    const snout = out[Beast.count - 1];
    const chord = [2]f64{ snout[0] - out[0][0], snout[1] - out[0][1] };
    const len = std.math.hypot(chord[0], chord[1]);
    for (&out, 0..) |*p, i| {
        const along = (float(i) - float(Beast.count / 2)) * Beast.gap / len;
        const straight = [2]f64{ mid[0] + chord[0] * along, mid[1] + chord[1] * along };
        p.* = .{
            vampire_sets.lerp(straight[0], p[0], flex),
            vampire_sets.lerp(straight[1], p[1], flex),
        };
    }
    return out;
}

/// the head's x in the air: the burst to the touch down at an even pace (a thrown body)
fn head_x(stop: Stop, t: usize) f64 {
    const u = float(t -| abyss_burst) / float(abyss_land - abyss_burst);
    const pace = (stop.land_x - burst_x) / float(abyss_land - abyss_burst);
    if (t <= abyss_land) return vampire_sets.lerp(burst_x, stop.land_x, u);
    return stop.land_x + float(t - abyss_land) * pace * dive_speed_up;
}

/// the spine laid out its full length along the ground back from the snout at `snout_x`, its
/// belly on the grass (each point its radius up)
fn lying(snout_x: f64) [Beast.count][2]f64 {
    var out: [Beast.count][2]f64 = undefined;
    for (&out, 0..) |*p, k| {
        const behind = float(Beast.count - 1 - k) * Beast.gap * 0.96;
        p.* = .{ snout_x - behind, gy + 1 - Beast.radii[k] * 0.9 };
    }
    return out;
}

/// the beast at `t` from the burst to its stop; null once it is gone into the ground
fn beast_at(landing: Landing, t: usize) ?Beast {
    const stop = stop_of(landing);
    if (t < abyss_burst) return null;
    if (landing == .dive or t <= abyss_land) {
        const spine = on_path(stop, head_x(stop, t));
        if (t > abyss_land and spine[0][1] > gy + 8) return null;
        return .{ .spine = spine, .jaw = 1 };
    }
    const flight = on_path(stop, stop.land_x);
    const after = float(t - abyss_land);
    switch (landing) {
        .dive => unreachable,
        .skid => {
            const down = std.math.clamp(after / float(stop.clap - abyss_land), 0, 1);
            const slap = vampire_sets.ease_in(down);
            const slide = 10 * vampire_sets.ease_out(std.math.clamp((after - 1) / 4, 0, 1));
            var spine = flight;
            const flat = lying(flight[Beast.count - 1][0] + 4);
            for (&spine, flat) |*p, f| p.* = .{
                vampire_sets.lerp(p[0], f[0], slap) + slide,
                vampire_sets.lerp(p[1], f[1], slap),
            };
            return .{ .spine = spine, .jaw = vampire_sets.lerp(1, 0.4, slap) };
        },
        .pounce => {
            const slam = std.math.clamp(after / float(stop.clap - abyss_land), 0, 1);
            const crouch = lying(flight[Beast.count - 1][0]);
            var spine = flight;
            for (&spine, crouch, 0..) |*p, f, k| {
                const front = std.math.clamp((float(k) - 4) / 10, 0, 1);
                const shoulders = 8 * @sin(std.math.pi * front);
                const to = [2]f64{ f[0] + 3, f[1] - shoulders };
                const fall = vampire_sets.ease_in(std.math.clamp(slam * 1.6 - front * 0.6, 0, 1));
                p.* = .{
                    vampire_sets.lerp(p[0], to[0], fall),
                    vampire_sets.lerp(p[1], to[1], fall),
                };
            }
            const snarl = if (t > stop.clap) 1.3 + 0.2 * @sin(float(t) * 2) else 1;
            return .{ .spine = spine, .jaw = snarl };
        },
    }
}

/// the beast drawn down into the hole: it sinks and draws in toward the hole's middle
fn drained(b: Beast, u: f64) Beast {
    var out = b;
    for (&out.spine) |*p| p.* = .{
        vampire_sets.lerp(p[0], splash_x + (p[0] - splash_x) * 0.4, u),
        p[1] + 24 * vampire_sets.ease_in(u),
    };
    return out;
}

fn abyss_focus(landing: Landing, t: usize) f64 {
    const stood = stop_of(landing).rise + rise_frames;
    if (t < 10) return 0;
    if (t < abyss_full) return vampire_sets.ease_in(float(t - 10) / float(abyss_full - 10));
    if (t < stood + 4) return 1;
    return 1 - std.math.clamp(float(t - stood - 4) / 8, 0, 1);
}

/// the dive: sprung off the stroke in a low arc forward, head first into the ground at
/// entry_x; where the dart is and its heading
fn dive_at(t: usize) struct { at: [2]f64, angle: f64 } {
    const span = float(abyss_entry - abyss_dart);
    const u = std.math.clamp(float(t -| abyss_dart) / span, 0, 1);
    const height: f64 = 9;
    const x = vampire_sets.lerp(cx_abyss + 6, entry_x, u);
    const y = vampire_sets.lerp(gy - 20, gy + 6, u) - height * 4 * u * (1 - u);
    const vx = entry_x - cx_abyss - 6;
    const vy = 26 - height * 4 * (1 - 2 * u);
    return .{ .at = .{ x, y }, .angle = std.math.atan2(vy, vx) };
}

/// the rig frames as he rises out of the hole: crouched in the coat, then standing up
const rise_keys = [_]usize{ 8, 8, 8, 9, 9, 10 };

/// the shadow's heavy held to full (level 3): the coat flung open into wings, held still, clouds
/// of night gathering in the air and the pool eating the grass under him while the night focus
/// closes in; at full one stroke springs him off in a low arc, the wings wrap him into a dart
/// and he dives head first into the ground with a splash of night; a fin cuts a short way
/// under the grass; the beast bursts out and leaps like a fish onto the splash area, a set spot
/// close in front of him, and stops (`landing`; the clap hits every crab inside, none outside)
/// leaving its print; he rises out of the hole in his coat
fn abyss(env: Env, comptime landing: Landing) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "wingshot");
    const stop = stop_of(landing);
    const out = try env.arena.alloc(Canvas, abyss_frames);
    const cx = cx_abyss;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(52);
        const frame: usize = switch (t) {
            0...1 => 0,
            2...3 => 1,
            4...5 => 2,
            6...abyss_release - 1 => 3,
            abyss_release => 4,
            else => 5,
        };
        const pose = coat_wings(t, abyss_release, .wave, .toss);
        const lift: f64 = switch (t) {
            abyss_release + 1 => 3,
            abyss_release + 2 => 7,
            else => 0,
        };
        const neck = cast.vampire.mark("neck", frame, cx, gy - lift);
        const shoulder = [2]f64{ neck.x - 1, neck.y + 3 };
        const span = float(abyss_full - wings_from);
        const charge = std.math.clamp(float(t -| wings_from) / span, 0, 1);

        // the pool under him eats the grass while charging and closes once he is gone
        var pool_rx = charge * 14;
        if (vampire_sets.since(t, abyss_dart)) |a| {
            pool_rx = 14 * (1 - std.math.clamp(float(a) / 8, 0, 1));
        }
        hungry_pool(c.*, cx, pool_rx, t);
        shadow_clouds(c.*, cx, charge, vampire_sets.since(t, abyss_release + 1), t);
        if (t < abyss_full) heavy_charge(c.*, cx, .{ shoulder[0], shoulder[1] }, t, abyss_full);

        // the print where it went down, under the pool the clap spreads, drawn back in under him
        if (vampire_sets.since(t, stop.torn)) |a| {
            hole_print(c.*, a, t);
            const spread = 8 + (splash_r - 8) * std.math.clamp(float(a) / 3, 0, 1);
            const back = float(t -| stop.rise) / float(rise_frames + 2);
            hungry_pool(c.*, splash_x, spread * (1 - vampire_sets.ease_in_out(@min(1, back))), t);
        }

        // the crabs: they lose him while he is under; the clap hits only those in the area
        const clapped = vampire_sets.since(t, stop.clap);
        for (abyss_crabs, 0..) |mx, k| {
            const inside = @abs(mx - splash_x) <= splash_r;
            const hit_age = if (inside) clapped else null;
            var x = mx;
            var up: f64 = 0;
            if (hit_age) |a| {
                const u = std.math.clamp(float(a) / 10, 0, 1);
                const side: f64 = if (mx < splash_x) -1 else 1;
                x += side * vampire_sets.ease_out(u) * (8 + float(k) * 4);
                up = @sin(u * std.math.pi) * (7 + float(k) * 3);
            }
            const lost = t >= abyss_entry + 1 and t < abyss_burst;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = x,
                .gy = gy,
                .lift = up,
                .flip = !(lost and (t / 4 + k) % 2 == 0),
                .hurt = if (hit_age) |a| (if (a < 12) @min(2, a / 3) else null) else null,
                .flash = hit_age == 0,
                .dark = if (hit_age != null) 0.45 else 0,
            });
            if (lost and (t / 3) % 2 == 0) for (0..3) |q| c.put(
                mx - 3 + float(q) * 3,
                gy - 22,
                .sky,
            );
            if (hit_age) |a| if (a < 14) {
                const lean = -1.6 + float(k) * 0.4;
                vampire_sets.spray(c.*, x, gy - 10 - up, gy, a, 41 + k, 10, lean, 2.2);
                if (a < 3) vampire_sets.hit(c.*, x, gy - 10 - up, a, true);
            };
        }

        const focus = abyss_focus(landing, t);
        vampire_sets.focus(c.*, focus_center(t), focus_clear(t), focus, .night, t);

        // him: the coat wings held, the stroke that springs him, then the dart
        if (t < abyss_dart) {
            const near_front = near_in_front(pose, .toss);
            wing(c.*, shoulder, pose, .wave, .toss, t, true);
            if (!near_front) wing(c.*, shoulder, pose, .wave, .toss, t, false);
            vampire_sets.fx_shadow(c.*, cx, gy, 6 - lift / 2);
            try cast.vampire.put(env.arena, c.*, frame, cx, gy - lift, .{});
            if (near_front) wing(c.*, shoulder, pose, .wave, .toss, t, false);
            vampire_sets.eyes_flare(c.*, cast.vampire, frame, cx, gy - lift);
            if (t == abyss_release + 1) stroke_smear(c.*, shoulder, -1, pose.stroke);
        } else if (t < abyss_entry + 2) {
            const dive = dive_at(t);
            for (1..4) |k| {
                const back = dive_at(t -| k);
                if (back.at[1] < gy) vampire_sets.puff(c.*, back.at[0] - 4, back.at[1], k - 1);
            }
            (Dart{ .angle = dive.angle }).draw(c.*, dive.at);
            if (t <= abyss_dart + 1) vampire_sets.fx_shadow(c.*, dive.at[0], gy, 3);
        }
        if (vampire_sets.since(t, abyss_entry)) |a| splash(c.*, entry_x, a, 7, 0.8);

        // under: the fin cuts the short way to where the beast breaks out
        if (t > abyss_entry and t < abyss_burst) {
            const span_under = float(abyss_burst - abyss_entry);
            const u = vampire_sets.ease_in(float(t - abyss_entry) / span_under);
            fin(c.*, vampire_sets.lerp(entry_x + 4, burst_x, u), t);
        }

        // the splash area shows where it will land once the beast is out
        if (t >= abyss_burst and t < stop.clap) {
            const air = float(abyss_land - abyss_burst);
            const grow = std.math.clamp(float(t - abyss_burst) / air, 0, 1);
            form_fx.oval(c.*, splash_x, gy + 1, splash_r * grow, splash_r * grow * 0.22, .ink, 0.5);
        }

        // the leap, its stop, the beast drained into the hole
        if (beast_at(landing, t)) |b| {
            const sink = if (stop.sink) |from| vampire_sets.since(t, from) else null;
            const drawn = if (sink) |a| drained(b, float(a + 1) / sink_frames) else b;
            if (sink == null or sink.? < sink_frames) beast(c.*, drawn, gy + 1, t);
            if (t < abyss_land) for (0..3) |k| {
                const back = on_path(stop, head_x(stop, t -| (k + 1)));
                const tail = back[0];
                const x = tail[0] - float(k) * 2;
                if (tail[1] < gy - 2) vampire_sets.puff(c.*, x, tail[1], k / 2 + 1);
            };
        }
        if (vampire_sets.since(t, abyss_burst)) |a| splash(c.*, burst_x, a, 11, 1.1);
        if (vampire_sets.since(t, abyss_land)) |a| if (a < 4) {
            const touch = stop.land_x + if (landing == .skid) @as(f64, 4) else 0;
            ink_burst(c.*, touch, gy - 1, a, 19);
        };

        // the clap: flash, a shock ring out to the area's edge, cracks, night thrown out
        if (clapped) |a| {
            if (a < 5) form_fx.loop(
                c.*,
                splash_x,
                gy + 1,
                8 + float(a) * (splash_r - 8) / 4,
                2 + float(a) * 1.2,
                if (a < 2) .snow else .purple,
                if (a < 2) 0 else 2,
                0,
            );
            if (a < 20) for (0..9) |k| {
                const ang = std.math.pi * (float(k) / 8) + (noise(k, 5) - 0.5) * 0.4;
                const len = @min(float(a) * 3, 6 + noise(k, 6) * 8);
                var d: f64 = 6;
                while (d < 6 + len) : (d += 1) c.put(
                    splash_x + @cos(ang) * d * 1.6,
                    gy + 1 + @sin(ang) * d * 0.25,
                    .ink,
                );
            };
            splash(c.*, splash_x - 10, a, 21, 1);
            splash(c.*, splash_x + 10, a, 22, 1);
        }

        // back: he rises out of the hole in his coat, night running off him
        if (vampire_sets.since(t, stop.rise)) |a| {
            const u = vampire_sets.ease_out(@min(1, float(a + 1) / rise_frames));
            const frame_back = rise_keys[@min(rise_keys.len - 1, a)];
            const depth = 30 * (1 - u);
            vampire_sets.fx_shadow(c.*, splash_x, gy, 3 + 3 * u);
            const feet = gy + depth;
            const rig = cast.vampire;
            vampire_sets.body_above(c.*, rig, frame_back, splash_x, feet, gy + 2, null, false);
            if (a < rise_frames + 3) for (0..5) |k| {
                const fall = float((a + k) % 4) * 3;
                const x = splash_x - 5 + float(k) * 2.5;
                const y = gy - 14 + depth + noise(k, a) * 8 + fall;
                if (y < gy + 1) c.put(x, y, if (k % 2 == 0) .ink else .navy);
            };
            if (a < 2) ink_burst(c.*, splash_x, gy - 6, a, 33);
            const face = cast.vampire.mark("face", frame_back, splash_x, gy + depth);
            if (face.y < gy) vampire_sets.eyes_flare(c.*, cast.vampire, frame_back, splash_x, feet);
        }
    }
    return out;
}

/// a strip maker for one unfurl and one way back
fn ladder_of(comptime style: Unfurl, comptime back: Back) *const fn (Env) anyerror![]Canvas {
    return struct {
        fn make(env: Env) ![]Canvas {
            return ladder(env, style, back);
        }
    }.make;
}

fn abyss_of(comptime landing: Landing) *const fn (Env) anyerror![]Canvas {
    return struct {
        fn make(env: Env) ![]Canvas {
            return abyss(env, landing);
        }
    }.make;
}

/// the prints lie a bit in front of the ground line, so the feet standing on it hide little
const print_y = gy + 3;

/// the print the clap leaves where the beast dropped (round 9: "a ground print like the other
/// prints but different this time fitting for the attack"; round 10 picked of three): the
/// ground torn open into the abyss the beast came out of: a ragged hole of night with
/// stars twinkling deep in it, its far wall navy under a purple lip, cracks run out through
/// the grass; it heals in from the rim to a smaller scar
fn hole_print(c: Canvas, age: usize, t: usize) void {
    const open = @min(1, float(age + 1) / 3);
    const heal = std.math.clamp(float(age -| 12) / 30, 0, 0.3);
    const rx = 20 * open * (1 - heal);
    const ry = rx * 0.28;
    for (0..10) |k| {
        const a = tau * (float(k) + noise(k, 61) * 0.6) / 10;
        const len = (6 + noise(k, 62) * 10) * open;
        var d: f64 = 0;
        while (d < len) : (d += 1) {
            const x = splash_x + @cos(a) * (rx + d);
            const y = print_y + @sin(a) * (ry + d * 0.28);
            if (!Canvas.keep_at(x, y, 1 - d / len * 0.5)) continue;
            c.put(x, y, .ink);
            if (d < len * 0.4) c.put(x, y + 1, .navy);
        }
    }
    var py = @floor(print_y - ry - 2);
    while (py <= print_y + ry + 2) : (py += 1) {
        var px = @floor(splash_x - rx - 2);
        while (px <= splash_x + rx + 2) : (px += 1) {
            const dx = (px - splash_x) / @max(rx, 0.1);
            const dy = (py - print_y) / @max(ry, 0.1);
            const ragged = 1 + (noise(@intFromFloat(px + 400), 63) - 0.5) * 0.3;
            const d = (dx * dx + dy * dy) / ragged;
            if (d > 1.35) continue;
            if (d > 1) {
                c.put(px, py, if (dy < 0) .purple else .navy);
                continue;
            }
            const far_wall = dy < -0.45;
            const star = noise(@intFromFloat(px + 500), @intFromFloat(py + 500)) < 0.1;
            const lit = (t / 3 + @as(usize, @intFromFloat(px))) % 5 != 0;
            const twinkle: palette.Color = if ((@as(usize, @intFromFloat(px)) + t / 4) % 3 == 0)
                .sky
            else
                .snow;
            const deep: palette.Color = if (star and lit) twinkle else .ink;
            c.put(px, py, if (far_wall) .navy else deep);
        }
    }
}

/// the dark focus follows him, the dart, the fin, the beast, then him again
fn focus_center(t: usize) [2]f64 {
    if (t < abyss_dart) return .{ cx_abyss, gy - 14 };
    if (t < abyss_entry) return .{ dive_at(t).at[0], gy - 12 };
    if (t < abyss_burst) {
        const u = float(t - abyss_entry) / float(abyss_burst - abyss_entry);
        return .{ vampire_sets.lerp(entry_x, burst_x, u), gy - 8 };
    }
    const u = std.math.clamp(float(t - abyss_burst) / 8, 0, 1);
    return .{ vampire_sets.lerp(burst_x, splash_x, u), gy - 16 };
}

/// the clear ring: round him, wide enough for the leap and the splash area at the end
fn focus_clear(t: usize) f64 {
    if (t < abyss_burst) return vampire_sets.focus_pad;
    const u = std.math.clamp(float(t - abyss_burst) / 6, 0, 1);
    return vampire_sets.lerp(vampire_sets.focus_pad, splash_r + 18, u);
}

const w = vampire_sets.side_w;
const h = vampire_sets.side_h;
const n = vampire_sets.frames;

pub const strips = [_]FormStrip{
    .{ .name = "set_jaws", .frames = n, .make = jaws, .w = w, .h = h },
    .{ .name = "set_jaws_hold", .frames = n, .make = jaws_hold, .w = w, .h = h },
    .{ .name = "set_ladder_wave", .frames = n, .make = ladder_of(.wave, .toss), .w = w, .h = h },
    .{ .name = "set_ladder_over", .frames = n, .make = ladder_of(.over, .toss), .w = w, .h = h },
    .{ .name = "set_ladder_rope", .frames = n, .make = ladder_of(.rope, .toss), .w = w, .h = h },
    .{ .name = "set_ladder_turn", .frames = n, .make = ladder_of(.wave, .turn), .w = w, .h = h },
    .{ .name = "set_ladder_fold", .frames = n, .make = ladder_of(.wave, .fold), .w = w, .h = h },
    .{ .name = "set_abyss_dive", .frames = abyss_frames, .make = abyss_of(.dive), .w = w, .h = h },
    .{ .name = "set_abyss_skid", .frames = abyss_frames, .make = abyss_of(.skid), .w = w, .h = h },
    .{
        .name = "set_abyss_pounce",
        .frames = abyss_frames,
        .make = abyss_of(.pounce),
        .w = w,
        .h = h,
    },
};

test "a flat triangle holds nothing" {
    try std.testing.expect(!triangle(.{ 40, 0 }, .{ 0, 0 }, .{ 2, 0 }, .{ 5, 0 }));
    try std.testing.expect(triangle(.{ 1, 1 }, .{ 0, 0 }, .{ 4, 0 }, .{ 0, 4 }));
}

test "the leaping beast turns along its arc, never round a point" {
    for ([_]Landing{ .dive, .skid, .pounce }) |landing| {
        var last: ?f64 = null;
        for (abyss_burst + 1..abyss_land + 1) |t| {
            const b = beast_at(landing, t).?;
            const head = b.frame(Beast.head_u).along;
            const angle = std.math.atan2(head[1], head[0]);
            if (last) |before| {
                try std.testing.expect(angle > before);
                try std.testing.expect(angle - before < 0.4);
            }
            last = angle;
            for (b.spine[1..], b.spine[0 .. Beast.count - 1]) |p, q| {
                const gap = std.math.hypot(p[0] - q[0], p[1] - q[1]);
                try std.testing.expectApproxEqAbs(Beast.gap, gap, 0.6);
            }
        }
        try std.testing.expect(last.? > 0.6);
    }
}

test "the dive is under the ground before he rises" {
    try std.testing.expect(beast_at(.dive, stop_of(.dive).rise) == null);
}
