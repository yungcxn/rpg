# open

Still open, one line each; delete a line when it is done. History: `worklog.md`.

- art overhaul done (2026-11-29, worklog): the user judges swing, robot, dummy, stamina
  gauge (their own capsule pieces), weather particles, side tuck ball, cottage, car,
  vending machine, well, rock, bush, bramble, chests, and the second batch (fence,
  ledge, bridge, lamp, power pole, cable, dish, sign, pot, mushrooms, shallow puddle);
  framework in playbooks/animation.md
- roadmap (the user, 2026-11-29, kb/design.md "combat, weapons, werewolf, ambience"),
  in order: (1 plateau shadows done 2026-11-29, the user judges: soft dithered edges,
  sloped ramps, sword shadow; rain keeps its flat stub); (2 combat core sim done
  2026-11-29: the user judges feel and timing in play, kb/design.md "combat core"); 3
  `px blade` (port the sword scratch) and a mocap pose tool (bvh ->
  2d pose guides); 4 weapons: greatsword, light saber, spells that combo; 5 juice: per
  material sounds, particles, impact frames; 6 werewolf mode (morph, timer, forced back,
  recharge, brown-red-purple gauge); 7 ambience: layered beds, sense of place, a sound
  assessment; 8 up/down roll tumbles as tuck balls
- tests/live/motion.txt is flaky (2 of ~6 runs, 2026-11-29): the first standing
  `flicker<0.01` (noon, grass) got 0.025; the same probes right after gave 0.000 with
  shadows on and off, so the probe path is not deterministic (draw_t? frame pick?)
- shortcut: every new move (light2/3, heavy, charge, charged, roll / sprint attack,
  riposte, parry) shows the light swing frames, a parried robot its stagger frame; draw
  them once the user has felt the timing (art framework, roadmap 3 blade tool first)
- shortcut: sword overlays come from a python scratch (hand, angle, arc per phase, numbers
  in the worklog 2026-11-29, last entry wins); port to `px blade` (roadmap step 3)
- sign texts are agent placeholders (the user writes the real ones)
- missing sprites: ask the user which
- sprites on plateaus need a height once plateaus become walkable (ramps are sloped now)
- a zig spir-v store checker in agent/tools if mistyped stores keep coming back
- sound: the user finds ambience thin (roadmap step 7); indoor/room echo once interiors
  exist
