//! left in it: he lets go, the blade saws on through the crab alone, he fetches it on the far side

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const hew = @import("hew.zig");

const float = hew.float;
const since = hew.since;
const ground = hew.ground;

const beats = hew.rest(1) ++ [_]hew.Beat{
    .{ .move = "hv_left", .frame = 0, .hold = 7, .go = -2, .lean = -4 },
    .{ .move = "hv_left", .frame = 1, .hold = 3, .go = 16, .lift = 4, .lean = 9, .out = .quart },
    .{ .move = "hv_left", .frame = 1, .hold = 6, .lean = 8 },
    .{ .move = "hv_left", .frame = 2, .hold = 8, .go = -5, .lean = -4, .out = .cubic },
} ++ hew.walked(9, 5.0, -6) ++ [_]hew.Beat{
    .{ .move = "hv_front", .frame = 1, .hold = 4, .go = -2 },
    .{ .move = "hv_left", .frame = 3, .hold = 5, .go = -2, .lean = 4, .face = -1 },
    .{ .move = "hv_left", .frame = 4, .hold = 9, .lean = -5, .face = -1 },
    .{ .move = "hv_left", .frame = 5, .hold = 5, .go = 2, .lean = -11, .face = -1, .out = .cubic },
    .{ .move = "hv_left", .frame = 6, .hold = 12, .go = 8, .lean = -4, .face = -1, .out = .cubic },
} ++ hew.turned_rest(2);

const stuck = hew.start_of(&beats, 3);
const let_go = hew.start_of(&beats, 4);
const taken = hew.start_of(&beats, 15);
const pulled = hew.start_of(&beats, 17) - 1;
const crab_x = 80.0;
const down_deg = 74.0;

// the hilt over the shell: strokes up and down, creeping from the near edge to the far one
fn hilt(t: usize) [2]f64 {
    const u = hew.part(t, let_go, taken - let_go);
    const stroke = if (t < let_go) 0 else @sin(float(t) * 1.15) * 3.6;
    return .{ @round(crab_x - 8 + 18 * u), @round(ground - 21 + stroke) };
}

pub fn draw(cast: hew.Cast, out: []Canvas) !void {
    const poses = hew.plan(46, &beats);
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const alone = t >= stuck and t < pulled;
        const near = pose.lift < 0;
        var h = hilt(@min(t, taken));
        // both hands on it: it stops and sinks to them
        if (t >= taken) h[1] = ground - 16;
        if (alone) hew.glow(c, h[0] + 3, 24, 0.6 + 0.3 * hew.noise(t / 2, 1));
        if (since(t, pulled)) |age| if (age < 10) hew.glow(c, crab_x, 40, 1 - float(age) / 10);
        crab(c, cast, t);
        if (alone) {
            try sticking(cast, c, h, t);
            for (0..24) |k| if (since(t, let_go + k * 2)) |age| {
                const then = let_go + k * 2;
                if (then >= pulled) break;
                const at = hilt(@min(then, taken));
                const up = @sin(float(then) * 1.15) > 0;
                hew.spray(c, .{
                    .x = at[0] + 2,
                    .y = if (up) ground - 13 else ground,
                    .age = age,
                    .count = 9,
                    .deg = if (up) -100 else -160,
                    .fan = 30,
                    .speed = if (up) 5.4 else 3.4,
                    .fall = 0.22,
                    .life = 14,
                    .seed = k,
                });
            };
        }
        if (since(t, pulled)) |age| try open(cast, c, age);
        if (!near) hew.body(c, cast, pose, null) else {
            form_fx.shade(c, pose.x, ground - pose.lift + 1, 7);
            hew.figure(c, cast, pose, null, 1);
        }
        const at = hew.hand(cast, pose, "hand");
        const out_long = hew.part(t, pulled, 3);
        const deg: f64 = switch (pose.key) {
            1 => -100 - float(@min(pose.age, 5)) * 8,
            17 => 180 - 60 * out_long,
            18 => -70 + float(@min(pose.age, 8)) * 9,
            else => hew.over_shoulder,
        };
        if (t < stuck - 1 or t >= pulled) try hew.blade(c, cast, at, deg, 14);
        if (since(t, stuck - 1)) |age| hew.splinters(c, h, age, -90, 12, 5);
        if (since(t, pulled)) |age| {
            hew.splinters(c, .{ crab_x + 9, ground - 9 }, age, 0, 15, 8);
            hew.spray(c, .{
                .x = crab_x,
                .y = ground - 9,
                .age = age,
                .count = 22,
                .deg = -90,
                .fan = 85,
                .speed = 5,
                .life = 22,
                .seed = 88,
            });
        }
    }
}

fn sticking(cast: hew.Cast, c: Canvas, h: [2]f64, t: usize) !void {
    const tip = hew.point(h, down_deg, 9);
    const heat: hew.Color = if (t % 4 < 2) .snow else .pink;
    c.line(h[0], h[1], tip[0], tip[1], &.{ .wine, .red, heat, .red, .wine });
    c.line(h[0] - 1, h[1] - 3, h[0], h[1], &.{ .ink, .sky, .ink });
    c.line(h[0] - 2, h[1], h[0] + 2, h[1], &.{.ink});
    // the slot it leaves in the shell
    var x: f64 = crab_x - 7;
    while (x < h[0]) : (x += 1) {
        const old = h[0] - x;
        const y = ground - 13 + @abs(x - crab_x) * 0.25;
        c.put(x, y, pick: {
            if (old < 4) break :pick .snow;
            if (old < 9) break :pick .sand;
            break :pick .red;
        });
        c.put(x, y + 1, .ink);
    }
    try hew.blade(c, cast, .{ tip[0], ground - 4 }, down_deg, 4);
}

fn crab(c: Canvas, cast: hew.Cast, t: usize) void {
    const fly = hew.part(t, pulled + 2, 18);
    const stroke = @sin(float(t) * 1.15);
    const held = t >= stuck and t < pulled;
    const pull = hew.part(t, taken + 4, pulled - taken - 4);
    const struck = t + 1 >= stuck and t < stuck + 2;
    const freed = t >= pulled and t < pulled + 3;
    hew.crab(c, cast, t, .{
        .x = crab_x + (if (held) @round(stroke * 0.8) + pull * 2 else 0) - 28 * fly,
        .lift = 25 * 4 * fly * (1 - fly) + (if (held and stroke > 0.6) @as(f64, 1) else 0),
        .turn = (if (held) stroke * 0.06 else 0) - fly * hew.tau,
        .hurt = if (t >= stuck and t < pulled + 30) 1 + (t / 5) % 2 else null,
        .solid = if (struck or freed) .snow else null,
        .squash = if (t >= stuck and t < stuck + 5) 0.8 else 1,
    });
    if (since(t, pulled + 20)) |down| hew.dust(c, crab_x - 28, down, 0, 3, 3);
}

// what the blade has cut comes open the moment it is out
fn open(cast: hew.Cast, c: Canvas, age: usize) !void {
    if (age > 7) return;
    const top = try hew.sheet(cast, c);
    const wide = ([8]f64{ 8, 11, 9, 7, 5, 3.4, 2, 1 })[age];
    var d: f64 = -32;
    while (d <= 32) : (d += 0.5) {
        const half = wide * (1 - std.math.pow(f64, @abs(d) / 32, 1.4)) / 2;
        var e = -half;
        while (e <= half) : (e += 0.5) {
            const hot = @abs(e) < half * 0.6 and age < 5;
            top.put(crab_x + d, ground - 12 - d * 0.16 + e, if (hot) .snow else .pink);
        }
    }
    hew.lay(c, top, .red);
}
