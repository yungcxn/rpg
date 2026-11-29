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
    // summer cicadas, a whole call each (seconds long): min-min by day, the sizzling abura
    // in the afternoon, the falling kana-kana of the higurashi at dawn and dusk
    cicada,
    cicada_abura,
    higurashi,
    // by place: frogs at the pond after dusk, a woodpecker and an owl in the forest
    frog,
    frog_b,
    woodpecker,
    owl,
    // weather: a rain bed (one per second, they overlap to a steady hiss), drips, thunder
    // near and far, a gale bed for windy spells; steps in the wet
    rain,
    rain_b,
    drip,
    thunder,
    thunder_near,
    gale,
    step_wet,
    step_wet_b,
};
pub const Set = std.EnumSet(Sfx);
// per sound volume this tick, `full` = as rendered (far sources are quieter)
pub const Gains = std.enums.EnumArray(Sfx, u8);
pub const full = @import("engine").Audio.full_gain;
// per sound pan this tick: -`side` hard left, 0 middle, `side` hard right
pub const Pans = std.enums.EnumArray(Sfx, i8);
pub const side = @import("engine").Audio.side;
// a world px offset this far to the side pans as far as sounds go (`widest`)
const pan_px = 140.0;
pub const widest = 0.8;

// pan of a source `dx` world px right of the listener
pub fn pan_of(dx: f32) i8 {
    const p = std.math.clamp(dx / pan_px, -1, 1) * widest * side;
    return @intFromFloat(@round(p));
}

test "pan: middle at the listener, sides grow with the offset, capped" {
    try std.testing.expectEqual(@as(i8, 0), pan_of(0));
    try std.testing.expect(pan_of(-40) < 0 and pan_of(40) > 0);
    try std.testing.expectEqual(pan_of(1000), -pan_of(-1000));
    try std.testing.expectEqual(@as(i8, @intFromFloat(@round(widest * side))), pan_of(1000));
}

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
const frog = synth.render(&croak(380));
const frog_b = synth.render(&croak(300));
// a woodpecker drumming: a dozen dry knocks at 18 a second, dying away
const woodpecker = synth.render(&knocks());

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
// an owl: hoo ... hoo-hoo, low and soft
const hoo: Seg = .{
    .wave = .triangle,
    .dur = 0.25,
    .freq = 420,
    .freq_end = 380,
    .vol = 0.1,
    .vol_end = 0.06,
    .vibrato_hz = 5,
    .vibrato = 0.02,
    .soft = 0.5,
    .attack = 0.04,
};
const owl = synth.render(&.{
    hoo,
    .{ .wave = .triangle, .dur = 0.25, .freq = 380, .vol = 0 },
    with(hoo, .{ .dur = 0.12, .freq = 400, .freq_end = 400 }),
    .{ .wave = .triangle, .dur = 0.08, .freq = 400, .vol = 0 },
    with(hoo, .{ .dur = 0.3, .freq_end = 360 }),
});

// a bed: noise fading in, holding, fading out over 1.2 s; played every second the fades
// overlap into a steady sound
fn bed(comptime f: f32, comptime soft: f32, comptime vol: f32) [3]Seg {
    const hold: Seg = .{
        .wave = .noise,
        .dur = 0.8,
        .freq = f,
        .vol = vol,
        .vol_end = vol,
        .soft = soft,
    };
    return .{
        with(hold, .{ .dur = 0.2, .vol = 0, .vol_end = vol }),
        with(hold, .{ .attack = 0 }),
        with(hold, .{ .dur = 0.2, .vol_end = 0, .attack = 0 }),
    };
}
const rain = synth.render(&bed(6000, 0.25, 0.07));
const rain_b = synth.render(&bed(5200, 0.22, 0.07));
// a drop on a leaf close by
const drip = synth.render(&.{
    .{ .wave = .triangle, .dur = 0.03, .freq = 2600, .freq_end = 1800, .vol = 0.06 },
    .{ .wave = .triangle, .dur = 0.02, .freq = 3000, .vol = 0.03 },
});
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
const thunder = synth.render(&tremolo(with(rumble, .{ .vol = 0.16, .soft = 0.07 }), 4, 0.5));
const thunder_near = synth.render(&([_]Seg{
    .{ .wave = .noise, .dur = 0.08, .freq = 3000, .freq_end = 1200, .vol = 0.3, .soft = 0.5 },
} ++ tremolo(rumble, 5, 0.5)));
const gale = synth.render(&bed(600, 0.08, 0.07));
// wet steps squelch: a short splashy hiss over a soft thud
const step_wet = synth.render(&.{
    .{ .wave = .noise, .dur = 0.05, .freq = 1500, .freq_end = 900, .vol = 0.12, .soft = 0.3 },
    .{ .wave = .triangle, .dur = 0.05, .freq = 200, .freq_end = 150, .vol = 0.06, .soft = 0.5 },
});
const step_wet_b = synth.render(&.{
    .{ .wave = .noise, .dur = 0.05, .freq = 1300, .freq_end = 800, .vol = 0.12, .soft = 0.3 },
    .{ .wave = .triangle, .dur = 0.05, .freq = 180, .freq_end = 140, .vol = 0.06, .soft = 0.5 },
});

// a sword swing: a fast bright whoosh rising then falling, a thin metal ring under it
const swing = synth.render(&.{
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
});

// the blade into the straw dummy: a dull thump with a dry straw rustle after
const thwack = synth.render(&.{
    .{ .wave = .triangle, .dur = 0.06, .freq = 180, .freq_end = 90, .vol = 0.4, .detune = 25 },
    .{ .wave = .noise, .dur = 0.12, .freq = 6000, .freq_end = 3000, .vol = 0.12, .soft = 0.4 },
});

// the blade on stone: a bright metal ping ringing out, a gritty scrape under it
const clink = synth.render(&.{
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
});

// a robot spots you: two quick rising chip beeps
const robot_beep = synth.render(&.{
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.05, .freq = 1400, .vol = 0.12, .vol_end = 0.12 },
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.03, .freq = 1400, .vol = 0 },
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.07, .freq = 2100, .vol = 0.12, .vol_end = 0.06 },
});
// the wind up telegraph: a servo whine climbing for the whole wind up (26 ticks)
const robot_whine = synth.render(&.{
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
});
// the lunge: a hard metallic whoosh dropping
const robot_lunge = synth.render(&.{
    .{ .wave = .noise, .dur = 0.12, .freq = 7000, .freq_end = 1500, .vol = 0.18, .soft = 0.5 },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.08, .freq = 500, .freq_end = 200, .vol = 0.06 },
});
// the blade on a robot's shell: a heavy clank with a ringing tail
const clank = synth.render(&.{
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
});
// the greatsword on a robot: a lower, heavier clank with a long ring
const clank_heavy = synth.render(&.{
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
});
// the light saber through a robot shell: a hot sizzle over a falling hum
const sizzle_hit = synth.render(&.{
    .{ .wave = .noise, .dur = 0.1, .freq = 13000, .freq_end = 7000, .vol = 0.14, .soft = 0.6 },
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.12, .freq = 300, .freq_end = 180, .vol = 0.08 },
});
// the greatsword's swing: slower and lower than the rusty sword's, a low body under it
const swing_great = synth.render(&.{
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
});
// the saber's swing: a buzzing hum bending down with a thin sizzle on top
const swing_saber = synth.render(&.{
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
});
// a spell bolt leaving the hand: a falling zap
const bolt = synth.render(&.{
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
});
// a bolt bursting on something: a fizz and a soft pop
const bolt_hit = synth.render(&.{
    .{ .wave = .noise, .dur = 0.08, .freq = 8000, .freq_end = 2000, .vol = 0.14, .soft = 0.6 },
    .{ .wave = .triangle, .dur = 0.06, .freq = 600, .freq_end = 200, .vol = 0.1 },
});
// the nova: a deep whomp with a rushing tail
const nova = synth.render(&.{
    .{ .wave = .triangle, .dur = 0.25, .freq = 160, .freq_end = 50, .vol = 0.35, .detune = 20 },
    .{ .wave = .noise, .dur = 0.3, .freq = 3000, .freq_end = 400, .vol = 0.16, .soft = 0.4 },
});
// a parried lunge: a bright clang ringing out, a fifth above it
const parry = synth.render(&.{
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
});
// a robot coming apart: scrap rattling down after the power down
const scrap = synth.render(&.{
    .{ .wave = .noise, .dur = 0.03, .freq = 5000, .vol = 0.15, .soft = 0.6 },
    .{ .wave = .noise, .dur = 0.04, .freq = 5000, .vol = 0 },
    .{ .wave = .noise, .dur = 0.03, .freq = 4000, .vol = 0.1, .soft = 0.6 },
    .{ .wave = .noise, .dur = 0.05, .freq = 4000, .vol = 0 },
    .{ .wave = .noise, .dur = 0.03, .freq = 3000, .vol = 0.07, .soft = 0.6 },
});
// the wolf's claws through the air: a short tearing swish
const claw = synth.render(&.{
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
});
// claws raking a robot shell: three quick metal scrapes
const rake = synth.render(&.{
    .{ .wave = .noise, .dur = 0.025, .freq = 9000, .vol = 0.16, .soft = 0.7 },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.03, .freq = 1500, .vol = 0.08 },
    .{ .wave = .noise, .dur = 0.025, .freq = 8000, .vol = 0.12, .soft = 0.7 },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.03, .freq = 1350, .vol = 0.06 },
    .{ .wave = .noise, .dur = 0.03, .freq = 7000, .vol = 0.08, .soft = 0.7 },
});
// the howl: a rising cry with a wide wobble, held, falling away
const howl = synth.render(&.{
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
});
// changing into the wolf: a low growl swelling into a snarl
const morph_in = synth.render(&.{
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
});
// back to human: a long breath out falling
const morph_out = synth.render(&.{
    .{
        .wave = .noise,
        .dur = 0.4,
        .freq = 1500,
        .freq_end = 500,
        .vol = 0.12,
        .soft = 0.35,
        .attack = 0.04,
    },
});
// a robot going down: a crackle, a falling power down tone, a pop
const robot_down = synth.render(&.{
    .{ .wave = .noise, .dur = 0.08, .freq = 12000, .freq_end = 5000, .vol = 0.2, .soft = 0.6 },
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.3, .freq = 900, .freq_end = 80, .vol = 0.12 },
    .{ .wave = .noise, .dur = 0.15, .freq = 2000, .freq_end = 300, .vol = 0.2, .soft = 0.25 },
});

// out of stamina: a short soft huff, breath falling
const tired = synth.render(&.{
    .{
        .wave = .noise,
        .dur = 0.12,
        .freq = 1800,
        .freq_end = 700,
        .vol = 0.08,
        .soft = 0.15,
        .attack = 0.02,
    },
});

// a segment cut into pieces whose volume swings between full and `1 - depth` `hz` times a
// second: the buzz of a cicada's tymbals
fn tremolo(comptime s: Seg, comptime hz: f32, comptime depth: f32) [pieces_of(s, hz)]Seg {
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
const cicada = synth.render(&(min ++ min ++ min ++ min ++ min ++ tremolo(.{
    .wave = .pulse,
    .duty = 0.125,
    .dur = 1.1,
    .freq = 3900,
    .freq_end = 3000,
    .vol = 0.06,
    .vibrato_hz = 7,
    .vibrato = 0.03,
    .attack = 0,
}, 35, 0.6)));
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
const cicada_abura = synth.render(&(tremolo(sizzle_in, 25, 0.4) ++
    tremolo(sizzle_hold, 25, 0.4) ++ tremolo(sizzle_out, 25, 0.4)));

// a segment with some fields changed
fn with(comptime s: Seg, comptime changes: anytype) Seg {
    var out = s;
    for (std.meta.fieldNames(@TypeOf(changes))) |name| @field(out, name) = @field(changes, name);
    return out;
}
// higurashi: a run of "kana" notes, each bending down, the run slowing, falling and fading
const higurashi = synth.render(&kana_run());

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
    .swing = &swing,
    .thwack = &thwack,
    .clink = &clink,
    .tired = &tired,
    .robot_beep = &robot_beep,
    .robot_whine = &robot_whine,
    .robot_lunge = &robot_lunge,
    .clank = &clank,
    .clank_heavy = &clank_heavy,
    .sizzle_hit = &sizzle_hit,
    .swing_great = &swing_great,
    .swing_saber = &swing_saber,
    .bolt = &bolt,
    .bolt_hit = &bolt_hit,
    .nova = &nova,
    .parry = &parry,
    .scrap = &scrap,
    .claw = &claw,
    .rake = &rake,
    .howl = &howl,
    .morph_in = &morph_in,
    .morph_out = &morph_out,
    .robot_down = &robot_down,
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
    .cicada = &cicada,
    .cicada_abura = &cicada_abura,
    .higurashi = &higurashi,
    .frog = &frog,
    .frog_b = &frog_b,
    .woodpecker = &woodpecker,
    .owl = &owl,
    .rain = &rain,
    .rain_b = &rain_b,
    .drip = &drip,
    .thunder = &thunder,
    .thunder_near = &thunder_near,
    .gale = &gale,
    .step_wet = &step_wet,
    .step_wet_b = &step_wet_b,
});

test "every sound has samples, all short but calls, thunder and weather beds" {
    for (std.enums.values(Sfx)) |s| {
        const n = samples.get(s).len;
        const long = switch (s) {
            .cicada, .cicada_abura, .higurashi, .thunder, .thunder_near => true,
            .rain, .rain_b, .gale => true,
            else => false,
        };
        const most: usize = if (long) synth.rate * 3 else synth.rate * 11 / 10;
        try std.testing.expect(n > 0 and n < most);
    }
}

test "tremolo keeps the length and swings the volume" {
    const base: Seg = .{ .wave = .pulse, .dur = 0.5, .freq = 4000, .vol = 0.06, .vol_end = 0.06 };
    const t = comptime tremolo(base, 40, 0.5);
    var dur: f32 = 0;
    for (t) |s| dur += s.dur;
    try std.testing.expectApproxEqAbs(base.dur, dur, 0.0001);
    try std.testing.expectEqual(@as(f32, 0.06), t[0].vol);
    try std.testing.expectApproxEqAbs(@as(f32, 0.03), t[0].vol_end, 0.0001);
}

test "the min-min and abura calls never fall silent inside a call" {
    const window = synth.rate / 4;
    for ([_]Sfx{ .cicada, .cicada_abura }) |s| {
        const x = samples.get(s);
        var at: usize = 0;
        while (at + window <= x.len) : (at += window) {
            var peak: u16 = 0;
            for (x[at..][0..window]) |v| peak = @max(peak, @abs(v));
            try std.testing.expect(peak > 300);
        }
    }
}
