# art pipeline: props and buildings in the user's style

Researched 2026-11-28 (subagent, web; vendor claims, nothing tested yet). The user found
the agent's grid drawn props amateur next to their own art. Pick one pipeline (the user
decides: cloud options send the user's art to a third party), then refine this playbook
with real results.

## chosen (user, 2026-11-28): local, `px shape`

The local option is built into px (zig, shares palette, lint, previews; aseprite stays for
manual touch ups). Write a spec in `agent/art/<name>.txt` (`size W H`, then parts in draw
order: `<material> <pattern> <facing> rect|poly|ellipse ...`), render with
`zig build px -- shape agent/art/<name>.txt > /tmp/x.txt`, look with `view`, iterate, `put`.
Ramps (dark to light) come from the user's art (foliage n g l s, bark/earth n w u o); a
per material bias sets where the base color sits. Patterns: shingles, planks, bricks,
stones, leaves, noise. Shade by facing (top, front, left, right, slopes, dome), not by edge
distance. Next: richer textures from the user's patches (synth), selective outline, more
lint (pillow test, banding, color caps).

## options researched

1. PixelLab api / hosted mcp (cloud, needs the user's ok: their privacy policy says input
   and output images may be stored). `create_1_direction_object` takes up to 8 style
   reference images (<= 85 px) of the user's art, map objects from 32 px, ~$0.01 per
   object (10-15 generations with style refs); `create_topdown_tileset` (pro, 16 px, style
   image). Palette not guaranteed with style refs: remap locally.
   Steps: pick 4-8 of the user's props/tiles as references -> generate 2-4 variants at
   32-48 px -> crop, remap to the 15 colors (nearest in oklab, no dither), redraw the
   outline in ink -> lint -> contact sheet next to the user's tiles -> the user picks.
2. Local, aseprite headless + the user's own rules (no cloud, most consistent, most agent
   work). `aseprite -b --script build.lua --script-param spec=well.json` (aseprite is in
   ~/Documents/aseprite). An analysis tool extracts per material ramps, cluster sizes,
   outline rules and texture patches from the sheet; shape specs (box, cylinder, roof
   prism) become silhouettes + normals; faces filled from the material ramp by normal
   against the upper left light (not by distance to the edge: that is pillow shading),
   textures from the user's patches (px synth), selective outline, sparse AA on curves.
3. Retro Diffusion: cloud api (custom style from one reference, `rd_tile__tile_object`
   16-96 px $0.06, `palette_converter`; privacy policy not found) or the $65 aseprite
   extension (local gpu, 4 GB min, gui only, linux not guaranteed, being phased out).
   Local alternative: comfyui + a pixel art lora (e.g. FLUX.2-klein-4B pixel lora,
   apache-2.0), generate at 64-128 px and downscale; weak at 16 px.

## helpers worth knowing

- agent skills/mcp: with-pebbly/aseprite-ai-artist (mit, 18 mcp tools, critic loop),
  willibrandon/pixel-mcp + pixel-plugin (mit: shading, outline, quantize, dither).
- cleanup of generated art onto the grid and palette: proper-pixel-art (pypi),
  perfectPixel, spritefusion pixel snapper.
- quality gate ideas (pixel-art-studio quality_check.py): palette only, orphans <= 5%,
  doubled pixels, banding, pillow test (brightness follows the light, not the center),
  colors per material capped, outline darkest, silhouette reads at 1x, seamless tiles,
  color histogram close to the user's for that material. `px lint` has orphans and baked
  shadows; extend it with the rest.

## always

- reference first: put new art next to the user's tiles on one contact sheet and compare.
- kitbash from the user's own tiles (walls, roofs, wood, foliage) before drawing new.
- buildings at real scale: a house front is ~5x4 tiles or more next to a 1x2 player.
