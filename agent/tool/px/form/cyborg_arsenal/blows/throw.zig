//! the hammer throw: he takes the crab by a leg, the wheel turns them, he lets go

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const anvil = @import("anvil.zig");

const float = anvil.float;
const ground = anvil.ground;
const Key = cyborg_ideas.Key;
const move = "bare_pn_throw";
const caught = 76;

const keys = [_]Key{
    .{ .move = "idle", .frame = 0, .hold = 7 },
    .{ .move = move, .frame = 0, .hold = 6, .go = -2 },
    .{ .move = move, .frame = 1, .hold = 5, .go = 18, .out = .quart },
    .{ .move = move, .frame = 2, .hold = 8, .go = 4 },
    .{ .move = "bare_pn_spin", .frame = 0, .hold = turning },
    .{ .move = move, .frame = 3, .hold = 12, .go = 9, .out = .cubic },
    .{ .move = move, .frame = 4, .hold = 11, .go = 4, .out = .cubic },
    .{ .move = "idle", .frame = 0, .hold = 14 },
    .{ .move = "idle", .frame = 1, .hold = 14 },
};
const turning = 47;
const grab_at = cyborg_ideas.start_of(&keys, 2) + 1;
const lift_at = cyborg_ideas.start_of(&keys, 3);
const spin_at = cyborg_ideas.start_of(&keys, 4);
const go_at = cyborg_ideas.start_of(&keys, 5);
const idle_at = cyborg_ideas.start_of(&keys, 7);
const rounds = 4;
const pins = [2]f64{ 134, 156 };
const speed = 11;

// slow heavy first round, the last ones a blur
fn angle_of(t: f64) f64 {
    const u = std.math.clamp((t - spin_at) / turning, 0, 1);
    return std.math.tau * rounds * std.math.pow(f64, u, 2.1);
}

fn swung(cx: f64, angle: f64, t: f64) [2]f64 {
    const u = std.math.clamp((t - spin_at) / turning, 0, 1);
    const far = 19 + 11 * u;
    return .{ cx + @cos(angle) * far, ground - 8 - 5 * u + @sin(angle) * (6 + 3 * u) };
}

pub fn draw(cast: anvil.Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(38, &keys);
    const cx = poses[spin_at].x;
    const struck = go_at + @as(usize, @intFromFloat((pins[0] - cx - 42) / speed)) + 1;
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const angle = angle_of(float(t));
        const spinning = t >= spin_at and t < go_at;
        if (t >= spin_at) ruts(c, cx, t);
        for (pins, 0..) |x, k| {
            var mob: anvil.Mob = .{ .x = x };
            if (anvil.since(t, struck + k * 2)) |age| {
                anvil.hurl(&mob, age, if (k == 0)
                    .{ .from = x, .to = 128, .high = 32, .long = 23, .turns = -1 }
                else
                    .{ .from = x, .to = 200, .high = 13, .long = 16, .turns = 1 });
                if (age < 2) mob.solid = .snow;
            } else if (t > spin_at + 20) mob.x += if (t % 6 < 3) 1 else 0;
            if (mob.x < 190) anvil.mob(c, cast, t + k * 5, mob);
        }
        var mob: anvil.Mob = .{ .x = caught, .hurt = 1 };
        var shoulder: [2]f64 = undefined;
        if (spinning) {
            const at = swung(cx, angle, float(t));
            const round = @mod(angle, std.math.tau) / std.math.tau * 8;
            const away = @sin(angle) < -0.3;
            mob.x = at[0];
            mob.lift = ground - at[1] - 6;
            mob.angle = @round(angle / 0.4) * 0.4;
            if (away) {
                sweep(c, cx, t, true);
                anvil.mob(c, cast, t, mob);
            } else sweep(c, cx, t, true);
            var turned = pose;
            var flip = false;
            if (round > 1 and round < 2.6) turned.move = "bare_pn_spin_down";
            if (round >= 2.6 and round < 5.4) flip = true;
            if (round >= 5.4 and round < 7) turned.move = "bare_pn_spin_up";
            // he hangs off the other side of it
            turned.x -= @round(@cos(angle) * 3);
            turned.frame = @intCast((t / 4) % 2);
            const grip: [2]f64 = .{ at[0] - @cos(angle) * 8, at[1] };
            if (away) anvil.machine(c, .{ turned.x + @cos(angle) * 4, ground - 10 }, grip, .{});
            shoulder = anvil.man(c, cast, turned, .{ .flip = flip });
            if (!away) {
                const root: [2]f64 = .{ turned.x + @cos(angle) * 4, ground - 9 };
                anvil.machine(c, root, grip, .{});
                sweep(c, cx, t, false);
                anvil.mob(c, cast, t, mob);
            } else sweep(c, cx, t, false);
        } else if (t < cyborg_ideas.start_of(&keys, 1) or t >= idle_at) {
            if (t < grab_at) mob.hurt = null;
            if (t < grab_at) anvil.mob(c, cast, t, mob);
            cyborg_ideas.body(c, cast, pose, null);
        } else {
            shoulder = anvil.man(c, cast, pose, .{});
            var hand: [2]f64 = anvil.polar(shoulder, 2.6, 5);
            if (t < grab_at) mob.hurt = null;
            if (t >= grab_at and t < spin_at) {
                mob.lift = 4 * anvil.eased(.cubic, t, lift_at, 6);
                mob.x = anvil.mix(caught, cx + 19, anvil.part(t, lift_at, 8));
                hand = .{ mob.x - 8, ground - 8 - mob.lift };
            }
            if (t >= go_at) {
                const back = anvil.eased(.cubic, t, go_at + 9, 10);
                hand = .{ shoulder[0] + 15 - 8 * back, shoulder[1] - 4 + 6 * back };
            } else anvil.mob(c, cast, t, mob);
            const open = t >= go_at or t < grab_at;
            anvil.machine(c, shoulder, hand, .{ .rows = if (open) anvil.palm else anvil.fist });
            if (anvil.since(t, grab_at)) |age| if (t < spin_at) {
                anvil.rays(c, hand, age, 5, &.{ .snow, .sand }, 1);
            };
        }
        if (anvil.since(t, go_at)) |age| {
            shot(c, cast, t, age, cx + 30, struck - go_at);
            anvil.puff(c, age, .{ pose.x - 6, ground + 1 }, 4, .{ .push = -2.4, .size = 5 });
        }
        for (pins, 0..) |x, k| if (anvil.since(t, struck + k * 2)) |age| {
            const at: [2]f64 = .{ x - 6, ground - 11 };
            anvil.rays(c, at, age, 11, &.{ .snow, .sand, .orange }, k + 3);
            if (age < 4) anvil.burst(c, .{ x + 4, ground - 11 }, age, .{ .long = 26, .high = 9 });
            anvil.scatter(c, age, at, k + 60, .{ .count = 6, .angle = -0.9, .ramp = &shell });
            anvil.puff(c, age, .{ x, ground }, k + 6, .{ .push = 2.4, .size = 5 });
        };
    }
}

const shell = [_]anvil.Color{ .ink, .wine, .rust, .orange, .sand };

// the crab let go: stretched along its flight, then bounced off the first pin to his feet
fn shot(c: Canvas, cast: anvil.Cast, t: usize, age: usize, from: f64, flight: usize) void {
    if (age < flight) {
        const x = from + speed * float(age);
        for (0..4) |k| {
            const y = ground - 16 + float(k) * 4;
            const long = @min(26 + 14 * anvil.noise(k, age), 8 + speed * float(age));
            anvil.blade(
                c,
                .{ x + 2, y },
                anvil.left,
                long,
                3.6,
                if (k % 2 == 0) .orange else .rust,
            );
            anvil.blade(
                c,
                .{ x + 2, y },
                anvil.left,
                long * 0.6,
                1.8,
                if (k == 1) .snow else .sand,
            );
        }
        anvil.mob(c, cast, t, .{ .x = x, .lift = 4, .angle = float(age) * 1.2, .hurt = 0 });
        return;
    }
    var mob: anvil.Mob = .{ .x = 0 };
    anvil.hurl(&mob, age - flight, .{ .from = pins[0] - 10, .to = 104, .high = 15, .long = 15 });
    if (age - flight < 2) mob.solid = .snow;
    anvil.mob(c, cast, t, mob);
}

/// the air behind the swung crab: strands along the round, the far half behind him
fn sweep(c: Canvas, cx: f64, t: usize, far: bool) void {
    const now = float(t);
    const u = (now - spin_at) / turning;
    const long = 0.5 + 2.6 * u;
    const steps = 130;
    const head = angle_of(now);
    for (0..steps) |s| {
        const back = float(s) / steps;
        const a = head - 0.25 - back * long;
        if ((@sin(a) < 0) != far) continue;
        const mid = swung(cx, a, now);
        const high = (3 + 5 * u) * (1 - back);
        var dy = -high;
        while (dy <= high) : (dy += 1) {
            const lane: usize = @intFromFloat(@floor(dy + 20));
            if (back > 0.35 + 0.65 * anvil.noise(lane, 4)) continue;
            const e = @abs(dy) / @max(1, high) + back * 0.8;
            const color: anvil.Color = pick: {
                if (e < 0.4) break :pick .snow;
                if (e < 0.75) break :pick .sand;
                if (e < 1.15) break :pick .orange;
                break :pick .rust;
            };
            c.put(mid[0], mid[1] + dy, color);
        }
    }
}

/// the ring his heels grind, grass blown out of it and cut bits thrown
fn ruts(c: Canvas, cx: f64, t: usize) void {
    const u = @min(1, float(t - spin_at) / turning);
    if (t < go_at) {
        anvil.blown(c, cx, 20 + 26 * u, 2 + 5 * u, t / 3);
        for (0..4) |k| if (t > spin_at + 12 + k * 7) anvil.scatter(
            c,
            (t - spin_at - 12 - k * 7) % 20,
            .{ cx, ground },
            k + 20 + t / 20,
            .{ .count = 3, .spread = 2.6, .speed = 2 + 2 * u, .life = 20, .ramp = &grass },
        );
    }
    const keep = 1.8 - float(t -| go_at) / 24;
    var a: f64 = 0;
    while (a < std.math.tau * u) : (a += 0.1) {
        const k: usize = @intFromFloat(a * 10);
        if (anvil.noise(k / 5, 2) > @min(0.6, keep)) continue;
        c.put(cx + @cos(a) * 9, ground + 2 + @sin(a) * 3, if (k % 3 == 0) .rust else .wine);
    }
}
const grass = [_]anvil.Color{ .ink, .navy, .green, .lime, .lime };
