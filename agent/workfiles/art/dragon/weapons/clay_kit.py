# clay_kit.py: wet, baked and glazed clay: his forepaws, splashes, the foe who wears it, sherds, breath, plates, the hill
from arena import *
from red import lay, mass, poly, crv, islands
WET = ('ouw', 'ouw', 'ouw')
def arm_rows(me, p, far):                          # elbow to paw, where the foreleg is on this frame, px
    K = red.K; g = me.m['ff' if far else 'fn']
    if me.dir in ('right', 'left'): S = p.trunk[-1]; P = [(S[0] + 1, S[1] + 2, 3.2), (S[0] + 3, -10, 2.2), (S[0] + 5, -5, 1.8), (S[0] + 5, -2, 1.6)] if far else [(S[0], S[1] + 3, 4.2), (S[0] - 1.5, -11, 2.6), (S[0] + .5, -5, 1.8), (S[0], -2, 1.6)]; P = red.step(P, g)
    else: s = 1 if far else -1; x, y, r = p.sh; lean = getattr(p, 'lean', 0); P = red.toward([(s * x + lean, y, r), (s * (x + 1.4), -11, 2.3), (s * (x + .3), -5, 1.7), (s * (x + .5), -2, 1.6)], g, 1 if me.dir == 'down' else -1)
    return [(x * K[0], y * K[1]) for x, y, *_ in P]
def paw(px, me, p, far=False):
    """the clay on one forepaw: 1 lumps that sag and drip, 2 three baked plates, each flares over the next, 3 a dark glazed sleeve with a spur, a snow rim and claws of glass"""
    L, t = me.level, me.i % 48; A = arm_rows(me, p, far); e, w, f = A[1], A[2], A[3]; up = mix2(A[0], e, .62); dim = {'o': 'u', 'u': 'w', 'w': 'k', 's': 'o', 'r': 'w', 'n': 'k', 'W': 'n', 'y': 'n'} if far else {}
    put = lambda *q: lay(px, *[{k: dim.get(v, v) for k, v in o.items()} for o in q]); fx, fy = f[0] + .5, f[1] + 1; side = me.dir in ('right', 'left'); s = 1 if side else (1 if f[0] > 0 else -1)
    claws = lambda n, long, tone: [put(poly([(fx + x - 1, fy - 1.5), (fx + x + 1.2, fy - 1.5), (fx + x * 1.12 + .8, fy + long)], tone)) for x in ((-3, 0, 3) if n == 3 else (-2, 1))]
    if L == 1:
        sag = .5 + .5 * math.sin(t * .131 + far * 2); d = (t + far * 17) % 48; put(mass([(*up, 2.4), (*mix2(up, e, .8), 3.1), (*mix2(e, w, .5), 3.0), (*w, 3.8), (fx, fy - 1.6, 3.7)], 'uuw', (-.1, -.55)), mass([(e[0] + 2.4 * s, e[1] + .6, 2.4)], 'uuw', (-.1, -.55)))
        b = (e[0] - 2.6 * s, e[1] + 1.5); put(mass([(*b, 1.9), (b[0] - .4, b[1] + 1.5 + 2.6 * min(1, d / 22), 1.1 + .4 * (d < 24))], 'uuw', (-.1, -.6)), mass([(w[0] + 3.2 * s, w[1] - .6 + sag, 1.8), (w[0] + 3.4 * s, w[1] + 1 + sag, 1.5)], 'uuw', (-.1, -.6)))
        for a, b, c_ in ((e[0] - 1, e[1] - 1, 'o'), (e[0], e[1] - 2, 's'), (w[0] - 2, w[1], 'o'), (w[0] - 1, w[1] - 1, 's'), (w[0] - 1, w[1], 'o'), (e[0] + 2, e[1], 's'), (e[0] + 3, e[1], 'o'), (w[0] + 3, w[1], 'o')): px[round(a), round(b)] = dim.get(c_, c_)
        for x in (-2, 0, 2): px[round(fx + x), round(fy)] = dim.get('s', 's')
        if d == 24 and not far: q = me.world((e[0] - 2.6 * s, e[1] + 1.5)); me.c.bit(q[0], q[1] + 1, max(0, q[2] - 4), 0, 0, 0, .25, 30, 'uuw', shape='chip', rest=20, bounce=0, glow=False)
    elif L == 2:                                   # three collars of brick, each stands off over the next: stepped outline, pale lips, a crack in each
        put(mass([(*up, 2.6), (*e, 2.2), (*w, 2.6), (fx, fy - 1.4, 3.3)], 'uuw')); claws(3, 1.6, 's')
        for i, (k_, wide) in enumerate(((.98, 4.4), (.62, 4.9), (.12, 5.2))):
            x, y = mix2(w, up, k_); m = {}; tilt = (up[0] - w[0]) / max(4, abs(up[1] - w[1])) * -.5
            for a in range(-6, 7):
                for b in range(-2, 3):
                    q = wide - (.0, .3, 1.1, 1.9, 2.6)[b + 2]
                    if abs(a + b * tilt) <= q: m[round(x) + a, round(y + a * tilt * .35) + b] = 's' if b == -2 and a * s < 3 else 'o' if a * s < 2 and b < 1 else 'u'
            put(m); j = (0, 2, -2)[i] + far; [px.__setitem__((round(x) + j + n // 2, round(y) - 1 + n), 'k') for n in range(3)]
        if t % 24 == 5 and not far: q = me.world(e); me.c.bit(q[0] - 3, q[1] + 1, q[2], -.15, 0, 0, .05, 40, 'soou', shape='flake', rest=14, bounce=0, sway=.35, glow=False)
    else:                                          # black glaze over a fist of glowing brick; it stops in thick white drops, and the fire shows where it burst
        beat = .5 + .5 * math.sin(t * .1309 + far); put(mass([(fx + .3, fy - 2.4, 4.6), (w[0], w[1] - .5, 3.8)], 'sou', (.35, -.5)))
        for x in (-3.4, .2, 3.6): put(poly([(fx + x - 1.2, fy - 1), (fx + x + 1.2, fy - 1), (fx + x * 1.15 + 1.4 * (side or x > 0), fy + 2)], 'W'))
        q = mass([(*mix2(up, e, .5), 3.9), (*e, 3.6), (*mix2(e, w, .6), 3.9)], 'nnk', (.25, -.4)); base = mix2(e, w, .42)
        for x in range(math.floor(base[0] - 4), math.ceil(base[0] + 5)):
            n = (0, 2, 0, 3)[(x // 2 + far) % 4] + (1 if (x // 2 + far) % 4 == 3 and beat > .5 else 0)
            for y in range(math.floor(base[1]), math.floor(base[1] + 1 + n)): q[x, y] = 'n' if x < base[0] else 'k'
        put(q); low = {}; [low.__setitem__(x, max(y, low.get(x, -99))) for x, y in q]
        for x, y in low.items(): px[x, y] = dim.get('W', 'W') if (x // 2 + far) % 2 else dim.get('n', 'n')
        px.update({(round(x), round(y)): dim.get(c_, c_) for x, y, c_ in [(e[0] - 2, e[1] - 3, 'W'), (e[0] - 3, e[1] - 2, 'W'), (e[0] - 3, e[1] - 1, 'y')]})
        for i, (x, y) in enumerate(((0, -4), (1, -3), (1, -2), (0, -1), (-1, 0), (2, -1), (3, 0), (0, 1), (0, 2), (1, 3))):
            if (round(e[0] + x), round(e[1] + y)) in q: px[round(e[0] + x), round(e[1] + y)] = (lambda v: dim.get(v, v))('s' if beat * 10 > i else 'o')
        if t % 8 == 0 and not far: q = me.world(e); me.c.rise_('ember', q[0], q[1] + 1, q[2], 1, 3, .5, 20, shape='flake')
def mix2(a, b, k): return a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k
class Clay(Dragon):
    def spot(s, name):
        if s.p is None or hasattr(s.p, 'trunk') != (s.dir in ('right', 'left')): s.cell()
        return super().spot(name)
def him(c, x, y, L):
    me = Clay(c, x, y, L); me.home = x, y; me.plates = []; me.part('tail', lambda px, q, p: paw(px, me, p, True)); me.part('arm', lambda px, q, p: paw(px, me, p)); me.part('body', lambda px, q, p: me.dir in ('up', 'down') and [paw(px, me, p, f) for f in (True, False)]); me.track('near'); me.track('far'); return me
TONES = {1: 'suuw', 2: 'soow', 3: 'Wonk'}
def splat(c, x, y, up, L, size=1.0, way=0, wide=360, z=4):
    """clay thrown open: a torn star of thick fingers, it opens in 3 frames, hangs, and comes apart from its middle; lumps fly on. way in degrees, 0 right, 90 up"""
    t0 = c.t; seed = random.randrange(99); lit_, mid, low, dark = TONES[L]
    def d(sc, t):
        k = t - t0
        if k > 8: return
        R = 13 * size * (.5, .85, 1, 1.05, 1.08, 1.1, 1.12, 1.14, 1.15)[k]; px = {}; n = math.ceil(R) + 1
        for a in range(-n, n + 1):
            for b in range(-n, n + 1):
                g = math.degrees(math.atan2(-b, a)); off = (g - way + 180) % 360 - 180
                if abs(off) > wide / 2: continue
                u = (g % 360) / 360 * 11 * max(.6, size ** .5); i = math.floor(u); f = abs(u - i - .5) * 2; long = .42 + .58 * noise2(i % 97, 1, seed); r = math.hypot(a, b * 1.1) / R; edge = long * (1 - .62 * f ** 1.4)
                if r > edge or r < (k - 3.5) * .13 * (.6 + .8 * soft(a, b, seed)): continue
                px[a, b] = lit_ if k < 2 and r < .3 else lit_ if a + b < -.5 * R * long and r > edge - .2 else mid if r < edge * .72 else low if (a + b) > 0 else mid
        px and sc.put(Cell(ink(px) if k < 7 else px, True), x, y + 1, lift=up, shadow=False, z=z)
    c.each.append(d); K = dict(shape='chip', rest=26, glow=False); c.burst(('uuuw', 'soou', 'sonk')[L - 1], x, y, up, round(9 * size), 2.2 * size ** .5, -way, min(wide, 200) if wide < 360 else 360, lift=1.7, **K); L == 3 and c.burst('ember', x, y, up, round(7 * size), 2.6, -way, min(wide, 220) if wide < 360 else 360, lift=1.6, life=20)
def clod(c, x, y, r, L, life=80):                 # his mark in the turf: 1 a wet flat smear with a spark, 2 dry earth cracked in plates, 3 a skin of glaze with a glowing rim that goes dark
    t0 = c.t; seed = random.randrange(99); c.until = max(getattr(c, 'until', 0), t0 + life); P = {}
    for a in range(-round(r * 1.5) - 1, round(r * 1.5) + 2):
        for b in range(-round(r * .6) - 1, round(r * .6) + 2):
            m = math.hypot(a / (r * 1.35), b / (r * .5)) + (soft(a, b * 1.6, seed) - .5) * .7
            if m < 1: P[a, b] = m
    def d(sc, t):
        k = t - t0
        if k >= life: return
        px = {}
        for (a, b), m in P.items():
            if k < 3 and m > .4 + .3 * k or life - k < 26 and noise2(a, b, seed) > (life - k) / 26: continue
            crack = abs(soft(a + 60, b * 2, seed + 4) - .5) < .06
            px[a, b] = ('s' if k < 30 and noise2(a // 2, b, seed) > .93 else 'u' if m < .8 else 'w') if L == 1 else ('w' if crack else 'o' if m < .55 and b < 0 else 'u') if L == 2 else (('s' if k < 12 else 'o' if k < 34 else 'u') if crack or m > .86 else 'k' if m > .5 else 'n')
        sc.flat(Cell(px, True), x, y)
    c.each.append(d)
def film(c, g, n=480):                            # as in arena, but his breath is where it was on the first frame when it ends
    end = []
    def whole(): yield from g; [setattr(f, 'base', 2.6) for f in c.foes if hasattr(f, 'base')]; leave(c); yield from emptied(c); yield from (None for _ in range(max(0, min(26, getattr(c, 'until', 0) - c.t)))); yield from homed(c.me); c.me.i = -9; yield from c.me.stand(8); end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=n); c.sc._close(); return c.sc.frames[:end[0] if end else n]
def homed(me):
    if me.dir != 'right': yield from me.turn('right')
    dx, dy = me.home[0] - me.x, me.home[1] - me.y
    if abs(dx) + abs(dy) > 7: yield from me.go(dx - (3 if dx > 0 else -3 if dx < 0 else 0), dy, turn=False); dx, dy = me.home[0] - me.x, me.home[1] - me.y
    yield from me.play(Key(me.rest, 6, dx, 'both', dy)); me.x, me.y = me.home; me.calm = True
WETMAP = dict(W='o', y='u', b='u', n='w', o='u', s='o'); DRY = dict(W='s', y='o', b='o', n='u', w='u', o='o', s='s', u='u')
class Mud(Foe):
    """a foe that can wear clay: clay 0 to 3 is how high it has climbed him, baked stands stiff in the frame he was in; colours and a clod at his feet only, the same for every body"""
    def __init__(s, c, x, y, big=False, L=1, **k): super().__init__(c, x, y, big, **k); s.clay = 0; s.wet = 0.; s.baked = 0; s.frozen = None; s.cracks = 0.; s.L = L; s.base = s.speed; s.seed = random.randrange(99); s.glow_ = 0
    def cell(s):
        q = s.frozen or super().cell(); top = -min(y for _, y in q.px); h = s.wet / 3 * (top + 3) * (.62 if s.big else 1); px = dict(q.px)
        if h < .5: return q
        for (x, y), v in q.px.items():
            e = h + (soft(x * 1.3, 3, s.seed) - .5) * 5 + y
            if e < 0 or v == 'k' and not s.cracks: continue
            if s.baked: c = DRY.get(v, v); c = ('W' if e > 1.6 else 'W') if s.L == 3 and 0 <= e < 1.2 else {'s': 'y', 'o': 'n', 'u': 'n'}.get(c, c) if s.L == 3 and -y > top * .52 + 3 * (noise2(x // 2, 1, s.seed) - .5) else c
            else: c = 's' if e < 1 and noise2(x // 2, 0, s.seed) > .4 else 'o' if e < 1.4 else WETMAP.get(v, v)
            if v == 'k': c = 'k'
            if s.glow_ and v != 'k': c = {'u': 'o', 'o': 's', 's': 'W', 'n': 'u', 'w': 'u'}.get(c, c) if s.glow_ > soft(x, y, s.seed) else c
            if s.cracks and abs(soft(x * .75 + s.seed, y * .75, 2) - .5) < .035 * s.cracks and v != 'k': c = 's' if s.glow_ or s.L == 3 else 'k'
            px[x, y] = c
        return Cell(px, q.glow)
    def tick(s):
        s.wet += (s.clay - s.wet) * .35; s.speed = s.base * (1 - .28 * s.clay) if s.way is not None else s.speed
        if s.baked:
            s.baked -= 1; s.flash -= 1; s.x += s.vx; s.y += s.vy; s.vx *= .97; s.vy *= .9; s.glow_ = max(0, s.glow_ - .03)
            if s.baked == 0: s.baked = 0; s.frozen = None; s.clay = 0; s.wet = 0; sherds(s.c, s.x, s.y, 6, 5, s.L, 0, 360, 12, 0)
            return
        super().tick()
    def slap(s, n=1, way=1, push=.8): s.clay = min(3, s.clay + n); s.hit(push * way, 0, 0, 12, scrap=False); s.flash = 0
    def bake(s): s.frozen = Cell(dict(super().cell().px), False); s.baked = 46 + 34 * s.clay if s.clay > 1 else 30; s.glow_ = 1.2; s.vx = s.vy = 0; s.stunned = 0; HITS.append((len(s.c.sc.frames), 'big' if s.big else 'small', s.c.foes.index(s))); [s.c.puff(s.x + i * 5 - 5, s.y, s.high + 4, 4, 'suuw', 14, vu=1, wait=6 + i) for i in range(3)]
    def crack(s, way=0, n=8, reach=30, deal=True, fire=True, m=11):       # the pot goes: sherds cut whoever stands near
        if s.hidden: return
        s.flash = 0; s.cracks = 2; s.glow_ = 0; HITS.append((len(s.c.sc.frames), 'big' if s.big else 'small', s.c.foes.index(s))); L = s.L; splat(s.c, s.x, s.y, s.high, L, 1.25 if m > 8 else .8, z=3); clod(s.c, s.x, s.y, 9, L, 70)
        if s.big: s.baked = 0; s.frozen = None; s.clay = 0; s.wet = 0; s.cracks = 0; sherds(s.c, s.x, s.y, 10, n, L, way, 360, reach, deal, s); return
        shatter(s.c, s, m, 1.9, None, 2, 34, 3, way * .6); sherds(s.c, s.x, s.y, 9, n, L, 0, 360, reach, deal, s)
        if L == 3 and fire: fireball(s.c, s.x, s.y, 1.0)
    def draw(s, sc):
        super().draw(sc)
        if s.hidden or s.wet < .4: return
        w = (7 if s.big else 5) + 1.9 * s.wet; T = 'sou' if s.baked else 'ouw'; px = {}      # clods round his feet, each its own hump, none in a row
        for i in range(5): u = (i - 2) / 2; r = (1.3 + .55 * s.wet) * (.7 + .6 * noise2(i, 5, s.seed)); X, Y = u * w, (1 - abs(u)) * 1.6 + noise2(i, 8, s.seed) * 1.4; px.update({(x, y): T[0] if (x - X) + (y - Y) * 1.4 < -r * .75 else T[1] if (x - X) + (y - Y) < r * .5 else T[2] for x in range(math.floor(X - r * 1.5), math.ceil(X + r * 1.5) + 1) for y in range(math.floor(Y - r), math.ceil(Y + .8) + 1) if ((x - X) / 1.45) ** 2 + (y - Y) ** 2 < r * r})
        px and sc.put(Cell(ink(px), True), s.x, s.y + 2, lift=1, shadow=False, z=.4)
SH = [((0, 0), (1, 0), (2, 0), (0, 1), (1, 1), (0, 2)), ((0, 0), (1, 0), (2, 0), (3, 0), (1, 1), (2, 1)), ((0, 0), (1, 0), (1, 1), (2, 1), (2, 2), (1, 2)), ((0, 0), (1, 0), (2, 0), (0, 1), (1, 1), (2, 1), (3, 1), (1, 2))]
def sherds(c, x, y, up, n, L, way=0, wide=360, reach=30, deal=1, own=None, v=5.2, big=False, on=None):
    """pieces of pot on their way, each with a tail; whom one touches is cut. way 0 right, degrees down the view; on(foe) what a touch does"""
    t0 = c.t; B = []; done = set()
    for i in range(n): a = math.radians(way + (i + .5) / n * wide - wide / 2 + random.uniform(-7, 7)); B.append([x, y, math.cos(a), math.sin(a) * .6, reach * random.uniform(.85, 1.1), i])
    def d(sc, t):
        k = t - t0; u = 1 - (1 - min(1, k * v / max(1, reach) / 1.6)) ** 2
        for x0, y0, a, b, r, i in B:
            if k > 26 + i % 5 * 3: continue
            g = r * u; fly = u < 1; h = up * (1 - u ** 2) + (5 * math.sin(math.pi * u) if fly else 0); q = SH[(i + (k // 2 if fly else 0)) % 4]; T = ('oou', 'sou', 'Won')[L - 1]; px = {}
            for (p, w) in q: [px.__setitem__((p * m + j - m, w * m + l - m), T[0] if p + w == 0 else T[1] if w < 1 else T[2]) for m in ((2 if big else 1),) for j in range(m) for l in range(m)]
            X, Y = x0 + a * g, y0 + b * g; sc.put(Cell(ink(px), True), X, Y, lift=h, shadow=not fly, z=2)
            if fly and k: sc.put(Cell({(-math.floor(a * j + .5), -math.floor(b * j + .5) + (j % 5 == 0)): 'sou'[min(2, j // 4)] if L > 1 else 'uuw'[min(2, j // 4)] for j in range(2, round(3 + 9 * (1 - u)))}, True), X, Y, lift=h, shadow=False, z=1)
            if deal and fly:
                for f in c.foes:
                    if f is not own and not f.hidden and id(f) not in done and abs(f.x - X) < f.w * 1.1 and abs(f.y - Y) < 9:
                        done.add(id(f)); (on or cut)(f, 1 if a > 0 else -1)
    c.each.append(d)
def cut(f, way):                                    # a sherd lands
    if f.hp <= 1 and not f.big: f.flash = 0; f.wreck(1.8, 10, way * .8); HITS.append((len(f.c.sc.frames), 'small', f.c.foes.index(f))); return
    f.hp -= 1; f.hit(2.4 * way, 0, 2, 20, cut=-30 * way)
def flames(wide, high, wear, k, seed):              # a few fat tongues out of one bed, each leans and thins to a tip; worn from below as it goes out
    px = {}; T = [((i - 2) / 2.3 * wide, wide * (.42 + .25 * noise2(i, 1, seed)), high * (1 - .5 * abs(i - 2 + .6 * (noise2(3, 3, seed) - .5)) / 2) * (.75 + .35 * noise2(i, k // 2, seed))) for i in range(5)]
    for x in range(-math.ceil(wide * 1.6), math.ceil(wide * 1.6) + 1):
        for y in range(-4, math.ceil(high * 1.1) + 1):
            m = 9
            for X, w, h in T:
                if y < h: q = max(0, y) / h; m = min(m, abs(x - X - 5 * q * q * math.sin(k * .5 + X)) / (w * (1 - q) ** .8 * (1 - max(0, -y) / 6) + .1))
            m += (soft(x, y - k * 2.5, seed) - .5) * .5
            if m < 1 and y > wear * high * .9 * (.5 + soft(x, 2, seed)) - 5: v = m * .62 + max(0, y) / high * .5 + wear * .5; px[x, -y] = 'W' if v < .3 else 's' if v < .55 else 'o' if v < .85 else 'r'
    return px
def fireball(c, x, y, size=1.0, up=6, life=11, z=3):     # the fire that was shut in: it leaps out as tongues, leans, and is torn off from below
    t0 = c.t; seed = random.randrange(99); burnt(c, x, y + 1, 12 * size); c.lit(x, y, 30 * size, 4); c.burst('ember', x, y, up, round(12 * size), 2.8, lift=2.4, life=26)
    def d(sc, t):
        k = t - t0
        if k > life: return
        px = flames(15 * size * min(1, (k + 2) / 4), 30 * size * min(1, (k + 1.4) / 4), max(0, k - 3) / (life - 3), k, seed)
        px and sc.put(Cell(ink(px) if k < 9 else px, True), x, y + 4, shadow=False, z=z)
    c.each.append(d)
def breath(c, me, n, reach, wide, hot=1, low=5):
    """out of his jaws for n frames: born at the teeth, leans to the ground, licked into tongues at its rim, and torn off from the teeth on. hot 1 orange 2 sand 3 snow"""
    t0 = c.t; T = {1: 'ssoor', 2: 'Wssor', 3: 'WWsso'}[hot]
    def d(sc, t):
        k = t - t0; head = reach * EASE['out'](min(1, (k + 1) / 6)); tail = reach * max(0, (k - n) / 7)
        if tail >= reach: return
        jx, jy, ju = me.at('jaws'); px = {}
        for a in range(math.floor(tail), math.ceil(head) + 1):
            q = a / reach; mid = ju + (low - ju) * min(1, q * 1.35) ** .8; h = 1.6 + wide * q ** .75 * (1 if a < head * .72 else max(.1, 1 - ((a - head * .72) / (head * .3 + 1)) ** 2))
            for b in range(-math.ceil(h * 1.5), math.ceil(h * 1.4) + 1):
                j = abs(b) / h * (.75 if b > 0 else 1) + (.6 * soft(a * .5 - t * 2.6, b * 1.1 + 20 - a * .25, 7) + .4 * soft(a * 1.1 - t * 4, b * 1.9 + 9, 3) - .5) * (.6 + 1.7 * q)
                if j < 1 and mid + b > -3 and (k <= n or soft(a, b + t, 3) > (k - n) / 9): px[me.f * a, -b] = (T[min(4, max(0, int((j * .75 + q * .45) * 4)))], mid)
        o = {(x, y - math.floor(m + .5)): v for (x, y), (v, m) in px.items()}; o and sc.put(Cell(ink(o), True), jx + me.f, me.y, shadow=False, z=-9)
        if k < n and k % 3 == 0: c.rise_('ember', jx + me.f * reach * .7, me.y, 6, 1, 8, .7, 20)
    c.each.append(d)
# --- his deeds
RISE = dict(hip=(-1, 2), chest=(-3, -4), head=(-2, -5), hot=1.3, wing=.35, tail=-.2)
def reach_(me, k): return me.x + me.f * k
def slap(me, L, which='fn', foes=None, n=1, way=3, say=None):
    """one paw: drawn back over his shoulder, the weight goes with it, down on them; clay stays where it lands"""
    other = 'ff' if which == 'fn' else 'fn'; strip.tap('light'); say and strip.say(say); up = {which: (-3, 13), 'hip': (-1, 2), 'chest': (-3, -1), 'head': (-3, -3), 'hot': 1, 'wing': .3, 'tail': .3}; hit = {which: (14, 5), other: (-2, 0), 'hip': (2, 0), 'chest': (4, 2), 'head': (2, 3), 'hot': 1.5, 'wing': -.4, 'tail': .5}
    yield from me.play(Key(up, 6, how='both'), me.smear_on, Key(hit, 2, way, 'line')); land_(me, L, which, foes, n); yield from me.play(Key({**hit, which: (12, 0), 'chest': (4, 4)}, 3)); me.smear_off(); yield from me.play(Key({}, 5, -way * .4, 'both'))
def land_(me, L, which, foes, n):
    c = me.c; q = me.spot('near' if which == 'fn' else 'far'); x = me.x + me.f * (q[0] + 7); F = foes if foes is not None else ahead(c, 28); up = max(5, -q[1] + 3); splat(c, x, me.y, up, L, .7 + .15 * n, 20 if me.f > 0 else 160, 250); clod(c, x + 2 * me.f, me.y + 2, 6 + 2 * n, L, 70)
    for f in F: (f.hit(2.6 * me.f, 0, 1.5, 16, cut=60 * me.f) if getattr(me, 'mode', 'a') != 'a' else f.crack(me.f) if f.baked and L == 1 else shove(c, f, me.f, L) if f.baked else f.slap(n, me.f))
    F and setattr(c, 'stop', 2)
    MODE.get(getattr(me, 'mode', 'a'), lambda *a: 0)(me, L, F, x)
def shove(c, f, way, L):                            # a slap on a pot: it slides, and bursts on whom it meets
    f.vx = 5.2 * way; f.vy = 0; HITS.append((len(c.sc.frames), 'big' if f.big else 'small', c.foes.index(f))); t0 = c.t
    def g():
        for i in range(26):
            c.dust(f.x - 7 * way, f.y + 2, 4, -way) if i % 3 == 0 else None
            for o in c.foes:
                if o is not f and not o.hidden and abs(o.x - f.x) < 17 and abs(o.y - f.y) < 10: f.crack(way, 9, 30, own_first(o)); o.big or cut(o, way); c.stop = 2; return
            if f.hidden or f.x > W - 6 or f.x < 6 or abs(f.vx) < .3: break
            yield
    c.go(g())
def own_first(o): return 1
def both(me, L, foes=None, way=3, say=None, key=True, n=1):
    key and strip.tap('light'); say and strip.say(say)
    yield from me.play(Key(dict(RISE, fn=(2, 14), ff=(1, 13), wing=.7), 7, -1, 'both'), Key(dict(RISE, fn=(3, 15), ff=(2, 14), wing=.8), 2), me.smear_on, Key(dict(fn=(13, 3), ff=(9, 3), hip=(2, -1), chest=(4, 4), head=(3, 5), hot=1.8, wing=-.5, tail=.8), 2, way, 'line')); land_(me, L, 'fn', foes, n); me.c.thud(me.x + me.f * 20, me.y, .5)
    yield from me.play(Key(dict(fn=(12, 0), ff=(8, 0), hip=(2, 0), chest=(4, 5), head=(3, 6), hot=1.5, wing=-.3, tail=.2), 4)); me.smear_off(); yield from me.play(Key({}, 7, -way * .4, 'both'))
def exhale(me, L, foes, say=None, reach=54, wide=9, n=12):
    """the short breath: who wears clay stands stiff"""
    strip.tap('heavy'); say and strip.say(say); yield from me.play(Key(dict(hip=(-1, 1), chest=(-3, -2), head=(-4, -5), hot=2, wing=.5, tail=.2), 8, -1, 'both')); breath(me.c, me, n, reach, wide, min(3, L)); yield from me.play(Key(dict(chest=(2, 2), head=(4, 1), grin=1, hot=2, wing=-.2), 3, 1))
    for f in foes: f.clay and f.bake()
    burnt(me.c, me.x + me.f * 44, me.y + 3, 15, life=70); yield from me.play(Key(dict(chest=(2, 3), head=(5, 2), grin=1, hot=2, wing=-.2), n - 4), Key({}, 8, how='both'))
def smash(me, L, f, say=None, way=3):
    """he rears over the pot and comes down on it with all he weighs"""
    strip.tap('heavy'); say and strip.say(say); yield from me.play(Key(dict(RISE, hip=(-2, 3), chest=(-4, -6), fn=(3, 17), ff=(2, 16), wing=1), 8, -2, 'both'), Key(dict(RISE, hip=(-2, 3), chest=(-4, -7), fn=(4, 18), ff=(3, 17), wing=1, flap=-2), 3), me.smear_on, Key(dict(fn=(14, 0), ff=(10, 0), hip=(2, -2), chest=(5, 5), head=(4, 7), hot=2, wing=-.6, tail=1, grin=1), 2, way + 2, 'line'))
    f and f.crack(me.f, 9 + L, 34); me.c.thud(me.x + me.f * 22, me.y, 1); me.c.stop = 3; yield from me.play(Key(dict(fn=(14, 0), ff=(10, 0), hip=(2, -1), chest=(5, 6), head=(4, 8), hot=2, wing=-.5, tail=.6), 5)); me.smear_off(); yield from me.play(Key({}, 9, -way * .4, 'both'))
def knead(me, L, f, say=None):
    """a paw stays on him and works it in, a layer a stroke"""
    strip.press('light'); say and strip.say(say); yield from me.play(Key(dict(fn=(-2, 13), hip=(-1, 2), chest=(-3, -2), head=(-3, -3), hot=1), 6, how='both'), Key(dict(fn=(12, 7), chest=(4, 3), head=(2, 3), hot=1.5, tail=.4), 2, 5, 'line')); f.held_ = True; land_(me, L, 'fn', [f], 1)
    for i in range(2):
        yield from me.play(Key(dict(fn=(9, 9), chest=(1, 1), head=(0, 1), hot=1), 5, how='both'), Key(dict(fn=(13, 4), ff=(2, 0), chest=(5, 5), head=(3, 6), hot=1.8, wing=.3 - .6 * (i % 2), swing=2), 5, how='into')); land_(me, L, 'fn', [f], 1); f.stunned = 16
    strip.let('light'); yield from me.play(Key({}, 9, -2, 'both')); f.held_ = False
def kiln(me, L, foes, n, say=None, end=None, step=14, reach=None):
    """the breath held: wider and whiter each stage; let go when it is full and all of it cracks at once"""
    strip.press('heavy', n); say and strip.say(say); far = reach or 62 + 12 * n; yield from me.play(Key(dict(hip=(-2, 3), chest=(-4, -2), head=(-5, -6), hot=2, wing=1, tail=.3), 10, -2, 'both'), Key(dict(chest=(2, 3), head=(4, 2), grin=1, hot=2, wing=.2), 3, 2)); burnt(me.c, me.x + me.f * 50, me.y + 3, 14 + 8 * n, life=100)
    for i in range(n):
        breath(me.c, me, step - 1, far * (.66 + .34 * i / max(1, n - 1)), 7 + 4.2 * i, min(3, i + 1 + (L > 1))); strip.stage(i + 1)
        for f in foes: f.clay and not f.hidden and (setattr(f, 'glow_', .5 + .5 * i), f.baked or f.bake(), setattr(f, 'baked', 120), setattr(f, 'cracks', .5 * i + .3))
        me.tremble = i; yield from me.play(*[Key(dict(chest=(2, 3 + j % 2), head=(4 + j % 2, 2 + i), grin=1, hot=2, wing=.2 + .25 * i + .12 * (j % 2), hip=(0, i), tail=.2 * i), 4) for j in range(step // 4)])
    me.tremble = 0; strip.let('heavy'); end and strip.say(end); yield from me.play(Key(dict(chest=(4, 4), head=(7, 3), hot=2, wing=-.5), 2, 1, 'line')); L == 3 and setattr(me.c, 'flash', 1); me.c.stop = 2
    G = [f for f in foes if f.clay and not f.hidden]; G and L > 1 and fireball(me.c, sum(f.x for f in G) / len(G), sum(f.y for f in G) / len(G) - 2, (1.2, 1.6)[L - 2], 6, 15)
    for i, f in enumerate(sorted(G, key=lambda f: abs(f.x - me.x))): me.c.go(after(i * 2, (f.crack(0, 5, 26, fire=False, m=7) for _ in (0,))))
    me.c.jolt = 6; yield from me.play(Key(dict(chest=(3, 5), head=(5, 6), hot=1.6), 6), Key({}, 10, -1, 'both'))
MODE = {}
# --- b: the crust
def seats(me, p):
    K = red.K
    if me.dir in ('right', 'left'): t, n = p.trunk, p.neck; P = [(t[2][0] - 3, t[2][1] - 1), (t[0][0] + 1, t[0][1] - 1), (t[1][0] - 2, t[1][1] - 5), (n[1][0] - 3, n[1][1] - 1), (t[0][0] - 6, t[0][1] - 3)]
    else: x, y, _ = p.sh; P = [(-x - 1, y - 2), (x + 1, y - 2), (0, y + 7), (-x - 3, y + 6), (x + 3, y + 6)]
    return [(a * K[0], b * K[1]) for a, b in P]
def crust(me, px, p):                               # a plate: a sherd of earth as broad as his paw, pale lip, one crack; hot: his fire under it
    L = me.level
    for i, ((x, y), b) in enumerate(zip(seats(me, p), me.plates)):
        k = me.c.t - b['t']; g = min(1, .5 + k * .2); hot = b['hot']; w, h = 5.6 * g, 4.4 * g; m = {}; T = ('ouw', 'sou', 'ynk')[L - 1]; T = {1: 'sou', 2: 'sso', 3: 'Wso'}[min(3, math.ceil(hot))] if hot > .2 else T
        for a in range(-7, 8):
            for d in range(-6, 7):
                q = abs(a + d * .35) / w + abs(d) / h * .75 + (noise2((a + 9) // 2, (d + 9) // 2, i) - .5) * .25
                if q < 1: m[round(x) + a, round(y) + d] = T[0] if a + d * 1.6 < -h * .75 else T[1] if a + d < h * .55 else T[2]
        lay(px, m); r = (0, 1, 1, 2, 2); [px.__setitem__((round(x) - 1 + r[n + 1], round(y) + n), ('s' if L == 3 else 'k') if hot < .2 else 'W' if hot > 1 else 's') for n in range(-1, 3)]; L == 3 and hot < .2 and px.__setitem__((round(x) - 2, round(y) - 3), 'W')
def crusted(me): me.mode = 'b'; me.part('wing', lambda px, q, p: me.dir in ('right', 'left') and crust(me, px, p)); me.part('body', lambda px, q, p: me.dir in ('up', 'down') and crust(me, px, p))
MAX = {1: 3, 2: 4, 3: 5}
def gain(me, L, F, x):                              # what splashes back flies in a bow to its place on him and sticks
    if not F or len(me.plates) + getattr(me, 'due', 0) >= MAX[L]: return
    me.due = getattr(me, 'due', 0) + 1; c = me.c; t0 = c.t; y0 = me.y; i = len(me.plates) + me.due - 1
    def d(sc, t):
        k = (t - t0) / 8
        if k > 1: return
        q = me.world(seats(me, me.p)[i]); g = lerp(x, q[0], k); u = lerp(10, q[2], k) + 16 * math.sin(math.pi * k); sc.put(Cell(ink({(a, b): 'o' if a + b < 0 else 'u' for a in range(-2, 3) for b in range(-2, 2) if abs(a) + abs(b) < 4}), True), g, me.y + 1, lift=u, shadow=False, z=5)
    def g(): yield from wait(9); me.due -= 1; me.plates.append(dict(t=c.t, hot=0.)); q = me.world(seats(me, me.p)[i]); splat(c, q[0], me.y + 1, q[2], L, .5, z=3); me.jolt = 1
    c.each.append(d); c.go(g())
MODE['b'] = gain
JAB = lambda: kitcells('crab_jab', 33, 27)
def strikes(f, me, L):
    """his own blow, wind up and all; a plate takes it for the dragon and goes back into his face"""
    J = JAB() if not f.big else BANG('walk'); w = 1 if me.x > f.x else -1; f.held_ = True; f.dir = 'right' if w > 0 else 'left'; pic = lambda i: setattr(f, 'frozen', J[min(i, len(J) - 1)].flip() if w < 0 else J[min(i, len(J) - 1)])
    for i in range(9): pic(i // 5); f.x -= .7 * w; yield
    for i in range(3): pic(len(J) // 2); f.x += 5 * w; yield
    if f.hidden: return
    f.held_ = False; hot = [b for b in me.plates if b['hot'] > .2]
    if hot: hot[-1]['hot'] = 0.; me.struck(w, .6); me.flash = 0; back(me, L, f, w, 4)
    elif me.plates: me.plates.pop(); me.struck(w, .5); me.flash = 0; back(me, L, f, w, 5 + L)
    else: me.go_ = 1; me.struck(w, 1.4)
    yield from wait(4); f.frozen = None
def back(me, L, f, w, n): sherds(me.c, f.x + 12 * w, f.y, 12, n, L, 180 if w > 0 else 0, 90, 34, 1, None, on=lambda g, way: (g.hit(3.4 * -w, 0, 2, 22, cut=30), L == 3 and fireball(me.c, g.x, g.y, .6), setattr(g, 'hp', g.hp - 1), g.hp < 0 and not g.big and g.wreck())); splat(me.c, f.x + 12 * w, f.y + 1, 14, L, .9, 180 if w > 0 else 0, 200); me.c.stop = 2
def wallow(me, L, n, say=None):
    """he lets himself down into the earth and rolls his weight from side to side: a wave of it each way, a plate a turn, and who lies there lies under it"""
    strip.press('light'); say and strip.say(say); d0 = me.dir; me.dir = 'down'; yield from me.play(Key(dict(hip=(0, 2), chest=(0, 3), head=(0, 1), wing=.6), 4), Key(dict(hip=(0, 5), chest=(0, 8), head=(2, 4), wing=.9, hang=.4, hot=1), 4, how='into')); me.c.thud(me.x, me.y, .7); clod(me.c, me.x, me.y + 3, 20, L, 90)
    for i in range(n):
        w = -1 if i % 2 else 1; yield from me.play(Key(dict(hip=(0, 5), chest=(0, 7), head=(2, 3), sway=-2 * w, turn=-2 * w, wing=.5, hang=.5), 2, how='both'), Key(dict(hip=(0, 5), chest=(0, 9), head=(2, 5), sway=6 * w, turn=5 * w, rump=-4 * w, swing=4 * w, wing=1, flap=-3, hang=.5, hot=1.6), 3, how='into', side=0)); splat(me.c, me.x + 22 * w, me.y + 1, 4, L, 1.15, 50 if w > 0 else 130, 150)
        for f in me.c.foes:
            if not f.hidden and 0 < (f.x - me.x) * w < 46 and abs(f.y - me.y) < 14: f.hit(3 * w, 0, 2.4, 24, cut=90)
        me.c.stop = 1; gain(me, L, [1], me.x + 20 * w); L == 3 and gain(me, L, [1], me.x - 20 * w); yield from me.play(Key({**me.m, 'chest': (0, 8)}, 3))
    strip.let('light'); yield from me.play(Key(dict(chest=(0, 2)), 6, how='both')); me.dir = d0; yield from me.settle(5)
def shake(me, L, say=None, fire=False):
    """like a wet beast, and all he wears is off at once"""
    c = me.c; n = len(me.plates)
    if not fire: strip.tap('heavy'); say and strip.say(say)
    yield from me.play(Key(dict(hip=(-2, 4), chest=(-4, 5), head=(-5, 4), wing=-.6, tail=-.3, hot=1), 6, how='both'), *[Key(dict(hip=(1.5 * w, 1), chest=(3 * w, 1 + w), head=(-4 * w, 3 * w), wing=.3 + .5 * w, flap=4 * w, tail=.5 * w, swing=5 * w, mane=.5, hot=1.5), 2, how='both') for w in (1, -1, 1)]); P = [me.world(q) for q in seats(me, me.p)[:n]]; me.plates = []
    for i, (x, y, u) in enumerate(P): splat(c, x, y, u, L, .5, z=2)
    n and sherds(c, me.x, me.y, 14, n * 2 + 4, L, 8, 360, 44 + 6 * n, 1, None, 6, True, on=lambda f, way: (f.hit(3.8 * way, 0, 2.4, 24, cut=40 * way), setattr(f, 'hp', f.hp - 2), L == 3 and fireball(c, f.x, f.y, .7), f.hp < 0 and not f.big and f.wreck(2, 10, way))); c.stop = 3 if n else 0; c.jolt = 5
    if fire: fireball(c, me.x - 3, me.y - 6, 1.9, 8, 16, -9); me.tint = COAL; c.flash = 1
    yield from me.play(Key(dict(chest=(1, -1), head=(2, -3), grin=1, wing=1, flap=-3, tail=1, hot=2), 3), Key(dict(chest=(1, 0), head=(2, -2), grin=1, wing=.9, tail=.8, hot=2), 7)); me.tint = None; yield from me.settle(9)
def fired(me, L, n, say=None, end=None):
    """he bakes them on himself: a stage a glow, a plate that glows stands one blow more; full at 3 they go off"""
    strip.press('heavy', n); say and strip.say(say); yield from me.play(Key(dict(hip=(0, 3), chest=(-1, 5), head=(-3, 6), hot=2, wing=-.4, tail=-.2), 8, how='both'))
    for i in range(n):
        strip.stage(i + 1); [b.update(hot=float(i + 1)) for b in me.plates]; me.c.lit(me.x, me.y, 20 + 9 * i, 6); me.tremble = i > 1
        for j in range(12):
            j % 3 == 0 and me.c.rise_('ember', me.x - 4 * me.f, me.y + 1, 16, 1 + i, 14, .9, 20); j % 5 == 0 and me.c.puff(me.x + random.uniform(-16, 10), me.y, 24, 3 + i, 'suuw', 16, vu=.8); me.m = {**me.m, 'chest': (-1, 5 + (j // 4 % 2)), 'hot': 2, 'mane': .15 * i, 'wing': -.4 + .15 * i}; yield
    me.tremble = 0; strip.let('heavy'); end and strip.say(end)
    if n == 3 and L == 3: yield from shake(me, L, fire=True)
    else: yield from me.play(Key(dict(chest=(2, -1), head=(3, -3), grin=1, wing=.6, hot=2, tail=.5), 4), Key({}, 9, how='both'))
# --- c: the hill
class Hill:
    """earth heaped by hand: 1 to 3 sizes, stands in the way, spits what is breathed into it"""
    H, B = (0, 9, 15, 21), (0, 11, 15, 19)
    def __init__(s, c, x, y, L): s.c, s.x, s.y, s.L, s.size, s.now, s.hot, s.swell, s.gone, s.seed = c, x, y, L, 0, 0., 0., 0., False, random.randrange(99); s.run_ = None; c.each.append(s.draw); c.hills = getattr(c, 'hills', []) + [s]
    def grow(s, n=1): s.size = min(3, s.size + n); s.c.thud(s.x, s.y, .5)
    def top(s): i = min(2, int(s.now)); return lerp(s.H[i], s.H[i + 1], s.now - i) * (1 + .22 * s.swell)
    def draw(s, sc, t):
        s.now += (s.size - s.now) * .3
        if s.gone or s.now < .15: return
        i = min(2, int(s.now)); B = lerp(s.B[i], s.B[i + 1], s.now - i) * (1 + .1 * s.swell); H_ = s.top(); px = {}; L = s.L; T = ('oouw', 'soow', 'Wnnk')[L - 1]; shake = (t % 2) * (s.swell > .8)
        for x in range(-math.ceil(B) - 2, math.ceil(B) + 3):
            for y in range(-4, math.ceil(H_) + 1):
                q = max(0, y) / max(1, H_); step_ = (soft(x * .5 + 9, y * .9, s.seed) - .5) * 3.4; w = 3.2 + (B - 3.2) * max(0, 1 - q) ** (1.5 - .5 * s.swell) + step_
                if y < 0 and abs(x) > B * (1 - (y / 4.5) ** 2) ** .5: continue
                if abs(x) > w or y > H_ - 1.5 and abs(x) < 2.4: continue
                v = x / max(3, w) + (soft(x, y, s.seed + 1) - .5) * .7; c_ = T[0] if v < -.62 else T[1] if v < -.05 else T[2] if v < .6 else T[3]
                if L == 2 and (y + int(2 * soft(x, 1, 4))) % 5 == 0 and y > 0: c_ = 'u'
                if L == 3 and y < H_ * .3 + 2.5 * noise2(x // 2, 2, s.seed): c_ = 'o' if v < 0 else 'u'
                crack = abs(soft(x * .8 + s.seed, y * .55, 7) - .5) < .02 + .055 * max(s.hot, s.swell) + .02 * (L == 3)
                if crack and y < H_ - 2: c_ = ('W' if s.swell > .7 else 's') if s.hot > .25 or s.swell else 's' if L == 3 else 'w'
                if y > H_ - 3.5 and abs(x) < 3 and s.hot > .1: c_ = 's' if s.hot > .5 else 'o'
                px[x, -y] = c_
        sc.flat(Cell({(x, y): 'g' for x in range(-math.ceil(B) - 3, math.ceil(B) + 6) for y in range(-2, 6) if (x / (B + 4)) ** 2 + (y / 5) ** 2 < 1}), s.x, s.y); sc.put(Cell(ink(px), True), s.x + shake, s.y, shadow=False, z=0); s.hot = max(0, s.hot - .012)
        if s.hot > .3 and t % 4 == 0: s.c.puff(s.x + random.uniform(-1, 1), s.y, H_ + 2, 3.4, 'souwn', 20, vu=.9, z=2); s.c.rise_('ember', s.x, s.y, H_, 1, 2, 1, 18)
    def spit(s, spots, gap=3):
        s.hot = 1.; s.size = max(0, s.size - 1)
        for i, (dx, dy) in enumerate(spots): lob(s.c, s.x, s.y, s.top() + 2, s.x + dx, s.y + dy, s.L, i * gap)
        s.c.puff(s.x, s.y, s.top() + 4, 8, 'Wsoun', 16, vu=1.4); s.c.jolt = 3
    def blow(s):
        c = s.c; h = s.top(); s.gone = True; fireball(c, s.x, s.y - 2, 1.5 + .25 * s.L, 8, 17); sherds(c, s.x, s.y, h, 9 + 2 * s.L, s.L, 0, 360, 48, 1, None, 6, True, on=blown); clod(c, s.x, s.y, 17, s.L, 90); c.jolt = 7; c.stop = 3; c.flash = 1 if s.L == 3 else 0
        for i in range(8): c.puff(s.x + random.uniform(-14, 14), s.y, h + 8 + random.uniform(0, 12), 8, 'souwn', 34, vx=random.uniform(-1, 1), vu=1, wait=6 + i)
        for f in c.foes:
            if not f.hidden and abs(f.x - s.x) < 36 and abs(f.y - s.y) < 18: f.hp -= 2; blown(f, 1 if f.x > s.x else -1)
def blown(f, way): f.hp -= 1; f.hit(4.2 * way, 0, 3, 26, cut=30); f.hp <= 0 and not f.big and f.wreck(2.2, 11, way)
def lob(c, x0, y0, u0, x1, y1, L, wait_=0, n=24):  # a hot lump: its shadow lies where it will come down, before it does
    t0 = c.t + wait_
    def d(sc, t):
        k = (t - t0) / n
        if k < 0 or k > 1: return
        r = 3 + 4.5 * k; sc.flat(Cell({(a, b): 'n' if (a / r) ** 2 + (b / (r * .45)) ** 2 < .5 else 'g' for a in range(-9, 10) for b in range(-4, 5) if (a / r) ** 2 + (b / (r * .45)) ** 2 + (soft(a, b, 3) - .5) * .5 < 1}), x1, y1)
        x, y, u = lerp(x0, x1, k), lerp(y0, y1, k), u0 * (1 - k) + 46 * 4 * k * (1 - k); vx, vu = (x1 - x0) / n, (46 * 4 * (1 - 2 * k) - u0) / n; m = math.hypot(vx, vu) or 1; px = {}
        for i in range(12):
            w = 3.2 * (1 - i / 12) * (.6 + .8 * noise2(i, t // 2)); [px.__setitem__((round(-vx / m * i * 1.5 + a * abs(vu) / m), round(vu / m * i * 1.5 + a * vx / m)), 'sosr'[i // 4] if i < 8 else 'r') for a in range(-round(w), round(w) + 1)]
        px.update({(a, b): 'W' if a + b < -1 else 's' if a + b < 2 else 'o' for a in range(-3, 4) for b in range(-3, 4) if a * a + b * b < 9.5 + 3 * noise2(a, b, t // 3)}); sc.put(Cell(ink(px), True), x, y, lift=u, shadow=False, z=5)
    def g():
        yield from wait(wait_ + n); splat(c, x1, y1, 3, L, .95, 90, 240); fireball(c, x1, y1, .62, 4, 9); clod(c, x1, y1, 7, L, 60); c.jolt = 3
        for f in near(c, x1, y1, 15, 10): blown(f, 1 if f.x >= x1 else -1)
    c.each.append(d); c.go(g())
def gutter(c, h, L, long, life=70):                # what he dug from its foot: a black bed first, then fire down it, lumps of crust on it; it cools from its end
    st = dict(dug=0., t=None); y = lambda x: h.y + 2 + 2.2 * math.sin(x * .09 + h.seed); done = set()
    def d(sc, t):
        k = 0 if st['t'] is None else t - st['t']; run = 0 if st['t'] is None else min(long, k * 3.4); out = max(0, k - life) / 24
        if out > 1: return
        px = {}
        for a in range(0, math.ceil(st['dug'])):
            w = 2.6 + 1.1 * noise2(a // 3, 0, 4)
            for b in range(-5, 6):
                if abs(b) < w + 1.2: v = 'w' if b < -w else 'o' if b > w and a < run and out < .5 else 'u' if b > w else 'k'; v = v if not (a < run and abs(b) <= w - .3) or soft(a, b, 3) < out else ('u' if soft(a - k * .7, b * 1.4, 2) > .62 else 'W' if abs(b) < 1 and L == 3 else 's' if abs(b) < 1.4 else 'o'); px[a, round(y(h.x + a) - h.y) + b] = v if soft(a, b, 9) > out - .3 else 'g'
        sc.flat(Cell(px, True), h.x + 8, h.y)
        if run and k < life:
            t % 3 == 0 and c.rise_('ember', h.x + 8 + random.uniform(0, run), y(h.x), 2, 1, 2, .8, 18)
            for f in c.foes:
                if not f.hidden and id(f) not in done and 0 < f.x - h.x - 8 < run and abs(f.y - h.y - 2) < 9: done.add(id(f)); fireball(c, f.x, f.y + 1, .8, 3, 12); blown(f, 1)
    c.each.append(d); return st
_enter = enter
def enter(c, *F, n=24):
    for f in F: f.hidden = False; f.grip = None
    yield from _enter(c, *F, n=n)
