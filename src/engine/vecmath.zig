//! 2d vector ops with logic on @Vector(2, f32), and box ops on [4]f32 (x, y, width, height)

const std = @import("std");

pub const min_len = 0.001;

pub fn len(v: @Vector(2, f32)) f32 {
    return @sqrt(@reduce(.Add, v * v));
}

pub fn distance(a: @Vector(2, f32), b: @Vector(2, f32)) f32 {
    return len(a - b);
}

/// a and b closer than r
pub fn near(a: @Vector(2, f32), b: @Vector(2, f32), r: f32) bool {
    const d = a - b;
    return @reduce(.Add, d * d) < r * r;
}

pub fn scale(v: @Vector(2, f32), k: f32) @Vector(2, f32) {
    return v * @as(@Vector(2, f32), @splat(k));
}

pub fn lerp(a: @Vector(2, f32), b: @Vector(2, f32), t: f32) @Vector(2, f32) {
    return a + scale(b - a, t);
}

/// from moved toward to by at most `most`
pub fn toward(from: @Vector(2, f32), to: @Vector(2, f32), most: f32) @Vector(2, f32) {
    const d = distance(from, to);
    if (d <= most) return to;
    return from + scale(to - from, most) / @as(@Vector(2, f32), @splat(d));
}

/// v at length 1; straight down when it is too short to have a direction
pub fn unit(v: @Vector(2, f32)) @Vector(2, f32) {
    const l = len(v);
    if (l < min_len) return .{ 0, 1 };
    return v / @as(@Vector(2, f32), @splat(l));
}

/// v at length 1; `none` when v is zero
pub fn unit_or(v: @Vector(2, f32), none: @Vector(2, f32)) @Vector(2, f32) {
    const l = len(v);
    return if (l == 0) none else v / @as(@Vector(2, f32), @splat(l));
}

/// the signed turn from one angle to another the short way, degrees in -180..180
pub fn turn(from_deg: anytype, to_deg: @TypeOf(from_deg)) @TypeOf(from_deg) {
    return @mod(to_deg - from_deg + 540, 360) - 180;
}

/// the unit vector at an angle in degrees
pub fn heading(deg: f32) @Vector(2, f32) {
    const rad = deg * std.math.pi / 180;
    return .{ @cos(rad), @sin(rad) };
}

pub fn middle(box: [4]f32) @Vector(2, f32) {
    return .{ box[0] + box[2] / 2, box[1] + box[3] / 2 };
}

pub fn overlaps(a: [4]f32, b: [4]f32) bool {
    return a[0] < b[0] + b[2] and a[0] + a[2] > b[0] and a[1] < b[1] + b[3] and a[1] + a[3] > b[1];
}

test "vecmath: the vector forms give the scalar forms' exact floats" {
    const a: @Vector(2, f32) = .{ 3.25, -7.5 };
    const b: @Vector(2, f32) = .{ -1.125, 2.75 };
    const dx = a[0] - b[0];
    const dy = a[1] - b[1];
    try std.testing.expectEqual(@sqrt(dx * dx + dy * dy), distance(a, b));
    const t = 0.3;
    try std.testing.expectEqual(a[0] + (b[0] - a[0]) * t, lerp(a, b, t)[0]);
    const d = distance(a, b);
    try std.testing.expectEqual(a[0] + (b[0] - a[0]) * 2 / d, toward(a, b, 2)[0]);
    try std.testing.expectEqual(@Vector(2, f32){ 0, 1 }, unit(.{ 0, 0 }));
    try std.testing.expectEqual(@Vector(2, f32){ 5, 5 }, unit_or(.{ 0, 0 }, .{ 5, 5 }));
}

test "turn takes the short way" {
    try std.testing.expectEqual(@as(f32, 20), turn(170, -170));
    try std.testing.expectEqual(@as(f32, -90), turn(0, -90));
}
