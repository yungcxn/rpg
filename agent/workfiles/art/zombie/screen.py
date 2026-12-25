# screen.py: the Old Screen, a set of the old world that runs on nothing. a box in space (solid.py) turned half toward them, what is on the glass is drawn as a picture, its light lies
# torn on the grass before it. a They Look, b Into the Picture, c On the Cable (scratch/zombie/screen/page.txt)
from scene import *
import solid
from clock import lunge, upto, both_, mark, cast, film
TONE = {1: 'Wbn', 2: 'Wyb', 3: 'eip'}                # its light: snow and ink, sky, rose out of the dark
REACH = {1: 52, 2: 66, 3: 76}
BOX = {1: [(13, 18, 10, 0, 0)], 2: [(23, 26, 12, 0, 0)], 3: [(18, 27, 13, 0, 0), (14, 20, 11, -9, -2), (10, 14, 9, 12, 2)]}      # length, width, depth, turned more by, to the side
GLASS = {1: [(.5, -1.8, 9, 11)], 2: [(4, 0, 12, 18)], 3: [(.5, -1, 12, 20), (.5, 0, 9, 14), (0, 0, 6, 9)]}        # middle up, across; how high, how wide
STAND = {1: 13, 2: 22, 3: 25}                        # how far before him it stands
CRABS = ('.W....', 'WW.oo.', '.boooo', '.k.k.k'), ('W.....', 'WW.oo.', '.boooo', 'k.k.k.')
def man(X, Y, k, t):                                 # him from behind, going away from us: X across, Y up from his feet, k his size
    x, y = X / k, Y / k; s = math.sin(t / 5); x -= .25 * s; g = lambda c: c
    if 7 < y < 12: return 'w' if abs(x) < 2.6 - max(0, y - 10) * .8 else None
    if 6 < y <= 7: return 'r' if abs(x) < 2 else None
    if 2.4 < y <= 6: return ('o' if 3.6 < y < 4.8 else 'k') if -1.4 < x < .2 else 'u' if abs(x) < 2.3 else 'w' if abs(x) < 3.1 else None
    if 0 <= y <= 2.4: return 'k' if .3 < x < 1.6 and y > max(0, s) * .8 or -1.6 < x < -.3 and y > max(0, -s) * .8 else None
def pic(L, X, Y, w, h, m, t, n, q):
    """the letter at a place of the glass, X across from its middle, Y up from its foot. m: man off white in, n how many are in there, q how bright 0..1"""
    T = TONE[L]; bright = q > 0
    if m == 'off': return 'k'
    if m == 'white': return 'W'
    if m == 'on': m = 'man'
    if m == 'shut': return 'W' if abs(Y - h / 2) < 1 and abs(X) < w * .5 * (1 - n / 8) else 'k'
    roll = (Y + t * .7) % (h + 9) < 1.4
    if m == 'in':
        for i in range(n):
            a = w - 5; x = (t * (.55 + .13 * i) + i * a * .8) % (2 * a) if a > 0 else 0; way = x < a; x = x if way else 2 * a - x; x0 = x - a / 2; y0 = 1 + i * (h - 4) * .42; r = CRABS[t // 4 % 2]; i_, j = math.floor(X - x0 + 3), math.floor(y0 + 3 - Y + .5)
            if 0 <= j < 4 and 0 <= i_ < 6: c = r[j][5 - i_ if way else i_]; 
            else: c = '.'
            if c != '.': return c
        return T[0] if roll else T[1] if (int(Y) + t // 3) % 4 else T[2]
    c = man(X, Y - 1, {1: .62, 2: .85, 3: 1.0}[L], t) if L < 3 else None
    if c: return c
    z = noise2(math.floor(X), math.floor(Y), t // 2)
    if L == 1 and not bright: return T[0] if z > .74 or roll else T[2] if z < .3 else T[1]
    if q > .01: return T[0] if z < .35 + q * .75 else T[1]
    return T[0] if roll or z > .93 else (T[1] if Y > h * .3 else T[2] if z > .4 else T[1])
@functools.lru_cache(maxsize=6000)
def tube(L, yaw, tilt, m, t, n, q, hit=False):
    """the set, its foot's middle at 0, 0, y down, turned yaw toward the right, tipped over by tilt in the view"""
    out = {}; foot = 0; tall = sum(b[0] for b in BOX[L]); A = lambda v: solid.spin(v, (0, 1, 0), tilt)
    for i, (l, w, d, more, side) in enumerate(BOX[L]):
        a, nn = solid.stand(yaw + more); a, nn = A(a), A(nn); gu, gv, gh, gw = GLASS[L][i]; base = foot
        def tex(face, u, v, tone, l_, w_):
            if face == 'front':
                U, V = u - gu, v - gv
                if abs(U) <= gh / 2 and abs(V) <= gw / 2 and not (abs(U) > gh / 2 - 1.2 and abs(V) > gw / 2 - 1.2):
                    if L == 3 and m in ('man', 'on'): 
                        z = man(V + side, base + u + l / 2 - 5, 3.0, t)
                        if z: return z
                    return pic(L, V, U + gh / 2, gw, gh, m, t + i * 7, n if L < 3 or i == 0 else 0, q)
                if abs(U) <= gh / 2 + 1 and abs(V) <= gw / 2 + 1: return 'k'
                if L == 1: return 'k' if v > 5.6 and int(u + 20) % 3 == 0 else 'r' if v > 5.4 and u > 3.5 else 'W' if u > l / 2 - 1.4 else 'y'
                if L == 2: return ('s' if abs(abs(v) - 8) < 1.3 and abs(u + 5.2) < 1.2 else ('r' if int(v + 30) % 3 else 'w') if u < -4 and abs(v) < 11 and u > -8.6 else 'k' if u < -9.5 and abs(v) < 9 else 'o' if u > l / 2 - 1.3 or v < -w / 2 + 1.3 else 'u')
                return 'b' if u > l / 2 - 1.2 else 'n'
            if face == 'back': return 'k'
            if face == 'end': return {1: 'Wyb', 2: 'sou', 3: 'bnn'}[L][min(2, tone)]
            if L == 2 and u < -9.5 and abs(v) < d / 2 - 2: return 'k'
            return 'k' if L == 1 and int(u + 20) % 3 == 0 and abs(v) < 3 else {1: 'ybn', 2: 'uww', 3: 'nnk'}[L][min(2, tone)]
        up = A((side, 0, base + l / 2)); ox, oy = solid.see(*up); b = solid.box((l, w, d), a, nn, tex); out.update(ink({(x + round(ox), y + round(oy)): c for (x, y), c in b.items()})); foot += l - 1
    top = A((-2, 0, foot + 1)); ox, oy = map(round, solid.see(*top))
    if L == 1: wire = [(0, 0), (-1, -1), (-2, -2), (-3, -3), (-3, -4), (-2, -5), (-3, -6), (-4, -7), (3, 0), (4, -1), (5, -2), (6, -3), (7, -3), (8, -2)]
    elif L == 3: wire = [(0, 0), (0, -1), (1, -2), (1, -3), (0, -4), (-1, -5), (-1, -6), (0, -7), (3, 0), (4, -1), (5, -1), (6, -2)]
    else: wire = []
    for (x, y), c in ink({(ox + x, oy + y): 'W' if y < -5 else 'y' if L == 1 else 'b' for x, y in wire}).items(): out.setdefault((x, y), c)
    return {p: 'W' if hit and c != 'k' else c for p, c in out.items()}
class Set(Act):
    def __init__(s, c, me):
        super().__init__(c, {}, me.x, me.y, 'right'); s.me, s.L = me, me.level; s.m = 'man'; s.n = 0; s.q = 0; s.o = [STAND[s.L], 2 if s.L == 1 else 0, 0]; s.on = 1.0; s.t0 = 0; s.path = []; s.smears = False; s.lastx = me.x; s.trod = 0; s.wide = 1.0; s.quiver = 0; c.acts.append(s); c.k = s; s.place()
    def place(s):
        me = s.me; side = me.side_ == 'right'; s.x = me.x + (me.f * (s.o[0] + 4 * me.live().lean) if side else -16 - 3 * s.L); s.y = me.y + 1; s.up = s.o[1]; s.yaw = 24 * me.f if side else -10
    def to(s, x, up, tilt, n, how='both'):
        a = s.o[:]
        def g():
            for i in range(n): k = EASE[how]((i + 1) / n); s.o = [lerp(p, q, k) for p, q in zip(a, (x, up, tilt))]; yield
        s.c.go(g())
    def tick(s):
        s.flash -= 1; s.place(); s.t0 += 1; T = TONE[s.L]; d = abs(s.x - s.lastx); s.lastx = s.x; s.path = (s.path + [(s.x, s.y, s.up + s.tall / 2, s.c.t)])[-6:]
        if s.L > 1 and s.up < 1 and d > .2:
            s.trod += d
            if s.trod > 3: s.trod = 0; mark(s.c, {(a, b): 'w' if b == 0 else 'g' for e in (-8, 7) for a in range(e, e + 3) for b in (0, 1)}, s.x, s.y + 2, 32)
        if s.t0 % (11, 8, 6)[s.L - 1] == 0 and s.m != 'off': s.c.rise_(T[0] + T[1] + T[1] + T[2], s.x + s.me.f * 5, s.y + 1, s.up + s.tall * .5, 1, 5, .3, 18, shape='dot' if s.L == 1 else 'chip' if s.L == 3 else 'flake')
    @property
    def tall(s): return sum(b[0] - 1 for b in BOX[s.L])
    @property
    def glass(s): return s.x + s.me.f * 6, s.y + 1, s.up + (6 if s.L == 1 else 14 if s.L == 2 else 10)
    def cell(s): return tube(s.L, s.yaw, round(s.o[2] / 4) * 4 * s.me.f, s.m, s.t0 % 240 // (2 if s.m == 'man' and s.L > 1 else 1), s.n, round(s.q, 1), s.flash > 0)
    def draw(s, sc):
        L = s.L; w = BOX[L][0][1] * .55; sc.flat(Cell({(x, y): 'g' for x in range(-20, 21) for y in range(-3, 5) if (x / (w + 2)) ** 2 + ((y - .5) / 3.4) ** 2 <= 1}), s.x, s.y)
        if s.m not in ('off', 'shut') and s.me.side_ == 'right' and abs(s.o[2]) < 20: s.light(sc)
        P = [p for p in s.path if s.c.t - p[3] <= 5]
        if s.smears and len(P) > 2:                      # the blow drags its picture along: torn lines of it
            way = curve([(x - s.x, y - u - s.y) for x, y, u, _ in P]); N = len(way); px = {}; T = TONE[L]; h = (5, 8, 10)[L - 1]
            for i, (x, y) in enumerate(way):
                k = i / N
                for b in range(-round(h * (.3 + .7 * k)), round(h * (.3 + .7 * k)) + 1):
                    X, Y = round(x), round(y + b)
                    if Y % 3 and soft(X * .5 + s.c.t, Y * 2, 4) < .25 + k: px[X, Y] = T[0] if k > .6 and Y % 3 == 1 else T[1] if k > .3 else T[2]
            sc.put(Cell(ink({p: v for p, v in px.items() if p[1] < 3}), True), s.x, s.y, shadow=False, z=.5)
        sc.put(Cell(s.cell(), True), s.x + (s.c.t % 2 if s.quiver else 0), s.y, lift=s.up, shadow=False, z=.9)
        if s.me.side_ == 'right' and s.me.p.near and L == 1:
            X, Y, Z = s.me.world(s.me.hand()); sc.put(Cell(ink({(0, 0): 'e', (s.me.f, 0): 'p', (0, 1): 'e', (s.me.f, 1): 'p'}), True), X, Y, lift=Z, shadow=False, z=1.3)
    def light(s, sc):                                # a wedge of short lines, new ones every few frames, thin at its end
        L, f = s.L, s.me.f; T = TONE[L]; R = REACH[L] * s.wide; px = {}; sd = s.c.t // 3; w0 = BOX[L][0][1] * .3
        for b in range(-15, 17):
            for a in range(8, round(R)):
                h = w0 + a * .2
                if abs(b - a * .05) > h * .8: continue
                v = noise2((a + sd * 3) // 5, b, sd % 7); lim = (.27 + .2 * s.q) * (1.1 - a / R) + (.1 if (b + sd) % 5 == 0 else 0)
                if v < lim * s.on: px[a * f, b] = T[0] if v < lim * .3 else T[1]
        sc.flat(Cell(px, True), s.x, s.y + 2)
def boom(c, x, y, size=1.0, up=9):
    L = c.L; T = TONE[L]; c.thud(x, y, .5 * size); c.burst(T[0] + T[0] + T[1] + T[2], x, y + 1, up, round((6, 9, 12)[L - 1] * size), 2.6 * size ** .5, 0, 360, lift=1.3, life=15, shape='chip', streak=0 if L == 1 else 5)
    c.burst('steel', x, y, up, round(3 * size), 2, lift=2, shape='shard', rest=16, streak=0, life=18); L > 1 and c.puff(x, y + 1, up, 5 * size, T + T[2], 12)
def finish(q, way=0):
    if q.hidden: return
    q.wreck(1.7, 10, way * .8); boom(q.c, q.x, q.y, 1, q.high)
HANDS = {1: dict(near=(6, -6), far=(9, -4)), 2: dict(near=(10, -10), far=(11, -8)), 3: dict(near=(10, -11), far=(10, -7))}
REST = {L: P(sink=1, lean=(.05, .16, .22)[L - 1], feet=((-2 - L // 2, 0), (3, 0)), **HANDS[L]) for L in HANDS}
def make(c, x, L, y=62): me = Zombie(c, x, y, L, rest=REST[L]); c.L = L; Set(c, me); return me
def walk(me, dx, dy=0, run=False, speed=1.0, turn=True):
    d = dict(HANDS[me.level], lean=.45 if run else .28 if me.level > 1 else .14)
    if abs(dy) > abs(dx): d['near'] = (-7, -6); d.pop('far'); d['lean'] = 0
    if not turn: d['lean'] = -.18
    yield from me.go(dx, dy, run=run, speed=speed, hold=d, turn=turn)
def bash(me, hit=None, second=False):                # 1 swings it in both hands, 2 heaves it over at the cable, 3 tips the whole pile on them
    c, L, k = me.c, me.level, me.c.k; S = STAND[L]; F = ((-5, 0), (5, 0)); wind_ = {1: (-1, 17, -40), 2: (-2, 22, -50), 3: (S - 4, 0, -14)}[L]; down = {1: (21, 3, 32), 2: (33, 1, 44), 3: (S + 7, 1, 50)}[L]
    if second and L < 3: wind_ = (2, 3, 24) if L == 1 else (10, 3, 24); down = {1: (22, 11, -20), 2: (34, 9, -24)}[L]
    H = {1: dict(near=(-2, -15), far=(4, -15)), 2: dict(near=(-3, -14), far=(2, -15)), 3: HANDS[3]}[L] if not second or L == 3 else dict(near=(0, -3), far=(4, -3))
    k.to(*wind_, 8, 'both'); yield from me.play(Key(P(sink=2, lean=-.22, head=(-1, 0), tilt=-8, feet=((-4, 0), (3, 0)), **H), 9, -2, 'both'))
    k.smears = True; k.to(*down, 3, 'line'); to = P(sink=3, lean=.5, head=(1, 1), tilt=10, near=(11, -6), far=(11, -8), feet=F); yield from me.play(Key(to, 3, 4, 'line'))
    r = {1: 35, 2: 48, 3: 60}[L]; got = [q for q in ahead(c, r, 13) if not getattr(q, 'mine', False)]
    for q in got: hit(q) if hit else q.hit(1.5 * me.f, up=1.4)
    k.flash = 2 if got else 0; c.thud(me.x + me.f * (down[0] + 6), me.y + 2, (.5, .8, 1.1)[L - 1]); boom(c, me.x + me.f * (down[0] + 9), me.y + 1, .8, 6) if got else None
    yield from me.play(Key(to, 4)); k.smears = False; k.to(S, 2 if L == 1 else 0, 0, 7, 'both'); yield from me.settle(7)
def lean_on(me, stages, n=8, each=None):             # heavy held: both hands on it, his forehead at the case
    k = me.c.k; yield from me.play(Key(P(sink=3, lean=.35, head=(2, 1), tilt=16, feet=((-5, 0), (4, 0)), **HANDS[me.level]), 7))
    for i in range(stages): keys.stage(i + 1); k.quiver = 1; each and each(i); yield from me.play(Key(P(sink=3, lean=.4 + .06 * i, head=(2 + i % 2, 1), tilt=18, feet=((-6 - i, 0), (4, 0)), **HANDS[me.level]), n))
    k.quiver = 0
def knock(me): yield from me.play(Key(P(sink=1, lean=-.15, tilt=-10, near=(-1, -13), far=HANDS[me.level]['far'], feet=((-3, 0), (3, 0))), 6), Key(P(sink=2, lean=.35, head=(1, 0), tilt=12, near=(11, -11), far=HANDS[me.level]['far'], feet=((-4, 0), (4, 0))), 2, 0, 'line'))
def arms(L):
    c = Stage(); me = make(c, 58, L); k = c.k
    def go():
        yield from me.stand(24); k.m = 'in'; k.n = L; yield from me.stand(16); k.m = 'man'; yield from walk(me, 18); yield from walk(me, 0, 6); yield from me.stand(4); yield from walk(me, -30, 0, True); yield from me.stand(4); yield from walk(me, 0, -6); me.dir = 'right'; yield from walk(me, 12); yield from me.stand(8)
    return film(c, go(), 150)
def home(me, x0, tail=10): 
    if abs(me.x - x0) > 2: yield from walk(me, x0 - me.x, turn=me.x < x0)
    me.x = x0; me.dir = 'right'; yield from me.settle(5); yield from me.stand(tail)
# a: who comes into its light stops and stares; the longer, the deeper: its colours go out of it, its head hangs
def tints(L, d): T = TONE[L]; return ({'r': T[1]}, {'r': T[0], 's': T[0], 'o': 'u'}, {'r': T[0], 's': T[0], 'o': T[2] if L != 1 else 'n', 'u': 'k', 'W': T[1], 'y': 'b'})[min(3, d) - 1]
def stare(c, deep, rate=.022):
    c.tr = {}; k = c.k; c.pull = False
    def d(sc, t):
        for q in c.foes:
            if q.hidden or q.grip: continue
            dx = (q.x - k.x) * c.me.f; lit = k.on and k.m not in ('off', 'shut') and 4 < dx < REACH[c.L] * k.wide and abs(q.y - k.y) < 17
            if lit and q not in c.tr: c.tr[q] = .01
            if q not in c.tr: continue
            if lit: c.tr[q] = min(deep, c.tr[q] + rate * (.3 if q.big else 1))
            v = c.tr[q]
            if v <= 0: continue
            q.held_ = True; n = 1 + int(v) if v < deep else deep; q.dir = 'left' if q.x > k.x else 'right'; flick = (t // 3 + int(q.x)) % 5 != 0; q.tint = tints(c.L, max(1, int(v + .4))) if flick else None; u = v / 3
            if q.stunned <= 0: q.lean = (.3 * u + .03 * math.sin(t * .15 + q.x)) * (-1 if q.x > k.x else 1); q.sq = 1 - .2 * u
            if c.pull and lit and dx > (30 if not q.big else 40) and q.stunned <= 0 and v > .6: q.x -= .8 * c.me.f; q.y += (k.y - q.y) * .03; q.steps += 1
            near_ = (30, 40, 42)[c.L - 1] + 6 * q.big
            if lit and not c.pull and dx > near_ - STAND[c.L] + 12 and q.stunned <= 0: q.x -= .8 * c.me.f; q.steps += t % 2
            if n and t % 14 == int(q.x) % 14: c.rise_(TONE[c.L][0] + TONE[c.L][1] + TONE[c.L][1], q.x - 7 * c.me.f, q.y + 1, q.high + 3, 1, 1, .3, 14)
    c.each.append(d)
def deeper(me): 
    def h(q): q.stunned = 0; me.c.tr[q] = me.c.tr.get(q, 0) + (.5 if q.big else .9); q.flash = 2; q.vx = .8 * me.f; q.c.burst('spark', q.x, q.y + 1, q.high, 5, 2, 0, 120)
    return h
def dark(me, kill=.6):                               # heavy: off; the light falls together to a line, and in that dark they fall
    c, k = me.c, me.c.k; T = TONE[c.L]
    for i in range(4): k.m = 'shut'; k.n = i * 2; yield
    k.m = 'off'; got = [(q, v) for q, v in c.tr.items() if not q.hidden]; mark(c, {(a * me.f, b): 'n' if (a + b * 3) % 7 else 'g' for a in range(6, round(REACH[c.L] * k.wide)) for b in range(-14, 16) if abs(b) < 4 + a * .16 and soft(a * .3, b, 8) > .42 + a / 260}, k.x, k.y + 2, 24); yield; yield
    for q, v in sorted(got, key=lambda g: g[0].x):
        d = 1 if q.x < k.x else -1; q.held_ = True; q.grip = True; c.go(drop(q, d, v >= kill * (1 + .3 * (c.L > 1)) and not (q.big and v < 2.9), q.big and v < 2.9)); c.tr.pop(q); yield; yield
def drop(q, d, dies, big):
    c = q.c; q.tint = tints(c.L, 3); q.sq = 1
    for i in range(7): q.turn = d * (40 if big else 84) * EASE['into']((i + 1) / 7); q.lean = 0; yield
    c.thud(q.x, q.y, .9 if q.big else .6); yield from wait(5)
    if dies: finish(q, .2 * -d); return
    for i in range(12): q.turn *= .8; yield
    q.turn = 0; q.tint = None; q.grip = None; q.held_ = False; q.stunned = 10
def white(me, big=1.0):                              # heavy held: white; what they were stays on the grass
    c, k = me.c, me.c.k; k.m = 'white'; k.q = 1; k.wide = 1.25; T = TONE[c.L]
    if c.L == 3: c.flash = 2
    c.jolt = 4 + c.L; f = me.f
    def beam(sc, t, t0=c.t, s0=random.randrange(99)):
        n = t - t0
        if n > 7: return
        R = REACH[c.L] * 1.3; px = {}
        for a in range(8, round(R)):
            for b in range(-22, 24):
                w = 5 + a * .26
                if abs(b) < w * (1 - n * .06) and soft(a * .4 + s0, b * 1.4 + n * 3, 2) > .1 + n * .1 + a / R * .26: px[a * f, b] = 'W' if n < 3 or soft(a, b, 5) > .6 else T[1] if n < 6 else T[2]
        sc.flat(Cell(px, True), k.x, k.y + 2)
    c.each.append(beam); yield; yield
    for q in [q for q in c.foes if not q.hidden and 4 < (q.x - k.x) * f < REACH[c.L] * 1.35 and abs(q.y - k.y) < 20]:
        body = q.cell().px; px = {}
        for (x, y), v in body.items(): px[x + f * round(-y * 1.5) + 4 * f, round(y * -.12) + 1] = 'k' if v == 'k' and (x + y) % 3 else 'n'
        mark(c, px, q.x, q.y, 74); q.grip = True; q.tint = {v: 'W' for v in 'orsuybnweip'}; c.tr.pop(q, 0) if hasattr(c, 'tr') else None; c.go(ash(q, f))
    yield from wait(7); k.q = .5; k.wide = 1.0; yield from wait(6); k.m = 'man'; k.q = 0
def ash(q, f):                                       # thin as paper in the light, then flakes that go the way it shone
    c = q.c; yield from wait(5); T = TONE[c.L]; P = list(q.cell().px); q.hidden = True
    for i, (x, y) in enumerate(P):
        if i % 4 == 0: c.bit(q.x + x, q.y, max(0, -y), f * random.uniform(.8, 2.6), random.uniform(-.2, .2), random.uniform(0, .7), .05, random.randrange(16, 34), 'WW' + T[0] + T[1] + 'n', shape='flake', drag=.95, sway=.3)
def a(L): return (a1, a2, a3)[L - 1](L)
def a1(L):
    c = Stage(); me = make(c, 62, L); k = c.k; stare(c, 2, .024); A, B, D = cast(c, (134, 60, 1, .7), (180, 64, 1, .9), (190, 57, 1, .95)); A.way = lambda: (me.x + 38, 60)
    def go():
        keys.say('who comes into its light stops and stares'); yield from me.stand(36); keys.tap('light'); keys.say('light: a blow. it does not even wake'); yield from bash(me, deeper(me)); yield from me.stand(2)
        B.way = lambda: (me.x + 38, 64); keys.press('light'); keys.say('light held: he goes, and it comes after him'); c.pull = True; yield from walk(me, -30, turn=False, speed=1.0); c.pull = False; keys.let('light'); yield from me.settle(5); yield from me.stand(6)
        keys.tap('heavy'); keys.say('heavy: off. in the dark they fall'); yield from knock(me); yield from dark(me); yield from me.settle(6); yield from me.stand(8); k.m = 'man'; yield from me.stand(16)
        keys.press('heavy', 1); keys.say('heavy held: white. their shadows stay'); yield from lean_on(me, 1, 9); keys.let('heavy'); yield from white(me); yield from me.settle(6); yield from home(me, 62, 10)
    return film(c, go())
def a2(L):
    c = Stage(); me = make(c, 44, L); k = c.k; stare(c, 3, .03); big, A, B = cast(c, (138, 64, 1, .8, 1), (150, 56, 1, .9), (160, 72, 1, 1.1)); big.way = lambda: (me.x + 46, 64); A.way = lambda: (me.x + 50, 57); B.way = lambda: (me.x + 50, 72)
    def go():
        keys.say('the big one looks too. it only takes longer'); yield from me.stand(38); keys.tap('light'); keys.say('light: each blow sends it deeper'); yield from bash(me, deeper(me)); keys.press('light'); keys.say('light held: they come after the picture'); c.pull = True; yield from walk(me, -18, turn=False, speed=.8); c.pull = False; keys.let('light'); yield from me.settle(4)
        keys.tap('light'); yield from bash(me, deeper(me), True); keys.tap('heavy'); keys.say('heavy: off. only who is deep enough falls'); yield from knock(me); yield from dark(me); yield from me.settle(6); yield from me.stand(10); k.m = 'man'
        E = cast(c, (178, 60, 1, 2.0))[0]; E.way = lambda: (me.x + 38, 60); c.tr.pop(E, 0); yield from me.stand(12); keys.press('heavy', 2); keys.say('heavy held: white'); yield from lean_on(me, 2, 7); keys.let('heavy'); yield from white(me); yield from me.settle(6); yield from home(me, 44, 8)
    return film(c, go())
def a3(L):
    c = Stage(); me = make(c, 58, L); k = c.k; stare(c, 3, .04); A, B, D, big, E = cast(c, (118, 58, 1, .7), (160, 70, 1, .9), (-8, 63, 1, .9), (204, 62, 1, 1.0, 1), (226, 54, 1, 1.1)); A.way = lambda: (me.x + 50, 58); B.way = lambda: (me.x + 50, 70); D.way = lambda: (me.x - 17, 63)
    def go():
        keys.say('one picture over all three. it is him'); yield from me.stand(18); keys.tap('light'); keys.say('light: the whole pile comes down on them'); yield from bash(me, deeper(me)); c.go(lunge(D, me)); big.way = lambda: (me.x + 40, 62); E.way = lambda: (me.x + 60, 54); keys.press('light'); keys.say('light held: he drags it back, they follow'); c.pull = True; yield from walk(me, -14, turn=False); c.pull = False; keys.let('light'); me.dir = 'left'; keys.stick(-1); yield from me.stand(3); keys.stick(); D.way = None; D.x = min(D.x, me.x - 46)
        keys.say('turned: the one behind him looks as well'); yield from me.stand(20); keys.tap('heavy'); keys.say('heavy: off'); yield from knock(me); yield from dark(me, .4); yield from me.settle(4); me.dir = 'right'; yield from me.stand(4); k.m = 'man'; yield from me.stand(16)
        keys.press('heavy', 3); keys.say('heavy held: white. nothing but their shadows'); yield from lean_on(me, 3, 8); keys.let('heavy'); yield from white(me); yield from me.settle(6); yield from home(me, 58, 30)
    return film(c, go())
# b: the glass takes them in; they run about in there, and he has them
def flat_(q, L): T = TONE[L]; return {'o': T[1], 'r': T[0], 's': T[0], 'u': T[2], 'W': 'W', 'y': T[1], 'b': T[2], 'n': T[2], 'w': T[2]}
def swallow(me, q):                                  # pulled thin toward the glass, line by line
    c, k = me.c, me.c.k; q.grip = True; q.tint = flat_(q, c.L); P = dict(q.cell().px); x0, y0 = q.x, q.y; q.hidden = True; st = [0]
    def d(sc, t):
        n = st[0]
        if n > 8: return
        gx, gy, gu = k.glass; px = {}
        for (x, y), v in P.items():
            z = max(0, min(1, n / 6 + (y % 4) * .08 - .1)); X = lerp(x0 + x, gx, z ** 1.5); Y = lerp(y0 + y, gy - gu + y * .25, z); px[round(X - x0), round(Y - y0)] = v
        sc.put(Cell(px, True), x0, y0, shadow=False, z=3)
    c.each.append(d)
    for i in range(9): st[0] = i; yield
    k.n += 1; k.m = 'in'; k.flash = 2; c.burst(TONE[c.L][0] + TONE[c.L][1], *k.glass, 7, 1.6, life=10)
class Flat:                                          # one thrown out: a pale picture, thin as paper, torn into lines, that runs straight ahead till it meets one
    def __init__(s, me, dy=0, far=130): s.c, s.me, s.x, s.f, s.far = me.c, me, me.c.k.x + 6 * me.f, me.f, far; s.y0 = me.c.k.y + 1; s.y = s.y0; s.dy = dy; s.go0 = s.x; s.alive = True; s.t = 0; s.c.each.append(s.draw)
    def draw(s, sc, t):
        if not s.alive: return
        s.t += 1; s.x += 3.4 * s.f; s.y += s.dy; T = TONE[s.c.L]; base = CRAB('walk')[s.t // 2 % 4]; base = base.flip() if s.f < 0 else base; tab = flat_(None, s.c.L); px = {}
        for (x, y), v in base.px.items():
            if (y + s.t) % 5 == 0: px[-x - 3 * s.f, y] = T[2]; continue
            px[-x, y] = 'k' if v == 'k' and y % 5 else tab.get(v, T[1])
        up = max(0, 6 - s.t); sc.put(Cell(px, True), s.x, s.y, lift=up, z=1)
        for r in range(2): sc.put(Cell({(-(14 + 4 * r + i) * s.f, -3 - 4 * r): T[1 + r] for i in range(9 - 2 * r)}, True), s.x, s.y, shadow=False)
        hit = [q for q in s.c.foes if not q.hidden and abs(q.x - s.x) < 14 and abs(q.y - s.y) < 11 and not getattr(q, 'mine', False)]
        if hit or abs(s.x - s.go0) > s.far:
            s.alive = False; boom(s.c, s.x + 5 * s.f, s.y, 1.4, 8); s.c.jolt = 3
            for q in hit: q.hp -= 1; q.hit(2.2 * s.f, up=1.5); finish(q, s.f) if q.hp <= 0 else None
def grope(me, n, hit=None):                          # light held: claws come out of the glass, as many as are in there
    c, k = me.c, me.c.k; T = TONE[c.L]; f = me.f; st = [0, True]; far = {1: 24, 2: 30, 3: 36}[c.L]
    def d(sc, t):
        if not st[1]: return
        gx, gy, gu = k.glass
        for i in range(max(1, k.n)):
            e = st[0] * (.62 + .38 * abs(math.sin(t * .22 + i * 1.9))) * far; dy = (0, -5, 5)[i % 3]; A = (0, 0); B = (e * .55, -5 + dy * .7); E_ = (e, -1 + dy); px = {}; line(px, A, B, 2.6, T[:2]); line(px, B, E_, 2.2, T[1:]); open_ = 26 if t // 4 % 2 else 8
            for s_ in (-1, 1):
                a = math.radians(open_ * s_ - 4); m = (E_[0] + 4 * math.cos(a), E_[1] + 5 * math.sin(a) + s_ * 1.5); line(px, E_, m, 2.4, 'W' + T[0]); line(px, m, (m[0] + 4, m[1] - s_ * 1.6), 1.4, 'W')
            sc.put(Cell(ink({(x * f, y): v for (x, y), v in px.items() if (y + t // 2) % 9}), True), gx, gy, lift=gu, shadow=False, z=2)
    c.each.append(d); yield from me.play(Key(P(sink=3, lean=.34, head=(1, 0), tilt=12, feet=((-5, 0), (4, 0)), **HANDS[c.L]), 5))
    for i in range(n):
        st[0] = EASE['out'](min(1, (i + 1) / 6)) * min(1, (n - i) / 5); k.quiver = 1
        if i % 9 == 6:
            for q in [q for q in c.foes if not q.hidden and not q.grip and 0 < (q.x - k.x) * f < far + 12 and abs(q.y - k.y) < 13]: q.hp -= .5; q.hit(.5 * f, up=.4, size=.7); finish(q, f) if q.hp <= 0 else None
        yield
    st[1] = False; k.quiver = 0; yield from me.settle(5)
def out_(me, *at):                                   # heavy held: they climb out and fight for him as long as they flicker
    c, k = me.c, me.c.k; T = TONE[c.L]
    for i in range(k.n):
        q = Foe(c, k.x + 8 * me.f, k.y + (0, -7, 8)[i % 3], dir=me.dir); q.mine = True; risen(q, lambda: [z for z in c.foes if not z.hidden and not getattr(z, 'mine', False)], 17, 16); q.tint = flat_(q, c.L); q.speed = 1.9; q.life = 78; q.vx = 3.4 * me.f; q.sq = .5; q.lift = 6; q.vu = 1.6; boom(c, q.x, q.y, .6, 8); c.go(alive(q)); yield from wait(4)
    k.n = 0; k.m = 'man'
def alive(q):
    c = q.c; T0 = q.tint; n = 0
    while not q.hidden and q.life > 2:
        n += 1; q.life = min(q.life, 12) if n > 20 and not [z for z in c.foes if not z.hidden and 0 < z.x < 176] else q.life; q.sq = min(1, q.sq + .12); q.tint = T0 if (n // 2) % 5 or q.life > 40 else {v: TONE[c.L][0] for v in 'orsuybnw'}
        for z in c.foes:
            if z.hits > getattr(z, 'seen', 0) and abs(z.x - q.x) < 20 and not z.hidden: z.seen = z.hits; z.hp -= .6; boom(c, (z.x + q.x) / 2, z.y, .5, 8); finish(z, 1 if z.x > q.x else -1) if z.hp <= 0 else None
        yield
    if q.life > 0 and not q.hidden: boom(c, q.x, q.y, 1, 8); q.hidden = True; q.life = 0
def take(me):
    def h(q):
        if q.big: q.hit(1); q.hp -= .3; return
        if me.c.k.n < me.level: me.c.go(swallow(me, q))
        else: q.hit(2 * me.f, up=1.5)
    return h
def b(L): return (b1, b2, b3)[L - 1](L)
def b1(L):
    c = Stage(); me = make(c, 34, L); k = c.k; A, B, D, G, E = cast(c, (84, 62, 1, .8), (132, 63, 1, 1.0), (196, 62, 1, 1.0), (226, 63, 1, 1.05), (262, 62, 1.1, 1.0)); A.way = lambda: (me.x + 27, 62); B.way = lambda: (me.x + 42, 63); D.way = (114, 62); G.way = (140, 63); E.way = (190, 62)
    def go():
        keys.say('light: the glass hits it, and it is in there'); yield from me.stand(12); keys.tap('light'); yield from bash(me, take(me)); yield from me.stand(4)
        keys.press('light'); keys.say('light held: its claw comes out of the glass'); yield from grope(me, 26); keys.let('light'); keys.tap('heavy'); keys.say('heavy: throws it out, flat, straight ahead'); yield from knock(me); k.n = 0; k.m = 'man'; Flat(me); yield from me.settle(6); yield from me.stand(4); G.speed = 2.4; G.way = lambda: (me.x + 27, 62); yield from me.stand(2)
        keys.say('the next one goes in'); yield from upto(lambda: G.x < 67, 50); keys.tap('light'); yield from bash(me, take(me)); E.way = lambda: (me.x + 60, 62); E.x = min(E.x, 170); keys.press('heavy', 1); keys.say('heavy held: it climbs out, and it is his'); yield from lean_on(me, 1, 7); keys.let('heavy'); yield from out_(me); yield from me.settle(6); yield from upto(lambda: E.hidden, 60); yield from me.stand(18)
    return film(c, go())
def b2(L):
    c = Stage(); me = make(c, 28, L); k = c.k; A, B, big = cast(c, (76, 60, 1, .8), (104, 64, 1, 1.0), (144, 64, 1.9, .9, 1)); A.way = lambda: (me.x + 38, 60); st = dict(on=False)
    def stuck():
        big.grip = True; k.m = 'in'
        while st['on']: big.x += (k.x + 27 - big.x) * .3; big.y += (k.y + 1 - big.y) * .3; big.lean = -.2 + .1 * math.sin(c.t * .5); me.x += .25 * math.sin(c.t * .5); k.quiver = 1; yield
        k.quiver = 0; big.lean = 0; big.grip = None
    def go():
        keys.say('light: two small ones go in'); B.way = lambda: (me.x + 46, 63); yield from me.stand(12); big.way = lambda: (me.x + 48, 64); keys.tap('light'); yield from bash(me, take(me)); yield from upto(lambda: B.x < 79, 12); keys.tap('light'); yield from bash(me, take(me), True); yield from upto(lambda: big.x < 80, 30)
        keys.tap('light'); keys.say('the big one: only its arm goes in, and is stuck'); yield from bash(me, lambda q: (st.update(on=True), c.go(stuck()), setattr(q, 'flash', 2))); yield from me.stand(6); keys.press('light'); keys.say('light held: the two in there get hold of it'); yield from grope(me, 18); keys.let('light')
        st['on'] = False; keys.press('heavy', 2); keys.say('heavy held: both climb out, against it'); big.way = None; big.vx = 7; yield from lean_on(me, 2, 5); keys.let('heavy'); yield from out_(me); yield from me.settle(6); yield from upto(lambda: big.hidden, 50); yield from me.stand(19)
    return film(c, go())
def b3(L):
    c = Stage(); me = make(c, 60, L); k = c.k; A, B, D, big, E, G = cast(c, (116, 60, 1, .8), (138, 68, 1, .9), (-14, 63, 1, .8), (206, 62, 2, 1.0, 1), (172, 64, 1, 1.0), (-60, 60, 1, 1.2)); A.way = lambda: (me.x + 44, 60); B.way = lambda: (me.x + 46, 69); D.way = lambda: (me.x - 17, 63)
    def go():
        keys.say('light: both go in at once'); yield from me.stand(12); keys.tap('light'); yield from bash(me, take(me)); E.way = lambda: (me.x + 46, 63); c.go(lunge(D, me)); yield from me.stand(8); D.way = None; me.dir = 'left'; keys.stick(-1); yield from me.stand(2); D.x = min(D.x, me.x - 44); keys.stick(); keys.tap('heavy'); keys.say('heavy: one out, at who came from behind'); yield from knock(me); k.n -= 1; Flat(me); yield from me.settle(5); me.dir = 'right'
        yield from upto(lambda: E.x < me.x + 52, 30); big.way = lambda: (me.x + 62, 62); keys.tap('light'); keys.say('light: and another one in'); yield from bash(me, take(me)); k.n = max(k.n, 2); keys.press('light'); keys.say('light held: they press against the glass'); yield from grope(me, 20); keys.let('light'); H = cast(c, (178, 70, 1, 1.6))[0]; H.way = lambda: (me.x + 66, 74); k.n = 3
        keys.press('heavy', 3); keys.say('heavy held: all of them, out of all three'); yield from lean_on(me, 3, 6); keys.let('heavy'); c.jolt = 6; yield from out_(me); yield from me.settle(6); yield from upto(lambda: big.hidden, 60); yield from me.stand(27)
    return film(c, go())
# c: its plug goes into a foe and it runs on that
DRY = {'o': 'u', 'r': 'k', 's': 'u', 'W': 'y', 'y': 'b', 'b': 'n', 'u': 'w', 'n': 'k'}
class Cable:
    def __init__(s, me):
        s.c, s.me, s.L = me.c, me, me.level; s.q = None; s.at = None; s.pulse = 0; A = s.a(); s.n = {1: 16, 2: 20, 3: 26}[s.L]; s.ch = C.Chain([(A[0] - me.f * i * .5, A[1] + 1 + 2 * math.sin(i * .9), max(0, A[2] - i)) for i in range(s.n)], 3); s.c.each.append(s.draw)
    def a(s): k = s.c.k; return k.x - s.me.f * 5, k.y + 1.5, k.up + 3
    def draw(s, sc, t):
        q = s.q; B = s.at or (q and (q.x - 8 * q.f * 0 - s.me.f * 7, q.y + .8, q.high * .8 + q.lift)); ch = s.ch; P = ch.p
        for _ in range(2):
            ch.tick(s.a())
            if B:
                P[-1][:] = B
                for i in range(len(P) - 2, 0, -1):
                    d = math.dist(P[i], P[i + 1]) or 1; m = max(2.9, math.dist(P[0], B) / (len(P) - 1))
                    if d > m: P[i][:] = [P[i + 1][j] + (P[i][j] - P[i + 1][j]) * m / d for j in range(3)]
        T = TONE[s.L]; way = curve([(x, y - z) for x, y, z in P], 5); x0, y0 = round(P[0][0]), round(P[0][1]); px = {}
        for i, (x, y) in enumerate(way):
            lit = s.pulse and ((i / 5 - t * 1.4 * s.pulse) % 9) < 2.4; px[round(x) - x0, round(y) - y0] = 'W' if lit else {1: 'b', 2: 'w', 3: 'p'}[s.L]
            if lit: px[round(x) - x0, round(y) - y0 - 1] = T[0]
        sc.flat(Cell({(round(x) - x0, round(y) + 1 - y0): 'g' for x, y, z in P if z < 2}), x0, y0); x, y, z = P[-1]; a, b = way[-1][0] - way[-4][0], way[-1][1] - way[-4][1]; d = math.hypot(a, b) or 1; e, f = way[-1][0] - x0, way[-1][1] - y0
        plug = {}; line(plug, (e - a / d * 2, f - b / d * 2), (e + a / d, f + b / d), 3.4, 'Wyb'); [line(plug, (e + a / d * 2 - b / d * o, f + b / d * 2 + a / d * o), (e + a / d * 4 - b / d * o, f + b / d * 4 + a / d * o), 1, 's') for o in (-1.2, 1.2)] if not q else 0; sc.put(Cell({**ink(px), **ink(plug)}, True), x0, y0, shadow=False, z=2 if q or s.at else .3)
def plug(me, reach=None):                            # light: he throws it; who it meets has it in the body
    c, w, f = me.c, me.c.w, me.f; w.q = None; yield from me.play(Key(P(sink=2, lean=-.24, head=(-1, 0), tilt=-8, near=(-8, -12), far=(5, -9), feet=((-4, 0), (3, 0))), 8, 0, 'both')); R = reach or {1: 58, 2: 72, 3: 88}[c.L]
    got = sorted([q for q in c.foes if not q.hidden and 0 < (q.x - me.x) * f < R and abs(q.y - me.y) < 12], key=lambda q: abs(q.x - me.x)); q = got[0] if got else None; end = (q.x - f * 7, q.y + .8, q.high * .8) if q else (me.x + f * R, me.y + 3, 0); A = (me.x + 9 * f, me.y + 1, 12); c.go(fly(w, A, end, q))
    to = P(sink=2, lean=.42, head=(1, 0), tilt=8, near=(11, -9), far=(4, -5), feet=((-5, 0), (4, 0))); yield from me.play(Key(to, 3, 2, 'line'), Key(to, 5)); yield from me.settle(6); return q
def fly(w, A, B, q):
    for i in range(5): t = (i + 1) / 5; w.at = (lerp(A[0], B[0], t), lerp(A[1], B[1], t), lerp(A[2], B[2], t) + 5 * math.sin(t * math.pi)); yield
    w.at = None; w.q = q
    if q: q.hit(1.2 * w.me.f, up=0, stun=12); q.charge = 1.0; q.speed *= .5; w.c.k.m = 'on'; boom(w.c, B[0], B[1], .5, B[2])
def draw_(me, n, gain):                              # light held: the picture gets bright and wide, the foe dim
    c, k, w = me.c, me.c.k, me.c.w; q = w.q; w.pulse = -1; q0 = k.q; yield from me.play(Key(P(sink=2, lean=.1, head=(0, 1), tilt=10, near=(5, -8), far=(10, -8), feet=((-4, 0), (4, 0))), 5))
    for i in range(n):
        k.q = q0 + (gain - q0) * (i + 1) / n; k.wide = 1 + .4 * k.q; me.calm = False; g = math.sin(i * .5); me.p = P(sink=2 + .5 * g, lean=.05 - .12 * g, head=(0, 1), tilt=8, near=(7 - 4 * g, -8 + g), far=(9, -7), feet=((-4, 0), (4, 0)))
        if q and not q.hidden:
            q.charge = 1 - k.q * (.35 if q.big else .95); q.shake = i % 5 < 2; q.sq = 1 - .13 * (1 - q.charge); q.lean = .1 * (1 - q.charge) * me.f * -1; r = 1 - q.charge; q.tint = DRY if r > .7 else {a: b for a, b in list(DRY.items())[:int(r * 9)]}
        yield
    if q: q.shake = 0
    w.pulse = 0; yield from me.settle(4)
def bolt(c, A, B, fat=1.0):                          # from place to place (x, y, up): one jagged body, another every second frame, torn at the end
    t0 = c.t; T = TONE[c.L]; d = math.hypot(B[0] - A[0], (B[1] - B[2]) - (A[1] - A[2])); n = max(3, round(d / 9))
    def g(sc, t):
        k = t - t0
        if k > 7: return
        r = random.Random(t0 + k // 2); ax, ay, bx, by = 0, -A[2], B[0] - A[0], B[1] - B[2] - A[1]; pts = [(ax, ay)] + [(lerp(ax, bx, i / n) + r.uniform(-2, 2), lerp(ay, by, i / n) + (5 if i % 2 else -5) * r.uniform(.5, 1.2) * fat) for i in range(1, n)] + [(bx, by)]; px = {}
        for i, (p, q) in enumerate(zip(pts, pts[1:])): line(px, p, q, (3.6 - 2 * abs(i / n - .4)) * fat * (1 if k < 4 else .6), 'W' + (T[0] if k < 4 else T[1]) + T[1])
        for i in (1, 2): 
            if i < len(pts) - 1 and k < 5: line(px, pts[i], (pts[i][0] + r.uniform(-7, 7), pts[i][1] + (8 if i % 2 else -8)), 1.4, T[1])
        sc.put(Cell(ink({p: v for p, v in px.items() if k < 5 or soft(p[0], p[1], k) > (k - 4) * .28}), True), A[0], max(A[1], B[1]) if 0 else A[1], shadow=False, z=14)
    c.each.append(g)
def leap(me, jumps):                                 # heavy: the plug out, and all of it jumps out of the glass from one to the next
    c, k, w = me.c, me.c.k, me.c.w; f = me.f; w.q = None; at = k.glass; left = [q for q in c.foes if not q.hidden]; k.m = 'white'; yield; yield; n = 0
    while n < jumps:
        near_ = [q for q in left if (q.x - at[0]) * (f if n == 0 else 1) > (0 if n == 0 else -999) and math.hypot(q.x - at[0], (q.y - at[1]) * 1.5) < (64 if n == 0 else 58)]
        if not near_: break
        q = min(near_, key=lambda z: math.hypot(z.x - at[0], z.y - at[1])); left.remove(q); B = (q.x, q.y + 1, q.high); bolt(c, at, B, 1.2 if c.L > 1 else .9); q.hp -= 1 if not q.big else .8; q.hit(1.6 * f, up=1.6); q.tint = {v: TONE[c.L][0] for v in 'orsuybnw'}; q.shake = 0; c.go(jolted(q)); mark(c, {(a, b): 'n' for a in range(-6, 7) for b in (0, 1) if soft(a, b * 3, int(q.x)) > .5}, q.x, q.y + 2, 40); c.jolt = 3; n += 1; at = B; yield from wait(5)
    k.m = 'on' if n else 'man'; k.q = 0; k.wide = 1.0; k.m = 'man'
def jolted(q):
    yield from wait(6); q.tint = None; q.sq = 1; q.lean = 0
    if q.hp <= 0: finish(q, .5)
def back(me, reach):                                 # heavy held, let go: all of it at once down the cable; it runs hot and bursts
    c, k, w = me.c, me.c.k, me.c.w; q = w.q; w.pulse = 1.6; T = TONE[c.L]; q.grip = True
    for i in range(12): k.q = max(0, k.q - .1); k.wide = 1 + .3 * k.q; q.sq = 1 + .028 * i; q.shake = 1; q.tint = ({'o': 's', 'u': 'o', 'r': 'W', 'b': T[1]}, {'o': 'W', 'u': 's', 'r': 'W', 'b': T[0], 'y': 'W', 's': 'W'})[i % 4 < 2 or i > 8]; c.rise_('Wso', q.x, q.y + 1, q.high, 1, 7, .8, 14); yield
    k.m = 'shut'; k.n = 3; w.pulse = 0; q.shake = 0; w.q = None; A = (q.x, q.y + 1, q.high); near_ = [z for z in c.foes if z is not q and not z.hidden and math.hypot(z.x - q.x, (z.y - q.y) * 1.5) < reach]
    if c.L == 3: c.flash = 2
    q.grip = None; finish(q); c.cloud_(q.x, q.y + 1, q.high, 6 + 2 * c.L, 6, 'W' + T, 90, 1.8, 18, 180); boom(c, q.x, q.y, 1.6, 9); c.scorch(q.x, q.y + 1, 8 + 2 * c.L) if c.L < 0 else mark(c, {(a, b): 'n' if soft(a, b * 2, 4) > .35 else 'w' for a in range(-14, 15) for b in range(-5, 6) if math.hypot(a, b * 2.4) + 5 * soft(a, b, 9) < 13}, q.x, q.y + 2, 50); c.jolt = 6
    for z in near_: bolt(c, A, (z.x, z.y + 1, z.high), 1); z.hp -= 2; z.hit(1.5 if z.x > q.x else -1.5, up=1.6); z.tint = {v: T[0] for v in 'orsuybnw'}; c.go(jolted(z))
    yield from wait(4); k.m = 'off'; yield from wait(12); k.m = 'man'; k.q = 0; k.wide = 1.0
def c_(L): return (c1, c2, c3)[L - 1](L)
def c1(L):
    c = Stage(); me = make(c, 34, L); k = c.k; k.m = 'off'; c.w = Cable(me); A, B, D, E = cast(c, (92, 62, 2, .5), (150, 65, 1, .9), (190, 63, 1, 1.7), (206, 66, 1, 1.7)); A.way = lambda: (me.x + 48, 62); B.way = (112, 66)
    def go():
        keys.say('dark. it needs something to run on'); yield from me.stand(18); keys.tap('light'); keys.say('light: the plug goes in, the picture comes'); yield from plug(me); yield from me.stand(6)
        keys.press('light'); keys.say('light held: draws. it dims, the glass is bright'); yield from draw_(me, 28, 1.0); keys.let('light'); yield from me.stand(4); keys.tap('heavy'); keys.say('heavy: out with it, and it jumps to the next'); yield from me.play(Key(P(sink=2, lean=-.4, head=(-1, 0), tilt=-10, near=(-7, -8), far=(-2, -7), feet=((-3, 0), (5, 0))), 5, -2, 'into')); D.way = (82, 63); E.way = (116, 66); A.hp = 1; yield from leap(me, 2); k.m = 'off'; yield from me.settle(6)
        yield from upto(lambda: D.x < 94, 60); keys.tap('light'); keys.say('the next one'); yield from plug(me); k.q = .6; keys.press('heavy', 1); keys.say('heavy held: gives it all back at once'); yield from lean_on(me, 1, 9); keys.let('heavy'); yield from back(me, 44); k.m = 'off'; yield from me.settle(6); yield from me.stand(14)
    return film(c, go())
def c2(L):
    c = Stage(); me = make(c, 40, L); k = c.k; k.m = 'off'; c.w = Cable(me); big, A, B = cast(c, (112, 64, 2.4, .6, 1), (150, 58, 1, .8), (172, 70, 1, .8)); big.way = lambda: (me.x + 52, 64); A.way = (128, 57); B.way = (136, 71)
    def go():
        keys.say('the big one: it is never empty'); yield from me.stand(12); keys.tap('light'); yield from plug(me); big.speed = .55; big.way = (150, 64); keys.say('and it drags him about on the cable')
        x = big.x; hold = big.x - me.x; c.go(tow(me, big, hold, 22)); yield from wait(22); big.way = None; yield from me.settle(4); keys.press('light'); keys.say('light held: draws, and it stands'); yield from draw_(me, 24, 1.0); keys.let('light'); keys.tap('heavy'); keys.say('heavy: from the big one to its small ones'); yield from me.play(Key(P(sink=2, lean=-.4, head=(-1, 0), tilt=-10, near=(-7, -9), far=(-2, -7), feet=((-3, 0), (5, 0))), 6, -2, 'into')); yield from leap(me, 3); yield from me.settle(6)
        yield from me.stand(2); keys.tap('light'); keys.say('the plug again'); yield from plug(me); yield from draw_(me, 7, .8); keys.press('heavy', 2); keys.say('heavy held: more than it can hold'); yield from lean_on(me, 2, 5); keys.let('heavy'); yield from back(me, 50); k.m = 'off'; yield from me.settle(5); yield from home(me, 40, 6)
    return film(c, go())
def tow(me, q, hold, n):
    for i in range(n):
        if q.x - me.x > hold: me.x = q.x - hold
        me.calm = False; g = math.sin(i * .6); me.p = P(sink=2.5, lean=.5 + .08 * g, head=(1, 1), tilt=14, feet=((-7 + g, 0), (3 + g, 0)), **HANDS[me.level]); yield
def c3(L):
    c = Stage(); me = make(c, 46, L); k = c.k; k.m = 'off'; c.w = Cable(me); A, B, D, big, E = cast(c, (112, 60, 2, .8), (150, 70, 1, .9), (178, 58, 1, .8), (196, 64, 2, 1.1, 1), (-16, 63, 1, 1.0)); big.way = (166, 65); A.way = lambda: (me.x + 58, 60); B.way = (124, 71); D.way = (144, 57); E.way = lambda: (me.x - 18, 63)
    def go():
        yield from me.stand(6); keys.tap('light'); keys.say('light: too early, it falls in the grass'); k_ = [q.x for q in c.foes]; yield from plug(me, 46); keys.tap('light'); keys.say('light: now it sits'); yield from plug(me); keys.press('light'); keys.say('light held: three pictures, one great light'); c.go(lunge(E, me)); yield from draw_(me, 19, 1.0); keys.let('light'); E.way = (-40, 63)
        A.hp = 1; keys.tap('heavy'); keys.say('heavy: out of all three, from one to the next'); yield from me.play(Key(P(sink=2, lean=-.4, head=(-1, 0), tilt=-10, near=(-7, -9), far=(-2, -7), feet=((-3, 0), (5, 0))), 5, -2, 'into')); big.way = (118, 64); yield from leap(me, 4); F, G = cast(c, (186, 56, 1, 1.4), (196, 72, 1, 1.4)); F.way = (146, 55); G.way = (142, 73); yield from me.settle(5); yield from upto(lambda: big.x < 130, 40)
        keys.tap('light'); keys.say('the big one, with its small ones round it'); yield from plug(me); yield from draw_(me, 6, 1.0); keys.press('heavy', 3); keys.say('heavy held: all of it goes back'); yield from lean_on(me, 3, 5); keys.let('heavy'); yield from back(me, 60); k.m = 'off'; E.hp = 0; yield from me.settle(6); yield from home(me, 46, 6)
    return film(c, go())
SCENES = dict(arms=arms, a=a, b=b, c=c_); LEVELS = {}
