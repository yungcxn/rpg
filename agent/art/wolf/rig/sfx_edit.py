p='/home/can/Documents/rpg/src/game/sfx.zig'
s=open(p).read()
def rep(a,b):
    global s
    assert a in s, a[:60]; s=s.replace(a,b,1)
rep('''    scrap,
''','''    scrap,
    claw,
    rake,
    howl,
    morph_in,
    morph_out,
''')
rep('''// a robot going down: a crackle, a falling power down tone, a pop''','''// the wolf's claws through the air: a short tearing swish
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
// a robot going down: a crackle, a falling power down tone, a pop''')
rep('''    .scrap = &scrap,
''','''    .scrap = &scrap,
    .claw = &claw,
    .rake = &rake,
    .howl = &howl,
    .morph_in = &morph_in,
    .morph_out = &morph_out,
''')
open(p,'w').write(s)
print('sfx ok')
