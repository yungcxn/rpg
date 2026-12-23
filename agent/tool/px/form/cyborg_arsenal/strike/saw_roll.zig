//! a forward somersault with the blade out: he is the saw, and what gets under it comes out behind

const std = @import("std");
const kit = @import("../kit.zig");
const Canvas = @import("../../Canvas.zig");
const art = @import("art");
const great_blade = @import("great_blade.zig");
const wall_foe = @import("wall_foe.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");

const float = great_blade.float;
const ground = great_blade.ground;
const since = great_blade.since;
const Beat = great_blade.Beat;
const Bite = great_blade.Bite;
const Look = great_blade.Look;

const size = 14.0;

// where the wheel's middle is: `high` over the ground, `deg` turned since it began
const Node = struct { at: usize, x: f64, high: f64, deg: f64 };

// a wall stands: the wheel grinds on its front and is thrown off it
const End = enum { ahead, flat, behind, wall };

const Prey = struct {
    x: f64,
    bites: []const Bite,
    end: End,
    from: f64 = 0,
    walks: [2]usize = .{ 0, 0 },
    // px the wheel shoves it back
    shoved: f64 = 0,
    // a wall: the wheel is thrown off it
    off: usize = 0,
};

const Show = struct {
    start: f64,
    rolls: [2][]const Node,
    land: [2]f64,
    prey: []const Prey,
    // out of a dash, both times; else he crouches for it
    dashes: bool = false,
    charge: usize = 60,
    // the chop held to the full: longer, and it bites twice
    chop: f64 = 1.25,
};

const front = Show{
    .start = 40,
    .rolls = .{
        &.{
            .{ .at = 18, .x = 46, .high = 20, .deg = -60 },
            .{ .at = 21, .x = 55, .high = 25, .deg = 100 },
            .{ .at = 22, .x = 58, .high = 23, .deg = 160 },
            .{ .at = 29, .x = 61, .high = 21, .deg = 400 },
            .{ .at = 31, .x = 60, .high = 14, .deg = 500 },
        },
        &.{
            .{ .at = 80, .x = 56, .high = 20, .deg = -60 },
            .{ .at = 83, .x = 68, .high = 26, .deg = 100 },
            .{ .at = 84, .x = 71, .high = 25, .deg = 160 },
            .{ .at = 96, .x = 82, .high = 25, .deg = 640 },
            .{ .at = 101, .x = 92, .high = 25, .deg = 960 },
            .{ .at = 105, .x = 112, .high = 14, .deg = 1220 },
        },
    },
    .land = .{ 57, 114 },
    .prey = &.{
        .{ .x = 72, .end = .ahead, .bites = &.{
            .{ .at = 22, .deg = 60 },
            .{ .at = 24, .deg = 90 },
            .{ .at = 27, .deg = 120 },
            .{ .at = 31, .deg = 50, .last = true },
        } },
        .{ .x = 86, .from = 100, .walks = .{ 52, 70 }, .end = .flat, .bites = &.{
            .{ .at = 84, .deg = 60 },
            .{ .at = 86, .deg = 90 },
            .{ .at = 88, .deg = 120 },
            .{ .at = 91, .deg = 70 },
            .{ .at = 95, .deg = 100 },
            .{ .at = 101, .deg = 40, .last = true },
        } },
    },
};

const under_tap = Prey{ .x = 56, .end = .behind, .bites = &.{
    .{ .at = 21, .deg = 60 },
    .{ .at = 23, .deg = 90 },
    .{ .at = 26, .deg = 20, .last = true },
} };
const tap_roll = [_]Node{
    .{ .at = 17, .x = 26, .high = 19, .deg = -90 },
    .{ .at = 19, .x = 31, .high = 16, .deg = 0 },
    .{ .at = 21, .x = 35, .high = 14, .deg = 90 },
    .{ .at = 23, .x = 42, .high = 19, .deg = 150 },
    .{ .at = 25, .x = 51, .high = 22, .deg = 230 },
    .{ .at = 27, .x = 61, .high = 18, .deg = 380 },
    .{ .at = 29, .x = 68, .high = 14, .deg = 540 },
};

const row = Show{
    .start = 22,
    .rolls = .{ &tap_roll, &.{
        .{ .at = 77, .x = 68, .high = 19, .deg = -90 },
        .{ .at = 79, .x = 74, .high = 16, .deg = 10 },
        .{ .at = 81, .x = 80, .high = 14, .deg = 120 },
        .{ .at = 83, .x = 86, .high = 20, .deg = 190 },
        .{ .at = 85, .x = 94, .high = 21, .deg = 280 },
        .{ .at = 88, .x = 104, .high = 14, .deg = 470 },
        .{ .at = 90, .x = 110, .high = 21, .deg = 560 },
        .{ .at = 92, .x = 118, .high = 21, .deg = 680 },
        .{ .at = 95, .x = 131, .high = 14, .deg = 960 },
    } },
    .land = .{ 68, 132 },
    .prey = &.{
        under_tap,
        .{ .x = 101, .from = 180, .walks = .{ 26, 72 }, .end = .behind, .bites = &.{
            .{ .at = 81, .deg = 60 },
            .{ .at = 83, .deg = 90 },
            .{ .at = 86, .deg = 20, .last = true },
        } },
        .{ .x = 124, .from = 203, .walks = .{ 26, 72 }, .end = .behind, .bites = &.{
            .{ .at = 88, .deg = 60 },
            .{ .at = 90, .deg = 90 },
            .{ .at = 92, .deg = 20, .last = true },
        } },
    },
};

const climb = Show{
    .start = 22,
    .chop = 1.8,
    .rolls = .{ &tap_roll, &.{
        .{ .at = 75, .x = 65, .high = 19, .deg = -90 },
        .{ .at = 77, .x = 70, .high = 16, .deg = 10 },
        .{ .at = 78, .x = 72, .high = 14, .deg = 70 },
        .{ .at = 80, .x = 78, .high = 20, .deg = 150 },
        .{ .at = 82, .x = 87, .high = 21, .deg = 270 },
        .{ .at = 86, .x = 100, .high = 14, .deg = 560 },
        .{ .at = 97, .x = 110, .high = 16, .deg = 1420 },
        .{ .at = 100, .x = 102, .high = 32, .deg = 1640 },
        .{ .at = 103, .x = 97, .high = 39, .deg = 1830 },
        .{ .at = 106, .x = 95, .high = 37, .deg = 2020 },
        .{ .at = 109, .x = 90, .high = 16, .deg = 2300 },
    } },
    .land = .{ 68, 92 },
    .prey = &.{
        under_tap,
        .{ .x = 93, .from = 182, .walks = .{ 26, 70 }, .end = .behind, .bites = &.{
            .{ .at = 78, .deg = 60 },
            .{ .at = 80, .deg = 90 },
            .{ .at = 83, .deg = 20, .last = true },
        } },
        .{
            .x = 122,
            .from = 217,
            .walks = .{ 26, 74 },
            .end = .wall,
            .shoved = 10,
            .off = 97,
            .bites = &.{
                .{ .at = 84, .deg = 100 },
                .{ .at = 87, .deg = 80 },
                .{ .at = 90, .deg = 110 },
                .{ .at = 93, .deg = 60 },
                .{ .at = 95, .deg = 100 },
                .{ .at = 97, .deg = 80 },
                .{ .at = 109, .deg = 40 },
                .{ .at = 113, .deg = 64, .last = true },
            },
        },
    },
};

// level 2 on a big foe: a dash, the wheel out of it, thrown back off the shell into the chop
const grindstone = Show{
    .dashes = true,
    .charge = 67,
    .start = 16,
    .rolls = .{ &.{
        .{ .at = 14, .x = 49, .high = 18, .deg = -60 },
        .{ .at = 16, .x = 59, .high = 16, .deg = 60 },
        .{ .at = 18, .x = 65, .high = 14, .deg = 180 },
        .{ .at = 27, .x = 69, .high = 15, .deg = 800 },
        .{ .at = 30, .x = 60, .high = 27, .deg = 990 },
        .{ .at = 33, .x = 54, .high = 16, .deg = 1200 },
    }, &.{
        .{ .at = 80, .x = 56, .high = 19, .deg = -60 },
        .{ .at = 82, .x = 65, .high = 20, .deg = 60 },
        .{ .at = 84, .x = 71, .high = 14, .deg = 200 },
        .{ .at = 103, .x = 83, .high = 16, .deg = 1640 },
        .{ .at = 107, .x = 70, .high = 32, .deg = 1920 },
        .{ .at = 111, .x = 63, .high = 16, .deg = 2200 },
    } },
    .land = .{ 55, 65 },
    .prey = &.{ .{ .x = 87, .end = .wall, .shoved = 5, .off = 27, .bites = &.{
        .{ .at = 15, .deg = 100 },
        .{ .at = 20, .deg = 80 },
        .{ .at = 24, .deg = 110 },
        .{ .at = 27, .deg = 70 },
        .{ .at = 33, .deg = 64, .last = true },
    } }, .{ .x = 93, .end = .wall, .shoved = 12, .off = 103, .bites = &.{
        .{ .at = 81, .deg = 100 },
        .{ .at = 87, .deg = 80 },
        .{ .at = 91, .deg = 110 },
        .{ .at = 94, .deg = 60 },
        .{ .at = 97, .deg = 100 },
        .{ .at = 99, .deg = 80 },
        .{ .at = 101, .deg = 110 },
        .{ .at = 103, .deg = 70 },
        .{ .at = 111, .deg = 64, .last = true },
    } } },
};

fn show_of(level: usize) Show {
    return ([4]Show{ front, row, climb, grindstone })[level];
}

// px a frame out of the push: he slows down all the way
const rush = [_]f64{ 2, 8, 6, 5, 4, 3, 2 };

fn dashed() [rush.len]Beat {
    var out: [rush.len]Beat = undefined;
    for (&out, rush, 0..) |*beat, go, k| beat.* = .{
        .move = "dash",
        .frame = if (k == 0) 0 else 1 + (k + 1) / 2 % 2,
        .hold = 1,
        .go = go,
        .deg = -172,
        .snap = true,
    };
    return out;
}

// the blade comes over his shoulder a step a frame, into the wheel's first
fn wind(degs: []const f64, go: f64, grown: f64) [degs.len]Beat {
    var out: [degs.len]Beat = undefined;
    for (&out, degs, 0..) |*beat, deg, k| beat.* = .{
        .move = "sh_leap",
        .frame = if (k + 3 < degs.len) 0 else 1,
        .hold = 1,
        .go = go,
        .deg = deg,
        .grown = grown,
        .snap = true,
    };
    return out;
}

fn retreat(frame: u8) Beat {
    return .{ .move = "walk", .frame = frame, .hold = 3, .go = -8, .deg = -150 };
}

fn chopped(frame: u8, hold: u8, go: f64, grown: f64) Beat {
    return .{
        .move = "sh_leap",
        .frame = frame,
        .hold = hold,
        .go = go,
        .out = .cubic,
        .deg = if (frame == 2) -5 else -40,
        .grown = grown,
        .snap = frame == 2,
    };
}

// the wheel comes straight out of the dash; held he slides on and winds up as he goes
fn dash_beats(comptime show: Show) []const Beat {
    const tap = show.rolls[0];
    const held = show.rolls[1];
    const tap_end = tap[tap.len - 1].at;
    const held_end = held[held.len - 1].at;
    const load = [_]Beat{
        // he winds up while the rush still carries him, his heels in the grass
        .{ .move = "sh_leap", .hold = 6, .go = 6, .out = .cubic, .deg = -172, .grown = 1.15 },
        .{ .move = "sh_leap", .hold = 4, .go = 2, .deg = -166, .grown = 1.3 },
    };
    return &([_]Beat{.{ .move = "idle", .hold = 2 }} ++ dashed() ++
        wind(&.{ -158, -136, -112, -86, -62 }, 1, 1) ++ [_]Beat{
        .{ .move = "sh_roll", .hold = tap_end - tap[0].at, .go = 2, .deg = 0, .snap = true },
        chopped(2, 7, 3, 1),
        chopped(3, 5, -9, 1),
        retreat(3),
        retreat(1),
        retreat(0),
        retreat(3),
        .{ .move = "idle", .hold = 60 - tap_end - 24 },
    } ++ dashed() ++ load ++ wind(&.{ -140, -114, -87 }, 1, 1.3) ++ [_]Beat{
        .{ .move = "sh_roll", .hold = held_end - held[0].at, .go = 7, .deg = 0, .snap = true },
        chopped(2, 10, 3, 1.3),
        chopped(3, 8, -8, 1),
    });
}

fn beats(comptime level: usize) []const Beat {
    const show = show_of(level);
    if (show.dashes) return dash_beats(show);
    const tap = show.rolls[0];
    const held = show.rolls[1];
    const tap_end = tap[tap.len - 1].at;
    const held_end = held[held.len - 1].at;
    const back: f64 = if (level == 0) -5 else 6;
    const away: f64 = 4;
    const rest = show.land[0] + back;
    return &.{
        .{ .move = "idle", .hold = 5 },
        .{ .move = "sh_leap", .hold = 5, .go = -2, .deg = -190 },
        .{ .move = "sh_leap", .hold = tap[0].at - 12, .go = -1, .deg = -160 },
        .{ .move = "sh_leap", .frame = 1, .hold = 2, .go = 7, .deg = -100, .snap = true },
        .{
            .move = "sh_roll",
            .hold = tap_end - tap[0].at,
            .go = show.land[0] - show.start - 4,
            .deg = 0,
            .snap = true,
        },
        .{ .move = "sh_leap", .frame = 2, .hold = 8, .go = 0, .deg = -5, .snap = true },
        .{
            .move = "sh_leap",
            .frame = 3,
            .hold = 7,
            .go = back,
            .out = .cubic,
            .deg = -40,
        },
        .{ .move = "idle", .hold = 56 - tap_end - 15 },
        .{ .move = "sh_leap", .hold = 5, .deg = -190 },
        .{ .move = "sh_leap", .hold = 6, .go = -1, .deg = -168, .grown = 1.15 },
        .{ .move = "sh_leap", .hold = held[0].at - 68, .go = -1, .deg = -160, .grown = 1.3 },
        .{ .move = "sh_leap", .frame = 1, .hold = 1, .go = 6, .deg = -90, .snap = true },
        .{
            .move = "sh_roll",
            .hold = held_end - held[0].at,
            .go = show.land[1] - rest - 4,
            .deg = 0,
            .snap = true,
        },
        .{
            .move = "sh_leap",
            .frame = 2,
            .hold = 9,
            .go = 1,
            .out = .cubic,
            .deg = -5,
            .grown = show.chop,
            .snap = true,
        },
        .{
            .move = "sh_leap",
            .frame = 3,
            .hold = 8,
            .go = away,
            .out = .cubic,
            .deg = -40,
            .grown = 1.1,
        },
    };
}

const Wheel = struct { x: f64, y: f64, deg: f64, pace: f64, age: usize };

fn wheel_at(nodes: []const Node, t: usize) ?Wheel {
    if (t < nodes[0].at or t >= nodes[nodes.len - 1].at) return null;
    const next = for (nodes[1..], 1..) |node, k| {
        if (t < node.at) break k;
    } else unreachable;
    const a = nodes[next - 1];
    const b = nodes[next];
    const long = float(b.at - a.at);
    const u = float(t - a.at) / long;
    return .{
        .x = a.x + (b.x - a.x) * u,
        .y = ground - (a.high + (b.high - a.high) * u),
        .deg = a.deg + (b.deg - a.deg) * u,
        .pace = (b.deg - a.deg) / long,
        .age = t - nodes[0].at,
    };
}

pub fn draw(comptime level: usize) fn (kit.Cast, []Canvas) anyerror!void {
    return struct {
        fn draw(cast: kit.Cast, out: []Canvas) anyerror!void {
            return scene(cast, out, level);
        }
    }.draw;
}

fn scene(cast: kit.Cast, out: []Canvas, comptime case: usize) !void {
    const level = if (case == 3) 1 else case;
    const look = great_blade.looks[level];
    const show = show_of(case);
    const acts = great_blade.plan(show.start, comptime beats(case));
    var poses: [great_blade.frames]kit.Pose = undefined;
    for (&poses, acts) |*pose, act| pose.* = act.pose;
    const layer = try kit.fresh(cast);
    for (out, 0..) |c, t| {
        const act = acts[t];
        const nodes = show.rolls[if (t < 56) 0 else 1];
        const first = nodes[0].at;
        const down = nodes[nodes.len - 1].at;
        const notches: [3]usize = if (show.dashes) .{ 76, 73, 69 } else .{ 74, 70, 65 };
        const charging = t >= show.charge and t < first;
        const at = wheel_at(nodes, t);
        if (charging) kit.glow(c, act.x() - 6, float(t - show.charge) * 0.8, look.ramp[1]);
        if (at) |w| kit.glow(c, w.x, 15, look.ramp[1]);
        rut(c, look, nodes, t);
        if (show.dashes) skid(c, look, acts[60..show.rolls[1][0].at], t);
        if (since(t, down)) |age| {
            if (age < 7) kit.glow(c, act.x() + 16, 20 - float(age) * 2, look.ramp[1]);
            great_blade.dust(c, act.x() + 14, age, 4, 1, true);
        }
        for (show.prey, 0..) |prey, k| {
            // the same big foe takes the tap and the hold
            if (show.dashes and (k == 0) != (t < 56)) continue;
            try victim(c, cast, look, t, prey, nodes);
        }
        spray(c, nodes, show.prey, t);
        if (show.dashes) cyborg_ideas.trail(c, cast, &poses, t);
        if (at) |w| {
            try saw(c, layer, cast, look, level, w);
        } else {
            unroll(layer, look, act, t, down, show.chop);
            kit.lay(c, layer, look.edge, ground);
            if (show.dashes) wake(c, &poses, t);
            const leaps = act.pose.frame == 1 and t < first;
            const rises: f64 = if (show.dashes) 2 * float(4 -| (first -| t)) else 6;
            const how = great_blade.Hold{ .lift = if (leaps) rises else 0 };
            great_blade.him(c, cast, act.pose, how);
            const hand = great_blade.hand(cast, act.pose, how);
            const tremble: f64 = if (charging and t > 68 and t % 2 == 0) 3 else 0;
            const deg = act.deg + tremble;
            try great_blade.beam(c, cast, level, hand, deg, act.grown);
            if (charging) {
                const notch: ?usize = for (notches) |n| {
                    if (since(t, n)) |age| break age;
                } else null;
                const tip = great_blade.point(level, hand, act.deg, act.grown);
                great_blade.charge(c, look, hand, tip, t, notch);
            }
        }
        for (show.prey) |prey| for (prey.bites) |bite| if (bite.last) {
            great_blade.shake(c, t -% bite.at, if (t > 58) 3 else 2);
        };
    }
}

// the air behind him while he is quicker than an eye follows
fn wake(c: Canvas, poses: []const kit.Pose, t: usize) void {
    if (t == 0 or !cyborg_ideas.is(poses[t].move, "dash")) return;
    const gone = poses[t].x - poses[t - 1].x;
    if (gone < 4) return;
    for ([_]f64{ 17, 12, 5 }, 0..) |high, k| {
        const from = poses[t].x - 6 - float(k % 2) * 3;
        const y = ground - high;
        const tones = [2]kit.Color{ .snow, .sky };
        c.line(from - gone * (2.2 - 0.4 * float(k)), y, from, y, &.{tones[k % 2]});
    }
}

// the curled body hung on the wheel by its middle, turned in steps of 22.5
fn curled(c: Canvas, cast: kit.Cast, at: [2]f64, deg: f64) void {
    const rows = cast.rig("sh_roll").frames[0];
    var low = [2]f64{ 99, 99 };
    var top = [2]f64{ 0, 0 };
    for (rows, 0..) |line, j| for (line, 0..) |index, i| {
        if (index == 0 or index == art.Grid.hole) continue;
        low = .{ @min(low[0], float(i)), @min(low[1], float(j)) };
        top = .{ @max(top[0], float(i)), @max(top[1], float(j)) };
    };
    const mid = [2]f64{ @round((low[0] + top[0]) / 2), @round((low[1] + top[1]) / 2) };
    const turn = std.math.degreesToRadians(@round((deg + 45) / 22.5) * 22.5);
    const far = 15;
    var dy: f64 = -far;
    while (dy <= far) : (dy += 1) {
        const y = @round(at[1]) + dy;
        if (y > ground) break;
        var dx: f64 = -far;
        while (dx <= far) : (dx += 1) {
            const i = @round(mid[0] + dx * @cos(turn) + dy * @sin(turn));
            const j = @round(mid[1] - dx * @sin(turn) + dy * @cos(turn));
            if (i < 0 or j < 0 or j >= float(rows.len)) continue;
            const line = rows[@intFromFloat(j)];
            if (i >= float(line.len)) continue;
            const index = line[@intFromFloat(i)];
            if (index == 0 or index == art.Grid.hole) continue;
            // the sleeve turned to us is the brightest flat of the whole wheel: dark, with a fold
            if (index == @backingInt(kit.Color.pink)) {
                const fold = @mod(i + j, 7) == 0;
                c.put(@round(at[0]) + dx, y, if (fold) .wine else .purple);
            } else c.put_raw(@round(at[0]) + dx, y, index);
        }
    }
}

fn saw(
    c: Canvas,
    layer: Canvas,
    cast: kit.Cast,
    look: Look,
    level: usize,
    w: Wheel,
) !void {
    const at = [2]f64{ w.x, w.y };
    // the faster it turns, the longer the light behind the blade
    const tail = std.math.clamp(w.pace * 4.2, 130, 300);
    great_blade.crescent(layer, look, .{
        .at = at,
        .rx = size + 2,
        .ry = size + 2,
        .from = w.deg - @min(tail, 60 + float(w.age) * 60),
        .to = w.deg,
        .thick = 7,
        .age = if (w.age < 2) 0 else 1 + w.age % 2,
        .torn = 0.12,
        .seed = w.age / 2,
    });
    kit.lay(c, layer, look.edge, ground);
    curled(c, cast, at, w.deg);
    const reach = great_blade.reach(level);
    try great_blade.beam(c, cast, level, kit.polar(at, w.deg, 5), w.deg, (size + 1) / reach);
}

// the wheel opens into one last chop
fn unroll(
    layer: Canvas,
    look: Look,
    act: great_blade.Act,
    t: usize,
    down: usize,
    grown: f64,
) void {
    const age = since(t, down) orelse return;
    if (age > 4) return;
    const big: f64 = if (t > 58) 27 * @max(1, grown / 1.4) else 21;
    great_blade.crescent(layer, look, .{
        .at = .{ act.x() + 4, ground - 10 },
        .rx = big,
        .ry = big * 0.92,
        .from = -170,
        .to = 26,
        .thick = big * 0.42,
        .age = age,
        .eat = ([5]f64{ 0, 0.15, 0.45, 0.66, 0.84 })[age],
        .torn = ([5]f64{ 0, 0, 0.3, 0.45, 0.6 })[age],
    });
}

// held out of the dash: both heels plough while he winds up
fn skid(c: Canvas, look: Look, rushes: []const great_blade.Act, t: usize) void {
    const brakes = rush.len;
    const age = since(t, 60 + brakes) orelse return;
    const from = rushes[brakes].x() - 8;
    const to = rushes[@min(brakes + age, rushes.len - 1)].x() - 6;
    great_blade.furrow(c, look, from, to, age, 30);
    const heel = [2]f64{ to + 3, ground };
    for (0..@min(age, 6)) |born| kit.clods(c, heel, age - born, born, .{
        .n = 2,
        .up = 2.2,
        .out = 0.6,
        .lean = 1.4,
        .grass = true,
        .rest = 4,
    });
    great_blade.dust(c, to + 2, age, 5, 0.8, false);
}

// where the rim runs on the ground it cuts the turf and throws it back
fn rut(c: Canvas, look: Look, nodes: []const Node, t: usize) void {
    const first = nodes[0].at;
    const down = nodes[nodes.len - 1].at;
    for (first..@max(first, @min(t + 1, down))) |born| {
        const w = wheel_at(nodes, born) orelse continue;
        if (w.y + size < ground - 2) continue;
        great_blade.furrow(c, look, w.x - 3, w.x + 3, t - born, 34);
        if (born % 2 == 0) kit.clods(c, .{ w.x - 5, ground }, t - born, born, .{
            .n = 2,
            .up = 3.2,
            .out = 0.7,
            .lean = -2.6,
            .grass = true,
            .rest = 5,
        });
    }
}

// sparks leave the way the rim runs: down in front, back under him
fn spray(c: Canvas, nodes: []const Node, all: []const Prey, t: usize) void {
    const life = 6;
    for (t -| (life - 1)..t + 1) |born| {
        const w = wheel_at(nodes, born) orelse continue;
        const bitten = for (all) |prey| {
            if (prey.end == .wall) continue;
            const last = prey.bites[prey.bites.len - 1].at;
            if (born >= prey.bites[0].at and born <= last) break prey;
        } else continue;
        const age = float(t - born);
        const middle = [2]f64{ bitten.x, ground - 6 };
        const aim = std.math.radiansToDegrees(
            std.math.atan2(middle[1] - w.y, middle[0] - w.x),
        );
        const from = kit.polar(.{ w.x, w.y }, aim, size - 1);
        for (0..6) |k| {
            const seed = born * 7 + k * 3;
            const deg = aim + 90 + 46 * (great_blade.noise(seed, 5) - 0.4);
            const quick = 3 + 5 * great_blade.noise(seed, 9);
            const far = 2 + age * quick;
            const long = (4 + 6 * great_blade.noise(seed, 2)) * (1 - age / life);
            var a = kit.polar(from, deg, far);
            var b = kit.polar(from, deg, far + long);
            const fall = age * age * 0.25;
            a[1] += fall;
            b[1] += fall;
            // what meets the ground skids off along it
            if (a[1] > ground) continue;
            b[1] = @min(b[1], ground);
            const tone = kit.hot[@min(3, (t - born + k % 2) / 2 + k % 2)];
            kit.bar(c, a, b, if (age < 2 and k == 0) 2 else 1, 1, &.{tone});
        }
    }
}

fn wall(
    c: Canvas,
    cast: kit.Cast,
    look: Look,
    t: usize,
    prey: Prey,
    nodes: []const Node,
) !void {
    const first = prey.bites[0].at;
    // the wheel is thrown off it at the last bite but the chop
    const off = prey.off;
    const chop = nodes[nodes.len - 1].at;
    const last = prey.bites[prey.bites.len - 1].at;
    var x = prey.x;
    var stance: wall_foe.Stance = .{};
    if (prey.walks[1] > 0) {
        const u = @min(1, float(t -| prey.walks[0]) / float(prey.walks[1] - prey.walks[0]));
        x = prey.from + (prey.x - prey.from) * u;
        if (u < 1) stance = wall_foe.walk(t);
    }
    if (since(t, first)) |age| {
        const u = @min(1, float(age + 1) / float(off - first));
        x += prey.shoved * u;
        const rattle: f64 = if (t % 2 == 0) 1 else -1;
        if (t <= off) {
            // the rim has knocked its horn up and holds it there, its heels plough
            stance = .{
                .lean = 3 + 3 * u + 0.6 * rattle,
                .horn = 180 + 62 * @min(1, float(age + 2) / 4) + 5 * rattle,
                .near = -3,
                .far = 7 + 2 * u,
                .sink = 1 + u,
            };
        } else if (t < chop) {
            const free = float(t - off) / float(chop - off);
            stance = .{ .lean = 6 - 3 * free, .horn = 242 - 34 * free, .far = 8, .sink = 1 };
        } else if (t < last) {
            // the first bite of two: it stands with the blade in it, its horn beaten down
            const now = float(t - chop);
            const deep = @min(1, (now + 1) / 3);
            stance = .{ .lean = 4 - 3 * deep, .horn = 200 - 34 * deep, .far = 8, .sink = 1 + deep };
        } else {
            const now = float(t - last);
            const down = 1 - @min(1, @max(0, now - 7) / 12);
            x += (if (t < 58) @as(f64, 1) else 4) * @min(1, (now + 1) / 4);
            stance = .{
                .lean = 2 * down,
                .horn = 180 - 40 * down,
                .near = -4 - 2 * down,
                .far = 4 + 5 * down,
                .sink = 5 * down,
            };
        }
        great_blade.furrow(c, look, prey.x + 5, x + stance.far - 1, age, 40);
        for (0..@min(age + 1, off - first)) |born| {
            if (born % 3 != 0) continue;
            const was = prey.x + 9 + prey.shoved * float(born) / float(off - first);
            kit.clods(c, .{ was, ground }, age - born, first + born, .{
                .n = 2,
                .up = 2.6,
                .out = 0.6,
                .lean = 1.8,
                .grass = true,
                .rest = 5,
            });
        }
    }
    fountain(c, look, nodes, x + 3, first, off, t);
    try great_blade.foe(c, cast, look, t, x, .{
        .bites = prey.bites,
        .heavy = true,
        .core = 12,
        .near = 3,
        .peak = if (t > 56) 36 else 28,
        .aim = -20,
        .stance = stance,
    });
    if (t >= chop) great_blade.impacts(c, look, t, .{ x + 8, ground - 9 }, -8, prey.bites);
    if (last > chop) split(c, look, x - 10, since(t, last) orelse return);
}

fn thrown_spark(from: [2]f64, aim: f64, quick: f64, age: f64) [2]f64 {
    const at = kit.polar(from, aim, quick * age);
    return .{ at[0], at[1] + 0.33 * age * age };
}

// level 3: the second bite goes through it into the ground, which opens under its knees
fn split(c: Canvas, look: Look, from: f64, age: usize) void {
    const life = 16;
    if (age >= life) return;
    const now = float(age);
    const long = 40 * @min(1, (now + 1) / 3);
    great_blade.furrow(c, look, from, from + long, age, life);
    for (0..5) |k| {
        const at = 4 + 9 * float(k);
        if (at > long) continue;
        const tall = ([5]f64{ 7, 11, 14, 10, 6 })[k] * (1 - now / life);
        const deg = -112 + 11 * float(k);
        const foot = [2]f64{ from + at, ground + 1 };
        kit.bar(c, foot, kit.polar(foot, deg, tall + 1), 4, 1, &.{look.edge});
        kit.bar(c, foot, kit.polar(foot, deg, tall), 2, 1, &.{look.ramp[if (age < 4) 0 else 1]});
    }
}

// what the rim tears off leaves over his back and over the big one's head, behind its horn: white
// and the blade's own light, it cools to fire only once it is past `back`
fn fountain(
    c: Canvas,
    look: Look,
    nodes: []const Node,
    back: f64,
    first: usize,
    off: usize,
    t: usize,
) void {
    const life = 13;
    if (t < first or t >= off + life) return;
    for (@max(first, t -| (life - 1))..@min(off, t) + 1) |born| {
        const w = wheel_at(nodes, born) orelse continue;
        const age = float(t - born);
        const strong = 0.6 + 0.4 * float(born - first) / float(off - first);
        for (0..5) |k| {
            const seed = born * 11 + k * 5;
            const own = great_blade.noise(seed, 3);
            const from = kit.polar(.{ w.x, w.y }, -118 + 34 * own, size + 2);
            const quick = (4.4 + 3.6 * great_blade.noise(seed, 8)) * strong;
            const aim = -58 + 34 * own;
            const a = thrown_spark(from, aim, quick, age);
            const b = thrown_spark(from, aim, quick, age + 1.5 - age / life * 0.7);
            if (a[1] > ground) continue;
            const cooled = kit.hot[@min(3, 1 + (t - born) / 5 + k % 2)];
            const wide: f64 = if (age < 9 and k % 2 == 0) 2 else 1;
            const own_light = look.ramp[if (age < 2 or k % 3 == 0) 0 else 1];
            const tone = if (a[0] > back) cooled else own_light;
            kit.bar(c, a, .{ b[0], @min(b[1], ground) }, wide, 1, &.{tone});
        }
        // and straight down its front, where the rim bites
        if (age > 4) continue;
        for (0..3) |k| {
            const from = [2]f64{ w.x + size + 1, w.y - 2 + 3 * float(k) };
            const deg = 84 + 40 * great_blade.noise(born * 5 + k * 3, 6);
            const a = kit.polar(from, deg, age * 3.4);
            const b = kit.polar(from, deg, age * 3.4 + 4 - age * 0.6);
            if (a[1] > ground) continue;
            const tone = look.ramp[@min(2, t - born)];
            kit.bar(c, a, .{ b[0], @min(b[1], ground) }, if (age < 2) 2 else 1, 1, &.{tone});
        }
    }
}

fn victim(
    c: Canvas,
    cast: kit.Cast,
    look: Look,
    t: usize,
    prey: Prey,
    nodes: []const Node,
) !void {
    if (prey.end == .wall) return wall(c, cast, look, t, prey, nodes);
    const first = prey.bites[0].at;
    const last = prey.bites[prey.bites.len - 1].at;
    if (prey.end == .flat and t < prey.walks[0]) return;
    var how = great_blade.Foe{
        .bites = prey.bites,
        .peak = if (t < 56) 28 else 42,
        .aim = if (prey.end == .behind) 200 else -20,
    };
    var x = prey.x;
    if (t < first) {
        if (prey.walks[1] > 0) {
            const span = float(prey.walks[1] - prey.walks[0]);
            const u = @min(1, float(t -| prey.walks[0]) / span);
            x = prey.from + (prey.x - prey.from) * u;
            if (u < 1) how.walk = t;
        }
        return great_blade.foe(c, cast, look, t, x, how);
    }
    const flies = since(t, last + 1) orelse {
        const u = float(t - first) / float(last - first);
        how.sink = @round(u * 3);
        if (prey.end == .behind) x -= 6 * u;
        great_blade.impacts(c, look, t, .{ x - 4, ground - 9 }, 200, prey.bites);
        return great_blade.foe(c, cast, look, t, x, how);
    };
    const now = float(flies + 1);
    const mid = [2]f64{ x, ground - 8 };
    switch (prey.end) {
        .wall => unreachable,
        .flat => {
            great_blade.impacts(c, look, t, mid, 200, prey.bites);
            if (flies > 5) return great_blade.wreck(c, .{ x - 6, ground }, flies - 6, 5);
            how.sink = 4;
            try great_blade.foe(c, cast, look, t, x - now, how);
        },
        .ahead => {
            great_blade.impacts(c, look, t, mid, -20, prey.bites);
            const air = 12;
            if (t >= 52) return;
            how.lift = kit.toss(@min(now, air), 3, 0.5);
            x += (100 - prey.x) * @min(now, air) / air;
            if (now > air) great_blade.dust(c, x, flies - 11, 7, 0.8, true);
            try great_blade.foe(c, cast, look, t, x, how);
        },
        .behind => {
            great_blade.impacts(c, look, t, .{ x - 8, ground - 7 }, 200, prey.bites);
            const air = 13;
            x -= 6 + 3.1 * @min(now, air);
            if (now > air) return great_blade.wreck(c, .{ x, ground }, flies - 13, 8);
            how.lift = kit.toss(now, 4, 8.0 / @as(f64, air));
            how.turn = -30 * now;
            try great_blade.foe(c, cast, look, t, x, how);
        },
    }
}
