//! heavy c, the lit fang: it stays in the foe, is lit step by step, and opens out of it as jaws

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const twin_grip = @import("twin_grip.zig");
const duel = @import("duel.zig");
const fang_moves = @import("fang_moves.zig");

const Key = duel.Key;
const Hit = duel.Hit;
const View = duel.View;
const float = duel.float;
const since = duel.since;
const ground = duel.ground;
const start_of = twin_grip.start_of;

/// a fang in a foe, brighter and longer on each of `steps`, until it bursts
const Lit = struct {
    foe: usize,
    from: usize,
    steps: []const usize,
    bursts: usize,
    size: f64,
    // it flies back to his hand
    home: bool = true,
};

fn glowing(v: View, lit: Lit) void {
    const look = v.look();
    const foe = v.act.foes[lit.foe];
    if (v.t >= lit.from and v.t < lit.bursts) {
        var step: usize = 0;
        var fresh: usize = 99;
        for (lit.steps) |at| if (since(v.t, at)) |age| {
            step += 1;
            fresh = age;
        };
        const near = lit.bursts - v.t;
        const at = duel.middle(foe, v.t);
        const age = v.t - lit.from;
        const shake: f64 = if (near < 8 or age < 6) (if (v.t % 2 == 0) @as(f64, 7) else -7) else 0;
        const grown = 0.95 + 0.22 * float(step) + @as(f64, if (fresh < 3) 0.35 else 0);
        const hilt: [2]f64 = .{ at[0] - 11, at[1] - 7 - float(step) };
        twin_grip.glow(v.c, at[0], ground, 10 + 7 * float(step));
        duel.fang(v.c, hilt, 34 + shake, grown, 1, fresh < 4 or age % 8 < 2 * step, look);
        // lit it breaks out of the shell on the far side too
        for (0..step) |k| {
            const deg = ([3]f64{ -58, -18, -96 })[k];
            const root = twin_grip.tip(at, deg, 6);
            twin_grip.blade(v.c, root, deg + shake, .{
                .len = 6 + 1.5 * float(step) + @as(f64, if (fresh < 3) 3 else 0),
                .half = &.{ 1.9, 1.3, 0.5 },
                .ramp = &.{ if (look.edge) |edge| edge else .pink, .snow },
            });
        }
        if (fresh < 5) twin_grip.rays(v.c, at, fresh, 8, 5 + float(step), look.embers);
        if (step > 0 and v.t % 5 == 0) twin_grip.rays(v.c, hilt, 1, 4, 3, look.embers);
    }
    const age = since(v.t, lit.bursts) orelse return;
    const at = duel.middle(foe, lit.bursts);
    for ([2]f64{ 1, -1 }) |way| {
        const mouth: [2]f64 = .{ at[0] + way * lit.size * 0.3, at[1] };
        // it grows out of the shell from the fang's place, holds, and breaks up from its ends
        const reel = [_]usize{ 2, 1, 1, 1, 2, 3, 4, 5, 6 };
        const grown = ([_]f64{ 0.55, 0.95, 1.12, 1.06, 1, 1, 1, 1, 1 })[@min(age, 8)];
        if (age < reel.len) duel.jaws(v.c, mouth, way, reel[age], .{
            .size = lit.size * grown,
            .teeth = 1 + v.act.level,
            .crest = switch (v.act.level) {
                1 => .none,
                2 => .spines,
                else => .rim,
            },
        }, look);
    }
    for ([2]f64{ -8, 8 }) |go| duel.dust(v, at[0] + go, lit.bursts, go);
    twin_grip.bits(v.c, age, .{
        .at = at,
        .n = 5 + 4 * v.act.level,
        .seed = lit.bursts,
        .life = 14 + 3 * float(v.act.level),
        .spread = 88,
        .far = 18 + 6 * float(v.act.level),
        .fall = 0.24,
        .ramp = look.embers,
        .shape = look.shape,
    });
    if (!lit.home) return;
    const hand = twin_grip.hand(v.cast, v.poses[lit.bursts + 5], "hand_l");
    duel.flying(v.c, .{ at[0] - 8, at[1] - 4 }, hand, age, 5, look);
}

const Shot = struct { at: usize, from: f64, to: f64 };

fn over(comptime lits: []const Lit, comptime shots: []const Shot) fn (View) void {
    return struct {
        fn draw(v: View) void {
            for (lits) |lit| glowing(v, lit);
            for (shots) |shot| if (since(v.t, shot.at)) |age| {
                const from: [2]f64 = .{ shot.from, ground - 14 };
                duel.flying(v.c, from, .{ shot.to, ground - 11 }, age, 4, v.look());
            };
        }
    }.draw;
}

/// a leap low to its side, a fang in, and off again backward
fn plant(comptime from: f64, comptime foe: f64) [7]Key {
    return .{
        .{ .move = "fg_hunt", .hold = 1 },
        .{ .move = "fg_hunt", .frame = 1, .hold = 3, .x = from - 1 },
        .{ .move = "fg_hunt", .frame = 2, .hold = 3, .x = from - 3 },
        .{ .move = "fg_fly", .hold = 3, .x = foe - 17, .lift = 3, .hop = 7 },
        .{ .move = "fg_bite", .frame = 1, .hold = 4, .x = foe - 15, .lift = 0 },
        .{ .move = "fg_hunt", .frame = 3, .hold = 6, .x = foe - 36, .hop = 7, .bare = .left },
        .{ .move = "fg_set", .frame = 2, .hold = 5, .x = foe - 40, .bare = .left },
    };
}

/// the light hit that lights it: in, the other fang across, out
fn tapped(comptime foe: f64) [3]Key {
    return .{
        .{ .move = "fg_hunt", .frame = 1, .hold = 3, .x = foe - 36, .bare = .left },
        .{ .move = "fg_bite", .frame = 1, .hold = 5, .x = foe - 19, .out = .cubic, .bare = .left },
        .{ .move = "fg_hunt", .frame = 3, .hold = 4, .x = foe - 34, .bare = .left },
    };
}

/// both arms open, then torn back: the fang comes
fn call(comptime x: f64, comptime rests: [2]u8) [3]Key {
    return .{
        .{ .move = "fg_cord", .frame = 2, .hold = 4, .x = x, .bare = .left },
        .{
            .move = "fg_cord",
            .frame = 3,
            .hold = rests[0],
            .x = x - 5,
            .out = .cubic,
            .bare = .left,
        },
        .{ .move = "fg_set", .frame = 5, .hold = rests[1] },
    };
}

fn act_of(comptime level: usize) duel.Act {
    const near = ([3]f64{ 62, 58, 52 })[level - 1];
    const start: f64 = if (level == 3) 20 else 26;
    const taps: usize = @min(1, level - 1);
    var hits_in: [taps * 3]Key = undefined;
    for (0..taps) |k| hits_in[3 * k ..][0..3].* = tapped(near);
    const lead = fang_moves.ready ++ plant(start, near);
    const planted = start_of(&lead, 6);
    const lit_up = lead ++ hits_in ++ call(near - 38, .{ if (level == 3) 8 else 10, 6 });
    const burst_1 = start_of(&lit_up, lit_up.len - 2) + 1;
    const pushed = ([3]f64{ 112, 110, 105 })[level - 1];
    const push_to = pushed + ([3]f64{ 20, 20, 12 })[level - 1];
    const push_long = ([3]usize{ 18, 24, 14 })[level - 1];
    var pushing: [push_long]Key = undefined;
    for (&pushing, 1..) |*key, k| {
        const u = float(k) / float(push_long);
        key.* = .{
            .move = "fg_reach",
            .frame = (k / 3) % 8,
            .hold = 1,
            .x = pushed - 20 + (push_to - pushed) * u,
            .bare = .right,
        };
    }
    const upto = lit_up ++ [_]Key{
        .{ .move = "fg_hunt", .frame = 1, .hold = 3 },
        .{ .move = "fg_hunt", .frame = 2, .hold = 3, .x = near - 45 },
        .{ .move = "fg_fly", .hold = 5, .x = pushed - 22, .lift = 3, .hop = 7 },
        .{ .move = "fg_bite", .frame = 1, .hold = 2, .x = pushed - 20, .lift = 0 },
    };
    const push_at = start_of(&upto, upto.len);
    const lets_go = push_at + push_long;
    const keys = upto ++ pushing ++ [_]Key{
        .{ .move = "fg_hunt", .frame = 3, .hold = 5, .x = push_to - 40, .hop = 7, .bare = .left },
    } ++ call(push_to - 42, .{ 10, 6 }) ++ [_]Key{.{ .move = "idle", .hold = 60 }};
    const burst_2 = lets_go + 5 + 4 + 1;
    const lights = ([3][3]usize{
        .{ planted + 14, 0, 0 },
        .{ planted + 3, planted + 18, 0 },
        .{ planted + 3, planted + 18, planted + 21 },
    })[level - 1];
    var heated: [level]usize = undefined;
    for (&heated, 1..) |*at, k| at.* = push_at + k * push_long / (level + 1);
    const steps = heated;
    const size: f64 = ([3]f64{ 19, 24, 24 })[level - 1];
    const next = ([3]f64{ 0, near + 24, near + 25 })[level - 1];
    const chained = burst_2 + 9;
    const lits = [_]Lit{
        .{
            .foe = 0,
            .from = planted,
            .steps = lights[0..level],
            .bursts = burst_1,
            .size = size,
        },
        .{ .foe = 1, .from = push_at, .steps = &steps, .bursts = burst_2, .size = size },
    } ++ if (level == 3) [_]Lit{
        .{
            .foe = 2,
            .from = burst_1 + 4,
            .steps = &.{ burst_1 + 5, burst_1 + 8 },
            .bursts = burst_1 + 13,
            .size = 20,
            .home = false,
        },
        .{
            .foe = 3,
            .from = burst_2 + 4,
            .steps = &.{ burst_2 + 5, burst_2 + 7 },
            .bursts = chained,
            .size = 23,
            .home = false,
        },
    } else [_]Lit{};
    var poked: [taps]Hit = undefined;
    for (&poked, 0..) |*hit, k| hit.* = .{ .at = lights[k + 1], .push = 1, .big = 2, .deg = 200 };
    const first_hits = [_]Hit{.{ .at = planted, .push = 2, .big = 2, .deg = 34 }} ++ poked ++
        [_]Hit{.{ .at = burst_1, .push = 0, .big = 3, .deg = -30 }};
    const move = struct {
        fn held(t: usize) ?duel.Held {
            const age = since(t, push_at) orelse return null;
            const u = @min(1, float(age + 1) / float(push_long));
            return .{ .x = @round(pushed + (push_to - pushed) * u), .lift = float((age / 2) % 2) };
        }
    }.held;
    const third: duel.Foe = switch (level) {
        1 => .{ .x = 158 },
        2 => .{
            .x = next,
            .hits = &.{.{ .at = burst_1 + 1, .push = 4, .big = 3, .deg = 16 }},
            .dies = burst_1 + 1,
            .split = 16,
            .fling = .{ -20, -12 },
            .fling_low = .{ -8, -3 },
            .lies = 3,
            .lanes = duel.lane(true),
        },
        else => .{
            .x = next,
            .hits = &.{
                .{ .at = burst_1 + 4, .push = 2, .big = 2, .deg = 34 },
                .{ .at = burst_1 + 13, .push = 0, .big = 3, .deg = 20 },
            },
            .dies = burst_1 + 13,
            .split = 20,
            .fling = .{ -24, -12 },
            .fling_low = .{ -10, -4 },
            .lies = 3,
            .lanes = duel.lane(true),
        },
    };
    const fourth: duel.Foe = if (level == 3) .{
        .x = 141,
        .heavy = true,
        .hits = &.{
            .{ .at = burst_2 + 4, .push = 1, .big = 2, .deg = 34 },
            .{ .at = chained, .push = 5, .big = 3, .deg = -30, .time = 10 },
        },
    } else .{
        .x = 150,
        .hits = &.{
            .{ .at = push_at + push_long * 4 / 5, .push = 2 },
            .{ .at = burst_2 + 1, .push = 2, .big = 3, .deg = 18 },
        },
        .dies = burst_2 + 1,
        .split = 18,
        .fling = .{ -6, -13 },
        .fling_low = .{ -2, -3 },
        .lanes = duel.lane(true),
    };
    const foes = [_]duel.Foe{
        .{
            .x = near,
            .hits = &first_hits,
            .dies = burst_1,
            .split = -30,
            .fling = .{ -4, -12 },
            .fling_low = .{ -12, -3 },
            .lies = 3,
        },
        .{
            .x = pushed,
            .held = move,
            .hits = &.{
                .{ .at = push_at - 1, .push = 0, .big = 2, .deg = 34 },
                .{ .at = burst_2, .push = 0, .big = 3, .deg = -24 },
            },
            .dies = burst_2,
            .split = -24,
            .fling = .{ -14, -14 },
            .fling_low = .{ -10, -3 },
        },
    } ++ if (level == 1) [_]duel.Foe{} else [_]duel.Foe{ third, fourth };
    const shots: []const Shot = if (level == 3) &.{
        .{ .at = burst_1, .from = near + 8, .to = next - 8 },
        .{ .at = burst_2, .from = push_to + 8, .to = 133 },
    } else &.{};
    return .{
        .level = level,
        .x = start,
        .keys = &keys,
        .lit = 5,
        .out = start_of(&keys, keys.len - 1) - 4,
        .foes = &foes,
        .over = over(&lits, shots),
    };
}

pub fn heavy(comptime level: usize) fn (duel.Cast, []Canvas) anyerror!void {
    return struct {
        fn draw(cast: duel.Cast, out: []Canvas) !void {
            duel.play(cast, out, comptime act_of(level));
        }
    }.draw;
}
