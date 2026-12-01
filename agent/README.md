# agent

Project rules and index for the coding agent. General rules: `.claude/skills/code-dev/SKILL.md`.
This file adds to them for this project.

## project

- 2d rpg in zig, inspired by early zelda games. Performance and comptime use are core goals.
- Toolchain: zig 0.17.1 stable at `~/.local/share/zig/0.17.1`, std source in its `lib/std`.
- Dependencies: vulkan, glfw, libc. Nothing else.
- Tool language for `agent/tools/`: zig, std only. Exception (the user, 2026-11-30):
  python for blender only, in `agent/blender/` (blender scripts cannot be zig); zig keeps
  everything after the export (raster, palette, outline, sheet).

## layout

- `src/engine/`: reusable systems, module `engine` rooted at `src/engine/root.zig`.
  `Renderer.zig` (api), `renderers/vk/` (vulkan), `renderers/vk/spirv/` (shaders:
  `shadow_*` pass throws every sprite's silhouette (and every terrain block, a plateau
  column swept along the sun) onto the sun's ground shadow map (fixed
  size, view + margin, max blend), deferred `scene_*` pass writes color and surface data,
  `light_*` pass shades once per pixel; `sprite.zig` sheet/wind/flip shared by both sprite
  fragment shaders, `sun.zig` `wind.zig` pure math with cpu tests; `audio/`: `synth.zig`
  chip voices rendered at comptime, `Mixer.zig`, `Audio.zig` alsa via dlopen + thread;
  `layout.zig` cpu/gpu shared data layout, `gbuf.zig`, `normals.zig` normal palette,
  `push.zig`, `anim.zig`, `fetch.zig`), `audio/` also `bed.zig` (live noise beds) and
  `Mixer.zig` (16 voices, pitch, room echo gliding by place), `Ctl.zig` (control socket),
  `args.zig`,
  `frame_stats.zig` (probe math).
- `src/game/`: content and rules, imports the engine only via `@import("engine")`.
  `main.zig` loop, `Game.zig` sim, `Player.zig`, `world.zig` (comptime map, `near`: tiles
  to each place, forest / water / cliff / relic, for sound), `ambience.zig` (beds, room,
  bird songs, place sounds), `art.zig`
  (sheet catalog, glow/shimmer/sway cell flags), `scene.zig` (camera, sprites, lights),
  `lighting.zig` (day clock: sky and sun keys, sun path as a shadow vector, lantern),
  `control.zig` (`fx shadows|normals|sun|clouds|wind|impact on|off`, `give <item> [n]`,
  `weather <kind> [strength] | auto`), `weather.zig` (a spell per day: rain, storm, fog,
  windy; sky, lightning, thunder), `robots.zig` (rogue robots, SoA: patrol, telegraphed
  lunge, stagger, respawn),
  `input.zig` (keys: wasd or arrows, ctrl run, space roll, e or enter interact, q held
  item, i or tab bag, f or j light attack (held: charge), r or k heavy, c or l parry,
  g or h spell, v or n next weapon, t or u werewolf, escape the controls menu (built from
  the bindings at comptime)), `combat.zig` (a comptime move table
  per fighter: rusty, great, saber, wolf; timings, chain / spell / cancel windows, damage, reach, armor;
  spells bolt, bolt, nova in every table; the press buffer, charge thresholds, mana),
  `spells.zig` (bolts in flight, SoA), `dialogue.zig` (sentences wrapped into pages at comptime),
  `items.zig` (item table, inventory: key item bitset + held, consumable bag SoA),
  `sfx.zig` (sound effects as synth data, the sim marks them per tick),
  `palette.zig` (module `palette`, also used by the sheet tool).
- The engine never imports game code; zig rejects relative imports outside a module root.
- `assets/sheet.png`: the sprite sheet, `assets/normals.png`: painted normal and height
  overrides (empty to start), `assets/elevation.png`: terrain elevation (plateaus, from
  `px elevate`). `tools/sheet.zig` turns them into color and material texels (16 bit:
  normal, height, elevation) at build time. `tools/png.zig` is the png codec (sheet tool, px tool). `tools/` also has
  the spirv and c header build helpers. `cdeps/`: c headers.
- `src/game/sim.zig`: the headless part (sim, world, control), module `sim` for `tests/`.
  `Recorder.zig` (`rpg --record <path>`: a session as a scenario file), `golden.zig`
  (frame vs golden image compare and diff, the `golden` command, `rpg --headless --bless`).
  `Game.hear(sink)` hands sounds, beds and room to `engine.Audio` or an `engine.Mixer`;
  `engine.Meter` (`audio/meter.zig`): rms, peak, silent share, clipped, streaming.
- `tests/`: `root.zig` (scenario tests, a recorded session replayed, seeded random walk),
  `runner.zig` (runs a scenario headless with its sound mixed offline; `check`: twice, bit
  equal, against `golden/<name>.txt`: the state every 60 ticks, then rms / peak / silent /
  clipped within slack), `verify.zig` (invariants checked every tick), `scenarios/*.txt`
  (control protocol lines plus `expect`; the same files play live via the ctl tool),
  `live/*.txt` (frame checks with `probe`; `live/golden.txt`: frames against
  `golden/img/*.png`, headless on lavapipe only).
- golden files: `zig build test -Dbless` rewrites `tests/golden/*.txt` (a new scenario
  needs an empty one first); `ctl --launch --headless --arg --bless @tests/live/golden.txt`
  rewrites the images. Look at what changed before committing either.

## zig rules

- Comptime first: move work from runtime to comptime where it pays.
- Data oriented with `std.MultiArrayList` for hot data. File-as-struct where it fits
  (`src/renderers/vk/Base.zig` style).
- Zig analyzes lazily: unused code does not compile until a test references it.
- The local std source is the api truth; grep it before searching the web.

## tests

- Code tests: `test` blocks in the same file.
- `tests/`: integration, game logic scenarios and headless in-game runs with verifiers
  (positions, collisions, inventory and quest rules, map and asset validity, frame output,
  clean vulkan validation log). Simulation stays separate from window and render.
- One test artifact per area so `zig build` runs them in parallel.

## gates

All must pass before a task is done:

- `zig build` and `zig build check`
- `zig fmt --check src tools build.zig agent tests`
- `zig build test` (engine, game, build tools, scenarios: one artifact each), plus
  `zig test agent/tools/<tool>.zig` for touched agent tools
- `zig run -O ReleaseFast agent/tools/linecap.zig -- src tools build.zig agent cdeps tests`
- after render or sim changes: `ctl --launch --headless @tests/live/golden.txt` exits 0
  (`ctl` = `zig run agent/tools/ctl.zig --`; lavapipe, no window, no gpu, light)
- after render changes, all exit 0 on the real gpu (if the gpu is unwell, run them with
  `--headless` instead of `--float` and say so):
  `ctl --launch --float @tests/live/look.txt`,
  `ctl --launch --float @tests/live/light_fx.txt`,
  `ctl --launch --float @tests/live/day_fx.txt`,
  `ctl --launch --float @tests/live/motion.txt` (flicker: jitter, crawl, toggling sway),
  `ctl --launch --float @tests/live/weather.txt`,
  `ctl --launch --float @tests/live/sword.txt`,
  `ctl --launch --float @tests/live/robot.txt`
- never run `tests/live/stress.txt` or big `stress` loads unless the user asks: a heavy
  run crashed the user's system (2026-11-28)

## tools

- linecap: `zig run -O ReleaseFast agent/tools/linecap.zig -- <paths>`
  lists lines over 100 cols (codepoints) in .zig/.zon/.h, exit 1 on hits.
  dirs are walked, .git/.zig-cache/zig-out skipped.

- ctl: `zig run agent/tools/ctl.zig -- <socket> <cmd|@file>...` talks to
  `rpg --ctl <socket>`, one reply line per command, `@file` plays a scenario file, exit 1 on
  any `fail`/`err` reply. `ctl --launch [--float] [--arg <game arg>]... <cmd|@file>...`
  starts the game itself, runs the commands, quits and checks exit code and validation log.
  `--float` runs it in the background (hidden i3 workspace, focus stays with the user),
  `--visible` shows it; `--headless` runs it without a window on lavapipe (320x180, 2
  threads); `shot <path>` saves the last probed frame as ppm (see
  `playbooks/play-test.md`)

- px: `zig build px -- get|put|view|lint|turn|shape|synth|elevate|film|grade|compose|smear|
  blade|pose|rot|outline ...` pixel art on
  `assets/sheet.png`; `elevate` derives plateau elevation into `assets/elevation.png`;
  `shape <spec>` renders shape specs (`agent/art/*.txt`: material, pattern, facing, rect /
  poly / ellipse) shaded from the user's material ramps by normal, with outline and seams
  through glyph grids, previews, orphan lint, style synth from the user's tiles (see
  `playbooks/pixel-art.md`). Built by `build.zig` because it shares `tools/png.zig` and
  the palette; its tests run in `zig build test`. Art framework (`playbooks/animation.md`):
  `film` (frames, onion skin, 2x and 1x on grass), `grade` (`agent/tools/grade.zig`:
  outline, noise, pillow, lumps, solidity, volume drift, stiff frames; limits from the
  user's art, `anim|props|fx` modes, exit 1 below a min score), `compose` (layers as the
  game stacks them), `smear` (slash crescents), `blade` (sword overlays from
  `agent/art/sword_*.txt`: hand, angle, length, smear per frame), `pose` (bvh mocap ->
  stick figure guides in the overlay canvas + blade spec lines, `agent/tools/bvh.zig`,
  data: `kb/mocap.md`), `rot` (rotsprite), `outline`
  (`agent/tools/draw.zig`); film and grade report live in `agent/tools/film.zig`.

- px grow / bladespec: pad the sheet, normals and elevation with clear rows (they stay one
  size); a blade spec from a shot's hand marks (agent/art/blades/, the attack arcs).
- px raster / rasterize / free: sprite frames from blender exports (`agent/tools/
  raster.zig`), many shots into the sheet from a spec, free sheet space; blender side:
  `agent/blender/export.py` + a character module (`player.py`); see `playbooks/3d-pixel.md`.
- loud: `zig build loud -- <file.raw> <rate> <channels> [secs]` rms, peak, silent share
  and clipped samples of a raw s16le recording (`engine.Meter`; kb/audio.md). The game's
  own mix is measured headless in every scenario test instead (no recording needed).

Test a tool: `zig test agent/tools/<tool>.zig`

## status

- `open.md`: what is still open (read at task start, edit in place).
- `worklog.md`: append only history; `worklog-archive/` older months.

## kb

- `kb/zig-0.17.md`: migration notes from 0.17-dev (31f157d8) to 0.17.1, 0.17 api shapes
- `kb/zig-spirv.md`: what the 0.17.1 spir-v backend supports for shaders, and workarounds
- `kb/perf.md`: measured frame costs
- `kb/audio.md`: alsa through dlopen, how to check sound comes out (monitor recording)
- `kb/sfx-design.md`: sfxr units and preset recipes, snes/gba sound numbers, licenses
- `kb/design.md`: game design decisions by the user, the agent's challenges
- `kb/art-plan.md`: the art overhaul plan (blender 3d -> pixel), what waits on the user
- `kb/directions.md`: creative directions the agent proposed (A last summer, B the levy, C the signal)
- `kb/pixel-craft.md`: researched swing, enemy, particle, building and line rules (sources)
- `kb/art-grading.md`: what `px grade` measures and the user's numbers
- `kb/mocap.md`: mocap sources and licenses, bvh notes, how the pose guides project
- `kb/testing.md`: research for a better test setup (goldens on lavapipe, offline audio,
  snapshots, fuzz), ranked; the user picks
- `kb/3d-pixel.md`: dead cells' 3d pipeline (source), what held up here and what is weak

## playbooks

- `playbooks/zig-upgrade.md`: move the project to another zig version
- `playbooks/play-test.md`: run the game visibly, drive it over the control socket
- `playbooks/pixel-art.md`: extend the sprite sheet in style, verify new art
- `playbooks/sound.md`: make a chip sound effect
- `playbooks/art-pipeline.md`: options to make props and buildings in the user's style
- `playbooks/animation.md`: brief, silhouettes, draw, check (film, grade, rubric, critic)
- `playbooks/3d-pixel.md`: characters from blender: model module, export, raster, sheet
