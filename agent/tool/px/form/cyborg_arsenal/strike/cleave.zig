//! one chop from behind his back into the ground; each bite drives a splinter out of the far side

const std = @import("std");
const kit = @import("../kit.zig");
const Canvas = @import("../../Canvas.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const great_blade = @import("great_blade.zig");
const wall_foe = @import("wall_foe.zig");
const ease = @import("engine:ease.zig");

const float = great_blade.float;
const ground = great_blade.ground;
const since = great_blade.since;
const Bite = great_blade.Bite;

const start = 38;
// level 2 against a big foe: he stands and lets it come
const big_foe = 3;
const full = 90;
const entry = -40.0;
const buried = 24.0;
// after the blow it lies in the soil in sight, not under it
const rested = 7.0;

// the blade bogs down: each tooth takes longer than the one before
const bogged = [_]usize{ 0, 2, 5, 9 };

fn chop(at: usize, comptime teeth: usize) [teeth + 1]Bite {
    var out: [teeth + 1]Bite = undefined;
    for (0..teeth) |k| out[k] = .{ .at = at + bogged[k], .deg = angle(k, teeth) };
    out[teeth] = .{ .at = at + teeth * 3 + 1, .deg = 30, .last = true };
    return out;
}

fn angle(k: usize, teeth: usize) f64 {
    return entry + (buried - 14 - entry) * float(k) / float(teeth);
}

fn tap_of(case: usize) usize {
    return if (case == big_foe) 26 else 21;
}

fn beats(comptime case: usize) []const great_blade.Beat {
    const level = if (case == big_foe) 1 else case;
    const waits: u8 = tap_of(case) - 21;
    const teeth = 3 + @as(usize, if (level > 0) 1 else 0);
    const long = ([3]f64{ 1.7, 1.75, 1.8 })[level];
    const more: u8 = if (level > 0) 3 else 0;
    return &([_]great_blade.Beat{
        .{ .move = "idle", .hold = 5 + waits },
        .{ .move = "sh_cleave", .hold = 4, .deg = -196 },
        .{ .move = "sh_cleave", .frame = 1, .hold = 11, .go = -3, .out = .cubic, .deg = -206 },
        .{ .move = "sh_cleave", .frame = 3, .hold = 1, .go = 3, .deg = -120, .grown = 1.15 },
    } ++ sunk(3, 1.25, 6) ++ [_]great_blade.Beat{
        .{ .move = "sh_cleave", .frame = 6, .hold = 9, .deg = rested, .grown = 1.25 },
        .{ .move = "sh_cleave", .frame = 7, .hold = 5, .deg = rested - 4, .grown = 1.1 },
        .{ .move = "sh_cleave", .frame = 8, .hold = 6, .go = -3, .deg = -60 },
        .{ .move = "idle", .hold = 14 - more - waits, .deg = -146 },
        .{ .move = "sh_cleave", .hold = 4, .deg = -196 },
        .{ .move = "sh_cleave", .frame = 1, .hold = 5, .go = -3, .deg = -204, .grown = 1.1 },
        .{ .move = "sh_cleave", .frame = 2, .hold = 5 + more, .go = -2, .deg = -200, .grown = 1.3 },
        .{ .move = "sh_cleave", .frame = 2, .hold = 5, .go = -1, .deg = -198, .grown = 1.5 },
        .{ .move = "sh_cleave", .frame = 2, .hold = 4, .go = -1, .deg = -196, .grown = long },
        .{ .move = "sh_cleave", .frame = 3, .hold = 1, .go = 5, .deg = -112, .grown = long },
    } ++ sunk(teeth, long, 7) ++ [_]great_blade.Beat{
        .{ .move = "sh_cleave", .frame = 6, .hold = 12, .deg = rested, .grown = long },
        .{ .move = "sh_cleave", .frame = 7, .hold = 4, .deg = rested - 4, .grown = 1.2 },
        .{ .move = "sh_cleave", .frame = 8, .hold = 5, .go = -3, .deg = -60 },
    });
}

fn sunk(comptime teeth: usize, comptime long: f64, comptime step: f64) [teeth + 1]great_blade.Beat {
    var out: [teeth + 1]great_blade.Beat = undefined;
    for (0..teeth) |k| out[k] = .{
        .move = "sh_cleave",
        .frame = if (k * 2 < teeth) 4 else 5,
        .hold = ([4]u8{ 2, 3, if (teeth > 3) 4 else 3, 3 })[k],
        .go = step / float(teeth),
        .out = .cubic,
        .deg = angle(k, teeth),
        .grown = long,
        .snap = true,
    };
    out[teeth] = .{
        .move = "sh_cleave",
        .frame = 5,
        .hold = if (teeth > 3) 1 else 2,
        .deg = angle(teeth, teeth),
        .grown = long,
    };
    return out;
}

const Swing = struct { at: usize, teeth: []const Bite, ground_at: usize, grown: f64, big: f64 };

pub fn draw(comptime case: usize) fn (kit.Cast, []Canvas) anyerror!void {
    return struct {
        fn draw(cast: kit.Cast, out: []Canvas) anyerror!void {
            return scene(cast, out, case);
        }
    }.draw;
}

fn scene(cast: kit.Cast, out: []Canvas, comptime case: usize) !void {
    const level = if (case == big_foe) 1 else case;
    const tap = comptime tap_of(case);
    const look = great_blade.looks[level];
    const acts = great_blade.plan(start, comptime beats(case));
    const teeth = comptime 3 + @as(usize, if (level > 0) 1 else 0);
    const first = comptime chop(tap, 3);
    const second = comptime chop(full, teeth);
    const layer = try kit.fresh(cast);
    const near: f64 = if (case == big_foe) 70 else 66;
    // where the splinters stand out of it
    const back = near + @as(f64, if (case == big_foe) 6 else 0);
    const last = second[teeth].at;
    for (out, 0..) |c, t| {
        const act = acts[t];
        const swings = [_]Swing{
            .{ .at = tap, .teeth = &first, .ground_at = first[3].at, .grown = 1.25, .big = 9 },
            .{ .at = full, .teeth = &second, .ground_at = last, .grown = 1.8, .big = 13 },
        };
        const charging = t > 64 and t < full - 1;
        if (charging) kit.glow(c, act.x() - 14, float(t - 64) * 0.8, look.ramp[1]);
        for (swings) |s| if (since(t, s.ground_at)) |age| {
            const reach = 20 + s.big * 1.7;
            const wide = (s.big + 14) * (1 - float(age) / 9);
            if (age < 9) kit.glow(c, act.x() + 26, wide, look.ramp[1]);
            great_blade.furrow(c, look, act.x() + 10, act.x() + 10 + reach, age, 24);
        };
        // the foes: the near one takes the bites, then flies off, comes back for the held blow
        const thrown = since(t, first[3].at + 1);
        const gone = since(t, last + 1);
        const held = t > 58;
        const loose = t > (if (held) last else first[3].at);
        if (!loose) try splinters(c, layer, look, t, back, &swings, level);
        if (case == big_foe) {
            try wall(c, cast, look, t, near, &first, &second);
        } else try near_foe(c, cast, look, t, near, thrown, gone, &first, &second, level);
        if (level == 2 and held) {
            try chain(c, layer, cast, look, t, last);
        } else try row(c, cast, look, t, last, level, &second);
        if (level > 0) {
            try next_in_line(c, layer, cast, look, t, first[3].at, level, case == big_foe);
        }

        const smear = for (swings) |s| {
            if (t + 1 >= s.at and t < s.ground_at + 6) break s;
        } else null;
        if (smear) |s| trail(layer, look, act, great_blade.hand(cast, act.pose, .{}), t, s, level);
        kit.lay(c, layer, look.edge, ground);

        great_blade.him(c, cast, act.pose, .{});
        const hand = great_blade.hand(cast, act.pose, .{});
        const tremble: f64 = if (charging and t > 78 and t % 2 == 0) 2 else 0;
        try great_blade.beam(c, cast, level, hand, act.deg + tremble, act.grown);
        if (charging) {
            const notch: ?usize = for ([_]usize{ 82, 77, 71 }) |n| {
                if (since(t, n)) |age| break age;
            } else null;
            const tip = great_blade.point(level, hand, act.deg, act.grown);
            great_blade.charge(c, look, hand, tip, t, notch);
        }
        if (loose) try splinters(c, layer, look, t, back, &swings, level);
        for (swings) |s| {
            const aim: f64 = -8;
            great_blade.impacts(c, look, t, .{ back + 4, ground - 8 }, aim, s.teeth);
            if (since(t, s.ground_at)) |age| {
                const x = act.x() + 34;
                great_blade.dust(c, x, age, 4, s.big / 9, true);
                kit.clods(c, .{ x, ground }, age, 31, .{
                    .n = 5,
                    .up = 3.6,
                    .out = 2,
                    .grass = true,
                });
            }
        }
        great_blade.shake(c, t -% first[3].at, 2);
        great_blade.shake(c, t -% last, 3);
    }
}

// every bite drives it lower, the last one on its knees, where it stays for `down` frames
fn driven(hit: great_blade.Struck, down: f64) wall_foe.Stance {
    const deep = float(hit.index + 1);
    const jolt: f64 = ([4]f64{ 1, 1, 0.6, 0.3 })[@min(3, hit.age)];
    if (!hit.last) return .{
        .sink = deep + jolt - 1 + @as(f64, if (hit.index > 0 and hit.age == 0) 1 else 0),
        .horn = 180 - 12 * deep - 8 * jolt,
        .lean = -deep * 0.8 + 2 * jolt,
        .near = -4 - deep * 0.5,
        .far = 4 + deep * 0.7,
    };
    const age = float(hit.age);
    const up = ease.out(.cubic, @min(1, @max(0, age - down) / 12));
    // struck it still stands, then the knees go
    const knees = ([5]f64{ 0, 0, 2, 4, 6 })[@min(4, hit.age)];
    const nods = @min(1, (age + 1) / 5);
    const shaken = age > down + 11 and age < down + 21;
    const shake: f64 = if (shaken) @sin(age * 1.6) else 0;
    return .{
        .sink = knees * (1 - up),
        .horn = 180 - 46 * (1 - up) * nods + 9 * shake,
        .lean = -2 * (1 - up) + 2 * shake,
        .near = -4 - 2 * (1 - up),
        .far = 4 + 6 * (1 - up),
    };
}

// the big foe comes to him, takes every bite standing, is driven down on its knees and gets up
fn wall(
    c: Canvas,
    cast: kit.Cast,
    look: great_blade.Look,
    t: usize,
    home: f64,
    first: []const Bite,
    second: []const Bite,
) !void {
    const comes = 13;
    const now = if (t < full) first else second;
    const pressed = great_blade.struck(t, now);
    const before: f64 = if (t < full) 0 else 6;
    var x = home + before + 26 * (1 - @min(1, float(t) / comes));
    var stance: wall_foe.Stance = if (t < comes) wall_foe.walk(t) else .{};
    if (t >= comes) {
        // it takes breath for its own blow, his blade is there first
        const goal = if (t < full) now[0].at else full;
        const breath = @min(1, @max(0, 1 - float(goal -| t) / 12));
        stance.horn += 24 * breath + @as(f64, if (breath > 0.5 and t % 2 == 0) 3 else 0);
        stance.lean = 2 * breath;
    }
    if (pressed) |hit| {
        x += float(hit.index);
        stance = driven(hit, 9);
        if (hit.last) {
            x = home + before + 3 + 3 * @min(1, float(hit.age + 1) / 3);
            if (t < full) {
                const goal = @max(0, 1 - float(full - t) / 16);
                stance.horn += 24 * goal + @as(f64, if (goal > 0.4 and t % 2 == 0) 3 else 0);
                stance.lean += 2 * goal;
            }
        }
        for (now[0 .. hit.index + 1]) |bite| {
            kit.clods(c, .{ x + 9, ground }, t - bite.at, bite.at, .{
                .n = 2,
                .up = 2,
                .out = 0.8,
                .lean = 1.2,
                .grass = true,
                .rest = 6,
            });
        }
    }
    try great_blade.foe(c, cast, look, t, x, .{
        .bites = now,
        .heavy = true,
        .core = 11,
        .peak = if (t > 58) 39 else 27,
        .aim = -20,
        .near = 6,
        .stance = stance,
    });
}

fn near_foe(
    c: Canvas,
    cast: kit.Cast,
    look: great_blade.Look,
    t: usize,
    x: f64,
    thrown: ?usize,
    gone: ?usize,
    first: []const Bite,
    second: []const Bite,
    level: usize,
) !void {
    const heavy = level == 2;
    if (gone) |age| if (!heavy) {
        // the second one flies on low and fast ahead of it at level 1
        const alone = level > 0;
        const up: f64 = if (alone) 3.4 else 4.6;
        const lift = kit.toss(float(age), up, up / 6.5);
        const at = x + 4 + @as(f64, if (alone) 3.6 else 2.4) * float(@min(age, 13));
        if (age > 13) return great_blade.wreck(c, .{ at, ground }, age - 14, 6);
        return great_blade.foe(c, cast, look, t, at, .{
            .bites = second,
            .lift = lift,
            .turn = float(age) * 24,
            .peak = 39,
            .aim = -20,
        });
    };
    var at = x;
    var lift: f64 = 0;
    var walk: ?usize = null;
    if (thrown) |age| if (heavy) {
        at += 3 * @min(1, float(age) / 4);
    } else {
        const air = @min(float(age), 11);
        lift = kit.toss(air, 2.8, 0.5) + kit.toss(@max(0, float(age) - 11), 1, 0.5);
        at += 2 * air;
        if (since(t, first[first.len - 1].at + 24)) |back| {
            at -= @min(22, float(back) * 1.1);
            if (back < 20) walk = back;
        }
    };
    const sofar = if (since(t, full) != null) second else first;
    for (sofar, 0..) |bite, k| if (t >= bite.at and !bite.last) {
        at += if (k == 0) 0 else 1;
    };
    const pressed = great_blade.struck(t, sofar);
    try great_blade.foe(c, cast, look, t, at, .{
        .bites = sofar,
        .lift = lift,
        .walk = walk,
        .heavy = heavy,
        // level 3 keeps it down longer
        .stance = if (heavy) if (pressed) |hit| driven(hit, 17) else .{} else null,
        .core = if (heavy) 11 else 8,
        .peak = if (t > 58) 39 else 27,
        .aim = -20,
    });
}

// how far the foes of the second blow still have to walk: none is there for the first one's spears
fn coming(t: usize, level: usize) f64 {
    if (level == 0) return 60 - @min(60, float(t) * 0.8);
    return 90 * (1 - @min(1, float(t -| 48) / 36));
}

// the foes behind the first: the longer blade, the spears or the row of blades reach them
fn row(
    c: Canvas,
    cast: kit.Cast,
    look: great_blade.Look,
    t: usize,
    last: usize,
    level: usize,
    second: []const Bite,
) !void {
    const places = ([3][]const f64{ &.{98}, &.{ 112, 138, 162 }, &chained })[level];
    for (places, 0..) |home, k| {
        const from = home + coming(t, level);
        const walk: ?usize = if (from > home) t else null;
        const at = ([3]usize{ last + 2, last + 3 + k * 3, last })[level];
        const own = [_]Bite{.{ .at = at, .deg = -10, .last = true }};
        const age = since(t, at + 1) orelse {
            const reached = level == 0 and t >= full + 3;
            const taken: []const Bite = if (reached and t < last) second else &own;
            try great_blade.foe(c, cast, look, t, from, .{ .bites = taken, .walk = walk });
            continue;
        };
        const now = float(age);
        const end: usize = 12 + k * 2;
        const x = home + @as(f64, if (level == 0) 3.6 else 2.4) * float(@min(age, end));
        if (age > end) {
            great_blade.wreck(c, .{ x, ground }, age - end - 1, 9 + k);
            continue;
        }
        const up: f64 = if (level == 0) 2.2 else 2.8;
        const lift = kit.toss(now, up, 2 * up / float(end));
        try great_blade.foe(c, cast, look, t, x, .{ .bites = &own, .lift = lift });
    }
}

// the whole sweep at once, short while the blade is stuck, whole again on the last bite
fn trail(
    layer: Canvas,
    look: great_blade.Look,
    act: great_blade.Act,
    hand: [2]f64,
    t: usize,
    s: Swing,
    level: usize,
) void {
    const tip = great_blade.point(level, hand, act.deg, act.grown);
    const long = std.math.hypot(tip[0] - hand[0], tip[1] - hand[1]);
    const loose = since(t, s.ground_at);
    const entered = since(t, s.at) orelse 0;
    if (loose) |age| {
        // only what the blade still falls: from where it lay in the shell down to the soil
        great_blade.crescent(layer, look, .{
            .at = hand,
            .rx = long * 0.95,
            .ry = long * 0.95,
            .from = angle(s.teeth.len - 2, s.teeth.len - 1) - 40,
            .to = act.deg,
            .thick = s.big * (1.5 - float(age) * 0.15),
            .age = age,
            .eat = ([6]f64{ 0, 0.1, 0.34, 0.56, 0.72, 0.86 })[age],
            .torn = ([6]f64{ 0, 0, 0.25, 0.4, 0.55, 0.7 })[age],
            .seed = 3,
        });
        return;
    }
    if (entered > 3) return;
    const whole = t < s.at + 2;
    great_blade.crescent(layer, look, .{
        .at = hand,
        .rx = long * 0.84,
        .ry = long * 0.84,
        .from = if (t + 1 == s.at) -206 else -190,
        .to = act.deg - 3,
        .thick = if (whole) s.big * 0.85 else s.big * 0.6,
        .age = if (whole) 0 else 1 + entered % 3 / 2,
        .eat = if (whole) 0 else 0.5 + float(entered - 2) * 0.22,
        .torn = if (whole) 0 else 0.35,
        .seed = 5 + entered / 3,
    });
}

fn splinters(
    c: Canvas,
    layer: Canvas,
    look: great_blade.Look,
    t: usize,
    near: f64,
    swings: []const Swing,
    level: usize,
) !void {
    for (swings, 0..) |s, blow| for (s.teeth, 0..) |bite, k| {
        const age = since(t, bite.at) orelse continue;
        if (bite.last) continue;
        const lane = float(k) - float(s.teeth.len - 2) / 2;
        const deg = ([4]f64{ -34, 6, -62, -12 })[k];
        const long = ([4]f64{ 13, 10, 11, 17 })[k] + float(blow) * 3;
        const core = [2]f64{ near + 3, ground - 8 + lane * 1.5 };
        const loose = since(t, s.ground_at + 1);
        const shiver: f64 = if (age > 3 and (t + k) % 2 == 0) 1 else 0;
        var far = 3 + 6 * @min(1, float(age + 1) / 3) + shiver;
        var aim = deg;
        var wide: f64 = 4;
        if (loose) |run| {
            const now = float(run + 1);
            if (level > 0) {
                if (k == 3) continue;
                aim = lane * 4;
                const until: usize = if (blow == 0 or level == 2) 2 else 3 + k * 3;
                if (run > until) continue;
                far += now * 9;
            } else {
                if (run > 5) continue;
                far += now * 8;
                wide -= now * 0.5;
            }
        }
        great_blade.splinter(layer, look, kit.polar(core, aim, far), aim, long, wide);
    };
    kit.lay(c, layer, look.edge, ground);
}

const chained = [2]f64{ 106, 138 };

// a foe with the spears in it: a crown grows out of its back, held for a breath, then leaves it
const Crown = struct { x: f64, hit: usize, leaves: usize, spikes: []const [2]f64 };

const small_crown = [_][2]f64{ .{ -4, 20 }, .{ -38, 12 }, .{ -68, 16 }, .{ 12, 9 } };
const great_crown = [_][2]f64{
    .{ -8, 27 },   .{ -31, 17 },  .{ -54, 34 },  .{ -80, 21 },
    .{ -104, 29 }, .{ -133, 16 }, .{ -164, 24 }, .{ 10, 14 },
};

fn crowns(last: usize) [2]Crown {
    return .{
        .{ .x = chained[0], .hit = last + 3, .leaves = last + 8, .spikes = &small_crown },
        .{ .x = chained[1], .hit = last + 11, .leaves = last + 17, .spikes = &great_crown },
    };
}

// level 3: the spears do not end in the next foe, they come out of its back again, and more of them
fn chain(
    c: Canvas,
    layer: Canvas,
    cast: kit.Cast,
    look: great_blade.Look,
    t: usize,
    last: usize,
) !void {
    const both = crowns(last);
    // the spears lie over the foe they go into
    for ([_]usize{ 1, 0 }) |k| {
        const crown = both[k];
        const from = crown.x + coming(t, 2);
        try crowned(c, layer, cast, look, t, .{
            .x = from,
            .hit = crown.hit,
            .leaves = crown.leaves,
            .spikes = crown.spikes,
        }, if (k == 0) chained[1] else null);
    }
}

// on the first press at level 2 the spears throw the next foe, at level 3 it gets its small crown
fn next_in_line(
    c: Canvas,
    layer: Canvas,
    cast: kit.Cast,
    look: great_blade.Look,
    t: usize,
    last: usize,
    level: usize,
    comes: bool,
) !void {
    if (t > 58) return;
    // clear of the splinters that stand out of the big one
    const x: f64 = if (comes) 112 else 104;
    const from = if (comes) x + 40 * @max(0, 1 - float(t) / 20) else x;
    if (level == 2) return crowned(c, layer, cast, look, t, .{
        .x = x,
        .hit = last + 3,
        .leaves = last + 8,
        .spikes = &small_crown,
    }, null);
    const own = [_]Bite{.{ .at = last + 3, .deg = -10, .last = true }};
    const age = since(t, last + 4) orelse
        return great_blade.foe(c, cast, look, t, from, .{
            .bites = &own,
            .walk = if (comes and t < 20) t else null,
        });
    const now = float(age + 1);
    const at = x + 2.6 * @min(now, 12);
    if (age > 11) return great_blade.wreck(c, .{ at, ground }, age - 12, 4);
    try great_blade.foe(c, cast, look, t, at, .{ .bites = &own, .lift = kit.toss(now, 3, 0.5) });
}

fn crowned(
    c: Canvas,
    layer: Canvas,
    cast: kit.Cast,
    look: great_blade.Look,
    t: usize,
    crown: Crown,
    // the next foe its spears are for
    goal: ?f64,
) !void {
    const own = [_]Bite{
        .{ .at = crown.hit, .deg = -10 },
        .{ .at = crown.leaves, .deg = -50, .last = true },
    };
    const root = [2]f64{ crown.x + 1, ground - 8 };
    const big = crown.spikes.len > 5;
    const stuck = since(t, crown.hit) orelse
        return great_blade.foe(c, cast, look, t, crown.x, .{
            .bites = &own,
            .walk = if (t > 58 and t < 84) t else null,
        });
    if (since(t, crown.leaves)) |age| {
        const now = float(age + 1);
        if (age < 9) kit.glow(c, crown.x, (if (big) @as(f64, 30) else 20) - now * 2, look.ramp[1]);
        if (age > 0) great_blade.wreck(c, .{ crown.x, ground }, age - 1, crown.hit) else {
            try great_blade.foe(c, cast, look, t, crown.x, .{ .bites = &own });
        }
        for (crown.spikes, 0..) |spike, k| {
            if (goal) |x| {
                if (k > 2 or root[0] + now * 6 > x - 4) continue;
                const lane = float(k) - 1;
                const tail = [2]f64{ root[0] + now * 6, root[1] - 1 + lane * 6 };
                great_blade.splinter(layer, look, tail, lane * 3, 17, 4);
                continue;
            }
            if (age > 6) continue;
            const tail = kit.polar(root, spike[0], 4 + now * 6);
            const long = spike[1] * (1 - now * 0.09);
            great_blade.splinter(layer, look, tail, spike[0], long, @max(1.5, 6 - now * 0.7));
        }
        kit.lay(c, layer, look.edge, ground);
        great_blade.shake(c, age, if (big) 3 else 1);
        return;
    }
    const grown = ([5]f64{ 0.3, 0.62, 0.9, 1.12, 1 })[@min(4, stuck)];
    for (crown.spikes, 0..) |spike, k| {
        const shiver: f64 = if ((t + k) % 2 == 0) 1 else 0;
        const wide: f64 = if (big) 6 else 5;
        great_blade.splinter(layer, look, root, spike[0], (spike[1] + 5) * grown + shiver, wide);
    }
    kit.lay(c, layer, look.edge, ground);
    great_blade.rays(c, look, .{ crown.x - 6, root[1] }, 180, stuck, 5, crown.hit);
    try great_blade.foe(c, cast, look, t, crown.x, .{ .bites = &own });
}
