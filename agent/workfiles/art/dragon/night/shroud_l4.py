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
    deep = {1: 6, 2: 10, 3: 14}[lv]; half_ = min(.5, max(.3, 1.6 / max(p.wide, 1)))
    if rest and p.wide > 2 and p.c in 'ABCDirw':
        k = 1 - abs(p.light - .68) / half_
        if p.d < deep * k: return 'r' if k > .45 and p.d > ch + 1.6 and not p.far else 'w'
        if p.inside or p.c in 'rw': return 'w'
    if p.inside: return 'w' if p.d < ch + 1 + 1.4 * o or p.c == 'w' else p.c
    return 'w' if pale and p.d < ch + 1.1 else p.c
def tongue(o, x, y, deg, ln, r, t, seed):
    """one flame, its foot at x y: a belly, a tip that licks; three tones"""
    a = math.radians(deg + 9 * math.sin(t * .55 + seed * 2.1)); ux, uy = math.cos(a), -math.sin(a); s = math.sin(t * .8 + seed * 1.7) * min(1.6, ln * .16)
    for up, k, c in ((1, 1, 'H'), (.7, .62, 'G'), (.42, .34, 'F')):
        if k * r < .5: continue
        o.update({p: c for p in tube([(x, y, r * k * .8), (x + ux * ln * up * .4 - uy * s, y + uy * ln * up * .4 + ux * s, r * k), (x + ux * ln * up * .75 + uy * s, y + uy * ln * up * .75 - ux * s, r * k * .55), (x + ux * ln * up, y + uy * ln * up, .3)], 'HH', n=5)})
def small(o, x, y, ln, r, t, seed, back):
    """a low flame before the cloth: broad at its foot, a leaning point"""
    n = round(ln)
    for j in range(n + 1):
        v = j / max(1, n); w = r * (.72 + .5 * v if v < .25 else (1 - v) ** .75 * 1.05); m = -back * 1.6 * v * v + 1.1 * v * math.sin(t * .52 + seed * 2.1 - v * 2.2)
        for i in range(-4, 5):
            d = abs(i - m)
            if d <= w: o[round(x) + i, round(y) - j] = 'F' if n > 4 and v < .42 and d <= w * .36 else 'G' if v < .72 and d <= w * .66 else 'H'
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
N = {1: 2, 2: 6, 3: 7}
def after(px, q, P):
    mass = set(px); lv = q.lv; hot = {(x, y): u for x, y, u, far in P.hem}; far_ = {(x, y): far for x, y, u, far in P.hem}; line_ = {}; o = clamp((q.open - .2) * 1.6)
    for (x, y), c in list(px.items()):
        if c != '1': continue
        px[x, y] = 'k'; h = heat(hot.get((x, y), 0), q); g = 'F' if h > 1.02 else 'G' if h > .5 else 'H' if lv > 1 or h > .32 else 'k'
        for e in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)) if o > .1 else ((x, y + 1),):
            if px.get(e) == 'k' and e not in hot and not (o <= .1 and q.side and far_.get((x, y))): line_[e] = g if e not in line_ or g == 'F' else line_[e]
    px.update(line_); q.fire = {}; q.mass = mass; way = groups(q, P); wrist = getattr(P, 'wrist', (0, -20)); gust = bump(q.t, 36, 42, 46, 58)
    for name, w in way.items():
        wx, wy = wrist if name in ('near', True) else (wrist[0] + 9, wrist[1] - 2) if q.side else (-1 - wrist[0], wrist[1])
        foot = max(y for _, _, y in w)
        for i in range(N[lv]):
            u = (i + .5) / N[lv] if o > .15 else ((.45, .8), (.28, .5, .55, .7, .9, .95), (.2, .3, .42, .5, .64, .8, .95))[lv - 1][i]; b = bites(u, q); x, y, deg = outward(w, u, wx, wy); beat = .78 + .22 * math.sin(q.t * 2 * math.pi / 12 + i * 2.4 + (name in ('far', False)) * 1.3)
            low = (4.4, 6, 8)[lv - 1] * max(.7 * b, .74 + .26 * math.sin(2 * math.pi * (q.t / 48 + i * .37)) if name != 'far' and i % 2 == 0 else 0); high = (5, 10, 15)[lv - 1] * (.62 + .5 * noise(i, 9)) * (1 + .35 * gust); ln = mix(low, high, o) * beat
            last = i >= N[lv] - 2 and lv > 1 and name != 'far'
            if last and o < .15: ln *= 1.45                                                # the end of the train burns highest
            if ln < 2.6: continue
            f = {}; sd = i + 3 * (name in ('far', False))
            if o < .15:
                if y > foot - 6: small(f, x, y, ln, (1.5, 2, 2.5)[lv - 1] * min(1, .5 + ln / 12), q.t, sd, (1 + last) if q.side else (1.2 if name is True else -1.2) * last)
            else: tongue(f, x, y, mix(100 if q.side else 90, deg, o), ln, mix((1.2, 1.4, 1.7)[lv - 1], (1.5, 2.2, 3.1)[lv - 1], o), q.t, sd)
            for (a, c), v in f.items():
                if (a, c) not in mass: q.fire[a, c] = v
                elif o < .3 and name in ('near', True, False) and px[a, c] != 'W' or (a, c) in line_: px[a, c] = v
PAST = {}
def past(q, t):
    """where his hem was at frame t"""
    k = q.lv, q.side, q.w, t % LOOP
    if k not in PAST:
        p = shroud.at(q, t); p.edge = {}; P = types.SimpleNamespace(hem=[]); (shroud.wyvern if q.w else shroud.four)({}, p, P); up = shroud.lift(p); PAST[k] = {n: [(u, x, y - up) for u, x, y in w] for n, w in groups(p, P).items()}
    return PAST[k]
def born(q, at_, seed):
    w = past(q, at_); n = sorted(w, key=str); return *place(w[n[seed % len(n)] if q.side and seed % 3 else n[-1 if q.side else seed % len(n)]], .12 + .8 * noise(seed, 21)), (-1 if q.side else (-1 if n[seed % len(n)] is True else 1))
ASH = {1: ((8, 1), (52, 2), (70, 3)), 2: ((4, 1), (28, 2), (44, 3), (54, 5), (66, 6), (82, 7)), 3: ((4, 1), (20, 2), (40, 4), (45, 5), (50, 6), (56, 7), (63, 9), (72, 10), (85, 11))}
SPARKS = {1: (), 2: ((41, 1), (43, 2), (47, 3), (53, 4), (61, 5)), 3: ((40, 1), (41, 2), (42, 3), (44, 4), (46, 5), (49, 6), (53, 7), (57, 8), (61, 9), (65, 10), (20, 11), (90, 12))}
FLAKE = ({(0, 0), (1, 0), (0, 1), (1, 1), (2, 0), (2, 1), (1, 2)}, {(0, 0), (1, 0), (2, 0), (1, 1), (2, 1), (3, 1)}, {(0, 0), (1, 0), (1, 1), (2, 1), (2, 2), (1, 2)}, {(0, 0), (1, 1), (0, 1), (1, 0), (2, 1), (0, 2)})
def over(put_, q):
    up = shroud.lift(q)
    def put(px, x, y, h=0):
        """what flies never lies on him"""
        px = {(a, b): c for (a, b), c in px.items() if (x + a, y + b - h + up) not in q.mass}
        if len(px) > 1: put_(px, x, y, h)
    q.fire and put_({(x, y - 2): c for (x, y), c in q.fire.items() if y - up < 3}, 0, 2, up)
    def ash(age, s):
        at_ = (q.t - age) % LOOP; x, y, m = born(q, at_, s); go = (1 - .94 ** age) / .06; h = -y + .72 * go + .1 * age; x += m * (.3 * age + 1.6 * math.sin(age * .22 + s)); c = 'H' if age < 7 else 'k'
        if h < 0: return
        f = FLAKE[(age // 5 + s) % 4] if age < 18 else ({(0, 0), (1, 0), (0, 1), (1, 1)}, {(0, 0), (1, 0), (1, 1)})[(age // 6 + s) % 2]; put({k: c if i > 1 or age > 20 else 'G' if age < 12 else 'H' for i, k in enumerate(sorted(f))}, round(x), 1, round(h) + 1)
    def spark(age, s):
        at_ = (q.t - age) % LOOP; x, y, m = born(q, at_, s); vx = m * (.5 + .9 * noise(s, 5)); go = (1 - .9 ** age) / .1; x += vx * go; h = -y + (1. + .5 * noise(s, 6)) * go; c = 'FG' if age < 5 else 'GH' if age < 12 else 'HH'
        if age < 12: put({(0, 0): c[0], (-m, 1): c[1], (0, 1): c[1]}, round(x), 1, round(h) + 1)
        else: put({(0, 0): 'H', (0, 1): 'H'}, round(x), 1, round(h) + 1)
    bits(q, ASH[q.lv], 33, ash); bits(q, SPARKS[q.lv], 18, spark)
