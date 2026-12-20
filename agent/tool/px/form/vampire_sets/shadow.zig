//! set d, the shadow: five light sets, three shadow projectiles, nightfall (round 3 page)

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

const fling_keys = vampire_sets.timeline(&.{
    .{ 0, 4 }, .{ 1, 14 }, .{ 7, 6 }, .{ 0, 1 },
});
const arm_out = 5;
const arm_hit = 11;
const arm_back = 18;

/// shade hands, light: a low fling; a long arm of ink skims out of the vampire's shadow along
/// the ground, rears at the crab and rakes it, then slides back
fn hands(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "shade");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 44;
    const mob_x: f64 = 126;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(43);
        const frame = fling_keys[t];
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        const struck = vampire_sets.since(t, arm_hit);
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = mob_x + (if (struck) |a| @min(5, float(a) * 1.5) else 0),
            .gy = gy,
            .hurt = if (struck) |a| (if (a < 8) a / 3 else null) else null,
            .flash = struck == 0,
            .dark = if (struck != null) 0.15 else 0,
        });
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        if (t >= arm_out and t < arm_back + 8) {
            const out_u = vampire_sets.ease_out(float(t - arm_out) / float(arm_hit - arm_out));
            const back_u = if (t > arm_back) vampire_sets.ease_in(float(t - arm_back) / 8) else 0;
            const reach = vampire_sets.lerp(cx + 4, mob_x - 12, out_u * (1 - back_u));
            const rear: f64 = if (t >= arm_hit - 2 and t < arm_back) 12 else 2;
            shade_arm(c.*, .{ cx + 2, gy }, .{ reach, gy - rear }, t, 1);
            motes(c.*, (cx + reach) / 2, (reach - cx) / 2, t, 5, 7);
        }
        if (struck) |a| {
            vampire_sets.claws(
                c.*,
                .{ mob_x - 16, gy - 18 },
                .{ mob_x - 2, gy - 3 },
                -2,
                a,
                3,
                2,
                vampire_sets.night_ramp,
            );
            vampire_sets.hit(c.*, mob_x - 7, gy - 10, a, true);
            vampire_sets.spray(c.*, mob_x - 6, gy - 10, gy, a, 23, 6, -0.6, 1.5);
        }
    }
    return out;
}

const grab_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 2, 20 }, .{ 5, 14 }, .{ 7, 8 }, .{ 0, 1 },
});
const grab_rise = 5;
const grab_catch = 14;
const grab_pull = 23;
const grab_sink = 38;

/// shade hands, light hold: arms low and wide; a ring of hands claws up out of the ground round
/// the vampire, both sides, each near crab is grabbed by the legs and dragged in close; the
/// hands sink back
fn hands_hold(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "shade");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 100;
    const crabs = [_]f64{ 52, 146, 170 };
    const spots = [_]f64{ -40, -26, -12, 14, 28, 42 };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(44);
        const frame = grab_keys[t];
        const pull = vampire_sets.ease_in(float(t -| grab_pull) / 8);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        if (t >= grab_rise and t < grab_sink + 6) {
            const rx: f64 = if (t < grab_sink) @min(
                46,
                float(t - grab_rise) * 5,
            ) else 46 - float(t - grab_sink) * 8;
            form_fx.oval(c.*, cx, gy + 1, rx, 2.5, .navy, 0.5);
            motes(c.*, cx, rx, t, 10, 11);
        }
        for (crabs, 0..) |mx, k| {
            const left = mx < cx;
            const near = if (left) cx - 22 else cx + 20 + float(k - 1) * 12;
            const x = vampire_sets.lerp(mx, near, pull);
            const caught = t >= grab_catch;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = x,
                .gy = gy,
                .flip = !left,
                .hurt = if (caught and t < grab_sink) (t / 3) % 3 else null,
                .flash = t == grab_catch,
                .dark = if (caught) 0.15 else 0,
            });
            if (caught and t < grab_sink) {
                const hand_x = x + (if (left) @as(f64, 4) else -4);
                shade_arm(c.*, .{ hand_x, gy + 1 }, .{ hand_x, gy - 5 }, t, k);
            }
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        if (t >= grab_rise and t < grab_catch) {
            const rise = vampire_sets.ease_out(float(t - grab_rise) / 6);
            for (spots, 0..) |dx, k| {
                shade_arm(
                    c.*,
                    .{ cx + dx, gy + 1 },
                    .{ cx + dx * 1.15, gy - 2 - rise * 8 },
                    t,
                    k + 3,
                );
            }
        }
        if (t == grab_catch) for (crabs) |mx| vampire_sets.hit(c.*, mx, gy - 6, 0, false);
        if (t >= grab_rise and t < grab_sink) vampire_sets.eyes_flare(
            c.*,
            cast.vampire.mark("face", frame, cx, gy),
            t,
        );
    }
    return out;
}

/// a blade of shadow grown from the hand along `angle`: a curved sickle, ink core, purple
/// back edge, a snow edge glint on its cutting side
fn shadow_blade(c: Canvas, hand: [2]f64, angle: f64, length: f64, t: usize) void {
    var d: f64 = 0;
    while (d <= length) : (d += 0.5) {
        const u = d / length;
        const bend = u * u * 6;
        const a = angle + 0.6 * u;
        const x = hand[0] + @cos(angle) * d - @sin(angle) * bend * 0.4 + @cos(a) * 0;
        const y = hand[1] + @sin(angle) * d + @cos(angle) * bend * 0.4;
        const width: f64 = if (u < 0.85) 2 else 1;
        c.put(x, y, .ink);
        if (width > 1) c.put(x - @sin(angle), y + @cos(angle), .navy);
        c.put(x + @sin(angle), y - @cos(angle), if (@mod(d + float(t), 5) < 1) .snow else .purple);
    }
}

/// a sweep of the shadow blade: a broad crescent in the night ramp, smoke left along it
fn blade_sweep(c: Canvas, cx: f64, cy: f64, r: f64, from: f64, to: f64, age: usize, t: usize) void {
    if (age > 4) return;
    var a = from;
    const stride: f64 = if (to > from) 0.05 else -0.05;
    while ((stride > 0 and a <= to) or (stride < 0 and a >= to)) : (a += stride) {
        const u = (a - from) / (to - from);
        const thick = @sin(u * std.math.pi) * 4;
        var k: f64 = 0;
        while (k <= thick) : (k += 1) {
            const rr = r - k;
            const x = cx + @cos(a) * rr;
            const y = cy + @sin(a) * rr * 0.75;
            const color: palette.Color = switch (age) {
                0 => if (k < 1) .snow else .purple,
                1 => if (k < 1) .purple else .navy,
                2 => .navy,
                else => if (Canvas.keep_at(x, y, 0.5)) .ink else continue,
            };
            c.put(x, y, color);
        }
        if (age > 0 and @mod(a * 7, 2) < 0.2) vampire_sets.murk(
            c,
            cx + @cos(a) * r,
            cy + @sin(a) * r * 0.75 - float(age),
            2,
            1.5,
            0.6,
            float(t),
        );
    }
}

const blade_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 1, 7 }, .{ 2, 3 }, .{ 3, 8 }, .{ 10, 6 }, .{ 11, 1 },
});
const blade_cut = 10;

/// night blade, light: the hand grows a long curved blade of shadow while it winds up; one
/// big swing leaves a crescent of night and ink smoke, the crab is cut and thrown back
fn blade(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "rake");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 56;
    const mob_x: f64 = 96;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(45);
        const frame = blade_keys[t];
        const cut = vampire_sets.since(t, blade_cut);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = mob_x + (if (cut) |a| vampire_sets.ease_out(float(a) / 5) * 10 else 0),
            .gy = gy,
            .hurt = if (cut) |a| (if (a < 10) a / 3 else null) else null,
            .flash = cut == 0,
            .dark = if (cut != null) 0.2 else 0,
        });
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        const hand_mark = cast.vampire.mark("hand", frame, cx, gy);
        const hand = [2]f64{ hand_mark.x, hand_mark.y };
        const grown = std.math.clamp(float(t -| 3) / 6, 0, 1);
        switch (frame) {
            1 => shadow_blade(c.*, hand, -2.0, 6 + 16 * grown, t),
            2 => shadow_blade(c.*, hand, 0.2, 22, t),
            3 => shadow_blade(c.*, hand, 1.4, 20, t),
            else => {},
        }
        if (frame == 1) form_fx.converge(
            c.*,
            t,
            8,
            6,
            10,
            hand[0],
            hand[1],
            0,
            &.{ .purple, .navy },
            2,
        );
        if (cut) |a| {
            blade_sweep(c.*, cx + 2, gy - 14, 26, -1.9, 1.2, a, t);
            vampire_sets.hit(c.*, mob_x - 6, gy - 10, a, true);
            vampire_sets.spray(c.*, mob_x - 5, gy - 10, gy, a, 29, 8, -0.4, 1.8);
            if (a < 12) motes(c.*, mob_x - 4, 6, t, 4, 13);
        }
    }
    return out;
}

const reap_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 2, 8 }, .{ 4, 3 }, .{ 3, 3 }, .{ 4, 3 }, .{ 3, 3 }, .{ 4, 3 }, .{ 3, 3 },
    .{ 7, 8 }, .{ 0, 1 },
});
const reap_from = 11;
const reap_turn = 6;

/// night blade, light hold: the blade grows long while held, then a full circle reap round
/// the body, twice, a ring of night cutting every crab on both sides, smoke hanging after
fn reap(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "shade");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 100;
    const crabs = [_]f64{ 62, 136, 160 };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(46);
        const frame = reap_keys[t];
        const spun = vampire_sets.since(t, reap_from);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        for (crabs, 0..) |mx, k| {
            const left = mx < cx;
            var struck: ?usize = null;
            if (spun) |a| {
                const angle: f64 = if (left) std.math.pi else 0;
                var at: usize = 0;
                while (at <= a) : (at += 1) {
                    const sweep = float(at) / reap_turn * tau;
                    if (sweep >= angle + float(k % 2) * 0.3) {
                        struck = a - at;
                        break;
                    }
                }
            }
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx + (if (struck) |a| (if (left) -@min(
                    5,
                    float(a),
                ) else @min(5, float(a))) else 0),
                .gy = gy,
                .flip = !left,
                .hurt = if (struck) |a| (if (a < 9) a / 3 else null) else null,
                .flash = struck == 0 or (if (struck) |a| a == reap_turn else false),
                .dark = if (struck != null) 0.2 else 0,
            });
            if (struck) |a| {
                vampire_sets.hit(c.*, mx, gy - 10, a % reap_turn, a < reap_turn);
                vampire_sets.spray(
                    c.*,
                    mx,
                    gy - 10,
                    gy,
                    a,
                    k * 7 + 31,
                    6,
                    if (left) -2.4 else -0.7,
                    1.6,
                );
            }
        }
        if (spun) |a| if (a < reap_turn * 2 + 4) {
            const head = float(a) / reap_turn * tau;
            const r: f64 = 34;
            for (0..12) |trail| {
                const ang = head - float(trail) * 0.16;
                if (@sin(ang) < 0) blade_dot(c.*, cx, gy - 10, r, ang, trail / 3);
            }
        };
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        if (frame == 2) {
            const hand = cast.vampire.mark("hand", frame, cx, gy);
            shadow_blade(c.*, .{ hand.x, hand.y }, -0.3, 8 + float(t) * 1.4, t);
        }
        if (spun) |a| if (a < reap_turn * 2 + 4) {
            const head = float(a) / reap_turn * tau;
            const r: f64 = 34;
            for (0..12) |trail| {
                const ang = head - float(trail) * 0.16;
                if (@sin(ang) >= 0) blade_dot(c.*, cx, gy - 10, r, ang, trail / 3);
            }
            if (a % 3 == 0) vampire_sets.murk(
                c.*,
                cx + @cos(head) * r,
                gy - 10 + @sin(head) * r * 0.3,
                3,
                2,
                0.6,
                float(t),
            );
        };
        if (spun) |a| if (a >= reap_turn * 2 and a < reap_turn * 2 + 14) motes(
            c.*,
            cx,
            34,
            t,
            10,
            17,
        );
    }
    return out;
}

/// one step of the reap's ring: a short arc of the crescent at angle `ang`, fading by trail
fn blade_dot(c: Canvas, cx: f64, cy: f64, r: f64, ang: f64, trail: usize) void {
    var k: f64 = 0;
    while (k < 4 - float(trail)) : (k += 1) {
        const rr = r - k * 2;
        const x = cx + @cos(ang) * rr;
        const y = cy + @sin(ang) * rr * 0.3;
        const color: palette.Color = switch (trail) {
            0 => if (k < 1) .snow else .purple,
            1 => .purple,
            2 => .navy,
            else => .ink,
        };
        c.put(x, y, color);
        c.put(x + 1, y, color);
        c.put(x, y + 1, if (trail < 2) .navy else .ink);
        c.put(x, y - 1, if (trail == 0) .purple else .navy);
    }
}

const theft_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 1, 4 }, .{ 5, 8 }, .{ 7, 7 }, .{ 1, 4 }, .{ 5, 8 }, .{ 7, 8 }, .{ 0, 1 },
});
const thefts = [_]usize{ 7, 26 };
const theft_fly = 9;

/// shadow theft, light: a reach and a yank; the crab's shadow tears off the ground, flies
/// home as its flat ink silhouette and sinks into the vampire's shadow (red eyes open in it);
/// the shadowless crab reels, dazed; twice
fn theft(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "shade");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 44;
    const crabs = [_]f64{ 104, 150 };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(47);
        const frame = theft_keys[t];
        var held: usize = 0;
        for (thefts) |at| if (t >= at + theft_fly) {
            held += 1;
        };
        vampire_sets.fx_shadow(c.*, cx, gy, 6 + float(held) * 3);
        for (0..held) |k| {
            c.put(cx - 4 + float(k) * 6, gy + 1, .red);
            c.put(cx - 2 + float(k) * 6, gy + 1, .red);
        }
        for (crabs, thefts) |mx, at| {
            const torn = vampire_sets.since(t, at);
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx + (if (torn) |a| (if (a < 12) @sin(float(a) * 1.3) * 1.5 else 0) else 0),
                .gy = gy,
                .shadow = torn == null,
                .hurt = if (torn) |a| (if (a < 6) a / 2 else null) else null,
                .flash = torn == 0,
                .pale = if (torn != null) 0.15 else 0,
            });
            const a = torn orelse continue;
            if (a < theft_fly) {
                const u = vampire_sets.ease_in(float(a) / theft_fly);
                const at_x = vampire_sets.lerp(mx, cx + 4, u);
                const lift = @sin(u * std.math.pi) * 14;
                silhouette(c.*, cast.crab, 0, at_x, gy - lift, true, 1 - u * 0.4);
                for (0..4) |k| c.put(
                    vampire_sets.lerp(mx, at_x, float(k) / 4),
                    gy - lift * float(k) / 4,
                    .navy,
                );
            }
            if (a < 4) vampire_sets.hit(c.*, mx, gy, a, false);
            if (a > 3 and a < 40 and (t / 3) % 2 == 0) for (0..3) |k| {
                const turn = float(t) * 0.6 + float(k) * tau / 3;
                c.put(mx + @cos(turn) * 6, gy - 20 + @sin(turn) * 2, .sky);
            };
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        if (frame == 5) vampire_sets.eyes_flare(c.*, cast.vampire.mark("face", frame, cx, gy), t);
        for (thefts) |at| if (vampire_sets.since(t, at + theft_fly)) |a| if (a < 8) {
            vampire_sets.coat_burst(c.*, cx, gy, a, 21);
        };
    }
    return out;
}

const release_keys = vampire_sets.timeline(&.{
    .{ 0, 4 }, .{ 2, 8 }, .{ 6, 16 }, .{ 7, 8 }, .{ 0, 1 },
});
const release_at = 12;
const leap_frames = 10;

/// shadow theft, light hold: two stolen shadows wait in the vampire's own (their red eyes);
/// both palms pushed out, they stand up as ink crabs and leap back at their owners, claws high,
/// and strike them from behind, then sink back under them as their shadows
fn theft_release(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "shade");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 44;
    const crabs = [_]f64{ 104, 150 };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(48);
        const frame = release_keys[t];
        const gone = vampire_sets.since(t, release_at);
        vampire_sets.fx_shadow(c.*, cx, gy, if (gone != null) 6 else 12);
        if (gone == null) for (0..2) |k| {
            c.put(cx - 4 + float(k) * 6, gy + 1, .red);
            c.put(cx - 2 + float(k) * 6, gy + 1, .red);
        };
        for (crabs, 0..) |mx, k| {
            const landed = if (gone) |a| vampire_sets.since(a, leap_frames + k * 3) else null;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx - (if (landed) |a| vampire_sets.ease_out(float(a) / 5) * 6 else 0),
                .gy = gy,
                .shadow = landed != null,
                .hurt = if (landed) |a| (if (a < 10) a / 3 else null) else null,
                .flash = landed == 0,
                .dark = if (landed != null) 0.2 else 0,
            });
            if (landed) |a| {
                vampire_sets.claws(
                    c.*,
                    .{ mx + 8, gy - 18 },
                    .{ mx - 4, gy - 4 },
                    2,
                    a,
                    3,
                    2,
                    vampire_sets.night_ramp,
                );
                vampire_sets.hit(c.*, mx + 2, gy - 10, a, true);
                vampire_sets.spray(c.*, mx, gy - 10, gy, a, k * 13 + 5, 7, -1.9, 1.6);
                if (a < 10) motes(c.*, mx, 8, t, 6, 19);
            }
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        if (gone) |a| for (crabs, 0..) |mx, k| {
            const leap = vampire_sets.since(a, k * 3) orelse continue;
            if (leap >= leap_frames) continue;
            const u = vampire_sets.ease_out(float(leap) / leap_frames);
            const behind = mx + 14;
            const x = vampire_sets.lerp(cx + 6, behind, u);
            const lift = @sin(u * std.math.pi) * 22;
            silhouette(c.*, cast.hurt, 1, x, gy - lift, false, 1);
            vampire_sets.fx_shadow(c.*, x, gy, 5);
            if (leap < 3) vampire_sets.coat_burst(c.*, cx + 6, gy, leap, k + 23);
        };
        if (gone == null and t > 4) vampire_sets.eyes_flare(
            c.*,
            cast.vampire.mark("face", frame, cx, gy),
            t,
        );
    }
    return out;
}

/// one shade step: from `from` the vampire sinks into its shadow, the shadow runs along the
/// ground and it rises behind the crab at `to` facing back, striking; ages from `start`
const Step = struct { from: f64, to: f64, start: usize };
const step_sink = 4;
const step_run = 4;
const step_rise = 4;
const step_strike = step_sink + step_run + step_rise + 2;

fn shade_step(c: Canvas, env: Env, sink: Rig, swipe: Rig, s: Step, t: usize, last: bool) !?usize {
    const age = vampire_sets.since(t, s.start) orelse return null;
    if (age < step_sink) {
        const down = vampire_sets.ease_in(float(age) / step_sink) * 24;
        vampire_sets.pool_of_night(c, s.from, gy + 1, 7, t);
        vampire_sets.body_above(
            c,
            sink,
            if (age < 2) 1 else 2,
            s.from,
            gy + down,
            gy + 1,
            null,
            s.from > s.to,
        );
    } else if (age < step_sink + step_run) {
        const u = vampire_sets.ease_in(float(age - step_sink) / step_run);
        streak(c, s.from, vampire_sets.lerp(s.from, s.to, u), t);
        form_fx.ghost(c, sink, 1, s.from, gy, .purple, 0.55);
    } else if (age < step_sink + step_run + step_rise + 12 or last) {
        const up_age = age - step_sink - step_run;
        const rise = vampire_sets.ease_out(float(@min(up_age, step_rise)) / step_rise);
        const frame: usize = switch (up_age) {
            0...3 => 1,
            4...5 => 2,
            6...8 => 3,
            else => 4,
        };
        vampire_sets.pool_of_night(
            c,
            s.to,
            gy + 1,
            if (up_age < 8) 7 - float(up_age) * 0.8 else 0,
            t,
        );
        if (rise >= 1) vampire_sets.fx_shadow(c, s.to, gy, 6);
        vampire_sets.body_above(
            c,
            swipe,
            frame,
            s.to,
            gy + (1 - rise) * 26,
            gy + 1,
            null,
            s.to > s.from,
        );
        _ = env;
    }
    return age;
}

const step_from: f64 = 40;

/// shade step, light: the vampire drops into its own shadow, the shadow darts under the crab
/// and it rises behind it, a backhand of night across its back; the crab spins round too late
fn step(env: Env) ![]Canvas {
    const sink = try env.rig("set_sink", Env.vampire_spec);
    const swipe = try env.rig("set_swipe", Env.vampire_spec);
    const cast = try vampire_sets.Cast.load(env, "sink");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const mob_x: f64 = 110;
    const s: Step = .{ .from = step_from, .to = mob_x + 18, .start = 6 };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(49);
        const struck = vampire_sets.since(t, s.start + step_strike);
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = mob_x - (if (struck) |a| vampire_sets.ease_out(float(a) / 5) * 8 else 0),
            .gy = gy,
            .flip = !(struck != null and struck.? > 10),
            .hurt = if (struck) |a| (if (a < 9) a / 3 else null) else null,
            .flash = struck == 0,
            .dark = if (struck != null) 0.2 else 0,
        });
        if (t < s.start) {
            vampire_sets.fx_shadow(c.*, step_from, gy, 6);
            try cast.vampire.put(env.arena, c.*, 0, step_from, gy, .{});
        }
        _ = try shade_step(c.*, env, sink, swipe, s, t, true);
        if (struck) |a| {
            vampire_sets.claws(
                c.*,
                .{ mob_x + 8, gy - 18 },
                .{ mob_x - 2, gy - 4 },
                2,
                a,
                3,
                2,
                vampire_sets.night_ramp,
            );
            vampire_sets.hit(c.*, mob_x + 2, gy - 10, a, true);
            vampire_sets.spray(c.*, mob_x, gy - 10, gy, a, 37, 7, -2.4, 1.6);
        }
    }
    return out;
}

/// shade step, light hold: three steps in a row, shadow to shadow, behind each crab a strike,
/// a purple afterimage left at every sink
fn step_chain(env: Env) ![]Canvas {
    const sink = try env.rig("set_sink", Env.vampire_spec);
    const swipe = try env.rig("set_swipe", Env.vampire_spec);
    const cast = try vampire_sets.Cast.load(env, "sink");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const crabs = [_]f64{ 82, 124, 166 };
    const gap = step_strike + 1;
    var steps: [3]Step = undefined;
    var from = step_from;
    for (&steps, crabs, 0..) |*s, mx, k| {
        s.* = .{ .from = from, .to = mx + 16, .start = 4 + k * gap };
        from = s.to;
    }
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(50);
        for (crabs, steps) |mx, s| {
            const struck = vampire_sets.since(t, s.start + step_strike);
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx - (if (struck) |a| vampire_sets.ease_out(float(a) / 5) * 6 else 0),
                .gy = gy,
                .hurt = if (struck) |a| (if (a < 9) a / 3 else null) else null,
                .flash = struck == 0,
                .dark = if (struck != null) 0.2 else 0,
            });
        }
        if (t < steps[0].start) {
            vampire_sets.fx_shadow(c.*, step_from, gy, 6);
            try cast.vampire.put(env.arena, c.*, 0, step_from, gy, .{});
        }
        for (steps, 0..) |s, k| {
            const last = k == steps.len - 1;
            const next_start = if (last) vampire_sets.frames else steps[k + 1].start;
            if (t >= next_start) {
                form_fx.ghost(c.*, swipe, 3, s.to, gy, .purple, 0.45);
                continue;
            }
            _ = try shade_step(c.*, env, sink, swipe, s, t, last);
        }
        for (crabs, steps, 0..) |mx, s, k| {
            const a = vampire_sets.since(t, s.start + step_strike) orelse continue;
            vampire_sets.claws(
                c.*,
                .{ mx + 8, gy - 18 },
                .{ mx - 2, gy - 4 },
                2,
                a,
                3,
                2,
                vampire_sets.night_ramp,
            );
            vampire_sets.hit(c.*, mx + 2, gy - 10, a, true);
            vampire_sets.spray(c.*, mx, gy - 10, gy, a, k * 11 + 41, 6, -2.4, 1.5);
        }
    }
    return out;
}

const shot_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 1, 4 }, .{ 2, 3 }, .{ 3, 5 }, .{ 4, 2 }, .{ 5, 4 }, .{ 6, 5 }, .{ 7, 4 },
    .{ 8, 4 }, .{ 9, 1 },
});
const shot_beat = 15;
const Projectile = enum { crescent, bat, orb };

/// the wings of shadow on the levitating vampire: two drawn wings out of the shoulders,
/// raised, spread or beaten down by the rig frame, motes falling off them
fn shadow_wings(c: Canvas, at: [2]f64, frame: usize, t: usize) void {
    const beat: f64 = switch (frame) {
        2 => -1,
        3 => -1.2,
        4, 5 => 0.9,
        6, 7 => -0.3,
        else => return,
    };
    const span: f64 = if (frame == 2) 16 else 20;
    vampire_sets.great_bat_wings(c, at[0] - 2, at[1], span, beat);
    for (0..4) |k| {
        const age = (t + k * 3) % 8;
        const x = at[0] - 2 + (float(k) - 1.5) * span * 0.5;
        c.put(x, at[1] + 2 + float(age), if (age < 4) .purple else .navy);
    }
}

/// the wing beat as a shadow projectile (heavy options): crouched, the vampire lifts a little
/// on drawn wings of shadow, one beat forward throws the projectile; it lands softly
fn projectile(env: Env, comptime kind: Projectile) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "wingshot");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 40;
    const crabs = [_]f64{ 108, 150 };
    const speed: f64 = switch (kind) {
        .crescent => 7,
        .bat => 6,
        .orb => 3.6,
    };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(51);
        const frame = shot_keys[t];
        const lift: f64 = switch (frame) {
            2 => 1,
            3, 4, 5, 6 => 2,
            7 => 1,
            else => 0,
        };
        const flying = vampire_sets.since(t, shot_beat);
        const head = if (flying) |a| cx + 16 + float(a) * speed else 0;
        if (kind == .orb) if (flying) |a| {
            var x = cx + 16;
            while (x < head) : (x += 1) {
                if (Canvas.keep_at(x, gy, 0.6 - float(a) * 0.01)) c.put(x, gy, .navy);
                if (Canvas.keep_at(x, gy + 1, 0.4)) c.put(x, gy + 1, .ink);
            }
        };
        vampire_sets.fx_shadow(c.*, cx, gy, 6 - lift);
        for (crabs, 0..) |mx, k| {
            const struck = if (flying != null and head > mx - 8) @as(
                ?usize,
                @intFromFloat((head - (mx - 8)) / speed),
            ) else null;
            const swallowed = kind == .orb and struck != null and struck.? < 6;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx + (if (struck) |a| vampire_sets.ease_out(float(a) / 5) * 10 else 0),
                .gy = gy + (if (swallowed) @as(f64, 4) else 0),
                .hurt = if (struck) |a| (if (a < 10) a / 3 else null) else null,
                .flash = struck == 0,
                .dark = if (struck != null) 0.3 else 0,
            });
            if (struck) |a| {
                vampire_sets.hit(c.*, mx - 4, gy - 10, a, true);
                if (a < 12) motes(c.*, mx, 8, t, 6, 23 + k);
                vampire_sets.spray(c.*, mx - 4, gy - 10, gy, a, k * 9 + 51, 6, -0.6, 1.6);
            }
        }
        const body_y = gy - lift;
        try cast.vampire.put(env.arena, c.*, frame, cx, body_y, .{});
        const neck = cast.vampire.mark("neck", frame, cx, body_y);
        shadow_wings(c.*, .{ neck.x, neck.y + 2 }, frame, t);
        if (frame >= 2 and frame <= 7) vampire_sets.eyes_flare(
            c.*,
            cast.vampire.mark("face", frame, cx, body_y),
            t,
        );
        if (flying) |a| switch (kind) {
            .crescent => {
                const keep = if (head > 200) @as(f64, 0) else 1;
                if (keep > 0) crescent(c.*, head, gy - 10, t);
                var x = cx + 16;
                while (x < head - 6) : (x += 1) {
                    if (Canvas.keep_at(x, gy + 1, 0.5 - float(a) * 0.02)) c.put(x, gy + 1, .navy);
                }
            },
            .bat => if (head < 140) {
                const y = gy - 16 + @sin(float(a) * 0.8) * 3;
                vampire_sets.great_bat(c.*, head, y, 12, if ((t / 2) % 2 == 0) -0.8 else 0.6, 1);
                for (1..4) |k| vampire_sets.murk(
                    c.*,
                    head - 10 - float(k) * 5,
                    y,
                    3,
                    2,
                    0.5 - float(k) * 0.1,
                    float(t + k),
                );
            } else {
                const age = @as(usize, @intFromFloat((head - 140) / speed));
                vampire_sets.murk(
                    c.*,
                    140,
                    gy - 16,
                    4 + float(age) * 2,
                    3 + float(age),
                    0.8 - float(age) * 0.08,
                    float(t),
                );
                motes(c.*, 140, 10, t, 8, 29);
            },
            .orb => {
                const r = 4 + @min(5, float(a) * 0.25);
                night_orb(c.*, head, gy - r, r, t);
                for (0..4) |k| {
                    const pull = float((t + k * 2) % 6);
                    c.put(
                        head + r + 6 - pull,
                        gy - float(k) * 2,
                        if (k % 2 == 0) .lime else .green,
                    );
                }
            },
        };
    }
    return out;
}

/// the wings' shadow thrown off as a crescent skimming the ground: a thick ink arc with a
/// purple leading edge and flecks peeling off behind
fn crescent(c: Canvas, x: f64, y: f64, t: usize) void {
    var a: f64 = -1.25;
    while (a <= 1.25) : (a += 0.05) {
        const thick = @cos(a) * 6;
        var k: f64 = 0;
        while (k < thick) : (k += 1) {
            const px = x + @cos(a) * (12 - k);
            const py = y + @sin(a) * 13;
            const inner: palette.Color = if (k < 2) .navy else .ink;
            c.put(px, py, if (k < 1) .purple else inner);
        }
    }
    for (0..5) |k| {
        const age = (t + k * 2) % 6;
        c.put(
            x - 4 - float(age) * 2,
            y + (float(k) - 2) * 3 - float(age),
            if (age < 3) .purple else .navy,
        );
    }
}

/// a rolling ball of night: an ink disc with a turning purple swirl and a navy rim
fn night_orb(c: Canvas, x: f64, y: f64, r: f64, t: usize) void {
    c.disc(x, y, r + 1, .navy, 0.6);
    c.disc(x, y, r, .ink, 1);
    for (0..10) |k| {
        const a = float(k) * 0.6 + float(t) * 0.5;
        const rr = r * (0.3 + float(k) * 0.06);
        c.put(x + @cos(a) * rr, y + @sin(a) * rr, .purple);
    }
    c.put(x - r * 0.4, y - r * 0.5, .purple);
}

fn shot_crescent(env: Env) ![]Canvas {
    return projectile(env, .crescent);
}

fn shot_bat(env: Env) ![]Canvas {
    return projectile(env, .bat);
}

fn shot_orb(env: Env) ![]Canvas {
    return projectile(env, .orb);
}

const night_sink = 4;
const night_under = 15;
const night_leap = 33;
const night_strike = 39;
const night_rise = 44;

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
fn beast(c: Canvas, x: f64, y: f64, open: f64, t: usize) void {
    var py = @floor(y - 12);
    while (py <= y + 8) : (py += 1) {
        var px = @floor(x - 16);
        while (px <= x + 16) : (px += 1) {
            if (!beast_in(px - x, py - y, open)) continue;
            const top = !beast_in(px - x, py - 1 - y, open);
            const rim = top or !beast_in(
                px - x,
                py + 1 - y,
                open,
            ) or !beast_in(px + 1 - x, py - y, open) or !beast_in(px - 1 - x, py - y, open);
            const inner: palette.Color = if (Canvas.keep_at(px, py, 0.45)) .navy else .ink;
            const edge: palette.Color = if (rim) .ink else inner;
            c.put(px, py, if (top) .purple else edge);
        }
    }
    c.put(x + 7, y - 6, .red);
    c.put(x + 8, y - 6, .red);
    c.put(x + 8, y - 7, .pink);
    var fx: f64 = 9;
    while (fx <= 14) : (fx += 2) {
        c.put(x + fx, y - 3, .snow);
        c.put(x + fx, y - 1 + open * 3, .snow);
    }
    for (0..2) |k| {
        const reach = 6 + float(k) * 3;
        for (0..4) |d| c.put(
            x + 4 + float(k) * 2 + float(d),
            y + 3 + float(d) * 0.6 + float(k),
            if (d == 3) .snow else .ink,
        );
        _ = reach;
    }
    for (0..6) |k| {
        const age = (t + k * 2) % 7;
        c.put(
            x - 14 - float(age) * 2,
            y - 2 + (float(k) - 2.5) * 2 + @sin(float(t + k)) * 1.5,
            if (age < 3) .purple else .navy,
        );
    }
}

fn beast_in(dx: f64, dy: f64, open: f64) bool {
    const body = (dx + 3) * (dx + 3) / 110 + dy * dy / 26 <= 1;
    const head = (dx - 6) * (dx - 6) / 22 + (dy + 5) * (dy + 5) / 14 <= 1;
    const upper = dx >= 8 and dx <= 15 and dy >= -6 and dy <= -3 - (dx - 8) * 0.2;
    const drop = open * 3;
    const lower = dx >= 8 and dx <= 14 and dy >= drop - 1 and dy <= drop + 1 - (dx - 8) * 0.15;
    const ear = dx >= 2 and dx <= 4 and dy >= -12 and dy <= -8 + (dx - 2);
    return body or head or upper or lower or ear;
}

/// nightfall (heavy hold, the user's pick): the shadow spreads into a pool and the vampire
/// sinks into it to the eyes (no hitbox while sunk); the pool keeps spreading, eating the
/// grass at its edge, motes stream up into the sky; the crabs lose it and turn away; a beast
/// of shadow leaps out of the pool onto the nearest crab and tears into it, and the vampire
/// rises after it (an ambush: a stack)
fn nightfall(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "sink");
    const swipe = try env.rig("set_swipe", Env.vampire_spec);
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 60;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(44);
        const spread = vampire_sets.ease_out(
            float(t -| night_sink) / 12,
        ) * 26 + float(t -| night_sink) * 0.45;
        const shrink = if (t > night_rise) vampire_sets.ease_in(float(t - night_rise) / 8) else 0;
        const rx = if (t < night_sink) 0 else spread * (1 - shrink);
        if (rx > 4) {
            for (0..c.h) |y| for (0..c.w) |x| {
                const d = @abs(float(x) - cx) / (rx * 2.2);
                const yf = float(y);
                if (d > 1 or yf < gy - 30) continue;
                if (!Canvas.keep_at(float(x), yf, (1 - d) * 0.35)) continue;
                const i = y * c.w + x;
                if (c.px[i] == @backingInt(
                    palette.Color.lime,
                )) c.px[i] = @backingInt(palette.Color.navy);
            };
        }
        hungry_pool(c.*, cx, rx, t);
        const stacks: f64 = if (t >= night_strike + 4) 1 else 0;
        const lost = t >= night_under + 3;
        const a_x = vampire_sets.lerp(124, 104, vampire_sets.ease_out(float(t) / 14));
        const struck = vampire_sets.since(t, night_strike);
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = a_x + (if (struck) |a| vampire_sets.ease_out(float(a) / 5) * 12 else 0),
            .gy = gy,
            .flip = !(lost and t >= night_under + 6),
            .hurt = if (struck) |a| (if (a < 12) @min(2, a / 3) else null) else null,
            .flash = struck == 0,
            .dark = if (struck != null) 0.35 else 0,
        });
        const b_x = vampire_sets.lerp(176, 146, vampire_sets.ease_out(float(t) / 18));
        try vampire_sets.crab(
            c.*,
            env.arena,
            cast,
            t,
            .{ .x = b_x, .gy = gy, .flip = !(lost and t >= night_under + 10) },
        );
        if (lost and t < night_rise and (t / 4) % 2 == 0) for ([2]f64{ a_x, b_x }) |mx| {
            for (0..3) |k| c.put(mx - 3 + float(k) * 3, gy - 22, .sky);
        };
        if (t < night_sink) {
            vampire_sets.fx_shadow(c.*, cx, gy, 6);
            try cast.vampire.put(env.arena, c.*, 0, cx, gy, .{});
        } else if (t < night_under) {
            const sink = vampire_sets.ease_in(
                float(t - night_sink) / float(night_under - night_sink),
            ) * 22;
            vampire_sets.body_above(
                c.*,
                cast.vampire,
                if (t < night_sink + 3) 1 else 2,
                cx,
                gy + sink,
                gy + 1,
                null,
                false,
            );
        } else if (t < night_rise) {
            if ((t / 7) % 4 != 3) {
                c.put(cx + 1, gy, .red);
                c.put(cx + 3, gy, .red);
            }
        }
        if (vampire_sets.since(t, night_leap)) |a| if (a < 12) {
            const u = std.math.clamp(float(a) / float(night_strike - night_leap), 0, 1);
            const target = [2]f64{ a_x - 8, gy - 8 };
            const at = vampire_sets.arc_at(.{ cx + 4, gy + 2 }, target, 20, u);
            if (a < 2) vampire_sets.murk(c.*, cx + 4, gy - 2, 8, 4, 0.8, float(t));
            const open: f64 = if (u < 1) 1 else 0.2;
            beast(
                c.*,
                if (u < 1) at[0] else target[0] + float(a - (night_strike - night_leap)),
                if (u < 1) at[1] else target[1],
                open,
                t,
            );
        };
        if (struck) |a| {
            vampire_sets.claws(
                c.*,
                .{ a_x - 12, gy - 20 },
                .{ a_x + 2, gy - 3 },
                -2,
                a,
                4,
                2,
                vampire_sets.night_ramp,
            );
            vampire_sets.hit(c.*, a_x - 6, gy - 10, a, true);
            if (a < 3) vampire_sets.hit(c.*, a_x - 10, gy - 16, a, false);
            if (a < 10) vampire_sets.gout(c.*, a_x - 6, gy - 10, gy, a, 5, 1.2);
            vampire_sets.spray(c.*, a_x - 4, gy - 10, gy, a, 59, 10, -0.5, 2);
            if (a < 14) motes(c.*, a_x, 10, t, 10, 37);
        }
        const ambush_x = a_x - 26;
        if (vampire_sets.since(t, night_rise)) |a| {
            const rise = vampire_sets.ease_out(float(a) / 3);
            const frame: usize = switch (a) {
                0...2 => 0,
                3...5 => 3,
                else => 4,
            };
            if (rise >= 1) vampire_sets.fx_shadow(c.*, ambush_x, gy, 6);
            vampire_sets.pool_of_night(c.*, ambush_x, gy + 1, if (a < 6) 7 - float(a) else 0, t);
            vampire_sets.body_above(
                c.*,
                swipe,
                frame,
                ambush_x,
                gy + (1 - rise) * 26,
                gy + 1,
                null,
                false,
            );
            vampire_sets.pop(c.*, ambush_x + 2, gy - 13, a -| 4);
        }
        vampire_sets.shield(c.*, ambush_x, gy, stacks, t, .front);
    }
    return out;
}

// round 4 heavies (the user 2026-12-20: "night blade, the crescent and shadow bat ... mix and
// match ... additional ideas, way more polished"): a the night blade's swing tears its
// crescent free as a skimming wave; b the crescent breaks into a flock of shadow bats; c the
// wing beat throws a shadow bat whose wings are crescent blades; d the blade curls into an
// eclipse, a disc of night thrown low that carves the ground and comes back
const Heavy = enum { wave, flock, winged, eclipse };
const heavy_swing = 16;
const heavy_crabs = [_]f64{ 104, 146 };

const heavy_blade_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 1, 13 }, .{ 2, 3 }, .{ 3, 10 }, .{ 10, 12 }, .{ 11, 1 },
});
const heavy_eclipse_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 7, 13 }, .{ 8, 4 }, .{ 9, 6 }, .{ 10, 22 }, .{ 9, 4 }, .{ 11, 1 },
});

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

/// a crab struck by shadow: knocked, flashed, hurt, blackened, motes and blood
fn shadow_crab(
    c: Canvas,
    env: Env,
    cast: vampire_sets.Cast,
    t: usize,
    mx: f64,
    struck: ?usize,
    k: usize,
) !void {
    try vampire_sets.crab(c, env.arena, cast, t, .{
        .x = mx + (if (struck) |a| vampire_sets.ease_out(float(a) / 5) * 9 else 0),
        .gy = gy,
        .hurt = if (struck) |a| (if (a < 10) a / 3 else null) else null,
        .flash = struck == 0,
        .dark = if (struck) |a| @min(0.45, 0.2 + float(a) * 0.01) else 0,
    });
    if (struck) |a| {
        vampire_sets.hit(c, mx - 4, gy - 10, a, true);
        if (a < 14) motes(c, mx, 8, t, 6, 23 + k);
        vampire_sets.spray(c, mx - 4, gy - 10, gy, a, k * 9 + 51, 7, -0.7, 1.7);
    }
}

fn heavy4(env: Env, comptime kind: Heavy) ![]Canvas {
    const rig_name = switch (kind) {
        .wave, .flock => "rake",
        .winged => "wingshot",
        .eclipse => "rake",
    };
    const cast = try vampire_sets.Cast.load(env, rig_name);
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 44;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(61);
        const frame: usize = switch (kind) {
            .wave, .flock => heavy_blade_keys[t],
            .winged => shot_keys[t],
            .eclipse => heavy_eclipse_keys[t],
        };
        const lift: f64 = if (kind == .winged) switch (frame) {
            2 => 1,
            3, 4, 5, 6 => 3,
            7 => 1,
            else => 0,
        } else 0;
        const body_y = gy - lift;
        const hand_mark = cast.vampire.mark("hand", frame, cx, body_y);
        const hand = [2]f64{ hand_mark.x, hand_mark.y };
        const go = vampire_sets.since(t, if (kind == .winged) shot_beat else heavy_swing);

        // where the thrown shadow is and which crabs it struck when
        var head: f64 = -100;
        var back: f64 = -100;
        switch (kind) {
            .wave => if (go) |a| {
                head = cx + 14 + float(a) * 3 + float(a * a) * 0.18;
            },
            .flock => {},
            .winged => if (go) |a| {
                head = cx + 16 + float(a) * 6.5;
            },
            .eclipse => if (go) |a| {
                const u = @min(1, float(a) / 14);
                const ret = std.math.clamp(float(a -| 16) / 14, 0, 1);
                head = vampire_sets.lerp(cx + 12, 178, vampire_sets.ease_out(u));
                if (a >= 16) {
                    back = head;
                    head = vampire_sets.lerp(178, hand[0] + 4, vampire_sets.ease_in(ret));
                }
            },
        }
        var struck: [2]?usize = .{ null, null };
        for (heavy_crabs, 0..) |mx, k| {
            if (go == null) continue;
            const a = go.?;
            var at: usize = 0;
            var found: ?usize = null;
            while (at <= a) : (at += 1) {
                const reach: f64 = switch (kind) {
                    .wave => cx + 14 + float(at) * 3 + float(at * at) * 0.18,
                    .winged => cx + 16 + float(at) * 6.5,
                    .eclipse => vampire_sets.lerp(
                        cx + 12,
                        178,
                        vampire_sets.ease_out(@min(1, float(at) / 14)),
                    ),
                    .flock => cx + 20 + float(at) * (4 + float(k) * 1.5),
                };
                if (reach >= mx - 8) {
                    found = a - at;
                    break;
                }
            }
            struck[k] = found;
            if (kind == .eclipse and a >= 16) {
                const ret = std.math.clamp(float(a - 16) / 14, 0, 1);
                const pos = vampire_sets.lerp(178, hand[0] + 4, vampire_sets.ease_in(ret));
                if (pos <= mx + 2) {
                    var at2: usize = 16;
                    while (at2 <= a) : (at2 += 1) {
                        const r2 = std.math.clamp(float(at2 - 16) / 14, 0, 1);
                        if (vampire_sets.lerp(
                            178,
                            hand[0] + 4,
                            vampire_sets.ease_in(r2),
                        ) <= mx + 2) break;
                    }
                    struck[k] = a - at2;
                }
            }
        }

        heavy_charge(c.*, cx, hand, t, if (kind == .winged) shot_beat else heavy_swing);
        if (kind == .eclipse) if (go) |a| {
            var x = cx + 12;
            const far = if (back > 0) back else head;
            while (x < far) : (x += 1) {
                const keep = 0.8 - float(a) * 0.015;
                if (Canvas.keep_at(x, gy + 1, keep)) c.put(x, gy + 1, .ink);
                if (Canvas.keep_at(x, gy, keep * 0.4)) c.put(x, gy, .navy);
                if (@mod(x, 9) < 1 and a < 30) c.put(x, gy - 1, .sand);
            }
        };
        if (kind == .wave) if (go) |a| {
            var x = cx + 16;
            while (x < head - 6) : (x += 1) {
                if (Canvas.keep_at(x, gy + 1, 0.6 - float(a) * 0.015)) c.put(x, gy + 1, .navy);
                if (@mod(x + float(t) * 2, 11) < 1) vampire_sets.murk(
                    c.*,
                    x,
                    gy - 8 - float(a % 4),
                    2,
                    1.5,
                    0.5,
                    float(t),
                );
            }
        };
        vampire_sets.fx_shadow(c.*, cx, gy, 6 - lift);
        for (heavy_crabs, struck, 0..) |mx, a, k| try shadow_crab(c.*, env, cast, t, mx, a, k);
        try cast.vampire.put(env.arena, c.*, frame, cx, body_y, .{});
        if (t >= 3 and go == null) vampire_sets.eyes_flare(
            c.*,
            cast.vampire.mark("face", frame, cx, body_y),
            t,
        );

        switch (kind) {
            .wave, .flock => {
                const grown = std.math.clamp(float(t -| 3) / 10, 0, 1);
                switch (frame) {
                    1 => shadow_blade(c.*, hand, -2.0, 6 + 22 * grown, t),
                    2 => shadow_blade(c.*, hand, 0.2, 28, t),
                    3 => if (go) |a| (if (a < 6) shadow_blade(
                        c.*,
                        hand,
                        1.4,
                        26 - float(a) * 4,
                        t,
                    )),
                    else => {},
                }
                if (go) |a| {
                    blade_sweep(c.*, cx + 2, gy - 14, 30, -1.9, 1.2, a, t);
                    if (a > 2 and a < 10) motes(c.*, hand[0], 4, t, 5, 17);
                }
            },
            .winged => {
                const neck = cast.vampire.mark("neck", frame, cx, body_y);
                shadow_wings(c.*, .{ neck.x, neck.y + 2 }, frame, t);
            },
            .eclipse => {
                const grown = std.math.clamp(float(t -| 3) / 12, 0, 1);
                const top = [2]f64{ hand[0], hand[1] - 4 };
                if (go == null and t >= 3) {
                    night_orb(c.*, top[0], top[1], 1.5 + 4 * grown, t);
                    form_fx.loop(
                        c.*,
                        top[0],
                        top[1],
                        3 + 5 * grown,
                        3 + 5 * grown,
                        .purple,
                        3,
                        float(t) * 0.4,
                    );
                    if (grown > 0.6) c.put(top[0] - 4 * grown, top[1] - 4 * grown, .snow);
                }
            },
        }

        if (go) |a| switch (kind) {
            .wave => if (head < 214) {
                const grow = 1 + @min(0.6, float(a) * 0.04);
                crescent_big(c.*, head, gy - 11, grow, t);
            },
            .flock => {
                if (a >= 2) for (0..5) |b| {
                    const k = b % 2;
                    const target = [2]f64{ heavy_crabs[k] - 6, gy - 12 };
                    const born = [2]f64{ cx + 22 + float(b) * 2, gy - 26 + float(b) * 6 };
                    const speed = 4 + float(k) * 1.5;
                    const dist = std.math.hypot(target[0] - born[0], target[1] - born[1]);
                    const u = float(a - 2) * speed / dist;
                    if (u < 1) {
                        const at = vampire_sets.arc_at(born, target, 6 + float(b) * 2, u);
                        const span: f64 = 7;
                        vampire_sets.great_bat(
                            c.*,
                            at[0],
                            at[1],
                            span,
                            if ((t + b) % 4 < 2) -0.8 else 0.6,
                            1,
                        );
                        for (1..4) |d| c.put(
                            at[0] - 6 - float(d) * 2,
                            at[1] + @sin(float(t + d + b)) * 1.5,
                            if (d == 1) .purple else .navy,
                        );
                    } else {
                        const age: usize = @intFromFloat((u - 1) * dist / speed);
                        ink_burst(
                            c.*,
                            target[0] + float(b % 3) * 2,
                            target[1] + float(b) - 2,
                            age,
                            b + 40,
                        );
                    }
                };
                if (a < 4) for (0..10) |k| {
                    const ang = -1.4 + float(k) * 0.26;
                    c.put(
                        cx + 2 + @cos(ang) * (30 + float(a) * 2),
                        gy - 14 + @sin(ang) * 22,
                        if (k % 2 == 0) .purple else .ink,
                    );
                };
            },
            .winged => if (head < 214) {
                const y = gy - 15 + @sin(float(a) * 0.7) * 2;
                const beat: f64 = if ((t / 2) % 2 == 0) -0.7 else 0.5;
                vampire_sets.great_bat(c.*, head, y, 13, beat, 1);
                for (0..2) |side| {
                    const sgn: f64 = if (side == 0) -1 else 1;
                    var d: f64 = 4;
                    while (d < 14) : (d += 1) {
                        const wx = head - d * 0.5;
                        const wy = y + sgn * d * (0.55 + beat * 0.1);
                        c.put(wx + 2, wy, .purple);
                        if (d > 9) c.put(wx + 3, wy, .snow);
                    }
                }
                var x = cx + 16;
                while (x < head - 10) : (x += 1) {
                    if (Canvas.keep_at(x, y, 0.45 - float(a) * 0.012)) c.put(
                        x,
                        y + @sin(x * 0.3) * 2,
                        .navy,
                    );
                    if (@mod(x, 7) < 1) c.put(x, y + 4 + @mod(x + float(t), 5), .purple);
                }
            } else ink_burst(c.*, 206, gy - 15, @intFromFloat((head - 214) / 6.5), 77),
            .eclipse => if (a < 34) {
                const spin = float(t) * 0.9;
                night_orb(c.*, head, gy - 8, 6.5, t);
                for (0..6) |k| {
                    const ang = spin + float(k) * tau / 6;
                    c.put(head + @cos(ang) * 8, gy - 8 + @sin(ang) * 8, .purple);
                    c.put(head + @cos(ang + 0.2) * 9, gy - 8 + @sin(ang + 0.2) * 9, .snow);
                }
                form_fx.loop(c.*, head, gy - 8, 10, 10, .navy, 4, spin);
                for (0..3) |k| {
                    const life = (t + k * 2) % 6;
                    const dir: f64 = if (a < 16) -1 else 1;
                    c.put(
                        head + dir * (8 + float(life) * 2),
                        gy - float(life) - float(k),
                        if (life < 3) .sand else .lime,
                    );
                }
            } else if (a < 38) {
                form_fx.loop(
                    c.*,
                    hand[0],
                    hand[1],
                    3 + float(a - 34) * 2,
                    3 + float(a - 34) * 2,
                    .purple,
                    3,
                    0,
                );
            },
        };
    }
    return out;
}

/// the blade's crescent torn free, bigger as it goes: a tall arc of night skimming the ground,
/// a snow glint on its leading edge, purple behind it, ink, flecks peeling off
fn crescent_big(c: Canvas, x: f64, y: f64, grow: f64, t: usize) void {
    var a: f64 = -1.3;
    while (a <= 1.3) : (a += 0.04) {
        const thick = @cos(a) * 6 * grow;
        var k: f64 = 0;
        while (k < thick) : (k += 1) {
            const px = x + @cos(a) * (12 * grow - k);
            const py = y + @sin(a) * 12 * grow;
            const deep: palette.Color = if (k < 4) .navy else .ink;
            const inner: palette.Color = if (k < 2.5) .purple else deep;
            c.put(px, py, if (k < 1) (if (@abs(a) < 0.5) .snow else .pink) else inner);
        }
    }
    for (0..7) |k| {
        const age = (t + k * 2) % 7;
        c.put(
            x - 6 - float(age) * 2.5,
            y + (float(k) - 3) * 3.5 - float(age) * 0.5,
            if (age < 3) .purple else .navy,
        );
    }
}

fn heavy_wave(env: Env) ![]Canvas {
    return heavy4(env, .wave);
}

fn heavy_flock(env: Env) ![]Canvas {
    return heavy4(env, .flock);
}

fn heavy_winged(env: Env) ![]Canvas {
    return heavy4(env, .winged);
}

fn heavy_eclipse(env: Env) ![]Canvas {
    return heavy4(env, .eclipse);
}

const w = vampire_sets.side_w;
const h = vampire_sets.side_h;
const n = vampire_sets.frames;

pub const strips = [_]FormStrip{
    .{ .name = "set_heavy_wave", .frames = n, .make = heavy_wave, .w = w, .h = h },
    .{ .name = "set_heavy_flock", .frames = n, .make = heavy_flock, .w = w, .h = h },
    .{ .name = "set_heavy_winged", .frames = n, .make = heavy_winged, .w = w, .h = h },
    .{ .name = "set_heavy_eclipse", .frames = n, .make = heavy_eclipse, .w = w, .h = h },
    .{ .name = "set_jaws", .frames = n, .make = jaws, .w = w, .h = h },
    .{ .name = "set_jaws_hold", .frames = n, .make = jaws_hold, .w = w, .h = h },
    .{ .name = "set_hands", .frames = n, .make = hands, .w = w, .h = h },
    .{ .name = "set_hands_hold", .frames = n, .make = hands_hold, .w = w, .h = h },
    .{ .name = "set_blade", .frames = n, .make = blade, .w = w, .h = h },
    .{ .name = "set_reap", .frames = n, .make = reap, .w = w, .h = h },
    .{ .name = "set_theft", .frames = n, .make = theft, .w = w, .h = h },
    .{ .name = "set_theft_hold", .frames = n, .make = theft_release, .w = w, .h = h },
    .{ .name = "set_step", .frames = n, .make = step, .w = w, .h = h },
    .{ .name = "set_step_hold", .frames = n, .make = step_chain, .w = w, .h = h },
    .{ .name = "set_crescent", .frames = n, .make = shot_crescent, .w = w, .h = h },
    .{ .name = "set_shadow_bat", .frames = n, .make = shot_bat, .w = w, .h = h },
    .{ .name = "set_night_orb", .frames = n, .make = shot_orb, .w = w, .h = h },
    .{ .name = "set_nightfall", .frames = n, .make = nightfall, .w = w, .h = h },
};
