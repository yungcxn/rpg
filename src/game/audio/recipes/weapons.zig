//! chip recipes of the weapons: swings, hits, bolts, nova and parry

const synth = @import("synth");
const recipes = @import("../recipes.zig");

// a blade's held charge comes full: a small bright ting, a fifth up rung on
pub const blade_ready: []const synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.035, .freq = 2637, .vol = 0.11, .vol_end = 0.08, .detune = 7 },
    .{ .wave = .triangle, .dur = 0.2, .freq = 3951, .vol = 0.09, .detune = 7 },
};

// per weapon class (combat.Weapon, by name): its swing, its blow on a mob, the ring of a
// blow a guard turns (null: the plain clink, the crab's own), and the swings of its own
// motions (combat.Motion, by name) where they differ from the plain one
pub const Pick = struct {
    swing: recipes.Id,
    hit: recipes.Id,
    clink: ?recipes.Id = null,
    motions: Motions = .{},
};
pub const Motions = struct {
    back: ?recipes.Id = null,
    chop: ?recipes.Id = null,
    thrust: ?recipes.Id = null,
    back_cut: ?recipes.Id = null,
    turn: ?recipes.Id = null,
    long_lunge: ?recipes.Id = null,
    held: ?recipes.Id = null,
    shiv_low: ?recipes.Id = null,
    rip_back: ?recipes.Id = null,
    twist: ?recipes.Id = null,
    drag: ?recipes.Id = null,
    shears_snap: ?recipes.Id = null,
    shears_shear: ?recipes.Id = null,
    shears_run: ?recipes.Id = null,
    reach_thrust: ?recipes.Id = null,
    reach_level: ?recipes.Id = null,
    reach_hook: ?recipes.Id = null,
    reach_rake: ?recipes.Id = null,
    boulderhead_back: ?recipes.Id = null,
    boulderhead_slam: ?recipes.Id = null,
    boulderhead_spin: ?recipes.Id = null,
    boulderhead_drop: ?recipes.Id = null,
    wellchain_back: ?recipes.Id = null,
    wellchain_whirl: ?recipes.Id = null,
    wellchain_cast: ?recipes.Id = null,
    wellchain_slam: ?recipes.Id = null,
};
pub const picks = .{
    .hedgecutter = Pick{ .swing = .swing, .hit = .clank, .motions = .{
        .back_cut = .swing_flick,
        .turn = .swing_whirl,
        .held = .swing_late,
    } },
    .bridgebreaker = Pick{ .swing = .swing_bridgebreaker, .hit = .clank_heavy, .motions = .{
        .long_lunge = .lunge_bridgebreaker,
    } },
    .moon = Pick{ .swing = .moon_swing, .hit = .moon_hit, .clink = .moon_clink, .motions = .{
        .long_lunge = .moon_lunge,
    } },
    .fallow = Pick{ .swing = .fallow_reap, .hit = .fallow_hit, .clink = .fallow_clink, .motions = .{
        .back = .fallow_back,
        .chop = .fallow_hook,
        .thrust = .fallow_dash,
    } },
    .dreck = Pick{ .swing = .dreck_shiv, .hit = .dreck_hit, .clink = .dreck_clink, .motions = .{
        .shiv_low = .dreck_shiv_low,
        .rip_back = .dreck_rip,
        .twist = .dreck_twist,
        .drag = .dreck_drag,
    } },
    .wren = Pick{ .swing = .swing_wren, .hit = .sizzle_hit, .motions = .{
        .back_cut = .wren_flick,
        .turn = .wren_whirl,
        .held = .wren_late,
    } },
    .thunder = Pick{ .swing = .claw, .hit = .rake },
    .fire = Pick{ .swing = .claw, .hit = .rake },
    .claws = Pick{ .swing = .claw, .hit = .rake, .clink = .wolf_scrape },
    .strikes = Pick{ .swing = .claw, .hit = .thwack },
    .beam_blue = Pick{ .swing = .cyborg_saber_1, .hit = .sizzle_hit },
    .beam_red = Pick{ .swing = .cyborg_saber_2, .hit = .sizzle_hit },
    .beam_green = Pick{ .swing = .cyborg_saber_3, .hit = .sizzle_hit },
    // cannon and punch: each release its level's own sound (Game/forms/cyborg.zig), not the swing
    .cannon = Pick{ .swing = .cyborg_cannon_1, .hit = .clank_heavy },
    .punch = Pick{ .swing = .cyborg_punch_1, .hit = .clank_heavy },
    // the hits by move and level: Game/weapons/Reach.zig hit_sound
    .reach = Pick{
        .swing = .reach_jab,
        .hit = .reach_stab,
        .clink = .reach_clink,
        .motions = .{
            .reach_thrust = .reach_thrust,
            .reach_level = .reach_level,
            .reach_hook = .reach_hook,
            .reach_rake = .reach_rake,
        },
    },
    .shears = Pick{
        .swing = .shears_snip,
        .hit = .shears_hit,
        .clink = .shears_clink,
        .motions = .{
            .shears_snap = .shears_snap,
            .shears_shear = .shears_shear,
            .shears_run = .shears_run,
        },
    },
    .boulderhead = Pick{
        .swing = .boulderhead_swing,
        .hit = .boulderhead_hit,
        .clink = .boulderhead_clink,
        .motions = .{
            .boulderhead_back = .boulderhead_back,
            .boulderhead_slam = .boulderhead_crush,
            .boulderhead_spin = .boulderhead_spin,
            .boulderhead_drop = .boulderhead_drop,
        },
    },
    .wellchain = Pick{
        .swing = .wellchain_lash,
        .hit = .wellchain_hit,
        .clink = .wellchain_clink,
        .motions = .{
            .wellchain_back = .wellchain_back,
            .wellchain_whirl = .wellchain_whirl,
            .wellchain_cast = .wellchain_cast,
            .wellchain_slam = .wellchain_slam,
        },
    },
};

pub const swing: []const synth.Segment = &.{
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

pub const thwack: []const synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.06, .freq = 180, .freq_end = 90, .vol = 0.4, .detune = 25 },
    .{ .wave = .noise, .dur = 0.12, .freq = 6000, .freq_end = 3000, .vol = 0.12, .soft = 0.4 },
};

pub const clink: []const synth.Segment = &.{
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

pub const swing_bridgebreaker: []const synth.Segment = &.{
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
pub const swing_wren: []const synth.Segment = &.{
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
// the back cut: a short high flick as the blade whips up and away
pub const swing_flick: []const synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.03,
        .freq = 4000,
        .freq_end = 11000,
        .vol = 0.04,
        .vol_end = 0.15,
        .soft = 0.55,
    },
    .{ .wave = .noise, .dur = 0.07, .freq = 11000, .freq_end = 3000, .vol = 0.15, .soft = 0.5 },
    .{ .wave = .triangle, .dur = 0.06, .freq = 2400, .freq_end = 2200, .vol = 0.025, .soft = 0.8 },
};
// the turn: the spin passes the ear twice, the second pass the cut
pub const swing_whirl: []const synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.07,
        .freq = 1500,
        .freq_end = 4000,
        .vol = 0.03,
        .vol_end = 0.1,
        .soft = 0.45,
    },
    .{
        .wave = .noise,
        .dur = 0.06,
        .freq = 4000,
        .freq_end = 2500,
        .vol = 0.1,
        .vol_end = 0.06,
        .soft = 0.45,
    },
    .{
        .wave = .noise,
        .dur = 0.05,
        .freq = 3000,
        .freq_end = 9500,
        .vol = 0.06,
        .vol_end = 0.17,
        .soft = 0.5,
    },
    .{ .wave = .noise, .dur = 0.1, .freq = 9500, .freq_end = 1800, .vol = 0.17, .soft = 0.45 },
    .{ .wave = .triangle, .dur = 0.1, .freq = 1900, .freq_end = 1700, .vol = 0.03, .soft = 0.8 },
};
// the late chop: a low draw while the coil holds, then the cut
pub const swing_late: []const synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.08,
        .freq = 800,
        .freq_end = 2000,
        .vol = 0,
        .vol_end = 0.06,
        .soft = 0.3,
    },
    .{
        .wave = .noise,
        .dur = 0.04,
        .freq = 2500,
        .freq_end = 9000,
        .vol = 0.06,
        .vol_end = 0.17,
        .soft = 0.5,
    },
    .{ .wave = .noise, .dur = 0.1, .freq = 9000, .freq_end = 1800, .vol = 0.17, .soft = 0.45 },
    .{ .wave = .triangle, .dur = 0.12, .freq = 1700, .freq_end = 1550, .vol = 0.035, .soft = 0.8 },
};
// Bridgebreaker's long lunge: the back foot plants, the coil, the drive
pub const lunge_bridgebreaker: []const synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.06, .freq = 140, .freq_end = 90, .vol = 0.2, .detune = 20 },
    .{
        .wave = .noise,
        .dur = 0.14,
        .freq = 600,
        .freq_end = 1500,
        .vol = 0.04,
        .vol_end = 0.08,
        .soft = 0.3,
    },
    .{
        .wave = .noise,
        .dur = 0.08,
        .freq = 1500,
        .freq_end = 5500,
        .vol = 0.08,
        .vol_end = 0.22,
        .soft = 0.4,
    },
    .{ .wave = .noise, .dur = 0.13, .freq = 5500, .freq_end = 1000, .vol = 0.22, .soft = 0.4 },
    .{ .wave = .triangle, .dur = 0.08, .freq = 380, .freq_end = 280, .vol = 0.06 },
};
// Wren's: its hum bent by the move (a quick rise, a doppler, a gathering)
pub const wren_flick: []const synth.Segment = &.{
    .{
        .wave = .pulse,
        .duty = 0.5,
        .dur = 0.12,
        .freq = 260,
        .freq_end = 340,
        .vol = 0.1,
        .vol_end = 0.02,
        .detune = 30,
        .vibrato_hz = 35,
        .vibrato = 0.03,
    },
    .{ .wave = .noise, .dur = 0.04, .freq = 9000, .vol = 0.05, .soft = 0.5 },
};
pub const wren_whirl: []const synth.Segment = &.{
    .{
        .wave = .pulse,
        .duty = 0.5,
        .dur = 0.12,
        .freq = 190,
        .freq_end = 260,
        .vol = 0.05,
        .vol_end = 0.11,
        .detune = 30,
        .vibrato_hz = 35,
        .vibrato = 0.03,
    },
    .{
        .wave = .pulse,
        .duty = 0.5,
        .dur = 0.14,
        .freq = 260,
        .freq_end = 160,
        .vol = 0.11,
        .vol_end = 0.02,
        .detune = 30,
        .vibrato_hz = 35,
        .vibrato = 0.03,
    },
    .{ .wave = .noise, .dur = 0.05, .freq = 9000, .vol = 0.04, .soft = 0.5 },
};
pub const wren_late: []const synth.Segment = &.{
    .{
        .wave = .pulse,
        .duty = 0.5,
        .dur = 0.08,
        .freq = 140,
        .freq_end = 170,
        .vol = 0,
        .vol_end = 0.06,
        .detune = 30,
        .vibrato_hz = 20,
        .vibrato = 0.02,
    },
    .{
        .wave = .pulse,
        .duty = 0.5,
        .dur = 0.16,
        .freq = 240,
        .freq_end = 165,
        .vol = 0.11,
        .vol_end = 0.02,
        .detune = 30,
        .vibrato_hz = 35,
        .vibrato = 0.03,
    },
    .{ .wave = .noise, .dur = 0.06, .freq = 9000, .vol = 0.05, .soft = 0.5 },
};
pub const bolt: []const synth.Segment = &.{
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
pub const bolt_hit: []const synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.08, .freq = 8000, .freq_end = 2000, .vol = 0.14, .soft = 0.6 },
    .{ .wave = .triangle, .dur = 0.06, .freq = 600, .freq_end = 200, .vol = 0.1 },
};
pub const nova: []const synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.25, .freq = 160, .freq_end = 50, .vol = 0.35, .detune = 20 },
    .{ .wave = .noise, .dur = 0.3, .freq = 3000, .freq_end = 400, .vol = 0.16, .soft = 0.4 },
};
// a landed parry (parry and parry_body play together), review round 2: b the bright ching
// over a thud ("okay", but sad: its ring sinks and wobbles); ting a rising major arpeggio;
// shwing a slide up off the blade into a ring rising a semitone; pop a chip arpeggio burst
pub const parry: []const synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.012, .freq = 14000, .vol = 0.24, .vol_end = 0.16, .soft = 0.8 },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.04,
        .freq = 2350,
        .vol = 0.24,
        .vol_end = 0.17,
        .detune = 22,
    },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .duty_end = 0.25,
        .dur = 0.45,
        .freq = 2350,
        .freq_end = 2320,
        .vol = 0.17,
        .detune = 22,
        .vibrato_hz = 30,
        .vibrato = 0.002,
    },
};
pub const parry_body: []const synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.09, .freq = 240, .freq_end = 70, .vol = 0.34, .vol_end = 0.08 },
    .{ .wave = .noise, .dur = 0.07, .freq = 2500, .freq_end = 600, .vol = 0.12, .soft = 0.4 },
};
pub const parry_ting: []const synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.01, .freq = 16000, .vol = 0.22, .vol_end = 0.14, .soft = 0.9 },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.05, .freq = 1568, .vol = 0.2, .vol_end = 0.12 },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.05, .freq = 2093, .vol = 0.2, .vol_end = 0.12 },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.3,
        .freq = 2637,
        .freq_end = 2700,
        .vol = 0.17,
        .detune = 6,
    },
};
pub const parry_ting_body: []const synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.07, .freq = 200, .freq_end = 80, .vol = 0.32, .vol_end = 0.08 },
    .{ .wave = .noise, .dur = 0.06, .freq = 6000, .freq_end = 9000, .vol = 0.1, .soft = 0.6 },
};
pub const parry_shwing: []const synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.09,
        .freq = 3000,
        .freq_end = 14000,
        .vol = 0.2,
        .vol_end = 0.14,
        .soft = 0.7,
    },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.32,
        .freq = 2637,
        .freq_end = 2794,
        .vol = 0.18,
        .detune = 8,
    },
};
pub const parry_shwing_body: []const synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.012, .freq = 12000, .vol = 0.24, .vol_end = 0.16 },
    .{ .wave = .triangle, .dur = 0.08, .freq = 220, .freq_end = 90, .vol = 0.32, .vol_end = 0.08 },
};
pub const parry_pop: []const synth.Segment = &.{
    .{ .wave = .pulse, .dur = 0.025, .freq = 1047, .vol = 0.15, .vol_end = 0.13 },
    .{ .wave = .pulse, .dur = 0.025, .freq = 1319, .vol = 0.15, .vol_end = 0.13 },
    .{ .wave = .pulse, .dur = 0.025, .freq = 1568, .vol = 0.15, .vol_end = 0.13 },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.2,
        .freq = 2093,
        .freq_end = 2150,
        .vol = 0.14,
        .detune = 6,
    },
};
pub const parry_pop_body: []const synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.015, .freq = 9000, .vol = 0.22, .vol_end = 0.1 },
    .{ .wave = .triangle, .dur = 0.09, .freq = 160, .freq_end = 60, .vol = 0.34, .vol_end = 0.08 },
    .{ .wave = .noise, .dur = 0.15, .freq = 10000, .vol = 0.05, .soft = 0.9 },
};
