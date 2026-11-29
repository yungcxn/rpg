# pixel-art: extend the sprite sheet in the game's style

Sources (read 2026-11-28, distilled, not copied):
- with-pebbly/aseprite-ai-artist, MIT, github.com/with-pebbly/aseprite-ai-artist
  (rules 00 01 04 07 13 21 47 66 90 92, adr 0010). Best material; read the rule files there
  for depth (66 tiles/autotiling, 47 top-down animation).
- anastasiyaw/claude-code-config skills/creative/pixel-art-studio, MIT (quality_check.py
  ideas: orphans, doubled lines, pillow shading, aa slop).
- Their sources: Slynyrd pixelblog, Saint11, cr31 blob47.

## gba/snes era conventions (study only, researched 2026-11-28)

Slynyrd pixelblog 22 and 55, Derek Yu's pixel art tutorial; no license on them: learn the
rules, copy nothing. Retail games are reference for proportions only.
- characters 16x24 to 16x32 on 16 px tiles (ours 16x32), head 1/3 to 1/2 of the height.
- walk 4 frames (run 8, trimmed to 6: frames 1 2 4 5 7 8); run bob -1, -1, +2.
- idle: hold the extreme frames longer than the in betweens, even timing looks robotic.
- secondary motion (hair, cloak) moves on few frames, trails the body by one frame,
  1 px swings, one more px on the down pass.
- one light, above and slightly in front (here upper left); 1 px dark outline first,
  then selective: lighter where light hits, darkest shade for inner lines; no anti
  aliasing outside; about 3 shades per material.
- mirror side views only while light and gear stay symmetric enough (the left cloak
  needed its own shading).
- reusable open art: kenney (cc0), lpc base assets (cc-by-sa 3.0 / gpl 3, attribution);
  palettes from lospec (credit them).

## facts of this sheet

- `assets/sheet.png`, 16x16 tiles, rgba, only the 15 colors of `src/game/palette.zig`
  plus alpha 0. Alpha is 0 or 255, nothing else. The build fails on any other color.
- Characters: 1x2 tiles, rows of frames, direction order down, up, right, left. Left side
  rolls are the mirrored right roll (flip bit), so side art must be symmetric enough.
- Catalog of what is used where: `src/game/art.zig`. New art is only live once listed there.
- No painted ground shadows: the sun and lights throw them. `px lint` reports baked ones,
  `px unshadow` clears them, a px test guards the sprite regions (`sprite_regions`).
- Thin art (grass blades, small items) gets flat normal overrides in `assets/normals.png`,
  computed bevels make 1 px blades shade navy.
- Sheet rows: 41 robot, 42-43 dummy, straw, spark, stamina pieces (copied from the user's
  capsule at 0,25), weather particles, 44 font, 45 box/bubble/arrow, 46 grass decor, 47
  items, 48-49 cloak drafts, 50 small world things, 51-54 lamp, vending machine, power
  pole, car, 55 pot rock bush bits ripple, fence (cols 7-9: left end, middle, right
  end), 56 ledge (the user's ring cliff with capped ends) and bridge pieces, 57-58
  puddle stamp, well, dish, 59-62 house, 63 hurt poses (cols 0-3: down, up, right, left; 4-7 the same flashing white), swing bodies (cols
  24-39), 65-73 sword overlays
  (3x3: right, down, up), 65-75 from col 46 plateaus.
- UI: 5x7 font (snow, ink drop shadow, top left of each cell) row 44 in `art.font.chars`
  order; dialogue box 9-slice and the "E" talk bubble row 45. Free to grow into: row 43
  from col 17, rows 41-42 from col 11, rows 63-64 cols 8-23, rows 74-75 cols 0-45, and
  everything right of col 40 above row 65.

## normals and height (`assets/normals.png`)

- The build computes a normal and a height for every art pixel from each tile's silhouette:
  distance to the nearest clear pixel of the tile, capped at 3, is the height; the normal
  points down that slope. Fully opaque tiles (ground) are flat with height 0.
- Paint `assets/normals.png` (same size and layout as the sheet) to override pixels:
  rgb is a normal map color ((n + 1) / 2 * 255, x right, y down, z toward the viewer; flat
  is 128 128 255), alpha sets the height (85 = 1, 170 = 2, 255 = 3; any alpha > 0 overrides).
  Normals snap to the 17 direction normal palette (`spirv/normals.zig`).
- Light respects the art: light comes from the lights, the painted shading stays; normals
  only brighten or darken a light by at most 1.6x / 0.35x. Height decides shadows: a pixel
  is shadowed when a taller pixel lies between it and a light (up to 12 art px).
- Terrain elevation (`assets/elevation.png`, same layout): red = art px a pixel stands
  above its ground point, alpha > 0 marks it. Plateau tops stand at their cliff height, a
  cliff face pixel at its height above the foot. Derive it for a new plateau stamp with
  `zig build px -- elevate <tx> <ty> <w> <h>` (south faces from the bottom per column, the
  top up to the outside ground, side walls and ramp gaps from the usual face height, one
  feet row per face, 1-3 px holes filled, ramps sloped: a grass run of 8+ px open to the
  ground rises straight inward over 2 face heights), look at it, retouch by hand if needed.
  Placed stamps then throw block shadows (`world.terrain_blocks`: per column the height of
  each footprint row) and their tops and faces are lit at their height. Cliffs stay at or
  under `max_lift` (80, a world test checks). Sprites on a plateau would need a height too.
- Glow: cells marked `glowing` in `src/game/art.zig` shine in the colors of
  `palette.glowing`; light moves colors along `palette.ramps`.
- Check with the live tests: `tests/live/light_fx.txt` and `look.txt`.

## procedure

1. Plan: cells to use (free cells, row/col), frame count, timing, which existing sprite to
   match. Ask the user for anything not covered by the palette (a color farther than about
   delta E 12 from every palette entry means the palette lacks it).
2. Work at pixel level through `zig build px -- <cmd>` (`agent/tools/px.zig`), never
   through image generation. Grids: one glyph per pixel, `.kwnrugolspbiyeW` = palette
   index 0..15 (legend printed by `get`), `?` = hole for synth.
   - `get tx ty w h > f.txt`, edit, `put tx ty f.txt`; `view <area> out.png 8` to look
     (area = tile rect or grid file, so drafts need no scratch cells), `lint <area>`.
   - In the user's style: draw silhouette, outline and key features yourself, mark the
     material (hair, bark, rock, water) as `?`, then
     `synth f.txt <seed> <src tx ty w h>...` fills it from the user's own pixels. Pick
     sources that hold only that material (back of head tiles for hair), else it pulls in
     faces and shoes. Try 2-3 seeds, keep the best, retouch by hand.
   - `turn f.txt r90|r180|r270|flip`: quarter turns are lossless, so a rolling ball or a
     4 way prop keeps its volume. Re-shade after turning (light stays upper left).
   Start frame n+1 as a copy of frame n so volume does not drift. Scratch composition
   (offsets, shadows) in `python3 -I` on grid text is fine, keep it in /tmp.
3. Rules while drawing:
   - one light direction everywhere: upper left
   - silhouette must read as a flat fill, selective outline (dark outside, none inside)
   - clean line runs (2,2,2 not 3,2,4,1), no doubled diagonals, no orphan pixels
   - no anti aliasing, no semi transparency, no dithering on moving sprites
   - tiles quieter and less saturated than sprites; 3-5 hue shifted steps per material
   - every direction keeps the same foot row and height, y sorting uses the feet
4. Animation: walk/run 6 frames, head and torso drop 1 px on step frames; run bob
   -1,-1,+2. Idle: 2 frames, 1 px breathing, uneven timing. Roll (no source, own design):
   crouch, tucked ball frames, unroll, held recovery; foot row and shadow stay put.
5. Tiles: tile a new tile 3x3 and compare edge rows/columns; variants change only the
   center (keep px 0-1 and 14-15 like the master). Autotile sets: 9-slice (sand), 4 bit
   edge wang (paths, `art.path_by_sides`), blob47 for full terrain (bits N=1 NE=2 E=4 SE=8
   S=16 SW=32 W=64 NW=128, a diagonal counts only with both its cardinals).
6. Verify before you say done: palette check and alpha check (the sheet build tool enforces
   both: `zig build`), `lint` orphan count, `view ... 4` and a tiled `view ... 4 3` to look at,
   then the game itself (`agent/playbooks/play-test.md`). Report before/after and every
   compromise.
