//! px structure: islands on a final image, botany checks with wood colors named

const std = @import("std");
const raster_botany = @import("raster/botany.zig");
const Ctx = @import("Ctx.zig");
const Command = @import("Command.zig");
const art = @import("art");
const image = @import("image");

// islands and botany on final px (a png region); raster/faults.zig checks a render's parts
pub const Island = struct { box: [4]usize, px: usize };

const outside = 1;
const drawn = 2;
const seen = 3;

// a background px reached from the border (the outside)
const Ground = struct {
    px: []const u8,
    state: []u8,
    background: u16,

    pub fn joins(self: Ground, at: usize) bool {
        if (self.state[at] != 0 or self.background >> @intCast(self.px[at]) & 1 == 0) return false;
        self.state[at] = outside;
        return true;
    }
};

// a drawn px not yet in an island
const Body = struct {
    state: []u8,

    pub fn joins(self: Body, at: usize) bool {
        if (self.state[at] != drawn) return false;
        self.state[at] = seen;
        return true;
    }
};

pub fn islands(
    gpa: std.mem.Allocator,
    px: []const u8,
    w: usize,
    h: usize,
    background: u16,
) ![]Island {
    const state = try gpa.alloc(u8, w * h);
    defer gpa.free(state);
    @memset(state, 0);
    var queue: std.ArrayList(usize) = .empty;
    defer queue.deinit(gpa);
    const ground: Ground = .{ .px = px, .state = state, .background = background };
    for (0..h) |y| for (0..w) |x| {
        if (x != 0 and y != 0 and x + 1 != w and y + 1 != h) continue;
        if (ground.joins(y * w + x)) try queue.append(gpa, y * w + x);
    };
    _ = try art.flood.spread(gpa, &queue, w, h, .four, ground);
    for (state) |*s| {
        if (s.* == 0) s.* = drawn;
    }

    var found: std.ArrayList(Island) = .empty;
    const body: Body = .{ .state = state };
    for (0..w * h) |start| {
        if (!body.joins(start)) continue;
        queue.clearRetainingCapacity();
        try queue.append(gpa, start);
        const box = try art.flood.spread(gpa, &queue, w, h, .eight, body);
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
    const img = try image.file.read_png(ctx.io, ctx.arena, words[0]);
    const x0 = try art.cli.number(usize, words[1]);
    const y0 = try art.cli.number(usize, words[2]);
    const w = try art.cli.number(usize, words[3]);
    const h = try art.cli.number(usize, words[4]);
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
            (if (word.len == 1) art.Grid.glyph_index(word[0]) else null) orelse return error.Color;
        if (index >= 16) return error.Color;
        masks[list] |= @as(u16, 1) << @intCast(index);
    }
    const px = try ctx.arena.alloc(u8, w * h);
    for (0..h) |y| for (0..w) |x| {
        const rgba = img.at(x0 + x, y0 + y);
        px[y * w + x] = if (rgba[3] == 0) 0 else try image.palette.index_of(rgba);
    };
    const found = if (masks[1] != 0) &.{} else try islands(ctx.arena, px, w, h, masks[0]);
    for (found) |island| {
        try out.print("island at {d},{d} to {d},{d} ({d} px)\n", .{
            x0 + island.box[0], y0 + island.box[1], x0 + island.box[2], y0 + island.box[3],
            island.px,
        });
    }

    var problems: std.ArrayList(raster_botany.Found) = .empty;
    if (masks[1] != 0) {
        const classes = try ctx.arena.alloc(raster_botany.Class, w * h);
        for (classes, px) |*class, color| {
            const bit = @as(u16, 1) << @intCast(color);
            class.* = for (
                masks[1..],
                [_]raster_botany.Class{ .wood, .leaf, .edge },
            ) |mask, named| {
                if (mask & bit != 0) break named;
            } else if (masks[0] & bit != 0) .sky else .other;
        }
        try sky_specks_are_other(ctx.arena, classes, w, h);
        try raster_botany.check(ctx.arena, classes, w, h, .{ .max_stick = png_stick }, &problems);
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

fn sky_specks_are_other(
    gpa: std.mem.Allocator,
    classes: []raster_botany.Class,
    w: usize,
    h: usize,
) !void {
    const open = try gpa.alloc(bool, w * h);
    defer gpa.free(open);
    @memset(open, false);
    var queue: std.ArrayList(usize) = .empty;
    defer queue.deinit(gpa);
    const sky: Sky = .{ .classes = classes, .open = open };
    for (0..h) |y| for (0..w) |x| {
        if (x != 0 and y != 0 and x + 1 != w and y + 1 != h) continue;
        if (sky.joins(y * w + x)) try queue.append(gpa, y * w + x);
    };
    _ = try art.flood.spread(gpa, &queue, w, h, .four, sky);
    for (0..w * h) |start| {
        if (!sky.joins(start)) continue;
        queue.clearRetainingCapacity();
        try queue.append(gpa, start);
        _ = try art.flood.spread(gpa, &queue, w, h, .four, sky);
        if (queue.items.len >= max_speck) continue;
        for (queue.items) |at| classes[at] = .other;
    }
}

// a sky px not yet reached
const Sky = struct {
    classes: []const raster_botany.Class,
    open: []bool,

    pub fn joins(self: Sky, at: usize) bool {
        if (self.open[at] or self.classes[at] != .sky) return false;
        self.open[at] = true;
        return true;
    }
};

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
    var classes: [w * 10]raster_botany.Class = @splat(.sky);
    for (1..9) |y| for (1..11) |x| {
        classes[y * w + x] = .wood;
    };
    classes[2 * w + 2] = .sky;
    for (4..8) |y| for (4..10) |x| {
        classes[y * w + x] = .sky;
    };
    try sky_specks_are_other(gpa, &classes, w, 10);
    try std.testing.expectEqual(raster_botany.Class.other, classes[2 * w + 2]);
    try std.testing.expectEqual(raster_botany.Class.sky, classes[5 * w + 5]);
    try std.testing.expectEqual(raster_botany.Class.sky, classes[0]);
}

pub const commands = [_]Command{
    .{
        .name = "structure",
        .args = "<png> <x y w h> <background colors> [wood c..] [leaf c..] [edge c..]",
        .help = "islands in a final image region; with wood colors: holes, poles, blunt tips",
        .run = command,
    },
};
