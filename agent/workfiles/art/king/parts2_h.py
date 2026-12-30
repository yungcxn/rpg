# parts2_h.py: what DK_h2, DK_l2, DK_n share: the player's own man in other cloth: his head dimmed, a trunk of his width, two legs that step, licks of smoke
from parts_g import SW, n4, plug, closed, whole, cell, tail, breath, turned
from parts_g import rim as edged
from parts_k import *
from parts_e import steps
def folds(*p): return [(a, b, c) for a, b, c in p]
def dim(fr, table): return {p: table.get(c, c) for p, c in headpx(fr).items()}
def legs(fr, a, b, top=-4):                                      # front and back: two legs with grass between them; from the side one passes the other
    s = steps(fr); o = {}
    if fr.dir in ('down', 'up'):
        for x, dy in ((-4, s['l']), (2, s['r'])): o.update(edged({(x + j, y): (a, b)[j] for y in range(top, dy) for j in (0, 1)}))
        return o
    for (dx, dy), f in ((s['far'], 1), (s['near'], 0)):
        g = {}
        for y in range(top, 0):
            x = round(-1 + dx * (y - top + 1) / -top)
            for j in range(3 if y == -1 else 2): g[x + j, y + dy] = b if j or f else a
        o.update(edged(g))
    return o
def trunk(fr, fold, lo=-3, wide=0):                              # the coat over them, the player's 13 px
    b = fr.bob
    K = [(-11 + b, -4, 3), (-9 + b, -6 - wide, 5 + wide), (-6, -5, 4), (lo, -6, 5)] if fr.dir != 'right' else [(-11 + b, -4, 2), (-8 + b, -4, 3), (-5, -3, 2), (lo, -4, 3)]
    return edged(cloth(span(K), fold))
def arms(fr, a, b, hand, drop=5):
    s = SW[fr.i] if fr.act == 'walk' else 0; y = -9 + fr.bob; o = {}
    def arm(x0, x1, y1, tone):
        n = y1 - y; return edged({(round(x0 + (x1 - x0) * (v - y) / n) + j, v): hand if v == y1 else tone[j] for v in range(y, y1 + 1) for j in (0, 1)})
    if fr.dir == 'right': return arm(-1, -1 + 2 * s, y + drop, (a, b))
    o.update(arm(-7, -7, y + drop + s, (a, b))); o.update(arm(5, 5, y + drop - s, (b, b))); return o
def lick(root, long, w, t, ph, a0, a1, curl=38, red=(.2, .55), turns=2):   # black smoke: it leaves him broad, a wave runs up through it, its edge billows, the end thins and bends over; a0, a1: its way at the root and at the end, degrees, 0 right 90 up
    (x, y), n, at_ = root, round(long * 3), {}
    for i in range(n + 1):
        k = i / n; r = max(.5, w / 2 * (1 - k ** 1.5) ** .9 * (1 + .22 * math.sin(2 * math.pi * (2.3 * k - turns * t / N + ph)) * min(1, 3 * k)))
        for p in range(math.floor(x - r), math.ceil(x + r) + 1):
            for q in range(math.floor(y - r), math.ceil(y + r) + 1):
                if math.hypot(p - x, q - y) <= r: at_.setdefault((p, q), k)
        g = math.radians(a0 + (a1 - a0) * k ** .7 + curl * min(1, 2 * k) * math.sin(2 * math.pi * (k - turns * t / N + ph))); x += math.cos(g) / 3; y -= math.sin(g) / 3
    o = {}
    for (p, q), k in at_.items():
        lit = (p - 1, q) not in at_ or (p, q - 1) not in at_; low = (p + 1, q) not in at_ or (p, q + 1) not in at_
        o[p, q] = ('n' if k > .8 or k < .1 else 'b') if lit and not (low and k < .7) else 'p' if low and red[0] < k < red[1] else 'n' if (p - 2, q - 2) not in at_ and .15 < k < .6 else 'k'
    return o
def keep(px): return {p: c for p, c in px.items() if -32 < p[0] < 32 and -49 < p[1] < 20}
