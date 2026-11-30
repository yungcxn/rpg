# open

Still open, one line each; delete a line when it is done. History: `worklog.md`.

- art overhaul (top priority, the user 2026-11-30): pipeline done (playbooks/3d-pixel.md),
  the player redone (3d bodies + drawn heads, every facing, kb/3d-pixel.md); the user
  judges it in play; the robot redone as a grazer (2026-11-30, the user judges); next:
  the wolf, more creatures of direction C (kb/art-plan.md)
- move frames need a decision (the user): every move shares one 5 frame blade arc per
  weapon and facing; distinct moves need their own arcs (~3 arc families x 9 strips x 45
  tiles), more than the sheet's free space: grow the sheet, draw blades into larger body
  cells, or keep one arc and vary only the body
- player 3d, weak spots (agent, 2026-11-30): murky front body (sleeves over the torso),
  down / up swings move the hand little (one swing action seen from four sides; facing
  specific swings would read better), the side tumble's head dips under the cell bottom,
  the roll ball pillow shades; old player frames still on the sheet (rows 35-40, 63,
  x 0-39, unused): clear them once the user keeps the new set
- the 2026-11-29 art batch (swing, robot, dummy, gauge, particles, tuck ball, props:
  worklog) is judged below release by the user; characters are redone through
  kb/art-plan.md, props only where the user names them
- roadmap (the user, 2026-11-29, kb/design.md "combat, weapons, werewolf, ambience"),
  done: 1 plateau shadows, 2 combat core, 3 `px blade` + `px pose`, 4 weapons and
  spells, 5 juice, 6 werewolf (the user judges shadows, combat feel, weapons, juice and
  the wolf in play: kb/design.md; a `px pose` run on a real cmu file is open:
  kb/mocap.md), 7 ambience (2026-11-30: beds, places, rooms, bird songs, 32 khz; the
  user listens and judges: levels in `ambience.beds`). next: 8 up/down roll tumbles as
  tuck balls (done in the 3d player: every facing a tuck ball)
- tests/live/motion.txt is flaky (3 of ~10 runs, 2026-11-29): always the first standing
  `flicker<0.01` (noon, grass, tile 30,34), always exactly 0.025; the same probes right
  after gave 0.000, so a run dependent event; guess (unchecked): interpolated positions
  (`draw_t` from wall time while paused) of something moving nearby (a patrolling robot)
- shortcut: every new move (light2/3, heavy, charge, charged, roll / sprint attack,
  riposte, parry, casts) shows the light swing frames (casts and parry hold the wind up),
  a parried robot its stagger frame; draw them once the user has felt the timing (art
  framework: px pose guides, px blade); greatsword and saber overlays are `px blade`
  output (agent/art/great_*, saber_*), no hand pass yet
- no hud sign of the weapon in hand (state line `weapon=` only); the user's call if wanted
- sign texts are agent placeholders (the user writes the real ones)
- missing sprites: ask the user which
- sprites on plateaus need a height once plateaus become walkable (ramps are sloped now)
- a zig spir-v store checker in agent/tools if mistyped stores keep coming back
- sound: a before/after loudness and silence measure is open: the recording on 2026-11-30
  caught other desktop audio (-34 db idle); redo with the system quiet (tests/live/
  ambience.txt + parec + agent/tools/loud.zig), or render the mix headless; indoor room
  echo once interiors exist; no ruins area on the map yet (the relic place is the old
  road's things)
- werewolf art (agent/art/wolf, sheet 36..73,46..53 and claw streaks 20,46): critic pass
  2026-11-29 (front/back 2-3 of 5, side 3-4) and fixes applied; left for the user: the
  front face reads as a mask to the critic (the user approved that base), the reds are
  the palette's (the critic asked for less saturation); a second critic pass after the
  user's look
- shortcut: the wolf frames come from a python rig (agent/art/wolf/rig: thick outlined
  limbs through key points, claws, head rotsprite, region shifts); port to px (e.g. `px
  rig <spec>`) before the next creature, like the sword scratch became `px blade`
