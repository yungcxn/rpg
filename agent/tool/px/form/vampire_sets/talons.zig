//! set a, the talons (the agreed base): rake chain, latch and slam, heal hit, hand drain

const std = @import("std");
const palette = @import("palette");
const Env = @import("../Env.zig");
const Canvas = @import("../Canvas.zig");
const FormStrip = @import("../Strip.zig");
const form_fx = @import("../fx.zig");
const vampire_sets = @import("../vampire_sets.zig");

const float = form_fx.float;
const gy = vampire_sets.side_ground;

const rake_keys = vampire_sets.timeline(&.{
    .{ 0, 4 }, .{ 1, 3 }, .{ 2, 2 }, .{ 3, 3 }, .{ 4, 3 },  .{ 5, 2 },
    .{ 6, 3 }, .{ 7, 5 }, .{ 8, 3 }, .{ 9, 5 }, .{ 10, 4 }, .{ 11, 1 },
});
const rake_cuts = [_]usize{ 7, 15, 25 };

/// three rakes, right, left, then both down; each opens a wound that keeps dripping
fn rake(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "rake");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(11);
        const step: f64 = if (t >= rake_cuts[2]) 3 else 0;
        const cx = 52 + step;
        const frame = rake_keys[t];
        var knock: f64 = 0;
        var hurt: ?usize = null;
        var flash = false;
        var wounds: usize = 0;
        for (rake_cuts) |cut| if (vampire_sets.since(t, cut)) |age| {
            knock += 1.5;
            wounds += 1;
            if (age < 5) hurt = age / 2;
            flash = flash or age == 0;
        };
        const mob_x = 84 + knock;
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        try vampire_sets.crab(
            c.*,
            env.arena,
            cast,
            t,
            .{ .x = mob_x, .gy = gy, .hurt = hurt, .flash = flash },
        );
        for (0..wounds) |k| vampire_sets.wound(
            c.*,
            mob_x - 7 + float(k) * 5,
            gy - 8 - float(k % 2) * 2,
            gy,
            t,
            k,
        );
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        if (frame == 1 or frame == 4 or frame == 7) {
            const hand = cast.vampire.mark(if (frame == 4) "hand_l" else "hand", frame, cx, gy);
            c.put(hand.x + 1, hand.y - 1, .snow);
            c.put(hand.x + 2, hand.y, .pink);
        }
        if (vampire_sets.since(t, rake_cuts[0])) |age| {
            vampire_sets.claws(
                c.*,
                .{ mob_x - 13, gy - 18 },
                .{ mob_x - 1, gy - 4 },
                -2,
                age,
                3,
                2,
                vampire_sets.blood_ramp,
            );
            vampire_sets.hit(c.*, mob_x - 5, gy - 10, age, false);
        }
        if (vampire_sets.since(t, rake_cuts[1])) |age| {
            vampire_sets.claws(
                c.*,
                .{ mob_x + 1, gy - 18 },
                .{ mob_x - 12, gy - 4 },
                2,
                age,
                3,
                2,
                vampire_sets.blood_ramp,
            );
            vampire_sets.hit(c.*, mob_x - 4, gy - 12, age, false);
        }
        if (vampire_sets.since(t, rake_cuts[2])) |age| {
            vampire_sets.claws(
                c.*,
                .{ mob_x - 14, gy - 19 },
                .{ mob_x - 9, gy - 2 },
                -2,
                age,
                3,
                2,
                vampire_sets.blood_ramp,
            );
            vampire_sets.claws(
                c.*,
                .{ mob_x - 4, gy - 20 },
                .{ mob_x + 1, gy - 3 },
                -2,
                age,
                3,
                2,
                vampire_sets.blood_ramp,
            );
            vampire_sets.hit(c.*, mob_x - 5, gy - 11, age, true);
        }
    }
    return out;
}

const latch_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 1, 6 }, .{ 2, 3 }, .{ 3, 3 }, .{ 4, 3 }, .{ 3, 2 },
    .{ 5, 4 }, .{ 6, 4 }, .{ 7, 2 }, .{ 8, 6 }, .{ 9, 4 }, .{ 10, 1 },
});
const lunge_at = 9;
const catch_at = 12;
const lift_at = 20;
const slam_at = 28;

/// coiled, the lunge (afterimages, mist), the catch by the collar, lifted overhead and
/// slammed down ahead: the slam strikes the next crab too; mana, no drain
fn latch(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "latch");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const start: f64 = 34;
    const reach: f64 = 92;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(12);
        const frame = latch_keys[t];
        const travel = vampire_sets.ease_out(float(t -| lunge_at) / 3);
        const cx = if (t < lunge_at) start else vampire_sets.lerp(start, reach, travel);
        const hand = cast.vampire.mark("hand", frame, cx, gy);
        var other_x: f64 = 152;
        var other_hurt: ?usize = null;
        if (vampire_sets.since(t, slam_at)) |age| {
            other_x += vampire_sets.ease_out(float(age) / 5) * 8;
            if (age < 6) other_hurt = age / 2;
        }
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = other_x,
            .gy = gy,
            .hurt = other_hurt,
            .flash = t == slam_at,
        });
        if (t >= lunge_at and t < lunge_at + 5) {
            for (1..4) |k| {
                const back = vampire_sets.lerp(
                    start,
                    reach,
                    vampire_sets.ease_out(float(t -| (lunge_at + k)) / 3),
                );
                if (back + 2 < cx and k < 3) form_fx.ghost(
                    c.*,
                    cast.vampire,
                    2,
                    back,
                    gy,
                    if (k == 1) .purple else .navy,
                    1,
                );
            }
            for (0..6) |k| c.mist(cx - 10 - float(k) * 7, gy - 4, 4, 2, 0.5, float(t + k));
        }
        if (t < catch_at) {
            try vampire_sets.crab(c.*, env.arena, cast, t, .{ .x = 112, .gy = gy });
        }
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        if (t >= catch_at and t < slam_at) {
            const held_up = t >= lift_at;
            const shake: f64 = if (t % 2 == 0) 1 else -1;
            const x = if (held_up) hand.x + 2 + shake else hand.x + 9 + shake;
            const lift = if (held_up) gy - hand.y - 5 else 3;
            try vampire_sets.crab(
                c.*,
                env.arena,
                cast,
                t,
                .{ .x = x, .gy = gy, .lift = lift, .hurt = (t / 3) % 3 },
            );
        }
        if (t >= slam_at) {
            const age = t - slam_at;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = cx + 24,
                .gy = gy,
                .hurt = if (age < 8) 1 else 2,
                .flash = age == 0,
            });
            vampire_sets.dust(c.*, cx + 24, gy, age, 14);
            if (age < 14) for (0..5) |k| {
                const a = -0.4 + float(k) * 0.22;
                const len = 6 + float(k % 2) * 4;
                c.line(
                    cx + 24,
                    gy + 1,
                    cx + 24 + @cos(a) * len * (if (k % 2 == 0) @as(f64, 1) else -1),
                    gy + 1 + @sin(a) * 1.5,
                    &.{.ink},
                );
            };
            vampire_sets.hit(c.*, cx + 24, gy - 6, age, true);
            vampire_sets.hit(c.*, other_x - 8, gy - 10, age -| 1, false);
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        if (vampire_sets.since(t, catch_at)) |age| if (age < 6) {
            const neck = cast.vampire.mark("neck", frame, cx, gy);
            c.put(neck.x - 1, neck.y - 4 - float(age), if (age < 3) .sky else .blue);
            c.put(neck.x + 2, neck.y - 6 - float(age) * 0.7, .blue);
            if (age < 2) vampire_sets.hit(c.*, hand.x + 4, hand.y - 2, age, false);
        };
    }
    return out;
}

const heal_keys = vampire_sets.timeline(&.{
    .{ 0, 4 }, .{ 1, 6 }, .{ 2, 2 }, .{ 3, 2 }, .{ 4, 3 },  .{ 5, 3 },
    .{ 6, 3 }, .{ 7, 8 }, .{ 8, 8 }, .{ 9, 4 }, .{ 10, 1 },
});
const heal_rake = 10;
const wisp_starts = [_]usize{ 13, 17, 21 };
const wisp_frames = 9;

/// the heal hit (the 12-04 heal kit): wound up, one heavy rake, the crab's three open wounds
/// burst and each flies home as a wisp to the mouth: a stack each
fn heal(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "heal");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(13);
        const frame = heal_keys[t];
        const cx: f64 = if (t >= heal_rake) 55 else 52;
        var stacks: f64 = 0;
        for (wisp_starts) |s| if (t >= s + wisp_frames) {
            stacks += 1;
        };
        const knock: f64 = if (t >= heal_rake) 4 else 0;
        const mob_x = 86 + knock;
        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        const struck = vampire_sets.since(t, heal_rake);
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = mob_x,
            .gy = gy,
            .hurt = if (struck) |a| (if (a < 8) a / 3 else null) else null,
            .flash = t == heal_rake,
        });
        for (0..3) |k| {
            const wx = mob_x - 8 + float(k) * 5;
            const wy = gy - 7 - float(k % 2) * 3;
            if (t < heal_rake) vampire_sets.wound(c.*, wx, wy, gy, t, k);
            if (vampire_sets.since(t, heal_rake + 1 + k * 2)) |age| if (age < 10) vampire_sets.gout(
                c.*,
                wx,
                wy,
                gy,
                age,
                k * 7 + 3,
                0.6,
            );
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        if (frame == 1) {
            const hand = cast.vampire.mark("hand", frame, cx, gy);
            const shine = (t / 2) % 2 == 0;
            c.put(hand.x + 1, hand.y - 1, if (shine) .snow else .pink);
            c.put(hand.x + 2, hand.y - 2, .pink);
            if (shine) c.put(hand.x, hand.y - 3, .snow);
        }
        if (struck) |age| {
            vampire_sets.claws(
                c.*,
                .{ mob_x - 16, gy - 22 },
                .{ mob_x + 2, gy - 2 },
                -3,
                age,
                4,
                2,
                vampire_sets.blood_ramp,
            );
            vampire_sets.hit(c.*, mob_x - 5, gy - 11, age, true);
        }
        const neck = cast.vampire.mark("neck", frame, cx, gy);
        const mouth = [2]f64{ neck.x + 3, neck.y + 1 };
        for (wisp_starts, 0..) |s, k| {
            const age = vampire_sets.since(t, s) orelse continue;
            const from = [2]f64{ mob_x - 8 + float(k) * 5, gy - 8 - float(k % 2) * 3 };
            if (age < wisp_frames) {
                c.wisp(
                    from,
                    mouth,
                    vampire_sets.ease_in(float(age) / float(wisp_frames)),
                    .{ .trail = 4, .lift = 12 + float(k) * 3 },
                );
            } else vampire_sets.pop(c.*, mouth[0], mouth[1] + 3, age - wisp_frames);
        }
        vampire_sets.shield(c.*, cx, gy, stacks, t, .front);
    }
    return out;
}

/// the hand drain (the 12-04 reach kits): the palm out, a stream of blood from the crab into
/// it, the crab pales and trembles; level 2 both arms, longer reach, a thicker stream
fn drain_strip(env: Env, comptime level: u2) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, if (level == 1) "drain" else "drain2");
    const keys = comptime vampire_sets.timeline(&.{
        .{ 0, 3 }, .{ 1, 3 }, .{ 2, 4 }, .{ 3, 4 }, .{ 4, 4 }, .{ 5, 4 }, .{ 6, 4 },
        .{ 3, 4 }, .{ 4, 4 }, .{ 5, 4 }, .{ 6, 4 }, .{ 7, 3 }, .{ 8, 3 }, .{ 9, 1 },
    });
    const flow_from = 7;
    const flow_to = 46;
    const every: usize = if (level == 1) 13 else 10;
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 44;
    const mob_x: f64 = if (level == 1) 104 else 124;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(14);
        const frame = keys[t];
        const flowing = t >= flow_from and t < flow_to;
        const drunk = float(@min(t, flow_to) -| flow_from);
        const stacks = @floor(drunk / float(every));
        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        const shake: f64 = if (flowing and t % 2 == 0) 1 else 0;
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = mob_x + shake,
            .gy = gy,
            .pale = @min(0.7, drunk / 50),
            .hurt = if (flowing and (t / 4) % 3 == 0) 0 else null,
        });
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        const hands = [2][]const u8{ "hand", "hand_l" };
        for (hands[0..level]) |name| {
            const hand = cast.vampire.mark(name, frame, cx, gy);
            const palm = [2]f64{ hand.x + 2, hand.y };
            if (!flowing) continue;
            const source = [2]f64{ mob_x - 6, gy - 9 - (if (std.mem.eql(
                u8,
                name,
                "hand_l",
            )) @as(f64, 4) else 0) };
            stream(c.*, source, palm, t, level);
            form_fx.loop(
                c.*,
                palm[0],
                palm[1],
                2.5 + float(t % 4) * 0.6,
                2.0 + float(t % 4) * 0.5,
                .pink,
                3,
                float(t) * 0.4,
            );
            c.put(palm[0], palm[1], .snow);
        }
        var k: usize = every;
        while (k <= flow_to - flow_from) : (k += every) {
            const neck = cast.vampire.mark("neck", frame, cx, gy);
            if (vampire_sets.since(t, flow_from + k)) |age| vampire_sets.pop(
                c.*,
                neck.x + 2,
                neck.y + 6,
                age,
            );
        }
        if (t >= flow_from and t < flow_from + 5) {
            const neck = cast.vampire.mark("neck", frame, cx, gy);
            c.put(neck.x, neck.y - 5 - float(t - flow_from), .sky);
        }
        vampire_sets.shield(c.*, cx, gy, stacks, t, .front);
    }
    return out;
}

/// the drained blood flowing along a slow wave into the palm, beads bright near the hand
fn stream(c: Canvas, from: [2]f64, to: [2]f64, t: usize, level: u2) void {
    const beads: usize = if (level == 1) 9 else 14;
    for (0..beads) |k| {
        const u = @mod(float(k) / float(beads) + float(t) * 0.045, 1.0);
        const wave = @sin(u * std.math.pi * 2 + float(t) * 0.5) * 2.5 * (1 - u);
        const x = vampire_sets.lerp(from[0], to[0], u);
        const y = vampire_sets.lerp(from[1], to[1], u) + wave - @sin(u * std.math.pi) * 5;
        const bead: palette.Color = if (k % 3 == 0) .pink else .red;
        const color: palette.Color = if (u > 0.8) .snow else bead;
        c.put(x, y, color);
        if (level == 2) c.put(x, y + 1, if (u > 0.8) .pink else .wine);
        if (u > 0.1) c.put(x - 1, y, .wine);
    }
}

fn drain(env: Env) ![]Canvas {
    return drain_strip(env, 1);
}

fn drain2(env: Env) ![]Canvas {
    return drain_strip(env, 2);
}

const w = vampire_sets.side_w;
const h = vampire_sets.side_h;

pub const strips = [_]FormStrip{
    .{ .name = "set_rake", .frames = vampire_sets.frames, .make = rake, .w = w, .h = h },
    .{ .name = "set_latch", .frames = vampire_sets.frames, .make = latch, .w = w, .h = h },
    .{ .name = "set_heal", .frames = vampire_sets.frames, .make = heal, .w = w, .h = h },
    .{ .name = "set_drain", .frames = vampire_sets.frames, .make = drain, .w = w, .h = h },
    .{ .name = "set_drain2", .frames = vampire_sets.frames, .make = drain2, .w = w, .h = h },
};
