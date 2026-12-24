//! a drawing of the flag made apart: px with their glow, then laid out with the ink round them

// not cyborg/Scratch.zig: ink gets no second line of ink here, fire lies under the cloth's own
// line, and what glows is known by the px, not by its color
const std = @import("std");
const palette = @import("palette");
const Color = palette.Color;

pub const side = 176;

const glow_bit: u8 = 0x10;
// filled in where the cloth was torn by its own turning: no neighbor counts it
const mended_bit: u8 = 0x20;
const color_bits: u8 = 0x0f;

// one empty px all round
px: [side + 2][side + 2]u8,
fire: [side + 2][side + 2]u8,
// the world px of 1, 1
corner: [2]i32,
size: [2]usize,

const Weave = @This();

/// room for all from `from` to `to`; what is past `side` px is dropped
pub fn begin(weave: *Weave, from: [2]f64, to: [2]f64) void {
    for (&weave.corner, &weave.size, from, to) |*corner, *size, low, high| {
        corner.* = @intFromFloat(@floor(low));
        size.* = @intFromFloat(std.math.clamp(@ceil(high) - @floor(low) + 1, 1, side));
    }
    for (weave.px[0 .. weave.size[1] + 2], weave.fire[0 .. weave.size[1] + 2]) |*px, *fire| {
        // whole rows: a length known at comptime is a few stores, not a call
        px.* = @splat(0);
        fire.* = @splat(0);
    }
}

fn spot(weave: *const Weave, x: f64, y: f64) ?[2]usize {
    const column = px_of(x) - weave.corner[0];
    const row = px_of(y) - weave.corner[1];
    if (column < 0 or row < 0) return null;
    if (column >= weave.size[0] or row >= weave.size[1]) return null;
    return .{ @intCast(column + 1), @intCast(row + 1) };
}

/// the px a place falls in: a half goes to the even one
pub fn px_of(x: f64) i32 {
    const whole = 0x1.8p52;
    return @truncate(@as(i64, @bitCast(x + whole)) - @as(i64, @bitCast(@as(f64, whole))));
}

pub fn put(weave: *Weave, x: f64, y: f64, color: Color, glows: bool) void {
    const at = weave.spot(x, y) orelse return;
    weave.px[at[1]][at[0]] = @backingInt(color) | if (glows) glow_bit else 0;
}

/// only where nothing is yet
pub fn put_under(weave: *Weave, x: f64, y: f64, color: Color) void {
    const at = weave.spot(x, y) orelse return;
    if (weave.px[at[1]][at[0]] == 0) weave.px[at[1]][at[0]] = @backingInt(color);
}

/// a px of fire: the first on a spot stays, the drawing and its ink lie over it
pub fn burn(weave: *Weave, x: f64, y: f64, color: Color) void {
    const at = weave.spot(x, y) orelse return;
    if (weave.fire[at[1]][at[0]] == 0) weave.fire[at[1]][at[0]] = @backingInt(color);
}

/// no thread of grass shows through where it is stretched or turned; `front` 1: with the color to
/// its left, -1: to its right
pub fn mend(weave: *Weave, front: f64) void {
    for (0..weave.size[1] + 2) |y| for (0..weave.size[0] + 2) |x| {
        if (weave.px[y][x] != 0) continue;
        var first: u8 = 0;
        var near: usize = 0;
        var around_it = weave.around(&weave.px, x, y);
        if (front < 0) std.mem.swap(u8, &around_it[0], &around_it[1]);
        for (around_it) |own| {
            if (own == 0 or own & mended_bit != 0) continue;
            if (first == 0) first = own;
            near += 1;
        }
        if (near > 2) weave.px[y][x] = first | mended_bit;
    };
}

const Plane = [side + 2][side + 2]u8;

// left, right, over, under
fn around(weave: *const Weave, plane: *const Plane, x: usize, y: usize) [4]u8 {
    return .{
        if (x > 0) plane[y][x - 1] else 0,
        if (x <= weave.size[0]) plane[y][x + 1] else 0,
        if (y > 0) plane[y - 1][x] else 0,
        if (y <= weave.size[1]) plane[y + 1][x] else 0,
    };
}

/// the drawing in its ink, over the fire in its `rim`, nothing under the world's line `floor`:
/// what glows on `burning`, the rest on `lit`
pub fn lay(weave: *const Weave, lit: anytype, burning: anytype, rim: Color, floor: f64) void {
    for (0..weave.size[1] + 2) |y| {
        const world_y = to_float(weave.corner[1]) + to_float(y) - 1;
        if (world_y > floor) break;
        for (0..weave.size[0] + 2) |x| {
            const world_x = to_float(weave.corner[0]) + to_float(x) - 1;
            const own = weave.px[y][x];
            if (own != 0) {
                const color: Color = @fromBackingInt(@as(u4, @truncate(own & color_bits)));
                if (own & glow_bit != 0)
                    burning.put(world_x, world_y, color)
                else
                    lit.put(world_x, world_y, color);
                continue;
            }
            if (weave.inked(x, y)) {
                lit.put(world_x, world_y, .ink);
                continue;
            }
            const fire = weave.fire[y][x];
            if (fire != 0)
                burning.put(world_x, world_y, @fromBackingInt(@as(u4, @truncate(fire))))
            else if (weave.rimmed(x, y))
                burning.put(world_x, world_y, rim);
        }
    }
}

fn inked(weave: *const Weave, x: usize, y: usize) bool {
    for (weave.around(&weave.px, x, y)) |near| {
        const color = near & color_bits;
        if (color != 0 and color != @backingInt(Color.ink)) return true;
    }
    return false;
}

fn rimmed(weave: *const Weave, x: usize, y: usize) bool {
    for (weave.around(&weave.fire, x, y), weave.around(&weave.px, x, y)) |fire, cloth|
        if (fire != 0 and cloth == 0) return true;
    return false;
}

fn to_float(n: anytype) f64 {
    return @floatFromInt(n);
}
