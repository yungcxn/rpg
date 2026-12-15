//! a wav file of a clip: s16 at the game's rate and channels, its header written last

const std = @import("std");
const builtin = @import("builtin");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");
const engine_audio_synth = @import("engine:audio/synth.zig");

pub const frame_bytes = EngineAudioMixer.channels * 2;
pub const header_bytes = @sizeOf(Header);

const Header = extern struct {
    riff: [4]u8 = "RIFF".*,
    riff_size: u32,
    wave_fmt: [8]u8 = "WAVEfmt ".*,
    fmt_size: u32 = 16,
    format: u16 = 1,
    num_channels: u16 = EngineAudioMixer.channels,
    sample_rate: u32 = engine_audio_synth.rate,
    byte_rate: u32 = engine_audio_synth.rate * frame_bytes,
    block_align: u16 = frame_bytes,
    bits_per_sample: u16 = 16,
    data: [4]u8 = "data".*,
    data_size: u32,
};

comptime {
    // the mix is written as it lies in memory and wav is little endian
    std.debug.assert(builtin.cpu.arch.endian() == .little);
}

/// a writer for the samples, the header's room held in front
pub fn begin(gpa: std.mem.Allocator) !std.Io.Writer.Allocating {
    var out: std.Io.Writer.Allocating = .init(gpa);
    try out.writer.splatByteAll(0, header_bytes);
    return out;
}

/// the whole file: the header written over its room
pub fn finish(out: *std.Io.Writer.Allocating) []u8 {
    const all = out.written();
    all[0..header_bytes].* = header(all.len - header_bytes);
    return all;
}

pub fn header(data_size: usize) [header_bytes]u8 {
    return std.mem.toBytes(Header{
        .riff_size = @intCast(header_bytes - 8 + data_size),
        .data_size = @intCast(data_size),
    });
}

test "the wav header: 44 bytes, s16 stereo at the game's rate, its sizes" {
    const t = std.testing;
    const rate = engine_audio_synth.rate;
    const h = header(4 * rate);
    try t.expectEqual(44, h.len);
    try t.expectEqualStrings("RIFF", h[0..4]);
    try t.expectEqualStrings("WAVEfmt ", h[8..16]);
    try t.expectEqualStrings("data", h[36..40]);
    const int = std.mem.readInt;
    try t.expectEqual(36 + 4 * rate, int(u32, h[4..8], .little));
    try t.expectEqual(2, int(u16, h[22..24], .little));
    try t.expectEqual(rate, int(u32, h[24..28], .little));
    try t.expectEqual(4 * rate, int(u32, h[28..32], .little));
    try t.expectEqual(16, int(u16, h[34..36], .little));
    try t.expectEqual(4 * rate, int(u32, h[40..44], .little));
}
