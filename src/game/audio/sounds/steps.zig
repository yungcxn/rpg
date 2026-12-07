//! chip recipes of the player's footsteps by ground, roll and hop

const recipe = @import("recipe.zig");

const Seg = recipe.Seg;

pub const step: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.045, .freq = 5200, .freq_end = 2600, .vol = 0.22, .soft = 0.25 },
};
pub const step_b: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.045, .freq = 4700, .freq_end = 2350, .vol = 0.22, .soft = 0.25 },
};
pub const step_path: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.02, .freq = 7000, .vol = 0.2, .vol_end = 0.12, .soft = 0.6 },
    .{ .wave = .noise, .dur = 0.03, .freq = 3500, .vol = 0.12, .soft = 0.4 },
};
pub const step_path_b: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.02, .freq = 6200, .vol = 0.2, .vol_end = 0.12, .soft = 0.6 },
    .{ .wave = .noise, .dur = 0.03, .freq = 3100, .vol = 0.12, .soft = 0.4 },
};
pub const step_sand: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.06, .freq = 9000, .freq_end = 6000, .vol = 0.1, .soft = 0.35 },
};
pub const step_sand_b: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.06, .freq = 8200, .freq_end = 5500, .vol = 0.1, .soft = 0.35 },
};
pub const step_wood: []const Seg = &.{
    .{ .wave = .triangle, .dur = 0.05, .freq = 220, .freq_end = 150, .vol = 0.4, .detune = 30 },
    .{ .wave = .noise, .dur = 0.02, .freq = 2000, .vol = 0.06, .soft = 0.3 },
};
pub const step_wood_b: []const Seg = &.{
    .{ .wave = .triangle, .dur = 0.05, .freq = 200, .freq_end = 140, .vol = 0.4, .detune = 30 },
    .{ .wave = .noise, .dur = 0.02, .freq = 1800, .vol = 0.06, .soft = 0.3 },
};
pub const roll: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.07, .freq = 900, .freq_end = 2400, .vol = 0.05, .vol_end = 0.3 },
    .{ .wave = .noise, .dur = 0.11, .freq = 2400, .freq_end = 600, .vol = 0.3 },
};
pub const hop: []const Seg = &.{
    .{ .wave = .triangle, .dur = 0.08, .freq = 400, .freq_end = 700, .vol = 0.3, .vol_end = 0.3 },
    .{ .wave = .triangle, .dur = 0.1, .freq = 700, .freq_end = 300, .vol = 0.3 },
};
pub const step_wet: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.05, .freq = 1500, .freq_end = 900, .vol = 0.12, .soft = 0.3 },
    .{ .wave = .triangle, .dur = 0.05, .freq = 200, .freq_end = 150, .vol = 0.06, .soft = 0.5 },
};
pub const step_wet_b: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.05, .freq = 1300, .freq_end = 800, .vol = 0.12, .soft = 0.3 },
    .{ .wave = .triangle, .dur = 0.05, .freq = 180, .freq_end = 140, .vol = 0.06, .soft = 0.5 },
};
