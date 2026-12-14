//! a small fixed pool of short lived things: a new one takes a free slot, else the oldest
const std = @import("std");
// T has a default value and pub fn live(T) bool; slots are handed out from a ring, so with
// equal lifetimes the ring's next slot is the oldest and a free one is found at once

pub fn Pool(comptime T: type, comptime capacity: usize) type {
    if (capacity > 256) @compileError("a Pool's ring index is a u8");
    return struct {
        const Self = @This();

        items: [capacity]T = @splat(.{}),
        next: u8 = 0,

        /// the first free slot from the ring's next on, else the oldest
        pub fn take(self: *Self) *T {
            return self.take_free() orelse self.hand_out(self.next);
        }

        /// the first free slot from the ring's next on, null when every slot is live
        pub fn take_free(self: *Self) ?*T {
            for (0..capacity) |k| {
                const i = (self.next + k) % capacity;
                if (!self.items[i].live()) return self.hand_out(i);
            }
            return null;
        }

        fn hand_out(self: *Self, index: usize) *T {
            self.next = @intCast((index + 1) % capacity);
            return &self.items[index];
        }
    };
}

test "Pool: a free slot first, else the oldest; the ring goes on after the taken one" {
    const Thing = struct {
        left: u8 = 0,
        pub fn live(self: @This()) bool {
            return self.left > 0;
        }
    };
    var pool: Pool(Thing, 3) = .{};
    for (0..3) |k| pool.take().* = .{ .left = @intCast(k + 1) };
    try std.testing.expectEqual(0, pool.next);
    pool.items[2].left = 0;
    const free = pool.take();
    try std.testing.expectEqual(&pool.items[2], free);
    free.left = 9;
    try std.testing.expectEqual(&pool.items[0], pool.take());
    try std.testing.expectEqual(&pool.items[1], pool.take());
    try std.testing.expectEqual(null, pool.take_free());
}
