# metal_lace.py: the Wirewright's metal over the scenes of shard.py: thin copper wire under tension. what he holds are hollow drawings of a few straight strands, a mob each;
# struck, their strings swing and settle; its way through the air is lines side by side; it bites as parallel cuts. wear(level) puts it on
import inspect, math, random
import shard, metal, scene, body_lace
from body_lace import wire, way, HOMES, KIND
from metal import marks
from scene import Cell, EASE, P, Key, lerp, ink, noise2
from shard import SL, SHAPES
ST = dict(since=99)
# a shape: the outline of the one thing its mob is known by. F a closed outline, two px strong; M the same with a dark woven ground; s an open strand, two px; u a dark strand; W its light; H a hole
def oval(x, y, rx, ry, n=10): return [(x + rx * math.cos(i / n * math.tau), y + ry * math.sin(i / n * math.tau)) for i in range(n)]
W_ = dict(
    crab=[('F', (0, 0), (.2, -.28), (.55, -.44), (.88, -.32), (1.04, -.04), (.74, -.17), (.48, -.15), (.3, 0)), ('F', (0, 0), (.18, .26), (.5, .38), (.8, .27), (.96, .06), (.68, .14), (.46, .11), (.3, 0)), ('u', (.55, -.42), (.48, -.17)), ('u', (.5, .36), (.46, .13))],
    grazer=[('M', *oval(.34, 0, .3, .33)), ('F', (.6, -.42), (1.02, -.36), (.74, -.2), (1.04, -.12), (.76, 0), (1.04, .12), (.74, .2), (1.02, .36), (.6, .42)), ('s', (.12, -.24), (.08, -.44), (.26, -.32)), ('W', (.44, -.14), (.5, -.14))],
    collie=[('M', (0, -.1), (.16, -.3), (.12, -.74), (.32, -.46), (.42, -.46), (.5, -.8), (.6, -.4), (.72, -.24), (1.08, -.16), (1.08, .02), (.7, .08), (.96, .16), (.92, .28), (.54, .3), (.3, .4), (0, .2)), ('W', (.55, -.2), (.6, -.18)), ('k', (1.04, -.1), (1.08, -.1))],
    kite=[('F', (0, 0), (.42, -.52), (1.08, -.12), (.5, .46)), ('u', (0, 0), (1.08, -.12)), ('u', (.42, -.52), (.5, .46))],
    banger=[('F', (0, -.07), (.55, -.13), (.55, .13), (0, .07)), ('F', (.55, -.13), (.92, -.5), (1.02, -.2), (1.02, .2), (.92, .5), (.55, .13)), ('s', (.92, -.5), (.84, -.18), (.84, .18), (.92, .5)), ('u', (.68, -.24), (.68, .24))],
    tripod=[('s', (.22, -.08), (1.02, -.52)), ('s', (.22, .08), (1.02, .52)), ('s', (.26, 0), (1.1, 0)), ('s', (.96, -.58), (1.08, -.46)), ('s', (.96, .58), (1.08, .46)), ('M', *oval(.16, 0, .17, .19, 8)), ('W', (.12, 0), (.2, 0))],
    pigeonhole=[('M', (0, -.01), (.08, -.38), (1.04, -.38), (1.04, -.05)), ('M', (0, .01), (.08, .38), (1.04, .38), (1.04, .05)), ('H', (.28, -.2)), ('H', (.56, -.21)), ('H', (.84, -.21)), ('H', (.28, .2)), ('H', (.56, .21)), ('H', (.84, .21))],
    ogre=[('M', (0, -.05), (.3, -.07), (.62, -.2), (.86, -.25), (1.0, -.19), (1.07, -.04), (1.05, .1), (.96, .22), (.8, .24), (.58, .17), (.3, .07), (0, .05)), ('u', (.36, -.08), (.4, .1)), ('u', (.48, -.13), (.52, .14)), ('o', (.66, -.2), (.7, .2)), ('o', (.86, -.24), (.9, .23)), ('W', (.72, -.16), (.82, -.18))],
    cobra=[('s', (0, 0), (.12, .1), (.24, .08), (.34, 0)), ('M', (.3, -.05), (.4, -.36), (.58, -.44), (.76, -.3), (.84, -.12), (.84, .12), (.76, .3), (.58, .44), (.4, .36), (.3, .05)), ('F', (.8, -.12), (.94, -.18), (1.12, -.1), (1.18, 0), (1.12, .1), (.94, .18), (.8, .12)), ('s', (.56, -.26), (.56, -.12)), ('s', (.56, .12), (.56, .26)), ('W', (1.0, -.08), (1.02, -.08)), ('W', (1.0, .08), (1.02, .08)), ('o', (1.2, 0), (1.34, 0)), ('o', (1.34, 0), (1.42, -.08)), ('o', (1.34, 0), (1.42, .08))],
    suit=[('F', (.3, -.46), (1.04, -.46), (1.04, .46), (.3, .46)), ('s', (.3, -.18), (.1, -.18), (.1, .18), (.3, .18)), ('u', (.32, -.1), (1.02, -.1)), ('W', (.6, -.1), (.72, -.1))],
    demon=[('s', (0, 0), (.5, 0)), ('M', (.48, -.22), (.58, -.34), (.88, -.34), (1.0, -.22), (.98, .04), (.88, .12), (.88, .3), (.6, .3), (.6, .12), (.48, .04)), ('s', (.56, -.34), (.38, -.48), (.36, -.74)), ('s', (.92, -.34), (1.1, -.48), (1.12, -.74)), ('H', (.62, -.09)), ('H', (.86, -.09)), ('W', (.62, -.09), (.62, -.09)), ('W', (.86, -.09), (.86, -.09)), ('k', (.68, .14), (.68, .28)), ('k', (.78, .14), (.78, .28))])
W_['blade'] = [('s', (0, -.06), (.5, -.16), (1.04, 0), (.5, .16), (0, .06)), ('u', (0, 0), (1.04, 0))]
def filled(R):                                       # px within a closed outline
    ys = [y for _, y in R]; out = set()
    for y in range(math.ceil(min(ys)), math.floor(max(ys)) + 1):
        X = sorted(a[0] + (y - a[1]) * (b[0] - a[0]) / (b[1] - a[1]) for a, b in zip(R, R[1:] + R[:1]) if (a[1] <= y) != (b[1] <= y))
        for a, b in zip(X[::2], X[1::2]): out.update((x, y) for x in range(math.ceil(a), math.floor(b) + 1))
    return out
def strung(name, at, ang, L, t, k=1.0, open_=0, vib=0.0, flip=1, only=None, bare=False):
    """a shape in wire: k how far it is drawn tight, slack it is a tangle at the hand; open_ degrees its jaws stand apart; vib px it still shivers; only: one of its jaws"""
    S = W_.get(name, W_['blade']); px = {}; a = math.radians(ang); u, v = math.cos(a), math.sin(a); jaws = name in ('crab', 'pigeonhole'); slim = min(1, 34 / L) ** .7 if L > 34 and name in ('ogre', 'demon', 'grazer') else 1; pull = 1 if k >= 1 else 1.12 * k ** .6 if k > .45 else k * 1.3; thin = 1 if k >= 1 else k
    for i, (c, *Q) in enumerate(S):
        side = -1 if sum(z for _, z in Q) < 0 else 1
        if only and side != only: continue
        w = math.radians((max(-3, open_ + 7) if name == 'pigeonhole' else open_) * side * jaws); R = [(p * math.cos(w) - z * math.sin(w), (p * math.sin(w) + z * math.cos(w)) * flip * thin * slim) for p, z in Q]
        if k < 1: R = [(p * pull, z + (1 - k) * .16 * math.sin(p * 19 + i + t)) for p, z in R]
        n = len(R); R = [(p, z + (vib / max(12, L)) * math.sin(t * 2.3 + j * 2.1) * (j % 2)) for j, (p, z) in enumerate(R)]; R = [(at[0] + (p * u - z * v) * L, at[1] + (p * v + z * u) * L) for p, z in R]
        if bare and c in 'MH': c = 'F' if c == 'M' else ''
        if not c: continue
        if c == 'H': x, y = map(round, R[0]); px.update({(x + e, y + d): 'k' for e in (-1, 0, 1) for d in (-1, 0, 1)}); continue
        if c in 'MF':
            I = filled(R); px.update({q: 'k' if (q[0] - round(at[0]) + q[1] - round(at[1])) % 4 == 0 or (q[0] - round(at[0]) - q[1] + round(at[1])) % 4 == 0 else 'w' for q in I} if c == 'M' else {}); E = {}
            for A, B in zip(R, R[1:] + R[:1]): wire(E, A, B, 's')
            for x, y in list(E):
                for e, d in ((0, 1), (1, 0), (0, -1), (-1, 0)):
                    z = (x + e, y + d)
                    if z in I and z not in E: px[z] = 'o' if L > 20 else 'u'
            q0 = (t * .03 + i * .4) % 1.6 * len(E); px.update({q: 'W' if abs(j - q0) < 2 else c_ for j, (q, c_) in enumerate(E.items())}); continue
        for A, B in zip(R, R[1:]):
            if c == 's': E = wire({}, A, B, 's'); flat = abs(A[0] - B[0]) > abs(A[1] - B[1]); [px.setdefault((x + (not flat), y + flat), 'o') for x, y in E] if L > 20 else None; px.update(E)
            else: wire(px, A, B, c)
    return ink(px)
def size_(n, L, m): return max(L, (21 if n == 'collie' else 26) * SL[m.level - 1] ** .5 * m.big) if n in ('collie', 'cobra', 'suit') else L
def now(m): return 2.4 * math.exp(-ST['since'] / 5) if ST['since'] < 16 else 0
def px_(s, at, ang, f=1):
    if s.hide: return {}
    me = s.c.me; hot = me.smearing or s.hot > 0
    if getattr(s, 'seen', -1) != s.c.t: s.seen = s.c.t; ST['since'] = 0 if hot else ST['since'] + 1
    if s.name in HOMES:                              # nothing learnt: the cradle between his two hands
        p = me.live()
        if not p.far: return {}
        b = body_lace.arm(KIND, me.level, me.side_, p.far, 1, p)[1]; px = {}; r = me.side_ == 'right'; vb = now(s) + min(1.5, abs(me.soft) * .3)
        for i in range(3): o = (i - 1) * 3; d = (o, 0) if r else (o * .6, o * .8); wire(px, (at[0] + 2 + d[0], at[1] + d[1]), (b[0] + d[0], b[1] + d[1]), 's', vb * math.sin(s.c.t * 2.1 + i * 2), (s.c.t * .07 + i * .3) % 1.8)
        return ink(px)
    if s.name in ('suit', 'collie') and s.away: return {}
    L = size_(s.name, s.len(), s); a = math.radians(ang); k = s.k / s.n if s.k < s.n and getattr(s, 'done', '') != s.name else 1; s.done = s.name if s.k >= s.n else getattr(s, 'done', ''); bend = math.degrees(s.lag) * .5; root = (at[0] + math.cos(a) * 1.5, at[1] + math.sin(a) * 1.5); caught = s.name == 'pigeonhole' and s.lit
    out = strung(s.name, root, ang + bend, L, s.c.t, k, max(s.open, 5) if caught else s.open, now(s) + min(1.6, abs(s.lag) * 5), only=-1 if caught else None); s.near = (root, ang + bend, L, k) if caught else None
    p = me.p
    if me.side_ == 'right' and p.near and k >= 1 and s.name in ('banger', 'ogre', 'kite', 'tripod'):       # his other hand keeps the big ones taut on a strand
        b = body_lace.arm(KIND, me.level, 'right', body_lace.other(p.near), 1, me.live())[1]; w = wire({}, b, (at[0] + math.cos(a) * L * .5, at[1] + math.sin(a) * L * .5 - 2), 'u', now(s) * math.sin(s.c.t * 2)); out = {**ink(w), **out}
    if s.name == 'demon' and k >= .55: out.update(shard.x_fire(s, at, ang + bend, L, f))
    return out
def small(m, n, at, ang, k): return {}                # his other hand is free: what is not at work hangs slack (older)
def tongue(level, at, ang, tg, t, big=1.0, *a, **k): return strung('blade', at, ang + tg[2], tg[0] * SL[level - 1] * big, t) if tg[0] * big > 3 else {}
# ---- a mob in wire: its outline, a few hoops, the far side dark, the land seen through it
def grown(px, g):
    if g == 1: return px
    xs, ys = [x for x, _ in px], [y for _, y in px]; return {(X, Y): c for X in range(math.floor(min(xs) * g) - 1, math.ceil(max(xs) * g) + 2) for Y in range(math.floor(min(ys) * g) - 1, math.ceil(max(ys) * g) + 2) for c in [px.get((round(X / g), round(Y / g)))] if c}
def cage(px, t=0, from_=0.0, hot=False):
    if not px: return {}, []
    M = marks(px); inn = lambda q: q in px; rim = [q for q in px if not all(inn((q[0] + a, q[1] + b)) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))]; xs, ys = [x for x, _ in px], [y for _, y in px]; cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2; h = max(ys) - min(ys); rs = set(rim)
    order = sorted(rim, key=lambda q: -math.atan2(q[0] - cx, q[1] - cy)); n = len(order); out = {}; far = {}; front = {}
    for y0 in range(min(ys) + 4, max(ys) - 2, 6 if h > 20 else 5):
        for x in range(min(xs), max(xs) + 1):
            for d, T, c in ((-.3, far, 'u'), (.22, front, 'o')):
                q = (x, y0 + round((x - cx) * d))
                if q in px and q not in rs and (d > 0 or (x + q[1]) % 2 == 0 or h > 20): T[q] = c
    left = set(order[int(from_ * n):]); lim = lambda q: from_ <= 0 or (math.atan2(q[0] - cx, q[1] - cy) < math.pi - from_ * math.tau)
    for q, c in far.items(): out.update({q: c} if lim(q) else {})
    for q in left:
        for a, b in ((1, 0), (0, 1)):
            z = (q[0] + a, q[1] + b)
            if z in px and z not in rs: out[z] = 'k'
    for q, c in front.items():
        if lim(q): z = (q[0], q[1] + 1); out.update({z: 'k'} if z in px and z not in rs else {}); out[q] = 'W' if hot else c
    for i, q in enumerate(order):
        if q in left: out[q] = 'W' if hot or (i - t * 3) % 60 < 5 else 's' if q[0] + q[1] < cx + cy + h * .3 else 'o'
    for q in M: out.update({q: 'W'} if lim(q) else {})
    for q in left:
        for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)): z = (q[0] + a, q[1] + b); out.setdefault(z, 'k') if z not in px else None
    return out, order[int(from_ * n):]
def cast(px, level, t=0, *a, **k): return cage(px, t)[0]
def CASE(lv, t=0): return strung('suit', (0, -20), 90, 20, t)
def oil(c, s, lv): return dict(k='k', g='o', l='s', W='W').get(c, c) if c in 'kglW' else c
def oiled(px, lv, t=0): return {(x, y): dict(k='k', g='o', l='s').get(c, c) for (x, y), c in px.items()}
# ---- what it sheds: a torn end that springs, turns over, lies, and is gone
class Mote:
    def __init__(s, lv, x, y, up, vx, vy, vu, z=2): s.x, s.y, s.up, s.vx, s.vy, s.vu, s.z = x, y, up, vx, vy, vu, z; s.t = 0; s.a = random.random() * 7; s.w = random.uniform(-.5, .5); s.life = random.randrange(20, 32); s.l = random.choice((3, 4, 5))
    def step(s, me):
        s.t += 1; s.x += s.vx; s.y += s.vy; s.up += s.vu; s.vu -= .32; s.a += s.w; s.vx *= .95
        if s.up <= 0 and s.vu < 0: s.up = 0; s.vu = -s.vu * .45 if s.vu < -.8 else 0; s.vx *= .6; s.w *= .5; s.vy = 0
    def draw(s, sc):
        l = s.l * min(1, (s.life - s.t) / 8); u, v = math.cos(s.a), math.sin(s.a) * (1 if s.up else .3); px = wire({}, (-u * l, -v * l), (0, 0), 's' if s.t < 14 else 'o'); wire(px, (0, 0), (u * l * .5 - v * l * .6, v * l * .5 + u * l * .6), 'W' if s.t < 4 else 'o'); sc.put(Cell(ink(px), True), s.x, s.y + 1, lift=s.up, shadow=False, z=s.z)
# ---- its way through the air: strings side by side, each as long as it is out, white at the head
def draw(s, sc, t):
    for m in s.motes: m.draw(sc)
    if getattr(s, 'near', None) and not s.hide: r, a, L, k = s.near; me = s.c.me; sc.put(Cell({(x * me.f, y): v for (x, y), v in strung('pigeonhole', r, a, L, t, k, max(s.open, 5), 0, 1, 1, True).items()}, True), me.x, me.y + 1.5, lift=me.lift + 1.5, shadow=False, z=1)
    W = s.way
    if len(W) < 2 or not any(q[5] for q in W[1:]): return
    me = s.c.me; px = {}; n = len(W); N = (4, 5, 5)[s.level - 1]
    for i in range(N):
        r = 1.0 - i * (.13 if s.level > 1 else .15); pts = []
        for j in range(1, n):
            if not W[j][5]: continue
            A, B = W[j - 1], W[j]; m = max(3, round(abs(B[2] - A[2]) / 7))
            for q in range(m + 1): k = q / m; x, y, a, L = (lerp(A[z], B[z], k) for z in range(4)); pts.append(((n - 1 - j + 1 - k) / (4.6 - .55 * i), x + math.cos(math.radians(a)) * L * r, y + math.sin(math.radians(a)) * L * r))
        for (g, a, b), (g1, c, d) in zip(pts, pts[1:]):
            if g > 1 or (g > .55 and int(g * 13 + i) % 3 == 0): continue
            wire(px, (a, b), (c, d), 'W' if g < (.42 if i == 0 else .22) else 's' if g < .6 else 'o' if g < .85 else 'u')
    if px: sc.put(Cell(ink({(x - round(me.x), y): c for (x, y), c in px.items()}), True), me.x, me.y, shadow=False, z=.3)
# ---- where it bites: strings drawn through it, three to five cuts side by side; then each snaps in the middle and its halves whip apart
def splash(c, x, y, up, way_=0, size=1.0, wide=200, n=None, z=3, way=None):
    way_ = way if way is not None else way_; c.wounds = [w for w in getattr(c, 'wounds', []) if c.t - w[0] < 3]; close = any(abs(w[1] - x) < 12 for w in c.wounds); c.wounds.append((c.t, x))
    if close: return
    lv = c.metal.level; t0 = c.t; n = min(5, 2 + lv); a = math.radians(way_ - 38 * (1 if math.cos(math.radians(way_)) >= 0 else -1)); u, v = math.cos(a), math.sin(a); l = (13, 15, 17)[lv - 1] * min(1.5, size ** .5); N = 10
    def d(sc, t):
        k = t - t0; px = {}
        if k > N: return
        for i in range(n):
            o = (i - (n - 1) / 2) * 4.2; m = l * (1 - .17 * abs(i - (n - 1) / 2)); s = (i - (n - 1) / 2) * 2.5; C = (-v * o + u * s, u * o + v * s)
            if k < 4:
                e = (.8, 1, 1.05, 1.1)[k]; A, B = (C[0] - u * m * e, C[1] - v * m * e), (C[0] + u * m * e, C[1] + v * m * e); wire(px, A, B, 'W' if k < 3 else 's')
                if k in (1, 2) and size >= .9: wire(px, (A[0] * .75, A[1] * .75 + 1), (B[0] * .75, B[1] * .75 + 1), 'W' if k < 2 else 's')
            else:
                g = (k - 4) / (N - 4)
                for q in (-1, 1): e0, e1 = m * lerp(.25, 1.05, g ** .7), m * lerp(1.1, 1.35, g); w = q * g * .5 * (1 if i % 2 else -1); p = lambda e: (C[0] + (u * math.cos(w) - v * math.sin(w)) * e * q, C[1] + (v * math.cos(w) + u * math.sin(w)) * e * q + 5 * g * g); wire(px, p(e0), p(e1), 's' if g < .4 else 'o' if g < .75 else 'u', 2 * q * (1 - g))
        sc.put(Cell(ink(px), True), x, y + 1, lift=up, shadow=False, z=z)
    c.each.append(d); c.metal.spray(x, y, up, way_, round((3, 4, 6)[lv - 1] * size), 2.4 * size ** .5, wide * .6)
def scar(c, x, y, l=12, f=1, life=30):               # fine cuts side by side, the grass between them shorn short
    t0 = c.t; n = 2 + c.metal.level
    def d(sc, t):
        k = (t - t0) / life; px = {}
        if k >= 1: return
        for i in range(n):
            m = l * (1 - .12 * i) * (1 - max(0, k - .5) * 2 * (.5 + .5 * (i % 2)))
            if m > 1: b = (i - (n - 1) / 2) * 2.6; wire(px, (-m + i * 2 * f, b), (m + i * 2 * f, b - 1), 'n' if k < .22 else 'g'); [px.setdefault((round(q + i * 2 * f), round(b + 1)), 'g') for q in range(round(-m), round(m), 3)] if k < .8 else None
        sc.flat(Cell(px, True), x, y)
    c.each.append(d); c.burst('turf', x, y, 1, 4 + l // 4, 1.6, 180 if f < 0 else 0, 120, lift=1.8, shape='leaf', rest=16, glow=False)
# ---- what he holds beside the one in his hand hangs slack at his back, a hank each; level 3: the first is drawn tight with a jerk for its own blow behind him, then hangs slack again
def hank(px, x, y, sway, l=9):                        # one slack loop, land seen through it, tied at its neck
    e = (x + sway, y + l); wire(px, (x, y), e, 'o', 2.2); wire(px, (x, y), e, 'u', -2.2); px[round(x), round(y) + 1] = px[round(x), round(y)] = 's'
def older(me):
    m = me.c.metal; n = min(me.level - 1, sum(q != m.name for q in m.know)); u = me.lash
    if n < 1 or me.hidden: return {}
    k = [q for q in m.know if q != m.name][::-1]; r = me.side_ == 'right'; p = me.live(); g = body_lace.push(body_lace.kept(p), me.side_); t = me.c.t; blow_ = me.level > 2 and n > 1 and abs(u) > .02 and not m.hide; px = {}; out = {}
    if m.hide and m.name == 'crab': return {}
    for i in range(n):
        if blow_ and i == n - 1: continue
        x, y = body_lace.rib((.5, .88)[i]) if r and me.level > 2 else (-12, -13) if r else ((19, -13), (-20, -13))[i]; sx, sy = (0, 0) if r and me.level > 2 else g(y); sway = max(-5, min(5, me.soft * .5)) + math.sin(t * .13 + i * 2) * .7; h = {}; wire(h, (-4, y - 1), (x, y), 'u') if r and me.level < 3 else None; hank(h, x, y, sway); px.update({(a + round(sx), b + round(sy)): c for (a, b), c in h.items()})
    out = ink(px)
    if blow_:
        sx, sy = g(-15); w = max(0, min(1, u)); e = (lerp(-9 + sx, me.tailto[0] * .62, w), lerp(-13 + sy, -me.tailto[1], w)); tight = max(.12, min(1, (abs(u) + .1) / .75)); s_ = wire({}, (-3 + sx, -15 + sy), e, 's', 1.5 * math.sin(t * 2)); L = max(24, SHAPES[k[-1]][0][0] * SL[me.level - 1] * .8); out = {**out, **ink(s_), **strung(k[-1], e, lerp(205, 180, w), L, t, tight, 0, 2 * (1 - w), -1)}
    return out
# ---- light held: how it learns. a wire bites it, he walks it round the mob from its feet to its head, faster and faster, pulls it off: its cage stands there, open
def learn(c, me, m, f, quick=True):
    keys = shard.keys; keys.press('light', 1); way0, f.way = f.way, None; f.stunned = 90; f.vx = f.vy = 0; side = 1 if me.x < f.x else -1; raw0 = shard.cellof(f.kind).px; H = -min(y for _, y in raw0); hw = max(abs(x) for x, _ in raw0); rx = hw + 11; ry = 9; gap = abs(f.x - me.x); want = min(gap + 6, 46 + 14 * f.big); st = dict(on=0.0, th=0.0, tight=0.0, hot=0, off=0); turns = 2 if quick else 3; end = turns * math.tau; fx, fy = f.x, f.y; me.busy = 1; m.hide = True; me.calm = False
    at_ = lambda th: math.pi - th if side > 0 else th
    def width(h): X = [abs(x) for x, y in raw0 if abs(-y - h) < 3]; return (max(X) if X else hw * .5)
    def loops(sc, t):
        if st['off']: return
        h_ = me.hand(); hand = (me.x + me.f * h_[0] - fx, h_[1] - me.lift + me.y - fy); A, B = {}, {}; last = None; n = max(1, int(st['th'] / .11))
        for i in range(n + 1):
            th = st['th'] * i / n; a = at_(th * 3); h = 2 + (H - 7) * th / end; r = width(h) + 2.5 - 2 * st['tight']; q = (math.cos(a) * r, math.sin(a) * 3.4 - h)
            if last: wire(A if math.sin(a) >= -.05 else B, last, q, ('W' if st['hot'] or th > st['th'] - .9 else 's') if math.sin(a) >= -.05 else 'u')
            last = q
        w = dict(); q = last or (0, -H * .4); e = (lerp(hand[0], q[0], st['on']), lerp(hand[1], q[1], st['on'])); wire(w, hand, e, 's', 0, (t * .23) % 1.1); behind = me.y < fy - 1
        if B: sc.put(Cell(B, True), fx, fy - .5, shadow=False, z=-.4)
        if A: sc.put(Cell(ink(A), True), fx, fy + .5, shadow=False, z=.4)
        sc.put(Cell(ink(w), True), fx, fy + (-.4 if behind else .6), shadow=False, z=-.3 if behind else .5)
    c.each.append(loops); G = shard.G; X = lambda th: (fx + math.cos(at_(th)) * rx, fy + math.sin(at_(th)) * ry); x0, y0 = me.x, me.y; far_ = P(sink=2, lean=.3, near=(17, -13), far=(13, -18), head=(2, 1), hang=G(-24)); pre = P(sink=2, lean=-.2, near=(-6, -16), far=(8, -18), hang=G(20))
    yield from me.play(Key(pre, 2 if quick else 4, 0, 'both')); a, b = X(0)
    for i in range(3): t = (i + 1) / 3; st['on'] = min(1, t * 1.7); me.p = pre.mix(far_, min(1, t * 1.6)); me.x, me.y = lerp(x0, a, t * t), lerp(y0, b, t * t); f.shake = i > 1; yield
    n = 12 if quick else 26
    for i in range(n):
        th = end * ((i + 1) / n) ** 1.3; me.arc = (lambda q, a=st['th'], b=th: X(lerp(a, b, q)), fy) if i else None; st['th'] = th; ox = me.x; me.x, me.y = X(th); dx = me.x - ox; me.dir = 'down' if abs(dx) < 3 else 'right' if dx > 0 else 'left'; r = body_lace._lace(me, i, i * 9, 1, True); inw = (fx - me.x) * me.f; near_ = (max(-9, min(12, inw * .5)), -11 - 6 * th / end); me.p = P(**{**r, 'near': near_, 'far': (near_[0] + 3, near_[1] - 5)}); f.stunned = 60
        if i % 4 == 0: c.dust(me.x - 4 * me.f, me.y, 5, me.f)
        yield
    me.arc = None; me.dir = 'right' if side > 0 else 'left'; keys.stage(1); x1, y1 = me.x, me.y; tug = P(sink=3, lean=-.34, near=(4, -15), far=(1, -19), head=(-2, 0), feet=((-7, 0), (6, 0)), hang=G(-10)); st['hot'] = 1; f.flash = 1; c.jolt = 3
    for i in range(3): t = EASE['out']((i + 1) / 3); st['tight'] = min(1, (i + 1) / 2); st['hot'] = i < 2; me.p = far_.mix(tug, t); me.x, me.y = lerp(x1, fx - side * want, t), lerp(y1, y0, t); yield
    f.shake = 0; f.flash = 2; st['off'] = 1; scar(c, fx - side * 9, fy + 2, 11, -side, 40); c.metal.spray(fx, fy, H * .6, 180 if side > 0 else 0, 4, 2, 90); g = 1.12 if f.big else 1.3; raw = grown({(x * (f.f if f.f < 0 else 1), y): v for (x, y), v in raw0.items()}, g); n = 10 if quick else 19; t1 = c.t; off = 20 if f.big else 17; to = [0, 0]
    def stands(sc, t):
        k = (t - t1) / n
        if k >= 1: return
        o = off * EASE['out'](min(1, k * 4)) * side; u = max(0, (k - .5) / .5); C, left = cage(raw, t, u ** 1.3, k < .12); cx = fx - o; sc.put(Cell(C, True), cx, fy + 1, shadow=False, z=2)
        if left: e = left[0]; px = wire({}, (e[0], e[1]), (to[0] - cx, to[1] - fy - 1), 's', 1.2 * math.sin(t * 2), (t * .3) % 1); sc.put(Cell(ink(px), True), cx, fy + 1, shadow=False, z=2.1)
    c.each.append(stands); hold = P(sink=1, lean=-.1, near=(12, -12), far=(7, -19), hang=G(-8)); f.stunned = 6
    for i in range(n):
        h = me.hand(); to[:] = [me.x + me.f * h[0], me.y + h[1]]; me.p = tug.mix(hold, EASE['both'](min(1, (i + 1) / n * 1.4))); me.ang = -30
        if i == n - 5: m.know = ([q for q in m.know if q != f.kind] + [f.kind])[-m.level:]; m.now = SHAPES[f.kind]; m.big = 1.0; m.done = ''; m.to(f.kind, 5, 1.0); m.hide = False; ST['since'] = 2; me.busy = 0
        yield
    keys.let('light'); f.way = way0; me.busy = 0
# ---- the shell he rolls in: a ball strung of straight strands from rim to rim, he lies curled in it and is seen
def shell(c, me, m, R, st):
    def ball(sc, t):
        if not st['on']: return
        k = min(1, st['k']); a0 = st['a']; px = {}; body = {}; f = me.f; N = 9; at = lambda i, r=R: (math.cos(i / N * math.tau + a0) * r, math.sin(i / N * math.tau + a0) * r - R); claws = {}
        if k >= 1:
            for x in range(-9, 10):
                for y in range(-9, 10):
                    r = math.hypot(x, y); w = (math.atan2(y, x) - a0 * f) % math.tau
                    if 3 < r < 8 and w > .7: body[x, y - round(R)] = 'u' if r > 6.6 and x + y < -3 else 'k' if x + y > 4 else 'w'
            u, v = math.cos(a0), math.sin(a0); [body.__setitem__((round(u * r - v * z), round(v * r + u * z - R)), 'o' if z > 1 else 'u') for r in (3, 4, 5, 6, 7) for z in (0, 1, 2)]; body[round(u * 6 - v), round(v * 6 + u - R)] = 'W'; body = ink(body)
            for i in (0, 4.5): claws.update(strung('crab', at(i), math.degrees(i / N * math.tau + a0), 15, t, 1, 8))
        for i in range(round(N * k)):
            wire(px, at(i), at(i + 4), 'u' if i % 3 == 1 else 'o'); wire(px, at(i), at(i + 1), 's', -1.6, (t * .2 + i * .3) % 1.5)
        front = {}; [wire(front, at(i), at(i + 4), 's', 0, (t * .25) % 1.2) for i in (0, 3, 6)] if k >= 1 else None
        sc.flat(Cell({(x, y): 'g' for x in range(-15, 16) for y in range(-2, 4) if (x / 13) ** 2 + ((y - .5) / 2.8) ** 2 <= 1}), me.x, me.y); sc.put(Cell({**ink(px), **claws, **body, **ink(front)}, True), me.x, me.y, lift=me.lift, shadow=False, z=3)
    return ball
_cone = shard.cone
def cone(c, me, m, S_=1.0, far=58):                  # the blast: every string in the horn lets go at once, a sheaf of straight lines, then they break and rain
    if shard.WHO != KIND: return _cone(c, me, m, S_, far)
    t0 = c.t; h = me.hand(); f = me.f; m.lag = m.lagv = 0; x, y, up = me.x + f * (h[0] + m.len()), me.y + 1, -h[1]; L = far * S_ ** .5; N = 11; R = random.Random(t0); rim = m.len() * .42; V = [(i / (N - 1) * 2 - 1, R.uniform(.82, 1.08), R.random()) for i in range(N)]
    def d(sc, t):
        k = t - t0; px = {}
        if k > 11: return
        for i, (q, v, r) in enumerate(V):
            a = math.radians(q * 17); e1 = L * v * EASE['out'](min(1, (k + 1.4) / 4)); e0 = 0 if k < 2 else e1 * min(.92, (k - 1) / 9 + .12 * r); p = lambda e: (f * math.cos(a) * e, math.sin(a) * e + (3 * abs(q)) * (k > 5) * (k - 5) * .4 + q * rim * .75); T = 'W' if k < 3 else 's' if k < 6 else 'o' if k < 9 else 'u'
            if k < 6: wire(px, p(e0), p(e1), T); (wire(px, (p(e0)[0], p(e0)[1] + 1), (p(e1 * .8)[0], p(e1 * .8)[1] + 1), 'W' if k < 2 else 's') if k < 3 and i % 2 == 0 else None)
            else: [wire(px, p(lerp(e0, e1, j / 3)), p(lerp(e0, e1, (j + .55) / 3)), T, (1 if (i + j) % 2 else -1) * (k - 5) * .7) for j in range(3) if (i + j + k) % 4]
        for j, e in enumerate((.35, .68)):           # cross strands that hold the sheaf while it is whole
            if k < 5: g = L * e * min(1, (k + 1) / 3); [wire(px, (f * math.cos(math.radians(a * 17)) * g, math.sin(math.radians(a * 17)) * g + a * rim * .75), (f * math.cos(math.radians(b * 17)) * g, math.sin(math.radians(b * 17)) * g + b * rim * .75), 's' if k < 3 else 'o') for a, b in ((-1, -.33), (-.33, .33), (.33, 1))]
        sc.put(Cell(ink(px), True), x, y, lift=up, shadow=False, z=-.5)
    c.each.append(d); m.spray(x + 14 * f, y, up, 0 if f > 0 else 180, 9, 4.5, 50); c.jolt = 6; [scar(c, x + (12 + 15 * i) * f, y + (i % 2) * 4 - 2, 9 + 2 * i, f, 34) for i in range(3)]
# ---- the hooks of shard.py
def shed(s, x, y, up, vx, vy, vu, n=1, z=2):         # drawn tight it loses nothing; torn on a blow
    if vx or vy or vu: metal._shed(s, x, y, up, vx, vy, vu, n, z)
def spray(s, x, y, up, way, n, power=2.4, wide=80): metal._spray(s, x, y, up, way, max(1, round(n * .7)), power, wide)
def tether(W, t): px = {}; [wire(px, a, b, 'W' if (i - t) % 7 < 2 else 's') for i, (a, b) in enumerate(zip(W, W[1:]))]; return ink(px)
def eye_star(px, r, t, blink):                       # what the eye looks at: straight strands from place to place round it, drawn tighter with every count
    if shard.WHO != KIND: return px
    px = {}; at = lambda i: (math.cos(i / 7 * math.tau + t * .06) * r, math.sin(i / 7 * math.tau + t * .06) * r * .46); [wire(px, at(i), at(i + 3), 'W' if blink else 's' if i % 2 else 'o') for i in range(7)]; return ink(px)
SRC = {}
def patch(name, *subs):
    src = SRC.get(name) or inspect.getsource(getattr(shard, name))
    for a, b in subs: assert a in src, (name, a); src = src.replace(a, b)
    SRC[name] = src; exec(src, shard.__dict__); shard.SKILL[name] = getattr(shard, name)
shard.TETHER, shard.EYE_STAR = tether, eye_star
patch('kite', ("[line_.__setitem__((round(p), round(q)), 'W' if i % 7 < 2 else 'k') for i, (p, q) in enumerate(way)]", 'line_.update(TETHER(way, t))'))
patch('tripod', ('sc.flat(Cell(px, True), tx, me.y)', 'sc.flat(Cell(EYE_STAR(px, r, t, blink), True), tx, me.y)'), ("c.lit(tx, me.y, 30, 4, 'W')", 'None'))
def borne(c, f, *a, **k):                            # the blast bears him along ahead of its strings, upright and whole; is it his end he breaks at the top of his flight
    last = f.hits + k.get('dmg', 1) >= f.life_
    if not last or shard.WHO != KIND: shard.bite(c, f, *a, **k); return
    f.life_ += 99; shard.bite(c, f, *a, **{**k, 'stun': 60}); f.vx = f.vy = f.vu = 0; way = 1 if a[0] > 0 else -1; x0 = f.x; room = max(8, min(40, 160 - f.x if way > 0 else f.x - 16)); f.grip = True; f.y += 1
    def fly():
        for i in range(13): t = (i + 1) / 13; f.x = x0 + way * room * EASE['out'](t); f.lift = 15 * math.sin(math.pi * .62 * t); f.flash = 2 if i < 2 or i > 10 else 0; f.stunned = 60; yield
        f.grip = False; c.jolt = 3; splash(c, f.x, f.y, f.high + f.lift, -60, 1.0, 300); f.scrap(way)
    c.go(fly())
shard.BORNE = borne
patch('banger', ("26): bite(c, f, me.f * 5", "26): BORNE(c, f, me.f * 5"))
def sail(m, at, a, S_): return strung('kite', at, a, SHAPES['kite'][0][0] * SL[m.level - 1] * 1.15 * S_, m.c.t, 1, 0, 1)
shard.SAIL = sail
# the sail on its line: the line's near end is his hand; its way is lines behind it, not more sails
patch('kite', ("px = tongue(m.level, (X - 10, y - me.y - up), a, (T[0] * .95 * S_, 0, 0, 0, T[4]), t, 1, 0, 1, 1, 0, True, 'pleat')", 'px = SAIL(m, (X - 10, y - me.y - up), a, S_)'),
    ("for j in (1, 2): u, v = pos(min(78, st['a'] + 13 * j), st['r']); [px.setdefault(q_, 'g' if j == 1 else 'k') for q_ in tongue(m.level, ((u - me.x) * me.f - 10, v - me.y - up), a + 6 * j, (T[0] * .95 * S_, 0, 0, 0, T[4]), t, 1, 0, 1, 1, 0, False, 'pleat') if soft(q_[0], q_[1], t + j) > .4 + .14 * j]", "st['tr'] = [*st.get('tr', []), (X, y - me.y - up)][-4:]; TRAIL(px, st['tr'], 30 * S_, a)"),
    ("sc.put(Cell({(p * me.f, q): v", "low = 8 if y > me.y + 4 else 0; sc.put(Cell({(p * me.f, q - low): v"),
    ("m.hide = True; st = dict(a=78.0, on=1, r=.3)", "m.hide = True; st = dict(a=78.0, on=1, r=.12)"), ("st['r'] = min(1, .3 + i / 5)", "st['r'] = min(1, .12 + i / 6)"))
def trail(px, W, l, a):
    for j, (p, q) in enumerate(zip(W, W[1:])):
        for n in range(4): o = (n / 3 - .5) * l * .7; k = math.radians(a); wire(T := {}, (p[0] + math.cos(k) * l * .5 - math.sin(k) * o, p[1] + math.sin(k) * l * .5 + math.cos(k) * o), (q[0] + math.cos(k) * l * .5 - math.sin(k) * o, q[1] + math.sin(k) * l * .5 + math.cos(k) * o), 's' if j == len(W) - 2 else 'o' if j else 'u'); [px.setdefault(z, v) for z, v in ink(T).items()]
shard.TRAIL = trail
def align(c, me):                                    # he steps onto the line of whom he strikes and back again
    f = shard.first(c); d = max(-14, min(14, f.y - me.y - 1)) if f and me.kind == KIND else 0
    def go():
        for i in range(8): me.y += d * (EASE['both']((i + 1) / 8) - EASE['both'](i / 8)); yield
        for _ in range(12): yield
        for i in range(8): me.y -= d * (EASE['both']((i + 1) / 8) - EASE['both'](i / 8)); yield
    if abs(d) > 2: c.go(go())
shard.ALIGN = align
patch('kite', ("if not heavy: yield from blow(me, m, 16, -38,", "if not heavy: ALIGN(c, me); yield from blow(me, m, 42, -8,"), ("gust(c, me, -30, 20))", "gust(c, me, -30, 20)), n=(9, 4, 4, 7)"))
_home = shard.home; REST = [0]
def home(c, me, m, x=46, y=70, rest=10): yield from _home(c, me, m, x, y, rest + REST[0] * (me.kind == KIND))
shard.home = home
# the caught one is seen whole: far board, he, near board
patch('pigeonhole', ("setattr(f, 'y', me.y - .5)", "setattr(f, 'y', me.y + .5)"))
# ---- his lunges: a frame more for every 8 px, and what is still quick leaves him behind as a smear, his wires last
def slower(ks): return [Key(k.pose, min(k.n + 2, max(k.n, math.ceil(abs(k.go) / 7))), k.go, 'line' if k.how == 'snap' and abs(k.go) > 8 else k.how, k.lift, k.side, k.ang, k.ang2, k.smear) for k in ks]
_play, _clive = shard.Cast.play, shard.Cast.live
def play(s, *ks): yield from _play(s, *(slower(ks) if s.kind == KIND else ks))
def clive(s): return scene.Alien.live(s) if s.kind == KIND else _clive(s)      # his other hand holds no second shape, it stays at the first
shard.Cast.play, shard.Cast.live = play, clive
_blow = shard.blow
def blow(me, m, a0, a1, pre=None, hit=None, n=(6, 3, 3, 6), go=5, on_=None, big=None, key='light', back=-3, shape=None): yield from _blow(me, m, a0, a1, pre, hit, (n[0], max(n[1], min(5, math.ceil((go - back) / 6.5))), *n[2:]) if me.kind == KIND else n, go, on_, big, key, back, shape)
shard.blow = blow
def place(me): p = body_lace.kept(me.p); return me.x + me.f * (p.head[0] + p.lean * 14), me.y - me.lift - me.hover + p.sink + p.head[1]
def streak(me):
    H = []
    def d(sc, t):
        q = place(me); H.append((*q, me.hidden)); del H[:-4]; METER.append((round(q[0], 1), round(q[1], 1), me.hidden))
        arc = getattr(me, 'arc', None)
        if arc:                                      # walking the wire round a mob: his way since the last frame, in front of it and behind it
            at, fy = arc; A, B = {}, {}; N = max(3, round(math.dist(at(0), at(1)) / 3)); Q = [at(j / N) for j in range(N + 1)]
            for up, c, cut in ((-25, 'w', .15), (-22, 'u', .35), (-17, 's', 0), (-12, 'w', .2), (-9, 'o', .1), (-5, 'k', .4)):
                for (a, b), (e, g) in list(zip(Q, Q[1:]))[int(cut * N):-1 if N > 3 else None]: wire(A if b >= fy else B, (a - me.x, b + up - fy), (e - me.x, g + up - fy), c)
            for T, o in ((A, .8), (B, -.8)): sc.put(Cell(ink(T), True), me.x, fy + o, shadow=False, z=o / 2) if T else None
            return
        if me.hidden or len(H) < 2 or getattr(me, 'busy', 0): return
        px = {}
        for j in range(len(H) - 1):
            (x0, y0, h0), (x1, y1, h1) = H[j], H[j + 1]; age = len(H) - 2 - j
            if h0 or h1 or math.hypot(x1 - x0, y1 - y0) < 6.5: continue
            w = 1 if x1 > x0 else -1
            for i, (up, c, cut) in enumerate(((-27, 'k', .3), (-26, 'w', .1), (-25, 'w', 0), (-22, 'u', .2), (-21, 'o', .05), (-20, 'w', .3), (-17, 's', 0), (-14, 'w', .15), (-13, 'k', .1), (-12, 'w', .25), (-9, 'o', 0), (-7, 'k', .2), (-6, 'w', .4))):
                cut += age * (.34 + .1 * (i % 3))
                if cut < 1: wire(px, (lerp(x0, x1, cut) - me.x, lerp(y0, y1, cut) + up - me.y), (x1 - w * 3 - me.x, y1 + up - me.y), c if not age else {'s': 'o', 'o': 'u', 'u': 'w'}.get(c, c))
        if px: sc.put(Cell(ink(px), True), me.x, me.y, shadow=False, z=-.25)
    return d
METER = []
_stage = shard.stage_
def stage_(*a, **k):
    c, me, m, F = _stage(*a, **k)
    if shard.WHO == KIND: m.kept = lambda n, at, ang, q: small(m, n, at, ang, q); ST['since'] = 99; METER.clear(); c.each.append(streak(me))
    return c, me, m, F
def wear(level):
    shard.WHO = KIND; shard.STANCE['right'] = (P(near=(11, -10)), -28); shard.STANCE['down'] = (P(near=(-9, -7)), -205); shard.STANCE['up'] = (P(near=(11, -8)), -68)
    for n in ('oil', 'oiled', 'cast', 'Mote', 'splash', 'scar', 'older', 'learn', 'small', 'shell', 'cone', 'tongue', 'stage_', 'CASE'): setattr(shard, n, globals()[n])
    shard.Metal.draw = draw; shard.Metal.px = px_; shard.Metal.shed = shed; shard.Metal.spray = spray
