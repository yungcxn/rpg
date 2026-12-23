//! the punch's heavy: the arm let go holds a crab while he cuts it, beside today's punch

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../Canvas.zig");
const form_fx = @import("../fx.zig");
const form_saber = @import("../saber.zig");
const form_punch = @import("../punch.zig");
const ease = @import("engine:ease.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");

const float = form_fx.float;
const Cast = cyborg_ideas.Cast;
const Key = cyborg_ideas.Key;
const Blow = cyborg_ideas.Blow;
const since = cyborg_ideas.since;
const ground = form_fx.ground;

const flesh: cyborg_ideas.Smear = .{ .level = 1, .hand = "hand_l" };
const start = 24;
const mob = 92;
const keys = [_]Key{
    .{ .move = "fist", .frame = 0, .hold = 4 },
    .{ .move = "fist", .frame = 1, .hold = 5 },
    .{ .move = "fist", .frame = 2, .hold = 7 },
    .{ .move = "bare_fist", .frame = 3, .hold = 3, .go = 6 },
    .{ .move = "bare_fist", .frame = 5, .hold = 7 },
    .{ .move = "bare_fist", .frame = 6, .hold = 4 },
} ++ cyborg_ideas.walk("bare_walk", 6) ++ cyborg_ideas.cut("bare_chop") ++
    cyborg_ideas.cut("bare_chop") ++ [_]Key{
    .{ .move = "bare_idle", .frame = 0, .hold = 16 },
    .{ .move = "idle", .frame = 0, .hold = 4 },
    .{ .move = "idle", .frame = 1, .hold = 12 },
};
const let_go_at = cyborg_ideas.start_of(&keys, 3);
const flight = 8;
const grip_at = let_go_at + flight;
const chop_at = [2]usize{
    cyborg_ideas.start_of(&keys, 12) + cyborg_ideas.strike,
    cyborg_ideas.start_of(&keys, 16) + cyborg_ideas.strike,
};
const drops_at = cyborg_ideas.start_of(&keys, 20) - 2;
const home_at = cyborg_ideas.start_of(&keys, 21);
const strokes = [3]usize{ grip_at + 12, grip_at + 24, grip_at + 36 };

pub fn let_go(cast: Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(start, &keys);
    const first = poses[let_go_at].x + 4;
    // the fist closes on the crab's near side, the shoulder end hangs back
    const held = mob - 17;
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const gripped = since(t, grip_at);
        var blows: [7]Blow = undefined;
        blows[0] = .{ .at = grip_at, .push = 2 };
        for (strokes, blows[1..4]) |at, *blow| blow.* = .{ .at = at, .push = 1 };
        for (chop_at, blows[4..6]) |at, *blow| blow.* = .{ .at = at, .push = 0 };
        blows[6] = .{ .at = drops_at, .push = 9 };
        const holding = gripped != null and t < drops_at;
        // it pulls against the hand that holds it
        const tug: f64 = if (holding and (t / 3) % 4 == 0) 1 else 0;
        const x = try cyborg_ideas.crab(c, cast, t, mob + tug, &blows);
        if (t >= let_go_at and t < home_at) slack(c, cast, pose);
        cyborg_ideas.body(c, cast, pose, if (since(t, home_at)) |age| if (age < 2) .{
            .solid = .snow,
            .x = pose.x + 4,
            .y = ground - 11,
            .radius = 7,
        } else null else null);
        const drawn = since(t, let_go_at + 10);
        if (drawn) |age| if (t < home_at) {
            try cyborg_ideas.saber(c, cast, pose, @min(1, float(age + 1) / 4), flesh);
        };
        if (t >= let_go_at and t < grip_at) {
            const u = ease.out(.cubic, float(t - let_go_at + 1) / flight);
            const at = first + (held - first) * u;
            exhaust(c, at - 6, ground - 13, t - let_go_at);
            cyborg_ideas.arm(c, cast, 4, at, 0, false);
        } else if (holding) {
            grip(c, cast, held + 2 + tug, t, x);
        } else if (t >= drops_at and t < home_at) crawl(c, cast, held, pose.x + 2, t);
        if (gripped) |age| if (age < 10) {
            form_fx.star(c, mob - 9, ground - 11, 7 - float(age) * 0.7, 5 - float(age) * 0.5, &.{
                .snow, .sand, .orange,
            });
        };
        for (chop_at) |at| if (since(t, at)) |age| if (age < 16) {
            form_saber.spark(c, 1, age / 2, mob - 5, ground - 10);
        };
        if (since(t, home_at)) |age| if (age < 7) {
            form_saber.spark(c, 0, age / 2, pose.x + 5, ground - 13);
        };
    }
}

// sparks from the open shoulder
fn slack(c: Canvas, cast: Cast, pose: cyborg_ideas.Pose) void {
    const at = cast.mark("paul", pose);
    c.disc(at[0] - 1, at[1], 1.4, .ink, 1);
    c.put(at[0] - 1, at[1], .orange);
}

fn exhaust(c: Canvas, x: f64, y: f64, age: usize) void {
    c.jet(x, y, -1, 0, 14 - float(age), 3);
}

/// the arm on the crab: its sleeve slides back, then in, a slab of dust out of the far side
fn grip(c: Canvas, cast: Cast, at: f64, t: usize, x: f64) void {
    var slide: f64 = 0;
    for (strokes, 0..) |stroke, k| {
        const before = stroke -| t;
        if (before > 0 and before <= 6) slide = -float(7 - before) * 0.7;
        const age = since(t, stroke) orelse continue;
        if (age < 3) slide = 2 - float(age);
        if (age >= 12) continue;
        const deep = float(k + 1);
        const far = x + 9 + float(age) * (1.2 + deep * 0.5);
        const high = 4 + deep * 2 - float(age) * 0.3;
        const keep = 1.2 - float(age) / 12;
        for (0..3) |line| {
            const px = far + float(line) * 2;
            var dy = -high;
            while (dy <= high * 0.6) : (dy += 1) {
                if (!Canvas.keep_at(px, ground - 9 + dy, keep)) continue;
                c.put(px - @abs(dy) * 0.4, ground - 9 + dy, if (line == 2) .snow else .sand);
            }
        }
        if (age < 3) {
            const tall = 5 + deep * 2 - float(age);
            form_fx.star(c, at + 9, ground - 12, tall, tall * 0.7, &.{ .snow, .sand });
        }
    }
    cyborg_ideas.arm(c, cast, 4, at + slide, 0, false);
    // the piston showing in the gap the sleeve leaves
    if (slide < -1.5) c.line(at - 1, ground - 13, at + 2, ground - 13, &.{ .sky, .snow });
}

/// home over the grass on its knuckles, hop by hop, then up to the shoulder
fn crawl(c: Canvas, cast: Cast, from: f64, to: f64, t: usize) void {
    const u = float(t - drops_at + 1) / float(home_at - drops_at);
    const leap = std.math.clamp((u - 0.7) / 0.3, 0, 1);
    const x = from + (to - from) * u;
    const hop = @abs(@sin(u * 9)) * 3;
    const lift = if (leap > 0) -6 + 8 * leap + 5 * @sin(leap * std.math.pi) else hop - 7;
    form_fx.shade(c, x, ground + 1, 5);
    cyborg_ideas.arm(c, cast, 4, x, lift, true);
    if (hop < 1 and leap == 0) for (0..3) |k| {
        c.put(x + 5 + float(k) * 2, ground - 1 - float(k % 2), .rust);
    };
}

const today_keys = [_]Key{
    .{ .move = "fist", .frame = 0, .hold = 8 },
    .{ .move = "fist", .frame = 1, .hold = 10 },
    .{ .move = "fist", .frame = 2, .hold = 14 },
    .{ .move = "fist", .frame = 3, .hold = 6, .go = 28, .out = .quart },
    .{ .move = "fist", .frame = 4, .hold = 8 },
    .{ .move = "fist", .frame = 5, .hold = 8 },
    .{ .move = "fist", .frame = 6, .hold = 6 },
    .{ .move = "fist", .frame = 7, .hold = 4 },
} ++ cyborg_ideas.stand("idle", 6);

/// the settled punch at level 3, the arm stays on
pub fn today(cast: Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(44, &today_keys);
    const go = cyborg_ideas.start_of(&today_keys, 3);
    const hit = go + 3;
    for (out, 0..) |c, t| {
        const pose = poses[t];
        _ = try cyborg_ideas.crab(c, cast, t, mob, &.{.{ .at = hit, .push = 22 }});
        const fist = [2]f64{ pose.x + 13, ground - 13 };
        const out_now = since(t, go);
        if (out_now) |age| if (age < 11) form_punch.drive_trail(c, 3, age, fist[0], fist[1]);
        const knuckles = cast.mark("fist", pose);
        if (out_now == null and t > 6) {
            for (0..3) |k| {
                const a = float(t) * 0.5 + float(k) * std.math.tau / 3;
                c.put(knuckles[0] + @cos(a) * 6, knuckles[1] + @sin(a) * 4, .orange);
            }
        }
        cyborg_ideas.body(c, cast, pose, if (out_now == null and t % 4 < 2 and t > 6) .{
            .ramp = &.{ .red, .orange, .sand, .snow },
            .x = knuckles[0],
            .y = knuckles[1],
            .radius = 5,
        } else null);
        if (out_now) |age| if (age < 11) form_punch.drive_flash(c, 3, age, fist[0], fist[1]);
        if (since(t, hit)) |age| if (age < 18) {
            form_punch.impact(c, 3, age * 2 / 3, fist[0] + 6, fist[1]);
        };
    }
}
