# body_metal.py: the three that wear a metal: caster (a crucible for a head, molten gold), glass (thin black under a broken mirror), lode (a stone mask on a
# mound of black metal). drawn parts in parts/ (draw/<kind>.py); here they lean, sink, step, reach and leap. right and down; up falls back to down
import functools, math
import alien, scene, body
from scene import P, Key, EASE, lerp, Cell, ink, tentacle, curve
KINDS = ('caster', 'glass', 'lode')
GROUP = dict(legs='legs', legfar='legs', body='trunk', foot='ground', run='back', crust='back', spines='back', back0='back', back1='back', back2='back', back3='back', drop='arm', arm='arm', armL='arm', armR='armfar', armfar='armfar',
    forearm='arm', forearmr='armfar', head='head', boil='head', face='head', slab='head', look='head', grip='head')
for n, g in GROUP.items(): alien.ROLE.setdefault(n, dict(legs='legs', trunk='trunk', ground='trunk', back='hang', arm='near', armfar='far', head='head')[g])
ARMS = dict(caster={1: ('ygn', 'gn'), 2: ('sso', 'gn'), 3: ('sso', 'so')}, glass={l: ('wwk', 'wk') for l in (1, 2, 3)}, lode={l: ('bnk', 'nk') for l in (1, 2, 3)})
for k in KINDS:
    for l in (1, 2, 3): alien.TONES[k, l] = dict(arm=(ARMS[k][l][0] * 2)[:3], leg='ygn' if k == 'caster' else 'wwk', limb='nkk', tip='b', skin='ggn' if k == 'caster' else 'ouu')
    scene.REST[k] = P()
NOW = [0]
@functools.lru_cache(maxsize=None)
def drawn(kind, level, f): return alien.read(f'{alien.MINE}/parts/{kind}{level}_{f}.txt')
_picked, _cell, _legs, _arm = alien.picked, alien.cell, alien.legs, alien.arm
alien.picked = lambda kind, level, f: drawn(kind, level, 'down' if f == 'up' else f) if kind in KINDS else _picked(kind, level, f)
SH = dict(caster=dict(right=((-3, -14), (2, -14)), down=((-6, -14), (6, -14))), glass=dict(right=((-4, -14), (2, -14)), down=((-6, -14), (6, -14))), lode=dict(right=((1, -10), (6, -11)), down=((-7, -10), (7, -10))))
def push(kind, p, f):                               # how far a px at height y has gone ahead and down with him
    k = p.lean if f == 'right' else 0; s = p.sink
    if kind == 'lode': return lambda y: (-y * k * .55, s * max(0, min(1, -y / 20)))      # a mound: its foot stays, its top runs ahead and down
    return lambda y: (-(y + 7) * k if y < -7 else 0, s)
def blade(px, a, b, w, off, tones):                 # a plate of mirror along the forearm, its point behind the elbow
    d = math.dist(a, b) or 1; u, v = (b[0] - a[0]) / d, (b[1] - a[1]) / d
    n = (v, -u) if u >= 0 else (-v, u); L = d + 9
    for i in range(round(L * 2)):
        q = i / 2; h = w * min(1, q / 7) * (1 if q < L - 3 else (L - q) / 3)
        for j in range(round(h * 2) + 1): r = j / 2 + off; px[math.floor(b[0] - u * (L - q - 1) + n[0] * r + .5), math.floor(b[1] - v * (L - q - 1) + n[1] * r + .5)] = 'W' if r >= h + off - .6 else tones[min(len(tones) - 1, int(q / L * len(tones)))]
def arm(kind, level, f, hand, which, p):
    if kind not in KINDS: return _arm(kind, level, f, hand, which, p)
    g = 'right' if f == 'right' else 'down'; a = SH[kind][g][which]; dx, dy = push(kind, p, f)(a[1]); a = (a[0] + dx, a[1] + dy); h = alien.reach(a, hand, 17 if kind != 'lode' else 19); far = which and f == 'right'; px = {}; T = ARMS[kind][level][1 if which else 0]
    if f == 'up': a = (-a[0], a[1])
    if kind == 'lode':                               # no arm: the metal runs out of him, thick at its root, and ends in three thorns
        m = ((a[0] + h[0]) / 2, max(a[1], h[1]) + 2.5); way = curve([a, m, h]); n = len(way)
        for i, (x, y) in enumerate(way):
            k = i / n; w = lerp(2.6, 1.1, k ** .7)
            for q in range(-6, 7):
                q = q / 2
                if abs(q) <= w: px[math.floor(x + .5), math.floor(y + q + .5)] = 'k' if q > .3 or far else 'b' if q < -w + .7 and (i + NOW[0]) % 18 < 11 else 'n'
        for i in (n // 3, n * 3 // 5): x, y = way[i]; [px.__setitem__((round(x - .3 * j), round(y - 2 - j)), 'b' if j > 1 else 'n') for j in range(3 if not far else 2)]
        for q in (-1, 0, 1): [px.__setitem__((round(h[0] + r * .8), round(h[1] + q * r * .75)), 'W' if r == 3 and q < 1 else 'b' if r > 1 else 'n') for r in range(4)]
        return ink(px), (math.floor(h[0] + .5), math.floor(h[1] + .5))
    m = max(12.5, math.dist(a, h) * 1.03); e = alien.joint(a, h, m * .46, m * .54, p.elbow if f == 'right' else (1 if (which == 0) == (g == 'down') else -1)); alien.line(px, a, e, 3.2 if not far else 2.4, T); alien.line(px, e, h, 2.6 if not far else 2, T[:2]); t = NOW[0]
    if kind == 'caster' and (level == 3 or level == 2 and not which):      # light wanders through the melt of his arm
        for (x, y), c in list(px.items()):
            if (x * 1.3 + y * .8 - t * .5) % 9 < 1.8: px[x, y] = 'W'
    d = math.dist(e, h) or 1; ux, uy = (h[0] - e[0]) / d, (h[1] - e[1]) / d; F = 'oso' if kind == 'caster' else 'opi'
    for i, q in enumerate((-1, 0, 1)):
        for r in ((1.6, 2.8) if q == 0 else (1.4, 2.2)): px[math.floor(h[0] + ux * r - uy * q * 1.7 + .5), math.floor(h[1] + uy * r + ux * q * 1.7 + .5)] = F[i]
    px[math.floor(h[0] + .5), math.floor(h[1] + .5)] = 's' if kind == 'caster' else 'W'; px = ink(px)
    if kind == 'glass' and level > 1 and not far: b = {}; blade(b, e, h, 2.6 + .4 * level, .8, 'nppiioos'); px = {**ink(b), **px} if f == 'right' else {**px, **ink(b)}
    return px, (math.floor(h[0] + .5), math.floor(h[1] + .5))
alien.arm = arm
FEET3 = dict(right=((-10, -1), (-1.5, 0), (7.5, 0)), down=((-9, 0), (0, 1), (9, 0)))
def legs(kind, level, f, feet, sink):               # caster: three thin legs, each bowed out; glass: two, long and black, a glass toe on each
    if kind not in KINDS: return _legs(kind, level, f, feet, sink)
    g = 'right' if f == 'right' else 'down'; out = []; o = [(a - c, b - d) for (a, b), (c, d) in zip(feet, alien.LEGS_AT if g == 'right' else ((-3, 0), (3, 0)))]
    if kind == 'glass':
        for n, (dx, dy) in enumerate(o):
            px = {}; hip = ((-3, -10 + sink), (1, -10 + sink))[n] if g == 'right' else ((-3, -9 + sink), (2, -9 + sink))[n]; x, y = ((-3, 0), (5, 0))[n] if g == 'right' else ((-4, 0), (4, 0))[n]; x += dx; y += dy; ank = (x, y - 1.5); kn = alien.joint(hip, ank, 5.2, 5.2, -1 if g == 'right' else (.4 if n else -.4)); T = 'kk' if n else 'wk'
            alien.line(px, hip, kn, 3, T + 'k'); alien.line(px, kn, ank, 2, T)
            for q in range(4): px[round(x) + q - (g != 'right') * 1, round(y)] = 'Wopp'[q] if n == 0 else 'pppn'[q]
            out.append(ink(px))
        return out[::-1]
    S = [o[0], (o[1][0] * -.4 + o[0][0] * .2, (o[0][1] + o[1][1]) / 2 if abs(o[0][0] - o[1][0]) > 5 else 0), o[1]]
    for n in (2, 1, 0) if g == 'right' else (0, 2, 1):
        x, y = FEET3[g][n]; x += S[n][0]; y += min(0, S[n][1]) if g == 'right' else S[n][1]; x += (-.45, 0, .45)[n] * max(0, sink - 1); hip = ((-3, 0, 2)[n], -9 + sink); bow = (-3.4, 0, 3.4)[n]; px = {}; W = curve([hip, (lerp(hip[0], x, .45) + bow, lerp(hip[1], y, .42) - .3 * sink * abs(bow) / 3.4), (x, y)]); m = len(W); T = ('yg', 'gn', 'nn')[n] if g == 'right' else ('yg', 'nn', 'gn')[n]
        for i, (a, b) in enumerate(W):
            k = i / m
            for q in ((-1, 0, 1) if k < .25 else (0, 1)): c = T[0] if q < 1 else T[1]; c = (('s' if q < 1 else 'o') if n < 2 else 'ou'[q > 0]) if level == 3 and k > .5 else c; px[math.floor(a + q * .8 + .5), math.floor(b + .5)] = 'W' if level == 3 and n < 2 and (i - NOW[0] // 2) % 22 < 2 and k > .5 else c
        foot = 's' if level == 3 and n < 2 else T[0]; px[round(x), round(y)] = px[round(x) + 1, round(y)] = foot; out.append(ink(px))
    return out
alien.legs = legs
def cell(kind, level, f, p, held=None, off=None, under=None, over=None):
    if kind not in KINDS: return _cell(kind, level, f, p, held, off, under, over)
    P_, B, L = drawn(kind, level, 'down' if f == 'up' else f); i = p.i % 8; go = push(kind, p, f); out = dict(under or {}); hands = []; own = {}; gone = set(); ground = {}
    for which, hand, thing in ((1, p.far, off), (0, p.near, held)):
        if hand is None: continue
        limb, at = alien.arm(kind, level, f, hand, which, p); g = dict(limb); g.update(thing(at) if thing else {}); g.update({q: c for q, c in limb.items() if math.dist(q, at) < 2.2 and c != 'k'}); hands.append((which, g)); gone.add('armfar' if which else 'arm')
    for w, g in hands:
        if (f == 'right' and w == 1) or f == 'up': out.update(g)
    stepping = kind != 'lode' and (p.feet or abs(p.sink) > .9); turn = (p.hang.get('cast') or p.hang.get('all') or {}).get('turn', 0); drag = (p.hang.get('all') or {}).get('drag', 0)
    for n, q in sorted(P_.items(), key=lambda v: v[1]['z']):
        g = GROUP[n]
        if n in p.hide or g in gone or (g in ('arm', 'armfar') and gone and n == 'drop'): continue
        px = alien.piece(q, L, i); dx, dy = alien.shifted(P_, B, n, i)
        if g == 'legs':
            if stepping:
                if n == 'legs': [ground.update(l) for l in alien.legs(kind, level, f, p.feet or (alien.LEGS_AT if f == 'right' else ((-3, 0), (3, 0))), p.sink)]
                continue
            ground.update(alien.moved(px, dx, dy)); continue
        px = alien.moved(px, dx, dy)
        if g == 'back' and (turn or drag):          # what stands behind him swings round where it grows out of him
            if f == 'right': r = max(x for x, _ in px), sum(y for x, y in px if x > max(a for a, _ in px) - 3) // max(1, len([1 for x, _ in px if x > max(a for a, _ in px) - 3])); px = alien._warp0(px, r, max(-26, min(26, turn * .55)), 1, 0, 0, max(-4, min(4, drag * .5)))
        if g == 'head':
            if kind == 'lode': hx, hy = go(-16); hx, hy = hx * 1.25 + p.head[0], hy + p.head[1]; px = {(x + round(hx), y + round(hy)): c for (x, y), c in px.items()}
            else: px = {(x + round(go(y)[0] + p.head[0]), y + round(go(y)[1] + p.head[1])): c for (x, y), c in px.items()}
            if p.tilt: px = scene.rot(Cell({(x - 1, y + 17): c for (x, y), c in px.items()}), p.tilt).px; px = {(x + 1, y - 17): c for (x, y), c in px.items()}
        elif kind == 'lode':
            w = {}
            for (x, y), c in px.items():
                a, b = go(y); w[x + round(a), y + round(b)] = c
            px = w
        elif g != 'ground': px = {(x + round(go(y)[0]), y + round(go(y)[1])): c for (x, y), c in px.items()}
        own.update(px)
    if kind == 'lode' and (abs(p.lean) > .12 or abs(p.head[0]) > 1.5 or p.head[1] < -1):      # the metal draws out into strands that hold the stone
        (ax, ay), (bx, by) = go(-15), go(-16); base = {}
        for j, (r, e) in enumerate((((-6, -17), (-3, -24)), ((-3, -13), (0, -17)), ((0, -9), (3, -12)))):
            if f == 'right': base.update(tentacle([(r[0] + ax, r[1] + ay), ((r[0] + e[0]) / 2 + (ax + bx) / 2, (r[1] + e[1]) / 2 + ay + 1), (e[0] + bx * 1.25 + p.head[0], e[1] + by + p.head[1])], 6, 3.4, 'nkk', edge=False))
        own = {**base, **own}
    out.update(ink({**ground, **own}))
    for w, g in hands:
        if not ((f == 'right' and w == 1) or f == 'up'): out.update(g)
    if over: out.update(over)
    return Cell(out, True)
alien.cell = cell
alien._warp0 = body._warp
_live, _tick = scene.Alien.live, scene.Alien.tick
def live(s):
    p = _live(s)
    if s.kind in KINDS: p.i = s.c.t // (5 if s.kind == 'lode' else 6); NOW[0] = s.c.t
    if s.kind == 'glass' and getattr(s, 'load', 0) > .5: p.hide = (*p.hide, 'back1', 'back2')      # these two of his fan are the third hand now
    return p
scene.Alien.live = live
def _caster(s, n, q, k, run):                       # one leg after another, the crucible stays level as if it were full
    w = q * math.tau / (22 if run else 16); a, b = math.sin(w), math.cos(w); r = 5 if run else 3.4; return dict(sink=(1.6 if run else .6) * k + .8 * abs(b), lean=(.26 if run else .1) * k, head=(-1.4 * k * a * .5, 0), feet=((-2 - r * a, -2.6 * max(0, b)), (3 + r * a, -2.6 * max(0, -b))), hang=dict(cast=dict(turn=10 * k)))
def _glass(s, n, q, k, run):                        # long steps on thin legs, bent low when he runs, his plates laid back
    w = q * math.tau / (30 if run else 20); a, b = math.sin(w), math.cos(w); r = 8 if run else 5; return dict(sink=(2.6 if run else .8) * k + abs(a) * 1.2, lean=(.42 if run else .14) * k, feet=((-2 - r * a, -3.4 * max(0, b)), (3 + r * a, -3.4 * max(0, -b))), hang=dict(cast=dict(turn=(24 if run else 10) * k)))
def _lode(s, n, q, k, run):                         # it does not step: the mound throws itself ahead in waves, the stone rides on it
    a = math.sin(q * math.tau / (20 if run else 15)); return dict(sink=1.6 + 2.2 * a * k, lean=((.3 if run else .12) + .14 * a) * k, head=(1.2 * a * k, 0), hang=dict(cast=dict(turn=14 * k + 8 * a)))
scene.GAIT.update(caster=_caster, glass=_glass, lode=_lode)
def leap(s, dx, v=(1, 0)):                          # his roll: pressed flat, thrown long and low, caught soft
    x0, y0 = s.x, s.y; m = getattr(s.c, 'metal', None); s.calm = False; yield from s.play(Key(P(sink=5, lean=-.1, near=(8, -7), feet=((-5, 0), (6, 0)), hang=dict(cast=dict(turn=-14))), 4, how='both')); s.c.dust(s.x, s.y, 7, s.f)
    for i in range(12):
        t = (i + 1) / 12; e = 1 - (1 - t) ** 1.8; s.x, s.y = x0 + dx * e * v[0] * s.f, y0 + dx * e * v[1]; s.lift = 11 * math.sin(math.pi * t ** .85); w = 1 - t; m and i % 2 == 0 and m.shed(s.x - 9 * s.f, s.y, 9 + s.lift, -1.2 * s.f, 0, .6)
        s.p = P(sink=3, lean=.62 * w + .05, near=(lerp(4, 13, w), -9), feet=((-3 - 8 * w, -2 * w), (3 - 7 * w, -3 * w)), hang=dict(cast=dict(turn=26 * w - 8))); yield
    s.lift = 0; s.c.dust(s.x, s.y, 6, -s.f); yield from s.play(Key(P(sink=5, lean=.08, near=(9, -7), feet=((-4, 0), (6, 0)), hang=dict(cast=dict(turn=-16))), 3), Key(s.rest, 5, how='both')); s.p = s.rest; s.calm = True
for k in KINDS: scene.LEAP[k] = leap
