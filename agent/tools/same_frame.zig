//! checks the offscreen frame equals the window's frame, pixel for pixel

// one encoder writes both shots, so equal pixels are equal bytes
const std = @import("std");
const shell = @import("shell.zig");

const usage =
    \\usage: zig run agent/tools/same_frame.zig -- [--driver <icd json>]
    \\  runs tests/ctl/same_frame.txt once in a window (ctl --float, the real gpu) and once
    \\  offscreen at the size the window got, compares both png shots; exit 1 on a difference
    \\  (px diff shows where); needs a display: by hand after render path changes, not in the gate
    \\  --driver: both runs on that vulkan driver (VK_DRIVER_FILES), e.g. lavapipe
    \\
;

const script = "@tests/ctl/same_frame.txt";
const shot_path = ".zig-cache/same_frame.png";
const window_copy = ".zig-cache/same_frame_window.png";
const offscreen_copy = ".zig-cache/same_frame_offscreen.png";
const ctl = [_][]const u8{ "zig", "run", "agent/tools/ctl.zig", "--", "--launch" };

const Shot = struct { w: u32, h: u32, bytes: []const u8 };
// a png's signature, then its IHDR chunk's length and name: width and height follow
const size_at = 16;

pub fn main(init: std.process.Init) !void {
    run(init) catch |err| return shell.end(err, usage);
}

fn run(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    if (shell.asks_help(args)) return error.Help;
    var env = try init.environ_map.clone(arena);
    if (args.len > 2 and std.mem.eql(u8, args[1], "--driver")) {
        try env.put("VK_DRIVER_FILES", args[2]);
    }

    var out_buf: [1024]u8 = undefined;
    var stdout = std.Io.File.stdout().writerStreaming(io, &out_buf);
    const out = &stdout.interface;
    defer out.flush() catch {};

    try run_ctl(io, arena, &env, &.{"--float"});
    try std.Io.Dir.cwd().rename(shot_path, std.Io.Dir.cwd(), window_copy, io);
    const window = try read_shot(io, arena, window_copy);

    const size = try std.fmt.allocPrint(arena, "{d}x{d}", .{ window.w, window.h });
    try run_ctl(io, arena, &env, &.{ "--offscreen", "--size", size });
    try std.Io.Dir.cwd().rename(shot_path, std.Io.Dir.cwd(), offscreen_copy, io);
    const offscreen = try read_shot(io, arena, offscreen_copy);

    const same = std.mem.eql(u8, window.bytes, offscreen.bytes);
    const verdict = if (same) "same pixels" else "differ (px diff " ++ window_copy ++ " " ++
        offscreen_copy ++ ")";
    try out.print("same_frame: window {d}x{d} offscreen {d}x{d} {s}\n", .{
        window.w, window.h, offscreen.w, offscreen.h, verdict,
    });
    if (!same) return error.Failed;
}

fn run_ctl(
    io: std.Io,
    arena: std.mem.Allocator,
    env: *const std.process.Environ.Map,
    mode: []const []const u8,
) !void {
    var argv: std.ArrayList([]const u8) = .empty;
    try argv.appendSlice(arena, &ctl);
    try argv.appendSlice(arena, mode);
    try argv.append(arena, script);
    const result = try std.process.run(arena, io, .{ .argv = argv.items, .environ_map = env });
    if (result.term != .exited or result.term.exited != 0) {
        std.log.err("ctl failed:\n{s}\n{s}", .{ result.stdout, result.stderr });
        return error.CtlFailed;
    }
}

fn read_shot(io: std.Io, arena: std.mem.Allocator, path: []const u8) !Shot {
    return parse_shot(try std.Io.Dir.cwd().readFileAlloc(io, path, arena, .unlimited));
}

fn parse_shot(bytes: []const u8) !Shot {
    const signature = "\x89PNG\r\n\x1a\n";
    if (bytes.len < size_at + 8 or !std.mem.startsWith(u8, bytes, signature)) return error.NotPng;
    const w = std.mem.readInt(u32, bytes[size_at..][0..4], .big);
    const h = std.mem.readInt(u32, bytes[size_at + 4 ..][0..4], .big);
    return .{ .w = w, .h = h, .bytes = bytes };
}

test "a shot's size from its png header" {
    const t = std.testing;
    const head = "\x89PNG\r\n\x1a\n\x00\x00\x00\x0dIHDR\x00\x00\x05\x00\x00\x00\x02\xd0";
    const shot = try parse_shot(head);
    try t.expectEqual(@as(u32, 1280), shot.w);
    try t.expectEqual(@as(u32, 720), shot.h);
    try t.expectError(error.NotPng, parse_shot("P6\n2 1\n255\n\x01\x02\x03\x04\x05\x06"));
}
