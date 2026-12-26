# bridgebreaker.py: the Bridgebreaker, sets a End Over End, b The Bridge Holds, c The Lever (agent/plans/weapons.txt), d Swing, Swing, Fall: the pick
# the beam is a thing of its own on the stage (Span): it stands on a point of the ground or hangs in his hand, bends, falls, rings
from arms import *
import itertools, keys
from show import Piece
EASE['drop'] = lambda t: t ** 3.6                         # a heavy thing: it hangs, then it is down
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
POSTS = ((15, 7.6, -.35), (24, 5.4, 0), (32, 7.8, .5), (39, 5.6, .9))            # stubs of the rail: where, how high, how far bent
def deck(w, v, L):                                      # level 3: a torn piece of an old road: tar, a line worn away, a lump of parapet, bent stubs, rebar out of the break
    i, j = int(w), int(v); torn = L - (0 if -1 < v < 2 else 2 + 4 * noise2(j // 2, 9)); arch = 7.8 - max(0, w - 7) * .7 if w < 12.5 else 4.4 + 1.2 * noise2(i // 3, 7) + (1.8 if 33 < w < 40 else 0)
    if w < 1.6 * noise2(j // 2, 4) or w > torn: return ('o' if w > torn + 2.6 else 'u') if 0 < w < torn + 5 and j in (-2, 3) else None
    if v < -3:
        for a, h, b in POSTS:
            e = w - a - b * (-3 - v) * .8
            if 0 <= e < 2.2 and v > -h: return 'W' if v < -h + 1.6 else 'y' if e < 1.2 else 'b'
        if w < 10 and v > -7.6 + 2.6 * noise2(i // 2, 21): return 'r' if v < -4.4 and i in (2, 3, 7) or v < -5.4 and i == 5 else 'y' if v < -6 or w < 1.5 else 'b' if noise2(i // 2, j, 5) > .25 else 'n'
        return
    if v > arch: return
    if v < -1.9: return 'b' if noise2(i // 3, 1, 8) > .66 else 'y' if noise2(i // 2, 3, 8) > .12 else 'W'
    if v < 2.4:
        if abs(v - .2) < .8 and (5 < w < 10 or 28 < w < 31): return 's'
        return 'k' if abs(w - 19 - v * 1.4 - 2 * noise2(j, 2)) < .7 or abs(w - 36 + v) < .6 else 'b' if soft(i, j * 2, 12) > .78 else 'n'
    if v > arch - 1.2: return 'n'
    return 'u' if soft(i + 5, j + 3, 8) > .7 else 'y' if v < 3.4 and noise2(i // 4, 6) > .45 else 'b'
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
        s.tail = Chain(4 if level < 3 else 3, 2.2, .5); s.shake = 0; s.fan = None; c.acts.insert(0, s); s.solid = False; s.fore = 1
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
            if s.c.t % (7, 9, 8)[s.l - 1] == 0: shed(s.c, s.l, *s.at(random.uniform(4, s.L - s.slide - 3)), 1, 0, 0)
    def ringing(s, k): s.ring, s.ringt = k, 1
    def draw(s, sc):
        if not s.on: return
        a = math.radians(s.true); j = (s.c.t % 2) * s.shake; k = math.cos(a) * s.L; b = -math.cos(a) * s.slide
        sc.flat(Cell({(round(b + k * i / 40), y): 'g' for i in range(41) for y in (0, 1, 2)}), s.x, s.y + 1)
        px = beam(s.l, s.true, s.slide, s.rev, s.f * s.flip, s.bow * s.f, s.ess * s.f, s.whip * s.f); px = px if s.fore == 1 else {(x, round(y * s.fore)): v for (x, y), v in px.items()}
        sc.put(Cell(px), s.x + j, s.y, lift=s.up, shadow=False, z=s.z)
        if s.tail.p:                                    # what hangs on it: a chain stub, a loose cable, the warning lamp
            X, Y = round(s.x), round(s.y - s.up)
            if s.l == 1: q = s.tail.px(X, Y, lambda k: 1.6, lambda k, c: 'o' if int(k * 9) % 2 else 'u')
            elif s.l == 2: q = s.tail.px(X, Y, lambda k: 1 if k < .8 else 2.4, lambda k, c: 's' if k > .8 else 'u')
            else:
                q = s.tail.px(X, Y, lambda k: 1, lambda k, c: 'n'); e = s.tail.p[-1]; on = s.c.t % 16 < 8; m = round(e[0]) - X, round(e[1]) - Y
                q.update({(m[0] + a, m[1] + b): ('W' if on and a < 1 and b < 1 else 'o' if on else 'r') for a in (-1, 0, 1) for b in (-1, 0, 1, 2)})
            sc.put(Cell(ink(q), s.l == 3), s.x + j, s.y, lift=s.up, shadow=False, z=s.z + .01)
STUFF = (('oouuw', 'flake', 'ssuu', 'dot'), ('yyybb', 'shard', 'lggw', 'leaf'), ('nnbby', 'chip', 'bnnu', 'chip'))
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
            if noise2(i, 61) > .55 and i: continue
            a, s = 3 + i * 9 + 7 * noise2(i, 62), -1 if noise2(i, 63) > .5 else 1; b = W * s
            for q in range(round((4 + 12 * noise2(i, 2) ** 2) * k)): px[round(a) * f, round(b)] = 'k'; px.setdefault((round(a) * f, round(b) + 1), 'n' if q < 5 else 'g'); b += s * (.2 + .7 * noise2(i, q)); a += 1.4 - noise2(q, i) * 1.6
    lay(c, px, x, y + 1, life)
def press(c, l, x, y, L, f, k=1):                       # the air the beam presses out: torn tongues of dust, thick at the tip, each its own way, none along the line
    t0 = c.t; n = round(9 + 3 * k); hi, lo = 'u', 'w'; T = [(.98, .35, 1, 21, 9), (.9, -1, .8, 15, 8), (.8, 1, .75, 17, 7), (.45, -1, .25, 10, 5), (.3, 1, .1, 9, 4)][:3 + (l > 1) + (k > .9)]
    def d(sc, t):
        q = (t - t0) / n
        if q >= 1: return
        o = 1 - (1 - q) ** 2.4
        for i, (a, sy, sx, far, h) in enumerate(T):
            px = {}; m = round((far * .8 + 4) * (.7 + .3 * k)); ox, oy = (L * a + sx * far * k * o) * f, sy * (4 + far * .55 * k * o)
            for e in range(-2, m):
                g = e / m; H = 1.25 * h * k * (1 - q) ** .6 * max(0, math.sin(math.pi * min(1, (g + .16) * .87))) ** .8 * (.55 + .8 * soft(e * 1.3, i * 9 + t0, 6))
                for z in range(round(H)):
                    if soft(e * .9 + (t - t0) * .5, z * 1.3 + i * 5, 3) < q * 1.25 - .35 + .25 * abs(z / max(1, H) - .45) * g: continue
                    px[round(e * sx * .98 * f), round(e * sy * .34) - z] = lo if z < H * .45 or H - z < 1.2 and q > .5 else hi
            if px: sc.put(Cell(px), x + ox, y + oy, shadow=False, z=.1 if sy > 0 else -1)
    c.each.append(d)
def plate_up(c, x, y, f, w=15, ang=62, life=22, seed=3, skin='road'):      # one slab of the old road, tipped up by the blow; it falls back on its face
    t0 = c.t; c.jolt = max(c.jolt, 3)
    def d(sc, t):
        q = t - t0
        if q < life: sc.put(Cell(block(w, 5, 8, ang * (min(1.12, .45 + .35 * q) if q < 3 else 1 if q < life - 4 else max(0, 1 - ((q - life + 4) / 4) ** 2)), skin, f, seed)), x, y, lift=-1, shadow=False, z=.1)
    c.each.append(d); shed(c, 3, x + 6 * f, y, 8, 6, 1.6, 2); later(c, life - 1, lambda: (c.dust(x + 6 * f, y, 5, f), c.dust(x + 12 * f, y + 2, 4, f)))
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
            if skin == 'turf': v = 'l' if j >= D - 1.5 or u > W - 2.5 or noise2(int(u) // 2, j, seed) > .9 else 'k' if noise2(int(u) // 3, j // 2, seed + 4) > .9 else 'g'
            elif skin == 'stone': v = 'n' if int(u) % 11 == 0 or j == round(D / 2) else 'y' if noise2(int(u) // 3, j // 2, seed) > .6 else 'b'
            else: v = 's' if skin == 'road' and abs(j - D / 2) < 1.1 and u % 13 < 8 else 'W' if j >= D - .5 else 'b' if noise2(int(u) // 2, j // 2, seed) > .84 else 'n'
            px[p] = v
    for m in range(round(T * 2)):
        for i in range(n + 1):
            u, q = i / 2, m / 2
            if q > T * (.6 + .55 * soft(int(u), seed, 3)) or u > W - 2.5 * noise2(int(q), seed + 1): continue
            v = ('l' if skin == 'turf' and noise2(int(u) // 2, seed) > .4 else 'g' if skin == 'turf' else 'y') if q < 1.2 else 'y' if noise2(int(u) // 3, int(q) // 2, seed + 2) > .86 else 'w' if noise2(int(u) // 2, int(q) // 2, seed) > .55 or q > T * .7 else 'u'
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
                for z in range(-1, 0 if cut_ else h): px[a * f, -z] = 'l' if z == h - 1 else 'g' if z >= h - 4 else 'k' if z == h - 5 and noise2(a // 2, 3) > .5 else 'w' if z < h * .35 or noise2(a // 2, z, 4) > .6 else 'u'
            sc.put(Cell({q: v for q, v in ink(px).items() if q[1] < 1}), x, y + (-5 if s < 0 else 9), shadow=False, z=0)
    c.each.append(d)
def wave(c, l, x, y, f, L, high, life=30): (breaker, askew, broken)[l - 1](c, x, y, f, L, high, life)
def breaker(c, x, y, f, L, high, life):                  # level 1: the turf runs away from the blow as one wave, its lip curls over, it breaks and lies there as clods
    t0 = c.t; go = 13
    def d(sc, t):
        q = t - t0
        if q > go + 9: return
        X = L * 1.15 * min(1, .1 + .9 * (q / go) ** .8); H = (high + 8) * min(1, .5 + q * .2) * (1 if q < go else max(0, 1 - (q - go) / 9)); px = {}; back = 30
        for a in range(-back, 13):
            sod = (a + q) // 9; split = (a + q) % 9 == 0
            if a <= 0: top, foot = H * ((a + back) / back) ** 1.15 * (.8 + .28 * noise2(sod, 5) if a < -8 else 1), 0
            else: top = H * (1 - .0052 * a * a); foot = H * (.3 + .1 * a) if a < 5 else H * (.8 - .07 * (a - 5))      # the lip: thick, it hooks down in front
            for z in range(round(foot), round(top) + 1): px[a, -z] = 'k' if split and z > top - 7 and a < 0 else 'l' if z > top - 1.6 else 'g' if z > top - 5 else 'k' if a > 0 and z < foot + 1.2 else 'w' if noise2(a // 2, z // 2, 4) > .4 else 'u'
        for a, n in ((3, 5), (7, 8), (11, 6)):
            for z in range(n): px[a + (z + q) // 3 % 2, -round(H * (.3 + .1 * a if a < 5 else .8 - .07 * (a - 5))) + z + 1] = 'w' if z % 4 else 'u'
        px = {(a * f, b): v for (a, b), v in ink(px).items() if b <= 1}; sc.put(Cell(px), x + X * f, y, shadow=False, z=.3)
        if q < go and q % 2: shed(c, 1, x + (X + 6) * f, y, H * .7, 3, 1.2, 1.2); c.burst('dirt', x + (X + 5) * f, y, 4, 3, 1.3, lift=1.6, shape='chip', rest=18, glow=False)
        if q == go: press(c, 1, x + (X - 14) * f, y, 16, f, .8); c.burst('dirt', x + (X + 4) * f, y, 8, 12, 2, lift=2, shape='chip', rest=26, glow=False); c.jolt = 3
    c.each.append(d)
def askew(c, x, y, f, L, high, life):                    # level 2: the paving goes over like cards, stone by stone, and stays askew
    t0 = c.t; S = [(i * 11 + 3 * noise2(i, 3), (13 + 5 * noise2(i, 4)) * high / 15 * (.8 + .5 * math.sin(math.pi * i / (L / 11))), 40 + 34 * noise2(i, 5), -5 + 9 * (i % 2)) for i in range(round(L / 11))]
    def d(sc, t):
        for i, (a, w, an, side) in enumerate(S):
            q = t - t0 - i * .9
            if 0 <= q < life: sc.put(Cell(block(w, 5, 7, an * (min(1.15, .4 + .4 * q) if q < 2 else 1 + .05 * math.sin(q * 1.3) * max(0, 1 - q / 9) if q < life - 5 else (life - q) / 5), 'stone', f, i)), x + a * f, y + side, lift=-1, shadow=False, z=0)
    c.each.append(d)
    for i in range(len(S)): later(c, i, lambda i=i: shed(c, 2, x + (6 + i * 11) * f, y, 8, 3, 1.5, 1.9))
def broken(c, x, y, f, L, high, life):                   # level 3: the road breaks at its crest: two halves lean at each other over a black gap, rail torn, the paving slides off them
    t0 = c.t; life += 8; W1, W2 = L * .5, L * .34; A1, A2 = 42, 27; T = 8
    def half(W, ang, g, seed, posts):
        px = dict(block(W, T, 10, ang, 'tar', g, seed)); a = math.radians(ang); u0, u1 = math.cos(a), math.sin(a)
        for u in range(3, round(W), 1):
            if 11 < u % 27 < 18 and noise2(u // 27, seed, 5) > .3: px[round(u * u0) * g, round(-u * u1) - 5] = px[round(u * u0) * g, round(-u * u1) - 4] = 's'
        for i, (u, h, b) in enumerate(posts):           # the rail: stubs, each bent its own way, one still drags a length of the bar
            for z in range(h): px[round(u * W * u0 + b * z * .5) * g, round(-u * W * u1) - 10 - z] = 'W' if z > h - 3 else 'y'; px[round(u * W * u0 + b * z * .5) * g + 1, round(-u * W * u1) - 10 - z] = 'b'
            if i == 1:
                for e in range(13): px[round(u * W * u0 + b * h * .5 + e * .9) * g, round(-u * W * u1) - 9 - h + round(.07 * e * e)] = 'u' if e % 5 else 'r'
        for n in (-6, -1, 4):                           # rebar out of the break
            for e in range(5 + (n + 6) // 3): px[round((W + e - 2) * u0 + e * .15 * n) * g, round(-(W + e - 2) * u1 + n + e * e * .12)] = 'o' if e > 4 else 'u'
        return ink(px)
    P1, P2 = ((.2, 8, -.3), (.47, 9, .5), (.8, 5, .9)), ((.3, 6, .6), (.62, 9, -.7))
    def d(sc, t):
        q = t - t0
        if q >= life: return
        up = min(1.1, .3 + .32 * q) if q < 3 else 1 + .03 * math.sin(q * 1.3) * max(0, 1 - q / 10) if q < life - 6 else max(0, 1 - ((q - life + 6) / 6) ** 2)
        pit = {}                                        # what it stood on: earth torn up under both halves, black where they came apart
        for a in range(4, round(L * .9)):
            m = min(a * math.tan(math.radians(A1 * up)), (L * .93 - a) * math.tan(math.radians(A2 * up))); g = L * .37 < a < L * .66; H = m * (.75 if not g else .3 + .25 * noise2(a // 3, 5)) + 2
            for z in range(-3, round(H)): pit[a * f, -z] = 'k' if g and z < H - 3 or z < 1 or noise2(a // 3, z // 3, 6) > .86 else 'w' if noise2(a // 2, z // 2, 4) > .4 else 'u'
        sc.put(Cell(pit), x, y, shadow=False, z=.1)
        sc.put(Cell(half(W2, A2 * up, -f, 4, P2)), x + L * .93 * f, y - 2, shadow=False, z=.2); sc.put(Cell(half(W1, A1 * up, f, 9, P1)), x, y + 2, shadow=False, z=.35)
        for i in range(5):                              # paving that lets go of the slope and slides down it
            b = q - 4 - i * 3.2; g, W, A, X = ((f, W1, A1, x), (-f, W2, A2, x + L * .93 * f))[i % 2]
            if 0 <= b < 16: u = max(-9, W * (.85 - .1 * i) - .34 * b * b); r = math.radians(A * up); sc.put(Cell(block(7, 3, 5, A * up if u > 0 else 6, 'tar', g, i)), X + u * math.cos(r) * g, y + 3, lift=max(0, u * math.sin(r)) + 5 * (u > 0), shadow=False, z=.5)
        if q == life - 2: press(c, 3, x + (0 if f > 0 else -L), y, L, 1, 1); c.jolt = 5
    c.each.append(d)
    for i in range(6): later(c, i, lambda i=i: (shed(c, 3, x + (L * .5 + 6 * i - 15) * f, y, high + 8, 4, 1.7, 2.1), c.burst('dirt', x + i * L / 6 * f, y, 3, 4, 1.5, lift=2, shape='chip', rest=20, glow=False)))
class Fan:                                               # the way of a blow, made of the beam. fall: plates with rivet rows, straight edged; band: the loved riveted band, bent twice; lever: the beam fanned from a point
    def __init__(s, c, b, kind='fall', n=5, thick=1, base=7): s.c, s.b, s.kind, s.n, s.thick, s.base = c, b, kind, n, thick, base; s.a = [b.true]; s.p = [(b.x, b.y, b.up)]; s.over = None; s.z = -.05; s.seen = []; c.each.append(s.draw)
    def step(s): s.a.append(s.b.true); s.p.append((s.b.x, s.b.y, s.b.up))
    def end(s): s.over = s.c.t if s.over is None else s.over
    def draw(s, sc, t):
        if s.over is None: s.step()
        age = 0 if s.over is None else t - s.over
        if age > s.n: return
        a0, a1 = s.a[0], s.a[-1]; top = 16 + 36 * abs(math.sin(math.radians(a1))) if s.kind == 'fall' else 999; a0 = a1 + max(-top, min(top, a0 - a1)) * (1 - age / (s.n + 1) if s.kind == 'fall' else 1 - .7 * age / (s.n + 1) if s.kind == 'lever' else 1); span = a1 - a0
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
    def fall(s, k, r, L, l, cut_, span, u, v):           # a wall on its way down: two dark plates, edges straight, the older one coming apart
        n = 2; q = k * n; i = min(1, int(q)); half = math.radians(span / n / 2); m = (q - i - .5) * 2 * half; rim = (L + 1) * math.cos(half) / max(.5, math.cos(m)) - (1 - i) * 2
        if r > rim or k < cut_ * 1.3 or i == 0 and soft(u * .8, v * .8, 7) < .34 + .3 * (1 - q) + cut_: return
        edge = (m + half) * r; w = 2 * half * r; mid = abs(edge - w / 2)
        if edge < 1.2 and r > 10: return 'k'
        if l == 1: return 'b' if r > rim - 2.2 else ('s' if i else 'u') if int(r) % 7 == 4 and (mid < 1 if w < 9 else abs(mid - w * .26) < .9) else 'n'
        if l == 2:
            z = w * abs((r % 13) / 13 * 2 - 1); return ('y' if i else 'b') if edge < 2.4 or r > rim - 1.8 or abs(edge - z) < .9 and w > 5 else 'n'
        if r > rim - 1.6: return 'y' if i else 'b'
        if r > rim - 5 and noise2(int(edge) // 2, i, 5) > .6: return 'b'
        return ('s' if i else 'u') if mid < 1 and (12 < r < 17 or 31 < r < 36) else 'b' if soft(u, v, 12) > .8 else 'n'
    def band(s, k, r, L, l, cut_, span, u, v):           # the beam bent on its way: a web down to the beam itself, a tail that tears into planks
        T = (4.5, 6, 6.5)[l - 1] * s.thick; mid = L * .86 + (s.thick - .4) * 5 * math.sin((k * 1.25 - .1) * math.tau); w = T * (.2 + .8 * math.sin(math.pi * min(1, k * .62 + .06))) * (1 - .5 * cut_); d = r - mid; arc = k * span / 57.3 * mid
        low = -w - (mid - w - 9) * max(0, (k - .74) / .26) ** 2.6; first = max(0, 1 - 150 / span) if l == 3 else 0
        if d > w or d < low or k < first + cut_ * 1.15 * (1 - first) + .08 * soft(u, v, 4): return
        e = min(w - d, d - low); tail = (k - first) / (1 - first)
        if l == 1: return ('W' if k > .45 else 'y') if d > 0 and e < 1.8 else 'n' if e < 1.3 or k < .16 else 's' if abs(d) < .9 and arc % 9 < 2 + 4 * s.thick * (s.thick > .8) else 'b' if d > -w * .3 else 'n'
        if l == 2: return ('W' if d > 0 or k > .7 else 'y') if e < 2 else ('W' if k > .5 else 'y') if abs(d - (w - 2) * (1 - abs((arc % 13) / 13 * 2 - 1) * 2)) < 1.1 else 'n' if k > .55 or d < -w else '#'
        aw = arc + 5 * math.sin(arc * .33) + 3 * soft(arc * .3, 1, 8); plank = int(aw / 11)
        if tail < .5 and (aw % 11 < 5 - tail * 9 or abs(d + 3 * noise2(plank, 3) - 1.5) > w * (.45 + tail)): return
        if d > w - 1.5: return 'y' if noise2(plank, 5) > .3 else 'b'
        if abs(d) < .9 and int(arc / 13) % 3 == 1 and arc % 13 < 7: return 's'
        return 'b' if e < 1.4 or soft(int(arc * .5), int(d), 9) > .72 else 'n'
    def lever(s, k, r, L, l, cut_, span, u, v):          # one torn sheet: its lines run round, the earth it tore up rides in its tail
        lo = L * (.62 - .5 * k ** 1.6); rim = L + 1 - (1 - k) * 5 * noise2(int(k * 9), 7)
        if r < lo or r > rim or k < cut_ * 1.1 + .22 * soft(r * 1.5, 3, 4) or k < .55 and soft(r * 1.2, k * span / 7, 8) < .52 - k * .6 + cut_ * .3: return
        g = (r - lo) / max(1, rim - lo)
        if r > rim - 2.4: return ('W' if k > .5 else 'y') if l < 3 else 'y' if k > .3 else 'b'
        if k < .3: return 'u' if noise2(u // 2, v // 2, 5) > .4 else 'w'
        if l == 1: return 's' if abs(g - .55) < .05 and k > .5 else 'b' if g > .45 else 'n'
        if l == 2: return 'y' if abs(g - .5) < .06 or abs(g - .12) < .05 else 'b' if k > .75 and int(k * span / 6) % 2 else 'n'
        return 's' if abs(g - .5) < .05 and int(k * span / 9) % 3 == 1 else 'b' if g > .82 or soft(r * 1.5, k * 9, 6) > .76 else 'n'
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
def landed(r, k=1, press_=1, n=9, light=False):
    c, b, l = r.c, r.b, r.l; f = r.h.f; b.ang = 0; b.up = HALF[l - 1] - 1; c.jolt = round((2, 3, 4)[l - 1] * k); press(c, l, b.x, b.y, r.L, f, (.65, .85, 1.1)[l - 1] * press_); trench(c, l, b.x, b.y, r.L, f, .9 * k)
    for q in (.2, .55, .92): shed(c, l, b.x + r.L * q * f, b.y, 5, round((4, 6, 8)[l - 1] * k), 1.5, 1.7)
    hit = under(r, 5); [(flat(c, g, n, k), setattr(g, 'y', min(g.y, b.y - 1.5))) for g in hit]; c.stop = max(c.stop, 1 if hit else 0); b.ringing((.8, 1.3, 1.5)[l - 1] * k)
    if light and l == 2: rows(c, b.x, b.y, r.L, f, .62, 15)                                   # the earth comes up through its windows and holds what lies there
    if light and l == 3: plate_up(c, b.x + (r.L + 1) * f, b.y, f)                             # the road breaks at its tip: one slab goes up
    return hit
def shoulder(r, n=4, up=3):                             # out of nothing over his shoulder, then stood on its end before him
    h, b = r.h, r.b; b.f = h.f; b.on = True; b.hand = False; b.z = .35; b.rev, b.flip, b.slide = False, 1, 0; b.x, b.y, b.up, b.ang = h.x - 4 * h.f, h.y, 9, -152; h.c.dust(h.x, h.y, 3, h.f)
    yield from r.beat('cleave', 0, n, ang=-122, how='both', pos=(h.x - 1 * h.f, h.y, 11))
    yield from r.beat('boulderhead_drop', 0, up, ang=-97, how='out', pos=(h.x + 10 * h.f, h.y + 1, 0))
def fall(r, n=None, clip='thrust', k=1, body=None, press_=1, more=0, drop=0, light=False):     # it goes over by itself, slow, then all at once; the heavier it is the longer it hangs
    b = r.b; fan = None; n = (n or 5) + (0, 2, 4)[r.l - 1]
    def each(q):
        nonlocal fan
        if q == n - 4: fan = Fan(r.c, b, 'fall', 2, base=4); fan.a = [b.true]
        if body: body((q + 1) / n)
    yield from r.beat(clip, 1, n, ang=0, how=('hang', 'into', 'drop')[r.l - 1], each=each, pos=(b.x + drop * r.h.f, b.y, HALF[r.l - 1] - 1)); fan.end(); return landed(r, k, press_, light=light)
def hoist(r, n=8, side=0, hang=0, throw=True):   # (level 3 is a step slower)
    n += (0, 0, 2)[r.l - 1]; yield from hoist_(r, n, side, hang, throw)
def hoist_(r, n, side, hang, throw):          # under its near end, up and along it hand over hand, till it stands on the far one
    c, h, b, L = r.c, r.h, r.b, r.L; f = h.f; h.lift = 0; b.z = .35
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
def knees(g, n):                                        # a big one that took it: it goes down, sways, and comes up again
    for q in range(n): t = q / n; g.sq = 1 - .26 * math.sin(math.pi * min(1, t * 1.15)) ** .5; g.lean = -.2 * g.f * math.sin(q * .5) * (1 - t); g.shake = q < 6; yield
    g.sq, g.lean, g.shake = 1, 0, 0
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
    c = Field2(); r = Rig(c, 14, 66, level); h, b, L = r.h, r.b, r.L; P = 24; A = comes(h, Mob(c, 62, 66, 'crab'), 28); B = Mob(c, 168, 66, 'skeleton'); B.way = lambda: (P + L * 3 - 13, 66); B.speed = .45
    D = Mob(c, 4, 64, 'wolf', 'right'); D.hidden = True
    def go():
        keys.say('IT FALLS ITS WHOLE LENGTH'); yield from h.stand(7); keys.tap('light'); yield from shoulder(r); yield from fall(r, light=True); yield from r.beat('thrust', 2, 3 + level)
        keys.say('UNDER THE NEAR END, OVER IT GOES'); keys.tap('light'); keys.stick(1); yield from hoist(r); yield from fall(r, light=True); yield from r.beat('thrust', 2, 2 + level)
        keys.say('AND HE COMES DOWN WITH IT'); keys.tap('light'); yield from hoist(r); gone(c, A) if not A.hidden else None; yield from fall(r, 6, body=boots(r), k=1.2, light=True); yield from ridden(r); gone(c, B, 1); keys.stick(); yield from off(r, 4 * h.f); yield from h.stand(3)
        D.hidden = False; D.x = h.x - 74; comes(h, D, 30, 1.1); yield from h.stand(3, 'left'); keys.say('HELD: FLIP ON FLIP'); keys.press('light'); keys.stick(-1); yield from shoulder(r, 5, 4); yield from fall(r, 6, light=True); yield from r.beat('thrust', 2, 2)
        D.way = None; yield from hoist(r, 9); D.vx *= .6; keys.say('THE STICK BENDS THE WAY'); keys.stick(-1, 1); yield from r.beat('thrust', 0, 7, ang=-91, side=9, pos=(b.x, b.y + 9, 0), how='both'); D.y += 6; keys.stick(-1); yield from fall(r, 6, light=True); keys.let('light'); yield from ridden_not(r); keys.stick(); keys.say(); gone(c, D, -1) if D.hits else None
        yield from r.away(); yield from h.stand(16)
    return c.film(go(), n=(163, 176, 204)[level - 1])
def ridden_not(r):                                      # the end of a chain he did not ride: it bounces once and hums under his hand
    b = r.b
    for q in range(7): r.h.act, r.h.i = 'thrust', 2 if q < 4 else 3; b.up = HALF[r.l - 1] - 1 + 2.4 * abs(math.sin(q)) * .7 ** q; b.ang = -2 * math.sin(q) * .7 ** q; yield
def a_heavy(level):
    c = Field2(); r = Rig(c, 12, 66, level); h, b, L = r.h, r.b, r.L; A = comes(h, Mob(c, 56, 66, 'crab'), 27); B = Mob(c, 122, 64, 'skeleton'); D = Mob(c, 146, 70, 'imp'); D.hidden = level == 1
    def go():
        keys.say('A LIGHT LAYS IT DOWN'); yield from h.stand(8); keys.tap('light'); yield from shoulder(r); yield from fall(r, light=True); yield from r.beat('thrust', 2, 3)
        keys.tap('heavy'); keys.say('HEAVY: IT STANDS, HANGS A BREATH'); comes(h, B, (36, 46, 46)[level - 1], .4); yield from hoist(r, 8, hang=7); gone(c, A); keys.say('AND FALLS LIKE A TREE'); yield from fall(r, 7, k=1.3); felled(r); yield from ridden_not(r); yield from r.beat('thrust', 3, 4); yield from r.away()
        yield from h.stand(5); E = [comes(h, Mob(c, 142, 64, 'crab'), 24 + 4 * level, 1.2), comes(h, Mob(c, 170, 68, 'wolf'), 49 + 5 * level, 1.3)]; D.hidden = D.hidden or level == 1; [gone(c, g) for g in (B, D) if g.hits]
        keys.stick(-1); yield from h.go(-(h.x - 14), 0, True); keys.stick(); h.dir = 'right'; keys.press('heavy', 3); keys.say('HELD: HE CARRIES IT UPRIGHT'); yield from upright(r, 34, 20); [setattr(g, 'way', None) for g in E]; keys.let('heavy'); keys.stick(); keys.say('LET GO, IT FALLS WHERE HE LOOKS')
        yield from r.beat('boulderhead_drop', 0, 3, ang=-98, how='out'); yield from fall(r, 6, k=1.6, press_=1.3, drop=6); felled(r, 1.3); yield from slapped(r); [gone(c, g, 1) for g in under(r, 8)]; keys.say(); yield from r.beat('thrust', 3, 5); yield from r.away(); yield from h.stand(20)
        [gone(c, g) for g in E if not g.hidden and g.hits]; yield from h.stand(16)
    return c.film(go(), n=(182, 190, 200)[level - 1])
def upright(r, n, dx):                                  # held: on his shoulder, on its end, step by step; it sways after his steps
    h, b, c = r.h, r.b, r.c; b.f = h.f; b.on = True; b.rev, b.flip, b.slide = False, 1, 0; b.z = .35; b.x, b.y, b.up, b.ang = h.x - 4 * h.f, h.y, 6, -140; x0 = h.x
    for k in range(n):
        t = max(0, (k - 5) / (n - 5)); h.x = x0 + dx * h.f * t; h.act, h.i, h.own = ('cleave', 0, None) if k < 5 else ('carry', k // 4 % 6, None); up = 19 + (k // 4 % 3 == 1)
        b.x = h.x + (1 if k < 5 else 2) * h.f; b.y = h.y; b.up = lerp(8, up, min(1, k / 6)); b.ang = lerp(-140, -91, min(1, k / 6)) if k < 7 else -91 + 3.4 * math.sin((k - 7) * .5); b.whip = 2.2 * math.sin((k - 7) * .5 - .9) if k > 7 else 0
        if k in (n // 3, 2 * n // 3, n - 9): keys.stage((n // 3, 2 * n // 3, n - 9).index(k) + 1); shed(c, r.l, *b.at(r.L * .8), 5, 1, .6); c.dust(h.x, h.y, 4 + k // 9, h.f); c.jolt = 1
        if k == 6: keys.stick(h.f)
        yield
    b.whip = 0
def slapped(r):                                         # its end jumps off the ground, hangs, and slaps a second time: a second hit
    b, c = r.b, r.c; yield from r.beat('thrust', 2, 2)
    for q in range(11):
        r.h.act, r.h.i = 'thrust', 1 if q < 6 else 2; b.ang = -21 * math.sin(math.pi * min(1, ((q + 1) / 9) ** .8)); b.whip = -2 * math.cos(q * .5) if q < 8 else 0
        if q == 8: press(c, r.l, b.x, b.y, r.L, r.h.f, 1); shed(c, r.l, b.x + r.L * r.h.f, b.y, 3, 8, 1.8, 2); b.ringing(1.5); c.jolt = 4; [g.hit(0, 0, 0, 10, size=1.2) for g in under(r, 8)]
        yield
    b.ang = 0
def a_big(level):
    c = Field2(); r = Rig(c, 18, 66, level); h, b, L = r.h, r.b, r.L; G = comes(h, Mob(c, 92, 66, 'banger', hp=40), 40, .5)
    def go():
        keys.say('THE BIG ONE HOLDS IT UP'); yield from h.stand(14); keys.tap('light'); yield from shoulder(r); G.held_ = True; b.ang = -97; yield from r.beat('thrust', 1, 4, ang=-38, how='hang'); G.hit(.6, 0, 0, 12); G.held_ = True; c.jolt = 3; b.ringing(2); shed(c, level, *b.at(L * .7), 9, 1.8)
        for q in range(8): h.act, h.i = 'thrust', 2; b.ang = -38 + 2 * math.sin(q * 1.7); G.shake = 1; G.x = min(G.x, b.x + L * .79 + 6); yield
        G.shake = 0; keys.say('SO HE RUNS UP IT AND BRINGS IT DOWN'); keys.stick(1); x0 = h.x; h.z = 1
        for q in range(12):                             # three steps on the truss itself, it gives under each
            st = q % 4; e = (q // 4 + min(1, (st + 1) / 3)) / 3; h.act, h.i = 'run', (q // 2) % 6; h.x = lerp(b.x + 1, b.x + L * .72, e); b.bow = 2.6 * (st == 2) + 1.4 * (st == 3); b.ang = -38 + 1.6 * (st == 2); G.shake = st == 2; top = (h.x - b.x) * math.tan(math.radians(-b.ang)) + HALF[1] / math.cos(math.radians(b.ang)); h.lift = max(0, top - 6 - b.bow * .6); G.x = min(G.x, b.x + L * .79 + 6)
            if st == 2: c.jolt = 1; shed(c, 2, h.x, h.y, h.lift, 3, .8, .5); b.ringing(1)
            yield
        G.shake = 0; b.bow = 0; l0, x1 = h.lift, h.x
        fan = Fan(c, b, 'fall', 4, base=5)
        for q in range(4): t = EASE['into']((q + 1) / 4); h.act, h.i = 'boulderhead_drop', 0; b.ang = -38 * (1 - t); h.lift = lerp(l0 + 4, 12, t); yield
        fan.end(); landed(r, 1.3); flat(c, G, 30, 2); keys.stick(); yield from ridden(r); yield from off(r, -30); b.on = True; b.ang = 0; b.up = 5; yield from r.beat('move', 2, 5, go=-2)
        keys.tap('heavy'); keys.say('HEAVY: THE SAME, OUT OF THE LAND'); yield from hoist(r, 9, hang=7); G.held_ = False; G.x = max(G.x, b.x + 14); yield from fall(r, 7, k=1.4); felled(r); c.jolt = 6; G.under = 0; G.hit(4, 0, 0, 40, size=2); yield from ridden_not(r); yield from r.beat('thrust', 3, 4); yield from r.away(); keys.say(); yield from h.stand(20); gone(c, G); yield from h.stand(24)
    return c.film(go(), n=159)
def a_fight(level):
    c = Field2(ground='heath'); r = Rig(c, 20, 64, level); h, b, L = r.h, r.b, r.L; A = comes(h, Mob(c, 96, 64, 'wolf'), 28, .8); B = comes(h, Mob(c, 140, 68, 'skeleton'), 48, .35); G = comes(h, Mob(c, 210, 62, 'ogre'), 30, .55)
    def go():
        keys.say('THREE COME OVER THE HEATH'); yield from h.stand(8); keys.stick(1); yield from h.go(10, 0); keys.tap('light'); yield from shoulder(r); yield from fall(r, light=True); yield from r.beat('thrust', 2, 2); keys.tap('light'); yield from hoist(r); yield from fall(r, k=1.1, light=True); gone(c, A); B.under = 0; yield from r.beat('thrust', 2, 2); yield from r.away()
        keys.say('HE STEPS OUT OF THE WAY'); G.show = 'wind'; G.held_ = True; yield from h.stand(5); G.show = 'hit'; keys.stick(-1); yield from h.roll(-52, 12); G.show = None; G.held_ = False; c.thud(G.x - 14, G.y, .8); yield from h.stand(3, 'right'); comes(h, G, L + 6, .7); comes(h, B, L * .5, .7)
        keys.press('heavy', 3); keys.say('AND CARRIES IT TO THEM'); yield from upright(r, 34, 14); keys.let('heavy'); keys.stick(); yield from r.beat('boulderhead_drop', 0, 3, ang=-98, how='out'); G.held_ = True; yield from fall(r, 6, k=1.7, press_=1.3, drop=6); c.stop = 2; felled(r, 1.3); G.hit(4, 0, 0, 34, size=2); c.go(knees(G, 30)); [gone(c, g) for g in (B,)]; yield from slapped(r); yield from r.beat('thrust', 3, 3)
        keys.tap('light'); keys.stick(1); keys.say('ONCE MORE, WITH BOTH BOOTS'); G.x = max(G.x, b.x + L + 16); yield from hoist(r, 7); G.x = min(G.x, b.x + L - 4); yield from fall(r, 5, body=boots(r), k=1.4); G.under = 0; G.hit(3, 0, 0, 20, size=2); yield from ridden(r); gone(c, G); keys.stick(-1); yield from off(r, -14); keys.stick(); keys.say(); yield from h.stand(18)
    return c.film(go(), n=207)
# set b: The Bridge Holds
def wall(r, n=4):                                       # heaved upright before him: this is the wall
    h, b = r.h, r.b; b.f = h.f; b.on = True; b.hand = False; b.z = .35; b.rev, b.flip, b.slide, b.bow, b.whip = False, 1, 0, 0, 0; b.x, b.y, b.up, b.ang = h.x + 3 * h.f, h.y, 6, -140; r.load = 0; h.act = 'back'; n += (0, 0, 2)[r.l - 1]
    yield from r.beat('back', 0, n, ang=-90, how='both', pos=(h.x + (16, 18, 20)[r.l - 1] * h.f, h.y + 2, 0)); b.z = .7; r.c.thud(b.x, b.y, .35); r.c.jolt = 2
    if r.l == 3: lay(r.c, {(a, o): 'k' if noise2(a // 2, o, 3) > .5 else 'n' for a in range(-9, 11) for o in range(-3, 4) if (a / 10) ** 2 + (o / 3.5) ** 2 < .6 + .6 * noise2(a // 2, o // 2, 7)}, b.x, b.y + 1); r.c.jolt = 4; shed(r.c, 3, b.x, b.y, 3, 7, 1.4, 1.8)
def shoulder_back(r, a1, clip, n, lift=None):           # out of the wall and over his shoulder, behind him all the way, into the hand that swings it
    h, b = r.h, r.b; load = r.load; b.z = .35; b.hand = False; h.act, h.i, h.own, h.shift = clip, 0, None, (0, 0); g = h.hand(); x0, u0, a0 = b.x, b.up, b.ang
    def each(q): t = (q + 1) / n; e = EASE['both'](t); b.x = lerp(x0, h.x + g[0], e); b.up = lerp(u0, -g[1] + h.lift, e) + 9 * math.sin(math.pi * t); b.y = h.y; b.slide = 5 * e
    yield from r.beat(clip, 0, n, ang=a1, bow=-3 * load, how='both', lift=lift, each=each); b.grab(); b.slide = 5; b.z = .35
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
def swing(r, a0, a1, clip, k, n=3, go=6, up=0, after=18, cut=40, also=None):      # the blow itself: the tip lags the hands, whips past them, the band hangs where it went
    c, b = r.c, r.b; thick = .55 + .2 * r.load + (.12 * r.l if r.load else 0); amp = (5 + 2.5 * r.load) * (1 if a1 > a0 else -1); fan = Fan(c, b, 'band', 5, thick); fan.a = [b.true]; b.z = .7; hits = []
    def each(q):
        b.whip = -amp * math.sin(math.pi * (q + .6) / n); b.bow = 0; also(q) if also else None
        if q == n // 2: hits.extend(smite(r, r.L + 6, k, up, cut)); tipd = b.at(r.L); shed(c, r.l, *tipd, 5 + 3 * r.load, 1.8 + .5 * r.load, 1.4)
    yield from r.beat(clip, 1, n, ang=a1, how='line', go=go, each=each); fan.end(); b.whip = amp * .6; yield from r.beat(clip, 2, 3, ang=a1 + after * (1 if a1 > a0 else -1), how='out', whip=0); r.load = 0; return hits
def sweep(r, up=0):                                     # 1 out of the wall into the flat sweep: what bent it goes with it
    b, h, c = r.b, r.h, r.c; load = r.load; h.shift = (0, 0); yield from shoulder_back(r, -158, 'sweep', (4, 4, 6)[r.l - 1]); yield from flung(r, up)
def flung(r, up=0, go=6, also=None, slab=24):                               # the sweep itself and what its level adds
    b, h, c = r.b, r.h, r.c; load = r.load; yield from swing(r, -158, 48, 'sweep', 1 + .5 * load, up=up + (3 if load > 1 else 0), go=go, also=also)
    if load and r.l == 2: b.z = .7; yield from swing(r, 66, -34, 'back', .9, n=2, go=3, after=8, cut=-40)                      # the lattice springs back by itself: a second blow
    if load and r.l == 3:                               # its nose goes into the road: a slab stands up there, and two stubs of the rail stick in the ground
        x, y, _ = b.at(r.L - b.slide); plate_up(c, x - 4 * h.f, h.y + 4, h.f, 17, 66, slab); [stub(c, x + (4 + 11 * i) * h.f, h.y + 9 - 13 * i, h.f, i) for i in range(2)]; yield from r.beat('sweep', 3, 3)
def stub(c, x, y, f, i, life=30):                       # a post off the rail, it comes down on its point and stays stuck
    t0 = c.t
    def d(sc, t):
        q = t - t0
        if q > life: return
        k = min(1, q / (7 + 2 * i)); up = 30 * (1 - k) * (.4 + k) + 14 * math.sin(math.pi * k); an = 260 * (1 - k) + 62 + 14 * i if q <= life - 4 else 20; px = ink(shape(lambda a, b: ('W' if a > 6 else 'y' if b < 0 else 'b') if 0 <= a < 9 and abs(b) < 1.3 else None, -an if f > 0 else an - 180, (11, 11)))
        sc.put(Cell(px if k < 1 else {p: v for p, v in px.items() if p[1] <= 0}), x - (1 - k) * 22 * f, y, lift=up, shadow=False, z=.2)
        if q == 7 + 2 * i: c.dust(x, y, 4, f)
    c.each.append(d)
def backsweep(r):                                       # 2 dragged first, its end ploughs; then back over the same ground
    c, b, h = r.c, r.b, r.h; b.z = .7
    def drag(q): x, y, u = b.at(r.L - 2); c.burst(('spark', 'ember', 'spark')[r.l - 1], x, y + 2, 1, 2, 1.5, -90, 120, lift=1.2, life=9); c.burst('dirt', x, y + 2, 1, 2, 1, lift=1.6, shape='chip', rest=12, glow=False); c.gouge(x, y + 4, 20, 7) if q % 2 == 0 else None
    yield from r.beat('back', 0, 5, ang=98, how='both', each=drag, go=2); yield from swing(r, 98, -112, 'back', 1.2, go=5, cut=-40, after=14)
def across(r, dist=16):                                 # 3 set down across his way, shoulder in, a tile ahead: the turf heaps up before it
    c, h, b, L = r.c, r.h, r.b, r.L; f = h.f; b.hand = False; b.z = 16; h_ = h; yield from r.beat('shove_stab', 0, 4, ang=-90 - (0 if b.ang > -100 else 0), how='both', slide=L * .5, pos=(h.x + (15, 17, 19)[r.l - 1] * f, h.y, 6)); c.jolt = 2; c.dust(b.x, b.y + 10, 5, f); c.dust(b.x, b.y - 14, 5, f); t0 = c.t; bx = b.x; hold = []
    def pile(sc, t):
        k = t - t0
        if k > 26: return
        grow = min(1, .2 + k / 6) * (1 if k < 18 else (26 - k) / 8)
        for n, (o, h, w, dx) in enumerate(((-.42, 5, 9, 5), (-.2, 9, 13, 0), (.04, 12, 16, 3), (.3, 8, 12, -1), (.46, 4, 8, 6))):      # what it ploughed up: five clods, none like the other
            H = (h + r.l) * grow; px = {}
            for a in range(w):
                top = H * math.sin(math.pi * min(1, (a + 1.4) / (w + 1))) ** .7 * (.75 + .5 * noise2(a // 3, n))
                for z in range(round(top)): px[a * f, -z] = 'l' if z > top - 1.6 and noise2(a // 2, n, 3) > .35 else 'g' if z > top - 4 else 'u' if noise2(a // 2, z // 2, n) > .55 else 'w'
            if px: sc.put(Cell(ink(px)), (pile.x if not (b.on and not b.hand and k < 14) else b.x + 3 * f) + dx * f, h_.y + o * L * .8 + 4, shadow=False, z=3)
        if b.on and k < 14: pile.x = b.x + 5 * f
    pile.x = b.x + 5 * f; c.each.append(pile); furrow = {}
    for o0, w in ((-round(L * .3), 2.6), (round(L * .32), 3.4)):
        for a in range(round(dist) + 7):
            e = w * min(1, (a + 1) / 11) * (.2 + 1.3 * soft(a, o0, 4))
            for o in range(-5, 6):
                if abs(o) <= e: furrow[a * f, o0 + o + round(1.6 * soft(a, 2, o0))] = 'k' if o < -e * .5 else 'w' if noise2(a // 3, o, 5) > .3 else 'u'
                elif abs(o) < e + 1.3 and noise2(a // 2, o0) > .4: furrow[a * f, o0 + o + round(1.6 * soft(a, 2, o0))] = 'g'
    lay(c, furrow, bx - 4 * f, h.y, 46)
    def each(q):
        for g in ahead(c, 30, L * .5): hold.append(g) if g not in hold else None; g.x = max(g.x * f, (b.x + (9 + g.w * .5) * f) * f) * f; g.stunned = 9; g.flash = 1 if q == 0 else g.flash
        shed(c, r.l, b.x + 4 * f, b.y + random.uniform(-14, 14), 3, 3, 1.4, 1.2, 0 if f > 0 else 180, 120)
    smite(r, 34, .8); yield from r.beat('shove_stab', 1, 7, go=dist, pos=(b.x + dist * f, b.y, 6), how='out', each=each); [g.hit(2.2 * f, 0, 2.5, 18, spin=14) for g in hold if not g.hidden]; c.jolt = 3; yield from r.beat('shove_stab', 2, 5, bow=0)
def reared(r, k=1): f = r.h.f; l = r.l; x = r.h.x + 22 * f; L = min((45, 72, 120)[l - 1] * k, 174 - x if f > 0 else x - 2); wave(r.c, l, x, r.h.y + 2, f, L, (13, 15, 19)[l - 1] * k, (24, 28, 30)[l - 1]); trench(r.c, l, x - 6 * f, r.h.y + 2, L, f, .8, 60); r.c.jolt = round(4 + l * k); return [g for g in r.c.foes if not g.hidden and 0 < (g.x - r.h.x) * f < L + 24 and abs(g.y - r.h.y) < 15]
def chop(r, k=1, lead=5):                               # the heavy: over the head and down, bent it opens guards, and the ground rears up from it
    c, h, b = r.c, r.h, r.b; load = r.load; yield from shoulder_back(r, -168, 'chop', lead + (0, 0, 2)[r.l - 1], lift=3); yield from r.beat('chop', 0, 2, ang=-160, lift=5); b.z = .7; fan = Fan(c, b, 'band', 5, .7 + .22 * load); fan.a = [b.true]; amp = 6 + 3 * load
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
    c = Field2(); r = Rig(c, 76, 66, level); h, b, L = r.h, r.b, r.L; A = Mob(c, 150, 66, 'wolf'); D = Mob(c, 2, 66, 'crab', 'right'); D.hidden = True
    def go():
        keys.say('HE SETS THE BRIDGE BETWEEN THEM'); yield from h.stand(8); comes(h, A, 44, 1.2); keys.tap('light'); yield from wall(r); rams(r, A, 0, 5); yield from holds(r, 15); keys.say('BENT, IT GIVES THE BLOW BACK'); comes(h, A, 28, 1); yield from sweep(r)
        keys.tap('light'); comes(h, A, 26, 2.2); A.vx *= .3; A.stunned = 3; keys.say('DRAGGED, THEN BACK AGAIN'); yield from backsweep(r); keys.tap('light'); comes(h, A, 24, 2.2); A.vx *= .3; A.stunned = 3; keys.say('AND A SHOULDER BEHIND IT'); yield from across(r); gone(c, A, 1); yield from r.away(); yield from h.stand(7); D.hidden = False; D.x = h.x - 74; comes(h, D, 42, 1.3); yield from h.stand(4, 'left')
        keys.press('light'); keys.stick(-1); keys.say('HELD: HE WALKS BEHIND IT'); yield from wall(r); E = Mob(c, 14, 70, 'imp', 'right'); comes(h, E, 60, 1.1); rams(r, D, 6, 5); rams(r, E, 26, 6); yield from holds(r, 42, 14); keys.let('light'); keys.stick(); keys.say('EVERY BLOW ON IT WENT INTO IT'); comes(h, D, 24, 2); comes(h, E, 41, 2); yield from holds(r, 5); yield from sweep(r, 1.5); [gone(c, g, -1) for g in (D, E) if g.hits > 1]; yield from r.away(); keys.say(); yield from h.stand(18)
    return c.film(go(), n=(163, 175, 187)[level - 1])
def b_heavy(level):
    c = Field2(); r = Rig(c, 26, 66, level); h, b, L = r.h, r.b, r.L; A = Mob(c, 104, 66, 'skeleton'); guards(A)
    def go():
        keys.say('UNBENT, IT RINGS ON THE PLATE'); yield from h.stand(6); comes(h, A, 32, 1.3); keys.tap('light'); yield from wall(r, 4); yield from holds(r, 5); yield from sweep(r); tinks(r, A); B = comes(h, Mob(c, 150, 68, 'wolf'), 44, 1.4); yield from r.beat('sweep', 3, 4)
        keys.tap('light'); yield from wall(r, 4); rams(r, B, 0, 5); yield from holds(r, 15); keys.tap('heavy'); keys.say('HEAVY, BENT: IT OPENS THE GUARD'); A.hits = 0; yield from chop(r, .75); [gone(c, g, 1) for g in (B,)]; yield from r.beat('chop', 3, 5); yield from r.away(); yield from h.stand(10); gone(c, A); yield from h.stand(7)
        F = [comes(h, Mob(c, 132 + 18 * i, 63 + 3 * i, k), 32 + 18 * i, 1.1) for i, k in enumerate(('crab', 'wolf', 'imp')[:level])]; keys.press('heavy', 3); keys.say('HELD: HE STANDS UNDER IT'); yield from lifted(r, F); keys.let('heavy'); keys.say('AND THE SPAN COMES DOWN'); r.load = level + 0; yield from chop(r, 1.35, 3); [gone(c, g, 1) for g in F]; yield from r.beat('chop', 3, 8); yield from r.away(); keys.say(); yield from h.stand(26)
    return c.film(go(), n=(184, 184, 195)[level - 1])
def held_up(r):                                         # both arms up to the span: sleeve, cuff, fist under its lower edge
    def g(s):
        if not r.b.on or not r.over: return
        px = {}; low = -round(r.b.up - HALF[r.l - 1]) + 1
        for sx, x0, x1 in ((-1, -5, -9), (1, 4, 9)):
            n = max(1, -12 - low)
            for q in range(n + 1):
                x = lerp(x0, x1, q / n); [px.__setitem__((round(x) + e, -12 - q), ('o' if q > n - 3 else 'u' if e else 'r')) for e in (0, 1, 2)]
        r.c.sc.put(Cell(ink(px)), s.x, s.y, lift=0, shadow=False, z=1.05)
    r.over = True; r.c.each.append(lambda sc, t: g(r.h))
def lifted(r, foes, n=44):                              # held: the span over his head on both hands, knees bend at every blow it takes
    h, b, c = r.h, r.b, r.c; b.f = h.f; b.on = True; b.hand = False; b.z = 1; b.rev, b.flip = False, 1; b.x, b.y, b.up, b.ang, b.slide = h.x, h.y, 10, 10, r.L * .5; r.load = 0; hits = [16 + 9 * i for i in range(len(foes))]; sink = 0; held_up(r)
    for i, g in enumerate(foes):
        def leap(g=g, i=i):
            for _ in range(hits[i] - 9): yield
            g.held_ = True; g.way = None; x0, y0 = g.x, g.y
            for q in range(8): t = (q + 1) / 8; g.x = lerp(x0, h.x + (12 + 3 * i) * h.f, t); g.y = lerp(y0, h.y + 1, t); g.lift = 30 * math.sin(math.pi * (.5 * t + .12)) + 3; yield
            g.hit(1.5 * h.f, 0, 3.4, 14, spin=20); g.held_ = False; r.hitnow = True
            for _ in range(14): yield
            g.stunned = 0; comes(h, g, 30 + 18 * i, 1.4)
        c.go(leap())
    r.hitnow = False
    for k in range(n):
        if r.hitnow: r.hitnow = False; sink = 5; r.load = min(3, r.load + 1); b.ringing(2); c.jolt = 3; shed(c, r.l, h.x, h.y, 30, 7, 1.6); c.burst('spark', h.x + 8 * h.f, h.y, 34, 9, 2.4, -90, 160, lift=1, life=12); c.dust(h.x - 6, h.y, 5, -1); c.dust(h.x + 6, h.y, 5, 1)
        if k in (14, 28, 40): keys.stage((14, 28, 40).index(k) + 1)
        sink = max(0, sink - .5); h.act, h.i = ('cleave', 0) if k < 4 else ('carry', 0) if sink < 1 else ('lift', 0); b.up = lerp(10, 26 + HALF[r.l - 1], min(1, k / 5)) - sink + (k % 14 < 2) * .8; b.ang = 0 if k > 5 else 10 - 2 * k; b.bow = lerp(b.bow, 1.5 + 1.6 * r.load, .3) + .3 * math.sin(k); b.shake = r.load > 1 and k % 3 == 0
        if k % 5 == 0: c.rise_('dirt', h.x + random.uniform(-14, 14), h.y, 24, 1, vu=-.7, life=20)
        yield
    b.shake = 0; b.bow = 0; b.z = .35; r.over = False
def b_big(level):
    c = Field2(); r = Rig(c, 40, 66, level); h, b, L = r.h, r.b, r.L; G = comes(h, Mob(c, 118, 66, 'banger', hp=40), 44, .7)
    def go():
        keys.say('THE BIG ONE RUNS INTO THE BRIDGE'); yield from h.stand(8); keys.tap('light'); yield from wall(r); rams(r, G, 2, 10); yield from holds(r, 24); keys.say('ITS OWN BLOW SENDS IT BACK A STEP'); r.load = 2; comes(h, G, 34, 1); yield from sweep(r); keys.tap('light'); yield from backsweep(r); yield from r.away(); keys.stick(-1); yield from h.stand(3); h.x -= 0; keys.stick()
        comes(h, G, 40, 1); yield from h.stand(10); keys.tap('light'); yield from wall(r); rams(r, G, 0, 9); yield from holds(r, 20); r.load = 2; keys.tap('heavy'); keys.say('AND THE HEAVY PAYS FOR IT'); yield from chop(r, 1.2); G.hit(6, 0, 0, 40, size=2); yield from r.beat('chop', 3, 6); yield from r.away(); keys.say(); yield from h.stand(12); gone(c, G, 1); yield from h.stand(22)
    return c.film(go(), n=163)
def b_fight(level):
    c = Field2(ground='lawn'); r = Rig(c, 34, 64, level); h, b, L = r.h, r.b, r.L; A = comes(h, Mob(c, 120, 64, 'wolf'), 44, 1.2); B = comes(h, Mob(c, 158, 70, 'imp'), 50, .8); G = Mob(c, 214, 62, 'ogre')
    def go():
        keys.say('HE LETS THEM COME'); yield from h.stand(6); keys.stick(1); yield from h.go(16, 0); keys.press('light'); yield from wall(r); rams(r, A, 0, 5); rams(r, B, 12, 5); yield from holds(r, 32); keys.let('light'); r.load = 3; comes(h, A, 26, 2); comes(h, B, 34, 2); yield from sweep(r, 1.2); keys.tap('light'); yield from backsweep(r); gone(c, A, 1); yield from r.away(); comes(h, G, 34, 1.3)
        keys.say('FROM BEHIND NO BRIDGE HELPS'); D = Mob(c, -6, 66, 'crab', 'right'); D.way = lambda: (h.x - 12, h.y); D.speed = 2.4; yield from h.stand(12); h.flash = 2; c.jolt = 3; h.act, h.i = 'hurt', 0
        for q in range(5): h.x += 2; yield
        D.hit(-2, 0, 2, 20); keys.stick(-1); G.held_ = True; G.show = 'wind'; yield from h.roll(-24, 12); G.show = 'hit'; c.thud(G.x - 16, G.y, .8); yield from h.stand(2, 'right'); G.show = None; G.held_ = False; comes(h, G, 62, 1.2); comes(h, B, 36, 1.6); gone(c, D, -1)
        keys.stick(); keys.press('heavy', 3); keys.say('SO HE LIFTS THE WHOLE SPAN'); E = [B, Mob(c, 178, 68, 'crab')]; comes(h, E[1], 46, 1.6); yield from lifted(r, E); keys.let('heavy'); r.load = 3; yield from chop(r, 1.4, 3); G.hit(7, 0, 0, 40, size=2); [gone(c, g, 1) for g in E]; yield from r.beat('chop', 3, 10); yield from r.away(); keys.say(); yield from h.stand(12); gone(c, G); yield from h.stand(24)
    return c.film(go(), n=229)
# set c: The Lever
ARM = .45                                               # where the beam lies on its stone: this much of it is his
def stone(c, r):                                        # what it turns on: a clod, a lump of masonry, a stub of the pier; it is trodden back when the beam is gone
    x, y, t0, l = r.b.x, r.h.y + 2, c.t, r.l; q = block((7, 9, 11)[l - 1], (6, 6, 7)[l - 1], 3, 0, ('turf', 'stone', 'tar')[l - 1], 1, l); w = (7, 9, 11)[l - 1] // 2; r.mark = mark = object()
    def d(sc, t):
        if r.mark is mark and r.b.on and r.lever: sc.put(Cell({(a - w, b - 6): v for (a, b), v in q.items()}), x, y, shadow=False, z=.1)
    c.each.append(d)
def shove(r, dist=8):                                   # 1 in low, along the grass, its nose under the foe
    c, h, b, L = r.c, r.h, r.b, r.L; f = h.f; r.lever = False; b.f = f; b.on = True; b.hand = False; b.rev, b.flip, b.bow, b.whip = False, 1, 0, 0; b.z = .35; b.slide = 4; b.x, b.y, b.up, b.ang = h.x - 12 * f, h.y + 1, 9, -8
    yield from r.beat('thrust', 0, 5, ang=9, how='both', pos=(h.x - 9 * f, h.y + 1, 8)); t0 = c.t; x0 = b.x + L * f; T = HALF[r.l - 1]; seed = r.l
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
def on_end(r, k=0):                                     # he lies over the near end with his belly, knees drawn up, both hands round it
    h, b = r.h, r.b; x, u = end_of(r); h.x = x + 3 * h.f; h.lift = max(0, u - 5 + k); h.act, h.i = 'cleave', 1; b.z = 1.2; h.z = 0
def lean(r, k=1, n=3, foes=None, up=4.3):               # 2 he hangs his whole weight on the near end, knees up; the far end jumps
    c, h, b = r.c, r.h, r.b; f = h.f; L = r.L; h.act, h.i = 'boulderhead_drop', 0; x0 = h.x
    for q in range(3): x, u = end_of(r); t = (q + 1) / 3; h.x = lerp(x0, x + 2 * f, t); h.lift = lerp(0, u, t) + 6 * math.sin(math.pi * t); h.z = 1; yield
    c.jolt = 1
    for q in range((3, 4, 9)[r.l - 1]):                 # his weight comes on: it bends, level 3 will not go for a long moment
        g = (q + 1) / (3, 4, 9)[r.l - 1]; b.bow = -(2 + 1.6 * r.l) * g + .7 * math.sin(q * 2.2); b.ang = 24 - 5 * g + 1.5 * (q % 2) * g; on_end(r, 1.5 * abs(math.sin(q * 1.3))); b.shake = r.l == 3 and q > 3; c.dust(b.x, h.y, 2, f) if q % 3 == 0 else None; yield
    b.shake = 0; a0, b0 = b.ang, b.bow; fan = Fan(c, b, 'lever', 5, base=6); fan.a = [b.true]; fan.z = -.3
    for q in range(n): t = EASE['into']((q + 1) / n); b.ang = lerp(a0, -27, t); b.bow = lerp(b0, 3, t); on_end(r); yield
    fan.end(); gap(r); X = b.x + (L - b.slide) * .85 * f; hit = [g for g in (foes or c.foes) if not g.hidden and abs(g.x - X) < 20 and abs(g.y - h.y) < 14]
    for i, g in enumerate(hit):
        g.under = 0
        if g.big: g.hit(0, 0, 0, 30, size=1.2); c.go(hops(g))
        else: g.hit((-.25 + .5 * i) * f, 0, up * k, 34, spin=-13 * f, size=.8)
    if r.l == 2 and k <= 1 and hit: plate_up(c, X - 4 * f, h.y + 5, f, 14, 58, 18, 5, 'turf')
    shed(c, r.l, X, h.y, 6, 8 + 4 * r.l, 2, 2.4, -90, 160); c.burst('dirt', X, h.y, 3, 5 + 4 * r.l, 1.8, lift=2.6, shape='chip', rest=20, glow=False); c.jolt = 2 + r.l; b.ringing(1.5); b.bow = 0; return hit
def hops(g):                                            # a big one is never lifted: one foot goes up, it hops to keep standing, its front lies open
    for q in range(26): g.lean = .22 * math.sin(math.pi * min(1, q / 9)) * -g.f + (.1 * math.sin(q * 1.2) * (1 - q / 26)); g.lift = 3.2 * abs(math.sin(q * .55)) * (1 - q / 26); g.held_ = True; yield
    g.lean = 0; g.lift = 0; g.held_ = False
def leans(r, n, foes=()):                               # held: he keeps his weight on it, what lies on the far end stays up there
    c, h, b = r.c, r.h, r.b; f = h.f
    for q in range(n):
        b.ang = -27 + 2.6 * math.sin(q * .6); b.bow = 2.5 + .9 * math.sin(q * .6 + 1); on_end(r); h.i = 1 + q // 6 % 2
        X, _, U = b.at(r.L - b.slide - 5)
        for i, g in enumerate(foes): g.grip = True; g.x = X + (i * 8 - 3) * f; g.lift = U + 3; g.turn = 22 * f + 6 * math.sin(q * .9 + i); g.stunned = 9; g.vx = g.vy = g.vu = 0
        if q % 5 == 0: c.dust(b.x, h.y, 2, f); shed(c, r.l, b.x, h.y, 8, 2, .7, .6)
        yield
    for g in foes: g.grip = None; g.turn = 0; g.hit(0, 0, 3, 24)
    b.bow = 0
def slaps(r, k=1):                                      # 3 up with it, back over his head, and flat down on what fell
    c, h, b = r.c, r.h, r.b; f = h.f; x, _ = end_of(r); r.lever = False; h.lift = 0; h.z = 0; b.x, b.up, b.slide, b.z = x, 2, 0, .35; h.x = x - 6 * f; b.bow = 0; g = -118 if r.l == 3 else -100
    yield from r.beat('cleave', 0, (4, 5, 7)[r.l - 1], ang=g, how='both', pos=(x - 2 * f, h.y + 1, 10)); fan = Fan(c, b, 'lever', 5, base=6); fan.a = [b.true]; b.whip = -5
    yield from r.beat('chop', 1, 3, ang=0, how='hang', whip=0, pos=(x + 5 * f, h.y + 1, HALF[r.l - 1] - 1)); fan.end(); b.z = .7; landed(r, k, .9)
    if r.l == 3: plate_up(c, b.x + (r.L + 1) * f, b.y, f, 14, 58, 20, 8)
    yield from r.beat('chop', 2, 5, how='out')
def land(c, l, hx, y, W, H, f, foes, life=36, k=1):     # the land itself on the far end: hinged at hx it stands up, drops what stood on it, slams back
    t0 = c.t; T = (7, 12, 10)[l - 1]; D = (7, 9, 15)[l - 1]; skin = ('turf', 'turf', 'road')[l - 1]; top = math.degrees(math.asin(min(.95, H / W))); state = dict(done=False)
    stones = [(6 + W * noise2(i, 41) * .85, 3 + (T - 3) * noise2(i, 43), 2 + round(3 * noise2(i, 47)), i) for i in range((3, 13, 9)[l - 1])]; roots = [(4 + (W - 10) * (i + .5) / (3, 9, 5)[l - 1], 4 + 9 * noise2(i, 53), i) for i in range((3, 9, 5)[l - 1])]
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
    c.each.append(d); lay(c, {(-b * f, o): 'k' if abs(o) == 4 and noise2(b // 3, o) > .3 else 'w' if abs(o) < 4 and noise2(b // 3, o, 8) > .7 else 'g' for b in range(round(W)) for o in range(-5, 6) if soft(b, o * 2, 4) > .42}, hx, y, life + 30)
    for g in foes:
        if not g.hidden and -6 < (hx - g.x) * f < W + 6: g.grip = None; g.held_ = False; c.go(hops(g)) if g.big else None; g.hit((1.6 + noise2(int(g.x), 3)) * f * (2.2 if g.big else 1), 0, 5.4 * k ** .5, 34, spin=17 * f, size=1.2)
SIZE = ((28, 25), (60, 38), (92, 50))                   # the piece of land: how long, how high it stands
def tips(r, k, foes=None):
    l = r.l; W, H = (q * k for q in SIZE[l - 1]); b = r.b; f = r.h.f; x = b.x + (r.L - b.slide) * .62 * f; hx = x + W * f; hx = min(hx, 172) if f > 0 else max(hx, 4); land(r.c, l, hx, r.h.y + 1, abs(hx - x), H * min(1, abs(hx - x) / W + .12), f, foes or r.c.foes, (30, 34, 38)[l - 1], 1 if k < 1 else 1.3)
def c_light(level):
    c = Field2(); r = Rig(c, 82, 66, level); h, b, L = r.h, r.b, r.L; r.lever = False; A = comes(h, Mob(c, 162, 66, 'crab'), L + 2, 1.6); D = Mob(c, 0, 66, 'wolf', 'right'); D.hidden = True
    def go():
        keys.say('FIRST UNDER'); yield from h.stand(12); keys.tap('light'); yield from shove(r); A.way = None; yield from bite(r); keys.tap('light'); keys.say('THEN DOWN: HE HANGS ON IT, IT GOES UP'); yield from lean(r); yield from leans(r, 9); keys.tap('light'); keys.say('AND FLAT ON WHAT FELL'); yield from slaps(r); gone(c, A); yield from r.beat('chop', 3, 5); yield from r.away(); yield from h.stand(8)
        D.hidden = False; D.x = h.x - 76; comes(h, D, L - 2, 1.4); yield from h.stand(10, 'left'); keys.press('light'); keys.stick(-1); keys.say('HELD: HE KEEPS LEANING'); yield from shove(r); D.way = None; yield from bite(r); hit = yield from lean(r, .5); yield from leans(r, 3); yield from leans(r, 30, [D]); keys.let('light'); keys.stick(); keys.say('LET GO: DOWN IT COMES'); yield from slaps(r, 1.2); gone(c, D); yield from r.beat('chop', 3, 6); yield from r.away(); keys.say(); yield from h.stand(17)
    return c.film(go(), n=(175, 179, 194)[level - 1])
def c_heavy(level):
    c = Field2(); r = Rig(c, 26, 66, level); h, b, L = r.h, r.b, r.L; r.lever = False; A = Mob(c, 116, 66, 'skeleton'); guards(A)
    def go():
        keys.say('A PLATE BEFORE IT'); comes(h, A, L - 3, 1.6); yield from h.stand(9); keys.tap('light'); yield from shove(r, 5); tinks(r, A); A.x = h.x + (L + 5); A.way = None; yield from bite(r); keys.tap('heavy'); keys.say('HEAVY: PRISED OPEN, GROUND AND ALL')
        for q in range(8): b.ang = 24 + math.sin(q * 2) * 1.4; b.bow = -q * .6; A.shake = 1; h.act, h.i = 'back', 0; c.burst('spark', A.x - 8, A.y + 1, 10, 2, 1.6, 180, 140, lift=1, life=8); yield
        A.shake = 0; A.guard = None; c.pieces.append(Piece(plate(), A.x - 8, A.y + 1, 12, -.5, .4, 5, spin=.3, rest=20)); yield from lean(r, 1.1); tips(r, .55); yield from leans(r, 17); yield from slaps(r, 1.1); gone(c, A) if A.hits else None; yield from r.beat('chop', 3, 4); yield from r.away(); keys.say(); yield from h.stand(4); keys.stick(-1); yield from h.go(-(h.x - 20), 0); keys.stick(); h.dir = 'right'
        F = [comes(h, Mob(c, 128 + 16 * i, 64 + 3 * i, k), L - 4 + 17 * i, 2.6) for i, k in enumerate(('crab', 'wolf', 'imp')[:max(2, level)])]; yield from h.stand(9); keys.press('heavy', 3); keys.say('HELD: HE TIPS THE LAND ITSELF'); yield from shove(r, 5); yield from bite(r); [setattr(g, 'way', None) for g in F]; h.z = 1
        for q in range(27):
            s = q // 9; b.ang = 24 - 3 * s + math.sin(q * 1.7) * 1.2; b.bow = -(2 + 2.2 * s) + .5 * math.sin(q * 2.6); on_end(r, 2.2 * abs(math.sin(q * .85))); b.shake = s > 1
            if q % 9 == 0: keys.stage(s + 1); c.jolt = 2; X = b.x + (L - b.slide) * .62; W = SIZE[level - 1][0] * (s + 1) / 3; lay(c, {(a, o + round(4 * noise2(a // 5, o > 0, 6) + 1.4 * noise2(a // 2, o) - 2)): 'k' if noise2(a, o) > .25 else 'w' for a in range(round(W)) for o in ((-4, 4) if a > 2 else range(-4, 5))}, X, h.y + 1, 40); shed(c, level, X + W * .6, h.y, 2, 4 + 2 * s, 1, 1.3)
            [setattr(g, 'shake', s > 0) for g in F]; yield
        [setattr(g, 'shake', 0) for g in F]; b.shake = 0; keys.let('heavy'); keys.say('UP IT GOES'); yield from lean(r, 1.2, up=5); tips(r, 1, F); c.stop = 2; yield from leans(r, 25 + level); [gone(c, g, 1) for g in F if g.hits]; yield from off(r, -4); keys.say(); yield from h.stand(16)
    return c.film(go(), n=210)
def c_big(level):
    c = Field2(); r = Rig(c, 34, 66, level); h, b, L = r.h, r.b, r.L; r.lever = False; G = comes(h, Mob(c, 124, 66, 'banger', hp=40), L + 1, 1.2)
    def go():
        keys.say('TOO HEAVY TO THROW'); yield from h.stand(18); keys.tap('light'); yield from shove(r); G.way = None; yield from bite(r); keys.tap('light'); keys.say('BUT ONE FOOT GOES UP, IT HOPS'); yield from lean(r); yield from leans(r, 16); keys.say('AND ITS FRONT LIES OPEN'); keys.tap('light'); G.x = min(G.x, b.x + L * .7); yield from slaps(r, 1.3); yield from r.away(); yield from h.stand(5); G.under = 0; h.x -= 0
        keys.press('heavy', 3); G.x = max(G.x, h.x + L + 8); G.held_ = True; keys.say('HELD: SO HE TIPS WHAT IT STANDS ON'); yield from shove(r, 4); yield from bite(r)
        for q in range(20): s = q // 7; b.ang = 24 - 3 * s + math.sin(q * 1.7) * 1.2; b.bow = -(2 + 2 * s); on_end(r, 2.2 * abs(math.sin(q * .85))); keys.stage(s + 1) if q % 7 == 0 else None; G.shake = s > 0; yield
        G.shake = 0; keys.let('heavy'); yield from lean(r, 1); tips(r, 1, [G]); G.held_ = True; G.vx = 4; yield from leans(r, 36); G.stunned = 20; yield from off(r, -4); keys.say(); yield from h.stand(12); gone(c, G); yield from h.stand(22)
    return c.film(go(), n=200)
def c_fight(level):
    c = Field2(ground='sand'); r = Rig(c, 44, 64, level); h, b, L = r.h, r.b, r.L; r.lever = False; A = comes(h, Mob(c, 146, 64, 'crab'), L + 1, 1); B = comes(h, Mob(c, 176, 68, 'wolf'), L + 16, 1); G = Mob(c, 214, 63, 'cobra')
    def go():
        keys.say('FAR FROM ANY ROAD'); yield from h.stand(6); keys.stick(1); yield from h.go(8, 0); keys.stick(); yield from h.stand(4); keys.tap('light'); yield from shove(r); A.way = None; yield from bite(r); keys.tap('light'); yield from lean(r); yield from leans(r, 9); keys.tap('light'); yield from slaps(r, 1.2); gone(c, A); yield from r.away()
        keys.say('TOO SLOW ONCE: IT COSTS HIM'); B.held_ = True; B.way = None; B.show = 'wind'; yield from h.stand(4); B.show = 'hit'; x0 = B.x
        for q in range(5): B.x = lerp(x0, h.x + 14, (q + 1) / 5); B.lift = 8 * math.sin(math.pi * (q + 1) / 5); yield
        B.lift = 0; h.flash = 2; c.jolt = 3; h.act, h.i = 'hurt', 0
        for q in range(5): h.x -= 1; yield
        B.show = None; B.held_ = False; keys.stick(-1); yield from h.roll(-22, 11); keys.stick(); h.dir = 'right'; comes(h, B, L - 3, 1.7); comes(h, G, L + 16, 3.4); yield from h.stand(9)
        keys.press('heavy', 3); keys.say('BUT A ROAD LIES UNDER THE SAND'); yield from shove(r, 5); B.way = G.way = None; yield from bite(r); h.z = 1
        for q in range(24):
            s = q // 8; b.ang = 24 - 3 * s + math.sin(q * 1.7) * 1.2; b.bow = -(2 + 2.2 * s); on_end(r, 2.2 * abs(math.sin(q * .85))); b.shake = s > 1; keys.stage(s + 1) if q % 8 == 0 else None; B.shake = G.shake = s > 0; c.jolt = 2 if q % 8 == 0 else c.jolt; c.rise_('dirt', b.x + 20 + 14 * random.random() * (s + 1), h.y, 2, 1, life=16); yield
        B.shake = G.shake = 0; b.shake = 0; keys.let('heavy'); yield from lean(r, 1.2, up=5); tips(r, 1, [B, G]); c.flash = 2; c.stop = 2; G.vx = 4; yield from leans(r, 31); gone(c, B, 1); keys.tap('light'); keys.say('AND FLAT'); G.x = min(G.x, b.x + L * .6); yield from slaps(r, 1.5); gone(c, G); yield from r.beat('chop', 3, 6); yield from r.away(); keys.say(); yield from h.stand(16)
    return c.film(go(), n=230)
# set d: Swing, Swing, Fall: b's two sweeps out of the shoulder, a's fall, and the beam taken up again. nothing waits behind it, it bends from its own weight
REST_ = -18                                             # how it lies on his shoulder: a third before him, the rest behind, its nose up
def borne(r, n, clip='idle', v=0, w=0):                 # carried, always: standing, walking, running; it knocks at each step
    h, b = r.h, r.b; b.on = True; b.hand = False; b.f = h.f; b.shake = 0; b.z = .35; h.own, h.shift, h.lift = None, (0, 0), 0; b.bow = b.whip = 0; b.fore = 1
    for k in range(n):
        h.act = clip; h.i = (h.t // 10 % 2 if clip == 'idle' else k // (3 if abs(v) + abs(w) < 3 else 2) % 6); h.x += v * h.f; h.y += w; bob = (0, 1, 1, 0, 1, 1)[h.i] if clip != 'idle' else 0
        b.x, b.y, b.up = h.x + 2 * h.f, h.y, 12 - bob; b.slide = r.L * .62; b.ang = REST_ + bob * 1.5 + math.sin(h.t * .11) * 1.5; b.ess = .6 * math.sin(k * 1.1) if clip != 'idle' else 0
        if clip == 'run' and k % 6 == 0: r.c.dust(h.x - 5 * h.f, h.y, 4, h.f)
        yield
def about(r, n=6):                                      # he turns and the beam comes round with him, away from the viewer, over his head
    h, b = r.h, r.b; f = h.f; b.hand = False; fl = b.flip
    for k in range(n):
        t = EASE['both']((k + 1) / n); b.f = f; b.ang = lerp(REST_, -180 - REST_, t); b.fore = 1 - .4 * math.sin(math.pi * t); b.flip = -fl if t > .5 else fl; h.act, h.i = 'move', k // 2 % 6; h.dir = ('right' if f > 0 else 'left') if t < .5 else ('left' if f > 0 else 'right'); b.x = h.x + 2 * f * (1 - 2 * t); b.up = 13 + 2 * math.sin(math.pi * t); b.slide = r.L * .62
        if k == n // 2: r.c.dust(h.x, h.y, 4, -f); shed(r.c, r.l, *b.at(r.L * .3), 3, 1, .8)
        yield
    b.f = h.f; b.ang, b.fore, b.flip = REST_, 1, fl
def off_shoulder(r, pull=0):                            # 1 its front end drawn back into both hands, the long end hangs behind and ploughs, then it is dragged up, bending
    h, b, c = r.h, r.b, r.c; f = h.f; b.rev = not b.rev; b.flip = -b.flip; b.ang -= 180; b.slide = r.L - b.slide; sag = (4, 7, 8)[r.l - 1]; n, m = ((3, 3), (3, 3), (3, 5))[r.l - 1]
    def drag(q): x, y, u = b.at(r.L - 2 - b.slide); c.burst('dirt', x, y, 1, 2, 1, lift=1.5, shape='chip', rest=12, glow=False); c.gouge(x, y + 1, 8, 7) if q % 2 == 0 else None; shed(c, r.l, x, y, 2, 1, .8, .8)
    yield from r.beat('sweep', 0, n, ang=-200, how='both', slide=5, whip=-sag * .5, pos=(h.x - 4 * f, h.y, 9), go=-1, each=drag); b.shake = 1
    yield from r.beat('sweep', 0, m, ang=-158, how='both', whip=-sag, pos=(h.x - 4 * f + pull * f * .4, h.y, 10), go=pull * .4); b.shake = 0; b.grab(); b.flip = 1; r.load = 1
def swept_up(r, pull=0):                                # 2 b's dragged sweep, its end not caught: it goes on up, its foot comes down before him and it stands
    c, b, h = r.c, r.b, r.h; b.z = .7; f = h.f
    def drag(q): x, y, u = b.at(r.L - 2); c.burst(('spark', 'ember', 'spark')[r.l - 1], x, y + 2, 1, 2, 1.5, -90, 120, lift=1.2, life=9); c.burst('dirt', x, y + 2, 1, 2, 1, lift=1.6, shape='chip', rest=12, glow=False); c.gouge(x, y + 4, 20, 7) if q % 2 == 0 else None
    yield from r.beat('back', 0, 5, ang=98, how='both', each=drag, go=2); hits = yield from swing(r, 98, -98, 'back', 1.2, go=5 + pull, cut=-40, after=10, also=lambda q: setattr(b, 'z', .35 if q == 2 else .7)); b.hand = False; b.slide = 0
    yield from r.beat('shove_stab', 0, 2, ang=-110, how='out', pos=(h.x + 11 * f, h.y + 1, 2)); b.up = 0; c.jolt = max(c.jolt, 2); c.thud(b.x, b.y, .35); b.ringing(.8); yield from r.beat('shove_stab', 1, 3, ang=-97, how='both'); return hits
def behind(r): return lambda q: setattr(r.b, 'z', .7 if q else .35)      # over his head it passes behind his face
def drop(r, pull=0, k=1.1):                             # 3 a's fall, and a beat in its trench
    h, b = r.h, r.b; x0 = h.x; n = 5 + (0, 2, 4)[r.l - 1]
    def body(t):                                        # it leans back over him first, he shoves, it hangs, it goes
        h.act, h.i = ('shove_stab', 0) if t < .25 else ('shove_stab', 1) if t < .55 else ('thrust', 1); h.x = x0 + (3 + pull) * h.f * t
        if t < .6: b.ang -= 6 * math.sin(math.pi * t / .6); b.whip = 2.5 * math.sin(math.pi * t / .3); shed(r.c, r.l, *b.at(r.L * .8), 1, 1.2, .1)
        else: b.whip = 0
    hit = yield from fall(r, k=k, body=body, light=True); r.c.jolt = max(r.c.jolt, 3 + r.l // 2); yield from r.beat('thrust', 2, 3 + r.l); return hit
def taken_up(r, on=False):                              # the end of the third blow: down to it, a first heave that fails, up to the shoulder, two shrugs under it till it tips. on: the next swing takes it over
    h, b, c, l, L = r.h, r.b, r.c, r.l, r.L; f = h.f; H = HALF[l - 1] - 1; b.f = f; b.z = .35; b.ring = 0; b.y = h.y; bend, fail, up = ((2, 3, 2), (2, 3, 4), (2, 4, 4))[l - 1]; tilt = lambda u: math.degrees(math.asin(max(-.9, min(.9, (u - H) / (L * .96)))))
    yield from r.beat('cleave', 1, bend, how='out', go=(b.x - 8 * f - h.x) * f); b.shake = 1
    for q in range(fail): h.act, h.i = 'cleave', 1 + q % 2; b.up = H + (3, 5, 6, 5, 0)[q + 5 - fail]; b.ang = tilt(b.up); b.bow = 1.5 if q < fail - 1 else 0; shed(c, l, b.x + L * (.3 + .15 * q) * f, b.y, 3, 2, .7, .7); c.dust(h.x - 5 * f, h.y, 3, f) if q % 2 else None; yield
    b.shake = 0; c.dust(b.x, b.y, 4, -f); c.jolt = max(c.jolt, 1); u0, x0, hx = b.up, b.x, h.x
    for q in range(up): t = EASE['into']((q + 1) / up) * .6 + (q + 1) / up * .4; h.act, h.i = ('cleave', 1) if q == 0 else ('cleave', 3) if q < up - 1 else ('carry', 0); b.up = lerp(u0, 14, t); b.ang = tilt(b.up); b.bow = (1.6, 2.6, 3.2)[l - 1] * math.sin(math.pi * min(1, t * .8)); h.x = hx + 3 * f * t; b.x = lerp(x0, h.x + 2 * f, t); shed(c, l, b.x + L * random.random() * f, b.y, b.up * .5, 2, .5, .4); yield
    yield from under_it(r, 4, on)
def under_it(r, n, on=False):                           # hup, hup: the beam jumps back along his shoulder, past its middle it tips over and its long end knocks behind him
    h, b, c, l, L = r.h, r.b, r.c, r.l, r.L; f = h.f; b.hand = False; b.f = f; b.z = .35; s0, a0, u0, x0, w0 = b.slide, b.ang, b.up, b.x - h.x, b.bow; hx = h.x
    for q in range(n):
        t = (q + 1) / n; hop = math.sin(math.pi * (t * 2 % 1 or 0)); h.act, h.i = 'carry', q % 6; h.x = hx + 6 * f * t; h.lift = 1.5 * hop; b.slide = lerp(s0, L * .56, EASE['both'](t)); b.up = lerp(u0, 13, t) + 2 * hop; b.ang = lerp(a0, min(a0, 14) + 4, t); b.x = h.x + lerp(x0, 2 * f, t); b.bow = lerp(w0, 1.5, t)
        if q % 2 == 0: c.dust(h.x - 4 * f, h.y, 4, f); shed(c, l, *b.at(-4), 2, .6, .6)
        yield
    h.lift = 0; a0 = b.ang
    for q in range(3): t = (.35, 1, .8)[q]; h.act, h.i = 'cleave', 3; b.ang = lerp(a0, REST_ - 7, t); b.slide = lerp(b.slide, L * .62, .6); b.up = (12, 9, 10)[q]; b.bow = (1.5, -1.5, .5)[q]; yield from tipped(r, q)
    b.bow = 0
    if not on: h.act, h.i = 'idle', 0; b.up, b.ang = 11, REST_ - 2; yield
def tipped(r, q):
    if q == 1: x, y, _ = r.b.at(-r.b.slide); r.c.thud(x, y, .3); r.c.jolt = max(r.c.jolt, 1 + r.l // 2); shed(r.c, r.l, x, y, 2, 4, 1.2, 1.2); r.b.ringing(.9)
    yield
def chain(r, foes=lambda k: None, pull=0, keys_=True, on=False, says=('OFF THE SHOULDER, ROUND', 'DRAGGED BACK, UP IT GOES', 'IT FALLS ON WHAT IS LEFT', 'HANDS UNDER IT, AND UP AGAIN')):
    tap = lambda i: (keys.tap('light') if keys_ else None, keys.say(says[i]) if says else None, foes(i))
    tap(0); yield from off_shoulder(r, pull); yield from flung(r, 0, 6 + pull, behind(r), 11); tap(1); yield from swept_up(r, pull); tap(2); yield from drop(r, pull); keys.say(says[3]) if says else None; foes(3); yield from taken_up(r, on)
def d_light(level):
    c = Field2(); r = Rig(c, 84, 66, level); h, b, L = r.h, r.b, r.L; A = comes(h, Mob(c, 116, 66, 'crab'), 24, .5); B = comes(h, Mob(c, 142, 67, 'skeleton'), 48, .5); D = [Mob(c, x, y, k, 'right') for x, y, k in ((12, 66, 'imp'), (-18, 67, 'wolf'), (-50, 65, 'crab'))]
    for g in D: g.hidden = True
    def one(k):
        if k in (1, 2): [setattr(g, 'speed', 2) for g in (A, B)]; A.stunned = B.stunned = 4
        if k == 2: gone(c, B, 1)
        if k == 3:
            gone(c, A)
            for g, d in zip(D, (25, 51, 30)): g.hidden = False; comes(h, g, d, 1.6)
            D[2].speed = .6
    def two(k):
        if k in (1, 2): [setattr(g, 'speed', 2) or setattr(g, 'stunned', 4) for g in D[:2]]
        if k == 2: gone(c, D[1], -1)
        if k == 3: gone(c, D[0]); D[2].speed = 1.6
    def go():
        keys.say('ON HIS SHOULDER'); yield from borne(r, 9); yield from chain(r, one)
        yield from borne(r, 2); yield from about(r); keys.press('light'); keys.stick(-1); keys.say('HELD: IT RUNS ON AND TAKES HIM ALONG'); yield from chain(r, two, 4, False, True, None)
        yield from off_shoulder(r, 4); yield from flung(r, 0, 10, behind(r), 11); keys.let('light'); keys.stick(); keys.say(); gone(c, D[2], -1); yield from under_it(r, 5); yield from borne(r, 17)
    return c.film(go(), n=(172, 198, 204)[level - 1])
def onto(r, g):                                         # a big one takes the fall on its shoulders, and then goes down under it
    h, b, c = r.h, r.b, r.c; f = h.f; x0 = h.x; n = 6 + (0, 2, 4)[r.l - 1]; g.held_ = True; fan = None
    def body(q):
        nonlocal fan
        if q == n - 3: fan = Fan(c, b, 'fall', 2, base=4); fan.a = [b.true]
        if q > n // 2: h.act, h.i = 'thrust', 1
        g.x = b.x + r.L * .62 * f; h.x = x0 + 3 * f * (q + 1) / n
    yield from r.beat('shove_stab', 1, n, ang=-40, how='into', each=body); fan.end(); g.hit(0, 0, 0, 50); c.jolt = 3; c.stop = 1; b.ringing(1.6); shed(c, r.l, *b.at(r.L * .7), 9, 1.8)
    for q in range(9): t = EASE['into']((q + 1) / 9); h.act, h.i = 'thrust', 1 + q // 3 % 2; b.ang = -40 * (1 - t) + 1.6 * math.sin(q * 2.2) * (1 - t); b.bow = -2.5 * (1 - t); g.sq = 1 - .3 * t; g.shake = 1; g.x = b.x + r.L * .62 * f; b.up = (HALF[r.l - 1] - 1) * t; h.x += .3 * f; c.dust(g.x, g.y, 3, f) if q % 3 == 0 else None; yield
    b.bow = 0; g.shake = 0; hit = landed(r, 1.2, light=True); g.held_ = False; return hit
def rolled_off(g, x1, n=10):                             # the end he lifts tips the big one off ahead of him
    x0 = g.x
    for q in range(n): t = (q + 1) / n; g.stunned = 30; g.vx = 0; g.x = lerp(x0, x1, EASE['out'](t)); g.lean = .25 * g.f * math.sin(math.pi * t); g.sq = min(1, .75 + .3 * t); g.c.dust(g.x - 6, g.y, 4, -1) if q % 3 == 0 else None; yield
    g.sq, g.lean = 1, 0
def d_big(level):
    c = Field2(); r = Rig(c, 34, 66, level); h, b, L = r.h, r.b, r.L; b.rev = True; G = comes(h, Mob(c, 82, 66, 'banger', hp=40), 30, .5)
    def shoves(q): G.hit(7 * h.f, 0, 0, 12, size=.6) if q == 2 else None
    def go():
        keys.say('THE BIG ONE GIVES A STEP A BLOW'); yield from borne(r, 10); keys.tap('light'); yield from off_shoulder(r); yield from flung(r, 0, 9, behind(r)); G.speed = 1; keys.tap('light'); yield from swept_up(r, 3); G.hit(4, 0, 0, 6, size=.5)
        keys.tap('light'); keys.say('THE FALL BRINGS IT TO ITS KNEES'); yield from onto(r, G); yield from r.beat('thrust', 2, 4); keys.tap('heavy'); keys.say('HEAVY OUT OF THE FALL: ON ITS END AGAIN')
        G.under = 0; G.way = None; c.go(rolled_off(G, b.x + L + 24)); yield from hoist(r, 9, hang=6); yield from fall(r, 7, k=1.4); felled(r); c.jolt = 6; G.under = 0; G.hit(4, 0, 0, 60, size=2); yield from ridden_not(r); G.under = 0; yield from r.beat('thrust', 3, 5); gone(c, G, 1); keys.say('AND HE PICKS IT UP'); yield from taken_up(r); keys.say(); yield from borne(r, 18)
    return c.film(go(), n=156)
def lugged(r, dx, n, dy=0):                                   # a roll in the middle of the pick up: he goes, the beam comes along by its near end
    h, b, c = r.h, r.b, r.c; f = b.f; b.hand = False; b.shake = 0; b.bow = 0; b.z = .35
    for q, _ in enumerate(h.roll(dx, n)): h.y += dy / n; b.y = h.y; b.x = lerp(b.x, h.x + 6 * f, .6); b.up = lerp(b.up, HALF[r.l - 1] + 2, .5); b.ang = lerp(b.ang, 4, .5); shed(c, r.l, *b.at(r.L * .8), 3, .8, .7); c.dust(b.x + r.L * f, h.y, 4, f) if q % 3 == 0 else None; yield
def on_end_(r):                                         # out of the shoulder into the upright carry
    b, h = r.b, r.h; b.rev = not b.rev; b.ang -= 180; b.slide = r.L - b.slide; yield from r.beat('cleave', 0, 4, ang=-146, how='into', slide=0, pos=(h.x - 3 * h.f, h.y, 7))
def d_fight(level):
    c = Field2(ground='wheat'); r = Rig(c, 26, 64, level); h, b, L = r.h, r.b, r.L; A = comes(h, Mob(c, 116, 64, 'imp'), 26, .5); B = comes(h, Mob(c, 152, 65, 'wolf'), 57, .5); G = comes(h, Mob(c, 214, 60, 'ogre'), 84, 1); E = Mob(c, 236, 66, 'crab')
    def one(k):
        if k in (1, 2): [setattr(g, 'speed', 2) or setattr(g, 'stunned', 4) for g in (A, B)]
        if k == 2: comes(h, G, 34, 2.4)
        if k == 2: gone(c, B, 1)
    def go():
        keys.say('HE RUNS WITH IT'); yield from borne(r, 6); keys.stick(1); yield from borne(r, 12, 'run', 3); keys.stick(); yield from borne(r, 2); tap = lambda t: (keys.tap('light'), keys.say(t))
        tap('ROUND'); yield from off_shoulder(r); yield from flung(r, 0, 6, behind(r), 11); one(1); tap('AND BACK, AND UP'); yield from swept_up(r); one(2); tap('AND DOWN ON THE LAST'); yield from drop(r); gone(c, A)
        G.held_ = True; G.show = 'wind'; yield from itertools.islice(taken_up(r), 6); keys.tap('dodge'); keys.say('A ROLL CUTS THE PICK UP SHORT'); G.show = 'hit'; c.go(late(6, lambda: (c.thud(G.x - 18, G.y + 2, 1), setattr(G, 'show', None)))); yield from lugged(r, -38, 12, 6); h.dir = 'right'; b.ang = 4; G.held_ = False; comes(h, G, L - 12, .9); comes(h, E, L + 14, 1.6); yield from under_it(r, 4)
        keys.press('heavy', 3); keys.say('HELD: HE CARRIES IT TO THEM'); yield from on_end_(r); yield from upright(r, 30, 14); keys.let('heavy'); keys.stick(); yield from r.beat('boulderhead_drop', 0, 3, ang=-98, how='out'); G.held_ = True; yield from fall(r, 6, k=1.7, press_=1.3, drop=6); c.stop = 2; felled(r, 1.3); G.hit(4, 0, 0, 50, size=2); c.go(knees(G, 30)); yield from slapped(r); gone(c, E, 1)
        keys.say('UP AGAIN, AND STRAIGHT INTO THE NEXT'); keys.tap('light'); yield from taken_up(r, True); yield from off_shoulder(r); G.x = min(G.x, h.x + 46); yield from flung(r, 0, 6, behind(r), 11); gone(c, G, 1); keys.say(); yield from under_it(r, 5); yield from borne(r, 18)
    return c.film(go(), n=227)
def late(n, fn):
    for _ in range(n): yield
    fn()
# up and down: the camera looks from above, so a length on the ground is seen at FORE, a height whole; the beam away from him or towards the viewer is a thing of its own
FORE = .66
def above(l, w, v):                                     # its broad face, v -1 to 1 across
    if l == 2: z = 1 - abs((w % 13) / 6.5 - 1) * 2; return ('W' if v < 0 else 'y') if abs(v) > .74 or w < 2.4 or w > LEN[1] - 2.4 else ('W' if v < z else 'b') if abs(v - z * .74) < .2 else '#'
    return SKIN[l - 1](w, v * HALF[l - 1] * .8, LEN[l - 1])
class Pole:
    """the beam along the view. x, y, up: what it turns on; th: 0 flat the way he looks, 90 on its end, 180 behind; s -1 he looks up, 1 down; back: px of it behind the pivot"""
    def __init__(s, c, l, way): s.c, s.l, s.s, s.x, s.y, s.up, s.th, s.back, s.on, s.z, s.falls, s.old = c, l, way, 0, 0, 0, 90, 0, False, 0, 0, []; s.shut = False; c.acts.insert(0, s)
    def tick(s): pass
    def end(s, r): t = math.radians(s.th); return s.s * FORE * math.cos(t) * r - math.sin(t) * r - s.up
    def draw(s, sc):
        if not s.on: s.old = []; return
        L, H = LEN[s.l - 1], HALF[s.l - 1]; t = math.radians(s.th); ct, st = math.cos(t), math.sin(t); A, B = s.end(-s.back), s.end(L - s.back); ha, hb = H * (1 - s.s * .06 * ct), H * (1 + s.s * .2 * ct); g = s.s * FORE * ct * (L - s.back); g0 = -s.s * FORE * ct * s.back; W = H + 1 + 1.5 * st
        sc.flat(Cell({(a, b): 'g' for b in range(round(min(g0, g)) - 2, round(max(g0, g)) + 4) for a in range(-round(W), round(W) + 1 + round(2 * st)) if noise2(a // 2, b // 2) > .25 or abs(a) < W - 2}), s.x, s.y); s.old = (s.old + [B])[-4:]; px = {}
        if s.falls and min(s.old) < B - 3:              # the wall on its way: where its tip was a moment ago, dark, coming apart upwards
            o = min(s.old); [px.__setitem__((a, b), 'y' if abs(a) > hb - 1.6 or abs(a / hb - (1 - abs((b % 13) / 6.5 - 1) * 2)) < .16 else 'n') for b in range(round(o), round(min(B, A)) + 1) for a in range(-round(hb), round(hb) + 1) if soft(a, b, 5) > .62 * (min(B, A) - b) / max(1, min(B, A) - o) - .06]; sc.put(Cell(ink(px)), s.x, s.y, shadow=False, z=s.z - .02)
        n = max(1, round(abs(B - A))); px = {}
        for j in range(n + 1):
            k = j / n; h = lerp(ha, hb, k)
            for a in range(-round(h), round(h) + 1): c = above(s.l, min(L - .1, k * L), a / max(1, h)); px.update({(a, round(lerp(A, B, k))): c}) if c else None
        low, h = max((A, ha), (B, hb)); e = round(1 + 6 * abs(ct))          # the end that looks at us: a frame round a black hole, or the cut of the road
        for a in range(-round(h), round(h) + 1):
            for z in range(1, e + 1): px[a, round(low) + z] = 'y' if z == 1 else ('n' if z > e - 1.5 else 'b') if s.shut else 'b' if abs(a) > h - 2 or z > e - 1.5 or abs(a) < 1 else 'k'
        sc.put(Cell({q: v for q, v in ink(px).items() if v != '#'}), s.x, s.y, shadow=False, z=s.z)
def lands(c, p, foe=None, n=14, life=62):                        # flat: dust to both sides, its lattice printed, what is under it pressed
    L = LEN[p.l - 1] - p.back; p.falls = 0; c.jolt = 3; ys = [p.s * FORE * q for q in range(round(L))]; lay(c, {(a, round(b)): 'g' if abs(a) > 7 else 'w' if abs(a) > 5.4 or abs(a / 6 - (1 - abs((abs(b) / FORE % 13) / 6.5 - 1) * 2)) < .3 else 'l' for b in ys for a in range(-8, 9) if noise2(a, round(b)) > .12 or abs(a) < 7}, p.x, p.y, life)
    for f in (-1, 1): press(c, p.l, p.x + 4 * f, p.y + p.s * FORE * L * .7, 6, f, .75)
    for q in (.3, .9): shed(c, p.l, p.x, p.y + p.s * FORE * L * q, 5, 5, 1.6, 1.7)
    if foe: flat(c, foe, n); foe.y = p.y + p.s * FORE * L * .72; c.stop = 1
def facings(kind):
    def scene(level):
        c = Field2(); h = Hero(c, 88, 78 if kind == 'd' else 88, level, dir='up'); quick = kind == 'd'; L = LEN[level - 1]; F = L * FORE; P = Pole(c, level, -1); keep = {}; P.shut = kind == 'd'
        def body(clip, i, n, each=None):
            h.act, h.i = clip, i
            for q in range(n): each((q + 1) / n) if each else None; yield
        def turn(a, b, n, how, clip, i, y=None, go=0, x=None):
            y0, h0, x0 = P.y, h.y, P.x
            def f(t): e = EASE[how](t); P.th = lerp(a, b, e); P.y = lerp(y0, y, e) if y else P.y; h.y = h0 + go * t
            yield from body(clip, i, n, f)
        def a(s, foe):
            P.s, P.on, P.x, P.y, P.up, P.back, P.z = s, True, h.x + (0 if s < 0 else 11), h.y + (-8 if s < 0 else 5), 0, 0, 0; foe.x = P.x; keys.tap('light')
            yield from turn(150, 92, 6, 'both', 'cleave', 0); yield from turn(92, 88, 3, 'line', 'boulderhead_drop', 0); P.falls = 1; yield from turn(88, 0, 7, 'into', 'thrust', 1); lands(c, P, foe, 10); yield from body('thrust', 2, 7)
            keys.tap('light'); foe.under = 0; foe.hit(1.2, s * .9, 4.4, 24, spin=20); P.y += s * F; yield from turn(180, 92, 10, 'both', 'carry', 1, go=s * (F - 1)); foe.vx = foe.vy = 0; foe.x = P.x; yield from turn(92, 88, 3, 'line', 'boulderhead_drop', 0); P.falls = 1; yield from turn(88, 0, 7, 'into', 'thrust', 1); foe.lift = 0; lands(c, P, foe, 12); yield from body('thrust', 2, 7); P.on = False; gone(c, foe)
        def across_(sc):                                # b's beam lies across: at rest a wall before him, in a swing it goes round him flat
            k = keep.get('b')
            if not k: return
            s = k['s']
            if k['wall']: sc.flat(Cell({(a, b): 'g' for a in range(-round(L / 2), round(L / 2)) for b in (0, 1, 2)}), h.x, k['y']); sc.put(Cell(beam(level, 0, L / 2, False, 1, k['bow'] * -s)), h.x, k['y'], lift=HALF[level - 1], shadow=False, z=.1 * s); return
            def pt(ph, r): return math.cos(math.radians(ph)) * r, math.sin(math.radians(ph)) * r * FORE
            ph, p0 = k['ph'], k['from']; px = {}; span = ph - p0
            if abs(span) > 4:                           # its way: the band of the truss, seen flat, thin and torn at its tail
                for q in range(0, round(abs(span) * 2)):
                    t = q / (abs(span) * 2); g = p0 + span * t
                    if t < k['cut']: continue
                    wide = L * (.1 + .3 * t)
                    for e in range(round(wide * 2)):
                        d = e / 2; X, Y = pt(g, L + 1 - d); arc = abs(g) * L / 57.3; z = wide * abs((arc % 13) / 6.5 - 1)
                        if t < .4 and soft(arc, d, 5) > .3 + t * 1.6: continue
                        px[round(X), round(Y)] = 'W' if d < 1.6 else 'y' if d > wide - 1.4 or abs(d - z) < 1.1 else 'n'
                sc.put(Cell(ink(px)), h.x, h.y, lift=8, shadow=False, z=.45 * s)
            el = math.radians(k.get('el', 0)); back = k.get('back', 0); X, Y = pt(ph, math.cos(el)); Y -= math.sin(el); q = math.hypot(X, Y); fn = SKIN[level - 1]; px = ink(shape(lambda u, v: {'L': 'W', 'D': 'b', 'Y': 'W'}.get(fn(u / q + back, v, L), fn(u / q + back, v, L)) if u > -back * q else None, math.degrees(math.atan2(Y, X)), (L + 4, 12))); sx, sy = pt(ph, L * math.cos(el))
            if quick: sc.flat(Cell({(round(sx * i / 40) + a, round(sy * i / 40) + o): 'g' for i in range(-round(back / L * 40), 41 - round(back / L * 40)) for o in range(3) for a in range(-2, 3)}), h.x + k.get('dx', 0), h.y + k.get('dy', 0))
            else: sc.flat(Cell({(round(sx * i / 40), round(sy * i / 40) + o): 'g' for i in range(41) for o in (0, 1, 2)}), h.x, h.y)
            sc.put(Cell({p: v for p, v in px.items() if v != '#'}), h.x + X * 5 + k.get('dx', 0), h.y + Y * 5 + k.get('dy', 0), lift=k.get('lift', 8), shadow=False, z=k.get('z', .35 * (1 if Y > 0 else -1)))
        if kind in 'bd': c.each.append(lambda sc, t: across_(sc))
        def swing_(k, a0, a1, foe, s, clip, rest=5):
            k.update(wall=False, ph=a0, cut=0); k['from'] = a0
            for q in range(4): k['ph'] = lerp(a0, a1, (.18, .5, .82, 1)[q]); h.act, h.i = clip, 1 if q < 2 else 2; (foe.hit(.8 * (1 if a1 * s < a0 * s else -1), s * 1.3, 2.4, 16, spin=16), setattr(c, 'jolt', 3), shed(c, level, h.x, h.y + s * F, 8, 7, 1.8, 1.4), setattr(c, 'stop', 1)) if q == 1 else None; yield
            for q in range(rest): k['cut'] = .3 + .17 * q; k['ph'] = a1 + (a1 - a0) * .04 * q; h.act, h.i = clip, 2 if q < 3 else 3; yield
        def b(s, foe):
            k = keep['b'] = dict(s=s, wall=True, bow=0, y=h.y + s * 6, ph=0, cut=0); k['from'] = 0; keys.tap('light'); y1 = h.y + s * (13 if s < 0 else 9); foe.held_ = True
            yield from body('back', 0, 5, lambda t: k.update(y=lerp(h.y + s * 4, y1, EASE['both'](t)))); c.dust(h.x - 16, k['y'], 5, -1); c.dust(h.x + 16, k['y'], 5, 1); c.jolt = 2; y0 = foe.y; foe.show = 'hit'
            yield from body('shove_stab', 1, 6, lambda t: (setattr(foe, 'y', lerp(y0, y1 + s * 6, t ** 3)), setattr(foe, 'lift', 7 * math.sin(math.pi * t)))); foe.show = None; foe.held_ = False; foe.hit(0, s * 2.1, 2.6, 14, spin=20, scrap=False); foe.vy = s * 1.5; c.jolt = 3; c.burst('spark', h.x, k['y'] + s * 3, 9, 12, 2.4, lift=1.5, life=12)
            yield from body('shove_stab', 1, 10, lambda t: k.update(bow=6 * (1 - t * .5) + math.sin(t * 30))); keys.tap('light'); A0, A1 = (30, -205) if s < 0 else (150, 385); A1 = -205 if s < 0 else -35; A0 = 35 if s < 0 else 205
            foe.y = h.y + s * 30; foe.x = h.x; foe.vy = 0; k.update(wall=False, ph=A0, cut=1); k['from'] = A0; yield from body('sweep', 0, 4); yield from swing_(k, A0, A1, foe, s, 'sweep'); foe.x = lerp(foe.x, h.x, .7); foe.y = h.y + s * 30; keys.tap('light'); yield from body('back', 0, 3); yield from swing_(k, A1, A0, foe, s, 'back'); keep['b'] = None; gone(c, foe)
        def cc(s, foe):
            P.s, P.on, P.back, P.z = s, True, 0, -.3 if s < 0 else .3; P.x, P.y, P.up, P.th = h.x + (0 if s < 0 else 0), h.y, 5, 0; keys.tap('light'); y0 = h.y; b0 = L * ARM; foe.x = h.x
            yield from body('thrust', 1, 5, lambda t: setattr(P, 'y', y0 + s * lerp(-14, 6, EASE['out'](t)))); foe.hit(0, s * .2, 0, 30, size=.7); c.jolt = 1; P.back = b0; P.y += s * b0 * FORE; P.up = 8; q0 = block(9, 6, 3, 0, 'stone', 1, 2); st = lambda sc, t: P.on and P.back and sc.put(Cell({(a - 4, b - 5): v for (a, b), v in q0.items()}), P.x, P.y, shadow=False, z=P.z - .05); c.each.append(st); yield from body('back', 0, 5, lambda t: setattr(P, 'th', -13 * t)); foe.stunned = 60; foe.vy = 0
            keys.tap('light'); hy = P.y - s * b0 * FORE
            def on(t): P.th = lerp(-13, 32, EASE['into'](t)); h.y = hy - s * 1; h.lift = max(0, 8 - b0 * math.sin(math.radians(P.th)) - 3); h.z = -.6 if s > 0 else .6; r = (L - b0) * .82; foe.grip = True; foe.y = P.y + s * FORE * r; foe.lift = max(0, math.sin(math.radians(P.th)) * r + 8 if P.th > 0 else 6); foe.z = .6 if s > 0 else 0
            yield from body('cleave', 1, 6, on); lay(c, {(a, o): 'k' if (a / 11) ** 2 + (o / 4) ** 2 < .8 else 'w' for a in range(-11, 12) for o in range(-4, 5) if (a / 11) ** 2 + (o / 4) ** 2 < 1.1}, P.x, P.y + s * FORE * 20); shed(c, level, P.x, P.y + s * 14, 6, 12, 2, 2.2); c.jolt = 3
            def hold(t): P.th = 32 + 3 * math.sin(t * 9); foe.lift = math.sin(math.radians(P.th)) * (L - b0) * .82 + 8
            yield from body('cleave', 2, 12, hold); foe.grip = None; foe.hit(0, s * .1, 4, 26, spin=14); keys.tap('light'); h.lift = 0; h.z = 0; P.back = 0; P.up = 2; P.y = h.y + s * (8 if s < 0 else 5); P.x = h.x + (0 if s < 0 else 11); yield from turn(120, 92, 5, 'both', 'cleave', 0); P.falls = 1; yield from turn(92, 0, 4, 'into', 'chop', 1); foe.x = P.x; foe.lift = 0; lands(c, P, foe, 10); yield from body('chop', 2, 9); P.on = False; gone(c, foe)
        def shouldered(s, bob=0): P.s, P.on, P.back, P.th, P.up, P.x, P.y, P.z, P.falls = s, True, L * .62, (16 if s < 0 else -8) + bob, 13 - bob, h.x + 11, h.y, .3 * s, 0
        def d(s, foe):                                  # the pick: round, back, up on its end, down, and under it again
            k = keep['b'] = dict(s=s, wall=False, bow=0, cut=1, back=L * .38, dx=11, lift=13); A0, A1, R0 = (35, -205, 90) if s < 0 else (205, -35, 270); k.update(ph=R0, **{'from': R0}); P.on = False; keys.tap('light')
            def pull(t): e = EASE['both'](t); k.update(ph=lerp(R0, A0, e), back=lerp(L * .38, 0, min(1, e * 1.3)), dx=lerp(11, 0, e), lift=lerp(13, 8, e)); k['from'] = k['ph']
            yield from body('sweep', 0, 5, pull); c.dust(h.x + 8, h.y + 2, 4, 1); [k.pop(q) for q in ('back', 'dx', 'lift')]; yield from swing_(k, A0, A1, foe, s, 'sweep'); foe.x = lerp(foe.x, h.x, .7); foe.y = h.y + s * 30
            keys.tap('light'); yield from body('back', 0, 3); yield from swing_(k, A1, A0 + (-45 if s < 0 else 45), foe, s, 'back', 3); keys.tap('light'); a0 = k['ph']; k.update(cut=1); k['from'] = a0; px_ = 0 if s < 0 else 11; py = -8 if s < 0 else 5
            def up_(t): e = EASE['both'](t); k.update(el=88 * e, dx=px_ * e, dy=py * e, lift=lerp(8, 0, e)); k['from'] = k['ph']
            yield from body('shove_stab', 0, 4, up_); keep['b'] = None; c.thud(h.x + px_, h.y + py, .3); P.s, P.on, P.x, P.y, P.up, P.back, P.z, P.th = s, True, h.x + px_, h.y + py, 0, 0, 0, 90; foe.vx = foe.vy = 0; foe.x = P.x; foe.y = P.y + s * F * .7
            yield from turn(90, 86, 2, 'line', 'shove_stab', 1); P.falls = 1; yield from turn(86, 0, 6, 'into', 'thrust', 1); foe.lift = 0; lands(c, P, foe, 9, 30); yield from body('thrust', 2, 4)
            H = lambda u: -math.degrees(math.asin(u / L)); y0, hy = P.y, h.y
            yield from body('cleave', 1, 2, lambda t: setattr(h, 'y', hy + s * 2 * t)); yield from body('cleave', 1, 3, lambda t: (setattr(P, 'up', 5 * math.sin(math.pi * t)), setattr(P, 'th', H(P.up)))); gone(c, foe); c.dust(P.x - 6, P.y, 4, -1); c.dust(P.x + 6, P.y, 4, 1)
            yield from body('cleave', 3, 3, lambda t: (setattr(P, 'up', 13 * t), setattr(P, 'th', H(P.up)), setattr(P, 'x', lerp(h.x + px_, h.x + 11, t)), setattr(P, 'y', lerp(y0, h.y, t)), shed(c, level, P.x, P.y + s * 10, 6, 2, .5, .4))); th0 = P.th; P.z = .3 * s
            yield from body('carry', 1, 4, lambda t: (setattr(P, 'back', L * .62 * EASE['both'](t)), setattr(P, 'th', lerp(th0, 22 if s < 0 else -4, t ** 2)), setattr(h, 'lift', 1.5 * abs(math.sin(math.tau * t))), setattr(h, 'y', h.y + s), setattr(P, 'y', h.y))); c.thud(P.x, P.y - s * 15, .3); h.lift = 0; shouldered(s, 2); yield from body('cleave', 3, 1); shouldered(s)
        do = dict(a=a, b=b, c=cc, d=d)[kind]; far = {'a': 26, 'b': 44, 'c': 32, 'd': 30}[kind]; A = Mob(c, 88, h.y - far - 6, 'crab', 'left'); D = Mob(c, 88, 90, 'crab', 'left'); D.hidden = True; y1 = {'a': 33, 'b': 40, 'c': 34, 'd': 43}[kind]
        def round_():                                   # he turns, the beam on his shoulder comes round with him
            k = keep['b'] = dict(s=-1, wall=False, bow=0, cut=1, back=L * .38, dx=11, lift=13, ph=90); P.on = False
            for q in range(6): k['ph'] = k['from'] = 90 + 180 * EASE['both']((q + 1) / 6); h.act, h.i = 'move', q // 2; h.dir = ('up', 'left', 'down')[q // 2]; yield
            keep['b'] = None; h.dir = 'down'; shouldered(1)
        def go():
            keys.say('HE LOOKS UP'); shouldered(-1) if quick else None; yield from h.stand(4 if quick else 6); yield from do(-1, A); h.lift = 0; yield from h.stand(2 if quick else 5); keys.stick(0, -1) if h.y > y1 else None
            h.act = 'run'; h.dir = 'up'; n = max(1, round(abs(h.y - y1) / 4)); y0 = h.y
            for q in range(n): h.i = q // 2 % 6; h.y = lerp(y0, y1, (q + 1) / n); shouldered(-1, q // 2 % 2) if kind == 'd' else None; yield
            yield from round_() if kind == 'd' else (); keys.stick(); h.dir = 'down'; keys.say('AND DOWN'); D.hidden = False; D.y = h.y + far + 6; yield from h.stand(2 if quick else 7, 'down'); yield from do(1, D); keys.say(); h.lift = 0; yield from h.stand(16)
        return c.film(go(), n=dict(a=150, b=148, c=146, d=150)[kind])
    return scene
SCENES = dict(arms=arms, a_light=a_light, a_heavy=a_heavy, a_big=a_big, a_fight=a_fight, a_updown=facings('a'), b_light=b_light, b_heavy=b_heavy, b_big=b_big, b_fight=b_fight, b_updown=facings('b'), c_light=c_light, c_heavy=c_heavy, c_big=c_big, c_fight=c_fight, c_updown=facings('c'), d_light=d_light, d_big=d_big, d_fight=d_fight, d_updown=facings('d')); LEVELS = dict(a_updown=(2,), b_updown=(2,), c_updown=(2,), a_big=(2,), a_fight=(3,), b_big=(2,), b_fight=(3,), c_big=(2,), c_fight=(3,), d_updown=(2,), d_big=(2,), d_fight=(3,))
