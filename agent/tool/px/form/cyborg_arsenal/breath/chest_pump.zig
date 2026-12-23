//! set c: the fist pumps on its chest, it swells, the last stroke drives the air out of its back

const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const breath_gale = @import("gale.zig");
const moves = @import("moves.zig");
const puncher = @import("puncher.zig");
const sparring = @import("sparring.zig");
const spent = @import("spent.zig");

const Step = puncher.Step;

const Draw = fn (kit.Cast, []Canvas) anyerror!void;

/// stroke after stroke, each a little quicker and a stage brighter; the last with the whole back
fn pumping(
    comptime strokes: usize,
    comptime top: usize,
    comptime first: usize,
    comptime last: usize,
) [2 * strokes]Step {
    const buried = if (strokes == 5) 7 else 9;
    var out: [2 * strokes]Step = undefined;
    for (0..strokes) |i| {
        const is_last = i + 1 == strokes;
        const light = @min(top, i + 1);
        out[2 * i] = .{
            .stance = .lift,
            .hold = if (is_last) last else @max(5, first - i),
            .go = if (is_last) -7 else -3,
            .light = light,
            .open = 0.7 + 0.2 * kit.float(i),
            .curve = .cubic,
        };
        out[2 * i + 1] = .{
            .stance = if (is_last) .sink else .press,
            .hold = if (is_last) buried else 3,
            .go = if (is_last) 9 else 3,
            .light = light,
            .slid = 1,
            .curve = .cubic,
        };
    }
    return out;
}

fn count_of(level: usize) usize {
    return ([_]usize{ 2, 3, 5 })[level - 1];
}

fn plan(comptime level: usize) []const Step {
    const light = moves.stage(level);
    const first = if (level == 3) 6 else 8;
    const last = ([_]usize{ 11, 8, 8 })[level - 1];
    return &([_]Step{.{ .stance = .idle, .hold = ([_]usize{ 8, 4, 2 })[level - 1] }} ++
        moves.waiting(0, ([_]usize{ 3, 2, 1 })[level - 1], 4) ++ [_]Step{
        .{ .stance = .cock, .hold = 4, .go = 6, .open = 1 },
    } ++ pumping(count_of(level), light, first, last) ++ [_]Step{
        .{ .stance = .wrench, .hold = 3, .go = -5, .open = 0.8, .curve = .cubic },
        .{ .stance = .settle, .hold = 3, .go = -4 },
        moves.ram(light),
        .{ .stance = .idle, .hold = 90 },
    });
}

fn scene(comptime level: usize) Draw {
    return struct {
        fn draw(cast: kit.Cast, out: []Canvas) !void {
            var steps = comptime plan(level)[0..plan(level).len].*;
            const start: f64 = ([_]f64{ 20, 18, 20 })[level - 1];
            var him: puncher.Him = .init(cast, start, breath_gale.accent(level), &steps);
            const total = comptime count_of(level);
            var strokes: [total]usize = undefined;
            for (strokes[0 .. total - 1], 0..) |*stroke, i| stroke.* = him.when(.press, i);
            const last = him.when(.sink, 0);
            strokes[total - 1] = last;
            const big = level == 2;
            const x = him.hand(strokes[0])[0] + @as(f64, if (big) 7 else 9);
            const next = x + ([_]f64{ 34, 40, 36 })[level - 1];
            him.meet(&steps, 0, x + 8);
            var rows: [3][12]spent.Push = undefined;
            const pumped: spent.Foe = .{
                .x = x,
                .big = big,
                .from = .{ .x = x + 40, .start = 0, .long = 14 },
                .winds = &.{.{ .at = strokes[0] - 11, .until = strokes[0] }},
                .strokes = &strokes,
                .breathless = &.{.{ .at = last + 3, .seconds = level }},
                .fails = last + 12,
                .pushes = moves.row(him, 0, .{ .big = big, .up = 2.6 }, &.{
                    .{ .at = strokes[0], .by = 1 },
                    .{ .at = last, .by = 7, .long = 10 },
                }, &rows[0]),
                .dies = !big,
            };
            const thrown: spent.Foe = .{
                .x = next,
                .from = .{ .x = next + 44, .start = 0, .long = 22 },
                .breathless = if (level == 1) &.{} else &.{
                    .{ .at = last + 6, .seconds = level },
                },
                .pushes = moves.row(him, 0, .{
                    .late = 2,
                    .by = 22,
                    .up = 2.3,
                }, &.{
                    .{ .at = last + 2, .by = 20, .up = 2.4, .long = 14 },
                }, &rows[1]),
                .dies = true,
            };
            const farther: spent.Foe = .{
                .x = next + 29,
                .from = .{ .x = next + 72, .start = 0, .long = 26 },
                .breathless = &.{.{ .at = last + 4, .seconds = 3 }},
                .pushes = moves.row(him, 0, .{ .late = 3, .by = 22, .up = 2.1 }, &.{
                    .{ .at = last + 4, .by = 18, .up = 1.8, .long = 14 },
                }, &rows[2]),
                .dies = true,
            };
            const foes = [_]spent.Foe{ farther, thrown, pumped };
            var events: [total + 1]sparring.Event = undefined;
            for (strokes, 0..) |stroke, i| events[i] = .{ .blow = .{
                .at = stroke,
                .size = if (stroke == last) 10 + 3 * @as(f64, level) else 6,
                .timed = stroke == last,
            } };
            events[total] = .{ .gust = .{
                .at = last + 1,
                .far = 44 + 14 * @as(f64, level),
                .tall = 16 + 8 * @as(f64, level),
            } };
            try (sparring.Scene{
                .him = him,
                .level = level,
                .foes = foes[if (level == 3) 0 else 1..],
                .events = &events,
            }).play(out);
        }
    }.draw;
}

pub const one = scene(1);
pub const two = scene(2);
pub const three = scene(3);

/// the same foe twice: let go half full it only coughs; full, it throws the one behind it
pub fn timing(cast: kit.Cast, out: []Canvas) !void {
    var steps = [_]Step{
        .{ .stance = .idle, .hold = 2 },
        .{ .stance = .cock, .hold = 3, .go = 6, .open = 1 },
    } ++ pumping(2, 1, 6, 5) ++ [_]Step{
        .{ .stance = .wrench, .hold = 4, .go = -5, .open = 0.8, .curve = .cubic },
        .{ .stance = .settle, .hold = 3, .go = -3 },
        moves.broken(&.{ 8, 15 }, 24),
        .{ .stance = .recoil, .hold = 6, .go = -10, .struck = true, .curve = .cubic },
    } ++ moves.waiting(0, 1, 7) ++ [_]Step{
        .{ .stance = .cock, .hold = 4, .go = 7, .open = 1 },
    } ++ pumping(3, 3, 6, 10) ++ [_]Step{
        .{ .stance = .wrench, .hold = 6, .go = -5, .open = 0.8, .curve = .cubic },
        .{ .stance = .settle, .hold = 5, .go = -4 },
        .{ .stance = .idle, .hold = 60 },
    };
    var him: puncher.Him = .init(cast, 34, breath_gale.accent(2), &steps);
    const early = [_]usize{ him.when(.press, 0), him.when(.sink, 0) };
    const slap = him.when(.recoil, 0);
    const full = [_]usize{ him.when(.press, 1), him.when(.press, 2), him.when(.sink, 1) };
    const x = him.hand(early[0])[0] + 7;
    const pushed = him.hand(full[0])[0] + 7 - x;
    const next = x + 44;
    const half: spent.Foe = .{
        .x = x,
        .big = true,
        .winds = &.{
            .{ .at = slap - 7, .until = slap - 2 },
            .{ .at = full[0] - 12, .until = full[0] },
        },
        .strikes = &.{slap},
        .strokes = &early,
        .full = false,
        .breathless = &.{
            .{ .at = early[1] + 3, .seconds = 1 },
            .{ .at = full[2] + 3, .seconds = 2 },
        },
        .fails = full[2] + 12,
        .pushes = &.{
            .{ .at = early[1], .by = 3 },
            .{ .at = slap + 2, .by = pushed - 3, .long = 10, .flash = false },
            .{ .at = full[2], .by = 7, .long = 10 },
        },
    };
    var foe = half;
    foe.strokes = &full;
    foe.full = true;
    const crab: spent.Foe = .{
        .x = next,
        .breathless = &.{.{ .at = full[2] + 2, .seconds = 2 }},
        .pushes = &.{
            .{ .at = full[2] + 2, .by = 34, .up = 3.3, .long = 19 },
        },
        .dies = true,
    };
    for (out, 0..) |_, t| try (sparring.Scene{
        .him = him,
        .level = 2,
        .foes = &.{ crab, if (t < slap) half else foe },
        .events = &.{
            .{ .blow = .{ .at = early[0], .size = 6 } },
            .{ .blow = .{ .at = early[1], .size = 7 } },
            .{ .gust = .{ .at = early[1] + 1, .far = 14, .tall = 6 } },
            .{ .slap = .{ .at = slap } },
            .{ .blow = .{ .at = full[0], .size = 6 } },
            .{ .blow = .{ .at = full[1], .size = 6 } },
            .{ .blow = .{ .at = full[2], .size = 16, .timed = true } },
            .{ .gust = .{ .at = full[2] + 1, .far = 74, .tall = 30 } },
        },
    }).frame(out[t], t);
}
