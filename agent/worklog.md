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

## 2026-11-29 forest edge, cape on all roll frames, albedo target gone
done:
- south forest: every other row one tile over, each tree nudged a few px (hash per spot)
- cape on roll frames 1 2 5 14 15 16 (small center mass on the tumbles, a fold band on the
  flip, edges on the recovery); orphans back to 67
- albedo target removed: the scene pass writes only the gbuf, the light pass shows the
  clear palette index (push flags bits 8..11) where nothing is drawn; bindings 5 gbuf, 6
  shadow map
- game `--width`/`--height`; `ctl --size` passes them (hidden windows never get resized)
why:
- the light pass already rebuilt every covered color from the index: the albedo write and
  read were dead weight

## 2026-11-29 sound wish
- the user wants immersion and detail in sound; cicadas in waves, not constant (open.md)

## 2026-11-29 terrain height: plateau shadows
done:
- material texels 16 bit (normal | height << 5 | elevation << 7), elevation from the new
  `assets/elevation.png` (red = art px above the ground point)
- scene pass writes the elevation as the lift of map pixels; gbuf `ground` bit (map, flat
  sprites) drives the night stipple instead of lift 0
- terrain blocks: `world.terrain_blocks` turns placed stamps into per column blocks (feet
  rows, top) once at start; they ride the sprite stream with `Size.block`, invisible in the
  scene pass, the shadow pass sweeps the footprint along the sun (`sun.block_lift`)
- `px elevate`: per column south face from the bottom, top up to the outside ground (flood
  fill that closes ramp gaps), side walls and ramps via the stamp's usual face height, one
  feet row per face; all 6 plateau stamps elevated (faces 11-75 px)
- live check in day_fx (17.3% vs 8.3% without terrain); gpu 0.064 ms
why:
- the user chose full terrain height over cliff foot casters (2026-11-29)
- per pixel elevation in the sheet, not per tile: cliff faces sit inside tiles and heights
  differ per plateau
- cliff faces skip their own block (same feet row) like sprite fronts skip their own
  shadow: otherwise every south face is dark all day (the sun's shadow always points south)
- blocks at runtime: deriving them at comptime ran for minutes

## 2026-11-29 cicadas
done:
- three chip cicada calls in `sfx.zig` (min-min, abura, higurashi), tremolo from volume
  ramped pieces (`sfx.tremolo`), recipes in kb/sfx-design.md
- `ambience.cicada`: choruses per 30 s window (45%), 2-5 calls, min-min/abura 8-16.5 h,
  higurashi at dawn and dusk, none at night; tests for choruses, quiet stretches, no
  overlap, call length, no silence inside a call (the abura swell first started at 0)
why:
- the user wants cicadas in waves, not constant, like summer in japanese anime

## 2026-11-29 sound by place and distance
done:
- per sound gain: `Audio.play(samples, gain)`, `Mixer.gain` per voice; the sim keeps
  `Game.gain` next to `Game.sounds`
- world `water_dist` grid (tiles, chebyshev) instead of a near flag; cable distance in px;
  forest distance from the map edge band
- ambience returns `Heard` (set + gains): water, cable hum and sparks fade with distance;
  new frogs (pond, evening and night), woodpecker (forest, day), owl (forest, night)
why:
- the user wants immersion and detail in sound; distance falloff makes places audible
  before they are seen

## 2026-11-29 stereo
done:
- alsa opened in stereo; `Mixer` pans each voice (balance law), low pass per side, the echo
  from the middle back on both; `Audio.play(samples, gain, pan)`
- sim pans: `sfx.pan_of(dx)` (140 px to the widest, 0.8 of a side); pond and cable from
  their nearest point (world `water` points replace the distance grid), forest from its
  side, thrown things where they land, birds, crickets and cicada choruses from a fixed
  side per call or chorus
why:
- the user picked stereo as the next immersion step (2026-11-29); balance law keeps the
  middle as loud as the old mono mix

## 2026-11-29 weather
done:
- `weather.zig`: a spell per day from its number (50% clear, rain 20, storm 8, fog 12 in the
  morning, windy 10; 2-6 h, 1 h fades), sky dim and gray, sun hidden, lightning windows,
  thunder delayed 0.4-2.5 s by distance; `Game.day`, `weather_forced`, ctl `weather`
- rain: flat drop sprites (two streaks a tile) over the view, splashes on the ground, art at
  sheet (5..7, 59); storms pour 1.6x
- renderer: `Frame.fog`, `Frame.gust` in push flags (bits 12..15, 5..7); fog = dithered
  haze pixels in snow ramped to the light level, thin near the player, thick at the edges;
  gusts scale the sway
- sound: rain beds (1.2 s, one a second, overlapping), drips, thunder near and far, gale
  bed, wet steps; rain hushes birds, cicadas, crickets, woodpecker and brings out frogs;
  fog muffles the ambience 40%
- tests: schedule, light, flashes and thunder, weather sounds, rain sprites; live
  tests/live/weather.txt
why:
- the user chose all four kinds, random spells, look and sound only (2026-11-29)
- fog by ramping colors up shifted green to yellow (washed sandy); a dithered haze color
  reads as fog in the palette
- rain dim set so the sky stays in the one step darker band (0.3 put storms two steps down)

## 2026-11-29 wet ground, puddles, leaves
done:
- `Game.wetness`: soaks up in 10 s of rain, dries over 2 game hours; wet steps follow it
- world puddle spots: one free road tile in 9, each fills at its own wetness (0.25..0.9);
  puddle art reflects the sky (blue rim, sky inside, snow glints, shimmer sparkles)
- leaves (green and rust, flip to tumble) fly with the rain's drift in windy spells
- art at sheet (8..10, 59); tests for wetness, puddle spots, puddles and leaves
why:
- navy puddles read as holes in the road; sky colors read as water

## 2026-11-29 the rusty sword
done:
- `Player`: attack mode (wind up 5, out 6, recover 10 ticks, a half px lunge while out),
  `sword_box`, roll i-frames (`invulnerable`); F or J (`Action.attack`, keys f and j)
- `Game`: stamina (swing 20, roll 25, rest 40 ticks, 1.2 a tick back, empty = nothing
  starts + huff), `strike` (dummy once a swing, bushes, pots), hit stop 3 ticks, view shake
  6 ticks of 1 px; straw bits (`BitKind`); ctl state shows `stamina=`
- world: training dummy at 44,28 (foot tile solid)
- art: swing overlays (2x2, wind up, slash smear, follow through, recover; right drawn by
  script, down/up turned, left mirrored) at row 63; dummy stand/lean, straw, stamina bar
  segments at row 59
- sounds: swing whoosh, thwack, huff; live tests/live/sword.txt
why:
- the user chose sword, stamina, roll i-frames, subtle hit stop and shake, a dummy
  (2026-11-29); effect sprites larger than the body as planned in kb/design.md

## 2026-11-29 swing poses, sparks on rocks
done:
- swing body frames (wind up, strike, follow through) per direction at sheet (24..35, 63),
  derived from the idle and stride frames: the head leans back, then forward into the step;
  `art.player.swing`, `Player.frame` picks them by phase
- the blade on a rock: glowing spark bits (`BitKind.spark`, art at 19,59), a metal clink,
  a 2 tick hold, once a swing; tests
why:
- a cape flare by pixel shifting broke the ink outline; dropped for the second stride frame

## 2026-11-29 rogue robots
done:
- `robots.zig` (SoA, max 8): patrol near home, spot at 72 px (beep), chase, wind up 26
  ticks (eye blazes and lights the ground, servo whine; aim follows half of it), lunge 10
  ticks at 2.6 px, recover 34 ticks open; a sword hit staggers and breaks a wind up, 4 put
  one down (sparks, power down, every other drops a soda); reset at home when the player is
  20 tiles away
- `Game`: `machines` (a lunge costs a full heart unless i-frames or blink), robots in
  `strike` once a swing each, shared `hurt`; 4 homes by the wrecks in the west
- art: robot frames at sheet (5..9, 61), the eye in glowing colors; sounds: beep, whine,
  lunge, clank, power down; tests in robots.zig and Game.zig; live tests/live/robot.txt
why:
- the user chose rogue robots, souls-light, a few by the wrecks (2026-11-29)
- aim locks halfway through the wind up: dodgeable by a roll or a late step, not by
  walking away early
