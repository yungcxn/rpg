//! the turf torn open where a dead man climbs out: a black hole with a ragged lip

const number = @import("../../../base/number.zig");
const trig = @import("engine:trig.zig");
const Color = @import("palette").Color;

const wide = 9;
const deep = 3.3;
const least = 0.08;

/// `open` 0 to 1 how wide it stands
pub fn draw(pen: anytype, at: [2]f64, open: f64) void {
    if (open < least) return;
    var y: i32 = -5;
    while (y <= 5) : (y += 1) {
        var x: i32 = -wide - 4;
        while (x <= wide + 4) : (x += 1) {
            const across: f64 = @floatFromInt(x);
            const down: f64 = @floatFromInt(y);
            const round = trig.hypot(across / (wide * open + 0.1), down / (deep * open + 0.1));
            const torn = number.soft_noise(x + @as(i32, @intFromFloat(at[0])), y * 2, 3);
            const far = round + (torn - 0.5) * 0.45;
            if (far >= 1.2) continue;
            const lip: Color = if (y < 0 or far < 0.85) .wine else .rust;
            const color: Color = if (far < 0.62) .ink else lip;
            pen.put(at[0] + across, at[1] + down, color);
        }
    }
}

test "a shut one draws nothing, an open one is widest across" {
    const Tally = struct {
        x: [2]f64 = .{ 0, 0 },
        y: [2]f64 = .{ 0, 0 },

        pub fn put(tally: *@This(), x: f64, y: f64, _: Color) void {
            tally.x = .{ @min(tally.x[0], x), @max(tally.x[1], x) };
            tally.y = .{ @min(tally.y[0], y), @max(tally.y[1], y) };
        }
    };
    const t = @import("std").testing;
    var tally: Tally = .{};
    draw(&tally, .{ 0, 0 }, 0);
    try t.expectEqual(Tally{}, tally);
    draw(&tally, .{ 0, 0 }, 1);
    try t.expect(tally.x[1] - tally.x[0] > 2 * (tally.y[1] - tally.y[0]));
}
