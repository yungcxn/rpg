# heads.py: heads.txt (faces a facing and size, letters of roles) + HORN (tapered curves behind or over the face) in the
# set's colours -> grids/<set><level>_<facing>.txt and options.txt
import math, os
D = os.path.dirname(os.path.abspath(__file__)); R = 'agent/scratch/bodies/r5_dragon/grids'; OX, OY = 22, 18
#        D M L  E  T  H h
TINT = dict(a=dict(D='w', M='p', L='p', E='o', T='W', H='s', h='u'), b=dict(D='w', M='w', L='u', E='s', T='s', H='u', h='w'),
            c=dict(D='b', M='y', L='W', E='r', T='W', H='W', h='y'), d=dict(D='n', M='n', L='b', E='W', T='W', H='y', h='b'),
            e=dict(D='w', M='u', L='o', E='s', T='W', H='s', h='u'))
faces, paws, cur = {}, {}, None
for l in open(f'{D}/heads.txt'):
    w = l.split()
    if w[:1] in (['face'], ['paw']): cur = (faces if w[0] == 'face' else paws).setdefault((w[1], w[2]), [int(w[3]), int(w[4])])
    elif w: cur.append(w[0])
def curve(pts, n=16):
    out = []
    for k in range(len(pts) - 1):
        p = [pts[max(k - 1, 0)], pts[k], pts[k + 1], pts[min(k + 2, len(pts) - 1)]]
        for j in range(n + 1):
            t = j / n; out.append([0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3) for a, b, c, d in zip(*p)])
    return out
def horn(px, pts, light='H', dark='h'):
    """pts: (x, y, radius) in face px, root first; lit from the upper left; its ink where nothing is yet"""
    own = {}
    line = curve(pts)
    for y in range(-OY, 40):
        for x in range(-OX, 40):
            d, q = min(((math.hypot(x - a, y - b) - r, (a, b, r)) for a, b, r in line), key=lambda v: v[0])
            if d <= 0: own[x, y] = dark if (x - q[0]) * 0.5 + (y - q[1]) > q[2] * 0.3 else light
    for x, y in own:
        for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if (x + a, y + b) not in own: px[x + a, y + b] = 'k'
    px.update(own)
exec(open(f'{D}/horns.py').read())
def lay(px, t, name, mark, pvx, pvy):
    xs = [p[0] for p in px]; ys = [p[1] for p in px]; x0, y0 = min(xs), min(ys)
    open(f'{D}/grids/{name}.txt', 'w').write('\n'.join(''.join(t.get(px.get((x, y), '.'), px.get((x, y), '.')) for x in range(x0, max(xs) + 1)) for y in range(y0, max(ys) + 1)) + '\n')
    return f' paste {mark} {R}/{name}.txt {pvx - x0} {pvy - y0}'
os.makedirs(f'{D}/grids', exist_ok=True); opts = []
HEAD = {'1': (32, 32, 38.6, 28), '2': (32, 29, 42.6, 24), '3': (32, 26, 44.6, 20)}   # the model's mark, FORM head
for s in 'abcde':
    for l in '123':
        for f in ('down', 'right'):
            pvx, pvy, *rows = faces[f, l]; W = max(map(len, rows)); px = {}
            def put(part):
                for pts in part:
                    m, pts = (pts[0], pts[1:]) if isinstance(pts[0], str) else ('', pts)   # 'l' or 'r': one side only
                    if f == 'right' or m != 'r': horn(px, pts)
                    if f == 'down' and m != 'l': horn(px, [(W - 1 - x, y, r) for x, y, r in pts])
            g = HORN.get((s, l, f), {})
            put(g.get('back', []))
            for y, r in enumerate(rows):
                for x, c in enumerate(r):
                    if c != '.': px[x, y] = c
            put(g.get('front', []))
            for (x, y), c in g.get('dots', {}).items(): px[x, y] = c
            t = TINT[s]; line = f'{s}{l} {f}' + lay(px, t, f'{s}{l}_{f}', 'head', pvx, pvy)
            if f == 'down':
                ax, ay, *rows = paws[f, l]; p = {(x, y): c for y, r in enumerate(rows) for x, c in enumerate(r) if c != '.'}
                line += ''.join(lay(p, t, f'{s}{l}_paw', f'paw{k}', ax, ay) for k in (0, 1))
            if (s, l) in CLUB:
                p = {}; spikes, ball = CLUB[s, l]
                for q in spikes[:3 if f == 'down' else 4]: horn(p, [(-x if f == 'down' else x, y, r) for x, y, r in q])
                horn(p, [ball, ball], 'M', 'D'); line += lay(p, t, f'{s}{l}_club_{f}', 'club', 0, 0)
            if (s, l) in SCAR:
                ax, ay, *rows = paws['scar', l]
                line += lay({(x, y): c for y, r in enumerate(rows) for x, c in enumerate(r) if c != '.'}, t | {'S': 'w', 'w': 'o'}, f'{s}{l}_scar', 'scar', ax, ay)
            opts.append(line)
with open(f'{D}/boxes.txt', 'w') as o:
    for (f, l), (vx, vy, *rows) in faces.items():
        x, y = HEAD[l][:2] if f == 'down' else HEAD[l][2:]; x, y = round(x + 0.01) - vx, y - vy
        o.write(f'{f} {l} {x} {y} {x + max(map(len, rows))} {y + len(rows) + 1}\n')
open(f'{D}/options.txt', 'w').write('\n'.join(opts) + '\n')
