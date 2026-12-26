# sword.py: the Sword in His Back. a Driven Through (it stays in him, blows drive it out at his chest), b His Own Sheath (drawn, black, wiped off on them), c The Cork
# (it holds the black in him back). scratch/zombie/sword/page.txt says the rules. hilts at rest in his back are the picked px; at any other angle the same hilt as a shape
from scene import *
import scene
def sgn(v): return 1 if v >= 0 else -1
def ss(a): a = max(0, min(1, a)); return a * a * (3 - 2 * a)
def fx(c, n, fn, wait=0): t0 = c.t + wait; c.each.append(lambda sc, t: fn(t - t0, sc) if 0 <= t - t0 < n else None)      # fn(k, sc) for n frames
LEN = {1: 18, 2: 26, 3: 33}; WIDE = {1: 1.6, 2: 2.6, 3: 4.7}; STEPS = {1: 3, 2: 4, 3: 5}; STEP = {1: 5, 2: 5, 3: 4.6}; NOTCH = {1: 4, 2: 4, 3: 4.3}
GRIP = {1: (6.5, 3.6, 1.7), 2: (7.5, 4.6, 1.9), 3: (8.5, 8.2, 2.5)}      # px of the grip, half of the guard, the pommel
SMOKE = {1: 'ou', 2: 'ipw', 3: 'Wyyb'}; TONES = {1: 'Wsou', 2: 'WWypn', 3: 'WWybk'}; SPARK = {1: 'ssou', 2: 'eiip', 3: 'WWyb'}
def edge(level, u, L):                              # how far the blade reaches to its cutting side and to its back at u
    w = WIDE[level]
    if level == 1:
        n = 1.5 if abs(u - L * .42) < 1.1 else 1.1 if abs(u - L * .74) < .8 else 0; t = min(1, (L - u) / 4.5 + .12); return (w - n) * t, w * t
    if level == 2:                                  # teeth broken out of it: gaps of uneven width and depth
        k = math.floor(u / 4.6); z = u - k * 4.6; n = 1.9 * (noise2(k, 7) > .28) * ss(min(z, 3.2 - z) / 1.1 + .3) if z < 3.2 else 0; t = min(1, (L - u) / 7 + .1); return (w + .4 - n) * t, (w - .2) * min(1, (L - u) / 4 + .2)
    w += .9 * u / max(1, L); return w - (1.3 if abs(u - 13) < 1.6 else 0), w - (1.4 if abs(u - 22) < 1.4 else 0)
# level 3: one arm of the guard is broken off and both bend to the blade, so it never stands there as a cross
def crack(u, v, L):                                 # the breaks in the slab: one long way that forks
    m = 1.7 * (abs((u + 2) % 9 - 4.5) / 2.25 - 1); d = abs(v - m); b = min(abs(v - m - (u - 8) * .8) if 8 < u < 13 else 9, abs(v - m + (u - 17) * .75) if 17 < u < 23 else 9); return min(d, b)
@functools.lru_cache(maxsize=30000)
def _sword(level, ang, L, wet, t, u0, u1, fore, hilt):
    a = math.radians(ang); c, s = math.cos(a), math.sin(a); lit = 1 if s * .55 - c * .84 > 0 else -1; bl, hi = {}, {}; G, H, B = GRIP[level]; R = math.ceil((L + 3) * max(1, fore)) + 1; lo = math.ceil(G + 4)
    pts = {(round(c * u / 2 - s * v / 2), round(s * u / 2 + c * v / 2)) for u in range(-lo * 2, R * 2) for v in range(-19, 20)}
    for x, y in pts:
        u, v = (x * c + y * s), (-x * s + y * c); q = v * lit
        if hilt and u < (1.4 if level < 3 else 3.6):
            if (abs(u) <= 1.1 and abs(v) <= H if level < 3 else -1.6 <= u - .3 * abs(v) + .6 <= 1.6 and -4.2 - noise2(int(u + 9), 4) * 1.6 < v <= H): hi[x, y] = 'o' if q > H * .1 else 'u' if q > -H * .6 else 'w'
            elif level == 3 and -G - 2.4 <= u <= -G + 1.4 and abs(v) <= 3.3: hi[x, y] = 'o' if q > 1.6 else 'u' if q > -1.6 and u > -G - 1.4 else 'w'      # a flat block with corners
            elif level < 3 and math.hypot(u + G, v * .9) <= B: hi[x, y] = 'o' if q - u - G > .6 else 'u' if q - u - G > -1.2 else 'w'
            elif -G < u < 0 and abs(v) <= (1.2 if level < 3 else 1.7): hi[x, y] = 'o' if q > .75 and level > 1 and round(u) % 3 else 'u' if q > -.4 else 'w'
        u /= fore
        if not u0 <= u <= u1 or u < 0 or u > L: continue
        if level == 3 and u > L - 1.5 - 4.2 * noise2(math.floor((v + 9) / 2.2), 3) - (v + 5) * .35: continue
        e, b = edge(level, u, L)
        if not -b <= v <= e: continue
        black = u > L * (1 - wet) + 1.6 * math.sin(v * 1.7 + u) - .8 if wet > 0 else False; f = v / (e if v > 0 else b) * lit
        if level == 3:
            k = crack(u, v, L); p = .5 + .5 * math.sin(t * .8 - u * .32)
            if black: bl[x, y] = ('y' if p > .55 else 'b') if k < .6 else 'W' if .25 < f < .6 and (u - t * .9) % 13 < 1.7 else 'n' if f > .55 or f < -.8 and noise2(math.floor(u / 3), 5) > .5 else 'k'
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
SUNK = {1: 3.8, 2: 4.2, 3: 4.6}                     # struck, it goes in to the guard and is as long as in his hand; what grows on from there is his own black
BAR = {1: ('n', 'u', 'o'), 2: ('n', 'p', 'e'), 3: ('n', 'b', 'W')}
@functools.lru_cache(maxsize=9000)
def thorn(level, ang, n, hot, t):                   # the black set hard on the point: a barb a step, each hooked back, one up, one down
    st = STEP[level]; W = {1: 1.9, 2: 2.7, 3: 4.3}[level]; a, b, g = BAR[level]
    def fn(u, v):
        if u > n or u < -6: return
        z = max(0, u) + .55 * abs(v); i = int(z // st); q = z / st - i; side = 1 if i % 2 else -1; w = W * (1 - .5 * min(1, max(0, u) / max(12, n))) * (1.3 - .62 * q); more = (1.3 + .5 * level) * (1 - q) ** 1.5
        lo, hi = w + more * (side < 0), w + more * (side > 0); e = min(1, (n - u) / (3.2 + level * .7) + .08); lo *= e; hi *= e
        if u < 0: return 'k' if u > -6 + 5 * noise2(int(v * .7 + 9), 3, level) and (v < -lo * .35 or v > hi * .3) and -lo * .9 < v < hi * .9 else None      # claws on the steel
        if not -lo <= v <= hi: return
        f = (v + lo) / max(.1, hi + lo)
        return g if (hot or (u * .7 - t) % 11 < 1.6) and .2 < f < .5 else b if f < (.26 if level < 3 else .17) and level > 1 or q < .16 and f < .7 and level > 1 else a if f < .4 else 'k'
    return ink(shape(fn, ang, (n + 6, 9)))
class Him(Zombie):
    """mode back: it is in him: out steps it stands out at his chest (a), notch steps at his back (c), turn degrees its hilt is turned; hand: held(..) draws it; none. wet 0..1"""
    def __init__(s, c, x, y, level, dir='right', **k):
        s.mode = 'back'; s.out = s.notch = 0; s.outto = s.notchto = 0; s.bend_ = 0; s.wet = 0; s.L = LEN[level]; s.fore = 1; s.flat = False; s.seen = None; s.trail = []; s.cutting = None; s.done = set(); s.mine = False; s.black = 0; s.sheer = 0; s.hot = 0; s.skew = False; s.front = {}; s.dug = False; s.rear = False
        super().__init__(c, x, y, level, dir, **k); s.held = s.hold; s.step = STEP[level]; s.max = STEPS[level]; c.each.insert(0, s.sweep)
    def hold(s, at, ang, me):
        if s.mode != 'hand' or s.rear and me: return {}
        a, f = s.screen(ang); return moved(sword(s.level, a, s.L, s.wet, s.c.t, fore=f, u1=s.seen if s.seen is not None else 99), at[0], at[1])
    def screen(s, ang):                             # a cut that goes flat over the ground is seen from above: an oval
        if not s.flat: return ang, s.fore
        a = math.radians(ang); x, y = math.cos(a), math.sin(a) * .5; return math.degrees(math.atan2(y, x)), max(.35, math.hypot(x, y))
    def steel(s): return lerp(NOSE[s.level], LEN[s.level] - SUNK[s.level], min(1, s.out))
    def tip(s): return s.steel() + max(0, s.out - 1) * s.step
    def axis(s, p=None):                            # pivot in his frame and the angle, before the fall
        p = p or s.live(); k = p.lean; y = -7.6 + round(p.sink); a = lerp(AXIS, 5, min(1, s.out)) + k * 22; a = min(a, math.degrees(math.asin(max(-1, min(1, (-y - 2.5) / s.tip()))))) if s.out > .5 and not s.dug else a; return (-2 + 3.6 * k, y), a + s.bend_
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
        if s.rear and s.mode == 'hand': under.update(s.hold(s.hand(), s.ang, None))
        if own: px = zombie.cell(s.level, f, p, None, s.off and (lambda at: s.off(at, s.ang2, s)), under, over).px
        else:
            q = copy.copy(p); q.hide = (*p.hide, 'sword', 'tip'); F, q.fall = p.fall, 0; g = zombie.cell(s.level, f, q, lambda at: s.hold(at, s.ang, s), s.off and (lambda at: s.off(at, s.ang2, s))).px; low = 0
            if abs(F) > 1:                          # his feet stay on the grass, however low the blade in his hand hangs
                held_ = s.hold(s.hand(), s.ang, s) if s.mode == 'hand' else {}; low = min(0, 1 - max(y for _, y in turned({k: v for k, v in g.items() if k not in held_}, (0, -3), F))); g = moved(turned(g, (0, -3), F), 0, low)
            b, h = {}, {}
            if s.mode == 'back':
                (x, y), a = s.axis(p); T = s.drop(F, low); r = math.radians(a); G = lerp(SEAT[s.level], SUNK[s.level], min(1, s.out)) + s.notch * NOTCH[s.level]; go = lambda d: T(x + math.cos(r) * d, y + math.sin(r) * d); A = a + F
                if f == 'right':
                    m = go(-G); b = moved(sword(s.level, A + s.sheer, 60, min(1, s.black) if s.notch < .1 else 1, s.c.t, u1=max(1, G - 1.5)), *m)
                    if s.tip() > 5.5: n = s.steel(); h = moved(sword(s.level, A, n, 0, s.c.t, u0=4.2, hilt=False), *go(0)); z = s.tip() - n; z > 1 and h.update(moved(thorn(s.level, round(A / 3) * 3, round(z), s.hot > 18, s.c.t // 3 % 18), *go(n - 2 - (s.level == 3) * 2)))
                else: g.update({(x_, y_): c for (x_, y_), c in zombie.cell(s.level, f, p).px.items()}); h = moved(sword(s.level, 78, min(22, s.tip() - 3), 0, s.c.t, u0=1, fore=.5, hilt=False), 0, -6) if s.out > .4 else {}
            if s.dug: h = {q: v for q, v in h.items() if q[1] <= 2}
            s.front = h if s.skew else {}; px = {**under, **b, **g, **({} if s.skew else h), **over}
        q = Cell({k: s.tint.get(v, v) for k, v in px.items()} if s.tint else px, True); return q.flip() if s.f < 0 else q
    def draw(s, sc):
        s.front = {}; super().draw(sc)
        if s.front and not s.hidden: sc.put(Cell({(s.f * x - (s.f < 0) * 0, y): v for (x, y), v in s.front.items()}, True), s.x, s.y, lift=s.lift, shadow=False, z=-9)
    def tick(s):
        super().tick(); s.hot = max(0, s.hot - 1); s.out += (s.outto - s.out) * .45; s.notch += (s.notchto - s.notch) * .45; c = s.c
        if abs(s.outto - s.out) < .04: s.out = s.outto
        if abs(s.notchto - s.notch) < .04: s.notch = s.notchto
        s.trail.append((*s.arc(), c.t, s.smearing)); del s.trail[:-9]
        if s.cutting and len(s.trail) > 1:          # hits only what the blade goes through, between two frames too
            A, B = s.trail[-2], s.trail[-1]
            for f in list(c.foes):
                if f in s.done or f.hidden or abs(f.y - s.y) > (13 if s.flat else 10): continue
                for i in range(13):
                    x0, y0, ca, sa, r = s.between(A, B, i / 12)
                    if any(abs(x0 + ca * r * k / 9 - f.x) < f.w * .7 + WIDE[s.level] * .5 and -f.high * 2 - f.lift < y0 + sa * r * k / 9 < 5 - f.lift for k in range(1, 10)): s.done.add(f); s.cutting(f); break
        s.breathe_()
    def arc(s):                                     # where the blade is now in the world: its hand, its angle (grows on past 360), its length, and if it goes flat over the ground
        if s.mode == 'hand': h = s.hand(); a, r = s.ang, s.L
        else: q, b = s.line(); r = min(9 + .3 * s.tip(), math.dist(q, b)); a = math.degrees(math.atan2(b[1] - q[1], b[0] - q[0])); h = (b[0] - math.cos(math.radians(a)) * r, b[1] - math.sin(math.radians(a)) * r)
        return s.x + s.f * h[0], h[1] - s.lift, a if s.f > 0 else 180 - a, r, s.flat and s.mode == 'hand', s.fore
    def between(s, A, B, k):                        # hand, direction and length on the way from one frame to the next: a bow, never a straight lane
        d = B[2] - A[2]; d = d if abs(d) < 200 else (d + 180) % 360 - 180; a = math.radians(A[2] + d * k); r = lerp(A[3], B[3], k); ca, sa = math.cos(a), math.sin(a) * (.5 if B[4] else 1); return lerp(A[0], B[0], k), lerp(A[1], B[1], k), ca, sa, r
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
    def sweep(s, sc, t):                            # the blade smears itself: the sickle its outer half went through, thin at the tail, torn from there; black while the blade is
        T = [q for q in s.trail if t - q[6] <= 5 and q[7]]
        if len(T) < 2 or t - T[-1][6] > 3 or s.hidden: return
        way = []; near_, far_ = {}, {}; L = s.level; old = max(0, t - T[-1][6]); ink_ = s.mode == 'hand' and s.wet > .3; tone = {1: 'suwk', 2: 'ipnk', 3: 'Wbnk'}[L] if ink_ else {1: 'Wyou', 2: 'Wypn', 3: 'Wybn'}[L]; into = {1: .66, 2: .55, 3: .42}[L]
        for A, B in zip(T, T[1:]): d = B[2] - A[2]; d = d if abs(d) < 200 else (d + 180) % 360 - 180; n = max(2, round(math.radians(abs(d)) * B[3] * 1.7 + math.dist(A[:2], B[:2]) * 1.5)); way += [s.between(A, B, i / n) for i in range(n)]
        N = len(way)
        if N < 7 or s.mode == 'hand' and sum(min(abs(B[2] - A[2]), 360 - abs(B[2] - A[2]) % 360) for A, B in zip(T, T[1:])) < 42: return
        for i, (x0, y0, ca, sa, m) in enumerate(way):
            k = (i + 1) / N; r0 = lerp(.99, into, k ** .8) + old * .13; n = max(1, round(m * 1.7)); rag = k + .1 - old * .14
            for j in range(max(0, round(r0 * n)), n + 1):
                r = j / n; z = (r - r0) / max(.04, 1 - r0)
                if soft(round(r * m * .8) * 3, i // (9 if L == 2 else 14), 4) > .2 + rag * 1.25 or z < .5 and soft(i // 5, j // 2, 9) > .35 + rag: continue
                X, Y = round(x0 + ca * r * m - s.x), round(y0 + sa * r * m)
                if Y <= (30 if T[-1][4] else 5): (far_ if sa < -.05 and way[-1] and T[-1][4] else near_)[X, Y] = tone[0] if z > .78 and k > .35 else tone[1] if z > .5 and k > .2 else tone[2] if z > .22 or not ink_ else tone[3]
        whole = ink({**far_, **near_}); mid = min((y for _, y in near_), default=99); back = {p: v for p, v in whole.items() if p in far_ and p not in near_ or p not in near_ and p[1] < mid}      # one outline round both halves
        front = {p: v for p, v in whole.items() if p not in back}; front and sc.put(Cell(front, True), s.x, s.y, shadow=False, z=.3); back and sc.put(Cell(back, True), s.x, s.y, shadow=False, z=-1)
def _all(fs, me):
    out = {}
    for g in fs: out.update(g(me) or {})
    return out
def smoke(c, x, y, up, r, life=20, z=.2): c.puff(x, y, up, r * .72, 'bnkk', round(life * .75), vu=.42, vx=random.uniform(-.25, .05), z=z, grow=1.5)
class Crumb(Piece):                                 # scrap that rots away in the grass, where the kit's would blink
    def draw(s, sc):
        if s.lie > s.rest: return
        q = max(0, s.lie - s.rest + 10) / 10; k = int(max(0, s.t - s.lie - s.wait) * s.spin) % 4; px = {((x, y), (-y, x), (-x, -y), (y, -x))[k]: c for (x, y), c in s.px.items()}
        if s.down: low = max(y for _, y in px); px = {(x, y - low): c for (x, y), c in px.items() if noise2(x // 2 + 40, y // 2 + 40, 3) >= q}
        if px: sc.put(Cell(px, s.glow), s.x, s.y, lift=s.up, shadow=not s.down and s.up < 40, z=s.z)
def cloven(c, act, slope=.5, slide=1.1, n=18, rest=12, off=-14):       # cut through: the upper part slides off the lower, then both rot away
    q = act.cell(); act.hidden = True; x0, y0, t0 = act.x, act.y, c.t; side = lambda p: p[1] - off < slope * p[0]; up = {p: v for p, v in q.px.items() if side(p)}; low = {p: v for p, v in q.px.items() if not side(p)}
    rim = lambda px, other, hot: {p: (hot if any((p[0] + a, p[1] + b) in other for a, b in ((0, 1), (0, -1), (1, 0), (-1, 0))) else v) for p, v in px.items()}; yl = max(y for _, y in up)
    def d(k, sc):
        go = ss(0) if k < 5 else ((k - 5) / n) ** 2; m = min(26, slide * go * 26); g = max(0, k - rest - n) / 9; hot = 'W' if k < 9 else 'y' if k < 14 else 'k'; keep = lambda px: Cell({p: v for p, v in px.items() if noise2(p[0] // 2 + 40, p[1] // 2 + 40, 3) >= g}, True)
        sc.put(keep(rim(low, up, hot)), x0, y0, z=-.6); sc.put(keep(rim(up, low, hot)), x0 + m, y0 + min(m * slope, -yl), shadow=False, z=-.4)
    fx(c, rest + n + 9, d)
def fall_in(c, act, n=14, rest=16, vx=0):            # the big one falls in on itself
    heap(c, act, n, rest)
    for p in c.pieces[-n:]: p.__class__ = Crumb; p.vx += vx; p.z = -1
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
        c = s.c; s.stunned = 0; s.held_ = False; w = sgn(s.x - c.me.x) if c.me else sgn(way); shatter(c, s, n, power, None, 1.9, 12, 3, way)
        for p in c.pieces[-n:]:                     # what flies off lands clear of him and stays small in number
            if p.vx * w < 0: p.vx *= -.4
            p.__class__ = Crumb; p.vx = max(-2.4, min(2.4, p.vx + .5 * w)); p.z = -2
        c.burst('ember', s.x, s.y, s.high, 7, 2.2, 0 if w > 0 else 180, 170, lift=1.5, life=16); c.burst('steel', s.x, s.y, s.high, 3, 2, 0 if w > 0 else 180, 150, lift=2.2, shape='shard', rest=10, streak=0, life=20)
        for i in range(3): c.puff(s.x + w * (2 + 5 * i), s.y - 3, s.high - 3 + 3 * (i % 2), 5.5 - i, 'yybn', 13, vx=w * (.5 + .3 * i), vu=.25, z=-2)
    def off(s, w, v=3.2, up=.8, wait=4):            # struck so hard that it leaves the blade first and breaks a length further on
        s.hit(v * w, 0, up, 20, scrap=False); s.look = False; s.c.go(after(wait, iter_(lambda: s.wreck(1.5, 8, w * .8))))
    def loosen(s, n=1):                             # another turn of the thread is black; at three it is gone
        if s.armless or s.hidden: return
        s.loose = min(3, s.loose + n); s.stain = s.loose; splash(s.c, s.x, s.y, s.high, 5 + 2 * n)
        if s.loose >= 3: s.c.go(after(7, s.shed()))
    def shed(s):
        if s.armless or s.hidden: return
        q = super().cell().px; a = s.part(q); J = (s.f * 4, -20) if s.big else (s.f * 8, -10); arm = turned({p: q[p] for p in a}, J, s.f * 50); mx = round(sum(x for x, _ in arm) / len(arm)); my = round(sum(y for _, y in arm) / len(arm)); s.armless = True; s.loose = 0; s.stunned = max(s.stunned, 12)
        s.c.pieces.append(Piece(ink({(x - mx, y - my): v for (x, y), v in arm.items() if v != 'k'}), s.x + mx, s.y + 3, -my, s.f * .9, .25, .6, .24, .06, 34)); s.c.pieces[-1].__class__ = Crumb; splash(s.c, s.x + J[0], s.y, -J[1], 7); s.c.go(after(16, iter_(lambda: s.c.thud(s.x + mx + s.f * 6, s.y + 4, .8 if s.big else .4)))); yield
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
def ram(f, me, on, wind=6, back=15):                 # set a: from behind it runs onto the pommel, drives it in, and his weight throws it off again: he stands alone
    d = 1 if me.x > f.x else -1; near_ = lambda: me.x - d * (SUNK[me.level] + GRIP[me.level][0] + 10); f.look = False; f.dir = 'right' if d > 0 else 'left'; f.held_ = True; f.way = None; x = f.x
    for i in range(wind): f.lean = -.2 * f.f * ss((i + 1) / wind); f.x = x - 3 * d * ss((i + 1) / wind); f.shake = i > wind - 3; yield
    f.shake = 0; x = f.x
    for i in range(3): f.lean = .34 * f.f; f.x = lerp(x, near_(), ((i + 1) / 3) ** 1.6); yield
    f.x = near_(); me.struck(d, 1.1); on(f); c = me.c; X = me.x - d * (GRIP[me.level][0] + 5); c.burst('spark', X, me.y - 1, 9, 5, 1.8, 180 if d > 0 else 0, 120, lift=1.2, life=9); yield
    f.vx = -d * back / 5; f.vu = 1.3; f.lift = .1; f.lean = -.2 * f.f; f.stunned = 10; c.dust(f.x, f.y, 5, -d)
    for i in range(9): f.lean *= .8; yield
    f.lean = 0; f.held_ = False
# what a hit looks like, by level: a rusty sliver, the slits of its teeth, a white break in the air
def wound(c, x, y, up, level, way=1, size=1.0, tilt=20, z=None):
    seed = random.randrange(99); a0 = math.radians(tilt)
    def d(k, sc):
        px = {}; g = (.6, 1.1, 1, .8, .55, .3)[k] * size
        if level == 1:
            L = 8.5 * g; W = 3.4 * (1 - k * .13)
            for i in range(-round(L * 2), round(L * 2) + 1):
                u = i / 2; e = 1 - abs(u) / (L + .1); b = -2.5 * e
                for j in range(-4, 5):
                    if abs(j) <= W * e / 2 + .15: px[round((math.cos(a0) * u - math.sin(a0) * (j + b)) * way), round(math.sin(a0) * u + math.cos(a0) * (j + b))] = 'W' if k < 3 and abs(j) < 1 else 's' if k < 4 else 'o'
        elif level == 2:                            # wine thrown on along the blow: one torn splash with three tongues, open at its root as it dies
            R = (13, 18, 19, 19, 18, 16)[k] * size
            def fn(u, v):
                if u < k * k * .5 - 3 or u > R: return
                q = max(0, u) / R; m = min(abs(v - 7 * q * q * size) * (1.6 if q > .62 else 1), abs(v + 4 * q * size) * (1 if q < .5 else 9), abs(v - 1.2 * q) if q < 1 else 9); w = (4.8 * (1 - q) ** 1.1 + .3) * size * (1 - k * .09) * (.45 + 1.1 * soft(u + seed, v * 2, seed))
                if m > w or soft(u + seed, v + 40, 3) < (k - 2) * .16: return
                return 'W' if q < .3 and m < w * .4 and k < 2 else 'i' if m < w * .3 and k < 4 and q < .7 else 'p' if m < w * .7 and k < 5 else 'w'
            px = {(x_ * way, y_): v for (x_, y_), v in shape(fn, tilt * .6, (24 * size, 12 * size)).items()}
        else:                                       # one crack in the air, running on along the blow with short forks
            for n, (a, l, s0) in enumerate(((-4, 1.5, 0), (34, .55, .3), (-38, .7, .16), (158, .4, 0))):
                A = math.radians(a + tilt); M = math.radians(tilt - 4); p = (math.cos(M) * 21 * s0 * size, math.sin(M) * 21 * s0 * size); T = 14 * l * size * min(1, .55 + k * .3); r_ = 0; m = 0
                while r_ < T:
                    b = A + (.6 if (m + n) % 2 else -.5) + (noise2(n, m, seed) - .5) * .5; st = 3 + 3 * noise2(m, n, seed); q = (p[0] + math.cos(b) * st, p[1] + math.sin(b) * st)
                    if r_ >= (k - 1) * 4 * l: line(px, (p[0] * way, p[1]), (q[0] * way, q[1]), max(1, (3.4 if n == 0 else 2.2) * (1 - r_ / (T + 3)) - k * .2), 'W' if k < 3 else 'y' if k < 5 else 'b')
                    p = q; r_ += st * .85; m += 1
        sc.put(Cell(ink(px) if k < 4 else px, True), x, y, lift=up + 3, shadow=False, z=(3 if level == 1 else -1.5) if z is None else z)
    fx(c, 6, d); c.burst(SPARK[level], x, y + 1, up, round((3 + 1.5 * level) * size), 2.2 + .3 * level, 0 if way > 0 else 180, 90, lift=1.3, life=12, streak=4)
    if level == 1: c.burst('ouw', x, y + 1, up, 4, 1.5, 0 if way > 0 else 180, 120, lift=1.3, shape='flake', life=18, rest=10)
    if level == 3: [smoke(c, x + way * random.uniform(0, 8), y - 2, up + random.uniform(-3, 4), 3.6 * size, 14, -1.6) for _ in range(2)]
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
def rests(level): return {1: P(near=(6, -6), i=0), 2: P(near=(4, -8), far=None), 3: P(near=(-6, -10), lean=.08, elbow=-1)}[level]
ANG = {1: 21, 2: -152, 3: 159}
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
    s.hidden = True; s.dead = True; me.mode = 'back'; me.mine = True; me.rest = P(); n = (g - SEAT[L]) / NOTCH[L]; me.notch = me.notchto = n * .8; me.black = me.wet
    down = P(sink=4, lean=-.3, head=(-1, 1), near=(-8, -2), far=(3, -4), feet=((1, 0), (5, 0)), fall=-13)
    def inn():
        yield; me.notch = me.notchto = n * .45; yield; me.notch = me.notchto = 0
    c.go(inn()); yield from me.play(Key(down, 4, -3, 'into')); me.notch = me.notchto = 0; me.black = 1; c.thud(me.x - 12 * me.f, me.y, .5 + .2 * L); splash(c, me.x - 5 * me.f, me.y, 8, 4 + 2 * L, 180 if me.f > 0 else 0); on and on(); yield from me.play(Key(down, 2 + stay))
    if rise: yield from me.play(Key(P(sink=2, lean=.2, head=(1, 1), near=(-3, -2), feet=((-3, 0), (4, 0))), rise * 2 // 3, 5, 'both'), Key(P(), rise // 3 + 1, how='both')); me.mine = False; me.black = 0
GRAB = P(sink=1, lean=.16, head=(1, 1), near=(-10, -13), far=(2, -3), feet=((-4, 0), (4, 0)))
def draw(me, wet=1, n=5):                           # a hand over the shoulder, his whole weight ahead, and it comes out black
    c = me.c; me.mine = True; me.black = wet; yield from me.play(Key(GRAB, n, 0, 'both')); me.mode = 'hand'; me.wet = wet; me.ang = 26; me.seen = 99; splash(c, me.x - 8 * me.f, me.y, 10, 5, 180 if me.f > 0 else 0)
    yield from me.play(Key(P(sink=1, lean=.3, head=(1, 1), near=(-7, -18), far=(3, -4), feet=((-6, 0), (5, 0))), 3, 3, 'into', ang=100, smear=False)); me.mine = False
def smudge(c, x, y, way, l, seed, life=34):          # his black, wiped off on the grass: one torn drag of it, dark first, then only wet
    def d(k, sc):
        px = {}
        for i in range(l):
            e = i / l; w = 1.9 * math.sin(min(1, e * .9 + .12) * math.pi) + .3
            for v in range(-2, 3):
                if abs(v) <= w and soft(i + seed, v * 2, 6) > .16 + max(0, k / life - .35) * 1.3 + .3 * e: px[way * i, v + round(1.2 * soft(i, seed, 2))] = 'k' if k < 16 and v < 1 else 'n' if k < 24 else 'g'
        sc.flat(Cell(px, True), x, y)
    fx(c, life, d)
def wipe_home(me, x, to=0):                          # he drags it after him through the grass all the way back, and it comes out iron again
    c = me.c; L = me.level; w0 = me.wet; x0 = me.x; at = [x0]; dr = {1: (P(near=(-7, -6)), 152), 2: (P(near=(-7, -7)), 163), 3: (P(near=(-7, -9)), 162)}[L]; me.dir = 'left' if x < x0 else 'right'; me.ang = (me.ang + 180) % 360 - 180; me.ang += 360 * (me.ang < -20)
    yield from me.play(Key(P(sink=2, lean=.1, near=dr[0].near, far=(2, -3), feet=((-4, 0), (4, 0))), 4, 1, 'both', ang=dr[1]))
    def rub():
        while abs(me.x - x) > 1.5:
            q = min(1, abs(me.x - x0) / max(1, abs(x - x0) - 4)); me.wet = lerp(w0, to, q)
            if abs(me.x - at[0]) > 5:
                at[0] = me.x; X = me.x - me.f * (6 + me.L * .85); w0 > .1 and q < .95 and smudge(c, X, me.y + 1, me.f, 8, round(me.x) % 50); c.burst('turf', X, me.y, 1, 2, 1.2, 180 if me.f > 0 else 0, 70, lift=1.1, shape='leaf', rest=8, glow=False)
                if L == 3: scar(c, X, me.y + 2, me.f, 8, 3, 24)
            yield
        me.wet = to
    c.go(rub()); keys.stick(me.f); yield from me.go(x - x0 - me.f, run=True, hold=dict(near=dr[0].near), turn=False); keys.stick(); me.wet = to
def arms(level):
    c = Stage(); me = Him(c, 80, 64, level); armed(me); W0 = me.wet = {1: .3, 2: .18, 3: .3}[level]; me.p = me.rest
    def script():
        yield from me.stand(14 if level < 3 else 10); H = dict(near=me.rest.near)
        yield from me.go(14, hold=H); me.dir = 'down'; r, a, f = DOWN[level]; me.p = me.rest = r; me.ang = a; me.fore = f; yield from me.stand(11); me.rest = REST[level]; me.ang = ANG[level]; me.fore = 1; me.dir = 'right'; me.p = me.rest; yield from me.stand(1); yield from sheathe(me); yield from me.stand(8)
        yield from draw(me, 1); armed_ = REST[level]; me.rest = armed_; me.restang = ANG[level]; yield from me.play(Key(REST[level], 7, how='out', ang=ANG[level] if level == 1 else ANG[level] + (360 if level == 2 else 0))); me.ang = ANG[level]
        yield from wipe_home(me, 80, W0); yield from me.settle(5); yield from me.stand(3); me.dir = 'right'; me.ang = ANG[level]; yield from me.stand(7)
    g = script(); return film(c, g)
def film(c, g, *more):
    end = []
    def whole(): yield from g; end.append(len(c.sc.frames) + 1)
    c.run(whole(), *more, n=330); c.sc._close(); return c.sc.frames[:end[0] if end else 330]

# a Driven Through ---------------------------------------------------------------------------------------------------------------------------------------------------
def driven(me, n=1):                                # a blow on him: the first drives the steel in to the guard, each next one sets a barb of his own black on the point
    def on(f=None):
        me.outto = min(me.max, me.outto + n); me.hot = 24; to = LEN[me.level] - SUNK[me.level] + (me.outto - 1) * me.step; x, y, u = me.world((to, -5)); w = 0 if me.f > 0 else 180
        if me.outto > 1: splash(me.c, x - 4 * me.f, me.y, 7, 2 + me.level, w)
        me.c.burst(SPARK[me.level], x, me.y + 1, 7, 3 + me.level, 1.8, w, 70, lift=.8, life=9, streak=4)
    return on
def stab(me, vx=2.2, up=1.2, size=1.0, kill=False, stun=16, tilt=10):
    def on(f):
        w = me.f; wound(me.c, f.x - 3 * w, f.y, f.high * .8 + f.lift, me.level, w, size, tilt)
        if kill and not f.big: f.off(w, max(2.2, vx), max(.6, up))
        else: f.hit(vx * w, 0, up, stun, scrap=False)
    return on
DRAWN = P(sink=2, lean=-.2, head=(1, 1), tilt=8, near=(-6, -3), far=(-2, -3), feet=((-4, 0), (2, 0)))
CHEST = P(sink=2, lean=.06, head=(-2, 0), tilt=-8, near=(-8, -4), far=(-6, -6), feet=((-8, 0), (6, 0)))
RIP = P(sink=2, lean=-.12, head=(-2, 0), tilt=-8, near=(-7, -3), far=(-5, -4), feet=((-4, 0), (6, -1)), fall=-24)
LOW = P(sink=3, lean=.2, head=(1, 2), tilt=16, near=(-2, -1), far=(4, -1), feet=((-7, 0), (4, 0)))
def chest(me, fn, go=9, wind=7): yield from me.play(Key(DRAWN, wind, -2, 'both')); me.cut(fn); yield from me.play(Key(CHEST, 3, go, 'into', smear=True), Key(CHEST, 4)); me.cut(None)
def rip(me, fn, d=None): yield from me.play(Key(LOW, 5, 2 if d is None else max(-3, min(6, d - me.tip() + 5)), 'both')); me.cut(fn); yield from me.play( Key(RIP, 3, 2, 'snap', smear=True), Key(RIP, 5)); me.cut(None)
def heave(me, fn):                                   # all of him goes over with it, and is caught at the last by a hand in the grass
    c = me.c; yield from me.play(Key(P(sink=2, lean=-.1, head=(-1, 0), near=(-7, -3), far=(-4, -4), feet=((-3, 0), (5, -1)), fall=-20), 7, -2, 'both')); me.cut(fn); d = P(sink=3, lean=.22, head=(1, 2), tilt=16, near=(6, 0), far=(8, -1), feet=((-9, 0), (4, 0)), fall=9)
    me.dug = True; yield from me.play(Key(d, 3, 15, 'into', smear=True)); c.thud(me.x + 8 * me.f, me.y, .8); scar(c, me.x + 14 * me.f, me.y + 1, me.f, me.tip() - 4, me.level); [me.done.add(f) or fn(f) for f in ahead(c, me.tip() + 6, 11, -8) if f not in me.done]; yield from me.play(Key(d, 5)); me.cut(None); me.dug = False
def lean_on(me, far, take, x=None):                  # what hangs on the point goes with him; the next one too
    c = me.c; got = []; me.skew = True; x1 = me.x + far * me.f; n = 0; v = 0
    while (x1 - me.x) * me.f > 0:
        n += 1; w = (n / 13) % 1; v = min(1.15, v + .12) * (1 - .08 * len(got)); step = v * (.55 + .7 * math.sin(math.pi * w)); me.x += step * me.f; me.calm = False; a = math.sin(w * math.tau); me.p = P(sink=2 + .6 * abs(a), lean=.26, head=(-1, 1 + .5 * a), tilt=6, near=(-7, -3 + a), far=(-4, -4), feet=((-7 + 7 * w, -.8 * (w < .5)), (6 - 8 * w, 0))); yield
        for f in c.foes:
            if f not in got and not f.hidden and len(got) < take and abs(f.y - me.y) < 9 and 0 < (f.x - me.x) * me.f < me.tip() + 5 + 17 * len(got): got.append(f); f.grip = True; f.stunned = 99; wound(c, f.x, f.y, f.high * .8, me.level, me.f, .8); f.vx = 0; f.y = lerp(f.y, me.y, .3)
        for i, f in enumerate(got):
            to = me.x + me.f * (me.tip() + 1 + 17 * i); f.x += max(-3, min(3, to - f.x)); f.look = False; f.lean = -.12 * me.f + .06 * math.sin(n * .8 + i); f.stunned = 99
            if n % 5 == i: c.burst('turf', f.x + 4 * me.f, f.y, 0, 2, 1.1, 0 if me.f > 0 else 180, 60, lift=.9, shape='leaf', rest=8, glow=False); c.dust(f.x - 6 * me.f, f.y, 3, -me.f)
    me.got = got
def shrug(me, up=1.6, vx=2.4, kill=True):               # and he heaves them off: they are thrown on ahead and break where he can see it
    c = me.c; yield from me.play(Key(LOW, 5, 0, 'both')); me.skew = False
    for i, f in enumerate(me.got): f.grip = None; f.lean = 0; i == 0 and wound(c, f.x, f.y, 10, me.level, me.f, 1.1, -30); f.hit((vx - .5 * i) * me.f, (i - .5) * .7, up + .5 * i, 30, scrap=False); c.go(after(8 + 3 * i, iter_(lambda f=f: f.wreck(1.4, 7) if kill and not f.big else None)))
    yield from me.play(Key(RIP, 3, 4, 'snap', smear=True), Key(RIP, 6)); me.got = []
def haul(me, fn, to, wind=9):                        # a hand over his shoulder on the grip, he hangs on it, and hauls it through himself
    c = me.c; me.mine = True; me.notchto = 1.3; L = me.level; yield from me.play(Key(GRAB, wind, -3, 'both')); keep = me.outto; me.notch = me.notchto = 0; me.cut(fn); me.hot = 22; me.outto = me.out = to; a = P(sink=2, lean=.04, head=(-1, 0), tilt=-6, near=(-7, -8), far=(-4, -5), feet=((-6, 0), (5, 0)), fall=0 if L < 2 else -5)
    yield from me.play(Key(a, 2, 6, 'snap', smear=True)); x, y, u = me.world((me.tip(), 0)); splash(c, x, me.y, 7, 4 + 2 * L, 0 if me.f > 0 else 180, 2.2); c.jolt = 2 + L; yield from me.play(Key(a, 5 if L == 1 else 4))
    if L > 1: up_ = P(**{**vars(RIP), 'fall': -14 - 8 * (L == 3)}); yield from me.play(Key(up_, 3, 0, 'snap', smear=True), Key(up_, 4))
    me.cut(None); me.outto = min(me.max, keep + 1); yield from me.play(Key(LOW, 5, 0, 'both'), Key(LOW, 1 + L)); me.mine = False
def topple(me, fn, stages, per=11, lie=10):                  # he leans back till the hilt props him, the blade stands up out of him, and he falls on it like a felled tree
    c = me.c; L = me.level; keys.press('heavy', stages); me.mine = True; c.go(ramp(me, 'bend_', -20, per * stages))
    for i in range(stages):
        q = (-16, -28, -37)[i + 3 - stages if stages < 3 else i]; yield from me.play(Key(P(sink=2, lean=-.04, head=(-1 - i * .5, 0), near=(-6, -2), far=(3, -2), feet=((3, 0), (6, -1)), fall=q), per, -1, 'both')); keys.stage(i + 1); me.bent = q; c.thud(me.x - 12 * me.f, me.y, .35) if q < -30 else None; me.hot = 14
        if L == 3: c.burst('WWyb', me.x + me.f * 8, me.y + 1, 26, 5, 1.2, None, 360, lift=1.4, life=14, streak=4)
        yield from me.play(Key(me.p, 3))
    me.tremble = 1; yield from me.play(Key(me.p, 4)); me.tremble = 0; keys.let('heavy'); me.dug = True; n = me.tip(); c.go(ramp(me, 'bend_', 0, 3)); yield from me.play(Key(P(sink=2, lean=0, head=(-1, 0), near=(-7, -4), far=(-5, -5), feet=((0, 0), (3, 0)), fall=8), 4, 3, 'into', smear=True))
    X = me.x + 6 * me.f; c.jolt = 5 + L; far = min(n + 6 + (34 if L == 3 else 0), (166 - X) * me.f if me.f > 0 else X - 10); scar(c, X, me.y + 1, me.f, n + 6, L, 46); c.thud(X + me.f * n * .5, me.y, .8)
    if L == 2: scar(c, X + 14 * me.f, me.y - 3, me.f, n - 6, 2, 42, -7, 2); scar(c, X + 14 * me.f, me.y + 5, me.f, n - 6, 2, 42, 7, 2)
    if L == 3: chasm(c, X, me.y + 2, me.f, far)
    for f in sorted(c.foes, key=lambda f: abs(f.x - me.x)):      # whoever stands where it came down is struck, none is left standing in the cut
        d = (f.x - me.x) * me.f
        if not f.hidden and 0 < d < far + 10 and abs(f.y - me.y) < 12: c.go(after(max(0, round((d - n) / 11)), iter_(lambda f=f: fn(f))))
    black(c, me.x + n * me.f, me.y, me.f, L, max(0, me.out - 1))
    yield from me.play(Key(P(sink=2, near=(-6, -6), far=(-4, -7), feet=((0, 0), (3, 0)), fall=30), 2, 1, 'line')); flat = P(sink=1, near=(-7, -7), far=(5, -12), feet=((0, 0), (3, 0)), fall=84); me.outto = 0; me.notchto = (LEN[L] - 2 * SUNK[L]) / NOTCH[L]; me.sheer = 9
    yield from me.play(Key(flat, 4, 0, 'into')); c.thud(me.x + 12 * me.f, me.y, 1); c.jolt = 6; splash(c, me.x + 6 * me.f, me.y, 8, 4 + 2 * L, None, 2.2); yield from me.play(Key(flat, lie)); keys.say('IT IS SPENT, AND HE IS SLOW TO GET UP') if stages != 9 else None; me.dug = False
    yield from me.play(Key(P(sink=3, lean=.2, head=(1, 2), near=(6, -1), far=(8, -3), feet=((-3, 0), (4, 0)), fall=34), 9, 3, 'both')); me.notchto = 0; me.sheer = 0; yield from me.play(Key(LOW, 6, 2, 'both')); me.mine = False; yield from me.settle(7)
def black(c, x, y, w, level, n):                     # the ground breaks what was set on the point: the barbs fly up, one for each that was there
    for i in range(round(n)):
        p = {(a, b): v for (a, b), v in thorn(level, 0, STEP[level] + 2, False, 0).items() if a > -2}; c.pieces.append(Piece(p, x - w * i * STEP[level], y - 2 + 4 * (i % 2), 3, w * (.5 + .5 * random.random()), .3 * (i % 2 * 2 - 1), 2 + .4 * i, .26, .2, 12, z=-1))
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
    c = Stage(); X = {1: 84, 2: 86, 3: 86}[L]; me = Him(c, X, 62, L); A = Mob(c, X - {1: 38, 2: 41, 3: 44}[L], 62, dir='right'); B = Mob(c, 156, 60); D = Mob(c, 194, 65) if L > 1 else None; E_ = Mob(c, 214, 59) if L > 2 else None; on = driven(me); B.way = (X + 64, 60); Y = (60, 65, 59); come = lambda n, v: [(setattr(f, 'speed', v), setattr(f, 'swift', v), setattr(f, 'way', lambda i=i: (min(me.x + me.tip() + n, X + 60) + 18 * i, Y[i]))) for i, f in enumerate(q for q in (B, D, E_) if q)]
    def go():
        keys.say('EVERY BLOW DRIVES THE SWORD FURTHER OUT'); yield from me.stand(7)
        for i in range(max(2, L)): c.go(ram(A, me, on)); yield from me.stand((25, 22, 17)[L - 1])
        me.dir = 'left'; keys.stick(-1); yield from me.stand(5); keys.stick(); come(60, 1.4); keys.say('LIGHT: CHEST FIRST, INTO THEM'); keys.tap('light'); yield from chest(me, stab(me, 1.2 if L < 3 else .4, 0), max(3, me.x - A.x - me.tip() + 1)); keys.tap('light')
        if L == 1: yield from chest(me, stab(me, 2.4, 1, 1.2, kill=True), max(5, me.x - A.x - me.tip() + 2), 6)
        else: yield from rip(me, stab(me, 1 if L == 2 else .2, 3.4, 1.1, kill=L == 2), me.x - A.x)
        if L == 3: keys.tap('light'); keys.say('THE THIRD: ALL HIS WEIGHT GOES OVER'); yield from heave(me, stab(me, 1.5, 1, 1.2, kill=True))
        yield from me.settle(5); me.dir = 'right'; yield from me.stand(2); keys.say('LIGHT HELD: LEANS ON THEM AND WALKS ON')
        come(5, 2); keys.press('light'); keys.stick(1); yield from lean_on(me, X + (14, 4, -8)[L - 1] - me.x, L); keys.let('light'); keys.stick(); yield from shrug(me); keys.say('LEFT ALONE, IT SINKS BACK INTO HIM'); yield from me.settle(5); me.outto = 0; yield from home(me, X, end=(10, 10, 6)[L - 1])
    return film(c, go())
def a_heavy(L):
    c = Stage(); X = {1: 64, 2: 60, 3: 60}[L]; me = Him(c, X, 62, L); A = Mob(c, X - {1: 38, 2: 41, 3: 44}[L], 62, dir='right'); B = Mob(c, 150, 61); D = Mob(c, 172, 65) if L > 1 else None; E_ = Mob(c, 190, 60) if L > 2 else None; on = driven(me); T0 = {1: 30, 2: 43, 3: 53}[L]; B.way = (X + T0, 61)
    if D: D.way = (X + T0 + 36 - 17 * (L == 3), 64)
    if E_: E_.way = (X + 108, 60)
    def go():
        keys.say('BLOWS HAVE DRIVEN IT OUT'); yield from me.stand(6)
        for i in range(max(2, L)): c.go(ram(A, me, on)); yield from me.stand((22, 22, 18)[L - 1])
        B.speed = B.swift = 2; keys.say('HEAVY: HAULS IT THROUGH HIMSELF, A STEP MORE'); keys.tap('heavy'); yield from haul(me, stab(me, 1.7, (.5, 2.4, .8)[L - 1], 1.2, stun=30), (3.6, 5.6, 7)[L - 1]); yield from me.settle(5); yield from me.stand(5); keys.say('HEAVY HELD: LEANS BACK, THEN FALLS ON IT')
        T = lambda: me.x + me.tip() - 3; c.go(leave(A))
        for i, f in enumerate(q for q in (B, D, E_) if q): f.stunned = 0; f.speed = f.swift = .8; f.way = lambda i=i: (T() + 2 + 18 * i, (60, 66, 59)[i])
        yield from topple(me, stab(me, 1.6, 1.2 + .5 * L, 1.3, kill=True), L, (11, 11, 9)[L - 1], (10, 10, 7)[L - 1]); yield from home(me, X, end=12)
    return film(c, go())
def leave(f): f.look = False; f.stunned = 0; f.held_ = False; f.way = (-30 if f.x < 88 else 206, f.y); f.speed = f.swift = 2.6 if f.loose or f.armless else 1.1; yield
def a_big(L):
    c = Stage(); X = 56; me = Him(c, X, 62, L); G = Mob(c, X + 46, 62, True); me.max = 5; on = driven(me); G.way = beside(me, 1, 25)
    def go():
        keys.say('THE BIG ONE STRIKES: THE SWORD GROWS'); yield from me.stand(1); yield from jab(G, me, on, 9, 34); yield from me.stand(2); yield from jab(G, me, on, 9, 34); G.way = None
        keys.say('LIGHT: IT STICKS IN IT'); keys.tap('light'); G.held_ = True; me.go_ = 1; yield from chest(me, stab(me, .6, 0, 1.3, stun=5), max(3, G.x - me.x - 15)); me.skew = True; G.way = None; yield from me.play(Key(LOW, 5, 0, 'both'))
        keys.say('EACH BLOW IT GIVES HIM DRIVES IT DEEPER')
        def deeper(f): on(f); me.outto = min(me.max, me.outto + 1); G.x = max(G.x, me.x + 15); wound(c, me.x + me.tip() - 9, G.y, 3, L, 1, .7); G.stain += .8; G.stunned = 4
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
        yield from wait(3); G.stain = 3; cloven(c, G); c.jolt = 6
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
    me.rear = True; yield from me.play(Key(P(sink=3, lean=.1, head=(0, 1), near=(4, -8), far=(3, -8), feet=((3, 0), (-4, 0))), 5, 0, 'line', ang=(375 if L > 1 else 330), smear=True)); me.rear = False; me.cut(None); c.jolt = 4 + L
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
    c = me.c; L = me.level; keys.press('heavy', stages); yield from sheathe(me, rise=0); d = me.p; sit = P(sink=4, lean=-.22, head=(0, 2), tilt=16, near=(-9, -9), far=(3, -2), feet=((1, 0), (5, 0)), fall=-10)
    for i in range(stages):
        me.L = LEN[L] * (1 + .14 * (i + 1)); yield from me.play(Key(sit, per - 5, 0, 'both')); me.sheer = 16; splash(c, me.x - 9 * me.f, me.y, 9, 4 + 2 * i); c.thud(me.x - 14 * me.f, me.y, .3); [smoke(c, me.x - 8 * me.f + random.uniform(-4, 4), me.y, 12, 5, 24) for _ in range(1 + L)]; keys.stage(i + 1); me.tremble = 1; yield from me.play(Key(P(**{**vars(sit), 'head': (0, 0), 'tilt': 0}), 5)); me.sheer = -8 * (i % 2); me.tremble = 0
    keys.let('heavy'); me.sheer = 0; yield from me.play(Key(GRAB, 5, 3, 'both')); me.wet = 1; yield from round_cut(me, fn); me.rest = REST[L]; me.restang = ANG[L]
def carry(me, dx, run=False): keys.stick(sgn(dx)); yield from me.go(dx, run=run, hold=dict(near=REST[me.level].near)); keys.stick()
def ready(me, n=6): me.rest = REST[me.level]; me.restang = ANG[me.level]; a = (me.ang + 180) % 360 - 180; me.ang = a if abs(a - me.restang) <= 180 else a - 360 * sgn(a); yield from me.settle(n)
def out_(me): yield from draw(me); ready_ = ready(me, 5); yield from ready_
def start_b(L, X, seed=5): c = Stage(seed=seed); me = Him(c, X, 62, L); armed(me); me.p = me.rest; return c, me
def b_light(L):
    c, me = start_b(L, 58); me.mode = 'back'; me.rest = me.p = P(); me.wet = 1; W = wipe(me); A = Mob(c, 58 + (40, 48, 56)[L - 1], 62); B = Mob(c, 160, 65) if L > 1 else None; D = Mob(c, 180, 59) if L > 2 else None; A.way = lambda: (me.x + me.L + 9, 62); B and setattr(B, 'way', lambda: (max(me.x + me.L + 24, A.x + 18), 65)); D and setattr(D, 'way', (150, 59)); reach_ = me.L * .72 + 14
    B1 = Mob(c, 158, 65) if L == 1 else None; B1 and setattr(B1, 'way', (134, 65))
    def go():
        keys.say('OUT OF HIS BACK THE BLADE COMES BLACK'); yield from me.stand(8); yield from out_(me); yield from carry(me, max(3, A.x - me.x - reach_)); keys.say('EACH CUT WIPES SOME OFF: AN ARM HANGS LOOSE'); keys.tap('light'); yield from drop_cut(me, W, 6); keys.tap('light'); A.stunned = 30; yield from drag_cut(me, W, max(4, A.x - me.x - me.L * .7 - 4))
        if L > 1: A.stunned = 30; keys.tap('light'); yield from (drop_cut(me, W, max(4, A.x - me.x - reach_ + 6)) if L == 2 else run_through(me, wipe(me, 1, 1.6), max(8, A.x - me.x - me.L + 4)))
        else: keys.tap('light'); A.stunned = 30; yield from drop_cut(me, W, max(4, A.x - me.x - reach_ + 6), 6)
        keys.say('THREE, AND IT FALLS OFF: IT CAN NOT STRIKE'); yield from ready(me); c.go(leave(A)); yield from me.stand(6)
        F = [B] if L == 2 else [B, D] if L == 3 else [A]; me.wet = max(me.wet, .4)
        if L == 1: F = [B1]
        keys.say('LIGHT HELD: DRAWS THE FLAT ALONG THEM')
        for i, f in enumerate(F): f.speed = f.swift = 1.3; f.way = lambda i=i: (me.x + 24 + 15 * i, 62 + 3 * i)
        n = 0
        while max((f.x - me.x - 27 - 15 * i for i, f in enumerate(F)), default=0) > 0 and n < 44: n += 1; yield
        keys.press('light'); yield from strop(me, F, (22, 22, 20)[L - 1]); keys.let('light'); keys.say('ALL THE REST AT ONCE. NOW IT IS ONLY IRON'); yield from me.play(Key(me.p, 6)); [c.go(leave(f)) for f in F]; yield from ready(me)
        yield from carry(me, 58 - me.L * .72 + 4 - me.x, True); me.dir = 'right'; keys.say('BACK INTO HIM, WHERE IT TURNS BLACK'); yield from sheathe(me, rise=6); yield from me.stand(6)
    return film(c, go())
def b_heavy(L):
    c, me = start_b(L, {1: 60, 2: 54, 3: 50}[L]); X = me.x; me.wet = 0; W = wipe(me, 1, 1.2, 0, .3, 1.2); A = Mob(c, 140, 62); B = Mob(c, 196, 60) if L > 1 else None; D = Mob(c, -20, 64, dir='right') if L > 1 else None; E_ = Mob(c, -42, 60, dir='right') if L > 2 else None; A.way = lambda: (me.x + me.L + 14, 62); B and setattr(B, 'way', lambda: (me.x + me.L + 34, 59))
    def go():
        keys.say('THE BLADE IS BARE: ONLY IRON'); yield from me.stand(18); keys.say('HEAVY: FALLS BACK ON IT, DRAWS IT BLACK AGAIN'); keys.tap('heavy'); yield from tap_b(me, W); yield from ready(me); yield from me.stand(6); keys.say('HEAVY HELD: TURNS IT IN THE WOUND, LONGER')
        for f, d, y in ((A, 32, 64), (B, 49, 59), (D, -26, 65), (E_, -42, 60)):
            if f: f.speed = f.swift = 1.1 if d > 0 else 2; f.way = lambda d=d, y=y: (me.x + d, y)
        yield from held_b(me, L, wipe(me, L, 1.8, 1, .25, 1.2), 12 if L < 3 else 10); keys.say('ONE CUT ALL ROUND: ALL OF THEM HANG LOOSE' if L < 3 else 'ONE CUT ALL ROUND: ALL OF THEM FALL OFF'); [c.go(after(8, leave(f))) for f in (D, E_) if f]; yield from me.play(Key(me.p, 6)); c.go(ramp(me, 'L', LEN[L], 14)); yield from ready(me, 8); [c.go(leave(f)) for f in (A, B, D, E_) if f]
        yield from wipe_home(me, X); me.dir = 'right'; yield from ready(me, 5); yield from me.stand(8)
    return film(c, go())
def b_big(L):
    c, me = start_b(L, 50); me.wet = 1; G = Mob(c, 112, 62, True); W = wipe(me, 1, .8, 0, .25, 1.3); G.way = lambda: (me.x + 38, 62)
    def go():
        keys.say('THE BIG ONE: ITS HAMMER ARM IS WHAT HE WANTS'); yield from me.stand(10); yield from carry(me, max(3, G.x - me.x - 34)); keys.tap('light'); yield from drop_cut(me, W, 5, 7); keys.say('ONE CUT: IT HANGS. IT STRIKES ALL THE SAME'); yield from me.settle(5); G.way = lambda: (me.x + 26, 62); yield from me.stand(4); yield from jab(G, me, None, 8, 36)
        keys.tap('light'); yield from drag_cut(me, W, 2); keys.say('TWO: IT DROOPS, THE BLOW FALLS SHORT'); yield from me.settle(5); G.x = max(G.x, me.x + 24); yield from jab(G, me, None, 7, 6); keys.press('light'); keys.say('LIGHT HELD: THE THIRD, AND IT IS GONE'); yield from strop(me, [G], 16); keys.let('light'); yield from me.play(Key(me.p, 10)); yield from ready(me); G.way = None; keys.say('NOW IT HAS NOTHING TO STRIKE WITH'); keys.tap('light'); me.wet = 0; yield from run_through(me, stab(me, 2, 0, 1.5), 12); G.stunned = 40; yield from me.play(Key(me.p, 5)); fall_in(c, G); yield from ready(me); yield from carry(me, 50 - me.x, True); me.dir = 'right'; yield from me.settle(4); c.go(ramp(me, 'wet', 1, 8)); yield from me.stand(10)
    return film(c, go())
# c The Cork ---------------------------------------------------------------------------------------------------------------------------------------------------------
GAP = 14; SEA = {1: (42, 21), 2: (52, 33), 3: (62, 47)}      # held: the black stands up this far before him; how long and how high the wave is
def swell(c, me, level, foes, then=None):                       # all the black in one wall: it stands up behind the heap, its crest hangs over them, and it falls flat on them. nothing of it comes near him
    W, H = SEA[level]; x, y, w = me.x + me.f * GAP, me.y - 2, me.f; seed = random.randrange(99); UP, HANG, DOWN = 6, 4, 4; rim, lit = {1: ('n', 'u'), 2: ('p', 'i'), 3: ('b', 'W')}[level]
    peak = [noise2(i, 7, seed) for i in range(40)]; top = lambda X: (max(0, math.sin(math.pi * min(1, max(0, (X + 3) / (W + 6))) ** 1.12)) ** .55) * (.72 + .16 * soft(X * .4, 3, seed) + .17 * peak[int((X + 6) // 6)] * (1 - ((X + 6) % 6) / 6) ** 1.4); nails = [(X + round(2 * noise2(X, seed)), 4 + (4 + 3 * level) * noise2(X, 5, seed)) for X in range(4, W - 2, 7 + level)]
    def d(k, sc):
        if k < UP: a = 1 - (1 - (k + 1) / UP) ** 2.2; q = 0
        elif k < UP + HANG: a = 1.03; q = .1 * (k - UP + 1) / HANG
        else: q = .1 + .9 * ((k - UP - HANG + 1) / DOWN) ** 1.7; a = 1
        px = {}; lip = (3 + level + H * .55 * max(0, q - .1)) * a; low = 13 * q ** 1.5
        for X in range(-3, W + 4):
            t = top(X); crest = -H * t * a * (1 - q ** 1.6) + low * t * .3 + 9 * max(0, q - .5) * (soft(X * .7, 5, seed) - .5); foot = low * math.sin(math.pi * min(1, max(0, (X + 3) / (W + 6)))) ** .5 if q > .1 else 1.5 * soft(X, 0, seed)
            if q > .5:                              # it breaks: no smooth back any more, at last a flat torn splash whose edges are thrown up
                e = min(1, max(0, (X + 3) / (W + 6))); tooth = (1 - abs(((X + seed) % 9) / 4.5 - 1)) ** 1.6 * (.35 + noise2((X + seed) // 9, 11, seed)); s_ = math.sin(math.pi * e) ** .4
                crest = crest * (1 - q) - q * (2 + (3 + 3 * level) * tooth * (.5 + 1.1 * abs(2 * e - 1))) * s_ if q > .9 else crest - (3 + 2 * level) * tooth * s_; foot = foot * (.75 if q < .9 else .32) + 2.5 * soft(X * .6, 13, seed)
            if t < .1: continue
            for Y in range(math.floor(crest), math.ceil(foot) + 1):
                e = Y - crest; run = soft(X * .8 + 2 * math.sin(Y * .13 + seed), (Y - k * 3) * .16, seed)      # it runs upward, in long lines
                px[X, Y] = (lit if soft(X * .5, k * .7, seed + 1) > .6 and q < .7 else rim if q < .7 else 'n') if e < 1 else 'k' if e < lip - 1 else rim if e < lip and run > .3 else ('k' if run > .62 or e < lip + 1.6 else rim if run < .2 and level > 1 else 'n')
        if .5 < a and q < .75:
            for X, l in nails:                      # the crest breaks into nails that hang over them
                t = top(X); y0 = -H * t * a * (1 - q ** 1.6) + low * t + lip - 1; n = l * min(1, (a - .4) * 1.4) * (1 + 1.2 * q)
                for j in range(round(n)):
                    e = j / n; r_ = (1.7 + .35 * level) * (1 - e) + .3
                    for v in range(-round(r_) - 1, round(r_) + 2):
                        if -H * a < y0 + j < 4: px[round(X + v + 2.5 * e * e), round(y0 + j)] = 'k' if abs(v) <= r_ else rim if v < 0 else 'k'
        o = {(w * (X + round(W * (.26 + .5 * q) * (max(0, -Y) / H) ** 1.7)), Y): v for (X, Y), v in px.items()}; sc.put(Cell(ink(o), True), x, y, shadow=False, z=-6 if q <= .1 else 12)      # it leans on ahead, away from him, as it breaks
        sc.flat(Cell({(w * X, Y): 'g' for X in range(0, W) for Y in range(4, 11) if soft(X, Y * 2, seed) > .4 and k > 1 and Y < 5 + 6 * top(X)}), x, y)
    fx(c, UP + HANG + DOWN, d)
    for i in range(UP + HANG + DOWN):
        for f in foes: f.stunned = max(f.stunned, 6); f.shake = 3 < i < UP + HANG; f.sq = 1 if f.big or i < UP + HANG else (.8, .55, .35, .25)[i - UP - HANG]
        if i % 2 == 0: c.burst('nkkk', x + w * W * random.random() * .5, y, 3, 2, 1, 0 if w > 0 else 180, 100, lift=2, shape='chip', rest=0, life=12, bounce=0, streak=0)
        yield
    mid = x + w * W * .55; c.jolt = 5 + level; c.thud(mid, y, .5 + .2 * level)
    for i in range(3 + 2 * level): a = (i + .5) / (3 + 2 * level); c.go(after(i % 3, tongue(c, x + w * W * (.12 + .95 * a), y + 5 * math.sin(i * 2.4), w * (.3 + a), (5 + 4 * level) * (.6 + .5 * noise2(i, seed)), level)))
    c.tar.b = [[x + w * W * (.14 + .25 * i), y + (i % 2) * 3 - 1, 8 + 1.6 * level, c.t - 9, 46 + 3 * i] for i in range(4)]; c.tar.pull = 0
    then and then()
    for f in foes:
        if not f.big: f.sq = 1; f.shake = 0; f.wreck(1.9 + .2 * level, 8, w * .7)
def tongue(c, x, y, lean, h, level):                 # where it slaps down the black stands up once more in single tongues and falls to drops
    seed = random.randrange(99)
    def d(k, sc):
        px = {}; a = math.sin(min(1, (k + 1.5) / 9) * math.pi); n = h * a
        for i in range(round(n) + 1): e = min(1, i / max(1, n)); r_ = (2.4 + .4 * level) * (1 - e) ** .8 + .4; [px.__setitem__((round(lean * 6 * e * e + v), -i), 'k') for v in range(-round(r_), round(r_) + 1) if k < 5 or soft(v + seed, i + k, 4) > (k - 5) * .16]
        o = {p: ({1: 'n', 2: 'p', 3: 'b'}[level] if (p[0] - 1, p[1]) not in px else 'k') for p in px}; sc.put(Cell(ink(o), True), x, y, shadow=False, z=1)
    fx(c, 9, d); c.burst('kkkn', x, y, h * .6, 2, 1.5, None, 360, lift=1.6, rest=0, life=14, bounce=0, streak=4); yield
class Tar:                                          # the black on the grass: what lies near runs together; who stands in it is slow
    def __init__(s, c, me): s.c, s.me, s.b, s.seed = c, me, [], random.randrange(99); c.each.append(s.draw); c.tar = s; s.pull = 0
    def add(s, x, y, r, wait=0, life=150): s.b.append([x, y, r, s.c.t + wait, life])
    def wet(s, x, y): return any(t > q[3] and math.hypot(x - q[0], (y - q[1]) * 2.2) < q[2] * .9 + 3 for q in s.b for t in (s.c.t,))
    def draw(s, sc, t):
        me = s.me; L = me.level; F = {}
        cx, W = me.x + me.f * (GAP + SEA[L][0] * .45), SEA[L][0] * .4
        for q in s.b:
            if s.pull:
                ahead_ = (q[0] - me.x) * me.f; to = (max(cx - W, min(cx + W, q[0])), me.y + 1 + (q[1] - me.y) * .4) if ahead_ > GAP else (q[0] + 30 * me.f, me.y + 9); d = math.dist(q[:2], to) or 1; v = min(d, s.pull * (1.6 if ahead_ < GAP else 1)); q[0] += (to[0] - q[0]) / d * v; q[1] += (to[1] - q[1]) / d * v; q[4] = max(q[4], t - q[3] + 40)
        n = 0
        for f in sorted(s.c.foes, key=lambda f: abs(f.x - me.x)):
            inn = s.wet(f.x, f.y); f.tar += ((9 if f.big else 5.5) * inn - f.tar) * .2
            if s.pull and inn and not f.grip and (f.x - me.x) * me.f > 8:      # what stands in it is taken along, each to a place of its own
                to = (cx + me.f * ((n % 3) * 18 - 16), me.y + (1, 5, -1)[n % 3]) if not f.big else (cx + me.f * 12, me.y - 1); n += 1; d = math.dist((f.x, f.y), to) or 1; v = min(d, s.pull * (.3 if f.big else .8)); f.x += (to[0] - f.x) / d * v; f.y += (to[1] - f.y) / d * v; f.stunned = max(f.stunned, 3); f.shake = v > .3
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
    c = me.c; yield from me.play(Key(wind, wn, -2, 'both')); g = [(f.x - me.x) * me.f for f in ahead(c, 44, 12, -2)]; go = max(3, min(18, min(g) - 15)) if g else go; yield from me.play(Key(blow, n, go, 'into', smear=True)); got = ahead(c, r, 10, -2)
    for f in got: hurt(f)
    if got: spurt(me); c.jolt = 2 + me.level
    yield from me.play(Key(blow, hold))
FIST = (P(sink=2, lean=-.18, head=(0, 1), near=(-9, -7), far=(5, -6), feet=((-5, 0), (3, 0))), P(sink=2, lean=.3, head=(0, 1), near=(12, -8), far=(-5, -4), feet=((-7, 0), (6, 0))))
RAM = (P(sink=3, lean=-.12, head=(-1, 1), near=(-5, -2), far=(-4, -3), feet=((-3, 0), (4, 0))), P(sink=2, lean=.55, head=(-2, 1), near=(-1, -3), far=(-7, -6), feet=((-10, 0), (5, 0))))
BUTT = (P(sink=2, lean=-.2, head=(-2, 0), tilt=-14, near=(-7, -4), far=(-4, -5), feet=((-3, 0), (4, 0)), fall=-12), P(sink=3, lean=.35, head=(3, 3), tilt=30, near=(-8, -6), far=(-6, -7), feet=((-6, 0), (5, 0)), fall=14))
def blow_(me, vx, up=0, size=1.0, kill=False):
    def on(f):
        w = me.f; x = f.x - w * f.w * .7; me.c.burst('spark', x, f.y + 1, f.high, 4 + 2 * me.level, 2.4, 0 if w > 0 else 180, 100, lift=1.2, life=12); slashmark(me.c, f, 90 - 20 * w, 6 + 2 * me.level); f.hit(vx * w, 0, up, 18, scrap=False)
        if kill and not f.big: f.off(w, max(2.4, vx), max(.7, up))
    return on
def gush(me, power, hit):                            # heavy: it is out, and what was behind it comes: a thick black throw ahead
    c = me.c; L = me.level; me.mine = True; yield from me.play(Key(GRAB, 7, -2, 'both')); me.mode = 'hand'; me.wet = 1; me.ang = 26; R = 16 + 9 * power; seed = random.randrange(99); x0, y0, w = me.x, me.y, me.f; done = set(); T = 15
    a = P(sink=2, lean=-.2, head=(-2, 0), tilt=-8, near=(-6, -17), far=(-7, -4), feet=((-6, 0), (5, 0)), fall=-8)
    def d(k, sc):                                   # one thick rope of it, torn open at its end into three heads and drops that run ahead
        px = {}; h = min(1, (k + 1.4) / 6); t0 = max(0, (k - 4) / (T - 4)) ** 1.3; W = 2 + .5 * power + .5 * L; at = lambda q: (3 + R * q, -8 - (8 + power) * math.sin(math.pi * min(1, q * 1.02)) * .75 + 8 * q * q)
        def blob(x_, y_, r_):
            for a in range(-math.ceil(r_), math.ceil(r_) + 1):
                for b in range(-math.ceil(r_), math.ceil(r_) + 1):
                    if a * a + b * b * 1.2 <= r_ * r_: px[round(x_ + a), round(y_ + b)] = 'k'
        for i in range(round(t0 * 70), round(h * 70)):
            q = i / 70; X, Y = at(q); thin = min(1, (q - t0) * 5 + .15); g = W * (.45 + .75 * q) * (.55 + .8 * soft(i * .8 - k * 4, 3, seed)) * thin; blob(X, Y + (soft(i * .5, 7 + k, seed) - .5) * 3, max(.8, g))
        X, Y = at(h); fall = 1 if h < 1 else max(0, 1 - (k - 5) * .16)
        for n, (a, l, r_) in enumerate(((-34, 1.0, .62), (4, 1.5, .75), (38, .9, .55))):
            for j in range(7): e = j / 6; m = math.radians(a + 26 * h + 18 * e); blob(X + math.cos(m) * l * W * 1.5 * e, Y + math.sin(m) * l * W * 1.5 * e, max(.7, W * r_ * (1 - e * .8) * fall))
            blob(X + math.cos(math.radians(a + 40)) * W * (2.4 + .5 * n), min(1, Y + math.sin(math.radians(a + 40)) * W * 2.2), 1.3 * fall) if k < 9 and fall > .3 else None
        rim, lit = {1: ('n', 'n'), 2: ('p', 'i'), 3: ('b', 'W')}[L]; o = {}
        for (X, Y), v in px.items():
            if Y > 4: continue
            up_ = (X, Y - 1) not in px; o[X, Y] = (lit if (X - k * 5) % 13 < 5 else rim) if up_ and soft(X * .7, k, seed) > .3 else rim if (X, Y - 2) not in px and soft(X * .6 - k * 2, 5, seed) > .55 else 'k'
        sc.put(Cell(ink({(w * x, y): v for (x, y), v in o.items()}), True), me.x, y0 + 3, shadow=False, z=1.4)
    fx(c, T, d); c.jolt = 3 + L; n = max(2, round(R / 9))
    for i in range(n): c.tar.add(x0 + w * (12 + (R + 4) * i / max(1, n - 1)), y0 + 1 + random.uniform(-3, 3), 6.2 + L * .6 + (i == n - 1) * 1.6 * L, 4 + i)
    def run():
        for k in range(12):
            for f in list(c.foes):
                if f not in done and not f.hidden and abs(f.y - y0) < 11 and 0 < (f.x - x0) * w < 6 + (R + 6) * min(1, (k + 1) / 6): done.add(f); hit(f); f.stain = min(3, f.stain + 2); splash(c, f.x, f.y, f.high, 7, 0 if w > 0 else 180, 2.2)
            yield
    c.go(run()); yield from me.play(Key(a, 3, -2, 'snap', ang=-150, smear=True), Key(a, 8 + L, -3, 'out')); me.mine = False
def drive_in(me, stages, per=12, then=None):                    # heavy held: both hands on the grip, to the hilt: all the black comes home, and brings them
    c = me.c; L = me.level; keys.press('heavy', stages); me.mine = True; n0 = me.notchto; yield from me.play(Key(P(sink=3, lean=.1, head=(1, 2), near=(-10, -12), far=(-7, -14), feet=((-5, 0), (5, 0))), 7, 0, 'both'))
    for i in range(stages):
        me.notchto = n0 * (1 - (i + 1) / (stages + 1)); c.tar.pull = 1.5 + .5 * i; c.thud(me.x, me.y, .35); yield from me.play(Key(P(sink=4, lean=.26 + .04 * i, head=(1, 2), tilt=8, near=(-8, -10), far=(-5, -11), feet=((-6, 0), (5, 0))), 4, 0, 'snap')); keys.stage(i + 1); me.tremble = i == stages - 1; yield from me.play(Key(P(sink=3, lean=.12, head=(1, 2), near=(-10, -12), far=(-7, -13), feet=((-6, 0), (5, 0))), per - 4, 0, 'both'))
    keys.let('heavy'); me.tremble = 0; me.notchto = 0; c.tar.pull = 5; yield from me.play(Key(P(sink=4, lean=.34, head=(1, 3), tilt=14, near=(-7, -9), far=(-4, -10), feet=((-7, 0), (5, 0))), 4, 0, 'into')); c.jolt = 3 + L; c.thud(me.x, me.y, .5)
    foes = [f for f in c.foes if not f.hidden and GAP * .6 < (f.x - me.x) * me.f < GAP + SEA[L][0] + 12 and abs(f.y - me.y) < 14]; brace = P(sink=3, lean=-.06, head=(-1, 1), near=(-9, -10), far=(-4, -4), feet=((-6, 0), (4, 0))); c.tar.pull = 0; c.tar.b = [[q[0], q[1], q[2] * .8, q[3], q[4]] for q in c.tar.b]
    c.go(swell(c, me, L, foes, then)); yield from me.play(Key(brace, 9, -1, 'both'), Key(brace, 5)); me.took = foes; yield from me.play(Key(P(**{**vars(brace), 'sink': 4, 'lean': .1}), 3, 0, 'snap'), Key(P(**{**vars(brace), 'sink': 3}), 5)); me.mine = False
def lane(me, dx):                                    # light held: he walks, it runs out of him
    c = me.c; s = [0]
    def pour():
        x = me.x
        while s[0] == 0:
            if abs(me.x - x) > 5: x = me.x; c.tar.add(x - 9 * me.f, me.y + 1 + random.uniform(-2, 2), 5.5 + me.level * .6, 2); c.burst('kkkn', x - 9 * me.f, me.y + 1, 9, 2, .8, None, 360, lift=.4, life=10, rest=0, bounce=0, streak=4)
            yield
    c.go(pour()); keys.stick(sgn(dx)); yield from me.go(dx); keys.stick(); s[0] = 1
def start_c(L, X): c = Stage(); me = Him(c, X, 62, L); Tar(c, me); return c, me
def combo(me, F, L, soft_=1, quick=0, kill=False):
    fs = [(FIST, 3, 7, 17, blow_(me, 1.3 * soft_)), (RAM, 3, 13, 17, blow_(me, 2.4 * soft_, 1.6, 1.2)), (BUTT, 3, 8, 17, blow_(me, 1.5, 0, 1.5, kill))][:max(2, L)]
    for (w, b), n, go, r, h in fs: g = [f for f in F if not f.hidden]; keys.tap('light'); yield from body(me, w, b, n, max(3, min(go + 6, (min(g, key=lambda f: abs(f.x - me.x)).x - me.x) * me.f - 15)) if g else go, r, h, 8 - quick, 4 - quick // 2)
def c_light(L):
    c, me = start_c(L, 74); A = Mob(c, 118, 62); B = Mob(c, -18, 64, dir='right', speed=1.1); D = Mob(c, 196, 60, speed=1.4) if L > 1 else None; A.way = lambda: (me.x + 19, 62); B.way = (18, 64); E_ = Mob(c, -40, 60, dir='right', speed=1.1) if L > 2 else None
    def go():
        keys.say('THE SWORD HOLDS SOMETHING BACK'); yield from me.stand(12); keys.say('LIGHT: EACH HIT JOLTS IT A NOTCH OUT'); yield from combo(me, [A], L); A.way = (A.x, 62); yield from me.settle(5); keys.say('WHAT RUNS OUT BEHIND HIM MAKES THEM SLOW'); B.way = beside(me, -1, 21); E_ and setattr(E_, 'way', beside(me, -1, 46, -4)); D and setattr(D, 'way', lambda: (me.x + 27, 61)); yield from me.stand((26, 14, 8)[L - 1])
        keys.tap('light'); yield from body(me, *RAM, 3, max(4, A.x - me.x - 15), 17, blow_(me, 2.2, 1.4, 1.3, kill=True)); yield from me.settle(4); keys.say('LIGHT HELD: WALKS AND LETS IT RUN'); me.dir = 'left' if False else me.dir; keys.press('light')
        D and c.go(leave(D)); yield from lane(me, 128 - me.x if me.x < 118 else 12); keys.let('light'); yield from me.settle(4); me.dir = 'left'; yield from me.stand(4); keys.say('THEY STICK IN IT, AND HE COMES BACK'); near_ = max((f for f in (B, E_) if f), key=lambda f: f.x); keys.stick(-1); yield from me.go(min(-2, near_.x + 24 - me.x), run=True); keys.stick(); keys.tap('light'); yield from body(me, *(BUTT if L == 3 else FIST), 3, max(3, me.x - near_.x - 15), 18, blow_(me, 1.5, 0, 1.4, kill=True)); yield from me.settle(5); me.notchto = 0; c.go(leave(B)); E_ and c.go(leave(E_)); yield from home(me, 74, end=10); 
    return film(c, go())
def c_heavy(L):
    X = {1: 58, 2: 50, 3: 44}[L]; c, me = start_c(L, X); A = Mob(c, X + 36, 62); B = Mob(c, 150, 60); D = Mob(c, 196, 65) if L > 1 else None; A.way = lambda: (me.x + 20, 62); B.way = lambda: (max(me.x + 50, X + 60), 59); D and setattr(D, 'way', lambda: (max(me.x + 66, X + 78), 65))
    def go():
        keys.say('EACH HIT JOLTS IT A NOTCH OUT'); yield from me.stand(6 if L < 3 else 3); yield from combo(me, [A], L, .7); yield from me.settle(4); keys.say('HEAVY: TEARS IT OUT, AND THE BLACK COMES'); keys.tap('heavy'); yield from gush(me, me.max, lambda f: f.hit(1.2 * me.f, 0, .8, 26, scrap=False)); keys.say('IT IS EMPTY. HE PUTS THE SWORD BACK'); yield from sheathe(me)
        for i, f in enumerate(f for f in (A, B, D) if f): f.way = (me.x + 30 + 18 * i, (62, 66, 60)[i]); f.speed = f.swift = 2
        keys.say('HEAVY HELD: IN TO THE HILT. THE BLACK RISES'); yield from me.stand(2); yield from drive_in(me, L, 12 if L < 3 else 10); keys.say('ONE WAVE OVER ALL THAT STOOD IN IT'); yield from me.settle(6); [c.go(leave(f)) for f in (A, B, D) if f and not f.hidden]; yield from me.stand(6 if L < 3 else 1); yield from home(me, X, end=12 if L < 3 else 5)
    return film(c, go())
def over_(c, G, w):                                  # its legs are gone from under it: it goes over away from him and falls in on itself
    for i in range(11): G.lean = .62 * w * ss((i + 1) / 11) ** 1.5; G.x += .5 * w; G.stunned = 9; yield
    c.thud(G.x + 9 * w, G.y, 1.1); c.jolt = 7; fall_in(c, G, 12, 16, .9 * w)
def c_big(L):
    X = 60; c, me = start_c(L, X); G = Mob(c, X + 44, 62, True, speed=.7); G.way = lambda: (me.x + 26, 62)
    def go():
        keys.say('THE BIG ONE DOES NOT BUDGE'); yield from me.stand(8); yield from combo(me, [G], 2); c.go(jab(G, me, None, 9, 34)); yield from me.settle(5); yield from me.stand(2); keys.tap('light'); yield from body(me, *BUTT, 3, max(3, G.x - me.x - 17), 20, blow_(me, 1, 0, 1.5)); yield from me.settle(4); keys.say('HEAVY: THE BLACK, UP TO ITS KNEES'); keys.tap('heavy'); yield from gush(me, 4, lambda f: f.hit(3, 0, 0, 20, scrap=False)); keys.say('IT CAN HARDLY WALK'); G.way = lambda: (me.x + 46, 62); yield from sheathe(me); yield from me.stand(2)
        keys.say('HEAVY HELD: ONE WAVE, AND ITS LEGS ARE GONE'); yield from drive_in(me, 2, 9, lambda: c.go(over_(c, G, 1))); yield from me.settle(6); yield from home(me, X, end=7)
    return film(c, go())
# the whole fights, level 3 -----------------------------------------------------------------------------------------------------------------------------------------
def a_fight(L):
    c = Stage(); X = 72; me = Him(c, X, 62, L); on = driven(me); B = Mob(c, X - 42, 62, dir='right'); A = Mob(c, 152, 61); D = Mob(c, 196, 64); G = Mob(c, 216, 60, True, speed=.9)
    def go():
        A.speed = A.swift = 1.5; A.way = (X + 52, 61); keys.say('A BLOW IN THE BACK: THE SWORD COMES OUT'); yield from me.stand(2); c.go(ram(B, me, on, 5)); yield from me.stand(12)
        keys.tap('light'); keys.say('LIGHT: NOT FAR ENOUGH YET'); yield from chest(me, stab(me, .8, 0), 5, 6); c.go(ram(B, me, on, 4, 13)); yield from me.settle(4); yield from me.stand(4)
        keys.say('ONE MORE BLOW, AND IT REACHES'); D.speed = D.swift = 1.4; D.way = (X + 82, 64); keys.tap('light'); yield from chest(me, stab(me, .5, 0), max(5, A.x - me.x - me.tip() + 2), 6); keys.tap('light'); yield from rip(me, stab(me, 1, 3.6, 1.2, kill=True), A.x - me.x)
        me.dir = 'left'; keys.say('THE LURCH: BLOWS LAND, HE GOES ON'); keys.stick(-1); D.way = lambda: (me.x + 42, 62); B.way = None; c.go(after(9, ram(D, me, on, 4, 12))); yield from me.dash(-12); keys.stick(); B.stunned = 0
        keys.say('HEAVY: HAULS IT RIGHT THROUGH HIMSELF'); B.held_ = False; B.speed = B.swift = 2; B.way = lambda: (me.x - 54, 62); G.way = (152, 61); keys.tap('heavy'); yield from haul(me, stab(me, .9, 2.2, 1.2, kill=True), 7, 8);  me.dir = 'right'; keys.say('LIGHT HELD: LEANS ON IT AND WALKS ON'); D.stunned = 0; D.speed = D.swift = 1.6; D.look = True; D.way = lambda: (me.x + me.tip() + 3, 62)
        keys.press('light'); keys.stick(1); yield from lean_on(me, 6, 1); keys.let('light'); keys.stick(); yield from shrug(me, 1.4, 1.6)
        keys.say('HEAVY HELD: HE FALLS ON THE BIG ONE'); G.way = lambda: (me.x + 46, 61); G.speed = G.swift = 1.3; c.go(cleave(G)); yield from topple(me, stab(me, .5, 0, 1.6), 3, 4, 3); yield from home(me, X, end=3)
    def cleave(G):
        while not me.dug: yield
        yield from wait(5); G.stain = 2; G.hidden or cloven(c, G); c.stop = 2; c.flash = 1
    return film(c, go())
def b_fight(L):
    c, me = start_b(L, 48); me.wet = 0; X = me.x; W = wipe(me); A = Mob(c, 136, 62); B = Mob(c, 200, 66); D = Mob(c, 226, 60); G = Mob(c, -46, 61, True, dir='right', speed=.8); A.way = lambda: (max(116, me.x + 48), 62)
    def go():
        keys.say('BARE IRON. HEAVY: BLACK AGAIN, OUT OF HIM'); yield from me.stand(2); keys.tap('heavy'); yield from tap_b(me, W); keys.say('LIGHT, AND LIGHT: THREE, ITS ARM FALLS OFF'); keys.tap('light'); A.stunned = 30; yield from drag_cut(me, W, max(4, A.x - me.x - 33)); keys.tap('light'); A.stunned = 30; G.way = (10, 61); yield from run_through(me, wipe(me, 1, 1.4), max(6, A.x - me.x - me.L + 6)); yield from ready(me, 3); c.go(leave(A))
        keys.say('THE LURCH, AND A CUT THAT MISSES'); keys.stick(-1); yield from me.dash(-13); keys.stick(); G.way = lambda: (min(me.x - 60, 34), 61); keys.tap('light'); yield from drop_cut(me, W, 2, 6); B.way = lambda: (me.x + 30, 67); D.way = lambda: (me.x + 46, 59); B.speed = B.swift = D.speed = D.swift = 2.2; G.way = lambda: (me.x - 45, 60); G.speed = G.swift = 1.1
        keys.say('HEAVY HELD: BACK INTO HIM, AND ALL ROUND'); yield from held_b(me, 3, wipe(me, 3, 1.8, 1, .3, 1.3), 7); c.flash = 1; keys.say('WHAT THEY STRUCK WITH LIES IN THE GRASS'); [c.go(after(9, leave(f))) for f in (B, D)]
        c.go(ramp(me, 'L', LEN[L], 8)); keys.tap('light'); G.way = None; yield from run_through(me, stab(me, 2, 0, 1.6), max(6, me.x - G.x - me.L + 8)); G.stunned = 40; fall_in(c, G); yield from ready(me, 3); yield from wipe_home(me, X); me.dir = 'right'; yield from ready(me, 5); yield from me.stand(4)
    return film(c, go())
def c_fight(L):
    X = 94; c, me = start_c(L, X); A = Mob(c, X - 58, 62, dir='right'); D = Mob(c, X + 60, 61); B = Mob(c, 200, 66); G = Mob(c, 232, 60, True, speed=.9); A.way = lambda: (me.x - 25, 62); me.dir = 'right'
    def go():
        keys.say('THE LURCH, AND THREE BLOWS'); yield from me.stand(3); keys.stick(-1); D.way = lambda: (me.x + 46, 61); D.speed = D.swift = 1.1; yield from me.dash(-9); keys.stick(); yield from combo(me, [A], 3, .4, 2, True); keys.say('LIGHT HELD: WHO FOLLOWS HIM STICKS IN IT'); D.way = lambda: (me.x + 24, 61); D.speed = D.swift = 2; keys.press('light'); c.go(after(6, jab(D, me, None, 5, 40))); yield from lane(me, -8); keys.let('light'); yield from me.settle(4)
        me.dir = 'right'; B.way = lambda: (me.x + 58, 66); B.speed = B.swift = 2; keys.say('HEAVY: OUT WITH ALL OF IT'); yield from me.stand(3); keys.tap('heavy'); G.way = (me.x + 104, 60); yield from gush(me, 5, lambda f: f.hit(.9 * me.f, 0, .8, 24, scrap=False)); yield from sheathe(me, rise=5)
        for i, f in enumerate((D, B)): f.way = (me.x + 28 + 18 * i, 61 + 5 * i); f.speed = f.swift = 2
        G.way = (me.x + 63, 60); G.speed = G.swift = 1.6; keys.say('HEAVY HELD: IT STANDS UP, AND FALLS ON THEM'); yield from drive_in(me, 3, 8, lambda: (setattr(c, 'flash', 1), c.go(over_(c, G, 1)))); yield from me.settle(5); keys.say('AND THE GRASS IS EMPTY'); yield from me.stand(7); yield from home(me, X, end=8)
    return film(c, go())
SCENES = {n: globals()[n] for n in ('arms', *(f'{k}_{q}' for k in 'abc' for q in ('light', 'heavy', 'big', 'fight')))}; LEVELS = {k + '_big': (2,) for k in 'abc'} | {k + '_fight': (3,) for k in 'abc'}
