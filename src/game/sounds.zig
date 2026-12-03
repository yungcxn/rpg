// the sound effects as chip voice recipes (engine synth segments), no audio files. the
// build renders them once (tools/sfx.zig) and sfx.zig plays the result. recipes follow
// sfxr's presets and gba/snes habits (kb/sfx-design.txt, playbooks/sound.txt).
const std = @import("std");
const synth = @import("synth");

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
    swing,
    thwack,
    clink,
    tired,
    // rogue robots: a beep when they spot you, the servo whine of a wind up, the lunge, the
    // blade on their shell, one going down
    robot_beep,
    robot_whine,
    robot_lunge,
    clank,
    clank_heavy,
    sizzle_hit,
    swing_great,
    swing_saber,
    bolt,
    bolt_hit,
    nova,
    parry,
    scrap,
    claw,
    rake,
    howl,
    morph_in,
    morph_out,
    robot_down,
    pickup,
    page,
    // voices (voice.zig): a speaker's letters as blips, pitched per letter by the game. a
    // person babbles a blip a letter (vowels open in their color, consonants clip: stop,
    // hiss, hum); a machine chirps data over static; the dish warbles through radio hiss;
    // a sign reads with a soft tick a word
    voice_a,
    voice_e,
    voice_i,
    voice_o,
    voice_u,
    voice_stop,
    voice_hiss,
    voice_hum,
    chirp,
    chirp_static,
    dish_tone,
    dish_hiss,
    read,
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
    // ambience, quieter (birds, crickets and the night's callers are live: engine.call)
    spark,
    water,
    // summer cicadas, a whole call each (seconds long): min-min by day, the sizzling abura
    // in the afternoon, the falling kana-kana of the higurashi at dawn and dusk
    cicada,
    cicada_abura,
    higurashi,
    // by place: frogs at the pond after dusk, a woodpecker in the forest, old metal
    // creaking and ticking by the relics
    frog,
    frog_b,
    woodpecker,
    creak,
    ping,
    // weather: drips, thunder near and far; steps in the wet (rain and wind are beds)
    drip,
    thunder,
    thunder_near,
    step_wet,
    step_wet_b,
    // the wreck crab (scene.crab_sound): legs skittering on its chase steps, the clamp's two
    // clacks, its spin's whirr, its tucked shell's clink, its hubcap popping and ringing out
    crab_skitter,
    crab_skitter_b,
    crab_clack,
    crab_clack_b,
    crab_whirr,
    crab_clink,
    crab_ring,
};

pub const Seg = synth.Segment;

// note frequencies (equal temperament)
pub const a5 = 880.0;
pub const c6 = 1046.5;
pub const e6 = 1318.5;

// footsteps: grass is soft (low passed noise), the path crunches, sand hisses, wood knocks;
// the second foot a little lower
const step: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.045, .freq = 5200, .freq_end = 2600, .vol = 0.22, .soft = 0.25 },
};
const step_b: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.045, .freq = 4700, .freq_end = 2350, .vol = 0.22, .soft = 0.25 },
};
const step_path: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.02, .freq = 7000, .vol = 0.2, .vol_end = 0.12, .soft = 0.6 },
    .{ .wave = .noise, .dur = 0.03, .freq = 3500, .vol = 0.12, .soft = 0.4 },
};
const step_path_b: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.02, .freq = 6200, .vol = 0.2, .vol_end = 0.12, .soft = 0.6 },
    .{ .wave = .noise, .dur = 0.03, .freq = 3100, .vol = 0.12, .soft = 0.4 },
};
const step_sand: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.06, .freq = 9000, .freq_end = 6000, .vol = 0.1, .soft = 0.35 },
};
const step_sand_b: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.06, .freq = 8200, .freq_end = 5500, .vol = 0.1, .soft = 0.35 },
};
const step_wood: []const Seg = &.{
    .{ .wave = .triangle, .dur = 0.05, .freq = 220, .freq_end = 150, .vol = 0.4, .detune = 30 },
    .{ .wave = .noise, .dur = 0.02, .freq = 2000, .vol = 0.06, .soft = 0.3 },
};
const step_wood_b: []const Seg = &.{
    .{ .wave = .triangle, .dur = 0.05, .freq = 200, .freq_end = 140, .vol = 0.4, .detune = 30 },
    .{ .wave = .noise, .dur = 0.02, .freq = 1800, .vol = 0.06, .soft = 0.3 },
};
// whoosh: the noise swells for 40% of the time while it rises, then falls away
const roll: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.07, .freq = 900, .freq_end = 2400, .vol = 0.05, .vol_end = 0.3 },
    .{ .wave = .noise, .dur = 0.11, .freq = 2400, .freq_end = 600, .vol = 0.3 },
};
// sfxr coin: a punch at the start, one jump up a fourth, a long fall
const pickup: []const Seg = &.{
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.06, .freq = c6, .vol = 0.45, .vol_end = 0.32 },
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.24, .freq = c6 * 1.335, .vol = 0.32 },
};
const page: []const Seg = &.{
    .{ .wave = .triangle, .dur = 0.07, .freq = 660, .freq_end = 990, .vol = 0.4 },
};
// a person's voice at e5, the speaker's pitch on top (voice.zig): vowels by duty, thin i to
// round u (high vowels a little higher, as in speech), each falling 3 %; consonants clip.
// a blip and its 3 ms release end inside the 33 ms a letter takes (2 ticks)
pub const voice_hz = 659.3;
fn vowel(comptime duty: f32, comptime duty_end: f32, comptime up: f32, comptime vol: f32) Seg {
    const hz = voice_hz * up;
    return .{
        .wave = .pulse,
        .duty = duty,
        .duty_end = duty_end,
        .dur = 0.028,
        .freq = hz,
        .freq_end = hz * 0.97,
        .vol = vol,
        .vol_end = vol * 0.6,
        .attack = 0.004,
    };
}
const voice_a: []const Seg = &.{vowel(0.5, 0.25, 1, 0.18)};
const voice_e: []const Seg = &.{vowel(0.25, 0.25, 1.03, 0.2)};
const voice_i: []const Seg = &.{vowel(0.125, 0.125, 1.12, 0.24)};
const voice_o: []const Seg = &.{with(vowel(0.5, 0.5, 0.97, 0.22), .{ .soft = 0.45 })};
const voice_u: []const Seg = &.{with(vowel(0.5, 0.5, 1.06, 0.3), .{ .wave = .triangle })};
const voice_stop: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.005, .freq = 9000, .vol = 0.16, .vol_end = 0.1, .attack = 0.001 },
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.01, .freq = voice_hz * 0.9, .vol = 0.1 },
};
const voice_hiss: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.016, .freq = 14000, .vol = 0.09, .vol_end = 0.02, .soft = 0.45 },
};
const voice_hum: []const Seg = &.{
    .{ .wave = .triangle, .dur = 0.018, .freq = voice_hz * 0.84, .vol = 0.22, .vol_end = 0.1 },
};
// machines: a short data chirp, static between; the dish: a warbling tone, radio hiss
const chirp: []const Seg = &.{
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.011, .freq = 1760, .vol = 0.22, .vol_end = 0.14 },
};
const chirp_static: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.011, .freq = 16000, .vol = 0.14, .vol_end = 0.07 },
};
const dish_tone: []const Seg = &.{.{
    .wave = .triangle,
    .dur = 0.03,
    .freq = 1046.5,
    .vol = 0.26,
    .vol_end = 0.12,
    .vibrato_hz = 12,
    .vibrato = 0.03,
    .attack = 0.004,
}};
const dish_hiss: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.03, .freq = 7000, .vol = 0.07, .vol_end = 0.02, .soft = 0.35 },
};
// a sign is read, not heard: a soft tick a word, as of a pencil going along
const read: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.012, .freq = 2200, .vol = 0.14, .vol_end = 0.03, .soft = 0.5 },
};
const bag_open: []const Seg = &.{
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.04, .freq = a5, .vol = 0.22, .vol_end = 0.22 },
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.07, .freq = e6, .vol = 0.22 },
};
const bag_close: []const Seg = &.{
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.04, .freq = e6, .vol = 0.22, .vol_end = 0.22 },
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.07, .freq = a5, .vol = 0.22 },
};
const switch_item: []const Seg = &.{
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.025, .freq = 1760, .vol = 0.2, .vol_end = 0.2 },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.03, .freq = 1320, .vol = 0.2 },
};

// sfxr hit: noise and a pulse falling fast to the floor
const hurt: []const Seg = &.{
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
// eating: two quick bites and a rising blip
const eat: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.04, .freq = 3500, .vol = 0.2 },
    .{ .wave = .noise, .dur = 0.03, .freq = 3500, .vol = 0 },
    .{ .wave = .noise, .dur = 0.04, .freq = 3000, .vol = 0.2 },
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.12, .freq = 660, .freq_end = 1320, .vol = 0.25 },
};
// back on your feet: a falling then rising arpeggio
const respawn: []const Seg = &.{
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.08, .freq = 660, .vol = 0.25, .vol_end = 0.25 },
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.08, .freq = 440, .vol = 0.25, .vol_end = 0.25 },
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.08, .freq = 660, .vol = 0.25, .vol_end = 0.25 },
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.2, .freq = 880, .vol = 0.25 },
};

// a can dropping in an old machine: a low thud and a rattle
const clunk: []const Seg = &.{
    .{ .wave = .triangle, .dur = 0.06, .freq = 140, .freq_end = 70, .vol = 0.45 },
    .{ .wave = .noise, .dur = 0.08, .freq = 1800, .vol = 0.12 },
};
// a live cable: a clean mains hum, its harmonic on a second voice (the old crackle sounded
// like a fire)
const buzz: []const Seg = &.{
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

const splash: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.05, .freq = 2600, .freq_end = 1200, .vol = 0.14 },
};
const lift: []const Seg = &.{
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.06, .freq = 330, .freq_end = 520, .vol = 0.25 },
};
const throw: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.09, .freq = 1200, .freq_end = 3000, .vol = 0.05, .vol_end = 0.18 },
};
const thud: []const Seg = &.{
    .{ .wave = .triangle, .dur = 0.1, .freq = 110, .freq_end = 55, .vol = 0.5 },
    .{ .wave = .noise, .dur = 0.05, .freq = 900, .vol = 0.15 },
};
// sfxr hit, brighter: the pot breaks
const shatter: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.04, .freq = 9000, .vol = 0.35, .vol_end = 0.3 },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.05, .freq = 1800, .freq_end = 600, .vol = 0.2 },
    .{ .wave = .noise, .dur = 0.1, .freq = 6000, .freq_end = 3000, .vol = 0.18 },
};
const rustle: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.05, .freq = 3500, .vol = 0.1, .vol_end = 0.2 },
    .{ .wave = .noise, .dur = 0.12, .freq = 2800, .freq_end = 1500, .vol = 0.2 },
};
const hop: []const Seg = &.{
    .{ .wave = .triangle, .dur = 0.08, .freq = 400, .freq_end = 700, .vol = 0.3, .vol_end = 0.3 },
    .{ .wave = .triangle, .dur = 0.1, .freq = 700, .freq_end = 300, .vol = 0.3 },
};
// a wooden bucket: a creak, then water
const bucket: []const Seg = &.{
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

// the frayed cable: a short bright crackle, rare
const spark: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.03, .freq = 12000, .vol = 0.16 },
    .{ .wave = .noise, .dur = 0.02, .freq = 9000, .vol = 0 },
    .{ .wave = .noise, .dur = 0.04, .freq = 11000, .vol = 0.12 },
};
// water lapping at the shore: low soft noise swelling and a small glug
const water: []const Seg = &.{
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
};

// a frog: two raspy croaks bending down (fast deep vibrato makes the rasp), a lower one
fn croak(comptime f: f32) [3]Seg {
    const rasp: Seg = .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.06,
        .freq = f,
        .freq_end = f * 0.7,
        .vol = 0.12,
        .vol_end = 0.08,
        .vibrato_hz = 60,
        .vibrato = 0.15,
        .soft = 0.6,
    };
    return .{
        rasp,
        .{ .wave = .pulse, .dur = 0.05, .freq = f, .vol = 0 },
        with(rasp, .{ .dur = 0.08, .freq = f * 0.9, .freq_end = f * 0.6 }),
    };
}
const frog: []const Seg = &croak(380);
const frog_b: []const Seg = &croak(300);
// a woodpecker drumming: a dozen dry knocks at 18 a second, dying away
const woodpecker: []const Seg = &knocks();

fn knocks() [2 * knock_count]Seg {
    var out: [2 * knock_count]Seg = undefined;
    for (0..knock_count) |k| {
        const kf: f32 = @floatFromInt(k);
        const v = 0.14 * (1 - kf / knock_count * 0.7);
        out[2 * k] = .{ .wave = .noise, .dur = 0.012, .freq = 3000, .vol = v, .soft = 0.6 };
        out[2 * k + 1] = .{ .wave = .noise, .dur = 0.043, .freq = 3000, .vol = 0 };
    }
    return out;
}
const knock_count = 12;
// old metal: a slow groan bending down (a slow wobble makes it strain), a cooling tick
const creak: []const Seg = &.{
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.45,
        .freq = 190,
        .freq_end = 150,
        .vol = 0.05,
        .vol_end = 0.02,
        .vibrato_hz = 9,
        .vibrato = 0.05,
        .soft = 0.35,
        .attack = 0.06,
    },
};
const ping: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.008, .freq = 9000, .vol = 0.06 },
    .{ .wave = .triangle, .dur = 0.12, .freq = 2350, .freq_end = 2300, .vol = 0.05 },
};

// a drop on a leaf close by
const drip: []const Seg = &.{
    .{ .wave = .triangle, .dur = 0.03, .freq = 2600, .freq_end = 1800, .vol = 0.06 },
    .{ .wave = .triangle, .dur = 0.02, .freq = 3000, .vol = 0.03 },
};
// thunder: a low rumble rolling (slow tremolo); near strikes crack first
const rumble: Seg = .{
    .wave = .noise,
    .dur = 2.2,
    .freq = 400,
    .freq_end = 80,
    .vol = 0.22,
    .soft = 0.1,
    .attack = 0.15,
};
const thunder: []const Seg = &tremolo(with(rumble, .{ .vol = 0.16, .soft = 0.07 }), 4, 0.5);
const thunder_near: []const Seg = &([_]Seg{
    .{ .wave = .noise, .dur = 0.08, .freq = 3000, .freq_end = 1200, .vol = 0.3, .soft = 0.5 },
} ++ tremolo(rumble, 5, 0.5));
// wet steps squelch: a short splashy hiss over a soft thud
const step_wet: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.05, .freq = 1500, .freq_end = 900, .vol = 0.12, .soft = 0.3 },
    .{ .wave = .triangle, .dur = 0.05, .freq = 200, .freq_end = 150, .vol = 0.06, .soft = 0.5 },
};
const step_wet_b: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.05, .freq = 1300, .freq_end = 800, .vol = 0.12, .soft = 0.3 },
    .{ .wave = .triangle, .dur = 0.05, .freq = 180, .freq_end = 140, .vol = 0.06, .soft = 0.5 },
};

// a sword swing: a fast bright whoosh rising then falling, a thin metal ring under it
const swing: []const Seg = &.{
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

// the blade into the straw dummy: a dull thump with a dry straw rustle after
const thwack: []const Seg = &.{
    .{ .wave = .triangle, .dur = 0.06, .freq = 180, .freq_end = 90, .vol = 0.4, .detune = 25 },
    .{ .wave = .noise, .dur = 0.12, .freq = 6000, .freq_end = 3000, .vol = 0.12, .soft = 0.4 },
};

// the blade on stone: a bright metal ping ringing out, a gritty scrape under it
const clink: []const Seg = &.{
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

// a robot spots you: two quick rising chip beeps
const robot_beep: []const Seg = &.{
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.05, .freq = 1400, .vol = 0.12, .vol_end = 0.12 },
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.03, .freq = 1400, .vol = 0 },
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.07, .freq = 2100, .vol = 0.12, .vol_end = 0.06 },
};
// the wind up telegraph: a servo whine climbing for the whole wind up (26 ticks)
const robot_whine: []const Seg = &.{
    .{
        .wave = .pulse,
        .duty = 0.125,
        .duty_end = 0.5,
        .dur = 0.43,
        .freq = 300,
        .freq_end = 1500,
        .vol = 0.05,
        .vol_end = 0.13,
        .vibrato_hz = 22,
        .vibrato = 0.03,
        .detune = 12,
    },
};
// the lunge: a hard metallic whoosh dropping
const robot_lunge: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.12, .freq = 7000, .freq_end = 1500, .vol = 0.18, .soft = 0.5 },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.08, .freq = 500, .freq_end = 200, .vol = 0.06 },
};
// the blade on a robot's shell: a heavy clank with a ringing tail
const clank: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.03, .freq = 6000, .vol = 0.22, .soft = 0.6 },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.16,
        .freq = 900,
        .freq_end = 850,
        .vol = 0.14,
        .detune = 35,
    },
};
// the greatsword on a robot: a lower, heavier clank with a long ring
const clank_heavy: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.04, .freq = 4000, .vol = 0.26, .soft = 0.5 },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.24,
        .freq = 520,
        .freq_end = 480,
        .vol = 0.16,
        .detune = 40,
    },
};
// the light saber through a robot shell: a hot sizzle over a falling hum
const sizzle_hit: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.1, .freq = 13000, .freq_end = 7000, .vol = 0.14, .soft = 0.6 },
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.12, .freq = 300, .freq_end = 180, .vol = 0.08 },
};
// the greatsword's swing: slower and lower than the rusty sword's, a low body under it
const swing_great: []const Seg = &.{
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
// the saber's swing: a buzzing hum bending down with a thin sizzle on top
const swing_saber: []const Seg = &.{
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
// a spell bolt leaving the hand: a falling zap
const bolt: []const Seg = &.{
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
// a bolt bursting on something: a fizz and a soft pop
const bolt_hit: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.08, .freq = 8000, .freq_end = 2000, .vol = 0.14, .soft = 0.6 },
    .{ .wave = .triangle, .dur = 0.06, .freq = 600, .freq_end = 200, .vol = 0.1 },
};
// the nova: a deep whomp with a rushing tail
const nova: []const Seg = &.{
    .{ .wave = .triangle, .dur = 0.25, .freq = 160, .freq_end = 50, .vol = 0.35, .detune = 20 },
    .{ .wave = .noise, .dur = 0.3, .freq = 3000, .freq_end = 400, .vol = 0.16, .soft = 0.4 },
};
// a parried lunge: a bright clang ringing out, a fifth above it
const parry: []const Seg = &.{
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
// a robot coming apart: scrap rattling down after the power down
const scrap: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.03, .freq = 5000, .vol = 0.15, .soft = 0.6 },
    .{ .wave = .noise, .dur = 0.04, .freq = 5000, .vol = 0 },
    .{ .wave = .noise, .dur = 0.03, .freq = 4000, .vol = 0.1, .soft = 0.6 },
    .{ .wave = .noise, .dur = 0.05, .freq = 4000, .vol = 0 },
    .{ .wave = .noise, .dur = 0.03, .freq = 3000, .vol = 0.07, .soft = 0.6 },
};
// the wolf's claws through the air: a short tearing swish
const claw: []const Seg = &.{
    .{
        .wave = .noise,
        .dur = 0.03,
        .freq = 4000,
        .freq_end = 11000,
        .vol = 0.05,
        .vol_end = 0.16,
        .soft = 0.55,
    },
    .{ .wave = .noise, .dur = 0.06, .freq = 11000, .freq_end = 3000, .vol = 0.16, .soft = 0.5 },
};
// claws raking a robot shell: three quick metal scrapes
const rake: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.025, .freq = 9000, .vol = 0.16, .soft = 0.7 },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.03, .freq = 1500, .vol = 0.08 },
    .{ .wave = .noise, .dur = 0.025, .freq = 8000, .vol = 0.12, .soft = 0.7 },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.03, .freq = 1350, .vol = 0.06 },
    .{ .wave = .noise, .dur = 0.03, .freq = 7000, .vol = 0.08, .soft = 0.7 },
};
// the howl: a rising cry with a wide wobble, held, falling away
const howl: []const Seg = &.{
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.18,
        .freq = 330,
        .freq_end = 520,
        .vol = 0.04,
        .vol_end = 0.16,
        .detune = 20,
        .vibrato_hz = 6,
        .vibrato = 0.02,
        .attack = 0.05,
    },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.45,
        .freq = 520,
        .freq_end = 470,
        .vol = 0.16,
        .vol_end = 0.1,
        .detune = 20,
        .vibrato_hz = 7,
        .vibrato = 0.025,
    },
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.3, .freq = 470, .freq_end = 300, .vol = 0.1 },
};
// changing into the wolf: a low growl swelling into a snarl
const morph_in: []const Seg = &.{
    .{
        .wave = .noise,
        .dur = 0.35,
        .freq = 300,
        .freq_end = 600,
        .vol = 0.05,
        .vol_end = 0.2,
        .soft = 0.3,
        .attack = 0.05,
    },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.25,
        .freq = 110,
        .freq_end = 180,
        .vol = 0.14,
        .detune = 40,
        .vibrato_hz = 25,
        .vibrato = 0.08,
    },
};
// back to human: a long breath out falling
const morph_out: []const Seg = &.{
    .{
        .wave = .noise,
        .dur = 0.4,
        .freq = 1500,
        .freq_end = 500,
        .vol = 0.12,
        .soft = 0.35,
        .attack = 0.04,
    },
};
// a robot going down: a crackle, a falling power down tone, a pop
const robot_down: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.08, .freq = 12000, .freq_end = 5000, .vol = 0.2, .soft = 0.6 },
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.3, .freq = 900, .freq_end = 80, .vol = 0.12 },
    .{ .wave = .noise, .dur = 0.15, .freq = 2000, .freq_end = 300, .vol = 0.2, .soft = 0.25 },
};

// out of stamina: a short soft huff, breath falling
const tired: []const Seg = &.{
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

// a segment cut into pieces whose volume swings between full and `1 - depth` `hz` times a
// second: the buzz of a cicada's tymbals
pub fn tremolo(comptime s: Seg, comptime hz: f32, comptime depth: f32) [pieces_of(s, hz)]Seg {
    const n = pieces_of(s, hz);
    var out: [n]Seg = undefined;
    const f1 = s.freq_end orelse s.freq;
    for (&out, 0..) |*p, i| {
        const t0 = @as(f32, @floatFromInt(i)) / n;
        const t1 = @as(f32, @floatFromInt(i + 1)) / n;
        const low = 1 - depth;
        const a: f32 = if (i % 2 == 0) 1 else low;
        const b: f32 = if (i % 2 == 0) low else 1;
        p.* = s;
        p.dur = s.dur / n;
        p.freq = s.freq + (f1 - s.freq) * t0;
        p.freq_end = s.freq + (f1 - s.freq) * t1;
        p.vol = (s.vol + (s.vol_end - s.vol) * t0) * a;
        p.vol_end = (s.vol + (s.vol_end - s.vol) * t1) * b;
        p.attack = if (i == 0) s.attack else 0;
    }
    return out;
}

fn pieces_of(comptime s: Seg, comptime hz: f32) usize {
    return @max(1, @as(usize, @intFromFloat(@round(s.dur * hz * 2))));
}

// min-min: five whiny rising "min"s over a faint hum, then a long falling "meee"
const min_note: Seg = .{
    .wave = .pulse,
    .duty = 0.125,
    .dur = 0.2,
    .freq = 3300,
    .freq_end = 3900,
    .vol = 0.03,
    .vol_end = 0.06,
    .vibrato_hz = 11,
    .vibrato = 0.02,
};
const min_hum: Seg = .{
    .wave = .pulse,
    .duty = 0.125,
    .dur = 0.07,
    .freq = 3300,
    .vol = 0.012,
    .vol_end = 0.012,
    .attack = 0,
};
const min = tremolo(min_note, 45, 0.7) ++ [_]Seg{min_hum};
const cicada: []const Seg = &(min ++ min ++ min ++ min ++ min ++ tremolo(.{
    .wave = .pulse,
    .duty = 0.125,
    .dur = 1.1,
    .freq = 3900,
    .freq_end = 3000,
    .vol = 0.06,
    .vibrato_hz = 7,
    .vibrato = 0.03,
    .attack = 0,
}, 35, 0.6));
// abura: a bright sizzle swelling, holding, fading
const sizzle: Seg = .{ .wave = .noise, .dur = 0.6, .freq = 13000, .vol = 0, .soft = 0.5 };
const sizzle_in = with(sizzle, .{ .vol_end = 0.055 });
const sizzle_hold = with(sizzle, .{
    .dur = 1.2,
    .freq = 13500,
    .vol = 0.055,
    .vol_end = 0.05,
    .attack = 0,
});
const sizzle_out = with(sizzle, .{ .dur = 0.5, .vol = 0.05, .attack = 0 });
const cicada_abura: []const Seg = &(tremolo(sizzle_in, 25, 0.4) ++
    tremolo(sizzle_hold, 25, 0.4) ++ tremolo(sizzle_out, 25, 0.4));

// a segment with some fields changed
fn with(comptime s: Seg, comptime changes: anytype) Seg {
    var out = s;
    for (std.meta.fieldNames(@TypeOf(changes))) |name| @field(out, name) = @field(changes, name);
    return out;
}
// higurashi: a run of "kana" notes, each bending down, the run slowing, falling and fading
const higurashi: []const Seg = &kana_run();

fn kana_run() [kana_notes * (kana_pieces + 1)]Seg {
    var out: [kana_notes * (kana_pieces + 1)]Seg = undefined;
    inline for (0..kana_notes) |k| {
        const kf: f32 = @floatFromInt(k);
        const note: Seg = .{
            .wave = .pulse,
            .duty = 0.25,
            .dur = kana_note_dur,
            .freq = 4700 - kf * 60,
            .freq_end = 4300 - kf * 60,
            .vol = 0.06 - kf * 0.003,
            .vol_end = 0.03 - kf * 0.0015,
        };
        const piece = tremolo(note, kana_hz, 0.5);
        for (piece, 0..) |p, i| out[k * (kana_pieces + 1) + i] = p;
        out[k * (kana_pieces + 1) + kana_pieces] = .{
            .wave = .pulse,
            .dur = 0.04 + kf * 0.006,
            .freq = 4300,
            .vol = 0,
        };
    }
    return out;
}

const kana_notes = 12;
const kana_note_dur = 0.1;
const kana_hz = 70;
const kana_note: Seg = .{ .wave = .pulse, .dur = kana_note_dur, .freq = 1, .vol = 0 };
const kana_pieces = pieces_of(kana_note, kana_hz);

pub const segments = std.enums.EnumArray(Sfx, []const Seg).init(.{
    .step = step,
    .step_b = step_b,
    .step_path = step_path,
    .step_path_b = step_path_b,
    .step_sand = step_sand,
    .step_sand_b = step_sand_b,
    .step_wood = step_wood,
    .step_wood_b = step_wood_b,
    .roll = roll,
    .swing = swing,
    .thwack = thwack,
    .clink = clink,
    .tired = tired,
    .robot_beep = robot_beep,
    .robot_whine = robot_whine,
    .robot_lunge = robot_lunge,
    .clank = clank,
    .clank_heavy = clank_heavy,
    .sizzle_hit = sizzle_hit,
    .swing_great = swing_great,
    .swing_saber = swing_saber,
    .bolt = bolt,
    .bolt_hit = bolt_hit,
    .nova = nova,
    .parry = parry,
    .scrap = scrap,
    .claw = claw,
    .rake = rake,
    .howl = howl,
    .morph_in = morph_in,
    .morph_out = morph_out,
    .robot_down = robot_down,
    .pickup = pickup,
    .page = page,
    .voice_a = voice_a,
    .voice_e = voice_e,
    .voice_i = voice_i,
    .voice_o = voice_o,
    .voice_u = voice_u,
    .voice_stop = voice_stop,
    .voice_hiss = voice_hiss,
    .voice_hum = voice_hum,
    .chirp = chirp,
    .chirp_static = chirp_static,
    .dish_tone = dish_tone,
    .dish_hiss = dish_hiss,
    .read = read,
    .bag_open = bag_open,
    .bag_close = bag_close,
    .switch_item = switch_item,
    .hurt = hurt,
    .eat = eat,
    .respawn = respawn,
    .clunk = clunk,
    .buzz = buzz,
    .splash = splash,
    .lift = lift,
    .throw = throw,
    .thud = thud,
    .shatter = shatter,
    .rustle = rustle,
    .hop = hop,
    .bucket = bucket,
    .spark = spark,
    .water = water,
    .cicada = cicada,
    .cicada_abura = cicada_abura,
    .higurashi = higurashi,
    .frog = frog,
    .frog_b = frog_b,
    .woodpecker = woodpecker,
    .creak = creak,
    .ping = ping,
    .drip = drip,
    .thunder = thunder,
    .thunder_near = thunder_near,
    .step_wet = step_wet,
    .step_wet_b = step_wet_b,
    .crab_skitter = crab_skitter,
    .crab_skitter_b = crab_skitter_b,
    .crab_clack = crab_clack,
    .crab_clack_b = crab_clack_b,
    .crab_whirr = crab_whirr,
    .crab_clink = crab_clink,
    .crab_ring = crab_ring,
});

// where each sound starts in the rendered file, in samples; the last entry is the total
pub const offsets = blk: {
    @setEvalBranchQuota(100_000);
    var o: [std.enums.values(Sfx).len + 1]usize = undefined;
    o[0] = 0;
    for (std.enums.values(Sfx), 0..) |s, i| o[i + 1] = o[i] + synth.samples_of(segments.get(s));
    break :blk o;
};
pub const total = offsets[offsets.len - 1];

// the wreck crab (kb/creatures.txt A). its legs: two taps of steel tips a step, a tiny ping
// in the first, the second foot lower. its claw: a hard tick and a hollow knock falling, a
// scrape after; the second snap a minor third up and louder (the one to parry). the shell is
// one pressed steel body: a triangle with its partial at 2.76x (a plate's), the clink short,
// the hubcap's ring out long, wobbling faster as it settles on its rim
fn skitter(comptime hz: f32, comptime gap: f32) []const Seg {
    const tap: Seg = .{
        .wave = .noise,
        .dur = 0.006,
        .freq = hz,
        .vol = 0.16,
        .vol_end = 0.04,
        .soft = 0.7,
        .attack = 0.002,
    };
    return &.{
        tap,
        .{ .wave = .pulse, .duty = 0.125, .dur = 0.008, .freq = hz / 3, .vol = 0.05 },
        .{ .wave = .noise, .dur = gap, .freq = hz, .vol = 0 },
        with(tap, .{ .freq = hz * 0.85, .vol = 0.12, .vol_end = 0.03 }),
    };
}
const crab_skitter = skitter(9000, 0.018);
const crab_skitter_b = skitter(8300, 0.021);

fn clack(comptime up: f32, comptime loud: f32) []const Seg {
    return &.{
        .{
            .wave = .noise,
            .dur = 0.006,
            .freq = 11000,
            .vol = 0.3 * loud,
            .vol_end = 0.22 * loud,
            .attack = 0.0015,
        },
        .{
            .wave = .pulse,
            .duty = 0.25,
            .dur = 0.05,
            .freq = 1150 * up,
            .freq_end = 760 * up,
            .vol = 0.24 * loud,
            .vol_end = 0.05 * loud,
            .detune = 40,
            .attack = 0.002,
        },
        .{ .wave = .noise, .dur = 0.03, .freq = 3200, .freq_end = 1600, .vol = 0.05, .soft = 0.5 },
    };
}
const crab_clack = clack(1, 0.86);
const crab_clack_b = clack(1.19, 0.97);

// the spin (robots.crab_spin): a low motor winding up through its wind up, the rim grinding
// round through its active ticks, running down after; seconds at 60 ticks a second
pub const crab_spin_windup = 14.0 / 60.0;
pub const crab_spin_active = 16.0 / 60.0;
const whirr_up: Seg = .{
    .wave = .pulse,
    .duty = 0.125,
    .duty_end = 0.25,
    .dur = crab_spin_windup,
    .freq = 110,
    .freq_end = 250,
    .vol = 0.04,
    .vol_end = 0.11,
    .detune = 30,
    .soft = 0.5,
    .attack = 0.04,
};
const whirr_spin: Seg = .{
    .wave = .noise,
    .dur = crab_spin_active,
    .freq = 2600,
    .freq_end = 3000,
    .vol = 0.145,
    .vol_end = 0.145,
    .soft = 0.4,
};
const whirr_down: Seg = with(whirr_spin, .{ .dur = 0.25, .freq = 3000, .freq_end = 1200 });
const crab_whirr: []const Seg = &(tremolo(whirr_up, 12, 0.5) ++ tremolo(whirr_spin, 30, 0.6) ++
    tremolo(with(whirr_down, .{ .vol = 0.13, .vol_end = 0 }), 20, 0.5));

const shell: Seg = .{ .wave = .triangle, .dur = 0.2, .freq = 1180, .vol = 0.16, .detune = 1758 };
const crab_clink: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.015, .freq = 9000, .vol = 0.16, .soft = 0.7 },
    with(shell, .{ .freq_end = 1170, .vibrato_hz = 7, .vibrato = 0.003 }),
};
// the death (scene: 3 frames in its 30 ticks): the hubcap pops off at once, lands face up
// at the last frame and rings on its rim, wobbling faster and fading
pub const crab_cap_lands = 20.0 / 60.0;
const cap_pop = [_]Seg{
    .{ .wave = .noise, .dur = 0.01, .freq = 5000, .vol = 0.17, .soft = 0.6 },
    .{ .wave = .triangle, .dur = 0.03, .freq = 600, .freq_end = 1180, .vol = 0.1 },
};
fn wobble(comptime dur: f32, comptime hz: f32, comptime vol: f32, comptime vol_end: f32) [
    pieces_of(with(shell, .{ .dur = dur }), hz)
]Seg {
    return tremolo(with(shell, .{ .dur = dur, .vol = vol, .vol_end = vol_end }), hz, 0.7);
}
const crab_ring: []const Seg = &(cap_pop ++ [_]Seg{
    .{ .wave = .triangle, .dur = crab_cap_lands - 0.04, .freq = 1180, .vol = 0 },
    .{ .wave = .noise, .dur = 0.012, .freq = 9000, .vol = 0.19, .soft = 0.7 },
} ++ wobble(0.16, 9, 0.135, 0.1) ++ wobble(0.14, 13, 0.1, 0.075) ++
    wobble(0.12, 19, 0.075, 0.05) ++ wobble(0.1, 27, 0.05, 0.03) ++ wobble(0.08, 38, 0.03, 0.0));
