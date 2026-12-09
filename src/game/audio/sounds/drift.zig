//! chip recipes of the clouds: chaff thrown off a cut, a nose catching scent, a lock in chaff

const recipe = @import("recipe.zig");

const Seg = recipe.Seg;
const gust = recipe.gust;
const rest = recipe.rest;

// dry stalks giving way under the blade: a papery whisk, two small snaps in it
pub const chaff_whisk: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.02, .freq = 9000, .vol = 0.02, .vol_end = 0.12, .soft = 0.4 },
    .{ .wave = .noise, .dur = 0.03, .freq = 8200, .freq_end = 7000, .vol = 0.12, .vol_end = 0.06 },
    .{ .wave = .noise, .dur = 0.012, .freq = 11000, .vol = 0.06, .vol_end = 0.1, .soft = 0.3 },
    .{ .wave = .noise, .dur = 0.05, .freq = 7000, .freq_end = 5200, .vol = 0.1, .vol_end = 0.04 },
    .{ .wave = .noise, .dur = 0.06, .freq = 5200, .vol = 0.04, .vol_end = 0, .soft = 0.5 },
};

// an intake drawing twice through its grille: a machine's sniff, the second draw shorter
pub const sniff: []const Seg = &.{
    gust(1900, 0.07, 0.01, 0.1),
    gust(2100, 0.02, 0.1, 0.02),
    rest(0.045),
    gust(2000, 0.05, 0.01, 0.08),
    gust(2200, 0.03, 0.08, 0),
};

// a rangefinder's lock losing its echo in chaff: a soft burst of static, ticking apart
pub const lock_scatter: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.01, .freq = 12000, .vol = 0.01, .vol_end = 0.09, .soft = 0.5 },
    .{ .wave = .noise, .dur = 0.02, .freq = 12000, .vol = 0.09, .vol_end = 0.02, .soft = 0.5 },
    .{ .wave = .noise, .dur = 0.008, .freq = 10000, .vol = 0.02, .vol_end = 0.08, .soft = 0.5 },
    .{ .wave = .noise, .dur = 0.03, .freq = 10000, .vol = 0.08, .vol_end = 0.01, .soft = 0.5 },
    .{ .wave = .noise, .dur = 0.01, .freq = 8000, .vol = 0.01, .vol_end = 0.06, .soft = 0.5 },
    .{ .wave = .noise, .dur = 0.05, .freq = 8000, .vol = 0.06, .vol_end = 0, .soft = 0.5 },
};
