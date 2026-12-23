# sources.py [out dir]: after strips.py: the game's sources of him, <level>.png (a row a move and facing: down, up, right, 48 px cells) in the night
# coat, whose purple the game turns plum by day, and marks.txt (move facing frame, then hand, hand_l, neck, eyes, mouth, px in the cell).
# checked: day and night differ by that one color alone, purple is nowhere by day, no cell past its middle 48 x 32 px, same frames at every level
import os, sys
from PIL import Image
S = 'agent/scratch/vampire-levels/strips'; out = sys.argv[1] if len(sys.argv) > 1 else 'agent/scratch/vampire-levels/sources'; os.makedirs(out, exist_ok=True)
FACINGS = ('down', 'up', 'right'); PLUM, VIOLET = (0x4d, 0x25, 0x36), (0x78, 0x2c, 0x96)
MOVES = ('idle', 'walk', 'hurt', 'change', 'rake1', 'rake2', 'rake3', 'bite', 'drain', 'drain2', 'grip', 'flick', 'cloud', 'ward', 'lash', 'haul',
         'tear', 'reel', 'jaws', 'jaws_hold', 'wings', 'sword', 'whirl')
bad, count, long = [], {}, 0; loaded = {}
for l in (1, 2, 3):
    for m in MOVES:
        for f in FACINGS:
            p = f'{S}/{m}_{f}_{l}.png'
            if not os.path.exists(p):
                if m != 'change' or f == 'down': bad.append(f'{p} is missing')
                continue
            day, night = Image.open(p).convert('RGBA'), Image.open(p[:-4] + '_night.png').convert('RGBA'); n = day.width // 48
            if count.setdefault((m, f), n) != n: bad.append(f'{m} {f} {l}: {n} frames, level 1 has {count[m, f]}')
            for i, (a, b) in enumerate(zip(day.get_flattened_data(), night.get_flattened_data())):
                if a != b and not (a[:3] == PLUM and b[:3] == VIOLET and a[3] == b[3]): bad.append(f'{m} {f} {l}: {a} by day, {b} at night, px {i}'); break
                if a[3] and a[:3] == VIOLET: bad.append(f'{m} {f} {l}: purple by day, px {i}'); break
            top = night.getbbox()[1]
            if top < 16: bad.append(f'{m} {f} {l}: ink at row {top}')
            loaded[l, m, f] = night; long = max(long, n)
known = {tuple(p[:-4].rsplit('_', 2)) for p in os.listdir(S) if p.endswith('.png') and '_night' not in p}
bad += [f'{k} is in no row' for k in sorted(known) if k[0] not in MOVES]
for l in (1, 2, 3):
    a = Image.new('RGBA', (long * 48, len(MOVES) * 3 * 48))
    for (k, m, f), g in loaded.items():
        if k == l: a.paste(g, (0, (MOVES.index(m) * 3 + FACINGS.index(f)) * 48))
    a.save(f'{out}/{l}.png', optimize=True); print(f'{out}/{l}.png', a.size, os.path.getsize(f'{out}/{l}.png'))
lines = {}
for t in open(f'{S}/marks.txt'):
    shot, i, *rest = t.split(); m, f = shot.rsplit('_', 1); lines[MOVES.index(m), FACINGS.index(f), int(i)] = f'{m} {f} {i} ' + ' '.join(rest)
for (m, f), n in count.items():
    if [k for k in range(n) if (MOVES.index(m), FACINGS.index(f), k) not in lines]: bad.append(f'{m} {f}: a frame without marks')
with open(f'{out}/marks.txt', 'w') as o: o.write('\n'.join(lines[k] for k in sorted(lines)) + '\n')
print(sum(count.values()), 'frames a level,', len(lines), 'marked'); print('\n'.join(bad[:40]) or 'all as the game needs them'); sys.exit(bool(bad))
