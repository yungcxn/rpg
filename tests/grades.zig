//! pixel grade per sheet strip, never under the floor in golden/grades.txt

const std = @import("std");
const sim = @import("sim");
const grade = @import("art").grade;
const options = @import("test_options");
const art = sim.art;
const tile = art.tile_px;
const sheet_rows = art.sheet.h / tile;

const Graded = struct { path: []const u8, score: u8, clipped: u8 };

fn entry(gpa: std.mem.Allocator, path: []const u8, strip: art.Strip) !Graded {
    return .{
        .path = path,
        .score = try score(gpa, strip),
        .clipped = try clipped_frames(gpa, strip),
    };
}

fn frame_image(gpa: std.mem.Allocator, strip: art.Strip, frame_index: usize) !grade.Grid {
    const origin_x = (strip.tx + frame_index * strip.w) * tile;
    const origin_y = @as(usize, strip.ty) * tile;
    const width = @as(usize, strip.w) * tile;
    const rows_left: usize = sheet_rows - @as(usize, strip.ty);
    const tiles_high: usize = @min(strip.h, rows_left);
    const height = tiles_high * tile;
    const px = try gpa.alloc(u8, width * height);
    for (0..height) |y| for (0..width) |x| {
        px[y * width + x] = art.pixel(origin_x + x, origin_y + y);
    };
    return .{ .w = width, .h = height, .px = px };
}

fn score(gpa: std.mem.Allocator, strip: art.Strip) !u8 {
    var issues: std.ArrayList(grade.Issue) = .empty;
    var frames: std.ArrayList(grade.Frame) = .empty;
    var changes: std.ArrayList(grade.Change) = .empty;
    var prev: ?grade.Grid = null;
    for (0..strip.frames) |frame_index| {
        const img = try frame_image(gpa, strip, frame_index);
        const frame_grade = grade.frame(img);
        if (frame_grade.area == 0) continue;
        try grade.issues_still(gpa, try grade.still(gpa, img, grass), .{}, frame_index, &issues);
        if (prev) |previous| try changes.append(gpa, grade.change(previous, img));
        try frames.append(gpa, frame_grade);
        prev = img;
    }
    try grade.issues_motion(gpa, frames.items, changes.items, .{}, &issues);
    return grade.score(issues.items);
}

const grass = 6;

fn walk(
    gpa: std.mem.Allocator,
    out: *std.ArrayList(Graded),
    comptime T: type,
    comptime path: []const u8,
) !void {
    inline for (comptime std.meta.declarations(T)) |name| {
        const v = @field(T, name);
        const V = @TypeOf(v);
        const at = path ++ "." ++ name;
        if (V == art.Look) {
            inline for (comptime std.meta.fieldNames(art.Look)) |field| {
                if (@TypeOf(@field(v, field)) != art.Strips) continue;
                for (std.enums.values(art.Dir)) |dir| {
                    const format = at ++ "." ++ field ++ ".{t}";
                    const full_path = try std.fmt.allocPrint(gpa, format, .{dir});
                    try out.append(gpa, try entry(gpa, full_path, @field(v, field).get(dir)));
                }
            }
        } else if (V == art.Strip) {
            try out.append(gpa, try entry(gpa, at, v));
        } else if (V == art.Strips) {
            for (std.enums.values(art.Dir)) |dir| {
                const full_path = try std.fmt.allocPrint(gpa, at ++ ".{t}", .{dir});
                try out.append(gpa, try entry(gpa, full_path, v.get(dir)));
            }
        } else if (V == std.enums.EnumArray(art.Arc, art.Strips)) {
            for (std.enums.values(art.Arc)) |arc| for (std.enums.values(art.Dir)) |dir| {
                const full_path = try std.fmt.allocPrint(gpa, at ++ ".{t}.{t}", .{ arc, dir });
                try out.append(gpa, try entry(gpa, full_path, v.get(arc).get(dir)));
            };
        } else if (V == type and @typeInfo(v) == .@"struct" and v != art.Strip and v != art.Cell) {
            try walk(gpa, out, v, at);
        }
    }
}

fn clipped_frames(gpa: std.mem.Allocator, strip: art.Strip) !u8 {
    var count: u8 = 0;
    for (0..strip.frames) |frame_index| {
        const img = try frame_image(gpa, strip, frame_index);
        if (clipped(img)) count += 1;
    }
    return count;
}

fn clipped(img: grade.Grid) bool {
    const outline = [_]u8{ 1, 2, 3, 10 };
    for (0..img.h - 1) |y| for ([_]usize{ 0, img.w - 1 }) |x| {
        const pixel = img.px[y * img.w + x];
        if (pixel != 0 and std.mem.indexOfScalar(u8, &outline, pixel) == null) return true;
    };
    for ([_]usize{ 0, img.h - 1 }) |y| for (0..img.w) |x| {
        const pixel = img.px[y * img.w + x];
        if (pixel != 0 and std.mem.indexOfScalar(u8, &outline, pixel) == null) return true;
    };
    return false;
}

const Shot = struct { name: []const u8, strip: art.Strip };
const robot_shots = [_]Shot{
    .{ .name = "walk", .strip = .{ .tx = 36, .ty = 29, .frames = 4, .w = art.robot.w, .h = 1 } },
    .{ .name = "alert", .strip = .{ .tx = 77, .ty = 1, .frames = 1, .w = art.robot.w, .h = 1 } },
    .{ .name = "windup", .strip = .{ .tx = 80, .ty = 1, .frames = 2, .w = art.robot.w, .h = 1 } },
    .{ .name = "lunge", .strip = .{ .tx = 86, .ty = 1, .frames = 1, .w = art.robot.w, .h = 1 } },
    .{ .name = "recover", .strip = .{ .tx = 89, .ty = 1, .frames = 1, .w = art.robot.w, .h = 1 } },
    .{ .name = "stagger", .strip = .{ .tx = 92, .ty = 1, .frames = 1, .w = art.robot.w, .h = 1 } },
    .{ .name = "wreck", .strip = .{ .tx = 95, .ty = 1, .frames = 1, .w = art.robot.w, .h = 1 } },
};

var memo: ?[]Graded = null;

fn graded(_: std.mem.Allocator) ![]Graded {
    if (memo) |cached| return cached;
    const gpa = std.heap.page_allocator;
    var out: std.ArrayList(Graded) = .empty;
    try walk(gpa, &out, art, "art");
    for (robot_shots) |shot| {
        const path = try std.fmt.allocPrint(gpa, "art.robot.{s}", .{shot.name});
        try out.append(gpa, try entry(gpa, path, shot.strip));
    }
    memo = out.items;
    return out.items;
}

fn table(gpa: std.mem.Allocator) ![]const u8 {
    var text: std.Io.Writer.Allocating = .init(gpa);
    try text.writer.writeAll("# px grade score per strip (tests/grades.zig): a drop fails; " ++
        "rewrite after a look: zig build test -Dbless\n");
    for (try graded(gpa)) |item| try text.writer.print("{s} {d}\n", .{ item.path, item.score });
    return text.written();
}

fn score_of(text: []const u8, path: []const u8) ?u8 {
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |line| {
        const space = std.mem.lastIndexOfScalar(u8, line, ' ') orelse continue;
        if (!std.mem.eql(u8, line[0..space], path)) continue;
        return std.fmt.parseInt(u8, line[space + 1 ..], 10) catch null;
    }
    return null;
}

test "grade ratchet: no strip of the art catalog grades lower than its stored score" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const got = try table(gpa);
    const path = try std.fmt.allocPrint(gpa, "{s}/grades.txt", .{options.golden_dir});
    const io = std.testing.io;
    if (options.bless) {
        try std.Io.Dir.cwd().writeFile(io, .{ .sub_path = path, .data = got });
        return;
    }
    const want = try std.Io.Dir.cwd().readFileAlloc(io, path, gpa, .unlimited);
    var dropped = false;
    var lines = std.mem.splitScalar(u8, got, '\n');
    while (lines.next()) |line| {
        if (line.len == 0 or line[0] == '#') continue;
        const space = std.mem.lastIndexOfScalar(u8, line, ' ').?;
        const now = try std.fmt.parseInt(u8, line[space + 1 ..], 10);
        const was = score_of(want, line[0..space]) orelse {
            std.debug.print("grades: {s} is new ({d}): bless\n", .{ line[0..space], now });
            dropped = true;
            continue;
        };
        if (now < was) {
            std.debug.print("grades: {s} dropped {d} -> {d}\n", .{ line[0..space], was, now });
            dropped = true;
        }
    }
    try std.testing.expect(!dropped);
}

test "clip ratchet: no strip has more frames cut by its cell than stored" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    var text: std.Io.Writer.Allocating = .init(gpa);
    try text.writer.writeAll("# frames cut by their cell (tests/grades.zig): " ++
        "more fails; rewrite: zig build test -Dbless\n");
    const got = try graded(gpa);
    for (got) |item| {
        if (item.clipped > 0) try text.writer.print("{s} {d}\n", .{ item.path, item.clipped });
    }
    const path = try std.fmt.allocPrint(gpa, "{s}/clipped.txt", .{options.golden_dir});
    const io = std.testing.io;
    if (options.bless) {
        try std.Io.Dir.cwd().writeFile(io, .{ .sub_path = path, .data = text.written() });
        return;
    }
    const want = try std.Io.Dir.cwd().readFileAlloc(io, path, gpa, .unlimited);
    var worse = false;
    for (got) |item| {
        const was = score_of(want, item.path) orelse 0;
        if (item.clipped > was) {
            std.debug.print("clipped: {s} {d} -> {d} frames cut by the cell\n", .{
                item.path, was, item.clipped,
            });
            worse = true;
        }
    }
    try std.testing.expect(!worse);
}
