//! set d, the wrong shadow (its length follows the sun): echo, anchor, wing beat, nightfall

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

const swipe_cycle = 26;
const swipe_frames = [swipe_cycle]u8{
    0, 0, 1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4, 4, 4, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5,
};
const swipe_hit = 5;
const echo_delay = 8;
// the shadow self's frames from its rise: the swipe's wind, strike and end, then down
const echo_frames = [_]u8{ 1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4 };

/// echo at dusk: the vampire's long shadow lies far ahead; a swipe at the crab close by, and
/// a beat later the shadow's head stands up at its tip and repeats it on the crab far off
fn echo(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "swipe");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 40;
    const near_x: f64 = 66;
    const far_x: f64 = 118;
    const stretch: f64 = 2.2;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(41);
        dusk(c.*);
        const cycle: usize = @min(t / swipe_cycle, 1);
        const local = t - cycle * swipe_cycle;
        const frame: usize = swipe_frames[@min(local, swipe_cycle - 1)];
        const echo_age = vampire_sets.since(local, swipe_hit + echo_delay - 3);
        const standing = if (echo_age) |a| a < echo_frames.len else false;
        const shadow_frame: usize = if (standing) 0 else frame;
        vampire_sets.long_shadow(c.*, cast.vampire, shadow_frame, cx, gy, stretch, .ink);
        const near_age = vampire_sets.since(local, swipe_hit);
        const far_age = vampire_sets.since(local, swipe_hit + echo_delay);
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = near_x,
            .gy = gy,
            .hurt = if (near_age) |a| (if (a < 5) a / 2 else null) else null,
            .flash = near_age == 0,
        });
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = far_x,
            .gy = gy,
            .hurt = if (far_age) |a| (if (a < 5) a / 2 else null) else null,
            .flash = far_age == 0,
        });
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        if (near_age) |a| vampire_sets.claws(
            c.*,
            .{ near_x - 13, gy - 16 },
            .{ near_x - 3, gy - 4 },
            -2,
            a,
            3,
            2,
            vampire_sets.blood_ramp,
        );
        if (echo_age) |a| if (a < echo_frames.len) {
            const rise = vampire_sets.ease_out(float(a) / 3);
            const sink = if (a > 8) vampire_sets.ease_in(float(a - 8) / 3) else 0;
            const depth = (1 - rise + sink) * 26;
            const x = far_x - 26;
            vampire_sets.body_above(
                c.*,
                cast.vampire,
                echo_frames[a],
                x,
                gy + depth,
                gy + 1,
                .navy,
            );
            if (a < 2) form_fx.loop(c.*, x, gy + 1, 6 + float(a) * 3, 2, .purple, 3, float(t));
        };
        if (far_age) |a| {
            vampire_sets.claws(
                c.*,
                .{ far_x - 15, gy - 17 },
                .{ far_x - 4, gy - 3 },
                -2,
                a,
                3,
                2,
                vampire_sets.night_ramp,
            );
            vampire_sets.hit(c.*, far_x - 9, gy - 10, a, false);
        }
        if (near_age) |a| vampire_sets.hit(c.*, near_x - 8, gy - 10, a, false);
    }
    return out;
}

// a low sun: the grass flecks warm toward sand
fn dusk(c: Canvas) void {
    const lime = @backingInt(palette.Color.lime);
    for (c.px, 0..) |*index, i| {
        if (index.* == lime and i % 3 == 0) index.* = @backingInt(palette.Color.sand);
    }
}

/// a pool of night on the ground: an inked dark oval, a purple rim dithered at its edge, a
/// ring rippling out now and then
fn pool(c: Canvas, cx: f64, ground: f64, rx: f64, t: usize) void {
    if (rx < 1) return;
    const ry = @max(1.5, rx * 0.3);
    form_fx.oval(c, cx, ground, rx + 1, ry + 0.6, .purple, 0.45);
    form_fx.oval(c, cx, ground, rx, ry, .navy, 1);
    form_fx.oval(c, cx, ground, rx * 0.75, ry * 0.7, .ink, 1);
    const ripple = float(t % 10) / 10;
    if (rx > 6) form_fx.loop(
        c,
        cx,
        ground,
        rx * (0.4 + ripple * 0.5),
        ry * (0.4 + ripple * 0.5),
        .purple,
        4,
        float(t) * 0.1,
    );
    for (0..3) |k| {
        const life = (t + k * 5) % 14;
        const x = cx + (noise(k, t / 14) - 0.5) * rx * 1.4;
        c.put(x, ground - 1 - float(life) * 0.8, if (life < 7) .purple else .navy);
    }
}

const anchor_set = 3;
const walk_from = 8;
const walk_to = 29;
const swap_at = 30;
const gone_at = 37;
const rise_at = 38;

/// anchor: the shadow stays behind (red eyes open in it); the vampire walks on without one;
/// pressed again it sinks where it stands and rises out of the anchored shadow with an
/// uppercut on the crab waiting there; the crab that followed finds no one
fn anchor(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "sink");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const home: f64 = 36;
    const away: f64 = 120;
    const near_x: f64 = 62;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(42);
        const walking = t >= walk_from and t < walk_to;
        const u = vampire_sets.ease_in(float(t -| walk_from) / float(walk_to - walk_from));
        const x = if (t < walk_from) home else vampire_sets.lerp(home, away, u);
        const risen = t >= rise_at;
        if (t >= anchor_set and !risen) {
            pool(c.*, home, gy + 1, @min(8, float(t - anchor_set) * 2), t);
            if (t >= anchor_set + 2 and (t / 9) % 5 != 0) {
                c.put(home - 1, gy, .red);
                c.put(home + 2, gy, .red);
            }
        }
        if (t >= swap_at and t < gone_at + 6) pool(
            c.*,
            away,
            gy + 1,
            if (t < gone_at) 7 else 7 - float(t - gone_at),
            t,
        );
        const uppercut = vampire_sets.since(t, rise_at + 1);
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = near_x + (if (uppercut) |a| @min(8, float(a) * 2) else 0),
            .gy = gy,
            .flip = true,
            .lift = if (uppercut) |a| (if (a < 8) @sin(
                float(a) / 8 * std.math.pi,
            ) * 10 else 0) else 0,
            .hurt = if (uppercut) |a| (if (a < 10) @min(2, a / 3) else null) else null,
            .flash = uppercut == 0,
        });
        const follow = vampire_sets.ease_out(float(t -| 6) / 30);
        const follower_x = vampire_sets.lerp(184, away + 16, follow);
        const lost = t > gone_at + 3;
        try vampire_sets.crab(
            c.*,
            env.arena,
            cast,
            t,
            .{ .x = follower_x, .gy = gy, .flip = !lost or (t / 8) % 2 == 0 },
        );
        if (lost and (t / 4) % 2 == 0) for (0..3) |k| c.put(
            follower_x - 3 + float(k) * 3,
            gy - 22,
            .sky,
        );
        if (walking) {
            const step: usize = (t / 2) % 6;
            try cast.walk.put(env.arena, c.*, step, x, gy, .{});
        } else if (t < walk_from) {
            vampire_sets.fx_shadow(c.*, home, gy, 6);
            try cast.vampire.put(env.arena, c.*, @min(t / 2, 1), x, gy, .{});
        } else if (t < swap_at) {
            try cast.vampire.put(env.arena, c.*, 0, away, gy, .{});
        } else if (t < gone_at) {
            const sink = vampire_sets.ease_in(float(t - swap_at) / float(gone_at - swap_at)) * 27;
            const frame: usize = if (t < swap_at + 2) 1 else 2;
            vampire_sets.body_above(c.*, cast.vampire, frame, away, gy + sink, gy + 1, null);
        } else if (risen) {
            const rise = vampire_sets.ease_out(float(t - rise_at) / 3);
            const frame: usize = switch (t - rise_at) {
                0...4 => 5,
                5...7 => 6,
                8...11 => 7,
                else => 8,
            };
            if (rise >= 1) vampire_sets.fx_shadow(c.*, home, gy, 6);
            vampire_sets.body_above(
                c.*,
                cast.vampire,
                frame,
                home,
                gy + (1 - rise) * 27,
                gy + 1,
                null,
            );
            if (t < rise_at + 4) pool(c.*, home, gy + 1, 8 - float(t - rise_at) * 2, t);
        }
        if (uppercut) |a| vampire_sets.hit(c.*, near_x - 6, gy - 14, a, true);
        if (uppercut) |a| if (a < 4) vampire_sets.claws(
            c.*,
            .{ near_x - 12, gy - 2 },
            .{ near_x - 6, gy - 22 },
            2,
            a,
            3,
            2,
            vampire_sets.night_ramp,
        );
    }
    return out;
}

const wing_keys = vampire_sets.timeline(&.{
    .{ 0, 4 }, .{ 1, 5 }, .{ 2, 4 }, .{ 3, 4 }, .{ 4, 2 },
    .{ 5, 6 }, .{ 6, 6 }, .{ 7, 5 }, .{ 8, 5 }, .{ 9, 1 },
});
const lift_off = 9;
const beat_at = 17;
const land_at = 36;

/// a bat's wings spread flat on the ground: scalloped below, a notch for the head
fn wing_shadow(c: Canvas, cx: f64, cy: f64, span: f64, depth: f64, keep: f64) void {
    if (span < 2) return;
    var x = -span;
    while (x <= span) : (x += 1) {
        const u = @abs(x) / span;
        const ears = @abs(@abs(x) - 2) < 1;
        const top = cy - depth * 0.55 * (1 - u * 0.6) + u * u * depth * 0.5 - (if (ears) @as(
            f64,
            2,
        ) else 0);
        const scallop = @abs(@sin(u * std.math.pi * 3.5)) * depth * 0.45;
        const bottom = cy + depth * (0.9 - u * 0.5) - scallop;
        var y = @floor(top);
        while (y <= bottom) : (y += 1) {
            const edge = y >= bottom - 1 or y <= top + 0.5 or u > 0.96;
            if (!edge and !Canvas.keep_at(cx + x, y, keep)) continue;
            c.put(cx + x, y, if (edge) .ink else .navy);
        }
    }
}

/// the wing beat (facing down): crouched, risen on the spread wings, one beat down: the
/// wings' huge shadow sweeps over the ground ahead and presses the crabs flat, a gust drives
/// them back; hang, land
fn wingbeat(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "wingbeat");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 104;
    const ground = vampire_sets.front_ground;
    const crabs = [_][3]f64{ .{ 68, 84, 0 }, .{ 106, 90, 1 }, .{ 144, 84, 1 } };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(43);
        const frame = wing_keys[t];
        if (t >= lift_off and t < land_at + 2) {
            const opened = vampire_sets.ease_out(float(t - lift_off) / 6);
            const swept = vampire_sets.ease_out(float(t -| beat_at) / 5);
            const span = 16 + opened * 18 + swept * 16;
            const y = ground + 4 + swept * 34;
            const fade = if (t > beat_at + 6) 1 - float(t - beat_at - 6) / 10 else 1;
            if (fade > 0) wing_shadow(c.*, cx, y, span, 8 + swept * 5, 0.85 * fade);
        }
        for (crabs) |m| {
            const struck = vampire_sets.since(t, beat_at + @as(usize, if (m[0] == 106) 3 else 2));
            const back = if (struck) |a| vampire_sets.ease_out(float(a) / 5) * 6 else 0;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = m[0] + (m[0] - cx) * back * 0.08,
                .gy = m[1] + back,
                .flip = m[2] > 0,
                .hurt = if (struck) |a| (if (a < 12) @min(2, a / 2) else null) else null,
                .flash = struck == 0,
            });
            if (struck) |a| {
                vampire_sets.dust(c.*, m[0], m[1] + back, a, 12);
                if (a < 2) vampire_sets.hit(c.*, m[0] - 3, m[1] - 8, a, true);
            }
        }
        vampire_sets.fx_shadow(c.*, cx, ground, if (t >= lift_off and t < land_at) 4 else 7);
        if (vampire_sets.since(t, lift_off)) |a| vampire_sets.dust(c.*, cx, ground, a, 10);
        if (vampire_sets.since(t, land_at)) |a| vampire_sets.dust(c.*, cx, ground, a, 9);
        try cast.vampire.put(env.arena, c.*, frame, cx, ground, .{});
        if (vampire_sets.since(t, beat_at)) |a| if (a < 10) for (0..9) |k| {
            const x = cx - 44 + float(k) * 11 + (noise(k, 3) - 0.5) * 6;
            const y = ground + 2 + float(a) * 5 + noise(k, 5) * 8;
            const len = 4 + noise(k, 6) * 4;
            c.line(x, y, x + (x - cx) * 0.05, y + len, &.{if (k % 3 == 0) .snow else .sky});
            if (k % 2 == 0) c.put(x + 2, y + len + 2, .lime);
        };
    }
    return out;
}

const night_sink = 4;
const night_under = 15;
const night_rise = 36;
const night_strike = 41;

/// nightfall: the shadow spreads into a pool and the vampire sinks into it to the eyes;
/// the crabs lose it, stop at the edge and turn away; it rises behind one and strikes its
/// back (an ambush: a stack)
fn nightfall(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "sink");
    const swipe = try env.rig("set_swipe", Env.vampire_spec);
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 60;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(44);
        const spread = vampire_sets.ease_out(float(t -| night_sink) / 12) * 30;
        const shrink = if (t > night_strike) vampire_sets.ease_in(
            float(t - night_strike) / 8,
        ) else 0;
        const rx = if (t < night_sink) 0 else spread * (1 - shrink);
        pool(c.*, cx, gy + 1, rx, t);
        const stacks: f64 = if (t >= night_strike + 4) 1 else 0;
        const lost = t >= night_under + 3;
        const a_x = vampire_sets.lerp(124, 98, vampire_sets.ease_out(float(t) / 14));
        const struck = vampire_sets.since(t, night_strike);
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = a_x + (if (struck) |a| vampire_sets.ease_out(float(a) / 5) * 10 else 0),
            .gy = gy,
            .flip = !(lost and t >= night_under + 6),
            .hurt = if (struck) |a| (if (a < 12) @min(2, a / 3) else null) else null,
            .flash = struck == 0,
        });
        const b_x = vampire_sets.lerp(176, 140, vampire_sets.ease_out(float(t) / 18));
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
            );
        } else if (t < night_rise) {
            if ((t / 7) % 4 != 3) {
                c.put(cx + 1, gy, .red);
                c.put(cx + 3, gy, .red);
            }
        }
        const ambush_x = a_x - 16;
        if (vampire_sets.since(t, night_rise)) |a| {
            const rise = vampire_sets.ease_out(float(a) / 3);
            const frame: usize = switch (a) {
                0...2 => 0,
                3...4 => 1,
                5...7 => 2,
                8...10 => 3,
                11...14 => 4,
                else => 5,
            };
            if (rise >= 1) vampire_sets.fx_shadow(c.*, ambush_x, gy, 6);
            pool(c.*, ambush_x, gy + 1, if (a < 6) 7 - float(a) else 0, t);
            vampire_sets.body_above(
                c.*,
                swipe,
                frame,
                ambush_x,
                gy + (1 - rise) * 26,
                gy + 1,
                null,
            );
        }
        if (struck) |a| {
            vampire_sets.claws(
                c.*,
                .{ a_x - 12, gy - 18 },
                .{ a_x - 2, gy - 4 },
                -2,
                a,
                3,
                2,
                vampire_sets.night_ramp,
            );
            vampire_sets.hit(c.*, a_x - 6, gy - 10, a, true);
            if (a < 3) vampire_sets.hit(c.*, a_x - 10, gy - 16, a, false);
            if (a < 10) vampire_sets.gout(c.*, a_x - 6, gy - 10, gy, a, 5, 1);
            vampire_sets.pop(c.*, ambush_x + 2, gy - 13, a -| 4);
        }
        vampire_sets.shield(c.*, ambush_x, gy, stacks, t, .front);
    }
    return out;
}

const w = vampire_sets.side_w;
const h = vampire_sets.side_h;

pub const strips = [_]FormStrip{
    .{ .name = "set_echo", .frames = vampire_sets.frames, .make = echo, .w = w, .h = h },
    .{ .name = "set_anchor", .frames = vampire_sets.frames, .make = anchor, .w = w, .h = h },
    .{ .name = "set_wingbeat", .frames = vampire_sets.frames, .make = wingbeat, .w = w, .h = h },
    .{ .name = "set_nightfall", .frames = vampire_sets.frames, .make = nightfall, .w = w, .h = h },
};
