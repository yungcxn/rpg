//! the pixel canvas the card art is drawn on, with the card colors
// FIXME: a third pixel buffer of the same shape (w, h, px []u8 of palette indices) beside
// Grid.zig and agent/tools/px/forms/Canvas.zig, with its own bounds checked put and at (Grid.zig
// has put and pixel): one Grid with the drawing ops, the card code and px draw on it
// FIXME: the sixteen color constants copy palette.Color by hand: use the enum, as blade/saber.zig
// does

const std = @import("std");

const Canvas = @This();

pub const clear = 0;
pub const ink = 1;
pub const wine = 2;
pub const navy = 3;
pub const red = 4;
pub const rust = 5;
pub const green = 6;
pub const orange = 7;
pub const lime = 8;
pub const sand = 9;
pub const purple = 10;
pub const blue = 11;
pub const pink = 12;
pub const sky = 13;
pub const peach = 14;
pub const snow = 15;

w: usize,
h: usize,
px: []u8,

pub fn init(arena: std.mem.Allocator, w: usize, h: usize) !Canvas {
    const px = try arena.alloc(u8, w * h);
    @memset(px, clear);
    return .{ .w = w, .h = h, .px = px };
}

pub fn at(self: Canvas, x: i32, y: i32) u8 {
    if (x < 0 or y < 0 or x >= self.w or y >= self.h) return clear;
    return self.px[@as(usize, @intCast(y)) * self.w + @as(usize, @intCast(x))];
}

pub fn put(self: Canvas, x: i32, y: i32, c: u8) void {
    if (x < 0 or y < 0 or x >= self.w or y >= self.h) return;
    self.px[@as(usize, @intCast(y)) * self.w + @as(usize, @intCast(x))] = c;
}

pub fn rect(self: Canvas, x: i32, y: i32, w: i32, h: i32, c: u8) void {
    var j: i32 = 0;
    while (j < h) : (j += 1) {
        var i: i32 = 0;
        while (i < w) : (i += 1) self.put(x + i, y + j, c);
    }
}

pub fn frame(self: Canvas, x: i32, y: i32, w: i32, h: i32, c: u8) void {
    self.rect(x, y, w, 1, c);
    self.rect(x, y + h - 1, w, 1, c);
    self.rect(x, y, 1, h, c);
    self.rect(x + w - 1, y, 1, h, c);
}

pub fn checker(self: Canvas, x: i32, y: i32, w: i32, h: i32, c: u8, phase: i32) void {
    var j: i32 = 0;
    while (j < h) : (j += 1) {
        var i: i32 = 0;
        while (i < w) : (i += 1) {
            if (@mod(i + j + phase, 2) == 0) self.put(x + i, y + j, c);
        }
    }
}

pub fn disc(self: Canvas, cx: f32, cy: f32, r: f32, c: u8) void {
    self.capsule(.{ cx, cy }, .{ cx, cy }, r, c);
}

pub fn capsule(self: Canvas, a: [2]f32, b: [2]f32, r: f32, c: u8) void {
    const x0: i32 = @intFromFloat(@floor(@min(a[0], b[0]) - r - 1));
    const x1: i32 = @intFromFloat(@ceil(@max(a[0], b[0]) + r + 1));
    const y0: i32 = @intFromFloat(@floor(@min(a[1], b[1]) - r - 1));
    const y1: i32 = @intFromFloat(@ceil(@max(a[1], b[1]) + r + 1));
    var y = y0;
    while (y <= y1) : (y += 1) {
        var x = x0;
        while (x <= x1) : (x += 1) {
            const p = [2]f32{ @as(f32, @floatFromInt(x)) + 0.5, @as(f32, @floatFromInt(y)) + 0.5 };
            if (segment_dist(p, a, b) <= r) self.put(x, y, c);
        }
    }
}

fn segment_dist(p: [2]f32, a: [2]f32, b: [2]f32) f32 {
    const dx = b[0] - a[0];
    const dy = b[1] - a[1];
    const len2 = dx * dx + dy * dy;
    var t: f32 = 0;
    if (len2 > 0) t = std.math.clamp(((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / len2, 0, 1);
    const qx = a[0] + dx * t - p[0];
    const qy = a[1] + dy * t - p[1];
    return @sqrt(qx * qx + qy * qy);
}

pub fn line(self: Canvas, a: [2]f32, b: [2]f32, c: u8) void {
    const dx = b[0] - a[0];
    const dy = b[1] - a[1];
    const n: usize = @intFromFloat(@ceil(@max(@abs(dx), @abs(dy))));
    for (0..n + 1) |i| {
        const t: f32 = if (n == 0) 0 else @as(f32, @floatFromInt(i)) / @as(f32, @floatFromInt(n));
        self.put(@intFromFloat(@floor(a[0] + dx * t)), @intFromFloat(@floor(a[1] + dy * t)), c);
    }
}

// FIXME: line is dotted with every = 1: one function
pub fn dotted(self: Canvas, a: [2]f32, b: [2]f32, c: u8, every: usize) void {
    const dx = b[0] - a[0];
    const dy = b[1] - a[1];
    const n: usize = @intFromFloat(@ceil(@max(@abs(dx), @abs(dy))));
    for (0..n + 1) |i| {
        if (i % every != 0) continue;
        const t: f32 = if (n == 0) 0 else @as(f32, @floatFromInt(i)) / @as(f32, @floatFromInt(n));
        self.put(@intFromFloat(@floor(a[0] + dx * t)), @intFromFloat(@floor(a[1] + dy * t)), c);
    }
}

pub fn ring(self: Canvas, cx: f32, cy: f32, r: f32, c: u8) void {
    var y: i32 = @intFromFloat(@floor(cy - r - 1));
    while (y <= @as(i32, @intFromFloat(@ceil(cy + r + 1)))) : (y += 1) {
        var x: i32 = @intFromFloat(@floor(cx - r - 1));
        while (x <= @as(i32, @intFromFloat(@ceil(cx + r + 1)))) : (x += 1) {
            const dx = @as(f32, @floatFromInt(x)) + 0.5 - cx;
            const dy = @as(f32, @floatFromInt(y)) + 0.5 - cy;
            const d = @sqrt(dx * dx + dy * dy);
            if (@abs(d - r) <= 0.5) self.put(x, y, c);
        }
    }
}

pub fn arc(self: Canvas, cx: f32, cy: f32, r: f32, from: f32, to: f32, c: u8) void {
    const steps: usize = @intFromFloat(@ceil(@abs(to - from) * r * 2));
    for (0..steps + 1) |i| {
        const share = @as(f32, @floatFromInt(i)) / @as(f32, @floatFromInt(@max(steps, 1)));
        const t = from + (to - from) * share;
        const x: i32 = @intFromFloat(@floor(cx + @cos(t) * r));
        const y: i32 = @intFromFloat(@floor(cy + @sin(t) * r));
        self.put(x, y, c);
    }
}

pub fn blit(self: Canvas, from: Canvas, x: i32, y: i32) void {
    for (0..from.h) |j| for (0..from.w) |i| {
        const c = from.px[j * from.w + i];
        if (c != clear) self.put(x + @as(i32, @intCast(i)), y + @as(i32, @intCast(j)), c);
    };
}

pub fn replace(self: Canvas, from: u8, to: u8) void {
    for (self.px) |*p| if (p.* == from) {
        p.* = to;
    };
}
