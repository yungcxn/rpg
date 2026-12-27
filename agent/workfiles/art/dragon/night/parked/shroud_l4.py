"""shroud_l4: The Burning Hem. blue fire eats at his cloak and never gets further: a bite of it wanders along the hem for ever, the cloth burns away before it and grows again behind it. the outline of the hem is the glowing line, above it a torn band of char, above that wine, red only high up: blue and red never touch
1 it smoulders here and there, one low tongue; 2 the line all along, low flames, ash behind him; 3 a second bite, bays burnt out of the open hem, flames that stand up along both wings as he opens, sparks torn off"""
from night import *
import shroud
COATS = ('black', 'red', 'white')
PALE = 'white', 'pink', 'red'
BAYS = ((.4, .05, 4), (.88, .05, 4))      # burnt out of the open hem: u, half its width, px deep
def round_(a): return abs((a + .5) % 1 - .5)
def bites(u, q):
    """1 where the fire eats now, 0 where the cloth is whole"""
    return max(max(0, 1 - round_(u * .8 - q.t / LOOP - k) / .1) for k in ((0,) if q.lv < 3 else (0, .5)))
def hem(u, q, far):
    e = bites(u + .3 * far, q); return shroud.worn(u, q) * mix(.35, .9, q.open) + (1.2, 2, 2.8)[q.lv - 1] * e * (2 - e) + mix(.2, .9, q.open) * abs(math.sin(u * 23 + 1)) + (sum(d * math.sqrt(max(0, 1 - ((u - a) / w) ** 2)) for a, w, d in BAYS) * ease(q.open, .3, .8) if q.lv > 2 else 0)
def heat(u, q): return .5 + .32 * math.sin(2 * math.pi * (u * 3 - q.t / 32)) + .18 * math.sin(2 * math.pi * (u * 7 + q.t / 24)) + .5 * bites(u, q)
def cloth(p, q):
    lv = q.lv; pale = q.coat in PALE; lapel = p.d == 9 and p.u == 0 and p.light == 0 and p.wide == 3; o = clamp((p.open - .25) * 2); rest = p.open < .3
    if lapel or p.panel == 0 and p.wide == 4 and p.light == p.across and p.open == q.open and not q.side and p.d == round(p.d): return {'r': 'r', 'w': 'w'}.get(p.c, p.c)
    ch = (mix((1.6, 2.6, 3.4)[lv - 1], (2, 3.2, 4.2)[lv - 1], o) + (1.4 * (1 - o) if pale and lv > 1 else 0)) * (.7 + .75 * soft(p.u * 60 + 5, 3 * p.far, 4))
    if p.d < 1: return '1'
    if p.d < ch: return 'k'
    if rest:
        if p.far: return 'k' if p.c in 'CDrw' else p.c
        red = (p.v - .22) / .78; k = min((abs(p.u - at_ - .04 * (1 - red)) / (w * max(red, .01) ** .4) for at_, w in FOLDS[q.side][lv - 1]), default=9) if red > 0 else 9          # one or two whole folds of the lining, never bits
        glow = (3, 5, 6.5)[lv - 1] * (.75 + .3 * heat(p.u, q))
        if p.d < ch + glow and k > 1: return 'H' if p.light < .26 else 'n' if p.light < .6 else 'k'          # his fire lights the folds over it
        if k < 1: return 'w' if k > .7 and p.light > .5 or p.d < ch + 1.5 else 'r'
        c = p.c if p.c in 'ABCD' else 'D'; return 'i' if c == 'D' and q.coat == 'red' else c          # red shade beside the red folds is noise
    if p.inside: return 'w' if p.d < ch + 1 + 1.4 * o or p.c == 'w' else p.c
    return 'w' if pale and p.d < ch + 1.1 else p.c
FOLDS = {True: (((.55, .16),), ((.5, .15),), ((.36, .14), (.74, .13))), False: ((), (), ())}
def tongue(L, x, y, deg, ln, r, t, seed):
    """one flame, rooted broad in the hem, bent, its tip licks; three tones into the three dicts L, so that neighbours run into one fire"""
    a = math.radians(deg + 8 * math.sin(2 * math.pi * (t / 24 + seed * .37))); ux, uy = math.cos(a), -math.sin(a); s = math.sin(2 * math.pi * (t / 16 + seed * .29)) * min(1.5, ln * .14)
    for o, up, k in zip(L, (1, .62, .36), (1, .66, .34)):
        n = ln * up
        if r * k < .5: continue
        for p in tube([(x - ux, y - uy, r * k), (x + ux * n * .35 - uy * s, y + uy * n * .35 + ux * s, r * k * .85), (x + ux * n * .7 + uy * s, y + uy * n * .7 - ux * s, r * k * .5), (x + ux * n, y + uy * n, .3)], 'HH', n=5): o[p] = 1
def fringe(q, way, sd):
    """the low living line along the folded hem: {x: (its foot, how high)}; tongues that stand still and breathe, one low sheet under them"""
    foot = {}; at_ = {}
    for u, x, y in way:
        if y >= foot.get(x, -99): foot[x] = y; at_[x] = u
    if not foot: return {}
    xs = sorted(foot); lv = q.lv; step = (4.5, 5.5, 6)[lv - 1]; n = max(2, round((xs[-1] - xs[0]) / step)); out = {}; peak = []
    for i in range(n + 1):
        x = mix(xs[0], xs[-1], i / n); u = at_[min(xs, key=lambda v: abs(v - x))]; z = .5 + .5 * math.sin(2 * math.pi * (q.t / 32 + i * .39 + sd * .2)); z = .65 * z + .35 * (.5 + .5 * math.sin(2 * math.pi * (q.t / 16 + i * .23)))
        peak.append((x + .9 * math.sin(2 * math.pi * (q.t / 24 + i * .31)), (4, 4.6, 6.4)[lv - 1] * (.35 + .95 * z) * (1 + .5 * bites(u, q)) * (1 + (.55 if lv > 1 else .2) * u ** 3)))
    for x in range(xs[0] - 1, xs[-1] + 2):
        f = foot.get(x) or foot.get(x + 1) or foot.get(x - 1) or max(foot.values()); out[x] = f, max([(.4, .9, 1.6)[lv - 1]] + [h * max(0, 1 - (abs(x - c) / (step * .56)) ** .9) for c, h in peak])
    return out
def groups(q, P):
    """the hem as ways: near and far wing, or left and right"""
    g = {}
    for x, y, u, far in P.hem: g.setdefault(('far' if far else 'near') if q.side else (x < 0), []).append((u, x, y))
    return {k: sorted(v) for k, v in g.items()}
def place(way, u):
    n = [(x, y) for v, x, y in way if abs(v - u) < .025] or [min((abs(v - u), x, y) for v, x, y in way)[1:]]; return sum(p[0] for p in n) / len(n), sum(p[1] for p in n) / len(n)
def outward(way, u, wx, wy):
    """the way the fire is blown: off the edge, away from the wrist, and up"""
    x, y = place(way, u); d = math.hypot(x - wx, y - wy) or 1; return x, y, math.degrees(math.atan2(-(y - wy) / d + 1.1, (x - wx) / d))
ROOTS = {1: ((.12, 0), (.37, 0), (.5, 1), (.75, 1), (.99, 1)), 2: ((.1, 0), (.25, 1), (.38, 0), (.5, 1), (.63, 0), (.75, 1), (.88, 0), (.99, 1)), 3: ((.06, 0), (.15, 0), (.25, 1), (.34, 0), (.42, 0), (.5, 1), (.59, 0), (.67, 0), (.75, 1), (.84, 0), (.92, 0), (.99, 1))}          # where the open hem's flames stand, 1 on a finger's end
def after(px, q, P):
    mass = set(px); lv = q.lv; hot = {(x, y): u for x, y, u, far in P.hem}; line_ = {}; o = clamp((q.open - .2) * 1.6); burnt = {k for k, c in px.items() if c == '1'}
    for (x, y), c in list(px.items()):
        if c != '1': continue
        px[x, y] = 'k'; h = heat(hot.get((x, y), 0), q); g = 'G' if h > .75 else 'H'
        for e in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)) if o > .1 else ():
            if px.get(e) == 'k' and e not in hot: line_[e] = g if e not in line_ or g == 'G' else line_[e]
    px.update(line_); q.fire = {}; q.mass = mass; way = groups(q, P); wrist = getattr(P, 'wrist', (0, -20)); gust = bump(q.t, 36, 42, 46, 58); low = 1 - clamp((o - .05) * 4)
    if low > 0:
        for name, w in way.items():
            if name == 'far': continue
            line = fringe(q, w, name is True); ends = min(line, default=0), max(line, default=0)
            for x, (f, h) in line.items():
                h *= low * (.7 if x in ends else 1)
                for j in range(round(h) + 1):
                    k = x, round(f) - j; c = 'H' if x in ends else 'F' if h > (4, 5, 5)[lv - 1] and j < (h - 3.6) * .9 else 'G' if h > 2.4 and j < h - 1.3 else 'H'
                    if k[1] > 1: continue
                    if k not in mass: q.fire[k] = c
                    elif px[k] != 'W' or j <= 1: px[k] = c
                k = x, round(f) - round(h) - 1
                if k in mass and k[1] < 0: px[k] = 'k'          # a dark line keeps the fire off the lit folds
    if o > .1:
        L = {}, {}, {}
        for name, w in way.items():
            wx, wy = wrist if name in ('near', True) else (wrist[0] + 9, wrist[1] - 2) if q.side else (-1 - wrist[0], wrist[1]); sd = 3 * (name in ('far', False))
            for i, (u, big) in enumerate(ROOTS[lv]):
                if name == 'far' and not big and i % 2: continue
                x, y, deg = outward(w, u, wx, wy); beat = .82 + .18 * math.sin(2 * math.pi * (q.t / 12 + i * .38)) + .12 * math.sin(2 * math.pi * (q.t / 32 + i * .21))
                ln = (4, 6.5, 8)[lv - 1] * (.55 + .35 * u + big * (.25 + .45 * u) + .3 * bites(u, q)) * (1 + .3 * gust) * beat * o; tongue(L, x, y, deg, ln, (1.1, 1.6, 2)[lv - 1] * (.85 + .4 * big), q.t, i + sd)
        fire = {}; [fire.update(dict.fromkeys(l, c)) for l, c in zip(L, 'HGF')]
        for k, v in fire.items():
            if k not in mass: q.fire[k] = v
            elif k in line_ or k in burnt: px[k] = v
PAST = {}
def past(q, t):
    """where his hem was at frame t"""
    k = q.lv, q.side, q.w, t % LOOP
    if k not in PAST:
        p = shroud.at(q, t); p.edge = {}; P = types.SimpleNamespace(hem=[]); (shroud.wyvern if q.w else shroud.four)({}, p, P); up = shroud.lift(p); PAST[k] = {n: [(u, x, y - up) for u, x, y in w] for n, w in groups(p, P).items()}
    return PAST[k]
def born(q, at_, seed, low=False):
    w = past(q, at_); n = sorted(w, key=str); return *place(w[n[seed % len(n)] if q.side and seed % 3 else n[-1 if q.side else seed % len(n)]], .04 + .3 * noise(seed, 21) if low else .12 + .8 * noise(seed, 21)), (-1 if q.side else (-1 if n[seed % len(n)] is True else 1))
ASH = {1: ((50, 2),), 2: ((8, 1), (47, 3)), 3: ((8, 1), (43, 4), (52, 7))}
SPARKS = {1: (), 2: ((41, 1), (43, 2), (47, 3), (53, 4)), 3: ((40, 1), (41, 2), (42, 3), (44, 4), (46, 5), (49, 6), (53, 7), (20, 11), (90, 12))}
FLAKE = ({(0, 0), (1, 0), (0, 1), (1, 1), (2, 0), (2, 1), (1, 2)}, {(0, 0), (1, 0), (2, 0), (1, 1), (2, 1), (3, 1)}, {(0, 0), (1, 0), (1, 1), (2, 1), (2, 2), (1, 2)}, {(0, 0), (1, 1), (0, 1), (1, 0), (2, 1), (0, 2)})
def over(put_, q):
    up = shroud.lift(q)
    def put(px, x, y, h=0):
        """what flies never lies on him"""
        px = {(a, b): c for (a, b), c in px.items() if (x + a, y + b - h + up) not in q.mass}
        if len(px) > 2: put_(px, x, y, h)
    q.fire and put_({(x, y - 2): c for (x, y), c in q.fire.items() if y - up < 3}, 0, 2, up)
    def ash(age, s):
        """a flake of burnt cloth: torn off glowing, lifted a little, turns, sinks beside him, lies and is gone"""
        at_ = (q.t - age) % LOOP; x, y, m = born(q, at_, s, 34 < at_ < 84); lift0 = 1.1 + .4 * noise(s, 3); H0 = -y; fall = lambda a: H0 + lift0 * (1 - .9 ** a) / .1 * .7 - .034 * a * a; h = max(0, fall(age)); lies = h <= 0; down = next((a for a in range(4, 60) if fall(a) <= 0), 60); x += m * (.28 * min(age, down) + 2 * math.sin(min(age, down) * .2 + s) - 2 * math.sin(s))
        if age > down + 6: return
        f = FLAKE[(age // 6 + s) % 4] if not lies else {(0, 0), (1, 0), (2, 0), (1, -1)}; f = sorted(f, key=lambda k: (k[0] * m, -k[1]))
        put({k: ('G' if i < 2 else 'H') if age < 8 else 'H' if i < (3 if age < 16 else 2) and not lies else 'k' for i, k in enumerate(f)}, round(x), 1, round(h) + 1)
    def spark(age, s):
        at_ = (q.t - age) % LOOP; x, y, m = born(q, at_, s); vx = m * (.5 + .9 * noise(s, 5)); go = (1 - .9 ** age) / .1; x += vx * go; h = -y + (1. + .5 * noise(s, 6)) * go; c = 'FG' if age < 5 else 'GH' if age < 12 else 'HH'
        if age < 12: put({(0, 0): c[0], (-m, 1): c[1], (0, 1): c[1]}, round(x), 1, round(h) + 1)
        else: put({(0, 0): 'H', (0, 1): 'H'}, round(x), 1, round(h) + 1)
    bits(q, ASH[q.lv], 44, ash); bits(q, SPARKS[q.lv], 18, spark)
