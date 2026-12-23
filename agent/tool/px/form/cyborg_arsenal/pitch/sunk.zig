//! the heavy: the pitch he keeps goes into the ground and is spent there; silent, it is a dull push

const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const ease = @import("engine:ease.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const pitch_brass = @import("brass.zig");
const drawn_fork = @import("cyborg_drawn").fork_brass;
const overtone = @import("cyborg_drawn").overtone;
const shaken = @import("shaken.zig");
const sand_figure = @import("cyborg_drawn").sand_figure;

const float = form_fx.float;
const ground = form_fx.ground;
const since = cyborg_ideas.since;
const Cast = cyborg_ideas.Cast;
const Key = cyborg_ideas.Key;
const beat = pitch_brass.beat;
const hop = drawn_fork.hop;
const part = overtone.part;

// the pattern of one, two and three waves: always finer, always wider
const modes = [_][2]f64{ .{ 1, 2 }, .{ 2, 3 }, .{ 3, 5 } };
const reach = [_]f64{ 0.5, 0.76, 1 };
const runs = 6;

/// the pattern as the waves that have gone in have made it, the last one still running out
pub fn opened(t: usize, sink: drawn_fork.Sink, how: sand_figure.Figure) sand_figure.Figure {
    const waves: usize = @intFromFloat(sink.waves);
    const last = @min(waves - 1, (t -| (sink.at + 1)) / sink.each);
    const age = t -| (sink.at + 1 + last * sink.each);
    const far = reach[last] / reach[waves - 1];
    const before = if (last > 0) reach[last - 1] / reach[waves - 1] else 0;
    const front = far * ease.out(.cubic, part(age + 1, 0, runs));
    var out = how;
    out.mode = modes[last];
    out.before = if (last > 0) modes[last - 1] else null;
    out.front = if (age + 1 < runs) front else 1;
    out.grown = @max(before, front);
    return out;
}

const middle = 116;

pub fn plowed(comptime steps: usize, comptime go: f64) [steps]Key {
    var out: [steps]Key = undefined;
    for (&out, 0..) |*key, i| key.* = .{
        .move = "fk_plow",
        .frame = i % 4,
        .hold = 5,
        .go = go,
    };
    return out;
}

// he comes with the three waves of the last fight on the fork
const comes = [_]Key{
    .{ .move = "fk_carry", .frame = 0, .hold = 5, .go = 2 },
    .{ .move = "fk_carry", .frame = 1, .hold = 5, .go = 2 },
    .{ .move = "fk_stamp", .frame = 0, .hold = 9, .go = 1 },
    .{ .move = "fk_stamp", .frame = 1, .hold = 4, .go = 4 },
    .{ .move = "fk_press", .frame = 0, .hold = 4 },
};
const spent = comes ++ plowed(5, 3) ++ [_]Key{
    .{ .move = "fk_press", .frame = 4, .hold = 4, .go = -3 },
    .{ .move = "fk_stamp", .frame = 3, .hold = 5, .go = -2 },
    .{ .move = "fk_stamp", .frame = 4, .hold = 13, .go = -4, .out = .cubic },
    .{ .move = "fk_stamp", .frame = 0, .hold = 8, .go = 5 },
    .{ .move = "fk_stamp", .frame = 1, .hold = 4, .go = 5 },
    .{ .move = "fk_press", .frame = 0, .hold = 6 },
    .{ .move = "fk_stamp", .frame = 3, .hold = 4, .go = -3 },
    .{ .move = "fk_cut", .frame = 0, .hold = 5, .go = 7 },
    .{ .move = "fk_cut", .frame = 1, .hold = 3, .go = 12, .out = .cubic },
    .{ .move = "fk_cut", .frame = 2, .hold = 9, .go = -13, .out = .cubic },
    .{ .move = "fk_listen", .frame = 1, .hold = 6 },
    .{ .move = "fk_listen", .frame = 2, .hold = 5 },
    .{ .move = "idle", .hold = 9 },
};
const flung = [_]Key{
    .{ .move = "fk_stamp", .frame = 3, .hold = 5, .go = -2 },
    .{ .move = "fk_stamp", .frame = 4, .hold = 18, .go = -4, .out = .cubic },
    .{ .move = "fk_listen", .frame = 2, .hold = 8 },
    .{ .move = "idle", .hold = 12 },
};
const shoved = comes ++ plowed(9, 2.2) ++ [_]Key{
    .{ .move = "fk_press", .frame = 4, .hold = 4, .go = -3 },
} ++ flung;
const kept = comes ++ plowed(5, 3) ++ [_]Key{
    .{ .move = "fk_press", .frame = 2, .hold = 5, .go = 2 },
    .{ .move = "fk_press", .frame = 3, .hold = 3 },
    .{ .move = "fk_press", .frame = 2, .hold = 3 },
    .{ .move = "fk_press", .frame = 3, .hold = 3 },
    .{ .move = "fk_press", .frame = 4, .hold = 4, .go = -3 },
    .{ .move = "fk_press", .frame = 5, .hold = 3 },
    .{ .move = "fk_press", .frame = 4, .hold = 3 },
    .{ .move = "fk_press", .frame = 5, .hold = 3 },
    .{ .move = "fk_press", .frame = 4, .hold = 3 },
    .{ .move = "fk_press", .frame = 5, .hold = 4 },
} ++ flung;

/// the fork driven in: what it throws up is the level's own
pub fn driven(c: Canvas, at: [2]f64, t: usize, blow: usize, lets: usize, level: usize) void {
    const voice = overtone.voices[level - 1];
    if (t >= blow and t < lets) kit.glow(c, at[0], 9, voice.light);
    const age = since(t, blow) orelse return;
    const foot = [2]f64{ at[0], ground };
    kit.burst(c, foot, age, 6, 11, &.{ .snow, voice.low, voice.rim, voice.low });
    kit.clods(c, foot, age, 11, .{ .n = 6, .up = 3.4, .grass = true });
    overtone.chips(c, foot, age, 4, .{
        .n = if (level == 3) 3 else 5,
        .aim = -62,
        .fan = 44,
        .speed = 3.6,
        .level = level,
    });
    if (level == 1) for ([_]f64{ -7, 7 }, 0..) |off, k| {
        kit.puff(c, foot[0] + off, ground, 3.4, age, 18, 2 + k * 3);
    };
}

/// the fork stands in the open middle of the figure, which goes where he walks it
fn round(poses: []const cyborg_ideas.Pose, t: usize, blow: usize, lets: usize) [2]f64 {
    return .{ poses[@min(@max(t, blow + 4), lets - 7)].x + 19, ground - 3 };
}

const Stamp = struct {
    level: usize,
    blow: []const usize,
    opens: usize,
    closes: usize,
    pitch: overtone.Pitch,
    given: bool,
    sinks: ?drawn_fork.Sink = null,
};

pub fn stamped(
    c: Canvas,
    cast: Cast,
    poses: []const cyborg_ideas.Pose,
    t: usize,
    how: Stamp,
) drawn_fork.Held {
    var lift: f64 = 0;
    for (how.blow) |at| lift = @max(lift, hop(t, at - 8, at, 6));
    // spent in the ground, nothing falls off the fork
    var pitch = how.pitch;
    if (how.given) pitch.fell = 0;
    return pitch_brass.hero(c, cast, poses, t, .{
        .level = how.level,
        .grown = if (how.opens == 0) 1 - part(t, how.closes, how.closes + 6) else open: {
            break :open drawn_fork.opened(t, how.opens, how.closes);
        },
        .lift = lift,
        .rung = how.blow,
        .floor = ground + 3,
        .pitch = pitch,
        .given = how.given,
        .sinks = how.sinks,
    });
}

fn furrow(c: Canvas, x: f64, t: usize) void {
    if (t % 3 == 0) kit.clods(c, .{ x + 3, ground }, 3, t, .{ .n = 3, .up = 2, .grass = true });
}

// three waves go in and throw both; then the fork is silent, the same stab is a push of dust, and
// the next blow is one wave again
pub fn heavy_1(cast: Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(start, &spent);
    const blow = beat(&spent, "fk_stamp", 1, 0) + 1;
    const dull = beat(&spent, "fk_stamp", 1, 1) + 1;
    const lets = beat(&spent, "fk_stamp", 3, 0);
    const cut = beat(&spent, "fk_cut", 1, 0) + 1;
    const falls = beat(&spent, "fk_listen", 2, 0);
    const sink: drawn_fork.Sink = .{ .at = blow, .waves = 3 };
    const pitch = [_]overtone.Step{
        .{ .at = 0, .waves = 3 },
        .{ .at = blow, .waves = 0 },
        .{ .at = cut, .waves = 1 },
        .{ .at = falls, .waves = 0 },
    };
    const mobs = [_]f64{ 92, 120 };
    const near_hits = [_]shaken.Hit{
        .{ .at = dull + 2, .push = 9 },
        .{ .at = cut, .push = 4 },
    };
    const far_hits = [_]shaken.Hit{.{ .at = dull + 5, .push = 6 }};
    for (out, 0..) |c, t| {
        const tone = overtone.pitch(&pitch, t);
        const at = round(&poses, t, blow, lets);
        const near = shaken.moved(t, mobs[0], &near_hits);
        const far = shaken.moved(t, mobs[1], &far_hits);
        if (t > blow and t < lets + 12) sand_figure.figure(c, at, t, opened(t, sink, .{
            .level = 1,
            .gone = part(t, lets + 2, lets + 12),
            .hot = t + 1 >= lets and t < lets + 3,
            .rx = 48,
            .ry = 19,
            .under = if (t < lets) &mobs else &.{},
        }));
        if (since(t, dull)) |age| {
            sand_figure.thud(c, .{ poses[dull].x + 16, ground - 1 }, age, ground);
        }
        const flies = [_]usize{ lets + 1, lets + 3 };
        for ([_]f64{ near.x, far.x }, flies, 0..) |x, off, k| {
            const flown = part(t, off, off + 20);
            const holds = t >= blow + 4 + 7 * k and t < off;
            const reels = if (k == 0) near.hurt else far.hurt;
            try shaken.foe(c, cast, t, @round(x + 4 * flown), .{
                .ringing = if (holds) 0.75 else 0,
                .flash = t == off or (k == 0 and t == cut),
                .lift = hop(t, off, off + 20, 17),
                .turn = if (flown < 1) 360 * flown else 0,
                .hurt = reels or (t >= off and t < off + 24),
            });
        }
        const hero = stamped(c, cast, &poses, t, .{
            .level = 1,
            .blow = &.{ blow, dull },
            .opens = 0,
            .closes = falls + 1,
            .pitch = tone,
            .given = t >= blow and t < cut,
            .sinks = sink,
        });
        driven(c, hero.tip, t, blow, lets, 1);
        if (t > blow + 8 and t + 8 < lets) furrow(c, hero.tip[0], t);
        if (since(t, cut)) |age| {
            overtone.clang(c, .{ near.x - 10, ground - 10 }, age, 2, .{
                .level = 1,
                .size = 10,
                .aim = 30,
            });
        }
        for (mobs, flies) |x, off| if (since(t, off)) |age| {
            overtone.clang(c, .{ x, ground - 1 }, age, 7, .{ .level = 1, .size = 12, .aim = -90 });
        };
    }
}

const start = 34;
const loud = 0.8;

// the edge of the figure is a wall that walks: it shoves the near crab into the next, both into
// the third
pub fn heavy_2(cast: Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(start, &shoved);
    const blow = [_]usize{beat(&shoved, "fk_stamp", 1, 0) + 1};
    const lets = beat(&shoved, "fk_stamp", 3, 0);
    const from = [_]f64{ 86, 120, 154 };
    const sink: drawn_fork.Sink = .{ .at = blow[0], .waves = 3 };
    const apart = 26;
    const later = 2;
    var ways: [cyborg_ideas.frames][3]f64 = undefined;
    var knocks = [_]usize{ lets, lets };
    for (&ways, 0..) |*now, t| {
        const before = if (t < later) from else ways[t - later];
        now.* = from;
        if (t < blow[0]) continue;
        const open = opened(t, sink, .{ .level = 2 }).grown;
        now[0] = @max(from[0], round(&poses, t, blow[0], lets)[0] + 35 * open - 2);
        for (&knocks, 0..) |*knock, k| if (before[k] + apart > from[k + 1]) {
            now[k + 1] = before[k] + apart;
            knock.* = @min(knock.*, t);
        };
    }
    const pitch = [_]overtone.Step{
        .{ .at = 0, .waves = 3 },
        .{ .at = blow[0], .waves = 0 },
    };
    for (out, 0..) |c, t| {
        const now = ways[t];
        const knocked = t == knocks[0] or t == knocks[1];
        const at = round(&poses, t, blow[0], lets);
        const pattern = opened(t, sink, .{
            .level = 2,
            .gone = part(t, lets + 2, lets + 14),
            .hot = knocked or (t + 1 >= lets and t < lets + 3),
            .rx = 37,
            .ry = 17,
            .under = if (t < lets) &now else &.{},
        });
        const stands = t > blow[0] and t < lets + 14;
        if (stands) {
            sand_figure.figure(c, at, t, pattern);
            sand_figure.wall(c, at, t, pattern, false);
        }
        for (now, [_]f64{ -8, -3, -1 }, 0..) |x, away, k| {
            const flies = lets + 1 + 2 * k;
            const off = part(t, flies, flies + 22);
            const shivers = t < flies and t >= if (k == 0) blow[0] + 5 else knocks[k - 1];
            // the one that is run into hops, the one behind it stops short
            const jump = if (k == 0) 0 else hop(t, knocks[k - 1], knocks[k - 1] + 9, 5);
            try shaken.foe(c, cast, t -| later * k, @round(x + away * off), .{
                .level = 2,
                .ringing = if (shivers) loud else 0,
                .flash = t == flies or (k > 0 and t == knocks[k - 1]),
                .turn = if (off < 1) @as(f64, if (k == 0) -360 else 360) * off else 0,
                .lift = jump + hop(t, flies, flies + 22, if (k == 1) 27 else 17),
                .hurt = t >= flies and t < flies + 30,
            });
            const goes = t > blow[0] + 10 and t < lets and x > ways[t - 1][k];
            if (goes and t % 3 == k) kit.clods(c, .{ x + 9, ground }, 3, t + k, .{
                .n = 3,
                .up = 2,
                .grass = true,
            });
        }
        const hero = stamped(c, cast, &poses, t, .{
            .level = 2,
            .blow = &blow,
            .opens = 0,
            .closes = lets + 6,
            .pitch = overtone.pitch(&pitch, t),
            .given = t >= blow[0],
            .sinks = sink,
        });
        driven(c, hero.tip, t, blow[0], lets, 2);
        if (stands) sand_figure.wall(c, at, t, pattern, true);
        if (t > blow[0] + 8 and t + 8 < lets) furrow(c, hero.tip[0], t);
        for (knocks, 0..) |met, k| if (since(t, met)) |age| {
            overtone.clang(c, .{ ways[met][k] + 10, ground - 13 }, age, k + 2, .{
                .level = 2,
                .size = 10,
                .aim = -90,
            });
        };
        if (since(t, lets)) |age| for (ways[lets], 0..) |x, k| if (since(age, 2 * k + 1)) |own| {
            overtone.clang(c, .{ x, ground - 1 }, own, k + 4, .{
                .level = 2,
                .size = 12,
                .aim = -90,
            });
        };
    }
}

pub fn heavy_3(cast: Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(start - 2, &kept);
    const blow = [_]usize{beat(&kept, "fk_stamp", 1, 0) + 1};
    const lets = beat(&kept, "fk_stamp", 3, 0);
    const stops = beat(&kept, "fk_press", 2, 0);
    const from = [_]f64{ 88, 116, 151 };
    const risen = [_]f64{ 0.5, 1, 1, 1, 0.9, 0.8, 0.8, 0.7, 0.7, 0.6, 0.5, 0.4, 0.3, 0.2, 0.1 };
    const pitch = [_]overtone.Step{
        .{ .at = 0, .waves = 3 },
        .{ .at = blow[0], .waves = 0 },
    };
    const sink: drawn_fork.Sink = .{ .at = blow[0], .waves = 3 };
    for (out, 0..) |c, t| {
        // teeth already stand in the grass while he holds, a step higher each stage
        const teeth: f64 = 0.36 * part(t, stops, stops + 3) +
            0.12 * part(t, stops + 16, stops + 19);
        const up: f64 = if (since(t, lets)) |age| risen[@min(age / 2, risen.len - 1)] else teeth;
        if (t > blow[0] and t < lets + 32) {
            const walked = poses[stops - 1].x - poses[blow[0] + 4].x;
            const walks = poses[@min(@max(t, blow[0] + 4), stops - 1)].x - poses[stops - 1].x;
            const how = opened(t, sink, .{
                .level = 3,
                .gone = part(t, lets + 14, lets + 32),
                .hot = t + 1 >= lets and t < lets + 3,
                .rx = 60,
                .ry = 19,
                .raised = up * 16,
                .source = poses[blow[0] + 4].x + 19 - middle + walked,
                .under = if (t < lets) &from else from[2..],
                .dark = t >= stops + 2 and !(t + 1 >= lets and t < lets + 3),
            });
            sand_figure.figure(c, .{ middle + walks, ground - 6 }, t, how);
            if (t >= stops) sand_figure.needles(c, .{ middle, ground - 6 }, how);
        }
        for (from, 0..) |x, k| {
            const heavy = k == 2;
            const flies = lets + 1 + k;
            const off = part(t, flies, flies + 29);
            const on = t >= blow[0] + 3 and t < flies;
            const side: f64 = if (k == 0) -2 else 7;
            const pricked = @round(3 * teeth) + float(t / 2 % 2);
            const up_now = if (on) pricked else hop(t, flies, flies + 29, 27);
            try shaken.foe(c, cast, t, @round(x + side * off), .{
                .level = 3,
                .heavy = heavy,
                .ringing = if (on) 1 else 0,
                .flash = t == flies,
                .turn = if (off > 0 and off < 1 and !heavy) 540 * off * (1 - 0.33 * off) else 0,
                .lift = if (heavy) 0 else up_now,
                .hurt = t >= flies and t < flies + 36,
            });
        }
        const hero = stamped(c, cast, &poses, t, .{
            .level = 3,
            .blow = &blow,
            .opens = 0,
            .closes = lets + 6,
            .pitch = overtone.pitch(&pitch, t),
            .given = t >= blow[0],
            .sinks = sink,
        });
        driven(c, hero.tip, t, blow[0], lets, 3);
        for (from, 0..) |x, k| if (since(t, lets + 1 + k)) |age| {
            overtone.clang(c, .{ x, ground - 2 }, age, k + 2, .{
                .level = 3,
                .size = 15,
                .aim = -90,
                .spikes = false,
            });
            kit.clods(c, .{ x, ground }, age, k * 7, .{
                .n = 5,
                .up = 3.4,
                .out = 2.4,
                .grass = true,
            });
        };
    }
}
