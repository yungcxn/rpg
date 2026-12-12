//! a px command: its name, its arguments, its help and what runs it

const std = @import("std");
const Ctx = @import("Ctx.zig");

name: []const u8,
args: []const u8,
help: []const u8,
run: *const fn (*Ctx, *std.Io.Writer, []const []const u8) anyerror!void,
