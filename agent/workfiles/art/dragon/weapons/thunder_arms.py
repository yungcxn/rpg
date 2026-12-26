# thunder_arms.py: what he wears of the thunder: Ribs (look a: the ribs and gills of The Eye px for px, in storm grey, cloud rolls out between them, me.lit of them lit), Banks (look b, at rest only). used by thunder*.py
from whirl_look import *
from twister_arms import Beast as Old, K, _gills, gills_front
from arena import Stage, Dragon, Foe, wait, red, gait
TONE = {'w': 'yu', 'r': 'nu', 'k': 'nn', 's': 'yW', 'o': 'yW', 'u': 'yu'}
def slit(me, p, i):                             # the i-th gill, 0 the foremost, as _gills lays it: its slit as a line of px from top to foot, how wide it stands
    lv = me.level; K_ = red.AGE[lv]; S = p.trunk[-1][0] * K_[0], p.trunk[-1][1] * K_[1]; gap = (6, 6, 6.6)[lv - 1]; o = max(me.m.get('gill', .35), .45 + .55 * me.alive * math.sin(me.c.t * .17 - i * 1.1)); big = (1.15, .8, 1., .7)[i]
    x = S[0] - 3 - (0, 1.2, 2.05, 3.)[i] * gap; y = S[1] + (1, 3, 0, 3)[i]; hi = (6, 7, 8.5)[lv - 1] * big; z = (1.6 + 1.6 * o + .5 * lv) * big
    return [(x + .8 - z * .55 * math.sin(math.pi * k / 10), y - hi + 1.5 + k / 10 * (hi * 2 - 2)) for k in range(11)], z
class Beast(Old):
    def __init__(s, c, x, y, L, set_='a'):
        super().__init__(c, x, y, L, '-'); s.set_ = set_; s.lit = 0; s.glow = 0; s.flare = 0.; s.wear = None; s.full = L + 1; s.S = []
        if set_ == 'a': s.rest['wing'] = .55; s.m['wing'] = .55; s.part('wing', s.ribs); s.over.append(s.roll)
        else: s.wear = Banks(s)
    def light(s): s.lit = min(s.full, s.lit + 1); s.glow = 5
    def on(s, i):                               # is gill i lit now: those that are charged stay so, at rest a light runs through them now and then, as many as he has levels
        t = s.c.t; return i < s.lit or not s.lit and s.alive >= 1 and (t % 52) // 4 == i and i < s.level
    def ribs(s, px, q, p):
        T = {}; o = fl(s.x), fl(s.y - s.m['lift'])
        if not q.side:
            gills_front(T, q, p)
            for (x, y), v in T.items(): px[x, y] = TONE[v][(x + y + o[0] + o[1]) & 1] if v in TONE else v
            for i in range(s.level + 1):
                if s.on(i):
                    for sd in (-1, 1): x, y = 9.5 + .6 * i, -4.5 - i * (5.2, 4.6, 4.8)[s.level - 1]; [px.__setitem__((fl(sd * (x + e) * red.AGE[s.level][0] + .5), fl((y + .8) * red.AGE[s.level][1] + .5)), 'W' if e < 6 else 'y') for e in range(1, 6 + s.level)]
            return
        _gills(T, q, p); X0 = [x for x, _ in T]
        if not T: return
        top = {}; s.S = [slit(s, p, i) for i in range(s.level + 1)]
        for x, y in T: top[x] = min(top.get(x, 99), y)
        for (x, y), v in T.items():
            k = noise2(x // 2, y // 3, 7); pair = TONE.get(v)
            if v == 'w': pair = 'yW' if T.get((x - 1, y), 'k') == 'k' or y < top[x] + 2 else 'yu' if T.get((x + 1, y), 'k') != 'k' or k > .6 else 'nn'      # each rib by itself: a lit hind edge, grey, a dark fore edge
            if v == 'k' and (x + 1, y) in T and (x - 1, y) in T: pair = 'nk'
            px[x, y] = pair[(x + y + o[0] + o[1]) & 1] if pair else v
        for i, (P, z) in enumerate(s.S):
            if not s.on(i): continue
            for j, (x, y) in enumerate(P):
                w = 1 + (z > 3) + (s.glow > 0); jag = (0, 1, 0, -1)[(j + s.c.t // 3 + i) % 4]
                for e in range(-2, w + 2): a = fl(x + jag * .8 - e + .5), fl(y + .5); a in T and px.__setitem__(a, 'W' if 0 <= e < w else 'y' if e in (-1, w) else px[a])
    def roll(s, me):                            # cloud out of the slits: it swells between two ribs, rolls back and up over his hip, is torn there
        t = me.c.t; L = me.level; D = {}; f = me.f; o = fl(me.x), fl(me.y - me.m['lift'])
        if t: s.glow -= s.last != t; s.last = t
        if me.tint or s.alive <= 0: return D
        if me.dir in ('right', 'left'):
            for i in range(L + 1)[::-1]:
                if i >= len(s.S): continue
                P, z = s.S[i]; B = []
                for j in range(3):
                    u = (t * (.011 + .004 * s.flare) + noise2(i, 3) + j / 3) % 1; n = noise2(i, j, 4); r = (2.2, 2.8, 3.3)[L - 1] * (.55 + .9 * math.sin(math.pi * u ** .7)) * (.7 + .5 * n) * (1 + .45 * s.flare) * s.alive * min(1, u * 7)
                    k = P[1 + 2 * (i % 2)]; B.append(((k[0] - 1 - u * (12 + 4 * L) - abs(me.vx) * 1.5 * u), k[1] - (3 + 2 * L) * u ** .8 * (1 - .45 * (i % 2)), r * .85, j * .1, max(0., (u - .55) * 2.1)))
                D.update(cloud({}, [(x * f, *z_) for x, *z_ in B], o, i * 5 + 2, dark=.22, sx=1.55))
            return {(x * f, y): c for (x, y), c in D.items() if y < 1}
        K_ = red.AGE[L]
        for sd in (-1, 1):
            for i in range(1, L + 1):
                u = (t * .011 + noise2(i, sd + 4)) % 1; x, y = (13 + .6 * i) * K_[0], (-6 - i * 5) * K_[1]; r = (1.6, 2., 2.2)[L - 1] * (.5 + math.sin(math.pi * u ** .7)) * s.alive * min(1, u * 7)
                D.update(cloud({}, [(sd * (x + u * (4 + 2 * L)), y - u * (5 + 2 * L), r, 0, max(0, (u - .5) * 2)), (sd * (x + u * 3), y - u * 4 + 1, r * .8, .1, max(0, (u - .5) * 2))], o, i, dark=.2, sx=1.5))
        return D
    last = -1
class Banks:                                    # look b: no ribs: low banks close along his back and flank, dark below, torn out behind; at rest only
    #        front end, hind end from the shoulder (px of level 3), thickness, heads
    ROW = {1: (((-1, -4), (-24, 1), 4., 8),), 2: (((-1, -7), (-32, -1), 4.2, 9), ((-7, 5), (-34, 8), 3.8, 8)),
           3: (((1, -9), (-42, -4), 4.6, 11), ((-6, 1), (-48, 4), 4.4, 10), ((-9, 9), (-40, 14), 4., 9))}
    def __init__(s, me): s.me = me; me.over.append(s.over); me.under.append(s.under)
    def bank(s, p0, p1, r, n, b, q, t, back=0.):
        B = []
        for i in range(n): u = (i / n + t / 126) % 1; h = max(0., math.sin(math.pi * u ** .75)) ** .6; j = noise2(i, b, 4); B.append((q[0] + lerp(p0[0], p1[0], u) - back * u, q[1] + lerp(p0[1], p1[1], u) + 2.2 * math.sin(u * 5 + b) + (j - .5) * 2, r * h * (.75 + .4 * j), i * .01 + b * 3, max(0., (u - .5) * 1.9)))
        return B
    def over(s, me):
        t = me.c.t; L = me.level; D = {}; f = me.f; o = fl(me.x), fl(me.y - me.m['lift'])
        if me.tint: return D
        if me.dir in ('right', 'left'):
            q = me.spot('chest'); g = (.86, .95, 1.)[L - 1]; F = {}; hot = (t + 30) % 52 < 4 and s.me.alive >= 1
            for b, (p0, p1, r, n) in enumerate(s.ROW[L]):
                B = [(x * f, y, *z) for x, y, *z in s.bank((p0[0] * g, p0[1] * g), (p1[0] * g, p1[1] * g), r, n, b, (q[0] - 2, q[1] - 3), t, 2 * abs(me.vx))]; m = B[(t // 52) % n]
                C = cloud({}, B, o, b * 7 + 2, hot=(m[0], m[1], 10) if hot and b == t // 52 % L else None, dark=.3, sx=2.3); D.update(C)
                if b == L - 1: [F.__setitem__(x, max(F.get(x, -99), y)) for x, y in C]
            if L == 3: R = {}; rainy(R, F, t * .9662, 4, 15, .3); D.update({p: c for p, c in R.items() if p[1] < 2 and p not in D})
            return {(x * f, y): c for (x, y), c in D.items()}
        for sd in (-1, 1):                      # from the front: a shred over each shoulder, no more
            B = [(sd * (10 + 5 * u + L), -(13 + 3 * L) + (4 + 3 * L) * u, (2.2 + .7 * L) * math.sin(math.pi * min(1, u + .15)) ** .6, u, max(0, u - .55) * 2) for u in ((i / 5 + t * .004) % 1 for i in range(5))]; D.update(cloud({}, B, o, sd + 5, dark=.3, sx=1.5))
        return D
    def under(s, me):
        if me.dir in ('right', 'left') or me.tint: return {}
        t = me.c.t; L = me.level; B = []
        for i in range(7 + 2 * L): u = (i + .5) / (7 + 2 * L) * 2 - 1; j = noise2(i, 9); B.append((u * (13 + 4 * L), -(19 + 5 * L) + 9 * u * u + 1.4 * math.sin(t * .06 + i), (3 + .9 * L) * (.75 + .5 * j) * (1 - .45 * abs(u)), j, max(0., abs(u) - .55) * 1.6))
        return cloud({}, B, (fl(me.x), fl(me.y)), 6, dark=.3, sx=1.8)
