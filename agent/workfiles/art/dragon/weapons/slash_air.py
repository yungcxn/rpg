# slash_air.py: what the tail's slash leaves in the air and in the turf: Cut (as many as he has ends, dark, a snow edge, fire that catches a frame late), Scar, Fin (the crescent of fire that runs on)
from lash_rig import *
def ringp(X, Y, r, a0, a1, h0=8, h1=8, n=90, r1=None): return [(X + math.cos(math.radians(lerp(a0, a1, i / n))) * lerp(r, r1 or r, i / n), Y + math.sin(math.radians(lerp(a0, a1, i / n))) * lerp(r, r1 or r, i / n) * DEEP - lerp(h0, h1, i / n)) for i in range(n + 1)]
def bow(X, Y, ang, l, bend, n=80):                  # a cut through a place in the view: its angle, its length, how far it is bowed
    a = math.radians(ang); u, v = math.cos(a), math.sin(a); o = []
    for i in range(n + 1): k = i / n * 2 - 1; d = k * l / 2; b = bend * (1 - k * k) - bend * .5; o.append((X + u * d + v * b, Y + v * d - u * b))
    return o
def even(P, step=.7):
    D = [0.]; [D.append(D[-1] + math.dist(a, b)) for a, b in zip(P, P[1:])]; n = max(4, int(D[-1] / step)); o = []; i = 1
    for j in range(n + 1):
        d = D[-1] * j / n
        while i < len(D) - 1 and D[i] < d: i += 1
        u = (d - D[i - 1]) / (D[i] - D[i - 1] or 1); o.append((lerp(P[i - 1][0], P[i][0], u), lerp(P[i - 1][1], P[i][1], u)))
    return o
SIDES = {1: ((0, 1, 1, 0, 0, 0),), 2: ((0, 1, 1, 0, 0, 0), (.36, 1, .52, 2, 2.1, -.95)), 3: ((.04, 1, 1, 0, 0, 0), (.3, .98, .56, 2, 2.5, -1.), (0, .52, .36, 3, -.9, 1.7))}      # from, to, width, frames late, how far in it begins and ends: no two alike, one crosses another
class Cut:
    """P: view px from where the blow comes to where it goes. gap: px between two, on the hollow side. until: it hangs as a hair till that says so. y: the ground under it"""
    def __init__(s, c, P, lv, y, n=None, w=5., gap=7, side=1, grow=(.42, .8, 1), hold=2, die=11, z=3.4, until=None, stay=0, hot=1., late=0, lens=False, full=.34, tip=None, burn=None):
        s.burn = burn; s.lens, s.full, s.tip, s.led = lens, full, tip, 0.
        s.c, s.lv, s.y, s.w, s.grow, s.hold, s.die, s.z, s.until, s.t0, s.seed, s.hot, s.free = c, lv, y, w, grow, hold, die, z, until, c.t + late, random.randrange(99), hot, None if until else 0; s.stay = stay; s.ways = []
        Q = even(P); m = len(Q) - 1; s.flip = side
        for u0, u1, k, wait_, of0, of1 in SIDES[n or lv]:
            o = []
            for i in range(int(u0 * m), int(min(1, u1) * m) + 1):
                a, b = Q[max(0, i - 3)], Q[min(m, i + 3)]; g = math.dist(a, b) or 1; nx, ny = -(b[1] - a[1]) / g * side, (b[0] - a[0]) / g * side; e = gap * lerp(of0, of1, min(1, max(0, (i / m - u0) / (u1 - u0)))); o.append((Q[i][0] + nx * e, Q[i][1] + ny * e, nx, ny))
            s.ways.append((o, w * k, wait_, of0))
        c.each.append(s.draw)
    def draw(s, sc, t):
        k0 = t - s.t0
        if k0 < 0: return
        if s.free is None and s.until(): s.free = k0; s.sparks(1.)
        if s.free == 0 and k0 == 1: s.sparks(.8)
        px = {}; fire = {}; gone = True
        if s.tip and s.led < 1:                     # it grows behind the ends of the tail, never before them
            x, y = s.tip(); o = s.ways[0][0]; i = min(range(len(o)), key=lambda i: math.dist(o[i][:2], (x, y))); s.led = 1. if k0 > 5 or i > len(o) * .93 and k0 else max(s.led, i / len(o) - .04)
            if s.led < .06: return
        for j, (o, w, wait_, off) in enumerate(s.ways):
            k = k0 - wait_
            if k < 0: gone = False; continue
            g = (s.led if s.tip else s.grow[k] if k < len(s.grow) else 1.); m = len(o) - 1; hung = s.free is None; a = k - len(s.grow) if not s.free else k0 - s.free - j - 1; e = 0 if hung else max(0., (a - s.hold) / s.die); b = 0 if hung else (k if not s.free else a + 2); f1 = 1.25 + .035 * s.stay
            if e < f1: gone = False
            else: continue
            W_ = w * (s.full if hung else (1 - .7 * min(1, e)) * (1.3 if s.lens and s.until and a < 3 else 1)); sd = s.seed + j * 7
            for i in range(int(m * g) + 1):
                x, y, nx, ny = o[i]; u = i / m; q = u / g; T_ = soft(i * .32, j * 9, sd); r = (W_ * (1 - abs(2 * q - 1.1) / (1.1 if q < .55 else .9)) ** .8 * (.8 + .3 * soft(i * .25, j * 3 + 1, sd + 5)) if s.lens and q < 1 else W_ * (math.sin(math.pi * min(1, q ** 1.35)) ** .75 if q < 1 else 0) * (.42 + .95 * soft(i * .2, j * 3 + 1, sd + 5))) + .3
                if u > e * 1.2 - .1 + (T_ - .5) * .5 * min(1, e * 4) and (e <= 0 or e < 1):
                    v = 0.
                    while v <= r:
                        X, Y = fl(x + nx * (v - r * .4)), fl(y + ny * (v - r * .4)); z = 'W' if v < (.9 if r > 1.1 else .5) and .05 < q < .985 else ('w' if v > r * .62 or soft(i * .16, v * 2.2, sd + 3) > .6 else 'k')
                        if hung: z = 'W' if v < (.9 if r > 1.2 else .5) and (.16 < q < .86 or not s.lens) else 'w' if v > r * .7 and r > 1.8 else 'k'
                        elif s.lens and s.until and a == 0: z = 'W'
                        elif a > s.hold + 2 and z == 'W': z = 's'
                        if z == 'W' or px.get((X, Y)) != 'W': px[X, Y] = z
                        v += .5
                if hung or b < 1 or not s.hot: continue
                on = min(1, (b - .5) / (1.4 if s.burn else 3.2)); hi = b / 3 if b < 3 else max(0, 1 - max(0, b - 5 - s.stay * .7) / (10 + s.stay * .5))
                if s.burn: hi = (0, .75, 1.)[b] if b < 3 else 1 - (b - 2) / s.burn
                if s.burn and hi <= 0: continue
                    # the fire: runs along the inner edge, stands up, is torn off
                if u > on * g or u < e * .75 - .12: continue
                n_ = int(i / 7.5); c_ = (i / 7.5 - n_) * 2 - 1; hh = (5.5, 10.5, 13.5)[s.lv - 1] * s.hot * (.3 + 1. * noise2(n_, j, sd)) * hi * (1 - abs(c_)) ** .8 * min(1, r * .55 + .3); bx, by = x + nx * r * .62, y + ny * r * .62; A, B = o[max(0, i - 3)], o[min(m, i + 3)]; gg = math.dist(A[:2], B[:2]) or 1; dx, dy = -(B[0] - A[0]) / gg * .75, -(B[1] - A[1]) / gg * .45 - .95
                    # it streams back along the cut and up
                for h in range(int(hh * 2) + 1):
                    d = h / 2; v = d / max(hh, .5); Y = by + dy * d; X = bx + dx * d + math.sin(t * .8 + n_) * v * v * 1.6
                    if v > .5 and noise2(fl(X), fl(Y) - t, sd) < v - .42: continue
                    z = 'W' if v < .12 and b < 4 and hh > 5 else 's' if v < .42 and hi > .35 else 'o' if v < .76 else 'r'; Q_ = (fl(X), fl(Y))
                    if fire.get(Q_) != 's': fire[Q_] = z
        if gone and k0 > 6: s.c.each.remove(s.draw) if s.draw in s.c.each else None; return
        fire.update(px); fire and sc.put(Cell({(x, y - fl(s.y)): v for (x, y), v in fire.items()}, True), 0, fl(s.y), shadow=False, z=s.z)
    def sparks(s, u=.8):
        for o, w, _, off in s.ways:
            for i in range((2, 4, 5)[s.lv - 1]): x, y, nx, ny = o[int((len(o) - 1) * (.25 + .7 * (i + noise2(i, s.seed)) / 6))]; b = o[-1]; a = o[max(0, len(o) - 12)]; s.c.burst('ember', x, s.y, max(2, s.y - y), 1, 1.6, math.degrees(math.atan2(b[1] - a[1], b[0] - a[0])), 50, lift=.9, life=20, g=.16, streak=2)
def Scar(c, P, lv, n=None, life=None):               # the turf cut in the same bend: in pieces, black, blades of grass lie off to its sides, it smoulders where the earth shows
    life = life or (34, 46, 62)[lv - 1]; full = life; Q = even(P); m = len(Q) - 1; t0 = c.t; sd = random.randrange(99); c.until = max(getattr(c, 'until', 0), t0 + life); K = {}
    for j, (u0, u1, k, _, of0, of1) in enumerate(SIDES[n or lv]):
        for i in range(int(u0 * m), int(min(1, u1) * m) + 1):
            u = (i / m - u0) / (u1 - u0); off = lerp(of0, of1, min(1, max(0, u))) * .8
            if soft(i * .22, j * 5, sd) < .3 + .35 * abs(u - .55): continue
            x, y = Q[i][0], Q[i][1] + off * 4.5; r = (.4 + 1.2 * math.sin(math.pi * u)) * k * min(1, (soft(i * .22, j * 5, sd) - .25 - .35 * abs(u - .55)) * 4); [K.setdefault((fl(x), fl(y + v)), (u, noise2(i // 4, j, sd))) for v in (-r, -r / 2, 0, r / 2, r)]
            if i % 6 == 0 and noise2(i, 5, sd) > .3: w = 1 if noise2(i, 6, sd) > .5 else -1; [K.setdefault((fl(x + d * .8), fl(y + w * (r + d * .7))), (u, 9)) for d in range(1, 4)]
    def d(sc, t):
        a = t - t0; life = min(full, c.over - t0 + 14) if getattr(c, 'over', None) else full      # the grass closes as the clip ends
        if a >= life: return
        o = {}
        for q, (u, z) in K.items():
            if u * 3 > a or noise2(*q, sd) < (a - life + 18) / 18: continue
            o[q] = 'g' if z == 9 else ('y' if a < 5 else 'b' if a < 12 + 26 * z * (lv - 1) * .5 and noise2(q[0], q[1] + t // 5, 3) > .35 else 'w' if a < life * .6 else 'g') if z > (.8, .6, .45)[lv - 1] else 'k' if a < 8 else 'w' if a < life * .7 else 'g'
        o and sc.flat(Cell(o, True), 0, 0)
    c.each.append(own(d))
    for i in range(3 + 3 * lv): x, y = Q[int(m * (i + .5) / (3 + 3 * lv))]; c.burst('turf', x, y, 1, 1, 1.5, noise2(i, 1, sd) * 360, 90, lift=1.8, shape='leaf', rest=16, glow=False)
def whip(c, F, L, y, z=3.8):                          # the tail's end as it runs on before its cut: two frames, in rags of its umber plates, the last rag its blade. F: u to a place, u may pass 1
    t0 = c.t; sd = random.randrange(99)
    def d(sc, t):
        k = t - t0
        if k > 1: return
        u0, u1 = ((.22, .98), (.96, 1.3))[k]; Q = even([F(lerp(u0, u1, i / 24)) for i in range(25)], .6); m = len(Q) - 1; px = {}; f = 1 if Q[-1][0] > Q[0][0] else -1
        for j, (h, w, v0, v1) in enumerate(((0, (1.9, 2.3, 2.6)[L - 1], .3, 1.), (-3.2, 1.3, .05, .62), (3., 1., .16, .74), (-5.6, .7, .34, .8))[:(2 + (L > 1) + (L > 2), 2)[k]]):      # each rag its own length and place, no two end together
            for i in range(int(v0 * m), int(v1 * m) + 1):
                v = min(1, max(0, (i / m - v0) / (v1 - v0))); a, b = Q[max(0, i - 2)], Q[min(m, i + 2)]; g = math.dist(a, b) or 1; nx, ny = -(b[1] - a[1]) / g * f, (b[0] - a[0]) / g * f; r = w * v ** .6 * min(1, (1 - v) * 4) ** .7 * (1, .7)[k]
                if soft(i * .35, j * 7 + 5 * k, sd) < .5 - .8 * v: continue
                e = -r
                while e <= r + .3: X, Y = fl(Q[i][0] + nx * (e + h)), fl(Q[i][1] + ny * (e + h)); q = ('s' if v > .55 and j == 0 else 'o' if v > .3 else 'u') if e < -r + 1 else 'w' if e < r * .45 else 'k'; px.get((X, Y)) in (None, 'k') and px.__setitem__((X, Y), q); e += .5
        px and sc.put(Cell({(a, b - fl(y)): q for (a, b), q in px.items()}, True), 0, fl(y), shadow=False, z=z)
    c.each.append(d)
def torn(c, P, L, y, w=2.6, n=3, z=3.6):               # what is seen of the tail between two cuts: a rag of it on its way, gone in n frames
    Q = even(P); m = len(Q) - 1; t0 = c.t; sd = random.randrange(99)
    def d(sc, t):
        k = t - t0
        if k >= n: return
        px = {}
        for i in range(m + 1):
            u = i / m; r = w * math.sin(math.pi * min(1, u ** .7 + .04)) * (1 - k / (n + 1))
            if u < k / n * .8 or soft(i * .3, k * 2, sd) < .3 + .2 * k: continue
            for j in range(-3, 4):
                if abs(j) <= r and noise2(i // 3, j + 9 * k, sd) > .2: px[fl(Q[i][0]), fl(Q[i][1] + j)] = 'o' if j < -r * .4 and k == 0 else 'r' if j < 0 else 'w' if abs(j) < r * .8 else 'k'
        px and sc.put(Cell({(a, b - fl(y)): v for (a, b), v in px.items()}, True), 0, fl(y), shadow=False, z=z)
    c.each.append(d)
class Fin:
    """what is left of the blow runs on over the turf: a low front of fire as wide as his breast, bowed, its foot black and torn ahead, every tongue blown back; it sinks and falls apart as it slows"""
    def __init__(s, c, x, y, lv, way=1, far=None, wide=None):
        s.c, s.x0, s.y, s.lv, s.way = c, x, y, lv, way; s.far = far or (26, 40, 54)[lv - 1]; s.wide = wide or (9, 14, 18)[lv - 1]; s.n = (11, 13, 15)[lv - 1]; s.t0 = c.t; s.seed = random.randrange(99); s.x = x; c.each.append(s.draw)
    def draw(s, sc, t):
        k = t - s.t0; L = s.n + 13
        if k > L: return
        u = min(1, k / s.n); s.x = s.x0 + s.way * s.far * (1 - (1 - u) ** 1.7); fade = max(0, (k - s.n) / 13); up = min(1, .45 + .3 * k) * (1 - .75 * fade); go = 1 - u
        for j in range(-s.wide, s.wide + 1):
            v = j / s.wide; g = noise2(j // 3, 1, s.seed); g2 = soft(j * .45, k * .55, s.seed)
            if g2 < fade * 1.1 - .15: continue
            x0 = -v * v * s.wide * .32 + 5 * (g - .5) + 2 * soft(j * .8, k * .3, 7); y0 = j * DEEP; c_ = ((j + 90) % 5 - 2) / 2.6; h = (7, 11, 14)[s.lv - 1] * (.35 + 1.1 * noise2((j + 90) // 5, k // 3, s.seed)) * (1 - abs(c_)) ** .6 * (1 - .45 * v * v) * up; back_ = (13, 21, 27)[s.lv - 1] * (.45 + .55 * go) * (.4 + .9 * g2) * up; px = {}
            for q in range(0, int(back_ * 1.6) + 1):
                e = q / (back_ * 1.6 or 1); X = x0 - back_ * e; top = h * math.sin(math.pi * min(1, .3 + e * .75)) ** .9 + 3 * e * go
                for w in range(int(top) + 1):
                    if e > .35 and noise2(fl(X), w - k, s.seed) < e * 1.15 - .3 or w and w > top * .55 and noise2(fl(X + w), w + k, 3) < .4: continue
                    hot = e + w / (h + 3) * .45; px[fl(X - w * .55), fl(-w)] = 'W' if hot < .16 and fade < .2 else 's' if hot < .42 else 'o' if hot < .78 else 'r'
            for q in range(3 if g > .7 else 2 if g > .2 else 1): px[fl(x0) + q, 0] = 'k'
            if h > 3 and g > .25: px[fl(x0) + 1, -1] = 'k'; px[fl(x0), -2 if h > 5 else -1] = 'w'
            if (j + 90) % 5 < 3 and g > .45 and k < s.n: px[fl(x0) + (3 if g > .7 else 2), 0] = 'W'
            sc.put(Cell({(a * s.way, b): z for (a, b), z in px.items()}, True), fl(s.x), fl(s.y + y0), shadow=False, z=2)
        if k < s.n:
            if k % 2 == 0: Scar(s.c, [(s.x - s.way * (s.far * .14 + 4), s.y + 3 * noise2(k, 3) - 1), (s.x - 3 * s.way, s.y + 3 * noise2(k, 4) - 1)], s.lv, 1, 40)
            if k % 3 == 0: s.c.lit(s.x + 4 * s.way, s.y, 26)
            s.c.burst('ember', s.x - 6 * s.way, s.y, 5, 1 + s.lv // 2, 1.5, 180 if s.way > 0 else 0, 60, lift=1.4, life=17, streak=2)
