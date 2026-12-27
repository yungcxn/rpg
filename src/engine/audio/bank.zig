//! a game's sounds as one adpcm blob by an id enum: the clips the mixer plays, decoded on demand

const std = @import("std");
const adpcm = @import("engine:audio/adpcm.zig");

/// `Encoded` holds three slices, `offsets`: each sound's first sample by its id's index, the total
/// last; `data`: the sounds encoded one after another in id order; `widths`: how wide each stands
/// (`Clip.width`)
// a type, not the slices: the compiler spells every byte of a slice into each name in here
pub fn Of(comptime Id: type, comptime Encoded: type) type {
    const offsets: []const usize = Encoded.offsets;
    const widths: []const u8 = Encoded.widths;
    const data: []const u8 = Encoded.data;
    return struct {
        // where each sound's bytes start in `data`, one past the end last
        const starts = blk: {
            @setEvalBranchQuota(1000 + 10 * offsets.len);
            var out: [offsets.len]usize = undefined;
            out[0] = 0;
            for (out[1..], offsets[0 .. out.len - 1], offsets[1..], 0..) |*next, start, end, i| {
                next.* = out[i] + adpcm.bytes_of(end - start);
            }
            break :blk out;
        };
        comptime {
            const stale = data.len != starts[starts.len - 1];
            if (stale) @compileError("the sound blob is stale: rebuild");
        }

        pub fn clip(sound: Id) adpcm.Clip {
            const index: usize = @backingInt(sound);
            const len: u32 = @intCast(offsets[index + 1] - offsets[index]);
            var made: adpcm.Clip = .init(data[starts[index]..starts[index + 1]], len);
            made.width = widths[index];
            return made;
        }

        /// every sound by id, the table the mixer plays sounds from
        pub const clips = blk: {
            @setEvalBranchQuota(100_000);
            var out: [offsets.len - 1]adpcm.Clip = undefined;
            for (std.enums.values(Id)) |sound| out[@backingInt(sound)] = clip(sound);
            break :blk out;
        };

        // every sound decoded once, on the first call, for the tests and tools that read samples
        var all_decoded: [offsets[offsets.len - 1]]i16 = undefined;
        var decoded_yet = false;

        pub fn decoded(sound: Id) []const i16 {
            if (!decoded_yet) for (std.enums.values(Id)) |each| {
                const index: usize = @backingInt(each);
                adpcm.decode_all(clip(each).data, all_decoded[offsets[index]..offsets[index + 1]]);
            };
            decoded_yet = true;
            const index: usize = @backingInt(sound);
            return all_decoded[offsets[index]..offsets[index + 1]];
        }
    };
}

test "a bank cuts its blob at the offsets and decodes each sound to its length" {
    const Id = enum { low, high };
    const low_bytes = comptime adpcm.bytes_of(20);
    const encoded_both = comptime blk: {
        @setEvalBranchQuota(100_000);
        var pcm: [60]i16 = undefined;
        for (&pcm, 0..) |*sample, i| sample.* = @intCast(i * 100);
        var out: [low_bytes + adpcm.bytes_of(40)]u8 = undefined;
        adpcm.encode(pcm[0..20], out[0..low_bytes]);
        adpcm.encode(pcm[20..], out[low_bytes..]);
        break :blk out;
    };
    const Sounds = Of(Id, struct {
        const offsets: []const usize = &.{ 0, 20, 60 };
        const widths: []const u8 = &.{ 0, 90 };
        const data: []const u8 = &encoded_both;
    });
    try std.testing.expect(@typeName(Sounds).len < 200);
    try std.testing.expectEqual(@as(u32, 20), Sounds.clips[0].len);
    try std.testing.expectEqual(@as(u32, 40), Sounds.clip(.high).len);
    try std.testing.expectEqual([2]u8{ 0, 90 }, .{ Sounds.clips[0].width, Sounds.clips[1].width });
    var high: [40]i16 = undefined;
    adpcm.decode_all(encoded_both[low_bytes..], &high);
    try std.testing.expectEqualSlices(i16, &high, Sounds.decoded(.high));
}
