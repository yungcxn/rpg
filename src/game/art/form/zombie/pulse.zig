//! what lives in the old gate: the line on its glass, its two lamps, the rust off its bars

const std = @import("std");
const palette = @import("palette");
const cyborg_ink = @import("../cyborg/ink.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const noise = cyborg_ink.noise;

/// px the glass' middle is over its foot, and how far its light goes from there
pub const glass_up = 42;
const glass_wide = 8;
const glass_round = 8.6;
// the lamps' middles
const lamps = [2]i32{ -22, 21 };
const lamp_up = 41;

/// beats one sees at a time
pub const beats_most = 4;
/// ticks the last of a beat needs to leave the glass
pub const beat_ticks = 36;

/// one beat as a heart draws itself: px down, a px on after the other
const drawn = [_]i32{ 0, -1, -1, 1, -6, -7, 5, 3, 0, -2, -2, -1 };

pub const Lamp = enum { dark, no, yes };
pub const Look = struct {
    /// the line runs: somebody is near
    lit: bool = false,
    /// it has refused him
    hot: bool = false,
    lamp: Lamp = .dark,
    /// ticks since each beat
    beats: [beats_most]u8 = @splat(beat_ticks),
    /// ticks the bars have risen
    rises: ?u16 = null,
};

pub fn draw(pen: anytype, foot: [2]f64, look: *const Look) void {
    if (look.lit) line(pen, foot, look);
    const bulb: [2]Color = switch (look.lamp) {
        .dark => return if (look.rises) |ticks| rust(pen, foot, ticks),
        .no => .{ .red, .peach },
        .yes => .{ .lime, .snow },
    };
    for (lamps) |middle| {
        for (0..3) |i| for (0..3) |j| {
            const x = middle + @as(i32, @intCast(i)) - 1;
            const up = lamp_up + 1 - @as(i32, @intCast(j));
            const shines = i == 0 and j == 0;
            pen.put(foot[0] + float(x), foot[1] - float(up), bulb[@intFromBool(shines)]);
        };
    }
    if (look.rises) |ticks| rust(pen, foot, ticks);
}

fn line(pen: anytype, foot: [2]f64, look: *const Look) void {
    const color: Color = if (look.hot) .red else .lime;
    var x: i32 = -glass_wide;
    while (x <= glass_wide) : (x += 1) {
        const here = height(look, x);
        const next = if (x < glass_wide) height(look, x + 1) else here;
        var y = @min(here, next);
        while (y <= @max(here, next)) : (y += 1) {
            if (float(x * x + y * y) >= glass_round * glass_round) continue;
            pen.put(foot[0] + float(x), foot[1] - glass_up + float(y), color);
        }
    }
}

// a beat runs over the glass from its left side, 8 px in 10 ticks
fn height(look: *const Look, x: i32) i32 {
    for (look.beats) |age| {
        const head: i32 = @divFloor(@as(i32, age) * 4 + 2, 5);
        const at = head - (x + glass_wide);
        if (at < 0 or at >= drawn.len) continue;
        if (drawn[@intCast(at)] != 0) return drawn[@intCast(at)];
    }
    return 0;
}

const flakes_most = 16;
/// ticks the last flake lies after the bars began to rise
pub const rust_ticks = 64;

// flakes off the bars as they go up, straight down
fn rust(pen: anytype, foot: [2]f64, ticks: u16) void {
    for (0..flakes_most) |nth| {
        const starts = 30 * noise(nth, 11);
        const age = float(ticks) - starts;
        if (age < 0 or age > 30) continue;
        const from = 30 + 5 * noise(nth, 12);
        const up = @max(0, from - 0.06 * age * age);
        const x = @round(-16 + 32 * noise(nth, 13));
        pen.put(foot[0] + x, foot[1] + 1 - @round(up), if (nth % 3 == 0) .wine else .rust);
    }
}

const Tally = struct {
    colors: std.EnumSet(Color) = .empty,
    above: usize = 0,

    pub fn put(tally: *Tally, x: f64, y: f64, color: Color) void {
        tally.colors.insert(color);
        // off the flat line, on the glass
        if (@abs(x) <= glass_wide and @abs(y + glass_up) > 0 and y < -32) tally.above += 1;
    }
};

test "a heart jumps on the glass and leaves it, without one its line is flat, for nobody dark" {
    const t = std.testing;
    var seen: usize = 0;
    for (0..beat_ticks + 1) |age| {
        var beats: [beats_most]u8 = @splat(beat_ticks);
        beats[0] = @intCast(age);
        var tally: Tally = .{};
        draw(&tally, .{ 0, 0 }, &.{ .lit = true, .beats = beats });
        seen = @max(seen, tally.above);
        if (age == beat_ticks) try t.expectEqual(0, tally.above);
    }
    try t.expect(seen > 12);
    var flat: Tally = .{};
    draw(&flat, .{ 0, 0 }, &.{ .lit = true, .lamp = .no });
    try t.expect(flat.above == 0 and flat.colors.contains(.lime) and flat.colors.contains(.red));
    var dark: Tally = .{};
    draw(&dark, .{ 0, 0 }, &.{});
    try t.expectEqual(0, dark.colors.count());
}
