//! one stretch of a weapon's move: his body's frame, the hand, the weapon turned to an angle

const std = @import("std");
const SheetStrip = @import("engine:sheet/Strip.zig");
const hands = @import("hands.zig");

const Beat = @This();

arc: SheetStrip.Arc,
frame: u8,
ticks: u8,
/// the weapon's angle at its end, 0 ahead of him, 90 down as he faces right; null: as it was
degrees: ?f64 = null,
how: Ease = .out,
/// px he goes ahead over it
ahead: f64 = 0,
/// px the hand is off the body's own
hand: [2]f64 = .{ 0, 0 },
/// px his feet are off the ground at its end
lift: f64 = 0,
/// the edge looks the other way round
turned: bool = false,
/// how much of the edge is whetted at its end, null: as the blade is
bright: ?f64 = null,
/// its blade strikes; again: whom it struck before in the move it strikes once more
out: bool = false,
again: bool = false,

/// the clips' step: a film frame is 2 ticks, the weapon turns in them
pub const film_ticks = 2;

pub const Ease = enum {
    line,
    out,
    into,
    both,

    fn at(how: Ease, share: f64) f64 {
        const rest = 1 - share;
        return switch (how) {
            .line => share,
            .out => 1 - rest * rest * rest,
            .into => share * share * share,
            .both => share * share * (3 - 2 * share),
        };
    }
};

/// a whole move: the angle the weapon comes from, its beats
pub const Move = struct {
    from: f64,
    beats: []const Beat,

    pub fn ticks(move: Move) u16 {
        var sum: u16 = 0;
        for (move.beats) |beat| sum += beat.ticks;
        return sum;
    }

    /// the ticks before its blade strikes, and those it strikes for
    pub fn strikes(move: Move) struct { from: u16, ticks: u16 } {
        var from: u16 = 0;
        var end: u16 = 0;
        var gone: u16 = 0;
        for (move.beats) |beat| {
            if (beat.out and end == 0) from = gone;
            gone += beat.ticks;
            if (beat.out) end = gone;
        }
        return .{ .from = from, .ticks = end - from };
    }

    /// the tick it strikes once more on, null: it strikes once
    pub fn again(move: Move) ?u16 {
        var at_tick: u16 = 0;
        for (move.beats) |beat| {
            if (beat.again) return at_tick;
            at_tick += beat.ticks;
        }
        return null;
    }

    /// the move at one of its ticks, past its end as its last beat leaves it
    pub fn at(move: Move, tick: u32) Now {
        var before = move.from;
        var up: f64 = 0;
        var left = tick;
        const last = move.beats.len - 1;
        for (move.beats, 0..) |*beat, i| {
            if (left >= beat.ticks and i < last) {
                left -= beat.ticks;
                before = beat.degrees orelse before;
                up = beat.lift;
                continue;
            }
            const film = left / film_ticks * film_ticks + film_ticks;
            const share = beat.how.at(share_of(film, beat.ticks));
            const degrees = beat.degrees orelse before;
            return .{
                .beat = beat,
                .degrees = before + (degrees - before) * share,
                .lift = up + (beat.lift - up) * share,
                .share = share,
            };
        }
        unreachable;
    }

    /// px he goes ahead in one of its ticks
    pub fn step(move: Move, tick: u32) f64 {
        var left = tick;
        for (move.beats) |*beat| {
            if (left >= beat.ticks) {
                left -= beat.ticks;
                continue;
            }
            if (beat.ahead == 0) return 0;
            const here = beat.how.at(share_of(left, beat.ticks));
            return beat.ahead * (beat.how.at(share_of(left + 1, beat.ticks)) - here);
        }
        return 0;
    }
};

pub const Now = struct {
    beat: *const Beat,
    degrees: f64,
    lift: f64,
    share: f64,

    /// the hand from between his feet, as he faces right; `coat` px his coat moves it out
    pub fn hand(now: Now, dir: SheetStrip.Dir, coat: [2]f64) [2]f64 {
        const own = hands.at(now.beat.arc, dir, now.beat.frame) orelse resting(dir);
        return .{
            @as(f64, @floatFromInt(own[0])) + now.beat.hand[0] + coat[0],
            @as(f64, @floatFromInt(own[1])) + now.beat.hand[1] + coat[1],
        };
    }
};

fn resting(dir: SheetStrip.Dir) [2]i8 {
    return switch (dir) {
        .right, .left => .{ 6, -7 },
        .down, .up => .{ -7, -7 },
    };
}

fn share_of(tick: u32, ticks: u32) f64 {
    return @min(1, @as(f64, @floatFromInt(tick)) / @as(f64, @floatFromInt(ticks)));
}

/// degrees on the screen of a weapon at `degrees` as he faces right
pub fn faced(dir: SheetStrip.Dir, degrees: f64) f64 {
    return switch (dir) {
        .right, .left => degrees,
        .down => degrees + 90,
        .up => degrees - 90,
    };
}

test "a move's beats turn the weapon from one angle to the next and carry him the whole way" {
    const t = std.testing;
    const move: Move = .{ .from = 60, .beats = &.{
        .{ .arc = .swing, .frame = 0, .ticks = 6, .degrees = -125, .how = .both },
        .{ .arc = .swing, .frame = 1, .ticks = 4, .degrees = -8, .ahead = 6, .out = true },
        .{ .arc = .swing, .frame = 2, .ticks = 8, .lift = 10 },
    } };
    try t.expectEqual(18, move.ticks());
    try t.expectEqual(6, move.strikes().from);
    try t.expectEqual(4, move.strikes().ticks);
    try t.expectEqual(-125, move.at(5).degrees);
    try t.expectEqual(-8, move.at(9).degrees);
    try t.expectEqual(-8, move.at(40).degrees);
    try t.expectEqual(2, move.at(40).beat.frame);
    try t.expectEqual(0, move.at(9).lift);
    try t.expectEqual(10, move.at(40).lift);
    var gone: f64 = 0;
    for (0..30) |tick| gone += move.step(@intCast(tick));
    try t.expectApproxEqAbs(6, gone, 1e-9);
}
