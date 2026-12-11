//! px structure: islands on a final image, botany checks with wood colors named

const std = @import("std");
const botany = @import("../raster/botany.zig");
const cli = @import("art").cli;
const Grid = @import("art").Grid;
const image_file = @import("art").image_file;
const palette_rgba = @import("art").palette_rgba;
const Ctx = @import("Ctx.zig");

// FIXME: raster/structure.zig is also "structure" with its own islands (on the render's parts,
// this one on final px): two files and two islands fns of one name in two folders; one
// structure module with both inputs, or names that say which (final px vs render parts); the
// flood fill is churn.zig blobs and grade.zig clusters again
pub const Island = struct { box: [4]usize, px: usize };

pub fn islands(
    gpa: std.mem.Allocator,
    px: []const u8,
    w: usize,
    h: usize,
    background: u16,
) ![]Island {
    const outside = 1;
    const drawn = 2;
    const seen = 3;
    const state = try gpa.alloc(u8, w * h);
    defer gpa.free(state);
    @memset(state, 0);
    var queue: std.ArrayList(usize) = .empty;
    defer queue.deinit(gpa);
    for (0..h) |y| for (0..w) |x| {
        if (x != 0 and y != 0 and x + 1 != w and y + 1 != h) continue;
        const at = y * w + x;
        if (background >> @intCast(px[at]) & 1 == 0 or state[at] != 0) continue;
        state[at] = outside;
        try queue.append(gpa, at);
    };
    var head: usize = 0;
    while (head < queue.items.len) : (head += 1) {
        const at = queue.items[head];
        const x = at % w;
        const y = at / w;
        const steps = [_][2]isize{ .{ -1, 0 }, .{ 1, 0 }, .{ 0, -1 }, .{ 0, 1 } };
        for (steps) |step| {
            const nx = @as(isize, @intCast(x)) + step[0];
            const ny = @as(isize, @intCast(y)) + step[1];
            if (nx < 0 or ny < 0 or nx >= w or ny >= h) continue;
            const near = @as(usize, @intCast(ny)) * w + @as(usize, @intCast(nx));
            if (state[near] != 0 or background >> @intCast(px[near]) & 1 == 0) continue;
            state[near] = outside;
            try queue.append(gpa, near);
        }
    }
    for (state) |*s| {
        if (s.* == 0) s.* = drawn;
    }

    var found: std.ArrayList(Island) = .empty;
    for (0..w * h) |start| {
        if (state[start] != drawn) continue;
        state[start] = seen;
        queue.clearRetainingCapacity();
        try queue.append(gpa, start);
        var box: [4]usize = .{ w, h, 0, 0 };
        head = 0;
        while (head < queue.items.len) : (head += 1) {
            const at = queue.items[head];
            const x = at % w;
            const y = at / w;
            box = .{ @min(box[0], x), @min(box[1], y), @max(box[2], x), @max(box[3], y) };
            for (0..3) |dy| for (0..3) |dx| {
                if (x + dx < 1 or y + dy < 1 or x + dx > w or y + dy > h) continue;
                const near = (y + dy - 1) * w + x + dx - 1;
                if (state[near] != drawn) continue;
                state[near] = seen;
                try queue.append(gpa, near);
            };
        }
        try found.append(gpa, .{ .box = box, .px = queue.items.len });
    }
    if (found.items.len < 2) {
        found.clearRetainingCapacity();
        return found.toOwnedSlice(gpa);
    }
    var main: usize = 0;
    for (found.items, 0..) |island, i| {
        if (island.px > found.items[main].px) main = i;
    }
    _ = found.swapRemove(main);
    return found.toOwnedSlice(gpa);
}

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    if (words.len < 6) return error.Usage;
    const img = try image_file.read_png(ctx.io, ctx.arena, words[0]);
    const x0 = try cli.number(usize, words[1]);
    const y0 = try cli.number(usize, words[2]);
    const w = try cli.number(usize, words[3]);
    const h = try cli.number(usize, words[4]);
    if (x0 + w > img.w or y0 + h > img.h) return error.Region;
    var masks: [4]u16 = .{ 1, 0, 0, 0 };
    var list: usize = 0;
    for (words[5..]) |word| {
        const named = for ([_][]const u8{ "wood", "leaf", "edge" }, 1..) |name, i| {
            if (std.mem.eql(u8, word, name)) break i;
        } else 0;
        if (named != 0) {
            list = named;
            continue;
        }
        const index = std.fmt.parseInt(u8, word, 10) catch
            (if (word.len == 1) Grid.glyph_index(word[0]) else null) orelse return error.Color;
        if (index >= 16) return error.Color;
        masks[list] |= @as(u16, 1) << @intCast(index);
    }
    const px = try ctx.arena.alloc(u8, w * h);
    for (0..h) |y| for (0..w) |x| {
        const rgba = img.at(x0 + x, y0 + y);
        px[y * w + x] = if (rgba[3] == 0) 0 else try palette_rgba.index_of(rgba);
    };
    const found = if (masks[1] != 0) &.{} else try islands(ctx.arena, px, w, h, masks[0]);
    for (found) |island| {
        try out.print("island at {d},{d} to {d},{d} ({d} px)\n", .{
            x0 + island.box[0], y0 + island.box[1], x0 + island.box[2], y0 + island.box[3],
            island.px,
        });
    }

    var problems: std.ArrayList(botany.Found) = .empty;
    if (masks[1] != 0) {
        const classes = try ctx.arena.alloc(botany.Class, w * h);
        for (classes, px) |*class, color| {
            const bit = @as(u16, 1) << @intCast(color);
            class.* = for (masks[1..], [_]botany.Class{ .wood, .leaf, .edge }) |mask, named| {
                if (mask & bit != 0) break named;
            } else if (masks[0] & bit != 0) .sky else .other;
        }
        try sky_specks_are_other(ctx.arena, classes, w, h);
        try botany.check(ctx.arena, classes, w, h, .{ .max_stick = png_stick }, &problems);
    }
    for (problems.items) |problem| {
        try out.print("{s} at {d},{d} to {d},{d} ({d} px)\n", .{
            @tagName(problem.kind), x0 + problem.box[0], y0 + problem.box[1],
            x0 + problem.box[2],    y0 + problem.box[3], problem.px,
        });
    }
    if (found.len + problems.items.len > 0) {
        try out.flush();
        return error.Structure;
    }
    const verdict = if (masks[1] != 0) "grown: no holes, poles or tips" else "whole: one body";
    try out.print("{s} in {d},{d} {d}x{d}\n", .{ verdict, x0, y0, w, h });
}

const png_stick = 5;
const max_speck = 16;

fn sky_specks_are_other(gpa: std.mem.Allocator, classes: []botany.Class, w: usize, h: usize) !void {
    const open = try gpa.alloc(bool, w * h);
    defer gpa.free(open);
    @memset(open, false);
    var queue: std.ArrayList(usize) = .empty;
    defer queue.deinit(gpa);
    for (0..h) |y| for (0..w) |x| {
        if (x != 0 and y != 0 and x + 1 != w and y + 1 != h) continue;
        if (classes[y * w + x] != .sky) continue;
        open[y * w + x] = true;
        try queue.append(gpa, y * w + x);
    };
    var head: usize = 0;
    while (head < queue.items.len) : (head += 1) {
        const at = queue.items[head];
        const x = at % w;
        const y = at / w;
        const near = [_]?usize{
            if (x > 0) at - 1 else null, if (x + 1 < w) at + 1 else null,
            if (y > 0) at - w else null, if (y + 1 < h) at + w else null,
        };
        for (near) |maybe| {
            const n = maybe orelse continue;
            if (open[n] or classes[n] != .sky) continue;
            open[n] = true;
            try queue.append(gpa, n);
        }
    }
    for (0..w * h) |start| {
        if (open[start] or classes[start] != .sky) continue;
        open[start] = true;
        queue.clearRetainingCapacity();
        try queue.append(gpa, start);
        head = 0;
        while (head < queue.items.len) : (head += 1) {
            const at = queue.items[head];
            const x = at % w;
            const y = at / w;
            const near = [_]?usize{
                if (x > 0) at - 1 else null, if (x + 1 < w) at + 1 else null,
                if (y > 0) at - w else null, if (y + 1 < h) at + w else null,
            };
            for (near) |maybe| {
                const n = maybe orelse continue;
                if (open[n] or classes[n] != .sky) continue;
                open[n] = true;
                try queue.append(gpa, n);
            }
        }
        if (queue.items.len >= max_speck) continue;
        for (queue.items) |at| classes[at] = .other;
    }
}

test "structure: a body with a hole is whole, a detached blob is an island" {
    const gpa = std.testing.allocator;
    const sky = 13;
    var px: [8 * 6]u8 = @splat(sky);
    for (1..4) |y| for (1..5) |x| {
        px[y * 8 + x] = 2;
    };
    px[2 * 8 + 2] = sky;
    const whole = try islands(gpa, &px, 8, 6, 1 << sky);
    defer gpa.free(whole);
    try std.testing.expectEqual(@as(usize, 0), whole.len);
    px[4 * 8 + 7] = 2;
    const apart = try islands(gpa, &px, 8, 6, 1 << sky);
    defer gpa.free(apart);
    try std.testing.expectEqual(@as(usize, 1), apart.len);
    try std.testing.expectEqual([4]usize{ 7, 4, 7, 4 }, apart[0].box);
}

test "structure: sky specks inside a part are not sky, a hole of sky is" {
    const gpa = std.testing.allocator;
    const w = 12;
    var classes: [w * 10]botany.Class = @splat(.sky);
    for (1..9) |y| for (1..11) |x| {
        classes[y * w + x] = .wood;
    };
    classes[2 * w + 2] = .sky;
    for (4..8) |y| for (4..10) |x| {
        classes[y * w + x] = .sky;
    };
    try sky_specks_are_other(gpa, &classes, w, 10);
    try std.testing.expectEqual(botany.Class.other, classes[2 * w + 2]);
    try std.testing.expectEqual(botany.Class.sky, classes[5 * w + 5]);
    try std.testing.expectEqual(botany.Class.sky, classes[0]);
}
