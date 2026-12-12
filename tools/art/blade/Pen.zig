//! a hit's drawing pen: lines, rings and boxes around the contact c of a hit cell

const std = @import("std");
const Grid = @import("../Grid.zig");
const palette = @import("palette");

const Pen = @This();

grid: Grid,
c: [2]i32,

pub fn set(p: Pen, x: i32, yy: i32, color: palette.Color) void {
    p.grid.put(p.c[0] + x, p.c[1] + yy, color);
}

pub fn seg(p: Pen, from: [2]i32, to: [2]i32, color: palette.Color) void {
    p.grid.seg(.{ p.c[0] + from[0], p.c[1] + from[1] }, .{ p.c[0] + to[0], p.c[1] + to[1] }, color);
}

pub fn ray(p: Pen, r0: f32, r1: f32, deg: f32, color: palette.Color) void {
    p.seg(polar(r0, deg), polar(r1, deg), color);
}

pub fn ring(p: Pen, radius: f32, from: f32, to: f32, color: palette.Color) void {
    var a = from;
    while (a <= to) : (a += 2) {
        const q = polar(radius, a);
        p.set(q[0], q[1], color);
    }
}

pub fn spiral(p: Pen, at: [2]i32, radius: [2]f32, from: f32, turn: f32, color: palette.Color) void {
    var a: f32 = 0;
    while (a <= @abs(turn)) : (a += 4) {
        const grown = radius[0] + (radius[1] - radius[0]) * a / @abs(turn);
        const q = polar(grown, from + std.math.sign(turn) * a);
        p.set(at[0] + q[0], at[1] + q[1], color);
    }
}

pub fn moved(p: Pen, x: i32) Pen {
    return .{ .grid = p.grid, .c = .{ p.c[0] + x, p.c[1] } };
}

pub fn box(p: Pen, x: i32, yy: i32, bw: i32, bh: i32, color: palette.Color) void {
    p.grid.rect(p.c[0] + x, p.c[1] + yy, bw, bh, color);
}

pub fn ellipse(p: Pen, rx: f32, ry: f32, from: f32, to: f32, color: palette.Color) void {
    var a = from;
    while (a < to) : (a += 3) {
        const q = std.math.degreesToRadians(a);
        p.set(@intFromFloat(@round(@cos(q) * rx)), @intFromFloat(@round(@sin(q) * ry)), color);
    }
}

pub fn zig(p: Pen, dy: i32, half: i32, amp: i32, color: palette.Color) void {
    var x = -half;
    var prev = [2]i32{ -half, dy };
    while (x <= half) : (x += 3) {
        const k = @divFloor(x + half, 3);
        const at = [2]i32{ x, dy + (if (@mod(k, 2) == 0) -amp else amp) };
        p.seg(prev, at, color);
        prev = at;
    }
}

pub fn polar(radius: f32, deg: f32) [2]i32 {
    const a = deg * std.math.pi / 180;
    return .{ @intFromFloat(@round(@cos(a) * radius)), @intFromFloat(@round(@sin(a) * radius)) };
}

// two px tall, the rust or water pair of a flake or a drop
pub fn puff(p: Pen, x: i32, yy: i32, top: palette.Color, under: palette.Color) void {
    p.box(x, yy, 2, 1, top);
    p.box(x, yy + 1, 2, 1, under);
}

// a ring around a point off the contact
pub fn ring_at(p: Pen, dx: i32, radius: f32, from: f32, to: f32, color: palette.Color) void {
    const at: Pen = .{ .grid = p.grid, .c = .{ p.c[0] + dx, p.c[1] } };
    at.ring(radius, from, to, color);
}
