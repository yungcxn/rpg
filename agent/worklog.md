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

## 2026-11-29 user verdict on the agent's art
- the user: animations and ideas are horrible, style fit is okay; the agent needs more
  advanced skills or tools before proceeding, then overhauls its own work (open.md, first)
- the user: art and animation are the visual core; much time and detail, a complete
  framework for sprite generation, detailed work and verification/grading first

## 2026-11-29 art framework and overhaul of the agent's art
done:
- framework: `px film` (frames, onion skin, 2x/1x on grass), `px grade` (grade.zig:
  outline, specks, orphans, pillow vs lit, contrast, solidity, jaggies, volume drift, stiff
  or popping frames; limits calibrated on the user's sprites; anim/props/fx), `px compose`
  (layers as the game stacks them), `px smear` (slash crescents), `px rot` (rotsprite),
  `px outline`; kb/pixel-craft.md (research with sources), kb/art-grading.md,
  playbooks/animation.md (brief, silhouettes, draw, check, unanchored critic)
- swing: 4 hand drawn body poses per direction (crouched wind up with the blade raised,
  lunge with stride and arm out and cape flaring, follow through, recover; left mirrored
  with the user's cape shading) and 3x3 overlays per phase (raised blade, full crescent
  smear, smear eroding from the tail, wisps, lowered blade), 5 phases from
  `Player.swing_phase`, the blade glows at night; old 2x2 overlays cleared
- robot: dome bot with a visor lens, 11 frames (walk 4 with a lagging antenna, alert,
  squinting wind up 2, stretched lunge with speed lines, slumped recover with steam,
  stagger with a white lens flash, a wreck that stays until reset) at row 41
- dummy: straw man with a painted target, stand / lean / swing back past upright; straw,
  spark at row 42; stamina gauge from the user's own capsule pieces (sheet 0,25) piece by
  piece (10 pieces)
- weather: 3 frame splash (crown, ring, breaking ring), 2 irregular puddles, leaves tumble
  in 4 frames (green, rust) at row 43
- rolls: up/down tumbles restored to the user's frames (tan soles), side tuck ball redrawn
  as a curled figure with a cape shell in 4 lossless turns
- props: cottage (3/4 hip roof with staggered shingles and moss, timber posts, curtained
  windows that glow at night, no glowing specks on walls), car in 3/4 (roof, glass, side,
  flat tyres, rust, grass), vending machine with top and side faces and shelves, round
  stone well, rock, bush and bramble shaded by form
- frame probe: pixels fixed on screen over three frames (hud) no longer count as flicker
why:
- the user: the agent's animation was horrible; numbers catch technique, not ideas, so
  every piece went through film + grade + a written rubric, and a fresh critic at the end
- the stamina capsule pieces are the user's own art (unused at 0,25): better than a new bar
- up/down tumbles: a cape on a ball seen end on read as blobs or a headband in every
  attempt; the user's frames stay clean, the side ball carries the cape
- a fresh critic (subagent, images only) scored the batch; fixed after it: dummy recolored
  as burlap with a real lean (upper body turns on the post), house walls shaded and
  chimney capped, bush in lobes, bramble with thorns, car front cleaned, robot wreck,
  the up swing arm hidden behind the head

## 2026-11-29 art overhaul: second batch of props
done:
- fence as 3 pieces (left end, middle, right end at 7..9,55: a post per tile, rails join
  them; `objects.post` gone, `world.fence` picks the piece); ledge from the user's ring
  cliff (13..15,2) with capped ends; bridge with beams, boards, end posts and a shadow on
  the water; streetlamp (roof, glass that glows, collar, plinth); power pole (darker
  wood, crossarm, insulators, dangling wire, pegs, warning plate); cable (blue sheen,
  frayed copper, sparks); dish (concave bowl lit from inside, struts, feed with a glowing
  led, pedestal); sign, pot, mushrooms (amanita, glowing spots); lobed shallow puddle in
  the pond's colors
- robot wind-up light: radius 26 -> 18, warm white -> orange (a pool under the robot,
  not a lamp sized field)
- grades (props): dish, pot, mushrooms 100, sign, pole 92, lamp 90; fence 82 (rails open
  at tile edges by design), cable 64 (single px sparks, fx)
why:
- foot tufts were the agent's habit, the user's sprites have none and the grader reads
  them as a broken outline: dropped where they cost points
- the cable's navy sheen tripped the baked shadow guard: blue instead
- firefly kept: a 3 px glow, nothing to draw
- effects' short flat shadow left: hiding it needs a sprite bit in the engine (user call)

## 2026-11-29 combat: readable sword, flinch, lunges that land
done:
- sword overlays redrawn (rows 65-73): blade 11 px + guard + grip, snow edge, sky body,
  two rust flecks, outlined; the hilt sits in the body pose's hand; one crescent on the
  slash only (`Wyyb`, widest at the blade, tapering to the tail); contact, follow
  through and recover are the blade alone (held extension, no smear). overlay px, hand
  and blade angle per phase (0 right, clockwise):
  right (18,25) -120 | (30,28) -15 smear c(28,27) r15 -125..-15 | (30,30) 35 |
  (29,32) 55 | (27,32) 80; down (17,24) -140 | (28,33) 75 smear c(25,30) r16 185..75 |
  (29,35) 35 | (29,35) 20 | (21,34) 100; up (30,22) 25 | (24,14) -120 smear c(25,20)
  r15 10..-120 | (16,19) -165 | (16,19) -175 | (17,32) 150
- hurt poses (0..3,63) from the user's idle frames: eyes shut, head jolted (up, or back on
  the sides), down mouth open; `Player.flinching` while the knock push is over 0.2
  (about 12 ticks), then the blink
- a hit breaks a swing (`Game.hurt`); a landed lunge stops (`Robots.landed`): recover at
  once with a rebound (half the lunge speed, fading), instead of sliding through
why:
- in play the old smear read as a scythe band of flat sky, the blade as a 9 px stick, and
  the robot passed through an unmoved player; research (kb/pixel-craft.md): one smear
  frame, head wide tail narrow, no smear on follow through, held extension
- swing cancel on a hit: a flinch with the blade still out looked broken; the user's call
  if swings should be armored instead

## 2026-11-29 combat: critic pass
done:
- fresh critic (images only) scored swings 2-3/5 (body barely takes part), hurt 1/5,
  robot 3-4/5; fixed: slash frame 45 deg short of the target and contact on it, the lunge
  body held through contact (`swing_body` 0,1,1,2,3), recover blade at the outer hip
  instead of between the legs, smears centered on the hand (end at the tip), one rust
  fleck; wind up bodies lean 1 px (side away from the target, down toward the blade)
- hurt: squint (eye white to skin, a dark brow px) instead of black sockets, side heads
  2 px back; white flash poses (4..7,63) while the knock push is over 2.0 (2-3 ticks)
- robot: walk and alert legs two 2 px legs (far one dark) instead of 1 px bars, recover
  steam one puff, wreck debris px gone
- sword specs now (overlay px hand, blade angle; smear center = hand, r 14):
  right (17,25) -120 | (30,28) -45 smear -150..-45 | (30,28) 0 | (29,32) 30 | (28,32) 60;
  down (16,24) -140 | (28,33) 135 smear 215..135 | (28,33) 90 | (29,35) 40 | (21,34) 135;
  up (30,22) 25 | (24,14) -45 smear 30..-45 | (24,14) -100 | (16,19) -160 | (17,32) 140
why:
- critic claims rejected: smear off palette (the build enforces the palette, the film
  scale made it look smooth); dithered light halo (engine light style for every light)

## 2026-11-29 combat: body redraws, second critic pass
done:
- up slash body: a real raised arm beside the head (2 px skin, sleeve, 3 px fist, outlined)
  instead of a 1 px stick; hand at overlay (28,14)
- down lunge body steps 1 px toward the viewer; down recover body = follow body (hand on
  the right, the arc no longer reverses); wind ups (right, left, up) crouch 1 px
- second critic: right swing 4/5 on most points; fixed: blades kept inside the 48 px canvas
  (`len` per frame), down contact blade at 70 deg off the hip, smear as a 5 px band
  narrowing only to 35 % at the tail (no sickle hook), flash frames are clean silhouettes
  (inner outline px white), robot alert legs apart
- specs now: right (17,26) -120 | (30,28) -45 smear -140..-45 | (30,28) 0 | (29,32) 30 |
  (28,32) 60; down (16,24) -140 | (28,34) 135 smear 215..135 | (28,34) 70 len 10 |
  (29,35) 40 | (29,34) 65 len 9; up (30,23) 25 | (28,14) -45 smear 30..-45 |
  (28,14) -100 len 9 | (16,19) -160 | (17,32) 140
why:
- a full fan smear (8 px) read as a blue shield over the head: the band stays 5 px
- critic claim rejected: robot walk has no bob (frames 2 and 4 sit 1 px lower)

## 2026-11-29 combat: last critic leftovers
done:
- robot lunge one row lower (squashed) with the antenna trailing; wreck darker by one ramp
  step, cracked shell, top bumps gone, antenna lying beside it, a smoke puff
- hurt down and up: feet spread 1 px each way (flash poses too)
- all gates green, all 7 live tests pass (motion included)
why:
- the critic read the wreck as a robot lying on its side and the bumps as ears

## 2026-11-29 plateau shadows: soft edges, sloped ramps, sword shadow
done:
- px elevate: 1-3 px holes in rows filled; ramps sloped (raised grass in runs of 8+ px next
  to unraised ground or the stamp edge is a mouth, lift rises straight inward over 2 face
  heights); all six plateau stamps regenerated (only the ramps stamp changed visibly)
- world.terrain_blocks: per column a height per footprint row (inner gaps closed with the
  lower side), runs of equal height are blocks (211 blocks)
- soft sun shadows: shadow map green = nearest caster point (`sun.near`, max blend);
  light pass searches 9 taps at the widest penumbra, spreads 9 taps by distance to that
  caster (`sun.penumbra`, 0.08 px per px, max 6), ground and faces stipple the coverage
  with the 4x4 bayer, standing sprites take the fraction
- max_lift 64 -> 80 (plateau 5 is 75 high: keys clamped, faces above 64 never shaded),
  shadow margin 200
- Size/Quad `feet_up` (quad w/h_px u12 -> u10, sprites <= 63 tiles asserted): the sword
  overlay stands on the player's feet row, throws a full shadow, lit as standing
why:
- the user picked all three (hard face diagonals, blocky ground shadows, ramp walls);
  the diagonals were physically right (forest / protrusion shadows climbing the wall),
  only their hard edge was wrong
- ramp mouth needs a run: rim tufts open to the ground are 1-3 px; a bfs from the mouth
  flared into the top behind the faces, straight walks do not
- rain keeps its flat short shadow (mid-air drops have no real shadow worth drawing)

## 2026-11-29 combat core: move table, buffer, chain, charge, parry and riposte
done:
- `src/game/combat.zig`: moves as a comptime table (light1-3, heavy, charge, charged,
  roll_attack, sprint_attack, riposte, parry), windows checked by tests
- Player: one buffered press (10 ticks), chains at `chain_from`, roll / parry cancel at
  `cancel_from`, held light turns into the charge at the end of its wind up, roll attack
  within 6 ticks of a roll, sprint attack after 20 run ticks, riposte when a parried
  robot is in reach; reports `started` and `spend` (charge pays only the difference)
- Game: press from key edges (roll > parry > heavy > light), damage per move, parry
  turns a lunge into an open robot (clink, sparks, 5 tick hold), clean parry ends at once
- robots: `.open` state, `parried`, `hit` takes damage; keys r k c l in the engine
- tests: combat table, Player chain / buffer / cancel / charge / roll+sprint attack /
  riposte, Game parry+riposte, early parry, chain stamina, heavy key; scenario combat.txt
why:
- the user: hold to charge plus r/k heavy, j k l + f r c, comptime table, placeholders
- a clean parry ending at once: its 18 tick recovery ate a third of the open window
- live motion.txt tripped once more on the first standing flicker check (open.md)

## 2026-11-29 px blade and px pose (roadmap step 3)
done:
- `px blade <spec>`: sword overlays from `agent/art/sword_{right,down,up}.txt` (hand,
  angle, length, band smear per frame); `draw.blade` and a `tail` (band) profile in
  `draw.smear` (f64); regenerates all 15 sheet overlays pixel for pixel (python scratch
  retired, the shortcut is gone)
- `agent/tools/bvh.zig`: bvh parse, forward kinematics, facing from the hips, projection
  into the 48 px overlay canvas; `px pose` prints stick figure guides and blade lines
- kb/mocap.md (cmu source, license, bvh notes)
why:
- the user: cmu mocap, guides plus blade numbers
- python round() rounds halves to even; `half_even` keeps axis aligned guards where the
  first drawings put them
- downloading a cmu file was denied in the session: the tool is tested on a hand written
  bvh; a real file run is open

## 2026-11-29 weapons and spells (roadmap 4)
done:
- combat.zig: a move table per weapon (rusty, great, saber) built at comptime (`links`:
  spell targets, greatsword armor), shared spells bolt1, bolt2, nova; `spec(weapon, move)`
- Player: weapon slot (swap while free), spell press and chain, mana gate (`denied`),
  `cast_now`, `armored`; Game: mana (spend, gain per blade hit), bolts (`spells.zig` SoA)
  flying into walls, dummy, robots, objects; nova hits around; shared hit helpers
  (`hit_dummy`, `hit_robot`, `hit_object`) for blade, bolt and nova; armored hits keep
  the swing; respawn keeps the weapon
- art: `draw.blade` styles (rusty unchanged, great wide with a big guard, saber dark hilt
  and a blue rimmed beam), overlays at sheet 15,65 and 30,65; mana gauge (stamina capsule
  recolored, 11,42) under stamina; saber light at the player, a small light per bolt
- keys g h (spell), v n (swap); tests: tables, Player swap / spells / mana / armor, Game
  bolt, nova, saber bonus, greatsword armor; scenario weapons.txt
why:
- the user: all weapons from the start, v cycles, spell key + mana from hits, saber relic
- two `tap swap` one tick apart read as one held key (no new press): live scripts step 2
  between taps (cost a debugging detour: the "saber" in the first shots was the greatsword)

## 2026-11-29 juice (roadmap 5)
done:
- hit stop and shake scale with damage (`impact_by`), robot down holds longer; impact
  frames (engine flag bit 0, the light pass maps the frame to ink and snow by luma, 2
  ticks) on 3+ hp hits, robot downs, parries; `fx impact on|off`
- particles: `spray` (count, speed), bits pool 48, oil and scrap bits; robots bleed oil,
  burst into scrap going down
- art: oil and scrap bits (14,42 15,42), bolt orb 2 frames (16,42), nova ring 3 frames
  (11,45, `px smear` full rings -180..180)
- sounds: clank_heavy, sizzle_hit, swing_great, swing_saber, bolt, bolt_hit, nova, parry,
  scrap (recipes in kb/sfx-design.md); per weapon swing and robot hit sounds
- tests: damage scaled hold and flash, death burst, per weapon sounds, parry flash, bolt
  pop, nova; all 7 live tests pass (motion too)
why:
- impact frame split at 0.32 luma: grass and skin go snow, outlines and shade ink, so the
  silhouettes read; checked on a live charged greatsword kill

## 2026-11-29 werewolf mode (roadmap 6)
done:
- sim: `combat.Weapon.wolf` table (claws, pounce, dash, howl), `Player.wolf`, morph mode
  (40 in / 30 out, untouchable, plays forward and back), `fighter()` (the wolf or the
  weapon: specs, sounds, robot bonus); Game wolf time (40 s, refill 120 s, a quarter to
  change, forced back at 0), howl (stagger in 56 px, 5 s), sounds claw rake howl
  morph_in morph_out; keys t u; hud gauge (brown capsule 18,42, red fill 21,42)
- art: 2x2 wolf frames per facing (idle 2, lope 4, claws 4, pounce 3, howl 2, dash 2,
  hurt, flash) + morph 5 at sheet 36,46..53, claw streaks at 20,46; `Strip.w`, `.glow`,
  `art.Look`; grades 94-100; a fresh critic pass, fixes (dark paws with fanned claws,
  bent swipes, bob and swing on lopes, howl jaw open, leap arms out, fur clumps, nape
  line, streaks 2 px with a pink edge ahead of the claws, real ears in the morph)
- tests: Player morph and wolf moves, Game wolf time and howl and claws; scenario
  wolf.txt (it caught stamina looked up by the weapon, not the fighter: fixed)
why:
- the user: t / u, own move set, 40 s / 120 s, draw the set now; approved the front
  idle as the base after a checkpoint
- 32x32 for presence next to the 16x32 player; frames from a rig with drawn key points
  per pose (numbers, not pixels), checked by film, grade and the critic

## 2026-11-30 ambience (roadmap 7)
done:
- assessment (to the user): clear days were mostly silence between one shots, every repeat
  bit identical, mono, one room, 7 khz; the user took all four recommendations
- engine: synth at 32 khz (`soft` kept at its 22050 cutoff), `bed.zig` live noise beds
  (svf, swell, sweep, flutter, width), Mixer 16 voices, per voice pitch, beds after the
  low pass, a room (delay, feedback, wet, damp) gliding; Audio packs bed levels and the
  room into atomics
- game: `world.near` comptime distance field (forest, water, cliff, relic; chamfer), beds
  air leaves water insects cliff hum rain with levels by place, hour, gusts and weather,
  rooms blended by place, bird songs from syllables (two singers, species grammars, own
  pitch per bird), creak and ping by the relics, pitch and gain wander on ambient one
  shots; wind, rain, rain_b, gale one shots and bird..bird_d retired; forest_distance
  merged into the field
- tools: `agent/tools/loud.zig` (rms, peak, silent share of a raw recording);
  tests/live/ambience.txt (a place tour for ears or recordings)
- tests: bed, mixer pitch / beds / room glide, room packing, places field, ambience beds,
  rooms, songs, jitter
why:
- cliff tiles = terrain stamp tiles (not the pond): reading elevation at comptime took the
  warm rebuild from 44 s to 154 s (33 s before the task; +11 s is the 32 khz render)
- beds skip the echo (diffuse noise gains nothing from it); the cable hum keeps an exact
  pitch and gain

## 2026-11-30 art method decision
done:
- the user: release quality; agent art and ideas far below it. chosen: blender 3d -> pixel
  pipeline, player stays 16x32, a creative direction round before any art (kb/design.md)
why:
- more grading on hand placed frames did not raise depth; 3d keeps volume across frames
  and facings, and numbers are where the agent is strong

## 2026-11-30 creative directions, hard rules, art plan
done:
- kb/directions.md: three directions (A last summer, B the levy, C the signal)
- hard rules from the user: no polytheistic content at all, no angels, demons ok
  (kb/design.md, B reworked without worship, C's boss renamed)
- kb/art-plan.md: the blender 3d -> pixel plan and what waits on the user

## 2026-11-30 3d -> pixel pipeline, the player redone
done:
- decisions by "proceed all": direction C with A's mood, python only for blender
- research: dead cells' 3d pipeline (kb/3d-pixel.md, source)
- blender: `agent/blender/export.py` (character module -> armature, primitive parts with
  half shells and proxy normals, keyed actions with rotation / loc / scale, per frame
  hidden parts, marks), `agent/blender/player.py` (chibi traveler: a-line cape, spiky hair,
  idle, walk, roll as a tuck ball with a squashed head, swing with the cape trailing, hurt)
- zig: `agent/tools/raster.zig` (4x4 samples, majority material with detail priority,
  ramps by normal, band hold against flicker, ink lines between masses, outline, orphan
  cleanup, flash), px `raster` (paste a drawn part at a mark), `rasterize` (spec -> sheet),
  `free` (free tile rects)
- game: player strips at sheet 33..84,0..3 (own left roll, two idle frames every facing),
  heads drawn per facing pasted at the neck (agent/art/player/), blade specs' hands from
  the 3d hand marks, all 9 overlays re-put
- grades: walk 94, idle 94, swing 96, hurt 94, rolls 54-76 (old side roll 74)
why:
- 3d faces at 10 px read as masks or visors in every try: drawn heads are icons, 3d gives
  the body motion; blender's eevee (debian) needs a gpu and anti aliases, so zig rasters
- comparison before replacing: the new set moves in every facing and its up / down rolls
  read (the old ones did not); the old side walk read as well as the new one

## 2026-11-30 the grazer (robot in 3d)
done:
- `agent/blender/robot.py`: a grazer (shell, moss, rust, four jointed legs, lamp eye with
  warm / hot / off parts, feeler); walk 4, alert, windup 2, lunge, recover, stagger, wreck
- raster materials shell, moss, rust, joint, lamp, lamp_hot, lamp_off; sheet 73..83,0
  (agent/art/robot/sheet.txt), art.robot points there; grades 100
- .gitignore: `__pycache__/` (blender caches the character module; one .pyc was
  committed in 26aa82e, now untracked); fixed a missing newline that had joined `.env`
  with the new line

## 2026-11-30 the werewolf in 3d
done:
- `agent/blender/wolf.py`: hunched werewolf (chest, mane with spikes, big head with
  snout, jaw, fangs, ears, glowing eyes, long arms with claws, digitigrade legs, torn
  trousers, tail); idle 2, lope 4, claws 4, pounce 3, howl 2, dash 2, hurt, flash for
  down, up, right; the change: two player frames (standing, hunching: player.py `hunch`)
  then the wolf grown in by a `grow` bone
- raster materials fur, mane, snout, claw, wolf_eye, fang; px rasterize `shift` (the
  16 px player centred in 32 px cells); specs agent/art/wolf/sheet.txt and morph.txt,
  same sheet cells as before (art.zig unchanged); grades 92-100
- removed the old python rig and frame grids (agent/art/wolf, the open `shortcut:`)

## 2026-12-01 controls menu, attack arcs, test setup
done:
- controls menu: escape opens / closes it, the world holds still, the item key quits from
  it (Game.menu, main loop ends on `game.quit`); rows built from `input.bindings` at
  comptime (input.menu_*), drawn as a 13x7 box (scene.controls); a sim test
- move frames: the sheet grown to 96 tile rows (`px grow`, sheet / normals / elevation
  stay one size); three new arcs in agent/blender/player.py (backhand, overhead chop,
  thrust), 4 frames per facing at sheet 33..80,4 (agent/art/player/sheet.txt); blades
  from their hand marks (`px bladespec`, agent/art/blades/, 27 specs) at 0..89,76 and
  0..44,85; art.Arc, art.player.arcs, art.sword.block(fighter, arc); Player.arc: light1
  and parry swing, light2 and roll attack backhand, light3 / heavy / charge / charged
  chop, sprint attack / riposte / casts thrust; the wolf keeps its claws; tests: every
  arc's bodies and blades drawn (comptime), the chain's arcs
- test setup: the user wants it better (game, graphics, sound); research -> kb/testing.md
- live gates not run: glfwCreateWindow spins on an X event while irq/188-nvidia sits at
  ~90% cpu (3.5 h up); not the game (engine unchanged, glfw from 2026-04)
why:
- the session that built the arcs was cut off before logging; the open decision (grow
  the sheet, larger cells or one arc) is read from the work on disk: the sheet was grown

## 2026-12-01 test setup: replay, offline sound, headless goldens
done:
- decision: "proceed" took the agent's recommendation from kb/testing.md: record and
  traces, offline sound, then golden frames on lavapipe (a new gate after render or sim
  changes)
- `rpg --record <path>` (sim.Recorder: hold / release / step lines, tp clock weather give,
  a closing expect); a replay test in tests/root.zig
- tests/runner.zig: every scenario twice (trace + mix hash equal), against
  tests/golden/<name>.txt (state every 60 ticks; sound rms / peak / silent / clipped with
  slack), `zig build test -Dbless` rewrites them; ambience tour moved to tests/scenarios
- sound: Game.hear(sink) shared by the game loop and tests; Mixer.Level, set_levels,
  set_room (Audio.set_beds -> set_levels); engine.Meter (audio/meter.zig) streaming;
  loud is now `zig build loud` on the meter
- headless: Renderer.Config.headless, Base.framebuffer_size (glfw or the headless
  surface's), vkCreateHeadlessSurfaceEXT; `rpg --headless` renders only for probes;
  control `golden <name>`, golden.zig compare / diff, `rpg --bless` writes the image;
  `ctl --headless` (lavapipe icd, 2 threads, 320x180); tests/live/golden.txt: 12 frames
  (field, the three light arcs, menus, night lantern, rain, fog, wolf)
- checked: two golden runs equal, a swapped image fails with got / diff png, the seven
  live tests pass headless, motion 7 of 7 headless
why:
- headless golden frames need no window or gpu: today the nvidia driver hung window
  creation, and the arcs and the controls menu were first seen through them
- exact frame match (no tolerance) as chromium gold and mesa ci do; one baseline set,
  lavapipe only; `golden` is skipped on a real gpu so live files can carry the lines
- a toggle key needs a tick without it between two taps (the menu stayed open in the
  first golden run): scripts, not the game
