//! set b: the open hand draws the breath out; the fist it lights is spent on another foe

const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const breath_gale = @import("gale.zig");
const moves = @import("moves.zig");
const puncher = @import("puncher.zig");
const sparring = @import("sparring.zig");
const spent = @import("spent.zig");

const Step = puncher.Step;

const Draw = fn (kit.Cast, []Canvas) anyerror!void;

/// the palm on its chest, `pull` frames of breath, and the fist shuts on it
fn drawn(comptime light: usize, comptime pull: usize, comptime held: usize) [6]Step {
    const haul: Step = .{
        .stance = .haul,
        .hold = pull / 2,
        .go = -13,
        .open = 0.3,
        .curve = .cubic,
        .palm = true,
        .held = 1,
    };
    var deep = haul;
    deep.stance = .haul_deep;
    deep.go = -10;
    deep.hold = pull - pull / 2;
    deep.held = held;
    return .{
        .{ .stance = .cock, .hold = 4, .go = -2, .open = 1.2 },
        .{ .stance = .dive, .hold = 3, .go = 14, .open = 1.2 },
        .{ .stance = .reach, .hold = 4, .go = 4, .open = 0.3, .palm = true },
        haul,
        deep,
        .{ .stance = .full, .hold = 5, .go = -2, .light = light, .held = held, .curve = .cubic },
    };
}

fn carried(comptime light: usize, comptime long: usize) [2]Step {
    return .{
        .{ .stance = .carry, .hold = long, .go = 20, .light = light, .held = 1, .open = 0.4 },
        moves.stored(light),
    };
}

fn plan(comptime level: usize) []const Step {
    const light = moves.stage(level);
    return &([_]Step{.{ .stance = .idle, .hold = 8 }} ++ moves.waiting(0, 4, 3) ++
        drawn(light, ([_]usize{ 10, 12, 12 })[level - 1], level) ++
        carried(light, ([_]usize{ 18, 21, 20 })[level - 1]) ++
        [_]Step{.{ .stance = .idle, .hold = 90 }});
}

fn scene(comptime level: usize) Draw {
    return struct {
        fn draw(cast: kit.Cast, out: []Canvas) !void {
            var steps = comptime plan(level)[0..plan(level).len].*;
            const start: f64 = ([_]f64{ 20, 8, 8 })[level - 1];
            var him: puncher.Him = .init(cast, start, breath_gale.accent(level), &steps);
            const hit = him.when(.reach, 0);
            const pull = him.when(.haul, 0);
            const shut = him.when(.full, 0);
            const big = level == 2;
            const x = him.hand(hit)[0] + @as(f64, if (big) 10 else 14);
            // the one he spends it on
            const other = x + ([_]f64{ 56, 54, 52 })[level - 1];
            him.meet(&steps, 0, other);
            const ram = him.struck_at(0, 0);
            var near: [12]spent.Push = undefined;
            var far: [12]spent.Push = undefined;
            const drained: spent.Foe = .{
                .x = x,
                .big = big,
                .from = .{ .x = x + 40, .start = 0, .long = 18 },
                .winds = &.{.{ .at = hit - 14, .until = hit }},
                .folds = &.{.{ .at = hit, .until = pull }},
                .breathless = &.{.{ .at = pull, .seconds = level }},
                .fails = if (level == 1) null else shut + 20,
                .pushes = &.{.{ .at = hit, .by = 2 }},
                .aside = .{
                    .at = shut,
                    .up = if (big) 9 else 11,
                    .by = if (level == 3) -20 else -8,
                },
            };
            const struck: spent.Foe = .{
                .x = other,
                .from = .{ .x = other + 60, .start = 12, .long = 34 },
                .winds = &.{.{ .at = ram - 13, .until = ram }},
                .pushes = moves.row(him, 0, .{ .by = 20, .up = 2.8 }, &.{}, &near),
                .dies = true,
            };
            const behind: spent.Foe = if (level == 3) .{
                .x = x + 27,
                .from = .{ .x = x + 71, .start = 0, .long = 22 },
                .winds = &.{.{ .at = hit - 12, .until = pull + 2 }},
                .breathless = &.{.{ .at = pull + 2, .seconds = 3 }},
                .fails = shut + 26,
                .aside = .{ .at = shut + 2, .up = 11, .by = -22 },
            } else .{
                .x = other + 26,
                .from = .{ .x = other + 90, .start = 18, .long = 36 },
                .pushes = moves.row(him, 0, .{ .late = 2, .by = 12, .up = 2.6 }, &.{}, &far),
                .dies = true,
            };
            const events = [_]sparring.Event{
                .{ .blow = .{ .at = hit, .size = 7, .timed = true } },
                .{ .stream = .{
                    .at = pull,
                    .until = shut,
                    .foe = 2,
                    .n = if (level == 1) 1 else 2,
                    .arch = 5,
                } },
                .{ .stream = .{ .at = pull + 3, .until = shut, .foe = 0, .n = 1, .arch = 34 } },
            };
            var foes = [_]spent.Foe{ behind, struck, drained };
            if (level == 1) foes[0] = drained;
            try (sparring.Scene{
                .him = him,
                .level = level,
                .foes = &foes,
                .events = events[0..if (level == 3) 3 else 2],
            }).play(out);
        }
    }.draw;
}

pub const one = scene(1);
pub const two = scene(2);
pub const three = scene(3);

/// the same foe twice: a short breath lights brass and only shoves it; a full one lights orange,
/// and that is worth another foe
pub fn timing(cast: kit.Cast, out: []Canvas) !void {
    var steps = [_]Step{.{ .stance = .idle, .hold = 2 }} ++ drawn(1, 6, 1)[1..].* ++ [_]Step{
        moves.stored(1),
        .{ .stance = .recoil, .hold = 6, .go = -12, .struck = true, .curve = .cubic },
    } ++ moves.waiting(0, 1, 4) ++ drawn(3, 10, 2) ++ carried(3, 9) ++ [_]Step{
        .{ .stance = .idle, .hold = 60 },
    };
    steps[6].hold -= 3;
    var him: puncher.Him = .init(cast, 24, breath_gale.accent(2), &steps);
    const early = him.when(.reach, 0);
    const pull = him.when(.haul, 0);
    const shut = him.when(.full, 0);
    const slap = him.when(.recoil, 0);
    const timed = him.when(.reach, 1);
    const pull_again = him.when(.haul, 1);
    const shut_again = him.when(.full, 1);
    const x = him.hand(early)[0] + 10;
    const pushed = him.hand(timed)[0] + 10 - x;
    const other = x + pushed + 50;
    him.meet(&steps, 1, other);
    const ram = him.struck_at(1, 0);
    var hits: [12]spent.Push = undefined;
    const foe: spent.Foe = .{
        .x = x,
        .big = true,
        .winds = &.{
            .{ .at = slap - 5, .until = slap - 2 },
            .{ .at = timed - 10, .until = timed },
        },
        .strikes = &.{slap},
        .folds = &.{.{ .at = timed, .until = pull_again }},
        .breathless = &.{
            .{ .at = pull, .seconds = 1 },
            .{ .at = pull_again, .seconds = 2 },
        },
        .fails = shut_again + 16,
        .pushes = &.{
            .{ .at = early, .by = 1 },
            .{ .at = him.struck_at(0, 0), .by = 1 },
            .{ .at = him.struck_at(0, 1), .by = pushed - 3, .long = 9 },
            .{ .at = timed, .by = 1 },
        },
        .aside = .{ .at = shut_again, .up = 9, .by = -8 },
    };
    const struck: spent.Foe = .{
        .x = other,
        .from = .{ .x = other + 60, .start = 30, .long = 46 },
        .winds = &.{.{ .at = ram - 13, .until = ram }},
        .pushes = moves.row(him, 1, .{ .by = 24, .up = 2 }, &.{}, &hits),
        .dies = true,
    };
    try (sparring.Scene{ .him = him, .level = 2, .foes = &.{ struck, foe }, .events = &.{
        .{ .blow = .{ .at = early, .size = 6 } },
        .{ .stream = .{ .at = pull, .until = shut, .foe = 1, .n = 1, .arch = 3 } },
        .{ .slap = .{ .at = slap } },
        .{ .blow = .{ .at = timed, .size = 8, .timed = true } },
        .{ .stream = .{ .at = pull_again, .until = shut_again, .foe = 1, .n = 2, .arch = 5 } },
    } }).play(out);
}
