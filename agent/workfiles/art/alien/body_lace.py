# body_lace.py: the Wirewright, slender and dark, thin copper wire under tension on him: a cradle between his hands, a harp on his back, at last a fan of ribs.
# drawn parts: parts/lace*.txt (draw/lace.py); here he leans, sinks, steps, reaches, leaps. every wire is drawn anew as a line, never bent px. up falls back to down
import copy, functools, math
import alien, scene
from scene import P, Key, EASE, lerp, Cell, ink
KIND = 'lace'; HOMES = ('leaf', 'quick', 'one', 'fan', 'crown', 'arch')
GROUP = dict(legs='legs', body='trunk', neck='trunk', head='head', bound='head', arm='near', armL='near', armfar='far', armR='far', strings='string', reins='string')
for n, g in GROUP.items(): alien.ROLE.setdefault(n, dict(string='hang', trunk='trunk').get(g, g))
for l in (1, 2, 3): alien.TONES[KIND, l] = dict(arm='uww', leg='uww', limb='sso', tip='s', skin='uuw')
scene.REST[KIND] = P()
NOW = [0]
def loc(x, y): return x - 32, y + 1 - 46
HARP = dict(right=[((15, 14), (28, 27), 's'), ((17, 19), (27, 29), 's'), ((20, 25), (27, 32), 's'), ((15, 13), (27, 36), 'o')], down=[((15, 9), (20, 34), 's'), ((19, 17), (23, 33), 's'), ((15, 8), (27, 31), 'o')])
FAN = dict(right=([(9, 8), (6, 30)], (27, 29)), down=([(20, 7), (14, 11), (10, 18)], (29, 29))); FOLD = [0.0, None, -1]; HARPK = (.3, .52, .74, .96)
def way(a, b, bow=0):                               # px from a to b one after another without corners; bow: px its middle stands off the straight line
    d = math.dist(a, b) or 1; nx, ny = -(b[1] - a[1]) / d, (b[0] - a[0]) / d; n = max(1, round(d * 3)); out = []
    for i in range(n + 1):
        k = i / n; h = 4 * k * (1 - k) * bow; q = (math.floor(a[0] + (b[0] - a[0]) * k + nx * h + .5), math.floor(a[1] + (b[1] - a[1]) * k + ny * h + .5))
        if out and out[-1] == q: continue
        if len(out) > 1 and abs(out[-2][0] - q[0]) <= 1 and abs(out[-2][1] - q[1]) <= 1: out.pop()
        out.append(q)
    return out
def wire(px, a, b, tone='s', bow=0, run=None):      # one strand; run: where on it, 0 to 1, the light is
    W = way(a, b, bow); n = len(W)
    for j, q in enumerate(W): px[q] = 'W' if run is not None and abs(j - run * n) < 1.6 else tone
    return px
def kept(p):                                         # crouched he keeps a body: he folds in the knees, trunk and long neck stay seen
    if p.sink <= 3 and abs(p.head[0]) <= 4 and p.head[1] <= 1.5: return p
    q = copy.copy(p); q.sink = min(p.sink, 3 + max(0, p.sink - 3) * .35); q.head = (max(-4, min(4, p.head[0])), min(1.5, p.head[1])); return q
RIB = [None]
def rib(k): O, B = RIB[0] or [loc(*q) for q in (FAN['right'][1], FAN['right'][0][1])]; return O[0] + (B[0] - O[0]) * k, O[1] + (B[1] - O[1]) * k + 1      # a place on the lower rib, slack wire hangs there
def push(p, f): k = p.lean if f == 'right' else 0; return lambda y: (-(y + 7) * k if y < -7 else 0, p.sink)
SH = dict(right=((-3, -15), (1, -16)), down=((-4, -15), (4, -15)))
def shoulder(level, p, f, which): x, y = SH['right' if f == 'right' else 'down'][which]; y -= 2 * (level == 3); dx, dy = push(p, f)(y); return x + dx, y + dy
_picked, _cell, _legs, _arm = alien.picked, alien.cell, alien.legs, alien.arm
@functools.lru_cache(maxsize=None)
def drawn(level, f): return alien.read(f'{alien.MINE}/parts/lace{level}_{f}.txt')
alien.picked = lambda kind, level, f: drawn(level, 'down' if f == 'up' else f) if kind == KIND else _picked(kind, level, f)
def arm(kind, level, f, hand, which, p):
    if kind != KIND: return _arm(kind, level, f, hand, which, p)
    a = shoulder(level, p, f, which); h = alien.reach(a, hand, 17); far = which and f == 'right'; px = {}; m = max(13, math.dist(a, h) * 1.02); e = alien.joint(a, h, m * .48, m * .52, p.elbow if f == 'right' else (1 if which == 0 else -1))
    alien.line(px, a, e, 2.7 if not far else 2, 'uwk' if not which else 'wk'); alien.line(px, e, h, 2.1, 'uw' if not which else 'ww'); d = math.dist(e, h) or 1; ux, uy = (h[0] - e[0]) / d, (h[1] - e[1]) / d
    if level > 1 and not far:
        for q, c in ((.25, 's'), (.5, 'o')):         # the wire laid round his forearm
            for z in (-1, 0, 1): x, y = e[0] + ux * d * q - uy * z, e[1] + uy * d * q + ux * z; k = (math.floor(x + .5), math.floor(y + .5)); px.update({k: c} if k in px else {})
    for q in (-1, 0, 1):                             # three long fingers, spread
        for r in (1, 2, 3, 3.8) if q else (1, 2, 3, 4.4): s = min(1, r / 2.5); px[math.floor(h[0] + ux * r - uy * q * 2 * s + .5), math.floor(h[1] + uy * r + ux * q * 2 * s + .5)] = 'u' if q < 1 and not which else 'w'
    return ink(px), (math.floor(h[0] + ux * 2 + .5), math.floor(h[1] + uy * 2 + .5))
alien.arm = arm
FEET = {1: ((-1, 0), (3, 0)), 2: ((-6, 0), (4, 0)), 3: ((-1, 0), (3, 0))}; FEETD = {1: ((-3, 0), (3, 0)), 2: ((-4, 0), (3, 0)), 3: ((-2, 0), (2, 0))}
def legs(kind, level, f, feet, sink):
    if kind != KIND: return _legs(kind, level, f, feet, sink)
    r = f == 'right'; out = []; top = -10 - 2 * (level == 3) + sink; moving = min(1, sum(math.dist(a, b) for a, b in zip(feet, alien.LEGS_AT)) / 4); base = [tuple(lerp(u, v, moving) for u, v in zip(a, b)) for a, b in zip(FEET[level] if r else FEETD[level], ((-1, 0), (1, 0)) if r else ((-2, 0), (2, 0)))]
    for n, ((x, y), (a, b), (u, v)) in enumerate(zip(feet, alien.LEGS_AT, base)):
        x, y = x - a + u, y - b + v; hip = ((-2, top), (1, top))[n] if r else ((-2, top), (2, top))[n]; ank = (x - .3, y - 1); seg = 5.2 + (level == 3); kn = alien.joint(hip, ank, seg, seg, -1 if r else (.4 if n else -.4)); px = {}
        alien.line(px, hip, kn, 2.9, 'uwk' if not n else 'wkk'); alien.line(px, kn, ank, 2, 'uw' if not n else 'wk')
        for q in range(3 if r else 2): px[round(x) + q - (not r and not n), round(y)] = 'u' if q < 1 and not n else 'w'
        out.append(ink(px))
    return out[::-1]
alien.legs = legs
def other(near): return near[0] + 1, near[1] - 8
def back(level, f, turn, drag, t, load=0):          # harp or fan as lines, swung round where they root in his spine. turn: he runs, they lie back and the fan shuts like a hand; below 0 it opens wide
    px = {}; a = math.radians(max(-24, min(24, turn)) * (-.8 if f == 'right' else 0)); bow = max(-2.5, min(2.5, drag * .5))
    if level == 2:
        for i, (p, o, c) in enumerate(HARP[f]): p, o = loc(*p), loc(*o); x, y = p[0] - o[0], p[1] - o[1]; wire(px, (o[0] + x * math.cos(a) - y * math.sin(a), o[1] + x * math.sin(a) + y * math.cos(a)), o, c, bow * (c == 's') * (-1) ** i, (t * .06 + i * .3) % 2)
    if level == 3:                                   # fold: while he fights, it is half shut and dark, so that the shape in his hand is the one bright thing
        T, O = FAN[f]; O = loc(*O); T = [loc(*q) for q in T]; fold = FOLD[0]; g = (max(.5, 1 - max(0, turn) / 48) if turn > 0 else 1 - turn / 90) * (1 - .55 * fold); W = [math.atan2(y - O[1], x - O[0]) % math.tau for x, y in T]; R = [math.dist(q, O) * (1 - .12 * fold) for q in T]; mid = sum(W) / len(W); dim = fold > .5
        for s in ((1,) if f == 'right' else (1, -1)):
            E = [(O[0] + r * math.cos(mid + (w - mid) * g + a), O[1] + r * math.sin(mid + (w - mid) * g + a)) for w, r in zip(W, R)]; m = lambda q: q if s > 0 else (-1 - q[0], q[1])
            if f == 'right':
                RIB[0] = (O, E[1])
                on = lambda q, k: (O[0] + (q[0] - O[0]) * k, O[1] + (q[1] - O[1]) * k)
                for i, k in enumerate(HARPK): wire(px, on(E[0], k), on(E[1], k), 's' if not dim else 'u', bow * (-1) ** i, None if dim else (t * .06 + i * .3) % 2) if not dim or i % 2 == 0 else None
                for i, q in enumerate(E): wire(px, O, q, 'o' if not dim or i == 0 else 'u')
                continue
            for i in range(0 if dim else min(2, len(E) - 1)): b = E[i + 1]; wire(px, m(E[i]), m(((b[0] + O[0]) / 2, (b[1] + O[1]) / 2)), 'o', bow * (-1) ** i)
            for i, q in enumerate(E): wire(px, m(q), m(O), 's' if not dim else 'ouu'[i], 0, None if dim else (t * .06 + i * .25) % 2)
    return px
def cell(kind, level, f, p, held=None, off=None, under=None, over=None):
    if kind != KIND: return _cell(kind, level, f, p, held, off, under, over)
    p = kept(p); g = 'right' if f == 'right' else 'down'; P_, B, L = drawn(level, g); i = p.i % 8; go = push(p, g); out = dict(under or {}); own = {}; ground = {}; hands = []; h = p.hang or {}; turn = (h.get('cast') or h.get('all') or {}).get('turn', 0); drag = (h.get('all') or {}).get('drag', 0); near, far_ = p.near, p.far
    if near and not far_: far_ = other(near) if g == 'right' else (6, -14)
    if far_ and not near: near = (far_[0] - 7, far_[1] - 6)
    posed = near is not None
    if posed:
        q = type(p)(p.sink, p.lean, p.head, p.tilt, near, far_, p.elbow, p.feet, p.hang, p.phase, p.hide, p.i)
        for which, hand, thing in ((1, far_, off), (0, near, held)): limb, at = arm(kind, level, f, hand, which, q); w = dict(limb); w.update(thing(at) if thing else {}); w.update({z: c for z, c in limb.items() if math.dist(z, at) < 2.4 and c != 'k'}); hands.append((which, w))
    for w, x in hands: out.update(x) if g == 'right' and w == 1 else None
    swung = abs(turn) > 2 or abs(drag) > .8 or level == 3 and FOLD[0] > .04; stepping = p.feet or abs(p.sink) > .9; bx = {}
    for n, q in sorted(P_.items(), key=lambda v: v[1]['z']):
        role = GROUP.get(n) or ('string' if n == 'harp' and level == 3 else 'back')
        if n in p.hide or role in p.hide or posed and role in ('near', 'far', 'string'): continue
        px = alien.piece(q, L, i); dx, dy = alien.shifted(P_, B, n, i)
        if role == 'legs':
            if stepping: [ground.update(l) for l in legs(kind, level, g, p.feet or alien.LEGS_AT, p.sink)]
            else: ground.update(alien.moved(px, dx, dy))
            continue
        if role == 'back':
            if not swung: sx, sy = go(-17); own.update(alien.moved(px, dx + sx, dy + sy))
            continue
        px = alien.moved(px, dx, dy)
        if role == 'head':
            sx, sy = go(-22); px = alien.moved(px, sx + p.head[0], sy + p.head[1])
            if abs(p.tilt) > 7: px = scene.rot(Cell({(x - 1, y + 20): c for (x, y), c in px.items()}), p.tilt).px; px = {(x + 1, y - 20): c for (x, y), c in px.items()}
        else: px = {(x + round(go(y)[0]), y + round(go(y)[1])): c for (x, y), c in px.items()}
        own.update(px)
    if swung and 'back' not in p.hide: sx, sy = go(-17); dy = alien.shifted(P_, B, 'body', i)[1]; RIB[0] = None; bx = alien.moved(back(level, g, turn, drag, NOW[0]), sx, sy + dy); RIB[0] = RIB[0] and [(x + sx, y + sy + dy) for x, y in RIB[0]]
    elif level == 3: RIB[0] = None
    if posed and abs(p.head[0]) + abs(p.head[1]) > 1.2 and 'head' not in p.hide:       # the long neck follows the head
        ax, ay = go(-19 - 2 * (level == 3)); cx, cy = go(-22); a, b = (-1 + ax, -18 - 2 * (level == 3) + ay), (-1 + cx + p.head[0], -21 - 2 * (level == 3) + cy + p.head[1]); nk = {}; alien.line(nk, a, b, 3, 'wsw'); own = {**nk, **own}
    out.update(ink({**ground, **bx, **own}))
    for w, x in hands: out.update(x) if not (g == 'right' and w == 1) else None
    if over: out.update(over)
    return Cell(out, True)
alien.cell = cell
_live = scene.Alien.live
CRADLE = dict(right=((7, -9), (9, -18)), down=((-6, -8), (5, -18)))
def live(s):                                        # with nothing learnt the wire is strung between his own two hands: at rest his drawn sprite, moving both hands before him
    p = _live(s)
    if s.kind != KIND: return p
    p.i = s.c.t // 5; NOW[0] = s.c.t; m = getattr(s.c, 'metal', None)
    if FOLD[1] is not s.c or FOLD[2] != s.c.t: to = float(s.level == 3 and bool(m) and m.name not in HOMES); FOLD[0] = to if FOLD[1] is not s.c or s.c.t < 26 else FOLD[0] + (to - FOLD[0]) * .3; FOLD[1:] = [s.c, s.c.t]
    if (not m or m.name in HOMES) and not getattr(s, 'busy', 0):
        if s.p is s.rest: p.near = p.far = None
        else: (a, b), (c, d) = CRADLE['right' if s.side_ == 'right' else 'down']; k = math.sin(s.x * .16); p.near, p.far = (a + k, b), (c + k * .5, d - abs(k))
    return p
scene.Alien.live = live
def _lace(s, n, q, k, run):                         # he goes as on a rope: every foot lifted high, set down on one line before the other, the trunk upright; running, long low bounds, the fan shut behind him
    w = q * math.tau / (34 if run else 22); a, b = math.sin(w), math.cos(w); r = 8.5 if run else 5.5; u = 4 if run else 3.6
    return dict(sink=(1.6 if run else .3) * k + abs(a) * (1.6 if run else .9), lean=(.3 if run else .05) * k, feet=((-2 - r * a, -u * max(0, b)), (3 + r * a, -u * max(0, -b))), hang=dict(cast=dict(turn=(24 if run else 8) * k), all=dict(drag=1.6 * b * k)))
scene.GAIT[KIND] = _lace
def leap(s, dx, v=(1, 0)):                          # his roll: he throws a wire ahead, it bites the turf, and he is drawn along it, flat and straight as an arrow
    x0, y0 = s.x, s.y; s.calm = False; s.busy = 1; end = (x0 + (dx + 12) * s.f, y0 + 1); on = [0.0, 1.0]
    def rope(sc, t):
        if on[1] <= 0: return
        h = s.world(s.hand(1)); a = (h[0], h[1] - h[2]); e = (lerp(a[0], end[0], on[0]), lerp(a[1], end[1], on[0])); px = {}
        for o in (0, 3): wire(px, (a[0] - s.x, a[1] - o * .6 - s.y), (e[0] - s.x, e[1] - s.y), 's', 0, (t * .2) % 1)
        sc.put(Cell(ink(px), True), s.x, s.y, shadow=False, z=.6)
    s.c.each.append(rope); yield from s.play(Key(P(sink=3, lean=-.12, near=(-2, -12), far=(-4, -20), hang=dict(cast=dict(turn=-18))), 2, how='both')); A = P(sink=3, lean=.2, near=(12, -14), far=(17, -17), feet=((-6, 0), (4, 0)), hang=dict(cast=dict(turn=10)))
    for i in range(3): on[0] = (i + 1) / 3; s.p = A; yield
    s.c.dust(s.x, s.y, 7, s.f)
    for i in range(10):
        t = (i + 1) / 10; e = 1 - (1 - t) ** 2; s.x, s.y = x0 + dx * e * v[0] * s.f, y0 + dx * e * v[1]; s.lift = 8 * math.sin(math.pi * t ** .8); w = 1 - t; on[1] = t < .85
        s.p = P(sink=3 - w, lean=.75 * w + .05, near=(lerp(6, 15, w), -13), far=(lerp(9, 18, w), -15 + 4 * w), feet=((-3 - 11 * w, -2 * w), (3 - 12 * w, -4 * w)), hang=dict(cast=dict(turn=26 * w - 8), all=dict(drag=3 * math.sin(i * 2.2)))); yield
    s.lift = 0; on[1] = 0; s.c.each.remove(rope); s.c.dust(s.x, s.y, 6, -s.f)
    yield from s.play(Key(P(sink=4, lean=.04, near=(9, -9), far=(8, -18), feet=((-5, 0), (5, 0)), hang=dict(cast=dict(turn=-20))), 3), Key(s.rest, 5, how='both')); s.p = s.rest; s.calm = True; s.busy = 0
scene.LEAP[KIND] = leap
