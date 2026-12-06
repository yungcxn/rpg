//! chip recipes of the weapons: swings, hits, bolts, nova and parry

const recipe = @import("recipe.zig");
const Sfx = @import("../sounds.zig").Sfx;

const Seg = recipe.Seg;

// per weapon class (combat.Weapon, by name): its swing, its blow on a robot, the ring of a
// blow a guard turns (null: the plain clink, the crab's own)
pub const Pick = struct { swing: Sfx, hit: Sfx, clink: ?Sfx = null };
pub const picks = .{
    .rusty = Pick{ .swing = .swing, .hit = .clank },
    .great = Pick{ .swing = .swing_great, .hit = .clank_heavy },
    .saber = Pick{ .swing = .swing_saber, .hit = .sizzle_hit },
    .spark = Pick{ .swing = .claw, .hit = .rake },
    .burst = Pick{ .swing = .claw, .hit = .rake },
    .claws = Pick{ .swing = .claw, .hit = .rake, .clink = .wolf_scrape },
    .spear = Pick{ .swing = .swing, .hit = .clank },
    .daggers = Pick{ .swing = .swing, .hit = .clank },
    .maul = Pick{ .swing = .swing, .hit = .clank },
    .chain = Pick{ .swing = .swing, .hit = .clank },
};

pub const swing: []const Seg = &.{
    .{
        .wave = .noise,
        .dur = 0.05,
        .freq = 2500,
        .freq_end = 9000,
        .vol = 0.05,
        .vol_end = 0.16,
        .soft = 0.5,
    },
    .{ .wave = .noise, .dur = 0.09, .freq = 9000, .freq_end = 2000, .vol = 0.16, .soft = 0.45 },
    .{ .wave = .triangle, .dur = 0.12, .freq = 1900, .freq_end = 1750, .vol = 0.03, .soft = 0.8 },
};

pub const thwack: []const Seg = &.{
    .{ .wave = .triangle, .dur = 0.06, .freq = 180, .freq_end = 90, .vol = 0.4, .detune = 25 },
    .{ .wave = .noise, .dur = 0.12, .freq = 6000, .freq_end = 3000, .vol = 0.12, .soft = 0.4 },
};

pub const clink: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.02, .freq = 11000, .vol = 0.14, .soft = 0.7 },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.18,
        .freq = 2350,
        .freq_end = 2300,
        .vol = 0.12,
        .detune = 18,
        .vibrato_hz = 30,
        .vibrato = 0.004,
    },
};

pub const swing_great: []const Seg = &.{
    .{
        .wave = .noise,
        .dur = 0.08,
        .freq = 1500,
        .freq_end = 5000,
        .vol = 0.06,
        .vol_end = 0.2,
        .soft = 0.45,
    },
    .{ .wave = .noise, .dur = 0.14, .freq = 5000, .freq_end = 1200, .vol = 0.2, .soft = 0.4 },
    .{ .wave = .triangle, .dur = 0.1, .freq = 400, .freq_end = 300, .vol = 0.06 },
};
pub const swing_saber: []const Seg = &.{
    .{
        .wave = .pulse,
        .duty = 0.5,
        .dur = 0.18,
        .freq = 230,
        .freq_end = 170,
        .vol = 0.1,
        .vol_end = 0.02,
        .detune = 30,
        .vibrato_hz = 35,
        .vibrato = 0.03,
    },
    .{ .wave = .noise, .dur = 0.06, .freq = 9000, .vol = 0.05, .soft = 0.5 },
};
pub const bolt: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.03, .freq = 10000, .vol = 0.08, .soft = 0.6 },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.12,
        .freq = 1800,
        .freq_end = 600,
        .vol = 0.12,
        .detune = 15,
    },
};
pub const bolt_hit: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.08, .freq = 8000, .freq_end = 2000, .vol = 0.14, .soft = 0.6 },
    .{ .wave = .triangle, .dur = 0.06, .freq = 600, .freq_end = 200, .vol = 0.1 },
};
pub const nova: []const Seg = &.{
    .{ .wave = .triangle, .dur = 0.25, .freq = 160, .freq_end = 50, .vol = 0.35, .detune = 20 },
    .{ .wave = .noise, .dur = 0.3, .freq = 3000, .freq_end = 400, .vol = 0.16, .soft = 0.4 },
};
pub const parry: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.015, .freq = 12000, .vol = 0.18, .soft = 0.7 },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.35,
        .freq = 1600,
        .freq_end = 1580,
        .vol = 0.14,
        .detune = 12,
        .vibrato_hz = 40,
        .vibrato = 0.003,
    },
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.2, .freq = 2400, .vol = 0.05 },
};
