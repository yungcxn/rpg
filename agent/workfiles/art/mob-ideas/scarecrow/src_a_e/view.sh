#!/bin/sh
# view.sh <sets> <levels> <frames> [scale]: all drawn columns, big -> v.png, the same at 1x under it
cd /home/can/Documents/rpg/agent/scratch/bodies && python3 - "$@" <<'P'
import sys, os
from PIL import Image
sets, lv, fr = sys.argv[1:4]; K = int(sys.argv[4]) if len(sys.argv) > 4 else 8; W = 48
rows = [[(s, f, l, int(i)) for f in ('down', 'right') for l in lv for i in fr] for s in sets]
if len(fr) == 8: rows = [[(s, f, l, i) for i in range(8)] for s in sets for f in ('down', 'right') for l in lv]
o = Image.new('RGB', (W * len(rows[0]), 42 * len(rows)))
for y, r in enumerate(rows):
    for x, (s, f, l, i) in enumerate(r):
        o.paste(Image.open(f'scarecrow_ae/{s}_{f}_{l}.png').crop((i * 64 + 8, 6, i * 64 + 8 + W, 48)), (x * W, y * 42))
b = Image.new('RGB', (o.width * K, o.height * K + o.height)); b.paste(o.resize((o.width * K, o.height * K), 0), (0, 0)); b.paste(o, (0, o.height * K)); b.save('scarecrow_ae/v.png'); print(b.size)
P
