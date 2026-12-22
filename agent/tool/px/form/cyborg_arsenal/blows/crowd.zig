//! holes in the air: he punches into one ahead of him, his fist comes out of others at the crab

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const anvil = @import("anvil.zig");

const float = anvil.float;
const ground = anvil.ground;
const Key = cyborg_ideas.Key;
const move = "bare_pn_crowd";
const stand = 124;

fn jab(comptime frame: u8, comptime hold: u8) [2]Key {
    return .{
        .{ .move = move, .frame = 2, .hold = hold - 3, .go = -3 },
        .{ .move = move, .frame = frame, .hold = 3, .go = 3, .out = .cubic },
    };
}

const keys = [_]Key{
    .{ .move = "idle", .frame = 0, .hold = 8 },
    .{ .move = move, .frame = 0, .hold = 9, .go = -3, .out = .cubic },
    .{ .move = move, .frame = 1, .hold = 6, .go = 9, .out = .quart },
} ++ jab(3, 9) ++ jab(4, 8) ++ jab(1, 7) ++ jab(3, 6) ++ jab(4, 5) ++ jab(1, 5) ++ [_]Key{
    .{ .move = move, .frame = 5, .hold = 15 },
    .{ .move = move, .frame = 6, .hold = 13, .go = 3, .out = .quart },
    .{ .move = move, .frame = 7, .hold = 9 },
    .{ .move = "idle", .frame = 0, .hold = 12 },
    .{ .move = "idle", .frame = 1, .hold = 20 },
};
const first = cyborg_ideas.start_of(&keys, 2);
const wind_at = cyborg_ideas.start_of(&keys, 15);
const last = cyborg_ideas.start_of(&keys, 16);
const idle_at = cyborg_ideas.start_of(&keys, 18);
const angles = [7]f64{ 0, 2.2, -2.5, -0.75, 2.75, 0.7, -1.9 };

fn at_of(k: usize) usize {
    return cyborg_ideas.start_of(&keys, 2 + k * 2);
}

const rim = [_]anvil.Color{ .snow, .peach, .pink, .purple };

pub fn draw(cast: anvil.Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(40, &keys);
    const door = poses[first + 5].x + 17;
    for (out, 0..) |c, t| {
        const pose = poses[t];
        var mob: anvil.Mob = .{ .x = stand };
        for (angles, 0..) |a, k| if (anvil.since(t, at_of(k) + 1)) |age| if (age < 8) {
            const shove = 3 * @exp(-float(age) / 2.5);
            mob.x += @cos(a) * shove;
            mob.lift = @max(0, -@sin(a) * shove) + 1;
            mob.angle += @cos(a) * shove * 0.08;
            mob.hurt = 1;
            if (age < 2) mob.solid = .snow;
        };
        if (t >= last) anvil.cracks(c, stand, @min(24, float(t - last) * 8), 8, 4, 1.9 -
            float(t - last) / 24);
        for (angles, 0..) |a, k| if (anvil.since(t, at_of(k))) |age| {
            if (@abs(a) > 1.7) reach(c, .{ stand, ground - 9 }, a, age);
        };
        if (anvil.since(t, last + 2)) |age| {
            anvil.hurl(
                &mob,
                age,
                .{ .from = stand, .to = 142, .high = 27, .long = 27, .turns = 2 },
            );
            // it rides up on the fist before it flies off
            if (age < 16) mob.lift = @max(mob.lift, 34 * @min(1, float(age + 1) / 2) -
                float(age * age) * 0.13);
            if (age < 6) mob.x = stand;
            if (age < 3) mob.solid = .snow;
        }
        anvil.mob(c, cast, t, mob);
        for (angles, 0..) |a, k| if (anvil.since(t, at_of(k))) |age| {
            if (@abs(a) <= 1.7) reach(c, .{ stand, ground - 9 }, a, age);
            const from = anvil.polar(.{ stand, ground - 9 }, a, -7);
            if (age > 0) anvil.rays(c, from, age - 1, 6, &rim, k);
            if (age > 0 and age < 5) anvil.burst(c, anvil.polar(from, a, 9), age, .{
                .long = 13,
                .high = 4,
                .angle = a,
                .seed = k,
                .ramp = rim,
            });
        };
        if (t < cyborg_ideas.start_of(&keys, 1) or t >= idle_at) {
            cyborg_ideas.body(c, cast, pose, null);
        } else act(c, cast, pose, t, door);
        if (anvil.since(t, last + 1)) |age| geyser(c, age);
    }
}

fn act(c: Canvas, cast: anvil.Cast, pose: anvil.Pose, t: usize, door: f64) void {
    const y: f64 = switch (pose.frame) {
        3 => -16,
        4 => -5,
        else => -10,
    };
    if (t >= first and t < wind_at + 5) rift(c, .{ door, ground - 10 }, anvil.right, 13, shut(t));
    const down: [2]f64 = .{ pose.x + 13, ground };
    if (anvil.since(t, last)) |age| rift(c, down, anvil.up, 11, @min(1, 1.6 - float(age) / 12));
    const shoulder = anvil.man(c, cast, pose, .{});
    var hand = anvil.polar(shoulder, 2.9, 5);
    var hidden = false;
    if (t >= first and t < wind_at and pose.frame != 2) {
        hand = .{ door - 3, ground + y };
        hidden = true;
    } else if (t >= wind_at and t < last) {
        hand = anvil.polar(shoulder, -1.9, 6 + 6 * anvil.eased(.cubic, t, wind_at, 9));
    } else if (t >= last and t < last + 14) {
        hand = down;
        hidden = true;
    }
    if (hidden) {
        // his hand is on the other side: only sleeve and piston up to the hole
        c.line(shoulder[0], shoulder[1], hand[0], hand[1], &.{ .ink, .pink, .snow, .purple, .ink });
        const angle = std.math.atan2(hand[1] - shoulder[1], hand[0] - shoulder[0]);
        anvil.blade(c, hand, angle, 5, 4, .ink);
    } else anvil.machine(c, shoulder, hand, .{});
}

fn shut(t: usize) f64 {
    return @min(anvil.part(t, first, 3), 1 - anvil.part(t, wind_at, 5));
}

/// a slit torn in the air across `angle`: black within, its lips bright
fn rift(c: Canvas, at: [2]f64, angle: f64, long: f64, open: f64) void {
    if (open <= 0.05) return;
    for ([_]f64{ 6, 4.4, 3 }, [_]anvil.Color{ .purple, .peach, .ink }) |wide, color| {
        for ([2]f64{ 1, -1 }) |side| anvil.blade(
            c,
            at,
            angle + side * std.math.pi / 2.0,
            long * (0.6 + 0.4 * open) - (6 - wide) * 0.6,
            wide * open * 1.5,
            color,
        );
    }
}

/// his fist out of a hole at the crab, held a breath in it, drawn back, the hole shuts
fn reach(c: Canvas, mob: [2]f64, angle: f64, age: usize) void {
    if (age > 14) return;
    const hole = anvil.polar(mob, angle, -23);
    rift(c, hole, angle, 11, @min(1, 1.7 - float(age) / 8.5));
    if (age > 9) return;
    const back = @max(0, float(age) - 4) * 3;
    const hand = anvil.polar(mob, angle, -8 - back);
    anvil.machine(c, hole, hand, .{
        .scale = if (age < 5) 1.35 else 1,
        .solid = if (age == 0) .snow else null,
    });
}

/// the real one: out of the earth below, as tall as he is
fn geyser(c: Canvas, age: usize) void {
    if (age < 17) {
        const high = 34 * @min(1, float(age + 1) / 2) - @max(0, float(age) - 9) * 5;
        rift(c, .{ stand, ground + 1 }, anvil.up, 16, @min(1, 2 - float(age) / 9));
        if (age < 6) anvil.burst(c, .{ stand, ground }, age, .{
            .long = 50,
            .high = 13,
            .angle = anvil.up,
            .ramp = rim,
        });
        if (high > 2) anvil.machine(c, .{ stand, ground - 1 }, .{ stand, ground - high }, .{
            .scale = if (age < 9) 1.9 else 1.4,
            .solid = if (age < 1) .snow else null,
        });
    }
    anvil.rays(c, .{ stand, ground - 30 }, age, 15, &rim, 5);
    anvil.scatter(c, age, .{ stand, ground }, 33, .{ .count = 13, .spread = 1.7, .speed = 4.2 });
    for ([2]f64{ -1, 1 }) |side| anvil.puff(c, age, .{ stand + side * 9, ground + 2 }, 9, .{
        .push = side * 2.4,
        .size = 6,
    });
}
