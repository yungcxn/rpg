# check.py: every frame of every level measured: ink outside its sheet cell, the levels' distance, then what is cut at an edge (exit 1):
# a hand the drawn collar hides part of, a px loose on a corner, light cloth open to the ground, ink at the 48 px cell's border, a walk
# whose side points move, a rest pose that is not the pick
import re, sys; sys.path.insert(0, 'agent/workfiles/art/vampire'); import puppet as p
from PIL import Image
cell = {}
for t in open(f'{p.A}/sheet.txt'):
    w = t.split()
    if t[0] != '#' and 'cell' in w: cell[w[0]] = int(w[w.index('cell') + 1])
R = {l: p.render(l) for l in (1, 2, 3)}; wide = {}
for l in R:
    for s, c in R[l].items():
        if s not in cell: continue
        xs = [x for g in c for r in g for x, q in enumerate(r) if q != '.']; need = 2 * max(32 - min(xs), max(xs) + 1 - 32)
        if need > cell[s]: wide.setdefault((l, cell[s]), []).append(f'{s[5:]} {need}')
for k, v in wide.items(): print('level', k[0], 'past its', k[1], 'px cell:', ', '.join(v))
ink = lambda g: {(x, y) for y, r in enumerate(g) for x, q in enumerate(r) if q != '.'}
for a, b in ((1, 2), (2, 3)):
    low = [(len(ink(g) & ink(h)) / len(ink(g) | ink(h)), f'{s[5:]} {i}') for s in R[a] if 'sig' not in s and 'hunch' not in s for i, (g, h) in enumerate(zip(R[a][s], R[b][s]))]
    print(f'levels {a} {b}: shared outline median {sorted(low)[len(low) // 2][0]:.2f}, closest', ', '.join(f'{n} {v:.2f}' for v, n in sorted(low)[-6:]))

bad = []; _, frames = p.parse(1)
for s, fs in frames.items():
    if re.search('_sig_|_hunch|_flash', s): continue
    f = s.rsplit('_', 1)[1]; rest = frames[f'vamp_idle_{f}'][0]; all_marks = p.marks(s)
    for i, fr in enumerate(fs):
        nx, ny = p.neck(s, f, i, fr, rest); marks = all_marks[i]
        for l in R:
            g = R[l][s][i]; name = f'{s[5:]} {i} L{l}'; body = ink(g); head = p.head_px(f, nx, ny, p.bows(s, i))
            if any(x < 9 or x > 54 or y < 1 for x, y in body): bad.append(f'{name}: ink at the cell border')
            if '_change_' in s or '_wings_' in s: continue
            for k, a in (('hand', 'arm_r'), ('hand_l', 'arm_l')):  # the rig's hand shows whole or not at all
                arm = p.got.get((a, s)); rig = {(x, y) for y, r in enumerate(arm[i]) for x, c in enumerate(r) if c == 'W'} if arm else set()
                dx, dy = (round(marks[k][n] + (8, 0)[n] - p.rnd(fr['marks'][k][n])) for n in (0, 1)); rig = {(x + dx, y + dy) for x, y in rig}
                seen = {q for q in rig if q not in head and g[q[1]][q[0]] == 'W'}; hid = rig & head
                if seen and hid: bad.append(f'{name}: {k} cut by the head, {len(hid)} of {len(rig)} px')
            bad += [f'{name}: loose px {q}' for q in p.loose([list(r) for r in g]) if q not in head]
            bad += [f'{name}: open {g[y][x]} at {x},{y}' for x, y in sorted(body - head) if g[y][x] in 'rW' and any(q not in body for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))]
    if '_walk_' in s and f != 'right':  # seen from ahead the wide coat's side points stand still against the head: moving they are arms
        for l in (2, 3):
            tips = [[e(x for x, y in ink(R[l][s][i]) if 34 <= y - p.RIDE[i] <= 39) for e in (min, max)] for i in range(len(fs))]
            bad += [f'{s[5:]} L{l}: a side point moves {max(t) - min(t)} px' for t in zip(*tips) if max(t) - min(t) > 1]
for f in ('down', 'right'):  # what the moving frames are made of, put together at rest, is the pick
    s = f'vamp_idle_{f}'; fr = frames[s][0]
    for l in (1, 2, 3):
        g = p.worn(p.pose(l, f, fr, fr, {k: p.got[k, s] for k in p.LAYERS}, 0, s), False); q = p.pick(l, f, 0); lost = [(x, y) for y in range(48) for x in range(64) if q[y][x] != g[y][x]]
        if lost: bad.append(f'rest {f} L{l}: not the pick at {lost}')
print(len(bad), 'cut at an edge'); print('\n'.join(bad[:60])); sys.exit(bool(bad))
