//! the loose wheel's heavy: driven before him while it is held, a bite a beat, hotter each time

const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const show = @import("show.zig");
const press_bite = @import("press_bite.zig");
const sawn_foe = @import("sawn_foe.zig");
const burning_track = @import("burning_track.zig");

const Act = show.Act;
const Leg = show.Leg;
const Bite = press_bite.Bite;
const Blow = sawn_foe.Blow;
const float = kit.float;
const push = "wh_push";
const yo = "wh_yo";
// the hub ahead of his fist
const ahead = 13;

pub fn heavy(comptime level: usize) fn (kit.Cast, []Canvas) anyerror!void {
    return struct {
        fn draw(cast: kit.Cast, out: []Canvas) !void {
            try show.play(heavies[level], cast, out);
        }
    }.draw;
}

pub fn big(cast: kit.Cast, out: []Canvas) !void {
    try show.play(against_big, cast, out);
}

const heavies = [3]show.Scene{ heavy_1, heavy_2, heavy_3 };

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

/// set down, one shove, one bite, a step back
const tapped = [_]Act{
    .{ .at = 0 },
    .{ .at = 4, .move = push, .frame = 11 },
    .{ .at = 9, .move = push, .frame = 7, .go = -2, .out = .cubic },
    .{ .at = 13, .move = push, .frame = 8, .go = 13, .out = .quart },
    .{ .at = 18, .move = push, .frame = 6, .go = -3, .out = .cubic },
};
const tap_at = 14;
const tap_legs = [_]Leg{
    .{ .at = 0, .view = .away },
    .{ .at = 4, .view = .held, .fast = false },
    .{ .at = 9, .to = .{ .roll = ahead }, .view = .ride },
};

const beats_1 = [_]usize{ 9, 8, 7, 6 };
const from_1 = 37;
const free_1 = from_1 + sum(&beats_1);
const heavy_1: show.Scene = .{
    .level = 0,
    .start = 18,
    .acts = &(tapped ++ [_]Act{
        .{ .at = 24, .move = push, .frame = 11, .go = -1 },
        .{ .at = 29, .move = push, .frame = 3, .go = 4 },
        .{ .at = 33, .move = push, .frame = 4, .go = 5 },
    } ++ drives(from_1, &beats_1, 6) ++ [_]Act{
        .{ .at = free_1, .move = push, .frame = 7, .go = -2, .out = .cubic },
        .{ .at = free_1 + 6, .move = push, .frame = 8, .go = 12, .out = .quart },
        .{ .at = free_1 + 14, .move = push, .frame = 9, .go = -2, .out = .cubic },
        .{ .at = free_1 + 25, .move = push, .frame = 10, .go = -3, .out = .cubic },
        .{ .at = free_1 + 32, .move = yo, .frame = 6, .go = -3, .out = .cubic },
        .{ .at = 112 },
    }),
    .legs = &(tap_legs ++ [_]Leg{
        .{ .at = 24, .to = .{ .roll = ahead }, .view = .ride, .heat = 0.4 },
        .{ .at = from_1, .to = .{ .roll = ahead }, .view = .ride, .heat = 1.7, .print = true },
        .{
            .at = free_1 + 8,
            .to = .{ .roll = ahead + 16 },
            .pull = .out,
            .heat = 1.7,
            .print = true,
            .sag = 1,
        },
        .{ .at = free_1 + 16, .to = .{ .roll = ahead + 20 }, .heat = 1.4 },
        .{ .at = free_1 + 25, .arc = .{ 0, 5 }, .pull = .in, .heat = 0.8, .sag = 2 },
        .{ .at = free_1 + 32, .view = .held, .heat = 0 },
        .{ .at = 112, .view = .held, .fast = false },
        .{ .at = 120, .view = .away },
    }),
    .foes = &.{
        .{
            .x = 63,
            .blows = &([_]Blow{.{ .at = tap_at, .push = 8 }} ++ shoves(from_1, &beats_1, 6) ++
                [_]Blow{.{ .at = free_1 + 7, .push = 34, .up = 4.4 }}),
        },
        .{
            .x = 146,
            .blows = &.{.{ .at = free_1 + 25, .push = 9, .up = 2.6, .turn = 0 }},
        },
    },
    .bites = &([_]Bite{.{ .at = tap_at, .foe = 0, .nth = 1 }} ++ bites_of(from_1, &beats_1, 0) ++
        [_]Bite{.{ .at = free_1 + 7, .foe = 0, .last = true }}),
    .grinds = &.{
        .{ .at = from_1, .end = free_1 + 7, .power = 1, .off = .{ 8, -3 }, .aim = -82 },
    },
    .burns = &.{.{ .at = 29, .end = free_1 + 8, .power = 0.3 }},
};

const beats_2 = [_]usize{ 7, 6, 6, 5, 5, 4, 4 };
const from_2 = 30;
const free_2 = from_2 + sum(&beats_2);
const loose_2 = free_2 + 6;
const heavy_2: show.Scene = .{
    .level = 1,
    .start = 14,
    .acts = &(tapped ++ [_]Act{
        .{ .at = 23, .move = push, .frame = 3, .go = 5 },
        .{ .at = 27, .move = push, .frame = 4, .go = 5 },
    } ++ drives(from_2, &beats_2, 5) ++ [_]Act{
        .{ .at = free_2, .move = push, .frame = 7, .go = -2, .out = .cubic },
        .{ .at = loose_2 - 1, .move = push, .frame = 8, .go = 12, .out = .quart },
        .{ .at = loose_2 + 8, .move = push, .frame = 9, .go = -3, .out = .cubic },
        .{ .at = loose_2 + 20, .move = push, .frame = 10, .go = -3, .out = .cubic },
        .{ .at = loose_2 + 30, .move = yo, .frame = 6, .go = -6, .out = .cubic },
        .{ .at = 118 },
    }),
    .legs = &(tap_legs ++ [_]Leg{
        .{ .at = 23, .to = .{ .roll = ahead }, .view = .ride, .heat = 0.6 },
        .{ .at = from_2, .to = .{ .roll = ahead }, .view = .ride, .heat = 3, .print = true },
        .{
            .at = from_2 + 19,
            .to = .{ .roll = ahead },
            .view = .ride,
            .heat = 3,
            .burns = true,
        },
        .{
            .at = loose_2,
            .to = .{ .field = .{ 146, 3 } },
            .heat = 3,
            .pull = .out,
            .burns = true,
            .cable = false,
        },
        .{ .at = loose_2 + 12, .to = .{ .foe = .{ 2, .{ -9, 6 } } }, .heat = 3, .cable = false },
        .{ .at = loose_2 + 20, .arc = .{ 0, 10 }, .pull = .in, .heat = 1, .sag = 1 },
        .{ .at = loose_2 + 30, .view = .held, .heat = 0 },
        .{ .at = 118, .view = .held, .fast = false },
        .{ .at = 124, .view = .away },
    }),
    .foes = &.{
        .{
            .x = 59,
            .blows = &([_]Blow{.{ .at = tap_at, .push = 8 }} ++ shoves(from_2, &beats_2, 5)),
            .dies = .{ .at = loose_2 + 1, .push = 12, .up = 5, .lies = 10 },
        },
        .{
            .x = 94,
            .blows = &(shoves(from_2 + 13, beats_2[2..], 5) ++
                [_]Blow{.{ .at = loose_2 + 3, .push = -8, .up = 4.6 }}),
        },
        .{
            .x = 160,
            .blows = &.{
                .{ .at = loose_2 + 12, .push = 1 },
                .{ .at = loose_2 + 16, .push = 1 },
                .{ .at = loose_2 + 20, .push = -9, .up = 3, .turn = 180 },
            },
        },
    },
    .bites = &([_]Bite{.{ .at = tap_at, .foe = 0, .nth = 1 }} ++ bites_of(from_2, &beats_2, 0) ++
        [_]Bite{
            .{ .at = loose_2 + 1, .foe = 0, .last = true },
            .{ .at = loose_2 + 3, .foe = 1, .nth = 3 },
            .{ .at = loose_2 + 12, .foe = 2, .nth = 2 },
            .{ .at = loose_2 + 16, .foe = 2, .nth = 3 },
            .{ .at = loose_2 + 20, .foe = 2, .nth = 4 },
        }),
    .grinds = &.{
        .{ .at = from_2, .end = loose_2, .power = 1.2, .off = .{ 8, -3 }, .aim = -82 },
    },
    .burns = &.{.{ .at = 27, .end = loose_2 + 8, .power = 0.7 }},
    .under = burning_track.draw,
};

const beats_3 = [_]usize{ 6, 5, 4, 4, 4 };
const from_3 = 29;
const free_3 = from_3 + sum(&beats_3);
const loose_3 = free_3 + 6;
const home_3 = loose_3 + 20;
const heavy_3: show.Scene = .{
    .level = 2,
    .start = 13,
    .acts = &(tapped ++ [_]Act{
        .{ .at = 23, .move = push, .frame = 3, .go = 5 },
        .{ .at = 26, .move = push, .frame = 4, .go = 4 },
    } ++ drives(from_3, &beats_3, 4) ++ [_]Act{
        .{ .at = free_3, .move = push, .frame = 7, .go = -2, .out = .cubic },
        .{ .at = loose_3 - 1, .move = push, .frame = 8, .go = 10, .out = .quart },
        .{ .at = loose_3 + 8, .move = push, .frame = 9, .go = -4, .out = .cubic },
        .{ .at = home_3 - 2, .move = push, .frame = 10, .go = -3, .out = .cubic },
        .{ .at = home_3 + 8, .move = yo, .frame = 3, .go = -2, .out = .cubic },
        .{ .at = home_3 + 17, .move = yo, .frame = 6, .go = -13, .out = .cubic },
        .{ .at = 118 },
    }),
    .legs = &(tap_legs ++ [_]Leg{
        .{ .at = 23, .to = .{ .roll = ahead }, .view = .ride, .heat = 0.8 },
        .{ .at = from_3, .to = .{ .roll = ahead }, .view = .ride, .heat = 3, .print = true },
        .{ .at = from_3 + 11, .to = .{ .roll = ahead }, .view = .ride, .heat = 3, .burns = true },
        .{
            .at = loose_3,
            .to = .{ .field = .{ 161, 4 } },
            .heat = 3,
            .pull = .out,
            .burns = true,
            .cable = false,
        },
        .{ .at = loose_3 + 15, .to = .{ .field = .{ 162, 4 } }, .heat = 3, .cable = false },
        .{
            .at = home_3,
            .to = .{ .field = .{ 62, 4 } },
            .heat = 3,
            .drinks = true,
            .cable = false,
        },
        .{ .at = home_3 + 14, .pull = .out, .heat = 3 },
        .{ .at = home_3 + 17, .view = .held, .heat = 1 },
        .{ .at = 112, .view = .held, .heat = 0, .fast = false },
        .{ .at = 122, .view = .away },
    }),
    .foes = &.{
        .{
            .x = 58,
            .blows = &([_]Blow{.{ .at = tap_at, .push = 8 }} ++ shoves(from_3, &beats_3, 4) ++
                [_]Blow{.{ .at = loose_3 + 1, .push = 4, .up = 4.8 }}),
            .dies = .{ .at = home_3 + 11, .push = -8, .up = 2.6, .lies = 0 },
        },
        .{
            .x = 106,
            .blows = &.{.{ .at = loose_3 + 3, .push = 4, .up = 4.4 }},
            .dies = .{ .at = home_3 + 7, .push = -8, .up = 2.8, .lies = 0 },
        },
        .{
            .x = 137,
            .blows = &.{.{ .at = loose_3 + 6, .push = 2, .up = 4 }},
            .dies = .{ .at = home_3 + 3, .push = -8, .up = 3, .lies = 0 },
        },
    },
    .bites = &([_]Bite{.{ .at = tap_at, .foe = 0, .nth = 1 }} ++ bites_of(from_3, &beats_3, 0) ++
        [_]Bite{
            .{ .at = loose_3 + 1, .foe = 0, .last = true },
            .{ .at = loose_3 + 3, .foe = 1, .nth = 3 },
            .{ .at = loose_3 + 6, .foe = 2, .nth = 3 },
            .{ .at = home_3 + 3, .foe = 2, .nth = 4, .lean = -1 },
            .{ .at = home_3 + 7, .foe = 1, .nth = 4, .lean = -1 },
            .{ .at = home_3 + 11, .foe = 0, .last = true, .lean = -1 },
        }),
    .grinds = &.{
        .{ .at = from_3, .end = loose_3, .power = 1.4, .off = .{ 8, -3 }, .aim = -82 },
        .{ .at = loose_3 + 13, .end = home_3, .power = 1.6, .off = .{ 2, 6 }, .aim = -160 },
    },
    .burns = &.{.{ .at = 26, .end = loose_3 + 10, .power = 1 }},
    .under = burning_track.draw,
};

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
        .{ .at = free_big + 13, .arc = .{ 0, 8 }, .heat = 1.7, .sag = 1 },
        .{ .at = free_big + 19, .view = .held, .heat = 0 },
        .{ .at = 127, .view = .away },
    },
    .foes = &.{.{
        .x = 100,
        .heavy = true,
        .blows = &(shoves(from_big, &beats_big, 0.7) ++
            [_]Blow{.{ .at = torn_at, .push = 9 }}),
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
