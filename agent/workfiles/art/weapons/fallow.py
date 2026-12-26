# fallow.py: the poison scythe at three levels (straw, hemlock, blight) and its three sets: a the swathe, b walks backward, c carried off
from arms import *
import keys
from show import shatter
Q = .55                                                 # the ground as the camera sees it: this much of its depth is left
def fx(c, n, fn): t0 = c.t; c.each.append(lambda sc, t: fn(sc, t - t0) if 0 <= t - t0 < n else None)
def later(c, n, fn):
    def g():
        for _ in range(n): yield
        fn()
    c.go(g())
def edged(px, tone='p'):                                # the loved drops' outline, purple in place of ink
    o = dict(px)
    for x, y in px:
        for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)): o.setdefault(q, tone)
    return o
# ---- the scythe. a pose is what the camera sees of it: the head's place round his ground point, e1 the way the blade points, e2 the way its edge looks
POLE = (22, 26, 30); LONG = (17, 22, 29); DEEP = (6, 9, 13); BUTT = (3, 6, 7)
def air(ang, r, way=1): a = math.radians(ang); return 'a', ang, r, way
def low(th, r, way=1, up=2): return 'f', th, r, way, up     # the blade lies along the grass, th 0 right 90 to the viewer
def seen(p, hand, lift=0):
    if p[0] == 'v': return p[1:]
    a = math.radians(p[1]); u, v = math.cos(a), math.sin(a); r, w = p[2], p[3]
    if p[0] == 'a': return hand[0] + u * r, hand[1] + v * r, -w * v, w * u, -u, -v
    return u * r, v * r * Q - p[4], -w * v, w * u * Q, -u, -v * Q
def mix(p, q, k, hand):
    if p[0] == q[0] != 'v' and p[3] == q[3]: return tuple(lerp(a, b, k) if isinstance(a, (int, float)) else a for a, b in zip(p, q))
    return ('v', *(lerp(a, b, k) for a, b in zip(seen(p, hand), seen(q, hand))))
def steel(l, p, q):                                     # p along the blade from the heel, q across it, plus the edge's side
    L, D = LONG[l - 1], DEEP[l - 1]
    if p < -4 or p > L + 1: return
    k = max(0, p / L); q -= D * k ** 1.9; w = ((2.2, 2.6, 3.4)[l - 1] * (1 - k ** 2.2) + .5) if p >= 0 else 2.2
    if l == 1:
        if p < 0: return ('s' if int(p * 1.0 + 9) % 2 else 'o') if abs(q) < 2.6 else None          # the straw band that ties it on
        return None if abs(q) > w else 'W' if q > w - 1.1 else 's' if q > w - 2.2 else 'u' if q < -w + 1.2 or noise2(int(p), int(q + 9), 4) < .22 else 'o'
    if l == 2:
        if p < 0: return 'g' if abs(q) < 2.4 else None
        if -w - 1.6 < q < -w + .4 and 3 < p < L * .8 and int(p) % 6 < 2: return 'l'                # small leaves off its back
        return None if abs(q) > w else 'W' if q > w - 1.2 else 'l' if q > w - 2.6 else 'n' if q < -w + 1.1 else 'g' if noise2(int(p), int(q + 9), 6) > .16 else 'u'
    t = 2.6 - (p % 5) * .62
    if p > 1 and -w - max(0, t) < q <= -w + .3 and p < L * .86: return 'n'                          # its back stands in thorns
    if p < 0: return ('W' if q < 0 else 'y') if abs(q) < 3 else None                               # held by a bone
    if abs(q) > w: return
    if abs(q + .5) < 1 and p > 4 and int(p) % 7 in (0, 1) and p < L * .8: return 'i'                # boils in the fuller, purple round them
    return 'W' if q > w - 1.2 else 'l' if q > w - 2.8 else 'p' if q > -w + 2.4 and int(p) % 7 in (6, 2) else 'n' if q < -w + 2.6 else 'g'
def blade(l, e1x, e1y, e2x, e2y):
    det = e1x * e2y - e1y * e2x
    if abs(det) < .34: e2x, e2y = e2x - e1y * .4 * (1 if det >= 0 else -1), e2y + e1x * .4 * (1 if det >= 0 else -1); det = e1x * e2y - e1y * e2x; det = det if abs(det) > .2 else .2 * (1 if det >= 0 else -1)
    R = LONG[l - 1] + 6; px = {}
    for x in range(-R, R + 1):
        for y in range(-R, R + 1): c = steel(l, (x * e2y - y * e2x) / det, (e1x * y - e1y * x) / det); c and px.__setitem__((x, y), c)
    return ink(px)
_blades = {}
def blade_(l, *e):
    k = (l, *(round(v * 24) for v in e)); 
    if k not in _blades: _blades[k] = blade(l, *(v / 24 for v in k[1:]))
    return _blades[k]
def pole(l, hx, hy, x, y):                              # from the butt behind the hand to the head: ash wood | a green stalk | a black one with bone knuckles
    d = math.hypot(x - hx, y - hy) or 1; u, v = (x - hx) / d, (y - hy) / d; b = BUTT[l - 1] * min(1, d / 14); n = round((d + b) * 1.5); px = {}; nub = {}
    for i in range(n + 1):
        t = i / n; e = t * (d + b) - b; o = math.sin(t * math.pi * 2) * (1.1, .7, 1.4)[l - 1] * min(1, d / 16); X, Y = hx + u * e - v * o, hy + v * e + u * o; X, Y = round(X), round(Y); s = (1, 0) if abs(v) > abs(u) else (0, 1)
        if l == 1: a, z = ('s' if int(e) % 7 else 'o'), 'u'
        elif l == 2: a, z = ('l' if int(e) % 6 in (0, 1) else 'g'), 'w'
        else: a, z = ('y' if int(e) % 8 == 0 else 'n'), ('W' if int(e) % 8 == 0 else 'w')
        px[X, Y] = a; px[X + s[0], Y + s[1]] = z
        if l == 3 and int(e) % 8 == 4 and 2 < e < d - 4: nub[X + round(-v * 2), Y + round(u * 2)] = 'y'
        if l == 2 and int(e) % 9 == 3 and 0 < e < d - 3: k = 1 if int(e) % 18 == 3 else -1; nub.update({(X + round(-v * j * k), Y + round(u * j * k) - (j > 2)): 'l' for j in (1, 2, 3)})
        if abs(e - d * .55) < .6 or abs(e) < .6: nub.update({(X + round(-v * j), Y + round(u * j)): ('u', 'w', 'W')[l - 1] for j in (1, 2, 3)})        # the two grips
    return ink({**nub, **px})
CARRY = {1: (air(-146, 21, -1), (3, -10), True), 2: (air(-84, 25, 1), (7, -9), False), 3: (low(158, 31, 1, 3), (-3, -7), True)}
class Scythe:
    def __init__(s, l): s.l, s.reach, s.t, s.p, s.drop, s.at_, s.smear = l, POLE[l - 1], 0, CARRY[l][0], 0, None, None
    def tip(s, h):                                      # the blade's point in the world: x, y of the ground, up
        x, y, a, b, u, v = seen(s.p, h.hand()); L, D = LONG[s.l - 1], DEEP[s.l - 1]; x, y = x + a * L + u * D, y + b * L + v * D
        return (h.x + x, h.y + y + 2, 2) if s.p[0] == 'f' else (h.x + x, h.y + 1, max(0, -y + h.lift))
    def live(s, h):
        s.t += 1; c = h.c
        if not h.held: return
        x, y, up = s.tip(h); calm = h.act in ('idle', 'move', 'run')
        if s.l == 1 and s.t % 9 == 0: c.bit(x - 3 * h.f, y, up + 5, -.15, 0, 0, .05, 40, 'sso', shape='quill', sway=.4, rest=16, glow=False)
        if s.l == 2 and calm:                           # a drop swells at the point and falls
            s.drop += 1
            if s.drop > 24: s.drop = 0; Drop(c, x, y, max(2, up - 2), 0, 0, 0, 2.2)
        if s.l == 3 and s.t % 4 == 0: hx, hy, *_ = seen(s.p, h.hand()); c.bit(h.x + hx + random.uniform(-8, 8), h.y + 1, max(1, -hy + random.uniform(-4, 5)), random.uniform(-.15, .15), 0, .25, 0, 34, 'iippn', shape='flake', sway=.35, drag=.98)
        if s.l == 3 and calm and s.p[0] == 'f' and abs(h.vx) + abs(h.vy) > .4: hx, hy, *_ = seen(s.p, h.hand()); dead(c, h.x + hx + random.uniform(-2, 2), h.y + hy + 2 + random.uniform(-1, 1), random.uniform(2, 4.4), random.randrange(26, 60), s.t)
    def draw(s, h, at, ang):
        x, y, *e = seen(s.p, at); q = {**pole(s.l, at[0], at[1], x, y)}; X, Y = round(x), round(y); q.update({(a + X, b + Y): v for (a, b), v in blade_(s.l, *e).items()})
        if s.l == 1:                                    # the loose ends of the straw band, they swing late
            o = {}
            for i, k in enumerate((-2, 0, 2)): [o.__setitem__((X + k + round(math.sin(s.t * .22 + i) * j * .3 - (h.vx or 0) * j * .16), Y - 1 + j), 'so'[j > 4]) for j in range(8 + i % 2)]
            q = {**q, **ink(o)}
        if s.l == 2 and s.drop > 6:
            tx, ty = x + e[0] * 22 + e[2] * 9, y + e[1] * 22 + e[3] * 9; r = min(2.4, (s.drop - 4) / 8); q.update({(a + round(tx), b + round(ty) + 2): v for (a, b), v in drop_(r, 0, 1).items()})
        return {p: v for p, v in q.items() if h.dir == 'up' or h.reel or not (-6 < p[0] < 7 and -22 < p[1] < -10)}      # never over his face
# ---- the poison: his loved spurts, small and dark: a purple belly with one white px in an ink rim, never over the foe, gone where they land
@functools.lru_cache(maxsize=2000)
def _drop(big, a):
    u, v = math.cos(math.radians(a)), math.sin(math.radians(a)); q = {(round(.5 - u * j), round(.5 - v * j)): 'p' for j in ((2,), (2, 3))[big]}
    q.update({(1, 0): 'p', (0, 1): 'p', (1, 1): 'l' if big else 'p', (0, 0): 'W'}); return edged(q, 'k')
def drop_(r, vx, vy): return _drop(r >= 2, round(math.degrees(math.atan2(vy, vx)) / 30) * 30)
class Drop:
    def __init__(s, c, x, y, up, vx, vy, vu, r, g=.26, rest=9, wait=0, z=-14):
        s.c, s.x, s.y, s.up, s.vx, s.vy, s.vu, s.r, s.g, s.rest, s.lie, s.wait, s.z = c, x, y, up, vx, vy, vu, r, g, rest, 0, wait, z; c.wet = getattr(c, 'wet', 0)
        if c.wet < 8 + 3 * c.me.l: c.wet += 1; c.each.append(s)
        s.mark = c.wet % 2
    def __call__(s, sc, t):
        if s.wait > 0: s.wait -= 1; return
        if s.lie > s.rest: return
        if s.up > 0 or s.vu > 0:
            s.x += s.vx; s.y += s.vy; s.up += s.vu; s.vu -= s.g
            if s.up > 0: sc.put(Cell(drop_(s.r, s.vx, s.vy - s.vu), True), s.x, s.y, lift=s.up, shadow=False, z=s.z); return
            s.up = s.vu = 0; s.c.wet -= 1
            if not s.mark: s.lie = 99; return
        s.lie += 1; sc.flat(Cell(SPLAT[(s.lie > 3) + (s.lie > 6)], True), s.x, s.y)
SPLAT = ({(-2, 0): 'p', (-1, 0): 'k', (0, 0): 'l', (1, 0): 'p', (-1, -1): 'p', (0, 1): 'k', (3, -1): 'p'}, {(-3, 0): 'p', (-1, 0): 'p', (0, 0): 'k', (2, 0): 'p', (0, 1): 'p', (4, -1): 'n'}, {(-3, 0): 'n', (0, 1): 'n', (3, 0): 'n'})
def spurt(c, x, y, up, l, n=None, power=1.0, way=None, wide=360):      # many small ones, in every direction, out from its outline
    n = min(n or 99, (6, 8, 10)[l - 1])
    for i in range(n): a = math.radians((way if way is not None else -90) + ((i + .5) / n - .5) * wide + random.uniform(-14, 14)); p = power * random.uniform(1.6, 3); Drop(c, x + math.cos(a) * 8, y, max(1, up - math.sin(a) * 6), math.cos(a) * p, math.sin(a) * p * .25, 1.1 - math.sin(a) * random.uniform(.8, 1.9) * power ** .5, random.choice(((1, 1, 2), (1, 2), (1, 2, 2))[l - 1]))
SICK = {'o': 'i', 's': 'W', 'e': 'W', 'r': 'p', 'u': 'p', 'l': 'i', 'g': 'p'}
class Ill:                                              # poisoned: each few px it goes cost it, that is seen where it goes
    def __init__(s, c, f, l, step=15): s.c, s.f, s.l, s.step, s.last, s.way, s.t, s.on, s.cost, s.pale = c, f, l, step, (f.x, f.y), 0, 0, 1, 0, 4; f.ill = s; c.each.append(s)
    def pay(s, n): f = s.f; s.way = 0; s.cost += 1; s.pale = 4; spurt(s.c, f.x, f.y, f.high * .7 + f.lift, s.l, n, .9); blot(s.c, f.x, f.y + 1, s.l)
    def __call__(s, sc, t):
        f = s.f; s.t += 1
        if f.hidden: return
        s.way += min(6, math.hypot(f.x - s.last[0], f.y - s.last[1])); s.last = (f.x, f.y); s.pale -= 1
        if f.grip: s.way = 0
        if s.way > s.step: s.pay((3, 3, 4)[s.l - 1])
        if not getattr(f, 'wilts', 0): f.tint = SICK if s.pale > 0 else None
def poison(h, f, n=None, power=1.0, way=None):
    spurt(h.c, f.x, f.y, f.high * .7 + f.lift, h.l, n, power, way, 360 if way is None else 150)
    if not getattr(f, 'ill', None): Ill(h.c, f, h.l)
    f.ill.pale = 5
def blot(c, x, y, l): q = Cell({(-3, 0): 'n', (-2, 0): 'p', (-1, 0): 'k', (0, 0): 'p', (2, 1): 'p', (3, 1): 'k', (4, 1): 'n', (-2, 1): 'n'}); n = (14, 44, 20)[l - 1]; fx(c, n, lambda sc, k: sc.flat(q if k < n - 6 else Cell({p: v for p, v in q.px.items() if p[0] % 2}), x, y))      # its print
def wilt(h, f, big=False):                              # dead of it: it sinks in on itself, turns, runs out; its shell lies and goes
    c, l = h.c, h.l; f.hits or print('UNTOUCHED', f.kind, c.t, sys._getframe(1).f_code.co_qualname, l); f.way = None; f.wilts = 1; f.vx = f.vy = 0; t0 = c.t
    def g():
        for k in range(12): f.sq = 1 - .5 * EASE['into']((k + 1) / 12); f.shake = k % 4 < 2; f.tint = SICK if k < 5 else {**{q: 'p' for q in 'osWey'}, **{q: 'n' for q in 'urblg'}}; f.stunned = 9; k == 5 and spurt(c, f.x, f.y, f.high * .8, l, 3, .8); yield
        table = dict(o='p', s='i', W='W', e='i', u='w', r='p', b='n', y='p', w='k', l='p', g='n'); shatter(c, f, 9 if not big else 15, 1.1, table, 1.5, 20, 3); f.hidden = True; spurt(c, f.x, f.y, f.high, l, (6, 8, 11)[l - 1] + 5 * big, 1.25); dead(c, f.x, f.y, 13 + 6 * big, 60, 5); c.jolt = 2 + 2 * big
    c.go(g())
def dead(c, x, y, r, n=60, seed=1):                     # a patch that dies: torn, two tones, a green rim where there is green
    px = {}; rim = 'g' if c.place in ('grass', 'lawn', 'poppies') else 'u'
    for a in range(-round(r) - 2, round(r) + 3):
        for b in range(-round(r * Q) - 2, round(r * Q) + 3):
            d = math.hypot(a, b / Q) / r + (soft(a + round(x), b + round(y), seed) - .5) * .7
            if d < 1: px[a, b] = 'w' if d < .55 and noise2(a, b, seed) > .3 else 'n' if d < .8 else rim
    fx(c, n, lambda sc, k: sc.flat(Cell(px if k < n - 12 else {p: v for p, v in px.items() if kept(p[0], p[1], (n - k) / 12)}), x, y))
# ---- him
class Reaper(Hero):
    def __init__(s, c, x, y, level, dir='right'): super().__init__(c, x, y, level, dir); s.l = level; s.weapon = Scythe(level); s.vx = 0; s.held = True; s.rest(1)
    through = False
    def tick(s):
        super().tick(); G = [g for g in s.c.foes if not g.hidden and not getattr(g, 'wilts', 0)]
        for i, g in enumerate(G):                       # feet 17 px apart: who comes too near is shoved off
            if g.grip: continue
            if not s.through and not s.hidden:
                dx, dy = g.x - s.x, g.y - s.y; need = 24 if g.big else 17
                if s.dir in ('up', 'down') and abs(dx) < 14: n = 22 if dy < 0 else 19; g.y += (1 if dy >= 0 else -1) * min(3, max(0, n - abs(dy)))
                elif abs(dx) < need and abs(dy) < 11: g.x += (1 if dx >= 0 else -1) * min(3, need - abs(dx))
            for o in G[:i]:
                if not o.grip and abs(o.x - g.x) < 17 and abs(o.y - g.y) < 9: g.y += 1 if g.y >= o.y else -1; g.x += .7 if g.x >= o.x else -.7
    def th(s, a): return {'right': a, 'left': 180 - a, 'up': a - 90, 'down': a + 90}[s.dir]       # 0 the way he looks, plus is his right hand
    def wy(s, w): return -w if s.dir == 'left' else w
    def P(s, a, r): a = math.radians(s.th(a)); return s.x + math.cos(a) * r, s.y + math.sin(a) * r * Q
    def fwd(s): return {'up': (0, -Q), 'down': (0, Q)}.get(s.dir, (s.f, 0))
    def carrying(s):
        p, hd, back = CARRY[s.l]; f = s.f
        if s.dir in ('up', 'down') and s.l != 2: return (air(-146, 20, -1) if s.l == 1 else low(200 if s.dir == 'down' else 160, 27, 1, 3)), ((4, -9) if s.l == 1 else (-6, -7)), s.dir == 'down'
        return ((p[0], 180 - p[1] if f < 0 else p[1], p[2], p[3] * f, *p[4:]) if f < 0 else p), hd, back
    def rest(s, k, run=False):                          # the weapon on its way to how he carries it, k 0..1
        p, hd, back = s.carrying(); bob = (s.i % 3 == 0) * (1 + run) if s.act in ('move', 'run', 'walk') else (s.act == 'idle' and s.i); s.own = (hd[0], hd[1] + bob); s.weapon.p = mix(s.weapon.p, p, k, s.hand()) if k < 1 else p; s.reel = back; s.held = True
    def easing(s, n, dir=None): s.dir = dir or s.dir
    def stand(s, n, dir=None):
        s.dir = dir or s.dir; s.act = 'idle'
        for k in range(n): s.rest(min(1, (k + 1) / 7) if s.weapon.p != s.carrying()[0] else 1); yield
    def go(s, dx=0, dy=0, run=False):
        v = 3.3 if run else 1.7; s.toward(s.x + dx, s.y + dy); n = max(1, round(math.hypot(dx, dy / (.8 if dy else 1)) / v)); s.act = 'run' if run else 'move'
        for k in range(n):
            s.x += dx / n; s.y += dy / n; s.i = k * (5 if run else 4) // 12 % 6; s.rest(min(1, (k + 1) / 7), run)
            if run and k % 7 == 0: s.c.dust(s.x - 5 * s.f, s.y, 4, s.f)
            yield
        s.act, s.i = 'idle', 0
    def away(s, n=2): yield from s.stand(n)
    def roll(s, dx=60, n=12): s.own = None; s.reel = None; yield from super().roll(dx, n); s.held = True; s.weapon.p = s.carrying()[0]
    def move(s, clip, i, n, to=None, how='out', go=0, hand=None, fn=None, back=None, face=None):     # n frames of a body frame: the scythe goes to `to`, he goes `go` px; fn(k) each frame
        p0 = s.weapon.p; f = s.fwd()
        for k in range(n):
            s.act, s.i, s.held, s.dir = clip, i, True, face or s.dir; s.own = None; s.shift = hand or (0, 0); t = EASE[how]((k + 1) / n); e = t - (EASE[how](k / n) if k else 0); s.x += go * f[0] * e; s.y += go * f[1] * e * .9
            if to: s.weapon.p = mix(p0, to, t, s.hand())
            w = s.weapon.p; y = seen(w, s.hand())[1]; s.reel = back if back is not None else (math.sin(math.radians(w[1])) < -.05 if w[0] == 'f' else y < -26)
            if fn: fn(k)
            yield
        s.shift = (0, 0)
    def flat(s, a, r, way=1, up=2): return low(s.th(a), r, s.wy(way), up)
    def aloft(s, a, r, way=1): return air(180 - a if s.f < 0 else a, r, s.wy(way))
def film(c, go, most):
    end = [None]
    def g(): yield from go(); yield from c.me.stand(max(0, min(24, most - len(c.sc.frames)))); end[0] = len(c.sc.frames)      # calm till the loop
    fr = c.film(g(), n=480); n = end[0] or 480; print(f'TOO LONG {n} of {most}' if n > most else n); return fr[:n]
def arms(level):
    c = Field2(); h = Reaper(c, 44, 64, level)
    def go():
        keys.say(('AN OLD SCYTHE, TIED ON WITH STRAW', 'HEMLOCK GROWS ON IT, A DROP HANGS', 'BLIGHT: WHERE IT DRAGS THE GRASS DIES')[level - 1]); yield from h.stand(26); keys.stick(1); yield from h.go(38); yield from h.go(56, 0, True); keys.stick(); yield from h.stand(24)
    return film(c, go, 92)
# ---- what grows where the blade goes: 1 straw, 2 hemlock with white heads, 3 black teasel. cut, it still stands; then it falls, all one way
HIGH = (14, 18, 23)
def head_(l, x, y, k, v):                               # a stalk's top, k how far it is over (1 lies): a nodding ear | an umbel of white dots on rays | a teasel, bracts under it
    d = 1 if v % 3 else -1
    if l == 1: return {**{(x + d * (b // 2) + a, y - 2 + b): 's' if (a + b) % 2 else 'o' for b in range(5) for a in (0, 1)}, (x + d * 3, y - 3): 's', (x - d, y - 3): 's'} if k < .6 else {**{(x + b, y + a): 'so'[(a + b) % 2] for a in (0, 1) for b in range(5)}, (x + 6, y - 1): 's'}
    if l == 2: return {**{(x + a, y - 3 + abs(a) // 2): 'W' for a in (-4, -2, 0, 2, 4)}, **{(x + a, y - 2 + abs(a) // 2): 'y' if a % 4 else 'l' for a in (-4, -2, 0, 2, 4)}, **{(x + a, y + 1 - (abs(a) > 1)): 'g' for a in (-2, -1, 0, 1, 2)}} if k < .6 else {(x + b, y + a): 'W' if (a + b) % 2 == 0 else 'g' for a in (-1, 0, 1) for b in (0, 1, 2)}
    if k < .6: return {**{(x + a, y - b): 'i' if a < 0 and b in (2, 3, 4) or (a + b) % 4 == 0 else 'p' for b, w in enumerate((1, 2, 2, 2, 1, 0)) for a in range(-w, w + 1)}, (x, y - 6): 'l', (x - 4, y - 2): 'l', (x + 4, y - 2): 'l', (x - 3, y): 'l', (x + 3, y): 'l'}
    return {**{(x + b, y + a): 'i' if a < 0 else 'p' for b, w in enumerate((0, 1, 1, 1, 0)) for a in range(-w, w + 1)}, (x + 5, y): 'l'}
class MeAs:                                             # him as a thing stalks may not hide
    hidden = False; w = 5
    def __init__(s, h): s.x, s.y = h.x, h.y
class Stand:
    """the stalks of one chain; add() as the blade passes, fall() lays them all in one direction, a wave from x0 on; they lie till leave()"""
    def __init__(s, c, l): s.c, s.l, s.q, s.t, s.down, s.off, s.auto = c, l, [], 0, None, None, None; c.each.append(s)
    def add(s, x, y, way, h=1.0): s.q.append([x, y, way, HIGH[s.l - 1] * h * random.uniform((.82, .7, .66)[s.l - 1], 1.14), s.t, len(s.q), None, random.random()]) if 4 < y < 104 else None
    def arc(s, h, a, b, r):                             # along the head's way from a to b (his angles)
        for ring, off in enumerate((4, 13)):
            n = max(1, round(abs(b - a) * math.pi / 180 * (r + off) / (9, 11, 14)[s.l - 1] + random.random() * .6 - .3))
            for i in range(n):
                u = (i + random.uniform(.2, .8)) / n; x, y = h.P(lerp(a, b, u), r + off + random.uniform(-2, 2))
                v = lerp(a, b, u)
                if abs(v) < (56 if h.fwd()[1] else 78) and not any(not g.hidden and abs(x - g.x) < g.w + 2 and -4 < y - g.y < 12 for g in h.c.foes): s.add(x, y, h.th(lerp(a, b, u)) + (90 if h.wy(b - a) > 0 else -90), (1 if y < h.y + 3 else (.6, .5, .42)[s.l - 1]) - .1 * ring)
    def fall(s, way=0, x0=None, speed=9.):
        o = [q for q in s.q if q[6] is None]
        if not o: return
        dx, dy = math.cos(math.radians(way)), math.sin(math.radians(way)); lo = min(q[0] * dx + q[1] * dy for q in o)
        for q in o: q[6] = (s.t + (q[0] * dx + q[1] * dy - lo) / speed, way + random.uniform(-9, 9))
    def leave(s, n=30): s.off = (s.t, n)
    def __call__(s, sc, t):
        s.t += 1; B = {}; F = {}; l = s.l; gone = max(0, 1 - (s.t - s.off[0]) / s.off[1]) if s.off else 1
        if gone <= 0: return
        for x, y, way, h, t0, i, d, w_ in s.q:
            left = 1 if not s.off else max(0, min(1, 1 - ((s.t - s.off[0]) / s.off[1] - w_ * .7) / .3))
            if left <= 0: continue
            a = s.t - t0; grow = min(1, .5 + a * .25); lean = 76 if a < 2 else 76 * math.exp(-(a - 1) * .42) * math.cos((a - 1) * .9) + 5 * math.sin(s.t * .16 + x * .08) + (w_ - .5) * 46; phi = way; k = 0
            if d is None and any(not g.hidden and abs(x - g.x) < g.w + 2 and -2 < y - g.y < 15 for g in (*s.c.foes, MeAs(s.c.me))): h *= .55 if l == 1 else .4
            if s.auto and d is None and a > s.auto: s.q[i][6] = d = (s.t, s.way + random.uniform(-9, 9))
            if d and s.t > d[0]: k = min(1, ((s.t - d[0]) / 5) ** 2); e = s.t - d[0] - 5; lean = lerp(lean if k < .3 else 4, 90, k) - (max(0, 9 - 5 * abs(e - 2)) if e > 0 else 0); phi = d[1]
            le = math.radians(lean); ph = math.radians(phi); H = h * grow * left * (1 + .5 * k * (h < HIGH[l - 1] * .65)); px, py = math.sin(le) * math.cos(ph), math.sin(le) * math.sin(ph) * Q - math.cos(le); n = max(2, round(H)); o = {}; lies = k >= 1
            wide = abs(px) < abs(py)
            for j in range(n):
                X, Y = round(x + px * j), round(y + py * j); c1, c2 = (('s', 'o'), ('l' if j % 5 < 3 else 'g', 'p' if (j + i) % 6 == 0 else 'g'), ('n', 'w') if not lies else ('p' if j % 7 == 3 else 'n', 'w'))[l - 1]
                if j == 0 and lies: c1 = 'W' if l == 2 else 's' if l == 1 else 'l'
                o[X, Y] = c1 if l != 1 or j > 3 else 'o'
                if lies: o[X, Y + 1] = c2
                elif l == 3 and j < n * .5: o[X + 1, Y] = c2
                elif j == round(n * (.35 + .2 * (i % 2))): z = 1 if i % 2 else -1; o.update({(X + z * q, Y - (0, 1, 1, 0)[q]): ('o', 'g', 'n')[l - 1] for q in (1, 2, 3)})      # one leaf
            X, Y = round(x + px * n), round(y + py * n); hd = {} if left < .5 else head_(l, X, Y, abs(math.sin(le)) if abs(px) > .5 else 0, i)
            if px < 0 and lean > 50: hd = {(2 * X - a, b): v for (a, b), v in hd.items()}
            o.update(hd); T = F if lies else B
            T.setdefault(round(y) // (3 if lies else 4), []).append(o)
        for D, put in ((F, lambda px, y: sc.flat(Cell({(a, b - y): v for (a, b), v in px.items()}), 0, y)), (B, lambda px, y: sc.put(Cell({(a, b - y): v for (a, b), v in px.items()}, False), 0, y, shadow=False, z=0))):
            for y in sorted(D):
                m = {}
                for o in D[y]: m.update(ink(o))
                m and put(m, y * (3 if D is F else 4) + 2)
STUFF = ('osuos', 'gWngg', 'npknp')
def weave(l, lane, along, age, seed=0):                 # torn stalks lying side by side, combed along the blade's way: which letter lies here, None a gap; age 0 new 1 gone
    run = along / (9 + 3 * noise2(lane, 1, 7)) + noise2(lane, 2, seed) * 5; f = run % 1; k = noise2(lane, int(run), seed)
    if f > .94 - age * .5 or k < age * .85: return
    return STUFF[l - 1][int(k * 4.99)] if f < .78 else 'sWi'[l - 1]
class Smear:                                            # one joined smear a blow: the stalks the blade tears along, thick at its head, torn at its tail; its lip is steel
    def __init__(s, h, n): s.h, s.c, s.l, s.q, s.n, s.last, s.seed = h, h.c, h.l, [], n, h.c.t, random.randrange(99); s.c.each.append(s)
    def __call__(s, sc, t):
        l = s.l; far_, near_, lip = {}, {}, {}
        for x0, y0, A, B, r, t0, fat in s.q:
            a0 = t - t0
            if a0 > s.n: continue
            m = max(4, round(abs(B - A) / .9))
            for i in range(m + 1):
                u = i / m; age = (a0 + 1 - u) / s.n
                if age >= 1: continue
                th = lerp(A, B, u); an = math.radians(th); w = max(1.2, (5.5, 8, 11.5)[l - 1] * fat * (1 - age) ** .8 * min(1, .35 + (age * s.n) * .8)); ca, sa = math.cos(an), math.sin(an)
                for j in range(round(w * 2) + 1):
                    q = r + 5 - j / 2; X, Y = round(x0 + ca * q), round(y0 + sa * q * Q); c = 'W' if j < 2 and age < .7 else weave(l, j // 3, th * r / 57.3, age, s.seed)
                    if c: (far_ if sa < 0 else near_)[X, Y] = c; j < 2 and age < .45 and lip.__setitem__((X, Y), 'W')
        for px, z in ((far_, -9), (near_, -1)):
            if px: y = round(s.h.y); sc.put(Cell({(a, b - y): v for (a, b), v in ink(px).items()}, True), 0, y, lift=2, shadow=False, z=z)
        if lip: y = round(s.h.y); sc.put(Cell({(a, b - y): v for (a, b), v in lip.items()}, True), 0, y, lift=2, shadow=False, z=8)
def edge(h, a, b, r, n=4, up=2, fat=1.):                # one more stretch of the blow's smear; only what lies before him, never behind his back, but in a spin
    c = h.c; l = h.l; sm = getattr(h, 'sm', None)
    M = 64
    if fat == 1: a, b = max(-M, min(M, a)), max(-M, min(M, b))
    if abs(a - b) < 1: return
    if sm is None or c.t - sm.last > 2: sm = h.sm = Smear(h, n + 1 + (l > 1))
    sm.last = c.t; sm.q.append((h.x, h.y, h.th(a), h.th(b), r + LONG[l - 1] * .35, c.t, 1.5 if fat > 1 else 1))
def gash(h, L):                                         # the dash's smear: one band of torn stalks along the ground from where he stood to where he stops, under everyone's feet
    c, l = h.c, h.l; x0, y0, f = h.x, h.y, h.f; T = [None, x0]; seed = random.randrange(99); W = (6, 8.5, 12)[l - 1]
    def d(sc, k):
        if T[0] is None: T[1] = h.x; h.through or T.__setitem__(0, k)
        n = abs(T[1] - x0); g = 0 if T[0] is None else (k - T[0]) / 9
        if g >= 1 or n < 3: return
        px = {}
        for i in range(round(n) + 1):
            u = i / n; e = u - g * 1.1
            if e < 0: continue
            w = W * min(1, .15 + u * 1.3) * min(1, (n - i) / 9 + .15) * (1 - g * .5); mid = 5 + 3 * math.sin(u * math.pi)
            for j in range(round(w) + 1):
                q = weave(l, j, i, min(.8, g + max(0, .3 - u)), seed); Y = round(y0 + mid + w * .5 - j)
                if j < 1 and u > .25 and g < .5: q = 'W'
                if q: px[round(x0 + i * f), Y] = q
        px and sc.flat(Cell(ink(px), True), 0, 0)
    fx(c, 40, d)
def chaff(c, x, y, l, n=8, way=0, power=1.6):           # what flies off the cut: straw | wet leaves and white florets | black husks, violet spores
    c.burst(('sso', 'lg', 'nnw')[l - 1], x, y, 4, n, power, way, 130, lift=1.7, shape=('quill', 'leaf', 'quill')[l - 1], rest=24, sway=.2, glow=False)
    if l > 1: c.burst(('', 'Wy', 'ip')[l - 1], x, y, 7, n // 2, power * .7, way, 200, lift=1.6, g=.06, shape='flake', sway=.5, rest=14, life=34)
def foes(h, r, wide=16, back=6):
    f = h.fwd(); u = f[1] / Q; o = []
    for g in h.c.foes:
        if g.hidden: continue
        a, b = ((g.x - h.x) * f[0], (g.y - h.y) / Q) if not u else ((g.y - h.y) / Q * u, g.x - h.x)
        if -back <= a <= r + g.w * .6 and abs(b) <= wide * (1 if u else 1.6): o.append((a, h.c.foes.index(g), g))
    return [g for *_, g in sorted(o)]
def cut(h, G, v=.5, n=None, up=0, stun=16, side=0):     # the blade is in them: steel goes through, poison comes out
    f = h.fwd()
    for g in G: g.hit(f[0] * v + (side if f[1] else 0), f[1] * v + (0 if f[1] else side * Q), up, stun, scrap=False); poison(h, g, n); h.c.jolt = max(h.c.jolt, 2)
def lying(g, a):
    g.turn = a; g.lift = 0; px = g.cell().px; g.lift = max(0, max(y for _, y in px)); g.stunned = 9; g.vx = g.vy = g.vu = 0
def tip_over(h, g, way=1, n=7, lie=26):                 # taken off its feet with the row: it goes over with it, on its back or its side, and lies in it
    if g.big: g.hit(way * .8, 0, 0, 22, scrap=False); return
    q = [p for p, v in g.cell().px.items()]; end = 176 if max(x for x, _ in q) - min(x for x, _ in q) > 1.15 * (max(y for _, y in q) - min(y for _, y in q)) else 88
    def go():
        for k in range(n): lying(g, way * end * EASE['into']((k + 1) / n)); g.x += way * 1.1; yield
        g.c.thud(g.x, g.y, .5); g.c.jolt = 3
        for k in range(lie):
            if g.hidden or getattr(g, 'wilts', 0): return
            lying(g, way * (end + (4 if k in (1, 2) else 0))); yield
        g.turn = g.lift = 0
    h.c.go(go())
# ---- set a, the swathe
def sweep(h, S, kind, step=7, key=True, quick=False):   # one stroke of the mower: 0 from low behind him round to his left, 1 back over it, 2 the long reap, his whole body in it
    c, l = h.c, h.l; key and keys.tap('light'); R = (22, 26, 30)[l - 1] + (4 if kind == 2 else 0)
    a, b, clips = ((-158, 48, ('reap', 'reap')), (118, -76, ('back_reap', 'back_reap')), (-164, 58, ('broad_sweep', 'broad_sweep')))[kind]; w = 1 if b > a else -1
    n = 3 if quick else 5 + 2 * (kind == 2); yield from h.move(clips[0], 0, n, h.flat(a - 4 * w, R - 8, w), 'both', go=-2); quick or (yield from h.move(clips[0], 0, 2, h.flat(a - 12 * w, R - 10, w), 'out', go=-1))
    m = 3 + (kind == 2); done = [0]; last = [a]
    def strike(k):
        th = lerp(a, b, ((k + 1) / m) ** .8); S.arc(h, last[0], th, R); edge(h, last[0], th, R + 3, 4); chaff(c, *h.P(th, R + 8), l, 2 + l, h.th(th) + 90 * w)
        if not done[0] and (th * w > -26): done[0] = 1; G = foes(h, R + LONG[l - 1] * .7); cut(h, G, (.8, .5, 1.2)[kind], side=.5 * w); done.append(G)
        last[0] = th
    yield from h.move(clips[1], 1, m, h.flat(b, R, w), 'line', go=step, fn=strike)
    if kind == 2:                                       # it stands beyond the foe, then he hauls it out low past his own knees
        yield from h.move(clips[1], 1, 3, h.flat(b + 6, R + 3, w), 'out', go=2); yield from h.move(clips[1], 2, 3, h.flat(b + 52, R - 10, w), 'both', go=-2)
    else: yield from h.move(clips[1], 2, 3, h.flat(b + 16 * w, R - 2, w), 'out', go=1)
    return done[1] if len(done) > 1 else []
def lay(h, S, G, speed=9.):                             # everything he cut falls at once, and who stood in it
    c, l = h.c, h.l; f = h.fwd(); way = {'up': -90, 'down': 90}.get(h.dir, 0 if h.f > 0 else 180); S.fall(way, speed=speed); xs = [(q[0], q[1]) for q in S.q]
    c.jolt = 3 + l
    for i in range(6 + 3 * l): x, y = random.choice(xs); later(c, 3 + i // 3, lambda x=x, y=y: chaff(c, x + 8 * f[0], y + 8 * f[1], l, 3, way, 1.1))
    for g in G: tip_over(h, g, h.f if not f[1] else 1); later(c, 5, lambda g=g: g.hidden or poison(h, g, None, 1.2))
    if l == 2: [later(c, 5 + i % 4, lambda q=q: Drop(c, q[0] + 9 * f[0], q[1], 2, random.uniform(-.6, .6), random.uniform(-.3, .3), random.uniform(1.4, 2.6), random.choice((1.5, 2, 2.5)))) for i, q in enumerate(random.sample(xs, min(16, len(xs))))]       # the wet stalks burst
    if l == 3: Lane(h, xs, f); wave(h, S, G)
def wave(h, S, G):                                      # level 3: the fall does not stop at the row: teasels shoot up before it and go down with it, far past the foe, and who stands there goes down too
    c = h.c; f = h.fwd(); u = f[1] != 0; way = {'up': -90, 'down': 90}.get(h.dir, 0 if h.f > 0 else 180); x0, y0 = h.x, h.y; got = set(id(g) for g in G); D = 60 if u else 118
    def go():
        for k in range(15):
            d = 34 + 6.5 * k
            if d > D: return
            for i in range(3 + (k % 2)):
                sd = random.uniform(-19, 19); X, Y = (x0 + sd * 1.4, y0 + d * f[1]) if u else (x0 + d * f[0] + random.uniform(-3, 3), y0 + sd * .9)
                if 6 < X < 170 and not any(not g.hidden and abs(X - g.x) < g.w + 1 and -4 < Y - g.y < 12 for g in c.foes): S.add(X, Y, way + 180, random.uniform(.8, 1.1) if Y < y0 + 3 else .5); len(S.q) and S.q[-1].__setitem__(6, (S.t + 5, way + random.uniform(-9, 9)))
            for g in c.foes:
                if id(g) not in got and not g.hidden and (abs(g.y - y0) < 20 and abs(abs(g.x - x0) - d) < 9 and (g.x - x0) * f[0] > 0) and not u: got.add(id(g)); later(c, 5, lambda g=g: (cut(h, [g], .8), tip_over(h, g, h.f, lie=16)))
            k % 3 == 0 and later(c, 9, lambda X=X, Y=Y: (c.thud(X, Y, .3), dead(c, X, Y, 9, 60, 3))); yield
    c.go(go())
def blighted(c, xs, n):                                 # all that lay under the row, one torn patch: earth in its heart, ink round it, it closes from its rim
    px = {}; R = [(x, y, random.uniform(6, 11)) for x, y in xs]
    for X in range(0, 176):
        for Y in range(2, 100):
            d = min(math.hypot(X - x, (Y - y) / Q / .8) / r for x, y, r in R) + (soft(X, Y, 3) - .5) * .7
            if d < 1: px[X, Y] = (d, 'w' if d < .5 and noise2(X // 2, Y, 5) > .35 else 'n' if d < .82 else 'g' if c.place in ('grass', 'lawn', 'poppies') else 'u')
    def d(sc, k): g = 1 if k < n - 24 else (n - k) / 24; sc.flat(Cell({p: v for p, (e, v) in px.items() if e < min(1, .3 + k * .15) * g}), 0, 0)
    fx(c, n, d)
class Lane:                                             # level 3: the grass under the row is dead, and spits at who runs in it
    def __init__(s, h, xs, f, n=150):
        s.h, s.c, s.xs, s.t, s.n = h, h.c, [(x + 9 * f[0], y + 9 * f[1]) for x, y in xs], 0, n
        later(s.c, 5, lambda: blighted(s.c, s.xs[::2], n - 10))
        s.c.each.append(s)
    def __call__(s, sc, t):
        s.t += 1
        if s.t > s.n: return
        for g in s.c.foes:
            if g.hidden or g.stunned > 12 or getattr(g, 'wilts', 0) or math.hypot(g.x - getattr(g, 'was', (g.x, 0))[0], g.y - getattr(g, 'was', (0, g.y))[1]) < .3 and not setattr(g, 'was', (g.x, g.y)) or setattr(g, 'was', (g.x, g.y)) or s.t < 10 or (s.t + s.c.foes.index(g) * 3) % 9: continue
            if any(abs(g.x - x) < 9 and abs(g.y - y) < 6 for x, y in s.xs): geyser(s.c, g.x + random.uniform(-5, 5), g.y + 2, 3); getattr(g, 'ill', None) or Ill(s.c, g, 3)
def geyser(c, x, y, l):                                 # up out of the ground under its feet
    for i in range(2 + l): Drop(c, x + random.uniform(-3, 3), y + random.uniform(-1, 1), 1, random.uniform(-.8, .8), random.uniform(-.4, .4), random.uniform(2, 3.9), random.choice((1.5, 2, 2, 2.5)), wait=i // 3)
def mow(h, S, n, each=None, key='light'):               # held: step, sweep, step, sweep, without end
    c, l = h.c, h.l; key and keys.press(key); S.auto = 7; S.way = 0 if h.f > 0 else 180; R = (22, 26, 30)[l - 1]
    for j in range(n):
        a, b = ((-150, 70), (112, -78))[j % 2]; w = 1 if b > a else -1; last = [a]
        yield from h.move('move', (0, 3)[j % 2], 4, h.flat(a - 6 * w, R - 5, w), 'both', go=4); yield from h.move('move', (1, 4)[j % 2], 2, h.flat(a - 14 * w, R - 6, w), 'out', go=2)
        def strike(k):
            th = lerp(a, b, (k + 1) / 3); S.arc(h, last[0], th, R); edge(h, last[0], th, R + 3, 4); chaff(c, *h.P(th, R + 8), l, 2 + l, h.th(th) + 90 * w); last[0] = th
            if k == 1: G = foes(h, R + LONG[l - 1] * .7); cut(h, G, .8, side=.4 * w); each and [each(g, j) for g in G]
        yield from h.move(('reap', 'back_reap')[j % 2], 1, 3, h.flat(b, R, w), 'line', go=6, fn=strike); yield from h.move(('reap', 'back_reap')[j % 2], 2, 2, h.flat(b + 10 * w, R - 2, w), 'out', go=3)
    key and keys.let(key)
def rows(S, h, x0, x1, r, dens=10):                      # stalks both sides of his way
    for i in range(max(1, round(abs(x1 - x0) / dens))):
        for sd in (-1, 1):
            for q in range(1): S.add(lerp(x0, x1, (i + random.random()) / max(1, round(abs(x1 - x0) / dens))), h.y + sd * (r + q * 6) * Q + random.uniform(-2, 2) + 2 - 3 * (sd < 0), 0 if x1 > x0 else 180, 1 if sd < 0 else .42)
def dash(h, S, L, far=True, wind=6, key=True, grab=None):      # the loved dash: he winds low, runs, reaps across them at full stretch, stops past the last of them, comes out turned
    c, l = h.c, h.l; key and keys.tap('heavy'); R = (22, 25, 29)[l - 1]; f = h.f; d0 = h.dir; h.tremble = 0
    if wind: yield from h.move('dash', 0, wind - 2, h.flat(150, R, -1), 'both', go=-3); yield from h.move('drag', 0, 2, h.flat(158, R - 2, -1), 'out', go=-2); h.tremble = 1; yield from h.move('dash', 0, 3, h.flat(168, R - 4, -1), 'line', go=-1); h.tremble = 0
    G = [abs(g.x - h.x) + g.w for g in c.foes if not g.hidden and 0 < (g.x - h.x) * f < L + 12 and abs(g.y - h.y) < 17]; L = max(L, max(G, default=0) + 14); L = min(L, 134 - h.x if f > 0 else h.x - 40)
    n = 5; P = (150, 118, 62, 4, -36, -62); clip = (('run', 1), ('dash', 1), ('long_lunge', 1), ('broad_sweep', 1), ('back_reap', 1)); hit = set(); took = []
    c.dust(h.x - 4 * f, h.y, 8, f); h.through = True; gash(h, L)
    for j in range(n):
        x0 = h.x; yield from h.move(*clip[j], 1, h.flat(P[j + 1], R, -1), 'line', go=L * (.14, .24, .26, .22, .14)[j]); S is not None and rows(S, h, x0, h.x, 9 + l)
        chaff(c, h.x, h.y + 3, l, 4 + 2 * l, 180 if f > 0 else 0, 2)
        for g in c.foes:
            if id(g) not in hit and not g.hidden and min(x0, h.x) - 16 < g.x < max(x0, h.x) + 16 and abs(g.y - h.y) < 17: hit.add(id(g)); took.append(g); cut(h, [g], .1); c.stop = 1
    h.through = False; c.dust(h.x, h.y, 8, -f); yield from h.move('back_reap', 1, 2, h.flat(-68, R, -1), 'out', go=2); yield from h.move('back_reap', 2, 4, h.flat(-50, R - 5, -1), 'both'); h.dir = 'left' if d0 == 'right' else 'right'; h.weapon.p = h.flat(148, R - 6, 1); yield from h.move('swing', 3, 3, h.flat(156, R - 6, 1), 'out')
    return took
def wind_up(h, n=3, per=8, fn=None, key='heavy'):       # the heavy held: he turns away under it, lower and lower, what stands round him bends to him
    c, l = h.c, h.l; keys.press(key, n); R = (22, 26, 30)[l - 1]
    for j in range(n):
        yield from h.move('dash', 0, per - 2, h.flat(126 + 16 * j, R - 3 * j, -1), 'both', go=-1); h.tremble = j > 0
        for k in range(2): x, y = h.P(126 + 16 * j, R + 4); chaff(c, x, y, l, 2 + j + l, h.th(126 + 16 * j) + 90, .9 + .3 * j); fn and fn(j); yield
        keys.stage(j + 1)
def crouch(h, per):
    for j in range(3): yield from h.move('dash', 0, per, h.flat(138 + 12 * j, 26 - 2 * j, -1), 'both'); keys.stage(j + 1)
def whirl(h, turns, L, S=None, per=7, carry=None, fn=None, R=None):      # the loved spin: 2, 3, 4 turns, he wanders L px on; body and blade turn as one
    c, l = h.c, h.l; keys.let('heavy'); h.tremble = 0; R = R or (23, 27, 31)[l - 1]; th = 158; N = turns * per; x0 = h.x; d0 = h.dir; f = h.f; seen_ = {}; sg = -1; c.brief = 3 if carry else 6
    for k in range(N):
        e = min(1, .45 + k * .12); step = 360 / per * (1 if k > 2 else e); a = th; th += sg * step; q = (h.th(th) % 360 + 360) % 360; i = 0 if q < 45 or q > 315 else 1 if q < 135 else 2 if q < 225 else 3
        h.weapon.p = h.flat(th, R, sg); h.act, h.i, h.held, h.own = 'spin', i, True, None; h.reel = 180 < q < 360; h.x += L / N * f; h.shift = (0, 0)
        edge(h, a, th, R + 3, 1 if carry else 3 if l == 1 else 2, fat=1.01); k % 2 == 0 and chaff(c, *h.P(th, R + 10), l, 2 + l, h.th(th) + 90 * sg, 2)
        if S is not None:
            for w in range(1 + (l > 1)):
                x, y = h.P(lerp(a, th, random.random()), R + 14 + random.uniform(-3, 6))
                if not any(not g.hidden and abs(x - g.x) < g.w + 2 and -4 < y - g.y < 12 for g in c.foes): S.add(x, y, h.th(th) + 90 * sg, 1 if y < h.y + 3 else .45)
        if l > 1 and k % 3 == 0: x, y = h.P(th, R + LONG[l - 1] * .6); b = math.radians(h.th(th) + 60 * sg); Drop(c, x, y, 4, math.cos(b) * 2.2, math.sin(b) * 1.1, 1.3, 2)
        for g in c.foes:
            if g.hidden or (carry and carry(g)): continue
            if k - seen_.get(id(g), -99) >= per - 1 and math.hypot(g.x - h.x, (g.y - h.y) / Q) < R + LONG[l - 1] * .8 + g.w * .5: seen_[id(g)] = k; s = 1 if g.x > h.x else -1; g.hit(s * .9, 0, 0, 14, scrap=False); poison(h, g); c.jolt = 2
        fn and fn(k, th)
        yield
    del c.brief; h.dir = d0; h.act, h.i = 'swing', 2
def come(g, h, dist, speed=1, dy=0): g.speed = speed; s = 1 if g.x > h.x else -1; g.way = lambda: (h.x + dist * s, h.y + dy)
def closes(g, h, d, cap=24, speed=3.2):                 # he stands to it till it is there
    g.speed = speed; s = 1 if g.x > h.x else -1; g.way = lambda: (h.x + (d - 1) * s, h.y)
    for k in range(cap):
        if abs(g.x - h.x) <= d + 1: break
        yield from h.stand(1)
    g.way = None
# ---- set b, walks backward
def stalk(l, v, turn, st):                              # one cut stalk lying across his way, foot up, head to the viewer: 0 whole 1 broken 2 gone to a stub; turn: for up and down it lies along the picture
    r = random.Random(v * 31 + l); a = math.radians((40 if turn else 58) + r.uniform(-15, 15)); n = r.randrange(13, 18) + l - (0 if turn else 1); u, w = math.cos(a), math.sin(a); o = {}
    foot, s1, s2 = (('w', 's', 'o'), ('k', 'g', 'n'), ('k', 'n', 'w'))[l - 1]; n = n if st < 2 else n // 2
    for j in range(n):
        x, y = u * (j - n / 2), w * (j - n / 2) * .85; j > n / 2 and st == 1 and (y := y - (j - n / 2) * 1.1); X, Y = round(x), round(y); o.setdefault((X, Y + 1) if turn else (X + 1, Y), s2 if j > 1 else foot); o[X, Y] = foot if j < 2 else s1
    if st < 2: o.update({(X + a, Y + b): q for (a, b), q in ({(0, 0): 's', (1, 1): 's', (0, 1): 'o', (1, 2): 's', (2, 2): 'u'}, {(-1, 1): 'W', (1, 1): 'W', (3, 0): 'W', (0, 0): 'y', (1, 0): 'g', (2, 1): 'y'}, {(0, 0): 'p', (1, 0): 'i', (0, 1): 'p', (1, 1): 'p', (-1, 1): 'k', (2, 1): 'k', (0, 2): 'p', (1, 2): 'k'})[l - 1].items()})
    return o
stalk = functools.lru_cache(maxsize=999)(stalk)
def thorn(v, k):                                        # level 3: the stalk rears, a black claw, thick at its root, bent to a point; k how far up
    n = (16 + v % 9) * k; d = 1 if v % 3 else -1; o = {}
    for j in range(round(n) + 1):
        e = min(1, j / max(1, n)); X = d * (e ** 2.2) * n * .5; w = 2.3 * (1 - e) ** .8
        for a in range(-3, 4):
            if abs(a) <= w: o[round(X) + a, -j] = 'p' if a * d < -w * .3 and j % 7 < 5 else 'w' if a * d > w * .4 else 'n'
    o = ink(o); n > 9 and o.update({(round(d * n * .5), -round(n)): 'W', (round(d * n * .4), -round(n) + 2): 'i'}); return o
class Swath:                                            # the windrow: stalk after stalk is raked in and left lying across his way; who comes after him treads on it, and each one trodden costs it
    def __init__(s, h, a, r, bow, n=170, dead_=True):
        s.h, s.c, s.l, s.t, s.n, s.side = h, h.c, h.l, 0, n, 1 if bow > 0 else -1; s.done = None; s.c.each.append(s); s.y0 = h.y + (0 if h.fwd()[1] else 3); s.last = s.flat_(*h.P(a, r)); s.q = []; s.whole = True; s.d = 0; s.turn = h.fwd()[1] != 0; s.paid = {}; O = s.c.__dict__.setdefault('swaths', []); O.append(s); [setattr(o, 'n', min(o.n, o.t + 26)) for o in O[:-4]]
    def flat_(s, x, y): return x, s.y0 + (y - s.y0) * (1 if s.h.fwd()[1] else .45)
    def to(s, x, y, k):
        x, y = s.flat_(x, y); a, b = s.last; d = math.hypot(x - a, y - b); g = (4.8, 4.4, 4.2)[s.l - 1]
        while s.d + g <= d: s.d += g; u = s.d / d; i = len(s.q); s.q.append([lerp(a, x, u), lerp(b, y, u) + ((i * 7) % 5 - 2) * (.4 if s.turn else 1.3), random.randrange(24), s.t, 0, 0])
        s.d -= d; s.last = (x, y)
    def rear(s, x=None, r=999):                         # level 3: it stands up, all along
        for i, q in enumerate(s.q):
            if not q[4] and (x is None or abs(q[0] - x) < r): q[4], q[5] = 3, s.t + int(abs(q[0] - (x or q[0])) / 7)
    def __call__(s, sc, t):
        s.t += 1
        if s.t > s.n: return
        fade = max(0, (s.t - s.n + 20) / 20); foes_ = [g for g in s.c.foes if not g.hidden and g.lift < 3 and not getattr(g, 'wilts', 0)]; low_ = {}; lit = {}
        for i, q in enumerate(s.q):
            x, y, v, t0, st, t1 = q
            if (v + .5) / 24 < fade: continue
            if st == 0 and s.t - t0 > 7:
                for g in foes_:
                    if abs(g.x - x) < 5 and abs(g.y - y) < (12 if s.turn else 8):
                        q[4], q[5] = (3 if s.l == 3 else 1), s.t
                        if s.t - s.paid.get(id(g), -99) > 9: s.paid[id(g)] = s.t; ill = getattr(g, 'ill', None) or Ill(s.c, g, s.l); g.hits += 1; ill.pay((3, 4, 5)[s.l - 1])
                        break
            a = s.t - t0
            if st == 3:
                e = s.t - t1; k = min(1, max(0, e + 1) / 3) * (1.18 if e == 3 else 1) * min(1, max(0, 27 - e) / 6)
                if i % 3 or not s.whole and i % 2: st = 1 if e < 0 or e > 20 else 2       # every third one rears
                elif k > .1:
                    lo = min([y] + [g.y - 2 for g in (*foes_, s.h) if abs(g.x - x) < 15 and abs(g.y - y) < 14]); sc.put(Cell(thorn(v, k), False), x, y, shadow=False, z=lo - y); continue
                else: st = 2 if e > 0 else 0
            for p_, c_ in stalk(s.l, v, s.turn, st).items():
                (lit if a < 4 else low_)[round(x) + p_[0], round(y) + p_[1]] = c_
        low_ and sc.flat(Cell(low_), 0, 0)
        if lit: y0 = round(s.y0); sc.put(Cell({(a, b - y0): v for (a, b), v in ink(lit).items()}), 0, y0, lift=3, shadow=False, z=-3)
def draw_in(h, side, long=False, back=15, G=None, key=True, quick=0):      # set beyond the foe, drawn in low along his shins, he steps back with it; long: the hook takes it along two steps
    c, l = h.c, h.l; key and keys.tap('light'); R = (30, 34, 40)[l - 1] + 4 * long; a0 = (0 if long else -52 * side); a1 = 34 * side if not long else 26; w = side if not long else 1; f = h.fwd()
    yield from h.move('chop' if long else 'back', 0, 4 + 2 * long - quick, h.aloft(-128, 23, 1), 'both', go=2); yield from h.move('drag', 1, 2, h.flat(a0 - 12 * w, R, w), 'into', go=5); c.thud(*h.P(a0 - 12 * w, R), .3)
    S = h.row = Swath(h, a0 - 12 * w, R + 6, 6 * side); m = 4 + 2 * long; T = foes(h, R + LONG[l - 1] * .5, 15); T = T[:1] if l == 1 else T; at = {id(g): (g.x, g.y) for g in T}; x0, y0 = h.x, h.y
    def pull(k):
        t = ((k + 1) / m) ** 1.4; th = lerp(a0 - 12 * w, a1, t); r = lerp(R, 13, t); S.to(*h.P(th, r + 5), t); edge(h, lerp(a0 - 12 * w, a1, (k / m) ** 1.4), th, r + 3, 4); x, y = h.P(th, r + 6); k % 2 and chaff(c, x, y, l, 2 + l, h.th(180), 1.2)
        if k == 1: cut(h, T, -.3 if long else 0, stun=12)
        if long:
            for i, g in enumerate(T):
                if g.big: continue
                gx, gy = h.P(lerp(-3, 4, t) + (i % 2 * 2 - 1) * 16 * (i > 0), max(22 + 7 * i, r + 4)); g.x, g.y = (min(g.x, gx) if h.f > 0 and not f[1] else max(g.x, gx) if not f[1] else g.x + (gx - g.x) * .4), g.y + (gy - g.y) * .5; g.stunned = 14; g.lean = -.25 * h.f; heel(c, g.x, g.y, l)
    def step(k): pull(k)
    yield from h.move('drag', 2, m, h.flat(a1, 13, w), 'hang', go=-back * (1.7 if long else 1), fn=step); S.done = S.t
    for g in T: g.lean = 0
    fallen(c, *h.P(a1, 15), l, h.th(180)); c.jolt = 2 + long
    if long:
        if l == 3: [o.rear(h.x + 20 * f[0]) for o in c.swaths[-3:]]; c.jolt = 6
        for g in T: poison(h, g, (6, 8, 10)[l - 1], 1.35); g.hit(0, 0, 0 if g.big else 1.4, 14, scrap=False)
        yield from h.move('hook', 2, 5, h.aloft(-104, 24, 1), 'out', go=-2)
    else: yield from h.move('rip_back', 3, 3, h.flat(a1 + 22 * w, 16, w), 'out', go=-2)
    return T
def fallen(c, x, y, l, way):                            # the heap comes to rest at his boots
    chaff(c, x, y, l, 4 + 2 * l, way, 1.5); l > 1 and [Drop(c, x, y, 3, random.uniform(-1.4, 1.4), random.uniform(-.6, .6), random.uniform(1, 2.4), 1.5) for _ in range(2 * l)]
def heel(c, x, y, l, n=70):                             # two furrows its feet leave
    q = Cell({**{(a + s, b): 'u' if b else 'w' for s in (-4, 3) for a in (0, 1, 2) for b in (0, 1)}}); fx(c, n, lambda sc, k: sc.flat(q if k < n - 10 else Cell({p: v for p, v in q.px.items() if kept(p[0], p[1], (n - k) / 10)}), x, y))
def reap_back(h, n, key='light'):                       # held: he goes backward, one stroke right, one stroke left
    key and keys.press(key)
    for j in range(n): yield from draw_in(h, 1 if j % 2 == 0 else -1, key=False, quick=2, back=16)
    key and keys.let(key)
def way_out(h, L):                                      # heavy: the dash, straight through it; the swath lies all along it
    c, l = h.c, h.l; S = Swath(h, 0, 4, 0, 190); h.row = S; x0 = h.x; y0 = h.y + 3
    def lay_():
        for k in range(40):
            if S.done: return
            x = h.x - 6 * d; k and abs(x - x0) > 4 and S.to(x, y0 + math.sin(abs(x - x0) * .12) * 3, 1); yield
    d = h.f; c.go(lay_()); G = yield from dash(h, None, L); S.done = S.t; return G
# ---- set c, carried off
class Hooked:                                           # who hangs on the blade: its feet leave lines, what runs out of it leaves a string of drops over them
    def __init__(s, h): s.h, s.c, s.l, s.g, s.way, s.t = h, h.c, h.l, [], [], 0; h.hook = s; s.c.each.append(s)
    def take(s, g):
        if g in s.g or g.hidden or g.big or (s.l == 1 and s.g): return False
        s.g.append(g); g.grip = s; g.way = None; g.stunned = 30; cut(s.h, [g], 0); g.vx = g.vy = 0; s.c.jolt = 3; return True
    def set(s, th, r):                                  # th his angle; the first right before the blade, the rest heaped in its curve
        h = s.h; w = 1 if h.weapon.p[3] * h.wy(1) > 0 else -1
        for i, g in enumerate(s.g):
            x, y = h.P(th + w * (10 + 30 * i), max(r + 9 + 5 * (i % 2), 37 if h.fwd()[1] else 0)); g.lean = max(-.5, min(.5, (g.x - x) * .03)); 
            if s.t % 1 == 0: track(s.c, g.x, g.y, x, y, s.l)
            g.x, g.y, g.lift, g.stunned = x, y, 0, 12
            if i == 0: s.way.append((x, y - g.high * .55))
        for g in s.c.foes:
            if s.l > 1 and g not in s.g and not g.hidden and not g.big and len(s.g) < 1 + s.l and any(math.hypot(g.x - q.x, (g.y - q.y) / Q) < 25 for q in s.g[:1]): s.take(g)
    def let(s, vx=0, vy=0, up=0, spin=0):
        for i, g in enumerate(s.g): g.grip = None; g.lean = 0; g.hit(vx * (1 - .16 * i), vy * .4 + ((-1.3, 1.6, -.2)[i % 3] if len(s.g) > 1 else vy * .6), up, 26, spin=spin, scrap=False); poison(s.h, g, (8, 13, 18)[s.l - 1], 1.35)
        o, s.g = s.g, []; return o
    def __call__(s, sc, t):                             # the string: beads joined by thin necks, big ones first
        s.t += 1; s.way = s.way[-(6 + 2 * s.l):] if s.g else s.way[1:]; W = s.way
        if len(W) < 2: return
        for j in range(len(W) - 3, -1, -2): u = j / len(W); x, y = W[j]; sc.put(Cell(_drop(u > .4, 270), True), x, y + (1 - u) * 9, shadow=False, z=-9)
def track(c, x0, y0, x1, y1, l):                        # 1 two heel furrows, 2 with poison run into them, 3 the way itself dies, blisters stand in it
    d = math.hypot(x1 - x0, y1 - y0)
    if d < 1 or d > 40: return
    if l == 3: [dead(c, lerp(x0, x1, u), lerp(y0, y1, u), random.uniform(6.5, 9), random.randrange(60, 80) if not hasattr(c, 'brief') else c.brief - 1, 4) for u in ((.5, 1) if d > 8 else (1,))]
    px = {}; n = round(d * 1.4) + 1; ox, oy = round(x0), round(y0); W = (3, 3.6, 3)[l - 1]
    for i in range(n):
        x, y = lerp(x0, x1, i / n), lerp(y0, y1, i / n); w = W * (.55 + .6 * soft(x * .6 + 50, y * .6 + 50, 6)); ux, uy = -(y1 - y0) / d, (x1 - x0) / d
        for v in range(-round(w * 2), round(w * 2) + 1):
            e = v / 2; X, Y = round(x + ux * e) - ox, round(y + uy * e * .7) - oy
            if l < 3:                                   # two furrows, torn; at 2 wet between them
                n_ = noise2(X + ox, Y + oy, 3); m_ = soft((x) * .35 + 9, (y) * .35 + 9, 4)
                if abs(e) > w * .55 and n_ > .22 and m_ > .3: px[X, Y] = 'w' if e > 0 else 'u'
                elif l == 2 and abs(e) < 1 and m_ > .5: px[X, Y] = 'p' if n_ > .3 else 'k'
                continue
            px[X, Y] = ('uwwu', 'unpw', 'pkkp')[l - 1][min(3, int((e + w) / (2 * w + .01) * 4))] if noise2(X + ox, Y + oy, 2) > .12 else 'g'
        if i % 5 == 2 and random.random() < .6: s_ = random.choice((-1, 1)) * (w + 1.5); X, Y = round(x + ux * s_) - ox, round(y + uy * s_ * .7) - oy; px.update({(X, Y): 'u', (X + 1, Y): 'w', (X, Y - 1): 'g'})
    px = px if l < 3 else edged(px, 'k')
    N = getattr(c, 'brief', (110, 90, 74)[l - 1]); fx(c, N, lambda sc, k: sc.flat(Cell(px if k < N * .6 else {p: v for p, v in px.items() if kept(p[0], p[1], (N - k) / N * 2.5)}), ox, oy))
    if l == 3 and getattr(c, 'brief', 99) > 9 and random.random() < .5: q = {(a, b): 'W' if (a, b) == (0, -2) else 'i' if b < 0 else 'p' for a in (-1, 0, 1, 2) for b in (-2, -1, 0) if not (b == -2 and a in (-1, 2))}; q = Cell(edged(q)); X, Y = x1 + random.uniform(-6, 6), y1 + random.uniform(-2, 3); fx(c, random.randrange(24, 70) if not hasattr(c, 'brief') else 16, lambda sc, k: k > 6 and sc.put(q, X, Y, shadow=False))
class Mire:                                             # level 3: who comes after wades through it
    def __init__(s, h): s.h, s.c = h, h.c; s.at_ = []; s.c.each.append(s)
    def __call__(s, sc, t):
        H = getattr(s.h, 'hook', None); H and H.g and s.at_.append((H.g[0].x, H.g[0].y))
        for g in s.c.foes:
            ran = math.hypot(g.x - getattr(g, 'was', (g.x, g.y))[0], g.y - getattr(g, 'was', (g.x, g.y))[1]); g.was = (g.x, g.y)
            if g.hidden or g.grip or getattr(g, 'wilts', 0) or ran < .4 or g.stunned > 8 or (t + s.c.foes.index(g) * 3) % 14: continue
            if any(abs(g.x - x) < 9 and abs(g.y - y) < 6 for x, y in s.at_): geyser(s.c, g.x, g.y + 1, 1); getattr(g, 'ill', None) or Ill(s.c, g, 3); g.vx *= .3
def take(h, kind, key=True):                            # 0 cut and carried round to his left, 1 back the other way, 2 the hook, to his feet, and the blade comes out
    c, l = h.c, h.l; key and keys.tap('light'); R = (20, 23, 26)[l - 1]; H = getattr(h, 'hook', None) or Hooked(h)
    lo, hi = (-72, 84) if l == 1 else (-54, 62); a, b, w, clip = ((-30, hi, 1, 'reap'), (hi + 2, lo, -1, 'back_reap'), (lo + 2, 14, 1, 'broad_sweep'))[kind]
    if kind == 0: yield from h.move(clip, 0, 5, h.flat(-150, R - 4, w), 'both', go=-1); yield from h.move(clip, 0, 2, h.flat(-160, R - 6, w), 'out'); yield from h.move(clip, 1, 1, h.flat(a, R + 3, w), 'line', go=5)
    elif H.g: th = hi + 4 if kind == 1 else lo - 2; yield from h.move(clip, 0, 3, h.flat(th - 4 * w, R, w), 'both', fn=lambda k: H.set(th - 4 * w, R))
    if not H.g: G = foes(h, R + 24); G and (H.take(G[0]) or cut(h, G[:1], .3))
    m = (7, 8, 7)[kind]; big = not H.g and kind < 2; m = 4 if big else m
    def drag(k):
        t = EASE['both']((k + 1) / m); th = lerp(a, b, t); h.weapon.p = h.flat(th, lerp(R, 14, t) if kind == 2 else R, w); H.set(th - 10 * w * (kind != 2), lerp(R, 12, t) if kind == 2 else R); k % 2 == 0 and chaff(c, *h.P(th, R + 6), l, 1 + l, h.th(th) - 90 * w, 1.1)
        if k > 1: edge(h, lerp(a, b, EASE['both'](k / m)), th, R + 3, 3)
        if k % 4 == 1 and H.g: spurt(c, H.g[0].x, H.g[0].y, 6, l, 1 + l, .8)
    yield from h.move(clip, 1 if kind < 2 else 2, m, None, go=3 if kind < 2 else 0, fn=drag)
    if kind == 2:                                       # out with it: up and over, a gout after the blade
        yield from h.move('hook', 1, 3, h.flat(16, 13, 1), 'line', go=-1, fn=lambda k: H.set(12, 12)); o = H.let(1.6 * h.fwd()[0], 1.4 * h.fwd()[1], 1.2); c.stop = 2; c.jolt = 4 + l
        for g in o: gout(c, g.x, g.y, g.high, l, h)
        if l == 3: boil(h)
        yield from h.move('hook', 2, 2, h.aloft(-70, 24, 1), 'line', go=-3); yield from h.move('hook', 3, 5, h.aloft(-112, 24, 1), 'out', go=-2); return o
    return list(H.g)
def boil(h):                                            # level 3: the way they were dragged bursts open behind them, from its start to where they lie
    W = [m for m in h.c.each if isinstance(m, Mire)]
    if not W or not W[0].at_: return
    A = W[0].at_[-26:]; [later(h.c, 1 + i // 2, lambda x=x, y=y: (geyser(h.c, x, y, 1), h.c.thud(x, y, .2))) for i, (x, y) in enumerate(A[::2])]
def gout(c, x, y, up, l, h):                            # the blade draws one thick rope of it after itself, it breaks into drops
    W0 = (x, y - up); 
    def d(sc, k):
        X, Y, U = h.weapon.tip(h); X, Y = X, Y - U; px = {}; n = 26
        for i in range(n + 1):
            u = i / n
            if k > 2 and abs(math.sin(u * 9 + k)) < (k - 2) * .3: continue
            a, b = lerp(W0[0], X, u), lerp(W0[1], Y, u) - math.sin(u * math.pi) * 7 + k * k * .35; r = ((1.6, 2, 2.6)[l - 1] * (1 - u * .75) * (1 - k * .11)) * (.6 + .4 * abs(math.sin(i * .8)))
            for A in range(-4, 5):
                for B in range(-4, 5):
                    if A * A + B * B <= r * r: px[round(a + A), round(b + B)] = 'W' if A < 0 and B < -r * .3 else 'n' if B > r * .35 else 'p'
        px and sc.put(Cell({(a, b - round(y)): v for (a, b), v in edged(px, 'k').items()}, True), 0, y, shadow=False, z=9)
    fx(c, 6, d); later(c, 4, lambda: [Drop(c, lerp(x, x - 8 * h.f, i / (4 + 3 * l)), y, up + 14 + i, random.uniform(-1.5, 1.5), random.uniform(-.8, .8), random.uniform(.2, 1.6), random.choice((1.5, 2, 2.5, 3))) for i in range(4 + 3 * l)])
def walk_round(h, H, turns=1.0, per=26, key='light', dx=0):    # held: round and round at a walk, they go along
    c, l = h.c, h.l; key and keys.press(key); R = (20, 23, 26)[l - 1]; N = round(turns * per); p0 = h.weapon.p; a0 = p0[1] if p0[0] == 'f' else h.th(0); d0 = h.dir; c.brief = 13
    for k in range(N):
        a = a0 + 360 * turns * EASE['both']((k + 1) / N); q = a % 360; h.dir = 'right' if q < 50 or q > 310 else 'down' if q < 130 else 'left' if q < 230 else 'up'; h.act, h.i, h.own, h.held = 'move', k // 3 % 6, None, True; h.weapon.p = low(a, R, 1); h.reel = math.sin(math.radians(a)) < 0; h.x += dx / N
        H.set((a - 0 if h.dir == 'right' else 180 - a if h.dir == 'left' else a + 90 if h.dir == 'up' else a - 90), R); k % 9 == 0 and H.g and spurt(c, H.g[0].x, H.g[0].y, 6, l, 1 + l, .8)
        yield
    del c.brief; h.dir = d0; h.weapon.p = low(h.weapon.p[1] % 360 - (360 if h.weapon.p[1] % 360 > 200 else 0), R, 1); key and keys.let(key)
def round_big(h, g, turn=1):                            # it does not move, so he does: the blade in it, he swings himself round to its back
    c, l = h.c, h.l; r = 27; keys.tap('light'); yield from h.move('reap', 0, 5, h.flat(-60, 24, 1), 'both', go=-1); yield from h.move('reap', 1, 2, h.flat(4, 24, 1), 'line', go=2); cut(h, [g], 0, stun=30); c.jolt = 3; spot = [h.x, h.y]; N = 13
    for k in range(N):
        t = EASE['both']((k + 1) / N); a = math.radians(180 - 180 * t); X, Y = g.x + math.cos(a) * r, g.y + math.sin(a) * r * Q * 1.35; h.x, h.y = lerp(h.x, X, .6), lerp(h.y, Y, .6); q = math.degrees(math.atan2((g.y - h.y) / Q, g.x - h.x)); h.act, h.i, h.own, h.held = 'run', k // 2 % 6, None, True; h.dir = 'right' if t < .55 else 'up' if t < .8 else 'left'
        h.weapon.p = low(q, 19, 1, 5); h.reel = False; g.stunned = 12; g.shake = k % 2 == 0; g.lean = .1 * math.sin(k); k % 2 == 0 and spurt(c, g.x + 6 * math.cos(math.radians(q)), g.y, 7, l, 3 + l, .9, q + 180, 120); c.dust(h.x, h.y, 2, -1); k % 3 == 0 and heel(c, h.x, h.y, l, 40); yield
    g.shake = False; g.lean = 0; h.x, h.y = g.x + r, g.y; h.dir = 'left'; c.jolt = 5; c.stop = 2; g.hit(-1.5, 0, 0, 24, scrap=False); poison(h, g, 16, 1.4); gout(c, g.x, g.y, g.high, l, h); yield from h.move('hook', 2, 2, h.aloft(-60, 24, 1), 'line', go=-4); yield from h.move('hook', 3, 5, h.aloft(-104, 24, 1), 'out', go=-3)
# ---- scenes
def a_light(level):
    c = Field2(); h = Reaper(c, 40, 60, level); a = Mob(c, 92, 60, 'crab'); b = Mob(c, 176, 66, 'wolf'); come(a, h, 26, .8)
    def go():
        keys.say('A STEP, A SWEEP'); yield from h.stand(12); S = Stand(c, level); G = yield from sweep(h, S, 0); a.way = None; keys.say('AND BACK. IT IS CUT, BUT STILL STANDS'); yield from h.move('reap', 3, 3); yield from sweep(h, S, 1); yield from h.move('back_reap', 3, 3); keys.say('THE THIRD, THE LONG REAP'); G = yield from sweep(h, S, 2, 8)
        keys.say('NOW IT ALL FALLS, AND HE WITH IT'); lay(h, S, G); yield from h.move('broad_sweep', 3, 8); b.x = 170; b.speed = 1.6; b.way = lambda: (h.x + 34, h.y + 3); yield from h.stand(14); wilt(h, a)
        if level == 3: keys.say('LEVEL 3: THE LANE SPITS AT WHO RUNS IN IT')
        yield from h.stand((12, 14, 26)[level - 1]); b.way = lambda: (max(b.x - 2, h.x + 27), h.y); S.leave(24); keys.stick(1); keys.say('LIGHT HELD: STEP, SWEEP, STEP, SWEEP'); S2 = Stand(c, level); yield from mow(h, S2, 4 if level < 3 else 3, lambda g, j: j == 2 and tip_over(h, g)); keys.stick(); keys.say('A ROW BEHIND HIM'); yield from h.stand(8); wilt(h, b); yield from h.stand(12); S2.leave(24); yield from h.stand(24)
    return film(c, go, 210)
def a_heavy(level):
    c = Field2(); h = Reaper(c, 34, 60, level); a = Mob(c, 84, 60, 'crab'); b = Mob(c, 104, 66, 'imp') if level > 1 else None
    def go():
        keys.say('HEAVY: ONE LONG STROKE, THROUGH HIM'); yield from h.stand(10); S = Stand(c, level); G = yield from dash(h, S, (66, 78, 88)[level - 1])
        if level == 3: keys.say('AND STRAIGHT BACK'); yield from dash(h, None, 84, wind=0, key=False)
        yield from h.stand(3); keys.say('HE STOPS. THEN THE LANE FALLS'); lay(h, S, G, 14.); [setattr(g, 'way', None) for g in G]; yield from h.stand(24); [wilt(h, g) for g in G]; yield from h.stand(16); S.leave(20)
        dx = 38 - h.x if level < 3 else 34 - h.x; keys.stick(1 if dx > 0 else -1); abs(dx) > 3 and (yield from h.go(dx, 0, True)); keys.stick(); h.dir = 'right'
        f = [Mob(c, 190 + 8 * i, y, k) for i, (y, k) in enumerate(((60, 'wolf'), (42, 'imp'), (80, 'crab'))[:1 + level - (level == 3) + (level == 3)])]; [setattr(g, 'way', (lambda i=i: (h.x + 44 + 12 * i, h.y + (0, -15, 16)[i]))) or setattr(g, 'speed', 2) for i, g in enumerate(f)]; keys.say('HEAVY HELD: HE TURNS AWAY UNDER IT'); yield from h.stand(3); yield from wind_up(h, 3, 8); keys.say(('TWO TURNS', 'THREE TURNS', 'FOUR TURNS')[level - 1] + ', AND A ROUND STANDS'); yield from h.stand(0); [setattr(g, 'way', None) for g in f]
        S2 = Stand(c, level); yield from whirl(h, level + 1, (52, 66, 76)[level - 1], S2); yield from h.move('broad_sweep', 2, 4, h.flat(-60, 24, -1), 'out', go=3); keys.say('IT FALLS OUTWARD, ALL OF IT'); out_fall(h, S2, f); yield from h.stand(18); [wilt(h, g) for g in f]; yield from h.stand(14); S2.leave(20); yield from h.stand((24, 21, 23)[level - 1])
    return film(c, go, 210)
def out_fall(h, S, G):                                  # the round: each stalk away from him
    for q in S.q: q[6] = (S.t + random.uniform(0, 3), math.degrees(math.atan2((q[1] - h.y) / Q, q[0] - h.x)))
    c = h.c; c.jolt = 3 + h.l; [later(c, 5, lambda q=q: chaff(c, q[0], q[1], h.l, 3, 0, 1.2)) for q in S.q[::4]]; [(cut(h, [g], 0), tip_over(h, g, 1 if g.x > h.x else -1)) for g in G if not g.hidden and math.hypot(g.x - h.x, (g.y - h.y) / Q) < 75]
    if h.l == 3: Lane(h, [(q[0], q[1]) for q in S.q], (0, 0), 60)
    if h.l > 1: [later(c, 5 + i % 3, lambda q=q: Drop(c, q[0], q[1], 2, random.uniform(-.8, .8), random.uniform(-.4, .4), random.uniform(1.4, 2.8), 2)) for i, q in enumerate(S.q[::5])]
def a_big(level):
    c = Field2(); h = Reaper(c, 36, 60, level); a = Mob(c, 96, 60, 'banger'); come(a, h, 30, .7)
    def go():
        keys.say('A BIG ONE STANDS IN IT'); yield from h.stand(10); S = Stand(c, level); yield from sweep(h, S, 0); yield from sweep(h, S, 1); a.way = None; G = yield from sweep(h, S, 2); keys.say('IT DOES NOT FALL, THE ROW LEANS ON IT'); lay(h, S, G); yield from h.move('broad_sweep', 3, 8); yield from h.stand(6); keys.say('SO THROUGH IT'); S2 = Stand(c, level); yield from dash(h, S2, 84); yield from h.stand(3); lay(h, S2, [a]); keys.say('AND EACH STEP AFTER HIM COSTS IT'); a.way = lambda: (h.x - 30, h.y); a.speed = 1; yield from h.stand(26); a.way = None; S.leave(20); keys.press('heavy', 3); yield from h.move('dash', 0, 8, h.flat(150, 24, -1), 'both'); keys.stage(1); yield from h.move('dash', 0, 5, h.flat(160, 22, -1), 'both'); keys.stage(2); yield from h.move('dash', 0, 5, h.flat(168, 20, -1), 'both'); keys.stage(3); keys.say('THREE TURNS'); S2.leave(16); S3 = Stand(c, level); yield from whirl(h, 3, 30, S3); out_fall(h, S3, []); yield from h.stand(8); wilt(h, a, True); yield from h.stand(18); S3.leave(18); yield from h.stand(22)
    return film(c, go, 230)
def a_fight(level):
    c = Field2(ground='wheat'); h = Reaper(c, 42, 62, level); a = Mob(c, 104, 62, 'skeleton'); b = Mob(c, 150, 70, 'wolf'); g = Mob(c, 226, 62, 'butcher'); come(a, h, 27, .6); b.way = lambda: (h.x + 58, h.y + 12); b.speed = .7; g.way = lambda: (max(h.x + 60, 140), h.y - 6); g.speed = 1.1
    def go():
        keys.say('THE SWATHE, IN THE WHEAT'); keys.stick(1); yield from h.go(12); keys.stick(); S = Stand(c, level); yield from sweep(h, S, 0, 5); yield from sweep(h, S, 1, 5); a.way = None; G = yield from sweep(h, S, 2, 6); lay(h, S, G); b.way = None; yield from h.move('broad_sweep', 3, 5); yield from h.stand(2); wilt(h, a); S.leave(12); yield from h.stand(9); keys.say('STEP, SWEEP, STEP, SWEEP'); keys.stick(1); S2 = Stand(c, level); yield from mow(h, S2, 2, lambda q, j: j == 1 and q is b and tip_over(h, q)); keys.stick(); wilt(h, b); yield from closes(g, h, 27, 8)
        g.show = 'wind'; yield from h.stand(4); g.show = 'hit'; g.way = None; h.flash = 2; c.jolt = 3; keys.say('A BLOW TAKEN'); yield from h.move('hurt', 0, 6, None, go=-9); g.show = None; keys.stick(-1); yield from h.roll(-34, 11); keys.stick(); h.dir = 'right'; h.x = max(h.x, 38); g.way = lambda: (h.x + 34, h.y); g.speed = 1.3; S2.leave(16); keys.say('THROUGH IT, AND BACK'); yield from h.stand(2); g.way = None; S3 = Stand(c, level); yield from dash(h, S3, 84); yield from dash(h, None, 80, wind=0, key=False); lay(h, S3, [g], 14.); g.way = lambda: (h.x + 34, h.y); g.speed = .8
        h.dir = 'right'; keys.say('FOUR TURNS'); keys.press('heavy', 3); yield from h.stand(1); yield from crouch(h, 4); S3.leave(14); S4 = Stand(c, level); g.way = None; yield from whirl(h, 4, 34, S4, 6); out_fall(h, S4, []); g.hit(1, 0, 0, 20, scrap=False); yield from h.stand(2); wilt(h, g, True); yield from h.stand(5); S4.leave(13); yield from h.stand(24)
    return film(c, go, 230)
def updown(s):
    def scene(level):
        c = Field2(); h = Reaper(c, 88, 64, level, 'up'); a = Mob(c, 90, 38 if s != 'b' else 34, 'crab'); b = Mob(c, 90, 126, 'crab'); b.speed = 2.4
        near_ = lambda: (h.x + 2, max(h.y + 21, 73))
        def chain(g):
            if s == 'a': S = Stand(c, level); yield from sweep(h, S, 0, 4); yield from sweep(h, S, 1, 4); G = yield from sweep(h, S, 2, 4); lay(h, S, G); yield from h.move('broad_sweep', 3, 6); yield from h.stand(3); wilt(h, g); setattr(b, 'way', b.way or near_); yield from h.stand(6); S.leave(14)
            elif s == 'b': g.way = lambda: (h.x + 2, h.y + h.fwd()[1] / Q * 23); g.speed = .7; yield from draw_in(h, 1, back=8); yield from draw_in(h, -1, back=8); yield from draw_in(h, 1, True, back=8); g.way = None; yield from h.stand(2); wilt(h, g); setattr(b, 'way', b.way or near_); yield from h.stand(6)
            else: yield from take(h, 0); yield from take(h, 1); yield from take(h, 2); yield from h.stand(1); wilt(h, g); setattr(b, 'way', b.way or near_); yield from h.stand(5)
        def go():
            keys.say('LOOKING UP'); keys.stick(0, -1); yield from h.stand(4, 'up'); keys.stick(); yield from chain(a); keys.stick(0, 1); yield from h.go(0, 52 - h.y); keys.stick(); keys.say('LOOKING DOWN, THE SAME'); h.dir = 'down'; yield from h.stand(2, 'down'); yield from chain(b); yield from h.stand(16, 'down')
        return film(c, go, 150)
    return scene
def follow(g, h, d=17, speed=.9): g.speed = speed; g.way = lambda: (h.x + d * (1 if g.x > h.x else -1), h.y)
def b_light(level):
    c = Field2(); h = Reaper(c, 100, 60, level); a = Mob(c, 152, 60, 'crab'); b = Mob(c, 190, 52, 'wolf'); come(a, h, 24, .9)
    def go():
        keys.say('SET BEHIND HIM, DRAWN IN LOW'); yield from h.stand(12); follow(a, h, 23, 1.1); yield from draw_in(h, 1); keys.say('HE STEPS BACK. IT FOLLOWS'); yield from h.move('rip_back', 3, 3); yield from draw_in(h, -1); keys.say('EVERY STEP IT TAKES COSTS IT'); yield from h.move('rip_back', 3, 3); yield from draw_in(h, 1, True); keys.say('THE HOOK TAKES IT ALONG'); yield from h.stand(10); wilt(h, a); yield from h.stand(12)
        keys.stick(1); yield from h.go(110 - h.x, 0, True); keys.stick(-1); h.dir = 'right'; b.x, b.y = 172, h.y; b.way = lambda: (h.x + 24, h.y); b.speed = 1.3; keys.say('LIGHT HELD: HE REAPS WALKING BACKWARD'); yield from h.stand(5); d = Mob(c, 186, h.y + 14, 'imp') if level > 1 else None
        if d: d.way = lambda: (h.x + 42, h.y + 9); d.speed = 1.2
        yield from reap_back(h, 4); keys.stick(); b.way = None; keys.say('AND IT DIES OF FOLLOWING HIM'); yield from h.stand(5); wilt(h, b); yield from h.stand(4); d and wilt(h, d); yield from h.stand(26)
    return film(c, go, 210)
def b_heavy(level):
    c = Field2(); h = Reaper(c, 34, 60, level); a = Mob(c, 80, 60, 'crab'); b = Mob(c, 102, 64, 'imp') if level > 1 else None
    def go():
        keys.say('HEAVY: THE WAY OUT IS THROUGH IT'); yield from h.stand(10); G = yield from way_out(h, (64, 78, 92)[level - 1]); keys.say('IT TURNS, IT FOLLOWS, IT COSTS'); keys.stick(1); [setattr(g, 'speed', 1.4) or setattr(g, 'way', (lambda i=i: (h.x - 20 - 19 * i, h.y + 5 * i))) or setattr(g, 'stunned', 6) for i, g in enumerate(G)]
        for k in range(26): h.x += .5 if h.x < 142 else 0; h.act, h.i = 'move', 5 - k // 3 % 6; h.rest(min(1, (k + 1) / 7)); yield
        keys.stick(); [wilt(h, g) for g in G]; yield from h.stand(18); h.dir = 'right'; keys.say('HEAVY HELD: LOW, BLADE BEHIND HIM'); f = [Mob(c, 186 + 12 * i, y, k) for i, (y, k) in enumerate(((60, 'wolf'), (72, 'crab'), (46, 'imp')))][:level]
        for i, g in enumerate(f): g.speed = 2.1; g.way = (lambda i=i: (h.x + 31 + 8 * i, h.y + (0, 13, -12)[i]))
        yield from wind_up(h, 3, 9); keys.say('HE SPINS AWAY FROM THEM, THEY COME AFTER'); S = Swath(h, 0, 12, 0, 150)
        for g in f: g.speed = 1.5
        L = (50, 66, 84)[level - 1]
        def trail(k, th): k % 2 == 0 and S.to(h.x + 6, h.y + 5 + 3 * math.sin(k * .5), 1)
        yield from whirl(h, level + 1, -L, None, 7, fn=trail); S.done = S.t
        yield from h.move('broad_sweep', 2, 4, h.flat(-60, 24, -1), 'out'); keys.say(('EACH STALK TRODDEN COSTS THEM', 'THEY CARRY IT ON, PRINT BY PRINT', 'AND WHAT THEY TREAD ON REARS UP')[level - 1]); [setattr(g, 'stunned', 0) or setattr(g, 'speed', 2.7) or setattr(g, 'way', (lambda i=i: (h.x + 24 + 15 * (i > 0), h.y + (0, 12, -12)[i]))) for i, g in enumerate(f)]; yield from h.stand(22); [setattr(g, 'way', None) or wilt(h, g) for g in f]; yield from h.stand(25)
    return film(c, go, 210)
def b_big(level):
    c = Field2(); h = Reaper(c, 108, 60, level); a = Mob(c, 166, 60, 'banger'); come(a, h, 29, 1)
    def go():
        keys.say('THE HOOK CAN NOT PULL A BIG ONE'); yield from h.stand(14); follow(a, h, 27, .9); yield from draw_in(h, 1); yield from draw_in(h, -1); yield from draw_in(h, 1, True); keys.say('BUT IT MUST FOLLOW HIM'); keys.stick(-1); 
        for k in range(20): h.x -= .8; h.act, h.i = 'move', 5 - k // 3 % 6; h.rest(min(1, (k + 1) / 7)); yield
        keys.stick(); a.way = None; keys.say('THROUGH IT, OUT BEHIND'); a.x = min(a.x, h.x + 34); yield from way_out(h, 78); a.speed = .9; a.way = lambda: (h.x - 28, h.y); keys.say('AND IT TURNS, AND PAYS AGAIN'); keys.stick(1)
        for k in range(32): h.x = min(141, h.x + .7); h.act, h.i = 'move', 5 - k // 3 % 6; h.rest(min(1, (k + 1) / 7)); yield
        keys.stick(); a.way = None; keys.say('IT DIES OF WALKING'); wilt(h, a, True); yield from h.stand(40)
    return film(c, go, 230)
def b_fight(level):
    c = Field2(ground='sand'); h = Reaper(c, 78, 60, level); a = Mob(c, 128, 60, 'skeleton'); b = Mob(c, 176, 70, 'wolf'); g = Mob(c, 236, 60, 'ogre'); come(a, h, 24, .9); b.way = lambda: (h.x + 48, h.y + 9); b.speed = .8
    def go():
        keys.say('WALKS BACKWARD, OVER THE SAND'); keys.stick(1); yield from h.go(26); keys.stick(); follow(a, h, 23, 1.1); yield from draw_in(h, 1); yield from draw_in(h, -1); follow(b, h, 26, 1.1); yield from draw_in(h, 1, True); a.way = None; yield from h.stand(3); wilt(h, a); keys.say('THEY FOLLOW HIM'); g.speed = 1.5; g.way = lambda: (h.x + 52, h.y); keys.stick(-1); yield from reap_back(h, 2); keys.stick(); b.way = None; wilt(h, b); yield from closes(g, h, 30, 24)
        g.show = 'wind'; yield from h.stand(5); g.show = 'hit'; g.way = None; keys.say('A MISS'); keys.stick(1); h.y0 = h.y; yield from h.roll(56, 12); keys.stick(); g.show = None; h.dir = 'left'; yield from h.stand(3); g.dir = 'right'; keys.say('IT TURNS, IT PAYS'); follow(g, h, 27, .9); g.x = min(g.x, h.x - 27); yield from draw_in(h, 1, quick=2); keys.say('THROUGH IT'); g.way = None; g.x = max(g.x, h.x - 32); yield from way_out(h, 80); g.speed = 1.1; g.way = lambda: (h.x + 30, h.y); keys.stick(-1)
        for k in range(18): h.x -= .5 if h.x > 38 else 0; h.act, h.i = 'move', 5 - k // 3 % 6; h.rest(min(1, (k + 1) / 7)); yield
        keys.stick(); g.way = None; keys.say('AND THE TRAIL TAKES IT'); h.row.rear(g.x); c.jolt = 6; g.hit(0, 0, 0, 20, scrap=False); poison(h, g); yield from h.stand(6); wilt(h, g, True); yield from h.stand(25)
    return film(c, go, 230)
def c_light(level):
    c = Field2(); h = Reaper(c, 78, 56, level); a = Mob(c, 128, 56, 'crab'); b = Mob(c, 97, 78, 'imp') if level > 1 else None; d = Mob(c, 102, 31, 'wolf', 'left') if level > 2 else None; come(a, h, 27, .8)
    def go():
        if level == 3: Mire(h)
        keys.say('THE BLADE GOES IN AND DOES NOT LET GO'); yield from h.stand(14); a.way = None; yield from take(h, 0); keys.say(('ITS HEELS PLOUGH THE GRASS', 'ALL IT MEETS COMES ALONG', 'THE WAY THEY WENT DIES')[level - 1]); yield from take(h, 1); keys.say('THE HOOK, TO HIS FEET, AND OUT'); o = yield from take(h, 2); yield from h.stand(14); [wilt(h, g) for g in o]; yield from h.stand(18)
        e = Mob(c, 184, h.y, 'crab'); come(e, h, 27, 2.6); e2 = Mob(c, -14 if level > 1 else -200, h.y + 12, 'imp', 'right'); e2.way = lambda: (h.x - 34, h.y + 6); e2.speed = 1.6; keys.say('LIGHT HELD: ROUND AND ROUND, AT A WALK'); yield from h.stand(18); e.way = None; H = h.hook; yield from h.move('reap', 0, 4, h.flat(-60, 22, 1), 'both'); yield from h.move('reap', 1, 2, h.flat(-10, 22, 1), 'line', go=4); H.take(e); yield from walk_round(h, H, 1.1, 30, dx=26); e2.way = None; o = H.let(2.4 * h.f, 0, 1.6, 0); c.jolt = 4; [gout(c, g.x, g.y, 8, level, h) for g in o[:1]]; yield from h.move('hook', 2, 6, h.aloft(-100, 24, 1), 'out', go=-2); [wilt(h, g) for g in o]; e2.hidden or e2 in o or level < 2 or wilt(h, e2); yield from h.stand(34)
    return film(c, go, 210)
def c_heavy(level):
    c = Field2(); h = Reaper(c, 30, 60, level); a = Mob(c, 72, 60, 'crab'); b = Mob(c, 96, 66, 'imp') if level > 1 else None
    def go():
        level == 3 and Mire(h); H = Hooked(h); keys.say('HEAVY: THE DASH TAKES HIM ALONG'); yield from h.stand(10); keys.tap('heavy'); R = (20, 23, 26)[level - 1]; yield from h.move('dash', 0, 6, h.flat(-140, R, 1), 'both', go=-4); h.tremble = 1; yield from h.move('dash', 0, 3, h.flat(-150, R - 3, 1), 'line', go=-1); h.tremble = 0; c.dust(h.x, h.y, 8, 1)
        yield from h.move('run', 1, 1, h.flat(-80, R, 1), 'line', go=9); edge(h, -140, -80, R + 3); yield from h.move('long_lunge', 1, 1, h.flat(-8, R, 1), 'line', go=11); edge(h, -80, -8, R + 3); G = foes(h, R + 28); G and H.take(G[0])
        L = (46, 54, 62)[level - 1]; n = 9; keys.say('EVERY STEP OF IT COSTS HIM')
        def run(k): H.set(-8, R); k % 2 == 0 and (spurt(c, H.g[0].x, H.g[0].y, 7, level, 3 + level, 1, 180, 120)); chaff(c, h.x + 14, h.y + 3, level, 2 + level, 180, 1.8); c.dust(h.x - 5, h.y, 2, 1); h.i = (1, 2, 4, 5)[k // 2 % 4]
        yield from h.move('run', 1, n, h.flat(-6, R, 1), 'out', go=L, fn=run); o = H.let(2.8, 0, 1.8, 14); c.jolt = 5; [gout(c, g.x, g.y, 8, level, h) for g in o[:1]]; yield from h.move('hook', 2, 2, h.aloft(-60, 24, 1), 'line', go=3); yield from h.move('hook', 3, 7, h.aloft(-110, 24, 1), 'out'); yield from h.stand(8); [wilt(h, g) for g in o]; yield from h.stand(12)
        keys.stick(-1); yield from h.go(66 - h.x, 0, True); keys.stick(); h.dir = 'right'; f = [Mob(c, 186, 60, 'wolf'), Mob(c, 200, 78, 'crab'), Mob(c, 196, 40, 'imp')][:level]; [setattr(g, 'way', (lambda i=i: (h.x + (30, 36, 34)[i], h.y + (2, 15, -14)[i]))) or setattr(g, 'speed', 2.6) for i, g in enumerate(f)]; keys.say('HEAVY HELD'); yield from wind_up(h, 3, 9); keys.say(('TWO', 'THREE', 'FOUR')[level - 1] + ' TURNS WITH THEM ON THE BLADE'); [setattr(g, 'way', None) for g in f]; done = []
        def ride(k, th):
            if len(H.g) < level:
                for g in f:
                    if g not in H.g and math.hypot(g.x - h.x, (g.y - h.y) / Q) < R + 34 and abs((math.degrees(math.atan2((g.y - h.y) / Q, g.x - h.x)) - h.th(th) + 180) % 360 - 180) < 40: H.take(g); break
            H.set(th, R)
        yield from whirl(h, level + 1, (22, 30, 36)[level - 1], None, 8, carry=lambda g: g in f, fn=ride); keys.say('AND LET GO'); o = H.let(4.2, 0, 2.6, 16); c.jolt = 6; c.stop = 2; h.weapon.p = h.flat(20, R, -1); [gout(c, g.x, g.y, 8, level, h) for g in o[:1]]; yield from h.move('broad_sweep', 2, 5, h.flat(-46, 24, -1), 'out', go=3); yield from h.stand(12); [wilt(h, g) for g in f]; yield from h.stand(30)
    return film(c, go, 210)
def c_big(level):
    c = Field2(); h = Reaper(c, 48, 58, level); a = Mob(c, 110, 58, 'banger'); come(a, h, 28, .8)
    def go():
        keys.say('A BIG ONE STANDS LIKE A POST'); yield from h.stand(26); a.way = None; keys.say('SO HE SWINGS HIMSELF ROUND IT'); yield from round_big(h, a); yield from h.stand(6); keys.say('IT TURNS, HE IS GONE AGAIN'); a.way = lambda: (h.x - 28, h.y); a.speed = .7; yield from h.stand(18); a.way = None; a.x = min(a.x, h.x - 27); H = Hooked(h); f = Mob(c, h.x + 4, 114, 'crab', 'right'); f.way = lambda: (h.x + 24, h.y + 14); f.speed = 3.4; keys.tap('heavy'); keys.say('THE SPIN CUTS IT ROUND AND ROUND'); keys.press('heavy', 3); yield from h.move('dash', 0, 7, h.flat(140, 24, -1), 'both'); keys.stage(1); yield from h.move('dash', 0, 5, h.flat(152, 22, -1), 'both'); keys.stage(2); yield from h.move('dash', 0, 5, h.flat(164, 20, -1), 'both'); keys.stage(3); f.way = None; yield from whirl(h, 3, 24); a.x = min(a.x, h.x - 25); yield from h.move('broad_sweep', 2, 5, h.flat(-46, 24, -1), 'out'); yield from h.stand(8); wilt(h, a, True); wilt(h, f); yield from h.stand(40)
    return film(c, go, 230)
def c_fight(level):
    c = Field2(ground='poppies'); h = Reaper(c, 56, 58, level); a = Mob(c, 118, 58, 'crab'); b = Mob(c, 90, 90, 'wolf'); g = Mob(c, 230, 58, 'lumberjack'); come(a, h, 27, .8); b.way = lambda: (h.x + 4, h.y + 26); b.speed = .5; g.way = lambda: (h.x + 74, h.y + 2); g.speed = 1.1
    def go():
        Mire(h); keys.say('CARRIED OFF, PAST THE POPPIES'); keys.stick(1); yield from h.go(10); keys.stick(); a.way = None; a.x = min(a.x, h.x + 28); yield from take(h, 0); b.way = None; keys.say('THEY COME ALONG'); yield from take(h, 1); o = yield from take(h, 2); yield from h.stand(6); [wilt(h, q) for q in o]; yield from h.stand(6); yield from closes(g, h, 28, 22); keys.say('A BLOW TAKEN'); g.show = 'wind'; yield from h.stand(4); g.show = 'hit'; g.way = None; h.flash = 2; c.jolt = 3; yield from h.move('hurt', 0, 5, None, go=-8); g.show = None; keys.stick(-1); yield from h.roll(-18, 9); keys.stick(); h.dir = 'right'; yield from closes(g, h, 29, 14); keys.say('ROUND IT, INTO ITS BACK'); yield from round_big(h, g); b.hidden or wilt(h, b)
        h.dir = 'left'; g.way = lambda: (h.x - 30, h.y); g.speed = .9; f = [Mob(c, 186, 50, 'imp'), Mob(c, 190, 74, 'crab')]; [setattr(q, 'way', (lambda i=i: (h.x + 25, h.y + (-8, 13)[i]))) or setattr(q, 'speed', 3) for i, q in enumerate(f)]; keys.say('FOUR TURNS WITH THEM ON THE BLADE'); keys.press('heavy', 3); yield from h.stand(3); yield from crouch(h, 4); g.way = None; [setattr(q, 'way', None) for q in f]; H = h.hook
        def ride(k, th):
            for q in f:
                if q not in H.g and len(H.g) < 2 and k > 2 and math.hypot(q.x - h.x, (q.y - h.y) / Q) < 64 and abs((math.degrees(math.atan2((q.y - h.y) / Q, q.x - h.x)) - h.th(th) + 180) % 360 - 180) < 40: H.take(q); break
            H.set(th, 26)
        yield from whirl(h, 4, 4, None, 7, carry=lambda q: q in f, fn=ride); H.let(-4, 0, 2.4, 16); c.jolt = 6; yield from h.move('broad_sweep', 2, 4, h.flat(-46, 24, -1), 'out'); yield from h.stand(5); [q.hidden or wilt(h, q, q is g) for q in (*f, g)]; yield from h.stand(34)
    return film(c, go, 230)
SCENES = dict(arms=arms, a_light=a_light, a_heavy=a_heavy, a_big=a_big, a_fight=a_fight, a_updown=updown('a'), b_light=b_light, b_heavy=b_heavy, b_big=b_big, b_fight=b_fight, b_updown=updown('b'), c_light=c_light, c_heavy=c_heavy, c_big=c_big, c_fight=c_fight, c_updown=updown('c'))
LEVELS = {**{f'{s}_{k}': (2,) for s in 'abc' for k in ('big', 'updown')}, **{f'{s}_fight': (3,) for s in 'abc'}}
