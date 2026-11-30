# audio: alsa through dlopen, chip synth

Source: alsa-lib pcm.h signatures and enum values, this machine (pipewire 1.6.9 with the
alsa plugin), 2026-11-28.

- No alsa dev headers on the machine, only `libasound.so.2`. `std.DynLib` uses real
  `dlopen` when libc is linked (on linux without libc it is zig's own elf loader, which
  cannot load alsa). Calls used: `snd_pcm_open(&pcm, "default", 0 playback, 0)`,
  `snd_pcm_set_params(pcm, 2 s16_le, 3 rw_interleaved, channels, rate, soft_resample 1,
  latency_us)`, `snd_pcm_writei` (blocks per chunk, negative = error),
  `snd_pcm_recover(pcm, err, 1)`, `snd_pcm_close`.
- 32000 hz stereo (the snes rate since 2026-11-30, 22050 before; interleaved left, right),
  256 frame chunks (8 ms), 40 ms latency asked: alsa resamples. `synth.Segment.soft`
  stays defined at 22050 hz (render converts it) so old recipes kept their cutoffs. sounds are rendered mono; the
  mixer pans each voice (balance law: middle full on both sides, a hard side silences the
  other) and echoes the middle back on both sides.
- Check that sound really comes out without ears: record the default sink's monitor while
  a scenario plays, then look at the peaks:
  `parec -d "$(pactl get-default-sink).monitor" --format=s16le --rate=22050 --channels=1 >
  rec.raw` (2026-11-28: peak 11240, sound in 8 of 29 tenths of a second during
  walk/roll/bag/pickup).
- The game logs `audio: on, alsa default, 22050 hz stereo`, or why sound is off.
- Recording check in stereo: `--channels=2` on parec.
