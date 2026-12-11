//! random numbers: the xorshift32 sequence and the stateless hash rolls of a tick and a salt
// FIXME: six copies of one integer hash: game fx/particles.zig mix and mix below byte for
// byte, hash below, audio/speakers.zig scramble, world/Clouds.zig hash and the engine's own
// shaders/wind.zig hash (lowbias32 variants): one shader safe hash (pure u32 math, where
// the shaders can import it) beside this rng, every caller imports it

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

pub const ticks_per_second = 60;

pub fn mix(v0: u32, salt: u32) u32 {
    var v = v0 *% 0x9E3779B1 +% salt *% 0x85EBCA77;
    v = (v ^ v >> 15) *% 0x2C1B3C6D;
    return v ^ v >> 12;
}

pub fn hash(v0: u32, salt: u32) u32 {
    var v = mix(v0, salt);
    v = (v ^ v >> 16) *% 0x7FEB352D;
    v = (v ^ v >> 15) *% 0x846CA68B;
    return v ^ v >> 16;
}

pub fn chance(tick: u32, salt: u32, every_seconds: u32) bool {
    return mix(tick, salt) % (every_seconds * ticks_per_second) == 0;
}

pub fn poisson(tick: u32, salt: u32, per_minute: f32) bool {
    const p = per_minute / (60 * ticks_per_second);
    return @as(f32, @floatFromInt(hash(tick, salt))) < p * 4294967296.0;
}

pub fn since_slotted(tick: u32, salt: u32, slot: u32, percent: u32) ?u32 {
    const now = tick / slot;
    for ([2]u32{ now, now -% 1 }) |k| {
        if (k > now) continue;
        const bits = hash(k, salt);
        if (bits % 100 >= percent) continue;
        const at = k * slot + (bits >> 8) % slot;
        if (at <= tick) return tick - at;
    }
    return null;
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
