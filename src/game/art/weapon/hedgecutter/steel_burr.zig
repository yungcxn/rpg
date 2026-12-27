//! the burr a bright blow throws: a steel hook on a wire; and the glint off a whetted edge

// ported from agent/workfiles/art/weapons/hedgecutter.py burr and twinkle, a frame is two ticks
const std = @import("std");
const trig = @import("engine:trig.zig");
const Color = @import("palette").Color;

/// the barb ahead of `at` along x, its shank behind it
pub fn hook(pen: anytype, at: [2]f64) void {
    for (0..22) |i| {
        const step: f64 = @floatFromInt(i);
        const shank = i < 14;
        const turn = (step - 13) * 0.42;
        const along = if (shank) step * 0.6 - 8 else 0.4 + trig.sin(turn) * 4;
        const across = if (shank) 0 else 4 * (trig.cos(turn) - 1);
        const x = at[0] + @round(along);
        const y = at[1] + @round(across);
        pen.put(x, y, .snow);
        pen.put(x, y + 1, if (shank) .blue else .sky);
    }
}

/// from the bright line's middle to the hook, slack or taut
pub fn wire(pen: anytype, from: [2]f64, to: [2]f64, sag: f64, frame: u32) void {
    const long: usize = @intFromFloat(@ceil(trig.hypot(to[0] - from[0], to[1] - from[1])));
    for (0..long) |i| {
        const step: f64 = @floatFromInt(i);
        const share = step / @as(f64, @floatFromInt(long));
        const sings = 1 + 0.4 * trig.sin(@as(f64, @floatFromInt(frame)) + step * 0.5);
        const down = sag * trig.sin(std.math.pi * share) * sings;
        const color: Color = if (i % 4 == 0) .snow else .sky;
        pen.put(
            std.math.lerp(from[0], to[0], share),
            std.math.lerp(from[1], to[1], share) + down,
            color,
        );
    }
}

/// one slanting sliver of light, `size` px bigger
pub fn glint(pen: anytype, at: [2]f64, size: i32, frame: u32) void {
    const long = ([4]i32{ 2, 4, 3, 1 })[@min(frame, 3)] + size;
    var i = -long;
    while (i <= long) : (i += 1) {
        const middle = @abs(i) * 5 < long * 3;
        const up = @divFloor(-i, 2) - @as(i32, @intCast(frame));
        const color: Color = if (middle) .snow else .sky;
        pen.put(at[0] + @as(f64, @floatFromInt(i)), at[1] + @as(f64, @floatFromInt(up)), color);
    }
}
