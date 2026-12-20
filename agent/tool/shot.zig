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
    \\  from ctl --launch --headless shot (320x180, one image px an art px); a bigger one is
    \\  refused, never scaled. Indexed png when 256 colors or fewer, else rgba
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
    if (frame.w > history.max_frame[0] or frame.h > history.max_frame[1]) {
        std.debug.print("{s}: {d}x{d}, past {d}x{d}\n", .{
            input, frame.w, frame.h, history.max_frame[0], history.max_frame[1],
        });
        return error.Failed;
    }
    return frame;
}

fn crop(gpa: std.mem.Allocator, whole: image.Rgba, rect: []const u8) !image.Rgba {
    var numbers: [4]u32 = undefined;
    var parts = std.mem.splitScalar(u8, rect, ',');
    for (&numbers) |*n| n.* = try std.fmt.parseInt(u32, parts.next() orelse return error.Usage, 10);
    const x, const y, const w, const h = numbers;
    const inside = w != 0 and h != 0 and w <= whole.w and h <= whole.h and
        x <= whole.w - w and y <= whole.h - h;
    if (parts.next() != null or !inside) {
        std.debug.print("crop {s}: outside the {d}x{d} frame\n", .{ rect, whole.w, whole.h });
        return error.Failed;
    }
    const out: image.Rgba = .{ .w = w, .h = h, .px = try gpa.alloc(u8, w * h * 4) };
    for (0..h) |row| {
        const from = whole.px[((y + row) * whole.w + x) * 4 ..][0 .. w * 4];
        @memcpy(out.px[row * w * 4 ..][0 .. w * 4], from);
    }
    return out;
}

// the frames side by side, all of one size
fn strip(gpa: std.mem.Allocator, frames: []const image.Rgba) !image.Rgba {
    const count: u32 = @intCast(frames.len);
    if (count < history.clip_frames[0] or count > history.clip_frames[1]) {
        std.debug.print("a clip has 2 to 16 frames, not {d}\n", .{count});
        return error.Failed;
    }
    const w = frames[0].w;
    const h = frames[0].h;
    for (frames) |frame| if (frame.w != w or frame.h != h) {
        std.debug.print("a clip's frames share one size: {d}x{d} and {d}x{d}\n", .{
            w, h, frame.w, frame.h,
        });
        return error.Failed;
    };
    const out: image.Rgba = .{ .w = w * count, .h = h, .px = try gpa.alloc(u8, w * count * h * 4) };
    const row_bytes = w * 4;
    for (frames, 0..) |frame, i| for (0..h) |row| {
        const to = out.px[(row * out.w + i * w) * 4 ..][0..row_bytes];
        @memcpy(to, frame.px[row * row_bytes ..][0..row_bytes]);
    };
    return out;
}

fn write(
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    named: history.Image,
    img: image.Rgba,
) !void {
    const bytes = try image.png.encode_indexed(gpa, img) orelse try image.png.encode(gpa, img);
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
