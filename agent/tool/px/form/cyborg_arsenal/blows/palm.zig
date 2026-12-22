//! the open palm: the blow stops in his hand, the plates close round it, he gives it back

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const anvil = @import("anvil.zig");

const float = anvil.float;
const ground = anvil.ground;
const Key = cyborg_ideas.Key;
const move = "bare_pn_palm";

const keys = [_]Key{
    .{ .move = "idle", .frame = 0, .hold = 10 },
    .{ .move = "idle", .frame = 1, .hold = 6 },
    .{ .move = move, .frame = 0, .hold = 15 },
    .{ .move = move, .frame = 1, .hold = 13, .go = -7, .out = .quart },
    .{ .move = move, .frame = 2, .hold = 10, .go = -2 },
    .{ .move = move, .frame = 3, .hold = 10, .go = -2 },
    .{ .move = move, .frame = 4, .hold = 16, .go = 17, .out = .quart },
    .{ .move = move, .frame = 5, .hold = 9 },
    .{ .move = "idle", .frame = 0, .hold = 14 },
    .{ .move = "idle", .frame = 1, .hold = 14 },
};
const raise_at = cyborg_ideas.start_of(&keys, 2);
const met_at = cyborg_ideas.start_of(&keys, 3);
const close_at = cyborg_ideas.start_of(&keys, 4);
const press_at = cyborg_ideas.start_of(&keys, 5);
const give_at = cyborg_ideas.start_of(&keys, 6);
const idle_at = cyborg_ideas.start_of(&keys, 8);
const leap = 9;
const cold = [4]anvil.Color{ .snow, .sky, .blue, .navy };

pub fn draw(cast: anvil.Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(62, &keys);
    const wall: [2]f64 = .{ poses[met_at - 1].x + 15, ground - 14 };
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const still = t >= met_at and t < press_at;
        const held = anvil.since(t, met_at);
        if (held) |age| {
            const lean = if (still) 9 * @min(1, float(age + 1) / 3) else 9 * @exp(-float(t -
                press_at) / 4);
            if (lean > 0.6) anvil.blown(c, wall[0], 44, lean, 3);
        }
        if (anvil.since(t, give_at)) |age| lane(c, wall[0], age);
        var mob: anvil.Mob = .{ .x = 160, .hurt = null };
        if (t < met_at - leap) {
            const x = 178 - 44 * float(t) / float(met_at - leap);
            try cyborg_ideas.crab_coming(c, cast, t, x);
        } else {
            const u = anvil.part(t, met_at - leap, leap);
            mob.x = anvil.mix(134, wall[0] + 11, u * u);
            mob.lift = 5 * u + 9 * @sin(u * std.math.pi);
            mob.angle = -0.5 * u;
            if (held != null) mob.lift = anvil.mix(5, 3, anvil.part(t, close_at, 20));
            if (held) |age| if (age < 2) {
                mob.solid = .snow;
            };
            if (anvil.since(t, give_at + 1)) |age| {
                anvil.hurl(&mob, age, .{
                    .from = wall[0] + 11,
                    .to = 158,
                    .high = 23,
                    .long = 21,
                    .turns = 2,
                });
                if (age < 3) mob.solid = .snow;
            }
            anvil.mob(c, cast, t, mob);
        }
        if (t < raise_at or t >= idle_at) {
            cyborg_ideas.body(c, cast, pose, null);
        } else act(c, cast, pose, t, wall);
        if (still) stopped(c, wall, t);
        if (anvil.since(t, give_at + 1)) |age| broken(c, .{ wall[0] + 6, wall[1] + 3 }, age);
        if (held) |age| for ([2]f64{ -1, 1 }) |side| {
            anvil.puff(
                c,
                age,
                .{ pose.x - 5, ground + 2 },
                2,
                .{ .push = side * 1.7, .size = 3.6 },
            );
        };
    }
}

fn act(c: Canvas, cast: anvil.Cast, pose: anvil.Pose, t: usize, wall: [2]f64) void {
    const shoulder = anvil.man(c, cast, pose, .{});
    var hand: [2]f64 = .{ wall[0], wall[1] };
    if (t < met_at) {
        const u = anvil.eased(.cubic, t, raise_at, 8);
        hand = anvil.polar(shoulder, anvil.mix(1.2, -0.25, u), 5 + 6 * u);
    } else if (t >= press_at and t < give_at) {
        hand = anvil.polar(shoulder, 2.7, 2 + 4 * anvil.eased(.cubic, t, press_at, 7));
    } else if (t >= close_at and t < press_at) {
        hand = .{
            anvil.mix(wall[0], shoulder[0] + 6, anvil.part(t, close_at, 9)),
            shoulder[1] - 1,
        };
    } else if (t >= give_at) {
        const back = anvil.eased(.cubic, t, give_at + 13, 8);
        hand = .{ anvil.mix(wall[0] + 8, shoulder[0] + 7, back), shoulder[1] - 1 };
    }
    if (t >= close_at and t < give_at) caught(c, hand, t);
    const shutting = t >= close_at and t < give_at;
    anvil.machine(c, shoulder, hand, .{
        .rows = if (shutting) anvil.fist else anvil.palm,
        .scale = pick: {
            if (t >= met_at and t < close_at) break :pick 1.25;
            if (t >= give_at and t < give_at + 9) break :pick 1.5;
            break :pick 1;
        },
        .solid = if (t == met_at or t == give_at) .snow else null,
    });
}

/// the instant that stands: a pane of air cracked round the hand, chips hung in it; as the hand
/// closes the cracks are drawn in after it
fn stopped(c: Canvas, at: [2]f64, t: usize) void {
    const age = t - met_at;
    const size = 21 * anvil.eased(.cubic, t, met_at, 3) * (1 - anvil.part(t, close_at, 9));
    if (size < 1) return;
    for (0..9) |k| {
        const a = (float(k) + 0.6 * anvil.noise(k, 5)) * std.math.tau / 9;
        const long = size * (0.6 + 0.5 * anvil.noise(k, 8));
        const from = anvil.polar(at, a, @min(7, size * 0.4));
        const bend = a + (anvil.noise(k, 11) - 0.5) * 1.1;
        const knee = anvil.polar(from, a, long * 0.5);
        const end = anvil.polar(knee, bend, long * 0.6);
        c.line(from[0], from[1], knee[0], knee[1], &.{ .navy, .snow, .sky });
        c.line(knee[0], knee[1], end[0], end[1], &.{ .navy, .snow });
        const twig = anvil.polar(knee, bend + 1.2, long * 0.3);
        c.line(knee[0], knee[1], twig[0], twig[1], &.{.sky});
        if (k % 2 == 0) chip(c, anvil.polar(end, a, 3), a, 5, if (age % 6 < 3) 0 else 1);
    }
    anvil.rays(c, at, age, 13, &cold, 1);
}

// the blow burning between the shut plates
fn caught(c: Canvas, hand: [2]f64, t: usize) void {
    const swell = 5 + 5 * anvil.part(t, close_at, give_at - close_at);
    for (0..7) |k| {
        const a = float(k) * std.math.tau / 7 + float(t / 2) * 1.9;
        const long = swell * (0.6 + 0.8 * anvil.noise(k, t / 2));
        anvil.blade(c, anvil.polar(hand, a, 2), a, long + 2, 4, .blue);
        anvil.blade(c, anvil.polar(hand, a, 2), a, long, 2.4, .snow);
    }
}

fn chip(c: Canvas, at: [2]f64, angle: f64, long: f64, tone: usize) void {
    const root = anvil.polar(at, angle, -long / 2);
    anvil.blade(c, .{ root[0] + 1, root[1] + 1 }, angle, long, long * 0.6, .navy);
    anvil.blade(c, root, angle, long, long * 0.55, cold[@min(2, tone + 1)]);
    anvil.blade(c, root, angle, long * 0.7, long * 0.25, cold[@min(2, tone)]);
}

/// given back: the cracked star of the stop flies on, long splinters in a wide fan, point first
fn broken(c: Canvas, at: [2]f64, age: usize) void {
    if (age < 3) anvil.rays(c, .{ at[0] + 4, at[1] }, age, 17, &cold, 7);
    const count = 13;
    for (0..count) |k| {
        const life = 15 + k * 5 % 9;
        if (age >= life) continue;
        const spent = float(age) / float(life);
        const row = float(k) / (count - 1) - 0.5;
        const a = row * 2.1 - 0.12 + (anvil.noise(k, 21) - 0.5) * 0.12;
        const swift = 34 + 34 * anvil.noise(k, 17) - 18 * @abs(row);
        const far = 9 + swift * (1 - @exp(-float(age + 1) / 4.5));
        const p = anvil.polar(at, a, far);
        const drop = std.math.pow(f64, float(age -| 7), 2) * 0.12;
        const long = (11 + 7 * anvil.noise(k, 9)) * (1 - 0.65 * spent);
        const falling = a + (std.math.pi / 2.0 - a) * std.math.pow(f64, spent, 2) * 0.6;
        const root = anvil.polar(.{ p[0], @min(ground + 2, p[1] + drop) }, falling, -long);
        const thick = 3.6 * (1 - 0.5 * spent);
        anvil.blade(c, .{ root[0], root[1] + 1 }, falling, long, thick, .navy);
        anvil.blade(c, root, falling, long, thick * 0.75, if (spent < 0.55) .sky else .blue);
        if (spent < 0.4) anvil.blade(c, root, falling, long, thick * 0.4, .snow);
    }
}

// the grass is laid flat along the blow
fn lane(c: Canvas, from: f64, age: usize) void {
    if (age > 34) return;
    const long = @min(80, float(age + 1) * 16);
    const up = 1 - float(age) / 34;
    var x: f64 = 6;
    while (x < long) : (x += 4) {
        const k: usize = @intFromFloat(x);
        const y = ground - 2 + @floor(anvil.noise(k, 3) * 9);
        const lean = 2 + 6 * up * (1 - x / 110);
        c.line(from + x, y, from + x + lean, y - 2 + up, &.{.lime});
        c.put(from + x, y + 1, .navy);
    }
}
