# body_wire.py: the alien who holds the Nerve (wirea the harp, wireb the seed, wirec the stoop): smoked glass, a rim of light, his nerves lit inside.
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
# 2: the ends of the bar grow and hang as two lobes. 3: they spread to a sail behind him, his nerves standing in it
def _lobes(ways, ph, m=1, w=4.8):                          # thick feelers off the ends of the bar, a light in each tip
    o = {}
    for j, (q, a) in enumerate(ways): o.update(limb(flat(swing(q, ph - a, 1.8, 1.6), m), w, 1.6, ph, 2 + j, 'b' if m > 0 else 'n', far='w', tip='W'))
    return o
@live('wirea', 'lobe', 'right')
def _(l, ph, drag):
    if l < 3: return _lobes([([(-4, -23), (-10, -23), (-14, -18), (-14, -11), (-17, -6)], 0)], ph)
    return _lobes([([(-4, -24), (-11, -28), (-16, -25), (-18, -19), (-21, -16)], 0), ([(-4, -22), (-9, -20), (-12, -14), (-11, -9), (-13, -5)], 1.3)], ph, 1, 4)
@live('wirea', 'lobefore', 'right')
def _(l, ph, drag): return _lobes([([(4, -24), (10, -27), (14, -23), (15, -17), (13, -12)], 2.2)], ph, 1, 3.6)
@live('wirea', 'lobe', 'down')
def _(l, ph, drag):
    W = [([(6, -23), (12, -23), (15, -17), (14, -10), (11, -5)], 0)] if l < 3 else [([(6, -24), (10, -28), (15, -26), (17, -20), (16, -14)], 0), ([(6, -22), (10, -19), (12, -14), (11, -8), (8, -5)], 1.3)]
    return over(_lobes(W, ph - .7, 1, 4.8 if l < 3 else 3.1), _lobes(W, ph, -1, 4.8 if l < 3 else 3.1))
# wireb, the seed: a shut shell for a head with a seam of light. 2: it parts and the nerve feels out. 3: it stands open as two horns, the nerve a tree in it, its outer leaves a mantle
def _half(o, t, m=1):                               # one half of the shell from the front, o how far open, t px taller
    outer = curve([(1, -13), (5 + o * 1.5, -16), (5 + o * 5, -21 - t * .3), (o * 9, -26 - t)]); inner = curve([(o * 9, -26 - t), (.2 + o * 6, -21), (o * 2.6, -16), (0, -13)]); return {(round(x * m), y) for x, y in fill(outer + inner)}
def _open(l, ph): return {2: .4 + .1 * math.sin(ph), 3: 1 + .08 * math.sin(ph)}[l], {2: 1, 3: 3}[l]
HEART = {(0, -3): 'W', (-1, -2): 'W', (0, -2): 'W', (1, -2): 'W', (-1, -1): 'W', (0, -1): 'W', (1, -1): 'W', (0, 0): 'W'}
def _tree(l, ph, ends, base=(0, -14)):              # the light that was the seam, still with its white heart
    o = {}
    for j, q in enumerate(ends): w = thin([base] + swing(q, ph - j * 1.1, 2 if l < 3 else 1.5, .7)); o.update(pulse(w, ph, j)); o[w[-1]] = 'e'
    o.update({(x + base[0], y + base[1] - 2): c for (x, y), c in HEART.items()}); return ink(o)
@live('wireb', 'husk', 'down')
def _(l, ph, drag): o, t = _open(l, ph); return over(ink(glass(_half(o, t, -1), 'b', 'n', 'w', 'k', 'n')), ink(glass(_half(o, t), 'n', 'n', 'w')))
@live('wireb', 'tree', 'down')
def _(l, ph, drag): return _tree(l, ph, {2: [[(0, -19), (0, -23), (2, -27), (5, -27), (7, -24)]], 3: [[(-1, -19), (-4, -22), (-4, -27)], [(0, -19), (0, -24), (-1, -28)], [(1, -19), (4, -21), (5, -26)]]}[l])
@live('wireb', 'huskfar', 'right')                  # the back leaf, a hood behind the light
def _(l, ph, drag):
    o, t = _open(l, ph); outer = curve([(-1, -13), (-5 - o, -16), (-6 - o * 4, -21), (-1 - o * 9, -26 - t)]); inner = curve([(-1 - o * 9, -26 - t), (1 - o * 5, -21), (2 - o * 2, -16), (1, -13)]); return ink(glass(fill(outer + inner), 'b', 'n', 'w', 'k', 'n'))
@live('wireb', 'husk', 'right')
def _(l, ph, drag):
    o, t = _open(l, ph); outer = curve([(1, -13), (6 + o, -15), (7 + o * 4, -19), (5 + o * 7, -24 - o * 3)]); inner = curve([(5 + o * 7, -24 - o * 3), (4 + o * 3, -19), (1 + o * 3, -16), (0, -13)]); return ink(glass(fill(outer + inner), 'n', 'n', 'w'))
@live('wireb', 'tree', 'right')
def _(l, ph, drag): return _tree(l, ph, {2: [[(1, -19), (1, -23), (4, -27), (8, -27), (11, -23)]], 3: [[(0, -18), (-3, -21), (-3, -27)], [(1, -19), (1, -24), (2, -28)], [(1, -18), (4, -21), (7, -26)]]}[l], (1, -14))
@live('wireb', 'sepal', 'down')
def _(l, ph, drag):
    o = {}
    for m in (-1, 1): a = .8 * math.sin(ph - 1); q = flat([(1, -14), (7, -17 + a * .3), (12, -15 + a), (15, -8 + a * 1.6)], m); o.update(ink(glass(stroke(q, 4, 1.6, 5.4), 'b' if m < 0 else 'n', 'n', 'w')))
    return o
@live('wireb', 'sepal', 'right')
def _(l, ph, drag): a = .8 * math.sin(ph - 1); return ink(glass(stroke([(-1, -14), (4, -15 + a * .3), (9, -13 + a), (12, -6 + a * 1.6)], 4, 1.6, 5.4), 'b', 'n', 'w'))
@live('wireb', 'tail', 'right')
def _(l, ph, drag): return limb(swing([(0, -9), (-1, -4), (-5, -1.5), (-10, -1.5), (-13, -5)], ph, .9, 1.3), 6.4, 1.8, ph, 4, 'b', far='w', tip='i')
@live('wireb', 'tail', 'down')
def _(l, ph, drag): return limb(swing([(0, -9), (0, -4), (2, -1), (7, -1), (10, -4)], ph, 1, .9), 6.4, 1.8, ph, 4, 'b', far='w', tip='i')
# wirec, the stoop: shoulders higher than his head, which hangs before his chest. 2: nerves fall off his shoulders as a mane. 3: two long arms unfold off the hump
@live('wirec', 'mane', 'right')
def _(l, ph, drag):
    o = {}
    for j, q in enumerate(([(-2, -24), (-9, -22), (-12, -14)], [(-4, -21), (-10, -16), (-9, -7)])[:4 - l]): o.update(limb(swing(q, ph - j * .9, 1.6, .5), 3, 1.8, ph, j, dim='i', tip='W'))
    return o
@live('wirec', 'mane', 'down')
def _(l, ph, drag):
    o = {}
    for m in (-1, 1):
        for j, q in enumerate(([(5, -24), (13, -24), (16, -17), (14, -9)], [(4, -22), (10, -19), (12, -10)])[l > 2:]): o.update(limb(flat(swing(q, ph - j * .9, 1.4, .5), m), 2.6, 1.8, ph, j, dim='i', tip='W'))
    return o
@live('wirec', 'reachfar', 'right')
def _(l, ph, drag): q = swing([(1, -23), (9, -28), (16, -27), (20, -23), (20, -19)], ph - 1.4, 1.8, 1.6); return claw(limb(q, 2.6, 1.6, ph, 1), q)
@live('wirec', 'reach', 'right')
def _(l, ph, drag): q = swing([(-3, -23), (4, -28), (13, -26), (17, -19), (17, -12)], ph, 2, 1.8); return claw(limb(q, 3.2, 1.8, ph, 0), q)
@live('wirec', 'reach', 'down')
def _(l, ph, drag):
    o = {}
    for m, p in ((1, 1.4), (-1, 0)): q = flat(swing([(3, -23), (9, -28), (15, -25), (18, -18), (17, -11)], ph - p, 1.6, 1.6), m); o.update(claw(limb(q, 3.4, 1.8, ph, 0), q))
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
    f = 'down' if f == 'up' else f; fn = LIVE.get((kind, n, f))
    if not fn: return (0, max(y for _, y in px))
    rest = fn(NOW[0], 0, 0); return ('wire', fn, NOW[0], min(x for x, _ in px) - min(x for x, _ in rest), min(y for _, y in px) - min(y for _, y in rest))
def warp(px, at, turn=0, far=1.0, wave=0, phase=0, drag=0):
    if at[0] != 'wire': return _warp(px, at, turn, far, wave, phase, drag)
    _, fn, l, dx, dy = at; return {(x + dx, y + dy): c for (x, y), c in fn(l, phase, drag).items()}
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
def _hold(s, n, q, k, run): return {}               # step 2 gives each his own walk and leap
def _hop(s, dx, v=(1, 0)):
    x, y = s.x, s.y
    for i in range(12): t = (i + 1) / 12; s.x, s.y, s.lift = x + dx * t * v[0] * s.f, y + dx * t * v[1], 10 * math.sin(math.pi * t); yield
    s.lift = 0
for _k in KINDS: scene.GAIT.setdefault(_k, _hold); scene.LEAP.setdefault(_k, _hop); scene.REST.setdefault(_k, scene.P())
