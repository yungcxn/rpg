# 3d -> pixel: characters and creatures from blender

Research and lessons: `kb/3d-pixel.md`. Tools: blender (debian package, 5.2.x, python
3.14 inside; the `cattrs` traceback on start is a packaging bug, harmless),
`agent/blender/export.py`, `zig build px -- raster | rasterize | free | view | film | grade`.

1. A character module in `agent/blender/<name>.py` (see `player.py`): CELL, GROUND, TILT,
   BONES (rest, px units, z up, facing -y, its left is +x), PARTS (primitives on bones,
   materials from `raster.zig` `materials`, proxy shade centers per mass), ACTIONS (poses
   keyed in game ticks, 60 fps; rotation (deg, bone local: rx + leans a bone pointing up
   forward, swings a bone pointing down back), `("loc", x, y, z)`, `("scale", s)`),
   SHOTS (action, facing, the ticks the game shows, parts hidden per shot or per frame),
   MARKS (bone heads written per frame: a hand for blade specs, a neck for heads).
2. Export: `blender -b --factory-startup -P agent/blender/export.py --
   agent/blender/<name>.py /tmp/<name>.tri [--blend /tmp/<name>.blend]` (seconds; the
   .blend opens in blender to look at the rig and poses).
3. Look: `zig build px -- raster /tmp/<name>.tri <shot> [paste neck <head grid> 8 11] >
   /tmp/s.txt && zig build px -- view /tmp/s.txt /tmp/s.png 8`, read the png; compare
   with the frames it replaces at the same scale before deciding anything.
4. Tune in this order: silhouettes (shape sizes, cape shells), proportions against the
   drawn heads, poses (keys, timing), then materials (ramps and `base` in `raster.zig`),
   lines (`inked` pairs). Fix the tool when a rule is wrong for every frame, the model
   when one shape is wrong.
5. Sheet: `zig build px -- free <w> <h>` for space, a spec like `agent/art/player/
   sheet.txt` (`<shot> <tx> <ty> [options]`), `zig build px -- rasterize /tmp/<name>.tri
   <spec>`, then the strips in `src/game/art.zig`.
6. Weapons: the hand marks (`# mark hand <frame> x y ang`, overlay px) go into the blade
   specs (`agent/art/<weapon>_<facing>.txt`, five phases on body frames 0 1 1 2 3), then
   `px blade` + `px put` at the tile in each spec's header.
7. Check: `px film` and `px grade` on the strips, the gates, the live tests, a fresh critic
   on the films (playbooks/animation.md step 4), then the user.
