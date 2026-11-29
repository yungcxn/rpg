# measurements

## frame cost, 2026-11-28

rtx 3070 ti, nvidia 550.163, window ~1276x698, `probe` gpu_ms (timestamps around the frame,
smoothed), map + ~40 sprites + up to 6 lights.

| build | mode | noon | midnight |
|---|---|---|---|
| debug | palette lock | 0.11-0.12 ms | 0.11-0.29 ms |
| debug | freeblend | 0.07 ms | 0.07-0.18 ms |
| release fast | palette lock | 0.16-0.20 ms | 0.21-0.27 ms |
| release fast | freeblend | 0.15 ms | 0.15-0.18 ms |

- the whole frame is under 2% of a 60 hz frame; at this load the gpu stays in a low clock
  state, so debug vs release differences are clock noise, not shader cost
- the palette snap (15 color search per pixel) is the visible extra in lock mode
- measure again at a real load (bigger window, many more sprites/lights) before optimizing

## under load, 2026-11-28

`stress <sprites> <lights>`: sunflower sprites on an 8 px grid over the view (each 16x32, so
about 8 layers of overdraw everywhere) plus lights spread over the view. gpu_ms after 60
ticks, midnight.

| window | mode | base | 2000 + 32 lights | 4000 + 32 lights |
|---|---|---|---|---|
| 1280x720 | lock | 0.19 | 1.9 | 3.6 |
| 1280x720 | freeblend | 0.15 | 1.4 | 2.5 |
| 2560x1440 | lock | 0.50 | 6.8 | 13.3 |
| 2560x1440 | freeblend | 0.34 | 4.7 | 9.0 |

attribution at 2560x1440 lock: 4000 sprites without lights 8.0 ms, 32 lights without
sprites 0.67 ms, both 12.8 ms. release build: 12.76 ms, same as debug (the driver optimizes
the spir-v, zig debug shaders cost nothing extra here).

- cost scales with overdraw: lighting and the palette snap run once per fragment, so every
  stacked sprite layer pays them again (lights +4.8 ms, snap +3.8 ms at this load)
- lever if a real scene ever gets there: light and snap in one post pass per screen pixel
  (offscreen color target, then a full screen pass), making them constant (~0.7 ms at
  1440p) instead of times overdraw. not needed for scenes of a few hundred sprites.

## deferred renderer, 2026-11-28

scene pass (color + surface data) and light pass (once per screen pixel). 2560x1440,
4000 overdrawn sprites + 32 lights, midnight: palette lock 3.27 ms (was 13.3 single pass),
freeblend 5.50 ms (was 9.0; freeblend still samples 4 texels per overdraw layer for its soft
edges, lock samples one). 1280x720 normal scene: 0.05-0.12 ms.

## 2026-11-28 day light: sun shadow march, clouds, wind (1280x720, rtx 3070 ti, no load)

- morning near the tree and sunflowers: gpu 0.17 ms with sun shadows off, 0.30-0.37 ms with
  sun shadows and clouds (64 step march per screen pixel); night 0.05-0.12 ms (no sun)
- no stress run: a heavy one crashed the user's system, measure plain scenes only

## 2026-11-28 sun shadow map instead of the march (1280x720, rtx 3070 ti, no load)

- day frames 0.08-0.10 ms (was 0.30-0.37 ms with the 64 step march), night unchanged
  0.05-0.08 ms; the shadow pass draws the sprite quads once more into a 740x308 r8 map

## 2026-11-29 soft sun shadows (1280x720, rtx 3070 ti, no load)

- the light pass takes 9 shadow map taps per pixel (blocker search), 9 more in penumbras:
  day frames by the plateaus 0.11-0.48 ms (were 0.11-0.15 ms with one tap); night
  unchanged. the shadow map grew to 820x308 (max_lift 80, margin 200)
- cheaper if it matters: run the light pass per art pixel instead of per screen pixel
  (a 4x4 block of screen pixels shares one art pixel at this scale)
