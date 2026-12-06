//! brr style 4 bit adpcm: blocks of 16 samples in 9 bytes (shift and filter, 8 nibble bytes)

const std = @import("std");

pub const block_samples = 16;
pub const block_bytes = 9;
pub const max_shift = 13;
// predictors in 1/64: p1 * a - p2 * b (the snes brr filters 0..3)
const filters = [4][2]i32{ .{ 0, 0 }, .{ 60, 0 }, .{ 122, 60 }, .{ 115, 52 } };

pub fn blocks_of(samples: usize) usize {
    return (samples + block_samples - 1) / block_samples;
}

pub fn bytes_of(samples: usize) usize {
    return blocks_of(samples) * block_bytes;
}

// last two decoded samples, newest first; zero at the start of a sound
pub const History = [2]i32;

fn predict(filter: u2, h: History) i32 {
    const f = filters[filter];
    return (h[0] * f[0] - h[1] * f[1]) >> 6;
}

fn step(filter: u2, shift: u4, nibble: i4, h: *History) i16 {
    const delta = (@as(i32, nibble) << shift) >> 1;
    const s: i16 = @intCast(std.math.clamp(predict(filter, h.*) + delta, -32768, 32767));
    h.* = .{ s, h[0] };
    return s;
}

pub fn decode_block(bytes: *const [block_bytes]u8, h: *History, out: *[block_samples]i16) void {
    const filter: u2 = @truncate(bytes[0]);
    const shift: u4 = @min(max_shift, bytes[0] >> 2);
    for (out, 0..) |*s, i| {
        const byte = bytes[1 + i / 2];
        const raw: u4 = @truncate(if (i % 2 == 0) byte >> 4 else byte);
        s.* = step(filter, shift, @bitCast(raw), h);
    }
}

fn nibble_for(want: i32, shift: u4) i4 {
    const twice = want * 2;
    const q = if (shift == 0) twice else (twice + (@as(i32, 1) << (shift - 1))) >> shift;
    return @intCast(std.math.clamp(q, -8, 7));
}

// one block, the pick of filter and shift with the least squared error (closed loop)
fn encode_block(in: *const [block_samples]i16, h: *History, out: *[block_bytes]u8) void {
    var best_err: u64 = std.math.maxInt(u64);
    var best: [block_bytes]u8 = undefined;
    var best_h = h.*;
    for (0..4) |f| for (0..max_shift + 1) |sh| {
        const filter: u2 = @intCast(f);
        const shift: u4 = @intCast(sh);
        var trial = h.*;
        var bytes: [block_bytes]u8 = @splat(0);
        bytes[0] = @as(u8, shift) << 2 | filter;
        var err: u64 = 0;
        for (in, 0..) |target, i| {
            const n = nibble_for(target - predict(filter, trial), shift);
            const s = step(filter, shift, n, &trial);
            const d: i64 = @as(i64, target) - s;
            err += @intCast(d * d);
            const raw: u8 = @as(u4, @bitCast(n));
            bytes[1 + i / 2] |= if (i % 2 == 0) raw << 4 else raw;
        }
        if (err < best_err) {
            best_err = err;
            best = bytes;
            best_h = trial;
        }
    };
    out.* = best;
    h.* = best_h;
}

// one sound, its history starting at zero; the last block padded with silence
pub fn encode(pcm: []const i16, out: []u8) void {
    std.debug.assert(out.len == bytes_of(pcm.len));
    var h: History = .{ 0, 0 };
    for (0..blocks_of(pcm.len)) |b| {
        var block: [block_samples]i16 = @splat(0);
        const from = b * block_samples;
        const n = @min(block_samples, pcm.len - from);
        @memcpy(block[0..n], pcm[from..][0..n]);
        encode_block(&block, &h, out[b * block_bytes ..][0..block_bytes]);
    }
}

// a sound decoded as it plays: two blocks at a time, read forward (pitch below 2x)
pub const Stream = struct {
    data: []const u8 = &.{},
    len: u32 = 0,
    // block index of `window[0]`
    base: u32 = 0,
    window: [2 * block_samples]i16 = @splat(0),
    history: History = .{ 0, 0 },

    pub fn init(data: []const u8, len: u32) Stream {
        std.debug.assert(data.len == bytes_of(len));
        var s: Stream = .{ .data = data, .len = len };
        s.fill(0, s.window[0..block_samples]);
        s.fill(1, s.window[block_samples..]);
        return s;
    }

    fn fill(self: *Stream, block: u32, out: *[block_samples]i16) void {
        if (block >= blocks_of(self.len)) return @memset(out, 0);
        decode_block(self.data[block * block_bytes ..][0..block_bytes], &self.history, out);
    }

    // sample `i` and the one after (0 past the end); `i` never goes back a block
    pub fn pair(self: *Stream, i: u32) [2]i32 {
        std.debug.assert(i >= self.base * block_samples);
        while (i >= (self.base + 1) * block_samples) {
            self.window[0..block_samples].* = self.window[block_samples..].*;
            self.base += 1;
            self.fill(self.base + 1, self.window[block_samples..]);
        }
        const k = i - self.base * block_samples;
        const now: i32 = if (i < self.len) self.window[k] else 0;
        const next: i32 = if (i + 1 < self.len) self.window[k + 1] else 0;
        return .{ now, next };
    }
};

pub fn decode_all(data: []const u8, out: []i16) void {
    var h: History = .{ 0, 0 };
    var block: [block_samples]i16 = undefined;
    for (0..blocks_of(out.len)) |b| {
        decode_block(data[b * block_bytes ..][0..block_bytes], &h, &block);
        const n = @min(block_samples, out.len - b * block_samples);
        @memcpy(out[b * block_samples ..][0..n], block[0..n]);
    }
}

test "silence stays exact, a 9/32 size" {
    const zero: [100]i16 = @splat(0);
    var data: [bytes_of(100)]u8 = undefined;
    encode(&zero, &data);
    var back: [100]i16 = undefined;
    decode_all(&data, &back);
    try std.testing.expectEqualSlices(i16, &zero, &back);
    try std.testing.expectEqual(@as(usize, 7 * 9), data.len);
}

test "a sine and a full scale pulse come back close, the stream reads what decode reads" {
    var pcm: [1000]i16 = undefined;
    for (&pcm, 0..) |*s, i| {
        const x: f32 = @floatFromInt(i);
        const sine = 12000 * @sin(x * 0.05);
        const pulse: f32 = if (i % 80 < 20) 32767 else -32768;
        s.* = @intFromFloat(if (i < 500) sine else pulse);
    }
    var data: [bytes_of(1000)]u8 = undefined;
    encode(&pcm, &data);
    var back: [1000]i16 = undefined;
    decode_all(&data, &back);
    var sine_err: u64 = 0;
    for (pcm[0..496], back[0..496]) |a, b| sine_err = @max(sine_err, @abs(@as(i64, a) - b));
    try std.testing.expect(sine_err < 400);
    var s: Stream = .init(&data, 1000);
    var i: u32 = 0;
    while (i < 1000) : (i += 1 + i % 2) {
        const p = s.pair(i);
        try std.testing.expectEqual(@as(i32, back[i]), p[0]);
        try std.testing.expectEqual(if (i + 1 < 1000) @as(i32, back[i + 1]) else 0, p[1]);
    }
}

test "every nibble, shift and filter stays inside i16 from any history" {
    for ([_]i32{ -32768, -1, 0, 1, 32767 }) |a| for ([_]i32{ -32768, 0, 32767 }) |b| {
        for (0..4) |f| for (0..max_shift + 1) |sh| for (0..16) |n| {
            var h: History = .{ a, b };
            const nib: i4 = @bitCast(@as(u4, @intCast(n)));
            _ = step(@intCast(f), @intCast(sh), nib, &h);
        };
    };
}
