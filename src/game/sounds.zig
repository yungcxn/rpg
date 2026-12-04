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
    // the werewolf's own (kit.zig): paws by ground (a front and a rear paw), claws scrabbling
    // off in a dash, a roar on the maul and the charged leap, a growl (the charge, the
    // crouch, idling),
    // claws on stone, straw and leaves ripping, a yelp when hit and a whine on the last
    // heart, panting, a breath in and out at rest, the forced change back torn
    wolf_paw_grass,
    wolf_paw_path,
    wolf_paw_sand,
    wolf_paw_wood,
    wolf_paw_wet,
    wolf_scrabble,
    wolf_growl,
    wolf_scrape,
    wolf_rip,
    wolf_yelp,
    wolf_whine,
    wolf_pant,
    wolf_breath_in,
    wolf_breath_out,
    wolf_torn,
    wolf_roar,
    // the survey tripod (tripod.zig): a pole foot on the turf (two), its head whirring round
    // onto you, three feet set, the rangefinder beep (pitched by the count), the roll only
    // whine with the blink's gap, the burst's dry crack, the lock lost, cooling (steam and
    // ticking metal), the kick cocked and stabbed, folding asleep and waking, the lens cracking
    tripod_step,
    tripod_step_b,
    tripod_spot,
    tripod_plant,
    tripod_tick,
    tripod_whine,
    tripod_crack,
    tripod_lost,
    tripod_cool,
    tripod_cock,
    tripod_stab,
    tripod_fold,
    tripod_unfold,
    tripod_wake,
    tripod_death,
    // the collie (scene.collie_sound): its herding whistle (a steam reed, two notes), the
    // nip's shiver and snap, the drive's chuffs and gallop, its trot on a chase (two feet)
    collie_whistle,
    collie_tell,
    collie_snap,
    collie_gather,
    collie_gallop,
    collie_trot,
    collie_trot_b,
    // the banger (scene.banger_sound): the pressure hiss with its regulator ticking faster,
    // the bang, the relief valve venting, its kick (pawls, the shoe), the death's ring
    banger_hiss,
    banger_bang,
    banger_vent,
    banger_kick,
    banger_stomp,
    banger_ring,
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

// a robot spots you (direction a, the user 2026-12-04: grounded machinery, no beeps): two
// relay clacks with a servo hiss swelling between
const robot_beep: []const Seg = &(relay(1500, 0.373) ++ [_]Seg{
    rest(0.025),
    .{
        .wave = .noise,
        .dur = 0.08,
        .freq = 3200,
        .freq_end = 4200,
        .vol = 0.05,
        .vol_end = 0.249,
        .soft = 0.3,
        .attack = 0.03,
    },
} ++ relay(2200, 0.348));
// the wind up telegraph (26 ticks): a gear ratchet tightening into a rev over a hum rising
// four semitones; the rhythm carries it, not the pitch
const robot_whine: []const Seg = &spool(8, 0.30, 0.8, .{ 170, 215 }, .{ 0.097, 0.227 }, 900, 0.276);
// the lunge: a latch, a short piston rush, a steel thunk
const robot_lunge: []const Seg = &([_]Seg{
    .{ .wave = .noise, .dur = 0.004, .freq = 8000, .vol = 0.277, .soft = 0.7, .attack = 0.001 },
    .{
        .wave = .noise,
        .dur = 0.09,
        .freq = 5200,
        .freq_end = 3600,
        .vol = 0.203,
        .vol_end = 0.028,
        .soft = 0.35,
    },
    .{ .wave = .triangle, .dur = 0.06, .freq = 190, .freq_end = 120, .vol = 0.221, .detune = 1758 },
});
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
    const d1 = s.duty_end orelse s.duty;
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
        p.duty = s.duty + (d1 - s.duty) * t0;
        p.duty_end = s.duty + (d1 - s.duty) * t1;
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
// the machines' parts (direction a): a relay or gear tap over a steel body with a plate
// partial, a rest, a plate ting, a ratchet tightening over a rising hum
fn relay(comptime hz: f32, comptime vol: f32) [2]Seg {
    return .{
        .{
            .wave = .noise,
            .dur = 0.004,
            .freq = 5000,
            .vol = vol,
            .vol_end = vol * 0.5,
            .soft = 0.6,
            .attack = 0.001,
        },
        .{
            .wave = .triangle,
            .dur = 0.012,
            .freq = hz,
            .vol = vol * 0.7,
            .detune = 1758,
            .attack = 0.001,
        },
    };
}
fn rest(comptime dur: f32) Seg {
    return .{ .wave = .noise, .dur = dur, .freq = 3000, .vol = 0 };
}
fn ting(comptime hz: f32, comptime vol: f32) Seg {
    return .{
        .wave = .triangle,
        .dur = 0.04,
        .freq = hz,
        .freq_end = hz * 0.99,
        .vol = vol,
        .detune = 1758,
        .attack = 0.001,
    };
}
fn spool(
    comptime n: usize,
    comptime gaps: f32,
    comptime r: f32,
    comptime hum: [2]f32,
    comptime vol: [2]f32,
    comptime tap_hz: f32,
    comptime tap_vol: f32,
) [3 * n]Seg {
    @setEvalBranchQuota(100_000);
    var out: [3 * n]Seg = undefined;
    var sum: f32 = 0;
    var rk: f32 = 1;
    for (0..n) |_| {
        sum += rk;
        rk *= r;
    }
    var g = gaps / sum;
    for (0..n) |k| {
        const a = @as(f32, @floatFromInt(k)) / n;
        const b = @as(f32, @floatFromInt(k + 1)) / n;
        const t = relay(tap_hz * std.math.pow(f32, 2, a * 0.25), tap_vol);
        out[3 * k] = t[0];
        out[3 * k + 1] = t[1];
        out[3 * k + 2] = .{
            .wave = .triangle,
            .dur = g,
            .freq = hum[0] * std.math.pow(f32, hum[1] / hum[0], a),
            .freq_end = hum[0] * std.math.pow(f32, hum[1] / hum[0], b),
            .vol = vol[0] + (vol[1] - vol[0]) * a,
            .vol_end = vol[0] + (vol[1] - vol[0]) * b,
            .detune = 1758,
            .soft = 0.5,
            .attack = 0.004,
        };
        g *= r;
    }
    return out;
}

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
    .wolf_paw_grass = wolf_paw_grass,
    .wolf_paw_path = wolf_paw_path,
    .wolf_paw_sand = wolf_paw_sand,
    .wolf_paw_wood = wolf_paw_wood,
    .wolf_paw_wet = wolf_paw_wet,
    .wolf_scrabble = wolf_scrabble,
    .wolf_growl = wolf_growl,
    .wolf_scrape = wolf_scrape,
    .wolf_rip = wolf_rip,
    .wolf_yelp = wolf_yelp,
    .wolf_whine = wolf_whine,
    .wolf_pant = wolf_pant,
    .wolf_breath_in = wolf_breath_in,
    .wolf_breath_out = wolf_breath_out,
    .wolf_torn = wolf_torn,
    .wolf_roar = wolf_roar,
    .tripod_step = tripod_step,
    .tripod_step_b = tripod_step_b,
    .tripod_spot = tripod_spot,
    .tripod_plant = tripod_plant,
    .tripod_tick = tripod_tick,
    .tripod_whine = tripod_whine,
    .tripod_crack = tripod_crack,
    .tripod_lost = tripod_lost,
    .tripod_cool = tripod_cool,
    .tripod_cock = tripod_cock,
    .tripod_stab = tripod_stab,
    .tripod_fold = tripod_fold,
    .tripod_unfold = tripod_unfold,
    .tripod_wake = tripod_wake,
    .tripod_death = tripod_death,
    .collie_whistle = collie_whistle,
    .collie_tell = collie_tell,
    .collie_snap = collie_snap,
    .collie_gather = collie_gather,
    .collie_gallop = collie_gallop,
    .collie_trot = collie_trot,
    .collie_trot_b = collie_trot_b,
    .banger_hiss = banger_hiss,
    .banger_bang = banger_bang,
    .banger_vent = banger_vent,
    .banger_kick = banger_kick,
    .banger_stomp = banger_stomp,
    .banger_ring = banger_ring,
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

// the werewolf (kit.zig): its steps are the human's pitched down with a paw layer on top. a
// paw: a heavy beast's footfall (the user 2026-12-04: "way harder and harsher as he weighs a
// lot"): a hard crack of the claws hitting first, a deep rough pad thump (a second voice
// detuned: grit in the weight), then what the ground adds (grass brushing, claws clicking on
// the path, grain hissing, claws on boards, a wet splat); the rear paw the same, quieter and
// lower 12 ms after: four feet heard as a gait, not one foot
const pad: Seg = .{
    .wave = .triangle,
    .dur = 0.05,
    .freq = 78,
    .freq_end = 40,
    .vol = 0.3,
    .detune = 45,
    .attack = 0.002,
};
const heavy = 1.25;
const crack: Seg = .{
    .wave = .noise,
    .dur = 0.008,
    .freq = 2600,
    .vol = 0.16,
    .soft = 0.7,
    .attack = 0.001,
};
const rear_gap = 0.012;
fn paw(comptime thump: Seg, comptime over: []const Seg) []const Seg {
    var rear: [over.len]Seg = undefined;
    for (&rear, over) |*r, o| r.* = with(o, .{
        .freq = o.freq * 0.9,
        .vol = o.vol * 0.7,
        .vol_end = o.vol_end * 0.7,
    });
    const front = with(thump, .{ .vol = @min(thump.vol * heavy, 1) });
    const back = with(thump, .{
        .freq = thump.freq * 0.88,
        .freq_end = (thump.freq_end orelse thump.freq) * 0.88,
        .vol = @min(thump.vol * heavy * 0.65, 1),
    });
    const rear_crack = with(crack, .{ .freq = crack.freq * 0.85, .vol = crack.vol * 0.6 });
    return &([_]Seg{ crack, front } ++ over[0..over.len].* ++
        [_]Seg{ silent(rear_gap), rear_crack, back } ++ rear);
}
fn silent(comptime dur: f32) Seg {
    return .{ .wave = .noise, .dur = dur, .freq = 1000, .vol = 0 };
}
fn click(comptime hz: f32, comptime vol: f32) Seg {
    return .{ .wave = .noise, .dur = 0.006, .freq = hz, .vol = vol, .soft = 0.8, .attack = 0.001 };
}
const brush: Seg = .{ .wave = .noise, .dur = 0.03, .freq = 3000, .vol = 0.042, .soft = 0.3 };
const wolf_paw_grass = paw(with(pad, .{ .vol = 0.185 }), &.{brush});
const wolf_paw_path = paw(with(pad, .{ .vol = 0.22 }), &.{
    click(8500, 0.1),
    silent(0.014),
    click(7600, 0.076),
});
const wolf_paw_sand = paw(with(pad, .{ .vol = 0.11 }), &.{.{
    .wave = .noise,
    .dur = 0.09,
    .freq = 8000,
    .freq_end = 5500,
    .vol = 0.03,
    .soft = 0.35,
}});
// a dog on boards: the pad knocks hollow, the claws tick bright
const wolf_paw_wood = paw(with(pad, .{ .freq = 190, .freq_end = 130, .vol = 0.17 }), &.{
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.005, .freq = 2600, .vol = 0.077, .attack = 0.001 },
    silent(0.02),
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.005, .freq = 2400, .vol = 0.06, .attack = 0.001 },
});
const wolf_paw_wet = paw(with(pad, .{ .vol = 0.08 }), &.{
    .{ .wave = .noise, .dur = 0.04, .freq = 1400, .freq_end = 900, .vol = 0.054, .soft = 0.3 },
});
// the dash's push: claws scuffing off the ground, three quick
const scuff: Seg = .{ .wave = .noise, .dur = 0.025, .freq = 3500, .vol = 0.3, .soft = 0.5 };
const wolf_scrabble: []const Seg = &.{
    click(8000, 0.1),
    scuff,
    silent(0.02),
    with(scuff, .{ .freq = 3100, .vol = 0.22 }),
    silent(0.02),
    with(scuff, .{ .freq = 2800, .vol = 0.15 }),
};
// the roar (the combo's last hit, the charged leap; the user 2026-12-04: deeper, scarier,
// short, explosive, a voice; round 6: "way deeper, a bit more scary, mightier"): a rough
// throat near 55 to 95 hz with a second voice an octave under it (a huge body), breath in
// it, through a dark mouth (formants near 280 and 750 hz, an "uh") with the chest kept
// beside it, bursting in, a fast ragged rattle, the pitch swelling then sinking, the mouth
// closing into breath; 0.6 s
const roar_mouth = [2]f32{ 280, 750 };
const roar_burst: Seg = .{
    .wave = .pulse,
    .duty = 0.2,
    .dur = 0.07,
    .freq = 70,
    .freq_end = 95,
    .vol = 0.08,
    .vol_end = 0.34,
    .detune = -1200,
    .breath = 0.6,
    .formants = roar_mouth,
    .formant_q = 3.5,
    .chest = 0.35,
    .attack = 0.008,
};
const roar_body: Seg = .{
    .wave = .pulse,
    .duty = 0.2,
    .dur = 0.32,
    .freq = 95,
    .freq_end = 74,
    .vol = 0.34,
    .vol_end = 0.28,
    .detune = -1200,
    .vibrato_hz = 13,
    .vibrato = 0.05,
    .breath = 0.45,
    .formants = roar_mouth,
    .formant_q = 3.5,
    .chest = 0.35,
};
const roar_close: Seg = .{
    .wave = .pulse,
    .duty = 0.2,
    .dur = 0.21,
    .freq = 74,
    .freq_end = 52,
    .vol = 0.28,
    .vol_end = 0,
    .detune = -1200,
    .vibrato_hz = 9,
    .vibrato = 0.04,
    .breath = 0.7,
    .formants = .{ 240, 640 },
    .formant_q = 3.5,
    .chest = 0.3,
};
const wolf_roar: []const Seg = &([_]Seg{roar_burst} ++ tremolo(roar_body, 41, 0.42) ++
    tremolo(roar_close, 33, 0.38));

// a growl: a low throat note rattling (a triangle near 100 hz, its loudness pulsing like a
// throat's rattle), rising as it builds; tonal, the crackle stays thunder's and the change's
const growl_build: Seg = .{
    .wave = .triangle,
    .dur = 0.2,
    .freq = 92,
    .freq_end = 112,
    .vol = 0.07,
    .vol_end = 0.21,
    .detune = 35,
    .vibrato_hz = 4,
    .vibrato = 0.02,
    .attack = 0.04,
};
const wolf_growl: []const Seg = &(tremolo(growl_build, 19, 0.6) ++ tremolo(.{
    .wave = .triangle,
    .dur = 0.12,
    .freq = 112,
    .freq_end = 100,
    .vol = 0.21,
    .detune = 35,
}, 19, 0.6));

// claws on stone: a hard tick, a gritty scrape juddering (not the sword's ring)
const wolf_scrape: []const Seg = &([_]Seg{click(10000, 0.17)} ++ tremolo(.{
    .wave = .noise,
    .dur = 0.1,
    .freq = 5000,
    .freq_end = 7000,
    .vol = 0.155,
    .soft = 0.6,
}, 40, 0.6));
// straw or leaves torn by claws: a dry rip in chunks
const wolf_rip: []const Seg = &tremolo(.{
    .wave = .noise,
    .dur = 0.08,
    .freq = 4000,
    .vol = 0.178,
    .vol_end = 0.053,
    .soft = 0.5,
}, 25, 0.8);
// hit: a yelp falling into a snarl
const wolf_yelp: []const Seg = &.{
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.09,
        .freq = 720,
        .freq_end = 420,
        .vol = 0.26,
        .vol_end = 0.16,
        .soft = 0.6,
        .attack = 0.004,
    },
    .{ .wave = .noise, .dur = 0.15, .freq = 500, .vol = 0.2, .soft = 0.3 },
};
// the last heart: a thin whine, wavering
const whine: Seg = .{
    .wave = .pulse,
    .duty = 0.125,
    .dur = 0.22,
    .freq = 640,
    .freq_end = 470,
    .vol = 0.3,
    .vibrato_hz = 9,
    .vibrato = 0.03,
    .soft = 0.45,
    .attack = 0.03,
};
const wolf_whine: []const Seg = &.{whine};
// out of breath: a pant pair, the second lower
const huff: Seg = .{
    .wave = .noise,
    .dur = 0.09,
    .freq = 1600,
    .freq_end = 1200,
    .vol = 0.057,
    .soft = 0.3,
    .attack = 0.015,
};
const wolf_pant: []const Seg = &.{ huff, silent(0.06), with(huff, .{
    .dur = 0.07,
    .freq = 1300,
    .freq_end = 1000,
    .vol = 0.045,
}) };
// at rest: a slow breath in, a longer one out, barely there
const wolf_breath_in: []const Seg = &.{.{
    .wave = .noise,
    .dur = 0.35,
    .freq = 500,
    .freq_end = 800,
    .vol = 0,
    .vol_end = 0.017,
    .soft = 0.18,
}};
const wolf_breath_out: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.45, .freq = 800, .freq_end = 450, .vol = 0.0145, .soft = 0.18 },
};
// the gauge ran dry and the change back is forced: a whimper, the breath out broken
const wolf_torn: []const Seg = &([_]Seg{with(whine, .{
    .dur = 0.18,
    .freq = 600,
    .freq_end = 420,
    .vol = 0.107,
    .vol_end = 0.064,
})} ++ tremolo(.{
    .wave = .noise,
    .dur = 0.35,
    .freq = 1500,
    .freq_end = 500,
    .vol = 0.118,
    .soft = 0.35,
}, 11, 0.6));
// the survey tripod (kb/enemy-concepts.txt, the sight stalker): an old brass instrument on
// steel poles. its feet are pole tips knocking turf, a brass rattle in the head over them;
// the head turns on a geared base (a fine servo zip ending in a detent click); the lock is a
// rangefinder's clean beep (the game pitches it up with the count); the snow is a whine with
// the blink's silence cut into it at the tick it blinks; the burst a dry crack with a falling
// zap and a thump; cooling hisses and ticks as the metal shrinks. seconds at 60 ticks
fn pole(comptime hz: f32, comptime rattle: f32) []const Seg {
    return &.{
        .{
            .wave = .triangle,
            .dur = 0.028,
            .freq = hz,
            .freq_end = hz * 0.62,
            .vol = 0.2,
            .attack = 0.001,
        },
        .{ .wave = .noise, .dur = 0.012, .freq = 3500, .vol = 0.05, .soft = 0.5 },
        .{
            .wave = .pulse,
            .duty = 0.125,
            .dur = 0.018,
            .freq = rattle,
            .vol = 0.035,
            .detune = 30,
        },
    };
}
const tripod_step = pole(230, 1900);
const tripod_step_b = pole(205, 1720);

// its alert: two shutter clicks, a small gyro spin up, a brass glint
const tripod_spot: []const Seg = &(relay(1400, 0.423) ++ [_]Seg{rest(0.03)} ++ relay(1900, 0.465) ++
    [_]Seg{
        .{
            .wave = .triangle,
            .dur = 0.09,
            .freq = 190,
            .freq_end = 225,
            .vol = 0.085,
            .vol_end = 0.211,
            .detune = 1758,
            .soft = 0.5,
            .attack = 0.01,
        },
        .{
            .wave = .triangle,
            .dur = 0.12,
            .freq = 1560,
            .freq_end = 1550,
            .vol = 0.127,
            .detune = 1758,
        },
    });

// three feet set a heartbeat apart, then the plumb bob's tiny ting as it settles
const foot_set: Seg = .{
    .wave = .triangle,
    .dur = 0.022,
    .freq = 170,
    .freq_end = 115,
    .vol = 0.2,
    .attack = 0.001,
};
const foot_gap: Seg = .{ .wave = .triangle, .dur = 0.02, .freq = 115, .vol = 0 };
const tripod_plant: []const Seg = &.{
    foot_set,
    foot_gap,
    with(foot_set, .{ .freq = 185, .vol = 0.17 }),
    foot_gap,
    with(foot_set, .{ .freq = 160, .vol = 0.19 }),
    foot_gap,
    bob_ting,
};
const bob_ting: Seg = .{
    .wave = .triangle,
    .dur = 0.16,
    .freq = 2640,
    .freq_end = 2630,
    .vol = 0.045,
    .detune = 7,
    .vibrato_hz = 6,
    .vibrato = 0.004,
};

// the count's tick: a dry relay tick with a short plate ring (Heard pitches it up with the
// count)
const tripod_tick: []const Seg = &.{
    .{
        .wave = .noise,
        .dur = 0.004,
        .freq = 4200,
        .vol = 0.422,
        .vol_end = 0.211,
        .soft = 0.6,
        .attack = 0.001,
    },
    .{
        .wave = .triangle,
        .dur = 0.03,
        .freq = 1560,
        .freq_end = 1540,
        .vol = 0.299,
        .detune = 1758,
        .attack = 0.001,
    },
};

// from the snow lamp's second tick: rising to the blink, silent through it, rising to the
// burst (robots.tripod_beam: snow 126, blink 136 for 2, the burst at 150)
pub const tripod_whine_rise = 9.0 / 60.0;
pub const tripod_blink = 2.0 / 60.0;
pub const tripod_whine_last = 12.0 / 60.0;
// a transformer hum rising three semitones, cut dead for the blink, a relay clack as it
// takes up again, four more semitones to the burst
const whine_hum: Seg = .{
    .wave = .triangle,
    .dur = tripod_whine_rise,
    .freq = 220,
    .freq_end = 262,
    .vol = 0.111,
    .vol_end = 0.185,
    .detune = 1758,
    .soft = 0.6,
    .attack = 0.01,
};
const tripod_whine: []const Seg = &[_]Seg{
    whine_hum,
    .{ .wave = .triangle, .dur = tripod_blink, .freq = 262, .vol = 0 },
    .{ .wave = .noise, .dur = 0.004, .freq = 6000, .vol = 0.25, .soft = 0.7, .attack = 0.001 },
    with(whine_hum, .{
        .dur = tripod_whine_last - 0.004,
        .freq = 275,
        .freq_end = 345,
        .vol = 0.2,
        .vol_end = 0.3,
        .attack = 0.004,
    }),
};

const tripod_crack: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.008, .freq = 14000, .vol = 0.42, .vol_end = 0.3, .attack = 0.0008 },
    .{
        .wave = .noise,
        .dur = 0.055,
        .freq = 5200,
        .freq_end = 1600,
        .vol = 0.26,
        .vol_end = 0.08,
        .soft = 0.55,
    },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.12,
        .freq = 3200,
        .freq_end = 380,
        .vol = 0.12,
        .detune = 20,
    },
    .{ .wave = .triangle, .dur = 0.11, .freq = 95, .freq_end = 48, .vol = 0.3 },
};

// the lock let go: a latch drops, the hum drains four semitones, a last loose tick
const tripod_lost: []const Seg = &(relay(900, 0.24) ++ [_]Seg{
    .{
        .wave = .triangle,
        .dur = 0.14,
        .freq = 300,
        .freq_end = 238,
        .vol = 0.187,
        .detune = 1758,
        .soft = 0.6,
        .attack = 0.005,
    },
    rest(0.03),
} ++ relay(600, 0.133));

// steam off the head, plate pings as the hot metal shrinks, a low settling thunk
const steam: Seg = .{
    .wave = .noise,
    .dur = 0.12,
    .freq = 6500,
    .freq_end = 4500,
    .vol = 0.07,
    .vol_end = 0.05,
    .soft = 0.35,
};
const tripod_cool: []const Seg = &[_]Seg{
    with(steam, .{ .vol = 0.023, .vol_end = 0.088, .attack = 0.03 }),
    ting(2100, 0.059),
    with(steam, .{ .vol = 0.059, .vol_end = 0.047 }),
    ting(1750, 0.047),
    with(steam, .{ .dur = 0.16, .freq = 4500, .freq_end = 3000, .vol = 0.041 }),
    ting(2450, 0.035),
    .{ .wave = .triangle, .dur = 0.07, .freq = 150, .freq_end = 105, .vol = 0.117, .detune = 1758 },
};
// woken (the user's tension sequence, no music): a breaker clack and a steel thunk, nine gear
// taps speeding into a rev over a swelling hum, the hum holding, a steam vent: ready
const tripod_wake: []const Seg = &(relay(520, 0.578) ++ [_]Seg{
    .{
        .wave = .triangle,
        .dur = 0.07,
        .freq = 130,
        .freq_end = 95,
        .vol = 0.578,
        .detune = 1758,
        .attack = 0.004,
    },
} ++ spool(9, 0.70, 0.78, .{ 112, 142 }, .{ 0.096, 0.289 }, 700, 0.386) ++ [_]Seg{
    .{
        .wave = .triangle,
        .dur = 0.15,
        .freq = 142,
        .freq_end = 150,
        .vol = 0.289,
        .vol_end = 0.386,
        .detune = 1758,
        .soft = 0.6,
        .attack = 0.004,
    },
    .{
        .wave = .noise,
        .dur = 0.2,
        .freq = 6500,
        .freq_end = 4500,
        .vol = 0.193,
        .soft = 0.35,
        .attack = 0.02,
    },
});

// the kick: a ratchet drawing the leg up, then the spiked shoe thrust
fn ratchet(comptime hz: f32) [2]Seg {
    return .{
        .{ .wave = .pulse, .duty = 0.125, .dur = 0.014, .freq = hz, .vol = 0.24, .attack = 0.001 },
        .{ .wave = .pulse, .dur = 0.041, .freq = hz, .vol = 0 },
    };
}
const tripod_cock: []const Seg = &(ratchet(900) ++ ratchet(1010) ++ ratchet(1130) ++ ratchet(1270));
const tripod_stab: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.05, .freq = 8000, .freq_end = 2400, .vol = 0.26, .soft = 0.6 },
    .{ .wave = .triangle, .dur = 0.035, .freq = 1800, .freq_end = 900, .vol = 0.15 },
};

// folding: the poles telescope shut (clicks falling), the head sinks, the lens powers down;
// waking the other way round
fn pole_click(comptime hz: f32) [2]Seg {
    return .{
        .{ .wave = .pulse, .duty = 0.125, .dur = 0.012, .freq = hz, .vol = 0.08, .attack = 0.001 },
        .{ .wave = .pulse, .dur = 0.05, .freq = hz, .vol = 0 },
    };
}
const lens_power: Seg = .{
    .wave = .pulse,
    .duty = 0.125,
    .dur = 0.15,
    .freq = 900,
    .freq_end = 200,
    .vol = 0.045,
    .soft = 0.6,
};
const tripod_fold: []const Seg = &(pole_click(1400) ++ pole_click(1100) ++ pole_click(850) ++
    [_]Seg{
        .{ .wave = .triangle, .dur = 0.08, .freq = 140, .freq_end = 90, .vol = 0.13 },
        lens_power,
    });
const tripod_unfold: []const Seg = &([_]Seg{
    with(lens_power, .{
        .freq = 200,
        .freq_end = 1200,
        .vol = 0.02,
        .vol_end = 0.06,
        .attack = 0.02,
    }),
} ++ pole_click(850) ++ pole_click(1100) ++ pole_click(1400));

// the lens cracks (a glassy split), the instrument whines down
const tripod_death: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.01, .freq = 12500, .vol = 0.18, .attack = 0.0008 },
    .{
        .wave = .triangle,
        .dur = 0.07,
        .freq = 3150,
        .freq_end = 3050,
        .vol = 0.077,
        .detune = 1600,
    },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.6,
        .freq = 2400,
        .freq_end = 150,
        .vol = 0.07,
        .vibrato_hz = 9,
        .vibrato = 0.03,
    },
};

// air through a valve: a pulse that is all breath through two band passes (direction a's
// air, apart from the clocked noise of the servo hiss and the steam)
fn gust(comptime hz: f32, comptime dur: f32, comptime vol: f32, comptime vol_end: f32) Seg {
    return .{
        .wave = .pulse,
        .dur = dur,
        .freq = 100,
        .vol = vol,
        .vol_end = vol_end,
        .breath = 1,
        .formants = .{ hz, hz * 1.6 },
        .formant_q = 2.5,
        .attack = 0.004,
    };
}

// a reed: a triangle with a detuned twin (two reeds beating), breath, a slow wobble, its
// throat on the note and its third harmonic
fn reed(
    comptime hz: f32,
    comptime hz_end: f32,
    comptime dur: f32,
    comptime vol: f32,
    comptime vol_end: f32,
    comptime attack: f32,
) Seg {
    return .{
        .wave = .triangle,
        .dur = dur,
        .freq = hz,
        .freq_end = hz_end,
        .vol = vol,
        .vol_end = vol_end,
        .detune = 9,
        .vibrato_hz = 5,
        .vibrato = 0.008,
        .breath = 0.3,
        .formants = .{ hz_end, hz_end * 3 },
        .formant_q = 8,
        .chest = 0.15,
        .attack = attack,
    };
}

// the herding whistle (the alert, 24 ticks): a valve's chiff, a reed note, a step up four
// semitones, the air dying as the valve shuts
const collie_whistle: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.012, .freq = 5000, .vol = 0.06, .vol_end = 0.1, .soft = 0.5 },
    reed(1150, 1165, 0.15, 0.02, 0.22, 0.012),
    reed(1450, 1440, 0.17, 0.22, 0.16, 0.006),
    gust(2800, 0.068, 0.12, 0),
};

// the nip's tell (its wind up, 18 ticks): haunch air let out, six relay taps shivering harder,
// a pawl latching
fn shiver(comptime hz: f32, comptime vol: f32) [3]Seg {
    return relay(hz, vol) ++ [1]Seg{rest(0.014)};
}
const collie_tell: []const Seg = &([_]Seg{gust(3200, 0.07, 0.08, 0.01)} ++
    shiver(1100, 0.09) ++ shiver(1150, 0.12) ++ shiver(1200, 0.16) ++ shiver(1260, 0.19) ++
    shiver(1320, 0.23) ++ shiver(1380, 0.26) ++ [_]Seg{rest(0.03)} ++ relay(650, 0.35));

// the snap (parry it): a spring tick, steel jaws shutting, a puff of air after
const collie_snap: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.003, .freq = 9500, .vol = 0.45, .attack = 0.0008 },
    .{
        .wave = .triangle,
        .dur = 0.045,
        .freq = 1250,
        .freq_end = 1180,
        .vol = 0.38,
        .vol_end = 0.04,
        .detune = 1758,
        .attack = 0.001,
    },
    .{ .wave = .noise, .dur = 0.03, .freq = 4200, .freq_end = 2200, .vol = 0.14, .soft = 0.4 },
};

// the drive's gather (its wind up, 24 ticks, roll only): steam chuffs coming faster and
// harder, their band up four semitones, a latch
fn chuff(comptime vol: f32, comptime hz: f32) Seg {
    return gust(hz, 0.04, vol, vol * 0.25);
}
const collie_gather: []const Seg = &([_]Seg{
    chuff(0.10, 1800),
    rest(0.06),
    chuff(0.13, 1950),
    rest(0.05),
    chuff(0.16, 2100),
    rest(0.04),
    chuff(0.19, 2250),
    rest(0.03),
    chuff(0.21, 2400),
} ++ relay(750, 0.4));

// the gallop (20 ticks, a pad a drawn frame): steel pads, front and back alternating, the air
fn hoof(comptime hz: f32, comptime vol: f32) [3]Seg {
    return .{
        .{
            .wave = .noise,
            .dur = 0.004,
            .freq = 5000,
            .vol = vol * 0.6,
            .soft = 0.6,
            .attack = 0.001,
        },
        .{
            .wave = .triangle,
            .dur = 0.02,
            .freq = hz,
            .freq_end = hz * 0.7,
            .vol = vol,
            .detune = 1758,
            .attack = 0.001,
        },
        rest(0.026),
    };
}
const collie_gallop: []const Seg = &(hoof(200, 0.28) ++ hoof(155, 0.22) ++ hoof(200, 0.28) ++
    hoof(155, 0.22) ++ hoof(200, 0.28) ++ hoof(155, 0.22) ++ [_]Seg{gust(2400, 0.033, 0.12, 0)});

// the trot: a pad on a steel plate, a soft tick; the second foot lower
fn trot(comptime hz: f32) []const Seg {
    return &.{
        .{ .wave = .noise, .dur = 0.004, .freq = 6500, .vol = 0.17, .soft = 0.7, .attack = 0.001 },
        .{
            .wave = .triangle,
            .dur = 0.024,
            .freq = hz,
            .freq_end = hz * 0.7,
            .vol = 0.23,
            .detune = 1758,
            .attack = 0.001,
        },
    };
}
const collie_trot = trot(220);
const collie_trot_b = trot(196);

// the banger's pressure (the hiss, 60 ticks): n runs of gas, its band a step higher after
// each regulator tick, the ticks coming faster (each gap `r` times the one before, the gaps
// adding to `seconds`), swelling; then a hush, the chamber sealed: the cue to roll
fn pressure(comptime n: usize, comptime seconds: f32, comptime r: f32, comptime tick_hz: f32) [
    3 * n
]Seg {
    var out: [3 * n]Seg = undefined;
    var gap = seconds * (1 - r) / (1 - std.math.pow(f32, r, n));
    for (0..n) |k| {
        const from = @as(f32, @floatFromInt(k)) / n;
        const to = @as(f32, @floatFromInt(k + 1)) / n;
        const band = 1500 * std.math.pow(f32, 2, from);
        out[3 * k] = gust(band, gap, 0.035 + 0.15 * from, 0.035 + 0.15 * to);
        out[3 * k + 1 ..][0..2].* = relay(tick_hz, 0.3);
        gap *= r;
    }
    return out;
}
const banger_hiss: []const Seg = &(pressure(6, 0.854, 0.78, 480) ++ [_]Seg{rest(0.05)});

// the bang: a hard crack, a dry blast above the crackle band, the chamber's whump, the steel
// shell ringing out with its plate partial (not thunder: nothing rolls)
const banger_bang: []const Seg = &.{
    .{ .wave = .noise, .dur = 0.006, .freq = 12000, .vol = 0.5, .vol_end = 0.45, .attack = 0.0008 },
    .{
        .wave = .noise,
        .dur = 0.07,
        .freq = 2800,
        .freq_end = 1100,
        .vol = 0.5,
        .vol_end = 0.14,
        .soft = 0.5,
    },
    .{
        .wave = .triangle,
        .dur = 0.07,
        .freq = 140,
        .freq_end = 75,
        .vol = 0.5,
        .detune = 1758,
        .attack = 0.002,
    },
    .{
        .wave = .triangle,
        .dur = 0.3,
        .freq = 265,
        .freq_end = 258,
        .vol = 0.31,
        .vol_end = 0.11,
        .detune = 1758,
        .vibrato_hz = 6,
        .vibrato = 0.003,
    },
    .{
        .wave = .triangle,
        .dur = 0.2,
        .freq = 258,
        .freq_end = 255,
        .vol = 0.11,
        .detune = 1758,
        .vibrato_hz = 6,
        .vibrato = 0.003,
    },
};

// the vent (40 ticks): a relief valve chattering slower as the pressure drops, its band
// falling, the seat clicking shut
const banger_vent: []const Seg = &(tremolo(gust(3000, 0.2, 0.13, 0.09), 26, 0.7) ++
    tremolo(gust(2400, 0.2, 0.09, 0.055), 17, 0.7) ++
    tremolo(gust(1900, 0.24, 0.055, 0.02), 9, 0.7) ++ relay(420, 0.3));

// its kick: three heavy pawl thunks closing in, air pulled in; the steel shoe's thunk
const banger_kick: []const Seg = &(relay(300, 0.38) ++ [_]Seg{rest(0.06)} ++ relay(300, 0.38) ++
    [_]Seg{rest(0.05)} ++ relay(300, 0.42) ++ [_]Seg{ rest(0.03), gust(2000, 0.07, 0.03, 0.12) });
const banger_stomp: []const Seg = &[_]Seg{
    .{ .wave = .noise, .dur = 0.004, .freq = 7000, .vol = 0.42, .soft = 0.6, .attack = 0.001 },
    .{ .wave = .triangle, .dur = 0.06, .freq = 130, .freq_end = 78, .vol = 0.5, .detune = 1758 },
    ting(930, 0.11),
};

// the death's ring: a pop, overpressure, a deep whump, the shell ringing (its plate partial,
// then two voices beating like a tank), two pings as it cools
const banger_ring: []const Seg = &[_]Seg{
    .{ .wave = .noise, .dur = 0.008, .freq = 9000, .vol = 0.4, .vol_end = 0.3, .attack = 0.001 },
    .{
        .wave = .noise,
        .dur = 0.05,
        .freq = 3500,
        .freq_end = 1200,
        .vol = 0.3,
        .vol_end = 0.1,
        .soft = 0.45,
    },
    .{ .wave = .triangle, .dur = 0.14, .freq = 120, .freq_end = 58, .vol = 0.5, .detune = 1758 },
    .{ .wave = .triangle, .dur = 0.22, .freq = 190, .vol = 0.24, .vol_end = 0.16, .detune = 1758 },
    .{ .wave = .triangle, .dur = 0.4, .freq = 188, .freq_end = 184, .vol = 0.16, .detune = 35 },
    rest(0.02),
    ting(2050, 0.05),
    ting(1720, 0.035),
};
