// the normal palette: every art pixel's normal is one of 17 directions, like colors come from
// the 16 color palette. 0 is flat (facing the viewer), 1..8 tilt gently, 9..16 steeply,
// toward right, down-right, down, down-left, left, up-left, up, up-right (y points down).
// shared by the sheet build tool (quantizing) and the light shader (decoding).
const std = @import("std");

pub const count = 17;
pub const flat = 0;
const directions = 8;
const gentle_tilt = std.math.pi / 6.0;
const steep_tilt = std.math.pi / 3.0;

// x right, y down, z toward the viewer, unit length
pub fn vector(i: u32) [3]f32 {
    if (i == flat or i >= count) return .{ 0, 0, 1 };
    const dir: f32 = @floatFromInt((i - 1) % directions);
    const tilt: f32 = if (i > directions) steep_tilt else gentle_tilt;
    const a = dir * std.math.pi / 4.0;
    const s = @sin(tilt);
    return .{ @cos(a) * s, @sin(a) * s, @cos(tilt) };
}

// nearest palette normal for an outward direction in the image plane and a steepness
pub fn index(dx: f32, dy: f32, steep: bool) u32 {
    if (dx == 0 and dy == 0) return flat;
    const turns = std.math.atan2(dy, dx) / (std.math.pi / 4.0);
    const dir: u32 = @intCast(@mod(@as(i32, @intFromFloat(@round(turns))), directions));
    const steep_offset: u32 = if (steep) directions else 0;
    return 1 + dir + steep_offset;
}

// nearest palette normal to any unit vector (for painted normal maps)
pub fn nearest(v: [3]f32) u32 {
    var best: u32 = flat;
    var best_dot: f32 = -2;
    for (0..count) |i| {
        const n = vector(@intCast(i));
        const d = n[0] * v[0] + n[1] * v[1] + n[2] * v[2];
        if (d > best_dot) {
            best_dot = d;
            best = @intCast(i);
        }
    }
    return best;
}

test "palette normals" {
    const t = std.testing;
    try t.expectEqual([3]f32{ 0, 0, 1 }, vector(flat));
    const right = vector(index(1, 0, false));
    try t.expect(right[0] > 0.4 and @abs(right[1]) < 1e-6 and right[2] > 0.8);
    const up_steep = vector(index(0, -1, true));
    try t.expect(up_steep[1] < -0.8 and up_steep[2] > 0.4);
    for (0..count) |i| {
        const v = vector(@intCast(i));
        try t.expectApproxEqAbs(@as(f32, 1), v[0] * v[0] + v[1] * v[1] + v[2] * v[2], 1e-5);
        try t.expectEqual(@as(u32, @intCast(i)), nearest(v));
    }
}
