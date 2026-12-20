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
        }
        for (rake_cuts, rake_lines, 0..) |cut, line, k| {
            const age = vampire_sets.since(t, cut) orelse continue;
            const x0 = mob_x + line[0];
            const x1 = mob_x + line[1];
            bleed(c.*, x0, x1, gy, age, k, if (k == 2) 1.5 else 1.0, knock - knock_at[k]);
        }
    }
    return out;
}

// where each rake opened the crab's near side (x from and to, from the crab's middle)
const rake_lines = [_][2]f64{ .{ -11, -4 }, .{ -12, -5 }, .{ -14, -2 } };
// the crab's knock back once each rake landed (the jets leave from where it stood then)
const knock_at = [_]f64{ 2.5, 5, 10 };

/// blood out of the cuts themselves: beads well up along the cut on the crab's near side,
/// then spurt out of it in short jets toward the vampire and up, fall and fleck the grass;
/// a thin run trickles down the shell into a pool
fn bleed(c: Canvas, x0: f64, x1: f64, gy_: f64, age: usize, k: usize, power: f64, moved: f64) void {
    const top = gy_ - 18;
    const spots = 4;
    for (0..spots) |i| {
        const u = (float(i) + 0.5) / spots;
        const x = vampire_sets.lerp(x0, x1, u);
        const y = vampire_sets.lerp(top, gy_ - 5, u);
        if (age >= 1 and age < 4) {
            c.put(x, y, .red);
            c.put(x + 1, y + 1, .wine);
            if (age == 1) c.put(x - 1, y, .snow);
        }
        if (age >= 2 and i % 2 == 0 and age < 30) {
            const run = @min(float(age - 2) * 0.5, @min(6, gy_ - y - 1));
            var d: f64 = 0;
            while (d < run) : (d += 1) c.put(x, y + d, if (d + 1 >= run) .red else .wine);
        }
        const jet_age = vampire_sets.since(age, 1 + i % 2) orelse continue;
        if (jet_age > 22 or (i == 3 and k < 2)) continue;
        const dir = -2.0 - form_fx.noise(i, k + 3) * 0.9;
        const count = 3 + @as(usize, @intFromFloat(power * 2));
        const seed = k * 31 + i * 7 + 2;
        vampire_sets.spray(c, x - moved, y, gy_, jet_age, seed, count, dir, 1.25 * power);
    }
    if (age > 3) vampire_sets.splat(c, x0 + 2, gy_ + 1, 1.2 + @min(2.0, float(age) * 0.05), age);
}

/// four talon cuts, longer than the crab
fn cut_marks(c: Canvas, from: [2]f64, to: [2]f64, bow: f64, age: usize) void {
    vampire_sets.talon_cuts(c, from, to, bow, age, 4);
}

/// a key of the leaping bite: from a strip frame on, the rig frame, the body's x and lift
const Key = struct { t: usize, frame: usize, x: f64, lift: f64 };

/// the body at a strip frame between two keys (eased), and the key's rig frame
fn along(keys: []const Key, t: usize) struct { frame: usize, x: f64, lift: f64, k: usize } {
    var k: usize = 0;
    while (k + 1 < keys.len and keys[k + 1].t <= t) k += 1;
    const a = keys[k];
    if (k + 1 == keys.len) return .{ .frame = a.frame, .x = a.x, .lift = a.lift, .k = k };
    const b = keys[k + 1];
    const u = float(t - a.t) / float(b.t - a.t);
    return .{
        .frame = a.frame,
        .x = vampire_sets.lerp(a.x, b.x, u),
        .lift = vampire_sets.lerp(a.lift, b.lift, u),
        .k = k,
    };
}

const crab_home: f64 = 118;
// a: the leap lands on the crab's shell, the hands grip it, the bite, a kick off back home
const cling_keys = [_]Key{
    .{ .t = 0, .frame = 0, .x = 40, .lift = 0 },
    .{ .t = 3, .frame = 1, .x = 38, .lift = 0 },
    .{ .t = 11, .frame = 2, .x = 40, .lift = 2 },
    .{ .t = 13, .frame = 2, .x = 70, .lift = 15 },
    .{ .t = 15, .frame = 2, .x = 96, .lift = 13 },
    .{ .t = 16, .frame = 3, .x = 106, .lift = 10 },
    .{ .t = 19, .frame = 4, .x = 107, .lift = 9 },
    .{ .t = 35, .frame = 6, .x = 104, .lift = 10 },
    .{ .t = 37, .frame = 6, .x = 84, .lift = 16 },
    .{ .t = 39, .frame = 6, .x = 64, .lift = 8 },
    .{ .t = 40, .frame = 7, .x = 58, .lift = 0 },
    .{ .t = 44, .frame = 8, .x = 58, .lift = 0 },
    .{ .t = 50, .frame = 9, .x = 58, .lift = 0 },
};
// b: up on spread wings, a dive head first, the bite in the air, pulled over, landing behind
const air_keys = [_]Key{
    .{ .t = 0, .frame = 0, .x = 34, .lift = 0 },
    .{ .t = 3, .frame = 1, .x = 32, .lift = 0 },
    .{ .t = 10, .frame = 2, .x = 36, .lift = 3 },
    .{ .t = 15, .frame = 3, .x = 66, .lift = 24 },
    .{ .t = 19, .frame = 4, .x = 86, .lift = 27 },
    .{ .t = 23, .frame = 5, .x = 110, .lift = 12 },
    .{ .t = 31, .frame = 6, .x = 118, .lift = 13 },
    .{ .t = 35, .frame = 6, .x = 140, .lift = 16 },
    .{ .t = 38, .frame = 7, .x = 152, .lift = 0 },
    .{ .t = 43, .frame = 8, .x = 152, .lift = 0 },
    .{ .t = 50, .frame = 9, .x = 152, .lift = 0 },
};

/// the leaping bite (heavy): coiled, a leap with afterimages and a cape of murk; a clings to
/// the shell by the hands and bites, b bites on the wing and is carried over; the crunch, a
/// gout out of the bite and the old wounds, the drops jump into the mouth and fill the shield
fn leap_bite(env: Env, comptime air: bool) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, if (air) "leap_air" else "leap_cling");
    const keys: []const Key = if (air) &air_keys else &cling_keys;
    const bite_at: usize = if (air) 23 else 19;
    const bite_end: usize = if (air) 31 else 35;
    const launch: usize = if (air) 10 else 11;
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(if (air) 16 else 15);
        const body = along(keys, t);
        var frame = body.frame;
        if (!air and t >= bite_at and t < bite_end) frame = 4 + (t / 2) % 2;
        const behind = air and t >= 36;
        const cx = body.x;
        const at = gy - body.lift;
        const face = cast.vampire.mark("face", frame, cx, at);
        const neck = cast.vampire.mark("neck", frame, cx, at);
        const mouth = [2]f64{ face.x + 2, face.y + 3 };
        const stand_face = cast.vampire.mark("face", 0, cx, at);
        const shield_x = cx + (face.x - stand_face.x) * 0.8;
        const shield_at = at + @max(0, face.y - stand_face.y) * 0.6;
        var drunk: f64 = 0;
        if (vampire_sets.since(t, bite_at)) |age| drunk = @min(3, float(age) / 5);
        if (t > 46) drunk = 3;

        // the crab: gripped and squashed (a), snatched up a little (b), then thrown or dropped
        var mob_x = crab_home;
        var mob_lift: f64 = 0;
        var hurt: ?usize = null;
        if (t >= bite_at and t < bite_end) hurt = (t / 3) % 3;
        if (!air and t >= 16 and t < bite_at) hurt = 0;
        if (vampire_sets.since(t, bite_end)) |age| {
            const u = @min(1, float(age) / 6);
            if (air) {
                mob_lift = if (age < 4) 6 * (1 - float(age) / 4) else 0;
            } else {
                mob_x = crab_home + vampire_sets.ease_out(u) * 22;
                mob_lift = @sin(u * std.math.pi) * 7;
            }
            if (age < 10) hurt = 2;
        } else if (air and t >= bite_at) mob_lift = @min(6, float(t - bite_at) * 1.5);
        const dark = vampire_sets.lerp(0.1, 0.55, float(t -| bite_at) / 18);

        vampire_sets.shield(c.*, shield_x, shield_at, drunk, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, @max(2, 6 - body.lift / 5));
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = mob_x,
            .gy = gy,
            .lift = mob_lift,
            .hurt = hurt,
            .flash = t == bite_at,
            .dark = dark,
        });
        if (t < bite_at) for (0..2) |k| vampire_sets.wound(
            c.*,
            mob_x - 6 + float(k) * 6,
            gy - mob_lift - 8,
            gy,
            t,
            k,
        );

        // the coil: motes drawn into the body, the eyes lit, the cape stirring the grass
        if (t >= 3 and t < launch) {
            const u = float(t - 3) / float(launch - 3);
            for (0..7) |k| {
                const a = float(k) / 7 * std.math.tau + float(t) * 0.5;
                const r = 16 * (1 - u) + 3;
                const color: palette.Color = if (k % 3 == 0) .red else .navy;
                c.put(cx + @cos(a) * r, gy - 10 + @sin(a) * r * 0.6, color);
            }
        }
        if (vampire_sets.since(t, launch)) |age| vampire_sets.dust(c.*, keys[1].x + 2, gy, age, 9);

        // the flight: afterimages and murk behind, wing streaks for b
        const flying = t >= launch and t < (if (air) 38 else 16);
        const flying_back = !air and t >= 35 and t < 40;
        if (flying or flying_back) {
            for (1..3) |k| {
                if (t < launch + k * 2) continue;
                const was = along(keys, t - k * 2);
                if (@abs(was.x - cx) + @abs(was.lift - body.lift) < 5) continue;
                const color: palette.Color = if (k == 1) .purple else .navy;
                const keep: f64 = if (k == 1) 0.85 else 0.5;
                form_fx.ghost(c.*, cast.vampire, was.frame, was.x, gy - was.lift, color, keep);
            }
            const prev = along(keys, t -| 3);
            vampire_sets.murk(c.*, prev.x - 3, gy - prev.lift - 10, 3, 2, 0.4, float(t));
            if (air) for (0..3) |k| {
                const seed = t * 3 + k;
                const fx = cx - 6 - form_fx.noise(seed, 1) * 14;
                const fy = at - 18 + form_fx.noise(seed, 2) * 10;
                c.put(fx, fy, .navy);
                c.put(fx + 1, fy, if (k == 0) .purple else .ink);
            };
        }

        try cast.vampire.put(env.arena, c.*, frame, cx, at, .{ .flip = behind });
        if (t >= 3 and t < launch) vampire_sets.eyes_flare(c.*, cast.vampire, frame, cx, at, t);

        // the grip (a): talons dig in with snow scratches on the shell
        if (!air) if (vampire_sets.since(t, 16)) |age| if (age < 3) {
            vampire_sets.hit(c.*, mob_x - 8, gy - 16, age, true);
            vampire_sets.dust(c.*, mob_x, gy, age, 12);
        };
        if (!air and t >= 16 and t < bite_end) for (0..2) |k| {
            const hand = cast.vampire.mark(if (k == 0) "hand" else "hand_l", frame, cx, at);
            c.put(hand.x + 1, hand.y + 1, .snow);
            c.put(hand.x + 2, hand.y + 2, .pink);
        };

        if (vampire_sets.since(t, bite_at)) |age| {
            const bite_x = mouth[0] + 3;
            const bite_y = mouth[1] + 1;
            if (age < 3) crunch(c.*, bite_x, bite_y, age);
            if (age < 12) {
                const dir: f64 = if (air) -0.4 else -2.3;
                vampire_sets.spray(
                    c.*,
                    bite_x,
                    bite_y,
                    gy,
                    age,
                    41,
                    10,
                    dir,
                    if (air) 2.4 else 1.8,
                );
                vampire_sets.gout(c.*, bite_x + 1, bite_y, gy, age, 9, 1.0);
            }
            if (t < bite_end) {
                vampire_sets.eyes_flare(c.*, cast.vampire, frame, cx, at, t);
                var d: usize = 0;
                while (d < 4) : (d += 1) {
                    const u = @mod(float(age) * 0.22 + float(d) * 0.25, 1.0);
                    vampire_sets.drop_home(
                        c.*,
                        .{ bite_x + 3, bite_y + 4 },
                        mouth,
                        u,
                        3 + float(d),
                    );
                }
            }
            if (age > 4 and age < 30) chin_drip(c.*, mouth, age);
            var p: usize = 5;
            while (p <= 15) : (p += 5) if (vampire_sets.since(age, p)) |pa| vampire_sets.pop(
                c.*,
                neck.x + 2,
                neck.y + 6,
                pa,
            );
        }
        if (vampire_sets.since(t, bite_end)) |age| {
            if (age < 2) vampire_sets.hit(c.*, mob_x - 4, gy - mob_lift - 12, age, false);
            if (age >= 6 or air) if (vampire_sets.since(age, if (air) 4 else 6)) |landed| {
                vampire_sets.dust(c.*, mob_x, gy, landed, 10);
                for (0..2) |k| vampire_sets.wound(
                    c.*,
                    mob_x - 6 + float(k) * 6,
                    gy - 8,
                    gy,
                    t,
                    k + 2,
                );
            };
        }
        if (vampire_sets.since(
            t,
            if (air) 38 else 40,
        )) |age| vampire_sets.dust(c.*, cx, gy, age, 8);
        vampire_sets.shield(c.*, shield_x, shield_at, drunk, t, .front);
    }
    return out;
}

fn leap_cling(env: Env) ![]Canvas {
    return leap_bite(env, false);
}

fn leap_air(env: Env) ![]Canvas {
    return leap_bite(env, true);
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
/// longer reach, twice the drops, flown nearly straight into the claws' cups, which clench on
/// each catch
fn drain_strip(env: Env, comptime level: u2) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, if (level == 1) "drain" else "drain2");
    const keys = comptime vampire_sets.timeline(&.{
        .{ 0, 3 }, .{ 1, 3 }, .{ 2, 4 }, .{ 3, 4 }, .{ 4, 4 }, .{ 5, 4 }, .{ 6, 4 },
        .{ 3, 4 }, .{ 4, 4 }, .{ 5, 4 }, .{ 6, 4 }, .{ 7, 3 }, .{ 8, 3 }, .{ 9, 1 },
    });
    const flow_from = 7;
    const flow_to = 46;
    const every: usize = if (level == 1) 13 else 9;
    const spawn: usize = if (level == 1) 3 else 4;
    const flight: usize = if (level == 1) 13 else 10;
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
        vampire_sets.fx_shadow(c.*, cx, gy, if (level == 1) 6 else 4);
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
        if (flowing) vampire_sets.eyes_flare(c.*, cast.vampire, frame, cx, gy, t);
        const hands = [2][]const u8{ "hand", "hand_l" };
        for (hands[0..level], 0..) |name, side| {
            const hand = cast.vampire.mark(name, frame, cx, gy);
            const neck = cast.vampire.mark("neck", frame, cx, gy);
            const lowered = hand.y > neck.y + 7;
            const chest = [2]f64{ neck.x + 3, neck.y + 4 };
            const palm = if (lowered) chest else [2]f64{ hand.x + 2, hand.y };
            const claw_root = [2]f64{ palm[0] + 2, palm[1] + float(side) * 5 - 2 };
            const claw_to = [2]f64{ mob_x - 2, gy - 9 };
            const clawed = level == 2 and flowing and !lowered;
            const cup = if (clawed) claw_cup(claw_root, claw_to) else palm;
            var caught: ?usize = null;
            var born: usize = flow_from + side;
            while (born < flow_to) : (born += spawn) {
                const age = vampire_sets.since(t, born) orelse break;
                if (age >= flight and age < flight + 4) {
                    caught = if (caught) |c_age| @min(c_age, age - flight) else age - flight;
                }
                if (age > flight) continue;
                const k = born / spawn;
                const from = sources[k % sources.len];
                const lift = if (level == 1)
                    3 + form_fx.noise(k, side) * 7
                else
                    float(6 - side * 9) + form_fx.noise(k, side) * 2;
                const u = float(age) / float(flight);
                vampire_sets.drop_home(
                    c.*,
                    .{ from[0] + shake, from[1] },
                    cup,
                    if (level == 1) vampire_sets.ease_in(u) else u,
                    lift,
                );
            }
            if (!flowing or lowered) continue;
            if (level == 2) {
                blood_claw(c.*, claw_root, claw_to, t + side * 3, caught);
                if (caught) |age| catch_splash(c.*, cup, age);
                continue;
            }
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

const claw_reach: f64 = 8;

/// where level 2's drops land: between the talons, a third of their reach out
fn claw_cup(palm: [2]f64, toward: [2]f64) [2]f64 {
    const base = std.math.atan2(toward[1] - palm[1], toward[0] - palm[0]);
    return .{ palm[0] + @cos(base) * claw_reach * 0.4, palm[1] + @sin(base) * claw_reach * 0.4 };
}

/// a drop caught in the cup: a snow flash, a ring of pink flung out, a red bead left a frame
fn catch_splash(c: Canvas, at: [2]f64, age: usize) void {
    if (age == 0) c.put(at[0], at[1], .snow);
    const r = 1.5 + float(age) * 1.2;
    for (0..6) |k| {
        const a = float(k) / 6 * std.math.tau + float(age);
        if (age > 2 and k % 2 == 0) continue;
        c.put(at[0] + @cos(a) * r, at[1] + @sin(a) * r * 0.7, if (age < 2) .pink else .red);
    }
    if (age < 2) c.put(at[0], at[1] + 1, .red);
}

/// level 2's hand: three hooked talons of blood, twice the hand's size, spread open from the
/// palm toward the mob, breathing in length, lit on top and at the tips, a dark ring round the
/// hand; a catch (`caught`: frames since the last drop landed) clenches them in for 2 frames
fn blood_claw(c: Canvas, palm: [2]f64, toward: [2]f64, t: usize, caught: ?usize) void {
    const base = std.math.atan2(toward[1] - palm[1], toward[0] - palm[0]);
    const clench: f64 = if (caught) |age| (if (age < 2) 0.45 else 0) else 0;
    const reach = claw_reach + float(t % 6) / 2 - clench * 4;
    const r = 3 + float(t % 4) * 0.5;
    var a: f64 = 0;
    while (a < std.math.tau) : (a += 0.35) {
        if (!Canvas.keep_at(palm[0] + @cos(a) * r, palm[1], 0.6)) continue;
        c.put(palm[0] + @cos(a) * r, palm[1] + @sin(a) * r * 0.8, .wine);
    }
    for (0..3) |k| {
        const spread = (float(k) - 1) * (0.8 - clench);
        var s: f64 = 1;
        while (s <= reach) : (s += 0.5) {
            const u = s / reach;
            const hook = (float(k) - 1) * u * u * -0.9 * (1 + clench * 2);
            const bend = spread * (1 - 0.25 * u) + hook + u * u * 0.2;
            const x = palm[0] + @cos(base + bend) * s;
            const y = palm[1] + @sin(base + bend) * s;
            const root: palette.Color = if (u < 0.3) .wine else .red;
            const lit: palette.Color = if (u > 0.6) .pink else root;
            const color: palette.Color = if (u > 0.85) .snow else lit;
            c.put(x, y, color);
        }
    }
    c.put(palm[0], palm[1], .snow);
}

fn drain(env: Env) ![]Canvas {
    return drain_strip(env, 1);
}

fn drain2(env: Env) ![]Canvas {
    return drain_strip(env, 2);
}

const shield_frames = 84;

/// the blood shield alone, as agreed 2026-12-04/05: drained drops feed it (a stack each, the
/// sphere swells with a pop), a crab's jab from behind lands on it: the shield flares, one
/// stack bursts off in shards and the jab is softened; then it thins and shrinks as it fades
fn shield_strip(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "drain");
    const keys = comptime blk: {
        var k: [shield_frames]u8 = undefined;
        for (&k, 0..) |*f, t| f.* = switch (t) {
            0...3 => 0,
            4...6 => 1,
            7...34 => 2 + @as(u8, @intCast((t / 4) % 2)),
            35...38 => 7,
            39...42 => 8,
            else => 9,
        };
        break :blk k;
    };
    const fed = [_]usize{ 12, 18, 24, 30 };
    const jab_at = 50;
    const out = try env.arena.alloc(Canvas, shield_frames);
    const cx: f64 = 92;
    const mob_x: f64 = 160;
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(17);
        const frame = keys[t];
        var stacks: f64 = 0;
        for (fed) |f| {
            if (vampire_sets.since(t, f)) |age| stacks += @min(1, float(age) / 3);
        }
        if (vampire_sets.since(t, jab_at)) |age| stacks -= @min(1, float(age) / 2);
        if (vampire_sets.since(t, jab_at + 10)) |age| stacks -= @min(1.6, float(age) * 0.07);
        const flare = if (vampire_sets.since(t, jab_at)) |age| age < 3 else false;

        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = mob_x,
            .gy = gy,
            .dark = @min(0.4, float(t -| 7) / 60),
            .hurt = if (t >= 7 and t < 35 and (t / 4) % 3 == 0) 0 else null,
        });
        for (0..2) |k| vampire_sets.wound(c.*, mob_x - 6 + float(k) * 6, gy - 9, gy, t, k);

        // the jabbing crab walks in from behind, jabs into the shield, is held off
        const jab_frame: usize = switch (t) {
            0...jab_at - 5 => 0,
            jab_at - 4...jab_at - 1 => 1,
            jab_at...jab_at + 3 => 2,
            else => 3,
        };
        const walk_in = vampire_sets.ease_out(float(t) / float(jab_at - 4));
        const back_off = if (vampire_sets.since(
            t,
            jab_at,
        )) |age| vampire_sets.ease_out(float(age) / 6) * 6 else 0;
        const jab_x = vampire_sets.lerp(16, cx - 33, walk_in) - back_off;
        vampire_sets.fx_shadow(c.*, jab_x, gy, 7);
        try cast.jab.put(
            env.arena,
            c.*,
            jab_frame,
            jab_x,
            gy,
            .{ .flip = false, .recolor = if (flare) .snow else null },
        );

        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        const hand = cast.vampire.mark("hand", frame, cx, gy);
        const neck = cast.vampire.mark("neck", frame, cx, gy);
        if (t >= 7 and t < 33) {
            var d: usize = 0;
            while (d < 3) : (d += 1) {
                const u = @mod(float(t - 7) * 0.12 + float(d) / 3, 1.0);
                vampire_sets.drop_home(
                    c.*,
                    .{ mob_x - 6, gy - 10 },
                    .{ hand.x + 2, hand.y },
                    vampire_sets.ease_in(u),
                    4 + float(d) * 2,
                );
            }
        }
        for (fed) |f| if (vampire_sets.since(t, f)) |age| vampire_sets.pop(
            c.*,
            neck.x + 2,
            neck.y + 6,
            age,
        );
        if (vampire_sets.since(t, jab_at)) |age| {
            const r = 9 + 1.5 * 4;
            const hit_x = cx - r;
            const hit_y = gy - 11;
            if (age < 3) vampire_sets.hit(c.*, hit_x, hit_y, age, true);
            if (age < 9) for (0..10) |k| {
                const a = std.math.pi + (form_fx.noise(k, 3) - 0.5) * 2.2;
                const d = 2 + float(age) * (1.2 + form_fx.noise(k, 5));
                const color: palette.Color = switch (age) {
                    0...2 => .snow,
                    else => if (k % 2 == 0) .pink else .red,
                };
                c.put(hit_x + @cos(a) * d, hit_y + @sin(a) * d + float(age * age) * 0.05, color);
            };
            if (age < 4) form_fx.loop(c.*, cx, hit_y, r + 1, (r + 1) * 1.08, .pink, 4, float(t));
        }
        vampire_sets.shield(c.*, cx, gy, stacks, t, .front);
    }
    return out;
}

const w = vampire_sets.side_w;
const n_frames = vampire_sets.frames;
const h = vampire_sets.side_h;

pub const strips = [_]FormStrip{
    .{ .name = "set_shield", .frames = shield_frames, .make = shield_strip, .w = w, .h = h },
    .{ .name = "set_rake", .frames = vampire_sets.frames, .make = rake, .w = w, .h = h },
    .{ .name = "set_leap_cling", .frames = n_frames, .make = leap_cling, .w = w, .h = h },
    .{ .name = "set_leap_air", .frames = n_frames, .make = leap_air, .w = w, .h = h },
    .{ .name = "set_drain", .frames = vampire_sets.frames, .make = drain, .w = w, .h = h },
    .{ .name = "set_drain2", .frames = vampire_sets.frames, .make = drain2, .w = w, .h = h },
};
