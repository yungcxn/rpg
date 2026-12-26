# leap_light.py: what he holds between his teeth and what becomes of it: the charge, its drops, the blast, the light in a foe, the burning coat, the lane. all of it is one renderer: flame()
from arena import *
import numpy as np
fl = lambda v: math.floor(v + .5)
def lattice(i, j, seed):
    v = (i.astype(np.int64) * 374761393 + j.astype(np.int64) * 668265263 + seed * 1442695041) & 0xffffffff; v = (v ^ (v >> 13)) * 1274126177 & 0xffffffff; return ((v ^ (v >> 16)) & 1023) / 1023
def grain(x, y, seed, cell=3.):
    a, b = x / cell, y / cell; i, j = np.floor(a), np.floor(b); u, v = a - i, b - j; u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
    f, g = lattice(i, j, seed), lattice(i + 1, j, seed); h, k = lattice(i, j + 1, seed), lattice(i + 1, j + 1, seed); return (f + (g - f) * u) * (1 - v) + (h + (k - h) * u) * v
def flame(P, t, seed=0, hot='Wsorw', rag=.6, flow=(0, 1.2), cell=2.6, floor_=None, cut=.1):
    """P: tapered strokes (x, y, r, heat, x, y, r, heat), root to tip; one torn body out of all of them, letters by its heat. flow: px a frame its grain runs; floor_: nothing under this row"""
    if not P: return {}
    A = np.array(P, float); m = A[:, (2, 6)].max() + 2; x0, x1 = A[:, (0, 4)].min() - m, A[:, (0, 4)].max() + m; y0, y1 = A[:, (1, 5)].min() - m, A[:, (1, 5)].max() + m
    X, Y = np.meshgrid(np.arange(math.floor(x0), math.ceil(x1) + 1), np.arange(math.floor(y0), math.ceil(y1) + 1)); V = np.full(X.shape, -9.)
    for ax, ay, ar, ah, bx, by, br, bh in A:
        dx, dy = bx - ax, by - ay; n = dx * dx + dy * dy; k = np.clip(((X - ax) * dx + (Y - ay) * dy) / n, 0, 1) if n else np.zeros(X.shape)
        d = np.hypot(X - ax - dx * k, Y - ay - dy * k); r = np.maximum(ar + (br - ar) * k, .3); V = np.maximum(V, (1 - (d / r) ** 1.5) * (ah + (bh - ah) * k) ** .8)
    V = V + (grain(X - flow[0] * t, Y + flow[1] * t, seed, cell) - .5) * rag * (V > -.5); n = len(hot); on = V > cut
    if floor_ is not None: on &= Y <= floor_ + np.round(5 * (grain(X, X * 0, seed + 1, 3.4) - .42))
    return {(int(x), int(y)): hot[max(0, min(n - 1, int((1 - v) * n)))] for x, y, v in zip(X[on], Y[on], V[on])}
def bow(x, y, ang, long, r, heat, end=.12, bend=0., n=4, tip=.5):
    """a bent stroke as short ones: ang 0 ahead, 90 up, bend degrees over its way"""
    out = []; s = long / n
    for i in range(n):
        a = math.radians(ang + bend * (i + .5) / n); u, v = x + math.cos(a) * s, y - math.sin(a) * s; k, q = i / n, (i + 1) / n
        out.append((x, y, lerp(r, tip, k ** 1.2), lerp(heat, end, k), u, v, lerp(r, tip, q ** 1.2), lerp(heat, end, q))); x, y = u, v
    return out
under_ = lambda px, c='k': {**{(x, y + 1): c for (x, y) in px if (x, y + 1) not in px and (x + 1, y + 1) in px or (x, y + 1) not in px and (x - 1, y + 1) in px}, **px}       # a dark edge below only

# the charge ------------------------------------------------------------------------------------------------------------------------------------------------
HEAT = {1: 'ssor', 2: 'WWso', 3: 'WWWso'}
SPITS = {1: ((40, 7, 4, 50), (120, 5, 9, -40)), 2: ((24, 11, 0, 60), (112, 6, 5, -30), (-34, 5, 8, 40), (70, 8, 11, 40)), 3: ((20, 15, 0, 60), (126, 9, 3, -44), (84, 12, 7, 34), (-30, 7, 6, 50), (52, 9, 11, 40), (190, 5, 9, -60))}
FRONTAL = {1: ((8, 6, 0, 50), (172, 6, 6, -50)), 2: ((6, 9, 0, 60), (174, 9, 5, -60), (90, 5, 9, 20)), 3: ((4, 13, 0, 66), (176, 12, 4, -66), (30, 9, 8, 50), (150, 8, 11, -50))}
def lump(size, t, seed=3):                           # broken, corners not a round: its outline jumps every third frame
    q = t // 3; return [((1 + .5 * (noise2(i, q, seed) - .5)) * (1.35, .8, 1.1, .7, 1.25, .75, .95)[i], i / 7 * 360 + 26 * noise2(i, 0, seed)) for i in range(7)]
def charge(stage, t, scale=1., spits=None):
    """a lump of ember with a crust that breaks: 1 a coal with a cleft of light, 2 the crust in two flakes, gold spits between the teeth, 3 the crust is gone, white, it tears at him. px round 0, 0"""
    g = max(1, min(3, math.ceil(stage - .01))); grow = (stage - g + 1) if stage < g else 1; r = lerp((0, 3.1, 3.8)[g - 1], (3.1, 3.8, 4.7)[g - 1], grow) * scale; P = []
    for a, long, at, bend in (spits or SPITS)[g]:                     # it spits: a tongue shoots, bends up, tears off
        k = ((t + at * 1.7) % 15) / 9
        if k < 1: s = math.sin(min(1, k * 1.8 + .25) * math.pi * .62); P += bow(math.cos(math.radians(a)) * r * (.3 + 1.6 * max(0, k - .5)), -math.sin(math.radians(a)) * r * .5, a, long * scale * s, r * .52 * (1 - k * .5), 1.05 - .3 * k, .2, bend)
    body = {}; C = [(math.cos(math.radians(a)) * r * m * 1.1, -math.sin(math.radians(a)) * r * m * .95) for m, a in lump(r, t)]; R = math.ceil(r * 2)
    for x in range(-R, R + 1):
        for y in range(-R, R + 1):
            inside = False
            for (ax, ay), (bx, by) in zip(C, C[1:] + C[:1]):
                if (ay > y) != (by > y) and x < (bx - ax) * (y - ay) / (by - ay) + ax: inside = not inside
            if inside: d = math.hypot(x / 1.2, y / .85) / r; body[x, y] = HEAT[g][min(len(HEAT[g]) - 1, int(max(0, d * .85 + (soft(x * 1.3 + t * .3, y * 1.3, 6) - .48) * .9) * 3.2))]
    if g:                                            # crust: black flakes on it, the light in the clefts
        for (x, y) in body:
            f = soft(x * .75 + 11 + (t // 9) * 5, y * .9 + 4, 8)
            if f > (.74, .72, .76)[g - 1]: body[x, y] = 'w' if g < 3 and f > (.8, .84)[g - 1] else 'r' if g != 2 else 'w'
    return {**under_(flame(P, t, 5, HEAT[g] + 'r', .7, (0, 1), 2.2), 'w'), **body}
class Drops:
    """what falls off it: a drop drawn long, it hits the grass, hisses, leaves a burnt blade. also what it spits: thrown, bent down by its own weight"""
    def __init__(s, c): s.c, s.D = c, []; c.each.append(s._draw)
    def let(s, x, y, up, stage, vx=0., vu=0.): s.D.append([x, y, up, vx, vu, 0, stage])
    def drip(s, x, y, up, stage, t, f=1):
        if stage >= .6 and t % (0, 13, 8, 5)[math.ceil(stage)] == 0: s.let(x + random.uniform(-2, 2), y, up - 3, stage)
        if stage >= 1 and t % (0, 11, 6, 3)[math.ceil(stage)] == 1: a = math.radians(random.choice((25, 60, 110, 150))); v = random.uniform(1, 2 + .4 * stage); s.let(x, y, up, stage, math.cos(a) * v * f, math.sin(a) * v)
    def _draw(s, sc, t):
        for d in s.D:
            x, y, up, vx, vu, k, g = d; T = 'Wso' if g > 1.5 else 'sor'
            if k == 0:
                a, b = x - vx * 1.2, up - vu * 1.2 + (1.6 if abs(vx) < .3 else 0); px = {}
                for i in range(4): px[fl((a - x) * i / 3), -fl((b - up) * i / 3)] = T[min(2, i)]
                px[0, 1] = T[0]; sc.put(Cell({**{(q[0] + 1, q[1]): 'r' for q in px}, **px}, True), x, y, lift=max(0, up), shadow=False, z=4); d[0] += vx; d[2] += vu; d[4] -= .22; d[3] *= .97
                if d[2] <= 0: d[2] = 0; d[5] = 1
            else:                                    # on the grass
                d[5] += 1; h = (0, 1, 3, 4, 3, 2, 1, 1, 1)[min(8, k)]; sc.flat(Cell({(-1, 0): 'w', (0, 0): 'n', (1, 0): 'w', (2, 0): 'w', (0, 1): 'w'}), x, y)
                if k < 9: sc.put(Cell({(((0, 0, 1, 1)[i]), -i): (T[min(2, i)] if k < 6 else 'u') for i in range(h)}, True), x, y, shadow=False, z=1)
        s.D = [d for d in s.D if d[5] < 26]
def lit_grass(sc, x, y, r, t, tone='so', thick=.5, seed=2, wide=.42):       # few whole tufts take the light: a thick wedge of blades each, warm on the side toward it, dark green behind and at the foot, whole grass between them
    px = {}; x, y = fl(x), fl(y); r *= 1.1
    for J in range((y - fl(r * wide)) // 7 - 1, (y + fl(r * wide)) // 7 + 2):
        for I in range((x - fl(r)) // 15 - 1, (x + fl(r)) // 15 + 2):
            X = I * 15 + (J % 2) * 7 + fl(6 * noise2(I, J, seed)) - x; Y = J * 7 + fl(3 * noise2(I, J, seed + 1)) - y; d = math.hypot(X, Y / wide) / r + .2 * (noise2(I, J, seed + 2) - .5) + .03 * math.sin(t * .8 + I * 2)
            if d > 1 or noise2(I, J, seed + 3) > .7 + thick * .5 - .3 * d: continue
            way = 1 if X > 0 else -1; lit = 4 if d < .5 else 3 if d < .78 else 2
            for i, h in enumerate((3, 5, 7, 6, 4, 3)):
                h -= (d > .6) + (noise2(I * 7 + i, J, 7) > .6); a = X + way * (i - 2)
                for k in range(h): px[a + (way if k >= h - 2 and i > 2 else -way if k == h - 1 and i < 2 else 0), Y - k] = 'g' if i >= lit or k == 0 else tone[0] if k >= h - 2 and d < .55 else tone[-1]
    sc.flat(Cell(px), x, y)

# going off --------------------------------------------------------------------------------------------------------------------------------------------------
def blast(c, x, y, up, rays, hot='WWsor', n=16, z=4, seed=None, smoke=True, core=6., floor_=0, f=1, squat=1.):
    """rays (angle, px, thickness, frames late, bend), each unlike the next: they shoot, their roots let go, rags fly on, dark smoke lifts out of them"""
    t0 = c.t; seed = random.randrange(99) if seed is None else seed
    def d(sc, t):
        k = t - t0
        if k > n + 12: return
        P = []; S = []
        for i, (a, long, w, late, bend) in enumerate(rays):
            q = k - late
            if q < 0: continue
            e = 1 - (1 - min(1, (q + 1.6) / 6)) ** 3; go = max(0, q - 3) / (n - 3); heat = 1.15 - .85 * min(1, go * 1.1); u = math.radians(a)
            if go < 1: o = long * go * .75; P += bow(math.cos(u) * o, -math.sin(u) * o * squat, a, long * (e - go * .6), w * (1 - .55 * go), heat, .3 * (1 - go), bend)
            if smoke and q > 5 and i % 2 == 0 and 25 < a < 165: g = (q - 5) / (n + 6); o = long * (.38 + .3 * g); S += [] if g >= 1 else bow(math.cos(u) * o, -math.sin(u) * o * squat - 10 * g, a + 34 * (1 if a > 90 else -1), long * .42, w * (1.5 + .7 * g), 1 - .35 * g, .45 - .3 * g, bend * 2, 4, w * 1.1)
        if k < 5: P.append((0, 0, core * (1, 1.5, 1.2, .8, .4)[k], 1.6, .1, 0, core * .8, 1.5))
        lay_ = lambda px, zz: sc.put(Cell({(p[0] * f, p[1]): v for p, v in px.items()}, True), x, y, lift=up, shadow=False, z=zz)
        S and lay_(flame(S, t // 2 * 2, seed + 7, 'uwwn', 2.1, (.2, .5), 3.8, up + floor_, .2 + .5 * max(0, k - 8) / (n + 4)), z - 1); P and lay_(under_(flame(P, t, seed, hot, .55 + .5 * k / n, (0, .9), 2.8, up + floor_, .12 + .012 * k), 'w' if k > 3 else 'k'), z)
        k < 7 and lit_grass(sc, x, y, core * (8 - k), t, 'Ws' if k < 3 else 'so', .3)
    c.each.append(d)
FACE_ = {1: ((-8, 9, 3.4, 0, 30), (164, 25, 4.8, 0, -34), (112, 14, 3, 1, 30), (-60, 9, 3, 1, 0)),
         2: ((10, 16, 5, 0, 24), (150, 32, 6, 0, -26), (176, 25, 4.4, 1, -30), (84, 21, 4.4, 0, 40), (-55, 11, 3.6, 1, 0), (48, 15, 3, 2, 0)),
         3: ((8, 20, 6, 0, 26), (146, 44, 7.5, 0, -24), (170, 36, 5.6, 1, -34), (112, 31, 5.4, 0, 38), (72, 23, 4, 1, 20), (-48, 14, 4.4, 1, 0), (38, 20, 3.6, 2, 0), (-150, 16, 3.4, 2, -30))}
def in_his_face(c, x, y, up, L, f=1):                # it opens a hand ahead and is blown back over him: most of it goes backward
    blast(c, x, y, up, FACE_[L], 'Wsorr' if L == 1 else 'WWsor', 13 + L, core=3.5 + 1.2 * L, f=f); [c.D.let(x, y, up, L, f * random.uniform(-2.2, 1.6), random.uniform(.4, 2.6)) for _ in range(4 + 3 * L)] if hasattr(c, 'D') else None
BURST = {1: ((82, 38, 5.5, 0, 16), (128, 22, 4, 1, -20), (36, 25, 4.4, 0, 24), (-8, 15, 3, 1, 10), (187, 13, 3, 1, 0)),
         2: ((76, 40, 7, 0, 14), (18, 40, 6, 0, 16), (158, 46, 6.4, 0, -14), (118, 28, 5, 1, -10), (44, 32, 4.4, 1, 24), (-6, 34, 4, 2, 6), (188, 30, 4, 1, -6)),
         3: ((70, 46, 8, 0, 14), (102, 38, 6, 1, -14), (134, 36, 6.4, 0, -16), (22, 40, 6, 0, 18), (162, 36, 5, 1, -12), (46, 30, 4, 2, 24), (-5, 30, 4, 1, 6), (186, 26, 4, 2, -6))}
class Holds(Foe):
    """a foe with it in him: every dark line inside his own drawing turns to light, from the middle outward; his rim stays. light 0..1. a rule by colour, so it runs on any mob"""
    def __init__(s, *a, **k): super().__init__(*a, **k); s.light = 0.; s.seat = (0, 0)
    def cell(s):
        c = super().cell()
        if s.light <= 0 or s.flash > 0: return c
        px = dict(c.px); I = {p for p in px if all((p[0] + a, p[1] + b) in px for a in (-1, 0, 1) for b in (-1, 0, 1))}; cy = -s.high + s.seat[1]; r = (20 if s.big else 15) * s.light; t = s.c.t; G = set()
        for p in I:
            d = math.hypot(p[0] - s.seat[0] * s.f, (p[1] - cy) * 1.15) / max(1, r) + (soft(p[0] + t * .5, p[1], 4) - .5) * .5
            if d < 1 and c.px[p] in 'knwbg': px[p] = 'W' if d < .45 * s.light + .1 else 's' if d < .75 else 'o'; G.add(p)
        for p in I - G:
            if c.px[p] in 'Wyb': continue
            if any((p[0] + a, p[1] + b) in G for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))): px[p] = 'r' if px[p] in 'Wsyeori' else 'w'
            elif s.light > .5: px[p] = {'W': 's', 's': 'o', 'o': 'r', 'r': 'w', 'u': 'w', 'y': 'b', 'e': 'u'}.get(px[p], px[p])
        return Cell(px, True)
LEAKS = ((62, 1, -4), (148, -3, -2), (8, 5, 2), (196, -6, 3), (104, -1, -6), (-30, 4, 5))
def leaks(c, e, L):                                  # and through the gaps it gets out: thin blades of it, no two alike
    def d(sc, t):
        if e.hidden or e.light < .45: return
        P = []
        for i, (a, x, y) in enumerate(LEAKS[:2 + L]):
            k = .5 + .5 * math.sin(t * (.7 + .13 * i) + i * 2)
            if k > .3: P += bow(x * 1.3, y * 1.2, a, (10 + 7 * noise2(i, 1, 4)) * k * e.light * (1.2 if e.big else .9), 2, 1.1, .2, 14, 3)
        sc.put(Cell(flame(P, t, 3, 'WWsor', .5, (0, 1), 2), True), e.x, e.y, lift=e.high + e.lift, shadow=False, z=e.z + 1); lit_grass(sc, e.x, e.y, 24 * e.light, t, 'so', .5)
    c.each.append(d)
DOWN = {1: ((4, 34, 4.6, 0, 16), (177, 25, 4, 0, -20), (30, 18, 3.4, 1, 20), (112, 21, 3.4, 1, 0)),
        2: ((3, 50, 6, 0, 12), (176, 36, 5, 0, -14), (22, 30, 4.4, 1, 20), (150, 23, 4, 2, -20), (74, 27, 4.4, 1, 10)),
        3: ((2, 66, 7.4, 0, 9), (178, 50, 6.4, 0, -10), (16, 44, 5.4, 1, 18), (160, 34, 5, 1, -20), (58, 32, 4.6, 2, 14), (98, 40, 5.4, 1, -12), (128, 22, 3.6, 2, 0))}
def spear(c, x, y, up, L, back=16):                  # out of his jaws to the grass: a torn slant of light, three frames
    t0 = c.t
    def d(sc, t):
        k = t - t0
        if k > 6: return
        a, b = (0, 0, 0, .3, .55, .75, .9)[k], (.45, 1, 1, 1, 1, 1, 1)[k]; w = 2.2 + 1.3 * L; q = lambda v: (-back * (1 - v), -up * (1 - v)); (ax, ay), (bx, by) = q(a), q(b); h = 1.3 - .14 * k; m = ((ax + bx) / 2 + 2, (ay + by) / 2)
        at = lambda v: (lerp(ax, bx, v), lerp(ay, by, v) - w * .6); P = [(*at(0), .5, .3, *at(.55), w * .75, h * .8), (*at(.55), w * .75, h * .8, *at(1), w * 1.7, h * 1.1)]       # one head, broad and torn, its tail thin; two rags torn back off its way
        P += bow(*at(.8), 142, 9 + 4 * L, w * .8, h * .8, .1, -30, 4) + bow(*at(.9), 62, 7 + 3 * L, w * .7, h * .8, .1, 46, 4) + bow(*at(.45), 150, 5 + 2 * L, w * .4, h * .6, .1, -20, 3)
        sc.put(Cell(under_(flame(P, t, 9, 'WWsor', 1.15, (-.8, -2.4), 2.4, 0), 'w'), True), x, y, shadow=False, z=4)
    c.each.append(d)
def laid(c, x, y, r, life=70, seed=4):               # the grass under it: burnt to a torn star, sods at its rim, blades flat and pointing away; the last coals in it die one by one
    t0 = c.t; px = {}; ember = {}; c.until = max(getattr(c, 'until', 0), t0 + life)
    for a in range(-fl(r * 1.5), fl(r * 1.5) + 1):
        for b in range(-fl(r * .6), fl(r * .6) + 1):
            an = math.atan2(b * 2.5, a); d = math.hypot(a, b * 2.5) / r; u = (an / math.tau + .5) * 17; i = math.floor(u); ray = lerp(noise2(i % 17, 5, seed), noise2((i + 1) % 17, 5, seed), abs((u - i) * 2 - 1)); edge = .4 + 1.15 * ray ** 1.6 + .25 * (soft(a, b, seed) - .5)
            if soft(a * 1.2, b * 1.7, 21) > .5 + .5 * (1 - d / max(.1, edge)) + .1: continue
            if d < edge * .4: px[a, b] = 'k' if soft(a, b, 3) > .4 else 'w'
            elif d < edge * .85: px[a, b] = 'w'
            elif d < edge * 1.3 and noise2(fl(an * 9), fl(d * 5), seed) > .55: px[a, b] = 'g'
            if edge * .2 < d < edge * .75 and soft(a * 1.1, b * 1.3, 11) > .72: ember[a, b] = noise2(a // 2, b, 5)
    def d(sc, t):
        k = (t - t0) / life
        if k >= 1: return
        sc.flat(Cell({**{q: v for q, v in px.items() if k < .65 or noise2(*q, seed) > (k - .65) / .35}, **{q: 's' if k < .12 else 'o' if k < v * .4 else 'r' for q, v in ember.items() if k < .2 + v * .45}}), x, y)
    c.each.append(d)

# the coat ---------------------------------------------------------------------------------------------------------------------------------------------------
def coat(sil, t, stage, long, v=6., seed=6, head=None):
    """sil: his px (facing right). fire lies on him as a second skin and runs off behind: 1 on the head only, 2 to the wings, 3 all of him. -> behind, before. the ropes of the tail are unlike and torn, dark between"""
    xs = [p[0] for p in sil]; x1, x0 = max(xs), min(xs); reach = {1: x1 - 15, 2: x1 - 34, 3: x0 - 1}[stage]; on = {p for p in sil if p[0] >= reach + 4 * (noise2(p[1], t // 2, 3) - .5)}; P = []
    rim = [p for p in on if (p[0], p[1] - 1) not in sil or (p[0] - 1, p[1]) not in sil or (p[0] + 1, p[1]) not in sil]
    for p in rim:
        n = noise2(p[0] // 3, p[1] // 3, seed + t // 4)
        if (p[0] + p[1] * 2) % 4 == 0: P += bow(p[0] + 1, p[1], 158 - 30 * n + (24 if (p[0], p[1] + 1) not in sil else 0), 5 + 13 * n ** 2 * (.7 + .3 * stage), 2.4 + .5 * (stage == 3), 1.08, .1, 40 * n, 3, .4)
    ys = [p[1] for p in on]; top, low = min(ys), max(ys); tx = reach + (3 if stage < 3 else 8)
    for i, (at, w, l, wave) in enumerate(((.42, 6.4, 1, 3.4), (.78, 4.4, .66, 4.4), (.08, 3.6, .5, 3), (.98, 2.6, .34, 2))[:1 + stage]):
        y = lerp(top, low, at); n = 16; L_ = long * l; w *= (.62, .8, 1)[stage - 1]
        q = lambda k: (tx - L_ * k, y - 5 * k + (wave * k ** .6 * 1.6) * math.sin(k * 11 * l + i * 2 + t * .75) + (at - .45) * 9 * k); fat = lambda k: max(.4, w * (1 - k) ** .8 * (.62 + .5 * math.sin(k * 21 * l - t * 1.3 + i * 2)))
        for j in range(n): a, b = j / n, (j + 1) / n; P.append((*q(a), fat(a), 1.05 - .72 * a ** .7, *q(b), fat(b), 1.05 - .72 * b ** .7))
        for m in range(3 + 2 * stage):               # tongues that leave the rope upward and are combed back
            k = ((m + noise2(m, i, 4)) / (3 + 2 * stage) + t * .05) % 1; P += bow(*q(k), 150 - 20 * noise2(m, i, 9), (7 + 10 * noise2(m, i, 2)) * (1 - k * .5), fat(k) * .7 + .6, .85 - .5 * k, .1, 44, 3, .4)
    fire = under_(flame(P, t, seed, ('Wsorr', 'WWsor', 'WWsor')[stage - 1], .75, (-v * .8, .4), 2.6, None, .14), 'w')
    glow = {p: ('W' if (p[0] + 1, p[1]) not in sil or (p[0], p[1] - 1) not in sil else 's') for p in rim if ((p[0], p[1] - 1) not in sil or (p[0] + 1, p[1]) not in sil) and noise2(p[0], p[1] + t, 3) > .22}
    return fire, glow
class Lane:
    """what he flew over: scorched patches of unequal length, whole grass between them, burnt deepest where each begins; only some still burn. they die from where he came from"""
    def __init__(s, c, y, L, life=52): s.c, s.y, s.L, s.life, s.X, s.F, s.Y = c, y, L, life, {}, [], {}; c.each.append(s._draw)
    def patch(s, a):                                 # which patch a px of the way is in: its number, how far along it, its length; None between them
        n = a // 46; x0 = n * 46
        for i, (at, l) in enumerate(((0, 40),) if s.L == 3 else ((2, 26), (31, 11)) if n % 2 else ((0, 32),)):
            at += fl(4 * noise2(n, i, 3)); l += fl(5 * noise2(n, i, 6)) - 2
            if at <= a - x0 < at + l: return n * 2 + i, (a - x0 - at) / l, l
    def to(s, x, y=None):
        for a in range(fl(min(max(s.X, default=x), x)), fl(x) + 1):
            if a in s.X: continue
            s.X[a] = s.c.t; s.Y[a] = (s.y if y is None else y) - s.y; p = s.patch(a)
            if p and p[2] > 14 and (a % (5 - (s.L > 2)) == 0) and .06 < p[1] < (.75, .75, .75, .94)[s.L]: s.F.append((a, s.Y[a] - 1 + (noise2(a, 4, 1) - .5) * (4 + 2 * s.L), 3 + (4 + 3.2 * s.L) * (1.7 if s.L > 2 else 1) * (1 - p[1]) * (.5 + .6 * noise2(a, 1, 7)), s.c.t, noise2(a, 2, 6)))
        s.c.until = max(getattr(s.c, 'until', 0), s.c.t + s.life + 6)
    def _draw(s, sc, t):
        px = {}
        for a, t0 in s.X.items():
            k = (t - t0) / s.life; p = s.patch(a)
            if k >= 1 or not p: continue
            n, u, l = p; fat = (2.2 + .5 * s.L) * (.6 + l / 50) * min(1, u * l / 5 + .35) * min(1, (1 - u) * l / 5 + .3) * (.45 + 1.1 * soft(a * .3, n, 8)); up, low = fat * (.6 + .9 * soft(a * .5, n, 3)), fat * (.6 + .9 * soft(a * .5, n + 30, 3)); off = fl(3 * (noise2(n, 5, 2) - .5))
            for b in range(-fl(up), fl(low) + 1):
                if k > .6 and noise2(a, b, 4) < (k - .6) / .4 or min(u, 1 - u) * l < 5 and noise2(a // 2, b, 6) > .62: continue
                e = soft(a * .8, b * 1.4, 12); px[a, b + off + fl(s.Y[a])] = 'g' if b in (-fl(up), fl(low)) and (u > .6 or e < .5) else ('s' if k < .1 else 'o' if k < .3 else 'r') if e > (.7 if s.L < 3 else .8) and k < (.5 if s.L < 3 else .3) * e + .1 else 'k' if abs(b) < fat * .5 and u < .6 else 'w'
        sc.flat(Cell(px), 0, s.y)
        for x, b, h, t0, n in s.F:
            k = (t - t0) / (s.life * (.55 + .4 * n))
            if k >= 1: continue
            H_ = h * min(1, (t - t0 + 1) / 4) * (1 - k ** 3) * (.8 + .3 * math.sin(t * .8 + x)); w = 1.4 + h * .16
            sc.put(Cell(flame(bow(0, 0, 96 + 14 * math.sin(t * .4 + x), H_, w * (1 - k * .4), 1.1 - .4 * k, .25, 24 * math.sin(t * .3 + x * 2), 3), t, fl(x), 'Wsorr' if s.L < 3 else 'WWsor', .6, (0, 1.4), 2, 0), True), x, s.y + b, shadow=False, z=.2 + b * .01)
