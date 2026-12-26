# lash_air.py: what the end of the tail does when it is faster than the air: the cone, the split turf, the grass laid flat, the split on a body, the zigzag from split to split
from lash_rig import *
from tail import Mob
def turned(ang, sq=.8):                             # view px -> along and across the way of the blow
    a = math.radians(ang); u, v = math.cos(a), math.sin(a); return lambda x, y: (x * u + y / sq * v, -x * v + y / sq * u)
FRONT = ((-.5, -1.2), (.24, -1.0), (.8, -.46), (.98, .2), (.7, .76), (.34, 1.02))      # the bent front, in units of its size: the blow goes along x, the long arm lies back at y < 0
def cone(c, x, y, h, ang, lv, size=1.0, spread=1.0, flip=1, quick=False, ahead=0, flat=.8):
    """the end was faster than the air: one bent front of it stands ahead of the blow, hard and white on its outer side, broken once in its long arm; two or three torn rags hang back from it, none like the other; whole for three frames, then holes eat it from the ends"""
    t0 = c.t; seed = random.randrange(99); Z = size * (.88, 1.12, 1.32)[lv - 1]; a_ = math.radians(ang); u, v = math.cos(a_), math.sin(a_); up = flip * (1 if u >= -.01 else -1); R = 16 * Z; made = {}
    P = [(.98 - (.98 - p) * flat + .13 * (noise2(i, 1, seed) - .5), q * spread + .13 * (noise2(i, 2, seed) - .5)) for i, (p, q) in enumerate(FRONT)]; D = [0]; [D.append(D[-1] + math.dist(a, b)) for a, b in zip(P, P[1:])]; N = D[-1]
    RAGS = ((.44, .04, .22, .62, .2), (.6, .98, .2, .5, .13), (.68, .3, .62, .98, .15))[:2 + (lv > 1)]       # a torn rag: where along the front it begins and ends, how far behind it there and there, thick
    def near(p, q):                                 # how far along the front, how far behind it
        o = (9, 0, 0)
        for i, ((a, b), (e, f)) in enumerate(zip(P, P[1:])):
            l = D[i + 1] - D[i]; g, h_ = (e - a) / l, (f - b) / l; s = (p - a) * g + (q - b) * h_; k = min(l, max(0, s)); r = math.hypot(p - a - g * k, q - b - h_ * k); o = min(o, (r, (D[i] + s) / N, r if (p - a) * -h_ + (q - b) * g > 0 else -r))
        return o[1], o[2]
    def made_(k):
        grow = R * (.72, 1, 1.03, 1.07, 1.13, 1.19, 1.24, 1.28, 1.3)[k]; W = 6.6 * Z ** .6 * (1.15, 1, .95, .85, .72, .6, .5, .4, .35)[k]; px = {}; B = math.ceil(R * 2)
        for X in range(-B, B + 1):
            for Y in range(-B, B + 1):
                p, q = (X * u + Y / .9 * v - 6 - ahead) / grow + .42, (-X * v + Y / .9 * u) * up / grow
                if not (-1 < p < 1.2 and -1.5 < q < 1.4): continue
                s, d = near(p, q); d *= grow
                if s < .235: d -= 1.5 + 1.5 * Z      # the arm is broken there: its end lags behind
                if .225 < s < .25 or not 0 <= s <= 1 or d < -.4: continue
                if k > 3 and soft(X * .36, Y * .36, seed) * .8 + min(s, 1 - s) * .9 < (k - 3) * .19: continue
                w = W * min(1, .22 + s * 2.3, .2 + (1 - s) * 2.6); tear = noise2(int(s * N * R / 3.4 + 60 + d * .25), 3, seed)
                if d <= w * (.3 + 1.0 * tear): px[X, Y] = 'W' if d < max(1.3, w * .66) else 'y'; continue
                if not k: continue
                for i, (a0, a1, o0, o1, t) in enumerate(RAGS):
                    m = (s - a0) / (a1 - a0)
                    if not 0 <= m <= 1: continue
                    g = d - W * .5 - R * (o0 + (o1 - o0) * m + .04 * k); b = t * R * min(1, .35 + m * 3) * (1 - m) ** .6 * (.4 + .9 * noise2(int(m * 5), i, seed)) * (1 - .08 * k)
                    if -b <= g <= b * .8 and noise2(int(s * 17), int(d / 2 + 9), seed + i) > .14: px[X, Y] = 'y' if g < 0 else 'b'
        return px
    def d(sc, t):
        k = t - t0; k = 3 + (k - 3) * 2 if quick and k > 3 else k
        if k > 8: return
        if k not in made: made[k] = made_(k)
        px = made[k]
        if k > 5: px = {q: {'W': 'y', 'y': 'b', 'b': 'b'}[c_] for q, c_ in px.items()}
        lo = {(X, Y + 1): 'n' for (X, Y) in px if (X, Y + 1) not in px and k < 6}; px and sc.put(Cell({**lo, **px}, True), x, y, lift=h, shadow=False, z=5)
        px and k < 6 and sc.flat(Cell({(X, fl(Y * .5) + 4): 'g' for X, Y in px}), x, y)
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
        s.c, s.lv, s.to, s.t0, s.life = c, lv, 0., c.t, life; seed = s.seed = random.randrange(99); s.J = jag(P, seed, 2.0 + .5 * lv, 3 + .6 * lv); s.W = wide * (1.1, 1.3, 1.45)[lv - 1]; s.px = {}; s.lip = {}; s.far = {}; d = 0; s.L = sum(math.dist(a, b) for a, b in zip(s.J, s.J[1:]))
        for n, (a, b) in enumerate(zip(s.J, s.J[1:])):
            l = math.dist(a, b)
            for i in range(int(l * 2) + 1):
                u = i / 2 / max(l, .1); D = d + i / 2; x, y = lerp(a[0], b[0], min(1, u)), lerp(a[1], b[1], min(1, u)); hi = max(0, 5.5 * soft(D * .5, 30, seed) - 1.6) * (.7, 1, 1.3)[lv - 1]
                for j in range(fl(hi)): s.lip[fl(x + j * .5), fl(y - s.W * .8 - j)] = (D, 'w' if j < hi - 1.6 else 'g')      # the far lip stands up, uneven
                s.cut(lerp(a[0], b[0], min(1, u)), lerp(a[1], b[1], min(1, u)), s.W * (.5 + .45 * soft(D * .3, 1, seed)) * min(1, (D + 2) / 7, (s.L - D + 1.5) / 6), D)
            d += l; w = 1 if noise2(n, 5, seed) > .5 else -1
            if noise2(n, 6, seed) > .45:            # a side tear
                m = 3 + (3 + 2 * lv) * noise2(n, 7, seed); g = math.atan2(b[1] - a[1], b[0] - a[0]) + w * (.6 + .6 * noise2(n, 8, seed)); [s.cut(b[0] + math.cos(g) * i / 2, b[1] + math.sin(g) * i / 2 * .7, .5 * (1 - i / 2 / m), d + i / 2) for i in range(int(m * 2))]
        c.each.append(s.draw); c.until = max(getattr(c, 'until', 0), c.t + life)
    def cut(s, x, y, w, D):
        for b in range(-4, 5):
            for a in (-1, 0, 1):
                if abs(b) <= w + .3 and abs(a) <= max(.4, w * .5): q = fl(x + a), fl(y + b * .8); s.far[q] = min(s.far.get(q, 9), abs(b) / (w + .5)); v = 'w' if b > w - .5 and w > 1.6 else 'k'; o = s.px.get(q); s.px[q] = (min(D, o[0]), 'k' if 'k' in (v, o[1]) else v) if o else (D, v)
    def draw(s, sc, t):
        k = t - s.t0; a = k - s.life
        if a > 0: return
        shut = max(0., (24 + a) / 24); hot = lambda q, D, v: v if v != 'k' or s.lv == 1 else ('W' if a_ < 2 else 's' if a_ < 6 else 'o' if a_ < 12 else 'r' if a_ < 20 and s.lv == 3 else 'k') if (a_ := k - D / 14) >= 0 and noise2(*q, 5) < (.0, .35, .8)[s.lv - 1] * (1.15 - a_ / 26) else 'k'; o = {q: hot(q, D, v) for q, (D, v) in {**s.lip, **s.px}.items() if D <= s.to and .3 * noise2(*q, 8) + .7 * s.far.get(q, 1) * .9 <= 1.02 - shut * 1.02}; o and sc.flat(Cell(o), 0, 0)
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
def crackle(c, x, y, h, ang, lv, size=1.0, rip=True, stop=2, quick=False, ahead=0):       # all of it at one place: the cone, the split under it, two frames of stop, then the grass
    cone(c, x, y, h, ang, lv, size, quick=quick, ahead=ahead); a = math.radians(ang); L = (13, 20, 28)[lv - 1] * size; u, v = math.cos(a), math.sin(a) * .7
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
    """one lash from split to split: the spine flies apart along it, each bone on the cord of light; sharp knees where it has struck; it goes out from its far end, the bones there drop, the root stays in him to the last"""
    def __init__(s, c, P, lv, legs=3, root=False): s.root, s.c = root, c; s.c, s.lv, s.t0, s.legs, s.seed = c, lv, c.t, legs, random.randrange(99); s.P = P; s.D = [0]; [s.D.append(s.D[-1] + math.dist(a, b)) for a, b in zip(P, P[1:])]; c.each.append(s.draw)
    def head(s, k): u = k / s.legs; i = min(int(u), len(s.P) - 2); return lerp(s.D[i], s.D[i + 1], min(1, u - i))
    def at(s, d): i = next((i for i in range(1, len(s.D)) if s.D[i] >= d), len(s.D) - 1); a, b = s.P[i - 1], s.P[i]; l = s.D[i] - s.D[i - 1]; u = (d - s.D[i - 1]) / l; return lerp(a[0], b[0], u), lerp(a[1], b[1], u), (b[0] - a[0]) / l, (b[1] - a[1]) / l
    def draw(s, sc, t):
        k = t - s.t0 + 1; end = s.legs * (len(s.P) - 1); L = s.D[-1]; H = s.head(k) if k < end else L; H = H if k <= end + 2 else L * (1 - ((k - end - 2) / 9) ** 1.3)
        if H <= 1: return
        px = {}; R = (1., 1.4, 2)[s.lv - 1]
        for i in range(int(H * 2) + 1):
            d = i / 2; x, y, ux, uy = s.at(d); near = min(abs(d - q) for q in s.D[1:]); old = (H - d) / L; r = R * (1 - .4 * old) * (1 - max(0, k - end) / 11) + (1.2 if near < 5 else 0) * (1 - near / 5) + .3; j = 1.4 * (soft(d * .45, 3, s.seed) - .5)
            if k > end + 2 and soft(d * .4, 6, s.seed + 1) < (k - end - 2) * .11: continue
            for a in range(-4, 5):
                for b in range(-4, 5):
                    q = math.hypot(a, b) / r
                    if q <= 1: Q = fl(x - uy * j + a), fl(y + ux * j + b); z = q + old * .55 + max(0, k - end) * .08; px[Q] = min(px.get(Q, 9), z)
        px = {q: 'W' if z < .36 else 's' if z < .92 else 'o' if z < 1.35 else 'r' for q, z in px.items()}
        keep = red.K[:]; red.K[:] = [1, 1, 1]; lo = {(x, y + 1): 'w' for (x, y) in px if (x, y + 1) not in px and noise2(x, y) > .3}; G = {**lo, **px}; step = (6.4, 7.4, 9)[s.lv - 1]; N_ = int(L / step)
        if s.root:                                  # his own flesh, out of the rump, the first bones sit in its torn end
            Q = [s.at(min(d, H)) for d in (0, 3, 6, 9, 12)]; red.lay(G, red.mass([(q[0], q[1], r) for q, r in zip(Q, (4.6, 3.8, 3, 2.2, 1.4))], 'rwk', (-.1, -.85), 5))
            for v, l in ((2, 19), (-2, 15)): a, b = s.at(min(9, H)), s.at(min(l, H)); red.lay(G, red.mass([(a[0] - a[3] * v * .6, a[1] + a[2] * v * .6, 1.6), (b[0] - b[3] * v * 1.2, b[1] + b[2] * v * 1.2, .4)], 'wwk', (-.1, -.9), 4))
        for n in range(1, N_)[::-1]:           # a spine: vertebra by vertebra, smaller to the end, on each a long thorn on its back that leans to the root and a stub below
            d = n * step + 1.2 * noise2(n, s.seed)
            if d > (H if k <= end + 2 else H + L * .25) - 3: continue
            x, y, ux, uy = s.at(d); fall = max(0, k - end - 2 - 5 * noise2(n, 2)) if k > end + 2 and d > H else 0; y += fall * fall * .3; f = 1 if ux > 0 else -1; z = (.85, 1, 1.15)[s.lv - 1] * (1.2 - .55 * n / N_); h = (5.4, 3.4, 6.6, 4.2)[n % 4] * z
            if fall > 6: continue
            V = lambda a, b: (x + ux * a - uy * -f * b, y + uy * a + ux * -f * b); red.lay(G, red.poly([V(-1.6 * z, 1.4 * z), V(-3.4 * z, 1.4 * z + h), V(1.4 * z, 1.4 * z)], 'u')); red.lay(G, red.mass([(*V(0, -2.4 * z), .7 * z), (*V(0, 0), 1.3 * z), (*V(0, 2 * z), 1.5 * z)], 'suw', (-.1, -.9), 4))
        red.K[:] = keep; sc.put(Cell(G, True), 0, 112, lift=112, shadow=False, z=4)
        sc.flat(Cell({(x, y + 10): 'g' for x, y in px if y > 62 and soft(x * .3, y * .3, 4) > .42}), 0, 0)      # not under what goes over his back
