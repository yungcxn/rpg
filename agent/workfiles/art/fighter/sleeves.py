# sleeves.py: Long Sleeves. cloth far longer than his arms, a weight in the hem; it strikes only where it ends. a: The Crack, b: Folded In
from scene import *
from PIL import Image
import scene
from sleeves_cloth import *
WEAVE = {1: dict(outer='WWy', lining='suu', hem='stone', w0=6, w1=12, long=14), 2: dict(outer='rrw', lining='nnk', crease='wb', hem='brass', w0=6, w1=16, long=27),
    3: dict(outer='nnn', lining='ipp', crease='bw', hem='torn', w0=5, w1=11, long=27, lift=.92, live=1.0, specks='WyW')}
CUFF = {1: ('WWy', 'yyb'), 2: ('rrw', 'rww'), 3: ('nnn', 'nnn')}; RIM = {1: 'u', 2: 's', 3: 'y'}
class Cloth(Gear):                                  # on his forearms: the sleeve begins at the elbow and swallows the fist
    fistless = (True, True)
    def __init__(s, level): s.level = level; s.S = []
    def hand(s, at, ang, which, man):
        e = man.elbow[which]; a = math.radians(ang); u, v = math.cos(a), math.sin(a); d = math.dist(e, at); q = {}; b0 = max(1.5, d - 7); p = (e[0] + u * b0, e[1] + v * b0); bone(q, p, (at[0] + u, at[1] + v), 5, 7, CUFF[s.level][which])
        bone(q, (p[0] + v * 2.5, p[1] - u * 2.5), (p[0] - v * 2.5, p[1] + u * 2.5), 1.4, 1.4, RIM[s.level] if not which else 'u' if s.level < 3 else 'b'); return q
class Dancer(Him):
    """him with living sleeves. me.S: the sleeves, 0 near 1 far (level 3: 2 near 3 far float over them). me.throw(which, path, n), me.spin..;
    me.deep = (near, far) how far toward the view his hands are"""
    def __init__(s, c, x, y, level):
        super().__init__(c, x, y, level, Cloth(level)); s.deep = [3, -3]; s.S = []; m = s.man()
        for n in (0, 1) if level < 3 else (0, 1, 0, 1):
            w = Weave(**WEAVE[level]); hi = len(s.S) > 1
            if hi: w.live *= 1.3; w.long *= .95; w.rise = .042
            elif level == 3: w.lift = .86; w.live = .8; w.rise = .022
            s.S.append(Sleeve(w, (-1, 1)[n] * s.f, s.space(m.handat[n], n), seed=1 + len(s.S)))
        s.hot = {}; s.led = {}
        for _ in range(40): s.flow()
    def space(s, q, n): return np.array((s.x + s.f * q[0], s.y + s.deep[n], s.lift - q[1] + s.deep[n] * TILT))
    def flow(s):
        m = s.man()
        for j, S in enumerate(s.S): n = j % 2; s.lead(j, S, s.space(m.handat[n], n)); S.step(s.space(m.handat[n], n), None, wind=-.3)
    def lead(s, j, S, hand):
        q = s.led.get(j); S.guide = None; S.bare = 1 if not q else q.get('bare', 1); S.over = q is not None and 'bare' in q; s.hot[j] = False
        if not q: return
        t0 = q['t']; q['t'] += 1; n = q['n']; hold = q['hold']
        S.taut = q['taut']
        if t0 >= n + hold: del s.led[j]; S.O = S.P - (S.P - S.O) * .3; z = np.linspace(0, 1, N)[:, None]; S.O[:, :, 2] -= q.get('snap', 0) * np.sin(z * 7) * z; S.O[:, :, 0] += q.get('snap', 0) * .6 * s.f * z; S.want = S.w.long if q['home'] else S.want; return
        S.grip = q['grip'] if t0 < n else q['grip'] * .8 * (1 - (t0 - n) / max(1, hold)) + .1; S.guide = lambda k: q['fn'](hand, min(1, (t0 + k) / n)); s.hot[j] = t0 < n + 1 and q['hot']; S.want = S.out = (q['far'](hand) if callable(q['far']) else q['far']) or S.out
    def cast(s, j, end, n=4, high=11, via=None, hold=3, up=(0, 0, 1), how='hang', home=True, snap=.55, far=None):     # the whip: end (px ahead, depth, up) from his feet
        S = s.S[j]; e = (s.x + s.f * end[0], s.y + end[1], end[2]); v = via and (s.x + s.f * via[0], s.y + via[1], via[2]); S.side = 1 if end[0] * s.f > 0 else -1
        def fn(hand, k): p = [hand] + ([v] if v else []) + [e]; return unroll(p, EASE[how](k) if k < 1 else 1, high * (1 - k * .5), S.width, up=up, ripple=2.4, t=s.c.t * .5)
        h = s.space(s.man().handat[j % 2], j % 2); s.led[j] = dict(t=0, n=n, hold=hold, grip=.9, snap=snap, fn=fn, hot=True, wake=2, home=home, taut=1, far=lambda g: far or arclen([g] + ([v] if v else []) + [e]))
    def ring(s, j, ang, R0, bow=.9, hot=True):      # one frame of the wheel; call it every frame
        S = s.S[j]; S.side = 1 if math.cos(ang - bow * .5) > 0 else -1; s.led[j] = dict(t=0, n=1, hold=0, grip=.75, fn=lambda h, k: spun(h, ang, R0, bow, S.width), hot=hot, wake=3, home=True, taut=.5, far=R0 * 1.1)
    def wind(s, j, foe, turns, f0=0, f1=1, n=6, r=8, way=1, low=3, high=15, hold=400):      # round a foe, from f0 of its turns to f1
        S = s.S[j]; S.side = 1 if foe.x > s.x else -1; s.led[j] = q = dict(t=0, n=n, hold=hold, bare=1, grip=.92, hot=False, wake=2, home=True, taut=.5, far=None); w = S.width * .75
        def fn(h, k): f = f0 + (f1 - f0) * k; q['far'] = math.dist(h[:2], (foe.x, foe.y)) + turns * math.tau * r * f; G, q['bare'] = wound(h, (foe.x, foe.y), r, turns, f, w, low + foe.lift, high + foe.lift, way); return G
        q['fn'] = fn
    def tick(s): super().tick(); s.flow()
    def layers(s):
        back, front = {}, {}
        for j in sorted(range(len(s.S)), key=lambda j: s.S[j].P[:, 1, 1].mean()):
            S = s.S[j]; px, dep = S.draw(s.x, s.y); q_ = s.led.get(j, {'wake': 3}); w = S.wake(s.x, s.y, {1: 'Wyy', 2: 'Wyb', 3: 'ypn'}[s.level], seed=s.c.t, n=q_['wake']) if s.hot.get(j) else {}; a = {k: c for k, c in px.items() if dep[k] < 0}; b = {k: c for k, c in px.items() if dep[k] >= 0}
            if w: back.update({k: v for k, v in w.items() if k not in back})
            if a: q = ink(a); [q.pop(k, None) for k in list(q) if k in b]; back.update(q)
            if b: q = ink(b); [q.pop(k, None) for k in list(q) if k in a]; front.update(q)
        return back, front
    def draw(s, sc):
        if s.hidden: return
        g = set()
        for S in s.S:
            _, _, F = S.fine(); F = F[:round(len(F) * S.bare)]; X = np.floor(F[..., 0] - s.x + .5).astype(int); Y = np.floor((F[..., 1] - s.y) * TILT + 1.5).astype(int); g |= set(zip(X[F[..., 2] > 1.5].tolist(), Y[F[..., 2] > 1.5].tolist()))
        sc.flat(Cell({k: 'g' for k in g}), s.x, s.y); b, f = s.layers()
        if b: sc.put(Cell(b, True), s.x, s.y, shadow=False, z=-.5)
        super().draw(sc)
        if f: sc.put(Cell(f, True), s.x, s.y, shadow=False, z=.6)

    def stand_on(s, j, ang, r=8, turns=2.6):        # one frame of the turning column of cloth that carries him
        S = s.S[j]; S.side = 1; q = s.led[j] = dict(t=0, n=1, hold=0, grip=.9, hot=False, wake=2, home=True, taut=.35, far=lambda h: turns * math.tau * r * .9 + s.lift, fn=lambda h, k: column(h, (s.x, s.y), max(8, s.lift + 3), r, turns, ang, S.width * .8))
class Gale:                                         # the crack goes on without him: a torn blade of air, dark inside, that opens the turf under it
    def __init__(g, c, x, y, up, way=1, far=70, size=1.0, level=2, speed=6.5): g.c, g.x0, g.x, g.y, g.up, g.way, g.far, g.size, g.level, g.speed, g.t, g.gone, g.seed, g.met = c, x, x, y, up, way, far, size, level, speed, 0, False, random.randrange(99), []; c.each.append(g.draw)
    def draw(g, sc, t):
        if g.gone: return
        k = abs(g.x - g.x0) / g.far; g.t += 1; g.x += g.way * g.speed; H = 13 * g.size * min(1, .55 + g.t * .16) * (1 - max(0, k - .8) * 3); hot = {1: 'Wyb', 2: 'Wyb', 3: 'Wip'}[g.level]; px = {}
        if k >= 1.05: g.gone = True; return
        for v in range(-math.ceil(H), math.ceil(H) + 1):
            q = abs(v) / H
            if q >= 1: continue
            nose = 7 * g.size * (1 - q ** 2.2) - 6 * q ** 3 + (noise1(v // 2, g.t // 2, g.seed) - .5) * 2.2; w = (6.2 * g.size * (1 - q ** 1.6)) * (.75 + .5 * noise1(v // 3, 7, g.seed)) + .6; tail = (4 + 12 * noise1((v + 40) // 2, g.t // 2, g.seed + 1)) * (1 - q * .6) * min(1, g.t / 3)
            for u in range(math.floor(nose - w - tail), round(nose) + 1):
                d = nose - u; c_ = hot[0] if d < 1.7 else ('n' if g.level == 3 and noise1(u + 50, v + 50, g.seed) > .12 else 'W' if g.level == 3 else 'k') if d < w - 1 else hot[1] if d < w + .6 else (hot[1] if d < w + tail * .5 else hot[2]) if (v + g.t // 2) % 3 else None
                if c_: px[g.way * u, v] = c_
        rim = {p: v for p, v in px.items() if p[0] * g.way > -99}; sc.put(Cell(ink(rim), True), g.x, g.y + 2, lift=g.up, shadow=False, z=5); sc.flat(Cell({(a, b): 'g' for a in range(-9, 8) for b in (0, 1, 2)}), g.x, g.y)
        if g.t % 2: g.c.gouge(round(g.x), g.y + 1, 0 if g.t % 4 else 180, 9); g.c.burst('turf', g.x, g.y, 1, 3, 1.8, 180 if g.way > 0 else 0, 120, lift=1.6, shape='leaf', rest=20, glow=False)
def rip(c, x, y, up, ang=0, size=1.0, level=2, n=7):          # the crack: the air itself torn across the blow, dark inside, its rim in splinters
    t0 = c.t; seed = random.randrange(99); H = 11 * size; bits = [(random.choice((-1, 1)), random.uniform(-.9, .9), random.uniform(.6, 1.4), random.uniform(3, 7)) for _ in range(round(4 * size))]; hot = {1: 'Wyb', 2: 'Wso', 3: 'Wip'}[level]
    def d(sc, t):
        k = t - t0
        if k >= n: return
        L = H * (.75, 1.15, 1.2, 1.1, .95, .8, .6)[k]; W = (1.2, 3.8, 4.6, 4.2, 3.0, 1.6, .8)[k] * size ** .7; core = (0, .5, .66, .74, .7, .5, 0)[k]; px = {}
        def f(u, v):
            q = abs(v) / L
            if q >= 1: return
            z = (noise1(int((v + 40) / 3.4), 3, seed) - .5) * 3.4 * (1 - q); w = W * (1 - q) ** .75 * (.45 + 1.0 * noise1(int((v + 40) / 3.1), u > z, seed)) + .35; e = abs(u - z)
            if e > w: return
            if k > 3 and noise1(int(v / 2 + 40), u > z, seed + 5) < (k - 3) * .24: return
            return ('n' if level == 3 and noise1(int(u + 30), int(v + 40), seed) > .16 else 'W' if level == 3 else 'k') if e < w * core else hot[0] if k < 4 else hot[1]
        px = shape(f, ang, (L, W + 3))
        a = math.radians(ang)                       # what broke off its rim: shards, never sticks
        for s_, v, sp, l in bits if k else ():
            r = 4 * size ** .5 + k * sp * 2.6; u, w_ = s_ * r, v * H * .75 + v * r * .7; z = max(1, l * .75 * (1 - k / n)); cx, cy = math.cos(a) * u - math.sin(a) * w_, math.sin(a) * u + math.cos(a) * w_; g = math.atan2(cy, cx)
            for i in range(-round(z), round(z * 1.6) + 1):
                for j in range(-2, 3):
                    if abs(j) <= (1 - i / (z * 1.6 + .5)) * z * .42: px.setdefault((round(cx + math.cos(g) * i - math.sin(g) * j), round(cy + math.sin(g) * i + math.cos(g) * j)), hot[0] if k < 3 else hot[1] if k < 5 else hot[2])
        sc.put(Cell(ink(px) if k < 5 else px, True), x, y + 3, lift=up, shadow=False, z=6)
    c.each.append(d)

def twirl(c, foe, n=30, hot='Wyb'):                  # a foe set spinning on its feet like a top: it turns about, torn wind runs round it, the turf is ground up
    t0 = c.t; seed = random.randrange(99)
    def d(sc, t):
        k = t - t0
        if k >= n or foe.hidden: return
        foe.dir = 'left' if (k // 2) % 2 else 'right'; fade = 1 - k / n; px = {}, {}
        for l in range(4):
            a0 = k * .95 + l * 2.1; h = 2 + l * 4.4; r = 9.5 + 2.2 * math.sin(l * 1.4 + 1); m = int(26 * (.35 + .65 * fade))
            for i in range(m): a = a0 - i * .085; e = i / m; x, y = r * math.cos(a), r * math.sin(a) * .42 - h - i * .05; Q = px[math.sin(a) < 0]; c_ = hot[0] if e < .35 else hot[1] if e < .7 else hot[2]; Q[round(x), round(y)] = c_; e < .6 and Q.setdefault((round(x), round(y) + 1), c_)
        sc.put(Cell(px[1], True), foe.x, foe.y, lift=foe.lift, shadow=False, z=-.4); sc.put(Cell(px[0], True), foe.x, foe.y, lift=foe.lift, shadow=False, z=.4)
        if k % 3 == 0: c.burst('turf', foe.x, foe.y, 1, 2, 1.6, lift=1.2, shape='leaf', rest=20, glow=False); c.dust(foe.x, foe.y, 5, random.choice((-1, 1)))
    c.each.insert(0, d)
