# play-test: drive the running game, read state on demand

The game listens on a unix socket when started with `--ctl <path>`. Every command gets
exactly one reply line, so you pull only the data you ask for, when you ask. No screenshots.
Protocol reference: header of `src/game/control.zig`.

## 0. one command for a whole live run

```sh
zig run agent/tools/ctl.zig -- --launch --float @tests/scenarios/tour.txt
zig run agent/tools/ctl.zig -- --launch --float @tests/live/look.txt
```

Starts the game with its own socket and log, floats it on i3, runs the commands, quits, and
prints `live: failed= exit_ok= validation= log=`; exit 1 on any problem. Use the manual steps
below only for interactive sessions.

## 1. start, visible for the user, floating on i3

```sh
pkill -x rpg     # a leftover instance would answer on the socket and catch the i3 rule
rm -f /tmp/rpg-ctl.sock
./rpg --ctl /tmp/rpg-ctl.sock > /tmp/rpg.log 2>&1 &     # or run_in_background
for i in $(seq 50); do i3-msg -t get_tree | grep -q '"name":"RPG"' && break; sleep 0.1; done
i3-msg -q '[title="^RPG$"] floating enable, resize set 1280 720, move position center'
```

- `i3-msg` reports success even when nothing matches, hence the wait on the tree.
- Window handling lives here, not in game code. Other window managers: skip the i3 lines.
- Never `pkill -f rpg...`: it matches the shell running the command and kills it.

## 2. drive it

```sh
zig run agent/tools/ctl.zig -- /tmp/rpg-ctl.sock pause "hold right run" "step 60" release
```

- `pause` first: ticks then only advance by `step`, so results are exact and repeatable.
- `step n` runs n ticks in real time (60 per second, the user can watch) and replies with
  the state line when done. Keep n small enough to stay in the tool timeout.
- `tap roll` presses for exactly one tick. `tp tx ty` moves the player to a tile.
  `clock 21` sets the time of day (night shows sunflower glows, water glints; the lantern
  only burns in hand: `give lantern`).
- `probe` copies the next frame back and replies with numbers about it: `palette=` (% on
  the palette), `luma=` `center=` `edge=` (brightness), `diff=` (% changed since the last
  probe), `flicker=` (% changed and changed back over the last three probes at the same
  world spot: probe 1 tick apart to catch jitter), `gpu_ms=`. `expect` checks these too. This is how to test the look without
  screenshots; frame checks live in `tests/live/`.
- `stress <sprites> <lights>` adds render load for measuring; `--size 2560x1440` on
  `--launch --float` for a big window. Results go to `agent/kb/perf.md`.
- `expect mode=run x>700` checks fields of the state line (`=` exact text, `<` `>` numbers;
  the state prints 0.1 px, so bound numbers with that margin). Replies `ok` or `fail ...`.
- Scenario files (`tests/scenarios/*.txt`) run headless in `zig build test` and live:
  `zig run agent/tools/ctl.zig -- /tmp/rpg-ctl.sock @tests/scenarios/tour.txt` (exit 1 on a
  fail). Write a new behavior as a scenario first, then show it live.
- The keyboard still works while the socket is open; if a state looks off, ask whether the
  user pressed keys.

## 3. check and finish

- Compare the state line against expectations: px per tick walk 1, run 1.75, roll 2.5 for
  27 ticks (`src/game/Player.zig`). `view` is in art px: 180 high, width from the aspect.
- `i3-msg -q '[title="^RPG$"] resize set 900 700'` mid session tests swapchain recreation.
- `quit` closes the game; `pgrep -x rpg` must find nothing after a second. Scan the log:
  `grep -c 'VUID\|spirv-val' /tmp/rpg.log` must print 0.
