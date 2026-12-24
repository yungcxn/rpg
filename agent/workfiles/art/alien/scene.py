# scene.py: the alien's stage: him as an actor on alien.py (four bodies, four ways to move), the game's crab and banger as foes, smears that follow
# the way a hand, a limb's end or a blade's tip really went. from the wolf's and pirate's stage (2026-12-23), our own copy. a chapter is a file of
# functions name(level) -> frames; build.py. sc.put(cell, x, y, lift, z) draws by y; every one yield is a frame of 33 ms
import keys
import copy, functools, math, os, random, sys
sys.dont_write_bytecode = True
MINE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(MINE, *['..'] * 4))
sys.path[:0] = [MINE, os.path.join(MINE, '..', 'mobs', 'fights')]
from show import *
import alien
from alien import Pose, tentacle, curve, warp, line, joint, TONES
KIT = os.path.join(ROOT, 'agent/reference/kitframes')
@functools.lru_cache(maxsize=None)
def kitcells(name, cx, gy):
    L = [l.replace(' ', '') for l in open(f'{KIT}/r_{name}.txt') if l.strip() and l[0] != '#']; return [Cell({(x - cx, y - gy): L[y][i * 64 + x] for y in range(len(L)) for x in range(64) if L[y][i * 64 + x] not in '.?'}) for i in range(len(L[0]) // 64)]
CRAB = lambda k: kitcells('crab_' + k, 33, 27)
BANG = lambda k: kitcells('banger_' + k, 32, 30)
def lerp(a, b, k): return a + (b - a) * k
EASE = dict(line=lambda t: t, out=lambda t: 1 - (1 - t) ** 3, snap=lambda t: 1 - (1 - t) ** 5, into=lambda t: t ** 3, both=lambda t: t * t * (3 - 2 * t), hang=lambda t: t ** 2.2)
def noise2(x, y, seed=0): v = (x * 374761393 + y * 668265263 + seed * 1442695041) & 0xffffffff; v = (v ^ (v >> 13)) * 1274126177 & 0xffffffff; return ((v ^ (v >> 16)) & 1023) / 1023
def soft(x, y, seed=0):                             # smooth noise, cells of 3 px
    a, b = x / 3, y / 3; i, j = math.floor(a), math.floor(b); u, v = a - i, b - j; return lerp(lerp(noise2(i, j, seed), noise2(i + 1, j, seed), u), lerp(noise2(i, j + 1, seed), noise2(i + 1, j + 1, seed), u), v)
BAY = ((0, 8, 2, 10), (12, 4, 14, 6), (3, 11, 1, 9), (15, 7, 13, 5))
def kept(x, y, k): return BAY[int(y) % 4][int(x) % 4] < k * 16
def shape(fn, ang, box, at=(0, 0)):                 # fn(along, across) -> letter, turned to ang and laid at a px
    a = math.radians(ang); u, v = math.cos(a), math.sin(a); px = {}; r = math.ceil(max(abs(q) for q in box)) + 1
    for x in range(-r, r + 1):
        for y in range(-r, r + 1):
            c = fn(x * u + y * v, -x * v + y * u)
            if c and c != '.': px[x + at[0], y + at[1]] = c
    return px
P = Pose
class Key:
    """to a pose in n frames: go px ahead, side px down the view, how eased (EASE), lift px off the ground, ang and ang2 degrees of what the near and far hand hold; smear: what is tracked leaves its smear in this key"""
    def __init__(s, pose, n, go=0, how='out', lift=None, side=0, ang=None, ang2=None, smear=False): s.pose, s.n, s.go, s.how, s.lift, s.side, s.ang, s.ang2, s.smear = pose, n, go, how, lift, side, ang, ang2, smear
REST = dict(grey=P(), skirt=P(), shell=P(), deep=P())
class Alien(Act):
    """me: x, y his feet, lift, p the pose, dir right left down up, kind grey skirt shell deep. weapon hooks, all px in his own frame facing right (left is mirrored by itself):
    held(hand, ang, me), off(hand, ang2, me): px in his hands; under(me), over(me): lists of functions, px laid behind and before him; tint: letters changed"""
    def __init__(s, c, x, y, kind, level, dir='right', rest=None, held=None, off=None, ang=0, ang2=0):
        super().__init__(c, {}, x, y, dir); s.kind, s.level = kind, level; s.rest = rest or P(); s.p = s.rest; s.calm = True; s.held, s.off = held, off; s.restang, s.restang2 = ang, ang2; s.ang, s.ang2 = ang, ang2
        s.under, s.over = [], []; s.tint = None; s.tremble = 0; s.vx = s.vy = 0; s.lastx, s.lasty = x, y; s.soft = 0; s.softv = 0; s.high = 14; s.w = 9; s.tracks = {}; s.hover = 0; s.shade = 9; s.smearing = False; c.acts.append(s); c.me = s
    @property
    def f(s): return -1 if s.dir == 'left' else 1
    @property
    def side_(s): return s.dir if s.dir in ('up', 'down') else 'right'
    def live(s):                                    # the pose with what hangs lagging behind his own speed; nothing on him is ever quite still
        p = copy.copy(s.p); p.i = s.c.t // 6 if s.calm else p.i
        if abs(s.soft) > .3 or p.hang:
            h = {k: dict(v) for k, v in p.hang.items()}; a = h.setdefault('all', {}); a['drag'] = a.get('drag', 0) + max(-9, min(9, s.soft)) * dict(skirt=.4, shell=.1).get(s.kind, 1)      # the shell's blades are stiff
            for k, v in h.items():
                if k != 'all': v['drag'] = v.get('drag', 0) + max(-9, min(9, s.soft)) * (.4 if k == 'skirt' else .1 if s.kind == 'shell' else 1)
            p.hang = h
        return p
    def cell(s):
        q = alien.cell(s.kind, s.level, s.side_, s.live(), s.held and (lambda at: s.held(at, s.ang, s)), s.off and (lambda at: s.off(at, s.ang2, s)), _all(s.under, s), _all(s.over, s))
        if s.tint: q = Cell({k: s.tint.get(v, v) for k, v in q.px.items()}, True)
        return q.flip() if s.f < 0 else q
    def hand(s, which=0):                           # px of the near (0) or far (1) hand in his own frame
        p = s.live(); h = p.far if which else p.near
        return alien.arm(s.kind, s.level, s.side_, h, which, p)[1] if h else (((4, -9), (7, -9)) if s.side_ == 'right' else ((-7, -5), (7, -5)))[which]
    def world(s, q): return s.x + s.f * q[0], s.y, -q[1] + s.lift + s.hover     # px of his frame -> x, y, height
    def tick(s):
        super().tick(); s.vx, s.vy = s.x - s.lastx, s.y - s.lasty; s.lastx, s.lasty = s.x, s.y; s.softv += (-s.vx * s.f * 2.2 - s.soft) * .3; s.softv *= .7; s.soft += s.softv
        for n, (fn, T) in s.tracks.items():
            q = fn(s)
            if q is not None and s.smearing: T.append((s.x + s.f * q[0], q[1] - s.lift - s.hover, s.y, s.c.t))
            del T[:-14]
    def track(s, name, fn): s.tracks[name] = (fn, [])      # fn(me) -> px of his frame or None: its way is remembered for smear()
    def draw(s, sc):
        if s.hidden: return
        c = s.cell(); up = s.lift + s.hover; r = s.shade - min(5, up * .15)
        sc.flat(Cell({(x, y): 'g' for x in range(-14, 15) for y in range(-2, 4) if (x / r) ** 2 + ((y - .5) / 2.6) ** 2 <= 1}), s.x, s.y)
        if s.flash > 0: c = Cell({q: 'W' if v != 'k' else 'k' for q, v in c.px.items()}, True)
        sc.put(c, s.x + (s.c.t % 2) * s.tremble, s.y, lift=up, shadow=False, z=s.z + .5)
    def play(s, *ks):                               # from pose to pose
        s.calm = False
        for k in ks:
            a, x, y, l0, g0, g1 = s.p, s.x, s.y, s.lift, s.ang, s.ang2; s.smearing = k.smear
            for i in range(k.n):
                t = EASE[k.how]((i + 1) / k.n); s.p = a.mix(k.pose, t)
                if s.dir in ('up', 'down'): s.y = y + k.go * t * (1 if s.dir == 'down' else -1); s.x = x + k.side * t
                else: s.x = x + k.go * t * s.f; s.y = y + k.side * t
                if k.ang is not None: s.ang = lerp(g0, k.ang, t)
                if k.ang2 is not None: s.ang2 = lerp(g1, k.ang2, t)
                if k.lift is not None: s.lift = lerp(l0, k.lift, t)
                yield
            s.smearing = False
    def settle(s, n=6): yield from s.play(Key(s.rest, n, how='both', lift=0, ang=s.restang, ang2=s.restang2)); s.p = s.rest; s.calm = True
    def stand(s, n):
        s.p = s.rest; s.calm = True
        for _ in range(n): yield
    def go(s, dx, dy=0, speed=1.4, run=False, hold=None, turn=True):
        """his own way over the ground, by body; run: his fast one; hold: Pose fields kept over it, dict(near=.., far=..)"""
        s.calm = False; x1, y1 = s.x + dx, s.y + dy; n = 0; full = math.hypot(dx, dy); top = speed if not run or speed != 1.4 else 2.7; K = s.kind
        if turn: s.dir = ('right' if dx > 0 else 'left') if abs(dx) >= abs(dy) else ('down' if dy > 0 else 'up')
        while math.hypot(x1 - s.x, y1 - s.y) > top:
            d = math.hypot(x1 - s.x, y1 - s.y); n += 1; k = min(1, n / 7, d / (top * 5) + .25); v = top * k; q = n * top
            if K == 'shell': m = n % (7 if run else 10); v = top * 1.9 * (m < (5 if run else 5)) * min(1, d / 8 + .3)       # darts, stands dead still, darts
            if K == 'deep': v = top * (.62 + .62 * max(0, math.sin(q / 9 * math.pi)))                                        # strokes
            s.x += (x1 - s.x) / d * v; s.y += (y1 - s.y) / d * v; h = GAIT[K](s, n, q, k, run); s.p = Pose(**{**h, **(hold or {})}); s.hover = lerp(s.hover, (4 if run else 3) if K == 'grey' else 0, .25)
            if run and n % 6 == 0 and K != 'grey': s.c.dust(s.x - 5 * s.f, s.y, 5, s.f)
            if K == 'grey' and n % 7 == 3: s.c.burst('turf', s.x - 4 * s.f, s.y, 0, 1, .5, 180 if s.f > 0 else 0, 60, lift=.7, shape='leaf', rest=10, glow=False)      # it never touches, the grass bows all the same
            yield
        s.x, s.y = x1, y1; s.go_done()
    def go_done(s):
        if s.hover: s.c.go(_sink(s))
    def dash(s, dx=64):                             # the tentacle leap, his roll (the user 2026-12-19): thrown by his limbs, low and long, untouched
        keys.tap('dodge'); s.solid = False; s.dir = 'right' if dx > 0 else 'left'; yield from LEAP[s.kind](s, abs(dx)); s.solid = True
    def struck(s, way=-1, n=10):                    # takes a blow
        s.flash = 2; H = P(lean=-.3, head=(-2, 1), tilt=-14, near=(5, -15), far=(8, -12), hang=dict(all=dict(drag=6)))
        yield from s.play(Key(H, 2, way * 5, 'snap'), Key(H, n - 6, way * 2), Key(s.rest, 4, how='both'))
def _all(fs, me):
    out = {}
    for g in fs: out.update(g(me) or {})
    return out
def _sink(s):
    while s.hover > .2: s.hover = max(0, s.hover - .6); yield
    s.hover = 0
def _grey(s, n, q, k, run): b = math.sin(n * .22); return dict(sink=.5 * b, lean=(.3 if run else .16) * k, head=(0, .4 * b), feet=((-4 - 3 * k, 0), (0 - 3 * k, -1)), hang=dict(feelers=dict(turn=(26 if run else 14) * k, wave=2.2, far=1 + .12 * k), spur=dict(turn=(18 if run else 8) * k)), phase=n * .35)
def _skirt(s, n, q, k, run): return dict(sink=1 + math.sin(n * .5) * .8, lean=(.2 if run else .08) * k, hang=dict(skirt=dict(wave=3.4 if run else 2.4, drag=-3 * k, far=1.05), collar=dict(turn=10 * k, wave=1)), phase=n * (.8 if run else .5))
def _shell(s, n, q, k, run):
    m = n % (7 if run else 10); go = m < 5; a = (n // (7 if run else 10)) % 2; w = (m + 1) / 5 if go else 1; st = lerp(-6, 6, EASE['both'](w)); f1, f2 = (st, -1.5 * (go and 0 < m < 4)), (-st, 0)
    return dict(sink=1 if go else 0, lean=(.34 if run else .2) if go else .04, head=(1 if go else 0, 0), feet=(f1, f2) if a else (f2, f1), hang=dict(blade=dict(turn=12 if go else 0), spur=dict(turn=12 if go else 0)))
def _deep(s, n, q, k, run):
    a = math.sin(q / 9 * math.pi); b = math.sin(q / 9 * math.pi - 1); return dict(sink=.8 - .8 * a, lean=(.26 if run else .13) + .06 * a, head=(a, 0), near=(2 - 7 * b, -5 - 2 * abs(b)) if s.side_ == 'right' else None, feet=((-5 * b, 0), (4 * b, -max(0, a) * 1.5)),
        hang=dict(feelers=dict(wave=1.6, drag=-1.5 * k), crest=dict(wave=1.2, drag=-2 * k), fin=dict(turn=16 * a)), phase=n * .4)
GAIT = dict(grey=_grey, skirt=_skirt, shell=_shell, deep=_deep)
def limbs(me, ends, roots=None, w0=3.2, w1=1, tones=None, sag=4, tip=None, hooks=None, wild=0):
    """under or over px: a limb from each root to each end, bowed by sag, shivering by wild; his own colours unless told"""
    T = TONES[me.kind, me.level]; out = {}
    for j, e in enumerate(ends):
        r = roots[j % len(roots)] if roots else (-4, -14) if me.kind == 'grey' else (0, -9); m = ((r[0] + e[0]) / 2 + math.sin(me.c.t * .7 + j * 2) * wild, (r[1] + e[1]) / 2 - sag + math.cos(me.c.t * .6 + j) * wild); out.update(tentacle([r, m, e], w0, w1, tones or T['limb'], tip or T['tip'], hooks))
    return out
def _leap_grey(s, dx):                              # thrown up by its cape feelers, drifts, comes down as if it weighed nothing
    s.c.dust(s.x, s.y, 7, s.f); x0 = s.x; feet = [(x0 - 13 * s.f, 0), (x0 + 5 * s.f, 1), (x0 - 5 * s.f, 1)]; on = [True]; cut = [1]
    g = lambda m: limbs(m, [(lerp(-4, (x - m.x) * m.f, cut[0]), lerp(-12, y + m.lift + m.hover, cut[0])) for x, y in feet], roots=[(-4, -15), (0, -13), (-3, -13)], sag=5, w0=2.6) if on[0] else {}
    s.under.append(g); yield from s.play(Key(P(sink=4, lean=.1, head=(0, 1), feet=((-4, 0), (4, 0)), hang=dict(feelers=dict(far=.7))), 3))
    for i in range(12):
        t = (i + 1) / 12; s.x = x0 + dx * (1 - (1 - t) ** 2.2) * s.f; s.lift = 15 * math.sin(math.pi * t ** .8); cut[0] = max(0, 1 - max(0, i - 2) / 5); on[0] = cut[0] > .05
        s.p = P(lean=.34 * (1 - t), head=(1, 0), feet=((-7, 1), (-4, 0)), hang=dict(feelers=dict(turn=34 - 50 * t, wave=2.5, far=1.15)), phase=i * .5, hide=('feelers', 'spur') if on[0] else ()); yield
    s.under.remove(g); s.lift = 0; s.c.dust(s.x, s.y, 5, -s.f); yield from s.play(Key(P(sink=2, feet=((-4, 0), (4, 0)), hang=dict(feelers=dict(turn=-16))), 2), Key(s.rest, 4, how='both'))
def _leap_skirt(s, dx):                             # flung by six arms, pours down
    x0 = s.x; ends = [(x0 + q * s.f, r) for q, r in ((-15, 0), (-9, 1), (-3, 2), (3, 2), (9, 1))]; pull = [0]
    def g(m): return limbs(m, [(lerp((x - m.x) * m.f, w, pull[0]), lerp(y + m.lift, h, pull[0])) for (x, y), (w, h) in zip(ends, ((-15, -3), (-12, 0), (-6, 2), (7, 2), (13, -1)))], roots=[(-3, -10), (-2, -9), (0, -9), (1, -9), (3, -10)], sag=2, w0=3.6)
    s.under.append(g); s.c.dust(s.x, s.y, 8, s.f); s.c.burst('turf', s.x, s.y, 0, 5, 1.4, 180 if s.f > 0 else 0, 90, lift=1.5, shape='leaf', rest=18, glow=False)
    for i in range(3): s.p = P(sink=3 + i, hide=('skirt',)); yield
    for i in range(10): t = (i + 1) / 10; s.x = x0 + dx * (1 - (1 - t) ** 1.9) * s.f; s.lift = 11 * math.sin(math.pi * t); pull[0] = max(0, min(1, (i - 2) / 4)); s.p = P(sink=2 - 3 * t, lean=.42 * (1 - t), hide=('skirt',), hang=dict(collar=dict(turn=5))); yield
    s.lift = 0; ends[:] = [(s.x + q * s.f, r) for q, r in ((-14, 1), (-8, 2), (-2, 2), (5, 2), (12, 1))]; pull[0] = 0; s.c.dust(s.x, s.y, 7, -s.f)
    for i in range(3): s.p = P(sink=5 - i, lean=-.05, hide=('skirt',)); ends[:] = [(lerp(x, s.x, .22), y) for x, y in ends]; yield
    s.under.remove(g); yield from s.play(Key(P(sink=2, hang=dict(skirt=dict(far=1.1, wave=1))), 2), Key(s.rest, 4, how='both'))
def _leap_shell(s, dx):                             # folds, clicks, is there: a flea's leap
    x0 = s.x; yield from s.play(Key(P(sink=5, lean=.12, near=(-4, -4), feet=((-4, 0), (5, 0)), hang=dict(blade=dict(turn=-20), spur=dict(turn=-20))), 4)); s.c.thud(s.x, s.y, .5)
    for i in range(6):
        t = (i + 1) / 6; s.c.ghost(s, 'p', 6); s.x = x0 + dx * (1 - (1 - t) ** 1.5) * s.f; s.lift = 9 * math.sin(math.pi * t); s.p = P(sink=1, lean=.55 * (1 - t * .6), near=(-9, -9), feet=((-12, -2), (-9, -5)), hang=dict(blade=dict(turn=9), spur=dict(turn=9))); yield
    s.lift = 0; s.c.thud(s.x, s.y, .5); yield from s.play(Key(P(sink=4, lean=-.15, near=(6, -5), feet=((8, 0), (-5, 0)), hang=dict(blade=dict(turn=-14), spur=dict(turn=-14))), 3), Key(s.rest, 5, how='both'))
def _leap_deep(s, dx):                              # one stroke of all its arms, back first, as a squid
    x0 = s.x; f = s.f; s.dir = 'left' if f > 0 else 'right'; yield from s.play(Key(P(sink=3, lean=.2, near=(9, -14), far=(11, -10), hang=dict(feelers=dict(far=1.3, turn=-20), crest=dict(turn=-20), fin=dict(turn=-30))), 4)); s.c.dust(s.x, s.y, 7, f)
    w_ = [1.0]; g = lambda m: limbs(m, [(lerp(6, 25, w_[0]), lerp(-8, -5 + 4 * j, w_[0])) for j in range(-1, 2)], roots=[(5, -14), (4, -12), (4, -11)], sag=1, w0=2.4, wild=1.2); s.over.append(g)
    for i in range(11):
        w_[0] = 1 - (i + 1) / 11; t = (i + 1) / 11; s.x = x0 + dx * (1 - (1 - t) ** 2.4) * f; s.lift = 8 * math.sin(math.pi * t ** .7); w = 1 - t
        s.p = P(lean=-.55 * w, head=(-2 * w, 0), near=(lerp(4, 13, w), -7), far=(lerp(5, 14, w), -9), feet=((9 * w, 0), (13 * w, -2)), hang=dict(crest=dict(turn=14 * w), fin=dict(turn=12 * w)), phase=i * .6, hide=('feelers',)); yield
    s.over.remove(g)
    s.lift = 0; s.dir = 'right' if f > 0 else 'left'; s.c.dust(s.x, s.y, 5, -f); yield from s.play(Key(P(sink=3, lean=.1, near=(5, -5)), 2), Key(s.rest, 5, how='both'))
LEAP = dict(grey=_leap_grey, skirt=_leap_skirt, shell=_leap_shell, deep=_leap_deep)
def smear(me, name, n=5, w=4.0, tones='Wyb', tear=.35, z=.8, seed=0):
    """each frame in c.each or a hook: the way a tracked px went over the last n frames, one tapered body, wide and pale at its head, dark and torn at its tail"""
    def d(sc, t):
        T = [q for q in me.tracks[name][1] if t - q[3] <= n]
        if len(T) < 2 or math.dist(T[0][:2], T[-1][:2]) < 3 or t - T[-1][3] > 1: return
        way = curve([(a - me.x, b) for a, b, *_ in T]); N = len(way); px = {}
        for i, (x, y) in enumerate(way):
            k = (i + 1) / N; a, b = way[max(0, i - 1)], way[min(N - 1, i + 1)]; m = math.dist(a, b) or 1; ux, uy = -(b[1] - a[1]) / m, (b[0] - a[0]) / m; h = w / 2 * math.sin(min(1, k * 1.05) * math.pi * .78) ** .8 if k < 1 else w * .3; q = -h
            while q <= h:
                X, Y = round(x + ux * q), round(y + uy * q)
                if k > tear or soft(X + seed, Y, seed) < k / tear: px[X, Y] = tones[0] if k > .55 and abs(q) < h * .55 else tones[1] if k > .3 else tones[-1]
                q += .5
        sc.put(Cell(ink({q: v for q, v in px.items() if q[1] <= 3}), True), me.x, me.y, shadow=False, z=z)
    return d
class Foe(Act):
    """the game's crab or banger: pushed, thrown up, stunned; it never plays a frame the game has not"""
    def __init__(s, c, x, y, big=False, dir='left', hp=9):
        super().__init__(c, {}, x, y, dir); s.big, s.vx, s.vy, s.vu, s.stunned, s.turn, s.spin, s.hp, s.way, s.speed = big, 0, 0, 0, 0, 0, 0, hp, None, .5; s.high = 12 if big else 9; s.w = 13 if big else 9; s.grip = None; s.hits = 0; s.over = []; s.lean = 0; s.held_ = False; s.sq = 1
        c.acts.append(s); c.foes.append(s)
    @property
    def f(s): return -1 if s.dir == 'left' else 1
    def cell(s):
        K = BANG if s.big else CRAB; h = K('hurt'); w = K('walk'); i = K('idle') if not s.big else w[:1]
        q = h[min(len(h) - 1, max(0, len(h) - 1 - s.stunned // 5))] if s.stunned > 0 else w[s.steps // 4 % len(w)] if s.way is not None and not s.held_ else i[s.c.t // 8 % len(i)]; q = q.flip() if s.f < 0 else q
        if s.lean: q = bend(q, s.lean)
        if s.sq != 1: q = squash(q, 2 - s.sq, s.sq)
        if s.turn: q = Cell({(x, y - s.high): v for (x, y), v in rot(Cell({(x, y + s.high): v for (x, y), v in q.px.items()}), s.turn).px.items()})
        px = dict(q.px)
        for g in s.over: px.update(g(s))
        return Cell(px, q.glow)
    def tick(s):
        s.flash -= 1; s.stunned -= 1
        if s.grip: return
        s.x += s.vx; s.y += s.vy; s.lift += s.vu; s.turn += s.spin; air = s.lift > 0
        if air: s.vu -= .42
        elif s.vu < 0:
            hard = s.vu < -2.5; s.lift = 0; s.vu = -s.vu * .35 if hard and not s.big else 0; s.spin = 0; s.turn = 0 if abs(s.turn % 360) < 60 or abs(s.turn % 360) > 300 or not hard else s.turn; s.c.thud(s.x, s.y, .6 if hard else .3)
            if s.vu <= 0: s.turn = 0
        k = .97 if air else .8; s.vx *= k; s.vy *= k
        if s.stunned <= 0 and s.way is not None and not s.held_ and not air:
            d = s.way() if callable(s.way) else s.way
            if d and abs(d[0] - s.x) + abs(d[1] - s.y) > 3: g = math.hypot(d[0] - s.x, d[1] - s.y); s.x += (d[0] - s.x) / g * s.speed; s.y += (d[1] - s.y) / g * s.speed; s.dir = 'right' if d[0] > s.x else 'left'; s.steps += 1
    def hit(s, vx=1.5, vy=0, up=0, stun=14, spin=0, cut=None, size=1, scrap=True):
        if s.hidden: return
        m = .28 if s.big else 1; s.vx, s.vy = vx * m, vy * m; s.vu = 0 if s.big else up; s.lift += .1 if s.vu else 0; s.stunned = max(s.stunned, stun); s.flash = 2; s.spin = 0 if s.big else spin; s.hits += 1; way = 1 if vx >= 0 else -1
        if scrap: s.c.burst('spark', s.x, s.y + 1, s.high + s.lift, round(6 * size), 2.6 * size ** .5, 0 if way > 0 else 180, 100, lift=1.4, life=14); s.c.burst('steel', s.x, s.y + 1, s.high + s.lift, round(2 * size), 1.6, 0 if way > 0 else 180, 140, lift=2, shape='shard', rest=40, streak=0, life=24)
        if cut is not None: slashmark(s.c, s, cut, 9 + 3 * size)
    def wreck(s, power=1.8, n=12, way=0):
        if s.hidden: return
        s.stunned = 0; shatter(s.c, s, n, power, None, 1.9, 60, 3, way); s.c.burst('ember', s.x, s.y, s.high, 12, 2.2, lift=1.5, life=20); s.c.burst('steel', s.x, s.y, s.high, 6, 2, lift=2.2, shape='shard', rest=60, streak=0, life=26); s.c.puff(s.x, s.y, s.high, 9, 'yybn', 24)
    def draw(s, sc):
        if s.hidden: return
        c = s.cell(); r = (11 if s.big else 9) - min(4, s.lift * .12); sc.flat(Cell({(x, y): 'g' for x in range(-13, 14) for y in range(-2, 4) if (x / r) ** 2 + ((y - .5) / 2.6) ** 2 <= 1}), s.x, s.y)
        if s.flash > 0: c = Cell({q: 'W' if v != 'k' else 'k' for q, v in c.px.items()}, True)
        elif s.tint: c = c.recolour(s.tint)
        sc.put(c, s.x + ((s.c.t % 2) * 2 - 1 if s.shake else 0), s.y, lift=s.lift, shadow=False, z=s.z)
def slashmark(c, foe, ang, l, n=5):                  # the cut itself on the body: a bowed sliver, white, then warm, then torn
    t0 = c.t; a = math.radians(ang)
    def d(sc, t):
        k = t - t0
        if k >= n: return
        px = {}; w = (2.4, 2.8, 1.8, 1, .6)[min(4, k)]; L = l * (1 if k else .6)
        for i in range(-round(L), round(L) + 1):
            h = w * (1 - (i / L) ** 2); o = -3 * (1 - (i / L) ** 2)
            for j in range(-3, 4):
                if abs(j) <= h / 2 + .2: px[round(math.cos(a) * i - math.sin(a) * (j + o)), round(math.sin(a) * i + math.cos(a) * (j + o))] = 'W' if k < 3 else 's' if k == 3 else 'o'
        sc.put(Cell(ink(px) if k < 3 else px, True), foe.x, foe.y + 2, lift=foe.high + foe.lift + 2, shadow=False, z=6)
    c.each.append(d)
class Puff:                                         # one ball of smoke: lit from upper left, torn open from its thin side
    def __init__(s, x, y, up, r, ramp, life, vx=0, vu=0, vy=0, grow=1.3, seed=None, wait=0, z=3): s.x, s.y, s.up, s.r, s.ramp, s.life, s.vx, s.vu, s.vy, s.grow, s.t, s.seed, s.wait, s.z = x, y, up, r, ramp, life, vx, vu, vy, grow, 0, random.randrange(999) if seed is None else seed, wait, z
    def step(s):
        if s.wait > 0: s.wait -= 1; return
        s.t += 1; s.x += s.vx; s.y += s.vy; s.up += s.vu; s.vx *= .9; s.vu *= .95; s.vy *= .9
    def cell(s):
        k = s.t / s.life; r = s.r * (.45 + .55 * min(1, s.t / 3)) * (1 + (s.grow - 1) * k); px = {}; R = math.ceil(r) + 1; n = len(s.ramp)
        for x in range(-R, R + 1):
            for y in range(-R, R + 1):
                d = math.hypot(x, y * 1.15) / r + (soft(x + s.seed, y + s.seed * 3, s.seed) - .5) * .55
                if d > 1 or soft(x + 40 + s.seed, y - s.t // 3, 5) < (k - .35) * 1.55: continue
                l = (x * .5 + y * .85) / r + d * .35 + k * .8 - .1; px[x, y] = s.ramp[max(0, min(n - 1, int(max(0, (l + .8) / 1.9) ** 1.45 * n)))]
        return px
class Stage(Show):
    def __init__(s, w=176, h=100, night=False, seed=5): super().__init__(w, h, night, seed=seed); s.foes, s.puffs, s.me = [], [], None; s.each.append(s._smoke); s.wind = -.1; keys.LOG.clear(); keys.NOW[0] = lambda: len(s.sc.frames)
    def puff(s, x, y, up, r, ramp='WWyyb', life=26, **k): s.puffs.append(Puff(x, y, up, r, ramp, life, **k))
    def _smoke(s, sc, t):
        for p in s.puffs:
            if p.wait <= 0: sc.put(Cell(p.cell(), True), p.x, p.y, lift=p.up, shadow=False, z=p.z)
            p.step()
        s.puffs = [p for p in s.puffs if p.t < p.life]
    def cloud_(s, x, y, up, n, size, ramp='WWyyb', way=0, power=1.5, life=28, spread=60, z=3):     # a gun's smoke: balls thrown along way, big ones first
        for i in range(n): a = math.radians(way + random.uniform(-.5, .5) * spread); p = power * random.uniform(.3, 1.2); s.puff(x + math.cos(a) * 2, y + random.uniform(-1, 1), up - math.sin(a) * 2, size * random.uniform(.55, 1.1), ramp, round(life * random.uniform(.7, 1.2)), vx=math.cos(a) * p, vu=-math.sin(a) * p + .12, wait=i // 3, z=z)
    def muzzle(s, x, y, up, ang=0, size=1.0, f=1):   # fire out of a barrel: a torn cone, three frames, then smoke
        t0 = s.t; seed = random.randrange(99)
        def d(sc, t):
            k = t - t0
            if k > 3: return
            L = (15, 19, 13, 7)[k] * size; W = (4, 5.5, 4, 2)[k] * size
            def fl(u, v):
                if u < 0 or u > L: return
                q = u / L; h = W * math.sin(min(1, q * 1.7 + .18) * math.pi * .62) * (1 - q * .55); j = abs(v) / max(.1, h) + (soft(int(u * 1.4) + seed, int(v * 2) + k * 9, seed) - .45) * .9 * q
                if j > 1: return
                return ('W' if j < .5 and q < .75 else 's' if j < .8 else 'o') if k < 2 else ('s' if j < .5 else 'o' if j < .85 else 'r')
            px = shape(fl, ang, (L, W)); star = {}
            if k < 2:
                for a in (60, 115, -60, -115): 
                    for r in range(1, round(7 * size)): star[round(math.cos(math.radians(ang + a)) * r), round(math.sin(math.radians(ang + a)) * r)] = 'W' if r < 4 else 's'
            sc.put(Cell({(a * f, b): v for (a, b), v in ink({**star, **px}).items()}, True), x, y + 1, lift=up, shadow=False, z=5)
        s.each.append(d); s.puff(x + f * 5, y, up, 6 * size ** .5, 'Wsou', 9, vx=f * 1.5, z=4); s.cloud_(x + f * 6 * math.cos(math.radians(ang)), y, up - 6 * math.sin(math.radians(ang)), round(7 * size), 6 * size ** .6, way=ang if f > 0 else 180 - ang, power=2.6 * size ** .5); s.burst('ember', x, y, up, round(6 * size), 3, ang if f > 0 else 180 - ang, 50, lift=.8, life=14)
        s.lit(x, y, 24 * size)
    def lit(s, x, y, r, n=3, tone='s'):              # the grass answers a light
        t0 = s.t
        def d(sc, t):
            k = t - t0
            if k < n: q = r * (1 - k / n * .5); sc.flat(Cell({(a, b): tone for a in range(-round(q), round(q) + 1) for b in range(-round(q * .4), round(q * .4) + 1) if math.hypot(a, b * 2.5) < q and kept(a + round(x), b + round(y), .75 - math.hypot(a, b * 2.5) / q * .7)}, True), x, y)
        s.each.append(d)
    def bang(s, x, y, size=1.0, up=6):               # powder goes up on the ground: a ball of fire that opens, tears and turns to smoke
        t0 = s.t; seed = random.randrange(99); s.jolt = max(s.jolt, round(3 + 2 * size)); s.lit(x, y, 40 * size, 5)
        def d(sc, t):
            k = t - t0
            if k > 8: return
            r = (7, 13, 16, 17, 17, 16, 15, 13, 11)[k] * size; px = {}; R = math.ceil(r)
            for a in range(-R - 4, R + 5):
                for b in range(-R - 4, R // 2 + 2):
                    q = math.hypot(a, b * (1.05 if b < 0 else 1.9)) / r + (soft(a + seed, b + k * 2, seed) - .5) * .8
                    if q > 1 or soft(a + 9, b - k * 2 + seed, 3) < (k - 3.4) * .17: continue
                    m = q + k * .085; px[a, b] = 'W' if m < .5 else 's' if m < .72 else 'o' if m < .98 else 'r' if m < 1.25 else 'w'
            sc.put(Cell(ink(px) if k < 6 else px, True), x, y + 4, lift=up + k * .8, shadow=False, z=4)
        s.each.append(d); s.thud(x, y, 1.1 * size); s.burst('ember', x, y, up, round(16 * size), 3.4 * size ** .5, lift=2.6, life=30); s.burst('stone', x, y, up, round(5 * size), 2.2, lift=3, shape='chip', rest=50, streak=0, life=34)
        for i in range(round(9 * size)): a = i / 9 / size * math.tau; s.puff(x + math.cos(a) * 9 * size, y + math.sin(a) * 3 * size, up + 4 + 6 * size * random.random(), 7 * size ** .7 * random.uniform(.7, 1.1), 'sybn', round(34 * random.uniform(.8, 1.2)), vx=math.cos(a) * 1.1, vu=.7, wait=4 + i % 4)
        s.scorch(x, y, 11 * size)
    def scorch(s, x, y, r): seed = random.randrange(99); s.floor(Cell({(a, b): 'n' if math.hypot(a, b * 2.4) / r + soft(a, b, seed) * .5 < .62 else 'w' if kept(a, b, .6) else 'g' for a in range(-round(r) - 3, round(r) + 4) for b in range(-round(r / 2) - 1, round(r / 2) + 2) if math.hypot(a, b * 2.4) / r + soft(a, b, seed) * .5 < 1.05}), x, y)
    def fog(s, x, y, up=3, r=8, ramp='Wyyb', life=30, **k): s.puff(x, y, up, r, ramp, life, vu=.05, **k)
    def hold(s, n, fn=None):
        for i in range(n): fn(i) if fn else None; yield
    def film(s, *scripts, n=140): s.run(*scripts, n=n); s.sc._close(); return s.sc.frames[:n]
def near(c, x, y, r, dy=9): return [f for f in c.foes if not f.hidden and abs(f.x - x) <= r and abs(f.y - y) <= dy]
def ahead(c, reach, dy=10, back=0): m = c.me; return [f for f in c.foes if not f.hidden and -back <= (f.x - m.x) * m.f <= reach + f.w * .6 and abs(f.y - m.y) <= dy]
def wait(n):
    for _ in range(n): yield
def after(n, g): yield from wait(n); yield from g
