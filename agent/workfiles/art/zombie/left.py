# left.py: What They Left in Him, a base move without a weapon (the user 2026-12-24, moved here from the werewolf): a blow he walks through leaves its steel in his back, 2, 3, 4 by level.
# a Given Back, b Its Owner, c Thrown Back (scratch/zombie/himself/page.txt step 5). the steel's grids are the wolf's (../wolf/steel.py)
from scene import *
from himself import *
def grid(t): r = t.strip('\n').split('\n'); w = max(map(len, r)); return [q.ljust(w, '.') for q in r]
G = {k: grid(v) for k, v in dict(
arrow='''
WWW............
.eeouuuuuuuyyW.
WWW............''',
fist='''
WW...............
.WWo.............
WW..uu...........
......ouu........
.........uuu.....
WWW.........uu...
.eWoouuuuuuuuuyyW
WWW.........uu...
.........uuu.....
......ouu........
WW..uu...........
.WWo.............
WW...............''',
knife='''
......b.........
ouououbyyyyyWW..
uwuwuwbyyyyyyyW.
......bbbbbby...''',
stump='''
s..................b........
.sossosossosossosseobyyyWW..
ououououououououououwbyyyyyW
.w.................bbbbyy...
...................b........''',
boar='''
.....................y...........
.....................yy..yyyy....
wowwowwowwwowwwwwowwybyyWWWWWyy..
wwuwwuwwuwwwuwwwwuwwybyyyyyyyyyWW
.....................yb..bbbbbb..
.....................y...........''',
axe='''
................bbbb.....
.owoowowoowowowwbbbbowo..
wuuwuwuuwuwuuwuwbbbbwuw..
................byyb.....
...............bbyyyb....
...............byyyyy....
..............byyyyyyy...
.............byyyyyyyyy..
............Wyyyyyyyyyyyy
............WWyyyyyyyyyyW
.............WWWyyyyWWWW.
...............WWWWWW....''',
sword='''
.....y....................
.....yb...................
n....yb...................
ynwnwybyyWWWWWWWWWWWWWy...
nwnwnybbbbybbbbybbbbyyyyyW
n....ybyyyyyyyyyyyyyyyy...
.....yb...................
.....y....................''',
halberd='''
..........................y..WWWW...........
.........................yyWWyyyyWW.........
.........................yyyyyyyyyyW........
sknnnsnnnnsnnnnsnnnnsnnnsksyyyyybbssWWWWWWWW.
sknkksnkkksnkkksnkkksnkksksyybbbbbssyyyyyyyyW
.........................yybbyyy............
........................WyyyWWW.............
.......................WWWW.................''',
great='''
.........s................................
........ss................................
.......ss..s..............................
s......ss.sWWWWWWWWWWWWWWWWWWWWWWWWWW.....
ssknknkssssyyyyyyyyyyyyyyyyyyyyyyyyyWWW...
ssknknkssssbbbbbkbbbbkbbbbkbbbbkbbbbyyWWWW
s......ss.syyyyyyyyyyyyyyyyyyyyyyyyyyyy...
.......ss..s..............................
........ss................................
.........s................................''',
harpoon='''
.ss.......................W............
s..s.....................WWW...........
s..skyyyyWyyyyWyyyyWyyyyyyyWWWWWWWWW...
s..skbbbbbbbbbbbbbbbbbbbbbyyyyyyyyyyyWW
.ss......................yyy...........
........................yy.............''',
fang='''
.....WWWWW........
sknksyyyyyWWWWW...
sknksbbbbbyyyyyWWW
.....yyyy.........''',
bolt='''
b...........
yybbybbyyyW.
b...........''').items()}
LEN = {k: len(g[0]) for k, g in G.items()}; MID = {k: (len(g) - 1) / 2 for k, g in G.items()}; MID['axe'] = 1.5; MID['halberd'] = 3.5
@functools.lru_cache(maxsize=None)
def _turned(kind, ang, k, up):
    g = G[kind]; h, w, m = len(g), len(g[0]), MID[kind]; a = math.radians(ang); c, s = math.cos(a), math.sin(a); r = math.ceil(w * k + h); out = {}
    for x in range(-r, r + 1):
        for y in range(-r, r + 1):
            u = (x * c + y * s) / k; v = -x * s + y * c; v = -v if up else v; i, j = math.floor(u + .5), math.floor(v + m + .5)
            if 0 <= i < w and 0 <= j < h and g[j][i] != '.': out[x, y] = (g[j][i], u)
    for (x, y), (l, u) in list(out.items()):
        for a, b in N4: out.setdefault((x + a, y + b), ('k', u))
    return out
N4 = ((1, 0), (-1, 0), (0, 1), (0, -1))
def steel(kind, ang, grip=0, k=1.0, lo=-9, hi=99, up=None):
    """px of a weapon that points to ang (0 right, 90 down) round its place grip px from the butt, only from lo to hi of its length"""
    ang = round((ang + 180) % 360 - 180); k = round(max(.3, k) * 20) / 20; T = _turned(kind, ang, k, abs(ang) > 90 if up is None else up); a = math.radians(ang); X, Y = round(math.cos(a) * grip * k), round(math.sin(a) * grip * k)
    return {(x - X, y - Y): q for (x, y), q in T.items() if lo <= q[1] <= hi}
def cols(px): return {q: v[0] for q, v in px.items()}
GRIP = dict(arrow=3, fist=4, knife=2, stump=7, boar=11, axe=4, sword=3, halberd=14, great=4, harpoon=9, fang=2, bolt=2)
KIND = {1: ('stump', 'knife'), 2: ('boar', 'axe', 'sword'), 3: ('halberd', 'great', 'harpoon', 'fang')}; SIZE = {1: 1.0, 2: 1.0, 3: .85}
IN = dict(stump=10, knife=6, boar=11, axe=6, sword=9, halberd=16, great=16, harpoon=13, fang=6)          # how much of it is in what it struck
SEAT = ((-3, -11, 236), (-4, -7, 196), (-1, -13, 268), (-4, -5, 166))      # where each sits in his back, and which way it stands out
TINT = {1: 'Wsu', 2: 'Wyb', 3: 'Wep'}
def shaft(L, kind, out, k=None, more=0):              # what of it stands out of a wound at 0, 0
    n = LEN[kind] - IN[kind] + more; return cols(steel(kind, out + 180, n, k or SIZE[L], -9, n))
def inback(m):
    px = {}; B = onbody(m); lean = m.live().lean
    for i, (kind, born) in sorted(m.back.items(), reverse=True):
        x, y, a = SEAT[i]; k = m.c.t - born; a += lean * 26 + (7 - 2 * k) * (-1) ** k * (k < 4) + 2 * math.sin(m.c.t * .16 + i * 2); bx, by = B(x, y); px.update({(bx + X, by + Y): v for (X, Y), v in shaft(m.level, kind, a).items()})
    return px
def ground(px, y=3): return {q: v for q, v in px.items() if q[1] <= y}
def fist(at, ang, m, which=0):
    kind = m.fists[which]
    return ground({(at[0] + x, at[1] + y): v for (x, y), v in cols(steel(kind, ang, GRIP[kind] + m.choke, SIZE[m.level])).items()}, 2) if kind else {}
def band(me, sc, t, w):                               # the way its edge went: a bowed band, bright at its head, eaten through from its tail; a stab leaves a few torn lanes
    kind = me.fists[w]; T = me.arc[w]; L = me.level
    if kind and me.smearing: h = me.hand(w); T.append((me.x + me.f * h[0], me.y - me.lift + h[1], me.ang2 if w else me.ang, (LEN[kind] - GRIP[kind] - me.choke) * SIZE[L], me.f, t))
    T[:] = [q for q in T if t - q[5] < 5]
    if len(T) < 2 or t - T[-1][5] > 2: return
    px = {}; N = len(T) - 1; old = (t - T[-1][5]) * .3; far = abs(T[-1][2] - T[0][2]) > 40
    for g, (a, b) in enumerate(zip(T, T[1:])):
        n = max(8, round(abs(b[2] - a[2]) * .9 + abs(b[0] - a[0]) * 2))
        for j in range(n):
            q = (g + j / n) / N; x, y, an, R = (lerp(a[i], b[i], j / n) for i in range(4)); an = math.radians(an); wide = (.34 if far else .5) * R * (.25 + .75 * q); k = 0
            while k <= wide:
                u = (R - k) if far else R - 2 * k; X, Y = x + b[4] * math.cos(an) * u, y + math.sin(an) * u; lane = int(k / 1.6); k += .5
                if (q - old) < .85 * noise2(lane, 3, L) * (.55 + .45 * k / wide) + (.1 if lane else 0): continue
                if Y <= me.y + 2: px[round(X) - round(me.x), round(Y) - round(me.y)] = TINT[L][0 if lane == 0 or q > .85 else 1 if q > .5 else 2]
    sc.put(Cell(px, True), me.x, me.y, shadow=False, z=.9)
def begin(level, x=44):
    c, me = start(level, x, 60); me.back = {}; me.fists = [None, None]; me.choke = 3; me.held = fist; me.off = lambda at, ang, m: fist(at, ang, m, 1); me.under.append(inback); 
    c.each.append(lambda sc, t: [band(me, sc, t, w) for w in (0, 1)]); me.arc = ([], [])
    return c, me
class Bearer(Mob):                                    # what brings it: the steel lies along its shell, its point at him; its blow leaves it in him
    def __init__(s, c, x, y, kind=None, big=False, dir='left'):
        super().__init__(c, x, y, big, dir=dir); s.carry = kind; s.steel = []; s.speed = 2.2; s.then = None; s.over.append(Bearer.arms); s.tied = None
    def arms(s):
        px = {}; L = s.c.me.level
        if s.carry: a = (-10 if s.j is None else -34 if s.j < 2 else 14); a = a if s.f > 0 else 180 - a; px.update({(x, y - (17 if s.big else 13)): v for (x, y), v in cols(steel(s.carry, a, LEN[s.carry] * .55, SIZE[L])).items()})
        for kind, x, y, a in s.steel: px.update(ground({(x + X, y + Y): v for (X, Y), v in shaft(L, kind, a).items()}, 2))
        return px
    def take(s, kind, out, y=-8): s.steel.append((kind, 4 * (1 if s.x < s.c.me.x else -1) * 1, y, out))
def leaves(me, f):                                    # the blow lands, he walks on, and what it struck with is in him
    i = min(set(range(4)) - set(me.back)); me.back[i] = (f.carry, me.c.t); f.carry = None; me.c.burst('uwk', me.x - 4 * me.f, me.y, 11, 5, 1.6, 180 if me.f > 0 else 0, 90, lift=1, shape='flake', rest=12, life=16, glow=False); me.c.stop = 1
def poke(me, f, side, wind=9, off=46):
    f.speed = 4 if f.big else 3; f.way = lambda: (me.x + side * (27 + 4 * f.big), 60); yield from until(lambda: abs(f.x - me.x) < 30 + 4 * f.big, 40); yield from f.strike(lambda q: on_him(me, 34, 1, lambda q: leaves(me, q))(q), wind); f.speed = 2.4; f.way = f.then or (None if f.big else (lambda: (me.x + side * off, 60)))
def gathers(me, turns, gap, speed=.5):               # he walks, they strike in turn from both sides
    for i, (f, w) in enumerate(turns): me.c.go(after(gap * i, poke(me, f, w)))
    n = 0
    for _ in me.go(120, speed=speed):
        n += 1
        if len(me.back) >= len(turns) and n > gap * len(turns) + 6 or n > gap * len(turns) + 40: break
        yield
TAKE = P(sink=1, lean=-.12, tilt=-10, head=(-1, 0), near=(-6, -15), far=(3, -5), feet=((-3, 0), (4, 0)))
def draw_(me, i, which=0, n=7, ang=-60):              # his hand goes over his shoulder and it comes out of him: black, dry
    a = SEAT[i][2]; yield from me.play(Key(TAKE, n, -1, 'both')); kind = me.back.pop(i)[0]; me.fists[which] = kind; me.c.burst('kww', me.x - 5 * me.f, me.y, 13, 6, 1.8, 120, 80, lift=1.6, shape='flake', rest=14, life=18, glow=False)
    if which: me.ang2 = a - 360 + 180
    else: me.ang = a - 180 if a < 360 else a
    yield
# ---- its way through the air and the grass
class Thing(Act):
    def __init__(s, c, kind, x, y, up, ang): super().__init__(c, {}, x, y, 'right'); s.kind, s.up, s.a = kind, up, ang; s.fast = False; s.stands = False; s.gone = 0; s.trail = []; c.acts.append(s)
    def tick(s): s.trail = (s.trail + [(s.x, s.y - s.up)])[-5:]
    def draw(s, sc):
        if s.hidden: return
        L = s.c.me.level
        if s.stands: px = ground(shaft(L, s.kind, s.a), 1); sc.flat(Cell({(x, y): 'u' if abs(x) > 2 else 'w' for x in range(-4, 5) for y in range(-1, 3) if abs(x) + abs(y) * 2 < 6 and (x + y * 2) % 5}), s.x, s.y)
        else: px = ground(cols(steel(s.kind, s.a, LEN[s.kind] * .5, SIZE[L])), round(s.up) + 2)
        if s.gone: px = {q: v for q, v in px.items() if noise2(*q, 3) > s.gone}
        if s.fast and len(s.trail) > 1:
            (x0, y0), (x1, y1) = s.trail[0], (s.x, s.y - s.up); w = 1 if x1 > x0 else -1; n = round(abs(x1 - x0)); T = TINT[L]; tr = {}
            for i in range(6, n + 8):
                for j in range(-2 - L // 2, 3 + L // 2):
                    if noise2(i // 5, j, 7) > .25 + i / (n + 8) * .75: tr[round(-w * i), round((y0 - y1) * i / max(1, n)) + j] = T[0] if i < n * .35 and abs(j) < 2 else T[1] if i < n * .7 else T[2]
            sc.put(Cell(tr, True), s.x, s.y, lift=s.up, shadow=False, z=-.5)
        sc.put(Cell(px, True), s.x, s.y, lift=0 if s.stands else s.up, shadow=False, z=.6)
def falls_out(me, wait_=5):                           # left alone they fall out of him, one after another, and the grass has them
    for i in sorted(me.back):
        kind = me.back.pop(i)[0]; t = Thing(me.c, kind, me.x - 9 * me.f, me.y + 1 + i, 10, SEAT[i][2] - 180 if me.f > 0 else -SEAT[i][2])
        def g(t=t):
            a0 = t.a; a1 = 0 if abs((a0 + 180) % 360 - 180) < 90 else 180 * sgn_((a0 + 180) % 360 - 180); a0 = (a0 + 180) % 360 - 180; x = t.x
            for k in range(9): q = (k + 1) / 9; t.up = 10 * (1 - q * q) + 1; t.a = lerp(a0, a1, q); t.x = x - 7 * me.f * q; yield
            me.c.thud(t.x, t.y, .4); yield from wait(8)
            for k in range(10): t.gone = (k + 1) / 10; yield
            t.hidden = True
        me.c.go(g()); yield from wait(wait_)
def sgn_(v): return 1 if v >= 0 else -1
def gives(me, f, kind, out, y=-8, size=1.1, stun=70, dead=False):      # it stays in what it struck
    c = me.c; knock(c, f.x - me.f * 5, f.y, 8, me.level, me.f, size); f.j = None; f.busy = False; f.held_ = False; f.take(kind, out, y); f.hit(1.5 * me.f, up=.6, stun=stun, scrap=False); c.stop = 1 if me.level < 3 else 2
STAB = (P(sink=2, lean=-.22, tilt=-6, near=(-7, -9), far=(5, -7), feet=((-4, 0), (3, 0)), sword=(0, 0, 4)), -6, P(sink=3, lean=.55, tilt=14, head=(1, 1), near=(11, -8), far=(-4, -5), feet=((-7, 0), (6, 0)), sword=(0, 0, -6)), 4)
HEW = (OVER, -128, P(sink=4, lean=.6, tilt=18, head=(1, 2), near=(11, -5), far=(5, -5), feet=((-7, 0), (5, 0)), sword=(0, 0, -8)), 34)
REAP = (P(sink=3, lean=-.1, tilt=2, near=(-9, -4), far=(3, -4), feet=((-5, 0), (3, 0))), 168, P(sink=2, lean=.42, tilt=8, head=(1, 1), near=(11, -11), far=(-4, -4), feet=((-6, 0), (5, 0)), sword=(0, 0, -6)), -28)
def blow(me, how, on, go=7, which=0, wind=6):
    a, a0, b, a1 = how; one = dict(ang=a0) if which == 0 else dict(ang2=a0); two = dict(ang=a1) if which == 0 else dict(ang2=a1)
    if which: a, b = a.mix(a, 0), b.mix(b, 0); a.near, a.far = a.far, a.near; b.near, b.far = b.far, b.near
    yield from me.play(Key(a, wind, -1, 'both', **one)); yield from me.play(Key(b, 3, go, 'into', smear=True, **two)); on(); yield from me.play(Key(b, 5, 0))
def strikes(me, f, i, how, out, y=-8, go=None):       # light: the next one out of his back, into it
    me.dir = 'right' if f.x > me.x else 'left'; keys.tap('light'); yield from draw_(me, i)
    def on():
        kind = me.fists[0]; me.fists[0] = None
        if not f.hidden: gives(me, f, kind, out if me.f > 0 else 180 - out, y)
    d = abs(f.x - me.x); yield from blow(me, how, on, max(1, min(16, d - 22)) if go is None else go)
def hauls(me, foes, between=(), n=15):                # heavy: he leans back and hauls; what sticks in them tears loose and comes home through the grass
    c = me.c; keys.tap('heavy'); T = []; yield from me.play(Key(P(sink=2, lean=.3, tilt=8, near=(10, -9), far=(11, -7), feet=((-4, 0), (5, 0))), 6)); pull = P(sink=4, lean=-.5, tilt=-14, head=(-1, 1), near=(-3, -9), far=(-1, -11), feet=((-3, 0), (5, 0)), sword=(0, 0, 8)); shut = set()
    c.go(me.play(Key(pull, 5, -5, 'out'), Key(pull, n - 2, 0)))
    yield from wait(3); c.jolt = 4
    for f in foes:
        for kind, x, y, a in f.steel: T.append(Thing(c, kind, f.x + x, f.y + 1 + len(T), 8, a if False else (0 if f.x > me.x else 180)))
        w = sgn_(f.x - me.x); f.steel = []; knock(c, f.x - 5 * w, f.y, 8, me.level, -w, 1.2); f.wreck(1.7, 11, w)
    st = [(t.x, t.y) for t in T]; [setattr(t, 'fast', True) for t in T]
    for t in T: furrow(c, t.x, t.y, sgn_(me.x - t.x), max(8, round(abs(me.x - t.x) * .7)), me.level)
    for k in range(n):
        q = EASE['hang']((k + 1) / n)
        for t, (x, y) in zip(T, st):
            w = sgn_(x - me.x); t.x = lerp(x, me.x + 12 * w, q); t.up = 8 * (1 - q) ** 2 + 1 + 8 * max(0, q - .75) * 4
            for f in between:
                if f not in shut and not f.hidden and abs(f.x - t.x) < 11: shut.add(f); knock(c, f.x, f.y, 6, me.level, -w, 1.2); f.wreck(1.7, 11, w); c.stop = 1
        yield
    for t in T: t.hidden = True; i = min(set(range(4)) - set(me.back)); me.back[i] = (t.kind, c.t)
    c.thud(me.x - 4 * me.f, me.y, .8); me.flash = 1; yield from me.play(Key(P(sink=3, lean=.2, tilt=10, near=(3, -3), far=(4, -4), feet=((-4, 0), (3, 0))), 5))
def ends(me, x0, stay=12): keys.stick(); yield from me.settle(5); yield from me.go(x0 - me.x, run=True) if abs(me.x - x0) > 3 else (); me.dir = 'right'; yield from me.stand(stay)
# a Given Back
def a_left(level):
    L = level; c, me = begin(L); K = KIND[L]
    def go():
        A = Bearer(c, 100, 60, K[0]); B = Bearer(c, -22, 60, K[1], dir='right'); C_ = Bearer(c, 196, 60, K[2]) if L == 2 else Bearer(c, 200, 60, K[2], big=True) if L == 3 else None
        keys.say('what strikes him stays in his back'); yield from me.stand(5); keys.stick(1)
        if L == 1: yield from gathers(me, ((A, 1), (B, -1)), 22)
        elif L == 2:
            C_.speed = 3; C_.way = lambda: (me.x + 72, 60); yield from gathers(me, ((A, 1), (B, -1)), 18); A.way = lambda: (me.x + 34, 66); c.go(poke(me, C_, 1, 8, 60)); yield from until(lambda: len(me.back) > 2, 50)
        else: yield from gathers(me, ((A, 1), (B, -1), (C_, 1)), 18, .4)
        keys.stick()
        if L == 1:
            keys.say('light: he tears it out and gives it back'); A.way = lambda: (me.x + 30, 60); B.way = lambda: (me.x - 30, 60); yield from until(lambda: abs(A.x - me.x) < 34, 16); yield from strikes(me, A, 0, STAB, 186); yield from me.settle(4)
            yield from until(lambda: abs(B.x - me.x) < 34, 16); yield from strikes(me, B, 1, HEW, 212, -10); yield from me.settle(4); me.dir = 'right'
            keys.say('heavy: all of it tears loose and comes home'); yield from hauls(me, (A, B))
        elif L == 2:
            keys.say('light: spear stabs, axe hews, sword reaps'); A.way = lambda: (me.x + 28, 60); C_.way = lambda: (me.x + 58, 60); B.way = lambda: (me.x - 29, 60); yield from until(lambda: abs(A.x - me.x) < 32, 16); yield from strikes(me, A, 0, STAB, 186)
            A.vx = 3.4; yield from me.settle(3); yield from strikes(me, B, 1, HEW, 212, -10); yield from me.settle(3); C_.way = lambda: (me.x + 27, 60); yield from until(lambda: abs(C_.x - me.x) < 34, 12); me.dir = 'right'; yield from strikes(me, C_, 2, REAP, 160, -9); yield from me.settle(2); keys.say('heavy: all of it tears loose and comes home')
            yield from hauls(me, (A, B, C_))
        else:
            keys.say('heavy held: one in each fist, and he walks'); keys.press('heavy', 3); me.dir = 'right'; A.way = lambda: (me.x + 26, 62); B.way = B.then = (-40, 60); C_.way = lambda: (me.x + 46, 60); yield from draw_(me, 0, 0, 6); yield from draw_(me, 1, 1, 6); keys.stage(1); keys.stick(1)
            def cut(reach=48):
                for f in c.foes:
                    if not f.hidden and 0 < (f.x - me.x) * me.f < reach:
                        knock(c, f.x - 5 * me.f, f.y, 9, 3, me.f, 1.2); c.stop = 1
                        if f.big: f.hit(2.4, stun=20, scrap=False); f.lean = .12
                        else: f.wreck(1.7, 11, me.f)
            yield from blow(me, HEW, cut, 9, 0, 6); keys.stage(2); yield from blow(me, REAP, cut, 9, 1, 6); keys.stage(3); yield from blow(me, HEW, lambda: None, 5, 0, 5)
            keys.let('heavy'); keys.say('and both stay in the big one'); knock(c, C_.x - 6, 60, 10, 3, 1, 1.5); C_.take(me.fists[0], 200, -13); me.fists[0] = None; me.settle; yield from blow(me, STAB, lambda: (C_.take(me.fists[1], 182, -7), me.fists.__setitem__(1, None), knock(c, C_.x - 6, 60, 8, 3, 1, 1.5), C_.hit(2, stun=60, scrap=False)), 4, 1, 5); keys.stick(); C_.lean = 0
            yield from me.settle(4); keys.say('heavy: it comes home, and the big one falls'); yield from hauls(me, (C_,))
        yield from me.settle(4); keys.say('left alone, it falls out of him'); c.go(falls_out(me)); yield from me.stand(16); yield from ends(me, 44, 14)
    return film(c, go())
# b Its Owner: a black thread runs from the steel in him to who put it there; what he does to the steel, its owner feels
def thread(me, f, i):                                 # it lies in the grass between them, sags, and something runs down it
    c = me.c; st = dict(on=True, beads=[], tight=0); f.tied = st; seed = i * 7
    def way():
        x0, y0 = me.x - 4 * me.f, me.y - 11; x1, y1 = f.x, f.y - f.high - f.lift; n = max(8, round(abs(x1 - x0))); sag = lerp(17, 2, st['tight']); return [(lerp(x0, x1, j / n), min(me.y + 2 + i % 3 + math.sin(j * .5 + seed) * .8, lerp(y0, y1, j / n) + sag * math.sin(j / n * math.pi) ** .7 * (1 if n < 40 else 1.3))) for j in range(n + 1)]
    def d(sc, t):
        if not st['on'] or f.hidden: return
        W = way(); L = me.level; px = {}; x0 = round(me.x)
        for j, (x, y) in enumerate(W): px[round(x) - x0, round(y) - 60] = 'k' if j % 7 else {1: 'w', 2: 'p', 3: 'i'}[L]
        if L > 1: px.update({(a, b + 1): 'n' for (a, b) in list(px) if (a + seed) % 5 < 2 and (a, b + 1) not in px})
        for q in st['beads']:
            m = q[0] / 6 * (len(W) - 1)
            for e in range(-4 - L, 1):
                if 0 <= m + e < len(W): x, y = W[int(m + e)]; w = 1 + (e > -3) + (L > 1); [px.__setitem__((round(x) - x0, round(y) - 60 + v), TINT[L][0 if e > -3 else 1]) for v in range(-w + 1, w)]
            q[0] += 1
        st['beads'] = [q for q in st['beads'] if q[0] <= 6]; sc.put(Cell(px, True), x0, 60, shadow=False, z=-1.2)
    c.each.append(d); return st
def owned(me, f):                                     # its blow lands and the thread is there from that frame
    leaves(me, f); f.seat = max(me.back, key=lambda i: me.back[i][1]); thread(me, f, f.seat)
def pokes(me, turns, gap, speed=.45, off=52):
    def one(f, side):
        f.speed = 4 if f.big else 3; f.way = lambda: (me.x + side * (27 + 4 * f.big), 60); yield from until(lambda: abs(f.x - me.x) < 30 + 4 * f.big, 50); yield from f.strike(lambda q: on_him(me, 34, 1, lambda g: owned(me, g))(q), 9); f.speed = 2; f.way = lambda: (me.x + side * (off + 7 * f.seat if f.tied else off), 58 + 3 * (f.seat if f.tied else 0))
    for i, (f, w) in enumerate(turns): me.c.go(after(gap * i, one(f, w)))
    for _ in me.go(120, speed=speed):
        if len(me.back) >= len(turns): break
        yield
    yield from me.settle(4); yield from wait(8)
def feels(me, f, size=1.0, stun=34):                  # what ran down the thread comes out of its owner
    knock(me.c, f.x, f.y, 9, me.level, sgn_(f.x - me.x), size); f.j = None; f.busy = f.held_ = False; f.hit(1.2 * sgn_(f.x - me.x), up=2.2, stun=stun, scrap=False)
WRING = P(sink=2, lean=.14, tilt=-12, head=(-1, 1), near=(-6, -14), far=(-3, -8), feet=((-4, 0), (4, 0)))
def wrings(me, fs):                                   # light: he takes hold of it in his own back and turns it
    keys.tap('light'); yield from me.play(Key(WRING, 7, -1, 'both')); me.tremble = 1; me.c.burst('kww', me.x - 5 * me.f, me.y, 13, 5, 1.4, 120, 90, lift=1.2, shape='flake', rest=12, life=16, glow=False)
    for f in fs: f.tied['beads'].append([0]); f.tied['tight'] = .6
    for i, (k, b) in list(me.back.items()): me.back[i] = (k, me.c.t) if any(f.seat == i for f in fs) else (k, b)
    yield from me.play(Key(P(sink=3, lean=.34, tilt=14, head=(1, 2), near=(-5, -12), far=(-2, -7), feet=((-4, 0), (4, 0))), 4)); me.tremble = 0; yield from wait(2)
    for f in fs: feels(me, f); f.tied['tight'] = 0
    yield from me.play(Key(me.p, 6)); yield from me.settle(4)
def reels(me, f, how=HEW, out=212):                   # heavy: he draws it out of himself, and its owner comes with it, onto its own point
    c = me.c; me.dir = 'right' if f.x > me.x else 'left'; keys.tap('heavy'); yield from me.play(Key(WRING, 6, -1, 'both')); f.tied['tight'] = 1; f.held_ = True; f.stunned = 0; i = f.seat; kind = me.back.pop(i)[0]; me.fists[0] = kind; me.ang = SEAT[i][2] - 180; x = f.x; w = sgn_(f.x - me.x); furrow(c, x, f.y + 1, -w, max(8, round(abs(x - me.x) - 30)), me.level)
    a, a0, b, a1 = how; c.go(me.play(Key(P(sink=3, lean=-.42, tilt=-12, head=(-1, 1), near=(-2, -17), far=(-4, -8), feet=((-3, 0), (5, 0))), 12, -2, 'both', ang=a0)))
    for k in range(12): f.x = lerp(x, me.x + w * 27, EASE['into']((k + 1) / 12)); f.y = lerp(f.y, 60, .2); f.lean = -.18 * w; f.shake = k % 2; yield
    f.shake = 0; f.lean = 0
    def on():
        me.fists[0] = None; f.tied['on'] = False; f.take(kind, out if me.f > 0 else 180 - out, -9); knock(c, f.x - 5 * w, f.y, 9, me.level, w, 1.3); c.stop = 2; f.flash = 2
    yield from me.play(Key(b, 3, 5, 'into', smear=True, ang=a1)); on(); yield from me.play(Key(b, 6)); f.steel = []; f.wreck(1.7, 11, w)
def breaks(me, fs, stages=3):                         # heavy held: he takes all of it at once and breaks it over his knee
    c = me.c; keys.press('heavy', stages); yield from me.play(Key(WRING, 7, -1, 'both')); L = me.level
    for q in range(stages):
        keys.stage(q + 1); me.tremble = 1
        for f in fs: f.tied['tight'] = (q + 1) / stages; f.tied['beads'].append([0]); f.held_ = True; f.shake = 1
        for k in range(9): me.p = P(sink=2 + .5 * q, lean=-.1 - .12 * q + .03 * math.sin(k), tilt=-10, head=(-1, 1), near=(-6, -14), far=(-5, -11), feet=((-4, 0), (4, 0))); [setattr(f, 'x', f.x - .5 * sgn_(f.x - me.x)) for f in fs if abs(f.x - me.x) > 34]; yield
    keys.let('heavy'); me.tremble = 0; ks = sorted(me.back.items()); me.back.clear(); me.fists[0] = ks[0][1][0]; me.fists[1] = ks[1][1][0]; me.choke = 6
    yield from me.play(Key(P(sink=0, lean=-.1, tilt=-8, near=(4, -19), far=(6, -18), feet=((-3, 0), (4, 0))), 5, 0, 'out', ang=-8, ang2=-172)); yield from me.play(Key(P(sink=4, lean=.6, tilt=22, head=(1, 3), near=(6, -5), far=(8, -5), feet=((-7, 0), (5, -3))), 3, 1, 'into', ang=36, ang2=-216)); me.fists[:] = [None, None]; me.choke = 3
    c.jolt = 6; c.stop = 3; c.flash = 1; me.flash = 2; c.thud(me.x + 6 * me.f, me.y, 1.1)
    for i, (_, (kind, _)) in enumerate(ks):             # the halves fly both ways
        px = cols(steel(kind, 0, LEN[kind] * .5, SIZE[L])); [c.pieces.append(Scrap({q: v for q, v in px.items() if (q[0] < 0) == h}, me.x + 6, me.y + i - 2, 8, (1, -1)[h] * (1.1 + .5 * i), (-.3, .3)[i % 2], 2.2 + .3 * i, spin=.2 * (1, -1)[h], bounce=0, life=34)) for h in (0, 1)]
    for f in fs: f.tied['beads'].append([0])
    yield from wait(5)
    for j, f in enumerate(sorted(fs, key=lambda f: abs(f.x - me.x))): f.shake = 0; f.tied['on'] = False; knock(c, f.x, f.y, 10, L, sgn_(f.x - me.x), 1.6); f.wreck(1.8, 12, sgn_(f.x - me.x)); c.jolt = 4; yield from wait(4)
    yield from me.play(Key(me.p, 6))
def b_left(level):
    L = level; c, me = begin(L, 44 if L < 3 else 54); K = KIND[L]; x0 = me.x
    def go():
        A = Bearer(c, 100, 60, K[0]); B = Bearer(c, -22, 60, K[1], dir='right'); fs = [A, B]; C_ = Bearer(c, 200, 60, K[2]) if L == 2 else Bearer(c, 204, 60, K[2], big=True) if L == 3 else None
        keys.say('a black thread ties him to who struck him'); yield from me.stand(4); keys.stick(1)
        if L == 3: D = Bearer(c, -50, 60, K[3], dir='right'); D.way = (-20, 60)
        turns = [(A, 1), (B, -1)] + ([(C_, 1)] if C_ else []) + ([(D, -1)] if L == 3 else []); fs = [q[0] for q in turns]; yield from pokes(me, turns, 20 if L < 3 else 16, .45 if L < 3 else .3); keys.stick(); me.dir = 'right'
        if L == 1:
            keys.say('light: he turns it, and its owner feels it'); yield from wrings(me, [A]); yield from wait(6); keys.say('heavy: he draws it out, its owner comes along'); yield from reels(me, A, STAB, 186); yield from me.settle(5); yield from reels(me, B); yield from me.settle(5)
        elif L == 2:
            keys.say('light: all of them feel it, near or far'); yield from wrings(me, fs); yield from wait(5); keys.say('heavy: drawn out, its owner comes along')
            for f, h, o in ((C_, REAP, 160), (B, HEW, 212), (A, STAB, 186)): yield from reels(me, f, h, o); yield from me.settle(3)
        else: keys.say('heavy held: all of it at once, over his knee'); yield from breaks(me, fs)
        yield from ends(me, x0, 16 if L < 3 else 24)
    return film(c, go())
# c Thrown Back: the only far thing he has; it stands where it fell, and he takes it back by walking into it
THROW = P(sink=1, lean=-.34, tilt=-12, head=(-1, 0), near=(-8, -16), far=(7, -10), feet=((-6, 0), (4, 0)), sword=(0, 0, 5)); CAST = P(sink=3, lean=.62, tilt=18, head=(1, 1), near=(11, -9), far=(-6, -5), feet=((-7, 0), (6, 0)), sword=(0, 0, -8))
def flies(me, kind, dx, dy=0, arc=5, spin=0, n=None, stop=True, through=False):     # straight on, a little arc, no farther than dx; in the first it meets, or in the grass
    c = me.c; f = me.f; t = Thing(c, kind, me.x + 12 * f, me.y + 1, 13, 0 if f > 0 else 180); t.fast = not spin; x0 = t.x; n = n or max(6, round(abs(dx) / 9)); a0 = t.a; me.lying = getattr(me, 'lying', [])
    def g():
        done = set()
        for k in range(n):
            q = (k + 1) / n; t.x = lerp(x0, me0 + dx * f, q); t.y = lerp(me.y + 1, me.y + 1 + dy, q); t.up = 12 * (1 - q ** 2.2) + arc * math.sin(q * math.pi) + 1; t.a = a0 + spin * f * k * 1.0 + (0 if spin else f * lerp(-8, 24, q))
            for z in c.foes:
                if z.hidden or z in done or abs(z.x - t.x) > 9 or abs(z.y - t.y) > 9: continue
                done.add(z); knock(c, z.x - 5 * f, z.y, 8, me.level, f, 1.2); z.j = None; z.busy = z.held_ = False
                if through and not z.big: z.wreck(1.7, 11, f); c.stop = 1; continue
                z.take(kind, 190 if f > 0 else -10, -9); t.hidden = True; z.hit(2.6 * f, up=1, stun=60, scrap=False); c.stop = 1; me.stuck_in = getattr(me, 'stuck_in', []) + [z]; return
            yield
        t.stands = True; t.fast = False; t.up = 0; t.a = 236 if f > 0 else 304; c.thud(t.x, t.y, .6); furrow(c, t.x - 8 * f, t.y, f, 9, me.level); me.lying.append(t)
    me0 = me.x; c.go(g()); return t
def throws(me, i, dx, dy=0, spin=0, key=True, wind=6, **k):
    if key: keys.tap('light')
    yield from draw_(me, i, 0, 6); yield from me.play(Key(THROW, wind, -2, 'both', ang=-172)); yield from me.play(Key(CAST, 3, 6, 'into', smear=True, ang=-8)); kind = me.fists[0]; me.fists[0] = None; flies(me, kind, dx, dy, spin=spin, **k); yield from me.play(Key(CAST, 5), Key(me.rest, 4, how='both'))
def drops(me, f):                                     # who dies leaves the steel standing where it fell
    for j, (kind, *_ ) in enumerate(f.steel): t = Thing(me.c, kind, f.x - 9 + 7 * j, lerp(f.y, 60, .75) + 1, 0, 250 + 30 * j); t.stands = True; me.lying.append(t)
    f.steel = []; f.wreck(1.6, 11, sgn_(f.x - me.x))
def gleans(me, x1, speed=1.7):                        # he walks into it, and it is in him again
    keys.stick(sgn_(x1 - me.x))
    for _ in me.go(x1 - me.x, run=True, speed=speed):
        for t in list(me.lying):
            if abs(t.x - me.x) < 8: me.lying.remove(t); t.hidden = True; i = min(set(range(4)) - set(me.back)); me.back[i] = (t.kind, me.c.t); knock(me.c, me.x, me.y, 9, me.level, -me.f, .7); me.jolt = 2; me.jway = -me.f; me.c.stop = 1
        yield
    keys.stick()
def c_left(level):
    L = level; c, me = begin(L, 40); K = KIND[L]; me.lying = []
    def go():
        A = Bearer(c, 96, 60, K[0]); B = Bearer(c, -22, 60, K[1], dir='right'); keys.say('what strikes him stays in his back'); yield from me.stand(4); keys.stick(1)
        if L > 1: C_ = Bearer(c, 196, 60, K[2]); C_.speed = 3; C_.way = lambda: (me.x + 70, 60)
        turns = [(A, 1), (B, -1)] + ([(C_, 1)] if L > 1 else []); yield from gathers(me, turns, 18, .3); keys.stick(); me.dir = 'right'
        if L == 1:
            A.speed = B.speed = 3; A.way = A.then = (124, 60); B.way = B.then = (-40, 60); yield from me.settle(4); yield from wait(8); keys.say('light: thrown, the one far blow he has'); yield from throws(me, 0, 110); yield from wait(4); keys.say('a miss stands in the grass'); A.held_ = True; yield from throws(me, 1, 62, 5, spin=40); yield from wait(4); drops(me, A) if A.steel else None
            keys.say('he walks into it, and has it again'); yield from gleans(me, 146); me.dir = 'left'; yield from me.settle(4)
        elif L == 2:
            A.speed = B.speed = C_.speed = 3; A.way = A.then = (136, 60); C_.way = C_.then = (126, 79); B.way = B.then = (-40, 60); E_ = Bearer(c, 176, 34); E_.speed = 3; E_.way = (126, 42); yield from me.settle(4); yield from wait(18); keys.say('heavy: all of it at once, a fan'); keys.tap('heavy')
            yield from me.play(Key(TAKE, 8, -1, 'both')); ks = [k for k, _ in me.back.values()]; me.back.clear(); me.fists[0] = ks[0]; me.fists[1] = ks[1]; me.ang2 = -60; yield from me.play(Key(P(sink=2, lean=-.42, tilt=-14, head=(-1, 0), near=(-9, -13), far=(-7, -16), feet=((-6, 0), (4, 0))), 8, -3, 'both', ang=-176, ang2=-150)); yield from me.play(Key(CAST, 3, 8, 'into', smear=True, ang=6, ang2=-12)); me.fists[:] = [None, None]; c.jolt = 3
            for q, (dx, dy, sp) in zip(ks, ((108, 0, 0), (100, -20, 38), (100, 20, 0))): flies(me, q, dx, dy, spin=sp)
            yield from me.play(Key(CAST, 14)); [drops(me, z) for z in (E_, A, C_) if z.steel]; yield from me.settle(5); keys.say('he walks into it, and has it again'); yield from gleans(me, 150, 2.4); me.dir = 'left'; yield from me.settle(4)
        else:
            A.speed = B.speed = C_.speed = 3; A.way = A.then = (90, 60); C_.way = C_.then = (110, 62); B.way = B.then = (-40, 60); G = Bearer(c, 206, 60, big=True); G.speed = 3; G.way = (136, 60); yield from me.settle(4); keys.say('heavy held: the longest, with all his weight'); keys.press('heavy', 3); yield from draw_(me, 0, 0, 7)
            for q in range(3): keys.stage(q + 1); me.tremble = q > 0; yield from me.play(Key(P(sink=1 + q, lean=-.2 - .14 * q, tilt=-10 - 3 * q, head=(-1, 0), near=(-8 - q, -15 + q), far=(7, -11), feet=((-6 - q, 0), (4, 0))), 8, -2, 'both', ang=-176))
            me.tremble = 0; keys.let('heavy'); yield from me.play(Key(CAST, 3, 11, 'into', smear=True, ang=-2)); me.fists[0] = None; c.jolt = 5; me.wk = 1; flies(me, K[0], 122, 0, 0, n=12, through=True); keys.say('through the row, and it stays in the big one'); yield from me.play(Key(P(sink=4, lean=.7, tilt=22, head=(1, 3), near=(9, -2), far=(6, -2), feet=((-8, 0), (4, 0)), fall=16), 5, 4)); me.wk = 0; yield from me.play(Key(me.p, 9)); yield from me.settle(5)
            keys.say('light, light: the rest after it'); yield from throws(me, 1, 120, wind=4); yield from throws(me, 2, 120, wind=4); yield from wait(6); drops(me, G); yield from me.settle(3); keys.say('he walks into it, and has it again'); yield from gleans(me, 152, 2.8); me.dir = 'left'; yield from me.settle(3)
        c.go(falls_out(me, 4)); keys.say('left alone, it falls out of him'); yield from me.stand(8); keys.stick(-1); yield from me.go(40 - me.x, run=True, speed=2.6 if L < 3 else 3); keys.stick(); me.dir = 'right'; yield from me.settle(4); yield from me.stand(12)
    return film(c, go())
SCENES = dict(a_left=a_left, b_left=b_left, c_left=c_left)
LEVELS = {}
