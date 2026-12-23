# strips.py [out dir]: every strip at every level, day and night, 48 px cells, native, clear, and marks.txt (a line a frame: shot,
# frame, hand, hand_l, neck, eyes, mouth, px in the cell, the same at all levels). what does not fit its cell or loses a color fails
import os, sys; sys.path.insert(0, 'agent/workfiles/art/vampire'); import puppet as p
from PIL import Image
out = sys.argv[1] if len(sys.argv) > 1 else f'{p.S}/strips'; os.makedirs(out, exist_ok=True); bad = []
for night in (False, True):
    for l in (1, 2, 3):
        for s, cells in p.render(l, 'vamp_(?!sig|hunch|change_flash)', night).items():
            a = Image.new('RGBA', (48 * len(cells), 48))
            for i, g in enumerate(cells):
                for y, r in enumerate(g):
                    for x, c in enumerate(r):
                        if c == '.': continue
                        if not 8 <= x < 56 or c not in p.glyph.RGB: bad.append(f'{s} {l} {i}: {c} at {x},{y}'); continue
                        a.putpixel((i * 48 + x - 8, y), p.glyph.RGB[c] + (255,))
            a.save(f'{out}/{s[5:]}_{l}{"_night" if night else ""}.png')
_, frames = p.parse(1); n = 0
with open(f'{out}/marks.txt', 'w') as o:
    for s in frames:
        if any(k in s for k in ('_sig_', '_hunch_', '_flash_')): continue
        for i, m in enumerate(p.marks(s)):
            n += 1; o.write(f'{s[5:]} {i} ' + ' '.join(f'{k} {x},{y}' for k, (x, y) in m.items()) + '\n')
            bad += [f'{s} {i}: mark {k} {q}' for k, q in m.items() if not (0 <= q[0] < 48 and 0 <= q[1] < 48)]
print(len(os.listdir(out)) - 1, 'strips,', n, 'frames marked'); print('\n'.join(bad) or 'all inside their cells'); sys.exit(bool(bad))
