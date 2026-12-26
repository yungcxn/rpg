# fallow_pick.py: Fallow as he picked it: the lights walk backward (fallow.py, set b), the heavy is the swathe (set a) in one press, held the spin with its round.
# level 3's light without thorns: teasel heads cling to who treads in, shed at every step, what it walked on goes dead, and the hook bursts all of them
import fallow as F
from fallow import *
Q = F.Q
def put_at(px, x, y, art, flip=False):
    for b, row in enumerate(art):
        for a, v in enumerate(row):
            if v != '.': px[x + (len(row) - 1 - a if flip else a), y + b] = v
BURR = (('..k.k..', '.kkkkk.', 'kkpipk.', '.kiWppk', 'kkpppnk', '.kkpnk.', '..k.kk.'), ('.k..k..', '..kkkk.', 'kkppik.', '.kpiWpk', '.kpppnk', 'k.kpnkk', '..kk...'))       # a teasel head as it hangs on a hide: purple, one lit px, all hooks
POP = (('..k.k.k..', '.kkkpkkk.', 'kkpiiipkk', '.kiWWWik.', 'kpiWWWipk', '.kiWWWik.', 'kkpiiipkk', '.kkkpkkk.', '..k.k.k..'), ('..kk...kk..', '.kpik.kipk.', 'kpiWk.kWipk', '.kkk...kkk.', '.....W.....', '.kkk...kkk.', 'kpiWk.kWipk', '.kpik.kipk.', '..kk...kk..'), ('.kk.......kk.', 'kipk.....kpik', '.kk.......kk.', '.............', '......p......', '.............', '.kk.......kk.', 'kppk.....kppk', '.kk.......kk.'))
@functools.lru_cache(maxsize=999)
def teasel(v, turn, head):                              # level 3's stalk, lying: all combed the same way across the path, thin, its head big and purple as on the standing ones; without it a bare broken neck
    r = random.Random(v * 31 + 3); a = math.radians((24 if turn else 40) + r.uniform(-4, 4)); n = r.randrange(11, 14); u, w = math.cos(a), math.sin(a) * .9; o = {}
    for j in range(n if head else n - 3):
        X, Y = round(u * (j - n / 2)), round(w * (j - n / 2)); o.setdefault((X, Y + 1), 'k'); o[X, Y] = 'l' if j < 2 else 'n'
    if head:
        for j in range(7):                              # an egg along the stalk
            for b in range(-3, 4):
                if abs(b) <= (1.2, 2.2, 2.6, 2.6, 2.2, 1.4, .5)[j]: x, y = round(u * (n / 2 + j) + w * b * .9), round(w * (n / 2 + j) - u * b * .9); o[x, y] = 'i' if b > 0 and (j + b) % 2 == 0 else 'p'
        q = {p: c for p, c in o.items() if c in 'pi'}; o = {**{(x + a_, y + b_): 'k' for x, y in q for a_, b_ in ((1, 0), (-1, 0), (0, 1), (0, -1))}, **o}; X, Y = round(u * (n / 2 - .5)), round(w * (n / 2 - .5)); o[X + 3, Y - 2] = o[X - 1, Y + 3] = 'l'
    return o
class Blight:                                           # the dead ground of a scene, one torn patch however many feed it: a thin strip, green gone dull, earth in its heart; it runs out from each spot and closes from its edge
    def __init__(s, c): s.c, s.px = c, {}; c.each.append(s); s.rim = 'g' if c.place in ('grass', 'lawn', 'poppies') else 'o'
    def add(s, x, y, r, n=90, wait=0):
        t = s.c.t + wait; x, y = round(x), round(y)
        if r > 6: w = random.uniform(0, 6.3); [s.add(x + math.cos(w + e) * r * .95, y + math.sin(w + e) * r * Q * .9, r * random.uniform(.32, .5), n - 8, wait + 3) for e in (0, 2.4, 4.1)]
        for a in range(-round(r * 1.6), round(r * 1.6) + 1):
            for b in range(-round(r * Q * 1.6), round(r * Q * 1.6) + 1):
                d = math.hypot(a, b / Q * 1.5) / r + (soft(x + a, y + b, 4) - .5) * .6 + (soft((x + a) // 3, (y + b) // 2, 8) - .5) * .4
                if d >= 1 or not 2 < y + b < 100: continue
                o = s.px.get((x + a, y + b)); s.px[x + a, y + b] = (min(o[0], d) if o and o[2] > t else d, min(o[1], t + d * 6) if o and o[2] > t else t + d * 6, max(o[2] if o else 0, t + n - d * 22))
    def __call__(s, sc, t):
        t = s.c.t; o = {p: 'p' if d < .5 and noise2(*p, 9) > .96 else 'u' if d < .6 and noise2(p[0] // 2, p[1], 5) > .45 else s.rim for p, (d, a, b) in s.px.items() if a <= t < b}; o and sc.flat(Cell(o), 0, 0)
        if t % 40 == 0: s.px = {p: q for p, q in s.px.items() if q[2] > t}
def blight(c, *a, **k): (getattr(c, 'dead_', None) or c.__dict__.setdefault('dead_', Blight(c))).add(*a, **k)
def pop(c, x, y, up=0, wait=0, drops=1, z=2, hop=0):    # a head swells, leaps off its stalk, splits, its shreds fly and what was in it runs
    n = 2 + (hop > 0) * 2
    def d(sc, k):
        a = POP[0 if k < n else 1 if k < n + 2 else 2]; px = {}; put_at(px, -(len(a[0]) // 2), -len(a) // 2 + (k > n + 2), a); sc.put(Cell(px), x, y, lift=up + 2 + hop * (1 - (1 - min(1, (k + 1) / (n + 1))) ** 2) - max(0, k - n - 2), shadow=hop > 0 and k < n + 2, z=z)
    def go(): fx(c, n + 5, d); later(c, n, lambda: [Drop(c, x, y, up + hop + 3, random.uniform(-1.7, 1.7), random.uniform(-.5, .5), random.uniform(1.4, 2.8), random.choice((1, 2, 2))) for _ in range(drops)])
    later(c, wait, go) if wait else go()
class Clings:                                           # the heads on one foe: they sit on its outline, before it, turn and sink with it
    def __init__(s, c, g): s.c, s.g, s.q, s.t = c, g, [], 0; g.clings = s; c.each.append(s)
    def spot(s):                                        # the place on its outline farthest from the others
        g = s.g; px = g.cell().px; f = g.f; E = [(x, y) for x, y in px if -g.high * 2 < y < -3 and ((x - 1, y) not in px or (x + 1, y) not in px or (x, y - 1) not in px) and sum((x + a, y + b) in px for a in range(-3, 4) for b in range(-3, 4)) > 22] or [(0, -4)]
        x, y = max(random.sample(E, min(40, len(E))), key=lambda p: min([math.hypot(p[0] - a * f, p[1] - b) for a, b, *_ in s.q] or [-p[1] / 2])); return x * f, y
    def full(s): return len(s.q) >= getattr(s.c, 'cap', 5)
    def add(s, x, y): s.full() or s.q.append([*s.spot(), s.t, x - s.g.x, y - s.g.y, len(s.q)])      # off the stalk at x, y onto it, a hop of four frames
    def where(s, q):
        g = s.g; x, y = q[0] * g.f * (2 - g.sq), q[1] * g.sq
        if g.turn: a = math.radians(g.turn); u, v = x, y + g.high; x, y = u * math.cos(a) - v * math.sin(a), u * math.sin(a) + v * math.cos(a) - g.high
        return x, y
    def __call__(s, sc, t):
        s.t += 1; g = s.g
        if g.hidden: return
        for q in s.q:
            x, y = s.where(q); k = min(1, (s.t - q[2] + 1) / 5); x, y = lerp(q[3], x, k), lerp(q[4], y, k) - 7 * math.sin(k * math.pi); px = {}; put_at(px, -3, -3, BURR[q[5] % 2], q[5] % 3 == 0); sc.put(Cell(px), g.x + x, g.y + 1, lift=g.lift + 1 - y, shadow=False, z=1)
    def shed(s):                                        # each one lets a drop go
        for q in s.q[-3:]: x, y = s.where(q); e = 1 if x > 0 else -1; Drop(s.c, s.g.x + x + 4 * e, s.g.y, max(2, -y + s.g.lift), e * random.uniform(.4, .9), random.uniform(-.2, .3), random.uniform(.2, .9), 2)
    def burst(s, gap=3, drops=2):                       # one after the other, from the one that hangs highest
        Z = sorted(s.q, key=lambda q: q[1])
        def one(q, last):
            if q not in s.q: return
            g = s.g; x, y = s.where(q); s.q.remove(q); pop(s.c, g.x + x + (3 if x > 0 else -3), g.y + 1, max(0, -y - 1 + g.lift), drops=drops, z=2); g.hits += 1; g.vx += .5 * g.f * -1 * (0 if g.big else 1); s.c.jolt = max(s.c.jolt, 2 + last); s.c.go(shaken(g))
        for i, q in enumerate(Z): later(s.c, 1 + i * gap, lambda q=q, i=i: one(q, i == len(Z) - 1))
        return 1 + len(Z) * gap
def shaken(g, n=3):
    for k in range(n): g.shake = True; yield
    g.shake = False
class Sick(F.Ill):                                      # level 3: a step makes the heads shed and dulls the grass it stepped on; the heads tell it, the hide keeps its colours
    def __call__(s, sc, t):
        g = s.f; q = getattr(g, 'clings', None)
        if s.l == 3 and q and q.q and not g.hidden and not g.grip and g.lift < 2 and math.hypot(g.x - getattr(s, 'px_', -99), g.y - getattr(s, 'py_', -99)) > 6: s.px_, s.py_ = g.x, g.y; blight(s.c, g.x + 3, g.y + 1, 7 + 2 * g.big + random.uniform(-1, 1), 50)
        if s.l == 3 and q and q.q: s.pale = 0
        super().__call__(sc, t)
    def pay(s, n):
        q = getattr(s.f, 'clings', None)
        if s.l < 3 or not q or not q.q: return super().pay(n)
        s.way = 0; s.cost += 1; q.shed(); s.c.go(shaken(s.f))
class Strip:                                            # level 3's strip: few teasels, all lying one way across the foe's path; who treads on one takes its head along
    def __init__(s, c, n=999): s.c, s.q, s.t, s.n = c, [], 0, n; c.strip = s; c.each.append(s)
    def lay(s, x, y, turn=False):                       # q: x, y, looks, born, trodden at, bursts at
        s.q = [q for q in s.q if abs(q[0] - x) > 5 or abs(q[1] - y) > 6 or q[4] is None]
        any(abs(q[0] - x) < 6 and abs(q[1] - y) < 6 for q in s.q) or s.q.append([x, y, random.randrange(24), s.t, None, None, turn])
    def leave(s, n=16): s.n = s.t + n
    def __call__(s, sc, t):
        s.t += 1; c = s.c; G = [g for g in c.foes if not g.hidden and g.lift < 3 and not getattr(g, 'wilts', 0)]; fade = max(0, (s.t - s.n + 16) / 16); low_ = {}
        for q in sorted(s.q, key=lambda q: q[1]):
            x, y, v, t0, tr, tb, turn = q; a = s.t - t0
            if (v + .5) / 24 < fade: continue
            if tr is None and tb is None and a > 5:
                for g in G:
                    if abs(g.x - 4 * (1 if g.x > c.me.x else -1) - x) < 4 and abs(g.y - y) < 12:
                        k = getattr(g, 'clings', None) or Clings(c, g)
                        if k.full(): continue
                        q[4] = s.t; k.add(x + 6, y + 5); ill = getattr(g, 'ill', None) or F.Ill(c, g, 3); g.hits += 1; ill.pay(3); break
            if tb is not None and s.t == tb: pop(c, x + 7, y + 5, 0, 0, 2, 0, 7); blight(c, x, y + 1, 7, 34, 3)
            whole = q[4] is None and (tb is None or s.t < tb)
            if not whole and s.t - (q[4] or tb) > 14 + v % 9: continue
            e = max(0, 3 - a); low_.update({(round(x + 3 * e) + p[0], round(y - e) + p[1]): k_ for p, k_ in teasel(v, turn, whole).items()})
        low_ and sc.flat(Cell(low_), 0, 0)
    def burst(s, x0, wait=0):                           # those nobody trod on, away from him
        for q in s.q:
            if q[4] is None and q[5] is None: q[5] = s.t + wait + int(abs(q[0] - x0) / 4)
def strip(c): return getattr(c, 'strip', None) or Strip(c)
def rake_on(h, n, back, rest):
    for j in range(n): yield from rake(h, 1 - j % 2 * 2, key=False, quick=2, back=back, rest=rest)
def drip(h, g, n, power=1.): spurt(h.c, g.x, g.y, g.high * .7 + g.lift, h.l, n, power); getattr(g, 'ill', None) or F.Ill(h.c, g, h.l)
def rake(h, side, long=False, back=21, key=True, quick=0, rest=3):      # level 3's light: draw_in's blow, but it leaves five or six teasels, not a heap; long: the hook drags the foe over what lies there
    c = h.c; f = h.fwd(); key and keys.tap('light'); R = 40 + 4 * long; a0 = 0 if long else -52 * side; a1 = 26 if long else 34 * side; w = 1 if long else side
    p = h.weapon.p; low_ = p[0] == 'f' and 30 < h.th(p[1]) % 360 < 110; e = (4 + 2 * long - quick) // 2 if low_ else 0
    if e: yield from h.move('back', 0, e, h.flat(136, 20, 1), 'out', back=True)      # round behind his boots, never up through him
    yield from h.move('chop' if long else 'back', 0, 4 + 2 * long - quick - e, h.aloft(-128, 23, 1), 'both', go=2, back=True if low_ else None); yield from h.move('drag', 1, 2, h.flat(a0 - 12 * w, R, w), 'into', go=5); c.thud(*h.P(a0 - 12 * w, R), .3)
    S = strip(c); m = 4 + 2 * long; T = foes(h, R + 15, 15); x0 = h.x; end = h.x - (back * 1.7 if long else back) * h.f; near_ = min([abs(g.x - x0) - g.w * .5 for g in T] or [R]); n = 6; b = end + 13 * h.f; e = x0 + (near_ - 1) * h.f; X = [] if long else [lerp(e, b, i / (n - 1)) for i in range(n)]
    def pull(k):
        t = ((k + 1) / m) ** 1.4; th = lerp(a0 - 12 * w, a1, t); r = lerp(R, 13, t); edge(h, lerp(a0 - 12 * w, a1, (k / m) ** 1.4), th, r + 3, 3); bx, by = h.P(th, r + 5); k % 2 and chaff(c, bx, by, 3, 2, h.th(180), 1.2)
        for x in list(X):
            if k == m - 1 or (bx - x) * h.f < 6: X.remove(x); S.lay(x, h.y + 3 + (len(X) * 7 % 3 - 1), False)
        if k == 0:
            for g in T: g.hit(-.3 * h.f if long else 0, 0, 0, 7, scrap=False); drip(h, g, 4); c.jolt = max(c.jolt, 2)
        if long:
            for i, g in enumerate(T):
                if not g.big: gx = h.x + max(28 + 7 * i, r + 4) * h.f; g.x = min(g.x, gx) if h.f > 0 else max(g.x, gx); g.stunned = 14; g.lean = -.25 * h.f; heel(c, g.x, g.y, 3)
    yield from h.move('drag', 2, m, h.flat(a1, 13, w), 'hang', go=-back * (1.7 if long else 1), fn=pull)
    for g in T: g.lean = 0
    c.jolt = 2 + long; chaff(c, *h.P(a1, 15), 3, 4, h.th(180), 1.3)
    if long: hook_burst(h, T); yield from h.move('hook', 2, 5, h.aloft(-104, 24, 1), 'out', go=-2)
    elif side > 0: yield from h.move('rip_back', 3, rest, h.flat(56, 16, 1), 'out', go=-2)
    else: yield from h.move('rip_back', 3, 3, h.flat(-142, 20, -1), 'out', go=-2, back=True); yield from h.move('rip_back', 3, rest - 3, h.flat(-146, 21, -1), 'out', back=True)
    return T
class Patch(F.Lane):                                    # a scene near its end lets the dead ground close sooner: c.lane
    def __init__(s, h, xs, f, n=150): super().__init__(h, xs, f, min(n, getattr(h.c, 'lane', n)))
F.Ill, F.Lane = Sick, Patch                              # the old chapter's moves now lay these
def hook_burst(h, G):                                   # what clings to them bursts, one head after the other; then what still lies on the strip, away from him
    n = max([g.clings.burst() for g in G if getattr(g, 'clings', None)] or [0]); h.c.wet = 0; strip(h.c).burst(h.x, 4); return n
def wilt(h, f, big=False):                              # as before, but its shell goes sooner and at 3 the ground takes it
    c, l = h.c, h.l; f.hits or print('UNTOUCHED', f.kind, c.t, sys._getframe(1).f_code.co_qualname, l); f.way = None; f.wilts = 1; f.vx = f.vy = 0
    def g():
        for k in range(12):
            f.sq = 1 - (.15 if big and f.turn else .5) * EASE['into']((k + 1) / 12); f.shake = k % 4 < 2; f.tint = SICK if k < 5 else {**{q: 'p' for q in 'osWey'}, **{q: 'n' for q in 'urblg'}}; f.stunned = 9; k == 5 and spurt(c, f.x, f.y, f.high * .8, l, 3, .8); k == 9 and getattr(f, 'clings', None) and f.clings.burst(1); yield
        table = dict(o='p', s='i', W='W', e='i', u='w', r='p', b='n', y='p', w='n', l='p', g='n'); shatter(c, f, 9 if not big else 15, 1.1, table, 1.5, 2, 3); f.hidden = True; spurt(c, f.x, f.y, f.high, l, (6, 8, 11)[l - 1] + 5 * big, 1.25); c.jolt = 2 + 2 * big
        blight(c, f.x, f.y, 13 + 6 * big, getattr(c, 'lane', 60) - 22) if l == 3 else dead(c, f.x, f.y, 13 + 6 * big, 38, 5)
    c.go(g())
# ---- the heavy tapped: the swathe's three blows in one press, low, back at his hip, and long and late from over his shoulder
def hedge(h, a, b, r, u0, u1, m=4):                     # a stretch of the smear with a height of its own: the blow climbs or drops as the blade does
    c, l = h.c, h.l; sm = getattr(h, 'sm', None); a, b = max(-86, min(80, a)), max(-86, min(80, b))
    if abs(a - b) < 1: return
    if sm is None or c.t - sm.last > 1: sm = h.sm = Smear(h, 5 + (l > 1))
    sm.last = c.t; hi = 7 * (h.dir == 'up'); [sm.q.append((h.x, h.y - hi - lerp(u0, u1, (j + .5) / m), h.th(lerp(a, b, j / m)), h.th(lerp(a, b, (j + 1) / m)), r + LONG[l - 1] * .35, c.t - 1 + (j + 1) / m, 1)) for j in range(m)]
def take_up(h, S, a, b, r):                             # the light's teasels that lie in the blade's way stand up again with the rest
    o = getattr(h.c, 'strip', None)
    for q in list(o.q if o else ()):
        t = math.degrees(math.atan2((q[1] - h.y) / Q, (q[0] - h.x) * h.f)); d = math.hypot(q[0] - h.x, (q[1] - h.y) / Q)
        if q[4] is None and min(a, b) <= t <= max(a, b) and d < r: o.q.remove(q); abs(q[0] - h.x) < 14 or any(not g.hidden and abs(q[0] - g.x) < g.w + 2 and -4 < q[1] - g.y < 12 for g in h.c.foes) or S.add(q[0], q[1], h.th(t) + 90, 1 if q[1] < h.y + 3 else (.6, .5, .42)[h.l - 1])
def blow(h, S, clip, a, b, u0, u1, m, step, keep_, v, side, far=False):      # one of the three; keep_: the side of him it lets stalks stand on
    c, l = h.c, h.l; w = 1 if b > a else -1; R = (22, 26, 30)[l - 1] + 4 * far; last = [a, u0]; got = []
    def strike(k):
        t = ((k + 1) / m) ** (.8 if not far else 1.25); th, up = lerp(a, b, t), lerp(u0, u1, t); lo, hi = keep_; p, q = max(lo, min(hi, last[0])), max(lo, min(hi, th)); abs(p - q) > 2 and S.arc(h, p, q, R + 9 * far + 11 * (h.dir == 'down' and not far)); take_up(h, S, last[0], th, R + LONG[l - 1])
        hedge(h, last[0], th, R + 3, last[1], up); x, y = h.P(th, R + 8); chaff(c, x, y - up * .6, l, 2 + l, h.th(th) + 90 * w); last[:] = th, up
        if not got and th * w > (-26 if not far else -40): G = foes(h, R + LONG[l - 1] * .7); cut(h, G, v, side=side * w); got.append(G)
        h.weapon.p = h.flat(th, R, w, up)
    step = max(0, min([step] + [(g.x - h.x) * h.f - 31 for g in c.foes if g.big and not g.hidden and abs(g.y - h.y) < 14]))      # he never steps into a big one
    for k in range(m):
        yield from h.move(clip, 1, 1, None, go=step / m, back=lerp(a, b, ((k + 1) / m)) < -8); strike(k)
    return got[0] if got else []
def turn_over(h, a, b, r, w, up):                       # the wrist turns the blade over for the way back: short for two frames, as it stands on its edge
    for k, th in enumerate((a, b)):
        x, y, e, f, u, v = seen(h.flat(th, r, w if k == 0 else -w, up), h.hand()); h.weapon.p = ('v', x, y, e * .45, f * .45, u, v); yield from h.move(('reap', 'back_reap')[k], 2 if k == 0 else 0, 1, None, back=v > 0)
    h.weapon.p = h.flat(b, r, -w, up)
def reap3(h, S, key=True):
    c, l = h.c, h.l; R = (22, 26, 30)[l - 1]; key and keys.tap('heavy')
    yield from h.move('reap', 0, 4, h.flat(-150, R - 7, 1), 'both', go=-2); yield from h.move('reap', 0, 2, h.flat(-160, R - 9, 1), 'out', go=-1)
    G = yield from blow(h, S, 'reap', -158, 62, 1, 1, 3, 5, (-6, 78), .4, .3)                    # low, along its shins
    yield from h.move('reap', 2, 1, h.flat(72, R - 2, 1, 2), 'out'); yield from turn_over(h, 84, 90, R - 4, 1, 4)
    yield from blow(h, S, 'back_reap', 88, -84, 5, 13, 3, 4, (-78, 6), .3, .5)                   # straight back, across its middle, climbing
    yield from h.move('back_reap', 2, 2, h.flat(-112, R - 3, -1, 16), 'out'); yield from h.move('broad_sweep', 0, 4, h.aloft(-142, R - 4, -1), 'both', go=-3); h.tremble = 1; yield from h.move('broad_sweep', 0, 5 + l, h.aloft(-158, R - 7, -1), 'out', go=-2); h.tremble = 0       # it hangs over his shoulder
    G = yield from blow(h, S, 'broad_sweep', -112, 58, 20, 1, 4, 13, (-50, 50), 1.1, .3, True)   # the long reap comes down out of there
    yield from h.move('broad_sweep', 1, 3, h.flat(66, R + 6, 1), 'out', go=2); yield from h.move('broad_sweep', 2, 3, h.flat(112, R - 8, 1), 'both', go=-2); yield from h.move('broad_sweep', 2, 3, h.flat(118, R - 9, 1), 'out')
    return G
def fall(h, S, G): lay(h, S, G); return h.move('broad_sweep', 3, 7, h.flat(124, (22, 26, 30)[h.l - 1] - 9, 1), 'out')
class Bank(Stand):                                      # the row looking up and down: from the middle out it goes over away from him, fanned, so its fall is seen from above
    def __init__(s, h): super().__init__(h.c, h.l); s.h = h
    def add(s, x, y, way, h=1.0): d = abs(x - s.h.x); super().add(x, y, way, (1 if d > 13 else .75) if s.h.dir == 'down' else h)
    def fall(s, way=0, x0=None, speed=9.):
        for q in s.q:
            if q[6] is None: e = q[0] - s.h.x; q[6] = (s.t + abs(e) / 7 + abs(q[1] - s.h.y) / 14, way + (1 if way < 0 else -1) * max(-52, min(52, e * 1.7)) + random.uniform(-6, 6))
def felled(h, g, n=8, lie=99, dx=1.2, dy=0):            # a big one goes over: slow, then all at once, and lies
    s = 1 if g.x >= h.x else -1; c = h.c
    def go():
        for k in range(n): lying(g, s * 90 * ((k + 1) / n) ** 2.2); g.x += s * dx; yield
        c.thud(g.x, g.y, 1); c.jolt = 6
        for k in range(lie):
            if g.hidden: return
            lying(g, s * (86 if k in (1, 2) else 90)); yield
    c.go(go())
_tip = F.tip_over
def tip_over(h, g, way=1, n=7, lie=26):                 # a big one is struck when the stalks are on it, never before; looking up or down it is thrown away from him
    if g.big: later(h.c, 9, lambda: (g.hit(way * 2.2, 0, 0, 14, scrap=False), poison(h, g), h.c.thud(g.x, g.y, .8))); return
    f = h.fwd()
    if not f[1]: return _tip(h, g, way, n, lie)
    def push():
        for k in range(10): g.y += f[1] * 2.4 * (1 - k / 14); yield
    later(h.c, 2, lambda: h.c.go(push())); later(h.c, 5, lambda: _tip(h, g, way, n, lie))
def lay_(h, S, G, speed=9.):                            # lay strikes who lies in it after five frames; a big one is left to tip_over
    big = [g for g in G if g.big]; _lay(h, S, [g for g in G if not g.big], speed); [tip_over(h, g, h.f) for g in big]
_lay = F.lay; F.tip_over = tip_over; lay = lay_
def light_blight(c, xs, n):                             # the ground under the fallen row, no black heap: what lies or stands on it is seen
    for i, (x, y) in enumerate(xs): blight(c, x, y, random.uniform(7, 11), n - 20, i % 4)
F.blighted = light_blight
_dead = F.dead
def dead_(c, x, y, r, n=60, seed=1): blight(c, x, y, r, n - 14) if r == 9 and c.me.l == 3 else _dead(c, x, y, r, n, seed)      # under the run on too
F.dead = dead_
def straws(o, x, y, ux, uy, n, i):                      # level 1's stalks of the round: a thin straw, a slim ear of grain on it, long awns; a short one beside it
    f = abs(ux) < abs(uy)
    for e, m, z in ((0, n, 7), ((3, -3)[i % 2], n * .55, 5)):
        ex, ey = (e, 0) if f else (0, e)
        for j in range(round(m) + 1): X, Y = round(x + ex + ux * j), round(y + ey + uy * j); o.setdefault((X + f, Y + (not f)), 'u'); o[X, Y] = 'o' if j < m * .5 else 's'
        ear = {}
        for j in range(z):
            X, Y = x + ex + ux * (m + j), y + ey + uy * (m + j); ear[round(X), round(Y)] = 'os'[j % 2]; b = 1 if j % 2 else -1
            if 0 < j < z - 1: ear[round(X - uy * b), round(Y + ux * b)] = 's'
        o.update(ink(ear))
        for b in (-1, 1): [o.setdefault((round(x + ex + ux * (m + z + k) - uy * b * (1 + k * .5)), round(y + ey + uy * (m + z + k) + ux * b * (1 + k * .5))), 's') for k in range(-1, 3)]
class Round(Stand):                                     # the round of the spin; he is its middle
    def __call__(s, sc, t):
        if s.l > 1: return super().__call__(sc, t)
        s.t += 1; gone = 0 if not s.off else (s.t - s.off[0]) / s.off[1]
        if gone >= 1: return
        for x, y, way, h, t0, i, d, w_ in sorted(s.q, key=lambda q: q[1]):
            if w_ < gone * 1.15: continue
            a = s.t - t0; lean = (70 * math.exp(-(a - 1) * .45) * math.cos((a - 1) * .9) if a > 1 else 70) + 4 * math.sin(s.t * .16 + x * .08) + (w_ - .5) * 20; phi = way; k = 0
            if d and s.t > d[0]: k = min(1, ((s.t - d[0]) / 5) ** 2); e = s.t - d[0] - 5; lean = lerp(lean if k < .3 else 4, 90, k) - (max(0, 9 - 5 * abs(e - 2)) if e > 0 else 0); phi = d[1]
            le, ph = math.radians(lean), math.radians(phi); px, py = math.sin(le) * math.cos(ph), math.sin(le) * math.sin(ph) * Q - math.cos(le); o = {}; straws(o, x, y, px, py, h * min(1, .5 + a * .25) * .9, i); y0 = round(y)
            q = Cell({(X, Y - y0): v for (X, Y), v in o.items()}); sc.flat(q, 0, y0) if k >= 1 else sc.put(q, 0, y0, shadow=False, z=0)
RING = ((34, 14), (39, 17), (43, 17))
def spin(h, turns, L, S, per=7):                        # the loved spin, he wanders L px in all turns but the last; in the last he stands, and round him, not behind him, the round goes up
    c, l = h.c, h.l; keys.let('heavy'); h.tremble = 0; R = (23, 27, 31)[l - 1]; th = 158; N = turns * per; x0 = h.x; d0 = h.dir; f = h.f; seen_ = {}; sg = -1; c.brief = 6; r, n = RING[l - 1]; cx = x0 + L * f; put = set()
    for k in range(N):
        e = min(1, .45 + k * .12); step = 360 / per * (1 if k > 2 else e); a = th; th += sg * step; q = (h.th(th) % 360 + 360) % 360; i = 0 if q < 45 or q > 315 else 1 if q < 135 else 2 if q < 225 else 3
        u = min(1, (k + 1) / (N - per + 1)); h.x = x0 + L * f * (1 - (1 - u) ** 1.25)
        h.weapon.p = h.flat(th, R, sg); h.act, h.i, h.held, h.own = 'spin', i, True, None; h.reel = 180 < q < 360; h.shift = (0, 0)
        edge(h, a, th, R + 3, 3 if l == 1 else 2, fat=1.01); k % 2 == 0 and chaff(c, *h.P(th, R + 10), l, 2 + l, h.th(th) + 90 * sg, 2)
        if k >= N - per:
            for j in range(n):
                w = 158 - 360 / n * (j + .5)
                if j in put or not 158 - (k - N + per + 1) * 360 / per <= w: continue
                put.add(j); m = math.radians(h.th(w)); x, y = cx + math.cos(m) * r + random.uniform(-2, 2), h.y + 1 + math.sin(m) * r * .6 + random.uniform(-1, 1)
                if not any(not g.hidden and abs(x - g.x) < g.w and -3 < y - g.y < 8 for g in c.foes): S.add(x, y, h.th(w) + 90 * sg, 1 if y < h.y + 6 else (1, .85, .68)[l - 1])
        if l > 1 and k % 3 == 0: x, y = h.P(th, R + LONG[l - 1] * .6); b = math.radians(h.th(th) + 60 * sg); Drop(c, x, y, 4, math.cos(b) * 2.2, math.sin(b) * 1.1, 1.3, 2)
        for g in c.foes:
            if not g.hidden and k - seen_.get(id(g), -99) >= per - 1 and math.hypot(g.x - h.x, (g.y - h.y) / Q) < R + LONG[l - 1] * .8 + g.w * .5 + 5: seen_[id(g)] = k; s = 1 if g.x > h.x else -1; g.hit(s * .5, 0, 0, 14, scrap=False); poison(h, g); c.jolt = 2
        yield
    del c.brief; h.dir = d0; h.act, h.i = 'swing', 2
def rest_after(h, n=4, a=140): return h.move('broad_sweep', 3, n, h.flat(a, (22, 26, 30)[h.l - 1] - 7, 1), 'out')      # the blade behind him, clear of who stands before him
def out_fall(h, S, G):                                  # each stalk away from him; who stands at the rim is struck by what lands on it, and goes down under it
    c = h.c
    for q in S.q: q[6] = (S.t + random.uniform(0, 2), math.degrees(math.atan2((q[1] - h.y) / Q, q[0] - h.x)))
    def land():
        c.jolt = 4 + h.l; [chaff(c, q[0], q[1], h.l, 3, 0, 1.2) for q in S.q[::4]]
        for g in G:
            if g.hidden or math.hypot(g.x - h.x, (g.y - h.y) / Q) > 85: continue
            cut(h, [g], 0); g.big and later(c, 1, lambda g=g: felled(h, g)); g.big or _tip(h, g, 1 if g.x > h.x else -1)
        if h.l > 1: [Drop(c, q[0], q[1], 2, random.uniform(-.8, .8), random.uniform(-.4, .4), random.uniform(1.4, 2.8), 2) for q in S.q[::3]]
        if h.l == 3: [blight(c, q[0], q[1], random.uniform(6, 9), 44) for q in S.q[::2]]
    later(c, 5, land)
def pick_light(level):
    if level < 3: return F.b_light(level)
    c = Field2(); h = Reaper(c, 104, 60, 3); a = Mob(c, 158, 60, 'crab'); b = Mob(c, 210, 60, 'skeleton'); come(a, h, 36, 1.4); c.cap = 3
    def go():
        keys.say('HE STEPS BACK, TEASELS LIE IN THE WAY'); yield from h.stand(10); behind(a, h, 35, 2); yield from rake(h, 1, rest=9); keys.say('IT WALKS IN, THE HEADS CLING TO IT'); c.cap = 5; yield from rake(h, -1, rest=9); keys.say('EACH STEP THEY SHED, THE GRASS DIES'); yield from h.stand(1); a.way = None; yield from rake(h, 1, True); keys.say('THE HOOK: HEAD AFTER HEAD BURSTS'); yield from h.stand(12); wilt(h, a); yield from h.stand(10)
        keys.stick(1); yield from h.go(95 - h.x, 0, True); keys.stick(-1); h.dir = 'right'; c.cap = 2; later(c, 28, lambda: setattr(c, 'cap', 4)); b.x, b.y = 176, h.y; behind(b, h, 35, 2.6); keys.say('LIGHT HELD: HE REAPS WALKING BACKWARD'); d = Mob(c, 200, h.y + 8, 'crab'); behind(d, h, 53, 2.9, 8)
        keys.press('light'); yield from rake_on(h, 3, 17, 5); keys.let('light'); keys.stick(); yield from h.stand(7); b.way = d.way = None; keys.say('LET GO: WHAT CLINGS TO THEM BURSTS'); hook_burst(h, [b, d]); yield from h.stand(14); wilt(h, b); yield from h.stand(3); wilt(h, d); strip(c).leave(); yield from h.stand(26)
    return film(c, go, 210)
def behind(g, h, d, speed, dy=0): g.speed = speed; g.way = lambda: (min(g.x, h.x + d), h.y + dy)      # it comes after him, and never gives way
RIM = (((40, -4, 'wolf'),), ((46, -6, 'wolf'), (28, 21, 'crab')), ((52, -7, 'wolf'), (30, 22, 'crab'), (-50, 9, 'imp')))
def pick_heavy(level):
    c = Field2(); x = 32 if level == 3 else 38; h = Reaper(c, x, 60, level); a = Mob(c, x + 50, 60, 'crab'); b = Mob(c, 119 if level == 3 else 121, 65 if level == 3 else 71, 'imp') if level > 1 else None; come(a, h, 26, .9)
    if level == 2: b.way = lambda: (h.x + 54, h.y + 11); b.speed = 1
    def go():
        keys.say('HEAVY, ONE PRESS: LOW, BACK, LONG'); yield from h.stand(12); a.way = None; S = Stand(c, level); G = yield from reap3(h, S); keys.say(('THEN IT ALL FALLS, AND HE WITH IT', 'IT FALLS, AND THE WET STALKS BURST', 'THE FALL RUNS ON AND TAKES THE NEXT')[level - 1]); level == 2 and setattr(b, 'way', None); yield from fall(h, S, G); yield from h.stand(10); wilt(h, a); yield from h.stand(4); b and wilt(h, b); yield from h.stand(5); S.leave(20); yield from h.stand(2)
        L = (36, 44, 52)[level - 1]; C = h.x - 3 + L; f = [Mob(c, -14 if x < 0 else 186, h.y + y, k, 'right' if x < 0 else 'left') for x, y, k in RIM[level - 1]]
        for g, (x, y, k) in zip(f, RIM[level - 1]): g.speed = 3; g.way = None if x < 0 else (C + x, h.y + y)
        keys.say('HEAVY HELD: HE TURNS AWAY UNDER IT'); yield from wind_up(h, 3, 9); keys.say(('TWO TURNS', 'THREE TURNS', 'FOUR TURNS')[level - 1] + ', THE ROUND STANDS ABOUT HIM'); f[2:] and setattr(f[2], 'way', lambda: (min(C - 50, h.x - 40), h.y + 9))
        S2 = Round(c, level); yield from spin(h, level + 1, L, S2); [setattr(g, 'way', None) for g in f]; yield from rest_after(h); keys.say('IT FALLS OUTWARD, ALL OF IT'); out_fall(h, S2, f); yield from rest_after(h, 17, 146); [wilt(h, g) for g in f]; yield from h.stand(8); S2.leave(16); yield from h.stand(26)
    return film(c, go, 210)
def pick_big(level):
    c = Field2(); h = Reaper(c, 109, 60, level); a = Mob(c, 173, 60, 'butcher'); come(a, h, 34, 1)
    def go():
        keys.say('A BIG ONE FOLLOWS HIM, AND PAYS'); yield from h.stand(9); behind(a, h, 33, 1.2); yield from draw_in(h, 1); yield from draw_in(h, -1); keys.say('THE HOOK CAN NOT PULL IT, IT CUTS'); yield from draw_in(h, 1, True); a.stunned = 0; yield from closes(a, h, 38, 14, 3.2); a.stunned = 0
        keys.say('HEAVY: LOW, BACK, AND LONG'); S = Stand(c, level); G = yield from reap3(h, S); keys.say('IT IS TOO BIG TO FALL. IT REELS'); yield from fall(h, S, G); yield from rest_after(h, 8, 132); S.leave(18); yield from rest_after(h, 2, 136)
        L = min(8, a.x - 46 - h.x + 3); keys.say('HELD: HE TURNS AWAY UNDER IT'); yield from wind_up(h, 3, 8); a.way = None; keys.say('THREE TURNS THROUGH ITS KNEES'); S2 = Round(c, level); yield from spin(h, 3, L, S2); yield from rest_after(h); keys.say('THE ROUND FALLS ON IT, IT GOES DOWN'); out_fall(h, S2, [a]); yield from rest_after(h, 23, 146); wilt(h, a, True); yield from h.stand(6); S2.leave(16); yield from h.stand(8)
    return film(c, go, 230)
def pick_fight(level):
    c = Field2(ground='wheat'); h = Reaper(c, 82, 62, level); a = Mob(c, 150, 62, 'skeleton'); b = Mob(c, 214, 70, 'wolf'); g = Mob(c, 270, 60, 'ogre'); a.way = lambda: (max(h.x + 32, 138), h.y); a.speed = 1.4; c.cap = 3
    def go():
        keys.say('BACKWARD THROUGH THE WHEAT'); yield from h.stand(4); keys.stick(1); yield from h.go(26, 0, True); keys.stick(); behind(a, h, 32, 1.9); yield from rake(h, 1, rest=5); yield from rake(h, -1, rest=4); a.way = None; keys.say('WHAT LAY THERE STANDS UP AGAIN'); S = Stand(c, level); b.speed = 1.7; b.way = lambda: (154, 73); G = yield from reap3(h, S); keys.say('AND ALL OF IT FALLS'); strip(c).leave(); yield from fall(h, S, G); b.way = None; yield from h.stand(1); wilt(h, a); yield from h.stand(6); wilt(h, b); S.leave(14); g.x = 194; g.stunned = 0; keys.say('A BIG ONE COMES'); yield from closes(g, h, 40, 18, 5)
        g.show = 'wind'; g.way = None; yield from h.stand(5); keys.say('A STEP BACK, ITS BLOW FALLS SHORT'); keys.stick(-1); yield from h.move('back', 0, 3, h.aloft(-128, 23, 1), 'out', go=-21); g.show = 'hit'; c.thud(g.x - 22, g.y + 3, 1); c.jolt = 4; yield from h.move('back', 0, 5, h.aloft(-124, 24, 1), 'out', go=-5)
        Strip(c); c.cap = 5; keys.press('light'); behind(g, h, 36, 3.4); g.show = None; keys.say('IT FOLLOWS, AND EVERY STEP COSTS IT'); yield from rake_on(h, 2, 15, 4); keys.let('light'); keys.stick(); L = 14; C = h.x + L; g.way = lambda: (min(g.x, C + 47), h.y)
        keys.say('FOUR TURNS'); keys.press('heavy', 3); yield from crouch(h, 3); S2 = Round(c, level); g.way = None; strip(c).leave(); yield from spin(h, 4, L, S2, 6); yield from rest_after(h, 3); keys.say('THE ROUND FALLS, THE HEADS BURST'); c.lane = 40; hook_burst(h, [g]); out_fall(h, S2, [g]); yield from rest_after(h, 16, 146); wilt(h, g, True); yield from h.stand(3); S2.leave(12); yield from h.stand(9)
    return film(c, go, 230)
def pick_updown(level):
    c = Field2(); h = Reaper(c, 88, 64, level, 'up'); a = Mob(c, 90, 42, 'crab'); b = Mob(c, 90, 122, 'crab')
    def one(g): S = Bank(h); G = yield from reap3(h, S); yield from fall(h, S, G); yield from h.move('broad_sweep', 3, 9, h.flat(128, 17, 1), 'out'); wilt(h, g); S.leave(18); yield from h.move('broad_sweep', 3, 7 * (h.dir == 'up'), h.flat(130, 17, 1), 'out')
    def go():
        keys.say('ONE PRESS, LOOKING UP'); keys.stick(0, -1); yield from h.stand(5, 'up'); keys.stick(); later(c, 44, lambda: (setattr(b, 'speed', 2.6), setattr(b, 'way', lambda: (h.x + 2, max(h.y + 20, 72))))); yield from one(a); keys.stick(0, 1); h.dir = 'down'; yield from h.go(0, 50 - h.y); keys.stick(); keys.say('THE SAME, LOOKING DOWN'); yield from h.stand(3, 'down'); b.way = None; yield from one(b); yield from h.stand(14, 'down')
    return film(c, go, 150)
SCENES = dict(pick_light=pick_light, pick_heavy=pick_heavy, pick_big=pick_big, pick_fight=pick_fight, pick_updown=pick_updown)
LEVELS = dict(pick_big=(2,), pick_fight=(3,), pick_updown=(2,))
