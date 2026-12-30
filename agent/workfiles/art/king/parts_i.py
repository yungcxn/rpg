# parts_i.py: what the sets i, j, DK_i, DK_j share: cloth between two edges with folds that fan out, ink, an arm and boots in profile
from kingkit import *
def ring(px, c='k'):                                                                  # px with ink round it
    o = dict(px)
    for (x, y), v in px.items():
        if v == 'k': continue
        for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)): o.setdefault((x + a, y + b), c)
    return o
def edge(keys, y):
    if y <= keys[0][0]: return keys[0][1:]
    for a, b in zip(keys, keys[1:]):
        if y <= b[0]: k = (y - a[0]) / (b[0] - a[0]); return tuple(p + (q - p) * k for p, q in zip(a[1:], b[1:]))
    return keys[-1][1:]
def cloth(keys, base, folds=(), hem=None, sw=None):                                   # keys (y, left, right); folds (u, width, letter, from y[, to y]) in order; hem(u) the lowest row there; sw(k) px sideways, k 0 at the top 1 at the bottom
    o = {}; y0, y1 = keys[0][0], keys[-1][0]
    for y in range(y0, y1 + 1):
        l, r = edge(keys, y); s = sw((y - y0) / max(1, y1 - y0)) if sw else 0; l, r = round(l + s), round(r + s)
        for x in range(l, r + 1):
            if hem is None or y <= hem((x - l) / max(1, r - l)): o[x, y] = base
        for u, w, c, a, *b in folds:
            if y < a or (b and y > b[0]): continue
            f = l + u * (r - l)
            for x in range(math.ceil(f - w / 2), math.ceil(f + w / 2)):
                if (x, y) in o: o[x, y] = c
    return o
def tails(*p):                                                                        # a hem in tails: (u from, u to, lowest row in its middle, at its sides)
    def f(u):
        for a, b, lo, hi in p:
            if a <= u <= b: return round(hi + (lo - hi) * (1 - abs((u - a) / (b - a) * 2 - 1) ** 2))
        return p[-1][3]
    return f
def limb(x0, y0, x1, y1, w, tones, hand=None):                                        # a sleeve w px wide, tones left to right, its hand below
    o = {}
    for y in range(y0, y1 + 1):
        x = round(x0 + (x1 - x0) * ((y - y0) / (y1 - y0)) ** 1.3)
        for j in range(w): o[x + j, y] = tones[min(j, len(tones) - 1)]
    if hand:
        for j in range(w): o[x + j, y1 + 1] = hand[min(j, len(hand) - 1)]
    return o
ARM = (2, 1, 0, -2, -1, 1); FOOT = (-2, -1, 1, 3, 2, 0); LIFT = (0, 1, 1, 0, 0, 0)
def boots(fr, a='u', b='w'):                                                          # in profile, to the right
    o = {}
    for far in (1, 0):
        i = (fr.i + 3 * far) % 6; dx, up = (FOOT[i], LIFT[i]) if fr.act == 'walk' else (1 if far else -1, 0); c = b if far else a; g = {}
        for y in range(-4, 1):
            x = round(-1 + dx * (y + 4) / 4)
            for j in range(3 if y == 0 else 2): g[x + j, y - up] = c if j or far else 'w'
        o.update(ring(g))
    return o
def steps(fr): return {p: c for p, c in fr.px.items() if p[1] >= -2 and c != 'r'}      # his own feet, front and back
def swing(fr): return {p: c for p, c in fr.px.items() if fr.part[p] == 'hand' and p[1] > fr.neck[1]}
def over(*d):
    o = {}
    for q in d: o.update(q)
    return o
def plug(px, c='k'):                                                                  # holes of one px closed
    for x, y in {(x + 1, y) for x, y in px}:
        if (x, y) not in px and all((x + a, y + b) in px for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))): px[x, y] = c
    return px
def crumbs(fr, t, spots, tones, life=7, out=.5, up=.8, form=((0, 0), (0, -1), (-1, 0), (0, 1), (-1, 1))):   # clusters born at spots one after the other, that rise, shrink and stay behind as he walks
    o = {}; vx, vy = SPEED[fr.dir] if fr.act == 'walk' else (0, 0)
    for j, (x, y) in enumerate(spots):
        a = (t + j * 24 // len(spots)) % 24
        if a >= life: continue
        k = a / life; px, py = x + (-1 if x < 0 else 1) * a * out - vx * a * .3, y - a * up - vy * a * .25; n = max(3, round(len(form) * (1 - .5 * k)))
        if not (-36 < px < 35 and -46 < py < 18): continue
        for m, (p, q) in enumerate(form[:n]): o[round(px) + p, round(py) + q] = tones[min(len(tones) - 1, m + int(k * 2))]
    return o
def done(q, fr=None):                                                                 # last pass over a Look: ink where cloth meets grass, no pinholes
    p = flat(q)
    for (x, y), c in p.items():
        if c == 'k' or (fr and fr.px.get((x, y)) == c): continue
        for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if (x + a, y + b) not in p: q.behind[x + a, y + b] = 'k'
    f = flat(q); h = set(plug(dict(f))) - set(f); q.behind.update({s: 'k' for s in h}); return q
