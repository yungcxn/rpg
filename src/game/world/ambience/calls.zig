//! the land's live calls as data: birds by habitat, night callers, forest, trunks, ponds, relics

const EngineDevMeter = @import("engine:dev/Meter.zig");

const engine_audio_makers_call = @import("engine:audio/makers/call.zig");

const engine_audio_synth = @import("engine:audio/synth.zig");

// the skylark, high over the field: a long warble of short varied syllables, runs of it with
// a breath between, a song flight of half a minute or more
pub const lark: engine_audio_makers_call.Call = .{
    .phrases = &.{
        .{ .notes = &.{.{ .hz = 2600, .to = 4300, .ms = 45, .gap = 10, .spread = 40 }} },
        .{ .notes = &.{.{ .hz = 4700, .to = 2900, .ms = 40, .gap = 12, .spread = 40 }} },
        .{ .notes = &.{.{ .hz = 3400, .ms = 130, .gap = 20, .lfo = 43, .fm = 40, .spread = 50 }} },
        .{ .notes = &.{.{ .hz = 3000, .ms = 90, .gap = 15, .lfo = 43, .am = 200, .spread = 40 }} },
        .{
            .notes = &.{
                .{ .hz = 3800, .to = 4500, .ms = 25, .gap = 8, .spread = 30 },
                .{ .hz = 4500, .to = 3600, .ms = 25, .gap = 15, .spread = 30 },
            },
            .times = .{ 1, 3 },
        },
        .{ .notes = &.{.{ .hz = 5600, .to = 4800, .ms = 35, .gap = 25, .spread = 30 }} },
    },
    .draws = .{ 100, 200 },
    .songs = .{ 2, 3 },
    .pause = 900,
    .pitch = 18,
    .tempo = 30,
    .level = 30,
};

// the yellowhammer on the field's edge: a run of quick high notes, then a long one
pub const yellowhammer: engine_audio_makers_call.Call = .{
    .phrases = &.{
        .{
            .notes = &.{.{
                .hz = 5600,
                .to = 5000,
                .ms = 45,
                .gap = 75,
                .spread = 8,
                .jitter = 30,
            }},
            .times = .{ 6, 10 },
        },
        .{ .notes = &.{
            .{ .hz = 5300, .to = 5200, .ms = 170, .gap = 20, .lfo = 30, .fm = 6 },
            .{ .hz = 4300, .to = 4100, .ms = 420, .lfo = 30, .fm = 6, .attack = 10 },
        } },
    },
    .songs = .{ 2, 4 },
    .pause = 7000,
    .pitch = 20,
    .tempo = 25,
    .level = 32,
};

// the meadow pipit's song flight: thin tsips quickening as it climbs, a slowing trill as it
// parachutes down
pub const pipit: engine_audio_makers_call.Call = .{
    .phrases = &.{
        .{
            .notes = &.{.{ .hz = 5600, .to = 6100, .ms = 30, .gap = 150, .jitter = 20 }},
            .times = .{ 3, 5 },
        },
        .{
            .notes = &.{.{ .hz = 5700, .to = 6200, .ms = 28, .gap = 80, .jitter = 20 }},
            .times = .{ 4, 7 },
        },
        .{
            .notes = &.{.{ .hz = 5800, .to = 6300, .ms = 25, .gap = 45, .jitter = 20 }},
            .times = .{ 5, 9 },
        },
        .{ .notes = &.{.{
            .hz = 4800,
            .to = 4200,
            .ms = 1100,
            .attack = 20,
            .lfo = 16,
            .am = 210,
            .square = true,
        }} },
    },
    .songs = .{ 1, 3 },
    .pause = 9000,
    .pitch = 14,
    .tempo = 20,
    .level = 26,
};

// the quail hidden in the field, by day, at dusk and at night: wet-my-lips, said a few times
pub const quail: engine_audio_makers_call.Call = .{
    .phrases = &.{.{
        .notes = &.{
            .{ .hz = 2900, .to = 3300, .ms = 60, .gap = 220, .rasp = 30, .attack = 4 },
            .{ .hz = 3000, .to = 3400, .ms = 50, .gap = 90, .rasp = 30, .attack = 4 },
            .{
                .hz = 3000,
                .to = 3400,
                .ms = 50,
                .gap = 1100,
                .jitter = 40,
                .rasp = 30,
                .attack = 4,
            },
        },
        .times = .{ 2, 6 },
    }},
    .pitch = 10,
    .tempo = 15,
    .level = 26,
};

// the wren in the forest: loud and fast, high notes, a rattling trill, more notes, a trill
pub const wren: engine_audio_makers_call.Call = .{
    .phrases = &.{
        .{
            .notes = &.{.{
                .hz = 6200,
                .to = 5200,
                .ms = 28,
                .gap = 28,
                .spread = 40,
                .jitter = 20,
            }},
            .times = .{ 4, 8 },
        },
        .{ .notes = &.{.{
            .hz = 4600,
            .to = 4900,
            .ms = 700,
            .gap = 40,
            .jitter = 30,
            .lfo = 42,
            .am = 230,
            .fm = 20,
            .square = true,
        }} },
        .{
            .notes = &.{
                .{ .hz = 7000, .to = 5600, .ms = 22, .gap = 20, .spread = 30 },
                .{ .hz = 5200, .to = 6300, .ms = 26, .gap = 26, .spread = 30 },
            },
            .times = .{ 3, 6 },
        },
        .{ .notes = &.{.{
            .hz = 5400,
            .to = 5000,
            .ms = 520,
            .jitter = 30,
            .lfo = 50,
            .am = 235,
            .square = true,
        }} },
    },
    .songs = .{ 2, 4 },
    .pause = 9000,
    .pitch = 16,
    .tempo = 22,
    .level = 36,
};

// the chaffinch: a trill falling in steps, ending in a flourish
pub const chaffinch: engine_audio_makers_call.Call = .{
    .phrases = &.{
        .{ .notes = &.{.{ .hz = 5600, .to = 5000, .ms = 30, .gap = 45 }}, .times = .{ 4, 6 } },
        .{ .notes = &.{.{ .hz = 4600, .to = 4000, .ms = 32, .gap = 50 }}, .times = .{ 3, 5 } },
        .{ .notes = &.{.{ .hz = 3600, .to = 3300, .ms = 40, .gap = 55 }}, .times = .{ 2, 4 } },
        .{ .notes = &.{
            .{ .hz = 3300, .to = 5200, .ms = 70, .gap = 30 },
            .{ .hz = 5400, .to = 2600, .ms = 110 },
        } },
    },
    .songs = .{ 2, 4 },
    .pause = 7000,
    .pitch = 14,
    .tempo = 20,
    .level = 34,
};

// the great tit: tea-cher pairs, one every half second
pub const great_tit: engine_audio_makers_call.Call = .{
    .phrases = &.{.{
        .notes = &.{
            .{ .hz = 4900, .to = 4800, .ms = 100, .gap = 60 },
            .{ .hz = 3900, .to = 3700, .ms = 110, .gap = 230 },
        },
        .times = .{ 3, 7 },
    }},
    .songs = .{ 2, 3 },
    .pause = 6000,
    .pitch = 25,
    .tempo = 20,
    .level = 34,
};

// the blackbird: slow fluted motifs, low and mellow, some ending in a high twitter
pub const blackbird: engine_audio_makers_call.Call = .{
    .phrases = &.{
        .{ .notes = &.{.{
            .hz = 1700,
            .to = 2300,
            .ms = 160,
            .gap = 70,
            .attack = 15,
            .lfo = 6,
            .fm = 8,
        }} },
        .{ .notes = &.{.{ .hz = 2500, .to = 1900, .ms = 220, .gap = 90, .attack = 15 }} },
        .{ .notes = &.{.{ .hz = 2100, .ms = 120, .gap = 40, .attack = 10, .lfo = 14, .am = 120 }} },
        .{ .notes = &.{
            .{ .hz = 1900, .to = 2600, .ms = 90, .gap = 25, .attack = 8 },
            .{ .hz = 2600, .to = 2200, .ms = 140, .gap = 90, .attack = 8 },
        } },
        .{
            .notes = &.{.{ .hz = 5200, .to = 6400, .ms = 25, .gap = 15, .spread = 30 }},
            .times = .{ 3, 6 },
        },
    },
    .draws = .{ 4, 7 },
    .songs = .{ 2, 4 },
    .pause = 5000,
    .pitch = 14,
    .tempo = 20,
    .level = 36,
};

// the wood pigeon: a soft five note verse with a long stressed second note, a few verses
pub const pigeon: engine_audio_makers_call.Call = .{
    .phrases = &.{.{ .notes = &.{
        .{ .hz = 460, .to = 440, .ms = 260, .gap = 110, .attack = 40, .lfo = 5, .fm = 3 },
        .{ .hz = 520, .to = 480, .ms = 480, .gap = 90, .attack = 50, .lfo = 5, .fm = 3 },
        .{ .hz = 460, .to = 440, .ms = 240, .gap = 140, .attack = 40, .lfo = 5, .fm = 3 },
        .{ .hz = 470, .to = 440, .ms = 260, .gap = 110, .attack = 40, .lfo = 5, .fm = 3 },
        .{ .hz = 450, .to = 420, .ms = 300, .gap = 600, .attack = 40, .lfo = 5, .fm = 3 },
    } }},
    .songs = .{ 2, 4 },
    .pitch = 10,
    .tempo = 10,
    .level = 36,
};

const churr: engine_audio_makers_call.Note = .{
    .wave = .pulse,
    .duty = 64,
    .hz = 2600,
    .ms = 70,
    .gap = 35,
    .rasp = 130,
    .lfo = 55,
    .am = 200,
    .square = true,
};

// the reed warbler in the reeds: chattering units, each said two to four times
pub const reed_warbler: engine_audio_makers_call.Call = .{
    .phrases = &.{
        .{ .notes = &.{churr}, .times = .{ 2, 4 } },
        .{
            .notes = &.{
                .{ .hz = 3000, .to = 4600, .ms = 30, .gap = 8 },
                .{ .hz = 4600, .to = 2800, .ms = 40, .gap = 45 },
            },
            .times = .{ 2, 4 },
        },
        .{
            .notes = &.{.{
                .wave = .pulse,
                .duty = 96,
                .hz = 2200,
                .to = 2000,
                .ms = 45,
                .gap = 55,
                .rasp = 100,
            }},
            .times = .{ 2, 4 },
        },
        .{ .notes = &.{.{ .hz = 3900, .to = 3300, .ms = 25, .gap = 30 }}, .times = .{ 2, 4 } },
        .{ .notes = &.{.{ .hz = 5400, .to = 4900, .ms = 20, .gap = 45 }}, .times = .{ 2, 3 } },
        .{
            .notes = &.{.{
                .wave = .pulse,
                .duty = 64,
                .hz = 1500,
                .ms = 90,
                .gap = 50,
                .rasp = 160,
            }},
            .times = .{ 2, 3 },
        },
    },
    .draws = .{ 40, 110 },
    .pitch = 15,
    .tempo = 20,
    .level = 30,
};

// the coot on the pond: a loud kowk, a sharp pitt, a short kt
pub const coot: engine_audio_makers_call.Call = .{
    .phrases = &.{
        .{ .notes = &.{.{
            .wave = .pulse,
            .duty = 80,
            .hz = 900,
            .to = 760,
            .ms = 140,
            .gap = 500,
            .rasp = 70,
            .attack = 6,
            .decay = 120,
        }} },
        .{ .notes = &.{.{
            .hz = 2600,
            .to = 2200,
            .ms = 45,
            .gap = 400,
            .rasp = 40,
            .attack = 2,
            .decay = 30,
        }} },
        .{ .notes = &.{.{
            .wave = .pulse,
            .duty = 70,
            .hz = 1400,
            .to = 1200,
            .ms = 60,
            .gap = 300,
            .rasp = 90,
        }} },
    },
    .draws = .{ 1, 3 },
    .pitch = 12,
    .tempo = 20,
    .level = 40,
};

// the crow, anywhere: two to five hoarse caws near 600 hz, rough at about 50 hz
pub const crow: engine_audio_makers_call.Call = .{
    .phrases = &.{.{
        .notes = &.{.{
            .wave = .pulse,
            .duty = 60,
            .hz = 640,
            .to = 540,
            .ms = 360,
            .gap = 500,
            .jitter = 60,
            .rasp = 80,
            .lfo = 50,
            .am = 70,
            .fm = 10,
            .attack = 15,
            .decay = 280,
        }},
        .times = .{ 2, 5 },
    }},
    .pitch = 14,
    .tempo = 18,
    .level = 40,
};

// the tawny owl: his long hoot, near four seconds of silence, a short hoo, a quavering hoot
pub const owl: engine_audio_makers_call.Call = .{
    .phrases = &.{
        .{
            .notes = &.{.{ .hz = 760, .to = 800, .ms = 720, .attack = 60, .lfo = 3, .fm = 5 }},
            .rest = 3800,
        },
        .{ .notes = &.{.{ .hz = 780, .to = 760, .ms = 90, .gap = 580, .attack = 25 }} },
        .{ .notes = &.{.{
            .hz = 800,
            .to = 740,
            .ms = 1380,
            .attack = 40,
            .decay = 900,
            .lfo = 9,
            .am = 190,
            .fm = 8,
        }} },
    },
    .pitch = 10,
    .tempo = 12,
    .level = 26,
};

// the female's ke-wick (1.2 down to 1, up to 1.4 khz); her mate hoots back
pub const ke_wick: engine_audio_makers_call.Call = .{
    .phrases = &.{.{ .notes = &.{
        .{
            .wave = .pulse,
            .duty = 70,
            .hz = 1250,
            .to = 1050,
            .ms = 120,
            .gap = 20,
            .rasp = 90,
            .attack = 5,
        },
        .{
            .wave = .pulse,
            .duty = 70,
            .hz = 1050,
            .to = 1450,
            .ms = 250,
            .rasp = 110,
            .attack = 6,
            .decay = 220,
        },
    } }},
    .pitch = 10,
    .tempo = 15,
    .level = 26,
    .mate = &owl,
};

// a fox far off: a vixen's hoarse falling scream, or a run of wow barks
pub const fox: engine_audio_makers_call.Call = .{
    .phrases = &.{
        .{ .notes = &.{.{
            .wave = .pulse,
            .duty = 90,
            .hz = 1700,
            .to = 1100,
            .ms = 900,
            .gap = 1500,
            .jitter = 60,
            .rasp = 150,
            .lfo = 9,
            .am = 60,
            .fm = 25,
            .attack = 30,
            .decay = 800,
        }} },
        .{
            .notes = &.{.{
                .wave = .pulse,
                .duty = 80,
                .hz = 900,
                .to = 700,
                .ms = 210,
                .gap = 550,
                .jitter = 50,
                .rasp = 100,
                .attack = 8,
                .decay = 160,
            }},
            .times = .{ 3, 7 },
        },
    },
    .draws = .{ 1, 1 },
    .pitch = 14,
    .tempo = 15,
    .level = 34,
};

// the nightjar over the field: a long churr of ~32 notes a second, its higher slower part
// and lower faster part trading every second or two
pub const nightjar: engine_audio_makers_call.Call = .{
    .phrases = &.{
        .{ .notes = &.{.{
            .hz = 1500,
            .ms = 1200,
            .jitter = 60,
            .lfo = 27,
            .am = 245,
            .square = true,
            .attack = 80,
        }} },
        .{ .notes = &.{.{
            .hz = 1250,
            .ms = 1200,
            .jitter = 60,
            .lfo = 41,
            .am = 245,
            .square = true,
            .attack = 80,
        }} },
    },
    .draws = .{ 6, 20 },
    .pitch = 8,
    .tempo = 15,
    .level = 18,
};

// something walking in the leaf litter off in the dark: crackling steps, one to three a second
pub const steps: engine_audio_makers_call.Call = .{
    .phrases = &.{.{
        .notes = &.{
            .{
                .wave = .noise,
                .hz = 9000,
                .ms = 90,
                .gap = 350,
                .jitter = 90,
                .attack = 4,
                .decay = 30,
                .lfo = 70,
                .am = 200,
                .square = true,
            },
            .{
                .wave = .noise,
                .hz = 6000,
                .ms = 70,
                .gap = 300,
                .jitter = 90,
                .attack = 3,
                .decay = 25,
                .lfo = 90,
                .am = 200,
                .square = true,
            },
        },
        .times = .{ 2, 5 },
    }},
    .tempo = 30,
    .level = 30,
};

// a twig snapping: a sharp crack, sometimes a second one
pub const twig: engine_audio_makers_call.Call = .{
    .phrases = &.{.{ .notes = &.{
        .{
            .wave = .noise,
            .hz = 12000,
            .ms = 7,
            .gap = 18,
            .jitter = 100,
            .attack = 1,
            .decay = 3,
        },
        .{ .wave = .noise, .hz = 9000, .ms = 12, .attack = 1, .decay = 5 },
    } }},
    .level = 70,
};

// a trunk creaking in a gust: the wood slips in quick pulses on its own tone
pub const trunk: engine_audio_makers_call.Call = .{
    .phrases = &.{
        .{
            .notes = &.{.{
                .wave = .pulse,
                .duty = 40,
                .hz = 520,
                .to = 470,
                .ms = 650,
                .gap = 160,
                .spread = 40,
                .jitter = 50,
                .lfo = 24,
                .am = 250,
                .square = true,
                .attack = 80,
            }},
            .times = .{ 1, 2 },
        },
        .{ .notes = &.{.{
            .wave = .pulse,
            .duty = 40,
            .hz = 480,
            .to = 540,
            .ms = 900,
            .spread = 40,
            .jitter = 50,
            .lfo = 40,
            .am = 250,
            .square = true,
            .attack = 100,
        }} },
    },
    .pitch = 30,
    .tempo = 25,
    .level = 28,
};

// bubbles at the shore (minnaert: about 3.3 khz at a 1 mm radius): a sine dying fast, its
// pitch rising as the bubble nears the surface; now and then a little run of them
pub const bubbles: engine_audio_makers_call.Call = .{
    .phrases = &.{.{
        .notes = &.{.{
            .hz = 2200,
            .to = 3000,
            .ms = 45,
            .gap = 140,
            .spread = 150,
            .jitter = 120,
            .attack = 1,
            .decay = 14,
        }},
        .times = .{ 1, 4 },
    }},
    .level = 34,
};

// the min-min cicada in the crowns: a buzz of about 45 pulses a second swelling in, a longer
// one tailing off in pitch; each singer drifts in pitch and pace
pub const cicada: engine_audio_makers_call.Call = .{
    .phrases = &.{
        .{ .notes = &.{.{
            .wave = .pulse,
            .duty = 32,
            .hz = 3300,
            .to = 3900,
            .ms = 900,
            .attack = 160,
            .lfo = 45,
            .am = 190,
            .fm = 6,
        }} },
        .{ .notes = &.{.{
            .wave = .pulse,
            .duty = 32,
            .hz = 3900,
            .to = 3000,
            .ms = 1100,
            .attack = 40,
            .lfo = 35,
            .am = 170,
            .fm = 8,
        }} },
    },

    .pitch = 14,
    .tempo = 20,
    .level = 18,
};

// the abura cicada: a sizzle of noise high in the band, its rattle slow in and out
pub const cicada_abura: engine_audio_makers_call.Call = .{
    .phrases = &.{.{ .notes = &.{.{
        .wave = .noise,
        .hz = 13000,
        .ms = 2000,
        .attack = 250,
        .lfo = 25,
        .am = 110,
    }} }},
    .pitch = 10,
    .tempo = 20,
    .level = 18,
};

// the higurashi at dusk and dawn: ka-na-ka-na, each run lower than the last
pub const higurashi: engine_audio_makers_call.Call = .{
    .phrases = &.{
        .{
            .notes = &.{.{
                .hz = 4200,
                .to = 3600,
                .ms = 85,
                .gap = 55,
                .spread = 10,
                .decay = 90,
            }},
            .times = .{ 3, 4 },
            .rest = 160,
        },
        .{
            .notes = &.{.{
                .hz = 3900,
                .to = 3300,
                .ms = 85,
                .gap = 55,
                .spread = 10,
                .decay = 90,
            }},
            .times = .{ 3, 4 },
            .rest = 160,
        },
        .{
            .notes = &.{.{
                .hz = 3600,
                .to = 3000,
                .ms = 85,
                .gap = 55,
                .spread = 10,
                .decay = 90,
            }},
            .times = .{ 3, 4 },
        },
    },
    .pitch = 14,
    .tempo = 18,
    .level = 17,
};

// a frog at the pond: a rasping croak or two, a throat swelling on a low note
pub const frog: engine_audio_makers_call.Call = .{
    .phrases = &.{.{
        .notes = &.{
            .{
                .wave = .pulse,
                .duty = 64,
                .hz = 380,
                .to = 270,
                .ms = 70,
                .gap = 60,
                .spread = 20,
                .rasp = 40,
                .lfo = 60,
                .am = 120,
                .fm = 20,
            },
            .{
                .wave = .pulse,
                .duty = 64,
                .hz = 340,
                .to = 220,
                .ms = 90,
                .gap = 400,
                .jitter = 60,
                .rasp = 40,
                .lfo = 60,
                .am = 120,
                .fm = 20,
            },
        },
        .times = .{ 1, 3 },
    }},
    .pitch = 25,
    .tempo = 25,
    .level = 26,
};

// a lower frog that trills: a quick run of soft pops
pub const frog_trill: engine_audio_makers_call.Call = .{
    .phrases = &.{.{
        .notes = &.{.{
            .hz = 520,
            .to = 460,
            .ms = 22,
            .gap = 30,
            .spread = 20,
            .jitter = 25,
            .attack = 2,
            .decay = 12,
            .rasp = 30,
        }},
        .times = .{ 6, 16 },
    }},
    .pitch = 30,
    .tempo = 20,
    .level = 26,
};

// a woodpecker drumming: a dozen quick knocks on a hollow trunk, fading as it goes
pub const woodpecker: engine_audio_makers_call.Call = .{
    .phrases = &.{.{
        .notes = &.{
            .{
                .wave = .noise,
                .hz = 3000,
                .ms = 11,
                .gap = 41,
                .jitter = 18,
                .attack = 1,
                .decay = 5,
            },
            .{
                .wave = .noise,
                .hz = 2500,
                .ms = 10,
                .gap = 42,
                .jitter = 18,
                .attack = 1,
                .decay = 5,
                .level = 190,
            },
        },
        .times = .{ 7, 11 },
    }},
    .pitch = 20,
    .tempo = 15,
    .level = 42,
};

// a relic's old metal settling: a tick, then a thin ring dying away, now and then a second
pub const relic_ping: engine_audio_makers_call.Call = .{
    .phrases = &.{.{
        .notes = &.{
            .{ .wave = .noise, .hz = 9000, .ms = 8, .attack = 1, .decay = 4 },
            .{
                .hz = 2350,
                .to = 2300,
                .ms = 160,
                .gap = 350,
                .spread = 25,
                .jitter = 60,
                .attack = 1,
                .decay = 45,
            },
        },
        .times = .{ 1, 2 },
    }},
    .pitch = 30,
    .tempo = 30,
    .level = 13,
};

// a relic's old metal creaking: a buzzing groan sliding down, wobbling as it gives
pub const relic_creak: engine_audio_makers_call.Call = .{
    .phrases = &.{.{
        .notes = &.{.{
            .wave = .pulse,
            .duty = 32,
            .hz = 190,
            .to = 150,
            .ms = 450,
            .gap = 200,
            .spread = 30,
            .jitter = 60,
            .lfo = 9,
            .fm = 13,
            .attack = 60,
            .decay = 500,
        }},
        .times = .{ 1, 2 },
    }},
    .pitch = 35,
    .tempo = 40,
    .level = 16,
};

test "exhaustive: every live call is click free, ends, under clipping, near and far" {
    try @import("engine:dev/exhaustive.zig").optimized_only();
    const std = @import("std");
    const rate = engine_audio_synth.rate;
    const seconds = 90;
    const block = 256;
    const stereo = 2;
    const full_gain = 255;
    const far_values = [_]u8{ 0, 255 };
    const seed_stride = 7919;
    const test_pan = 40;
    const peak_limit_db = -6;

    const dry = try std.testing.allocator.alloc(i32, stereo * seconds * rate);
    defer std.testing.allocator.free(dry);
    const out = try std.testing.allocator.alloc(i16, stereo * seconds * rate);
    defer std.testing.allocator.free(out);
    var send: [block]i32 = undefined;

    const table = &@import("call_ids.zig").table;
    for (0..table.len) |call| for (far_values) |far| for (1..4) |seed| {
        @memset(dry, 0);

        var voice: engine_audio_makers_call.Voice = .{};
        voice.start(table, .{
            .call = @intCast(call),
            .seed = @intCast(seed * seed_stride),
            .gain = full_gain,
            .pan = test_pan,
            .far = far,
        });
        var frame: usize = 0;
        while (voice.on) : (frame += block) {
            try std.testing.expect(frame + block <= seconds * rate);
            voice.add(table, dry[stereo * frame ..][0 .. stereo * block], &send);
        }

        for (out, dry) |*sample, wide| sample.* = @intCast(wide);
        const meter = EngineDevMeter.measure(out[0 .. stereo * frame], rate, stereo);
        try std.testing.expectEqual(@as(u64, 0), meter.clicks);
        try std.testing.expect(meter.peak_db < peak_limit_db);
    };
}
