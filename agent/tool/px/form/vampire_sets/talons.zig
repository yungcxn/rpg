//! set a, the talons (the agreed base): rake chain (no hold), the latched bite, hand drain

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
    .{ 0, 4 }, .{ 1, 3 }, .{ 2, 3 }, .{ 3, 3 }, .{ 4, 3 },  .{ 5, 3 },
    .{ 6, 3 }, .{ 7, 5 }, .{ 8, 4 }, .{ 9, 6 }, .{ 10, 4 }, .{ 11, 1 },
});
const rake_cuts = [_]usize{ 7, 16, 27 };
// the rig frames each rake sweeps through (wind, cut, follow) and the hand it sweeps
const rake_sweeps = [_][3]usize{ .{ 1, 2, 3 }, .{ 4, 5, 6 }, .{ 7, 8, 9 } };

/// three rakes, right, left, then both down: each tears four bright cuts across the crab,
/// throws blood off its far side and leaves a wound that keeps dripping; the crab blackens a
/// step a wound
fn rake(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "rake");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(11);
        const step: f64 = switch (t) {
            0...rake_cuts[0] - 1 => 0,
            rake_cuts[0]...rake_cuts[2] - 1 => 1,
            else => 3,
        };
        const cx = 52 + step;
        const frame = rake_keys[t];
        var knock: f64 = 0;
        var hurt: ?usize = null;
        var flash = false;
        var wounds: usize = 0;
        for (rake_cuts, 0..) |cut, k| if (vampire_sets.since(t, cut)) |age| {
            knock += if (k == 2) 5 else 2.5;
            wounds += 1;
            if (age < 6) hurt = age / 2;
            flash = flash or age == 0;
        };
        const mob_x = 84 + knock;
        for (rake_cuts, 0..) |cut, k| if (vampire_sets.since(t, cut + 1)) |age| {
            const power: f64 = if (k == 2) 2.6 else 1.9;
            vampire_sets.spray(
                c.*,
                mob_x - 2,
                gy - 10,
                gy,
                age,
                k * 13 + 1,
                7 + k * 3,
                -0.5,
                power,
            );
        };
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = mob_x,
            .gy = gy,
            .hurt = hurt,
            .flash = flash,
            .dark = 0.12 * float(wounds),
        });
        for (0..wounds) |k| vampire_sets.wound(
            c.*,
            mob_x - 7 + float(k) * 5,
            gy - 8 - float(k % 2) * 2,
            gy,
            t,
            k,
        );
        for (rake_cuts, rake_sweeps, 0..) |cut, sweep, k| {
            const age = vampire_sets.since(t, cut) orelse continue;
            const hands: []const []const u8 = switch (k) {
                0 => &.{"hand"},
                1 => &.{"hand_l"},
                else => &.{ "hand", "hand_l" },
            };
            for (hands) |hand| {
                var path: [3][2]f64 = undefined;
                for (&path, sweep) |*p, f| {
                    const mark = cast.vampire.mark(hand, f, cx, gy);
                    p.* = .{ mark.x, mark.y };
                }
                vampire_sets.smear(c.*, &path, age);
            }
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        if (frame == 1 or frame == 4 or frame == 7) {
            const hand = cast.vampire.mark(if (frame == 4) "hand_l" else "hand", frame, cx, gy);
            const shine = t % 2 == 0;
            c.put(hand.x + 1, hand.y - 1, .snow);
            c.put(hand.x + 2, hand.y, .pink);
            if (shine) c.put(hand.x + 2, hand.y - 2, .snow);
        }
        if (vampire_sets.since(t, rake_cuts[0])) |age| {
            cut_marks(c.*, .{ mob_x - 15, gy - 21 }, .{ mob_x + 1, gy - 2 }, -3, age);
            vampire_sets.hit(c.*, mob_x - 5, gy - 10, age, false);
        }
        if (vampire_sets.since(t, rake_cuts[1])) |age| {
            cut_marks(c.*, .{ mob_x + 3, gy - 21 }, .{ mob_x - 14, gy - 2 }, 3, age);
            vampire_sets.hit(c.*, mob_x - 4, gy - 12, age, false);
        }
        if (vampire_sets.since(t, rake_cuts[2])) |age| {
            cut_marks(c.*, .{ mob_x - 17, gy - 23 }, .{ mob_x - 9, gy - 1 }, -3, age);
            cut_marks(c.*, .{ mob_x - 5, gy - 24 }, .{ mob_x + 3, gy - 1 }, -3, age);
            vampire_sets.hit(c.*, mob_x - 5, gy - 11, age, true);
            if (age < 9) vampire_sets.gout(c.*, mob_x - 6, gy - 10, gy, age, 5, 1.2);
        }
    }
    return out;
}

/// four talon cuts, longer than the crab
fn cut_marks(c: Canvas, from: [2]f64, to: [2]f64, bow: f64, age: usize) void {
    vampire_sets.talon_cuts(c, from, to, bow, age, 4);
}

const bite_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 1, 6 }, .{ 2, 3 }, .{ 3, 3 }, .{ 4, 4 }, .{ 5, 2 }, .{ 6, 3 }, .{ 5, 2 },
    .{ 6, 3 }, .{ 5, 2 }, .{ 6, 5 }, .{ 7, 5 }, .{ 8, 5 }, .{ 9, 1 },
});
const bite_lunge = 9;
const bite_catch = 12;
const bite_raise = 15;
const bite_at = 19;
const bite_shove = 36;
// the crab's two open wounds (from rakes before) burst while it is bitten
const wound_bursts = [_]usize{ 22, 26 };
const home_frames = 8;

/// the latched bite: coiled, the lunge (afterimages, mist), the catch by the shell, the crab
/// raised to the mouth, one bite: a snow crunch, a gout from the bite and from each open wound,
/// the drops fly home into the mouth as small heal wisps (a stack each), the crab blackens; it
/// is shoved off and lands bleeding
fn bite(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "bite");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const start: f64 = 38;
    const reach: f64 = 74;
    const mob_start: f64 = 104;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(12);
        const frame = bite_keys[t];
        const travel = vampire_sets.ease_out(float(t -| bite_lunge) / 3);
        const cx = if (t < bite_lunge) start else vampire_sets.lerp(start, reach, travel);
        const hand = cast.vampire.mark("hand", frame, cx, gy);
        const neck = cast.vampire.mark("neck", frame, cx, gy);
        const face = cast.vampire.mark("face", frame, cx, gy);
        const mouth = [2]f64{ face.x + 1, face.y + 3 };
        var drunk: f64 = 0;
        if (t >= bite_at + home_frames) drunk += 1;
        for (wound_bursts) |b| if (t >= b + 2 + home_frames) {
            drunk += 1;
        };
        vampire_sets.shield(c.*, cx, gy, drunk, t, .back);
        if (t >= bite_lunge and t < bite_lunge + 5) {
            for (1..3) |k| {
                const back = vampire_sets.lerp(
                    start,
                    reach,
                    vampire_sets.ease_out(float(t -| (bite_lunge + k)) / 3),
                );
                if (back + 2 < cx) form_fx.ghost(
                    c.*,
                    cast.vampire,
                    2,
                    back,
                    gy,
                    if (k == 1) .purple else .navy,
                    1,
                );
            }
            for (0..6) |k| vampire_sets.murk(
                c.*,
                cx - 10 - float(k) * 7,
                gy - 4,
                4,
                2,
                0.5,
                float(t + k),
            );
        }
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        const dark = vampire_sets.lerp(0.1, 0.55, float(t -| bite_at) / 20);
        var crab_at = [2]f64{ mob_start, gy - 9 };
        if (t < bite_catch) {
            try vampire_sets.crab(
                c.*,
                env.arena,
                cast,
                t,
                .{ .x = mob_start, .gy = gy, .dark = 0.1 },
            );
            for (0..2) |k| vampire_sets.wound(c.*, mob_start - 6 + float(k) * 6, gy - 8, gy, t, k);
        } else if (t < bite_shove) {
            const raised = t >= bite_raise;
            const shake: f64 = if (t >= bite_at and t % 2 == 0) 1 else 0;
            const x = if (raised) mouth[0] + 11 + shake else hand.x + 9;
            const lift = if (raised) gy - mouth[1] - 13 else 2;
            crab_at = .{ x, gy - lift - 10 };
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = x,
                .gy = gy,
                .lift = lift,
                .hurt = if (t >= bite_at) (t / 3) % 3 else 0,
                .flash = t == bite_at,
                .dark = if (t >= bite_at) dark else 0.1,
            });
            for (0..2) |k| if (t < wound_bursts[k]) vampire_sets.wound(
                c.*,
                x - 6 + float(k) * 6,
                gy - lift - 8,
                gy,
                t,
                k,
            );
        } else {
            const age = t - bite_shove;
            const flight = @min(1, float(age) / 6);
            const x = vampire_sets.lerp(
                mouth[0] + 12,
                mouth[0] + 44,
                vampire_sets.ease_out(flight),
            );
            const lift = if (age < 6) (gy - mouth[1] - 13) * (1 - flight) + @sin(
                flight * std.math.pi,
            ) * 6 else 0;
            crab_at = .{ x, gy - lift - 10 };
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = x,
                .gy = gy,
                .lift = lift,
                .hurt = if (age < 12) 2 else null,
                .dark = 0.55,
            });
            if (vampire_sets.since(age, 6)) |landed| {
                vampire_sets.dust(c.*, x, gy, landed, 10);
                vampire_sets.spray(c.*, x - 2, gy - 6, gy, landed, 77, 8, -1.9, 1.4);
                for (0..2) |k| vampire_sets.wound(c.*, x - 6 + float(k) * 6, gy - 8, gy, t, k + 2);
            }
        }
        if (vampire_sets.since(t, bite_catch)) |age| if (age < 2) {
            vampire_sets.hit(c.*, hand.x + 4, hand.y - 2, age, false);
        };
        if (vampire_sets.since(t, bite_at)) |age| {
            if (age < 3) crunch(c.*, mouth[0] + 3, mouth[1], age);
            if (age < 10) vampire_sets.gout(c.*, crab_at[0] - 4, crab_at[1] - 2, gy, age, 9, 0.9);
            if (t < bite_shove) vampire_sets.eyes_flare(c.*, face, t);
            if (age > 4) chin_drip(c.*, mouth, age);
            vampire_sets.drop_home(
                c.*,
                .{ crab_at[0] - 4, crab_at[1] },
                mouth,
                vampire_sets.ease_in(float(age) / home_frames),
                6,
            );
            if (vampire_sets.since(age, home_frames)) |p| vampire_sets.pop(
                c.*,
                neck.x + 2,
                neck.y + 6,
                p,
            );
        }
        for (wound_bursts, 0..) |b, k| if (vampire_sets.since(t, b)) |age| {
            const wx = crab_at[0] - 6 + float(k) * 6;
            if (age < 10) vampire_sets.gout(c.*, wx, crab_at[1] + 1, gy, age, k * 7 + 3, 0.8);
            for (0..3) |d| vampire_sets.drop_home(
                c.*,
                .{ wx, crab_at[1] + 1 },
                mouth,
                vampire_sets.ease_in(float(age -| d * 2) / home_frames),
                8 + float(d) * 3,
            );
            if (vampire_sets.since(age, home_frames + 2)) |p| vampire_sets.pop(
                c.*,
                neck.x + 2,
                neck.y + 6,
                p,
            );
        };
        vampire_sets.shield(c.*, cx, gy, drunk, t, .front);
    }
    return out;
}

/// the bite's crunch: a snow fang flash with pink chips flying off
fn crunch(c: Canvas, x: f64, y: f64, age: usize) void {
    const r = 2 + float(age) * 2;
    for (0..6) |k| {
        const a = float(k) / 6 * std.math.tau + 0.5;
        c.put(x + @cos(a) * r, y + @sin(a) * r, if (age == 0) .snow else .pink);
    }
    if (age == 0) {
        c.put(x, y - 1, .snow);
        c.put(x, y + 1, .snow);
        c.put(x - 1, y, .snow);
    }
}

/// a thread of blood running down from the mouth to the chin, dripping off
fn chin_drip(c: Canvas, mouth: [2]f64, age: usize) void {
    c.put(mouth[0], mouth[1] + 1, .red);
    if (age > 7) c.put(mouth[0], mouth[1] + 2, .wine);
    const fall = (age * 3) % 18;
    if (fall < 10) c.put(mouth[0], mouth[1] + 3 + float(fall), .red);
}

/// the hand drain (the 12-04 reach kits): the palm out, small heal wisps leave the crab's
/// wounds and bow into the palm, the crab blackens, bleeds and trembles; level 2 both arms,
/// longer reach, twice the drops
fn drain_strip(env: Env, comptime level: u2) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, if (level == 1) "drain" else "drain2");
    const keys = comptime vampire_sets.timeline(&.{
        .{ 0, 3 }, .{ 1, 3 }, .{ 2, 4 }, .{ 3, 4 }, .{ 4, 4 }, .{ 5, 4 }, .{ 6, 4 },
        .{ 3, 4 }, .{ 4, 4 }, .{ 5, 4 }, .{ 6, 4 }, .{ 7, 3 }, .{ 8, 3 }, .{ 9, 1 },
    });
    const flow_from = 7;
    const flow_to = 46;
    const every: usize = if (level == 1) 13 else 10;
    const spawn: usize = if (level == 1) 3 else 2;
    const flight: usize = if (level == 1) 13 else 15;
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 44;
    const mob_x: f64 = if (level == 1) 104 else 124;
    const sources = [_][2]f64{
        .{ mob_x - 7, gy - 8 },
        .{ mob_x - 2, gy - 11 },
        .{ mob_x + 3, gy - 7 },
    };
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
            .pale = @min(0.6, drunk / 50),
            .dark = @min(0.45, drunk / 70),
            .hurt = if (flowing and (t / 4) % 3 == 0) 0 else null,
        });
        for (sources, 0..) |s, k| vampire_sets.wound(c.*, s[0] + shake, s[1], gy, t, k);
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        const face = cast.vampire.mark("face", frame, cx, gy);
        if (flowing) vampire_sets.eyes_flare(c.*, face, t);
        const hands = [2][]const u8{ "hand", "hand_l" };
        for (hands[0..level], 0..) |name, side| {
            const hand = cast.vampire.mark(name, frame, cx, gy);
            const palm = [2]f64{ hand.x + 2, hand.y };
            var born: usize = flow_from + side;
            while (born < flow_to) : (born += spawn) {
                const age = vampire_sets.since(t, born) orelse break;
                if (age > flight) continue;
                const k = born / spawn;
                const from = sources[k % sources.len];
                const lift = 3 + form_fx.noise(k, side) * 7;
                vampire_sets.drop_home(
                    c.*,
                    .{ from[0] + shake, from[1] },
                    palm,
                    vampire_sets.ease_in(float(age) / float(flight)),
                    lift,
                );
            }
            if (!flowing) continue;
            form_fx.loop(
                c.*,
                palm[0],
                palm[1],
                2.5 + float(t % 4) * 0.6,
                2.0 + float(t % 4) * 0.5,
                .red,
                3,
                float(t) * 0.4,
            );
            c.put(palm[0], palm[1], .snow);
            c.put(palm[0] + 1, palm[1], .pink);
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
        vampire_sets.shield(c.*, cx, gy, stacks, t, .front);
    }
    return out;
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
    .{ .name = "set_bite", .frames = vampire_sets.frames, .make = bite, .w = w, .h = h },
    .{ .name = "set_drain", .frames = vampire_sets.frames, .make = drain, .w = w, .h = h },
    .{ .name = "set_drain2", .frames = vampire_sets.frames, .make = drain2, .w = w, .h = h },
};
