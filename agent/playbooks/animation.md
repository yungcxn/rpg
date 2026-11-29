# animation: sprites and effects that move well

Built 2026-11-29 after the user judged the agent's animation horrible (script derived
poses: a head shifted 1 px, generated arcs, ellipse robots). Craft facts and sources:
`kb/pixel-craft.md`; grader numbers: `kb/art-grading.md`; drawing rules:
`playbooks/pixel-art.md`.

## 1. brief before pixels
- What the animation must say in play, and its timing in ticks (the sim's constants).
  Map every phase to frames: anticipation, action (smear), contact or extreme (held),
  follow through, recovery. Linger on extremes, rush the in betweens.
- Key poses as a list of words first: line of action, where weight sits, what leads.
  Each pose must differ in the whole body (head, torso, limbs), not one part.
- Reference: the user's frames this must sit next to (same height, foot row, outline,
  ramps). Start every frame from the user's art when the character is theirs.

## 2. silhouettes first
- Block each key pose as one flat color, film it at 1x on grass: can you tell the pose
  without detail? Fix the silhouette before any shading.
- Thumbnail the arc: centers of mass and the weapon tip should travel on smooth curves.

## 3. draw
- Grids by hand (`px get`, edit, `put` or keep as files). Copy the previous frame as the
  start of the next so volume holds. Outline (`px outline`, then hand fix line runs),
  fill, shade from the material ramp with the light upper left.
- Effects: `px smear` for a slash crescent (head wide, tail narrow, bright rim), then fix
  by hand: one clean shape, monotone curve runs, no stray px. `px rot` (rotsprite) for a
  blade or prop at an angle, then clean. Effects erode from the tail over 2-3 frames.
- Motion reference: `zig build px -- pose <file.bvh> info` (frames, joints), then
  `pose <file.bvh> <facing> <from> <to> <count> > /tmp/g.txt` for stick figure guides at
  the game's scale (film them, or lay them under a body in `compose` with `grid`); its
  `# frame hand .. ang ..` lines are a first blade spec (forearm angle: tune by eye).
- Weapon overlays: a blade spec (`agent/art/sword_*.txt`, one line per frame: hand on the
  body pose's hand, blade angle, length, optional band smear) and
  `zig build px -- blade <spec> > /tmp/o.txt && zig build px -- put <tx> <ty> /tmp/o.txt`.
  Tune numbers, not pixels; hand fixes after `put` are lost on the next regeneration.
- Composition as in the game: a `compose` spec (body + blade + effect at their offsets)
  so the film shows what the player will see.

## 4. check (all before the user sees it)
- `zig build px -- film <area|grid> <cw> <ch> out.png [scale]`: frames, onion skin, and
  the strip at 2x and 1x on grass. Look at it every iteration.
- `zig build px -- grade <area|grid> <cw> <ch> [ground] 90 [props]`: must pass 90.
  Numbers catch technique (outline, noise, pillow shading, lumps, volume drift, stiff
  frames); they do not catch a bad idea.
- Self critique, write down a score 1-5 for each and fix anything under 4:
  1. reads at 1x on grass (pose and intent clear in a glance)
  2. poses are intentional and distinct (whole body moves, clear line of action)
  3. arcs and spacing (smooth paths, fast in betweens, held extremes)
  4. weight and volume (feet planted, squash and stretch keep area)
  5. clean pixels (curve runs monotone, no stray px, outline like the user's)
  6. style match next to the user's art (ramps, cluster size, outline, light)
- For a batch: an unanchored critic (a fresh subagent given only the film pngs and the
  user's reference sprites, not your reasoning) scores the same rubric; fix what it finds.
- In game: `ctl --launch --float` with `probe` + `shot` at the moments that matter.

## 5. ship
- Update `src/game/art.zig` cells and frame timing, the sprite regions in px.zig, live
  tests; note frames and timing in the worklog.
