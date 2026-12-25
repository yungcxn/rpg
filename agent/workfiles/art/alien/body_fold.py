# body_fold.py: the Draper, tall and still as a duellist (parts fold1..3, drawn by draw/fold.py): here he leans, sinks, glides, lunges, reaches and folds himself away.
# at rest each part is its px; his sheet hangs, trails and streams by his own speed; the pleats of level 3 shut to one blade when he moves and snap open as he strikes
import copy, functools, importlib.util, math, os
import alien, scene
from scene import P, Key, EASE, lerp, Cell, ink, rot, curve
_s = importlib.util.spec_from_file_location('fold_drawn', os.path.join(alien.MINE, 'draw', 'fold.py')); D = importlib.util.module_from_spec(_s); _s.loader.exec_module(D)
KIND = 'fold'; CX, FEET = alien.CX, alien.FEET
for l in (1, 2, 3): alien.TONES[KIND, l] = dict(arm='bnn', leg='bnn', limb='nnk', tip='s', skin='bnn')
scene.REST[KIND] = P()
ST = dict(t=0, drag=0.0, sheet=True, wide=1.0, back=None, ends=None, hip=None, pleat=None)      # time; his speed in px of trail; is the sheet still a sheet; how far the pleats stand open; what is drawn behind him; the learnt shapes shut at his hip, and as one pleat more in his fan
def own(px): return {(x - CX, y - FEET): c for (x, y), c in px.items()}
@functools.lru_cache(maxsize=None)
def drawn(level, f): return alien.read(f'{alien.MINE}/parts/{KIND}{level}_{f}.txt')
_picked, _cell, _arm, _legs = alien.picked, alien.cell, alien.arm, alien.legs
alien.picked = lambda kind, level, f: drawn(level, 'down' if f == 'up' else f) if kind == KIND else _picked(kind, level, f)
SH = dict(right=((-4.5, -18), (0, -17.5)), down=((-4.5, -15.5), (3.5, -16)))
HAND = dict(right={1: ((-9, -8), (11, -17)), 2: ((-16, -10), (11, -19)), 3: ((-11, -13), (6, -14))}, down={1: ((-8, -5), (14, -15)), 2: ((-16, -8), (12, -17)), 3: ((-9, -11), (9, -12))})      # near, far, as drawn
BEHIND = (-6, -12)                                    # the free arm folded on his back
def go_(p, f): k = p.lean if f == 'right' else 0; return lambda y: (-(y + 12) * k * .85 if y < -12 else 0, p.sink)
@functools.lru_cache(maxsize=4096)
def _limb(f, a, h, which, elbow):                    # long and lean: shoulder, elbow, four long fingers
    far = which and f == 'right'; px = {}; m = max(13.5, math.dist(a, h) * 1.03); e = alien.joint(a, h, m * .47, m * .53, elbow); T = 'nn' if far else 'bn'
    alien.line(px, a, e, 2.6, T + 'k' if not far else 'nnk'); alien.line(px, e, h, 2, T); d = math.dist(e, h) or 1; u, v = (h[0] - e[0]) / d, (h[1] - e[1]) / d
    for z, r, c in ((-1.8, 3.4, T[0]), (0, 4.6, 'n'), (1.8, 3.6, 'n')):
        for j in range(1, 10): k = j / 9; px[math.floor(h[0] + u * r * k - v * z * min(1, k * 1.7) + .5), math.floor(h[1] + v * r * k + u * z * min(1, k * 1.7) + .5)] = c
    px[math.floor(h[0] + .5), math.floor(h[1] + .5)] = T[0]; return ink(px)
def shoulder(p, f, which): g = 'right' if f == 'right' else 'down'; a = SH[g][which]; dx, dy = go_(p, f)(a[1]); return ((-1 if f == 'up' else 1) * (a[0] + dx), a[1] + dy)
def arm(kind, level, f, hand, which, p):
    if kind != KIND: return _arm(kind, level, f, hand, which, p)
    g = 'right' if f == 'right' else 'down'; a = shoulder(p, f, which); h = alien.reach(a, hand, 18); r = lambda v: (round(v[0] * 2) / 2, round(v[1] * 2) / 2); el = p.elbow if f == 'right' else (1 if (which == 0) == (g == 'down') else -1)
    if f == 'right' and h[0] < a[0] - 3: el = 1
    return dict(_limb(g, r(a), r(h), which, el)), (math.floor(h[0] + .5), math.floor(h[1] + .5))
alien.arm = arm
@functools.lru_cache(maxsize=4096)
def _leg(g, n, x, y, sink):
    hip = ((-4, -12 + sink), (-1, -12 + sink))[n] if g == 'right' else ((-3, -12 + sink), (2, -12 + sink))[n]; up = max(0, -y); ank = (x - .3 - up * .25 * (g == 'right'), y - 1); kn = alien.joint(hip, ank, 6.5, 6.3, -1 if g == 'right' else (-.3 if n else .3)); px = {}; T = 'nnk' if n and g == 'right' else 'bnn'
    alien.line(px, hip, kn, 3, T); alien.line(px, kn, ank, 2, T[:2]); fx, fy = round(x), round(y)
    for i in range(-1, 3 if g == 'right' else 2): px[fx + i, fy + (i > 0 and up > 1.2) + (i > 1 and up > 1.2)] = 'n'
    return ink(px)
def legs(kind, level, f, feet, sink):
    if kind != KIND: return _legs(kind, level, f, feet, sink)
    g = 'right' if f == 'right' else 'down'; r = lambda v: round(v * 2) / 2; return [dict(_leg(g, n, r(feet[n][0]), r(feet[n][1]), r(sink))) for n in (1, 0)]
alien.legs = legs
def back_of(px):                                     # from behind: the skull alone, its keel lit
    xs = [x for x, _ in px]; m = (min(xs) + max(xs)) / 2; return {(x, y): 'k' if c == 'k' and x in (min(xs), max(xs)) else 'b' if x < m - 1 else 'n' if x < m + 2.5 else 'k' for (x, y), c in px.items()}
def folds(way, w0, w1, t=0, turn=(.45,), flip=False, tones=('nk', 'so')):
    """a length of his sheet along a way of points, w0 to w1 px wide: one side to us, turned over at the places turn (0..1), narrow where it turns; two planes, straight across"""
    W = curve(way); n = len(W); px = {}
    for i, (x, y) in enumerate(W):
        k = i / max(1, n - 1); a, b = W[max(0, i - 3)], W[min(n - 1, i + 3)]; d = math.dist(a, b) or 1; ux, uy = -(b[1] - a[1]) / d, (b[0] - a[0]) / d
        if uy < 0 or uy == 0 and ux < 0: ux, uy = -ux, -uy
        s = (sum(k > q for q in turn) + flip) % 2; near_ = min([1] + [abs(k - q) / .13 for q in turn]); w = lerp(w0, w1, k) * (.35 + .65 * min(1, near_)); q = -w / 2
        while q <= w / 2: px[math.floor(x + ux * q + .5), math.floor(y + uy * q + .5)] = tones[s][q > w * .08]; q += .5
    return px
def trail(level, p, f, d, t):                        # level 2 on the move: the end that lay on the grass still falls from his hand, its hem a little behind him
    h = HAND['right'][2][0]; g = go_(p, f); a = g(h[1]); h = (h[0] + a[0], h[1] + a[1]); k = min(1, abs(d) / 6); L = 12 + 6 * k; w = math.sin(t * .35) * 2 * k
    return own({(x + CX, y + FEET): c for (x, y), c in folds([h, (h[0] - 1 - 2 * k, h[1] * .55), (h[0] - 2 - L * .4 * k + w, lerp(-1, -4, k))], 4, 6, t, (.78,), False).items()})
def cell(kind, level, f, p, held=None, off=None, under=None, over=None):
    if kind != KIND: return _cell(kind, level, f, p, held, off, under, over)
    st = ST; t = st['t']; g = 'right' if f == 'right' else 'down'; P_, B, L = drawn(level, g); i = p.i % 8; go = go_(p, f); out = dict(under or {}); still = abs(p.sink) < .05 and abs(p.lean) < .02; d = st['drag']; H = HAND[g][level]; own_ = {}; hands = []; at_ = {}; sheet = st['sheet']
    asdrawn = lambda w, h: h is None or f != 'up' and math.dist(h, H[w]) < .7 or f == 'up' and any(math.dist(h, q[level][w]) < .7 for q in HAND.values())
    for which, hand, thing in ((1, p.far, off), (0, p.near, held)):
        if asdrawn(which, hand): continue
        limb, at = alien.arm(kind, level, f, hand, which, p); h = dict(limb); h.update(thing(at) if thing else {}); h.update({q: c for q, c in limb.items() if math.dist(q, at) < 2.4 and c != 'k'}); hands.append((which, h)); at_[which] = at
    gone = {w for w, _ in hands}
    if st['back'] and f != 'up': own_.update(st['back'](p, f))
    for w, h in hands:
        if (f == 'right' and w == 1) or f == 'up': own_.update(h)
    stepping = bool(p.feet) or abs(p.sink) > .9; shear = lambda px: {(x + round(go(y)[0]), y + round(go(y)[1])): c for (x, y), c in px.items()}
    for n, q in sorted(P_.items(), key=lambda v: v[1]['z']):
        if n in p.hide or n == 'arm' and 0 in gone or n == 'armfar' and 1 in gone: continue
        dx, dy = alien.shifted(P_, B, n, i); px = alien.moved(alien.piece(q, L, i), dx, dy)
        if n in ('legs', 'legfar'):
            if stepping: n == 'legs' and [own_.update(l) for l in alien.legs(kind, level, f, p.feet or alien.LEGS_AT, p.sink)]
            else: own_.update(px)
            continue
        if n.startswith('sheet'):                    # the matador's cloth: it lags, swings, streams
            if not sheet or 1 in gone and not st.get('cloth'): continue
            if n != 'sheeta' and (abs(d) > .4 or not still): continue
            if abs(d) > 3:                           # he runs: a banner from the hand ahead back past his hip
                h = H[1]; a = go(h[1]); h = (h[0] + a[0], h[1] + a[1]); k = min(1, (abs(d) - 3) / 3); w = math.sin(t * .42); own_ = {**folds([h, (h[0] - 11, h[1] + 5 + w), (h[0] - 25, h[1] + 5 - 1.8 * w), (h[0] - 30 - 9 * k, h[1] + 6 - 4 * k + 2 * w)], 4, 5, t, (.42, .8)), **own_}; continue
            if abs(d) > .4 or not still or 1 in gone:
                px = {}; [px.update(alien.moved(alien.piece(P_[m], L, i), 0, 0)) for m in ('sheeta', 'sheetb', 'sheetc') if m in P_]; r = (H[1][0], H[1][1] + 1); at = go(H[1][1]) if 1 not in at_ else (at_[1][0] - H[1][0], at_[1][1] - H[1][1]); px = alien.warp(px, r, max(-8, min(66, -d * 8)), 1.0, .8 * min(1, abs(d) / 3), t * .5, d * .25); px = alien.moved(px, at[0], at[1])
            own_.update(px if still and not d else ink(px)); continue
        if n in ('stole', 'train', 'tip'):
            if not sheet or 1 in gone: continue
            if n == 'stole': own_.update(shear(px)); continue
            if abs(d) > .4 or not still: n == 'train' and own_.update(trail(level, p, f, d, t))
            else: own_.update(px)
            continue
        if n == 'fan':
            if 'fan' in p.hide or st.get('nofan'): continue
            w = st['wide']
            if w < .97 or w > 1 or not still or f == 'up' or 0 in gone:
                r = go(-12); cx, cy = ((19, 34) if g == 'right' else (20, 36)); m = {}
                on = 24 * (0 in gone)                # both hands are wanted: they stand out of his back by themselves
                if on: cx, cy = (27, 30) if g == 'right' else (28, 32); r = go(-16)
                q = own(D.pleats(cx, cy, w, 100 + on + 58 * min(1, abs(d) / 6) + 12 * (1 - w), [(a + on, *v) for a, *v in D.PLEATS])); px = alien.moved({k: L[c][i] if c in L else c for k, c in q.items()}, *r)
                if on and st.get('pleat'): px.update(st['pleat']((cx - CX + r[0], cy - FEET + r[1]), w))
            own_.update(px if still and not d else ink(px)); continue
        if n == 'head':
            if f == 'up': px = back_of(px)
            a, b = go(-23); a += p.head[0]; b += p.head[1]; px = {(x + round(a), y + round(b)): c for (x, y), c in px.items()}
            if p.tilt: m = (round(-2 + a), round(-23 + b)); px = {(x + m[0], y + m[1]): c for (x, y), c in rot(Cell({(x - m[0], y - m[1]): c for (x, y), c in px.items()}), p.tilt).px.items()}
            if abs(p.head[0]) > 1 or p.head[1] < -1: nk = {}; s0 = go(-20); alien.line(nk, (-3 + s0[0], -20 + s0[1]), (-2 + a, -24 + b), 3, 'bnk'); own_.update(ink(nk))
            head_ = dict(px); own_.update(px); continue
        own_.update(shear(px))
    if st.get('hip'): own_.update({q: c for q, c in st['hip'](p, f).items() if q not in head_})
    if f == 'up': own_ = {(-x, y): c for (x, y), c in own_.items()}
    out.update(ink(own_))
    for w, h in hands:
        if not ((f == 'right' and w == 1) or f == 'up'): out.update(h)
    if over: out.update(over)
    if f != 'up' and (hands or over): out.update(ink(head_))             # nothing ever before his face
    st['head'] = set(head_); return Cell(out, True)
alien.cell = cell
def clear(px, me, dx=0, dy=0):                       # px round his feet on the screen, without those that would touch his head
    H = ST.get('head') or (); u = round(me.lift); return {(x, y): c for (x, y), c in px.items() if not any(((x + round(dx)) * me.f + a, y + round(dy) + u + b) in H for a, b in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)))}
_live = scene.Alien.live
def live(s):
    p = _live(s)
    if s.kind == KIND:
        m = getattr(s.c, 'metal', None); p.i = s.c.t // 6 if s.calm else p.i; d = max(-8, min(8, s.soft)) if abs(s.soft) > .45 else 0; w = getattr(s, 'wide_', 1.0)
        if getattr(s, 'widet', -1) != s.c.t: s.widet = s.c.t; to = 1.12 if s.smearing else 0 if abs(d) > 1.2 or p.feet else 1; s.wide_ = w + (to - w) * (.6 if to > 1 else .4 if to < w else .34); s.wide_ = 1 if abs(s.wide_ - 1) < .03 else s.wide_
        ST.update(t=s.c.t, drag=d, wide=s.wide_, sheet=m is None or not m.hide and not m.know and m.name in HOMES, cloth=s.level == 1 and m is not None and m.k > m.n * .3, nofan=abs(getattr(s, 'lash', 0)) > .12, back=getattr(s, 'back_', None), hip=getattr(s, 'hip_', None), pleat=getattr(s, 'pleat_', None))
    return p
HOMES = ('leaf', 'quick', 'one', 'fan', 'crown')
scene.Alien.live = live
# ---- how he goes: head and hands stay on one line as if a glass stood on him, long legs set one before the other; he runs as a fencer lunges, stride on stride, the sheet a banner behind
def gait(s, n, q, k, run):
    side = s.side_ == 'right'
    if run:
        w = q * math.tau / 44; a, b = math.sin(w), math.cos(w); r = 10; return dict(sink=(2.4 + 1.2 * abs(a)) * k, lean=.5 * k, head=(1.5 * k, 2 * k), feet=((-2 + (r * -a) * k, -4 * max(0, b) * k), (2 + (r * a) * k, -4 * max(0, -b) * k)) if side else ((-3, -3 * max(0, a)), (3, -3 * max(0, -a))))
    w = q * math.tau / 27; a, b = math.sin(w), math.cos(w); r = 5.4; return dict(sink=(.5 + .9 * abs(a)) * k, lean=.07 * k, head=(0, -.5 * abs(a) * k), feet=((-2 - r * a * k, -2.6 * max(0, b) * k), (2 + r * a * k, -2.6 * max(0, -b) * k)) if side else ((-3, -2 * max(0, a)), (3, -2 * max(0, -a))))
scene.GAIT[KIND] = gait
sheet = D.sheet
DART = (((-15, -7), (13, 0), (-13, -1), 'n'), ((-15, -7), (13, 0), (-11, -10), 's'), ((-13, -1), (13, 0), (-9, 4), 'k'), ((-13, -1), (13, 0), (-15, -3), 'o'))      # folded paper that flies: two wings, its keel, gold where the far wing shows its inside
def dart(k, roll=0.0):                               # k 0 a flat square before him, 1 the dart; roll turns it over, its gold side up
    c = math.cos(roll); return ink(sheet(*[tuple((x * lerp(.5, 1, k), y * lerp(2.1, 1, k) * (abs(c) * .8 + .2)) for x, y in P_) + ({'n': 's', 's': 'n', 'k': 'o', 'o': 'k'}[l] if c < 0 else l,) for *P_, l in DART]))

def leap(s, dx, v=(1, 0)):                           # his roll: the sheet goes over him and is folded, twice; a dart of black and gold flies low over the grass, his face at its nose; it opens and he stands there
    x0, y0 = s.x, s.y; m = getattr(s.c, 'metal', None); s.calm = False; was = s.p; yield from s.play(Key(P(sink=5, lean=.2, near=(6, -20), far=(9, -18), feet=((-5, 0), (3, 0))), 4, -3, 'both')); s.c.dust(s.x, s.y, 7, s.f); x0 = s.x; st = dict(k=0.0, r=0.0)
    P_, B, L = drawn(s.level, 'right'); H = alien.piece(P_['head'], L, 0); top = 30; face = {(x, y + 26): c for (x, y), c in H.items() if x > -6}
    def d(sc, t): q = dart(st['k'], st['r']); px = {**{(x - 6, y - 9): c for (x, y), c in q.items()}, **ink({(x + 7, y - 10): c for (x, y), c in face.items()})}; r = 10; sc.flat(Cell({(x, y): 'g' for x in range(-14, 15) for y in range(-2, 4) if (x / r) ** 2 + ((y - .5) / 2.6) ** 2 <= 1}), s.x, s.y); sc.put(Cell({(x * s.f, y): c for (x, y), c in px.items()}, True), s.x, s.y, lift=s.lift, shadow=False, z=1)
    s.hidden = True; s.c.each.append(d); n = 10
    for i in range(n):
        t = (i + 1) / n; e = 1 - (1 - t) ** 1.6; s.x, s.y = x0 + (dx + 3) * e * v[0] * s.f, y0 + dx * e * v[1]; s.lift = 7 * math.sin(math.pi * t ** .8); st['k'] = min(1, (i + 1) / 3, (n - i) / 3); st['r'] = math.pi * EASE['both'](max(0, min(1, (t - .25) / .5))); i % 3 == 0 and s.c.burst('turf', s.x - 8 * s.f, s.y, 0, 2, 1.6, 180 if s.f > 0 else 0, 60, lift=1, shape='leaf', rest=14, glow=False); m and m.way.clear(); m and i % 3 == 1 and m.shed(s.x - 14 * s.f, s.y, 8 + s.lift, -.4 * s.f, 0, .5); yield
    s.c.each.remove(d); s.hidden = False; s.lift = 0; s.c.dust(s.x, s.y, 6, -s.f); m and m.way.clear(); s.wide_ = 1.12; s.p = P(sink=5, lean=.3, feet=((-8, 0), (6, 0))); yield; yield; yield from s.play(Key(P(sink=3, lean=.05, feet=((-6, 0), (5, 0))), 3), Key(s.rest, 6, how='both')); s.p = s.rest; s.calm = True
scene.LEAP[KIND] = leap
