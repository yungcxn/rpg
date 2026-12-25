# spade.py: the Spade that buried him. a driven in, b his own hole, c the meadow rolled up. the ground's helpers are plough.py's
import keys
from scene import *
from plough import D, earth, Mob, crescent, under_ink, Foe_, come, strike, _once, THROW
P = Pose
LV = {1: dict(top=-15, blade=(11, 24), w=5.2, smear='sou', dust='uuwn', rest=-128, grip=(5, -8)), 2: dict(top=-20, blade=(14, 31), w=7, smear='Wyb', dust='yuwn', rest=-134, grip=(5, -8)), 3: dict(top=-15, blade=(15, 36), w=11, smear='Wys', dust='Wyyb', rest=164, grip=(6, -7))}
def spade_px(level, ang, flat=1.0, t=0, lit=0):
    """px round his hand; ang where the blade points in the view (0 ahead, 90 down), flat how much of its face is seen (1 all, .2 edge on). lit: level 3's edge burns"""
    q = LV[level]; b0, b1 = q['blade']; top = q['top']; W = q['w']; L = b1 - b0; mid = (b0 + b1) / 2; out = {}
    def shaft(u, v):
        h = (1.2, 1.4, 2)[level - 1]
        if top <= u < b0 + (3 if level < 3 else 6) and abs(v) <= h: return (('s' if v < -.3 else 'u' if v < .6 else 'w') if noise2(int(u / 2), 3) > .2 else 'w') if level == 1 else ('r' if v < -.4 else 'w') if level == 2 else ('y' if v < -.9 else 'b' if v < .8 else 'n')
        if level == 1 and top - 1 <= u < top + 2 and abs(v) <= 3.4: return 's' if u < top + .5 else 'u'
        if level == 2 and top - 5 <= u < top + 1: a = math.hypot(u - top + 2, v * .8); return ('W' if v < 0 else 'y') if 1.6 < a < 3.6 else None
        if level == 3 and top - 3 <= u < top + 1 and abs(v) <= 4: return 'y' if v < -2 else 'b' if v < 2 else 'n'
        if level == 3 and int(u - top) % 9 == 5 and top < u < b0 and abs(v) <= 2.6: return 's' if v < 0 else 'o'
    def blade(u, v):
        v = v / max(.16, flat); k = (u - b0) / L
        if not 0 <= k <= 1: return
        if level == 1:                                # a board with an iron lip nailed over its end
            w = W * (1 if k > .12 else .7) * (1 if k < .86 else .8)
            if abs(v) > w: return
            if k > .62 + .06 * math.cos(v): return 'W' if v < -w * .35 or k > .9 else 'y' if v < w * .5 else 'b'
            if k > .52: return 'n' if int(v * 2) % 5 == 0 else 'b'
            return 'w' if abs(v - 1.6) < .5 else 's' if v < 1 and not (int(u) % 6 == 2 and v > -3) else 'u'
        if level == 2:                                # a heart: two shoulders, one point, a ridge; old clay sits on it
            w = W * ((.8 + k * 1.1) if k < .2 else 1.02 if k < .38 else 1.02 * (1 - ((k - .38) / .62) ** 1.7) + .5); dip = (1 - abs(abs(v) - W * .5) / (W * .5)) * 2.4
            if abs(v) > w or u - b0 < 2.2 - dip and abs(v) > 1.6: return
            if soft(int(u), int(v) + 20, 9) + (.24 if .3 < k < .72 else 0) > .9 and v > -2: return 'o' if noise2(int(u), int(v), 2) > .7 else 'u'
            return 'W' if abs(v + .6) < .7 and k < .86 or v < -w + 1.3 else 'y' if v < 0 else 'b' if v < w - 1.6 else 'n'
        w = W * (.62 + .38 * min(1, k * 2.2)); prong = k > .66 and abs(abs(v) - W * .36) < 1.5                      # the tooth: painted once, three points, bolts, the edge lit
        if abs(v) > w or prong: return
        end = .9 + .1 * math.cos(v / W * math.tau * 1.5)
        if k > end: return
        if k > end - .12: return 'W' if lit > .3 or noise2(int(v), t // 6) > .3 else 'y'
        if k > end - .24: return 'y'
        if abs(v + w * .1) < 1.6 and .1 < k < .24: return 'k' if abs(v + w * .1) < .8 and k > .16 else 'u'
        if .28 < k < .44 and int(u * .9 + v + 40) % 6 < 3: return 'k' if v < w * .6 else 'n'
        if k > .5: return 'b' if v < w * .4 else 'n'
        if k > .44 or v < -w + 1.1: return 'W' if v < 0 else 'y'
        if soft(int(u), int(v) + 9, 4) > .72: return 'n'
        return 's' if v < w * .25 else 'o' if v < w * .7 else 'u'
    for fn, box in ((shaft, (max(-top + 6, b0 + 7), 6)), (blade, (b1 + 1, W + 2))): px = shape(fn, ang, box); out.update({q: 'k' for q in ink(px)}); out.update(px)
    return out
class Spade:
    """in his hand (ang, flat, at: along the shaft where he holds it) or loose in the world (free: x, y, up)"""
    def __init__(s, me): s.me, s.c, s.level = me, me.c, me.level; s.ang = LV[s.level]['rest']; s.flat = 1; s.at = (-6, -8, 0)[s.level - 1]; s.free = None; s.lit = 0; s.back = True; s.shows = True; me.c.each.append(s.draw); s.old = []; s.cut = None
    def tip(s, k=1.0): h = s.me.hand(0); u = LV[s.level]['blade'][0] + (LV[s.level]['blade'][1] - LV[s.level]['blade'][0]) * k - s.at; a = math.radians(s.ang); return s.me.x + (h[0] + math.cos(a) * u) * s.me.f, h[1] + math.sin(a) * u - s.me.lift
    def draw(s, sc, t):
        if not s.shows: return
        m = s.me; h = m.hand(0); a = math.radians(s.ang); g = spade_px(s.level, s.ang, s.flat, t, s.lit); ox, oy = h[0] - math.cos(a) * s.at, h[1] - math.sin(a) * s.at; g = {(round(x + ox), round(y + oy)): c for (x, y), c in g.items()}
        if s.cut is not None: g = {q: c for q, c in g.items() if q[1] <= s.cut}
        low = [x for (x, y) in g if y > -9]
        if low: sc.flat(Cell({(x * m.f, y): 'g' for x in range(min(low), max(low) + 1) for y in (0, 1, 2) if noise2(x, y, 3) > .12 * y}), m.x, m.y)
        if m.f < 0: g = {(-x, y): c for (x, y), c in g.items()}
        z = -1 if s.back and m.side_ != 'up' else 1.4; sc.put(Cell(g, True), m.x, m.y, lift=m.lift, shadow=False, z=z)
        if not s.back or m.side_ == 'right':           # his fist closes over the shaft
            H = m.hand(0); sc.put(Cell(ink({(H[0] * m.f, H[1]): 'e', ((H[0] + 1) * m.f, H[1]): 'p', (H[0] * m.f, H[1] + 1): 'p', ((H[0] + 1) * m.f, H[1] + 1): 'p'}), True), m.x, m.y, lift=m.lift, shadow=False, z=1.6)
        if s.level == 3 and t % 11 == 0: x, y = s.tip(.9); s.c.puff(x, m.y, -y, 2.6, 'Wyyb', 18, vu=.3)
        if s.level == 2 and t % 26 == 0: x, y = s.tip(.5); s.c.bit(x, m.y, max(0, -y), 0, 0, 0, .2, 20, 'dirt', shape='chip', rest=16, glow=False)
        if s.level == 1 and t % 37 == 0: x, y = s.tip(.7); s.c.bit(x, m.y, max(0, -y), 0, 0, .2, .12, 24, 'dirt', shape='flake', rest=12, glow=False)
def actors(level, x, y, dir='right'):
    c = Yard(176, 100); q = LV[level]; me = Zombie(c, x, y, level, dir, rest=P(near=q['grip'], sink=.4, lean=.06 if level < 3 else .16)); sp = Spade(me); me.sp = sp; return c, me, sp
class Yard(Stage):
    def __init__(s, *a, **k): super().__init__(*a, **k); s.rows = []; s.pits = []; s.heaps = []; s.each.insert(0, s._ground)
    def _ground(s, sc, t):
        for p in s.pits: p.draw(sc, t)
        for h in s.heaps: h.draw(sc, t)
        s.pits = [p for p in s.pits if not p.gone]; s.heaps = [h for h in s.heaps if h.n > .3]
def to(me, pose, n, ang=None, how='out', go=0, flat=None, at=None, side=0):     # him and the spade together, one key
    sp = me.sp; a0, f0, t0 = sp.ang, sp.flat, sp.at; g = me.play(Key(pose, n, go, how, side=side))
    for i in range(n):
        k = EASE[how]((i + 1) / n); sp.ang = lerp(a0, ang, k) if ang is not None else a0; sp.flat = lerp(f0, flat, k) if flat is not None else f0; sp.at = lerp(t0, at, k) if at is not None else t0; next(g, None); yield
    next(g, None)
def rest(me, n=8):
    me.sp.back = me.sp.back; a = LV[me.level]['rest']; a += 360 * round((me.sp.ang - a) / 360); yield from to(me, me.rest, n, a, 'both', flat=1, at=(-6, -8, 0)[me.level - 1]); me.sp.ang = LV[me.level]['rest']; me.sp.back = True; me.p = me.rest; me.calm = True
def limp(me, dx, dy=0, run=False, **k): yield from me.go(dx, dy, run=run, hold=dict(near=LV[me.level]['grip']), **k); me.p = me.rest; me.calm = True
def arms(level):
    c, me, sp = actors(level, 70, 62)
    def go():
        yield from me.stand(22); yield from limp(me, 34); yield from me.stand(4); yield from limp(me, -34, run=True); yield from me.stand(6); me.dir = 'down'; me.calm = True; yield from me.stand(10); me.dir = 'right'; yield from me.stand(26)
    return c.film(go(), n=118)
# the ground he works
class Pit:                                            # a hole from above: dark floor, a layered wall on its north side only, a torn rim; filled: a patch of loose earth
    def __init__(s, c, x, y, w, h, deep=1, life=None): s.c, s.x, s.y, s.w, s.h, s.deep, s.fill, s.life, s.gone, s.seed, s.hump = c, x, y, w, h, deep, False, life, False, random.randrange(99), 0; c.pits.append(s)
    def has(s, f): return not s.fill and abs(f.x - s.x) < s.w - 3 and abs(f.y - s.y) < s.h + 4
    def draw(s, sc, t):
        if s.life is not None: s.life -= 1; s.gone = s.life <= 0
        fade = 1 if s.life is None else min(1, s.life / 24); w = round(s.w); px = {}; hum = {}
        for x in range(-w - 1, w + 2):
            j = min(1, abs(x) / (s.w + .01)); X = x + round(s.x); hh = s.h * (1 - j ** 3) ** .6 * (.8 + .36 * noise2(X // 6, 11, s.seed)) if j < 1 else 0
            if hh < .8: continue
            t0, b = round(-hh - 1.3 * noise2(X // 2, s.seed)), round(hh + .8 * noise2(X // 3, s.seed, 4)); wall = min(b - t0 - 3, round(2 + s.deep * 1.5)); px[x, t0 - 1] = 'g'; px[x, b + 1] = 'u' if noise2(X // 2, 7, s.seed) > .35 else 'w'; px[x, b + 2] = 'g' if noise2(X, 8, s.seed) > .3 else 'w'
            for y in range(t0, b + 1):
                q = y - t0; n = noise2(X // 3, q, s.seed)
                if s.fill: px[x, y] = 'k' if q == 0 or y == b and n > .3 else earth(X, y, s.seed, .12 if y < 0 else -.1)
                else: px[x, y] = 'k' if q == 0 else ('o' if n > .8 else 'u') if q <= 2 else ('w' if n > .25 else 'u') if q < wall * .75 else ('w' if n > .7 else 'k') if q <= wall else 'k'
            if s.fill and s.hump > .5:
                for q in range(round(s.hump * hh / s.h * (.8 + .4 * noise2(X // 2, 3, s.seed)))): hum[x, round(hh * .3) - q] = earth(X, q, s.seed, .2 - .02 * q if x < 0 else -.08)
        if fade < 1: px = {q: v for q, v in px.items() if soft(q[0] + round(s.x), q[1] * 2, s.seed) < fade * 1.15}; hum = {q: v for q, v in hum.items() if soft(q[0], q[1] * 2, s.seed) < fade * 1.15}
        sc.flat(Cell(px), s.x, s.y)
        if hum: sc.put(Cell(ink(hum)), s.x, s.y + 1, shadow=False)
class Heap:                                           # what came out of it, a bank of earth, lit from the upper left; it slumps
    def __init__(s, c, x, y, w): s.c, s.x, s.y, s.w, s.n, s.seed, s.lean = c, x, y, w, 0, random.randrange(99), 0; c.heaps.append(s)
    def draw(s, sc, t):
        px = {}; w = max(5, s.w * min(1, .5 + s.n / 14))
        for x in range(-round(w), round(w) + 1):
            j = abs(x) / w; X = x + round(s.x); H = s.n * max(0, 1 - j ** 2) * (.5 + .45 * soft(X / 2.5, 2, s.seed) + .5 * abs(math.sin(X / (5 + .13 * w) + s.seed))); 
            for y in range(round(H) + 1):
                u = y / max(1, H); c = earth(X, y, s.seed, .28 * u - .1 - .16 * (x / w)); px[x + round(s.lean * u), 1 - y] = 'g' if noise2(X // 2, y // 2, s.seed) > .95 else 'k' if soft(X, y * 2, s.seed + 4) < .2 else c
        if s.n > .5: sc.put(Cell(ink(px)), s.x, s.y)
def lumps(c, f):                                      # the ground pushed up round who was driven into it: broken clods, the near ones before him
    seed = random.randrange(99); f.lump = 0
    def d(sc, t):
        want = min(1, f.deep / 8) if not f.hidden else 0; f.lump += (want - f.lump) * .3
        if f.lump < .15: return
        for part in (-1, 1):
            px = {}
            if part < 0:                              # the dark gap round him
                R_ = 12 if not f.big else 13; sc.flat(Cell({(x, y): 'k' if (x / (R_ - 1.5)) ** 2 + (y / 3.6) ** 2 < 1 else 'w' for x in range(-R_, R_ + 1) for y in range(-5, 6) if (x / R_) ** 2 + (y / 4.8) ** 2 < 1 - .25 * noise2(x // 2, y, seed)}), f.lx, f.ly + 1)
            for i, (at, big) in enumerate(((.12, 1.3), (.42, .7), (.86, 1.6)) if part > 0 else ((.2, .8), (.7, 1.2))):       # plates of turf stood on edge, leaning out, no two alike
                a = math.pi * (at + .12 * (noise2(i, seed) - .5)); r = 11 if not f.big else 13; X, Y = math.cos(a) * r, part * math.sin(a) * r * .5; H = (1.6 + 1.9 * big) * f.lump; w = 1.8 + 1.8 * big; Y += 3 if part > 0 else -1; out = math.cos(a) * 2.6
                for q in range(round(H) + 1):
                    u = q / max(1, H)
                    for m in range(-round(w), round(w) + 1):
                        if abs(m) > w * (1 - .45 * u * noise2(m, i, seed) - .25 * u): continue
                        px[round(X + m + out * u), round(Y) + 2 - q] = ('l' if m < 0 else 'g') if u > .74 and noise2(m, seed) > .2 else earth(m + seed + i * 9, q, seed, .16 if m < 0 else -.12)
            sc.put(Cell(ink(px)), f.lx, f.ly, shadow=False, z=.9 * part)
    f.lx, f.ly = f.x, f.y; c.each.append(d)
def cracks(c, x, y, r, n, life=40, cold=False):       # the grass torn open from a blow, out of its middle; each a crooked wedge
    seed = random.randrange(99); t0 = c.t; px = {}
    for i in range(n):
        a = i / n * math.tau + noise2(i, seed) * .5; X = Y = 0; L = r * (.6 + .4 * noise2(i, 3, seed))
        for q in range(4, round(L)):
            a += (noise2(q // 4, i, seed) - .5) * .34; X, Y = math.cos(a) * q, math.sin(a) * q * .5; w = 1.6 * (1 - q / L)
            for m in range(-round(w), round(w) + 1): px[round(X), round(Y) + m] = (q, 'k' if m > -w * .6 or w < .8 else 'u')
    def d(sc, t):
        k = t - t0
        if k > life: return
        sc.flat(Cell({p: ('W' if q > k * 9 - 12 else 'y') if cold and k < 7 and v == 'k' else v for p, (q, v) in px.items() if q < 6 + k * 9 and (k < life - 16 or soft(p[0], p[1] * 2, seed) > (k - life + 16) / 16)}), x, y)
    c.each.append(d)
def jump(c, x, y, r, n, up=3.4):                      # pieces of turf thrown up by the blow
    for i in range(n):
        a = i / n * math.tau + .4; q = r * random.uniform(.5, 1); g = {(u, v): 'l' if v == 0 and u else 'g' if v == 0 else 'u' if v == 1 else 'w' for u in range(random.choice((3, 4, 5))) for v in range(3)}
        c.pieces.append(Piece(ink(g), x + math.cos(a) * q, y + math.sin(a) * q * .5, 2, math.cos(a) * .7, math.sin(a) * .25, up * random.uniform(.7, 1.2), g=.34, spin=random.choice((-.16, .16)), rest=16))
def under(c, f):                                      # driven down for good: the ground shuts
    f.sinkto = 40
    def g():
        yield from wait(5)
        if f.hidden: return
        f.hidden = True; p = Pit(c, f.x, f.y, 12 if not f.big else 15, 5, 1, 46); p.fill = True; p.hump = 3; c.burst('steel', f.x, f.y, 2, 6, 1.5, lift=2.6, shape='shard', rest=26, streak=0, life=28); c.puff(f.x, f.y, 3, 7, 'ouwn', 18, vu=.3); c.thud(f.x, f.y, 1)
    c.go(g())
UPB = P(sink=2, lean=-.42, head=(-2, 0), tilt=-12, near=(-4, -16), far=(-1, -16), feet=((-4, 0), (4, 0)), sword=(0, 0, 14))
# a: driven in
STEP = (5, 9, 13, 40); BSTEP = (7, 13, 19, 19)
def reach_(level): return (28, 33, 36)[level - 1]
def flat_on(me, top):                                 # the pose and angle that lay the blade on something top px high at his reach
    b0, b1 = LV[me.level]['blade']; hy = -3 - min(8, top * .45); u = (b0 + b1) / 2; return P(sink=3.4, lean=.75, head=(2, 2), tilt=22, near=(10, hy), far=(11, hy - 1), feet=((-7, 0), (5, 0))), math.degrees(math.asin(max(-.9, min(.9, (-top - 2 - hy) / u))))
def drive(me, foe=None):                              # light: flat from above
    c, sp = me.c, me.sp; keys.tap('light'); sp.back = False; yield from to(me, UPB, 7, -112, 'out', flat=.9, at=0); yield; top = (foe.high * (1.95 if not foe.big else 2.3) - foe.deep) if foe else 0; pose, a = flat_on(me, max(0, top)); b = LV[me.level]['blade']
    crescent(c, me.x + 6 * me.f, me.y + 1, 12, (b[0] + b[1]) / 2 + 2, (3.4, 4.6, 7)[me.level - 1], 62, 180 + a * .5, me.f, LV[me.level]['smear'], 3); yield from to(me, pose, 3, a, 'into', flat=.5)
    x = me.x + reach_(me.level) * me.f; c.jolt = max(c.jolt, 3 + me.level)
    if foe and abs(foe.x - x) < 13 and abs(foe.y - me.y) < 11:
        if not hasattr(foe, 'lump'): lumps(c, foe)
        foe.stuck = True; foe.way = None; foe.n = getattr(foe, 'n', 0) + 1; foe.flash = 2; foe.vx = 0; S = BSTEP if foe.big else STEP; c.burst('spark', foe.x, foe.y, max(4, top), 6, 2, lift=.8, life=12); c.thud(foe.x, foe.y, .7 + .2 * foe.n)
        if foe.n >= 4 and not foe.big: under(c, foe)
        else: foe.sinkto = S[foe.n - 1]
    else: c.thud(x, me.y, 1.1); p = Pit(c, x, me.y + 1, 9, 3, 0, 30); jump(c, x, me.y, 9, 3, 2)
    yield from to(me, pose, 4, a + 5); yield from to(me, me.rest.mix(pose, .3), 5, -40, 'both', flat=1)
def press(me, foe):                                   # light held: the blade lies on it, and all he weighs lies on the blade
    c, sp = me.c, me.sp; keys.press('light'); sp.back = False; yield from to(me, UPB, 6, -90, 'out', flat=.8, at=0); n = 26
    for i in range(n):
        k = min(1, i / 3); top = foe.high * (1.95 if not foe.big else 2.3) - foe.deep; pose, a = flat_on(me, max(2, top)); pose.feet = ((-10, 0), (0, 0)); pose.lean = .95; me.p = UPB.mix(pose, k); sp.ang = lerp(-90, a, k); sp.flat = lerp(.8, .5, k); me.calm = False; me.tremble = i > 6
        if i == 3:
            lumps(c, foe) if not hasattr(foe, 'lump') else None; foe.stuck = True; foe.way = None; foe.flash = 2; c.thud(foe.x, foe.y, .8)
        if i > 3: foe.sinkto = foe.deep = min(13 if not foe.big else 19, (i - 3) * .75); foe.n = 3; foe.lean = .06 * math.sin(i * 1.4)
        if i % 5 == 4: c.burst('dirt', foe.x, foe.y + 3, 1, 4, 1.4, lift=1.4, shape='chip', rest=16, glow=False); c.jolt = max(c.jolt, 1)
        yield
    foe.lean = 0; me.tremble = 0; keys.let('light'); yield from to(me, me.rest.mix(me.p, .3), 6, -30, 'both', flat=1)
def lever(me, foe, dist, over_=None):                 # heavy: the blade goes in under it, he falls back on the shaft, and it comes out like a root
    c, sp = me.c, me.sp; keys.tap('heavy'); f = me.f; sp.back = False; yield from to(me, P(sink=.5, lean=-.1, near=(3, -15), far=(5, -15), feet=((-4, 0), (4, 0))), 6, 48, 'out', flat=.6, at=0); yield from to(me, P(sink=3, lean=.6, head=(1, 1), tilt=16, near=(9, -9), far=(10, -10), feet=((-6, 0), (5, 0))), 2, 40, 'into', go=2); c.burst('dirt', foe.x - 8 * f, foe.y, 1, 7, 1.6, lift=2, shape='chip', rest=20, glow=False); c.jolt = 3
    for i in range(6): foe.lean = .1 * f * (i % 2 * 2 - 1); foe.deep = max(0, foe.deep - .4); me.tremble = 1; yield
    me.tremble = 0; foe.lean = 0; deep = foe.deep; w = 11 if not foe.big else 15
    if foe.big:                                       # it is never lifted: it comes over on its face
        foe.sinkto = 6; c.go(topple(c, foe, f))
    else: c.go(root(c, foe, f, dist))
    Pit(c, foe.x, foe.y, w, 5.5, 2, 70) if not foe.big else None; jump(c, foe.x, foe.y, 9, 4, 3); c.thud(foe.x, foe.y, 1.3); yield from to(me, P(sink=4, lean=-.75, head=(-2, 0), tilt=-18, near=(6, -5), far=(8, -5), feet=((2, 0), (8, 0))), 3, -38, 'line', go=-3); yield from to(me, me.p, 8, -44); yield from rest(me, 10)
def root(c, f, way, dist, n=15):                      # it flies with the ground still on it
    x0 = f.x; f.grip = f; f.sinkto = f.deep = 0; f.over.append(lambda g: {(x, y): earth(x + 50, y, 3) for x in range(-8, 9) for y in range(-4, 4) if (x / 8.5) ** 2 + ((y + 1) / 3.4) ** 2 < .7 + .4 * noise2(x, y)})
    for i in range(n):
        k = (i + 1) / n; f.x = x0 + dist * way * k; f.lift = 34 * math.sin(k * math.pi); f.turn = 380 * k * way; c.burst('dirt', f.x, f.y, f.lift, 1, .5, lift=.3, shape='chip', rest=12, glow=False); yield
    f.lift = 0; f.turn = 0; f.over.clear(); c.jolt = 7
    for g in list(c.foes):
        if g is not f and not g.hidden and abs(g.x - f.x) < 19 and abs(g.y - f.y) < 13: g.hit(2 * way, up=1.5, stun=30, size=1.6); c.go(after(3, _once(lambda g=g: g.wreck(1.8, 13, way)))) if not g.big else None
    f.grip = None; f.wreck(1.8, 14, .5 * way)
def topple(c, f, way):
    for i in range(12): f.crooked = 84 * ((i + 1) / 12) ** 2 * way; f.sinkto = 6 * (1 - i / 12); f.x += .9 * way; yield
    c.thud(f.x + 12 * way, f.y, 1.9); c.jolt = 8; f.flash = 2
    for g in list(c.foes):
        if g is not f and not g.hidden and 0 < (g.x - f.x) * way < 34 and abs(g.y - f.y) < 13: g.hit(2 * way, up=1.5, stun=30, size=1.6); c.go(after(3, _once(lambda g=g: g.wreck(1.8, 13, way))))
    yield from wait(5); f.crooked = 0; f.wreck(1.9, 16, .4 * way)
def slam(me, stages, r, flash=False):                 # heavy held: higher the longer; one blow on the bare ground, and all near it go down
    c, sp = me.c, me.sp; keys.press('heavy', stages); sp.back = False; p0 = me.p; H = P(sink=.2, lean=-.5, head=(-2, -1), tilt=-18, near=(-1, -19), far=(2, -19), feet=((-5, 0), (5, 0)), sword=(0, 0, 18)); a0 = sp.ang
    for st in range(stages):
        for i in range(11): k = (st + ease((i + 1) / 11)) / stages; me.p = UPB.mix(H, k) if st else p0.mix(UPB.mix(H, k), ease((i + 1) / 11)); sp.ang = lerp(a0, -98 - 14 * k, min(1, k * stages)); sp.flat = 1; sp.lit = k; me.calm = False; me.tremble = st * .7; (c.burst('dirt', me.x, me.y, 1, 1, 1.2, lift=.8, shape='chip', rest=10, glow=False) if i % 4 == 0 else None); yield
        keys.stage(st + 1)
    yield from wait(4); keys.let('heavy'); me.tremble = 0; pose, a = flat_on(me, 0); b = LV[me.level]['blade']; crescent(c, me.x + 4 * me.f, me.y + 1, 14, (b[0] + b[1]) / 2 + 5, (4.4, 6, 9)[me.level - 1], 60, 180, me.f, LV[me.level]['smear'], 3); yield from to(me, pose, 3, a, 'into', flat=.5); x = me.x + reach_(me.level) * me.f; c.thud(x, me.y, 1.7 + .3 * me.level); c.jolt = 9
    if flash: c.flash = 1; c.stop = 2
    cracks(c, x, me.y, r * 1.15, 7 + 2 * me.level, 44, me.level == 3); jump(c, x, me.y, r, 6 + 3 * me.level, 3.2 + .4 * me.level); Pit(c, x, me.y + 1, 10 + 3 * me.level, 4 + me.level, 1, 50)
    for g in list(c.foes):
        d = math.hypot(g.x - x, (g.y - me.y) * 1.8)
        if g.hidden or d > r: continue
        lumps(c, g) if not hasattr(g, 'lump') else None; g.stuck = True; g.way = None; g.flash = 2; c.go(after(int(d / 12), _once(lambda g=g: under(c, g) if not g.big else (setattr(g, 'sinkto', 21), c.go(after(12, _once(lambda: g.wreck(1.8, 16))))))))
    yield from to(me, pose, 13, a); sp.lit = 0; yield from rest(me, 12)
def a(level):
    X, Y = 80, 58; c, me, sp = actors(level, X, Y); R = reach_(level); big = level == 2
    def go():
        A = come(Foe_(c, X + 58, Y + 1, big), me, R, 0, 1.9); B = Foe_(c, -14, Y - 4); keys.say(('flat from above, and it goes in like a post', 'the big one goes in too, to the hips', 'light: down, down, in to the neck')[level - 1]); yield from me.stand(12)
        if level == 3: W = come(Foe_(c, 8, Y + 2), me, -R, 0, 1.0)
        keys.say('light: a piece deeper with each blow') if level < 3 else None
        yield from drive(me, A); yield from drive(me, A)
        if level == 3: c.go(strike(W, me, 1))
        yield from drive(me, A)
        if big: keys.say('it can only turn, and strike the air'); c.go(turning(A)); yield from wait(2)
        C = W if level == 3 else come(Foe_(c, 4, Y + 1), me, -R, 0, 2.2); yield from to(me, me.rest, 5, -90, 'both', at=0); me.dir = 'left'; come(B, me, -R - (38 if level < 3 else 46), 0, .8); keys.say('light held: he leans on it till it is in')
        yield from press(me, C); keys.say('heavy: out it comes like a root'); yield from lever(me, C, 38 if level < 3 else 46); D_, E = come(Foe_(c, 178, Y - 12), me, R + 14, -7, 1.7), come(Foe_(c, 176, Y + 14), me, R + 6, 7, 2); me.dir = 'right'
        if big: yield from lever(me, A, 0); keys.say('heavy held: one blow, all near it go under')
        else: keys.say('heavy held: one blow, all near it go under')
        if level == 3: G = come(Foe_(c, 184, Y, True), me, R + 24, 1, 1.9)
        yield from slam(me, 2 if level < 3 else 3, (36, 40, 52)[level - 1], level == 3); yield from me.stand(5)
    return c.film(go(), n=240)
def turning(f):
    while not f.hidden and f.crooked == 0:
        yield from wait(9); f.dir = 'left' if f.dir == 'right' else 'right'
        for i in range(5): f.lean = .3 * f.f * math.sin((i + 1) / 5 * math.pi); yield
# b: his own hole
def watch(c, pit, deep=lambda p: 4 + 4 * p.deep):     # who walks onto it falls in
    pit.full = []
    def d(sc, t):
        if pit.fill or pit.gone or pit.deep < .5: return
        for f in c.foes:
            if f.hidden or f.stuck or f.lift > 1 or not pit.has(f): continue
            f.stuck = True; f.way = None; f.vx = 0; f.sinkto = min(14, deep(pit)) if not f.big else 8; f.y = pit.y + pit.h - 1; f.rim = 2; pit.full.append(f); c.burst('dirt', f.x, f.y, 1, 6, 1.4, lift=1.6, shape='chip', rest=18, glow=False); c.jolt = max(c.jolt, 2); f.crooked = -13 * f.f * (-1 if f.big else .6)
    c.each.append(d)
def clod(level): r = (4, 5.4, 8)[level - 1]; return {(x, y): earth(x + 20, y + 9, 4, .2 if x + y < -1 else -.05) for x in range(-9, 10) for y in range(-6, 5) if (x / r) ** 2 + ((y + 1) / (r * .7)) ** 2 < .75 + .4 * noise2(x, y, 6)}
def scoop(me, pit, heap, n=1, quick=False):           # light: a spadeful; it goes in their faces, the hole is deeper, the bank behind it higher
    c, sp = me.c, me.sp; f = me.f; keys.tap('light') if not quick else None; sp.back = False; yield from to(me, P(sink=.6, lean=.05, near=(5, -14), far=(7, -14), feet=((-4, 0), (4, 0))), 5 if not quick else 3, 58, 'out', flat=.8, at=0); yield from to(me, P(sink=3, lean=.6, head=(1, 2), tilt=20, near=(10, -7), far=(11, -8), feet=((-6, 0), (4, 0))), 2, 44, 'into'); c.thud(pit.x - pit.w * .4 * f, pit.y, .7); pit.deep = min(3.4, pit.deep + n); q = clod(me.level)
    def on(sc, t):
        if sp.load: x, y = sp.tip(.55); sc.put(Cell(ink({(a, b - 2): v for (a, b), v in q.items()})), x, me.y, lift=-y, shadow=False, z=2)
    sp.load = True; c.each.append(on); yield from wait(2); g = to(me, P(sink=1, lean=-.4, head=(-1, 0), tilt=-10, near=(6, -15), far=(8, -15), feet=((-3, 0), (5, 0))), 5, -52, 'into', flat=.7); 
    for i in range(3): next(g); yield
    sp.load = False; x, y = sp.tip(.6)
    for i in range(5 + 3 * me.level):
        r = random.choice((1.2, 1.8, 2.4)); lump = ink({(a, b): earth(a + i * 7, b, i, .15) for a in range(-3, 4) for b in range(-3, 4) if math.hypot(a, b) < r}); c.pieces.append(Piece(lump, x, me.y + random.uniform(-4, 4), -y, (2.2 + i * .28) * f, random.uniform(-.3, .3), random.uniform(1.0, 2.6), g=.3, spin=.2, rest=14, bounce=0))
    c.burst('dirt', x, me.y, -y, 8, 3.2, 0 if f > 0 else 180, 40, lift=1.4, shape='chip', rest=14, glow=False)
    def grow():
        for i in range(8): heap.n += (6 + me.level * .8) * n / 8; yield
    c.go(grow())
    def faces():
        yield from wait(6)
        for h in c.foes:
            if not h.hidden and not h.stuck and 26 < (h.x - me.x) * f < 78 and abs(h.y - me.y) < 14: h.hit(.7 * f, stun=22, scrap=False); h.over.append(mud(h, c.t)); c.burst('dirt', h.x, h.y, h.high, 6, 1.2, lift=.8, shape='chip', rest=14, glow=False)
    c.go(faces())
    for _ in g: yield
    yield from to(me, me.rest, 6 if not quick else 2, 10, 'both', flat=1)
def mud(h, t0):                                       # earth in its eyes, it runs off again
    top = (17 if not h.big else 24)
    return lambda g: {(x + 5 * g.f, y - top + 5 + min(6, (g.c.t - t0) // 6)): earth(x, y, 5) for x in range(-6, 7) for y in range(-3, 4) if (x / 6.5) ** 2 + (y / 3.5) ** 2 < .9 - (g.c.t - t0) / 60 + .3 * noise2(x, y)} if g.c.t - t0 < 40 else {}
def trench(me, pit, heap, far, n):                    # light held: he digs on, along its near side
    c, sp = me.c, me.sp; keys.press('light'); x0, w0 = pit.x, pit.w; mx = me.x; f = me.f; k = 0; cyc = 13; me.calm = False; sp.back = False; sp.at = 0; q = clod(me.level); st = {'on': False}
    A, B = P(sink=2.6, lean=.55, tilt=18, near=(10, -7), far=(11, -8), feet=((-5, 0), (4, 0))), P(sink=1, lean=-.2, near=(4, -14), far=(6, -14), feet=((-3, 0), (4, 0)))
    def on(sc, t):
        if st['on']: x, y = sp.tip(.55); sc.put(Cell(ink({(a, b - 2): v for (a, b), v in q.items()})), x, me.y, lift=-y, shadow=False, z=2)
    c.each.append(on)
    for i in range(n):
        k = (i + 1) / n; w = i % cyc / cyc; u = ease(w / .4) if w < .4 else 1 - ease((w - .4) / .6); me.p = B.mix(A, u); sp.ang = lerp(-60, 46, u); sp.flat = .8; st['on'] = .4 < w < .75; pit.w = w0 + far / 2 * k; pit.x = x0 + far / 2 * k * f; me.x = mx + far * .8 * k * f; heap.x = pit.x; heap.w = pit.w * .95; heap.n += .17
        if i % cyc == 5: c.thud(me.x + 14 * f, pit.y, .7); pit.deep = min(3.4, pit.deep + .4)
        if i % cyc == 9: [c.pieces.append(Piece(ink({(a, b): earth(a + z * 7, b, z) for a in (0, 1, 2) for b in (0, 1)}), me.x + 12 * f, me.y - 4, 20, random.uniform(-.6, .6), -.5, random.uniform(1, 2), g=.3, spin=.2, rest=12, bounce=0)) for z in range(4)]
        yield
    st['on'] = False; keys.let('light'); yield from to(me, me.rest, 6, 10, 'both', flat=1)
def shovel(me, pit, heap):                            # heavy: the whole bank goes back in, over who lies there
    c, sp = me.c, me.sp; keys.tap('heavy'); f = me.f; sp.back = False; yield from to(me, P(sink=2, lean=-.35, tilt=-8, near=(-3, -11), far=(0, -12), feet=((-5, 0), (3, 0))), 7, -150, 'out', flat=1, at=0); x0, y0, n0 = heap.x, heap.y, heap.n
    crescent(c, me.x + 4 * f, me.y + 1, 9, 24 + 3 * me.level, 3 + 1.6 * me.level, 40, 190, f, LV[me.level]['smear'], 4)
    def fall():
        for i in range(7): k = ((i + 1) / 7) ** 1.7; heap.y = lerp(y0, pit.y + pit.h - 1, k); heap.n = n0 * (1 + .25 * math.sin(k * math.pi)); heap.lean = -3 * k; yield
        pit.fill = True; pit.hump = min(8, n0 * .4); pit.life = 46; heap.n = 0; c.thud(pit.x, pit.y, 1.8); c.jolt = 6; jump(c, pit.x, pit.y, pit.w, 4, 2)
        for i in range(round(pit.w / 6)): c.puff(pit.x + (i - pit.w / 12) * 12, pit.y, 3, 7, LV[me.level]['dust'], 22, vu=.35)
        for g in pit.full:
            if g.hidden: continue
            if g.big: g.sinkto = 13; g.flash = 2; g.deep = 11; g.y += 2
            else: g.hidden = True; c.burst('steel', g.x, g.y, 2, 6, 1.5, lift=2.6, shape='shard', rest=26, streak=0, life=28); c.burst('ember', g.x, g.y, 2, 6, 1.5, lift=2, life=16)
    c.go(fall()); yield from to(me, P(sink=3.4, lean=.75, head=(2, 2), tilt=22, near=(10, -6), far=(11, -6), feet=((-7, 0), (5, 0))), 5, 24, 'into', go=2, flat=.7); yield from to(me, me.p, 7, 28); yield from rest(me, 9)
def geyser(c, x, y, r, h, n, level):                  # the ground stands up round him: tongues of earth, they lean out and come down
    t0 = c.t; seed = random.randrange(99)
    def d(sc, t):
        k = (t - t0) / 15
        if k > 1: return
        for i in range(n):
            a = i / n * math.tau + .3; e = math.sin(min(1, k * 1.25) ** .55 * math.pi) if k < .8 else 0; H = h * (.6 + .55 * noise2(i, seed)) * e; R = r * (.45 + .75 * k); X, Y = math.cos(a) * R, math.sin(a) * R * .45; px = {}
            if H < 2: continue
            for q in range(round(H)):
                u = q / H; w = (3.6 + level) * (1 - u) ** .7 * (1 - k * .4)
                for m in range(-round(w), round(w) + 1):
                    if soft(m + i * 9, q - (t - t0) * 2, seed) > .34 + .5 * (1 - k): px.setdefault((round(m + math.cos(a) * u * u * 9), -q + 1), ('y' if level == 3 and u > .7 else earth(m + i * 9, q, seed, .3 * u - .14 * (m > 0))))
            if px: sc.put(Cell(ink(px)), x + X, y + Y, shadow=False, z=1)
    c.each.append(d)
def lie(me, pit, heap, stages, r, flash=False):       # heavy held: down into it, the earth over him; they come to look; he comes up with all of it
    c, sp = me.c, me.sp; keys.press('heavy', stages); f = me.f; x0, y0 = me.x, me.y; me.calm = False; pit.shut = True
    yield from to(me, P(sink=2, lean=.3, near=(8, -8), far=(8, -9), feet=((-5, 0), (5, 0))), 4, 60, at=0); p0 = me.p; B = P(fall=-84, near=(3, -12), far=(5, -12), sink=1, hide=('sword', 'tip')); sp.shows = False; stick = {'on': True}
    def handle(sc, t):                                # the spade stands where he lies, that is how one knows
        if stick['on']: g = spade_px(me.level, 84, .5, t); b = LV[me.level]['blade'][0] - 1; sc.put(Cell({(x, y - 2): v for (x, y), v in {(q[0], q[1] - b): v for q, v in g.items()}.items() if y <= 1}, True), pit.x + 13 * f, pit.y + 2, shadow=False, z=1)
    c.each.append(handle)
    for i in range(8): k = ease((i + 1) / 8); me.x, me.y = lerp(x0, pit.x + 9 * f, k), lerp(y0, pit.y + 1, k); me.p = p0.mix(B, k); me.lift = -3 * k; yield
    hx, hy, n0 = heap.x, heap.y, heap.n
    for i in range(6): k = ((i + 1) / 6) ** 1.6; heap.y = lerp(hy, pit.y + 3, k); yield
    heap.n = 0; pit.fill = True; pit.hump = 5; me.hidden = True; c.thud(pit.x, pit.y, 1.1); c.dust(pit.x, pit.y, 8, 1)
    for ch in me.chains.values(): pass
    for st in range(stages):
        for i in range(11): pit.hump = 5 + 2.4 * (st + i / 11) + (math.sin(c.t * 1.3) if st else 0); (c.burst('dirt', pit.x + random.uniform(-10, 10), pit.y, 5, 1 + st, .8, lift=1, shape='chip', rest=10, glow=False) if i % 3 == 0 else None); yield
        keys.stage(st + 1)
    yield from wait(3); keys.let('heavy'); me.hidden = False; stick['on'] = False; sp.shows = True; sp.back = False; pit.fill = False; pit.hump = 0; pit.deep = 3; pit.life = 40; me.p = P(sink=0, lean=.1, near=(4, -19), far=(6, -19), feet=((-3, 0), (3, 0)), tilt=-14); sp.ang = -80; sp.at = 0; geyser(c, pit.x, pit.y, 16 + 4 * me.level, 22 + 7 * me.level, 9 + 2 * me.level, me.level); c.thud(pit.x, pit.y, 2.2); c.jolt = 9; jump(c, pit.x, pit.y, 20, 7 + 3 * me.level, 4.4); me.x = pit.x; me.y = pit.y + 2
    if flash: c.flash = 1; c.stop = 2
    for i in range(4): c.burst('dirt', pit.x, pit.y, 8, 9, 3 + .4 * me.level, lift=3.6, shape='chip', rest=26, glow=False)
    for g in list(c.foes):
        if not g.hidden and math.hypot(g.x - pit.x, (g.y - pit.y) * 1.5) < r:
            w = 1 if g.x > pit.x else -1; g.stuck = False; g.sinkto = g.deep = 0; g.crooked = 0; g.hit(2.6 * w, up=4.4, spin=20 * w, stun=40, size=1.6); c.go(after(10, _once(lambda g=g, w=w: g.wreck(1.8, 14, .4 * w)))) if not g.big else c.go(topple(c, g, w))
    for i in range(6): me.lift = 7 * math.sin((i + 1) / 6 * math.pi) - 3 * (1 - i / 5); yield
    me.lift = 0; yield from to(me, P(sink=3, lean=.4, near=(9, -4), far=(10, -5), feet=((-5, 0), (5, 0))), 5, 40, 'into'); yield from to(me, me.p, 6, 42); yield from rest(me, 9)
def b(level):
    X, Y = 58, 66; c, me, sp = actors(level, X, Y); sp.load = False; big = level == 2; f = 1
    def hole(x, w): p = Pit(c, x, Y - 5, w, 5.6 + level * .7, 0); watch(c, p); return p, Heap(c, x, Y - 5 - 13 - level, w * .95)
    def go():
        A = come(Foe_(c, 168, Y - 4, big), me, 36, -4, .5); B = come(Foe_(c, 186, Y - 6), me, 52, -5, .55); keys.say(('he knows how to do this', 'the big one comes. he digs', 'the old digger tooth: two spadefuls at once')[level - 1]); yield from me.stand(8); pit, heap = hole(X + 32, 13 + level); keys.say('light: a spadeful in their faces, a deeper hole')
        if level == 3: W = come(Foe_(c, -8, Y + 2), me, -20, 1, 1.0)
        for i in range((2, 3, 2)[level - 1]): yield from scoop(me, pit, heap, 1 if level < 3 else 1.7)
        if level == 3: c.go(strike(W, me, 1))
        A.speed, B.speed = 1.3, 1.3; keys.say('light held: he digs on, and they fall in'); yield from trench(me, pit, heap, 34 if level < 3 else 44, 34 if level < 3 else 30); yield from me.stand(2); keys.say('heavy: all of it back, over them' if not big else 'heavy: the big one is in it to the hips'); yield from shovel(me, pit, heap)
        C, E = come(Foe_(c, -12, Y - 8), me, -30, -7, .9), come(Foe_(c, 188, Y), me, 40, 2, .9); keys.say('and a new one, for himself'); p2, h2 = hole(me.x - 31, 16 + level); me.dir = 'left'; p2.deep = 0; yield from scoop(me, p2, h2, 2, level > 1); p2.full = []; p2.has = lambda f: False
        for q, dx in ((C, -24), (E, 25)): q.way = lambda dx=dx: (p2.x + dx, p2.y + 4); q.speed = 1.5
        if level == 3 and not W.hidden: W.way = lambda: (p2.x - 10, p2.y + 13); W.speed = 1.2
        keys.say('heavy held: he lies in it. they come to look'); yield from lie(me, p2, h2, 2 if level < 3 else 3, 44 + 6 * level, level == 3); me.dir = 'right'
        if big and not A.hidden: c.go(topple(c, A, 1))
        yield from limp(me, X - me.x, Y - me.y, run=True, turn=False) if abs(X - me.x) > 2 else iter(()); me.x, me.y = X, Y; yield from me.stand(4)
    return c.film(go(), n=240)
# c: the meadow rolled up
def cyl(r, H, ax, e1, e2, spin, level, full=(), t=0):
    """a roll of turf: axis ax, e1 and e2 across it; earth outside, the end toward +ax shows the spiral. px round its middle"""
    buf = {}; CAM = (0, .857, .514); SUN = (-.5, .28, .85); dt = lambda a, b: sum(p * q for p, q in zip(a, b)); G = max(.8, r / 11)
    def splat(p, c):
        x, y = round(p[0]), round(p[1] * D - p[2]); z = dt(p, CAM)
        if (x, y) not in buf or buf[x, y][0] < z: buf[x, y] = (z, c)
    N = max(12, int(r * 9))
    for i in range(N):
        a = i / N * math.tau; ca, sa = math.cos(a), math.sin(a); n = tuple(e1[j] * ca + e2[j] * sa for j in range(3))
        if dt(n, CAM) < -.05: continue
        lit = dt(n, SUN); w = (a + spin) % math.tau; k = int(w * r / 2.4)
        for s in range(-int(H * 2), int(H * 2) + 1):
            h = s / 2; rag = H - 1.6 * noise2(k, 1 if s > 0 else 2, 7)
            if abs(h) > rag: continue
            q = soft(int(w * r), int(h) + 40, 5) + lit * .42 - .16; c = 'g' if abs(h) > rag - 1.4 and k % 3 else 'e' if noise2(k, int(h / 5), 8) > .955 else 'k' if q < .2 else 'w' if q < .47 else 'u' if q < .86 else 'o'; splat(tuple(ax[j] * h + n[j] * r for j in range(3)), c)
    if dt(ax, CAM) > .02:
        for i in range(-int(r * 2), int(r * 2) + 1):
            for j in range(-int(r * 2), int(r * 2) + 1):
                x, y = i / 2, j / 2; rho = math.hypot(x, y)
                if rho > r: continue
                th = (math.atan2(y, x) + spin) % math.tau; T = 3.4 if level < 3 else 3.8; q = ((r - rho) / T + th / math.tau) % 1; c = 'k' if rho < 1 or q > .84 else ('u' if y > 0 else 'w') if q < .36 else ('l' if y > -r * .2 else 'g') if q < .74 else 'g'
                if level == 3 and q > .84 and rho > 1 and (th * 3 + t * .2) % 6.3 < 2: c = 'y'
                splat(tuple(ax[m] * H + e1[m] * x + e2[m] * y for m in range(3)), c)
    return {q: c for q, (_, c) in buf.items()}
class Turf:                                           # the roll: x its middle on the ground, r how thick; behind it the bare strip from x0
    def __init__(s, me, x, h): s.me, s.c, s.x0, s.x, s.y, s.h, s.f, s.r, s.len, s.spin, s.full, s.mode, s.k, s.life, s.on, s.seed, s.tilt, s.lay = me, me.c, x, x, me.y, h, me.f, 4.6, 0, 0, [], 'roll', 0, None, True, random.randrange(99), 0, None; me.c.each.insert(0, s.bare); me.c.each.append(s.draw)
    def go(s, d): s.x += d * s.f; s.len += d; s.r = math.sqrt(4.6 ** 2 + s.len * 2.5 * (1 + .12 * s.me.level)); s.spin += d / s.r * s.f
    def bare(s, sc, t):
        if s.life is not None: s.life -= 1
        if s.life is not None and s.life <= 0 or abs(s.x - s.x0) < 2: return
        a, b = sorted((s.x0, s.edge if hasattr(s, 'edge') else s.x)); px = {}; h = s.h; fade = 1 if s.life is None else min(1, s.life / 26)
        for x in range(round(a), round(b) + 1):
            e = min(1, (min(x - a, b - x) + 2) / 3) ; T, B = round(-h * e - 1.2 * noise2(x // 3, 1, s.seed)), round(h * e + 1.2 * noise2(x // 3, 2, s.seed)); px[x, T - 1] = 'g'; px[x, B + 1] = 'w'; px[x, B + 2] = 'g' if noise2(x, 3, s.seed) > .4 else 'w'
            for y in range(T, B + 1): q = y - T; c = earth(x, y * 1 + 30, s.seed, -.06); px[x, y] = 'k' if q == 0 else 'u' if q == 1 else 'w' if q == 2 else 'w' if int(x + y * .5 + 90) % 11 == 0 else 'e' if noise2(x // 2, y, s.seed) > .985 else c
        torn = lambda px: px if fade == 1 else {q: v for q, v in px.items() if soft(q[0], q[1] * 2, s.seed) < fade * 1.15}; sc.flat(Cell(torn(px)), 0, s.y)
        if s.lay:                                     # rolled out again further on: a tongue of turf lying on the grass, its edges raised
            a, b = sorted(s.lay); px = {}
            for x in range(round(a), round(b) + 1):
                T, B = round(-h - 1.5 * noise2(x // 3, 5, s.seed)), round(h + 1.5 * noise2(x // 3, 6, s.seed)); px[x, T] = 'k'; px[x, T + 1] = 'g'; px[x, B] = 'u' if noise2(x // 2, 1) > .3 else 'w'; px[x, B + 1] = 'k'
                for y in range(T + 2, B): px[x, y] = 'g' if (x * 3 + s.seed) % 7 == 0 and (y + x) % 6 < 3 or (x - round(a)) % 17 == 0 and y % 5 else 'l'
            sc.flat(Cell(torn(px)), 0, s.y)
    def axes(s):
        if s.mode == 'roll': return (0, 1, 0), (1, 0, 0), (0, 0, 1)
        if s.mode == 'rise': a = math.radians(90 * s.k); return (0, math.cos(a), math.sin(a)), (1, 0, 0), (0, -math.sin(a), math.cos(a))
        a = math.radians(90 * s.k); f = s.f; return (math.sin(a) * f, 0, math.cos(a)), (math.cos(a) * f, 0, -math.sin(a)), (0, -1, 0)
    def draw(s, sc, t):
        if not s.on: return
        ax, e1, e2 = s.axes(); H = s.h / D; up = abs(ax[2]) * H + s.r * math.sqrt(max(0, 1 - ax[2] ** 2)); x = s.x + (ax[0] * H * 1.0 if s.mode == 'fall' else 0); y = s.y; g = cyl(s.r, H, ax, e1, e2, s.spin, s.me.level, t=t); out = {}
        E = (ax[0] * H, ax[1] * H * D - ax[2] * H)
        for i, f in enumerate(s.full):                # who lies in it looks out at the end: claws and eyes between the layers, going round
            a = s.spin + i * 2.4; q = CRAB('hurt')[-1].px; cx, cy = E[0] + math.cos(a) * s.r * .42 * (1 - abs(ax[0])), E[1] + math.sin(a) * s.r * .42 * (abs(ax[1]) + .5 * abs(ax[2])); p = turned({(u, v + 9): c for (u, v), c in q.items()}, (0, 0), math.degrees(a))
            for (u, v), c in p.items():
                d = math.hypot(u + cx - E[0], (v + cy - E[1])); 
                if d < s.r + 4 and (d > s.r * .82 or soft(u + 30, v + 30, 5 + i) > .5): out[round(u + cx), round(v + cy)] = c
        body = ink({**g, **{q: c for q, c in out.items()}}); w = [q[0] for q in g]; sc.flat(Cell({(u, v): 'g' for u in range(min(w), max(w) + 4) for v in range(-round(s.h) if s.mode == 'roll' else -4, round(s.h) + 3 if s.mode == 'roll' else 6)}), x, y); sc.put(Cell(body), x, y, lift=up, shadow=False, z=s.h * .55 if s.mode == 'roll' else 3)
    def take(s):                                      # who stands before it goes in; the big one is pushed, and leans back over it
        for f in list(s.c.foes):
            if f.hidden or f in s.full or abs(f.y - s.y) > s.h + 5: continue
            d = (f.x - s.x) * s.f
            if f.big:
                if d < s.r + 9 and d > -4: f.x = s.x + (s.r + 9) * s.f; f.way = None; f.held_ = True; f.crooked = 15 * s.f; f.steps += 1
            elif -6 < d < s.r + 6: s.full.append(f); f.hidden = True; s.c.burst('spark', f.x, f.y, 8, 7, 2, lift=1.2, life=12); s.c.burst('dirt', f.x, f.y, 4, 6, 1.6, lift=2, shape='chip', rest=16, glow=False); s.c.jolt = max(s.c.jolt, 3)
LOW = P(sink=2.6, lean=.35, tilt=10, near=(4, -5), far=(6, -5), feet=((-5, 0), (3, 0))); SHV = P(sink=3.4, lean=.85, head=(2, 2), tilt=20, near=(9, -4), far=(10, -4), feet=((-9, 0), (3, 0)))
def lag(me): return 10 + LV[me.level]['blade'][1] - 4      # from him to the back of the roll
def shove_(me, tf, d=18, first=False):                # light: under the turf, and a push; it rolls itself up
    c, sp = me.c, me.sp; keys.tap('light'); sp.back = False; yield from to(me, LOW, 6, 9, 'out', flat=.5, at=0 if not first else 0); a, m0 = tf.x, me.x
    for i in range(6):
        k = EASE['out']((i + 1) / 6); me.p = LOW.mix(SHV, min(1, k * 1.5)); x = tf.x; tf.go(d * k - abs(tf.x - a)); me.x = tf.x - (tf.r * .8 + lag(me)) * me.f if not first else lerp(m0, tf.x - (tf.r * .8 + lag(me)) * me.f, k); tf.take(); c.burst('dirt', tf.x - tf.r * me.f, tf.y + random.uniform(-6, 6), 2, 2, 1.6, lift=1.6, shape='chip', rest=16, glow=False); yield
    c.jolt = max(c.jolt, 2); yield from wait(3)
def push_on(me, tf, d, n):                            # light held
    c, sp = me.c, me.sp; keys.press('light'); sp.back = False
    for i in range(n): w = i / 13 * math.tau; me.p = P(sink=3 + .5 * abs(math.sin(w)), lean=.8 + .06 * math.sin(w), head=(2, 2), tilt=20, near=(9, -4), far=(10, -4), feet=((5 * math.cos(w) - 3, -1.4 * max(0, -math.sin(w))), (-5 * math.cos(w) - 2, -1.4 * max(0, math.sin(w))))); tf.go(d / n); me.x = tf.x - (tf.r * .8 + lag(me)) * me.f; tf.take(); (c.burst('dirt', tf.x - tf.r * me.f, tf.y + random.uniform(-8, 8), 2, 2, 1.5, lift=1.4, shape='chip', rest=16, glow=False) if i % 3 == 0 else None); (c.dust(me.x - 6 * me.f, me.y, 5, me.f) if i % 7 == 0 else None); yield
    keys.let('light')
def boot(me, tf, far):                                # heavy: his boot on it, it runs ahead and rolls itself out, and at the end they come out of it
    c, sp = me.c, me.sp; keys.tap('heavy'); f = me.f; yield from to(me, P(sink=.6, lean=-.3, tilt=-8, near=(-2, -10), far=(0, -10), feet=((-3, 0), (0, -5))), 7, -60, 'out', flat=1); yield from to(me, P(sink=2, lean=-.45, tilt=-10, near=(-4, -9), far=(-2, -10), feet=((-3, 0), (12, -5))), 2, -80, 'line', go=5); c.thud(tf.x - tf.r * f, tf.y, 1.2); tf.edge = tf.x; r0, x0 = tf.r, tf.x; tf.mode = 'roll'
    def run():
        n = 17
        for i in range(n):
            k = EASE['line']((i + 1) / n) ** .85; o = tf.x; tf.x = x0 + far * k * f; tf.r = max(2.2, r0 * math.sqrt(1 - k * .96)); tf.spin += (tf.x - o) / tf.r; tf.lay = (x0, tf.x); c.dust(tf.x - tf.r * f, tf.y + random.uniform(-6, 6), 5, f)
            for g in c.foes:
                if g.hidden or g in tf.full or abs(g.y - tf.y) > tf.h + 5 or not 0 < (g.x - tf.x) * f < tf.r + 9: continue
                if g.big: g.crooked = 0; c.go(topple(c, g, f)); g.hit(1.6 * f, stun=20, size=1.5)
                else: g.hit(3 * f, up=2.6, stun=30, spin=20 * f)
                break
            yield
        tf.on = False; c.jolt = 6; c.thud(tf.x, tf.y, 1.5); tf.life = 44; jump(c, tf.x, tf.y, 7, 4, 2.6)
        for i, g in enumerate(tf.full): g.hidden = False; g.x, g.y = tf.x, tf.y + (i - len(tf.full) / 2 + .5) * 7; g.lift = 3; g.hit((3 + .9 * i) * f, (i - len(tf.full) / 2 + .5) * .3, up=3.6, stun=40, spin=24 * f, size=1.4); c.go(after(11 + i * 3, _once(lambda g=g: g.wreck(1.8, 13, f))))
        for g in list(c.foes):
            if not g.hidden and g not in tf.full and g.hits and not g.big: c.go(after(9, _once(lambda g=g: g.wreck(1.6, 12, f))))
    c.go(run()); yield from to(me, me.p, 5, -80); yield from rest(me, 11)
def stand_up(me, tf, stages, flash=False):            # heavy held: the spade under its edge, up it goes on its end; let go, and it falls
    c, sp = me.c, me.sp; keys.press('heavy', stages); f = me.f; sp.back = False; p0 = me.p; H = P(sink=.4, lean=.3, head=(1, -1), tilt=-14, near=(9, -16), far=(10, -17), feet=((-6, 0), (4, 0))); a0 = sp.ang; tf.edge = tf.x; tf.mode = 'rise'
    for st in range(stages):
        for i in range(9): k = (st + ease((i + 1) / 9)) / stages; me.p = LOW.mix(H, k); sp.ang = lerp(a0, -26, k); sp.flat = .5; tf.k = k; me.calm = False; me.tremble = st; (c.burst('dirt', tf.x, tf.y, 4 + 20 * k, 2, 1, lift=.5, shape='chip', rest=14, glow=False) if i % 3 == 0 else None); yield
        keys.stage(st + 1); c.jolt = max(c.jolt, 2)
    yield from wait(5); keys.let('heavy'); me.tremble = 0; tf.mode = 'fall'; tf.k = 0; L = tf.h / D * 2; g = to(me, P(sink=3, lean=.9, head=(2, 2), tilt=18, near=(11, -10), far=(12, -11), feet=((-8, 0), (5, 0))), 9, 0, 'into', go=4)
    for i in range(9): tf.k = ((i + 1) / 9) ** 2.2; next(g, None); yield
    x = tf.x + L * .5 * f; c.thud(x, tf.y, 2.4); c.jolt = 9; cracks(c, x, tf.y, L * .8, 9, 40, me.level == 3); tf.on = False; tf.life = 40; jump(c, x, tf.y, L * .55, 9 + 4 * me.level, 3.8); [c.puff(tf.x + L * q * f, tf.y + 2, 4, 8, LV[me.level]['dust'], 24, vu=.35, vx=.4 * f) for q in (.1, .5, .9)]
    if flash: c.flash = 1; c.stop = 2
    p = Pit(c, x, tf.y, L * .52, tf.h * .55, .4, 46)
    for h in list(c.foes):
        if h in tf.full or not h.hidden and -8 < (h.x - tf.x) * f < L + 13 and abs(h.y - tf.y) < tf.h + 6: h.hidden = False; h.y = tf.y if h in tf.full else h.y; h.x = x + random.uniform(-10, 10) if h in tf.full else h.x; h.crooked = 0; h.wreck(1.9, 14, .3 * f)
    yield from to(me, me.p, 12, 4); yield from rest(me, 11)
def c_(level):
    X, Y, h = 26, 52 if level < 3 else 46, (8, 10, 12)[level - 1]; c, me, sp = actors(level, X, Y); big = level == 2
    def go():
        first = X + lag(me) + 2; A = Foe_(c, first + 30, Y); B = come(Foe_(c, 184, Y + 3), me, 92, 2, .6); G = come(Foe_(c, 190, Y, True), me, 84, 0, 1.0) if big else None; B.speed = .9 if not big else 0; B.way = (X + 112, Y + 1); keys.say('under the turf, and the meadow comes along'); yield from me.stand(9 if level < 3 else 4)
        if big: B.x = first + 44
        W = come(Foe_(c, -12, Y + 6), me, -20, 2, 1.1) if level == 3 else None
        keys.say('light: a push. it rolls up, and they with it'); tf = Turf(me, first, h); yield from shove_(me, tf, 17, True); yield from shove_(me, tf, 17); c.go(strike(W, me, 1)) if W else None
        if level > 1: yield from shove_(me, tf, 15)
        keys.say('light held: he walks, and it gets thicker'); keys.stick(1); yield from push_on(me, tf, 24 if level == 1 else 16, 26 if level == 1 else 18); keys.stick(); E = come(Foe_(c, 188, Y - 2), me, 74, -1, 2.2) if level == 3 else None; keys.say('heavy: a kick. it rolls out and throws them' if not big else 'heavy: it rolls out under the big one'); yield from boot(me, tf, 40 if level == 1 else 36)
        yield from to(me, me.rest, 3, LV[level]['rest']); me.dir = 'left'; y2 = Y + (22 if level < 3 else 26); K, M = Foe_(c, 14, y2 + 2, big), Foe_(c, -10 if big else 34, y2 - 1); come(K, me, -72, 1, .5); come(M, me, -56, -1, .6); T2 = {1: 0, 2: 0, 3: 0}
        yield from limp(me, max(-14, 98 - me.x), y2 - me.y, run=True, turn=False); keys.say('light: and back again'); tf = Turf(me, me.x - lag(me) - 2, h); yield from shove_(me, tf, 15, True); yield from shove_(me, tf, 15) if level == 2 else iter(()); keys.say('heavy held: up on its end, and down on them'); K.way = lambda: (tf.x - 24, y2 + 1); K.speed = 1.2; (setattr(W, 'way', lambda: (tf.x - 20, y2 + 6)), setattr(W, 'speed', 1.6)) if W else None; yield from stand_up(me, tf, 2 if level < 3 else 3, level == 3)
        yield from limp(me, X - me.x, Y - me.y, run=True); me.dir = 'right'; yield from me.stand(4)
    return c.film(go(), n=240)
SCENES = dict(arms=arms, a=a, b=b, c=c_); LEVELS = {}
if __name__ == '__main__':
    from PIL import Image
    o = Image.new('RGB', (440, 200), RGB['l'])
    for l in (1, 2, 3):
        for j, (a, fl) in enumerate(((0, 1), (45, 1), (90, 1), (-128, 1), (164, 1), (0, .55), (10, .2))):
            for (x, y), v in spade_px(l, a, fl, 10).items(): o.putpixel((max(0, min(439, 32 + j * 62 + x)), max(0, min(199, 35 + (l - 1) * 65 + y))), RGB[v])
    o.resize((1320, 600), 0).save('../../../scratch/zombie/spade/look.png')
