//! the sheet's free tiles as the packers take them: first fit from the top left

const std = @import("std");

const Free = @This();

taken: []bool,
wide: usize,

/// a map with only `rects` (tiles tx, ty, w, h) free
pub fn of(arena: std.mem.Allocator, wide: usize, high: usize, rects: []const [4]u8) !Free {
    const taken = try arena.alloc(bool, wide * high);
    @memset(taken, true);
    for (rects) |rect| for (rect[1]..@as(usize, rect[1]) + rect[3]) |ty| {
        @memset(taken[ty * wide + rect[0] ..][0..rect[2]], false);
    };
    return .{ .taken = taken, .wide = wide };
}

/// the first spot with `w` x `h` tiles free, taken at once; null: none left
pub fn take(self: *Free, w: usize, h: usize) ?[2]usize {
    const wide = self.wide;
    const high = self.taken.len / wide;
    if (h > high or w > wide) return null;
    for (0..high - h + 1) |ty| {
        var tx: usize = 0;
        next: while (tx + w <= wide) {
            for (ty..ty + h) |row| {
                const line = self.taken[row * wide + tx ..][0..w];
                const blocked = std.mem.lastIndexOfScalar(bool, line, true) orelse continue;
                tx += blocked + 1;
                continue :next;
            }
            for (ty..ty + h) |row| @memset(self.taken[row * wide + tx ..][0..w], true);
            return .{ tx, ty };
        }
    }
    return null;
}

/// how many tiles nobody took
pub fn left(self: *const Free) usize {
    return std.mem.count(bool, self.taken, &.{false});
}

test "boxes take the first free spot and never one twice" {
    const t = std.testing;
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const rects = [_][4]u8{ .{ 0, 0, 1, 4 }, .{ 1, 1, 1, 3 }, .{ 2, 0, 4, 4 } };
    var free = try Free.of(arena.allocator(), 6, 4, &rects);
    try t.expectEqual([2]usize{ 2, 0 }, free.take(3, 2).?);
    try t.expectEqual([2]usize{ 0, 1 }, free.take(2, 2).?);
    try t.expectEqual([2]usize{ 2, 2 }, free.take(4, 2).?);
    try t.expectEqual(null, free.take(2, 2));
    try t.expectEqual(24 - 1 - 6 - 4 - 8, free.left());
}
