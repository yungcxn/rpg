# sleeves_fx.py: what the sleeves leave behind: the crack (a slit in the air), the slit that flies on, the wind round a spinning foe
from sleeves_ribbon import *
HOT = {1: 'Wyb', 2: 'Wso', 3: 'Wip'}
SHAPE['thread'] = ((0, 0), (1, 0), (2, 1)); SHAPE['drop'] = ((0, 0), (1, 0), (1, 1))
def rip(c, x, y, up, ang=12, size=1.0, level=2, way=1, n=9):     # one long torn slit across the blow, dark inside, lit on the side it came from; shards go on along the blow
    t0 = c.t; seed = random.randrange(99); L0 = 13 * size; hot = HOT[level]; bits = [(random.uniform(-.8, .8), random.uniform(1.6, 3.2), random.uniform(2.6, 4.6) * size ** .5, random.uniform(-.5, .5)) for _ in range(4 + level // 3)]
    def d(sc, t):
        k = t - t0
        if k >= n: return
        k = k * 9 // n; L = L0 * (.6, 1.1, 1.15, 1.1, 1, .9, .75, .55, .35)[k]; W = (1.4, 3.4, 3.8, 3.4, 2.8, 2.2, 1.6, 1.2, .8)[k] * size ** .6
        def f(u, v):
            q = v / L
            if abs(q) >= 1: return
            m = 2.2 * math.sin(q * 3 + seed) + (noise1(int((v + 50) / 3), 1, seed) - .5) * 1.6; w = W * (1 - abs(q)) ** .6 * (.6 + .7 * noise1(int((v + 50) / 4), 2, seed)); e = u - m
            if not -w <= e <= w * .8 + .3: return
            if k > 4 and noise1(int(v / 2.5 + 50), 3, seed) < (k - 4) * .22: return
            return hot[0] if e < -w + 1.3 and k < 7 else hot[1] if e > w * .8 - .6 and k > 1 else 'n' if level == 3 and noise1(int(u + 40), int(v + 40), seed) > .1 else 'W' if level == 3 else 'k'
        px = shape(f, ang if way > 0 else -ang, (L, W + 5))
        for v, sp, l, tilt in bits if k else ():
            r = 3 + sp * (t - t0) * .92 ** k; cx, cy = way * r, v * L0 * .8 + tilt * k; z = l * (1 - k / n)
            for i in range(-3, 6):
                for j in range(-2, 3):
                    if -z * .5 <= i <= z and abs(j) <= (1 - i / (z + .4)) * z * .36: px.setdefault((round(cx + way * i), round(cy + j + tilt * i * .7)), hot[0] if k < 4 else hot[1] if k < 7 else hot[2])
        sc.put(Cell(ink(px) if k < 7 else px, True), x, y + 3, lift=up, shadow=False, z=6)
    c.each.append(d)
class Gale:                                         # the crack goes on without him: a thin torn sickle of air leaning ahead, dark inside; the turf opens under it
    def __init__(g, c, x, y, up, way=1, far=70, size=1.0, level=2, speed=6.0): g.c, g.x0, g.x, g.y, g.up, g.way, g.far, g.size, g.level, g.speed, g.t, g.gone, g.seed, g.met = c, x, x, y, up, way, far, size, level, speed, 0, False, random.randrange(99), []; c.each.append(g.draw)
    def draw(g, sc, t):
        if g.gone: return
        k = abs(g.x - g.x0) / g.far; g.t += 1; g.x += g.way * g.speed * (1 - .45 * max(0, k - .5)); H = 14 * g.size * min(1, .5 + g.t * .2); hot = {1: 'Wyb', 2: 'Wyb', 3: 'Wip'}[g.level]; px = {}
        if k >= 1: g.gone = True; return
        for v in range(-math.ceil(H), math.ceil(H) + 1):
            q = v / H
            if abs(q) >= 1 or noise1((v + 60) // 3, 5, g.seed) < (k - .72) * 3.4: continue
            nose = 7 * g.size * (1 - q * q) - q * 4.5 + (noise1((v + 60) // 5, g.t // 2, g.seed) - .5) * 1.6; w = 4.6 * g.size * (1 - q * q) ** .7 + .7; rag = 9 * g.size if noise1((v + 60) // 2, 9, g.seed) > .84 and g.t > 2 else 0
            for u in range(math.floor(nose - w - rag), round(nose) + 1): e = nose - u; px[g.way * u, v] = hot[0] if e < 1.7 else hot[2] if e > w else hot[1] if e > w - .9 else ('W' if noise1(u + 50, v + 50, g.seed) < .09 else 'n') if g.level == 3 else 'k'
        sc.put(Cell(ink(px), True), g.x, g.y + 2, lift=g.up, shadow=False, z=5); sc.flat(Cell({(a, b): 'g' for a in range(-7, 7) for b in (0, 1)}), g.x, g.y)
        g.c.floor(Cell({(a, b): 'w' if b == 0 and noise1(a + round(g.x), b, g.seed) > .3 else 'g' for a in range(-3, 4) for b in (-1, 0, 1) if noise1(a + round(g.x), b + 9, g.seed) > (.2 if b == 0 else .55)}), g.x, g.y + 1); g.c.burst('turf', g.x, g.y, 1, 2, 1.8, 180 if g.way > 0 else 0, 120, lift=1.6, shape='leaf', rest=20, glow=False)
def twirl(c, foe, n=30, turns=2, hot='Wyb'):         # a foe spun out of the cloth: it turns about, one torn band of wind a turn runs round it, the turf is ground up
    t0 = c.t
    def d(sc, t):
        k = t - t0
        if k >= n or foe.hidden: return
        fade = 1 - k / n; foe.dir = 'left' if int(k * (.3 + .4 * fade)) % 2 else 'right'; px = {}, {}
        for l in range(turns):
            a0 = k * (.5 + .5 * fade) + l * 2.4; h = 2 + l * 6; r = 10.5 + (l % 2) * 2.5
            for i in range(round(40 * (.3 + .7 * fade))): a = a0 - i * .07; e = i / 40; x, y = r * math.cos(a), r * math.sin(a) * .40 - h - 2.5 * math.sin(a + l * 2); Q = px[math.sin(a) < 0]; c_ = hot[0] if e < .3 else hot[1] if e < .65 else hot[2]; [Q.setdefault((round(x), round(y) + o), c_) for o in ((0, 1, 2) if e < .4 else (0, 1) if e < .75 else (0,))]
        sc.put(Cell(ink(px[1]), True), foe.x, foe.y, lift=foe.lift, shadow=False, z=-.4); sc.put(Cell(ink(px[0]), True), foe.x, foe.y, lift=foe.lift, shadow=False, z=.4)
        if k % 3 == 0 and foe.lift < 2: c.burst('turf', foe.x, foe.y, 1, 2, 1.6, lift=1.2, shape='leaf', rest=20, glow=False); c.dust(foe.x, foe.y, 5, random.choice((-1, 1)))
    c.each.insert(0, d)
def lash(c, x, y, way=1, l=16, level=2, side=0):       # where the hem struck the grass: a slanting torn furrow, two tones
    seed = random.randrange(99); c.floor(Cell({(way * round(i + j * .8), j + round(i * side)): 'w' if abs(j) < 1.1 * (1 - i / l) + .3 and noise1(i, j + 5, seed) > .2 else 'g' for i in range(l) for j in (-1, 0, 1, 2) if noise1(i // 2, j + 9, seed) > .25 + .3 * i / l}), x, y); c.burst('turf', x, y, 1, 4 + 2 * level, 2.2, 0 if way > 0 else 180, 120, lift=2, shape='leaf', rest=30, glow=False); c.dust(x, y, 7, way)
