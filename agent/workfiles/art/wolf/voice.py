# voice.py: the Howl. a A Full Chest, b The Hills Answer, c Hush (scratch/wolf/brief.txt). the collar they choked him with, the frost in it, the ribs that broke through
from scene import *
TONE = {1: 'Wsuw', 2: 'Wybn', 3: 'eipn'}            # light to dark: dust, frost, dusk
GREY = {'o': 'n', 's': 'b', 'r': 'n', 'u': 'k', 'i': 'n', 'e': 'b', 'p': 'n', 'w': 'k', 'y': 'b', 'W': 'y', 'b': 'n'}
mat('iron', 'knnW', .3, .62, .84); mat('cold', 'bbyW', .1, .4, .75); mat('ice', 'byWW', .14, .45, .8); mat('ribs', 'pbyW', .1, .3, .66); mat('hollow', 'pie', .3, .6)
SQ = .5                                              # a circle on the grass, seen from the camera
# ---- the howl: the land itself is torn. a lane from his feet on, wider with every step: grass pressed flat, sods that rip up as it comes by, fold over and drop
import numpy as np
SOD = {1: ('s', 'u', 'w', 'g', 'w'), 2: ('W', 'y', 'b', 'b', 'n'), 3: ('i', 'p', 'n', 'p', 'k')}     # tip, earth lit, earth dark, its grass, edge
LIFE = {1: 34, 2: 34, 3: 33}
GX, GY = np.meshgrid(np.arange(176), np.arange(100))
def dice(i, j, sd=0):                                # noise2 for a whole field
    v = (np.asarray(np.floor(i), np.int64) * 374761393 + np.asarray(np.floor(j), np.int64) * 668265263 + sd * 1442695041) & 0xffffffff; v = (v ^ (v >> 13)) * 1274126177 & 0xffffffff; return ((v ^ (v >> 16)) & 1023) / 1023
def cloud(x, y, sd=0):
    i, j = np.floor(x), np.floor(y); u, v = x - i, y - j; u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v); a = dice(i, j, sd) * (1 - u) + dice(i + 1, j, sd) * u; b = dice(i, j + 1, sd) * (1 - u) + dice(i + 1, j + 1, sd) * u; return a * (1 - v) + b * v
@functools.lru_cache(maxsize=None)
def sod(lv, size, ang, p, seed):
    """what stands up at the edge in its p-th frame, px round its root. 1 a sod: torn up on his side, it curls over and drops. 2 it freezes as it stands: splinters. 3 hooks on the far lip of a gap"""
    a = math.radians(ang + (seed * 37 % 50 - 25)); A, B = math.cos(a), math.sin(a); out_ = {}; tip, lit, dark, green, edge = SOD[lv]
    def at(al, up, v): return round(al * A - v * B), round((al * B + v * A) * SQ - up)
    def lay(q, d, c):
        if q not in out_ or out_[q][0] < d: out_[q] = (d, c)
    if lv == 1:
        phi = (30, 75, 108, 134, 156, 172, 185, 190, 190, 190)[p]; L = size * 1.35 * (.7, 1, 1, 1, 1, .95, .85, .7, .5, .3)[p]; al = up = 0.; N = max(3, round(L * 2.2)); wide = 2.2 + .2 * size
        for i in range(N + 1):
            q = i / N; th = math.radians(phi * (.3 + .9 * q))
            for j in range(-round(wide * 1.5), round(wide * 1.5) + 1):
                v = j / 1.5; e = abs(v) / wide
                if e > 1.15 - .75 * noise2(j // 2, seed, 3) * (.3 + q) - .1 * q: continue
                for n in (0, 1, 1.6):
                    X, Z = al - math.sin(th) * n * .8, up - math.cos(th) * n * .8
                    if Z > -.6: lay(at(X, Z, v), (X * B + v * A) + Z * .6 - n * .01, 's' if n == 0 and q > .8 else green if n == 0 else dark if noise2(i // 2 + seed * 9, j // 2, 7) > .66 else lit)
            al -= math.cos(th) * L / N; up += math.sin(th) * L / N
        if p < 7:
            for j in (-1.5, 0, 1.5):                 # blades on its torn end
                for i in range(1, 4): out_.setdefault(at(al - math.cos(th) * i, up + math.sin(th) * i - i * i * .1, j), (0, 'g'))
    else:
        grow = (.5, 1, 1.08, 1, 1, .95, .85, .6, .4, .25)[p]; K = ((-2.6, 62, .7), (.4, 40, 1.), (3., 74, .62)) if lv == 2 else ((-1.6, 0, 1.), (2.8, 0, .55))
        for v0, lean, k in K[:2 if lv == 2 and seed % 2 else 1 if lv == 3 and seed % 5 < 2 else 3]:
            L = size * (1.5 if lv == 2 else 1.45) * k * grow * (.8 + .4 * noise2(seed, int(v0 * 5), 3)); al = up = 0.; N = max(4, round(L * 1.6))
            for i in range(N + 1):
                q = i / N; th = math.radians(lean + noise2(seed, int(v0 * 5), 9) * 14 if lv == 2 else 112 - 118 * q ** 1.15); w = (1.7 if lv == 2 else 1.9) * k ** .5 * (1 - q) ** .7
                for j in range(-round(w * 2), round(w * 2) + 1):
                    o = j / 2; x, y = at(al, up, v0); g = (math.cos(th) * (abs(A) + .01) + .001, 0); nx, ny = math.sin(th) * (1 if A >= 0 else -1), math.cos(th)
                    if abs(A) < .5: nx, ny = 1, 0
                    c = tip if q > (.45 if lv == 2 else .66) and o <= .3 else lit if o < .1 else dark
                    lay((round(al * A - v0 * B + nx * o), round((al * B + v0 * A) * SQ - up + ny * o)), v0 * A * SQ + q, c)
                al += math.cos(th) * L / N; up += math.sin(th) * L / N
    px = {q: c for q, (_, c) in out_.items() if q[1] <= 5}
    return {**{(x + g, y + h): edge for x, y in px for g, h in ((0, 1), (-1, 0), (1, 0)) if p < 8}, **px}
class Land:
    """what the voice did to the grass, one field for all: when it was pressed, along which way, how deep it is torn. sods stand on it"""
    hidden = False
    def __init__(s, c): s.c = c; Z = lambda v: np.full((100, 176), v, float); s.t, s.u, s.v, s.deep, s.lv = Z(-999), Z(0), Z(0), Z(0), 1; s.sods = []; s.n = 0; c.acts.insert(0, s)
    def tick(s): pass
    def press(s, m, u, v, deep, lv):
        s.t[m] = s.c.t; s.u[m] = u[m]; s.v[m] = v[m]; s.deep[m] = np.maximum(np.where(s.c.t - s.t < 20, s.deep * 0, 0), deep)[m]; s.lv = lv
    def tear(s, x, y, ang, lv, size, wait_=0): s.n += 1; s.sods.append((x, y, round(ang / 15) * 15, lv, round(size * 2) / 2, s.c.t + wait_, s.n % 5))
    def draw(s, sc):
        t = s.c.t; age = t - s.t; on = (age >= 0) & (age < LIFE[s.lv]); l = s.lv; s.sods = [q for q in s.sods if t - q[5] < 20]
        if on.any():
            row = np.round(s.v); seg = np.floor(s.u / 7 + dice(row, 1) * 7); fr = (s.u / 7 + dice(row, 1) * 7) % 1; h = dice(seg, row, 5); live = dice(seg, row, 8) * .55 + .45 > age / LIFE[l]; st = (fr < .82) & live
            hole = on & (s.deep > np.maximum(.0, age / LIFE[l] * 1.1)); C = np.full(age.shape, '.', 'U1'); C[on & live] = 'l' if l < 3 else 'g'
            bands = {1: ((.5, 'g'), (.6, 's' )), 2: ((.24, 'g'), (.42, 'y'), (.5, 'W'), (.62, 'b')), 3: ((.3, 'n'), (.44, 'p'), (.52, 'l'))}[l]; lo = 0
            for hi, c in bands: C[on & st & (h >= lo) & (h < hi) & ((age < LIFE[l] * .55) | (c == 'g'))] = c; lo = hi
            up = np.zeros_like(hole); up[1:] = hole[:-1]; dn = np.zeros_like(hole); dn[:-1] = hole[1:]; a, b, d = {1: ('w', 'u', 'u'), 2: ('n', 'n', 'y'), 3: ('k', 'k', 'p')}[l]
            C[hole] = b; C[hole & ~up] = a; C[~hole & up & on] = d if l > 1 else 'g'; C[~hole & up & on & (dice(s.u / 3, row, 2) > .45)] = 'i' if l == 3 else d if l > 1 else 'g'
            ys, xs = np.nonzero(C != '.'); sc.flat(Cell({(int(x), int(y)): str(C[y, x]) for x, y in zip(xs, ys)}, True), 0, 0)
        for x, y, a, lv, z, t0, sd in s.sods:
            k = t - t0
            if 0 <= k < (11, 11, 8)[lv - 1]: sc.put(Cell(sod(lv, z, a, ((0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 9) if lv < 3 else (0, 1, 2, 3, 5, 6, 8, 9))[k], sd), True), x, y, shadow=False, z=-1)
def wave(c, x, y, ang, spread, lv, far, power=2, speed=7, on=None, w0=5, deep=1., grass=True, bow=0):
    """the howl runs over the land from x, y on; on(foe, ang) once a foe as it comes by. power 1..3: how high and how many sods"""
    t0 = c.t; sd = random.randrange(90); met = []; A, B = math.cos(math.radians(ang)), math.sin(math.radians(ang)); L = c.land; dx, dy = GX - x, (GY - y) / SQ; U = dx * A + dy * B; V_ = dy * A - dx * B; V_ = V_ + bow * np.sin(U / far * 4.2) + (bow != 0) * (cloud(U / 8, U * 0 + 2, sd) - .5) * 9; g = math.hypot(A, B * SQ); a_, b_ = A / g, B * SQ / g
    u_, v_ = dx * a_ + (GY - y) * b_, (GY - y) * a_ - dx * b_; half = lambda u: w0 + np.maximum(0, u) * math.tan(math.radians(spread / 2)); W_ = half(U) * (.72 + .5 * cloud(U / 9, np.sign(V_) * 3 + 50, sd)); rag = cloud(V_ / 5, V_ * 0 + 3, sd) * 9 + (V_ / np.maximum(W_, 1)) ** 2 * (5 + W_ * .3); body = (np.abs(V_) < W_ * np.clip((U + 5) / 16, .25, 1)) & (U > cloud(V_ / 3, V_ * 0 + 9, sd) * 12 - 3) & (U < far * (.86 + .3 * cloud(V_ / 6, V_ * 0, sd + 3)))
    rip = cloud(U / 9, V_ / 4.5, sd + 1) + .22 * (1 - np.abs(V_) / np.maximum(W_, 1)) - .86 + .07 * power + .3 * (np.abs(V_) > W_ * .82) * (dice(U / 6, np.sign(V_), sd) > .5); was = [-1., -9.]
    def reach(k): return far * 1.12 * (1 - (1 - min(1, k * speed / far / 1.5)) ** 1.5) + 8
    def d(sc, t):
        k = t - t0; r = reach(k); r0 = was[0]
        if k * speed / far < 1.6:
            F_ = U + rag; m = body & (F_ <= r) & (F_ > r0); L.press(m, u_, v_, rip * 2.2 * deep + (lv == 3) * .24 * (cloud(U / 5, V_ / 4, sd + 9) > .3), lv); was[0] = r; mid = (r + r0) / 2 - 6; w = w0 + max(0, mid) * math.tan(math.radians(spread / 2))
            if 0 < mid < far and r - was[1] > (9, 9, 12)[lv - 1]:
                was[1] = r
                n = max(2, round(w * 2 / 12))
                for i in range(n):
                    v = (-1 + 2 * (i + random.uniform(.15, .85)) / n) * w; u = mid + random.uniform(-3, 3) - (v / w) ** 2 * (4 + w * .25); v -= bow * math.sin(u / far * 4.2)
                    if u > 0 and random.random() < .74: L.tear(x + u * A - v * B, y + (u * B + v * A) * SQ, ang, lv, (3.4 + power * .9 + .4 * lv) * random.uniform(.7, 1.15) * (1 - .3 * abs(v / w)))
                for i in range(1 + int(power // 2)): v = random.uniform(-1, 1) * w; loose(c, lv, x + mid * A - v * B, y + (mid * B + v * A) * SQ, A, B, power)
            if lv == 3 and power > 2 and r > far * .93 and was[1] < 999:         # at 3 the lane ends in a row of tall hooks
                was[1] = 999
                for i in range(5): v = (i - 2 + random.uniform(-.3, .3)) / 2.4 * w0 + (i - 2) / 2.4 * far * math.tan(math.radians(spread / 2)); u = far * (.95 - .05 * (i - 2) ** 2 * .5); L.tear(x + u * A - v * B, y + (u * B + v * A) * SQ, ang, 3, 11.5 - 1.6 * abs(i - 2), abs(i - 2) * 2)
        if on and k * speed < far * 1.6:
            for f in c.foes:
                if f.hidden or id(f) in met: continue
                X, Y = f.x - x, (f.y - y) / SQ; p, q = X * A + Y * B, Y * A - X * B
                if -4 < p <= min(r, far) + 3 and abs(q) < w0 + p * math.tan(math.radians(spread / 2)) + 9: met.append(id(f)); on(f, ang)
    c.each.append(d); return met
def loose(c, lv, x, y, A, B, power):                 # what flies off its edge: clods and leaves; splinters; quills of dusk
    s = random.uniform(1.2, 2.4) * (.7 + .2 * power); vx, vy = A * s, B * s * .5 + random.uniform(-.2, .2)
    if lv == 1: c.bit(x, y, 3, vx, vy, random.uniform(.8, 1.7), .16, 20, ('lggg', 'uuww', 'sssu')[random.randrange(3)], shape=('leaf', 'chip')[random.randrange(2)], rest=10, glow=False, bounce=0)
    elif lv == 2: c.bit(x, y, 3, vx, vy, random.uniform(.7, 1.6), .15, 20, 'WWyb', shape='shard', rest=10, bounce=0)
    else: c.bit(x, y, 3, vx * 1.2, vy, random.uniform(.5, 1.3), .05, 16, 'iippn', shape='quill', streak=6)
# ---- him
def props(B, F, me):
    l, f = me.level, me.full; T, D = F.T, F.D; out = me.out(F) if hasattr(me, 'out') else lambda p, up, *k: 0      # out: howl_moves.py, over a bigger back
    if f > .1: B.ell(T((0, 3.4 + f * .5, 15.6 - f * .9)), (F.w * .86 + f * 1.2, 4.8 + f * 1.25, 4.8 + f * 1.1), 'body', k=2.5)
    m = 'iron' if l != 2 else 'cold'; gap = {1: 0, 2: 1, 3: 4}[l]; P_ = []; r = F.w + 2.0 + f * .9
    for i in range(15): a = i / 14 * math.tau + math.pi / 2; up = math.sin(a); q = T((math.cos(a) * r, 5.0 - up * 4.2 + f * .3, 18.4 + up * (6.2 + f * .5))); P_.append(q + out(q, up) if gap <= i < 15 - gap else None)      # the choke collar lies aslant from nape to chest
    for a, b in zip(P_, P_[1:]):
        if a is not None and b is not None: B.cap(a, b, 1.25, 1.25, m, 'collar')
    if l == 1:                                       # the end of its chain
        q = T((0, 9.6, 11.8))
        for i in range(3): e = q + V((-1) ** i * .5, .2, -2.3); B.cap(q, e, .95, .8, 'iron', f'link{i}', .3); q = e + V(0, 0, -.5)
    if l == 2:
        for i, (x, y, n) in enumerate(((-6.4, 7.0, 4.4), (-3.4, 9, 6.6), (0, 9.8, 5), (3.4, 9, 7), (6.4, 7, 4.6))): B.tuft(T((x, y, 13.6 + abs(x) * .35)), (x * .04, .1, -1), n + f, 1.5, 'ice', f'i{i}')
        for i, q in enumerate(F.back):
            for s in (-1, 1): a = q + V(s * 2.4, -.5, -.6); B.tuft(a + out(a, 1, .4), D((s * .55, (.1, -.45, -.95)[i], 1)), (11.5, 13.5, 10.5)[i] + f * 3, 2.3 + f * .2, 'ice', f'r{i}{s}')
    if l == 3:                                       # three pair of ribs stand out of his back, hollow; they spread as he fills
        for i, (y, z, d1, d2) in enumerate(((2.6, 21.4, 1.6, -.4), (-1.6, 20.2, -1.4, -2.6), (-5.6, 16.8, -3.6, -3.4))):
            for s in (-1, 1):
                o = .3 + f * .42; q = T((s * 3.4, y, z)); a = q + D((s * (2.2 + 2.4 * o), d1, 5.0 + f - i * .6)); b = a + D((s * (.4 + 2 * o), d2, 4.8 + f - i)); e = b + D((-s * (1.6 - o), d2 * .9 - 1.6, 1.8 - i * .5)); g = f'rib{i}{s}'
                B.cap(q, a, 1.35, 1.2, 'ribs', g).cap(a, b, 1.2, .95, 'ribs', g).cap(b, e, .95, .45, 'ribs', g); F.__dict__.setdefault('tips', []).append(e)
def paint(px, F, S, dep, me):                        # what glows through the fur: the throat, at 3 the cage of his chest
    l, g = me.level, me.glow; t = TONE[l]
    def spot(p, c, near=2.4):
        x, y, v = S(p); q = (math.floor(x + .5), math.floor(y))
        if q in px and px[q] not in 'k' and v > dep.get(q, -99) - near: px[q] = c
    if l > 1 or g > .4:
        for s in (-1, 1):
            for i in range(-1, 4 + round(g)):
                p = F.T((s * 2.6, 8.0 - i * .8, 17.4 - i * 1.5)); spot(p, t[0 if g > 1.4 and i < 2 else 1] if i < 1 + g else t[2])
    if l == 3:
        for s in (-1, 1):
            for i, y in enumerate((5.6, 2.8, 0, -2.6)):
                for j in range(9):
                    a = .75 + j * .2; r = F.w + .4 + me.full * .8; spot(F.T((s * r * math.sin(a), y - j * .22, 17.2 + 5 * math.cos(a) + me.full * .2)), (t[0] if g > 1.6 else t[1] if g > .5 or j in (2, 3, 4) else t[2]), 3.2)
class Beast(Wolf):
    """want 0..3 breath in his chest; glow follows; exhale: calm breath in the air"""
    def __init__(s, c, x, y, level, **k):
        c.land = getattr(c, 'land', None) or Land(c); super().__init__(c, x, y, level, **k); s.full = s.want = 0; s.glow = s.lit_ = 0; s.props, s.paint = props, paint; s.key = lambda me: ('v', round(me.full * 3), round(me.glow * 2)); s.tone = {1: 'Wsu', 2: 'Wyb', 3: 'ipn'}[level]; s.long = 3 + level; s.thick = (1.05, .85, .72)[level - 1]; s.breathe_ = True; s.cl = ((2.6, 'yW', 3), (2.6, 'yW', 3)) if level == 9 else None
    def live(s):                                     # each breath lifts him a step: chest out, back up, mane on end
        q, f = super().live(), s.full
        if f > .05: q = Pose(q); q.tilt -= 4 * f; q.chest = (q.chest[0], q.chest[1] + .5 * f, q.chest[2] + .9 * f); q.mane += .35 * f; q.head = (q.head[0], q.head[1] + .7 * f, q.head[2] + .5 * f)
        return q
    def tick(s):
        s.full += (s.want - s.full) * .28; s.full = s.want if abs(s.full - s.want) < .04 else s.full; w = max(s.lit_, s.want * .8, .5 + .5 * math.sin(s.c.t * math.tau / 48) if s.calm else 0); s.glow += (w - s.glow) * .4; super().tick()
        if s.breathe_ and not s.hidden: s.rest_breath()
    def ribbons(s, h, n=3, claws=3):                 # only before him: no claw's way over his face or back
        q = super().ribbons(h, n, claws); return {p: v for p, v in q.items() if p[0] * s.f > 9} if s.dir in ('left', 'right') else q
    def rest_breath(s):                              # steam, frost, dusk: out for a third of each breath; more the fuller he is
        c, l, t = s.c, s.level, s.c.t % 48; x, y, u = s.world('mouth'); f = s.f if s.dir in ('left', 'right') else 0; v = {'down': .5, 'up': -.5}.get(s.dir, 0); out_ = 4 < t < 20 or s.vx or s.want >= 1
        if out_ and s.dir != 'up' and c.t % (8 if not s.want else max(3, 7 - round(s.want))) == 0: breath(c, x + f * 3, y + v * 5 + 1, u - 2 - (f == 0) * 2, f, l, 1 + .28 * s.want + .3 * (l == 1), 13 + 2 * l, s.vx * .35)
        if l == 2 and c.t % 9 == 0: c.bit(s.x + random.uniform(-9, 9), s.y + 1, random.uniform(12, 26), -.1, 0, -.1, .03, 26, 'Wyyb', shape='shard', sway=.25, rest=10, bounce=0)
        if l == 2 and c.t % 13 == 0: laid(c, s.x + s.f * random.uniform(-4, 14), s.y + random.uniform(-3, 5), 0, 360, 9, 2, near_=0)
        if l == 3:
            tips = getattr(s.F, 'tips', None)
            if tips and c.t % 3 == 0 and hasattr(s.F, 'S'):
                a, b = s.F.S(tips[c.t // 3 % len(tips)])[:2]; wisp(c, s.x + a, s.y, s.lift - b + 1, -s.vx * .2 - f * .15, 15 + 3 * s.want)
            if s.calm and t in (6, 11, 16) and f: laid(c, s.x + f * 12, s.y, 0 if f > 0 else 180, 34, 24 + t, l)
            if s.calm and c.t % 10 == 0: c.bit(s.x + random.uniform(-15, 15), s.y + random.uniform(-2, 4), 0, 0, 0, .35, -.004, 26, 'pnn', shape='chip', drag=1)
def breath(c, x, y, up, f, lv, size, life, vx=0):    # what comes between his teeth: a torn tongue of steam, thin at his mouth, curling at its end
    t0 = c.t; sd = random.randrange(90); T = {1: 'WWy', 2: 'Wyb', 3: 'eip'}[lv]
    def d(sc, t):
        k = t - t0; q = k / life
        if q >= 1: return
        L = (5 + lv * 1.5) * size * min(1, .35 + q * 2); px = {}
        for i in range(round(L) + 1):
            m = i / L; w = (1.2 + lv * .1) * size ** .7 * math.sin(min(1, .2 + m * .85) * math.pi * .8) * (1 - q * .4); o = math.sin(m * 3 + k * .25 + sd) * m * 1.8 - m * q * (2 if lv != 2 else -2)
            for j in range(-4, 5):
                if abs(j) <= w and soft(i + sd, j * 2 - k * .4, sd) > q * 1.2 - .1 + (1 - m) * q * .5: px[(round(i) if f >= 0 else -round(i)) if f else round(o), round(o + j) if f else round(i * .7 + j * .3)] = T[0] if j < 0 and q < .6 else T[1] if q < .75 else T[2]
        sc.put(Cell(px, True), x + (f * (.55 + .1 * lv) + vx) * k, y, lift=up, shadow=False, z=4)
    c.each.append(d)
def wisp(c, x, y, up, vx, life):                     # a lick of dusk off a hollow rib: a bent tapering tongue that lets go
    t0 = c.t; s = random.random() * 6
    def d(sc, t):
        k = t - t0; q = k / life
        if q >= 1: return
        n = round(9 * math.sin(min(1, .25 + q) * math.pi)) + 1; px = {}
        for i in range(n):
            o = math.sin(k * .35 + s - i * .5) * i * .22; w = 1 if i < n * .45 and q < .7 else 0
            for j in range(w + 1): px[round(o) + j, -i] = ('e' if q < .3 else 'i') if i < n * .35 else 'i' if i < n * .6 and q < .6 else 'p'
        sc.put(Cell({**{(a + 1, b): 'n' for a, b in px}, **px} if q < .8 else px, True), x + vx * k, y, lift=up + k * .55, shadow=False, z=-1)
    c.each.append(d)
def laid(c, x, y, ang, spread, far, lv, deep=-.3, near_=3):     # one breath on the grass: a patch of it lies flat, torn at its rim
    a = math.radians(ang); A, B = math.cos(a), math.sin(a) * SQ; g = math.hypot(A, B); A, B = A / g, B / g; dx, dy = GX - x, GY - y; r = np.hypot(dx, dy / SQ); w = np.degrees(np.arctan2(dy / SQ, dx)) - ang; w = np.abs((w + 180) % 360 - 180); sd = random.randrange(90); n = cloud(dx / 5, dy / 2, sd)
    c.land.press((r > near_) & (r < far * (.5 + .7 * n)) & (w < spread / 2 * (.6 + .6 * n) + .1), dx * A + dy * B, dy * A - dx * B, cloud(dx / 5, dy / 2, sd + 1) * 1.6 - 1 + deep, lv)
def shed(c, lv, x, y, up, vx, vy, n=2):
    for i in range(n):
        k = dict(vx=vx * random.uniform(.5, 1.2), vy=vy + random.uniform(-.3, .3))
        if lv == 1: c.bit(x, y, up, k['vx'], k['vy'], random.uniform(.8, 1.8), .16, 20, 'lggg' if i % 2 else 'suuw', shape='leaf', rest=14, glow=False)
        elif lv == 2: c.bit(x, y, up, k['vx'], k['vy'], random.uniform(.6, 1.7), .15, 22, 'WWyyb', shape='shard', rest=16)
        else: c.bit(x, y, up, k['vx'] * 1.2, k['vy'], random.uniform(.6, 1.4), .03, 18, 'eiippn', shape='quill', streak=6)
def jaws(c, me, size=1., n=3, wait_=0):             # the snap goes on past his own teeth: two rows of fangs of breath, hinged at his mouth, shut on what stands there
    t0 = c.t + wait_; lv = me.level; T = {1: 'WWy', 2: 'WWy', 3: 'eip'}[lv]; W_ = (12, 15, 19)[lv - 1] * size; N = 2 + lv
    def d(sc, t):
        k = t - t0
        if not 0 <= k < n: return
        X, Y, U = me.world('mouth'); op = (44, 26, 9)[k]; px = {}
        if k == 2: shed(c, lv, X + me.f * W_ * .8, Y, U, me.f * 1.3, 0, 2 + lv)
        for s in (-1, 1):
            a = math.radians(s * op); A, B = math.cos(a), math.sin(a)
            for i in range(N):
                r = W_ * (.42 + .62 * i / (N - 1)) - (s > 0) * W_ * .1; L = (3.4 + lv * 1.3) * (1 if i % 2 == N % 2 else .65) * size * (.8 if k == 2 else 1); w = 1.1 + .25 * lv
                for j in range(round(L * 2)):
                    q = j / L / 2; h = w * (1 - q)
                    for g in range(-round(h * 2), round(h * 2) + 1): u, v = r + g / 2 - q * 1.5, -s * j / 2; px[round(A * u - B * v), round(B * u + A * v)] = T[0] if g <= 0 else T[1]
        e = {(p, q): 'k' for a, b in px for p, q in ((a + 1, b), (a - 1, b), (a, b + 1), (a, b - 1))}; sc.put(Cell({((a + 3) * me.f, b): v for (a, b), v in {**e, **px}.items()}, True), X, Y + 3, lift=U, shadow=False, z=5)
    c.each.append(d)
def drink(c, me, x, y, up, lv, life=9):               # breath drawn in: torn rags let go of the foe and are sucked between his teeth, thick in front
    t0 = c.t; far = min(1, abs(x - me.x) / 40); Q = [(x + random.uniform(-5, 5), y, max(2, up + random.uniform(-4, 6)), (i - 1.5) * 6 * far, i * 2) for i in range(2 + lv)]; T = TONE[lv]
    def d(sc, t):
        k = t - t0
        if k > life + 12: return
        X, Y, U = me.world('mouth'); px = {}; X += me.f * 3
        for a, b, u, be, w in Q:
            for i in range(7 + lv):
                q = (k - w - i * .1) / life
                if not 0 < q < 1: continue
                e = q ** 1.7; z = 1 if i < 5 else 0; x_, y_ = lerp(a, X, e), lerp(b - u, Y - U, e) + math.sin(q * math.pi) * be
                for j in range(z + 1): px.setdefault((round(x_ - me.x), round(y_ - me.y) + j), T[0] if j == 0 and i < 4 else T[1] if i < 7 else T[2])
        sc.put(Cell(px, True), me.x, me.y, shadow=False, z=6)
    c.each.append(d)
# ---- foes with some weight, 17 px of their own each
class Mob(Foe):
    lv = 0; hush = 0; still_ = None; inside = False
    def hit(s, vx=1.5, *a, **k):
        super().hit(vx, *a, **k); s.flash = 1
        if s.big: s.vx = vx * .5; s.lv += max(-.14, min(.14, vx * .05)); s.sq = .9
        elif not s.vu: s.lv += max(-.2, min(.2, vx * .07))
    def tick(s):
        if s.hush > 0:
            s.hush -= 1; s.flash -= 1; s.tint = GREY
            if s.hush == 0: s.tint = None; s.held_ = False; s.still_ = None
            return
        super().tick(); s.lean += s.lv; s.turn = s.turn if s.lift > 0 or s.spin else 0; s.dir = ('left' if s.eye.x < s.x else 'right') if s.eye and s.stunned <= 0 and not s.held_ else s.dir; s.lv = (s.lv - s.lean * .22) * .74; s.sq += (1 - s.sq) * .3; s.inside = s.inside or 12 < s.x < 164; out_ = s.way and not callable(s.way) and not 9 <= s.way[0] <= 167; s.x = s.x if out_ or not s.inside else max(9, min(167, s.x)); s.y = max(44, min(92, s.y))
        if s.lift <= 0 and not s.hidden and not s.grip:
            for o in s.c.foes:
                if o is s or o.hidden or o.lift >= 6: continue
                d, e = s.x - o.x, s.y - o.y; m = s.room + 1 + 5 * (s.big or o.big); g = math.hypot(d, e)
                if g < m: k = min(1.3, (m - g) * .3) * (.3 if s.big else 1); w = 1 if d > 0 or (d == 0 and s.c.foes.index(s) > s.c.foes.index(o)) else -1; s.x += w * k * max(.45, abs(d) / max(1, g)); s.y += e / max(1, g) * k * .5
    room = 17
    def cell(s):
        if s.hush > 0 and s.still_: return s.still_
        k = s.lean; s.lean = k if abs(k) > .02 else 0; q = super().cell(); s.lean = k; return q
    def quiet(s, n=60): s.stunned = 0; s.flash = 0; s.lift = 0; s.still_ = s.cell(); s.hush = max(s.hush, n); s.held_ = True
    def nears(s, me, gap=31, speed=.45, dy=0): s.way = lambda: (me.x + (gap if s.x > me.x else -gap), me.y + dy); s.speed = speed; s.eye = me; return s
    eye = None
    def wreck(s, power=1.6, n=8, way=0):
        if s.hidden: return
        s.hush = 0; s.tint = None; s.stunned = 0; s.sq = 1; s.lean = 0; shatter(s.c, s, n, power, None, 1.7, 15, 3, way); s.c.burst('ember', s.x, s.y, s.high, 8, 2.4, lift=1.5, life=16); s.c.puff(s.x, s.y, s.high, 5, 'Wyyb', 13, vu=.5)
# ---- his poses
SNAP_W = P(tilt=-6, squat=3, chest=(0, -4, -2), head=(0, -2, 1), pitch=-8, jaw=.5, rh=(7, 5, 2), lh=(7, 7, 2), rf=(5, -9, 0), lf=(5, -5, 0), mane=1.4)
SNAP = P(tilt=8, chest=(0, 6, -2), head=(0, 4, 0), jaw=1, rh=(8, 3, 2), lh=(8, 1, 4), rf=(5, -12, 0), lf=(5, -6, 0), tail=(6, 0))
SHUT = P(SNAP, jaw=.05, head=(0, 5, -1), pitch=8, twist=14)
RAKE_W = P(tilt=-16, twist=-30, rh=(9, -3, 20), lh=(7, 9, 3), chest=(0, -2, 0), rf=(5, -8, 0), lf=(5, -2, 0), jaw=.3)
RAKE_M = P(tilt=-10, twist=-6, rh=(7, 10, 29), lh=(7, 8, 3), chest=(0, 0, 0), rf=(5, -8, 0), lf=(5, -1, 0), jaw=.6)
RAKE = P(tilt=6, twist=30, rh=(1, 17, 8), lh=(8, 4, 3), chest=(0, 3, -1), rf=(5, -9, 0), lf=(5, 1, 0), jaw=.6)
LOW = P(tilt=10, twist=36, rh=(-5, 13, 3), lh=(8, 0, 5), chest=(0, 3, -2), rf=(5, -9, 0), lf=(5, 1, 0), jaw=.6)
TOSS_W = P(tilt=16, squat=4, chest=(0, 1, -5), head=(0, 1, -3), pitch=16, jaw=.8, rh=(8, 7, 2), lh=(8, 9, 2), rf=(5, -8, 0), lf=(5, -4, 0), mane=1.6)
TOSS = P(tilt=-26, chest=(0, 5, 2), head=(0, 3, 3), pitch=-35, jaw=.05, rh=(9, 1, 8), lh=(9, 4, 10), rf=(5, -9, 0), lf=(5, -2, 0), tail=(-3, 0), mane=2)
FILL = P(tilt=-34, squat=2, chest=(0, -5, 1), head=(0, -3, 1), pitch=-30, jaw=.3, rh=(10, -2, 12), lh=(10, 0, 14), rf=(5, -8, 0), lf=(5, -1, 0), mane=1.8)
BLAST = P(tilt=4, squat=2, chest=(0, 6, -2), head=(0, 5, 1), pitch=0, jaw=1, rh=(9, 9, 2), lh=(9, 11, 2), rf=(6, -13, 0), lf=(6, -8, 0), mane=2.2, tail=(7, 0))
GROWL = P(tilt=12, squat=4, chest=(0, 2, -5), head=(0, 4, -3), pitch=4, jaw=.3, rh=(9, 9, 2), lh=(9, 5, 2), rf=(6, -8, 0), lf=(6, -4, 0), mane=2, tail=(3, 0))
GROWL2 = P(GROWL, rh=(9, 4, 2), lh=(9, 10, 2), rf=(6, -4, 0), lf=(6, -9, 0), chest=(0, 2, -4))
LONG = P(tilt=-24, chest=(0, 3, 2), head=(0, 4, 2), pitch=-14, jaw=1, rh=(12, -3, 7), lh=(12, 0, 9), rf=(6, -10, 0), lf=(6, -1, 0), mane=2.4, tail=(2, 0))
UPHOWL = P(tilt=-44, pitch=-60, chest=(0, -1, 1), jaw=1, rh=(10, 1, 6), lh=(10, 3, 8), rf=(6, -8, 0), lf=(6, -2, 0), mane=2.4)
SLAM_W = P(tilt=-46, chest=(0, 0, 3), pitch=-10, jaw=.7, rh=(6, 5, 30), lh=(6, 7, 31), rf=(5, -8, 0), lf=(5, -3, 0), mane=1.8)
SLAM = P(tilt=14, squat=3, chest=(0, 5, -4), jaw=1, rh=(5, 16, 2), lh=(5, 17, 2), rf=(5, -9, 0), lf=(5, -6, 0), pitch=8, tail=(8, 0), mane=2)
def mir(p): q = Pose(p); q.rh, q.lh, q.rf, q.lf = p.lh, p.rh, p.lf, p.rf; q.twist, q.roll = -p.twist, -p.roll; return q
# ---- his blows: each gives back whom it reached
def room(c, me, go): return max(-3, min(go, min(((f.x - me.x) * me.f - 24 - f.big * 4 for f in c.foes if not f.hidden and (f.x - me.x) * me.f > 0 and abs(f.y - me.y) < 12), default=99)))      # he stops before them, never in them
def got(c, me, reach, vx, up=0, spin=0, dy=11, size=.8, cut=None):
    H = ahead(c, reach, dy, 4)
    for f in H: f.hush = min(f.hush, 1); f.hit(vx * me.f, 0, up, 14, spin * me.f, cut, size)
    if H: c.jolt = max(c.jolt, 2)
    return H
def snap(c, me, go=9, vx=1.6, up=0, reach=30, slow=5):
    go = room(c, me, go); keys.tap('light'); yield from me.play(Key(SNAP_W, slow, -3)); jaws(c, me)
    yield from me.play(Key(SNAP, 2, go, 'line')); me.hits = got(c, me, reach, vx, up); yield from me.play(Key(SHUT, 2, 2, 'snap'), Key(SHUT, 3, 1))
def rake(c, me, left=False, go=8, vx=1.8, up=0, reach=30, cut=35, slow=5):
    go = room(c, me, go); m = mir if left else (lambda p: p); keys.tap('light'); yield from me.play(Key(m(RAKE_W), slow, -2)); h = 'l' if left else 'r'
    yield from me.play(Key(m(RAKE_M), 1, 1, 'line', h), Key(m(RAKE), 2, go, 'line', h)); me.hits = got(c, me, reach, vx, up, cut=cut); X, Y, U = me.world(h + 'h'); shed(c, me.level, X, Y, U, me.f * 1.6, 0, 3 + me.level); yield from me.play(Key(m(LOW), 2, 2, 'out', h), Key(m(LOW), 4))
def toss(c, me, go=8, vx=1.2, up=4.4, reach=30):     # from under them, up with the whole neck
    go = room(c, me, go); keys.tap('light'); yield from me.play(Key(TOSS_W, 6, -3)); jaws(c, me, 1.1)
    yield from me.play(Key(P(TOSS_W, tilt=2, pitch=-10, chest=(0, 5, 0)), 1, go * .6, 'line')); me.hits = got(c, me, reach, vx, up, 24); c.dust(me.x + me.f * 14, me.y, 7, me.f); laid(c, me.x + me.f * 6, me.y, 0 if me.f > 0 else 180, 60, 34, me.level)
    yield from me.play(Key(TOSS, 3, go * .4, 'snap'), Key(TOSS, 5))
def streaks(c, me, n):                               # what the claws of a flat leap leave in the air: four thin lines, open at both ends, none near his face
    t0 = c.t; T = TONE[me.level]; W_ = []; w = me.f
    def d(sc, t):
        k = t - t0
        if k > n + 6: return
        if k <= n: W_.append((me.x, me.y - me.lift))
        px = {}
        for i, (u, o, m) in enumerate(((9, 4, 26), (6, 2, 38), (3, 9, 30), (1, 6, 20))):
            for j in range(m):
                q = j / m; X = W_[-1][0] - w * (o + j + max(0, k - n) * 4)
                if (X - W_[0][0]) * w < 0 or soft(j * .5, i, 3) < .3 + max(0, k - n) * .08: continue
                y = min(W_, key=lambda p: abs(p[0] - X))[1]; px[round(X - me.x), round(y - me.y - u + math.sin(j * .3 + i) * .8)] = T[0] if q < .3 else T[1] if q < .7 else T[2]
        sc.put(Cell(px, True), me.x, me.y, shadow=False, z=-1)
    c.each.append(d)
def plunge(c, me, far=58, vx=1.4, up=1.5):           # the long flat leap, claws through all in its way
    keys.tap('light'); me.solid = False; yield from me.play(Key(SNAP_W, 5, -3)); c.dust(me.x, me.y, 8, me.f); met = []; streaks(c, me, 9)
    for u in (-3, 3): wave(c, me.x + 6 * me.f, me.y + u, 0 if me.f > 0 else 180, 0, me.level, far + 8, 1, 7, None, 2, 1.6)
    for q in range(4):
        yield from me.play(Key(BOUND, 2, far / 4, 'line', lift=(6, 9, 7, 2)[q]))
        for f in near(c, me.x, me.y, 19, 11):
            if f not in met: met.append(f); f.hush = min(f.hush, 1); f.hit(-1.3 * me.f, (-1.4, 1.4)[len(met) % 2], up + 1.2, 20, 14 * me.f, 10, .8)
    me.hits = met; yield from me.play(Key(LANDED, 2, 5, lift=0)); me.solid = True; c.dust(me.x + 9 * me.f, me.y, 7, me.f); yield from me.play(Key(LANDED, 4, 3))
def rear(c, me, n=9, slow=0):                        # breath goes in
    yield from me.play(Key(FILL, n, -4, 'both')); me.tremble = 1; yield from me.play(Key(FILL, 2 + slow)); me.tremble = 0
def blast(c, me, n, on, far=None, spread=None, stay=9, behind=None):    # and out: all fours in the ground, the head thrown forward; n breaths strong
    l = me.level; me.lit_ = 3; yield from me.play(Key(BLAST, 2, 4, 'line')); a = 0 if me.f > 0 else 180
    wave(c, me.x + me.f * 7, me.y, a, spread or 38 + n * 7, l, far or 36 + n * 25, n, 7.5, on); maw(c, me, 4 + n * 2); c.jolt = 2 + n; me.want = -.8 if me.want else 0
    if behind: wave(c, me.x - me.f * 9, me.y, 180 - a, 40, l, 74, 2, 7, behind)
    if n > 1: c.dust(me.x - 8 * me.f, me.y, 8, -me.f)
    if l == 3: pipes(c, me, 12 if behind else 5)
    me.tremble = 1; yield from me.play(Key(BLAST, stay, -3 - n * 2, 'out')); me.tremble = 0; me.lit_ = 0; me.want = 0
def maw(c, me, n):                                   # his breath between jaws and grass: torn rags that fall onto the lane it tears
    t0 = c.t; sd = random.randrange(99); T = {1: 'WWy', 2: 'WWy', 3: 'eip'}[me.level]
    def d(sc, t):
        k = t - t0
        if k >= n: return
        X, Y, U = me.world('mouth'); a = math.radians(getattr(me, 'ang', 0 if me.f > 0 else 180)); A, B = math.cos(a), math.sin(a) * SQ; L = 24 + 3 * me.level; px = {}; w = k / n
        for i in range(3, L):
            q = i / L
            if q < w - .35: continue
            for j in range(-6, 7):
                h = 1 + 4.6 * q ** .8
                if abs(j) <= h and soft((i - k * 6) * .8 + sd, j * 1.1, sd) > .44 + .3 * q + .22 * w: px[round(A * i), round(B * i + q ** 1.6 * (U - 4) + j)] = T[0] if j < 0 else T[1] if q < .6 else T[2]
        sc.put(Cell(px, True), X, Y + 2 + B * 4, lift=U, shadow=False, z=5)
    c.each.append(d)
def pipes(c, me, n):                                 # his hollow ribs blow with him, up and back
    for i in range(n): c.bit(me.x - me.f * random.uniform(2, 13), me.y - 1, random.uniform(26, 40), -me.f * random.uniform(.8, 2.4), 0, random.uniform(.3, 1.6), .05, 15, 'eipn', shape='quill', streak=8)
def go_near(c, me, gap=30, speed=2.2, most=40, run=False):
    d = lambda: min(((f.x - me.x) * me.f - f.big * 4 for f in c.foes if not f.hidden and (f.x - me.x) * me.f > 0 and abs(f.y - me.y) < 14), default=99)
    if d() <= gap: return
    for i, _ in enumerate(me.go(120 * me.f, 0, 3.4 if run else speed, run, turn=False)):
        yield
        if d() <= gap or i > most or not 24 < me.x + 3 * me.f < 150: break
    me.lift = 0
def await_(c, me, gap=37, most=40):                  # lets them come
    me.p = me.rest; me.calm = True
    for _ in range(most):
        if any(not f.hidden and 0 < (f.x - me.x) * me.f <= gap and abs(f.y - me.y) < 12 for f in c.foes): break
        yield
def home(c, me, x=44, y=66):
    if abs(me.x - x) > 6 or abs(me.y - y) > 3: yield from me.go(x - me.x, y - me.y, 1.9, abs(me.x - x) > 34)
    me.x, me.y = x, y; me.want = 0; me.dir = 'right'; yield from me.settle(6); yield from me.stand(16)
    for _ in range(16):                              # the loop closes on an empty meadow
        if not any(not f.hidden and -9 < f.x < 185 for f in c.foes): break
        yield
def leave(c):                                        # what still stands walks off
    [setattr(f, 'stunned', 0) for f in c.foes]
    for f in c.foes: f.held_ = False; f.way = (206 if f.x > min(70, c.me.x) else -30, f.y); f.speed = 2.4
def stage_(l, seed=5): c = Stage(176, 100, seed=seed); c.cracks = []; c.ans = []; me = Beast(c, 44, 66, l); return c, me
def ahead_(me): return 0 if me.f > 0 else 180
def aim(c, me, d): me.dir = d; yield from me.play(Key(P(GROWL, squat=3), 3, 0, 'both'))
# ---- a A Full Chest: what he bites he breathes in; what he breathed in he lets out
def take(c, me):                                     # a blow that landed is a breath
    if not me.hits: return
    top = 2 if me.level == 1 else 3; f = me.hits[0]; drink(c, me, f.x - 2 * me.f, f.y, f.high + f.lift, me.level); me.want = min(top, round(me.want) + 1)
def blown(c, me, n):                                 # one breath shoves, two trip, three throw; no two land on one place
    N = [0]
    def on(f, a):
        w = math.cos(math.radians(a)); u = math.sin(math.radians(a)); i = N[0]; N[0] += 1
        if f.big: f.hit(w * (1.5 + n), 0, 0, 20 + n * 5); plates(c, f, w, n); return
        far = max(10, min(164, me.x + w * ((50, 56, 54)[n - 1] + 23 * i))); f.hit(max(-4.5, min(4.5, (far - f.x) / (9, 13, 21)[n - 1])), (-.35, .35, 0, -.2)[i % 4], (0, 1.2, 2.6, 4)[n], 12 + n * 6, w * (0, 0, 14, 22)[n], size=.6)
        if n > 2: c.go(late(f, 16, w * 1.3))
    return on
def late(f, n, w):
    yield from wait(n)
    while f.lift > 0: yield
    if not f.hidden: f.wreck(1.8, 9, w)
def plates(c, f, w, n):                              # its plates shake loose
    if c.t - getattr(f, 'shook', -99) < 16: return
    f.shook = c.t; c.burst('steel', f.x, f.y + 1, 14, 3 + n * 2, 2 + n * .4, 0 if w > 0 else 180, 120, lift=2.6, shape='shard', rest=12, streak=0, life=30)
    for i in range(n): c.pieces.append(Piece(ink({(a, b): 'yb'[b > 0] for a, b in (((0, 0), (1, 0), (2, 0), (3, 0), (0, 1), (1, 1)), ((0, 0), (1, 0), (2, 0), (2, 1), (2, 2)), ((0, 0), (1, 1), (0, 1), (2, 1), (3, 1)))[i % 3]}), f.x + (i - 1) * 3, f.y + 2, 12 + i * 3, w * (.8 + i * .5) + (i % 2) * .9 * (w or 1), .3, 2.6 + i * .3, spin=.2, rest=17))
def growl(c, me, n, push=.8):                        # low, creeping: what is before him gives ground
    l = me.level; yield from me.play(Key(GROWL, 6, 2, 'both')); me.lit_ = 1.6; me.breathe_ = True
    for i in range(n):
        q = .5 - .5 * math.cos(i / 9 * math.pi); me.p = GROWL.mix(GROWL2, q); me.x += .35 * me.f; me.calm = False
        if i % 6 == 0: wave(c, me.x + 9 * me.f, me.y, ahead_(me), 50, l, 38 + l * 8, 1.4, 5, None, 7)
        for f in ahead(c, 40 + l * 9, 15):
            f.x += push * me.f * (.45 if f.big else 1); f.dir = 'left' if me.f > 0 else 'right'; f.lean = .13 * me.f; f.held_ = True; f.steps += 1
            if i % 9 == 0: c.dust(f.x + 6 * me.f, f.y, 4, me.f)
        yield
    me.lit_ = 0
    for f in c.foes: f.held_ = False
def ride(c, me, far=58, power=2, up=2.6):            # level 3: a flat leap with the voice under him; the land goes up as he passes
    keys.tap('light'); yield from me.play(Key(SNAP_W, 4, -3)); me.lit_ = 3; me.solid = False; w = me.f; N = [0]
    def on(f, a): N[0] += 1; f.hit(-w * 1.5, (-1.4, 1.4)[N[0] % 2], up + 1, 20, 18 * w) if not f.big else (f.hit(w * 4, 0, 0, 24), plates(c, f, w, 2))
    met = wave(c, me.x + 6 * w, me.y + 1, ahead_(me), 14, me.level, far + 34, power, 9, on, 9); maw(c, me, 6); yield from me.play(Key(P(BLAST, squat=4), 3, 2, 'snap')); pipes(c, me, 6); c.jolt = 3; streaks(c, me, 10)
    for q in range(4): yield from me.play(Key(BOUND, 2, far / 4, 'line', lift=(6, 9, 7, 2)[q]))
    me.hits = [f for f in c.foes if id(f) in met]; yield from me.play(Key(LANDED, 2, 5, lift=0)); me.solid = True; me.lit_ = 0; c.dust(me.x + 9 * me.f, me.y, 7, me.f); yield from me.play(Key(LANDED, 4, 3))
def long_howl(c, me, n, turn=0, stride=0):           # reared up, one breath as long as he has; he turns it, at 3 he walks on with it
    l = me.level; me.lit_ = 3; yield from me.play(Key(LONG, 3, 5, 'snap')); s0 = me.f; me.tremble = 1; full = me.want
    for i in range(n):
        q = i / n; sp = turn * (.5 - .5 * math.cos(min(1, q * 1.2) * math.pi)); w = math.sin(i * .5); feet = dict(rf=(6, -6 + 5 * w, max(0, 2 * w)), lf=(6, -6 - 5 * w, max(0, -2 * w))) if stride else {}
        me.p = P(LONG, spin=-sp * s0 * .8, head=(0, 4 + (i // 2 % 2) * .6, 2), pitch=-10 + 4 * math.sin(i * .4), **feet); me.ang = (sp if s0 > 0 else 180 - sp); me.want = full * (1 - q * 1.2); me.x += stride * s0
        A, B = math.cos(math.radians(me.ang)), math.sin(math.radians(me.ang))
        if i % 6 == 0: wave(c, me.x + A * 7, me.y + B * 3, me.ang, 36 + 4 * l, l, 88 + l * 8, (1.5, 2, 1.4)[l - 1], 8.5, None, 6, (.8, .8, .55)[l - 1]); maw(c, me, 8); c.jolt = max(c.jolt, 1); pipes(c, me, 2) if l == 3 else None
        for f in c.foes:
            X, Y = f.x - me.x, (f.y - me.y) / SQ; r = math.hypot(X, Y); g = (math.degrees(math.atan2(Y, X)) - me.ang + 180) % 360 - 180
            if f.hidden or r > 110 or abs(g) > 34 or i < r / 9: continue
            m = (.7 if f.big else 1.7) * (1 if r < 66 + 6 * l else .1); f.x += A * m; f.y += B * m * SQ - math.sin(math.radians(g)) * .25; f.stunned = 9; f.lean = .22 * (1 if A > 0 else -1); f.room = 15
            if f.big and i % 12 == 6: plates(c, f, 1 if A > 0 else -1, 1)
        yield
    me.tremble = 0; me.lit_ = 0; me.want = 0; me.__dict__.pop('ang', None)
    for f in c.foes: f.room = 17
def press_(me, n, hold=9, last=4):                   # heavy held: breath after breath, seen in his chest and on the button
    keys.press('heavy', n)
    for i in range(n):
        me.want = i + 1; drink(me.c, me, me.x + me.f * 40, me.y + (i - 1) * 5, 5, me.level)
        yield from me.play(Key(P(FILL, tilt=-22 - i * 5, squat=3 - i), hold, -1, 'both')); keys.stage(i + 1)
    me.tremble = 1; yield from me.play(Key(P(FILL, tilt=-34, squat=0), last)); me.tremble = 0
def a_light(l):
    c, me = stage_(l); A = Mob(c, 104, 66).nears(me); B = Mob(c, 166, 72); B.way = (128, 68); D = Mob(c, -22, 70, dir='right') if l == 3 else None
    def s():
        yield from me.stand(8); keys.say('light: bite and rake'); yield from go_near(c, me)
        yield from snap(c, me); take(c, me); keys.say('each hit is a breath: his chest swells'); yield from rake(c, me, vx=1.4); take(c, me)
        if l > 1: keys.say('the third: thrown with the neck'); yield from toss(c, me, vx=1.4, up=4.4); take(c, me); c.go(late(A, 8, 1)) if l == 3 else None
        if l == 3: B.way = (136, 67); yield from me.play(Key(me.rest, 7, how='both')); keys.say('the fourth: he leaps on his own howl'); yield from ride(c, me, 50); me.want = 0; c.go(late(B, 10, 1)); D.nears(me, 40, 2.); keys.stick(-1); yield from aim(c, me, 'left'); keys.stick(); yield from go_near(c, me, 46, 2.6)
        else: yield from me.play(Key(me.rest, 6, how='both')); me.calm = True; yield from wait(10); yield from go_near(c, me, 42)
        keys.press('light'); keys.say('light held: he growls. they lose ground'); yield from growl(c, me, (44, 44, 34)[l - 1], .5 + l * .2); keys.let('light'); leave(c); yield from home(c, me)
    return film(c, s())
def a_heavy(l):
    c, me = stage_(l); A = Mob(c, 92, 66).nears(me); B = Mob(c, 132, 59).nears(me, 46, dy=-6); C = Mob(c, 158, 75).nears(me, 62, dy=7); D = Mob(c, -14, 68, dir='right') if l == 3 else None
    def s():
        yield from me.stand(6); keys.say('light: breathe in'); yield from go_near(c, me); yield from snap(c, me, vx=.8, slow=4); take(c, me); yield from rake(c, me, vx=.8, slow=4); take(c, me)
        if l > 1: D and (D.nears(me, 30, 1.1)); yield from snap(c, me, vx=.7, slow=4); take(c, me)
        n = round(me.want); keys.tap('heavy'); keys.say(f'heavy: all {n} breaths out at once' if l < 3 else 'heavy: his ribs howl too, behind him'); yield from rear(c, me, 8); yield from blast(c, me, n, blown(c, me, n), stay=12, behind=blown(c, me, 3) if l == 3 else None); yield from me.settle(8)
        for i, f in enumerate(c.foes): f.way = (92 + 20 * i, 62 + 6 * (i % 2))
        for i in range((0, 2, 3)[l - 1]): E = Mob(c, 212 + 19 * i, (66, 63, 69)[i]); E.way = (96 + 19 * i, (66, 63, 69)[i]); E.speed = 2.5
        yield from me.go(38 - me.x, 0, 2.2, turn=False); me.dir = 'right'; keys.say('heavy held: fill up, one long howl'); yield from press_(me, l, (10, 8, 6)[l - 1]); keys.let('heavy'); keys.say(('it shoves them as long as he has breath', 'he turns it: they are pressed together', 'he walks on with it, the last bark breaks')[l - 1]); keys.stick(l > 2, l > 1) if l > 1 else None
        yield from long_howl(c, me, (32, 42, 40)[l - 1], (0, 26, 16)[l - 1], .5 if l == 3 else 0); keys.stick()
        if l == 3: yield from me.play(Key(FILL, 4, 0, 'both')); yield from blast(c, me, 3, lambda f, a: (f.wreck(2.2, 9, 1.2), setattr(c, 'jolt', 6)), stay=5)
        leave(c); yield from me.settle(8); yield from wait(8 * (l == 3)); yield from home(c, me)
    return film(c, s())
def a_big(l):
    c, me = stage_(l); G = Mob(c, 118, 66, True).nears(me, 32, .3)
    def s():
        yield from me.stand(8); keys.say('a big one: bites only fill his chest'); yield from go_near(c, me); yield from snap(c, me, vx=.5); take(c, me); yield from rake(c, me, vx=.5); take(c, me); yield from snap(c, me, vx=.5); take(c, me)
        keys.tap('heavy'); keys.say('heavy: its plates shake loose'); yield from rear(c, me); yield from blast(c, me, 3, blown(c, me, 3)); G.held_ = True; yield from me.settle(6); yield from wait(4); yield from go_near(c, me, 32, 2.8)
        keys.say('now claws go in'); yield from rake(c, me, vx=1.4, cut=30); yield from rake(c, me, True, vx=1.4, cut=-30); yield from toss(c, me, vx=2); G.wreck(2.2, 13, 1.4); c.jolt = 5; yield from me.play(Key(TOSS, 6)); yield from home(c, me)
    return film(c, s())
# ---- b The Hills Answer: what he howls ahead comes back from there, a little later, along the same line
EDGE = 170
def owe(c, me):                                      # each blow that lands sends a bark ahead: one more answer waits at the edge of the view
    if not me.hits: return
    f, l = me.f, me.level; wave(c, me.x + f * 10, me.y, ahead_(me), 3, l, 150, 1, 13, None, 4, .7); me.lit_ = 2; c.go(dim(me)); maw(c, me, 4)
    if len(c.ans) < (2 if l == 1 else 3): c.ans.append(dict(y=me.y, f=f, t=c.t + 9, go=None)); c.waits = getattr(c, 'waits', None) or c.each.append(lambda sc, t: hills(c, me, t)) or True
def dim(me, n=5): yield from wait(n); me.lit_ = 0
def hills(c, me, t):                                 # the land heaves there and does not come yet: one heap an answer
    for i, q in enumerate(c.ans):
        if t < q['t'] or q['go']: continue
        f = q['f']; x = (EDGE if f > 0 else 176 - EDGE) - f * (1 + i * 15); a = 180 if f > 0 else 0; k = t - q['t']
        if k % 9 == 0: laid(c, x, q['y'] + 1, a, 360, 12, me.level, .1, 0)
        if (k + i) % 4 == 0: c.land.tear(x + random.uniform(-2, 2), q['y'] + (-6, 5, -1)[k // 4 % 3], a, me.level, 5.2 + .5 * me.level)
def answer(c, me, f, y, far=None, power=2, x=None, on=None, w0=None):        # one comes back, as wide as the line he howled along; it dies a body before him
    x = (EDGE + 8 if f > 0 else 168 - EDGE) if x is None else x; wave(c, x, y, 180 if f > 0 else 0, 4, me.level, far or max(20, abs(x - me.x) - 26), power, 8.5, on or crush(c, me, f), w0 or 13 + 2 * me.level); c.jolt = max(c.jolt, 1)
def crush(c, me, f):                                 # from behind: they are thrown towards him, never into him; who has met two is broken
    def on(o, a):
        o.met = getattr(o, 'met', 0) + 1; o.dir = 'left' if f > 0 else 'right'; near_ = sum(1 for q in c.foes if q is not o and not q.hidden and abs(q.x - me.x) < abs(o.x - me.x) and (q.x - me.x) * f > 0); to = me.x + f * (34 + 23 * near_); gap = abs(o.x - me.x) - 34
        if o.big: o.hit(-f * max(0, min(5, gap * .35)), 0, 0, 26); o.lv = -f * .2; plates(c, o, f, 2); return
        u = 1.4 + .6 * o.met; o.hit(max(-3.6, min(3.6, (to - o.x) / (u * 4.6))), 0, u, 18, -f * 20, size=.8)
        if o.met >= 2 and me.level > 1: c.go(late(o, 6, f * 1.2))
    return on
def away(c, me, k=1.):                               # the howl itself pushes
    def on(o, a): o.hit(math.cos(math.radians(a)) * 2.4 * k, 0, 0, 12, size=.5)
    return on
def call(c, me, last=False):                         # heavy: one howl, then as many answers as wait, one after the other
    n = max(1, len(c.ans)); yield from rear(c, me, 8); me.want = 1; l = me.level; me.lit_ = 3; yield from me.play(Key(BLAST, 2, 6, 'line')); wave(c, me.x + me.f * 7, me.y, ahead_(me), 22, l, 150, 2, 11, away(c, me)); maw(c, me, 9); c.jolt = 3; c.go(back_(c, me, me.f, me.y, n - last)); pipes(c, me, 5) if l == 3 else None
    me.tremble = 1; yield from me.play(Key(BLAST, 9, -4)); me.tremble = 0; me.lit_ = 0; me.want = 0
def back_(c, me, f, y, n):
    yield from wait(13); Q = [q for q in c.ans if q['f'] == f]
    for i in range(n):
        if i < len(Q): Q[i]['go'] = True
        answer(c, me, f, y, None, 2 + (i == n - 1)); yield from wait(13)
    c.ans[:] = [q for q in c.ans if not q['go']]
def barks(c, me, n, last=False):                                 # light held: short howls, short answers; who stands there can go neither way
    f = me.f; yield from me.play(Key(GROWL, 5, 0, 'both'))
    for i in range(n):
        yield from me.play(Key(P(GROWL, head=(0, 1, 0), jaw=.05), 3)); me.lit_ = 2; wave(c, me.x + 9 * f, me.y, ahead_(me), 30, me.level, 48, 1, 8, away(c, me, .5), 5); maw(c, me, 4)
        yield from me.play(Key(P(BLAST, tilt=8, chest=(0, 4, -4)), 2, 1, 'snap')); me.lit_ = 0; yield from me.play(Key(GROWL, 5)); answer(c, me, f, me.y, 57, 1, me.x + f * 88, lambda o, a, i=i: o.wreck(1.8, 9, f * .6) if last and i == n - 1 else o.hit(-f * 1.7, 0, .9, 10, size=.5), 11); yield from me.play(Key(GROWL2, 3 if not (last and i == n - 1) else 11))
def flank(c, me, to):                                # level 3, light held: he runs, an answer on either side runs with him
    f = 1 if to > me.x else -1; me.dir = 'right' if f > 0 else 'left'; l = me.level; keys.stick(f); N = [0]; me.lit_ = 2
    def on(o, a): N[0] += 1; u = 1 if o.y > me.y else -1; (o.hit(f * 3, 0, 0, 20), plates(c, o, f, 2)) if o.big else (o.hit(f * .8, u * 1.3, 2.6, 20, 18 * f), c.go(late(o, 10, f * .5)))
    for u in (-1, 1): wave(c, me.x + 4 * f, me.y + u * 15, ahead_(me), 2, l, abs(to - me.x) + 44, 2, 4.4, on, 9, 1, )
    maw(c, me, 5); c.jolt = 2; yield from me.go(to - me.x, 0, 3.6, True); me.lit_ = 0; me.lift = 0; keys.stick()
def both(c, me, n, hold=7):                          # heavy held: he howls at the sky, the hills answer from two, three, four sides at once and meet before him
    l = me.level; f = me.f; yield from press_(me, n, hold, 3); keys.let('heavy'); me.lit_ = 3; yield from me.play(Key(UPHOWL, 3, 0, 'snap')); me.tremble = 1; pipes(c, me, 12) if l == 3 else None; M = me.x + f * 54; y = me.y
    maw_up(c, me); c.jolt = 3; yield from me.play(Key(UPHOWL, 9)); T = 13; S_ = [(M + 30 * f, 2), (M - 26 * f, 99)] + ([(M + f * 74, y + 9)] if l > 1 else []) + ([(me.x + 10 * f, y - 2)] if l > 2 else []); S_ = [(p, q, math.degrees(math.atan2((y - q) / SQ, M - p))) for p, q in S_]
    for x, y0, a in S_: d = math.hypot(x - M, (y - y0) / SQ) - (16 if abs(math.sin(math.radians(a))) < .4 else 24); wave(c, x, y0, a, 5, l, d, 2, d / 10, None, 8, bow=6 if x > M else -6)
    yield from me.play(Key(UPHOWL, 4)); me.tremble = 0; me.lit_ = 0; me.want = 0; yield from me.play(Key(P(GROWL, squat=5, jaw=.05), T - 5)); clash(c, me, M, y, [a for *_, a in S_])
def maw_up(c, me):
    X, Y, U = me.world('mouth')
    for i in range(5): breath(c, X + i * 2 - 4, Y, U + 2 + i * 3, me.f, me.level, 1.6, 16)
def clash(c, me, x, y, sides):                       # they meet: from every side the land is thrown up against itself
    l = me.level; c.jolt = 5; c.thud(x, y, 1.1); laid(c, x, y, 0, 360, 34, l, .35, 0); c.dust(x - 10, y + 4, 9, -1); c.dust(x + 10, y + 4, 9, 1)
    for a in sides:
        A, B = math.cos(math.radians(a)), math.sin(math.radians(a))
        for r in range(3):
            for v in (-1, 0, 1): c.land.tear(x - A * (10 + 5 * r) - B * v * 9 + random.uniform(-2, 2), y + (-B * (10 + 5 * r) + A * v * 9) * SQ, a, l, (8.5 + l) * (1 - .16 * abs(v)) - r, r * 2)
        shed(c, l, x, y, 5, -A * 1.6, -B, 4)
    for i, o in enumerate(o for o in c.foes if not o.hidden and abs(o.x - x) < 34 and abs(o.y - y) < 18):
        if o.big: o.hit(0, 0, 0, 30); o.sq = .75; plates(c, o, 0, 3)
        else: o.hit((x + (0, 25, -21)[i % 3] - o.x) / 17, 0, 3.7 + .5 * (i % 2), 22, 22); o.sq = .6; c.go(late(o, 11, (0, 1, -.4)[i % 3])) if l > 1 else None
def b_light(l):
    c, me = stage_(l); A = Mob(c, 96, 66).nears(me); B = Mob(c, 132, 70).nears(me, 50)
    def s():
        yield from me.stand(8); keys.say('light: each hit barks into the hills'); yield from go_near(c, me); yield from rake(c, me, vx=1.2); owe(c, me); yield from rake(c, me, True, vx=1.2, cut=-35); owe(c, me); keys.say('look right: the answers wait there')
        if l > 1: yield from me.play(Key(GROWL, 4, 0, 'both')); keys.say('the third: a flat leap through them all'); yield from plunge(c, me, 58, 1., 2); owe(c, me); keys.say('three heaps: three answers wait'); keys.stick(-1); yield from aim(c, me, 'left'); keys.stick()
        me.calm = True; yield from me.play(Key(me.rest, 5, how='both')); yield from wait(4)
        if l == 1: A.way = (me.x + 42, 66); B.way = (me.x + 61, 70); yield from wait(8)
        elif l == 2: A.way = (me.x - 38, 65); B.way = (me.x - 58, 69); A.speed = B.speed = 1.7; yield from wait(10)
        if l < 3: keys.press('light'); keys.say('light held: short barks, short answers'); yield from barks(c, me, 3, l == 2); keys.let('light')
        else:
            A.way = (74, 49); B.way = (92, 83); E = Mob(c, -8, 82, dir='right'); E.way = (62, 82); E.speed = 1.4; yield from wait(8); keys.press('light'); keys.say('light held: the answers run at his sides'); me.solid = False; yield from flank(c, me, 30); yield from me.play(Key(LANDED, 3, -4)); yield from flank(c, me, 100); keys.let('light'); me.solid = True; yield from me.play(Key(LANDED, 3, 3), Key(me.rest, 4, how='both')); me.dir = 'left'
        c.ans.clear(); leave(c); yield from home(c, me)
    return film(c, s())
def b_heavy(l):
    c, me = stage_(l); A = Mob(c, 92, 66).nears(me); B = Mob(c, 132, 60).nears(me, 60, dy=-4); D = Mob(c, -12, 68, dir='right') if l == 3 else None
    def s():
        yield from me.stand(5); yield from go_near(c, me); keys.say('light: call into the hills')
        for i in range(2): yield from rake(c, me, bool(i % 2), vx=1.1, cut=(35, -35)[i % 2], slow=3); owe(c, me)
        n = len(c.ans); keys.tap('heavy'); keys.say('heavy: he howls. wait for it'); D and D.nears(me, 44, 1.); yield from call(c, me, l == 3); keys.say(f'{n} answers hit them from behind')
        yield from me.play(Key(GROWL, 5)); yield from wait((16, 18, 6)[l - 1])
        if l == 3: c.ans.clear(); answer(c, me, me.f, me.y, None, 3); yield from me.play(Key(P(GROWL, squat=5), 9)); keys.say('the last one he rides: turn and leap'); keys.stick(-1); me.dir = 'left'; D.x = min(D.x, me.x - 46); yield from ride(c, me, 46, 3); keys.stick(); c.go(late(D, 8, -1)); yield from me.play(Key(me.rest, 5, how='both')); me.dir = 'right'
        for i, f in enumerate(c.foes): f.way = (150 + 20 * i, 60 + 9 * (i % 2)); f.speed = 1.4
        for i in range(l): E = Mob(c, 196 + 19 * i, (66, 70, 63)[i]); E.way = (76 + 19 * i, (66, 70, 63)[i]); E.speed = 2.1
        yield from me.go(40 - me.x, 0, 2.6, turn=False); keys.say('heavy held: a charge calls one more side'); yield from both(c, me, l, (10, 8, 6)[l - 1]); keys.say(('from two sides: they meet before him', 'from three sides: they meet before him', 'from all four sides at once')[l - 1]); yield from me.play(Key(P(GROWL, squat=5, jaw=.4), 10)); leave(c); yield from me.settle(6); yield from wait(8 * (l == 2)); yield from home(c, me)
    return film(c, s())
def b_big(l):
    c, me = stage_(l); G = Mob(c, 116, 66, True).nears(me, 32, .35)
    def s():
        yield from me.stand(8); keys.say('a big one: hard in front, soft behind'); yield from go_near(c, me)
        for i in range(3): yield from rake(c, me, bool(i % 2), vx=.5, cut=(35, -35)[i % 2], slow=4); owe(c, me)
        keys.tap('heavy'); keys.say('heavy: the hills hit its back'); yield from call(c, me); G.held_ = True; yield from me.play(Key(GROWL, 6)); yield from wait(32); keys.say('it is shoved onto his claws'); yield from go_near(c, me, 32)
        yield from rake(c, me); yield from toss(c, me, vx=2); G.wreck(2.2, 13, 1.4); c.jolt = 5; yield from me.play(Key(TOSS, 6)); yield from home(c, me)
    return film(c, s())
# ---- c Hush: where his claws went no sound is left, all stands still; the next loud thing breaks it
def split(L, a, n, lv, seed):                        # one crack in the air: a thin crooked line that breaks off and goes on, with a few branches -> pieces (x0, y0, x1, y1, px wide)
    r = random.Random(seed); x, y = -math.cos(a) * L / 2, -math.sin(a) * L / 2; M, B_ = [], []; k = 0; s = r.choice((-1, 1)); j = 0
    while k < L:
        m = r.uniform(5, 8.5) if j % 2 == 0 else r.uniform(2.5, 4.5); h = a + s * (r.uniform(.3, .5) if j % 2 == 0 else r.uniform(.8, 1.15)); s = -s; X, Y = x + math.cos(h) * m, y + math.sin(h) * m; q = min(1, (k + m / 2) / L); w = 1 + (n - 1 + (lv > 2)) * .8 * math.sin(q * math.pi); M.append((x, y, X, Y, w)); k += m * math.cos(h - a); j += 1
        if .15 < q < .9 and len(B_) < n + 1 and j % 2: b = a + s * r.uniform(.75, 1.1); m2 = r.uniform(4, 5 + 2 * n); u, v = X + math.cos(b) * m2, Y + math.sin(b) * m2; B_ += [(X, Y, u, v, 1)] + ([(u, v, u + math.cos(a) * 4, v + math.sin(a) * 4, 1)] if n > 1 else [])
        x, y = (X, Y) if r.random() > .25 else (X + math.cos(a) * 2, Y + math.sin(a) * 2)
    return M + B_
def bar(x0, y0, x1, y1, w, c0, c1, px):              # a piece of it: dark inside, its upper left side lit
    m = max(2, round(math.dist((x0, y0), (x1, y1)) * 1.6)); flat = abs(x1 - x0) > abs(y1 - y0); w = max(1, round(w))
    for i in range(m + 1):
        X, Y = round(lerp(x0, x1, i / m)), round(lerp(y0, y1, i / m)); g = w if .12 < i / m < .88 else max(1, w - 1)
        for j in range(g): px[(X, Y + j) if flat else (X + j, Y)] = c0
        px.setdefault((X, Y - 1) if flat else (X - 1, Y), c1)
def rift(c, f, lv):                                  # the crack over one foe, clear of its head; longer with each cut
    q = getattr(f, 'rift_', None); n = min(3, q['n'] + 1 if q in c.cracks else 1); L = (15, 17, 19)[lv - 1] + (4 if f.big else 6) * (n - 1); a = math.radians(-50 - 5 * n + 16 * noise2(round(f.x), lv, 4)) if f.x > c.me.x else math.radians(-130 + 5 * n - 16 * noise2(round(f.x), lv, 4))
    if q in c.cracks: c.cracks.remove(q); sd = q['sd']
    else: sd = random.randrange(99)
    f.rift_ = hang(c, dict(x=round(f.x) + 5 * (1 if f.x > c.me.x else -1), y=f.y, up=f.high * 2 + 10 + math.sin(-a) * L / 2, S=split(L, a, n, lv, sd), sd=sd, a=a, L=L, lv=lv, n=n, foes=[f], old=n > 1))
def hang(c, q):
    q.update(t=c.t, go=None); c.cracks.append(q)
    if not hasattr(c, 'rifts'): c.rifts = 1; c.each.append(lambda sc, t: rifts_(c, sc, t))
    return q
def rifts_(c, sc, t):
    for q in list(c.cracks):
        T = TONE[q['lv']]; S_ = q['S']; k = t - q['t']; px = {}
        if q['go'] is None or t < q['go']:           # it runs open, then hangs; now and then light runs along it
            n = len(S_) if k > 3 else math.ceil(len(S_) * (max(.5, k / 4) if q['old'] else (k + 1) / 5))
            for i, s in enumerate(S_[:n]): bar(*s, 'k', 'W' if (t // 2 - i) % 14 == 0 else T[1] if q['lv'] > 1 else 'W', px)
            sc.put(Cell(px, True), q['x'] + ((t % 2) * 2 - 1 if q['go'] else 0), q['y'] + 4, lift=q['up'], shadow=False, z=3); continue
        k = t - q['go']
        if k == 0: burst_(c, q)
        if k > 9: c.cracks.remove(q); continue
        if k < 2:                                    # it gapes
            for x0, y0, x1, y1, w in S_: bar(x0, y0, x1, y1, w + 1 + k, 'k' if k else 'W', 'W', px)
        else:                                        # and flies apart, each piece a splinter off the line, to its own side
            nx, ny = -math.sin(q['a']), math.cos(q['a'])
            for i, (x0, y0, x1, y1, w) in enumerate(S_):
                u = 1 if i % 2 else -1; m = (k - 1) * (2.4 + 1.6 * noise2(i, q['sd'], 5)) * u; g = 1 - k / 12; X, Y = (x0 + x1) / 2 + nx * m, (y0 + y1) / 2 + ny * m + (k - 2) ** 2 * .12; vx, vy = (x1 - x0) / 2 * g * 1.5, (y1 - y0) / 2 * g * 1.5; bar(X - vx, Y - vy, X + vx, Y + vy, (w + 1) * g, T[0] if k < 6 else T[1], 'k' if k < 7 else T[2], px)
        sc.put(Cell(px, True), q['x'], q['y'] + 5, lift=q['up'], shadow=False, z=4)
def torn_(c, f, a, w, lv):                           # the foe is parted along the line of its crack
    if f.hidden: return
    f.hush = 0; f.tint = None; f.still_ = None; q = f.cell(); f.hidden = True; nx, ny = -math.sin(a), math.cos(a); A, B = {}, {}
    for (x, y), v in q.px.items(): (A if x * nx + (y + f.high) * ny > 0 else B)[x, y] = v
    for p, u in ((A, 1), (B, -1)):
        if len(p) < 4: continue
        rim = {o: (TONE[lv][0] if any((o[0] + g, o[1] + h) in (B if p is A else A) for g, h in N4_) else v) for o, v in p.items()}; mx, my = round(sum(x for x, _ in p) / len(p)), round(sum(y for _, y in p) / len(p)); c.pieces.append(Piece({(x - mx, y - my): v for (x, y), v in rim.items()}, f.x + mx, f.y + u, f.lift - my, nx * u * 1.2 + w * 1.4, u * .35, 1.5 + .7 * (ny * u < 0), spin=0, rest=15, bounce=.2))
    c.burst('steel', f.x, f.y, f.high, 6, 2, lift=1.8, shape='shard', rest=8, streak=0, life=22)
N4_ = ((1, 0), (-1, 0), (0, 1), (0, -1))
def burst_(c, q):
    l = q['lv']; c.jolt = max(c.jolt, 2 + l); shed(c, l, q['x'], q['y'], q['up'], 1.5, 0, 3); shed(c, l, q['x'], q['y'], q['up'], -1.5, 0, 3)
    for f in q['foes']:
        if f.hidden: continue
        laid(c, f.x, f.y, 0, 360, 14 + 5 * l, l, .1, 0); f.hush = 0; f.tint = None; f.held_ = False; f.still_ = None; w0 = getattr(f, 'spot_', None); f.spot_ = None; w0 and setattr(w0, 'want', 0); w = 1 if f.x >= c.me.x else -1; f.burst = getattr(f, 'burst', 0) + q['n']
        if f.big: f.hit(w * (1.2 + .5 * f.burst), 0, 0, 18); plates(c, f, w, 2)
        elif f.burst >= 2 and (l > 1 or q['n'] > 1): torn_(c, f, q['a'], w, l); l == 3 and jump(c, f)
        else: f.hit(w * (1.2 + .5 * f.burst), 0, 1.2 + .9 * f.burst, 18, w * 16, size=.8)
def jump(c, f):                                      # level 3: where one breaks the hush leaps on to the next and cracks it
    N = sorted((o for o in c.foes if not o.hidden and not o.big and not o.hush and abs(o.x - f.x) < 76), key=lambda o: abs(o.x - f.x))
    if N and not getattr(c, 'jumped', 0): c.jumped = 1; c.go(leapt(c, f.x, f.y, N[0]))
def leapt(c, x, y, o):
    a = math.degrees(math.atan2((o.y - y) / SQ, o.x - x)); r = math.hypot(o.x - x, (o.y - y) / SQ); o.held_ = True; o.vx = 0; q = Quiet(c, c.me, x, y); q.want = 20; q.r = 12
    for i in range(7): k = (i + 1) / 7; q.x, q.y = lerp(x, o.x, k), lerp(y, o.y, k); laid(c, q.x, q.y, a + 180, 50, 26, 3, -.1, 0); yield
    q.want = 24; o.spot_ = q; o.quiet(170); rift(c, o, 3); c.jolt = 2
class Quiet:
    """the place without sound: grey and still, its rim torn; r its half width, eased; all but he stands still in it"""
    def __init__(s, c, me, x=None, y=None):
        s.c, s.me, s.x, s.y, s.r, s.want, s.sd = c, me, me.x if x is None else x, me.y if y is None else y, 0, 0, random.randrange(99); c.each.append(s.draw)
        if x is None: c.quiet = s
    def draw(s, sc, t):
        s.r += (s.want - s.r) * .16
        if s.r < 2: return
        T = TONE[s.me.level]; R_ = s.r; px = {}
        for a in range(-round(R_ * 1.25), round(R_ * 1.25) + 1):
            for b in range(-round(R_ * .62), round(R_ * .62) + 1):
                X, Y = a + round(s.x), b + round(s.y); q = math.hypot(a, b / .48) / R_ + (soft(X * .6, Y, s.sd) - .5) * .42
                if q < 1: px[a, b] = 'n' if (X * 5 + Y // 5 * 7) % 9 == 0 and Y % 5 < 3 and noise2(X, Y // 5, 2) > .4 else 'g' if q < .9 else T[2] if (X + Y) % 2 or q > .95 else T[1]
        sc.flat(Cell(px, True), s.x, s.y)
        for f in s.c.foes:
            if not f.hidden and not f.big and f.lift <= 0 and math.hypot(f.x - s.x, (f.y - s.y) / .48) < R_ * .95 and s.want > 8: f.quiet(3) if f.hush else f.quiet(4)
def slit(c, me):                                     # a blow in the hush leaves its crack; from level 2 on it runs on to the next ones
    if not me.hits: return
    f0 = me.hits[0]; L_ = sorted((f for f in c.foes if not f.hidden and abs(f.x - f0.x) < (1, 40, 60)[me.level - 1] and abs(f.y - f0.y) < 18), key=lambda f: abs(f.x - f0.x))[:me.level]
    for i, f in enumerate(L_): c.go(silence(c, me, f, i * 3))
def silence(c, me, f, n):
    yield from wait(n); k = getattr(f, 'cut_', 0); f.cut_ = k + 1; f.vx = f.vy = f.lv = 0; f.lean = 0
    if not f.big: f.quiet(170)
    if not getattr(f, 'spot_', None): q = f.spot_ = Quiet(c, me, f.x, f.y); q.want = 24
    rift(c, f, me.level); c.jolt = 1
def low_cut(c, me, left=False, go=7):                # no noise: one paw, from below, his jaws shut
    go = room(c, me, go); keys.tap('light'); m = mir if left else (lambda p: p); h = 'l' if left else 'r'; q = dict(jaw=.05, mane=.4, rf=(5, -9, 0), lf=(5, 0, 0)); yield from me.play(Key(m(P(GROWL, twist=-26, rh=(11, -6, 6), jaw=.05, mane=.4)), 5, -1, 'both'), Key(m(P(GROWL, twist=10, rh=(9, 12, 3), jaw=.05, mane=.4)), 1, go * .5, 'line'))
    yield from me.play(Key(m(P(tilt=-6, twist=30, rh=(1, 16, 21), lh=(8, 5, 2), **q)), 2, go * .5, 'line', h)); H = ahead(c, 34, 12, 4); me.hits = H; [f.hit(.4 * me.f, 0, 0, 3, size=.3, scrap=False) for f in H if not f.hush]; slit(c, me); yield from me.play(Key(m(P(tilt=-10, twist=34, rh=(-2, 11, 27), lh=(8, 5, 2), **q)), 3), Key(m(P(GROWL, twist=10, jaw=.05, mane=.4)), 4, 0, 'both'))
def slip(c, me, far=60):                             # from level 2 on: the flat leap without a sound, a cut for each he passes
    keys.tap('light'); me.solid = False; me.breathe_ = False; yield from me.play(Key(P(SNAP_W, jaw=.05, mane=.4), 5, -3)); met = []; streaks(c, me, 10)
    for q in range(4):
        yield from me.play(Key(P(BOUND, jaw=.05, mane=.3), 2, far / 4, 'line', lift=(6, 10, 8, 2)[q]))
        for f in near(c, me.x, me.y, 18, 12):
            if f not in met: met.append(f); c.go(silence(c, me, f, 0))
    me.hits = met; yield from me.play(Key(P(LANDED, jaw=.05), 2, 4, lift=0), Key(P(GROWL, jaw=.05, mane=.4), 6, 2, 'both')); me.solid = True; me.breathe_ = True
def loud(c, me, n, stay=6):                          # heavy: the howl; every crack goes, the nearest first
    yield from rear(c, me, 8); yield from blast(c, me, n, lambda f, a: None if f.hush or getattr(f, 'spot_', None) else f.hit(math.cos(math.radians(a)) * 2, 0, .8, 12, size=.5), 104, 40, 4)
    for i, q in enumerate(sorted(c.cracks, key=lambda q: abs(q['x'] - me.x))): q['go'] = c.t + 1 + i * 5
    if getattr(c, 'quiet', None): c.quiet.want = 0
    me.tremble = 1; yield from me.play(Key(BLAST, stay + 2 * n, -4)); me.tremble = 0
def stalk(c, me, dx, dy=0, r=46):                    # light held: he goes low; the hush goes with him
    q = getattr(c, 'quiet', None) or Quiet(c, me); q.want = r; me.breathe_ = False; n = round(math.hypot(dx, dy) / 2); x, y = me.x, me.y
    for i in range(n): k = (i + 1) / n; w = i * .19; me.p = P(GROWL, jaw=.05, mane=.4).mix(P(GROWL2, jaw=.05, mane=.4), .5 - .5 * math.cos(w * math.pi)); me.calm = False; me.x, me.y = x + dx * k, y + dy * math.sin(min(1, k) * math.pi / 2); q.x, q.y = me.x, me.y; yield
    me.breathe_ = True
def swallow(c, me, n, behind=None):                               # heavy held: he draws the quiet and who stands in it nearer; at 3 all cracks run into one
    q = getattr(c, 'quiet', None) or Quiet(c, me); q.want = max(q.want, 44); keys.press('heavy', n); r = q.want; row = lambda: sorted((f for f in c.foes if not f.hidden and (f.hush or getattr(f, 'rift_', None) in c.cracks)), key=lambda f: abs(f.x - me.x))
    for i in range(n):
        me.want = i + 1; q.want = r * (1 - (i + 1) / (n + .3)); drink(c, me, me.x + me.f * r * .8, me.y + (5, -5, 0)[i], 3, me.level); h = (10, 8, 7)[me.level - 1]; g = me.play(Key(P(FILL, tilt=-20 - 6 * i, pitch=-6), h, -1, 'both'))
        for _ in g:
            for j, f in enumerate(row() if n > 1 else ()):
                m = 0 if f.big else (me.x + me.f * (36 + 19 * j) - f.x) * .07; f.x += m
                if getattr(f, 'rift_', None): f.rift_['x'] += m
                if getattr(f, 'spot_', None): f.spot_.x += m
            yield
        keys.stage(i + 1)
    R_ = row()
    if n == 3 and len(R_) > 1:
        for f in R_: c.cracks.remove(f.rift_) if getattr(f, 'rift_', None) in c.cracks else None
        a, b = min(f.x for f in R_) - 16, max(f.x for f in R_) + 16; y = max(f.y for f in R_); L = b - a; keys.say('at 3 all cracks run into one'); hang(c, dict(x=(a + b) / 2, y=y, up=40, S=split(L, -.12 * me.f, 3, 3, 11), sd=11, a=-.42 * me.f, L=L, lv=3, n=3, foes=R_, old=False)); c.jolt = 3; me.tremble = 1; yield from me.play(Key(P(FILL, tilt=-34), 9)); me.tremble = 0
    q.want = 0; keys.let('heavy'); yield from blast(c, me, min(3, n + 1), lambda f, a: None if f.hush or getattr(f, 'spot_', None) else f.hit(math.cos(math.radians(a)) * 2, 0, .8, 12, size=.5), 104, 44, 4, behind)
    for i, k in enumerate(sorted(c.cracks, key=lambda k: abs(k['x'] - me.x))): k['go'] = c.t + 1 + i * 5
    me.tremble = 1; yield from me.play(Key(BLAST, 10, -4)); me.tremble = 0
def c_light(l):
    c, me = stage_(l); A = Mob(c, 98, 66).nears(me); B = Mob(c, 152, 66).nears(me, 62); D = Mob(c, 214, 68) if l == 3 else None
    def s():
        yield from me.stand(8); keys.say('light: a cut that makes no sound'); yield from go_near(c, me, 34); yield from low_cut(c, me); keys.say('it stands still. a crack hangs in the air'); yield from low_cut(c, me, True)
        if l > 1: keys.say('the third: a leap, unheard, through all'); yield from slip(c, me, 76); keys.say('a crack for each he passed'); yield from me.play(Key(P(GROWL, jaw=.05), 8, 0, 'both')); me.dir = 'left'
        keys.press('light'); keys.say('light held: he stalks. all is hushed'); yield from stalk(c, me, *((66, 17, 40) if l == 1 else (-(me.x - 44) * (.8 if l == 2 else .62), 17, 42 + 4 * l))); keys.let('light')
        if l == 1: me.dir = 'left'; B.way = None; keys.say('behind them, unheard'); yield from me.go(0, -11, 2.4, turn=False); yield from low_cut(c, me); yield from wait(3)
        else: me.dir = 'right'; yield from me.go(min(0, A.x - 34 - me.x), 66 - me.y, 2.4, turn=False)
        if D: D.way = (min(145, B.x + 24), 68); D.speed = 2.2
        keys.tap('heavy'); keys.say('heavy: one howl breaks it all'); yield from loud(c, me, 1 + (l > 1))
        if l == 3: keys.say('what breaks hushes the next one'); yield from me.settle(5); yield from wait(6); keys.tap('heavy'); keys.say('and so on, howl by howl'); yield from loud(c, me, 2, 2)
        leave(c); yield from me.settle(5); yield from home(c, me)
    return film(c, s())
def c_heavy(l):
    c, me = stage_(l); A = Mob(c, 90, 66).nears(me); B = Mob(c, 126, 60).nears(me, 52, dy=-3)
    def s():
        yield from me.stand(5); yield from go_near(c, me); keys.say('light: cracks in the air'); yield from low_cut(c, me); yield from low_cut(c, me, True); keys.say('they stand still in the hush')
        yield from me.go(-8, 0, 2, turn=False); keys.tap('heavy'); keys.say('heavy: a howl. every crack bursts'); yield from loud(c, me, 2); yield from me.settle(4); c.jumped = 1
        for i, f in enumerate(c.foes): f.way = (190, 60)
        for i in range(l): D = Mob(c, 186 + 21 * i, (66, 70, 63)[i]); D.way = (79 + 28 * i, (66, 70, 63)[i]); D.speed = 2.6
        yield from me.go(44 - me.x, 0, 2.4, turn=False); yield from await_(c, me); yield from low_cut(c, me); keys.say(('heavy held: he drinks the quiet', 'heavy held: he draws quiet and foes in', 'heavy held: he draws it all in')[l - 1]); yield from swallow(c, me, l); keys.say('and lets it all go'); leave(c); yield from me.settle(6); yield from wait(5 * (l == 3)); yield from home(c, me)
    return film(c, s())
def c_big(l):
    c, me = stage_(l); G = Mob(c, 100, 64, True).nears(me, 34, .3)
    def s():
        yield from me.stand(8); keys.say('a big one has no fear'); yield from go_near(c, me); yield from low_cut(c, me); G.held_ = True; G.dir = 'left'; keys.press('light'); keys.say('but in the hush it hears nothing'); yield from stalk(c, me, G.x + 36 - me.x, 14, 44); keys.let('light'); me.dir = 'left'; yield from me.go(0, -13, 1.8, turn=False)
        keys.say('it still looks where he was'); yield from low_cut(c, me); yield from low_cut(c, me, True); keys.tap('heavy'); keys.say('heavy: all cracks burst in its back'); yield from loud(c, me, 3); torn_(c, G, math.radians(-60), -1, l); c.jolt = 6; yield from me.play(Key(BLAST, 5)); yield from me.settle(6); yield from home(c, me)
    return film(c, s())
# ---- the whole weapon in one fight
def a_fight(l):
    c, me = stage_(l, seed=7); A = Mob(c, 116, 66).nears(me, 28, .6); B = Mob(c, -6, 70, dir='right').nears(me, 34, .7, 3); G = Mob(c, 188, 64, True).nears(me, 60, .55); D = Mob(c, 200, 80); D.way = (142, 78)
    def s():
        yield from me.stand(5); keys.say('bites fill his chest'); keys.stick(1); yield from me.go(24, 0, run=True); keys.stick(); yield from go_near(c, me, 32); yield from snap(c, me); take(c, me); yield from rake(c, me, vx=1.4); take(c, me); keys.stick(-1); yield from aim(c, me, 'left'); keys.stick(); yield from go_near(c, me, 32, most=20); yield from snap(c, me, vx=.6); take(c, me)
        keys.tap('heavy'); keys.say('heavy: jaws and ribs howl, both ways'); yield from rear(c, me, 8); yield from blast(c, me, 3, blown(c, me, 3), behind=blown(c, me, 3)); yield from me.settle(4)
        E = Mob(c, 190, 74); E.way = (128, 73); E.speed = 1.2; G.speed = 1; keys.stick(-1); yield from me.dash(-min(44, me.x - 30)); keys.stick(1); me.dir = 'right'; keys.stick(); keys.press('light'); keys.say('light held: they lose ground'); yield from growl(c, me, 8, 1.); keys.let('light')
        keys.say('heavy held: the long howl'); yield from press_(me, 3, 5); keys.let('heavy'); keys.stick(1, 1); yield from long_howl(c, me, 38, 18, .5); keys.stick(); keys.say('the last bark breaks them'); yield from me.play(Key(FILL, 4, 0, 'both')); yield from blast(c, me, 3, lambda f, a: (f.wreck(2.4, 12 if f.big else 9, 1.4), setattr(c, 'jolt', 6)), stay=5)
        leave(c); yield from me.settle(6); yield from home(c, me)
    return film(c, s())
def b_fight(l):
    c, me = stage_(l, seed=8); A = Mob(c, 112, 66).nears(me, 30, .6); G = Mob(c, 184, 66, True).nears(me, 62, .45); B = Mob(c, -14, 68, dir='right').nears(me, 32, .6)
    def s():
        yield from me.stand(4); keys.stick(1); yield from me.go(20, 0, run=True); keys.stick(); keys.say('each hit calls the hills'); yield from go_near(c, me, 32); yield from rake(c, me, vx=1.2); owe(c, me); yield from rake(c, me, True, vx=1.2, cut=-35); owe(c, me)
        keys.tap('heavy'); keys.say('heavy: he howls, they answer'); yield from call(c, me); B.x = max(B.x, me.x - 34); B.hit(4, 0, 0, 6, size=.2, scrap=False); keys.say('a blow in his back'); yield from me.struck(1, 8); keys.stick(-1); yield from aim(c, me, 'left'); keys.stick(); keys.say('he fights on. the hills answer'); yield from ride(c, me, 44, 2); c.go(late(B, 10, -1))
        D = Mob(c, 184, 82); D.way = (96, 81); D.speed = 2; G.way = (122, 48); G.speed = 1; keys.stick(1); yield from aim(c, me, 'right'); keys.stick(); me.x = max(me.x, 26); keys.press('light'); keys.say('light held: answers at both his sides'); me.solid = False; yield from flank(c, me, 112); keys.let('light'); me.solid = True; keys.stick(-1); me.dir = 'left'; yield from me.dash(-50, 9); yield from me.go(min(-1, 36 - me.x), 0, 3.8, True); keys.stick(); me.dir = 'right'; G.way = (92, 66); G.speed = 1.6; G.stunned = 0
        E = Mob(c, 176, 74); E.way = (112, 74); E.speed = 2.2; keys.say('heavy held: from all four sides'); yield from both(c, me, 3, 5); yield from me.play(Key(P(GROWL, squat=5), 3)); [f.wreck(2.4, 12, 1.2) for f in c.foes if f.big and not f.hidden]; c.jolt = 6; c.ans.clear(); leave(c); yield from me.settle(8); yield from wait(7); yield from home(c, me)
    return film(c, s())
def c_fight(l):
    c, me = stage_(l, seed=9); A = Mob(c, 98, 66).nears(me, 30, .6); G = Mob(c, 140, 60, True); G.way = (112, 58); B = Mob(c, 168, 78); B.way = (84, 82)
    def s():
        yield from me.stand(8); keys.say('silent cuts leave cracks'); yield from go_near(c, me, 32); yield from low_cut(c, me); yield from low_cut(c, me, True); G.held_ = True; G.lean = 0; A.x = min(A.x, 86); G.x = 112
        keys.press('light'); keys.say('light held: the hush hides him'); keys.stick(1); yield from stalk(c, me, 148 - me.x, 22, 48); keys.let('light'); me.dir = 'left'; keys.stick(0, -1); yield from me.go(0, 62 - me.y, 2.6, turn=False); keys.stick(); keys.say('the big one looks the wrong way'); yield from low_cut(c, me); yield from low_cut(c, me, True)
        keys.stick(-1); keys.say('a leap, unheard, through all'); yield from slip(c, me, 92); me.y = 66; D = Mob(c, -14, 68, dir='right'); D.nears(me, 36, 1.); c.jumped = 1; me.dir = 'right'; keys.stick(); keys.say('heavy held: he draws it all in'); yield from swallow(c, me, 3, blown(c, me, 3)); keys.say('everything breaks at once'); torn_(c, G, math.radians(-50), 1, 3) if not G.hidden else None; c.jolt = 6
        yield from me.settle(5); leave(c); yield from home(c, me)
    return film(c, s())
def arms(l):
    c = Stage(176, 100); me = Beast(c, 44, 66, l)
    def s():
        yield from me.stand(30); yield from me.go(38, speed=1.7); yield from me.go(38, run=True); yield from me.settle(4)
        yield from me.go(-76, 0, run=True)
        for d in ('down', 'left', 'up', 'right'): me.dir = d; yield from me.stand(8)
        yield from me.stand(14)
    return film(c, s())
def film(c, g):                                      # as long as its script runs
    end = []
    def whole(): yield from g; end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=300); c.sc._close(); return c.sc.frames[:end[0] if end else 300]
SCENES = dict(arms=arms, a_light=a_light, a_heavy=a_heavy, a_big=a_big, a_fight=a_fight, b_fight=b_fight, c_fight=c_fight, b_light=b_light, b_heavy=b_heavy, b_big=b_big, c_light=c_light, c_heavy=c_heavy, c_big=c_big); LEVELS = dict(a_big=(2,), a_fight=(3,), b_big=(2,), b_fight=(3,), c_big=(2,), c_fight=(3,))
