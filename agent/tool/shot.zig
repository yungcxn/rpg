//! shot: a finished step's images for the work history, native frames cropped and joined

const std = @import("std");
const image = @import("image");
const shell = @import("shell.zig");
const history = @import("work/history.zig");

const usage =
    \\usage: zig build shot -- <id> [--fps <n>] <png>[@x,y,w,h]..
    \\  writes the step's images to agent/history for work done --shot, prints each path:
    \\  without --fps each png is a still, <id>-<n>.png; with it the pngs are one clip's
    \\  frames (2 to 16 of one size, only where motion is the point), joined side by side
    \\  into <id>-<n>-<frames>f<fps>.png. @x,y,w,h crops a frame to its subject. Frames come
    \\  from ctl --launch --headless shot (320x180, one image px an art px); a bigger one or
    \\  one scaled up is refused, never scaled down. Indexed png when 256 colors or fewer, else rgba
    \\
;

pub fn main(init: std.process.Init) !void {
    run(init) catch |err| return shell.end(err, usage);
}

fn run(init: std.process.Init) !void {
    const io = init.io;
    const gpa = init.arena.allocator();
    const args = try init.minimal.args.toSlice(gpa);
    if (shell.asks_help(args)) return error.Help;
    if (args.len < 3) return error.Usage;
    const id = args[1];
    var fps: u32 = 0;
    var inputs = args[2..];
    if (std.mem.eql(u8, inputs[0], "--fps")) {
        if (inputs.len < 2) return error.Usage;
        fps = try std.fmt.parseInt(u32, inputs[1], 10);
        inputs = inputs[2..];
    }
    const frames = try gpa.alloc(image.Rgba, inputs.len);
    for (inputs, frames) |input, *frame| frame.* = try frame_of(io, gpa, input);

    const root = std.Io.Dir.cwd();
    try root.createDirPath(io, history.history_dir);
    var number = try history.next_number(io, root, id);
    if (fps == 0) {
        for (frames) |frame| {
            try write(io, gpa, root, .{ .id = id, .number = number }, frame);
            number += 1;
        }
        return;
    }
    const clip: history.Image = .{
        .id = id,
        .number = number,
        .frames = @intCast(frames.len),
        .fps = fps,
    };
    try write(io, gpa, root, clip, try strip(gpa, frames));
}

// a png, cropped by its @x,y,w,h, no bigger than a native frame
fn frame_of(io: std.Io, gpa: std.mem.Allocator, input: []const u8) !image.Rgba {
    const at = std.mem.indexOfScalar(u8, input, '@');
    const whole = try image.file.read_png(io, gpa, input[0 .. at orelse input.len]);
    const frame = if (at) |i| try crop(gpa, whole, input[i + 1 ..]) else whole;
    const fault = try oversize(gpa, .{ frame.w, frame.h }) orelse try upscaled(gpa, whole);
    if (fault) |text| {
        std.debug.print("{s}: {s}\n", .{ input, text });
        return error.Failed;
    }
    return frame;
}

/// why a frame's size is not the game's own low resolution, null when it is
pub fn oversize(gpa: std.mem.Allocator, size: [2]u32) !?[]const u8 {
    const w, const h = size;
    const native_w, const native_h = history.max_frame;
    if (w <= native_w and h <= native_h) return null;
    const scale = w / native_w;
    if (scale > 1 and w == native_w * scale and h == native_h * scale) {
        const say = "{d}x{d}, a {d}x scaled frame: shoot it native, {d}x{d}";
        return try std.fmt.allocPrint(gpa, say, .{ w, h, scale, native_w, native_h });
    }
    const say = "{d}x{d}, past the native {d}x{d}";
    return try std.fmt.allocPrint(gpa, say, .{ w, h, native_w, native_h });
}

/// why an image is no native art: every square block of 2x2 px or more is one color; null when
/// it is, and for an image of one color
pub fn upscaled(gpa: std.mem.Allocator, img: image.Rgba) !?[]const u8 {
    const pixels = std.mem.bytesAsSlice([4]u8, img.px);
    for (pixels) |px| {
        if (!std.mem.eql(u8, &px, &pixels[0])) break;
    } else return null;
    // a bigger whole scale is a multiple of one of these
    for ([_]u32{ 2, 3, 5, 7 }) |scale| if (is_scaled(img, scale)) {
        const say = "scaled up {d}x: every {d}x{d} block is one color, one image px is one art px";
        return try std.fmt.allocPrint(gpa, say, .{ scale, scale, scale });
    };
    return null;
}

fn is_scaled(img: image.Rgba, scale: u32) bool {
    if (img.w % scale != 0 or img.h % scale != 0) return false;
    for (0..img.h) |y| for (0..img.w) |x| {
        const corner = img.at(x - x % scale, y - y % scale);
        if (!std.mem.eql(u8, img.at(x, y), corner)) return false;
    };
    return true;
}

fn crop(gpa: std.mem.Allocator, whole: image.Rgba, text: []const u8) !image.Rgba {
    var rect: [4]u32 = undefined;
    var parts = std.mem.splitScalar(u8, text, ',');
    for (&rect) |*n| n.* = try std.fmt.parseInt(u32, parts.next() orelse return error.Usage, 10);
    if (parts.next() == null) if (try cut(gpa, whole, rect)) |part| return part;
    std.debug.print("crop {s}: outside the {d}x{d} frame\n", .{ text, whole.w, whole.h });
    return error.Failed;
}

/// the part of an image a rect (x, y, w, h) holds, null when it is empty or reaches outside
pub fn cut(gpa: std.mem.Allocator, whole: image.Rgba, rect: [4]u32) !?image.Rgba {
    const x, const y, const w, const h = rect;
    const inside = w != 0 and h != 0 and w <= whole.w and h <= whole.h and
        x <= whole.w - w and y <= whole.h - h;
    if (!inside) return null;
    const out: image.Rgba = .{ .w = w, .h = h, .px = try gpa.alloc(u8, w * h * 4) };
    for (0..h) |row| {
        const from = whole.px[((y + row) * whole.w + x) * 4 ..][0 .. w * 4];
        @memcpy(out.px[row * w * 4 ..][0 .. w * 4], from);
    }
    return out;
}

// a clip's frames side by side
fn strip(gpa: std.mem.Allocator, frames: []const image.Rgba) !image.Rgba {
    const count: u32 = @intCast(frames.len);
    if (count < history.clip_frames[0] or count > history.clip_frames[1]) {
        std.debug.print("a clip has 2 to 16 frames, not {d}\n", .{count});
        return error.Failed;
    }
    return try join(gpa, frames, count) orelse {
        std.debug.print("a clip's frames share one size, the first is {d}x{d}\n", .{
            frames[0].w, frames[0].h,
        });
        return error.Failed;
    };
}

/// frames in rows of `cols` cells, the last row's rest clear; null when their sizes differ
pub fn join(gpa: std.mem.Allocator, frames: []const image.Rgba, cols: u32) !?image.Rgba {
    const w = frames[0].w;
    const h = frames[0].h;
    const rows = std.math.divCeil(u32, @intCast(frames.len), cols) catch unreachable;
    const out: image.Rgba = .{
        .w = w * cols,
        .h = h * rows,
        .px = try gpa.alloc(u8, w * cols * h * rows * 4),
    };
    @memset(out.px, 0);
    const row_bytes = w * 4;
    for (frames, 0..) |frame, i| {
        if (frame.w != w or frame.h != h) return null;
        for (0..h) |row| {
            const y = i / cols * h + row;
            const to = out.px[(y * out.w + i % cols * w) * 4 ..][0..row_bytes];
            @memcpy(to, frame.px[row * row_bytes ..][0..row_bytes]);
        }
    }
    return out;
}

/// a png as small as it gets: indexed when 256 colors or fewer, else rgba
pub fn encode(gpa: std.mem.Allocator, img: image.Rgba) ![]const u8 {
    return try image.png.encode_indexed(gpa, img) orelse try image.png.encode(gpa, img);
}

fn write(
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    named: history.Image,
    img: image.Rgba,
) !void {
    const bytes = try encode(gpa, img);
    const name = try history.image_name(gpa, named);
    const path = try std.fs.path.join(gpa, &.{ history.history_dir, name });
    try root.writeFile(io, .{ .sub_path = path, .data = bytes });
    var buf: [256]u8 = undefined;
    var stdout = std.Io.File.stdout().writerStreaming(io, &buf);
    try stdout.interface.print("{s} {d} KB\n", .{ path, (bytes.len + 1023) / 1024 });
    try stdout.interface.flush();
}

test "crop and strip: the px land where they belong" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    var px: [4 * 3 * 4]u8 = undefined;
    for (0..12) |i| px[i * 4 ..][0..4].* = .{ @intCast(i), 0, 0, 255 };
    const whole: image.Rgba = .{ .w = 4, .h = 3, .px = &px };
    const part = try crop(gpa, whole, "1,1,2,2");
    try std.testing.expectEqual(5, part.at(0, 0)[0]);
    try std.testing.expectEqual(10, part.at(1, 1)[0]);
    try std.testing.expectError(error.Failed, crop(gpa, whole, "3,0,2,1"));
    const joined = try strip(gpa, &.{ part, part, part });
    try std.testing.expectEqual(6, joined.w);
    try std.testing.expectEqual(9, joined.at(4, 1)[0]);
    try std.testing.expectError(error.Failed, strip(gpa, &.{part}));
    try std.testing.expectError(error.Failed, strip(gpa, &.{ part, whole }));
}

test "join wraps into rows" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    var px: [3][4]u8 = .{ .{ 1, 0, 0, 255 }, .{ 2, 0, 0, 255 }, .{ 3, 0, 0, 255 } };
    var frames: [3]image.Rgba = undefined;
    for (&frames, &px) |*frame, *one| frame.* = .{ .w = 1, .h = 1, .px = one };
    const rows = (try join(arena.allocator(), &frames, 2)).?;
    try std.testing.expectEqual([2]u32{ 2, 2 }, .{ rows.w, rows.h });
    try std.testing.expectEqual(3, rows.at(0, 1)[0]);
    try std.testing.expectEqual(0, rows.at(1, 1)[3]);
}

test "a frame past the native size or scaled up is named" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    try std.testing.expectEqual(null, try oversize(gpa, .{ 320, 180 }));
    try std.testing.expect(std.mem.indexOf(u8, (try oversize(gpa, .{ 640, 360 })).?, "2x") != null);
    try std.testing.expect(try oversize(gpa, .{ 321, 20 }) != null);

    var px: [36 * 4]u8 = undefined;
    const img: image.Rgba = .{ .w = 6, .h = 6, .px = &px };
    for ([_]u32{ 2, 3 }) |scale| {
        for (0..36) |i| {
            const block = i / 6 / scale * 6 + i % 6 / scale;
            img.at(i % 6, i / 6).* = .{ @intCast(block), 0, 0, 255 };
        }
        try std.testing.expect(try upscaled(gpa, img) != null);
    }
    img.at(5, 5)[1] = 9;
    try std.testing.expectEqual(null, try upscaled(gpa, img));
    @memset(&px, 7);
    try std.testing.expectEqual(null, try upscaled(gpa, img));
}
