# blaze.py: the elements of the fighter's second round, drawn on the whole picture: masses of fire, ki, frost and steam that merge and tear, a
# stream, bolts, a field that goes dark round a light. Air is the stage (scene.Stage, 208 x 112), Lad the small man (small.py).
# c.back, c.front: functions(a, t) over the picture as letters' numbers (a[y, x], lit in c.lit), behind and before the figures.
# build: python3 blaze.py <chapter> [regex] [look <from:to:step or a,b,c> [cols] [x,y,w,h]]
import math, os, random, re, sys
sys.dont_write_bytecode = True; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
import scene, small, keys
small.take(scene)
from scene import *
P, Man = small.P, small.Man
W, H, GY = 208, 112, 80
LET = '.kwnrugolspbiyeW'; NUM = {c: i for i, c in enumerate(LET)}; PAL = np.array([stage.RGB[c] for c in LET], np.uint8); _k = PAL.astype(np.int64) @ [65536, 256, 1]; ORD = np.argsort(_k)
DIM = np.array([NUM[stage.NIGHT[c]] for c in LET]); BAYER = (np.array(BAY) + .5) / 16; YY, XX = np.mgrid[0:H, 0:W].astype(float)
def nums(im): v = np.asarray(im, np.int64) @ [65536, 256, 1]; return ORD[np.searchsorted(_k[ORD], v)]
def hash_(i, j, s): v = (i * 374761393 + j * 668265263 + int(s) * 1442695041) & 0xffffffff; v = ((v ^ (v >> 13)) * 1274126177) & 0xffffffff; return ((v ^ (v >> 16)) & 1023) / 1023
def noise(x, y, s=0):                                # smooth, 0 to 1, a cell a unit
    x, y = np.asarray(x, float), np.asarray(y, float); i, j = np.floor(x).astype(np.int64), np.floor(y).astype(np.int64); u, v = x - i, y - j; u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
    return (hash_(i, j, s) * (1 - u) + hash_(i + 1, j, s) * u) * (1 - v) + (hash_(i, j + 1, s) * (1 - u) + hash_(i + 1, j + 1, s) * u) * v
RAMP_ = dict(fire='wrosW', ki='pbyyW', frost='nbyWW', hot='rosWW', soul='npiyW', steam='nbyyWWW', smoke='knnbyy', bolt='bbyWW')
CUT = (.1, .26, .46, .66, .9)
def paint(a, F, ramp, lit=None, cuts=CUT):           # a field as flat steps, dark outside, white inside
    for c, k in zip(RAMP_.get(ramp, ramp), cuts): a[F > k] = NUM[c]
    if lit is not None: lit[F > cuts[0]] = True
def volume(a, F, ramp, lit=None, cut=.18, bias=0):   # a field as billows lit from the upper left, dark under
    R = RAMP_.get(ramp, ramp); B = np.minimum(F, 1.1) + .75 * noise(XX / 6.5, YY / 5.5, 12) + .3 * noise(XX / 3, YY / 3, 13); gy, gx = np.gradient(B); l = (gx * .6 + gy * 1.0) * 2.5 + .56 + bias; q = np.clip((l * len(R)).astype(int), 0, len(R) - 1); m = F > cut
    a[m] = np.array([NUM[c] for c in R])[q[m]]
    if lit is not None: lit[m] = True
class Mass:
    """many soft balls as one body: add(x, y on screen, r, vx, vy, life, r1 the last size, up: how it is lifted a frame); field() their sum, torn"""
    def __init__(s, tear=.5, grain=5, seed=1, drag=.93, least=.7): s.least = least; s.b, s.tear, s.grain, s.seed, s.drag, s.t = [], tear, grain, seed, drag, 0
    def add(s, x, y, r, vx=0, vy=0, life=18, r1=0, up=0): s.b.append([x, y, r, vx, vy, life, r1, up, 0])
    def step(s):
        s.t += 1
        for q in s.b: q[8] += 1; q[0] += q[3]; q[1] += q[4]; q[3] *= s.drag; q[4] = q[4] * s.drag - q[7]
        s.b = [q for q in s.b if q[8] < q[5]]
    def field(s, extra=()):
        F = np.zeros((H, W))
        for x, y, r, *_, life, r1, _, t in [(q[0], q[1], q[2], q[5], q[6], q[7], q[8]) for q in s.b] + [(*e, 1, e[2], 0, 0) for e in extra]:
            R = r + (r1 - r) * (t / life) ** 1.3
            if R < s.least: continue
            x0, x1, y0, y1 = max(0, int(x - R)), min(W, int(x + R) + 2), max(0, int(y - R)), min(H, int(y + R) + 2)
            if x0 < x1 and y0 < y1: d = ((XX[y0:y1, x0:x1] - x) ** 2 + (YY[y0:y1, x0:x1] - y) ** 2) / (R * R); F[y0:y1, x0:x1] += np.clip(1 - d, 0, 1) ** 1.4
        if s.tear: F = np.where(F > 0, F - s.tear * noise(XX / s.grain, (YY + s.t * 1.7) / s.grain, s.seed) * np.clip(1.5 - F, .25, 1), 0)
        return F
def orb(cx, cy, r, t, arms=2, wild=.25, spin=.5, stretch=1.0, seed=3):      # a ball that turns: arms of light wound into it, its rim never at rest
    dx, dy = (XX - cx) / stretch, YY - cy; d = np.hypot(dx, dy); th = np.arctan2(dy, dx); F = 1.12 - d / max(.5, r)
    return np.where(d < r * 1.7, F + wild * np.sin(arms * th + d * 7 / max(4, r) - t * spin) * np.clip(d / r, 0, 1) + (noise(th * 2.2 + 9, np.full_like(d, t * .35), seed) - .5) * .5 * np.clip(d / r, 0, 1.2), 0) * 1.0
def stream(x0, x1, y, w, t, f=1, bow=None, seed=2):  # out of his palms at x0 to its head at x1, w half its height; it runs, tears and swells
    u = (XX - x0) * f; L = (x1 - x0) * f; yc = y if bow is None else y + bow(np.clip(u / max(1, L), 0, 1)); k = np.clip(u / 24, 0, 1) ** .7; run = u - t * 7
    up, dn = 1 + .5 * (noise(run / 11, np.full_like(u, 1.5), seed) - .35), 1 + .5 * (noise(run / 9, np.full_like(u, 7.5), seed) - .35); h = w * (.2 + .8 * k) * np.where(YY < yc, up, dn) * (1 + .45 * np.clip(np.sin((u - t * 9) / 15), 0, 1) ** 5); v = np.abs(YY - yc) / np.maximum(h, .5)
    F = 1.15 - v + .8 * (noise(run / 12, (YY - yc) / 2.2, seed + 1) - .5); F = F - .55 * np.clip(1 - np.abs((YY - yc) / np.maximum(h, 1) - .72 * np.sin(u / 11 - t * .75)) * 4.5, 0, 1) * (v < .95); F = np.where((u >= 0) & (u <= L) & (v < 1.3), F, 0); head = 1.25 - np.hypot((u - L + w * .4) / 1.25, YY - (yc if np.isscalar(yc) else y + bow(1.0))) / (w * 1.55)
    return np.maximum(F, np.where(head > 0, head + .5 * (noise(run / 5, YY / 4, seed + 2) - .5), 0))
def jag(x0, y0, x1, y1, rough=.28, seed=None, step=5):    # the points of a bolt or a crack
    r = random.Random(seed); n = max(2, round(math.dist((x0, y0), (x1, y1)) / step)); L = math.dist((x0, y0), (x1, y1)) or 1; nx, ny = -(y1 - y0) / L, (x1 - x0) / L; o = 0; q = [(x0, y0)]
    for i in range(1, n): o = o * .5 + r.uniform(-1, 1) * rough * step * 2.2 * min(1, 3 * min(i, n - i) / n + .4); q.append((x0 + (x1 - x0) * i / n + nx * o, y0 + (y1 - y0) * i / n + ny * o))
    return q + [(x1, y1)]
def dots(q, close=False):
    for (a, b), (c, d) in zip(q, q[1:] + ([q[0]] if close else [])):
        n = max(1, round(max(abs(c - a), abs(d - b))))
        for i in range(n + 1): yield round(a + (c - a) * i / n), round(b + (d - b) * i / n)
def trace(a, q, c, w=1, lit=None):                   # a line of px through the points, w wide
    for x, y in dots(q):
        for i in range(w):
            for j in range(w):
                X, Y = x + i - w // 2, y + j - w // 2
                if 0 <= X < W and 0 <= Y < H:
                    a[Y, X] = NUM[c]
                    if lit is not None: lit[Y, X] = True
def bolt(a, lit, q, k, core='W', mid='y', rim='b', w=3):  # k 0 to 1 its age: thick and white, then a thread
    n = len(q) - 1; at = lambda i, big_: max(1, round(big_ * (1 - .75 * i / max(1, n))))      # thick where it starts, a needle where it ends
    if k < .35: [trace(a, q[i:i + 2], c_, at(i, b_), lit) for c_, b_ in ((rim, w + 2), (mid, w + .5), (core, w - 1)) for i in range(n)]
    elif k < .7: trace(a, q, mid, max(1, w - 1), lit); trace(a, q, core, 1, lit)
    else: [trace(a, q[i:i + 2], mid if i % 2 else rim, 1, lit) for i in range(0, len(q) - 1, 2)]
class Sky(stage.Scene):                              # the canvas: figures as ever, the layers round them, then the hour the element makes
    def __init__(s, *a, **k): super().__init__(*a, **k); s.c = None
    def _draw(s, p, cell, x, y, lit=False):
        super()._draw(p, cell, x, y, lit); L = s.c.lit
        for dx, dy in cell.px:
            if 0 <= x + dx < s.w and 0 <= y + dy < s.h: L[y + dy, x + dx] = cell.glow or lit
    def _close(s):
        if s.now is None: return
        c = s.c; c.lit = np.zeros((s.h, s.w), bool); im = s.ground.copy(); p = im.load(); figs = sorted(s.now['fig'], key=lambda t: t[:2])
        for q, x, y in s.now['flat']: s._draw(p, q, x, y)
        def through(im, fns):
            if not fns: return im, im.load()
            a = nums(im)
            for g in list(fns): g(a, c.t)
            im = Image.fromarray(PAL[a]); return im, im.load()
        im, p = through(im, c.back)
        for z, _, q, x, y, lift, _ in figs: s._draw(p, q, x, y - lift) if z < 1000 else None
        im, p = through(im, c.front)
        for z, _, q, x, y, lift, _ in figs: s._draw(p, q, x, y - lift) if z >= 1000 else None      # who is black in the light stands before it
        if c.dark > .02:
            d = np.full((s.h, s.w), c.dark)
            for x, y, r in c.lamps(): d = np.minimum(d, c.dark * np.clip((np.hypot(XX - x, (YY - y) * 1.25) - r * .55) / (r * .7), 0, 1))
            a = nums(im); th = np.tile(BAYER, (s.h // 4 + 1, s.w // 4 + 1))[:s.h, :s.w]
            for k in (0, 1): m = (d - k > th) & ~c.lit; a[m] = DIM[a[m]]
            im = Image.fromarray(PAL[a])
        s.frames.append(im); s.now = None
class Air(scene.Stage):
    def __init__(s, seed=5): super().__init__(W, H, seed=seed); s.sc = Sky(W, H, seed=seed); s.sc.c = s; s.back, s.front, s.dark, s.want, s.lamp, s.lit = [], [], 0, 0, {}, np.zeros((H, W), bool); s.each.append(s._hour)
    def _hour(s, sc, t): s.dark += (s.want - s.dark) * (.09 if s.want > s.dark else .16)
    def lamps(s): return [q() if callable(q) else q for q in s.lamp.values()]
    def lay(s, g, n=None, back=False, on=None):      # g(a, k) for n frames, k from 0
        L = s.back if back else s.front; t0 = s.t
        def d(a, t):
            k = t - t0
            if n is not None and k >= n: L.remove(d); return
            g(a, k)
        L.append(d); return d
    def mass(s, m, ramp, vol=False, back=False, extra=lambda: (), **k):     # a Mass that lives on the stage
        def d(a, t): m.step(); F = m.field(extra()); (volume if vol else paint)(a, F, ramp, s.lit, **k)
        (s.back if back else s.front).append(d); return m
    def white(s, n=3, stop=4): s.flash = max(s.flash, n); s.stop = max(s.stop, stop)
    def shake(s, n=6): s.jolt = max(s.jolt, n)
    def mark(s, x, y, r, tones='nwg', squash_=2.6, seed=None):       # what stays on the ground: burnt, wet, frozen
        k = random.randrange(99) if seed is None else seed; px = {}
        for a in range(-round(r) - 3, round(r) + 4):
            for b in range(-round(r / squash_) - 2, round(r / squash_) + 3):
                q = math.hypot(a, b * squash_) / r + (soft(a + k, b * 1.5, k) - .5) * .7
                if q < .95 and (q < .7 or kept(a, b, .55)): px[a, b] = tones[0] if q < .42 else tones[1] if q < .7 else tones[2]
        s.floor(Cell(px, True), x, y) if False else s.lies.append((Cell(px, True), round(x), round(y)))
    def furrow(s, x0, x1, y, w=3, seed=4, tones='wng'):              # the ground a stream or a sole ran over
        px = {(x, b): tones[0] if abs(b) < h - 1 and b <= 0 else tones[1] if abs(b) < h else tones[2] for x in range(round(min(x0, x1)), round(max(x0, x1)) + 1) for h in (w * (.45 + .8 * soft(x, 3, seed)),) for b in range(-round(h) - 1, round(h) + 2) if abs(b) < h or kept(x, b, .4)}
        s.lies.append((Cell(px, True), 0, round(y)))
    def ringout(s, x, y, r=60, n=9, tone='W'):       # the grass lies down in a ring that runs out
        def g(a, k):
            R = r * (1 - (1 - (k + 1) / n) ** 2); d = np.hypot(XX - x, (YY - y) * 2.4); m = (np.abs(d - R) < 2.6 * (1 - k / n) + .8) & (noise(np.arctan2(YY - y, XX - x) * 6, np.full_like(d, k * .4), 4) > .3 + .35 * k / n) & ((a == NUM['l']) | (a == NUM['g'])); a[m] = NUM[tone]
        s.lay(g, n, back=True)
    def turf(s, x, y, n=8, power=2.6, way=0): s.burst('stone', x, y, 2, n, power, way, 200, lift=2.8, shape='chip', rest=60, streak=0, life=60); s.burst('grass', x, y, 2, n, power, way, 220, lift=2.4, life=34) if 'grass' in RAMP else None
    def drawn_in(s, at, r=34, n=2, tone='yW', near=9):              # streaks that run into a point, bent, never closed to a ring
        for _ in range(n):
            th = random.uniform(0, math.tau); L = random.uniform(.7, 1) * r; seed = random.uniform(.5, 1.1) * random.choice((-1, 1))
            def g(a, k, th=th, L=L, seed=seed):
                x, y = at(); q = []
                for j in range(4): R = max(near, L * (1 - ((k * 1.0 + j * .55) / 9) ** 1.6) if k * 1.0 + j * .55 < 9 else near); A = th + seed * (1 - R / L); q.append((x + math.cos(A) * R, y + math.sin(A) * R * .8))
                if math.dist(q[0], q[-1]) > 1: trace(a, q, tone[0], 1, s.lit); trace(a, q[2:], tone[1], 1, s.lit)
            s.lay(g, 9)
class Lad(scene.Him):
    """the small man on it: Him with ways of his own size. hand(n), palms(): where on the screen they are"""
    WIDE = dict(n=5, f=5, N=6, F=6)
    def __init__(s, *a, **k): super().__init__(*a, **k); s.z = 1500      # he stands before his own fire: hands and face are always seen
    def scr(s, q): x, y, up = s.at(q); return x, y - up
    def hand(s, n=0): return s.scr(s.man().handat[n])
    def foot(s, n=0): return s.scr(s.man().footat[n])
    def palms(s): (a, b), (c, d) = s.hand(0), s.hand(1); return (a + c) / 2, (b + d) / 2
    def tick(s):
        super().tick()
        if s.chains and s.look > 1:                  # his tails keep to his size: steps of 3, two of them at level 3
            s.chains = [[ch[0]] + [(ch[0][0] + (x - ch[0][0]) * .78, ch[0][1] + (y - ch[0][1]) * .78) for x, y in ch[1:]] for ch in s.chains]
    def go(s, dx, speed=1.2, run=False, pose=None, turn=True):
        s.calm = False; x1 = s.x + dx; n = 0; step = 0
        if turn: s.dir = 'right' if dx > 0 else 'left'
        while abs(x1 - s.x) > speed:
            s.x += math.copysign(speed, dx); n += 1; k = n * speed / (18 if run else 12) * math.tau; way = 1 if (dx > 0) == (s.f > 0) else -1; L = 7 if run else 4
            ft = lambda a: (math.cos(a) * L * way, min(0, math.sin(a) * (5 if run else 3))); c_ = math.cos(k)
            h = pose or (Pose(sink=1, lean=.35, near=(-2 - c_ * 8, -8 + abs(c_) * 2), far=(3 + c_ * 8, -9)) if run else Pose(near=(-5 - c_ * 3, -5), far=(5 + c_ * 3, -6))); s.p = h.but(feet=(ft(k), ft(k + math.pi)), sink=h.sink - abs(math.sin(k)) * 1)
            if run and n % 7 == 0: s.c.dust(s.x - 4 * s.f, s.y, 4, s.f)
            yield
        s.x = x1; s.calm = True; s.p = s.rest
    def settle(s, n=6): yield from s.play(Key(small.Pose(near=small.REST_HAND[0], far=small.REST_HAND[1], feet=small.REST_FEET), n, how='both', lift=0)); s.p = s.rest; s.calm = True
    def slip(s, dx, n=7): s.solid = False; yield from s.play(Key(P['crouch'], 2), Key(P['dash'], n, dx * s.f), Key(P['guard'], 3)); s.solid = True
    def keep(s, n, pose=None, fn=None, tremble=0):   # holds still, fn(i) a frame
        if pose: s.p = pose
        s.calm = False; s.tremble = tremble
        for i in range(n): fn(i) if fn else None; yield
        s.tremble = 0
def crab(c, x, y, way=None, speed=.5): f = Foe(c, x, y, dir='left' if c.me and x > c.me.x else 'right'); f.way, f.speed = way, speed; return f
def big(c, x, y, way=None, speed=.35): f = Foe(c, x, y, True, dir='left' if c.me and x > c.me.x else 'right'); f.way, f.speed = way, speed; return f
def black(c, f, n=8):                                # a foe inside the light: a black shape that breaks up from the side it came
    f.tint = {q: 'k' for q in LET[1:]}; f.shake = True; f.stunned = 99; f.z = 2000; f.flash = 0
def boom(c, x, y, gy, size, ramp='ki', smoke='steam', mark='nbg', white=None, up=0):      # where a thing goes off: a torn white heart, a shell that opens and
    s_ = random.randrange(99); S = 20 * size; c.lamp[f'boom{c.t}{x}'] = lambda q=[S * 5 + 20]: (x, y, q.__setitem__(0, q[0] * .95) or q[0]); n = 15       # burns off from inside, billows behind
    def g(a, k):
        Rk = S * (1.35 - 1.0 * math.exp(-(k + .6) / 2.6)); q = max(0, (k - 3) / (n - 3)); dx, dy = XX - x, (YY - y + k * .9 * up); d = np.hypot(dx, dy * 1.12) / Rk; th = np.arctan2(dy, dx); spike = .22 * (noise(th * 3.2 + 20, np.full_like(d, k * .22), s_) - .4)
        F = 1.22 - d * (1 - .25 * q) + spike + .55 * (noise(dx / 6 + 50, dy / 6 - k * .5 + 50, s_ + 1) - .5) * min(1, k / 3) - q * (.35 + 2.1 * noise(dx / 9 + 70, dy / 9 + 70 + k * .25, s_ + 2) ** 1.4)
        paint(a, np.clip(F, 0, 2), ramp, c.lit, (.08, .2, .34, .48, .6 + k * .012))
    st = c.mass(Mass(tear=.22, grain=7, seed=s_, drag=.9, least=4.5), smoke, vol=True, back=True); m = round(7 + 9 * size)
    for i in range(m): A = i / m * math.tau + random.uniform(-.25, .25); v = random.uniform(1.6, 3.2) * size ** .6; st.add(x + math.cos(A) * S * .5, gy - 3 + math.sin(A) * S * .2, random.uniform(9, 14) * size ** .6, math.cos(A) * v, math.sin(A) * v * .25 - .3, random.randint(30, 52), 0, .012)
    for i in range(round(5 * size)): st.add(x + random.uniform(-.5, .5) * S, y - random.uniform(0, .6) * S, random.uniform(9, 13) * size ** .6, random.uniform(-.4, .4), -random.uniform(.5, 1.3), random.randint(28, 44), 0, .01)
    c.lay(g, n); c.shake(round(3 + 4 * size)); c.ringout(x, gy, S * 2.6 + 16, 10); c.turf(x, gy, round(8 * size), 3); c.mark(x, gy, S * .8 + 4, mark)
    if white if white is not None else size > 1: c.white(3, 5)
def alive(c): return [f for f in c.foes if not f.hidden]
def main(argv):
    import importlib; from concurrent.futures import ProcessPoolExecutor
    name = argv[0]; a = argv[1:]; rx = a[0] if a and a[0] != 'look' else '.'; look = a[a.index('look') + 1:] if 'look' in a else None; m = importlib.import_module(name); jobs = [(name, n) for n in m.SCENES if re.search(rx, n)]
    with ProcessPoolExecutor(6) as ex: print('\n'.join(ex.map(one, jobs)))
    if look:
        ims = []; x, y, w, h = map(int, look[2].split(',')) if len(look) > 2 else (0, 0, W, H + keys.H)
        for _, n in jobs:
            im = Image.open(f'{OUT}/{name}_{n}.png').convert('RGB'); N = im.width // W; fr = range(N)[slice(*(int(v) if v else None for v in look[0].split(':')))] if ':' in look[0] else map(int, look[0].split(',')); ims += [im.crop((f * W + x, y, f * W + x + w, y + h)) for f in fr if f < N]
        cols = int(look[1]) if len(look) > 1 else 6; k = max(1, 1560 // (cols * (w + 1))); o = Image.new('RGB', (cols * (w + 1), -(-len(ims) // cols) * (h + 1)), (255, 0, 255)); [o.paste(i, (j % cols * (w + 1), j // cols * (h + 1))) for j, i in enumerate(ims)]
        o.resize((o.width * k, o.height * k), 0).save(f'{OUT}/{name}_look.png'); print(len(ims), 'frames at', k)
OUT = f'{ROOT}/agent/scratch/fighter/round2'
def one(job):
    import importlib; name, n = job; m = importlib.import_module(name); keys.LOG.clear(); fr = keys.under(m.SCENES[n](), {c: tuple(int(v) for v in PAL[NUM[c]]) for c in 'knbsrW'}); os.makedirs(OUT, exist_ok=True); o = Image.new('RGB', (W * len(fr), fr[0].height)); [o.paste(f, (i * W, 0)) for i, f in enumerate(fr)]
    o.quantize(colors=32, dither=0).save(f'{OUT}/{name}_{n}.png'); return f'{name}_{n} {len(fr)}{scene.facts()}'
if __name__ == '__main__': import blaze; blaze.main(sys.argv[1:])
