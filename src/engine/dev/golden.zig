//! golden frames against their image and render input: check, bless, capture, replay, shots

const std = @import("std");
const builtin = @import("builtin");
const png = @import("png");
const capture = @import("engine:dev/capture.zig");
const draw = @import("engine:draw.zig");
const Renderer = @import("engine:Renderer.zig");

const bytes_per_pixel = 4;
const opaque_alpha = 255;
const dim_divisor = 4;

pub const Result = struct {
    // pixels that differ in any channel, the largest channel difference
    changed: u32,
    max_delta: u8,
    same_size: bool,
};

fn compare(
    want_rgba: []const u8,
    want_size: [2]u32,
    bgra: []const u8,
    size: [2]u32,
) Result {
    if (want_size[0] != size[0] or want_size[1] != size[1]) {
        return .{ .changed = size[0] * size[1], .max_delta = 255, .same_size = false };
    }

    var result: Result = .{ .changed = 0, .max_delta = 0, .same_size = true };
    var byte: usize = 0;
    while (byte + bytes_per_pixel <= bgra.len) : (byte += bytes_per_pixel) {
        const got = [3]u8{ bgra[byte + 2], bgra[byte + 1], bgra[byte] };
        var delta: u8 = 0;
        for (got, want_rgba[byte..][0..3]) |have, want| {
            delta = @max(delta, if (have > want) have - want else want - have);
        }
        result.changed += @intFromBool(delta > 0);
        result.max_delta = @max(result.max_delta, delta);
    }
    return result;
}

// the frame as opaque rgba (what a golden file holds)
fn to_rgba(bgra: []const u8, out: []u8) void {
    var byte: usize = 0;
    while (byte + bytes_per_pixel <= bgra.len) : (byte += bytes_per_pixel) {
        out[byte..][0..4].* = .{ bgra[byte + 2], bgra[byte + 1], bgra[byte], opaque_alpha };
    }
}

// the frame at a quarter brightness, pixels that differ from `want_rgba` in red
pub fn diff(want_rgba: []const u8, bgra: []const u8, out: []u8) void {
    to_rgba(bgra, out);
    var byte: usize = 0;
    while (byte + bytes_per_pixel <= out.len) : (byte += bytes_per_pixel) {
        const same = std.mem.eql(u8, out[byte..][0..3], want_rgba[byte..][0..3]);
        out[byte..][0..3].* = if (same) .{
            out[byte] / dim_divisor,
            out[byte + 1] / dim_divisor,
            out[byte + 2] / dim_divisor,
        } else .{ 255, 0, 0 };
    }
}

// where a game keeps its golden images (<images>/<name>.png) and their render input
// (<frames>/<name>.bin); a failed check writes what it got and its diff under out_dir
pub const Dirs = struct { images: []const u8, frames: []const u8 };
const out_dir = ".zig-cache/golden";
const replay_tries = 4;

// check holds a frame against its golden; bless rewrites image and capture; capture rewrites
// the capture only where the image still matches
pub const Write = enum { check, bless, capture };
pub const Setup = struct { view: [2]f32, assets: capture.Assets, dirs: Dirs };

// the frame as a png (a ctl shot)
pub fn write_png(io: std.Io, path: []const u8, pixels: draw.Pixels) !void {
    var arena_state: std.heap.ArenaAllocator = .init(std.heap.page_allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const rgba = try arena.alloc(u8, pixels.bgra.len);
    to_rgba(pixels.bgra, rgba);
    const data = try png.encode(arena, .{ .w = pixels.w, .h = pixels.h, .px = rgba });
    try std.Io.Dir.cwd().writeFile(io, .{ .sub_path = path, .data = data });
}

// the reply line for golden `name`: ok, written, or fail with the image and capture findings
pub fn check(
    io: std.Io,
    name: []const u8,
    pixels: draw.Pixels,
    drawn: draw.Frame,
    setup: Setup,
    write: Write,
    buf: []u8,
) []const u8 {
    var arena_state: std.heap.ArenaAllocator = .init(std.heap.page_allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    return check_reply(io, arena, name, pixels, drawn, setup, write, buf) catch |err|
        std.fmt.bufPrint(buf, "err golden {s}: {s}", .{ name, @errorName(err) }) catch "err golden";
}

fn check_reply(
    io: std.Io,
    arena: std.mem.Allocator,
    name: []const u8,
    pixels: draw.Pixels,
    drawn: draw.Frame,
    setup: Setup,
    write: Write,
    buf: []u8,
) ![]const u8 {
    const cwd = std.Io.Dir.cwd();
    const dirs = setup.dirs;
    const bytes = try capture.encode(arena, drawn, setup.view, setup.assets);
    const capture_path = try std.fmt.allocPrint(arena, "{s}/{s}.bin", .{ dirs.frames, name });
    if (write == .bless) {
        const path = try std.fmt.allocPrint(arena, "{s}/{s}.png", .{ dirs.images, name });
        try cwd.createDirPath(io, dirs.images);
        try cwd.createDirPath(io, dirs.frames);
        try write_png(io, path, pixels);
        try cwd.writeFile(io, .{ .sub_path = capture_path, .data = bytes });
        return std.fmt.bufPrint(buf, "ok golden {s} written", .{name});
    }

    const image = try image_check(io, arena, dirs, name, pixels);
    if (write == .capture and image == null) {
        try cwd.createDirPath(io, dirs.frames);
        try cwd.writeFile(io, .{ .sub_path = capture_path, .data = bytes });
        return std.fmt.bufPrint(buf, "ok golden {s} capture written", .{name});
    }

    var note: std.Io.Writer.Allocating = .init(arena);
    if (cwd.readFileAlloc(io, capture_path, arena, .unlimited)) |stored| {
        if (!std.mem.eql(u8, stored, bytes)) {
            try note.writer.writeAll("differs:");
            const want = try capture.decode(arena, stored);
            const got = try capture.decode(arena, bytes);
            try capture.diff(&want, &got, &note.writer);
        }
    } else |err| switch (err) {
        error.FileNotFound => try note.writer.writeAll("none"),
        else => return err,
    }

    const captured = note.written();
    if (image == null and captured.len == 0) return std.fmt.bufPrint(buf, "ok golden {s}", .{name});
    return std.fmt.bufPrint(buf, "fail golden {s} image={s} capture={s}", .{
        name,
        image orelse "same",
        if (captured.len == 0) "same" else captured,
    });
}

// null when the frame equals its golden image, else what changed and the got and diff paths
fn image_check(
    io: std.Io,
    arena: std.mem.Allocator,
    dirs: Dirs,
    name: []const u8,
    pixels: draw.Pixels,
) !?[]const u8 {
    const cwd = std.Io.Dir.cwd();
    const path = try std.fmt.allocPrint(arena, "{s}/{s}.png", .{ dirs.images, name });
    const bytes = cwd.readFileAlloc(io, path, arena, .unlimited) catch |err| switch (err) {
        error.FileNotFound => return try std.fmt.allocPrint(arena, "none (--bless " ++
            "writes {s})", .{path}),
        else => return err,
    };
    const want = try png.decode(arena, bytes);
    const result = compare(want.px, .{ want.w, want.h }, pixels.bgra, .{ pixels.w, pixels.h });
    if (result.changed == 0) return null;

    try cwd.createDirPath(io, out_dir);
    const stem = try std.fmt.allocPrint(arena, out_dir ++ "/{d}-{s}", .{
        process_id(), name,
    });
    const got_path = try std.fmt.allocPrint(arena, "{s}-got.png", .{stem});
    try write_png(io, got_path, pixels);

    var diff_path: []const u8 = "-";
    if (result.same_size) {
        const marked = try arena.alloc(u8, pixels.bgra.len);
        diff(want.px, pixels.bgra, marked);
        diff_path = try std.fmt.allocPrint(arena, "{s}-diff.png", .{stem});
        const data = try png.encode(arena, .{ .w = pixels.w, .h = pixels.h, .px = marked });
        try cwd.writeFile(io, .{ .sub_path = diff_path, .data = data });
    }
    return try std.fmt.allocPrint(arena, "changed={d} max_delta={d} got={s} diff={s}", .{
        result.changed, result.max_delta, got_path, diff_path,
    });
}

fn process_id() u32 {
    if (builtin.os.tag == .windows) return std.os.windows.GetCurrentProcessId();
    return @intCast(std.os.linux.getpid());
}

// every capture rendered again and held against its image: the reply line
pub fn replay(io: std.Io, renderer: *Renderer, setup: Setup, buf: []u8) []const u8 {
    var arena_state: std.heap.ArenaAllocator = .init(std.heap.page_allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const text = replay_all(io, arena, renderer, setup) catch |err|
        return std.fmt.bufPrint(buf, "err replay: {s}", .{@errorName(err)}) catch "err replay";
    const length = @min(text.len, buf.len);
    @memcpy(buf[0..length], text[0..length]);
    return buf[0..length];
}

fn replay_all(
    io: std.Io,
    arena: std.mem.Allocator,
    renderer: *Renderer,
    setup: Setup,
) ![]const u8 {
    const frames_dir = setup.dirs.frames;
    var dir = try std.Io.Dir.cwd().openDir(io, frames_dir, .{ .iterate = true });
    defer dir.close(io);

    var names: std.ArrayList([]const u8) = .empty;
    var entries = dir.iterate();
    while (try entries.next(io)) |entry| if (std.mem.endsWith(u8, entry.name, ".bin"))
        try names.append(arena, try arena.dupe(u8, entry.name[0 .. entry.name.len - 4]));
    if (names.items.len == 0) return std.fmt.allocPrint(arena, "fail replay: no captures " ++
        "in {s}", .{frames_dir});
    std.mem.sortUnstable([]const u8, names.items, {}, name_before);

    var fails: std.Io.Writer.Allocating = .init(arena);
    var failed: usize = 0;
    for (names.items) |name| {
        const why = try replay_one(io, arena, renderer, setup, dir, name) orelse continue;
        failed += 1;
        const brief = why[0 .. std.mem.indexOf(u8, why, " got=") orelse why.len];
        try fails.writer.print("; {s} {s}", .{ name, brief });
    }

    if (failed == 0) return std.fmt.allocPrint(arena, "ok replay {d} frames", .{names.items.len});
    return std.fmt.allocPrint(arena, "fail replay {d} of {d}{s} (got, diff: " ++
        out_dir ++ "/{d}-<name>-*.png)", .{
        failed, names.items.len, fails.written(), process_id(),
    });
}

fn replay_one(
    io: std.Io,
    arena: std.mem.Allocator,
    renderer: *Renderer,
    setup: Setup,
    dir: std.Io.Dir,
    name: []const u8,
) !?[]const u8 {
    const file = try std.fmt.allocPrint(arena, "{s}.bin", .{name});
    const bytes = try dir.readFileAlloc(io, file, arena, .unlimited);
    const captured = try capture.decode(arena, bytes);
    if (!std.meta.eql(captured.head.view, setup.view)) return "view (another window size)";
    if (!std.meta.eql(captured.head.assets, setup.assets)) {
        return "assets changed since the capture";
    }

    for (0..replay_tries) |_| {
        renderer.request_probe();
        try renderer.render(captured.to_frame());
        if (renderer.take_probe()) |_| {
            return image_check(io, arena, setup.dirs, name, renderer.last_frame());
        }
    }
    return "no frame";
}

fn name_before(_: void, left: []const u8, right: []const u8) bool {
    return std.mem.lessThan(u8, left, right);
}

test "compare counts changed pixels and the largest channel step" {
    const t = std.testing;
    const want = [_]u8{ 10, 20, 30, 255, 1, 2, 3, 255 };
    const same = [_]u8{ 30, 20, 10, 255, 3, 2, 1, 255 };
    try t.expectEqual(Result{ .changed = 0, .max_delta = 0, .same_size = true }, compare(
        &want,
        .{ 2, 1 },
        &same,
        .{ 2, 1 },
    ));
    const off = [_]u8{ 30, 20, 10, 255, 3, 9, 1, 255 };
    try t.expectEqual(Result{ .changed = 1, .max_delta = 7, .same_size = true }, compare(
        &want,
        .{ 2, 1 },
        &off,
        .{ 2, 1 },
    ));
    try t.expect(!compare(&want, .{ 2, 1 }, &off, .{ 1, 2 }).same_size);
}

test "diff marks changed pixels red and dims the rest" {
    const want = [_]u8{ 40, 80, 120, 255, 1, 2, 3, 255 };
    const got = [_]u8{ 120, 80, 40, 255, 3, 9, 1, 255 };
    var out: [8]u8 = undefined;
    diff(&want, &got, &out);
    try std.testing.expectEqualSlices(u8, &.{ 10, 20, 30, 255, 255, 0, 0, 255 }, &out);
}
