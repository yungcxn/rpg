//! the normal map pngs' format: a normal's x, y, z in -1..1 as r, g, b in 0..255

const std = @import("std");

pub fn encode(v: [3]f32) [3]u8 {
    var rgb: [3]u8 = undefined;
    for (&rgb, v) |*channel, c| channel.* = @intFromFloat(@round((c + 1) / 2 * 255));
    return rgb;
}

pub fn decode(rgb: [3]u8) [3]f32 {
    var v: [3]f32 = undefined;
    for (&v, rgb) |*c, b| c.* = @as(f32, @floatFromInt(b)) / 127.5 - 1;
    return v;
}

test "a normal survives the round trip to the px step" {
    for ([_][3]f32{ .{ 0, 0, 1 }, .{ -1, 0, 0 }, .{ 0.6, -0.8, 0 } }) |v| {
        const back = decode(encode(v));
        for (back, v) |b, c| try std.testing.expectApproxEqAbs(c, b, 1.0 / 127.5);
    }
    try std.testing.expectEqual([3]u8{ 128, 255, 128 }, encode(.{ 0, 1, 0 }));
}
