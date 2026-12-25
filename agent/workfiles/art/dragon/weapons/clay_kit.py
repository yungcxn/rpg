# clay_kit.py: wet, baked and glazed clay: his forepaws, splashes, the foe who wears it, sherds, breath, plates, the hill
import numpy as np
from arena import *
from red import lay, mass, poly, crv, islands
from clay_fire import burn, clump, rag, vn
def soft_(f): return not f.big or getattr(f, 'breaks', 0)      # whom a blow may break: small ones, and a big one at its end
def fade(c, t, life, t0): return min(life - (t - t0), getattr(c, 'over', 9999) + 22 - t)      # frames a mark has left: all of them are gone when the clip begins again
def burnt(c, x, y, rx, ry=None, life=90):           # soot as in arena, but it goes with the clip
    ry = ry or rx * .4; seed = random.randrange(99); t0 = c.t; px = {(a, b): m for a in range(-round(rx) - 3, round(rx) + 4) for b in range(-round(ry) - 2, round(ry) + 3) for m in (math.hypot(a / rx, b / ry) + (soft(a, b, seed) - .5) * .6,) if m < 1}
    def d(sc, t): k = fade(c, t, life, t0); k > 0 and sc.flat(Cell({q: 'n' if m < .5 else 'w' if m < .8 else 'g' for q, m in px.items() if k > 24 or noise2(*q, seed) < k / 24}), x, y)
    c.each.append(d)
def gleam(c, x, y, r, n=4):                          # the grass answers his fire on one side only, torn by the tufts
    t0 = c.t; seed = random.randrange(99); c.each.append(lambda sc, t: t - t0 < n and sc.flat(Cell({(a, b): 's' for a in range(-round(r), round(r) + 1) for b in range(-round(r * .3), round(r * .3) + 1) if math.hypot(a, b * 3.2) < r * (1.1 - (t - t0) / n * .5) * (.45 + soft(a, b * 2, seed)) and noise2(a // 2, b, seed) > .55}, True), x, y))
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
                u = (g % 360) / 360 * 11 * max(.6, size ** .5); i = math.floor(u); f = abs(u - i - .5) * 2; long = .2 + .9 * noise2(i % 97, 1, seed) ** 1.6; r = math.hypot(a, b * 1.1) / R; edge = long * (1 - .85 * f ** 1.1)
                if r > edge or r < (k - .5) * .15 * (.5 + soft(a, b, seed)) or soft(a * 1.3 + 7, b * 1.3, seed) < .2 + .05 * k: continue      # few long fingers, off its middle at once: closed it was a hand or a starfish
                px[a, b] = lit_ if k < 2 and r < .3 else lit_ if a + b < -.5 * R * long and r > edge - .2 else mid if r < edge * .72 else low if (a + b) > 0 else mid
        px and sc.put(Cell(ink(px) if k < 7 else px, True), x, y + 1, lift=up, shadow=False, z=z)
    c.each.append(d); K = dict(shape='chip', rest=26, glow=False); c.burst(('uuuw', 'soou', 'sonk')[L - 1], x, y, up, round(9 * size), 2.2 * size ** .5, -way, min(wide, 200) if wide < 360 else 360, lift=1.7, **K); L == 3 and c.burst('ember', x, y, up, round(7 * size), 2.6, -way, min(wide, 220) if wide < 360 else 360, lift=1.6, life=20)
def clod(c, x, y, r, L, life=80):
    life = round(life * .5)                 # his mark in the turf: 1 a wet flat smear with a spark, 2 dry earth cracked in plates, 3 a skin of glaze with a glowing rim that goes dark
    t0 = c.t; seed = random.randrange(99); P = {}
    for a in range(-round(r * 1.5) - 1, round(r * 1.5) + 2):
        for b in range(-round(r * .6) - 1, round(r * .6) + 2):
            m = math.hypot(a / (r * 1.35), b / (r * .5)) + (soft(a, b * 1.6, seed) - .5) * .7
            if m < 1: P[a, b] = m
    def d(sc, t):
        k = t - t0; rest = fade(c, t, life, t0)
        if rest <= 0: return
        px = {}
        for (a, b), m in P.items():
            if k < 3 and m > .4 + .3 * k or rest < 18 and noise2(a, b, seed) > rest / 18: continue
            crack = abs(soft(a + 60, b * 2, seed + 4) - .5) < .06
            px[a, b] = ('s' if k < 30 and noise2(a // 2, b, seed) > .93 else 'u' if m < .8 else 'w') if L == 1 else ('w' if crack else 'o' if m < .55 and b < 0 else 'u') if L == 2 else (('s' if k < 12 else 'o' if k < 34 else 'u') if crack or m > .86 else 'k' if m > .5 else 'n')
        sc.flat(Cell(px, True), x, y)
    c.each.append(d)
def film(c, g, n=480):                            # as in arena, but his breath is where it was on the first frame when it ends
    end = []
    def whole(): yield from g; c.over = c.t; [setattr(f, 'base', 2.6) for f in c.foes if hasattr(f, 'base')]; leave(c, 4.4); c.each.append(clearing(c)); P = getattr(c.me, 'plates', []); yield from homed(c.me); yield from emptied(c, max(0, 30 - (c.t - c.over))); yield from wait(max(0, c.over + 25 - c.t) if any(h.stump is not None for h in getattr(c, 'hills', [])) else 0); yield from shed(c, P); c.me.i = -9; yield from c.me.stand(3); end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=n); c.sc._close(); return c.sc.frames[:end[0] if end else n]
def clearing(c):                                    # what still lies goes, one after the other, and so does what comes down later
    seen = set()
    def d(sc, t):
        for i, p in enumerate(c.pieces): id(p) in seen or (seen.add(id(p)), setattr(p, 'rest', min(p.rest, p.lie + i % 7)))
    return d
def shed(c, P):                                    # what he still wears falls off him before the clip begins again
    while P: P.pop(); q = c.me.world(c.me.spot('belly')); c.burst('dirt', q[0], q[1], q[2], 5, 1.2, 0, 360, lift=1, shape='chip', rest=12, glow=False); yield from wait(3)
def homed(me):
    if abs(me.x - me.home[0]) > 24:
        if me.dir != ('left' if me.x > me.home[0] else 'right'): yield from me.turn('left' if me.x > me.home[0] else 'right')
        yield from me.go(me.home[0] - me.x, me.home[1] - me.y, run=True)
    if me.dir != 'right': yield from me.turn('right')
    dx, dy = me.home[0] - me.x, me.home[1] - me.y
    if abs(dx) + abs(dy) > 7: yield from me.go(dx - (3 if dx > 0 else -3 if dx < 0 else 0), dy, turn=False); dx, dy = me.home[0] - me.x, me.home[1] - me.y
    yield from me.play(Key(me.rest, 6, dx, 'both', dy)); me.x, me.y = me.home; me.calm = True
WETMAP = dict(o='w', s='u', u='w', n='w', b='w', r='w', y='u')     # wet: his shell and legs go to mud, his claws and eye stay his own steel
DRY = {1: dict(W='o', y='o', b='u', n='u', o='u', s='o', u='w', r='u'), 2: dict(W='s', y='o', b='u', n='u', o='o', s='s', u='u', r='o'), 3: dict(W='W', y='W', b='b', n='n', o='n', s='b', u='n', r='n')}
SMOULDER = dict(W='u', y='w', b='w', n='k', o='w', s='u', u='w', w='k', r='w')       # him seen against the fire
class Mud(Foe):
    """a foe that can wear clay: clay 0 to 3 is how high it has climbed him, baked stands stiff in the frame he was in; colours and a clod at his feet only, the same for every body"""
    def __init__(s, c, x, y, big=False, L=1, **k): super().__init__(c, x, y, big, **k); s.clay = 0; s.wet = 0.; s.baked = 0; s.frozen = None; s.cracks = 0.; s.L = L; s.base = s.speed; s.seed = random.randrange(99); s.glow_ = 0; s.coming = False; s.dark = -1
    def cell(s):
        q = s.frozen or super().cell(); top = -min(y for _, y in q.px); h = s.wet / 3 * (top + 3) * (.62 if s.big else 1); px = dict(q.px); t = s.c.t
        if h >= .5:
            for (x, y), v in q.px.items():
                e = h + (soft(x * 1.3, 3, s.seed) - .5) * 6 - 3 * (noise2(x // 2, 7, s.seed) > .72) + y
                if e < 0 or v == 'k' and not s.cracks: continue
                if s.baked:
                    c = DRY[s.L].get(v, v); m = abs(soft(x * .62 + s.seed, y * .8, 2) - .5)
                    if v != 'k' and m < .045 + .03 * s.cracks: c = 'k'
                    if v != 'k' and m < .024 + .024 * s.cracks + .02 * s.glow_ and soft(x, y * .7 - t * .05, 5) > .42 - .25 * s.cracks - .3 * s.glow_: c = 's' if s.glow_ > .55 or s.cracks > 1 else 'o' if s.L < 3 else 's'
                    if s.glow_ > .75 and c == 'u': c = 'o'
                else: c = 'u' if e < 1.3 else 's' if noise2(x // 2, y // 2, s.seed) > .93 else WETMAP.get(v, v)
                if s.baked and v != 'k' and c not in 'ks' and q.px.get((x - 1, y - 1), 'k') == 'k' and q.px.get((x, y - 1), 'k') == 'k': c = 'oWW'[s.L - 1]        # fired hard: a lit edge
                px[x, y] = 'k' if v == 'k' else c
            if not s.baked and s.clay >= 1:                              # it runs off his edge, one drop after the other
                for i in range(2):
                    k = (t + i * 13 + s.seed) % 26; X = round((-.5 + 1.1 * i + .3 * noise2(i, 4, s.seed)) * s.w); Y = round(-h * .55 + k * .45)
                    if k < 16 and Y < 1: px[X, Y] = 'w'; px[X, Y - 1] = 'u'
        if t < s.dark: px = {a: SMOULDER.get(v, v) for a, v in px.items()}
        return Cell(px, q.glow)
    def tick(s):
        s.wet += (s.clay - s.wet) * .35; s.speed = s.base * (1 - .28 * s.clay) if s.way is not None and not s.coming else s.speed
        if s.baked:
            s.baked -= 1; s.flash -= 1; s.x += s.vx; s.y += s.vy; s.vx *= .97; s.vy *= .9; s.glow_ = max(0, s.glow_ - .03)
            if s.baked == 0: s.baked = 0; s.frozen = None; s.clay = 0; s.wet = 0; sherds(s.c, s.x, s.y, 6, 5, s.L, 0, 360, 12, 0)
            return
        super().tick()
    def slap(s, n=1, way=1, push=.8): s.clay = min(3, s.clay + n); s.hit(push * way, 0, 0, 12, scrap=False); s.flash = 0
    def bake(s): s.frozen = Cell(dict(super().cell().px), False); s.baked = 46 + 34 * s.clay if s.clay > 1 else 30; s.glow_ = 1.2; s.vx = s.vy = 0; s.stunned = 0; HITS.append((len(s.c.sc.frames), 'big' if s.big else 'small', s.c.foes.index(s))); [rag(s.c, s.x + i * 8 - 4, s.y, s.high + 9 + 3 * i, 6, 20, .5, 'uuw', wait=14 + 5 * i) for i in range(2)]
    def crack(s, way=0, n=8, reach=30, deal=True, fire=True, m=5, kill=False, wide=360):       # the pot goes: sherds cut whoever stands near
        if s.hidden: return
        s.flash = 0; s.cracks = 2; s.glow_ = 0; HITS.append((len(s.c.sc.frames), 'big' if s.big else 'small', s.c.foes.index(s))); L = s.L; splat(s.c, s.x, s.y, s.high, L, 1.0, z=3); clod(s.c, s.x, s.y, 9, L, 70)
        if s.big: s.baked = 0; s.frozen = None; s.clay = 0; s.wet = 0; s.cracks = 0; sherds(s.c, s.x, s.y, 10, n, L, way, 360, reach, deal, s, kill=kill); getattr(s, 'breaks', 0) and s.wreck(2.2, 12, way); return
        shatter(s.c, s, m, 1.9, None, 2, 34, 3, way * .6); sherds(s.c, s.x, s.y, 9, n, L, 0, wide, reach, deal, s, kill=kill)
        if L == 3 and fire: fireball(s.c, s.x, s.y, 1.0)
    def split(s, late=5, *a, **k):                          # the blow runs up him: white cracks first, then he goes
        s.cracks = 1.7; s.glow_ = 1; s.baked = max(s.baked, 60); s.flash = 0; s.c.go(later(late, lambda: s.hidden or s.crack(*a, **k)))
    def draw(s, sc):
        super().draw(sc)
        if s.hidden or s.wet < .4: return
        n = round(1 + 1.8 * s.wet); R = random.Random(s.seed)              # torn clods about his feet: three sizes, grass between them, some behind him
        for i in range(n + 2):
            a = (R.random() * 1.0 + i * 2.4) % 6.283; r = (1.3, 2.7, 1.8, 1.2, 2.2)[i % 5] * (.75 + .13 * s.wet); X = math.cos(a) * (s.w + 1 + 4 * R.random()); Y = math.sin(a) * 3.6 + 1; T = ('ouw' if s.L < 3 else 'bnk') if s.baked else 'uuw'; px = {}
            for x in range(-5, 6):
                for y in range(-4, 3):
                    q = max(abs(x) / 1.5, abs(y) * 1.05, (abs(x) + abs(y)) / 1.7) / r + (noise2(x + 9, y + 9, i + s.seed) - .5) * .55
                    if q < 1: px[x, y] = T[0] if x + y * 1.5 < -r * .8 else T[1] if x + y < r * .3 else T[2]
            px and sc.put(Cell(ink(px), True), s.x + X, s.y + Y, lift=1, shadow=False, z=.4 if Y > 0 else -.4)
SH = [((0, 0), (1, 0), (2, 0), (0, 1), (1, 1), (0, 2)), ((0, 0), (1, 0), (2, 0), (3, 0), (1, 1), (2, 1)), ((0, 0), (1, 0), (1, 1), (2, 1), (2, 2), (1, 2)), ((0, 0), (1, 0), (2, 0), (0, 1), (1, 1), (2, 1), (3, 1), (1, 2))]
def sherds(c, x, y, up, n, L, way=0, wide=360, reach=30, deal=1, own=None, v=5.2, big=False, on=None, kill=False):
    """pieces of pot on their way: big ones and splinters, thrown in bunches with gaps; whom one touches is cut. way 0 right, degrees down the view; on(foe) what a touch does"""
    t0 = c.t; B = []; done = set()
    for i in range(n): a = math.radians(way + (i + .5) / n * wide - wide / 2 + random.uniform(-.42, .42) * wide / n * 1.9); size = (2, 1, 1)[i % 3] if big or i % 4 == 0 else 1; B.append([x, y, math.cos(a), math.sin(a) * .6, reach * random.uniform(.62, 1.15), i, size, random.randrange(3)])
    def d(sc, t):
        k = t - t0
        for x0, y0, a, b, r, i, m, late in B:
            u = 1 - (1 - min(1, max(0, k - late * .5) * v / max(1, reach) / 1.6)) ** 2
            if k > 17 + i % 5 * 3: continue
            g = r * u; fly = u < 1; h = up * (1 - u ** 2) + ((3 + i % 4 * 2) * math.sin(math.pi * u) if fly else 0); q = SH[(i + (k // 2 if fly else 0)) % 4]; q = q if m > 1 or i % 2 else q[:4]; T = (('uuw', 'ouw', 'bnk') if m > 1 else ('ouw', 'ouw', 'Wnk'))[L - 1]; px = {}
            for (p, w) in q: [px.__setitem__((p * m + j - m, w * m + l - m), T[0] if p + w == 0 else T[1] if w < 1 else T[2]) for j in range(m) for l in range(m)]
            X, Y = x0 + a * g, y0 + b * g; sc.put(Cell(ink(px), True), X, Y, lift=h, shadow=not fly, z=2)
            if fly and k and m > 1: sc.put(Cell({(-math.floor(a * j + .5), -math.floor(b * j + .5) + (j % 5 == 0)): 'sou'[min(2, j // 4)] if L > 1 else 'uuw'[min(2, j // 4)] for j in range(3, round(3 + 10 * (1 - u)))}, True), X, Y, lift=h, shadow=False, z=1)
            if deal and fly:
                for f in c.foes:
                    if f is not own and not f.hidden and not getattr(f, 'baked', 0) and id(f) not in done and abs(f.x - X) < f.w * 1.1 and abs(f.y - Y) < 9:
                        done.add(id(f)); f.hp = min(f.hp, 1) if kill and not f.big else f.hp; (on or cut)(f, 1 if a > 0 else -1)
    c.each.append(d)
def cut(f, way):                                    # a sherd lands
    if f.hp <= 1 and not f.big: f.flash = 0; f.wreck(1.8, 5, way * .8); HITS.append((len(f.c.sc.frames), 'small', f.c.foes.index(f))); return
    f.hp -= 1; f.hit(2.4 * way, 0, 2, 20, cut=-30 * way)
def fireball(c, x, y, size=1.0, up=6, life=13, z=3):     # the fire that was shut in: it leaps out as uneven tongues on a torn foot, and goes out one by one
    t0 = c.t; seed = random.randrange(99); burnt(c, x, y + 1, 12 * size, life=48); gleam(c, x + 8 * size, y + 2, 15 * size); c.burst('ember', x, y, up, round(12 * size), 2.8, lift=2.4, life=26); T = clump(10 * size, 30 * size, seed, 3 * size)
    def d(sc, t):
        k = t - t0
        if k <= life + 3: g = min(1, (k + 1.6) / 4); q = k / (life + 3); px = burn([(a * (.6 + .4 * g), b, h * g, w * 1.25 * size ** .5, l) for a, b, h, w, l in T], t, seed, 'Wsor' if q < .4 else 'sor', max(0, q - .3) / .7); px and sc.put(Cell(px, True), x, y + 3, shadow=False, z=z)
    c.each.append(d)
def breath(c, me, n, reach, wide, hot=1, low=3):
    """out of his jaws for n frames: ribbons of fire that part on the way, some low along the grass, some over whom they meet; each thins and tears to its own end. hot 1 orange 2 sand 3 snow"""
    t0 = c.t; T = {1: 'soorr', 2: 'Wsoor', 3: 'WWsoo'}[hot]; seed = random.randrange(40); R = [(.7, 20, 0, 1.), (1.02, 3, 0, 1.05), (.86, 13, 0, 1.1), (.93, 0, 0, .8), (.72, 8, 0, 1.1), (1.1, 9, 0, .7), (.56, 27, 0, .7)]
    def d(sc, t):
        k = t - t0; tail = reach * max(0, (k - n) / 7)
        if tail >= reach * 1.1: return
        jx, jy, ju = me.at('jaws'); a = np.arange(0, math.ceil(reach * 1.15)); b = np.arange(-4, 46); A, B = np.meshgrid(a, b); heat = np.full(A.shape, -1.); fore = np.zeros(A.shape, bool); N = vn((A - t * 5.2) / 6.5 + seed, (B + A * .15) / 3.2); M = vn((A - t * 6.5) / 3.1, B / 2.1 + seed)
        for i, (far, end, _, fat) in enumerate(R):
            L = reach * far * EASE['out'](min(1, (k + 1.5) / (4 + i * .5))) * (.9 + .16 * math.sin(t * .7 + i * 2)); v = A / max(1, L); w = np.clip(v, 0, 1); e = end * wide / 9; mid = ju + (low + .35 * e - ju) * np.minimum(1, w * 1.7) ** .9 + .65 * e * w ** 1.8 + 1.8 * w * np.sin(w * 7 - t * .9 + i * 1.9); h = 1.6 + wide * .6 * fat * np.minimum(1, w * 2.2) ** .8 * (1 - w) ** .55; D = np.abs(B - mid) / np.maximum(.3, h); ok = (v < 1) & (D < 1) & (N * .65 + M * .35 > .1 + .5 * w ** 1.7 * (.45 + D * .8)) & (A >= tail * (.8 + .5 * N)); q = np.where(ok, (1 - .5 * D) * (1.06 - .62 * w) + .35 * (M - .5) - .25 * (k > n), -1.); heat = np.maximum(heat, q); fore |= ok & (end < 3)
        at = np.argwhere(heat > -1); back, front = {}, {}
        for r, s in at: (front if fore[r, s] and B[r, s] < 7 else back)[me.f * int(A[r, s]), -int(B[r, s])] = T[max(0, min(4, int((1 - heat[r, s]) * 5)))]
        lone = lambda px, all_: {q: v for q, v in px.items() if sum((q[0] + i, q[1] + j) in all_ for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))) > 1}; both_ = {**back, **front}; back, front = lone(back, both_), lone(front, both_); back.update({(x, y + 1): 'w' for x, y in back if (x, y + 1) not in both_ and y > -5})
        back and sc.put(Cell(back, True), jx + me.f, me.y, shadow=False, z=-9); front and sc.put(Cell(front, True), jx + me.f, me.y + 3, shadow=False, z=6)
        if 2 < k < n + 2:
            for f in c.foes:
                if hasattr(f, 'dark') and not f.hidden and 0 < (f.x - jx) * me.f < reach and abs(f.y - me.y) < 14: f.dark = t + 2
        if k < n and k % 3 == 0: c.rise_('ember', jx + me.f * reach * .8, me.y, 10, 1, 8, .9, 20)
    c.each.append(d)
# --- his deeds
RISE = dict(hip=(-1, 2), chest=(-3, -4), head=(-2, -5), hot=1.3, wing=.35, tail=-.2)
def step_to(me, F, way): return max(-1, min(11, (F[0].x - me.x) * me.f - 31)) if F else way      # he goes after whom he strikes: the paw lands on him
def slap(me, L, which='fn', foes=None, n=1, way=3, say=None, kill=False):
    """one paw: drawn back over his shoulder, the weight goes with it, down on them; clay stays where it lands"""
    way = step_to(me, foes, way); other = 'ff' if which == 'fn' else 'fn'; strip.tap('light'); say and strip.say(say); up = {which: (-3, 13), 'hip': (-1, 2), 'chest': (-3, -1), 'head': (-3, -3), 'hot': 1, 'wing': .3, 'tail': .3}; hit = {which: (14, 5), other: (-2, 0), 'hip': (2, 0), 'chest': (4, 2), 'head': (2, 3), 'hot': 1.5, 'wing': -.4, 'tail': .5}
    yield from me.play(Key(up, 6, how='both'), me.smear_on, Key(hit, 2, way, 'line')); land_(me, L, which, foes, n); kill and [f.wreck(1.7, 5, me.f) for f in foes]; yield from me.play(Key({**hit, which: (12, 0), 'chest': (4, 4)}, 3)); me.smear_off(); yield from me.play(Key({}, 5, 0, 'both'))
def land_(me, L, which, foes, n):
    c = me.c; q = me.spot('near' if which == 'fn' else 'far'); x = me.x + me.f * (q[0] + 7); F = foes if foes is not None else ahead(c, 28); up = max(5, -q[1] + 3); splat(c, x, me.y, up, L, .7 + .15 * n, 20 if me.f > 0 else 160, 250); clod(c, x + 2 * me.f, me.y + 2, 6 + 2 * n, L, 70)
    for f in F: (f.hit(1.3 * me.f, 0, .9, 16, cut=60 * me.f) if getattr(me, 'mode', 'a') != 'a' else f.crack(me.f) if f.baked and L == 1 else shove(c, f, me.f, L) if f.baked else f.slap(n, me.f))
    F and setattr(c, 'stop', 2)
    MODE.get(getattr(me, 'mode', 'a'), lambda *a: 0)(me, L, F, x)
def shove(c, f, way, L):                            # a slap on a pot: it slides, and bursts on whom it meets
    f.vx = 5.2 * way; f.vy = 0; HITS.append((len(c.sc.frames), 'big' if f.big else 'small', c.foes.index(f))); t0 = c.t
    def g():
        for i in range(26):
            c.dust(f.x - 7 * way, f.y + 2, 4, -way) if i % 3 == 0 else None
            for o in c.foes:
                if o is not f and not o.hidden and abs(o.x - f.x) < 17 and abs(o.y - f.y) < 10: o.hp = min(o.hp, 1); f.crack(way, 11, 44, True, kill=True) if L < 3 else f.crack(way, 9, 30, False); o.big or L == 3 or cut(o, way); c.stop = 2; return
            if f.hidden or f.x > W - 6 or f.x < 6 or abs(f.vx) < .3: break
            yield
    c.go(g())
def both(me, L, foes=None, way=3, say=None, key=True, n=1):
    way = step_to(me, foes, way); key and strip.tap('light'); say and strip.say(say)
    yield from me.play(Key(dict(RISE, fn=(2, 14), ff=(1, 13), wing=.7), 7, -1, 'both'), Key(dict(RISE, fn=(3, 15), ff=(2, 14), wing=.8), 2), me.smear_on, Key(dict(fn=(13, 3), ff=(9, 3), hip=(2, -1), chest=(4, 4), head=(3, 5), hot=1.8, wing=-.5, tail=.8), 2, way, 'line')); land_(me, L, 'fn', foes, n); me.c.thud(me.x + me.f * 20, me.y, .5)
    yield from me.play(Key(dict(fn=(12, 0), ff=(8, 0), hip=(2, 0), chest=(4, 5), head=(3, 6), hot=1.5, wing=-.3, tail=.2), 4)); me.smear_off(); yield from me.play(Key({}, 7, 0, 'both'))
def exhale(me, L, foes, say=None, reach=54, wide=9, n=12):
    """the short breath: who wears clay stands stiff"""
    strip.tap('heavy'); say and strip.say(say); yield from me.play(Key(dict(hip=(-1, 1), chest=(-3, -2), head=(-4, -5), hot=2, wing=.5, tail=.2), 8, -7, 'both')); breath(me.c, me, n, reach, wide, min(3, L)); yield from me.play(Key(dict(chest=(2, 2), head=(4, 1), grin=1, hot=2, wing=-.2), 3, 2))
    for f in foes: f.clay and f.bake()
    burnt(me.c, me.x + me.f * 44, me.y + 3, 15, life=70); yield from me.play(Key(dict(chest=(2, 3), head=(5, 2), grin=1, hot=2, wing=-.2), n - 4), Key({}, 8, how='both'))
def smash(me, L, f, say=None, way=3, **k):
    """he rears over the pot and comes down on it with all he weighs"""
    way = step_to(me, [f], way) - 2; strip.tap('heavy'); say and strip.say(say); yield from me.play(Key(dict(RISE, hip=(-2, 3), chest=(-4, -6), fn=(3, 17), ff=(2, 16), wing=1), 8, -2, 'both'), Key(dict(RISE, hip=(-2, 3), chest=(-4, -7), fn=(4, 18), ff=(3, 17), wing=1, flap=-2), 3), me.smear_on, Key(dict(fn=(14, 0), ff=(10, 0), hip=(2, -2), chest=(5, 5), head=(4, 7), hot=2, wing=-.6, tail=1, grin=1), 2, way + 2, 'line'))
    f.crack(me.f, **{**dict(n=9 + L, reach=40, kill=True), **k}); me.c.thud(me.x + me.f * 22, me.y, 1); me.c.stop = 3; yield from me.play(Key(dict(fn=(14, 0), ff=(10, 0), hip=(2, -1), chest=(5, 6), head=(4, 8), hot=2, wing=-.5, tail=.6), 5)); me.smear_off(); yield from me.play(Key({}, 9, -way * .4, 'both'))
def knead(me, L, f, say=None, end='press'):
    """a paw stays on him and works it in, a coat a stroke. end: press, he goes down under it; bake, at 3 the paw itself is hot"""
    way = step_to(me, [f], 5); strip.press('light'); say and strip.say(say); yield from me.play(Key(dict(fn=(-2, 13), hip=(-1, 2), chest=(-3, -2), head=(-3, -3), hot=1), 6, way * .4, how='both'), Key(dict(fn=(12, 7), chest=(4, 3), head=(2, 3), hot=1.5, tail=.4), 2, way * .6, 'line')); f.held_ = True; land_(me, L, 'fn', [f], 1)
    for i in range(2):
        yield from me.play(Key(dict(fn=(9, 9), chest=(1, 1), head=(0, 1), hot=1), 5, how='both'), Key(dict(fn=(13, 4), ff=(2, 0), chest=(5, 5), head=(3, 6), hot=1.8, wing=.3 - .6 * (i % 2), swing=2), 5, how='into')); land_(me, L, 'fn', [f], 1); f.vx = 0; f.stunned = 16
    strip.let('light')
    if end == 'bake': f.bake()
    else: f.wreck(1.5, 5, 0); clod(me.c, f.x, f.y, 11, L, 60); me.c.thud(f.x, f.y, .8); me.c.stop = 2
    yield from me.play(Key({}, 9, 0, 'both')); f.held_ = False
def rear(me, L, foes, high, say=None, end=None, step=11, way=5, **k):
    """held: he stands up over them, higher by the stage; let go he comes down with all he weighs, and every baked one cracks on the same blow"""
    strip.press('heavy', high); say and strip.say(say); c = me.c
    for i in range(high):
        up = Key(dict(RISE, hip=(-2 - i, 3), chest=(-3 - i, -5 - 2 * i), head=(-3, -5 - i), fn=(3, 13 + 3 * i), ff=(2, 12 + 3 * i), wing=.5 + .25 * i, flap=-1 * i, tail=-.2 - .2 * i, hot=1.2 + .4 * i), step - 3, -.6, 'both'); yield from me.play(up); strip.stage(i + 1); [setattr(f, 'cracks', .35 * (i + 1)) for f in foes if f.baked]; L == 3 and [c.rise_('ember', me.x + 14 * me.f, me.y + 1, 18 + 3 * i, 3, 9, .8, 18)]; me.tremble = i == 2; yield from me.play(Key(up.pose, 3 + 5 * (i == high - 1)))
    me.tremble = 0; strip.let('heavy'); end and strip.say(end); me.smear_on(); yield from me.play(Key(dict(fn=(14, 0), ff=(10, 0), hip=(2, -2), chest=(5, 5), head=(4, 7), hot=2, wing=-.6, tail=1, grin=1), 2, way + 2, 'line'))
    for f in foes: not f.hidden and f.baked and f.split(2, me.f, **{**dict(n=6, reach=34, kill=True, m=4, fire=False), **k})
    x = me.x + me.f * 26; c.thud(x, me.y, 1.4); c.thud(x + 20 * me.f, me.y, .9); clod(c, x + 4 * me.f, me.y + 2, 17, L, 70); L == 3 and (fireball(c, x + 14 * me.f, me.y - 3, 1.35, 6, 16, -2), setattr(c, 'flash', 1)); c.jolt = 6; c.stop = 3; yield from me.play(Key(dict(fn=(14, 0), ff=(10, 0), hip=(2, -1), chest=(5, 6), head=(4, 8), hot=2, wing=-.5, tail=.6, grin=1), 7)); me.smear_off(); yield from me.play(Key({}, 11, 0, 'both'))
def leap(c, a, K, n=8, crack=True):                             # level 3: the fire out of the broken one runs over to who still wears clay, one after the other
    while not a.hidden: yield
    x = a.x
    for f in sorted(K, key=lambda f: abs(f.x - x)):
        yield from wait(n)
        if not f.hidden and f.clay: f.bake(); f.baked = 300; yield from wait(n + 3); crack and f.split(5, 0, 6, 22, False)
def litter(c, x, y, w):                             # at 3 his sherds lie and burn; who walks into one goes up
    done = []; t0 = c.t + 12
    for i, (a, b) in enumerate(((-14, 1), (-3, 5), (8, -3), (17, 3))): c.go(later(12, flame_, c, x + a * w, y + b, (3, 4, 3, 2)[i], (9, 15, 11, 8)[i], 76))
    c.each.append(lambda sc, t: 0 < t - t0 < 70 and [done.append(f) or fireball(c, f.x, f.y + 1, .8) or f.wreck(1.8, 5, 0) or HITS.append((len(c.sc.frames), 'small', c.foes.index(f))) for f in c.foes if f not in done and not f.hidden and not f.big and abs(f.x - x) < 15 and abs(f.y - y) < 9])
def flame_(c, x, y, w, high, life):
    t0 = c.t; seed = random.randrange(99); T = clump(w, high, seed, 2); c.each.append(lambda sc, t: t - t0 < life and sc.put(Cell(burn([(a, b, h * min(1, (t - t0 + 1) / 5), q, l) for a, b, h, q, l in T], t, seed, 'sor', max(0, (t - t0) / life * 1.6 - .6)), True), x, y, shadow=False, z=.5))
MODE = {}
# --- b: the crust
def seats(me, p):
    K = red.K
    if me.dir in ('right', 'left'): t, n = p.trunk, p.neck; P = [(n[1][0] - 2, n[1][1] - 2), (t[1][0] - 2, t[1][1] - 6), (t[0][0] - 6, t[0][1] - 5), (t[2][0] - 3, t[2][1] + 5), (t[0][0] + 0, t[0][1] + 1)]
    else: x, y, _ = p.sh; P = [(-x - 1, y - 2), (x + 1, y - 2), (0, y + 7), (-x - 3, y + 6), (x + 3, y + 6)]
    return [(a * K[0], b * K[1]) for a, b in P]
def crust(me, px, p):                               # a plate: a sherd of earth as broad as his paw, pale lip, one crack; hot: his fire under it
    L = me.level
    for i, ((x, y), b) in enumerate(zip(seats(me, p), me.plates)):
        k = me.c.t - b['t']; g = min(1, .5 + k * .2); hot = b['hot']; w, h = 4.5 * g, 4.6 * g; m = {}; T = ('ouw', 'sou', 'Wbn')[L - 1]; T = {1: 'sou', 2: 'sso', 3: 'Wso'}[min(3, math.ceil(hot))] if hot > .2 else T
        for a in range(-7, 8):
            for d in range(-6, 7):
                q = abs(a + d * .35) / w + abs(d) / h * .75 + (noise2((a + 9) // 2, (d + 9) // 2, i) - .5) * .25
                if q < 1: m[round(x) + a, round(y) + d] = T[0] if a + d * 1.6 < -h * .75 else T[1] if a + d < h * .55 else T[2]
        [px.__setitem__((a + u, b_ + v), 'k') for a, b_ in m for u, v in ((1, 0), (-1, 0), (0, 1), (0, -1)) if (a + u, b_ + v) not in m]; lay(px, m); r = (0, 1, 1, 2, 2); [px.__setitem__((round(x) - 1 + r[n + 1], round(y) + n), ('s' if L == 3 else 'k') if hot < .2 else 'W' if hot > 1 else 's') for n in range(-1, 3)]; L == 3 and hot < .2 and px.__setitem__((round(x) - 2, round(y) - 3), 'W')
def scar(me, px, p):                                # where one is gone: a dark bed of raw earth, till it crumbles
    i, t0 = getattr(me, 'lost', (0, -99)); k = me.c.t - t0
    if k < 46 and i >= len(me.plates): x, y = seats(me, p)[i]; [px.__setitem__((round(x) + a, round(y) + b), 'k' if abs(a) + abs(b) > 2 else 'w') for a in range(-4, 5) for b in range(-3, 4) if abs(a) + abs(b) < 5 and noise2(a, b, i) > (k - 20) / 26]
def crusted(me): me.mode = 'b'; me.part('wing', lambda px, q, p: me.dir in ('right', 'left') and (scar(me, px, p), crust(me, px, p))); me.part('body', lambda px, q, p: me.dir in ('up', 'down') and crust(me, px, p))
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
    elif me.plates: me.plates.pop(); me.lost = len(me.plates), me.c.t; me.struck(w, .5); me.flash = 0; back(me, L, f, w, 5 + L)
    else: me.go_ = 1; me.struck(w, 1.4)
    yield from wait(4); f.frozen = None
def back(me, L, f, w, n): L == 3 and me.plates is not None and not f.big and litter(me.c, f.x - 6 * w, f.y, -w); sherds(me.c, f.x + 12 * w, f.y, 12, n, L, 180 if w > 0 else 0, 90, 34, 1, None, on=lambda g, way: (g.hit(3.4 * -w, 0, 2, 22, cut=30), L == 3 and fireball(me.c, g.x, g.y, .6), setattr(g, 'hp', g.hp - 1), g.hp <= 0 and not g.big and g.wreck(1.8, 5, -w)), kill=True); splat(me.c, f.x + 12 * w, f.y + 1, 14, L, .9, 180 if w > 0 else 0, 200); me.c.stop = 2
def wallow(me, L, n, say=None):
    """he lets himself down into the earth and rolls his weight from side to side: a wave of it each way, a plate a turn, and who lies there lies under it"""
    strip.press('light'); say and strip.say(say); d0 = me.dir; me.dir = 'down'; yield from me.play(Key(dict(hip=(0, 2), chest=(0, 3), head=(0, 1), wing=.6), 4), Key(dict(hip=(0, 5), chest=(0, 8), head=(2, 4), wing=.9, hang=.4, hot=1), 4, how='into')); me.c.thud(me.x, me.y, .7); clod(me.c, me.x, me.y + 3, 20, L, 90)
    for i in range(n):
        w = -1 if i % 2 else 1; yield from me.play(Key(dict(hip=(0, 5), chest=(0, 7), head=(2, 3), sway=-2 * w, turn=-2 * w, wing=.5, hang=.5), 2, how='both'), Key(dict(hip=(0, 5), chest=(0, 9), head=(2, 5), sway=6 * w, turn=5 * w, rump=-4 * w, swing=4 * w, wing=1, flap=-3, hang=.5, hot=1.6), 3, how='into', side=0)); splat(me.c, me.x + 22 * w, me.y + 1, 4, L, 1.15, 50 if w > 0 else 130, 150)
        for f in me.c.foes:
            if not f.hidden and 0 < (f.x - me.x) * w < 46 and abs(f.y - me.y) < 14: f.hit(3 * w, 0, 2.4, 24, cut=90); f.hp -= 2; f.hp <= 0 and not f.big and f.wreck(2, 5, w)
        me.c.stop = 1; gain(me, L, [1], me.x + 20 * w); L == 3 and gain(me, L, [1], me.x - 20 * w); yield from me.play(Key({**me.m, 'chest': (0, 8)}, 3))
    strip.let('light'); yield from me.play(Key(dict(chest=(0, 2)), 6, how='both')); me.dir = d0; yield from me.settle(5)
def shake(me, L, say=None, fire=False):
    """like a wet beast, and all he wears is off at once"""
    c = me.c; n = len(me.plates)
    if not fire: strip.tap('heavy'); say and strip.say(say)
    yield from me.play(Key(dict(hip=(-2, 4), chest=(-4, 5), head=(-5, 4), wing=-.6, tail=-.3, hot=1), 6, how='both'), *[Key(dict(hip=(1.5 * w, 1), chest=(3 * w, 1 + w), head=(-4 * w, 3 * w), wing=.3 + .5 * w, flap=4 * w, tail=.5 * w, swing=5 * w, mane=.5, hot=1.5), 2, how='both') for w in (1, -1, 1)]); P = [me.world(q) for q in seats(me, me.p)[:n]]; me.plates = []
    for i, (x, y, u) in enumerate(P): splat(c, x, y, u, L, .5, z=2)
    n and sherds(c, me.x, me.y, 14, n * 2 + (8 if L == 1 else 4), L, 8, 360, 44 + 6 * n, 1, None, 6, True, on=lambda f, way: (f.hit(3.8 * way, 0, 2.4, 24, cut=40 * way), setattr(f, 'hp', f.hp - 2), L == 3 and fireball(c, f.x, f.y, .7), f.hp <= 0 and soft_(f) and f.wreck(2, 12 if f.big else 5, way))); c.stop = 3 if n else 0; c.jolt = 5
    if fire: fireball(c, me.x - 3, me.y - 4, 1.8, 8, 17, -9); me.tint = COAL; c.flash = 1
    yield from me.play(Key(dict(chest=(1, -1), head=(2, -3), grin=1, wing=1, flap=-3, tail=1, hot=2), 3), Key(dict(chest=(1, 0), head=(2, -2), grin=1, wing=.9, tail=.8, hot=2), 7)); me.tint = None; yield from me.settle(9)
def fired(me, L, n, say=None, end=None):
    """he bakes them on himself: a stage a glow, a plate that glows stands one blow more; full at 3 they go off"""
    strip.press('heavy', n); say and strip.say(say); yield from me.play(Key(dict(hip=(0, 3), chest=(-1, 5), head=(-3, 6), hot=2, wing=-.4, tail=-.2), 8, how='both'))
    for i in range(n):
        strip.stage(i + 1); [b.update(hot=float(i + 1)) for b in me.plates]; me.tremble = i > 1
        for j in range(8):
            j % 3 == 0 and me.c.rise_('ember', me.x - 4 * me.f, me.y + 1, 16, 1 + i, 14, .9, 20); j == 5 and rag(me.c, me.x - 8 + 7 * i, me.y, 30, 8, 20, .5, 'uuw'); me.m = {**me.m, 'chest': (-1, 5 + (j // 4 % 2)), 'hot': 2, 'mane': .15 * i, 'wing': -.4 + .15 * i}; yield
    me.tremble = 0; strip.let('heavy'); end and strip.say(end)
    if n == 3 and L == 3: yield from shake(me, L, fire=True)
    else: yield from me.play(Key(dict(chest=(2, -1), head=(3, -3), grin=1, wing=.6, hot=2, tail=.5), 4), Key({}, 9, how='both'))
# --- c: the hill
class Hill:
    """earth heaped by hand: 1 to 3 sizes, stands in the way, spits what is breathed into it"""
    H, B = (0, 8, 14, 21), (0, 12, 16, 20)
    def __init__(s, c, x, y, L): s.c, s.x, s.y, s.L, s.size, s.now, s.hot, s.swell, s.gone, s.seed = c, x, y, L, 0, 0., 0., 0., False, random.randrange(99); s.stump = None; s.run_ = None; c.each.append(s.draw); c.hills = getattr(c, 'hills', []) + [s]
    def grow(s, n=1): s.size = min(3, s.size + n); s.c.thud(s.x, s.y, .5)
    def top(s): i = min(2, int(s.now)); return lerp(s.H[i], s.H[i + 1], s.now - i) * (1 + .22 * s.swell)
    def draw(s, sc, t):
        s.now += (s.size - s.now) * .3
        if s.stump is not None: return s.torn(sc, t - s.stump)
        if s.gone or s.now < .15: return
        i = min(2, int(s.now)); B = lerp(s.B[i], s.B[i + 1], s.now - i) * (1 + .1 * s.swell); H_ = s.top(); px = {}; L = s.L; warm = s.hot > .15 or s.swell > 0; T = ('ouuw', 'souw' if warm else 'ouuw', 'nnkk' if warm else 'bnnk')[L - 1]; shake = (t % 2) * (s.swell > .8)
        for x in range(-math.ceil(B) - 2, math.ceil(B) + 3):
            for y in range(-4, math.ceil(H_) + 1):
                q = max(0, y) / max(1, H_); step_ = (soft(x * .5 + 9, y * .9, s.seed) - .5) * 3.4; tw = 4.6 + .1 * H_; w = tw + (B - tw) * max(0, 1 - q) ** (1.12 - .2 * s.swell) + step_ + (1.8 * soft(y * .55, 2, s.seed + (x > 0) * 9) - .9)
                if y < 0 and abs(x) > B * (1 - (y / 4.5) ** 2) ** .5: continue
                lip = H_ - (1.2 * max(0, x + 1) + 1.5 * soft(x * 1.7, 3, s.seed) if H_ > 11 else 3.2 * noise2(x // 3, 3, s.seed) + abs(x) * .25) - (2.2 if H_ > 11 and -2 < x < 4 else 0)      # one high lip, one low: a mouth torn open to his far side
                if abs(x) > w or y > lip: continue
                v = x / max(3, w) + (soft(x, y, s.seed + 1) - .5) * .7; c_ = T[0] if v < -.62 else T[1] if v < -.05 else T[2] if v < .6 else T[3]
                if L == 2 and (y + int(2 * soft(x, 1, 4))) % 5 == 0 and y > 0: c_ = 'w'
                if L == 3 and y < H_ * .3 + 2.5 * noise2(x // 2, 2, s.seed): c_ = ('W' if y < 1 + 5 * s.swell * soft(x * .7, 5, s.seed) and soft(x * .9, y * 1.4, s.seed + 5) > .52 else 's' if y < H_ * (.12 + .1 * s.swell) + 2 else 'o') if warm else 'u' if v < 0 else 'w'
                crack = abs(soft(x * .8 + s.seed, y * .55, 7) - .5) < .02 + .055 * max(s.hot, s.swell) + .02 * (L == 3)
                if crack and y < H_ - 2: c_ = ('W' if s.swell > .7 and (L < 3 or y < H_ * .5) else 's' if L < 3 or y < H_ * .72 else 'o') if s.hot > .25 or s.swell else 's' if L == 3 else 'w'
                if H_ > 11 and y > lip - 2.2 and -2 < x < 4: c_ = ('W' if s.swell > .7 and y > lip - 1.2 else 's') if s.hot > .3 else 'k'
                px[x, -y] = c_
        sc.flat(Cell({(x, y): 'g' for x in range(-math.ceil(B) - 3, math.ceil(B) + 6) for y in range(-2, 6) if (x / (B + 4)) ** 2 + (y / 5) ** 2 < 1}), s.x, s.y); sc.put(Cell(ink(px), True), s.x + shake, s.y, shadow=False, z=0); s.hot = max(0, s.hot - .012)
        if s.hot > .3 and t % 4 == 0: t % 12 == 0 and rag(s.c, s.x + 2, s.y, H_ + 7, 8, 22, .55, 'uwk', z=2); s.c.rise_('ember', s.x + 1, s.y, H_, 1, 3, 1, 18)
    def torn(s, sc, k, life=46):                    # what stands when the top is gone: a black broken rim, fire in it, it crumbles
        left = getattr(s.c, 'over', 9999) + 24 - s.c.t; k = max(k, life - left) if left < 20 else k
        if k > life: return
        B = s.B[3] * .95; px = {}; low = max(0, k - 26) / 20; hot = k < 30
        for x in range(-math.ceil(B), math.ceil(B) + 1):
            h = (1 - (abs(x) / B) ** 2.2) * (6 + 7 * noise2(x // 3, 2, s.seed) * (abs(x) > 4)) * (1 - low) - (2 if abs(x) < 6 else 0)
            for y in range(-3, math.ceil(h)):
                if y < 0 and abs(x) > B * (1 - (y / 4) ** 2) ** .5: continue
                m = soft(x * .9 + s.seed, y * .7, 7); px[x, -y] = ('s' if hot else 'o') if abs(m - .5) < .05 * (1 - low) else 's' if hot and abs(x) < 6 and y > h - 2 else ('u' if s.L < 3 else 'b') if y > h - 1.6 and x < 0 else 'w' if x < 2 and s.L < 3 else 'n' if x < 2 else 'k'
        px and sc.put(Cell(ink(px), True), s.x, s.y, shadow=False, z=0)
    def spit(s, spots, gap=0):                      # all at once, in a low fan: black lumps, each on its own bow to its own shadow
        s.hot = 1.; s.size = max(0, s.size - 1); u = s.top()
        for i, (dx, dy) in enumerate(spots): lob(s.c, s.x + 1, s.y, u, s.x + dx, s.y + dy, s.L, 0, 16 + abs(dx) // 7 + i % 2 * 3, (9, 25, 16, 31, 20)[i % 5], i)
        t0 = s.c.t; T = clump(5, 17, 4, 5); s.c.each.append(lambda sc, t: t - t0 < 10 and sc.put(Cell(burn(T, t, 4, 'Wsor', max(0, (t - t0 - 3) / 7)), True), s.x + 1, s.y + .1, lift=u - 2, shadow=False, z=1)); s.c.burst('stone', s.x, s.y, u, 7, 2.4, 0, 150, lift=1.4, shape='chip', rest=40); s.c.jolt = 3
    def blow(s, last=True):
        c = s.c; h = s.top(); s.stump = c.t; fireball(c, s.x, s.y - 1, 1.35 + .15 * s.L, 8, 18); sherds(c, s.x, s.y, h, 9 + 2 * s.L, s.L, 0, 360, 48, 1, None, 6, True, on=blown); clod(c, s.x, s.y, 17, s.L, 90); c.jolt = 7; c.stop = 3; c.flash = 1 if s.L == 3 and last else 0
        for i in range(3): rag(c, s.x + (-9, 7, 1)[i], s.y, h + (0, 6, 13)[i], (11, 14, 9)[i], 22, (.3, .5, .7)[i], 'uuw', wait=3 + 2 * i)
        for f in c.foes:
            if not f.hidden and abs(f.x - s.x) < 36 and abs(f.y - s.y) < 18: f.hp -= 2; blown(f, 1 if f.x > s.x else -1)
def blown(f, way): f.hp -= 1; f.hit(4.2 * way, 0, 3, 26, cut=30); f.hp <= 0 and soft_(f) and f.wreck(2.2, 12 if f.big else 4, way)
def lob(c, x0, y0, u0, x1, y1, L, wait_=0, n=24, high=18, i=0):  # a black lump split by fire: its shadow lies where it will come down, before it does
    t0 = c.t + wait_; seed = i * 7 + 3
    def d(sc, t):
        k = (t - t0) / n
        if k < 0 or k > 1: return
        r = 4 + 5.5 * k; sc.flat(Cell({(a, b): 'n' if (a / r) ** 2 + (b / (r * .45)) ** 2 < .5 else 'g' for a in range(-9, 10) for b in range(-4, 5) if (a / r) ** 2 + (b / (r * .45)) ** 2 + (soft(a, b, 3) - .5) * .5 < 1}), x1, y1)
        x, y, u = lerp(x0, x1, k), lerp(y0, y1, k), u0 * (1 - k) + high * 4 * k * (1 - k); vx, vu = (x1 - x0) / n, (high * 4 * (1 - 2 * k) - u0) / n; m = math.hypot(vx, vu) or 1; px = {}; g = seed + t // 3
        for j in range(6, 15):
            if noise2(j // 2, t, seed) > .35 + .04 * j: X, Y = -vx / m * j * 1.3, vu / m * j * 1.3; px[math.floor(X + .5), math.floor(Y + .5)] = 'soor'[min(3, (j - 6) // 2)]; j < 11 and px.__setitem__((math.floor(X + 1.5), math.floor(Y + .5)), 'o')
        R = (5.2, 6.4, 5.7)[i % 3]; body = {(a, b): 's' if abs(a * .8 + b * .7 + 1.5 * noise2(a, 1, g)) < .9 else 'w' if a + b < -R * .5 else 'n' if L == 3 and a < 0 else 'k' for a in range(-9, 10) for b in range(-8, 9) if math.hypot(a, b * 1.2) < R * (.62 + .62 * noise2(int(math.atan2(b, a) * 1.6 + 9), seed, g))}; px.update(body); sc.put(Cell(ink(px), True), x, y, lift=u, shadow=False, z=5)
    def g():
        yield from wait(wait_ + n); splat(c, x1, y1, 3, L, .95, 90, 240); fireball(c, x1, y1, .62, 4, 9); clod(c, x1, y1, 7, L, 60); c.jolt = 3
        for f in near(c, x1, y1, 15, 10): blown(f, 1 if f.x >= x1 else -1)
    c.each.append(d); c.go(g())
def gutter(c, h, L, long, slope=0, life=52, end=None):     # the furrow his claw drags from its foot: a torn rim, a black bed; fire goes down it from the hill
    st = dict(dug=0., t=None); y = lambda a: 2 + 1.8 * math.sin(a * .11 + h.seed) + slope * min(1, a / 34) ** 1.5; done = set(); x0 = h.x + 11; T = []; a_ = 3
    while a_ < long: T.append((a_, y(a_) + 1, (7, 12, 9, 15, 6)[len(T) % 5] * (.8 + .4 * noise2(len(T), 2, 6)), 2.2 + 1.2 * noise2(len(T), 3, 6), 2.5)); a_ += 2.6 + 3.4 * noise2(len(T), 1, 6)
    def d(sc, t):
        k = 0 if st['t'] is None else t - st['t']; run = 0 if st['t'] is None else min(long, k * 3.2); out = max(0, k - life) / 22
        if out > 1: return
        px = {}
        for a in range(0, math.ceil(st['dug'])):
            thin = min(1, (st['dug'] - a) / 9) * min(1, (a + 4) / 8); w = (1.4 + 1.9 * soft(a * .8, 2, 4)) * thin; up, dn = w + 1.2 + 2.6 * noise2(a // 3, 5, 4) * thin, w + .8 + 1.8 * noise2(a // 2, 6, 4) * thin
            for b in range(-7, 7):
                if not -up < b < dn or soft(a, b, 9) < out * 1.1 - .1: continue
                px[a, math.floor(y(a) + .5) + b] = ('k' if abs(b) < w * .6 else 'w') if abs(b) <= w else ('o' if b < -up + 1.6 and L > 1 else 'u') if b < 0 else ('w' if noise2(a, b, 2) > .5 else 'u')
                if a < run and abs(b) <= w * .7 and out < .3: px[a, math.floor(y(a) + .5) + b] = 's' if soft(a - t * .8, b, 2) > .5 else 'o'
        sc.flat(Cell(px, True), x0, h.y)
        if run and k < life + 14:
            f_ = [(a, b, q * min(1, (run - a + 3) / 9), w, l) for a, b, q, w, l in T if a < run]; o = burn(f_, t, 5, 'sor' if L < 3 else 'Wsor', max(0, k - life + 14) / 28); o and sc.put(Cell(o, True), x0, h.y, shadow=False, z=1)
            t % 4 == 0 and k < life and c.rise_('ember', x0 + random.uniform(0, run), h.y + slope, 6, 1, 2, .8, 18)
            for f in c.foes:
                if k < life and not f.hidden and id(f) not in done and 0 < f.x - x0 < run + 6 and abs(f.y - h.y - y(f.x - x0)) < 9: done.add(id(f)); fireball(c, f.x, f.y + 1, .8, 3, 12); f.hp = 1; blown(f, 1)
            if end and run >= long and not st.get('end'): st['end'] = 1; end()
    c.each.append(d); return st
def later(n, fn, *a): yield from wait(n); fn(*a)          # its things are bound now: in a loop a bare generator would take the last one for all
def enter(c, *F, v=3.3, side=None):
    """each walks in from past the nearer edge, the whole way on his own feet, to where he was set down; then he takes up the way he had"""
    K = [(f, f.x, f.y, f.way) for f in F]
    for f, x, y, _ in K: right = x >= c.me.x if side is None else side > 0; f.x = (W + 15 if right else -15) + (max(0, x - 110) * .5 if right else 0); f.hidden = False; f.grip = None; f.coming = True; f.speed = v; f.way = lambda x=x, y=y: (x, y)
    left = list(K); n = 0
    while left and n < 90:
        n += 1
        for q in list(left):
            f, x, y, way = q
            if f.hidden or abs(f.x - x) + abs(f.y - y) < 4 or f.clay: f.coming = False; f.speed = f.base; f.way = way; f.dir = 'left' if x > c.me.x else 'right'; left.remove(q)
        yield

def swings(f, c, w, say=None):
    """a big one's blow at what is not there: wound up, a lunge, and the ground takes it. w 1: to the right"""
    J = BANG('walk'); f.held_ = True; f.dir = 'right' if w > 0 else 'left'; pic = lambda i: setattr(f, 'frozen', J[min(i, len(J) - 1)].flip() if w < 0 else J[min(i, len(J) - 1)])
    for i in range(8): pic(i // 4); f.x -= .6 * w; yield
    say and strip.say(say)
    for i in range(3): pic(len(J) // 2); f.x += 4 * w; yield
    c.thud(f.x + 18 * w, f.y + 2, 1); c.puff_dust(f.x + 20 * w, f.y + 2, 9, w, 1); c.jolt = 4
    yield from wait(7); f.frozen = None; f.held_ = False
def skim(me, far, dy=0, dir=None):
    """his settled glide over a shorter way: the same frames, far px of it"""
    me.dir = dir or me.dir; me.calm = False; M = gait.moves('skim', me.level); k_ = far / sum(k.go for i, k in enumerate(M) if i % 4 != 2); me.c.puff_dust(me.x - 10 * me.f, me.y, 14, -me.f, me.level)
    for k in [k for i, k in enumerate(M) if i % 4 != 2]: me.m = dict(k.m); me.x += k.go * k_ * me.f; me.y += dy / len(M) * 4 / 3; yield
