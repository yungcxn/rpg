//! the pile driver: the fist stays in the crab, the sleeve pumps it deeper, a cartridge a stroke

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const anvil = @import("anvil.zig");

const float = anvil.float;
const ground = anvil.ground;
const Key = cyborg_ideas.Key;
const move = "bare_pn_driver";
const start = 48;
const stand = 88;

const keys = [_]Key{
    .{ .move = "idle", .frame = 0, .hold = 8 },
    .{ .move = move, .frame = 0, .hold = 8, .go = -3, .out = .cubic },
    .{ .move = move, .frame = 1, .hold = 5, .go = 29, .out = .quart },
    .{ .move = move, .frame = 2, .hold = 9, .go = -11, .out = .cubic },
    .{ .move = move, .frame = 3, .hold = 5, .go = 14, .out = .quart },
    .{ .move = move, .frame = 2, .hold = 9, .go = -12, .out = .cubic },
    .{ .move = move, .frame = 3, .hold = 5, .go = 16, .out = .quart },
    .{ .move = move, .frame = 2, .hold = 9, .go = -13, .out = .cubic },
    .{ .move = move, .frame = 3, .hold = 6, .go = 18, .out = .quart },
    .{ .move = move, .frame = 4, .hold = 15, .go = -18, .out = .cubic },
    .{ .move = move, .frame = 5, .hold = 13, .go = 23, .out = .quart },
    .{ .move = move, .frame = 6, .hold = 8, .go = -4, .out = .cubic },
    .{ .move = "idle", .frame = 0, .hold = 12 },
    .{ .move = "idle", .frame = 1, .hold = 20 },
};
const coil_at = cyborg_ideas.start_of(&keys, 1);
const strokes = [5]usize{
    cyborg_ideas.start_of(&keys, 2),  cyborg_ideas.start_of(&keys, 4),
    cyborg_ideas.start_of(&keys, 6),  cyborg_ideas.start_of(&keys, 8),
    cyborg_ideas.start_of(&keys, 10),
};
const last = strokes[4];
const home_at = cyborg_ideas.start_of(&keys, 11);
const idle_at = cyborg_ideas.start_of(&keys, 12);
const deep = [5]f64{ 3, 4, 5, 6, 0 };

pub fn draw(cast: anvil.Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(start, &keys);
    for (out, 0..) |c, t| {
        const pose = poses[t];
        var x: f64 = stand;
        var flash = false;
        var hurt: ?usize = null;
        for (strokes, deep) |at, push| if (anvil.since(t, at)) |age| {
            x += push * anvil.eased(.cubic, t, at, 5);
            flash = flash or age < 2;
            if (age < 8) hurt = age / 3;
        };
        const flown = anvil.since(t, last + 1);
        const slid = x - stand;
        if (t >= strokes[0]) furrow(c, slid, t);
        for (strokes, 0..) |at, k| if (anvil.since(t, at)) |age| {
            if (k == 4) anvil.cracks(c, x + 4, @min(22, float(age) * 7), 7, 3, fade(age, 34));
            plug(c, .{ x + 5, ground - 9 }, age, k);
            anvil.puff(c, age, .{ pose.x - 9, ground }, k, .{ .push = -1.2, .size = 3 });
        };
        var mob: anvil.Mob = .{ .x = x, .solid = if (flash) .snow else null, .hurt = hurt };
        if (flown) |age| hurled(&mob, age) else if (t >= strokes[0] and t < last) {
            mob.lift = slid * 0.12;
            mob.angle = slid * 0.012;
            if (t % 5 == 0) mob.x += 1;
        }
        if (mob.x < 190) anvil.mob(c, cast, t, mob);
        if (flown) |age| if (age >= 15 and age < 34) for ([2]f64{ -1, 1 }) |side| {
            anvil.puff(c, age - 15, .{ 152 + side * 5, ground + 1 }, 5, .{
                .push = side * 1.8,
                .size = 4.5,
            });
        };
        if (t < coil_at or t >= idle_at) {
            cyborg_ideas.body(c, cast, pose, null);
        } else {
            const shoulder = anvil.man(c, cast, pose, .{});
            const hand = fist_at(shoulder, x, t);
            anvil.machine(c, shoulder, hand, .{
                .scale = if (anvil.since(t, last)) |age| if (age < 6) 1.45 else 1 else 1,
                .solid = if (anvil.since(t, last)) |age| if (age < 2) .snow else null else null,
            });
            if (t > last - 11 and t < last) strain(c, shoulder, t);
        }
        for (strokes, 0..) |at, k| if (anvil.since(t, at)) |age| {
            cartridge(c, .{ poses[at].x - 3, ground - 12 }, age, k);
            const ramp = [_]anvil.Color{ .snow, .sand, .orange };
            if (k < 4) anvil.rays(c, .{ x - 6, ground - 10 }, age, 5 + float(k), &ramp, k);
        };
        if (anvil.since(t, home_at)) |age| if (age < 14) {
            const hiss = [_]anvil.Color{ .blue, .sky, .snow };
            anvil.puff(c, age, .{ pose.x - 6, ground - 12 }, 8, .{
                .push = -2,
                .size = 4.6,
                .life = 14,
                .ramp = &hiss,
                .rise = 0.7,
            });
        };
    }
}

fn fade(age: usize, life: usize) f64 {
    return 2 - 2 * float(age) / float(life);
}

fn fist_at(shoulder: [2]f64, x: f64, t: usize) [2]f64 {
    const y = ground - 9;
    if (t < strokes[0]) return .{ shoulder[0] - 2, shoulder[1] + 2 };
    if (t < last) return .{ x - 6, y };
    const far = anvil.mix(shoulder[0] + 6, x + 12, anvil.part(t, last - 1, 2));
    if (t < home_at - 3) return .{ far, y };
    return .{ anvil.mix(far, shoulder[0] + 6, anvil.eased(.cubic, t, home_at - 3, 9)), y };
}

// the earth his heel and the crab's plough up as they are shoved
fn furrow(c: Canvas, slid: f64, t: usize) void {
    if (t > last + 40) return;
    var x: f64 = stand - 8;
    while (x < stand - 6 + slid) : (x += 1) {
        const k: usize = @intFromFloat(x);
        c.put(x, ground + 1, .ink);
        c.put(x, ground, if (k % 3 == 0) .rust else .wine);
        if (k % 4 == 1) c.put(x, ground - 1, .rust);
    }
}

/// what the blow pushes out of the far side: a burst of dust with a torn front, longer each stroke
fn plug(c: Canvas, from: [2]f64, age: usize, k: usize) void {
    const big = k == 4;
    const strong: f64 = if (big) 7 else 2 + float(k);
    if (age < 5) anvil.burst(c, from, age, .{
        .long = 8 + strong * 5,
        .high = 3 + strong * 1.7,
        .seed = k + 2,
        .floor = ground - from[1],
    });
    if (age >= 2) for (0..if (big) 6 else 2 + k / 2) |s| {
        const n = float(s);
        const at: [2]f64 = .{
            from[0] + strong * (1.6 + n * (if (big) @as(f64, 1.3) else 1.6)),
            from[1] + 8 - anvil.noise(s, k + 3) * strong * 2.4,
        };
        if (age - 2 >= s) anvil.puff(c, age - s, at, k * 9 + s, .{
            .push = 1.2 + strong * 0.35 - n * 0.1,
            .size = 2.6 + strong * 0.36 - n * 0.15,
            .life = 13 + @as(usize, @intFromFloat(strong)),
        });
    };
    anvil.scatter(c, age, .{ from[0] + 4, ground - 3 }, 21 + k, .{
        .count = if (big) 10 else 1 + k,
        .angle = -0.6,
        .spread = 1.3,
        .speed = if (big) 4 else 2.4,
        .big = big,
    });
}

// the longest pull before the last stroke: fire licks out of the open shoulder
fn strain(c: Canvas, at: [2]f64, t: usize) void {
    for (0..4) |k| {
        const long = 3 + 4 * form_fx.noise(k, t) + float(t + 11 - last) * 0.4;
        const a = anvil.left + 0.7 - float(k) * 0.35;
        const from: [2]f64 = .{ at[0] - 3, at[1] };
        anvil.blade(c, from, a, long + 2, 3, if (k % 2 == 0) .red else .orange);
        anvil.blade(c, from, a, long * 0.6, 1.6, .snow);
    }
}

const brass = Canvas.rows(&.{ "kkkkkk", "kWsouk", "ksoouk", "kkkkkk" });

/// the spent cartridge kicked out behind the shoulder; they lie there and smoke
fn cartridge(c: Canvas, from: [2]f64, age: usize, k: usize) void {
    if (age > 60) return;
    const a = anvil.up - 0.5 - 0.12 * float(k);
    const at = anvil.fall(from, a, 3, 0.32, float(age));
    const lying = at[1] >= ground;
    anvil.turned(c, brass, .{ at[0], at[1] - 1 }, .{
        .angle = if (lying) 0 else float(age / 2) * 0.8,
    });
    if (!lying or age > 48) return;
    for (0..4) |s| {
        const high = float(s) * 1.5 + float(age % 3) * 0.5;
        c.put(at[0] + @sin(high * 0.6 + float(age) * 0.2) * 1.4, at[1] - 4 - high, .snow);
    }
}

fn hurled(mob: *anvil.Mob, age: usize) void {
    const lands = 14;
    const a = float(age);
    mob.hurt = 1;
    if (age <= lands) {
        mob.x += (153 - mob.x) * a / lands;
        mob.lift = 1.9 * a - a * a * 1.9 / lands + 2;
        mob.angle = a * 0.449;
    } else {
        mob.x = 153 + 6 * (1 - @exp(-(a - lands) / 4));
        mob.lift = @max(0, 4 * @sin(@min(1, (a - lands) / 6) * std.math.pi));
        mob.hurt = if (age < 34) 1 else null;
    }
}
