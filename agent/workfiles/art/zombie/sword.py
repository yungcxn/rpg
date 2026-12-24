# sword.py: the Sword in His Back. a Driven Through (it stays in him, blows drive it out at his chest), b His Own Sheath (drawn, black, wiped off on them), c The Cork
# (it holds the black in him back). scratch/zombie/sword/page.txt says the rules. hilts at rest in his back are the picked px; at any other angle the same hilt as a shape
from scene import *
import scene
def sgn(v): return 1 if v >= 0 else -1
def ss(a): a = max(0, min(1, a)); return a * a * (3 - 2 * a)
def fx(c, n, fn, wait=0): t0 = c.t + wait; c.each.append(lambda sc, t: fn(t - t0, sc) if 0 <= t - t0 < n else None)      # fn(k, sc) for n frames
LEN = {1: 18, 2: 26, 3: 33}; WIDE = {1: 1.6, 2: 2.6, 3: 4.7}; STEPS = {1: 3, 2: 4, 3: 5}; STEP = {1: 5, 2: 5, 3: 5.4}
GRIP = {1: (6.5, 3.3, 1.7), 2: (7.5, 3.9, 1.9), 3: (9.5, 5.6, 2.5)}      # px of the grip, half of the guard, the pommel
SMOKE = {1: 'ou', 2: 'ipw', 3: 'Wyyb'}; TONES = {1: 'Wsou', 2: 'WWypn', 3: 'WWybk'}; SPARK = {1: 'ssou', 2: 'eiip', 3: 'WWyb'}
def edge(level, u, L):                              # how far the blade reaches to its cutting side and to its back at u
    w = WIDE[level]
    if level == 1:
        n = 1.5 if abs(u - L * .42) < 1.1 else 1.1 if abs(u - L * .74) < .8 else 0; t = min(1, (L - u) / 4.5 + .12); return (w - n) * t, w * t
    if level == 2:                                  # teeth broken out of it: gaps of uneven width and depth
        k = math.floor(u / 4.6); z = u - k * 4.6; n = 1.9 * (noise2(k, 7) > .28) * ss(min(z, 3.2 - z) / 1.1 + .3) if z < 3.2 else 0; t = min(1, (L - u) / 7 + .1); return (w + .4 - n) * t, (w - .2) * min(1, (L - u) / 4 + .2)
    w += .9 * u / max(1, L); return w - (1.3 if abs(u - 13) < 1.6 else 0), w - (1.4 if abs(u - 22) < 1.4 else 0)
def crack(u, v, L):                                 # the breaks in the slab: one long way that forks
    m = 1.7 * (abs((u + 2) % 9 - 4.5) / 2.25 - 1); d = abs(v - m); b = min(abs(v - m - (u - 8) * .8) if 8 < u < 13 else 9, abs(v - m + (u - 17) * .75) if 17 < u < 23 else 9); return min(d, b)
@functools.lru_cache(maxsize=30000)
def _sword(level, ang, L, wet, t, u0, u1, fore, hilt):
    a = math.radians(ang); c, s = math.cos(a), math.sin(a); lit = 1 if s * .55 - c * .84 > 0 else -1; bl, hi = {}, {}; G, H, B = GRIP[level]; R = math.ceil((L + 3) * 1) + 1; lo = math.ceil(G + 4)
    pts = {(round(c * u / 2 - s * v / 2), round(s * u / 2 + c * v / 2)) for u in range(-lo * 2, R * 2) for v in range(-14, 15)}
    for x, y in pts:
        u, v = (x * c + y * s), (-x * s + y * c); q = v * lit
        if hilt and u < 1.4:
            if abs(u) <= (1.1 if level < 3 else 1.5) and abs(v) <= H: hi[x, y] = 'o' if q > H * .1 else 'u' if q > -H * .6 else 'w'
            elif math.hypot(u + G, v * .9) <= B: hi[x, y] = 'o' if q - u - G > .6 else 'u' if q - u - G > -1.2 else 'w'
            elif -G < u < 0 and abs(v) <= (1.2 if level < 3 else 1.7): hi[x, y] = 'o' if q > .75 and level > 1 and round(u) % 3 else 'u' if q > -.4 else 'w'
        u /= fore
        if not u0 <= u <= u1 or u < 0 or u > L: continue
        if level == 3 and u > L - 1.5 - 4.2 * noise2(math.floor((v + 9) / 2.2), 3) - (v + 5) * .35: continue
        e, b = edge(level, u, L)
        if not -b <= v <= e: continue
        black = u > L * (1 - wet) + 1.6 * math.sin(v * 1.7 + u) - .8 if wet > 0 else False; f = v / (e if v > 0 else b) * lit
        if level == 3:
            k = crack(u, v, L); p = .5 + .5 * math.sin(t * .8 - u * .32)
            if black: bl[x, y] = 'W' if .25 < f < .6 and (u - t * .9) % 13 < 1.7 else 'n' if f > .55 or f < -.8 and noise2(math.floor(u / 3), 5) > .5 else 'k'
            else: bl[x, y] = ('W' if p > .3 else 'y') if k < .62 else 'y' if k < 1.25 and p > .6 else 'y' if f > .8 else 'b' if f > .15 else 'n'
        elif black: bl[x, y] = 'W' if f > .1 and (u - t * .8) % 11 < 1.2 else 'n' if f > .2 else 'k'
        elif level == 2: bl[x, y] = ('i' if (u + t * -1.6) % 8 < 2.2 else 'p') if abs(v + .5) < .62 and 2 < u < L * .8 else 'W' if v > e - 1.15 else 'y' if f > .1 else 'b' if f > -.7 else 'n'
        else: r = soft(round(u), round(v * 2) + 30, 11); bl[x, y] = 'k' if L * .3 < u < L * .52 and r > .56 else 'o' if r > .72 else 'u' if r > .62 else 'W' if f > .35 else 'y' if f > -.5 else 'b'
    return ink(bl) if bl else {}, ink(hi) if hi else {}
def sword(level, ang, L=None, wet=0, t=0, u0=0, u1=99, fore=1, hilt=True):
    """px round the middle of the guard: u0..u1 the part of the blade that is seen (the rest is in him), wet 0..1 how much of it from the point is black, fore: seen shortened"""
    L = L or LEN[level]; b, h = _sword(level, round(ang / 3) * 3 % 360, round(L * 2) / 2, round(wet * 20) / 20, t // 3 % 52 if level > 1 or wet else 0, round(u0 * 2) / 2, round(u1 * 2) / 2, round(fore * 10) / 10, hilt); return {**b, **h}
AXIS = 26                                           # how it sits in him, picked: its line goes through (-2, -7.6)
SEAT = {1: 5.6, 2: 7, 3: 8.4}; NOSE = {1: 4.5, 2: 5, 3: 9}      # from there back to the guard, and ahead to the point, at rest
class Him(Zombie):
    """mode back: it is in him: out steps it stands out at his chest (a), notch steps at his back (c), turn degrees its hilt is turned; hand: held(..) draws it; none. wet 0..1"""
    def __init__(s, c, x, y, level, dir='right', **k):
        s.mode = 'back'; s.out = s.notch = 0; s.outto = s.notchto = 0; s.bend_ = 0; s.wet = 0; s.L = LEN[level]; s.fore = 1; s.flat = False; s.seen = None; s.trail = []; s.cutting = None; s.done = set(); s.mine = False; s.black = 0; s.sheer = 0; s.hot = 0; s.skew = False; s.front = {}; s.dug = False
        super().__init__(c, x, y, level, dir, **k); s.held = s.hold; s.step = STEP[level]; s.max = STEPS[level]; c.each.insert(0, s.sweep)
    def hold(s, at, ang, me):
        if s.mode != 'hand': return {}
        a, f = s.screen(ang); return moved(sword(s.level, a, s.L, s.wet, s.c.t, fore=f, u1=s.seen if s.seen is not None else 99), at[0], at[1])
    def screen(s, ang):                             # a cut that goes flat over the ground is seen from above: an oval
        if not s.flat: return ang, s.fore
        a = math.radians(ang); x, y = math.cos(a), math.sin(a) * .5; return math.degrees(math.atan2(y, x)), max(.35, math.hypot(x, y))
    def tip(s): return NOSE[s.level] + s.out * s.step
    def axis(s, p=None):                            # pivot in his frame and the angle, before the fall
        p = p or s.live(); k = p.lean; a = lerp(AXIS, 8, min(1, s.out / 3)) + k * 22 + s.bend_; return (-2 + 3.6 * k, -7.6 + round(p.sink)), a
    def drop(s, F, low): a = math.radians(F); u, v = math.cos(a), math.sin(a); return lambda x, y: (x * u - (y + 3) * v, -3 + x * v + (y + 3) * u + low)
    def line(s):                                    # where the blade is now: guard and point, px of his frame (y down)
        p = s.live()
        if s.mode == 'hand':
            h = s.hand(); a, f = s.screen(s.ang); a = math.radians(a); r = s.L * f; q = (h, (h[0] + math.cos(a) * r, h[1] + math.sin(a) * r))
        else: (x, y), a = s.axis(p); a = math.radians(a); q = ((x + math.cos(a) * 5, y + math.sin(a) * 5), (x + math.cos(a) * s.tip(), y + math.sin(a) * s.tip()))
        if abs(p.fall) > 1: T = s.drop(p.fall, 0); q = tuple(T(*v) for v in q); 
        return q
    def cell(s):
        p = s.live(); f = s.side_; own = s.mode == 'back' and not s.mine and s.out < .05 and s.notch < .05 and abs(p.lean) < .24 and abs(p.fall) < 1
        under, over = _all(s.under, s), _all(s.over, s)
        if own: px = zombie.cell(s.level, f, p, None, s.off and (lambda at: s.off(at, s.ang2, s)), under, over).px
        else:
            q = copy.copy(p); q.hide = (*p.hide, 'sword', 'tip'); F, q.fall = p.fall, 0; g = zombie.cell(s.level, f, q, lambda at: s.hold(at, s.ang, s), s.off and (lambda at: s.off(at, s.ang2, s))).px; low = 0
            if abs(F) > 1: g = turned(g, (0, -3), F); low = min(0, 1 - max(y for _, y in g)); g = moved(g, 0, low)
            b, h = {}, {}
            if s.mode == 'back':
                (x, y), a = s.axis(p); T = s.drop(F, low); r = math.radians(a); G = SEAT[s.level] + s.notch * s.step * .8; go = lambda d: T(x + math.cos(r) * d, y + math.sin(r) * d); A = a + F
                if f == 'right':
                    m = go(-G); b = moved(sword(s.level, A + s.sheer, 60, min(1, s.black) if s.notch < .1 else 1, s.c.t, u1=max(1, G - 1.5)), *m)
                    if s.tip() > 5.5: n = s.tip(); m = go(0); h = moved(sword(s.level, A, n, s.fresh(), s.c.t, u0=4.2, hilt=False), *m)
                else: g.update({(x_, y_): c for (x_, y_), c in zombie.cell(s.level, f, p).px.items()}); h = moved(sword(s.level, 78, s.tip() - 3, s.fresh(), s.c.t, u0=1, fore=.5, hilt=False), 0, -6) if s.out > .4 else {}
            if s.dug: h = {q: v for q, v in h.items() if q[1] <= 2}
            s.front = h if s.skew else {}; px = {**under, **b, **g, **({} if s.skew else h), **over}
        q = Cell({k: s.tint.get(v, v) for k, v in px.items()} if s.tint else px, True); return q.flip() if s.f < 0 else q
    def draw(s, sc):
        s.front = {}; super().draw(sc)
        if s.front and not s.hidden: sc.put(Cell({(s.f * x - (s.f < 0) * 0, y): v for (x, y), v in s.front.items()}, True), s.x, s.y, lift=s.lift, shadow=False, z=-9)
    def fresh(s): return .5 * min(1, s.hot / 12)
    def tick(s):
        super().tick(); s.hot = max(0, s.hot - 1); s.out += (s.outto - s.out) * .45; s.notch += (s.notchto - s.notch) * .45; c = s.c
        if abs(s.outto - s.out) < .04: s.out = s.outto
        if abs(s.notchto - s.notch) < .04: s.notch = s.notchto
        a, b = s.line(); s.trail.append((s.x + s.f * a[0], a[1] - s.lift, s.x + s.f * b[0], b[1] - s.lift, c.t, s.smearing, s.y)); del s.trail[:-9]
        if s.cutting and len(s.trail) > 1:          # hits only what the blade goes through, between two frames too
            A, B = s.trail[-2], s.trail[-1]
            for f in list(c.foes):
                if f in s.done or f.hidden or abs(f.y - s.y) > (13 if s.flat else 10): continue
                for i in range(7):
                    q = [lerp(A[j], B[j], i / 6) for j in range(4)]
                    if any(abs(lerp(q[0], q[2], k / 9) - f.x) < f.w * .7 + WIDE[s.level] * .5 and -f.high * 2 - f.lift < lerp(q[1], q[3], k / 9) < 5 - f.lift for k in range(1, 10)): s.done.add(f); s.cutting(f); break
        s.breathe_()
    def cut(s, fn): s.cutting = fn; s.done = set()
    def breathe_(s):                                # what the weapon does by itself, by level
        c, t, L = s.c, s.c.t, s.level
        if s.hidden: return
        a, b = s.line(); inhand = s.mode == 'hand'
        if not inhand and s.out < .5: a, b = (-7, -9), (-13, -12)
        k = random.random(); x, y = lerp(a[0], b[0], k), lerp(a[1], b[1], k); X, U = s.x + s.f * x, max(1, -y + s.lift)
        if L == 1 and t % (9 if inhand or s.out > .5 else 22) == 0: c.bit(X, s.y + 1, U, random.uniform(-.2, .2), .1, .1, .1, 22, 'ouw', shape='flake', sway=.25, drag=.96, rest=12)
        if L == 2 and t % (8 if inhand or s.out > .5 else 20) == 0: k = random.uniform(.5, .95); c.bit(s.x + s.f * lerp(a[0], b[0], k), s.y + 1, max(1, -lerp(a[1], b[1], k)), 0, 0, 0, .16, 26, 'ipp', shape='chip', rest=20, bounce=0)
        if L == 3 and t % (4 if inhand or s.out > .5 else 9) == 0: smoke(c, X, s.y, U, random.uniform(3, 4.6) if inhand or s.out > .5 else 2.4)
        if L == 3 and t % 13 == 0 and (inhand or s.out > .5): c.rise_('Wyyb', X, s.y + 1, U, 1, 2, .5, 22, shape='shard')
    def sweep(s, sc, t):                            # the blade smears itself: the sickle its outer half went through, by level torn in its own way
        T = [q for q in s.trail if t - q[4] <= 5 and q[5]]
        if len(T) < 2 or t - T[-1][4] > 2 or s.hidden: return
        way = []; px = {}; L = s.level; tone = TONES[L]; old = max(0, t - T[-1][4])
        for A, B in zip(T, T[1:]): n = max(2, round(math.dist(A[2:4], B[2:4]) * .8)); way += [[lerp(A[j], B[j], i / n) for j in range(4)] for i in range(n)]
        N = len(way)
        if N < 7: return
        for i, (x0, y0, x1, y1) in enumerate(way):
            k = (i + 1) / N; m = math.dist((x0, y0), (x1, y1)) or 1; r0 = lerp(.97, {1: .62, 2: .5, 3: .36}[L], k ** .7) + old * .12; n = max(1, round(m * 1.6))
            for j in range(round(r0 * n), n + 1):
                r = j / n; z = (r - r0) / max(.05, 1 - r0); X, Y = round(lerp(x0, x1, r) - s.x), round(lerp(y0, y1, r))
                if soft(round(r * m) * 2 + 3, i // 5 if L != 2 else i // 11, 4) > .42 + k * 1.3: continue
                if Y <= 4: px[X, Y] = tone[min(len(tone) - 1, int((1 - k) * 2.2 + (1 - z) * 2 + old))] if L < 3 or z > .3 else 'k'
        sc.put(Cell(ink(px), True), s.x, s.y, shadow=False, z=.3)
def _all(fs, me):
    out = {}
    for g in fs: out.update(g(me) or {})
    return out
def smoke(c, x, y, up, r, life=20, z=.2): c.puff(x, y, up, r * .72, 'bnkk', round(life * .75), vu=.42, vx=random.uniform(-.25, .05), z=z, grow=1.5)
class Mob(Foe):
    """loose 0..3: what it strikes with hangs by a black thread and falls off; tar px of its legs that are black"""
    def __init__(s, c, x, y, big=False, dir='left', way=None, speed=.6): super().__init__(c, x, y, big, dir); s.loose = 0; s.sag = 0; s.sunk = 0; s.look = True; s.armless = False; s.tar = 0; s.way = way; s.speed = speed; s.swift = speed; s.stain = 0; s.arm = {}
    def part(s, q): return {p for p in q if (s.f * p[0] >= 4 and p[1] <= -18 if s.big else s.f * p[0] >= 9 and p[1] < -1 or 3 <= s.f * p[0] <= 9 and p[1] <= -13)}
    def cell(s):
        q = super().cell()
        if s.sunk: q = Cell({(x, y + round(s.sunk)): 'k' if y + s.sunk > -3 else v for (x, y), v in q.px.items() if y + s.sunk <= 0}, True)
        if s.turn or not (s.loose or s.armless or s.tar or s.stain): return q
        px = q.px; a = s.part(px); arm = {p: px[p] for p in a}; body = {p: v for p, v in px.items() if p not in a}; J = (s.f * 4, -20) if s.big else (s.f * 8, -10); s.arm = arm
        for p, v in list(body.items()):
            if v != 'k' and soft(p[0] + 7, p[1], s.big + 2) < s.stain * .17: body[p] = 'k' if soft(p[0] + 7, p[1], s.big + 2) < s.stain * .13 else 'n'
            if p[1] > -s.tar + 2 * soft(p[0], 0, 3): body[p] = 'k' if (p[0] + p[1]) % 5 or v == 'k' else 'n'
        for p in a:
            for d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if (p[0] + d[0], p[1] + d[1]) in body and s.loose: body[p[0] + d[0], p[1] + d[1]] = 'k'
        if s.armless: return Cell(body, q.glow)
        if s.loose:
            t = s.sag; w = 1.5 * math.sin(s.c.t * .23 + s.x) * t / 3; arm = moved(turned(arm, J, s.f * (t * (13 if s.big else 17) + w * 4)), s.f * t * .9, t * (1.8 if s.big else 1.3)); th = {}
            for i in range(round(t)): line(th, (J[0] - s.f * 1, J[1] - 2 + 2 * i), (J[0] + s.f * (2 + t), J[1] + t * 1.6 - 2 + 2 * i), 1, 'k')
            return Cell({**body, **arm, **th}, q.glow)
        return Cell({**body, **arm}, q.glow)
    def tick(s):
        s.sag += (s.loose - s.sag) * .3; s.speed = s.swift * (.35 if s.tar > 1 else 1) * (1 - .15 * s.loose); super().tick()
        if s.look and s.c.me and s.way is not None and s.stunned <= 0: s.dir = 'right' if s.c.me.x > s.x else 'left'
    def wreck(s, power=1.7, n=8, way=0):
        if s.hidden: return
        s.stunned = 0; s.held_ = False; shatter(s.c, s, n, power, None, 1.9, 20, 3, way); s.c.burst('ember', s.x, s.y, s.high, 9, 2.2, lift=1.5, life=18); s.c.burst('steel', s.x, s.y, s.high, 4, 2, lift=2.2, shape='shard', rest=14, streak=0, life=24); s.c.puff(s.x, s.y, s.high, 9, 'yybn', 22)
    def loosen(s, n=1):                             # another turn of the thread is black; at three it is gone
        if s.armless or s.hidden: return
        s.loose = min(3, s.loose + n); s.stain = s.loose; splash(s.c, s.x, s.y, s.high, 5 + 2 * n)
        if s.loose >= 3: s.c.go(after(7, s.shed()))
    def shed(s):
        if s.armless or s.hidden: return
        q = super().cell().px; a = s.part(q); J = (s.f * 4, -20) if s.big else (s.f * 8, -10); arm = turned({p: q[p] for p in a}, J, s.f * 50); mx = round(sum(x for x, _ in arm) / len(arm)); my = round(sum(y for _, y in arm) / len(arm)); s.armless = True; s.loose = 0; s.stunned = max(s.stunned, 12)
        s.c.pieces.append(Piece(ink({(x - mx, y - my): v for (x, y), v in arm.items() if v != 'k'}), s.x + mx, s.y + 3, -my, s.f * .9, .25, .6, .24, .06, 46)); splash(s.c, s.x + J[0], s.y, -J[1], 7); s.c.go(after(16, iter_(lambda: s.c.thud(s.x + mx + s.f * 6, s.y + 4, .8 if s.big else .4)))); yield
def iter_(fn): fn(); yield
def splash(c, x, y, up, n=7, way=None, power=1.7): c.burst('nkkk', x, y + 1, up, n, power, way, 360 if way is None else 90, lift=1.3, shape='chip', rest=6, life=18, bounce=0, streak=0); c.burst('kkkn', x, y + 1, up, round(n * .6), power * 1.3, way, 360 if way is None else 70, lift=1.2, rest=0, life=13, bounce=0, streak=5)
def jab(f, me, on=None, wind=7, far=22):            # a foe strikes at him, as the game's do: back, forward; it lands only when he is there
    d = 1 if me.x > f.x else -1; f.dir = 'right' if d > 0 else 'left'; f.held_ = True
    for i in range(wind): f.lean = -(.22 if f.big else .16) * f.f * ss((i + 1) / wind); f.shake = i > wind - 3; yield
    f.shake = 0; f.lean = .42 * f.f; f.vx = 0 if me.skew else 1.6 * d
    if not f.hidden and abs(me.x - f.x) < far + 6 * f.big and abs(me.y - f.y) < 11 and f.stunned <= 0 and not f.armless: me.struck(d, 1.5 if f.big else .9); on and on(f)
    yield; yield; yield
    for i in range(6): f.lean = .42 * f.f * (1 - ss((i + 1) / 6)); yield
    f.lean = 0; f.held_ = False
# what a hit looks like, by level: a rusty sliver, the slits of its teeth, a white break in the air
def wound(c, x, y, up, level, way=1, size=1.0, tilt=20, z=3):
    seed = random.randrange(99); a0 = math.radians(tilt)
    def d(k, sc):
        px = {}; g = (.6, 1.1, 1, .8, .55, .3)[k] * size
        if level < 3:
            for n in range(1 if level == 1 else 3):
                o = (n - (level > 1)) * 5 * size; L = (12 if level == 1 else 10 - 3 * abs(n - 1)) * g; W = (3.2 if level == 1 else 2.3) * (1 - k * .13)
                for i in range(-round(L * 2), round(L * 2) + 1):
                    u = i / 2; e = 1 - abs(u) / (L + .1); b = -2.5 * e
                    for j in range(-4, 5):
                        if abs(j) <= W * e / 2 + .15: px[round((math.cos(a0) * u - math.sin(a0) * (j + o + b)) * way), round(math.sin(a0) * u + math.cos(a0) * (j + o + b))] = ('W' if k < 3 and abs(j) < 1 else 's' if k < 4 else 'o') if level == 1 else 'W' if k < 2 else 'e' if k < 4 else 'i'
        else:
            for n, (a, l) in enumerate(((0, 1), (150, .8), (62, .55), (-55, .6), (205, .5), (-100, .4))):
                r = 0; A = math.radians(a + tilt); p = (0, 0); m = 0
                while r < 15 * l * size * min(1, .5 + k * .3):
                    b = A + (.75 if m % 2 else -.65) + noise2(n, m, seed) * .3; q = (p[0] + math.cos(b) * 4, p[1] + math.sin(b) * 4)
                    if r >= k * 3 * l - 3: line(px, (p[0] * way, p[1]), (q[0] * way, q[1]), max(1, 2.6 - r * .12 - k * .25), 'W' if k < 3 else 'y')
                    p = q; r += 3.2; m += 1
        sc.put(Cell(ink(px) if k < 4 else px, True), x, y + 3, lift=up + 3, shadow=False, z=z)
    fx(c, 6, d); c.burst(SPARK[level], x, y + 1, up, round((3 + 2 * level) * size), 2.2 + .3 * level, 0 if way > 0 else 180, 110, lift=1.3, life=13, streak=4)
    if level == 1: c.burst('ouw', x, y + 1, up, 4, 1.5, 0 if way > 0 else 180, 160, lift=1.3, shape='flake', life=20, rest=10)
    if level == 3: [smoke(c, x + random.uniform(-5, 5), y, up + random.uniform(-3, 4), 4 * size, 16) for _ in range(3)]
def scar(c, x, y, way, l, level, life=40, tilt=0, wait=0):       # where the blade went into the turf: a torn cut, its own by level, that closes again
    seed = random.randrange(99); T = {1: 'uwg', 2: 'pwg', 3: 'ykn'}[level]; W = {1: 1.1, 2: 1.7, 3: 2.6}[level]
    def d(k, sc):
        q = k / life; px = {}; n = l * min(1, .45 + k * .28)
        for i in range(round(n)):
            e = i / l; w = W * (.35 + math.sin(min(1, e * 1.1 + .08) * math.pi)) * (.6 + .8 * noise2(i // 2, seed)); m = (soft(i + seed, 0, seed) - .5) * 5 + e * tilt
            if soft(i + seed, 9, 5) < (q - .4) * 1.7: continue
            for v in range(-round(w) - 1, round(w) + 2):
                a = abs(v) / (w + .4); X, Y = round(way * i), round(m + v * .8)
                if a < .55: px[X, Y] = (('W' if k < 12 else 'y' if k < 24 else 'k') if a < .3 and (i // 3 + seed) % 4 else 'k') if level == 3 else 'k' if v <= 0 and level > 1 else T[1] if v > 0 or level > 1 else T[0]
                elif a <= 1.25: px.setdefault((X, Y), T[0] if v < 0 and (i // 2 + seed) % 3 == 0 and k < 26 and level < 3 else 'g')
        sc.flat(Cell(px, True), x, y)
    fx(c, life, d, wait)
def rests(level): return {1: P(near=(6, -6), i=0), 2: P(near=(4, -8), far=None), 3: P(near=(-5, -4), lean=.06)}[level]
ANG = {1: 21, 2: -152, 3: 173}
REST = {l: rests(l) for l in (1, 2, 3)}; DOWN = {1: (P(near=(-7, -5)), 70, .7), 2: (P(near=(-6, -8)), -62, 1), 3: (P(near=(-8, -4)), 172, 1)}
def armed(me, on=True): me.mode = 'hand' if on else 'back'; me.rest = REST[me.level] if on else P(); me.restang = ANG[me.level] if on else 0; me.ang = me.restang if on else me.ang
class Planted(Act):                                 # it stands in the grass by itself, on its pommel: ang -90 upright
    def __init__(s, c, me, x, y): super().__init__(c, {}, x, y, me.dir); s.me, s.ang = me, -95; c.acts.append(s)
    def draw(s, sc):
        if s.hidden: return
        m = s.me; G = GRIP[m.level][0]; a = math.radians(s.ang); q = moved(sword(m.level, s.ang, m.L, m.wet, s.c.t), math.cos(a) * G, math.sin(a) * G); q = {(m.f * x, y): v for (x, y), v in q.items() if y <= 2}; sc.flat(Cell({(x + a_, b): 'g' for x in range(0, 9) for a_, b in ((0, 1), (0, 2))}), s.x, s.y); sc.put(Cell(q, True), s.x, s.y, shadow=False, z=-.4)
def sheathe(me, stay=0, rise=9, on=None, back=0):   # its pommel in the grass behind him, a step ahead, and he lets himself fall back on it
    c = me.c; L = me.level; g = me.L
    yield from me.play(Key(P(sink=2, lean=-.12, head=(-1, 0), near=(-9, -4), feet=((-4, 0), (3, 0))), 7, 0, 'both', ang={1: -95, 2: -95, 3: 265}[L])); c.thud(me.x - 10 * me.f, me.y, .35); s = Planted(c, me, me.x - 9 * me.f, me.y + 1); me.mode = 'none'; w = g * .72 - 4 - back
    def fall():
        for i in range(6): s.ang = lerp(-95, -34, ss((i + 1) / 6)); yield
    c.go(fall()); yield from me.play(Key(P(sink=1, lean=.12, head=(0, 1), near=(-3, -2), feet=((-5, 0), (4, 0))), 6, w, 'both'))
    s.hidden = True; s.dead = True; me.mode = 'back'; me.mine = True; me.rest = P(); n = (g - SEAT[L]) / (me.step * .8); me.notch = me.notchto = n * .8; me.black = me.wet
    down = P(sink=3, lean=-.1, head=(-2, 1), near=(-7, -1), far=(4, -4), feet=((4, 0), (8, -1)), fall=-40)
    def inn():
        yield; me.notch = me.notchto = n * .45; yield; me.notch = me.notchto = 0
    c.go(inn()); yield from me.play(Key(down, 4, -3, 'into')); me.notch = me.notchto = 0; me.black = 1; c.thud(me.x - 12 * me.f, me.y, .5 + .2 * L); splash(c, me.x - 5 * me.f, me.y, 8, 4 + 2 * L, 180 if me.f > 0 else 0); on and on(); yield from me.play(Key(down, 2 + stay))
    if rise: yield from me.play(Key(P(sink=2, lean=.2, head=(1, 1), near=(-3, -2), feet=((-3, 0), (4, 0))), rise * 2 // 3, 5, 'both'), Key(P(), rise // 3 + 1, how='both')); me.mine = False; me.black = 0
GRAB = P(sink=1, lean=.16, head=(1, 1), near=(-10, -13), far=(2, -3), feet=((-4, 0), (4, 0)))
def draw(me, wet=1, n=5):                           # a hand over the shoulder, his whole weight ahead, and it comes out black
    c = me.c; me.mine = True; me.black = wet; yield from me.play(Key(GRAB, n, 0, 'both')); me.mode = 'hand'; me.wet = wet; me.ang = 26; me.seen = 99; splash(c, me.x - 8 * me.f, me.y, 10, 5, 180 if me.f > 0 else 0)
    yield from me.play(Key(P(sink=1, lean=.3, head=(1, 1), near=(-7, -18), far=(3, -4), feet=((-6, 0), (5, 0))), 3, 3, 'into', ang=100, smear=False)); me.mine = False
def arms(level):
    c = Stage(); me = Him(c, 80, 64, level); armed(me); W0 = me.wet = {1: .3, 2: .18, 3: .3}[level]; me.p = me.rest
    def script():
        yield from me.stand(14 if level < 3 else 10); H = dict(near=me.rest.near)
        yield from me.go(14, hold=H); me.dir = 'down'; r, a, f = DOWN[level]; me.p = me.rest = r; me.ang = a; me.fore = f; yield from me.stand(11); me.rest = REST[level]; me.ang = ANG[level]; me.fore = 1; me.dir = 'right'; me.p = me.rest; yield from me.stand(1); yield from sheathe(me); yield from me.stand(8)
        yield from draw(me, 1); armed_ = REST[level]; me.rest = armed_; me.restang = ANG[level]; yield from me.play(Key(REST[level], 7, how='out', ang=ANG[level] if level == 1 else ANG[level] + (360 if level == 2 else 0))); me.ang = ANG[level]
        x = 80 - me.x; c.go(drag(me, 14)); yield from me.go(x, run=True, hold=H); yield from me.settle(4); yield from me.stand(8); me.dir = 'right'; me.wet = W0; yield from me.stand(6)
    def drag(m, n):
        for i in range(n):
            if level == 3 and i % 3 == 0: scar(c, m.x - 26 * m.f, m.y + 1, m.f, 9, 3, 30); c.burst('turf', m.x - 28 * m.f, m.y, 1, 2, 1.4, 180 if m.f > 0 else 0, 80, lift=1.2, shape='leaf', rest=10, glow=False)
            yield
    g = script(); return film(c, g)
def film(c, g, *more):
    end = []
    def whole(): yield from g; end.append(len(c.sc.frames) + 1)
    c.run(whole(), *more, n=330); c.sc._close(); return c.sc.frames[:end[0] if end else 330]

# a Driven Through ---------------------------------------------------------------------------------------------------------------------------------------------------
def driven(me, n=1):                                # a blow on him: the point goes one step further out at his chest, wet and black, then it is iron
    def on(f=None): me.outto = min(me.max, me.outto + n); me.hot = 26; x, y, u = me.world((6 + me.outto * me.step, -5)); splash(me.c, x, me.y, 6, 3 + me.level, 0 if me.f > 0 else 180); me.c.burst(SPARK[me.level], x, me.y + 1, 7, 3 + me.level, 1.8, 0 if me.f > 0 else 180, 70, lift=.8, life=10, streak=4)
    return on
def stab(me, vx=2.2, up=1.2, size=1.0, kill=False, stun=16, tilt=10):
    def on(f):
        w = me.f; wound(me.c, f.x - 3 * w, f.y, f.high * .8 + f.lift, me.level, w, size, tilt)
        if kill and not f.big: f.wreck(1.8, 9, w * .8)
        else: f.hit(vx * w, 0, up, stun, scrap=False)
    return on
DRAWN = P(sink=2, lean=-.2, head=(1, 1), tilt=8, near=(-6, -3), far=(-2, -3), feet=((-4, 0), (2, 0)))
CHEST = P(sink=2, lean=.06, head=(-2, 0), tilt=-8, near=(-8, -4), far=(-6, -6), feet=((-8, 0), (6, 0)))
RIP = P(sink=2, lean=-.12, head=(-2, 0), tilt=-8, near=(-7, -3), far=(-5, -4), feet=((-4, 0), (6, -1)), fall=-24)
LOW = P(sink=3, lean=.2, head=(1, 2), tilt=16, near=(-2, -1), far=(4, -1), feet=((-7, 0), (4, 0)))
def chest(me, fn, go=9, wind=7): yield from me.play(Key(DRAWN, wind, -2, 'both')); me.cut(fn); yield from me.play(Key(CHEST, 3, go, 'into', smear=True), Key(CHEST, 4)); me.cut(None)
def rip(me, fn): me.cut(fn); yield from me.play(Key(LOW, 5, 2, 'both'), Key(RIP, 3, 2, 'snap', smear=True), Key(RIP, 5)); me.cut(None)
def heave(me, fn):                                   # all of him goes over with it, and is caught at the last by a hand in the grass
    c = me.c; yield from me.play(Key(P(sink=2, lean=-.1, head=(-1, 0), near=(-7, -3), far=(-4, -4), feet=((-3, 0), (5, -1)), fall=-20), 7, -2, 'both')); me.cut(fn); d = P(sink=3, lean=.22, head=(1, 2), tilt=16, near=(6, 0), far=(8, -1), feet=((-9, 0), (4, 0)), fall=9)
    me.dug = True; yield from me.play(Key(d, 3, 15, 'into', smear=True)); c.thud(me.x + 8 * me.f, me.y, .8); scar(c, me.x + 14 * me.f, me.y + 1, me.f, me.tip() - 4, me.level); yield from me.play(Key(d, 5)); me.cut(None); me.dug = False
def lean_on(me, far, take, x=None):                  # what hangs on the point goes with him; the next one too
    c = me.c; got = []; me.skew = True; x1 = me.x + far * me.f; n = 0; v = 0
    while (x1 - me.x) * me.f > 0:
        n += 1; w = (n / 13) % 1; v = min(1.15, v + .12) * (1 - .08 * len(got)); step = v * (.55 + .7 * math.sin(math.pi * w)); me.x += step * me.f; me.calm = False; a = math.sin(w * math.tau); me.p = P(sink=2 + .6 * abs(a), lean=.26, head=(-1, 1 + .5 * a), tilt=6, near=(-7, -3 + a), far=(-4, -4), feet=((-7 + 7 * w, -.8 * (w < .5)), (6 - 8 * w, 0))); yield
        for f in c.foes:
            if f not in got and not f.hidden and len(got) < take and abs(f.y - me.y) < 9 and 0 < (f.x - me.x) * me.f < me.tip() + 7: got.append(f); f.grip = True; f.stunned = 99; wound(c, f.x, f.y, f.high * .8, me.level, me.f, .8); f.vx = 0; f.y = lerp(f.y, me.y, .5)
        for i, f in enumerate(got):
            to = me.x + me.f * max(13 + 13 * (len(got) - 1 - i), me.tip() - 3 - 13 * i); f.x += max(-3, min(3, to - f.x)); f.lean = -.12 * me.f + .06 * math.sin(n * .8 + i); f.stunned = 99
            if n % 5 == i: c.burst('turf', f.x + 4 * me.f, f.y, 0, 2, 1.1, 0 if me.f > 0 else 180, 60, lift=.9, shape='leaf', rest=8, glow=False); c.dust(f.x - 6 * me.f, f.y, 3, -me.f)
    me.got = got
def shrug(me, up=1.6, vx=3, kill=True):               # and he heaves them off
    c = me.c; yield from me.play(Key(LOW, 5, 0, 'both')); me.skew = False
    for i, f in enumerate(me.got): f.grip = None; f.lean = 0; wound(c, f.x, f.y, 10, me.level, me.f, 1.1, -30); f.hit((vx - .7 * i) * me.f, (i - .5) * .8, up + .5 * i, 30, scrap=False); c.go(after(15 + 2 * i, iter_(lambda f=f: f.wreck(1.5, 9) if kill and not f.big else None)))
    yield from me.play(Key(RIP, 3, 4, 'snap', smear=True), Key(RIP, 5)); me.got = []
def haul(me, fn, to):                                # a hand over his shoulder on the grip, and he hauls it through himself
    c = me.c; me.mine = True; me.notchto = 1.2; yield from me.play(Key(GRAB, 8, -2, 'both')); L = me.level; keep = me.outto; me.notch = me.notchto = 0; me.cut(fn); me.hot = 22; me.outto = me.out = to; a = P(sink=2, lean=.04, head=(-1, 0), tilt=-6, near=(-7, -8), far=(-4, -5), feet=((-6, 0), (5, 0)), fall=0 if L < 2 else -5)
    yield from me.play(Key(a, 2, 5, 'snap', smear=True)); x, y, u = me.world((me.tip(), 0)); splash(c, x, me.y, 7, 4 + 2 * L, 0 if me.f > 0 else 180, 2.4); c.jolt = 2 + L; yield from me.play(Key(a, 4))
    if L > 1: yield from me.play(Key(RIP if L == 3 else P(**{**vars(RIP), 'fall': -14}), 3, 0, 'snap', smear=True), Key(RIP if L == 3 else P(**{**vars(RIP), 'fall': -14}), 3))
    me.cut(None); me.outto = min(me.max, keep + 1); yield from me.play(Key(LOW, 5, 0, 'both'), Key(LOW, 3 + L)); me.mine = False
def topple(me, fn, stages, per=11, lie=10):                  # he leans back till the hilt props him, the blade stands up out of him, and he falls on it like a felled tree
    c = me.c; L = me.level; keys.press('heavy', stages); me.mine = True; c.go(ramp(me, 'bend_', -20, per * stages))
    for i in range(stages):
        q = (-16, -28, -39)[i + 3 - stages if stages < 3 else i]; yield from me.play(Key(P(sink=2, lean=-.04, head=(-1 - i * .5, 0), near=(-6, -2), far=(3, -2), feet=((3, 0), (6, -1)), fall=q), per, -1, 'both')); keys.stage(i + 1); me.bent = q; c.thud(me.x - 12 * me.f, me.y, .35) if q < -30 else None; me.hot = 14
        if L == 3: c.burst('WWyb', me.x + me.f * 8, me.y + 1, 26, 5, 1.2, None, 360, lift=1.4, life=14, streak=4)
        yield from me.play(Key(me.p, 3))
    me.tremble = 1; yield from me.play(Key(me.p, 4)); me.tremble = 0; keys.let('heavy'); me.cut(fn); me.dug = True; n = me.tip(); c.go(ramp(me, 'bend_', 0, 3)); yield from me.play(Key(P(sink=2, lean=0, head=(-1, 0), near=(-7, -4), far=(-5, -5), feet=((0, 0), (3, 0)), fall=8), 4, 3, 'into', smear=True))
    X = me.x + 6 * me.f; c.jolt = 5 + L; far = n + 6; scar(c, X, me.y + 1, me.f, far, L, 52); c.thud(X + me.f * far * .5, me.y, .9)
    if L == 2: scar(c, X + 12 * me.f, me.y - 3, me.f, far - 8, 2, 44, -7, 2); scar(c, X + 12 * me.f, me.y + 5, me.f, far - 8, 2, 44, 7, 2)
    if L == 3: chasm(c, X, me.y + 2, me.f, far + 34)
    yield from me.play(Key(P(sink=2, near=(-6, -6), far=(-4, -7), feet=((0, 0), (3, 0)), fall=30), 2, 1, 'line')); flat = P(sink=1, near=(-7, -7), far=(5, -12), feet=((0, 0), (3, 0)), fall=84); me.cut(None); me.outto = 0; me.notchto = n / me.step * .9
    yield from me.play(Key(flat, 4, 0, 'into')); c.thud(me.x + 12 * me.f, me.y, 1.1); c.jolt = 6; splash(c, me.x + 6 * me.f, me.y, 8, 6 + 3 * L, None, 2.2); yield from me.play(Key(flat, lie)); keys.say('IT IS SPENT, AND HE IS SLOW TO GET UP') if stages != 9 else None; me.dug = False
    yield from me.play(Key(P(sink=3, lean=.2, head=(1, 2), near=(6, -1), far=(8, -3), feet=((-3, 0), (4, 0)), fall=34), 9, 3, 'both')); me.notchto = 0; yield from me.play(Key(LOW, 6, 2, 'both')); me.mine = False; yield from me.settle(7)
def chasm(c, x, y, way, l, life=54):                 # level 3: the cut runs on from him, the turf stands open, cold light in it
    seed = random.randrange(99); pts = [(0, 0)]
    while pts[-1][0] < l: i = len(pts); pts.append((pts[-1][0] + 3 + 11 * noise2(i, seed) ** 1.5, max(-5, min(5, pts[-1][1] + 7 * (noise2(i, seed, 2) - .5)))))
    def d(k, sc):
        q = ss((k - life * .55) / (life * .45)); n = l * min(1, .3 + k * .14); px = {}
        for a, b in zip(pts, pts[1:]):
            for i in range(round(b[0] - a[0]) + 1):
                X = a[0] + i; e = X / l; m = lerp(a[1], b[1], i / max(1, b[0] - a[0])); w = (4.6 * (1 - e) ** .6 + .6) * (.7 + .6 * noise2(int(X) // 2, seed)) * (1 - q)
                if X > n or w < .5: continue
                for v in range(-round(w) - 1, round(w) + 2):
                    P_ = (round(way * X), round(m + v * .7)); up_ = v + w
                    if abs(v) <= w: px[P_] = 'u' if up_ < 1.2 else 'w' if up_ < 2.4 else ('W' if k < 16 else 'y' if k < 32 else 'n') if abs(v) < .9 and w > 1.4 else 'k'
                    else: px.setdefault(P_, 'g')
        sc.flat(Cell(px, True), x, y)
    fx(c, life, d)
    for i in range(7): X = x + way * l * (i + .5) / 7; fx(c, 1, lambda k, sc, X=X, i=i: (c.burst('dirt', X, y, 1, 4, 1.4, None, 360, lift=2.6 - .2 * i, shape='chip', rest=14, glow=False), c.burst('WWyb', X, y, 2, 3, 1, None, 360, lift=2.4, life=14, streak=5)), 1 + i)
def ramp(o, name, to, n):
    a = getattr(o, name)
    for i in range(n): setattr(o, name, lerp(a, to, ss((i + 1) / n))); yield
def approach(me, f, gap=None, run=False):            # as near as his reach asks for
    g = (me.tip() + 8 if gap is None else gap); d = (f.x - me.x) * me.f - g
    if d > 2: keys.stick(me.f); yield from me.go(d * me.f, run=run); keys.stick()
def home(me, x, dir='right', run=True, end=14):
    if abs(me.x - x) > 3: yield from me.go(x - me.x, run=run and abs(me.x - x) > 14)
    me.dir = dir; yield from me.settle(5); yield from me.stand(end)
def beside(me, side, d=17, dy=0): return lambda: (me.x + side * d, me.y + dy)
def a_light(L):
    c = Stage(); X = {1: 62, 2: 66, 3: 60}[L]; me = Him(c, X, 62, L); A = Mob(c, X - 34, 62, dir='right'); B = Mob(c, 152, 60); D = Mob(c, 170, 65) if L > 1 else None; E_ = Mob(c, 186, 60) if L > 2 else None; on = driven(me); A.way = beside(me, -1, 17); B.way = (X + 47, 61)
    if D: D.way = (X + 68, 64)
    if E_: E_.way = (X + 86, 60)
    def go():
        keys.say('EVERY BLOW DRIVES THE SWORD FURTHER OUT'); yield from me.stand(12)
        for _ in range(L): c.go(jab(A, me, on)); yield from me.stand((16, 12, 10)[L - 1])
        A.way = beside(me, -1, me.max * 3 + 14); yield from me.stand(5); me.dir = 'left'; keys.stick(-1); yield from me.stand(6); keys.stick(); A.way = (A.x, 62); keys.say('LIGHT: CHEST FIRST, INTO THEM'); keys.tap('light'); yield from chest(me, stab(me, 1, 0), max(4, me.x - A.x - me.tip() - 2)); keys.tap('light')
        if L == 1: yield from chest(me, stab(me, 1.4, 1.5, 1.2, kill=True), max(5, me.x - A.x - me.tip()), 7)
        else: yield from rip(me, stab(me, .2, 4.4, 1.2, kill=L == 2)) 
        if L == 3: keys.tap('light'); keys.say('THE THIRD: ALL HIS WEIGHT GOES OVER'); A.vu = min(A.vu, -2); yield from heave(me, stab(me, 1, 1, 1.3, kill=True))
        yield from me.settle(5); me.dir = 'right'; yield from me.stand(3); keys.say('LIGHT HELD: LEANS ON THEM AND WALKS ON')
        for i, f in enumerate(q for q in (B, D, E_) if q): f.speed = f.swift = 1.2; f.way = (X + 26 + 17 * i, 61 + 2 * (i % 2))
        keys.press('light'); keys.stick(1); yield from lean_on(me, X + (30, 32, 32)[L - 1] - me.x, L); keys.let('light'); keys.stick(); yield from shrug(me); keys.say('LEFT ALONE, IT SINKS BACK INTO HIM'); yield from me.settle(5); me.outto = 0; yield from home(me, X, end=(10, 10, 6)[L - 1])
    return film(c, go())
def a_heavy(L):
    c = Stage(); X = {1: 72, 2: 72, 3: 58}[L]; me = Him(c, X, 62, L); A = Mob(c, X - 30, 62, dir='right'); B = Mob(c, X + 60, 61); D = Mob(c, 172, 64) if L > 1 else None; E_ = Mob(c, 184, 59) if L > 2 else None; on = driven(me); A.way = beside(me, -1, 17); B.way = (X + (24, 34, 44)[L - 1], 61)
    if D: D.way = (X + (0, 52, 63)[L - 1], 65)
    if E_: E_.way = (X + 82, 59)
    def go():
        keys.say('BLOWS HAVE DRIVEN IT OUT'); yield from me.stand((16, 14, 8)[L - 1]); c.go(jab(A, me, on)); yield from me.stand(12); c.go(jab(A, me, on)); yield from me.stand(12)
        if L > 2: c.go(jab(A, me, on)); yield from me.stand(12)
        A.way = beside(me, -1, 34); keys.say('HEAVY: HAULS IT THROUGH HIMSELF, A STEP MORE'); keys.tap('heavy'); yield from haul(me, stab(me, .9, 1.6 + 1.3 * (L > 1), 1.2, stun=36), (3.6, 5.6, 7)[L - 1]); yield from me.settle(5); yield from me.stand(6)
        if L == 1: keys.stick(1); yield from me.go(max(2, B.x - me.x - 24)); keys.stick()
        keys.say('HEAVY HELD: LEANS BACK, THEN FALLS ON IT'); 
        for f in (B, D, E_): 
            if f: f.stunned = 0; f.speed = f.swift = .9
        T = me.x + me.tip(); B.way = (T - (6, 13, 17)[L - 1], 61)
        if D: D.way = (T + (0, 4, 0)[L - 1], 65)
        if E_: E_.way = (T + 17, 60)
        yield from topple(me, stab(me, 0, 0, 1.5, kill=True), L)
        yield from home(me, X, end=3); c.go(leave(A)); yield from me.stand(12)
    return film(c, go())
def leave(f): f.look = False; f.stunned = 0; f.held_ = False; f.way = (-30 if f.x < 88 else 206, f.y); f.speed = f.swift = 1.1; yield
def a_big(L):
    c = Stage(); X = 56; me = Him(c, X, 62, L); G = Mob(c, X + 44, 62, True); on = driven(me); G.way = beside(me, 1, 25)
    def go():
        keys.say('THE BIG ONE STRIKES: THE SWORD GROWS'); yield from me.stand(5); yield from jab(G, me, on, 9, 34); yield from me.stand(2); yield from jab(G, me, on, 9, 34); G.way = None
        keys.say('LIGHT: IT STICKS IN IT'); keys.tap('light'); G.held_ = True; me.go_ = 1; yield from chest(me, stab(me, .6, 0, 1.3, stun=5), max(3, G.x - me.x - 19)); me.skew = True; G.way = None; yield from me.play(Key(LOW, 5, 0, 'both'))
        keys.say('EACH BLOW IT GIVES HIM DRIVES IT DEEPER')
        def deeper(f): on(f); G.x = max(G.x, me.x + 19); wound(c, G.x + 13, G.y, 13, L, 1, 1); wound(c, G.x - 7, G.y, 11, L, -1, .7); G.stain += .8; G.stunned = 4
        for _ in range(2): yield from jab(G, me, deeper, 8, 40); G.held_ = True; yield from me.play(Key(LOW, 2, 0, 'both'))
        keys.say('LIGHT HELD: LEANS IN, IT HAS TO GO BACK'); keys.press('light'); keys.stick(1)
        for i in range(22):
            w = (i / 15) % 1; v = .5 + .4 * math.sin(math.pi * w); me.x += v; G.x += v; G.lean = -.16; me.p = P(sink=3, lean=.26, head=(0, 1), tilt=8, near=(4, -8), far=(6, -8), feet=((-7 + 7 * w, 0), (5 - 7 * w, 0)))
            if i % 6 == 0: c.dust(G.x + 6, G.y, 4, 1); c.burst('turf', G.x + 6, G.y, 0, 3, 1.3, 0, 60, lift=1, shape='leaf', rest=8, glow=False)
            yield
        keys.let('light'); keys.stick(); keys.say('HEAVY HELD: FALLS WITH IT, THROUGH IT'); me.skew = False; yield from me.play(Key(RIP, 5, -7, 'both')); G.lean = 0; G.stunned = 60
        yield from topple(me, stab(me, 0, 0, 1.6), L, 6, 7)
    def all_():
        yield from go(); yield from home(me, X, end=6)
    g = all_()
    def watch():
        while not (G.stunned > 0 and me.dug): yield
        yield from wait(3); G.stain = 3; halves(c, G, .5, 1, 20, 'W', 22); c.jolt = 6
    return film(c, g, watch())
# b His Own Sheath -------------------------------------------------------------------------------------------------------------------------------------------------
def wipe(me, n=1, vx=.8, up=0, share=None, size=1.0, tilt=30, kill=False):      # what it strikes it leaves its black on
    def on(f):
        w = me.f * (1 if (f.x - me.x) * me.f >= 0 else -1); wet = me.wet > .06; wound(me.c, f.x - 3 * w, f.y, f.high + f.lift, me.level, w, size * (.8 if me.level == 3 else 1), tilt); f.hit(vx * w, 0, up, 20 if not f.big else 10, scrap=False)
        if wet: f.loosen(n)
        me.wet = max(0, me.wet - (share if share is not None else 1 / me.max))
        if kill and f.armless: f.wreck(1.6, 8, w * .8)
    return on
def up_(L): return P(sink=1, lean=-.16, head=(-1, 0), near=(-5, -18), far=(-2, -17), feet=((-4, 0), (3, 0)))
def fallen(L): return P(sink=3, lean=.32, head=(1, 2), tilt=8, near=(8, -5), far=(7, -4), feet=((-7, 0), (5, 0)))
def base_(me): a = me.ang; me.ang = {2: -152}.get(me.level, a) if False else (a + 180) % 360 - 180
def drop_cut(me, fn, go=8, wind=8, mark=True):        # over his head and down with all he weighs
    L = me.level; c = me.c; base_(me); me.ang = me.ang - 360 if me.ang > 40 else me.ang; keep = me.mode; yield from me.play(Key(up_(L), wind, -2, 'both', ang=-128 - 6 * L)); yield from me.play(Key(up_(L), 2, ang=-134 - 7 * L)); me.cut(fn); f = fallen(L)
    yield from me.play(Key(f, 3, go, 'into', ang=12, smear=True)); c.thud(me.x + (8 + me.L * .7) * me.f, me.y, .4 + .2 * L); scar(c, me.x + 12 * me.f, me.y + 1, me.f, me.L - 2, L) if mark else None; yield from me.play(Key(f, 4)); me.cut(None)
def drag_cut(me, fn, go=6):                          # it lies behind him; he turns his hips and it comes round low over the grass
    L = me.level; c = me.c; base_(me); a = P(sink=3, lean=.1, head=(0, 1), near=(-8, -3), far=(-2, -4), feet=((3, 0), (-3, 0))); yield from me.play(Key(a, 8, 2, 'both', ang=165)); me.flat = True; me.cut(fn); b = P(sink=3, lean=-.06, head=(-1, 1), near=(8, -6), far=(5, -6), feet=((-5, 0), (6, 0)))
    for i in range(3): X = me.x + me.f * (-14 + 13 * i); c.burst('turf', X, me.y + 5, 1, 3, 1.6, 0 if me.f > 0 else 180, 70, lift=1.3, shape='leaf', rest=8, glow=False)
    yield from me.play(Key(b, 5, go, 'into', ang=-24, smear=True), Key(b, 3, ang=-30)); me.cut(None); me.flat = False; scar(c, me.x - 4 * me.f, me.y + 7, me.f, me.L, L, 34, -3)
def run_through(me, fn, go=16):                      # level 3: it goes on ahead, he hangs on it
    c = me.c; yield from me.play(Key(P(sink=2, lean=-.16, head=(-1, 1), near=(-8, -7), far=(-3, -7), feet=((-4, 0), (3, 0))), 8, -3, 'both', ang=-3)); me.cut(fn); d = P(sink=3, lean=.36, head=(1, 2), tilt=8, near=(9, -8), far=(8, -7), feet=((-9, 0), (5, 0))); yield from me.play(Key(d, 3, go, 'into', ang=3, smear=True)); c.jolt = 6; yield from me.play(Key(d, 5)); me.cut(None)
def strop(me, foes, n=20):                           # light held: the flat laid on them and drawn home, slow: all that is on it comes off
    c = me.c; w0 = me.wet; h = P(sink=2, lean=.24, head=(1, 1), near=(9, -8), far=(6, -8), feet=((-5, 0), (6, 0))); base_(me); yield from me.play(Key(h, 6, 2, 'both', ang=0)); e = P(sink=2, lean=-.2, head=(-1, 0), near=(-8, -9), far=(-3, -8), feet=((-4, 0), (4, 0)))
    for f in foes: f.stunned = n + 12; f.held_ = True
    def rub():
        for i in range(n):
            me.wet = w0 * (1 - (i + 1) / n)
            for j, f in enumerate(foes):
                if i % 4 == j: splash(c, f.x, f.y, f.high + 1, 2, 90, 1); f.shake = i > n - 6
                if i in (n // 3, 2 * n // 3): f.loosen(1)
            yield
        for f in foes: f.shake = 0; f.loosen(3); f.held_ = False
    c.go(rub()); yield from me.play(Key(e, n, -3, 'both', ang=-6))
def crescent(c, x, y, up, way, r, level):            # the black that flies off a blade drawn too fast: one torn sickle going on along the grass
    seed = random.randrange(99)
    def d(k, sc):
        px = {}; R = r * (.8 + .035 * k); W = (3 + 1.6 * level) * (1 - k / 11)
        for i in range(-60, 61):
            a = i / 60 * 1.15; e = 1 - abs(i / 60) ** 2.2
            for j in range(round(W * 2)):
                d_ = R - j / 2 * e; X, Y = round(way * (math.cos(a) * d_ - R * .55)), round(math.sin(a) * d_ * .8)
                if soft(X + seed, Y, seed) > (k - 3) * .13 and j / 2 <= W * e: px[X, Y] = ('W' if k < 5 else 'y') if j < 2 and level == 3 else 'n' if j < 2 else 'k'
        sc.put(Cell(ink(px), True), x + way * k * 2.6, y + 3, lift=up, shadow=False, z=2)
    fx(c, 11, d)
def round_cut(me, fn):                               # heavy held: the draw goes all the way round him, and turns him with it
    c = me.c; L = me.level; me.mode = 'hand'; me.mine = False; me.seen = None; me.flat = True; me.cut(fn); a = P(sink=3, lean=.1, head=(1, 1), near=(-8, -7), far=(-4, -7), feet=((-5, 0), (4, 0))); b = P(sink=3, lean=.12, head=(0, 1), near=(8, -7), far=(6, -7), feet=((-6, 0), (5, 0)))
    me.ang = 190; f0 = me.dir; yield from me.play(Key(a, 2, 0, 'line', ang=165, smear=True), Key(b, 4, 3, 'line', ang=0, smear=True)); me.dir = 'left' if f0 == 'right' else 'right'; me.p = a; me.ang = 180; me.done = {f for f in me.done if (f.x - me.x) * me.f < 0}
    yield from me.play(Key(P(sink=3, lean=.1, head=(0, 1), near=(4, -9), far=(3, -8), feet=((3, 0), (-4, 0))), 4, 0, 'line', ang=0 if L > 1 else 40, smear=True)); me.cut(None); c.jolt = 4 + L
    for i, q in enumerate((0, 180)): scar(c, me.x + (12 if q == 0 else -12), me.y + 7 - 2 * i, 1 if q == 0 else -1, me.L - 6, L, 44, -6)
    me.dir = f0; me.p = P(sink=3, lean=.12, head=(0, 1), near=(-8, -4), far=(-3, -4), feet=((-6, 0), (5, 0))); me.ang = 172; me.flat = False; yield from me.play(Key(P(sink=3, lean=.25, head=(1, 2), near=(-7, -3), far=(5, -1), feet=((-7, 0), (5, 0))), 9, 4, 'out', ang=170))
def tap_b(me, fn, reach_=0):                          # heavy: back into him and out again, black
    c = me.c; L = me.level; yield from sheathe(me, stay=2, rise=0); yield from me.play(Key(GRAB, 7, 5, 'both')); me.mode = 'hand'; me.wet = 1; me.ang = 26 - 360; splash(c, me.x - 9 * me.f, me.y, 12, 6, 180 if me.f > 0 else 0)
    def on(f): fn(f)
    yield from me.play(Key(P(sink=1, lean=.1, near=(-6, -19), far=(-2, -17), feet=((-5, 0), (4, 0))), 3, 2, 'into', ang=-140)); me.cut(on); me.mine = False; f = fallen(L); yield from me.play(Key(f, 3, 9, 'into', ang=10, smear=True)); c.thud(me.x + 24 * me.f, me.y, .5 + .2 * L); scar(c, me.x + 12 * me.f, me.y + 1, me.f, me.L, L)
    if L > 1: crescent(c, me.x + (me.L + 4) * me.f, me.y, 8, me.f, 13 + 3 * L, L); c.go(wave(me, fn, 12 + 10 * L))
    yield from me.play(Key(f, 5)); me.cut(None); me.rest = REST[L]; me.restang = ANG[L]
def wave(me, fn, l):                                  # the sickle strikes what it meets on its way, once
    x = me.x + me.f * me.L; y = me.y; w = me.f; keep = me.wet
    for k in range(9):
        x += 2.8 * w
        for f in list(me.c.foes):
            if f not in me.done and not f.hidden and abs(f.x - x) < 9 and abs(f.y - y) < 10: me.done.add(f); fn(f)
        yield
def held_b(me, stages, fn, per=11):                  # he sits on it, turns it in the wound, it drinks
    c = me.c; L = me.level; keys.press('heavy', stages); yield from sheathe(me, rise=0); d = me.p; sit = P(sink=4, lean=-.06, head=(-1, 2), tilt=10, near=(-8, -10), far=(2, -2), feet=((4, 0), (8, 0)), fall=-30)
    for i in range(stages):
        me.L = LEN[L] * (1 + .14 * (i + 1)); yield from me.play(Key(sit, per - 5, 0, 'both')); me.sheer = 16; splash(c, me.x - 9 * me.f, me.y, 9, 4 + 2 * i); c.thud(me.x - 14 * me.f, me.y, .3); [smoke(c, me.x - 8 * me.f + random.uniform(-4, 4), me.y, 12, 5, 24) for _ in range(1 + L)]; keys.stage(i + 1); me.tremble = 1; yield from me.play(Key(P(**{**vars(sit), 'head': (0, 0), 'tilt': -10}), 5)); me.sheer = -8 * (i % 2); me.tremble = 0
    keys.let('heavy'); me.sheer = 0; yield from me.play(Key(GRAB, 5, 3, 'both')); me.wet = 1; yield from round_cut(me, fn); me.rest = REST[L]; me.restang = ANG[L]
def carry(me, dx, run=False): keys.stick(sgn(dx)); yield from me.go(dx, run=run, hold=dict(near=REST[me.level].near)); keys.stick()
def ready(me, n=6): me.rest = REST[me.level]; me.restang = ANG[me.level]; a = (me.ang + 180) % 360 - 180; me.ang = a if abs(a - me.restang) <= 180 else a - 360 * sgn(a); yield from me.settle(n)
def start_b(L, X, seed=5): c = Stage(seed=seed); me = Him(c, X, 62, L); armed(me); me.p = me.rest; return c, me
def b_light(L):
    c, me = start_b(L, 58); me.wet = 1; W = wipe(me); A = Mob(c, 58 + (40, 48, 56)[L - 1], 62); B = Mob(c, 160, 65) if L > 1 else None; D = Mob(c, 180, 59) if L > 2 else None; A.way = lambda: (me.x + me.L + 9, 62); B and setattr(B, 'way', lambda: (max(me.x + me.L + 24, A.x + 18), 65)); D and setattr(D, 'way', (150, 59)); reach_ = me.L * .72 + 14
    def go():
        keys.say('OUT OF HIS BACK THE BLADE COMES BLACK'); yield from me.stand(12); yield from carry(me, max(3, A.x - me.x - reach_)); keys.say('EACH CUT WIPES SOME OFF: AN ARM HANGS LOOSE'); keys.tap('light'); yield from drop_cut(me, W, 6); keys.tap('light'); A.stunned = 30; yield from drag_cut(me, W, max(4, A.x - me.x - me.L * .7 - 4))
        if L > 1: A.stunned = 30; keys.tap('light'); yield from (drop_cut(me, W, max(4, A.x - me.x - reach_ + 6)) if L == 2 else run_through(me, wipe(me, 1, 1.6), max(8, A.x - me.x - me.L + 4)))
        else: keys.tap('light'); A.stunned = 30; yield from drop_cut(me, W, max(4, A.x - me.x - reach_ + 6), 6)
        keys.say('THREE, AND IT FALLS OFF: IT CAN NOT STRIKE'); yield from ready(me); c.go(leave(A)); yield from me.stand(6)
        F = [B] if L == 2 else [B, D] if L == 3 else [A]; me.wet = max(me.wet, .4)
        if L == 1: B1 = Mob(c, 172, 62); B1.speed = B1.swift = 1.1; B1.way = lambda: (me.x + 28, 62); F = [B1]
        keys.say('LIGHT HELD: DRAWS THE FLAT ALONG THEM')
        for i, f in enumerate(F): f.speed = f.swift = 1.3; f.way = lambda i=i: (me.x + 24 + 15 * i, 62 + 3 * i)
        yield from me.stand((24, 12, 8)[L - 1]); keys.press('light'); yield from strop(me, F, (22, 22, 20)[L - 1]); keys.let('light'); keys.say('ALL THE REST AT ONCE. NOW IT IS ONLY IRON'); yield from me.play(Key(me.p, 6)); [c.go(leave(f)) for f in F]; yield from ready(me)
        X = 58 - me.x; yield from carry(me, X, True) if abs(X) > 3 else wait(1); me.dir = 'right'; yield from me.settle(4); me.wet = 0; yield from me.stand(12)
    return film(c, go())
def b_heavy(L):
    c, me = start_b(L, 74); me.wet = 0; W = wipe(me, 1, 1.2, 0, .3, 1.2); A = Mob(c, 152, 62); B = Mob(c, 176, 60) if L > 1 else None; D = Mob(c, 14, 64, dir='right') if L > 1 else None; E_ = Mob(c, -16, 60, dir='right') if L > 2 else None; A.way = lambda: (me.x + me.L + 14, 62); B and setattr(B, 'way', lambda: (me.x + me.L + 32, 59)); D and setattr(D, 'way', (28, 64)); E_ and setattr(E_, 'way', (10, 60))
    def go():
        keys.say('THE BLADE IS BARE: ONLY IRON'); yield from me.stand(18); keys.say('HEAVY: FALLS BACK ON IT, DRAWS IT BLACK AGAIN'); keys.tap('heavy'); yield from tap_b(me, W); yield from ready(me); yield from me.stand(6); keys.say('HEAVY HELD: TURNS IT IN THE WOUND, LONGER')
        for f, d, y in ((A, 25, 63), (B, 40, 59), (D, -26, 64), (E_, -42, 61)):
            if f: f.speed = f.swift = 1.1; f.way = lambda d=d, y=y: (me.x + d + 6, y)
        yield from held_b(me, L, wipe(me, L, 1.8, 1, .25, 1.2), 12 if L < 3 else 10); keys.say('ONE CUT ALL ROUND: ALL OF THEM HANG LOOSE' if L < 3 else 'ONE CUT ALL ROUND: ALL OF THEM FALL OFF'); yield from me.play(Key(me.p, 6)); c.go(ramp(me, 'L', LEN[L], 14)); yield from ready(me, 8); [c.go(leave(f)) for f in (A, B, D, E_) if f]
        yield from carry(me, 74 - me.x, True) if abs(74 - me.x) > 3 else wait(1); me.dir = 'right'; yield from me.settle(4); c.go(ramp(me, 'wet', 0, 6)); yield from me.stand(14)
    return film(c, go())
def b_big(L):
    c, me = start_b(L, 50); me.wet = 1; G = Mob(c, 112, 62, True); W = wipe(me, 1, .8, 0, .25, 1.3); G.way = lambda: (me.x + 38, 62)
    def go():
        keys.say('THE BIG ONE: ITS HAMMER ARM IS WHAT HE WANTS'); yield from me.stand(10); yield from carry(me, max(3, G.x - me.x - 34)); keys.tap('light'); yield from drop_cut(me, W, 5, 7); keys.say('ONE CUT: IT HANGS. IT STRIKES ALL THE SAME'); yield from me.settle(5); G.way = lambda: (me.x + 26, 62); yield from me.stand(4); yield from jab(G, me, None, 8, 36)
        keys.tap('light'); yield from drag_cut(me, W, 2); keys.say('TWO: IT DROOPS, THE BLOW FALLS SHORT'); yield from me.settle(5); G.x = max(G.x, me.x + 24); yield from jab(G, me, None, 7, 6); keys.press('light'); keys.say('LIGHT HELD: THE THIRD, AND IT IS GONE'); yield from strop(me, [G], 16); keys.let('light'); yield from me.play(Key(me.p, 10)); yield from ready(me); G.way = None; keys.say('NOW IT HAS NOTHING TO STRIKE WITH'); keys.tap('light'); me.wet = 0; yield from run_through(me, stab(me, 2, 0, 1.5), 12); G.stunned = 40; yield from me.play(Key(me.p, 5)); heap(c, G, 14, 22); yield from ready(me); yield from carry(me, 50 - me.x, True); me.dir = 'right'; yield from me.settle(4); c.go(ramp(me, 'wet', 1, 8)); yield from me.stand(10)
    return film(c, go())
# c The Cork ---------------------------------------------------------------------------------------------------------------------------------------------------------
class Tar:                                          # the black on the grass: what lies near runs together; who stands in it is slow
    def __init__(s, c, me): s.c, s.me, s.b, s.seed = c, me, [], random.randrange(99); c.each.append(s.draw); c.tar = s; s.pull = 0
    def add(s, x, y, r, wait=0, life=150): s.b.append([x, y, r, s.c.t + wait, life])
    def wet(s, x, y): return any(t > q[3] and math.hypot(x - q[0], (y - q[1]) * 2.2) < q[2] * .9 + 3 for q in s.b for t in (s.c.t,))
    def draw(s, sc, t):
        me = s.me; L = me.level; F = {}
        for q in s.b:
            if s.pull: d = math.dist(q[:2], (me.x, me.y)) or 1; v = min(d, s.pull); q[0] += (me.x - q[0]) / d * v; q[1] += (me.y + 1 - q[1]) / d * v
        for f in s.c.foes:
            inn = s.wet(f.x, f.y); f.tar += ((9 if f.big else 5.5) * inn - f.tar) * .2
            if s.pull and inn and not f.big and not f.grip: d = math.dist((f.x, f.y), (me.x, me.y)); v = min(max(0, d - 15), s.pull); f.x += (me.x - f.x) / d * v; f.y += (me.y + 2 - f.y) / d * v; f.stunned = max(f.stunned, 3)
            if s.pull and inn and f.big: f.x += .25 * sgn(me.x - f.x) * (abs(f.x - me.x) > 24); f.lean = .12 * sgn(me.x - f.x) * -1
        s.b = [q for q in s.b if t - q[3] < q[4] and q[2] > 1]
        for x, y, r, t0, life in s.b:
            if t < t0: continue
            r = r * min(1, .45 + (t - t0) * .11) * (1 - ss((t - t0 - life * .75) / (life * .25)))
            for X in range(math.floor(x - r * 1.5), math.ceil(x + r * 1.5) + 1):
                for Y in range(math.floor(y - r * .75), math.ceil(y + r * .75) + 1): F[X, Y] = F.get((X, Y), 0) + max(0, 1 - ((X - x) ** 2 + ((Y - y) * 2.2) ** 2) / (r * r * 2)) ** 2
        px = {q: 1 for q, v in F.items() if v > .2 + .16 * soft(q[0], q[1], s.seed)}; out = {}; rim = {1: 'w', 2: 'p', 3: 'b'}[L]; gl = {1: 'u', 2: 'i', 3: 'W'}[L]
        for X, Y in px:
            g = soft(X + t * .12, Y * 2 + 9, 6); out[X, Y] = rim if (X, Y - 1) not in px else gl if g > .86 and (X, Y - 2) in px and (X, Y + 2) in px else 'n' if g > .7 else 'k'
            if (X, Y + 1) not in px: out[X, Y + 1] = 'g'
        if out: sc.flat(Cell(out, True), 0, 0)
def spurt(me, n=1):                                 # a jolt: the sword comes a notch out of his back, and what it held back runs out behind him
    c = me.c; me.notchto = min(me.max, me.notchto + n); w = -me.f; x = me.x + w * 9; me.mine = True; splash(c, x, me.y, 11, 4 + 2 * me.level, 0 if w > 0 else 180, 2)
    for i in range(1 + (me.level + 1) // 2): c.tar.add(x + w * (6 + 8 * i) + random.uniform(-2, 2), me.y + random.uniform(-3, 4), 5.4 + me.level * .6 - i, 5 + 2 * i)
def body(me, wind, blow, n, go, r, hurt, wn=8, hold=4):
    c = me.c; yield from me.play(Key(wind, wn, -2, 'both')); yield from me.play(Key(blow, n, go, 'into', smear=True)); got = ahead(c, r, 10, -2)
    for f in got: hurt(f)
    if got: spurt(me); c.jolt = 2 + me.level
    yield from me.play(Key(blow, hold))
FIST = (P(sink=2, lean=-.18, head=(0, 1), near=(-9, -7), far=(5, -6), feet=((-5, 0), (3, 0))), P(sink=2, lean=.3, head=(0, 1), near=(12, -8), far=(-5, -4), feet=((-7, 0), (6, 0))))
RAM = (P(sink=3, lean=-.12, head=(-1, 1), near=(-5, -2), far=(-4, -3), feet=((-3, 0), (4, 0))), P(sink=2, lean=.55, head=(-2, 1), near=(-1, -3), far=(-7, -6), feet=((-10, 0), (5, 0))))
BUTT = (P(sink=2, lean=-.2, head=(-2, 0), tilt=-14, near=(-7, -4), far=(-4, -5), feet=((-3, 0), (4, 0)), fall=-12), P(sink=3, lean=.35, head=(3, 3), tilt=30, near=(-8, -6), far=(-6, -7), feet=((-6, 0), (5, 0)), fall=14))
def blow_(me, vx, up=0, size=1.0, kill=False):
    def on(f):
        w = me.f; x = f.x - w * f.w * .7; me.c.burst('spark', x, f.y + 1, f.high, 4 + 2 * me.level, 2.4, 0 if w > 0 else 180, 100, lift=1.2, life=12); slashmark(me.c, f, 90 - 20 * w, 6 + 2 * me.level); f.hit(vx * w, 0, up, 18, scrap=False)
        if kill and not f.big: f.wreck(1.7, 8, w)
    return on
def gush(me, power, hit):                            # heavy: it is out, and what was behind it comes: a thick black throw ahead
    c = me.c; L = me.level; me.mine = True; yield from me.play(Key(GRAB, 7, -2, 'both')); me.mode = 'hand'; me.wet = 1; me.ang = 26; R = 16 + 9 * power; seed = random.randrange(99); x0, y0, w = me.x, me.y, me.f; done = set(); T = 15
    a = P(sink=2, lean=-.2, head=(-2, 0), tilt=-8, near=(-6, -17), far=(-7, -4), feet=((-6, 0), (5, 0)), fall=-8)
    def d(k, sc):
        px = {}; h = min(1, (k + 1) / 6); t0 = max(0, (k - 5) / (T - 5)); W = 2.2 + .55 * power + .5 * L
        for i in range(round(t0 * 60), round(h * 60)):
            q = i / 60; X = 3 + R * q; Y = -8 - (8 + power) * math.sin(math.pi * min(1, q * 1.02)) * .75 + 8 * q * q; g = W * (.45 + .95 * q) * (.75 + .5 * soft(i - k * 5, 3, seed)) * (1 - .4 * t0)
            for v in range(-round(g), round(g) + 1): px[round(X), round(Y + v)] = ('W' if L == 3 and (i + k * 4) % 17 < 4 else 'n' if L < 3 or (i + k) % 9 < 5 else 'y') if v == -round(g) + 1 else 'k'
        sc.put(Cell(ink({(w * x, y): v for (x, y), v in px.items() if y < 4}), True), me.x, y0 + 3, shadow=False, z=1.4)
    fx(c, T, d); c.jolt = 3 + L; n = max(2, round(R / 9))
    for i in range(n): c.tar.add(x0 + w * (12 + (R + 4) * i / max(1, n - 1)), y0 + 1 + random.uniform(-3, 3), 6.2 + L * .6 + (i == n - 1) * 1.6 * L, 4 + i)
    def run():
        for k in range(12):
            for f in list(c.foes):
                if f not in done and not f.hidden and abs(f.y - y0) < 11 and 0 < (f.x - x0) * w < 6 + (R + 6) * min(1, (k + 1) / 6): done.add(f); hit(f); f.stain = min(3, f.stain + 2); splash(c, f.x, f.y, f.high, 7, 0 if w > 0 else 180, 2.2)
            yield
    c.go(run()); yield from me.play(Key(a, 3, -2, 'snap', ang=-150, smear=True), Key(a, 8 + L, -3, 'out')); me.mine = False
def drive_in(me, stages, per=12):                    # heavy held: both hands on the grip, to the hilt: all the black comes home, and brings them
    c = me.c; L = me.level; keys.press('heavy', stages); me.mine = True; n0 = me.notchto; yield from me.play(Key(P(sink=3, lean=.1, head=(1, 2), near=(-10, -12), far=(-7, -14), feet=((-5, 0), (5, 0))), 7, 0, 'both'))
    for i in range(stages):
        me.notchto = n0 * (1 - (i + 1) / (stages + 1)); c.tar.pull = .9 + .5 * i; c.thud(me.x, me.y, .35); yield from me.play(Key(P(sink=4, lean=.26 + .04 * i, head=(1, 2), tilt=8, near=(-8, -10), far=(-5, -11), feet=((-6, 0), (5, 0))), 4, 0, 'snap')); keys.stage(i + 1); me.tremble = i == stages - 1; yield from me.play(Key(P(sink=3, lean=.12, head=(1, 2), near=(-10, -12), far=(-7, -13), feet=((-6, 0), (5, 0))), per - 4, 0, 'both'))
    keys.let('heavy'); me.tremble = 0; me.notchto = 0; c.tar.pull = 5; yield from me.play(Key(P(sink=4, lean=.42, head=(2, 3), tilt=16, near=(-7, -9), far=(-4, -10), feet=((-7, 0), (5, 0))), 4, 0, 'into')); c.jolt = 5 + L; c.thud(me.x, me.y, .8)
    for f in list(c.foes):
        if c.tar.wet(f.x, f.y) and not f.big and math.dist((f.x, f.y), (me.x, me.y)) < 26: c.go(under_(f))
    yield from me.play(Key(me.p, 9))
    def shut():
        for i in range(12):
            for q in c.tar.b: q[2] *= .86
            yield
        c.tar.pull = 0; c.tar.b = []
    c.go(shut()); yield from me.play(Key(LOW, 9, 0, 'both')); me.mine = False
def under_(f):                                       # the black shuts over it
    f.held_ = True; f.look = False
    for i in range(16): f.stunned = 9; f.tar = 6 + i; f.sunk = 13 * ss((i + 1) / 16) + i * .3; f.turn = 0; yield
    f.hidden = True; f.c.burst('nkkk', f.x, f.y, 2, 6, 1.1, None, 360, lift=1.8, shape='chip', rest=4, life=16, bounce=0, streak=0); f.c.burst('steel', f.x, f.y, 2, 3, 1.2, None, 360, lift=2.2, shape='shard', rest=16, streak=0, life=22)
def lane(me, dx):                                    # light held: he walks, it runs out of him
    c = me.c; s = [0]
    def pour():
        x = me.x
        while s[0] == 0:
            if abs(me.x - x) > 5: x = me.x; c.tar.add(x - 9 * me.f, me.y + 1 + random.uniform(-2, 2), 5.5 + me.level * .6, 2); c.burst('kkkn', x - 9 * me.f, me.y + 1, 9, 2, .8, None, 360, lift=.4, life=10, rest=0, bounce=0, streak=4)
            yield
    c.go(pour()); keys.stick(sgn(dx)); yield from me.go(dx); keys.stick(); s[0] = 1
def start_c(L, X): c = Stage(); me = Him(c, X, 62, L); Tar(c, me); return c, me
def combo(me, F, L):
    fs = [(FIST, 3, 7, 17, blow_(me, 1.3)), (RAM, 3, 13, 17, blow_(me, 2.4, 1.6, 1.2)), (BUTT, 3, 8, 17, blow_(me, 1.5, 0, 1.5))][:max(2, L)]
    for (w, b), n, go, r, h in fs: g = [f for f in F if not f.hidden]; keys.tap('light'); yield from body(me, w, b, n, max(3, min(go + 6, (min(g, key=lambda f: abs(f.x - me.x)).x - me.x) * me.f - 15)) if g else go, r, h)
def c_light(L):
    c, me = start_c(L, 74); A = Mob(c, 118, 62); B = Mob(c, 4, 64, dir='right', speed=.7); D = Mob(c, 178, 60, speed=.8) if L > 1 else None; A.way = lambda: (me.x + 19, 62); B.way = (16, 64); E_ = Mob(c, -22, 60, dir='right', speed=.8) if L > 2 else None; E_ and setattr(E_, 'way', (-6, 60))
    def go():
        keys.say('THE SWORD HOLDS SOMETHING BACK'); yield from me.stand(12); keys.say('LIGHT: EACH HIT JOLTS IT A NOTCH OUT'); yield from combo(me, [A], L); A.way = (A.x, 62); yield from me.settle(5); keys.say('WHAT RUNS OUT BEHIND HIM MAKES THEM SLOW'); B.way = beside(me, -1, 21); E_ and setattr(E_, 'way', beside(me, -1, 40, -2)); D and setattr(D, 'way', lambda: (me.x + 27, 61)); yield from me.stand((26, 14, 8)[L - 1])
        keys.tap('light'); yield from body(me, *RAM, 3, max(4, A.x - me.x - 15), 17, blow_(me, 2.2, 1.4, 1.3, kill=True)); yield from me.settle(4); keys.say('LIGHT HELD: WALKS AND LETS IT RUN'); me.dir = 'left' if False else me.dir; keys.press('light')
        D and c.go(leave(D)); yield from lane(me, 128 - me.x if me.x < 118 else 12); keys.let('light'); yield from me.settle(4); me.dir = 'left'; yield from me.stand(4); keys.say('THEY STICK IN IT, AND HE COMES BACK'); near_ = max((f for f in (B, E_) if f), key=lambda f: f.x); keys.stick(-1); yield from me.go(min(-2, near_.x + 24 - me.x), run=True); keys.stick(); keys.tap('light'); yield from body(me, *(BUTT if L == 3 else FIST), 3, max(3, me.x - near_.x - 15), 18, blow_(me, 1.5, 0, 1.4, kill=True)); yield from me.settle(5); me.notchto = 0; c.go(leave(B)); E_ and c.go(leave(E_)); yield from home(me, 74, end=10); 
    return film(c, go())
def c_heavy(L):
    c, me = start_c(L, 72); A = Mob(c, 108, 62); B = Mob(c, 168, 60); D = Mob(c, 184, 65) if L > 1 else None; E_ = Mob(c, 2, 63, dir='right') if L > 2 else None; A.way = lambda: (me.x + 20, 62); B.way = lambda: (me.x + 38, 60); D and setattr(D, 'way', lambda: (me.x + 54, 65)); E_ and setattr(E_, 'way', (22, 64))
    def go():
        keys.say('EACH HIT JOLTS IT A NOTCH OUT'); yield from me.stand(8); yield from combo(me, [A], L); yield from me.settle(4); keys.say('HEAVY: TEARS IT OUT, AND THE BLACK COMES'); keys.tap('heavy'); yield from gush(me, me.max, lambda f: f.hit(2.4 * me.f, 0, .8, 26, scrap=False)); keys.say('IT IS EMPTY. HE PUTS THE SWORD BACK'); yield from sheathe(me)
        for f in (A, B, D): f and setattr(f, 'way', (max(f.x - 6, me.x + 24), f.y)); 
        if E_: E_.way = lambda: (me.x - 22, 64)
        keys.say('HEAVY HELD: DRIVES IT IN, THE BLACK COMES HOME'); yield from me.stand(2); yield from drive_in(me, L, 12 if L < 3 else 9); keys.say('AND TAKES THEM WITH IT'); yield from me.settle(6); [c.go(leave(f)) for f in (A, B, D, E_) if f and not f.hidden and not f.sunk]; yield from home(me, 72, end=12)
    return film(c, go())
def c_big(L):
    c, me = start_c(L, 78); G = Mob(c, 122, 62, True, speed=.7); G.way = lambda: (me.x + 25, 62)
    def go():
        keys.say('THE BIG ONE DOES NOT BUDGE'); yield from me.stand(8); yield from combo(me, [G], 2); c.go(jab(G, me, None, 9, 34)); yield from me.settle(5); yield from me.stand(2); keys.tap('light'); yield from body(me, *BUTT, 3, max(3, G.x - me.x - 17), 20, blow_(me, 1, 0, 1.5)); yield from me.settle(4); keys.say('HEAVY: THE BLACK, UP TO ITS KNEES'); keys.tap('heavy'); yield from gush(me, 4, lambda f: f.hit(3, 0, 0, 20, scrap=False)); keys.say('IT CAN HARDLY WALK'); yield from sheathe(me); G.way = (G.x - 8, 62); yield from me.stand(4)
        keys.say('HEAVY HELD: PULLS ITS LEGS FROM UNDER IT'); yield from drive_in(me, 2, 9)
        for i in range(12): G.lean = -.12 - .5 * ss((i + 1) / 12); yield
        c.thud(G.x - 8, G.y, 1.2); c.jolt = 7; heap(c, G, 13, 22, None); yield from me.settle(6); yield from home(me, 78, end=7)
    return film(c, go())
# the whole fights, level 3 -----------------------------------------------------------------------------------------------------------------------------------------
def a_fight(L):
    c = Stage(); X = 58; me = Him(c, X, 62, L); on = driven(me); A = Mob(c, X + 36, 61); B = Mob(c, X - 26, 63, dir='right'); D = Mob(c, 176, 64, speed=.8); G = Mob(c, 212, 60, True, speed=.7); A.way = beside(me, 1, 19); B.way = beside(me, -1, 18); D.way = lambda: (max(me.x + 40, 118), 64); G.way = (158, 60)
    def go():
        keys.say('HE WALKS, THEY STRIKE, IT GROWS'); yield from me.stand(6); keys.stick(1); c.go(jab(B, me, on)); yield from me.go(5); c.go(jab(A, me, on)); yield from me.stand(10); keys.stick(); A.way = (A.x + 8, 61); keys.tap('light'); yield from chest(me, stab(me, .8, 0), max(4, A.x - me.x - me.tip() + 2), 6); keys.tap('light'); yield from rip(me, stab(me, .4, 4.4, 1.2, kill=True)); keys.say('THE LURCH, AND A FAR BLOW: HEAVY'); yield from me.dash(14)
        D.way = (me.x + 38, 64); keys.tap('heavy'); yield from haul(me, stab(me, 1.4, 2.6, 1.3, kill=True, stun=30), 7); me.dir = 'left'; keys.say('LIGHT HELD: LEANS ON IT AND WALKS ON'); B.way = (me.x - 32, 63); G.way = (me.x + 22, 61); keys.press('light'); keys.stick(-1); yield from lean_on(me, 13, 1); keys.let('light'); keys.stick(); yield from shrug(me, 1.8, 3); me.dir = 'right'; G.x = min(G.x, 158); G.way = beside(me, 1, 30)
        yield from jab(G, me, on, 7, 60); G.way = (me.x + 27, 61); keys.say('HEAVY HELD: HE FALLS ON IT'); c.go(cleave(G)); yield from topple(me, stab(me, 0, 0, 1.6), 3, 4, 4); yield from home(me, X, end=6)
    def cleave(G):
        while not me.dug: yield
        yield from wait(3); G.stain = 2; G.hidden or halves(c, G, .5, 1.1, 20, 'W', 22); c.stop = 2; c.flash = 1
    return film(c, go())
def b_fight(L):
    c, me = start_b(L, 56); me.wet = 1; W = wipe(me); A = Mob(c, 98, 62); B = Mob(c, 166, 65, speed=.7); D = Mob(c, -6, 60, dir='right', speed=.8); G = Mob(c, 206, 60, True, speed=.7); A.way = lambda: (me.x + 38, 62); B.way = lambda: (max(me.x + 60, 110), 65); D.way = (12, 60); G.way = (150, 61)
    def go():
        keys.say('BLACK FROM HIS BACK'); yield from me.stand(8); yield from carry(me, 5); keys.tap('light'); yield from drop_cut(me, W, 6, 6); keys.tap('light'); A.stunned = 30; yield from drag_cut(me, W, 4); keys.tap('light'); A.stunned = 30; yield from run_through(me, wipe(me, 1, 2), max(6, A.x - me.x - me.L + 6)); keys.say('THE LURCH, AND A CUT THAT MISSES'); yield from ready(me, 3); c.go(leave(A)); yield from me.dash(12)
        me.dir = 'left'; D.way = (me.x - 48, 60); keys.tap('light'); yield from drop_cut(me, W, 2, 6); G.way = lambda: (me.x + 38, 61); B.way = lambda: (me.x + 23, 66); D.way = lambda: (me.x - 30, 60); keys.say('HEAVY HELD: BACK INTO HIM, AND ALL ROUND'); me.dir = 'right'; me.struck(-1, 1.2); yield from held_b(me, 3, wipe(me, 3, 1.8, 1, .3, 1.3), 8); c.flash = 1; keys.say('WHAT THEY STRUCK WITH LIES IN THE GRASS')
        yield from me.play(Key(me.p, 2)); c.go(ramp(me, 'L', LEN[L], 12)); keys.tap('light'); G.way = None; yield from run_through(me, stab(me, 2, 0, 1.6), max(6, G.x - me.x - me.L + 8)); G.stunned = 40; heap(c, G, 14, 22); [c.go(leave(f)) for f in (B, D)]; yield from ready(me, 4); yield from carry(me, 56 - me.x, True); me.dir = 'right'; c.go(ramp(me, 'wet', 1, 5)); yield from me.settle(4); yield from me.stand(5)
    return film(c, go())
def c_fight(L):
    c, me = start_c(L, 60); A = Mob(c, 92, 62); B = Mob(c, 160, 65, speed=.8); D = Mob(c, 14, 60, dir='right', speed=.8); G = Mob(c, 200, 60, True, speed=.7); A.way = beside(me, 1, 19); B.way = lambda: (max(me.x + 40, 100), 65); D.way = beside(me, -1, 30); G.way = (152, 60)
    def go():
        keys.say('EACH HIT JOLTS THE SWORD OUT'); yield from me.stand(5); yield from combo(me, [A], 3); keys.say('LIGHT HELD: THE ONE BEHIND STICKS IN IT'); c.go(jab(D, me, None, 7, 36)); A.way = (A.x, 62); keys.press('light'); yield from lane(me, 7); keys.let('light'); keys.say('HEAVY: OUT WITH IT'); keys.tap('heavy'); yield from gush(me, 5, lambda f: f.hit(1.4 * me.f, 0, .8, 24, scrap=False)); G.way = beside(me, 1, 36)
        yield from sheathe(me, rise=6); keys.say('THE LURCH, AND A BLOW IN THE WALK'); yield from me.dash(-8); me.dir = 'right'; yield from jab(G, me, None, 7, 70); keys.say('HEAVY HELD: ALL OF IT COMES HOME'); yield from drive_in(me, 3, 7); c.flash = 1; c.go(over()); yield from me.settle(5); keys.say('AND THE GRASS IS EMPTY'); yield from home(me, 60, end=9)
    def over():
        for i in range(10): G.lean = -.1 - .5 * ss((i + 1) / 10); yield
        c.thud(G.x - 8, G.y, 1.2); heap(c, G, 13, 18); [c.go(leave(f)) for f in (A, B, D) if not f.hidden and not f.sunk]
    return film(c, go())
SCENES = {n: globals()[n] for n in ('arms', *(f'{k}_{q}' for k in 'abc' for q in ('light', 'heavy', 'big', 'fight')))}; LEVELS = {k + '_big': (2,) for k in 'abc'} | {k + '_fight': (3,) for k in 'abc'}
