# sleeves_ribbon.py: the skin of a sleeve, laid on the net of sleeves_cloth.py: a flat narrow ribbon along the net's middle. it turns over where it
# doubles back (and once by itself), pinches there, shows its lining behind it; folds run along it, a pale selvage changes sides, the hem is slanting and split
from scene import *
from sleeves_cloth import *
WEAVE = {1: dict(outer='WWy', lining='bbn', hem='b', wide=6, long=27, swell=(1.6, 16)), 2: dict(outer='rrw', lining='bnn', hem='s', wide=6.6, long=33, swell=(2.2, 20)),
    3: dict(outer='nnk', lining='ppw', hem='y', wide=6, long=28, lift=.72, live=.7, specks='WyW', swell=(2.4, 19))}
SWEEP = {1: 'WWy', 2: 'Wii', 3: 'yip'}
def curve(P, k):                                    # catmull through the knots, k steps a knot
    n = len(P); u = np.linspace(0, n - 1, (n - 1) * k + 1); i = np.clip(np.floor(u).astype(int), 0, n - 2); t = (u - i)[:, None]; g = lambda j: P[np.clip(j, 0, n - 1)]; p0, p1, p2, p3 = g(i - 1), g(i), g(i + 1), g(i + 2)
    return .5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3)
class Ribbon(Sleeve):
    def __init__(s, level, side, hand, seed=1, **more):
        k = {**WEAVE[level], **more}; s.k = k; s.level = level
        super().__init__(Weave(k['outer'], k['lining'], '', k['wide'] * .7, k['wide'], k['long'], k.get('lift', 0), k.get('live', 0), k.get('specks', '')), side, hand, seed); s.o = np.ones(N); s.arc = {}; s.fat = 1.0; s.cline = []; s.ph = seed * 1.9; s.turned = None; s.roof = None; s.exact = None; s.air = None; s.slim = None; s.show = 1; s.calm_ = 1.0; s.h_ = np.array(hand, float)
    def step(s, hand, way=None, wind=0.0, steps=4):
        s.ph += .13 + min(.3, .05 * float(np.linalg.norm(np.array(hand) - s.h_))); s.h_ = np.array(hand, float); s.calm_ += ((1 - min(1, s.taut * 1.1)) - s.calm_) * .5; super().step(hand, way, wind, steps)
        if s.roof is not None and s.guide is None: z = s.P[:, :, 2]; s.P[:, :, 2] = np.where(z > s.roof, z + (s.roof - z) * .3, z)
        if s.guide is None: s.P[:, :, 0] += s.side * (.07 if s.air is None else .22) * np.linspace(0, 1, N)[:, None] * (s.P[:, :, 2] < 5 if s.air is None else 1)
        if s.guide is None and s.air is not None: u_ = np.linspace(0, 1, N)[:, None]; s.P[:, :, 2] += (s.air * u_ ** .7 + 3 * np.sin(u_ * 5 - s.t * .11 + s.seed) * u_ + 3 * (1 - u_) - s.P[:, :, 2]) * .10 * u_
        C = s.P[:, 1]; T = np.gradient(C, axis=0); T = T / np.maximum(1e-5, np.linalg.norm(T, axis=1, keepdims=True)); want = np.ones(N); now = 1; way = s.side
        for i in range(N):
            if T[i, 0] * way < -.4: way = -way; now = -now
            want[i] = now * s.show
        u = np.linspace(0, 1, N); want = np.where(np.abs(u - s.turned) < .13, -want, want) if s.turned is not None else want; s.o += (want - s.o) * .42; s.o[0] = 1; s.cline = (s.cline + [C.copy()])[-5:]
    def middle(s, C=None, k=None):
        C = s.P[:, 1] if C is None else C; L = np.linalg.norm(np.diff(C, axis=0), axis=1).max(); return curve(C, k or max(4, math.ceil(L * 2.4)))
    def draw(s, ox, oy):
        F = s.exact if s.exact is not None else s.middle(); n = len(F); q = np.linspace(0, 1, n); X, Y = F[:, 0] - ox, (F[:, 1] - oy) * TILT - F[:, 2]; w = s.k; run = lambda X, Y: np.concatenate(([0], np.cumsum(np.hypot(np.diff(X), np.diff(Y)))))
        way = run(X, Y); R_ = max(3, min(n // 3, round(6 * n / max(6, way[-1])))); ker = np.ones(2 * R_ + 1) / (2 * R_ + 1); sm = lambda a: np.convolve(np.concatenate((2 * a[0] - a[R_:0:-1], a, 2 * a[-1] - a[-2:-R_ - 2:-1])), ker, 'valid')
        tx, ty = np.gradient(sm(X)), np.gradient(sm(Y)); l = np.maximum(1e-4, np.hypot(tx, ty)); nx, ny = -ty / l, tx / l; amp, lam = w['swell']; g = way / lam * math.tau - s.ph; A = amp * s.calm_ * np.minimum(1, way / 12); X, Y = X + nx * A * np.sin(g), Y + ny * A * np.sin(g) * np.where(F[:, 2] < 1.5, .7, 1)
        way = run(X, Y); left = way[-1] - way; near = F[:, 1] + TILT * F[:, 2]; o = np.interp(q * (N - 1), np.arange(N), s.o); o = np.where(q < s.bare, 1, np.where(F[:, 1] > s.foe_y, 1.0, -1.0)) if s.over else o; o = np.sign(o + 1e-6) * np.clip(np.abs(o) * 1.5, .3, 1); H = w['wide'] / 2 * s.fat * np.minimum(1.12, .5 + way / 24) * (s.slim(q) if s.slim else 1); least = 1.25 if s.taut > .65 and s.guide is not None else 0
        lean = .55 * np.cos(g) * s.calm_                                # the width leans with the wave: the edges are one line laid twice, no hose
        ux, uy = tx / l, ty / l; px, dep, arc, zb = {}, {}, {}, {}; M = math.ceil(w['wide'] * 1.4); lev = s.level
        for i in range(n):
            face = o[i] > 0; T = w['outer'] if face else w['lining']; a_ = left[i]; slim = abs(o[i]) < .62
            for j in range(-M, M + 1):
                v = j / M; e = v * max(least, H[i] * abs(o[i])) * np.sign(o[i]); end = {1: 1.8 * (v + 1), 2: 1.2 * (v + 1) + 4.6 * max(0, 1 - abs(v - .1) * 1.5), 3: 1.4 * (v + 1)}[lev]
                if a_ < end: continue
                k = math.floor(X[i] + (nx[i] + ux[i] * lean[i]) * e + .5), math.floor(Y[i] + (ny[i] + uy[i] * lean[i]) * e + .5); z = near[i] + q[i] * .4
                if k in zb and zb[k] > z: continue
                p = math.cos(g[i] + v * 1.3 + .5); dark = p < -.62; c = T[2] if slim and not least or dark else T[1] if p < -.1 else T[0]
                if lev == 3 and v < -.74 and not slim: c = 'b' if face else 'i'
                if a_ < end + 1.1 and q[i] > .3: c = w['hem']
                elif w.get('specks') and face and not slim and noise1(int(way[i] / 1.6), int((v + 1) * 2.2), s.seed) < .02 + .10 * q[i]: c = w['specks'][(int(way[i]) + s.t // 9) % 3]
                zb[k] = z; px[k] = c; arc[k] = way[i]; dep[k] = F[i, 1] - oy
        for (x, y) in list(px):                     # where it lies over itself the lower layer gets the ink
            for d in N4:
                b = (x + d[0], y + d[1])
                if b in arc and abs(arc[b] - arc[x, y]) > 6 and zb[b] > zb[x, y]: px[x, y] = 'k'; break
        if lev == 1:                                # the stone tied into the corner
            x, y = px and max(px, key=lambda p: arc[p]) or (0, 0); d0 = dep.get((x, y), 0)
            for (a, b), t in {(0, 0): 'b', (1, 0): 'n', (0, 1): 'n', (1, 1): 'n', (0, -1): 'y'}.items(): px[x + a, y + b] = t; dep[x + a, y + b] = d0; arc[x + a, y + b] = way[-1]
        s.arc = {k: v / max(1, way[-1]) for k, v in arc.items()}; return px, dep
    def sheet(s, ox, oy, n=2, a=.5):               # the air it has gone through: one torn sheet behind the outer half of its way
        L = s.cline[-(n + 1):]; px = {}; tone = SWEEP[s.level]
        if len(L) < 2: return px
        K = max(6, math.ceil(np.linalg.norm(np.diff(L[-1], axis=0), axis=1).max() * 1.5)); Q = [curve(c, K)[round(a * (N - 1) * K):] for c in L][::-1]; far = max(float(np.linalg.norm(a_[-1] - b_[-1])) for a_, b_ in zip(Q, Q[1:]))
        if far < 5: return px
        m = len(Q[0]); st = max(3, min(90, math.ceil(max(float(np.linalg.norm(a_ - b_, axis=1).max()) for a_, b_ in zip(Q, Q[1:])) * 1.4)))
        for i in range(m):
            z = i / (m - 1); lane = soft(i * .5, s.t // 2, s.seed); end = (len(Q) - 1) * min(1, .15 + .95 * lane) * z ** .7
            for k in range((len(Q) - 1) * st):
                t = k / st
                if t > end: break
                j = int(t); p = Q[j][i] * (1 - (t - j)) + Q[j + 1][i] * (t - j); e = t / max(.01, end); px.setdefault((math.floor(p[0] - ox + .5), math.floor((p[1] - oy) * TILT - p[2] + .5)), tone[0] if e < .38 and z > .3 else tone[1] if e < .7 else tone[2])
        return px
if __name__ == '__main__':                          # the ribbon alone: hanging, flung, swung, falling at 1x and 5x
    from PIL import Image
    W, H = 74, 52; shots = []
    for lv in (1, 2, 3):
        row = []
        for kind in ('hang', 'walk', 'swing', 'flung', 'fall'):
            c = Stage(W, H); h = [16, 38, 15]; R = Ribbon(lv, 1, tuple(h), seed=2); S = []
            for t in range(66):
                if kind == 'walk': h[0] = 12 + max(0, t - 36) * 1.3; R.side = -1; R.step(h, wind=-.3)
                elif kind == 'swing': a = t * .33; h[:] = 34 + 7 * math.cos(a), 38 + 6 * math.sin(a), 20; R.side = 1; R.step(h)
                elif kind in ('flung', 'fall') and 40 <= t < (47 if kind == 'flung' else 45):
                    k = min(1, (t - 39) / 5); R.out = R.want = 46; e = (62, 38, 14); R.guide = lambda q: unroll([tuple(h), e], k, 11 * (1 - k * .5), R.width, ripple=2, t=t * .5); R.grip = .9; R.step(h)
                else: R.guide = None; R.want = R.w.long; R.step(h, wind=-.3)
                S.append((R.sheet(0, 38) if 40 <= t < 46 or kind == 'swing' else {}, R.draw(0, 38)[0]))
            for t in dict(hang=(65,), walk=(50, 60), swing=(50, 57), flung=(42, 44, 46), fall=(47, 50, 54))[kind]:
                c = Stage(W, H); c.each.append(lambda sc, _: (sc.put(Cell(ink(S[t][0]), True), 0, 38, shadow=False), sc.put(Cell(ink(S[t][1]), True), 0, 38, shadow=False, z=1))); row.append(c.film(iter(()), n=1)[0])
        shots.append(row)
    n = len(shots[0]); o = Image.new('RGB', (n * W, 3 * H)); [o.paste(f, (i * W, j * H)) for j, r in enumerate(shots) for i, f in enumerate(r)]
    big = Image.new('RGB', (6 * W * 4, 3 * H + 3 * 2 * H * 4), (20, 20, 26)); big.paste(o, (0, 0))
    for j, r in enumerate(shots):
        for i, f in enumerate(r): big.paste(f.resize((W * 4, H * 4), 0), (i % 6 * W * 4, 3 * H + (j * 2 + i // 6) * H * 4))
    big.save(os.path.join(ROOT, 'agent/scratch/fighter/sleeves/ribbon.png'))
