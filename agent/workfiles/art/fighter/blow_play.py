# blow_play.py: the meadow, the man who waits in it and what the blow does to foes. me.goal: how far the still wants to reach while he stands;
# me.go_(mode): 'fall' a step broke it, 'go' torn along by the fist, 'wave' laid flat from him outward, 'spike' needles shoot up, 'drop' the dew falls
from blow_fx import *
def claw_(r, mx, my):                                # a loose claw flew off like a dart: what is mostly blue and white goes small, dark and round
    if sum(v in 'Wyb' for v in r.values()) < .3 * len(r): return r
    return {(mx, my): 'b', (mx + 1, my): 'n', (mx + 1, my + 1): 'n'}
def gone(c, f, way=1):                               # a small foe comes apart: its own shell in six pieces, they hop off along the blow, lie, crumble. 13 frames, never vanished
    if f.hidden: return
    f.flash = 0; q = dict(f.cell().px); f.tok = object(); f.grip = None; f.hidden = True; x0, y0, l0, t0 = f.x, f.y, f.lift, c.t; s = 1 if way > 0 else -1; X = [x for x, _ in q]; Y = [y for _, y in q]; ax, bx, ay, by = min(X), max(X), min(Y), max(Y); P = {}
    seeds = [(ax + (bx - ax) * u, ay + (by - ay) * v) for u, v in ((.12, .4), (.38, .15), (.4, .8), (.62, .45), (.85, .2), (.88, .8))]
    for (x, y), v in q.items(): P.setdefault(min(range(6), key=lambda i: math.dist((x, y), seeds[i]) + 2 * noise2(x // 2, y // 2, i)), {})[x, y] = v
    B = []
    for i, r in P.items(): mx, my = round(sum(x for x, _ in r) / len(r)), round(sum(y for _, y in r) / len(r)); r = r if c.kept else claw_(r, mx, my); B.append((i, mx, my, Cell(ink({(x - mx, y - my): v for (x, y), v in r.items()}), True), (mx - (ax + bx) / 2) * .13 + way * (.8 + .5 * noise2(i, 2)), 1.1 + 1.5 * noise2(i, 5)))
    def d(sc, t):
        k = t - t0
        if k > 12: return
        for i, mx, my, cell, vx, vu in B:
            h = max(0, l0 - my); T = (vu + math.sqrt(vu * vu + .8 * h)) / .4; e = min(k, T); u = h + vu * e - .2 * e * e; cl = rot(cell, round(e * (9 + 5 * (i % 3)) * s / 15) * 15) if k else cell
            if k > 7: cl = Cell({p: v for p, v in cl.px.items() if noise2(*p, i) > (k - 7) / 6}, True)
            sc.put(cl, x0 + mx + vx * e, y0 + 1, lift=max(2, u), shadow=False, z=.6)
    c.each.append(d); c.burst('turf', x0, y0, 1, 3, 1.4, -90, 160, lift=1.3, shape='leaf', rest=5, glow=False)
def gone_big(c, b, way=1, horn=(2.7, 4.3)):                           # rise's, but the horn flies on along the blow and is gone soon: at his feet it lay in the calm end
    if b.hidden: return
    b.flash = 0; b.stunned = 26; q = {p: v for p, v in b.cell().px.items()}; b.tok = object(); b.hidden = True; x0, y0, t0 = b.x, b.y, c.t; f = b.f; P = {n: {} for n in 'horn up low near far'.split()}
    for (x, y), v in q.items(): P['horn' if y < -17 else ('near' if x < 1 else 'far') if y > -6 else 'up' if y < -11 - x * .35 + noise2(x // 2, 3) * 2 else 'low'][x, y] = v
    cut = {(x, y) for n, r in P.items() for x, y in r if any((x + a, y + d) in q and (x + a, y + d) not in r for a, d in N4)}; order = sorted(cut, key=lambda p: math.dist(p, (-6 * way, -10)))
    M = {n: (round(sum(x for x, _ in r) / len(r)), round(sum(y for _, y in r) / len(r))) for n, r in P.items() if r}; B = {n: Cell(ink({(x - M[n][0], y - M[n][1]): v for (x, y), v in P[n].items()}), True) for n in M}
    FLY = dict(up=(2.7, 3.4, 13, 0), low=(1.7, 2.2, 9, 0), near=(-.6, .8, 0, 2), far=(.7, .6, 0, 1), horn=(*horn, 17, 0)); c.jolt = 4
    def d(sc, t):
        k = t - t0
        if k < 3: n = len(order) * (k + 1) // 3; px = dict(q); px.update({p: 'k' for p in order[:n]}); px.update({p: 'W' for p in order[max(0, n - 9):n]}); sc.put(Cell(px, True), x0 + (k % 2) * way, y0, shadow=False, z=7); return
        for n, (vx, vu, spin, wait) in FLY.items():
            if n not in B: continue
            j = k - 3 - wait; mx, my = M[n]; j = max(0, j); u = -my + vu * j - .19 * j * j; T = (vu + math.sqrt(vu * vu + .76 * -my)) / .38; e = j - T
            if e > 0: j = T; u = 3 if n != 'horn' else 4
            if e > (7 if n == "horn" else 14): continue
            cell = B[n]; ang = round(spin * j * way / 15) * 15; cell = rot(cell, ang) if ang else cell
            if e > (2 if n == "horn" else 6): cell = Cell({p: v for p, v in cell.px.items() if noise2(*p, 3) > (e - (2 if n == 'horn' else 6)) / (5 if n == 'horn' else 8)}, True)
            sc.put(cell, x0 + mx + vx * j * way, y0 + 1, lift=max(3, u), shadow=False, z=7)
    c.each.append(d); c.thud(b.x, b.y, 1.1)
class Meadow(Stage):
    def __init__(s): super().__init__(); s.inks = set(); s.t0 = 0; s.each.insert(0, s.blow_)
    def dust(s, x, y, n=5, way=0, *a, **k): s.burst('turf', x, y, 1, min(4, n // 2 + 1), 1.2, 180 if way > 0 else 0, 80, lift=1.1, shape='leaf', rest=6, glow=False)
    def thud(s, x, y, size=1, turf=True): s.burst('turf', x, y, 1, round(6 * size), 1.6, -90, 160, lift=1.5, shape='leaf', rest=8, glow=False); s.burst('dirt', x, y, 1, round(3 * size), 1.4, -90, 160, lift=1.6, shape='chip', rest=6, glow=False)
    kept = False                                     # a clip the user keeps px for px: its foes come apart as they did
    bare = None                                      # (x, y, how far, since when, frames whole, frames to close): the ring the fist has emptied; the hatch comes back over it from its shore
    def blow_(s, sc, t):
        m = s.me; r, x0, y0 = m.r if m.mode == 'grow' else 0, m.px0, m.py0
        if s.bare:
            x, y, R, t0, full, shut = s.bare; R *= min(1, 1 - (t - t0 - full) / shut); G = {}
            if R < 4: s.bare = None
            else:
                for a in range(-round(R * 1.3), round(R * 1.3) + 1):
                    for b in range(-round(R * .6), round(R * .6) + 1):
                        d = math.hypot(a, b / FLAT) / rim(math.atan2(b / FLAT, a)) + 5 * soft(a, b * 1.6, 4)
                        if d < R and (m.mode != 'pull' or m.mt > 4 or d > R * (1 - m.mt * .24)): G[a, b] = 'l'
                sc.flat(Cell(G, True), x, y)
                if r < R: r, x0, y0 = R, x, y
        sc.flat(Cell(wind(t, r, -x0 - 4, 180 - x0, -y0, 104 - y0), True), x0, y0)
    def film(s, gen, tail=18, cap=212):              # cut where the scene is over; ink frames: all that is not meadow is black, the meadow snow
        end = []
        def g():
            yield from gen; end.append(len(s.sc.frames))
            while True: yield
        fr = super().film(g(), n=cap); e = end[0] if end else cap; end or print('cut by the cap'); land = {INV_[c] for c in 'lgs'}
        for i in s.inks:
            if i >= len(fr): continue
            im = fr[i]; p = im.load(); K = {(x, y) for x in range(im.width) for y in range(im.height) if p[x, y] not in land or p[x, y] == INV_['s'] and 0 < y < im.height - 1 and INV_['s'] in (p[x, y - 1], p[x, y + 1])}
            for _ in range(2): K |= {(x, y) for x, y in {(a + i_, b + j) for a, b in K for i_, j in N4} - K if sum((x + a, y + b) in K for a, b in N4) > 2}
            for x in range(im.width):
                for y in range(im.height): p[x, y] = INV_['k' if (x, y) in K else 'W']
        return fr[:min(cap, e + tail)]
INV_ = {c: q[:3] for q, c in stage.BACK.items()}
def later(c, n):
    def g(): c.stop = max(c.stop, n); yield
    c.go(g())
def put(c, fn, x, y, up=0, z=1, n=99, f=1):
    t0 = c.t
    def d(sc, t):
        q = fn(t - t0) if t - t0 < n else None
        if q: sc.put(Cell({(a * f, b): v for (a, b), v in q.items()}, True), x, y, lift=up, shadow=False, z=z)
    c.each.append(d)
def wave_at(k): return 14 + 4.8 * k                  # how far from his feet the laid grass has come, k frames after his hand opened
class Waiter(Him):
    def __init__(s, c, x, y, level):
        super().__init__(c, x, y, level, Iron(level), tone={1: 'Wyb', 2: 'Wyb', 3: 'WWy'}[level]); s.rest = s.p = STAND; s.r = 0; s.goal = 0; s.rate = .9; s.mode = 'grow'; s.mt = 0; s.r0 = 0; s.px0, s.py0 = x, y; s.lean_to = None
    def man(s): return Open(s.look, s.live(), s.gear, s.chains if not s.calm else None)
    def go_(s, mode): s.r0, s.mode, s.mt, s.goal = s.r, mode, 0, 0
    def pull(s, fist=None): r = s.r; s.go_('pull'); s.c.bare = (s.px0, s.py0, r, s.c.t, *((12, 14), (12, 14), (5, 7))[s.level - 1]) if r > 4 else None     # three frames before the blow and on it: all that stood still goes into the fist
    def grow(s, r, rate=.9): s.goal, s.rate = r, rate; (setattr(s, 'mode', 'grow'), setattr(s, 'r', 0), setattr(s, 'px0', s.x), setattr(s, 'py0', s.y)) if s.mode != 'grow' or not s.r else None
    def tick(s):
        super().tick(); s.mt += 1
        if s.mode == 'grow':
            s.r = min(s.goal, s.r + s.rate) if s.goal >= s.r else s.r
            if s.r and abs(s.x - s.px0) > 5: s.go_('fall')
        elif s.mt > 30: s.r = 0
    def settle(s, n=6): s.p = s.p.but(roll=0); yield from s.play(Key(STAND, n, how='both', lift=0)); s.p = STAND; s.calm = True
    def go(s, dx, speed=1.3, run=False, **k): yield from super().go(dx, speed, run, pose=GO.but(lean=.26, sink=-8, near=(-14, -1), far=(12, -5)) if run else GO, **k)
    def dash(s, dx=40, n=8):
        s.solid = False; back = (dx > 0) != (s.f > 0); s.c.dust(s.x, s.y, 7, s.f); low = W_(sink=-8, lean=.1, feet=((-10, 0), (9, 0))); way = W_(sink=-7, lean=-.1 if back else .28, near=(-16, -1), far=(14, -4), feet=((-15, 0), (9, 0)))
        yield from s.play(Key(low, 2), Key(way, n, abs(dx) * (-1 if back else 1)), Key(low, 3)); s.solid = True; s.c.dust(s.x + 4 * s.f, s.y, 5, -s.f)
    def swept(s, keep=2): return super().swept(keep)
    def draw(s, sc):
        super().draw(sc); L = s.level; r = s.r if s.mode == 'grow' else s.r0; k = s.mt; R = {}
        if r < 2 or s.mode != 'grow' and k > (30 if s.mode == 'wave' and L == 1 else 13): return
        h_ = s.man().handat[0]; fist = (h_[0] * s.f, h_[1])
        ink_ = s.mode == 'pull' and len(s.c.sc.frames) in s.c.inks; mode = 'go' if ink_ else s.mode; k -= 3 * ink_
        def way(x, y, u, a):                         # its way into the fist, a little round it: a 0 where it stood, 1 there
            X, Y = fist[0] - x, fist[1] - (y - u); e = a ** 1.7; o = math.sin(e * math.pi) * .16; return x + X * e - Y * o, y - u + Y * e + X * o * (1 if y < 0 else -1)
        def torn(x, y, u, d, v, l, tones, wide):     # outer ones leave first
            a = (k - (1 - d / r) * 2.7 - v * .5) / 2.6 + (k > 3) * .1
            if a <= 0: return False
            if a < 1 and (a < .25 or v > (0, 0, .3, .5)[L]):
                b = max(0, a - l / 60 - (.16 if k < 4 else .34)); P_ = [way(x, y, u, b + (a - b) * i / 9) for i in range(10)]; q = R.setdefault(min(-2, round(y / 2) * 2), {})
                for i in range(len(P_) - 1):
                    n = max(1, round(math.dist(P_[i], P_[i + 1])))
                    for j in range(n): X, Y = (P_[i][z] + (P_[i + 1][z] - P_[i][z]) * j / n for z in (0, 1)); [q.__setitem__((round(X), round(Y) + w), tones[min(len(tones) - 1, i * len(tones) // 9)]) for w in range(wide if i > 4 else 1)]
            return True
        for x, y, d, v in spots(STEP[L - 1]):
            if d >= r or not (h := tall(L, x, y, d, v, r)): continue
            if s.mode == 'grow' and any(g.perch and abs(y + s.py0 - g.y) < 12 and -13 < (x + s.px0 - g.x) * (1 if g.x > s.x else -1) + 1 < 13 and (h := min(h, 7)) and (x + s.px0 - g.x) * (1 if g.x > s.x else -1) < -7 for g in s.c.foes if not g.hidden and hasattr(g, 'perch')): continue
            if s.mode == 'grow' and L > 1 and any(abs(x + s.px0 - g.x) < 12 and -3 < y + s.py0 - g.y < 11 for g in s.c.foes if not g.hidden and not g.lift): h = min(h, 4)
            q = R.setdefault(round(y / 2) * 2, {})
            if mode == 'grow': tuft(q, L, x, y, h, v, fist)
            elif mode == 'pull':
                if not torn(x, y, h * .6, d, v, h + 4, ('ggs' if v > .8 else 'ggg', 'nkk', 'gyy')[L - 1], 1 + (L < 3)): tuft(q, L, x, y, h, v, fist, (1 if fist[0] > x else -1) * min(h * .8, 3 + 2 * k))
            elif s.mode in ('fall', 'drop'): h = round(h * (1 - k / 8)); tuft(q, 1 if L == 1 else L, x, y, h, v, fist, k * .8) if h > 1 else None
            elif mode == 'go' and v > (.1 if L < 3 else .42) + k * .12 and k < 7:
                X = x + s.f * (4 * k + 1.2 * k * k); l = 4 + 2 * k; u = h * .5 + v * 8; c = ('gg', 'kn', 'Wy')[L - 1]
                [q.__setitem__((round(X + i), round(y - u)), c[i * s.f < 0]) for i in range(-l // 2, l // 2) if not -30 < X + i + s.px0 - s.x < 30 and not any(abs(X + i + s.px0 - g.x) < 15 and abs(y) < 16 for g in s.c.foes if not g.hidden)]
            elif s.mode == 'wave' and L == 1:        # light 1: thrown down from his feet outward, the light underside up on the front, then combed flat, away from him
                w = wave_at(k); e = (w - d) / 9
                if e <= 0: tuft(q, L, x, y, h, v, fist)
                elif v > (k - 16) / 14:
                    n = math.hypot(x, y) or 1; l = round((5 + 4 * v) * (1.35 if e < 1 else 1)); up_ = h * .5 * max(0, 1 - e)
                    for j in range(l):
                        X, Y = round(x + x / n * j), round(y + y / n * j - up_ * math.sin((j + 1) / l * 2.2)); q[X, Y] = ('gsWs' if e < 1 else 'gsss' if e < 2 else 'gggs' if v > .6 else 'gggg')[min(3, j * 4 // l)]
                        if e < 1 and j > 1: q[X, Y + 1] = 's' if e < .5 else 'g'
            elif s.mode == 'wave':                   # the front runs out: before it they stand, on it they are thrown down, behind it they lie along the way out
                w = k * 5.5 - 2; o = 1 if x > 0 else -1; lie = min(1, max(0, (w - d) / 8)); hh = max(2, round(h * (1 - .72 * lie) * (1 + .5 * (0 < w - d < 7)))) if k < 11 else 2; tuft(q, L, x, y, hh, v, fist, o * 7 * lie)
            elif s.mode == 'spike': g = (1.5, 2.6, 2.9, 2.6, 2.2, 1.8, 1.4, 1.1, .9, .7, .5, .3, .2, .1)[min(13, k)]; hh = round(h * g * .8); [blade(q, x + a, y, max(1, hh - a * 3), -x * .06, 'yknk' if a == 0 and k < 5 else 'nkk', 2) for a in (0, 2)] if v > .12 else None
        [sc.put(Cell(q, True), s.px0, s.py0 + y, shadow=False, z=-1) for y, q in ((y, {(a, b - y): c for (a, b), c in q.items()}) for y, q in R.items())]
        if L == 3:
            for x, y, up, i in drops(r):
                if s.mode == 'grow': up += math.sin(s.c.t * .12 + x) * .9
                elif s.mode == 'pull' and not ink_:
                    if torn(x, y, up, min(r, math.hypot(x, y / FLAT)), i / 3, 9, 'yWW', 2): continue
                elif mode == 'go':
                    x += s.f * (5 * k + 1.5 * k * k); i = 3
                    if round(y) % 2 or -30 < x + s.px0 - s.x < 34: continue
                elif s.mode == 'wave': x *= 1 + k * .16; y *= 1 + k * .16; i = 3
                else: up -= .5 * k * k
                if up < 0 or k > 7 and s.mode != 'grow': (-3 < up and sc.flat(Cell({(-2, 0): 'y', (2, 0): 'y', (0, -1): 'W', (-1, 1): 'y', (1, 1): 'y'}, True), s.px0 + x, s.py0 + y)); continue
                if i == 3: a = math.atan2(y, x) if s.mode == 'wave' else 0; l = 3 + min(k, 5) * 1.6; px = ink({(round(math.cos(a) * j), round(math.sin(a) * j)): 'W' if j > 0 else 'y' for j in range(-round(l), round(l) + 1)})
                else: px = ink(block(DROP[i], (0, 0), 0)); sc.flat(Cell({(0, 0): 'g', (1, 0): 'g'}, True), s.px0 + x, s.py0 + y)
                sc.put(Cell(px, True), s.px0 + x, s.py0 + y, lift=up, shadow=False, z=0)
class Cut:                                           # the furrow live: runs out in 5 frames, stays, closes from its thin end
    def __init__(s, c, x, y, level, L, w, f=1, slope=0, run=5, stay=30, seed=3, up=1.0, per=6, torn=12, drive=0): s.per = per; s.torn, s.drive = torn, drive; s.c, s.x, s.y, s.level, s.L, s.w, s.f, s.slope, s.run, s.stay, s.seed, s.up, s.t0 = c, x, y, level, L, w, f, slope, run, stay, seed, up, c.t; c.each.insert(1, s.draw); c.jolt = max(c.jolt, 4)
    def k(s): t = min(1, (s.c.t - s.t0 + 1) / s.run); return 1 - (1 - t) ** 2.4 if s.drive else t      # drive: a body ploughs it, fast, then slower
    def tip(s): return s.x + s.f * s.L * s.k()
    def draw(s, sc, t):
        k = t - s.t0; shut = max(0, (k - s.stay) / 12)
        if shut >= 1: return
        G = furrow(s.level, s.L, s.w, s.k(), shut, s.seed, s.slope, s.torn if k < s.run + 2 or s.drive else 0, s.drive); sc.flat(Cell({(x * s.f, y): c for (x, y), c in G.items()}, True), s.x, s.y)
        for q, x, y, u in sods(s.L, s.w, s.k(), s.seed, s.slope, k * 1.3, s.up, per=s.per):
            if noise2(round(x), 4, 1) > shut * 1.3: sc.put(Cell(q, True), s.x + x * s.f, s.y + y, lift=max(0, u - shut * 3), shadow=False, z=-.5)
def walk(f, x, y=None, speed=1.6): f.way = (x, f.y if y is None else y); f.speed = speed
def fly(c, f, dx, lift, n=14, turn=300, die=1, dy=0, wait=0):      # a foe on its way: two frames with the blow, then an arc; it turns, lands and comes apart
    f.tok = tok = object(); f.grip = True; f.way = None; s = 1 if dx > 0 else -1
    def g():
        for _ in range(wait): yield
        x, y, l, a = f.x, f.y, f.lift, f.turn
        for i in range(n):
            if f.tok is not tok or f.hidden: return
            t = (i + 1) / n; e = 1 - (1 - t) ** 1.5; f.x, f.y, f.lift, f.turn = x + dx * e, y + dy * e, l * (1 - t * t) + lift * 4 * t * (1 - t), a + s * turn * t; f.stunned = 10; yield
        f.grip = None; f.vu = f.vx = 0; f.lift = 0; c.thud(f.x, f.y, .7)
        if c.kept: f.turn = 0
        if die: gone(c, f, s * .8)
        f.turn = 0
    c.go(g())
def touch(c, me, f, stop=2, scrap=True): f.way = None; f.hit(0, 0, 0, 24, scrap=False); scrap and c.burst('steel', f.x, f.y + 1, f.high + f.lift, 4, 2, 0 if f.x > me.x else 180, 110, lift=1.6, shape='shard', rest=3, streak=0, life=14); later(c, stop)
LIMB = dict(jab=(JAB, 'f', lambda m: m.handat[1], 9), toe=(TOE, 'F', lambda m: m.footat[1], 9), heel=(HEEL, 'F', lambda m: m.footat[1], -9), shove=(SHOVE, 'f', lambda m: m.handat[1], 9), knee=(KNEE, 'F', lambda m: m.kneeat[1], 10))
PRE = dict(jab=W_(sink=-9, lean=-.06, far=(6, -4)), toe=W_(sink=-10, lean=-.05, far=(10, -2), feet=((-7, 0), (6, -8)), knee=(-.3, -1), front=(1, 0, 1, 1)), heel=W_(lean=.1, far=(14, -4), feet=((3, 0), (4, -7)), knee=(-.3, -1), front=(1, 0, 1, 1)), shove=W_(sink=-7, lean=-.1, near=(-15, 0), far=(14, -1), feet=((-12, 0), (8, 0))), knee=W_(sink=-8, lean=.05))
def land(me, key):                                    # a blow up to its last frame, that one set and not yet drawn: the caller lays the hit on it, then yields
    g = me.play(key)
    for _ in range(key.n - 1): next(g); yield
    next(g); FACTS.setdefault('land', []).append(len(me.c.sc.frames))
def poke(c, me, name, f, dx=14, lift=6, n=10, turn=0, die=0, hold=4, pre=4, mark=False, deep=0):      # light: his feet stay where they are, the still does not break
    p, sm, at, off = LIMB[name]; keys.tap('light'); yield from me.play(Key(PRE[name], pre, how='both')); yield from land(me, Key(p, 3, how='into', smear=sm)); off -= deep if off > 0 else -deep
    if f: x, _, _ = me.at(at(me.man())); f.x += max(-5, min(5, x + off * me.f - f.x)) if not mark else 0; touch(c, me, f, 1 if mark else 2)
    yield
    if f and mark: f.marks = getattr(f, 'marks', 0) + 1; f.over = [lambda q: {(x, y - f.high - 1): 'k' if v == '#' else 'W' for (x, y), v in block('#..#.\nW#.W#\n.W#W.\n.#W#.\n#..W#', (0, 0), 0).items()}]
    elif f:
        s = 1 if off * me.f > 0 else -1; f.x += 2 * s; yield
        f.x += 3 * s; fly(c, f, dx * s, lift, n, turn, die)
    yield from me.play(Key(p, hold)); yield from me.settle(5)
def draw_back(me, i, n=6): yield from me.play(Key(DRAW[i], n, how='both'))
def the_blow(c, me, F, L=60, w=11, kind=None, go=12, inkn=0, size=1.0, hold=8, take=None, cut=True, pose=BLOW, up=1.0, slopes=(0,), stay=30, offs=(0,), per=6, torn=12, drive=0):
    """heavy: fist, contact, two frames with it, then the land. F: the row, nearest first; take(f, i, cut): what happens to each when the cut reaches it"""
    l = me.level; me.pull(); yield; yield from land(me, Key(pose, 3, go, 'into', 'n')); x, _, u = me.at(me.man().handat[0]); f = F[0] if F else None; c.jolt = 4
    if f: f.x += max(-6, min(6, x + 10 * me.f - f.x)) if not f.big else x + 8 * me.f - f.x; touch(c, me, f, 3); K = kind or f'b{l}'; f.high_ = f.high; put(c, lambda k: None if len(c.sc.frames) in c.inks or len(c.sc.frames) - 1 in c.inks else burst(K, l, size, (0, 1, 1, 2, 2)[min(4, k)]), f.x + 3 * me.f, f.y - 2, 10, -.9, 5, me.f)
    yield
    X = f.x if f else x + 8 * me.f; cuts = []
    for i in range(0 if drive else 2): f and f.big and setattr(f, 'x', f.x - 4 * me.f); f and setattr(f, 'x', f.x + 4 * me.f); yield
    if cut: cuts = [Cut(c, X + (-4 if drive else 28 if inkn else 20) * me.f, me.y + 1 + o, l, L, w, me.f, sl, seed=3 + i, up=up, stay=stay, per=per, torn=torn, drive=drive, **(dict(run=12) if drive else {})) for i, (sl, o) in enumerate(zip(slopes, offs))]
    if inkn: c.inks |= set(range(len(c.sc.frames), len(c.sc.frames) + inkn))
    if inkn:
        for _ in range(inkn - 1): yield
    def row():
        done = set()
        for _ in range(16):
            for i, q in enumerate(F):
                if i not in done and (not cuts or (cuts[0].tip() - q.x) * me.f > -4 or i == 0): done.add(i); (i and touch(c, me, q, 0)); take(q, i, cuts[0] if cuts else None) if take else fly(c, q, (30 + 8 * i) * me.f, 14, 14)
            yield
    c.go(row()); me.cuts = cuts
    if inkn: yield
    if drive: yield from me.play(Key(LOW, 5, how='both'))
    yield from me.play(Key(LOW if drive else pose, hold))
def shot(c, me, x, y, up=14, v=5.0, keep=False):                 # a thorn flung at him: it stops in the air at the shore of the still, trembles, hangs. -> the state: .x, .go(vx) sends it on
    class S: pass
    s = S(); s.x, s.y, s.up, s.v, s.hung, s.vu, s.dead = x, y, up, v * (1 if x < me.x else -1), 0, 0, False; T = 'nn......\nybbn....\nybbbbyyW\nybbn....\nnn......' if s.v > 0 else '......nn\n....nbby\nWyybbbby\n....nbby\n......nn'
    def d(sc, t):
        if s.dead: return
        a = math.atan2((s.y - me.py0) / FLAT, s.x - me.px0); reach_ = me.r * rim(a) * math.hypot(math.cos(a), math.sin(a) * FLAT)
        if not s.hung and me.mode == 'grow' and abs(s.x + s.v - me.px0) < reach_ + 1 and me.r > 12: s.hung = 1; s.v = 0; c.burst('turf', s.x, s.y, s.up, 3, 1, -90, 180, lift=.8, shape='leaf', rest=3, glow=False)
        if s.hung: s.hung += 1
        if s.hung and me.mode != 'grow' and not s.v: s.vu -= .4; s.up += s.vu
        if s.hung and not s.v and me.mode in ('pull', 'wave', 'fall') and not (keep and (not c.inks or len(c.sc.frames) <= max(c.inks))): c.burst('steel', s.x, s.y, s.up, 3, 1, 90, 160, lift=.6, shape='shard', rest=5, streak=0, life=16); s.dead = True; return     # the still is over: it falls to splinters, whole it was a dart off the struck crab
        s.x += s.v; j = (s.hung % 2) * (1 if s.hung < 12 else 0); s.dead = s.up <= 0 or not -10 < s.x < 190
        px = ink(block(T, (0, 0), 0)); [px.__setitem__((-i * (1 if s.v > 0 else -1), 0), 'y') for i in range(6, 18)] if s.v else None
        sc.flat(Cell({(i, 0): 'g' for i in range(-4, 5)}, True), s.x, s.y); sc.put(Cell(px, True), s.x, s.y, lift=s.up + j, shadow=False, z=2)
    c.each.append(d); return s
def leap_in(c, me, f, x, up, n=14, arc=10):          # level 3: it jumps at him and stays in the air where the still begins
    f.way = None; f.tok = object(); f.grip = True; f.hung = False
    def g():
        x0, l0 = f.x, f.lift
        for i in range(n): t = (i + 1) / n; e = 1 - (1 - t) ** 2.4; f.x = x0 + (x - x0) * e; f.lift = up * e + arc * math.sin(e * math.pi); f.lean = .18 * (1 if x < x0 else -1) * -1; yield
        f.hung = True; f.held_ = True
    c.go(g())
def pinned(f, k=1.0):                                # level 2: needles through the shell from below
    return lambda q: {p: v for i, (x, l, t) in enumerate(((-8, 13, -2), (-3, 19, -1), (3, 22, 1), (8, 15, 3))) for j in range(-10, round(l * k)) for p, v in (((round(x + t * j / 14), -j - 2), 'y' if j > l * k - 3 else 'k'), ((round(x + t * j / 14) + 1, -j - 2), 'k')) if j > 9 or j < 2}
