# rig.py: the counting demon from its joints, facing right; the poses are mixed, the flames live on the six points
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'nightmare'))
from fx import *
HORN = [(2, 0, 2.4), (8, 2, 2.6), (14, 0, 2.3), (16, -7, 2), (14, -15, 1.4), (8, -20, .6)]
SPOT = [(22, -1), (21, -12), (8, -20)]  # two thorns outside, the tip turned in
POINT = ((-1, 2), (1, 2), (1, 1), (-1, 1), (-1, 0), (1, 0))  # the order the hits light them: tips first
POSE = {  # hp hip, ch chest, hd head, ht horn tilt; near and far arm: elbow, hand; legs: knee, hock, hoof; t1 t2 t3 tail
 'stand': dict(hp=(-3, -13), ch=(1, -22), hd=(4, -26), ht=0, ne=(-6, -18), nh=(-7, -12), fe=(-5, -19), fh=(-8, -13), no=0, fo=0,
               nk=(0, -9), nc=(-6, -5), nf=(-4, 0), fk=(5, -10), fc=(2, -5), ff=(5, 0), t1=(-11, -9), t2=(-15, -12), t3=(-17, -19)),
 'wind':  dict(hp=(-5, -13), ch=(-3, -21), hd=(0, -26), ht=-.12, ne=(-11, -20), nh=(-9, -27), fe=(3, -17), fh=(9, -20), no=1, fo=.4,
               nk=(0, -10), nc=(-6, -5), nf=(-4, 0), fk=(3, -10), fc=(0, -5), ff=(4, 0), t1=(-12, -8), t2=(-17, -9), t3=(-21, -14)),
 'flick': dict(hp=(-3, -11), ch=(7, -18), hd=(11, -22), ht=.16, ne=(15, -13), nh=(25, -17), fe=(-5, -19), fh=(-10, -25), no=1, fo=.6,
               nk=(6, -9), nc=(3, -4), nf=(8, 0), fk=(-8, -8), fc=(-14, -6), ff=(-16, 0), t1=(-13, -12), t2=(-19, -9), t3=(-25, -12)),
 'flick2': dict(hp=(-2, -12), ch=(6, -20), hd=(10, -24), ht=.06, ne=(-3, -17), nh=(2, -11), fe=(15, -21), fh=(25, -24), no=.6, fo=1,
               nk=(5, -9), nc=(2, -4), nf=(7, 0), fk=(-6, -9), fc=(-12, -6), ff=(-13, 0), t1=(-12, -10), t2=(-18, -13), t3=(-22, -20)),
 'hop':   dict(hp=(-4, -14), ch=(3, -20), hd=(8, -23), ht=.12, ne=(-4, -18), nh=(-10, -20), fe=(-3, -22), fh=(-11, -25), no=.7, fo=.7,
               nk=(4, -10), nc=(1, -5), nf=(7, -2), fk=(6, -12), fc=(5, -7), ff=(11, -5), t1=(-8, -18), t2=(-6, -25), t3=(-12, -29)),
 'count': dict(hp=(-3, -16), ch=(-2, -25), hd=(0, -30), ht=-.05, ne=(8, -17), nh=(16, -23), fe=(-10, -21), fh=(-8, -14), no=.8, fo=0,
               nk=(-1, -11), nc=(-5, -6), nf=(-3, 0), fk=(4, -11), fc=(1, -6), ff=(4, 0), t1=(-11, -9), t2=(-15, -5), t3=(-21, -8)),
 'load':  dict(hp=(-6, -13), ch=(-7, -22), hd=(-6, -28), ht=-.3, ne=(0, -14), nh=(8, -21), fe=(-15, -19), fh=(-14, -12), no=0, fo=.5,
               nk=(-1, -10), nc=(-7, -5), nf=(-4, 0), fk=(2, -10), fc=(0, -5), ff=(5, 0), t1=(-14, -8), t2=(-20, -10), t3=(-23, -16)),
 'snap':  dict(hp=(-2, -11), ch=(6, -17), hd=(10, -23), ht=.32, ne=(16, -8), nh=(27, -13), fe=(-6, -15), fh=(-13, -20), no=0, fo=1,
               nk=(6, -9), nc=(4, -4), nf=(9, 0), fk=(-7, -9), fc=(-13, -6), ff=(-14, 0), t1=(-12, -15), t2=(-15, -21), t3=(-12, -27)),
 'open':  dict(hp=(-3, -12), ch=(3, -20), hd=(7, -24), ht=.1, ne=(10, -13), nh=(16, -10), fe=(-6, -16), fh=(-11, -11), no=1, fo=1,
               nk=(3, -9), nc=(-1, -5), nf=(2, 0), fk=(-5, -9), fc=(-10, -5), ff=(-9, 0), t1=(-12, -10), t2=(-16, -8), t3=(-20, -11)),
 'look':  dict(hp=(-3, -12), ch=(-5, -21), hd=(-4, -26), ht=-.62, ne=(7, -20), nh=(13, -30), fe=(-15, -17), fh=(-14, -9), no=1, fo=1,
               nk=(1, -9), nc=(-5, -5), nf=(-3, 0), fk=(5, -10), fc=(2, -5), ff=(6, 0), t1=(-11, -5), t2=(-16, -2), t3=(-22, -1)),
 'look2': dict(hp=(-3, -12), ch=(-3, -21), hd=(1, -27), ht=-.2, ne=(9, -17), nh=(17, -25), fe=(-13, -20), fh=(-17, -29), no=1, fo=1,
               nk=(1, -9), nc=(-5, -5), nf=(-3, 0), fk=(5, -10), fc=(2, -5), ff=(6, 0), t1=(-12, -9), t2=(-17, -9), t3=(-21, -14)),
 'guard': dict(hp=(-3, -13), ch=(-1, -21), hd=(1, -25), ht=-.2, ne=(6, -22), nh=(5, -29), fe=(8, -19), fh=(10, -26), no=1, fo=1,
               nk=(0, -9), nc=(-6, -5), nf=(-4, 0), fk=(5, -10), fc=(2, -5), ff=(5, 0), t1=(-11, -9), t2=(-15, -12), t3=(-17, -19)),
 'struck': dict(hp=(1, -11), ch=(-6, -19), hd=(-10, -23), ht=-.6, ne=(4, -25), nh=(11, -22), fe=(-13, -13), fh=(-20, -15), no=1, fo=1,
               nk=(5, -9), nc=(0, -4), nf=(2, 0), fk=(9, -10), fc=(5, -5), ff=(10, 0), t1=(-8, -5), t2=(-13, -3), t3=(-19, -4)),
 'kneel': dict(hp=(-5, -9), ch=(1, -15), hd=(7, -17), ht=.45, ne=(5, -9), nh=(8, -3), fe=(9, -11), fh=(13, -3), no=.6, fo=.6,
               nk=(3, -3), nc=(-6, -3), nf=(-11, -1), fk=(6, -4), fc=(-2, -3), ff=(-7, -1), t1=(-13, -5), t2=(-18, -2), t3=(-23, -3)),
 'lie':   dict(hp=(-9, -4), ch=(1, -5), hd=(10, -5), ht=.75, ne=(6, -2), nh=(14, -1), fe=(-1, -9), fh=(5, -11), no=.8, fo=.3,
               nk=(-3, -2), nc=(-12, -2), nf=(-17, 0), fk=(-6, -7), fc=(-14, -5), ff=(-19, -2), t1=(-16, -3), t2=(-22, -1), t3=(-27, -2)),
}
def mix(a, b, t):
    f = lambda p, q: tuple(m + (n - m) * t for m, n in zip(p, q)) if isinstance(p, tuple) else p + (q - p) * t
    return {k: f(a[k], b[k]) for k in a}
class Body(Pen):
    def part(p, c, hi, pts, light=1, f=.5):  # one limb with its own ink, its light on the upper left
        p.limb('k', *[(x, y, r + .9) for x, y, r in pts]); p.limb(c, *pts)
        if hi: p.limb(hi, *[(x - light * r * .4, y - r * .45, max(r * f, .5)) for x, y, r in pts])
def tilted(P, light=1):
    c, s = math.cos(P['ht']), math.sin(P['ht']); x0, y0 = P['hd'][0] - 1, P['hd'][1] - 4
    return lambda sd, a, b: (x0 + a * sd * .85 * c - b * s, y0 + a * sd * .85 * s + b * c)
def spots(P): t = tilted(P); return [t(sd, *SPOT[k]) for sd, k in POINT]
def hand(p, x, y, dx, dy, op, hi, light):  # a fist, or four hooked claws in the forearm's line
    p.part('w', hi, [(x, y, 1.9), (x + .5, y, 1.9)], light)
    if op > .3:
        n = math.hypot(dx, dy) or 1; a = math.atan2(dy / n, dx / n)
        for g in (-.9, -.3, .3, .9): u = a + g; L = 3 + 2.4 * op; p.limb('k', (x + math.cos(u) * 2, y + math.sin(u) * 2, 1), (x + math.cos(u + .25) * L, y + math.sin(u + .25) * L, .6))
        for g in (-.9, -.3, .3): u = a + g; p.limb('s', (x + math.cos(u) * 3, y + math.sin(u) * 3, .5), (x + math.cos(u + .2) * (L - .6), y + math.sin(u + .2) * (L - .6), .5))
def goat(p, hip, kn, hk, hf, near, light):  # shaggy thigh, the hock behind, a thin shank on a black hoof
    p.part('w' if near else 'k', None, [(*hip, 3.2 if near else 2.6), (*kn, 2.6), (*hk, 1.2), (hf[0] - .5, hf[1] - 2.5, 1)], light)
    if near: p.limb('u', (hip[0] - light * 1.4, hip[1] - .6, .8), (kn[0] - light * .8, kn[1] - 1.2, .7))
    else: p.limb('w', (*kn, 1.2), (*hk, .6), (hf[0] - .5, hf[1] - 3, .5))
    x, y = round(hf[0]), round(hf[1]); p.poly('k', (x - 2, y), (x - 1, y - 3.5), (x + 2, y - 3.5), (x + 4, y))
    p.tuft('k', kn[0] - 1, kn[1] + 1, -2, 4, 3)
def demon(pose, heat=0, light=1, wag=0):
    """heat how many flames burn, wag the tail's swing"""
    P = POSE[pose] if isinstance(pose, str) else pose; p = Body()
    hi = 'u' if heat == 0 else 'r'; hot = .5 + .05 * heat; hp, ch, hd = P['hp'], P['ch'], P['hd']; t = tilted(P)
    t3 = (P['t3'][0] + 2 * math.sin(wag), P['t3'][1] + 1.5 * math.cos(wag)); p.part('w', None, [(hp[0] - 2, hp[1], 1.1), (*P['t1'], .9), (*P['t2'], .8), (*t3, .5)])
    goat(p, (hp[0] + 2, hp[1]), P['fk'], P['fc'], P['ff'], False, light)
    sh = (ch[0] - 1, ch[1] + 1)
    p.part('w', None, [(*sh, 1.7), (*P['fe'], 1.4), (*P['fh'], 1.1)], light); hand(p, *P['fh'], P['fh'][0] - P['fe'][0], P['fh'][1] - P['fe'][1], P['fo'], None, light)
    p.part('w', None, [(ch[0], ch[1], 3), ((ch[0] + hp[0]) / 2, (ch[1] + hp[1]) / 2, 2.4), (hp[0], hp[1], 2.6)], light)
    for i in range(3):  # ribs, the light between them
        u = i / 3.2; x, y = ch[0] + (hp[0] - ch[0]) * u, ch[1] + (hp[1] - ch[1]) * u + 1; p.limb(hi, (x - light * 1.6, y, .55), (x + light * (1.2 if heat < 3 else 2), y - .6, .55))
    goat(p, hp, P['nk'], P['nc'], P['nf'], True, light)
    for g in (-1, 1): p.tuft('k', hp[0] + g * 2, hp[1] + 1, g, 5, 4)
    for sd in (-1, 1):  # the horns, both thorns and the tip of each
        beam = [(*t(sd, a, b), r) for a, b, r in HORN]
        for a, b, k in ((13, 1, 0), (15, -9, 1)): p.part('n', None, [(*t(sd, a, b), 1.6), (*t(sd, *SPOT[k]), .5)], light)
        p.part('n', None, beam, light); p.limb('b', *[(x - light * r * .45, y - r * .4, max(r * .3, .5)) for x, y, r in beam[1:5]])
    a = P['ht'] * .7; c, s = math.cos(a), math.sin(a); q = lambda x, y: (hd[0] + x * c - y * s, hd[1] + x * s + y * c)
    p.poly('k', *[q(x, y) for x, y in ((1, 3), (6, 2), (6.5, 6), (5, 12), (2, 7))])  # the beard
    p.poly('w', *[q(x, y) for x, y in ((3, 4), (5.4, 3.5), (5, 9))])
    skull = ((-4, -5), (-3, -6.5), (1, -6.5), (3, -5), (5, -2), (8, 1.5), (6, 4), (-1, 4), (-4, 0)); p.poly('k', *[q(x * 1.18, y * 1.2) for x, y in skull]); p.poly('w', *[q(x, y) for x, y in skull])
    if light > 0: p.limb(hi, q(-2.5, -5) + (.8,), q(1, -5.2) + (.9,), q(3.6, -2.6) + (.6,)); p.limb(hi, q(4, 0) + (.5,), q(6, 1.6) + (.6,))
    else: p.limb(hi, q(0, -5) + (.8,), q(3, -3.4) + (.9,), q(6, .6) + (.7,))
    p.limb('k', q(1.5, -2.2) + (.6,), q(4.4, -1) + (.5,)); e = q(3, -.6); e = (round(e[0]), round(e[1])); p.dot('s', e, (e[0] + 1, e[1]))
    p.limb('k', q(4, 3) + (.5,), q(6.5, 2.6) + (.5,)); p.tuft('w', *q(-3.5, -1), -4, 1.5, 3)  # the lip's cut, the ear
    p.part('w', hi, [(ch[0] + .5, ch[1] + 1, 1.9), (*P['ne'], 1.5), (*P['nh'], 1.2)], light, hot); hand(p, *P['nh'], P['nh'][0] - P['ne'][0], P['nh'][1] - P['ne'][1], P['no'], hi, light)
    return Cell(ink({q: c for q, c in p.px.items() if q[1] < 1}), True)
def lick(p, ux, uy, L, R, ph, side):  # a tongue of fire along u: a belly, a whipping tip, a second tongue torn off
    vx, vy = -uy, ux
    def q(d, o=0): w = R * .95 * math.sin(6.283 * (d * .85 - ph)) * d ** .8 + o; return ux * L * d + vx * w, uy * L * d + vy * w
    rad = lambda d: R * (.7 + 1.5 * d if d < .24 else 1.06 * max(0, 1 - (d - .24) / .76) ** .75)
    D = [i / 10 for i in range(11)]; p.limb('o', *[(*q(d), max(rad(d), .5)) for d in D])
    p.limb('r', *[(*q(d), max(rad(d), .5)) for d in D[7:]])
    b = [(.22, .5), (.36, 1.15), (.5, 1.45)]; p.limb('o', *[(*q(d, side * R * o), R * (.6 - .22 * i) + .1) for i, (d, o) in enumerate(b)]); p.limb('o', *[(*q(d), max(rad(d) * .7, .5)) for d in (.3, .6, .74)])
    p.limb('s', (*q(.06), R * .5), (*q(.24), R * .62), (*q(.46), .6)); p.limb('W', (*q(.08), .5), (*q(.2), .55 if R < 1.7 else .8))
def flame(size, f, lean=0):  # four frames; size 1 lit, 2 standing tall; lean lays it over
    if size <= .15: return None
    p = Pen(); k = f % 4; n = math.hypot(lean, 1); L = (6.5 * size ** .8 + (0, 1.2, .3, 1.6)[k]) * (1 + .35 * min(1, abs(lean)))
    lick(p, lean / n, -1 / n, L, 1.25 + .4 * size, k / 4, 1 if k in (1, 2) else -1); return Cell(ink(p.px), True)
def fire(P, run, f):  # flames that walk down both horns, tip to root (run 0..1), and die at the skull (1.4): the horn stays horn
    t = tilted(P); p = Pen()
    for sd in (-1, 1):
        m = [(*t(sd, a, b), r) for a, b, r in HORN[::-1]]
        for j in range(5):
            n = run * 5 - j * .52
            if not 0 <= n <= 5: continue
            i = min(4, int(n)); u = n - i; x, y, r = (m[i][q] + (m[i + 1][q] - m[i][q]) * u for q in range(3))
            dx, dy = m[i + 1][0] - m[i][0], m[i + 1][1] - m[i][1]; d = math.hypot(dx, dy); ux, uy = -dx / d * .5, -dy / d * .5 - 1; d = math.hypot(ux, uy)
            q = Pen(); lick(q, ux / d, uy / d, (8.5, 7.5, 6, 4.5, 3)[j] + (0, 1.4, .4, 1.8)[(f // 2 + j) % 4], (1.6, 1.4, 1.2, 1, .8)[j], (f // 2 + j * 3) % 4 / 4, 1 if (f // 2 + j) % 2 else -1)
            p.px = {**{(a + round(x), b + round(y)): c for (a, b), c in q.px.items()}, **p.px}
    return Cell(ink(p.px), True) if p.px else None
def front(t, heat=0):  # facing down, hands behind him, breathing; t in turns
    p = Body(); b = .7 * math.sin(6.283 * t); w = 6.283 * t; hi = 'r' if heat else 'u'
    p.part('w', None, [(3, -12, 1.1), (10, -8, .9), (14, -11, .8), (13 + 1.5 * math.sin(w), -18 + math.cos(w), .5)])
    for g in (-1, 1):
        p.part('w', None, [(g * 2.5, -13, 3), (g * 6, -9, 2.5), (g * 4, -5, 1.2), (g * 5.5, -2.5, 1)]); p.poly('k', (g * 5.5 - 2.5, 0), (g * 5.5 - 2, -3.5), (g * 5.5 + 2, -3.5), (g * 5.5 + 2.8, 0))
        p.limb('u', (g * 4 - 1, -12, .6), (g * 6 - 1, -10, .6)); p.tuft('k', g * 6, -8, g * 2, 4, 3)
        p.part('w', hi if g < 0 else None, [(g * 5, -21 + b, 1.8), (g * 10.5, -16 + b * .5, 1.4), (g * 6, -11, 1.1)])
    p.part('w', None, [(0, -21 + b, 4.2), (0, -16 + b * .5, 2.8), (0, -12, 2.6)]); p.limb('w', (-3.6, -21.5 + b, 1.8), (3.6, -21.5 + b, 1.8))
    for i in range(3): p.limb(hi, (-2.6 + i * .3, -19 + i * 2.2 + b, .5), (-1 , -18.6 + i * 2.2 + b, .5)); p.limb('k', (1, -18.4 + i * 2.2 + b, .5), (2.8 - i * .4, -18.8 + i * 2.2 + b, .5))
    for x in (-2, 0, 2): p.tuft('k', x, -13, x * .3, 6, 3.4)
    y = -28 + b * 1.4
    for sd in (-1, 1):
        beam = [(sd * a, y + q, r) for a, q, r in HORN]
        for a, q, k in ((13, 1, 0), (15, -9, 1)): p.part('n', None, [(sd * a, y + q, 1.6), (sd * SPOT[k][0], y + SPOT[k][1], .5)])
        p.part('n', None, beam); p.limb('b', *[(x - r * .45, q - r * .4, max(r * .3, .5)) for x, q, r in beam[1:5]])
    y += 4; skull = ((-3, -6.5), (3, -6.5), (4.4, -4), (4.6, 0), (3, 3), (1.6, 6), (-1.6, 6), (-3, 3), (-4.6, 0), (-4.4, -4))
    p.poly('k', *[(x * 1.25, y + q * 1.15) for x, q in skull]); p.poly('w', *[(x, y + q) for x, q in skull])
    for g in (-1, 1): p.tuft('w', g * 4.5, y, g * 4, 2, 3); p.limb('k', (g * 1.2, y - .6, .6), (g * 3.4, y - 1.8, .5)); p.dot('s', (g * 2 if g > 0 else -2, round(y + .6)), (g * 3, round(y)))
    p.limb(hi, (-3, y - 4.6, .7), (0, y - 5.4, .8)); p.limb(hi, (-3.6, y - 1.2, .5), (-3, y + 1.6, .6)); p.limb('k', (-1.4, y + 4, .5), (1.6, y + 4, .5))
    p.tuft('k', 0, y + 5, .6, 7, 4.5)
    return Cell(ink({q: c for q, c in p.px.items() if q[1] < 1}), True), [(sd * SPOT[k][0], y - 4 + SPOT[k][1]) for sd, k in POINT]
def steam(t, side=1):  # a wisp off a drowned flame: it swells from the point, curls over twice and lets go from below; t 0..1
    p = Pen(); top = 24 * out(t * 1.3); low = 24 * max(0, t * 1.3 - .35) ** 1.4; n = 20; pts = []
    if top - low < 4: return None
    for i in range(n + 1): h = low + (top - low) * i / n; pts.append((side * (2.7 * math.sin(h * .27 - t * 2.5) * min(1, h / 5) + h * .08), -h, max(.5, (.6 + 1.5 * math.sin(math.pi * (.08 + .8 * i / n))) * (1.1 - .7 * t))))
    p.limb('y', *pts); p.limb('W', *[(x - .7, y - .4, max(.5, r * .55)) for x, y, r in pts[4:17]]); return Cell(p.px, True)
def rain(S, f, amt):  # long slanting drops, each with the place it falls on, and the crown it leaves there
    for i in range(84):
        if (i * 37 % 84) / 84 >= amt: continue
        T = 13 + i % 4; c, u = divmod(f + i * 7, T); r = (c * 7919 + i * 104729) & 0xffff; gx, gy = r % (S.w + 20), 20 + (r >> 4) * 13 % (S.h - 20); fall = T - 4; c = 'y' if i % 3 else 'b'
        if u <= fall: h = (fall - u) * 13; S.put(Cell({(round(j * .3), -j): c for j in range((9, 13, 11)[i % 3])}, True), gx + h * .3, gy, lift=h, shadow=False)
        elif u < fall + 3 and c == 'y': S.put(Cell({q: c for q in (((-1, 0), (0, 0), (1, 0), (0, -1)) if u == fall + 1 else ((-2, -1), (-3, -2), (2, -1), (3, -2), (3, -3)))}, True), gx, gy, shadow=False)
def streak(vx, vy, f, size=1):  # a thrown flame: hot head, its tail torn back along the flight
    n = math.hypot(vx, vy) or 1; p = Pen(); lick(p, -vx / n, -vy / n, 14 * size, 2.3 * size, (f % 4) / 4, 1 if f % 4 in (1, 2) else -1); return Cell(ink(p.px), True)
