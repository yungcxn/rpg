# parts_g.py: helpers of the sets g h DK_g DK_h: cloth out of keyed rows, fur, arms, crowns out of grids, small drawn clusters
from kingkit import *
SW = [1, 1, 0, -1, -1, 0]
def n4(p): x, y = p; return ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))
def rim(px):                                          # ink round it, single holes closed
    out = ink(px); near = {q for p in out for q in n4(p) if q not in out}
    for q in near:
        if all(r in out for r in n4(q)): out[q] = 'k'
    return out
def plug(*layers):                                    # 1 px holes between the layers, as px to lay behind
    out = {}
    for l in layers: out.update(l)
    return {q: 'k' for p in out for q in n4(p) if q not in out and all(r in out for r in n4(q))}
def span(keys, dx=lambda y: 0):
    sp = {}
    for (y0, l0, r0), (y1, l1, r1) in zip(keys, keys[1:]):
        for y in range(y0, y1 + 1): k = (y - y0) / max(1, y1 - y0); s = dx(y); sp[y] = (round(l0 + (l1 - l0) * k + s), round(r0 + (r1 - r0) * k + s))
    return sp
def cloth(keys, folds, dx=lambda y: 0, hem=None, bend=lambda y: 0):   # folds: [(u to which it reaches, letter)], one long fold each; hem(x) rows more under the last
    sp = span(keys, dx); px = {}; last = max(sp)
    def tone(x, y, l, r): u = (x - l + .5) / (r - l + 1) + bend(y); return next((c for e, c in folds if u <= e), folds[-1][1])
    for y, (l, r) in sp.items():
        for x in range(l, r + 1): px[x, y] = tone(x, y, l, r)
    if hem:
        l, r = sp[last]
        for x in range(l, r + 1):
            h = hem(x)
            for j in range(1, h + 1): px[x, last + j] = tone(x, last, l, r)
            for j in range(0, -h): px.pop((x, last - j), None)
    return px, sp
def shift(t, act, d, amp=1.):                         # how far cloth hangs to a side at depth k 0..1: swings behind the step, sighs when he stands
    i = t % 6
    if act == 'walk': return lambda k: amp * k * math.sin(2 * math.pi * (i / 6 - .15 - .25 * k)) * 1.3
    return lambda k: amp * k * .75 * wave(t, 1, -.2 * k)
def breath(fr, t): return 0 if fr.act == 'walk' else (1 if t % 8 >= 4 else 0)
def limb(x0, y0, x1, y1, a, b, hand='', w=2):         # an arm w wide from the shoulder to the hand
    px = {}; n = max(1, y1 - y0)
    for y in range(y0, y1 + 1):
        x = round(x0 + (x1 - x0) * (y - y0) / n)
        for j in range(w): px[x + j, y] = (hand[min(j, len(hand) - 1)] if hand and y >= y1 - 1 else (a if j == 0 else b))
    return px
def fur(line, deep, t=0, cols='Wyb', jag=(0, 1, 2, 1, 0, 2), up=(0, 1, 0, 1, 0, 0)):  # tufts hung on a line {x: y}: light above, blue between the locks
    px = {}
    for x, y in line.items():
        lo = y + deep + jag[x % len(jag)]; hi = y - up[x % len(up)]
        for v in range(hi, lo + 1): k = (v - hi) / max(1, lo - hi); px[x, v] = cols[0] if k < (.62 if x % 3 else .4) else cols[1] if k < .95 or x % 3 else cols[2]
    return px
def grid(text, x0, y0, fill=None):
    px = rows(x0, y0, text); return {p: (fill(*p) if c == '*' else c) for p, c in px.items()}
def tail(t, n, i, seed=0): return ((t + i * N / n) % N) / N   # the age 0..1 of the i-th of n clusters
def cell(shape, x, y): return rows(round(x), round(y), shape)
def under(px, dark): return {p: c for p, c in px.items() if p not in dark}
def turned(dress):                                    # left is the right drawing turned over, with his own left head
    def f(fr, level, t): return closed(g(fr, level, t))
    def g(fr, level, t):
        if fr.dir != 'left': return dress(fr, level, t, headpx(fr) if fr.dir != 'up' else {p: c for p, c in fr.px.items() if p[1] <= fr.head[3] + 1 and fr.part[p] in ('hair', 'ink')})
        q = dress(at(fr.act, 'right', t), level, t, mirror(headpx(fr))); return Look(*(mirror(getattr(q, k)) for k in ('body', 'behind', 'front', 'glow', 'ground')))
    return f
def legs(fr, table, top):                             # his own legs, from row top down, in other cloth
    return {p: table.get(c, c) for p, c in fr.px.items() if p[1] >= top + fr.bob and p[1] > fr.head[3] and not (p[1] < 0 and c == 'k' and all(fr.px.get(q, 'r') == 'r' for q in n4(p)))}
def patch(t, act, d, rx, ry, shapes, back=0., many=.16, cy=0.):     # marks in the ground round his feet: drawn tufts at places of the world, so they stay where they are and he walks through; back: how far they last behind him
    vx, vy = SPEED[d] if act == 'walk' else (0, 0); ox, oy = round(vx * t), round(vy * t); out = {}; m = math.hypot(vx, vy) or 1
    for x in range(-34, 34):
        for y in range(-14, 20):
            X, Y = (x + ox) % 64, (y + oy) % 48
            if X % 4 != (Y // 3 % 2) * 2 or Y % 3: continue
            r = random.Random(X * 97 + Y * 1009); 
            if r.random() > many * 4: continue
            a = (x * vx + y * vy) / m; q = math.hypot((x + (min(0, max(a, -back)) * -vx / m if back else 0)) / rx, (y - cy + (min(0, max(a, -back)) * -vy / m if back else 0)) / ry) + r.random() * .35 + (.02 * back - .02 * back if not back else max(0, -a) / (back + rx) * .5)
            if q < 1: out.update(rows(x, y, shapes[min(len(shapes) - 1, int(q * len(shapes)))] if r.random() < .75 else shapes[-1]))
    return {p: c for p, c in out.items() if -38 < p[0] < 37 and -20 < p[1] < 20}
def drift(shapes, t, n, path):                        # n clusters in turn: path(i, k) -> x, y or None at age k; the shapes are its life
    out = {}
    for i in range(n):
        k = tail(t, n, i); p = path(i, k)
        if p: out.update(cell(shapes[min(len(shapes) - 1, int(k * len(shapes)))], *p))
    return {p: c for p, c in out.items() if -39 < p[0] < 38 and -49 < p[1] < 20}
def closed(q):                                         # the last touch: 1 px holes between the layers filled from behind, own px that meet the grass get their ink
    f = {**q.behind, **q.body, **q.front}; add = {}
    for (x, y), c in f.items():
        if c != 'k':
            for r in n4((x, y)):
                if r not in f: add[r] = 'k'
    for r in {r for p in (*f, *add) for r in n4(p) if r not in f and r not in add}:
        if all(u in f or u in add for u in n4(r)): add[r] = 'k'
    q.behind = {**add, **q.behind}; return q
def whole(px, least):                                  # crumbs smaller than least px fall away
    todo = set(px); out = {}
    while todo:
        st = [todo.pop()]; g = list(st)
        while st:
            x, y = st.pop()
            for r in [(x + a, y + b) for a in (-1, 0, 1) for b in (-1, 0, 1)]:
                if r in todo: todo.remove(r); st.append(r); g.append(r)
        if len(g) >= least: out.update({r: px[r] for r in g})
    return out
