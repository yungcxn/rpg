# dreck.py: Dreck, the never washed knife, three sets: a Strings, b Wiped On You, c Hangs On. all filth is one matter a level (MAT):
# ribbon() lays it along a path, Clot throws it, mark() leaves it in the ground. places are world px: x, y the ground line, up the height
from arms import *
import keys
MAT = {1: dict(d='w', m='w', h='u', a='u', g='w'), 2: dict(d='w', m='u', h='o', a='o', g='w'), 3: dict(d='k', m='n', h='g', a='l', g='k')}   # dark, body, lit rim, accent, ground
R = random.Random(4)
def lay(sc, px, y, z=0, glow=False): px and sc.put(Cell({(x, b - round(y)): v for (x, b), v in px.items()}, glow), 0, y, shadow=False, z=z)
def bez(a, b, c, n=40): return [((1 - t) ** 2 * a[0] + 2 * t * (1 - t) * b[0] + t * t * c[0], (1 - t) ** 2 * a[1] + 2 * t * (1 - t) * b[1] + t * t * c[1]) for t in (i / n for i in range(n + 1))]
def ribbon(P, wid, L, seed=0, torn=.4, brush=0, gone=0, tones=None):   # P: screen points; wid(k) half width; brush: how much it is hairs of a brush; gone 0..1 it falls to holes
    M = MAT[L]; out = {}; n = len(P); s = 0; d, m, h = tones or (M['d'], M['m'], M['h'])
    for i in range(n - 1):
        (x0, y0), (x1, y1) = P[i], P[i + 1]; l = math.hypot(x1 - x0, y1 - y0) or 1e-6; nx, ny = -(y1 - y0) / l, (x1 - x0) / l; nx, ny = (nx, ny) if ny > 0 or (ny == 0 and nx > 0) else (-nx, -ny)
        for q in range(max(1, math.ceil(l * 1.5))):
            t = q / max(1, math.ceil(l * 1.5)); k = (i + t) / (n - 1); w = wid(k); x, y = lerp(x0, x1, t), lerp(y0, y1, t); s += l / max(1, math.ceil(l * 1.5))
            if w <= 0: continue
            e0, e1 = w * (1 - torn * soft(int(s), 3, seed)), w * (1 - torn * soft(int(s) + 50, 9, seed))
            for j in range(-round(e0 * 2), round(e1 * 2) + 1):
                v = j / 2; c = v / max(.7, w); hair = noise2(round(v * 1.2) + 40, 7, seed)
                if brush and w > 1.2 and hair < brush * (.35 + k * .9): continue
                if gone and soft(int(s), int(v * 2) + 30, seed + 5) < gone: continue
                a = round(x + nx * v), round(y + ny * v); tone = h if j <= -round(e0 * 2) + (1 if w < 2.4 else 2) and soft(int(s), 1, seed + 2) > .3 else m if c < .2 + .5 * (hair - .5) else d
                if out.get(a) in (None, d) or tone == h: out[a] = tone
    return out
class Clot:                                             # one thrown piece: 1 a clod that turns, 2 rust: a leaf that flutters or a drop, 3 a drop of rot that draws a thread; then its splat
    def __init__(s, c, x, y, up, vx, vy, vu, r, L, rest=38, g=.24, leaf=None): s.x, s.y, s.up, s.vx, s.vy, s.vu, s.r, s.L, s.g, s.rest, s.t, s.c, s.seed, s.down = x, y, up, vx, vy, vu, r, L, g, rest, 0, c, R.randrange(99), None; s.leaf = L == 2 and R.random() < .5 if leaf is None else leaf; c.each.append(s.draw)
    def draw(s, sc, t):
        s.t += 1
        if s.down is None:
            s.x += s.vx; s.y += s.vy; s.up += s.vu; s.vu -= s.g * (.45 if s.leaf and s.vu < 0 else 1); s.x += math.sin(s.t * .5 + s.seed) * .7 if s.leaf and s.vu < 0 else 0
            if s.up <= 0: s.down = s.t; s.rest and mark(s.c, s.x, s.y, s.r * (1.5 if s.L == 1 else 2), s.L, 0 if s.vx >= 0 else 180, s.rest); return
            M = MAT[s.L]; r = s.r; a = math.degrees(math.atan2(-(s.vu), s.vx or .01))
            if s.leaf: th = abs(math.cos(s.t * .55 + s.seed)) * r * .8 + .6; f = lambda u, v: None if abs(u) > r * 1.5 or abs(v) > th * (1 - abs(u) / (r * 2.2)) else M['h'] if v < -.2 and u < r * .5 else M['m']; a = s.seed * 7 + s.t * 9
            elif s.L == 1: f = lambda u, v: None if max(abs(u) * .9, abs(v) * 1.15, (abs(u) + abs(v)) * .72) > r else 's' if v < -r * .3 and u < 0 and r > 1.4 else 'u' if v < r * .35 else 'w'; a = s.t * 14 + s.seed * 9
            else: sp = min(7, 1.5 + math.hypot(s.vx, s.vu) * (1.9 if s.L == 3 else 1.3)); f = lambda u, v: None if u > r or u < -sp - r or abs(v) > (math.sqrt(max(0, r * r - u * u)) if u > 0 else r * (1 + u / (sp + r)) ** 1.3 + .3) else M['h'] if v < -r * .25 and u > -r * .8 else M['m'] if v < r * .4 else M['d']
            lay(sc, ink({(x + round(s.x), y + round(s.y - s.up)): v for (x, y), v in shape(f, a, (r * 2 + 7, r + 1)).items()}), s.y, 1)
def mark(c, x, y, r, L, way=0, life=42, wide=1.0):      # a torn splat in the ground, two tones, fingers along its way; it dries from the rim in
    seed = R.randrange(999); t0 = c.t; f = -1 if 90 < way % 360 < 270 else 1; M = MAT[L]
    def d(sc, t):
        k = t - t0
        if k > life: return
        q = min(1, .55 + k * .2); lim = q * (1 if k < life - 16 else max(0, (life - k) / 16)); px = {}
        for a in range(-math.ceil(r * 1.4), math.ceil(r * 2.1) + 1):
            for b in range(-math.ceil(r * .8), math.ceil(r * .8) + 1):
                w = noise2(b + 20, 3, seed); e = math.hypot(a / (1 + (.9 * w if a > 0 else 0)), b * 2.1) / r / wide + (soft(a + 60, b * 2 + 60, seed) - .5) * .7
                if e < lim: px[a * f, b] = M['a'] if e < lim * .3 and L > 1 and soft(a, b, seed + 1) > .62 else ('u' if L != 3 else 'n') if soft(a * 2, b * 2 + 9, seed + 3) > .56 else M['g']
        sc.flat(Cell({**{(a, b + 1): 'g' for a, b in px if (a, b + 1) not in px}, **px}), x, y)
    c.each.append(d)
def fling(c, x, y, up, n, L, way=0, wide=60, power=2.4, lift=2.2, r=2.0, rest=38):    # way 0 right, 180 left; the first pieces are the big ones
    for i in range(n): a = math.radians(way + (i / max(1, n - 1) - .5) * wide + R.uniform(-8, 8)); p = power * R.uniform(.45, 1.1); Clot(c, x, y + R.uniform(-1, 2), max(1, up), math.cos(a) * p, math.sin(a) * p * .4, lift * R.uniform(.55, 1.2), max(1.1, r * (1.15 - .6 * i / n) * R.uniform(.85, 1.1)), L, rest)
def spurt(c, x, y, up, L, way=0, size=1.0, n=None, z=3):              # out of the wound: tongues that shoot, bend down and let go of drops
    t0 = c.t; n = n or (3, 4, 5)[L - 1]; T = [(way + (i / (n - 1) - .5) * (70, 95, 120)[L - 1] + R.uniform(-9, 9), R.uniform(.7, 1.15) * (9, 13, 17)[L - 1] * size, R.randrange(99)) for i in range(n)]
    def d(sc, t):
        k = t - t0
        if k > 6: return
        px = {}; q = (.55, .9, 1, 1.08, 1.12, 1.15, 1.18)[k]; s0 = (0, 0, .05, .22, .42, .62, .8)[k]
        for a, l, sd in T: b = math.radians(a); e = x + math.cos(b) * l * q, y - up + math.sin(b) * l * q + k * k * .28; o = lerp(x, e[0], s0), lerp(y - up, e[1], s0); px.update(ribbon(bez(o, ((o[0] + e[0]) / 2, (o[1] + e[1]) / 2 - 3), e, 14), lambda u: (.7 + 1.9 * u * (1.25 - u)) * (1 - k * .1) * size ** .5, L, sd, .3))
        lay(sc, ink(px), y, z)
    c.each.append(d); fling(c, x, y, up, round((3, 4, 5)[L - 1] * size), L, way, 110, 1.5 + .5 * size, 1.9, (1.5, 1.7, 2)[L - 1], 30)
def jab(c, x0, y, up0, x1, up1, L, w=2.2):              # the stab's own smear: a dirty streak from where it was to where it is in, thick at the point
    t0 = c.t; seed = R.randrange(99)
    def d(sc, t):
        k = t - t0
        if k > 4: return
        a = lerp(0, .75, k / 4); lay(sc, ink(ribbon([(lerp(x0, x1, lerp(a, 1, u / 12)), y - lerp(up0, up1, lerp(a, 1, u / 12)) + k * .4) for u in range(13)], lambda u: w * (.25 + u) * (1 - k * .16), L, seed, .35, .35, k * .12, ('u', 's', 'W') if L == 1 else None)), y, .7)
    c.each.append(d)
def blister(c, x, y, L, r, wait=0, life=16):            # a bubble in the filth: swells, thins, bursts and leaves its rim
    t0 = c.t + wait; done = []; M = MAT[L]
    def d(sc, t):
        k = t - t0
        if k < 0 or k > life + 5: return
        px = {}
        if k <= life:
            q = r * (min(1, k / life * 1.25) ** .7 + (.12 if k > life - 3 else 0)); hi = q * 1.05
            for a in range(-math.ceil(q), math.ceil(q) + 1):
                for b in range(-math.ceil(hi), 2):
                    e = math.hypot(a / max(.1, q), (b if b < 0 else b * 2) / max(.1, hi))
                    if e <= 1: g = a * .5 + b * .8; px[a, b] = M['h'] if e > .62 and g < -q * .45 else 'W' if L > 1 and q > 3 and -q * .6 < a < -q * .25 and -hi * .7 < b < -hi * .4 else M['m'] if g < q * .1 else M['d']
        else:
            if not done: done.append(1); fling(c, x, y, r, 2 + (r > 5), L, -90, 200, 1.1, 2.2, 1.5, 24)
            for i in range(5): a = (i - 2) * r * .5; h = (r * .9, r * 1.1, r * .8, r * .5, 2)[k - life - 1] * (1 - abs(i - 2) * .14); px.update({(round(a * (1 + (k - life) * .12)), -j): M['h'] if j > h - 2 else M['m'] for j in range(round(h))})
        lay(sc, ink({(a + round(x), b + round(y)): v for (a, b), v in px.items()}), y, .1)
    c.each.append(d)
class Knife:
    """dirt 0..1 how much filth is on the blade, shine frames left of a freshly wiped edge, sunk: in the foe to the grip, spool 0..1 strings wound on it"""
    def __init__(s, l): s.l, s.reach, s.dirt, s.shine, s.sunk, s.spool, s.t, s.roll = l, (13, 16, 20)[l - 1], .5, 0, False, 0, 0, 0; s.flies = l == 3; s.carried = False
    def live(s, h):
        s.t += 1; s.shine -= 1
        if h.held and not s.sunk and s.dirt > .2 and s.t % (26, 17, 13)[s.l - 1] == 0: x, y, up = h.tip(s.reach - 3); Clot(h.c, x, y, max(1, up - 2), 0, 0, 0, (1.2, 1.4, 1.7)[s.l - 1], s.l, 34, .2, s.l == 2 and s.t % 2 == 0)
    def blade(s, u, v):
        l, R_ = s.l, s.reach; k = u / R_; v = v * (1 if abs(math.cos(s.roll)) > .5 else 1.9)      # turned on its edge it is thin
        if -5 <= u < 0: return ('W' if l == 1 and u < -4 else 'w' if int(u - 9) % 2 else ('u', 'u', 'g')[l - 1]) if abs(v) <= 1.1 else None
        if 0 <= u < 1.5: return ('n', 'w', 'n')[l - 1] if abs(v) < (2, 2.6, 3)[l - 1] else None
        if s.sunk or u < 0 or u > R_: return None
        if l == 1: top, bot = -1.1 + max(0, k - .7) * 4.6, 1.6 * (1 if k < .75 else (1 - k) / .25 + .2)
        elif l == 2: top, bot = (-1.9 if k < .5 else .1 if k < .64 else -4.2 + (k - .64) * 9 if k < .84 else -2.2 + (k - .84) * 2), (2.3 if k < .7 else 2.3 - (k - .7) * 13)     # a gut hook in the back, the point up
        else: top, bot = -2.7 + (.7 if 5 < u < 7 else 0), 2.9 + (1.3 if int(u) % 4 in (1, 2) else -.5)
        if l == 3 and u > R_ - 5 and (v > 1.6 and u > R_ - 1.4 or -1.1 < v < .5 and u > R_ - 3.6 or v < -1.4 and u > R_ - 2.2): return None                        # snapped: three teeth
        if not top <= v <= bot: return None
        if l == 2 and abs(v + .2) < .7 and (3.4 < u < 5.4 or 6.6 < u < 7.7): return 'k'
        if s.shine > 0: return 'W' if v > bot - 1.5 or u % 9 < 2 else ('y', 'o', 'y')[l - 1]
        if s.spool and 2 < u < R_ - 1 and abs(v) < 5: return MAT[l]['h'] if int(u + v * .6 + s.t * .5) % 3 == 0 else MAT[l]['m']
        if k > 1.02 - s.dirt * .8 + (soft(int(u), int(v * 2) + 9, 3) - .5) * .5 and s.dirt: return MAT[l]['h'] if v < top + .9 and soft(int(u), 4, 8) > .4 else MAT[l]['m'] if v < bot - 1.4 else MAT[l]['d'] if l < 3 else 'w'
        return (('W' if v > bot - 1.1 else 'y' if v > -.3 else 'b'), ('s' if v > bot - 1 else 'o' if v > .2 else 'u'), ('l' if v > bot - 1 and soft(int(u), 2, 5) > .3 else 'y' if v > bot - 1.9 else 'n'))[l - 1]
    def draw(s, h, at, ang):
        w = 1 + s.spool * .9; q = shape(lambda u, v: s.blade(u, v / (w if u > 2 else 1)), ang, (s.reach + 1, 7), at); a = math.radians(ang); M = MAT[s.l]
        if not s.sunk and s.dirt > .15 and h.held:                        # it hangs off the edge: crumbs of mud, rust sludge, threads of rot
            for i, (u, n) in enumerate((((.7, 2),), ((.55, 3), (.85, 5)), ((.35, 5), (.6, 8), (.85, 6)))[s.l - 1]):
                x, y = at[0] + math.cos(a) * s.reach * u, at[1] + math.sin(a) * s.reach * u + 1; L_ = n * min(1, s.dirt * 1.3) * (.6 + .4 * math.sin(s.t * .24 + i * 2)); [q.setdefault((round(x + math.sin(s.t * .2 + j * .4 + i) * j * .12), round(y + j)), M['m'] if j < L_ - 1.5 else M['h']) for j in range(round(L_) + 1)]
        if s.l == 3 and s.dirt and not s.sunk:                            # a blister on the blade that swells and goes flat
            r = (s.t % 34) / 34 * 2.7; x, y = at[0] + math.cos(a) * 9 + math.sin(a) * 2, at[1] + math.sin(a) * 9 - abs(math.cos(a)) * 2; q.update({(round(x) + i, round(y) + j): 'l' if i + j < 0 else 'g' for i in range(-3, 4) for j in range(-3, 4) if r > 1 and math.hypot(i, j) < r})
        q = ink(q); q = {p: v for p, v in q.items() if not (p[0] * h.f < at[0] * h.f - 5 and p[1] < -11)} if s.sunk else q
        if h.act in ('move', 'run', 'walk', 'idle'):                      # a frame that shows no arm of its own: sleeve and fist
            for i in range(9): x, y = round(lerp(2 * h.f, at[0], i / 8)), round(lerp(-10, at[1], i / 8)); q[x, y] = 'u'; q.setdefault((x, y + 1), 'k'); q[x, y - 1] = 'k' if q.get((x, y - 1)) in (None, 'k') else q[x, y - 1]
        q.update({(at[0] + i, at[1] + j): 'o' if i + j < 1 else 'u' for i in (0, 1) for j in (0, 1)})
        return q
def flies(c, who, n=5, life=9999, up=14):               # level 3 brings its own: they circle the filth, scatter when he strikes and come back
    t0 = c.t; S = [(R.random() * 6, R.uniform(.09, .16), R.uniform(6, 12), R.randrange(9)) for _ in range(n)]; P = [[None, None] for _ in S]
    def d(sc, t):
        if t - t0 > life: return
        g = who(); 
        if not g: return
        for (a, v, r, q), p in zip(S, P):
            x, y = g[0] + math.cos(a + t * v) * r + math.sin(t * .37 + q) * 3, g[1] - g[2] - 3 + math.sin(a * 2 + t * v * 1.7) * r * .5; p[0] = x if p[0] is None else p[0] + max(-3.2, min(3.2, x - p[0])); p[1] = y if p[1] is None else p[1] + max(-3.2, min(3.2, y - p[1])); w = (t + q) % 2
            lay(sc, {(round(p[0]), round(p[1])): 'k', (round(p[0]) + 1, round(p[1])): 'k', (round(p[0]) - w, round(p[1]) - 1): 'W', (round(p[0]) + 1 + w, round(p[1]) - 1): 'y'}, g[1], 7)
    c.each.append(d)
class Him2(Hero):                                       # him with Dreck in hand: a stab that finds its foe, a step back that keeps the blade on him
    def __init__(s, c, x, y, l, dir='right'): super().__init__(c, x, y, l, dir); s.weapon = Knife(l); s.L = l; l == 3 and flies(c, lambda: (*s.tip(10),) if s.held else None, 4)
    def gap(s, foe, deep=0): return max(-5, min(15, abs(foe.x - s.x) - 10 - s.weapon.reach + 3 + deep))
    def stab(s, foe, clip, ang, wind=(4, None), out=2, hold=3, back=4, up=9, power=1.0, vx=.5, on=None, turn=0):
        back0 = ang - 25 if wind[1] is None else wind[1]; yield from s.play(Beat(clip, 0, wind[0], ang=back0, how='both', go=-2)); a = s.tip(); go = s.gap(foe) + 2 if foe else 9
        yield from s.play(Beat(clip, 1, out, ang=ang, how='snap', go=go)); b = s.tip(); jab(s.c, a[0] - 3 * s.f, s.y, a[2], b[0], b[2], s.L, 1.7 + .35 * s.L)
        if foe:
            foe.hit(vx * s.f, 0, 0, 16, scrap=False); spurt(s.c, foe.x - foe.w * .4 * s.f, foe.y, up, s.L, -90 - 38 * s.f, .75 * power); s.weapon.dirt = min(1, s.weapon.dirt + .34); on and on(foe)
        yield from s.play(Beat(clip, 1, hold, ang=ang + turn)); yield from s.play(Beat(clip, 3, back, ang=ang + 14, go=-3))
    def step(s, dx, n, ang=8, how='line', fn=None, run=False, at=(9, -9)):   # keeps the knife out and his face to the foe
        for k in range(n):
            s.act, s.held, s.own, s.shift = 'run' if run else 'move', True, at, (0, 0); m = EASE[how]((k + 1) / n) - EASE[how](k / n); s.x += dx * m; s.i = (k // 3 if dx * s.f > 0 else -k // 3) % 6; s.ang = lerp(s.ang, ang, .3); fn and fn(k); yield
        s.own = None
    def drag_(s, n, clip='swing', i=3, ang=8): yield from s.play(Beat(clip, i, n, ang=ang))
def comes(f, h, r=22, speed=.8): f.way = lambda: (h.x + (r if f.x > h.x else -r), h.y) if abs(f.x - h.x) > r + 1 or abs(f.y - h.y) > 3 else None; f.speed = speed
# a: strings. every stab leaves one from the wound to the knife; the rip tears all at once
class Strand:
    def __init__(s, h, foe, up, wide=1.0, rest=24, dx=None): s.h, s.foe, s.up, s.wide, s.rest, s.dx, s.t, s.seed, s.also = h, foe, up, wide, rest, -foe.w * .3 * (1 if foe.x > h.x else -1) if dx is None else dx, 0, R.randrange(99), None; h.strands.append(s); s.slot = {0: 0, 1: 2, 2: 1}[min(range(3), key=lambda q: abs((4, 8, 12)[q] - up))] if wide < 1.5 else 0; s.slot = 2 - (up > 6) - (up > 9)
    def at(s): return s.foe.x + s.dx, s.foe.y, s.up + s.foe.lift
    def path(s):
        a = s.at(); b = s.h.tip(s.h.weapon.reach * (.95 - .27 * s.slot)); A, B = (a[0], a[1] - a[2]), (b[0], b[1] - b[2]); d = math.hypot(B[0] - A[0], B[1] - A[1]); sag = min(max(0, s.rest - d) * .55 + 1.5, max(1, s.foe.y + 1 - max(A[1], B[1]) if s.up < 99 else 9)); s.tight = d / s.rest
        P = [(lerp(A[0], B[0], k / 24), lerp(A[1], B[1], k / 24) + sag * 4 * k / 24 * (1 - k / 24)) for k in range(25)]
        if s.tight > .95: P = [(x, y + math.sin(i * 1.3 + s.t * 2.2) * .5) for i, (x, y) in enumerate(P)]
        return P
    def draw(s, sc):
        L = s.h.L; M = MAT[L]; s.t += 1; P = s.path(); q = min(1, s.t / 3); w = s.wide; px = {}
        tight = s.tight > .82; thin = lambda k: max(.5, w * (.6 + 1.3 * abs(k - .5) ** 1.5 * 2) * (.62 if tight else 1))
        if w > 1.5: px = ribbon(P, lambda k: w * (.8 + .25 * math.sin(k * 22 + s.t * .3)), L, s.seed, .2)
        else:
            for i in range(24):
                for j in range(4): x, y = lerp(P[i][0], P[i + 1][0], j / 4), lerp(P[i][1], P[i + 1][1], j / 4); k = (i + j / 4) / 24; px[round(x), round(y)] = 'W' if tight and abs((k * 3 - s.t * .11) % 1 - .5) < .07 else M['m'] if L > 1 or tight else 'u'; thin(k) > .95 and px.setdefault((round(x), round(y) + 1), M['d'] if L < 3 else 'n')
        for i in range(3 if w < 1.5 else 4):                 # beads that slide to the lowest point and drop off there
            k = (.12 + .38 * min(1, ((s.t + i * 9) % 30) / 22)) if i % 2 else 1 - (.1 + .4 * min(1, ((s.t + i * 11) % 34) / 24)); x, y = P[round(k * 24)]; r = (1.3, 1.5, 1.8)[L - 1] * (w ** .4); px.update({(round(x) + a, round(y) + b): M['h'] if a + b < 0 else M['m'] for a in range(-2, 3) for b in range(-2, 4) if math.hypot(a, b * (.75 if b > 0 else 1)) <= r})
        lay(sc, ink(px), s.foe.y, .65)
        if L > 1 and s.t % (13, 13, 10)[L - 1] == 6: x, y = max(P, key=lambda p: p[1]); Clot(s.h.c, x, s.foe.y, max(1, s.foe.y - y), 0, 0, 0, 1.4, L, 40, leaf=False)
def strings(c, h):
    h.strands = []
    def d(sc, t): [s.draw(sc) for s in list(h.strands)]
    c.each.append(d)
def part(c, h, s):                                      # one string gives: both halves curl back into their ends
    P = s.path(); L = h.L; h.strands.remove(s); t0 = c.t; foe = s.foe
    def d(sc, t):
        k = t - t0
        if k > 6: return
        px = {}
        for Q in (P[:12], P[:11:-1]): n = max(2, round(12 * (1 - k / 7))); r = Q[:n]; e = len(r) - 1; r = [(x + math.sin(i * .9 + k) * i / 12 * k * .7, y + (i / 12) ** 2 * (k * 2.2 - 4)) for i, (x, y) in enumerate(r)]; px.update(ribbon(r, lambda u: .5 + u * u * 1.6, L, 3, .1))
        lay(sc, ink(px), foe.y, .66)
    c.each.append(d); Clot(c, P[12][0], foe.y, foe.y - P[12][1], 0, 0, .8, 1.5, L, 34)
def rag(c, h, foes, L, size=1.0, n=5):                  # the rip: all strings at once come out as one torn rag of filth, broad at the knife, tongues at the end
    t0 = c.t; f = h.f; ends = [(foes[i % len(foes)], R.uniform(3, foes[i % len(foes)].high + 4), R.uniform(-4, 5), R.randrange(99)) for i in range(n)]; st = [(q.x, q.y) for q, *_ in ends]; done = []; H = []; hold = (4, 5, 6)[L - 1]
    def d(sc, t):
        k = t - t0
        if k > hold + 3: return
        if k <= hold: H.append(h.tip(h.weapon.reach * .75))
        a = H[-1]; A = (a[0], a[1] - a[2]); px = {}; q = EASE['out'](min(1, k / hold)); fall = max(0, k - hold)
        for i, (foe, up, dx, sd) in enumerate(ends):
            sx = foe.w * .6 * f; E = (st[i][0] + sx * .4 + dx + f * (6 + 5 * i % 9) * q * size, st[i][1] - up - (8 + 5 * (i % 3)) * math.sin(q * 2.4) * size + (i - 2) * 4.4 + fall * 3); mid = (lerp(A[0], E[0], .5), min(A[1], E[1]) - (4 + 12 * math.sin(q * 2.6)) * size + (i - 1.5) * (4.2 + 1.2 * L) + fall * 2.5)
            w = (2.0, 2.7, 3.5)[L - 1] * size ** .5 * (1 - fall * .2); px.update(ribbon(bez(A, mid, E, 34), lambda u, w=w: w * (1.05 - .75 * u) * (.55 if u < .04 else 1) * (1 + .3 * math.sin(u * 9 + sd)), L, sd, .7, .34, gone=.12 + max(0, (k - hold + 1) * .17), tones=(MAT[L]['d'], MAT[L]['m'], MAT[L]['m'])))
        px.update({(a, b): MAT[L]['h'] for a, b in px if (a, b - 1) not in px and soft(a, b, 7) > .42})
        lay(sc, ink(px), h.y, .9)
        if k == hold and not done:
            done.append(1); x0, x1 = min(A[0], E[0]), max(A[0], E[0]); m = (4, 6, 9)[L - 1]
            for i in range(m): u = (i + .5) / m; Clot(c, lerp(x0 + 6, x1, u), h.y + R.uniform(-2, 5), 16 + 8 * math.sin(u * 3), f * R.uniform(-.5, .3), 0, R.uniform(-.2, 1.2), (1.8, 2.2, 2.7)[L - 1] * R.uniform(.75, 1.1), L, 60)
    c.each.append(d)
def rip(c, h, size=1.0, clip='back', pull=1.5, up=1.8, stop=2):
    L = h.L; foes = list(dict.fromkeys([s.foe for s in h.strands] + [s.also for s in h.strands if s.also])); f = h.f
    yield from h.play(Beat(clip, 0, 4, ang=16, how='both', go=1)); [setattr(s, 'rest', 1) for s in h.strands]; h.tremble = 1; yield from h.play(Beat(clip, 0, 2, ang=22, go=1)); h.tremble = 0
    if not foes: yield from h.play(Beat(clip, 1, 2, ang=-70, how='snap', smear=True), Beat(clip, 2, 8, ang=-112)); return
    n = len(h.strands); h.strands.clear(); rag(c, h, foes, L, size)
    for q in foes: q.hit(-pull * f, 0, up, 24, scrap=False, cut=(-30, 24, -58)[L - 1], size=.8 + .3 * L); spurt(c, q.x, q.y, q.high * .8, L, -90 + 25 * f, 1.0 + .12 * n, z=4)
    c.jolt = max(c.jolt, L + 1); c.stop = max(c.stop, stop if L > 1 else 1); h.weapon.dirt = 1; h.weapon.spool = 0
    yield from h.play(Beat(clip, 1, 2, ang=-46, how='snap', go=-4), Beat(clip, 2, 6, ang=-74, how='out', go=-2), Beat('swing', 3, 6, ang=20, how='both')); h.weapon.dirt = .55
def slick(c, foe, L, r=13): mark(c, foe.x, foe.y + 1, r, L, 0, 90, 1.25)
def a_light(level):
    c = Field2(ground=('lawn', 'grass', 'wheat')[level - 1]); h = Him2(c, 52, 60, level); strings(c, h); a = Mob(c, 96, 60, ('wolf', 'imp', 'skeleton')[level - 1]); b = Mob(c, 158, 66, ('imp', 'collie', 'crab')[level - 1]) if level == 3 else Mob(c, 4, 62, ('imp', 'crab', '')[level - 1], 'right'); away = (28, 38, 44)[level - 1]
    def put(up): return lambda foe: Strand(h, foe, up, 1.0, 22 + away * .8 + (12 - up) * 1.1)
    def go():
        keys.say('EVERY STAB LEAVES A STRING'); yield from h.stand(10); keys.tap('light'); h.ang = -10; yield from h.stab(a, 'shiv', 4, wind=(5, 24), up=8, on=put(8)); keys.tap('light')
        yield from h.stab(a, 'shiv_low', 20, wind=(5, 62), up=4, on=put(4), vx=.2); keys.tap('light'); yield from h.stab(a, 'shiv_rise', -26, wind=(6, 58), up=a.high + 3, on=put(a.high + 3), hold=4, vx=.2)
        level == 2 and slick(c, a, 2); keys.say(('HE STEPS OFF, THEY STRETCH', 'THEY DRIP, IT LIES SLICK UNDER THE FOE', 'WHO TOUCHES A STRING HANGS ON IT TOO')[level - 1]); keys.stick(-1)
        if level == 3: b.way = lambda: (a.x - 14, 64) if not h.strands or not h.strands[0].also else None; b.speed = 2.6
        def pull(k):
            a.lean = -.12 * h.f * min(1, k / 12)
            if level == 1 and k == 19: part(c, h, h.strands[0])
            if level == 3 and h.strands and not h.strands[0].also and b.x < a.x + 2: b.way = None; b.stunned = 80; b.shake = 1; [setattr(s, 'also', b) for s in h.strands]; Strand(h, b, 7, 1.3, 60); spurt(c, b.x, b.y, 8, 3, 180, .7)
        yield from h.step(-away, (20, 24, 30)[level - 1], -48, 'both', pull); keys.stick(); yield from h.drag_(6, ang=-44); a.lean = 0; b.shake = 0; keys.tap('light'); keys.say('ONE RIP TAKES THEM ALL OUT'); yield from rip(c, h, 1.0 + .1 * level, pull=(1.4, 3.2, 2.2)[level - 1]); yield from h.away(1)
        t = b if level < 3 else a; t.shake = 0; yield from h.stand(5)
        if level < 3: comes(b, h, 24, 1.2); yield from h.stand(6, 'left'); yield from until(lambda: abs(b.x - h.x) < 40, 30, h)
        else: yield from h.stand(3); comes(a, h, 26, 1.4); comes(b, h, 34, 1.1); yield from until(lambda: abs(a.x - h.x) < 40, 20, h)
        keys.press('light', 2); keys.say('HELD: MANY THIN ONES SPIN INTO ONE ROPE'); h.weapon.dirt = .5
        for i in range(5):
            yield from h.stab(t, ('shiv', 'shiv_low')[i % 2], (2, 16, -8)[i % 3], wind=(2, 26), out=1, hold=2, back=1, up=(8, 5, 10)[i % 3], power=.6, vx=.1, on=lambda foe, i=i: Strand(h, foe, (8, 5, 10)[i % 3], .8, 44)); i in (1, 4) and keys.stage((i + 2) // 3 + (i == 1) * 0)
        h.strands[:] = h.strands[:1]; s = h.strands[0]; s.wide = 1.7 + .4 * level; s.up = 8; s.rest = 40; yield from h.step(-14, 8, 2, 'out', lambda k: setattr(t, 'lean', -.02 * k * h.f)); t.lean = 0; keys.let('light'); yield from rip(c, h, .9 + .12 * level, 'back', pull=2.2 + .3 * level, up=2.6)
        t.way = None; b.way = a.way = None; yield from h.away(1); yield from h.stand(18)
    return c.film(go(), n=(196, 204, 210)[level - 1])
def until(fn, most, h):
    for _ in range(most):
        if fn(): return
        h.act = 'idle'; yield
def arms(level):                                        # carried: does he like it in the hand between blows
    c = Field2(ground=('lawn', 'heath', 'sand')[level - 1]); h = Him2(c, 34, 62, level); h.weapon.dirt = (.55, .8, 1)[level - 1]; at = (6, -8)
    def loose(k, v):
        if level == 1 and k % 9 == 0: x, y, up = h.tip(9); Clot(c, x, y, up, -.2 * v, 0, .3, 1.3, 1, 26)
        if level == 2 and k % 11 == 0: x, y, up = h.tip(12); Clot(c, x, y, up, -.3 * v, 0, .5, 1.5, 2, 26, leaf=k % 2 == 0)
        if level == 3 and k % 8 == 0: x, y, up = h.tip(14); Clot(c, x, y, up, -.2 * v, 0, .2, 1.8, 3, 34)
    def go():
        keys.say(('LEVEL 1: STEEL IN DRY MUD', 'LEVEL 2: RUST THAT NEVER DRIES', 'LEVEL 3: A ROTTEN STUB, AND ITS FLIES')[level - 1]); h.ang = 48
        def still(n, a):
            for k in range(n): h.act, h.held, h.own = 'idle', True, at; h.ang = lerp(h.ang, a + 3 * math.sin(h.t * .15), .25); yield
        yield from still(14, 48); keys.stick(1); yield from h.step(44, 26, 30, fn=lambda k: loose(k, 0), at=at); yield from h.step(56, 18, 14, run=True, fn=lambda k: loose(k, 1), at=at); keys.stick(); 
        level == 3 and blister(c, h.x + 14, h.y + 3, 3, 4, 8); yield from still(30, 52)
    return c.film(go(), n=90)
def screech(c, foe, L, up):                            # the blade down the plate: a chalkboard's scratch, jagged, white, gone in six frames
    t0 = c.t; f = 1 if foe.x > c.me.x else -1; foe.shake = 1
    def d(sc, t):
        k = t - t0
        if k > 9: foe.shake = 0; c.each.remove(d) if d in c.each else None; return
        if k > 6: return
        px = {}
        for j in range(L + 1):
            for i in range(round((foe.high * 1.5) * min(1, (k + 1) / 3))): px[round(foe.x - f * (foe.w * .5 - j * 4) + (i // 3 % 2) * 2 + i * .25 * f), round(foe.y - up - 4 + i + j)] = 'W' if k < 4 else 's'
        lay(sc, ink(px), foe.y, 4)
    c.each.append(d); c.burst('spark', foe.x - 4 * f, foe.y, up, 5 + 3 * L, 2.6, 180 if f > 0 else 0, 80, lift=1.6, life=12)
def load(h, say, foe=None, stages=3, per=8):                     # the charge: crouched, the blade behind his hip, filth creeps up it, he trembles more at every stage
    keys.press('heavy', stages); keys.say(say); h.weapon.dirt = .3
    if foe: foe.speed = max(.8, (abs(foe.x - h.x) - 38) / (stages * per + 2)); foe.way = lambda: (h.x + 39 * h.f, h.y); foe.stunned = 0
    for i in range(stages):
        h.tremble = 0; yield from h.play(Beat('plunge', 0, per - 3, ang=112 + 14 * i, how='both', hand=(-i, i // 2))); h.tremble = 1; h.weapon.dirt = .5 + .5 * (i + 1) / stages; keys.stage(i + 1); x, y, up = h.tip(); spurt(h.c, x, y, max(2, up), h.L, 180 if h.f > 0 else 0, .35 + .15 * i, 3); yield from h.play(Beat('plunge', 0, 3 if i < stages - 1 else 9, ang=116 + 14 * i, hand=(-i, i // 2)))
    h.tremble = 0; keys.let('heavy')
def plunge(h, foe, power=1.0):                         # both hands, off the ground and down into the shoulder
    L = h.L; g = max(4, min(26, abs(foe.x - h.x) - 9 - h.weapon.reach * .5)); a = h.tip(); yield from h.play(Beat('chop', 0, 3, ang=-118, how='out', go=g * .5, lift=9)); a = h.tip(); yield from h.play(Beat('plunge', 1, 2, ang=34, how='into', go=g * .5, lift=2)); b = h.tip(); jab(h.c, b[0] - 7 * h.f, h.y, b[2] + 24, b[0], b[2], L, 1.8 + .7 * L)
    h.lift = 0; h.weapon.sunk = True; foe.hit(.4 * h.f, 0, 0, 40, scrap=False); foe.sq = .82; screech(h.c, foe, L, foe.high + 4); spurt(h.c, foe.x - foe.w * .3 * h.f, foe.y, foe.high + 2, L, -90, 1.5 * power, 5 + L, z=4); h.c.jolt = 3 + L; h.c.stop = max(h.c.stop, (2, 2, 3)[L - 1]); L == 3 and setattr(h.c, 'flash', 2); mark(h.c, foe.x, foe.y + 2, 8 + 3 * L, L, 0, 50)
    yield from h.play(Beat('plunge', 2, 5, ang=42)); foe.sq = 1; yield from h.play(Beat('plunge', 2, 5, ang=40))
def curtain(c, x0, x1, y, L, high, stay, way=-1):      # the thick rope torn free: it stands as an arch over the ground, threads run down from it, then it lets go
    t0 = c.t; n = max(3, round((x1 - x0) / (9, 8, 7)[L - 1])); T = [(k + R.uniform(-.3, .3) / n, R.uniform(.45, 1.1), R.randrange(99)) for k in ((i + .5) / n for i in range(n))]; fell = []; M = MAT[L]; hang = c.t % 9
    top = lambda u, k: y - high * (1 - abs(2 * u - 1) ** 2.4) * (1 + .03 * math.sin(k * .7 + u * 9)) 
    def d(sc, t):
        k = t - t0
        if k > stay + 9: return
        g = min(1, (k + 1) / 5); down = max(0, k - stay); s = 1 - (down / 9) ** 2; px = {}
        P = [(lerp(x0, x1, u), y - (y - top(u, k)) * s) for u in (i / 60 for i in range(61)) if (u > 1 - g if way < 0 else u < g)]
        if len(P) < 3: return
        for u, l, sd in T:                              # threads, some down to the ground, a skin of filth between the near ones
            if (u < 1 - g) if way < 0 else (u > g): continue
            x, a = lerp(x0, x1, u), y - (y - top(u, k)) * s; len_ = min(y + 1 - a, (y - a) * l * min(1, max(0, k - 2) / 7)); q = [(x + math.sin(j * .35 + k * .22 + sd) * j * .05 * 2, a + len_ * j / 10) for j in range(11)]
            if len_ > 2: px.update(ribbon(q, lambda v: (.55 + (1 - v) ** 3 * (1.4 + .5 * L) + (.9 + .25 * L) * (v > .82)) * (1 - down * .06), L, sd, .15))
        px.update(ribbon(P, lambda u: (1.5 + .9 * L) * (1 + .3 * math.sin(u * 30 + 2)) * (1 - .06 * down), L, 5, .35, gone=max(0, down - 3) * .13)); lay(sc, ink(px), y, -.4)
        if k == 5: [mark(c, lerp(x0, x1, u), y, R.uniform(3, 4 + L), L, 0, stay + 34) for u, l, _ in T if l > .75]
        if k == stay + 4 and not fell: fell.append(1); [Clot(c, lerp(x0, x1, u), y + R.uniform(-1, 4), (y - top(u, k)) * s * .8 + 1, R.uniform(-.4, .4), 0, R.uniform(0, .6), (1.7, 2.1, 2.6)[L - 1] * R.uniform(.7, 1.1), L, 40) for u, *_ in T[::2]]
    c.each.append(d)
def hoist(h, foes, wide, high, stay):                   # the rip of the thick rope
    c, L, f = h.c, h.L, h.f; t = foes[0]; yield from h.play(Beat('back', 0, 5, ang=24, how='both', go=2)); h.tremble = 1; yield from h.play(Beat('back', 0, 3, ang=30)); h.tremble = 0
    x1 = t.x + 12 * f; x0 = x1 - wide * f; h.strands.clear(); curtain(c, min(x0, x1), max(x0, x1), h.y - 2, L, high, stay, -1 if f > 0 else 1); [q.hit((-.9 - .5 * i) * f, 0, 3.4 - .8 * i, 40, scrap=False, spin=14 * f) for i, q in enumerate(foes)]; spurt(c, t.x, t.y, 8, L, -90, 1.7, 7, z=4); c.stop = 3; c.jolt = 3 + L
    yield from h.play(Beat('back', 1, 2, ang=-50, how='snap', go=-6), Beat('back', 2, 12, ang=-78, go=-2), Beat('swing', 3, 8, ang=26, how='both')); h.weapon.dirt = .5
def a_heavy(level):
    c = Field2(ground=('grass', 'beach', 'lawn')[level - 1]); h = Him2(c, 48, 60, level); strings(c, h); a = Mob(c, 88, 60, ('crab', 'wolf', 'imp')[level - 1]); b = Mob(c, 166, 62, ('imp', 'crab', 'wolf')[level - 1]); e = Mob(c, 186, 58, 'collie') if level == 3 else None; off = (22, 34, 46)[level - 1]
    def go():
        keys.say('TWO STABS, TWO STRINGS'); yield from h.stand(8); keys.tap('light'); yield from h.stab(a, 'shiv', 4, up=9, on=lambda q: Strand(h, q, 9, 1, 34)); keys.tap('light'); yield from h.stab(a, 'shiv_low', 20, wind=(4, 60), up=4, on=lambda q: Strand(h, q, 4, 1, 30), vx=1.6); yield from h.step(-8, 5, -8)
        keys.tap('heavy'); keys.say('HEAVY: HE WINDS THEM UP, THE FOE COMES ALONG'); a.stunned = 60; x = a.x
        for k in range(18): h.act, h.i, h.held, h.own = 'twist', 1 if k < 9 else 2, True, None; h.weapon.roll += .8; h.weapon.spool = min(1, k / 13); h.ang = 4 + 8 * math.sin(k * .8); a.x = lerp(x, h.x + 25 + h.weapon.reach * .4, EASE['both']((k + 1) / 18)); a.lean = -.16; [setattr(s, 'rest', max(6, 34 - k * 2)) for s in h.strands]; k % 6 == 0 and spurt(c, *h.tip(9), level, -90, .5, 3); yield
        a.lean = 0; keys.tap('heavy'); keys.say('HEAVY AGAIN: RIPPED OUT'); h.weapon.roll = 0; yield from rip(c, h, 1.15 + .12 * level, pull=-2.4, up=3); yield from h.away(1); b.speed = 1.5; b.way = lambda: (h.x + 44, 61); e and (setattr(e, 'speed', 1.5), setattr(e, 'way', lambda: (h.x + 66, 58))); yield from h.stand(7)
        a.wreck(1.5, way=1); yield from load(h, 'HELD: THE FILTH CREEPS UP THE BLADE', b); b.way = None; yield from plunge(h, b); keys.say('NOW IT IS ONE THICK ROPE'); h.weapon.sunk = False; s = Strand(h, b, b.high, 1.5 + .5 * level, off + 18); b.stunned = 90; keys.stick(-1); yield from h.step(-off, 9 + 4 * level, -30, 'both', lambda k: setattr(b, 'lean', -.012 * k)); keys.stick(); b.lean = 0
        if e: e.way = None; e.x = b.x + 18
        keys.tap('heavy'); keys.say(('IT TEARS FREE', 'IT TEARS FREE AND STANDS', 'IT STANDS LIKE A CURTAIN, THEN LETS GO')[level - 1]); yield from hoist(h, [b] + ([e] if e else []), (46, 74, 116)[level - 1], (20, 30, 42)[level - 1], (10, 18, 28)[level - 1]); yield from h.away(1); yield from h.stand(18)
    return c.film(go(), n=(202, 208, 210)[level - 1])
def a_big(level):
    c = Field2(ground='heath'); h = Him2(c, 48, 66, level); strings(c, h); o = Mob(c, 108, 66, 'ogre'); L = level
    def go():
        keys.say('THE BIG ONE'); yield from h.stand(8); keys.stick(1); yield from h.go(20); keys.stick()
        for i, (k, an, w, up) in enumerate((('shiv', -6, 20, 14), ('shiv_low', 14, 60, 6), ('shiv_rise', -34, 50, 20))): keys.tap('light'); yield from h.stab(o, k, an, wind=(4, w), up=up, on=lambda q, up=up, i=i: Strand(h, q, up, 1.2, 52 - 5 * i), vx=0)
        keys.stick(-1); keys.say('IT LIFTS ITS ARM'); o.stunned = 0; o.show = 'wind'; yield from h.step(-40, 20, -46, 'both'); keys.stick(); yield from h.drag_(4, ang=-46)
        keys.say('THE STRINGS YANK ITS BLOW SHORT'); o.show = 'hit'; x = o.x
        for k in range(12): o.x = x - 9 * math.sin(min(1, k / 3) * 1.57) + (5 * min(1, max(0, k - 3) / 5)); o.lean = -.1 * min(1, k / 3) + (.2 * min(1, max(0, k - 3) / 4)); o.shake = 3 < k < 9; h.act, h.i, h.held = 'swing', 3, True; h.x += .5 if k in (3, 4, 5, 6) else 0; yield
        k = 0; c.thud(o.x - 26, 68, .5); o.show = None; o.shake = 0; o.stunned = 30; keys.tap('light'); yield from rip(c, h, 1.35, pull=3.4); o.lean = 0; o.way = None; yield from h.away(1); keys.say('AND THEN HE TAKES THEM BACK'); yield from h.stand(26)
    return c.film(go(), n=150)
def a_fight(level):
    c = Field2(ground='beach'); h = Him2(c, 26, 62, level); strings(c, h); a = Mob(c, 92, 62, 'crab'); b = Mob(c, 112, 70, 'imp'); o = Mob(c, 196, 58, 'banger'); L = level
    def S(up, r=54, w=1.0): return lambda q: Strand(h, q, up, w, r)
    def go():
        keys.say(''); yield from h.stand(4); keys.stick(1); yield from h.go(10); yield from h.go(28, run=True); keys.stick(); keys.tap('light'); yield from h.stab(a, 'shiv', 4, wind=(3, 24), up=8, on=S(8)); keys.tap('light'); yield from h.stab(a, 'shiv_low', 16, wind=(3, 60), up=4, on=S(4), vx=.2)
        keys.stick(-1); b.speed = 2.4; b.way = lambda: (a.x - 12, 64) if not h.strands[0].also else None
        def catch(k):
            if h.strands and not h.strands[0].also and b.x < a.x + 3: b.way = None; b.stunned = 60; b.shake = 1; [setattr(s, 'also', b) for s in h.strands]; Strand(h, b, 9, 1.3, 50); spurt(c, b.x, b.y, 8, 3, 180, .7)
        yield from h.step(-36, 19, -46, 'both', catch); b.shake = 0; keys.stick(); keys.tap('light'); yield from rip(c, h, 1.25, pull=2.2, up=2.6); a.wreck(1.4, way=1); yield from h.away(1); o.speed = 1.1; o.way = lambda: (h.x + 46, h.y)
        b.wreck(1.4, way=-.4); yield from h.stand(5); keys.stick(1); yield from h.roll(44, 13); keys.stick(); h.weapon.dirt = .5; keys.tap('light'); yield from h.stab(None, 'shiv', 0, wind=(3, 24)); yield from h.stand(2); h.flash = 2; h.act = 'hurt'; keys.say('HIT'); c.jolt = 3
        for k in range(8): h.act = 'hurt'; h.x -= 3.4 * (1 - k / 8); yield
        keys.say(''); o.way = lambda: (h.x + 40, h.y); yield from load(h, '', o, per=5); o.way = None; yield from plunge(h, o, 1.2); h.weapon.sunk = False; Strand(h, o, 14, 3.1, 62); keys.stick(-1); o.stunned = 80; yield from h.step(-40, 16, -30, 'both'); keys.stick(); keys.tap('heavy'); b.way = None; yield from hoist(h, [o], 120, 44, 24); yield from h.away(1); yield from h.stand(15)
    return c.film(go(), n=230)
# b: wiped on you. two stabs foul the knife, the third blow wipes it off across the foe; the streak stays on it and is the place to stab
def smeared(foe, L, side):                              # the streak on the body, cut to the body's own px in every frame; reveal 0..1 as the blade goes over it
    if hasattr(foe, 'streak'): foe.streak.update(t=0, reveal=0, side=side, life=150); return
    foe.streak = dict(t=0, reveal=0, side=side, life=150); was = foe.cell; M = MAT[L]
    def cell():
        q = was(); s = foe.streak; s['t'] += 1
        if s['life'] < s['t']: return q
        ys = [y for _, y in q.px]; xs = [x for x, _ in q.px]; x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys); px = dict(q.px); bw = min(6.5, (y1 - y0) * (.13, .16, .19)[L - 1] + 1.2)
        for (x, y), v in q.px.items():
            u = (x - x0) / max(1, x1 - x0); u = 1 - u if s['side'] < 0 else u
            if u > s['reveal']: continue
            cy = lerp(y1 - 5, y0 + 5, u); e = y - cy; run = (L > 1) * noise2(x // 2, 1, 4) ** 2 * min(1, s['t'] / 26) * 11
            if -bw + soft(x, 5, 1) * 2 < e < bw + run - soft(x, 8, 2) * 2 and (v != 'k' or 0 < u < 1 and abs(e) < bw * .5): px[x, y] = M['h'] if e < -bw + 2.6 or (v in 'Ws' and noise2(x, y // 2, 3) > .7) else M['m'] if e < bw * .5 else M['d']
        return Cell(px, q.glow)
    foe.cell = cell
def stroke(c, x0, x1, y, L, w, life=52, n=6, bub=()):    # a tar stroke of the brush in the ground, dry at its end; bub: radii of the blisters that rise in it
    t0 = c.t; seed = R.randrange(99); f = 1 if x1 > x0 else -1; M = MAT[L]
    def d(sc, t):
        k = t - t0
        if k > life: return
        g = EASE['out'](min(1, (k + 1) / n)); P = [(lerp(x0, x1, u / 50), y + 2.5 * math.sin(u / 50 * 3 + seed)) for u in range(max(3, round(50 * g) + 1))]; old = max(0, (k - life + 18) / 18); px = ribbon(P, lambda u: w * (.75 + .4 * math.sin(min(1, u * g * 1.5) * 3.1)) * (1 - .55 * u * g), L, seed, .8, .45 + .3 * old, .24 + .76 * old, (M['g'], M['m'] if L > 1 else 'u', M['m']))
        sc.flat(Cell({**{(a, round(b + 1)): 'g' for a, b in px}, **px}), 0, 0)
    c.each.append(d)
    for i, r in enumerate(bub): blister(c, lerp(x0, x1, .12 + .8 * i / max(1, len(bub) - 1)), y + (i % 3 - 1) * 2.2, L, r, n + 3 + i * 3, 12 + int(r))
def fan(c, x, y, f, L, reach, n):                       # what flies off the blade's end: a wet fan in the grass, long torn fingers
    for i in range(n): a = (i / (n - 1) - .5) * 1.1; r = reach * R.uniform(.55, 1); stroke(c, x + f * 5, x + f * r, y + math.sin(a) * r * .32, L, (1.1, 1.4, 1.8)[L - 1] * R.uniform(.8, 1.3), 46, 4)
    fling(c, x, y, 9, n + 2 * L, L, 0 if f > 0 else 180, 70, reach * .075, 1.6, (1.6, 2.1, 2.6)[L - 1], 36)
def wipe(h, foe, size=1.0, tar=0, bub=(), vx=1.8):      # flat of the blade, hip to shoulder: slow while it is on him, quick off his edge
    c, L, f = h.c, h.L, h.f; go = max(-6, min(14, abs(foe.x - h.x) - 14 - h.weapon.reach * .5)); yield from h.play(Beat('drag', 0, 5, ang=74, how='both', go=go * .5)); tip = h.tip(); W = (2.8, 3.8, 5)[L - 1] * size ** .5; long = (12, 24, 38)[L - 1] * size; H = foe.high * (1.5 if not foe.big else 1.25); t0 = c.t; seed = R.randrange(99); smeared(foe, L, f); fx, fy = foe.x, foe.y
    def d(sc, t):
        k = t - t0
        if k > 11: return
        g = (.16, .26, .4, .56, .8, 1, 1, 1, 1, 1, 1, 1)[k]; foe.streak['reveal'] = min(1.05, g * 1.35); a, b, e = (fx - f * (foe.w + 5), fy - 2), (fx + f * foe.w * .4, fy - H * .5), (fx + f * (foe.w * .6 + long), fy - H * .9 - 4 * L); P = bez(a, b, e, 44)[:max(3, round(44 * g) + 1)]; s0 = max(0, (k - 5) / 7); P = P[int(len(P) * s0 * .8):]
        if len(P) > 2: lay(sc, ink(ribbon(P, lambda u: W * (.35 + 1.1 * u ** .8) * (1 - s0 * .55), L, seed, .55, .42, max(0, (k - 7) * .14))), fy, .8)
    c.each.append(d); keep = foe.stunned = 20
    yield from h.play(Beat('drag', 1, 3, ang=44, how='line', go=go * .5 + 1)); foe.lean = .14 * f; yield from h.play(Beat('drag', 2, 2, ang=-24, how='snap', go=6)); foe.lean = 0; h.weapon.dirt = 0; h.weapon.shine = 60
    foe.hit(vx * f, 0, 1.6, 26, scrap=False); foe.dir = 'right' if f > 0 else 'left'; fan(c, fx + f * foe.w * .7, fy, f, L, (30, 44, 56)[L - 1] * size, (4, 5, 6)[L - 1]); c.jolt = max(c.jolt, L); c.stop = 1 + (L > 1)
    if tar: stroke(c, fx - f * 8, fx + f * tar, fy + 2, L, (3, 4, 5.5)[L - 1] * size ** .6, 62, 6, bub)
    yield from h.play(Beat('drag', 2, 5, ang=-46), Beat('swing', 3, 5, ang=12, how='both'))
def deep(foe): return hasattr(foe, 'streak') and foe.streak['t'] < foe.streak['life'] and foe.streak['reveal'] > .9
def dig(h, foe):                                        # a stab: into clean plate a small splash, into the streak clots and a shudder
    L = h.L
    def on(q):
        if deep(q): spurt(h.c, q.x, q.y, q.high, L, -90, 1.7, 5 + L, z=4); fling(h.c, q.x, q.y, q.high, 3 + 2 * L, L, 0 if h.f > 0 else 180, 200, 2, 2.6, 1.7 + .4 * L); q.stunned = 34; h.c.stop = 2; h.c.jolt = L + 1
    return on
def two(h, foe, fast=False): w = 3 if fast else 5; yield from h.stab(foe, 'shiv_low', -2, wind=(w, 40), hold=2 if fast else 3, back=2 if fast else 3, up=5, on=dig(h, foe), vx=.3); yield from h.stab(foe, 'hook', 38, wind=(w + 1, -112), hold=2 if fast else 3, back=2 if fast else 3, up=foe.high + 2, on=dig(h, foe), vx=.2)
def b_light(level):
    c = Field2(ground=('grass', 'lawn', 'sand')[level - 1]); h = Him2(c, 50, 60, level); h.weapon.dirt = 0; a = Mob(c, 88, 60, ('skeleton', 'grazer', 'crab')[level - 1]); b = Mob(c, 172, 63, 'wolf') if level == 3 else Mob(c, 2, 62, ('wolf', 'skeleton')[level - 1], 'right')
    def go():
        keys.say('TWO STABS FOUL THE KNIFE'); yield from h.stand(9); keys.tap('light'); yield from h.stab(a, 'shiv_low', -2, wind=(5, 40), up=5, vx=.3); keys.tap('light'); yield from h.stab(a, 'hook', 38, wind=(6, -112), up=a.high + 2, vx=.2); keys.tap('light'); keys.say(('THE THIRD WIPES IT OFF ON HIM', 'THE THIRD WIPES IT OFF, IT RUNS DOWN HIM', 'THE THIRD WIPES IT OFF, HIM AND THE GROUND')[level - 1])
        if level == 3: b.speed = 2.2; b.way = lambda: (a.x + 34, 62)
        yield from wipe(h, a, tar=95 if level == 3 else 0, bub=(3, 5, 4, 6, 3) if level == 3 else ()); yield from h.away(1)
        if level == 3: b.way = lambda: (b.x - 9, 62); b.speed = .25; b.shake = 1
        yield from h.stand(12); b.shake = 0; b.way = None; keys.say('INTO THE DIRT HE STABS DEEP'); keys.tap('light'); a.vx = 0; h.x += 0; d = a.x - h.x - 34
        if d > 2: keys.stick(1); yield from h.step(d, max(4, round(d / 3)), 10, run=True); keys.stick()
        yield from h.stab(a, 'shiv', 0, wind=(5, 24), hold=5, up=a.high, on=dig(h, a), power=1.3, vx=1.8); yield from h.away(1); t = b if level < 3 else a
        if level < 3: comes(b, h, 26, 1.7); yield from h.stand(8, 'left'); yield from until(lambda: abs(b.x - h.x) < 42, 30, h)
        else: yield from h.stand(10)
        h.weapon.dirt = .2; keys.press('light', 1); keys.say('HELD: STAB, STAB, WIPE, NO PAUSE'); yield from two(h, t, True); keys.stage(1); yield from wipe(h, t, 1.1, tar=70 if level == 3 else 0, bub=(4, 5, 3) if level == 3 else ()); keys.let('light'); t.way = None; yield from h.away(1); yield from h.stand(18)
    return c.film(go(), n=(182, 190, 196)[level - 1])
def b_heavy(level):
    c = Field2(ground=('heath', 'beach', 'grass')[level - 1]); h = Him2(c, 34, 62, level); h.weapon.dirt = 0; a = Mob(c, 70, 62, ('grazer', 'skeleton', 'wolf')[level - 1]); b = Mob(c, 178, 62, ('wolf', 'crab', 'skeleton')[level - 1])
    def go():
        keys.say('FIRST THE DIRT ON HIM'); yield from h.stand(7); keys.tap('light'); yield from h.stab(a, 'hook', 38, wind=(4, -112), hold=2, up=a.high, vx=.2); keys.tap('light'); yield from wipe(h, a, .9, vx=1.0); keys.tap('heavy'); keys.say('HEAVY: IN, A TWIST, OUT THROUGH THE STREAK'); a.stunned = 60
        yield from h.stab(a, 'stab', 6, wind=(7, 30), hold=2, back=1, up=a.high, on=dig(h, a), vx=0); h.weapon.sunk = True; h.x = max(h.x, a.x - 24)
        for k in range(8): h.act, h.i, h.held = 'twist', 1 + k // 4, True; h.ang = 6 + 26 * math.sin(k * 1.2); a.sq = 1 - .1 * (k % 4 < 2); a.lean = .1 * math.sin(k * 1.2); yield
        a.sq, a.lean = 1, 0; h.weapon.sunk = False; f = h.f; Q = [(a.x - 9, a.y - 3), (a.x + 5, a.y - 12), (a.x + 16 + 12 * level, a.y - 26 - 7 * level)]; t0 = c.t
        def gout(sc, t):                                # out through the streak: the blade's way up, a tongue of all that was in there
            k = t - t0
            if k > 7: return
            g = (.5, .85, 1, 1, 1, 1, 1, 1)[k]; P = bez(*Q)[:round(41 * g)]; P = [(x, y + (max(0, k - 3) * i / 41) ** 1.4 * 1.5) for i, (x, y) in enumerate(P)]; lay(sc, ink(ribbon(P[int(len(P) * max(0, k - 3) * .16):], lambda u: (2 + level) * (.5 + 1.3 * u * (1.35 - u) * 1.5), level, 8, .6, 0, max(0, (k - 4) * .16))), a.y, .9)
        c.each.append(gout); a.hit(1.6, 0, 4, 40, scrap=False, spin=16, cut=-50, size=1 + .4 * level); spurt(c, a.x, a.y, 9, level, -70, 2, 6 + level, z=4); fling(c, a.x + 8, a.y, 20, 5 + 3 * level, level, 0, 80, 2.4, 2.4, 1.6 + .4 * level); c.stop = 2; c.jolt = 3 + level
        yield from h.play(Beat('back_cut', 1, 2, ang=-60, how='snap', go=-3), Beat('back_cut', 2, 7, ang=-84), Beat('swing', 3, 4, ang=10)); yield from h.away(1); b.speed = 1.7; b.way = lambda: (h.x + 46, 62); a.wreck(1.5, way=1); yield from h.stand(6)
        yield from load(h, 'HELD: DIRTY TO THE ELBOW', b); b.way = None; yield from plunge(h, b); h.weapon.sunk = False; h.weapon.dirt = 1; keys.say('AND WIPED ON THE WAY OUT'); b.vx = 0
        yield from wipe(h, b, 1.25, tar=(46, 74, 108)[level - 1], bub=((3, 4), (4, 6, 5, 3), (5, 8, 11, 9, 12, 8, 5))[level - 1], vx=1.2); yield from h.away(1); yield from h.stand(26 + 10 * (level == 3))
    return c.film(go(), n=(186, 194, 206)[level - 1])
def b_big(level):
    c = Field2(ground='lawn'); h = Him2(c, 40, 66, level); h.weapon.dirt = 0; o = Mob(c, 104, 66, 'tripod')
    def go():
        keys.say('THE BIG ONE: THE LONGEST STREAK'); yield from h.stand(8); keys.stick(1); yield from h.go(24); keys.stick(); keys.tap('light'); yield from h.stab(o, 'shiv_low', -2, wind=(4, 40), up=7, vx=0); keys.tap('light'); yield from h.stab(o, 'hook', 30, wind=(5, -112), up=16, vx=0); keys.tap('light'); yield from wipe(h, o, 1.45, vx=.8); o.stunned = 0
        o.show = 'wind'; keys.say('IT WINDS UP'); yield from h.stand(9); keys.say('A STAB INTO THE DIRT AND IT BUCKLES'); keys.tap('light'); yield from h.stab(o, 'shiv', -6, wind=(4, 24), hold=5, up=14, on=dig(h, o), power=1.5, vx=0); o.show = None; o.sq = .86; o.shake = 1; o.stunned = 60; yield from h.drag_(6); o.shake = 0; o.sq = .94; keys.tap('light'); yield from h.stab(o, 'hook', 34, wind=(6, -112), hold=5, up=17, on=dig(h, o), power=1.5, vx=2); o.sq = 1; yield from h.away(1); yield from h.stand(26)
    return c.film(go(), n=152)
def b_fight(level):
    c = Field2(ground='sand'); h = Him2(c, 24, 62, level); h.weapon.dirt = .2; a = Mob(c, 90, 62, 'imp'); b = Mob(c, 128, 66, 'skeleton'); o = Mob(c, 206, 58, 'banger')
    def go():
        keys.say(''); yield from h.stand(6); keys.stick(1); yield from h.go(16); yield from h.go(20, run=True); keys.stick(); keys.press('light', 1); yield from two(h, a, True); keys.stage(1); b.way = lambda: (a.x + 26, 64); b.speed = .7; yield from wipe(h, a, 1.1, tar=84, bub=(4, 6, 5, 7)); keys.let('light'); b.way = None; b.stunned = 40; o.speed = 1.3; o.way = lambda: (h.x + 44, 62); 
        yield from h.away(1); a.wreck(1.4, way=-.6); keys.stick(1); yield from h.go(d := max(6, b.x - h.x - 34), run=True); keys.stick(); keys.tap('light'); yield from h.stab(b, 'shiv', 0, wind=(4, 24), up=12, on=dig(h, b), vx=.6); keys.tap('light'); yield from h.stab(b, 'hook', 38, wind=(4, -112), up=14, vx=.4); b.wreck(1.5, way=1); fan(c, b.x, b.y, 1, 3, 40, 4)
        yield from h.away(1); yield from h.stand(3); keys.stick(-1); yield from h.roll(-46, 13); keys.stick(); h.dir = 'right'; keys.say('MISSED: HE WIPES IT ON HIS OWN SLEEVE'); keys.tap('light'); yield from h.stab(None, 'shiv_low', 0, wind=(3, 30)); x = h.x
        for k in range(12): h.act, h.i, h.held, h.own = 'swing', 3, True, (6, -9); h.ang = lerp(120, 60, k / 11); k == 6 and (setattr(h.weapon, 'dirt', 0), setattr(h.weapon, 'shine', 40), Clot(c, h.x + 4, h.y, 8, .6, 0, .8, 1.8, 3)); yield
        h.own = None; keys.say(''); yield from load(h, '', o, per=6); o.way = None; yield from plunge(h, o, 1.2); h.weapon.sunk = False; h.weapon.dirt = 1; yield from wipe(h, o, 1.4, tar=104, bub=(5, 9, 12, 8, 11, 6), vx=1.4); yield from h.away(1); yield from h.stand(24)
    return c.film(go(), n=230)
# c: hangs on. the first stab stays in, every press turns it, he goes where the foe goes; the way out tears it out, as long as he dared to stay
def hold_(h, foe, up=0):                                # he is on it: shoulder against the body, the blade out of sight
    h.x = foe.x - h.f * (foe.w * .55 + 13); h.y = foe.y + .6; h.lift = max(0, foe.lift * .5 + up)
def latch(h, foe, clip='clinch', wind=6):
    c, L, f = h.c, h.L, h.f; yield from h.play(Beat(clip, 0, wind, ang=-28, how='both', go=max(-3, min(12, abs(foe.x - h.x) - foe.w * .55 - 27)))); g = abs(foe.x - h.x) - (foe.w * .55 + 13); a = h.tip(); yield from h.play(Beat(clip, 1, 2, ang=2, how='snap', go=min(26, g))); h.weapon.sunk = True; foe.stunned = 99; foe.grip = True; foe.flash = 2; foe.lift = 0; hold_(h, foe); b = h.tip(4); jab(c, a[0], h.y, a[2], b[0], b[2], L, 1.6 + .5 * L); spurt(c, foe.x - foe.w * .4 * f, foe.y, 9, L, -90 - 40 * f, .7); c.jolt = 2; h.turns = 0
    for k in range(3): hold_(h, foe); foe.lean = .1 * f * (1 - k / 3); yield
POSE_ = (('twist', 1, -58), ('shove_stab', 1, 34), ('plunge', 2, -36), ('clinch', 1, 58), ('twist', 2, -50))
def jets(c, foe, L, way, size=1.0):                     # level 2: out of the holes in the blade, thin and hard, both sides
    for m in (1, .55):
        s = 1 if c.me.turns % 2 else -1; t0 = c.t; x, y, up = foe.x - 4 * way, foe.y, 9; far = (24 + R.uniform(8, 16) * size) * m
        def d(sc, t, s=s, t0=t0, far=far):
            k = t - t0
            if k > 6: return
            g, s0 = min(1, (k + 1) / 3), max(0, (k - 2) / 5); P = bez((x, y - up), (x + s * far * .55, y - up - 5 - far * .22), (x + s * far, y + 2), 30); P = P[int(30 * s0):max(3, round(30 * g) + 1)]; len(P) > 2 and lay(sc, ink(ribbon(P, lambda u: 1.1 + 1.0 * u, L, 5, .3)), y, 2.5)
            if k == 3 and t == c.t: mark(c, x + s * far, y + 2, 4 + size, L, 0 if s > 0 else 180, 50)
        c.each.append(d); fling(c, x + s * far * .8, y, 7, 2, L, 0 if s > 0 else 180, 40, 1.2, 1.4, 1.7, 30)
def turn(h, foe, k, n=9, buck=6):                       # one press: the grip goes round, the body answers and drags him along
    c, L, f = h.c, h.L, h.f; clip, i, ang = POSE_[k % 5]; a0 = h.ang; x = foe.x; h.turns += 1; way = 1 if k % 2 else -.6
    for j in range(n):
        q = (j + 1) / n; h.act, h.i, h.held, h.own = clip, i, True, None; h.ang = lerp(a0, ang, EASE['both'](min(1, q * 1.7))); foe.lean = .17 * f * math.sin(q * math.pi) * way; foe.sq = 1 - .13 * math.sin(min(1, q * 2) * math.pi); foe.x = x + buck * f * way * EASE['out'](q); foe.lift = (0 if foe.big else 4.5) * math.sin(q * math.pi); hold_(h, foe)
        if j == n // 3: foe.flash = 2; spurt(c, foe.x - foe.w * .35 * f, foe.y, 9, L, -90 - (30 if k % 2 else -20) * f, .7 + .16 * h.turns, z=4); L == 2 and jets(c, foe, L, f, h.turns / 3); L == 3 and fling(c, foe.x, foe.y, 9, 3, 3, -90, 160, 1.6, 2, 2); c.stop = max(c.stop, 1); c.jolt = 1 + h.turns // 2
        yield
def matter(foe): return {'crab': 'cable', 'banger': 'cable', 'tripod': 'cable', 'skeleton': 'cloth', 'imp': 'cloth'}.get(foe.kind, 'root')
def haul(h, foe, long, wide=2.4, lag=0, rest=44):       # level 3: what the teeth bring out: drawn out of it, whipped over his head behind him, slapped down, left there
    c = h.c; f = h.f; kind = matter(foe); W = (foe.x, foe.y - foe.high * .8); y0 = foe.y; tones = dict(cable=('k', 'n', 'b'), cloth=('u', 's', 'W'), root=('w', 'w', 'u'))[kind]; t0 = c.t + lag; s = {}; seed = R.randrange(99)
    def d(sc, t):
        k = t - t0
        if k < 0 or k > rest + 32: return
        g = h.tip(h.weapon.reach * .85); T = (g[0], g[1] - g[2])
        if k <= 5: q = (k + 1) / 6; s['E'] = W; P = [(x, y + math.sin(u / 40 * 11 + k) * 2.2 * (1 - q * .6)) for u, (x, y) in enumerate(bez(T, ((T[0] + W[0]) / 2, min(T[1], W[1]) - 10 * q), W))]
        elif k <= 14:                                    # its loose end goes over in a wide bow, the middle ahead of it
            q = EASE['both']((k - 5) / 9); X = lerp(W[0], h.x - f * long * .62, q); E = (X, lerp(W[1], y0 + 2, q) - math.sin(q * math.pi) * long * .42); v = min(1, q * 1.35); C = (lerp(W[0], h.x - f * long * .5, v) * .8 + T[0] * .2, min(T[1], E[1]) - 12 * (1 - q) - 4); P = [(x, y + math.sin(u / 40 * 9 + k * .8) * 1.8 * u / 40) for u, (x, y) in enumerate(bez(T, C, E))]; s['P'] = P
        else:
            q = min(1, (k - 14) / 4) ** 2; A = s['P']; x0 = h_x = s.setdefault('hx', h.x) + f * 8; x1 = h_x - f * long; lie = [(lerp(x0, x1, u / 40) + 2 * math.sin(u * .5 + seed), y0 + 5 + 3.2 * math.sin(u / 40 * 8.5 + seed) - lag * 1.5) for u in range(41)]; P = [(lerp(m[0], n[0], q), lerp(m[1], n[1], q)) for m, n in zip(A, lie)]
            if k == 18: c.jolt = max(c.jolt, 4); [mark(c, lie[i][0], lie[i][1] + 1, 5, 3, 180 if f > 0 else 0, rest + 6) for i in (6, 20, 34)]; [Clot(c, lie[i][0], lie[i][1], 2, R.uniform(-.9, .9), 0, 1.9, 1.9, 3, 26) for i in range(2, 40, 6)]
        gone = max(0, (k - rest - 16) / 16); px = ribbon(P, lambda u: wide * (1 + .3 * (int(u * long / 4) % 2) if kind != 'cloth' else .75 + .5 * abs(math.sin(u * 9 + seed))) * (1 - gone * .4), 3, seed, .15 if kind == 'cable' else .55, .0, gone, tones)
        for (ax, ay), (bx, by) in ((P[0], P[2]), (P[-1], P[-3])):         # frayed ends
            w = math.atan2(ay - by, ax - bx); [px.update({(round(ax + math.cos(w + q) * r), round(ay + math.sin(w + q) * r)): 'o' if kind == 'cable' else tones[1]}) for q in (-.7, 0, .6) for r in (1, 2, 3, 4) if not gone]
        lay(sc, ink(px), y0, -.3 if k < 16 else -3)
    c.each.append(d)
def tear(h, foe, power=1.0, back=16, ropes=1, up=2.4):  # the way out: the backhand, and all he worked loose comes with it
    c, L, f = h.c, h.L, h.f; n = h.turns; keys.stick(-f); yield from h.play(Beat('rip_back', 0, 5, ang=26, how='both')); h.tremble = 1; yield from h.play(Beat('rip_back', 0, 2, ang=30)); h.tremble = 0; h.weapon.sunk = False; h.weapon.dirt = 1; h.lift = 0; foe.grip = None; foe.lean = 0; foe.sq = 1; foe.lift = 0; x, y, H = foe.x, foe.y, foe.high
    foe.hit(1.5 * f, 0, up, 40, scrap=False, cut=-40, size=.8 + .3 * L); t0 = c.t; seed = R.randrange(99); far = (10 + (6, 8, 9)[L - 1] * n) * power
    def d(sc, t):                                       # one thick tongue behind the blade, torn at its end, that falls and lies as a streak
        k = t - t0
        if k > 8: return
        a = h.tip(h.weapon.reach * .8); g = min(1, (k + 1) / 2); s0 = max(0, (k - 3) / 6); e = (x + f * far * .55 * g, y - H * 1.3 + k * k * .35); m = (lerp(a[0], x, .6), y - H - 13 * power + k * k * .3); P = bez((a[0], a[1] - a[2]), m, e, 40); P = P[int(38 * s0):]
        if len(P) > 3: lay(sc, ink(ribbon(P, lambda u: (1.6 + 1.0 * L) * power ** .5 * (.4 + 1.5 * u * (1.4 - u)) * (1 - s0 * .5), L, seed, .6, .12, max(0, (k - 4) * .16))), y, .8)
        if k == 4 and t == c.t: stroke(c, x - f * 6, x - f * 6 - f * min(far, abs(h.x - x) + 30), y + 3, L, (2.2, 3, 3.6)[L - 1], 56, 3)
    c.each.append(d); spurt(c, x, y, H, L, -90, 1.0 + .15 * n, 4 + n, z=4); fling(c, x, y, H, 3 + n * L, L, 90 - 90 * f, 160, 1.7, 2.6, (1.7, 2.1, 2.6)[L - 1], 44); c.stop = 1 + (L > 1); c.jolt = 2 + L
    if L == 3: [haul(h, foe, (54 + 6 * n) * power * (1 - .14 * i), 2.4 - .3 * i, i * 2) for i in range(ropes)]
    yield from h.play(Beat('rip_back', 1, 3, ang=-40, how='snap', go=-back * .6), Beat('rip_back', 2, 6, ang=-118 if L == 3 else -70, how='out', go=-back * .4), Beat('rip_back', 2, 3, ang=-120 if L == 3 else -66), Beat('swing', 3, 7, ang=24, how='both')); keys.stick()
def shielded(h, foe, b):                                # the small one hangs on the knife: what comes for him hits it
    b.show = 'wind' if hasattr(b, 'show') else None; x = b.x
    for k in range(5): hold_(h, foe); yield
    b.show = 'hit' if hasattr(b, 'show') else None
    for k in range(6): b.x = x + (foe.x + (14 if x > foe.x else -14) - x) * EASE['out'](min(1, (k + 1) / 3)); foe.lean = .2 * (1 if x < foe.x else -1) * (k > 1); k == 2 and (setattr(foe, 'flash', 3), spurt(h.c, foe.x, foe.y, 9, h.L, -90, .8), setattr(h.c, 'jolt', 2)); hold_(h, foe); yield
    b.show = None; b.vx = 2.2 if x > foe.x else -2.2; b.stunned = 20; foe.lean = 0
def c_light(level):
    c = Field2(ground=('poppies', 'grass', 'wheat')[level - 1]); h = Him2(c, 44, 62, level); a = Mob(c, 88, 62, ('wolf', 'crab', 'skeleton')[level - 1]); b = Mob(c, (178, 180, 0)[level - 1], 62, ('imp', 'wolf', 'crab')[level - 1], 'right' if level == 3 else 'left'); n = (3, 4, 4)[level - 1]
    def go():
        keys.say('ONE STAB, AND IT STAYS IN'); yield from h.stand(9); keys.tap('light'); yield from latch(h, a); keys.say(('EVERY PRESS TURNS IT, HE GOES WHERE IT GOES', 'EVERY TURN SPITS FROM THE HOLES', 'THE TEETH CATCH ON SOMETHING')[level - 1])
        for k in range(n): keys.tap('light'); yield from turn(h, a, k, 11 - k)
        keys.say(('AWAY: THE RIP, THE LONGER THE MORE', 'AWAY: THE RIP, THE LONGER THE MORE', 'AWAY: AND OUT IT COMES')[level - 1]); yield from tear(h, a); yield from h.away(1); a.wreck(1.3, way=h.f); d = 'left' if b.x < h.x else 'right'; b.speed = 2; b.way = lambda: (h.x + (30 if b.x > h.x else -30), 62); yield from h.stand(8, d); yield from until(lambda: abs(b.x - h.x) < 46, 24, h); b.way = None; keys.press('light', 2); keys.say('HELD: HE WORKS IT FAST'); h.weapon.dirt = .5; yield from latch(h, b, 'shiv_run', 4)
        for k in range(level + 3): yield from turn(h, b, k, 5, 4); k in (1, 3) and keys.stage((k + 1) // 2)
        keys.let('light'); yield from tear(h, b, 1.1); b.way = None; yield from h.away(1); yield from h.stand(18 + 14 * (level == 3))
    return c.film(go(), n=(202, 210, 210)[level - 1])
def c_heavy(level):
    c = Field2(ground=('beach', 'wheat', 'grass')[level - 1]); h = Him2(c, 48, 62, level); a = Mob(c, 90, 62, ('imp', 'collie', 'wolf')[level - 1]); b = Mob(c, 182, 62, ('crab', 'skeleton', 'banger')[level - 1])
    def go():
        keys.say('IN, AND A TURN'); yield from h.stand(8); keys.tap('light'); yield from latch(h, a); keys.tap('light'); yield from turn(h, a, 0); keys.tap('light'); yield from turn(h, a, 1); keys.tap('heavy'); keys.say('HEAVY: IN TO THE GRIP, WRENCHED UP'); x = a.x
        for k in range(16): h.act, h.i, h.held = ('plunge', 0 if k < 6 else 2, True); h.ang = lerp(58, 10, min(1, k / 6)) if k < 8 else lerp(10, -64, (k - 8) / 7); a.lift = 0 if k < 8 else 9 * EASE['out']((k - 7) / 8); a.x = x + (2.5 * h.f if k == 6 else 0); a.shake = k > 7; hold_(h, a); h.lift = 0; k == 6 and (setattr(a, 'flash', 2), spurt(c, a.x, a.y, 9, level, -90, 1.1), setattr(c, 'jolt', 3)); yield
        a.shake = 0; h.turns = 4; yield from tear(h, a, 1.15, 10, up=4.4); yield from h.away(1); a.wreck(1.5, way=1); b.speed = 1.6; b.way = lambda: (h.x + 48, 62); yield from h.stand(5)
        yield from load(h, 'HELD: THE PLUNGE', b, per=6); b.way = None; yield from plunge(h, b); b.stunned = 60; keys.say('STUNNED: THE NEXT SECOND IS FREE'); b.grip = True; h.turns = 1
        for k in range(3): keys.tap('light'); yield from turn(h, b, k + 1, 6, 3)
        h.turns = 5; keys.say('OUT'); yield from tear(h, b, (1.2, 1.35, 1.6)[level - 1], 18, ropes=3, up=3); yield from h.away(1); yield from h.stand(18 + 4 * (level == 3))
    return c.film(go(), n=(200, 204, 210)[level - 1])
def c_big(level):
    c = Field2(ground='grass'); h = Him2(c, 34, 64, level); o = Mob(c, 88, 64, 'banger')
    def go():
        keys.say('THE BIG ONE DRAGS HIM ALONG'); yield from h.stand(8); keys.stick(1); yield from h.go(14); keys.stick(); keys.tap('light'); yield from latch(h, o)
        for j in range(2):
            keys.tap('light'); yield from turn(h, o, j, 9, 5); x = o.x
            for k in range(16): o.x = x + (30, -16)[j] * EASE['both']((k + 1) / 16); o.steps += 2; o.stunned = 0; o.way = (0, 0); o.held_ = False; o.lean = .08 * math.sin(k * .8); hold_(h, o, 2.5 * abs(math.sin(k * .5))); h.act, h.i, h.held = 'run', k // 2 % 6, True; h.own = (13, -9); k % 5 == 0 and mark(c, h.x + 6, h.y + 1, 4, level, 180, 50); yield
            h.own = None; o.way = None; o.stunned = 9
        keys.say('IT CROUCHES TO SHAKE HIM OFF'); x = o.x
        for k in range(16): o.sq = 1 - .2 * min(1, k / 8); o.shake = k > 6; hold_(h, o); h.act, h.i = 'clinch', 1; yield
        keys.say('OUT BEFORE IT DOES'); keys.tap('heavy'); o.shake = 0; h.turns = 4; yield from tear(h, o, 1.25, 22); o.sq = 1; o.stunned = 40; yield from h.away(1); yield from h.stand(26)
    return c.film(go(), n=156)
def c_fight(level):
    c = Field2(ground='lawn'); h = Him2(c, 24, 60, level); a = Mob(c, 84, 60, 'imp'); b = Mob(c, 172, 60, 'collie'); o = Mob(c, 214, 60, 'banger')
    def go():
        keys.say(''); yield from h.stand(6); keys.stick(1); yield from h.go(10); yield from h.go(18, run=True); keys.stick(); keys.tap('light'); yield from latch(h, a); b.speed = 2.6; b.way = lambda: (a.x + 32, 60); keys.tap('light'); yield from turn(h, a, 0, 8); keys.tap('light'); yield from turn(h, a, 1, 8); b.way = None; keys.say('IT IS HIS SHIELD WHILE IT HANGS'); yield from shielded(h, a, b); keys.say(''); h.turns = 4; yield from tear(h, a); a.wreck(1.4, way=1)
        yield from h.away(1); b.stunned = 0; b.way = lambda: (h.x + 34, 60); yield from h.stand(3); keys.stick(-1); yield from h.roll(-52, 11); keys.stick(); h.dir = 'right'; keys.tap('light'); b.way = None; yield from h.play(Beat('shiv_run', 0, 3, ang=-20), Beat('shiv_run', 1, 3, ang=6, how='snap', go=12)); keys.say('MISSED: HE STUMBLES ON')
        for k in range(8): h.act, h.i, h.held, h.own = 'run', k // 2, True, (10, -6); h.ang = 40; h.x += 2.2 * (1 - k / 8) * h.f; yield
        h.own = None; h.dir = 'right'; keys.say(''); o.speed = 3.4; o.way = lambda: (h.x + 46, 60); yield from h.away(1); yield from load(h, '', o, per=5); o.way = None; yield from plunge(h, o, 1.2); o.grip = True; h.turns = 2
        for k in range(2): keys.tap('light'); yield from turn(h, o, k + 1, 6, 3)
        h.turns = 5; keys.stick(-1); yield from tear(h, o, 1.7, 22, ropes=3); b.way = None; yield from h.away(1); yield from h.stand(30)
    return c.film(go(), n=230)
SCENES = {f.__name__: f for f in (arms, a_light, a_heavy, a_big, a_fight, b_light, b_heavy, b_big, b_fight, c_light, c_heavy, c_big, c_fight)}; LEVELS = {f'{s}_{k}': v for s in 'abc' for k, v in (('big', (2,)), ('fight', (3,)))}
