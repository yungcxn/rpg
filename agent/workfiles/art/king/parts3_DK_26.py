# parts3_DK_26.py: what DK_26, DK_9, DK_13 share: a dressed man under the player's head, cloth as a patch that can be pulled at any corner, crowns that lag, marks on the grass
from parts_e import *
from eyes3 import eyes
def lerp(a, b, k): return a + (b - a) * k
def soft(k): k = max(0., min(1., k)); return k * k * (3 - 2 * k)
def keyed(t, keys, per=N):                            # eased between (step, value) keys, round the loop
    t %= per; ks = [*keys, (keys[0][0] + per, keys[0][1])]
    if t < ks[0][0]: t += per
    for (a, p), (b, q) in zip(ks, ks[1:]):
        if a <= t < b: return lerp(p, q, soft((t - a) / (b - a)))
    return ks[0][1]
def patch(P, tone, nu=46, nv=46):                     # cloth: P(u, v) -> x, y; tone(u, v, x, y) -> letter; a px takes the sample nearest to its middle
    o = {}
    for i in range(nu + 1):
        for j in range(nv + 1):
            u, v = i / nu, j / nv; q = P(u, v)
            if q is None: continue
            k = (round(q[0]), round(q[1])); e = (q[0] - k[0]) ** 2 + (q[1] - k[1]) ** 2
            if k not in o or e < o[k][0]: o[k] = (e, u, v)
    r = {k: tone(u, v, *k) for k, (_, u, v) in o.items()}; return {k: c for k, c in r.items() if c and c != '.'}
def quad(a, b, c, d, sag=lambda u, v: (0, 0)):         # four corners a b (above) c d (below): straight pulled cloth
    def P(u, v):
        s = sag(u, v); return tuple((a[k] * (1 - u) + b[k] * u) * (1 - v) + (c[k] * (1 - u) + d[k] * u) * v + s[k] for k in (0, 1))
    return P
def fold(s): return lambda u, v, x=0, y=0: pick(s, u)
def g(x0, y1, text):                                  # a grid by its lowest row
    n = len(text.split()); return rows(x0, y1 - n + 1, text)
def cut(px, f): return {p: c for p, c in px.items() if f(*p)}
def late(fr, t, n=1): return at(fr.act, fr.dir, (t - n) % N).bob if fr.act == 'walk' else fr.bob
def head(fr, hair, face): return {p: (hair if fr.part[p] in ('hair', 'ink') else face).get(c, c) for p, c in headpx(fr).items()}
def side(fr): return fr.dir if fr.dir in ('down', 'up') else 'right'
def flip(px, right): return px if right else mirror(px)
SWING = (2, 1, -1, -2, -1, 1)
def legs(fr, a, b, boot, sole, top=-3):               # two legs that step: a lit, b dark
    s = steps(fr); o = {}
    if fr.dir in ('down', 'up'):
        for x, dy in ((-4, s['l']), (1, s['r'])):
            q = {(x + j, y): (a, a, b)[j] for y in range(top, dy - 1) for j in range(3)}; q |= {(x + j, dy - 1): (boot, boot, sole)[j] for j in range(3)}; o.update(rim(q))
        return o
    for (dx, dy), far in ((s['far'], 1), (s['near'], 0)):
        q = {}
        for y in range(top, 0):
            x = round(-1.5 + dx * (y - top) / (-1 - top)); low = y == -1
            for j in range(4 if low else 3): q[x + j, y + dy] = sole if low and (far or j == 3) else boot if low else b if far or j == 2 else a
        o.update(rim(q))
    return o
def arm(fr, k, a, b, hand, x=None, y=-9, n=5):        # front and back: k -1 the left on the screen, 1 the right; from the side the near one
    s = steps(fr); o = {}
    if fr.dir in ('down', 'up'):
        x = x if x is not None else (-7 if k < 0 else 5); m = n + (s['r'] if k < 0 else s['l'])
        for i in range(m): o |= {(x + j, y + i): (a, b)[j] for j in (0, 1)}
        o |= {(x, y + m): hand[0], (x + 1, y + m): hand[1]}
    else:
        d = SWING[fr.i] * (1 if fr.act == 'walk' else 0)
        for i in range(n + 1):
            q = round(-1.5 + (x or 0) + d * (i / n) ** 1.4 * 1.2)
            for j in range(3 if i < n - 1 else 2): o[q + j, y + i] = hand[min(j, 1)] if i == n else (a, a, b)[j] if j < 2 or i < n - 1 else b
    return rim(o)
def onto(fr, t, a, px):                               # a thing left on the ground a steps ago
    dx, dy = drift(fr, a); return {p: c for p, c in move(px, dx, dy).items() if -33 <= p[0] <= 32 and -45 <= p[1] <= 19}
def inside(px): return {p: c for p, c in px.items() if -33 <= p[0] <= 32 and -45 <= p[1] <= 19}
def done(body, fr, front={}, glow={}, ground={}, behind={}):
    return Look(close(inside({**behind, **body, **front})), glow=inside(glow), ground=inside(ground))
def crown(grid, fr, t, x0=-7, y=-17, k=0., wide=4, at0=2, over='so', lift=0, dx=0):
    n = len(grid.split()); px = bend(rows(x0, y - n, grid), k, 1, wide)
    px = glint(px, t, over, at0, 24, 34, -14)
    return rim(move(px, dx, late(fr, t) + lift))
