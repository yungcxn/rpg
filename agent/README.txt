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
- dependencies: vulkan, glfw, libc. Nothing else.
- tool language for agent/tool: zig std only. Exceptions (the user): python for blender
  only (agent/workfiles/blender/, 2026-11-30); lean 4 core for proofs (proofs/, 2026-12-02).
- agent docs are plain .txt: no headings, bold, tables or backticks, 100 cols (textlint
  checks). Only what costs time to find again; no history (that is the log).
- the code is the first source of truth (the user 2026-12-05, permanent): what the code can
  say (structure, names, numbers, mechanics) it says, made clear by its names and layout;
  agent/ docs hold only what code cannot (decisions and verdicts, hard rules, measurements,
  procedures, plans), concise. A doc line restating code is cut, or the code is fixed so
  it explains itself.

layout (the code says the rest; each .zig opens with one //! line, textlint checks):
- src/engine/: the reusable base for any 2d top down game (kb/design/code.txt engine), a module
  per file, engine:<path> (tool/engine.zig, kb/design/dev.txt engine here): Platform.zig (the glfw
  window, keys, pad, clock), the vulkan Renderer (Renderer/), shader/ (the gpu code and its layout;
  hash.zig and dither.zig the u32 hashes and the 4x4 bayer cpu and gpu share), perf.zig and
  frame_stats.zig (the clock and frame numbers it ships), draw.zig and input.zig (what the game
  hands it, what the platform reports), cull.zig and Sorted.zig (the frame's y sorted sprites),
  pace.zig (real seconds into fixed ticks, the frame time), daylight.zig, vecmath.zig, ease.zig,
  Bresenham.zig and Rng.zig,
  particle.zig (the pool's motion over a game's kinds), text.zig (pen, fit and wrap over a game's
  font), sheet/ (cells, strips, three slice runs), tile/ (grid, band, sight), data/, audio/
  (maker/: the live sound makers; the per tick sound set, segment.zig the recipe shapes, Bank.zig
  a game's encoded sounds), dump.zig (the state dump by reflection), Host.zig (what an exe
  hands a game library, its Api and layout stamp), dev/ (captures, meter, golden, exhaustive, test
  reach: what only checks; Reload.zig the library swap).
  Never imports game code (zig rejects a path outside a module); the shaders' spirv builds
  import engine files as engine:<path> too.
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
  blades/: the blade, claw and smear specs; tool/derive.zig renders and packs them under
  the sheet at build (kb/blade-atlas.txt). tool/ top: one file per build step, plus
  shader.zig (the build's spirv helper) and blob.zig; derive/ the derive step's parts.
  tool/art/ (module art): what the bakes, px and tests share (Grid, cli, the grader, blade.zig
  + blade/: the spec renderer, a file per weapon with its looks and hits, paint, saber);
  tool/image/ (module image; png its own module the game imports): codecs, files, palette
  lookup. agent/ imports them, never back. agent/ is only tooling: agent/workfiles/ the art
  working files behind the pngs (models, recipes, grids; the pngs stay the source).
  menu.png (the skill tree art) is the second atlas: tool/menu.zig bakes it, a Size.menu
  sprite samples it; menu_spots.txt the node spots (tool/spot.zig parses it into a blob
  src/game/skilltree/spot.zig reads; model: agent/workfiles/blender/tree_menu.py; layout:
  src/game/art/menu/skilltree.zig, a test checks).
  tool/sfx.zig renders src/game/audio/recipe.zig and encodes it adpcm in a build step (only on
  a sound change); the mixer decodes each voice as it plays.
  Comptime data as blobs (tool/blob.zig: a layout stamp in the header the game checks):
  tool/ink.zig writes the sheet's ink per tile and pixel column (mob tops, glyph boxes and
  widths, key widths read it, src/game/art/base/ink.zig); tool/overworld.zig runs
  src/game/overworld/map.zig at run time (map checks fail its run, so the build) and
  writes the overworld the game reads at comptime (overworld.zig). A map edit costs about 1 s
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

zig rules: comptime first; MultiArrayList for hot data; file structs: a file is the type
(one or a few responsibilities, its state and functions together) wherever it costs no
performance; a huge x.zig splits into x.zig plus an x/ folder beside it with its inner
files (rules.txt, the user 2026-12-04), inside its folder (layout above); analysis is
lazy: a test must reference code for it to compile (refAllDecls in tools).
sources stay what a human edits (png sheets, txt grids, zig recipes; the user 2026-12-05):
never replace them with a lower form for build speed, never commit or hand sync a derived
form. A derived form exists only as a zig build run step output in .zig-cache (as
colors.bin, menu.bin, sfx.adpcm: addFileArg inputs, addDepFileOutputArg for files a tool
finds itself), rebuilt by the cache on change. A slow comptime moves to a host tool that
runs the same zig source natively (recipes module shared by tool/sfx.zig), never to a new
format. Measure first: zig build --time-report (webui on loopback).

verify (the user 2026-12-05, permanent): every logic change is verified per
playbooks/verify.txt before it counts as done: lean wherever zig tests do not hold (unbounded
input), a walk (test/walk/) or comptime only for finite logic walked whole.

play: zig build run is a debug build (vulkan validation layers on, safety checks); the user
always plays zig build run -Doptimize=ReleaseFast (kb/perf.txt build time decisions). Both are
dev builds (-Ddev, on by default; kb/design/code.txt dev mode): F1/F2 dump, F3, ctl, --record, and
the dev start (weapons, upgrades, rings, scrolls, lantern, cards); -- --bare starts as a player,
-- --give apple=9,haki adds more. -Ddev=false is the player release: no dev code, a bare start.
-Dlang=<code> picks the language shown (src/game/ui/text/<code>.zig; en by default).

gates (all green before done): zig run agent/tool/gate.zig
- runs in parallel, each step only when its inputs changed: zig build install test-quick (no
  check: install does the same analysis) and release when compiled files changed, zig fmt
  --check, textlint, work lint, layer, style, dead, the tests of changed agent tools, lake build
  only on proofs/ or test/vector/, px structure only on menu.png or px; then the lean vectors
  check, the headless golden run and its replay when src, assets or tests changed.
- every test in the full gate, gate --gpu --full (zig build test: test-quick plus test/walk.zig in
  three shards and the exhaustive walks optimized), run by the session whenever work finishes (the
  user 2026-12-12, rules.txt every task 7). .githooks/pre-commit refuses a staged file of 50 MB
  or more and any hit of the fast lints (zig fmt on the staged .zig files, textlint, layer,
  style; about 2 s) with "you code wrong" and the hits; on with git config core.hooksPath
  .githooks. .githooks/post-commit clears .zig-cache and
  .zig-cache-decls once .zig-cache passes 10 GB (the stamps stay; the next build is cold). A test
  walking every state calls src/engine/dev/exhaustive.zig optimized_only() and its name starts
  "exhaustive: " (kb/perf.txt gate 2026-12-07: one such test in debug was 665 s of a 13 min gate).
- the build step is one plain full build (kb/perf.txt compile loop: analysis was the whole
  cost; since bin-reps 2026-12-06 sema is about 3 s, a debug edit 3 s, a release fast edit
  20 s (llvm), a map edit 3 s debug, 22 s release fast (map-native); -fincremental only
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
- prints one line per step and the tail of a failure; a green --gpu --full run stamps the
  tree, so a full run on it again is skipped. Run it into agent/scratch/gate.log and read the
  lines not starting ok (a tail over its output hid the failing step, 2026-12-13). Over budget
  (budgets.json): a debt entry by itself.
- never run test/ctl/stress.txt or big stress loads unless the user asks (a heavy run
  crashed the user's system, 2026-11-28).

hooks (.claude/settings.json, agent/tool/hook.zig): SessionStart prints work tree --short,
debt and the last done lines and brings up the board; PostToolUse notes slow Bash calls as debt;
Stop sends the agent back while a review page in agent/pages has no open.json entry (the user
2026-12-05, pages were forgotten); no gate check there (the user 2026-12-13: the session runs
the gate itself when work finishes, rules.txt every task 7).

tools (kb/design/code.txt tools): the dev loop at the top (zig run agent/tool/<tool>.zig --
..., test: zig test agent/tool/<tool>.zig, a tool's folder by its tool; shell.zig and store.zig,
the json files' load and print, the libs they share), the art in px/ (zig build px -- <cmd>),
sound/ (refsound zig run, loud zig build loud).
- decl: [--max-ms n] [--top n]: the rpg compile alone with --time-report (its own cache
  .zig-cache-decls), the slowest decls; exit 1 when one passes 2000 ms (a gate step, run alone
  after the parallel steps: beside them it measured their load).
- dead [--lower | --report]: the decls of src and tool no file names, pub ones only their own
  file names (matched by name over every root, a name a string holds counts as reflection); a gate
  step ratcheted per file in agent/tool/dead/allow.txt (kept spares, art walked by declarations).
- dupes [--min 50] [--count 2] [--top 30] [--tests] [--all]: repeated token runs in src and
  tool, the most tokens saved first (sources.zig reads the files both share).
- pointers [--wide]: every container field in src whose type holds a pointer (one, many, slice,
  fn) with file:line, --wide also usize, isize, u64, i64 fields (kb/perf.txt stored pointers).
- release: the player release (zig build install -Ddev=false, debug: nothing inlined away)
  builds into .zig-cache/release and holds no symbol of src/game/dev/, src/engine/dev/ or the
  dump; a gate step, exit 1 with the symbols found.
- perf: check|bless|show [--mode fast|debug] [--runs N]: builds both modes, runs the
  test/perf scenes (ctl perf), compares to test/perf/baseline.txt; gate --perf runs it.
- gate: above. debt: <secs> <cmd>, notes a slow run by hand.
- board: <dir>: serves a dir on 127.0.0.1:47320 (a path ending in / lists its subdirs; a
  post to <path>/answer appends to <path>/answers.txt); the hook runs it for agent/: the
  board and every review page (agent/pages/<dir>/, git ignored; playbooks/review.txt).
  agent/web/board.html (127.0.0.1:47320/web/board.html): open.json top to bottom
  in its file order as next, future work, postponed (a card per job with its subs, a color
  per state, review pages as links), then done.jsonl's newest lines; it only reads them. The
  SessionStart hook opens it once when it was down.
- work: lint | fmt | tree [--short] | done <id> <how> (a judged entry names "next: <id>" or
  "nothing to build") | now: the worklog (status below). lint also holds the agent docs
  (work/doc.zig): every doc in this index, a kb file's kind in its first line, drafts named.
- sound/refsound: search <words> | fetch: real cc0 recordings to study (freesound api, the
  user's token in ~/.config/rpg/freesound.token, never printed); manifest
  agent/reference/sounds.txt (committed), files agent/reference/sounds/ (ignored).
- textlint: lines over 100 cols, markdown in agent docs (top, kb, playbooks, plans), merge
  markers, the //! line of every .zig file; exit 1 on hits.
- layer [--lower | --graph]: src/game imports run one way by folder rank, no file in src keeps
  an unused top level import or alias, file case; ratcheted (kb/design/code.txt, counts per file
  or folder edge in agent/tool/layer/allow.txt, only down; --lower writes them down to the hits
  left): import names by path, no Game import or *Game below Game, no shipped import of a test
  file, no import cycle between two branches (two children of one folder, x.zig and x/ one).
  A gate step, exit 1 on any. --graph also writes agent/scratch/graph.js for the import graph
  (agent/web/graph.html, linked on the board): rows by rank, a double click opens a folder, a
  node's imports with file:line, cycles orange, imports HEAD lacks red.
- style [--lower]: a self parameter of a type not its container's, an if-else value of 3+
  branches (kb/design/code.txt readability), an else in a switch over an enum (switches;
  ratcheted per file in agent/tool/style/allow.txt like layer's, Ratchet.zig); a gate step.
- ctl: <socket> <cmd|@file>... drives rpg --ctl; --launch [--float|--headless]
  [--offscreen] [--size WxH] [--no-build] [--stay] [--sound file] [--arg x] builds (zig build
  install; --no-build when the caller built, as gate and perf), starts the game paused, checks
  exit and validation log (playbooks/ctl.txt). Its games never play on the device (the user
  2026-12-13): the sound goes into a raw s16 stereo 32 kHz file (rpg --sound-file), deleted
  after the run; --sound keeps it (zig build loud -- <file> 32000 2; cut it for a page).
  --offscreen: the real gpu, no window (RPG_OFFSCREEN: own images, no surface or swap chain).
  --stay: the game keeps running at .zig-cache/rpg-stay.sock for later calls (live testing,
  hot reload).
  debug [on|off|all|actors|world]: the debug
  view (F3 in game; boxes, senses, states) for shots with boxes on (kb/debug-view.txt).
- px (zig build px -- <cmd>): pixel art on assets/sheet.png: get put view audit turn
  shape synth elevate film grade compose smear blade pose rot outline grow bladespec font
  rakespec raster rasterize free shots pair diff churn page structure kitframes flora
  (playbooks/pixel-art.txt, art.txt, 3d-pixel.txt). structure: islands and seams of a png
  region; naming wood colors adds the botany checks (hole, pole, tip:
  agent/tool/px/raster/botany.zig, also in every px raster render with bark); the gate runs
  it on the tree (assets/menu.png rows 0 to 470).
  page <grid dir> <out dir> [name ...]: the review strips s_<name>.txt of the forms kits from
  the blender kit frames r_<name>.txt (px view makes the png; drawn by px/form/); kitframes
  [names...] renders those r_<name>.txt (vampire looks, wolf levels) into
  agent/reference/kitframes (ignored).
  churn <strip --cell WxH | frames... | sheet --rect x,y,w,h --frames N | --refs>: changed px per
  frame step of a cycle, min, median, max; pass or over (exit 1) against the median of the
  reference cycles (agent/tool/px/churn-refs.txt; numbers kb/art.txt; playbooks/art.txt motion).
  flora patch | spikes | bend | front: flower patches from the user's heads, tall plant cells,
  as px grids (agent/workfiles/art/flora/patches/recipe.sh builds every flora grid, sheet.txt places
  them).
- sound/loud (zig build loud -- <file.raw> <rate> <channels> [secs]): rms, peak, silence, lufs,
  clicks. listen (zig build listen [-- <dir>]): tool/listen/scene/*.txt and the clip files
  tool/listen/*.zig as wav clips (kb/sound.txt).
- same_frame: the offscreen frame equals the window's, pixel for pixel (test/ctl/
  same_frame.txt, a window once; --driver <icd json> for another vulkan driver).
- blender: agent/workfiles/blender/export.py + one module per character (playbooks/3d-pixel.txt).

status (agent/):
- open.json, the worklog (the user 2026-12-05/06/09; the method: playbooks/next.txt jobs):
  topics (their order is the priority: similar features sit together; combat topics first,
  the user 2026-12-09) and jobs. A job: id, title (70 chars), topic, state, at (YYYY-MM-DD
  HH:MM), after (job ids it waits on), at most 3 notes (90 chars), page (state review),
  postponed (a reason), est (minutes), begun (set as it first runs or ticks a sub; work done
  hands it to the ids after "next: "), subs. A sub: id, title (90 chars), state, notes, page;
  ids are unique over jobs and subs (work done takes either). With subs a job's state is the
  most urgent open sub's (work fmt derives it); a done sub stays ticked until the last one
  closes the job. States: idea, ready, running, review (a page waits on the user's look),
  waits (a question in notes), done (subs only); no play tests (the user 2026-12-08).
  Sections: next (after empty), future work (waits on another job), postponed. Review and
  waits jobs keep after empty (lint). Sorted by section and depth, begun jobs oldest first
  with what they wait on, what waits on the user, topic, state, time; est never sorts (the
  user 2026-12-09). Edit it by hand (never a sed range: one flipped 33 states, 2026-12-10),
  then work fmt; the gate runs work lint.
- done.jsonl: one finished entry a line (at, id, title, how: built in main, answered,
  dropped), the newest 100; details live in commit messages, whys in the kb.
- debt.json: slow runtimes (written by debt.zig) and shortcuts. budgets.json: seconds per
  command prefix before it is debt (first match wins; tight on purpose: slow is debt, also
  in tooling; a run beside a build shares the cpu: confirm a new slow entry alone).
- taste.txt: the user's verdicts in their words (text: quotes). LICENSE-ponytail.txt: rules.txt's
  source license.
- json files are pretty printed, one field a line, so diffs stay small.
- drafts/: raw outputs of old jobs that open entries point at (textlint skips them).
- scratch/ (temporary files), pages/ (review pages) and handoff.txt (rules.txt) are git ignored.

playbooks: next (the self-planning loop), art (every visual and sound, the critic role,
guards), 3d-pixel, pixel-art (sheet facts, normals, elevation), verify (walks, lean, fuzz),
ctl (driving the live game), review (pages).

kb (knowledge; the decisions in kb/hard-rules.txt, read first, and kb/design/: code (the general
code rules) dev game sound combat weapons forms world ui): art (the user's rules, craft, grading,
critic lessons, mocap, 3d to pixel, tools), sound (checks, the mix, the land, character sound
lessons, chip references, reference recordings), references (picks per asset from agent/reference,
its catalog.txt per sheet), decided-against (ideas not picked), blade-atlas, comptime, debug-view,
lean, pad (glfw gamepad facts and whys), particles, perf, testing, ui, zig-0.17, zig-spirv.
plans (unbuilt work, cut as it ships): mobs, forms, combat, world, ui, sound, ideas,
  advanced-refactor.
