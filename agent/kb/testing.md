# testing: what would make the test setup better

Research 2026-12-01 (subagent, web + local std + this machine); the user asked for a
better setup for game, graphics, sound. Checked by hand: the draw_t line, lavapipe with
`VK_EXT_headless_surface`, `std.testing.fuzz`. Everything marked (guess) is unchecked.

## facts found on this machine and in the code

- motion.txt flake: the open.md guess is wrong. `src/game/main.zig:122` sets `draw_t = 1`
  while paused, so no wall time interpolation in scripted runs. Next suspect (guess):
  the probe reads a frame racing frames in flight (per frame slots `vk/util.zig:215`, one
  shared shadow map): a gpu sync hazard. Test: one run with sync validation.
- lavapipe (mesa 26.0.5, llvmpipe) is installed: `/usr/share/vulkan/icd.d/lvp_icd.json`,
  `VK_DRIVER_FILES=<that> vulkaninfo` lists `VK_EXT_headless_surface`: render with no
  window, no gpu, no focus, no new package.
- validation layers 1.4.341: sync validation (`khronos_validation.validate_sync`) and
  gpu-av are there.
- `Mixer.mix(out)` is pure, beds are seeded, the sim marks sounds per tick: the mix can be
  rendered offline into a buffer, no alsa, no desktop monitor.
- zig 0.17.1 fuzzer: `std.testing.fuzz(ctx, fn(ctx, *Smith), .{ .corpus = ... })`
  (`lib/std/testing.zig:1278`); `zig build test` runs only corpus + empty input (free);
  `zig build test --fuzz=200K` is a bounded run. Compile bugs were reported on 0.16:
  try once before relying on it (codeberg.org/ziglang/zig/issues/35303).

## options

game logic
- `record <path>` control command: writes hold / release / step lines (the scenario
  format), so a playtest bug becomes a headless test. S.
- snapshots: `control.state()` lines at scenario checkpoints, a u64 state hash every 60
  ticks, re-bless by env var (tigerbeetle.com/blog/2024-05-14-snapshot-testing-for-the-
  masses; factorio crc desync checks: factorio.com/blog/post/fff-315). S.
- determinism: same seed and scenario twice in one test, compare hashes. S.
- fuzz: Smith driven action sequences into `game.step` + `verify.all`, the control line
  parser, `tools/png.zig`; opt-in, bounded, one core (no stress loads). S-M.
- more invariants in tests/verify.zig (it checks only the player): robots on the map and
  not in solid tiles, hp / mana / wolf time in range, item caps, <= 16 sounds per tick,
  no nan in lights or camera. S.

graphics
- golden images on lavapipe (top pick): `--headless` game arg, the surface from
  `VK_EXT_headless_surface`, scenario `pause tp clock step` then `shot`, exact compare
  against `tests/golden/*.png`, a diff image and counts on mismatch, re-bless by env var;
  one baseline set (lavapipe); `LP_NUM_THREADS=1` or 2 keeps the load low. Exact match
  is chromium skia gold's default; mesa ci compares exact checksums on llvmpipe. M.
  Unchecked: lavapipe frames identical run to run for this renderer (render twice).
- frame capture replay (dolphin fifoci style): serialize the render input (sprites,
  lights, cam, fx) and replay it renderer only, so sim and renderer goldens break apart.
  M, after the goldens.
- sync validation run on motion.txt now; gpu-av opt-in, never with core checks
  (vulkan-validationlayers docs/syncval_usage.md, docs/gpu_validation.md). S.
- shader math on the cpu like sun.zig / wind.zig: the light pass shading, gbuf / normal
  pack round trips. S-M.
- perceptual diff (nvidia flip, bsd-3, c++ or pip): optional dev tool only if exact
  match proves too strict; a zig per pixel tolerance first.

sound (offline render: a scenario feeds `game.sounds` into a Mixer, mix 32000 / tick
rate frames per tick)
- determinism hash of the buffer; a clip counter in `mix_block` (the clamp hides it);
  rms / peak / silent share per 100 ms (loud.zig math) with +-1 db feature goldens. S.
- lufs (bs.1770: k weighting biquads, -70 and -10 gates; tech.ebu.ch/docs/tech/
  tech3341.pdf) per place for bed balance; clicks and pops (first difference outliers
  against a local median deviation, ~10 ms window); goertzel at an sfx's pitch. M.

art
- sheet lint in `zig build test`: every catalog cell in bounds and drawn, palette only,
  binary alpha, normals / elevation the sheet's size, no orphans outside cells. S.
- grade ratchet: store each strip's last accepted `px grade`, fail on a drop. S.
- review only what changed: cell diff of sheet.png against HEAD as a film strip.

organisation
- tiers: `test` (units, scenarios, fuzz corpus, sound features, lint: seconds),
  `test-golden` (lavapipe images + hashes: < 1 min), `live` (real gpu, smoke only),
  `fuzz` / `syncval` opt-in and bounded.
- flakes: a quarantine list that reports without gating, an owner line in open.md; dump
  seed, commit, scenario and frame / buffer on failure.

## built (2026-12-01, "proceed": the agent's recommendation 3, 2, then 1)

- record + traces + determinism: `rpg --record`, sim.Recorder, a replay test; every
  scenario runs twice (trace and mix bit equal) and against tests/golden/<name>.txt.
- offline sound: Game.hear into an engine.Mixer per tick, engine.Meter (rms, peak, silent,
  clipped) in the golden line (+-1 db, +-0.05 silent, clipped exact). No scenario clips;
  the ambience tour mixes at -32.5 db rms, -13.0 db peak.
- headless goldens: Renderer.Config.headless (VK_EXT_headless_surface), `rpg --headless`
  renders only for probes, `golden <name>` (exact; got and diff png in /tmp on failure),
  `ctl --headless` (lavapipe, LP_NUM_THREADS=2, 320x180). Measured: two runs gave equal
  frames; all seven live tests pass headless; validation clean on lavapipe.

## ranked (research's pick)

1. headless golden images on lavapipe. M. Visual regressions probes miss, likely ends the
   motion flake and the live gate's dependence on the real gpu and window (today's hang).
2. offline audio render with feature checks. S then M. Replaces the open loudness item.
3. record command + snapshots + hash traces + determinism test. S.
4. fuzz targets + wider invariants. S-M. Needs a one time check that fuzz compiles.
5. sync validation on motion.txt, then sheet lint and grade ratchet. S each.
