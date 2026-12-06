//! px turn, rot and outline: grid turns, rotsprite and outline commands

const std = @import("std");
const cli = @import("../cli.zig");
const draw = @import("../draw.zig");
const Grid = @import("../Grid.zig");
const Ctx = @import("Ctx.zig");

pub fn turn_command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    if (words.len != 2) return error.Usage;
    const t = try cli.choice(Grid.Turn, words[1]);
    try Grid.print(out, try Grid.turned(ctx.arena, try ctx.grid_file(words[0]), t));
}

pub fn rot_command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    if (words.len != 2 and words.len != 4) return error.Usage;
    const grid = try ctx.grid_file(words[0]);
    const deg = try cli.float(f32, words[1]);
    const center_x: f32 = @as(f32, @floatFromInt(grid.w)) / 2;
    const center_y: f32 = @as(f32, @floatFromInt(grid.h)) / 2;
    const pivot_x = if (words.len == 4) try cli.float(f32, words[2]) else center_x;
    const pivot_y = if (words.len == 4) try cli.float(f32, words[3]) else center_y;
    try Grid.print(out, try draw.rotate(ctx.arena, grid, deg, pivot_x, pivot_y));
}

pub fn outline_command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    if (words.len < 1) return error.Usage;
    const grid = try ctx.grid_file(words[0]);
    const selective = words.len > 1 and std.mem.eql(u8, words[1], "selective");
    try Grid.print(out, try draw.outline(ctx.arena, grid, selective));
}
