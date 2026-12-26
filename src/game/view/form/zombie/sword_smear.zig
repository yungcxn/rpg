//! the blade's smear: the sickle its outer half went through, thin at the tail, torn from there

// the rule is sweep in agent/workfiles/art/zombie/sword.py
const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const quick = @import("engine:quick.zig");
const number = @import("../../../art/base/number.zig");
const ZombieShape = @import("../../../art/form/zombie/Shape.zig");
const sunk_sword = @import("../../../art/form/zombie/sunk_sword.zig");

const deg = std.math.pi / 180.0;
/// frames it is made of, frames it stays once the blade is through
pub const frames_most = 6;
pub const stays = 3;

/// where the blade was on a frame: its outer part, from `at` on `long` px at `angle` degrees
pub const Line = struct {
    at: [2]f64,
    angle: f64,
    long: f64,

    /// `aside`: px he has gone since that frame
    pub fn of(now: sunk_sword.Now, aside: [2]f64) Line {
        const from, const to = now.line();
        const tip = sunk_sword.reach_of(now.level, now.out)[1];
        const off = [2]f64{ to[0] - from[0], to[1] - from[1] };
        const long = @min(9 + 0.3 * tip, trig.hypot(off[0], off[1]));
        const angle = trig.atan2(off[1], off[0]);
        return .{
            .at = .{
                to[0] - trig.cos(angle) * long - aside[0],
                to[1] - trig.sin(angle) * long - aside[1],
            },
            .angle = angle / deg,
            .long = long,
        };
    }

    fn turn_to(from: Line, to: Line) f64 {
        return number.past(to.angle - from.angle + 180, 360) - 180;
    }

    // places between two frames: a bow, never a straight lane
    fn places(from: Line, to: Line) usize {
        const bow = @abs(from.turn_to(to)) * deg * to.long * 1.7;
        const lane = trig.hypot(to.at[0] - from.at[0], to.at[1] - from.at[1]) * 1.5;
        return @max(2, number.count_of(bow + lane));
    }

    fn between(from: Line, to: Line, share: f64) Line {
        return .{
            .at = .{
                number.mix(from.at[0], to.at[0], share),
                number.mix(from.at[1], to.at[1], share),
            },
            .angle = from.angle + from.turn_to(to) * share,
            .long = number.mix(from.long, to.long, share),
        };
    }
};

const Look = struct {
    into: f64,
    tones: [3]palette.Color,
    grain: u8,

    // brightest at its outer rim, dull at the tail
    fn tone(look: *const Look, out: f64, place: f64) palette.Color {
        if (out > 0.78 and place > 0.35) return look.tones[0];
        return look.tones[if (out > 0.5 and place > 0.2) 1 else 2];
    }
};
const looks = [3]Look{
    .{ .into = 0.66, .tones = .{ .snow, .sky, .orange }, .grain = 14 },
    .{ .into = 0.55, .tones = .{ .snow, .sky, .purple }, .grain = 9 },
    .{ .into = 0.42, .tones = .{ .snow, .sky, .blue }, .grain = 14 },
};

/// `lines` oldest first, `age` frames since the last of them
pub fn draw(shape: *ZombieShape, lines: []const Line, level: u2, age: u8) void {
    if (lines.len < 2) return;
    var whole: usize = 0;
    for (lines[0 .. lines.len - 1], lines[1..]) |from, to| whole += from.places(to);
    const least = 7;
    if (whole < least) return;
    const look = &looks[level - 1];
    var i: i32 = 0;
    for (lines[0 .. lines.len - 1], lines[1..]) |from, to| {
        const count = from.places(to);
        for (0..count) |nth| {
            const share = @as(f64, @floatFromInt(nth)) / @as(f64, @floatFromInt(count));
            const place = @as(f64, @floatFromInt(i + 1)) / @as(f64, @floatFromInt(whole));
            draw_place(shape, from.between(to, share), look, i, place, @floatFromInt(age));
            i += 1;
        }
    }
    shape.outline(.ink);
}

fn draw_place(
    shape: *ZombieShape,
    line: Line,
    look: *const Look,
    i: i32,
    place: f64,
    old: f64,
) void {
    const grass = 5;
    const inner = number.mix(0.99, look.into, number.power(0.8, place)) + old * 0.13;
    const steps = number.half_even(@max(1, line.long * 1.7));
    const torn = place + 0.1 - old * 0.14;
    const across = trig.cos(line.angle * deg);
    const down = trig.sin(line.angle * deg);
    const patch: i32 = @intCast(quick.split(@intCast(i), look.grain).times);
    var j = @max(0, number.half_even(inner * steps));
    while (j <= steps) : (j += 1) {
        const out = j / steps;
        const z = (out - inner) / @max(0.04, 1 - inner);
        const row: i32 = @intFromFloat(number.half_even(out * line.long * 0.8) * 3);
        if (number.soft_noise(row, patch, 4) > 0.2 + torn * 1.25) continue;
        const half: i32 = @intFromFloat(@floor(j / 2));
        if (z < 0.5 and number.soft_noise(@divFloor(i, 5), half, 9) > 0.35 + torn) continue;
        const y = line.at[1] + down * out * line.long;
        if (number.half_even(y) > grass) continue;
        shape.put_at(line.at[0] + across * out * line.long, y, look.tone(z, place));
    }
}

test "smear: a turned blade leaves a sickle, one that stands leaves nothing, an old one is less" {
    const t = std.testing;
    const at = [2]f64{ 0, -10 };
    const still = [2]Line{
        .{ .at = at, .angle = 5, .long = 16 },
        .{ .at = at, .angle = 5, .long = 16 },
    };
    const swung = [3]Line{
        .{ .at = at, .angle = 30, .long = 16 },
        .{ .at = at, .angle = 0, .long = 16 },
        .{ .at = at, .angle = -30, .long = 16 },
    };
    var shape: ZombieShape = undefined;
    var counts: [3]usize = @splat(0);
    for (&counts, [_][]const Line{ &still, &swung, &swung }, [_]u8{ 0, 0, 3 }) |*n, lines, age| {
        shape.clear();
        draw(&shape, lines, 2, age);
        var each = shape.drawn();
        while (each.next()) |_| n.* += 1;
    }
    try t.expectEqual(0, counts[0]);
    try t.expect(counts[1] > 40);
    try t.expect(counts[2] < counts[1]);
}
