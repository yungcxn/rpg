//! set a: the blow into a foe that lifts its claw; its attack dies in its throat

const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const breath_gale = @import("gale.zig");
const moves = @import("moves.zig");
const puncher = @import("puncher.zig");
const sparring = @import("sparring.zig");
const spent = @import("spent.zig");

const Step = puncher.Step;

const Draw = fn (kit.Cast, []Canvas) anyerror!void;

/// the blow into the body: in, deep in, and out again
fn sunk(comptime light: usize, comptime deep: usize) [6]Step {
    return .{
        .{ .stance = .cock, .hold = 4, .go = -3, .light = light, .open = 1 },
        .{ .stance = .dive, .hold = 3, .go = 15, .light = light, .open = 1 },
        .{ .stance = .sink, .hold = 3, .go = 5, .light = light, .slid = 1 },
        .{ .stance = .bury, .hold = deep, .go = 5, .light = light, .slid = 1, .curve = .cubic },
        .{ .stance = .wrench, .hold = 5, .go = -7, .open = 0.8, .curve = .cubic },
        .{ .stance = .settle, .hold = 4, .go = -5 },
    };
}

fn plan(comptime level: usize) []const Step {
    const light = moves.stage(level);
    const wait = ([_]usize{ 5, 4, 5 })[level - 1];
    return &([_]Step{.{ .stance = .idle, .hold = if (level == 3) 3 else 6 }} ++
        moves.waiting(light, wait, 3) ++ sunk(light, if (level == 1) 7 else 9) ++
        [_]Step{ moves.ram(light), .{ .stance = .idle, .hold = 90 } });
}

fn scene(comptime level: usize) Draw {
    return struct {
        fn draw(cast: kit.Cast, out: []Canvas) !void {
            var steps = comptime plan(level)[0..plan(level).len].*;
            const start: f64 = if (level == 3) 14 else 30;
            var him: puncher.Him = .init(cast, start, breath_gale.accent(level), &steps);
            const hit = him.when(.sink, 0);
            const loose = him.when(.wrench, 0);
            const big = level == 2;
            const x = him.hand(hit)[0] + @as(f64, if (big) 6 else 8);
            const next = x + @as(f64, if (big) 38 else 32);
            him.meet(&steps, 0, x + 9);
            var near: [12]spent.Push = undefined;
            var far: [12]spent.Push = undefined;
            const first: spent.Foe = .{
                .x = x,
                .big = big,
                .from = .{ .x = x + 40, .start = 0, .long = 14 },
                .winds = &.{.{ .at = hit - 14, .until = hit }},
                .folds = &.{.{ .at = hit, .until = loose }},
                .breathless = &.{.{ .at = loose, .seconds = level }},
                .fails = loose + 9,
                .pushes = moves.row(him, 0, .{ .big = big, .up = 2.7 }, &.{
                    .{ .at = hit, .by = 9, .long = 9 },
                }, &near),
                .dies = !big,
            };
            const behind: spent.Foe = .{
                .x = next,
                .from = .{ .x = next + 44, .start = 0, .long = 18 },
                .winds = if (level == 3) &.{.{ .at = hit - 13, .until = hit + 4 }} else &.{},
                .breathless = if (level == 3) &.{.{ .at = hit + 4, .seconds = 3 }} else &.{},
                .fails = if (level == 3) hit + 22 else null,
                .pushes = moves.row(him, 0, .{ .late = 2, .by = 26, .up = 2.5 }, if (level == 3) &.{
                    .{ .at = hit + 4, .by = 7 },
                } else &.{}, &far),
                .dies = true,
            };
            const foes = [_]spent.Foe{ behind, first };
            const events = [_]sparring.Event{
                .{ .blow = .{ .at = hit, .size = 10 + 3 * kit.float(level), .timed = true } },
                .{ .gasp = .{ .at = hit + 2, .count = level } },
                .{ .gust = .{ .at = hit + 1, .far = 52, .tall = 18 } },
            };
            try (sparring.Scene{
                .him = him,
                .level = level,
                .foes = if (level == 1) foes[1..] else &foes,
                .events = events[0..if (level == 3) 3 else 2],
                .gasper = if (level == 1) 0 else 1,
            }).play(out);
        }
    }.draw;
}

pub const one = scene(1);
pub const two = scene(2);
pub const three = scene(3);

/// the same foe twice: too early, one second, and its hammer comes first; then into the lift
pub fn timing(cast: kit.Cast, out: []Canvas) !void {
    var steps = [_]Step{.{ .stance = .idle, .hold = 2 }} ++ sunk(0, 3)[1..].* ++ [_]Step{
        moves.broken(&.{ 8, 16 }, 28),
        .{ .stance = .recoil, .hold = 6, .go = -13, .struck = true, .curve = .cubic },
        .{ .stance = .settle, .hold = 2 },
    } ++ moves.waiting(3, 2, 5) ++ sunk(3, 5) ++ [_]Step{
        moves.ram(2),
        .{ .stance = .idle, .hold = 60 },
    };
    var him: puncher.Him = .init(cast, 30, breath_gale.accent(2), &steps);
    const early = him.when(.sink, 0);
    const out_again = him.when(.wrench, 0);
    const slap = him.when(.recoil, 0);
    const timed = him.when(.sink, 1);
    const loose = him.when(.wrench, 1);
    const x = him.hand(early)[0] + 6;
    const pushed = him.hand(timed)[0] + 6 - x;
    him.meet(&steps, 1, x + pushed + 7);
    var hits: [12]spent.Push = undefined;
    const foe: spent.Foe = .{
        .x = x,
        .big = true,
        .winds = &.{
            .{ .at = slap - 6, .until = slap - 2 },
            .{ .at = timed - 13, .until = timed },
        },
        .strikes = &.{slap},
        .folds = &.{.{ .at = timed, .until = loose }},
        .breathless = &.{
            .{ .at = out_again, .seconds = 1 },
            .{ .at = loose, .seconds = 2 },
        },
        .fails = loose + 8,
        .pushes = moves.row(him, 1, .{ .big = true }, &.{
            .{ .at = early, .by = 2 },
            .{ .at = slap - 14, .by = pushed - 2, .long = 10, .flash = false },
            .{ .at = timed, .by = 7, .long = 9 },
        }, &hits),
    };
    try (sparring.Scene{ .him = him, .level = 2, .foes = &.{foe}, .events = &.{
        .{ .blow = .{ .at = early, .size = 6 } },
        .{ .gasp = .{ .at = early + 2, .count = 0 } },
        .{ .slap = .{ .at = slap } },
        .{ .blow = .{ .at = timed, .size = 16, .timed = true } },
        .{ .gasp = .{ .at = timed + 2, .count = 2 } },
    } }).play(out);
}
