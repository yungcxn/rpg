# fronts_pack.py: set a of chapter 7, redrawn. Hound: a running fire, long and low, torn at the back: it leaps from tuft to tuft and burns only where it lands. once it has struck it lies behind the foe as a flat
# glowing bed; called, the bed stands up. Glow: the shine as light on the field, for any set: start(L, x, y, shine=True) in fronts_moves.py makes it, off by default
from fronts_fire import *
import fire as old
class Glow(Shine):
    """tufts near a fire gold, farther ones orange, a gold edge on every foe on the side of the fire. he himself keeps the light he had"""
    mute = False
    @property
    def lamps(s): return [] if s.mute else [l for l in s.was + s.now if l[3] is not s.c.me]
    def lay(s, sc, t):
        s.mute = True; super().lay(sc, t); s.mute = False; L = [(a, b, r / 17, o is None) for a, b, r, o in s.lamps] + [(a, b, .8, False) for a, b, r, o in s.was + s.now if o is s.c.me]; B = {}; burnt = lambda q: q in s.old and t - s.old[q][0] < 24
        for f in s.c.foes:
            if 'cell' not in f.__dict__: f.cell = lambda f=f, old=f.cell: s.edge(old(), f.x, f.y, f, False)
        if not L: return
        far = lambda x, y: min(math.hypot(x - a, (y - b) * 1.5) / max(z, .1) for a, b, z, _ in L) + 2.5 * noise2(x, y, t // 5)
        for (cx, cy), T in s.tufts.items():
            d = far(cx, cy)
            if d < 38: [B.__setitem__(q, 's' if d < 21 or d < 27 and q[1] <= cy - 2 else 'o') for q in T if not burnt(q)]
        M = [l for l in L if l[3]]
        for i in range(0, 200, 11):                     # the lawn between them: a few blades that lean from the fire
            for j in range(40, 112, 8):
                x, y = i + fl(8 * noise2(i, j, 5)), j + fl(6 * noise2(i, j, 6)); d, a = min(((math.hypot(x - a, (y - b) * 1.5) / max(z, .1), a) for a, b, z, _ in M), default=(99, 0)); w = 1 if x > a else -1
                if d > 17 or s.hard[max(0, x - 3):x + 4, max(0, y - 4):y + 1].any(): continue
                for e, n in ((-2, 3), (0, 5), (2, 2)):
                    for h in range(n): q = x + e + (h // 2) * w, y - h; burnt(q) or B.__setitem__(q, 's' if h or d < 12 else 'o')
        sc.flat(Cell(B, True), 0, 0)
def singe(c, f, n=26):                                  # what burns on a foe that walks on: a torn flag of fire off its back, it stays seen itself
    t0 = c.t; sd = random.randrange(40)
    def d(sc, t):
        k = (t - t0) / n
        if k >= 1 or f.hidden: return
        m = (1 - k ** 3) * (1.35 if f.big else 1); b = -f.f; q = noise2(t // 3, 1, sd); px = fire([((3 * b, -7 * m, 2.2 * m), (6 * b, -11 * m, 2 * m), ((11 + 3 * q) * b, (-14 - 3 * q) * m, .4), 1.25), ((-2 * b, -8 * m, 1.7 * m), (0, -11 * m, 1.5 * m), (4 * b, (-15 + 3 * q) * m, .4), 1.05)], t, sd, HOT[c.lv - 1], max(0, k * 1.6 - .7), 1., False)
        px and sc.put(Cell(px, True), f.x, f.y, lift=f.lift + (5 if f.big else 0), shadow=False, z=1); c.shine.lamp(f.x, f.y, 9 * m + .1, f)
    c.each.append(d)
def breaks_(c, f, w=1, power=1.9, n=5):                 # it dies: its pieces go up the field, behind it all, never into the fire that killed it
    if f.hidden: return
    k = len(c.pieces); f.wreck(power, n, .8 * w)
    for i, p in enumerate(c.pieces[k:]): p.vy = -abs(p.vy) - .5 - .9 * noise2(i, 3, int(f.x)); p.rest = min(p.rest, 17 + 2 * i)
def bite(c, f, way=1, hard=False, flag=True):                      # the first fire throws it back and it burns, the second or a tall one ends it. a big one counts to stands
    if f.hidden or getattr(f, 'dying', False): return
    f.burns = getattr(f, 'burns', 0) + (2 if hard else 1); w = way or 1; spikes(c, f.x - 3 * w, f.y + 1, 6, .8 + .3 * hard, HOT[c.lv - 1], life=7)
    if f.big: f.hit(1 * w, stun=14, size=1.1); f.burns >= getattr(f, 'stands', 6) and (setattr(f, 'stunned', 60), setattr(f, 'dying', True), c.go(after(12, later(lambda: breaks_(c, f, w, 2.4, 12))))) or flag and singe(c, f, 30)
    elif f.burns > 1: f.dying = True; f.hit(2.2 * w, up=1.6, size=1.1); c.stop = max(c.stop, 1); c.go(after(3, later(lambda: breaks_(c, f, w))))
    else: f.hit(2 * w, stun=13, size=.7); singe(c, f)
def onward(f, me, v=.6, d=26, dy=0): f.speed = v; f.way = lambda: (me.x + d * (1 if f.x > me.x else -1), me.y + dy)      # it walks on at him, through whatever lies there
class Hound:
    """one running fire. keep: it lies down 10 px behind whom it struck, else at the end of its way. tall: a stood up one, its bite is hard"""
    def __init__(s, c, x, y, seed, size=1., wait=0, y1=None, far=90, way=1, keep=False):
        s.c, s.x, s.y, s.seed, s.size, s.t0, s.way, s.far, s.keep = c, x, y, seed, size, c.t + wait, way, far, keep; s.y1 = y if y1 is None else y1; s.x0 = x; s.y0 = y; s.h = 0.; s.H = [(x, y, 0.)]; s.met = set(); s.hard = s.gone = s.over = False; s.dead = None; s.k = s.n = s.born = 0; s.rest = 0; s.flat = 0.; s.stop = None; s.up = 0.; s.calls = None; s.lies = False; s.tall = 0.; s.landed = None; s.most = 1.; s.holds = None; c.each.append(s.draw)
    def goal(s):                                        # the next tuft on its way, or the spot behind the foe
        if s.stop is not None: return s.stop, s.y1
        end = s.x0 + s.way * s.far; left = (end - s.x) * s.way; X = s.x + s.way * min(left, 19 + 9 * noise2(s.n, 3, s.seed)); Y = lerp(s.y0, s.y1, min(1, abs(X - s.x0) / (min(s.far, 90) * .3)))
        if left < 30: return end, Y
        return min([(x, y + 3) for x, y in getattr(s.c.shine, 'tufts', {}) if 15 < (x - s.x) * s.way < 31 and abs(y + 3 - Y) < 6], key=lambda q: abs(q[0] - X), default=(X, Y))
    def lands(s):
        z = s.size; s.k = 0; s.h = 0; s.flat = 1.; s.rest = 2 + int(3 * noise2(s.n, 5, s.seed)); s.c.shine.ash(s.x, s.y, 9.5 * z, 3.8 * z); s.c.burst('ember', s.x + 6 * s.way, s.y + 1, 2, 3, 1.4, 0 if s.way > 0 else 180, 80, lift=1., life=10); s.landed and s.landed(s)
        if (s.x0 + s.way * s.far - s.x) * s.way < 2 or s.stop is not None:
            if s.keep: s.lies = True; s.up = 0.
            else: s.dead = s.c.t
    def step(s, t):
        s.born += 1; s.flat = max(0, s.flat - .2)
        if s.dead is None and not s.lies and not s.over:
            for f in s.c.foes:
                if f not in s.met and not f.hidden and f.lift < 9 and abs(f.y - s.y) < 9 and -8 < (f.x - s.x) * s.way < 10:
                    s.met.add(f); bite(s.c, f, s.way, s.hard, s.holds is None)
                    if f.big and s.holds is not None: s.gone = True; clasp(s.c, f, s.holds); return
                    if s.keep and f.big: s.far = max(s.far, abs(f.x + s.way * (26 + s.seed % 3 * 10) - s.x0))
                    if s.keep and not f.big: s.stop = f.x + s.way * 23; s.y1 = lerp(s.y, s.y1, .7); s.k and (setattr(s, 'fro', (s.x, s.y, s.h)), setattr(s, 'to', (s.stop, s.y1)), setattr(s, 'k', 0), setattr(s, 'cut', True))
        if s.lies or s.dead is not None: return
        if s.rest > 0: s.rest -= 1; return
        if s.k == 0: s.n += 1; cut = getattr(s, 'cut', False); s.cut = False; s.fro = s.fro if cut else (s.x, s.y, 0.); s.to = s.to if cut else s.goal(); d = abs(s.to[0] - s.fro[0]); s.hop = max(3, fl(d / (4.4 + .5 * s.hard)))
        s.k += 1; u = s.k / s.hop; v = lerp(u, u * u * (3 - 2 * u), .4); s.x, s.y = lerp(s.fro[0], s.to[0], v), lerp(s.fro[1], s.to[1], v); s.h = s.fro[2] * (1 - u) + min(9, 2.4 + .25 * abs(s.to[0] - s.fro[0])) * s.size ** .5 * math.sin(math.pi * u)
        if u >= 1: s.lands()
    def run(s, far, way=None, y1=None, hard=False):     # off again
        s.way = way or s.way; s.x0, s.y0 = s.x, s.y; s.y1 = s.y if y1 is None else y1; s.far = far; s.lies = False; s.keep = False; s.stop = None; s.k = 0; s.rest = 0; s.met = set(); s.hard = hard; s.H = [(s.x, s.y, 0.)]; s.calls = None
    def call(s, far, way=None, y1=None, rise=8, stay=5, hard=True, with_=None):     # the growl: low, then tall, then it runs. with_: another bed that comes into this one first
        def g():
            if with_:
                with_.run(max(4, abs(s.x - with_.x)), 1 if s.x > with_.x else -1, s.y); k = 0
                while k < 14 and with_.dead is None: k += 1; yield
                with_.gone = True; s.size *= 1.3
            for i in range(rise): s.up = 1.12 * EASE['out']((i + 1) / rise); yield
            s.c.burst('ember', s.x, s.y, 12, 6, 1.6, 270, 120, lift=1.6, life=18); s.tall = 1.
            for f in s.c.foes:                          # whoever stands over the bed is taken by it as it stands up
                if hard and not f.hidden and abs(f.x - s.x) < 13 and abs(f.y - s.y) < 9: s.met.add(f); bite(s.c, f, s.way, True)
            for i in range(stay): s.up = 1.12 - .12 * i / stay; yield
            m = s.met if hard else set(); s.run(far, way, y1, hard); s.met = m; s.up = 1.
            while s.up > 0: s.up = max(0, s.up - .2); yield
        s.c.go(g())
    def leap(s, x, y, n=16, high=30):                   # the wings throw it over them
        s.over = True; s.lies = False; a, b = s.x, s.y; s.way = 1 if x > a else -1; s.up = 0.
        for i in range(n): u = (i + 1) / n; s.x, s.y, s.h = lerp(a, x, u), lerp(b, y, u), high * math.sin(math.pi * u); yield
        s.over = False; s.keep = True; s.stop = x; s.lands()
    def draw(s, sc, t):
        if t < s.t0 or s.gone: return
        s.over or s.step(t); s.H.insert(0, (s.x, s.y, s.h)); del s.H[12:]; die = 0 if s.dead is None else (t - s.dead) / 11
        if die >= 1: s.gone = True; return
        if s.lies and s.up < .95: s.bed(sc, t, 1 - s.up)
        c, w, z = s.c, s.way, s.size * min(1, .5 + s.born / 8); hot = HOT[c.lv - 1]; n = lambda i: noise2(i, t // 3, s.seed)
        if s.up > .05 and s.lies: px = s.stands(t, z)
        elif s.lies: return
        else:
            q = lambda i: (lambda p: (p[0] - s.x, p[1] - s.y - p[2]))(s.H[min(i, len(s.H) - 1)]); T = lambda i, dx, dy: (q(i)[0] + dx * w * z, q(i)[1] + dy * z); f = s.flat; m = 1 + .5 * s.up
            S = [((*T(0, 0, -2), 2.9 * z), (*T(2, -3, -3 - f), 3. * z), (*T(6, -9, -4 - 3 * n(1)), .5), 1.42), ((*T(1, 0, -3), 2.3 * z), (*T(3, -2, -6 * m), 2.1 * z), (*T(6, -5, (-9 - 5 * n(2)) * m), .4), 1.12), ((*T(1, -1, -1), 2. * z), (*T(4, -4, 0), 1.9 * z), (*T(8, -8 - 4 * n(3), 0), .4), 1.02),
                 ((*T(0, 1, -2), 2.3 * z), (*T(0, 6, -3 + 2 * f), 1.8 * z), (*T(0, 11 + 3 * n(4), -1 + f - 4 * (s.h > 3)), .4), 1.3), ((*T(0, 0, -1), 1.8 * z), (*T(0, 4, 0), 1.5 * z), (*T(0, 7 + 2 * n(5), 1), .4), 1.15)]
            if s.up > .1: S += [((*T(0, -1, -3), 2.8 * z), (*T(1, -3, -11 * s.up - 3), 2.5 * z), (*T(3, -5, -24 * s.up - 3), .5), 1.2)]
            if f > .1: S += [((*T(0, -2, 0), 2.3 * z), (*T(0, -8 * f - 2, -1), 1.9 * z), (*T(0, -15 * f - 2, -4 * n(6)), .4), 1.1), ((*T(0, 3, 1), 2.2 * z), (*T(0, 9 * f, 1), 1.8 * z), (*T(0, 16 * f, -3), .4), 1.15)]
            s.h > 3 and sc.flat(Cell({(i, j): 'g' for i in range(-9, 8) for j in range(-1, 3) if (i / 9) ** 2 + ((j - .5) / 2) ** 2 < .4 + .8 * noise2(i, j, s.seed)}), s.x - 5 * w, s.y); px = fire(S, t, s.seed, hot, die, 1.15, False)
        px and sc.put(Cell(px, True), s.x, s.y, shadow=False, z=2 + 2 * s.over); die < .6 and c.shine.lamp(s.x, s.y, (17 + 14 * s.up) * s.size * (1 - die))
        t % 3 == 0 and die < .5 and c.rise_('ember', s.H[-1][0] if not s.lies else s.x + random.uniform(-7, 7), s.y, 5 + 14 * s.up, 1, 4, .8, 14)
    def stands(s, t, z):                                # tall: one tongue leads, four of unlike height about it, none from the same foot
        w, u = s.way, s.up; n = lambda i: noise2(i, t // 3, s.seed); m = lambda i: noise2(i, 7, s.seed); S = [((-9 * w * z, 0, 2.2 * z), (0, 1.5 * z, 2.9 * z), (12 * w * z, -1.5 * z, 1.3), 1.3)]
        for i, (x, y, h, lean, r, hot) in enumerate(((0, 0, 32, 9, 4.6, 1.42), (-7, -2, 14, -3, 3.4, 1.1), (6, 2, 19, 12, 3.6, 1.22), (-12, 1, 6, -9, 2.4, 1.), (12, 0, 7, 11, 2.6, 1.05), (-3, 0, 23, 1, 3.4, 1.18))):
            h *= u * s.most * (.85 + .3 * m(i)) + .12 * n(i); x += 3 * m(i + 9) - 1.5; S.append(((x * w * z, y * z, r * z), ((x - .5 * lean - 1) * w * z, (y - .52 * h) * z, r * (.6 + .2 * m(i + 3)) * z), ((x + lean + 3 * n(i + 5)) * w * z, (y - h) * z, .45), hot))
        return fire(S, t, s.seed, HOT[s.c.lv - 1], 0, 1.25, False)
    def bed(s, sc, t, k=1.):                            # flat: a torn bed of glow, its white moves slowly in it, no tongue
        z = s.size * (.7 + .3 * min(1, k)); a, b = 14 * z, 4.8 * z; o = {}; beat = .5 + .5 * math.sin(t * .22 + s.seed); R = random.Random(s.seed); P = [(0, 0, 9 * z, 2.6 * z), (R.uniform(-9, -6) * z, R.choice((-2, 2)) * z, 6 * z, 1.5 * z), (R.uniform(6, 9) * z, R.choice((-1.6, 2)) * z, 7 * z, 1.4 * z), (R.uniform(-4, 4) * z, 3 * z, 5 * z, 1.1 * z)]
        for x in range(-fl(a * 1.4), fl(a * 1.4) + 1):
            for y in range(-fl(b * 1.3), fl(b * 1.3) + 1):          # soot, and in it pools of unlike size that glow in long streaks
                e = math.hypot(x / a, y / b) + 1.2 * (soft(x * .5 + 70, y * 1.6 + 40, s.seed) - .5); d = min(math.hypot((x - q[0]) / q[2], (y - q[1]) / q[3]) for q in P) + 1.1 * (soft(x * .4 + 20, y * 2.4 + 60, s.seed + 9) - .5)
                if d > .98: e < .72 and o.__setitem__((x, y), 'k' if e < .5 else 'w'); continue
                v = d + .9 * (soft(x * .34 + t * .06 + 90, y * 2.2 + 50, s.seed + 5) - .5) - .14 * beat; o[x, y] = 'W' if v < .06 and s.c.lv > 1 else 's' if v < .36 else 'o' if v < .7 else 'r'
        sc.flat(Cell(o, True), s.x, s.y); s.c.shine.lamp(s.x, s.y, 10 * z + 2 * beat); t % 7 == s.seed % 7 and s.c.rise_('ember', s.x + random.uniform(-8, 8), s.y, 2, 1, 3, .6, 14); s.born % 9 == 0 and s.c.shine.ash(s.x, s.y, 9 * z, 3.6 * z, 0, 50)
class Circling(Hound):
    """3, held: it leaps round cx, cy, closer with every leap"""
    def __init__(s, c, cx, cy, a, R, seed, size, turn=1): super().__init__(c, cx + R * math.cos(a), cy + R * .42 * math.sin(a), seed, size, 0, None, 9999, 1); s.cx, s.cy, s.a, s.R, s.turn = cx, cy, a, R, turn; s.shrink = 0.
    def step(s, t):
        s.born += 1; s.R -= s.shrink; s.flat = max(0, s.flat - .25)
        if s.rest > 0: s.rest -= 1; return
        if s.k == 0: s.n += 1; s.a0 = s.a; s.a1 = s.a + s.turn * (.5 + .3 * noise2(s.n, 3, s.seed)); s.hop = 6
        s.k += 1; u = s.k / s.hop; s.a = lerp(s.a0, s.a1, u); x = s.x; s.x, s.y = s.cx + s.R * math.cos(s.a), s.cy + s.R * .42 * math.sin(s.a); s.h = 7 * math.sin(math.pi * u); s.way = s.way if abs(s.x - x) < .8 else 1 if s.x > x else -1
        if u >= 1: s.lands(); s.dead = None; s.rest = 1
        for f in s.c.foes:
            if f not in s.met and not f.hidden and f.lift < 9 and abs(f.y - s.y) < 8 and abs(f.x - s.x) < 11: s.met.add(f); bite(s.c, f, 1 if f.x > s.cx else -1)
def splits(q, size=.8, far=30):                         # 3: where the great one lands a small one runs off to each side of its way
    for e in (-1, 1): r = Hound(q.c, q.x + 4 * q.way, q.y + 3 * e, q.seed + 20 + e, size, 0, q.y + 19 * e, far, q.way); r.hard = True; r.met = set(q.met)
SPOTS = (-9, 0, 15, -5), (8, 1, 20, 4), (-2, 3, 8, -4), (14, -1, 11, 6), (4, 3, 12, 3)
def clasp(c, f, i, n=60):                               # a fire has climbed on a big one: it burns at its legs up to its chest, head and gun stay free. i: its place
    t0 = c.t; x, y, h, lean = SPOTS[i % 5]
    def d(sc, t):
        k = min(1, (t - t0 + 1) / 5); q = noise2(i, t // 3, 7)
        if f.hidden or t - t0 > n: return
        px = fire([((x, 0, 3.4 * k), (x - lean * .4, -.5 * h * k, 2.8 * k), (x + lean * .8, (-h - 4 * q) * k, .45), 1.4), ((x + 5, 0, 2.5 * k), (x + 7, -.3 * h * k, 2. * k), (x + 8 + 2 * q, (-.62 * h) * k, .4), 1.1), ((x - 5, 0, 2.3 * k), (x - 7, -.25 * h * k, 1.8 * k), (x - 9, (-.45 * h - 2 * q) * k, .4), 1.05)], t, i * 7, HOT[c.lv - 1], 0, 1.2, False)
        px and sc.put(Cell(px, True), f.x + ((t % 2) * 2 - 1 if f.shake else 0), f.y + y, shadow=False, z=3); c.shine.lamp(f.x + x, f.y + y, 15, f)
    c.each.append(d)
def burns_down(c, f, w=1, n=22):                        # a big one in the great fire: it is not lifted, it stands, is shaken and breaks on its own feet
    if f.hidden: return
    f.dying = True; f.way = None; f.stunned = n + 30; f.shake = True; f.tint = old.CHAR[1]; x = c.me.x + 52 * w
    for i in range(16):
        if i % 4 == 0: clasp(c, f, i // 4); f.hit(0, stun=n + 30, size=.6); f.flash = 0
        f.x = lerp(f.x, x, .2); yield
    yield from wait(n - 16); f.shake = False; f.tint = None; f.hit(.6 * w, stun=30, size=1.4); c.stop = max(c.stop, 2); c.jolt = max(c.jolt, 3); yield from wait(2); breaks_(c, f, w, 2.4, 12)
