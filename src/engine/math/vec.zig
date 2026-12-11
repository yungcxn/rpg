//! 2d float vectors (positions, offsets, velocities) and their math, plus a tick hash
// [2]f32 and Vec2 coerce into each other, so a caller passes either

const std = @import("std");

pub const Vec2 = @Vector(2, f32);
/// x, y, width, height
pub const Box = [4]f32;

pub const min_len = 0.001;

pub fn dot(a: Vec2, b: Vec2) f32 {
    return @reduce(.Add, a * b);
}

pub fn len2(v: Vec2) f32 {
    return dot(v, v);
}

pub fn len(v: Vec2) f32 {
    return @sqrt(len2(v));
}

pub fn dist2(a: Vec2, b: Vec2) f32 {
    return len2(a - b);
}

pub fn distance(a: Vec2, b: Vec2) f32 {
    return len(a - b);
}

/// a and b closer than r
pub fn near(a: Vec2, b: Vec2, r: f32) bool {
    return dist2(a, b) < r * r;
}

pub fn scale(v: Vec2, k: f32) Vec2 {
    return v * @as(Vec2, @splat(k));
}

pub fn lerp(a: Vec2, b: Vec2, t: f32) Vec2 {
    return a + scale(b - a, t);
}

/// from moved toward to by at most `most`
pub fn toward(from: Vec2, to: Vec2, most: f32) Vec2 {
    const d = distance(from, to);
    if (d <= most) return to;
    return from + scale(to - from, most) / @as(Vec2, @splat(d));
}

/// v at length 1; straight down when it is too short to have a direction
pub fn unit(v: Vec2) Vec2 {
    const l = len(v);
    if (l < min_len) return .{ 0, 1 };
    return v / @as(Vec2, @splat(l));
}

/// v at length 1; `none` when v is zero
pub fn unit_or(v: Vec2, none: Vec2) Vec2 {
    const l = len(v);
    return if (l == 0) none else v / @as(Vec2, @splat(l));
}

pub fn middle(b: Box) Vec2 {
    return .{ b[0] + b[2] / 2, b[1] + b[3] / 2 };
}

pub fn overlaps(a: Box, b: Box) bool {
    return a[0] < b[0] + b[2] and a[0] + a[2] > b[0] and a[1] < b[1] + b[3] and a[1] + a[3] > b[1];
}

pub fn mix(v0: u32, salt: u32) u32 {
    var v = v0 *% 0x9E3779B1 +% salt *% 0x85EBCA77;
    v = (v ^ v >> 15) *% 0x2C1B3C6D;
    return v ^ v >> 12;
}

test "vec: the vector forms give the scalar forms' exact floats" {
    const a: Vec2 = .{ 3.25, -7.5 };
    const b: Vec2 = .{ -1.125, 2.75 };
    const dx = a[0] - b[0];
    const dy = a[1] - b[1];
    try std.testing.expectEqual(@sqrt(dx * dx + dy * dy), distance(a, b));
    try std.testing.expectEqual(dx * dx + dy * dy, dist2(a, b));
    const t = 0.3;
    try std.testing.expectEqual(a[0] + (b[0] - a[0]) * t, lerp(a, b, t)[0]);
    const d = distance(a, b);
    try std.testing.expectEqual(a[0] + (b[0] - a[0]) * 2 / d, toward(a, b, 2)[0]);
    try std.testing.expectEqual(Vec2{ 0, 1 }, unit(.{ 0, 0 }));
    try std.testing.expectEqual(Vec2{ 5, 5 }, unit_or(.{ 0, 0 }, .{ 5, 5 }));
}
