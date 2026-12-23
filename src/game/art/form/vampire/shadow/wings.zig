//! Shadow's coat unfurled into wings, their one stroke, the crescent torn off it, the coat's toss

// round 5 to 14 (kb/design/forms.txt): the coat truly becomes the wings through a calm rope, holds
// still while charging, beats once; the crescent leaves along the beat's arc; then the coat is
// tossed over his head and worn again; drawn round his neck, frames of two ticks

const std = @import("std");
const palette = @import("palette");
const vampire_ink = @import("../ink.zig");
const swarm = @import("../swarm.zig");
const trig = @import("engine:trig.zig");
const art_form_vampire_shadow = @import("../shadow.zig");

const View = art_form_vampire_shadow.View;
const float = vampire_ink.float;
const lerp = vampire_ink.lerp;
const noise = vampire_ink.noise;
const tau = std.math.tau;

/// open 0 the coat down his back .. 1 spread; wing 0 a plain hem .. 1 scalloped, fingered; stroke
/// -1 cocked back .. 0 spread and held .. 1 struck forward round him; back 0 struck .. 1 worn
/// again as the coat; ripple the wave running out through the cloth at `phase`; twist the rope
/// it is wound into
pub const Pose = struct {
    open: f64 = 0,
    wing: f64 = 0,
    stroke: f64 = 0,
    back: f64 = 0,
    ripple: f64 = 0,
    phase: f64 = 0,
    twist: f64 = 0,
};

/// frames the coat takes to unfurl into the wings; from the release to the crescent leaving, to
/// the struck hold's end; the drawn coat then takes from the struck hold onto his back, where the
/// body's own coat takes over and settles
const unfurl_frames = 8;
pub const shot_after = 2;
const struck_until = 3;
const back_frames = 8;

// the coat stays clear of the grass (round 12: "clipping the ground")
const ground_clear: f64 = 4;
// the wave through the unrolling rope (round 13: "its jiggling too much"; 0.34 before)
const rope_ripple: f64 = 0.12;
// the near wing stays behind him while the coat still hangs round his back
const near_front_from: f64 = 0.55;

/// `since` frames into the unfurl, held still once it is out (the wave dies out in two frames)
pub fn unfurling(since: f64) Pose {
    const open = @min(1, (since + 1) / (unfurl_frames + 1));
    const settled = std.math.clamp((since + 1 - (unfurl_frames + 1)) / 2, 0, 1);
    const swell = if (open < 1) @sqrt(trig.sin(std.math.pi * open)) else 0.55 * (1 - settled);
    const rope_wave = std.math.clamp((open - rope_end) / 0.3, 0, 1);
    return .{
        .open = open,
        .wing = fingered(open),
        .ripple = rope_ripple * @min(swell, rope_wave * 2),
        .phase = since,
        .twist = 1 - vampire_ink.ease_in_out(rope_wave),
    };
}

/// `after` frames past the release: raised a frame, down in two, then the way back; `back` past 1
/// the coat is his body's again
pub fn striking(after: usize) Pose {
    const back = std.math.clamp(float(after -| struck_until) / back_frames, 0, 1);
    return .{
        .open = 1,
        .wing = 1,
        .stroke = switch (after) {
            0 => -1,
            1 => 0.45,
            else => 1,
        },
        .back = back,
        .ripple = 0.2 * trig.sin(std.math.pi * back),
        // the wave goes on from a hold of the mockup's length
        .phase = float(after + 16),
    };
}

// the fingers and the scalloped hem cut into the cloth only once it is half spread
fn fingered(open: f64) f64 {
    return vampire_ink.ease_in_out(std.math.clamp((open - 0.35) / 0.65, 0, 1));
}

/// the near wing (from the front and behind both) is drawn over his body
pub fn before_him(view: View, pose: Pose) bool {
    const thrown = pose.stroke > 0 and pose.back < 0.3;
    return switch (view) {
        .side => if (pose.back > 0)
            pose.back < 0.3
        else
            pose.stroke <= 0 and pose.open >= near_front_from,
        // struck they close round before him, else they hang and stand behind his shoulders
        .front => thrown,
        .back => !thrown,
    };
}

// a wing's points round the shoulder: the wrist (a short arm), four finger tips top to bottom
// and the hem where the membrane meets the body (round 7: "a bigger wing area, not so huge
// arms"); the coat hangs down his back, spread it is a broad membrane from above his head
// down to the old hem, cocked back before the stroke, struck a fan thrown forward round him
// (each finger turned about as far, so the fan keeps its shape through the stroke); the rope
// it is lashed into is longer than the spread (round 13: it cracks at its tip, then unrolls finger
// by finger); tossed it is up over his head, bunched, landed it is on his back, the hem still
// swung out behind; from the front and behind a pair of them, one mirrored over
const Cut = struct {
    hang: [6][2]f64 = .{
        .{ -4, -12 }, .{ -6, -7 }, .{ -7, -2 }, .{ -7, 3 }, .{ -7, 7 }, .{ -1, 9 },
    },
    spread: [6][2]f64 = .{
        .{ -6, -9 }, .{ -14, -22 }, .{ -26, -16 }, .{ -31, -4 }, .{ -26, 8 }, .{ -6, 15 },
    },
    cocked: [6][2]f64 = .{
        .{ -9, -6 }, .{ -21, -16 }, .{ -30, -6 }, .{ -30, 7 }, .{ -22, 16 }, .{ -6, 15 },
    },
    struck: [6][2]f64 = .{
        .{ 7, 4 }, .{ 15, 10 }, .{ 21, 2 }, .{ 21, -7 }, .{ 14, -13 }, .{ 4, 14 },
    },
    rope: [6][2]f64 = .{
        .{ -12, -7 }, .{ -33, -7 }, .{ -35, -6 }, .{ -36, -5 }, .{ -34, -4 }, .{ -9, -4 },
    },
    tossed: [6][2]f64 = .{
        .{ -3, -13 }, .{ -6, -29 }, .{ -10, -28 }, .{ -13, -26 }, .{ -15, -23 }, .{ -3, 6 },
    },
    landed: [6][2]f64 = .{
        .{ -4, -12 }, .{ -7, -7 }, .{ -9, -2 }, .{ -11, 3 }, .{ -12, 6 }, .{ -3, 9 },
    },
    // px the struck fan may hang past the grass line (toward the viewer it lies lower)
    low: f64 = 0,
};
const cuts = std.EnumArray(View, Cut).init(.{
    .side = .{},
    .front = .{
        .spread = .{
            .{ -6, -9 }, .{ -14, -22 }, .{ -26, -17 }, .{ -32, -6 }, .{ -25, 5 }, .{ -7, 6 },
        },
        .cocked = .{
            .{ -9, -8 }, .{ -20, -22 }, .{ -30, -13 }, .{ -32, 0 }, .{ -24, 10 }, .{ -5, 13 },
        },
        .struck = .{
            .{ -12, 3 }, .{ -25, -7 }, .{ -24, 5 }, .{ -16, 13 }, .{ -6, 17 }, .{ 0, 8 },
        },
        .rope = .{
            .{ -11, -9 }, .{ -31, -15 }, .{ -33, -14 }, .{ -34, -12 }, .{ -32, -11 }, .{ -8, -5 },
        },
        .low = 12,
    },
    .back = .{
        .spread = .{
            .{ -6, -9 }, .{ -14, -22 }, .{ -26, -17 }, .{ -32, -6 }, .{ -25, 5 }, .{ -7, 6 },
        },
        .cocked = .{
            .{ -9, -4 }, .{ -22, -14 }, .{ -31, -4 }, .{ -31, 7 }, .{ -22, 15 }, .{ -5, 14 },
        },
        .struck = .{
            .{ -8, -8 }, .{ -13, -23 }, .{ -20, -18 }, .{ -22, -9 }, .{ -16, -1 }, .{ -4, 7 },
        },
        .rope = .{
            .{ -11, -4 }, .{ -31, -1 }, .{ -33, 0 }, .{ -34, 1 }, .{ -32, 2 }, .{ -8, -1 },
        },
    },
});
// the open fraction where the rope is out and cracks, and where each finger unrolls
const rope_end: f64 = 0.4;
const rope_unroll = [6]f64{ 0.4, 0.4, 0.48, 0.56, 0.64, 0.64 };
const rope_unroll_len: f64 = 0.32;
// the share of the toss spent going up over his head; the rest falls down his back
const toss_up: f64 = 0.45;

// a point turned round the shoulder by `u` from `from` to `to` (the short way), its reach
// eased along; past 1 it overshoots
fn turn(from: [2]f64, to: [2]f64, u: f64) [2]f64 {
    const a0 = trig.atan2(from[1], from[0]);
    var a1 = trig.atan2(to[1], to[0]);
    if (@abs(a1 - a0) > std.math.pi) a1 += if (a1 < a0) tau else -tau;
    const r0 = trig.hypot(from[0], from[1]);
    const r = r0 + (trig.hypot(to[0], to[1]) - r0) * @min(1, u);
    const a = a0 + (a1 - a0) * u;
    return .{ trig.cos(a) * r, trig.sin(a) * r };
}

// eased out past 1 and back (a cloth snapping taut)
fn back_out(u: f64) f64 {
    const v = std.math.clamp(u, 0, 1) - 1;
    return 1 + 2.4 * v * v * v + 1.4 * v * v;
}

// a wing point while the coat unfurls (`open` below 1), hanging at 0
fn unfurled(cut: *const Cut, k: usize, open: f64, to: [2]f64) [2]f64 {
    const rope = cut.rope[k];
    if (open < rope_end) return turn(cut.hang[k], rope, vampire_ink.ease_out(open / rope_end));
    return turn(rope, to, back_out((open - rope_unroll[k]) / rope_unroll_len));
}

// a wing point on the way back from the struck fan (`u` 0) to the hanging coat (1): the toss
// (round 14 pick), bunched and thrown up over his head, it falls down his back
fn worn(cut: *const Cut, k: usize, u: f64) [2]f64 {
    const up = vampire_ink.ease_out(u / toss_up);
    if (u < toss_up) return turn(cut.struck[k], cut.tossed[k], up);
    const fall = vampire_ink.ease_in_out((u - toss_up) / (1 - toss_up));
    return turn(cut.tossed[k], cut.landed[k], fall);
}

// the stroke turns each point round the shoulder, from the side over the top (never straight
// across the body)
fn swing(from: [2]f64, to: [2]f64, u: f64, over_top: bool) [2]f64 {
    const a0 = trig.atan2(from[1], from[0]);
    var a1 = trig.atan2(to[1], to[0]);
    if (over_top and a1 < a0) a1 += tau;
    if (!over_top and @abs(a1 - a0) > std.math.pi) a1 += if (a1 < a0) tau else -tau;
    const a = lerp(a0, a1, u);
    const r = lerp(trig.hypot(from[0], from[1]), trig.hypot(to[0], to[1]), u);
    return .{ trig.cos(a) * r, trig.sin(a) * r };
}

// the wave's turn round the shoulder at reach `r`: none at the root, growing to the tips, a
// crest running outward as `phase` grows
fn bend(pose: Pose, r: f64) f64 {
    return pose.ripple * (r / 30) * trig.sin(r * 0.32 - pose.phase);
}

// a point round the shoulder turned by the wave
fn rippled(pose: Pose, shoulder: [2]f64, p: [2]f64) [2]f64 {
    const d = [2]f64{ p[0] - shoulder[0], p[1] - shoulder[1] };
    const a = bend(pose, trig.hypot(d[0], d[1]));
    return .{
        shoulder[0] + d[0] * trig.cos(a) - d[1] * trig.sin(a),
        shoulder[1] + d[0] * trig.sin(a) + d[1] * trig.cos(a),
    };
}

// the far wing turned up behind the near one, so both read (a v of two wings)
const far_turn: f64 = 0.42;

/// which wing: from the side the far one behind the near one, else one of the pair
const Which = enum { near, far };

// the lowest the cloth hangs
fn grass_line(place: Place, pose: Pose) f64 {
    const low = cuts.getPtrConst(place.view).low * @max(0, pose.stroke) * (1 - pose.back);
    return place.ground - ground_clear + low;
}

fn skeleton(place: Place, pose: Pose, which: Which) [6][2]f64 {
    const cut = cuts.getPtrConst(place.view);
    const lowest = grass_line(place, pose);
    var points: [6][2]f64 = undefined;
    for (&points, 0..) |*p, k| {
        const s0 = cut.spread[k];
        const k0 = cut.struck[k];
        const finger = if (pose.stroke < 0)
            swing(s0, cut.cocked[k], -pose.stroke, false)
        else
            swing(s0, k0, pose.stroke, place.view == .side);
        const hem = [2]f64{ lerp(s0[0], k0[0], @max(0, pose.stroke)), s0[1] };
        const flung = if (k == 5) hem else finger;
        const held = if (pose.open >= 1) flung else unfurled(cut, k, pose.open, flung);
        var q = if (pose.back > 0) worn(cut, k, pose.back) else held;
        if (which == .far and k < 5) {
            const lift = far_turn * pose.open * (1 - pose.back);
            const c = trig.cos(lift);
            const s = trig.sin(lift);
            q = .{ q[0] * c - q[1] * s, q[0] * s + q[1] * c };
        }
        const wide = place.wide;
        p.* = .{ place.shoulder[0] + q[0] * wide, @min(lowest, place.shoulder[1] + q[1] * wide) };
    }
    return points;
}

/// where a wing hangs: the shoulder and the grass under his feet; `wide` as many times the first
/// body level's wing
pub const Place = struct { view: View, shoulder: [2]f64, ground: f64, wide: f64 = 1 };

const Membrane = struct {
    shoulder: [2]f64,
    points: [6][2]f64,
    scallop: f64,
    pose: Pose,

    pub fn in(m: *const Membrane, x: f64, y: f64) bool {
        const s = m.shoulder;
        const d = [2]f64{ x - s[0], y - s[1] };
        const q = &m.points;
        const p = if (m.pose.ripple == 0) [2]f64{ x, y } else p: {
            const a = -bend(m.pose, trig.hypot(d[0], d[1]));
            const c = trig.cos(a);
            const n = trig.sin(a);
            break :p .{ s[0] + d[0] * c - d[1] * n, s[1] + d[0] * n + d[1] * c };
        };
        var inside = art_form_vampire_shadow.triangle(p, s, q[0], q[5]);
        for (1..5) |k| inside = inside or art_form_vampire_shadow.triangle(p, q[0], q[k], q[k + 1]);
        if (!inside) return false;
        if (m.scallop <= 0) return true;
        for (1..4) |k| {
            const from = q[k];
            const to = q[k + 1];
            const mid = [2]f64{ (from[0] + to[0]) / 2, (from[1] + to[1]) / 2 };
            const out = [2]f64{ mid[0] - q[0][0], mid[1] - q[0][1] };
            const len = @max(0.001, trig.hypot(out[0], out[1]));
            const half = trig.hypot(to[0] - from[0], to[1] - from[1]) / 2;
            const dx = p[0] - (mid[0] + out[0] / len * half * 0.5);
            const dy = p[1] - (mid[1] + out[1] / len * half * 0.5);
            const bite = half * 0.9 * m.scallop;
            if (trig.hypot(dx, dy) < bite) return false;
        }
        return true;
    }
};

// the scallops close as the coat is bunched and worn again, by this share of the way back
const scallop_shut: f64 = 0.35;

fn scallop_of(pose: Pose) f64 {
    if (pose.back <= 0) return pose.wing;
    return pose.wing * (1 - std.math.clamp(pose.back / scallop_shut, 0, 1));
}

/// the opened coat as a wing: one broad membrane of night, its hem scalloped deep between the
/// pointed fingers; the near wing lit purple along its leading edge (shoulder, wrist, top
/// finger), navy folds that become its fingers as it spreads, a snow thumb claw at the wrist, a
/// navy rim; the coat's wine lining shows (round 11 pick): a trim turned out along the near
/// wing's edges and the far wing's inside, bands of it where the rope twists; struck, wind
/// arcs off the tips and grass thrown
pub fn draw(pen: anytype, place: Place, pose: Pose, t: usize, which: Which) void {
    if (pose.open <= 0 or pose.back >= 1) return;
    const shoulder = place.shoulder;
    const q = skeleton(place, pose, which);
    const membrane: Membrane = .{
        .shoulder = shoulder,
        .points = q,
        .scallop = scallop_of(pose),
        .pose = pose,
    };
    var mask: art_form_vampire_shadow.Mask = undefined;
    cover(&mask, &membrane);
    // from the front the lining shows until the stroke turns the cloth's outside round to us
    const lining = which == .far or (place.view == .front and pose.stroke <= 0 and pose.back == 0);
    const inside: palette.Color = if (lining) .wine else .ink;
    const lowest = grass_line(place, pose) + 1;
    for (0..mask.size[1]) |row| for (0..mask.size[0]) |column| {
        if (!mask.holds(row, column)) continue;
        const x = mask.from[0] + float(column);
        const y = mask.from[1] + float(row);
        if (y > lowest) continue;
        const rim = !mask.has(x, y - 1) or !mask.has(x, y + 1) or
            !mask.has(x + 1, y) or !mask.has(x - 1, y);
        if (rim) {
            const arm = art_form_vampire_shadow.capsule(x, y, shoulder, q[0], 0.8) or
                art_form_vampire_shadow.capsule(x, y, q[0], q[1], 0.8);
            const leading = which == .near and arm;
            pen.put(x, y, if (leading) .purple else .navy);
            continue;
        }
        const near_edge = !mask.has(x - 2, y) or !mask.has(x + 2, y) or
            !mask.has(x, y - 2) or !mask.has(x, y + 2);
        const lined = near_edge and which == .near and pose.back < 0.5;
        const wound = (x - shoulder[0]) * 0.8 + (y - shoulder[1]) * 1.4 + float(t) * 2;
        const turn_of = art_form_vampire_shadow.wrapped(wound, 5);
        const band = pose.twist > 0.05 and turn_of < 2.2 * pose.twist;
        pen.put(x, y, if (lined or band) .wine else inside);
    };
    if (which == .far) return;

    // the coat's folds hang from the shoulder; spread they gather at the wrist as its fingers
    const root = [2]f64{
        lerp(shoulder[0], q[0][0], pose.wing),
        lerp(shoulder[1], q[0][1], pose.wing),
    };
    const crease: palette.Color = if (lining) .ink else .navy;
    for (q[2..5]) |tip| {
        var s: f64 = 0.15;
        while (s <= 0.85) : (s += 0.07) {
            const on = [2]f64{ lerp(root[0], tip[0], s), lerp(root[1], tip[1], s) };
            const fold = rippled(pose, shoulder, on);
            if (membrane.in(fold[0], fold[1])) pen.put(fold[0], fold[1], crease);
        }
    }
    const thumb = rippled(pose, shoulder, q[0]);
    pen.put(thumb[0], thumb[1] - 1, .snow);
    if (pose.back == 0 and pose.open < 1) crack(pen, shoulder, q, pose);
    if (pose.stroke > 0.9 and pose.back < 0.15) wind(pen, place, q, t);
}

// the membrane's px: the window of its points and the wave's slack round them
fn cover(mask: *art_form_vampire_shadow.Mask, membrane: *const Membrane) void {
    const slack: f64 = if (membrane.pose.ripple == 0) 0 else 6;
    var from = membrane.shoulder;
    var to = membrane.shoulder;
    for (membrane.points) |p| {
        from = .{ @min(from[0], p[0]), @min(from[1], p[1]) };
        to = .{ @max(to[0], p[0]), @max(to[1], p[1]) };
    }
    from = .{ from[0] - slack, from[1] - slack };
    to = .{ to[0] + slack, to[1] + slack };
    mask.over(from, to);
    mask.add(from, to, membrane);
}

// the stroke's wind: an arc ahead of each finger tip, grass thrown up under him
fn wind(pen: anytype, place: Place, q: [6][2]f64, t: usize) void {
    for (q[1..4], 0..) |tip, k| {
        var s: f64 = -1;
        while (s <= 1) : (s += 0.5) {
            const off = art_form_vampire_shadow.turned(place.view, 3 + @abs(s) * 1.5, s * 3);
            pen.put(tip[0] + off[0], tip[1] + off[1], if (k == 1) .navy else .purple);
        }
    }
    for (0..5) |k| {
        const x = place.shoulder[0] - 6 + float(k) * 6;
        pen.put(x, place.ground - float((t + k) % 3), if (k % 2 == 0) .lime else .green);
    }
}

// the crack of air off the rope's end: a small arc of snow past the tip, along its reach, and
// a ring of sky round it
fn crack(pen: anytype, shoulder: [2]f64, q: [6][2]f64, pose: Pose) void {
    const step = 1.0 / float(unfurl_frames + 1);
    if (pose.open < rope_end or pose.open >= rope_end + step) return;
    const tip = rippled(pose, shoulder, q[2]);
    const out = [2]f64{ tip[0] - shoulder[0], tip[1] - shoulder[1] };
    const len = @max(0.001, trig.hypot(out[0], out[1]));
    const dir = [2]f64{ out[0] / len, out[1] / len };
    var s: f64 = -2.5;
    while (s <= 2.5) : (s += 1) {
        const past = 3 - @abs(s) * 0.6;
        pen.put(tip[0] + dir[0] * past - dir[1] * s, tip[1] + dir[1] * past + dir[0] * s, .snow);
    }
    for (0..4) |m| {
        const a = float(m) * tau / 4 + 0.4;
        const x = tip[0] + dir[0] * 4 + trig.cos(a) * 4;
        pen.put(x, tip[1] + dir[1] * 4 + trig.sin(a) * 3, .sky);
    }
}

/// the stroke's smear: the arc the wing's fingers sweep through this frame, round the shoulder
/// at their reach, purple at the front, navy behind; the crescent leaves along it
pub fn smear(pen: anytype, place: Place, from: f64, to: f64) void {
    const cut = cuts.getPtrConst(place.view);
    const shoulder = place.shoulder;
    if (place.view != .side) return closing(pen, place, @max(0, from), to);
    const p0 = swing(cut.spread[2], cut.struck[2], @max(0, from), true);
    const p1 = swing(cut.spread[2], cut.struck[2], to, true);
    const a0 = trig.atan2(p0[1], p0[0]);
    var a1 = trig.atan2(p1[1], p1[0]);
    if (a1 < a0) a1 += tau;
    var a = a0;
    while (a <= a1) : (a += 0.04) {
        const front = (a - a0) / @max(0.001, a1 - a0);
        for (0..3) |k| {
            const r = crescent_r - float(k) * 1.5;
            const x = shoulder[0] + trig.cos(a) * r;
            const y = shoulder[1] + trig.sin(a) * r * crescent_squash;
            if (y > place.ground + 1) continue;
            band_dot(pen, x, y, k, front);
        }
    }
}

// from the front and behind both wings sweep in ahead of him, from his sides to the middle (one
// half; the other is its mirror)
fn closing(pen: anytype, place: Place, from: f64, to: f64) void {
    const widest = 2.2;
    const a0 = widest * (1 - from);
    const a1 = widest * (1 - to);
    var a = a0;
    while (a >= a1) : (a -= 0.04) {
        const front = (a0 - a) / @max(0.001, a0 - a1);
        for (0..3) |k| {
            const r = crescent_r - float(k) * 1.5;
            const ahead = trig.cos(a) * r * crescent_squash;
            const off = art_form_vampire_shadow.turned(place.view, ahead, -trig.sin(a) * r);
            band_dot(pen, place.shoulder[0] + off[0], place.shoulder[1] + off[1], k, front);
        }
    }
}

fn band_dot(pen: anytype, x: f64, y: f64, lane: usize, front: f64) void {
    if (!pen.kept(x, y, 0.4 + front * 0.6)) return;
    pen.put(x, y, if (lane == 0 and front > 0.6) .purple else .navy);
}

/// the crescent's reach round where it was thrown from, squashed flat across its way
pub const crescent_r: f64 = 22;
pub const crescent_squash: f64 = 0.72;

/// the crescent's middle `age` frames after the throw: fast out of the stroke, slowing a little
pub fn crescent_front(age: f64) f64 {
    return age * 7 - age * age * 0.06;
}

/// a crescent in flight: frames since the throw, its size (1 the mockup's), the frame it falls
/// apart at (or broke on a wall)
pub const Crescent = struct { age: f64, size: f64 = 1, ends: f64 = 18, shards: usize = 7 };

/// frames a crescent takes to fall apart
pub const apart_frames = 6;

/// the fragmented crescent (picked round 6, "a bit more shadowy"): the stroke's arc torn off the
/// wing (round 7: aligned with the stroke), thick ink shards with gaps, a purple lit front
/// edge, each wobbling and drifting apart as it flies and trailing smoke of night that rises;
/// at its end the shards fly apart and burst into smoke
pub fn crescent(pen: anytype, place: Place, flown: Crescent, t: usize) void {
    const age = flown.age;
    const size = flown.size;
    const apart = age * 0.18;
    const scatter = @max(0, age - flown.ends);
    const front = crescent_front(@min(age, flown.ends + 8));
    const middle = art_form_vampire_shadow.turned(place.view, front, 0);
    const center = [2]f64{ place.shoulder[0] + middle[0], place.shoulder[1] + middle[1] };
    // more shards are shorter ones: the gaps stay
    const half = 0.12 * 7 / float(flown.shards);
    for (0..flown.shards) |k| {
        const mid = (float(k) / float(flown.shards - 1) - 0.5) * 2.1;
        const wobble = (noise(k, t / 2) - 0.5) * apart;
        const drift = [2]f64{
            scatter * (1.5 + noise(k, 9) * 2), scatter * mid * 2.2,
        };
        const fall = scatter * scatter * 0.06;
        const rr = (crescent_r + wobble + @abs(mid) * apart) * size;
        const shard: Shard = .{
            .view = place.view,
            .center = center,
            .drift = drift,
            .fall = fall,
        };
        const head = shard.at(mid, rr);
        if (age > 0) for (0..3) |m| {
            const behind = float(m + 1) * 4.5 + float(t % 2) + 2;
            const back = art_form_vampire_shadow.turned(place.view, -behind, 0);
            const rise = float(m) * 1.2;
            if (scatter < 4) swarm.puff(pen, head[0] + back[0], head[1] + back[1] - rise, m);
        };
        if (scatter > 0) {
            const puff = @as(usize, @intFromFloat(age)) / 3 % 3;
            if (scatter < 6) swarm.puff(pen, head[0], head[1] - scatter * 0.5, puff);
            if (!pen.kept(float(k), float(t), 1 - scatter / 4)) continue;
        }
        const thick = (3.4 - @abs(mid) * 0.8) * size;
        var a = mid - half;
        while (a <= mid + half) : (a += 0.03 / size) {
            var d: f64 = -thick;
            while (d <= 0.5) : (d += 1) {
                const at = shard.at(a, rr + d);
                if (place.view == .side and at[1] > place.ground + 1) continue;
                const lit = @abs(a - mid) < 0.04 and age < 6;
                const edge: palette.Color = if (lit) .snow else .purple;
                const body: palette.Color = if (d < -thick + 1) .navy else .ink;
                pen.put(at[0], at[1], if (d > -0.5) edge else body);
            }
        }
    }
}

const Shard = struct {
    view: View,
    center: [2]f64,
    drift: [2]f64,
    fall: f64,

    // a point of the arc at angle `a` off its way, `r` out
    fn at(self: Shard, a: f64, r: f64) [2]f64 {
        const ahead = trig.cos(a) * r;
        const across = trig.sin(a) * r;
        // squashed flat up and down the screen, whichever way that lies
        const off = switch (self.view) {
            .side => [2]f64{ ahead + self.drift[0], across * crescent_squash + self.drift[1] },
            .front => [2]f64{ across + self.drift[1], ahead * crescent_squash + self.drift[0] },
            .back => [2]f64{ across + self.drift[1], -ahead * crescent_squash - self.drift[0] },
        };
        return .{ self.center[0] + off[0], self.center[1] + off[1] + self.fall };
    }
};

test "wings: the coat hangs closed, opens in one go to a held spread, and is worn again" {
    const t = std.testing;
    try t.expect(unfurling(0).open < 0.2);
    try t.expectEqual(@as(f64, 1), unfurling(unfurl_frames).open);
    const held = unfurling(40);
    try t.expectEqual(@as(f64, 0), held.ripple);
    try t.expectEqual(@as(f64, 0), held.twist);
    try t.expectEqual(@as(f64, 1), striking(struck_until + back_frames).back);
}
