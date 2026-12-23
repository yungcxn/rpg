//! set a, the sleeper: the wheel sleeps behind the foe, gets hotter, and is called home through it

const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const wheel_parts = @import("wheel_parts.zig");
const sawn_foe = @import("sawn_foe.zig");
const show = @import("show.zig");

const Act = show.Act;
const Leg = show.Leg;
const float = wheel_parts.float;
const yo = "wh_yo";
const stride = "wh_walk";

pub fn light(comptime level: usize) fn (kit.Cast, []Canvas) anyerror!void {
    return struct {
        fn draw(cast: kit.Cast, out: []Canvas) !void {
            try show.play(lights[level], cast, out);
        }
    }.draw;
}

const lights = [3]show.Scene{ light_1, light_2, light_3 };

const thrown = [_]Act{
    .{ .at = 0 },
    .{ .at = 5, .move = yo, .frame = 0 },
    .{ .at = 10, .move = yo, .frame = 1, .go = -3, .out = .cubic },
    .{ .at = 17, .move = yo, .frame = 2, .go = 9, .out = .quart },
};
const throw_legs = [_]Leg{
    .{ .at = 0, .view = .away },
    .{ .at = 5, .view = .held, .fast = false },
    .{ .at = 10, .view = .held },
};

fn out_past(x: f64) Leg {
    return .{
        .at = 17,
        .to = .{ .field = .{ x, 3 } },
        .arc = .{ 0, 5 },
        .pull = .out,
        .print = true,
        .far = true,
    };
}

fn at_foe(at: usize, foe: usize, off: [2]f64, heat: f64) Leg {
    return .{ .at = at, .to = .{ .foe = .{ foe, off } }, .heat = heat };
}

/// free steps while the wheel is out: `go` px along and `up` px up the screen over all of them
fn walks(comptime at: usize, comptime n: usize, comptime go: f64, comptime up: f64) [n]Act {
    var out: [n]Act = undefined;
    for (&out, 0..) |*act, i| act.* = .{
        .at = at + 4 * i,
        .move = stride,
        .frame = if (go < 0) (5 * n - i) % 6 else i % 6,
        .go = go / float(n),
        .up = up / float(n),
    };
    return out;
}

const light_1: show.Scene = .{
    .level = 0,
    .start = 26,
    .acts = &(thrown ++ walks(24, 3, 8, 0) ++ [_]Act{
        .{ .at = 36, .move = yo, .frame = 4, .go = -2, .out = .cubic },
        .{ .at = 40, .move = yo, .frame = 5, .go = -3, .out = .cubic },
        .{ .at = 49, .move = yo, .frame = 6, .go = -4, .out = .cubic },
        .{ .at = 56, .move = yo, .frame = 1, .go = -2 },
        .{ .at = 61, .move = yo, .frame = 2, .go = 7, .out = .quart },
    } ++ walks(67, 7, 6, 28) ++ [_]Act{
        .{ .at = 95, .move = yo, .frame = 4, .go = -2, .out = .cubic },
        .{ .at = 99, .move = yo, .frame = 5, .go = -3, .out = .cubic },
        .{ .at = 109, .move = yo, .frame = 6, .go = -4, .out = .cubic },
        .{ .at = 118 },
    }),
    .legs = &(throw_legs ++ [_]Leg{
        out_past(106),
        .{ .at = 25, .to = .{ .field = .{ 107, 3 } }, .heat = 1.6, .print = true },
        .{ .at = 38, .to = .{ .foe = .{ 1, .{ 13, 8 } } }, .pull = .in, .heat = 1.6 },
        at_foe(41, 1, .{ 9, 8 }, 2),
        .{ .at = 47, .arc = .{ 0, 2 }, .pull = .out, .heat = 1.7 },
        .{ .at = 52, .view = .held, .heat = 0 },
        .{
            .at = 61,
            .to = .{ .field = .{ 123, 3 } },
            .arc = .{ 0, 5 },
            .pull = .out,
            .print = true,
        },
        .{ .at = 70, .to = .{ .field = .{ 124, 3 } }, .heat = 2.4, .print = true },
        .{ .at = 95, .to = .{ .home = 0.41 }, .pull = .in, .heat = 2.4 },
        .{ .at = 99, .to = .{ .home = 0.1 }, .heat = 2.6 },
        .{ .at = 106, .pull = .out, .heat = 1.7 },
        .{ .at = 111, .view = .held, .heat = 0 },
        .{ .at = 118, .view = .held, .fast = false },
        .{ .at = 124, .view = .away },
    }),
    .foes = &.{
        .{
            .x = 108,
            .deep = 17,
            .walk = .{ .at = 56, .end = 93, .by = -28 },
            .blows = &.{
                .{ .at = 99, .push = -1 },
                .{ .at = 102, .push = -2 },
            },
            .scars = &.{.{ .at = 99, .from = .{ 11, 8 }, .to = .{ -4, 7 }, .grow = 7 }},
            .dies = .{ .at = 106, .push = 14, .up = 3, .lies = 4 },
        },
        .{
            .x = 82,
            .walk = .{ .at = 24, .end = 36, .by = -4 },
            .blows = &.{
                .{ .at = 41, .push = -1 },
                .{ .at = 44, .push = -1 },
            },
            .scars = &.{.{ .at = 41, .from = .{ 11, 8 }, .to = .{ -4, 7 }, .grow = 6 }},
            .dies = .{ .at = 47, .push = 7, .up = 2, .lies = 3 },
        },
    },
    .hits = &.{
        .{ .at = 41, .x = 82, .y = 8, .size = 9, .deg = 20 },
        .{ .at = 47, .x = 70, .y = 8, .size = 21, .lean = -1, .deg = 4 },
        .{ .at = 99, .x = 87, .y = 22, .size = 10, .deg = 24 },
        .{ .at = 106, .x = 74, .y = 29, .size = 21, .lean = -1, .deg = 23, .deep = 19 },
    },
    .grinds = &.{
        .{ .at = 27, .end = 38, .power = 0.5, .off = .{ 2, 6 }, .aim = -25 },
        .{ .at = 41, .end = 47, .power = 1.4, .off = .{ -4, 1 }, .aim = -45 },
        .{ .at = 72, .end = 95, .power = 0.8, .off = .{ 2, 6 }, .aim = -25 },
        .{ .at = 99, .end = 106, .power = 1.6, .off = .{ -4, 1 }, .aim = -45 },
    },
};

const light_2: show.Scene = .{
    .level = 1,
    .start = 26,
    .acts = &(thrown ++ walks(24, 5, 8, 26) ++ [_]Act{
        .{ .at = 44, .move = yo, .frame = 5, .go = -3, .out = .cubic },
    } ++ walks(51, 4, -6, -26) ++ [_]Act{
        .{ .at = 67, .move = yo, .frame = 6, .go = -8, .out = .cubic },
        .{ .at = 75, .move = yo, .frame = 1 },
        .{ .at = 79, .move = yo, .frame = 2, .go = 9, .out = .cubic },
        .{ .at = 83, .move = yo, .frame = 7, .go = 5, .ghosts = true },
        .{ .at = 87, .move = yo, .frame = 8, .go = 5, .ghosts = true },
        .{ .at = 91, .move = yo, .frame = 9, .go = 74, .hop = 25, .ghosts = true },
        .{ .at = 105, .move = yo, .frame = 4, .go = 9, .out = .cubic },
        .{ .at = 113, .move = yo, .frame = 6, .go = 2 },
        .{ .at = 121 },
    }),
    .legs = &(throw_legs ++ [_]Leg{
        out_past(144),
        .{ .at = 26, .to = .{ .field = .{ 145, 3 } }, .heat = 2, .print = true },
        .{ .at = 40, .to = .{ .home = 0.34 }, .pull = .in, .heat = 2 },
        .{ .at = 44, .to = .{ .home = 0.08 }, .heat = 2.6 },
        .{ .at = 53, .to = .{ .foe = .{ 1, .{ 12, 12 } } }, .arc = .{ 0, 9 }, .heat = 2.6 },
        at_foe(61, 1, .{ 9, 9 }, 3),
        .{ .at = 69, .arc = .{ 0, 9 }, .pull = .in, .heat = 1.8, .sag = 3 },
        .{ .at = 75, .view = .held },
        .{ .at = 79, .to = .{ .hand = .{ 18, 8 } }, .pull = .out, .sag = 1 },
        .{ .at = 83, .to = .{ .foe = .{ 1, .{ -13, 5 } } }, .heat = 1.4, .print = true },
        .{ .at = 89, .to = .{ .foe = .{ 1, .{ -9, 5 } } }, .heat = 2.4 },
        .{
            .at = 95,
            .to = .{ .foe = .{ 1, .{ 38, 5 } } },
            .pull = .out,
            .heat = 2.4,
            .print = true,
        },
        .{ .at = 102, .to = .{ .hand = .{ 21, 5 } }, .heat = 1.6, .print = true },
        .{ .at = 109, .arc = .{ 0, 4 }, .pull = .in, .sag = 2 },
        .{ .at = 115, .view = .held, .fast = false },
        .{ .at = 122, .view = .away },
    }),
    .foes = &.{
        .{
            .x = 106,
            .deep = 13,
            .blows = &.{
                .{ .at = 44, .push = -2 },
                .{ .at = 47, .push = -1 },
                .{ .at = 50, .push = -1 },
            },
            .dies = .{ .at = 53, .push = 24, .up = 3.4, .lies = 14 },
        },
        .{
            .x = 76,
            .blows = &.{
                .{ .at = 61, .push = -1 },
                .{ .at = 65, .push = -1 },
                .{ .at = 69, .push = 10, .up = 3, .turn = 180 },
            },
            .scars = &.{.{ .at = 61, .from = .{ 9, 9 }, .to = .{ -7, 7 }, .grow = 8 }},
            .dies = .{ .at = 95, .cut = .upright, .push = 6, .up = 4, .lies = 12 },
        },
    },
    .hits = &.{
        .{ .at = 44, .x = 114, .y = 20, .size = 10, .deg = 20 },
        .{ .at = 48, .x = 111, .y = 20, .size = 11, .deg = 18 },
        .{ .at = 53, .x = 101, .y = 22, .size = 21, .lean = -1, .deg = 16, .deep = 13 },
        .{ .at = 61, .x = 84, .y = 10, .size = 12, .deg = 30 },
        .{ .at = 69, .x = 76, .y = 11, .size = 17, .lean = -1, .deg = 24 },
        .{ .at = 89, .x = 74, .y = 7, .size = 10, .lean = -1 },
        .{ .at = 95, .x = 84, .y = 7, .size = 18, .deg = 4 },
    },
    .grinds = &.{
        .{ .at = 28, .end = 40, .power = 0.6, .off = .{ 2, 6 }, .aim = -25 },
        .{ .at = 44, .end = 53, .power = 1.6, .off = .{ -4, 1 }, .aim = -45 },
        .{ .at = 61, .end = 69, .power = 1.8, .off = .{ -4, 2 }, .aim = -50 },
        .{ .at = 89, .end = 95, .power = 1.6, .off = .{ 4, -4 }, .aim = -120 },
    },
};

const light_3: show.Scene = .{
    .level = 2,
    .start = 22,
    .acts = &(thrown ++ walks(24, 5, 10, 15) ++ [_]Act{
        .{ .at = 44, .move = yo, .frame = 4, .go = 0 },
    } ++ walks(48, 3, -4, -5) ++ [_]Act{
        .{ .at = 60, .move = yo, .frame = 5, .go = -4, .out = .cubic },
    } ++ walks(66, 2, -5, -10) ++ [_]Act{
        .{ .at = 74, .move = yo, .frame = 6, .go = -8, .out = .cubic },
        .{ .at = 78, .move = yo, .frame = 1 },
        .{ .at = 83, .move = yo, .frame = 2, .go = 6, .out = .cubic },
        .{ .at = 86, .move = yo, .frame = 7, .go = 17, .up = -7, .ghosts = true },
        .{ .at = 90, .move = yo, .frame = 8, .go = 22, .ghosts = true },
        .{ .at = 94, .move = yo, .frame = 7, .go = 26, .up = 7, .ghosts = true },
        .{ .at = 99, .move = yo, .frame = 10 },
        .{ .at = 107, .move = yo, .frame = 11 },
        .{ .at = 116, .move = yo, .frame = 6, .go = -3, .out = .cubic },
        .{ .at = 125 },
    }),
    .legs = &(throw_legs ++ [_]Leg{
        out_past(89),
        .{ .at = 23, .to = .{ .field = .{ 90, 4 } }, .heat = 3, .print = true },
        .{ .at = 36, .to = .{ .foe = .{ 0, .{ 12, 8 } } }, .pull = .in, .heat = 3 },
        at_foe(39, 0, .{ 9, 8 }, 3),
        .{ .at = 45, .to = .{ .foe = .{ 2, .{ 11, 11 } } }, .arc = .{ 0, 19 }, .heat = 3 },
        at_foe(54, 2, .{ 9, 9 }, 3),
        .{ .at = 62, .to = .{ .field = .{ 137, 10 } }, .pull = .in, .heat = 3 },
        .{ .at = 68, .to = .{ .field = .{ 135, 12 } }, .heat = 3 },
        .{ .at = 70, .arc = .{ 0, 1 }, .pull = .in, .heat = 2 },
        .{ .at = 78, .view = .held },
        .{ .at = 83, .to = .{ .roll = 17 }, .pull = .out, .sag = 1, .heat = 1.2 },
        .{ .at = 86, .to = .{ .roll = 19 }, .heat = 3, .tow = true, .print = true },
        .{ .at = 98, .to = .{ .foe = .{ 1, .{ 16, 6 } } }, .heat = 3, .pull = .out },
        at_foe(103, 1, .{ 10, 9 }, 3),
        .{ .at = 111, .to = .{ .hand = .{ 9, 1 } }, .pull = .in, .heat = 3 },
        .{ .at = 114, .to = .{ .hand = .{ 5, 1 } }, .view = .held, .heat = 1 },
        .{ .at = 120, .view = .held, .fast = false },
        .{ .at = 126, .view = .away },
    }),
    .twin = &.{
        .{ .at = 0, .view = .away, .to = .{ .field = .{ 77, 9 } }, .heat = 3 },
        .{ .at = 45, .to = .{ .foe = .{ 1, .{ -13, 8 } } }, .arc = .{ 0, 3 }, .heat = 3 },
        at_foe(52, 1, .{ -10, 8 }, 3),
        .{ .at = 62, .to = .{ .field = .{ 125, 10 } }, .pull = .in, .heat = 3 },
        .{ .at = 68, .view = .away, .to = .{ .hand = .{ -4, 4 } }, .heat = 3 },
        .{ .at = 98, .to = .{ .foe = .{ 0, .{ -16, 6 } } }, .heat = 3, .pull = .out },
        at_foe(103, 0, .{ -10, 9 }, 3),
        .{ .at = 111, .to = .{ .hand = .{ -20, 1 } }, .pull = .in, .heat = 3 },
        .{ .at = 114, .to = .{ .hand = .{ 5, 1 } }, .heat = 3 },
        .{ .at = 116, .view = .away },
    },
    .foes = &.{
        .{
            .x = 68,
            .blows = &.{
                .{ .at = 39, .push = -1 },
                .{ .at = 42, .push = -1 },
                .{ .at = 45, .push = 0, .up = 3.4 },
                .{ .at = 75, .push = 4, .up = 2.4 },
                // rammed out of his way
                .{ .at = 88, .push = 1, .up = 3.6, .turn = 0 },
                .{ .at = 104, .push = 1 },
                .{ .at = 107, .push = 1 },
            },
            .scars = &.{
                .{ .at = 39, .from = .{ 10, 8 }, .to = .{ -6, 7 }, .grow = 6 },
                .{ .at = 75, .from = .{ 9, 10 }, .to = .{ -8, 10 }, .grow = 2 },
                .{ .at = 104, .from = .{ -10, 10 }, .to = .{ 8, 9 }, .grow = 7 },
            },
            .dies = .{ .at = 111, .push = -12, .up = 4.4, .lies = 0 },
        },
        .{
            .x = 120,
            .blows = &.{
                .{ .at = 52, .push = 1 },
                .{ .at = 57, .push = 1 },
                .{ .at = 62, .push = 3 },
                .{ .at = 67, .push = -13, .up = 3.6 },
                .{ .at = 104, .push = -1 },
                .{ .at = 107, .push = -1 },
            },
            .scars = &.{
                .{ .at = 52, .from = .{ -9, 10 }, .to = .{ 4, 5 }, .grow = 10 },
                .{ .at = 104, .from = .{ 10, 10 }, .to = .{ -8, 9 }, .grow = 7 },
            },
            .dies = .{ .at = 111, .push = 12, .up = 4.6, .lies = 0 },
        },
        .{
            .x = 152,
            .blows = &.{
                .{ .at = 54, .push = -1 },
                .{ .at = 58, .push = -1 },
                .{ .at = 62, .push = -7 },
            },
            .scars = &.{.{ .at = 54, .from = .{ 10, 9 }, .to = .{ -5, 7 }, .grow = 8 }},
            .dies = .{ .at = 67, .push = 12, .up = 4.2 },
        },
    },
    .hits = &.{
        .{ .at = 39, .x = 77, .y = 8, .size = 10, .deg = 20 },
        .{ .at = 45, .x = 70, .y = 10, .size = 16, .deg = 8 },
        .{ .at = 52, .x = 112, .size = 11, .lean = -1 },
        .{ .at = 54, .x = 159, .size = 11 },
        .{ .at = 67, .x = 132, .y = 12, .size = 30, .deg = -78 },
        .{ .at = 75, .x = 66, .y = 10, .size = 11, .lean = -1, .deg = 4 },
        .{ .at = 111, .x = 66, .y = 9, .size = 19, .deg = 4 },
        .{ .at = 111, .x = 112, .y = 9, .size = 19, .lean = -1, .deg = 4 },
        .{ .at = 114, .x = 91, .y = 14, .size = 30, .deg = -86 },
    },
    .grinds = &.{
        .{ .at = 25, .end = 36, .power = 1, .off = .{ 2, 6 }, .aim = -25 },
        .{ .at = 39, .end = 45, .power = 1.8, .off = .{ -4, 1 }, .aim = -45 },
        .{ .at = 54, .end = 62, .power = 1.6, .aim = -30, .off = .{ -5, 3 } },
        .{ .at = 104, .end = 111, .power = 1.8, .aim = -50, .off = .{ -2, -5 } },
    },
    .over = other_half,
};

/// what the other half throws off
fn other_half(frame: show.Frame) !void {
    const tap = frame.t >= 52 and frame.t < 62;
    if (!tap and (frame.t < 104 or frame.t >= 111)) return;
    const x = sawn_foe.place(frame.show.foes[if (tap) 1 else 0], frame.t)[0];
    const off: [2]f64 = if (tap) .{ 6, 6 } else .{ 9, 14 };
    const spot = [2]f64{ x - off[0], kit.ground - off[1] };
    wheel_parts.grind(frame.c, spot, frame.t + 1, 1.7, if (tap) -150 else -130, 2);
}
