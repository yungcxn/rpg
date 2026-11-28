// the sound effects: chip voices in the spirit of the 16 color art, rendered at compile
// time (`engine.synth`), no audio files. the sim marks which ones fire each tick.
const std = @import("std");
const synth = @import("engine").synth;

pub const Sfx = enum { step, roll, pickup, talk, page, bag_open, bag_close, switch_item };
pub const Set = std.EnumSet(Sfx);

const Seg = synth.Segment;

// note frequencies (equal temperament)
const a5 = 880.0;
const c6 = 1046.5;
const e6 = 1318.5;
const g6 = 1568.0;
const c7 = 2093.0;

const step = synth.render(&.{
    .{ .wave = .noise, .dur = 0.03, .freq = 6000, .freq_end = 3000, .vol = 0.16 },
});
const roll = synth.render(&.{
    .{ .wave = .noise, .dur = 0.16, .freq = 2400, .freq_end = 500, .vol = 0.3 },
});
const pickup = synth.render(&.{
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.05, .freq = c6, .vol = 0.3, .vol_end = 0.3 },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.05, .freq = e6, .vol = 0.3, .vol_end = 0.3 },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.05, .freq = g6, .vol = 0.3, .vol_end = 0.3 },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.16, .freq = c7, .vol = 0.3 },
});
const talk = synth.render(&.{
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.03, .freq = 740, .vol = 0.15 },
});
const page = synth.render(&.{
    .{ .wave = .triangle, .dur = 0.07, .freq = 660, .freq_end = 990, .vol = 0.4 },
});
const bag_open = synth.render(&.{
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.04, .freq = a5, .vol = 0.22, .vol_end = 0.22 },
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.07, .freq = e6, .vol = 0.22 },
});
const bag_close = synth.render(&.{
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.04, .freq = e6, .vol = 0.22, .vol_end = 0.22 },
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.07, .freq = a5, .vol = 0.22 },
});
const switch_item = synth.render(&.{
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.025, .freq = 1760, .vol = 0.2, .vol_end = 0.2 },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.03, .freq = 1320, .vol = 0.2 },
});

pub const samples = std.enums.EnumArray(Sfx, []const i16).init(.{
    .step = &step,
    .roll = &roll,
    .pickup = &pickup,
    .talk = &talk,
    .page = &page,
    .bag_open = &bag_open,
    .bag_close = &bag_close,
    .switch_item = &switch_item,
});

test "every sound has samples, all short" {
    for (std.enums.values(Sfx)) |s| {
        const n = samples.get(s).len;
        try std.testing.expect(n > 0 and n < synth.rate / 2);
    }
}
