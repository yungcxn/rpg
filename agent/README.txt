agent: project facts and index. How every session works: rules.txt (read it first).

project:
- 2d top down action rpg in zig (snes zelda base, souls-like combat, old world tech ruins
  in a pastoral land). Performance and comptime are core goals. Design: kb/design.txt.
- zig 0.17.1 at ~/.local/share/zig/0.17.1, its lib/std is the api truth (kb/zig-0.17.txt).
- dependencies: vulkan, glfw, libc. Nothing else.
- tool language for agent/tools: zig std only. Exceptions (the user): python for blender
  only (agent/temp/blender/, 2026-11-30); lean 4 core for proofs (proofs/, 2026-12-02).
- agent docs are plain .txt: no headings, bold, tables or backticks, 100 cols (linecap
  checks). Only what costs time to find again; no history (that is the log).
- the code is the first source of truth (the user 2026-12-05, permanent): what the code can
  say (structure, names, numbers, mechanics) it says, made clear by its names and layout;
  agent/ docs hold only what code cannot (decisions and verdicts, hard rules, measurements,
  procedures, plans), concise. A doc line restating code is cut, or the code is fixed so
  it explains itself.

layout (the code says the rest; each .zig opens with one //! line, linecap checks):
- src/engine/: reusable systems, module engine (renderer vk + spirv shaders, audio).
  Never imports game code (zig rejects imports outside a module root).
- src/game/: content and rules via @import("engine"); src/game/sim.zig is the headless
  part (module sim) the tests and the world tool build on. main.zig, sim.zig and the Game.zig
  hub stay at the top (a module imports only below its root's folder); every system lives in
  its folder (kb/design.txt game folders): art at the bottom (sheet cells, palette, Dir),
  then player fight machines land audio, the Game hub, then view (drawing) ui dev on top.
  A system never imports Game or view; the world map imports only leaf kind files.
- assets/: the game's sources, one place per asset (kb/design.txt game sources): the pngs are
  the drawn art. sheet.png, normals.png, elevation.png; tools/afterimages.zig derives the art
  made from them (its rows stay empty in the pngs), tools/sheet.zig bakes them at build.
  blades/: the blade, claw and smear specs; tools/bladepack.zig renders and packs them under
  the sheet at build (kb/blade-atlas.txt). tools/art/ (module art): the art libs the bakes and
  agent/tools share (Grid, draw, png files, palette, blade looks, the grader); agent/ imports
  it, never back. agent/ is only tooling: agent/temp/ the art working files (px drift).
  menu.png (big menu art, the skill tree, 16 colors) is the second atlas: tools/menu.zig bakes
  it, a Size.menu sprite samples it (no material); menu_spots.txt the 55 node spots + twigs
  (tools/spots.zig parses it into a blob src/game/player/tree/spots.zig reads; the tree model:
  agent/temp/blender/tree_menu.py).
  The atlas is 960 wide: the tree (sky baked in) 720 high, under it the node buds per branch,
  rings, hold arcs and the info boards (src/game/art/tree_parts.zig says where; a test checks).
  tools/sfx.zig renders src/game/audio/sounds.zig and encodes it adpcm in a build step (only on a
  sound change); the mixer decodes each voice as it plays.
  Comptime data as blobs (tools/blob.zig: a layout stamp in the header the game checks):
  tools/ink.zig writes the sheet's ink per tile and pixel column (robot tops, glyph boxes and
  widths, key widths read it, src/game/art/ink.zig); tools/world.zig runs land/world/map.zig at
  run time (map checks fail its run, so the build) and writes the overworld the game reads
  at comptime (world.zig). A map edit costs about 1 s of tool compile.
- tests/: root.zig scenarios + replay + fuzz, runner.zig (headless, offline sound,
  golden/<name>.txt), verify.zig invariants, explore.zig (exhaustive player logic),
  vectors.zig (lean model cases replayed), grades.zig (px grade per strip, never under
  golden/grades.txt), scenarios/*.txt, live/*.txt (frame checks; golden.txt on lavapipe:
  golden/img/<name>.png plus the frame's render input golden/frames/<name>.bin; ctl
  --launch --headless replay renders those captures alone against the images).
- proofs/: lean 4 models and theorems, Vectors.lean writes tests/vectors/ (verify.txt).
- goldens: zig build test -Dbless rewrites tests/golden/*.txt; ctl --launch --headless
  --arg --bless @tests/live/golden.txt rewrites the images and captures (--arg --capture:
  only captures whose image still matches). Look at the diff first. Image red with the
  capture same is a renderer change, a capture diff (fields named) a game change.

zig rules: comptime first; MultiArrayList for hot data; file structs: a file is the type
(one or a few responsibilities, its state and functions together) wherever it costs no
performance; a huge x.zig splits into x.zig plus an x/ folder beside it with its inner
files (rules.txt, the user 2026-12-04), inside its system folder (layout above); analysis is
lazy: a test must reference code for it to compile (refAllDecls in tools).
sources stay what a human edits (png sheets, txt grids, zig recipes; the user 2026-12-05):
never replace them with a lower form for build speed, never commit or hand sync a derived
form. A derived form exists only as a zig build run step output in .zig-cache (as
colors.bin, menu.bin, sfx.adpcm: addFileArg inputs, addDepFileOutputArg for files a tool
finds itself), rebuilt by the cache on change. A slow comptime moves to a host tool that
runs the same zig source natively (sounds module shared by tools/sfx.zig), never to a new
format. Measure first: zig build --time-report (webui on loopback).

verify (the user 2026-12-05, permanent): every logic change, mine and every sub session's,
is verified per playbooks/verify.txt before it counts as done: lean wherever zig tests do
not hold (unbounded input), the explorer or comptime only for finite logic walked whole;
the main session checks each sub session's verify before the merge.

play: zig build run is a debug build (vulkan validation layers on, safety checks); the user
always plays zig build run -Doptimize=ReleaseFast (kb/perf.txt build time decisions).

gates (all green before done): zig run agent/tools/heavy.zig -- zig run agent/tools/gate.zig
- runs in parallel: zig build install test-quick (no check: install does the same analysis),
  zig fmt --check, linecap, the tests of changed agent tools, lake build (proofs/); then
  the lean vectors check, the headless golden run and its replay when src, assets or
  tests changed.
- every test only in the commit hook (the user 2026-12-07): .githooks/pre-commit runs gate
  --gpu --full (zig build test: test-quick plus the explorer in three shards and the
  exhaustive walks optimized), skipped when the tree is unchanged since a full green; on with
  git config core.hooksPath .githooks. A test walking every state calls
  src/game/dev/exhaustive.zig optimized_only() and its name starts "exhaustive: " (kb/perf.txt
  gate 2026-12-07: one such test in debug was 665 s of a 13 min gate).
- the build step is one plain full build (kb/perf.txt compile loop: analysis was the whole
  cost; since bin-reps 2026-12-06 sema is about 3 s, a debug edit 3 s, a release fast edit
  20 s (llvm), a map edit 3 s debug, 22 s release fast (map-native); -fincremental only helps inside
  one running watcher, never across two
  zig build runs, so the gate has no incremental mode). Dev loop, one terminal per checkout:
  zig run agent/tools/heavy.zig -- zig build install -fincremental --watch --cache-dir
  .zig-cache-watch   (an edit is rebuilt in 0.2 s, a map.zig edit in 2 s, both before
  bin-reps and map-native: not re-measured; the watcher has its
  own cache, so ctl --launch and the gate never race it; both write ./rpg, so do not run a
  golden run while an edit is rebuilding). A game compile of many minutes is a regression:
  time it alone with -fno-emit-bin.
- --gpu after render changes: also the gpu live tests: look, day_fx, motion, light_fx,
  weather, sword, robot, particles, menu, cards, all ctl --offscreen on the real gpu (no
  window, 1280x720, a cpu slot each) in parallel. If the gpu is unwell, run them with
  --headless and say so. A window run (--float) only for the user's eyes; same_frame (a
  window once, then offscreen) proves both draw the same pixels.
- in a lane (a linked worktree) it runs the quick set by itself: zig build check test-quick
  only when compiled files changed, fmt, linecap, work lint, changed tool tests, lake only on
  proofs/ or tests/vectors/, px structure only on menu.png or px; no golden (--full runs all,
  on purpose only). Main runs one gate per merge batch (the user 2026-12-06: no more hours of
  queues).
- prints one line per step and the tail of a failure; green writes the stamp the Stop
  hook checks. Over budget (budgets.json): a debt entry by itself.
- ctl --launch takes the gpu slot itself for a window (--float), a cpu slot for --headless
  and --offscreen.
- never run tests/live/stress.txt or big stress loads unless the user asks (a heavy run
  crashed the user's system, 2026-11-28).

hooks (.claude/settings.json, agent/tools/hook.zig): SessionStart prints work tree --short,
debt and the last done lines and brings up the board; PostToolUse notes slow Bash calls as debt;
Stop sends the agent back once per tree state when code changed and the gate has not
passed on it.
  Stop also sends the agent back while a review page on disk has no open.json entry (a
  running job's own page excepted: the user 2026-12-05, pages were forgotten).

tools (zig run agent/tools/<tool>.zig -- ..., test: zig test agent/tools/<tool>.zig):
- heavy: [--gpu] <cmd> [args...]: runs a heavy step (zig build, gate, blender, game run,
  firefox) in one of 8 cpu slots (flocks /tmp/rpg-heavy.lock, -2 to -8; a new one waits
  while under 8 GB are free), --gpu also in the
  gpu slot /tmp/rpg-gpu.lock (one game window at a time); waits polling, passes the exit
  code; a new slot also waits while a game window runs (an rpg process with no --headless
  and no RPG_OFFSCREEN in its environment, read from /proc: the user's play counts, though
  it holds no slot); ctl and judge take slots themselves and see what heavy holds (RPG_HEAVY_HELD).
  Per held slot it writes <lock dir>/rpg-heavy-slot-<cpuN|gpu>.txt (pid, started, lane, cmd;
  gone at release) and tees the command's output (no tty then) to the first slot's .log, last 64 KB.
- decls: [--max-ms n] [--top n]: the rpg compile alone with --time-report (its own cache
  .zig-cache-decls), the slowest decls; exit 1 when one passes 2000 ms (a gate step).
- perf: check|bless|show [--mode fast|debug] [--runs N]: builds both modes, runs the
  tests/perf scenes (ctl perf), compares to tests/perf/baseline.txt; gate --perf runs it.
- gate: above. debt: <secs> <cmd>, notes a slow run by hand.
- review: <dir> [port]: serves a dir on 127.0.0.1 (a path ending in / lists its subdirs);
  the hook runs it for ../rpg-review on 47319 (every review page) and agent/ on 47320
  (the board); pages from agent/review/ (playbooks/review.txt). /slots/ lists the live heavy
  status files, /slots/rpg-heavy-slot-<slot>.log serves a slot's output tail (Range).
- board: agent/board/index.html (127.0.0.1:47320/board/index.html): every running crew
  job's chat live (a pane each from its run.jsonl, Range polled each second, review.zig
  answers 206; crew passes --include-partial-messages so text and thinking grow from deltas;
  a now line per pane: running tool and age, thinking or writing, amber past 3 min silent;
  bar: turns, tokens, model), a strip of the 8 cpu and the gpu slots under the header (a card
  per busy slot: lane, command, age; click opens its output tail, 2 s poll of /slots/),
  open.json as the leveled tree (columns A, B, ... then postponed, a card per entry, review
  pages as links) and done.jsonl's newest lines; it only reads them. The SessionStart hook
  opens it once when it was down.
- work: lint | fmt | tree [--short] | done <id> <how> (a judged entry names "next: <id>" or
  "nothing to build") | now | watch: the worklog (status
  below); levels are computed from after lists, the board computes them too
  (work_levels.json is the shared test vector); watch prints a line per entry change.
- crew: <job dir> [--opus] [--usd n] [--turns n] [--tools a,b] [--lane name] [--entry id]:
  --lane makes the worktree from HEAD and runs there with lane caps, --entry marks it
  running; a headless claude for one
  job (a sub session), task.txt in, result.txt + meta.txt out, run.jsonl (stream-json, board
  only; playbooks/next.txt crew:
  the protocol); no cost cap unless --usd; crew check: running jobs (age, last event,
  run.jsonl size) or lost; crew watch [min]: a line per job start, end, loss or silence; crew judge
  <cases> <template> <run dir> [--set s] [--batch k] [--score]: the art judge over cases,
  both orders, scored against the user (playbooks/art.txt step 4, agent/crew/judge.txt).
- refsound: search <words> | fetch: real cc0 recordings to study (freesound api, the
  user's token in ~/.config/rpg/freesound.token, never printed); manifest
  agent/reference/sounds.txt (committed), files agent/reference/sounds/ (ignored).
- kitframes: [names...]: the blender kit frames px page reads (r_<name>.txt, vampire looks,
  werewolf levels) into agent/reference/kitframes (ignored); run under heavy.zig.
- linecap: lines over 100 cols, markdown in agent docs; exit 1 on hits.
- layers: src/game imports run one way by folder rank (kb/design.txt game folders); a gate
  step, exit 1 on an import above its rank.
- ctl: <socket> <cmd|@file>... drives rpg --ctl; --launch [--float|--headless]
  [--offscreen] [--size WxH] [--arg x] builds (zig build install), starts the game paused,
  checks exit and validation log (playbooks/play-test.txt). --offscreen: the real gpu, no
  window (RPG_OFFSCREEN: own images, no surface or swap chain), a cpu slot only.
  debug [on|off|all|actors|world]: the debug
  view (F3 in game; boxes, senses, states) for shots with boxes on (kb/debug-view.txt).
- px (zig build px -- <cmd>): pixel art on assets/sheet.png: get put view lint turn
  shape synth elevate film grade compose smear blade pose rot outline grow bladespec font
  rakespec raster rasterize free shots pair diff churn page structure (playbooks/pixel-art.txt,
  art.txt, 3d-pixel.txt). structure: islands and seams of a png region; naming wood colors adds
  the botany checks (hole, pole, tip: agent/tools/raster/botany.zig, also in every px raster
  render with bark); the gate runs it on the tree (assets/menu.png rows 0 to 470).
  page <grid dir> <out dir> [name ...]: the review strips s_<name>.txt of the forms kits from
  the blender kit frames r_<name>.txt (px view makes the png).
  churn <strip --cell WxH | frames... | sheet --rect x,y,w,h --frames N | --refs>: changed px per
  frame step of a cycle, min, median, max; pass or over (exit 1) against the median of the
  reference cycles (kb/churn-refs.txt; numbers kb/art-grading.txt; playbooks/art.txt motion).
- loud (zig build loud -- <file.raw> <rate> <channels> [secs]): rms, peak, silence, lufs,
  clicks. listen (zig build listen [-- <dir>]): tests/listen/*.txt as wav clips (kb/audio.txt).
- same_frame: the offscreen frame equals the window's, pixel for pixel (tests/live/
  same_frame.txt, a window once; --driver <icd json> for another vulkan driver).
- lane (zig build lane -- <status|merge> <worktree>, from the main checkout): merges a lane
  (playbooks/lanes.txt; open.json by entry id); status writes nothing, merge exits 1 on
  conflicts.
- flora (zig build flora -- <cmd>): patch | spikes | bend | front: flower patches from the
  user's heads, tall plant cells, as px grids (agent/temp/art/flora/recipe.txt builds every flora
  grid, sheet.txt places them).
- blender: agent/temp/blender/export.py + one module per character (playbooks/3d-pixel.txt).
- px drift [check] | mark <asset>... | rect <asset> <sheet|menu> <tx> <ty> <w> <h>: the art
  working files (agent/temp/art per asset, agent/temp/blender) feed pngs that stay the source;
  agent/temp/drift.txt holds each asset's tiles and their hash at its last paste, drift lists
  the assets changed since (hand edits: px patch before a rerun). Rasterize stamps its own.

status (agent/):
- open.json, the worklog (the user 2026-12-05/06): only entries, each with id, title (70
  chars), state, at (YYYY-MM-DD HH:MM, set when made or its state changed), after (ids it
  waits on), at most 3 notes (90 chars); page (state review), job (running), lane,
  postponed (a reason), est (estimated minutes as a lane: ready and idea sort shortest first,
  the user 2026-12-07). States: idea, ready, running, review (a page waits on the user's
  look), play (a taste test to play), waits (a question in notes). Level A = after empty:
  startable now, in parallel; done entries leave with work done, so B becomes A by itself.
  Every level holds only startable work (the user 2026-12-06): review, play and waits
  entries keep after empty (lint), work never waits: it lists the question entry in after.
  The board colors each state its own way.
  Sorted by level, then review, play, waits, running, ready, idea, then time. Noticed items
  and milestones are entries; no other sections. Edit it by hand, then work fmt; the gate
  runs work lint.
- done.jsonl: one finished entry a line (at, id, title, how: merged lane x, answered,
  built in main, dropped), the newest 100; details live in commit messages, whys in the kb.
- debt.json: slow runtimes (written by debt.zig) and shortcuts. budgets.json: seconds per
  command prefix before it is debt (first match wins; tight on purpose: slow is debt, also
  in tooling; a run beside a build shares the cpu: confirm a new slow entry alone).
- taste.txt: the user's verdicts in their words (text: quotes).
- json files are pretty printed, one field a line, so diffs and lane merges stay small.

playbooks: next (the self-planning loop, crew), art (every visual, the judge, guards),
3d-pixel, pixel-art (sheet facts, normals, elevation), sound, verify (explorer, lean,
fuzz), ideas, play-test, zig-upgrade.

kb: lean, design (the user's decisions, hard rules), directions, references (picks per asset
from agent/reference, its catalog.txt per sheet), art-plan, art-tools (used and
outside tools, critique methods, audio tools), art-grading, pixel-craft, 3d-pixel, mocap,
morphs, creatures, ambience-plan, inspiration, sfx-design, sfx-refs (measured real
recordings from agent/reference/sounds), audio, particles, ui, pad (glfw
gamepad facts, the numbers), perf, testing, debug-view, zig-0.17, zig-spirv.
