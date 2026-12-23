//! the light: the jaws leave a fang, it pulls him through, and the pull becomes the spinner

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
const Streak = fang_moves.Streak;

const Jaw = struct { at: usize, x: f64, snaps: usize = 1 };
const Throw = struct { at: usize, from: [2]f64, to: [2]f64, long: usize = 5 };
const Stay = struct { foe: usize, from: usize, to: usize, deg: f64 };

const Scene = struct {
    jaws: Jaw,
    spin: fang_moves.Turning,
    ways: []const Streak,
    throws: []const Throw,
    stays: []const Stay,
};

fn under(comptime scene: Scene) fn (View) void {
    return struct {
        fn draw(v: View) void {
            for (scene.ways) |way| fang_moves.streaked(v, way);
            fang_moves.dragged(v, scene.spin, .back);
        }
    }.draw;
}

fn over(comptime scene: Scene) fn (View) void {
    return struct {
        fn draw(v: View) void {
            fang_moves.dragged(v, scene.spin, .front);
            fang_moves.shed(v, scene.spin);
            for (scene.stays) |stay| duel.lodged(v, stay.foe, stay.from, stay.to, stay.deg);
            for (scene.throws) |throw| if (since(v.t, throw.at)) |age| {
                duel.flying(v.c, throw.from, throw.to, age, throw.long, v.look());
            };
            const jaw = scene.jaws;
            duel.dust(v, jaw.x - 22, jaw.at, -7);
            for (0..jaw.snaps) |k| if (since(v.t, jaw.at + 5 * k)) |age| {
                duel.jaws(v.c, .{ jaw.x, fang_moves.far - 7 - 2 * float(k) }, 1, age, .{
                    .size = 18 + 2 * float(k),
                    .teeth = 1 + v.act.level,
                }, v.look());
            };
        }
    }.draw;
}

fn spinning(comptime spin: fang_moves.Turning) fn (*[132]duel.Pose) void {
    return struct {
        fn paint(poses: *[132]duel.Pose) void {
            fang_moves.turned(poses, spin);
        }
    }.paint;
}

// the ring's blade passes a foe twice a turn, each pass turns it on a step
fn ground_down(comptime from: usize, comptime every: usize, comptime n: usize, push: f64) [n]Hit {
    var out: [n]Hit = undefined;
    for (&out, 0..) |*hit, k| hit.* = .{
        .at = from + every * k,
        .push = push,
        .deg = if (k % 2 == 0) -18 else 22,
        .quiet = k % 2 == 1,
    };
    return out;
}

// in the ring it flashes once: a white one before him would read as him being struck
fn silent(comptime hits: anytype) @TypeOf(hits) {
    var out = hits;
    for (out[1..]) |*hit| hit.quiet = true;
    return out;
}

const light_1 = act: {
    const lead = fang_moves.ready ++ fang_moves.bite(20, 30, 7, .left) ++
        fang_moves.pull(30, 58, .left);
    const spin: fang_moves.Turning = .{
        .at = start_of(&lead, lead.len),
        .turns = &.{ 9, 7, 6, 5, 6, 9 },
        .from = 58,
        .walks = 0.6,
    };
    const keys = lead ++ [_]Key{
        .{ .move = "fg_turn", .hold = spin.long() },
        .{ .move = "fg_set", .frame = 2, .hold = 6, .x = 62, .out = .cubic },
    } ++ fang_moves.past(fang_moves.cast_out(62, 65, 9, .right) ++
        fang_moves.pull(65, 113, .right)) ++ [_]Key{
        .{ .move = "fg_hunt", .frame = 5, .hold = 8, .x = 117, .lift = 0, .out = .cubic },
    } ++ fang_moves.calm;
    const shut = start_of(&keys, 5);
    const through = spin.at - 3;
    const let_go = start_of(&keys, lead.len + 4);
    const pulled = start_of(&keys, lead.len + 8);
    break :act duel.Act{
        .level = 1,
        .x = 20,
        .keys = &keys,
        .lit = 5,
        .out = start_of(&keys, keys.len - 2) + 4,
        .foes = &.{
            .{
                .x = 50,
                .y = fang_moves.far,
                .hits = &.{
                    .{ .at = shut, .push = 2, .big = 2, .deg = 10 },
                    .{ .at = through, .push = 3, .big = 3, .deg = -8 },
                },
                .dies = through,
                .split = -10,
                .fling = .{ -26, -8 },
                .fling_low = .{ -6, -3 },
            },
            .{
                .x = 92,
                .hits = &(ground_down(spin.at + 9, 4, 5, 3) ++
                    [_]Hit{.{ .at = spin.at + 28, .push = 3, .big = 3, .deg = -24 }}),
                .dies = spin.at + 28,
                .split = -24,
                .fling = .{ -34, -14 },
                .fling_low = .{ -40, -4 },
            },
            .{
                .x = 146,
                .y = fang_moves.far,
                .hits = &.{
                    .{ .at = let_go + 5, .push = 2, .big = 2, .deg = 6 },
                    .{ .at = pulled + 1, .push = 2, .big = 3, .deg = 12 },
                },
                .dies = pulled + 1,
                .split = 12,
                .fling = .{ -30, -12 },
                .fling_low = .{ -8, -3 },
            },
        },
        .paint = spinning(spin),
        .under = under(scene_1(spin, shut, let_go, pulled)),
        .over = over(scene_1(spin, shut, let_go, pulled)),
    };
};

fn scene_1(
    comptime spin: fang_moves.Turning,
    comptime shut: usize,
    comptime let_go: usize,
    comptime pulled: usize,
) Scene {
    const stop = spin.x(spin.long() - 1) - spin.from;
    return .{
        .jaws = .{ .at = shut, .x = 50 },
        .spin = spin,
        .ways = &.{
            .{ .at = spin.at - 4, .from = .{ 32, ground - 8 }, .to = .{ 74, ground - 2 } },
            .{
                .at = pulled,
                .from = .{ 70 + stop, ground - 10 },
                .to = .{ 127 + stop, ground - 9 },
            },
        },
        .throws = &.{.{
            .at = let_go,
            .from = .{ 75 + stop, ground - 9 },
            .to = .{ 138, ground - 12 },
        }},
        .stays = &.{
            .{ .foe = 0, .from = shut + 3, .to = spin.at - 3, .deg = 58 },
            .{ .foe = 2, .from = let_go + 5, .to = pulled + 1, .deg = 50 },
        },
    };
}

const light_2 = act: {
    const lead = fang_moves.ready ++ fang_moves.bite(14, 21, 10, .left) ++
        fang_moves.pull(21, 46, .left);
    const spin: fang_moves.Turning = .{
        .at = start_of(&lead, lead.len),
        .turns = &.{ 8, 6, 5, 4, 4, 5, 8 },
        .from = 46,
        .walks = 0.5,
    };
    const keys = lead ++ [_]Key{
        .{ .move = "fg_turn", .hold = spin.long() },
        .{ .move = "fg_set", .frame = 2, .hold = 12, .x = 50, .out = .cubic },
    } ++ fang_moves.past(fang_moves.cast_out(50, 53, 8, .right) ++
        fang_moves.pull(53, 113, .right)) ++ [_]Key{
        .{ .move = "fg_hunt", .frame = 5, .hold = 8, .x = 115, .lift = 0, .out = .cubic },
    } ++ fang_moves.calm;
    const shut = start_of(&keys, 5);
    const through = spin.at - 3;
    const let_go = start_of(&keys, lead.len + 4);
    const pulled = start_of(&keys, lead.len + 8);
    const stop = spin.x(spin.long() - 1) - spin.from;
    const falls = spin.end();
    const scene: Scene = .{
        .jaws = .{ .at = shut, .x = 40, .snaps = 2 },
        .spin = spin,
        .ways = &.{
            .{ .at = through - 1, .from = .{ 23, ground - 8 }, .to = .{ 62, ground - 2 } },
            .{
                .at = pulled,
                .from = .{ 58 + stop, ground - 11 },
                .to = .{ 133 + stop, ground - 8 },
            },
        },
        .throws = &.{.{
            .at = let_go,
            .from = .{ 63 + stop, ground - 9 },
            .to = .{ 150, ground - 12 },
            .long = 6,
        }},
        .stays = &.{
            .{ .foe = 0, .from = shut + 8, .to = through, .deg = 58 },
            .{ .foe = 4, .from = let_go + 6, .to = pulled + 2, .deg = 50 },
        },
    };
    break :act duel.Act{
        .level = 2,
        .x = 14,
        .keys = &keys,
        .lit = 5,
        .out = start_of(&keys, keys.len - 2) + 4,
        .foes = &.{
            .{
                .x = 40,
                .y = fang_moves.far,
                .hits = &.{
                    .{ .at = shut, .push = 2, .deg = 10 },
                    .{ .at = shut + 5, .push = -1, .big = 2, .deg = 168 },
                    .{ .at = through, .push = 2, .big = 3, .deg = -8 },
                },
                .dies = through,
                .split = -10,
                .fling = .{ -26, -8 },
                .fling_low = .{ -6, -3 },
            },
            // marked by the ring, whole until he stands
            .{
                .x = 74,
                .y = fang_moves.far,
                .lies = 4,
                .hits = &(ground_down(spin.at + 6, 4, 3, 2) ++
                    [_]Hit{.{ .at = falls, .push = 0, .big = 3, .deg = -24 }}),
                .dies = falls,
                .split = -24,
                .scar = spin.at + 8,
                .fling = .{ -36, -6 },
                .fling_low = .{ -26, -3 },
            },
            .{
                .x = 95,
                .y = fang_moves.far,
                .lies = 4,
                .hits = &(ground_down(spin.at + 15, 4, 3, 2) ++
                    [_]Hit{.{ .at = falls + 4, .push = 0, .big = 3, .deg = 22 }}),
                .dies = falls + 4,
                .split = 22,
                .scar = spin.at + 17,
                .fling = .{ 8, -6 },
                .fling_low = .{ -4, -3 },
            },
            .{
                .x = 135,
                .y = fang_moves.far,
                .hits = &.{
                    .{ .at = let_go + 3, .push = 2, .big = 2, .deg = 4 },
                    .{ .at = pulled, .push = 1, .big = 2, .deg = -14 },
                },
                .dies = pulled,
                .split = -34,
                .fling = .{ -50, -10 },
                .fling_low = .{ -30, -6 },
            },
            .{
                .x = 157,
                .y = fang_moves.far,
                .hits = &.{
                    .{ .at = let_go + 6, .push = 1, .big = 2, .deg = 4 },
                    .{ .at = pulled + 2, .push = 1, .big = 3, .deg = 24 },
                },
                .dies = pulled + 2,
                .split = 26,
                .fling = .{ -40, -12 },
                .fling_low = .{ -13, -3 },
            },
        },
        .paint = spinning(spin),
        .under = under(scene),
        .over = over(scene),
    };
};

const storm: fang_moves.Turning = .{
    .at = 34,
    .turns = &.{ 8, 6, 4, 4, 4, 4, 4, 5, 8 },
    .from = 46,
    .walks = 0.5,
    .r = 24,
};
const caught = [2]usize{ storm.at + 8, storm.at + 15 };
const stood = [2]f64{ 82, 104 };
const stands = fang_moves.far;
const landed = [2]f64{ 40, 132 };
const released = storm.at + storm.grinds() + 1;

// picked up by the ring and carried round, then dropped on its back on his other side
fn carried(comptime k: usize) fn (usize) ?duel.Held {
    return struct {
        fn held(t: usize) ?duel.Held {
            const at = @min(t, released);
            const age = since(at, caught[k]) orelse return null;
            const middle = storm.x(at - storm.at);
            // outside the ring: the first half round behind him, the second all the way, fast and
            // low where it passes before his feet
            const u = float(age) / float(released - caught[k]);
            const past = if (u < 0.5) 1.04 * u else @min(1, 0.52 + 1.55 * (u - 0.5));
            const a = -std.math.pi * (if (k == 0) u else 2 * past);
            const take = @min(1, float(age) / 5);
            const deep: f64 = if (@sin(a) < 0) 4 else 8;
            const side = middle + @cos(a) * 37;
            const x = stood[k] + (side - stood[k]) * take;
            const y = stands + (ground - 1 + @sin(a) * deep - stands) * take;
            const down = @min(1, float(t -| released) / 10);
            return .{
                .x = @round(x + (landed[k] - x) * down),
                .y = @round(y + (stands - y) * down),
                .lift = @round(take * (1 - down) + 4 * 11 * down * (1 - down)),
                .quarters = @as(f64, if (k == 0) -4 else 4) * (float(age) /
                    float(released - caught[k]) * 0.5 + down * 0.5),
            };
        }
    }.held;
}

const passes = 4;
const beat = 7;
const light_3 = act: {
    const near = 24.0;
    const far = 150.0;
    const lead = fang_moves.ready ++ fang_moves.bite(14, 21, 10, .left) ++
        fang_moves.pull(21, 46, .left);
    const stop = storm.x(storm.long() - 1) - storm.from;
    var shuttle: [passes * 2]Key = undefined;
    for (0..passes) |k| {
        const flip = k % 2 == 1;
        const last = k + 1 == passes;
        const other: f64 = if (flip) near else far;
        const to: f64 = if (last) 100 else other;
        shuttle[k * 2] = .{
            .move = "fg_fly",
            .hold = 4,
            .x = to - stop,
            .lift = ([passes]f64{ 3, 4, 3, 3 })[k],
            .hop = 1,
            .flip = flip,
            .bare = .both,
        };
        shuttle[k * 2 + 1] = .{
            // a foot against the flank he came past, he kicks himself off it
            .move = if (last) "fg_hunt" else "fg_bite",
            .frame = if (last) 5 else 4,
            .hold = beat - 4,
            .x = to - stop,
            .lift = if (last) 0 else 1,
            .flip = if (last) flip else !flip,
            .bare = if (last) .none else .both,
        };
    }
    const before = lead ++ [_]Key{
        .{ .move = "fg_turn", .hold = storm.long() },
        .{ .move = "fg_set", .frame = 2, .hold = 2, .x = 48, .out = .cubic },
    } ++ fang_moves.past(fang_moves.cast_out(48, 49, 5, .both))[1..].*;
    const keys = before ++ fang_moves.past(shuttle) ++ [_]Key{
        .{ .move = "fg_hunt", .frame = 5, .hold = 5, .x = 92 - stop, .flip = true },
    } ++ [_]Key{
        .{ .move = "fg_set", .frame = 5, .hold = 8, .flip = true },
        .{ .move = "idle", .hold = 60, .flip = true },
    };
    if (start_of(&lead, lead.len) != storm.at) @compileError("the storm starts elsewhere");
    const shut = start_of(&keys, 5);
    const let_go = start_of(&keys, before.len - 1);
    const off = start_of(&keys, before.len);
    var ways: [passes + 1]Streak = undefined;
    ways[0] = .{ .at = storm.at - 4, .from = .{ 23, ground - 8 }, .to = .{ 62, ground - 2 } };
    for (0..passes) |k| ways[k + 1] = .{
        .at = off + beat * k + 1,
        .from = .{ ([passes]f64{ 82, 152, 20, 152 })[k], ground - ([_]f64{ 7, 12, 6, 11 })[k] },
        .to = .{ ([passes]f64{ 152, 20, 152, 96 })[k], ground - ([_]f64{ 11, 6, 11, 5 })[k] },
        .wide = 3.4 + 0.5 * float(k),
    };
    const all_ways = ways;
    const last = off + beat * (passes - 1) + 2;
    const scene: Scene = .{
        .jaws = .{ .at = shut, .x = 40, .snaps = 2 },
        .spin = storm,
        .ways = &all_ways,
        .throws = &.{
            .{ .at = let_go, .from = .{ 96, ground - 9 }, .to = .{ 126, ground - 12 } },
            .{ .at = let_go, .from = .{ 74, ground - 9 }, .to = .{ 46, ground - 12 } },
        },
        .stays = &.{
            .{ .foe = 0, .from = shut + 8, .to = storm.at - 3, .deg = 58 },
            .{ .foe = 1, .from = let_go + 5, .to = last - 5, .deg = 128 },
            .{ .foe = 2, .from = let_go + 5, .to = last, .deg = 52 },
        },
    };
    break :act duel.Act{
        .level = 3,
        .x = 14,
        .keys = &keys,
        .lit = 5,
        .out = start_of(&keys, keys.len - 2) + 4,
        .foes = &.{
            .{
                .x = 40,
                .y = fang_moves.far,
                .hits = &.{
                    .{ .at = shut, .push = 2, .deg = 10 },
                    .{ .at = shut + 5, .push = -1, .big = 2, .deg = 168 },
                    .{ .at = storm.at - 3, .push = 2, .big = 3, .deg = -8 },
                },
                .dies = storm.at - 3,
                .split = -10,
                .fling = .{ -26, -8 },
                .fling_low = .{ -6, -3 },
            },
            .{
                .x = stood[0],
                .y = stands,
                .held = carried(0),
                .hits = &(silent(ground_down(caught[0], 6, 3, 0)) ++ [_]Hit{
                    .{ .at = let_go + 5, .big = 2, .deg = 186 },
                    .{ .at = off + beat + 4, .big = 2, .deg = 170 },
                    .{ .at = last - 5, .big = 3, .deg = 24 },
                }),
                .dies = last - 5,
                .split = 24,
                .fling = .{ 12, -14 },
                .fling_low = .{ -10, -3 },
            },
            .{
                .x = stood[1],
                .y = stands,
                .held = carried(1),
                .hits = &(silent(ground_down(caught[1], 6, 3, 0)) ++ [_]Hit{
                    .{ .at = let_go + 5, .big = 2, .deg = 6 },
                    .{ .at = off + 3, .big = 2, .deg = -10 },
                    .{ .at = last, .big = 3, .deg = -26 },
                }),
                .dies = last,
                .split = -26,
                .fling = .{ 10, -18 },
                .fling_low = .{ -8, -4 },
            },
        },
        .paint = spinning(storm),
        .under = under(scene),
        .over = over(scene),
    };
};

pub fn light(comptime level: usize) fn (duel.Cast, []Canvas) anyerror!void {
    return struct {
        fn draw(cast: duel.Cast, out: []Canvas) !void {
            duel.play(cast, out, ([3]duel.Act{ light_1, light_2, light_3 })[level - 1]);
        }
    }.draw;
}
