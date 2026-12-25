# doorrot.py: the Door, c Between Us on rotten wood (the user 2026-12-25). 1 wet grey boards with moss, 2 black with rot and shelves of fungus, 3 burnt to coal, alight. The moves are door.py's c: a fist
# through the gap, held he pushes on, heavy it falls on them, held every dent jumps out. New: small blows from the front lose a third in the wood, a heavy one knocks it over, onto him
from scene import *
import door as K
from rot import *
D = K.D
SIZE = {1: (28, 16, 2), 2: (33, 20, 3), 3: (40, 25, 4)}; TONES = {1: 'suw', 2: 'unk', 3: 'orw'}; CHIP = {1: 'uuwg', 2: 'wnku', 3: 'kkor'}; SMOKE = {1: 'suuw', 2: 'ugnk', 3: 'sorw'}; HOT = {1: 'dirt', 2: 'dirt', 3: 'ember'}
def tex(L, s):
    l, w, h = SIZE[L]; H, V = l / 2, w / 2; t = s.get('t', 0)
    def dent(u, v):
        for a, b, r in s.get('dents', ()):
            d = math.hypot(u - a, (v - b) * 1.2) + (noise2(int(u * 1.3), int(v * 1.3), 5) - .5) * 1.8
            if d < r: return 0 if d < r * .5 else 1
        return 2
    def f1(face, u, v, tone):                       # four boards, none as long as the next, split from the top, one nearly gone; a brace, one hinge, moss from the foot up
        n = min(3, int((v + V) // 4)); top = (H - 3, H, H - 1, H - 5)[n] - 2 * noise2(int(v * .8), 2); low = -H + (1.5, 0, 0, 3)[n] * noise2(int(v), 7)
        if u > top or u < low: return
        if math.hypot((u - 5) * .8, v + .5) < 2.3: return               # one sees him through it
        if face not in ('front', 'back'): return 'uwn'[tone]
        d = dent(u, v)
        if d < 2: return 'k' if d == 0 else 'o'
        moss = soft(u * .8 + 20, v * 1.4 + 20, 6) - .30 - (u + H) / l * .62
        if moss > .12: return 'l' if tone == 0 and soft(u * 2, v * 2, 3) > .6 else 'g'
        if (v + V) % 4 < .9 and v > -V + 1: return 'k' if noise2(int(u) // 3, n) > .4 else 'n'
        if abs(u + 6 - v * .15) < 1.4 or abs(u - 9.5 - v * .1) < 1.2: return 'w' if abs(u + 6 - v * .15) > .8 or tone else 'u'
        if face == 'front' and v < -V + 5 and abs(u + 6) < 2.4: return 'o' if int(v) % 2 else 'w'     # the hinge that is left, all rust
        g = noise2(int(v * 2), int(u) // 6, 3); return 'w' if g > .8 else 's' if g < .16 and tone < 2 else 'y' if g < .24 else 'u'
    def f2(face, u, v, tone):                       # half a man bigger: round at the top, eaten in from the sides, black; pale fungus in shelves, its rim still smoulders
        c = H - V * .7; r = V + 1.6 * (noise2(int(u) // 2, 4 + (v > 0)) - .6); edge = V - abs(v) + (r - V) if u < c else r - math.hypot((u - c) / .7, v); foot = u + H - 2.4 * noise2(int(v) // 2, 9)
        if edge < 0 or foot < 0 or face == 'end' and abs(v) > 3: return
        if math.hypot((u + 9) * .7, v - 5) < 2.6 or math.hypot(u - 9, (v + 4.5) * 1.4) < 1.9: return
        if face not in ('front', 'back'): return 'wnk'[tone]
        d = dent(u, v)
        if d < 2: return 'k' if d == 0 else 'w'
        if min(edge, foot) < 1.3: q = noise2(int(u) // 2, int(v) // 2 + 30, t // 7); return 'o' if q > .84 else 'r' if q > .62 else 'w'
        if face == 'front':
            for a, b, m in ((7, 6, 5), (2.5, -6.5, 4.6), (-3.5, 5.5, 5.4), (-9.5, -5, 4.4), (12, -1, 3.4)):
                if abs(v - b) < m * (1 - max(0, a - u) * .22) and 0 <= a - u < 3: return ('W' if noise2(int(v), int(a) + 9, 4) > .5 else 's') if a - u < 1 else 'u' if a - u < 2 else 'w'
        if (v + V) % 5 < 1: return 'k'
        if abs(u + 5.5) < 1.1: return 'b' if tone == 0 and int(v) % 3 else 'n'
        g = noise2(int(v * 2), int(u) // 5, 8); return 'w' if g > .7 else 'n' if g > .34 and tone < 2 else 'k'
    def f3(face, u, v, tone):                       # the biggest: a gate's wing burnt to coal in blocks, the fire still runs in the cracks between them; the top is gone
        top = H - 7 * noise2(int(v + 30) // 3, 5) - 2 * noise2(int(v + 30), 6); side = V - 2.2 * noise2(int(u + 30) // 3, 8 + (v > 0))
        if u > top or abs(v) > side or u < -H + 2 * noise2(int(v + 30) // 2, 4): return
        if math.hypot(u - 3, (v - 6) * 1.1) < 3.1 or math.hypot((u + 10) * .9, v + 6.5) < 2.6: return
        if face not in ('front', 'back'): return 'o' if noise2(int(u), int(v), t // 5) > .86 else 'nkk'[tone]
        d = dent(u, v)
        if d < 2: return 's' if d == 0 else 'o'
        row = int((u + 40) // 5); a, b = (u + 40) % 5, (v + 40 + (row % 2) * 2.5 + 1.2 * noise2(row, 3)) % 5.4; crack = a < .95 or b < .95; heat = soft(u * .5 + 9, v * .5 + t * .06 + 9, 2) + .22 * math.sin(t * .16 + u * .22) - (u + H) / l * .12
        if crack: return 's' if heat > .74 else 'o' if heat > .54 else 'r' if heat > .36 else 'w'
        if u > top - 1.6: return 'o' if noise2(int(v), t // 4) > .5 else 'r'
        if a < 2 and b < 3 and tone < 2: return 'b' if noise2(row, int(v) // 5, 7) > .62 else 'n'
        return 'n' if tone == 0 and noise2(int(u), int(v), 2) > .75 else 'k'
    low = (0, H - 7, H - V * .75, H - 7)[L]; fn = (0, f1, f2, f3)[L]; return lambda face, u, v, tone, l_, w_: None if face == 'side' and u > low or face == 'end' and L != 2 else fn(face, u, v, tone)      # its long edges end where the outer boards do
def roll(c, x, y, way, l, L, wide=16, n=10, up=3, z=.5, tones=None):     # air pressed out from under it: dust that rolls off low over the grass, spores, or fire that runs a step
    if wide < 5: return                             # the fist brings its own air
    a = math.radians(way); u, v = math.cos(a), math.sin(a)
    for i in range(3 + wide // 3):
        j = random.uniform(-.5, .5) * wide; p = l / 9 * random.uniform(.45, 1.1); c.puff(x - v * j, y + u * j * D, random.uniform(1, 3), random.uniform(2, 3.6), SMOKE[L], random.randint(n + 2, n + 10), vx=u * p, vy=v * p * D, vu=.1, wait=i % 3, z=z)
    if L == 3:
        S = [(random.uniform(-.4, .4) * wide, random.uniform(.5, 1), i) for i in range(2 + wide // 6)]
        def d(k, sc):
            for j, m, i in S: r = l * m * EASE['out'](min(1, k / n)); s = 1 - k / (n + 4); tongue(sc, x + u * r - v * j, y + (v * r + u * j) * D, 0, 9 * s, 2.4 * s ** .5, k, i, RED, .4, -.5 * u)
        fx(c, n + 2, d)
def torn(c, x, y, L):                                # its edge in the grass: crumbs, never a line
    t0 = c.t; r = random.Random(c.t * 5 + L); px = {(round(r.uniform(-3, 3)) + a, round(r.uniform(-1.6, 1.4 + .5 * L)) + b): v for _ in range(2 + L) for a, b, v in ((0, 0, 'w'), (1, 0, 'u'), (0, 1, 'g'))[:r.randint(1, 3)]}; life = r.randint(24, 42); c.each.append(lambda sc, t: sc.flat(Cell(px), x, y) if t - t0 < life else None)
def pressed(c, d, life=54):                          # the grass under it lies flat, ragged at the rim, and gets up again
    if d.L > 1: return                              # there it rots, or burns
    l, W, T = d.dim; x0, y0, _ = d.at(0, 0); px = {}; s = random.randrange(99)
    for i in range(-l // 2 - 1, l // 2 + 2):
        for j in range(-W // 2, W // 2 + 1):
            q = max(abs(i) / (l / 2), abs(j) / (W / 2)) + .3 * (soft(i, j * 2, s) - .5); x, y, z = d.at(i, j)
            if z < 5 and q < 1: px[round(x - x0), round(y - y0)] = 'w' if noise2(i, j, 5) > .93 else 'u' if noise2(i, j, 6) > .95 else 'g' if soft(i * 2, j, s + 1) > .3 else 'l'
    t0 = c.t; c.each.append(lambda sc, t: sc.flat(Cell({q: v for q, v in px.items() if noise2(*q, 9) > (t - t0 - life * .5) / (life * .5)}), x0, y0) if t - t0 < life else None)
class Free(K.Slab):
    def ribbon(s, sc, m):                            # what its edge tears off as it comes down: a few threads of air, or fire that is left behind
        T = s.way[-4:]; N = len(T) - 1; px = {}; w = TONES[s.L]; X0, Y0 = round(m[0]), round(m[1])
        for h in range(5 + 2 * s.L):
            f = (h + noise2(h, s.L, 3)) / (5 + 2 * s.L); a = N * (.25 + .6 * noise2(h, s.c.t // 3, 7)); P = [(lerp(p[0], q[0], f), lerp(p[1], q[1], f)) for p, q in T]; n = max(1, round(sum(math.dist(p, q) for p, q in zip(P, P[1:])) * 1.5))
            for i in range(n + 1):
                k = i / n * N
                if k < a: continue
                g = min(N - 1, int(k)); e = (k - a) / (N - a + .01); x, y = (lerp(P[g][t], P[g + 1][t], k - g) for t in (0, 1)); px[round(x) - X0, round(y) - Y0] = w[0] if e > .75 else w[1] if e > .4 else w[2]
                if e > .5: px[round(x) - X0, round(y) - Y0 + 1] = w[2]
        if px: sc.put(Cell(px, True), X0, Y0, shadow=False, z=s.z - .6)
K.SIZE, K.TONES, K.CHIP, K.tex, K.SMOKE, K.HOT, K.gust, K.mark, K.printed = SIZE, TONES, CHIP, tex, SMOKE, HOT, roll, torn, pressed
class Rot(Free):
    """the slab with what lives on it: drops, spores and fallen caps, flames along its top"""
    DIMS, TONE, CHIPS = SIZE, TONES, CHIP
    def tick(s):
        L, t, c = s.L, s.c.t, s.c; s.L = 0; super().tick(); s.L = L; l, W, _ = s.dim; x, y, z = s.at(-l / 2 + 2 + t * 7 % (l - 6), (t * 5 % W) - W / 2); z = max(0, z)
        if L == 1 and t % 19 == 5: c.burst('bbn', x, y, z, 1, .2, lift=.1, life=16, glow=False)
        if L == 2 and t % 13 == 4: c.rise_('ugnk', x, y, z, 1, 1, .35, 30, shape='flake')
        if L == 2 and t % 9 == 2: c.rise_('okkn', *s.at(l / 2 - 3, (t % 5 - 2) * 3), 1, 1, .7, 24, shape='flake')
        if L == 3 and t % 3 == 0: c.rise_('ember' if t % 2 else 'okkn', x, y, z, 1, 2, 1, 22, shape='flake')
        if L == 3 and t % 31 == 9: c.burst('kkon', x, y, z, 2, .7, lift=.5, shape='chip', rest=26, life=20)
    def draw(s, sc):
        super().draw(sc)
        if s.L < 3 or s.hidden: return
        l, W, _ = s.dim; flat = abs(s.fall) > 50
        for i in range(7):
            u, v = (l * (.1 + .12 * i) - l / 2, (i * 5 % 7 - 3) * W * .13) if flat else (l / 2 - 4 - 4 * noise2(i, 5), (i - 3) * W * .145); x, y, z = s.at(u, v)
            if not flat or i % 2: tongue(sc, x, y + (1 if flat else 0), max(0, z), (12, 8, 14, 10, 15, 8, 11)[i] * (.7 if flat else 1), 2.6, s.c.t, i, RED, s.z + (.3 if abs(s.yaw) < 91 else -.2), -.14 * s.c.me.f)
YAW = K.YAW; HANDS = K.HANDS
def begin(L, x=58, y=60): c = Stage(); me = Zombie(c, x, y, L); me.rest = me.p = P(sink=1, lean=.08, **HANDS); d = Rot(c, L, 0, 0); d.late = 0; K.shield(me, d); K.behind(me, d); return c, me, d
def come(me, dx=16, dy=0): return lambda: (me.x + me.f * (me.gap + dx), me.y + dy)
def left_(me, d, x, r=None):                         # what stays where it lay: 2 rot, 3 fire
    c = me.c; r = r or SIZE[d.L][0] * .55
    if d.L == 2: rotground(c, x, d.y + 2, r, 66); spores(c, x, d.y, 6, 7)
    if d.L == 3: fireground(c, x, d.y + 2, r, 11, 70, hit=lambda f: burn(c, f, 1))
def fist(me, d):                                     # what comes out of the gap: his own arm, the sleeve in rags, a fist as big as it can be
    c = me.c; L = d.L; reach_ = (.45, 1, 1, 1, .97, .9, .72, .45, .15); F = me.f
    def draw(k, sc):
        x0 = d.x + F * (SIZE[L][1] / 2 - 3); l = 4 + (13 + L) * reach_[k]; g = {}; n = round(l)
        for i in range(n - 4):
            h = 2.3 - .5 * i / n; rag = i < n * .5 + 2 * noise2(k, 1)
            for j in range(-3, 4):
                if abs(j) <= h + (.7 if rag else 0): g[i, j + round(i * .12)] = ('u' if j < 0 else 'w' if j < 2 else 'n') if rag and not (i > n * .5 - 2 and noise2(i, j, 4) > .5) else 'e' if j < 0 else 'u' if j < 2 else 'w'
        y1 = round(n * .12)
        for i in range(-4, 5):
            for j in range(-4, 5):
                if (abs(i) / 3.9) ** 2.6 + (abs(j) / 3.9) ** 2.6 <= 1: g[n - 2 + i, y1 + j] = 'w' if i > 1 and j in (-2, 0, 2) and i < 4 else 'u' if j > 2 or i < -2 else 'e'
        if L == 2: g.update({q: 'w' if noise2(*q, 2) > .3 else 'n' for q in g if noise2(q[0] // 2, q[1] // 2, 8) > .72})
        if L == 3: g.update({q: 'k' if q[0] > n - 4 and noise2(*q, 2) > .4 else 'w' for q in g if noise2(q[0] // 2, q[1] // 2, 8) > .55})
        sc.put(Cell(ink({(a * F, b): v for (a, b), v in g.items()}), True), x0, me.y, lift=10, shadow=False, z=.15)
        if L == 3: [tongue(sc, x0 + F * (n - 5 + 4 * i), me.y, 12, (9, 13, 8)[i], 2.4, c.t, i, RED, .16 if i % 2 else .1, -.5 * F) for i in range(3)]
        if k < 2:                                    # the air it pushes before it
            a = {(i, j): 'W' if j % 3 == 0 and L < 3 else 's' for j in (-6, -3, 2, 6) for i in range(-9 + abs(j), 2) if noise2(i // 2, j, k) > .3}; sc.put(Cell({(p * F, q): v for (p, q), v in a.items()}, True), x0 + F * n, me.y, lift=9, shadow=False, z=.2)
    fx(c, len(reach_), draw)
def light(me, d):                                    # the fist through the gap; 2 it comes in a breath of spores, 3 it is alight
    c = me.c; n = [(f, f.hits) for f in c.foes]; g = K.peep(me, d); k = 0
    for _ in g:
        k += 1; k == 7 and fist(me, d)
        if k == 9 and d.L == 2: spores(c, me.x + 17 * me.f, me.y, 8, 4)
        if k == 9 and d.L == 3: c.burst('ember', me.x + 18 * me.f, me.y, 9, 9, 2.6, 0 if me.f > 0 else 180, 60, lift=1, life=16)
        if k == 10 and d.L == 3: [burn(c, f, 1) for f, h in n if f.hits > h and not f.hidden]
        yield
def heavy(me, d):                                    # let fall on them; he hauls it up again, and something stays
    g = K.drop_only(me, d); done = False
    for _ in g:
        if not done and not me.wall and abs(d.fall) > 88: done = True; left_(me, d, d.x + me.f * SIZE[d.L][0] / 2); [burn(me.c, f, 2) for f in K.felled(me, d) if d.L == 3]
        yield
def held(me, d, n):
    g = K.allout(me, d, n); done = False
    for _ in g:
        if not done and not me.wall and abs(d.fall) > 88: done = True; x = d.x + me.f * SIZE[d.L][0] / 2; left_(me, d, x, SIZE[d.L][0] * .8); me.c.stop = 2; [burn(me.c, f, 3) for f in me.c.foes if d.L == 3 and not f.hidden and abs(f.x - x) < 46]
        yield
def push(me, d, dx):
    g = K.shoving(me, d, dx, d.L == 3); c = me.c
    for _ in g:
        if d.L == 3 and c.t % 5 == 0: fireground(c, d.x - 4 * me.f, me.y + 3, 5, 2, 34); [burn(c, f, 1) for f in c.foes if not f.hidden and not getattr(f, 'burning', 0) and 0 < (f.x - d.x) * me.f < 18 and abs(f.y - me.y) < 10]
        if d.L == 2 and c.t % 9 == 0: rotground(c, d.x - 4 * me.f, me.y + 3, 8, 50)
        yield
def toppled(me, d, f):                               # a heavy blow from the front: the door goes over onto him; he lies under it, and gets up with it
    c = me.c
    def on(): c.go(under())
    def under():
        L, s = d.L, me.f; l = SIZE[L][0]; me.wall = False; d.roll = 0; d.flash = 2; d.chips(6, 0, 12, 2.4); c.hit(d.x + 3 * s, d.y + 2, 16, 180 if s > 0 else 0, True, 9, stop=2); me.struck(-s, 1.4); d.z = 1.4; me.down = True
        c.go(me.play(Key(P(sink=2, lean=-.5, head=(-1, 0), tilt=-16, near=(6, -13), far=(6, -14), feet=((-2, 0), (4, 0))), 3, -3, 'line'), Key(P(sink=2, fall=-86, near=(4, -12), far=(4, -10), feet=((-3, 0), (3, 0)), hide=('sword', 'tip', 'bush')), 4, 0, 'into')))
        yield from d.to(7, 'into', yaw=90 * s, fall=-88, h=5, x=me.x + (l - 15) * s); me.struck(-s, 1); c.thud(me.x - 9 * s, me.y, 1.1); K.boom(c, me.x - 8 * s, me.y + 5, L, .9); c.stop = 2; left = me.x - 8 * s
        for i in range(24):                          # it lifts and falls back once, then he has it
            q = math.sin(max(0, i - 6) / 8 * math.pi); d.h = 5 + (3 * q if 6 <= i < 14 else 0); i == 14 and c.dust(left, me.y + 4, 5, -s); yield
        c.go(me.play(Key(P(sink=4, lean=-.15, near=(6, -11), far=(6, -12), feet=((-4, 0), (4, 0))), 9, 0, 'both'), Key(me.rest, 8, 0, 'both'))); yield from d.to(12, 'both', fall=0, yaw=YAW * s, h=0, x=me.x + s * me.gap); me.wall = True; d.z = .4; me.calm = True; me.down = False
    yield from lungebig(f, me, on)
def lungebig(f, me, on): yield from K.lunge(f, me.x, on)
def tap_say(t): keys.say(t)
def arms(L):
    c = Stage(); me = Zombie(c, 96, 60, L, rest=K.rest(L)); d = Rot(c, L, 0, 0); d.late = 0
    for q, v in K.hung(me, d).items(): setattr(d, q, v)
    c.each.append(lambda sc, t: K.bear(me, d)); hold = dict(K.CARRY[L])
    def go():
        yield from me.stand(22); yield from me.go(22, hold=hold, speed=1.1); yield from me.stand(8); d.late = 9; me.dir = 'left'; yield from me.stand(10); yield from me.go(-36, run=True, hold=hold); yield from me.stand(6); d.late = 9; me.dir = 'down'; me.p = me.rest = P(near=(-8, -7), far=(8, -7)); yield from me.stand(18)
        me.rest = K.rest(L); d.late = 9; me.dir = 'right'; me.p = me.rest; yield from me.go(10, hold=hold); yield from me.stand(9)
    return c.film(go(), n=126)
def a_light(L):
    c, me, d = begin(L); f = K.crab(c, 104, 60, come(me, 17), .8, 1 + (L > 1)); g, h = K.crab(c, 214, 59, None, 2.4, 2), K.crab(c, 242, 61, None, 2.4, 2)
    def go():
        g.x = h.x = 999; keys.say('light: a gap, and a fist comes out'); yield from enter(c, f); yield from me.stand(12); yield from light(me, d); yield from me.stand(5)
        if L > 1: keys.say({2: 'what it breathes out makes them slow', 3: 'the fist is alight: one burn a blow'}[L]); L == 2 and rotground(c, f.x, f.y + 1, 15, 60); yield from me.stand(12); yield from light(me, d)
        g.x, h.x = 200, 227; g.way, h.way = come(me, 16), come(me, 43); yield from me.stand(20); keys.say('light held: he walks on, they go with it'); yield from me.stand(18); keys.stick(1); yield from push(me, d, 24 + 4 * L); keys.stick(); yield from me.stand(10); [q.wreck(1.4, way=1) for q in (f, g, h) if not q.hidden]; keys.say(); yield from me.stand(12); keys.stick(-1); yield from K.home(me, 58, 2.4); keys.stick()
    return film(c, go())
def b_heavy(L):
    c, me, d = begin(L); d.dents = list(K.DENTS[L][:1 + L]); a = K.crab(c, 104, 59, come(me, 14), .9); b = K.crab(c, 128, 62, come(me, 28, 1), .9); q = K.crab(c, 999, 62, None, 1.7, 3); r = K.crab(c, 999, 122, None, 1.9, 3)
    def go():
        keys.say('heavy: he lets it fall on them'); yield from enter(c, a, b); yield from me.stand(12); yield from heavy(me, d); keys.say({1: 'up again, and on', 2: 'where it lay the ground rots: slow', 3: 'where it lay it burns: a stack a touch'}[L]); q.x = 200; q.way = come(me, 26, 2); yield from me.stand(34)
        r.x = 84; r.way = (84, 82); keys.say('heavy held: down with it, the dents jump out'); yield from me.stand(18); yield from held(me, d, L); yield from me.stand(8); [w.wreck(1.4) for w in (a, b, q, r) if not w.hidden]; keys.say(); yield from me.stand(6); yield from K.home(me, 58, 2.4); d.dents = list(K.DENTS[L][:1 + L])
    return film(c, go())
def c_guard(L):
    c, me, d = begin(L, 66); f = K.crab(c, 110, 60, come(me, 17), .8, 9); b = K.bang_(c, 999, 60, None, .9)
    def go():
        keys.say('a small blow: 30 of 100 stay in the wood'); yield from enter(c, f); yield from K.knock_(me, d, f); yield from me.stand(7); yield from K.knock_(me, d, f); yield from me.stand(4); yield from light(me, d); f.hidden or f.wreck(1.4, way=1); b.x = 214; b.way = come(me, 19); b.speed = 2.2; yield from me.stand(30); keys.say('a heavy blow: it falls on him, 130 of 100'); yield from me.stand(26); c.go(toppled(me, d, b)); yield from wait(4)
        b.way = lambda: (me.x + 58, 60); b.speed = 1.2; yield from wait(62); keys.say('up with it. it stands between them again'); b.way = come(me, 18); yield from me.stand(32); keys.say('and down on the big one'); yield from heavy(me, d); yield from me.stand(8); b.wreck(1.7, way=1); keys.say(); yield from me.stand(8); yield from K.home(me, 66, 2); d.dents = []
    return film(c, go())
SCENES = dict(arms=arms, light=a_light, heavy=b_heavy, guard=c_guard); LEVELS = {}
