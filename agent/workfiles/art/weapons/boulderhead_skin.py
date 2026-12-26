# boulderhead_skin.py: three textures for the Boulderhead inside its old outer form: a An Old Sea In It, b The Field Still On It, c Something Inside
# (agent/plans/weapons.txt page three). the moves are boulderhead.py's, read only: this file puts its own heads, mast, smear grain, bits and stones in its place
import boulderhead as B
from boulderhead import *
OLD = dict(head=B.head, sheds=B.sheds, bowl=B.bowl, Rig=B.Rig, Rock=B.Rock, mast=B.mast, crack_=B.crack_)
LOOK = ['a']; NOW_ = [0]                                 # the look worn, the frame drawn
TAU = math.tau; STEPS = (16, 32, 32)                     # the drawn turns: between them the skin stands still, so it never crawls
def turned(l, roll): q = TAU / STEPS[l - 1]; return round(roll / q) % STEPS[l - 1] * q
@functools.lru_cache(maxsize=None)
def within(l, roll):                                     # the old head without its outline: what may be painted
    q = OLD['head'](l, roll); return frozenset(p for p, c in q.items() if c != 'k' or (l == 3 and math.hypot(*p) < 5))
def spun(x, y, roll): a, b = math.cos(roll), math.sin(roll); return x * a + y * b, -x * b + y * a
def tone(t, l, *cut):                                    # a ramp, light to dark, and where the light changes
    for c, k in zip(t, cut):
        if l < k: return c
    return t[-1]
def coil(u, v, R, g, turn=0):                            # an old snail: which whorl, how far across it (0 its outer seam), the angle along it
    d = math.hypot(u, v) or .01; a = math.atan2(v, u); q = (a - turn) / TAU + math.log(R / d) / math.log(g); return math.floor(q), q % 1, a
def tube(x, y, q, k=.8): d = math.hypot(x, y) or 1; o = 1 - 2 * q; return (x * .55 + y * .85) / d * o * k       # a whorl is round: its own light side and dark side
class Skin:                                              # a head being painted: what lies in the stone is drawn as lines turned with it, never as turned dots
    def __init__(s, l, roll): s.l, s.roll, s.on, s.px = l, roll, within(l, roll), {}; s.R = (6.6, 8.6, 10)[l - 1]
    def lit(s, x, y): return (x * .55 + y * .85) / s.R
    def fill(s, f):
        for x, y in s.on:
            c = f(x, y, *spun(x, y, s.roll), s.lit(x, y))
            if c: s.px[x, y] = c
    def at(s, u, v): a, b = math.cos(s.roll), math.sin(s.roll); return u * a - v * b, u * b + v * a
    def line(s, pts, f):                                 # f: a letter, or fn(lit, way along) -> letter
        T = []; pts = [s.at(*p) for p in pts]
        for (a, b), (c, d) in zip(pts, pts[1:]):
            n = max(1, round(max(abs(c - a), abs(d - b)))); T += [(round(a + (c - a) * i / n), round(b + (d - b) * i / n)) for i in range(n + 1)]
        T = list(dict.fromkeys(T)); T = [p for i, p in enumerate(T) if not (0 < i < len(T) - 1 and T[i - 1][0] != T[i + 1][0] and T[i - 1][1] != T[i + 1][1] and (p[0] == T[i - 1][0] or p[1] == T[i - 1][1]) and (p[0] == T[i + 1][0] or p[1] == T[i + 1][1]))]      # no knees in it
        for i, p in enumerate(T):
            if p in s.on: s.px[p] = f if isinstance(f, str) else f(s.lit(*p), i / max(1, len(T) - 1))
        return T
    def root(s, pts, fat=1):                             # a root: lit above, dark under it
        T = s.line(pts, 'u')
        for x, y in T:
            for a, b, c in ((0, 1, 'w'), (1, 0, 'w')) + (((0, -1, 'u'), (-1, 0, 'u')) if fat > 1 else ()):
                if (x + a, y + b) in s.on and (x + a, y + b) not in T: s.px[x + a, y + b] = c
        for i, (x, y) in enumerate(T):
            q = (x, y - 1) if fat > 1 and (x, y - 1) in s.on and (x, y - 1) not in T else (x, y)
            if q in s.on and s.lit(*q) < -.1 and i % 6 < 2: s.px[q] = 'o'
# ---- every head is a heavy stone first: planes with hard edges, cold and dark, each lit by the way it looks
def planes(n, sd, top=.62, tilt=.9):                     # n planes round one that looks at us, uneven; -> which plane, the way it looks
    R = random.Random(sd); P = [(0, 0, top)] + [(math.cos(a), math.sin(a), 1 + R.uniform(-.12, .1)) for a in ((i + R.uniform(-.28, .28)) * TAU / n for i in range(n))]
    def at(u, v): i = min(range(n + 1), key=lambda i: P[i][2] - tilt * (P[i][0] * u + P[i][1] * v)); return i, P[i]
    return at
def stony(s, P, ramp='ybn', cut=(-.62, .12), flat=.0, rough=.0):       # the tone of a px of such a stone
    a, b = math.cos(s.roll), math.sin(s.roll)
    def f(x, y, u, v):
        i, (p, q, h) = P(u / s.R, v / s.R); L = ((p * a - q * b) * .55 + (p * b + q * a) * .85) * .8 + s.lit(x, y) * .25 if i else flat + s.lit(x, y) * .5
        return tone(ramp, L + rough * (soft(u + 30, v + 30, 9) - .5), *cut)
    return f
# ---- a: an old sea in it
P1, P3 = planes(6, 4), planes(8, 7, .5)
def fan(s, R, n):                                        # a broken fan shell: straight ribs spread from one point at the rim, unequal, the far end torn; dark between them, so it is never a pale spot
    A, O, way, half = R * .42, R * .8, -2.0, .8 if n > 3 else .62; E = (.95, 1.5, 1.25, 1.62, 1.1); an = lambda i: way + (i / (n - 1) * 2 - 1) * half
    def f(x, y, u, v, lit):
        p, q = u - A, v - O; d = math.hypot(p, q); a = (math.atan2(q, p) - way + math.pi) % TAU - math.pi; g = (a + half) / (2 * half) * (n - 1); i = min(n - 1, max(0, round(g))); e = d - R * E[i]
        return None if abs(a) * d > half * d + 1.3 or e > .9 else 'k' if e > 0 or abs(a) * d > half * d + .5 else 'b' if lit < .1 else 'n'
    s.fill(f)
    for i in range(n): s.line([(A, O), (A + math.cos(an(i)) * R * E[i], O + math.sin(an(i)) * R * E[i])], lambda g, m: 'W' if g < .35 else 'y')
def a1_(s):                                              # a broken fan shell lies in the rock, half its face wide
    g = stony(s, P1, 'ybn', (-1.12, -.25)); s.fill(lambda x, y, u, v, lit: g(x, y, u, v)); fan(s, 6.8, 5)
def a2_(s):                                              # a hewn block in clear layers, a fish's spine and ribs across its side
    def f(x, y, u, v, lit):
        w = v + .5 * math.sin(u * .5 + .4) + .25 * u; i = sum(w > q for q in (-5.8, -4.6, 4.6, 5.7)); return tone(('ybn', 'k', 'bn', 'k', 'bn')[i], lit, *((-.62, .2), (), (-.45,), (), (-.1,))[i])
    s.fill(f); T = lambda q, k: 'W' if q < .32 else 'y'
    for u, v, r in ((-5, 2, 3.4), (-2.8, 1.3, 3.4), (-.6, .7, 2.7), (1.6, 0, 1.9)): s.line([(u, v), (u - 1.2, v - r)], T); s.line([(u, v), (u - .6, v + r)], T)
    s.line([(4.4, -1.6), (5.4, -4.2)], T); s.line([(4.4, -1.6), (6.4, -.4)], T); s.line([(-6.5, 2.4), (-3, 1.4), (1, .2), (4.4, -1.6)], T)
def spine(s, way, ribs, T, out=3, into=1.6, fat=.95):    # a long spine: way(k 0 thick .. 1 thin) -> u, v; ribs: where they stand, long on its outer side, short on its inner; T: the stretches that are left
    M = [way(i / 60) for i in range(61)]; bone = [s.at(*M[i]) + (.5 + (fat - .5) * (1 - i / 60),) for i in range(61) if any(a <= i / 60 <= b for a, b in T)]
    s.fill(lambda x, y, u, v, lit: 'n' if s.px.get((x, y)) == 'b' and any((x - a) ** 2 + (y - b) ** 2 < 9 for a, b, h in bone) else None); W = lambda g, m: 'W' if g < .55 else 'y'
    for k in ribs:
        i = round(k * 60); (a, b), (c, d) = M[max(0, i - 1)], M[min(60, i + 1)]; n = math.hypot(c - a, d - b) or 1; p, q = (c - a) / n, (d - b) / n; u, v = M[i]
        for e, r in ((-1, out * (1 - .45 * k) + .6), (1, into * (1 - .4 * k) + .6)): s.line([(u, v), (u - q * e * r + p * .5, v + p * e * r + q * .5)], W)
    s.fill(lambda x, y, u, v, lit: W(lit, 0) if any((x - a) ** 2 + (y - b) ** 2 <= h * h for a, b, h in bone) else None)
def a3_(s):                                              # a cracked wheel of dark rock: a sea snake's spine runs round in it from the rim inward, thick to thin, a piece of it gone
    g = stony(s, P3, 'ybn', (-1.12, -.25)); s.fill(lambda x, y, u, v, lit: g(x, y, u, v))
    spine(s, lambda k: (math.cos(.2 + k * 4.3) * (7.3 - 1.9 * k), math.sin(.2 + k * 4.3) * (7.3 - 1.9 * k)), (.03, .15, .27, .39, .6, .72, .84, .96), ((0, .43), (.56, 1)), 3.2, 1.3, .8)
    s.fill(lambda x, y, u, v, lit: 'k' if max(abs(u), abs(v)) < .75 else None if min(abs(u), abs(v)) > 1.1 or max(abs(u), abs(v)) > 3.4 else 'b')      # an iron cross holds it on the mast, no eye
# ---- b: the field still on it
Q1, Q3 = planes(6, 11), planes(9, 5, .5)
def b1_(s):                                              # bare rock in three clear straps of root, a small tuft of dry sod to one side
    g = stony(s, Q1, 'ybn', (-.75, -.12)); s.fill(lambda x, y, u, v, lit: g(x, y, u, v))
    for T in ([(1.6, -6.8), (.4, -2.4), (-1.6, 1.4), (-2, 7)], [(.4, -2.4), (3.6, .2), (6.8, 1.4)], [(-1.6, 1.4), (-6.8, 2.6)]):
        L = s.line(T, 'u')
        for x, y in L:
            for a, b, c in ((1, 0, 'u'), (0, 1, 'w'), (2, 0, 'k'), (1, 1, 'w')):
                if (x + a, y + b) in s.on and s.px[x + a, y + b] not in 'u': s.px[x + a, y + b] = c
        for i, (x, y) in enumerate(L):
            if (x, y) in s.on and s.lit(x, y) < .1 and i % 6 < 2: s.px[x, y] = 'o'
    s.fill(lambda x, y, u, v, lit: 'w' if (u - 2.6) ** 2 / 9 + (v + 6.6) ** 2 / 5 < 1 else None)
    for u, v, h, k in ((1, -4.8, 2.6, -.2), (3, -4.6, 2.4, .2), (4.8, -4, 1.8, .5)): s.line([(u, v), (u + k * h, v - h)], lambda q, k: 's' if q < .5 else 'o')
def b2_(s):                                              # roots have the block in their grip from one end, uneven like fingers
    s.fill(lambda x, y, u, v, lit: tone('ybn', lit + (0, .35, -.25)[(math.floor((u - v * .4 + 30) / 5) + math.floor((v + u * .3 + 30) / 6)) % 3], -.62, -.12))
    def root(T, fat):
        L = s.line(T, 'u'); on = {}; [s.px.update({p: 'o'}) for i, p in enumerate(L) if p in s.on and s.lit(*p) < .1 and i % 7 < 2]
        for x, y in L:
            if fat: on[x + 1, y] = 'u' if s.lit(x, y) < .3 else 'w'
            for a, b in ((0, 1), (2 if fat else 1, 0), (1, 1)): on.setdefault((x + a, y + b), 'k' if fat else 'w')
        for p, c in on.items():
            if p in s.on and p not in L and not (c == 'k' and s.px[p] in 'ou'): s.px[p] = c
    root([(-1, -7), (-3.6, -3.4), (-3, 1), (-6.8, 3.2)], 1); root([(2.4, 1), (-.8, 4), (-1.4, 6.6)], 0); root([(1.4, -7), (3, -3), (2.4, 1), (4.4, 4.4), (3.4, 8.4)], 1)
    for u in (-5, -3.4, -1.8, -.2, 1.4, 3, 4.6): s.line([(u, -8.6), (u * .8, -6 - (u * 3) % 2)], lambda q, k: ('s' if q < .3 else 'u') if k < .6 else 'u')
EARS = ((.45, 10.4), (1.75, 9.2), (2.9, 10.4), (4.75, 10))   # where an ear stands, how far out it goes
def b3_(s):                                              # an old mill wheel, its rim worn stone, wheat grown over it
    g = stony(s, Q3)
    def f(x, y, u, v, lit):
        d = math.hypot(u, v); a = math.atan2(v, u)
        if d < 1.6: return 'k'
        if d < 2.9: return tone('bn', lit, .0)
        if abs(d - 7.4 - .5 * math.sin(a * 3)) < .5 and not 1 < a < 2: return 'k' if lit > -.2 else 'n'
        return g(x, y, u, v)
    s.fill(f)
    for g_, L in EARS:
        P = lambda d, e=0: (math.cos(g_ + d * .05) * d - math.sin(g_ + d * .05) * e, math.sin(g_ + d * .05) * d + math.cos(g_ + d * .05) * e)
        for e in (-1.9, 1.9): s.line([P(L - 5, e * .7), P(L - .8, e)], 'n')
        s.line([P(2.6), P(L - 5)], 'o'); s.line([P(L - 5, -1.05), P(L - .8, -1.05)], lambda q, k: 's' if round(k * 5) % 2 else 'u'); s.line([P(L - 5, 1.05), P(L - .8, 1.05)], lambda q, k: 's' if round(k * 5) % 2 else 'u'); s.line([P(L - 5.4), P(L)], lambda q, k: 's' if q < .55 else 'o')
# ---- c: something inside
R1, R3 = planes(7, 21), planes(9, 31, .45)
def c1_(s):                                              # a rough dark crust burst open on one side: crystals stand up out of the break, unequal
    g = stony(s, R1, 'bnk', (-.3, .95), rough=.5)
    T = ((-.7, 8.4, 2.1, -.06), (3, 5.4, 1.4, .3), (-4, 4.2, 1.2, -.3), (5.4, 2.6, .9, .4)); base = lambda u: 3 + .3 * u
    def f(x, y, u, v, lit):
        h = base(u) - v
        if h < 0: return 'k' if h > -1 else g(x, y, u, v)
        for m, H, w, k in T:
            e = u - m - h * k; q = w if h < H - w * 1.7 else max(0, (H - h) / 1.7 + .15)
            if abs(e) <= q and h < H: z = s.at(1, 0); r = e / w * (1 if z[0] * .55 + z[1] * .85 > 0 else -1); return 'W' if r < -.05 else 'y' if r < .55 else 'b'
        return 'k' if h < 4.4 + 2.4 * (soft(u * 1.4 + 9, 5, 3) - .5) + (3.4 if -2.5 < u < 1.2 else 0) else g(x, y, u, v)
    s.fill(f)
def c2_(s):                                              # black rock, veins of ore
    s.fill(lambda x, y, u, v, lit: tone('bnk', lit + (0, .4, -.35)[(math.floor((u + v * .45 + 30) / 4.4) + math.floor((v - u * .35 + 30) / 5.6)) % 3], -.36, .8))
    ore = lambda q, k: 'W' if q < -.55 else 's' if q < .5 else 'o'; M = [(-3, -8.4), (-1, -5.4), (1.6, -3), (.4, 0), (-1.6, 2.6), (.6, 5.4), (0, 8.4)]
    s.line([(a + .9, b) for a, b in M], ore); s.line(M, ore); s.line([(1.6, -3), (4, -4.4), (6.2, -4)], ore); s.line([(-1.6, 2.6), (-4, 1.4), (-6.2, 2.4)], ore); s.line([(.6, 5.4), (3.4, 4.4), (4.4, 2.2)], ore)
WIN = ((-2.3, 1.1, 3.8, 9.6), (.5, .62, 7, 9.7), (1.75, .5, 3.2, 6.6))      # the windows: where, how wide, from, to; at three depths, so that no turn makes a face
def c3_(s):                                              # dark crust, broken through in three unequal windows; the clear core's facets flash as they pass the light
    g = stony(s, R3, 'bnk', (-.3, .95), rough=.6)
    def gap(u, v):
        d = math.hypot(u, v) + 2.2 * (soft(u * 1.3 + 50, v * 1.3 + 50, 12) - .5); a = math.atan2(v, u) + .7 * (soft(u + 20, v + 70, 5) - .5); return max(min((w - abs((a - m + math.pi) % TAU - math.pi)) * d, d - r0, r1 - d) for m, w, r0, r1 in WIN)
    def f(x, y, u, v, lit):
        d = math.hypot(u, v); e = gap(u, v)
        if d < 1.6: return 'k'
        if e < -.9 or d < 2.6: return g(x, y, u, v)
        if e < 0: return 'k'
        t = (math.atan2(v, u) + .25) * 5 / TAU; q = math.floor(t); k = math.cos((q + .5) * TAU / 5 + 1.7 * (q % 2) + s.roll + 2.15); return 'b' if (t - q) * d * TAU / 5 < .8 else 'W' if k > -.1 else 'y'
    s.fill(f)
SKIN = dict(a=(a1_, a2_, a3_), b=(b1_, b2_, b3_), c=(c1_, c2_, c3_))
def out_of(look, l, roll, t):                            # the few px that stand over the old edge: blades, a twig, ears
    px = {}
    if look != 'b': return px
    sway = math.sin(t * .21) * .1
    def at(a, d, c): px[round(math.cos(a + roll) * d), round(math.sin(a + roll) * d)] = c
    if l == 1:                                           # dry blades, bent by the wind
        for i, (a, d) in enumerate(((-1.5, 7.6), (-1.1, 7.8), (-.75, 7.4))): at(a, d - .5, 's'); at(a + sway * 1.6 + .06, d + .7, 's' if i % 2 else 'u')
    if l == 2:
        for u, n in ((-3.4, 1), (-1.2, 2), (1.8, 1), (3.6, 2)):
            for k in range(n): a, b = u + sway * k * 6, -9.6 - k; px[round(math.cos(roll) * a - math.sin(roll) * b), round(math.sin(roll) * a + math.cos(roll) * b)] = 'su'[k]
    if l == 3:
        for g, L in EARS:
            if L > 9.9: at(g + L * .05, 11.2, 's'); L > 10.1 and at(g + L * .05 + sway * .6, 12.2, 's')
    return px
@functools.lru_cache(maxsize=4096)
def skin(look, l, roll):
    s = Skin(l, roll); SKIN[look][l - 1](s); return {**dict.fromkeys(ink(dict.fromkeys(s.on, 'u')), 'k'), **s.px}
def head(l, roll, look=None, t=None):
    look = look or LOOK[0]; roll = turned(l, roll); q = dict(skin(look, l, roll)); q.update(out_of(look, l, roll, NOW_[0] if t is None else t)); return q
# ---- the mast takes the look too: dark wood or iron, darker than his hair, its binding of the look's own
WOOD = dict(a=('wk', 'wk', 'nk'), b=('wk', 'wk', 'wk'), c=('wk', 'nk', 'nk')); BAND = dict(a=('yb', 'yb', 'yyb'), b=('uo', 'uo', 'uuo'), c=('yb', 's', 'yyb'))
def mast(l, hx, hy, sx, sy, butt=4):
    lk = LOOK[0]; L = math.hypot(sx - hx, sy - hy); ang = math.degrees(math.atan2(sy - hy, sx - hx)) if L > 1 else 0; flip = 1 if math.cos(math.radians(ang)) >= 0 else -1; A, Z = WOOD[lk][l - 1]; Q = BAND[lk][l - 1]
    def f(u, v):
        if u < -butt or u > L: return
        v *= flip; e = L - RAD[l - 1] - u; w = pick(l, 1.1, 1.6, 2.1)
        if abs(v) > w + (.9 if 0 <= e < 3.4 or -butt <= u < -butt + 2 else 0): return
        if 0 <= e < 3.4 or -4 < u < -1: return Q[int(u) % len(Q)]
        if u < -butt + 2: return Q[0]
        if lk == 'c' and l == 2 and abs(v) < .5 and int(u) % 5 < 3: return 's'
        return A if v < (0 if l < 3 else .8) else Z
    px = blob(f, ang, (L + 3, 4), (0, 0))
    if lk == 'b' and l == 1 and L > 14:                  # one leaf still on it
        a = math.radians(ang); x, y = math.cos(a) * L * .4, math.sin(a) * L * .4; px[round(x), round(y) - 2] = 'g'; px[round(x) + 1, round(y) - 3] = 'g'
    return px
# ---- what it sheds
BITS = dict(a=(('ybnn', 'chip', 'WWyb', 'shard'), ('ybnn', 'chip', 'WWyb', 'shard'), ('ybnk', 'chip', 'WWyb', 'shard')),
            b=(('bnnk', 'chip', 'ssuw', 'quill'), ('uuww', 'quill', 'bnnk', 'chip'), ('ssou', 'quill', 'ybnk', 'chip')),
            c=(('WWyb', 'shard', 'bnnk', 'chip'), ('Wsso', 'dot', 'bnnk', 'chip'), ('WWWy', 'shard', 'bnnk', 'chip')))
POWDER = dict(a='yybn', b='yybn', c='WWyb')
def small(rows, at=(3, 3)): return {(x - at[0], y - at[1]): c for y, r in enumerate(rows) for x, c in enumerate(r) if c != '.'}
THINGS = dict(                                           # what jumps out whole: a shard of shell, a slate with a rib, a bit of spine; sods and ears; crystals and nuggets
    a=[small(q) for q in (('W..W.y', 'bWbWyn', 'nbWWn.', '.nWn..'), ('..bbn.', '.bbnnn', 'WWWWWn', 'nWnWn.', '.n....'), ('.W.W..', 'WWWWWn', 'nWnWnn', '.nnn..'))],
    b=[small(q) for q in (('.s....', 'suuus.', 'wuwwuw', 'ybbnnw', 'bnnnk.', '..u...'), ('s....', '.s.s.', '.sso.', '..oss', '..so.', '....u', '....u'), ('.yb.', 'ubnn', 'bunk', '.wk.'))],
    c=[small(q) for q in (('..W.', '.Wy.', '.Wyb', 'Wyb.', 'Wy..', '.b..'), ('.ss.', 'sWso', 'ssoo', '.ou.'), ('W..', 'Wy.', 'Wyb', '.yb'))])
def relics(c, l, x, y, n, up=2, vx=0, power=1.6, him=None):     # never back at him
    T = THINGS[LOOK[0]]; T = [T[i] for i in {'a': ((0, 1), (1, 1, 0), (0, 2, 1)), 'b': ((0, 2), (0, 2), (1, 0, 1)), 'c': ((0, 2), (1, 1, 2), (2, 0))}[LOOK[0]][l - 1]]
    for i in range(n): a = rnd.uniform(0, TAU) if him is None else math.atan2(y - him.y, x - him.x) + (i - (n - 1) / 2) * 2.1 / n + rnd.uniform(-.25, .25); c.pieces.append(Piece(ink(T[i % len(T)]), x + math.cos(a) * 7, y + math.sin(a) * 4 + 1, up, math.cos(a) * power * rnd.uniform(.6, 1.1) + vx, math.sin(a) * power * .4, rnd.uniform(2, 3.2), spin=.12, rest=16))
def sheds(c, l, x, y, up, n=6, power=1.6, lift=1.4, way=None, wide=360, life=24, z=3):
    a, b, d, e = BITS[LOOK[0]][l - 1]
    c.burst(a, x, y, up, max(1, round(n * .6)), power, way, wide, lift=lift, shape=b, streak=0, rest=12, life=life); n > 1 and c.burst(d, x, y, up, max(1, round(n * .45)), power * 1.1, way, wide, lift=lift * 1.2, shape=e, streak=0, rest=20, life=life)
    if l == 2 and n > 4: c.burst('spark', x, y, up, n // 3, power * 1.2, way, wide, lift=lift, life=10)
    if l == 3: [c.puff(x + rnd.uniform(-4, 4), y, up + rnd.uniform(0, 3), rnd.uniform(2.5, 4), POWDER[LOOK[0]], 14, vx=rnd.uniform(-.5, .5) * power, vu=.2, z=z) for _ in range(max(1, n // 4))]
_slam = B.slam
def slam(r, k=1, hit=None, ring=True, stop=1): _slam(r, k, hit, ring, stop); x, y = r.at(); relics(r.c, r.l, x, y, 2 + (k > .55) + (r.l == 3), him=r.h)
SPLASH = dict(a='WWy', b='WWy', c='WWy')
def crack_(c, l, x, y, up, size=1, n=5):
    t0 = c.t; sd = rnd.randrange(90); T = SPLASH[LOOK[0]]
    def d(sc, t):
        k = t - t0
        if k >= n: return
        px = {}; R = (7, 10, 9, 7, 5)[k] * (.7 + .3 * size) * pick(l, .8, .9, .95)
        for a in range(-14, 15):
            for b in range(-14, 15):
                g = math.atan2(b, a); q = math.hypot(a, b) / (R * (.45 + .85 * soft(20 + math.cos(g) * 7, 20 + math.sin(g) * 7, sd)))
                if q < 1 and soft(a + 30, b + 30, sd) > (k - 2) * .27 - (.1 if k < 3 else 0): px[a, b] = T[0 if q < .5 else 1 if q < .72 else 2]
        sc.put(Cell(ink(px), True), x, y, lift=up, shadow=False, z=6)
    c.each.append(d)
# ---- the smear's grain: the skin itself drawn out along the way. e -1 its upper edge .. 1 its lower, t the way's own time
def grain(l, e, k, t, lane):
    lk = LOOK[0]; row = int((e + 1) * (4 if l == 1 else 5.5)); d = t * 2.6 + noise2(row, 7) * 9; run = noise2(int(d), row, 4); tick = d % 1 < .5      # streaks of uneven length, a row its own
    if lk == 'a':                                        # slate drawn out, the fossil in it as one pale ribbed streak, off the middle
        m = -.22 + .12 * math.sin(t * 3); w = (.3, .24, .3)[l - 1]
        if abs(e - m) < w and run < .8: return 'b' if d * 1.3 % 1 < .3 else 'W' if e < m + w * .4 else 'y'
        if l == 2 and (abs(e + .62) < .1 or abs(e - .42) < .1): return 'k'
        return tone('ybnk', e + (noise2(int(d * 1.7), row, 9) - .5) * .7, -1.02, -.35, .72)
    if lk == 'b':                                        # dark rock, roots along it, straw in single streaks
        if run > pick(l, .95, .93, .86) and abs(e) < .6: return 's' if tick else 'u'
        for m, a, q in ((-.3, .16, 2.2), (.38, .14, 1.7)):
            z = e - m - a * math.sin(t * q); w = pick(l, .13, .15, .11)
            if abs(z) < w and noise2(int(d * .5), int(m * 9) + 40, 21) < .8: return 'u'
            if 0 < z < w * 2.2 and l > 1: return 'w'
        return tone('ybnk', e + (noise2(int(d * 1.7), row, 9) - .5) * .6, -.95, -.3, .8)
    if l == 1: return 'k' if abs(e - .3) < .1 else tone('nk', e, .7) if e > .3 else 'W' if run > .62 else 'y' if run > .25 else 'b'
    if l == 2: return ('W' if e < -.2 else 's') if run > .74 else 'b' if e < -.45 else 'n' if e < .4 else 'k'
    return tone('nk', e, .8) if e > .4 else 'k' if e > .3 else tone('bn', e, -.75) if e < -.62 else 'W' if run > .55 else 'y' if run > .22 else 'b'
TAIL = dict(a=('yb', 'bn', 'yb'), b=('uw', 'uw', 'su'), c=('yb', 's', 'yb'))
CARRY = dict(a=((-19, 21.5), (-20, 22), (-24, 23)), b=((-19, 21.5), (-20, 22), (-24, 23)), c=((-19, 21.5), (-18, 21), (-24, 23)))      # on his shoulder: far enough out that the mast is seen
class Rig(OLD['Rig']):                                   # the old one but for its colours, its level 2 turn held still between steps, and what lives on the head
    held2 = None; lights = 0
    def shoulder(s): u, z = CARRY[LOOK[0]][s.l - 1]; q = super().shoulder(); return (u, q[1], z) if s.face in ('right', 'left') else q
    def tick(s):
        super().tick()
        if not s.on: return
        lk = LOOK[0]; x, y = s.at(); z = s.z + s.h.lift; t = s.c.t
        if lk == 'a' and t % 26 < 12 and t % 2 == 0: s.c.bit(x + 2 + t % 3, y, max(0, z - s.r + 1), 0, 0, 0, .16, 16, 'yyb' if t % 4 else 'bbn', shape='dot', rest=5)      # grit runs out of it
        if lk == 'b' and t % pick(s.l, 21, 19, 15) == 0: s.c.bit(x, y, z + 2, rnd.uniform(-.5, .1), .1, .5, .035, 34, pick(s.l, 'ssu', 'ssu', 'sso'), shape='leaf', sway=.45, rest=8)
    def draw(s, sc):
        if not s.on: return
        l = s.l; x, y = s.at(); up = s.h.lift; j = (s.c.t % 2) * s.h.tremble; r = s.r + 1; NOW_[0] = s.c.t
        sc.flat(Cell({(a, b): 'g' for a in range(-12, 13) for b in range(-3, 4) if (a / r) ** 2 + (b / 2.8) ** 2 <= 1}), x, y + 1)
        F = s.h.face(); over = lambda X, Y, w: F[0] - w < X < F[2] + w and F[1] - w < Y < F[3] + w; look = s.face in ('up', 'down')
        for front in (False, True):
            px = {}; life = s.life
            for a, b, z, t, fr, an, tip in s.way:
                k = 1 - (s.c.t - t) / life; w = s.r * (.1 + .86 * k ** .8) * s.wide * tip * (.55 if s.drag else 1); X, Y = a - s.h.x, b - z - s.h.y; w *= .45 + .9 * min(1, max(0, (Y + 40) / 58)) if look else 1; fr = fr and not over(X, Y, w * .8)
                if fr != front: continue
                W = math.ceil(w); u_ = 1 if math.cos(an) >= 0 else -1
                for q in range(-W * 2, W * 2 + 1):
                    v = q / 2; e = v / w * u_
                    if abs(e) > 1: continue
                    p, g = round(X - math.sin(an) * v), round(Y + math.cos(an) * v); lane = int((e + 1) * pick(l, 3, 4, 5))
                    if k < .04 + .3 * noise2(lane, 3) + .55 * abs(e) ** 1.3 or k < .92 and soft(t * pick(l, 7, 7, 8), lane * 4 + 9, 5) > pick(l, .1, .2, .28) + .45 * k: continue
                    if abs(e) > .72 - .5 * (1 - k) and k < .8 and noise2(int(t * 2.2), int(e * 6) + 40, 2) > .3 + .7 * k: continue      # its old edges fray
                    px[p, g] = grain(l, e, k, t, lane)
            for a, b in list(px):                        # no pinholes, no ticks along its outer edge
                for m, n, o, p in ((a + 1, b, a + 2, b), (a, b + 1, a, b + 2)):
                    if (m, n) not in px and (o, p) in px: px[m, n] = px[a, b]
            if px: sc.put(Cell(ink({q: v for q, v in px.items() if q[1] < 40})), s.h.x, s.h.y, shadow=False, z=.6 if front else -14)
        H = s.hand(); X, Y = round(x - s.h.x), round(y - s.h.y - s.z); z = (.62 if s.front else .3)
        q = {(a + H[0], b + H[1]): c for (a, b), c in mast(l, H[0], H[1], X, Y).items()}; T = {}
        if s.tail.p: tx, ty = round(s.h.x), round(s.h.y); C = TAIL[LOOK[0]][l - 1]; T = s.tail.px(tx, ty, lambda k: pick(l, 1.2, 1, 1), lambda k, c: C[int(k * 8) % len(C)])
        turn = s.roll
        if l == 2 and not s.drag:
            turn = math.atan2(Y - H[1], X - H[0]); d = abs((turn - (s.held2 if s.held2 is not None else 9) + math.pi) % TAU - math.pi)
            if s.held2 is None or d > .17: s.held2 = turned(2, turn)
            turn = s.held2
        hd = {(a + X, b + Y): c for (a, b), c in head(l, turn).items()}
        zh = .3 if over(X, Y, s.r * .75) else z; z = .3 if sum(F[0] <= a <= F[2] and F[1] <= b <= F[3] for a, b in q) > 2 else z
        sc.put(Cell({**ink(T), **q}), s.h.x + j, s.h.y, lift=up, shadow=False, z=z); getattr(s, 'bare', False) or sc.put(Cell(hd), s.h.x + j, s.h.y, lift=up, shadow=False, z=zh + .01)
        if LOOK[0] == 'c' and not s.smear:               # one facet meets the light, now and then
            k = s.c.t % pick(l, 31, 27, 23)
            if k < 6:
                R = (1, 2, 3, 3, 2, 1)[k]; i = s.c.t // pick(l, 31, 27, 23) % 3; u, v = {1: ((0, -4), (-2, -3), (2, -4)), 2: ((1.6, -3), (-1.6, 2.6), (0, 6)), 3: ((-6, -1), (3, -4), (6, -3))}[l][i]; a, b = math.cos(turned(l, turn)), math.sin(turned(l, turn)); g = {(0, 0): 'W'}
                for m in range(1, R + 1): g.update({(0, m): 'W', (0, -m): 'W', **({(m, 0): 'W', (-m, 0): 'W'} if m < R else {})})
                sc.put(Cell(g, True), s.h.x + X + round(u * a - v * b), s.h.y, lift=up - Y - round(u * b + v * a), shadow=False, z=zh + .02)
# ---- the stones that jump
LANE = dict(a=('Wbn', 'ybn', 'Wbn'), b=('ybn', 'ubn', 'sbn'), c=('Wbn', 'sbn', 'Wyb')); CRUMBS = dict(a=('Wybn', 'ybnn', 'Wybn'), b=('ybnu', 'ybuw', 'ybuw'), c=('WWyb', 'Wson', 'WWyb'))
SLAB = dict(a=dict(W='y', y='b', b='n', n='k'), b=dict(W='y', y='b', b='n', n='k'), c=dict(W='b', y='n', b='n', n='k'))
def field_stone(look, l, R, ang, sd, big):               # round ones: 1 as big as a fist, 3 as big as he
    ang = round(ang / TAU * 16) % 16 * TAU / 16; on = stone(R, ang, 'tan', sd); s = Skin.__new__(Skin); s.l, s.roll, s.on, s.px, s.R = l, ang, frozenset(on), {}, R
    g = stony(s, planes(6 if l == 1 else 8, sd, .55), 'ybn' if look != 'c' else 'bnk', (-1, -.2) if look != 'c' else (-.3, .95), rough=.3); s.fill(lambda x, y, u, v, lit: g(x, y, u, v))
    if look == 'a':                                      # a piece of fan shell; in the big one a length of the spine, from rim to rim
        if l == 1 or not big: fan(s, R, 3 if l == 1 else 5)
        else: spine(s, lambda k: (R * (1 - 1.95 * k), R * (.22 - .4 * math.sin(k * 3))), (.12, .27, .42, .7, .84), ((0, .5), (.62, 1)), 4.6, 4.2, .9)
    elif look == 'b':                                    # roots across it; the big one wears a cap of sod
        s.root([(-R * .9, -R * .5), (-R * .2, -R * .1), (R * .1, R)]); s.root([(-R * .2, -R * .1), (R, -R * .2)]); l == 3 and s.root([(-R * .55, -R * .3), (-R * .7, R * .3), (-R * .4, R * .6)])
        if l == 3: s.fill(lambda x, y, u, v, lit: ('s' if (u * .45 + 30) % 1 < .3 and lit < .2 else 'u' if (u * .45 + 30) % 1 < .3 else 'w') if v < -R * .62 + 1.6 * (soft(u * 1.6 + 30, 4, sd) - .5) + .02 * u * u else None)
    else:                                                # burst open: crystals stand up out of the break
        T = [(-.1, 1.15, .3, -.06), (.45, .74, .2, .3), (-.6, .6, .18, -.3)] + [(.85, .4, .13, .4)] * (l == 3); base = lambda u: R * .42 + .3 * u
        def f(x, y, u, v, lit):
            h = base(u) - v
            if h < 0: return 'k' if h > -1 else None
            for m, H, w, k in T:
                m, H, w = m * R, H * R, max(1, w * R); e = u - m - h * k; q = w if h < H - w * 1.7 else max(0, (H - h) / 1.7 + .15)
                if abs(e) <= q and h < H: z = s.at(1, 0); p = e / w * (1 if z[0] * .55 + z[1] * .85 > 0 else -1); return 'W' if p < -.05 else 'y' if p < .55 else 'b'
            return 'k' if h < R * .62 + 2.4 * (soft(u * 1.4 + 9, 5, 3) - .5) + (R * .45 if abs(u + .1 * R) < R * .28 else 0) else None
        s.fill(f)
    px = {**dict.fromkeys(ink(dict.fromkeys(on, 'u')), 'k'), **s.px}
    if look == 'b':
        for a in ((-1.9, -1.2) if l == 1 else (-2.2, -1.6, -1.0)):
            for d in ((R, R + 1) if l == 1 else (R, R + 1, R + 2)): px[round(math.cos(a + ang) * d), round(math.sin(a + ang) * d)] = 's' if d < R + 2 else 'u'
        if l == 3:
            for q in range(2):                           # roots still on it
                for d in range(4): a = ang + 1.1 + q * .9 + math.sin(d * .9 + q) * .2; px[round(math.cos(a) * (R + d)), round(math.sin(a) * (R + d))] = 'u' if d < 2 else 'w'
    return px
class Rock(OLD['Rock']):
    def cell(s):
        lk = LOOK[0]
        if s.l != 2: return dict(field_stone(lk, s.l, s.R, s.ang, s.sd, s.big > .75))
        q = OLD['Rock'].cell(s); px = {p: SLAB[lk].get(c, c) for p, c in q.items()}; flip = 1 if math.cos(s.ang) >= 0 else -1; tilt = math.sin(s.ang) * .8
        for (x, y), c in list(px.items()):
            if q[x, y] == 'k': continue
            u, v = spun(x, y, tilt)
            if lk == 'a' and (abs(v) < .55 and abs(u) < 5.5 or abs(v) < 2.4 - .25 * u * flip and (u * flip + abs(v) * .5 + 30) % 2.2 < .9 and -5 < u * flip < 4): px[x, y] = 'W' if v < .6 else 'y'
            if lk == 'b' and (abs(u * flip - 2 - math.sin(v)) < .7 or abs(v - .5 * math.sin(u) + .3 * u * flip) < .7): px[x, y] = 'u' if v < 1 else 'w'
            if lk == 'c' and abs(v - 1.5 * math.sin(u * .8 * flip)) < .75: px[x, y] = 'W' if u < -2 else 's'
        if lk == 'b':
            for m in (-3, 0, 3): a, b = math.cos(tilt), math.sin(tilt); v = -4.6 - 1.4 * abs(math.sin(s.ang)); px[round(m * a - v * b), round(m * b + v * a)] = 's'; px[round((m + .6) * a - (v - 1) * b), round((m + .6) * b + (v - 1) * a)] = 'u'
        return px
    def burst(s):
        if not s.on: return
        s.on = False; c = s.c; cue(c, 'break'); px = s.cell(); [c.pieces.append(Piece(q, s.x + mx, s.y + rnd.uniform(-2, 3), max(0, s.up + s.R - my), mx * .16 + s.vx * .22, rnd.uniform(-.6, .6) + s.vy * .15, rnd.uniform(1, 2.6), spin=.15, rest=14)) for q, mx, my in parts(Cell(px), pick(s.l, 4, 6, 9), s.sd)]
        c.burst(CRUMBS[LOOK[0]][s.l - 1], s.x, s.y, s.up + s.R, pick(s.l, 7, 9, 14), 1.9, lift=1.6, shape='chip', rest=12, life=22); c.dust(s.x, s.y, 6, 1); relics(c, s.l, s.x, s.y, pick(s.l, 2, 2, 4), s.up + s.R, s.vx * .2)
    def send(s, v=None, side=0):
        if s.mode == 'sent' or not s.on: return
        v = v or pick(s.l, 6.4, 5.4, 5.8); s.mode = 'sent'; s.k = 1; s.vx, s.vy = s.r.flat(v, side); s.vy *= 1.1; s.up = max(s.up, 4); s.vu = pick(s.l, .3, .5, 0); cue(s.c, 'tock'); crack_(s.c, s.l, s.x, s.y + 2, s.up + s.R, 1.1); s.r.freeze(1); W = []; C = LANE[LOOK[0]][s.l - 1]
        def d(sc, t):
            if s.on and s.mode == 'sent' and (s.l < 3 or abs(s.vx) + abs(s.vy) > 2): W.append((s.x, s.y, s.up + s.R, t))
            px = {}; N = pick(s.l, 4, 5, 6)
            for (x0, y0, z0, a), (x1, y1, z1, b) in zip(W, W[1:]):
                n = max(1, round(math.hypot(x1 - x0, y1 - y0)))
                for i in range(n):
                    k = 1 - (t - lerp(a, b, i / n)) / N
                    if k <= 0: continue
                    X, Y = lerp(x0, x1, i / n), lerp(y0 - z0, y1 - z1, i / n); w = s.R * (.1 + .6 * k)
                    for q in range(-math.ceil(w), math.ceil(w) + 1):
                        if abs(q) <= w and k > .1 + .85 * noise2(q, s.sd): g = (round(X), round(Y + q)) if abs(s.vx) >= abs(s.vy) else (round(X + q), round(Y)); px[g] = C[0 if q < -w * .3 else 1 if q < w * .45 else 2]
            if px: x, y = round(s.x), round(s.y); sc.put(Cell(ink({(a - x, b - y): v for (a, b), v in px.items()})), x, y, shadow=False, z=-.5)
        s.c.each.append(d)
for _n, _f in dict(head=head, mast=mast, sheds=sheds, slam=slam, crack_=crack_, Rig=Rig, Rock=Rock).items(): setattr(B, _n, _f)      # his moves, this file's clothes
WORDS = dict(a=('A FAN SHELL OUT OF AN OLD SEA', 'LAYERS OF AN OLD SEA, A FISH IN THEM', 'THE SPINE OF A SEA SNAKE IN IT'), b=('BARE ROCK, STRAPS OF ROOT ROUND IT', 'ROOTS HOLD THE BLOCK, NOT HOOPS', 'AN OLD MILL WHEEL, WHEAT GROWN IN IT'), c=('BROKEN OPEN, CRYSTAL INSIDE', 'BLACK ROCK, VEINS OF GOLD', 'BROKEN THROUGH TO THE CLEAR STONE'))
def carried(level):                                      # he stands, walks, runs, stands: only the head on his shoulder lives
    c = Field2(); r = Rig(c, 36, 64, level)
    def go(): yield from r.stand(20); yield from r.go(36); yield from r.go(44, run=True); yield from r.stand(35)
    return reel(c, go(), 95)
def worn(look, name):
    def film(level):
        LOOK[0] = look; rnd.seed(11); random.seed(5); say = keys.say; first = [True]
        def said(w): say(WORDS[look][level - 1] if first[0] else w); first[0] = False
        keys.say = said
        try: return (keys.say(''), carried(level))[1] if name == 'arms' else B.SCENES[name](level)
        finally: keys.say = say
    return film
SCENES = {f'{k}_{n}': worn(k, m) for k in 'abc' for n, m in (('arms', 'arms'), ('light', 'a_light'))}; LEVELS = {}
