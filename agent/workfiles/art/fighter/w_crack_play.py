# w_crack_play.py: what the clips of Cracked Air share: glass bits that fly, land and stay (Bits), a crack that runs (Run), the cracks that
# hang in the air and join (Net), a foe held still, a foe that falls apart (Fall), a figure's view through a shard
from w_crack_glass import *
from types import SimpleNamespace as NS
def wait(n):
    for _ in range(n): yield
def on(c, g, back=False): (c.back if back else c.front).append(g)
def along(L, t):                                     # (frame, value, how it gets there) .. -> the value now
    for (t0, a, _), (t1, b, how) in zip(L, L[1:]):
        if t < t1: k = max(0, (t - t0) / (t1 - t0)); return a + (b - a) * EASE[how](k)
    return L[-1][1]
def far(snap, o, f=CLEAR): return f[rolled(snap, *o)]
def moved(q, x, y, k=1): return [(x + u * k, y + v * k) for u, v in q]
def part(q, k):                                      # the first k of a line's points, the last one on its way
    L = [math.dist(a, b) for a, b in zip(q, q[1:])]; n = sum(L) * max(0, min(1, k)); out = [q[0]]
    for a, b, l in zip(q, q[1:], L):
        if n <= 0: break
        f = min(1, n / l); out.append((a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f)); n -= l
    return out
def freeze(f): f.grip = True; f.way = None; f.flash = 0; q = f.cell(); f.cell = lambda: q        # it stands as it stood
def thaw(f): f.grip = None; f.__dict__.pop('cell', None)
class Bits:
    """splinters in two sizes: they fly off the blow, turn, catch the light, land and stay (stay: how many of a spray lie to the end)"""
    def __init__(s, c, seed=3): s.c, s.b, s.lie, s.r = c, [], [], random.Random(seed); on(c, s.fly); on(c, s.rest, True)
    def spray(s, x, y, gy, n=9, way=0, wide=90, power=2.6, up=1.2, stay=.4, big=.35, deep=7, life=(9, 16)):    # x, y on the screen, gy the ground under it
        for i in range(n):
            g = math.radians(way + (i / max(1, n - 1) - .5) * wide + s.r.uniform(-8, 8)); v = power * s.r.uniform(.4, 1.2); g_ = gy + s.r.uniform(-deep, deep); s.b.append([x, g_, max(1, g_ - y), math.cos(g) * v, up * s.r.uniform(.4, 1.5) - math.sin(g) * v * .7, s.r.uniform(2.6, 4.4) if s.r.random() < big else s.r.uniform(1.2, 2.2), s.r.uniform(0, 3), s.r.uniform(-.5, .5), s.r.random() < stay, 0])
    def fly(s, a, t):
        L = []
        for q in s.b:
            q[0] += q[3]; q[2] += q[4]; q[4] -= .3; q[3] *= .97; q[6] += q[7]; q[9] += 1
            if q[2] <= 0: s.lie.append([q[0], q[1], q[5] * .85, s.r.uniform(-.4, .4), 999 if q[8] else s.r.randint(6, 26), s.r.randrange(90)])
            else: L.append(q)
        s.b = L; splinters(a, s.c, [(q[0], q[1] - q[2], q[5], q[6]) for q in L])
    def rest(s, a, t):
        for q in s.lie: q[4] -= 1; q[2] *= .82 if q[4] < 5 else 1
        s.lie = [q for q in s.lie if q[4] > 0 and 1 < q[0] < W - 2 and 1 < q[1] < H - 2]; splinters(a, s.c, [q[:4] for q in s.lie])
        for x, y, l, g, n, ph in s.lie:
            if (t + ph) % 90 < 3 and l > 1.6: spot(a, s.c, x, y - 1, 2)
def star_hit(a, c, x, y, k, size=1.0, seed=1, turn=.4):      # glass's own hit burst: long uneven needles, white, then their dark side, then broken off
    if not 0 <= k < 5: return
    r = random.Random(seed); n = 7; R = (13, 19, 22, 23, 24)[k] * size; root = (0, 0, 6, 12, 17)[k] * size; hub = (4.5, 3.5, 2, .8, .5)[k] * size
    for i in range(n):
        A = (i + r.uniform(-.3, .3)) / n * TAU + turn; l = r.choice((.5, .75, 1, 1.15)) * R
        if l <= root: continue
        o, s = math.cos(A), math.sin(A) * .85; p = [(x + o * root - s * hub * .6, y + s * root + o * hub * .6), (x + o * l, y + s * l), (x + o * root + s * hub * .6, y + s * root - o * hub * .6)]; M = inside(p, XX, YY); e = (rolled(M, 1, 0) | rolled(M, 0, 1) | rolled(M, -1, 0) | rolled(M, 0, -1)) & ~M; a[e] = NUM['n']; a[M] = NUM['W' if k < 3 else 'y']; c.lit |= M | e
class Net:
    """a: the cracks that hang where his fist stopped. add(x, y): one more, joined to the last by a seam. it runs out in 3 frames, the pieces jump out of
    place in the next 5; shake(n) when somebody is cut by it; k of each: 0 to 1 how far its pieces are shifted; gone: when it is shut or broken"""
    def __init__(s, c): s.c, s.q, s.shut = c, [], None; on(c, s.draw)
    def add(s, x, y, size=1.0, seed=1, turn=0, n=5, hole_=5.5):
        r = random.Random(seed); G = [(g + turn + r.uniform(-12, 12), r.uniform(.74, 1.2) * 28 * size) for g in range(-150, 210, 360 // n)]; q = NS(x=x, y=y, t=s.c.t, r=r, seed=seed, G=G, B=Broken(rayed(x, y, G, .95, seed, (seed % n,)), seed + 3, reach=13), hole=hole_ * size, hit=-99, join=None); q.B.face = [(1, 0, 2, 0, 0, 1, 0, 2)[(i + seed) % 8] for i in range(len(q.B.q))]
        if s.q: p = s.q[-1]; q.join = jag(p.x, p.y, x, y, .3, seed, 9)
        s.q.append(q); return q
    def near(s, x, y, dx=11, dy=14): return next((q for q in s.q if abs(q.x - x) < dx and abs(q.y - y) < dy), None)
    def draw(s, a, t):
        z = 1 if s.shut is None else max(0, 1 - (t - s.shut) / 14)
        if z <= 0: s.q = []; s.shut = None
        for q in s.q:
            k = t - q.t
            if k > 1: q.B.draw(a, s.c, (ease((k - 1) / 5) + .5 * math.exp(-max(0, t - q.hit) / 3) * math.sin((t - q.hit) * 2.4) * (t >= q.hit)) * z, t, alive=range(max(1, round(len(q.B.q) * min(1, (k - 1) / 3)))) if z == 1 else [i for i in range(len(q.B.q)) if (i * 5 % 7) / 7 < z])
        for q in s.q:
            k = t - q.t
            if q.join: seam(a, s.c, part(q.join, (k + 1) / 3 * z))
            rays(a, s.c, q.x, q.y, [(g, l * 1.22 * min(1, (k + 1) / 3) * z) for g, l in q.G]); hole(a, s.c, q.x, q.y, q.hole * (.5 + .5 * z) * (1.5 if k < 2 else 1), t, q.seed, 6)
            if k < 5: star_hit(a, s.c, q.x, q.y, k, .8, q.seed)
class Fall:
    """a foe that was cut and now knows it: L = its lines (degrees, x, y from its feet); the parts hang for a beat, slide along the cut and drop, each lands and lies"""
    def __init__(s, c, f, L, seed=1, beat=0, push=1.0, lie=999, way=0):
        s.c, s.t0, s.x, s.y, s.lie = c, c.t, f.x, f.y, lie; r = random.Random(seed); f.hidden = True; up = f.lift; s.p = []
        for px, X, Y in pieces(f, L): z = max(v for _, v in px); s.p.append(NS(px=px, x=f.x + X, g=f.y + r.uniform(-4, 5), up=up - Y - z, vx=(math.copysign(1, X or 1) * r.uniform(.5, 1.2) + way) * push, vu=(.6 + max(0, -Y - 6) * .09) * push, a=0, va=r.uniform(-7, 7) * push, wait=beat, end=0, high=-Y > 8))
        on(c, s.draw)
    def draw(s, a, t):
        for q in sorted(s.p, key=lambda q: q.g):
            if q.wait > 0: q.wait -= 1
            elif q.up > 0: q.x += q.vx; q.up += q.vu; q.vu -= .36; q.a += q.va
            if q.up <= 0 and not q.end: q.up = 0; q.end = t; q.a = round(q.a / 90) * 90 if abs(q.a) > 50 else q.a * .3; s.c.thud(q.x, q.g, .35, False)
            if q.end and t - q.end > s.lie: n = t - q.end - s.lie; q.px = {k: v for k, v in q.px.items() if hash_(k[0], k[1], 7) > n / 10}
            if len(q.px) > 3: blit(a, s.c, q.px, q.x, q.g - q.up, q.a, shade=q.up < 12)
def noise3(i): return hash_(i, 7, 3)
def him(c, x, level, y=GY, seed=2): me = Lad(c, x, y, level, Glass(level)); me.gear.c = c; me.bits = Bits(c, seed); return me
def blow(me, pre, n, pose, go, limb, fn=None, hold=3, smear='f', gust=1.2):        # drawn back n frames, 2 to strike, fn(x, y) of the fist on the frame it lands, held
    yield from me.play(Key(P[pre] if isinstance(pre, str) else pre, n, how='both')); me.gust = (-gust, .3); yield from me.play(Key(P[pose] if isinstance(pose, str) else pose, 2, go, 'snap', smear=smear))
    if fn: fn(*(me.foot(limb) if smear in 'NF' else me.hand(limb)))
    yield from me.keep(hold)
class Burst:
    """pieces of the picture blown out: polys as they stood; each flies its way, turns edge on, gets small and falls; where they were night looks through and shuts"""
    def __init__(s, c, polys, x, y, way=1, power=3.2, n=22, dark=12, gy=GY, seed=2, faces=(CLEAR, SKY, CLEAR, SHADE), snap=None, up=1.2):
        s.c, s.q, s.t0, s.n, s.dark, s.snap, s.at = c, [q for q in polys if len(q) > 2], c.t, n, dark, snap, (x, y); r = random.Random(seed); s.v = []; s.f = [r.choice(faces) for _ in s.q]
        for q in s.q: X, Y = centre(q); d = math.hypot(X - x, Y - y) + 6; s.v.append(((X - x) / d * power * .8 + way * power * r.uniform(.4, 1), (Y - y) / d * power * .7 - r.uniform(.2, up), r.uniform(-.13, .13), r.uniform(.1, .22), r.uniform(0, 1)))
        on(c, s.draw)
    def draw(s, a, t):
        k = t - s.t0
        if s.snap is None: s.snap = a.copy()
        if k >= s.n: s.c.front.remove(s.draw); return
        if s.dark and k < s.dark:
            z = 1 - (k / s.dark) ** 2; M = np.zeros((H, W), bool)
            for q in s.q: M |= inside([(s.at[0] + (u - s.at[0]) * (.4 + .6 * z), s.at[1] + (v - s.at[1]) * z) for u, v in q], XX, YY)
            night(a, M, t, s.c.lit); e = (rolled(M, 1, 0) | rolled(M, 0, 1) | rolled(M, -1, 0) | rolled(M, 0, -1)) & ~M; a[e] = NUM['W']; s.c.lit |= e
        for q, (vx, vy, w, fl, ph), f in zip(s.q, s.v, s.f): u = k * (1 - .012 * k); z = max(0, 1 - (k / s.n) ** 1.6); shard(a, s.c, q, s.snap, vx * u, vy * u + .09 * k * k, w * k, .3 + .7 * z, max(.22, abs(math.cos(k * fl + ph * .3))), f, 1, (k * 3) % 30 - 10) if z > .12 else None
def stuck(a, c, L, sky, base, t):                    # great shards that stand in the turf, night in them and who fell in: (foe or None, x, y, w, h, slant, up: how far above the ground it still is)
    for q, x, y, w, h, s, up in sorted(L, key=lambda e: e[2]):
        if up > 90: continue
        y_ = y - up; p = [(x - w * .5, y_ + 4), (x - w * .75 + s * h, y_ - h * .62), (x + w * (.35 if s < 0 else -.45) + s * h, y_ - h), (x + w * .6 + s * h * .8, y_ - h * (.8 if s < 0 else .55)), (x + w * .55, y_ + 4)]; v = sky.copy()
        if q:
            for (i, j), k in q.items():
                X, Y = round(x + i + s * 14), round(y_ + j - h * .22)
                if 0 <= X < W and 0 <= Y < H and k != '.': v[Y, X] = NUM['b' if k == 'k' else k]
        m = ((XX - x) / w) ** 2 + ((YY - y - 2) / 3.4) ** 2 < 1 - min(.6, up / 110); a[m & (a == NUM['l'])] = NUM['g']; shard(a, c, p, a, deep=2, band=None, see=v)
        if up <= 0:
            for i in range(-w - 4, w + 5): Y = y + (i * i * 7 % 3); X = int(np.clip(x + i, 0, W - 1)); a[Y + 4:Y + 9, X] = base[Y + 4:Y + 9, X]; a[Y + 1:Y + 9, X] = np.where(base[Y + 1:Y + 9, X] == NUM['k'], NUM['l'], base[Y + 1:Y + 9, X]); a[Y:Y + 2, X] = (NUM['wng'[i % 3]], NUM['g']) if abs(i) <= w * .75 else a[Y:Y + 2, X]
