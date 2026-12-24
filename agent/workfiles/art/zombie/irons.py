# irons.py: the Irons he was laid in: a padlock on a rusty chain, a ball on thick links, two chains and the piece of wall they were let into.
# a It Keeps Coming, b Shackled, c Wound Round (scratch/zombie/irons/page.txt). the chain is chain.py's (verlet, two ticks a frame) with four laws: a chain never stretches
# (its last pass runs from his hand outward, and what hangs at its end is moved by what is missing: a foe that flies is jerked back), the iron and the links are solid
# to him (they come round him on the near side), the ground is measured as seen (a px down the view is 1.7 px of land), both ends may be held: his wrist, the iron, a leg
from scene import *
import scene
Q = .58; G_ = .22
LEN = {1: 37, 2: 40, 3: 40}; FREE = {1: 43, 2: 50, 3: 53}; BOW = {1: 8, 2: 11, 3: -13}; TURN = {1: 6, 2: 6, 3: 3.5}; LINK_ = {1: 3.3, 2: 4.6, 3: 4.2}; RAD = {1: 5, 2: 8, 3: 13}; MU = {1: .09, 2: .075, 3: .085}
def sgn(v): return 1 if v >= 0 else -1
def fx(c, n, fn, wait=0): t0 = c.t + wait; c.each.append(lambda sc, t: fn(t - t0, sc) if 0 <= t - t0 < n else None)
def film(c, g, *more):
    end = []
    def whole(): yield from g; end.append(len(c.sc.frames) + 1)
    c.run(whole(), *more, n=300); c.sc._close(); return c.sc.frames[:end[0] if end else 300]
# the links, turned as they lie: one flat (a ring with its hole), the next on its edge
LT = {1: 'ouw', 2: 'ynk', 3: 'Wyb'}
@functools.lru_cache(maxsize=None)
def link(level, flat, ang, hot):
    T = 'WWs' if hot == 2 else 'Wso' if hot else LT[level]; L = LINK_[level] / 2 + (.9 if level == 1 else 1.4); w = {1: 1.5, 2: 2.5, 3: 1.8}[level]
    def fn(u, v):
        if flat:
            d = math.hypot(max(0, abs(u) - (L - w)), v); 
            if d > w + .15 or abs(u) > L + .2: return
            if abs(v) < (.5 if level == 1 else .8) and abs(u) < L - (1.1 if level == 1 else 1.6): return 'k'
        elif abs(u) > L or abs(v) > (.5 if level == 1 else 1.05): return
        s = v * lit - u * .15; return T[0] if s < -.45 else T[1] if s < .9 else T[2]
    lit = 1 if math.cos(math.radians(ang)) >= 0 else -1; return ink(shape(fn, ang, (L + 1, w + 1)))
def shins(q, me):                                    # a link on the ground lies round his legs, never in them
    if me is None or q[2] > 6: return
    dx, dy = q[0] - me.x, q[1] * Q - me.y; d = (dx / 5) ** 2 + (dy / 3.4) ** 2
    if d >= 1: return
    if d < .02: q[1] = (me.y + 3.4) / Q; return
    k = d ** -.5; q[0], q[1] = me.x + dx * k, (me.y + dy * k) / Q
def pull(q, g, r=None):                              # the chain is at its end: what hangs there comes with it
    if isinstance(q, Load) and q.on: q = q.on
    m = math.hypot(*g); u = [v / m for v in g]
    if isinstance(q, Load):
        q.x += g[0]; q.Y += g[1]; q.z = max(0, q.z + g[2]); out = -(q.vx * u[0] + q.vy * u[1] + q.vz * u[2])
        if out > 0: q.vx += out * u[0]; q.vy += out * u[1]; q.vz += out * u[2]
        return
    q.x += g[0]; q.y += g[1] * Q; q.lift = max(0, q.lift + g[2]); out = -(q.vx * u[0] + q.vy * u[1])
    if out <= .1: return
    q.vx += out * u[0] * 1.0; q.vy += out * u[1]
    if out > 1.6 or q.big and out > .7:              # jerked off its feet
        way = sgn(u[0]); q.vx = way * min(1.5, out * .5); q.vu = 0 if q.big else 2.1; q.lift += 0 if q.big else .2; q.spin = 0 if q.big else -way * 7; q.stunned = max(q.stunned, 24); q.flash = 2; q.c.jolt = max(q.c.jolt, 3)
        if q.big: q.lean = -.3 * way; q.c.go(unlean(q))
        if r: r.twang = 5
        q.c.dust(q.x, q.y, 8, way); q.c.burst('turf', q.x, q.y + 1, 1, 4, 1.6, None, 360, lift=1.6, shape='leaf', rest=10, glow=False)
class Rope:
    """links from start() to end(), both (x, y, height); pulses run along it and strike what is at the end"""
    def __init__(s, c, level, start, end, total, slack=None):
        s.c, s.level, s.start, s.end, s.n = c, level, start, end, round(total / LINK_[level]); s.cuff = None; a, b = start(), end(); s.p = [[lerp(a[0], b[0], i / s.n), lerp(a[1], b[1], i / s.n) / Q + 9 * math.sin(i / s.n * math.pi), 0] for i in range(s.n + 1)]; s.o = [q[:] for q in s.p]; s.pulses = []; s.twang = 0; s.hot = 0; s.hidden = False; s.free = s.n
    def tick(s, me=None):
        a, b = s.start(), s.end(); p, o = s.p, s.o; old = [q[:] for q in p]; n = len(p) - 1; K = LINK_[s.level]
        for i in range(1, n):
            v = [(p[i][k] - o[i][k]) * .97 for k in range(3)]
            if p[i][2] <= .3: m = math.hypot(v[0], v[1]); f = max(0, m - .1) / m if m else 0; v[0] *= f; v[1] *= f
            m = math.hypot(*v); f = min(1, 9 / m) if m else 1; p[i] = [p[i][0] + v[0] * f, p[i][1] + v[1] * f, max(0, p[i][2] + v[2] * f - G_)]
        p[0] = [a[0], a[1] / Q, a[2]]; p[n] = [b[0], b[1] / Q, b[2]]
        for _ in range(12):
            for i in range(n):
                u, w = p[i], p[i + 1]; d = [w[k] - u[k] for k in range(3)]; l = math.sqrt(sum(q * q for q in d)) or 1e-6; t = K if l > K else K * .62 if l < K * .62 else None
                if t is None: continue
                wu, ww = float(i > 0), float(i + 1 < n); e = (l - t) / l / max(1, wu + ww)
                for k in range(3): u[k] += d[k] * e * wu; w[k] -= d[k] * e * ww
            for i in range(1, n): p[i][2] = max(0, p[i][2]); shins(p[i], me)
        s.o = old
        for q in list(s.pulses):                     # a blow on its way: it lifts each link it goes through
            q[0] += q[1] * .5; i = round(q[0])
            if 0 < i < n: p[i][2] += 2.2; p[i][1] -= .4
            if q[0] >= n or q[0] <= 0 and q[1] < 0: s.pulses.remove(q); q[2]()
        s.twang = max(0, s.twang - .5)
        s.fit()
    def fit(s):                                       # both ends held, no link too long: what is missing at the far end, or None
        a, b, p = s.start(), s.end(), s.p; n = len(p) - 1; p[0] = [a[0], a[1] / Q, a[2]]; e = p[n] = [b[0], b[1] / Q, b[2]]
        for _ in range(20): s.law(range(n, 1, -1), -1); s.law(range(n), 1); g = [p[n][k] - e[k] for k in range(3)]; p[n] = e[:]
        for i in range(1, n): p[i] = [p[i][k] - g[k] * i / n for k in range(3)]      # what is left, under a px, all links share
        return g if math.hypot(*g) > .15 else None
    def law(s, order, way):                         # no link is longer than it is: from one end to the other
        p, K = s.p, LINK_[s.level] * 1.01
        for i in order:
            u, w = p[i], p[i + way]; d = [w[k] - u[k] for k in range(3)]; l = math.hypot(*d)
            if l > K: p[i + way] = [u[k] + d[k] * K / l for k in range(3)]
    def pulse(s, then, speed=1.3, back=False): s.pulses.append([len(s.p) - 1.1 if back else 1, -speed if back else speed, then])
    def cut(s, n):                                  # links that lie round him are not in the free part
        n = max(1, min(s.n, n))
        while len(s.p) - 1 > n: s.p.pop(1 if len(s.p) > 2 else 0); s.o.pop(1 if len(s.o) > 2 else 0)
        while len(s.p) - 1 < n: a, b = s.p[0], s.p[1]; m = [(a[k] + b[k]) / 2 for k in range(3)]; s.p.insert(1, m); s.o.insert(1, m[:])
    def draw(s, sc, z=0):
        if s.hidden: return
        n = len(s.p) - 1; at = {round(q[0]) for q in s.pulses}
        for i in range(n):
            (ax, ay, az), (bx, by, bz) = s.p[i], s.p[i + 1]; x, y, u = (ax + bx) / 2, (ay + by) / 2 * Q, (az + bz) / 2; dy = (by - ay) * Q - (bz - az); a = round(math.degrees(math.atan2(dy, bx - ax)) / 15) * 15 % 360
            hot = 2 if s.twang > 2 or any(abs(i - k) < 2 for k in at) else 1 if n - 1 - 2 * s.hot <= i and s.hot and i % 2 == (n - 1) % 2 else 0
            if i % 2 == 0 and s.level < 3 or i % 2: sc.flat(Cell({(q, r): 'g' for q in range(-2, 2) for r in (0, 1)}), x, y + 1)
            sc.put(Cell(link(s.level, i % 2 == 1, a, hot), True), x, y, lift=u, shadow=False, z=z + (.2 if i % 2 else 0))
LOCK = ('...yWyb...', '..yWkkbn..', '..yb..bn..', '..yb..bn..', '..yb..bn..', 'sssssssooo', 'soouuuuuuw', 'souokkouuw', 'souokkouuw', 'souuokuuuw', 'soouokuuww', 'ouuuuuuwww', 'uwwwwwwwww')
def lock(ang, open_, hot):
    px = {}
    for j, r in enumerate(LOCK):
        for i, v in enumerate(r):
            if v == '.' or open_ and j == 4 and i > 5: continue
            px[i - 5, j - 6 - (2 if open_ and j < 4 else 0)] = v
            if open_ and j == 4 and i < 5: px[i - 5, j - 7] = v
    if hot: T = (dict(u='o', w='u', k='w', o='s'), dict(u='s', o='s', w='o', k='r', s='W'))[hot - 2] if hot > 1 else dict(w='r', u='o'); px = {q: T.get(v, v) for q, v in px.items()}
    return ink(turned(px, (0, 0), ang))
def ball(roll, hot, r=8.6, to=1):                   # a riveted rust band goes round it as it rolls; the staple its chain hangs in looks at him, one leg of it broken
    px = {}; a = math.radians(roll); R = math.ceil(r)
    for x in range(-R, R + 1):
        for y in range(-R, R + 1):
            d = math.hypot(x, y) / r
            if d > 1: continue
            u = x * math.cos(a) + y * math.sin(a); v = -x * math.sin(a) + y * math.cos(a); l = -(x * .6 + y * .8) / r; h = 2.0 + .0 * u; bow = v - 2.6 * (1 - (u / r) ** 2) + 1.6
            c = 'W' if .62 < l < .74 and x < -2 else 'b' if l > .46 else 'n' if l > -.12 else 'k'
            if abs(bow) < 1.7: c = ('s' if l > .2 else 'o') if round(u) % 5 == 0 and abs(bow) < .7 else 'u' if l > .1 else 'w'
            if math.hypot(u - 3.5, v + 5) < 1.7 or math.hypot(u + 5.4, v - 5) < 1.5: c = 'k'
            if hot > 1: c = ({'n': 'w', 'b': 'r', 'y': 'o', 'W': 's', 'o': 'u', 'u': 'w', 'w': 'k', 's': 'o'} if hot == 2 else {'n': 'r', 'b': 'o', 'y': 's', 'o': 'w', 'u': 'w', 'w': 'k', 's': 'u'}).get(c, c)
            elif hot == 1 and d > .72 and l < -.1: c = 'u' if d < .88 else 'o'
            px[x, y] = c
    for (x, y), v in {(7, -4): 'u', (7, -3): 'u', (7, 3): 'u', (8, -4): 'o', (9, -4): 'o', (10, -3): 'o', (10, -2): 'u', (10, -1): 'u', (10, 0): 'u', (10, 1): 'w', (9, 3): 'w', (8, 3): 'u', (8, 4): 'w'}.items(): px[x * to, y + 1] = v
    return ink(px)
@functools.lru_cache(maxsize=None)
def wall(ang, lamp, who):                           # lamp 0..3 how bright, who: where a dark something stands behind the bars, or 99
    px = {}
    for x in range(-13, 14):
        jag = round(2.4 * soft(x * 1.3, 7, 3) * 2 - 2 + (2 if x > 7 else 0) + (1.5 if x < -9 else 0)); low = round(1.6 * noise2(x // 3, 4)) if abs(x) > 8 else 0
        for y in range(-19 + jag, 1 - low):
            if x < -12 + (y % 5 > 2) or x > 12 - (y % 7 > 3): continue
            top = y < -15 + jag * .6
            row = (y + 15) // 4; m = (y + 15) % 4; k = (x + 13 + (row % 2) * 4) % 8
            if top: c = 'W' if soft(x * 1.2, y * 2, 8) > .56 else 'y' if soft(x, y, 5) > .3 else 'b'
            elif m == 3 or k == 7: c = 'k' if y > -9 else 'n'
            else: c = 'W' if m == 0 and k < 6 or k == 0 and x < 6 else 'y' if k < 6 else 'b'
            if not top and noise2(x // 3 + 5, row, 9) > .7 and c in 'yW': c = 'b'
            if x > 10 and c in 'yW': c = 'b'
            if not top and y > -4 and soft(x, y, 21) > .62: c = 'g'
            if top and soft(x, y, 4) > .72: c = 'g'
            px[x, y] = c
    for x in range(-6, 6):
        for y in range(-13, -4):
            if x in (-6, 5) or y in (-13, -4): px[x, y] = 'k'; continue
            g = 'W' if lamp > 1 or y > -9 - lamp * 2 else 'y'; g = 'y' if lamp == 0 and y > -8 else 'b' if lamp == 0 else g
            if abs(x - who) < 2 + (y > -9): g = 'n' if lamp else 'k'
            px[x, y] = 'k' if x in (-4, -1, 2) else g
    for sx in (-14, 12):                             # the staples the chains were let into, rust
        for a, b, v in ((0, 0, 'o'), (1, 0, 'o'), (2, 1, 'u'), (-1, 1, 'o'), (-1, 2, 'u'), (2, 2, 'w'), (0, 3, 'w'), (1, 3, 'w'), (0, 1, 'k'), (1, 1, 'k'), (0, 2, 'k'), (1, 2, 'k')): px[sx + a, -8 + b] = v
    return ink(turned({(x, y + 9): v for (x, y), v in px.items()}, (0, 0), ang))
CUFF_ = {}
def cuff(shut):                                     # the free iron: two jaws and a hinge
    return ink({(-2, -2): 'W', (-1, -3): 'W', (0, -3): 'y', (1, -2): 'b', (2, -1): 'b', (-3, -1): 'y', (-3, 0): 'b', (-2, 1): 'b', (-1, 2): 'n', (0, 2): 'n', (1, 1): 'n', (2, 0): 'n'} if shut else {(-3, -3): 'W', (-2, -4): 'W', (-4, -2): 'y', (-4, -1): 'b', (-3, 0): 'b', (-2, 1): 'b', (0, 2): 'n', (1, 1): 'n', (2, 0): 'b', (3, -1): 'y', (3, -2): 'W', (-1, 2): 'n'})
class Load:
    """what hangs at the chain: a mass with its own speed; x, y, z its foot; a string of length free to anchor()"""
    def __init__(s, w, kind, x, y, anchor, free, r=None):
        s.w, s.c, s.kind, s.x, s.Y, s.z, s.anchor, s.free = w, w.c, kind, x, y / Q, 0, anchor, free; s.vx = s.vy = s.vz = 0; s.r = r or RAD[w.level]; s.mu = MU[w.level]; s.on = None; s.drive = None; s.ang = 0; s.roll = 0; s.heat = 0; s.taut = False; s.hits = None; s.done = set(); s.trail = []; s.sm = False; s.tt = 0; s.land = None; s.hidden = False; s.a0 = None; s.snap = None; s.path = None; s.by = None; s.soft = 1; s.fallen = 0; s.behind = False; s.veer = None
    @property
    def y(s): return s.Y * Q
    def speed(s): return math.hypot(s.vx, s.vy, s.vz)
    def top(s):                                      # where a chain takes hold of it
        if s.on: return leg(s.on)()
        a = s.anchor(); dx, dy = a[0] - s.x, a[1] - s.y; m = math.hypot(dx, dy) or 1
        if s.kind == 'ball': return s.x + 10 * sgn(dx), s.y + dy / m * 2 + .3, s.z + 6
        if s.kind == 'lock': return s.x + dx / m * 4, s.y + dy / m, s.z + 9
        return s.x, s.y, s.z + 1
    def throw(s, x, y, n, hop=None, bow=None):       # sets it going so that it is at x, y in n frames: through the air with a hop, else along the ground, round him on the near side
        T = 2 * n; Y = y / Q; s.path = None
        if hop is None:
            me = s.w.me; b = bow or BOW[s.w.level]; cross = (s.x - me.x) * (x - me.x) < 0; s.path = dict(t=0, T=T, x0=s.x, y0=s.y, x1=x, y1=y, bow=b if cross else 0, wide=s.r * .8 + (46 if bow else 17), hold=0); s.vz = .5
        else: s.vx, s.vy, s.vz = (x - s.x) / T, (Y - s.Y) / T, G_ * T / 2 - s.z / T
        s.sm = True; s.done = set(); s.tt = 0; s.behind = hop is not None
    def steer(s):
        q = s.path; me = s.w.me
        if q['hold'] > 0: q['hold'] -= 1; s.vx = s.vy = 0; return
        q['t'] += 1; e = 1 - (1 - q['t'] / q['T']) ** 1.7; x = lerp(q['x0'], q['x1'], e); y = lerp(q['y0'], q['y1'], e)
        if q['bow']: k = min(1, abs(x - me.x) / q['wide']); y = lerp(y, me.y + q['bow'], .5 + .5 * math.cos(k * math.pi))
        s.vx, s.vy = x - s.x, y / Q - s.Y; m = math.hypot(s.vx, s.vy)
        if m > 9: s.vx *= 9 / m; s.vy *= 9 / m
        if q['t'] >= q['T']: s.path = None
    def solid(s):                                    # the iron is solid to him
        me = s.w.me
        if s.kind == 'cuff' or s.z > 14 or me.lift > 8: return
        a, b = (s.r * .8 + 3) * 1.19 + .5, 6.2; dx, dy = s.x - me.x, s.y - me.y; d = (abs(dx) / a) ** 4 + (abs(dy) / b) ** 4
        if d >= 1: return
        if abs(dx) > a * .72: s.x = me.x + sgn(dx) * a * max(0, 1 - (abs(dy) / b) ** 4) ** .25; s.vx = 0 if s.vx * dx < 0 and s.z <= 0 else s.vx
        else: w = -1 if dy < -1 else 1; s.Y = (me.y + w * b) / Q; s.vy = 0
    def tick(s):
        c = s.c
        if s.on: q = leg(s.on)(); s.x, s.Y, s.z = q[0] + {'lock': 4, 'ball': 9}.get(s.kind, 0) * s.side, (s.on.y + (2 if s.kind != 'ball' else -3)) / Q, max(0, q[2] - 3); s.vx = s.vy = s.vz = 0; s.path = None; return
        if s.anchor is not s.by: s.by = s.anchor; s.a0 = None      # held elsewhere now: no jump of the hand
        a = s.anchor(); va = [(u - v) * .5 for u, v in zip(a, s.a0 or a)]; s.a0 = a; va = va if math.hypot(*va) < 3 else [0, 0, 0]; s.vz -= G_
        if s.path: s.steer()
        elif s.veer: s.vx = max(-.5, min(.5, s.vx))
        if s.drive: s.drive(s)
        x0, Y0 = s.x, s.Y; s.x += s.vx; s.Y += s.vy; s.z += s.vz
        if s.z <= 0:
            s.z = 0; hard = -s.vz
            if hard > 1.3:
                s.vz = hard * .22 if hard > 2 else 0; s.vx *= .55; s.vy *= .55
                if s.land: g = s.land; s.land = None; g()
                else: c.thud(s.x, s.y, .3 * s.w.level ** .5)
            else: s.vz = 0
            v = math.hypot(s.vx, s.vy); m = max(0, v - (.3 if s.veer else s.mu)) / v if v else 0; s.vx *= m; s.vy *= m
        d = (s.x - a[0], s.Y - a[1] / Q, s.z - a[2]); l = math.hypot(*d); s.taut = l >= s.free - .6
        if l > s.free:
            u = [q / l for q in d]; s.x, s.Y, s.z = a[0] + u[0] * s.free, a[1] / Q + u[1] * s.free, max(0, a[2] + u[2] * s.free); r = (s.vx - va[0]) * u[0] + (s.vy - va[1] / Q) * u[1] + (s.vz - va[2]) * u[2]
            if r > 0:
                s.vx -= r * u[0]; s.vy -= r * u[1]; s.vz -= r * u[2]
                if r > 1.8 and s.snap: g = s.snap; s.snap = None; g(r)
        go = abs(s.x - x0); s.Y += max(-.4 * go, min(.4 * go, s.veer / Q - s.Y)) if s.veer and s.z <= 0 else 0      # the ground leads what is dragged
        s.solid(); s.roll += (s.x - x0) * 6.5; go = math.hypot(s.x - x0, s.Y - Y0)
        if s.z < 2 and go > .28 and s.kind != 'cuff': s.w.plough(s, go)
        if s.hits and s.speed() > .7:
            for f in list(c.foes):
                if f.hidden or f in s.done or abs(f.x - s.x) > s.r + f.w * .55 or abs(f.y - s.y) > 9 or s.z > f.high + 6: continue
                s.done.add(f); s.hits(f, s.vx, s.vy)
    def frame(s):
        s.trail.append((s.x, s.y, s.z + s.r * .8, s.sm)); del s.trail[:-7]; v = math.hypot(s.vx, s.vy)
        if v < .5 and s.z <= 0 and not s.drive: s.sm = False; s.heat = max(0, s.heat - .012)
        to = max(-26, min(26, s.vx * 5 + (s.vz * 3 * sgn(s.vx) if s.z > 1 else 0))) if s.kind == 'wall' else (s.x * 7 % 360 if s.z > 1 else 28 * sgn(s.anchor()[0] - s.x)) if s.kind == 'lock' else 0
        s.ang += max(-24, min(24, (to - s.ang + 180) % 360 - 180)) if s.kind == 'lock' else (to - s.ang) * .35
        if s.heat >= 1 and s.c.t % max(1, 5 - int(s.heat)) == 0 and v > .3: s.c.rise_('ember' if s.w.level < 3 else 'soul', s.x, s.y + 1, s.z + s.r, 1, s.r * .7, .6, 13, streak=0, shape='flake')
    def cell(s):
        h = int(s.heat + .3)
        if s.kind == 'lock': return lock(round(s.ang / 15) * 15, s.c.t % 46 in range(30, 37) and not h, h)
        if s.kind == 'ball': return ball(s.roll + 14 * math.sin(s.c.t * .07), h, to=sgn(s.anchor()[0] - s.x))
        if s.kind == 'cuff': return cuff(s.on is not None)
        t = s.c.t; k = t % 88; who = (k - 30) * .5 - 7 if 30 < k < 60 and not h else 99; return wall(round(s.ang / 5) * 5, h if h else 1 if math.sin(t * .1) > -.4 else 0, round(who) if who < 90 else 99)
    def draw(s, sc):
        if s.hidden: return
        rr = {'lock': 6, 'ball': 9, 'wall': 15, 'cuff': 4}[s.kind]; q = rr * (1 - min(.45, s.z / 70)); sc.flat(Cell({(x, y): 'g' for x in range(-17, 18) for y in range(-4, 6) if (x / q) ** 2 + ((y - 1) / (q * .3 + 1)) ** 2 <= 1}), s.x, s.y); half = {'lock': 5, 'ball': 8, 'wall': 9, 'cuff': 2}[s.kind]
        if s.kind == 'wall': s.shine(sc)
        me = s.w.me; y = min(s.y, me.y - 1) if s.kind == 'wall' and s.z > 0 and s.behind and abs(s.x - me.x) < 34 else s.y      # over him it goes behind his head
        if s.sm: s.smear(sc, y - s.y)
        sc.put(Cell(s.cell(), True), s.x, y, lift=s.z + half - 1 + y - s.y, shadow=False, z=-.3 if s.kind != 'cuff' else 1)
    def shine(s, sc):                                # the light falls out through the bars on the grass, the bars' shadows in it
        t = s.c.t; h = s.heat; L = 11 + 2.5 * h + math.sin(t * .1); k = t % 88; who = (k - 30) * .5 - 7 if 30 < k < 60 and h < .7 else 99; px = {}
        for j in range(round(L)):
            for x in range(-9, 10):
                u = x / (1 + j * .07)
                if abs(u) > 5.5 or min(abs(u + 4), abs(u + 1), abs(u - 2)) < .5 or abs(u - who) < 2.4: continue
                if j < L * .55 or kept(x + round(s.x), j + round(s.y), 1.3 - j / L): px[x, j + 1] = 'W' if j < 4 + h * 2 else 'y'
        sc.flat(Cell(px, True), s.x, s.y)
    def smear(s, sc, up=0):                                # lanes of its own way, each torn off at a length of its own; the tail has no edge
        T = [q for q in s.trail if q[3]][-6:]
        if len(T) < 3 or math.dist(T[-3][:2], T[-1][:2]) < 5 and abs(T[-3][2] - T[-1][2]) < 5: return
        L = s.w.level; way = curve([(q[0] - s.x, q[1] - s.y - q[2]) for q in T]); N = len(way); px = {}; young = {}; H = {'cuff': 2.4}.get(s.kind) or {1: 3.6, 2: 6.5, 3: 9.5}[L]; hot = s.heat >= 1.7; n = 0; small = L == 1 or s.kind == 'cuff'; lanes = 3 if small else 6; seed = 3
        for i, (x, y) in enumerate(way):
            k = (i + 1) / N; a, b = way[max(0, i - 1)], way[min(N - 1, i + 1)]; m = math.dist(a, b) or 1; ux, uy = -(b[1] - a[1]) / m, (b[0] - a[0]) / m; n += m / 2; h = H * (.62 + .38 * k if L < 3 else k ** .8); q = -h
            while q <= h:
                f = q / h; X, Y = round(x + ux * q), round(y + uy * q); q += .5
                if Y > 3: continue
                if L == 3 and not small: v = 'W' if abs(f) < .22 or .52 < abs(f) < .64 else 'y' if abs(f) < .4 or .64 < abs(f) < .8 else None; ok = v and soft(i * .3, f * 4 + 9, 6) < k * 1.35      # the light through the bars drawn out into stripes
                else:
                    j = min(lanes - 1, int((f + 1) / 2 * lanes)); far = ((.2, .62, .4) if small else (.52, .2, .6, .08, .66, .36))[j]; ok = k > far + .5 * (soft(n * .35 + seed * 7, j * 9, 4) - .4) and (k > .8 or soft(n * .5 + seed, f * 5 + 20, 6) < k * 1.05) and (k > .84 or abs((f + 1) / 2 * lanes - round((f + 1) / 2 * lanes)) > .2 or soft(n * .3, round((f + 1) / 2 * lanes) * 5, 9) < k * 1.2 - .5)
                    if small: v = ('W' if k > .74 else 's' if k > .5 else 'o') if j == 0 else 'o' if k > .55 else 'u'
                    else: v = (('o', 's', 'W', 'o', 'r', 'w') if hot else ('b', 'y', 'n', 'b', 'k', 'n'))[j]; v = v if k > .45 or j > 3 else {'W': 'o', 's': 'o', 'o': 'r', 'y': 'b', 'b': 'n'}.get(v, v)
                if ok: px[X, Y] = v; young.setdefault((X, Y), v) if k > .74 else None
        sc.put(Cell({**(ink(young) if L < 3 or small else {}), **px}, True), s.x, s.y + up, lift=up, shadow=False, z=-.6)
class Late:                                           # after he and the foes have moved
    def __init__(s, w): s.w = w
    def tick(s): s.w.late()
    def draw(s, sc): pass
class Irons(Act):
    def __init__(s, c, me, back=30, lane=2):
        super().__init__(c, {}, 0, 0, 'right'); L = s.level = me.level; s.me = me; me.drop_chains(); s.turns = 0; s.ploughs = []; s.gouges = {}; s.dice = random.Random(7); s.lane = lane; c.irons = s; s.total = LEN[L]; s.shield = 0; s.tb = 0; s.held = []
        s.wrist = lambda: me.anchor('wrist'); s.load = Load(s, {1: 'lock', 2: 'ball', 3: 'wall'}[L], me.x - back * me.f, me.y + 1, s.wrist, FREE[L]); s.loads = [s.load]
        if L < 3: s.ropes = [Rope(c, L, s.wrist, s.load.top, s.total)]
        else:
            s.ropes = []
            for j, q in enumerate(('wrist', 'ankle')): s.ropes.append(Rope(c, L, (lambda q=q: me.anchor(q)), s.ring(j), s.total))
        me.over.append(s.bands); me.under.append(s.bands_back); s.load.hits = s.struck_; c.acts.append(s); c.shots.append(Late(s)); s.x0 = me.x; me.x -= 50; s.load.x -= 40
        d = {1: 7, 2: 5, 3: 7}[L]
        for i in range(60): me.x = min(s.x0 + d, me.x + 2.35) if i < 36 else max(s.x0, me.x - 1); s.step(); s.step()       # he has walked here: the chain lies as it was dragged
        s.ploughs.clear()
    def ring(s, j): 
        def at():
            l = s.load; a = math.radians(l.ang); x = max(-13, min(14, (s.me.x - l.x) * .5)); y = 0; return l.x + x * math.cos(a), l.y + .5 + 2 * j, max(0, l.z + 5 - 2 * j - x * math.sin(a))
        return at
    def step(s):
        s.load.free = max(5, FREE[s.level] - s.turns * TURN[s.level])
        for l in s.loads: l.tick()
        for r in s.ropes:
            r.cut(int((s.total - (s.turns * TURN[s.level] if r.start == s.wrist or s.level == 3 else 0)) / LINK_[s.level] + .5)); r.tick(s.me)
        for n in range(40):                           # each chain has its say till none is too long
            s.load.solid(); G = [(r, g) for r in s.ropes if (g := r.fit())]
            if not G: break
            for r, g in G:
                first = getattr(r.start, 'foe', None)
                if first: pull(first, [-v / 2 for v in g], r); g = [v / 2 for v in g]
                pull(r.cuff or s.load, g, r)
        for _, f in s.held:                           # and what is jerked back stops before him
            d = f.x - s.me.x; m = 19 if f.big else 14
            if abs(d) < m and abs(f.y - s.me.y) < 8 and f.lift < 12: f.x = s.me.x + sgn(d) * m; f.vx = 0
        [l.tick() for l in s.loads if l.on]; [r.fit() for r in s.ropes]
        l = s.load
        for f in s.c.foes:                            # nor does a foe stand in it
            if f.hidden or f.grip or l.on is f or l.z > 8 or f.lift > 6 or any(f is h for _, h in s.held): continue
            dx, dy = f.x - l.x, f.y - l.y; a = l.r * .7 + 5.5
            if abs(dx) < a and abs(dy) < 5.5: f.x += sgn(dx) * min(1.5, a - abs(dx)); f.y += sgn(dy) * .5
    def tick(s): s.shield -= 1
    def late(s): s.step(); s.step(); [l.frame() for l in s.loads]; [r.fit() for r in s.ropes]      # the wall has tilted, its staples with it
    def draw(s, sc):
        t = s.c.t; px = {}; lip = {}; bits = {}; s.ploughs = [q for q in s.ploughs if t - q[2] < 42]
        for x, y, t0, heat, nx, ny, h, seed in s.ploughs:      # the furrow: a gouge's floor, turned earth on its lower lip, clods; the grass closes it from its thin places
            k = t - t0; X0, Y0 = round(x), round(y)
            if h < 0:
                if k < 26 + seed % 9: bits.update({(X0 + u, Y0 + v): c for u, v, c in ((0, 0, 'u'), (1, 0, 'u' if seed % 2 else 'w'), (0, 1, 'w'), (1, 1, 'w'), (-1, 1, 'g'), (2, 1, 'g'))[:6 if seed % 3 and k < 20 else 3]})
                continue
            if .75 * soft(X0 * 1.6, Y0 * 1.6, 5) + .25 * noise2(X0, Y0, 5) < (k - 13) / 29: continue
            for j in range(-round(h / 2), round(h / 2) + 1): q = round(x + nx * j), round(y + ny * j); px[q] = ('W' if k < 7 else 'y') if s.level == 3 and heat > 1.6 and j == 0 and k < 13 and noise2(*q, 2) > .45 else ('s' if k < 4 else 'o' if k < 8 else 'r') if heat > 1.6 and j == 0 and k < 12 and s.level < 3 else 'g' if s.level == 1 and h < 1.4 else 'w'
            if noise2(X0, seed, 3) > .3: lip[round(x), round(y + ny * h / 2 + .5) + 1] = 'u'
        sc.flat(Cell({**lip, **px, **bits}, True), 0, 0)
        for r in s.ropes: r.draw(sc)
        for l in s.loads: l.draw(sc)
    def gouge(s, key, x, y, w, heat=0, lanes=(0,)):   # one more step of what tears the ground open: short gouges, one after the other or side by side, never two of one height
        t = s.c.t; r = s.dice; g = s.gouges.get(key)
        if not g or t - g['t'] > 2 or math.dist((x, y), g['at']) > 16: s.gouges[key] = dict(at=(x, y), t=t, lanes=[dict(act=[], due=0, o=0) for _ in lanes], clod=3); return
        g['t'] = t; a, b = g['at']; d = math.dist((x, y), (a, b))
        if d < 1: return
        g['at'] = x, y; nx, ny = -(y - b) / d, abs(x - a) / d; nx *= sgn(x - a)
        for i in range(1, round(d) + 1):
            X, Y = lerp(a, x, i / round(d)), lerp(b, y, i / round(d)); g['clod'] -= 1
            for base, q in zip(lanes, g['lanes']):
                if q['due'] <= 0: n = r.randint(7, 15); q['o'] = r.choice([v for v in (-1, 0, 1, 2) if abs(v - q['o']) > 1] or [0, 1]); q['act'].append([0, n, q['o'], w * r.choice((.6, .85, 1.15)), r.uniform(-.2, .2)]); q['due'] = round(n * r.uniform(.6, 1.15))
                q['due'] -= 1
                for v in q['act']: o = base + v[2] + v[0] * v[4]; s.ploughs.append((X + nx * o, Y + ny * o, t, heat, nx, ny, v[3] * math.sin((v[0] + .7) / (v[1] + 1.4) * math.pi), r.randrange(99))); v[0] += 1
                q['act'] = [v for v in q['act'] if v[0] <= v[1]]
            if g['clod'] <= 0: g['clod'] = r.randint(13, 30); o = r.choice((min(lanes) - 4, max(lanes) + 5)) + r.uniform(-1, 1); s.ploughs.append((X + nx * o, Y + ny * o, t, 0, 0, 0, -1, r.randrange(99)))
    def plough(s, l, go):
        s.gouge(l, l.x, l.y + 1, {1: 2.7, 2: 3.4, 3: 3.4}[s.level], l.heat, (0,) if s.level < 3 else (-2, 3))
        if go > 1.1 and random.random() < .5:
            w = 180 if l.vx > 0 else 0; s.c.burst('dirt', l.x, l.y + 1, 1, 1, 1.3, w, 70, lift=1.5, shape='chip', rest=9, glow=False); s.c.burst('turf', l.x, l.y + 1, 1, 1, 1.4, w, 90, lift=1.3, shape='leaf', rest=9, glow=False)
        if go > .9 and s.level == 2 and random.random() < .4 or l.heat > 1.6 and random.random() < .35: s.c.burst('spark' if s.level < 3 else 'soul', l.x, l.y + 1, 1, 1, 2, 180 if l.vx > 0 else 0, 40, lift=.9, life=9, streak=4)
    # what lies round him, by turns: chest, belly, slant, shoulder, the near arm
    def bands(s, me): return s.wound(me, 0)
    def bands_back(s, me): return {}
    def wound(s, me, back):
        if s.turns < .5: return {}
        p = me.live(); side = me.side_; px = {}; T = {1: 'sou', 2: 'Wyb', 3: 'WWy'}[s.level]; w = 2; k = p.lean if side == 'right' else 0; sk = round(p.sink); x0, x1 = (-6, 4) if side == 'right' else (-7, 6); tight = s.tb > 0
        for j in range(min(5, round(s.turns))):
            y0, sl = ((-7, 1), (-4, -1), (-10, 1), (-1, 1), (-12, -1))[j]
            for x in range(x0, x1 + 1):
                f = (x - x0) / (x1 - x0); y = y0 + sl * (f - .5) * 2 + 1.1 * math.sin(f * math.pi) + sk; X = round(x - (y + 4 - sk) * k); m = (x + j * 2) % (4 if s.level == 1 else 5)
                for v in range(w): c = 'k' if m == 3 and v == w // 2 or s.level > 1 and m == 4 else T[0] if v == 0 and m < 3 else T[1] if v < w - 1 else T[2]; px[X, round(y) + v] = ('W' if c != 'k' else 's') if tight else c
        if s.turns > 2.5 and p.near and side == 'right':
            h = me.hand(); sh = zombie.shoulder(p, side, 0)
            for i in (2, 5): u = i / 9; a = lerp(h[0], sh[0], u), lerp(h[1], sh[1], u); [px.__setitem__((round(a[0]) + e, round(a[1]) + v), T[min(2, v + 1)] if e < 2 else 'k') for e in (-1, 0, 1, 2) for v in (-1, 0, 1)]
        return {**{q: v for q, v in ink(px).items() if q not in px and v == 'k'}, **px}
    # what a blow of it looks like: rust splinters, a dark star that breaks the air, slabs and light
    def blow(s, x, y, up, way=1, size=1.0):
        c = s.c; L = s.level; seed = random.randrange(99); R = {1: (6, 9, 7, 4), 2: (8, 13, 11, 8, 5), 3: (9, 15, 14, 11, 8, 5)}[L]; hot = s.load.heat > 1.6
        A = {1: ((0, 1, 2), (55, .6, 1.6), (-48, .7, 1.6), (150, .45, 1.4), (205, .5, 1.4)), 2: ((-8, 1, 4), (40, .7, 3), (-52, .75, 3), (100, .45, 2.4), (-118, .5, 2.4), (185, .4, 2.6)), 3: ((0, 1, 3), (30, .8, 2), (-30, .85, 2), (62, .65, 3), (-66, .7, 3), (180, .4, 3))}[L]
        def d(k, sc):
            px = {}; r = R[k] * size
            for a, l, w in A:
                a = math.radians(a + seed % 14 - 7); a = a if way > 0 else math.pi - a; r0 = max(0, k - 1.5) * r * .16
                for i in range(round(r0 * 2), round(r * l * 2)):
                    i /= 2; f = i / (r * l + .1); h = w / 2 * size ** .5 * (1 - f if L < 3 else (.35 + .65 * f) if f < .8 else .4) * (1 if k < 3 else .7); q = -h
                    while q <= h: px[round(math.cos(a) * i - math.sin(a) * q), round((math.sin(a) * i + math.cos(a) * q) * .85)] = ('W' if k < 1 or f < .4 else 's' if k < 2 else 'o') if L == 1 or L == 2 and hot else ('W' if abs(q) < h * .4 and k < 3 else 'y' if k < 2 else 'b') if L == 2 else ('W' if k < 3 else 'y'); q += .5
            sc.put(Cell(ink(px) if k < len(R) - 1 or L < 3 else px, True), x, y - 4, lift=up, shadow=False, z=-1)
        fx(c, len(R), d); w = 0 if way > 0 else 180
        if L == 1: c.burst('ssou', x, y + 1, up, round(6 * size), 2, w, 100, lift=1.2, life=12, streak=3); c.burst('ouw', x, y + 1, up, round(4 * size), 1.4, w, 140, lift=1.6, life=20, shape='flake', rest=8)
        elif L == 2: c.burst('spark', x, y + 1, up, round(8 * size), 2.8, w, 90, lift=1.2, life=12); c.burst('bnn', x, y + 1, up, round(3 * size), 1.6, w, 130, lift=1.8, shape='shard', rest=10, life=20)
        else: c.burst('WWyy', x, y + 1, up, round(5 * size), 2.6, w, 110, lift=1, life=13, streak=5); c.burst('stone', x, y + 1, up, round(4 * size), 1.7, w, 150, lift=2, shape='chip', rest=12, life=22); c.puff(x + 4 * way, y, up, 5 * size, 'WWyy', 14, vx=way * .7, z=-1)
        c.jolt = max(c.jolt, round(1 + L * size * .7))
    def scar(s, x, y, r, life=46):                    # the hole it leaves, from above: a dark floor, the wall on its north side, a torn rim, cracks
        seed = random.randrange(99); L = s.level; hot = s.load.heat > 1.6; rays = [(j * 2.399 + seed, r * (1.15 + .5 * noise2(j, seed))) for j in range(3 + L)]; ins = lambda X, Y, R: math.hypot(X, Y / .5) < R * (.8 + .42 * soft(X * .8 + seed, Y * 1.4, seed))
        def d(k, sc):
            q = max(0, k / life * 1.5 - .5); R = r * min(1, .7 + k * .15); px = {}; W = round(R * 1.25) + 2
            for X in range(-W, W + 1):
                for Y in range(-W // 2 - 1, W // 2 + 2):
                    if soft(X + seed, Y, 8) < q * 1.2 - .1: continue
                    if ins(X, Y, R): px[X, Y] = 'w' if not ins(X, Y - 2, R) else ('s' if k < 5 else 'o' if k < 12 else 'k') if hot and L < 3 and soft(X, Y, seed) > .6 and k < 18 else ('W' if k < 8 else 'y') if L == 3 and k < 14 and soft(X, Y, seed) > .66 else 'n' if soft(X, Y, 5) > .62 else 'k'
                    elif ins(X, Y, R * 1.22): px[X, Y] = 'u' if soft(X, Y, seed + 2) > .45 else 'g'
            for a, l in rays:
                for i in range(round(r * .8), round(l * (1 - q))): X, Y = round(math.cos(a + math.sin(i) * .08) * i), round(math.sin(a + math.sin(i) * .08) * i * .5); px.setdefault((X, Y), 'w')
            sc.flat(Cell(px, True), x, y)
        fx(s.c, life, d); s.c.thud(x, y, .45 + .2 * L)
    def struck_(s, f, vx, vy, hard=None):             # the iron meets a foe: it gives him speed and loses some
        l = s.load; v = math.hypot(vx, vy); way = sgn(vx) if abs(vx) > .3 and (l.path or f.big) else sgn(f.x - s.me.x); s.blow((l.x + f.x) / 2, f.y, 8 + min(8, l.z), way, .8 + .25 * int(l.heat + .3) if f.big or s.level < 3 else .8 + .12 * l.heat); f.hp -= 1 + int(l.heat + .3) if hard is None else hard
        if f.hp <= 0: kill(s.c, f, way)
        else: f.hit(way * max(2.2, min(5.5, v * 1.7)) * (2 if f.big else 1), vy * Q * .5, up=1.2 + .5 * s.level + min(1.4, v * .3), stun=22, scrap=False)
        k = .5 if f.big else .86; l.vx *= k; l.vy *= k
        if l.path: l.path['hold'] = 4 if f.big else 2
        if f.big: f.lean = .22 * way; s.c.go(unlean(f))
def unlean(f):
    for _ in range(9): f.lean *= .82; yield
    f.lean = 0
def kill(c, f, way=1, up=0):
    if f.hidden: return
    if getattr(f, 'grips', None): loosen(c.irons, f)
    f.hp = 0; big = f.big; c.burst('ember', f.x, f.y, f.high + f.lift, 7, 2, 0 if way > 0 else 180, 200, lift=1.2, life=14); c.puff(f.x, f.y - 1, f.high + f.lift, 8 if big else 6, 'yybn', 18, z=-1); shatter(c, f, 9 if big else 5, 1.9, None, 1.7, 9, 3 + int(f.x) % 5, way * 1.5)
def claw(c, f, me, wait_=0, then=None):              # a foe's own blow: draws back, comes, and it lands on him if he is still there
    yield from wait(wait_)
    if f.hidden or f.stunned > 0: return
    d = 1 if me.x > f.x else -1; f.dir = 'right' if d > 0 else 'left'; f.held_ = True
    for i in range(7): f.lean = -.2 * d * (i + 1) / 7; yield
    f.lean = .4 * d; f.vx = 2.6 * d
    for i in range(7):
        f.vx = 2.6 * d
        if abs(f.x - me.x) < (20 if f.big else 16) and abs(f.y - me.y) < 12: me.struck(d); c.irons.took(f, d); f.vx = -1.3 * d; then(f) if then else None; break
        yield
    for i in range(6): f.lean *= .7; yield
    f.lean = 0; f.held_ = False
def took(s, f, d):
    s.c.jolt = max(s.c.jolt, 2)
    if s.turns >= 1: s.tb = 1; s.c.burst('spark', s.me.x - 5 * d, s.me.y + 1, 9, 6, 2.4, 180 if d > 0 else 0, 90, lift=1, life=10); f.vx = -2.5 * d; s.c.go(s.calm_())
    if s.ontook: s.ontook()
def calm_(s): yield; yield; yield; s.tb = 0
Irons.took, Irons.calm_, Irons.ontook = took, calm_, None
# his body at the irons
W0 = P(sink=2, lean=.22, tilt=6, near=(-10, -6), far=(-6, -8), feet=((-5, 0), (5, 0)))               # the slack taken up, the chain over his hip
W1 = P(sink=3, lean=.55, head=(1, 1), tilt=15, near=(8, -5), far=(5, -6), feet=((-7, 0), (6, 0)), sword=(0, 0, 6))    # he has let himself fall ahead
B0 = P(sink=1, lean=.2, tilt=8, near=(10, -6), far=(9, -8), feet=((-3, 0), (6, 0)))                   # both hands on it, it lies ahead
B1 = P(sink=3, lean=-.42, head=(-1, 1), tilt=-6, near=(-7, -7), far=(-3, -8), feet=((-1, 0), (7, 0)), sword=(0, 0, -6))
O0 = P(sink=3, lean=-.1, tilt=-4, near=(-9, -3), far=(-6, -5), feet=((-4, 0), (4, 0)))
O1 = P(sink=0, lean=-.32, head=(-1, 0), tilt=-9, near=(-4, -19), far=(0, -19), feet=((-4, 0), (4, 0)), sword=(0, 0, -5))
O2 = P(sink=4, lean=.75, head=(2, 2), tilt=22, near=(9, 0), far=(7, -2), feet=((-8, 0), (6, 0)), sword=(-1, 0, 12))
O3 = P(sink=4, lean=.35, head=(1, 2), tilt=18, near=(9, -2), far=(7, -4), feet=((-5, 0), (6, 0)), sword=(-1, 0, 8))                # the wall is wide: he falls to his knees behind it
DIG = P(sink=4, lean=-.5, head=(0, 1), tilt=8, near=(9, -8), far=(9, -6), feet=((4, 0), (8, 0)), sword=(0, 0, -8))
FLAT = P(sink=2, lean=.3, near=(9, -13), far=(7, -14), fall=78, feet=((-4, 0), (2, 0)))
def until(fn, n=40):
    for _ in range(n):
        if fn(): return
        yield
def jerk(s, ahead_=1, reach_=38, y=None, n=8, hop=None, heat=1, fast=0, bow=None):
    """light: one jerk and the iron comes past him, ahead_ 1 to where he looks, -1 back again"""
    me, l = s.me, s.load; keys.tap('light'); a, b = (W0, W1) if ahead_ > 0 else (B0, B1); yield from me.play(Key(a, 8 - fast, 2 * ahead_, 'both')); l.heat = min(3, l.heat + heat); X = me.x + me.f * ahead_ * (reach_ + 3); Y = y if y is not None else me.y + s.lane
    if s.level == 3: s.c.burst('stone', l.x, l.y + 1, 2, 4, 1.4, None, 360, lift=1.2, shape='chip', rest=8)
    l.throw(X, Y, n + 1, hop, bow); s.c.thud(l.x, l.y, .35); yield from me.play(Key(b, 3, 3 * ahead_, 'line')); yield from me.play(Key(b, max(2, n - 5))); yield from me.play(Key(P(sink=1, lean=.12 * ahead_, near=(6 * ahead_, -4), feet=((-2, 0), (4, 0))), 5, how='both')); yield from me.settle(6 - fast // 2)
def runup(s, dx, steps=3, words=None):
    """light held: he goes and lets it run up; let go: he stops and it does not"""
    me, l = s.me, s.load; keys.press('light', steps); f = sgn(dx); keys.stick(f); n0 = me.x; done = [0]; t0 = keys.NOW[0]()
    def heat():
        while keys.LOG and not any(e[1:] == ('let', 'light') and e[0] >= t0 for e in keys.LOG[-6:]):
            k = int(abs(me.x - n0) / abs(dx) * (steps + .35))
            if k > done[0]: done[0] = k; keys.stage(k); l.heat = max(l.heat, k); s.c.dust(l.x, l.y, 6, -f)
            yield
    s.c.go(heat()); yield from me.go(dx, run=True, hold=dict(near=(-9, -7), far=(-6, -8))); keys.let('light'); keys.stick(); keys.say(words) if words else None
def stopped(s, reach_=40, n=11, dragme=0):
    me, l = s.me, s.load; l.throw(me.x + me.f * (reach_ + 6), me.y + s.lane, n); s.c.dust(me.x + 4 * me.f, me.y, 6, me.f)
    yield from me.play(Key(DIG, 5, 5, 'out'), Key(DIG, n - 5))
    if dragme: yield from dragged(s, dragme)
    else: yield from me.play(Key(P(sink=2, lean=.25, near=(9, -5), far=(6, -6), feet=((-1, 0), (5, 0))), 4, 2), Key(P(sink=1, near=(5, -3)), 5, how='both')); yield from me.settle()
def dragged(s, dx, n=11):                             # the chain is out and the iron is not done: it takes him along, flat
    me, l = s.me, s.load; f = me.f; l.throw(l.x + f * (dx + 4), l.y, n); s.c.go(trail_(s, n + 3)); yield from me.play(Key(P(sink=3, lean=.8, near=(10, -9), far=(9, -11), feet=((-8, 0), (-3, -1))), 3, 5, 'into'), Key(FLAT, 4, dx * .5, 'line'), Key(FLAT, n - 4, dx * .5 - 3, 'out')); s.c.thud(me.x, me.y, .6)
    yield from me.play(Key(FLAT, 5), Key(P(sink=4, lean=.6, head=(2, 1), tilt=16, near=(8, 0), far=(6, -1), feet=((-7, 0), (2, 0))), 7, how='both'), Key(P(sink=2, lean=.2, near=(4, -2)), 6, how='both')); yield from me.settle()
def trail_(s, n):
    for i in range(n): s.gouge('him', s.me.x - 8 * s.me.f, s.me.y + 1, 2.6, 0, (-2, 2)); s.c.burst('turf', s.me.x, s.me.y, 1, 1, 1.2, 180, 120, lift=1, shape='leaf', rest=9, glow=False); yield
def heels(s, reach_=44, y=None, n=9):
    """heavy: he drags it off the ground, over his head and down at the chain's end; the hotter it was the bigger the hole"""
    me, l = s.me, s.load; keys.tap('heavy'); yield from me.play(Key(O0, 7, -1, 'both')); a = me.x + me.f * reach_; Y = y if y is not None else me.y - 1; size = 1 + .35 * int(l.heat + .3)
    def down():
        s.scar(l.x, l.y + 2, (6 + 3 * s.level) * size ** .7); s.blow(l.x, l.y, 5, me.f, size); s.c.stop = max(s.c.stop, 2)
        for f in near(s.c, l.x, l.y, l.r + 9 * size, 13): 
            if f not in l.done: l.done.add(f); f.hp -= 2 * int(l.heat + 1.3); way = sgn(f.x - l.x); kill(s.c, f, way) if f.hp <= 0 else f.hit(2.5 * way, up=2.6, stun=26, scrap=False)
        l.heat = 0; l.vx *= .3
    l.throw(a + (8 * me.f if (l.x - me.x) * me.f < 0 and abs(l.x - me.x) < 32 else 0), Y, n + 5, 1); l.land = down; keep = l.hits; l.hits = None; yield from me.play(Key(O1, 6, 1, 'out')); O = O2 if s.level < 3 else O3; yield from me.play(Key(O, 3, 6 if s.level < 3 else -3, 'line')); yield from until(lambda: l.land is None, 14); l.hits = keep; yield from me.play(Key(O, 6), Key(P(sink=2, lean=.3, head=(1, 0), near=(8, -2), far=(5, -3), feet=((-5, 0), (4, 0))), 7, how='both')); yield from me.settle(8)
def whirl(s, turns, steps, v0=1.6, v1=4.6, face=True, words=None, wind=0, quiet=False, rel=None):
    """heavy held: he turns with it. the chain holds it, he only gives it speed; the angle it has gone decides when a turn is full"""
    me, l = s.me, s.load; st = dict(a=None, sum=0.0); g0 = math.degrees(math.atan2(l.Y - me.y / Q, l.x - me.x)); need = turns * 360 if rel is None else turns * 360 - 120 + (rel - g0 - turns * 360 + 120) % 360; l.path = None; v0, v1 = (v * (1, 1.12, 1.25)[s.level - 1] for v in (v0, v1))
    def drive(l):
        if st['sum'] >= need: l.vx *= .3; l.vy *= .3; l.vz *= .3; return
        a = s.wrist(); dx, dy = l.x - me.x, l.Y - me.y / Q; m = math.hypot(dx, dy) or 1; k = max(0, min(1, st['sum'] / need)); v = min(lerp(v0, v1, k ** .7), max(3, m * .34)); tx, ty = -dy / m, dx / m; l.vx += (tx * v - l.vx) * .3 + dx / m * .22; l.vy += (ty * v - l.vy) * .3 + dy / m * .22; l.vz += (((3 + 2 * k) if l.z < 40 else 0) - l.z) * .05 + G_ * .9 - l.vz * .2
        g = math.degrees(math.atan2(dy, dx))
        if st['a'] is not None: st['w'] = (g - st['a'] + 180) % 360 - 180; st['sum'] += st['w']
        st['a'] = g
    l.drive = drive; l.sm = True; d0 = me.dir; n = 0; got = 0; T0 = s.turns; keys.stage(0) if not quiet else None; l.done = set()
    while st['sum'] + .8 * st.get('w', 0) < need and n < 130:
        n += 1; g = st['a'] if st['a'] is not None else 180; q = math.radians(g); k = st['sum'] / need
        if n % 14 == 0 or int(st['sum'] // 180) != got: l.done = set()
        if int(st['sum'] // 180) != got: got = int(st['sum'] // 180); keys.stage(min(steps, round(k * steps + .3))) if not quiet else None; l.heat = min(3, l.heat + .5) if not wind else l.heat; s.c.dust(me.x, me.y, 6, 1)
        if wind: s.turns = max(0, T0 + wind * min(1, max(0, k)))
        if face: me.dir = ('right', 'down', 'left', 'up')[round(g / 90) % 4]
        c_, s_ = math.cos(q), math.sin(q); ln = (-.3 - .15 * k) if me.side_ == 'right' else 0; me.calm = False
        me.p = P(sink=2 + abs(math.sin(n * .5)), lean=ln, tilt=6, near=(9, -8 + 2 * s_) if me.side_ == 'right' else (-2 + 8 * c_, -5), far=(8, -6) if me.side_ == 'right' else (3 + 6 * c_, -6), feet=((-1 - 2 * math.sin(n * .5), 0), (6, 0)) if me.side_ == 'right' else ((-4, 0), (4, 0)), i=0); yield
    l.drive = None; me.dir = d0; s.turns = round(s.turns); l.vx *= .2; l.vy *= .2
Irons.jerk, Irons.runup, Irons.stopped, Irons.heels, Irons.whirl, Irons.dragged = jerk, runup, stopped, heels, whirl, dragged
def let_fly(s, reach_=44, dragme=0, n=8, words=None):
    me, l = s.me, s.load; keys.let('heavy'); keys.say(words) if words else None; l.throw(me.x + me.f * reach_, me.y + (4 if s.level == 2 else s.lane * .4), n, 1); l.done = set()
    def down(): s.scar(l.x, l.y + 2, 8 + 4 * s.level); s.blow(l.x, l.y, 5, me.f, 1.2 + .15 * s.level); s.c.flash = 1 if s.level == 3 and s.big_ else 0; s.c.stop = 2; [kill(s.c, f, sgn(f.x - me.x)) for f in near(s.c, l.x, l.y, l.r + 16, 14)]
    l.land = down; yield from me.play(Key(W1, 3, 3, 'line'), Key(W1, n - 2))
    if dragme: yield from dragged(s, dragme)
    else: yield from me.play(Key(W1, 4), Key(P(sink=2, lean=.2, near=(8, -4), far=(5, -5)), 6, how='both')); yield from me.settle()
Irons.let_fly, Irons.big_ = let_fly, False
def walk(s, x, speed=2.4, run=False):                 # what lies in his way he steps round: on its far side, ball and wall on the near one, or they would hide him
    me, l = s.me, s.load; keys.stick(sgn(x - me.x)); d = sgn(x - me.x); y = s.y0
    if 0 < (l.x - me.x) * d < abs(x - me.x) + 6 and not l.on: a = l.x - me.x; yield from me.go(a, l.y + (9 if s.level > 1 else -9) - me.y, speed=speed) if abs(a) > 5 else wait(1); yield from me.go(x - me.x, y - me.y, speed=speed) if abs(x - me.x) > 3 else wait(1)
    elif abs(x - me.x) > 2: yield from me.go(x - me.x, y - me.y, speed=speed, run=run)
    keys.stick()
def fin(s, words='and he goes on, and drags it', fast=4):
    """he brings it to his other side with one more jerk, then walks the last steps: it comes after him and lies as it lay at the start"""
    me, l = s.me, s.load; X = s.x0; near_ = min(X - 12, max(X - 23, l.x - 2)); s.c.go(away(s))
    if me.x > X + 5 or l.x > me.x - 8 and me.x > near_ + 3: yield from walk(s, near_)
    if l.x > me.x - 8:
        me.dir = 'right'; keys.say(words); yield from s.jerk(-1, max({1: 20, 2: 24, 3: 28}[s.level], me.x - s.i0[0] + 5), y=s.i0[1], fast=fast, heat=.3)
    else: keys.say(words)
    me.dir = 'right'; l.veer = s.i0[1]; comes = lambda: l.x + max(0, l.vx) * abs(l.vx) / .6 > s.i0[0] - {1: 1.2, 2: .6, 3: 2.4}[s.level]
    for _ in walk(s, X + 16, 2.3):                   # on till it lies where it lay at the start, a step too far if need be; then he sinks back
        yield
        if comes() and me.x > X - 5 or me.x > X + 13: break
    keys.stick()
    if abs(me.x - X) > 1: yield from me.play(Key(P(sink=1, lean=.05, near=(4, -2), feet=((-2, 0), (4, 0))), 5, X - me.x, 'both'))
    me.x, me.y = X, s.y0; me.dir = 'right'
    for i in range(5): me.p = me.rest; me.calm = True; l.heat *= .7; yield
    while any(not f.hidden and -13 < f.x < 189 for f in s.c.foes) and len(s.c.sc.frames) < 204: yield      # none is still in the picture when the clip begins again
    l.heat = 0; l.veer = None
def away(s):                                         # who is left has seen enough and goes
    for f in s.c.foes:
        if not f.hidden and not f.grip and not f.held_: f.way = (-24 if f.x < s.me.x else 200, f.y); f.speed = 2.3; f.stunned = min(f.stunned, 6)
    yield
Irons.walk, Irons.fin = walk, fin
def crab(c, x, y, hp=3, d='left', way=None, speed=.5, big=False):
    f = Foe(c, x, y, dir=d, hp=hp); f.way = way; f.speed = speed
    if big: f.big = True; f.high, f.w = 12, 13
    return f
def begin(level, x=None, y=62, back=30, seed=5): x = x or (72 if level == 3 else 64); c = Stage(seed=seed); me = Zombie(c, x, y, level); me.over.append(lambda m: lcuff(m) if level == 1 else {}); s = Irons(c, me, back); s.y0 = y; s.i0 = s.load.x, s.load.y; return c, me, s
def lcuff(m): p = m.live(); x, y = zombie.ring_at(1, m.side_, p); x, y = round(x), round(y); return ink({(x - 1, y): 's', (x, y): 'o', (x + 1, y): 'u', (x - 1, y + 1): 'o', (x, y + 1): 'u', (x + 1, y + 1): 'w'})

# b: the cuff
def leg(f):                                          # his leg, also when he is thrown over
    def at(): a = math.radians(f.turn); return f.x - f.high * math.sin(a), f.y + .5, max(0, 3 + f.lift + f.high * (1 - math.cos(a)))
    at.foe = f; return at
def cuffed(s, f, n=9, which=0):
    """light: the end of the chain goes out low and shuts round a leg. at level 3 it is the chain's own cuff, torn off the wall"""
    me = s.me; keys.tap('light'); yield from me.play(Key(P(sink=2, lean=-.2, tilt=-5, near=(-9, -8), far=(5, -5), feet=((-4, 0), (4, 0))), 8, -1, 'both')); q = s.load
    if s.level == 3:
        r = s.ropes[which]; e = r.end(); s.load.anchor = s.ropes[1].start; q = Load(s, 'cuff', e[0], e[1], r.start, s.total, 3); q.z = e[2]; s.loads.append(q); r.end = q.top; r.cuff = q; s.c.burst('stone', e[0], e[1] + 1, 5, 6, 1.8, 0, 200, lift=1.4, shape='chip', rest=9)
    keep = q.hits; q.hits = None; q.throw(f.x - 7, f.y + 1, n) if s.level < 3 else q.throw(f.x, f.y, n, 1); q.vz = max(q.vz, 1.3); yield from me.play(Key(P(sink=3, lean=.5, head=(1, 1), tilt=14, near=(10, -6), far=(-4, -6), feet=((-6, 0), (6, 0))), 3, 3, 'line'), Key(P(sink=3, lean=.5, head=(1, 1), tilt=14, near=(10, -6), far=(-4, -6), feet=((-6, 0), (6, 0))), n - 4))
    q.on = f; q.side = sgn(f.x - me.x); q.sm = False; q.hits = keep; f.grips = q; f.speed = .4; f.way = lambda: (me.x + 27 * q.side, f.y); s.held.append((s.ropes[which], f)); f.hit(.6 * q.side, stun=10, scrap=False); s.c.burst('spark' if s.level < 3 else 'soul', f.x, f.y + 2, 3, 7, 1.8, None, 360, lift=1, life=10); s.c.stop = 1
    yield from me.settle(5)
def runs(s, strong=1, then=None, back=False):         # a blow goes down every chain and strikes who hangs there
    for r, f in s.held:
        def lands(r=r, f=f):
            if f.hidden: return
            r.hot = min(3, r.hot + 1); w = sgn(f.x - s.me.x); s.load.heat = r.hot if s.level < 3 else 0; s.blow(f.x, f.y, 7, w, .8 + .3 * strong); f.hp -= strong
            if f.hp <= 0: loosen(s, f); kill(s.c, f, w)
            else: f.hit(5.4 * w * (1.6 if f.big else 1), up=1.1, stun=20, scrap=False); f.lean = .2 * w if f.big else 0; s.c.go(unlean(f))
            for g in near(s.c, f.x, f.y, 19):
                if g is not f and s.level > 1 and strong > 1 and all(g is not h for _, h in s.held): g.hp -= 1; s.blow(g.x, g.y, 8, sgn(g.x - f.x), .7); kill(s.c, g, sgn(g.x - f.x)) if g.hp <= 0 else g.hit(3 * sgn(g.x - f.x), up=1.6, scrap=False)
            then(f) if then else None
        r.pulse(lands, 1.6 if s.level < 3 else 2)
    if s.level == 3 and s.held:                       # the other chain is still on the wall: it feels it too
        def lurch(): l = s.load; w = sgn(s.me.x - l.x); l.vx += 2.6 * w; l.vz = 1.1; s.c.burst('stone', l.x, l.y + 1, 8, 7, 1.8, None, 360, lift=1.6, shape='chip', rest=12); s.c.dust(l.x, l.y, 8, -w); s.c.jolt = max(s.c.jolt, 3)
        s.ropes[1].pulse(lurch, 2)
def yank(s):
    me = s.me; keys.tap('light'); yield from me.play(Key(P(sink=2, lean=.15, tilt=8, near=(10, -9), far=(7, -7), feet=((-3, 0), (5, 0))), 7, how='both')); runs(s); yield from me.play(Key(P(sink=3, lean=-.3, tilt=6, near=(3, 0), far=(2, -2), feet=((-2, 0), (6, 0))), 2, -1, 'line'), Key(P(sink=3, lean=-.3, tilt=6, near=(3, 0), far=(2, -2), feet=((-2, 0), (6, 0))), 5)); yield from me.settle(7)
def loosen(s, f=None):
    for q in list(s.held):
        if f is None or q[1] is f: s.held.remove(q); q[0].hot = 0; q[1].grips.on = None; q[1].grips = None; q[1].speed = .5
    s.load.heat = 0
def back_on(s):                                       # level 3: the cuff goes home into its staple
    r = s.ropes[0]; q = r.cuff
    if q: q.on = None; q.hits = None; e = s.ring(0)(); q.throw(e[0], e[1], 7, 1); yield from wait(8); r.end = s.ring(0); r.cuff = None; s.loads = [s.load]; s.load.anchor = s.wrist; s.c.burst('spark', e[0], e[1] + 1, 6, 6, 1.5, None, 360, lift=1, life=9)
def haul(s, pulls, gap=15):
    """light held: hand over hand; it digs its heels in and comes"""
    me = s.me; keys.press('light', pulls); side = me.f
    for i in range(pulls):
        yield from me.play(Key(P(sink=2, lean=.3, tilt=8, near=(10, -8), far=(-2, -5), feet=((-3, 0), (6, 0))), 6, how='both')); keys.stage(i + 1); a = [(f, f.x) for _, f in s.held]; pose = P(sink=4, lean=-.42, tilt=8, near=(-6, -6), far=(9, -7), feet=((0, 0), (8, 0)))
        for k in range(10):
            t = EASE['out']((k + 1) / 10); me.p = me.p.mix(pose, .4)
            for f, x in a:
                to = me.x + sgn(x - me.x) * (gap + (9 if f.big else 0)); step = (x - to) / (pulls - i); f.x = x - step * t; f.held_ = True; f.lean = .22 * sgn(x - me.x) * (1 - t); s.gouge(f, f.x, f.y + 1, 2.2); s.c.burst('turf', f.x, f.y + 1, 1, 1, 1.2, 0, 90, lift=1, shape='leaf', rest=8, glow=False) if k % 3 == 0 else None
                for g in s.c.foes:                    # who stands in the way is bowled over
                    if g is not f and not g.hidden and abs(g.x - f.x) < 15 and abs(g.y - f.y) < 9 and s.level > 1 and g.stunned < 8: g.hp -= 2; s.blow(g.x, g.y, 8, -sgn(x - me.x), .8); kill(s.c, g, -sgn(x - me.x)) if g.hp <= 0 else g.hit(2, 3, up=2, stun=24, scrap=False)
            if s.level == 3 and s.load.x < me.x - 30: s.load.vx = 1.0; s.load.sm = True
            yield
    for _, f in s.held: f.held_ = False; f.lean = 0; f.stunned = 30
    keys.let('light')
def thrown(f, to, T): f.vu = .21 * T; f.lift = .2; f.vx = (to - f.x) / ((1 - .97 ** T) / .03); f.stunned = T + 12; f.spin = 180 / T * sgn(f.vx); f.vy = 0
def over(s, behind=26, T=17, onto=()):
    """heavy: all his weight goes back, and what hangs on the chain comes over him and down"""
    me = s.me; keys.tap('heavy'); yield from me.play(Key(P(sink=3, lean=.4, head=(1, 1), tilt=14, near=(10, -6), far=(8, -5), feet=((-3, 0), (6, 0))), 8, 1, 'both')); H = [(f, r.hot) for r, f in s.held]
    for j, (f, h) in enumerate(H):
        s.c.dust(f.x, f.y, 8, 1)
        if f.big: f.lean = -.5 * me.f; f.vx = -4 * me.f; f.stunned = 40; s.c.go(unlean(f))
        else: thrown(f, me.x - me.f * (behind + 20 * j), T + 2 * j); f.turn = 1
    yield from me.play(Key(P(sink=0, lean=-.35, near=(-1, -19), far=(3, -18), feet=((-1, 0), (6, 0)), head=(-1, 0), tilt=-8), 6, -2, 'out'), Key(P(sink=4, lean=-.55, head=(-1, 1), tilt=-10, near=(-9, -8), far=(-7, -10), feet=((2, 0), (8, 0)), sword=(0, 0, -10)), 5, -3, 'into')); s.c.thud(me.x - 5 * me.f, me.y, .6)
    def lie(): return P(sink=4, lean=-.55, head=(-1, 1), tilt=-10, near=(-9, -4), far=(-7, -6), feet=((2, 0), (8, 0)), sword=(0, 0, -10))
    me.p = lie()
    for f, h in H:
        yield from until(lambda: f.lift <= .1, 24); f.turn = f.spin = 0; f.vu = 0; s.load.heat = h if s.level < 3 else 0; s.scar(f.x, f.y + 2, 9 + 2.5 * h); s.blow(f.x, f.y, 5, -me.f, 1 + .15 * h); s.c.stop = 2
        for g in [*near(s.c, f.x, f.y, 14 + 3 * h), *onto]:
            if g is not f and not g.hidden and all(g is not q for q, _ in H): kill(s.c, g, sgn(g.x - f.x)) if not g.big else (g.hit(-3 * me.f, stun=24, scrap=False))
        f.hp -= 2 + 2 * h
        if f.hp <= 0: loosen(s, f); kill(s.c, f, -me.f)
    yield from me.play(Key(lie(), 4), Key(P(sink=3, lean=.2, near=(6, -1), far=(4, -2), feet=((-2, 0), (4, 0))), 8, how='both')); yield from me.settle()
def ends(s, r, to, n):                               # his end of the chain goes from one hand to another in n frames
    a = r.start; t0 = s.c.t
    def at(): k = min(1, (s.c.t - t0) / n); u, v = a(), to(); return tuple(lerp(p, q, k) + (4 * math.sin(k * math.pi) if j == 2 else 0) for j, (p, q) in enumerate(zip(u, v)))
    r.start = at; yield from wait(n); r.start = to
def pair(s, a, b, hits_=1):
    """heavy held: his own end shuts round a second one. now they hang on each other: strike one, the other flies to the chain's end and is jerked back; let go: his foot comes down on it and they are one heap"""
    me = s.me; l = s.load; r = s.ropes[0]; T = s.level == 3; w = me.f; down = P(sink=4, lean=.6, head=(1, 1), tilt=16, near=(11, 0), far=(8, -2), feet=((-5, 0), (5, 0))); s.c.go(ends(s, r, leg(b), 7)); yield from me.play(Key(down, 7, 2, 'both')); keep = s.wrist
    if not T: s.load.anchor = leg(b)
    b.stunned = 40; b.hit(.4 * w, stun=40, scrap=False); s.c.burst('spark' if not T else 'soul', b.x, b.y + 2, 3, 7, 1.8, None, 360, lift=1, life=10); keys.stage(2); yield from me.play(Key(down, 3)); yield from me.play(Key(P(sink=1, lean=-.15, near=(4, -3), feet=((-3, 0), (3, 0))), 5, -5, 'both'))
    for i in range(hits_):
        yield from me.play(Key(P(sink=1, lean=-.25, tilt=-8, near=(-8, -12), feet=((-3, 0), (3, 0))), 6, how='both'), Key(P(sink=3, lean=.6, tilt=15, near=(10, -5), feet=((-6, 0), (6, 0))), 2, max(2, abs(b.x - me.x) - 14), 'line')); s.blow(b.x - 4 * w, b.y, 8, w, .8); s.c.stop = 1
        if T: b.hit(6 * w, up=1.6, stun=40, scrap=False)
        else:
            b.hit(.8 * w, up=1, stun=40, scrap=False)
            def lands(): r.hot = min(3, r.hot + 1); s.blow(a.x, a.y, 8, w, 1); a.hit(5.5 * w, up=1.4, stun=40, scrap=False)
            r.pulse(lands, -2.4) if r.end is None else r.pulse(lands, 2.2)
        yield from me.play(Key(P(sink=2, lean=.3, near=(8, -5), feet=((-4, 0), (5, 0))), 9, -3, 'out'))
    keys.say('let go: the chain draws them together' if not T else 'let go: the wall comes down on it'); keys.let('heavy')
    if T:
        yield from me.play(Key(O0, 5, 0, 'both')); l.hits = None; l.done = set(); l.heat = 2; l.throw(b.x + 8 * w, b.y, 11, 1); yield from me.play(Key(O1, 6, 0, 'out'), Key(O2, 3, 3, 'into'), Key(O2, 3)); mx, my = b.x, b.y
    else:
        yield from me.play(Key(P(sink=0, lean=-.1, near=(6, -10), far=(4, -11), feet=((-3, 0), (6, -5))), 6, 1, 'both'), Key(P(sink=4, lean=.3, tilt=12, near=(6, -4), far=(4, -4), feet=((-3, 0), (7, 0))), 2, 2, 'line')); mx, my = (a.x + b.x) / 2, (a.y + b.y) / 2; s.c.thud(me.x + 7 * w, me.y, .7); x0 = a.x, a.y, b.x, b.y
        for i in range(7): t = EASE['into']((i + 1) / 7); a.x, a.y, b.x, b.y = lerp(x0[0], mx + 7 * sgn(x0[0] - mx), t), lerp(x0[1], my, t), lerp(x0[2], mx + 7 * sgn(x0[2] - mx), t), lerp(x0[3], my, t); a.turn, b.turn = 20 * t, -20 * t; yield
        a.turn = b.turn = 0; kill(s.c, a, 1)
    s.load.heat = 2 if s.level < 3 else 0; s.scar(mx, my + 2, 10 + 3 * s.level); s.blow(mx, my, 9, 1, 1.4); s.blow(mx, my, 9, -1, 1.1); s.c.stop = 3; loosen(s); s.load.on = None; at = (b.x, b.y + .5, 1); r.start = lambda: at; s.load.anchor = keep; kill(s.c, b, -1); hand = P(sink=4, lean=.5, tilt=14, near=(10, 0), far=(4, -4), feet=((-3, 0), (7, 0))); yield from me.play(Key(hand, 6, 1, 'both')); s.c.go(ends(s, r, keep, 7)); yield from me.play(Key(hand, 2), Key(P(sink=2, lean=.2, near=(4, -4)), 4, how='both')); yield from me.settle(3); s.load.hits = s.struck_
Irons.cuffed, Irons.runs, Irons.yank, Irons.loosen, Irons.back_on, Irons.haul, Irons.over_, Irons.pair = cuffed, runs, yank, loosen, back_on, haul, over, pair
# c: the turns
def wrap(s, v=(3.6, 5.6), turns=1, rel=180):
    keys.tap('light'); me = s.me; yield from me.play(Key(P(sink=3, lean=.25, near=(-9, -5), far=(-5, -6), feet=((-4, 0), (4, 0))), 5, how='both')); yield from s.whirl(turns, 0, *v, face=False, wind=1 if s.level < 3 else 2, quiet=True, rel=rel); s.tb = 1; s.c.go(s.calm_()); s.c.burst('spark' if s.level < 3 else 'soul', me.x, me.y + 1, 8, 5, 1.6, None, 360, lift=1, life=9); yield from me.settle(5)
def fist(s, reach_=20):
    """a light with the arm full of iron: one short fall of the whole body"""
    me = s.me; keys.tap('light'); yield from me.play(Key(P(sink=1, lean=-.3, tilt=-8, near=(-8, -12), far=(5, -6), feet=((-3, 0), (4, 0))), 8, -2, 'both')); s.load.sm = True; a = P(sink=3, lean=.65, head=(1, 1), tilt=16, near=(11, -6), far=(-5, -7), feet=((-7, 0), (6, 0))); yield from me.play(Key(a, 2, 8, 'line', smear=True))
    for f in ahead(s.c, reach_ + 6, 11): s.blow(f.x - 5 * me.f, f.y, 9, me.f, .7 + .15 * s.turns); f.hp -= 1 + s.turns; kill(s.c, f, me.f) if f.hp <= 0 else (f.hit(3 * me.f, up=2, stun=20, scrap=False))
    s.c.stop = 1; yield from me.play(Key(a, 5)); yield from me.settle(9)
def butt(s, dx, steps=2):
    """light held: the wrapped shoulder first, he only walks; what is in the way is carried along"""
    me = s.me; keys.press('light', steps); keys.stick(sgn(dx)); hold = dict(near=(2, -5), far=(-4, -5), lean=.5, tilt=15, sink=3); x1 = me.x + dx; got = set(); s.c.go(watch(s, x1, got, steps, dx)); yield from me.go(dx, speed=1.7, hold=hold); keys.let('light'); keys.stick()
    yield from me.play(Key(P(sink=3, lean=.75, head=(1, 1), tilt=16, near=(3, -5), far=(-5, -5), feet=((-7, 0), (6, 0))), 3, 7, 'line')); s.c.stop = 1
    for f in got: s.blow(f.x - 5 * me.f, f.y, 8, me.f, .9); f.hp -= 1 + s.turns; kill(s.c, f, me.f) if f.hp <= 0 else f.hit(4 * me.f, up=2.4, stun=24, scrap=False)
    yield from me.play(Key(P(sink=3, lean=.6, tilt=15, near=(3, -5), far=(-5, -5), feet=((-6, 0), (6, 0))), 5)); yield from me.settle(9)
def watch(s, x1, got, steps, dx):
    me = s.me; n = 0
    while abs(me.x - x1) > 3:
        for f in s.c.foes:
            if not f.hidden and f not in got and 0 < (f.x - me.x) * me.f < 15 and abs(f.y - me.y) < 11: got.add(f); s.blow(f.x - 5 * me.f, f.y, 8, me.f, .55); f.stunned = 40; n += 1; keys.stage(min(steps, n)); me.jolt = 1; me.jway = me.f
        for j, f in enumerate(got): f.x = me.x + me.f * (14 + 13 * j); f.stunned = 12; f.lean = .16 * me.f; s.gouge(f, f.x, f.y + 1, 2.2)
        yield
    for f in got: f.lean = 0
def unwind(s, words=None, v=(4.2, 7.0), quiet=False, rel=180):
    """heavy: all turns off at once: the iron goes round him as often as it lay round him, further out each time"""
    me = s.me; n = s.turns
    if not quiet: keys.tap('heavy')
    yield from me.play(Key(P(sink=4, lean=.3, tilt=14, near=(3, -3), far=(1, -4), feet=((-4, 0), (4, 0))), 7, how='both')); s.load.heat = min(3, n) if s.level < 3 else min(3, n * .8); s.tb = 1; s.c.go(s.calm_()); yield from s.whirl(n if s.level < 3 else max(1, n / 2), 0, *v, face=True, wind=-n, quiet=True, rel=rel); s.load.heat = 0
    l = s.load; s.scar(l.x, l.y + 2, 7 + 3 * s.level); l.vx *= .15; l.vy *= .1; yield from me.play(Key(P(sink=4, lean=-.2, tilt=14, near=(-8, -5), far=(-5, -5), feet=((-2, 0), (6, 0))), 6, -12, 'out')); yield from me.settle(9)
def squeeze(s, f, steps=2):
    """heavy held: the chain goes round it and him, and each stage draws it tighter; let go and it is let off, broken"""
    me = s.me; keys.press('heavy', steps); yield from me.play(Key(P(sink=3, lean=.35, tilt=12, near=(10, -7), far=(8, -7), feet=((-4, 0), (5, 0))), 7, 2, 'both')); f.held_ = True; f.grip = True; x, y = f.x, f.y; go = [0]
    def draw_in():
        while go[0] < 14 and not f.hidden: go[0] += 1; t = ease(go[0] / 14); f.x, f.y = lerp(x, me.x + me.f * 12, t), lerp(y, me.y + 1.5, t); yield
    s.c.go(draw_in()); keep = s.load.hits; s.load.hits = None; f.wound = 0; f.over.append(lambda q: chained(q, s)); yield from s.whirl(1, 0, 8, 10, face=False, wind=1, quiet=True, rel={1: 126, 2: 138, 3: 120}[s.level]); hug = P(sink=3, lean=.35, tilt=10, near=(10, -6), far=(8, -8), feet=((-4, 0), (5, 0)))
    for i in range(steps):
        keys.stage(i + 1); f.wound = i + 1; yield from me.play(Key(P(sink=2, lean=.1, near=(10, -7), far=(8, -8), feet=((-4, 0), (5, 0))), 6, how='both'), Key(hug, 2, how='line')); f.sq = 1 - .11 * (i + 1); f.flash = 1; s.c.burst('spark', f.x, f.y + 1, 9, 6, 2, None, 360, lift=1, life=10); s.c.burst('steel', f.x, f.y + 1, 9, 2, 1.6, None, 360, lift=1.6, shape='shard', rest=9, life=16); me.tremble = 1; yield from wait(5); me.tremble = 0
    keys.let('heavy'); f.grip = None; f.hp = 0; s.blow(f.x, f.y, 9, me.f, 1.5); s.c.stop = 2; kill(s.c, f, me.f); s.scar(f.x + 3 * me.f, f.y + 2, 8 + 2 * s.level); s.load.hits = keep
def shed(s, n=26):                                    # he only walks on, and the turns run off him one by one
    t0 = s.turns
    for i in range(n): s.turns = t0 * (1 - (i + 1) / n); yield
    s.turns = 0
Irons.shed = shed
Irons.wrap, Irons.fist, Irons.butt, Irons.unwind, Irons.squeeze = wrap, fist, butt, unwind, squeeze
def chained(f, s):
    px = {}; T = LT[s.level]
    for j in range(1 + min(2, f.wound)):
        for x in range(-9, 9):
            y = round((-5, -9, -13)[j] * f.sq + 1.4 * math.sin((x + 9) / 18 * math.pi)); m = (x + 2 * j) % 5
            for v in range(2 + (s.level > 1)): px[x, y + v] = 'k' if m == 4 or m == 2 and v == 1 else T[min(2, v)]
    return {**{q: v for q, v in ink(px).items() if q not in px}, **px}

# a It Keeps Coming
def a_light(level):
    c, me, s = begin(level); say = keys.say; L = level
    f1 = crab(c, 104, 62, (4, 2, 2)[L - 1], way=((97, 62), (95, 62), (99, 62))[L - 1])
    if L == 2: crab(c, 126, 62, 2, way=(113, 63))
    else: crab(c, -8, 62, 2, 'right', way=(30, 63), speed=1)
    def go():
        say(('light: one jerk, the iron comes round him', 'light: through the first, into the second', 'light: one jerk, the wall comes round him')[L - 1]); yield from me.stand(10); yield from s.jerk(1, 40); yield from me.stand(3)
        if L == 1:
            say('light again: it comes back, and hotter'); yield from s.jerk(-1, 36); yield from me.stand(3); f1.way = (140, 62); f1.speed = 1; say('light held: he goes, it gathers speed'); yield from s.runup(28, 2, 'let go: he stops. it does not.'); yield from s.stopped(36)
        elif L == 2:
            [crab(c, -10 - 14 * i, 54 + 15 * i, 3, 'right', way=(24 - 6 * i, 55 + 14 * i), speed=1.4) for i in range(2)]; say('light held: it runs after him, hotter'); me.dir = 'left'; yield from s.runup(-30, 3, 'let go: he stops. it does not.'); yield from s.stopped(26); yield from me.stand(4)
        else:
            say('light again: it comes back, and hotter'); yield from s.jerk(-1, 36, fast=2); [crab(c, x, y, 3, d, way=w, speed=3.2) for x, y, d, w in ((14, 8, 'right', (50, 46)), (82, -8, 'left', (79, 39)), (160, 26, 'left', (108, 46)))]; yield from me.stand(6); say('a third: it swings wide, through them all'); yield from s.jerk(1, 38, n=10, bow=-23)
            [crab(c, -10, 56 + 14 * i, 3, 'right', way=(24 - 5 * i, 56 + 12 * i), speed=1.5) for i in range(2)]; say('light held: the wall runs after him'); me.dir = 'left'; yield from s.runup(-24, 3, 'let go: he stops. it does not.'); yield from s.stopped(18)
        yield from s.fin()
    return film(c, go())
def a_heavy(level):
    c, me, s = begin(level); say = keys.say; L = level; f1 = crab(c, 104, 62, 6, way=(98, 62)); s.y0 = 62
    if L == 3: crab(c, -12, 62, 4, 'right', way=(27, 62), speed=.8)
    def go():
        say('a jerk or two, and the iron is hot'); yield from me.stand(1); yield from s.jerk(1, 38, fast=3); f1.way = (102, 62); f1.speed = 1.2
        if L < 3: yield from s.jerk(-1, 34, fast=3)
        else: f1.way = (150, 50)
        s.load.heat = 1 + L * .7; say('heavy: over his head, down at the chain\'s end')
        if L == 3: me.dir = 'left'
        if L == 2: crab(c, 100, -10, 3, way=(98, 40), speed=1.1)
        yield from s.heels(37 if L < 3 else 35); say('heavy held: he turns with it, faster')
        if L == 1: crab(c, 176, 62, 3, way=(116, 62), speed=2)
        else: [crab(c, x, y, 1 if L == 3 else 3, d, way=w, speed=sp) for x, y, d, w, sp in (((-10, 60, 'right', (28, 58), .8),), ((-12, 66, 'right', (26, 64), .9), (100, 4, 'left', (100, 36), 1.2), (180, 88, 'left', (112, 80), 1.8)))[L - 2]]
        me.dir = 'right'; keys.press('heavy', L); yield from s.whirl((1.5, 1.5, 2.5)[L - 1], L, (6, 5, 5.8)[L - 1], (8.4, 7.6, 8.9)[L - 1], rel=(320, 140, 140)[L - 1]); s.big_ = True; me.dir = 'right' if L == 1 else 'left'
        yield from s.let_fly((40, 50, 36)[L - 1], 11 if L == 3 else 0, words=('let go: it flies', 'let go: it flies', 'let go: it flies, and takes him along')[L - 1]); yield from s.fin()
    return film(c, go())
def a_big(level):
    c, me, s = begin(level, 96); b = crab(c, 62, 14, 9, 'right', way=(74, 62), speed=1.5, big=True); say = keys.say; s.load.hits = None
    def go():
        say('it steps between him and his iron'); yield from me.stand(30); me.dir = 'left'; yield from me.stand(8); b.way = None; s.load.hits = s.struck_; say('light: the iron hits it from behind'); yield from s.jerk(-1, 38); yield from me.stand(3); say('its blow lands, he does not mind'); yield from claw(c, b, me); yield from me.stand(3); say('light: back again, from the front')
        yield from s.jerk(1, 36); say('heavy: now it is hot enough'); s.load.heat = 3; b.stunned = 40; yield from s.heels(max(24, min(40, me.x - b.x + 2))); yield from me.stand(2); say('and once round, out of his way'); me.dir = 'right'; yield from s.whirl(1, 0, 5, 7, face=False, quiet=True, rel=150); yield from me.settle(5); yield from s.fin()
    return film(c, go())
def a_fight(level):
    c, me, s = begin(level); f = crab(c, 134, 62, 2, way=(120, 62)); k = crab(c, -20, 62, 2, 'right', way=(34, 62), speed=.7); b = crab(c, 216, 60, 9, way=(150, 62), speed=.6, big=True); say = keys.say
    def go():
        say('light held: he goes, it gathers speed'); yield from me.stand(2); yield from s.runup(22, 3, 'he stops. it does not.'); yield from s.stopped(36); say('light: and back into the one behind him'); k.speed = 1.6; k.way = (52, 62); yield from s.jerk(-1, 36, fast=3)
        b.way = lambda: (me.x + 22, me.y); b.speed = 2.4; say('a blow lands. he goes on.'); yield from until(lambda: b.x - me.x < 25, 24); yield from claw(c, b, me); crab(c, 60, 4, 3, way=(66, 38), speed=1.3); crab(c, -4, 70, 3, 'right', way=(24, 66), speed=1.2); say('the lurch: he falls out of it'); keys.stick(-1); b.way = lambda: (me.x + 44, me.y); b.speed = 1.4; yield from me.dash(-20); keys.stick()
        me.dir = 'right'; say('heavy held: he turns with it'); keys.press('heavy', 3); b.hp = 3; yield from s.whirl(1.5, 3, 4.6, 7.6, rel=140); s.big_ = True; me.dir = 'left'; yield from s.let_fly(38, 6, words='let go: it takes him along'); yield from s.fin()
    return film(c, go())
# b Shackled
def close(s, fs):                                    # near enough: his forehead
    me, c = s.me, s.c; yield from me.play(Key(P(sink=1, lean=-.3, tilt=-8, near=(-7, -13), feet=((-3, 0), (4, 0))), 6, how='both'), Key(W1, 2, max(3, min(abs(q.x - me.x) for q in fs) - 13), 'line')); c.stop = 1
    for q in fs: s.loosen(q); s.blow(q.x - 5 * me.f, q.y, 8, me.f, 1); kill(c, q, me.f)
    yield from me.play(Key(W1, 5)); yield from me.settle()
def b_light(level):
    c, me, s = begin(level); L = level; a = crab(c, 104, 62, 9, way=(95, 62)); b = crab(c, 6, 50, 4, 'right', way=(24, 60), speed=.5); say = keys.say; g = crab(c, 130, 70, 1, way=(109, 68), speed=1) if L == 2 else None
    def go():
        say('light: the iron shuts round its leg' if L < 3 else 'one chain on its leg, one still on the wall'); yield from me.stand(6); yield from s.cuffed(a); yield from me.stand(3)
        if L < 3: say('light again: a blow runs down the chain'); yield from s.yank() if L == 1 else wait(1); yield from me.stand(6 if L == 1 else 1)
        say(('a blow he takes runs down as well, harder', 'he is struck: it is, and who stands by it', 'he is struck: it is, and the wall is too')[L - 1]); b.way = lambda: (me.x - 18, me.y); b.speed = 1.6; yield from until(lambda: abs(b.x - me.x) < 23, 30); s.ontook = lambda: s.runs(2); yield from claw(c, b, me); s.ontook = None; b.way = (24, 62); yield from me.stand(8)
        if L == 2: say('light again: he sends one himself'); crab(c, 86, 116, 2, way=(84, 64), speed=1.8); yield from s.yank(); yield from me.stand(1)
        say(('light held: he hauls it in, hand over hand', 'light held: hauled in, and through another', 'light held: he hauls them in, it and the wall')[L - 1]); yield from s.haul(2 if L < 3 else 1, 21)
        if L < 3: say('and it is near enough'); yield from close(s, [a])
        else: say('light: and the wall comes round, into it'); a.hp = 1; a.stunned = 40; yield from s.jerk(1, 30, fast=2); yield from s.back_on()
        b.hp = 2; b.way = (30, 62); yield from s.fin()
    return film(c, go())
def b_heavy(level):
    c, me, s = begin(level); L = level; a = crab(c, 102, 62, 3, way=(94, 62)); say = keys.say; l = s.load
    def go():
        say('chained, and the links glow at its leg' if L < 3 else 'one chain on it, one still on the wall'); yield from me.stand(1); yield from s.cuffed(a, 7); s.runs(.5); yield from wait(10)
        if L == 2: crab(c, -10, 62, 3, 'right', way=(36, 62), speed=2.6)
        d = crab(c, 196, 60, 4, way=(108, 50) if L < 3 else (138, 62), speed=2); e = crab(c, 170, 86, 4, way=(94, 84), speed=2.2)
        if L < 3: say('heavy: it comes over him and down'); yield from s.over_(28, 15); s.loosen()
        else: say('heavy: the wall comes over, down on it'); a.stunned = 40; l.heat = 1.6; a.hp = 1; yield from s.heels(max(33, a.x - me.x)); s.loosen(); yield from s.back_on(); d.way = (196, 40); d.speed = 3
        say('heavy held: it goes on one, his end on another' if L < 3 else 'heavy held: this one he ties to the wall'); keys.press('heavy', 2); e.way = lambda: (me.x + 19, 68); e.speed = 3
        e.way = lambda: (me.x + 18, 72)
        if L < 3: l.hits = None; l.throw(d.x - 4, d.y, 9); yield from me.play(Key(W1, 9, 2, 'both')); l.on = d; l.side = 1; d.grips = l; s.held.append((s.ropes[0], d)); d.held_ = True; d.hit(.5, stun=30, scrap=False)
        keys.stage(1); yield from until(lambda: abs(e.x - me.x) < 24, 12); e.held_ = True; yield from s.pair(d, e, 1); yield from s.fin()
    return film(c, go())
def b_big(level):
    c, me, s = begin(level); b = crab(c, 112, 62, 12, way=(98, 62), big=True); k = crab(c, 4, 58, 9, 'right', way=(24, 61), speed=.5); say = keys.say
    def go():
        say('light: chained to the big one'); yield from me.stand(5); yield from s.cuffed(b); s.ontook = lambda: s.runs(2); say('it strikes him, and feels it itself'); b.speed = 1.2; b.way = lambda: (me.x + 22, me.y); yield from until(lambda: b.x - me.x < 25, 24); yield from claw(c, b, me); b.way = lambda: (me.x + 33, me.y); yield from me.stand(12)
        say('the small one strikes him: the same'); k.way = lambda: (me.x - 18, me.y); k.speed = 1.6; yield from until(lambda: me.x - k.x < 22, 24); yield from claw(c, k, me); k.way = (22, 61); yield from me.stand(11); s.ontook = None; say('heavy: he pulls the leg from under it'); b.hp = 3; yield from s.over_(28)
        if not b.hidden: say('and it lies near enough'); me.dir = 'right' if b.x > me.x else 'left'; yield from close(s, [b])
        s.loosen(); k.hp = 1; k.way = (30, 62); yield from s.fin()
    return film(c, go())
def b_fight(level):
    c, me, s = begin(level); b = crab(c, 136, 62, 14, way=(112, 62), speed=1, big=True); k = crab(c, 0, 54, 1, 'right', way=(26, 74), speed=.7); say = keys.say; l = s.load
    def go():
        say('one chain on the big one, one on the wall'); yield from me.stand(3); b.way = lambda: (me.x + 34, me.y); b.speed = 1.8; yield from until(lambda: b.x - me.x < 40, 20); yield from s.cuffed(b, 8); s.ontook = lambda: s.runs(1.5); say('what strikes him strikes them both'); k.way = lambda: (me.x - 17, me.y + 3); k.speed = 1.8; yield from until(lambda: me.x - k.x < 22, 24); yield from claw(c, k, me); k.way = (24, 90); k.speed = 1.4; yield from me.stand(1)
        say('the lurch: he falls into its reach'); keys.stick(1); b.way = None; yield from me.dash(20); keys.stick(); b.speed = 3; b.way = lambda: (me.x + 22, me.y); yield from until(lambda: b.x - me.x < 25, 14); say('it strikes, and has struck itself'); yield from claw(c, b, me); s.ontook = None; yield from me.stand(3); say('heavy: the wall comes over, down on it'); b.stunned = 40; b.hp = 3; l.heat = 2; s.big_ = True; yield from s.heels(max(33, b.x - me.x)); yield from me.stand(8); s.loosen(); yield from s.back_on(); yield from s.fin()
    return film(c, go())
# c Wound Round
def c_light(level):
    c, me, s = begin(level); L = level; crab(c, 98, 64, 2, way=(97, 63)); f2 = crab(c, 170, 58, 4, way=(122, 62), speed=1); say = keys.say
    def go():
        say('light: it swings round him and stays on him'); yield from me.stand(1); yield from s.wrap((7.5, 9)); f3 = crab(c, 0, 58, 3, 'right', way=(24, 62), speed=1); say('each blow is one more turn of iron' if L < 3 else 'two chains: two more turns of iron'); yield from s.wrap((7.6, 9.4), *((1.5, 0) if L < 3 else ())); f3.way = lambda: (me.x - 18, me.y); f3.speed = 1.6
        if L < 3: yield from until(lambda: me.x - f3.x < 22, 20); say('blows ring on it'); yield from claw(c, f3, me)
        f3.way = (18, 60); f3.hp = 1 if L == 2 else 2
        if L == 2: f2.way = (me.x + 23, 62); f2.hp = 3; f2.speed = 3; yield from until(lambda: f2.x < me.x + 27, 20); say('his fist is as heavy as the iron on it'); yield from s.fist(24)
        if L < 3: say('light held: the shoulder, and he walks on'); f2.way = (196, 40); f2.speed = 1.4; yield from s.butt(-22, 1); say('he lets go, and the turns run off him'); me.dir = 'right'; yield from s.whirl(.5, 0, 5, 6, face=False, wind=-s.turns, quiet=True, rel=180); s.load.vx *= .2; s.load.vy *= .2; yield from me.settle(2)
        else: f2.way = lambda: (me.x + 21, 62); f2.speed = 2.4; f4 = crab(c, 190, 60, 4, way=lambda: (me.x + 38, 62), speed=2.8); say('light held: the shoulder, the wall behind him'); yield from until(lambda: f2.x - me.x < 25 and f4.x - me.x < 42, 34); f2.way = f4.way = None; yield from s.butt(30, 2); say('and the turns run off him'); c.go(s.shed(12))
        yield from s.fin()
    return film(c, go())
def c_heavy(level):
    c, me, s = begin(level); say = keys.say; P_ = ((102, 64), (24, 58), (66, 84), (80, 40))
    def go():
        say(('two blows, two turns', 'two blows, two turns', 'two chains: each blow lays two turns')[level - 1]); yield from me.stand(1)
        for i in range(2): yield from s.wrap((8, 10))
        for i in range(level + 1): crab(c, (150, -6, 76, 96)[i], (60, 50, 114, 0)[i], 2, way=P_[i], speed=1.9)
        f = crab(c, 200, 62, 9, way=(140, 62), speed=1.6); yield from me.stand(5); say('heavy: all of it flies off him, wider each turn'); yield from s.unwind(v=(7.5, 10)); say('heavy held: he winds one in with him'); f.way = lambda: (me.x + 26, 62); f.speed = 3.4; yield from until(lambda: f.x < me.x + 30, 26); yield from s.squeeze(f, level); c.go(s.shed(12)); yield from me.settle(6); yield from s.fin()
    return film(c, go())
def c_big(level):
    c, me, s = begin(level); b = crab(c, 130, 62, 14, way=(97, 63), speed=2, big=True); b.wound = 0; say = keys.say
    def go():
        say('light: the chain takes its leg with it'); yield from me.stand(12); b.way = None; b.over.append(lambda q: legged(q, s) if s.turns >= 1 and q.wound else {}); b.grip = True; yield from s.wrap((6, 7.4)); b.wound = 1; b.grip = None; say('bound to him, its blows ring on iron'); b.way = lambda: (me.x + 22, me.y + 1); yield from me.stand(2); yield from claw(c, b, me); yield from s.wrap((7, 8)); say('his fist, as heavy as the turns on it'); yield from s.fist(28)
        say('heavy: the turns fly off and take its leg'); b.hp = 3; b.way = None; yield from s.unwind(v=(6.5, 9), rel=165); b.wound = 0; yield from me.stand(2); yield from s.fin()
    return film(c, go())
def legged(f, s):
    px = {}; T = LT[s.level]
    for j in range(round(s.turns)):
        for x in range(-6, 6):
            for v in range(2): px[x, -2 - 3 * j + v + (abs(x) < 4)] = 'k' if (x + j) % 4 == 3 else T[v]
    return {**{q: v for q, v in ink(px).items() if q not in px}, **px}
def c_fight(level):
    c, me, s = begin(level); say = keys.say; crab(c, 100, 62, 2, way=(97, 62)); k = crab(c, 0, 54, 5, 'right', way=(22, 58), speed=.6); b = crab(c, 200, 62, 9, way=(150, 62), speed=.7, big=True)
    def go():
        say('every blow lays two turns of iron round him'); yield from me.stand(1); yield from s.wrap((7, 8)); k.way = lambda: (me.x - 18, me.y); k.speed = 1.5; yield from s.wrap((7.4, 9)); say('a blow lands on him, and it rings'); b.way = lambda: (me.x + 27, me.y); b.speed = 2.4; yield from claw(c, k, me); k.way = (30, 50); yield from until(lambda: b.x - me.x < 30, 17)
        say('light held: shoulder first, he pushes it'); b.held_ = True; b.stunned = 0; yield from s.butt(20, 1); b.held_ = False; b.way = lambda: (me.x + 34, me.y); [crab(c, x, y, 2, way=w, speed=2) for x, y, w in ((60, -4, (78, 41)), (120, 112, (100, 83)))]; say('heavy: all of it flies off at once'); b.hp = 3; s.big_ = True; yield from s.unwind(v=(6.4, 8.6)); yield from s.fin()
    return film(c, go())
def arms(level):
    c, me, s = begin(level, 74, 58)
    def go():
        yield from me.stand(14); yield from me.go(16, speed=1.3); yield from me.stand(3); yield from s.walk(46, 2.4); me.dir = 'down'; yield from me.stand(8); yield from s.fin(''); keys.LOG.clear()
    return film(c, go())
SCENES = {f.__name__: f for f in (arms, a_light, a_heavy, a_big, a_fight, b_light, b_heavy, b_big, b_fight, c_light, c_heavy, c_big, c_fight)}; LEVELS = {'a_big': (2,), 'b_big': (2,), 'c_big': (2,), 'a_fight': (3,), 'b_fight': (3,), 'c_fight': (3,)}
