//! chip recipes of metal fatigue: a plate's crack and its snap

const recipe = @import("recipe.zig");

const Seg = recipe.Seg;

// a detune of 1758 cents puts the second voice at 2.76x, a plate's partial
const plate_partial = 1758;

pub const plate_crack: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.005, .freq = 11000, .vol = 0.3, .vol_end = 0.2, .attack = 0.0008 },
    .{
        .wave = .triangle,
        .dur = 0.07,
        .freq = 1420,
        .freq_end = 1400,
        .vol = 0.13,
        .vol_end = 0.04,
        .detune = plate_partial,
    },
    .{
        .wave = .noise,
        .dur = 0.04,
        .freq = 3000,
        .freq_end = 2400,
        .vol = 0.07,
        .vol_end = 0.02,
        .soft = 0.5,
    },
};

pub const plate_snap: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.008, .freq = 14000, .vol = 0.42, .vol_end = 0.3, .attack = 0.0008 },
    .{
        .wave = .noise,
        .dur = 0.05,
        .freq = 5200,
        .freq_end = 2200,
        .vol = 0.3,
        .vol_end = 0.12,
        .soft = 0.5,
    },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.2,
        .freq = 640,
        .freq_end = 610,
        .vol = 0.15,
        .vol_end = 0.05,
        .detune = plate_partial,
    },
    .{ .wave = .noise, .dur = 0.02, .freq = 4500, .vol = 0.12, .soft = 0.6 },
    .{ .wave = .noise, .dur = 0.05, .freq = 4500, .vol = 0 },
    .{ .wave = .noise, .dur = 0.02, .freq = 3600, .vol = 0.08, .soft = 0.6 },
    .{ .wave = .noise, .dur = 0.04, .freq = 3600, .vol = 0 },
    .{ .wave = .noise, .dur = 0.02, .freq = 2800, .vol = 0.05, .soft = 0.6 },
};
