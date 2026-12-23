//! set a, hot and cold: light lays molten glass on a foe, the stab breaks it once it has set

const std = @import("std");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const glass = @import("glass.zig");
const glass_foe = @import("glass_foe.zig");
const gilding = @import("gilding.zig");

const float = kit.float;
const since = kit.since;
const ground = kit.ground;
const Scene = glass.Scene;

const move = "gl_lash";
pub const chain = [_]kit.Key{
    .{ .move = "idle", .hold = 4 },
    .{ .move = move, .frame = 0, .hold = 4 },
    .{ .move = move, .frame = 1, .hold = 6, .go = -2, .out = .cubic },
    .{ .move = move, .frame = 2, .hold = 9, .go = 9, .out = .quart },
    .{ .move = move, .frame = 3, .hold = 5, .go = -1 },
    .{ .move = move, .frame = 4, .hold = 10, .go = 5, .out = .quart },
    .{ .move = move, .frame = 5, .hold = 9, .go = -4, .out = .cubic },
    .{ .move = move, .frame = 6, .hold = 11, .go = 16, .out = .quart },
};
const whirl = [_]kit.Key{
    .{ .move = move, .frame = 10, .hold = 4, .go = 2 },
    .{ .move = move, .frame = 11, .hold = 3, .go = 2 },
    .{ .move = move, .frame = 12, .hold = 4, .go = 1 },
    .{ .move = move, .frame = 13, .hold = 3, .go = -1 },
};
// down past his hip, behind him, up over the shoulder, thrown
const let_go = [_]kit.Key{
    .{ .move = move, .frame = 12, .hold = 1 },
    .{ .move = move, .frame = 1, .hold = 3, .go = -2, .out = .cubic },
    .{ .move = move, .frame = 3, .hold = 1 },
    .{ .move = move, .frame = 2, .hold = 12, .go = 8, .out = .quart },
    .{ .move = move, .frame = 5, .hold = 6, .go = -5, .out = .cubic },
    .{ .move = move, .frame = 6, .hold = 11, .go = 16, .out = .quart },
    .{ .move = move, .frame = 0, .hold = 6, .go = -14, .out = .cubic },
    .{ .move = "idle", .hold = 12, .go = -3, .out = .cubic },
};
// at level 3 he waits for the splinters to come home into the pipe
const loaded = chain ++ [_]kit.Key{
    .{ .move = move, .frame = 0, .hold = 12, .go = -14, .out = .cubic },
} ++ whirl ++ let_go;
const ready = chain ++ [_]kit.Key{
    .{ .move = move, .frame = 0, .hold = 5, .go = -12, .out = .cubic },
} ++ whirl ++ [_]kit.Key{ whirl[0], whirl[1] } ++ let_go;
const plans = [3][]const kit.Key{ &ready, &ready, &loaded };

pub const show_at = cyborg_ideas.start_of(&chain, 1);
pub const lash_at = cyborg_ideas.start_of(&chain, 3);
pub const unlash_at = cyborg_ideas.start_of(&chain, 4);
pub const back_at = cyborg_ideas.start_of(&chain, 5);
const coil_at = cyborg_ideas.start_of(&chain, 6);
pub const stab_at = cyborg_ideas.start_of(&chain, 7) + 1;
pub const Take = struct {
    level: usize,
    poses: []const kit.Pose,
    whirl_at: usize,
    wind_at: usize,
    crack_at: usize,
    recoil_at: usize,
    last_at: usize,

    pub fn of(level: usize, poses: []const kit.Pose) Take {
        const keys = plans[level - 1];
        const from = keys.len - let_go.len;
        return .{
            .level = level,
            .poses = poses,
            .whirl_at = cyborg_ideas.start_of(keys, chain.len + 1),
            .wind_at = cyborg_ideas.start_of(keys, from),
            .crack_at = cyborg_ideas.start_of(keys, from + 3),
            .recoil_at = cyborg_ideas.start_of(keys, from + 4),
            .last_at = cyborg_ideas.start_of(keys, from + 5) + 1,
        };
    }

    // where the pipe's mouth was: what set in the air stays there when he draws back
    fn mouth(take: Take, s: Scene, at: usize) [2]f64 {
        return Scene.at(s.cast, s.c, s.layer, at, take.poses[@min(s.t, at)]).tip;
    }
};

pub fn light(comptime level: usize) fn (kit.Cast, []Canvas) anyerror!void {
    return struct {
        fn draw(cast: kit.Cast, out: []Canvas) anyerror!void {
            const poses = cyborg_ideas.plan(42, plans[level - 1]);
            const take: Take = .of(level, &poses);
            const layer = try kit.fresh(cast);
            for (out, 0..) |c, t| try frame(Scene.at(cast, c, layer, t, poses[t]), take);
        }
    }.draw;
}

const spots = [3][3]f64{ .{ 98, 142, 0 }, .{ 96, 132, 0 }, .{ 90, 119, 148 } };

/// when the break reaches a foe: it runs down the glass from one to the next
fn breaks_at(index: usize) usize {
    return stab_at + index * 6;
}

fn frame(plain: Scene, take: Take) !void {
    var s = plain;
    s.level = take.level;
    const t = s.t;
    const level = take.level;
    const whirls = t >= take.whirl_at and t < take.wind_at;
    if (whirls) s.point(whirl_aim(turned(take, t)));
    if (since(t, take.wind_at)) |age| if (age < 2) s.point(([2]f64{ 50, 110 })[age]);
    const linked = level > 1;
    const count: usize = if (level == 3) 3 else 2;
    if (t >= take.whirl_at and t < take.crack_at) kit.glow(s.c, s.tip[0] + 8, 24, .sand);
    if (linked) try bridge(s, level, count);
    for (0..count) |k| try first_wave(s, level, k);
    try second_wave(s, take);
    if (since(t, back_at)) |age| if (age < 17) {
        second_lash(s, take, age, spots[level - 1][0..if (level == 1) 1 else level]);
    };
    if (since(t, lash_at)) |age| if (age < 17) {
        first_lash(s, take, age, spots[level - 1][if (level == 3) 1 else 0]);
    };
    for ([2]usize{ stab_at, take.last_at }) |at| if (since(t, at)) |age| if (age < 9) {
        spike(s, age);
    };
    if (whirls) ribbon(s, take);
    if (t >= take.wind_at and t < take.crack_at) drawn_back(s, take);
    s.him(gob(s, take), 1);
    s.drip(show_at, lash_at);
    s.drip(take.whirl_at, take.crack_at);
    for (0..count) |k| if (since(t, breaks_at(k))) |age| {
        if (k == 0 or linked) broken(s, level, k, age);
    };
    if (since(t, take.crack_at)) |age| long_glass(s, take, age);
}

fn gob(s: Scene, take: Take) f64 {
    const t = s.t;
    const comes_home = take.level == 3 and t > take.last_at + 6;
    if (t < show_at + 2 or t >= take.crack_at and !comes_home) return 0;
    if (t < lash_at) return 2.7;
    if (t < unlash_at + 1) return 0;
    if (t < back_at) return 2;
    if (t < stab_at + 9) return 0;
    if (t >= take.whirl_at and t < take.crack_at) return 1.5;
    // the splinters come home into it
    if (take.level == 3 and t > take.last_at) return @min(4, 0.4 * float(t - take.last_at));
    if (take.level == 3) return 2 + 2.6 * @min(1, float(t -| (stab_at + 16)) / 7);
    return 2.7;
}

fn first_wave(s: Scene, level: usize, k: usize) !void {
    const x = spots[level - 1][k];
    const struck: usize = if (level == 3) 1 else 0;
    const lashed = if (k == struck) lash_at + 2 else back_at + 2 + k * 2;
    const linked = level > 1;
    const broke = if (linked) breaks_at(k) else stab_at + 7 * k;
    const wide: f64 = if (level == 1) 6 else 3;
    const foe: glass_foe.Foe = .{
        .x = x,
        .from = if (k == 0) 0 else 14,
        .hits = &.{
            .{ .at = if (linked or k == 0) lashed else 999, .push = 2 },
            .{ .at = if (k == struck) back_at + 2 else 999, .push = 2 },
            .{ .at = broke, .push = 14 + wide * float(k), .up = 2.2 },
        },
        .dies = broke + 17,
    };
    const again = s.t >= back_at + 2;
    try glazed(s, foe, .{
        .from = if (linked or k == 0) lashed else 999,
        .hot = if (again) back_at + 2 else lashed,
        .set = if (again or linked) 15 else 12,
        .broke = broke,
        .layers = (if (again and k == struck) @as(f64, 2) else 1) +
            (if (level == 3) @as(f64, 0.7) else 0),
        .cracks = linked and k > 0,
    });
}

pub const Glaze = struct {
    from: usize,
    hot: usize,
    set: f64,
    broke: usize,
    layers: f64,
    cracks: bool = false,
};

/// a foe through its whole coat: laid on, set, cracked, sprung off
pub fn glazed(s: Scene, foe: glass_foe.Foe, glaze: Glaze) !void {
    const now = glass_foe.seen(foe, s.t);
    if (s.t >= glaze.from and s.t < glaze.broke) {
        const run = float(s.t -| (glaze.broke -| 5)) / 5;
        try glass_foe.coated(s, now, .{
            .layers = glaze.layers,
            .heat = glass.cooling(s.t, glaze.hot, glaze.set),
            .cracked = if (glaze.cracks) run else 0,
        });
        return;
    }
    _ = try glass_foe.crab(s, foe);
    if (glaze.from == 999) return;
    if (since(s.t, glaze.broke)) |age| try glass_foe.husk(s, now, glaze.layers, age);
}

// what is left of the second lash hangs from foe to foe and sets
fn bridge(s: Scene, level: usize, count: usize) !void {
    const t = s.t;
    if (t < back_at + 8) return;
    for (0..count - 1) |k| {
        const gone = breaks_at(k + 1);
        if (t >= gone) continue;
        const a = [2]f64{ spots[level - 1][k] + 10, ground - 17 };
        const b = [2]f64{ spots[level - 1][k + 1] - 5, ground - 18 };
        const sag = [2]f64{ (a[0] + b[0]) / 2, ground - 9 };
        const heat = glass.cooling(t, back_at + 2, 15);
        glass.strand(s.layer, .{
            .a = a,
            .via = sag,
            .b = b,
            .t = 2,
            .fat = 0.5,
            .heat = heat,
            .level = level,
        });
        if (since(t, breaks_at(k))) |age| {
            const done = float(age) / 6;
            var u: f64 = 0;
            while (u < done) : (u += 0.02) {
                const p = kit.bend(a, sag, b, u);
                const jag: f64 = if (@mod(u * 25, 2) < 1) 1 else -1;
                s.layer.put(p[0], p[1] + jag, .ink);
                s.layer.put(p[0], p[1] + jag + 1, .snow);
            }
            const head = kit.bend(a, sag, b, done);
            s.layer.disc(head[0], head[1], 2.6, .snow, 1);
            kit.lay(s.c, s.layer, .navy, 63);
            kit.sparks(s.c, head, 1, t, .{ .n = 5, .aim = -90, .fan = 80, .speed = 4 });
        } else kit.lay(s.c, s.layer, glass.ramp_of(heat)[3], 63);
    }
}

// a lash runs out hot, sets blue in the air, breaks link by link
fn lash_heat(age: usize) f64 {
    if (age < 4) return 1;
    return if (age < 7) 0.4 else 0;
}

fn lash(s: Scene, run: glass.Run) void {
    var threaded = run;
    threaded.level = s.level;
    glass.strand(s.layer, threaded);
    kit.lay(s.c, s.layer, glass.ramp_of(run.heat)[3], ground + 1);
}

pub fn first_lash(s: Scene, take: Take, age: usize, x: f64) void {
    const from = take.mouth(s, unlash_at - 1);
    const reach = ease.out(.quart, float(age + 1) / 4);
    const sunk = @min(ground - 6, 8 + 7 * float(@min(age, 7) -| 3));
    lash(s, .{
        .a = from,
        .via = .{ from[0] + 14, if (age < 3) -14 else sunk },
        .b = .{ from[0] + (x - 2 - from[0]) * reach, ground - 11 },
        .t = float(@min(age, 6)),
        .heat = lash_heat(age),
        .broken = float(age -| 8),
    });
    landed(s, .{ x - 5, ground - 10 }, age, 4);
}

// up from the grass, back over them all
pub fn second_lash(s: Scene, take: Take, age: usize, row: []const f64) void {
    const level = take.level;
    const far = row[row.len - 1];
    const from = take.mouth(s, coil_at - 1);
    const reach = ease.out(.quart, float(age + 1) / (3 + float(level)));
    const end = [2]f64{ from[0] + (far + 6 - from[0]) * reach, ground - 16 };
    const rise = @max(0, 1 - float(age) / 4);
    const still = float(@min(age, 7));
    lash(s, .{
        .a = from,
        .via = .{ kit.mix(from, end, 0.6)[0], ground - 40 + 46 * rise + 2 * still },
        .b = end,
        .t = still,
        .fat = if (level == 3) 1.2 else 1,
        .heat = lash_heat(age),
        .broken = float(age -| 8),
    });
    for (row, 0..) |x, k| if (since(age, k * 2)) |hit| {
        landed(s, .{ x - 2, ground - 13 }, hit, 5 + k * 3);
    };
}

// glass where it lands: petals of it round the foe, drops thrown on
fn landed(s: Scene, at: [2]f64, age: usize, seed: usize) void {
    const hit = since(age, 2) orelse return;
    const leaves = gilding.leaves(s.level, 1);
    kit.burst(s.layer, at, hit, seed, 12, leaves.colors);
    kit.lay(s.c, s.layer, leaves.edge, ground + 1);
    // a stone only flies where glass bursts
    if (s.level < 3) gilding.spray(s, at, hit, seed + 5, .{ .n = 5 });
}

pub fn spike(s: Scene, age: usize) void {
    if (age < 4) {
        const end = [2]f64{ s.tip[0] + 25, s.tip[1] + 1 };
        kit.bar(s.layer, s.tip, end, 6, 0.8, &.{ .snow, .sky, .blue });
        kit.bar(s.layer, .{ s.tip[0] - 34, s.tip[1] }, s.tip, 0.8, 5, &.{ .snow, .sky });
        if (age > 1) kit.tear(s.layer, 0.16, age);
    } else {
        const stub = [2]f64{ s.tip[0] + 8 - float(age), s.tip[1] };
        kit.bar(s.layer, s.tip, stub, 5, 2, &.{ .snow, .sky });
    }
    kit.lay(s.c, s.layer, .navy, 63);
}

fn broken(s: Scene, level: usize, k: usize, age: usize) void {
    if (age > 46) return;
    const heart = [2]f64{ spots[level - 1][k] + 3, ground - 11 };
    struck_open(s, .{ heart[0] - 12, heart[1] + 2 }, age, 4 + k);
    const home: ?[2]f64 = if (level == 3) .{ s.tip[0] + 2, s.tip[1] } else null;
    // one foe: all of it flies on, past him into the next
    const alone = level == 1;
    glass.shards(s, age, .{
        .at = heart,
        .wall = if (alone) 5 else 11,
        .n = switch (level) {
            1 => 14,
            2 => 11,
            else => 5,
        },
        .aim = if (alone) -8 else -60,
        .fan = if (alone) 34 else 130,
        .force = if (alone) 2.6 else 1,
        .seed = k,
        .home = home,
        .turn = 11 - k * 4,
    });
}

/// the leaves of the break stand before the foe, its coat springs off behind them
pub fn struck_open(s: Scene, at: [2]f64, age: usize, seed: usize) void {
    if (s.level > 1) gilding.spray(s, at, age, seed, .{
        .n = 5,
        .aim = if (s.level == 3) -58 else -80,
        .fan = 80,
        .speed = 6,
    });
    if (age > 4) return;
    const leaves = gilding.leaves(s.level, 0);
    kit.burst(s.layer, at, age, seed, 11, leaves.colors);
    kit.lay(s.c, s.layer, leaves.edge, ground + 1);
}

const turn_frames = 14;

fn turned(take: Take, t: usize) f64 {
    return float(t - take.whirl_at) / turn_frames * kit.tau;
}

// the pipe draws an upright ring before him: up, ahead, down, back
fn whirl_aim(phase: f64) f64 {
    return -12 - 27 * @cos(phase);
}

fn ribbon_at(take: Take, tip: [2]f64, phase: f64, u: f64) [2]f64 {
    const alone = take.level == 1;
    const turn = phase - u * @as(f64, if (alone) 5.6 else 11);
    const reach: f64 = if (alone) 28 else 34;
    const open = @as(f64, if (alone) 11 else 10) * @min(1, u * 2.2);
    return .{
        tip[0] + u * reach + @sin(turn) * open * 0.45,
        @min(ground - 1, tip[1] - @cos(turn) * open - (7 - 7 * @cos(phase)) * u),
    };
}

// the whirled ribbon hangs on the pipe's mouth, every bit of it follows a little later
fn ribbon(s: Scene, take: Take) void {
    const age = float(s.t - take.whirl_at);
    const phase = turned(take, s.t);
    const long = ease.out(.cubic, @min(1, (age + 2) / 7));
    const winds: f64 = if (take.level == 1) 5.6 else 11;
    var end: [2]f64 = s.tip;
    for ([2]bool{ false, true }) |front| {
        var u: f64 = 0;
        while (u < long) : (u += 0.004) {
            const turn = phase - u * winds;
            const near = @sin(turn) > 0;
            const wide = 0.5 + 0.5 * u + 1.5 * u * u;
            const p = ribbon_at(take, s.tip, phase, u);
            end = p;
            if (near != front) continue;
            s.layer.disc(p[0], p[1], wide, if (near) .sand else .orange, 1);
            if (near) s.layer.put(p[0], p[1] - wide * 0.4, .snow);
        }
        // it gathers in a heavy drop
        if (front) {
            s.layer.disc(end[0], end[1] + 1, 2.9, .orange, 1);
            s.layer.disc(end[0] - 0.5, end[1] + 0.4, 1.8, .sand, 1);
            s.layer.put(end[0] - 1, end[1] - 1, .snow);
        }
        kit.lay(s.c, s.layer, .red, 63);
    }
    const falls = float(s.t % 6);
    const y = end[1] + 5 + 0.5 * falls * falls;
    if (age > 5 and y < ground) {
        s.layer.put(end[0] - 1, y - 1, .orange);
        s.layer.put(end[0] - 1, y, .sand);
        s.layer.put(end[0], y, .orange);
        kit.lay(s.c, s.layer, .red, 63);
    }
}

// how it hangs behind the pipe at `u` 0 to 1 of the draw: its mouth's side, its bend, its end
fn trailing(x: f64, mouth: [2]f64, u: f64) [3][2]f64 {
    return .{
        mouth,
        .{ x + 6 - 24 * u, ground - 58 },
        kit.mix(.{ x + 52, ground - 20 }, .{ x - 4, ground - 44 }, u),
    };
}

// drawn back past his hip the glass swings up over his head: first what is near the pipe, its end
// two frames later
fn drawn_back(s: Scene, take: Take) void {
    const age = float(s.t - take.wind_at);
    const hangs = trailing(s.pose.x, s.tip, (age + 1) / float(take.crack_at - take.wind_at));
    const mouth = take.mouth(s, take.wind_at - 1);
    const phase = turned(take, take.wind_at - 1);
    var u: f64 = 0;
    while (u < 1) : (u += 0.004) {
        const follows = @min(1, 0.34 * (age + 1) + (1 - u) * (1 - u) * (1 - u));
        const was = ribbon_at(take, mouth, phase, u);
        const p = kit.mix(was, kit.bend(hangs[0], hangs[1], hangs[2], u), follows);
        molten(s, p, 0.8 + 0.4 * u + u * u, u);
    }
    kit.lay(s.c, s.layer, .red, ground + 1);
}

fn molten(s: Scene, p: [2]f64, wide: f64, u: f64) void {
    if (p[1] > ground) return;
    s.layer.disc(p[0], p[1], wide, if (u < 0.5) .orange else .sand, 1);
    s.layer.put(p[0], p[1] - wide * 0.4, .snow);
}

const late = [2]f64{ 112, 146 };

// level 3: the coil tightens as it sets and lifts them off their feet
fn hoisted(take: Take, t: usize) f64 {
    const u = std.math.clamp((float(t) - float(take.crack_at) - 6) / 10, 0, 1);
    return 13 * u * u * (3 - 2 * u);
}

fn late_break(take: Take, k: usize) usize {
    return take.last_at + k * @as(usize, if (take.level == 1) 6 else 4);
}

fn second_wave(s: Scene, take: Take) !void {
    const start = take.whirl_at - 1;
    if (s.t < start) return;
    for (late, 0..) |x, k| {
        const lashed = take.crack_at + 2 + k * 2;
        const broke = late_break(take, k);
        const up = if (take.level == 3) hoisted(take, @min(s.t, broke)) else 0;
        const foe: glass_foe.Foe = .{
            .x = x,
            .lift = up * @max(0, 1 - float(s.t -| broke) / 13),
            .from = 56,
            .start = start,
            .hits = &.{
                .{ .at = lashed, .push = 5 },
                .{ .at = broke, .push = 12, .up = if (take.level == 3) 2.9 else 2.2 },
            },
            .dies = broke + 13,
        };
        try glazed(s, foe, .{
            .from = lashed,
            .hot = lashed,
            .set = 11,
            .broke = broke,
            .layers = float(take.level) * 0.6 + 0.6,
            .cracks = k > 0,
        });
    }
}

// let go: level 1 one long flat run, from level 2 on a coil that bores through them; it sets
// where it hangs, the stab breaks it from his end on
fn long_glass(s: Scene, take: Take, age: usize) void {
    const level = take.level;
    const broke = since(s.t, take.last_at);
    const root = take.mouth(s, take.recoil_at - 1);
    const reach = ease.out(.quart, float(age + 1) / 5);
    const end = [2]f64{ root[0] + (166 - root[0]) * reach, ground - 10 };
    const heat = @max(0, 1 - float(age) * 0.075);
    const before = take.poses[take.crack_at - 1].x;
    const thrown: Thrown = .{
        .from = trailing(before, take.mouth(s, take.crack_at - 1), 1),
        .part = @min(1, 0.4 + 0.35 * float(age)),
    };
    if (level == 1) {
        const still = float(@min(age, 11));
        lash(s, .{
            .a = root,
            .via = kit.mix(
                thrown.from[1],
                .{ kit.mix(root, end, 0.5)[0], ground - 30 + 3 * still },
                thrown.part,
            ),
            .b = kit.mix(thrown.from[2], end, thrown.part),
            .t = still,
            .fat = 0.9,
            .heat = heat,
            .broken = float(age -| 14),
        });
    } else coil(s, root, end, .{
        .age = age,
        .heat = heat,
        .gone = if (broke) |now| float(now + 1) / 7 else 0,
        .lift = if (level == 3) hoisted(take, s.t) else 0,
        .thrown = thrown,
    });
    // at three all of it flies home into the pipe, the next load
    const home: ?[2]f64 = if (level == 3) .{ s.tip[0] + 2, s.tip[1] } else null;
    for (late, 0..) |x, k| if (since(age, k)) |hit| landed(s, .{ x, ground - 12 }, hit, 9 + k * 2);
    for (late, 0..) |x, k| if (since(s.t, late_break(take, k))) |now| {
        const high = if (level == 3) hoisted(take, take.last_at) else 0;
        struck_open(s, .{ x - 4, ground - 10 - high }, now, 7 + k);
        const alone = level == 1 and k == 0;
        glass.shards(s, now, .{
            .at = .{ x + 6, ground - 11 - high },
            .wall = 8,
            .n = if (level == 3) 4 else 8,
            .aim = if (alone) -8 else -60,
            .fan = if (alone) 34 else 130,
            .force = if (alone) 2.4 else 1,
            .seed = 30 + k,
            .home = home,
            .turn = 5,
        });
    };
    if (level == 1) return;
    // between him and them, between the two, past the last
    const now = broke orelse return;
    for ([3]f64{ 14, 48, 84 }, 0..) |far, k| if (since(now, k * 3)) |gone| {
        const at = [2]f64{ root[0] + far, ground - 14 };
        glass.shards(s, gone, .{
            .at = at,
            .wall = 8,
            .n = 4,
            .force = if (level == 3) 0.9 else 0.5,
            .seed = 40 + k,
            .home = home,
            .turn = 5,
        });
    };
}

// on its way from over his head to where it lands
const Thrown = struct { from: [3][2]f64, part: f64 };
const Coil = struct { age: usize, heat: f64, gone: f64, lift: f64, thrown: Thrown };

fn coil(s: Scene, root: [2]f64, end: [2]f64, how: Coil) void {
    const ramp = glass.ramp_of(how.heat);
    const turn = float(@min(how.age, 9)) * 0.9;
    for ([2]bool{ false, true }) |front| {
        var u: f64 = how.gone;
        while (u < 1) : (u += 0.0016) {
            const a = u * 27 - turn;
            const near = @cos(a) > 0;
            if (near != front) continue;
            const p = coil_at_part(root, end, how, u, a);
            const x = p[0];
            const y = p[1];
            s.layer.disc(x, y, if (near) 1.7 else 1.2, ramp[if (near) 1 else 2], 1);
            if (near) s.layer.put(x, y - 0.7, ramp[0]);
        }
        if (!front) kit.lay(s.c, s.layer, ramp[3], ground + 2);
    }
    // the threads wind along its near side
    for (gilding.threads(s.level, how.heat), 0..) |tone, k| {
        var u = how.gone;
        while (u < 1) : (u += 0.0016) {
            const a = u * 27 - turn;
            const wind = u * 150 + float(k) * std.math.pi;
            if (@cos(a) <= 0.1 or @cos(wind) < -0.2) continue;
            const p = coil_at_part(root, end, how, u, a);
            s.layer.put(p[0] + @sin(wind) * 0.9, p[1] + @sin(wind) * 0.5, tone);
        }
    }
    kit.lay(s.c, s.layer, ramp[3], ground + 2);
}

fn coil_at_part(root: [2]f64, end: [2]f64, how: Coil, u: f64, a: f64) [2]f64 {
    const r = @min(12, 2 + 40 * u) * how.thrown.part;
    const from = how.thrown.from;
    const slope = how.lift * @min(1, u * 2.2);
    return kit.mix(kit.bend(root, from[1], from[2], u), .{
        root[0] + (end[0] - root[0]) * u + @cos(a) * 4,
        ground - 11 - slope + @sin(a) * r,
    }, how.thrown.part);
}
