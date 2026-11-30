# sound effect design: sfxr units, snes and gba numbers

Researched 2026-11-28 (subagent, sources below). Techniques only, no assets copied. Tags:
[src] from the source, [calc] converted from its formulas, [est] convention.

## sfxr parameters in real units (jsfxr sfxr.js, unlicense; sfxr mit)

- frequency hz = 3528 * (p^2 + 0.001) [calc]; envelope stage ms = p^2 * 2268 at 44.1 khz.
- punch: volume starts at 1 + 2 * punch, falls to 1 over the sustain.
- slide: period *= (1 - r^3 * 0.01) per sample, ~636 * r^3 octaves per second.
- arpeggio: one jump after (1 - speed)^2 * 20000 + 32 samples, factor 1 / (1 - mod^2 * 0.9)
  (mod 0.45 -> x1.22, a fourth is x1.335).
- square duty = 0.5 - p * 0.5; duty sweep 0.00005 * ramp per sample.
- filters: resonant low pass + one pole high pass (hpf 0.1 ~ dc blocker, 0.3 ~ 500 hz).

## recipes (at our 22050 hz)

| sfx | wave | pitch | time | extra |
|---|---|---|---|---|
| coin/pickup | pulse 25% | ~1050 hz, jump x1.33 after ~60 ms | 300 ms | punch 1.5x |
| blip/select | pulse | 145-1270 hz | 20-90 ms | |
| jump | pulse 50->20% | 320-1270 hz rising ~1 octave / 200 ms | 50-500 ms | |
| hit | noise or pulse | falls to ~35 hz within 50-100 ms | 25-200 ms | |
| power up | pulse | rising stairs every 20-160 ms | up to 900 ms | vibrato <= 25 hz |
| footstep [est] | 15 bit noise | low clock dirt, higher stone | 20-40 ms | 2 variants +-8% |
| whoosh/roll [est] | noise | clock up then down | 150-250 ms | swell 40%, then fade |
| text blip [est] | pulse 12.5/25% | base +-2 semitones | 20-40 ms | every 2nd-3rd letter |
| menu open/close [est] | pulse | a fifth up / down | 30 + 60 ms | |

## cicadas (own design, 2026-11-29; anime summer palette)

- min-min: 5 rising "min" (pulse 12.5%, 3300->3900 hz, 0.2 s, tremolo 45 hz depth 0.7) over
  a faint hum, then a falling "meee" (3900->3000 hz, 1.1 s, tremolo 35 hz).
- abura: high clock noise (13 khz, soft 0.5) swelling, holding, fading, tremolo 25 hz.
- higurashi: 12 "kana" notes (pulse 25%, 4700->4300 hz each, 70 hz tremolo), the run falling
  60 hz per note, slowing and fading. dawn and dusk.
- tremolo = a segment cut into half period pieces whose volume ramps full <-> 1 - depth
  (`sfx.tremolo`): the tymbal buzz without a new synth feature.
- choruses (`ambience.cicada`): a 30 s window holds one by 45% chance, 2-5 calls 160 ticks
  apart, the rest quiet: waves, not a drone.

## creatures by place (own design, 2026-11-29)

- frog: two raspy croaks (pulse 25%, 380 hz bending to 0.7x, vibrato 60 hz depth 0.15 = the
  rasp), a lower variant at 300 hz; pond, 18:30 to 5.
- woodpecker: 12 noise knocks (12 ms at 3 khz, soft 0.6) 55 ms apart, dying to 30%.
- owl: triangle hoo (420->380 hz, soft attack 40 ms) ... hoo-hoo.
- distance: gain = (1 - d / reach)^2 per sound (`ambience.falloff`), mixed per voice
  (`Mixer.gain`); water 6 tiles, cable 96 px, woodpecker 9, owl 14 tiles from the forest.

## snes (s-dsp, snes.nesdev wiki cc0) and gba (gbatek)

- snes: 8 voices, 32 khz, gaussian interpolation (soft highs), echo in 16 ms steps up to
  240 ms with an 8 tap fir and feedback; adsr attack 4.1 s..instant, decay 1.2 s..37 ms.
- gba psg: 2 squares (12.5/25/50/75% duty, ch1 sweep), a 32 x 4 bit wave channel, noise
  with 15 or 7 bit lfsr (7 bit: metallic); envelope 15 levels, 15.6-109 ms per step.
  directsound: 8 bit pcm, 32768 hz cleanest.
- cheap 16 bit feel here: one pole low pass ~7 khz, one feedback echo 48-112 ms (fb
  0.3-0.5, wet 0.25-0.4, low pass in the loop) - in `engine/audio/Mixer.zig` (80 ms, 0.35,
  0.3 in the open; the room glides by place since 2026-11-30, see below). Not done yet: a 32 x 4 bit wavetable voice, 7 bit noise mode.

## licenses

- may reuse: sfxr (mit), jsfxr (unlicense), bfxr (apache-2.0), bfxr2 (mit), jfxr
  (bsd-3), kenney assets (cc0), lpc base assets (cc-by-sa 3.0 / gpl 3, per asset page).
- study only: slynyrd, derek yu, saint11 tutorials; gbatek; chiptone; every retail
  snes/gba game.

Sources: raw.githubusercontent.com/chr15m/jsfxr/master/sfxr.js, drpetter.se/project_sfxr,
github.com/ttencate/jfxr, problemkaputt.de/gbatek.htm, snes.nesdev.org/wiki/S-DSP_registers,
snes.nesdev.org/wiki/DSP_envelopes, kenney.nl/support.

## combat (own design, 2026-11-29)

- heavy clank: noise 40 ms 4 khz then pulse 25% 520->480 hz 0.24 s, detune 40 cents (the
  rusty clank an octave lower and longer); sizzle hit: noise 13->7 khz 0.1 s over a pulse
  300->180 hz.
- swings: great = the rusty whoosh slower (1.5->5->1.2 khz noise) over a triangle
  400->300 hz; saber = pulse 50% 230->170 hz, detune 30, vibrato 35 hz 3 % (the hum) plus
  a 60 ms 9 khz noise sizzle.
- bolt zap pulse 12.5% 1800->600 hz 0.12 s; bolt pop noise 8->2 khz + triangle
  600->200 hz; nova triangle 160->50 hz 0.25 s + noise 3 khz->400 hz 0.3 s.
- parry clang: a 15 ms 12 khz tick, pulse 12.5% 1600 hz ringing 0.35 s with a slight
  vibrato, pulse 25% 2400 hz (a fifth over) under it; scrap: 3 noise ticks falling in
  pitch and volume with gaps.

## beds, rooms, songs (own design, 2026-11-30)

- beds (`engine/audio/bed.zig`): white noise per side (width = own vs shared noise), a
  zero delay state variable filter (simper; band output times 1/q = unity peak, stable up
  to 0.45 rate), a slow random swell (linear to a new random point every ~1/swell_hz s),
  the filter sweeping with the swell, a cosine flutter out of step per side (cricket chorus
  = 4.6 khz q 14 flutter 24 hz). gain and pan glide (0.5 s), cost: one filter per side per
  bed per sample, skipped while silent. rms of a band bed ~ 0.577 * sqrt(bandwidth /
  nyquist) * level.
- recipes and levels: `ambience.beds`; air swells with |wind.gust| (the grass's wind), the
  gale merged into it; rain one bed (the 1 s overlapping one shots retired).
- rooms: open 80 ms fb 0.35 wet 0.3; forest 45 ms damped 0.75; cliff slap 150 ms; relics
  190 ms fb 0.5 damp 0.25; blended by closeness, the delay glides 4 samples a block (no
  clicks, a slight bend on the echo).
- bird songs: two singers on 150 / 230 tick slots, a slot holds a song by chance (dawn 80%,
  day 45%, evening 60%): whistles up/down by hash bits, tee-chu pairs, trills, coos; a bird
  keeps its own pitch (+-14/256) per song, every syllable wanders +-6/256 more.
- every ambient one shot: pitch +-6/256 and gain -0..25% by tick hash (deterministic), the
  cable hum exempt.
