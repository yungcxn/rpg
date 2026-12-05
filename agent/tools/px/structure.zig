// px structure: islands on a final image (playbooks/art.txt step 4 structure). The background
// is every px of the given colors (or clear) reached from the region's border; what is left is
// drawn, and every drawn region apart from the largest one is an island
const std = @import("std");
const cli = @import("../cli.zig");
const Grid = @import("../Grid.zig");
const image_file = @import("../image_file.zig");
const palette_rgba = @import("../palette_rgba.zig");
const Ctx = @import("Ctx.zig");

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
    var background: u16 = 1;
    for (words[5..]) |word| {
        const index = std.fmt.parseInt(u8, word, 10) catch
            (if (word.len == 1) Grid.glyph_index(word[0]) else null) orelse return error.Color;
        if (index >= 16) return error.Color;
        background |= @as(u16, 1) << @intCast(index);
    }
    const px = try ctx.arena.alloc(u8, w * h);
    for (0..h) |y| for (0..w) |x| {
        const rgba = img.at(x0 + x, y0 + y);
        px[y * w + x] = if (rgba[3] == 0) 0 else try palette_rgba.index_of(rgba);
    };
    const found = try islands(ctx.arena, px, w, h, background);
    for (found) |island| {
        try out.print("island at {d},{d} to {d},{d} ({d} px)\n", .{
            x0 + island.box[0], y0 + island.box[1], x0 + island.box[2], y0 + island.box[3],
            island.px,
        });
    }
    if (found.len > 0) {
        try out.flush();
        return error.Structure;
    }
    try out.print("whole: one body in {d},{d} {d}x{d}\n", .{ x0, y0, w, h });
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
