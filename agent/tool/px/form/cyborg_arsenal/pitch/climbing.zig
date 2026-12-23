//! the whole rule in two scenes: the pitch climbs, is carried on, is spent; and what a big one does

const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const ease = @import("engine:ease.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const pitch_brass = @import("brass.zig");
const parted = @import("cyborg_drawn").parted;
const drawn_fork = @import("cyborg_drawn").fork_brass;
const overtone = @import("cyborg_drawn").overtone;
const shaken = @import("shaken.zig");
const sand_figure = @import("cyborg_drawn").sand_figure;
const sunk = @import("sunk.zig");

const float = form_fx.float;
const ground = form_fx.ground;
const since = cyborg_ideas.since;
const Cast = cyborg_ideas.Cast;
const Key = cyborg_ideas.Key;
const beat = pitch_brass.beat;
const part = overtone.part;

const aims = [_]f64{ 30, -50, 0, 60 };

// after each blow he stands off, so that the waves on the fork can be counted
fn chain(comptime over: f64) [13]Key {
    return .{
        .{ .move = "idle", .hold = 2 },
        .{ .move = "fk_cut", .frame = 0, .hold = 5, .go = 8 },
        .{ .move = "fk_cut", .frame = 1, .hold = 3, .go = 14, .out = .cubic },
        .{ .move = "fk_cut", .frame = 2, .hold = 8, .go = -14, .out = .cubic },
        .{ .move = "fk_back", .frame = 0, .hold = 3, .go = 9 },
        .{ .move = "fk_back", .frame = 1, .hold = 3, .go = 10, .out = .cubic },
        .{ .move = "fk_back", .frame = 2, .hold = 7, .go = -15, .out = .cubic },
        .{ .move = "fk_stab", .frame = 0, .hold = 4 },
        .{ .move = "fk_stab", .frame = 1, .hold = 3, .go = 13, .out = .cubic },
        .{ .move = "fk_stab", .frame = 2, .hold = 8, .go = -24, .out = .cubic },
        .{ .move = "fk_break", .frame = 0, .hold = 6, .go = 18 },
        .{ .move = "fk_break", .frame = 1, .hold = 4, .go = 13, .out = .cubic },
        .{ .move = "fk_break", .frame = 2, .hold = 4, .go = over, .out = .cubic },
    };
}

fn struck(comptime keys: []const Key) [4]usize {
    return .{
        beat(keys, "fk_cut", 1, 0) + 1,
        beat(keys, "fk_back", 1, 0) + 1,
        beat(keys, "fk_stab", 1, 0) + 1,
        beat(keys, "fk_break", 1, 0) + 1,
    };
}

const carried = chain(-20) ++ [_]Key{
    .{ .move = "fk_carry", .frame = 0, .hold = 4, .go = 6 },
    .{ .move = "fk_carry", .frame = 1, .hold = 4, .go = 9 },
    .{ .move = "fk_carry", .frame = 2, .hold = 4, .go = 15 },
    .{ .move = "fk_cut", .frame = 0, .hold = 4, .go = 6 },
    .{ .move = "fk_cut", .frame = 1, .hold = 3, .go = 14, .out = .cubic },
    .{ .move = "fk_cut", .frame = 2, .hold = 7, .go = -12, .out = .cubic },
    .{ .move = "fk_stamp", .frame = 0, .hold = 6, .go = 5 },
    .{ .move = "fk_stamp", .frame = 1, .hold = 3, .go = 5 },
    .{ .move = "fk_press", .frame = 0, .hold = 7 },
    .{ .move = "fk_press", .frame = 1, .hold = 8 },
    .{ .move = "fk_stamp", .frame = 3, .hold = 4 },
    .{ .move = "fk_stamp", .frame = 4, .hold = 9, .go = -3, .out = .cubic },
    .{ .move = "fk_listen", .frame = 2, .hold = 4 },
    .{ .move = "idle", .hold = 7 },
};

/// one, two, three; torn apart it takes one along; one blow on the next foe is three again; then
/// all of it goes into the ground
pub fn pitched(cast: Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(16, &carried);
    const blows = struck(&carried);
    const again = beat(&carried, "fk_cut", 1, 1) + 1;
    const sinks = beat(&carried, "fk_stamp", 1, 0) + 1;
    const lets = beat(&carried, "fk_stamp", 3, 0);
    const mobs = [_]f64{ 76, 124, 153 };
    const hits = [_]shaken.Hit{
        .{ .at = blows[0], .push = 3 },
        .{ .at = blows[1], .push = 3 },
        .{ .at = blows[2], .push = 4 },
    };
    const pitch = [_]overtone.Step{
        .{ .at = blows[0], .waves = 1 },
        .{ .at = blows[1], .waves = 2 },
        .{ .at = blows[2], .waves = 3 },
        .{ .at = blows[3] + 7, .waves = 2 },
        .{ .at = again, .waves = 3 },
        .{ .at = sinks, .waves = 0 },
    };
    const sink: drawn_fork.Sink = .{ .at = sinks, .waves = 3 };
    for (out, 0..) |c, t| {
        const tone = overtone.pitch(&pitch, t);
        const first = shaken.moved(t, mobs[0], &hits);
        const second = shaken.moved(t, mobs[1], &.{.{ .at = again, .push = 3 }});
        const at = [2]f64{ poses[@max(t, sinks + 4)].x + 21, ground - 3 };
        if (t > sinks and t < lets + 14) sand_figure.figure(c, at, t, sunk.opened(t, sink, .{
            .level = 1,
            .gone = part(t, lets + 3, lets + 14),
            .hot = t + 1 >= lets and t < lets + 3,
            .rx = 46,
            .ry = 18,
            .under = if (t < lets) &.{ second.x, mobs[2] } else &.{},
        }));
        if (since(t, blows[3])) |age| {
            try shaken.apart(c, cast, first.x, age, .{ .level = 1, .hang = 5 });
        } else {
            const rings = if (t < blows[0]) 0 else float(tone.waves) / 3;
            try shaken.foe(c, cast, t, first.x, .{
                .ringing = rings,
                .flash = first.flash,
                .hurt = first.hurt,
            });
        }
        for ([_]f64{ second.x, mobs[2] }, 0..) |x, k| {
            const flies = lets + 1 + 2 * k;
            const flown = part(t, flies, flies + 14);
            const tuned = k == 0 and t >= again + 2 and t < flies;
            const stood_on = t >= sinks + 6 + 5 * k and t < flies;
            try shaken.foe(c, cast, t, @round(x + 6 * flown), .{
                .ringing = if (tuned or stood_on) 1 else 0,
                .flash = t == flies or (k == 0 and second.flash),
                .lift = drawn_fork.hop(t, flies, flies + 14, 22),
                .turn = if (flown < 1) 540 * flown * (1 - 0.33 * flown) else 0,
                .hurt = (k == 0 and second.hurt and t < flies) or (t >= flies and t < flies + 24),
            });
        }
        const hero = sunk.stamped(c, cast, &poses, t, .{
            .level = 1,
            .blow = &.{sinks},
            .opens = 2,
            .closes = lets + 6,
            .pitch = tone,
            .given = t >= sinks,
            .sinks = sink,
        });
        sunk.driven(c, hero.tip, t, sinks, lets, 1);
        for (blows, aims, 0..) |blow, aim, k| if (since(t, blow)) |age| {
            overtone.clang(c, .{ mobs[0] - 12 + float(k) * 3, ground - 10 }, age, k * 5 + 2, .{
                .level = 1,
                .size = if (k == 3) 16 else 9 + float(k),
                .aim = aim,
            });
        };
        if (since(t, again)) |age| {
            const spot = [2]f64{ mobs[1] - 12, ground - 10 };
            overtone.clang(c, spot, age, 4, .{ .level = 1, .size = 11, .aim = 30 });
        }
        for ([_]f64{ second.x, mobs[2] }, 0..) |x, k| if (since(t, lets + 1 + 2 * k)) |age| {
            const spot = [2]f64{ x, ground - 1 };
            overtone.clang(c, spot, age, 7, .{ .level = 1, .size = 14, .aim = -90 });
            kit.clods(c, .{ x, ground }, age, k * 7 + 3, .{ .n = 5, .up = 3, .grass = true });
        };
    }
}

const against = chain(-15) ++ [_]Key{
    .{ .move = "fk_carry", .frame = 0, .hold = 5, .go = -3 },
    .{ .move = "fk_carry", .frame = 1, .hold = 5 },
    .{ .move = "fk_stamp", .frame = 0, .hold = 8, .go = 6 },
    .{ .move = "fk_stamp", .frame = 1, .hold = 4, .go = 6 },
    .{ .move = "fk_press", .frame = 0, .hold = 4 },
} ++ sunk.plowed(3, 3) ++ [_]Key{
    .{ .move = "fk_press", .frame = 4, .hold = 3, .go = -3 },
    .{ .move = "fk_stamp", .frame = 3, .hold = 5, .go = -2 },
    .{ .move = "fk_stamp", .frame = 4, .hold = 9, .go = -4, .out = .cubic },
    .{ .move = "fk_listen", .frame = 2, .hold = 4 },
    .{ .move = "idle", .hold = 12 },
};

/// a big one is never taken apart: a plate flies, two waves go with it; the pattern grips its feet
/// and the wall round it walks it back
pub fn big(cast: Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(32, &against);
    const blows = struck(&against);
    const sinks = beat(&against, "fk_stamp", 1, 0) + 1;
    const lets = beat(&against, "fk_stamp", 3, 0);
    const mob = 92;
    const hits = [_]shaken.Hit{
        .{ .at = blows[0], .push = 1 },
        .{ .at = blows[1], .push = 1 },
        .{ .at = blows[2], .push = 2 },
        .{ .at = blows[3], .push = 9 },
        .{ .at = lets + 1, .push = 11 },
    };
    const pitch = [_]overtone.Step{
        .{ .at = blows[0], .waves = 1 },
        .{ .at = blows[1], .waves = 2 },
        .{ .at = blows[2], .waves = 3 },
        .{ .at = blows[3] + 9, .waves = 1 },
        .{ .at = sinks, .waves = 0 },
    };
    const sink: drawn_fork.Sink = .{ .at = sinks, .waves = 1 };
    const wide = 40;
    for (out, 0..) |c, t| {
        const tone = overtone.pitch(&pitch, t);
        const at = [2]f64{ poses[@min(@max(t, sinks + 4), lets - 5)].x + 19, ground - 3 };
        const grown = sunk.opened(t, sink, .{ .level = 2 }).grown;
        var now = shaken.moved(t, mob, &hits);
        if (t > sinks) now.x = @max(now.x, at[0] + wide * grown - 2 + 11 * part(t, lets, lets + 6));
        const pattern = sunk.opened(t, sink, .{
            .level = 2,
            .gone = part(t, lets + 2, lets + 14),
            .hot = t + 1 >= lets and t < lets + 3,
            .rx = wide,
            .ry = 16,
            .under = if (t < lets) &.{now.x} else &.{},
        });
        const stands = t > sinks and t < lets + 14;
        if (stands) {
            sand_figure.figure(c, at, t, pattern);
            sand_figure.wall(c, at, t, pattern, false);
        }
        // the plate it lost lies still, it is walked back over it
        const flung = since(t, blows[3]);
        const shell = [2]f64{ mob + 4, ground - 16 };
        const settles = 32;
        if (flung) |age| if (age >= settles) parted.plate(c, shell, age, 56, ground);
        const shakes = t >= blows[0] and t < blows[3];
        const gripped = t >= sinks + 6 and t < lets;
        const grip: f64 = if (gripped) 1 else 0;
        const reels = (t >= blows[3] and t < blows[3] + 20) or (t > lets and t < lets + 24);
        try shaken.foe(c, cast, t, @round(now.x), .{
            .level = 2,
            .heavy = true,
            .ringing = if (shakes) float(tone.waves) / 3 else grip,
            .flash = now.flash,
            .hurt = now.hurt or reels,
        });
        const hero = sunk.stamped(c, cast, &poses, t, .{
            .level = 2,
            .blow = &.{sinks},
            .opens = 2,
            .closes = lets + 6,
            .pitch = tone,
            .given = t >= sinks,
            .sinks = sink,
        });
        sunk.driven(c, hero.tip, t, sinks, lets, 2);
        if (stands) sand_figure.wall(c, at, t, pattern, true);
        for (blows, aims, 0..) |blow, aim, k| if (since(t, blow)) |age| {
            overtone.clang(c, .{ mob - 9 + float(k) * 2, ground - 12 }, age, k * 5 + 2, .{
                .level = 2,
                .size = if (k == 3) 17 else 9 + float(k),
                .aim = aim,
            });
        };
        if (flung) |age| if (age < settles) parted.plate(c, shell, age, 56, ground);
        if (since(t, lets + 1)) |age| {
            const spot = [2]f64{ at[0] + wide, ground - 1 };
            overtone.clang(c, spot, age, 7, .{ .level = 2, .size = 14, .aim = -60 });
            kit.clods(c, spot, age, 3, .{ .n = 5, .up = 3, .grass = true });
        }
    }
}
