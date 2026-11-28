// the sound effects: chip voices in the spirit of the 16 color art, rendered at compile
// time (`engine.synth`), no audio files. the sim marks which ones fire each tick. recipes
// follow sfxr's presets and gba/snes habits (kb/sfx-design.md, playbooks/sound.md).
const std = @import("std");
const synth = @import("engine").synth;

// two variants of steps and blips alternate, so repeats do not sound mechanical
pub const Sfx = enum {
    // footsteps by surface, two feet each
    step,
    step_b,
    step_path,
    step_path_b,
    step_sand,
    step_sand_b,
    step_wood,
    step_wood_b,
    roll,
    pickup,
    talk,
    talk_b,
    page,
    bag_open,
    bag_close,
    switch_item,
    hurt,
    eat,
    respawn,
    clunk,
    buzz,
    splash,
    lift,
    throw,
    thud,
    shatter,
    rustle,
    hop,
    bucket,
    // ambience, quieter
    bird,
    bird_b,
    bird_c,
    bird_d,
    spark,
    cricket,
    wind,
    water,
};
pub const Set = std.EnumSet(Sfx);

const Seg = synth.Segment;

// note frequencies (equal temperament)
const a5 = 880.0;
const c6 = 1046.5;
const e6 = 1318.5;

// footsteps: grass is soft (low passed noise), the path crunches, sand hisses, wood knocks;
// the second foot a little lower
const step = synth.render(&.{
    .{ .wave = .noise, .dur = 0.045, .freq = 5200, .freq_end = 2600, .vol = 0.22, .soft = 0.25 },
});
const step_b = synth.render(&.{
    .{ .wave = .noise, .dur = 0.045, .freq = 4700, .freq_end = 2350, .vol = 0.22, .soft = 0.25 },
});
const step_path = synth.render(&.{
    .{ .wave = .noise, .dur = 0.02, .freq = 7000, .vol = 0.2, .vol_end = 0.12, .soft = 0.6 },
    .{ .wave = .noise, .dur = 0.03, .freq = 3500, .vol = 0.12, .soft = 0.4 },
});
const step_path_b = synth.render(&.{
    .{ .wave = .noise, .dur = 0.02, .freq = 6200, .vol = 0.2, .vol_end = 0.12, .soft = 0.6 },
    .{ .wave = .noise, .dur = 0.03, .freq = 3100, .vol = 0.12, .soft = 0.4 },
});
const step_sand = synth.render(&.{
    .{ .wave = .noise, .dur = 0.06, .freq = 9000, .freq_end = 6000, .vol = 0.1, .soft = 0.35 },
});
const step_sand_b = synth.render(&.{
    .{ .wave = .noise, .dur = 0.06, .freq = 8200, .freq_end = 5500, .vol = 0.1, .soft = 0.35 },
});
const step_wood = synth.render(&.{
    .{ .wave = .triangle, .dur = 0.05, .freq = 220, .freq_end = 150, .vol = 0.4, .detune = 30 },
    .{ .wave = .noise, .dur = 0.02, .freq = 2000, .vol = 0.06, .soft = 0.3 },
});
const step_wood_b = synth.render(&.{
    .{ .wave = .triangle, .dur = 0.05, .freq = 200, .freq_end = 140, .vol = 0.4, .detune = 30 },
    .{ .wave = .noise, .dur = 0.02, .freq = 1800, .vol = 0.06, .soft = 0.3 },
});
// whoosh: the noise swells for 40% of the time while it rises, then falls away
const roll = synth.render(&.{
    .{ .wave = .noise, .dur = 0.07, .freq = 900, .freq_end = 2400, .vol = 0.05, .vol_end = 0.3 },
    .{ .wave = .noise, .dur = 0.11, .freq = 2400, .freq_end = 600, .vol = 0.3 },
});
// sfxr coin: a punch at the start, one jump up a fourth, a long fall
const pickup = synth.render(&.{
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.06, .freq = c6, .vol = 0.45, .vol_end = 0.32 },
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.24, .freq = c6 * 1.335, .vol = 0.32 },
});
// text blips two semitones apart, every second letter
const talk = synth.render(&.{
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.03, .freq = 740, .vol = 0.15 },
});
const talk_b = synth.render(&.{
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.03, .freq = 830, .vol = 0.15 },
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

// sfxr hit: noise and a pulse falling fast to the floor
const hurt = synth.render(&.{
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
});
// eating: two quick bites and a rising blip
const eat = synth.render(&.{
    .{ .wave = .noise, .dur = 0.04, .freq = 3500, .vol = 0.2 },
    .{ .wave = .noise, .dur = 0.03, .freq = 3500, .vol = 0 },
    .{ .wave = .noise, .dur = 0.04, .freq = 3000, .vol = 0.2 },
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.12, .freq = 660, .freq_end = 1320, .vol = 0.25 },
});
// back on your feet: a falling then rising arpeggio
const respawn = synth.render(&.{
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.08, .freq = 660, .vol = 0.25, .vol_end = 0.25 },
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.08, .freq = 440, .vol = 0.25, .vol_end = 0.25 },
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.08, .freq = 660, .vol = 0.25, .vol_end = 0.25 },
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.2, .freq = 880, .vol = 0.25 },
});

// a can dropping in an old machine: a low thud and a rattle
const clunk = synth.render(&.{
    .{ .wave = .triangle, .dur = 0.06, .freq = 140, .freq_end = 70, .vol = 0.45 },
    .{ .wave = .noise, .dur = 0.08, .freq = 1800, .vol = 0.12 },
});
// a live cable: a clean mains hum, its harmonic on a second voice (the old crackle sounded
// like a fire)
const buzz = synth.render(&.{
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
});

const splash = synth.render(&.{
    .{ .wave = .noise, .dur = 0.05, .freq = 2600, .freq_end = 1200, .vol = 0.14 },
});
const lift = synth.render(&.{
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.06, .freq = 330, .freq_end = 520, .vol = 0.25 },
});
const throw = synth.render(&.{
    .{ .wave = .noise, .dur = 0.09, .freq = 1200, .freq_end = 3000, .vol = 0.05, .vol_end = 0.18 },
});
const thud = synth.render(&.{
    .{ .wave = .triangle, .dur = 0.1, .freq = 110, .freq_end = 55, .vol = 0.5 },
    .{ .wave = .noise, .dur = 0.05, .freq = 900, .vol = 0.15 },
});
// sfxr hit, brighter: the pot breaks
const shatter = synth.render(&.{
    .{ .wave = .noise, .dur = 0.04, .freq = 9000, .vol = 0.35, .vol_end = 0.3 },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.05, .freq = 1800, .freq_end = 600, .vol = 0.2 },
    .{ .wave = .noise, .dur = 0.1, .freq = 6000, .freq_end = 3000, .vol = 0.18 },
});
const rustle = synth.render(&.{
    .{ .wave = .noise, .dur = 0.05, .freq = 3500, .vol = 0.1, .vol_end = 0.2 },
    .{ .wave = .noise, .dur = 0.12, .freq = 2800, .freq_end = 1500, .vol = 0.2 },
});
const hop = synth.render(&.{
    .{ .wave = .triangle, .dur = 0.08, .freq = 400, .freq_end = 700, .vol = 0.3, .vol_end = 0.3 },
    .{ .wave = .triangle, .dur = 0.1, .freq = 700, .freq_end = 300, .vol = 0.3 },
});
// a wooden bucket: a creak, then water
const bucket = synth.render(&.{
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
});

// birds: fast slides with vibrato read as whistles; four calls
const bird = synth.render(&.{
    .{
        .wave = .triangle,
        .dur = 0.05,
        .freq = 2800,
        .freq_end = 3900,
        .vol = 0.12,
        .vibrato_hz = 40,
        .vibrato = 0.03,
    },
    .{ .wave = .triangle, .dur = 0.04, .freq = 2000, .vol = 0 },
    .{
        .wave = .triangle,
        .dur = 0.06,
        .freq = 3000,
        .freq_end = 4200,
        .vol = 0.12,
        .vibrato_hz = 40,
        .vibrato = 0.03,
    },
});
const bird_b = synth.render(&.{
    .{ .wave = .triangle, .dur = 0.04, .freq = 3600, .freq_end = 2800, .vol = 0.1, .vol_end = 0.1 },
    .{ .wave = .triangle, .dur = 0.04, .freq = 2800, .freq_end = 3700, .vol = 0.1, .vol_end = 0.1 },
    .{ .wave = .triangle, .dur = 0.05, .freq = 3700, .freq_end = 3000, .vol = 0.1 },
});
// a trill: one pitch shaken fast
const bird_c = synth.render(&.{
    .{
        .wave = .triangle,
        .dur = 0.22,
        .freq = 3300,
        .vol = 0.08,
        .vol_end = 0.02,
        .vibrato_hz = 28,
        .vibrato = 0.08,
    },
});
// a dove like coo: low, soft, falling
const bird_d = synth.render(&.{
    .{
        .wave = .triangle,
        .dur = 0.18,
        .freq = 520,
        .freq_end = 440,
        .vol = 0.14,
        .vol_end = 0.1,
        .vibrato_hz = 6,
        .vibrato = 0.02,
        .soft = 0.5,
    },
    .{ .wave = .triangle, .dur = 0.08, .freq = 440, .vol = 0 },
    .{ .wave = .triangle, .dur = 0.24, .freq = 480, .freq_end = 400, .vol = 0.12, .soft = 0.5 },
});
// the frayed cable: a short bright crackle, rare
const spark = synth.render(&.{
    .{ .wave = .noise, .dur = 0.03, .freq = 12000, .vol = 0.16 },
    .{ .wave = .noise, .dur = 0.02, .freq = 9000, .vol = 0 },
    .{ .wave = .noise, .dur = 0.04, .freq = 11000, .vol = 0.12 },
});
// a cricket: a high pulse switched on and off quickly
const cricket = synth.render(&.{
    .{ .wave = .pulse, .dur = 0.015, .freq = 4300, .vol = 0.05, .vol_end = 0.05 },
    .{ .wave = .pulse, .dur = 0.015, .freq = 4300, .vol = 0 },
    .{ .wave = .pulse, .dur = 0.015, .freq = 4300, .vol = 0.05, .vol_end = 0.05 },
    .{ .wave = .pulse, .dur = 0.015, .freq = 4300, .vol = 0 },
    .{ .wave = .pulse, .dur = 0.015, .freq = 4300, .vol = 0.05, .vol_end = 0.05 },
    .{ .wave = .pulse, .dur = 0.015, .freq = 4300, .vol = 0 },
    .{ .wave = .pulse, .dur = 0.015, .freq = 4300, .vol = 0.05, .vol_end = 0.05 },
    .{ .wave = .pulse, .dur = 0.015, .freq = 4300, .vol = 0 },
});
// a gust: low noise swelling and falling
const wind = synth.render(&.{
    .{ .wave = .noise, .dur = 0.4, .freq = 300, .freq_end = 900, .vol = 0, .vol_end = 0.09 },
    .{ .wave = .noise, .dur = 0.6, .freq = 900, .freq_end = 250, .vol = 0.09 },
});
// water lapping at the shore: low soft noise swelling and a small glug
const water = synth.render(&.{
    .{
        .wave = .noise,
        .dur = 0.18,
        .freq = 900,
        .freq_end = 500,
        .vol = 0.02,
        .vol_end = 0.07,
        .soft = 0.08,
        .attack = 0.05,
    },
    .{ .wave = .triangle, .dur = 0.08, .freq = 260, .freq_end = 180, .vol = 0.06, .soft = 0.5 },
    .{ .wave = .noise, .dur = 0.2, .freq = 500, .freq_end = 300, .vol = 0.05, .soft = 0.06 },
});

pub const samples = std.enums.EnumArray(Sfx, []const i16).init(.{
    .step = &step,
    .step_b = &step_b,
    .step_path = &step_path,
    .step_path_b = &step_path_b,
    .step_sand = &step_sand,
    .step_sand_b = &step_sand_b,
    .step_wood = &step_wood,
    .step_wood_b = &step_wood_b,
    .roll = &roll,
    .pickup = &pickup,
    .talk = &talk,
    .talk_b = &talk_b,
    .page = &page,
    .bag_open = &bag_open,
    .bag_close = &bag_close,
    .switch_item = &switch_item,
    .hurt = &hurt,
    .eat = &eat,
    .respawn = &respawn,
    .clunk = &clunk,
    .buzz = &buzz,
    .splash = &splash,
    .lift = &lift,
    .throw = &throw,
    .thud = &thud,
    .shatter = &shatter,
    .rustle = &rustle,
    .hop = &hop,
    .bucket = &bucket,
    .bird = &bird,
    .bird_b = &bird_b,
    .bird_c = &bird_c,
    .bird_d = &bird_d,
    .spark = &spark,
    .cricket = &cricket,
    .wind = &wind,
    .water = &water,
});

test "every sound has samples, all short" {
    for (std.enums.values(Sfx)) |s| {
        const n = samples.get(s).len;
        try std.testing.expect(n > 0 and n < synth.rate * 11 / 10);
    }
}
