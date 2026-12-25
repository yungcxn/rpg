# tellyout.py: the old Screen, b He Comes Out (plans/form-zombie.txt). The set stands before him; he strikes it, and who is in there comes further out with each light: a hand, an arm, to the waist. That is the count
# and the reach, and it stays out. Held: it holds who is near, he pushes the set on. Heavy: it leaps out whole, runs through them and is noise, the glass is dead till then. Heavy held: it pulls them into the glass,
# it goes dark, they are spat out as snow. 1 a pale one with one arm, 2 a longer one with both, 3 no man: the black thing that looks out of the broken set, longer than he is
from telly import *
from gallowsround import smash, Mob, after_, ended
from tellycable import mob, noisy, glass as slivers, _smash
SIZES = {1: dict(U=12, F=12, w=2.7, hand=4.2, head=(4.2, 5.4), body=(4.5, 7.5), waist=16), 2: dict(U=16, F=17, w=3.1, hand=5.2, head=(5, 6.4), body=(5, 9), waist=20), 3: dict(U=27, F=27, w=4.2, hand=8, head=(6.8, 6.6), body=(8, 13), waist=30)}
TONE = {1: 'WWg', 2: 'WWg', 3: 'gkk'}
LAG = {'W': 'g', 'l': 'g', 'g': 'k', 'k': 'k'}
REACH = {1: (25, 33, 42), 2: (30, 42, 54), 3: (38, 56, 74)}      # from the glass, by count
class Look:                                           # how it hangs out of the glass, all from the glass's middle, x ahead, y down. out: shoulder this far out, way: degrees it leans down, a, b the hands
    KEYS = ('out', 'way', 'a', 'b', 'oa', 'ob', 'head', 'jaw')
    def __init__(s, out=0, way=0, a=None, b=None, oa=.6, ob=.6, head=0, jaw=.3): s.out, s.way, s.a, s.b, s.oa, s.ob, s.head, s.jaw = out, way, a, b, oa, ob, head, jaw
    def mix(s, o, k):
        m = lambda p, q: p if q is None and k < 1 and p is None else (q if k >= 1 else tuple(lerp(u, v, k) for u, v in zip(p or (0, 0), q or (0, 0)))) if isinstance(p or q, tuple) or p is None or q is None else lerp(p, q, k)
        return Look(**{n: m(getattr(s, n), getattr(o, n)) for n in Look.KEYS})
def limb(g, p, q, w0, w1, tones):                     # tapered, lit from the upper left
    n = max(1, round(math.dist(p, q) * 2)); d = math.dist(p, q) or 1; ux, uy = (q[0] - p[0]) / d, (q[1] - p[1]) / d; nx, ny = (-uy, ux) if ux >= 0 else (uy, -ux)
    for i in range(n + 1):
        t = i / n; w = lerp(w0, w1, t); k = -w / 2
        while k <= w / 2: g[round(lerp(p[0], q[0], t) + nx * k), round(lerp(p[1], q[1], t) + ny * k)] = tones[0] if k < -w * (.12 if tones[2] == 'g' else .3) else tones[1] if k < w * .3 else tones[2]; k += .5
def fingers(g, b, h, L, o):                           # a hand: a small palm, four long fingers of two bones
    R = SIZES[L]['hand']; lit = TONE[L]; nail = 'k' if L < 3 else 'W'
    for x in range(-2, 3):
        for y in range(-2, 3):
            if math.hypot(x, y) <= (1.5 if L < 3 else 2.2): g[round(b[0] + x), round(b[1] + y)] = lit[0] if x + y < 1 else lit[1]
    for sp in ((-.9, 0, .9) if L == 1 else (-1.05, -.36, .3, .95)):
        k1 = h + sp * (.3 + .6 * o); m = (b[0] + math.cos(k1) * R * .55, b[1] + math.sin(k1) * R * .55); k2 = k1 + (1.5 * (1 - o) - .3) * (1 if sp <= 0 else -1); e = (m[0] + math.cos(k2) * R * .5, m[1] + math.sin(k2) * R * .5)
        for u, w in ((b, m), (m, e)):
            n = max(1, round(math.dist(u, w) * 2)); [g.__setitem__((round(lerp(u[0], w[0], i / n)), round(lerp(u[1], w[1], i / n))), lit[0]) for i in range(n + 1)]
        if L == 3: g[round(e[0]), round(e[1])] = nail
def arm_(g, a, b, L, o, up=True, slide=False):        # upper arm and forearm of fixed lengths; slide: its upper end is still behind the glass
    q = SIZES[L]; U, F = q['U'], q['F']; d = math.dist(a, b)
    if d > U + F - .5: b = tuple(lerp(u, v, (U + F - .5) / d) for u, v in zip(a, b)); d = U + F - .5
    if slide: U = max(1.5, min(U, d * 1.15 + 1 - F))
    if slide and d <= F + 1: el = None
    else: p, r = joint(a, b, U, F, 1), joint(a, b, U, F, -1); el = (p if p[1] < r[1] else r) if up else (p if p[1] > r[1] else r)
    w = q['w']
    if el: limb(g, a, el, w * 1.1, w * .85, TONE[L])
    limb(g, el or a, b, w * .9, w * .6, TONE[L]); o_ = el or a
    if el: [g.__setitem__((round(el[0]) + x, round(el[1]) + y), TONE[L][0]) for x in (-1, 0, 1) for y in (-1, 0, 1) if abs(x) + abs(y) < 2]
    fingers(g, b, math.atan2(b[1] - o_[1], b[0] - o_[0]), L, o); return b
def head_(g, at, L, jaw, t, turn=1.0):                # the face out of the glass: two holes and a mouth that hangs; level 3 has no face, only what looks
    rx, ry = SIZES[L]['head']; x0, y0 = at
    for x in range(-9, 10):
        for y in range(-10, 11):
            chin = max(0, y / ry) * (1.1 if L < 3 else -.2); k = math.hypot(x / (rx - chin), y / (ry + (jaw * 1.6 if y > 0 else 0)))
            if k > 1: continue
            u = x - turn
            if L == 3: c = 'Z' if abs(abs(u - .5) - 2.8) < 1.1 and -1.9 < y < (.6 if jaw < .7 else 1.9) and t % 70 > 3 else 'g' if k > .74 and x + y < -2 else 'Q'
            else: c = 'Q' if (abs(abs(u) - 2) < .8 + .3 * (L > 1) and -2 < y < 1.2) or (abs(u) < 1.2 and 2.4 <= y < 3 + 3 * jaw) else 'Z' if x + y * .4 < 2.9 else 'g'
            g[round(x0 + x), round(y0 + y)] = c
def static(g, t, L, tear=.0):                         # it is a picture still: lines, and lines that slip, only the face is whole (Z, Q); tear 0 to 1: it comes apart
    out = {}
    for (x, y), c in g.items():
        whole = c in 'ZQ'; c = dict(Z='W', Q='k').get(c, c)
        roll = noise2(y // 2, t // 3, 9); off = (roll > .5) * 2 - 1 if roll > .93 or roll < .05 else 0; off *= 1 + (L > 1)
        if tear: off += round((noise2(y, t // 2, 4) - .5) * 26 * tear * tear)
        if tear and noise2(y, t // 3, 5) < tear * .8 or tear and noise2(x // 3, y, t) < tear * .5: continue
        if whole: pass
        elif L < 3:
            if (y - t // 2) % 5 == 0 and c == 'W': c = 'l'
            elif c == 'W' and noise2(x, y, t // 2) > .97: c = 'g'
        elif c == 'k' and (y - t // 2) % 4 == 0 and noise2(x // 2, y, t // 2) > .6: c = 'g' if noise2(x // 2, y, t // 2) < .93 else 'W'
        elif c == 'g' and noise2(x, y, t // 2) > .9: c = 'W'
        out[x + off, y] = c
    return out
class Guest:
    """who is in the set. q: how it hangs out (Look), to(look, n, how); None in it: nothing is out. it trails its own lines when it is fast"""
    def __init__(s, me): s.me, s.c, s.tv, s.L = me, me.c, me.tv, me.level; s.q = Look(); s.job = None; s.past = []; s.sway = 1.0; s.c.each.append(s.draw); s.hold = []; me.guest = s
    def to(s, look, n, how='both'): s.job = (s.q, look, n, 0, how)
    def at(s): g = s.tv.glass(); return g[0], g[1] * D - g[2]
    def base(s): return s.me.y + 3 - s.at()[1]       # how far under the glass's middle the ground is
    def world(s, p): x, y = s.at(); return x + s.me.f * p[0], y + p[1]
    def shoulder(s): a = math.radians(s.q.way); return math.cos(a) * s.q.out, math.sin(a) * s.q.out
    def shape(s, t):
        L, q = s.L, s.q; Q = SIZES[L]; g = {}; sx, sy = s.shoulder(); b = math.sin(t * .11) * s.sway * (.4 + .1 * L); sy += b
        if q.b: arm_(g, (sx + 1.5, sy - 1), q.b, L, q.ob, slide=q.out < 5); g = ink(g)
        if q.out > 2:                                 # the trunk: narrow in the glass, wide at the shoulders, ribs in it
            h = {}; w0, w1 = Q['body']; W = curve([(0, 0), (sx * .5, sy * .5 - q.out * .1), (sx, sy)]); n = len(W)
            for i, (x, y) in enumerate(W):
                k = i / n; w = lerp(w0, w1, k) * (1 if k < .85 else 1 - (k - .85) * 1.6); a, z = W[max(0, i - 2)], W[min(n - 1, i + 2)]; d = math.dist(a, z) or 1; nx, ny = -(z[1] - a[1]) / d, (z[0] - a[0]) / d; e = -w / 2
                while e <= w / 2:
                    v = TONE[L][0] if e < -w * (.1 if L < 3 else .36) else TONE[L][1] if e < w * .28 else TONE[L][2]
                    if L < 3 and i // 2 % 3 == 0 and -w * .2 < e < w * .4 and i > 5: v = 'k' if e > 0 else 'g'
                    if L == 3 and i // 2 % 5 == 0 and -w * .35 < e < w * .1: v = 'g'
                    h[round(x + nx * e), round(y + ny * e)] = v; e += .5
            g.update(ink(h))
        if q.a: h = {}; arm_(h, (sx - .5, sy + 1.5), q.a, L, q.oa, slide=q.out < 5); g.update(ink(h))
        if q.out > 5: h = {}; e = Q['head'][1]; head_(h, (sx + e * (1, 1, 1.15)[L - 1], sy - e * (.95, .85, .8)[L - 1] + q.head), L, q.jaw + .15 * math.sin(t * .17), t); g.update(ink(h))
        return g
    def draw(s, sc, t):
        if s.job: a, b, n, i, how = s.job; i += 1; s.q = a.mix(b, EASE[how](i / n)); s.job = (a, b, n, i, how) if i < n else None
        q = s.q
        if not q.a and not q.b and q.out < 1: s.past = []; return
        x, y = s.at(); f = s.me.f; g = static(s.shape(t), t, s.L); low = s.base(); g = {(a * f, b): v for (a, b), v in g.items() if a >= -SCREEN[s.L] and b <= low + 1}
        put = lambda px, z: sc.put(Cell({(a, math.floor(b - low + .5)): v for (a, b), v in px.items()}, True), round(x), round(y + low), shadow=False, z=z)
        trail(sc, s.past, t, 2); hand = max((h for h in (q.a, q.b) if h), key=lambda h: h[0], default=(q.out, 0)); s.past.append((t, {(a + round(x), b + round(y)): v for (a, b), v in g.items()}, hand)); del s.past[:-6]
        if q.out > 8 or q.a and q.a[1] > low - 6: r = max(q.out, (q.a or (0, 0))[0]); sc.flat(Cell({(a * f, b): 'g' for a in range(2, round(r) + 5) for b in range(-2, 3) if ((a - r * .5) / (r * .5 + 4)) ** 2 + (b / 2.4) ** 2 <= 1}), round(x), round(y + low))
        put(g, 2.2)
SCREEN = {1: 4, 2: 7, 3: 9}
def trail(sc, past, t, z):                            # the lines it was stay a moment where it went
    P = {}
    for (t0, g, h), (_, g1, h1) in zip(past, past[1:]):
        age = t - t0
        if math.dist(h, h1) < 4 or age > 5: continue
        for (x, y), v in g.items():
            if y % 3 == 0 and noise2(x // 4, y, t0) > .12 * age + .1: P[x, y] = 'W' if v == 'W' and age < 3 else 'g' if v != 'k' else 'k'
    if P: x0, y0 = next(iter(P)); m = max(y for _, y in P); sc.put(Cell({(x - x0, y - m): v for (x, y), v in P.items()}, True), x0, m, shadow=False, z=z)
def rest_(me, n):                                     # how it hangs there between the blows: the count
    g = me.guest; B = g.base(); L = me.level
    if n <= 0: return Look()
    if n == 1: return Look(0, a=((6, 3), (8, 6), (13, 9))[L - 1], oa=.35)
    if n == 2: return Look(0, a=((17, B - 2), (22, B - 2), (33, B - 2))[L - 1], b=None if L == 1 else ((0, 0), (9, 6), (14, 9))[L - 1], oa=.7, ob=.3)
    return Look((13, 18, 25)[L - 1], (-4, 16, 6)[L - 1], a=((20, B - 2), (27, B - 2), (43, B - 2))[L - 1], b=None if L == 1 else ((0, 0), (14, B - 3), (25, B - 4))[L - 1], oa=.8, ob=.7, head=0, jaw=.5)
def wind_(me, n):                                     # drawn back before it strikes
    B = me.guest.base(); L = me.level; k = (1, 1.35, 1.9)[L - 1]
    return (Look(0, a=(2 * k, 1), oa=.2), Look(0, a=(7 * k, -15 * k), b=None if L == 1 else (3 * k, 2), oa=1), Look((8, 11, 15)[L - 1], (-34, -36, -44)[L - 1], a=(6 * k, -20 * k), b=None if L == 1 else (13 * k, -17 * k), oa=1, ob=1, head=-1, jaw=1))[n - 1]
def blow_(me, n):
    B = me.guest.base(); L = me.level; r = REACH[L][n - 1]; o = (6, 9, 12)[L - 1]
    return (Look(0, a=(r - 5, B - 9), oa=1), Look(o if r > SIZES[L]['U'] + SIZES[L]['F'] else 2, 10, a=(r - 4, B - 3), b=None if L == 1 else (r * .4, B - 7), oa=1, ob=.8, jaw=.6), Look(SIZES[L]['waist'], (4, 6, -4)[L - 1], a=(r - 5, B - 3), b=None if L == 1 else (r - 11, B - 6), oa=1, ob=1, head=2, jaw=1))[n - 1]
def slap(me, hard=1.0):                               # what he does: he strikes the set. 1 on its lid, 2 with the fist on its side, 3 with all his weight
    L, tv = me.level, me.tv; me.calm = False
    back = (P(near=(5, -16), far=(3, -5), lean=-.16, sink=1), P(near=(-2, -13), far=(4, -7), lean=-.24, sink=2, feet=((-4, 0), (4, 0))), P(near=(1, -11), far=(1, -8), lean=-.34, sink=2.4, head=(-1, 0), feet=((-6, 0), (4, 0))))[L - 1]
    on = (P(near=(9, -9), far=(4, -4), lean=.26, sink=2.6, head=(0, 1)), P(near=(11, -10), far=(6, -5), lean=.36, sink=2.8, head=(1, 1), feet=((-5, 0), (5, 0))), P(near=(9, -10), far=(8, -7), lean=.58, sink=3.6, head=(1, 2), tilt=8, feet=((-8, 0), (5, 0))))[L - 1]
    yield from me.play(Key(back, 6 + L // 3, 0, 'both')); yield from me.play(Key(on, 2, 0, 'into')); knock(tv, (5, 7, 8)[L - 1] * hard); tv.flash = 1; me.c.jolt = max(me.c.jolt, L); p = tv.pt(tv.h * .5, 0, 0); me.c.burst(('uwk', 'uwn', 'kwn')[L - 1], p[0] - 3 * me.f, p[1] * D, max(2, p[2] - 3), 3 + L, 1.1, lift=1, shape='chip', rest=14, glow=False)
def knock(tv, deg):                                   # it rocks on its foot and comes back
    def g():
        for k in (1, .8, -.35, .3, -.1, 0): tv.a, tv.n = solid.stand(24 * tv.me.f); tv.a, tv.n = (solid.spin(e, (0, 1, 0), deg * k * tv.me.f) for e in (tv.a, tv.n)); yield
    tv.c.go(g())
def scrape(c, x, y, L, l, f):                         # what its fingers do to the ground: torn sods, bent and broken off, and the grass comes back
    seed = random.randrange(60); n = 3 if L == 1 else 4; g = {}
    for b in range(n):
        l_ = l * (.5 + .5 * noise2(b, 3, seed)); a0 = 5 * noise2(b, 7, seed)
        for a in range(round(l_)):
            k = a / l_; v = round((b - (n - 1) / 2) * (2 + k * 1.2) + 1.6 * (soft(a, b * 9, seed) - .5) * 2)
            if soft(a * 1.3, b * 7 + 40, seed + 2) > .62 - .3 * k: continue
            g[round(-a - a0) * f, v] = 'w' if k < .45 else 'u'
            if noise2(a, b, seed + 4) > .5: g[round(-a - a0) * f, v + 1] = 'g'
            if noise2(a, b, seed + 5) > .86: g[round(-a - a0) * f, v - 1] = 'u'
    fx(c, 40, lambda k, sc: sc.flat(Cell({q: v for q, v in g.items() if noise2(*q, seed + 1) > (k - 22) / 16}), x, y))
def strike(me, n, look, k=2, again=0):                # the hand goes there in k frames; all on its way is struck once
    c, G, L = me.c, me.guest, me.level; f = me.f; G.to(look, k, 'snap'); done = []; r = look.a[0]
    for i in range(k + 3):
        x0 = G.at()[0]; x1 = G.world(G.q.a or (0, 0))[0]
        for q in list(c.foes):
            if q.hidden or q in done or not (x0 - x1) * f - q.w * .6 - SIZES[L]['hand'] < 0 or not -6 < (q.x - x0) * f < (x1 - x0) * f + q.w * (.55, .55, 1.1)[n - 1] + SIZES[L]['hand'] or abs(q.y - me.y) > 11: continue
            done.append(q); q.hits += n - 1; q.hit((1.2, 1.9, 2.6)[n - 1] * f, (q.y - me.y) * .05, up=(.8, 1.6, 2.4)[n - 1], spin=(0, 8, 18)[n - 1] * f, stun=20 + 5 * n, size=.7 + .3 * n); noisy(q, 14 + 5 * n); slivers(c, q.x, q.y, q.high, n); c.stop = 1 + (n > 2); c.jolt = max(c.jolt, n + 1)
            if q.hits >= (99 if q.big else 3): c.go(after(9, _smash(q, f)))
        yield
    x, _ = G.world(look.a); scrape(c, x + 4 * f, me.y + 2, L, 7 + 4 * n + 2 * L, f); n > 1 and c.thud(x, me.y + 2, .35 + .15 * n + .1 * L); return done
def light(me):
    c, G, tv, L = me.c, me.guest, me.tv, me.level; keys.tap('light'); me.count = n = min(3, me.count + 1)
    if n == 1: tv.m = 'near' if L < 3 else 'who'
    g = slap(me); next(g); G.to(wind_(me, n), 6 + L // 3, 'both'); yield from g; tv.m = 'white'; yield; tv.m = 'snow'; yield from strike(me, n, blow_(me, n), 2)
    yield from wait(2 + n); G.to(rest_(me, n), 9 + L, 'both'); yield from me.play(Key(BEHIND[L], 9 + L, 0, 'both')); me.p = BEHIND[L]; me.calm = True; yield from wait(2)
def go_in(me, n=10): me.guest.to(Look(0, a=(1, 0), oa=.1), n, 'both'); yield from wait(n); me.guest.q = Look(); me.count = 0; me.tv.m = 'who'
def push(me, dx, n):                                  # he leans on it, it goes on a little at a time and tears the grass
    tv = me.tv; L = me.level; w = 0
    for i in range(n):
        a = dx / n * (1 + math.sin(i / n * math.tau * round(n / 13) - 1.6)); me.x += a; tv.p[0] += a; w += abs(a); q = i / 13 * math.tau
        me.p = P(near=(9, -9), far=(8, -7), lean=.42 if dx > 0 else -.3, sink=2.6 + .5 * math.sin(q), head=(1, 1), feet=((-5 + 3 * math.sin(q), min(0, -1.4 * math.cos(q))), (3 - 3 * math.sin(q), min(0, 1.4 * math.cos(q)))))
        if w > 1: rut(me.c, tv.p[0] - me.f * tv.w * .4, me.y + 1, w, L); w = 0; i % 3 == 0 and me.c.burst('uwg', tv.p[0] + me.f * tv.w * .3, me.y + random.uniform(0, 4), 0, 2, .9, lift=1, shape='chip', rest=8, glow=False)
        yield
def held(me, foes, dx, n=52):                         # each hand closes on one and holds it off the ground; every bite of the noise costs it, he leans on the set and pushes
    c, G, L = me.c, me.guest, me.level; f = me.f; B = G.base(); keys.press('light'); keys.stick(1 if dx > 0 else -1); G.sway = 0; me.calm = False
    spots = (((25, B - 13),), ((34, B - 15), (22, B - 11)), ((49, B - 24), (30, B - 17)))[L - 1]; got = foes[:len(spots)]
    look = lambda j, oa=.45: Look((9, 13, 19)[L - 1], (-6, -4, -16)[L - 1], a=(spots[0][0] + 1.4 * math.sin(j * 1.7), spots[0][1] + math.cos(j * 2.1)), b=None if L == 1 else (spots[1][0] + 1.4 * math.sin(j * 1.9 + 1), spots[1][1] + math.cos(j * 1.6)), oa=oa, ob=oa, head=0, jaw=.8)
    p0 = [(q.x, q.y) for q in got]; G.to(Look(9, 4, a=((got[0].x - G.at()[0]) * f, got[0].y - 7 - G.at()[1]), b=None if L == 1 else ((got[-1].x - G.at()[0]) * f, got[-1].y - 7 - G.at()[1]), oa=1, ob=1, jaw=1), 3, 'snap'); yield from me.play(Key(P(near=(9, -9), far=(8, -7), lean=.4, sink=2.6, head=(1, 1)), 3)); c.jolt = 3
    for q in got: q.hit(0, stun=99, size=.8, scrap=False); q.held_ = True; q.grip = G; q.vx = q.vy = q.vu = 0
    G.to(look(0), 7, 'both'); g = push(me, dx, n)
    for i in range(n):
        next(g, None); t = min(1, (i + 1) / 7)
        if i >= 7: G.q = look(i)
        for q, h, a in zip(got, (G.q.a, G.q.b), p0):
            x, y = G.world(h); q.x = lerp(a[0], x + 1.5 * f, t); q.y = lerp(a[1], me.y + 1, t); q.lift = max(0, q.y - y - q.high * 1.15) * t; q.stunned = 30; q.turn = 7 * math.sin(i * .9) * t
        if i % 11 == 10: [setattr(q, 'flash', 2) or noisy(q, 13) or setattr(q, 'hits', q.hits + 1) or c.burst('Wlgk', q.x, q.y + 1, q.high + q.lift, 5, 1.6, lift=.8, life=16, shape='dot', glow=False) for q in got]; c.jolt = max(c.jolt, 1); me.tv.flash = 1
        yield
    keys.let('light'); keys.stick(); fin = [q for q in got]
    if L == 1: G.to(Look(6, 10, a=(29, B - 3), oa=1, jaw=1), 3, 'into')                 # down into the ground with it; two are struck together; the black one does both
    else: x_, y_ = lerp(spots[0][0], spots[1][0], .5), spots[0][1]; G.to(Look(G.q.out, G.q.way, a=(spots[0][0] + 9, y_ - 5), b=(spots[1][0] - 7, spots[1][1] - 5), jaw=1), 5, 'both'); yield from carry_(G, got, 5); G.to(Look(G.q.out, G.q.way, a=(x_ + 5, y_ + 2), b=(x_ - 4, y_ + 2), jaw=1), 2, 'into')
    yield from carry_(G, got, 3 if L == 1 else 2); c.stop = 3; c.jolt = 5 + L
    for q in fin: q.grip = None; q.held_ = False; slivers(c, q.x, q.y, q.high + q.lift, 3)
    if L == 3: G.to(Look(22, 4, a=(44, B - 3), b=(36, B - 3), oa=1, ob=1, jaw=1), 3, 'into'); yield from carry_(G, got, 3); c.thud(got[0].x, me.y + 2, 1.5); scrape(c, got[0].x + 8 * f, me.y + 2, 3, 26, f); c.jolt = 9
    [smash(q, f, 1.8, 8) for q in fin]; c.thud(fin[0].x, me.y + 1, .8) if L < 3 else None; yield from wait(5); G.sway = 1; G.to(rest_(me, 3), 10, 'both'); yield from me.play(Key(BEHIND[L], 9, 0, 'both')); me.p = BEHIND[L]; me.calm = True
def carry_(G, got, n):
    for _ in range(n):
        for q, h in zip(got, (G.q.a, G.q.b)): x, y = G.world(h); q.x = x + 1.5 * G.me.f; q.lift = max(0, q.y - y - q.high * 1.15); q.stunned = 20
        yield
def runner(L, q, t, reach_=1.0):                      # the whole of it, running, px round where it is on the ground, x ahead
    g = {}; T = TONE[L]; Q = SIZES[L]; s1, c1 = math.sin(q), math.cos(q)
    if L < 3:
        k = (1, 1.24)[L - 1]; hip = (-3 * k, -10 * k + abs(s1) * 1.4); sh = (hip[0] + 7 * k, hip[1] - 8.5 * k); hd = (sh[0] + 4.4 * k, sh[1] - 4 * k)
        def leg(a, dark):
            fx_, up = 8.5 * k * math.cos(a), max(0, math.sin(a)) * 5.5 * k; ft = (hip[0] + 1 + fx_, -1 - up); a_, b_ = joint(hip, ft, 5.8 * k, 5.8 * k, 1), joint(hip, ft, 5.8 * k, 5.8 * k, -1); kn = a_ if a_[0] > b_[0] else b_; h = {}; limb(h, hip, kn, 3 * k, 2.4 * k, T); limb(h, kn, ft, 2.2 * k, 1.6 * k, T); limb(h, ft, (ft[0] + 2.5, ft[1] + .5), 1.4, 1, T); g.update(ink({p: LAG[v] for p, v in h.items()} if dark else h))
        leg(q + math.pi, True); h = {}; arm_(h, (sh[0] + 1, sh[1] + 1), (sh[0] + 13 * k + 2 * s1, sh[1] + 2 - 3 * c1), L, 1); g.update(ink({p: LAG[v] for p, v in h.items()})); leg(q, False)
        h = {}; limb(h, hip, sh, 4 * k, 7 * k, T); [h.__setitem__(p, 'k') for i in (1, 2) for p in [(round(lerp(hip[0], sh[0], i / 3 + .1) + e), round(lerp(hip[1], sh[1], i / 3 + .1) + e * .5)) for e in (0, 1, 2)]]
        g.update(ink(h)); h = {}; arm_(h, (sh[0] - 1, sh[1] + 1.5), (sh[0] + 15 * k - 2 * s1, sh[1] + 5 + 3 * c1), L, 1); g.update(ink(h)); h = {}; head_(h, hd, L, .9, t, 1.6); g.update(ink(h)); return g
    hip = (-17, -17 + 2 * s1); sh = (9, -20 - 2.5 * c1)      # on all fours, longer than he is, its elbows over its back
    def limb4(a, at, lead, dark, U, F):
        ft = (at[0] + lead + 13 * math.cos(a), -1.5 - max(0, math.sin(a)) * 10); a_, b_ = joint(at, ft, U, F, 1), joint(at, ft, U, F, -1); el = min((a_, b_), key=lambda p: p[1]) if lead > 0 else min((a_, b_), key=lambda p: p[0]); h = {}; limb(h, at, el, 4.4, 3.4, T); limb(h, el, ft, 3.4, 2.2, T); fingers(h, ft, .25 if lead > 0 else .1, 3, .8); g.update(h)
    limb4(q + 2.6, hip, -2, 1, 13, 14); limb4(q + .7, sh, 9, 1, 16, 17); W = curve([hip, (-5, -25 + 2 * c1), sh])
    for i, (x, y) in enumerate(W): w = lerp(7, 12, i / len(W)); [g.__setitem__((round(x), round(y + e / 2)), 'g' if e < -w * .6 or i // 3 % 4 == 0 and e < 2 else 'k') for e in range(-round(w), round(w) + 1)]
    limb4(q + 2, hip, -2, 0, 13, 14); head_(g, (sh[0] + 9, sh[1] - 1 + s1), 3, 1, 5, 1.8); limb4(q, sh, 9, 0, 16, 17); return g
def leap(me, far, back=False):                        # heavy: he throws himself on the set, it climbs out, runs through all of them and comes apart
    c, G, tv, L = me.c, me.guest, me.tv, me.level; f = me.f; keys.tap('heavy'); B = G.base()
    G.to(Look((6, 8, 12)[L - 1], -20, a=((10, 4), (13, 7), (18, 10))[L - 1], b=None if L == 1 else ((0, 0), (12, -6), (16, -9))[L - 1], oa=.3, ob=.3, head=-1, jaw=1), 8, 'both'); yield from slap(me, 1.6); tv.m = 'white'; tv.flash = 2; c.jolt = 4 + L; x0 = G.at()[0]; x = x0; c.stop = 2; G.q = Look(); G.job = None; done = []; past = []; pos = dict(x=0.0, q=2.6, f=f, on=True, tear=0.0, k=0, grow=.55); v0 = (4.8, 5.6, 5.6)[L - 1]
    slivers(c, x0, me.y + 2, B, 2 + L)
    def draw(sc, t):
        if not pos['on']: return
        g = runner(L, pos['q'], t); s_ = pos['grow']
        if s_ < 1: g = {(round(a * s_), round(b * s_ - (1 - s_) * B * .9)): v for (a, b), v in g.items()}
        g = static(g, t, L, pos['tear']); g = {(a * pos['f'], b): v for (a, b), v in (ink(g) if L == 3 and pos['tear'] < .5 else g).items() if b <= 1}; X, Y = round(x0 + pos['x'] * f), round(me.y + 3); r = (9, 12, 24)[L - 1] * s_
        pos['tear'] < .4 and sc.flat(Cell({(a, b): 'g' for a in range(-26, 27) for b in range(-2, 4) if (a / r) ** 2 + ((b - .5) / 2.6) ** 2 <= 1}), X, Y)
        trail(sc, past, t, 1); past.append((t, {(a + X, b + Y): v for (a, b), v in g.items()}, (X, 0))); del past[:-6]; sc.put(Cell(g, True), X, Y, shadow=False, z=2.5)
    c.each.append(draw); me.guest.sway = 0
    def meet(way):
        for q in list(c.foes):
            if q.hidden or q in done or abs(q.x - (x0 + pos['x'] * f)) > q.w * .6 + (9, 11, 20)[L - 1] or abs(q.y - me.y) > 12 + L: continue
            done.append(q); q.hits += 2; q.hit(2.2 * way, (q.y - me.y) * .12, up=2.6, spin=16 * way, stun=34, size=1.5); noisy(q, 34); slivers(c, q.x, q.y, q.high, 4); c.stop = 2; c.jolt = max(c.jolt, 4 + L); q.hits >= (99 if q.big else 3) and c.go(after(10, _smash(q, way)))
    def run(d, way):
        while d > 0:
            v = v0 * (.8 + .3 * abs(math.sin(pos['q']))); pos['x'] += v * way * f; d -= v; pos['q'] += (.95, .85, .62)[L - 1]; pos['grow'] = min(1, pos['grow'] + .16); pos['k'] += 1; meet(way)
            X = x0 + pos['x'] * f
            if pos['k'] % (4 if L < 3 else 5) == 0: c.burst('uwg' if L < 3 else 'gwn', X, me.y + 3 + random.uniform(-3, 2), 0, 2 + L, 1.2, 180 if way > 0 else 0, 70, lift=1.3, shape='chip', rest=16, glow=False); L == 3 and (paw(c, X + 20 * way, me.y + 4, way), setattr(c, 'jolt', max(c.jolt, 3)))
            yield
    g = run(far, f); i = 0
    for _ in g:
        i += 1; tv.m = 'white' if i < 3 else 'line' if i < 6 else 'dark'; tv.lit = 0; yield
    if back:                                          # 2: it turns in its own noise and comes home through them
        for i in range(3): pos['tear'] = .3 * (i + 1); yield
        pos['f'] = -f; done.clear()
        for i in range(3): pos['tear'] = .6 - .3 * i; yield
        pos['tear'] = 0; yield from run(far - 6, -f); pos['on'] = False; tv.flash = 2; knock(tv, -7); c.jolt = 5; slivers(c, x0, me.y + 2, B, 3); tv.m = 'white'; yield from wait(2); tv.m = 'line'; yield from wait(3); tv.m = 'dark'
    else:
        n = (12, 0, 15)[L - 1]; X = x0 + pos['x'] * f
        if L == 3:
            for q in list(c.foes):
                if not q.hidden and math.hypot(q.x - X, (q.y - me.y) * 1.6) < 44: q.hits += 9; q.hit(3 * (1 if q.x > X else -1), (q.y - me.y) * .1, up=2.8, spin=14, stun=30, size=1.4); noisy(q, 30); c.go(after(9, _smash(q, f)))
            c.jolt = 9; c.stop = 2; burst_(c, X, me.y + 2, 1.5)
        for i in range(n): pos['tear'] = .25 + .75 * (i + 1) / n; pos['x'] += 2.4 * (1 - i / n) * f; i % 2 == 0 and c.bit(x0 + pos['x'] * f + random.uniform(-9, 9), me.y + 2, random.uniform(4, 22), f * .8, 0, .3, .05, 18, 'Wlgk', shape='dot', glow=False); yield
        pos['on'] = False
    c.each.remove(draw); me.count = 0; yield from me.play(Key(BEHIND[L], 9, 0, 'both')); me.p = BEHIND[L]; me.calm = True; yield from wait(5); tv.m = 'line'; yield from wait(3); tv.m = 'snow'; tv.lit = 1; me.guest.sway = 1; yield from wait(5); tv.m = 'who'
def paw(c, x, y, f):                                  # where it set its hand the grass is burnt black: a palm, five long marks
    g = {(a, b): 'k' for a in range(-3, 4) for b in range(-2, 3) if math.hypot(a, b * 1.5) < 3.4}
    for i, an in enumerate((-50, -22, 4, 30, 70)):
        for r in range(4, 9 + (i in (1, 2)) * 2): g[round(math.cos(math.radians(an)) * r) * (1 if f > 0 else -1), round(math.sin(math.radians(an)) * r * .6)] = 'k' if r % 4 else 'w'
    fx(c, 52, lambda k, sc: sc.flat(Cell({q: v for q, v in g.items() if soft(*q, 3) > (k - 34) / 18}), x, y)); c.thud(x, y, .5)
def burst_(c, x, y, size):                            # it goes out as a picture does: all its lines at once to both sides, long, and thin out
    seed = random.randrange(60); n = 16
    def d(k, sc):
        q = k / n; px = {}
        for v in range(round(30 * size)):
            if v % 2 and k > 2 or noise2(v, seed, k // 3) < q * 1.1: continue
            l = (8 + 40 * noise2(v // 2, seed)) * size * EASE['out'](min(1, q * 1.6)); gap = l * max(0, q - .25) * 1.2
            for u in range(-round(l), round(l) + 1):
                if abs(u) >= gap: px[u + round(5 * (noise2(v, k // 2, seed) - .5)), -v] = 'W' if noise2(u // 5, v, seed + k // 2) > .62 else 'g' if noise2(u // 4, v, seed) > .4 else 'k'
        sc.put(Cell(px, True), x, y, shadow=False, z=3)
    fx(c, n, d)
def swallow(me, q, slot=0):                           # it is drawn into the glass, line by line, the lines nearest to it first; then it is small and grey in there
    c, G, tv, L = me.c, me.guest, me.tv, me.level; f = me.f; px = q.cell().px; X, Y, l = q.x, q.y, q.lift; q.hidden = True; q.gone_ = True; gx, gy = G.at(); n = 13; H = GLASS[L][2]
    def d(k, sc):
        out = {}
        for (x, y), v in px.items():
            wait_ = abs((Y - l + y) - gy) / 40 + max(0, (X + x - gx) * f) / 120; e = max(0, min(1, (k + 1) / n * 1.7 - wait_)); e = e ** 1.6; u, w = lerp(X + x, gx + x * .16, e), lerp(Y - l + y, gy + (y + 8) * .3 * H / 14, e); long = 1 + round(9 * math.sin(e * math.pi))
            if e >= 1: continue
            for i in range(long): out[round(u - gx) + i * f, round(w - gy)] = v if e < .25 else 'W' if v in 'Wsyo' else 'g' if v != 'k' else 'k'
        sc.put(Cell({(x, y - 20): v for (x, y), v in out.items()}, True), gx, gy + 20, shadow=False, z=2.4)
    fx(c, n, d)
def inmate(me, foes):                                 # who was taken, seen in the glass, small, beating on it
    tv, L = me.tv, me.level; _, _, H, W = GLASS[L]; k = {1: .42, 2: .55, 3: .72}[L]; gu, gv = GLASS[L][:2]; cells = [{p: v for p, v in Foe.cell(q).px.items()} for q in foes[-1:]]
    def d(s, see):
        out = {}; b = [round(e) for e in see(s.pt(gu, gv, s.d / 2 + .3))]
        for u in range(-round(W * .4), round(W * .4) + 1):
            for v in range(-round(H * .42), round(H * .42) + 1): z = noise2(u, v, s.t // 2); out[b[0] + u, b[1] + v - round(u * .1)] = 'g' if z > .84 and (v + s.t // 2) % 3 else 'k'
        for i, px in enumerate(cells):
            sx = round(2.5 * math.sin(s.t * (.9 + .2 * i) + i)) + (i - (len(cells) - 1) / 2) * 6; sy = round(1.4 * math.cos(s.t * 1.3 + i))
            for (x, y), v in px.items():
                p = b[0] + round(x * k + sx), b[1] + round((y + 9) * k + sy + H * .12)
                if p in out: out[p] = 'k' if v == 'k' or (y + s.t) % 7 == 0 else 'l' if v in 'osruwi' else 'W'
        return out
    return d
def eat(me, foes, stages, far=74):                    # heavy held: a stage, a foe; then the glass is dark and the set jumps; then they come back as snow, as fast as a stone out of a sling
    c, G, tv, L = me.c, me.guest, me.tv, me.level; f = me.f; B = G.base(); keys.press('heavy', stages); me.calm = False; taken = []; seen = None; lean = P(near=(9, -9), far=(8, -7), lean=.4, sink=2.8, head=(1, 1), feet=((-6, 0), (4, 0)))
    tv.m = 'near' if L < 3 else 'snow'; G.to(Look(0, a=(3, 1), b=None if L == 1 else (2, -2), oa=.2, ob=.2), 7, 'both'); yield from me.play(Key(lean, 7, 0, 'both')); tv.m = 'snow'; G.sway = 0
    for i in range(stages):
        q = foes[i]; gx, gy = G.at(); h = ((q.x - gx) * f, q.y - q.high * .8 - gy); two = L > 1; G.to(Look((3, 6, 10)[L - 1], 0, a=(h[0], h[1] - 2), b=(h[0] - 4, h[1] + 3) if two else None, oa=1, ob=1, jaw=1), 3, 'snap'); yield from wait(3); q.hit(0, stun=60, size=.8); q.held_ = True; q.vx = q.vy = q.vu = 0; noisy(q, 40); c.stop = 1; c.jolt = 3; x0, y0 = q.x, q.y; r0 = h[0]; near_ = 13 + 3 * L
        for j in range(8): e = EASE['into']((j + 1) / 8); r = lerp(r0, near_, e); q.x = gx + r * f; q.y = lerp(y0, me.y + 2, e); q.lift = lerp(0, max(0, B - 11), e); G.job = None; G.q = Look(lerp((3, 6, 10)[L - 1], 0, e), 0, a=(r, lerp(h[1] - 2, -1, e)), b=(r - 3, lerp(h[1] + 3, 3, e)) if two else None, oa=.4, ob=.4, jaw=1); q.stunned = 30; j % 2 == 0 and q.lift < 2 and c.burst('uwg', q.x, q.y + random.uniform(-3, 3), 0, 2, .9, lift=1, shape='chip', rest=12, glow=False); yield
        swallow(me, q); q in c.foes and c.foes.remove(q); G.to(Look(0, a=(1, 0), b=(1, 0) if two else None, oa=.1, ob=.1), 3, 'both'); yield from wait(3); G.q = Look(); G.job = None; yield from wait(6); tv.flash = 1; knock(tv, -5); taken.append(q); seen and tv.extra.remove(seen); seen = inmate(me, taken); tv.extra.append(seen); keys.stage(i + 1); G.q = Look(); G.job = None; c.jolt = 2; yield from wait(7)
    yield from wait(4); tv.extra.remove(seen); tv.m = 'line'; yield from wait(2); tv.m = 'dark'; tv.lit = 0; keys.say('the glass goes dark'); yield from wait(7)
    for i in range(1 + L):                            # something is done to them in there
        knock(tv, (6, -7, 8, -9)[i]); tv.shake = 1; c.jolt = 2 + L; c.thud(tv.p[0], me.y + 1, .3 + .1 * L); p = tv.plug(); c.burst('spark', p[0], p[1] * D, p[2], 4 + 2 * L, 1.7, lift=1.2, life=12); me.jolt = 1.5; me.jway = -f; yield from wait(3); tv.shake = 0; yield from wait(6 - (i > 1) * 2)
    keys.let('heavy'); keys.say('and gives them back, as snow'); tv.m = 'white'; tv.flash = 3; c.stop = 2; yield from me.play(Key(P(near=(4, -12), far=(3, -9), lean=-.3, sink=2.6, head=(-1, 0), feet=((-7, 0), (4, 0))), 3, -1, 'out')); knock(tv, -10); gx, gy = G.at(); slivers(c, gx, me.y + 2, B, 3 + L); c.jolt = 6 + L
    for i, q in enumerate(taken): c.go(after(4 * i, spat(me, q, gx, i, far)))
    yield from wait(4); tv.m = 'line'; yield from wait(3); tv.m = 'dark'; yield from me.play(Key(BEHIND[L], 11, -me_off(me), 'both')); me.p = BEHIND[L]; me.calm = True; me.count = 0; yield from wait(14); tv.m = 'snow'; tv.lit = 1; G.sway = 1; yield from wait(6); tv.m = 'who'
def me_off(me): return -1
def spat(me, q, gx, i, far):
    c, f = me.c, me.f; q.hidden = False; q.x, q.y = gx + 4 * f, me.y + 2; q.lift = max(3, me.guest.base() - 9); q.held_ = False; q.hits = 0; q.stunned = 60; noisy(q, 70); c.foes.append(q); past = []; vx = (6.2, 6.8, 7.4)[me.level - 1] * f; vy = (0, .6, -.55)[i % 3]; x0 = q.x; q.grip = me; q.turn = 0; up = 1.2
    def lines(k, sc): not q.hidden and past.append((c.t, {(x + round(q.x), y + round(q.y - q.lift)): v for (x, y), v in q.cell().px.items()}, (q.x, 0))); del past[:-6]; trail(sc, past, c.t, 1)
    fx(c, 40, lines); met = None
    while abs(q.x - x0) < far + 9 * i and not met:
        q.x += vx; q.y += vy; q.lift = max(0, q.lift + up); up -= .28; q.turn += 24 * f; met = next((o for o in c.foes if o is not q and not o.hidden and o.grip is None and o.hits < 9 and abs(o.x - q.x) < 13 and abs(o.y - q.y) < 11), None); yield
    q.grip = None; q.turn = 0; c.stop = 2; c.jolt = max(c.jolt, 6); burst_(c, q.x, q.y + 1, .62 + .1 * me.level); c.thud(q.x, q.y, .9); smash(q, f, 2, 9)
    if met: met.hits += 9; noisy(met, 20); met.hit(3 * f, up=2.4, spin=18 * f, stun=26, size=1.5); yield from wait(9); smash(met, f, 2, 9)
def start(L, x=None, y=60): c, me, tv = begin(L, x or (48, 42, 34)[L - 1], y, stands=True); me.count = 0; Guest(me); return c, me, (me.x, me.y)
def home(me, x):                                      # it goes back in, he pulls the set back to where it stood
    keys.say(); [setattr(f, 'way', (216, f.y)) or setattr(f, 'speed', 2.6) for f in me.c.foes]; me.guest.q.a and (yield from go_in(me))
    if abs(x - me.x) > 1: yield from push(me, x - me.x, 14 + round(abs(x - me.x))); yield from me.play(Key(BEHIND[me.level], 6, 0, 'both'))
    me.x = x; me.tv.stood(); me.p = BEHIND[me.level]; me.calm = True; yield from wait(12)
def spot_(me, n, dy=0, back=0): return lambda: (me.guest.at()[0] + REACH[me.level][n - 1] - 2 - back + 11 * max(0, n - 1 - me.count), me.y + 2 + dy)
def b(L):
    c, me, X0 = start(L); [mob(c, 192 + 26 * i, y, spot_(me, i + 1, dy), 2.7) for i, (y, dy) in enumerate(((62, 0), (54, -8), (69, 7)))]
    def go():
        keys.say('light: he strikes it, a hand comes out'); yield from wait(26); yield from light(me); keys.say('again: the whole arm'); yield from light(me); keys.say('again: to the waist, and it stays out'); yield from light(me)
        N = [mob(c, 190 + 16 * i, 60 + (0, 5)[i], (lambda i=i: (me.guest.at()[0] + (31, 40, 54)[L - 1] + 17 * i, me.y + 2 + (0, 3)[i])), 3.4) for i in range(1 if L == 1 else 2)]; yield from wait(24 - 4 * L); keys.say('light held: it holds on, and he pushes'); yield from held(me, N[::-1], (10, 8, 6)[L - 1], (44, 48, 52)[L - 1])
        [mob(c, x, y, lambda dx=dx, dy=dy: (me.guest.at()[0] + dx, me.y + 2 + dy), 3) for x, y, dx, dy in ((190, 60, 38, 0), (206, 52, 56, -6), (222, 70, 72, 6))[:1 + L]]; yield from wait(24); keys.say(('heavy: it leaps out and runs through them', 'heavy: out, through them, and back in', 'heavy: all of it comes out')[L - 1]); yield from leap(me, (72, 70, 74)[L - 1], L == 2); yield from home(me, X0[0])
    return ended(c, go(), 372)
def b_in(L):
    c, me, X0 = start(L); F = [mob(c, 190 + 18 * i, 60 + (0, -7, 6)[i], (lambda i=i: (me.guest.at()[0] + (24, 32, 42)[L - 1] + 17 * i, me.y + 2 + (0, -7, 6)[i])), 2.8) for i in range(L)]
    def go():
        keys.say('heavy held: it pulls one in' if L == 1 else 'heavy held: it pulls them in'); yield from wait(30); c.go(after((44, 74, 104)[L - 1], late())); yield from eat(me, F, L, (62, 62, 58)[L - 1]); yield from home(me, X0[0])
    def late(): [mob(c, 194 + 18 * i, 58 + (0, 14)[i], (lambda i=i: (me.guest.at()[0] + 56 + 10 * i, me.y + 2 + (-6, 9)[i] * (L > 1))), 1.6) for i in range(1 + (L > 1))]; yield
    return ended(c, go(), 280)
def b_big(L):                                         # too big for the glass: it hangs on its neck and turns it to snow; then it goes in at the front and out at the back
    c, me, X0 = start(L); f = mob(c, 194, 60, lambda: (me.guest.at()[0] + 38, me.y + 1), 3.2, True); G = me.guest; B = G.base()
    def go():
        keys.say('a big one: too big for the glass'); yield from wait(30); f.held_ = True; me.count = 1; yield from light(me); f.x = min(f.x, G.at()[0] + 40); yield from light(me); keys.say('light held: it hangs on its neck'); keys.press('light'); me.calm = False; c.jolt = 2; me.p = P(near=(9, -9), far=(8, -7), lean=.36, sink=2.6, head=(1, 1)); x0 = f.x
        for i in range(54):
            gx, gy = G.at(); r = (f.x - gx) - 4; e = min(1, (i + 1) / 6); look = Look(min(20, r - 9), -8, a=(r + 5, -8 + math.sin(i * .8)), b=(r + 8, -3), oa=.15, ob=.15, head=1, jaw=1); G.job = None; G.q = G.q.mix(look, e)
            f.stunned = 0; f.lean = -.16 * math.sin(i * .55) * e - .08; pull = .55 * max(0, math.sin(i * .28)) * (i > 8); f.x += pull; me.tv.p[0] += pull; me.x += pull; pull > .2 and i % 3 == 0 and rut(c, me.tv.p[0] - 9, me.y + 1, 2, L)
            if i % 12 == 11: noisy(f, 13); f.flash = 1; f.hits += 1; c.jolt = 2; me.tv.flash = 1; slivers(c, f.x, f.y, f.high * 1.6, 2)
            yield
        keys.let('light'); f.lean = 0; f.stunned = 40; G.to(rest_(me, 3), 8, 'both'); yield from me.play(Key(BEHIND[L], 8, 0, 'both')); keys.say('heavy: in at the front, out at the back'); yield from wait(8); yield from through(me, f); yield from home(me, X0[0])
    return ended(c, go(), 330)
def through(me, f):
    hits = []; old = f.hit
    def hit(*a, **k):
        if hits: return old(*a, **k)
        hits.append(1); old(.5, stun=60, size=2); noisy(f, 46)
        def rest():
            for i in range(16): f.shake = 1; f.sq = 1 + .07 * math.sin(i * 1.4); f.stunned = 40; i % 4 == 0 and slivers(me.c, f.x, f.y, f.high * 1.5, 1); yield
            f.shake = 0; f.sq = 1; burst_(me.c, f.x, f.y + 1, .9); smash(f, 1, 2.2, 10); me.c.jolt = 7
        me.c.go(rest())
    f.hit = hit; yield from leap(me, 74, False)
SCENES = dict(b=b, b_in=b_in, b_big=b_big); LEVELS = dict(b_big=(2,))
