# art grading: what `px grade` measures and the user's numbers (2026-11-29)

`agent/tools/grade.zig`. Per frame: colors, orphans (no same color 8-neighbor), specks
(px in same color clusters of 1-2), edge_dark (4-open silhouette px darker than luma 0.3),
pillow (corr of brightness with depth into the silhouette) vs lit (corr with the upper left
axis), contrast (edge vs ground luma), clusters, solidity (area / convex hull), jaggies
(lumps in the silhouette profiles: lospec's monotone curve rule). Per strip: volume drift,
change ratio between frames (too low = barely moves, too high = pops) and which third of
the rows the change sits in (one third only = stiff pose).

The user's sprites (player idle/walk, princess, sunflowers, trees, hearts):
- orphans 0.5-3.9 per 100 px (eye glints, hair), specks 3-12 %, edge dark 95-100 %
  (grass decor and flowers lie flat without outline by design), contrast 0.47-0.49 on
  grass, pillow - lit <= 0.1, colors 5-8, jaggies 0-4 per 16x32, solidity 0.6-0.9.
- walk frames change 5-60 %; contact holds can be 5-8 %; roll balls 87-90 % (fast).
Limits (`grade.Limits`) sit just outside those ranges. The agent's old art passed most of
them: numbers catch technique, not ideas; the rubric in `playbooks/animation.md` is
the other half.
