# body_scale.py: the Shoal, a lean hunter on his toes (parts scale1..3, drawn by draw/scale.py): here he leans, sinks, stalks, bounds, reaches and pounces.
# limbs, tail, mane and shoal are drawn again by the same hand (draw/scale.py) wherever he is not at rest; at rest each is its part px for px
import functools, importlib.util, math, os
import alien, scene
from scene import P, Key, lerp, Cell, ink, rot
_s = importlib.util.spec_from_file_location('scale_drawn', os.path.join(alien.MINE, 'draw', 'scale.py')); D = importlib.util.module_from_spec(_s); _s.loader.exec_module(D)
KIND = 'scale'; CX, FEET = alien.CX, alien.FEET
for l in (1, 2, 3): alien.TONES[KIND, l] = dict(arm='nnk', leg='nnk', limb='nnk', tip='W', skin='nnk')
scene.REST[KIND] = P()
STATE = dict(t=0, up=0.0, drag=0.0, holds=False, stream=None)      # what his cell must know of him: time, how far his mane stands, his speed, whether a shape is in his hand, where the shoal goes
def own(px): return {(x - CX, y - FEET): c for (x, y), c in px.items()}
@functools.lru_cache(maxsize=None)
def drawn(level, f): return alien.read(f'{alien.MINE}/parts/{KIND}{level}_{f}.txt')
_picked, _cell, _arm = alien.picked, alien.cell, alien.arm
alien.picked = lambda kind, level, f: drawn(level, 'down' if f == 'up' else f) if kind == KIND else _picked(kind, level, f)
def go_(p, f):                                       # how far a px at height y has gone ahead and down with him
    k = p.lean if f == 'right' else 0; s = p.sink; return lambda y: (-(y + 9) * k * .85 if y < -9 else 0, s)
# ---- arms: shoulder, elbow, claw; scales on the forearm (levels 1 and 2)
SH = dict(right={1: ((1.5, -20), (3, -19)), 2: ((1.5, -17.5), (5, -18)), 3: ((-1, -21.5), (3, -22))}, down={1: ((-6, -20), (6, -20)), 2: ((-6, -17.5), (6, -17.5)), 3: ((-5, -23.5), (5, -23.5))})
HAND = dict(right={1: (12, -16), 2: (12, -8), 3: (13, -13)}, down={1: (-11, -7), 2: (-11, -6), 3: (-17, -15)})      # where the drawn near hand is
@functools.lru_cache(maxsize=4096)
def _limb(level, f, a, h, which, elbow):
    q = lambda v: (v[0] + CX, v[1] + FEET); far = which == 1; m = max(14.4, math.dist(a, h) * 1.03); e = alien.joint(a, h, m * .44, m * .56, elbow); T = 'nk' if far else 'nnk'
    px = D.limb([(*q(a), 2.4 if far and f == 'right' else 3.2), (*q(e), 2.4), (*q(h), 2)], T, True)
    if level < 3 and not (far and f == 'right'): b = (lerp(e[0], h[0], .96), lerp(e[1], h[1], .96)); px.update(D.sleeve(q((lerp(e[0], h[0], .08), lerp(e[1], h[1], .08))), q(b), 2.8, 2, -1 if (h[0] >= e[0]) else 1, out=1.9))
    px = own(px); d = math.dist(e, h) or 1; u, v = (h[0] - e[0]) / d, (h[1] - e[1]) / d
    for i in (-1, 0, 1):
        for j in (-1, 0, 1): i and j or px.__setitem__((round(h[0] + i), round(h[1] + j)), 'n')
    for z, r in ((-1.9, 3), (0, 3.8), (1.9, 3)):     # three fingers, a white claw on each
        for j in range(2, 9): k = j / 8; px[round(h[0] + u * r * k - v * z * min(1, k * 1.6)), round(h[1] + v * r * k + u * z * min(1, k * 1.6))] = 'W' if j == 8 else 'n'
    return ink(px)
def arm(kind, level, f, hand, which, p):
    if kind != KIND: return _arm(kind, level, f, hand, which, p)
    g = 'right' if f == 'right' else 'down'; a = SH[g][level][which]; dx, dy = go_(p, f)(a[1]); a = (a[0] + dx, a[1] + dy)
    if f == 'up': a = (-a[0], a[1])
    h = alien.reach(a, hand, 18); r = lambda v: (round(v[0] * 2) / 2, round(v[1] * 2) / 2); e = p.elbow if f == 'right' else (1 if (which == 0) == (g == 'down') else -1)
    return {q: 'yyWWyyyy'[(STATE['t'] // 6 - ord(c)) % 8] if c in '1234' else c for q, c in _limb(level, g, r(a), r(h), which, e).items()}, (math.floor(h[0] + .5), math.floor(h[1] + .5))
alien.arm = arm
# ---- legs: hip, knee ahead, hock behind, toes. the drawn ones, bent
LEG = dict(right={1: (((-3, -13, 4.6), (-1.5, -8.5, 3.4), (-7.4, -5, 2.2), (-6, -1.6, 2), -7), ((-2, -13, 4), (5.5, -10, 3), (3.5, -5, 2), (6.5, -1, 2), 5)),
    2: (((-4, -12.5, 4.4), (-2, -8, 3.2), (-9.4, -5, 2.2), (-8.5, -1, 2), -10), ((-3, -12, 4), (6, -9.5, 3), (3.5, -5, 2), (7, -1, 2), 6)),
    3: (((-2, -13, 4.6), (-1, -8.5, 3.4), (-6.4, -5, 2.2), (-5.5, -1, 2), -7), ((-1, -13, 4), (5, -9.5, 3), (3.5, -5, 2), (6.5, -1, 2), 5))},
    down={1: (((-3, -11, 4), (-5.5, -7, 3), (-4, -3.5, 2), (-5.5, -1.6, 2), -8), ((2, -11, 4), (4.5, -8, 3), (3, -4.5, 2), (4.5, -1.6, 2), 3)),
    2: (((-3, -10.5, 4), (-7.5, -7, 3), (-6, -3.5, 2), (-8, -1.6, 2), -11), ((2, -10.5, 4), (6.5, -8, 3), (5, -4.5, 2), (7, -1.6, 2), 6)),
    3: (((-2.5, -11.5, 4), (-4.5, -7.5, 3), (-3, -3.5, 2), (-4.5, -1.6, 2), -7), ((2, -11.5, 4), (4, -8, 3), (2.5, -4.5, 2), (4, -1.6, 2), 2))})
@functools.lru_cache(maxsize=4096)
def _leg(level, g, n, dx, dy, sink):
    H, K, C, A, x0 = LEG[g][level][n]; q = lambda v, x, y: (v[0] + x + CX, v[1] + y + FEET, v[2]); far = n == 1; up = max(0, -dy)
    pts = [q(H, 0, sink), q(K, dx * .45 + (sink * .4 + up * .35) * (g == 'right'), dy * .6 + sink * .55), q(C, dx * .95 - up * .5 * (g == 'right'), dy * 1.15 + sink * .12), q(A, dx, dy)]
    px = D.limb(pts, 'nk' if far else 'nnk', True); fx, fy = round(x0 + dx) + CX, round(-1 + dy) + FEET
    if up > 1.2 and g == 'right': px.update({(fx + i, fy + (i > 1) + (i > 2)): 'n' for i in range(5)}); px.update({(fx + i, fy - 1 + (i > 1)): 'n' for i in range(3)})      # off the ground his toes hang
    else: px.update(D.foot(fx, fy))
    return own(px)
_legs = alien.legs
def legs(kind, level, f, feet, sink):
    if kind != KIND: return _legs(kind, level, f, feet, sink)
    g = 'right' if f == 'right' else 'down'; r = lambda v: round(v * 2) / 2; return [dict(_leg(level, g, n, r(feet[n][0] - alien.LEGS_AT[n][0]), r(feet[n][1]), r(sink))) for n in (1, 0)]
alien.legs = legs
# ---- the tail, the mane, the shoal
TAIL = dict(right={1: [(-4, -14, 3.4), (-9.5, -12, 2.8), (-15, -14, 2.2), (-19.5, -13.5, 1.6), (-23.5, -10, 1)], 2: [(-5, -13, 3.4), (-11, -12, 2.8), (-17, -16, 2.2), (-20.5, -21, 2), (-19, -25, 1.6)], 3: [(-3, -14, 3.4), (-7.5, -9, 2.8), (-13, -4.5, 2.2), (-19.5, -3, 1.8), (-25, -5.5, 1.4)]})
def tail(level, p, d, t):                            # it lags behind him, straightens as he runs, whips as he strikes
    T = TAIL['right'][level]; s = p.sink; k = min(1, abs(d) / 7); out = []
    for i, (x, y, w) in enumerate(T):
        u = i / 4; out.append((x + CX + d * .55 * u ** 1.4 - p.lean * 5 * (1 - u), lerp(y, -15 - 5 * u, k * .6) + s * (1 - u * .7) + FEET + math.sin(t * .32 - i * 1.1) * 2.2 * u * k, w))
    return own(D.limb(out, 'nk'))
MANE = {1: ([(35, 21, 160, 2.6), (31.5, 24, 150, 3), (30.2, 27, 165, 3), (28.6, 30, 175, 2.6)], 2.2), 2: ([(35, 23.5, 143, 7), (33, 25, 150, 9.5), (31, 27.5, 158, 10), (29.5, 30, 168, 8.5), (27, 32.5, 176, 6)], 2.8)}
LIGHT = lambda i, t: 'yyWWyyyy'[(t // 6 - i) % 8]
def mane(level, p, up, d, t):                        # up: they stand, all of them; his speed lays them flat
    R, wide = MANE[level]; g = go_(p, 'right'); out = []
    for i, (x, y, a, l) in enumerate(R):
        dx, dy = g(y - FEET); w = math.sin(t * .3 - i * .9); a2 = a - 62 * up + max(-10, min(16, -d * 2.4)) + 3 * w * (1 - up); out.append(own(ink(D.blade((x + dx, y + dy), a2, l * (1 + .55 * up * (level == 1) + .28 * up * (level == 2)), wide, 'W' if up > .6 else LIGHT(i, t)))))
    return out
def shoal(level, f, p, t, st):
    """the loose scales of level 3 in his own frame: (behind him, before him). st['stream']: other ends of their way, [(x, y, before)] px of his frame"""
    beat = (t // 6) % 8 if not st['holds'] and abs(st['drag']) < .5 and not p.sink else (t / 6) % 8; g = go_(p, f); d = st['drag']; W = D.WAY[f]; way = None; lanes = None
    if st['stream'] or st['holds']: W = [*W[:5], *[(x + CX, y + FEET, z) for x, y, z in (st['stream'] or [(-1, -26, 0), (4, -24, 0)])]]; lanes = ((-2.4, 6), (0, 10), (2.4, 6))
    n = len(W) - 1; way = [(x + g(min(-10, y - FEET))[0] * (1 if i > 2 else .5) + d * 1.5 * math.sin(math.pi * min(1, i / 6)) * (i < 7), y + g(y - FEET)[1] * .7 - abs(d) * .5 * math.sin(math.pi * min(1, i / 7)), z) for i, (x, y, z) in enumerate(W)]
    A, B = {}, {}; L = D_L[(t // 6) % 8]
    for r, k, x, y, u, v, z, q in D.school(f, beat, way, lanes): (B if z else A).update({(X - CX, Y - FEET): L.get(c, c) for (X, Y), c in D.dart(x, y, u, v, 'ABCDEFGH'[int(q * 20 + r * .7) % 8], q < .62).items()})
    return A, B
D_L = [{c: 'yyWWWyyg'[(b - i) % 8] for i, c in enumerate('ABCDEFGH')} for b in range(8)]
def back_of(px):                                     # his head from behind: no face, the green runs down the middle
    xs = [x for x, _ in px]; m = (min(xs) + max(xs)) / 2; return {(x, y): 'g' if abs(x - m) < 1.6 and y > min(b for _, b in px) + 3 else 'k' if x - m > 3.4 else 'n' for (x, y), c in px.items()}
def cell(kind, level, f, p, held=None, off=None, under=None, over=None):
    if kind != KIND: return _cell(kind, level, f, p, held, off, under, over)
    st = STATE; t = st['t']; g = 'right' if f == 'right' else 'down'; P_, B, L = drawn(level, g); i = p.i % 8; go = go_(p, f); out = dict(under or {}); hands = []; own_ = {}; head_ = {}; gone = set(); turn = (p.hang.get('cast') or {}).get('turn', 0); d = st['drag'] + (p.hang.get('all') or {}).get('drag', 0) * .4; up = max(st['up'], min(1, max(0, -turn - 6) / 9)); still = p.sink == 0 and p.lean == 0
    for which, hand, thing in ((1, p.far, off), (0, p.near, held)):
        if hand is None: continue
        as_drawn = which == 0 and level < 3 and still and f != 'up' and math.dist(hand, HAND[g][level]) < .6
        if as_drawn:                                 # at rest the arm is the drawn one, and moves with its breath
            q = P_['arm' if f == 'right' else 'armL']; dx, dy = alien.shifted(P_, B, 'arm' if f == 'right' else 'armL', i); limb = alien.moved(alien.piece(q, L, i), dx, dy); at = (HAND[g][level][0] + dx, HAND[g][level][1] + dy)
        else: limb, at = alien.arm(kind, level, f, hand, which, p)
        h = dict(limb); h.update(thing(at) if thing else {}); h.update({q: c for q, c in limb.items() if math.dist(q, at) < 2.6 and c != 'k'}); hands.append((which, h)); gone.add(which)
    for w, h in hands:
        if (f == 'right' and w == 1) or f == 'up': out.update(h)
    rest3 = level == 3 and still and not st['holds'] and not st['stream'] and not d and f != 'up'
    A, Z = shoal(level, 'right' if f == 'right' else 'down', p, t, st) if level == 3 and 'shoal' not in p.hide and not rest3 else ({}, {}); stepping = bool(p.feet) or abs(p.sink) > .9; loose = f == 'right' and (abs(d) > .5 or p.lean or p.sink); mane_ = loose or up > .1; hx = hy = 0
    if A: own_.update(A)
    for n, q in sorted(P_.items(), key=lambda v: v[1]['z']):
        if n in p.hide or n.startswith('loose') and (not rest3 or 'shoal' in p.hide): continue
        if n in ('arm', 'armL') and 0 in gone or n in ('farm', 'armR') and 1 in gone: continue
        if n in ('legs', 'far') and stepping:
            if n == ('far' if f == 'right' else 'legs'): [own_.update(l) for l in alien.legs(kind, level, f, p.feet or alien.LEGS_AT, p.sink)]
            continue
        if n == 'tail' and loose: own_.update(tail(level, p, d, t)); continue
        if n.startswith('mane') and f == 'right' and mane_:
            if n == 'mane0': [own_.update(m) for m in mane(level, p, up, d, t)]
            continue
        dx, dy = alien.shifted(P_, B, n, i); px = alien.moved(alien.piece(q, L, i), dx, dy)
        if n in ('legs', 'far'): own_.update(px); continue
        if n == 'head':
            if f == 'up': px = back_of(px)
            a, b = go(-24 if level > 1 else -22); a += p.head[0]; b += p.head[1]; px = {(x + round(a), y + round(b)): c for (x, y), c in px.items()}
            if p.tilt: m = (round(4 + a), round(-22 + b)); px = {(x + m[0], y + m[1]): c for (x, y), c in rot(Cell({(x - m[0], y - m[1]): c for (x, y), c in px.items()}), p.tilt).px.items()}
            head_ = dict(px)                         # his neck reaches after his head
            if abs(p.head[0]) > 1.5 or p.head[1] < -1: r0 = max((x, y) for x, y in ((3 + go(-21)[0], -21 + go(-21)[1]),)); own_.update(own(D.limb([(r0[0] + CX, r0[1] + FEET, 4), (3 + a + CX, -24 + b + FEET, 3.4)], 'nnk', True)))
        else: px = {(x + round(go(y)[0]), y + round(go(y)[1])): c for (x, y), c in px.items()}
        own_.update(px)
    own_.update(Z);
    if f == 'up': own_ = {(-x, y): c for (x, y), c in own_.items()}
    out.update(ink(own_))
    for w, h in hands:
        if not ((f == 'right' and w == 1) or f == 'up'): out.update(h)
    if over: out.update(over)
    if f != 'up' and (hands or over or Z): out.update(ink(head_))      # no scale ever before his face
    st['head'] = set(head_); st['face'] = head_; return Cell(out, True)
alien.cell = cell
def clear(px, me):                                   # px round his feet, as they lie on the screen, without those within 2 px of his head
    H = STATE.get('head') or (); u = round(me.lift); return {(x, y): c for (x, y), c in px.items() if not any((x * me.f + a, y + u + b) in H for a, b in ((0, 0), (2, 0), (-2, 0), (0, 2), (0, -2), (1, 1), (-1, 1), (1, -1), (-1, -1)))}
def clear_at(px, me, dx, dy): dx, dy = round(dx), round(dy); return px if me.hidden else {(x - dx, y - dy): c for (x, y), c in clear({(x + dx, y + dy): c for (x, y), c in px.items()}, me).items()}
_live = scene.Alien.live
def live(s):
    p = _live(s)
    if s.kind == KIND:
        m = getattr(s.c, 'metal', None); p.i = s.c.t // 6; up = 1.0 if s.smearing else 0.0; was = getattr(s, 'up_', 0.0)
        if getattr(s, 'upt', -1) != s.c.t: s.upt = s.c.t; s.up_ = was + (up - was) * (.75 if up > was else .16); s.up_ = 0 if s.up_ < .06 else s.up_
        STATE.update(t=s.c.t, up=s.up_, drag=max(-8, min(8, s.soft)) * (1 if s.kind == KIND else 0) if abs(s.soft) > .45 else 0, holds=bool(m and not m.hide and p.near), stream=getattr(s, 'stream', None))
        if m and not m.hide and p.near and s.level == 3 and not getattr(s, 'stream', None): h = p.near; STATE['stream'] = [(-1, -26, 0), (h[0] * .6, h[1] - 8, 0), (h[0] - 1, h[1] - 1, 1)] if s.side_ == 'right' else None
        if s.level == 3 and m and any(n != m.name for n in m.know): p.hide = (*p.hide, 'shoal')      # it holds what else he knows: metal_scale.py schools
        p.lean = p.lean if p.lean < .3 else .3 + (p.lean - .3) * .4; p.sink = p.sink if p.sink < 3.5 else 3.5 + (p.sink - 3.5) * .5      # a hunter on two legs: he bends, he is never on his belly
    return p
scene.Alien.live = live
# ---- how he goes: he stalks, low, his head on one line, each foot set down before the weight comes; he runs in bounds, both hind legs thrown, his back closing and opening
def gait(s, n, q, k, run):
    side = s.side_ == 'right'
    if run:
        w = q * math.tau / 38; a, b = math.sin(w), math.cos(w); c = math.sin(w - .7); e = math.cos(w - .7); r = 8.5
        return dict(sink=(2.2 - 2.6 * max(0, b)) * k, lean=(.34 + .06 * a) * k, head=(1.4 * k, (.8 + .8 * a) * k), far=(10 + 4 * a, -14 + 2 * a) if side else None, feet=((-2 + (-r * a - 1) * k, -5 * max(0, b) * k), (3 + (-r * c - 1) * k, -5 * max(0, e) * k)) if side else ((-2, -3 * max(0, a)), (3, -3 * max(0, -a))), hang=dict(cast=dict(turn=16 * k)))
    w = q * math.tau / 25; r = 5; step = lambda v: ((v % 1) / .62, 0) if v % 1 < .62 else (1 - (v % 1 - .62) / .38, 1); (u, f1), (v, f2) = step(w / math.tau), step(w / math.tau + .5); lift = lambda x, up: -3.4 * math.sin(math.pi * x) * up
    return dict(sink=(1.4 + .7 * math.sin(2 * w)) * k, lean=.14 * k, head=(.8 * k, (.6 - .5 * math.sin(2 * w)) * k), feet=((-2 + (r - 2 * r * u) * k, lift(u, f1) * k), (3 + (r - 2 * r * v) * k, lift(v, f2) * k)) if side else ((-2, lift(u, f1)), (3, lift(v, f2))), hang=dict(cast=dict(turn=8 * k)))
scene.GAIT[KIND] = gait
def pounce(s, dx, v=(1, 0)):                         # his roll: he sinks to the grass, all scales down, is gone in one long low spring, claws first, and lands on them
    x0, y0 = s.x, s.y; m = getattr(s.c, 'metal', None); s.calm = False; yield from s.play(Key(P(sink=6, lean=.3, head=(1, 3), near=(9, -4), far=(12, -5), feet=((-4, 0), (2, 0)), hang=dict(cast=dict(turn=8))), 4, -3, 'both')); s.c.dust(s.x, s.y, 7, s.f); s.c.burst('turf', s.x - 6 * s.f, s.y, 0, 6, 1.8, 180 if s.f > 0 else 0, 70, lift=1.4, shape='leaf', rest=16, glow=False); x0 = s.x
    for i in range(11):
        t = (i + 1) / 11; e = 1 - (1 - t) ** 1.7; s.x, s.y = x0 + dx * e * v[0] * s.f, y0 + dx * e * v[1]; s.lift = 9 * math.sin(math.pi * t ** .8); w = max(0, 1 - t * 1.05); m and m.shed(s.x - 13 * s.f, s.y + (i % 3 - 1) * 2, 8 + s.lift + i % 4 * 2, 1.4 * s.f, 0, .5)
        s.p = P(sink=1 + 4 * t, lean=.62 * w + .2, head=(3 * w, 1.6 * w + 1), near=(lerp(9, 24, w ** .6), lerp(-3, -10, w)), far=(lerp(13, 27, w ** .6), lerp(-3, -13, w)), feet=((-2 - 10 * w, -4 * w), (3 - 7 * w, -8 * w)), hang=dict(cast=dict(turn=20 * w))); yield
    s.lift = 0; s.c.dust(s.x, s.y, 6, -s.f); s.c.burst('turf', s.x + 8 * s.f, s.y, 0, 4, 1.4, 0 if s.f > 0 else 180, 70, lift=1.2, shape='leaf', rest=16, glow=False); yield from s.play(Key(P(sink=6, lean=.24, head=(1, 3), near=(12, -3), far=(15, -3), feet=((-4, 0), (4, 0)), hang=dict(cast=dict(turn=-20))), 3), Key(s.rest, 6, how='both')); s.p = s.rest; s.calm = True
scene.LEAP[KIND] = pounce
