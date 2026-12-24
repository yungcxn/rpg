# claws.py: the werewolf's Bare Claws, three levels: chipped horn, black sickles, three blades of his own. sets: a Left in the Wound,
# b The Beast Rises, c Torn Sod (plans/form-wolf.txt 1)
from scene import *
from keys import tap, press, stage as pip, let, stick, say
# a claw: length, width at the root, curl in degrees over its length, tones (lit edge, body, back, root), teeth on its back
BLADE = {1: ((5, 1.5, 45, 'ssouu', 0), (7, 1.7, 40, 'WsouW', 0), (6, 1.5, 55, 'ssouu', 0)),
         2: ((13, 2.4, 80, 'nkkkr', 0), (17, 2.7, 70, 'nkkkr', 0), (11, 2.2, 90, 'nkkkr', 0)),
         3: ((17, 3.1, 85, 'WWybb', 0), (23, 2.1, 40, 'WWybb', 0), (15, 2.4, 60, 'WWybb', 1))}
GAP = (0, 1.9, 2.3, 2.8); FAN = (0, 24, 27, 31); ORDER = (1, 0, 2)
CUT = {1: 'ssou', 2: 'rkkw', 3: 'WWyb'}; CHIP = {1: 'Wssuu', 2: 'Wsorr', 3: 'WWWyb'}
def unit(v): return v / (np.linalg.norm(v) + 1e-6)
np, N4 = beast.np, beast.N4
def blade(pts, lv, j):                              # a claw along px points, root first: outlined, lit on its upper edge
    L, w0, _, tone, teeth = BLADE[lv][j]; o, n = {}, len(pts); step = max(1, n - 1)
    for i in range(step * 4):
        k = i / (step * 4); a, b = pts[int(k * step)], pts[min(n - 1, int(k * step) + 1)]; q = k * step % 1; x, y = lerp(a[0], b[0], q), lerp(a[1], b[1], q); d = math.dist(a, b) or 1; u, v = -(b[1] - a[1]) / d, (b[0] - a[0]) / d
        if v > 0 or (v == 0 and u > 0): u, v = -u, -v
        w = w0 * (1 - k ** 1.6) + .3; w += 1.6 * (teeth and .2 < k < .8 and int(k * 9) % 2); e = -w / 2 if not teeth else -w0 * (1 - k ** 1.6) / 2
        while e <= w / 2: r = (e + w / 2) / w; o[round(x + u * e), round(y + v * e)] = tone[4] if k < .16 else tone[0] if r > .62 else tone[1] if r > .34 and lv != 3 or r > .45 else tone[2] if lv == 3 else tone[3] if k < .4 else tone[2]; e += .45
    if lv == 2:
        x, y = pts[-1][:2]; o[round(x), round(y)] = 'y'
        for k in (.38, .46, .54): x, y = pts[round(k * step)][:2]; o[round(x), round(y)] = 'b' if k < .5 else 'y'
    return o
def lone(lv, j, ang, size=1.0):                     # a claw off the paw, its point at 0,0 and flying toward ang
    L, _, curl, *_ = BLADE[lv][j]; L = max(4, L * size); a, x, y, pts = math.radians(ang), 0., 0., [(0, 0)]
    for i in range(round(L)): x -= math.cos(a); y -= math.sin(a); a -= math.radians(curl * .6 / L); pts.append((x, y))
    return ink(blade(pts[::-1], lv, j))
def eroded(px, k, seed=0): return px if k <= 0 else {q: c for q, c in px.items() if soft(q[0] + seed, q[1] * 1.7 + seed, seed) > k}
class Claws(Wolf):
    floor = 4                                       # a smear ends here, px under his feet; game/claws_moves.py: lower when he strikes towards us
    """n: how many claws each paw still has. drum: which claw is lifted at rest. own smears by level"""
    def __init__(s, c, x, y, level, dir='right'):
        super().__init__(c, x, y, level, dir); s.n = dict(r=3, l=3); s.drum = 0; s.gleam = -9; s.props, s.paint, s.cl = s._grow, s._ink, ((.5, 'k', 1), (.5, 'k', 1)); s.key = lambda me: (me.n['r'], me.n['l'], me.drum); s.over = [s._gleam]; s.was = {}; s.quiet = False
    def _grow(s, B, F, me):
        F.cp = {}
        for p, kind, side, d, home in B.stamps:
            h = 'r' if side < 0 else 'l'; base = V(*(F.rh if side < 0 else F.lh)); d = V(*d)
            flat = base[2] < 5 and (home or d[2] < -.5)          # a paw that carries him: the claws arch ahead of it
            if flat: d = V(side * .12, .9, (0, .1, .45, .5)[s.level])
            elif home: d = V(0, .8, (0, -.6, -.35, -.05)[s.level])
            d = unit(d); c0 = V(0, -.45, -.9) if not flat else V(0, 0, -1); c = c0 - d * (c0 @ d)
            if np.linalg.norm(c) < .25: c = V(0, -1, .2) - d * (V(0, -1, .2) @ d)
            c = unit(c); w = np.cross(d, c)
            for r, j in enumerate(ORDER):
                L, _, curl, *_ = BLADE[s.level][j]; full = r < s.n[h]; L = 2 if not full else 2 if s.level == 1 and h == 'r' and j == 1 else L; o = (j - 1); a = math.radians(o * FAN[s.level] - (32 if s.drum == j + 1 and home and flat else 0)); q = base + w * o * GAP[s.level] + d * .8; way = [q]
                for i in range(max(1, L)): e = a + math.radians(curl) * i / L; q = q + d * math.cos(e) + c * math.sin(e); q = V(q[0], q[1], max(.2, q[2])); way.append(q)
                F.cp[h, j] = (way, full)
    def _ink(s, px, F, S, dep, me):
        mine = set()
        for (h, j), (way, full) in sorted(F.cp.items(), key=lambda q: S(q[1][0][0])[2]):
            pts = [S(p) for p in way]; near = pts[0][2]; b = blade([(p[0], p[1] - 1) for p in pts], s.level, j) if full else {(round(p[0]), round(p[1]) - 1): v for p, v in zip(pts, 'rrw')}     # torn out: a raw red root
            b = {q: c for q, c in b.items() if dep.get(q, -99) < near + 3 and q[1] <= 2}
            for q, c in ink(b).items():
                if q in b or (q in mine or (dep.get(q, -99) < near + 1 and px.get(q) != 'W')) and q[1] <= 3: px[q] = c
            mine |= set(b)
    def tip(s, h='r', j=1, k=1.0): s.at('rh'); way = s.F.cp[h, j][0]; a, b, _ = s.F.S(way[round((len(way) - 1) * k)]); return s.x + a, s.y, -b + s.lift
    def _gleam(s, me):                              # light runs down a blade
        k = s.c.t - s.gleam
        if s.level != 3 or not 0 <= k < 9 or s.F is None: return {}
        h, j = s.lit_; way, full = s.F.cp[h, j]; a, b, _ = s.F.S(way[min(len(way) - 1, round(k / 6 * (len(way) - 1)))]); a, b = round(a), round(b) - 1
        if not full: return {}
        n = 1 if k < 6 else (3, 2, 1)[k - 6]; return {(a + i * u, b + i * v): 'W' for i in range(n + 1) for u, v in N4 if i < n + (v != 0)} if b < 1 else {}
    def tick(s):
        super().tick(); c, t = s.c, s.c.t
        if s.quiet: return
        rest = s.calm and s.p is s.rest and not s.vx; s.drum = 0
        if rest and s.level == 2:
            q = t % 44
            if q < 12: s.drum = q // 4 + 1 if q % 4 < 2 else 0
            if q < 12 and q % 4 == 2: x, y, u = s.tip('r', q // 4); c.burst('spark', x, y + 2, 1, 4, 1.5, 0 if s.f > 0 else 180, 200, lift=1.3, life=9, streak=3); mark(c, {(0, 0): 'w', (1, 0): 'w', (0, 1): 'g', (1, 1): 'g', (2, 0): 'g'}, x, y + 1, 30)
        if s.level == 3 and t % 23 == 5: s.gleam, s.lit_ = t, ('r', 1) if t % 2 else ('r', 0)
        if rest and s.level == 3 and t % 9 == 3:
            x, y, u = s.tip('r', t // 9 % 3, .8); mark(c, {(i, -(i // 4)): 'g' if i % 4 == 3 else 'w' for i in range(6)}, x - 3, y + 2, 26)
            for i in range(2): c.bit(x + random.uniform(-3, 3), y + 2, 5 + 3 * i, random.uniform(-.3, .5), 0, .75, .07, 26, 'llgg', shape='quill', sway=.35, rest=14, glow=False)
        if rest and s.level == 1 and t % 31 == 7: x, y, u = s.tip('r', 0); c.burst('Wsou', x, y + 1, 2, 2, .7, 0, 200, lift=1.1, life=14, shape='chip', rest=24)
        for h in 'rl':                                  # a paw without claws bleeds a little
            if not s.n[h] and t % 11 == (h == 'l') * 5: x, y, u = s.tip(h, 1); c.bit(x, y + 1, u, 0, 0, 0, .2, 22, 'rrw', shape='dot', rest=18, glow=False)
    def ribbons(s, h, n=4, claws=3):                # 1 three thin torn scratches, 2 black sickles with a red edge, 3 white moons
        T = [q for q in s.trail if h in q[5] and s.c.t - q[6] < n]; hi = s.c.t
        if len(T) < 3: return {}
        if hi - T[-1][6] > 0 and h in s.was: return eroded(s.was[h][0], .3 + .2 * (hi - T[-1][6]), hi) if hi - T[-1][6] < 4 else {}
        k = 3 if h == 'r' else 4; pts = [(q[0] + q[k][0] - s.x, q[k][1] - q[2] + s.lift) for q in T]; way = []
        for (a, b), (d, e) in zip(pts, pts[1:]): m = max(1, round(math.dist((a, b), (d, e)) * (1.8 + 1.1 * s.level))); way += [(a + (d - a) * j / m, b + (e - b) * j / m) for j in range(m)]
        way.append(pts[-1]); N = len(way); o = {}; sh = s.at('rs' if h == 'r' else 'ls'); lv = s.level; R = ((3, 6, 9), (4, 8.5, 13), (6, 13, 21))[lv - 1]; W = (.9, 1.9, 2.3)[lv - 1]; T3 = CUT[lv]
        for r, j in zip(range(s.n[h] or 0), (1, 0, 2)):
            for i in range(N):
                u = (i + 1) / N; start = (.12, 0, .3)[j]
                if u < start: continue
                f = (u - start) / (1 - start); w = W * math.sin(math.pi * min(1, f * .55 + .08)) * (1.15 if j == 1 else .85); d = math.dist(way[i], sh) or 1; ex, ey = (way[i][0] - sh[0]) / d, (way[i][1] - sh[1]) / d; e = -w
                if lv == 1 and noise2(i // 3, j, 7) < .3 * (1 - f): continue
                while e <= w: z = e / max(.1, w); p = round(way[i][0] + ex * (R[j] + e)), round(way[i][1] + ey * (R[j] + e)); e += .45; o[p] = (T3[0] if z > (.45 if lv == 2 else .1) else T3[1]) if f > .55 else (T3[1] if z > 0 else T3[2]) if f > .25 else T3[2] if z > 0 else T3[3]
        o = {q: c for q, c in o.items() if q[1] <= s.floor}; s.was[h] = (o,); return o
def mark(c, px, x, y, life=44, wait=0):             # torn turf: lies, then closes
    t0 = c.t + wait; seed = round(x * 7 + y) % 97
    def d(sc, t):
        k = t - t0
        if 0 <= k < life: sc.flat(Cell(eroded(px, (k - life + 16) / 16, seed)), x, y)
    c.each.append(d)
def gouges(L, lv, seed, gap=4.0, fan=0, whole=False):   # px of three claw furrows from 0 on: bent, forked, of unequal length, clods at the rim. fan: from 18 px on they part
    px = {}
    def put(q, v, w):
        v = round(v); [px.__setitem__((q, v + e), 'w') for e in range(w)]; px.setdefault((q, v + w), 'u' if noise2(q // 2, v, seed) > .35 else 'g'); q % 5 < 3 and px.setdefault((q, v - 1), 'g')
    for j in (-1, 0, 1):
        a, b = (0, L) if whole else (L * (.2, 0, .09)[j + 1], L * (.78, 1, .6)[j + 1]); line = lambda q: j * (gap + fan * max(0, min(24, q - 18)) / 24) + 2.2 * math.sin(q * .085 + j * 1.9 + seed) + 4 * (soft(q * .3, j * 7 + 20, seed) - .5)
        for q in range(round(a), round(b)):
            z = min(q - a, b - q)
            if noise2(q // 3, j, seed) > .1: put(q, line(q), 1 + (z > 4 and soft(q * .7, j * 8 + 30, seed) > .42) + (lv > 2 and z > 8 and soft(q * .7, j * 8 + 50, seed) > .5))
            if noise2(q, j, seed + 5) > .94: v = round(line(q)) + 3 * (1 if q % 2 else -1); px[q, v] = px[q + 1, v] = 'u'; px[q, v + 1] = 'w'
        for q0 in range(round(a) + 8 + 5 * (j + 1), round(b) - 7, 23):
            for i in range(6 + lv + q0 % 4): put(q0 + i, line(q0) + (1 if noise2(q0, j, seed) > .5 else -1) * i * .62, 1)
    return px
def rakes(c, x0, x1, y, lv, life=42, wait=0):       # furrows on the ground, from x0 to x1
    f = 1 if x1 > x0 else -1; mark(c, {(q * f, v): w for (q, v), w in gouges(abs(x1 - x0), lv, round(x0 * 3 + x1) % 41).items()}, x0, y, life, wait)
def gash(c, foe, ang, lv, size=1.0, up=None):       # the claws' own burst on a body: three cuts, opened along the blow, then torn in the middle
    t0 = c.t; a = math.radians(ang); L, W, G = ((8, 1.2, 4.5), (12, 1.9, 5.5), (17, 1.8, 7.5))[lv - 1]; L *= size; T = CUT[lv]; u, v = math.cos(a), math.sin(a); high = foe.high if up is None else up
    def d(sc, t):
        k = t - t0
        if k > 6: return
        px = {}
        for j in (-1, 0, 1):
            l = L * (1 if j == 0 else .72); hi_ = (-.1, .8, 1, 1, 1, 1, 1)[k] if j < 1 else (-.5, .3, 1, 1, 1, 1, 1)[k]
            for i in range(-round(l), round(l * hi_) + 1):
                z = i / l; w = W * (1 - z * z) * (1, 1.2, 1, .8, .7, .55, .4)[k]
                if k > 3 and abs(z) < (k - 3) * .25: continue
                bow = 2.5 * (1 - z * z); e = -w
                while e <= w: o = j * G + e - bow; px[round(u * i - v * o), round(v * i + u * o)] = ('s' if lv == 2 and k < 2 else T[0]) if k < 3 and e > -w * .2 else T[1] if k < 4 else T[2]; e += .5
        sc.put(Cell(ink(px) if k < 5 else px, True), foe.x, foe.y + 2, lift=high + foe.lift, shadow=False, z=6)
    c.each.append(d); way = 0 if u > 0 else 180
    if lv == 1: c.burst('Wssuu', foe.x, foe.y + 2, high, round(6 * size), 1.9, way, 120, lift=1.5, shape='chip', life=20, rest=22, streak=0)
    if lv == 2: c.burst('Wssor', foe.x, foe.y + 2, high, round(9 * size), 3, way, 110, lift=1.5, life=15); c.burst('bkkw', foe.x, foe.y + 2, high, 3, 1.8, way, 90, lift=2, shape='shard', rest=26, streak=0)
    if lv == 3: c.burst('WWWyb', foe.x, foe.y + 2, high, round(9 * size), 3.4, way, 120, lift=1.6, shape='quill', life=18, rest=20, streak=0); c.burst('WWyb', foe.x, foe.y + 2, high, 5, 3.8, way, 60, lift=1, life=11)
class Mob(Foe):
    """stuck: claws in it, (x, y round its feet, angle it flew, level, which). it rocks when hit, keeps 17 px of its own"""
    def __init__(s, c, x, y, big=False, dir='left'): super().__init__(c, x, y, big, dir); s.stuck = []; s.lv = 0; s.speed = .45
    def cell(s):
        o, s.over, q = s.over, [], None; tn, s.turn = s.turn, 0; ln, s.lean = s.lean, s.lean if abs(s.lean) > .02 else 0; q = super().cell(); px = dict(q.px); s.over, s.turn, s.lean = o, tn, ln
        for x, y, a, lv, j in s.stuck: px.update({(x + u, y + v): w for (u, v), w in lone(lv, j, a, .8).items()})
        q = Cell(px, q.glow)
        if s.turn: q = Cell({(x, y - s.high): v for (x, y), v in rot(Cell({(x, y + s.high): v for (x, y), v in q.px.items()}), s.turn).px.items()}, q.glow)
        [q.px.update(g(s)) for g in s.over]; return q
    def stick(s, way, lv, n=1):
        for _ in range(n):
            i = len(s.stuck); q = ((-5, -9, 28), (3, -13, 62), (-2, -5, 8), (6, -9, 40), (-7, -13, 50), (1, -8, 20))[i % 6]; h = 1.35 if s.big else 1
            s.stuck.append((round(q[0] * way * h), round(q[1] * h), q[2] if way > 0 else 180 - q[2], lv, i % 3))
    def hit(s, vx=1.5, *a, **k): super().hit(vx, *a, **k); s.flash = 1; s.lv += max(-.17, min(.17, vx * .05)); s.sq = .88
    def tick(s):
        super().tick(); s.lean += s.lv; s.lv = (s.lv - s.lean * .22) * .74; s.sq += (1 - s.sq) * .3
        s.flat = max(0, getattr(s, 'flat', 0) - 1); s.sq = min(s.sq, .45) if s.flat else s.sq
        if s.lift <= 0 and not s.grip and not s.hidden and not getattr(s, 'knot', 0):
            for o in s.c.foes:
                d = s.x - o.x; m = 17 + 6 * (s.big or o.big)
                if o is not s and not o.hidden and o.lift < 6 and abs(d) < m and abs(s.y - o.y) < 9: s.x += (1 if d > 0 or (d == 0 and id(s) > id(o)) else -1) * min(1.1, (m - abs(d)) * .3) * (.3 if s.big else 1)
        s.seen = getattr(s, 'seen', False) or 20 < s.x < 156
        if s.seen and not s.grip and not getattr(s, 'off', 0): s.x = max(17, min(159, s.x))
    def nears(s, me, gap=26, speed=.45, dy=0): s.way = lambda: (me.x + (gap if s.x > me.x else -gap), me.y + dy); s.speed = speed; return s
    def wreck(s, power=1.8, n=11, way=0):
        if s.hidden: return
        s.stunned = 0; s.sq = 1; s.lean = 0; s.stuck = []; shatter(s.c, s, n, power, None, 1.9, 16, 3, way); s.c.burst('ember', s.x, s.y, s.high, 8, 2.4, lift=1.5, life=14); s.c.puff(s.x, s.y, s.high, 5, 'Wyyb', 13, vu=.5)
def flee(c, *T, speed=1.7):                         # small ones have seen enough: off, away from him
    for f in T or c.foes: f.off = f.knot = True; f.way = (-30 if f.x < c.me.x else 206, f.y); f.speed = speed
LONG, SAW = [320], []
def film(c, g, *more):                              # as long as its script runs, to the frame
    end = []
    def whole(): yield from g; end.append(len(c.sc.frames) + 1)
    c.scripts = []; pass
    for q in more: c.each.append(lambda sc, t, q=q: next(q, None))
    n = LONG[0]; c.run(whole(), n=n); c.sc._close(); SAW.append((end[0] if end else n, c)); return c.sc.frames[:end[0] if end else n]
def arms(l):
    c = Stage(176, 100); me = Claws(c, 40, 64, l)
    def s():
        yield from me.stand(24); yield from me.go(26, speed=2); yield from me.stand(4); yield from me.go(52, run=True); yield from me.stand(4)
        for i in range(24): me.p = P(spin=(i + 1) * 15); me.calm = True; yield
        me.dir = 'left'; yield from me.go(-78, run=True); me.dir = 'right'; yield from me.stand(12)
    return film(c, s())
# ---- what the sets share
def mir(p):                                         # the same pose with the other paw
    q = P(p); q.rh, q.lh, q.rd, q.ld, q.rf, q.lf, q.twist, q.roll = p.lh, p.rh, p.ld, p.rd, p.lf, p.rf, -p.twist, -p.roll; return q
RAKE_W = P(tilt=-16, twist=-30, rh=(9, -4, 21), lh=(7, 9, 3), chest=(0, -2, 0), hip=(0, -1, 0), rf=(5, -9, 0), lf=(5, -2, 0), pitch=-6, jaw=.3)
RAKE = P(tilt=8, twist=32, rh=(1, 17, 9), lh=(8, 3, 4), chest=(0, 3, -1), rf=(5, -10, 0), lf=(5, 1, 0), jaw=1)
RAKE_E = P(tilt=12, twist=40, rh=(-5, 12, 4), lh=(8, 0, 5), chest=(0, 3, -2), rf=(5, -10, 0), lf=(5, 2, 0), jaw=1, tail=(4, 0))
LEG_W = P(tilt=6, twist=-34, rh=(15, -5, 7), lh=(7, 10, 2), squat=3, chest=(0, -1, -3), rf=(5, -8, 0), lf=(6, -1, 0), pitch=4, jaw=.3)
LEG = P(tilt=12, twist=30, rh=(5, 17, 4), lh=(8, 2, 3), squat=4, chest=(0, 3, -4), rf=(5, -10, 0), lf=(6, 1, 0), jaw=1)
LEG_E = P(tilt=12, twist=44, rh=(-8, 12, 5), lh=(9, -1, 5), squat=3, chest=(0, 3, -3), rf=(5, -10, 0), lf=(6, 1, 0), jaw=.6)
BOTH_W = P(tilt=-26, rh=(13, 0, 24), lh=(13, 1, 25), chest=(0, -1, 1), rf=(6, -8, 0), lf=(6, -5, 0), pitch=-12, jaw=.6, mane=1.6)
BOTH = P(tilt=10, rh=(3, 17, 10), lh=(3, 17, 12), chest=(0, 4, -1), rf=(5, -11, 0), lf=(5, -6, 0), jaw=1, tail=(5, 0), mane=1.6)
BOTH_E = P(tilt=14, rh=(-3, 11, 4), lh=(-2, 12, 5), chest=(0, 4, -3), rf=(5, -11, 0), lf=(5, -6, 0), jaw=1, tail=(5, 0))
HOOKED = P(tilt=10, rh=(4, 16, 11), lh=(4, 16, 13), chest=(0, 3, -1), squat=2, rf=(6, -9, 0), lf=(6, -6, 0), jaw=.4, pitch=8, mane=1.8)
TORN = P(tilt=-22, twist=26, rh=(14, -7, 8), lh=(13, -1, 9), chest=(0, -4, 0), squat=2, rf=(6, -9, 0), lf=(6, 0, 0), jaw=1, pitch=-14, mane=2, tail=(-2, 0))      # the pull ends beside the hips, never before his face
TORN_E = P(tilt=-6, twist=-14, rh=(12, -4, 3), lh=(12, 1, 5), chest=(0, -3, -3), squat=6, rf=(6, -8, 0), lf=(6, -1, 0), jaw=.7, pitch=4, mane=1.7, tail=(4, 0))    # his weight goes on back and down
HOWL = P(tilt=-34, rh=(13, 5, 9), lh=(13, 6, 11), chest=(0, -2, 1), squat=2, rf=(6, -8, 0), lf=(6, -3, 0), jaw=1, pitch=-34, mane=2, tail=(-3, 0))
CATCH = P(tilt=-14, twist=-20, rh=(13, 1, 12), lh=(13, -5, 9), chest=(0, -4, -1), squat=3, rf=(6, -10, 0), lf=(6, -1, 0), jaw=.6, pitch=8, mane=1.7)
class Claws(Claws):
    @property
    def reach(s): return (25, 30, 38)[s.level - 1]
    def blow(s, W, S, E, h, hit, wind=6, go=7, rest=4, how='line', lift=None):
        yield from s.play(Key(W, wind, -3, 'both', lift=lift)); yield from s.play(Key(S, 2, go, how, h, lift=lift)); [hit(f) for f in s.found()]; yield from s.play(Key(E, 2, 2, 'out', h), Key(E, rest, 1))
    def found(s, more=0, back=0): return ahead(s.c, s.reach + more, 12, back)
    def close(s, gap=None, speed=1.9, most=44, run=False, hold=None):      # to the nearest before him till the blow will land
        gap = gap or s.reach + 2; d = lambda: min(((f.x - s.x) * s.f for f in s.c.foes if not f.hidden and (f.x - s.x) * s.f > 0 and abs(f.y - s.y) < 13), default=99); g = s.go(120 * s.f, 0, 3.4 if run else speed, run, hold)
        for i in range(most):
            if d() <= gap or not 26 < s.x + 3 * s.f < 150 or next(g, 1) is not None: return
            yield
    def full(s): return s.n['r'] + s.n['l']
    def shake(s, n):
        s.tremble = 1; yield from wait(n); s.tremble = 0
# ---- a Left in the Wound
def leave(me, h, many=1):                           # the blow of one paw: a claw stays in it; bare, he only shoves
    def on(f):
        n = min(many, me.n[h]); lv = me.level
        if not n: f.hit(2.6 * me.f, 0, .7, 12, scrap=False); me.c.dust(f.x, f.y, 7, me.f); me.c.burst('Wyyb', f.x, f.y + 2, f.high, 4, 1.6, 0 if me.f > 0 else 180, 90, shape='flake', life=10); return
        me.n[h] -= n; f.stick(me.f, lv, n); f.hit(1.5 * me.f, 0, 0, 22); gash(me.c, f, 32 if me.f > 0 else 148, lv, .75 + .12 * n)
    return on
def one(me, h, many=1, wind=6, rest=4):
    hit = leave(me, h, many); left = [1]
    def on(f): left and (left.pop(), hit(f))        # the claw stays in the first one it meets
    F_ = (RAKE_W, RAKE, RAKE_E); yield from me.blow(*(F_ if h == 'r' else map(mir, F_)), h, on, wind, 7, rest)
def flurry(me):                                     # held: jab after jab, high, low, from below, till both paws are bare. 3: two claws a jab
    J = ((RAKE_W.mix(RAKE, .3), RAKE, RAKE.mix(RAKE_E, .6)), tuple(map(mir, (LEG_W.mix(LEG, .3), LEG, LEG.mix(LEG_E, .5)))), (BEL_W.mix(BEL, .3), BEL, BEL.mix(BEL_E, .7)), tuple(map(mir, (RAKE_W.mix(RAKE, .3), RAKE, RAKE.mix(RAKE_E, .6)))))
    for i in range(10):
        if not me.full(): break
        h = 'rl'[i % 2]
        if not me.n[h]: continue
        d = min(((f.x - me.x) * me.f for f in me.c.foes if not f.hidden and (f.x - me.x) * me.f > 0), default=0); yield from me.blow(*J[i % 4], h, leave(me, h, 1 + (me.level == 3)), 2, max(-2, min(7, d - me.reach + 8)), 0)
def regrow(me):
    me.n = dict(r=3, l=3); [mark(me.c, {(0, 0): 'w'}, me.x, me.y, 1)]
    for h in 'rl': x, y, u = me.tip(h, 1, .5); me.c.burst(CHIP[me.level], x, y + 1, u, 7, 1.6, lift=1.2, life=12, streak=3)
def toss(c, f, x1, y1, hi, n, turn, end=None, lie=0):   # thrown in one arc that is seen whole; it hangs at the top, may lie on its back, gets up
    f.grip = f.held_ = True; f.shake = 0; f.lean = f.lv = 0; x0, y0, u0 = f.x, f.y, f.lift; f.stunned = n + lie + 8
    for i in range(n): k = (i + 1) / n; f.x, f.y, f.lift, f.turn = lerp(x0, x1, k), lerp(y0, y1, k), lerp(u0, 0, k) + 4 * hi * k * (1 - k), turn * k ** 1.2; yield
    f.lift = 0; c.thud(f.x, f.y, .8); f.grip = f.held_ = False
    if end: end(f)
    if f.hidden: return
    f.grip = True
    for i in range(lie): f.lean = .12 * math.sin(i * .9); yield
    for i in range(5 if turn % 360 else 0): k = (i + 1) / 5; f.turn = turn + math.copysign(360 - abs(turn) % 360, turn) * k; f.lift = 5 * math.sin(k * math.pi); yield
    f.grip = None; f.turn = f.lean = f.lift = 0
def rip(me):                                        # heavy: into what sticks, and all of it out, back past his hips
    c, lv = me.c, me.level; T = [f for f in me.found(6) if f.stuck]
    yield from me.play(Key(BOTH_W.mix(HOOKED, .4), 4, -2, 'both'), Key(HOOKED, 3, 6, 'snap', 'rl'))
    for f in T: f.held_ = True; f.shake = 1; f.stunned = 30
    me.tremble = 1; yield from me.play(Key(P(HOOKED, tilt=2, squat=4, chest=(0, 0, -1), rh=(6, 13, 9), lh=(6, 13, 11), jaw=.2), (6, 7, 9)[lv - 1], -2)); me.tremble = 0
    yield from me.play(Key(P(TORN, twist=0, rh=(12, 5, 15), lh=(12, 6, 16)), 1, -2, 'line', 'rl'), Key(TORN, 2, -4, 'line', 'rl'))
    for f in T:
        k = len(f.stuck); f.stuck = []; f.shake = 0; f.held_ = False; gash(c, f, -28 if me.f > 0 else 208, lv, 1 + .12 * k)
        for i in range(k): c.burst(CHIP[lv], f.x, f.y + 2, f.high + 2, 3, 2.6, 180 if me.f > 0 else 0, 80, lift=2.4, life=20, streak=4)
        if f.big: f.hit(-1.5 * me.f, 0, 0, 34, size=2); c.pieces.extend(plate(f, i, me.f) for i in range(min(3, k // 2 + 1))); f.bare = min(3, getattr(f, 'bare', 0) + k // 2 + 1)
        elif lv < 3:                                # over his back: 1 it lands upside down behind him, 2 onto whoever stands there
            b = min((o for o in c.foes if not o.hidden and o is not f and 8 < (me.x - o.x) * me.f < 60), key=lambda o: abs(o.x - me.x), default=None) if lv == 2 else None; f.flash = 1
            c.go(toss(c, f, b.x if b else me.x - 36 * me.f, b.y - 1 if b else me.y + 3, 34, 17, (-180, -540)[lv - 1] * me.f, crushed if lv == 2 else None, 12))
        else: f.wreck(2.6, 14, -.4 * me.f)
        c.jolt = 4
    if T: c.flash = 1 if lv == 3 and not getattr(c, 'flashed', 0) else 0; c.flashed = 1; c.stop = 2; regrow(me)
    yield from me.play(Key(TORN, 2, -1), Key(TORN_E, 6, -2, 'out'))
def crushed(f):                                     # it comes down on another: both break, who is near is knocked away
    c = f.c; f.wreck(1.7, 10)
    for o in near(c, f.x, f.y, 22, 12):
        if o is not f: o.wreck(1.7, 10) if abs(o.x - f.x) < 9 else o.hit(2.4 if o.x > f.x else -2.4, 0, 2.4, 30, 14)
def plate(f, i, way): w, h = ((9, 5), (5, 6), (7, 3))[i]; return Piece(ink({(x, y): 's' if y == 0 else 'u' if y > h - 2 or x == w - 1 else 'o' for x in range(w) for y in range(h) if x + y > i % 2 and x - y < w - i}), f.x - 6 + 6 * i, f.y + 3, 12 + 3 * i, -way * (1.9, .7, -1.6)[i], .3 * (i - 1), 2.4 + .7 * i, .26, (.2, .13, .3)[i], 12)
def home(me, n=5):                                  # heavy held: a howl; every claw flies back in a line, through who stands between
    c, lv = me.c, me.level; T = [f for f in c.foes if f.stuck and not f.hidden]
    yield from me.play(Key(P(HOWL, tilt=6, squat=5, pitch=16, jaw=.2, rh=(9, 9, 4), lh=(9, 9, 6)), 6, -1, 'both'), Key(HOWL, 5, 1, 'both')); [setattr(f, 'shake', 1) for f in T]; me.tremble = 1; yield from wait(n); me.tremble = 0; [setattr(f, 'shake', 0) for f in T]
    w = [(f, q) for f in T for q in f.stuck]
    for f in T:                                     # 3: four or more torn out at once and a small one comes apart
        k = len(f.stuck); f.stuck = []; gash(c, f, 0, lv, 1.1); way = -1 if f.x > me.x else 1
        if lv == 3 and k > 3 and not f.big: f.wreck(2.2, 12, .8 * way)
        else: f.hit(2.0 * way, 0, 2.2, 34, 0)
    for i, (f, q) in enumerate(w): c.go(after(i * (2, 1, 1)[lv - 1], flight(me, f, q, i)))
    yield from me.play(Key(TORN, 3, -4, 'line', 'rl'), Key(TORN, 3, -1), Key(CATCH, 4, -3, 'snap'), Key(mir(CATCH), 4, -1), Key(TORN_E, 4, -1)); regrow(me)
def flight(me, f, q, i, n=9):
    c, lv = me.c, me.level; x0, y0, u0 = f.x + q[0], f.y, -q[1]; was = set(); h = ('rh', 'lh')[i % 2]; at = [None]; T = CUT[lv]; way = 1 if me.x > x0 else -1; L = (9, 14, 24)[lv - 1]
    def d(sc, t):
        if not at[0]: return
        x, y, u, k = at[0]; px = {}
        for a in range(L): w = (.6, .9, 1.5)[lv - 1] * (1 - a / L); [px.__setitem__((-way * (a + 4), round(b + math.sin(a * .35 + i) * .8)), T[0] if a < L * .35 else T[1] if a < L * .7 else T[2]) for b in (-w, 0, w)] if noise2(a // 2, i, k) > a / L * .8 else 0
        sc.put(Cell(ink({**px, **lone(lv, q[4], 0 if way > 0 else 180, .85)}), True), x, y + 2, lift=u, shadow=False, z=5)
    c.each.append(d)
    for k in range(n):
        t = ((k + 1) / n) ** 1.3; X, Y, U = me.world(h); at[0] = (lerp(x0, X, t), lerp(y0, Y, t), lerp(u0, U, t), k)
        for o in near(c, at[0][0], at[0][1], 12, 12):
            if o is not f and id(o) not in was: was.add(id(o)); o.big and c.pieces.append(plate(o, i % 3, -way)); gash(c, o, 4 * (i % 5 - 2), lv, .8); o.hit(.5 * way, 0, 2 + .4 * lv, 30, 13 * way) if lv < 3 or o.big or o.hits < 1 else o.wreck(1.8, 11, way)
        yield
    at[0] = None; me.n[h[0]] = min(3, me.n[h[0]] + 1); X, Y, U = me.world(h); c.burst(CHIP[lv], X, Y + 1, U, 4, 1.8, life=10, streak=3)
def loose(me): return [f for f in me.c.foes if not f.hidden]
def fall_out(me):                                   # left alone, new ones push out and the old drop from the foe
    for f in me.c.foes:
        for q in f.stuck: me.c.pieces.append(Piece(lone(me.level, q[4], 90, .8), f.x + q[0], f.y + 2, -q[1], .3 * (1 if q[0] > 0 else -1), 0, .6, .25, 0, 22))
        f.stuck = []
def a_light(l):
    c = Stage(176, 100); me = Claws(c, 40, 64, l); a = Mob(c, 92, 65).nears(me, 30); b = Mob(c, 158, 67); more = 16 if l == 3 else 0
    def s():
        say('each rake leaves a claw in the foe'); yield from me.stand(6); stick(1); yield from me.close(); stick()
        tap('light'); yield from one(me, 'r', 1); yield from me.settle(5); a.way = None; l == 3 and b.nears(me, 50, 2.2); yield from me.close(most=8); tap('light'); yield from one(me, 'l', 1); yield from me.settle(4); yield from me.close(most=8); tap('light')
        if l > 1:                                   # 3: the blades go through the first and into the next behind it
            say('the third blow: both paws, two claws' if l == 2 else 'the third goes through, into the next one'); left = [1, 1]; T = [a] if l == 2 else [a, b]
            yield from me.play(Key(BOTH_W, 7, -3, 'both'), Key(BOTH, 2, 7 + l, 'line', 'rl')); [leave(me, h)(f) for h, f in zip('rl', T * 2)]; c.jolt = 3; yield from me.play(Key(BOTH_E, 2, 2, 'out', 'rl'), Key(BOTH_E, 4, 1))
        else: yield from one(me, 'r', 1)
        yield from me.settle(8); b.nears(me, 30, .9); a.way = None; yield from me.close(most=30); press('light'); say('held: a flurry, till both paws are bare'); yield from flurry(me); let('light'); yield from me.settle(8); yield from me.close(most=12)
        tap('light'); say('a bare paw only shoves'); yield from one(me, 'r'); yield from me.settle(5); a.way = b.way = None; yield from wait(8); say('left alone, new claws push out'); stick(-1); yield from me.go(40 - me.x, 64 - me.y, 2.4); stick(); me.dir = 'right'; me.p = me.rest; me.calm = True; yield from wait(5); fall_out(me); regrow(me); yield from me.stand(20)
    return film(c, s())
def a_heavy(l):
    c = Stage(176, 100); me = Claws(c, 62, 64, l); a = Mob(c, 102, 65).nears(me, 32); b = Mob(c, 186, 62); d = Mob(c, 106, 126); e = Mob(c, 10, 63, dir='right').nears(me, 38, .7); e.hidden = l != 2
    def s():
        say('claws stick in it: now it can be torn'); yield from me.stand(3); yield from me.close(most=12)
        for h in 'rl' + 'r' * (l > 1): tap('light'); yield from one(me, h, 1 + (l == 3), 4, 0)
        a.way = None; yield from me.settle(3); yield from me.close(me.reach - 4, most=8); tap('heavy'); b.way = (128, 62); b.speed = 2.6; say(('heavy: ripped out, it flies over his back', 'heavy: torn out, over his back, onto the next', 'heavy: ripped out, it comes apart')[l - 1]); yield from rip(me); yield from me.settle(6)
        b.nears(me, 32, 2.4); a.way = (26, 57); a.speed = 1; yield from me.stand((6, 4, 2)[l - 1]); say('claws in another one ..'); yield from me.close(speed=1.2, most=26)
        for h in 'rl': tap('light'); yield from one(me, h, 1 + (l == 3), 4, 0)
        if l > 1: tap('light'); yield from me.blow(BOTH_W, BOTH, BOTH_E, 'rl', lambda f: f is b and (leave(me, 'r')(f), leave(me, 'l')(f)), 5)
        b.way = None; yield from me.settle(2); stick(-1); d.way = lambda: (me.x * .5 + b.x * .5, 67); d.speed = 2.3; yield from me.go(60 - me.x, -1, 3.4, True); stick(); me.dir = 'right'; me.p = me.rest; press('heavy'); say('held: he howls, they all fly home' if l == 1 else 'held: they fly home, through who is between')
        yield from home(me); let('heavy'); flee(c); yield from me.settle(8); yield from me.go(62 - me.x, 64 - me.y, 2.6); me.dir = 'right'; yield from me.stand(16)
    return film(c, s())
def rams(G, me, n=12):                              # a big one lowers its head, comes, and throws him back
    G.way = None
    for i in range(n): G.lean = -.24 * i / n * -G.f; G.x -= .4 * G.f; G.shake = i > n - 5; yield
    G.shake = 0
    for i in range(14):                             # it comes until it touches him
        G.x += 5 * G.f; G.steps += 2; G.lean = .2 * G.f
        if abs(G.x - me.x) < 23: break
        yield
    w = 1 if G.x > me.x else -1; G.c.thud(me.x + 8 * w, me.y, .8); G.c.burst('Wsso', me.x + 11 * w, me.y + 3, 13, 9, 2.6, 180 if w > 0 else 0, 150, lift=1.6, life=12, streak=4)
    G.lean = 0
def a_big(l):
    c = Stage(176, 100); me = Claws(c, 36, 64, l); G = Mob(c, 106, 65, True).nears(me, 36, .4)
    def s():
        yield from me.stand(4); say('the big one can not be thrown'); yield from me.close(me.reach + 5)
        for h in 'rl': tap('light'); yield from one(me, h, 1, 5, 1)
        tap('light'); yield from me.blow(BOTH_W, BOTH, BOTH_E, 'rl', lambda f: (leave(me, 'r')(f), leave(me, 'l')(f)), 6); G.way = None; yield from me.settle(5); yield from me.close(me.reach + 1, most=6)
        tap('heavy'); say('but its plates come off with the claws'); yield from rip(me); G.over = [bare]; yield from me.settle(6); yield from rams(G, me); yield from me.struck(-2.2); G.nears(me, 38, 1.4); yield from me.close(me.reach + 5, 2.6, most=20); say('bare of plates, each rake bites deeper')
        for h in 'rl': tap('light'); yield from one(me, h, 2, 4, 0); G.hit(1.2, 0, 0, 20, size=2, scrap=True)
        G.way = None; yield from me.settle(4); yield from me.close(me.reach + 1, most=6); tap('heavy'); yield from rip(me); yield from me.settle(6); stick(-1); yield from me.go(36 - me.x, 64 - me.y, 3.4, True); stick(); me.dir = 'right'; yield from me.stand(16)
    return film(c, s())
def bare(f): q = {(x, y): 'w' if (x + y) % 3 else 'k' for x in range(-5, 5) for y in range(-13, -5) if (x / 5) ** 2 + ((y + 9) / 4) ** 2 < 1 + .3 * noise2(x, y, 4)}; q.update({(-2, -10): 'o', (1, -8): 'o', (2, -10): 'r', (-1, -8): 'r', (0, -9): 's'}); return q
def falls(G): G.shake = 1; yield from wait(5); G.shake = 0; G.c.jolt = 5; G.y = G.c.me.y - 6; G.wreck(2.6, 9, -1.4)
def a_fight(l):
    c = Stage(176, 100); me = Claws(c, 46, 64, l); a = Mob(c, 124, 62).nears(me, 40, .5); b = Mob(c, -8, 68); G = Mob(c, 196, 65, True); d = Mob(c, 186, 55)
    def s():
        yield from me.stand(3); stick(1); yield from me.close(run=True); stick()
        for h in 'rl': tap('light'); say('rakes: the claws stay in'); yield from one(me, h, 1 + (h == 'l'), 4, 0)
        a.way = None; yield from me.close(me.reach - 3, most=5); tap('heavy'); say('the rip: the more, the worse'); b.nears(me, 40, 2.2); yield from rip(me); G.nears(me, 46, 1.1); d.way = (104, 45); d.speed = 1.6
        stick(-1); me.dir = 'left'; me.p = me.rest; yield from me.close(most=12); press('light'); say('the flurry empties both paws into one'); yield from flurry(me); let('light'); yield from me.settle(3); stick(1); me.dir = 'right'; b.way = None
        say('bare paws now, and he pays for it'); yield from rams(G, me); yield from me.struck(-2.2); G.way = None; stick(-1); say('he leaps clear, the claws still over there'); me.dir = 'left'
        yield from me.dash(max(-60, 34 - me.x) if b.x > 50 else min(78, 138 - me.x)); stick(); d.way = (74, 56); d.speed = 3; me.dir = 'right' if b.x > me.x else 'left'; press('heavy'); say('held: they come home through all of them'); c.go(after(23, falls(G))); yield from home(me, 4); let('heavy'); yield from me.settle(5); G.way = d.way = None; me.dir = 'right'; yield from me.go(46 - me.x, 64 - me.y, 2.6) ; me.dir = 'right'; yield from me.stand(16)
    return film(c, s())
# ---- b The Beast Rises
UP = [Pose(), P(tilt=-24, rh=(8, 9, 13), lh=(8, 11, 16), chest=(0, 0, 1), rf=(6, -8, 0), lf=(6, -3, 0), pitch=6, mane=1.3, jaw=.1), P(tilt=-46, rh=(11, 8, 24), lh=(11, 9, 26), hip=(0, 1, 2), chest=(0, 1, 2), rf=(7, -7, 0), lf=(7, -2, 0), pitch=20, mane=2, jaw=.5)]
def aloft(h): return {k: getattr(UP[h], k) for k in ('tilt', 'rh', 'lh', 'pitch', 'mane', 'jaw')} if h else {}
BEL_W = P(tilt=-26, twist=-34, rh=(14, -4, 12), lh=(7, 10, 15), rf=(6, -9, 0), lf=(6, -2, 0), jaw=.3)
BEL = P(tilt=-10, twist=32, rh=(2, 18, 15), lh=(9, 2, 12), chest=(0, 3, 0), rf=(6, -9, 0), lf=(6, 1, 0), jaw=1)
BEL_E = P(tilt=-14, twist=44, rh=(-7, 11, 20), lh=(9, 0, 10), chest=(0, 2, 0), rf=(6, -9, 0), lf=(6, 1, 0), jaw=.8)
TOP_W = P(tilt=-50, rh=(9, -3, 37), lh=(9, -2, 38), hip=(0, 0, 3), chest=(0, 0, 3), rf=(7, -8, 0), lf=(7, -3, 0), pitch=-10, jaw=.6, mane=2)
TOP_M = P(tilt=-26, rh=(5, 14, 30), lh=(5, 14, 31), hip=(0, 1, 2), chest=(0, 2, 2), rf=(7, -9, 0), lf=(7, -2, 0), jaw=1, mane=2)
TOP = P(tilt=-12, rh=(4, 18, 11), lh=(4, 18, 13), hip=(0, 1, 1), chest=(0, 3, 0), rf=(7, -10, 0), lf=(7, -2, 0), jaw=1, mane=2)
SWAT_W = P(tilt=-46, twist=-36, rh=(15, -3, 31), lh=(11, 9, 22), hip=(0, 0, 2), chest=(0, 0, 2), rf=(7, -7, 0), lf=(7, -1, 0), pitch=14, jaw=.4, mane=2)
SWAT = P(tilt=-26, twist=34, rh=(1, 18, 13), lh=(13, 0, 24), hip=(0, 1, 2), chest=(0, 2, 1), rf=(7, -8, 0), lf=(7, 0, 0), jaw=1, mane=2)
FALL = P(tilt=2, rh=(7, 12, 26), lh=(7, 12, 27), rf=(6, -14, 5), lf=(6, -15, 6), jaw=1, mane=2, tail=(8, 0))
SLAM = P(tilt=14, squat=4, chest=(0, 2, -4), rh=(8, 15, 1.8), lh=(8, 15, 1.8), rf=(6, -9, 0), lf=(6, -7, 0), jaw=1, mane=2, tail=(7, 0))
def rises(me, h): me.h = max(0, min(2, h)); me.rest = UP[me.h]
def cut_(me, up=0, vx=1.7, size=1, ang=8, lift=0):
    return lambda f: (f.hit(vx * me.f, 0, lift, 20, size=size), gash(me.c, f, ang if me.f > 0 else 180 - ang, me.level, size, 18 if f.big and me.h == 2 else None))
def rung(me, hits=True, wind=6):                    # the light at the height he stands; landed, he rises
    c, h, n, lv = me.c, me.h, sum(f.hits for f in me.c.foes), me.level
    if h == 0: yield from me.blow(LEG_W, LEG, LEG_E, 'r', lambda f: (cut_(me, vx=.8, ang=2)(f), setattr(f, 'lv', .16 * me.f)), wind, 6, 2); rakes(c, me.x + 8 * me.f, me.x + (me.reach + 6) * me.f, me.y + 3, lv)
    elif h == 1: yield from me.blow(*map(mir, (BEL_W, BEL, BEL_E)), 'l', cut_(me, vx=1.6, ang=-18, size=1.05, lift=.9), wind, 6, 2)
    else:                                           # from above: 2 the foe is pressed flat, 3 the furrows run on and reach who stands behind
        yield from me.play(Key(TOP_W, wind + 1, -2, 'both'), Key(TOP_M, 1, 3, 'line', 'rl'), Key(TOP, 2, 5, 'line', 'rl')); T = me.found(2); [cut_(me, vx=2.2 if lv == 1 else .8, ang=70, size=1.25, lift=1.6 if lv == 1 else 0)(f) for f in T]; lv > 1 and [f.__dict__.update(sq=.4, flat=12) for f in T if not f.big]
        rakes(c, me.x + 14 * me.f, me.x + (me.reach + (10, 14, 34)[lv - 1]) * me.f, me.y + 3, lv); c.jolt = 3
        if lv == 3: [(f.hit(1.8 * me.f, 0, 2.2, 24, 13 * me.f), gash(c, f, -60, lv, .8)) for f in me.found(30) if f not in T and not f.big]
        yield from me.play(Key(TOP, 4, 0))
    if sum(f.hits for f in c.foes) > n: rises(me, h + 1)
    yield from me.play(Key(me.rest, 5, 0, 'both')); me.calm = True
def crash(me, h=None, stay=5, far=None):            # heavy: falls on them from as high as he stands. he lands behind them, they fly on the first frame
    c, lv = me.c, me.level; h = me.h if h is None else h; hi, n, far, r = (5, 11, 15)[h], (5, 8, 10)[h], far or (12, 22, 32)[h], (16, 24, 33 + 3 * lv)[h]; y = me.y - 62
    yield from me.play(Key(P(UP[h], squat=5, rh=(10, 0, 14 + 8 * h), lh=(10, 0, 15 + 8 * h), jaw=.3), (4, 6, 8)[h], -2, 'both'), Key(P(FALL, tilt=(-8, -20, -24)[h], rh=(8, 6, 26), lh=(8, 6, 28), jaw=.6), n // 2 + 1, far * .5, 'out', lift=hi, side=-y / 2), Key(FALL, 2, far * .2, 'line', lift=hi, side=-y / 2)); yield from me.play(Key(SLAM, 3, far * .3, 'into', 'rl', lift=0))
    X = me.x + 11 * me.f; c.jolt = 3 + 2 * h; c.thud(X, me.y, .6 + .5 * h); crater(c, X, me.y + 2, r, lv, h)
    for f in near(c, X, me.y, r + 4, 16):
        w = 1 if f.x >= me.x + 4 * me.f else -1; b = max(0, 17 - abs(f.x - X)); b > 4 or gash(c, f, 90, lv, .8 + .25 * h)
        if h == 2 and not f.big and b > 2 and lv > 1: f.x += 7 * w; f.y = min(f.y, me.y - 5); f.wreck(2.0 + .3 * lv, 12, 1.4 * w)
        else: f.x += (0 if f.big else b * .7) * w; f.hit((1.7 + .8 * h) * w, 0, 1.2 + 1.1 * h, 24 + 12 * h, (0, 12, 17)[h] * w, size=1 + .4 * h)
    c.stop = 2 if h == 2 else 0
    if h == 2 and lv == 3 and not getattr(c, 'flashed', 0): c.flash, c.flashed = 1, 1
    rises(me, 0); yield from me.play(Key(SLAM, stay - 2 + 2 * h, 0)); yield from me.settle(6)
def crater(c, x, y, r, lv, h):                      # pressed turf, furrows driven outward, sods thrown up; claws of earth and horn stand out round it, never over him
    s0 = round(x) % 50; px = {(a, b): 'g' if q > .62 or soft(a, b, s0) > .62 else 'w' for a in range(-round(r), round(r) + 1) for b in range(-round(r * .4), round(r * .4) + 1) if (q := math.hypot(a, b * 2.5) / r + (soft(a + 9, b * 2, s0) - .5) * .6) < .86}
    for i in range(6 + 3 * h):
        a = i / (6 + 3 * h) * math.tau + .3; L = r * (.8 + .45 * noise2(i, h, s0))
        for k in range(round(r * .4), round(L)): p = round(math.cos(a) * k + math.sin(k * .5 + i)), round(math.sin(a) * k * .42); px[p] = 'w'; px[p[0], p[1] + 1] = 'u' if lv > 1 and k % 4 else 'w'
    mark(c, px, x, y, 42); c.burst('uuuw', x, y, 1, 5 + 4 * h, 1.6 + .6 * h, lift=2 + .7 * h, shape='chip', rest=16, glow=False); c.burst('lggg', x, y, 1, 4 + 4 * h, 1.8 + .6 * h, lift=1.8 + .5 * h, shape='quill', rest=14, glow=False)
    for w in (-1, 1) if h else (): c.burst(CHIP[lv], x + 17 * w, y + 2, 3, 2 + 2 * h, 2.6 + .5 * h, 0 if w > 0 else 180, 110, lift=1.5, life=14, streak=4)      # clear of his face
    if not h: return
    t0 = c.t; T = CUT[lv]; ways = [q for q in ((8, 1.0), (-28, .7), (172, 1.0), (208, .7), (38, .8), (142, .8))[:2 + 2 * h]]
    def d(sc, t):
        k = t - t0
        if k > 6: return
        for i, (a, z) in enumerate(ways):
            a = math.radians(a + 6 * noise2(i, lv, s0)); u, v = math.cos(a), math.sin(a) * .55; L = z * (7, 12, 14, 14, 13, 12, 11)[k] * (.55 + .2 * lv) * (.7 + .15 * h); R = max(20, r * .72) + 1.5 * k; w0 = (1.2, 1.8, 2.4)[lv - 1]; q = {}
            for j in range(round(L * 2)):
                m = j / 2 / L; w = w0 * math.sin(math.pi * min(1, m * .8 + .2)); bow = 3 * m * m
                e = -w
                while e <= w: q[round(u * j / 2 - v * e), round(v * j / 2 + u * e - bow)] = T[0] if e < w * .1 and k < 4 else T[1] if k < 5 else T[2]; e += .5
            q = eroded(q, (k - 3) * .22, i * 7); q and sc.put(Cell(ink(q), True), x + u * R, y + v * R, lift=2, shadow=False, z=3)
    c.each.append(d)
def circle(me, cx, cy, rx=42, ry=19, turns=1.0, n=40):       # light held: low, round them, the claws of the inner paw out; whom he passes is raked inward, till they are one knot
    c, lv = me.c, me.level; x0, y0 = me.x, me.y; a0 = math.atan2((y0 - cy) / ry, (x0 - cx) / rx); path = []; yaw = 90; me.calm = False; me.dir = 'right'; T = [f for f in c.foes if not f.hidden and math.hypot(f.x - cx, (f.y - cy) * 1.6) < rx + 4 and not f.big]; last = {}; spots = ((-9, -2), (9, -3), (1, 4))
    order = sorted(T, key=lambda f: f.x); spot = {id(f): spots[(0, 2, 1)[i % 3] if len(T) > 2 else i] for i, f in enumerate(order)}
    for f in T: f.way = None; f.knot = True
    def wake(sc, t):                                # three torn cuts low over the grass behind the inner paw, never under him
        for j in range(3):
            px = {}; Q = path[-(7, 9, 11)[lv - 1]:-2]
            for i, ((x, y, a), (x2, y2, _)) in enumerate(zip(Q, Q[1:])):
                w = (i + 1) / len(Q); r = 1 - (.2 + .1 * j)
                if w < .15 + .2 * ((j * 2 + 1) % 3): continue
                for k in range(8): u, v = lerp(x, x2, k / 8), lerp(y, y2, k / 8); X, Y = cx + (u - cx) * r, cy + (v - cy) * r; noise2(i * 3 + k // 3, j, 3) > .16 and [px.__setitem__((round(X - cx), round(Y - cy) + e), CUT[lv][0 if w > .7 and e < 1 else 1 if w > .4 else 2]) for e in range(1 + (lv > 1 and w > .4))]
            if px: sc.put(Cell(ink(px), True), cx, cy, lift=2, shadow=False, z=ry * (.5 if path[-1][1] > cy else -.8))
    c.each.append(wake)
    for i in range(n):
        k = i / n; a = a0 + turns * math.tau * k; q = 1 - .16 * min(1, max(0, k * turns - .6)) * (turns > 1); q = lerp(q, 1, max(0, (k - .85) / .15)); x, y = cx + math.cos(a) * rx * q, cy + math.sin(a) * ry * q; dx, dy = -math.sin(a) * rx, math.cos(a) * ry; me.x, me.y = x, y; yaw = math.degrees(math.atan2(dx, dy)); q = i * .62; G0, G1 = RUN[int(q) % 6], RUN[int(q + 1) % 6]
        me.p = P(Pose(**G0).mix(Pose(**G1), q % 1), spin=yaw - 90, squat=2); me.p.rh = (15, 6, 7); me.p.roll = -8; path.append((x, y, a)); i % 6 == 0 and c.dust(x, y, 6, -1 if dx > 0 else 1)
        if i % 5 == 0: mark(c, {(u + (v > 1), v): 'w' if noise2(u, v, i) > .35 else 'u' for u in range(-3, 4) for v in range(3) if noise2(u + i, v, 9) > (.35, .2, .6)[v]}, x + random.uniform(-3, 3), y + random.uniform(-1, 2), 34)
        for f in T:
            if not f.hidden and i - last.get(id(f), -99) > 12 and math.cos(a - math.atan2((f.y - cy) / ry, (f.x - cx) / rx + .001)) > .8:
                last[id(f)] = i; f.hit(0, 0, 0, 16, scrap=False); f.flash = 1; f.lv += .16 * (1 if dx > 0 else -1); gash(c, f, 10 if dx > 0 else 170, lv, .55); u, v = spot[id(f)]; c.go(slide(f, cx + u, cy + v, 9))
        yield
    c.each.remove(wake); me.p = me.rest; me.x, me.y = x0, y0; [setattr(f, 'knot', False) for f in T if lv == 1]
    if lv > 1:                                      # 2 they are tripped, all three go over; 3 the knot is cut from outside in, the middle one breaks
        c.jolt = 4
        for i, f in enumerate(order):
            if f.hidden: continue
            f.knot = False
            if lv == 3 and i == 1: f.wreck(2, 12)
            else: w = (-1, 1)[f.x > cx]; c.go(toss(c, f, f.x + (13 if w > 0 else -3), f.y, 12 + 5 * lv, 12, 180 * w, None, 14))
def slide(f, x, y, n):
    x0, y0 = f.x, f.y; f.c.dust(x0, y0, 6, 1 if x0 > x else -1)
    for i in range(n):
        k = 1 - (1 - (i + 1) / n) ** 2
        if f.hidden or f.grip: return
        f.x, f.y = lerp(x0, x, k), lerp(y0, y, k); yield
def tall(me, swats=3):                              # heavy held: stays up, walks and swats
    rises(me, 2); yield from me.play(Key(UP[2], 5, 0, 'both')); w, f = SWAT_W, SWAT
    for i in range(swats):
        h = 'rl'[i % 2]; W, S = (w, f) if h == 'r' else (mir(w), mir(f)); yield from me.go(8 * me.f, 0, 1.6, hold=dict(tilt=-46, rh=W.rh, lh=W.lh, twist=W.twist, pitch=14, mane=2, hip=(0, 1, 2), chest=(0, 1, 2), jaw=.4)); yield from me.play(Key(W, 3, 0, 'both'), Key(S, 3, 6, 'line', h))
        for q in me.found(3): gash(me.c, q, 40 if me.f > 0 else 140, me.level, 1.2, 18 if q.big else None); q.hit(3.4 * me.f, 0, 2.6, 34, 15 * me.f, size=1.4)
        me.c.jolt = 3; me.c.dust(me.x, me.y, 6, me.f); yield from me.play(Key(S, 3, 1), Key(UP[2], 3, 0, 'both'))
def b_light(l):
    c = Stage(176, 100); me = Claws(c, 40, 62, l); rises(me, 0); a = Mob(c, 90, 63).nears(me, 33); b = Mob(c, 176, 50); d = Mob(c, 200, 74)
    def s():
        say('low he cuts legs. it lands: he rises'); yield from me.stand(6); yield from me.close(most=20); tap('light'); yield from rung(me); yield from me.close(hold=aloft(1), most=5); tap('light'); say('half risen: bellies. it lands: he rises'); yield from rung(me)
        if l == 3: b.nears(me, 60, 3, 2)
        yield from me.close(hold=aloft(2), most=5); tap('light'); say(('upright he strikes from above', 'upright: from above, it is pressed flat', 'upright: the furrows reach the next one too')[l - 1]); yield from rung(me); yield from me.stand(10)
        a.way = (112, 50); a.speed = 1.6; b.way = (76, 47); b.speed = 2.4; d.way = (94, 76); d.speed = 3; rises(me, 0); yield from me.settle(8); yield from me.go(42 - me.x, 62 - me.y, 2.4); me.dir = 'right'; me.p = me.rest; yield from me.stand((10, 8, 6)[l - 1])
        press('light'); say('held: he runs round them, into one knot'); yield from circle(me, 88, 62, 46, 19, (1, 1, 2)[l - 1], (32, 30, 50)[l - 1]); let('light'); yield from me.settle(5); say(('one knot: now he could fall on it', 'and trips the whole knot', 'the second round cuts the knot')[l - 1]); yield from me.stand((14, 24, 22)[l - 1]); flee(c); yield from me.go(40 - me.x, 62 - me.y, 2); me.dir = 'right'; yield from me.stand(16)
    return film(c, s())
def b_heavy(l):
    c = Stage(176, 100); me = Claws(c, 40, 64, l); rises(me, 0); a = Mob(c, 78, 66).nears(me, 30); b = Mob(c, 184, 60); d = Mob(c, -14, 67)
    def s():
        say('low: the heavy is only a small fall'); yield from me.stand(3); tap('heavy'); yield from crash(me, None, 2); b.nears(me, 46, 1.6); say('hits lift him ..'); yield from me.close(most=14)
        for i in range(2): tap('light'); yield from rung(me, wind=4); yield from me.close(hold=aloft(me.h), most=4)
        tap('heavy'); say('.. and from up there the fall is huge'); d.nears(me, 44, 1.6); yield from crash(me); yield from me.stand(2); [f.__dict__.update(way=None) for f in c.foes]
        e = Mob(c, -30, 60).nears(me, 60, 1.9); d.nears(me, 30, 1.4); stick(-1); me.dir = 'left'; me.p = me.rest; press('heavy', min(2, l)); say('held: he stays up, walks and swats'); yield from me.close(hold=aloft(2), most=8)
        for i in range(min(2, l)): pip(i + 1); yield from tall(me, 1) if i % 2 == 0 else swat2(me)
        d.way = e.way = None; let('heavy'); stick(); flee(c, *[f for f in c.foes if f.x > me.x + 20]); say(('let go, he falls on them', 'let go, he falls and breaks who is under him', 'let go: claws of earth stand out all round')[l - 1]); yield from crash(me, 2, far=max(8, min(32, me.x - 62))); flee(c); yield from me.go(40 - me.x, 64 - me.y, 3.4, True) if abs(me.x - 40) > 4 else wait(1); me.dir = 'right'; me.p = me.rest; yield from me.stand(15)
    return film(c, s())
def swat2(me): yield from me.play(Key(mir(SWAT_W), 4, 3, 'both'), Key(mir(SWAT), 3, 7, 'line', 'l')); [(gash(me.c, q, 40, me.level, 1.2, 18 if q.big else None), q.hit(3.4 * me.f, 0, 2.6, 34, 15 * me.f, size=1.4)) for q in me.found(3)]; me.c.jolt = 3; yield from me.play(Key(UP[2], 5, 0, 'both'))
def b_big(l):
    c = Stage(176, 100); me = Claws(c, 36, 64, l); rises(me, 0); G = Mob(c, 104, 65, True).nears(me, 36, .4)
    def s():
        yield from me.stand(6); say('low he only reaches its feet'); yield from me.close(me.reach + 5); tap('light'); yield from rung(me); tap('light'); yield from rung(me); say('a blow taken: he is a step lower'); yield from rams(G, me); rises(me, 0); yield from me.struck(-2.2); G.nears(me, 36, 2); yield from me.stand(9)
        for i in range(2): tap('light'); yield from rung(me, wind=4); yield from me.close(me.reach + 5, hold=aloft(me.h), most=5)
        say('upright he reaches its head'); tap('light'); yield from rung(me, wind=5); G.way = None; G.stunned = 60; yield from me.stand(3); tap('heavy'); yield from crash(me, far=16); G.stunned = 30; G.way = (150, 66); G.speed = .8; stick(-1); yield from me.go(36 - me.x, 64 - me.y, 3.4, True); stick(); me.dir = 'right'; yield from me.stand(15)
    return film(c, s())
def b_fight(l):
    c = Stage(176, 100); me = Claws(c, 40, 64, l); rises(me, 0); a = Mob(c, 112, 62).nears(me, 42, .5); b = Mob(c, -10, 60); d = Mob(c, 190, 72); G = Mob(c, 206, 63, True)
    def s():
        yield from me.stand(3); stick(1); yield from me.close(run=True); stick(); tap('light'); say('low, then higher with every hit'); yield from rung(me, wind=4); b.nears(me, 40, 2); yield from me.close(hold=aloft(1), most=4); tap('light'); yield from rung(me, wind=4); yield from me.close(hold=aloft(2), most=4)
        stick(-1); me.dir = 'left'; a.way = (96, 50); d.way = (84, 76); d.speed = 1.7; tap('heavy'); say('turned, and down on the next with all of it'); yield from crash(me, far=max(8, min(26, me.x - 62))); stick()
        x = me.x; press('light'); say('held low: he runs round them, one knot'); a.x = max(a.x, me.x + 26); yield from circle(me, me.x + 44, 62, 44, 18, 1, 28); let('light'); me.dir = 'right'; G.nears(me, 52, 2); yield from me.settle(4)
        press('heavy', 2); say('held: he stays up and walks into it'); pip(1); yield from tall(me, 1); pip(2); yield from swat2(me); say('let go: on all that is left'); let('heavy'); G.way = None; yield from crash(me, 2, far=20); G.stunned = 40; flee(c, *[f for f in c.foes if not f.big]); G.off = True; G.way = (206, 64); G.speed = 1; stick(-1); yield from me.go(40 - me.x, 64 - me.y, 3.4, True); stick(); me.dir = 'right'; yield from me.stand(15)
    return film(c, s())
# ---- c Torn Sod
def turf(seed, w=9, h=5):                           # a torn sod: grass above, roots hanging out of it
    px = {}
    for x in range(w):
        m = min(x, w - 1 - x); top = 0 if m else 1; low = h - (2, 1, 0)[min(2, m)] - (noise2(x, 1, seed) > .6)
        for y in range(top, low): px[x - w // 2, y] = ('l' if y == 0 and noise2(x, y, seed) > .3 else 'g') if y < 2 else 'u' if noise2(x, y, seed + 2) > .45 else 'w'
        if m and noise2(x, 7, seed) > .65: px[x - w // 2, low] = 'u'
    return px
class Sod:
    """a strip of loosened turf from x0 on, long px toward f. up(x) how high it stands off the ground, bare(x) where the earth shows, face down it shows its roots. fan: 3's furrows part in three"""
    def __init__(s, c, x0, y, f, lv): s.c, s.x0, s.y, s.f, s.lv, s.long, s.shown = c, x0, y, f, lv, 0, 0; s.up = s.bare = None; s.dead = None; s.shift = lambda q: 0; s.over = None; c.each.append(s.draw); s.seed = round(x0) % 31; s.cut = gouges(150, lv, s.seed, (3.4, 3.8, 3.4)[lv - 1], 4.5 * (lv == 3), True); s.H = (6, 7, 9)[lv - 1]
    def grow(s, n): s.long += n
    def end(s): s.dead = s.c.t
    def edge(s, q, far): return s.H * min(1, max(.15, math.sin(math.pi * min(1, max(0, (q + 3) / (s.long + 6)))) * 1.9)) + (soft(q * .8, 7 if far else 21, s.seed) - .5) * 5 - 1       # thin at both ends
    def draw(s, sc, t):
        s.shown += (s.long - s.shown) * .4; k = 0 if s.dead is None else (t - s.dead) / 40
        if k > 1: s.c.each.remove(s.draw); return
        f, lv, gone = s.f, s.lv, (k - .3) * 1.6; low, top = {}, {}
        for (q, v), w in s.cut.items():             # the three furrows end apart
            if -2 <= q < s.shown - (6 if v < -2 else 0 if v < 3 else 11): low[q * f, v] = w
        if s.bare:
            for q in range(round(s.shown)):
                if not s.bare(q): continue
                a, b = round(s.edge(q, True)), round(s.edge(q, False))
                for v in range(-a, b + 1): n_ = soft(q, v * 1.8, s.seed + 5); low[q * f, v] = ('k' if noise2(q // 2, 3, s.seed) > .4 else 'w') if v < 1 - a and lv > 1 else ('u' if noise2(q, v, s.seed) > .4 else 'g') if v == b else 'u' if n_ > .66 else 'w'
        if s.up:
            old = 0; endq = max([q for q in range(round(s.shown) + 60) if s.up(q) > 0], default=0) if s.over else 0; topq = min([q for q in range(round(s.shown) + 60) if s.up(q) > 0], default=0) if s.over else 0; crest = max(5, max(s.up(q) for q in range(round(s.shown) + 1)))
            for q in range(-2, round(s.shown) + 60):
                p = s.over(q) if s.over else None; X, z = s.shift(q), int(max(0, s.up(q)) + .5); X = q + X
                if (q < 0 or q >= s.shown) and p is None: continue
                m = max(1, round(s.shown)); a, b = (round(s.edge(m - q % m if q > m * 1.1 else min(q, m * .5), g_)) for g_ in (True, False)) if s.over else (round(s.edge(q % m, g_)) for g_ in (True, False)); tail = max(0, 1 - max(0, q - endq + 12) / 12) * min(1, (q - topq + 4) / 9) if s.over else 1; a, b = round((a + (p == 'back') * (soft(q * 1.5, 40, s.seed) - .45) * 7) * tail), round((b + (p == 'back') * (soft(q * 1.4, 60, s.seed) - .45) * 6) * tail);  d = z - old; old = z; back = p == 'back'
                if z < 1 and not back: continue
                for v in range(-a, b + 1):
                    n_ = noise2(q, v, s.seed); m_ = soft(q * .8, v * 1.4, s.seed + 3)
                    if back and abs(d) < .8 and s.up(q) < 9 and soft(q * .45 + 9, v * .8, s.seed + 8) > .7: top[round(X) * f, round(v - z)] = 'g' if n_ > .4 else 'l'; continue      # sods that lie grass up again
                    top[round(X) * f, round(v - z)] = (('o' if m_ > .72 and n_ > .3 else 'u' if m_ > .36 else 'w') if d > .5 else ('w' if m_ > .4 else 'k') if d < -.8 else 'u' if m_ > .5 or n_ > .85 else 'w') if back else ('g' if (n_ > .3 or m_ > .6) and z < crest * .82 or n_ > .85 else 'l')
                if back and tail > .4 and noise2(q // 3, 4, s.seed) > .35:      # the grass it was looks out from under its rim
                    for e in range(1, 2 + int(3 * noise2(q, 5, s.seed))): top.setdefault((round(X) * f, round(-a - z - e)), 'l' if e > 1 else 'g')
                th = 1 + lv + int(noise2(q // 2, 9, s.seed) * 3)
                for e in range(1, th + 1):          # the torn edge toward us: earth, roots hanging
                    if b - z + e <= b + 1: top[round(X) * f, round(b - z + e)] = 'u' if e < 2 or (e == th and q % 3 == 0) else 'w'
        if low: sc.flat(Cell({q: c for q, c in low.items() if gone <= 0 or soft(q[0] + s.seed, q[1] * 1.7, s.seed) > gone + .25 * (1 - abs(q[0]) / max(1, s.long))}), s.x0, s.y)
        if top:
            rim = {(x, y - 1): 'k' for x, y in top if (x, y - 1) not in top}; foot = {(x, y + 1): 'k' for (x, y), v in top.items() if (x, y + 1) not in top and v in 'uw'}
            sc.put(Cell(eroded({**foot, **rim, **top}, gone, s.seed)), s.x0, s.y - 9, lift=-9, shadow=False, z=24 if s.over else 0)
    def at(s, x): return (x - s.x0) * s.f
    def on(s, more=5): return [g for g in s.c.foes if not g.hidden and -8 <= s.at(g.x) <= s.long + more and abs(g.y - s.y) < 13]
DIG_W = P(tilt=-24, rh=(8, 6, 28), lh=(8, 7, 29), chest=(0, 1, 1), rf=(6, -8, 0), lf=(6, -5, 0), jaw=.4, mane=1.6)
DIG = P(tilt=14, squat=3, chest=(0, 4, -4), rh=(5, 18, 2.5), lh=(5, 18, 2.5), rf=(6, -11, 0), lf=(6, -8, 0), jaw=1, tail=(6, 0))
DIG_E = P(tilt=8, squat=4, chest=(0, -1, -3), rh=(7, 9, 2), lh=(7, 9, 2), rf=(6, -9, 0), lf=(6, -7, 0), jaw=.7, tail=(5, 0))
PRY = P(tilt=4, squat=5, chest=(0, -1, -4), rh=(6, 14, 5), lh=(6, 14, 7), rf=(6, -11, 0), lf=(6, -4, 0), jaw=.3, pitch=10, mane=1.8)              # the edge comes up, back bent under it
LIFT = P(tilt=-24, twist=-22, rh=(10, 5, 22), lh=(6, 14, 15), chest=(0, -3, 0), squat=2, rf=(6, -8, 0), lf=(6, 1, 0), jaw=1, pitch=-6, mane=2)    # thrown over: one paw high, the other drags on
PUSH = P(tilt=12, twist=28, rh=(4, 18, 5), lh=(9, 5, 4), chest=(0, 4, -3), squat=3, rf=(6, -12, 0), lf=(6, -1, 0), jaw=1, mane=1.8, tail=(5, 0))    # his weight falls after it
PLOUGH = dict(tilt=16, rh=(7, 14, 2), lh=(7, 15, 2), pitch=-4, jaw=1, chest=(0, 2, -3), mane=1.6)
def dig(me, wind=5, n=18):                          # the light: both paws drawn through the turf, the furrows run on ahead
    c, lv = me.c, me.level; new = not getattr(me, 'sod', None) or me.sod.dead is not None
    if new: me.sod = Sod(c, me.x + 15 * me.f, me.y + 1, me.f, lv)
    s = me.sod; yield from me.play(Key(DIG_W, wind, -1, 'both'), Key(DIG, 2, 2, 'line', 'rl')); s.grow(n + 3 * lv); c.jolt = 2; x = s.x0 + s.f * s.long
    c.burst('uuw', x - 8 * s.f, s.y, 1, 4 + 2 * lv, 1.8, 0 if s.f > 0 else 180, 80, lift=2.2, shape='chip', rest=14, glow=False); c.burst('lggg', x - 14 * s.f, s.y, 1, 4 + lv, 1.6, 0 if s.f > 0 else 180, 100, lift=2, shape='quill', rest=14, glow=False); c.burst(CHIP[lv], me.x + 20 * me.f, me.y + 2, 2, 3 + 2 * lv, 2.4, 0 if me.f > 0 else 180, 80, life=10, streak=4)
    for f in s.on(-3) + [g for g in c.foes if lv == 3 and s.long > 60 and not g.hidden and 13 <= abs(g.y - s.y) < 18 and 24 < s.at(g.x) < s.long]: f.hit(.7 * me.f, 0, .9, 13, scrap=False); f.lv += .1 * me.f; gash(c, f, 4, lv, .6, 5)
    yield from me.play(Key(DIG_E, 4, 0)); yield from me.play(Key(me.rest, 4, 0, 'both')); me.calm = True
def heave(me):                                      # heavy: takes the edge, tears it up. 1 a ripple runs out and trips them, the turf lies down again. 2 a wave: torn loose it throws them, breaks at its end, a hole stays. 3 it goes right over, and lies on them
    c, lv, s = me.c, me.level, me.sod; yield from me.play(Key(DIG, 4, 0, 'both')); me.tremble = 1; yield from me.play(Key(PRY, 5, -1, 'both')); me.tremble = 0
    n, T, p = (22, 24, 22)[lv - 1], s.on(), [-4]; H, W = (9, 18, 22)[lv - 1], (9, 12, 15)[lv - 1]; hung = [0]; hit_ = set()
    s.bare = (lambda q: q < p[0] - W * .3) if lv > 1 else None; s.up = lambda q: H * hung[0] * math.exp(-((q - p[0]) / (W * (1 if q > p[0] else .8))) ** 2) * (.86 + .28 * soft(q * .7, 1, s.seed))
    if lv == 3:                                     # the turned part: a fold that runs ahead, roots outside, and the sheet coming down before it
        R = [11.]; lump = lambda q: sum(9 * math.exp(-((q - s.at(f.x)) / 7) ** 2) for f in T if not f.hidden)
        def up(q):
            z, L = 2 * R[0], max(0, p[0] * 1.15 - 2 * R[0])
            if q < p[0] - R[0] or q > p[0] + L: return 0
            return z * max(0, 1 - ((p[0] - q) / R[0]) ** 2) ** .5 if q < p[0] else max(2.5 + lump(q), lerp(z, 2.5, ease((q - p[0]) / (2.6 * R[0]))))
        s.up = up; s.over = lambda q: 'back' if up(q) > 0 else None; s.bare = lambda q: q < p[0] - R[0] * .6
    gen = me.play(Key(LIFT, 4, -2, 'line', 'rl'), Key(P(LIFT, twist=-30, tilt=-28), 3, -1), Key(PUSH, 5, 5, 'into'), Key(P(PUSH, squat=5), 4, 1), Key(DIG_E, 5, -1, 'both'), Key(me.rest, 7, 0, 'both'))
    for i in range(n + 5):
        next(gen, None); k = min(1, i / n); p[0] = -4 + (s.long * .66 if lv == 3 else s.long + W * .8) * (k ** .9 if lv == 3 else k ** 1.15); lv == 3 and i > n - 5 and R.__setitem__(0, max(1.5, R[0] - 2.6)); hung[0] = min(1, .35 + i / 6) * (1 if i < n - 3 else max(0, 1 - (i - n + 4) / 5))
        X = s.x0 + s.f * p[0]; i % 2 == 0 and i < n and (c.burst('uuw', X, s.y + 5, 3, 2 + lv, 1.4, lift=2.2, shape='chip', rest=16, glow=False), c.burst('lgg', X, s.y + 2, H, 2, 1.2, lift=1.6, shape='quill', rest=12, glow=False))
        if lv == 2 and i in (n - 9, n - 5, n - 2):  # it breaks: whole sods come off its crest
            for j in range(2): c.pieces.append(Piece(ink(turf(i + j, 7 + 2 * j, 5)), X + 4 * j * s.f, s.y - 4 + 9 * j, H * .8, s.f * (1.2 + .7 * j), .25 * (2 * j - 1), 2.6 + .4 * j, .24, .1 * s.f, 16))
        for f in T:
            if lv < 3 and id(f) not in hit_ and s.at(f.x) < p[0] + 5:
                hit_.add(id(f)); f.lift = max(f.lift, 3)
                if f.big: f.hit(1.5 * s.f, 0, 0, 50, size=.6); f.sunk = c.t
                elif lv == 1: c.go(toss(c, f, f.x + 9 * s.f, f.y, 13, 11, -180 * s.f, None, 14))       # its legs are pulled from under it
                else: c.go(toss(c, f, min(152, f.x + 20 * s.f), f.y + (4 if f.y > s.y else -4), 34, 18, 540 * s.f, None, 8))
        for f in T if lv == 3 else ():
            if id(f) not in hit_ and not f.hidden and s.at(f.x) < p[0] - 12: hit_.add(id(f)); f.hit(1, 0, 0, 40, size=.6) if f.big else f.wreck(2.2, 12, .8 * s.f)
        if lv == 3 and i == n:
            c.jolt = 6; c.thud(X + 14 * s.f, s.y, 1.5)
            for f in T:
                if f.big: f.hit(1.5 * s.f, 0, 0, 50, size=.6)
                elif s.at(f.x) > p[0] - 14: f.wreck(2.4, 13, .5 * s.f)
                else: f.hit(2 * s.f, 0, 3, 30, 14 * s.f)
        yield
    s.end(); me.sod = None; yield from me.settle(4)
def pull(me, n=26):                                 # heavy held: the whole strip is drawn in to him with all on it, and both paws meet them
    c, lv, s = me.c, me.level, me.sod; yield from me.play(Key(DIG, 4, 0, 'both')); T = s.on(); k = [0]; at = {id(f): f.x for f in T}; far = s.long - 16
    s.bare = lambda q: q > s.long - far * k[0]; w = 9 - lv; s.up = None
    s.shift = lambda q: -min(q * .96, far * k[0] * (.35 + .65 * q / max(1, s.long))); s.up = lambda q: 1 + k[0] * (7 + 3 * lv) * (1 - .6 * q / s.long) * abs(math.sin(q / w - k[0] * 5)) + 1
    [setattr(f, 'held_', True) for f in T]
    for i in range(n):
        k[0] = ease((i + 1) / n); j = abs(math.sin(i * math.pi / 13)); me.p = DIG.mix(P(DIG_E, tilt=-6, rh=(5, 9, 8), lh=(5, 9, 8)), j); me.calm = False; me.tremble = i % 13 < 7
        for f in T: x = s.x0 + s.f * (22 + 15 * T.index(f)); f.x = at[id(f)] if f.big else lerp(at[id(f)], x, k[0]); f.lift = 0 if f.big else 3 + 3 * abs(math.sin(i * .5 + T.index(f))); f.stunned = 4; f.lean = .12 * math.sin(i * .6)
        i % 5 == 0 and c.burst('uuw', s.x0 + s.f * s.long * (1 - k[0] * .7), s.y, 1, 3, 1.3, lift=1.7, shape='chip', rest=14, glow=False); yield
    me.tremble = 0; [setattr(f, 'held_', False) for f in T]; yield from me.play(Key(BOTH_W, 4, -2, 'both'), Key(BOTH, 2, 6, 'line', 'rl'))
    for f in T:
        gash(c, f, -24 if s.f > 0 else 204, lv, (1.2, 1.1, .85)[lv - 1]); c.jolt = 5
        if lv == 3 and not f.big and f is T[0]: f.wreck(2.4, 13, 1.5 * s.f)
        else: f.hit(4 * s.f, 0, 3.2, 40, 17 * s.f, size=1.4)
    c.stop = 2; s.end(); me.sod = None; c.burst('lggg', me.x + 18 * me.f, me.y, 6, 12, 2.6, lift=2, shape='quill', rest=18, glow=False); yield from me.play(Key(BOTH_E, 6, 2)); yield from me.settle(7)
def plough(me, dx, speed=2.8):                      # light held: running, both paws in the ground; it lies loose behind him
    c, lv = me.c, me.level; f = 1 if dx > 0 else -1; me.dir = 'right' if f > 0 else 'left'; me.sod = s = Sod(c, me.x + 8 * f, me.y + 1, f, lv); g = me.go(dx, 0, speed, True, PLOUGH); n = 0; hit_ = set()
    for _ in g:
        me.lift = 0; s.long = s.shown = max(0, (me.x - s.x0) * f + 10); n += 1; x = me.x + 22 * f
        if n % 2: c.burst('uuw', x, me.y + 2, 2, 2 + lv, 2, 90 if n % 4 == 1 else 270, 70, lift=2.4, shape='chip', rest=20, glow=False); c.burst('lgg', x, me.y + 1, 2, 2 + lv, 1.8, 90 if n % 4 == 1 else 270, 90, lift=2.2, shape='quill', rest=16, glow=False); lv > 1 and c.burst(CHIP[lv], x, me.y + 2, 1, 2, 2, 180 if f > 0 else 0, 60, life=8, streak=4)
        for o in me.found(-8):
            if id(o) not in hit_: hit_.add(id(o)); gash(c, o, -20, lv, .9); o.hit(3.2 * f, (1.1 if o.y >= me.y else -1.1), 2.4 + .4 * lv, 26, 14 * f); c.jolt = 3
        yield
    yield from me.play(Key(DIG_E, 5, 5 , 'out')); yield from me.settle(5)
def spent(me): me.sod and me.sod.end(); me.sod = None
def back(me, x, y=64, sp=2.4): yield from me.go(x - me.x, y - me.y, sp); me.dir = 'right'; me.p = me.rest; me.calm = True
def c_light(l):
    c = Stage(176, 100); me = Claws(c, 36, 64, l); a = Mob(c, 122, 65).nears(me, 52); b = Mob(c, 184, 59); d = Mob(c, -16, 69); e = Mob(c, 190, 80)
    def s():
        say('the claws go through the turf ..'); yield from me.stand(6)
        if l == 3: b.way = (96, 49); e.way = (112, 81); b.speed = e.speed = 1.9
        for i in range(3): tap('light'); i == 1 and say('.. each blow, the furrows run further' if l < 3 else '.. they part in three, and reach three'); yield from dig(me, 6 - i, 16); yield from me.stand(3)
        say('all that lies in the furrows is loose sod'); a.way = None; yield from me.stand(8); spent(me); l < 3 and b.nears(me, 84, 1.9, -8); a.nears(me, 50, .8); e.way = (96, 74) if l == 3 else None; yield from me.stand(8); press('light'); stick(1); say('held: he ploughs, both paws in, at a run'); d.way = (70, 68); d.speed = 1.9; yield from plough(me, 88, 2.8 + .3 * l); let('light'); stick(); a.way = b.way = e.way = None; yield from me.stand(4)
        if l > 1: me.dir = 'left'; stick(-1); say('and back, through those who came after him'); spent(me); d.way = None; press('light'); yield from plough(me, -82, 3.3); let('light'); spent(me); stick(); me.dir = 'right'; me.p = me.rest; yield from me.stand(8)
        else: spent(me); d.way = (17, 80); yield from me.stand(6)
        flee(c); yield from back(me, 36, 64, 2.8); yield from me.stand(15)
    return film(c, s())
def c_heavy(l):
    c = Stage(176, 100); me = Claws(c, 34, 64, l); a = Mob(c, 92, 67).nears(me, 46, .5); b = Mob(c, 124, 58).nears(me, 70, .5); d = Mob(c, 198, 60); e = Mob(c, 222, 69)
    def s():
        yield from me.stand(4); say('furrows first: they make the sod loose')
        for i in range(2 if l < 3 else 3): tap('light'); yield from dig(me, 4, 19)
        yield from me.stand(3); tap('heavy'); say(('heavy: a ripple runs out and trips them', 'heavy: a wave of turf, up they go', 'heavy: the turf goes over, onto them')[l - 1]); a.way = b.way = None; yield from heave(me); yield from me.stand((6, 6, 2)[l - 1])
        flee(c, *[f for f in (a, b) if not f.hidden]); d.nears(me, 44, 2.6, -4); e.nears(me, 62, 2.6, 4); yield from me.stand((14, 14, 10)[l - 1]); say('a longer strip holds more of them')
        for i in range(2): tap('light'); yield from dig(me, 4, 21 if l < 3 else 24)
        d.way = e.way = None; press('heavy'); say(('held: he pulls it in, and them with it', 'held: he pulls it in, and meets them', 'held: he pulls it in, and breaks the first')[l - 1]); yield from pull(me, 24); let('heavy'); yield from me.stand(5); flee(c); yield from back(me, 34); yield from me.stand(15)
    return film(c, s())
def c_big(l):
    c = Stage(176, 100); me = Claws(c, 38, 64, l); G = Mob(c, 122, 65, True).nears(me, 46, .45)
    def s():
        yield from me.stand(8); say('the sod under the big one ..')
        for i in range(2): tap('light'); yield from dig(me, 5, 21); yield from me.stand(2)
        tap('heavy'); say('.. torn away: it sinks into the hole'); G.way = None; yield from heave(me); G.sink = 1; pit(c, G); yield from me.stand(6); G.stunned = 0; say('it stands fast there, he is behind it'); yield from me.go(0, -15, 2.4); me.dir = 'right'; yield from me.go(150 - me.x if G.x < 120 else 154 - me.x, 0, 3.4, True); yield from me.go(0, 66 - me.y, 2.4); me.dir = 'left'; me.p = me.rest; yield from me.close(me.reach + 4, most=8)
        for h in 'rl': tap('light'); yield from me.blow(*((RAKE_W, RAKE, RAKE_E) if h == 'r' else map(mir, (RAKE_W, RAKE, RAKE_E))), h, lambda f: (cut_h(me, f, .3)), 5, 4, 2)
        yield from me.settle(3); G.sink = 0; c.thud(G.x, G.y, 1); yield from me.stand(6); yield from me.go(0, -14, 2.6); yield from me.go(38 - me.x, 0, 3.4, True); yield from back(me, 38); yield from me.stand(16)
    return film(c, s())
def cut_h(me, f, vx=1.6): f.hit(vx * me.f, 0, 0, 20, size=1.2); gash(me.c, f, 30 if me.f > 0 else 150, me.level)
def pit(c, G):                                      # one leg in the hole: it stands crooked, lower, earth heaped before it
    c.thud(G.x, G.y, 1.2); dy = [0]; hole = {(a, b): 'k' if math.hypot(a, b * 2.6) < 9 else 'w' for a in range(-14, 15) for b in range(-5, 6) if math.hypot(a, b * 2.6) < 12 + 3 * soft(a, b, 3)}; lip = ink({(a, b - (3 - abs(a) // 5) + e): 'u' if e < 1 else 'w' for a in range(-13, 14) for b in (3,) for e in range(4 - abs(a) // 6)}); body = G.cell
    def low(): q = body(); return Cell({(x, y + 5 + (x * G.f > 2)): v for (x, y), v in q.px.items() if y + 5 <= 1}, q.glow) if G.sink else q
    G.cell = low; c.each.append(lambda sc, t: G.sink and (sc.flat(Cell(hole), G.x, G.y), sc.put(Cell(lip), G.x, G.y + 1, shadow=False, z=2)))
def c_fight(l):
    c = Stage(176, 100); me = Claws(c, 40, 64, l); a = Mob(c, 112, 65).nears(me, 50, .5); b = Mob(c, 158, 57); d = Mob(c, -14, 68); G = Mob(c, 236, 65, True); e = Mob(c, 200, 70)
    def s():
        yield from me.stand(3); stick(1); press('light'); d.way = (52, 68); d.speed = 1.9; say('he ploughs in, the sod lies loose behind him'); yield from plough(me, 52, 3.4); a.way, b.way = (92, 71), (106, 58); a.speed = b.speed = 2.9; spent(me); stick(-1); say('and back, through the one who came after'); d.way = None; yield from plough(me, -54, 3.6); let('light'); spent(me); stick(); me.dir = 'right'; me.p = me.rest; b.way = (106, 58); a.way = (88, 71); G.nears(me, 84, 2)
        tap('light'); say('one long blow, the sod is loose under both'); yield from dig(me, 5, 48)
        a.way = b.way = None; tap('heavy'); say('and all of it goes over'); yield from heave(me); flee(c, *[f for f in (a, b, d) if not f.hidden]); G.f < 0 or setattr(G, 'dir', 'left'); say('he pays for standing still'); yield from rams(G, me, 5); d.off = d.knot = True; yield from me.struck(-1.6, 8); stick(1); G.way = None; say('past it, and the sod under the next two'); e.way = (134, 68); e.speed = 2.2; f = Mob(c, 190, 59); f.way = (118, 60); f.speed = 2.6; G.off = True; G.way = (22, 61); G.speed = 1.1; yield from me.dash(max(44, 84 - me.x)); stick()
        tap('light'); yield from dig(me, 4, 34)
        e.way = f.way = None; press('heavy'); say('held: he pulls them in, the first one breaks'); yield from pull(me, 15); let('heavy'); flee(c, *[f for f in c.foes if not f.big]); G.knot = True; G.way = (-30, 60); G.speed = 2.6; stick(-1); yield from me.go(40 - me.x, 64 - me.y, 3.8, True); stick(); me.dir = 'right'; me.p = me.rest; yield from me.stand(15)
    return film(c, s())
SCENES = dict(arms=arms, **{f'{q}_{k}': globals()[f'{q}_{k}'] for q in 'abc' for k in ('light', 'heavy', 'big', 'fight')}); LEVELS = {f'{q}_{k}': v for q in 'abc' for k, v in (('big', (2,)), ('fight', (3,)))}
