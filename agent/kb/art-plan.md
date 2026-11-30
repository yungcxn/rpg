# art overhaul plan (2026-11-30)

Decided by the user (kb/design.md "art production"): blender 3d -> pixel pipeline for
characters and creatures, the player stays 16x32, a creative direction first. Hard rules
apply to every design (kb/design.md: no polytheistic content, no angels; demons ok).

## status (2026-11-30)

- decided: direction C + A's mood, blender from debian (5.2.3), python only for blender.
- done: research (kb/3d-pixel.md), pipeline (playbooks/3d-pixel.md), the player proof in
  the game (step 3 below); waiting on the user's judgement before step 4.

## waiting on the user (resolved 2026-11-30)

1. pick a direction: A last summer, B the levy, C the signal, or a mix
   (kb/directions.md; the agent recommends C with A's late summer mood)
2. install blender: `sudo apt install blender` in a real terminal (the `!` prefix has no
   tty for the password), or say "portable" and the agent puts the official build in
   `~/.local/share/blender` (no root, ~300 mb, newest). the pipeline needs 4.x.
3. decide: blender is scripted in python (`blender -b -P script.py`); the tool rule says
   zig std only for agent/tools. options: (a) python scripts only for blender, in
   `agent/blender/`, zig keeps everything after the render (palette, outline, grade,
   sheet); (b) zig writes a json scene, one fixed python loader runs it. agent leans (a).

## then, in order

1. research, written to `kb/3d-pixel.md` with sources: the dead cells 3d -> 2d pipeline
   write-up (motion twin), other studios' 3d to pixel workflows, how 16-32 px tall
   characters keep readable faces and limbs (study top pixel games frame by frame, study
   only, never copy), toon ramps and outline from normals and depth.
2. pipeline (`playbooks/3d-pixel.md`): model + rig in blender, mocap retarget
   (kb/mocap.md, cmu bvh) or keyed actions, orthographic camera at the game's top down
   angle, render per frame and facing at 1x without anti aliasing: color id, normal and
   depth passes; zig turns them into sheet pixels (the user's material ramps by normal,
   as `px shape` does; outline from depth / id edges; palette lock), then `px film`,
   `px grade`, a fresh critic, hand cleanup of the few pixels that need it. normals also
   feed the engine's normal map (assets/normals.png) for real lighting.
3. proof on the player at 16x32: idle, walk, run, roll (up / down as tuck balls: roadmap
   step 8 folds in here), light attack, in 4 facings; side by side with the current
   frames; the user judges before anything else is redone.
4. after the user's ok: robots and creatures of the chosen direction, the wolf (its
   python rig is retired: done 2026-11-30, agent/blender/wolf.py), the combat move frames
   (the `shortcut:` placeholders in open.md), effects drawn against the new bodies.
5. props and buildings stay the user's style; redo only what the user names.
