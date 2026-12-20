//! fixed point: sim positions and steps in subpixels, 1/256 of an art px, as i32 vectors

const std = @import("std");

const fraction_bits = 8;
/// one art px in subpixels
pub const one: i32 = 1 << fraction_bits;

/// a comptime amount of px in subpixels, rounded to the nearest
pub fn sub(comptime px_amount: f64) i32 {
    return @intFromFloat(@round(px_amount * one));
}

/// a comptime length under 1 px is a px literal left without `sub`
pub fn check_length(comptime length: i32) void {
    if (length != 0 and @abs(length) < one)
        @compileError("a length under 1 px: a px literal without engine_fixed.sub");
}

/// a comptime whole px size of 256 px or more is a `sub` slipped onto a box size
pub fn check_px(comptime size: i32) void {
    if (@abs(size) >= one)
        @compileError("a box size of 256 px or more: engine_fixed.sub on whole px");
}

/// a comptime speed under 0.1 px a tick is a px literal left without `sub`
pub fn check_speed(comptime speed: i32) void {
    if (speed != 0 and @abs(speed) < sub(0.1))
        @compileError("a speed under 0.1 px a tick: a px literal without engine_fixed.sub");
}

pub fn squared(v: @Vector(2, i32)) i64 {
    const wide: @Vector(2, i64) = v;
    return @reduce(.Add, wide * wide);
}

pub fn dot(a: @Vector(2, i32), b: @Vector(2, i32)) i64 {
    const wide: @Vector(2, i64) = a;
    return @reduce(.Add, wide * b);
}

/// positive when b turns from a the way +x turns to +y
pub fn cross(a: @Vector(2, i32), b: @Vector(2, i32)) i64 {
    const wide: @Vector(2, i64) = a;
    return wide[0] * b[1] - wide[1] * b[0];
}

/// a and b no farther apart than `reach`
pub fn within(a: @Vector(2, i32), b: @Vector(2, i32), reach: i32) bool {
    return squared(a - b) <= @as(i64, reach) * reach;
}

// a float temporary: an integer square root is a loop, the f64 one exact for these squares
pub fn len(v: @Vector(2, i32)) i32 {
    return @intFromFloat(@round(@sqrt(@as(f64, @floatFromInt(squared(v))))));
}

pub fn distance(a: @Vector(2, i32), b: @Vector(2, i32)) i32 {
    return len(a - b);
}

/// the way of `v`, `one` long; `none` when v is zero
pub fn unit_or(v: @Vector(2, i32), none: @Vector(2, i32)) @Vector(2, i32) {
    const length_squared = squared(v);
    if (length_squared == 0) return none;
    const per = one / @sqrt(@as(f64, @floatFromInt(length_squared)));
    const wide: @Vector(2, f64) = @floatFromInt(v);
    return @intFromFloat(@round(wide * @as(@Vector(2, f64), @splat(per))));
}

/// the way of `v`, `one` long; straight down when v is zero
pub fn unit(v: @Vector(2, i32)) @Vector(2, i32) {
    return unit_or(v, .{ 0, one });
}

/// a way `one` long stretched to `length` subpixels
pub fn scale(way: @Vector(2, i32), length: i32) @Vector(2, i32) {
    const wide: @Vector(2, i64) = way;
    const by: @Vector(2, i64) = @splat(length);
    return @intCast(@divTrunc(wide * by, @as(@Vector(2, i64), @splat(one))));
}

/// `v` times hundredths, toward zero (a fading push)
pub fn hundredths(v: @Vector(2, i32), comptime kept: i32) @Vector(2, i32) {
    return @divTrunc(v * @as(@Vector(2, i32), @splat(kept)), @as(@Vector(2, i32), @splat(100)));
}

/// from moved toward to by at most `most`
pub fn toward(from: @Vector(2, i32), to: @Vector(2, i32), most: i32) @Vector(2, i32) {
    if (within(from, to, most)) return to;
    return from + scale(unit(to - from), most);
}

/// the turn by `radians` for `rotate`: cos and sin times `one`
pub fn turn_of(radians: f32) @Vector(2, i32) {
    const turned: @Vector(2, f32) = .{ @cos(radians), @sin(radians) };
    return @intFromFloat(@round(turned * @as(@Vector(2, f32), @splat(one))));
}

/// `way` turned by `turn` (cos and sin times `one`)
pub fn rotate(way: @Vector(2, i32), turn: @Vector(2, i32)) @Vector(2, i32) {
    const wide: @Vector(2, i64) = way;
    const turned = @Vector(2, i64){
        wide[0] * turn[0] - wide[1] * turn[1],
        wide[0] * turn[1] + wide[1] * turn[0],
    };
    return @intCast(@divTrunc(turned, @as(@Vector(2, i64), @splat(one))));
}

/// `at` before a diagonal `step` (both axes as long): the trailing axis's subpixels lifted
/// inside its px to the leading axis's way into its px, so both axes cross a px on the same
/// ticks (a staircase otherwise: x, then y, then x)
pub fn lockstep(at: @Vector(2, i32), step: @Vector(2, i32)) @Vector(2, i32) {
    const diagonal = step[0] != 0 and @abs(step[0]) == @abs(step[1]);
    if (!diagonal) return at;
    const last: @Vector(2, i32) = @splat(one - 1);
    const fraction = at & last;
    const forward = step > @as(@Vector(2, i32), @splat(0));
    const into_px = @select(i32, forward, fraction, last - fraction);
    const lead: @Vector(2, i32) = @splat(@reduce(.Max, into_px));
    return at - fraction + @select(i32, forward, lead, last - lead);
}

/// the whole art px a position lies in, floored: subpixel -1 is px -1
pub fn px(at: @Vector(2, i32)) @Vector(2, i32) {
    return at >> @splat(fraction_bits);
}

/// the whole art px a position lies in as floats, where the view draws it
pub fn px_float(at: @Vector(2, i32)) @Vector(2, f32) {
    return @floatFromInt(px(at));
}

/// the whole art px nearest a length or a step, a half px rounding up
pub fn nearest_px(at: @Vector(2, i32)) @Vector(2, i32) {
    return px(at + @as(@Vector(2, i32), @splat(one / 2)));
}

/// whole art px as a position at the px's start
pub fn from_px(at: @Vector(2, i32)) @Vector(2, i32) {
    return at << @splat(fraction_bits);
}

/// boxes are whole art px: x, y, width, height
pub fn overlaps(a: [4]i32, b: [4]i32) bool {
    return a[0] < b[0] + b[2] and a[0] + a[2] > b[0] and a[1] < b[1] + b[3] and a[1] + a[3] > b[1];
}

/// the box's middle in subpixels: an odd side's middle lies halfway into a px
pub fn middle(box: [4]i32) @Vector(2, i32) {
    const halves: @Vector(2, i32) = @splat(2);
    return from_px(.{ box[0], box[1] }) + from_px(.{ box[2], box[3] }) / halves;
}

/// a box `size` px about the px `at` lies in, an odd side's extra px after it
pub fn box_about(at: @Vector(2, i32), size: @Vector(2, i32)) [4]i32 {
    const corner = px(at) - (size >> @splat(1));
    return .{ corner[0], corner[1], size[0], size[1] };
}

/// a box grown `by` px on the side `by` points to, per axis
pub fn stretched(box: [4]i32, by: @Vector(2, i32)) [4]i32 {
    const corner = @Vector(2, i32){ box[0], box[1] } + @min(by, @as(@Vector(2, i32), @splat(0)));
    const size = @Vector(2, i32){ box[2], box[3] } + @max(by, -by);
    return .{ corner[0], corner[1], size[0], size[1] };
}

// floats for what is no stored position: the view, sounds, eased and tuned math
pub fn to_float(at: @Vector(2, i32)) @Vector(2, f32) {
    return @as(@Vector(2, f32), @floatFromInt(at)) / @as(@Vector(2, f32), @splat(one));
}

/// the angle of a way in radians, atan2: the view's and the particle feeds' turn
pub fn angle_of(way: @Vector(2, i32)) f32 {
    const float_way: @Vector(2, f32) = @floatFromInt(way);
    return std.math.atan2(float_way[1], float_way[0]);
}

pub fn float_of(amount: i32) f32 {
    return @as(f32, @floatFromInt(amount)) / one;
}

pub fn from_float(amount: f32) i32 {
    return @intFromFloat(@round(amount * one));
}

pub fn from_floats(at: @Vector(2, f32)) @Vector(2, i32) {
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
    const odd_middle = @Vector(2, i32){ 2 * one, -3 * one - one / 2 };
    try std.testing.expectEqual(odd_middle, middle(.{ 0, -5, 4, 3 }));
    try std.testing.expectEqual([4]i32{ -2, 3, 7, 6 }, stretched(.{ 1, 3, 4, 4 }, .{ -3, 2 }));
    try std.testing.expectEqual([4]i32{ 1, -3, 5, 4 }, box_about(.{ 777, -one }, .{ 5, 4 }));
}

test "px floors both ways and from_px is its inverse on a px's start" {
    try std.testing.expectEqual(@Vector(2, i32){ 0, -1 }, px(.{ one - 1, -1 }));
    try std.testing.expectEqual(@Vector(2, i32){ 3, -2 }, px(.{ 3 * one, -2 * one }));
    try std.testing.expectEqual(@Vector(2, i32){ -3, -4 }, px(.{ -3 * one + 5, -3 * one - 1 }));
    try std.testing.expectEqual(@Vector(2, i32){ 5 * one, -7 * one }, from_px(.{ 5, -7 }));
    try std.testing.expectEqual(384, sub(1.5));
    try std.testing.expectEqual(-26, sub(-0.1));
}

test "lengths, ways and turns in subpixels" {
    try std.testing.expectEqual(5 * one, len(.{ 3 * one, -4 * one }));
    try std.testing.expect(within(.{ 0, 0 }, .{ 3 * one, 4 * one }, 5 * one));
    try std.testing.expect(!within(.{ 0, 0 }, .{ 3 * one, 4 * one }, 5 * one - 1));
    try std.testing.expectEqual(@Vector(2, i32){ one, 0 }, unit(.{ 7, 0 }));
    try std.testing.expectEqual(@Vector(2, i32){ 0, one }, unit(.{ 0, 0 }));
    try std.testing.expectEqual(@Vector(2, i32){ 154, -205 }, unit(.{ 3 * one, -4 * one }));
    try std.testing.expectEqual(@Vector(2, i32){ 0, 0 }, unit_or(.{ 0, 0 }, .{ 0, 0 }));
    try std.testing.expectEqual(@Vector(2, i32){ -sub(2.5), 0 }, scale(.{ -one, 0 }, sub(2.5)));
    try std.testing.expectEqual(@Vector(2, i32){ -82, 41 }, hundredths(.{ -100, 50 }, 82));
    const two_down = @Vector(2, i32){ 0, 2 * one };
    try std.testing.expectEqual(two_down, toward(.{ 0, 0 }, .{ 0, 9 * one }, 2 * one));
    try std.testing.expectEqual(@Vector(2, i32){ 0, 9 }, toward(.{ 0, 0 }, .{ 0, 9 }, 2 * one));
    const quarter = turn_of(std.math.pi / 2.0);
    try std.testing.expectEqual(@Vector(2, i32){ 0, one }, quarter);
    try std.testing.expectEqual(@Vector(2, i32){ 0, one }, rotate(.{ one, 0 }, quarter));
    try std.testing.expectEqual(@Vector(2, i32){ -one, 0 }, rotate(.{ 0, one }, quarter));
}

test "lockstep: every subpixel pair and way keeps its px, the lead and then steps both axes" {
    const ways = [_]@Vector(2, i32){ .{ 1, 1 }, .{ 1, -1 }, .{ -1, 1 }, .{ -1, -1 } };
    for (ways) |way| for (0..one) |x| for (0..one) |y| {
        const into: @Vector(2, i32) = .{ @intCast(x), @intCast(y) };
        const at = from_px(.{ 40, -9 }) + into;
        const step = way * @as(@Vector(2, i32), @splat(sub(std.math.sqrt1_2)));
        const locked = lockstep(at, step);
        try std.testing.expectEqual(px(at), px(locked));
        const never_back = (locked - at) * way >= @as(@Vector(2, i32), @splat(0));
        try std.testing.expect(@reduce(.And, never_back));
        var was = locked;
        for (0..4) |_| {
            const moved = px(was + step) - px(was);
            try std.testing.expectEqual(@abs(moved[0]), @abs(moved[1]));
            was += step;
        }
    };
    const straight = @Vector(2, i32){ 3 * one + 7, 200 };
    try std.testing.expectEqual(straight, lockstep(straight, .{ sub(1.75), 0 }));
    try std.testing.expectEqual(straight, lockstep(straight, .{ sub(1.0), sub(0.5) }));
}
