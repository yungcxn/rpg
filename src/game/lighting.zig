// time of day and the light it casts: ambient color keyframes over 24 hours, light sources.
const std = @import("std");
const art = @import("art.zig");

// a whole day lasts 6 minutes of play at 60 ticks per second
pub const ticks_per_hour = 900;
pub const ticks_per_day = 24 * ticks_per_hour;
pub const start_hour = 8;

const Key = struct { hour: f32, rgb: [3]f32 };

// ambient light through the day, linear between keys, wraps at midnight
const keys = [_]Key{
    .{ .hour = 0, .rgb = .{ 0.22, 0.25, 0.45 } },
    .{ .hour = 5, .rgb = .{ 0.25, 0.27, 0.45 } },
    .{ .hour = 6.5, .rgb = .{ 0.85, 0.62, 0.55 } },
    .{ .hour = 8, .rgb = .{ 1, 1, 1 } },
    .{ .hour = 17, .rgb = .{ 1, 1, 1 } },
    .{ .hour = 19, .rgb = .{ 1, 0.66, 0.5 } },
    .{ .hour = 20.5, .rgb = .{ 0.3, 0.3, 0.5 } },
    .{ .hour = 24, .rgb = .{ 0.22, 0.25, 0.45 } },
};

pub fn hour_of(day_tick: u32) f32 {
    return @as(f32, @floatFromInt(day_tick % ticks_per_day)) / ticks_per_hour;
}

pub fn ambient(hour: f32) [3]f32 {
    const h = @mod(hour, 24);
    for (keys[1..], 1..) |next, i| {
        if (h <= next.hour) {
            const prev = keys[i - 1];
            const t = (h - prev.hour) / (next.hour - prev.hour);
            var out: [3]f32 = undefined;
            for (&out, prev.rgb, next.rgb) |*o, a, b| o.* = a + (b - a) * t;
            return out;
        }
    }
    return keys[0].rgb;
}

pub const lantern = struct {
    pub const radius = 72;
    pub const color = 0xffcc88;
};

pub const sunflower_glow = struct {
    pub const radius = 22;
    pub const color = 0x806820;
};

test "ambient keyframes" {
    const t = std.testing;
    try t.expectEqual([3]f32{ 1, 1, 1 }, ambient(12));
    try t.expectEqual(keys[0].rgb, ambient(0));
    try t.expectEqual(ambient(0), ambient(24));
    const dusk = ambient(18);
    try t.expect(dusk[0] == 1 and dusk[2] < 1 and dusk[2] > 0.5);
    // continuous across every key
    for (keys[1 .. keys.len - 1]) |k| {
        const before = ambient(k.hour - 0.001);
        const after = ambient(k.hour + 0.001);
        for (before, after) |a, b| try t.expect(@abs(a - b) < 0.01);
    }
}

test "clock" {
    try std.testing.expectEqual(@as(f32, 0), hour_of(0));
    try std.testing.expectEqual(@as(f32, 1.5), hour_of(ticks_per_hour * 3 / 2));
    try std.testing.expectEqual(@as(f32, 0), hour_of(ticks_per_day));
}
