# body_levels.py: three new sets of levels for the bodies that stay: greya greyb greyc, skirta skirtb skirtc, shella shellb shellc.
# level 1 of each is the picked one px for px; what is new on levels 2 and 3 are parts of their own, named g- s- m-, each with a life of its own at rest
import math
import alien, scene, body
# the picks (greyc skirtb shella) also move by what happens to them, whatever pose is played: Ring, Fire, Cases below. wear(grey='greyc') lays a pick over the old kind
BASE = {k + c: k for k in ('grey', 'skirt', 'shell') for c in 'abc'}
for k, b in BASE.items():
    for l in (1, 2, 3): alien.TONES[k, l] = alien.TONES[b, l]
    scene.GAIT[k], scene.LEAP[k] = scene.GAIT[b], scene.LEAP[b]
sin = math.sin
def slow(w, p=0): return .5 - .5 * math.cos(w + p)              # 0 to 1 and back in a breath
def snap(w, p=0): return max(0, math.sin(w + p)) ** 6           # still, then one quick jerk a breath
# ---- shapes: what is drawn once for the look at rest and again, bent, for every frame he moves
def leaf(pts, w, tones, peak=.4, w0=.5, tip=None, tipk=.86, edge=None, sharp=False):   # wide in its middle; tones across from the lit side
    way = alien.curve(pts); N = len(way); px = {}
    for i, (x, y) in enumerate(way):
        k = i / (N - 1); a, b = way[max(0, i - 2)], way[min(N - 1, i + 2)]; d = math.dist(a, b) or 1; ux, uy = -(b[1] - a[1]) / d, (b[0] - a[0]) / d
        if uy + ux * .6 < 0: ux, uy = -ux, -uy
        h = w * ((w0 + (1 - w0) * math.sin(min(1, k / peak) * math.pi / 2)) if k < peak else max(.1, 1 - ((k - peak) / (1 - peak)) ** 1.25) if sharp else max(.12, math.cos((k - peak) / (1 - peak) * math.pi / 2) ** .8)); q = -h / 2
        while q <= h / 2:
            j = min(len(tones) - 1, int((q + h / 2) / max(.6, h) * len(tones))); c = tip if tip and k > tipk else tones[j]
            if edge and q > h / 2 - 1.2: c = edge
            px[math.floor(x + ux * q + .5), math.floor(y + uy * q + .5)] = c; q += .4
    return px
def poly(P, fn):                                    # fn: letter or fn(x, y)
    out = {}; ys = [p[1] for p in P]; xs = [p[0] for p in P]
    for y in range(math.floor(min(ys)), math.ceil(max(ys)) + 1):
        for x in range(math.floor(min(xs)), math.ceil(max(xs)) + 1):
            n = False
            for (a, b), (c, d) in zip(P, P[1:] + P[:1]):
                if (b > y) != (d > y) and x < (c - a) * (y - b) / (d - b) + a: n = not n
            if n: c = fn(x, y) if callable(fn) else fn; out.update({(x, y): c} if c else {})
    return out
ink = alien.ink
def flip(px, t=None): return {(-1 - x, y): (t or {}).get(c, c) for (x, y), c in px.items()}
def shard(x, y, a, n=9, w=3.4, t='Wsu'):              # a splinter of the collar he took: a needle at angle a, one edge straight, the other cut back to it, snapped off aslant with its dark core in the break; round x, y, n long
    a = math.radians(a); u, v = math.cos(a), -math.sin(a); p, q = (-v, u) if u + -v * .6 > 0 else (v, -u); px = {}; X, Y = math.floor(x), math.floor(y); m = math.ceil(n / 2) + 3
    for i in range(-m, m + 1):
        for j in range(-m, m + 1):
            dx, dy = X + i - x, Y + j - y; e = dx * p + dy * q; along = dx * u + dy * v + n / 2; k = max(0, along / n); d = e + w * .34 * k; r = w / 2 * (1 - k); start = (e + w / 2) * .75 - .3
            if start <= along <= n and abs(d) <= max(r + .1, .52): px[X + i, Y + j] = 'w' if along < start + 1 and abs(d) < r * .5 else 'u' if along < start + .9 else t[0] if d < -r * .3 or k > .84 else t[2] if d > r * .38 else t[1]
    return px
# the wing cases, the blades on them and the wings under them, by how far they stand open: 0 shut (level 2 at rest), 1 raised (level 3 at rest), 2 thrown up over him. each is a flat hard shape in a frame of
# its own (along it from its root, across it to its outer side) that turns round its root: root, the angle it points at in the three states, its length in them
_shut = [(-1, -2.2), (-.6, 3.2), (5, 3.6), (12, 2.2), (18, 0), (11, -2.4), (4, -3.2)]; PLATE = (_shut, [(-7, -1.6), (-12.6, 1.4), (-4, 3.2), (4, 3), (10, .6), (4, -2.4), (-2, -2.8)], _shut)
HOOK = ([(9, 2.4), (7.6, 6), (2.6, 7.4)], [(6, 1.6), (5.4, 7), (-3.4, 9.6)], [(7, 2), (13, 6.4), (20, 7)])      # the blade: out from under it like the thorn of level 1, grown; thrown up it stands off it
SWING = dict(right=((-4, -16.5), (258, 290, 160), (-3, 1)), down=((-6, -16.5), (262, 283, 144), (-2, 1)), up=((-5, -16.5), (268, 283, 144), (-3, 1)))      # root, angles, and how far its root has gone out as it is raised
LIMP = 9                                           # raised, the plate of his other side leans farther out than its twin
TORN = [(0, -1.8), (6, -3), (13, -3.4), (10, -1.2), (16, .2), (11, 1.4), (13, 3.4), (6, 3), (0, 1.8)]; RIBS = ([(1, 0), (7, -1.2), (12, -2.8)], [(1, .4), (8, .6), (14, .2)])      # a wing, as it is: ragged, dark, narrow
WINGS = dict(right=((-4, -13), (244, 238, 172)), down=((-6, -13), (262, 246, 168)), up=((-5, -13), (262, 246, 168)))
DIM = dict(y='p', p='n', s='s', u='u', n='n')
def between(K, o): a, b, t = (K[0], K[1], o) if o <= 1 else (K[1], K[2], o - 1); return a + (b - a) * t
def laid_(at, ang, far=1.0): a = math.radians(ang); u, v = math.cos(a), -math.sin(a); return lambda q: (at[0] + u * q[0] * far - v * q[1], at[1] + v * q[0] * far + u * q[1])      # out of its own frame onto him; across: his outer side while it hangs, the upper one as it stands
def slab(T, pts):                                   # one plate: two flat faces that meet in a ridge, a lit edge
    q = poly([T(p) for p in pts], 'n'); (x0, y0), (x1, y1) = T((0, 0)), T((1, 0)); u, v = x1 - x0, y1 - y0; d = math.hypot(u, v); o = dict(q)
    for x, y in q:
        e = ((y - y0) * u - (x - x0) * v) / d; o[x, y] = 'y' if e > 0 and ((x - 1, y) not in q or (x, y - 1) not in q) else 'p' if e > .4 else 'n'
    return o
LAG = [0.0]                                         # degrees the plates swing out behind him as he darts
def raised(f, o, m=1, turn=0, far=1.0, at=None):       # the frame of one plate and its outline; m -1: the one of his other side
    r, A, out = SWING[f]; at = at or r; k = max(0, 1 - abs(1 - o)); a, b, t = (0, 1, o) if o <= 1 else (1, 2, o - 1)
    return laid_((at[0] + out[0] * k, at[1] + (out[1] + (1.6 if m < 0 else 0)) * k), between(A, o) + turn - LAG[0] - (LIMP * k if m < 0 else 0), far), lambda K: [(p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t) for p, q in zip(K[a], K[b])]
def case(f, o):
    if f == 'up' and o < .4:                         # shut over his back one laps over the other aslant, their ends unlike
        k = 1 - o / .4; (T, m), (U, _) = raised(f, o, 1, 14 * k, 1, (-4, -16.5)), raised(f, o, -1, 6 * k, 1 - .16 * k, (-5, -16)); a = slab(T, [(x, y * (1 + .5 * k)) for x, y in m(PLATE)]); b = flip(slab(U, [(x, y * (1 + .3 * k)) for x, y in m(PLATE)]), DIM)
        return {**b, **{p: c for p, c in ink(a).items() if c != 'k' or p in b}}
    T, m = raised(f, o); q = slab(T, m(PLATE)); U = raised(f, o, -1)[0]; return q if f == 'right' else {**q, **flip(slab(U, m(PLATE)), DIM)}
def blade(f, o):
    T, m = raised(f, o); one = lambda T: leaf([T(p) for p in m(HOOK)], 3 + .5 * min(1, o), 'ssu', .3, .6, sharp=True); return one(T) if f == 'right' else {**one(T), **flip(one(raised(f, o, -1)[0]))}
def wing(f, o, flap=0):                               # flap: degrees its free end stands higher than it rests
    at, A = WINGS[f]; T = laid_(at, between(A, max(0, o)) - flap); far = min(1, .45 + .55 * o); S = lambda pts, k=1: [T((x * far * k, y)) for x, y in pts]
    def one(k):
        q = poly(S(TORN, k), 'n'); q.update({p: 'p' for p in q if (p[0] - 1, p[1]) not in q})
        for g in RIBS: q.update({p: 'w' for p in alien.tentacle(S(g, k), 1, 1, 'w', edge=False) if p in q})
        return q
    return one(1) if f == 'right' else {**one(1), **flip(one(.86), dict(p='n'))}
# a part: where it holds on, right and down (down: x of the left one, both of a pair move alike; None: it is one thing), and its hang at rest, w a breath
LIFE = {}
def new(n, right, down, life, role='hang', pair=True): alien.ROLE[n] = role; LIFE[n] = (right, ('two', *down) if pair and down else down or right, life)
new('g-skull', (0, -24), (3, -23), lambda w: dict(turn=6 * slow(w) - 2), pair=False)
new('g-core', (0, -24), (0, -24), lambda w: {}, pair=False)
new('g-legs', (0, -11), (0, -11), lambda w: dict(turn=3 * sin(w), wave=.6), pair=False)
for j in (1, 2, 3): new(f'g-shard{j}', (0, 0), (0, 0), lambda w: {}, pair=False)
for j in range(1, 7): new(f's-petal{j}', (-2, -15), (-2, -16), lambda w, j=j: dict(turn=11 * (slow(w, -j * .5) - .5) * (1 if j < 4 else -1), wave=.5))
new('s-fire', (-1, -25), (0, -25), lambda w: {}, pair=False)
alien.ROLE['s-wall'] = 'trunk'
new('s-arm', (-3, -9), (0, -9), lambda w: dict(turn=3.5 * sin(w), wave=.9), pair=False)
alien.ROLE['s-coal'] = 'trunk'
new('m-case', (-3, -15), (-5, -14), lambda w: dict(turn=7 * slow(w)))
alien.ROLE['m-under'] = 'trunk'
new('m-wing', (-3, -13), (-5, -13), lambda w: dict(turn=5 * slow(w) + 3 * sin(w * 8), wave=.5))
new('m-casefar', (-3, -13), (-5, -14), lambda w: dict(turn=-4 * slow(w)))
new('m-jaw', (3, -19), (-4, -18), lambda w: dict(turn=3 * slow(w) - 13 * snap(w)))
new('m-jawfar', (4, -21), (-4, -18), lambda w: dict(turn=9 * snap(w) - 3 * slow(w)))
new('m-belly', (-4, -8), (0, -9), lambda w: dict(turn=6 * sin(w), wave=.5), pair=False)
new('m-hind', (-5, -8), (-5, -8), lambda w: dict(turn=2 * snap(w, 1)), 'hang')
new('m-hindfar', (-5, -8), (-5, -8), lambda w: dict(turn=-2 * snap(w, 2.4)), 'hang')
HOLD = {('greya', 'feelers'): ((-4, -16), ('two', -4, -16))}       # today's names that now hold on elsewhere
WEAR = {}; NOW = [None]                              # which kind wears which look; the one being drawn
def wear(**k): WEAR.update(k)                        # every actor of that kind shows the pick, his kind stays the old name
look = lambda kind: WEAR.get(kind, kind)
_old = body._picked; body._picked = lambda kind, level, f: _old(look(kind), level, f)
_root, _picked = alien.root, alien.picked
def root(n, px, f, kind):
    kind = look(kind)
    if (kind, n) in HOLD: return HOLD[kind, n][f != 'right']
    if n in LIFE: return LIFE[n][0 if f == 'right' else 1]
    return _root(n, px, f, BASE.get(kind, kind))
def picked(kind, level, f):                                      # the shared blink knows four kinds by name: ours shut their eyes here
    kind = look(kind)
    if kind not in BASE: return _picked(kind, level, f)
    src = body._picked(kind, level, f)
    if src is None: return src
    me = NOW[0]; nu = me and getattr(me, 'nu', None)
    if nu and nu.on and nu.look == kind: src = nu.parts(*src, f)
    if LIT[0] is not None and kind == 'skirtb': src = (burning(src[0], level, f), *src[1:])
    P, B, L = src; a, c = body.CTX['swing']
    if abs(a) > 1 or abs(c) > 1:                     # arms swung by body.py: it does that on its own four, so once more here
        P = dict(P)
        for n, ang in (('arm', a), ('armL', a), ('armR', c)):
            if n in P and abs(ang) > 1: q = alien.piece(P[n], {}, 0); xs = [x for x, _ in q]; at = ((min(xs) + max(xs)) // 2, min(y for _, y in q) + 1); P[n] = body.laid(P[n], body._turned(q, at if n == 'arm' else (max(xs) - 1 if max(xs) < 0 else min(xs) + 1, at[1]), ang, n != 'arm'))
    if not body.CTX['blink'] or f == 'up': return P, B, L
    P = dict(P); h = dict(P['head']); rows = [list(r) for r in h['rows']]; b = BASE[kind]; eye = dict(grey='k', skirt='s', shell='o')[b]; skin = alien.TONES[kind, level]['skin'][1]; low = -23 + 46 - h['y']
    for x in range(len(rows[0])):
        ys = [y for y in range(max(0, low), len(rows) - 1) if rows[y][x] == eye]
        for y in ys if b != 'grey' else ys[:-1]: rows[y][x] = 'k' if b == 'skirt' else skin
    h['rows'] = [''.join(r) for r in rows]; P['head'] = h; return P, B, L
alien.root, alien.picked = root, picked
def rest(p, kind, level, side, w, k=1, own=None):                # every new thing on him moves by itself; k: how much; own: what his way over the ground does to it
    P = body._picked(kind, level, side)[0]; h = {n: dict(v) for n, v in p.hang.items()}; own = own or {}
    for n in P:
        if n in LIFE:
            o = h.setdefault(n, dict(drag=max(-2, min(2, h.get('all', {}).get('drag', 0)))))
            for g, a in ((LIFE[n][2](w), k), (own.get(n, {}), 1)):
                for q, v in g.items(): o[q] = (o.get(q, 1) * v if q == 'far' else o.get(q, 0) + v * a)
    p.hang = h; return p
def alive(cls):
    live_ = cls.live
    def live(s):
        kind = look(s.kind)
        if kind not in BASE or getattr(s, 'plain_', False): return live_(s)
        was = s.kind; s.kind = BASE[kind]; s.plain_ = True
        try: p = live_(s)
        finally: s.kind = was; s.plain_ = False
        nu = getattr(s, 'nu', None); w = (s.c.t - getattr(s, 't0', 0)) * math.tau / body.ROUND; p.phase = p.phase or w; rest(p, kind, s.level, s.side_, w, nu.ease if nu else 1, nu.hang(p) if nu else None)
        if nu and nu.on: nu.bend(p)
        return p
    cls.live = live
alive(scene.Alien); alive(body.Body)
def still(kind, level, f, t, n=32):                              # him at rest, frame t of a breath of n: px facing right or down, for sheets and strips
    w = t % n * math.tau / n; b = BASE.get(kind, kind); q = lambda **v: v; h = dict(grey=dict(feelers=q(wave=1.1, turn=3 * sin(w))), skirt=dict(skirt=q(wave=1.2), collar=q(wave=.7)), shell={})[b]
    if b == 'shell': tw = 6 if t % n in (12, 13, 17) else 0; h = dict(blade=q(turn=tw), blades=q(turn=tw))
    p = alien.Pose(hang=h, phase=w, i=t % n * 8 // n, head=(1 if b == 'shell' and 10 <= t % n < 19 else 0, 0)); body.CTX['blink'] = t % (2 * n) in (20, 21, 22)
    try: return alien.cell(kind, level, f, rest(p, kind, level, f, w) if kind in BASE else p).px
    finally: body.CTX['blink'] = False

# ---- the picks in motion. each of them has one thing that obeys the world and not his pose; it is ticked with him, so it lives in every scene and under every weapon
from scene import P, Key, EASE, lerp, Cell, soft
class New:
    """what is new on him, moving: on (it has left its place, so it is drawn here), ease 0 to 1 (how much of its life at rest is back)"""
    def __init__(s, me): s.me, s.look, s.on, s.ease, s.hurt, s.was, s.side, s.away = me, look(me.kind), False, 1.0, 99, 0, me.side_, 0; s.vx = s.vy = s.up = 0.0; s.low = me.lift + me.hover; s.start()
    def start(s): pass
    def step(s):
        me = s.me; h = me.lift + me.hover; s.vx, s.vy, s.up = me.vx * me.f, me.vy, h - s.low; s.low = h; s.fast = math.hypot(me.vx, me.vy); s.hurt = 0 if me.flash > 0 and s.was <= 0 else s.hurt + 1; s.was = me.flash; s.way = (1 if me.vx > 0 else -1) if abs(me.vx) > .3 else -me.f; s.away = s.away + 1 if not me.solid else 0
        s.move(); s.ease = min(1, s.ease + .08) if me.calm and not s.on else 0 if s.on else s.ease; s.side = me.side_
    def hang(s, p): return {}
    def bend(s, p): pass
    def draw(s, sc): pass
def grid(px, like):                                  # px as the rows of a part
    if not px: return {**like, 'rows': ['.'], 'cover': 0}
    x0, y0 = min(x for x, _ in px), min(y for _, y in px); W, H = max(x for x, _ in px) - x0 + 1, max(y for _, y in px) - y0 + 1; return {**like, 'x': x0 + 32, 'y': y0 + 46, 'cover': 0, 'rows': [''.join(px.get((x0 + x, y0 + y), '.') for x in range(W)) for y in range(H)]}
near_ = lambda a, b: (b - a + 180) % 360 - 180         # the short way round from a to b

# greyc, weightless: he is not carried by the ground and the broken pieces of his horns are not carried by him: they stay where they were, turn their points after him and come, one behind
# the other; in the leap they go round him as moons; a blow drives him out of the middle of them
SEAT = {(2, 'right'): [(-17, -23, -34, 11, 3.4), (-20, -13, -8, 8, 3.2)], (3, 'right'): [(-18, -26, -42, 8, 3.2), (-20, -18, -24, 13, 3.6), (-20, -10, -4, 8, 3.2), (-16, -4, 16, 11, 3.4)],
    (2, 'down'): [(-15, -24, -56, 8, 3.4), (-16, -11, -72, 12, 4), (16, -18, -116, 10, 3.8)], (3, 'down'): [(-15, -26, -46, 8, 3.4), (-17, -17, -68, 13, 4), (-14, -3, -82, 7, 3.2), (15, -24, -122, 11, 4), (16, -8, -106, 9, 3.6)],
    (2, 'up'): [(-16, -17, 64, 10, 3.8), (15, -23, 122, 8, 3.4), (16, -9, 108, 12, 4)], (3, 'up'): [(-16, -21, 60, 11, 4), (-16, -7, 72, 9, 3.6), (14, -26, 134, 8, 3.4), (16, -14, 112, 13, 4), (13, -3, 98, 7, 3.2)]}      # x, y, the angle it points at (to the foe), length, width at the break
GROUP = {(l, f): tuple(1 + j % 2 for j in range(len(q))) for (l, f), q in SEAT.items()}; ROW = {k: len(q) if k[1] == 'right' else (len(q) + 1) // 2 for k, q in SEAT.items()}
def hung(level, f, g): out = {}; [out.update(ink(shard(*q))) for q, w in zip(SEAT[level, f], GROUP[level, f]) if w == g]; return out
class Ring(New):
    def start(s): s.Q = None
    def seat(s, j):                                  # where piece j belongs, on the screen: x, y, the angle it is drawn at
        me = s.me; x, y, a, n, w = SEAT[me.level, me.side_][j]; F = me.f; return me.x + (x if F > 0 else -1 - x), me.y + y - me.lift - me.hover, a if F > 0 else 180 - a
    def move(s):
        me = s.me; S = SEAT[me.level, me.side_]; N = len(S); home = [s.seat(j) for j in range(N)]; new = lambda h: dict(x=h[0], y=h[1], a=h[2], vx=0.0, vy=0.0, way=[], lap=0, front=False)
        if s.Q is None: s.Q = [new(h) for h in home]
        if len(s.Q) != N or s.side != me.side_:       # he has turned: every place is taken by the piece nearest to it
            old = s.Q; s.Q = [{**q, 'way': list(q['way'])} for q in (min(old, key=lambda q: math.dist((q['x'], q['y']), h[:2])) for h in home)]; s.on = True
        if s.fast > .35 or s.away or s.hurt < 3 or abs(s.up) > .6: s.on = True
        if not s.on: s.Q = [new(h) for h in home]; return
        run = max(0, min(1, (s.fast - .6) / 2)); way = math.degrees(math.atan2(-me.vy, me.vx)); far = 0; mx, my = me.x, me.y - me.lift - me.hover - 15; row = ROW[me.level, me.side_]
        for j, (q, h) in enumerate(zip(s.Q, home)):
            q['way'].append((q['x'], q['y'])); del q['way'][:-4]; x, y, a, vx, vy = q['x'], q['y'], q['a'], q['vx'], q['vy']; o = j % row; hx, hy, ha = h
            if s.hurt == 0: vx, vy = (hx - me.x) * .1 - s.way * 1.1, (hy - me.y + 12) * .16; q['lap'] = 0
            if me.side_ == 'right': hy = lerp(hy, my + (o - (N - 1) / 2) * 5.6, run * .7); hx -= me.f * run * (0, 5, -1, 6)[o % 4]      # running they draw up into a tail
            if s.hurt < 9: vx, vy = vx * .9, vy * .9; a += 9 * (1 if o % 2 else -1)
            else:
                K = (.13, .105, .088, .075)[o % 4]; C = .46; vx += (hx - x) * K - vx * C; vy += (hy - y) * K - vy * C; a += near_(a, ha + near_(ha, way + (o - 1) * 9) * run * .9) * .22
            x, y = x + vx, y + vy; d = math.dist((x, y), (hx, hy)); most = 17
            if d > most and s.hurt > 8: x, y = hx + (x - hx) * most / d, hy + (y - hy) * most / d
            if q['lap'] or s.away > 3 + 2.2 * o and me.lift > 2:      # one after another they go once round him, before him and behind him, each back to its own place
                q['lap'] += min(24, 9 + q['lap'] * .3) if q['lap'] < 270 else max(9, (372 - q['lap']) * .24)
                if q['lap'] >= 360: q['lap'] = 0; vx, vy = 0.0, 0.0; x, y = hx, hy
                else:
                    g = 1 if hx < mx else -1; t = math.radians((180 if g > 0 else 0) + q['lap'] * me.f); w = max(0, math.cos(math.radians(q['lap']))) ** 2; r = lerp(18, abs(hx - mx), w); ex, ey = mx + r * math.cos(t), lerp(my + 9 * math.sin(t) * me.f * -1 - 3 * math.cos(t) * me.f, hy, w); k = EASE['both'](min(1, q['lap'] / 100)); q['front'] = math.sin(t) * me.f < 0
                    u, v = -math.sin(t) * me.f * 18, 9 * math.cos(t) * -1; x, y = lerp(x, ex, k), lerp(y, ey, k); a += near_(a, lerp(0, 1, 1) * math.degrees(math.atan2(-v, u)) if w < .5 else ha) * .4; vx = vy = 0.0
            q.update(x=x, y=y, a=a, vx=vx, vy=vy); far = max(far, d, abs(near_(a, ha)) / 6, math.hypot(vx, vy) * 3, 9 * (q['lap'] > 0))
        if me.calm and far < .8 and s.hurt > 12: s.on = False
    def parts(s, P, B, L, f): return {n: p for n, p in P.items() if not n.startswith('g-shard')}, B, L
    def hang(s, p):
        if s.me.side_ == 'right': return {'g-legs': dict(turn=max(-24, min(46, s.vx * 14)), wave=.8 * min(1, s.fast))}
        return {'g-legs': dict(far=1 - .1 * min(2, abs(s.vy)), wave=1.4 * min(1, s.fast))}
    def draw(s, sc):
        me = s.me
        if not s.on or me.hidden: return
        for j, q in enumerate(s.Q):
            if f'g-shard{GROUP[me.level, me.side_][j]}' in me.p.hide: continue
            x, y, a, T = q['x'], q['y'], q['a'], q['way']; _, _, _, n, w = SEAT[me.level, me.side_][j]; X, Y = math.floor(x), math.floor(y); px = {}; z = (1.2 if q['front'] else -1.4) if q['lap'] else -.8 if me.side_ == 'down' else 1.2
            way = [*T, (x, y)]
            if math.dist(way[-2], way[-1]) > 4.6:     # it goes too fast to be seen: what stays in the eye, thin and torn to its end
                c = alien.curve([(u - X, v - Y) for u, v in way[-4:]]); m = len(c)
                for i, (u, v) in enumerate(c[:-3]):
                    k = i / m; r = .3 + 1.5 * k
                    for e in (-1, 0, 1):
                        g = round(u), round(v + e * r)
                        if soft(g[0] + X, g[1] + Y, j) < k * 1.7: px[g] = 's' if k > .72 and e < 1 else 'u' if k > .4 else 'p'
            body_ = ink(shard(x - X, y - Y, a, n, w)); px.update(body_)
            if me.flash > 0: px = {g: 'W' if c != 'k' else c for g, c in px.items()}
            if me.tint: px = {g: me.tint.get(c, c) for g, c in px.items()}
            sc.put(Cell(px, True), X, me.y, lift=me.y - Y, shadow=False, z=me.z + z)

SPLINTERED = {'greyc'}                               # body_plumb.py adds the three that keep his splinters
_thrown = body.thrown_by
def thrown_by(s, L, d, v, veil=None):                # greyc's leap: every tail of the cape springs from his shoulder and trails up behind him, none hangs from under him
    if look(s.kind) in SPLINTERED and s.level > 1 and v[0]:
        for q, (root, trail, bow) in zip(L, (((-6, -16), (-17, -8), 4), ((-5, -16), (-16, -3), 3), ((-5, -15), (-15, 1), -3), ((-4, -17), (-14, -12), 4))): q.root, q.trail, q.bow = root, trail, bow
    at = s.kind, s.level; tones = alien.TONES[at]; alien.TONES[at] = {**tones, **OWN.get((look(s.kind), s.level), {})}
    try: return _thrown(s, L, d, v, veil)
    finally: alien.TONES[at] = tones
body.thrown_by = thrown_by
OWN = {('greyc', 3): dict(tip='w')}                  # letters of a pick that differ from those of the kind it is drawn as

# skirtb, the crater: he pours over the ground as before, and it is the fire that shows how he goes: it lies back over the rim as a mane, flares in the leap, a blow knocks it out of his
# skull, he smokes, and it catches again
HEARTH = {(2, 'right'): (-2.5, -24, 1.7, 5), (2, 'down'): (-2.5, -24, 1.7, 5), (2, 'up'): (1.5, -24, 1.7, 5), (3, 'right'): (-1, -23, 3, 7.4), (3, 'down'): (-2, -23, 3, 7.4), (3, 'up'): (1.5, -23.5, 3, 7.4)}      # root, half its width, how high it burns
BOWL = {'right': (-14.5, -23.5), 'down': (-14.5, -23.5), 'up': (13.5, -23.5)}      # level 3: where it burns in the piece of his skull that an arm of the skirt holds up
TONGUES = {0: ((0, 1, 1, 1.3), (.9, .55, .7, 3.6)), 2: ((0, 1, 1, 0),), 3: ((-.15, 1, 1.25, 0), (-1, .56, .9, 2.1), (.95, .68, .95, 4.2))}      # beside the root, how high, how thick, its beat
BURN = dict(A='W', B='s', C='o', D='r'); BURNT = {v: k for k, v in BURN.items()}
def flame(level, f, heat, wx, wy, t, at=None):
    """the fire in his skull: tongues of unlike length with air between them, each with a sway of its own, blown by wx, wy px at its end; its tones run along it, white hot inside, red outside; no ink, it is light"""
    x0, y0, w, h = (*at, 1.8, 5) if at else HEARTH[level, f]; level = 0 if at else level; px = {}; h *= heat; L = math.hypot(wx, wy); side = abs(wx) > 5
    for o, s, fat, ph in TONGUES[level]:
        g = s * (1 + .2 * math.sin(t * .6283 + ph)); n = max(4, round((h + L) * 3))
        for i in range(n + 1):
            k = i / n; b = k ** 1.2; sw = (.9 + .09 * L) * math.sin(k * 4.2 - t * .8378 + ph) * k
            if side: x = x0 + o * w * .5 * (1 - k) + wx * g * b; y = y0 - h * g * .95 * math.sin(min(1, k * 1.9) * math.pi / 2) + (o * 6 + wy) * k + sw
            else: x = x0 + o * w * (1 + .1 * k) + wx * g * b + sw; y = y0 - h * g * k + wy * g * b
            r = fat * (1.75 if level > 2 else 1.5) * min(1.25, .75 + heat * .25) * (1 - k) ** .62 * (.8 + .45 * math.sin(k * math.pi)) * (.74 if side else 1); q = -r
            while q <= r:
                X, Y = (x, y + q) if side and k > .25 else (x + q, y); e = math.floor(X + .5), math.floor(Y + .5); a = abs(q) / max(.7, r); c = 'W' if a < .4 and k < (.22 if side else .4) / max(1, heat) and heat > .7 else 's' if a < .45 and k < .72 else 'o' if a < .8 and k < .9 else 'r'
                if side and k > .55 and soft(e[0] * .8 - t * (1.6 if wx > 2 else -1.6), e[1], 3) < (k - .55) * 1.1: q += .4; continue
                if e not in px or 'Wsor'.index(c) < 'Wsor'.index(px[e]): px[e] = c
                q += .4
    return px
_alcell, _finish = alien.cell, alien.finish; LIT = [None]      # the pose being drawn when its fire burns
def cell_(kind, level, f, p, *a, **k):
    was = LIT[0]; LIT[0] = p if look(kind) == 'skirtb' and level > 1 else None
    try: return _alcell(kind, level, f, p, *a, **k)
    finally: LIT[0] = was
def finish(px):                                     # ink round him, none round his fire
    if LIT[0] is None: return _finish(px)
    out = _finish(px); fire = lambda q: px.get(q, 'k') in BURN
    for q in [q for q in out if q not in px]:
        N = [e for e in ((q[0] + i, q[1] + j) for i, j in alien.N4) if e in px]
        if N and all(map(fire, N)): del out[q]
    return {q: BURN.get(c, c) for q, c in out.items()}
alien.cell, alien.finish = cell_, finish
def burning(P, level, f):                           # at rest too the fire is never the same twice: a breath of it, over again; the parts file holds one beat
    me = NOW[0]; nu = me and getattr(me, 'nu', None)
    q = (nu.heat, nu.wx, nu.wy, nu.t) if nu and nu.look == 'skirtb' and nu.on else (1, 0, 0, LIT[0].phase / math.tau * 30); mark = lambda px: {e: BURNT[c] for e, c in px.items()}
    if 's-fire' in P: P = {**P, 's-fire': {**grid(mark(flame(level, f, *q)), P['s-fire']), 'move': 'still'}}
    if level > 2 and 's-arm' in P and q[0] >= .16: arm = alien.piece(P['s-arm'], {}, 0); P = {**P, 's-arm': grid({**mark(flame(level, f, q[0], q[1] * .6, q[2] * .6, q[3] + 11, BOWL[f])), **arm}, P['s-arm'])}
    return P

COLD = str.maketrans('12345', 'wwwwu')            # what glows on him while his fire is out
class Fire(New):
    def hang(s, p): return {'s-arm': dict(drag=max(-7, min(7, s.wx * .4)), turn=max(-14, min(14, s.wy * -1.5)) if s.me.side_ != 'right' else 0, far=1 - .02 * max(-4, min(4, s.wy)))}
    def start(s): s.heat, s.hv, s.wx, s.wy, s.lumps, s.t = 1.0, 0.0, 0.0, 0.0, [], 0
    def tip(s, k=.5): x, y, _, h = HEARTH[s.me.level, s.me.side_]; me = s.me; return me.x + me.f * (x + s.wx * k), y - h * k + s.wy * k
    def move(s):
        me = s.me; c = me.c; s.t += 1; big = me.level > 2; side = me.side_ == 'right'; r = (15, 21)[big]
        if s.hurt == 0:                               # knocked out of him, it flies on without him
            x, y = s.tip(.2); s.lumps.append([x, me.y, -y + me.lift, s.way * (2.6 + big), 1.5, 0]); s.heat = 0; s.hv = 0; s.wx = s.wy = 0; c.burst('ember', x, me.y, -y + me.lift, 6 + 5 * big, 2.6, 0 if s.way > 0 else 180, 80, lift=1.2, life=20)
        dark = s.hurt < (13, 17)[big]
        if dark and s.hurt > 1 and s.hurt % 4 == 0: c.puff(me.x + me.f * HEARTH[me.level, me.side_][0], me.y, 27 + me.lift, 2.2 + .6 * big, 'ybnn', 14, vu=.9, vx=.2 * s.way)
        if s.hurt == (13, 17)[big]: s.hv = .5; x, y = s.tip(0); c.burst('ember', x, me.y, -y + me.lift, 7, 1.6, lift=1.8, life=18)
        if not dark: want = 1.75 if s.away and s.away > 2 else 1; s.hv += (want - s.heat) * .16; s.hv *= .72; s.heat = max(0, s.heat + s.hv)
        ax = max(-r, min(r, -s.vx * (7.2 if side else 0))); ay = -max(-5, min(3, me.vy * -1.6 if me.vy < 0 else me.vy * -2.6)) if not side else max(-6, min(3, s.up * .6)); s.wx += (ax - s.wx) * .3; s.wy += (ay - s.wy) * .3
        if s.away == 3: x, y = s.tip(0); c.burst('ember', x, me.y, -y + me.lift, 6 + 6 * big, 2.2, 180 if me.f > 0 else 0, 120, lift=1.6, life=22)
        if not dark and (s.fast > 1 or s.away) and s.t % (2 if s.away else 5 - big) == 0: x, y = s.tip(.9); c.rise_('ember', x, me.y - 1, -y + me.lift + me.hover, 1, 2, vu=.5, life=20)
        for q in s.lumps: q[0] += q[3]; q[2] += q[4]; q[3] *= .93; q[4] -= .22; q[5] += 1; q[5] % 2 or c.rise_('ember', q[0], q[1], max(0, q[2]), 1, 2, vu=.4, life=14)
        s.lumps = [q for q in s.lumps if q[5] < 17 and q[2] > 0]
        s.on = s.fast > .35 or bool(s.away) or s.hurt < 60 and (dark or abs(s.heat - 1) > .06 or abs(s.hv) > .02) or abs(s.wx) + abs(s.wy) > 1 or abs(s.heat - 1) > .06
    def parts(s, P, B, L, f):
        P = dict(P); z = 6 if f == 'up' and s.wy > 2 else P['s-fire']['z']
        if s.heat < .16: P.pop('s-fire'); P.update({n: {**P[n], 'rows': [r.translate(COLD) for r in P[n]['rows']]} for n in P if n in ('head', 's-wall', 's-arm')}); return P, B, L
        P['s-fire'] = {**P['s-fire'], 'z': z}; return P, B, L
    def bend(s, p): p.hang['s-fire'] = {}
    def draw(s, sc):
        for x, y, up, vx, vu, t in s.lumps:
            k = t / 17; r = (4.4 if s.me.level > 2 else 3.2) * (1 - k * .7); px = {}; d = math.hypot(vx, vu) or 1; u, v = -vx / d, vu / d
            for i in range(round(r * 5)):
                j = i / 2; w = r * (1 - (j / (r * 2.6))) ** .8 if j < r * 2.6 else 0
                for e in range(-math.ceil(w), math.ceil(w) + 1):
                    a, b = round(u * j - v * e), round(v * j + u * e)
                    if abs(e) <= w and soft(a + t * 3, b + t, 7) > k * .8 * (j / r / 2.6 + .3): px[a, b] = 'W' if j < r * .6 and abs(e) < w * .5 and k < .5 else 's' if j < r * 1.1 and abs(e) < w * .7 else 'o' if j < r * 2 else 'r'
            sc.put(Cell(ink(px) if k < .6 else px, True), x, y, lift=up, shadow=False, z=3)

# shella, the wing cases: he darts and stands as before; the plates give a crack at each dart, clap shut under a blow, and in the leap they are thrown up over him and there are wings
class Cases(New):
    def start(s): s.rest_ = s.me.level - 2; s.o, s.v, s.past = float(s.rest_), 0.0, float(s.rest_); s.buzz = 0.0; s.flap = 0.0; s.lag = 0.0; s.shut = 0; s.landed = 99; s.me.under.append(s.under); s.me.over.append(s.over)
    def move(s):
        me = s.me; l3 = me.level > 2; s.past = s.o; s.landed = 0 if s.was_away and not s.away else s.landed + 1
        if s.hurt == 0: s.shut = 24
        s.shut -= 1; fly = s.away > 4 and me.lift > .5 or s.away in (5, 6)
        want = 0 if s.shut > 0 else 1.9 if fly else 0 if s.away or s.landed < 5 else ((.5 if l3 else .3) if me.side_ != 'right' else .2 * l3) if s.fast > 1 else s.rest_
        s.v += (want - s.o) * (.5 if fly or s.shut > 0 else .3); s.v *= .5 if fly or s.shut > 0 or want < s.o else .62; s.o = max(0, min(2, s.o + s.v)); s.buzz = 1.0 if fly else max(0, s.buzz - .5)
        want = 0 if fly or s.shut > 0 or s.away else min(1, s.fast / 3) * ((60 if l3 else 40) if me.side_ == 'right' else 7 if l3 else 16); s.lag += (want - s.lag) * .55; s.lag = 0 if s.lag < .4 and not want else s.lag
        s.flap = 9 * math.sin(s.landed * 1.9) * max(0, 1 - s.landed / 22) if l3 and s.landed < 22 else 0
        s.on = s.fast > .35 or bool(s.away) or s.shut > 0 or abs(s.o - s.rest_) > .02 or abs(s.v) > .01 or s.lag > 0 or s.landed < 22
        if not s.on: s.o, s.v = float(s.rest_), 0.0
    was_away = 0
    def step(s): s.was_away = s.away; super().step()
    def parts(s, P, B, L, f):
        P = dict(P); o = round(s.o * 24) / 24; LAG[0] = s.lag; b = 'blade' if f == 'right' else 'blades'; P['m-case'] = grid(case(f, o), P['m-case']); P[b] = grid(blade(f, o), P[b]); LAG[0] = 0.0
        if (o > .25 or s.lag > 4 and s.me.level > 2) and not s.buzz: P['m-wing'] = grid(wing(f, max(o, .8 * (s.lag > 4)), s.flap + s.lag * .9), P.get('m-wing') or dict(z=dict(right=0, down=-2, up=3)[f], on='body', move='still', cover=0))
        else: P.pop('m-wing', None)
        return P, B, L
    def bend(s, p):
        for n in ('blade', 'blades', 'm-case', 'm-wing'): p.hang[n] = {}
    def blur(s):                                     # wings that beat: up in one frame, down in the next, both sides alike, with an ink edge as all that is on him; between them the streaks of the way they came
        me = s.me; f = me.side_; k = me.p.lean if f == 'right' else 0; t = me.c.t; dy = round(me.p.sink); up = t % 2; out = {}
        for j, a in enumerate((-14, -4, 6, 16)): out.update({p: 'p' for p, c in wing(f, 1.6, a).items() if (p[0] * 2 + p[1] * 3 + j * 5 + t * 7) % 9 < 2 and abs(p[0]) > 9})
        out.update(ink(wing(f, 1.6, 26 if up else -24))); return {(x + round(-(y + 7) * k), y + dy): c for (x, y), c in out.items()}
    def under(s, me):
        out = {}
        if NOW[0] is not me: return out
        if 'm-wing' not in me.p.hide and s.buzz and me.side_ != 'up': out.update(s.blur())
        if abs(s.o - s.past) > .3 and 'm-case' not in me.p.hide:      # the way the plates went
            k = me.p.lean if me.side_ == 'right' else 0
            for i in range(1, 7): u = i / 7; out.update({(x + round(-(y + 7) * k), y + round(me.p.sink)): 'p' if u > .5 else 'n' for (x, y), c in case(me.side_, lerp(s.past, s.o, u)).items() if c != 'k' and soft(x * .6, y * 1.7, 5) < .15 + .55 * u})
        return out
    def over(s, me):
        if NOW[0] is not me or not s.buzz or me.side_ != 'up' or 'm-wing' in me.p.hide: return {}
        hold = {**case('up', s.o), **blade('up', s.o)}; dy = round(me.p.sink); return {(x, y): c for (x, y), c in s.blur().items() if (x, y - dy) not in hold and abs(x + .5) > 4}
PICKS = dict(greyc=Ring, skirtb=Fire, shella=Cases)
_tick, _cell, _draw, _go = scene.Alien.tick, scene.Alien.cell, scene.Alien.draw, scene.Alien.go
def tick(s):
    _tick(s); k = look(s.kind)
    if k in PICKS and s.level > 1:
        if getattr(s, 'nu', None) is None or s.nu.look != k: s.nu = PICKS[k](s)
        s.nu.step()
def cell(s):
    was, kind, worn = NOW[0], s.kind, dict(WEAR); NOW[0] = s
    if kind in BASE: s.kind = BASE[kind]; WEAR[s.kind] = kind      # what is hung on him asks for the old name: it finds him under it
    at = s.kind, s.level; tones = alien.TONES[at]; alien.TONES[at] = {**tones, **OWN.get((look(kind), s.level), {})}
    try: return _cell(s)
    finally: alien.TONES[at] = tones; NOW[0] = was; s.kind = kind; WEAR.clear(); WEAR.update(worn)
def draw(s, sc):
    _draw(s, sc); nu = getattr(s, 'nu', None); nu and nu.draw(sc)
def go(s, *a, **k):                                   # scene.go asks for the four by name: it hovers for grey and darts for shell
    if s.kind not in BASE: yield from _go(s, *a, **k); return
    kind = s.kind; g = _go(s, *a, **k)
    while True:
        s.kind = BASE[kind]
        try: next(g)
        except StopIteration: return
        finally: s.kind = kind
        yield
scene.Alien.tick, scene.Alien.cell, scene.Alien.draw, scene.Alien.go = tick, cell, draw, go
def on_his_back(s, k, o, whirr):                       # thrown on his plates: they lie open under him on both sides, the wings between them whirr over the grass and cannot lift him
    out = {}; l = s.level; t = s.c.t
    for m in (1, -1):
        X = lambda px: px if m < 0 else {(-x, y): dict(y='p', p='n').get(c, c) for (x, y), c in px.items()}
        if whirr:
            T = laid_((-8, -3), 176 - (34 if t % 2 else 8)); q = poly([T((x * 1.15, y)) for x, y in TORN], 'n'); q.update({p: 'p' for p in q if (p[0], p[1] - 1) not in q}); [q.update({p: 'w' for p in alien.tentacle([T((x * 1.15, y)) for x, y in g], 1, 1, 'w', edge=False) if p in q}) for g in RIBS]; out.update(X(ink(q)))
        out.update(X(ink({**leaf([(-3, -3), (-11, -4 + 2 * o), (-16 - 5 * o, -5 + 5 * o)], 5, 'ypn', .4, .7, sharp=True), **leaf([(-6, -1), (-12, -1 + o), (-17 - 5 * o, -4 + 5 * o)], 2.6, 'ssu', .4, .5, sharp=True)})))
    return {**out, **body.beetle(s, *k)}
def hurl_case(s):                                     # body.py's wheel and beetle; what sets him on his feet again are the plates, that shut under him with a crack
    if s.level < 2: yield from body.hurl_shell(s); return
    c = s.c; x = s.x; c.burst('spark', x + 7, s.y, 16, 14, 3, 0, 120, lift=1.6, life=16); s.p = P(**body.LOCK); s.calm = False; s.shut = 60; a = [0.0]; wheel = lambda m: body.wrapped(m, a[0]); yield; s.drawn = wheel
    for n, dx, h in ((11, 30, 17), (6, 11, 6)):
        x = s.x
        for i in range(n): t = (i + 1) / n; s.x = x - dx * t; s.lift = h * 4 * t * (1 - t); a[0] -= 33 if n > 6 else 24; yield
        s.lift = 0; body.stamp(s, .9 if n > 6 else .4, 10)
    x = s.x; body.furrow(c, x + 2, s.y, 13); k = [0.0, 0.0, .4, 0.0]; w = [0.0, False]; s.drawn = lambda m: on_his_back(m, k, *w); s.shade = 17
    for i in range(11): t = (i + 1) / 11; s.x = x - 9 * (1 - (1 - t) ** 2); k[0] = 13 * math.cos(i * .85) * (1 - t) ** 1.2; k[2] = lerp(.2, 1, min(1, t * 1.6)); w[0] = EASE['out'](t); yield
    k[0] = 0; yield from scene.wait(3)
    for i in range(12 if s.level > 2 else 7):         # he tries to fly off the ground
        w[1] = True; k[3] = 1.6; k[0] = (i % 2) * 2 - 1; i % 3 or c.burst('turf', s.x + (i % 2 * 2 - 1) * 16, s.y + 1, 0, 2, 1.4, 0 if i % 2 else 180, 60, lift=.9, shape='leaf', rest=14, glow=False); yield
    w[1] = False; k[0] = k[3] = 0; yield from scene.wait(3)
    for i in range(5): k[1] = 7 * EASE['both']((i + 1) / 5); k[2] = 1; yield
    s.drawn = wheel; a[0] = 60; body.stamp(s, .8, 10); c.burst('spark', s.x, s.y, 3, 8, 2.4, lift=1.4, life=12); s.shade = 9; s.shut = 0
    for i in range(7): t = (i + 1) / 7; s.lift = 21.5 * 4 * t * (1 - t); a[0] += 40; yield
    s.drawn = None; s.lift = 0; body.stamp(s, .6); s.p = P(sink=5, lean=.08, feet=((-7, 0), (6, 0))); s.nu.shut = 12; yield from scene.wait(4); s.p = P(sink=0, feet=((-4, 0), (4, 0))); yield from scene.wait(5); yield from s.play(Key(P(head=(1, 0)), 1)); yield from scene.wait(2); yield from s.play(Key(s.rest, 2)); s.calm = True
for k, q in BASE.items(): scene.REST[k] = scene.REST[q]; body.TAKE[k], body.HURL[k] = body.TAKE[q], body.HURL[q]
body.HURL['shella'] = hurl_case
