//! chip recipes of Back To Ashes, the fire scroll: the burning nova, the catch, the bomb

const recipe = @import("recipe.zig");

const Seg = recipe.Seg;

// a ring of flame rolls out: a soft whump, then a roaring rush that falls away
pub const fire_nova: []const Seg = &.{
    .{ .wave = .triangle, .dur = 0.05, .freq = 140, .freq_end = 90, .vol = 0.3, .vol_end = 0.2 },
    .{
        .wave = .noise,
        .dur = 0.16,
        .freq = 1800,
        .freq_end = 700,
        .vol = 0.24,
        .vol_end = 0.06,
        .soft = 0.6,
    },
    .{ .wave = .noise, .dur = 0.008, .freq = 6000, .vol = 0.06, .soft = 0.3 },
    .{ .wave = .noise, .dur = 0.1, .freq = 900, .freq_end = 500, .vol = 0.04, .vol_end = 0.01 },
};

// flames take hold of a shell: a quick rising whoosh
pub const ignite: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.07, .freq = 900, .freq_end = 3200, .vol = 0.04, .vol_end = 0.16 },
    .{ .wave = .noise, .dur = 0.09, .freq = 2600, .freq_end = 1200, .vol = 0.14, .vol_end = 0.02 },
};

// the bomb leaves the hands: a heavy fluttering swish
pub const inferno_throw: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.05, .freq = 700, .freq_end = 1600, .vol = 0.06, .vol_end = 0.2 },
    .{
        .wave = .noise,
        .dur = 0.12,
        .freq = 1600,
        .freq_end = 900,
        .vol = 0.18,
        .vol_end = 0.04,
        .soft = 0.5,
    },
};

// the bomb comes down: a deep boom, a wide roar of fire, falling embers ticking
pub const inferno_blast: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.006, .freq = 8000, .vol = 0.4, .vol_end = 0.36, .attack = 0.0008 },
    .{ .wave = .triangle, .dur = 0.14, .freq = 110, .freq_end = 45, .vol = 0.45, .vol_end = 0.12 },
    .{
        .wave = .noise,
        .dur = 0.18,
        .freq = 1500,
        .freq_end = 600,
        .vol = 0.22,
        .vol_end = 0.07,
        .soft = 0.6,
    },
    .{ .wave = .noise, .dur = 0.006, .freq = 6500, .vol = 0.08, .soft = 0.3 },
    .{ .wave = .noise, .dur = 0.05, .freq = 900, .vol = 0.05, .vol_end = 0.04 },
    .{ .wave = .noise, .dur = 0.006, .freq = 5500, .vol = 0.06, .soft = 0.3 },
    .{ .wave = .noise, .dur = 0.08, .freq = 800, .freq_end = 500, .vol = 0.04, .vol_end = 0.01 },
};

// the charge is full: a crackle rising to a bright snap
pub const inferno_ready: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.08, .freq = 1200, .freq_end = 4200, .vol = 0.03, .vol_end = 0.14 },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.06,
        .freq = 880,
        .freq_end = 1320,
        .vol = 0.12,
        .vol_end = 0.04,
    },
};
