// sums up to `voices` sounds into one stream, pure and allocation free. a new sound takes a
// free voice or the one closest to its end.
const std = @import("std");

const Mixer = @This();

pub const voices = 8;

sound: [voices][]const i16 = @splat(&.{}),
pos: [voices]u32 = @splat(0),

pub fn play(self: *Mixer, samples: []const i16) void {
    var pick: usize = 0;
    var least: usize = std.math.maxInt(usize);
    for (self.sound, self.pos, 0..) |s, p, i| {
        const left = s.len - p;
        if (left < least) {
            least = left;
            pick = i;
        }
    }
    self.sound[pick] = samples;
    self.pos[pick] = 0;
}

pub fn mix(self: *Mixer, out: []i16) void {
    for (out, 0..) |*o, k| {
        var sum: i32 = 0;
        for (self.sound, self.pos) |s, p| {
            if (p + k < s.len) sum += s[p + k];
        }
        o.* = @intCast(std.math.clamp(sum, std.math.minInt(i16), std.math.maxInt(i16)));
    }
    for (&self.sound, &self.pos) |*s, *p| {
        p.* = @intCast(@min(s.len, p.* + out.len));
    }
}

test "mix sums voices, clamps, and voices end" {
    const t = std.testing;
    var m: Mixer = .{};
    const a = [_]i16{ 1000, 1000, 1000 };
    const loud = [_]i16{ 30000, 30000 };
    m.play(&a);
    m.play(&loud);
    var out: [4]i16 = undefined;
    m.mix(&out);
    try t.expectEqual([4]i16{ 31000, 31000, 1000, 0 }, out);
    m.play(&loud);
    m.play(&loud);
    m.mix(&out);
    try t.expectEqual(@as(i16, std.math.maxInt(i16)), out[0]);
}

test "a new sound takes the voice closest to its end when all are busy" {
    var m: Mixer = .{};
    const long: [10]i16 = @splat(1);
    const short: [3]i16 = @splat(2);
    for (0..voices - 1) |_| m.play(&long);
    m.play(&short);
    const fresh: [5]i16 = @splat(7);
    m.play(&fresh);
    try std.testing.expectEqual(@as(usize, 5), m.sound[voices - 1].len);
}
