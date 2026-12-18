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

/// straight down when v is too short to have a direction
pub fn unit(v: @Vector(2, f32)) @Vector(2, f32) {
    const l = len(v);
    if (l < min_len) return .{ 0, 1 };
    return v / @as(@Vector(2, f32), @splat(l));
}

/// `none` when v is zero
pub fn unit_or(v: @Vector(2, f32), none: @Vector(2, f32)) @Vector(2, f32) {
    const l = len(v);
    return if (l == 0) none else v / @as(@Vector(2, f32), @splat(l));
}

/// the signed turn from one angle to another the short way, degrees in -180..180
pub fn turn(from_deg: anytype, to_deg: @TypeOf(from_deg)) @TypeOf(from_deg) {
    return @mod(to_deg - from_deg + 540, 360) - 180;
}

/// the point at `t` along the quadratic bezier from `a` bent toward `b` to `c`
pub fn bezier(a: @Vector(2, f32), b: @Vector(2, f32), c: @Vector(2, f32), t: f32) @Vector(2, f32) {
    const u = 1 - t;
    return scale(a, u * u) + scale(b, 2 * u * t) + scale(c, t * t);
}

/// the direction of that bezier at `t` (half its derivative)
pub fn bezier_tangent(
    a: @Vector(2, f32),
    b: @Vector(2, f32),
    c: @Vector(2, f32),
    t: f32,
) @Vector(2, f32) {
    return scale(b - a, 1 - t) + scale(c - b, t);
}

pub fn path_len(points: []const [2]u16) f32 {
    var total: f32 = 0;
    for (points[0 .. points.len - 1], points[1..]) |from, to| total += px_distance(from, to);
    return total;
}

/// the whole px `along` px down a path through whole px points, its end past that
pub fn path_at(points: []const [2]u16, along: f32) [2]f32 {
    var walked: f32 = 0;
    for (points[0 .. points.len - 1], points[1..]) |from, to| {
        const length = px_distance(from, to);
        if (walked + length >= along and length > 0) {
            const share = (along - walked) / length;
            const from_x: f32 = @floatFromInt(from[0]);
            const from_y: f32 = @floatFromInt(from[1]);
            const to_x: f32 = @floatFromInt(to[0]);
            const to_y: f32 = @floatFromInt(to[1]);
            const x = from_x + (to_x - from_x) * share;
            const y = from_y + (to_y - from_y) * share;
            return .{ @round(x), @round(y) };
        }
        walked += length;
    }
    const last = points[points.len - 1];
    return .{ @floatFromInt(last[0]), @floatFromInt(last[1]) };
}

fn px_distance(from: [2]u16, to: [2]u16) f32 {
    const dx = @as(f32, @floatFromInt(to[0])) - @as(f32, @floatFromInt(from[0]));
    const dy = @as(f32, @floatFromInt(to[1])) - @as(f32, @floatFromInt(from[1]));
    return @sqrt(dx * dx + dy * dy);
}

/// the offset from `from` to the nearest of `points`, null with none
pub fn nearest_offset(points: []const [2]f32, from: @Vector(2, f32)) ?@Vector(2, f32) {
    var best: ?@Vector(2, f32) = null;
    var best_squared: f32 = std.math.floatMax(f32);
    for (points) |point| {
        const offset = point - from;
        const squared = @reduce(.Add, offset * offset);
        if (squared < best_squared) {
            best_squared = squared;
            best = offset;
        }
    }
    return best;
}

pub fn heading(deg: f32) @Vector(2, f32) {
    const rad = deg * std.math.pi / 180;
    return .{ @cos(rad), @sin(rad) };
}

/// `v` turned by `radians` (clockwise on screen, y down)
pub fn rotate(v: @Vector(2, f32), radians: f32) @Vector(2, f32) {
    const cos = @cos(radians);
    const sin = @sin(radians);
    return .{ v[0] * cos - v[1] * sin, v[0] * sin + v[1] * cos };
}

pub fn middle(box: [4]f32) @Vector(2, f32) {
    return .{ box[0] + box[2] / 2, box[1] + box[3] / 2 };
}

pub fn overlaps(a: [4]f32, b: [4]f32) bool {
    return a[0] < b[0] + b[2] and a[0] + a[2] > b[0] and a[1] < b[1] + b[3] and a[1] + a[3] > b[1];
}

/// `v` (0 or more) into [0, span), given 1 / span: one floor where @mod calls fmodf, whose loop
/// grows with v
pub fn wrap(v: f32, span: f32, per_span: f32) f32 {
    return v - @floor(v * per_span) * span;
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

test "wrap: within [0, span), equal to @mod up to rounding" {
    const span: f32 = 352;
    var v: f32 = 0;
    while (v < 5000) : (v += 0.37) {
        const wrapped = wrap(v, span, 1 / span);
        try std.testing.expect(wrapped > -1e-3 and wrapped < span);
        try std.testing.expectApproxEqAbs(@mod(v, span), wrapped, 1e-3);
    }
}
