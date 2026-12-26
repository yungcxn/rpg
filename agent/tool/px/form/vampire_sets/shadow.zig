//! set d, the shadow: jaws (light), the heavy ladder: wings, their projectile, the abyss beast

const std = @import("std");
const palette = @import("palette");
const Env = @import("../Env.zig");
const Canvas = @import("../Canvas.zig");
const FormRig = @import("../Rig.zig");
const FormStrip = @import("../Strip.zig");
const form_fx = @import("../fx.zig");
const vampire_sets = @import("../vampire_sets.zig");
const vampire_drawn = @import("vampire_drawn");
const ink = vampire_drawn.ink;
const shadow = vampire_drawn.art_form_vampire_shadow;
const wings = vampire_drawn.wings;
const drawn_abyss = vampire_drawn.abyss;

const float = form_fx.float;
const gy = vampire_sets.side_ground;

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
        const snapped = ink.since(t, jaw_snap);
        const run = ink.ease_in(float(t -| jaw_run) / float(jaw_snap - jaw_run));
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        if (t >= jaw_run and (snapped == null or snapped.? < 14)) {
            const front = ink.lerp(cx + 4, mob_x - 4, run);
            const tail = if (snapped) |a| ink.lerp(
                cx + 4,
                mob_x - 10,
                float(a) / 10,
            ) else cx + 4;
            shadow.streak(c.*, .{ tail, gy }, .{ front, gy }, 3.5, t);
        }
        if (snapped) |a| if (a < 16) {
            const rx = if (a < 12) 10 else 10 - float(a - 12) * 2.5;
            shadow.pool(c.*, mob_x - 2, gy + 1, rx, t);
            shadow.motes(c.*, mob_x - 2, gy, 8, t, if (a < 10) 8 else 3, 3);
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
            const shut = if (a < 2) float(a) / 2 else 1 - float(a - 2) / 8;
            shadow.jaw(c.*, mob_x - 2, gy, 9, shut, t);
            ink.hit(c.*, mob_x - 4, gy - 6, a, true);
            ink.spray(c.*, mob_x - 3, gy - 6, gy, a, 17, 6, -1.57, 1.6);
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
        const reach = ink.ease_out(float(t -| hold_reach) / 7);
        const held = t >= hold_sunk and t < hold_free;
        const sinking = @min(5, float(t -| hold_sunk));
        const sunk: f64 = if (t < hold_free) sinking else @max(0, 5 - float(t - hold_free));
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        if (t >= hold_reach and t < hold_free + 6) {
            const front = ink.lerp(hand.x, mob_x - 2, reach);
            shadow.streak(c.*, .{ hand.x, gy }, .{ front, gy }, 3.5, t);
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
            shadow.pool(c.*, mob_x - 2, gy + 1, rx, t);
            shadow.motes(c.*, mob_x - 2, gy, 10, t, 10, 5);
            if (held) shadow.held_teeth(c.*, mob_x - 2, gy, t);
            if (bitten) ink.hit(c.*, mob_x - 2, gy - 3, (t - hold_sunk) % 9, false);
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

// the shadow's heavy is one charge ladder (round 5): the coat opens into wings at the hold's
// start; let go before level 3 and they throw the fragmented crescent (round 6 pick); held to
// full at level 3 he dives into a pool of night and a shadow beast leaps out at the crabs
const wings_from = 4;
const stage_full = 18;
const ladder_release = 20;
const ladder_crabs = [_]f64{ 118, 150, 178 };

/// the wingshot rig's frames (sets.py move "wingshot"), by name
const Key = enum(u8) {
    stand,
    grip,
    fling,
    hold,
    draw,
    beat,
    follow,
    follow_settle,
    settle,
    settle_stand,
    stand_again,
    lash,
    crack,
    spread,
    gather,
    coat_on,
    sway_on,
    collar,
    tug,
    tug_stand,
    gather_deep,
};

fn keys(comptime list: []const struct { Key, u8 }) [list.len][2]u8 {
    var out: [list.len][2]u8 = undefined;
    for (list, &out) |key, *o| o.* = .{ @backingInt(key[0]), key[1] };
    return out;
}

/// the charge to `release` (round 13: "bring the player a bit in action"): the grip, the
/// fling, the rope lashed back with his whole body, the crack jolts him upright, he rises as it
/// unrolls, sinks into a crouch gathering the charge in two steps, then the draw and the stroke
fn charge_keys(comptime release: u8) [11][2]u8 {
    return keys(&.{
        .{ .stand, 2 }, .{ .grip, 2 },   .{ .fling, 1 },
        .{ .lash, 2 },  .{ .crack, 1 },  .{ .spread, 4 },
        .{ .hold, 1 },  .{ .gather, 3 }, .{ .gather_deep, release - 16 },
        .{ .draw, 1 },  .{ .beat, 2 },
    });
}

/// the rig frames a strip frame shows: the charge, then the toss throwing his arms up with the
/// coat, the coat on the rig from the frame the drawn one lands, release + struck_until +
/// back_frames: swung out behind, swaying forward past him, the collar set with one hand and
/// tugged straight
fn ladder_keys() [vampire_sets.frames]u8 {
    const way_back = keys(&.{ .{ .follow, 2 }, .{ .fling, 3 }, .{ .follow_settle, 3 } });
    const settle = keys(&.{
        .{ .coat_on, 2 }, .{ .sway_on, 2 },   .{ .collar, 3 },
        .{ .tug, 2 },     .{ .tug_stand, 2 }, .{ .stand_again, 1 },
    });
    return vampire_sets.timeline(&(charge_keys(ladder_release) ++ way_back ++ settle));
}

/// the wings `t` frames into a strip that lets go at `release`
fn pose_at(t: usize, release: usize) wings.Pose {
    if (t < wings_from) return .{};
    return if (t < release) wings.unfurling(float(t - wings_from)) else wings.striking(t - release);
}

fn charge_at(c: Canvas, cx: f64, hand: [2]f64, t: usize, until: usize) void {
    if (t < 3 or t >= until) return;
    shadow.heavy_charge(c, cx, gy, hand, t, float(t - 3) / float(until - 3));
}

/// the shadow's heavy below level 3: he takes the coat at the chest and flings it open, it
/// becomes the wings and holds still while clouds of night gather in the air behind him; let
/// go and the wings strike forward once, the crescent torn off the stroke, the clouds swept in;
/// then the coat is tossed and worn again
fn ladder(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "wingshot");
    const frames = comptime ladder_keys();
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 44;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(51);
        const pose = pose_at(t, ladder_release);
        const body = cast.vampire;
        const frame: usize = frames[t];
        const neck = body.mark("neck", frame, cx, gy);
        const shoulder = [2]f64{ neck.x - 1, neck.y + 3 };
        const hand_mark = body.mark("hand", frame, cx, gy);
        const span = float(stage_full - wings_from);
        const charge = std.math.clamp(float(t -| wings_from) / span, 0, 1);
        const place: wings.Place = .{ .view = .side, .shoulder = shoulder, .ground = gy };
        shadow.clouds(c.*, .side, cx, gy, charge, ink.since(t, ladder_release + 1), t);
        charge_at(c.*, cx, .{ hand_mark.x, hand_mark.y }, t, stage_full + 1);
        wings.draw(c.*, place, pose, t, .far);
        const near_front = wings.before_him(.side, pose);
        if (!near_front) wings.draw(c.*, place, pose, t, .near);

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
                if (a < 12) ink.spray(c.*, mx - 3, gy - 9, gy, a, 23 + k, 7, -1.4, 1.7);
                if (a < 9) shadow.ink_burst(c.*, mx - 2, gy - 8, a, k + 13);
                if (a < 3) ink.hit(c.*, mx - 4, gy - 10, a, true);
            }
        }
        try body.put(env.arena, c.*, frame, cx, gy, .{});
        if (near_front) wings.draw(c.*, place, pose, t, .near);
        if (t >= wings_from) vampire_sets.eyes_flare(c.*, body, frame, cx, gy);
        if (ink.since(t, stage_full)) |a| shadow.full_ring(c.*, shoulder, a);
        if (t == ladder_release + 1 or t == ladder_release + 2) {
            wings.smear(c.*, place, pose_at(t - 1, ladder_release).stroke, pose.stroke);
        }
        const age = ink.since(t, ladder_release + wings.shot_after) orelse continue;
        wings.crescent(c.*, place, .{ .age = float(age) }, t);
    }
    return out;
}

/// the frames since the crescent struck crab `k`, or null
fn ladder_struck(k: usize, t: usize, from_x: f64) ?usize {
    const age = ink.since(t, ladder_release + wings.shot_after) orelse return null;
    var at: usize = 0;
    while (at <= age) : (at += 1) {
        const front = from_x + wings.crescent_r + wings.crescent_front(float(at));
        if (front >= ladder_crabs[k] - 8) return age - at;
    }
    return null;
}

const abyss_frames = 73;
const abyss_full = 22;
const abyss_release = 23;
const abyss_dart = 26;
const abyss_entry = 30;
const abyss_burst = 33;
/// the head reaches the ground and dives on into it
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

/// the leap's stop (round 13 picked the dive of three: "dive is perfect"): head first back
/// into the ground through the hole it tears, like a fish into water, the tail fin slapping the
/// grass as it goes under (the clap); he rises out of the hole after it, in his coat
const stop = struct {
    /// where the head touches down
    const land_x: f64 = splash_x;
    const clap: usize = 46;
    /// the hole opens as the head goes in
    const torn: usize = abyss_land;
    const rise: usize = 48;
};

const leap: drawn_abyss.Leap = .{
    .view = .side,
    .burst = .{ burst_x, gy },
    .land = .{ stop.land_x, gy },
};

/// the leap's way past the burst at `t`, the touch down 1
fn in_air(t: usize) f64 {
    return float(t -| abyss_burst) / float(abyss_land - abyss_burst);
}

/// the beast at `t` from the burst on; null once it is gone into the ground
fn beast_at(t: usize) ?drawn_abyss.Beast {
    if (t < abyss_burst) return null;
    const beast: drawn_abyss.Beast = .on(leap, leap.head(in_air(t)));
    return if (t > abyss_land and beast.spine[0][1] > gy + 8) null else beast;
}

fn dive_at(t: usize) drawn_abyss.Dart {
    const u = float(t -| abyss_dart) / float(abyss_entry - abyss_dart);
    return drawn_abyss.dive(.side, .{ cx_abyss, gy }, entry_x - cx_abyss, @min(1, u));
}

fn abyss_focus(t: usize) f64 {
    const stood = stop.rise + rise_frames;
    if (t < 10) return 0;
    if (t < abyss_full) return ink.ease_in(float(t - 10) / float(abyss_full - 10));
    if (t < stood + 4) return 1;
    return 1 - std.math.clamp(float(t - stood - 4) / 8, 0, 1);
}

/// the rig frames as he rises out of the hole: crouched in the coat, then standing up
const rise_keys = [_]Key{ .settle, .settle, .settle, .settle_stand, .settle_stand, .stand_again };

/// the shadow's heavy held to full (level 3): the coat flung open into wings, held still, clouds
/// of night gathering in the air and the pool eating the grass under him while the night focus
/// closes in; at full one stroke springs him off in a low arc, the wings wrap him into a dart
/// and he dives head first into the ground with a splash of night; a fin cuts a short way
/// under the grass; the beast bursts out and leaps like a fish onto the splash area, a set spot
/// close in front of him, and dives back in (the clap hits every crab inside, none outside)
/// leaving its print; he rises out of the hole in his coat
fn abyss(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "wingshot");
    const out = try env.arena.alloc(Canvas, abyss_frames);
    const cx = cx_abyss;
    const frames = comptime vampire_sets.timeline(&charge_keys(abyss_release));
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(52);
        const frame: usize = frames[@min(t, frames.len - 1)];
        const pose = pose_at(t, abyss_release);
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
        if (ink.since(t, abyss_dart)) |a| {
            pool_rx = 14 * (1 - std.math.clamp(float(a) / 8, 0, 1));
        }
        shadow.hungry_pool(c.*, cx, gy, pool_rx, t);
        shadow.clouds(c.*, .side, cx, gy, charge, ink.since(t, abyss_release + 1), t);
        charge_at(c.*, cx, shoulder, t, abyss_full);

        // the print where it went down, under the pool the clap spreads, drawn back in under him
        if (ink.since(t, stop.torn)) |a| {
            drawn_abyss.hole(c.*, splash_x, gy, a, 0, t);
            const spread = 8 + (splash_r - 8) * std.math.clamp(float(a) / 3, 0, 1);
            const back = float(t -| stop.rise) / float(rise_frames + 2);
            const rx = spread * (1 - ink.ease_in_out(@min(1, back)));
            shadow.hungry_pool(c.*, splash_x, gy, rx, t);
        }

        // the crabs: they lose him while he is under; the clap hits only those in the area
        const clapped = ink.since(t, stop.clap);
        for (abyss_crabs, 0..) |mx, k| {
            const inside = @abs(mx - splash_x) <= splash_r;
            const hit_age = if (inside) clapped else null;
            var x = mx;
            var up: f64 = 0;
            if (hit_age) |a| {
                const u = std.math.clamp(float(a) / 10, 0, 1);
                const side: f64 = if (mx < splash_x) -1 else 1;
                x += side * ink.ease_out(u) * (8 + float(k) * 4);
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
                ink.spray(c.*, x, gy - 10 - up, gy, a, 41 + k, 10, lean, 2.2);
                if (a < 3) ink.hit(c.*, x, gy - 10 - up, a, true);
            };
        }

        const focus = abyss_focus(t);
        vampire_sets.focus(c.*, focus_center(t), focus_clear(t), focus, .night, t);

        // him: the coat wings held, the stroke that springs him, then the dart
        if (t < abyss_dart) {
            const place: wings.Place = .{ .view = .side, .shoulder = shoulder, .ground = gy };
            const near_front = wings.before_him(.side, pose);
            wings.draw(c.*, place, pose, t, .far);
            if (!near_front) wings.draw(c.*, place, pose, t, .near);
            vampire_sets.fx_shadow(c.*, cx, gy, 6 - lift / 2);
            try cast.vampire.put(env.arena, c.*, frame, cx, gy - lift, .{});
            if (near_front) wings.draw(c.*, place, pose, t, .near);
            vampire_sets.eyes_flare(c.*, cast.vampire, frame, cx, gy - lift);
            if (t == abyss_release + 1) wings.smear(c.*, place, -1, pose.stroke);
        } else if (t < abyss_entry + 2) {
            const dive = dive_at(t);
            for (1..4) |k| {
                const back = dive_at(t -| k);
                if (back.at[1] < gy) vampire_sets.puff(c.*, back.at[0] - 4, back.at[1], k - 1);
            }
            dive.draw(c.*, gy);
            if (t <= abyss_dart + 1) vampire_sets.fx_shadow(c.*, dive.at[0], gy, 3);
        }
        if (ink.since(t, abyss_entry)) |a| shadow.splash(c.*, entry_x, gy, a, 7, 0.8);

        // under: the fin cuts the short way to where the beast breaks out
        if (t > abyss_entry and t < abyss_burst) {
            const span_under = float(abyss_burst - abyss_entry);
            const u = ink.ease_in(float(t - abyss_entry) / span_under);
            drawn_abyss.fin(c.*, .side, .{ ink.lerp(entry_x + 4, burst_x, u), gy }, t);
        }

        // the splash area shows where it will land once the beast is out
        if (t >= abyss_burst and t < stop.clap) {
            const air = float(abyss_land - abyss_burst);
            const grow = std.math.clamp(float(t - abyss_burst) / air, 0, 1);
            const rx = splash_r * grow;
            shadow.oval(c.*, splash_x, gy + 1, rx, rx * 0.22, .ink, 0.5);
        }

        // the leap and the dive back in
        if (beast_at(t)) |b| {
            b.draw(c.*, gy + 1, t);
            if (t < abyss_land) for (0..3) |k| {
                const back: drawn_abyss.Beast = .on(leap, leap.head(in_air(t -| (k + 1))));
                const tail = back.spine[0];
                const x = tail[0] - float(k) * 2;
                if (tail[1] < gy - 2) vampire_sets.puff(c.*, x, tail[1], k / 2 + 1);
            };
        }
        if (ink.since(t, abyss_burst)) |a| shadow.splash(c.*, burst_x, gy, a, 11, 1.1);
        if (ink.since(t, abyss_land)) |a| {
            if (a < 4) shadow.ink_burst(c.*, stop.land_x, gy - 1, a, 19);
        }

        // the clap: flash, a shock ring out to the area's edge, cracks, night thrown out
        if (clapped) |a| drawn_abyss.clap(c.*, splash_x, gy, splash_r, a);

        // back: he rises out of the hole in his coat, night running off him
        if (ink.since(t, stop.rise)) |a| {
            const u = ink.ease_out(@min(1, float(a + 1) / rise_frames));
            const frame_back = @backingInt(rise_keys[@min(rise_keys.len - 1, a)]);
            const depth = 30 * (1 - u);
            vampire_sets.fx_shadow(c.*, splash_x, gy, 3 + 3 * u);
            const feet = gy + depth;
            const rig = cast.vampire;
            vampire_sets.body_above(c.*, rig, frame_back, splash_x, feet, gy + 2, null, false);
            if (a < rise_frames + 3) drawn_abyss.runs_off(c.*, splash_x, gy, depth, a);
            if (a < 2) shadow.ink_burst(c.*, splash_x, gy - 6, a, 33);
            const face = cast.vampire.mark("face", frame_back, splash_x, gy + depth);
            if (face.y < gy) vampire_sets.eyes_flare(c.*, cast.vampire, frame_back, splash_x, feet);
        }
    }
    return out;
}

/// the dark focus follows him, the dart, the fin, the beast, then him again
fn focus_center(t: usize) [2]f64 {
    if (t < abyss_dart) return .{ cx_abyss, gy - 14 };
    if (t < abyss_entry) return .{ dive_at(t).at[0], gy - 12 };
    if (t < abyss_burst) {
        const u = float(t - abyss_entry) / float(abyss_burst - abyss_entry);
        return .{ ink.lerp(entry_x, burst_x, u), gy - 8 };
    }
    const u = std.math.clamp(float(t - abyss_burst) / 8, 0, 1);
    return .{ ink.lerp(burst_x, splash_x, u), gy - 16 };
}

/// the clear ring: round him, wide enough for the leap and the splash area at the end
fn focus_clear(t: usize) f64 {
    if (t < abyss_burst) return vampire_sets.focus_pad;
    const u = std.math.clamp(float(t - abyss_burst) / 6, 0, 1);
    return ink.lerp(vampire_sets.focus_pad, splash_r + 18, u);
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

test "the dive is under the ground before he rises" {
    try std.testing.expect(beast_at(stop.rise) == null);
}
