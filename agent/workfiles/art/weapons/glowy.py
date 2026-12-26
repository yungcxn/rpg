# glowy.py: the courier's light blade with a hooded lamp for a guard, three levels (glass, gold, fire) and its sets: a one line, b out of the hand, c the hood
from arms import *
import keys
from show import halves, burn
def fx(c, n, fn): t0 = c.t; c.each.append(lambda sc, t: fn(sc, t - t0) if 0 <= t - t0 < n else None)
def later(c, n, fn):
    def g():
        for _ in range(n): yield
        fn()
    c.go(g())
def clamp(v, a=0., b=1.): return max(a, min(b, v))
RAY = {1: 'Wyyb', 2: 'Wsso', 3: 'Wsor'}                 # core to rim of its light
EDGE = {1: 'n', 2: 'w', 3: 'w'}; REACH = (22, 28, 35)
# ---- the weapon: u from the hand to the tip, v across; up -1 or 1 the side the sky is on
@functools.lru_cache(maxsize=6000)
def blade(l, ang, beat, heat, shut, glow, long):        # ang by 3 degrees, beat 0..7 its own clock, heat 0..3 thirds of it white hot, shut: the hood is down, glow 0..4 what shows through the slits, long: px more
    cold, heat = heat >= 10, heat % 10; sky = -1 if math.cos(math.radians(ang)) >= 0 else 1; L = REACH[l - 1] + long; B = (7, 9, 10)[l - 1]
    def f(u, v):
        v = v * -sky; a = abs(v)                        # plus v is the lit side from here
        if -5 <= u < 0: return ('u' if int(u) % 2 else 'w') if a < 1.1 else None
        H = (2.6, 3.4, 3.6)[l - 1]
        if 0 <= u < B - 1:                              # the lamp: plate, glass, plate; the hood a cap on the sky side
            if u < 1.1: return ('b', 'u', 'w')[l - 1] if a < H + 1.2 else None
            if a > H: return ('b', 'u', 'w')[l - 1] if H < v < H + 1.3 and 1.6 < u < B - 2.6 else None
            if a > H - 1: return ('n', 'w', 'w')[l - 1]
            if shut and int(u) % 2 == 0: return 'k'
            if shut: return ('u', 'o', 's', 's', 'W')[glow]
            return 'W' if a < 1 and 2 < u < B - 2.5 else 's'
        if B - 1 <= u < B + (.4, .8, 1)[l - 1]: return ('b', 'u', 'w')[l - 1] if a < H + (0, .6, 1)[l - 1] else None
        if l == 2 and 2 < a < 9.4 and abs(u - B + .5 - (a - 2) * .8) < 1.5 - (a > 8) * .7: return 's' if v > 0 else 'o'           # two shutters stand open
        if l == 3 and 2.4 < a < 13:                     # the swift's wings, swept toward the tip
            q = a - 2.4; w = q * .5 + q * q * .085 + B - 2.5
            if abs(u - w) < 2.8 * (1 - q / 11) + .3: return 'o' if u > w + .4 else 'r'
        if u < B or u > L: return
        k = (u - B) / (L - B); wave = math.sin(u * .55 - beat * math.pi / 4)
        w = (1.9 - .5 * k if k < .8 else 1.5 * (1 - k) / .2 + .3) if l == 1 else (1.5 + 2 * math.sin(k * 2.4) if k < .7 else 3.4 * (1 - k) / .3 + .2) if l == 2 else (2.2 + 1.9 * math.sin(k * 2.7) + wave * (.4 + .9 * k)) * (1 if k < .72 else (1 - k) / .28 + .12)
        if a > w: return
        if shut and k > glow / 4 * 1.05: return ('b', 's', 's')[l - 1] if a < .6 and int(u + beat) % 7 < 2 else (('b', 'u', 'r')[l - 1] if v > w - 1.6 else ('n', 'w', 'w')[l - 1])
        if cold and k >= heat / 3 and l == 3 and a < .8 and int(u * .7 + beat) % 5 < 2: return 's'
        if cold and k >= heat / 3: return (('y', 's', 'o')[l - 1] if v > w - 1.1 else ('b', 'o', 'w')[l - 1] if v > -w + 1.1 else ('b', 'u', 'r')[l - 1])
        hot = k < heat / 3; run = l == 1 and int(u - B) % 16 in (beat * 2, beat * 2 + 1)
        if l == 1: return 'W' if v > w - 1.2 or run or hot and v > -.4 else 's' if hot else 'y' if v > -w + 1 else 'b'
        if l == 2: return 'W' if a < (.9 + hot * 1.2) * (1 - k * .5) else 's' if a < w - (0 if hot else .9) else 'o'
        return 'W' if a < w * (.72 if hot else .34) else 's' if a < w * (.9 if hot else .62) else 'o' if a < w - .9 or hot else 'r'
    px = blob(f, ang, (L + 2, 12))
    if l > 1 and not shut and not (cold and heat < 2):    # flames let go of its back and go up, never even
        a = math.radians(ang); R = []
        for i in range((0, 0, 3, 5)[l]): q = (i * 7 + beat * 2) % (L - B - 3) + B + 2; R.append((math.cos(a) * q, math.sin(a) * q - (1, 2)[l - 2], (0, 0, 7, 13)[l] * (.5 + .5 * math.sin(beat * math.pi / 4 + i * 2.2) ** 2), 3 + l))
        px = {**ink(tongues(R, beat, l)), **px}
    return px
def tongues(R, t, l, tone=None):                        # flames: R of (x, y, height, width) roots; all are one body, light within
    Q = tone or ('Wyb' if l == 1 else 'Wso' if l == 2 else 'Wsor'); out = {}
    n = len(Q)
    for m in range(n - 1, -1, -1):
        g = 1 - (n - 1 - m) * .24
        for i, (x, y, H, w) in enumerate(R):
            h = H * g * (1 - .12 * (n - 1 - m))
            if h < 1.2: continue
            for j in range(-2, math.ceil(h) + 1):
                k = clamp(j / h); W = w * (g - .1 * (n - 1 - m)) * (1 - k) ** .75 * (.72 + .5 * math.sin(k * 3 + .4)) / 2 * (.45 if j < -1 else .8 if j < 0 else 1); o = math.sin(j * .42 - t * .8 + i * 1.7 + x * .13) * 2.1 * k * min(1, H / 9)
                for d in range(math.ceil(x + o - W), math.floor(x + o + W) + 1): out[d, round(y - j)] = Q[m]
    return out
def spline(P, step=.7):                                 # points of a smooth way through P
    out = []; Q = [tuple(2 * a - b for a, b in zip(P[0], P[1]))] + list(P) + [tuple(2 * a - b for a, b in zip(P[-1], P[-2]))]
    for a, b, c, d in zip(Q, Q[1:], Q[2:], Q[3:]):
        n = max(2, math.ceil(math.dist(b, c) / step))
        for i in range(n): t = i / n; out.append(tuple(.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - s) * t * t + (3 * q - p - 3 * r + s) * t ** 3) for p, q, r, s in zip(a, b, c, d)))
    return out + [tuple(P[-1])]
def stroke(P, wide, tone):                              # a way as a drawn band: wide(s) px at 0..1 along it, tone(s, v) with v -1..1 across, plus is left of the way
    D = [P[0]]
    for a, b in zip(P, P[1:]): m = math.ceil(math.dist(a, b) / .7) or 1; D += [(lerp(a[0], b[0], i / m), lerp(a[1], b[1], i / m)) for i in range(1, m + 1)]
    P = D; out = {}; n = len(P)
    for i in range(n):
        a, b = P[max(0, i - 2)], P[min(n - 1, i + 2)]; d = math.dist(a[:2], b[:2]) or 1; nx, ny = (b[1] - a[1]) / d, -(b[0] - a[0]) / d; s = i / max(1, n - 1); w = wide(s) / 2; m = max(1, math.ceil(w * 3))
        if w <= 0: continue
        for j in range(-m, m + 1):
            v = j / m; q = round(P[i][0] + nx * v * w), round(P[i][1] + ny * v * w); c = tone(s, v)
            if c and (q not in out or abs(v) < out[q][0]): out[q] = abs(v), c
    return {q: c for q, (_, c) in out.items()}
class Glow:
    def __init__(s, l): s.l, s.reach = l, REACH[l - 1]; s.heat = 0; s.shut = False; s.glow = 0; s.long = 0; s.flare = 0; s.t = 0; s.cold = False
    def draw(s, h, at, ang): return {(x + at[0], y + at[1]): c for (x, y), c in blade(s.l, round(ang / 3) * 3 % 360, s.t // 2 % 8, s.heat + 10 * s.cold, s.shut, s.glow, round(s.long)).items()}
    def light(s, h, at, ang): return {q: c for q, c in s.draw(h, at, ang).items() if c in ('Wsoyr' if not s.shut else 'Wsouwrbn')}
    def live(s, h):
        s.t += 1; s.flare *= .86; c = h.c
        if h.hidden: return
        x, y, up = h.tip() if h.held else (h.x, h.y, 8)
        if c.day is not None and h.held: c.light(h.x + (x - h.x) * .6, h.y, ((30, 40, 50)[s.l - 1] if not s.shut else 9 + 3 * s.glow) + 34 * s.flare)
        if not h.held or s.shut: return
        if s.l == 1 and s.t % 9 == 0: motes(c, x, y, up, 1, 1)
        if s.l == 2 and s.t % 5 == 0: motes(c, lerp(h.x, x, .7), y, up * .8 + 2, 2, 1)
        if s.l == 3 and s.t % 2 == 0: motes(c, lerp(h.x, x, random.uniform(.5, 1)), y, up * .9 + 2, 3, 1)
def motes(c, x, y, up, l, n=1, spread=2):               # what it sheds by itself: a sliver of glass light that sinks | a gold spark that climbs | a feather of fire that sails
    for _ in range(n):
        X, U = x + random.uniform(-spread, spread), max(1, up + random.uniform(-spread, spread))
        if l == 1: c.bit(X, y, U, random.uniform(-.2, .2), 0, -.08, .02, 18, 'WWyb', shape='dot', streak=0, rest=6)
        elif l == 2: c.bit(X, y, U, random.uniform(-.3, .3), 0, random.uniform(.3, .8), 0, 18, 'Wssou', streak=3, sway=.3)
        else: c.bit(X, y, U, random.uniform(-.7, .1), 0, random.uniform(.4, 1.1), .012, 24, 'Wsoorw', shape='shard', streak=0, sway=.5)
def spray(c, x, y, up, l, way=0, n=8, power=2.4):       # off a blow, by level
    if l == 1: c.burst('Wyyb', x, y, up, n, power, way, 110, lift=1, life=14, shape='shard', streak=0, rest=10)
    elif l == 2: c.burst('Wssou', x, y, up, n, power, way, 120, lift=1.5, life=18, streak=5); c.burst('ssou', x, y, up, n // 3, power * .6, way, 140, lift=2, life=22, shape='flake', rest=8)
    else: c.burst('Wsoorw', x, y, up, n, power * 1.1, way, 130, lift=1.8, life=24, shape='quill', streak=0, rest=10); c.burst('ember', x, y, up, n // 2, power, way, 160, lift=2.4, life=22)
class Courier(Hero):                                    # the blade never leaves his hand but when he throws it
    CAR = {1: (42, (7, -6), None), 2: (-52, (8, -6), None), 3: (-146, (1, -8), True)}; RUN = {1: (24, (6, -6), None), 2: (-34, (8, -7), None), 3: (-164, (0, -8), True)}
    def __init__(s, c, x, y, level, dir='right'): super().__init__(c, x, y, level, dir); s.weapon = Glow(level); s.l = level; s.held = True; s.empty = False; s.bear(1, 'idle', 0); s.ang = s.want()[0]
    def want(s, run=False):
        a, hand, back = (s.RUN if run else s.CAR)[s.l]
        return (-68, (7, -7), True) if s.dir == 'up' else ((128, 136, 142)[s.l - 1], (-9, -7), False) if s.dir == 'down' else (a, hand, back)
    def bear(s, k, act, i, run=False):
        a, hand, back = s.want(run); s.act, s.i = act, i; s.held = not s.empty; s.reel = back; j = math.sin(s.t * (.9 if run else .5 if act != 'idle' else .22)) * (1.2 if act == 'idle' else 2); s.own = (hand[0], hand[1] + round(abs(j) * .5)); s.shift = (0, 0)
        d = (a - s.ang + 180) % 360 - 180; s.ang += max(-24, min(24, d * .34)) + j * .7; s.weapon.long *= .6
    def stand(s, n, dir=None):
        s.dir = dir or s.dir; s.lift = 0
        for k in range(n): s.bear(k, 'idle', s.t // 20 % 2); yield
    def go(s, dx=0, dy=0, run=False, face=None):
        v = 3.5 if run else 2; s.toward(s.x + dx, s.y + dy); s.dir = face or s.dir; n = max(1, round(math.hypot(dx, dy) / v))
        for k in range(n):
            s.x += dx / n; s.y += dy / n; s.bear(k, 'run' if run else 'move', k * (5 if run else 4) // 12 % 6, run)
            if run and k % 7 == 0: s.c.dust(s.x - 5 * s.f, s.y, 4, s.f)
            yield
        s.act = 'idle'
    def away(s, n=2): yield from s.stand(n)
    def roll(s, dx=60, n=14): s.reel = None; s.own = None; yield from super().roll(dx, n); s.ang = s.want()[0]
    def play(s, *beats):
        for b in beats:
            e = getattr(b, 'back', None); g = super().play(b)
            for _ in range(b.n): next(g); s.held = b.show and not s.empty; a = s.ang % 360; s.reel = e if e is not None else True if s.dir == 'up' or s.dir != 'down' and 185 < a < 300 else None; s.weapon.long *= .7; yield
            for _ in g: yield
    def hurt(s, dx=-12):
        s.flash = 2; s.act, s.i = 'hurt', 0; s.own = (5, -6); s.c.jolt = 3; s.c.stop = 2; s.weapon.flare = -.6
        for k in range(9): s.x += dx * (.3, .22, .16, .12, .08, .05, .04, .02, .01)[k]; yield
        s.own = None
    def draw(s, sc):                                    # by night what his own lamp shines on is seen
        q = sc.put; W = s.weapon; lit = s.c.day is not None and (s.held and not W.shut or W.flare > .3 or any(math.hypot(s.x - x, (s.y - y) * 1.6) < r for x, y, r in s.c.seen))
        if lit: sc.put = lambda cell, *a, **k: q(Cell(cell.px, True), *a, **k)
        super().draw(sc); sc.put = q
def bt(*a, back=None, **k): b = Beat(*a, **k); b.back = back; return b
def fwd(h): return {'up': (0, -.72), 'down': (0, .72)}.get(h.dir, (h.f, 0))
def front(h, reach, wide=12, back=2):
    dx, dy = fwd(h); q = [((g.y - h.y) / dy if dy else (g.x - h.x) * dx, abs(g.x - h.x if dy else g.y - h.y), i, g) for i, g in enumerate(h.c.foes) if not g.hidden]; return [g for a, s, _, g in sorted(q, key=lambda e: e[:3]) if -back <= a <= reach + g.w * .6 and s <= wide]
def push(h, g, v, up=0, stun=14, **k): dx, dy = fwd(h); g.hit(v * dx, v * dy, up, stun, **k)
def come(f, h, d=18, speed=.6): f.speed = speed; f.way = lambda: (h.x + (d if f.x > h.x else -d), h.y + (f.y - h.y) * .3)
def lamplit(c):                                         # by night a foe is seen as by day where light falls on it
    for f in c.foes:
        if hasattr(f, 'dark'): continue
        f.dark = f.cell; f.cell = (lambda f=f: Cell(f.dark().px, any(math.hypot(f.x - x, (f.y - y) * 1.6) < r for x, y, r in c.seen)))
class Land(Field2):
    def __init__(s, *a, **k):
        super().__init__(*a, **k); q = s.sc.flat
        if s.place != 'grass': s.sc.flat = lambda cell, x, y: q(Cell({p: 'n' for p in cell.px}, cell.glow) if set(cell.px.values()) == {'g'} else cell, x, y); w = s.sc.put
        if s.place != 'grass': s.sc.put = lambda cell, x, y, lift=0, flip=False, shadow=True, z=0: w(cell, x, y, lift, flip, False, z)
    def thud(s, x, y, size=1, turf=None): super().thud(x, y, size, s.place == 'grass' if turf is None else turf)
def Night(ground='grass'):                              # a night darker than the kit's by one step, so that three tones of light can fall on it: the day's grass, dusk, dark
    c = Land(ground, night=True); c.seen = []; dusk = c.sc.ground.load(); c.sc.ground = c.sc._dark(c.sc.ground); D, G = c.day.load(), c.sc.ground.load()
    for x in range(c.sc.ground.width):
        for y in range(c.sc.ground.height):
            if BACK.get(D[x, y]) == 'g': G[x, y] = RGB['k'] if (x + y) % 2 else G[x, y]
    c.dusk = dusk; c.light = lambda x, y, r: c.seen.append((x, y, r)); day = c.day.load()
    def fall(sc, t):
        out = {}
        for x, y, r in c.seen:
            r2 = r * 1.45
            for a in range(-round(r2), round(r2) + 1):
                for b in range(-round(r2 * .62), round(r2 * .62) + 1):
                    u, v = round(x) + a, round(y) + b
                    if not (0 <= u < sc.w and 0 <= v < sc.h): continue
                    q = math.hypot(a, b * 1.6) / r
                    if q < 1 and kept(u, v, 1.7 - q * 1.7): out[u, v] = BACK.get(day[u, v], 'g')
                    elif q < 1.45 and out.get((u, v)) is None and kept(u, v, 3.2 - q * 2.2): out[u, v] = BACK.get(dusk[u, v], 'n')
        out and sc.now['flat'].insert(0, (Cell(out, True), 0, 0)); c.seen.clear()
    fall.stays = True; c.each.insert(0, fall); return c
def scorch(c, P, l, n=56, y0=0):                        # the ground under it, by level: grass bleached in slivers | a singed trail that glows | the line burnt in, its rim alive
    seed = random.randrange(99); D = {}; low = 'g' if c.place == 'grass' else 'w'
    for i, (x, y) in enumerate(P):
        for a in range(-3, 4):
            for b in range(-2, 3):
                q = round(x) + a, round(y) + b; d = math.hypot(a, b * 1.7) / (1.5, 2.2, 3.1)[l - 1] + soft(*q, seed) * .7
                if d < 1.05: D[q] = min(D.get(q, 9), d)
    def d(sc, k):
        px = {}
        for (x, y), v in D.items():
            r = noise2(x, y, seed)
            if r < (k / n - .45) * 1.8: continue
            if l == 1: c_ = ('W' if k < 9 else 'y') if v < .5 and (x + y * 2) % 5 < 2 else low if v < .85 else None
            elif l == 2: c_ = 's' if v < .45 and k < 12 + r * 14 else 'o' if v < .6 and k < 16 + r * 20 else 'u' if v < .75 else low
            else: c_ = 'W' if v < .4 and k < 8 else 's' if v < .5 and k < 14 + r * 12 else 'o' if v < .62 and k < 20 + r * 30 else 'k' if v < .7 else 'w' if v < .9 else 'u'
            if c_: px[x, y] = c_
        sc.flat(Cell(px, k < 24), 0, 0)
    fx(c, n, d)
def film(c, go, most):
    end = [None]
    def g(): yield from go(); end[0] = len(c.sc.frames)
    fr = c.film(g(), n=480); n = end[0] or 480; print(f'TOO LONG {n} of {most}' if n > most else n); return fr[:n]
def arms(level):
    c = Night() if level == 9 else Land(); h = Courier(c, 30, 64, level)
    def go():
        keys.say(('A GLASS BLADE, LIT BY ITS LAMP', 'THE SHUTTERS OPEN, IT LICKS', 'THE FIRE SWIFT')[level - 1])
        yield from h.stand(24); keys.stick(1); yield from h.go(40); yield from h.go(60, run=True); keys.stick(); yield from h.stand(26)
    return film(c, go, 90)
# ---- what all three share
def aim(h, x, up, far=26):                                      # the blade points at the place and is as long as that needs
    h.own = None; a, b = h.hand(); dx, dy = (x - h.x - a) * (h.f if h.dir in ('left', 'right') else 1), -(up - h.lift) - b; d = math.hypot(dx, dy); r = REACH[h.l - 1]; h.ang = math.degrees(math.atan2(dy, dx)); h.weapon.long = max(-r + 16, min(far, d - r)); h.reel = True if h.dir == 'up' else None
def hang(h, n, creep=0):                                # the blow stands: he leans on, trembling light at the tip
    for k in range(n): h.x += creep * h.f; h.weapon.t += 1; yield
def creep(h, clip, i, n, ang, go=-1):
    a = h.ang; x = h.x
    for k in range(n): t = EASE['both']((k + 1) / n); h.act, h.i, h.own, h.held, h.reel = clip, i, None, True, True if h.dir == 'up' or h.dir != 'down' and -300 < ang < -80 else None; h.ang = lerp(a, ang, t); h.x = x + go * t * h.f; h.weapon.long *= .7; yield
def pillar(c, x, y, l, H, n=22, w=3, wait=0, z=0):     # flames that stand in the ground: w roots side by side
    seed = random.randrange(99)
    def d(sc, k):
        k -= wait
        if k < 0: return
        q = clamp((k + 1) / 3) * (1 - max(0, k / n - .5) / .55) ** .8; R = [((i - (w - 1) / 2) * (4 + l * .7), 3 * noise2(i, 4, seed) - 1.6 * abs(i - (w - 1) / 2) / w, H * q * (1 - abs(i - (w - 1) / 2) / (w + 1)) * (.45 + .7 * noise2(i, k // 3, seed)), 5 + l) for i in range(w)]
        px = tongues(R, k + seed, l); px and sc.put(Cell(ink(px), True), x, y, shadow=False, z=z + .4); c.day is not None and q > .3 and c.light(x, y, 10 + H * .7)
        if l > 1 and k % 4 == 1: motes(c, x, y, H * q * .8, l)
    fx(c, n + wait, d)
def aflame(c, f, l, n):                                 # a foe burns
    def d(sc, k):
        if f.hidden: return
        q = 1 - max(0, k - n * .6) / (n * .5); R = [(x, -2 - abs(x) % 5, (0, 9, 17)[l - 1] * q * (.6 + .5 * noise2(x, k // 3)), 5) for x in range(-f.w + 2, f.w - 1, 4)]; px = tongues(R, k, l); sc.put(Cell(ink(px), True), f.x, f.y, lift=f.lift + 2, shadow=False, z=.6)
    fx(c, n, d)
def gone(c, f, l):                                      # a small one ends in its light
    if f.hidden or f.big: return
    if l == 1: halves(c, f, slope=.5, slide=1.2, n=12, hot='W', rest=8, off=-f.high)
    else: burn(c, f, 22, 1, 'ember') if not hasattr(f, 'kind') or f.kind in ('crab', 'banger') else halves(c, f, slope=.5, slide=1.2, n=12, hot='s', rest=8, off=-f.high)
    f.gone_ = True
def blow(f, h, dx=8):                                   # the big one's blow lands on him
    f.dir = 'left' if f.x > h.x else 'right'; f.stunned = 0
    for k in range(9): f.x += (-.5 if k < 5 else 2.4) * f.f; yield
def middle(l, ang): r = REACH[l - 1] * .45; a = math.radians(ang); return round(math.cos(a) * r), round(math.sin(a) * r)
def turner(c, l, x, y, up, ang, heat=0, way=1, big=1., z=0, shut=False, tail=1.):      # the blade turning in the air, two blades of light off its ends
    a, b = middle(l, ang); body = {(p - a, q - b): v for (p, q), v in blade(l, round(ang / 3) * 3 % 360, c.t % 8, heat, shut, 3, 0).items()}; r = REACH[l - 1] * .62 * big; px = {}
    for o, w in ((0, (2.6, 4.5, 7)[l - 1] * tail), (180, (1.6, 2.6, 4)[l - 1] * tail)):
        if w < .6: continue
        P = [(math.cos(math.radians(ang + o - way * j)) * r, math.sin(math.radians(ang + o - way * j)) * r) for j in range(96, -1, -4)]; px.update(stroke(P, lambda s: w * s ** .8 + .3, lambda s, v: RAY[l][min(3, int((v * way + 1) * (2.2 - s)))]))
    return {**ink(px), **body}
def errand(h, D=56, out=12, hang_=4, home=9, hit=None, heat=0, line=None, walk=7, heave=True, big=1.):       # his throw, the loved one: heaved from the hip, straight out, slow in the turn, faster and faster home into the hand; he walks after it
    c = h.c; l = h.l; f = h.f; V = {'up': -1, 'down': 1}.get(h.dir); W = h.weapon
    if heave:
        a = h.ang; x = h.x
        for k in range(4): t = EASE['both']((k + 1) / 4); h.act, h.i, h.own, h.held = 'glowy_throw', 0, None, True; h.ang = a + ((-196 if a < -60 else 164) - a) * t if not V else a; h.x = x - 3 * t * f * (not V); yield
    n = out + hang_ + home; seen = {}; st = dict(p=(h.x + 8 * f, h.y, 11), a=180.); x0, y0 = h.x, h.y; h.empty = True; W.flare = 1; g0 = 6 if not V else 0; side = h.f if not V else 1
    def show(sc, k): x, y, up = st['p']; sc.put(Cell(turner(c, l, x, y, up, st['a'], heat + 10 * W.cold, side, big, tail=(.45, .7, .9, 1)[heat] if W.cold else 1), True), x, y, lift=up, shadow=False, z=2 if V != -1 else -1); sc.flat(Cell({(i, j): 'g' for i in range(-9, 10) for j in range(-2, 3) if (i / 9) ** 2 + (j / 2.2) ** 2 < 1}), x, y)
    fx(c, n, show)
    for k in range(n):
        if k < out: t = (k + 1) / out; q = .55 * EASE['both'](t) + .45 * EASE['out'](t); w = 40 - 24 * t
        elif k < out + hang_: q = 1 + .03 * math.sin((k - out + 1) / hang_ * math.pi); w = 13
        else: q = 1 - ((k - out - hang_ + 1) / home) ** 1.9; w = 20 + 30 * (1 - q)
        h.x += walk / n * f * (not V) * (k > 4); hx, hy = (h.x + 9 * f, h.y) if not V else (h.x - 8 * V, h.y + 9 * V); tx, ty = (x0 + (8 + D) * f, y0) if not V else (x0 + 3, y0 + (10 + D * .6) * V)
        x, y = lerp(hx, tx, q), lerp(hy, ty, q); up = 11 + 2 * math.sin(q * math.pi) if V != 1 else 5; st['p'] = x, y, up; h.turn = st['a']; st['a'] += w * side; c.day is not None and c.light(x, y, 34 + 10 * l)
        if line: line(x, y, k, k < out + hang_ - 1)
        if l > 1 and k % 2 == 0 or k % 4 == 0: motes(c, x, y, up, l)
        for g in list(c.foes):
            if not g.hidden and abs(g.x - x) < 13 + g.w * .5 and abs(g.y - y) < 12 and c.t - seen.get(g, -99) > 9: seen[g] = c.t; hit and hit(g, 1 if k < out + hang_ else -1)
        if k < 6: h.act, h.i = 'glowy_throw', 1 + k // 2
        elif k < n - 4: h.act, h.i = 'move', k // 4 % 6
        else: h.act, h.i = 'glowy_catch', 0
        h.held = False; h.own = None; yield
    h.empty = False; h.held = True
def shoved(h, w, v=.6, up=0, cut=20): return ((v * w * h.f, 0) if h.dir in ('left', 'right') else (0, v * .7 * w * fwd(h)[1])) + (up, 14, 0, cut)
def nick(h, v=.5):
    def f(g, w): g.hit(*shoved(h, w, v, 0, random.choice((-50, 20, 70))), scrap=False); spray(h.c, g.x, g.y, g.high, h.l, 0 if h.f * w > 0 else 180, 4 + 2 * h.l)
    return f
def caught(h, n=3):                                     # it is back in the hand
    h.weapon.flare = 1; V = h.dir in ('up', 'down'); x, y = h.x + 7 * h.f, h.y; spray(h.c, x, y, 9, h.l, 200 if h.f > 0 else -20, 5 + 3 * h.l, 1.6)
    for k in range(n): h.act, h.i, h.own = 'glowy_catch', min(CLIPS['glowy_catch'][h.dir][2] - 1, 1 + k // 2), (-9, -8) if h.dir == 'down' else None; h.held = True; h.ang = (-150 + k * 6) if not V else -100 if h.dir == 'up' else 140; h.x -= .8 * h.f * (not V); h.reel = True if h.dir != 'down' else None; yield
def charge(h, n=8, clip='chop', cold=False):            # held: a third of the blade a stage goes white
    keys.press('heavy', 3); W = h.weapon; yield from creep(h, clip, 0, 6, -146, -3)
    for s in (1, 2, 3):
        keys.stage(s); W.heat = s; W.flare = .5; x, y, up = h.tip((.35, .6, .9)[s - 1] * REACH[h.l - 1]); motes(h.c, x, y, up, h.l, 3 + s)
        for k in range(n): h.act, h.i, h.own, h.reel = clip, 0, None, True; h.tremble = s > 1 and k % 3 == 0; h.ang = -146 - s * 3 + math.sin(k) * 1.4; motes(h.c, x, y, up, h.l) if k % 3 == 0 else None; yield
    h.tremble = 0; keys.let('heavy')
def cutout(c, f, n, tone):                              # with fire behind it a body is black, its rim alight
    if getattr(f, 'black', 0) > c.t: f.black = c.t + n; return
    f.black = c.t + n; q = f.cell; f.tone = tone
    def cell():
        z = q()
        if f.black <= c.t: return z
        P = {p for p, v in z.px.items()}; return Cell({(x, y): f.tone if (x, y - 1) not in P or (x, y - 2) not in P and (x + y) % 2 else 'w' if (x, y + 1) in P and z.px[x, y] in 'Wsy' else 'k' for x, y in P}, True)
    f.cell = cell
# ---- set a, one line: four cuts laid round a foe on the ground; closed, they burn
class Line:                                             # points (x, y, up) of the world. what lies behind the middle burns high, what lies before it low
    H = (10, 19, 36); LOW = (3, 5, 7); DUR = (12, 26, 34)
    def __init__(s, c, h, cy, stay=16): s.c, s.l, s.h, s.cy, s.stay, s.P, s.born, s.fire, s.last, s.dead, s.seed = c, h.l, h, cy, stay, [], [], [], c.t, False, random.randrange(99); s.inner = None; c.each.append(s.draw)
    def add(s, Q): s.P += Q; s.born += [s.c.t] * len(Q); s.fire += [None] * len(Q); s.last = s.c.t
    def light(s, i=0, speed=9, both=False): n = len(s.P); [s.fire.__setitem__(j, s.c.t + min(abs(j - i), n - j if both else 999) / speed) for j in range(n) if s.fire[j] is None]
    def draw(s, sc, t):
        if s.dead or len(s.P) < 4: return
        l = s.l; n = len(s.P); T = max((f for f in s.fire if f is not None), default=None); D = s.DUR[l - 1]; age = t - s.last
        if T is None and age > s.stay + 10 or T is not None and t > T + D + 3: s.dead = True; return
        out = ({}, {}); R = ([], []); ox = round(s.P[0][0]); X = [p[0] for p in s.P if p[2] < 2] or [ox]
        for i, (x, y, up) in enumerate(s.P):
            b = t - s.born[i]; f = s.fire[i]; f = None if f is None or t < f else t - f; r = noise2(i // 5, s.seed); e = clamp(min(i, n - 1 - i) / 10); fresh = max(0, 1 - b / 5)
            if up > 1.5 and b > 2 + 5 * (1 - up / 60) * r + (up < 12) * 2: continue
            if f is None and T is None and age > s.stay and r < (age - s.stay) / 10: continue
            w = (2.2, 2.8, 3.4)[l - 1] + fresh * (2.5, 4, 6)[l - 1] * (1 if up < 2 else 1.15 * clamp(1.1 - up / 36)); tone = ('WWW' if up < 2 else 'WW' + RAY[l][1]) if fresh > .5 else RAY[l][:3]
            if f is not None:
                k = f / D
                if k > .66 + r * .34: continue
                w = w + 2.5 * (1 - k) if k < .5 else w * .8; tone = 'WWW' if f < 4 else RAY[l][:3] if k < .55 else RAY[l][1:]
                if i % 5 == 0 and up < 2: q = clamp(f / 4) * (1 - max(0, k - .4) / .62) ** .8; z = y >= s.cy; R[z].append((x - ox + (r - .5) * 3, y - s.cy, (s.LOW if z else (5, 8, 12) if s.h.dir == 'down' else s.H)[l - 1] * q * (.45 + .8 * r) * (1 + .2 * math.sin(t * .9 + i)), (5, 6, 8)[l - 1] * (.8 if z else 1)))
            a, d = s.P[max(0, i - 2)], s.P[min(n - 1, i + 2)]; dx, dy = d[0] - a[0], d[1] - d[2] - a[1] + a[2]; m = math.hypot(dx, dy) or 1; nx, ny = dy / m, -dx / m; w *= .3 + .7 * e; w *= .62 + .38 * abs(dx) / m; g = max(1, math.ceil(w * 1.5)); O = out[y >= s.cy]
            for j in range(-g, g + 1):
                v = j / g; q = round(x - ox + nx * v * w / 2), round(y - up - s.cy + ny * v * w / 2); c_ = tone[min(2, int(abs(v) * 2.99))]
                if q not in O or abs(v) < O[q][0]: O[q] = abs(v), c_
        for z in (0, 1):
            L = {q: c_ for q, (_, c_) in out[z].items()}; px = {**tongues(sorted(R[z], key=lambda e: e[1]), t + z * 3, l), **L} if R[z] else L
            if px: sc.put(Cell({**{q: (EDGE[l] if l < 3 or not R[z] else 'w') for q in ink(px) if q not in px}, **px}, True), ox, s.cy, shadow=False, z=(-16, 13)[z])
        burning = R[0] or R[1]; s.c.day is not None and s.c.light((min(X) + max(X)) / 2, s.cy, 30 + 10 * l + (38 if burning else 0))
        if burning and l > 1 and t % 2 == 0: q = random.choice(R[0] or R[1]); motes(s.c, ox + q[0], s.cy + q[1], q[2], l)
WIDE, DEEP, FAR = (36, 50, 68), (8, 11, 14), 27
CUTS = [(.12, .1, 33), (-.03, .3, 15), (.1, .8, 0), (.55, 1.02, 0), (1.12, .72, 0)], [(1.12, .72, 0), (1.04, .1, 0), (.9, -.7, 0), (.7, -1.3, 0)], [(.7, -1.3, 0), (.5, -.95, 0), (.2, -.75, 0), (-.08, -.72, 0)], [(-.08, -.72, 0), (.0, -.2, 0), (.09, .6, 0), (.2, 1.4, 0)]
class Box:                                              # where the figure of this chain lies: ahead of him on the ground, seen as the camera sees it, whichever way he looks
    def __init__(s, h): l = h.l - 1; s.h, s.w, s.d, s.x0, s.y0, s.dir, s.f = h, WIDE[l], DEEP[l], h.x, h.y, h.dir, h.f; s.cx = h.x + (FAR + s.w / 2) * h.f if h.dir in ('left', 'right') else h.x + 2; s.cy = {'up': h.y - 18 - s.d, 'down': h.y + 15 + s.d}.get(h.dir, h.y + 1)
    def at(s, u, v, up=0): f = s.f if s.dir in ('left', 'right') else 1; w = s.w if s.dir in ('left', 'right') else s.w * .9; return s.cx + (u - .5) * w * f, s.cy + v * s.d * (-1 if s.dir == 'down' else 1), up * (1 if s.dir in ('left', 'right') else .35)
    def holds(s, g, more=0): return abs(g.x - s.cx) < s.w / 2 + g.w * .5 + more and abs(g.y - s.cy) < s.d + 5
def lay(h, L, Q, n, clip, ii, go=0, how='both', hit=None, vx=.4):     # one cut: the tip runs along Q, the blade of light as long as that needs; half way it goes through the foe
    S = [q for q in spline(Q)]; N = len(S); done = 0; x0 = h.x; side = h.dir in ('left', 'right'); h.weapon.flare = max(h.weapon.flare, .5)
    for k in range(n):
        t = EASE[how]((k + 1) / n); m = max(done + 1, round(N * t)); h.act, h.i, h.own, h.held = clip, ii[min(len(ii) - 1, k * len(ii) // n)], None, True; h.x = x0 + go * t * h.f * side; L.add(S[done:m]); done = m; x, y, up = S[min(N, m) - 1]; aim(h, x, up - (y - h.y), 30 + 5 * h.l)
        if hit and k == n // 2: [(push(h, g, vx, 0, 15, cut=random.choice((-50, 30, -10, 70)), scrap=False), spray(h.c, g.x, g.y, g.high, h.l, 0 if h.f > 0 else 180, 4 + 2 * h.l)) for g in h.c.foes if not g.hidden and hit(g)]
        yield
def rest(h, n, go=0):                                   # the blow stands, the light trembles at the tip
    for k in range(n): h.x += go * h.f; h.weapon.t += 1; h.weapon.long *= .9; yield
def one(h, upto=4):                                     # near side, round the far corner, back behind it, home across the start
    B = Box(h); L = Line(h.c, h, B.cy); l = h.l; side = h.dir in ('left', 'right'); h.line, h.box = L, B; P = [[B.at(*p) for p in q] for q in CUTS]; g = (6, 8, 11)[l - 1]
    keys.tap('light'); yield from creep(h, 'swing', 0, 5, -118 if side else -130 if h.dir == 'up' else 160, -2 * side); yield from lay(h, L, P[0], 4, 'swing', [1, 1, 2], g, 'both', B.holds); yield from rest(h, 3, .2 * side)
    if upto > 1: keys.tap('light'); yield from lay(h, L, P[1], 4, 'long_lunge' if side else 'back', [0, 1] if side else [0, 1, 2], g * .5, 'both', B.holds, .3); yield from rest(h, 3)
    if upto > 2: keys.tap('light'); yield from lay(h, L, P[2], 5, 'back' if side else 'swing', [0, 1, 2], -g * .5, 'both', B.holds, -.4 if side else .2); yield from rest(h, 2)
    if upto > 3: keys.tap('light'); yield from lay(h, L, P[3], 3, 'chop' if side else 'back', [0, 1, 2], -g, 'into'); kindle(h, L, B); yield from backs(h)
def backs(h, n=None):                                   # it burns: he goes a step back from it, the lamp held high
    h.weapon.flare = 1; side = h.dir in ('left', 'right')
    for k in range(n or (11, 13, 15)[h.l - 1]):
        h.act, h.i = ('move', 5 - k // 3 % 6) if side and k < 8 else ('idle', 0); h.own = (6, -9) if side else (6, -12) if h.dir == 'up' else (-10, -8); a = -58 if side else -60 if h.dir == 'up' else 140; h.ang += (a - h.ang) * .35; h.x -= .7 * h.f * (side and k < 8); h.reel = True if h.dir == 'up' else None; h.weapon.long *= .7; yield
def kindle(h, L, B=None, i=0, both=True, speed=13, v=1.6, dead=False, hold=None):     # it catches: fire runs along the line, whoever is in it or on it is hit. 2 the line stands and lets nobody through, 3 it falls in on the middle
    c = h.c; l = h.l; L.light(i, speed, both); c.jolt = l; X = [p[0] for p in L.P if p[2] < 2]; lo, hi = min(X), max(X); m = (lo + hi) / 2; h.weapon.flare = 1.2; t0 = c.t
    G = [(x, y + 2) for x, y, up in L.P[::2] if up < 2]; later(c, (5, 9, 12)[l - 1], lambda: scorch(c, G, l, (34, 52, 80)[l - 1])); inside = hold or (B.holds if B else lambda g, e=0: lo - g.w * .6 - e < g.x < hi + g.w * .6 + e and abs(g.y - L.cy) < 13)
    def burnt():
        for f in c.foes:
            if f.hidden or not inside(f): continue
            f.hit(v * .4 * (1 if f.x >= m else -1), 0, (1.6, 2.2, 2.6)[l - 1], 20 + 8 * l, scrap=False, cut=-60 if l == 1 else None); cutout(c, f, (7, 14, 20)[l - 1], ('W', 's', 's')[l - 1]); spray(c, f.x, f.y, f.high, l, 0 if f.x >= m else 180, 5 + 4 * l, 2.4)
            if dead: later(c, (9, 15, 20)[l - 1], lambda f=f: gone(c, f, l))
    later(c, 2, burnt)
    if l > 1:
        def cage():                                     # who walks into it is thrown out again
            for _ in range(3, L.DUR[l - 1] - 4):
                for f in c.foes:
                    if not f.hidden and f.stunned <= 0 and inside(f, 3) and not hasattr(f, 'free'): f.hit(2.6 * (1 if f.x >= m else -1), 0, 1.8, 20, cut=70, scrap=False); spray(c, f.x, f.y, f.high, l, 0 if f.x >= m else 180, 12, 3); aflame(c, f, l, 26)
                yield
        c.go(cage())
    if l == 3 and B:                                    # the four sides run in on the middle and go up there
        for q, (dx, dy) in enumerate(((-.36, .1), (.38, -.1), (-.17, -.5), (.2, .45), (-.04, -.35))): pillar(c, L.cy and (lo + hi) / 2 + dx * B.w * .75, B.cy + dy * B.d, 3, (22, 26, 34, 9, 52)[q], 16 if q < 4 else 22, (2, 2, 2, 2, 3)[q], wait=(9, 9, 11, 12, 14)[q], z=-9 if dy < .3 else 7)
        later(c, 15, lambda: ([(f.hit(0, 0, 3.6, 24, scrap=False), cutout(c, f, 12, 's'), aflame(c, f, 3, 40)) for f in c.foes if not f.hidden and inside(f)], setattr(c, 'jolt', 5)))
def drags(h, n=24):                                     # light held: he walks and drags the tip through the grass, a low running line; let go it burns
    c = h.c; l = h.l; L = Line(c, h, h.y + 1, 60); keys.press('light', 1); keys.stick(h.f); f = h.f; x0 = h.x; yield from creep(h, 'swing', 0, 4, -70); keys.stage(1); R = (38, 50, 64)[l - 1]; last = None; seen = {}
    for k in range(n):
        t = (k + 1) / n; h.x += .55 * f; h.act, h.i = 'move', k // 4 % 6; d = 30 + R * t; y = h.y + 1 + math.sin(k * .52) * (6, 7, 8)[l - 1] * (1 - .3 * t) + (k % 5 == 2) * 1.5; p = x0 + d * f, y, 0
        if last: m = max(2, round(math.dist(p, last) * 1.4)); L.add([tuple(lerp(a, b, (i + 1) / m) for a, b in zip(last, p)) for i in range(m)])
        last = p; aim(h, p[0], h.y - y, 44); h.own = (7, -7); k % 4 == 1 and c.burst('dirt', p[0], y, 1, 2, 1.2, lift=1.2, shape='chip', rest=12, glow=False)
        for g in c.foes:
            if not g.hidden and abs(g.x - p[0]) < 8 and abs(g.y - y) < 12 and g not in seen: seen[g] = 1; push(h, g, .3, 0, 18, cut=20, scrap=False); spray(c, g.x, g.y, 5, l, 0, 6)
        yield
    keys.let('light'); keys.stick(); kindle(h, L, None, len(L.P) - 1, False, 9, dead=True); yield from backs(h, 16)
def fuse(h, v=3, dead=True):                            # heavy: the chop falls on the open end, through the foe; the fire runs back along the line. 3 it leaps on to the next
    c = h.c; l = h.l; L, B = h.line, h.box; side = h.dir in ('left', 'right'); keys.tap('heavy'); L.last = c.t + 14; L.stay = 30; g = (12, 14, 18)[l - 1]
    yield from creep(h, 'chop', 0, 8, -150 if side else -100, -3 * side); n0 = len(L.P); Q = [B.at(.36, 0, 42), B.at(.52, -.5, 30), B.at(.64, -.9, 15), B.at(.7, -1.3, 1.4), B.at(.62, -.2, 0), B.at(.5, 1.45, 0)]
    yield from lay(h, L, Q, 3, 'chop', [0, 1, 1], g, 'into', lambda q: B.holds(q), 1.); c.thud(*B.at(.55, .9)[:2], .5 + .3 * l); c.stop = 2; kindle(h, L, None if l < 3 else None, len(L.P) - 1, False, 14, v, dead, hold=lambda q, e=0: B.holds(q, e)); x, y, _ = B.at(.68, -1.2)
    pillar(c, x, y, l, (16, 30, 50)[l - 1], (14, 22, 30)[l - 1], (2, 3, 4)[l - 1], z=-4)
    if l == 3:
        for i, (d, y_, H) in enumerate(((20, 5, 24), (37, -4, 40), (58, 6, 28))): X = B.at(1.05, 0)[0] + d * h.f * .8; pillar(c, X, B.cy + y_, 3, H, 20, 2, wait=4 + i * 4); later(c, 5 + i * 4, lambda X=X: [(q.hit(1.4 * h.f, 0, 3, 24, scrap=False), aflame(c, q, 3, 34), later(c, 14, lambda q=q: gone(c, q, 3))) for q in near(c, X, h.y, 12, 14) if not q.hidden and not B.holds(q) and not hasattr(q, 'free')])
    for k in range(15): h.act, h.i, h.own = 'chop', 2 if k < 7 else 3, None; h.ang = lerp(h.ang, 40, .3); h.weapon.long *= .8; h.x -= .5 * h.f * (k > 5); yield
def lane(h, n=8):                                       # heavy held: his throw; the light under the blade lies on the ground, out before them, home behind them; the catch cut strikes its end
    c = h.c; l = h.l; yield from charge(h, n); f = h.f; L = Line(c, h, h.y + 1, 60); last = [None]
    def line(x, y, k, out):
        p = x + 4 * f, h.y + 1 + (7 if out else -7) * clamp(k / 5 if out else 1) * clamp(1.08 - ((x - h.x) * f / 66) ** 4), 0
        if abs(p[0] - h.x) < 22: return
        if last[0]: m = max(2, round(math.dist(p, last[0]) * 1.4)); L.add([tuple(lerp(a, b, (i + 1) / m) for a, b in zip(last[0], p)) for i in range(m)])
        last[0] = p
    yield from errand(h, hit=nick(h, .35), heat=3, line=line); keys.say('A LIGHT AS IT REACHES THE HAND'); keys.tap('light'); yield from caught(h, 3); e = L.P[-1]; b = L.P[0]
    yield from lay(h, L, [(h.x + 17 * f, h.y, 38), (h.x + 25 * f, h.y - 2, 26), (h.x + 31 * f, h.y - 4, 13), (e[0] + 2 * f, h.y - 5, 1.4), (b[0] + 5 * f, h.y + 11, 0)], 3, 'chop', [0, 1, 1], 5, 'into', lambda g: 6 < (g.x - h.x) * f < 40 and abs(g.y - h.y) < 13, .8)
    c.stop = 3; h.weapon.heat = 0; kindle(h, L, None, len(L.P) - 1, False, 11 + 3 * l, 3, True); c.thud(b[0] + 5 * f, h.y + 4, .6 + .3 * l)
    if l > 1: [pillar(c, b[0] + d * f, h.y - 7, l, (0, 24, 44)[l - 1] * q, 20 + 4 * l, 2, wait=3 + d // 9, z=-4) for d, q in ((8, .7), (25, 1.1), (47, .8))]
    for k in range(18): h.act, h.i, h.own = 'chop', 2 if k < 9 else 3, None; h.ang = lerp(h.ang, 40, .3); h.weapon.long *= .8; h.x -= .5 * f * (k > 5); yield
def a_light(level):
    c = Land(); h = Courier(c, 26, 64, level); w = FAR + WIDE[level - 1] / 2; a = Mob(c, 26 + w, 65, 'crab', hp=30); b = Mob(c, 158, 70, 'skeleton', hp=30)
    def go():
        keys.say('TWO CUTS: THE LINE GOES OUT'); yield from h.stand(8); yield from one(h, 2); yield from h.stand(24); a.speed = 1; a.way = lambda: (h.x + w, 65); keys.stick(-1); yield from h.go(26 - h.x, face='right'); keys.stick(); yield from h.stand(4); a.way = None; a.dir = 'left'
        keys.say('FOUR: IT CLOSES ROUND HIM AND BURNS'); come(b, h, 78, .8); yield from one(h); yield from h.stand((8, 15, 20)[level - 1]); b.way = None
        keys.say('HELD: HE DRAGS IT THROUGH THE GRASS'); b.speed = .8; b.way = lambda: (h.x + 84, 74); yield from drags(h); yield from h.stand(26 + 3 * level)
    return film(c, go, 210)
def a_heavy(level):
    c = Land(); h = Courier(c, 26, 64, level); w = FAR + WIDE[level - 1] / 2; a = Mob(c, 26 + w, 65, 'crab', hp=30); b = Mob(c, 152, 68, 'skeleton', hp=30); d = Mob(c, 190, 58, 'crab', hp=30)
    def go():
        keys.say('TWO CUTS, THEN STRIKE THE OPEN END'); yield from h.stand(8); yield from one(h, 2); yield from fuse(h); yield from h.stand(12); keys.stick(-1); yield from h.go(26 - h.x, face='right'); keys.stick()
        b.hidden and (setattr(b, 'hidden', False), setattr(b, 'x', 186), setattr(b, 'lift', 0)); come(b, h, 44, 1.6); d.speed = 1.6; d.way = lambda: (h.x + 84, 57); keys.say('HEAVY HELD: THE THROW LAYS THE LINE'); yield from lane(h); b.way = d.way = None; yield from h.stand(22 + 6 * level)
    return film(c, go, 210)
def a_updown(level):
    c = Land(); h = Courier(c, 88, 66, level, 'up'); a = Mob(c, 90, 38, 'crab', hp=30); d = Mob(c, 90, 81, 'crab', hp=30); d.hidden = True
    def go():
        keys.say('LOOKING UP'); keys.stick(0, -1); yield from h.stand(6, 'up'); keys.stick(); yield from one(h); yield from h.stand(14); keys.stick(0, 1); h.dir = 'down'; d.hidden = False; d.x = 116; d.speed = 2.6; d.way = lambda: (90, 83); yield from h.go(0, -8, face='down')
        keys.say('LOOKING DOWN'); yield from h.stand(8, 'down'); d.way = None; keys.stick(); yield from one(h); yield from h.stand(34, 'down')
    return film(c, go, 150)
def a_big(level):
    c = Land('heath'); h = Courier(c, 30, 64, level); a = Mob(c, 130, 65, 'banger', hp=90)
    def go():
        keys.say('THE BIG ONE STANDS IN THE LINE'); come(a, h, 53, 1); yield from h.stand(26); a.way = None; yield from one(h); yield from h.stand(4); keys.say('IT COMES OUT: BACK, AND WRITE AGAIN'); c.go(blow(a, h)); keys.stick(-1); yield from h.roll(-14, 12); keys.stick(); h.dir = 'right'; come(a, h, 52, 2); yield from h.stand(18); a.way = None; yield from one(h, 2); yield from fuse(h, 5, False); yield from h.stand(38)
    return film(c, go, 210)
def a_fight(level):
    c = Night(); h = Courier(c, 18, 64, level); a = Mob(c, 101, 65, 'crab', hp=30); b = Mob(c, 160, 72, 'skeleton', hp=30); e = Mob(c, 200, 63, 'banger', hp=90); d = Mob(c, 186, 56, 'imp', hp=30); lamplit(c)
    def go():
        keys.say('BY NIGHT THE LINE IS THE LAMP'); keys.stick(1); come(b, h, 74, .5); yield from h.go(8); yield from h.go(14, run=True); keys.stick(); yield from one(h); a.way = None; e.free = 1; come(e, h, 62, 3.2); later(c, 6, lambda: gone(c, a, 3))
        keys.stick(-1); yield from h.roll(-20, 11); keys.stick(); h.dir = 'right'; yield from h.stand(9); b.way = None; keys.say('THE BIG ONE: STRIKE THE OPEN END'); yield from one(h, 2); yield from fuse(h, 3); come(e, h, 62, .8); d.speed = 1.5; d.way = lambda: (h.x + 40, 58); keys.say('THE THROW, THE CATCH'); yield from lane(h, 6); e.way = d.way = None; yield from h.stand(30)
    return film(c, go, 230)
# ---- set b, out of the hand: the blade is cold; every catch heats it a third. A cut is a straight streak, a hot one leaves a weld on the foe; white hot, the welds burst
HEAT = {1: ('ybb', 'Wyb', 'WWy', 'WWy'), 2: ('sou', 'Wso', 'WWs', 'WWs'), 3: ('orr', 'sor', 'Wso', 'WWs')}
def streak(c, l, ax, ay, bx, by, y, wide, heat, live=7, z=5, blaze=1., lance=False):       # from a to b on the screen (up as minus): a straight blow of light, drawn out thin at both ends, torn as it goes; hot it burns along its upper side
    seed = random.randrange(99); X = round((ax + bx) / 2); st = dict(head=0.); d_ = math.dist((ax, ay), (bx, by)); H = HEAT[l][heat]
    def d(sc, k):
        q = st['head']; e = max(0, k - 4) / (live - 3); a = lerp(0, .75, e); q = max(a + .05, q); nx, ny = (by - ay) / d_, -(bx - ax) / d_; P = [(lerp(ax, bx, a + (q - a) * i / 8) - X + nx * 2.5 * math.sin(i / 8 * math.pi), lerp(ay, by, a + (q - a) * i / 8) + ny * 2.5 * math.sin(i / 8 * math.pi)) for i in range(9)]; W = wide * (1 - e * .75)
        px = (stroke(P, lambda s: W * ((1 - s) ** .7 if lance else (s / .72) ** 1.5 if s < .72 else ((1 - s) / .28) ** .8) + .5, lambda s, v: H[min(2, int((abs(v) + .1) * (2.2 + e)))] if soft(s * d_, v * 3 + k, seed) > e * .9 else None)); R = []
        if heat and l > 1:
            for i in range(int(d_ / 6)):
                s = (i + .5) / (d_ / 6)
                if s < q and s > a: R.append((lerp(ax, bx, s) - X, lerp(ay, by, s) - 1, (0, 0, 5, 8)[l] * heat * blaze * (.3 + noise2(i, seed)) * (1 - e * .6) * min(1, s * 1.6), 4 + l))
        F = tongues(R, k + seed, l) if R else {}; px = {**F, **px}; px and sc.put(Cell(ink(px), True), X, y, shadow=False, z=z)
    fx(c, live + 1, d); return st
def weld(f, c, l, ang, heat):                           # the hot cut stays on him: a short straight seam that glows
    if not hasattr(f, 'welds'):
        f.welds = []
        def show(s):
            px = {}
            for a, b, h_ in s.welds:
                n = s.w * .8; u, v = math.cos(math.radians(a)), math.sin(math.radians(a)); k = c.t - b
                for i in range(-round(n * 2), round(n * 2) + 1):
                    x, y = u * i / 2, v * i / 2 * .8 - s.high * .8; t = 'W' if k < 8 or (k // 5 + round(i / 6)) % 3 == 0 and abs(i) < n else HEAT[l][min(3, h_)][1]; px[round(x), round(y)] = t; px.setdefault((round(x), round(y) + 1), HEAT[l][0][1] if abs(i) < n * 1.6 else 'k')
            return px
        f.over.append(show) if hasattr(f, 'over') else None
        if not hasattr(f, 'kind') or f.kind not in ('crab', 'banger'):
            q = f.cell; f.cell = lambda: (lambda z: Cell({**z.px, **{p: v for p, v in show(f).items() if p in z.px or f.welds and (p[0], p[1] + 1) in z.px}}, z.glow))(q())
    f.welds.append((ang, c.t, heat))
def bursts(h, f, dead=True, leap=True):                 # white hot: every weld opens and the light comes out along it. 2 fire stands where he stood, 3 it leaps on the next and welds him too
    c = h.c; l = h.l; W = getattr(f, 'welds', None)
    if not W or f.hidden: return
    x, y, u = f.x, f.y, f.high + f.lift; R = (20, 30, 44)[l - 1]; f.welds = []; c.stop = max(c.stop, 2); c.jolt = max(c.jolt, 1 + l)
    for i, (a, _, _) in enumerate(W[-4:]):
        for s in (0, 180):
            r = R * (.6 + .5 * noise2(i, s, 3)) * ((1.3, .7, 1.1, .8)[i % 4] if s == 0 else (.35, .75, .3, .5)[i % 4]); v = math.radians(a + s); st = streak(c, l, x + math.cos(v) * 3, -u + math.sin(v) * 3, x + math.cos(v) * r, min(1, -u + math.sin(v) * r * .8), y, (5, 7, 10)[l - 1], 3, 9, 6, .4, True); st['head'] = 1.
    f.hit(1.2 * h.f, 0, (1.4, 2.2, 3)[l - 1], 24, scrap=False); cutout(c, f, 12, 'W'); spray(c, x, y, u, l, 0, 8 + 6 * l, 3); scorch(c, [(x + i, y + 2 + (i % 5 == 0)) for i in range(-6 * l, 6 * l)], l, (30, 46, 70)[l - 1])
    if l > 1: [pillar(c, x + d, y - 3 + e, l, (0, 20, 32)[l - 1] * q, 22 + 5 * l, 2, wait=3 + i * 2, z=-3) for i, (d, e, q) in enumerate(((-7, 0, .6), (4, -2, 1.1), (15, 2, .5))[:l])]
    if dead: later(c, 9, lambda: gone(c, f, l))
    if l == 3 and leap:
        for g in c.foes:
            if g is f or g.hidden or abs(g.x - x) > 62 or abs(g.y - y) > 22: continue
            st = streak(c, 3, x, -u + (y - g.y) * 0, g.x, -g.high, max(y, g.y), 7, 3, 9, 6, .4, True); st['head'] = 1.; later(c, 3, lambda g=g: (weld(g, c, 3, 40, 3), weld(g, c, 3, -30, 3), g.hit(.8, 0, 1, 20, scrap=False))); later(c, 11, lambda g=g: bursts(h, g, dead, False))
def slash(h, clip, ii, a, b, n=3, go=5, how='both', hitv=.6, up=0, wide=1., z=5):      # a straight cut from a to b (px ahead, px up); the tip leads the light
    c = h.c; l = h.l; W = h.weapon; q = W.heat; f = h.f; side = h.dir in ('left', 'right'); x0 = h.x; ax, bx = h.x + a[0] * f, h.x + b[0] * f; V = 0 if side else (h.y - 18 if h.dir == 'up' else h.y + 16); w = (3.6, 4.6, 5.6)[l - 1] * (1 + .32 * q) * wide; ang = math.degrees(math.atan2(-(b[1] - a[1]), abs(b[0] - a[0]))) if f > 0 else math.degrees(math.atan2(-(b[1] - a[1]), b[0] - a[0]))
    st = streak(c, l, ax, -a[1], bx, -b[1], h.y, w, q, (6, 7, 8)[l - 1], z if h.dir != 'up' else -1); W.flare = .3 + .4 * q; done = set()
    for k in range(n):
        t = EASE[how]((k + 1) / n); st['head'] = t; h.act, h.i, h.own, h.held = clip, ii[min(len(ii) - 1, k * len(ii) // n)], None, True; h.x = x0 + go * t * f * side; aim(h, lerp(ax, bx, t), lerp(a[1], b[1], t), 8 + 4 * q)
        if k == n // 2:
            for g in front(h, 30 + 10 * l, 14): push(h, g, hitv, up, 16, scrap=False); spray(c, g.x, g.y, g.high, l, 0 if f > 0 else 180, 3 + 2 * l + 3 * q); q and weld(g, c, l, ang, q)
        yield
def down_(h): l = h.l; keys.tap('light'); yield from creep(h, 'swing', 0, 5, -128); yield from slash(h, 'swing', [1, 1, 2], (12, 30 + 6 * l), (30 + 9 * l, 2)); yield from rest(h, 3, .2)
def rise(h): l = h.l; keys.tap('light'); yield from creep(h, 'back', 0, 5, 70, 0); yield from slash(h, 'back', [0, 1, 2], (13, 2), (28 + 9 * l, 30 + 5 * l), up=.8); yield from rest(h, 3, .2)
def toss(h):                                            # the fourth: out of the hand, once through him and home; it comes home hotter than it went
    keys.tap('light'); l = h.l; q = h.weapon.heat; yield from errand(h, (28, 32, 38)[l - 1], 7, 2, 6, hit=nick(h, .35), heat=q, walk=2, heave=False, big=.8)
def clap(h, kill=False):                                # a light as it touches the hand: a third hotter, and the catch cut
    W = h.weapon; l = h.l; keys.tap('light'); yield from caught(h, 3); W.heat = min(3, W.heat + 1); q = W.heat; c = h.c; x, y, up = h.tip(REACH[l - 1] * q / 3); spray(c, x, y, up, l, -90, 4 + 3 * q, 1.6); V = h.dir in ('up', 'down')
    if not V: yield from slash(h, 'chop', [0, 1, 1], (10, 26 + 8 * l + 3 * q), (32 + 8 * l + 4 * q, 1), 3, 6, 'into', .8, wide=1.25)
    if q == 3: c.stop = 3; [bursts(h, g, kill) for g in list(c.foes) if getattr(g, 'welds', None) and abs(g.x - h.x) < 90]; W.flare = 1.4
    c.thud(h.x + (30 + 8 * l) * h.f * (not V), h.y, .3 + .15 * q)
    for k in range(5): h.act, h.i, h.own = 'chop', 2, None; h.ang = lerp(h.ang, 42, .4) if not V else h.ang; W.long *= .7; W.heat = max(0, 2 - k // 2) if q == 3 else q; yield
def wheel(h, n):                                        # light held: it turns before him, he walks behind it, and it heats as it turns
    c = h.c; l = h.l; W = h.weapon; keys.press('light', 3); f = h.f; keys.stick(f); yield from creep(h, 'glowy_throw', 0, 4, -120, 0); st = dict(a=-120); seen = {}; h.empty = True; W.flare = 1; W.heat = 0; far = lambda: h.x + (17 + REACH[l - 1] * .55) * f
    def show(sc, k): x = far(); sc.put(Cell(turner(c, l, 0, 0, 0, st['a'], W.heat + 10, f, .9, tail=.3 + .23 * W.heat), True), x, h.y, lift=14 + l * 2, shadow=False, z=2)
    fx(c, n, show)
    for k in range(n):
        if k % (n // 3) == 0: W.heat = min(3, 1 + k // (n // 3)); keys.stage(W.heat)
        st['a'] += (34 + 6 * W.heat) * f; h.x += .9 * f; h.act, h.i, h.own, h.held = 'glowy_catch' if k < 4 else 'move', 0 if k < 4 else k // 4 % 6, None, False; x = far(); motes(c, x, h.y, 15, l) if k % 2 == 0 else None
        if k % 6 == 2: c.burst('dirt', x, h.y + 2, 1, 3, 1.4, lift=1.4, shape='chip', rest=14, glow=False); scorch(c, [(x + i, h.y + 3 + (i % 2)) for i in range(-4, 4)], l, 26)
        for g in front(h, 30 + REACH[l - 1], 13):
            if c.t - seen.get(g, -99) > 6: seen[g] = c.t; push(h, g, 1.1, 0, 12, scrap=False); weld(g, c, l, (-50, 35, 5, 70)[k % 4], W.heat); spray(c, g.x, g.y, g.high, l, 180, 4 + 2 * l)
        yield
    h.empty = False; h.held = True; keys.let('light'); keys.stick(); W.heat = 2; yield from clap(h, True)
def pour(h, dead=True):                                 # heavy: all the heat goes down into the ground, a flame a third, never in one row
    c = h.c; l = h.l; W = h.weapon; q = W.heat; keys.tap('heavy'); yield from creep(h, 'chop', 0, 8, -152, -3); yield from slash(h, 'chop', [0, 1, 1], (6, 38 + 8 * l), (30 + 6 * l, 0), 3, 9, 'into', 1., 1, 1.5); c.stop = 2; c.jolt = 2 + l; tx = h.x + (30 + 4 * l) * h.f; c.thud(tx, h.y, .5 + .3 * l); W.heat = 0; W.flare = 1; f = h.f
    [bursts(h, g, dead) for g in front(h, 34 + 10 * l, 14)]; S = ((2, -5, 1.), (17, 6, .6), (31, -3, 1.25), (49, 4, .8))[:q + 1]; scorch(c, [(tx + i * f, h.y + 2 + 4 * math.sin(i * .3)) for i in range(-6, S[-1][0] + 5)], l, (34, 56, 80)[l - 1])
    for i, (d, e, r) in enumerate(S): pillar(c, tx + d * f, h.y + e, l, (15, 28, 46)[l - 1] * r, 16 + 6 * l, (2, 3, 3)[l - 1], wait=i * 4, z=-4 if e < 0 else 0); later(c, i * 4, lambda d=d, e=e: [(g.hit(1.2 * f, 0, 2.4, 18, scrap=False), l > 1 and aflame(c, g, l, 30), later(c, 12, lambda g=g: gone(c, g, l)) if dead else 0) for g in near(c, tx + d * f, h.y + e, 11, 12) if not getattr(g, 'black', 0) > c.t])
    for k in range(14): h.act, h.i, h.own = 'chop', 2 if k < 8 else 3, None; h.ang = 40 + k; W.long *= .8; yield
def great(h, n=8):                                           # heavy held: his throw, white hot: it welds all it meets out and home; the catch cut bursts them all
    c = h.c; l = h.l; yield from charge(h, n); hit = lambda g, w: (g.hit(.4 * w * h.f, 0, 0, 16, scrap=False), weld(g, c, l, 38 if w > 0 else -42, 3), spray(c, g.x, g.y, g.high, l, 0 if w * h.f > 0 else 180, 6 + 3 * l)); yield from errand(h, hit=hit, heat=3); h.weapon.heat = 2; yield from clap(h, True)
def b_light(level):
    c = Land(); h = Courier(c, 34, 65, level); h.weapon.cold = True; a = Mob(c, 72, 66, 'crab', hp=40); b = Mob(c, 160, 72, 'skeleton', hp=40); d = Mob(c, 236, 62, 'crab', hp=40)
    def go():
        W = h.weapon; keys.say('COLD: CUT, CUT, OUT OF THE HAND'); yield from h.stand(8); yield from down_(h); yield from rise(h); yield from toss(h); keys.say('EACH CATCH HEATS IT A THIRD'); yield from clap(h); come(b, h, 62, .6); yield from rise(h); yield from toss(h); yield from clap(h); yield from toss(h); keys.say('WHITE HOT: HIS WELDS BURST'); d.speed = 1.5; d.way = lambda: (h.x + 70, 62); yield from clap(h, True); yield from h.stand(12)
        keys.say('HELD: IT WHEELS AND HEATS'); b.way = None; come(d, h, 40, 2); yield from wheel(h, 27); yield from h.stand(26)
    return film(c, go, 210)
def b_heavy(level):
    c = Land(); h = Courier(c, 30, 65, level); h.weapon.cold = True; a = Mob(c, 68, 66, 'crab', hp=40); b = Mob(c, 150, 70, 'skeleton', hp=40); d = Mob(c, 184, 58, 'crab', hp=40)
    def go():
        W = h.weapon; W.heat = 1; keys.say('A THIRD HOT. THE CATCH: TWO'); yield from h.stand(8); yield from toss(h); yield from clap(h); keys.say('HEAVY: THE HEAT GOES IN THE GROUND'); yield from pour(h); yield from h.stand(12); keys.stick(-1); yield from h.go(28 - h.x, face='right'); keys.stick()
        come(b, h, 42, 1.4); d.speed = 1.6; d.way = lambda: (h.x + 72, 57); keys.say('HELD: WHITE HOT, IT WELDS THEM'); yield from great(h); b.way = d.way = None; yield from h.stand(44)
    return film(c, go, 210)
def b_updown(level):
    c = Land(); h = Courier(c, 88, 66, level, 'up'); h.weapon.cold = True; a = Mob(c, 92, 42, 'crab', hp=40); d = Mob(c, 116, 86, 'crab', hp=40); d.hidden = True
    def chain():                                        # before him, seen from above: flat streaks over the ground; above his head, or below his feet
        up = h.dir == 'up'; Y = (34, 24) if up else (-14, -26); W = h.weapon; W.heat = 1
        keys.tap('light'); yield from creep(h, 'swing', 0, 4, -150 if up else 160, 0); yield from slash(h, 'swing', [0, 1, 2], (-24, Y[0]), (30, Y[1])); yield from rest(h, 2); yield from toss(h); keys.tap('light'); yield from caught(h, 3); W.heat = 2; yield from slash(h, 'back', [0, 1, 2], (28, Y[0] + 3), (-26, Y[1] - 1), wide=1.2); yield from rest(h, 1); yield from toss(h); keys.tap('light'); yield from caught(h, 3); W.heat = 3; yield from slash(h, 'swing', [0, 1, 2], (-30, Y[0] - 3), (32, Y[1] + 2), wide=1.2); [bursts(h, g, True) for g in list(c.foes)]; W.heat = 0; yield from rest(h, 6)
    def go():
        keys.say('LOOKING UP'); keys.stick(0, -1); yield from h.stand(6, 'up'); keys.stick(); yield from chain(); keys.stick(0, 1); d.hidden = False; d.speed = 3; d.way = lambda: (92, 86); h.dir = 'down'; yield from h.go(0, -8, face='down'); keys.say('LOOKING DOWN'); keys.stick(); yield from h.stand(3, 'down'); d.way = None; yield from chain(); yield from h.stand(17, 'down')
    return film(c, go, 150)
def b_big(level):
    c = Land('heath'); h = Courier(c, 28, 65, level); h.weapon.cold = True; a = Mob(c, 116, 66, 'banger', hp=90)
    def go():
        keys.say('IT WELDS THE BIG ONE'); come(a, h, 44, 1.1); yield from h.stand(20); a.way = None; yield from toss(h); yield from clap(h); yield from toss(h); keys.say('NO CATCH CUT: IT COOLS, HE IS HIT'); yield from caught(h, 4); h.weapon.heat = 0; c.go(blow(a, h)); yield from h.stand(5); yield from h.hurt(-14); keys.say('AGAIN: THREE CATCHES'); come(a, h, 44, 1.5); yield from h.stand(5); a.way = None
        yield from toss(h); yield from clap(h); yield from toss(h); yield from clap(h); yield from pour(h, False); yield from h.stand(30)
    return film(c, go, 210)
def b_fight(level):
    c = Land('sand'); h = Courier(c, 18, 64, level); h.weapon.cold = True; a = Mob(c, 82, 64, 'crab', hp=40); b = Mob(c, 140, 73, 'skeleton', hp=40); e = Mob(c, 200, 66, 'banger', hp=90); d = Mob(c, 240, 56, 'crab', hp=40)
    def go():
        W = h.weapon; keys.say('NEVER AT REST'); keys.stick(1); come(b, h, 62, .8); yield from h.go(8); yield from h.go(17.5, run=True); keys.stick(); W.heat = 1; yield from toss(h); yield from clap(h); yield from toss(h); keys.say('WHITE HOT: IT LEAPS ON THE NEXT'); come(e, h, 60, 1.3); b.way = None; yield from clap(h, True)
        keys.stick(-1); yield from h.roll(-30, 11); keys.stick(); h.dir = 'right'; d.speed = 1.6; d.way = lambda: (h.x + 60, 55); come(e, h, 42, 1.6); yield from h.stand(5); W.heat = 1; yield from toss(h); keys.say('OR ALL OF IT INTO THE GROUND'); e.way = None; yield from clap(h); yield from pour(h); come(e, h, 40, .8); keys.say('THE GREAT THROW'); d.way = lambda: (h.x + 62, 57); yield from great(h, 6); e.way = d.way = None; yield from h.stand(28)
    return film(c, go, 230)
# ---- set c, the hood
def shine(h, D, half, n=16, ang=0, at=None, z=5, solid=True):      # the lamp open: a straight edged wedge out of it; it lights the ground, throws shadows, and shuts like a door
    c = h.c; l = h.l; f = h.f; V = h.dir in ('up', 'down'); base = {'up': -90, 'down': 90}.get(h.dir, 0 if f > 0 else 180) + ang * f; seed = random.randrange(99); y0 = h.y; O = at or (lambda: (h.x + h.hand()[0] + 4 * (0 if V else f), h.hand()[1] - h.lift)); ground = c.day.load() if c.day is not None else None
    def d(sc, k):
        ox, oy = O(); q = min(1, (k + 1) / 2) * min(1, (n - k) / 5); H = math.radians(half * q); L = D * min(1, .6 + k * .3); px = {}; lit = {}; a0 = math.radians(base); R = math.ceil(L)
        for u in range(5, R):
            m = math.tan(H) * u
            for v in range(-math.ceil(m), math.ceil(m) + 1):
                x, y = round(ox + math.cos(a0) * u - math.sin(a0) * v), round(oy + math.sin(a0) * u * (.72 if V else 1) + math.cos(a0) * v); e = m - abs(v); g = u / L
                if g > .72 + .28 * soft(v * 1.3, k // 2, seed): continue
                if V and base > 0 and g < .2: continue
                if k < (6 if V else 3) and solid and abs(v) < m * (.9 - .1 * k if V else .62 - .16 * k) and g < .96: px[x, y] = 'W' if abs(v) < m * .3 or l == 1 and abs(v) < m * .45 else 's' if l < 3 else 'o'
                elif e < (2.4 if k < 4 else 1.5) and kept(x, y, 1.5 - g * .9): px[x, y] = 'W' if g < .5 else RAY[l][1]
                elif kept(x + k // 3, y, (.8 if V and k < 9 else .34 if k < 6 else .2) * (1.2 - g)): px[x, y] = 's' if l > 1 else 'W'
                X, Y = round(x), round(y0 + y + 2)
                if ground and 0 <= X < sc.w and 0 <= Y < sc.h: lit[X, Y] = BACK.get(ground[X, Y], 'g')
        if ground: sc.now['flat'].insert(0, (Cell(lit, True), 0, 0)); [c.seen.append((ox + math.cos(a0) * D * i / 5, y0 + (math.sin(a0) * D * i / 5 if V else 0), 17)) for i in range(1, 6)] if hasattr(c, 'seen') else None
        for g in c.foes:                                # the shadows jump back
            dx = (g.x - ox) * f if not V else 99
            if g.hidden or not 6 < dx < D * .92 or abs(g.y - y0) > 15 or V: continue
            sh = {}; st = 1.1 + 1.5 * q * (1 - dx / D * .4); [sh.__setitem__((round(-b * st * f) + j * f, round(a * .42 + b * .1 * (1 if g.y < y0 else -1))), 'k' if ground else 'g') for a, b in g.cell().px for j in range(3)]; sc.flat(Cell(sh, True), g.x, g.y - 1)
        X0 = {(x, y): v for (x, y), v in px.items()}; T = []
        if l > 1 and 1 < k < n - 1:
            for s in (-1, 1):
                for i in range(3, 6) if V else range( 12 if l == 2 else 16):
                    u = L * (.2 + i * (.066 if l == 2 else .05) + .03 * noise2(i, s, 9)) if not V else L * (.38 + i * .1 + .05 * noise2(i, s, 9)); v = s * math.tan(H) * u; T.append((ox + math.cos(a0) * u - math.sin(a0) * v, oy + math.sin(a0) * u * (.72 if V else 1) + math.cos(a0) * v, (0, 13, 18)[l - 1] * (.2 + 1.1 * noise2(i, s, seed) ** 1.4) * q * (.45 if V else 1), 6 + (l > 2) * 1.5))
        F = tongues(T, k + seed, l) if T else {}; o_ = {**{q_: 'w' for q_ in ink(F) if q_ not in F}, **F}; out = {**X0, **o_}; out and sc.put(Cell({(a - round(ox), b): v for (a, b), v in out.items()}, True), ox, y0, shadow=False, z=z if h.dir != 'up' else -1)
    fx(c, n, d)
    if l == 1: [c.bit(h.x + f * random.uniform(16, D), h.y, random.uniform(2, 26), random.uniform(-.2, .4) * f, 0, random.uniform(-.1, .15), 0, random.randrange(16, 34), 'WWWyb', shape='dot', streak=0, sway=.3) for _ in range(16)] if not V else None
def swift(h, D, n=18):                                  # level 3: the fire swift leaves the lamp, two wings of flame, its feathers burn on in the grass
    c = h.c; f = h.f; x0, y, up = h.x + 10 * f, h.y, 15
    def d(sc, k):                                       # seen from above it flies out of the lamp: two sickle wings, feathers behind them, a forked tail
        o = min(1, .35 + k * .25) * (1 + .07 * math.sin(k * .8)); e = max(0, k - n * .6) / (n * .45); go = D * (.34 + .24 * EASE['out'](k / n)); px = {}
        for s in (1, -1):
            v = s * o * (1 if s < 0 else .66); A = spline([(4, 0), (13, 11 * v), (9, 25 * v), (-6, 37 * v), (-30, 45 * v)]); m = len(A)
            for i in range(11):
                t = .06 + i * .085; r = A[min(m - 1, int(m * t))]; g = (30 + 9 * noise2(i, 3) - 13 * t) * (1 - e * .5) * (.75 + .25 * o); sw = math.sin(k * .9 + i * 1.3) * 1.6; px.update(ink(stroke(spline([r, (r[0] - g * .55, r[1] + v * 2 + sw * .5), (r[0] - g, r[1] + v * (9 - 5 * t) + sw)]), lambda q: 8 * (1 - q) ** .7 * (1 - e * .5) + .3, lambda q, w: 's' if q < .3 and abs(w) < .75 else 'o' if q < .72 and abs(w) < .8 else 'r')))
            px.update(ink(stroke(A, lambda q: (8 * (1 - q) ** .6 + 1) * (1 - e * .5), lambda q, w: 'W' if w * s < .25 else 's')))
        for s in (-1, 1): px.update(ink(stroke(spline([(-4, 0), (-22, 3 * s), (-40, 10 * s + math.sin(k) * 2)]), lambda q: 6 * (1 - q) + .5, lambda q, w: 's' if q < .4 else 'o' if q < .75 else 'r')))
        px.update(ink(stroke(spline([(-18, 0), (4, 0), (20, 0)]), lambda q: 9 * math.sin(q * 2.6 + .35) ** .8 + .3, lambda q, w: 'W' if abs(w) < .55 else 's' if abs(w) < .85 else 'o')))
        px = {(round(a * f), b): v for (a, b), v in px.items() if soft(a, b + k, 5) > e * 1.15}; sc.put(Cell(px, True), x0 + go * f, y, lift=up, shadow=False, z=5); c.day is not None and c.light(x0 + go * f, y, 66 * (1 - e))
    fx(c, n, d)
    for i in range(6): pillar(c, x0 + D * (.22 + i * .15) * f, y + (-7, 6, -3, 9, -8, 3)[i], 3, 13 - i * .7, 24 + i * 3, 1 + i % 2, wait=n - 7 + i)
def crack(h, n=34):                                     # light held: the hood a crack open, a thin beam cuts as he turns it over the ground
    c = h.c; l = h.l; f = h.f; W = h.weapon; keys.press('light', 1); yield from creep(h, 'stab', 0, 5, 30, -1); keys.stage(1); D = (72, 92, 116)[l - 1]; seen = {}; W.glow = 2; st = {}
    def d(sc, k):
        a = lerp(-34, 40, EASE['both'](k / (n - 1))); st['a'] = a; hx, hy = h.hand(); ox, oy = h.x + hx + 3 * f, h.y + hy; ex, ey = ox + math.cos(math.radians(a)) * D * f, h.y + 3 + math.sin(math.radians(a)) * D * .5; q = min(1, (k + 1) / 3) * min(1, (n - k) / 4); P = [(lerp(ox, ex, i / 60) - ox, lerp(oy, ey, i / 60) - h.y) for i in range(5, 61)]
        px = stroke(P, lambda s: (1.2 + s * (13, 17, 22)[l - 1]) * q, lambda s, v: 'W' if abs(v) < .5 - .3 * s else (RAY[l][1] if abs(v) < .86 else RAY[l][2]) if soft(s * 40, v * 5 + k, 7) > s * .62 else None)
        if l > 1: px.update({p: v for p, v in tongues([(*P[i], (0, 7, 12)[l - 1] * noise2(i, k // 2), 4 + (l > 2)) for i in range(24, 55, 5)], k, l).items() if p not in px})
        px = {p: v for p, v in px.items() if math.hypot(*p) < D * (.72 + .24 * soft(p[1] * 2, k // 2, 3)) or v in 'r'}; sc.put(Cell({**{p: EDGE[l] for p in ink(px) if p not in px}, **px}, True), ox, h.y, shadow=False, z=(-.2 if a < -4 else 5))
        if c.day is not None: [c.light(ox + (ex - ox) * i / 5, h.y + (ey - h.y) * i / 5, 13) for i in range(1, 6)]
        if k % 2 == 0: scorch(c, [(ex - 2 * f, ey), (lerp(ox, ex, .8), lerp(h.y, ey, .8))], l, 26); motes(c, ex, ey, 2, l)
        for g in c.foes:
            u = (g.x - ox) * f / max(1, (ex - ox) * f)
            if not g.hidden and .1 < u < 1.05 and abs(h.y + (ey - h.y) * u - g.y) < 7 and c.t - seen.get(g, -99) > 9: seen[g] = c.t; g.hit(1.3 * f, 0, 0, 16, cut=round(a), scrap=False); spray(c, g.x, g.y, g.high, l, 0, 8); l > 1 and aflame(c, g, l, 24)
    fx(c, n, d); 
    for k in range(n): h.act, h.i, h.own = 'stab', 1 if k % 8 < 5 else 2, None; h.ang = clamp(st.get('a', -34) * .7, -30, 32); h.reel = None; yield
    keys.let('light'); W.glow = 0
def arcof(h, a0, a1, rx, ry, dx, up): f = h.f; return [(h.x + (dx + math.cos(math.radians(a)) * rx) * f, up - math.sin(math.radians(a)) * ry) for a in [lerp(a0, a1, i / 44) for i in range(45)]]
def chinks(h, P, live=7):                               # what the shutters let through as it swings: a few torn bars of light, none as long as the other
    c = h.c; l = h.l; seed = random.randrange(99); y = h.y; ox = round(P[0][0]); st = dict(head=1); g = h.weapon.glow; mx, my = (P[0][0] + P[-1][0]) / 2 - 6 * h.f, -(P[0][1] + P[-1][1]) / 2
    B = [(.0, .20, .47), (.0, .66, 1.), (.15, .52, .74), (.17, .02, .27), (.33, .30, .55), (.07, .80, .93)]
    def d(sc, k):
        e = max(0, k - 4) / (live - 3); px = {}
        for i, (inn, a, b) in enumerate(B[:4 + (l > 1) + (g > 1)]):
            b = min(b, st['head']); a += e * .3
            if b - a < .04: continue
            I = [(lerp(x, mx, inn) - ox, lerp(-u, my, inn)) for x, u in P[round(a * 44):round(b * 44) + 1]]
            if len(I) > 2: px.update(stroke(I, lambda s: (1.6 + .5 * g + (1.4, .4, -.2)[i % 3]) * math.sin(s * 2.7 + .25) ** .7 * (1 - e * .7), lambda s, v: (RAY[l][0] if s > .55 and i % 3 != 2 else RAY[l][1] if s > .25 else RAY[l][2])))
        px and sc.put(Cell({**{q: 'w' if l > 1 else 'n' for q in ink(px) if q not in px}, **px}, True), ox, y, shadow=False, z=-1 if h.dir == 'up' else 5)
    fx(c, live + 1, d); return st
def dull(h, clip, ii, P, n, go=0, how='both', hitv=.7, up=0):     # a blow with the hood down
    c = h.c; W = h.weapon; W.shut = True; st = chinks(h, P, (6, 7, 8)[h.l - 1]); x0 = h.x; side = h.dir in ('left', 'right')
    for k in range(n):
        t = EASE[how]((k + 1) / n); st['head'] = t; h.act, h.i, h.own, h.held = clip, ii[min(len(ii) - 1, k * len(ii) // n)], None, True; h.x = x0 + go * t * h.f * side; aim(h, *P[round(44 * t)], 6)
        if k == n - 2:
            G = front(h, 26 + 9 * h.l, 14)
            for g in G: push(h, g, hitv, up, 16, cut=30, scrap=False); spray(c, g.x, g.y, g.high, h.l, 0 if h.f > 0 else 180, 4 + 2 * W.glow)
            if G: W.glow = min(4, W.glow + 1); W.flare = .15 * W.glow
        yield
def slit(h, k):
    r = (24, 31, 40)[h.l - 1]; keys.tap('light')
    if k == 0: yield from creep(h, 'swing', 0, 5, -128); yield from dull(h, 'swing', [1, 1, 2], arcof(h, -95, 55, r, r, 9, 13), 3, 5)
    elif k == 1: yield from creep(h, 'back', 0, 4, 84, 0); yield from dull(h, 'back', [0, 1, 2], arcof(h, 70, -78, r * 1.1, r, 8, 14), 3, 5, up=.6)
    else: yield from creep(h, 'sweep', 0, 5, -160); yield from dull(h, 'sweep', [0, 1, 2], arcof(h, -75, 78, r * 1.35, r * .5, 9, 12), 3, 6)
    yield from rest(h, 4, .2)
def swift(h, D, n=18):                                  # level 3: the fire swift leaves the lamp: one bird from above, back and tail dark against the fire, no head to look at but a beak
    c = h.c; f = h.f; x0, y, up = h.x + 10 * f, h.y, 15
    def d(sc, k):
        o = min(1, .35 + k * .25) * (1 + .07 * math.sin(k * .8)); e = max(0, k - n * .6) / (n * .45); go = D * (.30 + .3 * EASE['out'](k / n)); px = {}
        for s in (-1, 1): px.update(ink(stroke(spline([(-6, 0), (-24, 4 * s), (-44, 12 * s + math.sin(k) * 2)]), lambda q: 7 * (1 - q) + .5, lambda q, w: 's' if q < .3 else 'o' if q < .7 else 'r')))
        for s in (1, -1):
            v = s * o * (1 if s < 0 else .66); A = spline([(6, 0), (13, 11 * v), (9, 25 * v), (-6, 37 * v), (-30, 45 * v)]); m = len(A)
            for i in range(11):
                t = .06 + i * .085; r = A[min(m - 1, int(m * t))]; g = (30 + 9 * noise2(i, 3) - 13 * t) * (1 - e * .5) * (.75 + .25 * o); sw = math.sin(k * .9 + i * 1.3) * 1.6; px.update(ink(stroke(spline([r, (r[0] - g * .55, r[1] + v * 2 + sw * .5), (r[0] - g, r[1] + v * (9 - 5 * t) + sw)]), lambda q: 8 * (1 - q) ** .7 * (1 - e * .5) + .3, lambda q, w: 's' if q < .3 and abs(w) < .75 else 'o' if q < .72 and abs(w) < .8 else 'r')))
            px.update(ink(stroke(A, lambda q: (7 * (1 - q) ** .6 + 1) * (1 - e * .5), lambda q, w: 'W' if w * s < .25 else 's')))
        px.update(stroke([(-20, 0), (0, 0), (23, 0)], lambda q: 7 * math.sin(q * 2.7 + .3) ** .9 + .2, lambda q, w: 'W' if q > .45 else 's' if q > .2 else 'o'))
        px = {(round(a * f), b): v for (a, b), v in px.items() if soft(a, b + k, 5) > e * 1.15}; sc.put(Cell(px, True), x0 + go * f, y, lift=up, shadow=False, z=26); c.day is not None and c.light(x0 + go * f, y, 66 * (1 - e))
    fx(c, n, d)
    for i in range(6): pillar(c, x0 + D * (.22 + i * .15) * f, y + (-7, 6, -3, 9, -8, 3)[i], 3, (12, 7, 17, 9, 14, 8)[i], 24 + i * 3, 1 + i % 2, wait=n - 7 + i)
def unhood(h, dead=True):                               # the last blow: the low stab with the lamp open
    c = h.c; l = h.l; W = h.weapon; g_ = W.glow / 3; keys.tap('light'); yield from creep(h, 'long_lunge', 0, 7, 8, -5); D = round((60, 80, 104)[l - 1] * (.6 + .4 * min(1, g_))); W.shut = False; W.flare = 1.2; half = (13, 15, 17)[l - 1]
    G0 = front(h, 40, 14); L = [q * clamp(((abs(G0[0].x - h.x) if G0 else 99) - 24) / 18) for q in (9, 6, 3)]; bird = l == 3 and g_ > .8
    for k in range(3): h.act, h.i, h.own = 'long_lunge', 1, None; h.x += L[k] * h.f; h.ang = 4 - k * 2; k == 0 and shine(h, D, half, 14 + l); yield
    if bird: swift(h, D)
    scorch(c, [(h.x + (14 + i) * h.f, h.y + 3 + random.uniform(-1, 1) * (2 + i * .14)) for i in range(0, D - 20, 3)], l, (34, 52, 76)[l - 1]); struck(h, D, l, dead); c.stop = 1; W.glow = 0
    for k in range(13 + l): h.act, h.i, h.own = 'long_lunge', 1 if k < 6 else 2 if k < 11 else 3, None; h.ang = -2 + max(0, k - 8); h.x -= .4 * h.f * (k > 6); yield
    W.shut = True; h.x = round(h.x)
def struck(h, D, l, dead=True):                         # who stands in the light is black against it, then he burns
    for g in front(h, D, 15):
        push(h, g, (1.6, 2.1, 2.6)[l - 1] * (1 if h.dir in ('left', 'right') else .3), (1.2, 1.8, 2.4)[l - 1], 24, scrap=False); cutout(h.c, g, (8, 10, 12)[l - 1], ('W', 's', 's')[l - 1]); spray(h.c, g.x, g.y, g.high, l, 0 if h.f > 0 else 180, 5 + 3 * l, 3); l > 1 and later(h.c, 9, lambda g=g: aflame(h.c, g, l, 6 + 8 * l))
        if dead: later(h.c, 15, lambda g=g: gone(h.c, g, l))
def slam(h, dead=True):                                 # heavy: shut, down into the turf; the blow springs the hood and the light bursts out low and wide
    c = h.c; l = h.l; W = h.weapon; keys.tap('heavy'); W.shut = True; yield from creep(h, 'chop', 0, 9, -152, -3); r = (26, 34, 44)[l - 1]; yield from dull(h, 'chop', [0, 1, 1], arcof(h, -104, 58, r, r * 1.1, 9, 12), 3, 8, 'into', 1); W.shut = False; W.flare = 1.4; c.stop = 2; c.jolt = 2 + l; tx = h.x + 26 * h.f; c.thud(tx, h.y, .5 + .3 * l)
    D = (52, 70, 92)[l - 1]; shine(h, D, (24, 26, 28)[l - 1], 14 + l); l > 1 and [pillar(c, tx + (0, 17, 29, 52, 61)[i] * h.f, h.y + (3, -7, 8, -4, 5)[i], l, (0, 17, 30)[l - 1] * (1, .6, 1.1, .7, .9)[i], 20 + 8 * l, 2 + i % 2, wait=1 + 2 * i) for i in range((0, 3, 5)[l - 1])]; scorch(c, [(tx + i * h.f, h.y + 3 + random.uniform(-1, 1) * (2 + i * .2)) for i in range(0, D - 26, 2)], l, (34, 56, 80)[l - 1]); struck(h, D, l, dead); W.glow = 0
    for k in range(16 + l): h.act, h.i, h.own = 'chop', 2 if k < 10 else 3, None; h.ang = 36 + k * .8; W.long *= .8; yield
    W.shut = True
def beacon(h):                                          # heavy held: his throw with the lamp wide open: one beam out of the lamp sweeps the land as it turns; in the hand it snaps shut
    c = h.c; l = h.l; W = h.weapon; W.shut = True; keys.press('heavy', 3); yield from creep(h, 'chop', 0, 6, -146, -3)
    for s in (1, 2, 3):
        keys.stage(s); W.glow = s + (s == 3); W.flare = .1 * s
        for k in range(8): h.act, h.i, h.own, h.reel = 'chop', 0, None, True; h.tremble = s > 1 and k % 3 == 0; h.ang = -148 - 2 * s + math.sin(k); yield
    h.tremble = 0; keys.let('heavy'); W.shut = False; W.flare = 1; f = h.f; at = {}
    def beam(sc, k):
        if 'p' not in at or h.empty is False: return
        X, Y, up = at['p']; a = math.radians(h.turn + 180); u, v = math.cos(a), math.sin(a); r0 = REACH[l - 1] * .45 - 3; slow = clamp(1.5 - abs(h.turn - at.get('last', h.turn)) / 40, .35, 1); at['last'] = h.turn; R = r0 + (44, 60, 80)[l - 1] * slow * (.3 if u * f < -.35 else 1); w1 = (12, 17, 22)[l - 1]; e = 1.
        px = stroke([(u * r0, v * r0 - up), (u * R, v * R * .7 - up * .6)], lambda s: 2 + s * w1 * e, lambda s, w: ('W' if abs(w) < .45 - .2 * s else RAY[l][1] if abs(w) < .8 else RAY[l][2]) if s < .72 + .28 * soft(w * 9, k // 2, 4) and (s < .55 or kept(round(s * 90), round(w * 9), 1.5 - s)) else None)
        c.day is not None and [c.light(X + u * R * i / 3, Y + v * R * i / 5, 20) for i in (1, 2, 3)]; px and sc.put(Cell(px, True), X, Y, shadow=False, z=.8 if v > 0 else -8)
    fx(c, 40, beam)
    def line(x, y, k, out): at['p'] = (x, y, 11)
    hit = lambda g, w: (g.hit(.5 * w * f, 0, (.6, 1.2, 1.8)[l - 1], 20, cut=20, scrap=False), spray(c, g.x, g.y, g.high, l, 0, 6 + 4 * l), l > 1 and aflame(c, g, l, 30))
    yield from errand(h, hit=hit, heat=3, line=line); yield from caught(h, 3); W.shut = True; W.glow = 3
def c_light(level):
    c = Night(); h = Courier(c, 30, 65, level); a = Mob(c, 66, 66, 'crab', hp=40); b = Mob(c, 118, 74, 'skeleton', hp=40); d = Mob(c, 206, 60, 'crab', hp=40); lamplit(c); h.weapon.shut = True
    def go():
        keys.say('THE HOOD IS SHUT. EACH HIT WAKES IT'); yield from h.stand(10); yield from slit(h, 0); yield from slit(h, 1); yield from slit(h, 2); come(b, h, 50, .5); keys.say('THE LAST BLOW OPENS IT'); yield from unhood(h); d.speed = 2.6; d.way = lambda: (104, 64); yield from h.stand(16); keys.stick(-1); yield from h.go(30 - h.x, face='right'); keys.stick()
        keys.say('HELD: A CRACK OPEN, IT CUTS'); d.way = None; yield from crack(h); h.weapon.glow = 0; yield from h.stand(24)
    return film(c, go, 210)
def c_heavy(level):
    c = Night(); h = Courier(c, 30, 65, level); a = Mob(c, 64, 66, 'crab', hp=40); b = Mob(c, 176, 72, 'skeleton', hp=40); d = Mob(c, 214, 59, 'crab', hp=40); lamplit(c); h.weapon.shut = True
    def go():
        keys.say('HEAVY: IT SPRINGS OPEN AT THE BOTTOM'); yield from h.stand(8); yield from slit(h, 0); yield from slit(h, 1); yield from slam(h); yield from h.stand(14); keys.stick(-1); yield from h.go(30 - h.x, face='right'); keys.stick(); keys.say('HELD: HIS THROW, THE LAMP WIDE OPEN'); come(b, h, 46, 2.2); d.speed = 2.6; d.way = lambda: (h.x + 62, 58); yield from beacon(h); b.way = d.way = None
        keys.say('CAUGHT IT SNAPS SHUT. A LIGHT: OPEN'); yield from unhood(h); h.weapon.glow = 0; yield from h.stand(26)
    return film(c, go, 210)
def c_updown(level):
    c = Night(); h = Courier(c, 88, 66, level, 'up'); a = Mob(c, 90, 40, 'crab', hp=40); d = Mob(c, 116, 86, 'crab', hp=40); d.hidden = True; lamplit(c); h.weapon.shut = True; W = h.weapon
    def arc(w0, w1): R = 34; up = h.dir == 'up'; return [(h.x + math.sin(math.radians(a)) * R, (20 + math.cos(math.radians(a)) * R * .55) if up else -4 - math.cos(math.radians(a)) * R * .55) for a in [lerp(w0, w1, i / 44) for i in range(45)]]
    def chain():
        up = h.dir == 'up'
        for w, clip in ((-1, 'swing'), (1, 'back')) if up else ((1, 'swing'), (-1, 'back')): keys.tap('light'); yield from creep(h, clip, 0, 5, (-150 if w > 0 else -30) if up else (160 if w > 0 else 20), 0); yield from dull(h, clip, [0, 1, 2], arc(-75 * w, 75 * w), 3); yield from rest(h, 4)
        W.glow = 3; keys.tap('light'); yield from creep(h, 'thrust', 0, 7, -70 if up else 128, 0); W.shut = False; W.flare = 1.2; own = (5, -13) if up else (-10, -7); s = -1 if up else 1; shine(h, 50, 30, 15, at=lambda: (h.x + own[0], own[1] + 4 * s))
        scorch(c, [(h.x + random.uniform(-.5, .5) * i, h.y + s * (10 + i)) for i in range(0, 24, 2)], level, 40); struck(h, 44, level, True); W.glow = 0
        for k in range(17): h.act, h.i, h.own = 'thrust', 1 if k < 9 else 2, own; h.ang = -80 if up else 118; yield
        W.shut = True
    def go():
        keys.say('LOOKING UP'); keys.stick(0, -1); yield from h.stand(6, 'up'); keys.stick(); yield from chain(); yield from h.stand(8); d.hidden = False; d.speed = 3; d.way = lambda: (92, 86); keys.stick(0, 1); h.dir = 'down'; yield from h.go(0, -8, face='down'); keys.say('LOOKING DOWN'); keys.stick(); yield from h.stand(6, 'down'); d.way = None; yield from chain(); yield from h.stand(24, 'down')
    return film(c, go, 150)
def c_big(level):
    c = Land('heath'); h = Courier(c, 30, 65, level); a = Mob(c, 118, 66, 'banger', hp=90); h.weapon.shut = True
    def go():
        keys.say('BY DAY, A BIG ONE'); come(a, h, 42, 1.1); yield from h.stand(24); a.way = None; yield from slit(h, 0); yield from slit(h, 1); yield from slit(h, 2); yield from unhood(h, False); yield from h.stand(3); c.go(blow(a, h)); yield from h.stand(5); yield from h.hurt(-14); yield from h.stand(3); come(a, h, 44, 1.6); keys.say('IT SHRINKS FROM THE LIGHT'); yield from h.stand(8); a.way = None; yield from slit(h, 0); yield from slam(h, False); come(a, h, 70, .8); yield from h.stand(34)
    return film(c, go, 210)
def c_fight(level):
    c = Night(); h = Courier(c, 18, 65, level); a = Mob(c, 86, 65, 'crab', hp=40); b = Mob(c, 150, 74, 'skeleton', hp=40); d = Mob(c, 226, 57, 'imp', hp=40); e = Mob(c, 200, 67, 'banger', hp=90); lamplit(c); h.weapon.shut = True
    def go():
        W = h.weapon; keys.say('HE FIGHTS IN THE DARK'); keys.stick(1); come(b, h, 58, .8); yield from h.go(8); yield from h.go(24.5, run=True); keys.stick(); yield from slit(h, 0); W.glow = 2; yield from slit(h, 2); keys.say('AND THEN HE OPENS THE LAMP'); b.way = None; yield from unhood(h); e.free = 1; come(e, h, 60, 3.4)
        keys.stick(-1); yield from h.roll(-30, 11); keys.stick(); h.dir = 'right'; come(e, h, 46, 3.4); yield from h.stand(8); yield from slam(h); d.speed = 1.8; d.way = lambda: (h.x + 60, 58); come(e, h, 40, .7); yield from beacon(h); e.way = d.way = None; yield from unhood(h); W.glow = 0; yield from h.stand(27)
    return film(c, go, 230)
SCENES = dict(arms=arms, **{f'{s}_{k}': globals()[f'{s}_{k}'] for s in 'abc' for k in ('light', 'heavy', 'big', 'fight', 'updown')}); LEVELS = {**{f'{s}_{k}': (2,) for s in 'abc' for k in ('big', 'updown')}, **{f'{s}_fight': (3,) for s in 'abc'}}
