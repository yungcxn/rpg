//! random numbers: the xorshift32 sequence and the stateless hash rolls of a tick and a salt

const shader_layout = @import("engine:shader/layout.zig");
const shader_hash = @import("engine:shader/hash.zig");
const Rng = @This();

state: u32,

// the seed mixed so that small seeds (bed numbers) start far apart; never a zero state
pub fn init(seed: u32) Rng {
    return .{ .state = seed *% shader_hash.golden | 1 };
}

pub fn next(self: *Rng) u32 {
    self.state ^= self.state << 13;
    self.state ^= self.state >> 17;
    self.state ^= self.state << 5;
    return self.state;
}

pub fn mix(v0: u32, salt: u32) u32 {
    var v = v0 *% shader_hash.golden +% salt *% 0x85EBCA77;
    v = (v ^ v >> 15) *% 0x2C1B3C6D;
    return v ^ v >> 12;
}

pub fn hash(v0: u32, salt: u32) u32 {
    return shader_hash.lowbias32(mix(v0, salt));
}

pub fn chance(tick: u32, salt: u32, comptime every_seconds: u32) bool {
    return mix(tick, salt) % (every_seconds * shader_layout.ticks_per_second) == 0;
}

pub fn poisson(tick: u32, salt: u32, per_minute: f32) bool {
    const per_tick = per_minute / (60 * shader_layout.ticks_per_second);
    return @as(f32, @floatFromInt(hash(tick, salt))) < per_tick * 4294967296.0;
}

pub fn since_slotted(tick: u32, salt: u32, slot: u32, percent: u32) ?u32 {
    const now = tick / slot;
    for ([2]u32{ now, now -% 1 }) |slot_index| {
        if (slot_index > now) continue;
        const bits = hash(slot_index, salt);
        if (bits % 100 >= percent) continue;

        const at = slot_index * slot + (bits >> 8) % slot;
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
