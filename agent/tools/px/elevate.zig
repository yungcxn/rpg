const std = @import("std");
const image_file = @import("../image_file.zig");
const Grid = @import("../Grid.zig");
const Ctx = @import("Ctx.zig");
const args = @import("args.zig");
const Sheet = @import("Sheet.zig");
const rect_arg = args.rect;
const read = Sheet.read;
const elevation_path = Sheet.elevation_path;

pub const Elevation = struct { lift: []u8, face: usize };

const rock_glyphs = "kwuor";

const max_ramp_gap = 40;

const min_face = 4;

const foot_jag = 4;

const max_hole = 3;

const ramp_run = 2;

const min_mouth = 8;

fn is_rock(i: u8) bool {
    return i < Grid.hole and std.mem.indexOfScalar(u8, rock_glyphs, Grid.glyphs[i]) != null;
}

pub fn elevate(gpa: std.mem.Allocator, g: Grid) !Elevation {
    const lift = try gpa.alloc(u8, g.w * g.h);
    @memset(lift, 0);
    const foot = try gpa.alloc(usize, g.w);
    defer gpa.free(foot);
    const len = try gpa.alloc(usize, g.w);
    defer gpa.free(len);
    var counts: [256]usize = @splat(0);
    for (0..g.w) |x| {
        foot[x] = 0;
        len[x] = 0;
        var y = g.h;
        while (y > 0 and !is_rock(g.at(x, y - 1))) y -= 1;
        if (y == 0) continue;
        const b = y;
        while (y > 0 and is_rock(g.at(x, y - 1))) y -= 1;
        if (b - y < min_face or y == 0) continue;
        foot[x] = b;
        len[x] = b - y;
        counts[@min(len[x], 255)] += 1;
    }
    const face = std.mem.indexOfMax(usize, &counts);
    if (counts[face] == 0) return .{ .lift = lift, .face = 0 };
    const outside = try outside_ground(gpa, g);
    defer gpa.free(outside);
    const ground = try gpa.dupe(usize, foot);
    defer gpa.free(ground);
    var start: usize = 0;
    for (1..g.w + 1) |x| {
        const joined = x < g.w and foot[x] != 0 and foot[x - 1] != 0 and
            @max(foot[x], foot[x - 1]) - @min(foot[x], foot[x - 1]) <= foot_jag;
        if (joined) continue;
        const lowest = std.mem.max(usize, foot[start..x]);
        @memset(ground[start..x], lowest);
        start = x;
    }
    for (0..g.w) |x| {
        var b = foot[x];
        var l = @min(len[x], face);
        var s = ground[x];
        if (b == 0) {
            const n = nearest_face(foot, x) orelse continue;
            b = foot[n];
            l = @min(len[n], face);
            s = ground[n];
        }
        const h: u8 = @intCast(@min(face, 255));
        for (b - l..b) |y| lift[y * g.w + x] = @intCast(@min(s - y, h));
        var y = b - l;
        while (y > 0 and !outside[(y - 1) * g.w + x]) : (y -= 1) {
            lift[(y - 1) * g.w + x] = @intCast(@min(s - (y - 1), h));
        }
    }
    fill_holes(lift, g.w, g.h);
    try slope_ramps(gpa, g, lift, face);
    return .{ .lift = lift, .face = face };
}

fn slope_ramps(gpa: std.mem.Allocator, g: Grid, lift: []u8, face: usize) !void {
    const open = try gpa.alloc(u4, lift.len);
    defer gpa.free(open);
    const mouth = try gpa.alloc(bool, lift.len);
    defer gpa.free(mouth);
    for (open, mouth, lift, 0..) |*o, *m, l, p| {
        o.* = if (l == 0 or is_rock(g.px[p])) 0 else open_sides(g, lift, p);
        m.* = o.* != 0;
    }
    const in_row = try gpa.alloc(bool, lift.len);
    defer gpa.free(in_row);
    const in_col = try gpa.alloc(bool, lift.len);
    defer gpa.free(in_col);
    @memset(in_row, false);
    @memset(in_col, false);
    mark_runs(mouth, in_row, g.h, g.w, g.w, 1);
    mark_runs(mouth, in_col, g.w, g.h, 1, g.w);
    const run = ramp_run * face;
    for (open, in_row, in_col, 0..) |o, r, c, p| {
        if (r and o & side_down != 0) climb(g, lift, p, .{ 0, -1 }, face, run);
        if (r and o & side_up != 0) climb(g, lift, p, .{ 0, 1 }, face, run);
        if (c and o & side_left != 0) climb(g, lift, p, .{ 1, 0 }, face, run);
        if (c and o & side_right != 0) climb(g, lift, p, .{ -1, 0 }, face, run);
    }
}

const side_left: u4 = 1;

const side_right: u4 = 2;

const side_up: u4 = 4;

const side_down: u4 = 8;

fn open_sides(g: Grid, lift: []const u8, p: usize) u4 {
    const x = p % g.w;
    const y = p / g.w;
    const flat = struct {
        fn at(gr: Grid, l: []const u8, q: usize) bool {
            return l[q] == 0 and !is_rock(gr.px[q]);
        }
    }.at;
    var o: u4 = 0;
    if (x == 0 or flat(g, lift, p - 1)) o |= side_left;
    if (x + 1 == g.w or flat(g, lift, p + 1)) o |= side_right;
    if (y == 0 or flat(g, lift, p - g.w)) o |= side_up;
    if (y + 1 == g.h or flat(g, lift, p + g.w)) o |= side_down;
    return o;
}

fn climb(g: Grid, lift: []u8, p: usize, dir: [2]i2, face: usize, run: usize) void {
    var x: isize = @intCast(p % g.w);
    var y: isize = @intCast(p / g.w);
    for (0..run) |d| {
        if (x < 0 or y < 0 or x >= g.w or y >= g.h) return;
        const q = @as(usize, @intCast(y)) * g.w + @as(usize, @intCast(x));
        if (lift[q] == 0 or is_rock(g.px[q])) return;
        lift[q] = @intCast(@min(lift[q], face * (d + 1) / (run + 1)));
        x += dir[0];
        y += dir[1];
    }
}

const ramp_close = 16;

fn outside_ground(gpa: std.mem.Allocator, g: Grid) ![]bool {
    const n = g.w * g.h;
    const sums = try gpa.alloc(u32, (g.w + 1) * (g.h + 1));
    defer gpa.free(sums);
    @memset(sums, 0);
    for (0..g.h) |y| for (0..g.w) |x| {
        const row = (y + 1) * (g.w + 1);
        const up = y * (g.w + 1);
        sums[row + x + 1] = @intFromBool(is_rock(g.at(x, y))) + sums[row + x] +
            sums[up + x + 1] - sums[up + x];
    };
    const dist = try gpa.alloc(u16, n);
    @memset(dist, std.math.maxInt(u16));
    var queue: std.ArrayList(usize) = .empty;
    defer queue.deinit(gpa);
    for (g.px, 0..) |i, p| if (i == 0) {
        dist[p] = 0;
        try queue.append(gpa, p);
    };
    for (0..2) |pass| {
        var head: usize = 0;
        while (head < queue.items.len) : (head += 1) {
            const p = queue.items[head];
            const x = p % g.w;
            const y = p / g.w;
            const next = [4]?usize{
                if (x > 0) p - 1 else null,
                if (x + 1 < g.w) p + 1 else null,
                if (y > 0) p - g.w else null,
                if (y + 1 < g.h) p + g.w else null,
            };
            for (next) |maybe| if (maybe) |q| {
                if (dist[q] != std.math.maxInt(u16) or is_rock(g.px[q])) continue;
                if (pass == 0 and near_rock(g, sums, q)) continue;
                if (pass == 1 and dist[p] >= ramp_close) continue;
                dist[q] = if (pass == 0) 0 else dist[p] + 1;
                try queue.append(gpa, q);
            };
        }
    }
    const seen = try gpa.alloc(bool, n);
    for (seen, dist) |*s, d| s.* = d != std.math.maxInt(u16);
    gpa.free(dist);
    return seen;
}

fn near_rock(g: Grid, sums: []const u32, p: usize) bool {
    const x = p % g.w;
    const y = p / g.w;
    const x0 = x -| ramp_close;
    const y0 = y -| ramp_close;
    const x1 = @min(g.w, x + ramp_close + 1);
    const y1 = @min(g.h, y + ramp_close + 1);
    const s = g.w + 1;
    return sums[y1 * s + x1] + sums[y0 * s + x0] - sums[y0 * s + x1] - sums[y1 * s + x0] > 0;
}

fn nearest_face(foot: []const usize, x: usize) ?usize {
    var left: ?usize = null;
    var right: ?usize = null;
    for (1..max_ramp_gap + 1) |d| {
        if (left == null and x >= d and foot[x - d] != 0) left = x - d;
        if (right == null and x + d < foot.len and foot[x + d] != 0) right = x + d;
    }
    const l = left orelse return null;
    const r = right orelse return null;
    return if (x - l <= r - x) l else r;
}

fn mark_runs(
    set: []const bool,
    keep: []bool,
    lines: usize,
    len: usize,
    stride: usize,
    step: usize,
) void {
    for (0..lines) |line| {
        var i: usize = 0;
        while (i < len) {
            const at = line * stride;
            if (!set[at + i * step]) {
                i += 1;
                continue;
            }
            var end = i;
            while (end < len and set[at + end * step]) end += 1;
            if (end - i >= min_mouth) {
                for (i..end) |j| keep[at + j * step] = true;
            }
            i = end;
        }
    }
}

fn fill_holes(lift: []u8, w: usize, h: usize) void {
    for (0..h) |y| {
        const row = lift[y * w ..][0..w];
        var x: usize = 1;
        while (x < w) : (x += 1) {
            if (row[x] != 0 or row[x - 1] == 0) continue;
            var end = x;
            while (end < w and row[end] == 0) end += 1;
            if (end < w and end - x <= max_hole) @memset(row[x..end], @min(row[x - 1], row[end]));
            x = end;
        }
    }
}

test "elevate: short zero runs between raised pixels are filled, wide gaps stay" {
    var lift = [_]u8{ 5, 0, 5, 6, 0, 0, 7, 3, 0, 0, 0, 0, 3, 0 };
    fill_holes(&lift, lift.len, 1);
    try std.testing.expectEqualSlices(
        u8,
        &.{ 5, 5, 5, 6, 6, 6, 7, 3, 0, 0, 0, 0, 3, 0 },
        &lift,
    );
}

test "elevate: a ramp gap in the face slopes from the ground up, the faces stay" {
    const gpa = std.testing.allocator;
    var line: usize = 0;
    const g = try Grid.parse(gpa,
        \\ggggggggggggggg.
        \\kkkkkkkkkkkkkkkg
        \\llllllllllllllkg
        \\llllllllllllllkg
        \\kkkllllllllkkkkg
        \\wwwllllllllwwwkg
        \\wwwllllllllwwwkg
        \\kkkllllllllkkkkg
        \\nnnllllllllnnnng
        \\gggggggggggggggg
    , &line);
    defer gpa.free(g.px);
    const e = try elevate(gpa, g);
    defer gpa.free(e.lift);
    const face = [_]u8{ 4, 4, 4, 4, 3, 2, 1, 0 };
    for (face, 1..) |v, y| try std.testing.expectEqual(v, e.lift[y * g.w]);
    const mid = 6;
    try std.testing.expectEqual(@as(u8, 0), e.lift[7 * g.w + mid]);
    try std.testing.expect(e.lift[4 * g.w + mid] < 4);
    for (2..8) |y| try std.testing.expect(e.lift[y * g.w + mid] <= e.lift[(y - 1) * g.w + mid]);
}

test "elevate: face pixels stand above the foot, the top at face height up to the rim" {
    const gpa = std.testing.allocator;
    var line: usize = 0;
    const g = try Grid.parse(gpa,
        \\ggggg.
        \\kkkkkg
        \\llllkg
        \\llllkg
        \\kkkkkg
        \\wwwwkg
        \\wwwwkg
        \\kkkkkg
        \\nnnnng
        \\gggggg
    , &line);
    defer gpa.free(g.px);
    const e = try elevate(gpa, g);
    defer gpa.free(e.lift);
    try std.testing.expectEqual(@as(usize, 4), e.face);
    const col = [_]u8{ 0, 4, 4, 4, 4, 3, 2, 1, 0, 0 };
    for (col, 0..) |v, y| try std.testing.expectEqual(v, e.lift[y * g.w]);
    const wall = [_]u8{ 0, 4, 4, 4, 4, 3, 2, 1, 0, 0 };
    for (wall, 0..) |v, y| try std.testing.expectEqual(v, e.lift[y * g.w + 4]);
    for (0..g.h) |y| try std.testing.expectEqual(@as(u8, 0), e.lift[y * g.w + 5]);
}

pub fn command(c: *Ctx, out: *std.Io.Writer, a: []const []const u8) !void {
    const arena = c.arena;
    const io = c.io;
    const r = try rect_arg(a);
    const e = try elevate(arena, try read(arena, try c.sheet(), r));
    const map = try image_file.read_png(io, arena, elevation_path);
    const sheet = try c.sheet();
    if (map.w != sheet.w or map.h != sheet.h) return error.SizeMismatch;
    var raised: usize = 0;
    for (0..r.h) |y| for (0..r.w) |x| {
        const v = e.lift[y * r.w + x];
        const p = (r.y + y) * map.w + r.x + x;
        map.px[p * 4 ..][0..4].* = if (v == 0) .{ 0, 0, 0, 0 } else .{ v, 0, 0, 255 };
        raised += @intFromBool(v != 0);
    };
    try image_file.write_png(io, arena, elevation_path, map);
    try out.print("elevated {d} px, face height {d}\n", .{ raised, e.face });
}
