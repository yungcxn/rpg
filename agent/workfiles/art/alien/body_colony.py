# body_colony.py: the Colony's body, the Drifter (drift): a man of war, his face looks out of the dark window of a white float; from behind the sail runs down his back (1) or the coat is torn
# down from it, the dark body seen up inside (2, 3). drawn parts in parts/ (draw/drift.py); here he leans, reaches, swings, draws in and swells. nothing holds him to the ground
import functools, math
import alien, scene
from scene import P, Key, lerp, Cell, ink, tentacle
KIND, FAR = 'drift', (14, 18, 20)                    # FAR: how long his arms are, by level
for l in (1, 2, 3): alien.TONES[KIND, l] = dict(arm='bnn', leg='bnn', limb='bnn', tip='W', skin='Wyb')
scene.REST[KIND] = P()
@functools.lru_cache(maxsize=None)
def drawn(level, f): return alien.read(f'{alien.MINE}/parts/{KIND}{level}_{f}.txt')
_picked, _cell, _arm = alien.picked, alien.cell, alien.arm
alien.picked = lambda kind, level, f: drawn(level, f) if kind == KIND else _picked(kind, level, f)
SHOULDER = dict(right=((2, -13), (6, -13)), down=((-5, -13), (5, -13)), up=((10, -17), (-10, -17)))
HANG = dict(near=(12, -7), far=(-12, -7))             # from behind: where his two arms hang, so that a reach begins and ends there
FLOAT = ('bell', 'sail', 'face', 'look')             # the rest hangs from it
def push(p, f):                                      # how far a px at height y has gone ahead and down with him: all of him goes, his crown first
    k = p.lean * .55 if f == 'right' else 0; s = p.sink; return lambda y: (k * (-(y + 20) * .8 + 12), s)
def away(p): return max(-4, min(4, p.lean * 6))      # facing up he leans into the picture: px the float rises over what it drags along
def arm(kind, level, f, hand, which, p):             # no bones: an arm of the sea, thick where it comes out, frilled, curled at its end
    if kind != KIND: return _arm(kind, level, f, hand, which, p)
    a = SHOULDER[f][which]; dx, dy = push(p, f)(a[1]); a = (a[0] + dx, a[1] + dy); L = FAR[level - 1]; h = alien.reach(a, hand, L)
    o = -1 if f == 'up' and which == 0 else 1; d = math.dist(a, h) or 1; x0, x1 = a[0] * o, h[0] * o          # his right arm from behind is his left one mirrored
    m = ((x0 + x1) / 2 - 2, (a[1] + h[1]) / 2 + min(5, (L - d) * .5 + 1) * (.5 if f == 'up' else 1)); ux, uy = (x1 - m[0]) / d, (h[1] - m[1]) / d
    way = [(x0, a[1]), m, (x1, h[1]), (x1 + ux * 3 - uy * 2, h[1] + uy * 3 + ux * 2 - 2)]
    px = tentacle([(x * o, y) for x, y in way], 2.6 + .3 * level, 1, 'nnn' if which and f == 'right' else 'bnn', 'W', edge=False); return ink(px), (math.floor(h[0] + .5), math.floor(h[1] + .5))
alien.arm = arm
def swung(px, at, deg, drag=0):                      # px turned about a root, each place asks what lies there: no holes
    deg = max(-34, min(34, deg)); d = round(drag)
    if abs(deg) < 1.5 and not d or not px: return px
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg)); r = round(max(math.dist(q, at) for q in px)) + abs(d) + 1; X, Y = round(at[0]), round(at[1]); out = {}
    for x in range(-r, r + 1):
        for y in range(-r, r + 1):
            m = min(1, math.hypot(x, y) / 14); a = x - drag * m; v = px.get((round(X + a * c + y * s), round(Y - a * s + y * c)))
            if v: out[X + x, Y + y] = v
    return out
def nodding(px, at, deg, drag=0):                    # a bud on its stalk: the stalk is swung, the bud hangs upright at its end
    wide = min(y for x, y in px if (x + 1, y) in px); bud = {q: c for q, c in px.items() if q[1] >= wide}; a = math.radians(max(-34, min(34, deg))); x, y = sum(x for x, _ in bud) / len(bud) - at[0], wide - at[1]
    dx = x * math.cos(a) - y * math.sin(a) + drag * min(1, math.hypot(x, y) / 14) - x; dy = x * math.sin(a) + y * math.cos(a) - y
    return {**swung({q: c for q, c in px.items() if q[1] < wide}, at, deg, drag), **alien.moved(bud, dx, dy)}
def puffed(px, puff):                                # the float draws in and swells
    sx, sy = 1 + puff * .16, 1 - puff * .16; X, Y = [x for x, _ in px], [y for _, y in px]; out = {}
    for x in range(math.floor(min(X) * sx) - 1, math.ceil(max(X) * sx) + 2):
        for y in range(math.floor((min(Y) + 16) * sy) - 17, math.ceil((max(Y) + 16) * sy) - 14):
            c = px.get((round(x / sx), round((y + 16) / sy - 16)))
            if c: out[x, y] = c
    return out
def blown(px, p, drag, i):                           # the sail from behind: its foot stays, its edge sways, lies back toward us as he goes, streams ahead of him as he is thrown back; the crest of 1 runs down the whole back and gives less
    foot = max(y for _, y in px); h = foot - min(y for _, y in px); tall = 1 - max(-.5, min(.7, p.lean)) * (.3 if h < 20 else .14); sway = 1.3 * math.sin(i * math.tau / 8) + drag * .5; out = {}
    for x in range(min(x for x, _ in px) - 6, max(x for x, _ in px) + 7):
        for y in range(foot - math.ceil(h * tall), foot + 1):
            k = (foot - y) / (h * tall); c = px.get((round(x - sway * k ** 1.4), round(foot - (foot - y) / tall)))
            if c: out[x, y] = c
    return out
def trailing(px, bend, far):                         # his middle arm from behind: its root stays in the hollow, its end is dragged aside and drawn up
    root = min(y for _, y in px); h = max(y for _, y in px) - root; X = [x for x, _ in px]; out = {}
    for y in range(math.ceil(h * far) + 1):
        for x in range(min(X) - 5, max(X) + 6):
            k = y / (h * far); c = px.get((x - round(bend * k ** 1.6), root + round(y / far)))
            if c: out[x, root + y] = c
    return out
def cell(kind, level, f, p, held=None, off=None, under=None, over=None):
    if kind != KIND: return _cell(kind, level, f, p, held, off, under, over)
    P_, B, L = drawn(level, f); i = p.i % 8; go = push(p, f); out = dict(under or {}); own = {}; hands = []; gone = set(); up = f == 'up'
    hang = p.hang.get('all') or {}; drag = max(-7, min(7, hang.get('drag', 0))); turn = hang.get('turn', 0); puff = hang.get('puff', 0)
    for which, hand, thing in ((1, p.far, off), (0, p.near, held)):
        if hand is None: continue
        limb, at = alien.arm(kind, level, f, hand, which, p); g = dict(limb); g.update(thing(at) if thing else {}); hands.append((which, g)); gone.add('root0' if which else 'root1')
    behind = lambda w: up or f == 'right' and w == 1
    for w, g in hands:
        if behind(w): out.update(g)
    for n, q in sorted(P_.items(), key=lambda v: v[1]['z']):
        if n in p.hide or n in gone: continue
        px = alien.moved(alien.piece(q, L, i), *alien.shifted(P_, B, n, i)); h = p.head if n in FLOAT else (0, 0)
        if n not in FLOAT:
            y0 = min(y for _, y in px); top = [x for x, y in px if y < y0 + 2]; r = (sum(top) / len(top), y0 - (8 if n.startswith('bud') and not up else 0))
            deg = -max(-1, min(1, r[0] / 8)) * (puff * 13 - p.lean * 12) if up else -turn * .5; px = (nodding if up and n.startswith('bud') else swung)(alien.moved(px, r[0] * puff * .16, 0) if up else px, r, deg, drag)        # from behind they close as it draws in, open as it swells
        elif puff and n != 'face': px = puffed(px, puff)
        if n == 'sail' and up: px = blown(px, p, drag, i)
        if n == 'root2' and up: px = trailing(px, -3.2 * max(-1, min(1, puff)) + drag * .3, 1 - .16 * max(0, puff) - .035 * max(0, min(5, p.sink)))
        if n in ('face', 'look'): a, b = go(-22 if n == 'face' else -20); px = {(x + round(a + h[0]), y + round(b + h[1])): c for (x, y), c in px.items()}      # a face never shears
        else: v = away(p) * (1 if n in FLOAT else .3) if up else 0; px = {(x + round(go(y)[0] + h[0]), y + round(go(y)[1] + h[1] - v)): c for (x, y), c in px.items()}
        if n == 'face' and abs(p.tilt) > 3: px = scene.rot(Cell({(x, y + 17): c for (x, y), c in px.items()}), p.tilt).px; px = {(x, y - 17): c for (x, y), c in px.items()}
        own.update(px)
    out.update(ink(own))
    for w, g in hands:
        if not behind(w): out.update(g)
    if over: out.update(over)
    return Cell(out, True)
alien.cell = cell
# ---- what the scenes ask of him (led_: ang back + ahead -, tilt, high) in the way of his own body, a spring back to rest
_init, _tick, _live, _go, _struck = scene.Alien.__init__, scene.Alien.tick, scene.Alien.live, scene.Alien.go, scene.Alien.struck
def init(s, *a, **k): _init(s, *a, **k); s.lead3 = [0.0, 0.0, 0.0]; s.vel3 = 0.0
def tick(s):
    if s.kind != KIND: _tick(s); return
    d = s.led_; s.led_ = None; _tick(s); a, tl, sk = s.lead3
    if d: b = d.get('ang', 0); s.vel3 = (b - a) * .7; s.lead3 = [a + s.vel3, lerp(tl, d.get('tilt', 0), .7), lerp(sk, 18 - d.get('high', 18), .6)]; return
    s.vel3 = (s.vel3 - .2 * a) * .72; s.lead3 = [a + s.vel3, tl * .6, sk * .6]
    if abs(a) < 1.2 and abs(s.vel3) < .5: s.lead3[0] = s.vel3 = 0.0
def live(s):
    p = _live(s)
    if s.kind != KIND: return p
    a, _, sk = s.lead3; r = s.side_ == 'right'; p.i = s.c.t // 7; ahead = max(0, -a); h = dict(p.hang.get('all') or {}); h['turn'] = h.get('turn', 0) + a * .7
    h['puff'] = h.get('puff', 0) + max(-1, min(1, a / 26)); p.sink = p.sink + (-1.5 if s.calm else 0) * math.sin(s.c.t * .09)
    p.lean += -a / 95; p.sink += sk + ahead * .05 + (abs(a) * .06 if s.side_ == 'down' else 0); p.head = (p.head[0] + ahead * .05 * r, p.head[1] + (ahead * .07 if s.side_ == 'down' else 0)); p.hang = {**p.hang, 'all': h}
    return p
def go(s, *a, **k):                                  # he raises no sand: the grass bows under the float
    if s.kind != KIND: yield from _go(s, *a, **k); return
    G = _go(s, *a, **k); n = 0
    while True:
        s.c.dust = lambda *a, **k: None
        try: next(G)
        except StopIteration: return
        finally: del s.c.dust
        n += 1; n % 9 == 4 and s.c.burst('turf', s.x - 5 * s.f, s.y, 0, 2, .7, 180 if s.f > 0 else 0, 70, lift=.8, shape='leaf', rest=12, glow=False); yield
def struck(s, way=-1, n=10):                         # from behind: thrown toward us, the float swells, both arms fly out to their sides
    if s.kind != KIND or s.side_ != 'up': yield from _struck(s, way, n); return
    s.flash = 2; H = lambda k: P(sink=1.5 * k, lean=-.5 * k, near=(26, -17 - 6 * k), far=(-26, -13 - 6 * k), hang=dict(all=dict(puff=.9 * k)))
    s.p = P(**HANG); yield from s.play(Key(H(1), 2, way * 5, 'snap'), Key(H(.5), n - 6, way * 2), Key(P(**HANG), 5, how='both')); s.p = s.rest
scene.Alien.__init__, scene.Alien.tick, scene.Alien.live, scene.Alien.go, scene.Alien.struck = init, tick, live, go, struck
def gait(s, n, q, k, run):                           # one pull of the float after another: it draws in and shoots ahead, swells and hangs
    w = q * math.tau / (34 if run else 24); a = math.sin(w); return dict(sink=-2 * k + 2.4 * math.sin(w - .9) * k, lean=((.36 if run else .14) + .1 * a) * k, hang=dict(all=dict(turn=(-(16 if run else 6) - 6 * a) * k, puff=-.9 * a * k)))
scene.GAIT[KIND] = gait
def leap(s, dx, v=(1, 0)):                           # his roll: pressed flat, thrown long and low, caught soft; from behind both arms trail and the float pumps
    x0, y0 = s.x, s.y; up = s.side_ == 'up'; arms = lambda x, y, puff: dict(near=(x + 5, y), far=(-x - 5, y), hang=dict(all=dict(puff=puff))) if up else dict(near=(x, y)); s.p = P(**HANG) if up else s.p; s.calm = False
    yield from s.play(Key(P(sink=5, lean=-.1, **arms(8, -7, .8)), 4, how='both')); s.c.dust(s.x, s.y, 7, s.f)
    for i in range(12):
        t = (i + 1) / 12; e = 1 - (1 - t) ** 1.8; w = 1 - t; s.x, s.y = x0 + dx * e * v[0] * s.f, y0 + dx * e * v[1]; s.lift = 11 * math.sin(math.pi * t ** .85)
        s.p = P(sink=3, lean=.62 * w + .05, **arms(lerp(4, 13, w), -9, .5 - 1.6 * w)); yield
    s.lift = 0; s.c.dust(s.x, s.y, 6, -s.f); yield from s.play(Key(P(sink=5, lean=.08, **arms(9, -7, .9)), 3), Key(P(**HANG) if up else s.rest, 5, how='both')); s.p = s.rest; s.calm = True
scene.LEAP[KIND] = leap
