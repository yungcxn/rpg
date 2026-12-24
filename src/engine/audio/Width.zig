//! width for sounds of one channel: a late short copy, one ear adds it, the other takes it off

const std = @import("std");
const audio_synth = @import("engine:audio/synth.zig");

const Width = @This();

const channels = 2;
const Tap = struct { back: u32, gain: i32 };
// three late copies, uneven so none makes a note, gains in 1/256
const taps = [_]Tap{
    .{ .back = 211, .gain = 150 },
    .{ .back = 389, .gain = -120 },
    .{ .back = longest_back, .gain = 90 },
};
const longest_back = 617;
const cap = 1024;

line: [cap]i32 = @splat(0),
at: u32 = 0,
// frames until all it was sent has come out: a silent line costs nothing
left: u32 = 0,

/// `sent`: a frame's sum of the wide sounds, null when none sounds; `out`: left, right pairs
pub fn add(self: *Width, sent: ?*const [audio_synth.block_frames]i32, out: []i32) void {
    const frames: u32 = @intCast(out.len / channels);
    if (sent != null) self.left = longest_back + frames;
    if (self.left == 0) return;
    self.left -|= frames;

    for (0..frames) |frame| {
        self.line[self.at] = if (sent) |sums| sums[frame] else 0;
        var late: i32 = 0;
        for (taps) |tap| late += self.line[(self.at + cap - tap.back) % cap] * tap.gain >> 8;
        self.at = (self.at + 1) % cap;
        out[frame * channels] += late;
        out[frame * channels + 1] -= late;
    }
}

test "width: a late copy against itself, both ears together hear nothing of it, then it rests" {
    const t = std.testing;
    const frames = audio_synth.block_frames;
    var width: Width = .{};
    var sent: [frames]i32 = @splat(0);
    sent[0] = 25600;
    var out: [5 * frames * channels]i32 = @splat(0);
    width.add(&sent, out[0 .. frames * channels]);
    for (1..5) |block| width.add(null, out[block * frames * channels ..][0 .. frames * channels]);
    var frame: usize = 0;
    while (frame < 5 * frames) : (frame += 1) {
        const late = for (taps) |tap| {
            if (tap.back == frame) break tap.gain * 100;
        } else 0;
        try t.expectEqual([2]i32{ late, -late }, out[frame * channels ..][0..channels].*);
    }
    try t.expectEqual(0, width.left);
    const rests = width;
    width.add(null, out[0 .. frames * channels]);
    try t.expectEqual(rests.at, width.at);
}
