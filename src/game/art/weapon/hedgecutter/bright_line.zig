//! the whetted edge's cut: one dead straight line, sharp at its far end, and the same line falling

// ported from agent/workfiles/art/weapons/hedgecutter.py ray and plumb; a frame is two ticks
const quick = @import("engine:quick.zig");
const Color = @import("palette").Color;

pub const Ray = struct {
    level: u2,
    /// px from him it starts and ends
    from: f64,
    to: f64,
    thick: f64,
    /// it runs back to him
    reversed: bool = false,
    /// its lit side is the other one
    flipped: bool = false,
};

const ray_holds = 4;

/// out of the blade's heel along x from `at`
pub fn ray(pen: anytype, at: [2]f64, cut: Ray, frame: u32) void {
    const film: f64 = @floatFromInt(frame);
    const gone = quick.pow_wide(@max(0, (film - 1 - ray_holds) / 4), 1.3);
    const come: f64 = if (frame == 0) 0.55 else 1;
    const long: usize = @intFromFloat(@max(1, cut.to - cut.from));
    const cool: Color, const deep: Color = if (cut.level == 0) .{ .sand, .orange } else .{
        .sky,
        .blue,
    };
    const side: f64 = if (cut.flipped) -1 else 1;
    for (0..long + 1) |i| {
        const step: f64 = @floatFromInt(i);
        const share = step / @as(f64, @floatFromInt(long));
        const run = if (cut.reversed) 1 - share else share;
        if (run < gone or run > come) continue;
        const thin: f64 = if (share < 0.93) 0.6 else 0.3;
        const body = if (share > 0.06 and share < 0.7) 1 else thin;
        const swell: f64 = if (frame < 2) 1.4 else 1;
        const thick: i32 = @max(1, @as(i32, @intFromFloat(@round(cut.thick * body * swell))));
        const x = at[0] + cut.from + step;
        var across = 1 - thick;
        const last: i32 = if (thick > 1 or share < 0.9) 1 else 0;
        while (across <= last) : (across += 1) {
            const white = if (thick > 2) across <= -1 else across <= 0;
            const shade = if (across < 1) cool else deep;
            const color = if (white) .snow else shade;
            pen.put(x, at[1] + side * @as(f64, @floatFromInt(across)), color);
        }
        const toothed = cut.level == 2 and i % 7 < 2 and share > 0.06 and share < 0.9;
        if (!toothed) continue;
        const tooth: f64 = @floatFromInt(thick);
        pen.put(x, at[1] - side * tooth, .snow);
        if (i % 7 == 0) pen.put(x, at[1] - side * (tooth + 1), .snow);
    }
}

/// px it is tall
pub const plumb_long = [3]u32{ 34, 42, 50 };
const plumb_thick = [3]f64{ 2, 3, 4 };

/// falling onto `foot`, `long` px tall, leaning back `lean` px a px up
pub fn plumb(pen: anytype, foot: [2]f64, level: u2, long: u32, lean: f64, frame: u32) void {
    const from: f64 = if (frame == 0) 0.35 else 0;
    const until: f64 = if (frame < 3) 1 else 1 - (@as(f64, @floatFromInt(frame)) - 2) / 4;
    for (0..long) |i| {
        const up: f64 = @floatFromInt(i);
        const share = up / @as(f64, @floatFromInt(long));
        if (share < from or share > until) continue;
        const thin: f64 = if (share < 0.9) 0.6 else 0.3;
        const body = if (share < 0.55) 1 else thin;
        const thick: usize = @max(1, @as(usize, @intFromFloat(@round(plumb_thick[level] * body))));
        const x = foot[0] - @round(up * lean);
        for (0..thick) |j| pen.put(x + @as(f64, @floatFromInt(j)), foot[1] - up, .snow);
        const cool: Color = if (level == 0) .sand else .sky;
        pen.put(x + @as(f64, @floatFromInt(thick)), foot[1] - up, cool);
        if (level == 2 and i % 6 < 2) pen.put(x - 1, foot[1] - up, .snow);
    }
}
