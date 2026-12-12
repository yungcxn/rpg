//! the art tools' one flood fill: the px a region's seeds reach, 4 or 8 way, in a queue

const std = @import("std");

pub const Ways = enum { four, eight };

/// spreads from the seeds already in `queue` (the caller took them) to every in bounds
/// neighbour `context.joins(at)` takes (it marks what it takes); the queue ends holding the
/// whole region. Returns the region's box x0 y0 x1 y1 (w h 0 0 when the queue was empty)
pub fn spread(
    gpa: std.mem.Allocator,
    queue: *std.ArrayList(usize),
    w: usize,
    h: usize,
    ways: Ways,
    context: anytype,
) ![4]usize {
    var box: [4]usize = .{ w, h, 0, 0 };
    var head: usize = 0;
    while (head < queue.items.len) : (head += 1) {
        const at = queue.items[head];
        const x = at % w;
        const y = at / w;
        box = .{ @min(box[0], x), @min(box[1], y), @max(box[2], x), @max(box[3], y) };
        for (0..3) |dy| for (0..3) |dx| {
            if (dx == 1 and dy == 1) continue;
            if (ways == .four and dx != 1 and dy != 1) continue;
            if (x + dx < 1 or y + dy < 1 or x + dx > w or y + dy > h) continue;
            const near = (y + dy - 1) * w + x + dx - 1;
            if (context.joins(near)) try queue.append(gpa, near);
        };
    }
    return box;
}

test "spread: four way stops at a diagonal, eight way crosses it, no row wraps" {
    const gpa = std.testing.allocator;
    // 3 x 3: a diagonal of ones, and a one at the right end of row 0 beside row 1's start
    const px = [_]u8{
        1, 0, 1,
        1, 1, 0,
        0, 0, 1,
    };
    const Take = struct {
        px: []const u8,
        seen: []bool,
        fn joins(self: @This(), at: usize) bool {
            if (self.px[at] == 0 or self.seen[at]) return false;
            self.seen[at] = true;
            return true;
        }
    };
    var queue: std.ArrayList(usize) = .empty;
    defer queue.deinit(gpa);
    for ([_]Ways{ .four, .eight }, [_]usize{ 3, 5 }) |ways, size| {
        var seen: [9]bool = @splat(false);
        seen[0] = true;
        queue.clearRetainingCapacity();
        try queue.append(gpa, 0);
        const box = try spread(gpa, &queue, 3, 3, ways, Take{ .px = &px, .seen = &seen });
        try std.testing.expectEqual(size, queue.items.len);
        if (ways == .eight) try std.testing.expectEqual([4]usize{ 0, 0, 2, 2 }, box);
    }
}
