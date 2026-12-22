//! the light hand: the plates open, a hand taller than he is grows out, swats once and folds up

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const anvil = @import("anvil.zig");

const float = anvil.float;
const ground = anvil.ground;
const Key = cyborg_ideas.Key;
const move = "bare_pn_hand";

const keys = [_]Key{
    .{ .move = "idle", .frame = 0, .hold = 8 },
    .{ .move = move, .frame = 0, .hold = 9 },
    .{ .move = move, .frame = 1, .hold = 13, .go = -3, .out = .cubic },
    .{ .move = move, .frame = 2, .hold = 12, .go = -3, .out = .cubic },
    .{ .move = move, .frame = 3, .hold = 3, .go = 10 },
    .{ .move = move, .frame = 4, .hold = 12, .go = 7, .out = .quart },
    .{ .move = move, .frame = 5, .hold = 17, .go = -2 },
    .{ .move = move, .frame = 6, .hold = 12 },
    .{ .move = "idle", .frame = 0, .hold = 14 },
    .{ .move = "idle", .frame = 1, .hold = 20 },
};
const open_at = cyborg_ideas.start_of(&keys, 1);
const grow_at = cyborg_ideas.start_of(&keys, 2);
const wind_at = cyborg_ideas.start_of(&keys, 3);
const swat_at = cyborg_ideas.start_of(&keys, 4);
const fold_at = cyborg_ideas.start_of(&keys, 6);
const home_at = cyborg_ideas.start_of(&keys, 7);
const idle_at = cyborg_ideas.start_of(&keys, 8);
const crossing = 5;
const reach = 128;

const light = [_]anvil.Color{ .snow, .sand, .orange, .wine };

const mobs = [3]struct { x: f64, late: usize, flight: anvil.Flight }{
    .{ .x = 92, .late = 2, .flight = .{ .from = 104, .to = 134, .high = 15, .long = 17 } },
    .{ .x = 112, .late = 2, .flight = .{ .from = 116, .to = 150, .high = 29, .long = 25 } },
    .{ .x = 133, .late = 3, .flight = .{ .from = 137, .to = 200, .high = 20, .long = 20 } },
};

/// where the hand is, how big, how far its fingers are shut and how much it is smeared
const Glove = struct { at: [2]f64, size: f64, shut: f64 = 0, lean: f64 = 0, smear: f64 = 0 };

fn glove(t: usize, shoulder: [2]f64) ?Glove {
    const behind: [2]f64 = .{ shoulder[0] - 21, ground - 21 };
    if (t < grow_at) return null;
    if (t < swat_at) {
        const u = anvil.eased(.cubic, t, grow_at, 11);
        const back = anvil.eased(.cubic, t, wind_at, 9);
        return .{
            .at = .{
                anvil.mix(shoulder[0] - 8, behind[0], u) - 5 * back,
                anvil.mix(shoulder[1], behind[1], u) + 7 * back,
            },
            .size = 0.3 + 0.7 * u,
            .shut = 1 - u,
            .lean = -0.3 - 0.5 * back,
        };
    }
    const u = anvil.eased(.cubic, t, swat_at, crossing);
    const from: [2]f64 = .{ behind[0] - 5, ground - 14 };
    if (t < fold_at) return .{
        .at = .{ anvil.mix(from[0], reach, u), ground - 15 },
        .size = 1.15,
        .lean = anvil.mix(-0.8, 0.45, u),
        .smear = 1 - anvil.part(t, swat_at + 3, 6),
    };
    const f = anvil.part(t, fold_at, 14);
    if (f >= 1) return null;
    const home = f * f * (3 - 2 * f);
    return .{
        .at = .{
            anvil.mix(reach, shoulder[0] + 9, home),
            anvil.mix(ground - 15, shoulder[1], home) - 9 * @sin(f * std.math.pi),
        },
        .size = anvil.mix(1.15, 0.3, home),
        .shut = @min(1, f * 1.8),
        .lean = 0.45 * (1 - f),
    };
}

pub fn draw(cast: anvil.Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(52, &keys);
    for (out, 0..) |c, t| {
        const pose = poses[t];
        if (anvil.since(t, swat_at)) |age| grooves(c, 36, age);
        const acting = t >= open_at and t < idle_at;
        const mark = cast.rig(pose.move).mark("paul", pose.frame, pose.x, ground);
        const shoulder: [2]f64 = .{ @round(mark.x), @round(mark.y) };
        const big = if (acting) glove(t, shoulder) else null;
        if (big) |hand| anvil.glow(c, hand.at[0], 25 * hand.size, .sand, t);
        for (mobs, 0..) |own, k| {
            var mob: anvil.Mob = .{ .x = own.x };
            if (anvil.since(t, swat_at + own.late)) |age| {
                anvil.hurl(&mob, age, own.flight);
                if (age < 2) mob.solid = .snow;
                anvil.puff(c, age, .{ own.x, ground + 1 }, k + 4, .{ .push = 3, .size = 5 });
                anvil.scatter(c, age, .{ own.x, ground - 4 }, k + 14, .{
                    .count = 4,
                    .angle = -0.8,
                    .speed = 3.6,
                });
            }
            if (mob.x < 190) anvil.mob(c, cast, t + k * 4, mob);
        }
        if (acting) {
            const back = big != null and t < swat_at;
            if (back) sleeve(c, shoulder, big.?);
            if (back) palm_of(c, big.?, t);
            _ = anvil.man(c, cast, pose, .{});
            var near = anvil.polar(shoulder, 0.9, 5);
            if (big) |hand| near = anvil.polar(shoulder, std.math.atan2(
                hand.at[1] - shoulder[1],
                hand.at[0] - shoulder[0],
            ), 5);
            if (big != null and !back) sleeve(c, shoulder, big.?);
            plates(c, near, t);
            if (big == null) anvil.machine(c, shoulder, near, .{});
            if (big != null and !back) palm_of(c, big.?, t);
        } else cyborg_ideas.body(c, cast, pose, null);
        if (anvil.since(t, swat_at + 2)) |age| {
            anvil.rays(c, .{ 100, ground - 14 }, age, 13, &light, 2);
            if (age > 1) anvil.rays(c, .{ 126, ground - 14 }, age - 2, 11, &light, 6);
        }
        if (anvil.since(t, home_at - 2)) |age| anvil.rays(c, shoulder, age, 5, &light, 3);
    }
}

// a wrist of light, thin at him and wide at the hand
fn sleeve(c: Canvas, from: [2]f64, hand: Glove) void {
    const angle = std.math.atan2(hand.at[1] + 6 - from[1], hand.at[0] - from[0]);
    const long = std.math.hypot(hand.at[0] - from[0], hand.at[1] + 6 - from[1]);
    var d: f64 = 3;
    while (d < long) : (d += 0.5) {
        const p = anvil.polar(from, angle, d);
        const half = 1.4 + 3.4 * hand.size * (d / long) * (d / long);
        var s = -half - 1;
        while (s <= half + 1) : (s += 0.5) {
            const e = @abs(s) - half;
            const color: anvil.Color = pick: {
                if (e > 0) break :pick .wine;
                if (e > -1.2) break :pick .orange;
                if (e > -2.2) break :pick .sand;
                break :pick .snow;
            };
            c.put(p[0] - @sin(angle) * s, p[1] + @cos(angle) * s, color);
        }
    }
}

/// four fingers and a thumb of light; as it folds they roll in one after the other
fn palm_of(c: Canvas, hand: Glove, t: usize) void {
    if (hand.smear > 0.05) for (0..4) |k| {
        const y = hand.at[1] - 15 + float(k) * 8;
        const long = 66 * hand.smear * (0.75 + 0.35 * anvil.noise(k, 3));
        const root: [2]f64 = .{ hand.at[0] + 2, y };
        anvil.blade(c, root, anvil.left, long, 8.5, .orange);
        anvil.blade(c, root, anvil.left, long * 0.8, 5.5, .sand);
        anvil.blade(c, root, anvil.left, long * 0.55, 3, .snow);
    };
    const s = hand.size;
    for (light, 0..) |_, step| {
        const tone = light.len - 1 - step;
        const thin = float(step) * 1.1;
        for (0..5) |k| {
            const thumb = k == 4;
            const shut = std.math.clamp(hand.shut * 2 - float(k) * 0.25, 0, 1);
            const a = anvil.up + hand.lean + if (thumb) 1.15 else (float(k) - 1.5) * 0.2;
            const side = if (thumb) 5 * s else (float(k) - 1.5) * 4.6 * s;
            const root: [2]f64 = .{
                hand.at[0] + side * @cos(hand.lean),
                hand.at[1] + side * @sin(hand.lean) + if (thumb) 4 * s else -3 * s,
            };
            const full: f64 = if (thumb) 11 else ([4]f64{ 13, 17, 16, 12 })[k];
            const long = full * s * (1 - 0.8 * shut) + 0.6 * @sin(float(t) * 0.8 + float(k));
            const r = 3.3 * s - thin * @max(0.5, s);
            if (r <= 0.3) continue;
            var d: f64 = 0;
            while (d <= long) : (d += 0.7) {
                const bend = if (d > long * 0.55) hand.lean * 0.25 else 0;
                const p = anvil.polar(root, a + bend, d);
                c.disc(p[0], p[1], r * (1 - 0.18 * d / @max(1, long)), light[tone], 1);
            }
        }
        const r = 9.4 * s - thin * @max(0.5, s) * if (tone == 0) @as(f64, 1.9) else 1;
        if (r > 0) c.disc(hand.at[0], hand.at[1] + 3 * s, r, light[tone], 1);
    }
    // the joints stay dark, it is a machine's hand
    if (s > 0.8 and hand.smear < 0.5) for (0..4) |k| {
        const side = (float(k) - 1.5) * 4.6 * s;
        const x = hand.at[0] + side * @cos(hand.lean);
        const y = hand.at[1] + side * @sin(hand.lean) - 5 * s;
        c.line(x - 1, y, x + 1, y, &.{.orange});
        c.line(x - 2, y + 10, x + 1, y + 10, &.{.sand});
    };
}

const plate = Canvas.rows(&.{ ".kkkk", "ksipk", "kiipk", "kkkk." });

// the arm's shell stands off it on all sides while the light is out
fn plates(c: Canvas, at: [2]f64, t: usize) void {
    const out = 5 * (anvil.eased(.cubic, t, open_at, 6) - anvil.eased(.cubic, t, home_at - 3, 4));
    if (out < 0.5) return;
    const shiver: f64 = if (t < swat_at and t % 4 < 2) 0.6 else 0;
    for (0..4) |k| {
        const a = float(k) * std.math.pi / 2.0 + 0.78;
        const p = anvil.polar(at, a, out + 1.5 + shiver);
        anvil.turned(c, plate, p, .{ .angle = @round(a / 0.78) * 0.78 });
    }
    c.disc(at[0], at[1], 2.4, .sand, 1);
    c.disc(at[0], at[1], 1.4, .snow, 1);
}

// four furrows where the fingertips went, still hot at first
fn grooves(c: Canvas, from: f64, age: usize) void {
    if (age > 52) return;
    const long = (reach - from + 8) * @min(1, float(age + 1) / crossing);
    for (0..4) |k| {
        const y = ground - 2 + float(k) * 3;
        var x = from + float(k * 5);
        while (x < from + long - float(k * 3)) : (x += 1) {
            const cell: usize = @intFromFloat(x / 3);
            if (anvil.noise(cell, k) > @min(0.8, 1.6 - float(age) / 32)) continue;
            const hot = age < 9 + @as(usize, @intFromFloat(x / 14));
            c.put(x, y, pick: {
                if (hot and age < 5) break :pick .sand;
                if (hot) break :pick .orange;
                break :pick .wine;
            });
            if (cell % 2 == 0) c.put(x, y - 1, if (hot) .rust else .lime);
        }
    }
}
