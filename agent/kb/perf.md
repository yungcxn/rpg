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
