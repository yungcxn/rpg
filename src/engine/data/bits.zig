//! a big fixed set of bits, one a tile, read and written through a pointer

// std.StaticBitSet.isSet takes the set by value: at 985k bits every test copied all 123 KB, 2.8 us
// in ReleaseFast
const std = @import("std");

const word_bits = 64;

pub fn Of(comptime n: usize) type {
    return extern struct {
        const Self = @This();

        words: [std.math.divCeil(usize, n, word_bits) catch unreachable]u64,

        pub const len = n;
        pub const empty: Self = .{ .words = @splat(0) };
        // the bits past n stay clear, so whole words compare and walk
        pub const full: Self = blk: {
            var set_all: Self = .{ .words = @splat(~@as(u64, 0)) };
            if (n % word_bits != 0) {
                set_all.words[n / word_bits] = (@as(u64, 1) << (n % word_bits)) - 1;
            }
            break :blk set_all;
        };

        pub fn isSet(self: *const Self, i: usize) bool {
            std.debug.assert(i < n);
            return self.words[i / word_bits] & bit(i) != 0;
        }

        pub fn set(self: *Self, i: usize) void {
            std.debug.assert(i < n);
            self.words[i / word_bits] |= bit(i);
        }

        pub fn unset(self: *Self, i: usize) void {
            std.debug.assert(i < n);
            self.words[i / word_bits] &= ~bit(i);
        }

        pub fn setValue(self: *Self, i: usize, value: bool) void {
            if (value) self.set(i) else self.unset(i);
        }

        /// the first set bit from `from` on
        pub fn next_set(self: *const Self, from: usize) ?usize {
            if (from >= n) return null;
            var k = from / word_bits;
            var word = self.words[k] & (~@as(u64, 0) << @intCast(from % word_bits));
            while (word == 0) {
                k += 1;
                if (k == self.words.len) return null;
                word = self.words[k];
            }
            return k * word_bits + @ctz(word);
        }

        /// bits `from` up to `count` (at most 64) on, the first lowest
        pub fn run(self: *const Self, from: usize, count: u7) u64 {
            std.debug.assert(count > 0 and count <= word_bits and from + count <= n);
            const k = from / word_bits;
            const shift: u7 = @intCast(from % word_bits);
            var found = self.words[k] >> @intCast(shift);
            // the last word has no next
            const spills = shift + count > word_bits;
            if (spills) found |= self.words[k + 1] << @intCast(word_bits - shift);
            return found & (~@as(u64, 0) >> @intCast(word_bits - count));
        }

        fn bit(i: usize) u64 {
            return @as(u64, 1) << @intCast(i % word_bits);
        }
    };
}

test "bits against an array of bools: every write, read and walk, over a word's edge" {
    inline for (.{ 16, 64, 130 }) |n| {
        const Bits = Of(n);
        var bits: Bits = .empty;
        var twin: [n]bool = @splat(false);
        var prng = std.Random.DefaultPrng.init(n);
        const random = prng.random();
        for (0..2000) |_| {
            const i = random.uintLessThan(usize, n);
            const value = random.boolean();
            bits.setValue(i, value);
            twin[i] = value;
            const from = random.uintLessThan(usize, n + 1);
            const next = for (from..n) |k| {
                if (twin[k]) break k;
            } else null;
            try std.testing.expectEqual(next, bits.next_set(from));
            const count = random.intRangeAtMost(u7, 1, @intCast(@min(n, word_bits)));
            const start = random.uintAtMost(usize, @as(usize, n) - count);
            var want: u64 = 0;
            for (0..count) |k| want |= @as(u64, @intFromBool(twin[start + k])) << @intCast(k);
            try std.testing.expectEqual(want, bits.run(start, count));
        }
        for (twin, 0..) |value, i| try std.testing.expectEqual(value, bits.isSet(i));
        var all: Bits = .empty;
        for (0..n) |i| all.set(i);
        try std.testing.expectEqual(Bits.full, all);
        for (0..n) |i| all.unset(i);
        try std.testing.expectEqual(Bits.empty, all);
    }
}
