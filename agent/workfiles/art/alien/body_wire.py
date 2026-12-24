# body_wire.py: the alien who holds the Nerve (wirea the bar, wireb the seed, wirec the stoop): smoked glass, a rim of light, his nerves lit inside.
# wirea walks, runs, leaps and is struck; cord(me, end, tip) is where the weapon leaves him
# what is still comes from parts/; what lives on him (LIVE) is drawn by the clock of his pose, so a thin line never breaks
import math, sys
import scene, alien                                 # scene first: alien puts mobs/ram, with a scene.py of its own, ahead on the path
from alien import curve, lerp, ink
def rows(x, y, *R): return {(x + i, y + j): c for j, r in enumerate(R) for i, c in enumerate(r) if c not in '. '}
def stroke(pts, w0, w1=None, mid=None):             # the px of a limb along points
    w1 = w0 if w1 is None else w1; way = curve(pts); o = set()
    for i, (x, y) in enumerate(way):
        k = i / (len(way) - 1); r = (lerp(w0, w1, k) if mid is None else lerp(w0, mid, k * 2) if k < .5 else lerp(mid, w1, k * 2 - 1)) / 2
        for a in range(math.floor(x - r - 1), math.ceil(x + r + 2)):
            for b in range(math.floor(y - r - 1), math.ceil(y + r + 2)):
                if (a - x) ** 2 + (b - y) ** 2 <= r * r + .05: o.add((a, b))
    return o if max(w0, w1, mid or 0) < 2 else o - {(a, b) for a, b in o if sum(q in o for q in ((a + 1, b), (a - 1, b), (a, b + 1), (a, b - 1))) < 2}
def glass(mask, lit='b', rim='n', far='w', core='k', deep=None):
    """smoked glass: a lit edge at the upper left, wine light of his nerves on the far edge, dark between; deep: a second band under the lit edge"""
    px = {}; near = [(i, j, math.hypot(i, j)) for i in range(-3, 4) for j in range(-3, 4) if i or j]
    for x, y in mask:
        L = min((d for i, j, d in near if (-i - j * 1.1) / d > .8 and (x + i, y + j) not in mask), default=9); R = min((d for i, j, d in near if (i + j * .9) / d > .8 and (x + i, y + j) not in mask), default=9)
        if far == core and ((x + 1, y) not in mask or (x, y + 1) not in mask): px[x, y] = core; continue
        px[x, y] = lit if L < 1.2 or L < 1.5 and R > 2 else rim if L < (2.9 if deep else 1.5) and R > 1.5 else far if R < 1.5 else core
    return px
def thin(pts):                                      # a line one px wide, no doubled corners
    q = []
    for x, y in curve(pts):
        p = (math.floor(x + .5), math.floor(y + .5))
        if not q or q[-1] != p: q.append(p)
    i = 1
    while i < len(q) - 1:
        if abs(q[i - 1][0] - q[i + 1][0]) == 1 and abs(q[i - 1][1] - q[i + 1][1]) == 1: q.pop(i)
        else: i += 1
    return q
def nerve(pts, dim=False, at=0, each=2):            # a nerve as light letters: the beat runs from its first point to its last; dim: seen only as the beat passes
    return {p: ('ABCDEFGH' if dim else '12345678')[(at + i // each) % 8] for i, p in enumerate(thin(pts))}
HALO = str.maketrans('12345678ABCDEFGH', 'IJKLMNOPQRSTUVXY')
def halo(px, skip=''):                              # light in glass has no edge: it fades into the dark round it, purple as the beat goes by, wine between two
    o = {}
    for (x, y), c in px.items():
        if c not in '12345678ABCDEFGH': continue
        for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if px.get(q) == 'k' and all((q[0] + i, q[1] + j) in px for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))) and (q not in o or c in '12345678'): o[q] = c.translate(HALO)
    return {**px, **o}
def mir(px): return {**px, **{(-x, y): c for (x, y), c in px.items()}} if isinstance(px, dict) else px | {(-x, y) for x, y in px}
def over(*L):
    o = {}
    for p in L: o.update(p)
    return o
def pulse(q, ph, at=0, each=2, dim=None):           # the same light by the clock: ph in turns of 8 beats; dim: what it is between two beats
    b = ph / math.tau * 8; o = {}
    for i, p in enumerate(q): v = (b - at - i / each) % 8; o[p] = 'W' if v < 1 else 'i' if not dim or v < 2 else 'p' if v < 3 else dim
    return o
def limb(pts, w0, w1, ph, at=0, lit='n', rim='n', far='k', dim='k', core=None, tip=None, mid=None):       # a living limb: glass, inked by itself, a beat running down it
    px = glass(stroke(pts, w0, w1, mid), lit, rim, far); q = thin(pts)
    if dim: px.update({p: c for p, c in pulse(q, ph, at, 2, None if dim == 'i' else dim).items() if p in px})
    if tip: px.update({p: tip for p in q[-2:]})
    return ink(px)
def swing(pts, ph, a, b=0, late=.8):                # points that sway, the last the most
    n = len(pts) - 1; return [(x + a * (i / n) ** 1.4 * math.sin(ph - i * late), y + b * (i / n) ** 1.4 * math.cos(ph - i * late)) for i, (x, y) in enumerate(pts)]
def flat(pts, sx=1): return [(x * sx, y) for x, y in pts]
def fill(poly):                                     # px inside a closed way
    o = set(); ys = [y for _, y in poly]; n = len(poly)
    for y in range(math.floor(min(ys)), math.ceil(max(ys)) + 1):
        xs = sorted(a[0] + (y - a[1]) / (b[1] - a[1]) * (b[0] - a[0]) for a, b in ((poly[i], poly[(i + 1) % n]) for i in range(n)) if (a[1] <= y) != (b[1] <= y))
        for a, b in zip(xs[::2], xs[1::2]): o |= {(x, y) for x in range(math.ceil(a - .3), math.floor(b + .3) + 1)}
    return o
LIVE = {}                                           # (kind, part, facing) -> fn(level, phase, drag) -> px
def claw(px, q):                                    # three long fingers at a limb's end, the way it goes
    (a, b), (x, y) = q[-2], q[-1]; d = math.dist((a, b), (x, y)) or 1; u, v = (x - a) / d, (y - b) / d; o = {}
    for k in (-1, 0, 1):
        for i in range(1, 6 if k == 0 else 5): w = k * min(i, 2.2) * .9; o[math.floor(x + u * i - v * w + .5), math.floor(y + v * i + u * w + .5)] = 'W' if i > 3 else 'n'
    return over(ink(o), px)
def live(kind, part, f):
    def put(fn): LIVE[kind, part, f] = fn; return fn
    return put
KINDS = ('wirea', 'wireb', 'wirec')
# wirea, the bar: a head like a bar with an eye at each end, one ahead, one behind; the light of both runs in and down his throat.
# 2: the ends of the bar grow and hang as two feelers. 3: four, two arched high, two reaching for the ground
def bentway(q, H, ph=0):                             # a way turned round its root, stretched, waved, dragged; H: dict of Pose.hang
    if not isinstance(H, dict) or not any((H.get('turn'), H.get('wave'), H.get('drag'), H.get('far', 1) != 1)): return q
    (x0, y0), n = q[0], len(q) - 1; a, far = math.radians(H.get('turn', 0)), H.get('far', 1); o = []
    for i, (x, y) in enumerate(q): k = i / n; b = a * min(1, k * 1.6); u, v = (x - x0) * far, (y - y0) * far; o.append((x0 + u * math.cos(b) - v * math.sin(b) + H.get('drag', 0) * k ** 1.2 + H.get('wave', 0) * k * math.sin(ph - k * 4), y0 + u * math.sin(b) + v * math.cos(b)))
    return o
def _lobes(ways, ph, m=1, w=4.8, H=None):                  # thick feelers off the ends of the bar, a light in each tip
    o = {}
    for j, (q, a) in enumerate(ways): q = bentway(q, H, ph - a); o.update(limb(flat(swing(q, ph - a, 1.8, 1.6), m), w, 1.6, ph, 2 + j, 'b' if m > 0 else 'n', far='w', tip='W'))
    return o
LOBES = {                                           # (level, facing): name -> ways of its feelers, root first; from the front one side, the other mirrors it
    (2, 'right'): dict(lobe=[([(-4, -23), (-10, -23), (-14, -18), (-14, -11), (-17, -6)], 0)]),
    (3, 'right'): dict(lobe=[([(-4, -24), (-11, -28), (-16, -25), (-18, -19), (-21, -16)], 0), ([(-4, -22), (-9, -20), (-12, -14), (-11, -9), (-13, -5)], 1.3)], lobefore=[([(4, -24), (10, -27), (14, -23), (15, -17), (13, -12)], 2.2)]),
    (2, 'down'): dict(lobe=[([(6, -23), (12, -23), (15, -17), (14, -10), (11, -5)], 0)]), (3, 'down'): dict(lobe=[([(7, -24), (11, -28), (17, -28), (21, -23), (20, -16)], 0), ([(7, -21), (11, -19), (13, -13), (13, -7), (16, -3)], 1.3)]),
    (2, 'up'): dict(lobe=[([(5, -22), (9, -25), (14, -22), (15, -15), (12, -8)], 0)]), (3, 'up'): dict(lobe=[([(5, -22), (10, -28), (17, -28), (21, -23), (20, -16)], 0), ([(4, -22), (8, -23), (12, -17), (13, -10), (16, -5)], 1.3)])}
WIDTH = {(2, 'lobe'): 4.8, (3, 'lobe'): 4, (3, 'lobefore'): 3.6}
def feeler(n, f):
    def fn(l, ph, H):
        W = LOBES[l, f][n]; w = WIDTH[l, n]
        return _lobes(W, ph, 1, w, H) if f == 'right' else over(_lobes(W, ph - .7, 1, w, (H := {**H, 'drag': -H.get('drag', 0)} if isinstance(H, dict) else None)), _lobes(W, ph, -1, w, H))
    LIVE['wirea', n, f] = fn
for _f in ('right', 'down', 'up'): feeler('lobe', _f)
feeler('lobefore', 'right')
# wireb, the seed: a shut shell for a head with a seam of light. 2: it parts and the nerve feels out. 3: it stands open as a hood, and what lay in it has come out: a face of light
def _half(o, t, m=1):                               # one half of the shell from the front, o how far open, t px taller
    outer = curve([(1, -13), (5 + o * 1.5, -16), (5 + o * 5, -21 - t * .3), (o * 9, -26 - t)]); inner = curve([(o * 9, -26 - t), (.2 + o * 6, -21), (o * 2.6, -16), (0, -13)]); return {(round(x * m), y) for x, y in fill(outer + inner)}
def _open(l, ph): return {2: .4 + .1 * math.sin(ph), 3: 1 + .08 * math.sin(ph)}[l], {2: 1, 3: 3}[l]
HEART = {(0, -3): 'W', (-1, -2): 'W', (0, -2): 'W', (1, -2): 'W', (-1, -1): 'W', (0, -1): 'W', (1, -1): 'W', (0, 0): 'W'}
def _tree(l, ph, ends, base=(0, -14)):              # the light that was the seam, still with its white heart
    o = {}
    for j, q in enumerate(ends): w = thin([base] + swing(q, ph - j * 1.1, 2 if l < 3 else 1.5, .7)); o.update(pulse(w, ph, j)); o[w[-1]] = 'e'
    o.update({(x + base[0], y + base[1] - 2): c for (x, y), c in HEART.items()}); return ink(o)
def _hood(m, o):                                    # 3: one half stands out as a hood round what came out of it, o how far
    outer = curve([(1, -11), (8 + o, -12), (13 + o, -17), (11 + o * 2, -25), (7 + o * 2, -29)]); inner = curve([(7 + o * 2, -29), (8 + o, -23), (5, -19), (0, -16)])
    return {(round(x * m), y) for x, y in fill(outer + inner + [(0, -11)])}
@live('wireb', 'husk', 'down')
def _(l, ph, drag):
    if l < 3: o, t = _open(l, ph); return over(ink(glass(_half(o, t, -1), 'b', 'n', 'w', 'k', 'n')), ink(glass(_half(o, t), 'n', 'n', 'w')))
    o = .7 * math.sin(ph); return over(ink(glass(_hood(-1, o), 'b', 'n', 'p', 'k', 'n')), ink(glass(_hood(1, o), 'n', 'n', 'w')))
@live('wireb', 'tree', 'down')
def _(l, ph, drag): return _tree(l, ph, {2: [[(0, -19), (0, -23), (2, -27), (5, -27), (7, -24)]], 3: [[(-1, -19), (-4, -22), (-4, -27)], [(0, -19), (0, -24), (-1, -28)], [(1, -19), (4, -21), (5, -26)]]}[l])
@live('wireb', 'huskfar', 'right')                  # the back leaf, a hood behind the light
def _(l, ph, drag):
    if l > 2: o = .7 * math.sin(ph); return ink(glass(fill(curve([(1, -11), (-6 - o, -12), (-10 - o, -18), (-7 - o * 2, -26), (-3 - o * 2, -29)]) + curve([(-3 - o * 2, -29), (-3 - o, -23), (1, -19), (3, -13)])), 'b', 'n', 'p', 'k', 'n'))
    o, t = _open(l, ph); outer = curve([(-1, -13), (-5 - o, -16), (-6 - o * 4, -21), (-1 - o * 9, -26 - t)]); inner = curve([(-1 - o * 9, -26 - t), (1 - o * 5, -21), (2 - o * 2, -16), (1, -13)]); return ink(glass(fill(outer + inner), 'b', 'n', 'w', 'k', 'n'))
@live('wireb', 'husk', 'right')
def _(l, ph, drag):
    if l > 2: o = .7 * math.sin(ph); return ink(glass(fill(curve([(0, -10), (7, -11), (12 + o, -15), (13 + o * 2, -21)]) + curve([(13 + o * 2, -21), (9 + o, -17), (4, -15), (-1, -14)])), 'n', 'n', 'w'))
    o, t = _open(l, ph); outer = curve([(1, -13), (6 + o, -15), (7 + o * 4, -19), (5 + o * 7, -24 - o * 3)]); inner = curve([(5 + o * 7, -24 - o * 3), (4 + o * 3, -19), (1 + o * 3, -16), (0, -13)]); return ink(glass(fill(outer + inner), 'n', 'n', 'w'))
@live('wireb', 'tree', 'right')
def _(l, ph, drag): return _tree(l, ph, {2: [[(1, -19), (1, -23), (4, -27), (8, -27), (11, -23)]], 3: [[(0, -18), (-3, -21), (-3, -27)], [(1, -19), (1, -24), (2, -28)], [(1, -18), (4, -21), (7, -26)]]}[l], (1, -14))
@live('wireb', 'tail', 'right')
def _(l, ph, drag): return limb(swing([(0, -9), (-1, -4), (-5, -1.5), (-10, -1.5), (-14, -3)], ph, .9, 1), 6.4, 1.8, ph, 4, 'b', far='w', tip='n')
@live('wireb', 'tail', 'down')
def _(l, ph, drag):
    a = .8 * math.sin(ph); end = limb([(4, -5), (9, -5), (13 + a, -3.5), (17 + a * 1.5, -3)], 4, 1.4, ph, 6, 'b', far='w', tip='n'); coil = limb([(8, -4), (4, -1.6), (-2, -1), (-7, -2.4), (-8, -5), (-5, -6.5)], 4.6, 3, ph, 3, 'b', far='w')
    return over(end, limb([(0, -11), (0, -4)], 7, 8, ph, 1, 'n', far='w'), coil)
# wirec, the stoop: shoulders higher than his head, which hangs before his chest. 2: nerves fall off his shoulders as a mane. 3: his arms are two pillars, he stands on his fists
@live('wirec', 'mane', 'right')
def _(l, ph, drag):
    o = {}
    for j, q in enumerate(([(-2, -24), (-9, -22), (-12, -14)], [(-4, -21), (-10, -16), (-9, -7)])): o.update(limb(swing(q, ph - j * .9, 1.6, .5), 3.6, 2, ph, j, 'b', far='w', dim='p', tip='W'))
    return o
@live('wirec', 'mane', 'down')
def _(l, ph, drag):
    o = {}
    for m in (-1, 1):
        for j, q in enumerate(([(5, -24), (13, -24), (16, -17), (14, -9)], [(4, -22), (10, -19), (12, -10)])[l > 2:]): o.update(limb(flat(swing(q, ph - j * .9, 1.4, .5), m), 3.4, 2, ph, j, 'b' if m < 0 else 'n', far='w', dim='p', tip='W'))
    return o
def _pillar(pts, fist, ph, at, near=True):          # 3: his arms are grown to two pillars, he stands on his fists; the light runs down into the ground
    m = stroke(pts, 5.6, 4.2, 6); m |= {(x + fist[0], y + fist[1]) for y, r in enumerate(('.######.', '########', '########', '########', '##.##.##')) for x, c in enumerate(r) if c == '#'}
    px = glass(m, 'b' if near else 'n', 'n', 'w' if near else 'k'); return ink(over(px, {p: c for p, c in pulse(thin(pts), ph, at, 2.4, 'p' if near else 'k').items() if px.get(p) == 'k'}))
@live('wirec', 'reach', 'right')
def _(l, ph, drag): a = .7 * math.sin(ph); return _pillar([(0, -20), (1 + a, -13), (6 + a, -9), (8, -4)], (5, -4), ph, 1)
@live('wirec', 'reachfar', 'right')
def _(l, ph, drag): a = .7 * math.sin(ph - 1); return _pillar([(7, -14), (13 + a, -11), (17 + a, -8), (18, -4)], (15, -5), ph, 3, False)
@live('wirec', 'reach', 'down')
def _(l, ph, drag):
    o = {}
    for m, p in ((1, 1.4), (-1, 0)): a = .7 * math.sin(ph - p); q = _pillar([(7, -21), (13 + a, -18), (15 + a, -11), (13, -4)], (9, -4), ph, 1); o.update({(x * m, y): c for (x, y), c in q.items()} if m > 0 else {(-x, y): {'b': 'b'}.get(c, c) for (x, y), c in q.items()})
    return o
# ---- joined to the kit: only his own kinds go another way
ROUND = 32                                          # frames of his 8 beats
NOW = [1]
_picked, _root, _warp = alien.picked, alien.root, alien.warp
body = sys.modules.get('body'); body = body if hasattr(body, 'Body') else None; _drawn = body._picked if body else _picked
def picked(kind, level, f):
    if kind not in KINDS: return _picked(kind, level, f)
    NOW[0] = level; return _drawn(kind, level, f)
def root(n, px, f, kind):
    if kind not in KINDS: return _root(n, px, f, kind)
    fn = LIVE.get((kind, n, f)) or LIVE.get((kind, n, 'down' if f == 'up' else f))
    if not fn: return (0, max(y for _, y in px))
    rest = fn(NOW[0], 0, 0); return ('wire', fn, NOW[0], min(x for x, _ in px) - min(x for x, _ in rest), min(y for _, y in px) - min(y for _, y in rest))
def warp(px, at, turn=0, far=1.0, wave=0, phase=0, drag=0):
    if at[0] != 'wire': return _warp(px, at, turn, far, wave, phase, drag)
    _, fn, l, dx, dy = at; H = dict(turn=turn, far=far, wave=wave, drag=drag); px = {(x + dx, y + dy): c for (x, y), c in fn(l, phase, H).items()}
    if fn not in OWNWAY and (turn or drag or far != 1): xs = [x for x, _ in px]; px = _warp(px, ((min(xs) + max(xs)) / 2, max(y for _, y in px)), turn, far, 0, phase, drag)
    return px
OWNWAY = [LIVE['wirea', n, f] for n, f in (('lobe', 'right'), ('lobe', 'down'), ('lobe', 'up'), ('lobefore', 'right'))]
alien.picked, alien.root, alien.warp = picked, root, warp
def alive(fn):
    def live(s):
        p = fn(s)
        if s.kind in KINDS: t = s.c.t; p.i = t * 8 // ROUND % 8; p.phase = t * math.tau / ROUND; p.hang = {'all': dict(wave=0), **{k: dict(v) for k, v in p.hang.items()}}
        return p
    return live
scene.Alien.live = alive(scene.Alien.live)
if body: body.Body.live = alive(body.Body.live)
alien.ROLE.update(legfar='legs', legnear='legs', tail='hang', lobe='hang', lobefore='hang', mane='hang', armfar='far', huskfar='hang', husk='hang', tree='hang', sepal='hang', reach='hang', reachfar='hang')
for _k in KINDS:
    for _l in (1, 2, 3): alien.TONES[_k, _l] = dict(arm='nkk', leg='nkk', limb='nkk', tip='W', skin='bnk')
def _hold(s, n, q, k, run): return {}               # wireb, wirec: only looks, no walk of their own
def _hop(s, dx, v=(1, 0)):
    x, y = s.x, s.y
    for i in range(12): t = (i + 1) / 12; s.x, s.y, s.lift = x + dx * t * v[0] * s.f, y + dx * t * v[1], 10 * math.sin(math.pi * t); yield
    s.lift = 0
for _k in KINDS[1:]: scene.GAIT.setdefault(_k, _hold); scene.LEAP.setdefault(_k, _hop)
for _k in KINDS: scene.REST.setdefault(_k, scene.P())
# ---- wirea moving: he hangs from his own head. the bar glides on level and never bobs, the body dangles under it as a puppet from its cross; the light runs down to a leg and that leg is jerked up, hangs, is let fall
P, Key, EASE, Cell = scene.P, scene.Key, scene.EASE, scene.Cell
SH = dict(right=((-2, -17), (3, -16)), down=((-5.5, -17), (5.5, -17)), up=((5.5, -17), (-5.5, -17)))      # shoulders near, far
HIP = dict(right=((-2, -9), (3, -9)), down=((-3, -9), (3, -9)), up=((3, -9), (-3, -9)))
HAND = dict(right=((6, -10), (6, -9)), down=((-6.5, -6), (6.5, -6)), up=((6.5, -6), (-6.5, -6)))             # hands and feet as he stands
FOOT = dict(right=((-2, 0), (3, 0)), down=((-3, 0), (3, 0)), up=((3, 0), (-3, 0)))
BAR = (0, -22); NECK = dict(right=(1, -19), down=(0, -19), up=(0, -19)); POSE = [None]
def bulb(q, at, wide=2.2, dark=0):                  # the light at one place on a way, at 0 to 1; None: none
    if at is None: return {}
    n = len(q) - 1; o = {}
    for i, p in enumerate(q):
        d = abs(i - at * n) / wide
        if d < 1.6: o[p] = 'W' if d < .5 else 'i' if d < 1 else 'p'
    return o
def dimmed(px, k):                                  # his light out: 1 all dark, .5 only a last glow
    if k <= .15: return px
    T = str.maketrans(dict(W='i', i='p', p='w')) if k < .6 else str.maketrans(dict(W='n', i='n', p='k', w='k', y='b')); return {p: c.translate(T) for p, c in px.items()}
def leg_px(hip, knee, foot, side, far=False, at=None, dark=0):      # foot (x, y) y 0 on the grass; in the air its toes hang
    x, y = foot; up = y < -1.3; ankle = (x, y - 2); m = stroke([hip, knee, ankle], 4, 2.8)
    if up: m |= stroke([ankle, (x + (1.2 if side else 0), y + .6)], 2.6, 1.6)
    else: X, Y = round(x), round(min(0, y)); m |= {(X + i, Y - 1) for i in range(-2, 3 if side else 2)} | {(X + i, Y) for i in range(-3 if side else -2, 4 if side else 2)}
    px = ink(glass(m, 'n', 'k' if far else 'n', 'k')); return over(px, {p: c for p, c in dimmed(bulb(thin([hip, knee, ankle]), at), dark).items() if p in m})
def arm_px(sh, el, hand, side, far=False, at=None, dark=0, sharp=0):
    m = stroke([sh, el, hand], 3.4, 2.4); px = ink(glass(m, 'n', 'k' if far else 'n', 'k')); d = math.dist(el, hand) or 1; u, v = (hand[0] - el[0]) / d, (hand[1] - el[1]) / d; o = {}
    for k in (-1, 0, 1):                            # three fingers, bent as claws are
        for i in range(1, (4, 5, 4)[k + 1]): w = k * min(i, 2) * .85; o[math.floor(hand[0] + u * i - v * w + .5), math.floor(hand[1] + v * i + u * w + (.4 if i > 2 and abs(u) > .7 else 0) + .5)] = 'n' if i < 2 or k < 0 and not far else 'k'
    px = over(ink({q: c for q, c in o.items() if c != 'k'}), {q: c for q, c in o.items()}, px); return over(px, {p: c for p, c in dimmed(bulb(thin([sh, el, hand]), at), dark).items() if p in m})
def bent(a, b, u, l, bend):                         # the joint between, both bones longer if they must reach
    s = max(1, math.dist(a, b) / (u + l - .1)); return alien.joint(a, b, u * s, l * s, bend)
_arm0, _legs0, _cell0, _picked1 = alien.arm, alien.legs, alien.cell, alien.picked
def arm(kind, level, f, hand, which, p):
    if kind != 'wirea': return _arm0(kind, level, f, hand, which, p)
    side = f == 'right'; x, y = SH[f][which]; y += round(p.sink); x -= (y + 7) * (p.lean if side else 0); hand = alien.reach((x, y), hand, alien.ARM); el = bent((x, y), hand, 5.7, 8.8 if side else 6.6, p.elbow if side else (1 if (hand[0] - x > 0) != (x < 0) else -1))
    return arm_px((x, y), el, hand, side, which and side, lit(p, 'arm', which)), (math.floor(hand[0] + .5), math.floor(hand[1] + .5))
def lit(p, what, i): w = getattr(p, 'wire', None); return w[what][i] if w else None
def legs(kind, level, f, feet, sink):
    if kind != 'wirea': return _legs0(kind, level, f, feet, sink)
    o = []; side = f == 'right'
    for i, (x, y) in enumerate(feet):
        if f == 'up': i = 1 - i if x > 0 else i
        j = i if f != 'up' else (0 if x > 0 else 1); h = HIP[f][j]; h = (h[0], h[1] + min(3, sink)); a = (x, y - 2); o.append(leg_px(h, bent(h, a, 4.4, 4, -1 if side else (.35 if x > 0 else -.35)), (x, y), side, side and i, lit(POSE[0], 'leg', i)))
    return o[::-1]
def part(px, z, on=None, move='still'): x0, y0 = min(x for x, _ in px), min(y for _, y in px); return dict(x=x0 + alien.CX, y=y0 + alien.FEET, rows=[''.join(px.get((x, y), '.') for x in range(x0, max(x for x, _ in px) + 1)) for y in range(y0, max(y for _, y in px) + 1)], z=z, on=on, move=move, cover=0)
STRINGS = dict(right=(((-6, -21), (-3, -18)), ((1, -19), (1, -19)), ((6, -20), (3, -18))), down=(((-7, -20), (-5, -17)), ((0, -20), (0, -19)), ((7, -20), (5, -17))))      # where his nerves leave the bar and where they hold him
STRINGS['up'] = STRINGS['down']
def strings(pairs, ph=0, loose=0.0, dark=0):        # drawn out between his head and him they are single threads, as the strings of a puppet; the light runs down each
    o = {}
    for j, (a, b) in enumerate(pairs):
        d = math.dist(a, b)
        if d < 2: continue
        ux, uy = -(b[1] - a[1]) / d, (b[0] - a[0]) / d; w = loose * math.sin(ph * 2.5 + j * 2.1); q = thin([a, (a[0] + (b[0] - a[0]) * .33 + ux * w, a[1] + (b[1] - a[1]) * .33 + uy * w), (a[0] + (b[0] - a[0]) * .67 - ux * w * .7, a[1] + (b[1] - a[1]) * .67 - uy * w * .7), b])
        o = over(o, {p: 'k' for p in ink({p: 'W' for p in q}) if p not in o}, dimmed({p: 'W' if (i - int(ph * 6) + j * 3) % 9 < 3 else 'i' if j != 1 else 'e' for i, p in enumerate(q)}, dark))
    return o
def barshift(p, f): return (round(15 * p.lean) if f == 'right' else 0) + round(p.head[0]), round(p.sink) + round(p.head[1])      # the bar never shears: where it is off its place at rest
def unlean(px, p, dy): return {(x - round(-(y + dy + 7) * p.lean) + round(15 * p.lean), y): c for (x, y), c in px.items()}
_rowcache = {}
def lay(q): return {(q['x'] + x - alien.CX, q['y'] + y - alien.FEET): c for y, r in enumerate(q['rows']) for x, c in enumerate(r) if c != '.'}
def merged(kind, level, f):                         # his drawn parts, both legs as one so that the kit can pose them
    if (kind, level, f) not in _rowcache:
        P0, B, L = _picked1(kind, level, f); P0 = {n: dict(q) for n, q in P0.items()}; a = {}
        for n in ('legfar', 'legnear'):
            if n in P0: a.update(lay(P0.pop(n)))
        P0['legs'] = part(a, 0); _rowcache[kind, level, f] = P0, B, L
    return _rowcache[kind, level, f]
def picked(kind, level, f):
    if kind != 'wirea': return _picked1(kind, level, f)
    NOW[0] = level; P0, B, L = merged(kind, level, f); p = POSE[0]; w = p and getattr(p, 'wire', None)
    if not p: return P0, B, L
    P0 = dict(P0); side = f == 'right'; dx, dy = barshift(p, f); sw = w['sway'] if w else 0
    if w and w['go']: B = {**B, 'still': [(0, 0)] * 8}; P0 = {n: {**q, 'move': 'still'} for n, q in P0.items()}      # on the way the bar stays on its line
    if side and abs(p.lean) > .01 and not p.tilt: P0['head'] = part(unlean(lay(P0['head']), p, round(p.sink) + round(p.head[1])), P0['head']['z'], 'body', 'nod')
    if abs(sw) > .4: P0['body'] = part({(x + round(sw * max(0, (y + 20) / 10)), y): c for (x, y), c in lay(P0['body']).items()}, P0['body']['z'], None, 'breath')
    sx, sy = dx - (round(12 * p.lean) if side else 0), dy - round(p.sink)      # how far the bar has gone from his neck
    if math.hypot(sx, sy) > 2.4: P0['neck'] = part(strings([((a[0] + sx, a[1] + sy), (b[0], b[1] + 1)) for a, b in STRINGS[f]], p.phase), P0['body']['z'] - .5 if f == 'down' else P0['head']['z'] - .5, 'body')
    if w:
        for i, n in enumerate(('arm',) if side else ('armL', 'armR')):
            j = i if f != 'up' else 1 - i; hx, hy = w['hand'][j]; sx = sw * .3 if not side else 0
            if math.hypot(hx, hy) > .9 or w['arm'][j] is not None: s_ = SH[f][j]; h = (HAND[f][j][0] + hx, HAND[f][j][1] + hy); h = alien.reach(s_, h, 14.5); el = bent(s_, h, 5.7, 8.8 if side else 6.6, 1 if side else (1 if s_[0] < 0 else -1)); P0[n] = part(arm_px(s_, el, h, side, False, w['arm'][j]), P0[n]['z'], 'body')
    return P0, B, L
def cell(kind, level, f, p, *a, **k):
    if kind != 'wirea': return _cell0(kind, level, f, p, *a, **k)
    POSE[0] = p
    try: return _cell0(kind, level, f, p, *a, **k)
    finally: POSE[0] = None
_warp1 = alien.warp
def warp(px, at, *a, **k):
    o = _warp1(px, at, *a, **k); p = POSE[0]
    return unlean(o, p, round(p.head[1])) if p and at[0] == 'wire' and abs(p.lean) > .01 and not p.tilt else o
alien.arm, alien.legs, alien.picked, alien.cell, alien.warp = arm, legs, picked, cell, warp
alien.ROLE['neck'] = 'trunk'
class Wire:                                         # what of him moves by itself: hands on springs, the sway of the trunk, where the light is
    def __init__(s): s.hand = [[0, 0, 0, 0], [0, 0, 0, 0]]; s.aim = None; s.sway = s.swayv = 0.0; s.swayto = None; s.beat = 0.0; s.rate = 0.0; s.leg = [None, None]; s.arm = [None, None]; s.lamp = None; s.keep = 0
    def tick(s, me):
        side = me.side_ == 'right'; aim = s.aim or ((0, 0), (0, 0)); k = .3 if s.aim else .22
        for h, (x, y) in zip(s.hand, aim):
            h[2] = (h[2] + (x - h[0]) * k) * .66; h[3] = (h[3] + (y - h[1]) * k) * .66; h[0] += h[2]; h[1] += h[3]
            if not s.aim and math.hypot(h[0], h[1]) < .8 and math.hypot(h[2], h[3]) < .5: h[:] = [0, 0, 0, 0]
        s.swayv = (s.swayv + ((s.swayto or 0) - s.sway) * .3) * .7; s.sway += s.swayv
        if s.swayto is None and abs(s.sway) < .4 and abs(s.swayv) < .2: s.sway = s.swayv = 0
        if s.rate: s.beat += s.rate
        elif s.beat % 8: s.beat = min(math.ceil(s.beat / 8) * 8, s.beat + .6)      # back to the calm beat
        s.aim = s.swayto = None; s.rate = 0; s.keep -= 1
        if s.keep < 0: s.leg = [None, None]; s.arm = [None, None]
    def shown(s): return dict(hand=[tuple(h[:2]) for h in s.hand], sway=s.sway, leg=tuple(s.leg), arm=tuple(s.arm), go=s.keep >= 0)
def wire(s):
    if 'w_' not in s.__dict__: s.w_ = Wire(); s.doll = None
    return s.w_
_tick0 = scene.Alien.tick
def tick(s): _tick0(s); s.kind == 'wirea' and wire(s).tick(s)
scene.Alien.tick = tick
def aware(fn):
    def live(s):
        p = fn(s)
        if s.kind == 'wirea': w = wire(s); t = s.c.t / 4 + w.beat; p.i = int(t) % 8; p.phase = t * math.tau / 8; p.wire = w.shown()
        return p
    return live
scene.Alien.live = aware(scene.Alien.live)
if body: body.Body.live = aware(body.Body.live)
# ---- the walk and the run
def step(u, a, b, on, high, hang=1.0):              # one foot over a turn of its step: dragged back, jerked up, hangs, falls. (ahead, up), and where the light is on its way down the leg
    u %= 1
    if u < on: return lerp(a, b, u / on), 0, None
    t = (u - on) / (1 - on)
    if t < .3: e = EASE['snap'](t / .3); return lerp(b, b + (a - b) * .45, e), -high * e, t / .3
    if t < .72: e = (t - .3) / .42; return lerp(b + (a - b) * .45, a + hang, EASE['both'](e)), -high + .8 * math.sin(e * math.pi * 2), None if e > .5 else 1
    e = (t - .72) / .28; return lerp(a + hang, a, e), -high * (1 - e * e), None
def _side(s, n, q, k, run):
    w = wire(s); w.keep = 2; long = 46 if run else 25; u = q / long; W = math.tau * u; K = (3, -8, .3, 5) if run else (5.5, -5.5, .5, 6.5); A, B = step(u, *K), step(u + .5, *K); w.leg = [A[2], B[2]]; w.rate = 8 / (long / (2.7 if run else 1.4)) * 2 - .25
    back = -4.5 if run else 0; lean = ((.42 if run else .1) + (.05 if run else .12) * math.sin(W * 2 + 1)) * k; sink = (-.6 if run else .3) * k + (.7 if run else 1) * math.sin(W * 2 + 2.4) * k; ahead = (12 if run else 4) * k; up = (-1 if run else -3) * k
    w.aim = ((-15 + 1.5 * math.sin(W * 2), 0 + 2 * math.sin(W * 2 + 1)), (0, 0)) if run else ((-7.5 + 4 * math.sin(W), 7.6 - .8 * abs(math.sin(W))), (0, 0)); w.aim = tuple((x * k, y * k) for x, y in w.aim)
    f = lambda a, d: (d + (a[0] + back) * k, a[1] * k); return dict(sink=sink, lean=lean, head=(ahead - round(15 * lean), up - round(sink)), feet=(f(A, -1.5), f(B, 2)), hang=dict(lobe=dict(wave=1.5 + run, turn=(14 if run else 4) * k), lobefore=dict(wave=1.2, drag=(-9 if run else -2) * k, turn=(30 if run else 0) * k)))
def _front(s, n, q, k, run):
    w = wire(s); w.keep = 2; long = 46 if run else 25; u = q / long; W = math.tau * u; g = 1 if s.dir == 'down' else -1; K = (2.4, -3.2, .3, 5) if run else (2, -2, .5, 6); A, B = step(u, *K), step(u + .5, *K); w.rate = 8 / (long / (2.7 if run else 1.4)) * 2 - .25
    y = lambda a: min(1.5, (a[0] + (-1 if run else 0)) * g) * k + a[1] * k; sink = (.2 + (.7 if run else 1) * math.sin(W * 2 + 2.4)) * k; w.swayto = (1.8 if run else 2.6) * math.sin(W + .6) * k; w.leg = [A[2], B[2]]
    o = (3.5 if run else 1.2) * k; up = (-5.5 if g > 0 else -1) * k if run else .6 * k; m = 2.4 * math.sin(W) * k; L, R = (-o + m, up - 1.6 * math.sin(W * 2) * k), (o + m, up + 1.6 * math.sin(W * 2) * k); w.aim = (L, R) if g > 0 else (R, L); feet = ((-3 + w.sway * .7, y(A)), (3 + w.sway * .7, y(B)))
    return dict(sink=sink, head=(0, ((2 if g > 0 else -6) if run else -3) * k - round(sink)), feet=feet, hang=dict(lobe=dict(wave=1.4 + run, turn=(-10 * g if run else 0) * k, far=1 - .1 * run * k)))
scene.GAIT['wirea'] = lambda s, *a: (_side if s.side_ == 'right' else _front)(s, *a)
# ---- the doll: when nothing holds him he is a head, a nerve and a body hung on it, and falls, swings and trails by its own weight
class Doll:
    """points (across the view, down the view, high) from where he stood; the bar is led by the script, the rest hangs on it. rope: how long the nerve may be; dark: head, trunk, limbs, 1 no light"""
    def __init__(s, me):
        s.me = me; s.f = me.side_; s.x0, s.y0, s.face = me.x, me.y, me.f; s.g = dict(right=(1, 0), down=(0, 1), up=(0, -1))[s.f]; s.rope = 3.0; s.dark = [0, 0, 0]; s.tilt = 0; s.lobe = dict(turn=0); s.wild = 0; s.view = s.f; s.trunk = s.f; s.bulb = None; s.pull = 1.0; s.soft = 1.0; s.hang = 0.0
        s.Q = {n: [*v] for n, v in s.rest().items()}; s.old = {n: [*v] for n, v in s.Q.items()}; s.bar = list(s.Q['bar']); s.mix = 0
    def flat(s, x, y): return (x, 0, -y)            # a px of his front as a point of the space he stands in
    def rest(s, dx=0, dz=0):
        f = s.f; o = dict(bar=s.flat(*BAR), neck=s.flat(*NECK[f]), hip=s.flat(0, -9)); side = f == 'right'
        for i in (0, 1):
            sh, h, hp, ft = SH[f][i], HAND[f][i], HIP[f][i], FOOT[f][i]; o[f'el{i}'] = s.flat(*bent(sh, h, 5.7, 8.8 if side else 6.6, 1 if side else (1 if sh[0] < 0 else -1))); o[f'hand{i}'] = s.flat(*h); a = (ft[0], ft[1] - 2); o[f'knee{i}'] = s.flat(*bent(hp, a, 4.4, 4, -1 if side else (.35 if ft[0] > 0 else -.35))); o[f'foot{i}'] = s.flat(*ft)
        return {n: (x + dx, z + dz, h) for n, (x, z, h) in o.items()}
    def frame(s):                                   # neck, hip, the way down his trunk and across it, all in the view's plane
        a, b = s.Q['neck'], s.Q['hip']; return a, b
    def side_at(s, up, i, pts):                     # a shoulder or a hip: beside the spine, turned with it
        a, b = (s.pr(s.Q['neck']), s.pr(s.Q['hip'])); u, v = SPINE(s.trunk, *pts[s.f][i]); return onspine(s.trunk, a, b, u, v)
    def pr(s, q): return q[0], q[1] - q[2]
    def step(s, bar, n=3):
        """a frame: the bar goes to bar, all that hangs follows"""
        a = s.bar; Q, O = s.Q, s.old; L = dict(neck_hip=10.0)
        for j in range(n):
            t = (j + 1) / n; Q['bar'] = [lerp(a[i], bar[i], t) for i in range(3)]
            for m, q in Q.items():
                if m == 'bar': continue
                o = O[m]; v = [(q[i] - o[i]) * (s.air if q[2] > .3 else .6) for i in range(3)]; O[m] = list(q); q[0] += v[0]; q[1] += v[1]; q[2] += v[2] - s.weight / n / n
            for _ in range(8):
                s.tie('bar', 'neck', s.rope, 0, slack=True); s.tie('neck', 'hip', 10, .45)
                for i in (0, 1):
                    for up, mid, end, off, u, l in (('neck', 'el', 'hand', SH, 5.7, 8.8 if s.f == 'right' else 6.6), ('hip', 'knee', 'foot', HIP, 4.4, 6)):
                        base = off[s.f][i]; c = NECK[s.f] if up == 'neck' else (0, -9); r = [Q[up][0] + (base[0] - c[0]), Q[up][1], Q[up][2] - (base[1] - c[1])]; s.hold(r, Q[f'{mid}{i}'], u); s.tie(f'{mid}{i}', f'{end}{i}', l, .5)
                for m, q in Q.items():
                    low = dict(hip=2.5, neck=2.5, bar=0).get(m, 0); q[2] = max(low, min(q[2], Q['bar'][2] + s.above))
        s.bar = list(bar)
    def tie(s, m, k, d, share=.5, slack=False):     # share: how much of it the first gives way
        a, b = s.Q[m], s.Q[k]; e = math.dist(a, b) or .01
        if slack and e <= d: return
        g = (e - d) / e
        for i in range(3): D = (b[i] - a[i]) * g; a[i] += D * share; b[i] -= D * (1 - share)
    def hold(s, a, b, d):
        e = math.dist(a, b) or .01; g = (e - d) / e
        for i in range(3): b[i] -= (b[i] - a[i]) * g
    def kick(s, x, z, h, *names):
        for n in names or [n for n in s.Q if n != 'bar']: s.old[n] = [s.old[n][0] - x, s.old[n][1] - z, s.old[n][2] - h]
    def calm(s, t, at):                             # t of the way back to how he stands, his feet at (across, down)
        R = s.rest(*at)
        for n, q in s.Q.items(): s.Q[n] = [lerp(a, b, t) for a, b in zip(s.start[n], R[n])]
        s.bar = list(s.Q['bar'])
    def grip(s): s.start = {n: list(q) for n, q in s.Q.items()}
    def go(s, me, x, z): me.x, me.y = s.x0 + s.face * x, s.y0 + z; s.at = (x, z)
    at = (0, 0)
    def px(s):
        me, l, f = s.me, s.me.level, s.view; O = s.at; pr = lambda q: (q[0] - O[0], q[1] - O[1] - q[2]); ph = (me.c.t / 4 + wire(me).beat) * math.tau / 8; i8 = int(ph / math.tau * 8) % 8; side = s.f == 'right'; Q = s.Q; P0, B, L = merged('wirea', l, f); T0 = merged('wirea', l, s.trunk)[0]; letter = lambda q: {p: L[c][i8] if c in L else c for p, c in lay(q).items()}
        N, H, Bp = pr(Q['neck']), pr(Q['hip']), pr(Q['bar']); out = {}; g = s.hang; w = 1.6 * math.sin(me.c.t * .55) * g; D = s.dark; jx = s.wild * math.sin(me.c.t * 2.4)
        if g: N, H = tuple(lerp(a, b, g) for a, b in zip(N, (Bp[0], Bp[1] + 3))), tuple(lerp(a, b, g) for a, b in zip(H, (Bp[0] + w, Bp[1] + 13)))
        sp = lambda f_, x, y: onspine(s.trunk, N, H, *SPINE(f_, x, y)); limb = {}
        for i in (0, 1):
            sh, hp = sp(s.f, *SH[s.f][i]), sp(s.f, *HIP[s.f][i]); lt = s.bulb
            kn, ft, el, hd_ = (pr(Q[f'{n}{i}']) for n in ('knee', 'foot', 'el', 'hand'))
            if s.f == 'down' and not g and H[1] < Bp[1] + 8: k = max(0, min(1, (Bp[1] + 8 - H[1]) / 6)); kn, ft, hd_ = ((q[0], lerp(q[1], max(q[1], H[1] + d), k)) for q, d in ((kn, 3), (ft, 6), (hd_, 4)))      # he comes at us head first: what trails is behind him, never over his head
            if g: m = -1 if i == 0 else 1; kn, ft, hd_, el = (tuple(lerp(a, b, g) for a, b in zip(q, p)) for q, p in ((kn, (H[0] + 3.4 * m, H[1] + 4)), (ft, (H[0] + (4.4 + .5 * i) * m - w, H[1] + 6.5 + 1.5 * i)), (hd_, (N[0] + (8 - 1.5 * i) * m - w, N[1] + 11 - 2 * i)), (el, (N[0] + (7.4 - i) * m, N[1] + 6))))
            limb['leg', i] = leg_px(hp, kn, ft, side, side and i, lt['leg'][i] if lt else None, D[2])
            limb['arm', i] = arm_px(sh, el, hd_, side, side and i, lt['arm'][i] if lt else None, D[2])
        trunk = dimmed(laidtrunk(letter(T0['body']), s.trunk, N, H), D[1])
        hd = {p: c for p, c in dimmed(letter(P0['head']), D[0]).items()}; hd = turned(hd, s.tilt); sx, sy = math.floor(Bp[0] - BAR[0] + jx + .5), math.floor(Bp[1] - BAR[1] + .5); hd = {(x + sx, y + sy): c for (x, y), c in hd.items()}
        lobes = {}
        for n in ('lobe', 'lobefore'):
            if n in P0: lobes[n] = {(x + sx, y + sy): c for (x, y), c in turned(dimmed(LIVE['wirea', n, f](l, ph, {**s.lobe, 'wave': 1.5}), D[0]), s.tilt).items()}
        slack = math.dist(Q['bar'], Q['neck']); cord = strings([((lambda t: (t[0] + sx, t[1] + sy))(turnedpt(p, s.tilt)), sp(s.f, *q)) for p, q in STRINGS[f]], ph, min(3, max(0, s.rope - slack) * .5 + slack * .06), max(0, D[0] - .3)) if slack > 4.5 else {}
        order = [limb['leg', 1], limb['arm', 1] if not side or s.far else {}, limb['leg', 0], trunk, limb['arm', 0], cord, lobes.get('lobe', {}), hd, lobes.get('lobefore', {})] if f == 'right' else [lobes.get('lobe', {}), limb['leg', 0], limb['leg', 1], limb['arm', 0], limb['arm', 1], trunk, cord, hd] if f == 'down' else [hd, limb['leg', 0], limb['leg', 1], limb['arm', 0], limb['arm', 1], cord, trunk, lobes.get('lobe', {})] if s.g[1] < 0 and Q['hip'][1] > Q['bar'][1] + 4 else [limb['leg', 0], limb['leg', 1], limb['arm', 0], limb['arm', 1], trunk, cord, hd, lobes.get('lobe', {})]
        for q in order: out.update(q)
        s.barpx = (sx, sy); return {(x, y): c for (x, y), c in ink(out).items() if y <= 3 + max(0, Q['bar'][1] - O[1])}
    far = False; weight = 1.3; above = 1; air = .93
def turned(px, a):
    if abs(a) < 3: return px
    xs = [x for x, _ in px]; ys = [y for _, y in px]
    if not px: return px
    u, v = math.cos(math.radians(a)), math.sin(math.radians(a)); R = 34; out = {}; cx, cy = BAR
    for X in range(-R, R + 1):
        for Y in range(-R, R + 1):
            c = px.get((math.floor(X * u + Y * v + cx + .5), math.floor(-X * v + Y * u + cy + .5)))
            if c: out[X + cx, Y + cy] = c
    return out
def turnedpt(p, a): u, v = math.cos(math.radians(a)), math.sin(math.radians(a)); x, y = p[0] - BAR[0], p[1] - BAR[1]; return x * u - y * v + BAR[0], x * v + y * u + BAR[1]
def SPINE(f, x, y): n = NECK[f]; return (y - n[1]) / 10, x - lerp(n[0], 0, (y - n[1]) / 10)      # how far down his trunk (0 neck, 1 hip), px beside it
def onspine(f, N, H, u, v):
    d = math.dist(N, H) or 1; ax, ay = (H[0] - N[0]) / d, (H[1] - N[1]) / d; return N[0] + (H[0] - N[0]) * u + ay * v, N[1] + (H[1] - N[1]) * u - ax * v
def laidtrunk(px, f, N, H):                          # his drawn trunk along the way from neck to hip, wherever that goes; short when it points at the eye, never less than half
    d = math.dist(N, H) or .01; ax, ay = ((H[0] - N[0]) / d, (H[1] - N[1]) / d) if d > 1 else (0, 1); e = max(d, 5.5); out = {}; mx, my = (N[0] + H[0]) / 2, (N[1] + H[1]) / 2; R = 14
    A = (mx - ax * e / 2, my - ay * e / 2)
    for X in range(math.floor(mx) - R, math.floor(mx) + R + 1):
        for Y in range(math.floor(my) - R, math.floor(my) + R + 1):
            dx, dy = X - A[0], Y - A[1]; u = (dx * ax + dy * ay) / e; v = dx * ay - dy * ax; y = NECK[f][1] + u * 10; c = px.get((math.floor(v + lerp(NECK[f][0], 0, u) + .5), math.floor(y + .5)))
            if c: out[X, Y] = c
    return ink(out)
_cell1 = scene.Alien.cell
def drawn(s):
    if s.kind != 'wirea' or not wire(s) or not s.doll: return _cell1(s)
    px = {**scene._all(s.under, s), **s.doll.px(), **scene._all(s.over, s)}
    if s.tint: px = {q: s.tint.get(c, c) for q, c in px.items()}
    q = Cell(px, True); return q.flip() if s.f < 0 else q
scene.Alien.cell = drawn
if body:
    _bcell = body.Body.cell
    body.Body.cell = lambda s: drawn(s) if s.kind == 'wirea' and wire(s) and s.doll else _bcell(s)
def sparks(s, x, z, up, n=5, way=180, power=1.6):   # what jumps off him into the grass, to both sides, never before his legs
    for w in (0, 180): s.c.burst('Wip', x + (7 if w == 0 else -7), z, up, max(1, n // 2), power, w, 50, lift=1, shape='flake', rest=10, life=13, streak=0, glow=True)
def _thrown(s, d, v=(1, 0)):                        # the bar shoots out ahead, the nerve runs out behind it, then the nerve pulls the body after
    s.calm = False; w = wire(s); D = s.doll = Doll(s); g = D.g; w.keep = 40; w.beat = w.beat; N = 11
    for i in range(4):                              # all light goes up into the head, the body hangs, the bar draws back
        t = EASE['out']((i + 1) / 4); D.dark = [0, .2 + .38 * t, .2 + .38 * t]; D.rope = 3.2; D.step((-3.5 * t * g[0], -2 * t * g[1], 22 - 2.5 * t)); D.lobe = dict(turn=-8 * t, drag=2 * t); w.rate = .5; yield
    body and body.turf_(s, 2); sparks(s, s.x, s.y, 4, 4 + s.level); 
    if g[1]: D.trunk = 'up'
    ROPE = (15, 27, 32, 31, 26, 20, 14.5, 10, 6.5, 4, 3)
    for i in range(N):
        t = (i + 1) / N; k = 1 - (1 - min(1, (i + 1) / 8)) ** 2.0; a = d * k; b = 22 + 2.5 * math.sin(math.pi * min(1, t * 1.1)); D.rope = ROPE[i]; D.air = .95 if i < 5 else .74; D.step((a * g[0] - 3.5 * g[0] * (1 - k), a * g[1], b)); D.dark = [0, max(0, .58 - i * .07), max(0, .58 - i * .06)]
        D.hang = (0, 0, 0, 0, .7, .9, 1, 1, 1, 1, 1)[i] if g[1] > 0 else 0; D.lobe = dict(turn=(22 if g[0] else 10) * (1 - t), drag=-7 * (1 - t), far=1.08) if g[1] <= 0 else dict(turn=30 * math.sin(math.pi * min(1, t * 1.05)), drag=0, far=.92); D.tilt = 0; w.rate = .8; m = D.Q['hip']; D.go(s, lerp(m[0], D.bar[0], .35) if g[0] else 0, lerp(m[1], D.bar[1], .35) if g[1] else 0); s.shade = 8 - 2.5 * math.sin(math.pi * t); yield
    D.trunk = D.f; s.shade = 9; D.go(s, d * g[0], d * g[1]); body and body.turf_(s, 1); sparks(s, s.x, s.y, 2, 3 + s.level, 270); D.dark = [0, 0, 0]
    for i in range(3): D.rope = 3; D.step((d * g[0], d * g[1], 22)); w.rate = .5; D.lobe = dict(turn=-6 * (1 - i / 3), drag=3 * (1 - i / 3)); yield
    D.grip(); held = D.hang
    for i in range(6): t = (i + 1) / 6; D.hang = held * (1 - EASE['both'](t)); D.calm(EASE['both'](t), (d * g[0], d * g[1])); D.lobe = dict(turn=0); D.bulb = dict(leg=(t, t), arm=(t, t)) if i < 5 else None; w.rate = .4; yield
    s.doll = None; s.p = s.rest; s.calm = True
scene.LEAP['wirea'] = _thrown
# ---- a blow cuts the light: the strings go slack, he hangs or lies as a dropped puppet; the eyes come back first, then the bar draws him up and the light runs down into him again
def _cut(s, way=-1, n=10, deep=1.0, far=7):
    s.flash = 2; s.calm = False; w = wire(s); D = s.doll = Doll(s); g = D.g; w.keep = n; c = 3 if n < 14 else 6; b = max(2, round((n - c) * .45)); a = n - b - c; D.weight = 1.5; D.air = .86; D.above = 2; D.kick(way * g[0] * 3.2, way * g[1] * 2, 0); low = 22 - 7 * deep
    for i in range(n - c):
        t = min(1, (i + 1) / (n - c)); push = way * far * (1 - (1 - t) ** 2.4); q = (i + 1) / a; jolt = way * 3 * math.sin(min(1, q) * math.pi)
        if i < a: h = lerp(22, low, EASE['both'](min(1, q * 1.3))); D.tilt = way * 13 * math.sin(min(1, q * 1.2) * math.pi * .8) * (g[0] != 0); D.dark = [(0, 1, .5, 1)[i] if i < 4 else 1 if i < a - 2 else .5, 1, 1]
        else: r = (i - a + 1) / b; h = lerp(low, 23, EASE['snap'](min(1, r * 2)) * .55 + .45 * EASE['snap'](max(0, r * 2 - 1))); D.tilt *= .5; D.dark = [0, 1 - r, 1 - r * .7]; w.rate = .5
        D.rope = 3 + 3 * deep * math.sin(math.pi * t); D.lobe = dict(turn=-way * 10 * (1 - t), drag=-way * 6 * math.cos(t * 5) * (1 - t)); D.step((g[0] * (push + jolt), g[1] * (push + jolt), h)); D.go(s, g[0] * push, g[1] * push); yield
    D.grip(); D.tilt = 0
    for i in range(c - 1): t = (i + 1) / c; D.dark = [0, 0, 0]; D.calm(EASE['both'](t), (g[0] * way * far, g[1] * way * far)); D.lobe = dict(turn=0); D.bulb = dict(leg=(t, t), arm=(t, t)); w.rate = .4; yield
    D.go(s, g[0] * way * far, g[1] * way * far); s.doll = None; s.p = s.rest; s.calm = True; yield
_struck0 = scene.Alien.struck
def struck(s, way=-1, n=10):
    if s.kind != 'wirea': yield from _struck0(s, way, n)
    else: yield from _cut(s, way, max(8, n))
scene.Alien.struck = struck
def take(s, way=-1): sparks(s, s.x, s.y, 14, 8); yield from _cut(s, way, 26, 1.35, 9)
def hurl(s, way=-1):
    s.calm = False; w = wire(s); w.keep = 90; sparks(s, s.x, s.y, 15, 12); D = s.doll = Doll(s); g = D.g; D.above = 40; D.weight = .55; D.air = .97; D.rope = 5; D.kick(way * 5.5 * g[0], way * 5 * g[1], 2, 'neck', 'hip'); D.kick(way * 3 * g[0], way * 3 * g[1], 1); far = 46 * way if g[0] else 30 * way; N = 17; D.far = True
    for i in range(N):                              # the blow takes the body, the head is dragged after it
        t = (i + 1) / N; a = far * (1 - (1 - t) ** 1.8); D.rope = lerp(5, 11, min(1, t * 2)) if t < .6 else lerp(11, 6, (t - .6) / .4); D.dark = [(0, 1, 0, .5, 1)[min(4, i)], min(1, i * .3), min(1, i * .3)]; D.tilt = way * lerp(0, 38, EASE['out'](t)) * (g[0] != 0) if t < .8 else D.tilt * .6; D.lobe = dict(turn=-way * 30 * (1 - t), drag=-way * 8 * (1 - t))
        D.weight = .55 if t < .5 else 1.6; D.step((a * g[0], a * g[1], lerp(22, 4, t ** 1.4) + 13 * math.sin(math.pi * t ** .8))); m = D.Q['hip']; D.go(s, lerp(m[0], D.bar[0], .5) if g[0] else 0, lerp(m[1], D.bar[1], .5) if g[1] else 0); s.shade = 9 - 3 * math.sin(math.pi * t); yield
    s.shade = 10; body and body.aside(s, 'turf', 6, 1.2, 12); sparks(s, s.x, s.y, 2, 6); D.air = .6; D.above = 3; D.tilt = 0; e = (far * g[0], far * g[1])
    for i in range(20):                             # he lies; one flicker, one more, then his eyes stand open
        D.dark = [0 if i in (9, 10, 14) or i > 16 else .5 if i in (11, 15, 16) else 1, 1, 1]; D.rope = 6; D.lobe = dict(turn=0, far=1, drag=0); D.step((e[0], e[1], 4)); x, z = D.at; D.go(s, lerp(x, e[0], .2), lerp(z, e[1], .2)); yield
    for i in range(20):                             # the head goes up alone, its strings run out, then they are drawn in and the body comes up on them, limp
        t = (i + 1) / 20; u = EASE['both'](min(1, t / .5)); D.air = .84; D.weight = 1.2; D.rope = lerp(6, 21, u) if t < .5 else lerp(21, 3, EASE['both']((t - .5) / .5)); D.dark = [0, 1 if t < .6 else 1.6 - t, 1]; w.rate = .5
        D.step((e[0], e[1], lerp(4, 27, u) if t < .55 else lerp(27, 23, (t - .55) / .45))); D.lobe = dict(turn=0, drag=2 * math.sin(i * .7)); D.go(s, *e); s.shade = 9; yield
    for i in range(4): D.rope = 3; D.dark = [0, .5 - i * .15, .9 - i * .2]; D.step((e[0], e[1], 22)); D.lobe = {}; yield
    D.grip()
    for i in range(7): t = (i + 1) / 7; D.dark = [0, 0, 0]; D.calm(EASE['both'](t), e); D.bulb = dict(leg=(t, t), arm=(t, t)) if i < 6 else None; w.rate = .5; yield
    s.doll = None; s.p = s.rest; s.calm = True
if body: body.TAKE['wirea'], body.HURL['wirea'] = take, hurl
# ---- where the cord leaves him
CORD = {'right': dict(ahead=(8, -22), behind=(-9, -22)), 'down': dict(ahead=(0, -20), left=(-9, -22), right=(9, -22)), 'up': dict(ahead=(0, -26), left=(-9, -22), right=(9, -22))}      # px of his own frame at rest, on the ink of the bar: an eye, or the place where both lights meet
CORD['up']['behind'] = (0, -20); CORD['down']['behind'] = (0, -26)
FEELER = {('right', 'ahead'): ('lobefore', 0, 1), ('right', 'behind'): ('lobe', 0, 1), ('down', 'left'): ('lobe', 0, -1), ('down', 'right'): ('lobe', 0, 1), ('up', 'left'): ('lobe', 0, -1), ('up', 'right'): ('lobe', 0, 1)}
def cord(me, end='ahead', tip=False):               # px of his own frame (facing right) of that place as he is drawn now; tip: the end of the feeler that grows there, if he has one at this level
    f = me.side_; x, y = CORD[f][end]; n = FEELER.get((f, end)); p = me.live(); bx, by = me.doll.barpx if wire(me) and me.doll and hasattr(me.doll, 'barpx') else barshift(p, f)
    if not me.doll: by += 0 if wire(me).keep >= 0 else sum(alien.shifted(*merged('wirea', me.level, f)[:2], 'head', p.i)[1:])
    if tip and n and (me.level, f) in LOBES and n[0] in LOBES[me.level, f]:
        q, a = LOBES[me.level, f][n[0]][n[1]]; H = p.hang.get(n[0], p.hang.get('all', {})); H = {**H, 'drag': H.get('drag', 0) * (1 if f == 'right' else -1)}; q = swing(bentway(q, H, p.phase - a), p.phase - a - (.7 if f != 'right' and n[2] > 0 else 0), 1.8, 1.6); x, y = q[-1][0] * n[2], q[-1][1]
    return round(x + bx), round(y + by)

_go0 = scene.Alien.go
def _bows(s): return lambda x, y, *a, **k: s.c.burst('turf', x, y, 0, 2, .6, 180 if s.f > 0 else 0, 60, lift=.8, shape='leaf', rest=10, glow=False)
def go(s, *a, **k):
    g = _go0(s, *a, **k)
    while s.kind == 'wirea':
        s.c.dust = _bows(s)
        try: q = next(g)
        except StopIteration: return
        finally: s.c.__dict__.pop('dust', None)
        yield q
    yield from g
scene.Alien.go = go
