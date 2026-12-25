# body_pale.py: the pale alien of the Colony, three looks. palea the long skull: second hands shut his eyes, then open him. paleb more than one: skulls on bent necks.
# palec the shell, the pick: a torn pale case, what lives in it comes out level by level. his parts for a weapon: claw, clawfar (the arms of what lives in him, from level 2), head, face
import functools, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import scene, alien, body                           # scene first: alien.py puts a scene.py of others ahead on the path
from alien import CX, FEET, tentacle, line, ink, lerp
from scene import P, Key, EASE, Cell, soft
KINDS, LOOP, PARTS = ('palea', 'paleb', 'palec'), 64, os.environ.get('PALE_PARTS', alien.MINE + '/parts')
TRUNK, HEAD = ('hem', 'hold', 'holdfar', 'hind', 'sleeve'), ('lid', 'bud', 'second', 'third', 'face', 'hollow')
alien.ROLE.update({'legfar': 'legs', 'claw': 'hang', 'clawfar': 'hang', **{n: 'trunk' for n in TRUNK}, **{n: 'head' for n in HEAD}})
for k in KINDS:
    alien.TONES.update({(k, l): dict(arm='bbn' if (k, l) == ('palec', 2) else 'WWy', leg='WWy', limb='bnn' if k == 'palec' else 'WWy', tip='n' if k == 'palec' else 'W', skin='Wyb') for l in (1, 2, 3)}); scene.GAIT[k], scene.LEAP[k] = scene.GAIT['grey'], scene.LEAP['grey']; scene.REST[k] = P()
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
HALF = '''WWWWW.................
WWWWWWWWWWWWy.........
.WyyyWWWWWWWWWWyy.....
..bbbyyyyWWWWWWWyyy...
.....nbbbyyyyWWyyyyyb.
........nnnbyyyyyyyyyb'''.split()                     # the lid half down
def _a(n, px, l, f, t, w):
    side = f == 'right'; up = S(w) > .3; g = slow(2 * w)
    if n == 'head' and side and l < 3: return way(px, lambda x, y: (0, -(up and x < (-8 if l == 1 else -11))))
    if n == 'holdfar' and side and l == 2: return way(px, lambda x, y: (0, -(up and y < -16)))
    if n == 'hold' and side and l == 2: return way(px, lambda x, y: (0, -(up and y < -17)))
    if n == 'hold' and l == 2: return way(px, lambda x, y: ((x > 0) - (x < 0) if t % LOOP // 4 % 8 == (y + 26) // 2 % 5 and abs(x) < 7 else 0, 0))      # one finger after another lets go and lies down again
    if n == 'lid' and side and g > .8: return {(-16 + x, -29 + y): c for y, r in enumerate(HALF) for x, c in enumerate(r) if c != '.'}
    if n == 'lid' or n == 'hold' and not side: return way(px, lambda x, y: (0, g > .8))
    return px
def _b(n, px, l, f, t, w):
    side = f == 'right'; bob = S(w); two = l > 1
    if n == 'bud': px = way(px, lambda x, y: (0, .8 * slow(w, 1)))
    if n == 'head': px = way(px, lambda x, y: ((1.4 if two else .9) * S(w), 0))
    if n == 'second': px = way(px, sway(w + 2.2, -13, 5, 1.6))
    if n == 'third':
        if t % LOOP in (30, 31, 32, 33): px = {(x, y): 'k' if c == 'W' and ((x, y) in {(10 - 6, -26), (11 - 6, -26)} if side else y == -24 and x in (-5, -4, 3, 4)) else c for (x, y), c in px.items()}
        px = way(px, sway(w + 4, -17, 5, 1.2))
    if n in ('legs', 'legfar'): px = way(px, sway(w - (.9 if n == 'legfar' else 0), -9, 9, 1.4, up=False))
    if n == 'hind': px = way(px, sway(w - 1.4, -10, 9, 1.3, up=False, pair=not side))
    return way(px, lambda x, y: (0, -1 - round(1.1 * bob)))
# ---- palec, what lives in the case: its eyes, each on its own
LOOK = {(1, 'right'): -1, (1, 'down'): 3, (2, 'right'): -1, (2, 'down'): -1, (3, 'right'): 0, (3, 'down'): 0}        # px an eye goes along the tear as it looks about
def eyes(px, l, f):                                 # every eye as its px: white with the dark to its left, below the brow
    low = -40; left = {(x, y) for (x, y), c in px.items() if c == 'W' and y >= low and any(px.get((i, y)) == 'n' for i in range(-14, x))}; out = []
    while left:
        todo = [min(left)]; one = set(todo); left -= one
        while todo: x, y = todo.pop(); near = {(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)} & left; left -= near; one |= near; todo += near
        if l == 3 or all(px.get(q, 'n') == 'n' or q in one for x, y in one for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))): out.append(one)
    return sorted(out, key=min)
def looked(px, l, f, t, shut=False):
    if f == 'up': return px
    out = dict(px); E = eyes(px, l, f); t %= LOOP; go = LOOK[l, f] * EASE['both'](max(0, min(1, (t - 14) / 6))) * EASE['both'](max(0, min(1, (44 - t) / 6)))
    for j, e in enumerate(E): out.update({q: 'n' for q in e})
    if shut: return out
    for j, e in enumerate(E):
        a = ((30, 8, 57)[(l - 1) * (j + 1) if l < 3 else 0] if l < 3 else 9 + j * 17) % LOOP
        if a <= t < a + 4: out.update({(x, y): 'b' for x, y in e if y == max(b for _, b in e)}) if len(e) > 2 and t in (a, a + 3) else None; continue
        for x, y in e:
            q = x + round(go), y + (round(go) > 3)
            if px.get(q) in ('n', 'b', 'W'): out[q] = 'W'
    return out
def peep(t): return EASE['both'](max(0, min(1, (t - 44) / 5))) * EASE['both'](max(0, min(1, (63 - t) / 7)))
def _c(n, px, l, f, t, w):
    side = f == 'right'
    if n == ('face' if side or l < 3 else 'head'): px = looked(px, l, f, t, bool(ST.get('shut')) or bool(ST.get('out')))
    if n == 'face' and l == 3: px = way(px, lambda x, y: (slow(w) > .5, 0))
    if n == 'face' and l == 1: d = round(2 * peep(t % LOOP)); px = {(x, y + d): c for (x, y), c in px.items()}      # shy: it goes down in the case until only its eye is over the lip, and comes up again
    if n == 'face' and l == 2: d = round(2 * peep(t % LOOP)); px = {(x + d * (1 if side else 0), y + (d + 1) // 2): c for (x, y), c in px.items()}       # bolder: it leans out over the lip
    if n == 'face' and l < 3 and ST.get('duck'): px = {(x, y + round(ST['duck'])): c for (x, y), c in px.items()}
    if n == 'hem': px = way(px, sway(w - .8, -9, 6, 1.2, up=False))
    if n == 'arm': px = way(px, sway(w - 1, -14, 7, 1.5, up=False))
    if n == 'head' and l == 3 and f != 'up' : px = way(px, sway(w, -24, 7, -1.1))
    if n in ('claw', 'clawfar'): px = way(px, sway(w - (n != 'claw'), -16, 11, 1.6 if l == 2 else 1.2, up=False, pair=not side))
    return px
# ---- he hangs from his own hood: the hood goes level as if on a line, all of him swings under it, both feet together. ST: how he hangs in the cell being drawn
ST = {}; NECK = -18
def hung(h):                                        # px of his drawing -> px as he hangs: below the neck along the swing, above it round the neck by tilt
    a0, v, side = h['ang'], h['vel'], h['f']; H = h['high']; lie = 0 if h.get('fold') else min(1, max(0, (14 - H) / 5)); low = min(1, H / 18) if not lie else 1; floor_ = H - 5 * lie; X, Y = [0.0], [0.0]; A = []
    for i in range(48):                             # half px of him, from the neck down
        a = a0 - v * h.get('whip', 2.2) * i / 36
        if side == 'right': u, d = math.sin(math.radians(a)), math.cos(math.radians(a))
        else: u, d = math.sin(math.radians(h['roll'] * (i / 36) ** .5)) , max(h.get('least', .2), math.cos(math.radians(a)) + (.42 if side == 'down' else -.42) * math.sin(math.radians(a)))
        d *= low
        if lie and Y[-1] + .5 * d > floor_: u, d = h['lay'], 0
        X.append(X[-1] + .5 * u); Y.append(min(Y[-1] + .5 * d, max(Y[-1], H)) if side != 'right' and not lie else Y[-1] + .5 * d); A.append((u, d))
    A.append(A[-1]); t = math.radians(h['tilt']); c, s = math.cos(t), math.sin(t)
    def at(x, y):
        if y <= NECK: q = y - NECK; x0 = x; return x0 * c - q * s + h['dx'], x0 * s + q * c - H
        i = min(48, max(0, round((y - NECK) * 2))); (u, d) = A[i]; m = math.hypot(u, d) or 1; n = (d / m, -u / m) if side == 'right' or lie else (1, 0); return X[i] + x * n[0] + h['dx'], Y[i] + x * n[1] - H
    return at
SHOULDER = {(2, 'right'): (4, -15), (3, 'right'): (3, -18), (2, 'down'): (5, -16), (3, 'down'): (8, -18)}
STREAM = '''WWWWWyyybbb
.WWWkWyykbn
.WWWkWyyk.n
..WWkWyy..n
..WWk.Wyy..
..Wy..WWy..
...W...Wy..
...W...Wy..
........y..'''.split()                              # the hem as he is drawn along: its points lie together behind him
LIMP = dict(right=([(0, -15), (5, -15), (11, -14)], [(8, -6), (13, -7)]), down=([(-5, -16), (-10, -17), (-13, -15)], [(-15, -8), (-10, -8)]), up=([(5, -16), (10, -17), (13, -15)], [(15, -8), (10, -8)]))
def limp(f, a, far, at):                            # level 1: the empty arm of the case as he swings: the wrist is carried, the fingers only hang from it
    P_, E = LIMP[f]; r = P_[0]; go = at(*r); T = 'yyb' if f == 'up' else 'WWy'; px = {}
    def turn(q, r, a, far=1): c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); x, y = (q[0] - r[0]) * far, (q[1] - r[1]) * far; return r[0] + x * c - y * s, r[1] + x * s + y * c
    W_ = [turn(q, r, a, far) for q in P_]; w = W_[-1]; F = [turn((q[0] - P_[-1][0] + w[0], q[1] - P_[-1][1] + w[1]), w, a * .5) for q in E]
    for j, e in enumerate(F): line(px, w, ((w[0] + e[0]) / 2 + (j - .5) * 2.4, (w[1] + e[1]) / 2), 1, 'Wy'[j]); line(px, ((w[0] + e[0]) / 2 + (j - .5) * 2.4, (w[1] + e[1]) / 2), e, 1, 'Wy'[j])
    px = {**ink(px), **tentacle(W_, 2.8, 2.2, T)}; return {(x + round(go[0] - r[0]), y + round(go[1] - r[1])): c for (x, y), c in px.items()}
def hangs(n, px, l, f, t):                          # one part of him as he hangs
    at = hung(ST)
    if l < 3:
        k = min(1, abs(ST['ang']) / 40 + max(0, 14 - ST['high']) / 5); side = f == 'right'
        if n == 'arm': a = ST['arms'][0]; return limp(f, -a if f == 'down' else a, ST['reach'], at)
        if n == 'legfar': px = {(x - round(3 * k), y): c for (x, y), c in px.items()}
        if n == 'legs' and side: px = {(x + round(k), y): c for (x, y), c in px.items()}
        if n == 'hem' and side and k > .74: px = {(x - 6, y - 10): c for y, q in enumerate(STREAM) for x, c in enumerate(q) if c != '.'}
        if n == 'face':
            E = eyes(px, l, f); px = body.curled({**px, **{q: 'n' for e in E for q in e}}, at) if ST['tilt'] else {(x + round(ST['dx']), y + round(-ST['high'] - NECK)): c for (x, y), c in {**px, **{q: 'n' for e in E for q in e}}.items()}
            for e in E: x, y = min(e); a, b = at(x, y); px.update({(math.floor(a + .5) + i - x, math.floor(b + .5) + j - y): 'W' for i, j in e})
            return px
    if n in ('claw', 'clawfar'):
        side = f == 'right'; rx, ry = SHOULDER[l, 'right' if side else 'down']; left = not side and sum(x for x, _ in px) < 0; r = ((-rx if left else rx), ry); a = ST['arms'][n == 'clawfar'] * (-1 if left else 1); far = ST['reach']
        px = body._warp(px, r, a, far) if abs(a) > 2 or far != 1 else px; x, y = at(*r); return {(i + round(x - r[0]), j + round(y - r[1])): c for (i, j), c in px.items()}
    if n in ('head', 'face', 'hollow') and not ST['tilt']: return {(x + round(ST['dx']), y + round(-ST['high'] - NECK)): c for (x, y), c in px.items()}
    return body.curled(px, at)
def still(h): return not (h['ang'] or h['vel'] or h['roll'] or h['tilt'] or h['dx'] or h['high'] != 18 or any(h['arms']) or h['reach'] != 1)
OVER = dict(paleb=('head', 'second', 'bud', 'third'), palec=('claw',))    # where these lie over him their own ink parts them from him
READ = functools.lru_cache(maxsize=None)(alien.read)
LIVE, NOW = dict(palea=_a, paleb=_b, palec=_c), [0]
_picked, _cell = alien.picked, alien.cell
def picked(kind, level, f):
    if kind not in KINDS: return _picked(kind, level, f)
    p = f'{PARTS}/{kind}{level}_{f}.txt'
    if f == 'up' and not os.path.exists(p): return None
    P_, B, L = READ(p); out = {}; low = set(); w = NOW[0] * math.tau / LOOP; moved = kind == 'palec' and ST and not still(ST)
    if moved: B = {n: [(0, 0)] * 8 for n in B}
    for n, q in sorted(P_.items(), key=lambda v: v[1]['z']):
        px = LIVE[kind](n, alien.piece(q, L, 0), level, f, NOW[0], w)
        if moved: px = hangs(n, px, level, f, NOW[0])
        g = dict(px)
        if n in OVER.get(kind, ()) and f != 'up': g.update({e: 'k' for x, y in px for e in ((x + 1, y), (x - 1, y), (x, y - 1)) if e in low and e not in px})
        low |= set(px); out[n] = body.laid(q, g)
    return out, B, L
def cell(kind, level, f, p, *a, **k):
    NOW[0] = getattr(p, 't', p.i * 8) % LOOP
    if kind == 'palec' and level > 1 and (p.near or p.far): p = scene.copy.copy(p); p.hide = (*p.hide, *(n for n, h in (('claw', p.near), ('clawfar', p.far)) if h))      # a hand that is posed is the hand of what lives in him
    return _cell(kind, level, f, p, *a, **k)
alien.picked, alien.cell = picked, cell
_root = alien.root
def root(n, px, f, kind):
    if n not in ('claw', 'clawfar'): return _root(n, px, f, kind)
    xs = [x for x, _ in px]; top = min(y for _, y in px); return (min(xs) + 1 if f == 'right' or sum(xs) > 0 else max(xs) - 1, top + 3)
alien.root = root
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
# ---- palec moving
def fresh(): return dict(ang=0.0, vel=0.0, roll=0.0, tilt=0.0, dx=0.0, high=18.0, lay=-1, arms=[0.0, 0.0], reach=1.0, out=None, shut=0, duck=0, f='right')
_init = scene.Alien.__init__
def init(s, *a, **k): _init(s, *a, **k); s.swung_ = fresh(); s.led_ = None; s.from_ = (0, 0, 0); s.seen_ = False
scene.Alien.__init__ = init
_tick = scene.Alien.tick
def tick(s):
    x, y, u = s.from_; _tick(s); s.from_ = (s.x, s.y, s.lift); s.rush_ = (s.x - x, s.y - y, s.lift - u) if s.seen_ else (0, 0, 0); s.seen_ = True
    if s.kind != 'palec': return
    h = s.swung_; d = s.led_; s.led_ = None
    if d:
        v = d.pop('vel', None); a = d.pop('ang', h['ang']); h['vel'] = lerp(h['vel'], max(-14, min(14, a - h['ang'])) if v is None else v, .5); h['ang'] = a; h.update(d); return
    h['vel'] = (h['vel'] - .115 * h['ang']) * .86; h['ang'] += h['vel']; h['roll'] *= .8; h['tilt'] *= .7; h['dx'] *= .6; h['high'] = lerp(h['high'], 18, .4); h['reach'] = lerp(h['reach'], 1, .3); h['shut'] = max(0, h['shut'] - 1)
    h['arms'] = [lerp(q, -.5 * h['ang'] - 2 * h['vel'], .3) for q in h['arms']]
    if abs(h['ang']) < 1.6 and abs(h['vel']) < .5: h.update({k: q for k, q in fresh().items() if k in ('ang', 'vel')}); h['arms'] = [q * .6 if abs(q) > 2 else 0.0 for q in h['arms']]
    for k, z in (('roll', 0), ('tilt', 0), ('dx', 0), ('high', 18), ('reach', 1)): h[k] = z if abs(h[k] - z) < (1 if k in ('roll', 'tilt') else .3 if k != 'reach' else .04) else h[k]
scene.Alien.tick = tick
def _hang(s, n, q, k, run):
    """the walk: a swing of all of him every 25 px, the grass is brushed at its lowest point. the run: the hood is drawn on, he streams behind it and skims the grass twice as often"""
    side = s.side_ == 'right'; long = 34 if run else 25; w = q / long * math.tau; mid, a = (46, 15) if run else (4, 25); ang = -(mid + a * math.sin(w)) * k
    reach = (-34 if run else -4) * k; s.led_ = dict(ang=ang, roll=0 if side else (9 if run else 7) * math.sin(w / 2) * k, arms=[reach - (8 if run else 13) * math.sin(w - 1.3) * k, reach - (8 if run else 13) * math.sin(w - 2.6) * k] if side else [(16 if run else 9) * k + 7 * math.sin(w - 1.3) * k, (16 if run else 9) * k + 7 * math.sin(w - 2.6) * k], reach=1 + (.12 * k if run else 0), whip=4 if run else 2.2, dx=2.0 * k if side else 0, tilt=(7 if run else 0) * k if side else 0, high=18)
    if abs(math.sin(w)) < .16 and n > 3 and math.cos(w) * (1 if n else 1) > 0: brushed(s, run)
    return dict(head=(0, (1.4 if run else .6) * k if s.dir == 'down' else 0), phase=w)
def brushed(s, run):
    b = 9 if run else 1; s.c.burst('turf', s.x - b * s.f * (s.side_ == 'right'), s.y - 3, 0, 3 if run else 2, .9, 180 if s.f > 0 else 0, 80, lift=1.0, shape='leaf', rest=14, glow=False)
scene.GAIT['palec'] = _hang
_go = scene.Alien.go
def go(s, *a, **k):                                 # he hardly touches the ground: the kit's sand is not for him, only the grass he brushes
    if s.kind != 'palec': yield from _go(s, *a, **k); return
    steps = _go(s, *a, **k)
    while True:
        s.c.dust = lambda *a, **k: None
        try: next(steps)
        except StopIteration: return
        finally: del s.c.dust
        yield
scene.Alien.go = go
def streak(px, dx, dy, t):                          # he is thrown on faster than the eye goes: his rows (or columns) stay behind as torn white
    v = min(15, math.hypot(dx, dy)); out = {}; across = abs(dx) >= abs(dy); w = -(dx if across else dy) / abs(dx if across else dy); end = {}
    for (x, y), c in px.items():
        a, m = (x, y) if across else (y, x)
        if c != 'k': end[m] = a if m not in end else max(end[m], a, key=lambda q: q * w)
    for m, e in end.items():
        n = v * (.15 + 1.35 * soft(m * 1.1, t * 2.3, 3))
        for i in range(1, round(n) + 1): out[(round(e + w * i), m) if across else (m, round(e + w * i))] = 'W' if i < n * .3 else 'y' if i < n * .7 else 'b'
    return {p: c for p, c in ink({**out, **{p: c for p, c in px.items() if c != 'k'}}).items() if p not in px}
def dweller(s):                                     # what lives in him, out of the case: from the tear to where it has got, in his frame. out: dict(at, high of the bow, size 0 1, arms 0 1)
    o = s.swung_['out']; l = s.level; f = s.side_; m = ST and hung({**ST, 'f': f}); r = {'right': (1, -20), 'down': (2, -20), 'up': (-3, -22)}[f] if l < 3 else (4, -20) if f == 'right' else (-1, -19) if f == 'down' else (1, -23); r = o.get('root') or r; r = m(*r) if m and not still(ST) else r; e = o['at'](); g = o.get('size', 1); d = math.dist(r, e)
    if d < 3: return {}
    n = o.get('bow', 0) * min(1, d / 24); u, v = (e[0] - r[0]) / d, (e[1] - r[1]) / d; px = {}; A = o.get('arms', 0); limbs = {}; N = 3 + (l > 1); t = s.c.t; mid = ((r[0] + e[0]) / 2 + v * n, (r[1] + e[1]) / 2 - abs(u) * n)
    for j in range(N):                              # sinews, each with a bow of its own; they part between the case and it and close at both ends
        z = (j - (N - 1) / 2) / max(1, (N - 1) / 2); b = n + z * min(4 + 1.4 * l, d * .2) + 1.6 * math.sin(t * .9 + j * 2.4) * min(1, d / 30); p = lambda k, h: (r[0] + (e[0] - r[0]) * k + v * h, r[1] + (e[1] - r[1]) * k - abs(u) * h - (abs(v) > .9) * 0 + (0 if abs(u) > .3 else 0)); w = lambda h: h if abs(u) > .3 else h
        ways = [(r[0] + v * z * 2, r[1] - abs(u) * z * 2), (r[0] + (e[0] - r[0]) * .36 + v * b, r[1] + (e[1] - r[1]) * .36 - abs(u) * b), (r[0] + (e[0] - r[0]) * .72 + v * b * .8, r[1] + (e[1] - r[1]) * .72 - abs(u) * b * .8), (e[0] - u * 2 + v * z * 3, e[1] - v * 2 - abs(u) * z * 3)]
        px.update(tentacle(ways, 1.4, 2.8 * g, 'bn' if z > -.2 else 'nn'))
    u, v = e[0] - mid[0], e[1] - mid[1]; q = math.hypot(u, v) or 1; u, v = u / q, v / q
    if A > .1:                                      # its arms go before it
        for z in (1, -1):
            L = (8 + 2.4 * l) * A; bx, by = e[0] - u * 3, e[1] - v * 3; k_ = (bx + u * L * .4 - v * z * (4.5 + l), by + v * L * .4 + u * z * (4.5 + l) - 1); h = (bx + u * L - v * z * 4, by + v * L + u * z * 4 + 1); T = ('WWy', 'yyb')[z < 0] if l == 3 else ('bbn', 'bnn')[z < 0]; a = tentacle([(bx, by), k_, h], 1.9 + .45 * l, 1.8, T)
            for i in (-1, 0, 1): a.update(ink({(math.floor(h[0] + u * j - v * i * (.8 + .5 * j) + .5), math.floor(h[1] + v * j + u * i * (.8 + .5 * j) + .5)): 'n' if l == 3 else 'b' for j in range(0, 3 + (l > 1))}))
            limbs.update({p: c for p, c in a.items() if c != 'k' or limbs.get(p, 'k') == 'k'})
    R, Q = (5.2 + .7 * l) * g, (3.0 + .55 * l) * g; head = {}
    for x in range(-9, 10):
        for y in range(-9, 10):
            a, b = x * u + y * v, -x * v + y * u
            if (a / R) ** 2 + (b / (Q * (1 - .35 * a / R))) ** 2 <= 1: head[math.floor(e[0] + .5) + x, math.floor(e[1] + .5) + y] = 'b' if x * .6 + y < -Q * .55 else 'n'
    if f != 'up':
        E = {1: ((1, -1, 2, 2),), 2: ((1, -2, 2, 2), (-3, -1, 2, 1)), 3: ((1, -3, 3, 2), (-3, -2, 2, 2), (0, 1, 1, 1), (3, 1, 1, 1), (-2, 2, 1, 1))}[l]; w = 1 if u >= -.2 else -1
        for a, b, i, j in E: head.update({p: 'W' for x in range(i) for y in range(j) for p in ((round(e[0]) + (a + x) * w, round(e[1]) + b + y),) if p in head})
    px.update(limbs); px.update(ink(head)); return px
_acell = scene.Alien.cell
def acell(s):
    if s.kind != 'palec': return _acell(s)
    h = s.swung_; h['f'] = s.side_; ST.clear(); ST.update(h, least=.2 if s.level > 2 else .62); o = h['out']; live_ = s.__dict__.get('live'); hid = ()
    if o: hid = ('claw', 'clawfar', 'face')
    if h['shut'] and s.level > 1 and h['shut'] > 6: hid = ('claw', 'clawfar')
    if h['shut'] > 6 and s.level < 3: hid = ('claw', 'clawfar', 'face')         # the case alone
    base = s.live; s.live = lambda: hidden(base(), hid, s.p.hang)
    out = {}
    try:
        q = _acell(s)
        if o: out = dweller(s)
    finally:
        ST.clear()
        if live_: s.live = live_
        else: del s.live
    dx, dy = s.rush_[0], s.rush_[1] - s.rush_[2]; px = q.px
    far = math.hypot(dx, dy)
    if o and 'root' not in o and s.level > 2 and 1.2 < far < 10: dx, dy = dx * 10 / far, dy * 10 / far      # the empty case tears in a short leap too: whole, it is a bare shaft
    if max(abs(dx), abs(dy)) > 6.2 and s.seen_: px = {**streak({p: c for p, c in px.items() if abs(p[0]) < 10} if s.level == 1 and abs(dy) > abs(dx) else px, dx, dy, s.c.t), **px}
    if out: out = {(-x, y): c for (x, y), c in out.items()} if s.f < 0 else out; px = {**out, **px} if s.dir == 'up' or o.get('behind') else {**px, **out}
    return Cell(px, True)
def hidden(p, names, hang): p.hide = (*p.hide, *names); p.hang = hang; return p        # his arms swing by his own hanging, not by the kit's drag
scene.Alien.cell = acell
def _leave(s, d, v=(1, 0)):
    """the leap: what lives in him is out of the tear and there before the case has moved, takes hold, and the empty case is torn after it and shuts over it"""
    side, g, x0, y0, f, l = v[0], v[1], s.x, s.y, s.f, s.level; far = d + (3 if side else 2); s.calm = False; h = s.swung_; body.turf_(s, 1)
    where = [0.0]; land = lambda: ((x0 + f * v[0] * far * where[0] - s.x) * s.f + 4 * abs(side) * (1 - where[0]), y0 + g * far * where[0] - s.y + s.lift - lerp(18, 6, where[0] ** 1.5))
    for i in range(4):                              # it draws back in him: he shrinks a little, swings back, the tear goes dark
        t = EASE['out']((i + 1) / 4); s.led_ = dict(ang=(30 if side else 14 * g) * t, high=18 - 2.4 * t, tilt=-9 * t * side, dx=-1.5 * t * side, arms=[26 * t] * 2 if side else [-10 * t] * 2, shut=2); s.p = P(); yield
    n = 6; o = h['out'] = dict(at=land, size=.7, arms=0, bow=0)
    for i in range(n):
        t = (i + 1) / n; where[0] = 1 - (1 - t) ** 2; o.update(size=lerp(.75, 1, t), arms=min(1, t * 1.7), bow=(11 if side else 0) * math.sin(math.pi * min(1, t * .8 + .1))); s.led_ = dict(ang=lerp(30 if side else 14 * g, -16 if side else 0, t), high=16 + 2 * t, tilt=(-9 + 26 * t) * side, dx=(-1.5 + 4 * t) * side, arms=[0, 0], shut=2); s.p = P(); yield
    for a in (0, 180): s.c.burst('turf', x0 + f * v[0] * far + (12 if a == 0 else -12), y0 + g * far + 1, 0, 2 + l, 1.3, a, 70, lift=1.2, shape='leaf', rest=16, glow=False)
    m = 8
    for i in range(m):                              # the case streams after it, feet last
        t = (i + 1) / m; e = EASE['both'](t ** 1.15); s.x, s.y = x0 + f * v[0] * d * e, y0 + g * d * e; s.lift = 9 * math.sin(math.pi * t ** 1.2) * (1 if side else .8); q = math.sin(math.pi * min(1, t * 1.1)); s.led_ = dict(ang=(-16 - (62 if l < 3 else 24) * q) if side else (-58 * q), high=18, tilt=(17 + (14 if l < 3 else 24) * q) * (1 - max(0, t - .7) / .3 * .6) * side, dx=2.5 * (1 - t) * side, roll=0, arms=[0, 0], shut=2); o.update(arms=1 - .5 * t, bow=0, size=1 - .15 * t); s.p = P(); yield
    h['out'] = None; s.lift = 0; s.x, s.y = x0 + f * v[0] * d, y0 + g * d; body.aside(s, 'turf', 4, 1.0, 7)
    for i in range(6):                              # it is in him again: he swings through once, its eyes open last
        t = (i + 1) / 6; s.led_ = dict(ang=(-6 + 46 * math.sin(t * 2.3)) if side else (-6 + 34 * math.sin(t * 2.3)), high=(16, 15.4, 16, 17, 18, 18)[i], tilt=(-10 * math.sin(t * 2.6)) * side, dx=0, arms=[-20 * math.sin(t * 2.6)] * 2, shut=2 if i < 3 else 0); s.p = P(); yield
    s.p = s.rest; s.calm = True
scene.LEAP['palec'] = _leave
def _knocked(s, way=-1, n=10, far=7):
    """a blow takes the case; what lives in it stays where it was, out of the tear (or, struck from behind, out of the back), and is drawn in again"""
    x0, h, side, f = s.x, s.swung_, s.side_ == 'right', s.f; s.calm = False; keep = [0.0]; hid = s.p.hide
    root = (4, -20) if way < 0 else (-8, -20); stay = lambda: (root[0] + keep[0] * (-way) , root[1] + abs(keep[0]) * .12)
    h['out'] = dict(at=stay, size=.85, root=root, behind=way > 0, arms=.6) if side else None
    for i in range(n):
        t = (i + 1) / n; e = 1 - (1 - t) ** 2.8; s.x = x0 + way * f * far * e; w = math.exp(-t * 2.6); q = math.cos(t * 5.2) * w; keep[0] = (far * e + 7 + s.level) * (1 - EASE['both'](max(0, min(1, (t - .22) / .4))))
        if h['out'] and keep[0] < 7: h['out'] = None
        s.led_ = dict(ang=(-way * 58 * math.sin(min(1, t * 1.25) * 4.4 + .25) * w) if side else -30 * q, roll=0 if side else 26 * way * q, tilt=way * 26 * q * (1 if side else .5), dx=way * 2 * q, high=18 - 2.5 * w * math.sin(min(1, t * 2) * 3.14), arms=[-way * 44 * q, -way * 30 * q], shut=2 if t < .7 else 0); s.p = P(hide=hid); yield
    h['out'] = None; s.p = s.rest; s.calm = True
_struck = scene.Alien.struck
def struck(s, way=-1, n=10):
    if s.kind != 'palec': yield from _struck(s, way, n); return
    s.flash = 2; yield from _knocked(s, way, n)
scene.Alien.struck = struck
def _take(s): body.bits(s.c, s.x + 6, s.y, 14, 'WWyb', 9); yield from _knocked(s, -1, 22, 12)
def _heap(s):                                       # thrown: he flies bent like a hook, arms flung over him; where he lands the case folds straight down under its hood, never on its side; eyes shut, a hand in the grass; then they open and the hood goes up as if drawn
    x, h, l = s.x, s.swung_, s.level; body.bits(s.c, x + 6, s.y, 16, 'WWyb', 13); s.calm = False; low = 5.5
    for i in range(18):
        t = (i + 1) / 18; b = math.sin(min(1, t * 1.5) * math.pi / 2) * (1 - EASE['into'](max(0, (t - .55) / .45))); s.x = x - 46 * (1 - (1 - t) ** 1.9); s.lift = 17 * math.sin(math.pi * t ** .66)
        s.led_ = dict(ang=78 * b, vel=6 * math.cos(i * .7) * b, high=lerp(18, 13, max(0, t - .7) / .3), fold=1, lay=1, tilt=-13 * b + 8 * (1 - b) * t, dx=0, reach=1 + .1 * b, shut=2, arms=[-92 * b - 8 * math.sin(i * .9), -128 * b + 10 * math.sin(i * .9 + 1)]); s.p = P(); yield
    s.lift = 0; body.aside(s, 'turf', 14, 1.4, 13)
    for i in range(24):                             # down through his knees, a bounce, then only breath
        q = math.exp(-i * .24) * math.cos(i * .8); a = 30 * math.exp(-i * .3) * math.sin(i * .9)
        s.led_ = dict(ang=0, vel=0, fold=1, high=low + 7 * max(0, q), lay=1, tilt=(-9 + 17 * q), dx=0, reach=1, shut=2 if i < 14 else 0, duck=4 * (1 - EASE['both'](max(0, i - 13) / 8)), arms=[-a, -a * .7]); s.p = P(); yield
    for i in range(18):                             # up: the hood first, slowly, then as if it had never lain
        t = (i + 1) / 18; u = EASE['both'](t ** 1.25); s.led_ = dict(ang=0, vel=0, fold=1, high=lerp(low, 19, u), lay=1, tilt=-9 * (1 - u) + 10 * math.sin(math.pi * u), dx=0, reach=1, shut=0, duck=0, arms=[16 * math.sin(math.pi * u) - 8 * math.sin(i * .7) * (1 - t), 10 * math.sin(math.pi * u) + 8 * math.sin(i * .7) * (1 - t)]); s.p = P(); yield
    s.swung_.update(ang=9.0, vel=-5.0, fold=0); s.p = s.rest; s.calm = True
    for _ in range(12): yield
body.TAKE['palec'], body.HURL['palec'] = _take, _heap
