//! checks the offscreen frame equals the window's frame, pixel for pixel

// FIXME: the first sentence repeats the //! line; parse_ppm is the second ppm reader (px/shot.zig
// ppm_crop): src/game/main.zig FIXME, shots as png, drops both
// same_frame: the offscreen frame equals the window's frame, pixel for pixel. Runs
// tests/live/same_frame.txt once in a window (ctl --float, on the real gpu) and once
// offscreen at the size the window really got, compares both ppm files, exit 1 on a
// difference. Needs a display: run it by hand after render path changes, not in the gate.
// usage: zig run agent/tools/same_frame.zig -- [--driver <icd json>]
//   --driver: both runs on that vulkan driver (VK_DRIVER_FILES), e.g. lavapipe
const std = @import("std");
const Io = std.Io;

const script = "@tests/live/same_frame.txt";
const shot_path = ".zig-cache/same_frame.ppm";
const window_copy = ".zig-cache/same_frame_window.ppm";
const offscreen_copy = ".zig-cache/same_frame_offscreen.ppm";
const ctl = [_][]const u8{ "zig", "run", "agent/tools/ctl.zig", "--", "--launch" };

const Ppm = struct { w: u32, h: u32, pixels: []const u8 };

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);
    var env = try init.environ_map.clone(arena);
    if (args.len > 2 and std.mem.eql(u8, args[1], "--driver")) {
        try env.put("VK_DRIVER_FILES", args[2]);
    }

    var out_buf: [1024]u8 = undefined;
    var stdout = Io.File.stdout().writer(io, &out_buf);
    const out = &stdout.interface;
    defer out.flush() catch {};

    try run_ctl(io, arena, &env, &.{"--float"});
    try Io.Dir.cwd().rename(shot_path, Io.Dir.cwd(), window_copy, io);
    const window = try read_ppm(io, arena, window_copy);

    const size = try std.fmt.allocPrint(arena, "{d}x{d}", .{ window.w, window.h });
    try run_ctl(io, arena, &env, &.{ "--offscreen", "--size", size });
    try Io.Dir.cwd().rename(shot_path, Io.Dir.cwd(), offscreen_copy, io);
    const offscreen = try read_ppm(io, arena, offscreen_copy);

    const differing = differing_pixels(window, offscreen);
    try out.print("same_frame: window {d}x{d} offscreen {d}x{d} differing pixels {?d}\n", .{
        window.w, window.h, offscreen.w, offscreen.h, differing,
    });
    if (differing != 0) std.process.exit(1);
}

fn run_ctl(
    io: Io,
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

fn read_ppm(io: Io, arena: std.mem.Allocator, path: []const u8) !Ppm {
    const bytes = try Io.Dir.cwd().readFileAlloc(io, path, arena, .unlimited);
    return parse_ppm(bytes);
}

fn parse_ppm(bytes: []const u8) !Ppm {
    var lines = std.mem.splitScalar(u8, bytes, '\n');
    if (!std.mem.eql(u8, lines.next() orelse return error.BadPpm, "P6")) return error.BadPpm;
    var size = std.mem.tokenizeScalar(u8, lines.next() orelse return error.BadPpm, ' ');
    const w = try std.fmt.parseInt(u32, size.next() orelse return error.BadPpm, 10);
    const h = try std.fmt.parseInt(u32, size.next() orelse return error.BadPpm, 10);
    _ = lines.next() orelse return error.BadPpm;
    const rest = lines.rest();
    if (rest.len != @as(usize, w) * h * 3) return error.BadPpm;
    return .{ .w = w, .h = h, .pixels = rest };
}

// null when the sizes differ
fn differing_pixels(a: Ppm, b: Ppm) ?u32 {
    if (a.w != b.w or a.h != b.h) return null;
    var count: u32 = 0;
    var i: usize = 0;
    while (i < a.pixels.len) : (i += 3) {
        if (!std.mem.eql(u8, a.pixels[i..][0..3], b.pixels[i..][0..3])) count += 1;
    }
    return count;
}

test "ppm parse and compare" {
    const t = std.testing;
    const a = try parse_ppm("P6\n2 1\n255\n\x01\x02\x03\x04\x05\x06");
    const same = try parse_ppm("P6\n2 1\n255\n\x01\x02\x03\x04\x05\x06");
    const other = try parse_ppm("P6\n2 1\n255\n\x01\x02\x03\x04\x05\x07");
    const wider = try parse_ppm("P6\n1 2\n255\n\x01\x02\x03\x04\x05\x06");
    try t.expectEqual(@as(?u32, 0), differing_pixels(a, same));
    try t.expectEqual(@as(?u32, 1), differing_pixels(a, other));
    try t.expectEqual(@as(?u32, null), differing_pixels(a, wider));
    try t.expectError(error.BadPpm, parse_ppm("P6\n2 1\n255\n\x01"));
}
