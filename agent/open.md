# open

Still open, one line each; delete a line when it is done. History: `worklog.md`.

- art overhaul done (2026-11-29, worklog): the user judges swing, robot, dummy, stamina
  gauge (their own capsule pieces), weather particles, side tuck ball, cottage, car,
  vending machine, well, rock, bush, bramble, chests, and the second batch (fence,
  ledge, bridge, lamp, power pole, cable, dish, sign, pot, mushrooms, shallow puddle);
  framework in playbooks/animation.md
- roadmap (the user, 2026-11-29, kb/design.md "combat, weapons, werewolf, ambience"),
  in order: (1 plateau shadows done 2026-11-29, the user judges: soft dithered edges,
  sloped ramps, sword shadow; rain keeps its flat stub); 2 combat core: input
  buffer, light combo chain, heavy charge, roll / sprint attacks, parry + riposte (sim
  with tests first); 3 `px blade` (port the sword scratch) and a mocap pose tool (bvh ->
  2d pose guides); 4 weapons: greatsword, light saber, spells that combo; 5 juice: per
  material sounds, particles, impact frames; 6 werewolf mode (morph, timer, forced back,
  recharge, brown-red-purple gauge); 7 ambience: layered beds, sense of place, a sound
  assessment; 8 up/down roll tumbles as tuck balls
- tests/live/motion.txt failed once (2026-11-29), passed on both later runs: possibly
  flaky; if it fails again, note which expect tripped (no rerun loops: the user stopped
  repeated launches)
- shortcut: sword overlays come from a python scratch (hand, angle, arc per phase, numbers
  in the worklog 2026-11-29, last entry wins); port to `px blade` (roadmap step 3)
- sign texts are agent placeholders (the user writes the real ones)
- missing sprites: ask the user which
- sprites on plateaus need a height once plateaus become walkable (ramps are sloped now)
- a zig spir-v store checker in agent/tools if mistyped stores keep coming back
- sound: the user finds ambience thin (roadmap step 7); indoor/room echo once interiors
  exist
