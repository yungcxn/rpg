//! a hit's drawing pen: lines, rings and boxes around the contact c of a hit cell

const std = @import("std");
const Grid = @import("../Grid.zig");
const palette = @import("palette");

const Pen = @This();

grid: Grid,
c: [2]i32,

pub fn set(self: Pen, x: i32, yy: i32, color: palette.Color) void {
    self.grid.put(self.c[0] + x, self.c[1] + yy, color);
}

pub fn seg(self: Pen, from: [2]i32, to: [2]i32, color: palette.Color) void {
    self.grid.seg(
        .{ self.c[0] + from[0], self.c[1] + from[1] },
        .{ self.c[0] + to[0], self.c[1] + to[1] },
        color,
    );
}

pub fn ray(self: Pen, r0: f32, r1: f32, deg: f32, color: palette.Color) void {
    self.seg(polar(r0, deg), polar(r1, deg), color);
}

pub fn ring(self: Pen, radius: f32, from: f32, to: f32, color: palette.Color) void {
    var a = from;
    while (a <= to) : (a += 2) {
        const q = polar(radius, a);
        self.set(q[0], q[1], color);
    }
}

pub fn spiral(
    self: Pen,
    at: [2]i32,
    radius: [2]f32,
    from: f32,
    turn: f32,
    color: palette.Color,
) void {
    var a: f32 = 0;
    while (a <= @abs(turn)) : (a += 4) {
        const grown = radius[0] + (radius[1] - radius[0]) * a / @abs(turn);
        const q = polar(grown, from + std.math.sign(turn) * a);
        self.set(at[0] + q[0], at[1] + q[1], color);
    }
}

pub fn moved(self: Pen, x: i32) Pen {
    return .{ .grid = self.grid, .c = .{ self.c[0] + x, self.c[1] } };
}

pub fn box(self: Pen, x: i32, yy: i32, bw: i32, bh: i32, color: palette.Color) void {
    self.grid.rect(self.c[0] + x, self.c[1] + yy, bw, bh, color);
}

pub fn ellipse(self: Pen, rx: f32, ry: f32, from: f32, to: f32, color: palette.Color) void {
    var a = from;
    while (a < to) : (a += 3) {
        const q = std.math.degreesToRadians(a);
        self.set(@intFromFloat(@round(@cos(q) * rx)), @intFromFloat(@round(@sin(q) * ry)), color);
    }
}

pub fn zig(self: Pen, dy: i32, half: i32, amp: i32, color: palette.Color) void {
    var x = -half;
    var prev = [2]i32{ -half, dy };
    while (x <= half) : (x += 3) {
        const k = @divFloor(x + half, 3);
        const at = [2]i32{ x, dy + (if (@mod(k, 2) == 0) -amp else amp) };
        self.seg(prev, at, color);
        prev = at;
    }
}

pub fn polar(radius: f32, deg: f32) [2]i32 {
    const a = deg * std.math.pi / 180;
    return .{ @intFromFloat(@round(@cos(a) * radius)), @intFromFloat(@round(@sin(a) * radius)) };
}

// two px tall, the rust or water pair of a flake or a drop
pub fn puff(self: Pen, x: i32, yy: i32, top: palette.Color, under: palette.Color) void {
    self.box(x, yy, 2, 1, top);
    self.box(x, yy + 1, 2, 1, under);
}

// a ring around a point off the contact
pub fn ring_at(self: Pen, dx: i32, radius: f32, from: f32, to: f32, color: palette.Color) void {
    const at: Pen = .{ .grid = self.grid, .c = .{ self.c[0] + dx, self.c[1] } };
    at.ring(radius, from, to, color);
}
