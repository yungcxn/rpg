//! a pane's picture: a numbered capture series or a png, native, cropped, joined into a strip

const std = @import("std");
const image = @import("image");
const Report = @import("Report.zig");
const Spec = @import("Spec.zig");
const tool_shot = @import("../shot.zig");

const Picture = @This();

img: image.Rgba,
cell: [2]u32,
frames: u32,
cols: u32,

// a wider strip wraps its frames into rows
const max_width = 8192;
// 29 px of a 28900 px frame got "literally no change visible" (the user)
const visible_px = 40;

pub const png_end = ".png";

/// what every pane of a tab is read with; one_row: a png among them, which holds one row
/// unless cols says otherwise
pub const Reader = struct {
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    report: *Report,
    one_row: bool,

    /// null when the pane's fault is reported
    pub fn read(self: Reader, pane: Spec.Pane, path: []const u8) !?Picture {
        const strip = if (std.mem.endsWith(u8, path, png_end))
            try self.read_png(pane, path) orelse return null
        else
            try self.read_series(pane, path) orelse return null;
        const cell = pane.set.cell orelse return strip;
        if (std.meta.eql(cell, strip.cell)) return strip;
        const say = "cell {d},{d}: the pane's frames are {d}x{d}";
        try self.report.fail(pane.line, say, .{
            cell[0], cell[1], strip.cell[0], strip.cell[1],
        });
        return null;
    }

    fn read_series(self: Reader, pane: Spec.Pane, path: []const u8) !?Picture {
        const report = self.report;
        const series = try self.find_series(path);
        if (series.len == 0) {
            const say = "{s}: no captures (<prefix>_<number>.png) there";
            try report.fail(pane.line, say, .{path});
            return null;
        }
        if (hole(series)) |i| {
            const say = "{s}: a capture is missing between {d} and {d}";
            try report.fail(pane.line, say, .{ path, series[i - 1].number, series[i].number });
            return null;
        }
        const from = pane.set.from orelse 0;
        const every = pane.set.every orelse 1;
        const there = if (from >= series.len) 0 else (series.len - from - 1) / every + 1;
        const count = pane.set.frames orelse @as(u32, @intCast(there));
        if (count > there or count == 0) {
            const say = "{s}: {d} captures, from {d} every {d} gives {d} frames, not {d}";
            try report.fail(pane.line, say, .{ path, series.len, from, every, there, count });
            return null;
        }
        // the whole frames are freed once cropped: a page reads a thousand
        var whole_arena: std.heap.ArenaAllocator = .init(self.gpa);
        defer whole_arena.deinit();
        const frames = try self.gpa.alloc(image.Rgba, count);
        for (frames, 0..) |*frame, i| {
            _ = whole_arena.reset(.retain_capacity);
            const file = series[from + i * every].path;
            const whole = self.decode(whole_arena.allocator(), file) catch |err| {
                try report.fail(pane.line, "{s}: {t}", .{ file, err });
                return null;
            };
            if (try self.not_native(pane, file, whole, .{ whole.w, whole.h })) return null;
            const rect = pane.set.crop orelse [4]u32{ 0, 0, whole.w, whole.h };
            frame.* = try tool_shot.cut(self.gpa, whole, rect) orelse {
                try self.fail_crop(pane, file, whole);
                return null;
            };
        }
        const cell = [2]u32{ frames[0].w, frames[0].h };
        const fitting = if (self.one_row) count else @min(count, max_width / cell[0]);
        const cols = pane.set.cols orelse fitting;
        const img = try tool_shot.join(self.gpa, frames, cols) orelse {
            try report.fail(pane.line, "{s}: captures of several sizes", .{path});
            return null;
        };
        return .{ .img = img, .cell = cell, .frames = count, .cols = cols };
    }

    // a strip by its cell (cell, or the crop's w,h), or one picture, cropped
    fn read_png(self: Reader, pane: Spec.Pane, path: []const u8) !?Picture {
        const report = self.report;
        const img = self.decode(self.gpa, path) catch |err| {
            try report.fail(pane.line, "{s}: {t}", .{ path, err });
            return null;
        };
        const whole = [2]u32{ img.w, img.h };
        const crop_size: ?[2]u32 = if (pane.set.crop) |crop| crop[2..4].* else null;
        const cell = pane.set.cell orelse crop_size orelse whole;
        if (try self.not_native(pane, path, img, cell)) return null;
        const cols = pane.set.cols orelse img.w / cell[0];
        if (cell[0] * cols == img.w and img.h % cell[1] == 0 and cols != 0) {
            const there = cols * (img.h / cell[1]);
            const from = pane.set.from orelse 0;
            const every = pane.set.every orelse 1;
            const left = if (from >= there) 0 else (there - from - 1) / every + 1;
            const frames = pane.set.frames orelse left;
            if (frames > left or frames == 0) {
                const say = "{s}: {d} frames of {d}x{d}, from {d} every {d} gives {d}, not {d}";
                try report.fail(pane.line, say, .{
                    path, there, cell[0], cell[1], from, every, left, frames,
                });
                return null;
            }
            if (from == 0 and every == 1)
                return .{ .img = img, .cell = cell, .frames = frames, .cols = cols };
            const taken = try self.gpa.alloc(image.Rgba, frames);
            for (taken, 0..) |*frame, i| {
                const n: u32 = @intCast(from + i * every);
                const rect = .{ n % cols * cell[0], n / cols * cell[1], cell[0], cell[1] };
                frame.* = (try tool_shot.cut(self.gpa, img, rect)).?;
            }
            const part = (try tool_shot.join(self.gpa, taken, frames)).?;
            return .{ .img = part, .cell = cell, .frames = frames, .cols = frames };
        }
        const picture = (pane.set.frames orelse 1) == 1 and
            try tool_shot.oversize(self.gpa, whole) == null;
        if (picture) if (pane.set.crop) |crop| {
            const part = try tool_shot.cut(self.gpa, img, crop) orelse {
                try self.fail_crop(pane, path, img);
                return null;
            };
            return .{ .img = part, .cell = crop[2..4].*, .frames = 1, .cols = 1 };
        };
        const say = "{s}: a {d}x{d} strip holds no {d} columns of {d}x{d} cells";
        try report.fail(pane.line, say, .{ path, img.w, img.h, cols, cell[0], cell[1] });
        return null;
    }

    fn decode(self: Reader, gpa: std.mem.Allocator, path: []const u8) !image.Rgba {
        return image.png.decode(gpa, try self.root.readFileAlloc(self.io, path, gpa, .unlimited));
    }

    fn not_native(
        self: Reader,
        pane: Spec.Pane,
        file: []const u8,
        img: image.Rgba,
        frame: [2]u32,
    ) !bool {
        const oversize = if (pane.set.drawn == null)
            try tool_shot.oversize(self.gpa, frame)
        else
            null;
        const fault = oversize orelse
            try tool_shot.upscaled(self.gpa, img) orelse return false;
        try self.report.fail(pane.line, "{s}: {s}", .{ file, fault });
        return true;
    }

    fn fail_crop(self: Reader, pane: Spec.Pane, file: []const u8, whole: image.Rgba) !void {
        const x, const y, const w, const h = pane.set.crop.?;
        const say = "{s}: crop {d},{d},{d},{d} is outside the {d}x{d} frame";
        try self.report.fail(pane.line, say, .{ file, x, y, w, h, whole.w, whole.h });
    }

    // the prefix's captures by number
    fn find_series(self: Reader, path: []const u8) ![]const Capture {
        const folder = std.fs.path.dirname(path) orelse ".";
        const prefix = if (std.mem.endsWith(u8, path, "/")) "" else std.fs.path.basename(path);
        const parent = if (prefix.len == 0) path else folder;
        var dir = self.root.openDir(self.io, parent, .{ .iterate = true }) catch return &.{};
        defer dir.close(self.io);
        var found: std.ArrayList(Capture) = .empty;
        var entries = dir.iterate();
        while (try entries.next(self.io)) |entry| {
            const number = capture_number(entry.name, prefix) orelse continue;
            const file = try std.fs.path.join(self.gpa, &.{ parent, entry.name });
            try found.append(self.gpa, .{ .number = number, .path = file });
        }
        std.mem.sort(Capture, found.items, {}, Capture.earlier);
        return found.items;
    }
};

const Capture = struct {
    number: u32,
    path: []const u8,

    fn earlier(_: void, a: Capture, b: Capture) bool {
        return a.number < b.number;
    }
};

// f_d and f_d_012.png give 12; f_1 is no prefix of f_123.png
fn capture_number(name: []const u8, prefix: []const u8) ?u32 {
    if (!std.mem.startsWith(u8, name, prefix) or !std.mem.endsWith(u8, name, png_end)) return null;
    if (name.len <= prefix.len + png_end.len) return null;
    var digits = name[prefix.len .. name.len - png_end.len];
    if (prefix.len > 0 and (digits[0] == '_' or digits[0] == '-')) {
        digits = digits[1..];
    } else if (prefix.len > 0 and std.ascii.isDigit(prefix[prefix.len - 1])) return null;
    for (digits) |c| if (!std.ascii.isDigit(c)) return null;
    return std.fmt.parseInt(u32, digits, 10) catch null;
}

// where the numbers stop going up by the first two's distance
fn hole(series: []const Capture) ?usize {
    if (series.len < 3) return null;
    const distance = series[1].number - series[0].number;
    for (series[2..], 2..) |capture, i| {
        if (capture.number - series[i - 1].number != distance) return i;
    }
    return null;
}

/// the frame least like the first, alone: a move at its fullest, as the strip rests at its start;
/// a frame changed nearly whole is a flash and shows nothing
pub fn fullest_frame(self: Picture, gpa: std.mem.Allocator) !image.Rgba {
    var fullest: usize = 0;
    var most_px: u32 = 0;
    const flash_px = self.cell[0] * self.cell[1] * 3 / 4;
    for (1..self.frames) |frame| {
        const changed_px = differing_px(self, frame, self, 0);
        if (changed_px <= most_px or changed_px > flash_px) continue;
        fullest = frame;
        most_px = changed_px;
    }
    return self.frame_alone(gpa, fullest);
}

pub fn frame_alone(self: Picture, gpa: std.mem.Allocator, frame: usize) !image.Rgba {
    const left, const top = self.corner(frame);
    const rect = [4]u32{ left, top, self.cell[0], self.cell[1] };
    return (try tool_shot.cut(gpa, self.img, rect)).?;
}

fn corner(self: Picture, frame: usize) [2]u32 {
    const at: u32 = @intCast(frame);
    return .{ at % self.cols * self.cell[0], at / self.cols * self.cell[1] };
}

fn differing_px(a: Picture, a_frame: usize, b: Picture, b_frame: usize) u32 {
    const a_left, const a_top = a.corner(a_frame);
    const b_left, const b_top = b.corner(b_frame);
    var count: u32 = 0;
    for (0..a.cell[1]) |y| for (0..a.cell[0]) |x| {
        const a_px = a.img.at(a_left + x, a_top + y);
        count += @intFromBool(!std.mem.eql(u8, a_px, b.img.at(b_left + x, b_top + y)));
    };
    return count;
}

/// how two panes of one tab differ, in words, null when the user can see it
pub fn faint_change(gpa: std.mem.Allocator, a: Picture, b: Picture) !?[]const u8 {
    var changed_frames: u32 = 0;
    var most_px: u32 = 0;
    for (0..a.frames) |frame| {
        const changed_px = differing_px(a, frame, b, frame);
        changed_frames += @intFromBool(changed_px > 0);
        most_px = @max(most_px, changed_px);
    }
    if (most_px == 0) return "are pixel identical";
    if (most_px < visible_px) {
        const say = "differ by {d} px in their most changed frame: nobody sees that";
        return try std.fmt.allocPrint(gpa, say, .{most_px});
    }
    if (changed_frames * 4 < a.frames) {
        const say = "differ in {d} of {d} frames: show only those, held";
        return try std.fmt.allocPrint(gpa, say, .{ changed_frames, a.frames });
    }
    return null;
}

const testing = std.testing;

fn test_frame(gpa: std.mem.Allocator, w: u32, h: u32, seed: u8) !image.Rgba {
    const img: image.Rgba = .{ .w = w, .h = h, .px = try gpa.alloc(u8, w * h * 4) };
    for (0..w * h) |i| {
        img.px[i * 4 ..][0..4].* = .{ @truncate(i), @truncate(i / 256), seed, 255 };
    }
    return img;
}

const TestDir = struct {
    arena: std.heap.ArenaAllocator,
    tmp: std.testing.TmpDir,
    report: Report,

    fn init(self: *TestDir) !void {
        self.arena = .init(testing.allocator);
        self.tmp = testing.tmpDir(.{ .iterate = true });
        self.report = .{ .gpa = self.arena.allocator(), .spec_path = "spec" };
    }

    fn deinit(self: *TestDir) void {
        self.tmp.cleanup();
        self.arena.deinit();
    }

    fn write(self: *TestDir, name: []const u8, img: image.Rgba) !void {
        const data = try tool_shot.encode(self.arena.allocator(), img);
        try self.tmp.dir.writeFile(testing.io, .{ .sub_path = name, .data = data });
    }

    fn read(self: *TestDir, name: []const u8, set: Spec.Settings) !?Picture {
        const reader: Reader = .{
            .io = testing.io,
            .gpa = self.arena.allocator(),
            .root = self.tmp.dir,
            .report = &self.report,
            .one_row = false,
        };
        const pane: Spec.Pane = .{
            .line = 7,
            .label = "now",
            .source = name,
            .text = "",
            .set = set,
        };
        return reader.read(pane, name);
    }

    // the read fails and its report names the line and holds the part
    fn refuses(self: *TestDir, name: []const u8, set: Spec.Settings, part: []const u8) !void {
        self.report.text.clearRetainingCapacity();
        try testing.expectEqual(null, try self.read(name, set));
        errdefer std.debug.print("no \"{s}\" in {s}", .{ part, self.report.text.items });
        try testing.expect(self.report.has("spec:7: ") and self.report.has(part));
    }
};

test "a series is taken by number, start, step and crop" {
    var dir: TestDir = undefined;
    try dir.init();
    defer dir.deinit();
    const gpa = dir.arena.allocator();
    for (0..11) |i| {
        const name = try std.fmt.allocPrint(gpa, "f_d_{d}.png", .{i});
        try dir.write(name, try test_frame(gpa, 20, 10, @intCast(i)));
    }
    try dir.write("f_dry_0.png", try test_frame(gpa, 20, 10, 99));
    const strip = (try dir.read("f_d", .{ .from = 4, .every = 3, .crop = .{ 5, 1, 6, 4 } })).?;
    try testing.expectEqual(.{ 3, 3, [2]u32{ 6, 4 } }, .{ strip.frames, strip.cols, strip.cell });
    try testing.expectEqual([4]u8{ 25, 0, 4, 255 }, strip.img.at(0, 0).*);
    try testing.expectEqual(10, strip.img.at(12, 0)[2]);

    try dir.refuses("f_d", .{ .from = 4, .frames = 8 }, "11 captures, from 4 every 1 gives 7");
    try dir.refuses("f_d", .{ .crop = .{ 15, 0, 6, 4 } }, "outside the 20x10 frame");
    try dir.refuses("f_x", .{}, "no captures");
    try dir.refuses("f_d", .{ .cell = .{ 8, 8 } }, "cell 8,8");
    try dir.tmp.dir.deleteFile(testing.io, "f_d_7.png");
    try dir.refuses("f_d", .{}, "missing between 6 and 8");
}

test "a capture that is not native is refused" {
    var dir: TestDir = undefined;
    try dir.init();
    defer dir.deinit();
    const gpa = dir.arena.allocator();
    try dir.write("big_0.png", try test_frame(gpa, 640, 360, 0));
    try dir.refuses("big", .{ .crop = .{ 0, 0, 20, 20 } }, "a 2x scaled frame");
    const small = try test_frame(gpa, 8, 8, 0);
    const doubled = try test_frame(gpa, 16, 16, 0);
    for (0..16) |y| for (0..16) |x| {
        doubled.at(x, y).* = small.at(x / 2, y / 2).*;
    };
    try dir.write("up_0.png", doubled);
    try dir.refuses("up", .{}, "scaled up 2x");
    try dir.refuses("up_0.png", .{ .cell = .{ 8, 8 } }, "scaled up 2x");
}

test "a png is a strip by its cell, or one picture" {
    var dir: TestDir = undefined;
    try dir.init();
    defer dir.deinit();
    const gpa = dir.arena.allocator();
    try dir.write("strip.png", try test_frame(gpa, 400, 20, 0));
    const strip = (try dir.read("strip.png", .{ .crop = .{ 90, 40, 40, 20 } })).?;
    try testing.expectEqual(.{ 10, 10 }, .{ strip.frames, strip.cols });
    const rows = (try dir.read("strip.png", .{ .cell = .{ 40, 10 }, .frames = 15 })).?;
    try testing.expectEqual(.{ 15, 10 }, .{ rows.frames, rows.cols });
    const part_set: Spec.Settings = .{ .cell = .{ 40, 10 }, .from = 9, .every = 2, .frames = 4 };
    const part = (try dir.read("strip.png", part_set)).?;
    try testing.expectEqual(.{ 4, 4, 160 }, .{ part.frames, part.cols, part.img.w });
    try testing.expectEqual(strip.img.at(360, 0).*, part.img.at(0, 0).*);
    try testing.expectEqual(strip.img.at(40, 10).*, part.img.at(40, 0).*);
    const past: Spec.Settings = .{ .cell = .{ 40, 10 }, .from = 9, .frames = 12 };
    try dir.refuses("strip.png", past, "from 9 every 1 gives 11, not 12");
    try dir.refuses("strip.png", .{}, "past the native");
    const drawing = (try dir.read("strip.png", .{ .drawn = 1 })).?;
    try testing.expectEqual([2]u32{ 400, 20 }, drawing.cell);
    try dir.refuses("strip.png", .{ .cell = .{ 60, 20 } }, "holds no 6 columns");
    try dir.refuses("strip.png", .{ .cell = .{ 40, 20 }, .frames = 11 }, "10 frames of 40x20");
    try dir.refuses("gone.png", .{}, "FileNotFound");
    try dir.write("still.png", try test_frame(gpa, 60, 50, 0));
    const still = (try dir.read("still.png", .{ .crop = .{ 3, 2, 40, 20 } })).?;
    try testing.expectEqual(.{ 1, 3 }, .{ still.frames, still.img.at(0, 0)[0] - 120 });
    try testing.expectEqual([2]u32{ 60, 50 }, (try dir.read("still.png", .{})).?.cell);
}

test "a change nobody sees is named" {
    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    // 5 frames of 10x10 in two rows
    const before: Picture = .{
        .img = try test_frame(gpa, 30, 20, 0),
        .cell = .{ 10, 10 },
        .frames = 5,
        .cols = 3,
    };
    var after = before;
    after.img.px = try gpa.dupe(u8, before.img.px);
    try testing.expectEqualStrings("are pixel identical", (try faint_change(gpa, before, after)).?);
    // the sixth cell is no frame
    after.img.at(25, 15)[2] = 1;
    try testing.expectEqualStrings("are pixel identical", (try faint_change(gpa, before, after)).?);
    for (0..29) |i| after.img.at(10 + i % 10, 10 + i / 10)[2] = 1;
    const faint = (try faint_change(gpa, before, after)).?;
    try testing.expect(std.mem.startsWith(u8, faint, "differ by 29 px"));
    for (0..100) |i| after.img.at(10 + i % 10, 10 + i / 10)[2] = 1;
    const short = (try faint_change(gpa, before, after)).?;
    try testing.expect(std.mem.startsWith(u8, short, "differ in 1 of 5 frames"));
    for (0..100) |i| after.img.at(i % 10, i / 10)[2] = 1;
    try testing.expectEqual(null, try faint_change(gpa, before, after));
}

test "the overview shows the frame least like the first" {
    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    // 4 frames of 8x8 in two rows, the third with two px changed, the fourth with one
    const img = try test_frame(gpa, 16, 16, 0);
    @memset(img.px, 0);
    for ([_][2]u32{ .{ 1, 9 }, .{ 2, 9 }, .{ 9, 9 } }) |at| img.at(at[0], at[1])[0] = 7;
    const strip: Picture = .{ .img = img, .cell = .{ 8, 8 }, .frames = 4, .cols = 2 };
    const fullest = try strip.fullest_frame(gpa);
    try testing.expectEqual(.{ 8, 8, 7, 7 }, .{
        fullest.w, fullest.h, fullest.at(1, 1)[0], fullest.at(2, 1)[0],
    });
}

test "the overview passes over a flash" {
    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    // 3 frames of 8x8, the second white whole, the third with one px changed
    const img = try test_frame(gpa, 24, 8, 0);
    @memset(img.px, 0);
    for (0..64) |i| img.at(8 + i % 8, i / 8)[0] = 9;
    img.at(17, 1)[0] = 7;
    const strip: Picture = .{ .img = img, .cell = .{ 8, 8 }, .frames = 3, .cols = 3 };
    try testing.expectEqual(7, (try strip.fullest_frame(gpa)).at(1, 1)[0]);
}
