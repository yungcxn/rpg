//! knock: three taps on the shell, an ear laid to it, one short punch on the hollow spot

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const anvil = @import("anvil.zig");

const float = anvil.float;
const ground = anvil.ground;
const Key = cyborg_ideas.Key;
const move = "bare_pn_knock";
const stand = 96;

const keys = [_]Key{
    .{ .move = "idle", .frame = 0, .hold = 7 },
    .{ .move = move, .frame = 0, .hold = 6, .go = 2 },
    .{ .move = move, .frame = 1, .hold = 4 },
    .{ .move = move, .frame = 0, .hold = 7 },
    .{ .move = move, .frame = 1, .hold = 4 },
    .{ .move = move, .frame = 0, .hold = 7 },
    .{ .move = move, .frame = 1, .hold = 5 },
    .{ .move = move, .frame = 2, .hold = 15, .go = 2 },
    .{ .move = move, .frame = 3, .hold = 13, .go = -4, .out = .cubic },
    .{ .move = move, .frame = 4, .hold = 10, .go = 7, .out = .quart },
    .{ .move = move, .frame = 1, .hold = 6, .go = -2 },
    .{ .move = move, .frame = 5, .hold = 22, .go = -4 },
    .{ .move = "idle", .frame = 1, .hold = 12 },
    .{ .move = "idle", .frame = 0, .hold = 14 },
};
const near_at = cyborg_ideas.start_of(&keys, 1);
const taps = [3]usize{
    cyborg_ideas.start_of(&keys, 2),
    cyborg_ideas.start_of(&keys, 4),
    cyborg_ideas.start_of(&keys, 6),
};
const listen_at = cyborg_ideas.start_of(&keys, 7);
const coil_at = cyborg_ideas.start_of(&keys, 8);
const hit_at = cyborg_ideas.start_of(&keys, 9);
const idle_at = cyborg_ideas.start_of(&keys, 12);
// nothing happens at first; then the shell comes down
const falls_at = hit_at + 11;

const bare_ramp = [_]anvil.Color{ .ink, .wine, .wine, .pink, .peach };
const spot: [2]f64 = .{ stand - 7, ground - 9 };

const Plate = struct { rows: []const []const u8, at: [2]f64, land: [2]f64, turn: f64 };
const plates = [_]Plate{
    .{ .rows = Canvas.rows(&.{
        "...kkkkk...",
        ".kksoooukk.",
        "ksoouuoouuk",
        "koouwwuouwk",
        "kkkkkkkkkkk",
    }), .at = .{ 0, -14 }, .land = .{ 17, 2 }, .turn = 3 },
    .{ .rows = Canvas.rows(&.{
        ".kkkk.",
        "ksoouk",
        "kouuwk",
        "kouwwk",
        ".kuwk.",
        "..kk..",
    }), .at = .{ 8, -8 }, .land = .{ 27, 4 }, .turn = 2 },
    .{ .rows = Canvas.rows(&.{
        "..kkk.",
        ".kWybk",
        "kWyybk",
        "kybbnk",
        "kkbnk.",
        "..kk..",
    }), .at = .{ -10, -12 }, .land = .{ -14, 4 }, .turn = -2 },
    .{ .rows = Canvas.rows(&.{
        ".kkk.",
        "kWybk",
        "kybnk",
        ".kbnk",
        "..kk.",
    }), .at = .{ -7, -6 }, .land = .{ -4, 6 }, .turn = -1 },
    .{ .rows = Canvas.rows(&.{
        ".kkkk",
        "ksouk",
        "kouwk",
        "kkkk.",
    }), .at = .{ 3, -5 }, .land = .{ 8, 6 }, .turn = 1 },
};

pub fn draw(cast: anvil.Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(74, &keys);
    for (out, 0..) |c, t| {
        const pose = poses[t];
        ring_out(c, t);
        var mob: anvil.Mob = .{ .x = stand };
        for (taps, 0..) |at, k| if (anvil.since(t, at)) |age| if (age < 6) {
            mob.x += float(k + 1) * @exp(-float(age) / 2) * @cos(float(age) * std.math.pi);
            mob.lift = if (age < 2) float(k) * 0.7 else 0;
        };
        if (anvil.since(t, hit_at)) |age| {
            mob.x += 5 * anvil.eased(.cubic, t, hit_at, 4);
            mob.hurt = 0;
            if (age < 2) mob.solid = .snow;
            if (age >= 4 and t < falls_at) mob.x += if (age % 2 == 0) 0.6 else -0.6;
        }
        if (anvil.since(t, falls_at)) |age| {
            mob.solid = null;
            mob.ramp = &bare_ramp;
            mob.scale = 0.8;
            mob.lift = -1.5;
            mob.hurt = null;
            if (age > 8) mob.x += if (t % 3 == 0) 1 else 0;
            // and off it runs
            if (age > 24) mob.x += float((age - 24) * (age - 24)) * 0.16;
        }
        if (mob.x < 190) anvil.mob(c, cast, t, mob);
        if (t < falls_at) seams(c, mob.x, mob.lift, t);
        if (anvil.since(t, falls_at)) |age| shed(c, age);
        if (t < near_at or t >= idle_at) {
            cyborg_ideas.body(c, cast, pose, null);
        } else act(c, cast, pose, t);
        for (taps, 0..) |at, k| if (anvil.since(t, at)) |age| {
            anvil.rays(c, spot, age, 3.5 + float(k) * 1.6, &.{ .snow, .sand }, k);
        };
        if (anvil.since(t, hit_at)) |age| {
            if (age < 5) anvil.burst(c, .{ stand + 14, ground - 9 }, age, .{
                .long = 34,
                .high = 9,
                .ramp = .{ .snow, .peach, .pink, .wine },
            });
            anvil.rays(c, spot, age, 12, &.{ .snow, .peach, .pink }, 4);
            for ([2]f64{ -1, 1 }) |side| {
                const from: [2]f64 = .{ if (side < 0) pose.x - 6 else stand + 12, ground + 2 };
                anvil.puff(c, age, from, 3, .{ .push = side * 2, .size = 4.4 });
            }
        }
    }
}

fn act(c: Canvas, cast: anvil.Cast, pose: anvil.Pose, t: usize) void {
    const shoulder = anvil.man(c, cast, pose, .{});
    const struck = anvil.since(t, hit_at);
    var hand: [2]f64 = switch (pose.frame) {
        0 => .{ shoulder[0] + 4, shoulder[1] - 4 },
        1 => spot,
        2 => .{ shoulder[0] + 3, shoulder[1] + 6 },
        3 => anvil.polar(shoulder, 2.7, 2 + 3 * anvil.eased(.cubic, t, coil_at, 9)),
        4 => .{ spot[0] + 5, spot[1] },
        else => .{ shoulder[0] + 1, shoulder[1] + 7 },
    };
    if (t >= coil_at + 9 and t < hit_at and t % 2 == 0) hand[0] -= 1;
    if (t > hit_at + 9) hand = .{ shoulder[0] + 2, shoulder[1] + 7 };
    anvil.machine(c, shoulder, hand, .{
        .scale = if (struck) |age| if (age < 7) 1.35 else 1 else 1,
        .solid = if (struck) |age| if (age < 2) .snow else null else null,
    });
}

/// each tap goes through the shell into the earth: bent strokes of tone in the grass, wider and
/// lower every time, and a crack that stays
fn ring_out(c: Canvas, t: usize) void {
    if (t >= taps[0]) {
        var grow: f64 = 0;
        for (taps) |at| grow += 6 * anvil.eased(.cubic, t, at, 4);
        if (t >= hit_at) grow += 12 * anvil.eased(.cubic, t, hit_at, 4);
        anvil.cracks(c, stand, grow, 9, 12, 1.8 - float(t -| falls_at) / 26);
    }
    for (taps, 0..) |at, k| if (anvil.since(t, at)) |age| if (age < 10) {
        const far = 9 + float(age) * (1.6 + float(k) * 0.9);
        for (0..26) |s| {
            const a = float(s) / 26 * std.math.tau;
            if (@abs(@sin(a)) > 0.75 or anvil.noise(s / 3, k) < float(age) * 0.09) continue;
            const x = stand + @cos(a) * far;
            const y = ground + 2 + @sin(a) * far * 0.36;
            const high = (2 + float(k)) * (1 - float(age) / 11);
            c.put(x, y + 1, .navy);
            c.line(x, y, x + @cos(a) * 2, y - high, &.{if (age < 4) .snow else .lime});
        }
    };
}

/// light in the shell's seams: a hair after each tap, all of them once the punch is in
fn seams(c: Canvas, x: f64, lift: f64, t: usize) void {
    var shown: usize = 0;
    for (taps) |at| {
        if (t >= at) shown += 1;
    }
    const all = t >= hit_at + 2;
    const heard = t >= listen_at and t < coil_at;
    for (0..if (all) 7 else shown) |k| {
        var a = -1.1 + float(k) * 0.42 + 0.3 * anvil.noise(k, 3);
        var p: [2]f64 = .{ x - 7, ground - 9 - lift };
        const steps: usize = if (all) 6 else 2 + k;
        for (0..steps) |s| {
            a += (anvil.noise(k, s + 6) - 0.5) * 1.3;
            const next = anvil.polar(p, a, 2.8);
            if (@abs(next[0] - x) > 10 or next[1] < ground - 16 or next[1] > ground - 3) break;
            const bright = all or (heard and (t / 3 + s) % 4 == 0);
            c.line(p[0], p[1], next[0], next[1], &.{if (bright) .snow else .ink});
            if (all) c.put(next[0], next[1] + 1, .pink);
            p = next;
        }
    }
}

// the plates drop off, ring on the ground, rock and lie
fn shed(c: Canvas, age: usize) void {
    for (plates, 0..) |own, k| {
        const from: [2]f64 = .{ stand + 5 + own.at[0], ground + own.at[1] };
        const late = age -| k;
        const land: usize = 8 + k % 3;
        const u = @min(1, float(late) / float(land));
        const hop = if (late > land) @max(0, 3 * @sin(float(late - land) / 6 * std.math.pi)) *
            @as(f64, if (late - land < 6) 1 else 0) else 0;
        const x = from[0] + (own.land[0] - own.at[0]) * u;
        const drop = ground + own.land[1] - 2 - from[1];
        const y = from[1] - 9 * @sin(u * std.math.pi) * (1 - u * 0.4) + drop * u * u - hop;
        const calm = float(late -| land);
        const rock = if (u < 1) 0 else 0.35 * @exp(-calm / 6) * @sin(float(late) * 0.9);
        if (age > 44 + k * 2) continue;
        anvil.turned(c, own.rows, .{ x, y }, .{ .angle = u * own.turn * std.math.pi + rock });
        if (late >= land) anvil.puff(c, late - land, .{ x + 3, ground + own.land[1] }, k, .{
            .size = 2.6,
            .life = 9,
        });
    }
    anvil.scatter(c, age, .{ stand + 5, ground - 10 }, 8, .{ .count = 9, .spread = 2.6 });
}
