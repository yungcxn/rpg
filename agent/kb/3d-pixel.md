# 3d -> pixel: research and what held up here (2026-11-30)

## dead cells (motion twin)

Source: Thomas Vasseur, "Art Design Deep Dive: Using a 3D pipeline for 2D animation in
Dead Cells", Game Developer, 2018-01-25,
https://www.gamedeveloper.com/production/art-design-deep-dive-using-a-3d-pipeline-for-2d-animation-in-i-dead-cells-i-
(read through a web fetch agent; quotes kept short).
- a drawn 2d model sheet first, then "very basic" 3d models and skeletons (3ds max, fbx).
- characters ~50 px tall in game; a homebrew tool renders the mesh very small "without
  antialiasing"; cel shading; each frame exported as png plus a normal map, a basic toon
  shader and a lighting system so shadows need no hand drawing.
- keys first; in betweens go before or after keys, "never in-between" (pose to pose,
  effects carry the motion).
- open problems they name: flickering pixels between frames (never solved, they chose not
  to clean by hand) and the low level of detail.

## what this project does about it (measured on the player, 16x32, ~22 px tall)

- blender only builds and poses (debian's 5.2.3 has only eevee, which wants a gpu and
  anti aliases); `agent/blender/export.py` writes posed triangles in sprite px, zig
  rasterizes them (`agent/tools/raster.zig`): deterministic, no gpu, tested.
- 4x4 samples per pixel, a pixel takes the material most samples show (6 of 16); details
  (pupils, eye whites) win with 3 of 16, so 1 px features survive.
- flicker: the shade band holds from the previous frame unless the light moved more than
  0.2 of a step past the middle (`hold`); the root is anchored on a whole pixel.
- shading noise from many small primitives: proxy normals (a whole mass, hair or cape,
  shades as one shape: 0.8 proxy + 0.2 own normal). without them every tuft got its own
  highlight.
- lines like the user's art: an ink outline outside the silhouette (4 neighbours), ink
  inside only between big masses (head vs body, cape vs tunic: `inked` pairs), else the
  farther material's darkest step; never on silhouette pixels (no double lines: a 1 px
  cape edge kept its red).
- view: characters at tilt 0.25 (screen y = ground - z - y * 0.25): at the ground's 0.5
  the top of the head ate the face.
- open shells for capes (`halfcone`, cut at the front): an a-line cape narrower than the
  arms at the shoulders (arms read in front of it from the side), flared at the hem
  (red edges from the front). a closed ball replaces the shell while tumbling (an open
  shell seen edge on breaks into fragments).
- squash: a `squash` bone scales the chibi head to 0.5 in a tuck so it tucks into the ball.
- faces: at 10 px a face is an icon; a 3d head read as a mask or a visor in every try.
  the drawn heads per facing are pasted at the neck mark (`px raster ... paste`), the
  roll keeps the 3d head while tumbling (marks only on frames that hide the 3d hair).
- what 3d gave over the hand frames: whole body motion in every facing, the cape trailing
  a slash, a real tumble in all four directions, a left side of its own (no mirror).
- machines (the grazer, 16x16): hard surfaces suit the pipeline best; mood by swapping
  lamp parts (lamp, lamp_hot, lamp_off at one spot, hidden per shot); a near flank detail
  in a warm ramp reads as a mouth or a stripe: keep warm accents small and on the far side.
- animals (the werewolf, 32x32): at 32 px a 3d head works (snout, ears, jaw are simple
  shapes); a snout pointing at the viewer vanishes from the front: hang the head ~16 deg
  so it shows as a wedge; a `grow` bone scales the whole body about the feet (the change).
- still weak (2026-11-30, agent's judgement): the front body is murky (sleeves over the
  torso), down / up swings move the hand little (the swing is one action seen from four
  sides, mostly in depth from the front), the shapes are primitive spheres.
