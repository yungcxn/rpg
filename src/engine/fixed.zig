//! fixed point: sim positions and steps in subpixels, 1/256 of an art px, as i32 vectors

const std = @import("std");

const fraction_bits = 8;
/// one art px in subpixels
pub const one: i32 = 1 << fraction_bits;

/// a position or a step in subpixels
pub const Vec = @Vector(2, i32);

/// a comptime amount of px in subpixels, rounded to the nearest
pub fn sub(comptime px_amount: f64) i32 {
    return @intFromFloat(@round(px_amount * one));
}

/// a comptime length under 1 px is a px literal left without `sub`
pub fn check_length(comptime length: i32) void {
    if (length != 0 and @abs(length) < one)
        @compileError("a length under 1 px: a px literal without engine_fixed.sub");
}

/// a comptime speed under 0.1 px a tick is a px literal left without `sub`
pub fn check_speed(comptime speed: i32) void {
    if (speed != 0 and @abs(speed) < sub(0.1))
        @compileError("a speed under 0.1 px a tick: a px literal without engine_fixed.sub");
}

const Wide = @Vector(2, i64);

pub fn squared(v: Vec) i64 {
    const wide: Wide = v;
    return @reduce(.Add, wide * wide);
}

pub fn dot(a: Vec, b: Vec) i64 {
    const wide: Wide = a;
    return @reduce(.Add, wide * b);
}

/// a and b no farther apart than `reach`
pub fn within(a: Vec, b: Vec, reach: i32) bool {
    return squared(a - b) <= @as(i64, reach) * reach;
}

// a float temporary: an integer square root is a loop, the f64 one exact for these squares
pub fn len(v: Vec) i32 {
    return @intFromFloat(@round(@sqrt(@as(f64, @floatFromInt(squared(v))))));
}

pub fn distance(a: Vec, b: Vec) i32 {
    return len(a - b);
}

/// the way of `v`, `one` long; `none` when v is zero
pub fn unit_or(v: Vec, none: Vec) Vec {
    const length_squared = squared(v);
    if (length_squared == 0) return none;
    const per = one / @sqrt(@as(f64, @floatFromInt(length_squared)));
    const wide: @Vector(2, f64) = @floatFromInt(v);
    return @intFromFloat(@round(wide * @as(@Vector(2, f64), @splat(per))));
}

/// the way of `v`, `one` long; straight down when v is zero
pub fn unit(v: Vec) Vec {
    return unit_or(v, .{ 0, one });
}

/// a way `one` long stretched to `length` subpixels
pub fn scale(way: Vec, length: i32) Vec {
    const wide: Wide = way;
    return @intCast(@divTrunc(wide * @as(Wide, @splat(length)), @as(Wide, @splat(one))));
}

/// `v` times hundredths, toward zero (a fading push)
pub fn hundredths(v: Vec, comptime kept: i32) Vec {
    return @divTrunc(v * @as(Vec, @splat(kept)), @as(Vec, @splat(100)));
}

/// from moved toward to by at most `most`
pub fn toward(from: Vec, to: Vec, most: i32) Vec {
    if (within(from, to, most)) return to;
    return from + scale(unit(to - from), most);
}

/// the turn by `radians` for `rotate`: cos and sin times `one`
pub fn turn_of(radians: f32) Vec {
    const turned: @Vector(2, f32) = .{ @cos(radians), @sin(radians) };
    return @intFromFloat(@round(turned * @as(@Vector(2, f32), @splat(one))));
}

/// `way` turned by `turn` (cos and sin times `one`)
pub fn rotate(way: Vec, turn: Vec) Vec {
    const wide: Wide = way;
    const turned = Wide{
        wide[0] * turn[0] - wide[1] * turn[1],
        wide[0] * turn[1] + wide[1] * turn[0],
    };
    return @intCast(@divTrunc(turned, @as(Wide, @splat(one))));
}

/// the whole art px a position lies in, floored: subpixel -1 is px -1
pub fn px(at: Vec) Vec {
    return at >> @splat(fraction_bits);
}

/// the whole art px nearest a length or a step, a half px rounding up
pub fn nearest_px(at: Vec) Vec {
    return px(at + @as(Vec, @splat(one / 2)));
}

/// whole art px as a position at the px's start
pub fn from_px(at: Vec) Vec {
    return at << @splat(fraction_bits);
}

/// boxes are whole art px: x, y, width, height
pub fn overlaps(a: [4]i32, b: [4]i32) bool {
    return a[0] < b[0] + b[2] and a[0] + a[2] > b[0] and a[1] < b[1] + b[3] and a[1] + a[3] > b[1];
}

/// the box's middle in subpixels: an odd side's middle lies halfway into a px
pub fn middle(box: [4]i32) Vec {
    return from_px(.{ box[0], box[1] }) + from_px(.{ box[2], box[3] }) / @as(Vec, @splat(2));
}

/// a box `size` px about the px `at` lies in, an odd side's extra px after it
pub fn box_about(at: Vec, size: Vec) [4]i32 {
    const corner = px(at) - (size >> @splat(1));
    return .{ corner[0], corner[1], size[0], size[1] };
}

/// a box grown `by` px on the side `by` points to, per axis
pub fn stretched(box: [4]i32, by: Vec) [4]i32 {
    const corner = Vec{ box[0], box[1] } + @min(by, @as(Vec, @splat(0)));
    const size = Vec{ box[2], box[3] } + @max(by, -by);
    return .{ corner[0], corner[1], size[0], size[1] };
}

// shortcut: float bridges while baked spots, weapons, fx and the view stay float; fp-sweep cuts
pub fn to_float(at: Vec) @Vector(2, f32) {
    return @as(@Vector(2, f32), @floatFromInt(at)) / @as(@Vector(2, f32), @splat(one));
}

pub fn float_of(amount: i32) f32 {
    return @as(f32, @floatFromInt(amount)) / one;
}

pub fn from_float(amount: f32) i32 {
    return @intFromFloat(@round(amount * one));
}

pub fn from_floats(at: @Vector(2, f32)) Vec {
    return @intFromFloat(@round(at * @as(@Vector(2, f32), @splat(one))));
}

pub fn box_to_float(box: [4]i32) [4]f32 {
    const whole: @Vector(4, i32) = box;
    const out: @Vector(4, f32) = @floatFromInt(whole);
    return out;
}

test "boxes: edges touching do not overlap, an odd side's middle is half a px in" {
    try std.testing.expect(overlaps(.{ 0, 0, 4, 4 }, .{ 3, 3, 4, 4 }));
    try std.testing.expect(!overlaps(.{ 0, 0, 4, 4 }, .{ 4, 0, 4, 4 }));
    try std.testing.expect(!overlaps(.{ 0, 0, 4, 4 }, .{ 0, -4, 4, 4 }));
    try std.testing.expectEqual(Vec{ 2 * one, -3 * one - one / 2 }, middle(.{ 0, -5, 4, 3 }));
    try std.testing.expectEqual([4]i32{ -2, 3, 7, 6 }, stretched(.{ 1, 3, 4, 4 }, .{ -3, 2 }));
    try std.testing.expectEqual([4]i32{ 1, -3, 5, 4 }, box_about(.{ 777, -one }, .{ 5, 4 }));
}

test "px floors both ways and from_px is its inverse on a px's start" {
    try std.testing.expectEqual(Vec{ 0, -1 }, px(.{ one - 1, -1 }));
    try std.testing.expectEqual(Vec{ 3, -2 }, px(.{ 3 * one, -2 * one }));
    try std.testing.expectEqual(Vec{ -3, -4 }, px(.{ -3 * one + 5, -3 * one - 1 }));
    try std.testing.expectEqual(Vec{ 5 * one, -7 * one }, from_px(.{ 5, -7 }));
    try std.testing.expectEqual(384, sub(1.5));
    try std.testing.expectEqual(-26, sub(-0.1));
}

test "lengths, ways and turns in subpixels" {
    try std.testing.expectEqual(5 * one, len(.{ 3 * one, -4 * one }));
    try std.testing.expect(within(.{ 0, 0 }, .{ 3 * one, 4 * one }, 5 * one));
    try std.testing.expect(!within(.{ 0, 0 }, .{ 3 * one, 4 * one }, 5 * one - 1));
    try std.testing.expectEqual(Vec{ one, 0 }, unit(.{ 7, 0 }));
    try std.testing.expectEqual(Vec{ 0, one }, unit(.{ 0, 0 }));
    try std.testing.expectEqual(Vec{ 154, -205 }, unit(.{ 3 * one, -4 * one }));
    try std.testing.expectEqual(Vec{ 0, 0 }, unit_or(.{ 0, 0 }, .{ 0, 0 }));
    try std.testing.expectEqual(Vec{ -sub(2.5), 0 }, scale(.{ -one, 0 }, sub(2.5)));
    try std.testing.expectEqual(Vec{ -82, 41 }, hundredths(.{ -100, 50 }, 82));
    try std.testing.expectEqual(Vec{ 0, 2 * one }, toward(.{ 0, 0 }, .{ 0, 9 * one }, 2 * one));
    try std.testing.expectEqual(Vec{ 0, 9 }, toward(.{ 0, 0 }, .{ 0, 9 }, 2 * one));
    const quarter = turn_of(std.math.pi / 2.0);
    try std.testing.expectEqual(Vec{ 0, one }, quarter);
    try std.testing.expectEqual(Vec{ 0, one }, rotate(.{ one, 0 }, quarter));
    try std.testing.expectEqual(Vec{ -one, 0 }, rotate(.{ 0, one }, quarter));
}
