//! the loose wheel against the big one: sawn from behind, then ground until it is white

const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const show = @import("show.zig");
const press_bite = @import("press_bite.zig");
const sawn_foe = @import("sawn_foe.zig");

const Act = show.Act;
const Leg = show.Leg;
const Bite = press_bite.Bite;
const Blow = sawn_foe.Blow;
const float = kit.float;
const push = "wh_push";
const yo = "wh_yo";
// the hub ahead of his fist
const ahead = 13;

pub fn big(cast: kit.Cast, out: []Canvas) !void {
    try show.play(against_big, cast, out);
}

/// the drive: each beat the bite throws him back a little, then two steps win `go` px
fn drives(
    comptime at: usize,
    comptime beats: []const usize,
    comptime go: f64,
) [beats.len * 3]Act {
    var out: [beats.len * 3]Act = undefined;
    var t = at;
    for (beats, 0..) |beat, i| {
        const foot = i * 2 % 6;
        out[i * 3] = .{ .at = t, .move = push, .frame = 6, .go = -2 };
        out[i * 3 + 1] = .{ .at = t + 2, .move = push, .frame = foot, .go = (go + 2) / 2 };
        const second = t + 2 + (beat - 1) / 2;
        out[i * 3 + 2] = .{ .at = second, .move = push, .frame = foot + 1, .go = (go + 2) / 2 };
        t += beat;
    }
    return out;
}

fn bites_of(
    comptime at: usize,
    comptime beats: []const usize,
    comptime foe: usize,
) [beats.len]Bite {
    var out: [beats.len]Bite = undefined;
    var t = at;
    for (beats, &out, 0..) |beat, *bite, i| {
        bite.* = .{ .at = t, .foe = foe, .nth = i };
        t += beat;
    }
    return out;
}

fn shoves(
    comptime at: usize,
    comptime beats: []const usize,
    comptime go: f64,
) [beats.len]Blow {
    var out: [beats.len]Blow = undefined;
    var t = at;
    for (beats, &out) |beat, *blow| {
        blow.* = .{ .at = t, .push = go, .rights = true };
        t += beat;
    }
    return out;
}

fn sum(comptime beats: []const usize) usize {
    var all: usize = 0;
    for (beats) |beat| all += beat;
    return all;
}

const beats_big = [_]usize{ 7, 6, 5, 4, 4, 3, 3 };
const from_big = 66;
const free_big = from_big + sum(&beats_big);
const torn_at = free_big + 12;
// off its middle: the teeth stay in its shin
const at_shin = [2]f64{ -12, 6 };
const against_big: show.Scene = .{
    .level = 1,
    .start = 28,
    .acts = &([_]Act{
        .{ .at = 0 },
        .{ .at = 3, .move = yo, .frame = 0 },
        .{ .at = 6, .move = yo, .frame = 1, .go = -3, .out = .cubic },
        .{ .at = 11, .move = yo, .frame = 2, .go = 9, .out = .quart },
        .{ .at = 18, .move = "wh_walk", .frame = 0, .go = 3, .up = 4 },
        .{ .at = 22, .move = "wh_walk", .frame = 1, .go = 3, .up = 4 },
        .{ .at = 26, .move = "wh_walk", .frame = 2, .go = 3, .up = 4 },
        .{ .at = 30, .move = yo, .frame = 5, .go = -3, .out = .cubic },
        .{ .at = 38, .move = "wh_walk", .frame = 3, .go = 3, .up = -4 },
        .{ .at = 42, .move = "wh_walk", .frame = 4, .go = 3, .up = -4 },
        .{ .at = 46, .move = "wh_walk", .frame = 5, .go = 2, .up = -4 },
        .{ .at = 50, .move = yo, .frame = 6, .go = -3, .out = .cubic },
        .{ .at = 54, .move = push, .frame = 11 },
        .{ .at = 57, .move = push, .frame = 7 },
        .{ .at = 60, .move = push, .frame = 2, .go = 11 },
        .{ .at = 63, .move = push, .frame = 3, .go = 8 },
    } ++ drives(from_big, &beats_big, 0.7) ++ [_]Act{
        .{ .at = free_big, .move = push, .frame = 7, .go = -3, .out = .cubic },
        .{ .at = free_big + 5, .move = push, .frame = 8, .go = 5, .out = .quart },
        .{ .at = free_big + 13, .move = push, .frame = 9, .go = -10, .out = .cubic },
        .{ .at = free_big + 18, .move = yo, .frame = 6, .go = -5, .out = .cubic },
        .{ .at = 127 },
    }),
    .legs = &.{
        .{ .at = 0, .view = .away },
        .{ .at = 3, .view = .held, .fast = false },
        .{ .at = 6, .view = .held },
        .{
            .at = 11,
            .to = .{ .field = .{ 124, 3 } },
            .arc = .{ 0, 5 },
            .pull = .out,
            .print = true,
            .far = true,
        },
        .{ .at = 19, .to = .{ .field = .{ 125, 5 } }, .heat = 2, .print = true },
        .{ .at = 29, .to = .{ .foe = .{ 0, .{ 12, 10 } } }, .pull = .in, .heat = 2 },
        .{ .at = 32, .to = .{ .foe = .{ 0, .{ 10, 9 } } }, .heat = 2.6 },
        .{ .at = 44, .to = .{ .foe = .{ 0, .{ -4, 2 } } }, .heat = 2 },
        .{ .at = 47, .arc = .{ 0, 3 }, .pull = .out, .heat = 1 },
        .{ .at = 52, .view = .held, .heat = 0 },
        .{ .at = 55, .to = .{ .roll = ahead }, .view = .ride, .heat = 0.4 },
        .{ .at = 62, .to = .{ .foe = .{ 0, at_shin } }, .view = .ride, .heat = 0.4 },
        .{ .at = from_big, .to = .{ .foe = .{ 0, at_shin } }, .view = .ride, .heat = 3 },
        .{
            .at = free_big + 5,
            .to = .{ .foe = .{ 0, .{ -9, 21 } } },
            .heat = 3,
            .cable = false,
        },
        .{ .at = free_big + 13, .arc = .{ 0, 8 }, .heat = 3, .sag = 1 },
        .{ .at = free_big + 19, .view = .held, .heat = 0 },
        .{ .at = 127, .view = .away },
    },
    .foes = &.{.{
        .x = 100,
        .heavy = true,
        .blows = &(shoves(from_big, &beats_big, 0.7) ++
            [_]Blow{.{ .at = torn_at, .push = 15 }}),
        .scars = &.{
            .{ .at = 33, .from = .{ 8, 12 }, .to = .{ 0, 10 }, .grow = 11 },
            .{ .at = free_big + 5, .from = .{ -4, 4 }, .to = .{ -1, 20 }, .grow = 8 },
        },
        .broken = torn_at,
    }},
    .hits = &.{
        .{ .at = 32, .x = 109, .y = 10, .size = 10, .deg = 30 },
        .{ .at = 36, .x = 108, .y = 11, .size = 11, .deg = 24 },
        .{ .at = 40, .x = 107, .y = 10, .size = 12, .deg = 18 },
    },
    .bites = &(bites_of(from_big, &beats_big, 0) ++
        [_]Bite{.{ .at = torn_at, .foe = 0, .last = true, .high = 6 }}),
    .grinds = &.{
        .{ .at = 20, .end = 30, .power = 0.8, .off = .{ 2, 6 }, .aim = -25 },
        .{ .at = 32, .end = 44, .power = 1.8, .off = .{ -4, 1 }, .aim = -45 },
        .{ .at = 64, .end = torn_at, .power = 1.6, .off = .{ 8, 0 }, .aim = -112 },
    },
    .burns = &.{.{ .at = 60, .end = free_big + 5, .power = 0.6 }},
};
