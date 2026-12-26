# sleeves.py: Long Sleeves. cloth far longer than his arms, a weight in the hem; it strikes only where it ends. a: The Crack, b: Folded In
from scene import *
from PIL import Image
import scene
from sleeves_cloth import *
WEAVE = {1: dict(outer='WWy', lining='ybn', crease='yb', hem='stone', w0=6, w1=12, long=14), 2: dict(outer='rrw', lining='nnk', crease='wb', hem='brass', w0=6, w1=16, long=27),
    3: dict(outer='nnn', lining='ppn', crease='bn', hem='torn', w0=5, w1=9, long=27, lift=.92, live=1.0, specks='WyW')}
CUFF = {1: ('WWy', 'yyb'), 2: ('rrw', 'rww'), 3: ('nnn', 'nnn')}; RIM = {1: 'u', 2: 's', 3: 'y'}
SHAPE['thread'] = ((0, 0), (1, 0), (2, 1)); SHAPE['drop'] = ((0, 0), (1, 0), (1, 1))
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
            if hi: w.live *= 1.3; w.long *= .95; w.rise = .052
            elif level == 3: w.lift = .86; w.live = .8; w.rise = .022
            s.S.append(Sleeve(w, (-1, 1)[n] * s.f, s.space(m.handat[n], n), seed=1 + len(s.S)))
        s.hot = {}; s.led = {}
        for _ in range(40): s.flow()
    def space(s, q, n): return np.array((s.x + s.f * q[0], s.y + s.deep[n], s.lift - q[1] + s.deep[n] * TILT))
    def flow(s):
        m = s.man()
        for j, S in enumerate(s.S): n = j % 2; H = s.space(m.handat[n], n) - (0, 7 if j > 1 else 0, 0); s.lead(j, S, H); S.step(H, None, wind=-.3); s.shed(S)
    def shed(s, S):                                 # what comes off a quick hem: threads of linen, sparks of the brass, stars
        if not S.old: return
        p, q = S.P[-1], S.old[-1][-1]; v = p[1] - q[1]; f = float(np.linalg.norm(v)); i = random.choice((0, 1, 2)); y = s.y + (p[i, 1] - s.y) * TILT; low = p[i, 2] < 2
        if f < (3.5, 3.5, 2.2)[s.level - 1] or random.random() > min(.22, f * .02): return
        k = {1: dict(ramp='WWyy', shape='thread', g=.05, life=26, sway=.5), 2: dict(ramp='Wsoou', shape='drop', g=.2, life=16, streak=0), 3: dict(ramp='WWyip', shape='drop', g=.015, life=34, sway=.4)}[s.level]; s.c.bit(p[i, 0], y, max(1, p[i, 2]), v[0] * .22, v[1] * .1, v[2] * .15 + .5, k.pop('g'), k.pop('life'), k.pop('ramp'), drag=.93, **k)
        if low and s.level == 2: s.c.burst('spark', p[i, 0], y, 1, 2, 1.4, lift=1, life=10)
    def lead(s, j, S, hand):
        q = s.led.get(j); S.guide = None; S.bare = 1 if not q else q.get('bare', 1); S.over = q is not None and 'bare' in q; s.hot[j] = False
        if not q: return
        t0 = q['t']; q['t'] += 1; n = q['n']; hold = q['hold']
        S.taut = q['taut']
        q['held'] = max(0, t0 - n) / max(1, hold)
        if t0 >= n + hold: del s.led[j]; S.right(); S.O = S.P - (S.P - S.O) * .3; z = np.linspace(0, 1, N)[:, None]; S.O[:, :, 2] -= q.get('snap', 0) * np.sin(z * 7) * z; S.O[:, :, 0] += q.get('snap', 0) * .6 * s.f * z; S.want = S.w.long if q['home'] else S.want; return
        S.grip = q['grip'] if t0 < n else q['grip'] * .8 * (1 - (t0 - n) / max(1, hold)) + .1; S.guide = lambda k: q['fn'](hand, min(1, (t0 + k) / n)); s.hot[j] = t0 < n + 1 and q['hot']; S.want = S.out = (q['far'](hand) if callable(q['far']) else q['far']) or S.out
    def cast(s, j, end, n=4, high=11, via=None, hold=3, up=(0, 0, 1), how='hang', home=True, snap=.55, far=None, twist=.26):     # the whip: end (px ahead, depth, up) from his feet
        S = s.S[j]; S.right(); S.flip = -1 if twist else 1; e = (s.x + s.f * end[0], s.y + end[1], end[2]); v = via and (s.x + s.f * via[0], s.y + via[1], via[2]); S.side = 1 if end[0] * s.f > 0 else -1
        def fn(hand, k): p = [hand] + ([v] if v else []) + [e]; return unroll(p, EASE[how](k) if k < 1 else 1, high * (1 - k * .5), S.width, up=up, ripple=2.0, t=s.c.t * .5, twist=twist and twist - (twist + .14) * min(1, s.led[j]['held'] * 1.3))
        h = s.space(s.man().handat[j % 2], j % 2); s.led[j] = dict(t=0, n=n, hold=hold, grip=.9, snap=snap, held=0, fn=fn, hot=True, wake=2, home=home, taut=1, far=lambda g: far or arclen([g] + ([v] if v else []) + [e]))
    def ring(s, j, ang, R0, bow=.9, hot=True):      # one frame of the wheel; call it every frame
        S = s.S[j]; S.right(); S.side = 1 if math.cos(ang - bow * .5) > 0 else -1; s.led[j] = dict(t=0, n=1, hold=0, grip=.75, fn=lambda h, k: spun(h, ang, R0, bow, S.width), hot=hot, wake=3, home=True, taut=.5, far=R0 * 1.1)
    def wind(s, j, foe, turns, f0=0, f1=1, n=6, r=8, way=1, low=3, high=15, hold=400):      # round a foe, from f0 of its turns to f1
        S = s.S[j]; S.right(); S.side = 1 if foe.x > s.x else -1; s.led[j] = q = dict(t=0, n=n, hold=hold, bare=1, grip=.92, hot=False, wake=2, home=True, taut=.5, far=None); w = S.width * .75
        S.foe = foe
        def fn(h, k): f = f0 + (f1 - f0) * k; F = (foe.x, s.y + (foe.y - s.y) / TILT); q['far'] = math.dist(h[:2], F) + turns * math.tau * r * f; G, q['bare'] = wound(h, F, r, turns, f, w, low + foe.lift, high + foe.lift, way); return G
        q['fn'] = fn
    def tick(s): super().tick(); s.flow()
    def layers(s):                                  # [(px, on whose ground, over it)]: what is behind him, before him, behind and round a foe
        out = {}
        for j in sorted(range(len(s.S)), key=lambda j: s.S[j].P[:, 1, 1].mean()):
            S = s.S[j]; px, dep = S.draw(s.x, s.y); q_ = s.led.get(j, {'wake': 3}); w = S.wake(s.x, s.y, {1: 'Wyy', 2: 'Wyb', 3: 'ypn'}[s.level], seed=s.c.t, n=q_['wake']) if s.hot.get(j) else {}; P_ = {}
            for k, v in px.items():
                if S.over and S.arc.get(k, 0) > S.bare + .02: fy = S.foe.y; key = fy, dep[k] >= (fy - s.y) / TILT
                else: key = s.y, dep[k] >= 0
                P_.setdefault(key, {})[k] = v
            if w: B = out.setdefault((s.y, False), {}); B.update({k: v for k, v in w.items() if k not in B})
            for key, a in P_.items(): out.setdefault(key, {}).update({k: v for k, v in ink(a).items() if k not in px or k in a})
        return out
    def draw(s, sc):
        if s.hidden: return
        g = set()
        for S in s.S:
            _, _, F = S.fine(); F = F[:round(len(F) * S.bare)]; X = np.floor(F[..., 0] - s.x + .5).astype(int); Y = np.floor((F[..., 1] - s.y) * TILT + 1.5).astype(int); g |= set(zip(X[F[..., 2] > 1.5].tolist(), Y[F[..., 2] > 1.5].tolist()))
        sc.flat(Cell({k: 'g' for k in g}), s.x, s.y)
        for (y, over), px in s.layers().items(): sc.put(Cell(px, True), s.x, y, lift=y - s.y, shadow=False, z=.62 if over else -.5)
        super().draw(sc)
    def stand_on(s, j, ang, r=13, turns=1.75):        # one frame of the turning column of cloth that carries him
        S = s.S[j]; S.side = 1; q = s.led[j] = dict(t=0, n=1, hold=0, grip=.9, hot=False, wake=2, home=True, taut=.35, far=lambda h: turns * math.tau * r * .78 + s.lift * .6, fn=lambda h, k: column(h, (s.x, s.y), max(8, s.lift + 3), r, turns, ang, np.full(N, 6.4)))
class Gale:                                         # the crack goes on without him: a torn blade of air, dark inside, that opens the turf under it
    def __init__(g, c, x, y, up, way=1, far=70, size=1.0, level=2, speed=6.5): g.c, g.x0, g.x, g.y, g.up, g.way, g.far, g.size, g.level, g.speed, g.t, g.gone, g.seed, g.met = c, x, x, y, up, way, far, size, level, speed, 0, False, random.randrange(99), []; c.each.append(g.draw)
    def draw(g, sc, t):
        if g.gone: return
        k = abs(g.x - g.x0) / g.far; g.t += 1; g.x += g.way * g.speed; H = 13 * g.size * min(1, .55 + g.t * .16) * (1 - max(0, k - .8) * 3); hot = {1: 'Wyb', 2: 'Wyb', 3: 'Wip'}[g.level]; px = {}
        if k >= 1.05: g.gone = True; return
        for v in range(-math.ceil(H), math.ceil(H) + 1):
            q = abs(v) / H
            if q >= 1: continue
            r = lambda s_, z: noise1((v + 40) // s_, z, g.seed); nose = 9 * g.size * (1 - q ** 2) - 8 * q ** 2.4 + (r(4, g.t // 2) - .5) * 3.4; w = 8 * g.size * (1 - q ** 1.7) * (.7 + .6 * r(3, 7)) + .8; tail = (r(2, 40 + g.t // 2) - .62) * 34 * (1 - q * .6) * min(1, g.t / 3) if r(2, 40 + g.t // 2) > .62 else 1
            for u in range(math.floor(nose - w - tail), round(nose) + 1):
                d = nose - u; px[g.way * u, v] = hot[0] if d < 2.2 else ('W' if g.level == 3 and noise1(u + 50, v + 50, g.seed) < .1 else 'n' if g.level == 3 else 'k') if d < w - 1 else hot[1] if d < w + tail * .5 else hot[2]
        rim = {p: v for p, v in px.items() if p[0] * g.way > -99}; sc.put(Cell(ink(rim), True), g.x, g.y + 2, lift=g.up, shadow=False, z=5); sc.flat(Cell({(a, b): 'g' for a in range(-9, 8) for b in (0, 1, 2)}), g.x, g.y)
        g.c.floor(Cell({(a, b): 'w' if b == 0 or noise1(a + round(g.x), b, g.seed) > .6 else 'g' for a in range(-3, 4) for b in (-1, 0, 1) if noise1(a + round(g.x), b + 9, g.seed) > (.2 if b == 0 else .5)}), g.x, g.y + 1); g.c.burst('turf', g.x, g.y, 1, 3, 1.8, 180 if g.way > 0 else 0, 120, lift=1.6, shape='leaf', rest=20, glow=False)
def rip(c, x, y, up, ang=0, size=1.0, level=2, n=7):          # the crack: the air itself torn across the blow, dark inside, its rim in splinters
    size *= (.75, 1, 1.25)[level - 1]; t0 = c.t; seed = random.randrange(99); H = 11 * size; bits = [(random.choice((-1, 1)), random.uniform(-.9, .9), random.uniform(.6, 1.4), random.uniform(3, 5.5)) for _ in range(round(5 * size))]; hot = {1: 'Wyb', 2: 'Wso', 3: 'Wip'}[level]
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
            return ('n' if level == 3 and noise1(int(u + 30), int(v + 40), seed) > .07 else 'W' if level == 3 else 'k') if e < w * core else hot[1] if k > 3 or (u > z and e > w - 1.1 and k) else hot[0]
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
        for l in range(3):
            a0 = k * .95 + l * 2.5; h = 1 + l * 6; r = 9.5 + 2.2 * math.sin(l * 1.4 + 1); m = int(34 * (.35 + .65 * fade))
            for i in range(m): a = a0 - i * .085; e = i / m; x, y = r * math.cos(a), r * math.sin(a) * .42 - h - i * .05; Q = px[math.sin(a) < 0]; c_ = hot[0] if e < .35 else hot[1] if e < .7 else hot[2]; Q[round(x), round(y)] = c_; [Q.setdefault((round(x), round(y) + o), c_) for o in ((1, 2) if e < .45 else (1,) if e < .8 else ())]
        sc.put(Cell(px[1], True), foe.x, foe.y, lift=foe.lift, shadow=False, z=-.4); sc.put(Cell(ink(px[0]), True), foe.x, foe.y, lift=foe.lift, shadow=False, z=.4)
        if k % 3 == 0: c.burst('turf', foe.x, foe.y, 1, 2, 1.6, lift=1.2, shape='leaf', rest=20, glow=False); c.dust(foe.x, foe.y, 5, random.choice((-1, 1)))
    c.each.insert(0, d)
