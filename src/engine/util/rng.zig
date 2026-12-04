// xorshift32: a few shifts a draw, no allocation, the same stream for the same seed
const Rng = @This();

const seed_mix = 0x9E3779B1;

state: u32,

// the seed mixed so that small seeds (bed numbers) start far apart; never a zero state
pub fn init(seed: u32) Rng {
    return .{ .state = seed *% seed_mix | 1 };
}

pub fn next(self: *Rng) u32 {
    self.state ^= self.state << 13;
    self.state ^= self.state >> 17;
    self.state ^= self.state << 5;
    return self.state;
}

test "the same seed gives the same stream, a state never reaches zero" {
    const std = @import("std");
    var a: Rng = .init(3);
    var b: Rng = .init(3);
    for (0..100) |_| {
        const drawn = a.next();
        try std.testing.expectEqual(drawn, b.next());
        try std.testing.expect(drawn != 0);
    }
}
