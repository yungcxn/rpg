# dust_air.py: the red dust: flecks and torn veils, never a closed body. he, the foe and the dust are three shapes: it is umber (u, shade w), an ember in it only from level 2 on
# for every chapter, x y the ground (feet) in the view, up the height over it, lv 1 2 3, t the frame, seed any int; call them from c.each fn(sc, t):
#   hang(sc, x, y, up, r, h, thick, t, seed, lv)   a cloud r wide h high to each side. thick 1 fresh: dark, low, lies on the grass (up about h * .6) .. 0 thin: light veils, the grass shows through (up 12 to 18), with its shadow
#   heap(sc, x, y, w, t, seed, lv, h=None)          a low cone of powder, w to each side, h high (.5 w), lit from the left, grains run down its slope and off its foot; age it by w
#   trail(sc, P, t, seed, lv)                       a thin broken line of powder on the grass along the points P = [(x, y), ..]
#   dusted(foe, n)                                  a coat on a foe (a number 0 to 3, or fn(foe) -> 0 to 3): it settles on him from above, more with each, and blows off him to the lee side; once a foe, he wears it from then on
#   mass(B, t, lv, wind, tones)                     many Blobs as one picture that hangs together and burns through (class Air drives it: puff, light, bang)
import numpy as np
from scipy import ndimage
from arena import *
R = np.random.default_rng(3).random((8, 64, 64)); TONE = np.array(list('.nwubyWkn'))      # the dust is umber, what burns in it blue: RED navy, ORA blue, SAND sky
NO, RED, DARK, UMB, ORA, SAND, SNOW, INK, SOOT = range(9)
def vn(x, y, s=0):
    i, j = np.floor(x).astype(int), np.floor(y).astype(int); u, v = x - i, y - j; u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v); T = R[s % 8]; a, b, c, d = i & 63, (i + 1) & 63, j & 63, (j + 1) & 63
    return (T[c, a] * (1 - u) + T[c, b] * u) * (1 - v) + (T[d, a] * (1 - u) + T[d, b] * u) * v
def _grains(n=128, seed=5):                         # flecks of 2 and 3 px, some two rows high, each with one number: a fleck is there where the dust is denser than its number
    r = random.Random(seed); T = np.zeros((n, n)); C = np.zeros((n, n)); own = np.zeros((n, n), bool)
    for y in range(n):
        x = r.randrange(2)
        while x < n:
            w = r.choice((2, 2, 2, 3)); v, c = r.random(), r.random(); two = r.random() < .3
            for a in range(x, min(n, x + w)):
                if not own[y, a]: T[y, a], C[y, a] = v, c
                if two and a < x + 2 and y + 1 < n: T[y + 1, a], C[y + 1, a], own[y + 1, a] = v, c, True
            x += w
    return T, C
GRAIN, GTONE = _grains()
def fleck(T, X, Y): return T[np.floor(Y).astype(int) & 127, np.floor(X).astype(int) & 127]
def wisps(X, Y, t, s=0): return .62 * vn((X + .8 * Y) / 9. - t * .012, Y / 4.6 + t * .008, s) + .38 * vn((X + .8 * Y) / 4.2 - t * .02, Y / 2.6, s + 1)      # drawn out aslant: what makes veils and gaps of a round cloud
class Blob:
    """a cloud: x, y its ground, up its middle over it, r wide, h high; it swells in 10 frames, thins, sinks. T: the frame its fire starts; ex: how far the fire swells, dur: how long it stands"""
    def __init__(s, x, y, up, r, h=None, vx=0, vy=0, vup=0, life=90, k=1.0, kind='air', born=0):
        s.x, s.y, s.up, s.r, s.h0, s.vx, s.vy, s.vup, s.life, s.k, s.kind = x, y, up, r, h or r * .62, vx, vy, vup, life, k, kind; s.age = 0; s.T = None; s.ex, s.dur = 1.5, 13; s.done = False; s.rx = r * .4; s.ry = s.h0 * .5; s.full = s.k; s.pull = None; s.thick = False; s.fix = None; s.seed = random.randrange(99); s.age_ = s.seed + 100 * random.randrange(9)
    def step(s, c):
        s.age += 1; s.x += s.vx; s.y += s.vy; s.up = max(0, s.up + s.vup); s.vx *= .84; s.vy *= .84; s.vup *= .84; g = EASE['out'](min(1, s.age / 10))
        if s.kind == 'air': h = s.th; s.x += c.wind * .4; s.rx = s.r * (.45 + .55 * g + .3 * (1 - h)); s.ry = s.h0 * (.5 + .3 * g + .35 * (1 - h)); s.T is None and s.age > 5 and setattr(s, 'up', s.up + (lerp(14, s.ry * .55, h) - s.up) * .11); late = max(0, (s.age - s.life + 24) / 24); s.k = s.full * (1.05 - 1.0 * late)
        else: s.rx = s.r * (.5 + .5 * g); s.ry = s.h0 * (.4 + .6 * g); late = max(0, (s.age - s.life + 24) / 24); s.k = s.full * (1.1 - .8 * late)
    @property
    def thin(s): return s.age > 25
    @property
    def th(s): return s.fix if s.fix is not None else (.55 if s.kind != 'air' else max(0., min(1., (32 - s.age) / 15)))      # 1 thick .. 0 thin
def powder(F, X, Y, t, th, wind): return .3 + F * (.7 - .1 * th) + (wisps(X, Y, t) - .5) * (2.5 - .35 * th) - .32 * (1 - th) + .06 * th
def mass(B, t, lv, wind=.5, tones=None, glow=0.):
    """the picture of all clouds of B at frame t, in the view -> (whole, front): letters by px; front: what lies before the feet of who stands in it"""
    if not B: return {}, {}
    m = 1.0 + max([.8 if b.T is not None and t >= b.T - 1 else .25 for b in B]); x0 = max(-2, int(min(b.x - b.rx * m - 12 for b in B))); x1 = min(W + 2, int(max(b.x + b.rx * m + 12 for b in B))); y0 = max(-2, int(min(b.y - b.up - b.ry * m * 1.6 - 12 for b in B))); y1 = min(H + 2, int(max(b.y + 9 for b in B)))
    if x1 <= x0 or y1 <= y0: return {}, {}
    X, Y = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1)); X = X.astype(float); Y = Y.astype(float); S = X + wind * Y
    n = .7 * vn(S / 4.6, (Y - t * .12) / 8.5) + .3 * vn(S / 2.2, (Y - t * .2) / 4.2, 1); F = np.full(X.shape, -9.); L = F.copy(); G = F.copy(); ws = np.zeros(X.shape) + 1e-9; ts = np.zeros(X.shape); ds = np.zeros(X.shape); lz = np.zeros(X.shape); tt = np.zeros(X.shape); tw = np.zeros(X.shape) + 1e-9; my = np.zeros(X.shape); hy = np.zeros(X.shape); gy = np.zeros(X.shape); gw = np.zeros(X.shape) + 1e-9
    for b in B:
        q = ((X - b.x) / b.rx) ** 2 + ((Y - b.y + b.up) / b.ry) ** 2; cut_ = np.maximum(0, Y - b.y - .5) * .5 if b.kind != 'line' else 0; f = b.k - q - cut_; w = np.exp(-2.2 * np.minimum(q, 30)); gy += w * b.y; gw += w; tw += w; tt += w * b.th; my += w * (b.y - b.up); hy += w * b.ry
        if b.T is None or t < b.T - 3: F = np.maximum(F, f); continue
        L = np.maximum(L, f); a = max(0., t - b.T); e = 1 + (b.ex - 1) * EASE['out'](min(1, a / 5)); rise = a * .55 * min(1.4, b.ex) * (not b.thick); hh = b.ry * e * (.7 if b.thick else 1.25 if b.kind == 'air' else 1.6); q = ((X - b.x) / (b.rx * e)) ** 2 + ((Y - b.y + b.up + rise) / hh) ** 2; G = np.maximum(G, 1.3 - q - np.maximum(0, Y - b.y - 1) * .25); w = np.exp(-1.6 * np.minimum(q, 30)); ws += w; ts += w * b.T; ds += w * b.dur; lz += w * b.thick
    o = np.zeros(X.shape, int); th = tt / tw; gone = t >= ts / ws + (n - .5) * 5; D = np.maximum(powder(F, X, Y, t, th, wind), np.where(gone, -9, powder(L, X, Y, t, th, wind))); c, u = fleck(GTONE, X - t * .1, Y), fleck(GRAIN, X - t * .1, Y); solid = D > .12 + .78 * u; age = t - ts / ws + (n - .5) * 5
    base, dark, lit_ = tones or (UMB, DARK, UMB); low_ = np.clip((Y - my / tw) / np.maximum(2, hy / tw), -1, 1) * .42 + (wisps(X, Y, t) - wisps(X + 2, Y + 3, t)) * 1.5; o[solid] = base; o[solid & (c < low_ + .12 + .22 * th)] = dark; o[solid & (c > .9) & (low_ < 0)] = lit_
    if lv > 1: gl = vn(X / 3.1, Y / 2.2 + t * .05, 4) + .16 * np.sin(t * .22 + X * .3 + Y * .21); o[solid & (gl > (.93, .84)[lv - 2] - glow)] = ORA; lv == 3 and o.__setitem__(solid & (gl > .98 - glow), SAND)
    if any(b.T is not None for b in B): lz_ = lz / ws < .5; o[solid & (L > -5) & (age > -4) & (c > .45)] = ORA; o[solid & lz_ & (L > -5) & (age > -2.5) & (c > .7)] = SNOW      # the flecks glow before they go off
    dur = ds / ws; lazy = lz / ws; f3 = .65 * vn(X / 3.6 + .25 * np.sin(Y * .3 + t * .4), (Y + t * 1.7) / 9, 2) + .35 * vn(X / 1.9, (Y + t * 2.1) / 4., 3); u = age / np.maximum(dur, 1); fire = (age >= 0) & (G > -5) & (G + (f3 - .5) * 1.7 - .52 - np.clip((u - .4) * 1.75, 0, 3) > 0) & ~solid
    m = u * .95 + .5 * (1 - np.clip(G, 0, 1.3) / 1.3) + .5 * (f3 - .5) + .42 * lazy + (.2, .09, 0)[lv - 1]; hot = np.select([m < .3, m < .5, m < .73, m < .93], [SNOW, SAND, ORA, RED], DARK); o[fire] = hot[fire]; lz_ = fire & (lz / ws > .5) & (u > .12); g_ = fleck(GRAIN, X, Y); o[lz_ & (g_ < .1 + .85 * u)] = 0; o[lz_ & (o == DARK) & (c > .55)] = UMB; o[lz_ & (o == DARK) & (c < .1)] = RED
    on = o > 0; lab, k = ndimage.label(on)
    if k: size = np.bincount(lab.ravel()); small = size < 2; small[0] = False; o[small[lab]] = 0
    if fire.any():
        near_ = ndimage.binary_dilation(fire, iterations=2); lab, k = ndimage.label(o == 0); size = np.bincount(lab.ravel()); small = size < 6; small[0] = False; o[small[lab] & near_] = ORA
    on = o > 0; hotp = fire & np.isin(o, (SNOW, SAND, ORA)); edge = ndimage.binary_dilation(hotp) & ~on; low = np.zeros_like(on); low[1:] = on[:-1]; o[edge] = DARK
    g = gy / gw; ys, xs = np.nonzero(o); let = TONE[o[ys, xs]]; Yg = g[ys, xs]; whole = {(int(x) + x0, int(y) + y0): str(c) for x, y, c in zip(xs, ys, let)}; fr = Y[ys, xs] > Yg - 3.5; front = {(int(x) + x0, int(y) + y0): str(c) for x, y, c, q in zip(xs, ys, let, fr) if q}; return whole, front
def shade(sc, x, y, r, seed=0): sc.flat(Cell({(a, b): 'g' for a in range(-round(r), round(r) + 1) for b in range(-3, 4) if math.hypot(a / r, b / 3.1) < .55 + .55 * soft(a * .6, b * 1.5, seed)}), x, y)
def hang(sc, x, y, up, r, h, thick, t, seed=0, lv=1):
    B = [Blob(x + seed_(seed, i, -.62, .62) * r, y, up + seed_(seed, i + 9, -.35, .35) * h, r * seed_(seed, i + 20, .45, .7), kind='fix') for i in range(5)]
    for b in B: b.rx, b.ry, b.k, b.fix = b.r, h * .8, 1., thick
    w, _ = mass(B, t + seed * 31, lv); thick < .6 and shade(sc, x, y, r * .8, seed); sc.put(Cell(w, True), 0, y, lift=y, shadow=False)
def seed_(seed, i, a, b): return lerp(a, b, noise2(i, 7, seed))
def heap(sc, x, y, w, t, seed=0, lv=1, h=None):
    """a cone of powder: straight slopes, a flat foot, its ridge warm on the light side"""
    h = h or w * .52; px = {}; m = math.ceil(w)
    for a in range(-m - 4, m + 5):
        e = a / w; top = h * (1 - abs(e)) ** 1.06 * (1 + .1 * (noise2(a // 2, 1, seed) - .5)) if abs(e) < 1 else 0; foot = 2.6 * math.sqrt(max(0, 1 - e * e))
        for b in range(-math.ceil(h) - 1, 5):
            v = noise2(a // 2, b, seed); run = noise2((a - (1 if a > 0 else -1) * (t // 3)) // 2, b - t // 5, seed + 4)          # the grains that run down
            if -top <= b <= foot * (1 if v > .3 else .45): lit = a + b * .35 < 1.5 + (v - .5) * 5; px[a, b] = ('o' if lit and b < -top + 1.6 and a < 0 and top > 1.4 else 'w' if lit and run > .9 else 'u' if lit else 'u' if run > .84 else 'w'); lv > 1 and noise2(a // 2, b, (t // 5 + a * 3) % 7 + seed) > (.985, .95)[lv - 2] and px.__setitem__((a, b), 'o' if lv == 2 else 's')
            elif 0 <= b <= 3 and 1 <= abs(e) < 1.45 or 1 < b <= 4 and abs(e) < 1:
                if v > .5 + .6 * max(0, abs(e) - .9) + .08 * b: px[a, b] = 'u' if v < .86 else 'w'
    sc.put(Cell(px, True), x, y, shadow=False, z=-1)
def trail(sc, P, t, seed=0, lv=1):
    """powder let fall in a line: a broken core, grains beside it; a point may carry a number of its own as third, so that a line that grows does not flicker"""
    px = {}
    for i, (x, y, *q) in enumerate(P):
        i = q[0] if q else i
        if noise2(i, 3, seed) < .16: continue
        for j in range(4): a, b = math.floor(x + (noise2(i, j, seed) - .5) * 5), math.floor(y + (noise2(i, j, seed + 1) - .5) * (2.2 if j < 3 else 5)); c = 'w' if b > y else 'u'; px[a, b] = c; px[a + 1, b] = c
        if lv > 1 and noise2(i, t // 6, seed) > (.96, .9)[lv - 2]: px[math.floor(x), math.floor(y)] = px[math.floor(x) + 1, math.floor(y)] = 'o' if lv == 2 else 's'
    sc.flat(Cell(px, True), 0, 0)
SETTLED = dict(W='u', y='u', s='u', o='u', e='u', i='u', p='w', b='w', n='w', r='u', l='u', g='w')
def dusted(foe, n, lv=1):
    """from his highest px down: 1 his back, 2 half of him, 3 all of him; a rule of rows, the same for any mob"""
    old = foe.cell; count = n if callable(n) else lambda f: n
    def cell():
        c = old(); k = count(foe); foe.was_ = getattr(foe, 'was_', 0.) + (k - getattr(foe, 'was_', 0.)) * .22; q = foe.was_
        if q < .1: return c
        top = {}; [top.__setitem__(x, min(y, top.get(x, 99))) for x, y in c.px]; high = max(1, -min(top.values())); deep = {x: (0, 2.6, 6, 99)[int(q)] * (1 - q % 1) + (2.6, 6, 40, 99)[min(3, int(q))] * (q % 1) + 2.4 * noise2(x // 2, 2, 3) for x in top}
        return Cell({(x, y): SETTLED.get(v, v) if y - top[x] < deep[x] else v for (x, y), v in c.px.items()}, c.glow)
    foe.cell = cell
    def off(sc, t):
        k = count(foe)
        if foe.hidden or not k: return
        w = 1 if foe.dir == 'left' else -1; high = 16 if foe.big else 11; B = []
        for i in range(2 + 2 * k): j = i / (1 + 2 * k); b = Blob(foe.x + w * (1 + j * (7 + 5 * k)), foe.y, foe.lift + high + 1.5 + (2 + k) * math.sin(j * 2.2 + t * .07) , 0, kind='fix'); b.rx, b.ry, b.k, b.fix = 4.5 - 1.6 * j, 2.6 - .9 * j, 1 - .35 * j, .5 * (1 - j); B.append(b)
        p, _ = mass(B, t * 1.6 * 1., lv, .3); sc.put(Cell(p, True), 0, foe.y - .4, lift=foe.y - .4, shadow=False)
    foe.c.each.append(off)
class Air:
    """all dust of a stage. tick it by c.each; light() sets a fire to it: it runs through all that hang together. on(foe, blob): what a foe gets when the fire is at it"""
    def __init__(s, c, lv, on=None): s.c, s.lv, s.on = c, lv, on; s.B = []; s.lit_ = {}; s.fires = 0; s.settled = []; s.marks = True; s.flat = []; c.each.append(s.draw); s.reach = 1.; s.t = 0; s.joint = None
    def add(s, *a, **k): b = Blob(*a, **k); s.B.append(b); return b
    def puff(s, x, y, up, r, way=0, power=2., n=5, life=100, h=None):       # one spit: some clouds thrown along way, the first the biggest
        a = math.radians(way); return [s.add(x, y, up, r * random.uniform(.72, 1) * (1.12 if i == 0 else .9), h, vx=math.cos(a) * power * (.35 + i / n) + random.uniform(-.2, .2), vy=math.sin(a) * power * (.35 + i / n) + random.uniform(-.35, .35), vup=random.uniform(-.3, .5), life=life) for i in range(n)]
    def light(s, x, y, speed=5., t=None, near_=14, ex=1.7, dur=13, only=None):        # -> the clouds it takes, in their order; [] if none hangs near
        t = s.c.t if t is None else t; B = [b for b in s.B if b.T is None and (only is None or b in only)]; s.fires += 1; gap = lambda x, y, b: max(0, math.hypot(x - b.x, (y - b.y) * 1.7) - b.rx); todo = {id(b): (t + max(0, gap(x, y, b)) / speed, b) for b in B if gap(x, y, b) < near_}; done = []
        while todo:
            k = min(todo, key=lambda i: todo[i][0]); T, b = todo.pop(k); b.T = T; b.ex, b.dur, b.thick = (ex, dur, False) if b.thin or b.kind != 'air' else (1.0, 26, True); b.fire = s.fires; done.append(b)
            for o in B:
                if o.T is None and math.hypot(o.x - b.x, (o.y - b.y) * 1.7) < (o.rx + b.rx) * .95 + 3 * ('line' in (o.kind, b.kind)): q = T + math.hypot(o.x - b.x, o.y - b.y) / speed; todo[id(o)] = min(todo.get(id(o), (1e9, o)), (q, o), key=lambda v: v[0])
        return done
    def bang(s, x, y, up=8, size=1., t=None, n=6, dur=14, way=None, fire=None):       # a burst with no cloud before it: born burning
        t = s.c.t if t is None else t; s.fires += 1; out = []
        for i in range(n):
            a = i / n * math.tau + random.uniform(-.4, .4) if way is None else math.radians(way + random.uniform(-26, 26)); d = (0 if i == 0 else random.uniform(5, 9)) * size; b = s.add(x + math.cos(a) * d, y + math.sin(a) * d * .35, up + (0 if way is not None else -math.sin(a) * d * .5 + 3), 9 * size * random.uniform(.8, 1.15), vx=math.cos(a) * 1.1 * size, vy=math.sin(a) * .4); b.age = 20; b.step(s.c); b.T = t + d * .16 / size; b.ex, b.dur = 1.75, dur; b.fire = fire or s.fires; out.append(b)
        return out
    def draw(s, sc, t):
        for b in s.B:
            b.step(s.c)
            if b.T is not None and t >= b.T and not b.done: s.burst(b)
        s.B = [b for b in s.B if (t < b.T + b.dur * 1.6 if b.T is not None else b.age < b.life)]; me = s.c.me
        if s.on:
            for f in s.c.foes:
                if f.hidden: continue
                for b in s.B:
                    if b.T is not None and b.T + 1 <= t <= b.T + 6 and abs(f.x - b.x) < b.rx * b.ex * .8 + f.w * .4 and abs(f.y - b.y) < 6 + b.rx * .42 and (id(f), b.fire) not in s.lit_: s.lit_[id(f), b.fire] = t; s.on(f, b); break
        raw = lambda b: b.T is None or t < b.T; g = [b for b in s.B if b.kind == 'line' and raw(b)]; hp = [b for b in s.B if b.kind == 'heap' and raw(b)]; o = [b for b in s.B if b not in g and b not in hp]
        if g: trail(sc, [(b.x, b.y, b.age_) for b in g], t, 1, s.lv)
        for b in hp: heap(sc, b.x, b.y, b.rx * 1.35, t, b.seed, s.lv)
        for b in o: b.kind == 'air' and b.th < .5 and raw(b) and b.k > .4 and shade(sc, b.x, b.y, b.rx * .62 * min(1, 2 - 2 * b.th), b.seed)
        if o: w, fr = mass(o, t, s.lv); sc.put(Cell(w, True), 0, 0, shadow=False, z=-1); fr and sc.put(Cell(fr, True), 0, me.y - .3, lift=me.y - .3, shadow=False)
    def burst(s, b):                                # its fire is there: grass lit, soot, embers
        b.done = True; c = s.c; k = b.rx / 12
        if b.kind == 'line': c.t % 2 and c.rise_('ember', b.x, b.y, 3, 1, 2, .8, 16); s.marks and burnt(c, b.x, b.y, b.rx * 1.1, 1.8, 46); return
        c.burst('ember', b.x, b.y, b.up, round((2 if b.thick else 5) * k), 2.6 * k ** .5, lift=1.6, life=22); s.marks and burnt(c, b.x, b.y, b.rx * .9, b.rx * .36, 46)
        if not b.thick: c.lit(b.x, b.y, b.rx * 2.2); c.jolt = max(c.jolt, 2)
