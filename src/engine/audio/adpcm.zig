//! brr style 4 bit adpcm: blocks of 16 samples in 9 bytes (shift and filter, 8 nibble bytes)

const std = @import("std");

const block_samples = 16;
const block_bytes = 9;
const max_shift = 13;
// predictors in 1/64: p1 * a - p2 * b (the snes brr filters 0..3)
const filters = [4][2]i32{ .{ 0, 0 }, .{ 60, 0 }, .{ 122, 60 }, .{ 115, 52 } };

pub fn blocks_of(samples: usize) usize {
    return (samples + block_samples - 1) / block_samples;
}

pub fn bytes_of(samples: usize) usize {
    return blocks_of(samples) * block_bytes;
}

// one encoded sound: `len` samples in `bytes_of(len)` bytes
pub const Clip = struct {
    data: []const u8 = &.{},
    len: u32 = 0,
    // how wide it stands between the ears (audio/Width.zig): 0 one point, 255 the widest
    width: u8 = 0,

    pub fn init(data: []const u8, len: u32) Clip {
        std.debug.assert(data.len == bytes_of(len));
        return .{ .data = data, .len = len };
    }
};

// last two decoded samples, newest first; zero at the start of a sound

fn predict(filter: u2, history: [2]i32) i32 {
    const weights = filters[filter];
    return (history[0] * weights[0] - history[1] * weights[1]) >> 6;
}

fn step(filter: u2, shift: u4, nibble: i4, history: *[2]i32) i16 {
    const delta = (@as(i32, nibble) << shift) >> 1;
    const predicted = predict(filter, history.*);
    const sample: i16 = @intCast(std.math.clamp(predicted + delta, -32768, 32767));
    // a result location aggregate writes element 0 before it reads history[0]
    const last = history[0];
    history.* = .{ sample, last };
    return sample;
}

fn decode_block(
    bytes: *const [block_bytes]u8,
    history: *[2]i32,
    out: *[block_samples]i16,
) void {
    const filter: u2 = @truncate(bytes[0]);
    const shift: u4 = @min(max_shift, bytes[0] >> 2);
    // a local: two 4 B stores read back as one 8 B load would miss store forwarding each sample
    var local = history.*;
    for (out, 0..) |*sample, i| {
        const byte = bytes[1 + i / 2];
        const raw: u4 = @truncate(if (i % 2 == 0) byte >> 4 else byte);
        sample.* = step(filter, shift, @bitCast(raw), &local);
    }
    history.* = local;
}

fn nibble_for(want: i32, shift: u4) i4 {
    const twice = want * 2;
    const rounded = if (shift == 0) twice else (twice + (@as(i32, 1) << (shift - 1))) >> shift;
    return @intCast(std.math.clamp(rounded, -8, 7));
}

// the shift whose nibble range just holds the block's largest open loop residual
fn fitting_shift(filter: u2, in: *const [block_samples]i16, history: [2]i32) u4 {
    var past = history;
    var most: i32 = 0;
    for (in) |sample| {
        const residual: i32 = @intCast(@abs(sample - predict(filter, past)));
        most = @max(most, residual);
        const last = past[0];
        past = .{ sample, last };
    }
    var shift: u4 = 0;
    while (shift < max_shift and @as(i32, 7) << shift >> 1 < most) shift += 1;
    return shift;
}

// one block, the pick of filter and shift with the least squared error (closed loop); per
// filter only the shifts next to the fitting one (all 14: a 1.8 s bake, these 0.5 s, the same
// snr, 2026-12-06)
fn encode_block(in: *const [block_samples]i16, history: *[2]i32, out: *[block_bytes]u8) void {
    var best_error: u64 = std.math.maxInt(u64);
    var best: [block_bytes]u8 = undefined;
    var best_history = history.*;

    for (0..4) |filter_index| {
        const filter: u2 = @intCast(filter_index);
        const fit = fitting_shift(filter, in, history.*);
        // usize bounds: a comptime encode narrows a known u4 sum and overflows
        const widest: usize = @min(max_shift, @as(usize, fit) + 1);
        for (fit -| 1..widest + 1) |shift_index| {
            const shift: u4 = @intCast(shift_index);
            var trial = history.*;
            var bytes: [block_bytes]u8 = @splat(0);
            bytes[0] = @as(u8, shift) << 2 | filter;

            var squared_error: u64 = 0;
            for (in, 0..) |target, i| {
                const nibble = nibble_for(target - predict(filter, trial), shift);
                const decoded = step(filter, shift, nibble, &trial);
                const miss: i64 = @as(i64, target) - decoded;
                squared_error += @intCast(miss * miss);
                const raw: u8 = @as(u4, @bitCast(nibble));
                bytes[1 + i / 2] |= if (i % 2 == 0) raw << 4 else raw;
            }

            if (squared_error < best_error) {
                best_error = squared_error;
                best = bytes;
                best_history = trial;
            }
        }
    }
    out.* = best;
    history.* = best_history;
}

// one sound, its history starting at zero; the last block padded with silence
pub fn encode(pcm: []const i16, out: []u8) void {
    std.debug.assert(out.len == bytes_of(pcm.len));
    var history: [2]i32 = .{ 0, 0 };
    for (0..blocks_of(pcm.len)) |block_index| {
        var block: [block_samples]i16 = @splat(0);
        const from = block_index * block_samples;
        const count = @min(block_samples, pcm.len - from);
        @memcpy(block[0..count], pcm[from..][0..count]);
        encode_block(&block, &history, out[block_index * block_bytes ..][0..block_bytes]);
    }
}

// a sound decoded as it plays: two blocks at a time, read forward (pitch below 2x); the clip's
// bytes are passed in, so the stream is a plain value (a state dump keeps it)
pub const Stream = struct {
    len: u32 = 0,
    // block index of `window[0]`
    base: u32 = 0,
    window: [2 * block_samples]i16 = @splat(0),
    history: [2]i32 = .{ 0, 0 },

    pub fn init(clip: Clip) Stream {
        var stream: Stream = .{ .len = clip.len };
        stream.fill(clip.data, 0, stream.window[0..block_samples]);
        stream.fill(clip.data, 1, stream.window[block_samples..]);
        return stream;
    }

    fn fill(self: *Stream, data: []const u8, block: u32, out: *[block_samples]i16) void {
        if (block >= blocks_of(self.len)) return @memset(out, 0);
        decode_block(data[block * block_bytes ..][0..block_bytes], &self.history, out);
    }

    // sample `i` and the one after (0 past the end) of the clip's `data`; `i` never goes back
    // a block
    pub fn pair(self: *Stream, data: []const u8, i: u32) [2]i32 {
        std.debug.assert(i >= self.base * block_samples);
        while (i >= (self.base + 1) * block_samples) {
            self.window[0..block_samples].* = self.window[block_samples..].*;
            self.base += 1;
            self.fill(data, self.base + 1, self.window[block_samples..]);
        }

        const at = i - self.base * block_samples;
        const now: i32 = if (i < self.len) self.window[at] else 0;
        const next: i32 = if (i + 1 < self.len) self.window[at + 1] else 0;
        return .{ now, next };
    }
};

pub fn decode_all(data: []const u8, out: []i16) void {
    var history: [2]i32 = .{ 0, 0 };
    var block: [block_samples]i16 = undefined;
    for (0..blocks_of(out.len)) |block_index| {
        decode_block(data[block_index * block_bytes ..][0..block_bytes], &history, &block);
        const count = @min(block_samples, out.len - block_index * block_samples);
        @memcpy(out[block_index * block_samples ..][0..count], block[0..count]);
    }
}

test "the history keeps the sample before the last" {
    var history: [2]i32 = .{ 0, 0 };
    _ = step(0, 12, 1, &history);
    _ = step(0, 12, 2, &history);
    try std.testing.expectEqual([2]i32{ 4096, 2048 }, history);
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
    var s: Stream = .init(.init(&data, 1000));
    var i: u32 = 0;
    while (i < 1000) : (i += 1 + i % 2) {
        const p = s.pair(&data, i);
        try std.testing.expectEqual(@as(i32, back[i]), p[0]);
        try std.testing.expectEqual(if (i + 1 < 1000) @as(i32, back[i + 1]) else 0, p[1]);
    }
}

// the prediction is linear in the history: its corners bound every history in between
test "every nibble, shift and filter stays inside i16 from any history" {
    for ([_]i32{ -32768, -1, 0, 1, 32767 }) |a| for ([_]i32{ -32768, 0, 32767 }) |b| {
        for (0..4) |f| for (0..max_shift + 1) |sh| for (0..16) |n| {
            var h: [2]i32 = .{ a, b };
            const nib: i4 = @bitCast(@as(u4, @intCast(n)));
            _ = step(@intCast(f), @intCast(sh), nib, &h);
        };
    };
}

test "random bytes decode without a fault, the stream reading what decode reads at any pace" {
    var prng: std.Random.DefaultPrng = .init(0x5fadc);
    const r = prng.random();
    var data: [bytes_of(400)]u8 = undefined;
    var back: [400]i16 = undefined;
    for (0..2000) |_| {
        const len = r.intRangeAtMost(u32, 1, 400);
        const clip: Clip = .init(data[0..bytes_of(len)], len);
        r.bytes(data[0..clip.data.len]);
        decode_all(clip.data, back[0..len]);
        var s: Stream = .init(clip);
        var i: u32 = 0;
        while (i < len + block_samples) : (i += r.uintAtMost(u32, 2)) {
            const p = s.pair(clip.data, i);
            try std.testing.expectEqual(if (i < len) @as(i32, back[i]) else 0, p[0]);
            try std.testing.expectEqual(if (i + 1 < len) @as(i32, back[i + 1]) else 0, p[1]);
        }
    }
}
