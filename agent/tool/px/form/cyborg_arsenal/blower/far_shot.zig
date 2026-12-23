//! the heavy with no foe near: he blows the bubble, bats it off, and it breaks on whom it meets

const std = @import("std");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const bubbles = @import("bubbles.zig");
const blower_gilding = @import("gilding.zig");
const blower_glass = @import("glass.zig");
const glass_foe = @import("glass_foe.zig");
const hot_cold = @import("hot_cold.zig");
const pipe_bat = @import("pipe_bat.zig");

const float = kit.float;
const since = kit.since;
const ground = kit.ground;
const Scene = blower_glass.Scene;

// further back the more room his ball needs
const start_x = [3]f64{ 30, 16, 16 };
const blow = "gl_blow";
const bat = "gl_bat";
const stride = "gl_far";
const shown = "gl_lash";

fn strides(comptime count: usize, comptime far: f64) [count]kit.Key {
    var out: [count]kit.Key = undefined;
    for (&out, 0..) |*key, i| key.* = .{ .move = stride, .frame = i % 4, .hold = 4, .go = far };
    return out;
}

const tap = [_]kit.Key{
    .{ .move = blow, .frame = 0, .hold = 6, .go = -1 },
    .{ .move = bat, .frame = 1, .hold = 6, .go = 2 },
    .{ .move = bat, .frame = 2, .hold = 5, .go = -3 },
    .{ .move = bat, .frame = 3, .hold = 5, .go = 11, .out = .quart },
    .{ .move = bat, .frame = 4, .hold = 7, .go = 1 },
};
const inhale = [_]kit.Key{.{ .move = blow, .frame = 3, .hold = 8, .go = -2 }};
const batted = [_]kit.Key{
    .{ .move = blow, .frame = 5, .hold = 5, .go = -9, .out = .cubic },
    .{ .move = bat, .frame = 2, .hold = 8, .go = -2 },
    .{ .move = bat, .frame = 3, .hold = 5, .go = 13, .out = .quart },
    .{ .move = bat, .frame = 4, .hold = 8, .go = 2 },
};

// drawn in, blown, let go, struck
const Shot = struct { breath: usize, blown: usize, free: usize, strike: usize };

fn tapped(comptime keys: []const kit.Key, comptime first: usize) Shot {
    return .{
        .breath = cyborg_ideas.start_of(keys, first),
        .blown = cyborg_ideas.start_of(keys, first + 1),
        .free = cyborg_ideas.start_of(keys, first + 2),
        .strike = cyborg_ideas.start_of(keys, first + 3),
    };
}

fn loaded(comptime keys: []const kit.Key, comptime first: usize, comptime steps: usize) Shot {
    return .{
        .breath = cyborg_ideas.start_of(keys, first),
        .blown = cyborg_ideas.start_of(keys, first + 1),
        .free = cyborg_ideas.start_of(keys, first + 1 + steps),
        .strike = cyborg_ideas.start_of(keys, first + 3 + steps),
    };
}

const rest = [_]kit.Key{.{ .move = "idle", .hold = 4 }};
const one_keys = rest ++ tap ++ [_]kit.Key{
    .{ .move = shown, .frame = 0, .hold = 5, .go = -10, .out = .cubic },
} ++ inhale ++ strides(8, 2) ++ batted ++ [_]kit.Key{
    .{ .move = shown, .frame = 0, .hold = 8, .go = -7, .out = .cubic },
    .{ .move = blow, .frame = 5, .hold = 8, .go = -3 },
    .{ .move = "idle", .hold = 12, .go = -2 },
    .{ .move = "idle", .frame = 1, .hold = 12 },
};
const easy = "gl_easy";
// after the ball with the pipe on his shoulder
fn follows(comptime count: usize, comptime far: f64) [count + 1]kit.Key {
    var out: [count + 1]kit.Key = undefined;
    out[0] = .{ .move = easy, .frame = blower_glass.lifts, .hold = 4, .go = -1 };
    for (out[1..], 0..) |*key, i| key.* = .{ .move = easy, .frame = i % 4, .hold = 4, .go = far };
    return out;
}
// the burst makes him duck back behind his arm, then he looks what is left
const flinches = [_]kit.Key{
    .{ .move = easy, .frame = 4, .hold = 7, .go = -5, .out = .cubic },
    .{ .move = easy, .frame = 5, .hold = 5, .go = -1 },
};
const two_keys = rest ++ inhale ++ strides(5, 1.6) ++ batted ++ follows(4, 2.2) ++ flinches ++
    tap ++ [_]kit.Key{
    .{ .move = shown, .frame = 0, .hold = 6, .go = -7, .out = .cubic },
    .{ .move = "idle", .hold = 12, .go = -2 },
};

pub const strips = [3]fn (kit.Cast, []Canvas) anyerror!void{
    scene(1, &one_keys, one),
    scene(2, &two_keys, two),
    scene(3, &three_keys, three),
};

fn scene(
    comptime level: usize,
    comptime keys: []const kit.Key,
    comptime frame: fn (Scene, []const kit.Pose) anyerror!void,
) fn (kit.Cast, []Canvas) anyerror!void {
    return struct {
        fn draw(cast: kit.Cast, out: []Canvas) anyerror!void {
            const poses = cyborg_ideas.plan(start_x[level - 1], keys);
            const layer = try kit.fresh(cast);
            for (out, 0..) |c, t| {
                var s = Scene.at(cast, c, layer, t, poses[t]);
                s.level = level;
                try frame(s, &poses);
            }
        }
    }.draw;
}

// where he draws breath the wind goes in and the melt swells at the pipe's mouth
fn him(at_rest: Scene, poses: []const kit.Pose, load: f64) void {
    var s = at_rest;
    if (cyborg_ideas.is(s.pose.move, easy) and s.pose.frame == blower_glass.lifts) lift(&s, poses);
    const breathes = cyborg_ideas.is(s.pose.move, blow) and
        (s.pose.frame == 0 or s.pose.frame == 3) or
        cyborg_ideas.is(s.pose.move, bat) and s.pose.frame == 0;
    if (breathes) s.breath();
    s.him(if (breathes) 1.6 + 0.26 * float(@min(s.pose.age, 8)) else load, 1);
}

// the pipe turned on from where it was to where it will be, the air torn behind its mouth
fn lift(s: *Scene, poses: []const kit.Pose) void {
    const from = s.t - s.pose.age;
    var to = s.t;
    while (poses[to].key == s.pose.key) to += 1;
    const first = Scene.at(s.cast, s.c, s.layer, from - 1, poses[from - 1]).aim;
    const last = Scene.at(s.cast, s.c, s.layer, to, poses[to]).aim;
    const step = (last - first) / float(to - from + 1);
    s.point(first + step * float(s.pose.age + 1));
    for (0..12) |k| {
        const a = s.aim - step * float(k) / 12;
        const wide = 4 * (1 - float(k) / 12);
        const inner = kit.polar(s.hand, a, s.long - wide);
        const tone: kit.Color = if (k < 5) .snow else .sky;
        kit.bar(s.layer, inner, kit.polar(s.hand, a, s.long), 1.6, 1.6, &.{tone});
    }
    kit.lay(s.c, s.layer, .navy, ground);
}

// the mouth of the pipe in the last frame it held the ball
fn mouth(s: Scene, poses: []const kit.Pose, at: usize) [2]f64 {
    return Scene.at(s.cast, s.c, s.layer, at, poses[at]).tip;
}

const Way = struct {
    r: f64,
    // the frame he lets go of it, and how long it takes to set from there on
    free: usize,
    sets: f64,
    strike: usize,
    speed: f64,
    goal: f64,

    // the frame it meets its foe
    fn meets(way: Way, from: f64) usize {
        return way.strike + 1 + @as(usize, @intFromFloat(@ceil((way.goal - from) / way.speed)));
    }
};

fn sits(s: Scene, poses: []const kit.Pose, way: Way) [2]f64 {
    const tip = mouth(s, poses, way.free - 1);
    return .{ tip[0] + way.r, @min(tip[1] + 1, ground - way.r) };
}

/// blown on the pipe, left to hang, struck, on its way: gone once it meets who it flies at
fn flown(s: Scene, poses: []const kit.Pose, shot: Shot, way: Way) void {
    const t = s.t;
    if (t < shot.blown) return;
    const spot = sits(s, poses, way);
    if (t < way.free) {
        const age = float(t - shot.blown + 1);
        const long = float(way.free - shot.blown);
        const breath = 0.7 * @sin(age * 0.8);
        const r = @min(way.r, 2 + (way.r - 2) * ease.out(.cubic, @min(1, age / long)) + breath);
        kit.glow(s.c, s.tip[0] + r, 12 + r, .sand);
        const y = @min(s.tip[1] + 1, ground - r);
        pipe_bat.ball(s, .{ .at = .{ s.tip[0] + r, y }, .r = r }, 1, s.tip);
        return;
    }
    const heat = blower_glass.cooling(t, way.free, way.sets);
    if (t <= way.strike) {
        const age = float(t - way.free);
        const wobble = 0.1 * @cos(age * 0.9) * @max(0, 1 - age / 9);
        const bob = @sin(age * 0.35);
        const hit: f64 = if (t == way.strike) 0.78 else 1 + wobble;
        const at = [2]f64{ spot[0], spot[1] + bob };
        return pipe_bat.ball(s, .{ .at = at, .r = way.r, .flat = hit }, heat, null);
    }
    if (t >= way.meets(spot[0])) return;
    const age = float(t - way.strike);
    const x = @min(way.goal, spot[0] + way.speed * age);
    const part = (x - spot[0]) / (way.goal - spot[0]);
    const at = [2]f64{ x, spot[1] - 4 * @sin(part * std.math.pi) };
    pipe_bat.wake(s, at, way.r, x - spot[0], heat);
    pipe_bat.ball(s, .{
        .at = at,
        .r = way.r,
        .flat = if (age < 3) 1.16 else 1.05,
        .roll = part * 2,
    }, heat, null);
}

fn struck(s: Scene, poses: []const kit.Pose, way: Way, heat: f64) void {
    const age = since(s.t, way.strike) orelse return;
    pipe_bat.swing(s, age);
    const spot = sits(s, poses, way);
    pipe_bat.touch(s, .{ spot[0] - way.r, spot[1] }, age, heat);
}

const one_tap = tapped(&one_keys, 1);
const one_held = loaded(&one_keys, 7, 8);
const one_foes = [2]f64{ 130, 163 };

fn one(s: Scene, poses: []const kit.Pose) !void {
    const t = s.t;
    const small: Way = .{
        .r = 6,
        .free = one_tap.free,
        .sets = 60,
        .strike = one_tap.strike,
        .speed = 8,
        .goal = one_foes[0] - 14,
    };
    const large: Way = .{
        .r = 12,
        .free = one_held.free,
        .sets = 14,
        .strike = one_held.strike,
        .speed = 9,
        .goal = one_foes[0] - 17,
    };
    const splash = small.meets(sits(s, poses, small)[0]);
    const breaks = large.meets(sits(s, poses, large)[0]);
    _ = try glass_foe.crab(s, .{
        .x = one_foes[1],
        .from = 34,
        .start = one_held.blown + 8,
        .hits = &.{.{ .at = breaks + 5, .push = 9 }},
    });
    try hot_cold.glazed(s, .{
        .x = one_foes[0],
        .from = 20,
        .hits = &.{
            .{ .at = splash, .push = 3 },
            .{ .at = breaks, .push = 13, .up = 2.6 },
        },
        .dies = breaks + 19,
    }, .{ .from = splash, .hot = splash, .set = 16, .broke = breaks, .layers = 1.4 });
    flown(s, poses, one_tap, small);
    if (t >= one_held.blown) flown(s, poses, one_held, large);
    him(s, poses, 0);
    struck(s, poses, small, 1);
    struck(s, poses, large, 0);
    if (since(t, splash)) |age| {
        bubbles.hot_burst(s, .{ one_foes[0] - 6, ground - 12 }, age, 5, 13);
    }
    if (since(t, breaks)) |age| {
        const at = [2]f64{ one_foes[0] - 14, ground - 12 };
        blower_glass.flash(s, at, 13, age);
        hot_cold.struck_open(s, at, age, 6);
        // the ball flies on as a fan, the coat goes up
        blower_glass.shards(s, age, .{
            .at = at,
            .wall = 11,
            .n = 12,
            .aim = -10,
            .fan = 42,
            .force = 2.5,
            .seed = 3,
        });
        blower_glass.shards(s, age, .{
            .at = at,
            .wall = 13,
            .n = 9,
            .aim = -130,
            .fan = 80,
            .seed = 8,
        });
    }
}

const two_held = loaded(&two_keys, 1, 5);
const two_tap = tapped(&two_keys, 18);
const two_foes = [2]f64{ 109, 164 };
const two_late = 128;
const carries = 16;

fn two(s: Scene, poses: []const kit.Pose) !void {
    const t = s.t;
    const large: Way = .{
        .r = 13,
        .free = two_held.free,
        .sets = 14,
        .strike = two_held.strike,
        .speed = 9,
        .goal = two_foes[0] - 10,
    };
    const small: Way = .{
        .r = 6,
        .free = two_tap.free,
        .sets = 60,
        .strike = two_tap.strike,
        .speed = 8,
        .goal = two_late - 14,
    };
    const takes = large.meets(sits(s, poses, large)[0]);
    const breaks = takes + rolls;
    const splash = small.meets(sits(s, poses, small)[0]);
    const end = two_foes[1] - 10 - carries;
    _ = try glass_foe.crab(s, .{
        .x = two_foes[1],
        .from = 26,
        .start = two_held.strike - 6,
        .hits = &.{.{ .at = breaks, .push = 5, .up = 2.4 }},
        .dies = breaks + 17,
    });
    if (t < takes) {
        try comes(s, two_foes[0], 32, takes - 21);
    } else if (t < breaks) {
        try carried(s, large, takes, end);
    } else _ = try glass_foe.crab(s, .{
        .x = end,
        .hits = &.{.{ .at = breaks, .push = -8, .up = 3.4 }},
        .dies = breaks + 20,
    });
    if (t >= breaks + 12) try hot_cold.glazed(s, .{
        .x = two_late,
        .from = 60,
        .start = breaks + 12,
        .hits = &.{.{ .at = splash, .push = 8 }},
    }, .{ .from = splash, .hot = splash, .set = 15, .broke = 999, .layers = 2 });
    flown(s, poses, two_held, large);
    if (t >= two_tap.blown) flown(s, poses, two_tap, small);
    him(s, poses, 0);
    struck(s, poses, large, 0);
    struck(s, poses, small, 1);
    if (since(t, breaks)) |age| {
        const at = [2]f64{ end + 6, ground - 14 };
        blower_glass.flash(s, at, 17, age);
        hot_cold.struck_open(s, .{ end + carries, ground - 13 }, age, 6);
        blower_glass.shards(s, age, .{
            .at = at,
            .wall = 16,
            .n = 20,
            .aim = -90,
            .fan = 170,
            .seed = 5,
        });
    }
    if (since(t, splash)) |age| {
        bubbles.hot_burst(s, .{ two_late - 6, ground - 12 }, age, 5, 14);
    }
}

const rolls = 24;

// it stands far off till it sees him, then it comes
fn comes(s: Scene, x: f64, from: f64, start: usize) !void {
    const waits_there = s.t < start;
    _ = try glass_foe.crab(s, .{
        .x = if (waits_there) x + from else x,
        .from = if (waits_there) 0 else from,
        .start = if (waits_there) 0 else start,
    });
}

// it swallows the foe, stands a moment under the weight and rolls off, faster and faster
fn carried(s: Scene, large: Way, takes: usize, end: f64) !void {
    const age = float(s.t - takes);
    const swell = ease.out(.cubic, @min(1, (age + 1) / 5));
    const r = large.r + (carries - large.r) * swell + 1.2 * @sin(age * 1.1) * @max(0, 1 - age / 7);
    const u = std.math.clamp((age - 4) / (rolls - 5), 0, 1);
    const from = kit.mix(.{ large.goal, 0 }, .{ two_foes[0], 0 }, swell)[0];
    const x = from + (end - from) * (0.25 * u + 0.75 * u * u);
    const roll = (x - two_foes[0]) / carries * 1.7;
    const at = [2]f64{ x, ground + 1 - r };
    pressed(s, two_foes[0], x);
    const inside = kit.mix(.{ two_foes[0], ground - 8 }, .{ x, at[1] + 2 }, swell);
    try glass_foe.tumbled(s, inside, roll, .{ .at = at, .r = r - 1 });
    pipe_bat.ball(s, .{ .at = at, .r = r, .roll = roll }, 0, null);
}

// the grass lies flat where it rolled
fn pressed(s: Scene, from: f64, to: f64) void {
    var x = from - 6;
    while (x < to) : (x += 1) {
        const step: usize = @intFromFloat(@max(0, x));
        if (step % 5 > 2) continue;
        s.c.put(x, ground + 1 + float(step / 5 % 2), .lime);
    }
}

const three_keys = rest ++ [_]kit.Key{
    .{ .move = blow, .frame = 3, .hold = 5, .go = -1 },
    .{ .move = bat, .frame = 1, .hold = 6, .go = 2 },
    .{ .move = bat, .frame = 0, .hold = 4, .go = -1 },
    .{ .move = bat, .frame = 1, .hold = 6, .go = 1 },
    .{ .move = bat, .frame = 0, .hold = 4, .go = -1 },
    .{ .move = bat, .frame = 1, .hold = 6, .go = 1 },
    .{ .move = bat, .frame = 2, .hold = 8, .go = -4 },
    .{ .move = bat, .frame = 3, .hold = 4, .go = 9, .out = .quart },
    .{ .move = bat, .frame = 4, .hold = 5 },
    .{ .move = bat, .frame = 9, .hold = 4, .go = -3 },
    .{ .move = bat, .frame = 5, .hold = 5, .go = -4 },
    .{ .move = bat, .frame = 6, .hold = 5, .go = 6, .out = .quart },
    .{ .move = bat, .frame = 10, .hold = 4, .go = -2 },
    .{ .move = bat, .frame = 7, .hold = 8, .go = -4 },
    .{ .move = bat, .frame = 8, .hold = 9, .go = 12, .out = .quart },
} ++ follows(1, 2.5) ++ [_]kit.Key{
    .{ .move = easy, .frame = 4, .hold = 6, .go = -5, .out = .cubic },
    .{ .move = easy, .frame = 5, .hold = 5, .go = -2 },
    .{ .move = easy, .frame = blower_glass.lifts, .hold = 5, .go = 1 },
    .{ .move = shown, .frame = 0, .hold = 14, .go = -1, .out = .cubic },
    .{ .move = "idle", .hold = 12 },
};
const strikes = [3]usize{
    cyborg_ideas.start_of(&three_keys, 8),
    cyborg_ideas.start_of(&three_keys, 12),
    cyborg_ideas.start_of(&three_keys, 15),
};
// by the order he strikes them: the last one blown is the first to go
const births = [3]usize{
    cyborg_ideas.start_of(&three_keys, 6),
    cyborg_ideas.start_of(&three_keys, 4),
    cyborg_ideas.start_of(&three_keys, 2),
};
const three_foes = [3]f64{ 108, 138, 163 };
// each comes when the one before is in the glass, the first from far off
const three_come = [3][2]f64{ .{ 20, 25 }, .{ 40, 32 }, .{ 26, 46 } };
const waiting = 9;
// before him, over his head, higher still: each comes down when the one before is gone
const waits = [3][2]f64{ .{ 48, ground - 12 }, .{ 44, 24 }, .{ 57, 12 } };
const arrives = [3]usize{ strikes[0] + 4, strikes[1] + 5, strikes[2] + 4 };
// where it lies after each blow, and how big it is by then
const lies = [3]f64{ 106, 124, 144 };
const grown = [3]f64{ 15, 19, 23 };
const takes_at = [3]usize{ arrives[0], arrives[1] + 4, arrives[2] + 5 };
const cracks_from = arrives[2] + 7;
const first_burst = cracks_from + 5;
const skins_apart = 6;
const skins = [3][2]kit.Color{ .{ .sky, .blue }, .{ .sand, .orange }, .{ .pink, .red } };

const Stack = struct { at: [2]f64, r: f64, count: usize, roll: f64, swell: f64 = 1 };

// the one ball made of all he struck so far
fn stack(t: usize) ?Stack {
    if (t < arrives[0]) return null;
    var out: Stack = .{ .at = .{ three_foes[0] - 8, 0 }, .r = waiting, .count = 0, .roll = 0 };
    var x = out.at[0];
    for (arrives, 0..) |at, k| {
        const age = float(since(t, at) orelse break);
        const knock = ease.out(.cubic, @min(1, (age + 1) / 13));
        x += (lies[k] - x) * knock;
        const swell = ease.out(.cubic, @min(1, (age + 1) / 6));
        out.r += (grown[k] - out.r) * swell + 1.4 * @sin(age * 1.2) * @max(0, 1 - age / 6);
        out.count = k + 1;
        out.swell = swell;
    }
    // a skin goes a burst
    if (since(t, first_burst)) |age| {
        const gone = age / skins_apart + 1;
        if (gone > 2) return null;
        out.count = 3 - gone;
        out.swell = 1;
        out.r = grown[out.count - 1];
    }
    out.at = .{ x, ground + 1 - out.r };
    out.roll = (x - three_foes[0]) / 13;
    return out;
}

// one line round the ball, or a part of it from one angle to another
fn rim(s: Scene, at: [2]f64, r: f64, tones: [2]kit.Color, from: f64, to: f64) void {
    var a = from;
    while (a < to) : (a += 6 / r) {
        const lit = @mod(a + 45, 360) > 180;
        const p = kit.polar(at, a, r);
        s.c.put(p[0], p[1], tones[if (lit) 0 else 1]);
    }
}

fn burst_of(skin: usize) usize {
    return first_burst + (2 - skin) * skins_apart;
}

fn three(s: Scene, poses: []const kit.Pose) !void {
    const t = s.t;
    // the ring flies behind who is thrown out of it
    for (0..3) |k| if (since(t, burst_of(k))) |age| skin_breaks(s, k, age);
    for (three_foes, three_come, 0..) |x, come, k| if (t < takes_at[k]) {
        const start: usize = @intFromFloat(come[1]);
        if (k == 0) try comes(s, x, come[0], start) else {
            _ = try glass_foe.crab(s, .{ .x = x, .from = come[0], .start = start });
        }
    };
    if (stack(t)) |now| try stacked(s, now);
    for (0..3) |k| if (t >= burst_of(k)) {
        _ = try glass_foe.crab(s, .{
            .x = lies[2] + ([3]f64{ 2, -13, 13 })[k],
            .hits = &.{.{
                .at = burst_of(k),
                .push = ([3]f64{ 8, -36, 11 })[k],
                .up = ([3]f64{ 3.2, 3, 2.2 })[k],
            }},
            .dies = burst_of(k) + thrown_for[k],
        });
    };
    for (0..3) |k| waited(s, poses, k);
    him(s, poses, coming_home(t));
    for (strikes, 0..) |strike, k| if (since(t, strike)) |age| {
        pipe_bat.swing(s, age);
        pipe_bat.touch(s, .{ waits[0][0] - waiting + 2, ground - 12 }, age, 0);
        if (since(t, arrives[k])) |hit| if (k > 0) {
            const last = lies[k - 1] - grown[k - 1];
            clink(s, .{ last - 3, ground - 14 }, hit, k);
        };
    };
}

// till it is down again
const thrown_for = [3]usize{ 17, 16, 10 };

fn coming_home(t: usize) f64 {
    const from = burst_of(0) + returns + 2;
    return if (t < from) 0 else @min(4, 0.4 * float(t - from));
}

// glass against glass: it chips, nothing breaks
fn clink(s: Scene, at: [2]f64, age: usize, seed: usize) void {
    if (age > 3) return;
    kit.burst(s.layer, at, age, seed, 9, &blower_glass.cool);
    kit.lay(s.c, s.layer, .navy, ground + 1);
}

// frames till the last skin's pieces turn round and fly home into the pipe
const returns = 8;

// one skin, one colour, one ring that opens
fn skin_breaks(s: Scene, k: usize, age: usize) void {
    const at = [2]f64{ lies[2], ground + 1 - grown[k] };
    if (age == 0) for (0..3) |line| {
        rim(s, at, grown[k] + float(line), .{ .snow, .snow }, 0, 360);
    };
    blower_glass.shards(s, age, .{
        .at = at,
        .wall = grown[k],
        .n = 9 + 2 * k,
        .seed = 12 + k,
        .tones = skins[k],
        .home = if (k == 0) .{ s.tip[0] + 2, s.tip[1] } else null,
        .turn = returns,
        .ring = true,
    });
    // two rubies, gone over the top with the ruby ring
    if (k == 2) blower_gilding.spray(s, .{ at[0], at[1] - grown[k] }, age, 8, .{
        .n = 6,
        .aim = -96,
        .fan = 60,
        .speed = 8,
        .ruby = true,
    });
}

fn stacked(s: Scene, now: Stack) !void {
    pressed(s, three_foes[0], now.at[0]);
    // from the second skin on its rim is its colour, the threads would only tangle
    var plain = s;
    if (now.count > 1) plain.level = 1;
    pipe_bat.ball(plain, .{ .at = now.at, .r = now.r, .roll = now.roll }, 0, null);
    // one a side, feet on the glass, the middle clear: they can be counted
    for (0..now.count) |k| {
        if (s.t < takes_at[k]) continue;
        const u = ease.out(.cubic, @min(1, float(s.t - takes_at[k] + 1) / 6));
        const before = float(k) * kit.tau / float(@max(1, now.count - 1));
        const place = float(k) * kit.tau / float(now.count);
        const turn = now.roll + if (k + 1 == now.count) place else before +
            (place - before) * now.swell;
        const spread = @max(1, now.r - 10.5);
        const goal = kit.polar(now.at, std.math.radiansToDegrees(turn) + 90, spread);
        try glass_foe.tumbled(
            s,
            kit.mix(.{ three_foes[k], ground - 8 }, goal, u),
            turn * u,
            .{ .at = now.at, .r = if (u < 0.9) 99 else now.r - 1 },
        );
    }
    if (now.count > 1) {
        const outer = skins[now.count - 1];
        rim(s, now.at, now.r, outer, 0, 360);
        rim(s, now.at, now.r - 1, outer, 0, 360);
        rim(s, now.at, now.r - 1, .{ .snow, .snow }, 196, 244);
    }
    if (since(s.t, cracks_from)) |age| if (s.t < first_burst) {
        const spot = [2]f64{ now.at[0] - now.r * 0.95, now.at[1] };
        blower_glass.forked(s.c, spot, float(age + 1) / 5, now.r * 1.8);
    };
}

// blown, up to its place, down before the pipe, struck into the last one
fn waited(s: Scene, poses: []const kit.Pose, k: usize) void {
    const t = s.t;
    if (t < births[k] or t >= arrives[k]) return;
    const age = float(t - births[k]);
    // the last one blown is the first to go: it has less time to set
    const heat = blower_glass.cooling(t, births[k] + 4, if (k == 0) 10 else 16);
    const r = 2 + (waiting - 2) * ease.out(.cubic, @min(1, (age + 1) / 6));
    if (age < 6) {
        const at = [2]f64{ s.tip[0] + r, s.tip[1] };
        return pipe_bat.ball(s, .{ .at = at, .r = r }, 1, s.tip);
    }
    const tip = mouth(s, poses, births[k] + 5);
    const up = ease.out(.cubic, @min(1, (age - 5) / 9));
    var at = kit.mix(.{ tip[0] + waiting, tip[1] }, waits[k], up);
    at[1] += 1.2 * @sin(float(t) * 0.3 + float(k) * 2);
    if (k > 0) if (since(t, strikes[k] - 9)) |down| {
        const u = @min(1, float(down + 1) / 9);
        at = kit.mix(at, waits[0], u * u);
    };
    var flat: f64 = 1;
    if (since(t, strikes[k])) |gone| {
        if (gone == 0) flat = 0.78 else {
            const goal = if (k == 0) three_foes[0] - 10 else lies[k - 1] - grown[k - 1] - 4;
            const u = float(gone) / float(arrives[k] - strikes[k]);
            const high: f64 = if (k == 1) 8 else 3;
            at = kit.mix(waits[0], .{ goal, ground - 13 }, u);
            at[1] -= high * @sin(u * std.math.pi);
            flat = 1.14;
            pipe_bat.wake(s, at, r, at[0] - waits[0][0], heat);
        }
    }
    pipe_bat.ball(s, .{ .at = at, .r = r, .flat = flat }, heat, null);
}
