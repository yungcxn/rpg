//! a posed rig loaded from a spec, with its marks

const std = @import("std");
const Canvas = @import("Canvas.zig");
const art = @import("art");

const Rig = @This();

// FIXME: raster.zig's Mark (key, x, y, ang) again as (x, y, angle), and the "# mark" lines px
// raster prints are parsed here by hand: one Mark with the writer and the reader side by side;
// a hash map of hash maps holds a handful of marks: a flat list searched by name and frame
pub const Mark = struct { x: f64, y: f64, angle: f64 };

pub const Spec = struct {
    frame_w: usize,
    center: f64,
    ground: f64,
    mark_dx: f64,
    mark_dy: f64,
};

frames: []const []const []const u8,
marks: std.StringHashMapUnmanaged(std.AutoHashMapUnmanaged(usize, Mark)),
spec: Spec,

pub const Put = struct { keep: f64 = 1.0, flip: bool = false, recolor: ?u8 = null };

pub fn load(arena: std.mem.Allocator, text: []const u8, spec: Spec) !Rig {
    var rows: std.ArrayList([]const u8) = .empty;
    var rig: Rig = .{ .frames = &.{}, .marks = .empty, .spec = spec };
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |line| {
        if (std.mem.startsWith(u8, line, "# mark")) {
            var words = std.mem.tokenizeScalar(u8, line, ' ');
            _ = words.next();
            _ = words.next();
            const name = words.next() orelse return error.BadMark;
            const frame = try std.fmt.parseInt(usize, words.next() orelse return error.BadMark, 10);
            const found: Mark = .{
                .x = try std.fmt.parseFloat(f64, words.next() orelse return error.BadMark),
                .y = try std.fmt.parseFloat(f64, words.next() orelse return error.BadMark),
                .angle = try std.fmt.parseFloat(f64, words.next() orelse return error.BadMark),
            };
            const entry = try rig.marks.getOrPut(arena, name);
            if (!entry.found_existing) entry.value_ptr.* = .empty;
            try entry.value_ptr.put(arena, frame, found);
        } else if (line.len > 0 and line[0] != '#') {
            const squeezed = try arena.alloc(u8, line.len);
            var len: usize = 0;
            for (line) |glyph| {
                if (glyph == ' ') continue;
                squeezed[len] = glyph;
                len += 1;
            }
            try rows.append(arena, squeezed[0..len]);
        }
    }
    if (rows.items.len == 0) return error.EmptyGrid;
    const count = rows.items[0].len / spec.frame_w;
    const frames = try arena.alloc([]const []const u8, count);
    for (frames, 0..) |*frame, i| {
        const cut = try arena.alloc([]const u8, rows.items.len);
        for (rows.items, 0..) |row, j| cut[j] = row[i * spec.frame_w ..][0..spec.frame_w];
        frame.* = cut;
    }
    rig.frames = frames;
    return rig;
}

pub fn put(
    rig: Rig,
    arena: std.mem.Allocator,
    canvas: Canvas,
    frame: usize,
    cx: f64,
    gy: f64,
    how: Put,
) !void {
    var rows = rig.frames[frame];
    if (how.flip) {
        const flipped = try arena.alloc([]const u8, rows.len);
        for (rows, 0..) |row, j| {
            const copy = try arena.dupe(u8, row);
            std.mem.reverse(u8, copy);
            flipped[j] = copy;
        }
        rows = flipped;
    }
    const origin_x: f64 = @floatFromInt(art.Grid.half_even(cx - rig.spec.center));
    const origin_y: f64 = @floatFromInt(art.Grid.half_even(gy - rig.spec.ground));
    canvas.sprite(rows, origin_x, origin_y, how.keep, how.recolor);
}

pub fn mark(rig: Rig, name: []const u8, frame: usize, cx: f64, gy: f64) Mark {
    const found = rig.marks.get(name).?.get(frame).?;
    return .{
        .x = cx + found.x - rig.spec.mark_dx - rig.spec.center,
        .y = gy + found.y - rig.spec.mark_dy - rig.spec.ground,
        .angle = found.angle,
    };
}
