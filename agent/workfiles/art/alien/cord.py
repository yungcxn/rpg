# cord.py: weapon 4, the Nerve on the skirt body: one long living cord out of the nape of his neck; sets a The Driver, b One Nerve, c The Figure
import keys
from scene import *
U = random.uniform
N_ = 44
LOOP = [None]                                        # frames of the clip, known on the second take: all that sways of itself takes whole periods over it, so the loop closes
def film(c, g):                                      # as long as its script runs, to the frame
    end = []
    def whole(): yield from g; end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=330); c.sc._close(); return c.sc.frames[:end[0] if end else 330]
def twice(fn):
    def g(level): LOOP[0] = None; LOOP[0] = len(fn(level)); return fn(level)
    return g
def W_(w): L = LOOP[0]; return w if not L else math.tau * max(1, round(w * L / math.tau)) / L
class Skirt(Alien):                                  # his breath too in whole periods
    def live(s): p = super().live(); L = LOOP[0]; p.i = int(s.c.t % L / L * max(1, round(L / 48)) * 8) if s.calm and L else p.i; return p
# a level: thickness, hot tones (white to dead), burst reach. rest: the cord's own way from the nape, (ahead, height), and how far each place wanders
HOT = {1: 'Weipw', 2: 'Wsoow', 3: 'WWybn'}; WIDE_ = {1: 2.1, 2: 3.3, 3: 2.0}
STAND = {1: ((-3, 15), (-9, 15), (-13, 9), (-8, 3), (2, 3), (11, 5), (14, 11), (18, 15)),
    2: ((-3, 16), (-11, 23), (-20, 19), (-19, 8), (-8, 2), (6, 2), (16, 6), (20, 15), (15, 22), (21, 26)),
    3: ((-3, 17), (-10, 29), (-23, 35), (-33, 24), (-27, 11), (-14, 14), (-16, 29), (-5, 40), (12, 41), (24, 32), (22, 21), (30, 17))}
ARCH = ((-3, 16), (-12, 25), (-17, 35), (-9, 42), (3, 38), (9, 33))
def resample(ctrl, n=N_):                            # a smooth way in x, y, height, n places evenly apart
    P_ = [ctrl[0], *ctrl, ctrl[-1]]; out = []
    for a, b, c, d in zip(P_, P_[1:], P_[2:], P_[3:]):
        for i in range(8): t = i / 8; out.append(tuple(.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t ** 3) for j in (0, 1, 2)))
    out.append(ctrl[-1]); L = [0]
    for a, b in zip(out, out[1:]): L.append(L[-1] + math.dist(a, b))
    res = []; j = 0
    for i in range(n):
        w = L[-1] * i / (n - 1)
        while j < len(L) - 2 and L[j + 1] < w: j += 1
        k = (w - L[j]) / max(.001, L[j + 1] - L[j]); res.append(tuple(lerp(p, q, min(1, k)) for p, q in zip(out[j], out[j + 1])))
    return res
class Nerve(Act):
    """the cord: go(fn) gives it a way (fn -> places in the world: x, y, height), it swings after it place by place; it smears itself, beats, frays, carries jolts"""
    def __init__(s, me):
        super().__init__(me.c, {}, me.x, me.y, 'right'); s.me, s.l, s.solid = me, me.level, False; me.cord = s; s.flecks, s.marks, s.jolts = [], [], []; s.fray = 0; s.shut = 0; s.shutto = 0; s.fn = s.rest; s.k, s.d = .22, .5; s.H = []; s.dead = 0; s.whip = -9; s.now = 0; s.way_ = s.want = me.f; s.tt = 99; s.V = [(0, 0, 0)] * N_; me.c.acts.append(s); s.warm()
    def warm(s):                                     # it hangs as after a long rest, so the last frame meets the first
        s.now = -70; s.P = resample(s.rest())
        for i in range(70): s.now += 1; s.swing()
    def at(s, x, h, u=0):                            # a turn: the root first, the claw last, all of it round behind his back
        m = s.me; f = s.want; y = m.y
        if s.tt < 17: a = ease((s.tt - u * 6) / 10); f = lerp(s.way_, s.want, a); y -= abs(x) * math.sin(math.pi * a) * .42 + math.sin(math.pi * a) * 2
        return (m.x + f * (x + (h - 7) * m.p.lean * (h > 8)), y, max(0, h - round(m.p.sink) * (h > 6) + m.lift))
    def nape(s): return s.at(*((-3, 16) if s.me.side_ == 'right' else (0, 17)))
    def hand(s, w=0): x, y = s.me.hand(w); m = s.me; return (m.x + m.f * x, m.y, -y + m.lift)
    def rest(s): t = s.now; Q = STAND[s.l]; return [s.at(x + min(3.6, i * .42) * math.sin(t * W_(.055) + i * .9), h + min(3.2, i * .36) * math.sin(t * W_(.071) + i * 1.3 + 1) * (h > 4), i / (len(Q) - 1)) for i, (x, h) in enumerate(Q)]
    def arch(s): g = (.72, .86, 1)[s.l - 1]; t = s.c.t; return [s.at(x * g + math.sin(t * .8 + i) * .5, 16 + (h - 16) * g) for i, (x, h) in enumerate(ARCH)]
    def go(s, fn=None, k=.22, d=.5): s.fn, s.k, s.d = fn or s.rest, k, d
    def line(s, *stops, sag=0, hand=True):           # out of his neck, up his back, over his head to one place after the other, hung through by sag (up if below 0); his hand only points
        def fn():
            out = [s.nape(), s.at(-9, 20)]; t = s.c.t; q = stops[0]() if callable(stops[0]) else stops[0]; ahead = (q[0] - s.me.x) * s.want > -4 or s.me.side_ != 'right'
            if ahead: out += [s.at(-8, 28 + s.l * .7), s.at(1, 32 + s.l * .8)]
            for q in stops:
                q = q() if callable(q) else q; a = out[-1]; g = sag() if callable(sag) else sag; d = math.dist(a, q)
                if d > 30 and s.me.side_ == 'right' and (a[0] - s.me.x + 6 * s.me.f) * (q[0] - s.me.x) < 0 and len(out) > 2: out += [(s.me.x + 16 * (1 if a[0] > s.me.x else -1), s.me.y, 34), (s.me.x - 16 * (1 if a[0] > s.me.x else -1), s.me.y, 34)]
                elif d > 10: m = tuple((u + v) / 2 for u, v in zip(a, q)); out.append((m[0], m[1], max(.6, m[2] - g + math.sin(t * .3 + len(out)) * min(1.5, abs(g) * .2))))
                out.append(q)
            return out
        return fn
    def jolt(s, size=1, speed=.09, stops=()): s.jolts.append([0, speed, size, list(stops)])
    def u_of(s, q): return min(range(N_), key=lambda i: math.dist(s.P[i], q)) / (N_ - 1)
    def tang(s, x, y): i = min(range(2, N_ - 2), key=lambda i: math.hypot(s.P[i][0] - x, s.P[i][1] - s.P[i][2] - y)); a, b = s.P[i - 2], s.P[i + 2]; return math.degrees(math.atan2(b[1] - b[2] - a[1] + a[2], b[0] - a[0]))      # which way it runs at a place of the picture
    def swing(s):
        T = resample(s.fn()); P_, V = [], []
        for i, (p, v, w) in enumerate(zip(s.P, s.V, T)):
            u = i / (N_ - 1); k = s.k * lerp(1, .6, u) if s.k < .8 else s.k; k = lerp(1, k, min(1, u * 7)); v = tuple(a * s.d * min(1, u * 7) + (c - b) * k for a, b, c in zip(v, p, w)); q = [b + a for a, b in zip(v, p)]; q[2] = max(.5, q[2]); P_.append(tuple(q)); V.append(v)
        s.P, s.V = P_, V
    def tick(s):
        me = s.me; s.x, s.y = me.x, me.y; s.now = s.c.t; f = me.f if me.side_ == 'right' else 1; s.tt += 1
        if f != s.want: s.way_, s.want, s.tt = s.want, f, 0
        s.swing(); P_ = s.P; s.shut += (s.shutto - s.shut) * .5; s.H.append((P_, s.c.t)); del s.H[:-5]
        for j in list(s.jolts):
            j[0] += j[1]
            for st in list(j[3]):
                if j[0] >= s.u_of(st[0]()): j[3].remove(st); st[1]()
            if j[0] > 1.1 and not j[3]: s.jolts.remove(j)
        every = (17, 9, 6)[s.l - 1]; e = P_[-1 if s.c.t % (every * 2) else N_ // 2]
        if s.c.t % every == 0 and not me.hidden and s.c.t < (LOOP[0] or 999) - 36: Fleck(s.c, ('drop', 'bolt', 'thread')[s.l - 1], e[0], e[1], e[2], U(-.3, .3), U(.1, .4))
        if s.fray and s.c.t % 7 == 0: p = P_[int(N_ * (.35 + .12 * (s.c.t // 7 % s.fray)))]; Fleck(s.c, ('drop', 'bolt', 'thread')[s.l - 1], *p, U(-.6, .6), U(.2, .8))
        for p in s.c.pieces:                          # scrap flies clear of him
            d = p.x - me.x; w = 1 if d >= 0 else -1
            if p.t == 0 and abs(d) < 40: p.vx = w * max(abs(p.vx), (40 - abs(d)) / 14, .4)
            if abs(d) < 20: p.z = min(p.z, me.y - p.y - 2)
        for q in s.flecks: q.step()
        s.flecks = [q for q in s.flecks if q.t < q.life]
    def draw(s, sc):
        me = s.me; t = s.c.t
        for m in list(s.marks):
            k = (t - m[3]) / m[4]
            if k >= 1: s.marks.remove(m); continue
            sc.flat(Cell({q: (m[5].get(v, v) if k > .25 + .35 * noise2(q[0], q[1], 4) else v) for q, v in m[0].items() if noise2(q[0], q[1], m[6]) > (k - .45) * 1.85}, True), m[1], m[2])
        for q in s.flecks: q.draw(sc)
        if me.hidden: return
        L_ = sum(math.dist(a, b) for a, b in zip(s.P, s.P[1:])) or 1; root = .2 if s.fn == s.rest else min(.6, 25 / L_); way, own = [], []                             # (x, y on the picture), each half px, and whose ground it hangs over
        for i in range(N_ - 1):
            a, b = s.P[i], s.P[i + 1]; pa, pb = (a[0], a[1] - a[2]), (b[0], b[1] - b[2]); m = max(1, math.ceil(math.dist(pa, pb) * 1.6))
            for q in range(m): way.append((lerp(pa[0], pb[0], q / m), lerp(pa[1], pb[1], q / m))); own.append((lerp(a[1], b[1], q / m), (i + q / m) / (N_ - 1)))
        right = me.side_ == 'right'; hx, hy = me.x + me.f * (1 + 13 * me.p.lean + me.p.head[0]), me.y - 20 + me.p.sink + me.p.head[1] - me.lift
        face = lambda q: right and ((q[0] - hx) / 7.4) ** 2 + ((q[1] - hy) / 8.2) ** 2 < 1
        if s.k > .8: s.whip = t
        sw = swath(s.H, s.l, t) if t - s.whip < 5 else None
        if sw: sc.put(Cell(ink({(x - round(me.x), y - round(me.y)): v for (x, y), v in sw.items() if not face((x, y))}), True), me.x, me.y, shadow=False, z=.55)
        px, who = cordpx(way, own, s.l, t, s.fray, s.jolts, s.shut); full = ink(px); G = {}
        for q, c in full.items():
            w = who.get(q) or next((who[q[0] + a, q[1] + b] for a, b in N4_ if (q[0] + a, q[1] + b) in who), None)
            if w is None: continue
            gy, u = w; behind = u < root or (u < .38 and s.fn == s.rest and s.l < 3) or (s.l == 3 and u < .74 and s.fn == s.rest)
            if s.tt < 13: behind = True
            if me.side_ == 'up': behind = not behind
            if not behind and face(q): continue
            G.setdefault((round(gy), behind), {})[q[0] - round(me.x), q[1] - round(gy)] = c
        for (gy, behind), g in G.items(): sc.put(Cell(g, True), me.x, gy, shadow=False, z=-.45 if behind else .8)
N4_ = [(a, b) for a in (0, -1, 1) for b in (0, -1, 1)]
def cordpx(way, own, l, t, fray, jolts, shut):
    px, who = {}, {}; M = len(way); W0 = WIDE_[l]; hot = HOT[l]
    def dot(x, y, c, i): q = (round(x), round(y)); px[q] = c; who[q] = own[i]
    nor = []
    for i in range(M): a, b = way[max(0, i - 3)], way[min(M - 1, i + 3)]; d = math.dist(a, b) or 1; ux, uy = -(b[1] - a[1]) / d, (b[0] - a[0]) / d; nor.append((-ux, -uy) if uy + ux * .6 < 0 else (ux, uy))
    T_ = M * .62 + 60; v = (.6, 1.5, 1.1)[l - 1]; beat = ((t * v % T_ if not LOOP[0] else t / LOOP[0] * max(1, round(LOOP[0] * v / 150)) % 1 * T_) - 10) * 1.6
    def heat(i):                                     # 0 cold .. 1 white: its own beat, and every jolt that runs down it
        h = max(0, 1 - abs(i - beat) / (9 if l == 1 else 7)) * (.45, .9, .8)[l - 1]; g = 0
        for j in jolts: v = max(0, 1 - abs(i / M - j[0]) * M / (13 + 5 * j[2])); h = max(h, v * 1.3); g = max(g, v * j[2])
        return h, g
    for i, (x, y) in enumerate(way):
        u = i / M; h, g = heat(i); ux, uy = nor[i]
        if l < 3:
            knot = l == 2 and i % 21 < 5; w = lerp(W0, W0 * .7, u) + g * 1.7 + (1.5 if knot else 0) + (.9 * h if l == 1 else 0); q = -w / 2
            while q <= w / 2:
                v = (q + w / 2) / max(.6, w); c = ('i' if v < .45 else 'p') if l == 1 else ('i' if v < .25 else 'p' if v < .72 else 'w')
                if h > .35 and .15 < v < .85: c = hot[0] if h > .8 else hot[1] if h > .55 or l == 2 else hot[2]
                elif knot and .25 < v < .8: c = 'o' if l == 2 else c
                dot(x + ux * q, y + uy * q, c, i); q += .5
        else:
            am = min(1, u * 6, (1 - u) * 7) * (2.7 + 1.6 * math.sin(i * .021 - t * W_(.05))) + g * 1.5; S = sorted(range(3), key=lambda j: math.cos(i * .062 + j * 2.094 + t * W_(.07)))
            if h > .2 or am > 2.2:
                for e in (0, .7): dot(x + ux * e, y + uy * e, hot[0] if h > .3 or i % 26 < 9 else 'y', i)
            for r, j in enumerate(S):
                o = am * math.sin(i * .062 + j * 2.094 + t * W_(.07)); c = 'npi'[r] if h < .55 else 'ybW'[r]
                dot(x + ux * o, y + uy * o, c, i); dot(x + ux * (o + .8), y + uy * (o + .8), 'npp'[r] if h < .55 else 'byy'[r], i)
    for n in range(fray):                             # torn strands stand off it: how much it has borne
        i = int(M * (.36 + .115 * n)) % M; x, y = way[i]; ux, uy = nor[i]
        for sd in (-1, 1, -1)[:2 + (l > 1)]:
            a = math.atan2(uy * sd, ux * sd) + .5 * math.sin(t * .4 + n * 2 + sd); X, Y = x, y
            for r in range(5 + l + n % 2): X += math.cos(a); Y += math.sin(a); a += .2 * sd; dot(X, Y, hot[0 if r > 4 else 1], i)
    a, b = way[-6 if M > 6 else 0], way[-1]; g = math.atan2(b[1] - a[1], b[0] - a[0]); n, Lh = ((3, 5), (3, 9), (4, 10))[l - 1]; op = lerp(.95, .28, shut) + .12 * math.sin(t * W_(.13))     # the plug: hooks that open and shut round a bud
    for r in range(3 if l < 3 else 4):
        for q in (-1, 0, 1): dot(b[0] + math.cos(g) * r - math.sin(g) * q, b[1] + math.sin(g) * r + math.cos(g) * q, 'w' if l < 3 else 'b', M - 1)
    if l == 2:                                       # three dark hooks round a hot throat: out, then curled in upon it

        for e in (-1, 1, .12):
            v = g + e * (.5 + op * .95); X, Y = b[0] + math.cos(g) * 2 - math.sin(g) * e * 1.6, b[1] + math.sin(g) * 2 + math.cos(g) * e * 1.6
            for r in range(9 if abs(e) == 1 else 8):
                X += math.cos(v) * .95; Y += math.sin(v) * .95; v -= e * (.04 if r < 3 else .3 * (.4 + op)); dot(X, Y, 'pppnnnwww'[r] if r < 7 else 'i', M - 1)
                if r < 5: dot(X + math.sin(v) * (1 if e < 0 else -1), Y - math.cos(v) * (1 if e < 0 else -1), 'n', M - 1)
        for r, q in ((2, -1), (2, 0), (2, 1), (3, 0), (4, 0)): dot(b[0] + math.cos(g) * r - math.sin(g) * q, b[1] + math.sin(g) * r + math.cos(g) * q, 'o' if q else 's', M - 1)
    for j in range(n if l != 2 else 0):
        e = (j / (n - 1) * 2 - 1) * op * 1.15; X, Y = b[0] + math.cos(g) * 1.5, b[1] + math.sin(g) * 1.5; v = g + e * 1.5
        for r in range(Lh): X += math.cos(v) * .9; Y += math.sin(v) * .9; v -= e * .42; c = ('Wyy' if l == 1 else 'Wso' if l == 2 else 'WWy')[2 if r < 2 else 1 if r < Lh - 2 else 0]; dot(X, Y, c, M - 1); r < Lh // 2 and dot(X + math.sin(g), Y - math.cos(g), c, M - 1)
    if l == 3: [dot(b[0] + math.cos(g) * r, b[1] + math.sin(g) * r, 'W', M - 1) for r in (1, 2, 3)]
    return px, who
def swath(H, l, t):                                  # what its outer part went over in the last frames: 1 a torn wet ribbon, 2 a saw of sparks, 3 three threads of light and the night between
    px = {}; H = [h for h in H if t - h[1] <= 4]
    for p, q in zip(H, H[1:]):
        d = math.dist(p[0][-1], q[0][-1])
        if d < 6: continue
        m = max(2, int(d / .7)); age = t - q[1]; g0 = .5 if d < 60 else .84      # thrown right across the picture only its tip draws
        for i in range(m):
            u = i / m; k = 1 - (age + 1 - u) / 4.4
            if k < .05: continue
            for v in range(60):
                g = lerp(g0, 1, v / 59); w = g * (N_ - 1); b = min(N_ - 2, int(w)); e = w - b; A, B = [[lerp(z[0][b][n], z[0][b + 1][n], e) for n in (0, 1, 2)] for z in (p, q)]; X, Y = round(lerp(A[0], B[0], u)), round(lerp(A[1] - A[2], B[1] - B[2], u)); z = soft(X, Y, 3)
                if l == 1:
                    if g > .74 - .1 * z and g > 1 - k * .5 and z < k * 1.7: px[X, Y] = 'W' if g > .97 and k > .5 else 'e' if g > .92 else 'i' if g > .84 and k > .3 else 'p'
                elif l == 2:
                    s = abs((u * m * .16 + age * 3) % 2 - 1) * .1
                    if any(abs(g + s - o) < .022 + .02 * k for o in (.74, .87, 1.0)) and z < k * 1.8: px[X, Y] = 'W' if g > .9 and k > .6 else 's' if k > .35 else 'o'
                else:
                    o = next((j for j, o in enumerate((.98, .86, .72)) if abs(g - o) < .018 + .022 * k), None)
                    if o is not None and z < k * 1.9: px[X, Y] = 'Wyb'[o] if k > .35 else 'ybn'[o]
                    elif g > .72 and k > .45 and z < k * .75: px[X, Y] = 'n' if g < .9 else 'b'
    return px
class Fleck:                                          # drop (1): falls, splats; bolt (2): a spark that jumps, fork by fork; thread (3): a hair of light that grows up and dies; blade: grass
    def __init__(s, c, kind, x, y, up, vx=0, vu=0, life=None, vy=0, z=3): s.c, s.kind, s.x, s.y, s.up, s.vx, s.vu, s.vy, s.z = c, kind, x, y, max(0, up), vx, vu, vy, z; s.life = round((life or dict(drop=30, bolt=12, thread=34, blade=30)[kind]) * U(.8, 1.2)); s.t = 0; s.s = U(0, 6.28); s.lie = 0; F = c.me.cord.flecks; F.append(s) if len(F) < 70 else 0
    def step(s):
        s.t += 1
        if s.lie: return
        s.x += s.vx; s.y += s.vy; s.up += s.vu; s.vx *= .94; s.vy *= .94; s.vu = dict(drop=s.vu - .13, bolt=s.vu * .9, thread=min(.45, s.vu + .02), blade=max(-.8, s.vu - .11))[s.kind]
        if s.kind == 'bolt' and s.t % 4 == 0: s.x += U(-5, 5); s.up += U(-3, 4); s.s = U(0, 6.28)
        if s.up <= 0: s.up = 0; s.lie = 1; s.life = min(s.life, s.t + 12)
    def draw(s, sc):
        k = s.t / s.life; px = {}; x = y = 0
        if s.kind == 'drop': px = ink({(0, 0): 'e', (0, 1): 'i', (1, 1): 'p', (1, 0): 'i', (0, -1): 'i'}) if not s.lie else {(a, b): 'p' if a % 2 else 'i' for a in (-2, -1, 0, 1, 2) for b in (0,)} | {(0, 1): 'w', (1, 1): 'w'}
        elif s.kind == 'bolt':
            a = s.s; n = 9 if k < .7 else 5
            for i in range(n): a = s.s + (.9 if i // 3 % 2 else -.7); x += math.cos(a); y += math.sin(a); px[round(x), round(y)] = 'W' if i < 3 and k < .5 else 's' if k < .7 else 'o'
            px = ink(px) if s.t % 4 < 3 else {}
        elif s.kind == 'thread':
            a = -1.57 + .6 * math.sin(s.s); n = round(3 + 8 * math.sin(min(1, k * 1.3) * math.pi) ** .6)
            for i in range(n): px[round(x), round(y)] = ('W' if i > n - 3 else 'y' if i > n // 2 else 'b') if k < .6 else 'b' if k < .82 else 'n'; a += .3 * math.sin(s.s + i * .5 + s.t * .12); x += math.cos(a); y += math.sin(a)
            px = {**ink({q: v for q, v in list(px.items())[-3:]}), **px} if k < .6 else px
        else:
            a = s.s + s.t * .3 * (not s.lie)
            for i in range(6): px[round(x), round(y * (.4 if s.lie else 1))] = 'ggggn'[min(4, i)]; a += .16; x += math.cos(a); y += math.sin(a)
        sc.flat(Cell(px, True), s.x, s.y) if s.lie else sc.put(Cell(px, True), s.x, s.y, lift=s.up, shadow=False, z=s.z)
def boughs(l, way, size, n=None, spread=2.4):         # the forks of a nerve: [(points from the middle, thickness, where along its parent it begins)]; 1 short thick lashes, 2 jagged, 3 long bowed and forked
    out = []; n = n or (5, 5, 5)[l - 1]; R = (12, 17, 23)[l - 1] * size
    def grow(x, y, a, L, w, m0, deep):
        pts = [(x, y)]; cv = U(-.12, .12) if l != 1 else U(.05, .16) * random.choice((-1, 1)); step = 0; b = a
        while step < L:
            if l == 2 and len(pts) % 4 == 1: b = a + U(.35, .95) * (1 if len(pts) // 4 % 2 else -1)
            elif l != 2: b += cv
            x += math.cos(b); y += math.sin(b); pts.append((x, y)); step += 1
            if deep and l > 1 and len(pts) in (round(L * .45), round(L * .7)): grow(x, y, b + random.choice((-1, 1)) * U(.5, .9), L * .45, w * .7, m0 + step / L * .5, 0)
        out.append((pts, w, m0))
    for i in range(n): grow(0, 0, way + (i / max(1, n - 1) - .5) * spread + U(-.15, .15), R * U(.6, 1.15), (2.5, 1.7, 1.3)[l - 1] * size ** .4, 0, size > .7 or l == 2)
    return out
def splash(c, x, y, up, l, way=0, size=1.0, z=5, spread=1.3, flecks=True):      # a blow of the cord: a nerve flares out of the place it struck, forward along way, its torn root back; way None: along the cord
    way = c.me.cord.tang(x, y - up) if way is None else way; g = math.radians(way); t0 = c.t; B = boughs(l, g, size * 1.1, 3, min(spread, 1.4)) + boughs(l, g + math.pi, size * .7, 2, .7); life = (8, 9, 12)[l - 1]; hot = HOT[l]; s = random.randrange(99)
    def d(sc, t):
        k = (t - t0 + 1) / life
        if k > 1: return
        px = {}; head, tail = min(1.6, k * 3.6), (k - .35) * 1.7
        for pts, w, m0 in B:
            for i, (a, b) in enumerate(pts):
                m = m0 + i / len(pts) * (1 if m0 == 0 else .5)
                if not tail < m < head: continue
                W_ = w * (1 - .75 * m / 1.2) * (1 - k * .5); h = m * .6 + k * .7
                for q in ((0, 0), (1, 0), (0, 1), (1, 1), (-1, 0), (0, -1))[:max(1, round(W_ * 2))]: px[round(a) + q[0], round(b) + q[1]] = hot[0] if h < .5 and l == 2 or h < .28 else hot[1] if h < .75 and l < 3 else 'W' if l == 3 and m > head - .16 else hot[2] if h < 1.05 else hot[3]

        sc.put(Cell(ink(px) if k < .8 else px, True), x, y + 3, lift=up, shadow=False, z=z)
    c.each.append(d); kind = ('drop', 'bolt', 'thread')[l - 1]; g = math.radians(way)
    for i in range(round((3, 4, 5)[l - 1] * size) if flecks else 0): a = g + U(-1, 1); Fleck(c, kind, x + math.cos(a) * 8, y + U(-2, 3), up, math.cos(a) * U(1, 2.4), U(.4, 1.6), None, U(-.4, .4))
def mark(c, px, x, y, life=40, then=None): c.me.cord.marks.append((px, round(x), round(y), c.t, life, then or {}, random.randrange(99)))
def fern(c, x, y, l, size=1.0, life=42, n=None):       # what it leaves in the turf: 1 bent wet grass, 2 a forked scorch, 3 a fern of light that goes out
    px = {}
    for pts, w, m0 in boughs(l, 0, size * .9, n=n or 6, spread=5.4):
        for i, (a, b) in enumerate(pts):
            q = (round(a), round(b * .45)); e = 'gg' if l == 1 else 'wn' if l == 2 else 'Wy' if i < len(pts) * .6 else 'yb'; px[q] = e[0]; px.setdefault((q[0], q[1] + 1), 'n' if l > 1 else 'g')
    mark(c, px, x, y, life, {1: {'n': 'g'}, 2: {'w': 'n', 'n': 'g'}, 3: {'W': 'b', 'y': 'n', 'b': 'g', 'n': 'g'}}[l])
class Mob(Foe):
    """the shared foe, a little more alive: rocks when struck, keeps 17 px of its own, jabs with the frames the game has; mine: the plug is in its neck"""
    lv = 0; jab = -1; gone = False; mine = False; onme = False; pit = None
    def hit(s, vx=1.5, *a, **k): super().hit(vx, *a, **k); s.lv += max(-.2, min(.2, vx * .06)) * (1 if s.big or not s.vu else 0); s.jab = -1
    def tick(s):
        super().tick(); s.lean += s.lv; s.lv = (s.lv - s.lean * .22) * .74; s.jab -= 1
        if s.way and not callable(s.way) and abs(s.way[0] - s.x) + abs(s.way[1] - s.y) <= 3.5: s.way = None      # who has arrived stands
        if s.pit and s.pit.gone and s.c.t - s.pit.gone > 24: s.pit = None
        if s.grip or s.hidden or s.lift > 0: return
        for o in s.c.foes:
            d = s.x - o.x; m = 17 + 5 * (s.big or o.big)
            if o is not s and not o.hidden and not o.grip and o.lift < 6 and abs(d) < m and abs(s.y - o.y) < 7 and not s.mine: s.x += (1 if d > 0 or d == 0 and id(s) > id(o) else -1) * min(1, (m - abs(d)) * .3) * (.3 if s.big else 1)
    def cell(s):
        if abs(s.lean) < .02: s.lean = 0
        if s.big and s.sq < .7: return bend(super().cell(), .3 * s.f)      # it kneels
        if s.jab > 0 and not s.big and s.stunned <= 0:
            J = kitcells('crab_jab', 33, 27); q = J[min(len(J) - 1, int((1 - s.jab / 16) * len(J)))]; q = q.flip() if s.f < 0 else q; q = bend(q, s.lean) if s.lean else q; return Cell(dict(q.px), q.glow)
        return super().cell()
    def to(s, x, y=None, v=.9): s.way = (x, s.y if y is None else y); s.speed = v; return s
    def neck(s): return (s.x + (-4 + 14 * s.lean) * s.f, s.y + .5, 13 + s.lift) if not s.big else (s.x + (3 + 20 * s.lean) * s.f, s.y + .5, 24)
    def wreck(s, power=1.8, n=10, way=0):
        if s.hidden: return
        s.grip = None; s.stunned = 0; s.sq = 1; s.lean = 0; s.gone = s.hidden = True; q = s.cell(); w = 1 if s.x >= s.c.me.x else -1; L = sorted(parts(q, 9 if s.big else 7, 3), key=lambda p: len(p[0]))      # three lumps, away from him, gone in 28 frames
        for i, (px, mx, my) in enumerate(L[-4:-1] if not s.big else L[-5:]): s.c.pieces.append(Piece(px, s.x + mx * .6, s.y + 2 * i - 2, -my + s.lift, w * (1.1 + .75 * i) * (1.3 if power > 2 else 1), (i - 1) * .35, 1.5 + .5 * (i % 3), spin=.18 * w, rest=8, bounce=0))
        s.c.burst('ember', s.x, s.y, s.high + s.lift, 5, 2.4, 0 if w > 0 else 180, 90, lift=1.3, life=12); s.c.puff(s.x + 2 * w, s.y, s.high + s.lift, 5, 'Wyyb', 11, vu=.4, vx=.6 * w)
    def crush(s, F):                                  # pressed flat into the sunk land: what stays is a broken print in its floor
        if s.hidden: return
        s.sq = 1; s.lean = 0; q = squash(s.cell(), 1.2 if not s.big else 1.12, .5 if not s.big else .55); s.hidden = s.gone = True; s.shake = 0; F.prints.append((round(s.x), round(s.y), {p: dict(W='y', o='u', s='o', u='w', b='n', y='b', e='u', i='p').get(v, v) for p, v in q.px.items() if noise2(p[0], p[1], 8) > .1}, s.c.t))
        for w in (-1, 1): s.c.dust(s.x + 7 * w, s.y + F.depth(s.x, s.y), 4, w)
    def draw(s, sc):
        F = s.pit
        if s.hidden or not F: return super().draw(sc)
        X0, Y0 = round(s.x + ((s.c.t % 2) * 2 - 1 if s.shake else 0)), round(s.y); D = F.depth(X0, Y0); c = s.cell(); q = c.px
        if s.flash > 0: q = {p: 'W' if v != 'k' else 'k' for p, v in q.items()}
        sc.put(Cell({(x, y): v for (x, y), v in q.items() if F.over(X0 + x, Y0 + y + D) <= Y0 + 3}, True), X0, Y0, lift=-D, shadow=False)
OURS = {1: dict(o='i', u='p', b='p', s='W'), 2: dict(o='s', u='o', b='p', n='w', s='W'), 3: dict(o='y', u='b', w='n', b='p', s='W')}      # a crab that is his: its colours go the cord's way
def world_(level, x=46, y=70): c = Stage(); me = Skirt(c, x, y, 'skirt', level); Nerve(me); return c, me, me.cord
# he stands still and soft; a hand speaks to the cord, his head follows late
STILL = P(head=(0, 1), tilt=5, near=(9, -14), hang=dict(collar=dict(turn=4)))
PULL = P(tilt=-5, near=(4, -20), hang=dict(skirt=dict(drag=1.5, wave=1), collar=dict(turn=-12)))
PUSH = P(head=(0, 1), tilt=5, near=(13, -13), hang=dict(skirt=dict(drag=-1.5, wave=1.2), collar=dict(turn=14)))
LIFT = P(tilt=-9, near=(10, -23), hang=dict(skirt=dict(far=1.05), collar=dict(turn=-14)))
PRESS = P(sink=1, head=(0, 1), tilt=9, near=(12, -5), hang=dict(skirt=dict(far=1.1, wave=1.2), collar=dict(turn=16)))
def throw(me, at, land=None, via=(), key='light', wind=6, hold=3, pose=PUSH, sag=0):       # the cord rears over his head like a scorpion's tail, and is there
    N = me.cord; N.shutto = 0
    if key: keys.tap(key)
    if via: a = via[-1]; N.go(N.line(*via, lambda: (a()[0] - 3 * me.f, a()[1], a()[2] + 17), sag=-2), .5, .4)
    else: N.go(N.arch, .42, .4)
    yield from me.play(Key(PULL, wind, 0, 'both')); N.go(N.line(*via, at), .97, 0); yield from me.play(Key(pose, 2, 0, 'snap')); land() if land else None; N.shutto = 1; yield from me.play(Key(pose, hold)); N.go(N.line(*via, at, sag=sag), .4, .5)
def home(me, n=10): N = me.cord; N.shutto = 0; N.fray = 0; N.go(None, .24, .5); yield from me.settle(n)
def back_to(me, x, y=None):
    y = me.y if y is None else y
    if abs(x - me.x) + abs(y - me.y) > 3: yield from me.go(x - me.x, y - me.y, run=abs(x - me.x) > 34)
    me.x, me.y = x, y; me.dir = 'right'
def arms(level):
    c, me, N = world_(level, 70, 74)
    def go():
        yield from me.stand(30); yield from me.go(32); yield from me.stand(3); yield from me.go(-52, run=True); me.dir = 'left'; yield from me.stand(9); me.dir = 'down'; yield from me.stand(11); me.dir = 'right'; yield from me.go(20); yield from me.stand(9)
    return film(c, go())
# a: The Driver
def claw(c, x, y, up, l, f, size=1.0):                # a claw that the cord drives: a bowed slash off its pincer, in the cord's light
    t0 = c.t
    def d(sc, t):
        k = t - t0
        if k > 5: return
        px = {}; R = 13 * size
        for i in range(70):
            a = math.radians(lerp(-115, 75, i / 69)); m = i / 69
            if m > (k + 1) * .5 or m < (k - 2) * .3: continue
            w = (4.6 if l < 3 else 5.4) * size * math.sin(m * math.pi) ** .8 * (1 - k * .1); q = 0
            while q < w: X, Y = round(math.cos(a) * (R - q) * f), round(math.sin(a) * (R - q) * .8); px[X, Y] = HOT[l][min(3, int(q / w * 2.4) + (k > 2) + (m < .3))]; q += .6
        sc.put(Cell(ink(px), True), x, y + 2, lift=up, shadow=False, z=4)
    c.each.append(d)
def take(me, d, key='light', via=(), quick=False):   # the plug goes in, it stiffens, turns pale, turns round: his
    N = me.cord; c = me.c
    def land(): d.hit(1.2 * me.f, up=1.5, stun=8, scrap=False); splash(c, *d.neck()[:2], 15, me.level, 0 if me.f > 0 else 180, .55); N.jolt(1)
    d.way = None; d.held_ = True; yield from throw(me, d.neck, land, via, key, 6, 2, sag=-5); d.mine = True; d.tint = OURS[me.level]; d.shake = 1; N.fray = 0; yield from me.play(Key(STILL, 5, how='both')); d.shake = 0; d.dir = 'right' if me.f > 0 else 'left'; d.lift = 2; N.go(N.line(d.neck, sag=-7), .3, .5); yield from me.play(Key(STILL, 3))
def bite(me, d, foes, kind=0, key='light', kill=False):          # his hand goes, its claw goes: the same blow twice, one small, one real
    N = me.cord; c = me.c; l = me.level; f = d.f; big = 1 + .25 * kind; keys.tap(key) if key else None; start = d.x
    N.jolt(1 + .4 * kind, .17); N.go(N.line(d.neck, sag=-13), .35, .5); T = [o for o in foes if not o.hidden and (o.x - d.x) * f > 0 and abs(o.y - d.y) < 14]; T = min(T, key=lambda o: abs(o.x - d.x)) if T else None; go_ = max(4, min(26, abs(T.x - d.x) - 13)) if T else 12
    def crab():
        x0 = d.x
        for i in range(6): d.x -= 1.1 * f; d.lean = -.05 * f * i; yield
        d.jab = 11; x1 = d.x
        for i in range(3): d.x = lerp(x1, x0 + go_ * f, (.55, 1, 1)[i]); d.lean = .3 * f; d.lift = (3, 3, 0)[i]; i == 0 and c.ghost(d, 'pob'[l - 1], 5); yield
    c.go(crab()); yield from me.play(Key(PULL, 6, how='both')); yield from me.play(Key(PUSH, 2, 0, 'snap')); claw(c, d.x + 4 * f, d.y, 9, l, f, big)
    for o in foes:
        if not o.hidden and abs(o.x - d.x) < 27 and abs(o.y - d.y) < 14 and (o.x - d.x) * f > -4:
            splash(c, o.x - 5 * f, o.y, 9, l, 0 if f > 0 else 180, .5 + .15 * kind); o.wreck(2, 9, .7 * f) if kill else o.hit((.8 + .3 * kind) * f, up=1.4 + kind * .7, stun=13, spin=6 * f * (kind > 0))
    N.fray = min(5, N.fray + 1); c.dust(d.x - 5 * f, d.y, 4, f); c.go(step_back(d, (d.x - start) * f)); yield from me.play(Key(PUSH, 3)); N.go(N.line(d.neck, sag=-7), .3, .5); yield from me.play(Key(STILL, 4, how='both')); d.lean = 0
def step_back(d, w):
    for i in range(7): d.x -= w / 7 * d.f; d.steps += 1; yield
def slam(me, d, o, key='light'):                      # level 2: it is flung up on the cord and comes down on the other
    N = me.cord; c = me.c; l = me.level; keys.tap(key); N.jolt(2, .15); x0 = d.x; N.go(N.line(d.neck, sag=-10), .5, .4); yield from me.play(Key(PRESS, 4, how='both'))
    def up_():
        for i in range(11): t = (i + 1) / 11; d.x = lerp(x0, o.x - 3, EASE['both'](t)); d.lift = 34 * (1 - (2 * t - 1) ** 2); d.lean = .25 * math.sin(t * 6); yield
        d.lean = 0
    c.go(up_()); yield from me.play(Key(LIFT, 5), Key(LIFT, 4)); yield from me.play(Key(PRESS, 2, 0, 'snap'))
    c.thud(d.x, d.y, 1); fern(c, d.x, d.y, l, 1.1); splash(c, d.x, d.y, 4, l, -90, 1, z=-.6, spread=3); o.wreck(2.4, 10); d.lift = 0; N.fray = min(5, N.fray + 1); d.sq = .7; yield from me.play(Key(PRESS, 3)); d.sq = 1; N.go(N.line(d.neck, sag=-7), .3, .5); yield from me.play(Key(STILL, 5, how='both'))
def swing(me, d, foes, key='light'):                  # level 3: once round him on the cord, all it meets is mown
    N = me.cord; c = me.c; l = me.level; keys.tap(key); N.jolt(2.4, .14); R0 = d.x - me.x; y0 = d.y; N.go(N.line(d.neck, sag=-3), .7, .3); yield from me.play(Key(PULL, 5, how='both')); hit = set(); H = []
    def tail(sc, t):
        if len(H) < 3 or t - H[-1][3] > 3: return
        px = {}; way = curve([(x, y - u) for x, y, u, _ in H]); M = len(way)
        for i, (x, y) in enumerate(way):
            k = i / M; w = 5.5 * k ** .7
            for q in range(-round(w), round(w) + 1):
                if soft(round(x), round(y) + q, 4) < k * 1.4 and (round(abs(q + 2 * math.sin(i * .16))) % 4 < 2 or k > .8): px[round(x), round(y) + q] = 'y' if k > .7 and abs(q) < 3 else 'b' if k > .35 else 'n'
        sc.put(Cell(ink({(x - round(d.x), y - round(d.y)): v for (x, y), v in px.items()}), True), d.x, d.y, shadow=False, z=-.5)
    c.each.append(tail)
    for i in range(18):
        t = (i + 1) / 18; a = math.tau * (t ** 1.3); r = lerp(R0, 39, min(1, t * 3)) if t < .8 else lerp(39, R0, (t - .8) / .2); d.x = me.x + math.cos(a) * r; d.y = y0 + math.sin(a) * 17; d.lift = 9 * math.sin(math.pi * min(1, t * 1.05)); d.dir = 'right' if math.cos(a) * me.f > 0 else 'left'; me.p = PULL.mix(PUSH, .5 - .5 * math.cos(a)); H.append((d.x, d.y, d.lift + 8, c.t)); del H[:-6]
        for o in foes:
            if o not in hit and not o.hidden and math.hypot(o.x - d.x, (o.y - d.y) * 1.3) < 18: w = 1 if o.x > me.x else -1; hit.add(o); splash(c, o.x, o.y, 9, l, 0 if w > 0 else 180, .6); o.wreck(2, 9, .8 * w)
        yield
    d.x, d.y, d.lift, d.dir = me.x + R0, y0, 0, 'right' if me.f > 0 else 'left'; c.thud(d.x, d.y, .7); N.fray = min(5, N.fray + 1); N.go(N.line(d.neck, sag=-7), .3, .5); yield from me.play(Key(PUSH, 3), Key(STILL, 5, how='both'))
def lead(me, d, foes, *legs, kill=2):                 # held light: the stick walks it, he only turns his hand; the kill-th shove breaks who is in its way
    N = me.cord; c = me.c; l = me.level; keys.press('light'); N.go(N.line(d.neck, sag=-9), .3, .5); yield from me.play(Key(STILL, 3)); seen = {}; cnt = {}
    for sx, sy, n in legs:
        keys.stick(sx, sy); v = 1.6 + .2 * l; d.dir = ('right' if sx > 0 else 'left') if sx else d.dir; hand_ = P(head=(0, 1), tilt=5 + sy * 5, lean=.08 * sx * me.f, near=(10 + 3 * sx * me.f, -14 + 5 * sy), far=(5, -13), hang=dict(collar=dict(turn=4)))
        for i in range(n):
            me.p = me.p.mix(hand_, .2); g = math.hypot(sx, sy); d.x = max(18, min(146, d.x + sx / g * v)); d.y += sy / g * v * .8; d.steps += 1; d.way = (d.x, d.y); i % 9 == 4 and N.jolt(.7, .12)
            for o in foes:
                if not o.hidden and math.hypot(o.x - d.x, (o.y - d.y) * 1.4) < 20 and c.t - seen.get(o, -99) > 11:      # what is in its way is shouldered on
                    w = (1 if o.x > d.x else -1); seen[o] = c.t; cnt[o] = cnt.get(o, 0) + 1; d.jab = 10; claw(c, d.x + 6 * w, d.y, 9, l, w, .8 + .1 * l); splash(c, o.x - 5 * w, o.y, 8, l, 0 if w > 0 else 180, .5); o.wreck(2, 9, .8 * w) if cnt[o] >= kill else o.hit(1.9 * w, .5 * sy, up=1.3 + .5 * (l - 1), stun=16)
            yield
    keys.stick(); keys.let('light'); d.way = None; yield from me.play(Key(STILL, 3))
def drop(me, d, way=0):                               # the plug is torn home: it was only the cord that held it up
    N = me.cord; c = me.c; yield from me.play(Key(PUSH, 3, how='both')); N.shutto = 0; N.go(N.arch, .6, .3); splash(c, *d.neck()[:2], 14, me.level, 180, .5); d.mine = False; d.wreck(1.2, 9); yield from me.play(Key(PULL, 3, 0, 'snap'), Key(PULL, 3)); yield from home(me, 9)
def leap_on(me, d, e):                                # heavy: out of the one, into the next; what it leaves bursts, wider by each blow it struck
    N = me.cord; c = me.c; l = me.level; fr = N.fray; e.way = None; e.held_ = True
    def land():
        w = me.f; e.hit(1.2 * w, up=1.5, stun=8, scrap=False); splash(c, *e.neck()[:2], 15, l, 0, .55); N.jolt(2, .16); d.mine = False; splash(c, d.x, d.y, 9, l, 180, .55 + .15 * fr, z=-.6, spread=5.5); d.wreck(1.4 + .2 * fr, 9); fern(c, d.x, d.y, l, .7 + .12 * fr)
        for o in c.foes:
            if o not in (d, e) and not o.hidden and abs(o.x - d.x) < 14 + 3 * fr and abs(o.y - d.y) < 14: q = 1 if o.x > d.x else -1; o.hit(2.4 * q, up=2.4, stun=24, spin=10 * q)
    d.shake = 1; yield from throw(me, e.neck, land, (d.neck,), 'heavy', 8, 3); N.go(N.line(e.neck, sag=-7), .4, .5); N.fray = 0; e.mine = True; e.tint = OURS[l]; yield from me.play(Key(STILL, 6, how='both')); e.dir = 'right' if me.f > 0 else 'left'; yield from me.play(Key(STILL, 3))
def blast(c, d, foes, S, f, flash=0):
    l = c.me.level; c.stop = 2; c.jolt = 3 + l; c.flash = flash; c.thud(d.x, d.y, .9 + .15 * l); fern(c, d.x, d.y, l, 1.3 * S, 46, 9); l > 2 and splash(c, d.x, d.y, 9, l, 0 if f > 0 else 180, S, z=2); bloom(c, d.x, d.y, 9, l, S, -8 if f > 0 else 188); c.lit(d.x, d.y, 30 * S, 4, 'e' if l == 1 else 's' if l == 2 else 'W')
    for o in foes:
        r = math.hypot(o.x - d.x, (o.y - d.y) * 1.3); w = 1 if o.x >= d.x else -1
        if o.hidden or o is d or r > (30 if l < 3 else 21) * S: continue
        (o.wreck(3) if o.hits > 4 else o.hit(3 * w, stun=50)) if o.big else o.wreck(3.2, 5, 1.6 * w)
    d.wreck(3.4, 5)
    if d.big: d.hidden = True
def burn(me, d, tx, foes, then=None, flash=0, ty=None, f=0):        # heavy held: the cord feeds it till it swells; it runs into them and is gone. 2: it takes along who stands in its way; 3: the fire leaps on
    N = me.cord; c = me.c; l = me.level; keys.press('heavy', l); yield from me.play(Key(PULL, 5, how='both')); f = f or d.f; y0 = d.y; ty = d.y if ty is None else ty; d.way = None
    for n in range(l):
        for i in range(9 if l > 1 else 14):
            if i % 4 == 0: N.jolt(1.2 + .5 * n, .13)
            me.p = PULL.mix(LIFT, .5 + .5 * math.sin(i * .7)); me.tremble = 1; d.shake = 1; d.sq = 1 + .05 * (n + 1) * (1 + math.sin(i * 1.1)); d.tint = OURS[l] if (i // 2) % 2 else {**OURS[l], **{q: HOT[l][min(3, 1 + (q in 'uw'))] for q in 'ouwn'}}
            if i % 3 == 0: Fleck(c, ('drop', 'bolt', 'thread')[l - 1], d.x + U(-10, 10), d.y + 1, U(3, 16), U(-.8, .8), U(.4, 1.2))
            yield
        keys.stage(n + 1); N.fray = min(5, N.fray + 1)
    keys.let('heavy'); keys.say(('let go: it runs into them and burns out', 'let go: it takes them along and burns out', 'let go: it burns out, the fire leaps on')[l - 1]); me.tremble = 0; d.shake = 0; d.sq = 1; N.go(N.line(d.neck, sag=2), .8, .2); x0 = d.x; n = max(6, round(abs(tx - x0) / 7)); d.dir = 'right' if f > 0 else 'left'; c.go(me.play(Key(PUSH, 3, 2, 'snap'))); on = []
    for i in range(n):
        t = (i + 1) / n; d.x = lerp(x0, tx, t ** 1.6); d.y = lerp(y0, ty, t); d.steps += 4; d.lean = .35 * f; i % 2 == 0 and c.ghost(d, 'poy'[l - 1], 6); i % 3 == 0 and c.dust(d.x - 6 * f, d.y, 5, f)
        for o in foes:
            if o is not d and not o.hidden and o not in on and abs(o.x - d.x) < 16 and abs(o.y - d.y) < 14: on.append(o); o.stunned = 30; o.flash = 2; splash(c, o.x, o.y, 9, l, 0 if f > 0 else 180, .45)
        for j, o in enumerate(on): o.x += (d.x + (15 + 15 * j) * f - o.x) * .6; o.lift = 3; o.lean = -.3 * f
        yield
    blast(c, d, foes, (1, 1.25, 1.3)[l - 1], f, flash); [o.wreck(3) for o in on if not o.big]
    if then and not then.hidden: N.go(N.line(then.neck), .9, .1); yield from me.play(Key(PUSH, 4)); blast(c, then, foes, 1.1, f)
    N.go(N.line((tx - 26 * f, me.y - 2, 20), hand=False), .4, .7); N.fray = 5
def bloom(c, x, y, up, l, S, way=None):               # the middle of a great burst, torn open along the cord's way, eaten from its tail. 1 wet lobes, 2 a jagged saw, 3 three strands of light, night between
    way = c.me.cord.tang(x, y - up) if way is None else way; t0 = c.t; sd = random.randrange(99)

    def d(sc, t):
        k = t - t0
        if k > 8: return
        L = (14, 24, 30, 33, 34, 34, 33, 31, 28)[k] * S * (1.25 if l < 3 else 1); H = (6, 9, 8.5, 7.5, 6.5, 5.5, 4.5, 3.5, 2.5)[k] * S ** .8 * (.5, .72, 1)[l - 1]
        def fl(u, v):
            q = (u + L * .3) / (L * 1.3)
            if not 0 <= q <= 1: return
            if l == 1: v += 3.4 * S * math.sin(u * .24 + sd) * (.3 + q)      # a wet lash, bowed twice
            if l == 2: v += 2.6 * S * (abs((u * .16 + sd * .1) % 2 - 1) * 2 - 1) * q
            h = H * min(1, q * 3.2) ** .7 * (1.02 - q) ** .5; tear = soft(u * .45 - k * 1.6 + sd, v * 1.4, sd); j = abs(v) / max(.1, h) + (tear - .5) * (.4 + 1.1 * q)
            if j > 1 or q < (k - 3.5) * .17 + (tear - .3) * .3 * (k > 3): return
            if l == 3 and k > 0 and abs(v) > h * .24 and abs(v) < h * .56: return 'n' if k < 5 else None
            m = j * .75 + k * .085 + q * .2; return HOT[l][0 if m < .5 else 1 if m < .8 else 2 if m < 1.1 else 3]
        sc.put(Cell(ink(shape(fl, way, (L, H + 3))), True), x, y + 3, lift=up, shadow=False, z=3)
    c.each.append(d)
def mobs(c, *at): return [Mob(c, x, y, big) for x, y, big in at]
def a_light(level):
    X = 58 if level > 1 else 40; c, me, N = world_(level, X, 66); A, B = mobs(c, (130, 66, 0), (162, 69, 0)); come(A, X + 38, 66, 24); come(B, X + 64, 68, 40); C = Mob(c, *{1: (196, 72), 2: (-20, 88), 3: (200, 66)}[level]); foes = [B, C]
    if level == 3: D = Mob(c, -26, 72); foes.append(D)
    def go():
        yield from me.stand(14); keys.say('light: the plug goes into its neck'); yield from take(me, A); keys.say('now it is his. light: it strikes for him'); yield from wait(4); yield from bite(me, A, foes)
        if level == 1: come(B, A.x + 25, 68, 12); yield from wait(12); come(C, 150, 70, 34); yield from bite(me, A, foes, 1, kill=True); yield from wait(12); come(C, A.x + 27, 68, 16); yield from wait(12); yield from bite(me, A, foes)
        elif level == 2: come(B, X + 62, 68, 12); yield from wait(12); keys.say('third light: thrown up, down on the other'); come(C, 28, 86, 30); yield from slam(me, A, B)
        else: come(B, X + 60, 68, 12); come(D, me.x - 28, 74, 18); yield from wait(16); keys.say('third light: once round him on the cord'); come(C, 144, 76, 30); yield from swing(me, A, foes)
        yield from me.play(Key(STILL, 6)); keys.say('light held: the stick walks it, he stands still'); yield from lead(me, A, foes, *{1: ((1, 0, 20),), 2: ((-1, 1, 17), (-1, 0, 24)), 3: ((1, 1, 6), (1, 0, 16))}[level], kill=1)
        if not C.hidden: yield from bite(me, A, foes, 1, kill=True)
        keys.say('torn strands: blows it struck. it drops'); yield from drop(me, A); yield from me.stand(16)
    return film(c, go())
def a_heavy(level):
    X = (40, 42, 66)[level - 1]; c, me, N = world_(level, X, 68); A, B, C, D = mobs(c, *{1: ((104, 70, 0), (150, 66, 0), (200, 70, 0), (999, 66, 0)), 2: ((102, 66, 0), (148, 70, 0), (190, 62, 0), (212, 72, 0)), 3: ((120, 68, 0), (-14, 74, 0), (196, 66, 0), (-30, 70, 0))}[level]); foes = [A, B, C, D]; come(A, X + 38, 68, 20)
    def go():
        yield from me.stand(8); keys.say('light: one is his, it strikes for him'); yield from take(me, A)
        if level == 1: come(B, X + 62, 67, 12); yield from wait(8); yield from bite(me, A, [B]); come(B, X + 66, 67, 16); yield from wait(17); come(C, X + 92, 70, 40); e = B
        elif level == 2: come(B, X + 62, 69, 14); yield from wait(6); keys.say('its blows tear the cord, strand by strand'); yield from slam(me, A, B); come(C, A.x + 30, 65, 20); yield from wait(20); come(D, 142, 71, 40); e = C
        else: come(B, X - 32, 73, 16); keys.say('its blows tear the cord, strand by strand'); yield from wait(8); yield from swing(me, A, [B]); come(C, X + 58, 66, 16); yield from wait(17); come(D, X - 38, 70, 50); e = C
        keys.say('heavy: on into the next, the first one bursts'); yield from leap_on(me, A, e)
        if level == 1: yield from wait(5); keys.say('heavy held: he feeds it all the cord has'); yield from burn(me, B, 122, foes)
        elif level == 2: keys.say('heavy held: he feeds it all the cord has'); yield from burn(me, C, 134, foes)
        else: keys.say('heavy held: he feeds it all the cord has'); E_ = Mob(c, 196, 70); foes.append(E_); come(E_, 148, 69, 40); yield from burn(me, C, 136, [E_], D, True)
        yield from me.play(Key(PUSH, 8)); yield from home(me, 12); yield from me.stand((26, 24, 28)[level - 1])
    return film(c, go())
# b: One Nerve
def necks(on): return [o.neck for o in on]
def thread(me, on, d, key='light'):                   # one more on the same cord: out of the last one's neck, into the next
    N = me.cord; c = me.c; l = me.level
    def land(): w = 1 if d.x > me.x else -1; d.hit(.6 * w, up=1.6, stun=9, scrap=False); splash(c, *d.neck()[:2], 14, l, 0 if w > 0 else 180, .5); N.jolt(.9, .16); [o.hit(0, up=1.2, stun=7, scrap=False) for o in on]
    d.way = None; yield from throw(me, d.neck, land, necks(on), key, 5, 2, sag=5); on.append(d); d.over.append(lambda f: ink({(round((-4 if not f.big else 3) * f.f) + a, (-13 if not f.big else -24) + b): HOT[l][0 if abs(a) + abs(b) < 2 else 1 if (a + b + c.t // 5) % 3 else 2] for a in range(-2, 3) for b in range(-2, 3) if abs(a) + abs(b) < 3 + (l > 1 and (c.t // 4 + a) % 4 == 0)})); yield from me.play(Key(STILL, 4, how='both'))
def feel(me, on, vx, up, size, kill=False):           # what one feels all feel, on the same frame
    for o in on: w = 1 if o.x > me.x else -1; splash(me.c, o.x - 5 * w, o.y, 10 + 6 * o.big, me.level, None, size, flecks=False); o.wreck(2.4, 6, .6 * w) if kill and not o.big else o.hit(vx * w, up=up, stun=20 if not o.big else 26)
def slap(me, on, kill=False):                         # he cracks the cord at the first: all jerk alike
    N = me.cord; keys.tap('light'); N.go(N.line(*necks(on), sag=-12), .45, .4); yield from me.play(Key(LIFT, 5, how='both')); N.jolt(1.8, .3); N.go(N.line(*necks(on), sag=3), .7, .2); yield from me.play(Key(PRESS, 2, 0, 'snap')); feel(me, on, .3, 2.6, .55, kill); yield from me.play(Key(PRESS, 4)); N.go(N.line(*necks(on), sag=5), .3, .5) if not kill else N.go(N.line((me.x + 34 * me.f, me.y, 8)), .3, .5); yield from me.play(Key(STILL, 6, how='both'))
def taut(me, on, n=26, walk=0, gap=29):               # light held: no slack: they are hauled into one row, whoever pulls away
    N = me.cord; c = me.c; l = me.level; keys.press('light'); N.go(N.line(*necks(on), sag=0), .6, .3); yield from me.play(Key(PULL, 4)); x0 = [o.x for o in on]; y0 = [o.y for o in on]; X = me.x
    if walk: keys.stick(1 if walk > 0 else -1)
    for i in range(n):
        t = EASE['both']((i + 1) / n); me.x = X + walk * t; me.p = PULL.mix(P(sink=2, lean=-.3, tilt=-6, near=(-8, -14), far=(-2, -12), hang=dict(skirt=dict(drag=4, wave=2))), .5 + .5 * math.sin(i * .5)); i % 8 == 0 and N.jolt(.8, .14)
        for j, o in enumerate(on):
            w = 1 if x0[j] > X else -1; q = me.x + w * (28 + gap * [k for k in range(len(on)) if (x0[k] > X) == (x0[j] > X)].index(j)); o.x = lerp(x0[j], q, t); o.y = lerp(y0[j], me.y + (-3, 4)[j % 2], t * .8); o.stunned = 6; o.lean = .22 * w; i % 5 == j and c.dust(o.x + 7 * w, o.y, 4, w); i % 6 == j and mark(c, {(a, b): 'g' if (a + b) % 3 else 'w' for a in range(-3, 4) for b in (0, 1)}, o.x + 4 * w, o.y, 30)
        yield
    keys.stick(); keys.let('light')
    for o in on: o.lean = 0
def jolt(me, on, back=False):                         # heavy: one shock down the cord, bigger at each body; at 3 it comes back
    N = me.cord; c = me.c; l = me.level; keys.tap('heavy'); N.go(N.line(*necks(on), sag=-6), .45, .4); yield from me.play(Key(PULL, 7, how='both')); K = len(on); done = []
    def at(i, o):
        def fn():
            S = .5 + .3 * i; w = 1 if o.x > me.x else -1; last = i == K - 1; done.append(o); N.jolts and N.jolts[-1].__setitem__(2, 1.6 + i)
            splash(c, o.x, o.y, 10, l, None, S, z=2 if last else -.6, spread=3 + i)
            if last and not back: bloom(c, o.x, o.y, 9, l, .7); fern(c, o.x, o.y, l, 1.2); c.thud(o.x, o.y, .8); o.wreck(3, 6, .8 * w) if not o.big else o.hit(3 * w, stun=60)
            else: o.hit(.4 * w, up=1.6 + i * .9, stun=26)
        return fn
    N.jolt(1.6, .075, [(o.neck, at(i, o)) for i, o in enumerate(on)]); N.go(N.line(*necks(on), sag=2), .6, .3); yield from me.play(Key(PUSH, 2, 0, 'snap')); yield from me.play(Key(PUSH, 13))
    if back:                                          # the last one throws it back: each it passes is torn
        for i, o in enumerate(reversed(on)): w = 1 if o.x > me.x else -1; splash(c, o.x, o.y, 10, l, None, (.8 - .1 * i) * (.75 if len(on) > 2 else 1), z=2, spread=5); i == 0 and bloom(c, o.x, o.y, 9, l, .8); fern(c, o.x, o.y, l, 1.1); (o.hit(2 * w, stun=60) if o.big else o.wreck(3, 6, .9 * w)); c.jolt = 4; yield from me.play(Key(LIFT, 4))
    on[:] = [o for o in on if not o.hidden]; N.go(N.line(*necks(on), sag=5) if on else N.arch, .3, .5); yield from me.play(Key(STILL, 5, how='both'))
def dance(me, on):                                    # heavy held: he plays them, stage by stage higher; let go, and it is torn out of all at once
    N = me.cord; c = me.c; l = me.level; keys.press('heavy', l); base = [o.x for o in on]
    for n in range(l):
        for i in range((22, 13, 10)[l - 1]):
            g = i * math.tau / 11; me.p = LIFT.mix(PRESS, .5 + .5 * math.sin(g)); N.go(N.line(*necks(on), sag=-8 * math.sin(g)), .5, .35); i % 5 == 0 and N.jolt(1 + .5 * n, .13)
            for j, o in enumerate(on):
                h = math.sin(g - j * 1.5); o.stunned = 5; o.lift = max(0, h) * (5 + 5 * n) * (0 if o.big else 1); o.vu = 0; o.lean = .3 * math.cos(g - j * 1.5) * (.4 if o.big else 1); o.x = base[j] + 2 * math.cos(g * .5 + j)
                if h > .95 and i > 2: splash(c, o.x, o.y, 9 + o.lift, l, None, .4 + .08 * n, flecks=False)
            yield
        keys.stage(n + 1)
    keys.let('heavy'); keys.say('let go: torn out of all at once'); N.shutto = 0; N.go(N.line(*necks(on), sag=0), .8, .2); yield from me.play(Key(PUSH, 3, how='both')); pts = [o.neck() for o in on]; N.go(N.arch, .75, .15); c.go(me.play(Key(PULL, 3, -3, 'snap'))); c.stop = 1; c.jolt = 3 + l
    for j, o in enumerate(reversed(on)): w = 1 if o.x > me.x else -1; splash(c, *pts[len(on) - 1 - j][:2], 12, l, None, .8 + .1 * l, z=2); j == 0 and bloom(c, o.x, o.y, 9, l, .6 + .1 * l); fern(c, o.x, o.y, l, 1); (o.hit(-2 * w, stun=70) if o.big and o.hits < 5 else o.wreck(2.6, 6, -.4 * w)); yield
    on.clear(); yield from me.play(Key(PULL, 7))
def b_light(level):
    X = (40, 34, 84)[level - 1]; c, me, N = world_(level, X, 68); on = []
    A, B, C = mobs(c, *{1: ((120, 66, 0), (158, 70, 0), (999, 0, 0)), 2: ((58, 124, 0), (112, -14, 0), (204, 70, 0)), 3: ((166, 64, 0), (196, 71, 0), (-20, 73, 0))}[level])
    def go():
        come(A, X + (40, 36, 34)[level - 1], (63, 70, 61)[level - 1], 22); come(B, X + (72, 63, 62)[level - 1], (72, 63, 74)[level - 1], 28); A.speed *= 1.5; yield from me.stand(14); keys.say('light: the cord goes into the first'); yield from thread(me, on, A); keys.say('light: out of it, on into the next')
        if level > 1: come(C, *((X + 91, 70) if level == 2 else (X - 38, 72)), 22)
        yield from thread(me, on, B)
        if level > 1: yield from wait(5); keys.say('and a third' if level == 2 else 'and one behind him, over his head'); yield from thread(me, on, C)
        yield from wait(4); keys.say('all are on it: light cracks it, all jerk'); yield from slap(me, on); yield from wait(8); keys.say('light held: no slack, he hauls them all in' if level < 3 else 'light held: hauled in from both sides'); yield from taut(me, on, 26, 0); keys.say('and cracked again: what one feels, all feel'); level == 1 and (yield from slap(me, on)); yield from slap(me, on, True); yield from wait(3); yield from home(me, 10); yield from me.stand(22)
    return film(c, go())
def b_heavy(level):
    X = (40, 34, 84)[level - 1]; c, me, N = world_(level, X, 68); on = []
    A, B, C = mobs(c, *{1: ((112, 66, 0), (146, 70, 0), (999, 0, 0)), 2: ((108, 64, 0), (104, 120, 0), (128, -16, 0)), 3: ((144, 64, 0), (178, 71, 0), (-16, 72, 0))}[level]); D, E_ = mobs(c, (206, 66, 0), (240, 72, 0))
    def go():
        come(A, X + (38, 38, 33)[level - 1], 63, 13); come(B, X + (68, 62, 62)[level - 1], (72, 80, 73)[level - 1], 24); level > 1 and come(C, X + 92 if level == 2 else X - 36, 60 if level == 2 else 72, 40); yield from me.stand(8); keys.say('light, light: they hang on one cord'); yield from thread(me, on, A); yield from thread(me, on, B); level > 1 and (yield from thread(me, on, C)); yield from wait(3)
        keys.say('heavy: a shock, bigger at each body' if level < 3 else 'heavy: bigger at each body, and back again'); come(D, X + (72, 92, 35)[level - 1], (67, 58, 63)[level - 1], 44)
        if level == 3: come(E_, X + 65, 72, 48)
        else: E_.hidden = True
        yield from jolt(me, on, level == 3); yield from wait(12 if level < 3 else 5); yield from thread(me, on, D)
        if level == 3: yield from thread(me, on, E_)
        keys.say('heavy held: he plays them, higher and higher'); yield from dance(me, on); yield from home(me, 14); yield from me.stand(19)
    return film(c, go())
# c: The Figure
class Figure(Act):
    """the line the cord presses into the grass, corner by corner; closed, the grass in it turns down and the land itself sinks, step by step, seen from above:
    a dark floor, an inner wall on its north side only, a flat torn rim. inner lines sink once more, terrace in terrace; then it all comes up again"""
    def __init__(s, me): super().__init__(me.c, {}, 0, 0, 'right'); s.me, s.l, s.pts, s.closed, s.solid, s.t0 = me, me.level, [], False, False, 0; me.c.acts.append(s); s.gone = 0; s.sets, s.rings, s.deep, s.want, s.hot, s.prints, s.top, s.rows = [], [], [], [], [], [], {}, {}
    def ring(s, k=1, turn=0):                         # its outline drawn in by k and turned
        n = len(s.pts); mx, my = s.mid(); out = []
        for i in range(n):
            a, b = s.pts[i], s.pts[(i + 1) % n]; m = max(1, round(math.dist(a, b) * 1.3))
            for q in range(m): x, y = lerp(a[0], b[0], q / m) - mx, (lerp(a[1], b[1], q / m) - my) * 2; g = math.radians(turn); out.append((mx + (x * math.cos(g) - y * math.sin(g)) * k, my + (x * math.sin(g) + y * math.cos(g)) * k / 2))
        return out
    def mid(s): A = s.pts; X = [p[0] for p in A]; Y = [p[1] for p in A]; return (sum(X) / len(X), sum(Y) / len(Y)) if len(A) < 6 else ((min(X) + max(X)) / 2, (min(Y) + max(Y)) / 2)
    def fill(s, P_):
        X = [p[0] for p in P_]; Y = [p[1] for p in P_]; out = set()
        for y in range(round(min(Y)), round(max(Y)) + 1):
            c = sorted((b[0] - a[0]) * (y + .01 - a[1]) / (b[1] - a[1]) + a[0] for a, b in zip(P_, P_[1:] + P_[:1]) if (a[1] > y + .01) != (b[1] > y + .01))
            for a, b in zip(c[::2], c[1::2]): out |= {(x, y) for x in range(round(a), round(b) + 1)}
        return out
    def has(s, x, y): return (round(x), round(y)) in s.sets[0] if s.sets else False
    def line_in(s, k=1, turn=0):                      # one more line that can sink; the first is the outline
        P_ = s.pts if k == 1 else s.ring(k, turn); s.sets.append(s.fill(P_) if k == 1 else s.fill(P_) & s.sets[-1]); s.rings.append((k, turn, s.c.t)); s.deep.append(0.); s.want.append(0); s.hot.append(-99)
    def close(s): s.closed = True; s.t0 = s.c.t; s.line_in()
    def sink(s, j, px): s.want[j] += px; s.hot[j] = s.c.t
    def tick(s):
        for j, w in enumerate(s.want):
            d = (0 if s.gone else w) - s.deep[j]; v = .8 if s.gone else 1.6; s.deep[j] += max(-v, min(v, d))
    def depth(s, x, y): q = round(x), round(y); return sum(round(d) for d, S in zip(s.deep, s.sets) if q in S)
    def over(s, x, r): return s.top.get((x, r), r if (x, r) not in s.sets[0] else 0)       # whose ground is seen at a px of the picture: it hides what stands north of it
    def draw(s, sc):
        t = s.c.t; l = s.l; px = {}
        if not s.pts or s.gone and t - s.gone > 26: return
        fade = max(0, (t - s.gone) / 26) if s.gone else 0
        if s.closed:
            mx, my = s.mid(); k = min(1, (t - s.t0) / 8); D = [round(d) for d in s.deep]; s.top = {}; low = D[0] > 0
            for x, y in sorted(s.sets[0], key=lambda q: q[1]):
                n = sum((x, y) in S for S in s.sets); d = sum(D[:n]); up = 0 if (x, y - 1) not in s.sets[0] else sum(D[:sum((x, y - 1) in S for S in s.sets)])
                a, b = x - mx, (y - my) * 2; r = math.hypot(a, b); w = (math.atan2(b, a) * 3 + r * .28 - (t - s.t0) * .09) / math.tau % 1; z = soft(x, y, 9)
                for h in range(up, d):                # the wall: turf, light earth, dark earth
                    q = h - up; px[x, y + h] = 'g' if q < 1 + (noise2(x, 0, n) > .6) else 'u' if q < 2 + (noise2(x, 3, n) > .5) and d - up > 3 else 'n' if h == d - 1 or noise2(x, y + h, 6) > .86 else 'w'; s.top[x, y + h] = y
                s.top[x, y + d] = y
                if d == 0 and (z > k * 1.4 or z < fade * 1.3): px.pop((x, y), None); continue
                shade = d and any((x, y - e) not in s.sets[max(0, n - 1)] for e in (1, 2)); c = 'n' if w < (.3 if l > 1 else .16) and z < .8 else 'g' if w < .62 else 'b' if l == 3 and w > .93 and z > .4 else 'l'
                if low: c = 'n' if shade or c == 'n' or (c == 'g' and n > 1 and z < .25 + .12 * n) else 'b' if c == 'b' else 'g' if c == 'g' or n > 1 or z > .3 else 'l'
                px[x, y + d] = c
            for X, Y, q, t1 in s.prints:
                d = s.depth(X, Y)
                for (a, b), v in q.items():
                    if s.over(X + a, Y + b + d) <= Y + 3 and noise2(X + a, Y + b, 3) > fade * 1.6: px[X + a, Y + b + d] = v
            if low:                                   # what lies outside is nearer to the eye: it hides the south end of the floor
                for q in [q for q in px if q not in s.sets[0]]: del px[q]
                for x, y in s.sets[0]:
                    for a, b in ((0, 1), (1, 0), (-1, 0), (0, 2), (2, 1), (-2, 1)):
                        q = x + a, y + b
                        if q not in s.sets[0] and q not in px and noise2(q[0], q[1], 12) > .42 + .2 * (abs(a) + abs(b) > 1) + fade: px[q] = 'w' if abs(a) + abs(b) < 2 and noise2(q[0], q[1], 13) > .3 else 'g'
        way = lambda P_: [(lerp(a[0], b[0], i / m), lerp(a[1], b[1], i / m)) for a, b in zip(P_, P_[1:]) for m in [max(1, round(math.dist(a, b) * 1.3))] for i in range(m)]
        lines = [(way(s.pts + s.pts[:1]) if s.closed else way(s.pts), 0, s.closed and t - s.t0 < 26 or t - (s.hot or [-99])[0] < 5)] + [(R[:max(0, round(len(R) * min(1, (t - t1) / (10 if l > 2 else 13))))], j + 1, t - s.hot[j + 1] < 5 or t - t1 < 16) for j, (kk, tn, t1) in enumerate(s.rings[1:]) for R in [s.ring(kk, tn)]]
        for L, j, lit in lines:
            for i, (x, y) in enumerate(L):
                w = 1 if not j else .5; x, y = round(x + w * (1.2 * math.sin(i * .13) + .8 * math.sin(i * .5))), round(y + w * (1.1 * math.sin(i * .11 + 2) + .5 * math.sin(i * .37))); z = noise2(x, y, 5)
                if z < fade * 1.3: continue
                d = sum(round(v) for v in s.deep[:j]) if j else 0; d = min(d, s.depth(x, y)) if j else 0; h = (i * .5 - t * (.5, 1.2, .9)[l - 1]) % 26 < 6 or lit
                if j and ((x, y) not in s.sets[0] or s.over(x, y + d) > y + 1): continue
                for q in ((0, 1), (1, 1), (0, 2)) if not j else ((0, 1),): px.setdefault((x + q[0], y + d + q[1]), 'n') if s.closed and s.deep[0] > .5 else px.__setitem__((x + q[0], y + d + q[1]), 'n' if l > 1 else 'w')
                for q in ((0, 0), (1, 0)) if l < 3 or j else ((0, 0), (1, 0), (0, -1)): px[x + q[0], y + d + q[1]] = (HOT[l][1 if l < 3 else 0] if h else 'w' if j and l < 3 else ('p' if l < 3 else 'b')) if fade < .5 else 'w' if l < 3 else 'n'
        sc.flat(Cell(px, True), 0, 0)
def world_c(level, x, y=66): c, me, N = world_(level, x, y); F = Figure(me); return c, me, N, F
def pin(F): return lambda: (*F.pts[-1], 1)
def peg(me, F, dx, dy, stick=(1, 0), key='light'):    # light: the plug is stabbed into the turf: a corner; the line runs there from the last one
    N = me.cord; c = me.c; p = (me.x + dx * me.f, me.y + dy); keys.stick(*stick)
    def land(): F.pts.append(p); fern(c, *p, me.level, .5, 24); splash(c, *p, 1, me.level, -90, .5, spread=1.8); c.burst('dirt', *p, 1, 4, 1.4, lift=1.6, shape='chip', rest=16, glow=False)
    yield from throw(me, lambda: (*p, 1), land, (), key, 5 - (me.level > 2), 2, sag=3); keys.stick(); yield from me.play(Key(STILL, 3 - (me.level > 2), how='both'))
def close(me, F, foes, stages=0, kill=1):             # heavy: by the shortest way back to the first corner; held: a second line in the first, and a third
    N = me.cord; c = me.c; l = me.level; p = F.pts[0]
    if stages: keys.press('heavy', stages)
    else: keys.tap('heavy')
    N.go(N.line(pin(F), sag=-14), .5, .4); yield from me.play(Key(LIFT, 5, how='both')); N.go(N.line(lambda: (*p, 1), sag=2), .95, .05); yield from me.play(Key(PRESS, 2, 0, 'snap')); N.shutto = 1; F.close(); N.jolt(2, .12)
    for o in foes:                                    # whoever stands in it now is held by the lying grass
        if not o.hidden and F.has(o.x, o.y): o.way = None; o.stunned = 14; o.pit = F; o.vx = o.vy = 0; o.shake = 1
    for n in range(stages):                           # the plug itself runs the inner line
        k = (.72, .47, .25)[n]; F.line_in(k, (9, -7, 8)[n]); R = F.ring(*F.rings[-1][:2]); T = 12 if l < 3 else 9; at = [R[0]]; N.go(N.line(lambda: (*at[0], 1), sag=-2), .8, .15)
        for i in range(T):
            at[0] = R[min(len(R) - 1, round(len(R) * (i + 1) / T))]; me.p = STILL.mix(P(tilt=5, near=(11 + 2 * math.cos(i * .5), -13 + 4 * math.sin(i * .5)), hang=dict(collar=dict(turn=9))), .8); i % 5 == 0 and N.jolt(1.2, .12)
            for o in foes:
                if o.pit is F: o.stunned = max(o.stunned, 8)
            yield
        keys.stage(n + 1)
    if os.environ.get('SAY'): print(l, stages, 'in', [(round(o.x), round(o.y)) for o in foes if o.pit is F], 'out', [(round(o.x), round(o.y)) for o in foes if o.pit is not F and not o.hidden])
    if stages: keys.let('heavy'); keys.say('let go: line by line the land drops'); N.go(N.line(lambda: (*p, 1), sag=2), .6, .3)
    q = (5, 9) if not stages else (4, 4) if l < 3 else (3, 3); yield from me.play(Key(LIFT, q[0], how='both')); yield from me.play(Key(PRESS, 2, 0, 'into')); press_(me, F, foes, 0, 4); yield from me.play(Key(PRESS, q[0])); press_(me, F, foes, 0, 3 if stages else 4, 0 if stages else kill); yield from me.play(Key(PRESS, q[1]))
    for n in range(stages):
        yield from me.play(Key(LIFT, 3, how='both'), Key(PRESS, 2, 0, 'into')); last = n == stages - 1; press_(me, F, foes, n + 1, 5, 2 * last); c.stop = 2 if last else 0; yield from me.play(Key(PRESS, 4 if not last else 9 if l < 3 else 7))
    for o in foes: o.shake = 0
    F.gone = c.t
    for o in foes: o.sq = 1 if not o.big else o.sq
    N.shutto = 0; N.go(None, .22, .5)
def draw_run(me, F, *legs):                           # light held: he runs, the cord pays out behind him, his way is the line
    N = me.cord; c = me.c; keys.press('light')
    F.pts.append((me.x - 2 * me.f, me.y + 1)); N.shutto = 1; first = F.pts[0]; N.go(lambda: [N.nape(), N.at(-10, 9), N.at(-16, 1), (*F.pts[max(0, len(F.pts) - 4)], 1)], .6, .3)
    def trail():
        while keys.LOG and tr[0]:
            if math.dist(F.pts[-1], (me.x, me.y + 1)) > 4: F.pts.append((me.x, me.y + 1)); c.t % 2 and Fleck(c, 'blade', me.x, me.y, 1, U(-.6, .6), U(.6, 1.4))
            yield
    tr = [True]; c.go(trail())
    for dx, dy in legs: keys.stick((dx > 0) - (dx < 0), (dy > 0) - (dy < 0)); yield from me.go(dx, dy, run=True, speed=1.4 if me.level < 3 else 3.2)
    tr[0] = False; keys.stick(); keys.let('light'); yield
CORNERS = {1: ((14, -23, 1, -1), (78, -1, 1, 0), (16, 22, 1, 1)), 2: ((16, -22, 1, -1), (66, -20, 1, -1), (72, 16, 1, 1), (18, 20, 1, 1)), 3: ((14, -24, 1, -1), (56, -28, 1, -1), (82, -4, 1, 0), (60, 21, 1, 1), (14, 20, 1, 1))}
def c_light(level):
    X = 44; Y = 64 if level != 2 else 60; c, me, N, F = world_c(level, X, Y); A, B = foes = mobs(c, *{1: ((152, 57, 0), (176, 68, 0)), 2: ((184, 67, 0), (76, -6, 0)), 3: ((172, 57, 0), (92, 118, 0))}[level])
    def go():
        yield from me.stand(10); keys.say('light: a stab into the turf fixes a corner')
        if level == 1:
            come(A, 78, 60, 58); come(B, 99, 65, 60)
            for i, q in enumerate(CORNERS[1]): i == 1 and keys.say('the next: a line from corner to corner'); yield from pegs(me, F, [q], 2)
            keys.say('heavy closes it: the land in it sinks'); yield from wait(3); yield from close(me, F, foes); yield from home(me, 8)
            C = Mob(c, 184, 66); foes.append(C); come(C, 75, 64, 54); F2 = Figure(me); keys.say('light held: he runs, his way is the line'); yield from pegs(me, F2, [(58, -20, 1, -1)], 1); N.shutto = 0; yield from draw_run(me, F2, (6, 20), (49, 0)); me.dir = 'right'; keys.say('closed again: whoever is in it goes down'); yield from me.play(Key(STILL, 3)); yield from close(me, F2, foes); yield from wait(5); yield from back_to(me, X, Y); yield from me.settle(5); yield from me.stand(5); return
        if level == 2: come(A, 94, 66, 66); come(B, 72, 57, 60); yield from pegs(me, F, [(74, -18, 1, -1)], 2); keys.say('the next: a line from corner to corner'); yield from pegs(me, F, [(16, -20, 1, -1)], 2); legs = ((2, 23), (68, 2))
        else: come(A, 86, 56, 74); come(B, 98, 72, 44); yield from pegs(me, F, CORNERS[3][:2]); F.pts.reverse(); legs = ((0, 21), (74, 0), (14, -20))
        keys.say('light held: he runs, his way is the line'); N.shutto = 0; yield from draw_run(me, F, *legs); me.dir = 'left'; keys.say('heavy closes it: the land in it sinks'); yield from me.play(Key(STILL, 4)); yield from close(me, F, foes); yield from me.play(Key(STILL, 12)); yield from back_to(me, X, Y); yield from me.settle(); yield from me.stand(22)
    return film(c, go())
def c_heavy(level):
    X = (40, 88, 34)[level - 1]; c, me, N, F = world_c(level, X, 64); F2 = Figure(me); tap_ = 'heavy closes it: all in it goes down flat'
    foes = mobs(c, *{1: ((132, 62, 0),), 2: ((184, 60, 0), (170, 110, 0)), 3: ((150, 58, 0), (68, 106, 0))}[level])
    def go():
        yield from me.stand(6)
        if level == 1:
            keys.say('light, light, light: three corners'); come(foes[0], 76, 62, 46); yield from pegs(me, F, CORNERS[1]); keys.say(tap_); yield from close(me, F, foes); foes[:] = mobs(c, (186, 66, 0), (84, -10, 0)); come(foes[0], 92, 66, 50); come(foes[1], 72, 58, 46); yield from me.play(Key(STILL, 4)); keys.say('three corners round the next two'); yield from pegs(me, F2, CORNERS[1], 1)
            keys.say('heavy held: a second line in the first')
        elif level == 2:                              # to both sides of him
            keys.say('light, light, light: three corners'); come(foes[0], 126, 59, 46); come(foes[1], 112, 69, 40); yield from pegs(me, F, ((14, -22, 1, -1), (68, -6, 1, 0), (18, 21, 1, 1))); keys.say(tap_); yield from close(me, F, foes); foes[:] = mobs(c, (-14, 58, 0), (-34, 72, 0)); come(foes[0], 56, 58, 52); come(foes[1], 38, 70, 54); me.dir = 'left'; yield from me.play(Key(STILL, 4)); keys.say('the other side: four corners round these')
            yield from pegs(me, F2, ((15, -22, -1, -1), (66, -19, -1, -1), (71, 17, -1, 1), (17, 21, -1, 1))); keys.say('heavy held: line in line, each one deeper')
        else:                                         # out with one bowed line, home with another
            keys.say('light held: out over them, his way is the line'); come(foes[0], 84, 53, 36); come(foes[1], 62, 54, 34); N.shutto = 0; yield from draw_run(me, F, (8, -22), (46, -2), (16, 24)); keys.say(tap_); me.dir = 'left'; G = mobs(c, (-18, 74, 0), (40, 128, 0)); come(G[0], 58, 74, 58); come(G[1], 81, 77, 54); yield from close(me, F, foes); foes[:] = G
            keys.say('and he runs home on the other side'); N.shutto = 0; yield from draw_run(me, F2, (-10, 25), (-50, 2), (-10, -27)); keys.say('heavy held: line in line, each one deeper'); me.dir = 'right'
        yield from close(me, F2, foes, level); yield from home(me, 10 if level < 3 else 8); me.dir = 'right'; yield from me.stand((14, 5, 4)[level - 1])
    return film(c, go())
# against the big one, and the whole fights
def hammer(me, G, o, foes, way):                      # the plug holds its hammer arm: the next blow falls where he wants
    N = me.cord; c = me.c; l = me.level; keys.tap('light'); keys.stick(way); N.jolt(1.6, .17); G.dir = 'right' if way > 0 else 'left'; G.way = None; N.go(N.line(G.neck, sag=-10), .5, .4)
    def arm_():
        for i in range(8): G.lean = -.034 * (i + 1) * 1; G.stunned = 0; yield
        for i in range(2): G.lean = (.2, .62)[i]; yield
    c.go(arm_()); yield from me.play(Key(PULL, 8, how='both')); yield from me.play(Key(PRESS, 2, 0, 'snap')); keys.stick(); X = G.x + 24 * way
    c.thud(X, G.y, 1.1); fern(c, X, G.y, l, 1.3); splash(c, X, G.y, 4, l, -90, 1, spread=2.6); claw(c, X - 6 * way, G.y, 12, l, way, 1.5); N.fray = min(5, N.fray + 1); o and o.wreck(2.6, 6, .8 * way)
    yield from me.play(Key(PRESS, 5))
    for i in range(6): G.lean *= .7; yield
    G.lean = 0; N.go(N.line(G.neck, sag=-5), .3, .5); yield from me.play(Key(STILL, 5, how='both'))
def overload(me, G, stages, foes):                    # heavy held on a big one: it can not run, it only swells and splits
    N = me.cord; c = me.c; l = me.level; keys.press('heavy', stages); yield from me.play(Key(PULL, 4, how='both'))
    for n in range(stages):
        for i in range(12): i % 4 == 0 and N.jolt(1.4 + .5 * n, .13); me.p = PULL.mix(LIFT, .5 + .5 * math.sin(i * .7)); me.tremble = 1; G.shake = 1; G.stunned = 6; G.tint = {'o': 's', 'u': 'o'} if l == 2 and i // 2 % 2 else {'o': 'y', 'u': 'b'} if i // 2 % 2 else None; yield
        keys.stage(n + 1); N.fray = min(5, N.fray + 1)
    keys.let('heavy'); me.tremble = 0; yield from me.play(Key(PUSH, 2, 2, 'snap')); blast(c, G, foes, 1.2, me.f, l == 3); N.go(N.line((G.x - 24 * me.f, me.y, 22), hand=False), .4, .6); N.fray = 5; yield from me.play(Key(PUSH, 7))
def a_big(level):
    X = 48; c, me, N = world_(level, X, 68); G, B, C = mobs(c, (132, 66, 1), (190, 67, 0), (74, 122, 0)); come(G, X + 47, 66, 22); foes = [G, B, C]
    def go():
        yield from me.stand(22); keys.say('too big to drive: the plug takes its arm')
        def land(): G.hit(.5, stun=9); splash(c, *G.neck()[:2], 26, level, None, .7); N.jolt(1.4)
        yield from throw(me, G.neck, land, (), 'light', 7, 3, sag=-5); come(B, X + 73, 67, 34); yield from me.play(Key(STILL, 14, how='both')); keys.say('light: its hammer falls where he points'); yield from wait(8); yield from hammer(me, G, B, foes, 1); come(C, G.x - 25, 71, 24); yield from wait(10); yield from hammer(me, G, C, foes, -1); keys.say('heavy held: fed with it all, till it splits'); yield from wait(8); yield from overload(me, G, 2, foes); yield from home(me, 14); yield from me.stand(24)
    return film(c, go())
def b_big(level):
    X = 34; c, me, N = world_(level, X, 68); A, B, G = mobs(c, (100, 65, 0), (90, 122, 0), (176, 67, 1)); on = []
    def go():
        come(A, X + 36, 63, 12); come(B, X + 64, 74, 30); come(G, X + 96, 67, 52); yield from me.stand(12); keys.say('two small ones first, the big one last'); yield from thread(me, on, A); yield from thread(me, on, B); yield from wait(6); yield from thread(me, on, G); yield from wait(4); keys.say('light cracks the cord: the big one jerks too'); yield from slap(me, on); yield from wait(5); keys.say('heavy: the shock grows on its way to it'); yield from jolt(me, on)
        yield from wait(8); on[:] = [o for o in (A, B, G) if not o.hidden]; G.hits = 5; keys.say('heavy held: all pain goes in, then torn out'); yield from dance(me, on); yield from home(me, 14); yield from me.stand(20)
    return film(c, go())
def c_big(level):
    X = 38; c, me, N, F = world_c(level, X, 64); G, A = foes = mobs(c, (142, 63, 1), (178, 72, 0)); F2 = Figure(me)
    def go():
        come(G, 80, 62, 54); come(A, 103, 69, 54); yield from me.stand(6); keys.say('four corners round the big one'); yield from pegs(me, F, CORNERS[2])
        keys.say('heavy: the small one is flat, this one kneels'); yield from close(me, F, foes); B = Mob(c, 62, -12); foes.append(B); come(B, 66, 56, 40); G.stunned = 200; keys.say('again, while it kneels: heavy held')
        yield from pegs(me, F2, ((14, -24, 1, -1), (78, 0, 1, 0), (18, 22, 1, 1))); yield from close(me, F2, foes, 2); yield from home(me, 9); yield from me.stand(10)
    return film(c, go())
def a_fight(level):
    X = 50; c, me, N = world_(level, X, 66); A, B, C, D, G = mobs(c, (112, 66, 0), (136, 69, 0), (-24, 90, 0), (196, 64, 0), (226, 65, 1)); foes = [A, B, C, D, G]
    def go():
        come(A, 88, 66, 14); come(B, 114, 67, 34); come(G, 156, 64, 78); yield from me.stand(4); keys.say('light: into its neck, it is his'); yield from take(me, A); keys.say('light: it strikes the other for him'); yield from bite(me, A, [B], 1, kill=True); come(D, 120, 66, 12); come(C, 72, 88, 58); yield from wait(6); keys.say('heavy: on into the next, the first one bursts'); yield from leap_on(me, A, D)
        keys.say('light held: the stick walks it, round him'); come(G, 86, 64, 46); G.speed = max(G.speed, 1.5); yield from lead(me, D, [C], (-1, 1, 14), (-1, 0, 20), kill=1); G.hits = 5; c.go(own_blow(c, G, -1)); keys.say('its hammer comes: he leaps through under it'); yield from me.play(Key(LIFT, 5, how='both')); me.p = me.rest; yield from me.dash(126 - me.x); me.dir = 'left'
        E_ = Mob(c, -16, 58); foes.append(E_); come(E_, 38, 56, 46); D.dir = 'right'; D.way = None; keys.say('heavy held: fed to the full, into its back'); yield from burn(me, D, G.x - 12, foes, E_, True, ty=68, f=1); yield from me.play(Key(PUSH, 2)); c.go(home_cord(me)); yield from back_to(me, X, 66); yield from home(me, 7); yield from me.stand(11)
    return film(c, go())
def home_cord(me): yield; me.cord.fray = 0; me.cord.shutto = 0; me.cord.go(None, .24, .5)
def leap_back(me, d, e):                              # the jump over himself: out of the one before him, into the one behind him
    yield from leap_on(me, d, e)
def b_fight(level):
    X = 46; c, me, N = world_(level, X, 68); A, B, C, G = mobs(c, (142, 65, 0), (176, 71, 0), (-26, 72, 0), (226, 67, 1)); on = []
    def go():
        come(A, 114, 62, 22); come(B, 143, 73, 34); yield from me.stand(3); yield from me.go(34, run=True); keys.say('light, light: they hang on one cord'); yield from thread(me, on, A); come(C, 44, 72, 16); yield from thread(me, on, B); yield from thread(me, on, C); keys.say('light held: hauled in from both sides'); yield from taut(me, on, 11); come(G, 112, 67, 42); keys.say('heavy: down the cord, and back again'); yield from jolt(me, on, True)
        D, = mobs(c, (76, 122, 0)); come(D, 77, 74, 26); G.x = min(G.x, 116); c.go(own_blow(c, G, -1)); keys.say('its hammer comes: he leaps from under it'); N.go(None, .3, .5); yield from me.play(Key(LIFT, 5, how='both')); me.p = me.rest; yield from me.dash(X - me.x); me.x = X; me.dir = 'right'; yield from me.settle(3); keys.say('a small one, and then the big one'); yield from wait(1); yield from thread(me, on, D); yield from thread(me, on, G)
        keys.say('heavy held: they dance, then all is torn out'); G.hits = 5; yield from dance(me, on); yield from home(me, 8); yield from me.stand(8)
    return film(c, go())
def c_fight(level):
    c, me, N, F = world_c(level, 40, 62); A, B, G = foes = mobs(c, (140, 57, 0), (86, 112, 0), (236, 67, 1)); F2 = Figure(me)
    def go():
        come(A, 80, 55, 56); come(B, 98, 66, 40); come(G, 149, 67, 84); yield from me.stand(4); keys.say('light: the first corner'); yield from pegs(me, F, [(58, -24, 1, -1)]); F.pts.append((me.x + 8, me.y - 22)); keys.say('light held: he runs the line round them'); N.shutto = 0; yield from draw_run(me, F, (0, 21), (74, 0), (12, -14)); me.dir = 'left'; keys.say('heavy closes it: the land takes them down'); yield from close(me, F, foes)
        me.dir = 'right'; c.go(own_blow(c, G, -1)); keys.say('its hammer comes: he leaps from under it'); yield from me.play(Key(LIFT, 6, how='both')); me.p = me.rest; yield from me.dash(40 - me.x); me.x = 40; me.dir = 'right'; come(G, 84, 62, 40); keys.say('three corners round the big one'); T = [(q[0], 62 - me.y + q[1], *q[2:]) for q in ((14, -24, 1, -1), (84, -3, 1, 0), (16, 24, 1, 1))]
        yield from pegs(me, F2, T); keys.say('heavy held: line in line, all the way down'); c.go(rise_to(me, 62)); yield from close(me, F2, foes, 2); yield from home(me, 8); yield from me.stand(14)
    return film(c, go())
def press_(me, F, foes, j, px, kill=False):           # one step down: the land goes, all that stands on it goes with it and is squashed
    c = me.c; l = me.level; F.sink(j, px); c.jolt = max(c.jolt, 3 + (j > 0) + 2 * kill); R = F.ring(*F.rings[j][:2])
    for i in range(6): x, y = R[(i * len(R)) // 6 + 3]; d = F.depth(x, y); c.dust(x, y + d, 3, 1 if x > F.mid()[0] else -1); i % 2 and Fleck(c, ('drop', 'bolt', 'thread')[l - 1], x, y, 1, 0, U(.3, .8))
    for o in foes:
        if o.hidden or o.pit is not F: continue
        o.lift = o.vu = o.vx = o.vy = o.lv = 0; o.flash = 2; o.stunned = 60; o.sq = max(.5, o.sq - (.1 if o.big else .17)); o.hits += 1
        if kill and o.big: o.sq = .64
        if kill and (not o.big or kill > 1): o.crush(F)
def come(o, x, y, n):                                 # walks at him so that it is there in n frames, and stands
    o.way = (x, y); o.speed = max(.3, math.hypot(x - o.x, y - o.y) / n); return o
def pegs(me, F, corners, gap=0):
    for dx, dy, a, b in corners: yield from peg(me, F, dx, dy, (a, b)); yield from wait(gap)
def own_blow(c, G, way):                              # the big one's own hammer: back slowly, down at once, where he stood
    G.way = None; G.dir = 'right' if way > 0 else 'left'
    for i in range(9): G.lean = -.03 * (i + 1); yield
    for i in range(2): G.lean = (.2, .6)[i] * (1 if way > 0 else 1); yield
    X = G.x + 25 * way; t0 = c.t
    def arc(sc, t):                                   # the way its hammer came: broad at the ground, torn above
        k = t - t0
        if k > 4: return
        px = {}
        for i in range(60):
            m = i / 59; a = math.radians(lerp(-80, 12, m)); w = 7 * m ** .7 * (1 - k * .16); q = 0
            if m < k * .2: continue
            while q < w:
                x, y = math.cos(a) * (27 - q), math.sin(a) * (24 - q); q += .6
                if soft(round(x), round(y), 4) < .25 + m: px[round(x * way), round(y)] = 'W' if q < 2 and k < 2 else 's' if q < 4.5 else 'o'
        sc.put(Cell(ink(px), True), G.x, G.y + 2, lift=4, shadow=False, z=3)
    c.each.append(arc); c.thud(X, G.y + 1, 1.2); mark(c, {(a, b): 'w' if math.hypot(a, b * 2.2) + 5 * soft(a, b, 3) < 9 else 'g' for a in range(-14, 15) for b in range(-6, 7) if math.hypot(a, b * 2.2) + 6 * soft(a, b, 3) < 13}, X, G.y + 1, 36)
    for i in range(12): G.lean *= .8 if i > 4 else 1; G.lv = 0; yield
    G.lean = 0
def rise_to(me, y):
    while abs(me.y - y) > .5: me.y += .5 if y > me.y else -.5; yield
    me.y = y
SCENES = dict(arms=twice(arms), **{f'{k}_{n}': twice(globals()[f'{k}_{n}']) for k in 'abc' for n in ('light', 'heavy', 'big', 'fight')}); LEVELS = {f'{k}_{n}': v for k in 'abc' for n, v in (('big', (2,)), ('fight', (3,)))}
