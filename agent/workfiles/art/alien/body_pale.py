# body_pale.py: the pale alien of the Colony, three looks to pick from. palea the long skull: a second pair of arms holds it up, then opens it.
# paleb more than one: a head sleeps on his shoulder, wakes to its own neck, a third looks out over both. palec the shell: a dark thing in a pale case, it reaches out, it stands open.
# parts/pale*.txt are the drawings; LIVE is what moves on him at rest, a round is 64 frames (step 2, the walk and the leap: still the grey one's)
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import scene, alien, body                           # scene first: alien.py puts a scene.py of others ahead on the path
from alien import CX, FEET
KINDS, LOOP, PARTS = ('palea', 'paleb', 'palec'), 64, os.environ.get('PALE_PARTS', alien.MINE + '/parts')
TRUNK, HEAD = ('hold', 'holdfar', 'hind', 'inner', 'innerfar', 'innerup', 'chest'), ('lid', 'bud', 'second', 'third', 'face', 'eye')
alien.ROLE.update({'legfar': 'legs', **{n: 'trunk' for n in TRUNK}, **{n: 'head' for n in HEAD}})
for k in KINDS:
    alien.TONES.update({(k, l): dict(arm='WWy', leg='WWy', limb='bbn' if k == 'palec' else 'WWy', tip='W', skin='Wyb') for l in (1, 2, 3)}); scene.GAIT[k], scene.LEAP[k] = scene.GAIT['grey'], scene.LEAP['grey']
S = math.sin
def slow(w, p=0): return .5 - .5 * math.cos(w - p)
def way(px, fn):                                     # each px its own way; a row or a column torn open is closed again
    out = {(x + round(dx), y + round(dy)): c for (x, y), c in px.items() for dx, dy in (fn(x, y),)}
    for x, y in set(px) - set(out):
        if (x, y - 1) in out and (x, y + 1) in out: out[x, y] = px[x, y]
    return out
def sway(w, root, far, a, up=True, pair=False, lag=.8):  # rows slide, the more the farther from the row it holds on by; a pair opens and shuts
    def go(x, y): u = max(0, min(1, ((root - y) if up else (y - root)) / far)); return (a * u ** 1.4 * S(w - lag * u) * (-1 if pair and x < 0 else 1), 0)
    return go
def shut(px, on, lid='k', of='ip'): return {q: (lid if c in of else c) for q, c in px.items()} if on else px
def lids(px): m = min(y for (x, y), c in px.items() if c in 'ip'); return {(x, y): 'y' if c == 'k' and abs(y - m) == 1 else 'k' if c in 'ip' else c for (x, y), c in px.items()}      # a framed eye shut to a line
def eyes(px, t):                                     # many eyes, each shuts at its own time
    def c(q, v):
        if v not in 'Wi': return v
        x = q[0] - (v == 'i'); return 'n' if (t - (x * 13 + q[1] * 29)) % LOOP < 5 else v
    return {q: c(q, v) for q, v in px.items()}
HALF = '''WWWWW.................
WWWWWWWWWWWWy.........
.WyyyWWWWWWWWWWyy.....
..bbbyyyyWWWWWWWyyy...
.....wbbbyyyyWWyyyyyb.
........wwwbyyyyyyyyyb'''.split()                     # the lid half down
def _a(n, px, l, f, t, w):
    side = f == 'right'; up = S(w) > .3; g = slow(2 * w)
    if n == 'head' and side and l < 3: return way(px, lambda x, y: (0, -(up and x < (-8 if l == 1 else -11))))
    if n == 'holdfar' and l == 2: return way(px, lambda x, y: (0, -(up and y < -16)))
    if n == 'hold' and l == 2: return way(px, lambda x, y: (0, -(up and y < -17)))
    if n == 'lid' and side and g > .8: return {(-16 + x, -29 + y): c for y, r in enumerate(HALF) for x, c in enumerate(r) if c != '.'}
    if n == 'lid': return way(px, lambda x, y: (0, g > .8))
    if n == 'head' and l == 3: return {q: ({'i': 'p', 'p': 'w'} if g > .8 else {'p': 'i'} if g < .1 else {}).get(c, c) for q, c in px.items()}
    return px
def _b(n, px, l, f, t, w):
    side = f == 'right'; bob = S(w); two = l > 1
    if n == 'bud': px = way(px, lambda x, y: (0, .8 * slow(w, 1)))
    if n == 'head': px = way(px, lambda x, y: ((1.4 if two else .9) * S(w), 0))
    if n == 'second': px = way(px, sway(w + 2.2, -13, 5, 1.6))
    if n == 'third': px = way(lids(px) if t % LOOP in (30, 31, 32, 33) else px, sway(w + 4, -17, 5, 1.2))
    if n in ('legs', 'legfar'): px = way(px, sway(w - (.9 if n == 'legfar' else 0), -9, 9, 1.4, up=False))
    if n == 'hind': px = way(px, sway(w - 1.4, -10, 9, 1.3, up=False, pair=not side))
    return way(px, lambda x, y: (0, -1 - round(1.1 * bob)))
def _c(n, px, l, f, t, w):
    side = f == 'right'; g = slow(w)
    if n == 'eye' or n in ('face', 'chest') and l < 3 or n == 'head' and side and l < 3: px = shut(px, t % LOOP in ((40, 41, 42, 43) if n != 'chest' else (12, 13, 14, 15)), 'n', 'Wi') if n != 'head' else {q: 'n' if c in 'Wi' and q[0] > 1 and -21 < q[1] < -18 and t % LOOP in (40, 41, 42, 43) else c for q, c in px.items()}
    if n in ('face', 'chest') and l == 3: px = way(eyes(px, t), lambda x, y: (0, -g if n == 'face' else 0))
    if n == 'head' and l == 3: px = way(px, lambda x, y: (-(g > .5) if side or x < 0 else g > .5, 0))
    if n in ('inner', 'innerfar'): px = way(px, sway(w - (n != 'inner'), -13, 10, 1.6, up=False, pair=not side))
    if n == 'innerup': px = way(px, sway(w - 2, -16, 9, 1.7, up=False, pair=not side))
    return px
OVER = dict(paleb=('head', 'second', 'bud', 'third'), palec=('inner',))    # where these lie over him their own ink parts them from him
LIVE, NOW = dict(palea=_a, paleb=_b, palec=_c), [0]
_picked, _cell = alien.picked, alien.cell
def picked(kind, level, f):
    if kind not in KINDS: return _picked(kind, level, f)
    p = f'{PARTS}/{kind}{level}_{f}.txt'
    if f == 'up' and not os.path.exists(p): return None
    P, B, L = alien.read(p); out = {}; low = set()
    for n, q in sorted(P.items(), key=lambda v: v[1]['z']):
        px = LIVE[kind](n, alien.piece(q, L, 0), level, f, NOW[0], NOW[0] * math.tau / LOOP); g = dict(px)
        if n in OVER.get(kind, ()): g.update({e: 'k' for x, y in px for e in ((x + 1, y), (x - 1, y), (x, y - 1)) if e in low and e not in px})
        low |= set(px); out[n] = body.laid(q, g)
    return out, B, L
def cell(kind, level, f, p, *a, **k): NOW[0] = getattr(p, 't', p.i * 8) % LOOP; return _cell(kind, level, f, p, *a, **k)
alien.picked, alien.cell = picked, cell
def alive(cls):
    live_ = cls.live
    def live(s):
        p = live_(s)
        if s.kind in KINDS:
            p.t = s.c.t
            if s.calm: p.i = p.t * 8 // LOOP % 8
        return p
    cls.live = live
alive(scene.Alien); alive(body.Body)
