# was_foe.py: what he went through is only what was left of it, and it does not know it yet. hollow() a foe's px in the level's matter, still and as it goes:
# 1 dust in its own colours, a claw gone, its back running off | 2 blue strips wound round nothing, a loose end | 3 pale, its shadow is not under it | big: torn open, its back half in rags
import was_hit
from was_hit import *
LIGHTER = dict(k='n', n='b', b='y', y='W', W='W', w='u', u='s', o='s', e='s', r='o', s='W', g='l', i='s')
DULL = dict(o='g', s='l', e='g', i='g', r='g', u='k', W='b', y='b', b='n')      # turf that still stands as a crab: in browns it was a dung heap, in yellows a roast chicken
def spans(q):
    a, b = {}, {}
    for x, y in q: a[y] = min(x, a.get(y, 99)); b[y] = max(x, b.get(y, -99))
    return a, b
def hollow(q, kind, f=1, k=0.0, seed=1, t=0, arm=None):
    """q the foe's px, f where it looks (1 right), k 0 it stands .. 1 gone"""
    q = {(x * f, y): v for (x, y), v in q.items()}                                          # now it looks to the right
    r = dusty(q, k, seed, t, arm) if kind == 1 else {2: wound, 3: pale, 'big': ragged}[kind](q, k, seed, t); return {(x * f, y): v for (x, y), v in r.items()}
def dusty(q, k, seed, t, arm=None):                 # arm: None that claw is off; else it is still on, so many px up
    q = {p: DULL.get(v, v) for p, v in q.items()}; a, b = spans(q); out = {}; top = min(y for _, y in q); H = -top or 1; claw = lambda x, y: x > 7 + (y > -8) - (y > -5) * 3 and -15 < y < 3 or x > 8 and y >= -15
    for (x, y), v in q.items():
        d = x - a[y]; n = N_(y // 2, 3, seed)
        if claw(x, y) and arm is not None: out[x + (arm > 2), y - round(arm * min(1, (x - 5) / 5))] = 'g' if arm > 3 and N_(x, y, 6) > .5 else v; continue
        if claw(x, y): h = -1                                                               # that claw came off at once: it lies as dust under where it was
        elif d < n * 6 - 1 and y < -2: continue
        else: h = .03 + .8 * (.3 * soft(x * .5 + 9, y * .6 + 40, seed) + .5 * max(0, min(1, (x + 10) / 18)) + .2 * (y - top) / H)      # its back first, as sand goes
        g = v if d > 2 + n * 6 else 'g' if N_(x, y, 4) > .5 else 'n'
        if claw(x + 1, y) and y < -4: g = 'n' if y % 3 else 'g'
        if h < 0:
            if N_(x, y, seed) > .62: out.setdefault((x + 2 - (y % 3), min(1, round(-y * .1))), 'gn'[(x + y) % 2])
            continue
        age = (k - h) * 12
        if age <= 0: out[x, y] = g; continue
        Y = min(1 - (N_(x, y, 3) > .6), y + age * age * .35); X = x + (N_(x, y, 5) - .5) * age * 1.2 - age * .7
        if N_(x, y, 9) < .75 - (max(0, k - .8) * 3): out[round(X), round(Y)] = ('g' if N_(y, x, 2) > .45 else 'n') if Y > y + 1 else g
    if k < .5:
        for i, y in enumerate(range(top + 6, -2, 3)):                                       # grains off its back, down and away
            u = (N_(i, 7, seed) + t * .09) % 1; X = a.get(y, -8) - round(u * 9); Y = y + round(u * u * 7)
            if Y < 2: out.update({(X, Y): 'n', (X + 1, Y): 'g'} if u < .6 else {(X, Y): 'g'})
        for x in range(a.get(-3, -8) - 8, a.get(-3, -8)): N_(x, 1, seed) > .35 and out.setdefault((x, 1), 'gn'[x % 3 == 0])
    return out
def wound(q, k, seed, t):                            # each turn lies loose by itself, lit above, dark below, and between two of them there is grass; claw, eye and legs are only cloth too
    top = min(y for _, y in q); sl = lambda x, y: y + x * .3 + 60; W = 6; B = lambda x, y: math.floor(sl(x, y) / W); lo, hi = min(B(x, y) for x, y in q), max(B(x, y) for x, y in q); at = lo + (hi - lo + 1) * max(0, k * 1.15 - .08); px = {}; a, b = spans(q)
    for (x, y), v in q.items():
        i, g = B(x, y), sl(x, y) % W; inner = a[y] + 2 < x < b[y] - 2 and -14 < y < -3
        if i < at - 1 and k: continue
        if y >= -3: px[x, y] = 'k' if v == 'k' else 'n'; continue
        if g >= 4 and inner and abs(x) < 10: continue
        px[x, y] = 'k' if v == 'k' and not inner else 'W' if v == 'W' else 'y' if g < 1.2 or v == 'y' else 'b' if g < 3 else 'n'
    e = max([x for x, y in q if B(x, y) == int(at)] or [8]) if k else a.get(top + 9, -9) + 1; w = 1 if k else -1; y0 = (int(at) * W - 60 + 2) - e * .3 if k else top + 9; L = (5 + 5 * min(1, k * 2.2) * (1 - max(0, k - .75) * 2)) if k else 4
    P = [(e - w + w * L * u, y0 + (0 if not k else 1) * u + math.sin(u * 5 + t * .7 + seed) * (1 + 3 * min(1, k * 3)) * u + (3 * u if k else 0) + (1 - k) * u * u * (5 if k else 7)) for u in (0, .25, .5, .75, 1)]
    return {**ink(strip(P, 2.2, 3.2, 'yb', folds=1 + (k > .2))), **px}
def pale(q, k, seed, t): return {p: LIGHTER.get(v, v) for p, v in q.items()}
def ragged(q, k, seed, t):
    a, b = spans(q); top = min(y for _, y in q); out = {}; hem = {}; body = lambda y: top + 8 < y < -2
    for (x, y), v in q.items():
        cut = .5 + 1.6 * math.sin(y * .55)
        if body(y) and x < cut and v != 'k' or body(y) and x < -2:                         # its back half hangs in strips, the grass is seen between them
            g = (x * 1.0 + y * .2 + 40) % 4
            if g < 1.3: continue
            out[x, y] = 'y' if g < 2.2 else 'b' if y < -6 or g < 3 else 'n'
        elif body(y) and x < cut + 1.4: out[x, y] = 'k'
        else: out[x, y] = v
    P0 = [(a.get(top + 12, -6) + 1, top + 12), (a.get(top + 18, -6) + 1, top + 17), (-1, -8)]
    for n, (x, y) in enumerate(P0): L = (13, 9, 7)[n]; s = math.sin(t * .22 + n); z = ink(strip([(x, y), (x - 3 - s * .5, y + L * .4), (x - 4 - n + s, y + L * .7), (x - 3 - n + s * 1.6, y + L)], 2, 3, 'yb' if n % 2 == 0 else 'bn')); out = {**out, **{p: v for p, v in z.items() if p[1] < 2}}
    return out
class Crab(Crab):
    """kind: what is left of it (None: it lives); base: how it stood in that moment, stock still; k: how far it has gone; m: turned on its heel 1 .. -1; whirl: a top, since when, spd how fast"""
    kind = None; k = 0; m = 1; arm = None; whirl = None; spd = .8; foot = 0
    def left(s, kind): s.base = s.cell_().px; s.kind = kind; s.had = len(s.over); s.f0 = s.f; s.seed = round(s.x) % 9; s.way = None; s.jab = None; s.grip = True; s.stunned = 0
    def lives(s): s.kind = None
    def cell_(s):
        if s.kind is None: return super().cell_()
        if s.kind == 3:
            if s.hits == getattr(s, 'h0', s.hits): s.h0 = s.hits; return Cell(pale(s.base, 0, 0, 0))
            q = super().cell_(); return Cell(pale(q.px, 0, 0, 0), q.glow)
        px = hollow(s.base, s.kind, s.f0, s.k, s.seed, s.c.t // 2, s.arm); m = s.m
        if s.whirl is not None: a = (s.c.t - s.whirl) * s.spd; m = math.cos(a); m = math.copysign(max(.45, abs(m)), m)
        if m != 1: px = {(x, y): px[round(x / m), y] for x in range(-34, 35) for y in range(-34, 6) if (round(x / m), y) in px}
        if s.foot: px = {**{p: v for p, v in px.items() if not (p[1] > -5 and p[0] * s.f0 > 0)}, **{(x + s.f0 * s.foot // 2, y - s.foot): v for (x, y), v in px.items() if y > -5 and x * s.f0 > 0}}
        for g in s.over[s.had:]: px.update(g(s))
        q = Cell(px, True); q = bend(q, s.lean) if s.lean else q; q = squash(q, 2 - s.sq, s.sq) if s.sq != 1 else q
        return Cell({(x, y - s.high): v for (x, y), v in rot(Cell({(x, y + s.high): v for (x, y), v in q.px.items()}), s.turn).px.items()}, True) if s.turn else q
    def draw(s, sc):
        flat = sc.flat
        if s.kind == 3 and s.lift < 9: sc.flat = lambda *a, **k: None                       # nothing lies under it any more
        try: super().draw(sc)
        finally: sc.flat = flat
def went(me, fs, x, y=None, lift=0, kind=None, leave=True, z=1):      # from here to x, through every one of fs, seen in each; what stands there after is only what was left of it
    c = me.c; y = me.y if y is None else y; w = 1 if x > me.x else -1; me.dir = 'right' if w > 0 else 'left'; me.calm = False; me.solid = False; W = Wake(c, me.level, me.x, me.y, me.lift, 5, 1 + (me.level == 3))      # at 3 the foes' shadows run there too
    if leave: L = me.leave('past', born=-4); L.lift = me.lift; c.go(gone_(L, 5))
    c.dust(me.x - 6 * w, me.y, 8, -w); me.smear = 'X'; l0 = me.lift; go = []
    for f in fs: go += [(f.x - 7 * w, f.y + 1, f, 0), (f.x + 8 * w, f.y + 1, f, 1)] if len(fs) < 4 else [(f.x + w, f.y + 1, f, 1)]
    go = [((me.x * 1.2 + go[0][0] * .8) / 2, y, None, 0)] + go + [((x + go[-1][0]) / 2, y, None, 0), (x, y, None, 0)]
    for i, (X, Y, f, k) in enumerate(go):
        me.x, me.y = X, Y; me.lift = l0 if i < len(go) - 2 else l0 * .45 * (len(go) - 1 - i); me.p = S['past'].but(i=i); W.to(X, Y - 1, me.lift, me.trace())
        if f:
            if f.kind is None: f.left(kind or me.level); f.k = 0
            f.x += w * (1 if (k == 0 or len(fs) > 3) else -1); c.dust(f.x + 8 * w, f.y, 4, w) if k and f.lift < 3 else None
        yield
    for f in fs: f.x -= w * (len(fs) > 3)
    me.smear = ''; me.solid = True; me.lift = 0; c.floor(Cell(press(me.level, w)), x, y); c.dust(x + 7 * w, y, 8, w)
def gone_(L, n): yield from pause(n); L.go()
def turns(f, n=4):                                   # it turns to look for him
    a = f.m
    for i in range(n): m = a * math.cos(math.pi * (i + 1) / n); f.m = math.copysign(max(.55, abs(m)), m); yield
def dusts(c, f, k0=0.0, n=17, turn=True):            # 1: it turns, and by turning falls
    if turn: c.go(turns(f, 5)); yield from pause(3)
    for i in range(n): f.k = lerp(k0, 1, ((i + 1) / n) ** 1.1); yield
    c.dust(f.x - 4, f.y, 5, -1); c.dust(f.x + 5, f.y, 5, 1); f.hidden = True
def lifts(c, f):                                     # 1, the second one: it saw that; it lifts its claw, and that is dust
    for a in (1, 2, 4, 5, 6): f.arm = a; yield
    yield from pause(3); x = f.x + 11 * f.f0 * (1 if f.m > 0 else -1); f.arm = None; t0 = c.t; P = [(N_(i, 3, 5) * 9 - 4, -20 + N_(i, 8, 5) * 13, 'gng'[i % 3]) for i in range(26)]
    c.each.append(lambda sc, t: sc.put(Cell({(round(a + (i % 3 - 1) * (t - t0) * .3), min(1, round(b + (t - t0) ** 2 * .35))): v for i, (a, b, v) in enumerate(P) if t - t0 < 9 + i % 9}, True), x, f.y + 1, shadow=False, z=3) if t - t0 < 18 else None)
    yield from pause(4); yield from dusts(c, f, .08, 15, turn=False)
def spins(c, f, spd, to, n, wait=0, hop=1.5, at=None):                 # 2: one end comes loose, it spins, the turns come off it
    yield from pause(wait); f.whirl = c.t; f.spd = spd; x0, y0 = f.x, f.y; at = at or (x0, y0); c.dust(f.x - 6, f.y, 4, -1); c.dust(f.x + 6, f.y, 4, 1)
    for i in range(n): f.k = .04 + (to - .04) * ((i + 1) / n) ** 1.3; t = EASE['both']((i + 1) / n); f.x, f.y = lerp(x0, at[0], t), lerp(y0, at[1], t); f.lift = (1.5 + (hop - 1.5) * t) + 1.5 * abs(math.sin(i * .8)) - 1.5 * (hop == 1.5); yield
def unwinds(c, f, w):                                # and there was nothing in it
    yield from spins(c, f, .85, 1, 22); f.hidden = True; f.high = 5; spill(c, f, w, 'tap', size=.9); spill(c, f, -w, 'tap', size=.7)
    for j, (L, vx) in enumerate(((11, .9), (8, -.7), (6, .2))): c.pieces.append(Bitten(ink(strip([(-L / 2, 1), (0, -1.5), (L / 2, 1)], 2, 3, 'yb' if j != 1 else 'bn')), f.x + 3 * vx, f.y + j, 6 + 3 * j, vx * w, 0, 1.6 + .4 * j, spin=.12 * (-1) ** j, rest=12, bounce=0, g=.22))
def steps_on(c, f, n=7):                             # big: one more step it means to take, and goes to pieces in it
    for i in range(n): t = (i + 1) / n; f.foot = round(5 * math.sin(math.pi * min(1, t * .75))); f.lean = .13 * EASE['both'](t); f.x += .5 * f.f0; yield
