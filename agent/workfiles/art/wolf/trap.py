# trap.py: the Iron Jaw, the leg trap he tore out of the ground: a Wound Up, b Set in the Grass, c It Bites Him (scratch/wolf/trap/page.txt)
from scene import *
import keys, collections
def film(c, g):                                      # as long as its script runs, to the frame
    end = []
    def whole(): yield from g; end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=420); c.sc._close(); return c.sc.frames[:end[0] if end else 420]
unit = lambda v: v / (np.linalg.norm(v) + 1e-9)
import numpy as np
UP = V(0, 0, 1)
# a level's jaw. R how far the bows reach, W half their width, r their thickness; ramps dark mid light; teeth: (places on the bow, length)
LV = {1: dict(R=9.5, W=4.6, r=.95, bow='wuo', edge='uos', tooth='yWW', teeth=[(t, 2.6) for t in (38, 74, 108, 144)], cuff='wuo', off=2.0),
      2: dict(R=13, W=6.6, r=1.2, bow='byW', edge='byW', tooth='yWW', teeth=[(t, 3.4 if j % 2 else 2.4) for j, t in enumerate((24, 46, 68, 90, 112, 134, 156))], cuff='kny', off=2.4),
      3: dict(R=20, W=9.6, r=1.8, bow='knp', edge='npi', tooth='eWW', teeth=[(t, L) for t, L in ((28, 4.6), (52, 6.4), (78, 7.6), (102, 7.6), (128, 6.4), (152, 4.6))], cuff='knp', off=2.8)}
def geo(o, d, lv, op, big=1, roll=5, wide=34):       # the jaw in 3d from its hinge o along d: [(a, b, ra, rb, ramp, kind)]; op 0 shut to 1 wide
    L = LV[lv]; d = unit(np.array(d, float)); a = np.cross(d, UP); a = unit(a) if np.linalg.norm(a) > .15 else V(1, 0, 0); n = np.cross(a, d); q = math.radians(roll); a, n = a * math.cos(q) + n * math.sin(q), n * math.cos(q) - a * math.sin(q)
    out = []; R, W = L['R'] * big, L['W'] * (1 + (big - 1) * .6); th = math.radians(11 + wide * op); fat = min(1.35, .45 + .55 * big); B = (1.7, 2.7, 4.4)[lv - 1] * (1 - .4 * op) * big
    for s in (1, -1):
        e = d * math.cos(th) + n * s * math.sin(th); shut = d * math.sin(th) - n * s * math.cos(th)
        at = lambda t: o + a * W * math.copysign(abs(math.cos(math.radians(t))) ** .8, math.cos(math.radians(t))) + e * R * math.sin(math.radians(t)) ** .85 - shut * B * math.sin(math.pi * math.sin(math.radians(t)) ** .85)
        ts = range(0, 181, 15)
        for t0, t1 in zip(ts, ts[1:]): out.append((at(t0), at(t1), L['r'] * fat, L['r'] * fat, L['bow'], 'bow'))
        for j, (t, l) in enumerate(L['teeth']):
            p = at(t + (5 if s < 0 else -5)); l = l * (.6 + .4 * big); tip = p + shut * l + (e * -.25 * l if lv == 3 else 0); out.append((p, tip, (.8 if lv < 3 else 1.15) * fat, .3, 'rrW' if lv == 2 and j in (1, 4, 5) else L['tooth'], 'tooth'))
        if lv == 2:                                  # the second row, short, outside the first
            for t in (35, 57, 79, 101, 123, 145): p = at(t); out.append((p, p + (e * 3.4 - shut * .6) * min(1, big), .8, .3, 'byy', 'tooth'))
        if lv == 3:                                  # thorns on the back of the bow
            for t in (40, 90, 140): p = at(t); out.append((p, p + (e * 3.4 - shut * 1.6) * min(1, big), 1.1 * fat, .3, 'kpi', 'bow'))
    for s in (1, -1):                                # hinges and springs
        h = o + a * W * s
        if lv == 1: out.append((h, h - d * 3.4, .9, .7, 'wuo', 'bow'))
        if lv == 2: g = min(1, big); b = h + (a * s * (1.6 + 1.8 * op) - d * 7) * g; out += [(h, b, 1.0, .8, 'nbW', 'bow'), (b, h - (d * 1.5 + a * s * 1.2) * g, .7, .7, 'nby', 'bow')]
        if lv == 3: out += [(h, h - (d * 5 - a * s * 2.4) * min(1, big), 1.9 * fat, .5, 'knp', 'bow'), (h, h, 2.0 * fat, 2.0 * fat, 'npi', 'bow')]
    out.append((o - a * W, o + a * W, .8 + .15 * lv, .8 + .15 * lv, L['cuff'], 'bow'))
    return out, a, n
def cast(parts, S, lit=0):                           # the parts drawn: {(x, y): (letter, how near)}
    px = {}
    for a, b, ra, rb, ramp, kind in parts:
        x0, y0, n0 = S(a); x1, y1, n1 = S(b); m = max(1, math.ceil(math.dist((x0, y0), (x1, y1)) * 1.6))
        for i in range(m + 1):
            k = i / m; x, y, n, r = lerp(x0, x1, k), lerp(y0, y1, k), lerp(n0, n1, k), lerp(ra, rb, k); q = math.ceil(r)
            for u in range(math.floor(x - q), math.floor(x + q) + 2):
                for v in range(math.floor(y - q), math.floor(y + q) + 2):
                    dx, dy = u - x, v - y; e = math.hypot(dx, dy)
                    if e > max(r, .55): continue
                    z = n + (.4 if kind == 'tooth' else 0) + r - e; w = (-dx * .5 - dy * .85) / max(r, .55)
                    if (u, v) not in px or px[u, v][1] < z: px[u, v] = (ramp[2 if w > .38 else 1 if w > -.35 else 0], z)
    return px
def merge(px, lay, dep, face=None):                  # the drawn thing laid over him with its own outline, hidden where he is nearer
    fz, mask = face or (99, ()); free = lambda q, z: not (q in mask and z < fz) and dep.get(q, -99) < z + 1.2
    new = {q: c for q, (c, z) in lay.items() if free(q, z)}
    for q, (c, z) in lay.items():
        if q not in new or c == 'k': continue
        for a, b in N4:
            p = (q[0] + a, q[1] + b)
            if p not in lay and free(p, z): new.setdefault(p, 'k')
    px.update({q: c for q, c in new.items() if q[1] <= 7}); return px
def gnashed(lay, o, d, lv, op, big, S, k, roll, wide=34):    # a bite's own smear: the ends of both bows and every tooth along their way from open to shut, torn at the old end
    tones = {1: 'uuoss', 2: 'bbyyW', 3: 'nppiW'}[lv]; L = LV[lv]; M = 30
    for j in range(M):
        t = j / (M - 1)
        if t < (k - 1) * .42: continue
        P_, _, _ = geo(o, d, lv, op * (1 - t ** .8), big, roll(op * (1 - t)), wide); n = 0
        for a, b, ra, rb, ramp, kind in P_:
            if kind == 'tooth' and ramp != 'byy':
                x, y, z = S(b); n += 1; q = (round(x), round(y))
                if noise2(n, j // 3, 5) > .35 + .6 * t: continue
                lay[q] = ('W' if t > .45 else tones[2], z - 2); lay.setdefault((q[0], q[1] + 1), (tones[3], z - 2.2))
            elif kind == 'bow' and ramp == L['bow'] and ra == P_[0][2] == rb:
                x, y, z = S(a); far = np.linalg.norm(a - o) / (L['R'] * big)
                if far < .8 or soft(round(x) + 40, round(y) + 40, 3) > .42 + t * .8: continue
                for q in ((0, 0), (1, 0), (0, 1), (1, 1)): lay[round(x) + q[0], round(y) + q[1]] = (tones[min(4, int(t * 5))], z - 3)
from beast import N4
class Links:                                         # a chain end that hangs from a place, falls and drags as a rope does
    def __init__(s, n, gap, tone): s.p = [[0., 0., 0.] for _ in range(n)]; s.o = None; s.gap, s.tone = gap, tone
    def step(s, x, y, up):
        if s.o is None: s.p = [[x - i, y, max(0, up - i * s.gap)] for i in range(len(s.p))]; s.o = [q[:] for q in s.p]
        for p, o in zip(s.p[1:], s.o[1:]):
            v = [(a - b) * .86 for a, b in zip(p, o)]; o[:] = p[:]; g = .5 if p[2] <= 0 else 1; p[0] += v[0] * g; p[1] += v[1] * g; p[2] = max(0, p[2] + v[2] - .5)
        s.p[0] = [x, y, up]
        for _ in range(5):
            for a, b in zip(s.p, s.p[1:]):
                d = [q - p for p, q in zip(a, b)]; l = math.sqrt(sum(q * q for q in d)) or 1; k = (l - s.gap) / l * (1 if a is s.p[0] else .5)
                for i in range(3):
                    b[i] -= d[i] * k
                    if a is not s.p[0]: a[i] += d[i] * k
                b[2] = max(0, b[2])
    def draw(s, sc, z=.6):
        x, y, _ = s.p[0]; px = {}
        for i, (a, b) in enumerate(zip(s.p, s.p[1:])):
            for j in range(3): t = j / 2; u, v = round(lerp(a[0], b[0], t) - x), round(lerp(a[1] - a[2], b[1] - b[2], t) - y); px[u, v] = s.tone[1 if (i + j) % 2 else 0]; px.setdefault((u + 1, v), s.tone[(i + 1) % 2]) if i % 2 else None
        sc.put(Cell(ink(px)), x, y, shadow=False, z=z)
REST = {1: P(rh=(5.6, 8.5, 4.6), rd=(0, 1, .1)), 2: P(rh=(5.6, 9, 7), rd=(0, 1, .02), tilt=-2), 3: P(rh=(5.4, 9, 10), rd=(0, 1, -.06), tilt=-5, chest=(0, -1, 0))}
class Jaw(Wolf):
    """the wolf with the iron jaw. open: how wide it stands (0..1), to: where its spring draws it, notch 0..3, big its size, on: worn, back: it bites his own
    arm (0..3 how deep; None: it is a mouth ahead of his fist), glow 0..3. one body a pose is cached; the jaw is laid on it live"""
    def __init__(s, c, x, y, level, dir='right', arm=True, back=None):
        super().__init__(c, x, y, level, dir, REST[level] if back is None else REST_C); s.open, s.vo, s.to, s.notch, s.big, s.on, s.back, s.glow, s.swell, s.breathes = .06, 0, .06, 0, 1, arm, back, 0, 0 if back is None else 1.0, True
        s.way, s.cut, s.mouthful, s.snapped = [], '', [], None; s.links = Links(8, 2.4, 'uo') if level == 1 else Links(4, 2.3, 'ny') if level == 2 else Links(9, 2.6, 'nb'); s.shut_ = 0; s.long = 3; s.tone = {1: 'Wyb', 2: 'Wyb', 3: 'Wip'}[level]; s.free = False; s.peak = 1.0; s.hang = 0
    lim = 128
    def go(s, dx, dy=0, *a, **k): return super().go(max(19, min(s.lim - 1, s.x + dx)) - s.x, dy, *a, **k)
    def raw(s):
        q = s.live(); now = (s.c.t, len(s.c.sc.frames), s.dir, q.key(), s.breath)
        if now != s.now:
            s.now = now; got, s.F = beast.cell(s.dir, s.level, q, s.breath, draw=_dep, cl=s.cl, key='trap' + str(s.cl)); s.body = dict(got); s.dep = s.body.pop('dep', {})
        return s.body
    def cell(s):
        px = dict(s.raw())
        if px:
            if s.swell: s.arm(px)
            if s.on: s.wear(px)
            for g in s.over: px.update(g(s))
        return Cell({q: s.tint.get(v, v) for q, v in px.items()} if s.tint else px, True)
    def S(s, p): return s.F.S(p)
    def aim(s):                                      # where the jaw points: along his fingers; bitten, back along his own arm
        d = s.live().rd or (0, 1, .16); d = V(-d[0], d[1], d[2])
        if s.back is not None: d = unit(s.F.re - s.F.rh)
        else:
            tip = s.F.rh[2] + unit(d)[2] * LV[s.level]['R'] * s.big; d = unit(d); low = 2.2 + s.open * 2.5
            if tip < low and s.F.rh[2] < 14: d = unit(V(d[0], d[1], (low - s.F.rh[2]) / LV[s.level]['R']))
        return d
    def roll(s): return 5 + 34 * min(1, s.open) if s.back is None else 5      # open it is turned to us: a mouth, not a post
    def root(s): return s.F.rh + (s.aim() * LV[s.level]['off'] if s.back is None else s.aim() * -1.5 + V(0, 0, .5))
    def parts(s):
        d = s.aim(); big = s.big * s.peak if s.back is None else BITES[s.level]; op = s.open if s.back is None else (.62, .4, .24, .1)[int(s.back)] + s.open * .5
        out, a, n = geo(s.root(), d, s.level, op, big, s.roll()); L = LV[s.level]
        if s.back is None:                           # the cuff that holds it to the forearm
            for k in (.25, .6): p = s.F.rh + (s.F.re - s.F.rh) * k; out.append((p, p + unit(s.F.re - s.F.rh) * .8, 2.6, 2.6, L['cuff'], 'bow'))
        out = [(V(p[0], p[1], max(p[2], .9)), V(q[0], q[1], max(q[2], .9)), *r) for p, q, *r in out]; return out
    def face(s):                                     # the px of his drawn head and how near it is
        P_ = s.live(); yaw = round((beast.YAW[s.dir] + P_.spin) % 360 / 5) * 5 % 360; view = 'front' if yaw < 30 or yaw > 330 else 'back' if 150 < yaw < 210 else 'side'; hx, hy, hz = s.S(s.F.head.c); H = beast.headpx(view, 2 if P_.jaw > .4 else 0, round(P_.pitch / 15) * 15); f = -1 if yaw > 180 and view == 'side' else 1
        return 99, {(math.floor(hx + .5) + x * f, math.floor(hy - .5) + y) for x, y in H}
    def wear(s, px):
        lay = cast(s.parts(), s.S); L = LV[s.level]; root = s.root(); x, y, z = s.S(root); under = {}
        if s.snapped is not None: s.gnash(under)
        if s.level == 3 and s.back is None:          # the plate glows, more the more it is wound
            a = s.S(root + s.aim() * (3 + s.open * 3)); g = 1.6 + s.open * 1.6 + s.glow * .8 + .5 * math.sin(s.c.t * .23)
            for u in range(-6, 7):
                for v in range(-6, 7):
                    r = math.hypot(u, v) + (soft(u + 20, v - s.c.t // 3, 4) - .5) * 2.2
                    if r < g: lay[round(a[0]) + u, round(a[1]) + v] = ('W' if r < g * .35 and s.glow else 'i' if r < g * .7 else 'p', z + 1.4)
        if under: merge(px, under, {}, None)
        if s.back is None and s.open < .4:           # the dark behind shut teeth
            P_, _, _ = geo(root, s.aim(), s.level, s.open, s.big * s.peak, s.roll()); U, D_ = [[p for p in P_[o:o + 12]] for o in (0, len(P_) // 2 - (1, 2, 2)[s.level - 1])]; D_ = [p for p in P_ if p[4] == L['bow'] and p[5] == 'bow' and p[2] == P_[0][2] == p[3]][12:24]
            for p, q in zip(U, D_):
                (x0, y0, z0), (x1, y1, z1) = (s.S(V(v[0], v[1], max(v[2], .9))) for v in (p[0], q[0]))
                for i in range(25):
                    X, Y = lerp(x0, x1, i / 24), lerp(y0, y1, i / 24)
                    for u in (0, 1): lay.setdefault((round(X) + u, round(Y)), ('k', min(z0, z1) - .5))
        low = max(q[1] for q in lay) - 5             # it lies on the ground, never in it
        merge(px, {(a, b - max(0, low)): v for (a, b), v in lay.items()}, s.dep, s.face())
    def gnash(s, lay): k, op = s.snapped; gnashed(lay, s.root(), s.aim(), s.level, op, s.big * s.peak, s.S, k, lambda q: 5 + 34 * q)
    def arm(s, px):                                  # his own arm, thicker and darker the deeper it bites him
        F = s.F; k = s.swell; b = (0, .5, 0, -.4)[s.c.t % 4] * (k > 2); r = 1.9 + .95 * k; ramp = {1: ('wwu', 'wwr', 'wrr', 'wro'), 2: ('knb', 'nwr', 'wrr', 'wro'), 3: ('nnb', 'npp', 'npi', 'pii')}[s.level][min(3, int(k))]
        d = unit(F.rh - F.re); lay = cast([(F.rs * .55 + F.re * .45, F.re, r * .7, r, ramp, 'arm'), (F.re, F.rh, r + b, r * 1.05 - b, ramp, 'arm'), (F.rh, F.rh + d * (.6 + .3 * k), r * 1.1, r * .9, ramp, 'arm')], s.S)
        if k >= 2:                                   # what stands out on it
            for i in range(9):
                t = i / 8; p = F.re * (1 - t) + F.rh * t; x, y, z = s.S(p); w = math.sin(t * 9 + s.c.t * .5) * r * .5; q = (round(x + w), round(y - r * .2 + (i % 2)))
                if q in lay: lay[q] = ('s' if s.level < 3 else 'W', lay[q][1])
        merge(px, lay, {q: v for q, v in s.dep.items() if v > s.S(F.rh)[2] + 4}, s.face())
        x, y, z = s.S(F.rh + d * (2 + .3 * k)); u, v = [(a - b) for a, b in zip(s.S(F.rh + d)[:2], s.S(F.rh)[:2])]; m = math.hypot(u, v) or 1; u, v = u / m, v / m; n = 3 + round(k); fz, mask = s.face()
        if m > .2:
            for o in (-2.4, 0, 2.4):
                for i in range(n + 1):
                    q = (round(x + u * i - v * o * (1 + .12 * k)), round(y + v * i + u * o * (1 + .12 * k)))
                    if (q in mask and z < fz) or q[1] > 1: continue
                    px[q] = 'W' if i < n else 'y'; [px.setdefault((q[0] + a, q[1] + b), 'k') for a, b in N4]
    def tip(s, k=1.0):                               # the end of the jaw, world x, y, height
        p = s.root() + (s.aim() * LV[s.level]['R'] * s.big * s.peak * k if s.back is None else unit(s.F.rh - s.F.re) * 6 * k); x, y, _ = s.S(p); return s.x + x, s.y, -y + s.lift
    def mid(s): return s.tip(.55)
    def tick(s):
        super().tick()
        if s.shut_ > 0: s.shut_ -= 1; s.open = .02; s.vo = 0
        else:
            to = s.to + (.05 * (1 + s.level * .5) * max(0, math.sin(s.c.t * .13)) if s.breathes and s.calm else 0); s.vo = s.vo * .62 + (to - s.open) * .34; s.open = max(0, min(1.05, s.open + s.vo))
        if s.snapped is not None: s.snapped = (s.snapped[0] + 1, s.snapped[1]) if s.snapped[0] < 3 else None
        s.big += ((1 + s.notch * (.05, .09, .12)[s.level - 1]) - s.big) * .3 if s.back is None else 0
        s.hang -= 1; s.peak += (1 - s.peak) * .34 if s.hang <= 0 else 0
        sh = s.S(s.F.rs); t = s.tip(); a, b = t[0] - s.x - sh[0], -(t[2] - s.lift) - sh[1]; s.way = s.way[-5:] + [(s.c.t, s.x + sh[0], s.y + sh[1] - s.lift, math.degrees(math.atan2(b, a)), math.hypot(a, b), bool(s.cut))]
        e = s.S(s.F.re * .5 + s.F.rh * .5); s.links.step(s.x + e[0], s.y + 1, max(0, -e[1] + s.lift)) if s.on else None
        for i, m in enumerate(list(s.mouthful)):     # what it holds hangs between its teeth
            n = len(s.mouthful); x, y, u = s.tip(.62 if n < 2 else .3 + .7 * i / (n - 1)); m.x, m.y, m.lift = x, s.y - .5 - i * .2, max(0, u - m.high + (0, 4, -2)[i % 3]); m.turn = (18, -24, 10)[i % 3] * s.f + 7 * math.sin(s.c.t * .9 + i); m.stunned = 20
        s.shed()
        for g in s.c.foes:                           # nobody stands in a big one
            if g.big and not g.hidden and abs(g.y - s.y) < 9 and abs(g.x - s.x) < 23 and abs(s.x - g.x) > .1: s.x = g.x + (23 if s.x > g.x else -23)
        s.x = max(18, min(s.lim, s.x))
    def shed(s, n=None):                             # what comes off it at rest and at work: a kind a level
        c, l = s.c, s.level; x, y, u = s.mid(); go = abs(s.vx) > .4 or s.cut
        if not s.on: return
        if l == 1 and (n or c.t % (7 if go else 19) == 0):
            for _ in range(n or 2): c.bit(x + random.uniform(-5, 5), y + random.uniform(0, 3), u + random.uniform(-2, 2), random.uniform(-.6, .6), .1, random.uniform(0, 1.1), .1, 34, 'oouw', shape=random.choice(('chip', 'shard', 'flake')), sway=.25, rest=16, glow=False)
        if l == 2 and (n or c.t % (6 if go else 26) == 0):
            h = s.root(); a, b, _ = s.S(h)
            for i in range(n or 3): c.bit(s.x + a, y + 1, -b + s.lift, random.uniform(-1.6, 1.6), 0, random.uniform(.6, 1.8), .16, 15, 'Wsso', streak=4)
            if not go: c.bit(x, y + 1, u - 3, 0, 0, 0, .12, 30, 'rrrw', shape='dot', rest=30, glow=False)
        if l == 3 and (n or c.t % (4 if go else 9) == 0):
            for _ in range(n or 1): wisp(c, x + random.uniform(2, 11) * s.f, y, u + random.uniform(-3, 2), .3 * s.f - s.vx * .1, random.uniform(.45, .9))
    def sweep(s):                                    # the jaw's own way through the air: a scrape; two rows of teeth; a torn dark with a bone edge
        T = [q for q in s.way if s.c.t - q[0] < 4]; l = s.level; o_ = {}
        if len(T) < 2 or not any(q[5] for q in T[1:]): return {}
        seg = []
        for a, b in zip(T, T[1:]):
            if not b[5]: continue
            d = (b[3] - a[3] + 180) % 360 - 180; m = max(3, int(abs(d) * a[4] / 40)); seg += [(lerp(a[1], b[1], j / m), lerp(a[2], b[2], j / m), a[3] + d * j / m, lerp(a[4], b[4], j / m)) for j in range(m)]
        N = len(seg)
        for i, (x, y, a, r) in enumerate(seg):
            k = (i + 1) / N; q = math.radians(a); c_, s_ = math.cos(q), math.sin(q); r1 = r + 1; w = {1: 4.5, 2: 9, 3: 15}[l] * k ** .8
            if l == 3: r1 += 2.4 * abs(((a / 13) % 1) - .5) * 2
            e = 0
            while e < w:
                g = e / w; t = None; X, Y = round(x + c_ * (r1 - e) - s.x), round(y + s_ * (r1 - e) - s.y); torn_ = soft(X + 60, Y + 60, 9) > .22 + k * 1.1
                if l == 1: t = 's' if k > .6 and g < .4 else 'o' if g < .7 else 'u'
                if l == 2: t = 'W' if e < 2 and k > .35 else 'y' if e < 3 else 'W' if 3.4 < e < 6 and int(a / 9) % 2 else 'r' if e < 6 and k > .5 else 'b' if e >= 6.4 else None
                if l == 3: t = 'W' if e < 1.8 and k > .3 else 'i' if e < 3.6 else 'p' if g < .55 else 'n' if g < .85 else 'k'
                if t and not torn_ and Y <= 3: o_[X, Y] = t
                e += .5
        return o_
    def draw(s, sc):
        if not s.hidden and s.F is not None:
            sw = s.sweep()
            if sw: sc.put(Cell(ink(sw), True), s.x, s.y, shadow=False, z=.45 if s.dir != 'up' else -1)
            if s.on: s.links.draw(sc, .3 if s.dir == 'left' else .9)
        super().draw(sc)
    def snap(s, peak=1.0, hang=3): s.snapped = (0, max(.35, s.open)); s.shut_ = 4; s.open = .02; s.peak = peak; s.hang = hang
    def blow(s, *ks):                                # the keys with the jaw's own smear on those marked
        for k in ks:
            s.cut = k.smear if s.on else ''; k2 = copy.copy(k); k2.smear = '' if s.on and k.smear != 'l' else k.smear; yield from s.play(k2)
        s.cut = ''
def _dep(px, F, S, dep): px['dep'] = dict(dep)
def wisp(c, x, y, up, vx=0, vu=.6, r=None, life=None): c.puffs.append(Wisp(x, y, up, r or random.uniform(1.6, 2.8), life or random.randint(16, 28), vx, vu))
class Wisp:                                          # breath out of the black jaw: a curl that thins from its foot
    wait = 0; z = 3
    def __init__(s, x, y, up, r, life, vx, vu): s.x, s.y, s.up, s.r, s.life, s.vx, s.vu, s.t, s.p = x, y, up, r, life, vx, vu, 0, random.random() * 6
    def step(s): s.t += 1; s.x += s.vx + math.sin(s.t * .3 + s.p) * .3; s.up += s.vu; s.vx *= .95
    def cell(s):
        k = s.t / s.life; h = lerp(3, 8, min(1, k * 2.4)); px = {}
        for i in range(round(h * max(0, k * 1.3 - .35)), round(h)):
            g = i / h; w = s.r * math.sin(math.pi * min(1, .3 + .7 * g)) * (1 - k * .6) - .25; m = math.sin(s.t * .22 + s.p - i * .42) * 2.4 * g
            for a in range(math.ceil(-w), math.floor(w) + 1): px[round(a + m), -i] = 'i' if abs(a) < w * .5 and k < .5 and g < .6 else 'p' if k < .75 else 'n'
        return px
BITES = {1: .74, 2: .66, 3: .46}                     # how big it is where it bites him
REST_C = P(rh=(8.4, 11, 2.6), rd=(0, 1, .1), tilt=2)
def rest_of(me): return me.rest
def arms(l):
    c = Stage(176, 100, seed=5); me = Jaw(c, 42, 62, l); me.links.step(48, 62, 6)
    HOLD = dict(rd=(0, 1, .22))
    def s():
        yield from me.stand(20); me.to = .75; me.breathes = False; yield from wait(10); me.to = .06; yield from wait(3); me.snap(); me.shed(3 + l); c.jolt = 1; yield from wait(5); me.breathes = True
        yield from me.go(26, hold=HOLD); yield from me.go(38, run=True, hold=dict(rd=(0, 1, .3))); yield from me.settle(5); me.dir = 'down'; yield from me.stand(11); me.dir = 'left'; yield from me.stand(11); me.dir = 'up'; yield from me.stand(11)
        yield from me.go(-64, run=True, hold=dict(rd=(0, 1, .3))); me.dir = 'right'; yield from me.settle(6); yield from me.stand(12)
    return film(c, s())

# ---- foes and what a hit leaves
class Mob(Foe):                                      # rocks when struck, flies in one plain arc when thrown, lands beside the others; limp: a leg it can not trust
    limp = 0; vl = 0; arc = None; seen = free = False; look = None
    def tick(s):
        super().tick(); s.vl = (s.vl - s.lean * .3) * .72; s.lean += s.vl; s.sq += (1 - s.sq) * .22
        if s.hidden: return
        if s.arc and not s.grip:
            x0, y0, x1, y1, h, n, turn, t = s.arc; t += 1; u = t / n; s.arc = (x0, y0, x1, y1, h, n, turn, t); s.x, s.y, s.lift, s.turn, s.stunned = lerp(x0, x1, u), lerp(y0, y1, u), 4 * h * u * (1 - u), 360 * turn * u * (1 if x1 > x0 else -1), max(s.stunned, 12)
            if t >= n: s.arc = None; s.lift = s.turn = 0; s.sq = .66; s.vx = (x1 - x0) / n * .35; s.c.thud(s.x, s.y, .45)
            return
        s.arc = None
        if s.grip: return
        s.seen = (s.seen or 14 < s.x < 162) and not s.free
        for g in s.c.foes:                           # feet 17 px apart
            if g is s or g.hidden or g.grip or g.lift > 6 or s.lift > 6: continue
            dx, dy = s.x - g.x, s.y - g.y; need = 26 if s.big or g.big else 18
            if abs(dx) < need and abs(dy) < 9: s.x += min(1.4, (need - abs(dx)) * .3) * (1 if dx > 0 or dx == 0 and s.c.foes.index(s) > s.c.foes.index(g) else -1) * (.1 if s.big else 1)
        m = s.c.me; w = s.x - m.x
        if s.stunned <= 0 and s.lift < 2 and not s.big and abs(w) < 19 and abs(s.y - m.y) < 9: s.x += min(1.6, (19 - abs(w)) * .4) * (1 if w > 0 else -1)      # nobody stands in his lap
        if s.seen: s.x = max(16, min(160, s.x)); s.y = max(58, min(88, s.y))
        if s.stunned > 0: s.vx *= .94
        if s.look and s.way is not None and not callable(s.way) and abs(s.x - s.way[0]) + abs(s.y - s.way[1]) <= 3.5: s.dir = s.look
        if s.limp and s.stunned <= 0: s.speed = .22; s.sq = .93 if s.steps // 7 % 2 else 1
    def hit(s, vx=1.5, *a, **k): super().hit(vx, *a, **k); s.flash = 0; s.vl += max(-.2, min(.2, vx * .05))
    def toss(s, dx, dy=0, h=16, n=15, turn=1, size=.8, stun=20): s.grip = None; s.lift = 0; s.hit(.01 if dx > 0 else -.01, 0, 0, stun, size=size); s.arc = (s.x, s.y, max(17, min(159, s.x + dx)), max(60, min(86, s.y + dy)), h, n, turn, 0)
    def cell(s): k = s.lean; s.lean = k if abs(k) > .03 else 0; q = super().cell(); s.lean = k; return q
    def wreck(s, power=1.8, n=7, way=0): s.stunned = 0; s.lift = s.turn = 0; s.arc = None; shatter(s.c, s, n, power, None, 1.3, 15, 3, way); s.c.burst('ember', s.x, s.y, s.high, 6, 2.2, lift=1.5, life=14)
def nears(f, me, gap=24, speed=.42, dy=0): f.way = lambda: (me.x + (gap if f.x > me.x else -gap), me.y + dy); f.speed = speed; return f
def fan(group, f, far=(44, 26, 10), h=15, turn=1):   # thrown together, landed apart
    for j, g in enumerate(group): g.toss(far[j % len(far)] * f, (0, -7, 8)[j % 3], h * (1 - .2 * j), 15 - 2 * j, turn if j < 2 else 0)
def lay_(c, x, y, px, life=40):                      # a mark in the turf that is torn away again
    t0 = c.t
    def d(sc, t):
        k = (t - t0) / life
        if k < 1: sc.flat(Cell({q: v for q, v in px.items() if k < .4 or soft(q[0] + 50, q[1] + 50, 6) > (k - .4) * 1.8}), x, y)
    c.each.append(d)
def dents(c, x, y, l, size=1.0):                     # where the jaw shut on the ground: its teeth went in one deep, one shallow, some not at all
    R = (9, 13, 20)[l - 1] * size; n = (5, 7, 8)[l - 1]; px = {}; z = round(x * 3 + y)
    for s in (-1, 1):
        for i in range(n):
            q, w = noise2(i, s, z), noise2(i + 20, s, z)
            if q < .2: continue
            a = math.pi * (i + .2 + .6 * w) / n; u, v = R * (.72 + .4 * q) * math.cos(a), s * R * .4 * (.7 + .5 * w) * math.sin(a); long = 1 + round(q * (1 + l))
            for j in range(long):
                for b in range(1 + (w > .45) + (l == 3 and j == 0)): px[round(u - .5 * j * math.cos(a)) + b, round(v - s * j * .8)] = 'w' if j else 'u' if l < 3 or q < .6 else 'p'
            if w > .5: px.setdefault((round(u) - 1, round(v)), 'g'); px.setdefault((round(u) + 2, round(v + s)), 'g')
    lay_(c, x, y, px)
def skid(c, x, y, f, long=30, wide=1.0):             # he brakes: two furrows of ripped sod, never of one breadth, clods pushed up at their end
    px = {}; z = round(x + y)
    for j, (o, start) in enumerate(((-2 * max(1, wide), 0), (3 * max(1, wide), .22))):
        for i in range(round(long * start), long):
            g = i / long; m = o + (soft(i + 30, j * 9 + 30, z) - .5) * 4.5; w = wide * (1 + 2.4 * g ** 1.5) * (.35 + soft(i * 1.6 + 60, j * 5 + 9, z))
            if soft(i + 90, j * 13, z) < .36 - g * .3: continue
            for v in range(math.floor(m - w), math.ceil(m + w) + 1): px[round((i - long) * f), v] = 'g' if v < m - w + 1 else 'w' if v < m + w * .5 else 'u'
    lay_(c, x, y, px)
    for i in range(5): c.burst('turf' if i % 2 else 'dirt', x - f * random.uniform(0, 10), y + random.uniform(-2, 4), 1, 2, 1.8, 0 if f > 0 else 180, 60, lift=2, shape='leaf' if i % 2 else 'chip', rest=18, glow=False)
def rake(c, x, y, up, l, ang=0, size=1.0, f=1):      # what its teeth leave on a body: a few torn slivers side by side, no two alike
    t0 = c.t; n = (3, 4, 5)[l - 1]; T = {1: 'Wso', 2: 'Wyr', 3: 'Wip'}[l]; z = random.randrange(90); al = math.radians(ang); u_, v_ = math.cos(al), math.sin(al)
    def d(sc, t):
        k = t - t0
        if k > 5: return
        cut = (0, 0, .15, .38, .6, .8)[k]; px = {}
        for i in range(n):
            q, e = noise2(i, 3, z), noise2(i, 8, z); long = (7 + 3 * l) * size * (.5 + .75 * q); o = (i - (n - 1) / 2) * (3.4 + .4 * l) * size
            for s in range(round(long * 2)):
                g = s / 2 / long
                if g < cut or g > (.75 if k == 0 else 1): continue
                w = (.9 + .35 * l) * size * math.sin(math.pi * min(1, .1 + g * .92)) ** .8 * (1 - .5 * cut); a = (g - .5) * long + (e - .5) * 7; b = o + 2.6 * math.sin(math.pi * g)
                for v in (-1.5, -.75, 0, .75, 1.5):
                    if abs(v) <= w: px[round((a * u_ - (b + v) * v_) * f), round(a * v_ + (b + v) * u_)] = T[0] if k < 3 and abs(v) < w * .6 else T[1] if k < 4 else T[2]
        sc.put(Cell(ink(px) if k < 4 else px, True), x, y + 3, lift=up, shadow=False, z=5)
    c.each.append(d)
def burst_(c, me, x, y, up, size=1.0, way=1, ang=0, mark=True):       # what flies off a blow: rust; sparks and slivers of steel; breath and bone, all the way the blow went
    l = me.level; rake(c, x, y, up, l, ang, size ** .5, way) if mark else None; w = 0 if way > 0 else 180
    if l == 1: c.burst('oouw', x, y, up, round(8 * size), 2.6, w, 110, lift=1.8, shape='shard', rest=16, streak=0, glow=False); c.burst('ember', x, y, up, round(4 * size), 2.6, w, 60, lift=1, life=10)
    if l == 2: c.burst('spark', x, y, up, round(10 * size), 3.8, w, 90, lift=1.5, life=15); c.burst('steel', x, y, up, round(5 * size), 2.4, w, 120, lift=2.2, shape='shard', rest=16, streak=0); c.burst('rrrw', x, y, up, 4, 1.8, w, 90, lift=1.2, shape='flake', rest=16, streak=0, glow=False)
    if l == 3:
        for i in range(round(4 * size)): p = random.uniform(.2, 2.4); wisp(c, x + p * 6 * way, y + random.uniform(-2, 2), max(1, up + random.uniform(-9, 6)), way * p * .8, random.uniform(.2, 1.1), random.uniform(1.4, 2.6), random.randint(12, 22))
        c.burst('eWWy', x, y, up, round(7 * size), 3, w, 110, lift=2.4, shape='shard', rest=16, streak=0)
def flies(c, me, *a): burst_(c, me, *a, mark=False); yield
def reach(me): return 15 + LV[me.level]['off'] + LV[me.level]['R'] * me.big
def met(c, me, more=0, dy=13, back=2): return sorted(ahead(c, reach(me) + more, dy, back), key=lambda f: abs(f.x - me.x))
# ---- his blows with the jaw on: across, up from the grass, over his head, a whole turn
W1 = P(tilt=-4, twist=-34, squat=2, rh=(11, -5, 15), rd=(.7, -.8, .4), chest=(0, -3, -1), lh=(7, 11, 2), jaw=.3, lf=(5, 0, 0), rf=(5, -8, 0)); M1 = P(tilt=6, twist=8, rh=(9, 13, 11), rd=(.4, 1, 0), chest=(0, 2, -1), lh=(8, 4, 4), jaw=1); S1 = P(tilt=10, twist=36, rh=(0, 16, 8), rd=(-.75, .9, -.05), chest=(0, 4, -2), lh=(9, 0, 6), rf=(5, -10, 0), lf=(5, 2, 0), jaw=1); F1 = P(S1, twist=42, rh=(-6, 12, 8), rd=(-1, .3, .1), chest=(0, 3, -3))
W2 = P(tilt=15, squat=4, twist=-26, rh=(8, -3, 5), rd=(0, -.6, -.2), chest=(0, 0, -4), lh=(7, 12, 1.8), pitch=10, jaw=.3); M2 = P(tilt=4, rh=(5, 14, 8), rd=(0, 1, .1), chest=(0, 3, -1), jaw=1); S2 = P(tilt=-26, twist=26, rh=(3, 14, 25), rd=(0, .8, .8), pitch=-24, jaw=1, lh=(9, 0, 8), rf=(5, -9, 0), lf=(5, 0, 0)); F2 = P(S2, tilt=-32, rh=(3, 9, 30), rd=(0, .35, 1))
W3 = P(tilt=-34, rh=(6, -5, 28), rd=(.2, -1, .55), pitch=-15, lh=(8, 8, 24), jaw=.6, rf=(5, -6, 0), lf=(5, -2, 0)); T3 = P(tilt=-26, rh=(5, 6, 34), rd=(0, .5, 1), jaw=1, chest=(0, 1, 0)); M3 = P(tilt=-8, rh=(4, 15, 27), rd=(0, 1, .5), jaw=1, chest=(0, 2, 0)); S3 = P(tilt=20, squat=4, rh=(3, 16, 6), rd=(0, 1, -.3), chest=(0, 5, -5), lh=(7, 11, 2), pitch=14, jaw=1, rf=(5, -10, 0), lf=(5, -5, 0)); F3 = P(S3, squat=5, chest=(0, 5, -6))
WB = P(tilt=-12, squat=4, rh=(6, 0, 16), rd=(0, 1, .12), chest=(0, -5, -2), lh=(8, 10, 3), pitch=8, jaw=.5, rf=(5, -8, 0), lf=(5, -4, 0)); SB = P(tilt=14, rh=(2, 17, 13), rd=(0, 1, 0), chest=(0, 5, -3), lh=(9, 2, 6), rf=(5, -12, 0), lf=(5, 0, 0), pitch=-6, jaw=1, tail=(6, 0))
WHIRL = P(tilt=8, squat=3, rh=(9, 13, 9), rd=(.3, 1, 0), chest=(0, 2, -2), lh=(9, 4, 5), jaw=1)
def click(c, me, k=1):                               # the spring takes a notch: the jaw jerks wider, its hinge spits
    me.notch = min((2, 3, 3)[me.level - 1], me.notch + k); me.to = (.06, .38, .68, .98)[me.notch]; me.vo = .16; me.glow = me.notch; me.shed(2 + 2 * me.notch)
def whirl(c, me, at=None, n=6, go=2.4):              # once round himself, the jaw far out. at(j): what happens a step
    for j in range(n):
        yield from me.blow(Key(Pose(WHIRL, spin=-360 / n * (j + 1)), 1, go, 'line', 'r')); at(j) if at else None
    me.p = Pose(me.p, spin=0); c.dust(me.x, me.y, 8, 1)
    lay_(c, me.x, me.y, {(x, y): 'u' if soft(x + 9, y + 70, 2) > .66 else 'g' for x in range(-40, 41) for y in range(-15, 16) if .55 + .3 * soft(x + 40, y + 40, 4) < math.hypot(x / 38, y / 13) < .8 + .3 * soft(x + 90, y + 20, 5) and noise2(round(math.atan2(y * 3, x) * 2.1), 5, round(me.x)) > .5 and soft(x + 70, y + 70, 8) > .3}, 34)
def blow(c, me, i, wind=True, push=1.4, quick=0):    # one light. -> whom it met
    a, m, b, f = ((W1, M1, S1, F1), (W2, M2, S2, F2), (W3, M3, S3, F3))[i % 3]; keys.tap('light')
    if i == 3:                                       # level 3 ends in a whole turn
        yield from me.blow(Key(Pose(W1, spin=0), 6, -3)); got = []
        def at(j):
            for g in near(c, me.x, me.y, reach(me) + 5, 17):
                if g in got: continue
                got.append(g); w = 1 if g.x > me.x else -1; burst_(c, me, g.x, g.y, g.high, .8, w); g.hit(w, 0, 0, 34) if g.big else g.toss(w * (30, 14, 30, 14)[len(got) % 4], (g.y - me.y) * .8, 13, 14, 1)
        yield from whirl(c, me, at); click(c, me, len(got)) if wind and got else None; yield from me.blow(Key(Pose(F1, spin=0), 3, 1), Key(me.rest, 6, how='both')); return got
    yield from me.blow(Key(a, 6 - quick, -2, 'out', lift=0), *((Key(T3, 1, 1, 'line', 'r'),) if i == 2 else ()), Key(m, 1, 4, 'line', 'r'), Key(b, 1, 5, 'line', 'r')); got = met(c, me, 1); w = me.f
    for j, g in enumerate(got):
        burst_(c, me, g.x - w * 3, g.y, g.high, .7, w, (8, -62, 58)[i])
        if i == 1 and not g.big and j == 0: g.toss(13 * w, 0, 17, 13, 0)
        else: g.hit(push * w * (1 - .2 * j), 0, 0, 20, size=.7); g.sq = .55 if i == 2 else 1
    if got: c.stop = 1; click(c, me, len(got)) if wind else None
    if i == 2: x = me.tip(.7)[0]; c.thud(x, me.y + 1, .8 + .2 * me.level); dents(c, x, me.y + 2, me.level, .8)
    if i == 1: skid(c, me.x + 24 * w, me.y + 2, w, 16, .6)
    yield from me.blow(Key(f, 3, 1, 'out', '')); yield from me.blow(Key(f.mix(me.rest, .35), 3, how='both')); return got
def halved(c, act, f):                               # show.halves, to either side: the upper part slides off the lower the way the bite went
    q = act.cell(); act.hidden = True; x0, y0, t0 = act.x, act.y, c.t; side = lambda p: p[1] + act.high < .35 * f * p[0]; up = {p: v for p, v in q.px.items() if side(p)}; low = {p: v for p, v in q.px.items() if not side(p)}
    rim = lambda px, other: Cell({p: ('i' if any((p[0] + a, p[1] + b) in other for a, b in N4) else v) for p, v in px.items()}); a, b = rim(up, low), rim(low, up); hang = -max(y for _, y in a.px) if a.px else 0
    def d(sc, t):
        k = t - t0
        if k > 32 or (k > 24 and k % 4 < 2): return
        m = min(1, max(0, k - 5) / 11); g = heavy(m) * .6 + m * .4; sc.put(b, x0, y0); sc.put(a, x0 + 17 * g * f, y0 + hang * heavy(m), shadow=False, z=1)
    c.each.append(d)
def through(c, me, got):                             # level 3: nothing holds it up. the nearest slides apart along the bite, the rest is torn off forward
    for i, g in enumerate(got): g.grip = None; g.turn = 0; g.lift = 0; g.arc = None; g.flash = 0; halved(c, g, me.f) if i % 2 == 0 and not g.big else g.wreck(1.5, 6, me.f * (1.4 + .5 * i)) if not g.big else None
def limp_(f):                                        # the leg it was bitten in: dents, and it drips
    x = 3 * f.f; return {(x, -4): 'r', (x + 1, -4): 'r', (x, -3): 'w', (x + 2, -2): 'r', (x + 1, -1): 'w', (x + 2, -1): 'r'}
def leg(c, me, g): g.hit(4 * me.f, 0, 0, 34, size=1.4); g.flash = 0; g.limp = 1; g.over = [limp_] if limp_ not in g.over else g.over; g.vl += .12 * me.f
FULL = {1: 1.3, 2: 1.4, 3: 1.42}
def bite(c, me, go=17):                              # the heavy tapped: one notch nips; wound it holds and throws (1), swings two over his head (2), bites through all (3)
    n, l = me.notch, me.level; full = n >= 2; keys.tap('heavy'); me.breathes = False
    yield from me.blow(Key(WB, 7 if full else 5, -4)); me.peak = FULL[l] if full else 1; me.hang = 3; yield from me.blow(Key(SB, 2, go, 'line')); got = met(c, me, 2, 15)[:(1, 1, 2, 9)[n]]; hold_ = 13 + LV[l]['off']; x, y, u = me.tip(.6); me.snap(FULL[l] if full else .92, 3 if full else 1); me.notch = 0; me.to = .04; me.glow = 0
    if not got: c.burst('spark', x, y, u, 5, 2, lift=1); yield from me.blow(Key(Pose(SB, twist=24, roll=10, chest=(0, 6, -5)), 4, 3), Key(Pose(SB, tilt=18, squat=4, rh=(5, 12, 4), chest=(0, 4, -5)), 9), Key(me.rest, 7, how='both')); me.breathes = True; return got
    c.go(after(1, flies(c, me, x, y, u, .7 + .35 * n if full else .5, me.f))); c.stop = 1 + n if full else 1; c.jolt = 3 + n if full else 1; big = [g for g in got if g.big]; small = [g for g in got if not g.big]
    for g in small: g.flash = 0; g.y = min(g.y, me.y - .6); g.vx = 0; g.x = me.x + max(abs(g.x - me.x), hold_ + 8) * me.f
    for g in big: leg(c, me, g)
    if full: dents(c, x, me.y + 2, l, 1 + .1 * n)
    if n >= 3 and l == 3: through(c, me, small)
    elif small and full: me.mouthful = small; [setattr(g, 'grip', True) for g in small]
    elif small:                                      # nipped: jerked off its feet towards him, dropped
        g = small[0]; me.mouthful = [g]; g.grip = True; yield from me.blow(Key(Pose(SB, twist=-20, rh=(6, 11, 15), chest=(0, -1, -1), tilt=2), 3, -5, 'snap')); me.mouthful = []; g.toss(9 * me.f, 3, 5, 8, 0, .5, 26); yield from me.blow(Key(me.rest, 6, how='both')); me.breathes = True; return got
    yield from me.blow(Key(Pose(SB, chest=(0, 6, -4)), 4, 2)); me.shut_ = 0 if me.mouthful else 4; me.to = me.open = .2 if me.mouthful else .04
    if me.mouthful and l == 1:
        yield from me.blow(Key(W2, 5, -2)); yield from me.blow(Key(M2, 1, 3, 'line', 'r'), Key(S2, 1, 2, 'line', 'r')); held, me.mouthful = me.mouthful, []; me.to = .5; fan(held, me.f, (50, 30), 20); burst_(c, me, *me.tip(.8), .7, me.f, -40, False); yield from me.blow(Key(F2, 4)); me.to = .04
    elif me.mouthful: yield from over_(c, me)
    yield from me.blow(Key(me.rest, 7, how='both')); me.breathes = True; return got
def over_(c, me):                                    # level 2: up with both, round over his head, down on the other side
    yield from me.blow(Key(Pose(W2, rh=(6, 8, 10), rd=(0, 1, .2)), 4, -1), Key(S2, 2, 1, 'line', 'r'), Key(Pose(T3, spin=-90), 3, 0, 'both', 'r'), Key(Pose(T3, spin=-180), 3, 0, 'line', 'r')); me.dir = 'left' if me.dir == 'right' else 'right'; me.p = Pose(T3); yield from me.blow(Key(M3, 1, 4, 'line', 'r'), Key(S3, 1, 4, 'line', 'r'))
    held, me.mouthful = me.mouthful, []; x, y, u = me.tip(.7); me.to = .6; c.thud(x, me.y + 1, 1.5); dents(c, x, me.y + 2, me.level, 1.2); burst_(c, me, x, me.y, 6, 1.2, me.f, 60, False); c.stop = 2; [setattr(g, 'lift', 0) for g in held]; fan(held, me.f, (34, 12), 12); yield from me.blow(Key(F3, 5)); me.to = .04
def hammer(c, me, n):                                # the light held, a: shut, both ways, down on them; the last from both shoulders (2), and at 3 it springs open under them
    me.breathes = False; l = me.level; high = (0, 9, 3)[l - 1]; keys.press('light')
    for i in range(n):
        last = i == n - 1 and l > 1; side = 1 if i % 2 else -1; W = Pose(W3, twist=22 * side, rh=(6 + 3 * side, -4, 28)); S = Pose(S3, twist=-20 * side, rh=(3 - 2 * side, 16, 6))
        if last: W = Pose(W3, lh=(3, -2, 30), rh=(3, -4, 29)); S = Pose(S3, squat=6, lh=(1, 16, 6), rh=(2, 16, 6), chest=(0, 5, -7))
        yield from me.blow(Key(W, 8 if last else 5 if i else 7, 1, 'both', lift=high if last else 0)); yield from me.blow(Key(T3, 1, 2, 'line', 'r', lift=high if last else 0), Key(M3, 1, 2, 'line', 'r', lift=high // 2 if last else 0), Key(S, 1, 2, 'line', 'r', lift=0)); x, y, u = me.tip(.7); c.thud(x, me.y + 1, .7 + .2 * l + .5 * last); dents(c, x, me.y + 2, l, 1.3 if last else .7); got = met(c, me, 2); c.stop = 2 if last else 0
        for j, g in enumerate(got):
            burst_(c, me, g.x, g.y, 6, .7 + .2 * last, me.f, 58)
            if last and not g.big: g.toss(((34, 14, -40) if l < 3 else (8, 14, 22))[j % 3] * me.f, (0, -8, 9)[j % 3], (24 if l == 3 else 11) - 3 * j, 17 if l == 3 else 13, 1 if l == 3 else 0)
            else: g.hit(.8 * me.f, 0, 0, 24, size=.7); g.sq = .5
        if last and l == 3: me.shut_ = 0; me.open = .1; click(c, me, 3); me.vo = .5
        yield from me.blow(Key(Pose(S, squat=6), 5 if last else 3))
    keys.let('light')
    if l < 3: yield from me.blow(Key(me.rest, 7, how='both'))
    me.breathes = True
def charge(c, me, far=80):                           # the heavy held, a: jaw open before him, all in the way goes in. 1 flings it, 2 ploughs the sod with them, 3 bites through
    l = me.level; keys.press('heavy'); me.breathes = False; me.notch = (2, 3, 3)[l - 1]; me.to = (.7, .85, .98)[l - 1]; me.glow = 3; yield from me.blow(Key(Pose(WB, squat=5, rh=(6, 2, 13)), 9, -4)); me.shed(6); keys.stick(me.f, 0); out_ = []
    def grab():
        for g in ahead(c, reach(me) - 6, 14, 4):
            if g in me.mouthful or g in out_: continue
            if g.big or len(me.mouthful) >= l: out_.append(g); burst_(c, me, g.x, g.y, g.high, .7, me.f); leg(c, me, g) if g.big else g.toss(30 * me.f, -10 if len(out_) % 2 else 10, 14); continue
            g.grip = True; g.flash = 2; me.mouthful.append(g); c.jolt = 2; burst_(c, me, g.x, g.y, g.high, .5, me.f)
    for _ in me.go(far * me.f, run=True, hold=dict(rh=(3.5, 16, 12), rd=(0, 1, .08), jaw=1, twist=14, pitch=-4), turn=False): grab(); yield
    keys.let('heavy'); keys.stick(); held = list(me.mouthful); f = me.f
    if l == 2:
        me.snap(FULL[l], 6); me.notch = 0; me.glow = 0; me.to = me.open = .2; x0 = me.x; low = Pose(S3, squat=6, rh=(3, 17, 6), rd=(0, 1, -.12), chest=(0, 6, -7), tilt=22); c.jolt = 5; c.stop = 2; burst_(c, me, *me.tip(.6), 1.2, f, mark=False)
        for i in range(8): 
            yield from me.blow(Key(low if i else low, 1, (6, 5, 4, 3, 2, 1, 0, 0)[i], 'line')); [setattr(g, 'sq', .62) for g in held]; x, y, u = me.tip(.8); c.burst('dirt', x, me.y + 1, 2, 3, 2.4, 0 if f > 0 else 180, 100, lift=2.6, shape='chip', rest=16, glow=False); c.burst('turf', x, me.y + 2, 2, 2, 2, 0 if f > 0 else 180, 120, lift=2.2, shape='leaf', rest=16, glow=False)
        skid(c, me.tip(.7)[0], me.y + 1, f, 42, 1.25); me.mouthful = []; me.to = .5; [setattr(g, 'lift', 0) for g in held]; fan(held, f, (24, 5), 7, 0); yield from me.blow(Key(Pose(low, tilt=16, rh=(3, 14, 12)), 5)); me.to = .04; yield from me.blow(Key(me.rest, 8, how='both')); me.breathes = True; return
    yield from me.blow(Key(Pose(SB, squat=5, tilt=2, chest=(0, 1, -4), rh=(3, 16, 15), rd=(0, 1, .3)), 5, 7)); c.dust(me.x, me.y, 9, -f); skid(c, me.x + 6 * f, me.y + 1, f, 30)
    x, y, u = me.tip(.6); me.snap(FULL[l] * 1.05, 4); me.notch = 0; me.to = .04; me.glow = 0; c.go(after(1, flies(c, me, x, y, u, 1.25 + .1 * len(held), f))); c.jolt = 6; c.stop = 3; dents(c, x, me.y + 2, l, 1.15)
    if l == 3: me.mouthful = []; through(c, me, held)
    yield from me.blow(Key(Pose(SB, chest=(0, 7, -5)), 4, 2))
    if me.mouthful: me.shut_ = 0; me.to = me.open = .2; yield from me.blow(Key(W1, 5)); yield from me.blow(Key(M1, 1, 3, 'line', 'r'), Key(S1, 1, 3, 'line', 'r')); held, me.mouthful = me.mouthful, []; me.to = .5; fan(held, f, (42,), 12); yield from me.blow(Key(F1, 4)); me.to = .04
    yield from me.blow(Key(me.rest, 8, how='both')); me.breathes = True
def again(c, spots, n=32):                           # the field fills up again as it was at the start: who is on the right side of him walks back, the others make off
    X = c.me.home; live = [f for f in c.foes if not f.hidden and not f.big and not f.grip]
    for x, y in spots:
        side = [f for f in live if (f.x > min(X, c.me.x)) == (x > X)]; g = min(side, key=lambda f: abs(f.x - x) + abs(f.y - y)) if side else None
        if g: live.remove(g)
        else: g = Mob(c, 186 if x > X else -10, y)
        g.way = (x, y); g.look = 'left' if x > X else 'right'; g.speed = max(.8, math.hypot(g.x - x, g.y - y) / max(8, n - max(0, g.stunned)))
    for g in live: g.seen = False; g.free = True; g.way = (-16 if g.x < c.me.x else 192, g.y); g.speed = 1.9
def home(c, me, x, y, n=13):
    if abs(me.x - x) + abs(me.y - y) > 5: yield from me.go(x - me.x, y - me.y, speed=3.0 if abs(me.x - x) < 40 else 3.8, run=abs(me.x - x) > 24)
    me.x, me.y = x, y; me.dir = 'right'; me.notch = 0; me.to = .06; yield from me.settle(5); yield from me.stand(n)
def to_(c, me, f, gap=None, speed=2.6):              # he goes till the blow will land
    gap = gap or reach(me) + 9; w = 1 if f.x > me.x else -1; me.dir = 'right' if w > 0 else 'left'; dx = abs(f.x - me.x) - gap
    if dx > 2 or abs(f.y - me.y) > 6: yield from me.go(max(1, dx) * w, max(-6, min(6, f.y - me.y)), 3.6 if dx > 26 else speed, dx > 26)
def stage_(l, foes, x=44, y=72, seed=5, **k): c = Stage(176, 100, seed=seed); me = Jaw(c, x, y, l, **k); me.home = x; me.lim = (128, 122, 112)[l - 1]; return c, me, [Mob(c, *f) for f in foes]
def a_light(l):
    X = (46, 46, 60)[l - 1]; spots = (((92, 72), (122, 66)), ((96, 72), (124, 65), (130, 81)), ((116, 72), (142, 64), (146, 82), (20, 78)))[l - 1]; c, me, F = stage_(l, spots, X)
    def s():
        keys.say('light: each foe hit opens the jaw a notch'); yield from me.stand(8); [nears(g, me, 46 + 6 * l, .5, (0, -6, 7, 5)[i]) for i, g in enumerate(F) if i]; yield from to_(c, me, F[0]); yield from blow(c, me, 0); yield from wait(3); yield from to_(c, me, F[0]); yield from blow(c, me, 1)
        if l > 1: keys.say('wider and longer: the next blow reaches on'); yield from to_(c, me, F[0]); yield from blow(c, me, 2, push=.9)
        if l > 2: keys.say('level 3 ends in a whole turn'); yield from blow(c, me, 3)
        yield from me.stand((12, 8, 3)[l - 1]); keys.say(('hold light: it shuts, he hammers with it', 'hold light: shut, he hammers, last both paws', 'hold light: he hammers till it springs open')[l - 1]); me.notch = 0; me.to = .04; me.snap(); g = min((f for f in F if f.x > me.x), key=lambda f: abs(f.x - me.x)); g.way = None; yield from to_(c, me, g); yield from hammer(c, me, (2, 3, 3)[l - 1])
        if l > 2: keys.say('and wide open: heavy, through all of them'); yield from bite(c, me, 10)
        again(c, spots); yield from home(c, me, X, 72)
    return film(c, s())
def a_heavy(l):
    X = (44, 44, 46)[l - 1]; spots = (((84, 72), (128, 66)), ((90, 72), (124, 65)), ((102, 72), (134, 62), (138, 82)))[l - 1]; c, me, F = stage_(l, spots, X)
    def s():
        keys.say('one notch: heavy only nips'); yield from me.stand(5); yield from to_(c, me, F[0]); yield from blow(c, me, 0, push=.6); yield from to_(c, me, F[0], reach(me) + 6); yield from bite(c, me, 5)
        keys.say(('two notches: heavy holds it and throws it', 'three: it holds two, over his head they go', 'three notches: heavy bites through them all')[l - 1])
        [nears(g, me, reach(me) + (4 if i < 3 else 26), 1.5, (0, -9, 9, 0)[i] * (1.3 if l == 3 else 1)) for i, g in enumerate(F) if i and l > 1]; F[0].stunned = 26
        for i in range(2):
            if me.notch < (2, 3, 3)[l - 1]: yield from to_(c, me, F[0]); yield from blow(c, me, (2, 0)[i], push=.3, quick=2)
        yield from bite(c, me, 10); keys.say(('hold heavy: he runs it open and takes one', 'hold heavy: he takes two, ploughs with them', 'hold heavy: he runs, three go in, it shuts')[l - 1])
        if l == 2:                                   # they lie behind him: the run goes back the other way
            R = [f for f in F if f.x < me.x]; me.dir = 'right'; yield from me.go(134 - me.x, 72 - me.y, 4.4, True); me.dir = 'left'; [(setattr(f, 'way', (94 - 18 * i, 72 + 3 * i)), setattr(f, 'speed', 2.2)) for i, f in enumerate(R)]; me.p = me.rest; yield from me.stand(2); yield from charge(c, me, 42)
        else:
            live = [f for f in F if not f.hidden]
            while len(live) < l + (l < 3): live.append(Mob(c, 184 + 16 * len(live), 72))
            for i, g in enumerate(live): g.way = ((108, 92)[l > 1] + 22 * i, 72 + (0, -4, 4, 0)[i]); g.speed = 2.4
            yield from me.go(34 - me.x, 72 - me.y, 5, True); me.dir = 'right'; me.p = me.rest; yield from me.stand(2); yield from charge(c, me, 48)
        again(c, spots); yield from home(c, me, X, 72)
    return film(c, s())
def a_big(l):
    c, me, (B,) = stage_(l, ((104, 72, True),), 48)
    def s():
        keys.say('a big one can not be lifted: go for its leg'); nears(B, me, 40, .3); yield from me.stand(10); yield from to_(c, me, B); yield from blow(c, me, 0); yield from blow(c, me, 2); keys.say('two notches, heavy: bitten in the leg'); yield from bite(c, me, 6)
        B.x = min(B.x, 118); keys.say('now it limps for good: he is always faster'); B.way = lambda: (me.x + 20, me.y); yield from me.dash(-34); me.dir = 'right'; yield from me.stand(9); me.lim = 152; yield from me.go(20, -18, 4.6, True); yield from me.go(B.x + 34 - me.x, 0, 4.8, True); yield from me.go(0, 18, 4.4); me.dir = 'left'; B.way = None; keys.say('from behind: wound again, and the other leg'); yield from blow(c, me, 0); yield from blow(c, me, 2); yield from bite(c, me, 5)
        yield from me.go(-14, -18, 3.8, True); B.way = (104, 72); B.speed = .5; B.limp = 0; yield from home(c, me, 48, 72, 14)
    return film(c, s())
def a_fight(l):
    spots = ((112, 72), (140, 80), (18, 66)); c, me, F = stage_(l, (*spots, (200, 70, True), (206, 82)), 62)
    def s():
        A, B, C, G, E = F; keys.say('each foe hit winds the jaw wider'); nears(B, me, 56, .5, 6); nears(C, me, 40, .5, 0); yield from me.stand(6); yield from to_(c, me, A); yield from blow(c, me, 0); yield from to_(c, me, C); yield from blow(c, me, 1); G.way = (146, 70); G.speed = 1.1; keys.say('three notches: heavy bites through them')
        B.way = (A.x + 20, A.y + 5); B.speed = 1.6; A.way = None; yield from to_(c, me, A); yield from blow(c, me, 2, push=.4); yield from bite(c, me, 10); nears(C, me, 34, 1.6)
        keys.say('too early, one notch: a nip, and he is open'); yield from to_(c, me, C); yield from blow(c, me, 0, quick=1); G.way = lambda: (me.x + 27, me.y - 1); G.speed = 2.6; yield from bite(c, me, 5); G.x = min(G.x, me.x + 30); G.stunned = 0; G.vl = -.2; yield from me.struck(1, 9)
        E.way = (112, 74); E.speed = 2.6; N = [Mob(c, 200, 68)]; N[0].way = (90, 70); N[0].speed = 3; G.way = (150, 70); G.speed = 1.4; yield from me.go(30 - me.x, 72 - me.y, 4.4, True); me.dir = 'right'; keys.say('hold heavy: the run takes them all in'); yield from charge(c, me, 62); G.way = (200, 70); G.speed = 1.1; again(c, spots, 28); yield from home(c, me, 62, 72, 12)
    return film(c, s())
# ---- b: set in the grass
def ground(p): x, y, z = p; return x, 1 - z + y * .42, y
class Set:
    """the jaw lying open in the turf: whoever comes over its teeth is held. it takes 1, 2, 3 by level"""
    def __init__(s, c, me, x, y): s.c, s.me, s.x, s.y, s.l, s.open, s.held, s.shut, s.on, s.lift, s.vu, s.peak, s.bit, s.stuck = c, me, x, y, me.level, .2, [], 0, True, 14, 1.5, 1.0, None, None; c.each.append(s.draw)
    @property
    def R(s): return LV[s.l]['R'] * 1.12
    @property
    def full(s): return len(s.held) >= s.l or s.stuck
    def draw(s, sc, t):
        if not s.on: return
        if s.lift > 0:
            s.vu -= .5; s.lift = max(0, s.lift + s.vu)
            if s.lift == 0: s.c.thud(s.x, s.y, .7 + .2 * s.l); s.shut = 0
        s.shut -= 1; to = .12 + .1 * len(s.held) if s.shut > 0 else (1 if not s.full else .1 + .05 * len(s.held)) + .03 * math.sin(t * .15); s.open += (to - s.open) * (.85 if s.shut > 0 else .16); s.peak += (1 - s.peak) * .3 if s.shut < 6 else 0
        for i, f in enumerate(s.held):               # 10 px apart, one each side, each pulling its own way
            o = (i - (len(s.held) - 1) / 2) * (0, 13, 13)[len(s.held) - 1]; f.x += (s.x + o - f.x) * .5; f.y = s.y - .4 - .2 * i; f.lift = -4 + (t // 4 + i) % 3 // 2; f.turn = 9 * math.sin(t * (.4 + .13 * i) + i * 2) + (16 if o > 0 else -16 if o < 0 else 0); f.stunned = 20; f.dir = 'right' if o > 0 else 'left'
        if s.lift <= 1 and s.open > .6:
            for f in s.c.foes:
                if f.hidden or f.grip or s.full: continue
                if abs(f.x - s.x) < s.R * .7 + 3 and abs(f.y - s.y) < 9 and f.lift < 9 and (not f.arc or f.arc[7] > f.arc[5] * .6): s.catch(f)
        P_, _, _ = geo(V(0, 0, .8), UP, s.l, s.open, 1.12 * s.peak, 0, 74); back, front = [], []
        for q in P_: (back if (q[0][1] + q[1][1]) < -.4 else front).append(q)
        sc.flat(Cell({(x, y): 'w' if (x / s.R) ** 2 + (y / s.R / .45) ** 2 < .55 + .4 * soft(x + 60, y + 60, 3) else 'g' for x in range(-28, 29) for y in range(-12, 13) if (x / s.R) ** 2 + (y / s.R / .45) ** 2 < .75 + soft(x + 40, y + 40, 8) * .8}), s.x, s.y + 1)
        for part, z in ((back, -6), (front, 6)): sc.put(Cell(ink({q: c for q, (c, _) in cast(part, ground).items()}), True), s.x, s.y, lift=s.lift, shadow=False, z=z)
        if s.bit and s.bit[0] < 3:                   # its own bite: the bows up out of the grass, torn behind them
            k, op = s.bit; lay = {}; gnashed(lay, V(0, 0, .8), UP, s.l, op, 1.12 * s.peak, ground, k + 1, lambda q: 0, 74); s.bit = (k + 1, op); sc.put(Cell(ink({q: c for q, (c, _) in lay.items() if q[1] < 5}), True), s.x, s.y, shadow=False, z=5)
        if s.l == 3 and t % 6 == 0: wisp(s.c, s.x + random.uniform(-14, 14), s.y + 3, 4, 0, .6)
        if s.l == 1 and t % 16 == 0: s.c.bit(s.x + random.uniform(-6, 6), s.y + 2, 9, random.uniform(-.6, .6), .1, .6, .1, 30, 'oouw', shape='chip', rest=14, glow=False)
        if s.l == 2 and t % 22 == 0: [s.c.bit(s.x + 8, s.y + 2, 5, random.uniform(-1.4, 1.4), 0, random.uniform(.6, 1.6), .16, 13, 'Wsso', streak=4) for _ in range(3)]
        if s.l == 3: sc.put(Cell({(u, v): 'i' if math.hypot(u, v * 1.8) < 2.6 else 'p' for u in range(-6, 7) for v in range(-3, 4) if math.hypot(u, v * 1.8) + soft(u + 20, v - t // 3, 4) * 2 < 5}, True), s.x, s.y, lift=2, shadow=False, z=-5)
    def catch(s, f):
        s.shut = 9; c = s.c; k = s.l; s.bit = (0, s.open); s.peak = 1.3; s.open *= .3; c.stop = 1 + (k > 1); c.jolt = 3; c.thud(s.x, s.y, .7)
        if f.big: f.hit(0, 0, 0, 40); f.limp = 1; f.over = [limp_]; f.way = None; f.vx = 0; f.x = s.x + 2; f.y = s.y; s.stuck = f; c.jolt = 4
        else: f.grip = True; f.arc = None; f.turn = 0; s.held.append(f)
        if k == 1: c.burst('oouw', s.x, s.y, 10, 8, 2, 200, 200, lift=2, shape='shard', rest=14, streak=0, glow=False)
        elif k == 2: c.burst('spark', s.x, s.y, 10, 10, 3, 340, 200, lift=1.8, life=15)
        else: [wisp(c, s.x + random.uniform(-12, 12), s.y, random.uniform(5, 14), random.uniform(-1, 1), random.uniform(.4, 1.3), 2.2, 20) for _ in range(5)]
PW = P(tilt=-14, twist=-30, rh=(9, -3, 21), lh=(7, 9, 3), chest=(0, -2, 0), rf=(5, -8, 0), lf=(5, -2, 0), jaw=.3); PS = P(tilt=7, twist=32, rh=(0, 17, 8), lh=(9, 3, 4), chest=(0, 4, -2), rf=(5, -10, 0), lf=(5, 2, 0), jaw=1)
LWn = P(tilt=2, squat=3, twist=30, lh=(9, -2, 6), rh=(7, 10, 2), chest=(0, -1, -3), jaw=.4); LS = P(tilt=-16, twist=-32, lh=(1, 16, 22), rh=(9, 0, 8), chest=(0, 3, 0), rf=(5, -3, 0), lf=(5, -9, 0), jaw=1, pitch=-12)
SH = P(tilt=20, twist=26, squat=3, rh=(5, 5, 4), lh=(8, 1, 3), chest=(0, 6, -4), head=(0, -2, -3), pitch=16, rf=(5, -12, 0), lf=(5, 1, 0), tail=(4, 0))
HOWLED = P(tilt=-20, pitch=-18, jaw=1, rh=(10, 5, 9), lh=(10, 6, 11), mane=1.6, chest=(0, 1, 0))
def set_down(c, me, at=20):                          # heavy, b: shaken off his arm into the grass
    keys.tap('heavy'); yield from me.blow(Key(Pose(W1, rh=(8, 2, 16)), 6, -2)); yield from me.blow(Key(M1, 2, 3, 'line', 'r')); x, y, u = me.tip(.5); me.on = False; T = Set(c, me, me.x + at * me.f, me.y + 1); T.lift = u; yield from me.blow(Key(S1, 3, 1)); yield from me.blow(Key(HOWLED, 5)); yield from me.blow(Key(me.rest, 4, how='both')); return T
SLAM = P(tilt=15, squat=4, rh=(2, 17, 14), rd=(0, 1, -.02), chest=(0, 5, -4), lh=(8, 9, 2), pitch=4, jaw=1, rf=(5, -11, 0), lf=(5, -4, 0))
THROW = (34, 48)                                     # how far a paw throws, always the same: the right one flat, the left one high
def paw(c, me, i, big=0, n=4):                       # both paws free: whoever is hit flies the way he strikes, always as far
    keys.tap('light'); a, b, h = (PW, PS, 'r') if i % 2 == 0 else (LWn, LS, 'l'); yield from me.blow(Key(a, n, -1)); yield from me.blow(Key(b, 2, 7, 'line', h)); got = [g for g in ahead(c, 27, 13, 3) if not g.grip]
    for g in got:
        rake(c, g.x, g.y, g.high, 1, (30, -55)[i % 2], 1.1, me.f)
        if g.big: g.hit(.5 * me.f, 0, 0, 24, size=.9); g.vl += .06 * me.f
        else: g.toss(THROW[i % 2] * me.f, 0, (12, 26)[i % 2], (11, 16)[i % 2], 1)
    c.stop = 1 if got else 0; yield from me.blow(Key(Pose(b, chest=(0, 5, -2)), 3, 1), Key(me.rest, 4, how='both')); return got
def both(c, me):                                     # level 3: once round himself with both paws out: all round him fly, each its own way
    keys.tap('light'); yield from me.blow(Key(Pose(PW, twist=-44, squat=3), 5, -1)); got = []; w = P(tilt=6, squat=3, rh=(12, 9, 10), lh=(12, 5, 11), rd=(.8, .8, 0), ld=(.8, .4, 0), chest=(0, 2, -2), jaw=1); me.long = 6
    for j in range(6):
        yield from me.blow(Key(Pose(w, spin=-60 * (j + 1)), 1, 1.5, 'line', 'l'))
        for g in near(c, me.x, me.y, 33, 15):
            if g in got or g.grip: continue
            got.append(g); f = 1 if g.x > me.x else -1; rake(c, g.x, g.y, g.high, 1, 0, 1.1, f); g.hit(f * .6, 0, 0, 24) if g.big else g.toss(THROW[0] * f, 0, 13, 12, 1)
    me.long = 3; me.p = Pose(me.p, spin=0); c.dust(me.x, me.y, 8, 1); yield from me.blow(Key(Pose(PS, squat=3), 2, 1), Key(me.rest, 5, how='both')); return got
def drive(c, me, x):                                 # the light held, b: shoulder first, all before him goes along; what is over the teeth when he comes there is taken
    keys.press('light'); keys.stick(1 if x > me.x else -1, 0); me.dir = 'right' if x > me.x else 'left'; yield from me.blow(Key(Pose(SH, chest=(0, -2, -4), tilt=8), 6, -4)); hit_ = []
    for _ in me.go(x - me.x, 0, 3.0, True, hold=dict(chest=(0, 4, -4), pitch=16, twist=24, tilt=14, head=(0, -2, -2))):
        for g in ahead(c, 17, 13, 4):
            if g.grip or g.arc: continue
            g.stunned = 8; g.x = me.x + (20 + 17 * (hit_.index(g) if g in hit_ else len(hit_))) * me.f; g.vl += .03 * me.f
            if g not in hit_: hit_.append(g); g.hit(1 * me.f, 0, 0, 16, size=.7); c.jolt = 2; rake(c, g.x, g.y, g.high, 1, 0, .8, me.f)
        if c.t % 3 == 0: c.burst('turf', me.x + 14 * me.f, me.y, 1, 2, 1.4, 90, 180, lift=1.6, shape='leaf', rest=14, glow=False)
        yield
    keys.let('light'); keys.stick(); skid(c, me.x + 8 * me.f, me.y + 1, me.f, 22, .9); [g.toss((30 + 14 * i) * me.f, (-9, 9)[i % 2], 12, 12) for i, g in enumerate(hit_) if not g.grip]; yield from me.blow(Key(Pose(SH, squat=4), 4, 4), Key(me.rest, 6, how='both'))
def tear(c, me, T, onto=None):                       # the heavy held, b: his arm into it, out of the ground with all it holds: 1 flung, 2 whirled apart, 3 slammed down and bitten through
    l = me.level; keys.press('heavy'); me.dir = 'right' if T.x > me.x else 'left'; f = me.f; d = abs(T.x - me.x) - 21; yield from me.blow(Key(Pose(WB, squat=5), 5, -2)); yield from me.blow(Key(BOUND, 3, d * .6, 'line', lift=5), Key(Pose(S3, rh=(4, 16, 2.5)), 3, d * .4 + 2, lift=0)); c.jolt = 3
    T.shut = 40; me.tremble = 1; yield from me.blow(Key(Pose(S3, squat=6, rh=(4, 16, 2), tilt=14), 5)); me.tremble = 0; T.on = False; me.on = True; me.links.o = None; me.mouthful = [g for g in T.held]; me.breathes = False; me.to = me.open = .2; me.shut_ = 0; c.thud(T.x, T.y, 1.2 + .2 * l); me.big = 1.25; me.peak = 1.12; me.hang = 20
    c.burst('dirt', T.x, T.y, 4, 7 + 3 * l, 2.4, 0 if f < 0 else 180, 220, lift=2.6, shape='chip', rest=16, glow=False); lay_(c, T.x, T.y, {(x, y): 'k' if math.hypot(x, y * 2.3) + soft(x + 20, y + 20, 6) * 6 < 8 else 'w' if math.hypot(x, y * 2.3) + soft(x + 40, y + 40, 4) * 6 < 13 else 'u' if soft(x + 80, y + 80, 2) > .6 else 'g' for x in range(-17, 18) for y in range(-7, 8) if math.hypot(x, y * 2.3) + soft(x + 40, y + 40, 4) * 7 < 17}, 44); keys.let('heavy')
    if T.stuck: g = T.stuck; me.mouthful = []; g.over = [limp_]; g.hit(-1 * f, 0, 0, 40, size=1.4); g.vl -= .25 * f; me.shut_ = 0; me.to = .5
    yield from me.blow(Key(Pose(M2, rh=(4, 14, 14)), 2, 0, 'line', 'r'), Key(S2, 2, 0, 'line', 'r'))
    if T.stuck: me.to = .04; yield from me.blow(Key(F2, 6)); me.snap(); yield from me.blow(Key(me.rest, 7, how='both')); me.breathes = True; return
    held = me.mouthful
    if l == 1:
        yield from me.blow(Key(W3, 5, -1)); yield from me.blow(Key(T3, 1, 1, 'line', 'r'), Key(M3, 1, 3, 'line', 'r')); me.mouthful = []; me.to = .5; fan(held, f, (52,), 16); burst_(c, me, *me.tip(.8), .9, f, 0, False); yield from me.blow(Key(S3, 1, 3, 'line', 'r'), Key(F3, 5)); me.to = .04
    elif l == 2:
        def at(j):
            if j in (2, 5) and me.mouthful:
                g = me.mouthful[0]; me.mouthful = me.mouthful[1:]; w = f if j == 5 else -f; g.toss(44 * w, 0, 13, 14, 1); burst_(c, me, g.x, me.y, g.lift + 8, .9, w, 0, False); c.stop = 1; g.arc = g.arc[:4] + (13,) + g.arc[5:]
        yield from me.blow(Key(Pose(W1, rh=(9, 0, 14)), 4, -1)); yield from whirl(c, me, at, 6, 1.0); me.to = .04; me.snap(); yield from me.blow(Key(F1, 4))
    else:
        yield from me.blow(Key(Pose(W3, jaw=1), 5)); me.shed(6); yield from me.blow(Key(Pose(W3, jaw=1, tilt=-38), 3)); yield from me.blow(Key(T3, 1, 1, 'line', 'r'), Key(M3, 1, 3, 'line', 'r'), Key(SLAM, 1, 3, 'line', 'r')); x, y, u = me.tip(.62); me.mouthful = []; me.snap(FULL[3], 5); me.to = .04; c.go(after(1, flies(c, me, x, y, 8, 1.4, f))); c.thud(x, y, 1.6); c.stop = 4; dents(c, x, y + 2, l, 1.25)
        for i, g in enumerate(held): g.x = x + (i - 1) * 10; g.y = me.y - .6
        for g in near(c, x, y, 30, 15):
            if g not in held: (leg(c, me, g), setattr(g, 'vx', -6.5)) if g.big else g.toss(30 * (1 if g.x > x else -1), 0, 14)
        through(c, me, held); yield from me.blow(Key(Pose(SLAM, squat=5, chest=(0, 6, -5)), 6))
    yield from me.blow(Key(me.rest, 8, how='both')); me.breathes = True
def go_round(c, me, x, up=-17, speed=3.8):           # past them on the far side, never through them
    y = me.y; yield from me.go((x - me.x) * .3, up, speed, True); yield from me.go(x - me.x, 0, speed, True); yield from me.go(0, y - me.y, speed)
def b_light(l):
    spots = (((86, 72), (18, 66)), ((92, 72), (20, 66)), ((94, 72), (16, 78), (97, 88)))[l - 1]; X = (48, 54, 46)[l - 1]; c, me, F = stage_(l, spots, X); me.lim = 150
    def s():
        keys.say('heavy: the jaw lies in the grass, paws free'); yield from me.stand((6, 6, 3)[l - 1]); T = yield from set_down(c, me, (76, 84, 79)[l - 1]); keys.say('light throws them the way he strikes: into it')
        if l == 1: yield from to_(c, me, F[0], 27); F[0].x = max(F[0].x, T.x - 38); yield from paw(c, me, 0); yield from me.stand(8)
        if l == 2: yield from to_(c, me, F[0], 27); yield from paw(c, me, 1); yield from me.stand(6)
        if l == 3:
            nears(F[1], me, 21, 1.4, 1); yield from to_(c, me, F[0], 27); F[2].way = lambda: (T.x - 35, me.y + 3); F[2].speed = 1.4; yield from paw(c, me, 0); yield from me.stand(2); keys.say('level 3: with both paws, once round himself'); yield from both(c, me); F[1].way = (54, 72); F[1].speed = 2.2
        yield from me.stand(2); keys.say(('it holds one: a second is only knocked off it', 'hold light: shoulder first, he drives one in', 'hold light: shoulder first, he drives one in')[l - 1])
        g = F[1]; g.way = None; me.dir = 'left'; yield from me.go(30 - me.x if l < 3 else 24 - me.x, -14, (4.6, 4.6, 5.4)[l - 1], True); yield from me.go(0, 72 - me.y, 5); g.y = 71; me.dir = 'right'; g.x = max(g.x, me.x + 22); yield from drive(c, me, T.x - 26); yield from me.stand((6, 6, 1)[l - 1])
        keys.say('full: hold heavy, out with all it holds'); yield from tear(c, me, T); again(c, spots, 28); yield from home(c, me, X, 72, 12)
    return film(c, s())
def b_heavy(l):
    spots = ((130, 72), (150, 66), (156, 80))[:l]; c, me, F = stage_(l, spots, 44)
    def s():
        keys.say('heavy: he shakes the jaw off into the grass'); yield from me.stand(8); T = yield from set_down(c, me, 40); keys.say(('whoever walks over it is held: one', 'whoever walks over it is held: two', 'whoever walks over it is held: three')[l - 1])
        for i, g in enumerate(F): g.way = lambda: (me.x + 20, T.y); g.speed = 1.5 - .3 * i
        yield from me.go(-10, turn=False, speed=2); me.p = me.rest
        for _ in range(70):
            if T.full: break
            yield
        yield from me.stand(12); keys.say(('hold heavy: he tears it out and flings it off', 'hold heavy: out with both, whirled, let go', 'hold heavy: out with all three, and down')[l - 1]); yield from tear(c, me, T); again(c, spots); yield from home(c, me, 44, 72)
    return film(c, s())
def b_big(l):
    c, me, (B,) = stage_(l, ((140, 72, True),), 44)
    def s():
        keys.say('heavy: the jaw lies in its way'); nears(B, me, 20, .9); yield from me.stand(6); T = yield from set_down(c, me, 38); yield from me.go(-8, turn=False, speed=2); me.p = me.rest
        for _ in range(60):
            if T.stuck: break
            yield
        keys.say('caught by one leg, a big one can not step'); yield from me.stand(12); me.lim = 150; yield from go_round(c, me, B.x + 34); me.dir = 'left'; keys.say('he goes round it, its back is bare')
        for i in range(3): yield from paw(c, me, i, n=3); B.x = T.x + 2
        keys.say('hold heavy: the jaw torn off its leg, it limps'); yield from tear(c, me, T); T.stuck = None; yield from me.go(-20, -17, 4, True); B.way = (140, 72); B.speed = 1.7; B.limp = 0; B.look = 'left'; yield from home(c, me, 44, 72)
    return film(c, s())
def b_fight(l):
    spots = ((128, 72), (24, 78)); c, me, F = stage_(l, (*spots, (200, 66), (-26, 70, True)), 62); me.lim = 156
    def s():
        A, C, E, G = F; keys.say('heavy: the jaw goes into the grass'); yield from me.stand(5); T = yield from set_down(c, me, 34); A.way = None; C.way = (62, 72); C.speed = 2.2; keys.say('round them, and strike towards it: from left'); me.dir = 'left'; yield from me.go(34 - me.x, -14, 4.4, True); yield from me.go(0, 72 - me.y, 4.4); me.dir = 'right'; C.way = None; yield from to_(c, me, C, 26); yield from paw(c, me, 0)
        E.way = (150, 74); E.speed = 1.2; G.way = (30, 70); G.speed = .9; keys.say('and from right'); yield from go_round(c, me, A.x + 27, -18, 4.4); me.dir = 'left'; yield from paw(c, me, 0); G.way = (54, 71); E.way = (150, 74); yield from wait(4); me.dir = 'right'; E.stunned = 0; E.vl = -.3; yield from me.struck(-1, 9)
        keys.say('hold light: he drives the last one in'); E.way = (128, 72); E.speed = 2; yield from me.go(154 - me.x, -14, 4.4, True); yield from me.go(0, 72 - me.y, 4.4); me.dir = 'left'; E.way = None; yield from drive(c, me, T.x + 25); keys.say('hold heavy: out with all, down on the big one'); G.way = (56, 71); G.speed = 1; yield from tear(c, me, T); G.way = (-26, 62); G.speed = 2.4; G.stunned = 8; again(c, spots, 28); yield from me.go(-22, 9, 3.8, True); yield from home(c, me, 62, 72)
    return film(c, s())
# ---- c: it bites him
CAP = {1: 2, 2: 3, 3: 3}
def deeper(c, me):                                   # the teeth go in a step, the arm swells, he shakes
    if me.back < CAP[me.level]: me.back += 1
    me.open = .3; me.vo = -.1; x, y, u = me.tip(0); c.burst('rrrw' if me.level < 3 else 'iipp', x, y + 1, u, 4 + 2 * int(me.back), 1.9, 0 if me.f > 0 else 180, 160, lift=1.5, shape='flake', rest=14, streak=0, glow=False)
    def g():
        goal = .7 + .95 * me.back; me.tremble = 1; me.swell = goal + .9
        for _ in range(6): me.swell += (goal - me.swell) * .3; yield
        me.swell = goal; me.tremble = 0
    c.go(g())
def crater(c, x, y, r, seed=0): lay_(c, x, y, {(a, b): 'w' if q < r * .5 else 'u' if q < r * .72 and soft(a + 20, b + 60, seed) > .45 else 'g' for a in range(-r - 2, r + 3) for b in range(-r // 2, r // 2 + 1) if (q := math.hypot(a, b * 2.3) + (soft(a + 40, b + 40, seed) - .5) * r * .9) < r}, 38)
def ribbon(o, L, seed, l, k, fork=False):            # one of the torn ribbons: its way out of the arm, (along, down) from its foot, how broad
    q = [noise2(seed, j, 9) for j in range(4)]; a = math.radians(o * (13 + 2 * k) + (q[0] - .5) * 12); out = []; n = round(L * 1.5)
    for i in range(n):
        g = i / n; u = g * L; m = math.tan(a) * u * (1 - .25 * g) + math.sin(u * (.1 + .07 * q[1]) + q[2] * 6) * (1 + 3.4 * g) - 6 * g ** 3 * (1 if o <= 0 else -.4); out.append((u, m, (.9 + .3 * l + .5 * k) * math.sin(math.pi * min(1, .16 + g * .9)) ** .75 * (.7 + .6 * soft(i * .7 + 30, seed * 9, 3)), g))
    return out
def torrent(c, me, k, size=1.0, f=None, many=None):  # what was pent up: it runs out of the blow in torn ribbons, no two alike, longer by step
    l = me.level; f = f or me.f; L = (18, 32, 44, 56)[k] * size; n = many or (3, 3, 5)[l - 1]; T = {1: 'Worw', 2: 'Wyrw', 3: 'Wipn'}[l]; x0, y0, t0 = me.x + 15 * f, me.y, c.t; z = random.randrange(50)
    R = [ribbon((j - (n - 1) / 2) / max(1, (n - 1) / 2), L * (1, .62, .88, .55, .78)[(j * 2 + z) % 5] if n > 3 else L * (.72, 1, .6)[(j + z) % 3], z + j, l, k) for j in range(n)]
    def d(sc, t):
        q = t - t0
        if q > 12: return
        head = min(1, .55 + q * .23); tail = max(0, (q - 3) / 9); px = {}
        for j, way in enumerate(R):
            for i, (u, m, w, g) in enumerate(way):
                if g > head or g < tail * (.8 + .3 * noise2(j, 2, z)): continue
                w *= (1 - tail * .5) * (min(1, (head - g) * 5 + .25)); m += math.sin(u * .22 - q * .9 + j) * 1.2 * g
                for v in range(math.floor(-w), math.ceil(w) + 1):
                    if abs(v) > w or soft(round(u) + 40, round(m + v) + 60, j) < tail * 1.15 + (.16 if g > .45 and abs(v) > w * .4 else 0): continue
                    e = abs(v) / max(.5, w); px[round(u * f), round(m * .8 + v) - 8] = T[0] if e < .4 and q < 5 and g > .12 else T[1] if e < .72 and q < 8 else T[2] if q < 9 else T[3]
        sc.put(Cell(ink(px) if q < 10 else px, True), x0, y0 + 2, shadow=False, z=5)
    c.each.append(d); mark = {}
    for j, way in enumerate(R):
        for u, m, w, g in way:
            if soft(u + 20, j * 11, z) < .38: continue
            for v in range(1 + (soft(u + 70, j * 5, z) > .5) + (g < .3)): mark[round(u * f), round(m * .42) + v] = 'u' if v else 'w' if soft(u + 5, j, 2) > .3 else 'g'
    lay_(c, x0, y0 + 2, mark)
    for i in range(4 + 2 * k): c.burst('dirt' if i % 2 else 'turf', x0 + L * i / (4 + 2 * k) * f, y0 + random.uniform(-5, 5), 1, 2, 1.6, 0 if f > 0 else 180, 90, lift=1.8, shape='chip' if i % 2 else 'leaf', rest=16, glow=False)
    if l == 3: [wisp(c, x0 + L * random.uniform(.2, 1) * f, y0, random.uniform(2, 14), f * .8, .8, 2.4, 20) for _ in range(5)]
    return L
def shrink(me, by=.3):
    for _ in range(12): me.swell += (.7 - me.swell) * by; yield
def pierce(c, me, far=62):                           # level 3, the last light: one long flat leap, the hot arm ahead, through all in its way
    keys.tap('light'); f = me.f; k = int(me.back); far = min(far, me.lim - me.x) if f > 0 else min(far, me.x - 24); x0 = me.x; yield from me.blow(Key(Pose(tilt=14, squat=6, chest=(0, -4, -6), rh=(5, 1, 6), rd=(0, 1, 0), lh=(7, 9, 2), pitch=8, jaw=.3, mane=1.6), 5, -4)); got = []
    FLY = Pose(BOUND, rh=(1, 19, 15), rd=(0, 1, 0), lh=(8, 6, 6), pitch=-6, jaw=1, tilt=10); t0 = c.t; R = [ribbon(o, 46, 7 + j, 3, .6) for j, o in enumerate((-.35, .1, .4))]
    def trail(sc, t):                                # torn off the arm, it stays where he flew and is eaten from behind
        q = t - t0
        if q > 13: return
        px = {}; end = me.at('rh')[0] * f + (me.x - x0) * f - 6 if q < 7 else trail.end; trail.end = end
        for j, way in enumerate(R):
            for u, m, w, g in way:
                a = end - u * 1.15
                if a < 6 or soft(round(a) + 30, j * 20, 5) < g * .5 + max(0, q - 5) * .1: continue
                w *= (1 - g) ** .6 * .95
                for v in range(math.floor(-w), math.ceil(w) + 1):
                    if abs(v) <= w: px[round(a * f), round(m * .7 * g + v) - 15 + j * 2] = 'W' if abs(v) < w * .35 and g < .5 and q < 7 else 'i' if g < .6 and q < 9 else 'p'
        sc.put(Cell(ink(px) if q < 10 else px, True), x0, me.y, shadow=False, z=-1)
    trail.end = 0; c.each.append(trail)
    for i in range(6):
        yield from me.blow(Key(FLY, 1, far / 6, 'line', lift=(5, 8, 8, 7, 4, 1)[i]))
        for g in ahead(c, 22, 15, 8):
            if g in got: continue
            got.append(g); j = len(got); rake(c, g.x, g.y, g.high, 3, -12, .8, f); g.hit(1.5 * f, 0, 0, 30, size=1.4) if g.big else g.toss((-34, -6, -20)[j % 3] * f, (0, 2, -8)[j % 3], 20, 15, 1); c.jolt = 2; c.stop = 1
    me.lift = 0; deeper(c, me) if got else None; skid(c, me.x + 6 * f, me.y + 1, f, 26); yield from me.blow(Key(Pose(LANDED, rh=(4, 17, 4), jaw=1), 4, 3), Key(me.rest, 6, how='both')); return got
def wild(c, me, i, up=0):                            # one light, c: the bitten arm and the free paw in turns, each step quicker
    k = int(me.back); n = (6, 5, 4, 3)[k]; keys.tap('light'); f = me.f
    if i % 2 == 0:
        slam = i // 2 % 2; a, m, b = ((W1, M1, S1), (W3, M3, S3))[slam]; b = Pose(b, rd=(-.3, 1, -.05), rh=(1, 18, 10)) if not slam else b; yield from me.blow(Key(a, n, -1)); yield from me.blow(Key(m, 1, 4, 'line', 'r'), Key(b, 1, 5 + k, 'line', 'r')); got = ahead(c, 25 + 2 * k, 13, 3); x, y, u = me.tip(1)
        if slam: c.thud(x, y, .5 + .25 * k); crater(c, round(x), me.y + 2, 9 + 3 * k, i)
    else: slam = 0; b = LS; yield from me.blow(Key(LWn, max(2, n - 1), -1)); yield from me.blow(Key(LS, 2, 5 + k, 'line', 'l')); got = ahead(c, 25, 13, 3)
    for j, g in enumerate(got):
        rake(c, g.x, g.y, g.high, me.level, (10, -50, 60)[1 if i % 2 else 2 * slam], .7 + .12 * k, f)
        if slam and not g.big: g.toss((18, -34)[j % 2] * f if j else 27 * f, (0, 11, -10)[j % 3], 8 + 3 * k, 13, 0)
        else: g.hit((1.0 + .3 * k) * f, 0, 0, 20 + 3 * k, size=.6 + .15 * k); g.vl += .05 * k * f
    c.stop = 1 if got else 0; deeper(c, me) if got else None; yield from me.blow(Key(Pose(b, chest=(0, 5, -2)), max(2, 4 - k), 1), Key(me.rest, max(2, 5 - k), how='both')); return got
def lets_go(c, me, k, group):                        # what the pent up force does to them: 1 shoved off, 2 thrown up and apart, 3 torn to pieces
    for j, g in enumerate(group):
        f = 1 if g.x > me.x else -1; g.flash = 0
        if g.big: g.hit((3 + 1.6 * k) * f * 2.2, 0, 0, 44, size=1.6); g.vl += .1 * k * f
        elif me.level == 3 and k == 3 and j < 3: g.wreck(1.5, 6, 1.3 * f)
        else: g.toss((20 + 9 * k - 15 * j) * f, (0, -9, 9)[j % 3], (0, 8, 14, 18)[k] if me.level > 1 else 7, 12 + 2 * k, 1 if me.level > 1 else 0, 1 + .2 * k)
def burst_out(c, me, size=1.0):                      # the heavy, c: he tears it open, all goes ahead through his arm
    k = int(me.back); l = me.level; T = Pose(HOWLED, tilt=-30, pitch=-35, rh=(5, 9, 21), rd=(0, .6, .8), lh=(1, 12, 20), chest=(0, -2, 0), mane=2); keys.tap('heavy')
    yield from me.blow(Key(Pose(WB, rh=(4, 9, 12), lh=(2, 11, 12)), 5, -2)); me.tremble = 1; yield from me.blow(Key(T, 5)); me.open = 1; me.to = 1; c.jolt = 2; c.burst({1: 'oouw', 2: 'spark', 3: 'eWWy'}[l], *me.tip(0), 8, 2.4, 270, 200, lift=2, shape='shard', rest=14, streak=0); [(g.hit(2.6 * (1 if g.x > me.x else -1), 0, 0, 24, scrap=False)) for g in near(c, me.x, me.y, 34, 15)]; yield from me.blow(Key(Pose(T, lh=(9, 5, 24), rh=(6, 5, 25)), 4, -5)); me.tremble = 0
    yield from me.blow(Key(Pose(W1, rh=(9, -4, 24)), 3, -2)); yield from me.blow(Key(M1, 1, 4, 'line', 'r'), Key(Pose(S1, rh=(1, 18, 10), rd=(0, 1, 0)), 1, 4, 'line', 'r')); L = torrent(c, me, k, size); c.jolt = 3 + k; c.stop = 1 + k; lets_go(c, me, k, sorted(ahead(c, 13 + L, 14, 2), key=lambda g: -abs(g.x - me.x)))
    me.back = 0; me.to = .06; c.go(shrink(me)); yield from me.blow(Key(Pose(S1, rh=(0, 18, 9), chest=(0, 6, -4), tilt=14), 6, 3), Key(Pose(S1, rh=(3, 15, 4), chest=(0, 4, -4), tilt=14), 3), Key(me.rest, 7, how='both'))
def beat(c, me, n):                                  # the light held, c: arm and trap beaten on the ground, left and right, each deeper; who is near is thrown off
    keys.press('light')
    for i in range(n):
        side = 1 if i % 2 else -1; k = int(me.back); S = Pose(S3, twist=-24 * side, rh=(3 - 4 * side, 16, 3.5)); yield from me.blow(Key(Pose(W3, twist=26 * side, rh=(6 + 3 * side, -2, 30), roll=8 * side), 7 - k, 1, 'both')); yield from me.blow(Key(T3, 1, 1, 'line', 'r'), Key(M3, 1, 1, 'line', 'r'), Key(S, 1, 1, 'line', 'r')); x, y, u = me.tip(1); c.thud(x, me.y, .8 + .25 * k); c.stop = 1; deeper(c, me); crater(c, round(x), me.y + 2, 10 + 4 * k, i)
        for j, g in enumerate(near(c, x, me.y, 16 + 4 * k, 15)): w = 1 if g.x > x else -1; g.hit(w * 2, 0, 0, 24) if g.big else g.toss((18 + 7 * k) * w * (1, .35, 1.5)[j % 3], (0, -9, 8)[j % 3], 7 + 3 * k, 12, 0)
        yield from me.blow(Key(Pose(S, squat=5), 3))
    keys.let('light'); yield from me.blow(Key(me.rest, 6, how='both'))
def hold_in(c, me, far=34):                          # the heavy held, c: he keeps the pain in, a step each breath, then leaps among them and it breaks out both ways
    m = CAP[me.level]; keys.press('heavy', m); H = Pose(tilt=16, squat=5, chest=(0, 1, -5), rh=(6, 14, 4), rd=(0, 1, 0), lh=(3, 13, 8), pitch=16, mane=1.8, rf=(6, -7, 0), lf=(6, -4, 0)); yield from me.blow(Key(H, 6)); me.tremble = 1; me.back = 0; f = me.f
    for i in range(m):
        deeper(c, me); keys.stage(i + 1); c.dust(me.x, me.y, 5 + i, 1 if i % 2 else -1)
        for j in range(9): h = math.sin(j / 11 * math.pi); me.p = Pose(H, squat=5 - 3 * h, chest=(0, 1 + (j % 2) * .6, -5 + 2 * h), tilt=16 - 5 * (i + 1) * h, jaw=.5 * (j > 5), mane=1.4 + .3 * i); me.tremble = 1; yield
    me.tremble = 0; keys.let('heavy'); yield from me.blow(Key(Pose(H, squat=7), 3, -3)); yield from me.blow(Key(Pose(W3, tilt=-10, lh=(4, 2, 30)), 4, far * .6, 'line', lift=15)); yield from me.blow(Key(Pose(M3, lh=(4, 14, 26)), 1, far * .2, 'line', 'r', lift=9), Key(Pose(S3, rh=(3, 16, 4), lh=(4, 15, 4), squat=6), 1, far * .2, 'line', 'r', lift=0)); k = int(me.back)
    L = torrent(c, me, k, .95, f); torrent(c, me, k, .8, -f, (2, 3, 4)[me.level - 1]); crater(c, round(me.x), me.y + 1, 18 + 4 * k, 3); c.thud(me.x + 12 * f, me.y, 1 + .3 * k); c.jolt = 7; c.stop = 3; me.open = 1; lets_go(c, me, k, sorted(near(c, me.x, me.y, 16 + L, 17), key=lambda g: -abs(g.x - me.x)))
    me.back = 0; c.go(shrink(me, .25)); yield from me.blow(Key(Pose(S3, squat=6, rh=(3, 16, 3), lh=(4, 15, 3)), 8, 1), Key(me.rest, 9, how='both'))
def cstage(l, spots, x): c, me, F = stage_(l, spots, x, back=0); me.lim = 134; me.swell = .7; return c, me, F
def c_light(l):
    spots = (((90, 72), (120, 66)), ((88, 72), (116, 65), (124, 81)), ((88, 72), (114, 64), (128, 80)))[l - 1]; c, me, F = cstage(l, spots, 48)
    def s():
        keys.say('it bites his own arm: each hit, deeper'); yield from me.stand(8); yield from to_(c, me, F[0], 27); yield from wild(c, me, 0); keys.say('the deeper it sits, the quicker he strikes')
        for i in range(1, 1 + l if l < 3 else 3): yield from to_(c, me, F[0], 27); yield from wild(c, me, i)
        if l == 3: yield from me.stand(4); me.dir = 'right'; keys.say('level 3: then a leap, right through them'); yield from to_(c, me, F[0], 34); yield from pierce(c, me)
        yield from me.stand((9, 6, 2)[l - 1]); x = (54, 54, 90)[l - 1]; w = 1 if x >= me.x else -1; yield from me.go(x - me.x, 0, 3.6, abs(x - me.x) > 26); me.dir = 'right' if l < 3 else 'left'; me.back = 0; me.swell = .7; [(setattr(f, 'way', (me.x + (30 + 17 * i) * me.f, 70 + 6 * (i % 2))), setattr(f, 'speed', 1.6)) for i, f in enumerate(F)]; yield from me.settle(4); keys.say('hold light: he beats it on the ground, deeper'); yield from beat(c, me, (2, 3, 4)[l - 1]); yield from me.stand(3); me.back = 0; c.go(shrink(me)); again(c, spots); yield from home(c, me, 48, 72)
    return film(c, s())
def c_heavy(l):
    spots = (((86, 72), (118, 67)), ((86, 72), (114, 65), (122, 81)), ((86, 72), (114, 64), (124, 81)))[l - 1]; c, me, F = cstage(l, spots, 46)
    def s():
        keys.say('light drives it in: the arm swells'); yield from me.stand(4)
        for i in range(CAP[l]): yield from to_(c, me, F[0], 27); yield from wild(c, me, i % 2, .4)
        keys.say('heavy: torn open, all of it goes ahead'); F[0].way = None; [nears(g, me, 44, 1.4, (0, -8, 8)[i]) for i, g in enumerate(F) if i]; yield from burst_out(c, me); yield from me.stand(3); X = 58; yield from me.go(X - me.x, 72 - me.y, 4, True); me.dir = 'right'; live = [f for f in F if not f.hidden]
        N = [Mob(c, -12, 76)] + ([] if len(live) > 1 else [Mob(c, 184, 68), Mob(c, 200, 80)][:1 + (l > 1)]); live = N + live
        for g, (x, y) in zip(sorted(live, key=lambda g: g.x), ((66, 77), (118, 66), (128, 80), (150, 72))): g.way = (x, y) if x > 70 else (22, 77); g.speed = max(1.2, abs(g.x - x) / 40)
        keys.say('hold heavy: he keeps the pain in, step by step'); c.go(after(12, follow(live[0], me))); yield from hold_in(c, me); keys.say(('then in among them: it breaks out both ways', 'then in among them: it breaks out both ways', 'in among them: nothing round him stands')[l - 1]); again(c, spots, 40); yield from home(c, me, 46, 72)
    return film(c, s())
def follow(f, me): nears(f, me, 22, .9, 3); yield
def c_big(l):
    c, me, (B,) = cstage(l, ((112, 72, True),), 48)
    def s():
        keys.say('a big one shakes off the first blows'); nears(B, me, 30, .4); yield from me.stand(8)
        for i in range(3): yield from to_(c, me, B, 29); yield from wild(c, me, i); keys.say('the pain grows, so do the blows') if i == 1 else None
        keys.say('heavy: it is thrown back on its heels'); B.way = None; yield from burst_out(c, me); yield from me.stand(6); keys.say('and he is at it before it stands'); yield from me.dash(24, 8); yield from wild(c, me, 1); yield from wild(c, me, 0); yield from me.stand(4); me.back = 0; c.go(shrink(me)); B.way = (112, 72); B.speed = 1; B.look = 'left'; yield from home(c, me, 48, 72, 16)
    return film(c, s())
def c_fight(l):
    spots = ((110, 72), (138, 80), (20, 67)); c, me, F = stage_(l, (*spots, (200, 71, True), (204, 80)), 62, back=0); me.lim = 122; me.swell = .7
    def s():
        A, B, C, G, E = F; keys.say('every hit drives it deeper'); nears(C, me, 25, .6); nears(B, me, 50, .5, 5); yield from me.stand(5); yield from to_(c, me, A, 27); yield from wild(c, me, 0); yield from to_(c, me, C, 27); yield from wild(c, me, 1); me.dir = 'right'; A.way = (me.x + 34, 72); A.speed = 2; B.way = (me.x + 54, 78); B.speed = 2; yield from me.stand(3); keys.say('a leap through all of them: full'); yield from pierce(c, me, 66)
        G.way = (me.x + 42, 71); G.speed = 2.2; me.dir = 'left'; keys.say('full: heavy lets it go, ahead of him'); yield from burst_out(c, me); G.way = lambda: (me.x + 25, 71); G.speed = 2.4; yield from me.stand(2); me.dir = 'right'; G.x = min(G.x, me.x + 30); G.stunned = 0; G.vl = -.3; yield from me.struck(-1, 9); G.way = (138, 70); yield from me.go(84 - me.x, 0, 4.2, True); me.dir = 'right'
        E.way = lambda: (me.x + 40, 80); E.speed = 2.6; N = Mob(c, -12, 66); N.way = lambda: (me.x - 26, 67); N.speed = 1.6; keys.say('hold heavy: he keeps it in, they close in'); G.way = lambda: (me.x + 44, 70); G.speed = .8; yield from hold_in(c, me, 20); G.way = (200, 71); G.speed = 1.2; again(c, spots, 28); yield from home(c, me, 62, 72)
    return film(c, s())
_A = 'arms a_light a_heavy a_big a_fight b_light b_heavy b_big b_fight c_light c_heavy c_big c_fight'.split()
SCENES = {n: globals()[n] for n in _A}; LEVELS = {f'{s}_{n}': v for s in 'abc' for n, v in (('big', (2,)), ('fight', (3,)))}
