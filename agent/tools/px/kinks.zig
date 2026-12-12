//! px kinks: outline kinks (notches, spurs, one px steps) and orphan ink specks per frame
// on any rgba strip (references too), where tools/art/grade.zig grades palette grids: its own
// luma, and its specks are lone dark px inside a body (grade's are clusters of 1 or 2 px)

const std = @import("std");
const png = @import("png");
const Ctx = @import("Ctx.zig");
const Command = @import("Command.zig");
const shell = @import("../shell.zig");
const image = @import("image");
const art = @import("art");

const dark_luma = 0.3;

pub const Frame = struct { notches: usize = 0, steps: usize = 0, specks: usize = 0 };

const Mask = struct {
    w: usize,
    h: usize,
    body: []bool,
    ink: []bool,

    fn is(m: Mask, list: []const bool, x: isize, y: isize) bool {
        if (x < 0 or y < 0 or x >= m.w or y >= m.h) return false;
        return list[@as(usize, @intCast(y)) * m.w + @as(usize, @intCast(x))];
    }
};

fn pixel_key(p: *const [4]u8) u32 {
    return std.mem.readInt(u32, p, .little);
}

fn luma(p: *const [4]u8) f32 {
    return (0.2126 * @as(f32, @floatFromInt(p[0])) + 0.7152 * @as(f32, @floatFromInt(p[1])) +
        0.0722 * @as(f32, @floatFromInt(p[2]))) / 255;
}

const Ground = std.AutoHashMapUnmanaged(u32, void);

// ground: the colors of every cell's top row (sprites do not reach it: the grass tones), and
// clear px
fn ground_of(gpa: std.mem.Allocator, strip: png.Rgba, cw: usize) !Ground {
    var ground: Ground = .empty;
    for (0..strip.w / cw * cw) |x| try ground.put(gpa, pixel_key(strip.at(x, 0)), {});
    return ground;
}

fn mask(
    gpa: std.mem.Allocator,
    ground: Ground,
    strip: png.Rgba,
    x0: usize,
    cw: usize,
    ch: usize,
) !Mask {
    const body = try gpa.alloc(bool, cw * ch);
    const ink = try gpa.alloc(bool, cw * ch);
    for (0..ch) |y| for (0..cw) |x| {
        const p = strip.at(x0 + x, y);
        const solid = p[3] > 0 and !ground.contains(pixel_key(p));
        body[y * cw + x] = solid;
        ink[y * cw + x] = solid and luma(p) < dark_luma;
    };
    return .{ .w = cw, .h = ch, .body = body, .ink = ink };
}

fn side_count(m: Mask, list: []const bool, x: isize, y: isize, want: bool) usize {
    const dirs = [4][2]isize{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } };
    var n: usize = 0;
    for (dirs) |d| {
        if (m.is(list, x + d[0], y + d[1]) == want) n += 1;
    }
    return n;
}

// a hole of the silhouette with three body sides, or a body px with three empty sides
fn notches(m: Mask) usize {
    var n: usize = 0;
    for (0..m.h) |y| for (0..m.w) |x| {
        const xi: isize = @intCast(x);
        const yi: isize = @intCast(y);
        const inside = m.is(m.body, xi, yi);
        const edge_px = x == 0 or y == 0 or x == m.w - 1 or y == m.h - 1;
        if (inside and side_count(m, m.body, xi, yi, false) >= 3) n += 1;
        if (!inside and !edge_px and side_count(m, m.body, xi, yi, true) >= 3) n += 1;
    };
    return n;
}

// the silhouette edge of a row (or column) moves one px out and straight back
fn reversals(edge: []const isize) usize {
    var n: usize = 0;
    var i: usize = 1;
    while (i + 1 < edge.len) : (i += 1) {
        if (edge[i - 1] < 0 or edge[i] < 0 or edge[i + 1] < 0) continue;
        const a = edge[i] - edge[i - 1];
        const b = edge[i + 1] - edge[i];
        if (a * b < 0 and @abs(a) == 1 and @abs(b) == 1) n += 1;
    }
    return n;
}

fn steps(gpa: std.mem.Allocator, m: Mask) !usize {
    const len = @max(m.w, m.h);
    const edge = try gpa.alloc(isize, len);
    var n: usize = 0;
    for (0..4) |side| {
        const rows = side < 2;
        const count = if (rows) m.h else m.w;
        const span = if (rows) m.w else m.h;
        for (0..count) |i| {
            edge[i] = -1;
            for (0..span) |k| {
                const j = if (side % 2 == 0) k else span - 1 - k;
                const x = if (rows) j else i;
                const y = if (rows) i else j;
                if (m.body[y * m.w + x]) {
                    edge[i] = @intCast(j);
                    break;
                }
            }
        }
        n += reversals(edge[0..count]);
    }
    return n;
}

// single ink px with only body around it: noise inside a body
fn specks(m: Mask) usize {
    var n: usize = 0;
    for (1..m.h - 1) |y| for (1..m.w - 1) |x| {
        if (!m.ink[y * m.w + x]) continue;
        var alone = true;
        for ([3]isize{ -1, 0, 1 }) |dy| for ([3]isize{ -1, 0, 1 }) |dx| {
            if (dx == 0 and dy == 0) continue;
            const xi: isize = @intCast(x);
            const yi: isize = @intCast(y);
            if (!m.is(m.body, xi + dx, yi + dy) or m.is(m.ink, xi + dx, yi + dy)) alone = false;
        };
        if (alone) n += 1;
    };
    return n;
}

pub fn frame(
    gpa: std.mem.Allocator,
    ground: Ground,
    strip: png.Rgba,
    x0: usize,
    cw: usize,
    ch: usize,
) !Frame {
    const m = try mask(gpa, ground, strip, x0, cw, ch);
    return .{ .notches = notches(m), .steps = try steps(gpa, m), .specks = specks(m) };
}

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    if (words.len < 2 or words.len > 3) return error.Usage;
    const strip = try image.file.read_png(ctx.io, ctx.arena, words[0]);
    const cw, const ch = shell.size(usize, words[1]) catch return error.Usage;
    const max_specks = if (words.len == 3) try art.cli.number(usize, words[2]) else 0;
    const ground = try ground_of(ctx.arena, strip, cw);
    var worst: usize = 0;
    for (0..strip.w / cw) |f| {
        const r = try frame(ctx.arena, ground, strip, f * cw, cw, ch);
        worst = @max(worst, r.specks);
        try out.print("frame {d}: notches {d} steps {d} specks {d}\n", .{
            f, r.notches, r.steps, r.specks,
        });
    }
    if (worst > max_specks) {
        try out.print("over: specks {d} (max {d})\n", .{ worst, max_specks });
        out.flush() catch {};
        std.process.exit(1);
    }
}

fn test_strip(gpa: std.mem.Allocator, rows: []const []const u8) !png.Rgba {
    const w = rows[0].len;
    const px = try gpa.alloc(u8, w * rows.len * 4);
    for (rows, 0..) |row, y| for (row, 0..) |c, x| {
        const rgba: [4]u8 = switch (c) {
            '#' => .{ 10, 8, 14, 255 },
            'o' => .{ 250, 200, 110, 255 },
            else => .{ 130, 190, 80, 255 },
        };
        @memcpy(px[(y * w + x) * 4 ..][0..4], &rgba);
    };
    return .{ .w = @intCast(w), .h = @intCast(rows.len), .px = px };
}

test "a lone ink px inside a body is a speck, a spot of two is not" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const lone = try test_strip(gpa, &.{
        "........", ".oooooo.", ".oooooo.", ".oo#ooo.", ".oooooo.", ".oooooo.", "........",
    });
    try std.testing.expectEqual(@as(usize, 1), (try one(gpa, lone, 8, 7)).specks);
    const pair = try test_strip(gpa, &.{
        "........", ".oooooo.", ".oooooo.", ".oo##oo.", ".oooooo.", ".oooooo.", "........",
    });
    try std.testing.expectEqual(@as(usize, 0), (try one(gpa, pair, 8, 7)).specks);
}

test "a one px nub and a one px pit are notches, a clean box has none" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const box = try test_strip(gpa, &.{
        "........", ".oooooo.", ".oooooo.", ".oooooo.", ".oooooo.", "........",
    });
    const clean = try one(gpa, box, 8, 6);
    try std.testing.expectEqual(@as(usize, 0), clean.notches + clean.steps);
    const nub = try test_strip(gpa, &.{
        ".........", "....o....", ".ooooooo.", ".ooooooo.", ".ooooooo.", ".........",
    });
    try std.testing.expect((try one(gpa, nub, 9, 6)).notches > 0);
}

test "an edge that moves one px out and back is a step" {
    try std.testing.expectEqual(@as(usize, 1), reversals(&.{ 4, 4, 5, 4, 4 }));
    try std.testing.expectEqual(@as(usize, 0), reversals(&.{ 4, 5, 6, 7 }));
}

fn one(gpa: std.mem.Allocator, strip: png.Rgba, cw: usize, ch: usize) !Frame {
    return frame(gpa, try ground_of(gpa, strip, cw), strip, 0, cw, ch);
}

pub const commands = [_]Command{
    .{
        .name = "kinks",
        .args = "<strip.png> <cw>x<ch> [max specks]",
        .help =
        \\per frame: notches (1 px nubs and pits of the silhouette), steps (an edge out one px and
        \\straight back), specks (single ink px inside a body: noise); exit 1 over max specks (0)
        ,
        .run = command,
    },
};
