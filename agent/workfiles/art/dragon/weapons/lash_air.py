# lash_air.py: what the end of the tail does when it is faster than the air: the cone, the split turf, the grass laid flat, the split on a body, the zigzag from split to split
from lash_rig import *
from tail import Mob
def turned(ang, sq=.8):                             # view px -> along and across the way of the blow
    a = math.radians(ang); u, v = math.cos(a), math.sin(a); return lambda x, y: (x * u + y / sq * v, -x * v + y / sq * u)
def cone(c, x, y, h, ang, lv, size=1.0, spread=1.0):
    """the air is torn off the end: two unlike sheets of it stand back from the point, sharp and white on the side of the blow, in rags on the inner side and at the far end; whole for three frames, then holes eat them from the far end and they drift off"""
    t0 = c.t; seed = random.randrange(99); Z = size * (.78, 1.12, 1.4)[lv - 1]; up = 1 if math.cos(math.radians(ang)) >= 0 else -1
    S = ((up, 64 * spread, 37 * Z, 8.2 * Z, 1), (-up, 27 * spread, 28 * Z, 6 * Z, 2))      # side, how far it stands off, long, thick
    R = math.ceil(46 * Z); base = {}
    for side, half, L, W, n in S:
        a = math.radians(ang + 180 + side * half); u, v = math.cos(a), math.sin(a)
        for X in range(-R, R + 1):
            for Y in range(-R, R + 1):
                r, o = X * u + Y / .86 * v, (-X * v + Y / .86 * u) * side; e = r / L
                if not -.06 <= e <= 1: continue
                o += 7 * Z * e * e - 1; rag = noise2(int((r + o * .9) / (3.4 + 2 * (n == 1)) + 40), n, seed); w = W * min(1, .25 + e * 3.2) * (1 - .8 * e) ** .5 * (.36 + 1.25 * rag * rag); far = noise2(int(o / 1.8 + 40), n + 5, seed)
                if -w <= o <= .9 + .5 * (e < .5) and e < .62 + .4 * far: q = -o / max(w, 1); slit = e > .3 and noise2(int((o - e * 9) / 1.5 + 60), n + 9, seed) < .3 and noise2(int(r / 7), n + 3, seed) > .3; slit or base.__setitem__((X, Y), (e, 'W' if q < .52 - .55 * e else 'y' if q < .95 - .45 * e else 'b', side * a, u, v))
    def d(sc, t):
        k = t - t0
        if k > 9: return
        px = {}; go = (0, 0, 0, 1, 3, 6, 9, 11, 13, 14)[k] * Z ** .5
        for (X, Y), (e, v, _, ux, uy) in base.items():
            if k == 0 and e > .6 or k > 3 and (soft(X * .34, Y * .34, seed) * .75 + (1 - e) * .5 < (k - 3) * .155): continue
            px[fl(X + ux * go), fl(Y + uy * go * .86)] = v if k < 5 else {'W': 'y', 'y': 'b', 'b': 'b'}[v] if k > 6 else v
        lo = {(X, Y + 1): 'n' for (X, Y) in px if (X, Y + 1) not in px and k < 7}; px and sc.put(Cell({**lo, **px}, True), x, y, lift=h, shadow=False, z=5)
        px and k < 7 and sc.flat(Cell({(X, fl(Y * .5) + 4): 'g' for X, Y in px}), x, y)
    c.each.append(d)
def lobes(c, x, y, ang, lv, size=1.0, life=42):
    """the grass lies flat, away from it, in two unlike lobes: dark at the root, combed one way, its rim torn; it gets up again from the rim in"""
    t0 = c.t; seed = random.randrange(99); Z = size * (21, 31, 42)[lv - 1]; to = turned(ang, .6); px = {}; R = math.ceil(Z * 1.3)
    for X in range(-R, R + 1):
        for Y in range(-R, R + 1):
            a, b = to(X, Y); r = math.hypot(a, b); th = math.degrees(math.atan2(b, a)); 
            for m, w, q in ((-36, 33, 1), (32, 28, .74)):
                e = (th - m) / w; L = Z * q * (1 - .55 * e * e)
                if abs(e) > 1 or r < 3 or r > L * (.8 + .4 * noise2(int(th / 5 + 90), seed)): continue
                s_ = noise2(int((th + 180) / 360 * math.tau * max(6, r // 6 * 6) / 1.6), int(r / 7 + 2 * noise2(int(th / 6 + 90), 4, seed)), seed); u = r / L
                if s_ > .16 + .4 * u: px[X, Y] = (r, 'g')
                elif s_ < .1 and u > .3: px[X, Y] = (r, 's' if lv > 1 and s_ < .035 else 'e' if False else 'g')
    def d(sc, t):
        k = t - t0
        if k < life: grow = min(1, (k + 1) / 5) * Z * 1.3; sc.flat(Cell({q: v for q, (r, v) in px.items() if r <= grow and (k < life - 24 or noise2(*q, seed) > (k - life + 24) / 24)}), x, y)
    c.each.append(d); c.until = max(getattr(c, 'until', 0), t0 + life)
def jag(P, seed, amp=2.4, step=3.2):                # a torn way through the points: long and short pulls, never an even zigzag
    o = [P[0]]; n = 0
    for (x0, y0), (x1, y1) in zip(P, P[1:]):
        l = math.hypot(x1 - x0, y1 - y0) or 1; ux, uy = (x1 - x0) / l, (y1 - y0) / l; d = 0
        while True:
            d += step * (.5 + 1.5 * noise2(n, 1, seed))
            if d > l - step * .6: break
            n += 1; v = amp * (noise2(n, 2, seed) * 2 - 1); o.append((x0 + ux * d - uy * v, y0 + uy * d + ux * v * .7))
        o.append((x1, y1))
    return o
class Rip:
    """the turf splits along a way: black within, the near lip lit earth, the far lip stands up uneven, short side tears; at 2 and 3 embers lie in it and go out. to: how many px of it are open"""
    def __init__(s, c, P, lv, wide=1.0, life=48):
        s.c, s.lv, s.to, s.t0, s.life = c, lv, 0., c.t, life; seed = s.seed = random.randrange(99); s.J = jag(P, seed, 2.0 + .5 * lv, 3 + .6 * lv); s.W = wide * (1.3, 1.8, 2.3)[lv - 1]; s.px = {}; s.lip = {}; d = 0; s.L = sum(math.dist(a, b) for a, b in zip(s.J, s.J[1:]))
        for n, (a, b) in enumerate(zip(s.J, s.J[1:])):
            l = math.dist(a, b)
            for i in range(int(l * 2) + 1):
                u = i / 2 / max(l, .1); D = d + i / 2; x, y = lerp(a[0], b[0], min(1, u)), lerp(a[1], b[1], min(1, u)); hi = max(0, 5.5 * soft(D * .5, 30, seed) - 1.6) * (.7, 1, 1.3)[lv - 1]
                for j in range(fl(hi)): s.lip[fl(x + j * .5), fl(y - s.W * .8 - j)] = (D, 'w' if j < hi - 1.6 else 'g')      # the far lip stands up, uneven
                s.cut(lerp(a[0], b[0], min(1, u)), lerp(a[1], b[1], min(1, u)), s.W * (.3 + 1.1 * soft(D * .4, 1, seed)) * min(1, (D + 2) / 7, (s.L - D + 1.5) / 6), D)
            d += l; w = 1 if noise2(n, 5, seed) > .5 else -1
            if noise2(n, 6, seed) > .45:            # a side tear
                m = 3 + (3 + 2 * lv) * noise2(n, 7, seed); g = math.atan2(b[1] - a[1], b[0] - a[0]) + w * (.6 + .6 * noise2(n, 8, seed)); [s.cut(b[0] + math.cos(g) * i / 2, b[1] + math.sin(g) * i / 2 * .7, .5 * (1 - i / 2 / m), d + i / 2) for i in range(int(m * 2))]
        c.each.append(s.draw); c.until = max(getattr(c, 'until', 0), c.t + life)
    def cut(s, x, y, w, D):
        for b in range(-4, 5):
            for a in (-1, 0, 1):
                if abs(b) <= w + .3 and abs(a) <= max(.4, w * .5): q = fl(x + a), fl(y + b * .8); v = 'u' if b > w - .6 and w > .8 else 'w' if b < -w * .8 and w > 1.2 else 'k'; o = s.px.get(q); s.px[q] = (min(D, o[0]), 'k' if 'k' in (v, o[1]) else v) if o else (D, v)
    def draw(s, sc, t):
        k = t - s.t0; a = k - s.life
        if a > 0: return
        shut = max(0., (24 + a) / 24); hot = lambda q, D, v: v if v != 'k' or s.lv == 1 else ('W' if a_ < 2 else 's' if a_ < 6 else 'o' if a_ < 12 else 'r' if a_ < 20 and s.lv == 3 else 'k') if (a_ := k - D / 14) >= 0 and noise2(*q, 5) < (.0, .35, .8)[s.lv - 1] * (1.15 - a_ / 26) else 'k'; o = {q: hot(q, D, v) for q, (D, v) in {**s.lip, **s.px}.items() if D <= s.to and noise2(*q, 8) >= shut * 1.05}; o and sc.flat(Cell(o), 0, 0)
def crease(c, way, life=(lambda: True)):             # where it will strike: sod after sod is torn up along the way, pale roots up, black under it; the foremost one stands
    def d(sc, t):
        if not life(): return
        P = way(); o = {}; D = 0
        for (x0, y0), (x1, y1) in zip(P, P[1:]):
            l = math.dist((x0, y0), (x1, y1)) or 1
            for i in range(int(l) + 1):
                e = D + i; X, Y = fl(lerp(x0, x1, i / l)), fl(lerp(y0, y1, i / l) + 3 * (soft(e * .3, 4) - .5)); g = soft(e * .16, 9)
                if g < .22: continue
                hi = fl(4.6 * soft(e * .55, 3) * min(1, (g - .2) * 6)); o[X, Y] = o[X, Y + 1] = 'k'; o.setdefault((X, Y + 2), 'g')
                for j in range(1, hi + 1): o[X + (j > 1), Y - j] = 's' if j == hi else 'u'
            D += l
        x, y = P[-1]; [o.__setitem__((fl(x) + a, fl(y) + b), v) for a in range(-3, 4) for b in range(-5, 3) for v in ('W' if abs(a) + abs(b + 1) < 2 else 's' if abs(a) <= (b + 5) * .55 and b < 1 else 'k' if b >= 1 or abs(a) <= (b + 6) * .6 else None,) if v]
        sc.flat(Cell(o), 0, 0)
    c.each.append(d)
def crackle(c, x, y, h, ang, lv, size=1.0, rip=True, stop=2):       # all of it at one place: the cone, the split under it, two frames of stop, then the grass
    cone(c, x, y, h, ang, lv, size); a = math.radians(ang); L = (13, 20, 28)[lv - 1] * size; u, v = math.cos(a), math.sin(a) * .7
    if rip: r = Rip(c, [(x - u * L * .35, y + 1 - v * L * .35), (x + u * L * .65, y + 1 + v * L * .65)], lv); r.to = r.L; c.burst('turf', x, y, 1, 3 + 2 * lv, 1.6 + .3 * lv, ang, 150, lift=1.8, shape='leaf', rest=12, glow=False)
    lobes(c, x + u * 3, y + 1 + v * 3, ang, lv, size); held(c, stop); c.jolt = max(c.jolt, 1 + lv)
def held(c, n, late=1): t0 = c.t; c.each.append(lambda sc, t: t == t0 + late and setattr(c, 'stop', n))      # the stop comes when the picture is whole, not on its birth
# ---- b: the split on a body
SPLIT = ((1, -1, 62), (7, 1, -48), (-6, 2, 28))      # where, and how it slants: never two alike
class Marked(Mob):
    """a foe that carries splits: a short dark gash, one lip of it white, each at another place and slant; how many is the count. gape: they open and glow before they burst"""
    def __init__(s, *a, **k): super().__init__(*a, **k); s.splits = []; s.gape = 0.
    def cut_(s): len(s.splits) < getattr(s.c, 'cap', 3) and s.splits.append(s.c.t)
    def cell(s):
        q = super().cell(); px = dict(q.px); m = {}; hi = min(y for _, y in px); lo = max(y for _, y in px); mid = lerp(hi, lo, .46 if s.big else .58); z = 1.15 if s.big else 1.
        for i, t0 in enumerate(s.splits):
            k = s.c.t - t0; X, Y, a = SPLIT[i]; X, Y = (X * (.62, 1)[not s.big], mid + Y * z + (i * 6 - 5) * s.big); a = math.radians(a); u, v = math.cos(a), math.sin(a); l = (5.2, 4.4, 4.8)[i] * z * (1.25 if k < 3 else 1); w = (1.5 if k < 3 else 1.0) + 1.1 * s.gape; hot = s.gape > .3 or k < 3
            for j in range(-fl(l * 2), fl(l * 2) + 1):
                e = j / 2 / l; g = w * max(0, 1 - e * e) ** .5; kink = .8 * math.sin(e * 5 + i * 2)
                for b in range(-8, 9):
                    b /= 2; r = abs(b) - g; Q = fl(X + u * e * l - v * (b + kink)), fl(Y + v * e * l + u * (b + kink)); side = b * (1 if u >= 0 else -1) < 0
                    c_ = 0 if r <= 0 else 1 if r <= 1.1 and side and abs(e) < .75 else 2 if r <= 1.1 else 9
                    if c_ < 9: m[Q] = min(m.get(Q, 9), c_)
        for Q, v in m.items():
            if Q in px: px[Q] = ('W' if s.gape > .7 or hot and not s.gape else 'o' if hot else 'k', 'W', 'o' if hot else 'k')[v]
        return Cell(px, q.glow)
    def burst_(s, ang=0, lv=2):
        n = len(s.splits)
        if n: gash(s.c, s.x, s.y, s.high * .8 + s.lift, ang, lv, .6 + .2 * n, n); s.splits.clear(); s.gape = 0
def gash(c, x, y, h, ang, lv, size=1.0, n=1):        # it goes off: out of the split fly forked spikes of light, all to the side the lash went, each longer or shorter; never a line through him
    t0 = c.t; seed = random.randrange(99); Z = size * (.8, 1, 1.2)[lv - 1]; R = []
    for i, (d, l) in enumerate(((-14, 30), (-70, 17), (38, 13), (-128, 9))[:1 + n]):
        g = math.radians(ang + d + 14 * (noise2(i, 1, seed) - .5)); L = l * Z * (.8 + .4 * noise2(i, 2, seed)); J = jag([(math.cos(g) * 6, math.sin(g) * 5), (math.cos(g) * L, math.sin(g) * L * .85)], seed + i, 2.6, 4.5); R.append((J, g, L, i))
    def d(sc, t):
        k = t - t0
        if k > 6: return
        px = {}; out = (.55, 1, 1, 1, 1, 1, 1)[k]; w = (1.9, 1.9, 1.5, 1.2, .9, .6, .4)[k] * Z ** .5; gone = max(0, k - 1) * .17
        def stroke(J, w, e0=0., e1=1.):
            m = len(J) - 1
            for i, (p, q) in enumerate(zip(J, J[1:])):
                for j in range(int(math.dist(p, q) * 2) + 1):
                    u = min(1, j / 2 / (math.dist(p, q) or 1)); e = e0 + (e1 - e0) * (i + u) / m
                    if e > out or e < gone: continue
                    r = max(.35, w * (1 - e)); X, Y = lerp(p[0], q[0], u), lerp(p[1], q[1], u)
                    for a in range(-3, 4):
                        for b in range(-3, 4):
                            z = math.hypot(a, b)
                            if z <= r + .1: Q = fl(X + a), fl(Y + b); px[Q] = min(px.get(Q, 9), z / (r + .4) * .6 + e * .8 + k * .09)
        for J, g, L, i in R:
            stroke(J, w * (1 if i == 0 else .75)); p = J[len(J) // 2]
            if L > 12: b = g + (.8 if i % 2 else -.7); stroke([p, (p[0] + math.cos(b) * L * .3, p[1] + math.sin(b) * L * .28)], w * .5, .5, 1.)
        px = {q: 'W' if z < .5 else 's' if z < .85 else 'o' if z < 1.15 else 'r' for q, z in px.items()}; lo = {(X, Y + 1): 'w' for (X, Y) in px if (X, Y + 1) not in px and k < 5}; px and sc.put(Cell({**lo, **px}, True), x, y + 2, lift=h + 2, shadow=False, z=6)
    c.each.append(d); c.jolt = max(c.jolt, 2 + lv); c.burst('steel', x, y, h, 3 + lv, 2, lift=2, shape='shard', rest=34, streak=0, life=22); c.burst('ember', x, y, h, 4 + 2 * lv, 2.6, ang, 200, lift=1, life=14); lit_(c, x, y, 20 * Z, 4)
class Zig:
    """one lash from split to split: the spine flies apart along it, each bone on the cord of light; sharp knees where it has struck; from its root on it goes out and the bones drop"""
    def __init__(s, c, P, lv, legs=3): s.c, s.lv, s.t0, s.legs, s.seed = c, lv, c.t, legs, random.randrange(99); s.P = P; s.D = [0]; [s.D.append(s.D[-1] + math.dist(a, b)) for a, b in zip(P, P[1:])]; c.each.append(s.draw)
    def head(s, k): u = k / s.legs; i = min(int(u), len(s.P) - 2); return lerp(s.D[i], s.D[i + 1], min(1, u - i))
    def at(s, d): i = next((i for i in range(1, len(s.D)) if s.D[i] >= d), len(s.D) - 1); a, b = s.P[i - 1], s.P[i]; l = s.D[i] - s.D[i - 1]; u = (d - s.D[i - 1]) / l; return lerp(a[0], b[0], u), lerp(a[1], b[1], u), (b[0] - a[0]) / l, (b[1] - a[1]) / l
    def draw(s, sc, t):
        k = t - s.t0 + 1; end = s.legs * (len(s.P) - 1); L = s.D[-1]; H = s.head(k) if k < end else L; tail = 0 if k <= end + 2 else L * ((k - end - 2) / 9) ** 1.3
        if tail >= L: return
        px = {}; R = (1.7, 2.2, 2.8)[s.lv - 1]
        for i in range(int(tail * 2), int(H * 2) + 1):
            d = i / 2; x, y, ux, uy = s.at(d); near = min(abs(d - q) for q in s.D[1:]); old = (H - d) / L; r = R * (1 - .55 * old) * (1 - max(0, k - end) / 11) + (1.2 if near < 5 else 0) * (1 - near / 5) + .3; j = 1.4 * (soft(d * .45, 3, s.seed) - .5)
            if k > end + 2 and soft(d * .4, 6, s.seed + 1) < (k - end - 2) * .11: continue
            for a in range(-4, 5):
                for b in range(-4, 5):
                    q = math.hypot(a, b) / r
                    if q <= 1: Q = fl(x - uy * j + a), fl(y + ux * j + b); z = q + old * .55 + max(0, k - end) * .08; px[Q] = min(px.get(Q, 9), z)
        px = {q: 'W' if z < .36 else 's' if z < .92 else 'o' if z < 1.35 else 'r' for q, z in px.items()}
        keep = red.K[:]; red.K[:] = [1, 1, 1]; lo = {(x, y + 1): 'w' for (x, y) in px if (x, y + 1) not in px and noise2(x, y) > .3}; G = {**lo, **px}; step = (15, 15, 16)[s.lv - 1]
        for n in range(1, int(L / step)):
            d = n * step + 3 * noise2(n, s.seed)
            if d > H - 4: continue
            x, y, ux, uy = s.at(d); fall = max(0, k - end - 2 - 5 * noise2(n, 2)) if d < tail + L * .3 else 0; y += fall * fall * .3; f = 1 if n % 2 else -1; z = (.8, 1, 1.15)[s.lv - 1]
            if fall > 6: continue
            red.lay(G, red.mass([(x - ux * 2 * z, y - uy * 2 * z, 1.7 * z), (x + ux * 2 * z, y + uy * 2 * z, 1.4 * z)], 'suw', (-.1, -.9), 4)); red.lay(G, red.poly([(x - ux * 1.6, y - uy * 1.6), (x - ux * 4 - uy * 6 * f * z, y - uy * 4 + ux * 6 * f * z), (x + ux * 1.4, y + uy * 1.4)], 'u'))
        red.K[:] = keep; sc.put(Cell(G, True), 0, 112, lift=112, shadow=False, z=4)
        sc.flat(Cell({(x, y + 10): 'g' for x, y in px if y > 62 and soft(x * .3, y * .3, 4) > .42}), 0, 0)      # not under what goes over his back
