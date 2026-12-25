# dust_air.py: red dust as one mass: clouds that hang together are one torn body, a fire runs through it from cloud to cloud, swells, licks and is torn off.
import numpy as np
from scipy import ndimage
from arena import *
R = np.random.default_rng(3).random((8, 64, 64)); TONE = np.array(list('.rwuosWkn'))
NO, RED, DARK, UMB, ORA, SAND, SNOW, INK, SOOT = range(9)
def vn(x, y, s=0):
    i, j = np.floor(x).astype(int), np.floor(y).astype(int); u, v = x - i, y - j; u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v); T = R[s % 8]; a, b, c, d = i & 63, (i + 1) & 63, j & 63, (j + 1) & 63
    return (T[c, a] * (1 - u) + T[c, b] * u) * (1 - v) + (T[d, a] * (1 - u) + T[d, b] * u) * v
class Blob:
    """a cloud: x, y its ground, up its middle over it, r wide, h high; it swells in 10 frames, thins, sinks. T: the frame its fire starts; ex: how far the fire swells, dur: how long it stands"""
    def __init__(s, x, y, up, r, h=None, vx=0, vy=0, vup=0, life=90, k=1.0, kind='air', born=0):
        s.x, s.y, s.up, s.r, s.h0, s.vx, s.vy, s.vup, s.life, s.k, s.kind = x, y, up, r, h or r * .62, vx, vy, vup, life, k, kind; s.age = 0; s.T = None; s.ex, s.dur = 1.5, 13; s.done = False; s.rx = r * .4; s.ry = s.h0 * .5; s.full = s.k; s.pull = None; s.thick = False
    def step(s, c):
        s.age += 1; s.x += s.vx; s.y += s.vy; s.up = max(s.ry * .7 if s.kind == 'air' else 0, s.up + s.vup); s.vx *= .84; s.vy *= .84; s.vup *= .84; g = EASE['out'](min(1, s.age / 10))
        if s.kind == 'air': s.x += c.wind * .4; s.rx = s.r * (.45 + .55 * g + .12 * min(1, s.age / 50)); s.ry = s.h0 * (.55 + .45 * g); late = max(0, (s.age - s.life + 24) / 24); s.k = s.full * (1.12 - .2 * min(1, s.age / 24) - .75 * late)
        else: s.rx = s.r * (.5 + .5 * g); s.ry = s.h0 * (.4 + .6 * g); late = max(0, (s.age - s.life + 24) / 24); s.k = s.full * (1.1 - .8 * late)
    @property
    def thin(s): return s.age > 16
def mass(B, t, lv, wind=.5, tones=None, glow=0.):
    """the picture of all clouds of B at frame t, in the view -> (whole, front): letters by px; front: what lies before the feet of who stands in it"""
    if not B: return {}, {}
    m = 1.0 + max([.8 if b.T is not None and t >= b.T - 1 else .25 for b in B]); x0 = max(-2, int(min(b.x - b.rx * m - 3 for b in B))); x1 = min(W + 2, int(max(b.x + b.rx * m + 3 for b in B))); y0 = max(-2, int(min(b.y - b.up - b.ry * m * 1.5 - 8 for b in B))); y1 = min(H + 2, int(max(b.y + 9 for b in B)))
    if x1 <= x0 or y1 <= y0: return {}, {}
    X, Y = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1)); X = X.astype(float); Y = Y.astype(float); S = X + wind * Y
    n = .7 * vn(S / 4.6, (Y - t * .12) / 8.5) + .3 * vn(S / 2.2, (Y - t * .2) / 4.2, 1); F = np.full(X.shape, -9.); L = F.copy(); G = F.copy(); ws = np.zeros(X.shape) + 1e-9; ts = np.zeros(X.shape); ds = np.zeros(X.shape); lz = np.zeros(X.shape); gy = np.zeros(X.shape); gw = np.zeros(X.shape) + 1e-9
    for b in B:
        q = ((X - b.x) / b.rx) ** 2 + ((Y - b.y + b.up) / b.ry) ** 2; cut_ = np.maximum(0, Y - b.y - .5) * .28 if b.kind != 'line' else 0; f = b.k * 1.22 - q * .85 - cut_; w = np.exp(-2.2 * np.minimum(q, 30)); gy += w * b.y; gw += w
        if b.T is None or t < b.T - 3: F = np.maximum(F, f); continue
        L = np.maximum(L, f); a = max(0., t - b.T); e = 1 + (b.ex - 1) * EASE['out'](min(1, a / 5)); rise = a * .55 * min(1.4, b.ex); hh = b.ry * e * (1.25 if b.kind == 'air' else 1.6); q = ((X - b.x) / (b.rx * e)) ** 2 + ((Y - b.y + b.up + rise) / hh) ** 2; G = np.maximum(G, 1.3 - q - np.maximum(0, Y - b.y - 1) * .25); w = np.exp(-1.6 * np.minimum(q, 30)); ws += w; ts += w * b.T; ds += w * b.dur; lz += w * b.thick
    o = np.zeros(X.shape, int); solid = (F + n > 1) | ((L + n > 1) & (t < ts / ws + (n - .5) * 5)); age = t - ts / ws + (n - .5) * 5
    n2 = .7 * vn(S / 4.6 + .43, (Y + 2 - t * .12) / 8.5) + .3 * vn(S / 2.2 + .9, (Y + 2 - t * .2) / 4.2, 1); base, dark, thin_ = tones or ((UMB, DARK, 0) if lv == 1 else (RED, DARK, UMB)); o[solid] = base; o[solid & (n - n2 > .1)] = dark; rim = solid & (np.maximum(F, L) + n < 1.2); o[rim] = thin_ or np.where(n[rim] > .62, RED, UMB)
    if lv > 1: gl = vn(X / 2.6, Y / 2.6, 4) + .25 * np.sin(t * .22 + X * .3 + Y * .21); o[solid & (gl > (1.06, .98)[lv - 2] - glow)] = ORA; lv == 3 and o.__setitem__(solid & (gl > 1.1 - glow), SAND)
    dur = ds / ws; lazy = lz / ws; f3 = .65 * vn(X / 3.6 + .25 * np.sin(Y * .3 + t * .4), (Y + t * 1.7) / 9, 2) + .35 * vn(X / 1.9, (Y + t * 2.1) / 4., 3); u = age / np.maximum(dur, 1); fire = (age >= 0) & (G > -5) & (G + (f3 - .5) * 1.7 - .52 - np.clip((u - .4) * 1.75, 0, 3) > 0) & ~solid
    m = u * .95 + .5 * (1 - np.clip(G, 0, 1.3) / 1.3) + .5 * (f3 - .5) + .22 * lazy + (.2, .09, 0)[lv - 1]; hot = np.select([m < .3, m < .5, m < .73, m < .93], [SNOW, SAND, ORA, RED], DARK); o[fire] = hot[fire]
    on = o > 0; lab, k = ndimage.label(on)
    if k: size = np.bincount(lab.ravel()); small = size < 9; small[0] = False; o[small[lab]] = 0
    on = o > 0; lab, k = ndimage.label(~on)
    if k: size = np.bincount(lab.ravel()); small = size < 6; small[0] = False; fill = small[lab]; o[fill] = np.where(n > .5, base, DARK)[fill] if not fire.any() else ORA
    on = o > 0; hotp = fire & np.isin(o, (SNOW, SAND, ORA)); edge = ndimage.binary_dilation(hotp) & ~on; low = np.zeros_like(on); low[1:] = on[:-1]; o[(low & ~on) | edge] = DARK
    g = gy / gw; ys, xs = np.nonzero(o); let = TONE[o[ys, xs]]; Yg = g[ys, xs]; whole = {(int(x) + x0, int(y) + y0): str(c) for x, y, c in zip(xs, ys, let)}; fr = Y[ys, xs] > Yg - 3.5; front = {(int(x) + x0, int(y) + y0): str(c) for x, y, c, q in zip(xs, ys, let, fr) if q}; return whole, front
class Air:
    """all dust of a stage. tick it by c.each; light() sets a fire to it: it runs through all that hang together. on(foe, blob): what a foe gets when the fire is at it"""
    def __init__(s, c, lv, on=None): s.c, s.lv, s.on = c, lv, on; s.B = []; s.lit_ = {}; s.fires = 0; s.settled = []; s.marks = True; s.flat = []; c.each.append(s.draw); s.reach = 1.; s.t = 0; s.joint = None
    def add(s, *a, **k): b = Blob(*a, **k); s.B.append(b); return b
    def puff(s, x, y, up, r, way=0, power=2., n=5, life=100, h=None):       # one spit: some clouds thrown along way, the first the biggest
        a = math.radians(way); return [s.add(x, y, up, r * random.uniform(.72, 1) * (1.12 if i == 0 else .9), h, vx=math.cos(a) * power * (.35 + i / n) + random.uniform(-.2, .2), vy=math.sin(a) * power * (.35 + i / n) + random.uniform(-.35, .35), vup=random.uniform(-.3, .5), life=life) for i in range(n)]
    def light(s, x, y, speed=5., t=None, near_=14, ex=1.7, dur=13, only=None):        # -> the clouds it takes, in their order; [] if none hangs near
        t = s.c.t if t is None else t; B = [b for b in s.B if b.T is None and (only is None or b in only)]; s.fires += 1; gap = lambda x, y, b: max(0, math.hypot(x - b.x, (y - b.y) * 1.7) - b.rx); todo = {id(b): (t + max(0, gap(x, y, b)) / speed, b) for b in B if gap(x, y, b) < near_}; done = []
        while todo:
            k = min(todo, key=lambda i: todo[i][0]); T, b = todo.pop(k); b.T = T; b.ex, b.dur, b.thick = (ex, dur, False) if b.thin or b.kind != 'air' else (1.12, 20, True); b.fire = s.fires; done.append(b)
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
        g = [b for b in s.B if b.kind == 'line' and (b.T is None or t < b.T)]; o = [b for b in s.B if b not in g]
        if g: w, _ = mass(g, t, s.lv, .2); sc.flat(Cell(w, True), 0, 0)
        if o: w, fr = mass(o, t, s.lv); sc.put(Cell(w, True), 0, 0, shadow=False, z=-1); fr and sc.put(Cell(fr, True), 0, me.y - .3, lift=me.y - .3, shadow=False)
    def burst(s, b):                                # its fire is there: grass lit, soot, embers
        b.done = True; c = s.c; k = b.rx / 12
        if b.kind == 'line': c.t % 2 and c.rise_('ember', b.x, b.y, 3, 1, 2, .8, 16); s.marks and burnt(c, b.x, b.y, b.rx * 1.1, 1.8, 60); return
        c.burst('ember', b.x, b.y, b.up, round((2 if b.thick else 5) * k), 2.6 * k ** .5, lift=1.6, life=22); s.marks and burnt(c, b.x, b.y, b.rx * .9, b.rx * .36, 66)
        if not b.thick: c.lit(b.x, b.y, b.rx * 2.2); c.jolt = max(c.jolt, 2)
