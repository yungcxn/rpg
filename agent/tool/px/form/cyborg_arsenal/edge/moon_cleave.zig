//! the heavy's great chop at level 2, copied from strike/cleave.zig, with a picked blade and moon

const kit = @import("../kit.zig");
const Canvas = @import("../../Canvas.zig");
const ease = @import("engine:ease.zig");
const great_blade = @import("../strike/great_blade.zig");
const crescent_light = @import("crescent_light.zig");
const moon_hits = @import("moon_hits.zig");
const zero_saber = @import("zero_saber.zig");

const float = kit.float;
const ground = kit.ground;
const since = kit.since;
const Bite = great_blade.Bite;

const start = 38;
const tap = 21;
const full = 90;
const near = 66;
const entry = -40.0;
const buried = 24.0;
const rested = 7.0;
const long = 1.75;
const level = 1;
const teeth = 4;
const bogged = [_]usize{ 0, 2, 5, 9 };

fn chop(at: usize, comptime n: usize) [n + 1]Bite {
    var out: [n + 1]Bite = undefined;
    for (0..n) |k| out[k] = .{ .at = at + bogged[k], .deg = angle(k, n) };
    out[n] = .{ .at = at + n * 3 + 1, .deg = 30, .last = true };
    return out;
}

const first = chop(tap, 3);
const second = chop(full, teeth);
const last = second[teeth].at;

fn angle(k: usize, n: usize) f64 {
    return entry + (buried - 14 - entry) * float(k) / float(n);
}

const beats = [_]great_blade.Beat{
    .{ .move = "idle", .hold = 5 },
    .{ .move = "sh_cleave", .hold = 4, .deg = -196 },
    .{ .move = "sh_cleave", .frame = 1, .hold = 11, .go = -3, .out = .cubic, .deg = -206 },
    .{ .move = "sh_cleave", .frame = 3, .hold = 1, .go = 3, .deg = -120, .grown = 1.15 },
} ++ sunk(3, 1.25, 6) ++ [_]great_blade.Beat{
    .{ .move = "sh_cleave", .frame = 6, .hold = 9, .deg = rested, .grown = 1.25 },
    .{ .move = "sh_cleave", .frame = 7, .hold = 5, .deg = rested - 4, .grown = 1.1 },
    .{ .move = "sh_cleave", .frame = 8, .hold = 6, .go = -3, .deg = -60 },
    .{ .move = "idle", .hold = 11, .deg = -146 },
    .{ .move = "sh_cleave", .hold = 4, .deg = -196 },
    .{ .move = "sh_cleave", .frame = 1, .hold = 5, .go = -3, .deg = -204, .grown = 1.1 },
    .{ .move = "sh_cleave", .frame = 2, .hold = 8, .go = -2, .deg = -200, .grown = 1.3 },
    .{ .move = "sh_cleave", .frame = 2, .hold = 5, .go = -1, .deg = -198, .grown = 1.5 },
    .{ .move = "sh_cleave", .frame = 2, .hold = 4, .go = -1, .deg = -196, .grown = long },
    .{ .move = "sh_cleave", .frame = 3, .hold = 1, .go = 5, .deg = -112, .grown = long },
} ++ sunk(teeth, long, 7) ++ [_]great_blade.Beat{
    .{ .move = "sh_cleave", .frame = 6, .hold = 12, .deg = rested, .grown = long },
    .{ .move = "sh_cleave", .frame = 7, .hold = 4, .deg = rested - 4, .grown = 1.2 },
    .{ .move = "sh_cleave", .frame = 8, .hold = 5, .go = -3, .deg = -60 },
};

fn sunk(comptime n: usize, comptime grown: f64, comptime step: f64) [n + 1]great_blade.Beat {
    var out: [n + 1]great_blade.Beat = undefined;
    for (0..n) |k| out[k] = .{
        .move = "sh_cleave",
        .frame = if (k * 2 < n) 4 else 5,
        .hold = ([4]u8{ 2, 3, if (n > 3) 4 else 3, 3 })[k],
        .go = step / float(n),
        .out = .cubic,
        .deg = angle(k, n),
        .grown = grown,
        .snap = true,
    };
    out[n] = .{
        .move = "sh_cleave",
        .frame = 5,
        .hold = if (n > 3) 1 else 2,
        .deg = angle(n, n),
        .grown = grown,
    };
    return out;
}

const Swing = struct { at: usize, teeth: []const Bite, ground_at: usize, big: f64 };
const swings = [_]Swing{
    .{ .at = tap, .teeth = &first, .ground_at = first[3].at, .big = 9 },
    .{ .at = full, .teeth = &second, .ground_at = last, .big = 13 },
};

pub fn draw(comptime look: crescent_light.Look) fn (kit.Cast, []Canvas) anyerror!void {
    return struct {
        fn draw(cast: kit.Cast, out: []Canvas) anyerror!void {
            return scene(cast, out, look);
        }
    }.draw;
}

fn scene(cast: kit.Cast, out: []Canvas, look: crescent_light.Look) !void {
    const light = great_blade.looks[level];
    const acts = great_blade.plan(start, &beats);
    const layer = try kit.fresh(cast);
    for (out, 0..) |c, t| {
        const act = acts[t];
        const charging = t > 64 and t < full - 1;
        if (charging) kit.glow(c, act.x() - 14, float(t - 64) * 0.8, light.ramp[1]);
        for (swings) |s| if (since(t, s.ground_at)) |age| {
            const wide = (s.big + 14) * (1 - float(age) / 9);
            if (age < 9) kit.glow(c, act.x() + 26, wide, light.ramp[1]);
            const from = act.x() + 10;
            great_blade.furrow(c, light, from, from + 20 + s.big * 1.7, age, 24);
        };
        const loose = t > (if (t > 58) last else first[3].at);
        if (!loose) splinters(c, layer, light, t);
        for (swings) |s| try moons(c, cast, look, acts, t, s);
        try near_foe(c, cast, light, t);
        try row(c, cast, light, t);
        try next_in_line(c, cast, light, t);
        great_blade.him(c, cast, act.pose, .{});
        const hand = great_blade.hand(cast, act.pose, .{});
        const tremble: f64 = if (charging and t > 78 and t % 2 == 0) 2 else 0;
        const struck = great_blade.struck(t, if (t < full) &first else &second);
        zero_saber.draw(c, layer, .{
            .look = look,
            .level = level,
            .hand = hand,
            .angle = act.deg + tremble,
            .long = great_blade.reach(level) * act.grown - 2,
            .struck = if (struck) |s| s.age == 0 else false,
            .grown = act.grown,
        });
        if (charging) {
            const notch: ?usize = for ([_]usize{ 82, 77, 71 }) |n| {
                if (since(t, n)) |age| break age;
            } else null;
            const tip = great_blade.point(level, hand, act.deg, act.grown);
            great_blade.charge(c, light, hand, tip, t, notch);
        }
        if (loose) splinters(c, layer, light, t);
        for (swings) |s| {
            great_blade.impacts(c, light, t, .{ near + 4, ground - 8 }, -8, s.teeth);
            const age = since(t, s.ground_at) orelse continue;
            const x = act.x() + 34;
            great_blade.dust(c, x, age, 4, s.big / 9, true);
            kit.clods(c, .{ x, ground }, age, 31, .{
                .n = 5,
                .up = 3.6,
                .out = 2,
                .grass = true,
            });
        }
        great_blade.shake(c, t -% first[3].at, 2);
        great_blade.shake(c, t -% last, 3);
    }
}

// the sweep from behind his back as he strikes, slivers while it is stuck, the fat one as it falls
fn moons(
    c: Canvas,
    cast: kit.Cast,
    look: crescent_light.Look,
    acts: [great_blade.frames]great_blade.Act,
    t: usize,
    s: Swing,
) !void {
    const held = s.at == full;
    const him = acts[s.at].x();
    const reach = great_blade.reach(level) * acts[s.at].grown;
    var moon: crescent_light.Moon = .{
        .at = .{ him + 6, ground - 15 },
        .ahead = reach + 8,
        .up = if (held) 32 else 28,
        .down = 18,
        .from = -188,
        .to = 60,
        .thick = s.big * 0.62,
        .belly = 0.56,
        .life = 5,
        .seed = s.at,
    };
    if (since(t, s.at - 1)) |age| if (age < moon.life) {
        moon.age = age;
        try moon_hits.swing(c, cast, look, level, moon);
    };
    const age = since(t, s.ground_at) orelse return;
    moon.age = age;
    moon.life = 9;
    moon.from = -128;
    moon.to = 84;
    moon.ahead += 8;
    moon.up -= if (held) 5 else 1;
    moon.belly = 0.6;
    moon.thick = s.big + 4;
    moon.fat = true;
    if (age < moon.life) try moon_hits.swing(c, cast, look, level, moon);
}

fn near_foe(c: Canvas, cast: kit.Cast, light: great_blade.Look, t: usize) !void {
    if (since(t, last + 1)) |age| {
        const at = near + 4 + 3.6 * float(@min(age, 13));
        if (age > 13) return great_blade.wreck(c, .{ at, ground }, age - 14, 6);
        return great_blade.foe(c, cast, light, t, at, .{
            .bites = &second,
            .lift = kit.toss(float(age), 3.4, 3.4 / 6.5),
            .turn = float(age) * 24,
            .peak = 39,
            .aim = -20,
        });
    }
    var at: f64 = near;
    var lift: f64 = 0;
    var walk: ?usize = null;
    if (since(t, first[3].at + 1)) |age| {
        const air = @min(float(age), 11);
        lift = kit.toss(air, 2.8, 0.5) + kit.toss(@max(0, float(age) - 11), 1, 0.5);
        at += 2 * air;
        if (since(t, first[3].at + 24)) |back| {
            at -= @min(22, float(back) * 1.1);
            if (back < 20) walk = back;
        }
    }
    const sofar: []const Bite = if (t >= full) &second else &first;
    for (sofar[1..]) |bite| if (t >= bite.at and !bite.last) {
        at += 1;
    };
    try great_blade.foe(c, cast, light, t, at, .{
        .bites = sofar,
        .lift = lift,
        .walk = walk,
        .peak = if (t > 58) 39 else 27,
        .aim = -20,
    });
}

// the foes behind the first: the spears of the held blow reach them
fn row(c: Canvas, cast: kit.Cast, light: great_blade.Look, t: usize) !void {
    for ([_]f64{ 112, 138, 162 }, 0..) |home, k| {
        const from = home + 90 * (1 - @min(1, float(t -| 48) / 36));
        const at = last + 3 + k * 3;
        const own = [_]Bite{.{ .at = at, .deg = -10, .last = true }};
        const age = since(t, at + 1) orelse {
            const walk: ?usize = if (from > home) t else null;
            try great_blade.foe(c, cast, light, t, from, .{ .bites = &own, .walk = walk });
            continue;
        };
        const end: usize = 12 + k * 2;
        const x = home + 2.4 * float(@min(age, end));
        if (age > end) {
            great_blade.wreck(c, .{ x, ground }, age - end - 1, 9 + k);
            continue;
        }
        const lift = kit.toss(float(age), 2.8, 5.6 / float(end));
        try great_blade.foe(c, cast, light, t, x, .{ .bites = &own, .lift = lift });
    }
}

fn next_in_line(c: Canvas, cast: kit.Cast, light: great_blade.Look, t: usize) !void {
    if (t > 58) return;
    const x = 104;
    const own = [_]Bite{.{ .at = first[3].at + 3, .deg = -10, .last = true }};
    const age = since(t, first[3].at + 4) orelse
        return great_blade.foe(c, cast, light, t, x, .{ .bites = &own });
    const now = float(age + 1);
    const at = x + 2.6 * @min(now, 12);
    if (age > 11) return great_blade.wreck(c, .{ at, ground }, age - 12, 4);
    try great_blade.foe(c, cast, light, t, at, .{ .bites = &own, .lift = kit.toss(now, 3, 0.5) });
}

fn splinters(c: Canvas, layer: Canvas, light: great_blade.Look, t: usize) void {
    for (swings, 0..) |s, blow| for (s.teeth, 0..) |bite, k| {
        const age = since(t, bite.at) orelse continue;
        if (bite.last) continue;
        const lane = float(k) - float(s.teeth.len - 2) / 2;
        const out = ([4]f64{ 13, 10, 11, 17 })[k] + float(blow) * 3;
        const core = [2]f64{ near + 3, ground - 8 + lane * 1.5 };
        const shiver: f64 = if (age > 3 and (t + k) % 2 == 0) 1 else 0;
        var far = 3 + 6 * @min(1, float(age + 1) / 3) + shiver;
        var aim = ([4]f64{ -34, 6, -62, -12 })[k];
        if (since(t, s.ground_at + 1)) |run| {
            if (k == 3 or run > @as(usize, if (blow == 0) 2 else 3 + k * 3)) continue;
            aim = lane * 4;
            far += float(run + 1) * 9;
        }
        great_blade.splinter(layer, light, kit.polar(core, aim, far), aim, out, 4);
    };
    kit.lay(c, layer, light.edge, ground);
}
