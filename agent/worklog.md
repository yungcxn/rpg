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

## 2026-11-28 sprite quads lit again, no roll dust, no stress runs

done:
- bug: sprite quads wiped the gbuf coverage under their clear pixels (dst alpha factor zero),
  the light pass skipped them, so at night every sprite sat in a bright unlit rectangle.
  dst alpha is now one minus src alpha (`Pipeline.zig`); `look.txt` checks the princess at
  the right edge stays dark (edge 0.218 fixed, 0.253 with the bug)
- `look_freeblend.txt` night center bound 0.45 -> 0.35: it only passed thanks to the bug
- removed the roll dust: the cell at 3,11 is not a dust cloud (user), the roll leaves nothing
- user: no heavy stress runs, one crashed the system; dropped from the gates
- found: there is no interact key or action yet
open:
- [ ] taste check by the user: night darkness (ramp thresholds), normal strength, shadow
  length (constants at the top of `spirv/light_fragment.zig`)
- [ ] paint first overrides into `assets/normals.png` where computed normals look wrong
- [ ] side roll redraw (user: unrealistic), missing sprites, interact key
- [ ] shaders do little by day (light capped at 1 under a white ambient)
- [ ] a pixel art tool and playbook to make the remaining textures in the user's style

## 2026-11-28 decisions: side roll, day shaders, art tool, interact

done:
- decisions (user): side roll redrawn as a tuck roll like up/down (crouch, ball turning
  along the ground, unroll, recovery; left stays mirrored); day shaders: sun with clock
  driven cast shadows, wind sway, drifting cloud shadows, nicer lantern (no self shadow,
  dithered bands); art: zig grid tool plus a style synth from the user's own tiles, hand
  finished; interact: E (and Enter) acts on what you face, first a princess dialogue box
  with a pixel font
open:
- [ ] taste check by the user: night darkness (ramp thresholds), normal strength, shadow
  length (constants at the top of `spirv/light_fragment.zig`)
- [ ] paint first overrides into `assets/normals.png` where computed normals look wrong
- [ ] art tool `agent/tools/px.zig` (grid io, previews, lint, synth) + playbook update
- [ ] side roll redraw
- [ ] missing sprites: asked the user which
- [ ] day shaders: sun + cast shadows, wind sway, cloud shadows, lantern fix
- [ ] interact key E + princess dialogue + pixel font

## 2026-11-28 px art tool, side roll redrawn

done:
- `agent/tools/px.zig` (`zig build px -- ...`): get/put glyph grids, view previews (tile
  rect or grid file, scaled, repeated), lint (orphans, colors), turn (lossless quarter
  turns, mirror), synth (efros-leung neighborhood synthesis from the user's tiles into `?`
  holes, wraps, seeded). png codec moved to `tools/png.zig` with a new encoder, shared with
  the sheet build tool; get+put round trip is pixel exact
- side roll (cells 18..26, row 39): the user's two crouch frames, a tucked ball in four
  lossless quarter turns (hair synthesized from the back of head tiles, lower right rim
  darkened, hop of 3 px off the shadow), deep crouch, crouch, lowered idle as recovery.
  the old unused second side set at 27..35 is untouched
- playbook pixel-art: the px workflow
why:
- px is built by build.zig, not `zig run`: it shares the png codec and palette module
  instead of a copy
open:
- [ ] taste check by the user: night darkness (ramp thresholds), normal strength, shadow
  length (constants at the top of `spirv/light_fragment.zig`); side roll look
- [ ] paint first overrides into `assets/normals.png` where computed normals look wrong
- [x] art tool `agent/tools/px.zig` + playbook update
- [x] side roll redraw
- [ ] missing sprites: asked the user which
- [ ] day shaders: sun + cast shadows, wind sway, cloud shadows, lantern fix
- [ ] interact key E + princess dialogue + pixel font

## 2026-11-28 day shaders: sun shadows, clouds, wind, lantern

done:
- gbuf g/b: the quad's art grid offset and the pixel's lift (rows above its quad's bottom)
  instead of world x/y; the light pass rebuilds art pixel centers from the screen position
- sun: sky + sun keys over the day (sunlit = the art as painted, shade = one ramp step
  down), sun path east -> south -> west as a shadow vector (long at dawn and dusk, north
  part halved); light pass marches toward the sun one art px of height per step (64) and
  hits pixels of other sprites standing at the ray's height: trees, props, princess and
  player cast real length shadows onto the ground and onto each other. bevel normals dim
  the side away from the sun (min 0.2 of the sun)
- clouds: two octave value noise (integer hash, a sin hash went flat on the gpu), drifting,
  cuts the sun
- wind: `sway` cell/quad bit; rows lean one art px in rolling gusts, more toward the top
  (tall grass, sprouts, flowers in the map; trees, forest, sunflowers as sprites)
- lantern: shadow rays stop 10 px short of a light (no self shadow of its holder), fades out
  while the sun is up (it washed out day shadows), 2x2 ordered dither on ground band edges
- push: ambient and sun as 0xRRGGBB words, shadow vector: 124 of 128 bytes
- tests: `tests/live/day_fx.txt` (sun shadows, clouds, wind change and darken the frame, both
  modes), light_fx and look_freeblend bounds updated with the measured reasons; lighting
  unit tests for keys, sun path (march stays valid), lantern by day
- found by validation: an i32 select feeding a bitcast emitted a mistyped OpStore, rewritten
  (kb/zig-spirv.md), located with a throwaway python spir-v store checker
why:
- lift + grid offset in the existing rgba16 gbuf instead of a third attachment: no new
  image, pipeline or descriptor; precision stays 1/256 art px
open:
- [ ] taste check by the user: night darkness, normal strength, shadow length, side roll,
  cloud cover and size (`cloud_*` in `spirv/light_fragment.zig`), stippled half shade at
  transition hours, wind strength (`gust` in `spirv/scene_fragment.zig`)
- [ ] paint first overrides into `assets/normals.png` where computed normals look wrong
- [ ] missing sprites: asked the user which
- [x] day shaders: sun + cast shadows, wind sway, cloud shadows, lantern fix
- [ ] interact key E + princess dialogue + pixel font
- [ ] a zig spir-v store checker in `agent/tools` if mistyped stores keep coming back
- [ ] plateau cliffs are map cells (lift 0), they cast no sun shadow yet

## 2026-11-28 interact: E talks to the princess

done:
- `interact` action on E and Enter (engine keys `e`, `enter`); a fresh press with the
  princess's feet tile in reach (12 px ahead of the feet) opens her pages, each press turns
  a page, the last closes; the player waits while the box is open
- `dialogue.zig`: pages checked at compile time (30 cols, 3 rows, only font glyphs). the two
  princess pages are placeholders by the agent, the user writes the real text
- art (px tool): 5x7 uppercase font with drop shadow (43 glyphs, row 44), dialogue box
  9-slice and an "E" speech bubble (row 45) shown over the princess while in reach, so the
  key explains itself; the box narrows to fit narrow views
- lantern shadows: rays now stop at the holder's 1x2 tile box around the light (the 10 px
  stop still darkened the ground under the holder's feet)
- state line `talk=<page>|-1`; tests: Game unit test, scene box test (narrow views too),
  `tests/scenarios/talk.txt` (headless and live); light_fx moved next to the princess (her
  shadow is the measured one now), day_fx wind check compares the same paused tick
open:
- [ ] taste check by the user: night darkness, normal strength, shadow length, side roll,
  cloud cover and size, stippled half shade at transition hours, wind strength, font, box
- [ ] princess dialogue text (placeholder now), more people to talk to
- [ ] paint first overrides into `assets/normals.png` where computed normals look wrong
- [ ] missing sprites: asked the user which
- [x] interact key E + princess dialogue + pixel font
- [ ] a zig spir-v store checker in `agent/tools` if mistyped stores keep coming back
- [ ] plateau cliffs are map cells (lift 0), they cast no sun shadow yet

## 2026-11-28 freeblend removed, sun shadows from a shadow map

done:
- decision (user): freeblend goes (ugly); palette ramps are the only lighting. removed the
  `--freeblend` arg, config, flag, the soft bilinear scene sampling and the 1 px quad pad,
  `tests/live/look_freeblend.txt`
- decision (user): off screen casters through an extra pass into a fixed art resolution
  target with a margin (bug: a half visible tree threw only part of its shadow, the march
  only saw on screen pixels)
- built first as a lift "caster map" + march: off screen fixed, but it showed that flat
  camera facing cards throw thin streaks under a low sun. kept the same pass and target,
  changed what it holds: every sprite is thrown onto a ground space shadow map as its
  silhouette turned to face the sun (feet + u * across + h * shadow, affine, so the quad
  corners carry it), max blend keeps the highest caster point per texel; the light pass
  does one lookup (ground point moved by its height along the shadow, shadowed when a
  caster point higher by 1.5 lands there). full width tree shadows, sprites shade their
  side away from the sun, 4x cheaper than the march
- shadow map 740x308 r8 unorm: view 420x180 max (checked at init) + 160 / 64 margin;
  props are kept in the sprite list up to 2x the margin outside the view
- `spirv/sprite.zig`: sheet lookup, wind sway and flip shared by scene and shadow shaders
- tests: day_fx checks an off screen tree's evening shadow at the edge, scene test that
  props beside the view stay listed, bounds updated with measured numbers
open:
- [ ] taste check by the user: night darkness, normal strength, shadow length, side roll,
  cloud cover and size, stippled half shade at transition hours, wind strength, font, box,
  the sun facing shadows (noon shadows are short and mostly behind their casters)
- [ ] princess dialogue text (placeholder now), more people to talk to
- [ ] paint first overrides into `assets/normals.png` where computed normals look wrong
- [ ] missing sprites: asked the user which
- [ ] plateau cliffs are map cells, they throw no sun shadow yet
- [ ] albedo target could go: with palette lock only, the light pass rebuilds colors from
  the gbuf index (one attachment and its bandwidth less)
- [ ] a zig spir-v store checker in `agent/tools` if mistyped stores keep coming back

## 2026-11-28 decisions: grass sprites, inventory, warm lantern, cloak; exe in root

done:
- user: the game binary installs to the repo root (`./rpg`), not zig-out/bin; ctl, the
  play-test playbook and .gitignore follow
- found: "tearing" is no swapchain tearing (fifo/vsync); the map grass sway shifts the top
  half of every tile by 1 px in lock step and wraps it around the tile edge
- decisions (user): tall grass, sprouts and flowers become sprites (clear background, sun
  shadows, y sort with the player, sway per blade from the base); inventory with both
  layers: key items as an EnumSet + held item, consumables in a small fixed SoA slot bag,
  items an enum with a comptime table, world pickups comptime SoA + taken bitset; lantern
  light only while the lantern is held, warm look by a per color warm palette table,
  dithered by lantern strength; player outfit: traveler with a short hooded cloak, satchel
  strap, boots
- user asks: baked ground shadows in sprite art go (dynamic shadows replace them), the text
  box must not clip and look nicer, checkers for tearing, shadow and grass bugs so the user
  adjusts less
open:
- [ ] checkers: temporal flicker probe, baked shadow lint, wind math tests
- [ ] remove baked ground shadows from sprite art
- [ ] grass, sprouts, flowers as swaying sprites with shadows
- [ ] text box: wrap, pages, nicer look
- [ ] items + inventory + lantern pickup + warm lantern light
- [ ] traveler cloak outfit for all player frames
- [ ] taste check by the user (see previous entries), princess text, missing sprites,
  plateau cliff shadows, albedo target removal, spir-v store checker

## 2026-11-28 checkers, no baked shadows, grass sprites, smooth motion, text box

done:
- checkers: probe `flicker=` (% of pixels a b a over three probes at the same world spot,
  camera moves undone, center box with the player left out) and `tests/live/motion.txt`
  (standing in wind, walking, running, evening shadows); px `lint` reports baked ground
  shadows, `unshadow` clears them, a px test keeps the sprite regions free of them;
  `spirv/wind.zig` and `spirv/sun.zig` hold the wind and sun shadow math as pure functions
  with cpu tests (no wrap, base fixed, a lean holds >= 6 ticks, shadows attached at the
  feet, no self shadowing, steady across direction)
- removed 1717 px of baked navy ground shadows from player, princess, sunflower, tree
- self shadow bug: sprites shaded half of themselves (sun facing silhouettes landing on
  their own camera facing pixels). the shadow map texel is now a key (height << 9 | feet
  row), the max blend keeps the highest; receivers skip keys of their own feet row
- grass: tall grass, sprouts, flowers are 1x1 swaying sprites (cut outs at row 46, flat
  normal overrides), placed on free grass tiles; they throw shadows and y sort; the map
  cell sway (top half shift with wrap: the "tearing") is gone; sway per column, wind
  steps every 6 ticks (smooth gusts toggled rows tick by tick near the threshold)
- judder: drawing blends player and camera between the last two ticks (`Game.draw_t`;
  1 while paused so scripted frames show the exact state), test: even steps at 180 hz
- fit: whole number scale (no uneven pixels), view 160..180 rows high, 4:3..21:9 wide,
  bars around; viewport y in the push block (exactly 128 bytes, guarded)
- text box: sentences wrapped at compile time into 30 col, 3 row pages; typing 1 letter
  per 2 ticks, E finishes, next E turns; name plate; blinking next arrow; fixed width box
  checked at compile time against the 4:3 view
- exe in the repo root (`./rpg`)
open:
- [x] checkers: temporal flicker probe, baked shadow lint, wind math tests
- [x] remove baked ground shadows from sprite art
- [x] grass, sprouts, flowers as swaying sprites with shadows
- [x] text box: wrap, pages, nicer look
- [ ] items + inventory + lantern pickup + warm lantern light
- [ ] traveler cloak outfit for all player frames
- [ ] taste check by the user, princess text, missing sprites, plateau cliff shadows,
  albedo target removal, spir-v store checker

## 2026-11-28 items, inventory, lantern, warm light

done:
- `items.zig`: `Item` enum + comptime info table (name, icon, kind, stack, light); the
  inventory: key items in an EnumSet + held item, consumables in an 8 slot SoA bag
  (item, count, len) with stacking, adds are all or nothing (a partial add would let a
  pickup hand out items twice); tests
- world pickups: comptime SoA (`pickup_pos`, `pickup_item`), the sim keeps a `taken`
  bitset; the lantern lies by the spawn, two apples south (apples have no use yet)
- keys: E picks up what lies under or in front of you (before talking), Q cycles the held
  key item (or empty hands), I/Tab opens the bag (the world waits); ctl `give <item> [n]`,
  state `hand=` `bag=`
- art (px): lantern, apple, lantern in hand, slot frame (row 47, flat normals)
- scene: pickups as y sorted sprites, the lantern drawn at the hand per facing (in front
  except facing up), its light only while held and from the hand; hud slot with the held
  item; the bag panel (key items row, stacks with counts)
- warm light: per color warm table (`palette.warm`, 4 bits each in a 16 byte block after
  the lights ubo); warm point lights (lantern, sunflower glows) turn up to half of the lit
  pixels to their warm color by a 4x4 bayer dither, fading with the light's falloff;
  sunflower glows now night only (they stippled orange halos at noon)
- found by validation, fixed: a uniform block array member needs 16 byte alignment; the
  per frame ubo slots must be multiples of minUniformBufferOffsetAlignment (528 byte slots
  lost the device). slots now round up to the device limit (`mem.FrameUbo`)
- incident: after that device loss a stuck screenshot (`import`) held X and every new
  vulkan app hung; killing it fixed it, nothing else was affected. screenshots now run
  under a timeout
- tests: items scenario, light_fx checks the lantern put away darkens the center (-0.285)
open:
- [x] items + inventory + lantern pickup + warm lantern light
- [ ] traveler cloak outfit for all player frames
- [ ] apple use (health), more items
- [ ] taste check by the user, princess text, missing sprites, plateau cliff shadows,
  albedo target removal, spir-v store checker

## 2026-11-28 cloak proposal

done:
- traveler outfit drafted on the four idle poses (front, back, right, left): green hooded
  cloak to the knees with a dark hem, satchel strap, brown boots; parked in sheet rows
  48-49 (cells 0..3, not used in game), preview /tmp/cloak_proposal.png
why:
- an outfit is taste: the user approves the four poses before 56 frames get redrawn
open:
- [ ] cloak: user approval, then walk (24), idle (5) and roll (27) frames; left walk
  frames are drawn separately in the sheet (not mirrored)
- [ ] apple use (health), more items
- [ ] taste check by the user, princess text, missing sprites, plateau cliff shadows,
  albedo target removal, spir-v store checker

## 2026-11-28 user asks: foot shadow bug, grass flat on the ground, sound effects

done:
- user: shadows still glitch at the feet; grass draws over the player, it is meant to lie
  flat on the ground (the player is never behind it), shading to match; sound effects that
  fit the 8/16 bit look, made in code, no audio files
- decision (user): audio out through ALSA loaded at runtime (dlopen libasound.so.2, no
  headers or link dependency, silent if missing), a small mixer thread; sounds are
  synthesized in code (pulse, triangle, noise, envelopes, slides)
open:
- [ ] foot shadow glitch
- [ ] grass as flat ground decals: always behind sprites, receive light like the ground,
  short shadows
- [ ] sound effects: synth, mixer, alsa output, sim events (steps, roll, pickup, talk,
  bag, item switch)
- [ ] cloak: user approval, then all player frames
- [ ] apple use (health), more items
- [ ] taste check by the user, princess text, missing sprites, plateau cliff shadows,
  albedo target removal, spir-v store checker

## 2026-11-28 grass on the ground, foot shading, sound effects

done:
- grass, sprouts, flowers are flat ground sprites (`Size.flat`): drawn before everything
  standing (the player is never behind grass), lit like the ground (lift 0), and they throw
  shadows from 0.15 of their height (`sun.cast_lift`): too low to shade anything standing
- foot bug: the sun facing term used the bevel normal's up/down part; a standing sprite's
  bottom edge points down, so every pair of shoes stepped one ramp darker. only the sideways
  part counts now (`sun.facing`, tested); grass shadows on the feet came from the tall tufts
  (fixed by the flat grass)
- sound: `engine/audio/synth.zig` chip voices (pulse with duty, triangle, nes style 15 bit
  noise; 16 volume steps, 8 bit deep samples, 22050 hz) rendered at comptime;
  `Mixer.zig` 8 voices; `Audio.zig` alsa via dlopen, mixer thread, lock free queue, silent
  without alsa; `game/sfx.zig` steps, roll, pickup arpeggio, talk blips, page, bag
  open/close, item switch; the sim marks sounds per tick (`Game.sounds`, tested), the loop
  plays them. verified by recording the sink monitor (kb/audio.md)
- user: use open sources (gba/snes sprite and sound references) for inspiration: real game
  assets are copyrighted, so only techniques and proportions, nothing copied
open:
- [x] foot shadow glitch
- [x] grass as flat ground decals
- [x] sound effects
- [ ] research: gba/snes sprite conventions and sound design (sfxr style presets), feed the
  pixel-art playbook, a sound playbook, the sfx table and the cloak redraw
- [ ] cloak: user approval, then all player frames
- [ ] apple use (health), more items
- [ ] taste check by the user, princess text, missing sprites, plateau cliff shadows,
  albedo target removal, spir-v store checker

## 2026-11-28 traveler cloak on all player frames

done:
- user approved the cloak poses ("ok"); carried to all 56 frames by a scripted pass over
  the grids: front and back torso rows from the approved poses, shifted by each frame's
  head bob, legs kept from the frame; side views hang the cloak behind (covering the far
  arm) with a 1 px trailing flutter on 2 of 3 frames; the left facing cloak keeps green
  with a navy edge (mirroring had put the lime highlight against the light)
- boots: white blobs of 2+ px become rust (soles in the roll balls too), single white
  pixels stay (eyes)
- rolls: standing and crouch frames wear the cloak; the tucked ball frames do not (the
  cloak would wrap the ball: left as is)
open:
- [x] cloak: user approval, then all player frames
- [ ] cloak on the tucked ball frames of the rolls (wrapped cloak), if the user wants it
- [ ] research: gba/snes sprite conventions and sound design, feed playbooks and sfx
- [ ] apple use (health), more items
- [ ] taste check by the user, princess text, missing sprites, plateau cliff shadows,
  albedo target removal, spir-v store checker

## 2026-11-28 research applied: sound recipes, mixer room, sprite conventions

done:
- research (subagent, techniques only, licenses checked): `kb/sfx-design.md` (sfxr units
  and preset recipes, snes/gba sound numbers, reuse vs study only), new
  `playbooks/sound.md`, gba/snes sprite conventions in `playbooks/pixel-art.md`
- mixer: ~7 khz one pole low pass + 80 ms feedback echo (low pass in the loop), tested
- sfx: sfxr style coin pickup (punch, jump a fourth), two footstep and two text blip
  variants alternating, roll swells then fades; monitor recording: sound in 12 of 29
  tenths, peak 11085
- scenarios collision, daynight, roll, walk_run start paused: they failed when played live
  (free running ticks), headless was fine
open:
- [x] research: gba/snes sprite conventions and sound design, feed playbooks and sfx
- [ ] cloak on the tucked ball frames of the rolls, if the user wants it
- [ ] sound: wavetable voice (32 x 4 bit), 7 bit noise mode, music
- [ ] apple use (health), more items
- [ ] taste check by the user, princess text, missing sprites, plateau cliff shadows,
  albedo target removal, spir-v store checker

## 2026-11-28 decisions: red cape, ambience, health, world elements

done:
- user: cape red; no music ever; semi realistic bird chirps and environment sounds in the
  chip style; more world elements between snes zelda and zelda likes with a genre mixup
- decisions (user): all four groups: classic interactables (signs, chests, liftable pots
  and rocks, cuttable bushes), old world tech ruins (rusty car, vending machine, power
  pole with cables, crashed satellite dish), streetlamps and night life (lamps that light
  at dusk, fireflies, glowing mushrooms), terrain set pieces (ledges, shallow water, a
  bridge, a well, fences, a house front); damage from hazards now (thorn bushes, a broken
  power cable), knockback and blink invulnerability, apples heal
open:
- [ ] red cape
- [ ] ambience: birds by day, crickets at night, wind, water
- [ ] health: hearts, hazards, knockback, blink, apples heal, respawn
- [ ] world batch 1: signs, chests, streetlamps, fireflies, glowing mushrooms, rusty car,
  vending machine, power pole + live cable, thorn bushes
- [ ] world batch 2: lift/toss pots and rocks, cuttable bushes, ledges, shallow water,
  bridge, well, fences, house front, satellite dish
- [ ] cloak on the tucked ball frames of the rolls
- [ ] taste check by the user, princess text, missing sprites, plateau cliff shadows,
  albedo target removal, spir-v store checker

## 2026-11-28 red cape, ambience, health, world batch 1

done:
- cape red (red, pink highlights, wine folds; an orange highlight merged with the skin)
- ambience (`ambience.zig`, deterministic per tick): birds by day (2 calls), crickets at
  night, water near the pond (comptime `near_water` grid), wind when a gust passes the
  player (the same `engine.wind` the grass sways in), a live cable hums nearby; tested
- health: 6 half hearts, hazards (comptime rects) cost half a heart with knockback and 60
  ticks of blink; 0 hearts respawns at the start; E in the bag eats the first food (apple
  1 heart, soda half); hud hearts full/half/empty; state `hp=`; tested
- world batch 1 (art via px grids, rows 50-54 + soda icon): signs (3 texts), a chest of
  apples behind thorns, a vending machine (one soda, then sold out), streetlamps along the
  road that light at night, a power pole with a sparking live cable (hazard, hum), a rusty
  overgrown car, thorn bushes (hazard), glowing mushrooms (flat), fireflies at night
  drifting around 8 spots with small lights. things are a comptime SoA (pos, kind, arg) +
  a `used` bitset; tests for using each kind
- moved off the walking lines after scenario failures: lamps and the machine south of the
  road, the sign at the bend south too
- look.txt night edge bound 0.235 -> 0.255: a streetlamp now lights that edge (0.239)
open:
- [x] red cape
- [x] ambience
- [x] health
- [x] world batch 1
- [ ] world batch 2: lift/toss pots and rocks, cuttable bushes, ledges, shallow water,
  bridge, well, fences, house front, satellite dish
- [ ] cloak on the tucked ball frames of the rolls
- [ ] taste check by the user, princess text, missing sprites, plateau cliff shadows,
  albedo target removal, spir-v store checker

## 2026-11-28 world batch 2: lift and throw, cut, ledges, wading, bridge, well, house

done:
- art (px grids, rows 55-58): pot, rock, bush, leaf and shard bits, ripple (2 frames),
  fence and post, ledge pieces, bridge pieces, a shallow puddle stamp (light water, sand
  showing), a well, a crashed dish (glows at night), a cottage front with warm windows
- collision runs on a grid the game owns (`Game.solid`: the world's plus objects still
  standing; `world.first_solid_in`), so lifting or cutting opens a tile
- objects are a comptime SoA (pos, kind) + a `gone` bitset: E lifts pots and rocks over the
  head (no rolling while carrying), E throws them (arc, 3.2 px/tick), they break on landing
  or on solid tiles with flying bits; every third pot drops an apple; rolling into a bush
  cuts it (leaves, every fourth drops an apple); drops are picked up by walking over them
- ledges (comptime grid): walking south onto one hops 2 tiles down in an arc (no
  collision mid hop), from below they are walls; shallow water (grid from the puddle
  stamp): 0.55 speed, ripples at the feet, splashing steps
- things: the well heals fully (bucket sound), the dish and the cottage door talk; a
  bridge makes a pond row walkable; fences around the cottage garden
- sounds: splash, lift, throw, thud, shatter, rustle, hop, bucket
- dynamic sprites sort by an explicit key (`scene.Dynamic`): the carried object draws in
  front of the head, the hop lifts the sprite without changing its sort place
- tests: lift/throw/shatter and the tile opening, roll cutting, one way ledges, wading
  speed, the well; scenarios: the pond shore check moved a row north (the bridge row is
  walkable now), the random walk verifier allows the ledge tile mid hop
open:
- [x] world batch 2
- [ ] cloak on the tucked ball frames of the rolls
- [ ] taste check by the user, princess text, missing sprites, plateau cliff shadows,
  albedo target removal, spir-v store checker

## 2026-11-28 red cape on the roll balls

done:
- side tuck ball: the cape drawn on the base ball (over the back, below the hair), the four
  quarter turns regenerated from it (lossless), re-shaded per turn (pink on the upper left
  edge, wine on the lower right rim), hop offsets as before, no painted shadow
- up and down rolls: the lower body mass of the ball frames filled as a solid cape (boots
  kept from their old white positions in git, skin and outline kept), wine rim below,
  pink on the upper left; kept on frames 3 4 6 7 10-13; frames 1 2 5 14 15 16 left as they
  were (stray red pixels between the soles, red over an upside down face, red shorts)
open:
- [x] cloak on the tucked ball frames of the rolls (partly: 6 tumble frames without)
- [ ] taste check by the user, princess text, missing sprites, plateau cliff shadows,
  albedo target removal, spir-v store checker

## 2026-11-28 princess line by the user

done:
- the princess says "HEY, HOW ARE YOU?" (user's text, uppercase font); talk scenario and
  the wrap test follow the single page
open:
- [ ] taste check by the user (playing now), sign texts (agent placeholders), missing
  sprites, plateau cliff shadows, albedo target removal, spir-v store checker

## 2026-11-28 user feedback after playing (logged only, no work yet)

done:
- user likes the light and night effects; feedback collected below, nothing changed
open:
- [ ] lights come from the wrong place: a light must shine from its ground position with a
  height (a lantern lights the ground around its base / the carrier's feet, a streetlamp
  lights the ground under its pole, not a pool centered on the glass's screen position).
  likely: `Light` gets a ground point + height, shading uses the 3d distance, the held
  lantern's ground point is the player's feet
- [ ] a weird "fire" sound that makes no sense: find which one reads as fire (suspects: the
  cable buzz crackle, the water lap noise, the wind gust noise) and fix or drop it
- [ ] trees should move better (the per row 1 px lean of the canopy is crude)
- [ ] the lower tree area is cut off at the top graphically (check the tree and forest
  sprites, the sway shifting pixels out of the quad, and the forest band at the map top)
- [ ] houses are far too small (the 3x2 cottage front): scale buildings up
- [ ] the new graphics read as an amateur try: they must be far more advanced and in the
  user's style. research the best generation tools and skills on the web for this job
  (pixel art generation/editing in the user's style), save them as playbooks, then redo
  the batch 1 and 2 art with them
- [ ] sounds: too few different ones and a bit flat. raise the depth (8 bit samples ->
  16 bit, "bits ^2"), more detail and variety per sound
- [ ] the player's shadow is cut off: 2 px below the feet look weird
- [ ] earlier open items: sign texts (agent placeholders), missing sprites, plateau cliff
  shadows, albedo target removal, spir-v store checker, 6 roll frames without the cape

## 2026-11-28 playtest fixes: shadow gap, sounds, ground lights, trees; design kb

done:
- player shadow gap: ground pixels within a row of a caster's feet counted as the caster
  itself (self check) and skipped its shadow; the self check now applies only to standing
  pixels (lift > 0); test
- sound: synth at 16 bit with smooth envelopes, attack, vibrato, duty sweep, a detuned
  second voice and a soft low pass. the "fire": the cable hum carried a noise crackle every
  0.4 s and the water lap was a mid noise burst, both crackled like a campfire; the hum is
  now clean harmonics (a rare short spark crackle stays near the cable), the water soft low
  passed laps. footsteps by surface (grass, path, sand, wooden bridge, water; world
  `surface` grid), four bird calls
- lights stand on the ground: `Light` has a ground point + height (32 bytes); brightness
  falls off with the distance between ground points (pixel feet to light base), normals
  and short shadows aim at the light itself. lantern: the player's feet, 10 px up to the
  flame; streetlamps: the base, 41 px; sunflower glows: the root, 23 px; fireflies 12 px
- trees: the south forest band was cut flat at its top (the dense forest tile); the whole
  south band is now single trees. wind: only the crown bends (trees: lower 40% trunk
  stays), tall sprites lean up to 2 px at the top, shifted rows repeat the edge column (the
  dense forest showed 1 px seams between sprites)
- found by validation: an array member in a uniform struct (std140) and `@max(0, ..)` on
  an i32 var (mistyped store) again; kb/zig-spirv.md updated
- `kb/design.md`: the user's design decisions and the agent's challenges; memory: add to /
  challenge the user's suggestions. `playbooks/art-pipeline.md`: researched options
  (pixellab cloud, local aseprite headless, retro diffusion), the choice is the user's
open:
- [x] lights from the ground position
- [x] the "fire" sound (cable crackle, water bursts)
- [x] trees move better, the south band cut off
- [x] sounds 16 bit, more variety
- [x] the player's shadow gap
- [ ] the user chooses an art pipeline (playbooks/art-pipeline.md): pixellab (cloud,
  privacy ok needed), local aseprite headless, or retro diffusion
- [ ] houses far bigger (~5x4 tiles), then redo batch 1 and 2 art with the chosen pipeline
- [ ] the south forest rows look regular: offset alternate rows
- [ ] user wish: a massive weapon, animation and particle haul with extremely advanced
  detail and sounds, inspired by dark souls, soulslikes and zeldalikes (agent challenges
  in kb/design.md: one weapon end to end first, effect sprites larger than 16x32, the
  soulslike systems each a decision)
- [ ] earlier: sign texts, missing sprites, plateau cliff shadows, albedo target removal,
  spir-v store checker, 6 roll frames without the cape

## 2026-11-28 decision: art pipeline

done:
- decision (user): local aseprite headless pipeline (no cloud): learn ramps, outlines and
  texture patches from the user's tiles, shape specs -> silhouettes + normals -> faces
  shaded from the material ramp by normal (upper left light), the user's texture patches,
  selective outline, stricter lint, contact sheets next to the user's art
open:
- [ ] build the aseprite headless pipeline (playbooks/art-pipeline.md option 2), then the
  bigger houses and the batch 1 and 2 redo with it
