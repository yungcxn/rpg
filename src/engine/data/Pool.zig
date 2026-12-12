//! a small fixed pool of short lived things: a new one takes a free slot, else the oldest
const std = @import("std");
// T has a default value and pub fn live(T) bool; slots are handed out from a ring, so with
// equal lifetimes the ring's next slot is the oldest and a free one is found at once

pub fn Pool(comptime T: type, comptime n: usize) type {
    if (n > 256) @compileError("a Pool's ring index is a u8");
    return struct {
        const Self = @This();

        items: [n]T = @splat(.{}),
        next: u8 = 0,

        /// the first free slot from the ring's next on, else the oldest
        pub fn take(p: *Self) *T {
            return p.take_free() orelse p.hand_out(p.next);
        }

        /// the first free slot from the ring's next on, null when every slot is live
        pub fn take_free(p: *Self) ?*T {
            for (0..n) |k| {
                const i = (p.next + k) % n;
                if (!p.items[i].live()) return p.hand_out(i);
            }
            return null;
        }

        fn hand_out(p: *Self, i: usize) *T {
            p.next = @intCast((i + 1) % n);
            return &p.items[i];
        }
    };
}

test "Pool: a free slot first, else the oldest; the ring goes on after the taken one" {
    const Thing = struct {
        left: u8 = 0,
        pub fn live(s: @This()) bool {
            return s.left > 0;
        }
    };
    var p: Pool(Thing, 3) = .{};
    for (0..3) |k| p.take().* = .{ .left = @intCast(k + 1) };
    try std.testing.expectEqual(0, p.next);
    p.items[2].left = 0;
    const free = p.take();
    try std.testing.expectEqual(&p.items[2], free);
    free.left = 9;
    try std.testing.expectEqual(&p.items[0], p.take());
    try std.testing.expectEqual(&p.items[1], p.take());
    try std.testing.expectEqual(null, p.take_free());
}
