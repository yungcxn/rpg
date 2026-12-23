//! set a's heavy: he blows the bubble round one, two, three foes and taps it when it has set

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

const move = "gl_blow";

const Plan = struct {
    keys: []const kit.Key,
    // the key each lobe starts to swell on, the key he lets go, the key he steps in to tap on
    swells: []const usize,
    free: usize,
    tap: usize,
    foes: []const f64,
    lobes: []const [3]f64,
    hang: usize = 0,
    // the keys of the short breath, and who gets it in the face
    puffs: []const usize = &.{},
    faces: []const f64 = &.{},
    // out of the short breath's burst a smaller bubble flies on to this one
    next_face: ?f64 = null,
    // the keys of the short breath against a banger's shell
    meets: []const usize = &.{},
};

const plans = [3]Plan{
    .{
        .keys = &.{
            .{ .move = "idle", .hold = 4 },
            .{ .move = move, .frame = 0, .hold = 7, .go = -2 },
            .{ .move = move, .frame = 1, .hold = 9, .go = 8, .out = .quart },
            .{ .move = move, .frame = 5, .hold = 8, .go = -8, .out = .cubic },
            .{ .move = move, .frame = 3, .hold = 11, .go = -2 },
            .{ .move = move, .frame = 1, .hold = 10, .go = 5 },
            .{ .move = move, .frame = 2, .hold = 13, .go = 2 },
            .{ .move = move, .frame = 5, .hold = 8, .go = -4, .out = .cubic },
            .{ .move = move, .frame = 6, .hold = 3, .go = 12 },
            .{ .move = move, .frame = 8, .hold = 3, .go = 16, .out = .cubic },
            .{ .move = move, .frame = 8, .hold = 12 },
            .{ .move = move, .frame = 0, .hold = 9, .go = -9, .out = .cubic },
            .{ .move = move, .frame = 1, .hold = 9, .go = 9, .out = .quart },
            .{ .move = move, .frame = 5, .hold = 9, .go = -6, .out = .cubic },
            .{ .move = "idle", .hold = 9, .go = -2 },
            .{ .move = "idle", .frame = 1, .hold = 9 },
        },
        .swells = &.{5},
        .free = 7,
        .tap = 9,
        .foes = &.{100},
        .lobes = &.{.{ 104, 19, 16 }},
        .puffs = &.{ 2, 12 },
        .faces = &.{ 100, 121 },
    },
    .{
        .keys = &.{
            .{ .move = "idle", .hold = 4 },
            .{ .move = move, .frame = 3, .hold = 9, .go = -2 },
            .{ .move = move, .frame = 1, .hold = 9, .go = 6 },
            .{ .move = move, .frame = 2, .hold = 12, .go = 2 },
            .{ .move = move, .frame = 5, .hold = 3, .go = 2 },
            .{ .move = move, .frame = 8, .hold = 3, .go = 11, .out = .cubic },
            .{ .move = move, .frame = 8, .hold = 20 },
            .{ .move = move, .frame = 0, .hold = 11, .go = -14, .out = .cubic },
            .{ .move = move, .frame = 4, .hold = 15, .go = 12, .out = .quart },
            .{ .move = move, .frame = 5, .hold = 7, .go = -9, .out = .cubic },
            .{ .move = move, .frame = 0, .hold = 9, .go = 2 },
            .{ .move = move, .frame = 4, .hold = 13, .go = 11, .out = .quart },
            .{ .move = move, .frame = 5, .hold = 7, .go = -9, .out = .cubic },
            .{ .move = "idle", .hold = 10, .go = -2 },
        },
        .swells = &.{ 2, 3 },
        .free = 4,
        .tap = 5,
        .foes = &.{ 94, 119 },
        .lobes = &.{ .{ 95, 17, 16 }, .{ 122, 18, 19 } },
        .meets = &.{ 8, 11 },
    },
    .{
        .keys = &.{
            .{ .move = "idle", .hold = 4 },
            .{ .move = move, .frame = 3, .hold = 10, .go = -2 },
            .{ .move = move, .frame = 1, .hold = 9, .go = 6 },
            .{ .move = move, .frame = 0, .hold = 5, .go = -1 },
            .{ .move = move, .frame = 2, .hold = 9, .go = 3 },
            .{ .move = move, .frame = 3, .hold = 6, .go = -1 },
            .{ .move = move, .frame = 4, .hold = 14, .go = 3 },
            .{ .move = move, .frame = 5, .hold = 5, .go = -4, .out = .cubic },
            .{ .move = move, .frame = 7, .hold = 3, .go = 2 },
            .{ .move = move, .frame = 8, .hold = 3, .go = 11, .out = .cubic },
            .{ .move = move, .frame = 8, .hold = 14 },
            .{ .move = move, .frame = 6, .hold = 9, .go = -4, .out = .cubic },
            .{ .move = move, .frame = 0, .hold = 9, .go = -3 },
            .{ .move = move, .frame = 1, .hold = 10, .go = 9, .out = .quart },
            .{ .move = move, .frame = 5, .hold = 7, .go = -5, .out = .cubic },
            .{ .move = "idle", .hold = 16, .go = -2 },
        },
        .swells = &.{ 2, 4, 6 },
        .free = 7,
        .tap = 9,
        .foes = &.{ 91, 117, 145 },
        .lobes = &.{ .{ 92, 16, 15 }, .{ 118, 18, 21 }, .{ 145, 17, 16 } },
        .hang = 7,
        .puffs = &.{13},
        .faces = &.{112},
        .next_face = 137,
    },
};

// the mouth touches the glass, the crack runs, then it breaks
const touches = 2;
const runs = 6;
// the short bubble is as wide as the way to the shell so many frames after he blows
pub const meets_after = 7;

pub fn heavy(comptime level: usize) fn (kit.Cast, []Canvas) anyerror!void {
    return struct {
        fn draw(cast: kit.Cast, out: []Canvas) anyerror!void {
            const show = plans[level - 1];
            const poses = cyborg_ideas.plan(42, show.keys);
            const layer = try kit.fresh(cast);
            for (out, 0..) |c, t| {
                var s = Scene.at(cast, c, layer, t, poses[t]);
                s.level = level;
                try frame(s, show);
            }
        }
    }.draw;
}

fn frame(s: Scene, show: Plan) !void {
    const t = s.t;
    const first = cyborg_ideas.start_of(show.keys, show.swells[0]);
    const free = cyborg_ideas.start_of(show.keys, show.free);
    const tap = cyborg_ideas.start_of(show.keys, show.tap) + touches + runs;
    if (t + 9 > first and t < free) kit.glow(s.c, s.tip[0] + 6, 22, .sand);
    for (show.foes, 0..) |x, k| {
        const gone = tap + show.hang;
        const middle = show.foes[show.foes.len / 2];
        const away: f64 = if (show.foes.len == 1) 10 else (x - middle) * 0.5 + 8;
        const puffed = if (show.puffs.len > 0 and show.hang == 0)
            cyborg_ideas.start_of(show.keys, show.puffs[0]) + 5
        else
            999;
        _ = try glass_foe.crab(s, .{
            .x = x,
            .from = 12 * float(k),
            .hits = &.{
                .{ .at = puffed, .push = 5 },
                .{ .at = gone, .push = away, .up = 2.9 + 0.4 * float(k % 2) },
            },
            .held = .{ cyborg_ideas.start_of(show.keys, show.swells[k]) + 9, gone },
            .dies = gone + if (show.hang > 0) 15 + k else 20,
        });
    }
    if (show.puffs.len > 1) {
        const puffed = cyborg_ideas.start_of(show.keys, show.puffs[1]) + 5;
        _ = try glass_foe.crab(s, .{
            .x = show.faces[1],
            .from = 50,
            .start = tap - 4,
            .hits = &.{.{ .at = puffed, .push = 14 }},
        });
    }
    if (show.next_face) |far| for ([2]f64{ show.faces[0], far }, 0..) |x, k| {
        const puffed = cyborg_ideas.start_of(show.keys, show.puffs[0]) + 5;
        _ = try glass_foe.crab(s, .{
            .x = x,
            .from = 90,
            .start = puffed - 23,
            .hits = &.{.{ .at = puffed + k * flies_on, .push = 11 }},
        });
    };
    // the old splinters fall behind the next bubble
    const settled = show.meets.len > 0 and t > tap + 8;
    if (settled) for (show.lobes, 0..) |lobe, k| shattered(s, show, lobe, k, t - tap);
    if (show.meets.len > 0) try against_shell(s, show, tap + 14);
    if (t >= first and t < tap) try bubble(s, show, first, free);
    const breathes = !s.idles() and (s.pose.frame == 0 or s.pose.frame == 3);
    if (breathes) s.breath();
    const swollen = float(@min(s.pose.age, 10)) * 0.17;
    const mouth_full = breathes and (t < first or t > tap);
    s.him(if (mouth_full) 2.7 + swollen else 0, 1);
    s.drip(2, first);
    for (show.puffs, 0..) |key, k| {
        const next: ?f64 = if (show.next_face) |x| x - 12 else null;
        puff(s, cyborg_ideas.start_of(show.keys, key), show.faces[k] - 14, next);
    }
    if (!settled) if (since(t, tap)) |age| for (show.lobes, 0..) |lobe, k| {
        shattered(s, show, lobe, k, age);
    };
}

// it never closes round a banger: it flattens on the shell and bursts there, hot
fn against_shell(s: Scene, show: Plan, start: usize) !void {
    var blows: [2]glass_foe.Bang = undefined;
    for (show.meets, blows[0..show.meets.len]) |key, *blow| {
        blow.* = .{ .at = cyborg_ideas.start_of(show.keys, key) + meets_after, .push = 5 };
    }
    const x = try glass_foe.heavy(s, 103, blows[0..show.meets.len], start);
    const shell = @round(x) - 8;
    for (blows[0..show.meets.len]) |blow| shell_burst(s, blow.at, shell);
}

/// blown at a big foe: wide as the way to its shell, flat on it, burst there in the frame `at`
pub fn shell_burst(s: Scene, at: usize, shell: f64) void {
    if (s.t < at) if (since(s.t, at - meets_after)) |age| {
        const room = @max(2, (shell - s.tip[0]) / 2);
        const flat: f64 = if (age + 2 >= meets_after) 1.28 else 1;
        const r = if (flat > 1) room else @min(room, 2 + room * float(age + 1) / 5);
        glass.ball(s, &.{.{
            .at = .{ if (flat > 1) shell - r else s.tip[0] + r, s.tip[1] - 1 },
            .rx = r,
            .ry = @min(12, r * flat),
        }}, 1, s.tip);
    };
    if (since(s.t, at)) |age| on_shell(s, .{ shell - 5, ground - 13 }, age);
}

/// hot glass bursts on a shell: petals and splinters thrown back at us
pub fn on_shell(s: Scene, spot: [2]f64, age: usize) void {
    hot_burst(s, spot, age, 6, 14);
    glass.shards(s, age, .{
        .at = spot,
        .wall = 7,
        .n = 11,
        .aim = -125,
        .fan = 75,
        .force = 1.2,
        .seed = 7,
        .hot = 9,
    });
}

// frames from the first foe to the second
const flies_on = 7;

fn puff(s: Scene, from: usize, x: f64, next: ?f64) void {
    const age = since(s.t, from) orelse return;
    if (age < 5) {
        const r = 3 + 1.5 * float(age);
        const at = [2]f64{ s.tip[0] + 2 + r, s.tip[1] };
        glass.ball(s, &.{.{ .at = at, .rx = r * 1.15, .ry = r }}, 1, s.tip);
        return;
    }
    const spot = [2]f64{ x, ground - 11 };
    hot_burst(s, spot, age - 5, 3, 15);
    const goal = [2]f64{ next orelse return, ground - 11 };
    const on = age - 5;
    if (on < flies_on) {
        const u = float(on + 1) / flies_on;
        const p = kit.mix(spot, goal, u);
        const high = 20 * @sin(u * std.math.pi);
        glass.ball(s, &.{.{ .at = .{ p[0], p[1] - high }, .rx = 6.5, .ry = 6 }}, 1, null);
        return;
    }
    hot_burst(s, goal, on - flies_on, 8, 12);
}

/// soft glass in the face: petals, and what the level throws
pub fn hot_burst(s: Scene, at: [2]f64, age: usize, seed: usize, size: f64) void {
    const leaves = gilding.leaves(s.level, 1);
    kit.burst(s.layer, at, age, seed, size, leaves.colors);
    kit.lay(s.c, s.layer, leaves.edge, ground + 1);
    gilding.spray(s, at, age, seed + 11, .{ .n = 7, .aim = -60, .fan = 80, .speed = 6 });
}

fn bubble(s: Scene, show: Plan, first: usize, free: usize) !void {
    var lobes: [3]glass.Lobe = undefined;
    var n: usize = 0;
    for (show.lobes, show.swells) |goal, key| {
        const from = cyborg_ideas.start_of(show.keys, key);
        if (s.t < from) break;
        const age = float(s.t - from);
        const u = 0.12 + 0.88 * ease.out(.cubic, age / 12);
        const after = @max(0, 1 - float(s.t -| free) / 6);
        const wob = @sin(float(s.t) * 0.7 + float(n) * 2) * 1.3 * after;
        const rx = goal[1] * u + wob;
        const ry = goal[2] * u - wob;
        const root: [2]f64 = if (n == 0) .{ s.tip[0] + rx, s.tip[1] + 2 } else .{
            show.lobes[n - 1][0] + show.lobes[n - 1][1] * 0.7, ground - 12,
        };
        const over = @min(1, age / 9);
        const at = kit.mix(root, .{ goal[0], ground + 1 - ry }, if (n == 0) over * over else over);
        lobes[n] = .{ .at = at, .rx = rx, .ry = ry };
        n += 1;
    }
    const heat = 1 - float(s.t - first) / float(free + 7 - first);
    glass.ball(s, lobes[0..n], @max(0, heat), if (s.t < free + 2) s.tip else null);
    const touched = cyborg_ideas.start_of(show.keys, show.tap) + touches;
    if (since(s.t, touched)) |age| {
        const spot = [2]f64{ lobes[0].at[0] - lobes[0].rx * 0.93, ground - 9 };
        glass.forked(s.c, spot, float(age + 1) / runs, lobes[0].rx * 1.7);
    }
}

fn shattered(s: Scene, show: Plan, lobe: [3]f64, k: usize, age: usize) void {
    const at = [2]f64{ lobe[0], ground + 1 - lobe[2] };
    if (s.level > 1) if (since(age, show.hang)) |now| {
        gilding.spray(s, at, now, k * 7, .{ .n = 5, .aim = -90, .fan = 90, .speed = 7 });
    };
    if (show.hang == 0) glass.flash(s, at, lobe[2] + 3, age);
    if (show.hang > 0 and age < show.hang) {
        // the knock runs from wall to wall
        if (since(age, k * 2)) |hit| glass.forked(s.c, .{
            at[0] - lobe[1], ground - 9,
        }, @min(1, float(hit + 1) / 3), lobe[1] * 1.8);
    }
    glass.shards(s, age, .{
        .at = at,
        .wall = lobe[2] + 1,
        .n = if (show.foes.len == 1) 26 else 18,
        .force = if (show.hang > 0) 1.5 else 1.1,
        .seed = k,
        .hang = show.hang,
        .flares = show.hang > 0,
    });
}
