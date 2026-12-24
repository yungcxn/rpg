# body.py: the alien's first chapter, his four bodies themselves: from every side, how each moves, struck, and one turning into the next.
# the shared kit was made for the side view: what it lacks from the front and the back (two sided things that spread, legs that step, a leap up
# and down the view, arms that swing without losing their fins, eyes that close) is laid over it here, for this chapter only
import keys
from scene import *
import scene
TWO = ('feelers', 'spurs', 'collar', 'blades', 'fin')
CTX = dict(blink=False, swing=(0, 0))
_warp, _root, _legs, _picked = alien.warp, alien.root, alien.legs, alien.picked
def root(n, px, f, kind):
    if f == 'right' or (n == 'feelers' and kind == 'deep'): return _root(n, px, f, kind)
    if n == 'skirt': return ('skirt', min(y for _, y in px))
    if n not in TWO: return _root(n, px, f, kind)
    L = [q for q in px if q[0] < 0]; m = max(x for x, _ in L); ys = [y for _, y in px]; return ('two', m, dict(feelers=min(ys) + 3, spurs=max(ys) - 1, collar=max(ys) - 3, blades=max(ys) - 1, fin=(min(ys) + max(ys)) // 2)[n])
def warp(px, at, turn=0, far=1.0, wave=0, phase=0, drag=0):
    if at[0] == 'skirt': return pour(px, at[1], wave, phase, drag)
    if at[0] != 'two': return _warp(px, at, turn, far, wave, phase, drag)
    out = {}                                        # both halves alike, each round its own root: they spread and fold as one pair
    for m in (1, -1):
        half = {(x if m > 0 else -1 - x, y): c for (x, y), c in px.items() if (x < 0) == (m > 0)}; out.update({(x if m > 0 else -1 - x, y): c for (x, y), c in _warp(half, (at[1], at[2]), turn, far, wave, phase + (0 if m > 0 else .9), drag).items()})
    return out
def pour(px, top, wave, phase, drag):               # the skirt from the front and the back: its arms go out and in again one after another, none ever tears off
    hi = max(y for _, y in px); H = max(1, hi - top); out = {}; wide = 1 + min(.35, abs(drag) * .045)
    for X in range(-18, 19):
        for Y in range(top, hi + 2):
            k = (Y - top) / H; s = 1 + (wide - 1) * k; x = (X + .5) / s - .5; arm = math.floor((x + 10) / 4); x -= wave * .42 * math.sin(phase + arm * 2.1) * k ** 1.5; y = Y + min(1.6, wave * .5) * max(0, math.sin(phase * .9 + arm * 2.4)) * k ** 2
            c = px.get((round(x), round(y)))
            if c: out[X, Y] = c
    return out
def legs(kind, level, f, feet, sink):               # from the front and the back his own drawn legs, each stepping, lifted or bent by itself
    if f == 'right': return _legs(kind, level, f, feet, sink)
    P, B, L = _picked(kind, level, f); px = {}
    for n in sorted((n for n in P if ROLE[n] == 'legs'), key=lambda n: P[n]['z']): px.update(alien.piece(P[n], L, 0))
    out = []; top = -8 + sink
    for m, (fx, fy) in zip((-1, 1), feet):
        half = {q: c for q, c in px.items() if (q[0] < 0) == (m < 0) and q[1] >= -8}; low = max(top + 2, fy); o = {}
        for Y in range(math.floor(top), math.ceil(low) + 1):
            k = max(0, min(1, (Y - top) / (low - top))); dx = (fx - 3 * m) * k + m * math.sin(k * math.pi) * max(0, (8 - (low - top))) * .4
            for (x, y), c in half.items():
                if y == round(-8 + 8 * k): o[round(x + dx), Y] = c
        out.append(ink(o))
    return out
def picked(kind, level, f):                         # his parts, eyes shut or arms swung when he does so
    src = _picked(kind, level, f)
    if src is None: return None
    P, B, L = src; a, b = CTX['swing']
    if CTX['blink'] and f != 'up':
        P = dict(P); h = dict(P['head']); rows = [list(r) for r in h['rows']]; eye = dict(grey='k', skirt='s', shell='o', deep='W')[kind]; skin = TONES[kind, level]['skin'][1]
        for x in range(len(rows[0])):
            ys = [y for y in range(3, len(rows) - 1) if rows[y][x] == eye]
            for y in ys if kind != 'grey' else ys[:-1]: rows[y][x] = skin if kind in ('grey', 'shell') else 'k'
        h['rows'] = [''.join(r) for r in rows]; P['head'] = h
    if abs(a) > 1 or abs(b) > 1:
        P = dict(P)
        for n, ang in (('arm', a), ('armL', a), ('armR', b)):
            if n not in P or abs(ang) <= 1: continue
            q = alien.piece(P[n], {}, 0); xs = [x for x, _ in q]; at = ((min(xs) + max(xs)) // 2, min(y for _, y in q) + 1); inner = (max(xs) - 1 if max(xs) < 0 else min(xs) + 1, at[1]); at = at if n == 'arm' else inner
            for r in [n] + [r for r in P if P[r]['on'] == n]: P[r] = laid(P[r], _turned(alien.piece(P[r], {}, 0), at, ang, r != n))
    return P, B, L
def _turned(px, at, ang, both):
    if not both: return _warp(px, at, ang)
    side = {q: c for q, c in px.items() if (q[0] < 0) == (at[0] < 0)}; return {**{q: c for q, c in px.items() if q not in side}, **_warp(side, at, ang)}
def laid(part, px):
    x0, y0 = min(x for x, _ in px), min(y for _, y in px); W, H = max(x for x, _ in px) - x0 + 1, max(y for _, y in px) - y0 + 1; return {**part, 'x': x0 + CX, 'y': y0 + FEET, 'cover': 0, 'rows': [''.join(px.get((x0 + x, y0 + y), '.') for x in range(W)) for y in range(H)]}
ROLE, CX, FEET = alien.ROLE, alien.CX, alien.FEET
alien.root, alien.warp, alien.legs, alien.picked = root, warp, legs, picked
def spined(fn, H=34):                               # his own px along a bent back: fn(height) -> degrees it lies over there, 0 upright, -90 flat on his back
    S = [(0.0, 0.0)]; A = [fn(0)]
    for i in range(1, H * 2 + 1): a = math.radians(fn(i / 2)); x, y = S[-1]; S.append((x + .5 * math.sin(a), y - .5 * math.cos(a))); A.append(math.degrees(a))
    def at(x, y): i = max(0, min(H * 2, round(-y * 2))); a = math.radians(A[i]); u, v = S[i]; d = max(0, y); return u + x * math.cos(a) - d * math.sin(a), v + x * math.sin(a) + d * math.cos(a)
    return at
def curled(px, at):
    out = {}
    for ink_ in (True, False):
        for (x, y), c in px.items():
            if (c == 'k') != ink_: continue
            for i in (-.42, 0, .42):
                for j in (-.42, 0, .42): a, b = at(x + i, y + j); out[math.floor(a + .5), math.floor(b + .5)] = c
    for (x, y), c in px.items(): a, b = at(x, y); out[math.floor(a + .5), math.floor(b + .5)] = c        # his own lines again on top
    for x, y in {(x + i, y + j) for x, y in list(out) for i, j in alien.N4} - set(out):      # where the bend pulls px apart
        N = [out[q] for q in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)) if q in out]
        if len(N) > 2: out[x, y] = next((c for c in N if c != 'k'), 'k')
    return out
def pressed(px):                                    # the lowest row that bears him: a fin or a tip under it is pressed flat
    rows = {}
    for x, y in px: rows[y] = rows.get(y, 0) + 1
    return max((y for y, n in rows.items() if n > 7), default=max(rows))
ROUND = 30                                          # frames of one breath
class Body(Alien):
    """the shared Alien, alive while he stands, right in all four facings"""
    def __init__(s, *a, **k): super().__init__(*a, **k); s.swing = [0, 0]; s.aim = None; s.shut = 0; s.mix = None; s.t0 = 0; s.spin = 0; s.low = 0; s.spine = None; s.drawn = None
    def live(s):
        p = super().live(); t = s.c.t - s.t0; w = t * math.tau / ROUND; side = s.side_ == 'right'
        if s.calm:
            p.i = int(t * 8 / ROUND) % 8; h = {k: dict(v) for k, v in p.hang.items()}; add = lambda n, **v: h.setdefault(n, dict(h.get('all', {}))).update({k: h.get(n, {}).get(k, 0) + q for k, q in v.items()}); p.phase = w
            if s.kind == 'grey': add('feelers', wave=1.1, turn=3 * math.sin(w))
            if s.kind == 'skirt': add('skirt', wave=1.2); add('collar', wave=.7)
            if s.kind == 'shell':
                m = t % ROUND; add('blade' if side else 'blades', turn=(6 if m in (12, 13, 17) else 0)); p.head = (p.head[0] + (1 if 10 <= m < 19 else 0), p.head[1])
            if s.kind == 'deep': add('feelers', wave=1); add('crest', wave=.8 * side); add('fin', turn=6 * math.sin(w)); p.head = (p.head[0] + math.sin(w) * .7, p.head[1])
            p.hang = h
        if p.hang:                                  # stiff things and what grips him by a small root only trail a little
            h = {k: dict(v) for k, v in p.hang.items()}; every = h.get('all', {})
            for n, most in dict(collar=2.2, spur=1.2, fin=1.6, crest=3 * side, blade=.6, **({} if s.kind == 'grey' else dict(feelers=2.5 * side))).items(): v = h.setdefault(n, dict(every)); v['drag'] = max(-most, min(most, v.get('drag', 0)))
            if not side: h['crest'] = {}
            p.hang = h
        for a, b in (('blade', 'blades'), ('spur', 'spurs')):
            if a in p.hang and b not in p.hang: p.hang[b] = p.hang[a]
            if a in p.hide: p.hide = (*p.hide, b)
        return p
    def cell(s):
        t = s.c.t - s.t0; CTX['blink'] = s.shut > 0 or (s.calm and t % ROUND in (20, 21, 22)); CTX['swing'] = tuple(s.swing)
        if s.drawn: q = Cell(s.drawn(s), True); return q.flip() if s.f < 0 else q
        try: q = s.mix(s) if s.mix else super().cell()
        finally: CTX['blink'], CTX['swing'] = False, (0, 0)
        if s.spine: at = spined(s.spine); px = curled(q.px, at); s.low = pressed(px) - 1; px = ink({p: c for p, c in px.items() if p[1] < s.low + 1 or c == 'k' and p[1] == s.low + 1}); return Cell({(x, y - s.low): v for (x, y), v in px.items()}, True)
        if abs(s.spin) < 2: s.low = 0; return q
        px = rot(Cell({(x, y + 10): v for (x, y), v in q.px.items()}), s.spin).px; s.low = max(y for _, y in px) - 1; return Cell({(x, y - s.low): v for (x, y), v in px.items()}, True)
    def spot(s, q):                                 # a px of his body as it lies now, turned or bent with him
        if s.spine: x, y = spined(s.spine)(*q); return x, y - s.low
        if abs(s.spin) < 2: return q
        a = math.radians(s.spin); x, y = q[0], q[1] + 10; return x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a) - s.low
    def tick(s):
        x, y = s.lastx, s.lasty; super().tick(); s.shut -= 1
        if s.side_ != 'right': s.softv += (-abs(s.y - y) * 1.6 + s.vx * s.f * 2.2) * .3 * .7       # what hangs trails: it spreads to both sides
        a = s.aim or (0, 0); s.swing = [lerp(q, r, .45) for q, r in zip(s.swing, a)]; s.aim = None
    def turn(s, dir): s.dir = dir; s.softv -= 3
    def go(s, *a, **k):                             # who never touches the ground raises no dust
        dust = s.c.dust
        if s.kind == 'grey': s.c.dust = lambda *a: None
        yield from super().go(*a, **k); s.c.dust = dust
    def dash(s, dx=64, dy=0):
        s.solid = False; s.dir = ('down' if dy > 0 else 'up') if dy else 'right' if dx > 0 else 'left'; yield from scene.LEAP[s.kind](s, abs(dy or dx), (0, 1 if dy > 0 else -1) if dy else (1, 0)); s.solid = True
def _greyF(s, n, q, k, run):
    b, w = math.sin(n * .22), math.sin(n * .13); d = 1 if s.dir == 'down' else 0; return dict(sink=.5 * b, head=(w, d * k + .4 * b), feet=((-3 - w * .5, 1 + b), (3 - w * .5, 1 - b)), hang=dict(feelers=dict(turn=(26 if run else 15) * k, wave=1.8, far=1 + .08 * k), spurs=dict(turn=5 * k)), phase=n * .35)
def _skirtF(s, n, q, k, run): return dict(sink=1 + math.sin(n * .5) * .8, head=(math.sin(n * .25) * .8, .5 * k), hang=dict(skirt=dict(wave=2.6 if run else 2.1, drag=-3 * k), collar=dict(turn=-6 * k, wave=1)), phase=n * (.8 if run else .55))
def _shellF(s, n, q, k, run):
    m = n % (7 if run else 10); go = m < 5; a = (n // (7 if run else 10)) % 2; w = EASE['both']((m + 1) / 5) if go else 1; g = 1 if s.dir == 'down' else -1; st = lerp(-2, 1.4, w) * g; f1, f2 = st - (2 if go and 0 < m < 4 else 0), -st
    return dict(sink=1.4 if go else 0, head=(0, 1 if go and g > 0 else 0), feet=((-3, f1), (3, f2)) if a else ((-3, f2), (3, f1)), hang=dict(blades=dict(turn=9 if go else 0)))
def _deepF(s, n, q, k, run):
    a = math.sin(q / 9 * math.pi); w = math.sin(q / 18 * math.pi); s.aim = (-13 * k * (a + .4), 13 * k * (a + .4)) if s.dir == 'up' else (13 * k * (a + .4), -13 * k * (a + .4)); return dict(sink=.8 - .8 * a, head=(1.3 * w, 0), feet=((-3 + w, -1.5 * max(0, a)), (3 + w, -1.5 * max(0, -a))), hang=dict(feelers=dict(wave=1.6), fin=dict(turn=9 * a)), phase=n * .4)
_deep0 = scene.GAIT['deep']
def _deepR(s, n, q, k, run):
    if not isinstance(s, Body): return _deep0(s, n, q, k, run)
    b = math.sin(q / 9 * math.pi - 1); s.aim = (17 * b * k, 0); return {**_deep0(s, n, q, k, run), 'near': None}      # a posed hand drops his fin: he swings the arm he has
_shell0 = scene.GAIT['shell']
def _shellR(s, n, q, k, run):                       # running he takes no strides: both legs kick off behind him, both come down before him, dead still
    if not run: return _shell0(s, n, q, k, run)
    m = n % 7; feet = ((-5, 0), (3, 0)) if m == 0 else ((-9, -1.5), (-5, -.5)) if m < 4 else ((7, 0), (0, 0)) if m == 4 else ((6, 0), (-3, 0)); return dict(sink=(2, .5, 0, 0, 2.5, 3, 2)[m], lean=(.2, .4, .42, .4, .1, -.06, -.02)[m], head=(m in (1, 2, 3, 4), 0), feet=feet, hang=dict(blade=dict(turn=(-8, 12, 12, 10, 2, -6, -3)[m]), spur=dict(turn=(-8, 12, 12, 10, 2, -6, -3)[m])))
def by(side, front): return lambda s, *a: (side if s.side_ == 'right' else front)(s, *a)
scene.GAIT.update({k: by(dict(deep=_deepR, shell=_shellR).get(k, scene.GAIT[k]), f) for k, f in dict(grey=_greyF, skirt=_skirtF, shell=_shellF, deep=_deepF).items()})
def planted(s, g, pts, roots, reach, **k):          # limbs from him to places on the ground; reach() 1 holds them there, 0 lets them home
    x0, y0 = s.x, s.y; fn = lambda m: limbs(m, [(lerp(h[0], x0 + x - m.x, reach()), lerp(h[1], y0 + y - m.y + m.lift + m.hover, reach())) for (x, y), h in zip(pts, ((r[0] * 2.4, -4 + 2 * (j * 2 % 3)) for j, r in enumerate(roots * 3)))], roots=roots, **k) if reach() > .05 else {}
    (s.under if g > 0 else s.over).append(fn); return lambda: (s.under if g > 0 else s.over).remove(fn)
# the leaps. what throws him are single limbs, each with a way of its own: from the ground where he stood, over a trailing place on him, to the ground where he lands.
# leap(s, d, v): v (1, 0) ahead, (0, 1) down the view, (0, -1) up it
def alone(s, *keep):                                # px of some of his parts as they hang on him right now
    p = s.live(); p.near = p.far = p.feet = None; p.hide = tuple(n for n in _picked(s.kind, s.level, s.side_)[0] if n not in keep); return alien.cell(s.kind, s.level, s.side_, p).px
def bowed(a, b, bow, curl=0):                       # a way from a to b that bows to one side and curls at its end
    dx, dy = b[0] - a[0], b[1] - a[1]; d = math.hypot(dx, dy) or 1; ux, uy = -dy / d, dx / d; h = bow * min(1, d / 14); return [a, (a[0] + dx * .33 + ux * h, a[1] + dy * .33 + uy * h), (a[0] + dx * .7 + ux * (h * .75 - curl * .4), a[1] + dy * .7 + uy * (h * .75 - curl * .4)), (b[0] + ux * curl, b[1] + uy * curl)]
class Limb:
    """root and trail in his frame, spot and land on the grass from where he stood and where he lands (ahead, down the view); at 0 on spot, 1 trailing, 2 on land; dark: one of the far ones"""
    def __init__(s, root, spot, trail, land=None, bow=3, w0=3, dark=False, before=False): s.root, s.spot, s.trail, s.land, s.bow, s.w0, s.dark, s.before, s.at, s.out = root, spot, trail, land or spot, bow, w0, dark, before, 0, 1.0
DARK = str.maketrans(dict(r='w', p='w', w='n', y='b', b='n'))
def thrown_by(s, limbs_, d, v, veil=None):          # lays them behind and before him; veil() px they stay beneath
    x0, y0, f = s.x, s.y, s.f; T = TONES[s.kind, s.level]
    def lay(front):
        def fn(m):
            out = {}; up = m.lift + m.hover
            for q in limbs_:
                if q.before != front or q.out <= .06: continue
                k = m.p.lean if m.side_ == 'right' else 0; r = (q.root[0] - (q.root[1] + 7) * k, q.root[1] + m.p.sink); g = lambda p, far: ((x0 + f * (p[0] + v[0] * d * far) - m.x) * m.f, y0 + p[1] + v[1] * d * far - m.y + up); a, b = (g(q.spot, 0), q.trail) if q.at <= 1 else (q.trail, g(q.land, 1)); t = q.at if q.at <= 1 else q.at - 1; e = (lerp(a[0], b[0], t), lerp(a[1], b[1], t)); e = (lerp(r[0], e[0], q.out), lerp(r[1], e[1], q.out))
                loose_ = 1 - abs(q.at - 1); px = tentacle(bowed(r, e, q.bow * (1 - .5 * loose_), 3.5 * loose_ * (1 if q.bow > 0 else -1) * math.cos(m.c.t * .5)), q.w0, 1, T['limb'].translate(DARK) if q.dark else T['limb'], T['tip'] if not q.dark else 'n', ('o' if s.kind == 'skirt' else None) if s.level == 3 and not q.dark else None); out.update(px)
            hold = veil() if veil and front else {}; return {p: c for p, c in out.items() if p not in hold}
        return fn
    a, b = lay(False), lay(True); s.under.append(a); s.over.append(b); return lambda: (s.under.remove(a), s.over.remove(b))
def let_go(limbs_, i, start, n=4, reach_=None):     # one after another they leave the grass, then reach for where he comes down
    for q, t0 in zip(limbs_, start): q.at = EASE['both'](max(0, min(1, (i - t0 + 1) / n))) + (EASE['both'](max(0, min(1, (i - reach_[0] + 1) / reach_[1]))) if reach_ else 0)
def glide(s, x0, y0, d, v, k): s.x, s.y = x0 + d * v[0] * k * s.f, y0 + d * v[1] * k
def aside(s, kind, n, power=1.3, out=9, **k):       # what flies up goes off to both sides of him, never over his shins
    for w in (0, 180): s.c.burst(kind, s.x + (out if w == 0 else -out), s.y - 2, 0, max(1, n // 2), power, w, 70, lift=k.get('lift', 1.3), shape='chip' if kind == 'dirt' else 'leaf', rest=k.get('rest', 16), glow=False)
def turf_(s, n): aside(s, 'turf', n + 2 * s.level, 1.2 + .15 * s.level)
def stamp(s, size=1, out=9): aside(s, 'dirt', round(7 * size), 1.6 * size, out, lift=1.7 * size, rest=24); aside(s, 'turf', round(6 * size), 1.8 * size, out, lift=1.4 * size, rest=20); s.c.dust(s.x - out - 1, s.y - 1, round(3 + 2 * size), -1); s.c.dust(s.x + out + 1, s.y - 1, round(3 + 2 * size), 1); s.c.jolt = max(s.c.jolt, round(2 + 2 * size))
def _leap_grey(s, d, v=(1, 0)):                     # the cape's tails grow down to the grass and throw him; he drifts and comes down as if he weighed nothing
    side, x0, y0, l = v[0], s.x, s.y, s.level; cape = 'feelers', 'spur', 'spurs'; far = dict(feelers=dict(far=.85, turn=-8 if side else 12))
    L = [Limb((-6, -15), (-17, -1), (-15, -8), bow=4, w0=3.6), Limb((-3, -13), (4, 2), (-9, 1), bow=-6, w0=3.6), Limb((-4, -13), (-7, 3), (-11, 0), bow=-3, w0=3.6), Limb((-3, -14), (-12, -3), (-12, -9), bow=4, dark=True)][:3 + (l > 1)] if side else [Limb((-8, -14), (-15, 0), (-13, -4), bow=5, before=v[1] < 0), Limb((7, -14), (14, 0), (12, -4), bow=-5, before=v[1] < 0), Limb((-4, -13), (-6, 3), (-6, 0), bow=2, before=v[1] < 0), Limb((3, -13), (7, 2), (5, -1), bow=-2, before=v[1] < 0)]
    turf_(s, 2); off = thrown_by(s, L, d, v, lambda: alone(s, *cape, 'head')); K = P(sink=4, lean=.1 * side, head=(0, 1), feet=((-4, 0), (4, 0)) if side else None, hang=far)
    for i in range(3):
        for q in L: q.out = (.45, .8, 1)[i]
        s.calm = False; s.p = s.rest.mix(K, EASE['out']((i + 1) / 3)); yield
    for i in range(12):
        t = (i + 1) / 12; glide(s, x0, y0, d, v, 1 - (1 - t) ** 2.2); s.lift = 15 * math.sin(math.pi * t ** .8); let_go(L, i, (3, 1, 4, 1) if side else (3, 4, 1, 2), 3); e = EASE['both'](max(0, min(1, (i - 4) / 6)))
        for q in L: q.out = 1 - e
        s.p = P(lean=.34 * (1 - t) * side, head=(1, 0) if side else (0, 1 - t), feet=((-7, 1), (-4, 0)) if side else ((-3, 1.5), (3, .5)), hang=dict(feelers=dict(turn=lerp(-14, 34 - 50 * t, e) if side else lerp(12, 26 * (1.3 - t), e), wave=2.4 * e, far=lerp(.8, 1.12, e))), phase=i * .5); yield
    off(); s.lift = 0; turf_(s, 1); yield from s.play(Key(P(sink=2, feet=((-4, 0), (4, 0)) if side else None, hang=dict(feelers=dict(turn=-16 if side else -8))), 2), Key(s.rest, 4, how='both'))
def hub(s):                                         # the top of his skirt, where all arms spring from
    q = alien.piece(_picked(s.kind, s.level, s.side_)[0]['skirt'], {}, 0); top = min(y for _, y in q); return ink({(x, y + round(s.p.sink)): c for (x, y), c in q.items() if y < top + 5})
def _leap_skirt(s, d, v=(1, 0)):                    # flung by six arms: two reach on ahead at once, two trail, two hold on to the last; he comes down on all of them
    side, x0, y0 = v[0], s.x, s.y; h = lambda m: hub(m); s.calm = False
    if side: L = [Limb((-2, -9), (-14, -2), (-13, -3), (-9, -1), -5, dark=True), Limb((0, -9), (-4, -3), (13, -10), (13, -1), -4, dark=True), Limb((2, -9), (9, -2), (-7, 3), (3, -2), 3, dark=True), Limb((-3, -8), (-17, 2), (-16, -7), (-14, 1), 5, before=True), Limb((-1, -8), (-7, 3), (-9, 2), (-4, 3), -4, before=True), Limb((2, -8), (12, 2), (15, -5), (12, 2), -4, before=True)]; go = (3, 0, 1, 4, 2, 0)
    else: g = v[1]; b = g < 0; L = [Limb((-3, -9), (-17, -3), (-15, -13), (-15, -1), 4, dark=True), Limb((3, -9), (17, -3), (15, -11), (15, -1), -4, dark=True), Limb((-2, -8), (-7, -4 * g), (-7, 2 * g - 2), (-5, 3), 2, dark=not b, before=b), Limb((2, -8), (8, -4 * g), (7, 4 * g - 3), (5, 3), -2, dark=not b, before=b), Limb((-3, -8), (-13, 2), (-13, -3), (-10, 2), 5, before=b), Limb((3, -8), (12, 2), (12, 0), (10, 2), -5, before=b)]; go = (0, 0, 4, 3, 1, 2)
    off = thrown_by(s, L, d, v, None if side else lambda: {q: 1 for q in alone(s, 'body', 'head', 'armL', 'armR', 'collar') if q[1] < -9 + s.p.sink}); s.under.append(h); turf_(s, 4)
    for i in range(3):
        for q in L: q.out = (.6, .9, 1)[i]
        s.p = P(sink=2 + i * 1.5, hide=('skirt',)); yield
    for i in range(10):
        t = (i + 1) / 10; glide(s, x0, y0, d, v, 1 - (1 - t) ** 1.9); s.lift = 11 * math.sin(math.pi * t); let_go(L, i, go, 3, (6, 4)); s.p = P(sink=2 - 3 * t, lean=.42 * (1 - t) * side, hide=('skirt',), hang=dict(collar=dict(turn=5 if side else -8))); yield
    s.lift = 0; turf_(s, 3)
    for i in range(3):
        for q in L: q.at = 2; q.out = (1, .9, .74)[i]
        s.p = P(sink=(5, 4, 2.5)[i], lean=-.05 * side, hide=('skirt',)); yield
    off(); s.under.remove(h); yield from s.play(Key(P(sink=2, hang=dict(skirt=dict(far=1.1, wave=1, drag=0 if side else -5))), 2), Key(s.rest, 4, how='both'))
def torn(s, end, v, seed):                          # what the eye keeps of him: one flat shape, eaten away in streaks from its back, gone with frame end
    q = s.cell(); x, y, up, t0 = s.x, s.y, s.lift + s.hover, s.c.t; xs = [a if v[0] else b for a, b in q.px]; lo, hi = min(xs), max(xs); w = v[0] * s.f or v[1]; edge = ink({p: c for p, c in q.px.items() if c != 'k'})
    def d(sc, t):
        k = (t - t0) / max(1, end - t0)
        if t <= t0 or t >= end or abs(s.x - x) + abs(s.y - y) < 15: return       # never on top of him
        px = {}
        for (a, b), c in edge.items():
            m = a if v[0] else b; back = (m - lo) / max(1, hi - lo) if w > 0 else (hi - m) / max(1, hi - lo)
            if back + .75 * (soft(a * .22, b * 1.6, seed) if v[0] else soft(a * 1.6, b * .22, seed)) < .25 + 1.15 * k: continue
            px[a, b] = 'n' if c == 'k' else 'w' if c in 'nwb' else 'p'
        sc.put(Cell(px, True), x, y, lift=up, shadow=False, z=-2)
    s.c.each.append(d)
def _leap_shell(s, d, v=(1, 0)):                    # folds, clicks, is there: a flea's leap
    side, x0, y0, l = v[0], s.x, s.y, s.level; B = lambda a: dict(blade=dict(turn=a), spur=dict(turn=a)); g = v[1]
    yield from s.play(Key(P(sink=5, lean=.12, near=(-4, -4), feet=((-4, 0), (5, 0)), hang=B(-20)) if side else P(sink=5, head=(0, 1), feet=((-5, 0), (5, 0)), hang=B(-12)), 4)); stamp(s, .5); end = s.c.t + 6
    for i in range(6):
        t = (i + 1) / 6
        if i in (((1,), (0, 2), (0, 1, 3)) if side else ((0,), (0,), (0, 1)))[l - 1]: torn(s, end, v, i)
        glide(s, x0, y0, d, v, 1 - (1 - t) ** 1.5); s.lift = 9 * math.sin(math.pi * t); s.p = P(sink=1, lean=.55 * (1 - t * .6), near=(-9, -9), feet=((-12, -2), (-9, -5)), hang=B(9)) if side else P(sink=0, head=(0, g), feet=((-2, 1), (2, -1)), hang=B(12)); yield
    s.lift = 0; stamp(s, .4 + .1 * l); yield from s.play(Key(P(sink=4, lean=-.15, near=(6, -5), feet=((8, 0), (-5, 0)), hang=B(-14)) if side else P(sink=4, feet=((-6, 0), (6, 0)), hang=B(-10)), 3), Key(s.rest, 5, how='both'))
def _rise_deep(s, d, g):                            # back first: he looks at what he leaves; four arms trail after him, each as long and as bent as it likes
    x0, y0 = s.x, s.y; s.dir = 'up' if g > 0 else 'down'; yield from s.play(Key(P(sink=3, head=(0, 1), hang=dict(fin=dict(turn=-16))), 5)); turf_(s, 3)
    L = [Limb((-4, -14), (-9, 2), (-15, 9) if g < 0 else (-12, -32), bow=5 if g < 0 else -3, w0=2.8, before=g < 0), Limb((4, -14), (10, 2), (16, 6) if g < 0 else (13, -29), bow=-5 if g < 0 else 3, w0=2.8, before=g < 0), Limb((-2, -13), (-4, 3), (-6, 15) if g < 0 else (-4, -41), bow=-3 if g < 0 else 2, w0=2.8, before=g < 0), Limb((2, -13), (4, 3), (7, 12) if g < 0 else (5, -38), bow=3 if g < 0 else -2, w0=2.8, before=g < 0)]; off = thrown_by(s, L, 0, (0, g), lambda: {q: 1 for q in alone(s, 'head', 'crest') if q[1] < -14})
    for i in range(11):
        t = (i + 1) / 11; w = 1 - t; s.y = y0 + d * (1 - w ** 2.4) * g; s.lift = 8 * math.sin(math.pi * t ** .7); s.swing = [0, 0]; s.aim = (0, 0)
        for j, q in enumerate(L): q.at = 1; q.out = min(1, .5 + i * .3) * (1 - EASE['both'](max(0, min(1, (i - (4, 5, 3, 4)[j]) / 6))))
        s.p = P(head=(0, -1.5 * w), feet=((-2, 2.5 * w), (2, 1.5 * w)), hang=dict(fin=dict(turn=-22 * w)), phase=i * .6, hide=('feelers',)); yield
    off(); s.lift = 0; turf_(s, 1); yield from s.play(Key(P(sink=3), 3)); s.dir = 'down' if g > 0 else 'up'; s.softv -= 3; yield from s.play(Key(s.rest, 5, how='both'))
def _leap_deep(s, d, v=(1, 0)): yield from (_deep_leap(s, d) if v[0] else _rise_deep(s, d, v[1]))
_deep_leap = scene.LEAP['deep']; scene.LEAP.update(grey=_leap_grey, skirt=_leap_skirt, shell=_leap_shell, deep=_leap_deep)

def sides(kind):
    def fn(level):
        c = Stage(); me = Body(c, 88, 66, kind, level, 'down')
        def go():
            for i, d in enumerate(('down', 'right', 'up', 'left')): me.turn(d) if i else 0; yield from me.stand(ROUND - i // 3)
        return c.film(go(), n=4 * ROUND)
    return fn
def leaps(kind):
    def fn(level):
        c = Stage(); me = Body(c, 40, 80, kind, level)
        def go(): yield from me.stand(2); yield from me.dash(64); yield from me.stand(2); yield from me.dash(dy=-44); yield from me.stand(2); yield from me.dash(-64); yield from me.stand(2); yield from me.dash(dy=44); yield from me.stand(4)
        return c.film(go(), n=112)
    return fn
def moves(kind):
    def fn(level):
        c = Stage(); me = Body(c, 100, 60, kind, level)
        def go():
            yield from me.stand(6); yield from me.go(40); yield from me.settle(4); yield from me.go(0, -17); yield from me.settle(4); yield from me.stand(2); yield from me.go(0, 41); yield from me.settle(5); yield from me.dash(dy=-24)
            yield from me.go(-104, run=True); yield from me.settle(4); yield from me.dash(64); yield from me.stand(8)
        return c.film(go(), n=dict(grey=210, skirt=208, shell=180, deep=210)[kind])
    return fn
class Hitter(Foe):                                  # the crab with the game's own jab, the banger thrown forward with its whole weight
    jab = None
    def cell(s): q = CRAB('jab')[s.jab] if s.jab is not None else None; return (q.flip() if s.f < 0 else q) if q else super().cell()
def crabs_blow(foe, land):
    foe.held_ = True
    for j, n in ((0, 5), (1, 4)):
        foe.jab = j; yield from wait(n)
    foe.jab = 2; foe.x -= 4; land(); yield from wait(3); foe.jab = 3; yield from wait(5); foe.jab = None; foe.held_ = False
def bangers_blow(foe, land):
    foe.held_ = True; x = foe.x
    for i in range(9): t = EASE['both']((i + 1) / 9); foe.lean = .3 * t; foe.x = x + 5 * t; yield
    yield from wait(2)
    for i in range(3): t = (i + 1) / 3; foe.lean = lerp(.3, -.55, t); foe.x = lerp(x + 5, x - 9, t); foe.lift = 5 * math.sin(t * math.pi); yield
    foe.lift = 0; land(); foe.c.thud(foe.x - 8, foe.y, .9); yield from wait(6)
    for i in range(10): t = EASE['both']((i + 1) / 10); foe.lean = lerp(-.55, 0, t); foe.x = lerp(x - 9, x, t); yield
    foe.lean = 0; foe.held_ = False
def props(s, pts, root, grip, tones=None, w0=2.8, sag=4, home=(-8, -4)):      # limbs that stand on the ground in the view while he himself is turned over
    x0, y0 = s.x, s.y
    def d(sc, t):
        g = grip()
        if g <= .04: return
        px = {}
        for (x, y), r in zip(pts, root):
            a = s.spot(r); a = (a[0], a[1] - s.lift - s.hover); b = (lerp(a[0] + home[0], x0 + x - s.x, g), lerp(a[1] + 6, y0 + y - s.y, g)); px.update(tentacle([a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 - sag), b], w0, 1, tones or TONES[s.kind, s.level]['limb'], TONES[s.kind, s.level]['tip']))
        sc.put(Cell(px, True), s.x, s.y, shadow=False, z=s.z + .4)
    s.c.each.append(d); return lambda: s.c.each.remove(d)
def furrow(c, x, y, l, n=40):                       # torn turf where something hard slid: uneven, two tones, closes from its ends
    t0 = c.t; seed = random.randrange(99)
    def d(sc, t):
        k = (t - t0) / n
        if k >= 1: return
        px = {}; now = min(l, (t - t0 + 1) * 3)
        for i in range(now):
            for j, r in enumerate((-2, 2)):
                q = abs(i / l - .5) * 2; h = 2.6 * (1 - q ** 3) * (.5 + soft(i, j * 9, seed)) * (1 - k * .7)
                for m in range(-1, 2):
                    if abs(m) <= h - .3 and soft(i + 5, m + j * 7, seed + 1) > k * 1.1 - .3: px[-i, r + m + round(1.3 * soft(i * .8, j * 20, seed + 3) - .6)] = 'w' if m < 1 and soft(i * 2, j, seed) > .4 else 'g'
        sc.flat(Cell(px), x, y)
    c.each.append(d)
def bits(c, x, y, up, ramp, n=7, way=180): c.burst(ramp, x, y, up, n, 2.2, way, 110, lift=1.3, shape='flake', rest=16, life=18, streak=0, glow=False)
def take_grey(s):                                   # he weighs nothing: the blow only carries him off
    x = s.x; bits(s.c, x + 6, s.y, 14, 'Wyp'); L = P(lean=-.26, head=(-1, 0), tilt=-9, feet=((3, 0), (7, -2)), hang=dict(feelers=dict(turn=-10, wave=2.4, far=1.1)))
    for i in range(20): t = (i + 1) / 20; s.x = x - 18 * (1 - (1 - t) ** 2.4); s.hover = 6 * math.sin(math.pi * t ** .7); s.p = s.rest.mix(L, min(1, t * 4) if t < .5 else EASE['both'](2 - 2 * t)); s.p.phase = i * .4; yield
    s.hover = 0; s.p = s.rest; s.calm = True
def hurl_grey(s):
    x = s.x; bits(s.c, x + 6, s.y, 16, 'Wyp', 10)
    for i in range(21):
        t = (i + 1) / 21; s.x = x - 46 * (1 - (1 - t) ** 1.9); s.lift = 26 * math.sin(math.pi * t ** .62) + 2 * t; s.spin = -80 * EASE['both'](min(1, t * 1.15)); s.p = P(lean=-.2 * (1 - t), head=(1, 1), feet=((-1, 1), (4, -1)), hang=dict(feelers=dict(turn=-24 + 40 * t, wave=2.6, far=1.15)), phase=i * .35); yield
    grip = [0]; off = props(s, [(-20, 1), (-10, 3), (6, 3), (16, 0)], [(-4, -15), (-3, -13), (-3, -12), (-2, -11)], lambda: grip[0])
    for i in range(4): grip[0] = (i + 1) / 4; s.lift = 2; s.p.hide = ('feelers',); s.p.phase += .3; yield
    s.c.dust(s.x - 12, s.y, 3, -1); s.c.dust(s.x + 10, s.y, 3, 1)
    for i in range(15): t = EASE['both']((i + 1) / 15); s.spin = -80 * (1 - t); s.lift = lerp(2, 0, t) + 12 * math.sin(math.pi * t); s.p = P(feet=((-2, 1), (3, 0)), tilt=8 * t, hide=('feelers',)); grip[0] = 1 if i < 11 else (15 - i) / 5; yield
    off(); s.spin = 0; s.lift = 0; yield from s.play(Key(P(tilt=8, hang=dict(feelers=dict(turn=16, wave=2))), 3), Key(P(tilt=8), 4), Key(s.rest, 4, how='both')); s.calm = True
def take_skirt(s):                                  # the skirt flies open, every arm finds ground, he swings over them and back
    x = s.x; bits(s.c, x + 6, s.y, 12, 'iprw', 9); hold = [1]; R = [(-3, -10), (-2, -9), (-1, -8), (1, -8), (2, -9), (3, -10)]; off = planted(s, 1, [(-33, -1), (-27, 2), (-20, 4), (-11, 4), (-6, 2), (0, -1)], R, lambda: hold[0], sag=5, w0=3.4); s.c.dust(x - 16, s.y, 5, -1)
    for i in range(22):
        w = math.exp(-i * .12); q = math.cos(i * .42) * w; s.x = x - 8 - 9 * (1 - q) * .5 * min(1, (i + 1) / 2) - 2; s.p = P(sink=2.5 * w, lean=-.42 * q * min(1, (i + 1) / 2), head=(-2 * q, w), hide=('skirt',), hang=dict(collar=dict(turn=-8 * q, wave=1))); hold[0] = 1 if i < 14 else 1 - (i - 13) / 9; yield
    off(); yield from s.play(Key(P(sink=1.5, hang=dict(skirt=dict(wave=2, far=1.05))), 2), Key(s.rest, 4, how='both')); s.calm = True
def hurl_skirt(s):                                  # thrown, he is a knot of arms that rolls; each arm that meets the grass holds
    x = s.x; bits(s.c, x + 6, s.y, 14, 'iprw', 12); g = lambda m: limbs(m, [(math.cos(a) * 11, -9 + math.sin(a) * 9) for a in (.4, 1.4, 2.4, 3.5, 4.4)], roots=[(2, -8), (0, -6), (-3, -8), (-3, -11), (0, -13)], sag=-3, w0=3.4, wild=1.5); s.under.append(g)
    for i in range(17): t = (i + 1) / 17; s.x = x - 50 * (1 - (1 - t) ** 1.7); s.lift = 19 * math.sin(math.pi * min(1, t * 1.45)) if t < .69 else 4 * math.sin(math.pi * (t - .69) / .31); s.spin = -360 * (1 - (1 - t) ** 1.5); s.p = P(sink=4, head=(-1, 3), hide=('skirt',)); s.c.thud(s.x, s.y, .5) if i == 11 else None; yield
    s.under.remove(g); s.spin = 0; s.lift = 0; hold = [1]; R = [(-3, -9), (-2, -8), (-1, -7), (1, -7), (2, -8), (3, -9)]; off = planted(s, 1, [(-20, 0), (-14, 2), (-6, 4), (5, 4), (13, 2), (19, 0)], R, lambda: hold[0], sag=6, w0=3.6); s.c.dust(s.x - 10, s.y, 5, -1); s.c.dust(s.x + 10, s.y, 5, 1)
    for i in range(8): q = math.exp(-i * .3); s.p = P(sink=6, lean=-.2 * q, head=(0, 2), hide=('skirt',)); yield
    for i in range(16): t = EASE['both']((i + 1) / 16); s.p = P(sink=lerp(6, -3 if i < 11 else 0, t), hide=('skirt',), hang=dict(collar=dict(turn=6 * math.sin(t * 3)))); hold[0] = 1 - .85 * t; yield
    off(); yield from s.play(Key(P(sink=1, hang=dict(skirt=dict(wave=2, far=1.06))), 3), Key(s.rest, 6, how='both')); s.calm = True
LOCK = dict(sink=4, head=(-1, 2), feet=((-6, 0), (6, 0)), hang=dict(blade=dict(turn=7)))
def take_shell(s):                                  # he shuts: nothing on him moves, only the ground gives way
    x = s.x; s.c.burst('spark', x + 7, s.y, 14, 9, 2.6, 0, 120, lift=1.4, life=14); s.p = P(**LOCK); s.calm = False; s.shut = 26; furrow(s.c, x - 2, s.y, 24)
    for i in range(11): t = (i + 1) / 11; s.x = x - 18 * (1 - (1 - t) ** 2); s.c.dust(s.x - 6, s.y, 2, -1) if i % 3 == 0 else None; yield
    yield from wait(9); yield from s.play(Key(P(sink=0, head=(1, 0), hang=dict(blade=dict(turn=-6))), 1)); yield from wait(4); yield from s.play(Key(s.rest, 2)); s.calm = True
def wrapped(s, turn, r=9.0):                       # the armoured one shut round himself: plates like tiles round a wheel, his blades its teeth; the light stays upper left
    T = TONES['shell', s.level]; out = {}; at = lambda a, d: (d * math.cos(math.radians(a + turn)), d * math.sin(math.radians(a + turn)))
    for x in range(-10, 11):
        for y in range(-10, 11):
            d = math.hypot(x, y); m = (math.degrees(math.atan2(y, x)) - turn - d * 7) % 90
            if d <= r: l = (x + y * 1.2) / r; out[x, y] = 'k' if m < 70 / max(2, d) and d > 2.4 else 'o' if d < 1.6 else T['skin'][0] if l < -.75 else 'p' if l < .35 else 'n'
    out = ink(out)
    for a in (0, 180): out.update(tentacle([at(a - 40, r - 1), at(a, r + .6), at(a + 40, r + 2.4), at(a + 62, r + 4.6)], 3.2, 1, 'ssu'))
    return {(x, y - round(r)): c for (x, y), c in out.items()}
def beetle(s, rock=0, arch=0, fold=1.0, kick=0):     # on his back: the plates a bowl under him, pale belly up, four thin limbs folded over it, the head hangs off
    l = s.level; T = TONES['shell', l]; out = {}; hump = lambda x: arch * max(0, math.cos(x / 11 * 1.5)); legs_ = {}
    for j, x in enumerate((-6, -2, 3, 7)):
        w = kick * math.sin(s.c.t * 1.1 + j * 2.1); y = -8 - hump(x); q = 1 if x > 0 else -1; legs_.update(tentacle([(x, y), (x + q * (2.5 + 3 * (1 - fold)) + w, y - 6), (x + q * (1.2 + 5 * (1 - fold)) - q * 1.5 * fold + w, y - 9 - (j % 2)), (x - q * 3.5 * fold + q * 6 * (1 - fold) + w * 1.5, y - 7 + 2 * fold - 3 * (1 - fold))], 2, 1, 'ypp' if j % 2 else 'ppn', T['tip'] if j % 2 else 'n'))
    for x in range(-12, 13):
        h = hump(x); lo = 8.6 * math.sqrt(max(0, 1 - (x / 12.4) ** 2)); top = -8 + round(1.5 * (x / 12) ** 2)
        for y in range(top, round(top + lo) + 1):
            k = y - top; out[x, y - round(h)] = ('s' if x < 5 else 'u') if k < 2 and (x + 12) % 4 else 'o' if k < 2 else 'k' if k == 2 or (x in (-4, 5) and k > 2) else T['skin'][0] if x + k < -5 else 'p' if x + k < 5 else 'n'
    blade = tentacle([(4, -3 - arch * .5), (11, 0), (17, -3), (20, -8)], 3.4, 1, 'ssu'); head_ = {q: c for q, c in alien.piece(_picked('shell', l, 'right')[0]['head'], {}, 0).items()}; mx, my = (min(x for x, _ in head_) + max(x for x, _ in head_)) // 2, (min(y for _, y in head_) + max(y for _, y in head_)) // 2
    head_ = ink(rot(Cell({(x - mx, y - my): c for (x, y), c in head_.items()}), -104 - 26 * (arch > 1)).px); head_ = {(x - 14, y - 5 + round(arch * .2)): c for (x, y), c in head_.items()}; px = {**blade, **legs_, **head_, **ink(out)}
    if rock: px = rot(Cell({(x, y + 9): c for (x, y), c in px.items()}), rock).px
    low = max(y for (x, y) in px); return {(x, y - low): c for (x, y), c in px.items()}
def hurl_shell(s):                                  # shuts to a wheel, rings on the ground, rolls open on his back like a dead beetle; lies; arches, clicks, and stands
    x = s.x; s.c.burst('spark', x + 7, s.y, 16, 14, 3, 0, 120, lift=1.6, life=16); s.p = P(**LOCK); s.calm = False; s.shut = 60; a = [0.0]; wheel = lambda m: wrapped(m, a[0]); yield; s.drawn = wheel
    for n, dx, h in ((11, 30, 17), (6, 11, 6)):
        x = s.x
        for i in range(n): t = (i + 1) / n; s.x = x - dx * t; s.lift = h * 4 * t * (1 - t); a[0] -= 33 if n > 6 else 24; yield
        s.lift = 0; stamp(s, .9 if n > 6 else .4, 10)
    x = s.x; furrow(s.c, x + 2, s.y, 13); k = [0.0, 0.0, .4, 0.0]; s.drawn = lambda m: beetle(m, *k); s.shade = 13
    for i in range(11): t = (i + 1) / 11; s.x = x - 9 * (1 - (1 - t) ** 2); k[0] = 17 * math.cos(i * .85) * (1 - t) ** 1.2; k[2] = lerp(.2, 1, min(1, t * 1.6)); yield
    k[0] = 0; yield from wait(4)
    for i in range(5): k[3] = 1.6; yield
    k[3] = 0; yield from wait(1)
    for i in range(6): k[1] = 7 * EASE['both']((i + 1) / 6); k[2] = 1; k[0] = (i % 2) * 2 - 1 if i > 2 else 0; yield
    s.drawn = wheel; a[0] = 60; stamp(s, .8, 10); s.shade = 9; s.shut = 0
    for i in range(7): t = (i + 1) / 7; s.lift = 22 * 4 * t * (1 - t) ** 1.0 * .98; a[0] += 40; yield
    s.drawn = None; s.lift = 0; stamp(s, .6); s.p = P(sink=5, lean=.08, feet=((-7, 0), (6, 0)), hang=dict(blade=dict(turn=-16))); yield from wait(3); s.p = P(sink=0, feet=((-4, 0), (4, 0)), hang=dict(blade=dict(turn=8))); yield from wait(5); yield from s.play(Key(P(head=(1, 0)), 1)); yield from wait(2); yield from s.play(Key(s.rest, 2)); s.calm = True
def take_deep(s):                                   # folds round the blow, then swings out as weed does
    x = s.x; bits(s.c, x + 6, s.y, 13, 'yybn', 9)
    for i in range(26):
        t = i / 25; w = math.exp(-i * .085); q = math.cos(i * .36) * w; go = min(1, (i + 1) / 2); s.x = x - 14 * (1 - (1 - t) ** 2.6); s.aim = (24 * q, 0); s.p = P(sink=3.5 * w * go, lean=.4 * q * go, head=(3 * q * go, 2 * w), feet=((-3 - 2 * w, 0), (3 + 2 * w, 0)), hang=dict(feelers=dict(wave=1.6, drag=2 * q), crest=dict(wave=1.4, drag=2.5 * q), fin=dict(turn=22 * q)), phase=i * .4); yield
    yield from s.play(Key(s.rest, 4, how='both')); s.calm = True
def hurl_deep(s):                                   # folds round the blow, streams away after it, lies poured out among his arms; the feet stand first, the back climbs after them, the head comes up last
    x = s.x; bits(s.c, x + 6, s.y, 15, 'yybn', 12); b = [0.0, 0.0]; s.spine = lambda h: b[0] + b[1] * min(1, h / 24) ** 1.3; arms_ = [((12, -17), (24, -5), 4, False), ((-28, -13), (27, 3), -3, False), ((-19, 4), (20, 7), 2, True), ((3, 7), (25, -1), 3, True), ((21, 5), (22, 3), 3, True)]; flow = [0.0, 1.0]      # each: its end on the grass, its end in the air, bow, before him; spread, length
    def lay(front):
        def d(sc, t):
            if not s.spine or flow[1] <= .08: return
            out = {}; r = s.spot((3, -15)); r = (r[0], r[1] - s.lift); r = (r[0], lerp(r[1], -2 if front else -7, flow[0] * flow[1]))
            if front: q = max(0, min(1, -r[0] / 14)); sc.flat(Cell({(x_, y_): 'g' for x_ in range(-18, 19) for y_ in range(-3, 5) if (x_ / (9 + 6 * q - min(3, s.lift * .15))) ** 2 + ((y_ - .5) / (2.6 + .6 * q)) ** 2 <= 1}), s.x - 12 * q, s.y)
            for j, (g, a, w, before) in enumerate(arms_):
                if before != front: continue
                e = (r[0] + lerp(a[0], g[0], flow[0]), lerp(r[1] + a[1], g[1], flow[0])); e = (lerp(r[0], e[0], flow[1]), lerp(r[1], e[1], flow[1])); out.update(tentacle(bowed(r, e, w, 2 * math.sin(t * .3 + j * 1.7)), 2.6, 1, 'bbn' if before else 'bnn', 'p'))
            sc.put(Cell(out, True), s.x, s.y + (1 if front else -1), shadow=False, z=s.z + .5)
        return d
    both = [lay(False), lay(True)]; s.c.each.append(both[1]); s.c.each.append(both[0])
    for i in range(22):
        t = (i + 1) / 22; s.x = x - 48 * (1 - (1 - t) ** 1.9); s.lift = 19 * math.sin(math.pi * t ** .62); b[0] = lerp(-10, -90, EASE['both'](min(1, t * 1.9))); b[1] = lerp(48, -14, EASE['both'](min(1, t * 1.7))) if t < .6 else lerp(-14, 0, (t - .6) / .4); flow[0] = EASE['both'](max(0, (t - .7) / .3)); s.shade = .1; s.p = P(hide=('feelers',), hang=dict(crest=dict(wave=1.5)), phase=i * .4, feet=((-2, 0), (3, -1.5 * math.sin(i * .5)))); yield
    s.lift = 0; aside(s, 'turf', 6, 1.2, 26)
    for i in range(8): q = math.exp(-i * .3) * math.sin(i * .9); b[1] = 9 * q - 3 * math.sin(i * .3); s.p = P(hide=('feelers',), hang=dict(crest=dict(wave=1)), phase=i * .3, feet=((-2, 0), (3, 0))); yield
    for i in range(22):
        u = EASE['both']((i + 1) / 22); s.spine = lambda h, u=u: -90 * EASE['both'](max(0, min(1, (h / 24 - (u * 1.75 - .75)) / .75))) + 8 * math.sin(u * math.pi) * (h < 14); flow[1] = 1 - EASE['into'](min(1, u * 1.1)); s.x += .28; s.p = P(sink=2 * math.sin(u * math.pi), hide=('feelers',), hang=dict(crest=dict(wave=1.6), fin=dict(turn=14 * math.sin(u * math.pi))), phase=i * .35, feet=((-3, 0), (3, 0))); yield
    s.spine = None; s.shade = 9; [s.c.each.remove(q) for q in both]
    for i in range(5): q = math.exp(-i * .28) * math.sin(i * .6 + .3); s.p = P(lean=.2 * q, head=(2 * q, 0), hang=dict(feelers=dict(wave=1.4, drag=2 * q), crest=dict(wave=1.2)), phase=i * .4); yield
    s.p = s.rest; s.calm = True
TAKE = dict(grey=take_grey, skirt=take_skirt, shell=take_shell, deep=take_deep); HURL = dict(grey=hurl_grey, skirt=hurl_skirt, shell=hurl_shell, deep=hurl_deep)
def struck(kind):
    def fn(level):
        c = Stage(); me = Body(c, 112, 66, kind, level); crab = Hitter(c, 150, 69); big = Hitter(c, 164, 52, True); done = [False]
        def hit(how, k):
            def land(): me.flash = 2; c.stop = max(c.stop, k); c.jolt = max(c.jolt, k); c.go(run(how))
            return land
        def run(how): yield from how(me); done[0] = True
        def go():
            yield from me.stand(3); crab.speed = 1.6; crab.way = lambda: (me.x + 19, 68); yield from until(lambda: crab.x < me.x + 21, 20); crab.way = None; big.speed = 1.75; big.way = lambda: (me.x + 25, 64); yield from crabs_blow(crab, hit(TAKE[kind], 1))
            crab.way = (150, 80); crab.speed = .9; yield from until(lambda: done[0], 40); yield from until(lambda: big.x < me.x + 30, 30); big.way = None; done[0] = False
            yield from bangers_blow(big, hit(HURL[kind], 1)); big.speed = crab.speed = .35; big.way = (big.x + 12, 60); crab.way = (118, 80); yield from until(lambda: done[0], 90); big.way = (164, 52); big.speed = 1.6; crab.speed = 1; crab.way = (150, 69); yield from me.stand(3); yield from me.go(112 - me.x, speed=3.8, run=True); yield from me.settle(5); crab.dir = big.dir = 'left'; crab.way = big.way = None; yield from me.stand(3)
        return c.film(go(), n=dict(grey=160, skirt=160, shell=160, deep=160)[kind])
    return fn
def until(fn, most):
    for _ in range(most):
        if fn(): return
        yield
# one body into the next. in each hand (or on the back, or the brow) a plain stand in for the weapon that calls it, g 0 to 1 how far it has grown
def grown(pts, g): way = curve(pts); return way[:max(2, round(len(way) * g))][::4] + [way[max(1, round(len(way) * g) - 1)]]
def w_plumb(s, l, g):
    w = s.c.t * .16; a = .35 + .14 * math.sin(w) + max(-.6, min(.6, s.soft * .09)); L = (7 + l) * g; x, y = 8 + math.sin(a) * L, -12 + math.cos(a) * L; px = {(round(8 + math.sin(a) * i), round(-12 + math.cos(a) * i)): 'y' if i % 3 else 'W' for i in range(round(L))}; r = (1.8 + .5 * l) * g
    for i in range(-5, 6):
        for j in range(-6, 7):
            h = r * (1.1 if j > 0 else .55 + (j + r * 1.5) / (r * 1.5) * .55) if r else 0
            if abs(i) <= h and -r * 1.5 <= j <= r * 1.2: px[round(x) + i, round(y + r * 1.2) + j] = ('k' if l == 3 else 'n') if i > h * .3 else 'W' if l > 1 and i == 0 and j % 4 else 'y' if i < -h * .3 else 'b'
    return {}, ink(px)
def w_arms(s, l, g):
    w = s.c.t * .16; T = TONES['skirt', l]; q = lambda k: math.sin(w + k) * 2; o = {}; u = {}
    if g > .05: u = tentacle(grown([(-2, -9), (-9, -9), (-14, -16 + q(0)), (-12 + q(1), -23 - l), (-7 + q(2), -23 - l + q(1))], g), 3.4, 1, T['limb'], T['tip'], 's' if l > 1 else None); o = tentacle(grown([(2, -8), (9, -8), (14, -14 + q(3)), (13 + q(4), -21 - l), (9 + q(5), -22 - l)], g), 3.4, 1, T['limb'], T['tip'], 's' if l > 1 else None)
    return u, o
def w_mantis(s, l, g):
    D = round(s.dy * .6); tw = 1.5 * (s.c.t % 23 in (9, 10, 13)); h = 2 * l; o = {}; u = {}
    if g > .05:
        for px, d, limb, blade in ((u, -5, 'nn', 'suu'), (o, 0, 'pn', 'ssu')):
            k = min(1, g * 2); e = (3 + d, D - 14 - (10 + h) * k); px.update(tentacle([(-2 + d * .4, D - 13), (-3 + d, D - 19 * k - 13 * (1 - k)), e], 2.4, 2.8, limb))
            if g > .4: px.update(tentacle(grown([e, (9 + d, e[1] + tw), (14 + d + l, e[1] + 6 + tw), (13 + d + l, e[1] + 12 + h * .6 + tw)], (g - .4) / .6), 4, .8, blade))
    return u, o
def w_lure(s, l, g):
    w = s.c.t * .16; q = math.sin(w) * 1.5 - s.soft * .4; o = {}
    if g > .05:
        X, Y = 20 * s.dx, s.dy; way = grown([(-2 + X, Y - 28), (4 + X, Y - 36 - l), (12 + X + q * .5, Y - 35), (15 + X + q, Y - 28)], g); o = tentacle(way, 1.8, 1, 'bn'); x, y = way[-1]; r = (1.3 + .5 * l) * g; b = r + .4 * (math.sin(w * 1.7) > .3)
        o.update(ink({(round(x) + i, round(y) + 2 + j): 'W' if math.hypot(i + .4, j + .4) < b * .62 else 's' if l > 1 and i + j < b else 'y' for i in range(-4, 5) for j in range(-4, 5) if math.hypot(i, j * .9) <= b}))
    return {}, o
ARMED = dict(grey=w_plumb, skirt=w_arms, shell=w_mantis, deep=w_lure); AT = dict(grey=(9, -6), skirt=(0, -9), shell=(0, -16), deep=(0, -29))
NEXT = dict(grey='skirt', skirt='shell', shell='deep', deep='grey')
class Changer(Body):
    def __init__(s, *a, **k): super().__init__(*a, **k); s.arm = 1; s.steps_ = 0; s.dx = s.dy = 0; s.under.append(lambda m: m.sits() or ARMED[m.kind](m, m.level, m.arm)[0]); s.over.append(lambda m: ARMED[m.kind](m, m.level, m.arm)[1])
    def sits(s): s.dx, s.dy = s.p.lean, s.p.sink + s.p.head[1]          # what grows on him goes down with him
    def body(s, kind, arm=1, sink=0, head=(0, 0), **k):       # px of him as that body now, walking on if he walks
        was = s.kind, s.arm, s.p, s.calm, s.mix; s.kind, s.arm, s.mix = kind, arm, None; g = GAIT[kind](s, s.steps_, s.steps_ * 1.4, 1, False) if s.steps_ else {}; g['sink'] = g.get('sink', 0) + sink; h = g.get('head', (0, 0)); g['head'] = (h[0] + head[0], h[1] + head[1]); g['lean'] = g.get('lean', 0) + k.pop('lean', 0); s.p = P(**{**g, **k}); s.calm = not s.steps_
        try: q = Alien.cell(s); return dict((q.flip() if s.f < 0 else q).px)
        finally: s.kind, s.arm, s.p, s.calm, s.mix = was
    def change(s, how, go=0, n=24):
        A, B = s.kind, NEXT[s.kind]; mem = {}; s.steps_ = 1 if go else 0; s.calm = True
        for i in range(n):
            s.x += go / n
            if go: s.steps_ += 1
            s.mix = lambda m, i=i: m.shown(how, A, B, i, mem); yield
        s.mix = None; s.kind = B; s.arm = 1; s.steps_ = 0
        if go: s.p = P(**GAIT[B](s, n, n * 1.4, 1, False)); s.calm = False; yield from s.settle(5)
        s.calm = True
    def shown(s, how, A, B, i, mem):
        if mem.get('i') != i: mem['i'] = i; mem['px'] = how(s, A, B, i, mem)
        q = Cell(mem['px'], True); return q.flip() if s.f < 0 else q
DULL = dict(W='y', y='b', b='n', i='p', r='w', s='u', o='r')         # the skin with nobody in it
def seam(y): return -1 + round(1.4 * math.sin(y * .55))
def shed(s, A, B, i, mem):                          # a: he splits down the middle and walks out of himself; the empty skin falls to both sides, crawls after him and is the weapon
    if i < 7:
        e = EASE['both']((i + 1) / 7); old = s.body(A, 1, sink=3 * e, head=(0, e)); new = s.body(B, 0, sink=3.5, head=(0, 1)); top = min(y for _, y in old); deep_ = top + (i + 1) / 6 * -top; w = .4 + i * .38; out = dict(old)
        for (x, y) in old:
            d = abs(x - seam(y))
            if y <= deep_ and d <= w * (1 - .6 * max(0, y - top) / max(1, deep_ - top)): out[x, y] = new.get((x, y), 'w' if (x + y) % 5 else 'n')
            elif y <= deep_ and d <= w + 1: out[x, y] = 'k'
            elif y <= deep_ and d <= w + 2 and i > 1 and out[x, y] != 'k': out[x, y] = TONES[A, s.level]['skin'][0]
        mem['old'], mem['x'] = old, s.x; return out
    t = (i - 6) / 9; off = (mem['x'] - s.x) * s.f; e = EASE['out'](min(1, (i - 6) / 12)); v = max(0, (i - 13) / 10); new = s.body(B, 0 if v <= .25 else min(1, (v - .25) / .7), sink=5 * (1 - e), head=(0, 3 * (1 - e))); back, front = {}, {}; anchor = AT[B]
    for side, lay in ((-1, back), (1, front)):
        half = {(x, y): c for (x, y), c in mem['old'].items() if (x < seam(y)) == (side < 0)}; u = EASE['into'](min(1, t * 1.05)) ** .7; a = side * 82 * u; foot = side * 4; flat = 1 - .45 * u
        px = rot(Cell({(x - foot, y): c for (x, y), c in half.items()}), a).px; low = max(y for _, y in px); px = {(round(x * (1 - .8 * v)) + foot, round((y - low) * flat * (1 - .75 * v)) + (1 if side > 0 else 0)): c for (x, y), c in px.items()}
        px = {(math.floor(.5 + x + off + (4 + 9 * min(1, t) if side > 0 else -3 * min(1, t)) * min(1, t * 2)), y): DULL.get(c, c) if u > .5 else c for (x, y), c in px.items()}
        px = {(x, y): c for (x, y), c in px.items() if c != 'k' or sum(px.get((x + a, y + b), 'k') != 'k' for a, b in alien.N4) > 1}
        if v < .8: (back if t > .55 else lay).update(ink(px))
        if v > .05:                                 # what is left of it creeps up on him
            x0 = foot + off + side * 9 * (1 - v); g = min(1, v * 1.7); r = max(0, v * 1.8 - .8); way = curve([(x0, -1), (lerp(x0, anchor[0], .4) + side * 5, -2), (anchor[0] + side * 6 * (1 - v), anchor[1] * .5), anchor]); way = way[round(len(way) * r):max(2, round(len(way) * g))]
            if len(way) > 5: (back if side < 0 else front).update(tentacle(way[::4] + [way[-1]], 3.4 * (1 - .4 * v), 1.4, TONES[A, s.level]['limb'], TONES[A, s.level]['tip']))
    return {**back, **new, **front}
WORN = dict(grey=('feelers', 'spur'), skirt=('skirt', 'collar'), shell=('blade',), deep=('fin', 'crest'))
def lumps(px):                                      # what hangs together, the biggest first
    left = set(px); out = []
    while left:
        todo = [left.pop()]; one = {}
        while todo:
            x, y = todo.pop(); one[x, y] = px[x, y]; near_ = {(x + a, y + b) for a in (-1, 0, 1) for b in (-1, 0, 1)} & left; left -= near_; todo += near_
        out.append(one)
    return sorted(out, key=len, reverse=True)
def dropped(s, px, up, vx, seed, n=18):             # a whole piece of him comes off: it falls, lies flat on the grass and is eaten from its rim
    mx = round(sum(x for x, _ in px) / len(px)); my = round(sum(y for _, y in px) / len(px)); px = {(x - mx, y - my): c for (x, y), c in px.items() if c != 'k'}; f = s.f; x0, y0, u0, t0 = s.x + f * mx, s.y + 1, up - my, s.c.t; low = max(y for _, y in px); fall = next(t for t in range(1, 60) if u0 + .9 * t - .16 * t * t <= 0)
    def d(sc, t):
        k = t - t0
        if k >= fall + n: return
        a = min(k, fall); lie = max(0, k - fall); h = max(0, u0 + .9 * a - .16 * a * a); flat = 1 - .5 * min(1, max(0, a - fall + 5) / 5); eat = max(0, (lie - 6) / (n - 6)); q = rot(Cell(dict(px)), vx * a * 9).px; o = {}
        for (x, y), c in q.items(): o[x, round(y * flat)] = DULL.get(c, c) if lie > 3 and (x + lie // 3) % 5 < lie // 6 else c
        rim = {p: min(math.hypot(p[0] * .8, p[1] * 1.6) / 12, 1) + .7 * soft(p[0], p[1], seed) for p in o}; o = {p: c for p, c in o.items() if rim[p] < 1.75 - 1.9 * eat}
        if len(o) < 12: return
        sc.put(Cell(ink(o), True), x0 + f * vx * a, y0 - (6 if lie else 0), lift=h - (4 if lie else 0), shadow=not lie, z=-1 if lie else 1)
    s.c.each.append(d)
def knot(s, A, B, turn, k, r=8.4):                   # him curled round himself in the air: three limbs of his wound round, one after another the next body's
    out = {}; l = s.level; cloth = dict(grey='ppw', skirt='rrw', shell='ssu', deep='ppw')
    for x in range(-11, 12):
        for y in range(-11, 12):
            d = math.hypot(x, y * 1.05); a = (math.degrees(math.atan2(y, x)) - turn + d * 13) % 360; j = int(a // 72); m = a % 72; kd = B if a < k * 372 else A; R = r + 1.5 * (m / 72)
            if d > R: continue
            T = cloth[kd] if j % 2 else TONES[kd, l]['skin']; g = (x + y * 1.3) / r + (m / 72 - .5) * .9; out[x, y] = 'k' if m < 90 / max(3, d) and d > 1.5 else T[0 if g < -.45 else 1 if g < .55 else 2]
    return out
def somersault(s, A, B, i, mem):                    # b: he changes in the leap: his limbs fling him up, he curls to a knot and turns over once, what he wore comes off and falls; the limbs that catch him are the next one's
    l = s.level; w = ARMED[B](s, l, max(0, min(1, (i - 15) / 7))); T = lambda kd: TONES[kd, l]; back = {}; front = {}; high = 13 + 2 * l; spots = ((-13, 1), (-6, 3), (5, 3), (12, 0))
    if 3 < i < 20: t = (i - 3) / 16; s.lift = high * 4 * t * (1 - t)
    else: s.lift = 0
    if i < 4: e = EASE['out']((i + 1) / 4); px = s.body(A, 1 - i / 5, sink=5.5 * e, head=(0, 2 * e)); g = e
    elif i < 8: e = (i - 3) / 4; px = s.body(A, 0, sink=5 * e, head=(-1 * e, 6 * e), lean=.3 * e, hide=WORN[A] if i > 5 else ()); g = 1 if i < 7 else .6
    elif i < 16: g = 0
    elif i < 20: e = (20 - i) / 4; px = s.body(B, 0, sink=5 * e, head=(0, 6 * e), hide=WORN[B] if i < 18 else ()); g = 1
    else: e = 1 - EASE['both']((i - 19) / 4); px = s.body(B, 0, sink=5.5 * e, head=(0, 2 * e)); g = e if i < 23 else 0
    if i == 6 and mem.get('off') != i: mem['off'] = i; s.p = P(sink=2); keep = s.kind; s.kind = A; q = alone(s, *WORN[A]); s.kind = keep; [dropped(s, one, s.lift, -1.0 + .25 * j, 7 + j) for j, one in enumerate(lumps({p: c for p, c in q.items() if c != 'k'})) if len(one) > 12]; aside(s, 'turf', 8, 1.5, 12)
    if 8 <= i < 16:
        k = EASE['both'](max(0, min(1, (i - 8.5) / 5))); px = {(x, y - 12): c for (x, y), c in ink(knot(s, A, B, 45 * (i - 8) * 1.1, k, 9.6 if i in (8, 15) else 8.4)).items()}
        kd, reach_ = (A, max(0, 1 - (i - 7) / 3)) if i < 11 else (B, max(0, (i - 12) / 3)); lag = -1 if i < 11 else 1
        if reach_ > .1: [back.update(tentacle(bowed((0, -11), (lerp(0, x * .9 + lag * -2, reach_), lerp(-11, y + s.lift * (.7 if i < 11 else .9), reach_)), 4 * (-1) ** j), 3.2, 1, T(kd)['limb'], T(kd)['tip'])) for j, (x, y) in enumerate(spots)]
    elif g > .05: [(front if y > 2 and i < 4 else back).update(tentacle(bowed((x * .15, -8 + 3 * g), (lerp(x * .4, x, g), lerp(-3, y + s.lift, g)), -4 if x < 0 else 4), 3.2, 1, T(A if i < 8 else B)['limb'], T(A if i < 8 else B)['tip'])) for x, y in spots]
    if i == 20 and mem.get('land') != i: mem['land'] = i; aside(s, 'turf', 10, 1.5, 13)
    return {**w[0], **back, **px, **front, **(w[1] if i > 15 else {})}
LEAF = dict(grey='ppw', skirt='rrw', shell='ypn', deep='bbn'); GLOW = dict(grey='yW', skirt='so', shell='so', deep='Wi'); HANGS = ('feelers', 'spur', 'skirt', 'blade', 'fin', 'collar')
# what each body folds over itself: way as it hangs (from its root), thick; way as it is shut, thick; colours, tip, spines, before him. Given for his right side, the left mirrors it
def folds(kind, l):
    T = TONES[kind, l]
    if kind == 'grey': F = [(((1, -15), (3, -12), (4, -8), (4, -5)), 4, ((1, 1), (6, -8), (4, -18), (1, -27)), 9.5, 'ppw', T['tip'], None, True), (((2, -15), (7, -13), (9, -9), (9, -4)), 5, ((4, 1), (11, -9), (7, -21), (11, -33)), 10, 'ppw', T['tip'], None, l > 2)] + ([(((3, -14), (6, -15), (9, -17), (11, -20)), 3, ((10, -8), (9, -13), (4, -15), (-2, -15)), 3.4, 'ssu', None, None, True)] if l > 1 else [])
    elif kind == 'skirt': F = [(((2, -8), (6, -6), (9, -3), (11, 0)), 3.6, ((7, 0), (11, -9), (0, -16), (-9, -21)), 6, T['limb'], T['tip'], 's' if l > 1 else None, True), (((1, -8), (3, -5), (4, -2), (5, 0)), 3.6, ((2, 1), (-9, -5), (-2, -12), (10, -17)), 6, T['limb'], T['tip'], None, True)] + ([(((3, -9), (8, -8), (12, -5), (15, -1)), 3.4, ((8, -2), (13, -12), (7, -21), (12, -27)), 5, T['limb'], T['tip'], 'o' if l > 2 else 's', False)] if l > 1 else [])
    elif kind == 'shell': F = [(((0, -15), (4, -12), (5, -8), (3, -4)), 6, ((3, 1), (8, -7), (8, -18), (0, -29)), 13, T['skin'], None, None, True)] + ([(((5, -6), (8, -10), (10, -15), (11, -19)), 3, ((8, 0), (14, -9), (14, -20), (8, -31)), 4, 'ssu', None, None, True)] if l > 1 else []) + ([(((4, -14), (7, -15), (9, -17), (10, -19)), 2.6, ((11, -5), (17, -10), (18, -16), (15, -22)), 3.6, 'ssu', 'o', None, False)] if l > 2 else [])
    else: F = [(((4, -10), (9, -10), (11, -8), (13, -6)), 6, ((3, 1), (8, -9), (7, -21), (0, -34)), 11, 'ppw', 'i', 'n', True), (((4, -14), (6, -10), (6, -6), (5, -2)), 3, ((8, -3), (4, -9), (-4, -12), (-9, -18)), 3.4, T['limb'], 'p', 'W' if l > 2 else None, True)] + ([(((5, -11), (10, -13), (13, -13), (16, -12)), 5, ((5, 0), (13, -8), (13, -17), (16, -25)), 7, 'ppw', 'i', 'n', False)] if l > 1 else [])
    return [f for f in F]
def fold(f, side, o, tall):                         # one of them, o 1 as it hangs, 0 shut: it swings out and up round its root, the root goes down to his feet
    H, wh, U, wu, tones, tip, spine, _ = f; m = lambda q: (side * q[0], q[1]); U = [(x, y * tall) for x, y in U]; r = (lerp(U[0][0], H[0][0], o), lerp(U[0][1], H[0][1], o)); pts = [m(r)]
    for h, u in zip(H[1:], U[1:]):
        a, b = math.atan2(h[0] - H[0][0], h[1] - H[0][1]), math.atan2(u[0] - U[0][0], u[1] - U[0][1]); b += math.tau if b < -.9 and a > -.9 else 0; k = lerp(b, a, o); d = lerp(math.dist(u, U[0]), math.dist(h, H[0]), o); pts.append(m((r[0] + d * math.sin(k), r[1] + d * math.cos(k))))
    way = curve(pts); N = len(way); px = {}; w0 = lerp(wu, wh, o ** .7)
    for i, (x, y) in enumerate(way):
        k = i / (N - 1); a, b = way[max(0, i - 2)], way[min(N - 1, i + 2)]; d = math.dist(a, b) or 1; ux, uy = -(b[1] - a[1]) / d, (b[0] - a[0]) / d; w = max(1, w0 * (min(1, .72 + k * 1.1) if w0 > 5 else 1) * (1 - max(0, k - .35) / .65 * .88) ** .8)
        if uy + ux * .6 < 0: ux, uy = -ux, -uy
        q = -w / 2
        while q <= w / 2:
            px[math.floor(x + ux * q + .5), math.floor(y + uy * q + .5)] = tip if tip and k > .87 else spine if spine and i % 9 < 1.3 and w > 3 and (spine in 'nw' or q > w / 4) else tones[min(len(tones) - 1, int((q + w / 2) / w * len(tones)))]; q += .5
    return ink(px)
def shut(kind, l, o, tall=1.0, late=0.0):           # all of them, behind and before him
    back, front = {}, {}; F = folds(kind, l)
    for n, f in sorted(enumerate(F), key=lambda q: -q[0]):
        for side in (-1, 1): (front if f[-1] else back).update(fold(f, side, max(0, min(1, o + late * (n + (side > 0) * .5))) if 0 < o < 1 else o, tall))
    return back, front
def bud(s, A, B, i, mem):                           # c: what hangs on him swings out and up and shuts over him, the bundle turns once, and what opens again is the cape, the arms, the plates, the fins of the next one
    l = s.level; tall = (.86, 1, 1.12)[l - 1]; w = ARMED[B](s, l, max(0, min(1, (i - 16) / 7)))
    if i < 9: o = 1 - EASE['both']((i + 1) / 9.5); e = 1 - o; back, front = shut(A, l, o, tall, .12); return {**back, **s.body(A, max(0, 1 - i / 4), sink=6 * e, head=(0, 5 * e), hide=HANGS), **front}
    if i >= 13: o = EASE['both'](min(1, (i - 12) / 9.5)); e = 1 - EASE['out'](min(1, (i - 12) / 9)); back, front = shut(B, l, o, tall, .1); back, front = (back, front) if i < 22 else ({}, {}); px = s.body(B, 0, sink=6 * e, head=(0, 5 * e), hide=HANGS if i < 22 else ())
    else:
        cut = (9, 1, -7, -20)[i - 9]; out = {}
        for kind, here in ((A, lambda x: x < cut), (B, lambda x: x >= cut)): core = {(x, y): 'n' for x in range(-8, 9) for y in range(-18, 1) if (x / 8) ** 2 + ((y + 8) / 10) ** 2 < 1 or kind in ('shell', 'deep') and (x / 4) ** 2 + ((y / tall + 14) / 11.5) ** 2 < 1}; b, f = shut(kind, l, 0, tall); out.update({q: c for q, c in {**b, **core, **f}.items() if here(q[0])})
        for y in range(-44, -15):                   # no sliver of a tip along the cut
            for way in (-1, 1):
                run = []; x = cut - 1 if way < 0 else cut
                while (x, y) in out: run.append((x, y)); x += way
                if len(run) < 6: [out.pop(q) for q in run]
        out = lumps(out)[0]
        for (x, y) in list(out):
            if x == cut + round(1.4 * math.sin(y * .3)): out[x, y] = 'k'
            elif l > 1 and x == cut + 1 + round(1.4 * math.sin(y * .3)) and out[x, y] != 'k': out[x, y] = GLOW[B][0] if l == 3 or y % 5 < 2 else out[x, y]
        return ink({q: c for q, c in out.items()})
    if i == 14 and mem.get('open') != i and l > 1: mem['open'] = i; aside(s, LEAF[A], (0, 0, 6, 12)[l], 1.6, 18, lift=2.2); aside(s, 'turf', 6, 1.4, 18)
    return {**w[0], **back, **px, **front, **w[1]}
def swap(how):
    def fn(level):
        c = Stage(); me = Changer(c, 58, 66, 'grey', level)
        def go():
            yield from me.stand(8); yield from me.change(how, 36); yield from me.stand(13); yield from me.change(how); yield from me.stand(16); me.turn('left'); yield from me.stand(3); yield from me.change(how, -36); yield from me.stand(12); me.turn('right'); yield from me.stand(5); yield from me.change(how); yield from me.stand(16)
        return c.film(go(), n=184)
    return fn
SCENES = {f'{k}_{n}': f(k) for n, f in (('sides', sides), ('moves', moves), ('struck', struck)) for k in alien.KINDS}; LEVELS = {f'{k}_struck': (2,) for k in alien.KINDS}
SCENES.update(swap_a=swap(shed), swap_b=swap(somersault), swap_c=swap(bud)); LEVELS.update(swap_a=(2,), swap_b=(2,))
