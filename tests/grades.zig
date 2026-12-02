// the grade and clip ratchets: every strip of the art catalog graded as px grade does,
// and its frames cut by their cell counted
// (agent/tools/grade.zig); a score under tests/golden/grades.txt fails, -Dbless rewrites it
const std = @import("std");
const sim = @import("sim");
const grade = @import("grade");
const options = @import("test_options");
const art = sim.art;
const tile = art.tile_px;
const sheet_rows = art.sheet.h / tile;

const Graded = struct { path: []const u8, score: u8, clipped: u8 };

fn entry(gpa: std.mem.Allocator, path: []const u8, s: art.Strip, tall: usize) !Graded {
    return .{
        .path = path,
        .score = try scoreTall(gpa, s, tall),
        .clipped = try clippedFrames(gpa, s, tall),
    };
}

fn frameImage(gpa: std.mem.Allocator, s: art.Strip, f: usize, tall: usize) !grade.Image {
    const dx: usize = if (s.axis_y) 0 else f * s.w;
    const dy: usize = if (s.axis_y) f else 0;
    const x0 = (s.tx + dx) * tile;
    const y0 = (s.ty + dy) * tile;
    const w = @as(usize, s.w) * tile;
    const rows_left: usize = sheet_rows - (s.ty + dy);
    const tiles_high: usize = @min(tall, rows_left);
    const h = tiles_high * tile;
    const px = try gpa.alloc(u8, w * h);
    for (0..h) |y| for (0..w) |x| {
        px[y * w + x] = art.pixel(x0 + x, y0 + y);
    };
    return .{ .w = w, .h = h, .px = px };
}

fn scoreTall(gpa: std.mem.Allocator, s: art.Strip, tall: usize) !u8 {
    var issues: std.ArrayList(grade.Issue) = .empty;
    var frames: std.ArrayList(grade.Frame) = .empty;
    var changes: std.ArrayList(grade.Change) = .empty;
    var prev: ?grade.Image = null;
    for (0..s.frames) |f| {
        const img = try frameImage(gpa, s, f, tall);
        const fr = grade.frame(img);
        if (fr.area == 0) continue;
        try grade.issues_still(gpa, try grade.still(gpa, img, grass), .{}, f, &issues);
        if (prev) |p| try changes.append(gpa, grade.change(p, img));
        try frames.append(gpa, fr);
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
                for (std.enums.values(art.Dir)) |d| {
                    const p = try std.fmt.allocPrint(gpa, at ++ "." ++ field ++ ".{t}", .{d});
                    try out.append(gpa, try entry(gpa, p, @field(v, field).get(d), 2));
                }
            }
        } else if (V == art.Strip) {
            try out.append(gpa, try entry(gpa, at, v, 2));
        } else if (V == art.Strips) {
            for (std.enums.values(art.Dir)) |d| {
                const p = try std.fmt.allocPrint(gpa, at ++ ".{t}", .{d});
                try out.append(gpa, try entry(gpa, p, v.get(d), 2));
            }
        } else if (V == std.enums.EnumArray(art.Arc, art.Strips)) {
            for (std.enums.values(art.Arc)) |a| for (std.enums.values(art.Dir)) |d| {
                const p = try std.fmt.allocPrint(gpa, at ++ ".{t}.{t}", .{ a, d });
                try out.append(gpa, try entry(gpa, p, v.get(a).get(d), 2));
            };
        } else if (V == type and @typeInfo(v) == .@"struct" and v != art.Strip and v != art.Cell) {
            try walk(gpa, out, v, at);
        }
    }
}

// a frame cut by its cell: a pixel on the left, right or top edge that is not an outline
// color (ink, wine, navy, purple) means the figure goes on past the cell (the bottom row is
// the feet line)
fn clippedFrames(gpa: std.mem.Allocator, s: art.Strip, tall: usize) !u8 {
    var n: u8 = 0;
    for (0..s.frames) |f| {
        const img = try frameImage(gpa, s, f, tall);
        if (clipped(img)) n += 1;
    }
    return n;
}

fn clipped(img: grade.Image) bool {
    const outline = [_]u8{ 1, 2, 3, 10 };
    for (0..img.h - 1) |y| for ([_]usize{ 0, img.w - 1 }) |x| {
        const c = img.px[y * img.w + x];
        if (c != 0 and std.mem.indexOfScalar(u8, &outline, c) == null) return true;
    };
    for (0..img.w) |x| {
        const c = img.px[x];
        if (c != 0 and std.mem.indexOfScalar(u8, &outline, c) == null) return true;
    }
    return false;
}

// cells, not strips: one tile high
const robot_walk: art.Strip = .{ .tx = 73, .ty = 0, .frames = 4 };

// the catalog walk once for both ratchets (it is the slow part of the test run)
var memo: ?[]Graded = null;

fn graded(_: std.mem.Allocator) ![]Graded {
    if (memo) |m| return m;
    const gpa = std.heap.page_allocator;
    var out: std.ArrayList(Graded) = .empty;
    try walk(gpa, &out, art, "art");
    try out.append(gpa, try entry(gpa, "art.robot.walk", robot_walk, 1));
    memo = out.items;
    return out.items;
}

fn table(gpa: std.mem.Allocator) ![]const u8 {
    var text: std.Io.Writer.Allocating = .init(gpa);
    try text.writer.writeAll("# px grade score per strip (tests/grades.zig): a drop fails; " ++
        "rewrite after a look: zig build test -Dbless\n");
    for (try graded(gpa)) |g| try text.writer.print("{s} {d}\n", .{ g.path, g.score });
    return text.written();
}

fn scoreOf(text: []const u8, path: []const u8) ?u8 {
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |l| {
        const sp = std.mem.lastIndexOfScalar(u8, l, ' ') orelse continue;
        if (!std.mem.eql(u8, l[0..sp], path)) continue;
        return std.fmt.parseInt(u8, l[sp + 1 ..], 10) catch null;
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
    while (lines.next()) |l| {
        if (l.len == 0 or l[0] == '#') continue;
        const sp = std.mem.lastIndexOfScalar(u8, l, ' ').?;
        const now = try std.fmt.parseInt(u8, l[sp + 1 ..], 10);
        const was = scoreOf(want, l[0..sp]) orelse {
            std.debug.print("grades: {s} is new ({d}): bless\n", .{ l[0..sp], now });
            dropped = true;
            continue;
        };
        if (now < was) {
            std.debug.print("grades: {s} dropped {d} -> {d}\n", .{ l[0..sp], was, now });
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
    for (got) |g| if (g.clipped > 0) try text.writer.print("{s} {d}\n", .{ g.path, g.clipped });
    const path = try std.fmt.allocPrint(gpa, "{s}/clipped.txt", .{options.golden_dir});
    const io = std.testing.io;
    if (options.bless) {
        try std.Io.Dir.cwd().writeFile(io, .{ .sub_path = path, .data = text.written() });
        return;
    }
    const want = try std.Io.Dir.cwd().readFileAlloc(io, path, gpa, .unlimited);
    var worse = false;
    for (got) |g| {
        const was = scoreOf(want, g.path) orelse 0;
        if (g.clipped > was) {
            std.debug.print("clipped: {s} {d} -> {d} frames cut by the cell\n", .{
                g.path, was, g.clipped,
            });
            worse = true;
        }
    }
    try std.testing.expect(!worse);
}
