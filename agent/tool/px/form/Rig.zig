//! a posed rig loaded from a spec, with its marks

const std = @import("std");
const Canvas = @import("Canvas.zig");
const art = @import("art");
const palette = @import("palette");
const Shot = @import("../raster/Shot.zig");

const Rig = @This();

// a mark placed on the canvas
pub const Mark = struct { x: f64, y: f64, angle: f64 };

pub const Spec = struct {
    frame_w: usize,
    center: f64,
    ground: f64,
    mark_dx: f64,
    mark_dy: f64,
};

// a frame's rows of palette indices (the hole too)
frames: []const []const []const u8,
marks: []const Shot.MarkLine,
spec: Spec,

pub const Put = struct { keep: f64 = 1.0, flip: bool = false, recolor: ?palette.Color = null };

pub fn load(arena: std.mem.Allocator, text: []const u8, spec: Spec) !Rig {
    var rows: std.ArrayList([]const u8) = .empty;
    var marks: std.ArrayList(Shot.MarkLine) = .empty;
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |line| {
        if (try Shot.MarkLine.parse(line)) |found| {
            try marks.append(arena, found);
        } else if (line.len > 0 and line[0] != '#') {
            const squeezed = try arena.alloc(u8, line.len);
            var len: usize = 0;
            for (line) |glyph| {
                if (glyph == ' ') continue;
                squeezed[len] = art.Grid.glyph_index(glyph) orelse return error.BadGlyph;
                len += 1;
            }
            try rows.append(arena, squeezed[0..len]);
        }
    }
    if (rows.items.len == 0) return error.EmptyGrid;
    if (rows.items[0].len % spec.frame_w != 0) return error.CellWidth;
    const count = rows.items[0].len / spec.frame_w;
    const frames = try arena.alloc([]const []const u8, count);
    for (frames, 0..) |*frame, i| {
        const cut = try arena.alloc([]const u8, rows.items.len);
        for (rows.items, 0..) |row, j| cut[j] = row[i * spec.frame_w ..][0..spec.frame_w];
        frame.* = cut;
    }
    return .{ .frames = frames, .marks = marks.items, .spec = spec };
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
    // the last line wins, as a repeated mark overwrote the earlier one
    var i = rig.marks.len;
    const found = while (i > 0) {
        i -= 1;
        const m = rig.marks[i];
        if (m.frame == frame and std.mem.eql(u8, m.key, name)) break m;
    } else unreachable;
    return .{
        .x = cx + found.x - rig.spec.mark_dx - rig.spec.center,
        .y = gy + found.y - rig.spec.mark_dy - rig.spec.ground,
        .angle = found.angle,
    };
}
