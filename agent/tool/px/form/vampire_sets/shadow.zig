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
    .{ 0, 2 }, .{ 1, 2 }, .{ 2, 2 },   .{ 3, 14 }, .{ 4, 1 }, .{ 5, 2 }, .{ 6, 2 }, .{ 7, 2 },
    .{ 8, 6 }, .{ 9, 2 }, .{ 10, 21 },
});
const wings_from = 4;
const stage_full = 18;
const ladder_release = 20;
const ladder_crabs = [_]f64{ 118, 150, 178 };

/// the coat flung open into wings (round 7: "why is the vampire not opening his coat?"): open
/// 0 the coat down his back .. 1 spread; wing 0 a plain hem .. 1 scalloped, fingered; stroke
/// -1 cocked back .. 0 spread and held .. 1 struck forward round him; wrap 0 the wings .. 1
/// thrown round his front as a cloak (open then slides it back round into the coat)
const WingPose = struct { open: f64, wing: f64, stroke: f64, wrap: f64 = 0 };

/// the frames from the release: the cock back, the stroke (the crescent leaves at `shot_after`),
/// the struck hold to `struck_until`, then the way back
const shot_after = 2;
const struck_until = 3;

/// the way back (round 11: "after the attack not go back to wings but the coat being thrown
/// around the body and clean and smoothly re worn"): the struck wings swing on round his front
/// into the cloak, held a beat, then it slides back round into the coat as in the abyss
const wrap_frames = 5;
const wrap_hold = 2;

/// the frames the coat takes to unfurl into the wings (round 10: "make the coat to wing part a
/// bit more detailed and slower, it directly shows just the wings": 3 frames popped them in)
const unfurl_frames = 8;

/// how the coat becomes the wings (round 11: "i still want the wings to not just grow so
/// boringly"), three takes for the page: a whip, flung like a cape, it streams back low and
/// whips up into the wings, the hem trailing in a wave that overshoots and snaps taut; b fan,
/// lifted furled as one fold, then the fingers spring out one by one; c smoke, the coat melts
/// into night that gathers into the whole wing at once, thin, then dense
const Unfurl = enum { whip, fan, smoke };

/// the near wing stays behind him while the coat still hangs round his back
const near_front_from: f64 = 0.55;

/// the fingers and the scalloped hem cut into the cloth only once it is half spread
fn wing_of(open: f64) f64 {
    return vampire_sets.ease_in_out(std.math.clamp((open - 0.35) / 0.65, 0, 1));
}

/// the coat unfurls into wings held still while charging (no flapping; open runs linear, each
/// unfurl eases its own way); from `release` one heavy stroke (raised a frame, down in two),
/// then the way back (the rig's coat returns under the cloak)
fn coat_wings(t: usize, release: usize) WingPose {
    if (t < wings_from) return .{ .open = 0, .wing = 0, .stroke = 0 };
    const open = @min(1, float(t - wings_from + 1) / (unfurl_frames + 1));
    if (t < release) return .{ .open = open, .wing = wing_of(open), .stroke = 0 };
    const after = t - release;
    const stroke: f64 = switch (after) {
        0 => -1,
        1 => 0.45,
        else => 1,
    };
    const wrap = vampire_sets.ease_in_out(float(after -| struck_until) / wrap_frames);
    const shut_from = struck_until + wrap_frames + wrap_hold;
    const shut = vampire_sets.ease_in_out(float(after -| shut_from) / cloak_frames);
    return .{ .open = 1 - shut, .wing = 1 - wrap, .stroke = stroke, .wrap = wrap };
}

fn near_in_front(pose: WingPose) bool {
    return (pose.stroke <= 0 and pose.open >= near_front_from) or pose.wrap > 0;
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
/// the way back half way: the struck fan swung on down round his front as one piece, billowed
/// round from his chest to his feet (the struck point order kept, so it turns, never flips)
const wing_draped = [6][2]f64{
    .{ 3, 2 }, .{ 2, 18 }, .{ 9, 18 }, .{ 14, 12 }, .{ 13, 4 }, .{ 0, 18 },
};
/// the cloak: held up across his chin, close round his chest and down to the hem in front
const wing_wrapped = [6][2]f64{
    .{ 0, -6 }, .{ 5, -5 }, .{ 7, 1 }, .{ 7, 8 }, .{ 5, 16 }, .{ -1, 16 },
};

/// whip: the coat streaming back low behind him, half way through the fling
const wing_streamed = [6][2]f64{
    .{ -8, -8 }, .{ -20, -8 }, .{ -28, -2 }, .{ -29, 4 }, .{ -23, 10 }, .{ -5, 13 },
};
/// whip: the lag of each point behind the wrist, so the hem trails as a wave
const whip_lag = [6]f64{ 0, 0.07, 0.14, 0.2, 0.26, 0.26 };
/// fan: the open fraction where it is furled up as one fold, and where each finger springs
const fan_furled: f64 = 0.36;
const fan_spring = [6]f64{ 0, 0, 0.36, 0.5, 0.64, 0.64 };
const fan_spring_len: f64 = 0.3;
/// smoke: the coat melts until this open fraction, then night gathers into the wing
const smoke_turn: f64 = 0.33;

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
        .whip => {
            const u = std.math.clamp((open - whip_lag[k]) / (1 - whip_lag[k]), 0, 1);
            if (u < 0.4) return turn(hang, wing_streamed[k], vampire_sets.ease_out(u / 0.4));
            return turn(wing_streamed[k], to, back_out((u - 0.4) / 0.6));
        },
        .fan => {
            const top = wing_spread[1];
            const along = std.math.hypot(to[0], to[1]) / std.math.hypot(top[0], top[1]);
            const furled = if (k == 0 or k == 5) to else [2]f64{ top[0] * along, top[1] * along };
            const lift = vampire_sets.ease_in_out(open / fan_furled);
            if (open < fan_furled) return turn(hang, furled, lift);
            const spring = (open - fan_spring[k]) / fan_spring_len;
            return turn(furled, to, back_out(spring));
        },
        .smoke => return if (open < smoke_turn) hang else to,
    }
}

/// how solid the coat is drawn while it melts into night and gathers into the wing (smoke)
fn solid(style: Unfurl, pose: WingPose) f64 {
    if (style != .smoke or pose.open >= 1 or pose.wrap > 0) return 1;
    if (pose.open < smoke_turn) return 1 - 0.8 * pose.open / smoke_turn;
    return 0.2 + 0.8 * (pose.open - smoke_turn) / (1 - smoke_turn);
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

const Skeleton = struct { shoulder: [2]f64, points: [6][2]f64 };

/// the far wing turned up behind the near one, so both read (a v of two wings)
const far_turn: f64 = 0.42;

fn wing_skeleton(shoulder: [2]f64, pose: WingPose, style: Unfurl, far: bool) Skeleton {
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
        const drape = std.math.clamp((pose.wrap - 0.5) / 0.5, 0, 1);
        const held = if (pose.wrap < 0.5)
            turn(flung, wing_draped[k], pose.wrap / 0.5)
        else
            [2]f64{
                vampire_sets.lerp(wing_draped[k][0], wing_wrapped[k][0], drape),
                vampire_sets.lerp(wing_draped[k][1], wing_wrapped[k][1], drape),
            };
        var q = if (pose.wrap > 0 or pose.open >= 1) [2]f64{
            vampire_sets.lerp(wing_hang[k][0], held[0], pose.open),
            vampire_sets.lerp(wing_hang[k][1], held[1], pose.open),
        } else unfurled(style, k, pose.open, held);
        if (far and k < 5) {
            const lift = far_turn * pose.open * (1 - pose.wrap);
            q = .{ q[0] * @cos(lift) - q[1] * @sin(lift), q[0] * @sin(lift) + q[1] * @cos(lift) };
        }
        p.* = .{ shoulder[0] + q[0], shoulder[1] + q[1] };
    }
    return out;
}

const Membrane = struct {
    sk: Skeleton,
    scallop: f64,

    fn in(m: Membrane, dx: f64, dy: f64) bool {
        const s = m.sk.shoulder;
        const p = [2]f64{ s[0] + dx, s[1] + dy };
        const q = m.sk.points;
        var inside = triangle(p, s, q[0], q[5]);
        for (1..5) |k| inside = inside or triangle(p, q[0], q[k], q[k + 1]);
        if (!inside) return false;
        if (m.scallop <= 0) return true;
        for (1..4) |k| {
            const a = q[k];
            const b = q[k + 1];
            const mid = [2]f64{ (a[0] + b[0]) / 2, (a[1] + b[1]) / 2 };
            const out = [2]f64{ mid[0] - q[0][0], mid[1] - q[0][1] };
            const len = @max(0.001, std.math.hypot(out[0], out[1]));
            const half = std.math.hypot(b[0] - a[0], b[1] - a[1]) / 2;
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

/// the opened coat as a wing: one broad membrane of night, its hem scalloped deep between the
/// pointed fingers; the near wing lit purple along its leading edge (shoulder, wrist, top
/// finger), navy folds that become its fingers as it spreads, a snow thumb claw at the wrist, a
/// navy rim; the coat's wine lining shows (round 11 pick): a trim turned out along the near
/// wing's edges and the far wing's inside; struck, wind arcs off the tips and grass thrown
fn wing(c: Canvas, shoulder: [2]f64, pose: WingPose, style: Unfurl, t: usize, far: bool) void {
    if (pose.open <= 0 or (pose.wrap >= 0.5 and pose.open <= 0.3)) return;
    const sk = wing_skeleton(shoulder, pose, style, far);
    const q = sk.points;
    const shape = Membrane{ .sk = sk, .scallop = pose.wing };
    const inside: palette.Color = if (far) .wine else .ink;
    const density = solid(style, pose);
    var py = @floor(shoulder[1] - 30);
    while (py <= gy + 1) : (py += 1) {
        var px = @floor(shoulder[0] - 32);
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
            if (!Canvas.keep_at(px, py, if (rim) density * 1.6 else density)) continue;
            const lined = near_edge and !far and pose.wrap < 0.5;
            const fill: palette.Color = if (lined) .wine else inside;
            c.put(px, py, if (rim) edge else fill);
        }
    }
    if (far) return;

    // the coat's folds hang from the shoulder; spread they gather at the wrist as its fingers
    const root = [2]f64{
        vampire_sets.lerp(shoulder[0], q[0][0], pose.wing),
        vampire_sets.lerp(shoulder[1], q[0][1], pose.wing),
    };
    if (density < 1) {
        smoke_wisps(c, shoulder, q, pose.open, t);
        return;
    }
    if (pose.wrap >= 0.5) return;
    for (q[2..5]) |tip| {
        var s: f64 = 0.15;
        while (s <= 0.85) : (s += 0.07) c.put(
            vampire_sets.lerp(root[0], tip[0], s),
            vampire_sets.lerp(root[1], tip[1], s),
            .navy,
        );
    }
    c.put(q[0][0], q[0][1] - 1, .snow);
    if (pose.wrap == 0 and pose.open < 1) unfurl_fx(c, q, style, pose.open);
    if (pose.stroke > 0.9) {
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

/// what the unfurl throws off: whip, a crack of air off the tips as the cloth snaps taut; fan, a
/// glint on each finger as it springs
fn unfurl_fx(c: Canvas, q: [6][2]f64, style: Unfurl, open: f64) void {
    const step = 1.0 / float(unfurl_frames + 1);
    switch (style) {
        .whip => if (open >= 0.7 and open < 0.7 + step) for (q[1..4], 0..) |tip, k| {
            const out = [2]f64{ tip[0] - q[0][0], tip[1] - q[0][1] };
            const len = @max(0.001, std.math.hypot(out[0], out[1]));
            const dir = [2]f64{ out[0] / len, out[1] / len };
            var s: f64 = -1.5;
            while (s <= 1.5) : (s += 1) c.put(
                tip[0] + dir[0] * (3 - @abs(s) * 0.6) - dir[1] * s,
                tip[1] + dir[1] * (3 - @abs(s) * 0.6) + dir[0] * s,
                if (k == 1) .snow else .sky,
            );
        },
        .fan => for (2..5) |k| {
            const spring = (open - fan_spring[k]) / fan_spring_len;
            if (spring <= 0 or spring > step / fan_spring_len) continue;
            c.put(q[k][0], q[k][1], .snow);
            c.put(q[k][0] - 1, q[k][1], .sky);
            c.put(q[k][0], q[k][1] - 1, .sky);
        },
        .smoke => {},
    }
}

/// smoke: night rising off the melting coat, then drawn into the wing's fingers
fn smoke_wisps(c: Canvas, shoulder: [2]f64, q: [6][2]f64, open: f64, t: usize) void {
    for (0..10) |k| {
        const from = wing_hang[k % 6];
        const to = q[k % 5 + 1];
        const u = std.math.clamp((open - noise(k, 71) * 0.2) / 0.8, 0, 1);
        const rise = @sin(u * std.math.pi) * (5 + noise(k, 72) * 5);
        const x = vampire_sets.lerp(shoulder[0] + from[0], to[0], u) + @sin(float(t + k)) * 0.8;
        const y = vampire_sets.lerp(shoulder[1] + from[1], to[1], u) - rise;
        c.put(x, y, if (k % 3 == 0) .purple else .navy);
        if (k % 2 == 0) c.put(x, y + 1, .ink);
    }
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

/// the shadow's heavy below level 3: he takes the coat at the chest and flings it open, it
/// becomes the wings and holds still while clouds of night gather in the air behind him; let
/// go and the wings strike forward once, the crescent torn off the stroke, the clouds swept in;
/// the coat swings on round him as a cloak and is worn again
fn ladder(env: Env, style: Unfurl) ![]Canvas {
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
        shadow_clouds(c.*, cx, charge, vampire_sets.since(t, ladder_release + 1), t);
        heavy_charge(c.*, cx, .{ hand_mark.x, hand_mark.y }, t, stage_full + 1);
        wing(c.*, shoulder, pose, style, t, true);
        const near_front = near_in_front(pose);
        if (!near_front) wing(c.*, shoulder, pose, style, t, false);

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
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        if (near_front) wing(c.*, shoulder, pose, style, t, false);
        if (t >= wings_from) vampire_sets.eyes_flare(c.*, cast.vampire, frame, cx, gy);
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
            coat_wings(t - 1, ladder_release).stroke,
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

/// the shadow beast of the abyss (round 6: "it should leap out like a fish clapping once on
/// the ground"): a long sleek body of night along a bent spine, head forward (local +x), a
/// horned wolfish head with open jaws, spines down the back, forelegs reaching, a forked fin
/// for a tail; `angle` turns it along its flight, `bend` arches the spine (a leaping fish),
/// flat at the clap
const Leaper = struct {
    angle: f64,
    bend: f64,
    jaw: f64,
    /// drawn in on itself as it rears up into his wrapped shape
    scale: f64 = 1,

    const half: f64 = 24;
    /// round 8: "the fish like beast could be a bit fatter"
    const radii = [_]f64{ 1, 1.9, 3, 4.3, 5.8, 7, 7.8, 7.3, 5.6, 4.5, 5.4, 4.6, 2.8 };

    fn spine(l: Leaper, u: f64) [2]f64 {
        return .{ u * half, -l.bend * half * (1 - u * u) };
    }

    /// the lower jaw's tip, the beast's lowest point head down
    fn jaw_tip(l: Leaper) [2]f64 {
        const head = l.spine(0.78);
        return .{ head[0] + 9, head[1] + 2 + l.jaw * 5 };
    }

    fn local(l: Leaper, dx: f64, dy: f64) [2]f64 {
        const cos = @cos(l.angle);
        const sin = @sin(l.angle);
        return .{ dx * cos + dy * sin, -dx * sin + dy * cos };
    }

    fn screen(l: Leaper, at: [2]f64, p: [2]f64) [2]f64 {
        const cos = @cos(l.angle) * l.scale;
        const sin = @sin(l.angle) * l.scale;
        return .{ at[0] + p[0] * cos - p[1] * sin, at[1] + p[0] * sin + p[1] * cos };
    }

    fn in(l: Leaper, dx: f64, dy: f64) bool {
        const turned = l.local(dx, dy);
        const p = [2]f64{ turned[0] / l.scale, turned[1] / l.scale };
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
        if (capsule(p[0], p[1], .{ head[0] + 3, head[1] + 2 }, l.jaw_tip(), 1.4)) return true;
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

/// the beast at `at` with its eyes, fangs, claws and the vampire's eyes faint in its chest,
/// cut at the ground
fn leaper(c: Canvas, center: [2]f64, l: Leaper, t: usize) void {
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
/// the jaws bite the ground, the body slaps down flat after them (the clap)
const abyss_bite = 43;
const abyss_clap = 45;
/// the way back (round 8: "a cleaner back-animation from fish like beast to vamp"): the beast
/// rears up and draws in to his size, stands a frame as the dart he dove in as, then (round 9:
/// "not thrown back to wings but back around him") his head comes out of the wings held shut
/// round him as a cloak, which slides back round his side into the coat as he stands up
const abyss_rear = 48;
const rear_frames = 5;
const abyss_wrap = abyss_rear + rear_frames;
const cloak_frames = 5;
const back_end = abyss_wrap + 1 + cloak_frames + 2;
/// the rig from the cloak on: settled in the closed coat, standing up
const cloak_keys = [_]usize{ 8, 8, 8, 9, 9, 10 };
/// wrapped he stands his own height
const wrap_len: f64 = 26;
const cx_abyss: f64 = 44;
const entry_x: f64 = 62;
/// the splash area (round 7: "not with autotarget, a close splash area destination"): a set
/// spot in front of him, everything inside the radius is slapped, nothing outside
const splash_x: f64 = 104;
const splash_r: f64 = 24;
/// round 10: the swim under the grass cut short, so the leap runs long to the same spot
const burst_x: f64 = entry_x + 4;
/// where the jaws bite: the body slapped flat behind them lies on the splash area
const bite_x: f64 = splash_x + 26;
/// the jaws' arc above the line from the burst to the bite
const leap_rise: f64 = 24;
const abyss_crabs = [_]f64{ 94, 116, 168 };

fn abyss_focus(t: usize) f64 {
    if (t < 10) return 0;
    if (t < abyss_full) return vampire_sets.ease_in(float(t - 10) / float(abyss_full - 10));
    if (t < abyss_wrap + 4) return 1;
    return 1 - std.math.clamp(float(t - abyss_wrap - 4) / 8, 0, 1);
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

/// the beast's flight (round 11: "the head is up towards the maximum, but not down towards
/// hitting the ground cleanly"): the jaws lead a thrown arc out of the ground, over the crabs
/// and down into the splash area, where they bite the ground at `abyss_bite`; the body turned
/// part way along the rise (round 10: a pounce, never a rocket), head down on the fall,
/// then it slaps down flat behind the head, pivoting on the jaws (the clap)
fn leap_at(t: usize) struct { at: [2]f64, leaper: Leaper } {
    const span = float(abyss_bite - abyss_burst);
    const u = std.math.clamp(float(t -| abyss_burst) / span, 0, 1);
    const from = [2]f64{ burst_x + 2, gy + 2 };
    const to = [2]f64{ bite_x, gy - 1 };
    const x = vampire_sets.lerp(from[0], to[0], u);
    const y = vampire_sets.lerp(from[1], to[1], u) - 4 * leap_rise * u * (1 - u);
    const heading = std.math.atan2(
        (to[1] - from[1]) - 4 * leap_rise * (1 - 2 * u),
        to[0] - from[0],
    );
    const follow = vampire_sets.lerp(0.6, 0.85, vampire_sets.ease_in_out((u - 0.4) / 0.6));
    const slap = std.math.clamp(float(t -| abyss_bite) / float(abyss_clap - abyss_bite), 0, 1);
    const beast = Leaper{
        .angle = vampire_sets.lerp(heading * follow, 0, slap),
        .bend = vampire_sets.lerp(vampire_sets.lerp(0.26, 0.16, u), -0.06, slap),
        .jaw = vampire_sets.lerp(1, 0.3, slap),
    };
    const bite = beast.screen(.{ 0, 0 }, beast.jaw_tip());
    return .{ .at = .{ x - bite[0], y - bite[1] }, .leaper = beast };
}

/// the shadow's heavy held to full (level 3): the coat flung open into wings, held still, clouds
/// of night gathering in the air and the pool eating the grass under him while the night focus
/// closes in; at full one stroke springs him off in a low arc, the wings wrap him into a dart
/// and he dives head first into the ground with a splash of night; a fin cuts a short way
/// under the grass; the beast bursts out and leaps like a fish onto the splash area, a set spot
/// close in front of him, slaps flat once (the clap: every crab inside is hit, none outside)
/// leaving its print, and rears up into him wrapped in the cloak (the way back above)
fn abyss(env: Env, style: Unfurl) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "wingshot");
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
        const pose = coat_wings(t, abyss_release);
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

        // the crabs: they lose him while he is under; the clap hits only those in the area
        const clapped = vampire_sets.since(t, abyss_clap);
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

        vampire_sets.focus(c.*, focus_center(t), focus_clear(t), abyss_focus(t), .night, t);

        // him: the coat wings held, the stroke that springs him, then the dart
        if (t < abyss_dart) {
            const near_front = near_in_front(pose);
            wing(c.*, shoulder, pose, style, t, true);
            if (!near_front) wing(c.*, shoulder, pose, style, t, false);
            vampire_sets.fx_shadow(c.*, cx, gy, 6 - lift / 2);
            try cast.vampire.put(env.arena, c.*, frame, cx, gy - lift, .{});
            if (near_front) wing(c.*, shoulder, pose, style, t, false);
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
        if (t >= abyss_burst and t < abyss_clap) {
            const grow = float(t - abyss_burst) / float(abyss_clap - abyss_burst);
            form_fx.oval(c.*, splash_x, gy + 1, splash_r * grow, splash_r * grow * 0.22, .ink, 0.5);
        }

        // the print where it dropped, under the pool the clap spreads, drawn back in under him
        if (clapped) |a| {
            hole_print(c.*, a, t);
            const spread = 8 + (splash_r - 8) * std.math.clamp(float(a) / 3, 0, 1);
            const back = float(t -| abyss_rear) / float(back_end - abyss_rear);
            hungry_pool(c.*, splash_x, spread * (1 - vampire_sets.ease_in_out(back)), t);
        }

        // the leap, the clap, the beast rearing up and drawn in to his size
        if (t >= abyss_burst and t < abyss_wrap) {
            const leap = leap_at(t);
            var beast = leap.leaper;
            var at = leap.at;
            if (vampire_sets.since(t, abyss_rear)) |a| {
                const u = vampire_sets.ease_in_out(float(a + 1) / (rear_frames + 1));
                beast = .{
                    .angle = vampire_sets.lerp(beast.angle, -std.math.pi / 2.0, u),
                    .bend = vampire_sets.lerp(beast.bend, 0, u),
                    .jaw = vampire_sets.lerp(beast.jaw, 0, u),
                    .scale = vampire_sets.lerp(1, 0.6, u),
                };
                at = .{ splash_x, vampire_sets.lerp(at[1], gy - wrap_len / 2, u) };
            }
            leaper(c.*, at, beast, t);
            if (t < abyss_clap) for (0..3) |k| {
                const back = leap_at(t -| (k + 1));
                const tail = back.leaper.screen(back.at, back.leaper.spine(-1));
                const x = tail[0] - float(k) * 2;
                if (tail[1] < gy - 2) vampire_sets.puff(c.*, x, tail[1], k / 2 + 1);
            };
        }
        if (vampire_sets.since(t, abyss_burst)) |a| splash(c.*, burst_x, a, 11, 1.1);
        if (vampire_sets.since(t, abyss_bite)) |a| if (a < 4) ink_burst(c.*, bite_x, gy - 1, a, 19);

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
            const flash = &[_]palette.Color{ .snow, .peach, .purple };
            if (a < 2) form_fx.star(c.*, splash_x + 16, gy - 4, 12, 5, flash);
            if (a < 2) form_fx.star(c.*, splash_x - 16, gy - 3, 10, 4, flash);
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

        // back: wrapped in his wings a frame, then the cloak round him slides into the coat
        if (t == abyss_wrap) {
            vampire_sets.fx_shadow(c.*, splash_x, gy, 4);
            const wrapped = Dart{ .angle = -std.math.pi / 2.0, .len = wrap_len };
            wrapped.draw(c.*, .{ splash_x, gy - wrap_len / 2 });
        }
        if (t > abyss_wrap) {
            const after = t - abyss_wrap - 1;
            const frame_back = cloak_keys[@min(cloak_keys.len - 1, after)];
            const shut = 1 - vampire_sets.ease_in_out(float(after) / cloak_frames);
            const cloak = WingPose{ .open = shut, .wing = 0, .stroke = 0, .wrap = 1 };
            const back_neck = cast.vampire.mark("neck", frame_back, splash_x, gy);
            const back_shoulder = [2]f64{ back_neck.x - 1, back_neck.y + 3 };
            vampire_sets.fx_shadow(c.*, splash_x, gy, 6);
            wing(c.*, back_shoulder, cloak, style, t, true);
            try cast.vampire.put(env.arena, c.*, frame_back, splash_x, gy, .{});
            wing(c.*, back_shoulder, cloak, style, t, false);
            if (after < 2) ink_burst(c.*, splash_x, gy - 12, after, 33);
            if (t < back_end) {
                vampire_sets.eyes_flare(c.*, cast.vampire, frame_back, splash_x, gy);
            }
        }
    }
    return out;
}

fn ladder_whip(env: Env) ![]Canvas {
    return ladder(env, .whip);
}

fn ladder_fan(env: Env) ![]Canvas {
    return ladder(env, .fan);
}

fn ladder_smoke(env: Env) ![]Canvas {
    return ladder(env, .smoke);
}

fn abyss_whip(env: Env) ![]Canvas {
    return abyss(env, .whip);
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
    .{ .name = "set_ladder_whip", .frames = n, .make = ladder_whip, .w = w, .h = h },
    .{ .name = "set_ladder_fan", .frames = n, .make = ladder_fan, .w = w, .h = h },
    .{ .name = "set_ladder_smoke", .frames = n, .make = ladder_smoke, .w = w, .h = h },
    .{ .name = "set_abyss", .frames = abyss_frames, .make = abyss_whip, .w = w, .h = h },
};

test "the falling beast meets the ground head first" {
    const apex = abyss_burst + (abyss_bite - abyss_burst) / 2;
    var last = leap_at(apex).leaper.angle;
    for (apex + 1..abyss_bite + 1) |t| {
        const angle = leap_at(t).leaper.angle;
        try std.testing.expect(angle > last);
        last = angle;
    }
    try std.testing.expect(last > 0.6);
    const bite = leap_at(abyss_bite);
    const tip = bite.leaper.screen(bite.at, bite.leaper.jaw_tip());
    try std.testing.expectApproxEqAbs(gy - 1, tip[1], 0.01);
}
