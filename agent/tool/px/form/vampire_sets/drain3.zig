//! the drain's level 3 finishers for px page: the grip, the chalice, the red rain (three ideas)

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../Canvas.zig");
const Env = @import("../Env.zig");
const FormStrip = @import("../Strip.zig");
const form_fx = @import("../fx.zig");
const ink = @import("vampire_ink");
const vampire_sets = @import("../vampire_sets.zig");

const Cast = vampire_sets.Cast;
const float = form_fx.float;
const gy = vampire_sets.side_ground;
const frames = 72;
const cx: f64 = 44;
// the drained crab, and the ones beside it the wider finishers reach
const mob_x: f64 = 112;
const far_x: f64 = 150;
const last_x: f64 = 184;
const flow_from = 7;
const flow_to = 30;
const flight = 9;

// the rig's frames (agent/workfiles/blender/vampire/sets.py drain3)
const Pose = enum(u8) {
    stand,
    rise,
    hover,
    hover_b,
    grip_wide,
    grip_shut,
    grip_wrung,
    cup_take,
    cup_drink,
    bloom,
    rain_lift,
    rain_lift_b,
    rain_down,
    settle,
};

const Key = struct { from: usize, pose: Pose };

// the drain as level 2 up to its full charge, then the finisher's own keys
fn pose_at(keys: []const Key, t: usize) usize {
    var pose: Pose = switch (t) {
        0...2 => .stand,
        3...5 => .rise,
        else => if (t / 4 % 2 == 0) .hover else .hover_b,
    };
    for (keys) |key| if (t >= key.from) {
        pose = key.pose;
    };
    return @backingInt(pose);
}

fn wound_spot(x: f64, lift: f64, k: usize) [2]f64 {
    const spots = [3][2]f64{ .{ -7, -8 }, .{ -2, -11 }, .{ 3, -7 } };
    return .{ x + spots[k % 3][0], gy - lift + spots[k % 3][1] };
}

// drops out of the drained crab's wounds toward `to`, one every other frame
fn flow(c: Canvas, t: usize, to: [2]f64, until: usize) void {
    var born: usize = flow_from;
    while (born < until) : (born += 2) {
        const age = ink.since(t, born) orelse break;
        if (age > flight) continue;
        const u = float(age) / flight;
        const lift = 3 + ink.noise(born, 3) * 8;
        ink.drop_home(c, wound_spot(mob_x, 0, born / 2), to, ink.ease_in(u), lift);
    }
}

// the crab's hurt frame: `hard` while struck, the first while the drain jolts it
fn hurt_frame(struck: bool, hard: usize, jolts: bool) ?usize {
    if (struck) return hard;
    return if (jolts) 0 else null;
}

fn drained_share(t: usize) f64 {
    return @min(1, float(t -| flow_from) / float(flow_to - flow_from));
}

/// a the grip: threads of blood pull taut from both hands to the wounds, both fists snap shut
/// and the three wounds burst one after the other; the blood flies home
fn grip(env: Env) ![]Canvas {
    const cast = try Cast.load(env, "drain3");
    const shut = 37;
    const keys = [_]Key{
        .{ .from = 30, .pose = .grip_wide },  .{ .from = shut - 1, .pose = .grip_shut },
        .{ .from = 40, .pose = .grip_wrung }, .{ .from = 54, .pose = .grip_shut },
        .{ .from = 57, .pose = .settle },     .{ .from = 62, .pose = .stand },
    };
    const out = try env.arena.alloc(Canvas, frames);
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(14);
        const frame = pose_at(&keys, t);
        const burst = ink.since(t, shut);
        const fed = if (ink.since(t, 50)) |age| @min(2, float(age) / 4) else 0;
        const stacks = 3 * drained_share(t) + fed;
        const jolts = t >= flow_from and t / 4 % 3 == 0;
        const reels = t >= shut and t < shut + 12;
        const back = if (burst) |age| ink.ease_out(@min(1, float(age) / 9)) * 14 else 0;
        const hop = if (burst) |age| @sin(@min(1, float(age) / 9) * std.math.pi) * 6 else 0;
        const taut = t >= 30 and t < shut;
        const shake: f64 = if ((t >= flow_from and t < shut) and t % 2 == 0) 1 else 0;
        const x = mob_x + back + shake - if (taut) @as(f64, 2) else 0;
        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 4);
        try vampire_sets.crab(c.*, env.arena, cast, t, .{
            .x = x,
            .gy = gy,
            .lift = hop,
            .pale = if (burst) |age| @min(0.75, 0.3 + float(age) / 20) else drained_share(t) * 0.3,
            .dark = drained_share(t) * 0.35,
            .hurt = hurt_frame(reels, 2, jolts),
            .flash = burst != null and burst.? < 2,
        });
        if (burst == null) for (0..3) |k| {
            const at = wound_spot(x, 0, k);
            ink.wound(c.*, at[0], at[1], gy, t, k);
        };
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        const hands = [2]@TypeOf(cast.vampire.mark("hand", frame, cx, gy)){
            cast.vampire.mark("hand", frame, cx, gy), cast.vampire.mark("hand_l", frame, cx, gy),
        };
        if (t >= flow_from and t < flow_to) {
            vampire_sets.eyes_flare(c.*, cast.vampire, frame, cx, gy);
            for (hands, 0..) |hand, side| {
                const root = [2]f64{ hand.x + 4, hand.y + float(side) * 5 - 2 };
                ink.blood_claw(c.*, root, .{ mob_x - 2, gy - 9 }, t + side * 3, null);
            }
        }
        flow(c.*, t, .{ hands[0].x + 8, hands[0].y }, flow_to);
        if (taut) {
            // three threads drawn tight, whiter the nearer the snap
            const pull = float(t - 30) / float(shut - 30);
            for (0..3) |k| {
                const hand = hands[k % 2];
                const at = wound_spot(x, 0, k);
                const from = [2]f64{ hand.x + 2, hand.y };
                vampire_sets.thread(c.*, from, at, 7 * (1 - pull) - 2, t * 3, pull > 0.6);
                c.disc(at[0], at[1], 1 + pull * 2.2, .red, 1);
                c.put(at[0] - 1, at[1] - 1, .pink);
            }
            vampire_sets.eyes_flare(c.*, cast.vampire, frame, cx, gy);
        }
        if (burst) |age| {
            if (age < 3) for (hands) |hand| ink.hit(c.*, hand.x + 2, hand.y, age, false);
            for (0..3) |k| {
                const late = ink.since(age, k * 3) orelse continue;
                const at = wound_spot(mob_x + 2 + float(k) * 3, 3, k);
                if (late < 4) ink.hit(c.*, at[0], at[1], late, true);
                if (late < 7) spikes(c.*, at, late, k);
                const dir = -std.math.pi / 2.0 + (float(k) - 1) * 0.75;
                ink.spray(c.*, at[0], at[1], gy, late, 61 + k, 13, dir, 2.0);
                if (late < 14) ink.gout(c.*, at[0], at[1], gy, late, 23 + k, 1.5);
            }
            if (age < 6) {
                const wide = 6 + float(age) * 5;
                const color: palette.Color = if (age < 3) .pink else .red;
                form_fx.loop(c.*, mob_x + 4, gy - 9, wide, wide * 0.7, color, 6, float(age));
            }
            for (0..7) |k| {
                const home = ink.since(age, 6 + k) orelse continue;
                if (home > flight) continue;
                const neck = cast.vampire.mark("neck", frame, cx, gy);
                const from = wound_spot(mob_x + 8, 8, k);
                const u = ink.ease_in(float(home) / flight);
                ink.drop_home(c.*, from, .{ neck.x + 3, neck.y + 5 }, u, 12 + float(k) * 2);
            }
        }
        if (ink.since(t, 50)) |age| ink.pop(c.*, cx + 2, gy - 14, age);
        vampire_sets.shield(c.*, cx, gy, stacks, t, .front);
    }
    return out;
}

// three spears of clotted blood out of a wound: out in two frames, held, then crumbling
fn spikes(c: Canvas, at: [2]f64, age: usize, seed: usize) void {
    const long = 15 * ink.ease_out(@min(1, float(age + 1) / 3));
    for (0..3) |k| {
        const a = -std.math.pi / 2.0 + (float(k) - 1) * 0.6 + (float(seed) - 1) * 0.5;
        const reach = long * (0.7 + ink.noise(k, seed + 3) * 0.5);
        for (0..@intFromFloat(reach * 2)) |n| {
            const s = float(n) / 2;
            const u = s / reach;
            if (age > 4 and ink.noise(n, k + seed) > 0.45) continue;
            const half = 1.6 * (1 - u);
            const x = at[0] + @cos(a) * s;
            const y = at[1] + @sin(a) * s;
            c.put(x + half, y, .wine);
            c.put(x - half, y, .red);
            const lit: palette.Color = if (u > 0.8) .snow else .pink;
            c.put(x, y, if (u > 0.55) lit else .red);
        }
    }
}

// the chalice's wave: a thick low ring of blood racing out over the ground, drops off its crest
fn flood(c: Canvas, reach: f64, age: usize) void {
    const old = age > 7;
    const flat = 0.22;
    const gaps: usize = if (old) 9 else 0;
    form_fx.loop(c, cx, gy, reach - 3, (reach - 3) * flat, .wine, gaps + 2, 0.3);
    form_fx.loop(c, cx, gy, reach, reach * flat, if (old) .wine else .red, gaps, 0);
    if (old) return;
    form_fx.loop(c, cx, gy - 1, reach, reach * flat, .red, 0, 0);
    form_fx.loop(c, cx, gy - 2, reach - 1, reach * flat, .pink, 7, float(age));
    for (0..22) |k| {
        const a = float(k) / 22 * std.math.tau;
        const high = 2 + ink.noise(k, age / 2) * (12 - float(age));
        const at = [2]f64{ cx + @cos(a) * reach, gy + @sin(a) * reach * flat - high };
        ink.drop(c, at[0], at[1], @cos(a), -0.4);
    }
}

// the goblet: crystal, a stem and a foot
const goblet = Canvas.rows(&.{
    "kWkkkkkkkbk",
    "kW.......bk",
    "kW.......bk",
    "kW.......bk",
    ".kW.....bk.",
    "..kWy.ybk..",
    "...kkWkk...",
    "....kyk....",
    "....kWk....",
    "...kkykk...",
    "..kWWyybk..",
    "...kkkkk...",
});
const bowl_widths = [_]usize{ 2, 5, 7, 7, 7 };

fn draw_goblet(c: Canvas, x: f64, y: f64, full: f64, t: usize) void {
    form_fx.stamp(c, goblet, x, y + 4, 1);
    // the blood in the bowl from its bottom up, the surface lit and swaying
    const filled: usize = @intFromFloat(@round(full * float(bowl_widths.len)));
    for (bowl_widths[0..filled], 0..) |wide, up| {
        for (0..wide) |k| {
            const top = up + 1 == filled;
            const lit = top and (k + t / 3) % 3 == 0;
            const deep: palette.Color = if (k + 1 == wide) .wine else .red;
            const color = if (lit) .pink else deep;
            const left = @round(x) - float(wide / 2);
            c.put(left + float(k), @round(y) + 3 - float(up), color);
        }
    }
}

/// b the chalice: the drops fill a crystal goblet hanging before him; full, he takes it and
/// drinks it down, it shatters, his shield leaps to its whole size and a wave of blood throws
/// every mob near him back
fn chalice(env: Env) ![]Canvas {
    const cast = try Cast.load(env, "drain3");
    const take = 30;
    const drink = 34;
    const bloom = 43;
    const keys = [_]Key{
        .{ .from = take, .pose = .cup_take }, .{ .from = drink, .pose = .cup_drink },
        .{ .from = bloom, .pose = .bloom },   .{ .from = 56, .pose = .settle },
        .{ .from = 61, .pose = .stand },
    };
    const out = try env.arena.alloc(Canvas, frames);
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(17);
        const frame = pose_at(&keys, t);
        const wave = ink.since(t, bloom);
        const swelled = if (wave) |age| 4 * ink.ease_out(@min(1, float(age) / 5)) else 0;
        const stacks = drained_share(t) + swelled;
        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 4);
        const reach = if (wave) |age| 12 + float(age) * 11 else 0;
        if (wave) |age| if (age < 11) flood(c.*, reach, age);
        for ([_]f64{ mob_x, far_x }, 0..) |home, k| {
            const struck_at = bloom + @as(usize, @intFromFloat((home - cx - 12) / 11));
            const struck = ink.since(t, struck_at);
            const u = if (struck) |age| @min(1, float(age) / 9) else 0;
            const reels = struck != null and struck.? < 13;
            const drains = k == 0 and t >= flow_from and t < flow_to;
            const shake: f64 = if (drains and t % 2 == 0) 1 else 0;
            const x = home + shake + ink.ease_out(u) * 26;
            const lift = @sin(u * std.math.pi) * 10;
            try vampire_sets.crab(c.*, env.arena, cast, t + k * 5, .{
                .x = x,
                .gy = gy,
                .lift = lift,
                .hurt = hurt_frame(reels, 2, drains and t / 4 % 3 == 0),
                .flash = struck != null and struck.? < 2,
                .pale = if (k == 0) drained_share(t) * 0.35 else 0,
                .dark = if (k == 0) drained_share(t) * 0.35 else 0,
            });
            if (k == 0) for (0..3) |n| {
                const at = wound_spot(x, lift, n);
                ink.wound(c.*, at[0], at[1], gy, t, n);
            };
            if (struck) |age| {
                if (age < 3) ink.hit(c.*, home - 8, gy - 9, age, true);
                if (age >= 9) ink.dust(c.*, x, gy, age - 9, 10);
            }
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        const hand = cast.vampire.mark("hand", frame, cx, gy);
        const face = cast.vampire.mark("face", frame, cx, gy);
        const hang = [2]f64{ cx + 25, gy - 32 + @sin(float(t) * 0.35) * 1.4 };
        if (t >= flow_from and t < flow_to) {
            vampire_sets.eyes_flare(c.*, cast.vampire, frame, cx, gy);
        }
        flow(c.*, t, .{ hang[0], hang[1] }, flow_to - 4);
        if (t >= flow_from - 2 and t < bloom) {
            const born = float(t + 2 - flow_from);
            const taken = ink.ease_in_out(@min(1, float(t -| take) / 4));
            const at_mouth = [2]f64{ face.x + 7, face.y - 2 };
            const in_hand = [2]f64{ hand.x + 5, hand.y - 5 };
            const held = if (t >= drink) at_mouth else in_hand;
            const x = ink.lerp(hang[0], held[0], taken);
            const y = ink.lerp(hang[1], held[1], taken);
            const left = if (t >= drink) 1 - float(t - drink) / float(bloom - drink) else 1;
            const share = drained_share(t + 2) * left;
            if (born < 3) {
                ink.pop(c.*, x, y + 3, @intFromFloat(born));
            } else draw_goblet(c.*, x, y, share, t);
            if (t + 1 >= flow_to and t < drink) {
                ink.hit(c.*, x - 3, y, (t + 1 - flow_to) % 3, false);
            }
            if (t >= drink) {
                // the gulps: beads run from the goblet into the mouth, one down the chin
                for (0..3) |k| {
                    const u = @mod(float(t - drink) * 0.3 + float(k) / 3, 1.0);
                    c.put(ink.lerp(x - 2, face.x + 1, u), y + 1 + u * 2, .red);
                }
                ink.chin_drip(c.*, .{ face.x + 2, face.y + 3 }, t - drink);
            }
        }
        if (wave) |age| {
            if (age < 11) for (0..12) |k| {
                const a = float(k) / 12 * std.math.tau + ink.noise(k, 8);
                const d = 2 + float(age) * (1 + ink.noise(k, 4));
                const colors = [_]palette.Color{ .snow, .pink, .sky };
                const y = gy - 30 + @sin(a) * d * 0.8 + float(age * age) * 0.09;
                c.put(cx + 9 + @cos(a) * d, y, colors[k % 3]);
            };
            for (0..3) |k| if (ink.since(age, k * 2)) |late| ink.pop(c.*, cx + 2, gy - 13, late);
            if (age < 12) vampire_sets.eyes_flare(c.*, cast.vampire, frame, cx, gy);
        }
        vampire_sets.shield(c.*, cx, gy, stacks, t, .front);
    }
    return out;
}

/// c the red rain: the drops gather in a ball of blood over his raised hands, it sails out over
/// the mobs, he throws both palms down and it comes down as rain, wounding every mob under it
fn rain(env: Env) ![]Canvas {
    const cast = try Cast.load(env, "drain3");
    const sail = 32;
    const break_at = 41;
    const rain_to = 60;
    const keys = [_]Key{
        .{ .from = 11, .pose = .rain_lift },           .{ .from = 20, .pose = .rain_lift_b },
        .{ .from = 26, .pose = .rain_lift },           .{ .from = sail, .pose = .rain_lift_b },
        .{ .from = break_at - 2, .pose = .rain_down }, .{ .from = 58, .pose = .settle },
        .{ .from = 63, .pose = .stand },
    };
    const homes = [_]f64{ mob_x, far_x, last_x };
    const out = try env.arena.alloc(Canvas, frames);
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(17);
        const frame = pose_at(&keys, t);
        const stacks = 2 * drained_share(t);
        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 4);
        const over = ink.ease_in_out(@min(1, float(t -| sail) / float(break_at - sail)));
        const ball = [2]f64{
            ink.lerp(cx + 11, far_x - 2, over),
            ink.lerp(gy - 48, gy - 66, over) - @sin(over * std.math.pi) * 4,
        };
        const falling = ink.since(t, break_at);
        // the rain's shade on the ground tells where it will fall
        if (t >= sail and t < rain_to) {
            form_fx.oval(c.*, ball[0], gy + 1, 46 * over, 7 * over, .green, 0.5);
        }
        for (homes, 0..) |home, k| {
            const drains = k == 0 and t >= flow_from and t < flow_to;
            const hit_at = break_at + 7 + k * 3;
            const struck = ink.since(t, hit_at);
            const wet = struck != null and t < rain_to + 4;
            const jolts = drains and t / 4 % 3 == 0;
            const shake: f64 = if ((drains or wet) and t % 2 == 0) 1 else 0;
            const soaked = if (struck) |age| @min(0.4, float(age) / 25) else 0;
            const x = home + shake;
            try vampire_sets.crab(c.*, env.arena, cast, t + k * 5, .{
                .x = x,
                .gy = gy,
                .hurt = hurt_frame(wet and t / 3 % 2 == 0, 1, jolts),
                .flash = struck != null and struck.? < 2,
                .pale = @max(soaked, if (k == 0) drained_share(t) * 0.3 else 0),
                .dark = @max(soaked, if (k == 0) drained_share(t) * 0.35 else 0),
            });
            for (0..3) |n| {
                const open = k == 0 or t >= hit_at + n * 4;
                const at = wound_spot(x, 0, n);
                if (open) ink.wound(c.*, at[0], at[1], gy, t, n + k);
                if (k == 0) continue;
                const age = ink.since(t, hit_at + n * 4) orelse continue;
                if (age < 3) ink.hit(c.*, at[0], at[1], age, n == 0);
            }
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        if (t >= flow_from and t < break_at + 6) {
            vampire_sets.eyes_flare(c.*, cast.vampire, frame, cx, gy);
        }
        flow(c.*, t, ball, flow_to);
        if (falling == null and t >= flow_from + 6) {
            const grown = @min(1, float(t - flow_from - 6) / 18);
            const beat: f64 = if (t % 6 < 2) 0.7 else 0;
            draw_ball(c.*, ball, 1.5 + 6 * grown + beat, t);
        }
        if (falling) |age| {
            if (age < 4) {
                ink.hit(c.*, ball[0], ball[1], age, true);
                const wide = float(age);
                form_fx.loop(c.*, ball[0], ball[1], 8 + wide * 9, 4 + wide * 2, .red, 6, wide);
            }
            shower(c.*, ball, age, rain_to - break_at);
        }
        vampire_sets.shield(c.*, cx, gy, stacks, t, .front);
    }
    return out;
}

// a ball of blood: wine rim, red body, a lit side, drops circling it
fn draw_ball(c: Canvas, at: [2]f64, r: f64, t: usize) void {
    c.disc(at[0], at[1], r, .wine, 1);
    c.disc(at[0] - 0.5, at[1] - 0.5, r - 1, .red, 1);
    c.disc(at[0] - r * 0.35, at[1] - r * 0.4, r * 0.3, .pink, 1);
    c.put(at[0] - r * 0.45, at[1] - r * 0.5, .snow);
    for (0..5) |k| {
        const a = float(k) / 5 * std.math.tau + float(t) * 0.35;
        const color: palette.Color = if (k % 2 == 0) .red else .wine;
        c.put(at[0] + @cos(a) * (r + 3), at[1] + @sin(a) * (r + 3) * 0.6, color);
    }
}

// the rain: streaks out of the burst ball spread over the mobs, a splash where each lands
fn shower(c: Canvas, ball: [2]f64, age: usize, lasts: usize) void {
    const falls = 8;
    const drops = 150;
    for (0..drops) |k| {
        const born = k * (lasts - falls) / drops;
        const own = ink.since(age, born) orelse continue;
        const spread = (ink.noise(k, 11) - 0.5) * 2;
        const land = [2]f64{ ball[0] + spread * 46, gy - 1 + ink.noise(k, 12) * 6 };
        const top = [2]f64{ ball[0] + spread * 30, ball[1] + ink.noise(k, 13) * 5 };
        if (own < falls) {
            const u = ink.ease_in(float(own) / falls);
            const x = ink.lerp(top[0], land[0], u);
            const y = ink.lerp(top[1], land[1], u);
            const long: usize = 2 + own / 2;
            for (0..long) |s| {
                const color: palette.Color = if (s == 0) .pink else .red;
                c.put(x - spread * float(s) * 0.3, y - float(s), color);
            }
            c.put(x - spread * float(long) * 0.3, y - float(long), .wine);
            if (k % 3 == 0) for (0..long - 1) |s| {
                c.put(x + 1, y - float(s), if (s == 0) .red else .wine);
            };
            continue;
        }
        const wet = own - falls;
        if (wet < 3) {
            const r = 1 + float(wet);
            c.put(land[0] - r, land[1] - float(2 - wet), .red);
            c.put(land[0] + r, land[1] - float(2 - wet), .pink);
        }
        if (k % 4 == 0) ink.splat(c, land[0], land[1], 1.6, wet);
    }
}

const w = vampire_sets.side_w;
const h = vampire_sets.side_h;

pub const strips = [_]FormStrip{
    .{ .name = "set_drain3_grip", .frames = frames, .make = grip, .w = w, .h = h },
    .{ .name = "set_drain3_chalice", .frames = frames, .make = chalice, .w = w, .h = h },
    .{ .name = "set_drain3_rain", .frames = frames, .make = rain, .w = w, .h = h },
};
