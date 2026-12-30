agent: project facts and index. How every session works: rules.txt (read it first).

project:
- 2d top down action rpg in zig (snes zelda base, souls-like combat, old world tech ruins
  in a pastoral land). Performance and comptime are core goals. Design: kb/hard-rules.txt,
  kb/design/.
- zig 0.17.1 at ~/.local/share/zig/0.17.1, its lib/std is the api truth (kb/zig-0.17.txt).
  An upgrade: the user picks stable or master (ziglang.org/download/index.json); install to
  ~/.local/share/zig/<version>/, the PATH line in ~/.bashrc with the user's ok, zls to match;
  fix errors a batch at a time against the new std source, leave deprecated aliases, run every
  test (analysis is lazy) and the gates; findings to kb/zig-<version>.txt.
- dependencies: vulkan, glfw, libc; libX11 (glfw's own) linked for the hidden window check
  (the user 2026-12-18). Nothing else.
- tool language for agent/tool: zig std only. Exceptions (the user): python for blender
  only (agent/workfiles/blender/); lean 4 core for proofs (proofs/).
- agent docs are plain .txt: no headings, bold, tables or backticks, 100 cols (textlint
  checks). Only what costs time to find again; no history (that is the log).
- the code is the first source of truth (permanent): what the code can
  say (structure, names, numbers, mechanics) it says, made clear by its names and layout;
  agent/ docs hold only what code cannot (decisions and verdicts, hard rules, measurements,
  procedures, plans), concise. A doc line restating code is cut, or the code is fixed so
  it explains itself.

layout (the code says the rest; each .zig opens with one //! line, textlint checks):
- src/engine/: the reusable base for any 2d top down game (kb/design/code.txt engine), a module per
  file, engine:<path> (tool/engine.zig, kb/design/dev.txt engine here): Platform.zig (the glfw
  window, keys, pad, clock), the vulkan Renderer (Renderer/), shader/ (the gpu code and its layout;
  hash.zig and dither.zig the u32 hashes and the 4x4 bayer cpu and gpu share), perf.zig and
  frame_stats.zig (the clock and frame numbers it ships), draw.zig and input.zig (what the game
  hands it, what the platform reports), cull.zig and Sorted.zig (the frame's y sorted sprites),
  pace.zig (real seconds into fixed ticks, the frame time), daylight.zig, vecmath.zig, trig.zig,
  ease.zig, Bresenham.zig and Rng.zig, fixed.zig (the sim's subpixel units), particle.zig (the
  pool's motion over a game's kinds), text.zig (pen, fit and wrap over a game's font), sheet/
  (cells, strips, three slice runs), tile/ (grid, band, sight), data/, audio/ (maker/: the live
  sound makers; the per tick sound set, segment.zig the recipe shapes, layered.zig sounds of several
  layers or as code, made/ the parts of those and machine.zig (sounds as lines of words), Width.zig,
  bank.zig a game's encoded sounds), dump.zig (the state dump by reflection), Host.zig (what an exe
  hands a game library, its Api and layout stamp), dev/ (captures, meter, golden, exhaustive, test
  reach: what only checks; Reload.zig the library swap). Never imports game code (zig rejects a path
  outside a module); the shaders' spirv builds import engine files as engine:<path> too.
- src/game/: content and rules via @import("engine:<path>"); src/game/sim.zig is the headless
  part (module sim) the tests and the overworld tool build on. main.zig (the exe: window,
  renderer, sound, ctl; the game behind EngineHost.Api, from ./librpg.so in a dev build),
  lib.zig (the library's entry points), Session.zig (the running game a frame at a time),
  Options.zig (the command line), sim.zig, the Game.zig hub and the x.zig of a top folder
  (Player, View, items, cards, skilltree) stay at the top (a module imports only below its
  root's folder); never x/x.zig (layer checks); every file
  lives in its layer's folder (kb/design/code.txt layout): art at the bottom (sheet cells,
  palette, Dir), then the parts in their order (agent/tool/layer.zig ranks): fight fx audio
  (sources and playback), world (terrain, ambience), entities, overworld (the map), skilltree,
  items, player, cards, input, ui;
  system/ beside the Game.zig hub (what works on the whole run; its folders mirror the parts),
  then view (drawing) and dev on top. A part never imports Game, systems, view or a part above
  it; test blocks and test files may.
- assets/: the game's sources, one place per asset (kb/design/dev.txt game sources): the pngs are
  the drawn art. sheet.png, normals.png, elevation.png, menu.png; tool/derive.zig adds the art
  made from them or from code (afterimages, beam chunks, plateau elevation, flat normals of
  derived.txt, the card rows; those regions stay empty in the pngs, a drawn px fails the
  build), then tool/sheet.zig and tool/menu.zig bake them.
  vampire/: a png a body level (drawn as at night, his moves point into it) and the marks of every
  frame; packed first into the same free tiles (src/game/art/form/vampire/pack.zig).
  mobs/: the picked mobs, a png each, trimmed and packed into the sheet's free tiles at build
  (src/game/art/mob/pack.zig, tool/derive/mob_pack.zig).
  pirate/: a png a hat and level with its marks, written by workfiles/art/pirate/game.py, swap/ the
  loose hats, water and fist of his bow (game/swap_moves.py); tool/bodies.zig packs them as colour
  runs, the renderer shows them by number (engine sheet/body_runs.zig, sheet/Live.zig).
  dragon/: his body a level, every frame in both coats with its marks, the stars of dusk among them,
  written by workfiles/art/dragon/game.py and tight.py (src/game/art/form/dragon/pack.zig).
  cyborg/worn/: his bodies of level 2 and 3, a png an arm and level on the sheet's cells and one
  _burning, what of it shines by itself (chest fire, lens, mouths), written by
  workfiles/art/cyborg/levels.py; tool/derive/cyborg_pack.zig puts them beside the pirate's.
  blades/: the blade, claw and smear specs; tool/derive.zig renders and packs them under
  the sheet at build (kb/blade-atlas.txt).
  map.png, map_height.png: the whole land painted from above, a px a tile (its kind, its height),
  written by agent/workfiles/art/world/compose.py; tool/overworld.zig lays the grounds, cliffs,
  ways, things and woods from them (src/game/overworld/painted.zig), map.zig puts the rest on it.
  land.png, land_elevation.png: the drawn land, written by agent/workfiles/art/world/pack.py; the
  sheet's second page, from tile row 256 on: src/game/art/land/pack.zig says where each piece,
  paint, ground edge and tree lies and how the game asks, tool/derive/land.zig draws them.
  tool/ top: one file per build step, plus shader.zig (the build's spirv helper) and blob.zig;
  derive/ the derive step's parts.
  tool/art/ (module art): what the bakes, px and tests share (Grid, cli, the grader, blade.zig
  + blade/: the spec renderer, a file per weapon with its looks and hits, paint, saber);
  tool/image/ (module image; png its own module the game imports): codecs, files, palette
  lookup. agent/ imports them, never back. agent/ is only tooling: agent/workfiles/ the art
  working files behind the pngs (models, recipes, grids; the pngs stay the source).
  menu.png (the skill tree art) is the second atlas: tool/menu.zig bakes it, a screen sprite
  with Size.second_page samples it; menu_spots.txt the node spots (tool/spot.zig parses it into a
  blob src/game/skilltree/Spot.zig reads; model: agent/workfiles/blender/tree_menu.py; layout:
  src/game/art/menu/skilltree.zig, a test checks).
  tool/sfx.zig renders src/game/audio/recipe.zig and encodes it adpcm in a build step (only on
  a sound change); the mixer decodes each voice as it plays.
  Comptime data as blobs (tool/blob.zig: a layout stamp in the header the game checks):
  tool/ink.zig writes the sheet's ink per tile and pixel column (mob tops, glyph boxes and
  widths, key widths read it, src/game/art/base/ink.zig); tool/overworld.zig runs
  src/game/overworld/map.zig at run time (map checks fail its run, so the build) and
  writes the lists the game reads at comptime (overworld.zig) and the tile grids, linked as an
  object of their own (baked.zig Grids: embedded they slow each compile). A map edit costs 1 s
  of tool compile.
- test/: only tests, each file's header says it; a scene folder per runner: sim/ (runner.zig,
  headless, goldens in golden/; the build lists the folder, a new file is tested), ctl/ (the live
  game; golden.txt on lavapipe: golden/img/<name>.png plus the frame's render input
  golden/frame/<name>.bin; ctl --launch --headless replay renders those captures alone against the
  images), perf/ (agent/tool/perf.zig); grade/ the ratchet floors of grade.zig; walk/ every
  exhaustive walk sim reaches (each names every field of what it walks: keyed or left out with the
  reason, walks.covers). Each test root (src/game, test) fails on a file whose tests none
  compiles (engine/dev/test_reach.zig: analysis is lazy; each engine file with tests is a root); the
  game tests share system/test_util.zig.
- proofs/: lean 4 models and theorems, Vectors.lean writes test/vector/ (verify.txt).
- goldens: zig build test -Dbless rewrites test/golden/*.txt; ctl --launch --headless
  --arg --bless @test/ctl/golden.txt rewrites the images and captures (--arg --capture:
  only captures whose image still matches). Look at the diff first. Image red with the
  capture same is a renderer change, a capture diff (fields named) a game change.

zig rules: comptime first; hot data as rules.txt performance (fixed arrays at a comptime max;
MultiArrayList only for a list that grows); file structs: a file is the type
(one or a few responsibilities, its state and functions together) wherever it costs no
performance; a huge x.zig splits into x.zig plus an x/ folder beside it with its inner
files (rules.txt), inside its folder (layout above); analysis is
lazy: a test must reference code for it to compile (refAllDecls in tools).
sources stay what a human edits (png sheets, txt grids, zig recipes):
never replace them with a lower form for build speed, never commit or hand sync a derived
form. A derived form exists only as a zig build run step output in .zig-cache (as
colors.bin, menu.bin, sfx.adpcm: addFileArg inputs, addDepFileOutputArg for files a tool
finds itself), rebuilt by the cache on change. A slow comptime moves to a host tool that
runs the same zig source natively (recipes module shared by tool/sfx.zig), never to a new
format. Measure first: zig build --time-report (webui on loopback).

verify (permanent): every logic change is verified per
playbooks/verify.txt before it counts as done: lean wherever zig tests do not hold (unbounded
input), a walk (test/walk/) or comptime only for finite logic walked whole.

play: zig build run is a debug build (vulkan validation layers on, safety checks); the user
always plays zig build run -Doptimize=ReleaseFast (kb/perf.txt build time decisions). Both are
dev builds (-Ddev, on by default; kb/design/code.txt dev mode): F1/F2 dump, F3, ctl, --record, and
the dev start (weapons, upgrades, rings, scrolls, lantern, cards); -- --bare starts as a player,
-- --give apple=9,haki adds more. -Ddev=false is the player release: no dev code, a bare start.
-Dlang=<code> picks the language shown (src/game/ui/text/<code>.zig; en by default).

gates (all green before done): zig run agent/tool/gate.zig
- the lints first (zig fmt --check, textlint, work lint, layer, style, dead): a red one ends the
  gate before any build and names what did not run. Then in parallel, each step only when its inputs
  changed: zig build install test-quick (no check: install does the same analysis), release and decl
  when compiled files changed, the tests of changed agent tools, lake build only on proofs/ or
  test/vector/, px structure only on menu.png or px; then the lean vectors check, the headless
  golden run and its replay when src, assets or tests changed. hot (the optimized player
  release, one core for longer than all the rest) runs beside them, in the full gate only. decl over
  its limit beside the others is measured again alone.
- one test while its code is worked on: zig build test-only -Donly="iron: ,saber: " runs every game
  test with one of these parts in its name (34 s after an edit, all of it the compile; 0.5 s
  without one) and prints its time. zig build test-walk: the walks alone, a fault with its lines.
- the game's and the scenario tests run over every core, a process a core, the slowest first by the
  last run's times (tool/test_pool.zig); a crash or a hang (120 s) ends one test, not the run. So
  a slow test is split by what it loops over (kind, facing, level) instead of made smaller. A walk
  goes through test/walk/frontier.zig, its states spread over the cores in one core's order. The
  walks run again only when their binary's bytes change: they may read no file.
  A test that reads files at run time: build.zig reads() names them, or a kept run is stale.
- every step and every test, whatever changed, in the full gate, gate --gpu --full (zig build test:
  test-quick plus test/walk.zig and the exhaustive walks optimized), run by the session whenever
  work finishes (rules.txt every task 7). .githooks/pre-commit refuses a staged
  file of 50 MB or more and any hit of the fast lints (zig fmt on the staged .zig files, textlint,
  layer, style; about 2 s) with "you code wrong" and the hits; on with git config core.hooksPath
  .githooks; prepare-commit-msg adds the pending steps (pending.jsonl) as the commit's body;
  post-commit drops the steps HEAD's message holds from pending.jsonl, retakes docs/screenshot.png
  (README.md's picture) every 20th commit (tool screenshot) and clears .zig-cache and
  .zig-cache-decls once .zig-cache passes 10 GB (the stamps stay; the next build is cold). A test
  walking every state calls src/engine/dev/exhaustive.zig optimized_only() and its name starts
  "exhaustive: " (kb/perf.txt gate 2026-12-07: one such test in debug was 665 s of a 13 min gate).
- the build step is one plain full build (kb/perf.txt compile loop: analysis was the whole
  cost; 2026-12-28 with every form in: sema 20 s, a debug edit 21 s, a release fast edit
  115 s (llvm on one core, its time even over the whole game); -fincremental only
  helps inside one running watcher, never across two zig build runs, so the gate has no
  incremental mode). Dev loop: zig build install -fincremental --watch --cache-dir
  .zig-cache-watch in one terminal (an edit is rebuilt in 0.2 s, a map.zig edit in 2 s, both
  before bin-reps and map-native: not re-measured; the watcher has its own cache, so ctl
  --launch and the gate never race its cache; both write ./rpg and ./librpg.so: a script's
  game runs --no-watch and keeps its library, but a script launched after a watcher install
  takes the new ./rpg, so stop the watcher for a gate), ./rpg in the other: it swaps in each rebuilt
  library keeping the running state (hot reload, kb/design/code.txt dev mode; an exe side
  engine change is refused: restart). A game compile of many minutes is a regression:
  time it alone with -fno-emit-bin.
- --gpu after render changes: also the gpu live tests: look, day_fx, motion, light_fx,
  weather, sword, mob, particles, menu, cards, all ctl --offscreen on the real gpu (no
  window, 1280x720) in parallel. If the gpu is unwell, run them with
  --headless and say so. A window run (--float) only for the user's eyes; same_frame (a
  window once, then offscreen) proves both draw the same pixels.
- prints only the failing steps with their tails and the verdict; every step's line goes to
  agent/scratch/gate.log by itself (never redirect into that file). A green --gpu --full run stamps
  the content of the code, so a full run on the same content is skipped, committed or not, docs
  edits aside. The steps dump no core. a failing step's whole output stays in
  agent/scratch/gate-fail/ (a flake keeps its evidence). Over budget (budgets.json): a debt entry by
  itself.
- never run test/ctl/stress.txt or big stress loads unless the user asks (a heavy run
  crashed the user's system once).

hooks (.claude/settings.json, agent/tool/hook.zig): SessionStart prints the other sessions at work,
the handoff (moved to scratch/handoff/), work tree --short, the debt count with the last 3 days'
entries and the last done steps, and brings up the board; PreToolUse claims an edit's file for the
session and refuses it where another works (rules.txt parallel sessions); PostToolUse tells zig fmt
and textlint hits in the files a call changed and the context size past 400k and 600k, and notes
slow Bash calls as debt;
Stop sends the agent back while a review page in agent/pages has no open.json entry (pages were
forgotten); no gate check there (the session runs the gate itself, rules.txt every task 7).

tools (kb/design/code.txt tools): zig run agent/tool/<tool>.zig -- --help prints each one's
usage, the one place it lives (px: zig build px -- help); test: zig test agent/tool/<tool>.zig;
a tool's folder by its tool, shell.zig and store.zig the libs they share.
- session: sessions side by side, their claims, handoffs by name (rules.txt parallel sessions).
- gate: the gates above. debt: notes a slow run by hand. work: the worklog (status below).
- ctl: drives the game (playbooks/ctl.txt); same_frame: offscreen equals window, pixel for pixel.
- layer, style, dead, textlint: the lints (kb/design/code.txt), ratcheted by <tool>/allow.txt;
  layer --graph feeds agent/web/graph.html (the import graph, linked on the board).
- decl, perf, pointers, dupes, release, hot: compile time, frame time, stored pointers,
  repeated code, the player release free of dev code, its memcpy, math calls and divides
  (kb/perf.txt).
- board: serves agent/ on 127.0.0.1:47320; agent/web/board.html shows open.json and the last
  done steps, review pages under agent/pages/ (playbooks/review.txt); agent/web/history.html
  the work history read from git (board/git.zig: /git/log, diff, file, search;
  kb/design/dev.txt work history); highlight.js has node tests (a gate step).
- screenshot: README.md's picture, docs/screenshot.png (post-commit).
- shot (zig build shot): a finished step's images in agent/history for work done --shot.
- page (zig build page): a review page from a short spec and native captures (playbooks/review.txt).
- px (zig build px): pixel art on the sheets (playbooks/pixel-art.txt, art.txt, 3d-pixel.txt).
- sound/refsound: cc0 recordings to study (the token in ~/.config/rpg/freesound.token, never
  printed; manifest agent/reference/sounds.txt); zig build loud and zig build listen measure
  and render sound (kb/sound.txt).
- blender: agent/workfiles/blender/export.py + one module per character (playbooks/3d-pixel.txt).

status (agent/):
- open.json, the worklog (the method: playbooks/next.txt jobs):
  topics (their order is the priority: similar features sit together; combat topics first)
  and jobs. A job: id, title (70 chars), topic, state, at (YYYY-MM-DD
  HH:MM), after (job ids it waits on), at most 3 notes (90 chars), page (state review),
  postponed (a reason), est (minutes), begun (set as it first runs or ticks a sub; work done
  hands it to the ids after "next: "), subs. A sub: id, title (90 chars), state, notes, page;
  ids are unique over jobs and subs (work done takes either). With subs a job's state is the
  most urgent open sub's (work fmt derives it); a done sub stays ticked until the last one
  closes the job. States: idea, ready, running, review (a page waits on the user's look),
  waits (a question in notes), done (subs only); no play tests.
  Sections: next (after empty), future work (waits on another job), postponed. Review and
  waits jobs keep after empty (lint). Sorted by section and depth, begun jobs oldest first
  with what they wait on, what waits on the user, topic, state, time; est never sorts. Edit it
  by hand (never a sed range: one flipped 33 states once), then work fmt; the gate runs work lint.
- pending.jsonl (git ignored): the steps work done closed since the last commit, with the files
  each changed; the commit body holds them after (work/history.zig reads both forms of body),
  whys live in the kb. history/: their images (shot; work lint checks names, native frames,
  100 KB).
- debt.json: slow runtimes (written by debt.zig) and shortcuts. budgets.json: seconds per
  command prefix before it is debt (first match wins; a normal run fits, past it is debt, also
  in tooling; a run beside a build shares the cpu: confirm a new slow entry alone).
- taste.txt: the standing patterns of the user's verdicts, one page; taste/<system>.txt the verdicts
  in their words. LICENSE-ponytail.txt: rules.txt's
  source license.
- json files are pretty printed, one field a line, so diffs stay small.
- drafts/: raw outputs of old jobs that open entries point at (textlint skips them).
- agent/workfiles/art/picks/: the picked looks as the user saw them, native px (playbooks/art.txt).
- scratch/ (temporary files), pages/ (review pages) and handoff/ (rules.txt) are git ignored.

playbooks: next (the self-planning loop), ideas (finding a new look, mechanic or sound), form-round
(a form's weapons: three full mechanics each; form-round-brief its briefs), art (every visual and
sound, the critic role, guards), 3d-pixel, pixel-art (sheet facts, normals, elevation), verify
(walks, lean, fuzz), ctl (driving the live game), review (pages), agent-brief (what an agent gets).

kb (knowledge; the decisions in kb/hard-rules.txt, read first, and kb/design/: code (the general
code rules) dev game sound combat weapons forms world ui): art (the user's rules, craft, grading,
critic lessons, mocap, 3d to pixel, tools), sound (checks, the mix, the land, character sound
lessons, chip references, reference recordings), references (picks per asset from agent/reference,
its catalog.txt per sheet), decided-against (ideas not picked), blade-atlas, comptime, debug-view,
lean, pad (glfw gamepad facts and whys), particles, perf, testing, ui, zig-0.17, zig-spirv.
plans (unbuilt work, cut as it ships): mobs, forms, form-cyborg form-wolf form-fighter
form-dragon form-alien form-spider form-zombie form-horse form-pirate form-king
form-nightmare (the ideas per morph), weapons, player-levels, combat, world, ui, sound, ideas,
perf (the full scan and refactor), face-rework (eight facings), tooling,
preview-tooling, build-test (gate and build time, after the pirate).
