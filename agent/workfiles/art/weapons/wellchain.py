# wellchain.py: the Well Chain, three sets: a Out Empty Back Full, b What Lies in the Well, c Where the Hook Lies (agent/plans/weapons.txt)
# one live chain in the world's own room (x, y along the ground, z up): Rig pins its first link in his hand, drives or drops the head, the links between are simulated
from arms import *
import keys
from show import Piece
EASE['drop'] = lambda t: t ** 3.2; EASE['creep'] = lambda t: t ** .6
YF = .72                                                # a px of depth on the ground as the camera sees it
DIRS = dict(right=(1, 0), left=(-1, 0), up=(0, -1), down=(0, 1))
def rows(t, tab={}): R = t.split(); return {(x - len(R[0]) // 2, y): tab.get(c, c) for y, r in enumerate(R) for x, c in enumerate(r) if c != '.'}
def turn(px, ang, sx=1.0, snap=9):                              # a drawn thing turned round 0,0 clockwise, nearest px; sx: opened or shut across
    m = round(ang / 90) * 90; ang = m if abs(ang - m) < snap else ang; a = math.radians(ang); u, v = math.cos(a), math.sin(a); r = max(max(abs(x), abs(y)) for x, y in px) * 1.5 + 2; out = {}
    for x in range(-round(r), round(r) + 1):
        for y in range(-round(r), round(r) + 1):
            c = px.get((round((x * u + y * v) / sx), round(-x * v + y * u)))
            if c: out[x, y] = c
    return out
def mid(px): xs, ys = [x for x, _ in px], [y for _, y in px]; a, b = (min(xs) + max(xs)) // 2, (min(ys) + max(ys)) // 2; return {(x - a, y - b): c for (x, y), c in px.items()}
def fn(f, w, h): return {(x, y): c for x in range(-w, w + 1) for y in range(-h, h + 1) if (c := f(x, y))}
BUCKET = rows('...bbb... .bb...bb. .b.....b. nWyWyyWyn yWyyybbbn souoouuuw souoouuuw yWybbbbnn .soouuuw. .soouuuw. .nyybbnn.')
GRAPNEL = rows('......s...... .....o.u..... ......u...... W.....s.....W so....o....os so....o....uo .ou..sou..uo. .oouooouuouu. ..uuuoouuuu.. ....wouuw.... .....wuw.....')
def _shoe(x, y):                                        # the crane's horseshoe: poles down, steel shoes, a riveted yoke
    y -= 2
    if y < 0: return ('y' if x < 0 else 'b') if abs(x) == 1 and y > -3 else None
    v = y - 7; r = math.hypot(x, v)
    if v <= 0: ok = 3 <= r <= 7.4
    else: ok = 3 <= abs(x) <= 7.4 and v <= 6
    if not ok: return
    if v > 3: return 'W' if x in (-7, -6, 3) else 'y' if abs(x) < 6 or x < 0 else 'b'
    if v == 3: return 'n'
    if (x, y) in ((-1, 1), (0, 1), (1, 1)): return 's'
    return 'e' if r > 5.4 and x < -2 and v < -2 else 'w' if x > 4 or (x < 0 and r < 4.2) else 'r'
MAGNET = fn(_shoe, 9, 18)
HEADS = (BUCKET, GRAPNEL, MAGNET); DEEP = (11, 11, 15); PITCH = (4, 5, 6)
# iron that lay in the soil (level 3) and what else flies: each a small drawn thing round its middle
def _gear(x, y): r = math.hypot(x, y); return None if r < 1.2 or r > 4.7 or r > 3.3 and math.cos(6 * math.atan2(y, x)) < .1 else 'y' if x + y < -2 else 'b' if x + y < 3 else 'n'
def _wheel(x, y): r = math.hypot(x, y); a = math.degrees(math.atan2(y, x)) % 60; return ('o' if x + y < -1 else 'u') if 5.2 < r < 7.4 else 'u' if r < 1.8 else 'w' if r <= 5.2 and (a < 9 or a > 51) else None
IRON = dict(gear=fn(_gear, 5, 5), wheel=fn(_wheel, 8, 8), plate=mid(rows('yWWyyyy. yybbbyyb ybsbbbsb ybbbbub. ybbuubbn .bsbbbsn .bbnnnn.')), shoe=mid(rows('.yyb. yb.bn y...n b...n bn.nn')), nail=mid(rows('yWy .b. .b. .b. .n.')),
    pipe=mid(rows('oou .ou .ou .ou .ou .ou .ou .ou oou uuw')), spike=mid(rows('.y. .yb .yb yyb .yb .bn .bn .bn .bn .n. .n.')), kettle=mid(rows('....bbb.... ..bb...bb.. .b..yyb..b. ..yyybbbn.. yyWbbbbbnyy .bybbbbbnb. ..ybbbbbn.. ...bbbbn...')),
    anvil=mid(rows('WWWWWWWWWWW.. .yyybbbbbbbbb ...ybbbbbn... ....ybbn..... ...yybbbn.... ..yybbbbbnn..')), plough=mid(rows('........o....... .......ou....... ......ou........ yW...oou........ .yyyouu......... ..yybbuuuuuuuuoo ...ybbbn........ ....bbbbn....... .....nnnnn......')))
IRON.update(rail=fn(lambda x, y: None if abs(x) > 2 or abs(y) > 15 or y < -13 + 2 * abs(x - 1) else ('s' if y % 9 == 0 else 'n') if x == 0 and y % 9 in (0, 1) else 'o' if x < -1 and noise2(y // 4, 3) > .5 else 'y' if x < 0 else 'b' if x < 2 else 'n', 3, 16),
    gate=fn(lambda x, y: None if abs(x) > 9 or abs(y) > 12 or (y < -8 and x % 4) or (x == 9 and y > 2) else 'y' if y in (-7, 7) else 'b' if y in (-6, 8) else 'y' if x % 4 == 0 and y < 0 else 'b' if x % 4 == 0 else None, 10, 13))
BIG = ('rail', 'spike', 'rail', 'plough', 'rail', 'wheel', 'spike', 'plate', 'pipe', 'rail', 'spike')
KINDS = ('plate', 'gear', 'nail', 'shoe', 'spike', 'pipe', 'nail', 'wheel', 'gear', 'nail', 'plate', 'spike')
LUMP = ((0, 19, 'plate', 20), (-7, 17, 'gear', 0), (7, 18, 'shoe', 70), (-3, 24, 'spike', 50), (6, 25, 'gear', 30), (-11, 21, 'nail', 100), (0, 28, 'wheel', 0), (12, 22, 'pipe', 60), (-9, 28, 'plate', 50), (9, 31, 'spike', -40), (-15, 25, 'shoe', 20), (1, 36, 'plate', 0))
SOIL = dict(sand=('s', 'o'), beach=('s', 'o'), heath=('i', 'p'))
def land(c, px): a = SOIL.get(c.place, ('g', 'g')); return {q: a[0] if v == 'l' else a[1] if v == 'g' else v for q, v in px.items()}
def sod(k, seed=0):                                     # a clod with its turf on: k 0..1; the grass is on the far side of the claws, roots hang out of the break
    R = 3 + 6.5 * k; px = {}; lo = 9
    for x in range(-14, 15):
        for y in range(-12, 13):
            r = math.hypot(x / 1.18, y) + 2.6 * (soft(x + 20 + seed, y + 20, 3) - .5)
            if r < R: px[x, y + lo + round(R * .5)] = ('l' if noise2(x, y, 3) > .86 else 'g') if y > R * .34 + 2 * noise2(x, seed) else 'k' if R > 6 and noise2(x // 2, y // 2, 6) > .9 else 's' if noise2(x, y, 9) > .96 else 'w' if x > R * .2 or noise2(x // 2, y // 2, 4) > .6 else 'u'
    return px
def mud(k, t=0):                                        # level 1: a wet heap over the brim, water sheets down its lit side
    R = 3.5 + 5 * k; px = {}
    for x in range(-11, 12):
        for y in range(-9, 10):
            r = math.hypot(x / 1.15, y) + 1.6 * (soft(x + 9, y + 9 + t // 4, 5) - .5)
            if r < R: px[x, y + 3] = 'W' if x < -R * .3 and y < -R * .35 else 'y' if y < -R * .2 and soft(x, y + t // 3, 2) > .42 else 'w' if x > R * .25 or y > R * .4 else 'u'
    for i in range(3): 
        for y in range(round((3 + 5 * noise2(i, t // 5)) * k)): px[(-6, 1, 6)[i], 3 + round(R * .8) + y] = 'y' if i == 0 else 'u'
    return px
def headpx(L, ang, load=0, jaw=1.0, t=0, thing=None):   # attached at 0,0, hanging down at ang 0
    q = {}
    if thing: q.update(thing)
    elif load > .05:
        if L == 1: q.update(mud(load, t))
        elif L == 2: q.update(sod(load))
    if L == 1 and load > .05 and not thing: b = turn({**BUCKET, **q}, ang)
    else: b = {**turn(q, ang), **turn(HEADS[L - 1], ang, jaw if L == 2 else 1)} if q else turn(HEADS[L - 1], ang, jaw if L == 2 else 1)
    if L == 3 and load > .05 and not thing:
        a = math.radians(ang); o = {}
        for i, (x, y, k, r) in enumerate(LUMP[:max(1, round(load * len(LUMP)))]): p = turn(IRON[k], ang + r); X, Y = round(x * math.cos(a) - y * math.sin(a)), round(x * math.sin(a) + y * math.cos(a)); o = {**{(X + u, Y + v): c for (u, v), c in ink(p).items()}, **o}
        return {**o, **ink(b)}
    return ink(b)
def later(c, n, g):                                     # once, n frames on; a freeze does not call it twice
    t0 = c.t; done = []
    c.each.append(lambda sc, t: (done.append(1), g()) if t >= t0 + n and not done else None)
def links(L, P, seed=0):                                # the chain along screen points P, 3 a link apart: a flat ring, one on edge, a flat ring
    px = {}; s = 0; p = PITCH[L - 1]; w = (1, 1.3, 1.8)[L - 1]; A, B, E = (('y', 'b', 'W'), ('o', 'u', 's'), ('y', 'n', 'W'))[L - 1]
    for (x0, y0), (x1, y1) in zip(P, P[1:]):
        d = math.hypot(x1 - x0, y1 - y0)
        if d < .01: continue
        ux, uy = (x1 - x0) / d, (y1 - y0) / d; nx, ny = (-uy, ux) if ux >= 0 else (uy, -ux); m = max(1, round(d * 2))
        for j in range(m):
            x, y = x0 + (x1 - x0) * j / m, y0 + (y1 - y0) * j / m; q = (s + d * j / m) / p; i = int(q); f = (q - i) * p
            if i % 2: px[round(x), round(y)] = E if f < p * .5 else A
            else:
                if f < 1 or f > p - 1: px.setdefault((round(x), round(y)), A)
                else: px[round(x), round(y)] = 'k'
                px[round(x - nx * w), round(y - ny * w)] = A; px[round(x + nx * w), round(y + ny * w)] = B
        s += d
    return px
class Rope:                                             # the links between two held ends: weight, ground with friction, fixed length
    def __init__(s): s.p, s.o = [], []
    def tick(s, A, B, length):
        n = max(3, round(length / 3) + 1)
        if len(s.p) != n:
            P = s.p or [list(A), list(B)]; new = lambda P: [[lerp(P[min(len(P) - 2, int(q))][k], P[min(len(P) - 2, int(q)) + 1][k], q - min(len(P) - 2, int(q))) for k in range(3)] for q in (i * (len(P) - 1) / (n - 1) for i in range(n))]
            s.o = new(s.o or P); s.p = new(P)
        seg = length / (n - 1)
        for i in range(1, n - 1):
            p, o = s.p[i], s.o[i]; v = [(p[k] - o[k]) * .84 for k in range(3)]; s.o[i] = p[:]
            if p[2] <= .3: v[0] *= .45; v[1] *= .45
            p[0] += v[0]; p[1] += v[1]; p[2] = max(0, p[2] + v[2] - .55)
        for _ in range(16):
            s.p[0], s.p[-1] = list(A), list(B)
            for a, b in zip(s.p, s.p[1:]):
                d = math.dist(a, b) or .1; g = (d - seg) / d / 2
                for k in range(3): m = (b[k] - a[k]) * g; a[k] += m; b[k] -= m
                a[2], b[2] = max(0, a[2]), max(0, b[2])
        s.p[0], s.p[-1] = list(A), list(B)
        if max(math.dist(p, A) for p in s.p) > length * 1.5: s.p = [[lerp(A[k], B[k], i / (n - 1)) for k in range(3)] for i in range(n)]; s.o = [p[:] for p in s.p]
SLEEVE = dict(right=(1, -11), left=(-2, -11), up=(5, -11), down=(-6, -11))
class Him(Hero):
    """the man of the chain: his body leans (px at his hair, feet planted) and one arm is drawn, shoulder to fist, to where the chain starts; the clip's own fist is painted over"""
    lean = 0; fist = None; two = False; tilt = 0
    def px(s):
        body = dict(super().px()); d = s.dir
        if s.fist is None: return body
        n, i = s.frame_(); g = grip(n, d, i, s.level)
        if g and g[1] > -12:
            near_ = [v for (x, y), v in body.items() if abs(x - g[0]) < 4 and abs(y - g[1]) < 4 and v not in 'kosWe'] or ['w']; c = max(set(near_), key=near_.count)
            for x in range(g[0] - 2, g[0] + 3):
                for y in range(g[1] - 2, g[1] + 3):
                    if body.get((x, y)) in ('o', 's', 'e') and y > -12: body[x, y] = c
        sh = lambda y: round(s.lean * max(0, -y - 2) / 20); body = {(x + sh(y), y): v for (x, y), v in body.items()}
        a, b = SLEEVE[d]; a += sh(b); u, v = s.fist; m = max(1, round(math.hypot(u - a, v - b) * 2)); arm = {}
        for j in range(m + 1):
            q = j / m; x, y = lerp(a, u, q), lerp(b, v, q) + (1.6 * math.sin(q * 3.14) if v > -14 else 0)
            for e, f in ((0, 0), (1, 0), (0, 1), (1, 1)): arm[round(x) + e, round(y) + f] = 'w' if f and abs(u - a) > abs(v - b) or e and abs(u - a) <= abs(v - b) else 'u'
        for e, f, t in ((0, 0, 's'), (1, 0, 'o'), (0, 1, 'o'), (1, 1, 'o'), (0, 2, 'u'), (1, 2, 'u'))[:4 if v < -14 else 6]: arm[u + e, v + f - (v > -14)] = t
        arm = ink(arm); back = d == 'up' or v < -14
        q = {**arm, **body} if back else {**body, **arm}
        if s.tilt < -60:                                # flying boots ahead: the legs the cloak hides on the ground
            L_ = {(x + e, y): ('s' if y == 6 else 'k' if y > 3 else 'w' if e else 'u') for x in (-4, 1) for e in range(3) for y in range(-3, 7 - (x < 0) * 2)}; q = {**ink(L_), **q, **{p: v for p, v in L_.items() if p[1] > -1}}
        return turn({(x, y + 10): v for (x, y), v in q.items()}, s.tilt) if s.tilt else q
FLOW = ('Wyyb', 'soou', 'Wrrw')
class Rig:
    """him and the chain in one timeline. at: the head's shackle in the world; mode back (slung over his shoulder), out (driven), lie (on the ground), load 0..1 what it carries"""
    def __init__(s, c, x, y, L, dir='right'):
        s.c, s.L = c, L; s.prey = []; s.thin = False; s.h = Him(c, x, y, L, dir); s.frame = None; s.rope = Rope(); s.tail = [0, 0, 0, 0]; s.mode = 'back'; s.at = [x, y, 12]; s.a = 0; s.ang = 0; s.load = 0; s.jaw = 1; s.slack = 1.02; s.trace = []; s.fat = 1.0; s.thing = None; s.wash = None; s.taut = 0; s.coil = 0; s.bury = 0; s.look_ = None; s.sunk = False; s.wet = False; s.t = 0; s.plane = None
        c.acts.append(s); s.solid = False; s.hidden = False; s.x, s.y = x, y; s.free = False
    def tick(s): pass
    @property
    def F(s): return DIRS[s.h.dir]
    def hand3(s):                                       # his fist in the world; one place for the chain's first link and the arm
        q = s.h.fist or HOLD[s.h.dir]; f = -1 if s.h.dir == 'left' and s.h.fist is None else 1; return [s.h.x + q[0] * f + (1 if f > 0 else 0), s.h.y + (1 if s.h.dir != 'up' else -1), max(1, -q[1] + s.h.lift)]
    def aim(s, own=None, snap=False):                   # where the fist goes: out along the chain, round his shoulder; two: both hands before him
        h = s.h; d = h.dir; X, Y = s.at[0] - h.x, s.at[1] - s.at[2] - (h.y - 12 - h.lift); r = math.hypot(X, Y) or 1; X /= r; Y /= r
        if own: g = (own[0] * h.f - (h.f < 0), own[1])
        elif h.two: g = dict(right=(9, -9), left=(-10, -9), up=(-1, -14), down=(-1, -7))[d]
        elif d == 'up': g = (6 + 3 * X, -13 + 8 * Y)
        elif d == 'down': g = (-7 + 4 * X * (Y > 0), -12 + (7 if Y > 0 else 9) * Y)
        else: g = (X * 10 - (X < 0), -12 + Y * (14 if Y < 0 else 5))
        p = h.fist; k = 1 if snap or p is None else .75; p = p or g; h.fist = (round(lerp(p[0], g[0], k)), round(lerp(p[1], g[1], k)))
    def pull(s, want=None):                             # he leans against what hangs on the chain
        h = s.h; X = s.at[0] - h.x; g = want if want is not None else 0 if h.dir in ('up', 'down') and abs(X) < 9 else -math.copysign(1.2 + s.L * .5 + 1.5 * s.load, X) if s.slack <= 1.03 else 0; h.lean += (g - h.lean) * .55
    def flat_(s, a, z, R):                              # round him, a: 0 ahead, 90 to his near side (right: down the view)
        (fx, fy), f = s.frame or (s.F, s.h.f); r = math.radians(a); u, v = math.cos(r) * R, math.sin(r) * R; X, Y = (u * f, v) if fy == 0 else (-fy * v, fy * u); return [s.h.x + X, s.h.y + Y * YF, z]
    def over_(s, el, R):                                # over his head; up and down the view it goes out over his shoulder, a slanted fan, never one line
        fx, fy = s.F; r = math.radians(el); return [s.h.x + fx * math.cos(r) * R + fy * -.62 * R * max(0, math.sin(r)), s.h.y + 1 + fy * math.cos(r) * R * YF, max(0, 13 + s.h.lift + math.sin(r) * R)]
    def polar(s, over, goal):                           # where it is now in the plane of the next swing
        (fx, fy), f = (s.F, s.h.f) if over else s.frame or (s.F, s.h.f)
        if over: X = (s.at[0] - s.h.x) * fx + (s.at[1] - s.h.y) / YF * fy; Z = s.at[2] - 13 - s.h.lift; e = math.degrees(math.atan2(Z, X)); e += 360 if e < -90 else 0; return e, math.hypot(X, Z)
        X, Y = s.at[0] - s.h.x, (s.at[1] - s.h.y) / YF; u, v = (X * f, Y) if fy == 0 else (Y * fy, -X * fy); a = math.degrees(math.atan2(v, u)); a += 360 * round((goal[0] - a) / 360); return a, s.at[2], math.hypot(X, Y)
    def b(s, clip, i, n, to=None, how='both', go=0, side=0, lift=None, smear=False, world=None, load=None, dir=None, each=None, hand=(0, 0), at=None, jaw=None, slack=None, fat=None, start=None, lean=None):
        """to: (el, R) over his head, 90 up; (a, z, R) round him flat; world: a place; none: it stays where it lies. at: a fist place of its own, lean: px at his hair"""
        h = s.h; h.dir = dir or h.dir; h.act, h.i, h.held = clip, i, False; o = (h.x, h.y, h.lift, s.load, s.jaw); w0 = s.at[:]; s.mode = 'out' if to or world or s.mode == 'back' else s.mode; P0 = start or (s.polar(len(to) == 2, to) if to else None); s.slack = slack or s.slack; s.fat = fat or s.fat
        for k in range(n):
            t = EASE[how]((k + 1) / n); u = EASE[how](k / n); fx, fy = s.F
            for m in range(1, 13 if smear else 2):
                q = lerp(u, t, m / 12) if smear else t; h.x, h.y = o[0] + go * q * fx, o[1] + (side + go * fy * .8) * q
                if lift is not None: h.lift = lerp(o[2], lift, q)
                if to: V = [lerp(a_, b_, q) for a_, b_ in zip(P0, to)]; s.at = s.over_(*V) if len(to) == 2 else s.flat_(*V)
                elif world: s.at = [lerp(w0[j], world[j], q) for j in range(3)]
                if smear: s.trace.append((s.at[0], s.at[1], s.at[2], s.c.t + m / 12, [h.x, h.y, 13 + h.lift]))
            if load is not None: s.load = lerp(o[3], load, t)
            if jaw is not None: s.jaw = lerp(o[4], jaw, t)
            each and each(k); s.pull(lean); s.aim(at(k) if callable(at) else at); yield
    def lie(s): s.mode = 'lie'; s.at[2] = 0
    def carry(s, n=9, clip='back_cut'):                 # hand over hand it comes in and swings up over his shoulder
        h = s.h; s.thing = None; w = s.at[:]; l0 = s.load; lf = h.lift; s.frame = None; h.two = False
        for k in range(n):
            t = EASE['both']((k + 1) / n); f = -1 if h.dir == 'left' else 1; e = s.back(); q = 1 - t; m = [lerp(w[0], e[0], .55) + 4 * f * (h.dir in ('left', 'right')), h.y, max(w[2], 34)]; h.act, h.i = clip, min(2, k * 3 // n); h.lift = lf * q
            s.at = [q * q * w[j] + 2 * q * t * m[j] + t * t * e[j] for j in range(3)]; s.load = l0 * q; s.slack = 1.04; s.pull(-2 * f * q); s.aim((lerp(9, 4, t), -9 - 4 * math.sin(t * 3.14))); yield
        s.mode = 'back'; s.tail = [0, 0]; h.act, h.i, h.fist, h.lean = 'idle', 0, None, 0; yield
    def back(s): f = s.h.f; return [s.h.x + dict(right=-1, left=1, up=0, down=0)[s.h.dir] * (9.5, 11, 12)[s.L - 1] + (up_ := dict(up=1, down=3).get(s.h.dir, 0)), s.h.y + dict(up=2, down=-3).get(s.h.dir, 1), (9, 12, 11)[s.L - 1] + (s.h.dir == 'up') + s.h.lift]
    def stand(s, n, dir=None):
        h = s.h; s.mode = 'back' if s.mode == 'out' else s.mode
        if n > 140: s.c.end = len(s.c.sc.frames); n = 15
        for _ in range(n):
            h.dir = dir or h.dir; h.act = 'idle'; h.lean *= .5
            if s.mode == 'back': h.fist = None
            else: s.aim()
            yield
    def go(s, dx=0, dy=0, run=False, keep=False):       # keep: his face stays where it is
        h = s.h; d = h.dir
        for _ in Man.go(h, dx, dy, run):
            if keep: h.dir = d
            h.held = False; h.lean = 0
            if s.mode == 'back': h.fist = None
            else: s.aim()
            yield
    def roll(s, dx=44, n=13): s.hidden = True; yield from Man.roll(s.h, dx, n); s.hidden = False
    def draw(s, sc):
        h, L = s.h, s.L; s.t += 1; A = s.hand3(); s.x, s.y = h.x, h.y; vx, vy = h.vx * h.f, h.vy
        s._smear(sc)
        if s.hidden: return
        idle = h.act in ('idle', 'move', 'run', 'walk', 'hurt')
        if s.mode == 'back':
            B = s.back(); g = 1.0 * vx + .8 * math.sin(s.t * .09); s.tail[1:] = s.tail[1:] if len(s.tail) > 1 else [0]
            s.tail[1] = (s.tail[1] + (g * 9 - s.tail[0]) * .16) * .82; s.tail[0] += s.tail[1]; d = h.dir; f = h.f; rest = (dict(right=4, left=-4, up=0, down=0), dict(right=18, left=-18, up=8, down=-14), dict(right=62, left=-62, up=28, down=-64))[L - 1][d]; an = rest + s.tail[0] * f if d in ('left', 'right') else rest + 5 * math.sin(s.t * (.45 if h.act in ('walk', 'run') else .1))
            s.ang = an; z = B[2] + (abs(math.sin(s.t * .5)) if h.act in ('walk', 'run') else 0); s.at = [B[0], B[1], z]; e = headpx(L, an, 0, .85 + .15 * math.sin(s.t * .13), s.t); sc.put(Cell(e), B[0], h.y, lift=z, shadow=False, z=-.4 if d == 'down' else .52)
            hx, hy = A[0], h.y - A[2]; bx, by = B[0], h.y - z; j = 1.4 * math.sin(s.t * (.5 if h.act in ('walk', 'run') else .11)) - 1.2 * vx * f; W = 8 + L
            run = links(L, [(hx, hy), (lerp(hx, bx, .45), min(hy, by) + (0 if d != 'down' else 3)), (bx, by)]); loose = links(L, [(hx, hy + 1), (hx + j * .3, hy + W * .5), (hx + j, hy + W)]); put = lambda px, z: sc.put(Cell({(x, y - round(h.y)): v for (x, y), v in ink(px).items()}), 0, round(h.y), shadow=False, z=z)
            put(run, .53 if d != 'down' else .53); put(loose, .54 if d != 'up' else .43); s.fist(sc, A); s.live(sc); return
        D = math.dist(A, s.at); s.rope.tick(A, s.at, max(4, D * 1.005, D * s.slack)); P = s.rope.p
        q = P[max(0, len(P) - 4)]; q = [h.x, h.y, 13 + h.lift] if s.trace and s.c.t - s.trace[-1][3] < .5 else q; dx, dy = s.at[0] - q[0], (s.at[1] - s.at[2]) - (q[1] - q[2]); goal = math.degrees(math.atan2(-dx, dy)) if abs(dx) + abs(dy) > 1 else s.ang; goal = s.look_ if s.look_ is not None else goal
        s.ang += ((goal - s.ang + 180) % 360 - 180) * (.9 if s.mode == 'out' else .3)
        S = [(p[0], p[1] - p[2]) for p in P]; low = [p[1] < h.y - 1 or p[2] < 2 for p in P]; seg = []
        for i, p in enumerate(S):
            if seg and seg[-1][0] != low[i]: seg[-1][1].append(p); seg.append((low[i], [p]))
            elif seg: seg[-1][1].append(p)
            else: seg.append((low[i], [p]))
        for lo, q in seg:
            if len(q) < 2: continue
            y = max(1, round(min(h.y - .6, sum(b for _, b in q) / len(q)))) if lo and sum(b for _, b in q) / len(q) < h.y else round(h.y); sc.put(Cell({(a, b - y): v for (a, b), v in ink(links(L, q)).items()}), 0, y, shadow=False, z=.45 if not lo else -.5 if y < h.y else .45)
        if s.sunk: idle and s.fist(sc, A); return
        X, Y, Z = s.at; e = headpx(L, s.ang, s.load, s.jaw, s.t, s.thing); e = land(s.c, e) if L == 2 and not s.thing else e; m = max(y for _, y in e)
        if s.mode == 'lie' or Z < 4: e = {(x, y): v for (x, y), v in e.items() if y + Y - Z <= Y + 5 - s.bury}
        r = 5 + L * 2 + 5 * s.load; sc.flat(Cell({(x, y): 'g' for x in range(-20, 21) for y in range(-4, 5) if (x / r) ** 2 + (y / (r * .3)) ** 2 <= 1}), X, Y + 1) if Z > 6 else None
        sc.put(Cell(e), X, Y, lift=Z, shadow=False, z=.5 if Y >= h.y - 3 else 0); idle and s.fist(sc, A); s.live(sc)
    def fist(s, sc, A):                                 # carried: the fist at his chest; in a move the arm of Him has it
        if s.h.dir != 'up' and s.h.fist is None: sc.put(Cell(ink({(0, 0): 'o', (-1, 0): 's', (0, 1): 'u', (-1, 1): 'o'})), A[0], s.h.y, lift=A[2], shadow=False, z=.6)
    def live(s, sc):                                    # what the head does by itself: the bucket slops, the claws shed earth, the magnet has iron hop to it and a spark between its shoes
        c, L = s.c, s.L; X, Y, Z = s.at; a = math.radians(s.ang); D = DEEP[L - 1]; x, z = X - math.sin(a) * D, Z - math.cos(a) * D; mv = abs(s.h.vx) > .5
        if L == 1 and s.t % (5 if mv else 13) == 0: c.bit(x + random.uniform(-3, 3), Y, max(1, z + 7), -s.h.vx * .25, .1, 1.1 if mv else .2, .22, 16, 'Wyyb', shape='flake', rest=9)
        if L == 2 and s.t % (6 if mv else 17) == 0: c.bit(x + random.uniform(-4, 4), Y, max(1, z + 3), 0, .1, .3, .2, 18, 'suuw', shape='chip', rest=12, glow=False)
        if L == 3:
            if s.t % (9 if mv else 21) == 0 and s.mode == 'back': Iron(c, 'nail', X + random.uniform(-9, 14) * -s.h.f, Y + random.uniform(-2, 5), s, wait=0, n=7)
            if s.t % 34 < 5: spark(sc, x - 6 * math.cos(a), Y, z - 6 * math.sin(a) + 1, x + 6 * math.cos(a), z + 6 * math.sin(a) + 1, s.t)
    def _smear(s, sc):                                  # the links of the chain blurred along their way, each its own streak, its tail in tatters; outside them what the head carries
        c = s.c; T = s.trace = [q for q in s.trace if c.t - q[3] < 4]; L = s.L; N = len(T)
        if N < 6: return
        W = (4.5, 6.5, 8)[L - 1] * s.fat * (1 if s.F[0] else 1.4); p = PITCH[L - 1] + (1, 1, .5)[L - 1]; out, behind = {}, set(); run = 0; age = max(0, c.t - T[-1][3]); bx, by = round(s.h.x), round(s.h.y - s.h.lift); G = (L, s.wet)
        for i in range(N - 1):
            a, b_ = T[i], T[i + 1]
            if b_[3] - a[3] > .5: continue
            A = (a[4][0], a[4][1] - a[4][2], a[0], a[1] - a[2]); B = (b_[4][0], b_[4][1] - b_[4][2], b_[0], b_[1] - b_[2]); d = math.hypot(A[2] - B[2], A[3] - B[3]); m = max(1, math.ceil(d * 1.5))
            for j in range(m):
                u = j / m; k = (i + u) / N; hx, hy, x, y = (lerp(A[q], B[q], u) for q in range(4)); D = math.hypot(x - hx, y - hy)
                if D < 8: continue
                ux, uy = (x - hx) / D, (y - hy) / D; r_ = run + d * u; lo = lerp(D - 1, max(12, D * (.8 if s.thin else .56)), min(1, k * 1.25) ** 1.4); hi = D + 4 + W * (.35 + .65 * min(1, k * 1.7)) * (.72 + .56 * soft(r_ * .22, L * 9, 4)); e = lo
                while e < hi:
                    v = _blur(G, k, e - D, e / p, (hi - e), r_, age); X, Y = round(hx + ux * e), round(hy + uy * e); e += .55
                    if v and Y <= by + 34 and not (abs(X - bx) < 7 and by - 23 < Y < by + 1):
                        out[X, Y] = v
                        behind.add((X, Y)) if a[1] < s.h.y - 1 else behind.discard((X, Y))
            run += d
        y = round(s.h.y); al = ink(out); nb = lambda q: q in behind or q not in out and any((q[0] + e, q[1] + f) in behind for e, f in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        for px, z in (({q: v for q, v in al.items() if nb(q)}, -.6), ({q: v for q, v in al.items() if not nb(q)}, .43)): px and sc.put(Cell({(a, b - y): v for (a, b), v in px.items()}, True), 0, y, shadow=False, z=z)
LOADS = {(1, False): 'Wyybn', (2, False): 'souww', (3, False): 'younk', (1, True): 'WWyyb', (2, True): 'syuuw', (3, True): 'Wbnnk'}
def _blur(G, k, off, q, rim, run, age):                 # k 0 tail .. 1 now, off: px beyond the shackle, q: which link, rim: px to the outer edge
    L, wet = G; i = int(q); g = q - i; torn = (1 - k) * 1.05 + age * .17
    if off < 1:                                         # a flat link: two rails and the dark between; one on edge: one bright streak
        if noise2(int((run + i * 5) / 11), i, 11) < .1 + torn * .85 or (run + i * 4.7) % 11 < 1.3 + torn * 2: return
        if i % 2: return ('W', 's', 'y')[L - 1] if .3 < g < .62 and k > .45 else ('y', 'o', 'b')[L - 1] if g < .8 else ('b', 'u', 'n')[L - 1]
        return ('b', 'u', 'n')[L - 1] if g < .3 or g > .72 else ('n', 'w', 'k')[L - 1] if k > .5 else None
    T = LOADS[G]; c = noise2(int(run / 7), int(off / 2.4), 3 + L)
    if c < torn * .9 - .1 or rim < 3 and noise2(int(run / 4), 2, 5) < .35 + torn * .5: return
    if L == 3 and not wet: return 'r' if off < 3 and k > .7 else 's' if c > .93 else T[1] if c > .66 else T[0] if rim < 2.4 and k > .5 else T[2] if c > .5 else T[3]
    return T[0] if rim < 2 + 1.5 * k and k > .3 else T[1] if rim < 4.5 else T[2] if c > .45 else T[3]

HOLD = dict(right=(4, -9), left=(4, -9), up=(4, -10), down=(-5, -8))          # the hand at his chest, the chain goes up over the shoulder
def spark(sc, x0, y, z0, x1, z1, t):                    # the arc between two poles
    px = {}; n = 9
    P = [(lerp(x0, x1, i / n), lerp(-z0, -z1, i / n) + (3 * noise2(i, t) - 1.5 + 2.5 * math.sin(i / n * 3.14)) * (0 < i < n)) for i in range(n + 1)]
    for a, b in zip(P, P[1:]):
        for j in range(4): px[round(lerp(a[0], b[0], j / 4)), round(lerp(a[1], b[1], j / 4))] = 'W' if t % 3 else 'y'
    sc.put(Cell(px, True), 0, y, shadow=False, z=.6)
class Iron:
    """a piece of old iron: to the magnet (rig, n frames), or out of a burst to its place in the ground, where it stands stuck and flies home at the end"""
    def __init__(s, c, kind, x, y, to=None, wait=0, n=9, high=8, up=0, stay=36, rig=None, ang=None): s.c, s.px, s.x, s.y, s.up, s.to, s.wait, s.n, s.high, s.stay, s.rig, s.t0 = c, IRON[kind], x, y, up, to, wait, n, high, stay, rig, c.t; s.kind = kind; s.done = set(); s.r = random.uniform(-1, 1); s.ang = random.uniform(-38, 38) if ang is None else ang; c.each.append(s)
    def dirt(s, x, y, n=2): s.c.burst('uuw', x, y, 1, n, 1.1, lift=1.3, shape='chip', rest=12, glow=False)
    def __call__(s, sc, t):
        q = t - s.t0 - s.wait
        if q < 0: return
        if isinstance(s.to, Rig):                       # out of the soil into the magnet, slow then fast
            if q >= s.n: return
            if q == 0: s.dirt(s.x, s.y); s.c.lies.append((Cell({(0, 0): 'k', (1, 0): 'k', (-1, 0): 'w', (0, -1): 'w'}), s.x, s.y)) if False else None
            k = EASE['into']((q + 1) / s.n) if q else .02; R = s.to; a = math.radians(R.ang); D = DEEP[2]; X, Y, Z = R.at[0] - math.sin(a) * D, R.at[1], R.at[2] - math.cos(a) * D; sc.put(Cell(ink(turn(s.px, s.r * 200 * k))), lerp(s.x, X, k), lerp(s.y, Y, k), lift=lerp(2, Z, k) + 9 * math.sin(k * 3.14), shadow=False, z=.6); return
        x1, y1 = s.to; n = s.n
        if q < n: k = (q + 1) / n; sc.put(Cell(ink(turn(s.px, s.ang + 500 * s.r * (1 - k)))), lerp(s.x, x1, k), lerp(s.y, y1, k), lift=lerp(s.up, 3, k) + s.high * 4 * k * (1 - k), shadow=False, z=.2); return
        if q == n: s.dirt(x1, y1, 4)
        j = q - n
        if j < s.stay:
            m = max(y for _, y in s.px); p = {(x, y): v for (x, y), v in ink(turn(s.px, s.ang + 7 * math.sin(j * 1.7) * max(0, 1 - j / 7))).items() if y <= m * .45}; sc.flat(Cell({(x, y): 'w' if abs(x) < 4 else 'g' for x in range(-6, 7) for y in range(-1, 3) if (x / 6) ** 2 + (y / 2) ** 2 < 1}), x1, y1 + 1); sc.put(Cell(p), x1 + (j > s.stay - 6) * (j % 2), y1, lift=m * .45 - 1, shadow=False); return
        j -= s.stay; R = s.rig
        if R and j < 8:
            k = EASE['into']((j + 1) / 8); X, Y, Z = R.at
            for g in R.prey:
                if not g.hidden and g not in s.done and abs(g.x - lerp(x1, X, k)) < 12 and (x1 - g.x) * (X - g.x) <= 0 and g.hits < 9: s.done.add(g); g.hit(-1.2 * R.h.f, 0, 1.4, 20, 0, cut=10, size=1)
            sc.put(Cell(ink(turn(s.px, s.ang + 300 * k * s.r))), lerp(x1, X, k), lerp(y1, Y, k), lift=lerp(3, max(4, Z - 8), k) + 10 * math.sin(k * 3.14), shadow=False, z=.6)
        elif not R and j < 8: sc.put(Cell({(x, y): v for (x, y), v in ink(turn(s.px, s.ang)).items() if y <= 3 - j}), x1, y1, lift=-j, shadow=False)
# what a blow leaves in the ground and throws up
class Scar:                                             # torn ground, stamped as the head goes; it closes grain by grain
    def __init__(s, c, L, life=46): s.c, s.L, s.px, s.life, s.last = c, L, {}, life, None; c.each.insert(0, s)
    def stamp(s, x, y, w=None, dx=1, dy=0):
        L, t = s.L, s.c.t; p = s.last or (x, y); d = math.hypot(x - p[0], (y - p[1])) ; n = max(1, math.ceil(d * 1.6)); s.last = (x, y); l = math.hypot(x - p[0], y - p[1]) or 1; ux, uy = ((x - p[0]) / l, (y - p[1]) / l) if d > .5 else (dx, dy); w = w or (3.4, 7.5, 6)[L - 1]
        for i in range(n):
            X, Y = lerp(p[0], x, i / n), lerp(p[1], y, i / n)
            for j in range(-round(w * 2) - 3, round(w * 2) + 4):
                e = j / 2; ex, ey = round(X - uy * e), round(Y + ux * e * (.62 if abs(ux) > .5 else 1)); r = abs(e) / (w * (.8 + .4 * soft(X * .4, 5, 7)))
                if r > 1.25: continue
                if L == 1: v = 'k' if -.5 < e < .7 else 'w' if r < .8 else 'l' if e < 0 else 'u'
                elif L == 2:
                    q = (e + w) / (w * 2) * 4; g = q - int(q)
                    if g > .62 or not 0 <= q < 4: 
                        if g > .8 and noise2(ex, ey) > .5: s.px.setdefault((ex, ey), ('l', t))
                        continue
                    v = 'k' if g < .3 else 'w' if g < .5 else 'u'
                else: v = 'k' if noise2(ex // 4, ey // 2, 5) > .86 else 'u' if r < .6 else 'w'
                if r > 1 and noise2(ex, ey) > .4: continue
                s.px[ex, ey] = (v, t)
    def __call__(s, sc, t):
        if s.px: q = {p: v for p, (v, b) in s.px.items() if t - b < s.life and (t - b < s.life * .55 or noise2(*p, 8) > (t - b - s.life * .55) / (s.life * .45))}; q and sc.flat(Cell(q), 0, 0)
def pit(c, L, x, y, W, life=44, grow=2):               # where it bit or fell: 1 a wet hole with mud round it, 2 a crater raked by four claws, 3 broken rust earth
    t0 = c.t; x, y = round(x), round(y); A = {}
    for a in range(-round(W * .62), round(W * .62) + 1):
        for b in range(-round(W * .3), round(W * .3) + 1):
            r = math.hypot(a, b * 2.5) / (W / 2) + .55 * (soft(a * .5 + 30, b + 30, L) - .5)
            if r > 1.08: continue
            if L == 1: v = 'k' if r < .22 else 'y' if r < .5 and b > 0 and noise2(a // 5, b, 3) > .6 else 'n' if r < .56 else 'w' if r < .82 else 'u' if noise2(a // 2, b, 2) > .35 else None
            elif L == 2: v = 'l' if r > .9 else 'u' if r > .7 else 'k' if b < 0 and r < .5 or int(a + b * 1.4 + 80) % 9 < 2 else 'w'
            else: v = 'k' if abs(soft(a * .33 + 9, b * .7 + 9, 5) - .5) < .055 else 'u' if soft(a * .4, b, 3) > .6 else 'w'
            if v: A[a, b] = ((SOIL.get(c.place, ('g',))[0] if v == 'l' else v), r)
    def d(sc, t):
        q = t - t0
        if q < life: g = min(1.2, .5 + q / grow * .7); sc.flat(Cell({p: v for p, (v, r) in A.items() if r < g and noise2(*p, 5) > (q / life - .6) / .4}), x, y)
    c.each.insert(0, d)
DUST = (('W', 'y', 'u', 'w'), ('s', 'o', 'u', 'w'), ('o', 'u', 'w', 'k'))
def open_(px): return {q: v for q, v in ink(px).items() if q in px or q[1] < -1}       # outlined, but open to the ground it rises from
def wave(c, L, x, y, W, H=9, n=22, way=(-1, 1), me=None):  # the dust wave: a low wall of dust thrown up on both sides of the hit, it rolls out over the grass, heads unequal, feet in rags, and thins away
    t0 = c.t; T = {1: 'syuw', 2: 'soow', 3: 'oouw'}[L]; T = ('s', 'o', 'u', 'w'); P = []; sd = round(x * 7 + y)
    for f in way:
        half = W / 2 if me is None or (me.x - x) * f < 0 or abs(me.y - y) > 14 else min(W / 2, max(10, abs(me.x - x) - 8)); m = max(3, round(half / 8) + 1)
        for i in range(m): j = (i + .5) / m; r = noise2(i, sd + f, 3); P.append((f, half * (.42 + .62 * j ** .8), (-9, 6, -3, 10, 1, -6, 5)[(i + (f > 0) * 2) % 7] * (.7 + .5 * L / 3), H * (.3 + .3 * j + .5 * r), i, r))
    def d(sc, t):
        q = (t - t0 + 1) / n
        if q >= 1: return
        o = 1 - (1 - q) ** 1.9; up = min(1, .5 + (t - t0) * .25)
        for f, far, dy, R, i, r in P:
            life = q * (1.25 - .3 * far / (W / 2)) + .1 * r; R2 = R * up * (.75 + .5 * q); px = {}; h = R2 * 1.5 * max(.35, 1 - q * .6); w = R2 * (.8 + .5 * q); roll = (t - t0) * .5
            for a in range(-round(w) - 3, round(w) + 4):
                for b in range(-3, round(h * 1.4) + 3):
                    u = (a * f - b * .35) / w; v = b / h; e = u * u * (1.1 if u > 0 else .7) + (max(0, v) ** 2) * .82 + 1.05 * (soft(a * .75 + 40 + i * 13 - f * roll, b * .75 + 30 + roll * .6, 3) - .5) + (.36 * noise2(a // 2, i, 7) - .1) * (v > .35)
                    if e > .86 or b < -2.5 * soft(a * .6 + 20 + i * 9, 4, 2) + 1.2 * noise2(a // 2, i, 6): continue
                    if soft(a * .8 + 70 + i * 5, b * 1.1 + 50 + roll, 4) < (life - .42) * 1.55 - .25 * min(1, max(0, v)) * (1 - life): continue
                    if b < 2 and noise2(a // 2, b // 2 + i, 8) < .35 + life * .5: continue
                    l = v * .8 + u * .25 + .95 * (soft(a * 1.3 + i * 4 - f * roll, b * 1.3 + 9, 3) - .5); px[a, -b] = T[0] if l > .86 and life < .7 else T[1] if l > .62 else T[2] if l > .16 else T[3]
            if px: e = {q_: 'w' for q_, v_ in ink(px).items() if q_ not in px and q_[1] < -1}; sc.put(Cell({**(e if life < .6 else {}), **px}), x + f * (6 + (far - 6) * o), y + dy, shadow=False, z=.1)
    c.each.append(d)
POND = (('W', 'y', 'b', 'n'), ('y', 'b', 'u', 'w'), ('W', 'b', 'n', 'k'))
def crown(c, x, y, W, H, n=17, seed=0, tones=None, z=1.5, lean=0): # a splash that stands: one sheet, its edge in tongues, it opens outward, tears and falls as drops
    t0 = c.t; T = tones or POND[0]; k_ = max(4, round(W / 9)); J = [(.55 + .75 * noise2(i, seed, 3)) for i in range(k_ + 1)]
    def d(sc, t):
        q = (t - t0 + 1) / n
        if q > 1: return
        up = max(0, math.sin(min(1, q * 1.35 + .12) * math.pi)) ** .7 if q < .72 else max(0, 1 - (q - .55) / .45); w = W * (.45 + .55 * min(1, q * 2.4)); px = {}
        for i2 in range(round(-w), round(w) + 1):
            i = i2 / 2
            u = (i / w + .5) * k_; j = min(k_ - 1, int(u)); g = u - j; tip_ = lerp(J[j], J[j + 1], g) * (.5 + .5 * abs(2 * g - 1) ** 1.2); edge_ = 1 - .5 * abs(i / w * 2) ** 3; h = H * up * tip_ * edge_
            for v in range(-round(2.4 * soft(i * .4, 7, 3) + W * .09 * (1 - (2 * i / w) ** 2)), round(h) + 1):
                e = max(0, v) / max(1, h); a = round(i + (i / w * 2) * v * .42 + lean * v)
                if soft(a * .8 + 50, v * .5 - (t - t0) * 1.2 + 90, 6) < (q - .4) * 1.35 - (1 - e) * .15: continue
                px[a, -v] = T[0] if e > .87 + .1 * noise2(a // 3, 5) - .3 * (soft(a * .9 + 30, v * .35 - (t - t0) * .9 + 60, 3) > .72) or (h > 9 and abs(2 * g - 1) > .86 and e > .72) else T[1] if e > .4 + .25 * noise2(a // 2, v // 4) else T[2] if e > .1 else T[3]
        px and sc.put(Cell(open_(px), True), x, y, shadow=False, z=z)
        if t - t0 == 4: c.burst(T[0] + T[1] + T[1] + T[2], x, y, H * .7, round(W / 6), W / 26, 0, 360, lift=1.6, shape='flake', rest=10, life=22)
    c.each.append(d)
def clods(c, x, y, n, power=2, up=3, size=1.0, way=0, rest=20, rig=None):    # level 2: lumps of sod thrown out to both sides, turf on them; they land apart and lie
    for i in range(n):
        s = sod(.02 + .38 * noise2(i, 5) * size, i * 7); f = 1 if i % 2 else -1; f = way or f; q = mid(s); c.pieces.append(Piece(ink(land(c, q)), x + f * 3, y + random.uniform(-4, 6), 4, f * power * (.35 + .8 * (i + 1) / n) * (1 if rig is None or (rig.h.x - x) * f < 0 else .32), random.uniform(-.5, .6), up * random.uniform(.6, 1.2), g=.34, spin=.16, rest=rest + i % 5))
    c.burst('uuw', x, y, 2, n * 2, power, lift=up * .6, shape='chip', rest=16, glow=False)
def room(rig, x, f, half): return half if (rig.h.x - x) * f < 0 else min(half, max(9, abs(rig.h.x - x) - 11))        # never over himself
def scrap(c, rig, x, y, W, n, stay=36, high=9, home=True):   # level 3: the lump bursts, its iron stands stuck in the ground leaning out from the blow, no two at one slant, then flies home, through whoever stands in its way
    for i in range(n):
        f = (1 if i % 2 else -1) * (1 if x < rig.h.x else -1); r = (i // 2 + .4 + .5 * noise2(i, 8)) / (n / 2 + .3)
        Iron(c, BIG[i % len(BIG)], x, y, (x + f * room(rig, x, f, W / 2) * r, y + (-7, 5, -9, -5, 8, -11, -3)[i % 7]), n=4 + round(5 * r), high=high + 7 * noise2(i, 2), up=8, stay=stay + i % 4 * 2, rig=rig if home else None, ang=f * (8 + 44 * r) + 16 * noise2(i, 4) - 8)
def burst(c, rig, x, y, size=1.0, W=None, stay=36, foes=()):     # the load breaks: water and mud, sod and crater, iron
    L = rig.L; W = W or (44, 62, 88)[L - 1] * size; c.jolt = max(c.jolt, 2 + L); c.stop = 2; rig.load = 0
    pit(c, L, x, y + 1, W * (.7, .75, .55)[L - 1], 42); wave(c, L, x, y + 2, W * 1.25, 9 + 2.5 * L, me=rig.h)
    if L == 1: crown(c, x, y + 2, W * .62, 26 * size, 14); clods_(c, x, y, 6)
    if L == 2: clods(c, x, y, round(4 * size), 2.6 * size, 3.6, rig=rig); sods(rig, foes, x, y)
    if L == 3: scrap(c, rig, x, y, W, round(8 * size), stay)
def clods_(c, x, y, n): c.burst('uuw', x, y, 4, n, 2, lift=2, shape='chip', rest=22, glow=False)
def gone(f, power=1.4, way=0):
    if f.hidden: return
    f.stunned = 0; f.way = None; f.solid = False; shatter_(f, power, way); f.c.puff(f.x, f.y, f.high, 7, 'yybn', 18)
def shatter_(f, power, way): import show; show.shatter(f.c, f, 9, power, None, 1.9, 7, 3, way)
def comes(f, r, x, y=None, speed=.9): f.way = lambda: (x() if callable(x) else x, y if y is not None else r.h.y); f.speed = speed
def until(g, most):
    for _ in range(most):
        if g(): return
        yield
def whole(c, g): fr = c.film(g, n=300); return fr[:getattr(c, 'end', 285) + 15]       # it ends 15 frames after his last deed
def arms(level):
    c = Field2(ground=('lawn', 'heath', 'sand')[level - 1]); r = Rig(c, 36, 62, level)
    def go():
        keys.say(('LEVEL 1: THE BUCKET, IT SLOPS', 'LEVEL 2: THE GRAPNEL, ITS CLAWS WORK', 'LEVEL 3: THE MAGNET, NAILS HOP TO IT')[level - 1]); yield from r.stand(18); keys.stick(1); yield from r.go(44); yield from r.go(52, run=True); keys.stick(); yield from r.stand(33)
    return c.film(go(), n=90)
def faces(level):
    c = Field2(); R = [Rig(c, 30 + 40 * i, 60, level, d) for i, d in enumerate(('right', 'left', 'up', 'down'))]
    def go(): yield from zip(*[r.stand(20) for r in R])
    return c.film(go(), n=16)
# a: out empty, back full. blow 1 bites, blow 2 tears it out and carries it round, blow 3 breaks the load on them
RE = (38, 42, 46)
def bite(c, r, foes, say=None, k=.6):                   # the head is in the ground: it takes some of it
    L = r.L; x, y = r.at[:2]; pit(c, L, x, y, (16, 24, 26)[L - 1], 58); c.jolt = 2; r.lie()
    if L == 1: crown(c, x, y + 1, 18, 12, 11, tones=('y', 'u', 'w', 'w'))
    if L == 2: clods_(c, x, y, 8); clods(c, x + 6 * r.F[0], y, 1, 1.6, 2.2, .5, way=r.h.f)
    if L == 3: [Iron(c, KINDS[i], x + (-1) ** i * (9 + 5 * i), y + (-6, 5, 8, -3, 2, -8, 6)[i], r, wait=1 + i, n=7) for i in range(6)]
def struck(r, foes, vx=1.0, up=0, stun=16, spin=0, size=1.0, reach=14):   # who the head touches now
    L = r.L; X, Y = r.at[0], r.at[1]
    for f in foes:
        if not f.hidden and abs(f.x - X) < reach + f.w * .5 and abs(f.y - Y) < 13: f.hit(vx * r.F[0], .5 * vx * r.F[1], up, stun, spin, cut=(20, 70, -30)[f.hits % 3], size=size, scrap=True); r.c.stop = 2
def lash(r, foes, d=1.0, go=5, tap=True):               # blow 1: over the shoulder and down behind the foe, empty and quick
    c, L = r.c, r.L; R = RE[L - 1]; tap and keys.tap('light')
    yield from r.b('wellchain_lash', 0, 5, (152, 17), slack=1.25, jaw=.6, lean=-2 * r.h.f); yield from r.b('wellchain_lash', 0, 2, (140, 22), 'line', slack=1.1, lean=-3 * r.h.f)
    yield from r.b('wellchain_lash', 1, 1, (100, R * .75), 'line', go=go * .5, slack=1.0, fat=.8, lean=0); yield from r.b('wellchain_lash', 1, 1, (42, R * .9), 'line', go=go * .5, smear=True, lean=2 * r.h.f); yield from r.b('wellchain_lash', 1, 1, (-14, R * d), 'line', smear=True, jaw=1.2, lean=3 * r.h.f); r.at[2] = 0; struck(r, foes, .4, size=.8, reach=20); bite(c, r, foes)
    yield from r.b('wellchain_lash', 2, 2, lean=2 * r.h.f); yield from r.b('wellchain_lash', 3, 5, load=.45, slack=1.06, jaw=.7)
def carry_(r, foes, go=2, tap=True, k=1.0):             # blow 2: on his heels, hand over hand, it tears free, and goes round low with all of it
    c, L = r.c, r.L; R = RE[L - 1]; f = r.h.f; tap and keys.tap('light'); sc = Scar(c, L)
    def drag(q): r.h.i = q // 3 % 3; sc.stamp(r.at[0], r.at[1] + 1); q % 2 == 0 and c.burst(('uuw', 'luw', 'uow')[L - 1], r.at[0], r.at[1], 3, 2 + L, 1.4, 180 if f > 0 else 0, 90, lift=1.6, shape='chip', rest=14, glow=False)
    yield from r.b('rip_back', 0, 3, load=.6, slack=1.0, each=lambda q: setattr(c, 'jolt', 1), lean=-3 * f, at=(9, -10)); yield from r.b('rip_back', 0, 7, (62, 1, R * .72), 'into', go=-3, load=k * .85, each=drag, lean=-(3 + L * .7) * f, at=lambda q: (8 - q % 3, -10 + q % 3))
    yield from r.b('wellchain_back', 1, 3, (4, 5, R * .8), 'line', go=go + 3, smear=True, fat=1.0 + .1 * L); struck(r, foes, 1.2, stun=24, size=1.2, reach=17)
    yield from r.b('wellchain_back', 2, 2, (-52, 9, R * .85), 'line', smear=True); yield from r.b('wellchain_back', 3, 4, (-88, 12, R * .7), 'out')
def crash(r, foes, x=None, tap=True, size=1.0, wind=6, stay=30):    # blow 3: up behind him, it hangs, then down, and the load breaks on them
    c, L = r.c, r.L; R = RE[L - 1]; f = r.h.f; tap and keys.tap('light'); d = min(R, max(18, abs(x - r.h.x) - 5)) if x else R * .85; top = R * (.86, .8, .66)[L - 1]
    yield from r.b('wellchain_slam', 0, wind, (130, 24 + L), 'out', load=1, go=-2, slack=1.0, lean=-4 * f); yield from r.b('wellchain_slam', 0, 2, (124, 25 + L), 'line', lean=-5 * f); yield from r.b('wellchain_slam', 1, 1, (100, top), 'line', go=1, fat=1.1, lean=-2 * f); yield from r.b('wellchain_slam', 1, 1, (58, (top + d) / 2 + 3), 'line', go=1, smear=True, lean=2 * f); yield from r.b('wellchain_slam', 2, 1, (-16, d), 'line', go=3, smear=True, lean=3 * f)
    r.at[2] = 0; X, Y = r.at[:2]; [g.hit(1.6 * (1 if g.x >= X - 3 else -1) * (1 if f > 0 or g.x < X else 1), 0, 2.6 if not g.big else 0, 30, 14, cut=80, size=1.5) for g in foes if not g.hidden and abs(g.x - X) < (22, 26, 34)[L - 1] and abs(g.y - Y) < 15]
    burst(c, r, X, Y, size, stay=stay, foes=foes); r.lie(); yield from r.b('wellchain_slam', 2, 5, slack=1.05, lean=2 * f); yield from r.b('wellchain_slam', 3, 5, slack=1.15)
def round_(r, n, turns=1, k=None, foes=(), z=9, R=None, smear=True, size=1.0):   # one round: he is the middle of it, both hands before him, hangs back and turns with the weight, facing after facing
    h = r.h; R = R or RE[r.L - 1] * .84; r.frame = r.frame or (r.F, h.f); h.two = True; hit = set(); P = r.polar(False, (0, 0, 0)); a = P[0]
    def each(q):
        X, Y = r.at[0] - h.x, (r.at[1] - h.y) / YF; h.dir = ('right' if X > 0 else 'left') if abs(X) > abs(Y) * .9 else 'down' if Y > 0 else 'up'; h.act, h.i = ('drag', (1, 2)[r.c.t // 3 % 2]) if h.dir in ('left', 'right') else ('back', (1, 2)[r.c.t // 3 % 2])
        for f in foes:
            if f not in hit and not f.hidden and abs(f.x - r.at[0]) < 15 and abs(f.y - r.at[1]) < 13: hit.add(f); f.hit(1.3 * (1 if f.x > h.x else -1), 0, 1.2, 20, 0, cut=20, size=size); r.c.jolt = 2
    yield from r.b('drag', 1, n, (a + 360, z, R), 'line', smear=smear, load=k, slack=1.0, each=each, start=P)
def settle(r, d='right'): r.h.two = False; r.frame = None; r.h.dir = d
class Fall:                                             # a piece of the load that comes down on somebody else: up, over, and a second blow where it lands
    def __init__(s, c, px, x, y, to, n, foes, high=26, tone='uuw'): s.c, s.px, s.a, s.to, s.n, s.foes, s.high, s.t0, s.tone = c, px, (x, y), to, n, foes, high, c.t, tone; s.r = random.choice((-1, 1)); c.each.append(s)
    def __call__(s, sc, t):
        q = (t - s.t0 + 1) / s.n; x, y = lerp(s.a[0], s.to[0], q), lerp(s.a[1], s.to[1], q)
        if q > 1 + 14 / s.n: return
        if q >= 1:
            if t - s.t0 + 1 == s.n:
                s.c.burst(s.tone, *s.to, 3, 9, 1.8, lift=2, shape='chip', rest=14, glow=False); s.c.jolt = max(2, s.c.jolt); wave(s.c, 2, *s.to, 26, 6, 12)
                for f in s.foes:
                    if not f.hidden and abs(f.x - s.to[0]) < 16 and abs(f.y - s.to[1]) < 14: f.hit(1.2 * (1 if s.to[0] > s.a[0] else -1), 0, 2, 24, 8, cut=80, size=1.2)
            return
        sc.flat(Cell({(a, b): 'g' for a in range(-6, 7) for b in (0, 1) if abs(a) + b * 2 < 7}), x, y); sc.put(Cell(ink(turn(s.px, s.r * 300 * q))), x, y, lift=6 + s.high * 4 * q * (1 - q), shadow=False, z=.3)
def sods(r, foes, X, Y):                                # level 2: three clods of the load go on over the first foe and fall on whoever comes behind
    G = [f for f in foes if not f.hidden and 14 < abs(f.x - X) < 75]
    for i in range(3): g = G[i % len(G)] if G else None; x = g.x + (0, 9, -8)[i] if g and i < 2 else X + (30, 46, 60)[i] * r.h.f; Fall(r.c, land(r.c, mid(sod(.34 - .08 * i, i * 9))), X, Y, (min(166, x), (g.y if g else Y) + (0, 5, -6)[i]), 12 + 4 * i, foes)
def feed(c, r, i):                                      # each round and each mark the head takes more out of the ground
    L = r.L; x, y = r.at[:2]
    if L == 1: crown(c, x, y, 14 + 4 * i, 9 + 2 * i, 9)
    if L == 2: clods_(c, x, y, 8 + 4 * i)
    if L == 3: [Iron(c, KINDS[(i * 4 + j) % 12], x + (-1) ** j * (12 + 8 * j), y + (9, -7, 6, -10)[j], r, wait=j, n=6) for j in range(4)]
def a_light(level):
    c = Field2(); r = Rig(c, 48, 62, level); a = Mob(c, 84, 62, 'crab'); b = Mob(c, -14, 62, 'imp', 'right'); d = Mob(c, 196, 66, 'collie'); L = level
    def go():
        keys.say('BLOW 1 BITES'); yield from r.stand(8); yield from lash(r, [a]); keys.say('BLOW 2 CARRIES IT'); comes(d, r, lambda: r.h.x + (58, 66, 60)[L - 1], 66, 2.2); yield from carry_(r, [a]); keys.say(('BLOW 3: MUD AND WELL WATER', 'BLOW 3: A SOD, AND IT RAINS CLODS', 'BLOW 3: OLD IRON, IT FLIES HOME')[L - 1]); r.prey = [d]; yield from crash(r, [a, d], a.x, stay=16); gone(a, 1.3, .5)
        comes(b, r, lambda: r.h.x - 36, speed=1.7); L == 3 and (yield from r.b('wellchain_slam', 3, 12)); yield from r.carry(); r.load = 0; d.way = None; comes(d, r, lambda: r.h.x + 36, 62, speed=1.6); yield from until(lambda: abs(b.x - r.h.x) < 40, 30)
        keys.say('HELD: HE TURNS WITH IT, FULLER'); keys.press('light', 3); r.h.dir = 'left'; r.h.two = True; yield from r.b('drag', 0, 6, (110, 2, 20), slack=1.1); b.way = None; F = (b, d)
        for i in range(3): keys.stage(i + 1); feed(c, r, i); yield from round_(r, (15, 12, 9)[i], k=(.3, .65, 1)[i], foes=F, size=.8 + .2 * i); d.way = None if i else d.way
        keys.let('light'); keys.say('LET GO: IT BREAKS'); settle(r); r.prey = []; yield from crash(r, F, min(d.x, r.h.x + 48), tap=False, wind=4, size=1.05, stay=16); [gone(f, 1.3, .4 if f.x > r.h.x else -.4) for f in F]; L == 3 and (yield from r.b('wellchain_slam', 3, 14)); yield from r.carry(); r.load = 0; yield from r.stand(210)
    return whole(c, go())
def cast(r, foes, tap=True):                              # heavy: one low throw past the foe, it bites, and hand over hand it comes home full with him on it
    c, L = r.c, r.L; tap and keys.tap('heavy'); f = r.h.f; T = min((g for g in foes if not g.hidden), key=lambda g: abs(g.x - r.h.x)); far = min((46, 56, 64)[L - 1], abs(T.x - r.h.x) + 16)
    yield from r.b('wellchain_cast', 0, 6, (168, 6, 20), slack=1.1, lean=-3 * f); yield from r.b('wellchain_cast', 0, 2, (160, 9, 24), 'line', slack=1.0, lean=-4 * f)
    yield from r.b('wellchain_cast', 1, 2, (24, 8, far * .8), 'line', go=4, smear=True, start=(70, 5, 24), lean=3 * f); yield from r.b('wellchain_cast', 2, 1, (4, 0, far), 'line', smear=True, lean=4 * f); struck(r, foes, .3, size=1.0, reach=22); bite(c, r, foes); yield from r.b('wellchain_cast', 3, 5, load=.8, slack=1.1)
    keys.say('AND COMES BACK FULL'); sc = Scar(c, L); G = [g for g in foes if not g.hidden and abs(g.x - r.at[0]) < 24 and not g.big]
    def pull(q):
        sc.stamp(r.at[0], r.at[1] + 1); c.burst(('uuw', 'luw', 'uow')[L - 1], r.at[0], r.at[1], 3, 2, 1.4, 0 if f > 0 else 180, 90, lift=1.6, shape='chip', rest=14, glow=False); r.c.jolt = 1
        for g in G: g.x += (r.at[0] + 4 * f - g.x) * .35; g.stunned = 20; g.shake = 1
    x1 = r.h.x + 27 * f
    for i in range(3): w = [lerp(r.at[0], x1, (.3, .5, 1)[i]), r.h.y + 1, 0]; yield from r.b('rip_back', 0, 5, world=w, how='both', go=-1, load=.8 + .1 * i, each=pull, slack=1.0, lean=-(3 + i) * f, at=lambda q: (9 - 2 * q, -11 + q)); yield from r.b('rip_back', (1, 2, 1)[i], 2, at=(9, -11), lean=-f)
    for g in G: g.shake = 0; g.hit(1.6 * f, 0, 2.4, 26, 12 * f, cut=30, size=1.3)
    c.jolt = 3
def slam(r, foes, x, stages=3, per=9, size=1.2, stay=32): # held: he hauls it behind him over his shoulder, step by step, fuller at every mark; the whole arc over his head; it lands and all of it breaks
    c, L = r.c, r.L; f = r.h.f; keys.press('heavy', 3); yield from r.b('drag', 0, 5, (178, 0, 26), slack=1.05, lean=-2 * f); sc = Scar(c, L, 40)
    for i in range(stages):
        keys.stage(i + 1); feed(c, r, i); c.jolt = 1 + i
        def tow(q): r.h.act, r.h.i = ('drag', 'rip_back')[q // 3 % 2], (1, 2)[q // 6 % 2]; r.h.tremble = i > 0 and q % 3 == 0; sc.stamp(r.at[0], r.at[1] + 1); q % 3 == 0 and c.burst(('uuw', 'luw', 'uow')[L - 1], r.at[0], r.at[1], 3, 2 + L, 1.2, 180 if f > 0 else 0, 80, lift=1.5, shape='chip', rest=12, glow=False)
        yield from r.b('drag', 1, per, (180, 0, 26 + i), 'both', load=(.4, .75, 1.12)[i], go=3 - i, each=tow, slack=1.0, lean=(3 + 1.2 * i) * f, at=(-7, -13))
    r.h.tremble = 0; keys.let('heavy'); top = (34, 32, 27)[L - 1]; yield from r.b('wellchain_slam', 0, 3, (150, 27), 'line', load=1.15, lean=-3 * f); yield from r.b('wellchain_slam', 1, 2, (100, top), 'line', lift=3, fat=1.2, lean=-3 * f); d = max(20, abs(x - r.h.x) - 4); yield from r.b('wellchain_slam', 1, 2, (38, lerp(top, d, .6)), 'line', smear=True, go=2, lean=3 * f); yield from r.b('wellchain_slam', 2, 1, (-14, d), 'line', go=2, smear=True, lift=0, lean=5 * f)
    r.at[2] = 0; X, Y = r.at[:2]
    for g in foes:
        if not g.hidden and abs(g.x - X) < (32, 32, 40)[L - 1] and abs(g.y - Y) < 18: g.hit(2.2 * (1 if g.x >= X else -1), 0, 3.4, 40, 18, cut=80, size=1.8)
    burst(c, r, X, Y, size, stay=stay, foes=foes); r.lie(); yield from r.b('wellchain_slam', 2, 7, slack=1.05, lean=4 * f); yield from r.b('wellchain_slam', 3, 7, slack=1.2)
def a_heavy(level):
    c = Field2(ground=('lawn', 'heath', 'grass')[level - 1]); r = Rig(c, 34, 62, level); a = Mob(c, 82, 62, 'crab'); b = Mob(c, 206, 58, 'crab'); d = Mob(c, 236, 68, 'imp'); L = level
    def go():
        keys.say('FAR OUT, EMPTY'); yield from r.stand(9); yield from cast(r, [a]); yield from r.b('back', 3, 3); gone(a, 1.3, .7); yield from r.carry(); r.load = 0
        comes(b, r, lambda: r.h.x + 50, 59, 2.1); comes(d, r, lambda: r.h.x + 74, 68, 2.1); keys.stick(1); yield from r.go(31, run=True); keys.stick(); yield from r.stand(8); keys.say('HELD: THREE MARKS, FULLER EACH'); b.speed = d.speed = 1; r.prey = [d] if L == 3 else []; yield from slam(r, [b, d], min(r.h.x + 54, 124)); keys.say(('A SPLASH, AND MUD', 'A CRATER, AND CLODS RAIN', 'IT STANDS, THEN FLIES HOME')[L - 1]); gone(b, 1.2, -.3); yield from r.b('wellchain_slam', 3, (4, 8, 26)[L - 1]); gone(d, 1.2, .5); yield from r.carry(10); r.load = 0; yield from r.stand(210)
    return whole(c, go())
def a_big(level):
    c = Field2(ground='sand'); r = Rig(c, 40, 64, level); o = Mob(c, 122, 64, 'banger')
    def go():
        keys.say('THE BIG ONE STAYS WHERE IT IS'); yield from r.stand(8); comes(o, r, lambda: r.h.x + 60, speed=.8); yield from r.stand(14); o.way = None; c.k_far = 1; yield from lash(r, [o], (o.x - 6 - r.h.x) / RE[level - 1]); o.lean = .1; keys.say('THE CLAWS HOLD IT: HE FLIES TO IT'); keys.tap('heavy'); f = r.h
        yield from r.b('rip_back', 0, 4, go=-4, slack=1.0, lean=-5, world=[o.x - 9, 65, 15]); c.dust(f.x, f.y, 8, 1); c.jolt = 2; f.tilt = -40; r.slack = 1.0; L_ = o.x - 9 - f.x
        yield from r.b('dash', 1, 2, go=L_ * .3, lift=9, how='line', lean=0, at=(8, -14)); f.tilt = -74; yield from r.b('dash', 1, 6, go=L_ * .7 - 15, lift=13, how='line', lean=0, at=(6, -16)); o.lean = .34; o.hit(3, 0, 0, 40, cut=10, size=1.5); c.jolt = 5; c.stop = 3; yield from r.b('dash', 1, 3, lean=0, at=(6, -16)); f.tilt = -30; c.dust(o.x, o.y + 2, 10, 2)
        yield from r.b('back', 1, 9, go=-26, lift=0, how='out', lean=0, slack=1.1); f.tilt = 0; r.at = [f.x + 30, 65, 0]; r.lie(); bite(c, r, [o]); keys.say('NOW HE IS NEAR: BLOW 2 AND 3'); o.lean = .1; yield from r.stand(4); yield from carry_(r, [o]); o.lean = .16; yield from crash(r, [o], o.x, size=1.1); o.lean = -.16; yield from r.carry(); r.load = 0; o.lean = 0; yield from r.stand(150)
    return whole(c, go())
def a_fight(level):
    c = Field2(ground='beach'); r = Rig(c, 22, 62, level); a = Mob(c, 90, 62, 'crab'); b = Mob(c, 146, 72, 'imp'); o = Mob(c, 214, 60, 'banger')
    def go():
        keys.say(''); yield from r.stand(4); keys.stick(1); yield from r.go(6); yield from r.go(18, run=True); keys.stick(); yield from lash(r, [a]); comes(b, r, lambda: r.h.x + 66, 70, 1.4); yield from carry_(r, [a]); r.prey = [b]; yield from crash(r, [a], a.x, stay=8); gone(a, 1.3, .6); comes(b, r, lambda: r.h.x + 17, 66, 1.7); yield from r.carry(6); r.load = 0
        yield from until(lambda: abs(b.x - r.h.x) < 23, 12); r.h.flash = 2; keys.say('HIT'); c.jolt = 3; b.lean = -.3; r.prey = []
        for k in range(6): r.h.act, r.h.i = 'hurt', 0; r.h.x -= 2.6 * (1 - k / 6); yield
        b.lean = 0; keys.say(''); keys.press('light', 3); comes(o, r, lambda: r.h.x + 66, 62, 1.7); r.h.two = True; yield from r.b('drag', 0, 4, (110, 2, 20))
        for i in range(2): keys.stage(i + 1); feed(c, r, i); yield from round_(r, (10, 8)[i], k=(.5, .9)[i], foes=(b,)); b.way = None
        keys.let('light'); settle(r); yield from r.b('wellchain_whirl', 3, 3, load=0); gone(b, 1.2, .6); yield from r.carry(6); r.h.dir = 'right'
        keys.stick(1); yield from r.roll(14, 9); keys.stick(); o.speed = .7; o.way = lambda: (r.h.x + 52, 62); yield from slam(r, [o], min(118, r.h.x + 52), per=6, size=1.15, stay=18); o.way = None; o.lean = .25; keys.say('OLD IRON, ALL OF IT'); yield from r.b('wellchain_slam', 3, 10); gone(o, 1.6, .5); yield from r.carry(); r.load = 0; yield from r.stand(230)
    return whole(c, go())
def updown(s, chain, n=146):
    def film(level):
        c = Field2(ground='lawn' if s == 'b' else 'grass'); r = Rig(c, 88, 64, level, 'up'); m = Mob(c, 88, 33, 'imp')
        def go():
            nonlocal m
            keys.say('LOOKING UP'); keys.stick(0, -1); yield from r.stand(3); keys.stick(); yield from chain(r, m); gone(m, 1.2, .5); yield from r.carry(3); r.load = 0; m = Mob(c, 118, 84, 'imp'); comes(m, r, 90, 84, 2.4); keys.stick(0, -1); yield from r.go(0, 54 - r.h.y); keys.stick(0, 1); m.way = None; keys.say('AND DOWN'); yield from r.stand(2, 'down'); keys.stick(); yield from chain(r, m); gone(m, 1.2, .5); yield from r.carry(4); yield from r.stand(150)
        return whole(c, go())
    film.__name__ = f'{s}_updown'; return film
def a_chain(r, m): yield from lash(r, [m], .72, go=1); yield from carry_(r, [m], go=0); yield from crash(r, [m], None, wind=3, stay=10)
# b: what lies in the well. the third blow dips, the heavy lets the head down, one two three marks, and something comes up
class Well:                                             # a mouth in the ground; every mark lays one more course of stone round it
    def __init__(s, c, L, x, y): s.c, s.L, s.x, s.y, s.k, s.to, s.g, s.r = c, L, x, y, 0, 1, 0, (11, 13, 16)[L - 1]; s.end = None; c.each.insert(0, s); c.burst('uuw', x, y, 1, 8, 1.6, lift=1.6, shape='chip', rest=12, glow=False)
    def __call__(s, sc, t):
        if s.end and t > s.end: s.to = 0; s.g = max(0, s.g - .2)
        else: s.g = min(1, s.g + .28)
        if s.g <= 0: return
        s.k += (s.to - s.k) * .35; R = s.r * s.g; H = max(0, (s.k - 1) * 5 + 1); A, B, D = (('y', 'b', 'n'), ('o', 'u', 'w'), ('b', 'n', 'k'))[s.L - 1]; back, front = {}, {}
        for x in range(-round(R) - 4, round(R) + 5):
            for y in range(-round(R * .5) - 3, round(R * .5) + 4):
                r = math.hypot(x, y * 2.1); a = int((math.degrees(math.atan2(y * 2.1, x)) + 360) / 30)
                if r < R: back[x, round(y - H)] = 'k' if r < R * .8 or y < 0 else 'n'
                elif r < R + 4: (front if y > 0 else back)[x, round(y - H)] = 'k' if (math.degrees(math.atan2(y * 2.1, x)) + 360) % 30 < 5 else 'W' if y < 0 and x < 0 and a % 2 and s.L != 2 else A if noise2(a, 3) > .35 else B
                if r < R + 4 and y > 0 and r >= R + 1.6:
                    for z in range(round(H)): front[x, y - z] = 'k' if z % 5 == 4 or (x + (z // 5) * 4) % 8 == 0 else 'g' if noise2(x // 3, z // 5, 2) > .86 and s.L < 3 else B if x < R * .4 else D
        sc.put(Cell(ink(back)), s.x, s.y, shadow=False, z=-s.r * .6); front and sc.put(Cell(ink(front)), s.x, s.y, shadow=False, z=s.r * .5)
    @property
    def top(s): return max(0, (s.k - 1) * 5 + 1)
def _barrel(x, y): w = 9.4 - .035 * x * x; return None if abs(y) > w or abs(x) > 10 else ('y' if y < 2 else 'b') if x in (-6, 5) else 'n' if x in (-5, 6) else 'k' if y in (-3, 2) and noise2(y, x // 5) > .25 else 's' if y < -4 else 'o' if y < 1 else 'u'
def _winch(x, y):                                       # the drum of the windlass: the old chain still wound on it, two oak flanges, the crank
    if abs(x) <= 10 and abs(y) < 7: q = (x + y // 4) % 5; return 'k' if q == 0 else ('y' if y < -3 else 'b' if y < 2 else 'n') if q < 3 else ('b' if y < -1 else 'n')
    if 10 < abs(x) <= 14 and abs(y) < 11 - (abs(x) == 14): return 'k' if abs(y) == 6 else 's' if y < -6 else 'o' if y < 2 else 'u' if y < 7 else 'w'
    if 14 < x < 20 and y in (-1, 0) or x in (19, 20) and 0 <= y < 9 or 17 < x < 24 and y in (8, 9): return 'y' if y == 8 or x == 19 else 'b'
@functools.lru_cache(200)
def disc(R, tilt, spin, thick=4):                       # the well's iron lid as the camera sees it: tilt 0 flat on the ground .. 90 on its edge, spin: turned round its own middle
    a, b = math.radians(tilt), math.radians(spin); px = {}; k = .55 * math.cos(a) + .9 * math.sin(a); H = max(2.2, R * k)
    for x in range(-R, R + 1):
        for y in range(-round(H) - 1, round(H) + thick + 2):
            for lo in (0, 1):
                v = (y - lo * thick) / H; r = math.hypot(x / R, v)
                if r > 1: continue
                if lo: px.setdefault((x, y), 'n' if x < R * .3 else 'k'); break
                X, Y = x / R * math.cos(b) + v * math.sin(b), -x / R * math.sin(b) + v * math.cos(b)
                c = ('y' if x + y < 0 else 'b') if r > .84 else 'k' if r > .76 else ('W' if noise2(round(math.degrees(math.atan2(Y, X)) / 24), 3) > .4 else 'b') if .64 < r < .72 and round(math.degrees(math.atan2(Y, X))) % 24 < 9 else 'k' if abs(math.hypot(X - .22, Y + .1) - .24) < .05 else ('n' if x + y < R * .5 else 'k') if abs(Y - .45) < .07 or abs(Y + .45) < .07 else 'g' if soft(x + 40, y * 1.6 + 40, 6) > .78 else 'u' if soft(x + 9, y + 70, 4) > .8 else 'b' if x * .6 + y < -R * .25 else 'n'
                px[x, y] = c; break
    return px
class Lid:                                              # it lands on its edge, stands, tips over onto them, and drums itself flat like a coin: three beats, each a blow; then black water takes it
    def __init__(s, c, r, x, y, foes): s.c, s.r, s.x, s.y, s.foes, s.t0 = c, r, x, y, foes, c.t; c.each.append(s)
    BEATS = {9: 1.0, 15: .7, 19: .45}
    def __call__(s, sc, t):
        q = t - s.t0; c = s.c; R = 23
        if q > 46: return
        ti = 84 - 4 * q if q < 4 else 68 * (1 - ((q - 3) / 6) ** 2.4) if q < 9 else 0
        for b, h, n in ((9, 17, 6), (15, 10, 4), (19, 6, 3)):
            if b <= q < b + n: ti = h * math.sin((q - b + .5) / n * 3.14)
        if q in s.BEATS:
            k = s.BEATS[q]; c.jolt = round(5 * k); wave(c, 3, s.x, s.y + 3, 100 * k + 20, 13 * k + 3, 16, me=s.r.h)
            for f in s.foes:
                if not f.hidden and abs(f.x - s.x) < 42 * k + 8 and abs(f.y - s.y) < 18: f.hit(1.5 * (1 if f.x >= s.x else -1), 0, 2.6 * k if not f.big else 0, 30, 10, cut=(80, 10, -30)[f.hits % 3], size=1 + k * .6)
        px = disc(R, round(ti), 12 * q if q < 23 else 270); H = R * (.55 * math.cos(math.radians(ti)) + .9 * math.sin(math.radians(ti)))
        if q > 32:                                      # it goes down where it lies, the ground closes
            k = (q - 32) / 14; sc.flat(Cell({(x, y): 'k' if math.hypot(x / R, y / (R * .55)) < 1 - k * .3 else 'n' for x in range(-R, R + 1) for y in range(-13, 14) if math.hypot(x / R, y / (R * .55)) < 1.08 - k and noise2(x // 2, y, 5) > k - .3}), s.x, s.y); px = {(x, y + round(k * 14)): v for (x, y), v in px.items() if math.hypot(x / R, (y + k * 14) / (R * .55)) < 1 - k}
        px and sc.put(Cell(ink(px) if q <= 32 else px), s.x, s.y, lift=max(0, H - R * .55) + (3 if q < 32 else 0), shadow=False, z=-1.5 if ti < 10 else .1)
class Roll:                                             # the drum rolls on when it has landed: over whoever stands behind the first, then it falls to staves
    def __init__(s, c, x, y, f, foes, far=40, n=17): s.c, s.x, s.y, s.f, s.foes, s.far, s.n, s.t0, s.done = c, x, y, f, foes, far, n, c.t, set(); c.each.append(s)
    def __call__(s, sc, t):
        q = t - s.t0; c = s.c
        if q > s.n: return
        k = EASE['out']((q + 1) / s.n); X = s.x + s.f * s.far * k; hop = abs(math.sin(q * .55)) * 5 * (1 - k); px = {}
        for x in range(-9, 10):
            for y in range(-9, 10):
                r = math.hypot(x, y); a = math.degrees(math.atan2(y, x)) - s.f * s.far * k * 6.4
                if r < 9: px[x, y] = ('y' if x + y < -3 else 'b' if x + y < 5 else 'n') if 6.6 < r < 8 else 'k' if r >= 8 and int(a // 30) % 2 else 'u' if r >= 8 else 'k' if r < 1.6 or int(r) == 5 else 's' if a % 60 < 12 else 'o' if y < 0 else 'u'
        for i in range(3, 9): a = math.radians(s.f * s.far * k * 6.4); px[round(math.cos(a) * i), round(math.sin(a) * i)] = 'W'
        q % 2 == 0 and c.burst('uow', X - s.f * 6, s.y, 1, 4, 1.4, 180 if s.f > 0 else 0, 80, lift=1.5, shape='chip', rest=12, glow=False)
        for f in s.foes:
            if f not in s.done and not f.hidden and abs(f.x - X) < 14 and abs(f.y - s.y) < 14: s.done.add(f); f.hit(1.6 * s.f, 0, 2.6, 30, 14, cut=20, size=1.4); c.jolt = 3; c.stop = 1
        if q == s.n:
            for i in range(6): c.pieces.append(Piece(ink(mid(rows(('oooooooooo uuuuuuuuuu', 'yybb bnnb')[i % 2]))), X, s.y + (-5, 5, 1, 7, -8, 3)[i], 6, (-1.6, -.9, -.2, .6, 1.2, 1.8)[i], 0, 2.4 + noise2(i, 4), g=.36, spin=.14, rest=14 + i))
            wave(c, 2, X, s.y, 40, 9, 14); return
        sc.flat(Cell({(a, b): 'g' for a in range(-9, 10) for b in range(-1, 3) if abs(a) + b * 2 < 10}), X, s.y); sc.put(Cell(ink(px)), X, s.y, lift=9 + hop, shadow=False, z=.2)
def heap_(): return {(x, y): v for (x, y), v in disc(21, 62, 300).items()}
THING = [{(x, y + d): v for (x, y), v in q.items()} for q, d in ((fn(_barrel, 12, 11), 17), (fn(_winch, 26, 12), 19), (heap_(), 27))]
def broke(r, x, y, size=1.0, stay=20, foes=()):         # it lands and is what it was: 1 water and staves, 2 the drum rolls on, 3 the lid
    c, L = r.c, r.L; W = (60, 70, 104)[L - 1] * size; c.jolt = 2 + 2 * L; c.stop = 2; r.thing = None; r.load = 0; pit(c, L, x, y + 1, W * (.7, .6, .45)[L - 1], 40); wave(c, L, x, y + 1, W * 1.1, 8 + 2 * L, me=r.h)
    if L == 1: crown(c, x, y + 1, W * .85, 34 * size, 18)
    if L == 2: crown(c, x, y + 1, W * .55, 22 * size, 14, tones=POND[1]); Roll(c, x + 2, y + 2, r.h.f, foes)
    if L < 3:
        P = [mid(rows(q)) for q in (('soou soou syyb soou soou syyb .ou.', 'yyyyyyyy b......n bb....nn') if L == 1 else ('oooooooooooooooo uuuuuuuuuuuuuuuu wwwwwwwwwwwwwww.', '..u.. u.uw. .uu.w ..uu. ...u. ..w.u', 'oou oou ouw ouw ouw ouw oow .w.'))]
        for i in range((6, 4)[L - 1]): f = 1 if i % 2 else -1; q = room(r, x, f, W / 2) * (i // 2 + 1) / 3; c.pieces.append(Piece(ink(P[i % len(P)]), x, y + (-6, 6, 1, 9, -9)[i % 5], 8, f * q / 17, 0, 2.9 + noise2(i, 4), g=.36, spin=.14, rest=stay + i))
    else: Lid(c, r, x, y, foes); r.at[0] -= 25 * r.h.f; r.at[1] += 5
def dip(r, well, n=4):                                  # over the rim and down, he bends after it
    w = well; f = r.F[0] or .01; yield from r.b('wellchain_lash', 1, 3, world=[w.x, w.y, w.top + 16], how='out', lean=2 * f); yield from r.b('wellchain_lash', 2, 2, world=[w.x, w.y, w.top], how='into', slack=1.0, lean=4 * f); r.sunk = True; r.mode = 'lie'; crown(r.c, w.x, w.y, 10 + 2 * r.L, 8 + 2 * r.L, 9, tones=POND[r.L - 1], z=3)
    for k in range(n): r.at[2] = w.top; r.pull(4 * f); r.aim(); yield
def wet(r, foes, second=False, go=4, d=.8):
    c, L = r.c, r.L; R = RE[L - 1] * d; r.wet = True; keys.tap('light'); f = -1 if second else 1; k = 'wellchain_back' if second else 'wellchain_lash'; F = r.h.f
    if not second: yield from r.b(k, 0, 6, (-128, 14, R * .62), slack=1.12, jaw=.7, lean=-3 * F); yield from r.b(k, 0, 1, (-134, 14, R * .66), 'line', lean=-4 * F)
    else: yield from r.b(k, 0, 5, (112, 5, R * .66), 'out', slack=1.05, lean=-3 * F)
    yield from r.b(k, 1, 1, (-70 * f, 10, R * .86), 'line', go=go, slack=1.0, fat=.9, lean=2 * F); yield from r.b(k, 1, 2, (6 * f, 7, R), 'line', go=go / 2, smear=True, lean=4 * F); struck(r, foes, .8, size=1, reach=17); c.burst(POND[L - 1][0] + POND[L - 1][1] * 2, r.at[0], r.at[1], 8, 5, 2, 0 if F > 0 else 180, 80, lift=1.2, shape='flake', rest=8); yield from r.b(k, 2, 2, (64 * f, 6, R * .85), 'line', smear=True); yield from r.b(k, 2, 3, (100 * f, 4, R * .7), 'out')
def up_(r, foes, x, y, tap=True, size=1.0):              # the third: in, and up; as many waves as the weapon has levels, each further on and higher
    c, L = r.c, r.L; tap and keys.tap('light'); fx, fy = r.F; w = Well(c, L, r.h.x + (21 + 2 * L) * fx, r.h.y + (44 if fy < 0 else 26) * fy * YF + 1); w.end = c.t + 22; yield from dip(r, w, 3); r.sunk = False; r.wet = True; X = x if x is not None else w.x; W = (34, 38, 42)[L - 1] * size; gap = (0, 26, 23)[L - 1]
    yield from r.b('rip_back', 0, 1, (40, 24), 'line', fat=1.0, slack=1.0, start=(-20, 20), lean=-5 * (fx or .01)); yield from r.b('wellchain_slam', 1, 2, (100, 28), 'line', smear=True, lean=-4 * (fx or .01))
    def rise(i):
        A, B = X + gap * i * fx, y + 14 * i * fy; crown(c, A, B + 3, W * (.85 + .12 * i), (26, 27, 28)[L - 1] * size * (1 + .24 * i), 17, seed=4 + i, tones=POND[L - 1], lean=.18 * fx, z=2); pit(c, 1, A, B + 2, W * .7, 34); c.jolt = 3
        for f in foes:
            if not f.hidden and abs(f.x - A) < W * .55 and abs(f.y - B) < 15: f.hit(1.4 * (fx or .5), .3 * fy, 3.2 if not f.big else 0, 30, 10, cut=80, size=1.3)
    for i in range(L if fx else 1): later(c, 1 + 5 * i, functools.partial(rise, i))
    yield from r.b('wellchain_slam', 0, 7 + 3 * L, (128, 25), 'out', lean=-3 * (fx or .01)); r.wet = False
def b_light(level):
    c = Field2(ground=('grass', 'lawn', 'grass')[level - 1]); r = Rig(c, 42, 62, level); a = Mob(c, 80, 62, 'crab'); b = Mob(c, -14, 62, 'imp', 'right'); d = Mob(c, 196, 66, 'crab')
    def go():
        keys.say('TWO WET LASHES'); yield from r.stand(8); yield from wet(r, [a]); yield from wet(r, [a], True); keys.say(('THE THIRD DIPS: ONE WAVE', 'THE THIRD DIPS: TWO WAVES', 'THE THIRD DIPS: THREE WAVES')[level - 1]); comes(d, r, lambda: r.h.x + 72, 64, 2); yield from up_(r, [a, d], a.x + 6, 62); gone(a, 1.3, .6); yield from r.carry()
        d.way = None; comes(b, r, lambda: r.h.x - 30, 62, 1.9); comes(d, r, lambda: r.h.x + 33, 64, 1.9); yield from until(lambda: b.x > r.h.x - 36, 34); b.way = None; keys.say('HELD: HE TURNS, IT RAINS'); keys.press('light', 3); r.wet = True; r.h.dir = 'left'; r.h.two = True; yield from r.b('drag', 0, 6, (110, 5, 18), slack=1.1)
        for i in range(3): keys.stage(i + 1); yield from round_(r, (15, 12, 9)[i], foes=(b, d), size=.8 + .2 * i, R=RE[level - 1] * (.7, .8, .9)[i]); d.way = None; crown(c, r.at[0], r.at[1] + 2, 16 + 5 * i, 8 + 3 * i, 11, tones=POND[level - 1])
        keys.let('light'); keys.say('LET GO: IT DIPS'); settle(r); yield from up_(r, [d], min(d.x, r.h.x + 52), 64, False, 1.05); gone(b, 1.3, -.5); gone(d, 1.3, .5); yield from r.carry(); yield from r.stand(210)
    return whole(c, go())
def hoist(r, foes, x, marks, per=12):                    # let down mark by mark, he pays the chain out hand under hand; then all of it up, hanging back on his heels, over him, onto them
    c, L = r.c, r.L; f = r.h.f; w = Well(c, L, r.h.x + (19 + 3 * L) * f, r.h.y + 1); yield from dip(r, w, 2); q = 0
    for i in range(marks):
        marks > 1 and keys.stage(i + 1); w.to = i + 1; c.jolt = 1 + i; crown(c, w.x, w.y, 10 + 4 * i, 7 + 4 * i, 9, tones=POND[L - 1], z=9)
        for k in range(per if marks > 1 else 4): q += 1; r.h.act, r.h.i = ('back', 'hook', 'drag')[i], (0, 1)[q // 3 % 2]; r.at[2] = w.top; r.slack = 1.0; r.pull((4, 1.5, -2)[i] * f); r.aim((9 - q % 3, (-14, -11, -8)[q % 3])); yield
    big = marks > 1; big and keys.let('heavy'); r.h.tremble = 1; c.jolt = 2; yield from r.b('rip_back', 0, 7 if big else 5, go=-4, slack=1.0, lean=-(6 if big else 4) * f, at=lambda k: (9 - k // 2, -12 + k % 2 * 2)); r.h.tremble = 0; r.sunk = False; r.thing = THING[L - 1] if big else None; r.load = 0 if big else .7; crown(c, w.x, w.y + 1, 26 + 5 * L, 20 + 4 * L, 14, tones=POND[L - 1], z=9); w.end = c.t + 12; r.wet = True; c.jolt = 3
    yield from r.b('wellchain_slam', 0, 4, (82, 13 if big else 25), 'out', start=(-10, 20), lean=-6 * f); yield from r.b('wellchain_slam', 0, 5 if big else 3, (142 if big else 112, 13 if big else 25), 'both', lean=-5 * f); d = max(22, abs(x - r.h.x) - 6); yield from r.b('wellchain_slam', 1, 2, (52, lerp(20, d, .55)), 'into', smear=True, fat=1.2, go=2, lean=3 * f); yield from r.b('wellchain_slam', 2, 1, (-12, d), 'line', smear=True, go=2, lean=5 * f); r.at[2] = 0; X, Y = r.at[:2]; r.wet = False
    for g in foes:
        if not g.hidden and abs(g.x - X) < (32, 26, 30)[L - 1] * (1 if big else .8) and abs(g.y - Y) < 18: g.hit(2 * (1 if g.x >= X else -1), 0, 3.2, 40, 16, cut=80, size=1.7 if big else 1.2)
    broke(r, X, Y, foes=foes) if big else burst(c, r, X, Y, .8, stay=8, foes=()); r.lie(); yield from r.b('wellchain_slam', 2, 7, slack=1.05, lean=3 * f); yield from r.b('wellchain_slam', 3, 6, slack=1.2)
def b_heavy(level):
    c = Field2(ground=('lawn', 'grass', 'heath')[level - 1]); r = Rig(c, 48, 62, level); a = Mob(c, 100, 62, 'imp'); b = Mob(c, 196, 60, 'crab'); d = Mob(c, 222, 68, 'imp')
    def go():
        keys.say('ONE MARK DEEP'); yield from r.stand(8); keys.tap('heavy'); yield from hoist(r, [a], a.x, 1); gone(a, 1.2, .6); yield from r.carry(); r.load = 0; comes(b, r, lambda: r.h.x + 54, 60, 2); comes(d, r, lambda: r.h.x + 78, 66, 2); yield from r.stand(14); b.speed = d.speed = 1; keys.say('HELD: ONE, TWO, THREE MARKS DEEP'); keys.press('heavy', 3); yield from hoist(r, [b, d], r.h.x + 58, 3)
        keys.say(('A BARREL OF WATER', 'THE OLD DRUM, IT ROLLS ON', 'THE LID OF THE WELL')[level - 1]); gone(b, 1.2, -.3); yield from r.b('wellchain_slam', 3, (4, 8, 24)[level - 1]); gone(d, 1.2, .5); yield from r.carry(); yield from r.stand(210)
    return whole(c, go())
def b_big(level):
    c = Field2(ground='sand'); r = Rig(c, 40, 64, level); o = Mob(c, 134, 64, 'tripod')
    def go():
        keys.say('THE BIG ONE COMES'); yield from r.stand(6); comes(o, r, lambda: r.h.x + 44, 64, 1.1); yield from r.stand(26); yield from wet(r, [o], go=2, d=.95); yield from wet(r, [o], True, go=2, d=.95); o.way = None; yield from up_(r, [o], o.x, 64); keys.say('IT DOES NOT FLY: IT STAGGERS'); o.stunned = 60; o.shake = 1; keys.press('heavy', 3); yield from hoist(r, [o], o.x, 3, 7); o.shake = 0; o.lean = .2; yield from r.b('wellchain_slam', 3, 6); yield from r.carry(); o.lean = 0; yield from r.stand(150)
    return whole(c, go())
def b_fight(level):
    c = Field2(ground='heath'); r = Rig(c, 20, 62, level); a = Mob(c, 94, 62, 'crab'); b = Mob(c, 142, 72, 'skeleton'); o = Mob(c, 214, 60, 'ogre')
    def go():
        keys.say(''); yield from r.stand(4); keys.stick(1); yield from r.go(10); yield from r.go(24, run=True); keys.stick(); yield from wet(r, [a]); comes(b, r, lambda: r.h.x + 62, 66, 1.3); yield from wet(r, [a], True); yield from up_(r, [a, b], a.x + 4, 62); gone(a, 1.2, .6); b.way = None; yield from r.carry(6); keys.stick(-1); yield from r.roll(-20, 11); keys.stick(); r.h.dir = 'right'; keys.press('light', 3); comes(o, r, lambda: r.h.x + 66, 62, 1.6); comes(b, r, lambda: r.h.x + 27, 64, 1.9); r.wet = True; r.h.two = True; yield from r.b('drag', 0, 4, (110, 5, 18))
        for i in range(2): keys.stage(i + 1); yield from round_(r, (13, 10)[i], foes=(b,), R=(32, 40)[i])
        keys.let('light'); settle(r); gone(b, 1.3, .6); r.wet = False; yield from r.carry(6); keys.press('heavy', 3); yield from hoist(r, [o], r.h.x + 62, 3, 7); o.way = None; o.lean = .25; keys.say('THE LID OF THE WELL'); yield from r.b('wellchain_slam', 3, 12); gone(o, 1.6, .5); yield from r.carry(); yield from r.stand(230)
    return whole(c, go())
def b_chain(r, m): yield from wet(r, [m], go=0, d=.7); yield from wet(r, [m], True, go=0, d=.7); yield from up_(r, [m], None, m.y)
# c: where the hook lies. it stays where it fell; the next press pulls it home, over the ground, through all between it and where he stands now
def fling_(r, foes, x, y, tap='light', wind=6):          # out and past them on their near side: it falls behind them and lies there, the chain slack on the ground
    c, L = r.c, r.L; tap and keys.tap(tap); fx, fy = r.F; f = fx or .01; r.thin = True
    yield from r.b('wellchain_cast', 0, wind, (158, 20), slack=1.2, lean=-3 * f); yield from r.b('wellchain_cast', 0, 1, (118, 24), 'line', slack=1.0, lean=-4 * f); yield from r.b('wellchain_cast', 1, 1, (62, 27), 'line', go=2, smear=True, fat=.8, lean=2 * f)
    yield from r.b('wellchain_cast', 2, 3, world=[x, y, 0], how='line', go=2, smear=True, slack=1.02, fat=.7, lean=4 * f); r.lie(); r.slack = 1.12; pit(c, L, x, y, (13, 18, 20)[L - 1], 70); clods_(c, x, y, 5); wave(c, L, x, y + 1, 26 + 6 * L, 5 + L, 12); c.jolt = 2; yield from r.b('wellchain_cast', 3, 4); r.thin = False
def yank(r, foes, n=8, size=1.0, tap=True, stop=24, tear=False, stay=20):   # the pull: he throws himself back, then it comes home along the ground; the ground is torn as each head tears it, small ones come along
    c, L = r.c, r.L; tap and keys.tap('light'); fx, fy = r.F; f = r.h.f; x0, y0 = r.at[:2]; r.slack = 1.0; lf = f if fx else .01
    if not tear: yield from r.b('back', 0, 2, lean=4 * lf, at=(9, -9)); yield from r.b('rip_back', 0, 3, lean=-3 * lf, at=(8, -10)); c.jolt = 1
    sc = Scar(c, L, 62 if tear else 46); G = []; T = [0]; ex, ey = r.h.x + stop * fx, r.h.y + stop * fy * YF + 1; W = math.hypot(ex - x0, ey - y0) or 1; way = 0 if fx > 0 else 180 if fx else (270 if fy < 0 else 90); done = set()
    def on(q):
        x, y = r.at[:2]; r.h.act, r.h.i = ('rip_back', 'back')[q // 3 % 2], (0, 1, 1)[q % 3]; sc.stamp(x, y + 1, None if not tear else (5, 9, 8)[L - 1]); c.burst(('luw', 'luw', 'uow')[L - 1], x, y, 3, 2 + L, 1.8, way, 110, lift=1.9, shape='chip', rest=16, glow=False); r.load = min(.95, r.load + (.05 if L == 1 else .035 if L == 2 else 0)); c.jolt = 1
        for g in foes:
            if g in done or g.hidden: continue
            if abs(g.x - x) < 11 + g.w * .5 and abs(g.y - y) < 15:
                done.add(g); g.hit(-1.4 * f if fx else 0, 0, 0 if g.big else 1.2, 30, 0, cut=15, size=size); c.stop = 1
                if g.big: g.falls = c.t; g.vx = -2.0 * f
                else: G.append(g)
        for i, g in enumerate(G): g.x += (x + (4 + 17 * i) * fx - g.x) * .5; g.y += (y - 2 - 6 * (i % 2) - g.y) * .3
        d = math.hypot(x - x0, y - y0); gap = (17, 21, 17)[L - 1] if tear else 14
        while T[0] * gap + 5 < d:
            u = (T[0] * gap + 5) / W; X, Y = lerp(x0, ex, u), lerp(y0, ey, u); i = T[0]; T[0] += 1
            if tear: L == 3 and Iron(c, BIG[i % len(BIG)], X, Y, (X + 3 * fx, Y + (-9, -5)[i % 2]), n=4, high=7, stay=stay - i * 2, rig=r, ang=(-34, 12, -58, 40, -8)[i % 5]); L < 3 and Flap(c, L, X, Y - 7 - L, -1, stay - i, i, (1, .7, .9)[i % 3]); L < 3 and i % 2 and Flap(c, 1, X + 6, Y + 7 + L, 1, stay - i, i + 5, .5)
            elif L == 3: Iron(c, KINDS[i % len(KINDS)], X, Y + (-5, 5)[i % 2], r, wait=2, n=6)
            elif L == 1: Flap(c, 1, X, Y - 5, -1, 14, i, .55)
            else: Flap(c, 1, X, Y - 9, -1, 14, i, (.6, .4)[i % 2]); i % 2 and Flap(c, 1, X, Y + 9, 1, 14, i, .4)
    yield from r.b('rip_back', 0, 2, world=[lerp(x0, ex, .12), lerp(y0, ey, .12), 0], how='line', go=-2, each=on, lean=-4 * lf); yield from r.b('rip_back', 0, n, world=[ex, ey, 0], how='both', go=-4, each=on, lean=-(5 + 1.5 * tear) * lf, at=lambda q: (9 - q % 4, -10 - q % 2)); c.jolt = 3 + tear * 2; c.stop = 2 if done else 0
    wave(c, L, ex, ey + 1, (34, 44, 56)[L - 1] * size, 6 + 2 * L, 14, way=(int(fx),) if fx else (-1, 1)); clods(c, ex, ey, 3, 1.8, 2.4, .5, way=int(fx)) if L < 3 else None
    for i, g in enumerate(G): g.hit((1.9 + .9 * i) * fx, 1.2 * fy, 2.8, 28, 14, cut=60, size=1.3 * size)
    yield from r.b('back', 3, 4, load=0, slack=1.1, lean=0)
class Flap:                                             # turf laid open beside the furrow: a tongue of earth, green on its outer edge, it stands, then lies down again
    def __init__(s, c, L, x, y, sd, stay, i, size=1.0): s.c, s.x, s.y, s.sd, s.stay, s.t0 = c, x, y, sd, stay, c.t; s.H = ((11, 19)[L - 1] + 5 * noise2(i, sd + 3)) * size; s.W = (6, 7.5)[L - 1] * (.5 + .5 * size); s.i = i; s.le = 5 * noise2(i, 7) - 2.5; c.each.append(s); c.burst('luw', x, y, 3, 2, 1.2, lift=1.5, shape='chip', rest=12, glow=False)
    def __call__(s, sc, t):
        q = t - s.t0
        if q > s.stay + 5: return
        up = min(1.15, .45 + .4 * q) if q < 3 else 1 if q < s.stay else 1 - (q - s.stay) / 6; f = s.c.me.f; px = {}      # a cut sod tipped up the way it was pulled, no two at one slant: broken corners, turf on its outer face, roots out of the break
        L_, T_ = s.H * 1.05, max(3.5, s.W * (.75 + .5 * noise2(s.i, s.sd + 11))); a = math.radians((112 + 40 * noise2(s.i, s.sd + 5)) * (.6 + .4 * up)) if up > .5 else math.radians(150); u0, u1 = math.cos(a), math.sin(a)
        for i in range(-2, round(L_ * 2) + 3):
            for j in range(round(T_ * 2) + 1):
                u, v = i / 2, j / 2; cut_ = L_ - 3.5 * noise2(int(v) // 2, s.i, 4) - (2 if v < 1.5 else 0)
                if u > cut_: continue
                c = ('l' if noise2(int(u) // 2, s.i) > .25 else 'g') if v < 1.6 else 'g' if v < 2.6 else 'k' if noise2(int(u) // 3, int(v) // 2, s.i + 8) > .9 else 'u' if noise2(int(u) // 3, int(v) // 2, s.i) > .45 and v < T_ * .7 else 'w'
                X, Y = round((u * u0 + v * u1 - L_ * u0 * .5) * f), round(-u * u1 + v * u0); 
                if Y <= 1: px[X, Y] = c
        px and sc.put(Cell(open_(land(s.c, px))), s.x, s.y, shadow=False, z=-.5)
def low_(r, foes, a1=-28, d=1.0):                        # the third: low round him, through them, and it lies out on the other side
    c, L = r.c, r.L; R = RE[L - 1] * d; F = r.h.f if r.F[0] else .01; keys.tap('light'); yield from r.b('wellchain_lash', 0, 6, (128, 2, R * .55), slack=1.05, lean=-4 * F); yield from r.b('wellchain_lash', 1, 1, (75, 4, R * .8), 'line', go=3, slack=1.0, fat=.9, lean=F); yield from r.b('wellchain_lash', 1, 2, (6, 6, R), 'line', go=2, smear=True, lean=4 * F); struck(r, foes, .9, size=1.1, reach=17); yield from r.b('wellchain_lash', 2, 3, (a1, 0, R * 1.25), 'out', smear=True, lean=3 * F); r.lie(); r.slack = 1.1; X, Y = r.at[:2]; pit(c, L, X, Y, 15, 50); clods_(c, X, Y, 5); yield from r.b('wellchain_lash', 3, 4)
def c_light(level):
    c = Field2(ground=('lawn', 'grass', 'grass')[level - 1]); r = Rig(c, 36, 58, level); a = Mob(c, 80, 58, 'crab'); b = Mob(c, 206, 62, 'imp'); d = Mob(c, 232, 68, 'crab'); L = level
    def go():
        keys.say('1: IT FLIES PAST AND LIES THERE'); yield from r.stand(8); yield from fling_(r, [a], 124, 70); comes(a, r, lambda: r.h.x + 34, 64, .7); keys.say('IT STAYS. HE WALKS'); keys.stick(0, 1); yield from r.go(6, 8, keep=True); keys.stick(); a.way = None; keys.say('2: HOME, THROUGH ALL BETWEEN'); yield from yank(r, [a]); comes(b, r, lambda: r.h.x + 46, 62, 2); comes(d, r, lambda: r.h.x + 70, 72, 2)
        keys.say('3: LOW ROUND, IT LIES OUT THERE'); yield from low_(r, [a]); gone(a, 1.2, .6); yield from r.stand(4); keys.say('4: HOME AGAIN'); yield from yank(r, [b, d]); yield from r.carry(7); r.load = 0; yield from r.stand(6)
        keys.say('HELD: HE TOWS IT THROUGH THEM'); keys.press('light', 1); G = [g for g in (b, d) if not g.hidden]; comes(b, r, lambda: r.h.x + 52, 60, 1.5); comes(d, r, lambda: r.h.x + 76, 68, 1.5); yield from fling_(r, G, 144, 72, None); keys.stage(1); keys.stick(-1); sc = Scar(c, L); tow = []; m = max(1, round((r.h.x - 18) / 1.1)); b.way = d.way = None
        def on(k):
            x, y = r.at[:2]; sc.stamp(x, y + 1); k % 2 == 0 and c.burst('luw' if L < 3 else 'uow', x, y, 3, 2 + L, 1.4, 0, 110, lift=1.6, shape='chip', rest=14, glow=False); r.load = min(.9, r.load + .02); k % 7 == 0 and (Iron(c, KINDS[k // 7 % 12], x + 10, y + (-6, 6)[k // 7 % 2], r, n=6) if L == 3 else Flap(c, 1, x, y - 6, -1, 14, k, .6))
            for g in G:
                if g not in tow and abs(g.x - x) < 14: tow.append(g); g.hit(-1, 0, 1, 40, cut=20); g.shake = 1
                if g in tow: g.x += (x + 5 + 17 * tow.index(g) - g.x) * .3; g.stunned = 20
        r.slack = 1.0; dist = r.at[0] - r.h.x; y0 = r.at[1]
        for k in range(m): r.h.act, r.h.i = 'walk', 5 - k // 3 % 6; r.h.x -= 1.0; dist = max(34, dist - 1.6); r.at = [r.h.x + dist, lerp(y0, r.h.y + 2, k / m), 0]; on(k); r.pull(-(3 + k % 6 // 3) * r.h.f); r.aim((8, -10)); yield
        keys.let('light'); keys.stick(); [setattr(g, 'shake', 0) for g in G]; yield from yank(r, G, 4, 1.1, tap=False, stop=22); yield from r.stand(5); [gone(g, 1.3, .6) for g in G]; yield from r.carry(); r.load = 0; yield from r.stand(210)
    return whole(c, go())
def dig(r, foes, x, y, per=10):                         # held: it lies out there, he winds the chain in link by link and hangs back on it, it digs itself deeper; let go and the whole strip comes up
    c, L = r.c, r.L; f = r.h.f; yield from fling_(r, [], x, y, None)
    for i in range(3):
        keys.stage(i + 1); r.bury = 2 + 3 * i; clods(c, x, y, 1 + i, 1.1, 2, .3); r.slack = (1.04, 1.01, 1.0)[i]
        for k in range(per): r.h.act, r.h.i = ('back', 'rip_back', 'drag')[k // 4 % 3], (0, 1)[k // 2 % 2]; r.h.tremble = i > 0 and k % 3 == 0; r.h.x -= .22 * f; c.jolt = i > 0 and k % 3 == 0; r.pull(-(1.5 + 2 * i + (k % 5 < 2)) * f); r.aim((9 - k % 5, -11 + k % 5 // 2)); yield
    keys.let('heavy'); r.h.tremble = 0; r.bury = 0; yield from yank(r, foes, 7, 1.4, tap=False, tear=True, stay=(20, 26, 18)[L - 1])
def c_heavy(level):
    c = Field2(ground=('grass', 'lawn', 'sand')[level - 1]); r = Rig(c, 40, 60, level); a = Mob(c, 88, 58, 'imp'); b = Mob(c, 204, 58, 'crab'); d = Mob(c, 226, 64, 'imp')
    def go():
        keys.say('OUT AND HOME IN ONE'); yield from r.stand(8); yield from fling_(r, [a], 128, 70, 'heavy'); yield from yank(r, [a], 7, 1.1, tap=False); gone(a, 1.2, .6); yield from r.carry(); r.load = 0; comes(b, r, lambda: r.h.x + 52, 58, 2); comes(d, r, lambda: r.h.x + 74, 63, 2); yield from r.stand(8); yield from until(lambda: b.x < r.h.x + 58, 24); b.speed = d.speed = .3; keys.say('HELD: WOUND TIGHT, IT DIGS IN'); keys.press('heavy', 3); yield from dig(r, [b, d], 146, 71)
        keys.say(('THE TURF LIES OPEN', 'FOUR FURROWS, THE SODS STAND', 'EVERY IRON ON ITS WAY STANDS UP')[level - 1]); yield from r.b('back', 3, (4, 8, 18)[level - 1]); gone(b, 1.3, .5); gone(d, 1.3, .9); yield from r.carry(); r.load = 0; yield from r.stand(210)
    return whole(c, go())
def onback(o, r):                                       # the banger's legs are pulled from under it: it goes over on its back, lies, and rolls up again
    def d(sc, t):
        if getattr(o, 'falls', None) is None: return
        q = t - o.falls; o.lean = 1.25 * EASE['drop'](min(1, q / 7)) if q < 26 else 1.25 * max(0, 1 - (q - 26) / 8); o.stunned = 8; o.sq = 1 - .22 * min(1, q / 8) * (q < 30)
        if q == 7: r.c.jolt = 4; wave(r.c, r.L, o.x + 10, o.y + 2, 60, 11, 16); [r.c.burst('uuw', o.x + 14, o.y, 6, 8, 2, lift=2, shape='chip', rest=16, glow=False)]
        if q > 34: o.falls = None; o.lean = 0; o.sq = 1
    r.c.each.append(d)
def c_big(level):
    c = Field2(ground='sand'); r = Rig(c, 34, 62, level); o = Mob(c, 122, 62, 'banger'); onback(o, r)
    def go():
        keys.say('BEHIND THE BIG ONE'); yield from r.stand(6); comes(o, r, lambda: r.h.x + 60, 62, .8); yield from r.stand(8); yield from fling_(r, [], 138, 72); o.way = None; keys.say('ITS LEGS GO FROM UNDER IT'); yield from yank(r, [o], 8, 1.2); yield from r.stand(10); yield from low_(r, [o]); yield from yank(r, [], 7, 1.1); yield from r.stand(4); o.lean = 0; o.stunned = 20; keys.press('heavy', 3); keys.say('AND THE STRIP IT STANDS ON'); yield from dig(r, [o], 142, 72, 6); yield from r.stand(10); yield from r.carry(); r.load = 0; yield from until(lambda: getattr(o, 'falls', None) is None, 30); yield from r.stand(150)
    return whole(c, go())
def c_fight(level):
    c = Field2(ground='beach'); r = Rig(c, 22, 60, level); a = Mob(c, 92, 58, 'crab'); b = Mob(c, 150, 70, 'imp'); o = Mob(c, 214, 60, 'banger'); onback(o, r)
    def go():
        keys.say(''); yield from r.stand(4); keys.stick(1); yield from r.go(6); yield from r.go(16, run=True); keys.stick(); yield from fling_(r, [a], 132, 70, wind=3); comes(b, r, lambda: r.h.x + 62, 66, 1.2); keys.stick(0, 1); yield from r.go(0, 5, keep=True); keys.stick(); yield from yank(r, [a, b], 7); b.stunned = 10; comes(o, r, lambda: r.h.x + 88, 66, 2.2); yield from low_(r, [a, b]); gone(a, 1.2, .6); yield from yank(r, [b], 6); gone(b, 1.2, .7); yield from r.carry(4); r.load = 0
        keys.stick(-1); yield from r.roll(-14, 9); keys.stick(); r.h.dir = 'right'; keys.say('TOO SHORT: IT LIES THERE'); yield from fling_(r, [], r.h.x + 56, 72, wind=4); keys.say('IT WALKS ONTO THE CHAIN'); o.speed = 2; o.way = lambda: (r.h.x + 32, 68); yield from until(lambda: o.x < r.h.x + 42, 26); o.way = None; yield from yank(r, [o], 6, stop=20); keys.say(''); yield from r.stand(1); yield from r.carry(4); r.load = 0; o.falls = None; o.lean = 0; o.stunned = 20; keys.press('heavy', 3); yield from dig(r, [o], 146, 72, 5); gone(o, 1.6, .5); yield from r.carry(); r.load = 0; yield from r.stand(230)
    return whole(c, go())
def c_chain(r, m):                                      # up: out and home; down: that, and the low one
    fy = r.F[1]; yield from fling_(r, [m], 90, r.h.y + 46 * fy * YF, wind=5); yield from yank(r, [m], 6, .9, stop=22)
    if fy > 0: yield from low_(r, [m], -40, .72); yield from yank(r, [m], 5, .9, stop=22)
SCENES = {f.__name__: f for f in (arms, a_light, a_heavy, a_big, a_fight, updown('a', a_chain), b_light, b_heavy, b_big, b_fight, updown('b', b_chain), c_light, c_heavy, c_big, c_fight, updown('c', c_chain))}; LEVELS = {f'{s}_{k}': v for s in 'abc' for k, v in (('big', (2,)), ('fight', (3,)), ('updown', (2,)))}
