# bridgebreaker.py: the Bridgebreaker, three sets: a End Over End, b The Bridge Holds, c The Lever (agent/plans/weapons.txt)
# the beam is a thing of its own on the stage (Span): it stands on a point of the ground or hangs in his hand, bends, falls, rings
from arms import *
import keys
from show import Piece
LEN = (38, 42, 46)                                      # px end to end, by level
HALF = (4, 6.5, 8)
def girder(w, v, L):                                    # level 1: a riveted I beam, rust at its seams, one end torn
    if w < 0 or w > L - (2.5 if -1.5 < v < 2.5 else 0) - 1.6 * noise2(int(v), 3): return
    h = 5 if w < 2.6 else 4
    if abs(v) > h: return
    if w < 2.6: return 'Y' if v < 0 else 'b'
    rust = soft(int(w) * .7 + 11, int(v) * 1.2, 4) > .66
    if abs(v) > 2.4: return 'u' if rust and v > 0 else 'L' if v * 1 < 0 else 'D'
    if int(w) % 7 in (4,) and 1 < abs(v) < 2.2: return 's'
    return 'o' if rust and noise2(int(w), int(v), 7) > .55 else 'u' if rust else 'b' if v < 1.4 else 'n'
def truss(w, v, L):                                     # level 2: a lattice, the meadow seen through it
    H = 6.5; end = L - 2 * noise2(int(v), 5)
    if w < 0 or w > end or abs(v) > H: return
    if abs(v) > 4.3: return 'L' if v < 0 else 'D' if v > 5.4 else 'y'
    if w < 2 or (w > L - 4 and v < 1): return 'y'
    p = 13; q = (w - 2) % p; d = 4.3 * (1 - abs(q / p * 2 - 1) * 2)                       # the brace, up and down between the chords
    if abs(v - d) < 1.15: return 'W' if v < d else 'b'
    n = min(q, p - q); m = abs(q - p / 2)
    if (n < 1.6 and v < -2.8) or (m < 1.6 and v > 2.8): return 's' if (n < .9 or m < .9) else 'b'
    return '#'
def deck(w, v, L):                                      # level 3: a piece of road bridge: red hand rail, posts, the kerb, sky blue side, its arch
    torn = L - 3 * noise2(int(v), 9) - (4 if v < -3 else 0)
    if w < 0 or w > torn:
        return 'u' if L >= w > 0 and int(v) in (-1, 2) else None
    if v < -8: return
    if v < -6.4: return 'r' if v < -7.2 or int(w) % 9 else 'u'
    if v < -2.6: return 'W' if (w - 1) % 8 < 1.7 else '#'
    if v < -1: return 's' if w % 9 < 5 else 'W'
    arch = 2.2 + 5.6 * abs(2 * w / L - 1) ** 2.2
    if v > arch: return
    if v > arch - 1.5: return 'D'
    if soft(int(w) + 5, int(v) * 2 + 3, 8) > .74: return 'u'
    if v < .4: return 'b'
    return 'W' if int(w) % 8 == 3 and 1 < v < 2.2 else 'y'
SKIN = (girder, truss, deck)
def beam(l, ang, slide=0, rev=False, rail=1, bow=0, ess=0, whip=0):      # px round the pivot; ang in true screen degrees; bow, ess, whip: bent once, twice, the tip left behind
    L, fn = LEN[l - 1], SKIN[l - 1]; a = math.radians(ang); lit = 1 if math.cos(a) >= -.02 else -1
    def f(u, v):
        w = u + slide
        if w < -4 or w > L + 4: return
        k = w / L; v -= bow * math.sin(math.pi * max(0, min(1, k))) + ess * math.sin(math.tau * k) + whip * k * k
        c = fn(L - w if rev else w, v * rail, L)
        if c in ('L', 'D', 'Y'): up = v * lit < 0; return {'L': 'y' if l == 1 else 'W', 'Y': 'W', 'D': 'b'}['L' if up else 'D'] if c != 'Y' else ('W' if up else 'y')
        return c
    px = ink(shape(f, ang, (max(L - slide, slide) + 4, 14))); return {q: c for q, c in px.items() if c != '#'}
class Span:
    """the beam. x, y, up: its pivot on the ground and its height; ang: 0 ahead, -90 up, as he looks (f); slide: px of it behind the pivot"""
    def __init__(s, c, h, level):
        s.c, s.h, s.l, s.L = c, h, level, LEN[level - 1]; s.x, s.y, s.up, s.ang, s.f = h.x, h.y, 0, -90, 1; s.on = False; s.rev = False; s.flip = 1; s.slide = 0; s.bow = s.ess = s.whip = 0; s.hand = False; s.z = .7; s.ring = 0; s.ringt = 0
        s.tail = Chain(4 if level < 3 else 3, 2.2, .5); s.shake = 0; s.fan = None; c.acts.insert(0, s); s.solid = False
    @property
    def true(s): return s.ang if s.f > 0 else 180 - s.ang
    def at(s, r):                                       # a point of it, r px from the pivot: x, y, height
        a = math.radians(s.true); return s.x + math.cos(a) * r, s.y, s.up - math.sin(a) * r
    def grab(s): s.hand = True; s.on = True; s.f = s.h.f
    def plant(s, dx=8, up=0): s.hand = False; s.x, s.y, s.up, s.slide = s.h.x + dx * s.f, s.h.y + 1, up, 0
    def tick(s):
        if s.hand: q = s.h.hand(); s.x, s.y, s.up = s.h.x + q[0], s.h.y, -q[1] + s.h.lift
        if s.ring > .2: s.ringt += 1; s.ess = s.ring * math.sin(s.ringt * 1.9); s.ring *= .84
        else: s.ess = 0 if s.ringt else s.ess; s.ringt = 0
        if s.on:
            r = (s.L - 4 if not s.rev else 4) - s.slide; x, y, u = s.at(r); s.tail.tick(x, y - u, s.c.t, floor=s.y)
            if s.c.t % (7, 9, 6)[s.l - 1] == 0: shed(s.c, s.l, *s.at(random.uniform(4, s.L - s.slide - 3)), 1, 0, 0)
    def ringing(s, k): s.ring, s.ringt = k, 1
    def draw(s, sc):
        if not s.on: return
        a = math.radians(s.true); j = (s.c.t % 2) * s.shake; k = math.cos(a) * s.L; b = -math.cos(a) * s.slide
        sc.flat(Cell({(round(b + k * i / 40), y): 'g' for i in range(41) for y in (0, 1, 2)}), s.x, s.y + 1)
        px = beam(s.l, s.true, s.slide, s.rev, s.f * s.flip, s.bow * s.f, s.ess * s.f, s.whip * s.f)
        sc.put(Cell(px), s.x + j, s.y, lift=s.up, shadow=False, z=s.z)
        if s.tail.p:                                    # what hangs on it: a chain stub, a loose cable, the warning lamp
            X, Y = round(s.x), round(s.y - s.up)
            if s.l == 1: q = s.tail.px(X, Y, lambda k: 1.6, lambda k, c: 'o' if int(k * 9) % 2 else 'u')
            elif s.l == 2: q = s.tail.px(X, Y, lambda k: 1 if k < .8 else 2.4, lambda k, c: 's' if k > .8 else 'u')
            else:
                q = s.tail.px(X, Y, lambda k: 1, lambda k, c: 'n'); e = s.tail.p[-1]; on = s.c.t % 16 < 8; m = round(e[0]) - X, round(e[1]) - Y
                q.update({(m[0] + a, m[1] + b): ('W' if on and a < 1 and b < 1 else 'o' if on else 'r') for a in (-1, 0, 1) for b in (-1, 0, 1, 2)})
            sc.put(Cell(ink(q), s.l == 3), s.x + j, s.y, lift=s.up, shadow=False, z=s.z + .01)
STUFF = (('oouuw', 'flake', 'ssuu', 'dot'), ('WWyyb', 'shard', 'lggw', 'leaf'), ('yyybb', 'leaf', 'rrWW', 'chip'))
def shed(c, l, x, y, up, n=6, power=1.6, lift=1.4, way=None, wide=360):      # what it loses: rust and rivets; steel scale and sod; paint and road
    a, b, d, e = STUFF[l - 1]; c.burst(a, x, y, up, max(1, round(n * .65)), power, way, wide, lift=lift, shape=b, streak=0, rest=14, life=26, g=.2)
    if n > 1: c.burst(d, x, y, up, max(1, round(n * .35)), power * 1.2, way, wide, lift=lift * 1.2, shape=e, streak=0, rest=22, life=26)
class Rig:
    """him and the beam in one timeline"""
    def __init__(s, c, x, y, level, ground=None): s.c, s.l = c, level; s.h = Hero(c, x, y, level); s.b = Span(c, s.h, level); s.L = LEN[level - 1]
    def beat(s, clip, i, n, ang=None, how='both', go=0, side=0, lift=None, bow=None, whip=None, slide=None, pos=None, hand=(0, 0), aim=None, each=None, at=None):
        h, b = s.h, s.b; h.act, h.i, h.own, h.shift = clip, i, at, hand; h.held = False; o = (h.x, h.y, h.lift, b.ang, b.bow, b.whip, b.slide, b.x, b.y, b.up)
        for k in range(n):
            t = EASE[how]((k + 1) / n); h.x, h.y = o[0] + go * t * h.f, o[1] + side * t
            if lift is not None: h.lift = lerp(o[2], lift, t)
            for name, v, q in (('ang', ang, 3), ('bow', bow, 4), ('whip', whip, 5), ('slide', slide, 6)):
                if v is not None: setattr(b, name, lerp(o[q], v, t))
            if pos: b.x, b.y, b.up = (lerp(o[7 + j], pos[j], t) for j in range(3))
            if each: each(k)
            yield
    def away(s): s.h.lift = 0; s.b.on = False; s.b.hand = False; s.b.bow = s.b.whip = s.b.ring = 0; s.b.shake = 0; s.b.rev, s.b.flip = False, 1; s.h.act, s.h.i, s.h.own, s.h.shift = 'idle', 0, None, (0, 0); yield
def later(c, n, fn): t0 = c.t; c.each.append(lambda sc, t: fn() if t == t0 + n else None)
# what a blow leaves: all of it drawn round a point of the ground, a along the beam, mirrored by f
def lay(c, px, x, y, life=62, seed=3):                  # a mark in the ground: it closes from its rim, grain by grain
    t0 = c.t; x, y = round(x), round(y)
    def d(sc, t):
        k = (t - t0) / life
        if k < 1: sc.flat(Cell(px if k < .55 else {q: v for q, v in px.items() if noise2(*q, seed) > (k - .55) / .45}), x, y)
    c.each.insert(0, d)
def trench(c, l, x, y, L, f, k=1, life=62):             # 1 a straight dent with its lips, 2 the lattice printed, grass left in its windows, 3 broken road, cracks run off it
    px = {}; W = (3, 4.4, 5)[l - 1] * k
    for a in range(-1, round(L) + 1):
        e = min(1, (a + 2) / 4, (L - a + 1) / 4); w = W * (.75 + .5 * soft(a, 3, 9)) * e
        for b in range(-9, 10):
            d = abs(b) / max(.3, w); g = a * f, b
            if d > 1.5: continue
            if d > 1: px[g] = 'g' if l < 3 else 'u' if soft(a, b, 2) > .5 else 'g'
            elif l == 2 and d < .62 and abs(b - (W * .62) * (1 - abs(((a % 13) / 13) * 2 - 1) * 2)) > 1.3: px[g] = 'l' if noise2(a, b) > .3 else 'g'
            elif l == 3: px[g] = 'k' if noise2(a // 5, b // 3, 4) > .82 or d > .85 and b < 0 else 'b' if soft(a, b * 2, 5) > .62 else 'n'
            else: px[g] = 'k' if b < -w * .45 else 'w' if b < w * .5 else 'u'
        if l == 1 and a % 6 == 2 and e == 1: px[a * f, 0] = 'k'
    if l == 3:
        for i in range(round(L / 9)):
            a, s = 5 + i * 9, -1 if i % 2 else 1; b = W * s
            for q in range(round(7 * k + 5 * noise2(i, 2))): px[round(a) * f, round(b)] = 'k'; px.setdefault((round(a) * f, round(b) + 1), 'n' if q < 5 else 'g'); b += s * (.3 + .6 * noise2(i, q)); a += 1.2 - noise2(q, i) * .8
    lay(c, px, x, y + 1, life)
def press(c, l, x, y, L, f, k=1):                       # the air the beam presses out: a low torn curtain of dust on both sides, as under a dropped book
    t0 = c.t; n = round(9 + 3 * k); r = ('suuw', 'lguw', 'yuuw')[l - 1]
    def d(sc, t):
        q = (t - t0) / n
        if q >= 1: return
        for s in (-1, 1):
            px = {}; off = (4 + 15 * k * (1 - (1 - q) ** 2)) * s - (5 + 3 * l if s < 0 else 0)
            for a in range(-4, round(L) + 5):
                h = 9 * k * (1 - q) ** .7 * (.35 + soft(a, t0 + s, 6)) * min(1, (a + 5) / 9, (L + 5 - a) / 9); o = off * (.75 + .4 * soft(a + 30, s, 8)) * .7
                if soft(a + 7, (t - t0) // 2 + s, 3) < q * 1.1 - .28: continue
                for z in range(round(h)): px[a * f, round(o) - z] = r[min(3, int((h - z) / max(1, h) * 2.4 + q * 1.8))]
                if h > 1.5: px[a * f, round(o) + 1] = r[3]
            sc.put(Cell(px), x, y, shadow=False, z=off * .7)
    c.each.append(d)
def rows(c, x, y, L, f, k=1, life=30):                  # level 2: earth pressed up through the lattice, wedge by wedge, turf on the near side
    n = round(L / 10); t0 = c.t
    def d(sc, t):
        for i in range(n):
            q = t - t0 - i * .6
            if not 0 <= q < life: continue
            up = min(1.12, .45 + q * .4) if q < 2 else 1 if q < life - 6 else (life - q) / 6; H = (13 + 5 * noise2(i, 4)) * k * up; lean = (1.5 if i % 2 else -2) * f; px = {}
            for z in range(round(H)):
                e = 5.6 * (1 - z / H) + .4
                for a in range(-6, 7):
                    if abs(a) > e: continue
                    side = a * f; px[round(a + lean * z / H), -z] = ('l' if noise2(a, z, i) > .3 else 'g') if side < -e + 2.4 else 'g' if side < -e + 3.4 else 'w' if side > e * .35 or noise2(a // 2, z // 2, i + 5) > .72 else 'u'
            if up >= 1 and i % 2: px[round(lean * .5) + 2 * f, -round(H * .35)] = 'y'; px[round(lean * .5) + 3 * f, -round(H * .35)] = 'b'
            sc.put(Cell(ink(px)), x + (6 + i * 10) * f, y + (5 if i % 2 else -3), shadow=False, z=.2)
    c.each.append(d); 
    for i in range(n): later(c, round(i * .6), lambda i=i: shed(c, 2, x + (6 + i * 10) * f, y, 8, 3, 1.4, 1.8))
def block(W, T, D, ang, skin, f=1, seed=1):              # a slab hinged at 0,0 and tipped by ang: its top D deep, its side T thick. skin turf, stone, road
    a = math.radians(ang); u0, u1 = math.cos(a), math.sin(a); px = {}; n = round(W * 2)
    for j in range(round(D), -1, -1):
        for i in range(n + 1):
            u = i / 2
            if u > W - 2 * noise2(j // 2, seed): continue
            p = round(u * u0) * f, round(-u * u1) - j
            if skin == 'turf': v = 'l' if noise2(int(u), j, seed) > .28 else 'g'
            elif skin == 'stone': v = 'n' if int(u) % 11 == 0 or j == round(D / 2) else 'y' if noise2(int(u) // 3, j // 2, seed) > .6 else 'b'
            else: v = 's' if skin == 'road' and abs(j - D / 2) < 1.1 and u % 13 < 8 else 'W' if j >= D - .5 else 'b' if noise2(int(u) // 2, j // 2, seed) > .84 else 'n'
            px[p] = v
    for m in range(round(T * 2)):
        for i in range(n + 1):
            u, q = i / 2, m / 2
            if q > T * (.6 + .55 * soft(int(u), seed, 3)) or u > W - 2.5 * noise2(int(q), seed + 1): continue
            v = ('g' if skin == 'turf' else 'y') if q < 1.6 else 'y' if noise2(int(u) // 3, int(q) // 2, seed + 2) > .86 else 'w' if noise2(int(u) // 2, int(q) // 2, seed) > .55 or q > T * .7 else 'u'
            px[round(u * u0 + q * u1) * f, round(-u * u1 + q * u0)] = v
    return ink(px)
def slabs(c, x, y, L, f, k=1, life=38):                  # level 3: plates of the old road tip up on both sides of the break, great ones behind, stumps before
    t0 = c.t; n = max(2, round(L / 21)); S = []
    for i in range(n): S.append((4 + i * 21 + 5 * noise2(i, 3), -4, (17 + 9 * noise2(i, 5)) * k, 38 + 34 * noise2(i, 6), 9, i)); S.append((13 + i * 21 + 6 * noise2(i, 13), 10, (8 + 6 * noise2(i, 15)) * k, 24 + 30 * noise2(i, 16), 5, i + 50))
    def d(sc, t):
        for a, side, w, ang, D, i in S:
            q = t - t0 - a / 22
            if not 0 <= q < life: continue
            g = ang * (min(1.15, .4 + .4 * q) if q < 2 else 1 + .06 * math.sin(q * 1.4) * max(0, 1 - q / 9) if q < life - 5 else (life - q) / 5)
            sc.put(Cell(block(w, 5, D, g, 'road' if i % 2 == 0 and i < 50 else 'tar', f, i)), x + a * f, y + side, lift=-1, shadow=False, z=0)
    c.each.append(d)
    for i in range(round(L / 15)): later(c, i * 15 // 22, lambda i=i: shed(c, 3, x + (8 + i * 15) * f, y, 8, 4, 1.8, 2))
def lips(c, x, y, L, f, k=1, life=34):                   # level 1: the turf torn open along the girder and rolled back on both sides
    t0 = c.t
    def d(sc, t):
        q = t - t0
        if q >= life: return
        up = min(1.15, .5 + .35 * q) if q < 2 else 1 if q < life - 7 else (life - q) / 7
        for s in (-1, 1):
            px = {}
            for a in range(-3, round(L) + 5):
                e = min(1, (a + 4) / 9, (L + 5 - a) / 9); h = round((4 + 9 * soft(a * .55 + 20, s * 9, 3)) * k * up * e * (1 if s < 0 else .7)); cut_ = noise2(a // 7, s, 6) > .84
                for z in range(-1, 0 if cut_ else h): px[a * f, -z] = ('l' if noise2(a, z, 2) > .35 else 'g') if z >= h - 3 else 'k' if z == h - 4 and noise2(a // 2, 3) > .5 else 'w' if z < h * .35 or noise2(a // 2, z, 4) > .6 else 'u'
            sc.put(Cell({q: v for q, v in ink(px).items() if q[1] < 1}), x, y + (-5 if s < 0 else 9), shadow=False, z=0)
    c.each.append(d)
def wave(c, l, x, y, f, L, high, life=30):               # the ground itself rears up from the blow on: 1 a hump of turf, 2 paving that stays askew, 3 the old deck, rail and all
    t0 = c.t; skin = ('turf', 'stone', 'road')[l - 1]
    def prof(a, t):
        q = t - a / 14
        if q < 0 or q > life: return 0
        up = min(1.1, .35 + q * .38) if q < 2 else 1 if q < life - 6 else max(0, (life - q) / 6); g = a / L; return high * up * (math.sin(math.pi * min(1, g * 1.02)) ** .7) * (.72 + .28 * math.cos(g * math.tau * (1, 1.5, 2)[l - 1] + .4)) * (1 if l != 2 else .75 + .5 * noise2(a // 9, 3))
    def d(sc, t):
        t -= t0
        if t > life + L / 14: return
        px = {}; rail = {}
        for a in range(round(L)):
            h = prof(a, t)
            if h < 1: continue
            top = round(h); D = 6 if l > 1 else 4
            for z in range(top + 1): px[a, -z] = 'u' if noise2(a // 2, z // 2, 4) > .42 and z > 2 else 'y' if noise2(a // 3, z // 2, 9) > .9 else 'w'
            for j in range(D): px[a, -top - j] = {1: 'l' if noise2(a, j) > .3 else 'g', 2: 'n' if a % 9 == 0 or j == 3 else 'y' if noise2(a // 9, j // 3) > .5 else 'b', 3: 's' if j in (2, 3) and a % 14 < 8 else 'n'}[l]
            px[a, -top + 1] = px[a, -top + 2] = 'g' if l == 1 else 'y' if l == 3 and a % 2 else 'b'
            if l == 3:
                for j in range(1, 8):
                    if a % 8 < 2 or j == 7: rail[a, -top - D - j + 1] = 'r' if j == 7 else 'W'
        for q, v in rail.items(): px.setdefault(q, v)
        if l == 3: px = {**{q: 'r' for q in ()}, **px}
        sc.put(Cell({(a * f, b): v for (a, b), v in ink(px).items()}), x, y, shadow=False, z=.3)
    c.each.append(d)
    for i in range(round(L / 14)): later(c, i, lambda i=i: (shed(c, l, x + (6 + i * 14) * f, y, high * .7, 4, 1.7, 2.1), c.burst('dirt', x + i * 14 * f, y, 3, 4, 1.5, lift=2, shape='chip', rest=20, glow=False)))
class Fan:                                               # the way of a blow, made of the beam. fall: plates with rivet rows, straight edged; band: the loved riveted band, bent twice; lever: the beam fanned from a point
    def __init__(s, c, b, kind='fall', n=5, thick=1, base=7): s.c, s.b, s.kind, s.n, s.thick, s.base = c, b, kind, n, thick, base; s.a = [b.true]; s.p = [(b.x, b.y, b.up)]; s.over = None; s.z = -.05; s.seen = []; c.each.append(s.draw)
    def step(s): s.a.append(s.b.true); s.p.append((s.b.x, s.b.y, s.b.up))
    def end(s): s.over = s.c.t if s.over is None else s.over
    def draw(s, sc, t):
        if s.over is None: s.step()
        age = 0 if s.over is None else t - s.over
        if age > s.n: return
        a0, a1 = s.a[0], s.a[-1]; span = a1 - a0
        if abs(span) < 3: return
        l, L = s.b.l, s.b.L; x, y, up = s.p[-1]; px = {}; R = L + 2; cut_ = age / (s.n + 1)
        for u in range(-R - 4, R + 5):
            for v in range(-R - 4, R + 5):
                r = math.hypot(u, v)
                if r < s.base or r > R + 3: continue
                an = math.degrees(math.atan2(v, u)); k = ((an - a0) % 360) / span if span > 0 else ((a0 - an) % 360) / -span
                if not 0 <= k <= 1: continue
                c = getattr(s, s.kind)(k, r, L, l, cut_, abs(span), u, v)
                if c: px[u, v] = c
        px = {q: v for q, v in ink(px).items() if v != '#'}; sc.put(Cell(px, True), x, s.b.h.y, lift=up + s.b.h.y - y, shadow=False, z=s.z)
    def fall(s, k, r, L, l, cut_, span, u, v):
        n = max(2, round(span / 17)); q = k * n; i = min(n - 1, int(q)); m = abs(q - i - .5) * 2; rim = L * (1 - .055 * (1 - m ** 2)); old = i / n
        if r > rim or k < cut_ * 1.25 + .1 * soft(u, v, 4) or soft(u + 9, v, 7) < cut_ * .5: return
        edge = (q - i) * r * math.radians(span / n)      # px from the plate's older side
        if l == 1:
            if edge < 1.2: return 'n'
            if r > rim - 2.2: return 'W' if old > .4 else 'y'
            if int(r) % 7 < 2 and 2.5 < edge < 4.6: return 's' if old > .3 else 'u'
            return 'y' if old > .72 and edge > 5 else 'b' if old > .22 else 'n'
        if l == 2:
            if edge < 1.5 or r > rim - 1.8: return 'W' if old > .35 else 'y'
            w = r * math.radians(span / n); d = w * abs((r % 13) / 13 * 2 - 1)
            return 'y' if abs(edge - d) < 1 and w > 5 else '#'
        if r > rim - 1.8: return 'r' if old > .3 else 'u'
        if r > rim - 6: return 'W' if m > .72 or old > .8 and r > rim - 3.4 else '#'
        if edge < 1.2: return 'b'
        if abs(edge - 4) < 1.1 and r % 10 < 6: return 's'
        return 'W' if old > .82 else 'y' if old > .4 else 'b'
    def band(s, k, r, L, l, cut_, span, u, v):
        T = (4.5, 6, 6.5)[l - 1] * s.thick; mid = L * .86 + (s.thick - .4) * 5 * math.sin((k * 1.25 - .1) * math.tau); w = T * (.2 + .8 * math.sin(math.pi * min(1, k * .62 + .06))) * (1 - .5 * cut_); d = r - mid
        if abs(d) > w or k < cut_ * 1.15 + .08 * soft(u, v, 4): return
        e = w - abs(d); arc = k * span / 57.3 * mid
        if l == 1: return ('W' if k > .45 else 'y') if d > 0 and e < 1.8 else 'n' if e < 1.3 or k < .16 else 's' if abs(d) < .9 and arc % 9 < 2 + 4 * s.thick * (s.thick > .8) else 'b' if d > -w * .3 else 'n'
        if l == 2: return ('W' if d > 0 or k > .7 else 'y') if e < 2 else ('W' if k > .5 else 'y') if abs(d - (w - 2) * (1 - abs((arc % 13) / 13 * 2 - 1) * 2)) < 1.1 else '#'
        if d > w - 4.2 and s.thick > .8: return 'r' if e < 1.7 else 'W' if arc % 8 < 2 else '#'
        return 'W' if e < 1.4 and d > 0 else 's' if abs(d + 1) < 1 and arc % 12 < 7 else 'n' if e < 1.3 or k < .14 else 'y' if k > .3 else 'b'
    def lever(s, k, r, L, l, cut_, span, u, v):
        n = 4; q = k * (n - .01); i = int(q); wide = r * math.radians(span / n); e = (q - i) * wide; T = (3.4, 5, 5.5)[l - 1] * (.55 + .15 * i)
        if r > L - i % 2 * 2 or i / n < cut_ * 1.1: return
        if e > T: return ('u' if soft(u, v, 5) > .74 + cut_ * .3 else None) if i > 0 else None
        if l == 1: return 'n' if e < 1 else 's' if int(r) % 7 == 3 and 1.6 < e < 2.8 and i > 1 else 'W' if e > T - 1 and i > 1 else 'b' if i else 'n'
        if l == 2: return 'W' if (e < 1.2 or e > T - 1.2) and i > 1 else 'y' if e < 1.2 or e > T - 1.2 else 'y' if int(r) % 6 < 2 else '#'
        return 'r' if e > T - 1.2 and i else 's' if abs(e - T * .45) < .8 and int(r) % 9 < 5 else 'y' if i else 'b'
def arms(level):
    c = Field2(); r = Rig(c, 34, 66, level); h, b = r.h, r.b
    def carry(n, clip, v):
        b.on = True; b.f = h.f
        for k in range(n):
            h.act = clip; h.i = (h.t // 10 % 2 if clip == 'idle' else k // (3 if v < 3 else 2) % 6); h.x += v * h.f; bob = (0, 1, 1, 0, 1, 1)[h.i] if clip != 'idle' else 0
            b.hand = False; b.x, b.y, b.up = h.x + 2 * h.f, h.y, 12 - bob; b.slide = r.L * .62; b.z = .35; b.ang = -18 + bob * 1.5 + math.sin(h.t * .11) * 1.5
            b.ess = (.6 * math.sin(k * 1.1) if clip != 'idle' else 0); yield
    def go():
        keys.say('CARRIED, IF HE MAY'); yield from carry(20, 'idle', 0); keys.stick(1); yield from carry(24, 'move', 1.4); yield from carry(18, 'run', 3); keys.stick(); shed(c, level, *b.at(8), 5, .8, .6); yield from carry(27, 'idle', 0)
    return c.film(go(), n=90)
# set a: End Over End
def gone(c, foe, way=0, power=1.7):                     # broken for good: few big lumps thrown clear, no ball of smoke
    if foe.hidden: return
    foe.stunned = 0; shatter(c, foe, 7 if not foe.big else 11, power, None, 2.1, 12, 3, way); c.burst('steel', foe.x, foe.y, foe.high, 5, 2.2, lift=2.2, shape='shard', rest=10, streak=0, life=22); c.burst('spark', foe.x, foe.y, foe.high, 7, 2.6, lift=1.2, life=12)
def flat(c, foe, n, k=1):                               # under the beam: pressed flat, till it is thrown or the time is up
    foe.hit(0, 0, 0, n + 6, cut=None, size=k); foe.under = c.t + n; low = .75 if foe.big else .34
    def g():
        for q in (low, low, low * 1.15): foe.sq = q; yield
        while c.t < foe.under: foe.sq = low * 1.1; yield
        foe.sq = .8; yield; foe.sq = 1
    c.go(g())
def under(r, more=0, dy=12): return [f for f in r.c.foes if not f.hidden and -6 <= (f.x - r.b.x) * r.h.f <= r.L + more and abs(f.y - r.b.y) <= dy and f.lift < 14]
def landed(r, k=1, press_=1, n=16):
    c, b, l = r.c, r.b, r.l; f = r.h.f; b.ang = 0; b.up = HALF[l - 1] - 1; c.jolt = round((2, 3, 4)[l - 1] * k); press(c, l, b.x, b.y, r.L, f, (.65, .85, 1.1)[l - 1] * press_); trench(c, l, b.x, b.y, r.L, f, .9 * k)
    for q in (.2, .55, .92): shed(c, l, b.x + r.L * q * f, b.y, 5, round((4, 6, 8)[l - 1] * k), 1.5, 1.7)
    hit = under(r, 5); [flat(c, g, n, k) for g in hit]; c.stop = max(c.stop, 1 if hit else 0); b.ringing((.8, 1.3, 1.5)[l - 1] * k); return hit
def shoulder(r, n=4, up=3):                             # out of nothing over his shoulder, then stood on its end before him
    h, b = r.h, r.b; b.f = h.f; b.on = True; b.hand = False; b.z = .35; b.rev, b.flip, b.slide = False, 1, 0; b.x, b.y, b.up, b.ang = h.x - 4 * h.f, h.y, 9, -152; h.c.dust(h.x, h.y, 3, h.f)
    yield from r.beat('cleave', 0, n, ang=-122, how='both', pos=(h.x - 1 * h.f, h.y, 11))
    yield from r.beat('boulderhead_drop', 0, up, ang=-97, how='out', pos=(h.x + 10 * h.f, h.y + 1, 0))
def fall(r, n=5, clip='thrust', k=1, body=None, press_=1, more=0, drop=0):     # it goes over by itself, slow, then all at once
    b = r.b; fan = None
    def each(q):
        nonlocal fan
        if q == n - 3: fan = Fan(r.c, b, 'fall', 4, base=5); fan.a = [b.true]
        if body: body((q + 1) / n)
    yield from r.beat(clip, 1, n, ang=0, how='hang' if n < 6 else 'into', each=each, pos=(b.x + drop * r.h.f, b.y, HALF[r.l - 1] - 1)); fan.end(); return landed(r, k, press_)
def hoist(r, n=8, side=0, hang=0, throw=True):          # under its near end, up and along it hand over hand, till it stands on the far one
    c, h, b, L = r.c, r.h, r.b, r.L; f = h.f; h.lift = 0
    for g in under(r, 6):
        g.under = 0
        if throw and not g.big: g.hit(1.9 * f, 0, 4.6, 26, spin=24 * f)
        elif g.big: g.hit(3 * f, 0, 0, 14)
    P = b.x + L * f; yield from r.beat('cleave', 1, 2, go=(b.x - 9 * f - h.x) * f, how='out'); b.shake = 1; yield from r.beat('cleave', 2, 2); b.shake = 0
    b.x, b.rev, b.flip, b.up = P, not b.rev, -b.flip, 1; b.ang = -180; x0 = h.x; x1 = P - 11 * f; shed(c, r.l, x0 + 6 * f, h.y, 4, 5, 1, 1.6)
    for k in range(n):
        t = (k + 1) / n; t = t * .6 + EASE['both'](t) * .4; h.act, h.i, h.own = 'carry', k % 6, None; h.x = lerp(x0, x1, t); hh = lerp(9, 24, min(1, t * 1.5)); b.ang = -180 + math.degrees(math.atan2(hh, abs(P - h.x) - 3)); b.up = 1
        if k % 3 == 0: c.dust(h.x - 4 * f, h.y, 3, f); shed(c, r.l, *b.at(L * .6), 2, .5, .4)
        yield
    yield from r.beat('shove_stab', 1, 3, ang=-96, how='out', go=2)
    if side: yield from r.beat('thrust', 0, 8, ang=-90, side=side, pos=(b.x, b.y + side, 0), how='both')
    if hang: yield from sway(r, hang)
def sway(r, n):                                         # it stands on its end and cannot make up its mind
    b = r.b; a = b.ang
    for k in range(n): r.h.act, r.h.i = 'boulderhead_drop', 0; b.ang = lerp(a, -93 + 4 * math.sin(k * .8), min(1, k / 3)); shed(r.c, r.l, *b.at(r.L * .9), 1, .3, 0) if k % 2 else None; yield
def boots(r):                                           # he goes up with it and comes down on it with both of them
    h, b = r.h, r.b; x0 = h.x
    def body(t): h.act, h.i = 'boulderhead_drop', 0; h.x = x0 + (11 + r.L * .5) * t * h.f; h.lift = 24 * math.sin(math.pi * t ** .8 * .84); h.z = 1
    return body
def ridden(r, n=9):
    h, b = r.h, r.b; top = 2 * HALF[r.l - 1] - 2; h.act = 'cleave'; c = r.c; press(c, r.l, b.x, b.y, r.L, h.f, .5); k = (1, 1.4, 1.8)[r.l - 1]
    for q in range(n):
        up = k * 3 * abs(math.sin(q * 1.05)) * .72 ** q if q else 0; b.up = HALF[r.l - 1] - 1 + up; h.lift = top + up + (1 if q in (1, 2) else 0); h.act, h.i = ('cleave', 1 if q < 5 else 3); b.ang = -2.5 * math.sin(q * 1.05) * .75 ** q * k
        if q == 3: press(c, r.l, b.x, b.y, r.L, h.f, .35); shed(c, r.l, b.x + r.L * h.f, b.y, 3, 4, 1.2, 1.4)
        yield
    b.ang = 0
def off(r, dx=0):                                       # down from it, and it is gone
    h = r.h; x0, l0 = h.x, h.lift; r.b.on = False if not l0 else r.b.on
    for q in range(4): t = (q + 1) / 4; h.act, h.i = 'move', 1; h.x = x0 + dx * t; h.lift = l0 * (1 - t) + 4 * math.sin(math.pi * t); yield
    h.z = 0; yield from r.away()
def comes(h, foe, d=16, speed=.5): foe.way = lambda: (h.x + (d if foe.x > h.x else -d), h.y); foe.speed = speed; return foe
def felled(r, k=1, length=None):                        # the heavy's own: what it breaks out of the ground, from the foot of the beam on past its tip
    c, b, l, f = r.c, r.b, r.l, r.h.f; L = length or (r.L + 6, 88, 120)[l - 1] * (1 if k <= 1 else 1.12); L = min(L, 172 - b.x if f > 0 else b.x - 4)
    if l == 1: lips(c, b.x, b.y, L, f, k); [c.pieces.append(Piece(block(5 + i % 3 * 2, 4, 3, 20, 'turf', 1, i), b.x + L * (.2 + .2 * i) * f, b.y, 4, (.6 - .25 * i) * f, .5 - i % 2, 2.6 + .3 * i, .28, .2, 16)) for i in range(4)]; trench(c, 1, b.x, b.y, L + 4, f, 1.3 * k, 70)
    if l == 2: rows(c, b.x, b.y, L, f, k); trench(c, 2, b.x, b.y, L, f, 1.1 * k, 74)
    if l == 3: slabs(c, b.x, b.y, L, f, k); trench(c, 3, b.x, b.y, L, f, 1.2 * k, 80); press(c, 3, b.x, b.y, L, f, 1.2)
    for g in c.foes:
        if not g.hidden and r.L + 5 < (g.x - b.x) * f <= L + 4 and abs(g.y - b.y) < 14: g.hit(1.4 * f, 0, 4.4 * k, 24, spin=20)
    c.jolt = round((4, 5, 6)[l - 1] * k)
def a_light(level):
    c = Field2(); r = Rig(c, 22, 66, level); h, b, L = r.h, r.b, r.L; A = comes(h, Mob(c, 68, 66, 'crab')); B = Mob(c, 150, 68, 'skeleton')
    D = Mob(c, 4, 64, 'wolf', 'right'); D.hidden = True
    def go():
        keys.say('IT FALLS ITS WHOLE LENGTH'); yield from h.stand(9); keys.tap('light'); yield from shoulder(r); yield from fall(r); comes(h, B, 30); yield from r.beat('thrust', 2, 3)
        keys.say('UNDER THE NEAR END, OVER IT GOES'); keys.tap('light'); keys.stick(1); yield from hoist(r); yield from fall(r); yield from r.beat('thrust', 2, 3)
        keys.say('AND HE COMES DOWN WITH IT'); keys.tap('light'); yield from hoist(r); gone(c, A) if not A.hidden else None; yield from fall(r, 6, body=boots(r), k=1.2); yield from ridden(r); gone(c, B); keys.stick(); yield from off(r, 4 * h.f); yield from h.stand(6)
        D.hidden = False; D.x = h.x - 78; comes(h, D, 14, 1.1); yield from h.stand(3, 'left'); keys.say('HELD: FLIP ON FLIP'); keys.press('light'); keys.stick(-1); yield from shoulder(r, 5, 4); yield from fall(r, 6); yield from r.beat('thrust', 2, 2)
        yield from hoist(r, 9); keys.say('THE STICK BENDS THE WAY'); keys.stick(-1, 1); yield from r.beat('thrust', 0, 7, ang=-91, side=9, pos=(b.x, b.y + 9, 0), how='both'); keys.stick(-1); yield from fall(r, 6); keys.let('light'); yield from ridden_not(r); keys.stick(); keys.say()
        yield from r.away(); yield from h.stand(16)
    return c.film(go(), n=168)
def ridden_not(r):                                      # the end of a chain he did not ride: it bounces once and hums under his hand
    b = r.b
    for q in range(7): r.h.act, r.h.i = 'thrust', 2 if q < 4 else 3; b.up = HALF[r.l - 1] - 1 + 2.4 * abs(math.sin(q)) * .7 ** q; b.ang = -2 * math.sin(q) * .7 ** q; yield
def a_heavy(level):
    c = Field2(); r = Rig(c, 12, 66, level); h, b, L = r.h, r.b, r.L; A = comes(h, Mob(c, 56, 66, 'crab')); B = Mob(c, 112, 64, 'skeleton'); D = Mob(c, 146, 70, 'imp')
    def go():
        keys.say('A LIGHT LAYS IT DOWN'); yield from h.stand(8); keys.tap('light'); yield from shoulder(r); yield from fall(r); yield from r.beat('thrust', 2, 3)
        keys.tap('heavy'); keys.say('HEAVY: IT STANDS, HANGS A BREATH'); comes(h, B, 30, .4); yield from hoist(r, 8, hang=7); gone(c, A); keys.say('AND FALLS LIKE A TREE'); yield from fall(r, 7, k=1.3); felled(r); yield from ridden_not(r); yield from r.beat('thrust', 3, 4); yield from r.away()
        yield from h.stand(12 if level < 3 else 16); E = [comes(h, Mob(c, 158, 64, 'crab'), 24, .9), comes(h, Mob(c, 172, 69, 'wolf'), 39, .9)]; [gone(c, g) for g in (B, D) if g.hits]
        keys.stick(-1); yield from h.go(-(h.x - 14), 0, True); keys.stick(); h.dir = 'right'; keys.press('heavy', 3); keys.say('HELD: HE CARRIES IT UPRIGHT'); yield from upright(r, 34, 20); keys.let('heavy'); keys.stick(); keys.say('LET GO, IT FALLS WHERE HE LOOKS')
        yield from r.beat('boulderhead_drop', 0, 3, ang=-98, how='out'); yield from fall(r, 6, k=1.6, press_=1.3, drop=6); felled(r, 1.3); [gone(c, g) for g in under(r, 5)]; yield from slapped(r); keys.say(); yield from r.beat('thrust', 3, 5); yield from r.away(); yield from h.stand(24)
        [gone(c, g) for g in E if not g.hidden and g.hits]; yield from h.stand(18)
    return c.film(go(), n=198)
def upright(r, n, dx):                                  # held: on his shoulder, on its end, step by step; it sways after his steps
    h, b, c = r.h, r.b, r.c; b.f = h.f; b.on = True; b.rev, b.flip, b.slide = False, 1, 0; b.z = .35; b.x, b.y, b.up, b.ang = h.x - 4 * h.f, h.y, 6, -140; x0 = h.x
    for k in range(n):
        t = max(0, (k - 5) / (n - 5)); h.x = x0 + dx * h.f * t; h.act, h.i, h.own = ('cleave', 0, None) if k < 5 else ('carry', k // 4 % 6, None); up = 19 + (k // 4 % 3 == 1)
        b.x = h.x + (1 if k < 5 else 2) * h.f; b.y = h.y; b.up = lerp(8, up, min(1, k / 6)); b.ang = lerp(-140, -91, min(1, k / 6)) if k < 7 else -91 + 3.4 * math.sin((k - 7) * .5); b.whip = 2.2 * math.sin((k - 7) * .5 - .9) if k > 7 else 0
        if k in (n // 3, 2 * n // 3, n - 9): keys.stage((n // 3, 2 * n // 3, n - 9).index(k) + 1); shed(c, r.l, *b.at(r.L * .8), 5, 1, .6); c.dust(h.x, h.y, 4 + k // 9, h.f); c.jolt = 1
        if k == 6: keys.stick(h.f)
        yield
    b.whip = 0
def slapped(r):                                         # its end jumps and slaps a second time
    b, c = r.b, r.c
    for q in range(10): r.h.act, r.h.i = ('thrust', 2); b.ang = -11 * math.sin(math.pi * min(1, q / 6)); (press(c, r.l, b.x + r.L * .5 * r.h.f, b.y, r.L * .6, r.h.f, .8), shed(c, r.l, b.x + r.L * r.h.f, b.y, 3, 8, 1.8, 2), b.ringing(1.5), setattr(c, 'jolt', 3)) if q == 6 else None; yield
    b.ang = 0
def a_big(level):
    c = Field2(); r = Rig(c, 18, 66, level); h, b, L = r.h, r.b, r.L; G = comes(h, Mob(c, 92, 66, 'banger', hp=40), 40, .5)
    def go():
        keys.say('THE BIG ONE HOLDS IT UP'); yield from h.stand(14); keys.tap('light'); yield from shoulder(r); G.held_ = True; b.ang = -97; yield from r.beat('thrust', 1, 4, ang=-38, how='hang'); G.hit(.6, 0, 0, 12); G.held_ = True; c.jolt = 3; b.ringing(2); shed(c, level, *b.at(L * .7), 9, 1.8)
        for q in range(8): h.act, h.i = 'thrust', 2; b.ang = -38 + 2 * math.sin(q * 1.7); G.shake = 1; yield
        G.shake = 0; keys.say('SO HE RUNS UP IT AND BRINGS IT DOWN'); keys.stick(1); x0 = h.x; h.z = 1
        for q in range(9): t = (q + 1) / 9; h.act, h.i = 'run', q % 6; h.x = x0 + (10 + L * .5) * t; h.lift = 5 + 27 * t; yield
        fan = Fan(c, b, 'fall', 4, base=5)
        for q in range(4): t = EASE['into']((q + 1) / 4); h.act, h.i = 'boulderhead_drop', 0; b.ang = -38 * (1 - t); h.lift = lerp(38, 12, t); yield
        fan.end(); landed(r, 1.3); flat(c, G, 30, 2); keys.stick(); yield from ridden(r); yield from off(r, -30); b.on = True; b.ang = 0; b.up = 5; yield from r.beat('move', 2, 5, go=-2)
        keys.tap('heavy'); keys.say('HEAVY: THE SAME, OUT OF THE LAND'); yield from hoist(r, 9, hang=7); G.held_ = False; G.x = max(G.x, b.x + 14); yield from fall(r, 7, k=1.4); felled(r); c.jolt = 6; G.under = 0; G.hit(4, 0, 0, 40, size=2); yield from ridden_not(r); yield from r.beat('thrust', 3, 4); yield from r.away(); keys.say(); yield from h.stand(20); gone(c, G); yield from h.stand(24)
    return c.film(go(), n=154)
def a_fight(level):
    c = Field2(ground='heath'); r = Rig(c, 20, 64, level); h, b, L = r.h, r.b, r.L; A = comes(h, Mob(c, 104, 64, 'wolf'), 16, .8); B = comes(h, Mob(c, 140, 70, 'skeleton'), 26, .35); G = comes(h, Mob(c, 210, 62, 'ogre'), 30, .55)
    def go():
        keys.say('THREE COME OVER THE HEATH'); yield from h.stand(8); keys.stick(1); yield from h.go(10, 0); keys.tap('light'); yield from shoulder(r); yield from fall(r); yield from r.beat('thrust', 2, 2); keys.tap('light'); yield from hoist(r); yield from fall(r, k=1.1); gone(c, A); B.under = 0; yield from r.beat('thrust', 2, 2); yield from r.away()
        keys.say('HE STEPS OUT OF THE WAY'); G.show = 'wind'; G.held_ = True; yield from h.stand(5); G.show = 'hit'; keys.stick(-1); yield from h.roll(-52, 12); G.show = None; G.held_ = False; c.thud(G.x - 14, G.y, .8); yield from h.stand(3, 'right'); comes(h, G, L + 6, .7); comes(h, B, L * .5, .7)
        keys.press('heavy', 3); keys.say('AND CARRIES IT TO THEM'); yield from upright(r, 34, 14); keys.let('heavy'); keys.stick(); yield from r.beat('boulderhead_drop', 0, 3, ang=-98, how='out'); G.held_ = True; yield from fall(r, 6, k=1.7, press_=1.3, drop=6); c.flash = 2; c.stop = 2; felled(r, 1.3); G.hit(6, 0, 0, 34, size=2); [gone(c, g) for g in (B,)]; yield from slapped(r); yield from r.beat('thrust', 3, 3)
        keys.tap('light'); keys.stick(1); keys.say('ONCE MORE, WITH BOTH BOOTS'); G.x = max(G.x, b.x + L + 16); yield from hoist(r); yield from fall(r, 6, body=boots(r), k=1.4); G.under = 0; G.hit(3, 0, 0, 20, size=2); yield from ridden(r); gone(c, G); keys.stick(-1); yield from off(r, -14); keys.stick(); keys.say(); yield from h.stand(26)
    return c.film(go(), n=193)
# set b: The Bridge Holds
def wall(r, n=4):                                       # heaved upright before him: this is the wall
    h, b = r.h, r.b; b.f = h.f; b.on = True; b.hand = False; b.z = .7; b.rev, b.flip, b.slide, b.bow, b.whip = False, 1, 0, 0, 0; b.x, b.y, b.up, b.ang = h.x + 3 * h.f, h.y, 6, -140; r.load = 0; h.act = 'back'
    yield from r.beat('back', 0, n, ang=-90, how='both', pos=(h.x + (16, 18, 20)[r.l - 1] * h.f, h.y + 2, 0)); r.c.thud(b.x, b.y, .35); r.c.jolt = 2
def holds(r, n, walk=0):                                # he leans into its back; bowed it trembles and will not lie down
    h, b = r.h, r.b; x0, bx = h.x, b.x
    for k in range(n):
        s = walk * (EASE['both'](k % 12 / 11) + k // 12) / max(1, n // 12) if walk else 0; h.x = x0 + s * h.f; b.x = bx + s * h.f; h.act, h.i = ('shove_stab', 1 + k // 5 % 2) if not walk else ('move', k // 3 % 6)
        if walk and k % 12 == 11: r.c.thud(b.x, b.y, .3); lay(r.c, {(a, d): 'w' if d == 0 else 'g' for a in range(-4, 5) for d in (0, 1)}, b.x, b.y)
        b.bow = lerp(b.bow, -(2.5 + 2 * r.load) if r.load else 0, .35) + (.9 * math.sin(k * 2.4) if r.load else 0); b.ang = -90 - (3 if r.load else 0) + .8 * math.sin(k * .9); b.shake = r.load > 1; yield
    b.shake = 0
def rams(r, foe, wait=0, wind=6):                       # a foe springs at him and meets the bridge: it bows under it, throws it off, and keeps the blow
    c, h, b = r.c, r.h, r.b
    def g():
        for _ in range(wait): yield
        foe.held_ = True; foe.dir = 'left' if foe.x > h.x else 'right'; foe.show = 'wind'
        for q in range(wind): foe.lean = -.25 * foe.f * (q + 1) / wind; foe.x -= .8 * foe.f; yield
        foe.lean = .2 * foe.f; foe.show = 'hit'; x0 = foe.x; x1 = b.x - (6 + foe.w * .6) * foe.f
        for q in range(4): t = EASE['into']((q + 1) / 4); foe.x = lerp(x0, x1, t); foe.lift = 0 if foe.big else 7 * math.sin(math.pi * (.2 + t * .6)); yield
        foe.lean = 0; foe.show = None; foe.held_ = False; f = -foe.f; r.load = min(r.l, r.load + 1); b.bow = -(5 + 2 * r.load); b.ringing(1 + .5 * r.l); c.jolt = 3 + foe.big; X = b.x + 3 * h.f
        c.burst('spark', X, b.y + 1, 14, 9 + 4 * r.l, 2.8, 0 if h.f > 0 else 180, 150, lift=1.5, life=13); shed(c, r.l, X, b.y, 20, 5, 1.7); foe.hit((2.4 if not foe.big else 5) * f * -1 * foe.f * foe.f * (1 if h.f == f else 1), 0, 0 if foe.big else 3, 18 if not foe.big else 12, spin=0 if foe.big else 22, scrap=False); foe.vx = abs(foe.vx) * h.f
        if r.l == 2: [c.burst('spark', b.x - 4 * h.f, b.y - 1, u, 3, 1.2, 180 if h.f > 0 else 0, 60, lift=.6, life=9) for u in (8, 20, 32)]
    c.go(g())
def smite(r, reach, k, up=0, cut=None, vx=1.7): f = r.h.f; hit = [g for g in ahead(r.c, reach, 14)]; [g.hit(vx * f * k, 0, up * k, round(14 + 6 * k), spin=18 if up else 0, cut=cut, size=.8 + .4 * k) for g in hit]; r.c.stop = max(r.c.stop, (2 if k > 1.4 else 1) if hit else 0); r.c.jolt = max(r.c.jolt, round(1 + 1.5 * k)) if hit else r.c.jolt; return hit
def swing(r, a0, a1, clip, k, n=3, go=6, up=0, after=18, cut=40):      # the blow itself: the tip lags the hands, whips past them, the band hangs where it went
    c, b = r.c, r.b; thick = .55 + .2 * r.load + (.12 * r.l if r.load else 0); amp = (5 + 2.5 * r.load) * (1 if a1 > a0 else -1); fan = Fan(c, b, 'band', 5, thick); fan.a = [b.true]; b.z = .7; hits = []
    def each(q):
        b.whip = -amp * math.sin(math.pi * (q + .6) / n); b.bow = 0
        if q == n // 2: hits.extend(smite(r, r.L + 6, k, up, cut)); tipd = b.at(r.L); shed(c, r.l, *tipd, 5 + 3 * r.load, 1.8 + .5 * r.load, 1.4)
    yield from r.beat(clip, 1, n, ang=a1, how='line', go=go, each=each); fan.end(); b.whip = amp * .6; yield from r.beat(clip, 2, 3, ang=a1 + after * (1 if a1 > a0 else -1), how='out', whip=0); r.load = 0; return hits
def sweep(r, up=0):                                     # 1 out of the wall into the flat sweep: what bent it goes with it
    b, h = r.b, r.h; load = r.load; b.grab(); b.slide = 5; b.f = h.f; b.z = .35; yield from r.beat('sweep', 0, 4 if not load else 3, ang=-158, bow=-3 * load, how='both'); yield from swing(r, -158, 48, 'sweep', 1 + .5 * load, up=up + (3 if load > 1 else 0))
def backsweep(r):                                       # 2 dragged first, its end ploughs; then back over the same ground
    c, b, h = r.c, r.b, r.h; b.z = .7
    def drag(q): x, y, u = b.at(r.L - 2); c.burst(('spark', 'ember', 'spark')[r.l - 1], x, y + 2, 1, 2, 1.5, -90, 120, lift=1.2, life=9); c.burst('dirt', x, y + 2, 1, 2, 1, lift=1.6, shape='chip', rest=12, glow=False); c.gouge(x, y + 4, 20, 7) if q % 2 == 0 else None
    yield from r.beat('back', 0, 5, ang=98, how='both', each=drag, go=2); yield from swing(r, 98, -112, 'back', 1.2, go=5, cut=-40, after=14)
def across(r, dist=16):                                 # 3 set down across his way, shoulder in, a tile ahead: the turf heaps up before it
    c, h, b, L = r.c, r.h, r.b, r.L; f = h.f; b.hand = False; b.z = 16; yield from r.beat('shove_stab', 0, 4, ang=-90 - (0 if b.ang > -100 else 0), how='both', slide=L * .5, pos=(h.x + (15, 17, 19)[r.l - 1] * f, h.y, 6)); c.jolt = 2; c.dust(b.x, b.y + 10, 5, f); c.dust(b.x, b.y - 14, 5, f); t0 = c.t; bx = b.x; hold = []
    def pile(sc, t):
        k = t - t0
        if k > 26: return
        grow = min(1, .2 + k / 6) * (1 if k < 18 else (26 - k) / 8)
        for o in range(-round(L * .42), round(L * .5), 6):
            H = (6 + 7 * noise2(o, 3) + r.l * 1.5) * grow; px = {}
            for a in range(-1, 8):
                for z in range(round(H * math.sin(math.pi * min(1, (a + 2) / 9)))): px[a * f, -z] = 'l' if z > H - 4 and a > 2 else 'g' if z > H - 5 else 'u' if noise2(a // 2, z // 2, o) > .5 else 'w'
            if px: sc.put(Cell(ink(px)), min(b.x * f, 999) * f + 5 * f if b.on and not b.hand and k < 14 else pile.x, h.y + o * .8 + 4, shadow=False, z=3)
        if b.on and k < 14: pile.x = b.x + 5 * f
    pile.x = b.x + 5 * f; c.each.append(pile); lay(c, {(a * f, o): 'w' if noise2(a // 4, o, 3) > .55 else 'g' for a in range(round(dist) + 5) for o in range(-round(L * .4), round(L * .45)) if noise2(a // 3, o, 5) > .3}, bx - 2 * f, h.y, 46)
    def each(q):
        for g in ahead(c, 30, L * .5): hold.append(g) if g not in hold else None; g.x = max(g.x * f, (b.x + (9 + g.w * .5) * f) * f) * f; g.stunned = 9; g.flash = 1 if q == 0 else g.flash
        shed(c, r.l, b.x + 4 * f, b.y + random.uniform(-14, 14), 3, 3, 1.4, 1.2, 0 if f > 0 else 180, 120)
    smite(r, 34, .8); yield from r.beat('shove_stab', 1, 7, go=dist, pos=(b.x + dist * f, b.y, 6), how='out', each=each); [g.hit(2.2 * f, 0, 2.5, 18, spin=14) for g in hold if not g.hidden]; c.jolt = 3; yield from r.beat('shove_stab', 2, 5, bow=0)
def reared(r, k=1): f = r.h.f; l = r.l; x = r.h.x + 22 * f; L = min((45, 72, 120)[l - 1] * k, 174 - x if f > 0 else x - 2); wave(r.c, l, x, r.h.y + 2, f, L, (13, 15, 19)[l - 1] * k, (24, 28, 30)[l - 1]); trench(r.c, l, x - 6 * f, r.h.y + 2, L, f, .8, 60); r.c.jolt = round(4 + l * k); return [g for g in r.c.foes if not g.hidden and 0 < (g.x - r.h.x) * f < L + 24 and abs(g.y - r.h.y) < 15]
def chop(r, k=1, lead=5):                               # the heavy: over the head and down, bent it opens guards, and the ground rears up from it
    c, h, b = r.c, r.h, r.b; load = r.load; b.grab(); b.slide = 5; b.z = .35; yield from r.beat('chop', 0, lead, ang=-168, bow=-3 * load, how='both', lift=3); yield from r.beat('chop', 0, 2, ang=-160, lift=5); b.z = .7; fan = Fan(c, b, 'band', 5, .7 + .22 * load); fan.a = [b.true]; amp = 6 + 3 * load
    yield from r.beat('chop', 1, 3, ang=14, how='line', go=6, lift=0, each=lambda q: setattr(b, 'whip', (-amp, -amp * .6, amp * .5)[q])); fan.end(); hit = reared(r, k)
    for g in hit:
        if getattr(g, 'guard', None) and load: g.guard = None; c.pieces.append(Piece(plate(), g.x - 6, g.y + 1, 12, 1.2 * h.f, .3, 4, spin=.3, rest=20))
        g.hit((1.2 + .3 * load) * h.f, 0, 3.6 + .7 * load, 26, spin=18, size=1.3)
    c.stop = 2; b.ringing(1.6); yield from r.beat('chop', 2, 5, ang=16, how='out', whip=0); r.load = 0
def plate(): return ink({(a, z): 'W' if a < 0 and z < 0 else 's' if abs(a) < 1 and abs(z) < 2 else 'y' if a < 2 else 'b' for a in range(-3, 4) for z in range(-6, 7) if abs(a) + max(0, z - 1) * .6 < 4})
def guards(foe):                                        # it holds a plate before it: plain blows ring on it
    foe.guard = True; foe.over.append(lambda s: {(-9 * (1 if s.dir == 'left' else -1) + a, z - 9): v for (a, z), v in plate().items()} if s.guard else {})
def tinks(r, foe): foe.vx = foe.vu = 0; foe.stunned = 0; foe.flash = 0; foe.x += 3 * r.h.f
def b_light(level):
    c = Field2(); r = Rig(c, 60, 66, level); h, b, L = r.h, r.b, r.L; A = Mob(c, 136, 66, 'wolf'); D = Mob(c, 2, 66, 'crab', 'right'); D.hidden = True
    def go():
        keys.say('HE SETS THE BRIDGE BETWEEN THEM'); yield from h.stand(8); comes(h, A, 44, 1.2); keys.tap('light'); yield from wall(r); rams(r, A, 0, 5); yield from holds(r, 15); keys.say('BENT, IT GIVES THE BLOW BACK'); comes(h, A, 28, 1); yield from sweep(r)
        keys.tap('light'); comes(h, A, 26, 2.2); A.vx *= .3; A.stunned = 3; keys.say('DRAGGED, THEN BACK AGAIN'); yield from backsweep(r); keys.tap('light'); comes(h, A, 24, 2.2); A.vx *= .3; A.stunned = 3; keys.say('AND A SHOULDER BEHIND IT'); yield from across(r); gone(c, A, 1); yield from r.away(); yield from h.stand(7); D.hidden = False; D.x = h.x - 74; comes(h, D, 42, 1.3); yield from h.stand(5, 'left')
        keys.press('light'); keys.stick(-1); keys.say('HELD: HE WALKS BEHIND IT'); yield from wall(r); E = Mob(c, 4, 70, 'imp', 'right'); comes(h, E, 46, 1.1); rams(r, D, 6, 5); rams(r, E, 26, 6); yield from holds(r, 42, 14); keys.let('light'); keys.stick(); keys.say('EVERY BLOW ON IT WENT INTO IT'); comes(h, D, 24, 2); comes(h, E, 32, 2); yield from holds(r, 5); yield from sweep(r, 1.5); [gone(c, g, -1) for g in (D, E) if g.hits > 1]; yield from r.away(); keys.say(); yield from h.stand(20)
    return c.film(go(), n=163)
def b_heavy(level):
    c = Field2(); r = Rig(c, 26, 66, level); h, b, L = r.h, r.b, r.L; A = Mob(c, 104, 66, 'skeleton'); guards(A)
    def go():
        keys.say('UNBENT, IT RINGS ON THE PLATE'); yield from h.stand(6); comes(h, A, 32, 1.3); keys.tap('light'); yield from wall(r, 4); yield from holds(r, 5); yield from sweep(r); tinks(r, A); B = comes(h, Mob(c, 150, 68, 'wolf'), 44, 1.4); yield from r.beat('sweep', 3, 4)
        keys.tap('light'); yield from wall(r, 4); rams(r, B, 0, 5); yield from holds(r, 15); keys.tap('heavy'); keys.say('HEAVY, BENT: IT OPENS THE GUARD'); A.hits = 0; yield from chop(r, .75); [gone(c, g, 1) for g in (B,)]; yield from r.beat('chop', 3, 5); yield from r.away(); yield from h.stand(14); gone(c, A); yield from h.stand(12)
        F = [comes(h, Mob(c, 150 + 14 * i, 62 + 5 * i, k), 34 + 9 * i, 1.1) for i, k in enumerate(('crab', 'wolf', 'imp')[:level])]; keys.press('heavy', 3); keys.say('HELD: HE STANDS UNDER IT'); yield from lifted(r, F); keys.let('heavy'); keys.say('AND THE SPAN COMES DOWN'); r.load = level + 0; yield from chop(r, 1.35, 3); [gone(c, g, 1) for g in F]; yield from r.beat('chop', 3, 8); yield from r.away(); keys.say(); yield from h.stand(32)
    return c.film(go(), n=200)
def lifted(r, foes, n=44):                              # held: the span over his head on both hands, knees bend at every blow it takes
    h, b, c = r.h, r.b, r.c; b.f = h.f; b.on = True; b.hand = False; b.z = 1; b.rev, b.flip = False, 1; b.x, b.y, b.up, b.ang, b.slide = h.x, h.y, 10, 10, r.L * .5; r.load = 0; hits = [16 + 9 * i for i in range(len(foes))]; sink = 0
    for i, g in enumerate(foes):
        def leap(g=g, i=i):
            for _ in range(hits[i] - 9): yield
            g.held_ = True; g.way = None; x0, y0 = g.x, g.y
            for q in range(8): t = (q + 1) / 8; g.x = lerp(x0, h.x + (10 + 4 * i) * h.f, t); g.y = lerp(y0, h.y + 1, t); g.lift = 30 * math.sin(math.pi * (.5 * t + .12)) + 3; yield
            g.hit(1.5 * h.f, 0, 3.4, 14, spin=20); g.held_ = False; r.hitnow = True
            for _ in range(14): yield
            g.stunned = 0; comes(h, g, 30 + 8 * i, 1.4)
        c.go(leap())
    r.hitnow = False
    for k in range(n):
        if r.hitnow: r.hitnow = False; sink = 5; r.load = min(3, r.load + 1); b.ringing(2); c.jolt = 3; shed(c, r.l, h.x, h.y, 30, 7, 1.6); c.burst('spark', h.x + 8 * h.f, h.y, 34, 9, 2.4, -90, 160, lift=1, life=12); c.dust(h.x - 6, h.y, 5, -1); c.dust(h.x + 6, h.y, 5, 1)
        if k in (14, 28, 40): keys.stage((14, 28, 40).index(k) + 1)
        sink = max(0, sink - .5); h.act, h.i = ('cleave', 0) if k < 4 else ('carry', 0) if sink < 1 else ('lift', 0); b.up = lerp(10, 29, min(1, k / 5)) - sink + (k % 14 < 2) * .8; b.ang = 0 if k > 5 else 10 - 2 * k; b.bow = lerp(b.bow, 1.5 + 1.6 * r.load, .3) + .3 * math.sin(k); b.shake = r.load > 1 and k % 3 == 0
        if k % 5 == 0: c.rise_('dirt', h.x + random.uniform(-14, 14), h.y, 24, 1, vu=-.7, life=20)
        yield
    b.shake = 0; b.bow = 0; b.z = .35
def b_big(level):
    c = Field2(); r = Rig(c, 40, 66, level); h, b, L = r.h, r.b, r.L; G = comes(h, Mob(c, 118, 66, 'banger', hp=40), 44, .7)
    def go():
        keys.say('THE BIG ONE RUNS INTO THE BRIDGE'); yield from h.stand(8); keys.tap('light'); yield from wall(r); rams(r, G, 2, 10); yield from holds(r, 24); keys.say('ITS OWN BLOW SENDS IT BACK A STEP'); r.load = 2; comes(h, G, 34, 1); yield from sweep(r); keys.tap('light'); yield from backsweep(r); yield from r.away(); keys.stick(-1); yield from h.stand(3); h.x -= 0; keys.stick()
        comes(h, G, 40, 1); yield from h.stand(10); keys.tap('light'); yield from wall(r); rams(r, G, 0, 9); yield from holds(r, 20); r.load = 2; keys.tap('heavy'); keys.say('AND THE HEAVY PAYS FOR IT'); yield from chop(r, 1.2); G.hit(6, 0, 0, 40, size=2); yield from r.beat('chop', 3, 6); yield from r.away(); keys.say(); yield from h.stand(12); gone(c, G, 1); yield from h.stand(22)
    return c.film(go(), n=157)
def b_fight(level):
    c = Field2(ground='lawn'); r = Rig(c, 34, 64, level); h, b, L = r.h, r.b, r.L; A = comes(h, Mob(c, 120, 64, 'wolf'), 44, 1.2); B = comes(h, Mob(c, 158, 70, 'imp'), 50, .8); G = Mob(c, 214, 62, 'ogre')
    def go():
        keys.say('HE LETS THEM COME'); yield from h.stand(6); keys.stick(1); yield from h.go(16, 0); keys.press('light'); yield from wall(r); rams(r, A, 0, 5); rams(r, B, 12, 5); yield from holds(r, 32); keys.let('light'); r.load = 3; comes(h, A, 26, 2); comes(h, B, 34, 2); yield from sweep(r, 1.2); keys.tap('light'); yield from backsweep(r); gone(c, A, 1); yield from r.away(); comes(h, G, 34, 1.3)
        keys.say('FROM BEHIND NO BRIDGE HELPS'); D = Mob(c, -6, 66, 'crab', 'right'); D.way = lambda: (h.x - 12, h.y); D.speed = 2.4; yield from h.stand(12); h.flash = 2; c.jolt = 3; h.act, h.i = 'hurt', 0
        for q in range(5): h.x += 2; yield
        D.hit(-2, 0, 2, 20); keys.stick(-1); G.held_ = True; G.show = 'wind'; yield from h.roll(-24, 12); G.show = 'hit'; c.thud(G.x - 16, G.y, .8); yield from h.stand(2, 'right'); G.show = None; G.held_ = False; comes(h, G, 44, 1.2); comes(h, B, 40, 1.6); gone(c, D, -1)
        keys.stick(); keys.press('heavy', 3); keys.say('SO HE LIFTS THE WHOLE SPAN'); E = [B, Mob(c, 178, 68, 'crab')]; comes(h, E[1], 46, 1.6); yield from lifted(r, E); keys.let('heavy'); r.load = 3; c.flash = 0; yield from chop(r, 1.4, 3); c.flash = 2; G.hit(7, 0, 0, 40, size=2); [gone(c, g, 1) for g in E]; yield from r.beat('chop', 3, 10); yield from r.away(); keys.say(); yield from h.stand(12); gone(c, G); yield from h.stand(24)
    return c.film(go(), n=213)
# set c: The Lever
ARM = .45                                               # where the beam lies on its stone: this much of it is his
def stone(c, r):                                        # what it turns on: a clod, a lump of masonry, a stub of the pier; it is trodden back when the beam is gone
    x, y, t0, l = r.b.x, r.h.y + 2, c.t, r.l; q = block((7, 9, 11)[l - 1], (6, 6, 7)[l - 1], 3, 0, ('turf', 'stone', 'tar')[l - 1], 1, l); w = (7, 9, 11)[l - 1] // 2; r.mark = mark = object()
    def d(sc, t):
        if r.mark is mark and r.b.on and r.lever: sc.put(Cell({(a - w, b - 6): v for (a, b), v in q.items()}), x, y, shadow=False, z=.1)
    c.each.append(d)
def shove(r, dist=8):                                   # 1 in low, along the grass, its nose under the foe
    c, h, b, L = r.c, r.h, r.b, r.L; f = h.f; r.lever = False; b.f = f; b.on = True; b.hand = False; b.rev, b.flip, b.bow, b.whip = False, 1, 0, 0; b.z = .7; b.slide = 4; b.x, b.y, b.up, b.ang = h.x - 12 * f, h.y + 1, 12, -14
    yield from r.beat('thrust', 0, 5, ang=9, how='both', pos=(h.x - 9 * f, h.y + 1, 11)); t0 = c.t; x0 = b.x + L * f; T = HALF[r.l - 1]; seed = r.l
    def wake(sc, t):                                    # the smear of a shove: the beam's own chords drawn out flat behind its nose, turf curling off both sides
        k = t - t0
        if k > 6: return
        n = b.at(L - 4)[0]; px = {}
        for a in range(round(abs(n - x0)) + 26):
            q = a / (abs(n - x0) + 26); e = T * (1.25 - q * .9)
            for o in range(-10, 11):
                if abs(abs(o) - e) < 1.4 and noise2(a // 5, o > 0, seed) > k * .14 + q * .25 - .1: px[-a * f, o] = 'W' if q < .35 else 'y' if q < .7 else 'b'
                elif abs(o) < e - 1 and noise2(a // 6, o // 2, seed + 3) > .6 + k * .06: px[-a * f, o] = 'b' if r.l != 2 else 'y'
        sc.put(Cell(px), n - 2 * f, h.y, lift=5, shadow=False, z=.6)
    c.each.append(wake)
    def each(q):
        x, y, u = b.at(L - b.slide); c.burst('spark', x, y + 2, 2, 3 + r.l, 2, -90, 150, lift=1.4, life=11); shed(c, r.l, x, y + 1, 2, 3, 1.4, 1.4)
        if q == 1: smite(r, L + 14, .6, vx=.4)
    yield from r.beat('thrust', 1, 3, ang=5, how='out', go=dist, pos=(h.x + (dist + 5) * f, h.y + 1, 7), each=each); xs = round(abs(b.at(L)[0] - h.x)); lay(c, {(a * f, o): 'k' if o == 0 else 'w' if o == 1 else 'g' for a in range(12, xs) for o in (-1, 0, 1, 2) if noise2(a // 2, o) > .15}, h.x, h.y + 1, 60); yield from r.beat('thrust', 2, 3, how='out')
def bite(r):                                            # it lies on its stone: near end at his chest, nose in the ground
    h, b = r.h, r.b; f = h.f; s0 = r.L * ARM; X = h.x + (s0 * .9 + 4) * f; r.lever = True; b.x += (s0 - b.slide) * f * 1; b.slide = s0; shift = X - b.x; h.x -= 0
    b.x = X; b.up = 9; stone(r.c, r); yield from r.beat('back', 0, 3, ang=24, how='both')
def end_of(r): a = math.radians(r.b.ang); return r.b.x - math.cos(a) * r.b.slide * r.h.f, r.b.up + math.sin(a) * r.b.slide      # the near end: x, height
def gap(r, w=12, life=40):                              # a black slot under what is lifted
    b = r.b; f = r.h.f; x = b.x + (r.L - b.slide) * .8 * f; lay(r.c, {(a, o): 'k' if (a / w) ** 2 + (o / 3.4) ** 2 < .75 + .4 * (soft(a, o, 5) - .5) else 'w' if o > 0 else 'u' for a in range(-w - 2, w + 3) for o in range(-4, 5) if (a / w) ** 2 + (o / 3.4) ** 2 < 1.15 + .5 * (soft(a, o, 5) - .5)}, x, r.h.y + 2, life)
def lean(r, k=1, n=3, foes=None, up=4.3):               # 2 he hangs his whole weight on the near end, knees up; the far end jumps
    c, h, b = r.c, r.h, r.b; f = h.f; L = r.L; h.z = 1
    for q in range(4): x, u = end_of(r); h.act, h.i = 'boulderhead_drop', 0; h.x = lerp(h.x, x - 1 * f, .5); h.lift = lerp(h.lift, u + 1, .6); b.bow = -1.2 * q; b.ang = 24 - (q % 2) * 1.5; c.dust(b.x, h.y, 2, f) if q == 2 else None; yield
    fan = Fan(c, b, 'lever', 6, base=6); fan.a = [b.true]; fan.z = -.3
    for q in range(n):
        t = EASE['into']((q + 1) / n); b.ang = lerp(24, -27, t); x, u = end_of(r); h.x = x - 1 * f; h.lift = max(2, u + 1); h.act, h.i = ('boulderhead_drop', 0) if q < n - 1 else ('cleave', 1); b.bow = lerp(-5, 3, t); yield
    fan.end(); gap(r); X = b.x + (L - b.slide) * .85 * f; hit = [g for g in (foes or c.foes) if not g.hidden and abs(g.x - X) < 20 and abs(g.y - h.y) < 14]
    for g in hit:
        g.under = 0
        if g.big: g.hit(0, 0, 0, 30, size=1.2); c.go(hops(g))
        else: g.hit(-.25 * f, 0, up * k, 34, spin=-13 * f, size=.8)
    shed(c, r.l, X, h.y, 6, 8 + 4 * r.l, 2, 2.4, -90, 160); c.burst('dirt', X, h.y, 3, 5 + 4 * r.l, 1.8, lift=2.6, shape='chip', rest=20, glow=False); c.jolt = 2 + r.l; b.ringing(1.5); b.bow = 0; return hit
def hops(g):                                            # a big one is never lifted: one foot goes up, it hops to keep standing, its front lies open
    for q in range(26): g.lean = .22 * math.sin(math.pi * min(1, q / 9)) * -g.f + (.1 * math.sin(q * 1.2) * (1 - q / 26)); g.lift = 3.2 * abs(math.sin(q * .55)) * (1 - q / 26); g.held_ = True; yield
    g.lean = 0; g.lift = 0; g.held_ = False
def leans(r, n, foes=()):                               # held: he keeps his weight on it, what lies on the far end stays up there
    c, h, b = r.c, r.h, r.b; f = h.f
    for q in range(n):
        b.ang = -27 + 2.2 * math.sin(q * .6); x, u = end_of(r); h.x = x - 1 * f; h.lift = max(2, u + 1); h.act, h.i = 'cleave', 1 + q // 6 % 2; b.bow = 2.5 + .8 * math.sin(q * 1.9)
        X, _, U = b.at(r.L - b.slide - 5)
        for i, g in enumerate(foes): g.grip = True; g.x = X + (i * 8 - 3) * f; g.lift = U + 3; g.turn = 22 * f + 6 * math.sin(q * .9 + i); g.stunned = 9; g.vx = g.vy = g.vu = 0
        if q % 5 == 0: c.dust(b.x, h.y, 2, f); shed(c, r.l, b.x, h.y, 8, 2, .7, .6)
        yield
    for g in foes: g.grip = None; g.turn = 0; g.hit(0, 0, 3, 24)
    b.bow = 0
def slaps(r, k=1):                                      # 3 up with it, and flat down on what fell
    c, h, b = r.c, r.h, r.b; f = h.f; x, _ = end_of(r); r.lever = False; h.lift = 0; h.z = 0; b.x, b.up, b.slide, b.z = x, 2, 0, .35; h.x = x - 9 * f; b.bow = 0; yield from r.beat('cleave', 0, 4, ang=-82, how='both', pos=(x + 1 * f, h.y + 1, 2)); fan = Fan(c, b, 'lever', 5, base=6); fan.a = [b.true]
    yield from r.beat('chop', 1, 3, ang=0, how='into', pos=(x + 2 * f, h.y + 1, HALF[r.l - 1] - 1)); fan.end(); landed(r, k, .9); yield from r.beat('chop', 2, 5, how='out')
def land(c, l, hx, y, W, H, f, foes, life=36, k=1):     # the land itself on the far end: hinged at hx it stands up, drops what stood on it, slams back
    t0 = c.t; T = (7, 12, 10)[l - 1]; D = (7, 9, 15)[l - 1]; skin = ('turf', 'turf', 'road')[l - 1]; top = math.degrees(math.asin(min(.95, H / W))); state = dict(done=False)
    stones = [(6 + W * noise2(i, 41) * .85, 3 + (T - 3) * noise2(i, 43), 2 + round(3 * noise2(i, 47)), i) for i in range((3, 13, 9)[l - 1])]; roots = [(4 + W * (i + .5) / (4 + 5 * (l == 2)), 4 + 9 * noise2(i, 53), i) for i in range((3, 9, 5)[l - 1])]
    def d(sc, t):
        q = t - t0
        if q > life: return
        a = top * (min(1.08, .3 + .26 * q) if q < 4 else 1 + .03 * math.sin(q * .8) if q < life - 4 else max(0, 1 - ((q - life + 4) / 4) ** 2)); px = dict(block(W, T, D, a, skin, -f, 7 + l)); u0, u1 = math.cos(math.radians(a)), math.sin(math.radians(a)); extra = {}
        def at(u, n): return round(-(u * u0 + n * u1) * f), round(-u * u1 + n * u0)
        for u, n, r_, i in stones:
            for e in range(-r_, r_ + 1):
                for g in range(-r_, r_ + 1):
                    if e * e + g * g * 1.6 <= r_ * r_ + .5: X, Y = at(u, n); px[X + e, Y + g] = 'k' if e * e + g * g * 1.6 > r_ * r_ - r_ * .7 and g > 0 else 'W' if g < -r_ * .35 else 'y' if e < r_ * .3 else 'b'
        for u, n, i in roots:
            X, Y = at(u, T * .8)
            for z in range(round(n * min(1, q / 5))): px[X + round(1.6 * math.sin(z * .6 + i + q * .25)), Y + z] = 'u' if z < n * .6 else 'w'
        hole = {(-b * f, o): 'k' for b in range(round(W * u0 * .15), round(W) - 1) for o in range(-2 - (l > 1), 4) if noise2(b // 2, o, 3) > .12 or abs(o) < 2}
        if a > 6: sc.flat(Cell(hole), hx, y)
        sc.put(Cell({p: v for p, v in px.items() if p[1] < 5}), hx, y, shadow=False, z=-1.5)
        if q in (2, 5, 9, 14): shed(c, l, hx - W * u0 * .8 * f, y, W * u1 * .8, 5, 1.2, 1); c.burst('dirt', hx - W * u0 * .7 * f, y, W * u1 * .6, 5, .8, lift=.4, shape='chip', rest=18, glow=False)
        if q == life - 1 or q == life: press(c, l, hx - W * f if f > 0 else hx, y, W, 1, (.7, .9, 1.3)[l - 1]) if q == life - 1 else None; c.jolt = 3 + l
    c.each.append(d); lay(c, {(-b * f, o): 'k' if abs(o) == 4 and noise2(b // 3, o) > .3 else 'w' if abs(o) < 4 and noise2(b // 3, o, 8) > .7 else 'g' for b in range(round(W)) for o in range(-5, 6) if noise2(b, o, 4) > .3 and not (abs(o) < 4 and noise2(b // 3, o, 8) <= .7)}, hx, y, life + 44)
    for g in foes:
        if not g.hidden and -6 < (hx - g.x) * f < W + 6: g.grip = None; g.held_ = False; c.go(hops(g)) if g.big else None; g.hit((1.6 + noise2(int(g.x), 3)) * f * (2.2 if g.big else 1), 0, 5.4 * k ** .5, 34, spin=17 * f, size=1.2)
SIZE = ((26, 24), (60, 40), (95, 60))                   # the piece of land: how long, how high it stands
def tips(r, k, foes=None):
    l = r.l; W, H = (q * k for q in SIZE[l - 1]); b = r.b; f = r.h.f; x = b.x + (r.L - b.slide) * .62 * f; hx = x + W * f; hx = min(hx, 172) if f > 0 else max(hx, 4); land(r.c, l, hx, r.h.y + 1, abs(hx - x), H * min(1, abs(hx - x) / W + .12), f, foes or r.c.foes, (30, 34, 38)[l - 1], 1 if k < 1 else 1.3)
def c_light(level):
    c = Field2(); r = Rig(c, 58, 66, level); h, b, L = r.h, r.b, r.L; r.lever = False; A = comes(h, Mob(c, 140, 66, 'crab'), L + 2, 1.2); D = Mob(c, 0, 66, 'wolf', 'right'); D.hidden = True
    def go():
        keys.say('FIRST UNDER'); yield from h.stand(12); keys.tap('light'); yield from shove(r); A.way = None; yield from bite(r); keys.tap('light'); keys.say('THEN DOWN: HE HANGS ON IT, IT GOES UP'); yield from lean(r); yield from leans(r, 9); keys.tap('light'); keys.say('AND FLAT ON WHAT FELL'); yield from slaps(r); gone(c, A); yield from r.beat('chop', 3, 5); yield from r.away(); yield from h.stand(8)
        D.hidden = False; D.x = h.x - 76; comes(h, D, L - 2, 1.4); yield from h.stand(10, 'left'); keys.press('light'); keys.stick(-1); keys.say('HELD: HE KEEPS LEANING'); yield from shove(r); D.way = None; yield from bite(r); hit = yield from lean(r, .5); yield from leans(r, 3); yield from leans(r, 30, [D]); keys.let('light'); keys.stick(); keys.say('LET GO: DOWN IT COMES'); yield from slaps(r, 1.2); gone(c, D); yield from r.beat('chop', 3, 6); yield from r.away(); keys.say(); yield from h.stand(18)
    return c.film(go(), n=173)
def c_heavy(level):
    c = Field2(); r = Rig(c, 26, 66, level); h, b, L = r.h, r.b, r.L; r.lever = False; A = Mob(c, 116, 66, 'skeleton'); guards(A)
    def go():
        keys.say('A PLATE BEFORE IT'); comes(h, A, L - 3, 1.6); yield from h.stand(9); keys.tap('light'); yield from shove(r, 5); tinks(r, A); A.x = h.x + (L + 5); A.way = None; yield from bite(r); keys.tap('heavy'); keys.say('HEAVY: PRISED OPEN, GROUND AND ALL')
        for q in range(8): b.ang = 24 + math.sin(q * 2) * 1.4; b.bow = -q * .6; A.shake = 1; h.act, h.i = 'back', 0; c.burst('spark', A.x - 8, A.y + 1, 10, 2, 1.6, 180, 140, lift=1, life=8); yield
        A.shake = 0; A.guard = None; c.pieces.append(Piece(plate(), A.x - 8, A.y + 1, 12, -.5, .4, 5, spin=.3, rest=20)); yield from lean(r, 1.1); tips(r, .55); yield from leans(r, 21); yield from slaps(r, 1.1); gone(c, A) if A.hits else None; yield from r.beat('chop', 3, 4); yield from r.away(); keys.say(); yield from h.stand(4); keys.stick(-1); yield from h.go(-(h.x - 20), 0); keys.stick(); h.dir = 'right'
        F = [comes(h, Mob(c, 128 + 16 * i, 64 + 3 * i, k), L - 2 + (9, 15, 15)[level - 1] * i, 2.6) for i, k in enumerate(('crab', 'wolf', 'imp')[:max(2, level)])]; yield from h.stand(9); keys.press('heavy', 3); keys.say('HELD: HE TIPS THE LAND ITSELF'); yield from shove(r, 5); yield from bite(r); [setattr(g, 'way', None) for g in F]; h.z = 1
        for q in range(27):
            s = q // 9; b.ang = 24 - 3 * s + math.sin(q * 1.7) * 1.2; b.bow = -(2 + 2.2 * s) + .5 * math.sin(q * 2.6); x, u = end_of(r); h.x = lerp(h.x, x - 1, .3); h.lift = max(0, u - 5) if q > 3 else 0; h.act, h.i = 'boulderhead_drop', 0; b.shake = s > 1
            if q % 9 == 0: keys.stage(s + 1); c.jolt = 2; X = b.x + (L - b.slide) * .62; W = SIZE[level - 1][0] * (s + 1) / 3; lay(c, {(a, o + round(4 * noise2(a // 5, o > 0, 6) + 1.4 * noise2(a // 2, o) - 2)): 'k' if noise2(a, o) > .25 else 'w' for a in range(round(W)) for o in ((-4, 4) if a > 2 else range(-4, 5))}, X, h.y + 1, 40); shed(c, level, X + W * .6, h.y, 2, 4 + 2 * s, 1, 1.3)
            [setattr(g, 'shake', s > 0) for g in F]; yield
        [setattr(g, 'shake', 0) for g in F]; b.shake = 0; keys.let('heavy'); keys.say('UP IT GOES'); yield from lean(r, 1.2, up=5); tips(r, 1, F); c.stop = 2; yield from leans(r, 27 + 2 * level); [gone(c, g, 1) for g in F if g.hits]; yield from off(r, -4); keys.say(); yield from h.stand(22)
    return c.film(go(), n=210)
def c_big(level):
    c = Field2(); r = Rig(c, 34, 66, level); h, b, L = r.h, r.b, r.L; r.lever = False; G = comes(h, Mob(c, 124, 66, 'banger', hp=40), L + 1, 1.2)
    def go():
        keys.say('TOO HEAVY TO THROW'); yield from h.stand(18); keys.tap('light'); yield from shove(r); G.way = None; yield from bite(r); keys.tap('light'); keys.say('BUT ONE FOOT GOES UP, IT HOPS'); yield from lean(r); yield from leans(r, 16); keys.say('AND ITS FRONT LIES OPEN'); keys.tap('light'); G.x = min(G.x, b.x + L * .7); yield from slaps(r, 1.3); yield from r.away(); yield from h.stand(5); G.under = 0; h.x -= 0
        keys.press('heavy', 3); G.x = max(G.x, h.x + L + 8); G.held_ = True; keys.say('HELD: SO HE TIPS WHAT IT STANDS ON'); yield from shove(r, 4); yield from bite(r)
        for q in range(20): s = q // 7; b.ang = 24 - 3 * s + math.sin(q * 1.7) * 1.2; b.bow = -(2 + 2 * s); h.act, h.i = 'back', 0; keys.stage(s + 1) if q % 7 == 0 else None; G.shake = s > 0; yield
        G.shake = 0; keys.let('heavy'); yield from lean(r, 1); tips(r, 1, [G]); G.held_ = True; G.vx = 4; yield from leans(r, 36); G.stunned = 20; yield from off(r, -4); keys.say(); yield from h.stand(12); gone(c, G); yield from h.stand(22)
    return c.film(go(), n=194)
def c_fight(level):
    c = Field2(ground='sand'); r = Rig(c, 44, 64, level); h, b, L = r.h, r.b, r.L; r.lever = False; A = comes(h, Mob(c, 146, 64, 'crab'), L + 1, 1); B = comes(h, Mob(c, 176, 68, 'wolf'), L + 16, 1); G = Mob(c, 214, 63, 'cobra')
    def go():
        keys.say('FAR FROM ANY ROAD'); yield from h.stand(6); keys.stick(1); yield from h.go(8, 0); keys.stick(); yield from h.stand(4); keys.tap('light'); yield from shove(r); A.way = None; yield from bite(r); keys.tap('light'); yield from lean(r); yield from leans(r, 9); keys.tap('light'); yield from slaps(r, 1.2); gone(c, A); yield from r.away()
        keys.say('TOO SLOW ONCE: IT COSTS HIM'); B.held_ = True; B.way = None; B.show = 'wind'; yield from h.stand(4); B.show = 'hit'; x0 = B.x
        for q in range(5): B.x = lerp(x0, h.x + 14, (q + 1) / 5); B.lift = 8 * math.sin(math.pi * (q + 1) / 5); yield
        B.lift = 0; h.flash = 2; c.jolt = 3; h.act, h.i = 'hurt', 0
        for q in range(5): h.x -= 1; yield
        B.show = None; B.held_ = False; keys.stick(-1); yield from h.roll(-22, 11); keys.stick(); h.dir = 'right'; comes(h, B, L - 3, 1.7); comes(h, G, L + 16, 3.4); yield from h.stand(13)
        keys.press('heavy', 3); keys.say('BUT A ROAD LIES UNDER THE SAND'); yield from shove(r, 5); B.way = G.way = None; yield from bite(r); h.z = 1
        for q in range(24):
            s = q // 8; b.ang = 24 - 3 * s + math.sin(q * 1.7) * 1.2; b.bow = -(2 + 2.2 * s); x, u = end_of(r); h.x = lerp(h.x, x - 1, .3); h.lift = max(0, u - 5) if q > 3 else 0; h.act, h.i = 'boulderhead_drop', 0; b.shake = s > 1; keys.stage(s + 1) if q % 8 == 0 else None; B.shake = G.shake = s > 0; c.jolt = 2 if q % 8 == 0 else c.jolt; c.rise_('dirt', b.x + 20 + 14 * random.random() * (s + 1), h.y, 2, 1, life=16); yield
        B.shake = G.shake = 0; b.shake = 0; keys.let('heavy'); yield from lean(r, 1.2, up=5); tips(r, 1, [B, G]); c.flash = 2; c.stop = 2; G.vx = 4; yield from leans(r, 40); gone(c, B, 1); keys.tap('light'); keys.say('AND FLAT'); G.x = min(G.x, b.x + L * .6); yield from slaps(r, 1.5); gone(c, G); yield from r.beat('chop', 3, 6); yield from r.away(); keys.say(); yield from h.stand(22)
    return c.film(go(), n=230)
SCENES = dict(arms=arms, a_light=a_light, a_heavy=a_heavy, a_big=a_big, a_fight=a_fight, b_light=b_light, b_heavy=b_heavy, b_big=b_big, b_fight=b_fight, c_light=c_light, c_heavy=c_heavy, c_big=c_big, c_fight=c_fight); LEVELS = dict(a_big=(2,), a_fight=(3,), b_big=(2,), b_fight=(3,), c_big=(2,), c_fight=(3,))
