//! chip recipes of the world and interface: pickup, page, bag, hurt, eat, held items, splash

const recipe = @import("recipe.zig");

const a6 = recipe.a6;
const e6 = recipe.e6;
const c6 = recipe.c6;
const a5 = recipe.a5;
const Seg = recipe.Seg;

pub const pickup: []const Seg = &.{
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.06, .freq = c6, .vol = 0.45, .vol_end = 0.32 },
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.24, .freq = c6 * 1.335, .vol = 0.32 },
};
pub const page: []const Seg = &.{
    .{ .wave = .triangle, .dur = 0.07, .freq = 660, .freq_end = 990, .vol = 0.4 },
};
pub const bag_open: []const Seg = &.{
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.04, .freq = a5, .vol = 0.22, .vol_end = 0.22 },
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.07, .freq = e6, .vol = 0.22 },
};
pub const bag_close: []const Seg = &.{
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.04, .freq = e6, .vol = 0.22, .vol_end = 0.22 },
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.07, .freq = a5, .vol = 0.22 },
};
pub const switch_item: []const Seg = &.{
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.025, .freq = a6, .vol = 0.2, .vol_end = 0.2 },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.03, .freq = 1320, .vol = 0.2 },
};

pub const hurt: []const Seg = &.{
    .{
        .wave = .pulse,
        .duty = 0.5,
        .dur = 0.03,
        .freq = 900,
        .freq_end = 300,
        .vol = 0.35,
        .vol_end = 0.3,
    },
    .{ .wave = .noise, .dur = 0.12, .freq = 2000, .freq_end = 200, .vol = 0.3 },
};
pub const eat: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.04, .freq = 3500, .vol = 0.2 },
    .{ .wave = .noise, .dur = 0.03, .freq = 3500, .vol = 0 },
    .{ .wave = .noise, .dur = 0.04, .freq = 3000, .vol = 0.2 },
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.12, .freq = 660, .freq_end = 1320, .vol = 0.25 },
};
// Scare 'em struck: a scratch of the cap, the flare catching with a burst, a short sizzle
// settling (kept short: the user finds fire sounds overused)
pub const flare_strike: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.03, .freq = 7000, .vol = 0.28, .vol_end = 0.1 },
    .{ .wave = .noise, .dur = 0.025, .freq = 5200, .vol = 0.1, .vol_end = 0.05 },
    .{ .wave = .noise, .dur = 0.07, .freq = 3000, .freq_end = 4800, .vol = 0.4, .vol_end = 0.3 },
    .{ .wave = .noise, .dur = 0.3, .freq = 4200, .vol = 0.22, .soft = 0.55 },
};
// Slowheal uncorked: a pop, a gulp, then a soft open fifth that lingers
pub const slowheal: []const Seg = &.{
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.02, .freq = 900, .freq_end = 500, .vol = 0.3 },
    .{ .wave = .triangle, .dur = 0.04, .freq = 220, .vol = 0 },
    .{ .wave = .triangle, .dur = 0.08, .freq = 220, .freq_end = 330, .vol = 0.35, .vol_end = 0.2 },
    .{
        .wave = .triangle,
        .dur = 0.26,
        .freq = 1320,
        .vol = 0.13,
        .detune = 702,
        .vibrato_hz = 6,
        .vibrato = 0.006,
        .attack = 0.03,
    },
};
// Ragebait set down: a wet thud, a squelch, a slick tail
pub const bait_drop: []const Seg = &.{
    .{ .wave = .triangle, .dur = 0.05, .freq = 160, .freq_end = 90, .vol = 0.45, .vol_end = 0.3 },
    .{ .wave = .noise, .dur = 0.07, .freq = 2600, .freq_end = 1400, .vol = 0.2, .soft = 0.35 },
    .{ .wave = .noise, .dur = 0.12, .freq = 2000, .vol = 0.09, .soft = 0.25 },
};
// a machine's blow slaps the bait: a wet smack, a short squelch, quieter than its drop
pub const bait_swat: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.03, .freq = 3800, .freq_end = 2200, .vol = 0.29, .soft = 0.4 },
    .{ .wave = .triangle, .dur = 0.04, .freq = 130, .freq_end = 80, .vol = 0.36, .vol_end = 0.18 },
    .{ .wave = .noise, .dur = 0.08, .freq = 1800, .freq_end = 1100, .vol = 0.1, .soft = 0.25 },
};
pub const respawn: []const Seg = &.{
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.08, .freq = 660, .vol = 0.25, .vol_end = 0.25 },
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.08, .freq = 440, .vol = 0.25, .vol_end = 0.25 },
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.08, .freq = 660, .vol = 0.25, .vol_end = 0.25 },
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.2, .freq = 880, .vol = 0.25 },
};

pub const clunk: []const Seg = &.{
    .{ .wave = .triangle, .dur = 0.06, .freq = 140, .freq_end = 70, .vol = 0.45 },
    .{ .wave = .noise, .dur = 0.08, .freq = 1800, .vol = 0.12 },
};
pub const buzz: []const Seg = &.{
    .{
        .wave = .pulse,
        .duty = 0.3,
        .dur = 0.4,
        .freq = 120,
        .vol = 0,
        .vol_end = 0.07,
        .detune = 1200,
        .soft = 0.2,
        .attack = 0.05,
    },
};

pub const splash: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.05, .freq = 2600, .freq_end = 1200, .vol = 0.14 },
};
pub const lift: []const Seg = &.{
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.06, .freq = 330, .freq_end = 520, .vol = 0.25 },
};
pub const throw: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.09, .freq = 1200, .freq_end = 3000, .vol = 0.05, .vol_end = 0.18 },
};
pub const thud: []const Seg = &.{
    .{ .wave = .triangle, .dur = 0.1, .freq = 110, .freq_end = 55, .vol = 0.5 },
    .{ .wave = .noise, .dur = 0.05, .freq = 900, .vol = 0.15 },
};
pub const shatter: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.04, .freq = 9000, .vol = 0.35, .vol_end = 0.3 },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.05, .freq = 1800, .freq_end = 600, .vol = 0.2 },
    .{ .wave = .noise, .dur = 0.1, .freq = 6000, .freq_end = 3000, .vol = 0.18 },
};
pub const rustle: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.05, .freq = 3500, .vol = 0.1, .vol_end = 0.2 },
    .{ .wave = .noise, .dur = 0.12, .freq = 2800, .freq_end = 1500, .vol = 0.2 },
};
pub const bucket: []const Seg = &.{
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.12,
        .freq = 260,
        .freq_end = 330,
        .vol = 0.15,
        .vol_end = 0.15,
    },
    .{ .wave = .noise, .dur = 0.2, .freq = 2200, .freq_end = 900, .vol = 0.22 },
};

pub const tired: []const Seg = &.{
    .{
        .wave = .noise,
        .dur = 0.12,
        .freq = 1800,
        .freq_end = 700,
        .vol = 0.08,
        .soft = 0.15,
        .attack = 0.02,
    },
};

pub const heart_piece: []const Seg = &.{
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.07, .freq = c6, .vol = 0.4, .vol_end = 0.3 },
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.07, .freq = c6 * 1.26, .vol = 0.4, .vol_end = 0.3 },
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.07, .freq = c6 * 1.5, .vol = 0.4, .vol_end = 0.3 },
    .{ .wave = .triangle, .dur = 0.3, .freq = c6 * 2, .vol = 0.35 },
};

pub const level_up: []const Seg = &.{
    .{
        .wave = .noise,
        .dur = 0.3,
        .freq = 1800,
        .freq_end = 4800,
        .vol = 0.08,
        .vol_end = 0.3,
        .soft = 0.5,
    },
    .{
        .wave = .triangle,
        .dur = 0.2,
        .freq = 180,
        .freq_end = 330,
        .vol = 0.3,
        .vol_end = 0.4,
        .detune = 12,
    },
    .{ .wave = .noise, .dur = 0.012, .freq = 4500, .vol = 0.45, .soft = 0.8 },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.025,
        .freq = 620,
        .freq_end = 300,
        .vol = 0.45,
        .vol_end = 0.35,
    },
    .{
        .wave = .triangle,
        .dur = 0.12,
        .freq = 1318.5,
        .freq_end = 2637,
        .vol = 0.45,
        .vol_end = 0.42,
        .detune = 10,
    },
    .{
        .wave = .triangle,
        .dur = 0.24,
        .freq = 2637,
        .freq_end = 4186,
        .vol = 0.42,
        .vibrato_hz = 14,
        .vibrato = 0.008,
        .detune = 14,
    },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.18, .freq = 3136, .vol = 0.16 },
};
pub const tree_knock: []const Seg = &.{
    .{ .wave = .triangle, .dur = 0.05, .freq = 170, .freq_end = 110, .vol = 0.45 },
    .{ .wave = .noise, .dur = 0.03, .freq = 1400, .vol = 0.3, .soft = 0.5 },
};

pub const tree_rise: []const Seg = &.{
    .{
        .wave = .triangle,
        .dur = 0.4,
        .freq = 130,
        .freq_end = 260,
        .vol = 0.3,
        .vol_end = 0.36,
        .detune = 8,
    },
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.1, .freq = 523, .vol = 0.11 },
};

pub const tree_breath: []const Seg = &.{
    .{
        .wave = .noise,
        .dur = 0.2,
        .freq = 600,
        .freq_end = 1100,
        .vol = 0.03,
        .vol_end = 0.2,
        .soft = 0.25,
        .attack = 0.02,
    },
    .{ .wave = .noise, .dur = 0.2, .freq = 1100, .freq_end = 700, .vol = 0.2, .soft = 0.25 },
};

pub const sleeve_crinkle: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.018, .freq = 5200, .vol = 0.2, .soft = 0.3 },
    .{ .wave = .noise, .dur = 0.012, .freq = 3400, .vol = 0.12, .soft = 0.4 },
    .{ .wave = .noise, .dur = 0.022, .freq = 6100, .vol = 0.24, .soft = 0.3 },
    .{ .wave = .noise, .dur = 0.014, .freq = 2900, .vol = 0.1, .soft = 0.5 },
    .{ .wave = .noise, .dur = 0.03, .freq = 4700, .vol = 0.18, .vol_end = 0.02, .soft = 0.4 },
};
pub const card_snap: []const Seg = &.{
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.012, .freq = 2400, .freq_end = 1500, .vol = 0.4 },
    .{ .wave = .noise, .dur = 0.025, .freq = 3000, .vol = 0.3, .vol_end = 0.02, .soft = 0.4 },
    .{ .wave = .triangle, .dur = 0.04, .freq = 260, .freq_end = 180, .vol = 0.3, .vol_end = 0.02 },
};
// Slow Soul's afterimage taking the hit: a hollow knock, a glassy crack, the image breathed out
pub const soul_break: []const Seg = &.{
    .{ .wave = .triangle, .dur = 0.02, .freq = 330, .freq_end = 220, .vol = 0.4 },
    .{ .wave = .noise, .dur = 0.03, .freq = 2600, .vol = 0.3, .vol_end = 0.12, .soft = 0.3 },
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.06, .freq = 1320, .freq_end = 1180, .vol = 0.18 },
    .{ .wave = .noise, .dur = 0.18, .freq = 1800, .freq_end = 900, .vol = 0.12, .soft = 0.5 },
};
// Homesick's freeze, a tape stop: a hiss cut short, then a hum sinking away as it slows;
// lasts the freeze's beat (player/cards/Perks.zig checks)
pub const home_freeze: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.03, .freq = 3200, .freq_end = 1800, .vol = 0.14, .vol_end = 0.07 },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.1,
        .freq = 330,
        .freq_end = 200,
        .vol = 0.2,
        .vol_end = 0.18,
        .detune = 14,
    },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.12,
        .freq = 200,
        .freq_end = 45,
        .vol = 0.18,
        .vol_end = 0.03,
        .detune = 14,
    },
};
// Homesick's rewind, the tape wound back: a warbling chatter rising as the line speeds home;
// lasts the trace (player/cards/Perks.zig checks)
pub const home_rewind: []const Seg = &.{
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.2,
        .freq = 170,
        .freq_end = 400,
        .vol = 0.04,
        .vol_end = 0.12,
        .vibrato_hz = 20,
        .vibrato = 0.18,
    },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.2,
        .freq = 400,
        .freq_end = 1050,
        .vol = 0.12,
        .vol_end = 0.16,
        .vibrato_hz = 30,
        .vibrato = 0.18,
    },
};
// Homesick's set down at home: the body landing, a puff of dust
pub const home_snap: []const Seg = &.{
    .{ .wave = .triangle, .dur = 0.05, .freq = 220, .freq_end = 150, .vol = 0.4 },
    .{ .wave = .noise, .dur = 0.06, .freq = 1400, .vol = 0.12, .soft = 0.5 },
};
