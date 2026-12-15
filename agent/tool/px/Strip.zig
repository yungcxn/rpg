//! a png strip of equal cells (any rgba): the frames px pair, diff and churn read

const std = @import("std");
const png = @import("png");
const shell = @import("../shell.zig");
const image = @import("image");

const Strip = @This();

img: png.Rgba,
cw: u32,
ch: u32,

pub fn frames(s: Strip) u32 {
    return (s.img.w / s.cw) * (s.img.h / s.ch);
}

pub fn px(s: Strip, k: u32, x: u32, y: u32) [4]u8 {
    const per_row = s.img.w / s.cw;
    return s.img.at((k % per_row) * s.cw + x, (k / per_row) * s.ch + y).*;
}

pub fn same(a: Strip, ka: u32, b: Strip, kb: u32) bool {
    for (0..a.ch) |y| for (0..a.cw) |x| {
        const xx: u32 = @intCast(x);
        const yy: u32 = @intCast(y);
        if (!std.mem.eql(u8, &a.px(ka, xx, yy), &b.px(kb, xx, yy))) return false;
    };
    return true;
}

pub fn load(io: std.Io, gpa: std.mem.Allocator, path: []const u8, cell: []const u8) !Strip {
    const cw, const ch = shell.size(u32, cell) catch return error.Cell;
    const img = try image.file.read_png(io, gpa, path);
    if (cw == 0 or ch == 0 or img.w < cw or img.h < ch) return error.Cell;
    return .{ .img = img, .cw = cw, .ch = ch };
}

/// a strip of grey frames (a test's strip: one byte a px)
pub fn gray(gpa: std.mem.Allocator, cells: []const []const u8, cw: u32, ch: u32) !Strip {
    const w: u32 = cw * @as(u32, @intCast(cells.len));
    const img: png.Rgba = .{ .w = w, .h = ch, .px = try gpa.alloc(u8, w * ch * 4) };
    for (cells, 0..) |f, k| for (0..ch) |y| for (0..cw) |x| {
        const v = f[y * cw + x];
        img.at(k * cw + x, y).* = .{ v, v, v, 255 };
    };
    return .{ .img = img, .cw = cw, .ch = ch };
}
