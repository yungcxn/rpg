# turtle.py [sets]: r8, the purple thorn warrior whose BODY grows with the level. a grows up | b thorns break through him | c down on his fists |
# d sheds his skin | e the neck comes out. all drawn by rig.py, numbers in specs.py
import os, sys
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D)
from rig import *
D8 = lambda a, b: [int(a <= i < b) for i in range(8)]
mir = lambda pts: [(63 - p[0], *p[1:]) for p in pts]
def shellthorns(f, sh, th, dy):
    cx, cy, rx, ry = sh
    for ang, w, n, bend in th:
        for m in ((1, -1) if ang else (1,)):
            a = math.radians(ang) * m; x, y = cx + rx * .78 * math.sin(a), cy - ry * .78 * math.cos(a)
            thorn(f, x, y, w * 1.28, x + (n + rx * .22) * math.sin(a), y - (n + ry * .22) * math.cos(a), bend * m, dy=dy)
def front(f, P, c, h, r):
    shellthorns(f, P['shell'], P['th'], c); dome(f, *P['shell'], P.get('seam', 0), dy=c)
    for m in (0, 1):
        g = mir(P['leg']) if m else P['leg']; f.put(limb(g, SK if not m else FAR)); x, y, _ = g[-1]; hand(f, x + (-1 if not m else 1), 45, P.get('toes', 3))
    f.put(limb(P['trunk'], '22233'), dy=c); plates(f, P['belly'], P['rows'], dy=c)
    for m in (0, 1):
        g = mir(P['arm']) if m else P['arm']; f.put(limb(g, SK, .06 if not m else -.12), dy=r); x, y, rr = g[-1]; hand(f, x, P['claw'], P.get('fing', 3), dy=r)
    for t in P.get('body', ()): horn_pair(f, *t, dy=r)
    n, y = P['head']; p = stamp(HEAD[n], 32 - HL[n] // 2 if n != 'S' else 27, y)
    if 'neck' in P:
        g = f.put(limb(P['neck'], '12233'), dy=h); X, Y, R = P['neck'][0]
        q = poly([(X - 3, Y - 7), (X + 4, Y - 7), (X + 4.6, Y + R - 1), (X - 3.6, Y + R - 1)], '789', .42, .75); q = {k: v for k, v in q.items() if k in g}; f.put(q, dy=h)
        f.put({k: 'k' for k in q if (k[1] - round(Y)) % 3 == 0}, ink=False, dy=h, keep=True)
    for t in P.get('horn', ()): horn_pair(f, *t, dy=h)
    f.put(p, dy=h, keep=True); P.get('last', lambda *a: 0)(f, c, h, r)
def side(f, P, c, h, r, t):
    f.put(limb(P['tail'], '12223'), dy=t, clip=45 if t else 46); f.put({k: v for k, v in limb(P['tail'], '12223').items() if k[1] == 46}, ink=False); g = P['leg']
    for b in P.get('tailth', ()): thorn(f, *b, dy=t)
    dx = P.get('far', 6); f.put(limb([(x + dx, y - 1, q * .9) for x, y, q in g], '33333')); hand(f, g[-1][0] + dx + 2, 44, 2)
    if P.get('farm'): f.put(limb(P['farm'], '33333'), dy=r); hand(f, P['farm'][-1][0], P.get('fclaw', P['claw']), 2, dy=r)
    f.put(limb(P['trunk'], '12233'), dy=c); plates(f, P['belly'], P['rows'], dy=c)
    shellthorns_s(f, P['shell'], P['th'], c); dome_s(f, P['shell'], P.get('seam', 0), c)
    f.put(limb(P['neck'], P.get('necktone', '12233')), dy=c if not P.get('long') else h)
    for b in P.get('neckth', ()): thorn(f, *b, dy=h)
    f.put(limb(g, SK)); hand(f, g[-1][0] + 2, 45, 3)
    f.put(limb(P['arm'], SK, .06), dy=r); hand(f, P['arm'][-1][0] + 1, P['claw'], 3, dy=r)
    for b in P.get('body', ()): thorn(f, *b, dy=r)
    n, x, y = P['head']; 
    for b in P.get('horn', ()): thorn(f, *b, dy=h)
    f.put(stamp(SIDE[n], x, y), dy=h, keep=True); P.get('last', lambda *a: 0)(f, c, h, r)
def turned(x, y, a): c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); return x * c - y * s, x * s + y * c
def dome_s(f, sh, seams, dy):  # half a shell seen from the side, tilted by a: flat towards the back it grows on
    cx, cy, rx, ry, a = sh; p = {}
    for (x, y), v in ell(cx, cy, max(rx, ry), max(rx, ry), 'aabbc').items():
        u, w = turned(x - cx, y - cy, -a)
        if u <= rx * .35 and (u / rx) ** 2 + (w / ry) ** 2 <= 1: p[x, y] = tone('aabbc', -.2 + (x - cx) / rx * .8, (y - cy) / ry, .05)
    f.put(p, dy=dy); s = {}
    for h in (-.52, -.05, .42):
        x0, y0 = turned(-rx * 1.1, ry * h, a); x1, y1 = turned(rx * .4, ry * h - 1, a)
        for q in line([(cx + x0, cy + y0), (cx + x1, cy + y1)], p): s[q] = 'k'
    if seams:
        for h in (-.52, .42):
            x0, y0 = turned(-rx * .72, ry * h, a); x1, y1 = turned(rx * .2, ry * h - 1, a)
            for q in line([(cx + x0, cy + y0), (cx + x1, cy + y1)], p): s[q] = 'L'
    f.put(s, ink=False, dy=dy, keep=True)
def shellthorns_s(f, sh, th, dy):
    cx, cy, rx, ry, a = sh
    for h, w, n, bend in th:  # h: -1 top .. 1 foot along the back
        k = math.sqrt(max(0, 1 - h * h)); x, y = turned(-rx * k * .75, ry * h, a); ang = math.atan2(h * .55 - .45, -k); X, Y = math.cos(ang) * n, math.sin(ang) * n
        X, Y = turned(X, Y, a * .5); thorn(f, cx + x, cy + y, w * 1.25, cx + x + X - rx * .2, cy + y + Y, bend, dy=dy)
exec(open(D + '/specs.py').read())
def draw(s, face, L, i):
    B = BEAT[s]; c, h, r, t = (D8(*B[k])[i] for k in ('chest', 'head', 'arm', 'tail')); f = Fig(); P = SPEC.get((s, face, L))
    front(f, P, c, h, r) if face == 'down' else side(f, P, c, h, r, t)
    return f.rows({k: v if len(v) == 8 else v * 8 for k, v in ROADS[s][L].items()}, i)
if __name__ == '__main__':
    for s in sys.argv[1] if len(sys.argv) > 1 else 'abcde':
        for face in ('down', 'right'):
            for L in (1, 2, 3): glyph.save([draw(s, face, L, i) for i in range(8)], 'r8_turtle', f'{s}_{face}_{L}')
