# open

Still open, one line each; delete a line when it is done. History: `worklog.md`.

- art overhaul done (2026-11-29, worklog): the user judges swing, robot, dummy, stamina
  gauge (their own capsule pieces), weather particles, side tuck ball, cottage, car,
  vending machine, well, rock, bush, bramble, chests, and the second batch (fence,
  ledge, bridge, lamp, power pole, cable, dish, sign, pot, mushrooms, shallow puddle);
  framework in playbooks/animation.md
- roadmap (the user, 2026-11-29, kb/design.md "combat, weapons, werewolf, ambience"),
  done: 1 plateau shadows, 2 combat core, 3 `px blade` + `px pose`, 4 weapons and
  spells, 5 juice (the user judges shadows, combat feel, weapons and juice in play:
  kb/design.md; a `px pose` run on a real cmu file is open: kb/mocap.md). next in
  order: 6 werewolf mode (morph, timer, forced back, recharge, brown-red-purple gauge);
  7 ambience: layered beds, sense of place, a sound assessment; 8 up/down roll tumbles
  as tuck balls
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
- sound: the user finds ambience thin (roadmap step 7); indoor/room echo once interiors
  exist
