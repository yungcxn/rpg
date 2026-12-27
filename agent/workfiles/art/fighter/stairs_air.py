# stairs_air.py: what his soles leave: the step in the air, the torn wedges where a sole lands, the ground gone down in ledges
# and its near edge, the crack that runs from it, the slabs thrown out. px are {(x, y): letter}, x ahead,
# y down. k: frames since birth
from stairs_man import *
RAMP = {1: 'Wsu', 2: 'Wrw', 3: 'Wyb'}
STEP = 17                                            # a step is this wide, 3 px thin
def stair(level, k=0, e=0, seed=1):
    """a step in the air. k: frames since birth, whole at 3; e 0 to 1: it crumbles from its ends. 1 turf pressed flat | 2 a torn strip of red cloth, its ends flying | 3 three short torn lines of wind with grass in them"""
    px = {}; h = (3, 6, STEP / 2)[min(2, k)]; fall = lambda x: max(0, e - noise2(x // 3, seed) * .45) * 14
    if e >= 1: return px
    if level == 3:
        for i, (a, b) in enumerate(((-8, 6), (-4, 8), (-7, 1))):
            for x in range(a, b + 1):
                q = (x - a) / (b - a)
                if abs(x) > h or q > 1.05 - e or noise2(x // 2, i, seed) < e * .7: continue
                px[x + round(e * 5), i * 2 + (x > b - 3) * (-1 if i == 0 else 0)] = ('W' if q > .3 else 'y') if i == 0 else ('y' if q > .4 else 'b') if i == 1 else 'n'
        for i, (x, y) in enumerate(((-6, 1), (3, 3), (8, 1), (-2, 5))): px.update({(x + j + round(e * (6 + 4 * i)), y - j * (i % 2) + round(e * 3 * i)): 'g' for j in range(2)}) if abs(x) <= h and k > 1 else None
        return px
    for x in range(-round(h), round(h) + 1):
        d = fall(x + 99)
        if d and noise2(x // 2, 7, seed) < e * 1.1: continue
        if level == 1:
            for y in range(2 + (noise2(x // 2, seed) > .35)): px[x, y + round(d)] = 'g' if y == 0 else 'u' if y == 1 else 'k'
            if noise2(x, seed + 3) > .8 and k > 1: px[x, -1 + round(d)] = 'g'
        else:
            for y in range(3): px[x, y + round(d * .6)] = 'r' if y < 1 + (noise2(x // 3, seed) > .5) else 'w' if y < 2 else 'k'
    if level == 2 and k > 1:                         # the ends of the cloth fly, one up, one down
        for s in (-1, 1):
            for j in range(round(6 * (1 - e))): px[s * (round(h) + 1 + j), round(math.sin(j * .9 + k * .8 * s) * 1.4 - (j * .5 if s < 0 else -j * .2))] = 'r' if j < 4 else 'w'; px[s * (round(h) + 1 + j), round(math.sin(j * .9 + k * .8 * s) * 1.4 - (j * .5 if s < 0 else -j * .2)) + 1] = 'w' if j < 3 else 'k'
    if level == 1 and k < 4:
        for i, x in enumerate((-10, 9, -5, 6)): px[round(x * (1 + k * .12)), 3 + k + i % 2] = 'us'[i % 2]
    return px
# where a sole lands: (degrees, long, wide). the first four go on from the sole into what it struck, the others lie flat, left and right of the foot
BURST = dict(tread=((-44, 11, 4), (-6, 18, 5), (36, 13, 4)), low=((-88, 12, 4), (-50, 19, 5), (-10, 10, 4)), high=((-108, 11, 4), (-66, 20, 5), (-24, 12, 4)), side=((-62, 16, 5), (-24, 10, 4), (12, 20, 5), (52, 10, 4)),
    stamp=((184, 14, 5), (-7, 9, 5), (-30, 7, 4)), trot=((172, 7, 4), (4, 10, 4)), drop=((178, 21, 6), (200, 12, 5), (-3, 15, 6), (-26, 18, 5)), knock=((186, 9, 5), (-2, 22, 6), (-28, 12, 5)), axe=((190, 10, 5), (-5, 24, 6), (-34, 12, 5)))
FLAT = ('stamp', 'trot', 'drop', 'knock', 'axe')
def burst(name, level, k=0, size=1.0, ang=0):
    """torn wedges, each on its own way out, thinner. the foot in the middle stays free. 1 short, of dust | 2 long thin sparks off the iron | 3 bowed strands of wind"""
    if k > 4: return {}
    R = {1: 'Wsu', 2: 'Wsr', 3: 'Wyb'}[level]; Q = (.3, .45, .5)[level - 1]; L_, W_, bow = {1: (.85, 1.05, 0), 2: (1.15, .75, 0), 3: (1, .8, .014)}[level]; px = {}; g = (.7, 1, 1.12, 1.2, 1.25)[k] * size * L_; gap = (2, 5, 8, 11, 14)[k] * size + (3 if name in FLAT else 0)
    for i, (a, l, w) in enumerate(BURST[name]):
        u, v = math.cos(math.radians(a + ang)), math.sin(math.radians(a + ang)); l = l * g + gap * .6; W = w * W_ * size * (1, 1.05, .8, .55, .35)[k]; r = round(l) + 3
        for x in range(-r, r + 1):
            for y in range(-r, r + 1):
                t, o = x * u + y * v, -x * v + y * u; o += bow * t * t * (1 if u < 0 else -1) * -1; q = (t - gap) / max(1, l - gap)
                if name in FLAT and abs(x) < 6: continue
                if 0 <= q <= 1 and abs(o) <= W / 2 * (1 - q) ** .8 + .3: c = R[0] if q < Q else R[1] if q < .75 else R[2]; px[x, y] = 'W' if px.get((x, y)) == 'W' else c
    return ink(px)
DROP = 3; FLOOR, WALL, LIP = 'uwk', 'wnw', 'orw'
def pit(n, k=9, heal=0, seed=2):
    """the turf gone down in n square ledges, one every 2 frames: rust, wine, ink, each smaller, lower and further to one side; its far wall is seen whole, of its near side a strip. he stands at x 0, DROP * n lower. heal 0 to 1: the grass grows in from the rim"""
    px = {}; foot = DROP * n; R = []; j_ = lambda q, i, w=2: round((noise2(q, i, seed) - .5) * 2 * w)
    for i in range(n):
        m = n - 1 - i; cx = m * 6; a = 10 + m * 8 + (n == 1) * 5; R.append((cx - a, cx + a, foot - 4 - m * 4 - (n == 1), foot + 2 + m))
    def hole(i, x, y): a, b, c, d = R[i]; e = min(x - a, b - x); c += (6 if e < 3 else 3 if e < 8 else 0) * (n > 1) * (1 - heal * .6) * (.7 if i else 1); d -= (4 if e < 4 else 2 if e < 11 else 0) * (n > 1 and i == 0) * (1 - heal * .6); w, h = heal * (b - a) / 2, heal * (d - c) / 2; return a + w + j_(y // 4, i, 1.4) <= x <= b - w + j_(y // 4, i + 5, 1.4) and c + h + j_((x + 40) // 5, i + 9, 1.5) <= y <= d - h + j_((x + 40) // 6, i + 14, .9) and (heal == 0 or i == 0 or hole(i - 1, x, y))
    for i in range(min(n, 1 + k // 2)):
        a, b, c, d = map(round, R[i])
        for x in range(a - 4, b + 5):
            for y in range(c - 4, d + 3):
                if not hole(i, x, y): continue
                up = next((q for q in range(1, 6) if not hole(i, x, y - q)), 9); tall = 3 if n > 1 else 2
                px[x, y] = 'k' if up == 1 or up < 5 and not hole(i, x - 1, y) else (WALL[i] if noise2(x // 2, i, 5) > .15 else 'kkn'[i]) if up <= tall else LIP[i] if i + 1 < n and k > 2 * i + 1 and not hole(i + 1, x, y) and (hole(i + 1, x - 1, y) or hole(i + 1, x, y + 1)) else FLOOR[i]
    if not heal:                                     # torn grass hangs over the far edge
        for x, y in [p for p in px if (p[0], p[1] - 1) not in px]: px[x, y - 1] = 'g'; px.update({(x, y): 'g'}) if noise2(x // 2, 3, seed) > .55 else None; px.update({(x, y + 1): 'g'}) if noise2(x, 4, seed) > .8 else None
    if n == 1:                                       # one flat step, cracked from under his heel
        for s in range(5):
            a = (.4, 1.5, 2.75, 3.6, 5.4)[s]; x, y = 0, foot - 1
            for q in range(3 + k * 2): x += math.cos(a + (noise2(q // 3, s) - .5) * 1.4); y += math.sin(a) * .5; px.update({(round(x), round(y)): 'k'}) if (round(x), round(y)) in px else None
    if not heal:
        for i, (s, y) in enumerate(((-1, 1), (1, 3), (-1, 6), (1, -4))[:1 + n]):
            x = R[0][0] if s < 0 else R[0][1]
            for q in range(min(3 + n * 3, k * 3)): px.setdefault((round(x + s * q), y + round((noise2(q // 3, i, 8) - .5) * 5)), 'k')
    return px
def rim(n, heal=0, seed=2):                          # the near edge: a thin broken line of grass, before his shoes
    a = 10 + (n - 1) * 8 + (n == 1) * 5; cx = (n - 1) * 6; y = DROP * n + 3 + (n - 1); w = a * (1 - heal); px = {}
    for x in range(round(cx - w), round(cx + w) + 1):
        if noise2(x // 3, seed, 6) > .3: px[x, y] = 'g'; px.update({(x, y - 1): 'l'}) if noise2(x, 3, 6) > .45 else None; px.update({(x, y - 2): 'g'}) if noise2(x, 5, 6) > .86 else None
    return px
def crack(x0, x1, k, n, seed=1):                     # it runs through the turf from x0 to x1 in n frames
    px = {}; s = 1 if x1 > x0 else -1; L = abs(x1 - x0) * min(1, (k + 1) / n)
    for q in range(round(L)): y = round((noise2(q // 4, seed) - .5) * 5); px[x0 + s * q, y] = 'k'; px[x0 + s * q, y + 1] = 'w' if q % 5 and q < L - 3 else 'k'; px.update({(x0 + s * (q + j), y - j * (1 if q % 2 else -1)): 'k' for j in range(3)}) if q % 9 == 5 else None
    return px
def block(k, w=16):                                  # a slab of turf that stands up under who is lifted, and goes down again
    h = (3, 8, 10, 9, 7, 4, 2)[min(6, k)]; px = {}
    if k > 6: return px
    for x in range(-w // 2, w // 2):
        t = round(h + (x * .35 if h > 5 else 0) + (noise2(x // 4, 2) - .5) * 2)
        for y in range(max(1, t)): px[x, -y] = ('g' if y >= t - 2 else 'u' if noise2(x // 3, y // 2) > .35 else 'w')
    return ink(px)
SLAB = ('gg....\nguw...\n.guuw.\n.guuww\n..guww\n...ww.', '..ggg\n.guuw\nguuww\nguww.\n.ww..', 'gggg..\nguuuww\n.wuuww\n..ww..', 'gg\nguw\n.uw\n.ww')
def slabs(n, k=0, r=22):                             # turf thrown out: slabs on edge, grass on one side, up and down again in 16 frames
    px = {}
    for i, (x, vu, t) in enumerate(((-r, 3.4, 0), (r - 2, 4.2, 2), (-r + 10, 4.8, 1), (r + 9, 3.0, 3), (-r - 11, 2.6, 2), (r - 11, 5.4, 0), (-r - 4, 5.6, 1))[:1 + 2 * n]):
        h = 2 + vu * k - .3 * k * k
        if h > 0 and k < 18: px.update(ink(stamp(SLAB[t], (x * (1 + k * .06), -h), (0, 90, 180, 270)[(i + k // 4) % 4])))
    return px
class Climber(Him):
    """the actor for the clips: Him with this body, his stance and his shoes. S has the poses"""
    LOW = S_(sink=-3, lean=.42, feet=((-13, -4), (7, 0)), knee=(-1, -1)); WALK = S_(sink=-5, lean=.02)
    def __init__(s, c, x, y, level, **k): super().__init__(c, x, y, level, Shoes(), tone={1: 'Wss', 2: 'Wrw', 3: 'Wyb'}[level], **k); s.rest = s.p = S['stand']
    def man(s): s.gear.t = s.c.t; return Walker(s.look, s.live(), s.gear, s.chains if not s.calm else None)
    def swept(s, keep=4): return {(x, y): v for (x, y), v in super().swept(keep).items() if abs(x - s.x) > 13 or -y < s.lift + 11}      # no arc before his face
    def settle(s, n=5): s.p.roll = 0 if abs((s.p.roll + 180) % 360 - 180) < 5 else s.p.roll; yield from s.play(Key(S['stand'], n, how='both', lift=0)); s.p = s.rest; s.calm = True
    def go(s, dx, speed=1.7, run=False, turn=True): yield from super().go(dx, speed, run, s.WALK.but(lean=.2) if run else s.WALK, turn)
    def dash(s, dx=40, n=8): back = (dx > 0) != (s.f > 0); s.c.dust(s.x, s.y, 6, s.f); yield from s.play(Key(s.LOW.but(lean=.2), 2), Key(s.LOW.but(lean=-.3) if back else s.LOW, n, abs(dx) * (-1 if back else 1))); yield from s.settle(5)
