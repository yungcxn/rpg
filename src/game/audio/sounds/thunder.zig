//! chip recipes of A Billion Volt, the thunder scroll: the strike called, the charge full

const recipe = @import("recipe.zig");

const Seg = recipe.Seg;

// the strike is called: the air crackles and hums rising toward the beat it comes down
pub const strike_call: []const Seg = &.{
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.22,
        .freq = 180,
        .freq_end = 420,
        .vol = 0.03,
        .vol_end = 0.12,
        .detune = 1902,
    },
    .{ .wave = .noise, .dur = 0.08, .freq = 7000, .freq_end = 9000, .vol = 0.1, .vol_end = 0.02 },
};

// the charge is full: a quick electric whine up to a bright tick
pub const thunder_ready: []const Seg = &.{
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.07,
        .freq = 600,
        .freq_end = 1500,
        .vol = 0.04,
        .vol_end = 0.12,
    },
    .{ .wave = .noise, .dur = 0.03, .freq = 11000, .vol = 0.12, .vol_end = 0.02, .soft = 0.2 },
};

// the called strike lands right there: a ripping crack, then a short rolling boom
pub const lightning_strike: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.004, .freq = 16000, .vol = 0.45, .vol_end = 0.4, .attack = 0.0005 },
    .{ .wave = .noise, .dur = 0.06, .freq = 8000, .freq_end = 3000, .vol = 0.4, .vol_end = 0.03 },
    .{ .wave = .triangle, .dur = 0.02, .freq = 85, .vol = 0.03, .vol_end = 0.4 },
    .{ .wave = .triangle, .dur = 0.14, .freq = 85, .freq_end = 52, .vol = 0.4, .vol_end = 0.08 },
    .{ .wave = .triangle, .dur = 0.12, .freq = 52, .freq_end = 40, .vol = 0.08, .vol_end = 0 },
};
