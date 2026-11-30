# sound: make a chip sound effect

Sources: kb/sfx-design.md (sfxr presets, snes/gba habits; techniques only).

1. Add a name to `Sfx` in `src/game/sfx.zig` and its samples to `samples`: a list of
   `synth.Segment`s (pulse with duty 0.125/0.25/0.5, triangle, noise; pitch and volume
   slide linearly per segment, volume moves in 16 steps, samples are 8 bit deep).
2. Start from the recipe table in the kb: punch = a short first segment louder than the
   next; arpeggio = a second segment at a pitch factor (fourth x1.335, fifth x1.5);
   swell = a first segment with rising volume. Keep sounds under 0.5 s, repeats in 2
   variants a few % apart (steps, blips).
3. Mark it in the sim where the event happens (`Game.sounds.insert`), add it to the sounds
   test in `src/game/Game.zig`. Ambient one shots go through `ambience.Heard.add` (pitch
   and gain wander by themselves); a steady sound that should never repeat is a bed
   instead: a `engine.bed.Spec` in `ambience.beds`, its level set per tick in `set_beds`.
4. Hear it: `zig build`, play a scenario that triggers it. Check that sound comes out
   without ears: record the sink monitor during the scenario (kb/audio.md) and look at
   the peaks.
5. The mixer adds a ~7 khz low pass (one shots only) and the room echo (80 ms in the open,
   by place elsewhere: kb/sfx-design.md); mix volumes so 3-4 sounds at once stay below
   clipping (each segment `vol` <= 0.45).
