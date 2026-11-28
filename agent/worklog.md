# worklog

Append only history (newest last): `## YYYY-MM-DD title`, `done:`, `why:`. Open items live in
`open.md`. Older entries: `worklog-archive/`.

## 2026-11-28 open.md instead of carried open lists

done:
- open items moved to `agent/open.md` (edited in place, done items deleted); this file only
  appends short history, read never as routine; 796 lines of history archived to
  `worklog-archive/2026-11.md`; the code-dev skill, CLAUDE.md and README follow
why:
- user: carrying done items forward in every entry wasted credits; a generic fix in the skill

## 2026-11-29 px shape, a 5x4 house

done:
- `px shape`: shape specs (material, pattern, facing; rect, poly, ellipse) shaded from the
  user's material ramps by normal against the upper left light, patterns (shingles, planks,
  bricks, stones, leaves, noise), seams where materials meet, ink outline
- the cottage redone from `agent/art/house.txt` at 5x4 tiles (walls solid, door in the
  bottom middle), moved to 23,14 with its garden (the plateau took the old spot)
why:
- the local pipeline lives in px (zig, shared palette and lint) instead of aseprite lua:
  same result without a second tool chain; aseprite stays for touch ups

## background test windows, night stipple
- `ctl --launch --float` puts the game (title `rpg-test`, new `--title` option) on the hidden
  i3 workspace `rpg-tests` and gives focus back; `--visible` shows it; `shot <path>` writes
  the last probed frame as ppm
- the light pass stipples band edges only where lights or sun add to the night sky; plain
  night ambient sat near a ramp step and stippled the whole ground at 0-2 h
why:
- the user wants test runs fully in the background without losing focus
- dusk sun shadows were a navy checker for the same reason; now solid dark green. look and
  day_fx edge limits moved with measured values (0.255, 0.598)
