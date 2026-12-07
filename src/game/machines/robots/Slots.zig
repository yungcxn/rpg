//! a sparse side table for the few robots of one kind: a row each, found by robot index

const types = @import("types.zig");

pub fn Slots(comptime Row: type) type {
    return struct {
        const Self = @This();
        const no_slot = 255;
        const none: Row = .{};

        n: u8 = 0,
        rows: [types.max]Row = @splat(.{}),
        slot: [types.max]u8 = @splat(no_slot),

        pub fn add(s: *Self, i: usize) void {
            s.slot[i] = s.n;
            s.n += 1;
        }

        pub fn has(s: *const Self, i: usize) bool {
            return s.slot[i] != no_slot;
        }

        pub fn at(s: *Self, i: usize) *Row {
            return &s.rows[s.slot[i]];
        }

        pub fn of(s: *const Self, i: usize) *const Row {
            return if (s.has(i)) &s.rows[s.slot[i]] else &none;
        }

        pub fn used(s: anytype) @TypeOf(s.rows[0..s.n]) {
            return s.rows[0..s.n];
        }
    };
}
