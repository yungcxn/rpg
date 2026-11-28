# worklog

Newest entry last. Format and rules: `.claude/skills/code-dev/SKILL.md`.

## 2026-11-28 setup: code-dev skill, agent folder, zig 0.17.1

done:
- vendored ponytail core skill (DietrichGebert/ponytail @ebd8654, MIT) as
  `.claude/skills/code-dev`, customized: performance first, less is more, research allowed,
  no comments by default (lower case if needed), 100-col cap, worklog, agent kb/tools
- created `agent/` with worklog, kb, tools; first tool `tools/linecap.zig`
- ported to zig 0.17.1 stable (notes: `kb/zig-0.17.md`); build, check, util tests pass;
  binary ran 4s without validation errors
- fixed bool parsing in `hack.complex_parsetostruct` (never compiled before, now tested)
- wrapped the 9 lines over 100 cols
- no "won't use ai" statement found in repo, history or github description; nothing removed

open:
- [ ] no `zig build test` step yet; util tests run via `zig test src/util/<file>.zig`
- [ ] zls is 0.17.0 while zig is 0.17.1

## 2026-11-28 test suite requirements in code-dev

done:
- skill section `Tests`: code tests stay in-file, bigger tests in `tests/` with reusable
  verifiers, headless deterministic in-game runs, parallel per-area test binaries

open:
- [ ] build the suite: `zig build test` running in-file tests and `tests/`, one artifact per
  area (replaces the open `zig build test` item above)
- [ ] first verifiers, once there is game state to check (sim is not separated from render yet)
- [ ] zls is 0.17.0 while zig is 0.17.1

## 2026-11-28 design rules in code-dev

done:
- skill section `Design`: data oriented, easy to understand, file modularity, engine/game split
  (engine module at `src/engine/root.zig`, no game imports, enforced by zig module paths)

open:
- [ ] move code: renderers/, Renderer.zig, util/ to `src/engine/`; main.zig to `src/game/`;
  engine module in build.zig
- [ ] build the suite: `zig build test` running in-file tests and `tests/`, one artifact per area
- [ ] first verifiers, once there is game state to check
- [ ] zls is 0.17.0 while zig is 0.17.1

## 2026-11-28 decisions, resources, playbooks in code-dev

done:
- skill: user makes all architecture and design decisions via q&a; subagents only for easy
  low work, research or low credit use, background shells anytime; no or minimal deps as a
  lasting design goal; playbooks as sub-skills, external skills may be turned into playbooks
- playbooks live in `agent/playbooks/`; first one: `zig-upgrade.md`
why:
- playbooks in `agent/`, not in the skill: the skill stays a short rule set, agent/ holds what
  grows

open:
- [ ] move code into `src/engine/` and `src/game/`, engine module in build.zig
- [ ] build the suite: `zig build test` running in-file tests and `tests/`, one artifact per area
- [ ] first verifiers, once there is game state to check
- [ ] zls is 0.17.0 while zig is 0.17.1

## 2026-11-28 skill made project neutral

done:
- `code-dev` skill holds only general rules; project rules, layout, zig rules, test specifics
  and gates moved to `agent/README.md`, which the skill reads first at every task
- skill defines the task loop: README, last worklog entry, work, gates, new worklog entry;
  the last entry's `open:` is the full open list
- playbook `zig-upgrade.md` points at the README gates instead of repeating them
- `CLAUDE.md` (2 lines) so the skill and the worklog loop load reliably
why:
- one skill reusable across projects, one place per project for its specifics

open:
- [ ] move code into `src/engine/` and `src/game/`, engine module in build.zig
- [ ] build the suite: `zig build test` running in-file tests and `tests/`, one artifact per area
- [ ] first verifiers, once there is game state to check
- [ ] zls is 0.17.0 while zig is 0.17.1

## 2026-11-28 world drawing, player animation, control socket

done:
- [x] moved code into `src/engine/` and `src/game/`, engine module in build.zig
- [x] `zig build test`: engine, game and build tool tests as parallel artifacts (23 tests)
- renderer: 4 bit palette sheet (`assets/sheet.png` from cuda-rpg, converted at build time by
  `tools/sheet.zig`), map in a gpu image with per cell animation, sprites in a per frame ubo,
  palette in push constants, one pipeline, one draw call; unorm swapchain, 2 frames in flight
- world: comptime 96x64 map, path and sand autotiles, grass variants, pond with animated
  water, cliff and plateau stamps, trees, forest border, sunflowers, princess npc, hud hearts
- player: idle, walk, run (ctrl), roll (space, 9 frames, dust puff), tile collision
- control socket `--ctl`, agent tool `ctl.zig`, playbook `play-test.md`; args parser
  (`engine.args`, `--intscale`)
- fixed: glfw resize callback wrote to a dead stack address; debug messenger never stored
  (leaked, destroy got garbage); frame counter reset every frame
- skill: readability, no doubled/throwaway solutions, research then think past it, `!`
  commit suggestions after green steps; playbook `pixel-art.md` from researched skills
why:
- images and ubo instead of storage buffers: zig 0.17.1 emits no Block for storage buffers
  (`kb/zig-spirv.md`)
- left roll is the mirrored right roll: frames 27-35 of row 39 face right too, unused
- alpha 0/1 blending instead of discard: no clean OpKill from zig

open:
- [ ] resolution redesign asked by the user: fixed internal res (tile cap), scaled to the
  window, high res shading pass; replaces `--intscale` (decision pending)
- [ ] roll frames 27-35 (backward roll?) unused, ask the user what they are
- [ ] first verifiers in `tests/` (sim is separate now: `Game.zig` runs headless)
- [ ] mailbox present mode renders uncapped
- [ ] zls is 0.17.0 while zig is 0.17.1

## 2026-11-28 sub-pixel rendering at native resolution

done:
- [x] resolution redesign: the art fills the window height with 180 art px (11.25 tiles), the
  width follows the aspect up to 21:9, wider windows get side bars; `--intscale` removed
- positions are floats end to end (player, camera, sprites), drawn at native resolution, so
  sprites sit between art pixels; fragment shader samples sharp bilinear (flat art pixels,
  one screen pixel blend at borders, premultiplied alpha)
- map drawn per fragment over one quad (seamless filtering across tiles), sprites as
  instanced quads padded by 1 art px; cell animation shared by both shaders (`anim.zig`)
- `engine.Renderer.fit` replaces scale/view helpers, tested
- fixed: swapchain support details freed twice after a resize (segfault on exit); sync
  objects now recreated with the swapchain (stale signaled semaphore, image count change;
  the likely cause of a fence wait hang seen after a resize)
- kb `zig-spirv.md`: two more backend miscompiles and their workarounds
why:
- no low res offscreen target: it would snap sprites to the art grid, the user wants float
  positions between art pixels
- sharp bilinear instead of nearest: fractional scales otherwise give uneven pixel columns
open:
- [ ] high res shading effects (light, shadows) have a place now: the fragment shader runs at
  native resolution; none built yet
- [ ] `wrap_vkres` logs handled out-of-date results as `error:`
- [x] roll frames: side roll is drawn one way and mirrored (user, 2026-11-28); 27-35 unused
- [ ] first verifiers in `tests/` (sim is separate now: `Game.zig` runs headless)
- [ ] mailbox present mode renders uncapped
- [ ] zls is 0.17.0 while zig is 0.17.1

## 2026-11-28 scenario tests and live showcase

done:
- [x] first verifiers in `tests/`: `verify.zig` (finite, on map, feet never in a solid tile)
  checked every tick by the headless runner and a seeded random walk (5 seeds, 20k ticks)
- scenario files shared by headless tests and live play: `expect` command in the control
  protocol, state line with separate `x=` `y=`, `ctl.zig @file` with exit status
- `src/game/sim.zig` as the headless module (`main.zig` reuses it); collision box query
  `World.first_solid` shared by player resolve and the verifier
- showcase: `tests/scenarios/tour.txt` played live in the floating window, all expects ok,
  same numbers as the headless run
- [x] `wrap_vkres` no longer logs handled out-of-date results as errors
why:
- one scenario format for both runners instead of separate test scripts and demo scripts
open:
- [ ] high res shading effects (light, shadows): the fragment shader runs at native
  resolution; none built yet
- [ ] mailbox present mode renders uncapped
- [ ] zls is 0.17.0 while zig is 0.17.1

## 2026-11-28 vsync, zls check

done:
- [x] present mode fifo (vsync) instead of mailbox: rendering capped to the display refresh,
  7% cpu while running; the fixed 60 tick sim is unaffected
- [x] zls: no 0.17.1 release exists upstream (newest tag 0.17.0), 0.17.0 matches zig 0.17.x
- skill: save point suggestion is one `!` line (commit and push together)
open:
- [ ] high res shading effects (light, shadows): the fragment shader runs at native
  resolution; which effects is the user's call

## 2026-11-28 lighting: day/night, point lights, water shimmer, palette modes

done:
- [x] high res shading (user picked day/night, point lights, water shimmer): ambient from a
  day clock (6 min per day, keys in `lighting.zig`), up to 32 point lights per frame in a
  second ubo (player lantern, sunflower glows), shimmer flag on cells (water) with fine
  glints at screen resolution; the hud stays unlit
- palette modes (user: both, by arg): shaded pixels snap to the nearest palette color by
  default, `--freeblend` lets light blend freely
- `clock <hour>` control command, `hour=` in the state line; scenarios `daynight`, `night`
  (showcase, played live in both modes, all checks ok)
- `mem.FrameUbo` shared by sprites and lights; `spirv/push.zig` single push constant decl
why:
- snap after lighting (not ramps): no extra data, works for any light color
open:
- [ ] gpu cost of lights + snap per pixel not measured (32 light loop, 15 color search)

## 2026-11-28 frame probes: testing the look without screenshots

done:
- `probe` control command: the renderer copies the next frame back (swapchain transfer src)
  and replies with palette share, brightness (whole, center, sides), % changed since the
  last probe and gpu frame time (timestamp queries); `expect` checks probe fields too;
  stats math in `engine/frame_stats.zig`, unit tested
- found by probing and fixed: palette lock was 99.6%, sprite edges blended off the palette
  after the shader; lock mode now uses binary alpha, probes show 100.00%
- `tests/live/look.txt`, `look_freeblend.txt`: lantern (center 2.7x brighter than sides at
  midnight), water animation, palette share per mode, gpu budget; both pass live
- `ctl --launch [--float] [--arg ..]`: one command runs the game, the commands, quits and
  checks exit code and validation log
- [x] gpu cost measured (`kb/perf.md`): 0.1-0.3 ms per frame, under 2% of a 60 hz frame
open:
- [ ] re-measure at a real load (bigger window, many sprites and lights)

## 2026-11-28 load measurement

done:
- [x] re-measured at real load: `stress <sprites> <lights>` control command (render load
  only, kept in the control state), `ctl --launch --size WxH`; table and attribution in
  `kb/perf.md`: 2000 overdrawn sprites + 32 lights at 1440p 6.8 ms (lock), 4000: 13.3 ms;
  debug and release shaders cost the same
- `tests/live/stress.txt`: gpu budget check (2000 + 32 under 4 ms at 1280x720)
why:
- no optimization now: normal scenes stay far below budget; the lever (light and snap in
  one post pass per pixel) is an architecture decision for the user if scenes grow
open:
- [ ] decide whether lighting and palette snap move to a post pass (only if scenes get
  heavy overdraw)

## 2026-11-28 deferred lighting: normals, art grid light, shadows, emissive, ramps

done:
- decisions (user): computed normals with painted overrides, light per art pixel with
  smooth positions, emissive pixels, light shadows, ramp lighting with the proposed table,
  deferred 2-pass renderer for shadows
- scene pass writes albedo (rgba8) and gbuf (rgba16: palette index, normal, height,
  emissive, lit, exact art pixel center); gbuf written via 0/1 alpha blending (no discard)
- light pass per screen pixel: ambient + lights evaluated at the art pixel center, normals
  scale each light (0.35..1.6), stepped shadow rays through the height buffer (12 art px),
  emissive floor, palette lock = ramp steps (`palette.ramps`), freeblend = multiply
- build tool: material texels (normal | height << 5) from tile silhouettes (chebyshev
  distance), `assets/normals.png` overrides (empty to start); normal palette of 17
  directions shared by tool and shader (`spirv/normals.zig`)
- water sparkles per art pixel; sunflowers and water glow in sand, orange, snow
- `fx shadows|normals on|off`, probe `dcenter=`; `tests/live/light_fx.txt` proves both
  effects change and darken the frame, in both modes
- found by tests and fixed: lock albedo blended off the palette outside the map (now crisp),
  ramp loop miscompile, lantern brightened daylight via ramp up (light capped at 1)
- perf: 1440p stress 13.3 -> 3.3 ms (lock), 9.0 -> 5.5 ms (freeblend)
why:
- gbuf through blending: the spir-v backend cannot emit discard
- light capped at 1 before ramps: lights matter against darkness, noon looks like the art
open:
- [ ] taste check by the user: night darkness (ramp thresholds), normal strength, shadow
  length (constants at the top of `spirv/light_fragment.zig`)
- [ ] paint first overrides into `assets/normals.png` where computed normals look wrong
- [x] lighting and the palette snap run once per pixel now (the deferred light pass)
- [x] re-measured at load with the deferred renderer (numbers above, `kb/perf.md`)
