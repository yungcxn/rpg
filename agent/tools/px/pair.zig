//! px pair and diff: critic pictures and changed px against a base

const std = @import("std");
const pair_lib = @import("../pair.zig");
const Ctx = @import("Ctx.zig");

pub fn pair_command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    if (words.len != 1) return error.Usage;
    try pair_lib.run_pair(ctx.io, ctx.arena, out, words[0]);
}

pub fn diff_command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    if (!try pair_lib.run_diff(ctx.io, ctx.arena, out, words)) {
        out.flush() catch {};
        std.process.exit(1);
    }
}
