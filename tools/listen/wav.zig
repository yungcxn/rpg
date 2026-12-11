//! the wav file header of a clip: s16 at the game's rate and channels

const std = @import("std");
const builtin = @import("builtin");
const engine = @import("engine");

const rate = engine.synth.rate;
const channels = engine.Mixer.channels;

comptime {
    // the mix is written as it lies in memory and wav is little endian
    std.debug.assert(builtin.cpu.arch.endian() == .little);
}

pub const Wav = extern struct {
    riff: [4]u8 = "RIFF".*,
    riff_size: u32,
    wave_fmt: [8]u8 = "WAVEfmt ".*,
    fmt_size: u32 = 16,
    format: u16 = pcm_format,
    num_channels: u16 = channels,
    sample_rate: u32 = rate,
    byte_rate: u32 = rate * frame_bytes,
    block_align: u16 = frame_bytes,
    bits_per_sample: u16 = 16,
    data: [4]u8 = "data".*,
    data_size: u32,

    const pcm_format = 1;
    pub const frame_bytes = channels * 2;

    pub fn header(data_size: usize) [@sizeOf(Wav)]u8 {
        return std.mem.toBytes(Wav{
            .riff_size = @intCast(@sizeOf(Wav) - 8 + data_size),
            .data_size = @intCast(data_size),
        });
    }
};

test "the wav header: 44 bytes, s16 stereo at the game's rate, its sizes" {
    const t = std.testing;
    const h = Wav.header(4 * rate);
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
