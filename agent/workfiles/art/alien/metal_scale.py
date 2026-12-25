# metal_scale.py: the Shoal's metal over the scenes of shard.py: hundreds of scales that lie on him and fly as fish swim. rows of overlapping scales, a light that runs
# over them; they stand up as it strikes and lie down again from the tip back; loose, each is a sickle that flashes as it turns over. wear(level) puts it on
import inspect, math, random
import shard, scene, body_scale
from scene import Cell, EASE, soft, noise2, P, Key, curve, lerp, ink
from shard import SL, SW, SHAPES
def way(level, at, ang, tg, big, lag):               # the tongue's middle line and half widths: f(k) -> x, y, along, over, under
    L, bow, off, _, pf = tg; L *= SL[level - 1] * big; w = SW[level - 1] * big ** .8; bow *= SL[level - 1] * big; a = math.radians(ang + off); u, v = math.cos(a), math.sin(a)
    def f(k):
        z = bow * 4 * k * (1 - k) + lag * k * k; d = (bow * 4 * (1 - 2 * k) + 2 * lag * k) / max(1, L); m = math.hypot(1, d); p, s = pf[max(0, min(40, int(k * 40)))]
        return at[0] + u * L * k - v * z, at[1] + v * L * k + u * z, ((u - v * d) / m, (v + u * d) / m), p * w, s * w
    return L, f
def lit(px, q): return px.get((q[0], q[1] - 1), 'k') == 'k' or px.get((q[0] - 1, q[1]), 'k') == 'k'
def marks(px):                                       # its eyes, teeth, claws: small bright spots, they stay what they are in every metal
    return {q for q, c in px.items() if c in 'We' and sum(px.get((q[0] + a, q[1] + b), 'k') in 'We' for a in (-1, 0, 1) for b in (-1, 0, 1)) < 7}
def line(px, q): return px[q] == 'k' and sum(px.get((q[0] + a, q[1] + b), '.') == 'k' for a in (-1, 0, 1) for b in (-1, 0, 1)) < 7      # a drawn line of it, no black plane
def rim(px, q): return any((q[0] + a, q[1] + b) not in px for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))
LUM = {c: .3 * r + .59 * g + .11 * b for c, (r, g, b, *_) in shard.stage.BACK.items()} if not isinstance(next(iter(shard.stage.BACK)), tuple) else {q: .3 * c[0] + .59 * c[1] + .11 * c[2] for c, q in shard.stage.BACK.items()}
_shed, _spray = shard.Metal.shed, shard.Metal.spray
_studs = shard.EXTRA['ogre']
def studs(m, at, ang, L, f):                         # the club's spikes sit on its head at every size it is held
    k = L / (28 * SL[m.level - 1])
    if k > .95: return _studs(m, at, ang, L, f)
    w = SW[m.level - 1] * k ** .8; out = {}
    for r, z in ((.66, -7), (.88, -6.6), (.72, 6.2), (1.0, 0)):
        for j in range(-2, 3): q = shard.on(at, ang, L * r + (j if not z else 0), z * w * .9 + (j if z > 0 else -j if z < 0 else 0)); out[round(q[0]), round(q[1])] = shard.oil('W' if j > 1 else 'l' if j > 0 else 'g', r * 40, m.level)
    return ink(out)
_scrap = shard.Mob.scrap
def scrap(s, way=1):                                 # a big one that breaks falls away from him and behind him, never into his lap
    n = len(s.c.pieces); _scrap(s, way)
    if not s.big: return
    me = s.c.me; a = 1 if s.x > me.x else -1
    for i, p in enumerate(s.c.pieces[n:]): p.vx = a * (1.9 + .55 * (i % 5)); p.vy = -.55 + .1 * (i % 3); p.y = min(p.y, me.y) - 4; p.rest = 12; p.z = -1; p.bounce = 0
shard.Mob.scrap = scrap
D = body_scale.D
KIND = 'scale'; HOMES = ('leaf', 'quick', 'one', 'fan', 'crown', 'arch')
ST = dict(hot=False, since=99, name=None, small=False)      # it strikes; frames since it did; whose shape; held small
def mine(): return shard.WHO == KIND
def fish(px, x, y, ang, l=5.0, turn=0.0, w=1.35, tone=None):
    """one loose scale: a sickle, its point ahead (ang, degrees, y down); turn, radians, how far it has turned over: broad and green, edge on and white, its dark side"""
    a = math.radians(ang); u, v = math.cos(a), math.sin(a); c = math.cos(turn); h = w * abs(c); n = round(l * 2)
    for i in range(n + 1):
        k = i / n; s = (k - .5) * l; g = h * math.sin(math.pi * min(1, .22 + k * .85)) ** .8; bow = -1.1 * math.sin(math.pi * k) * (l > 4)
        q = -g
        while q <= g + .01:
            X, Y = math.floor(x + u * s - v * (q + bow) + .5), math.floor(y + v * s + u * (q + bow) + .5)
            px[X, Y] = tone or ('W' if h < .5 or k > .84 and c > 0 else ('y' if q <= 0 and k > .3 else 'b') if c > 0 else ('b' if q <= 0 else 'n')); q += .5
PITCH = 4.6
def plates(M, t, hot=False, light=(46, .8)):
    """M: px -> its place along the rows. rows of plates, dark navy, their points blue on the lit side; one wave of light runs over them, green only inside, just behind it"""
    out = {}; R = [q // PITCH for q in M.values()] or [0]; run = math.floor((t * light[1]) % light[0] / PITCH) - 1 + min(R)
    for (x, y), q in M.items():
        r = q // PITCH; a = q / PITCH - r; d = run - r; up = (x, y - 1) not in M or (x - 1, y) not in M and (x, y - 2) not in M; dark = (x, y + 1) not in M or (x, y + 2) not in M or (x + 1, y) not in M
        if a < .22 and not (d == 0 and up): out[x, y] = 'k' if d else 'n'; continue
        i = 1 + (a > .7 and not dark) + (up and not dark); i += (d == 0) * 2 + (d == 1 or d == -1) + hot; i -= dark and i > 1
        out[x, y] = 'g' if d in (1, 2) and i == 2 - (d == 2) and not dark and not up and a < .7 else 'knbyW'[min(4, i)]
    return out
def slim(F, g):
    def f(k): x, y, d, p, s = F(k); return x, y, d, p * g, s * g
    return f
def tongue(level, at, ang, tg, t, big=1.0, loose=0.0, live=1.0, f=1, crease=0, edge=True, style=None, lag=0):
    L, F = way(level, at, ang, tg, big, lag)
    if L < 4: return {}
    if ST['name'] in HOMES: F = slim(F, (.9, .72, .5)[level - 1])      # his own blade is as lean as he is
    hot, home = ST['hot'], ST['name'] in HOMES and not ST['small']; end = .6 if home and not hot and L > 12 else 1; M = {}; n = math.ceil(L * end * 2); swim = {}
    for i in range(n + 1):
        k = min(1, i / max(1, L * 2)); x, y, (u, v), p, s = F(k); nx, ny = -v, u
        if end < 1 and k > .45: g = 1 - (k - .45) / .3; p *= g; s *= g
        q = -p
        while q <= s: M[math.floor(x + nx * q + .5), math.floor(y + ny * q + .5)] = k * L - 1.6 * (q / max(1.5, p, s)) ** 2 + 2; q += .5
    px = plates(M, t, hot); up = 1 if hot else max(0, 1 - ST['since'] / 9) if ST['since'] < 9 else 0; barbs = {}; m = max(2, round(L * end / 6))
    if up:                                           # their points along both edges, up on the blow, down again from the tip back
        for side in (-1, 1):
            for i in range(m):
                k = (.14 + .84 * i / m + (.4 / m if side > 0 else 0)) * end; x, y, (u, v), p, s = F(k); e = p if side < 0 else s; l = 1.7 + (1.5 + .75 * level) * up; nx, ny = -v * side, u * side; dx, dy = (nx + u * .75) / 1.25, (ny + v * .75) / 1.25
                for j in range(round((l + .8) * 2) + 1):
                    q = j / 2 - .8; h = 1.5 * (1 - max(0, q) / (l + .3)); a, b = x + nx * e * .9 + dx * q, y + ny * e * .9 + dy * q; z = -h
                    while z <= h: barbs[math.floor(a + u * z + .5), math.floor(b + v * z + .5)] = 'W' if q > l * .55 else 'y' if q > l * .3 else 'b'; z += .5
    px = {**barbs, **px}
    if end < 1:                                      # what he holds with nothing learnt: rooted in his palm, its end a small school that never holds still
        m = 2 + 2 * level
        for i in range(m): q = (i / m + t * .021) % 1; k = .46 + .4 * q; x, y, (u, v), p, s = F(min(1, k)); o = (max(1.6, (p + s) * .62) * (1 - .5 * q)) * math.sin(i * 2.4 + t * .05); a = math.degrees(math.atan2(v, u)) + 16 * math.cos(i * 2.4 + t * .05); over = max(0, k - 1) * L; fish(swim, x + u * over - v * o, y + v * over + u * o, a, 4.4 if q < .7 else 3.2, i * 1.3 + t * .13)
    return ink({**px, **swim}) if edge else {**px, **swim}
def cast(px, level, t=0, seams=True, up=0.0):        # a mob in scales: its own lines, eyes and teeth stay drawn, every plane of it is rows of them, lit by what it was and by the light that climbs it
    if not px: return {}
    out = {}; M = marks(px); ys = [y for _, y in px]; y1 = max(ys); LU = LUM; Lm = sorted(LU.get(v, 60) for v in px.values() if v != 'k'); lo, hi = (Lm[len(Lm) // 4], Lm[len(Lm) * 3 // 5]) if Lm else (0, 0); big = len(px) > 420; W, S = (4, 4) if big else (3, 3)
    for (x, y), v in px.items():
        if (x, y) in M: out[x, y] = 'W'; continue
        if v == 'k': out[x, y] = 'k' if rim(px, (x, y)) or line(px, (x, y)) else 'n'; continue
        P = 4 if big else 3; r = (y1 - y) // P; e = (y1 - y) % P; c = (x + (r % 2) * P) % (2 * P); l = LU.get(v, 60); d = math.floor((t * .8 % 44) / P) - r; top = lit(px, (x, y)); bright = l >= hi and l > lo; gap = c == 0 and not e == P - 1 or e == 0 and c % (2 * P - 1)
        i = (0 if gap else 1 + bright + (top or e == P - 1 and l > lo)) + (d == 0) * 2 + (d == 1); out[x, y] = 'g' if d in (1, 2) and i == 2 and not top else 'knbyW'[max(1 if big or bright else 0, min(4, i))]
    return {**stand(px, level, t, up), **out} if up else out
def stand(px, level, t, k=1.0, far=1.0):             # all scales along its outline up at once
    O = set(px); xs = [x for x, _ in O]; ys = [y for _, y in O]; cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2; out = {}; was = None
    for q in sorted((q for q in O if any((q[0] + a, q[1] + b) not in O for a, b in ((1, 0), (-1, 0), (0, -1)))), key=lambda q: math.atan2(q[1] - cy, q[0] - cx)):
        if was and math.dist(q, was) < 3.6 or q[1] > max(ys) - 2: continue
        was = q; nx = sum(a for a in (-2, -1, 1, 2) for b in (-2, -1, 0, 1, 2) if (q[0] + a, q[1] + b) not in O); ny = sum(b for b in (-2, -1, 1, 2) for a in (-2, -1, 0, 1, 2) if (q[0] + a, q[1] + b) not in O) - 4; m = math.hypot(nx, ny) or 1; l = (2.2 + .6 * level) * k * far; nx /= m; ny /= m
        for j in range(round(l * 2) + 1):
            r = j / 2; h = 1.3 * (1 - r / (l + .4))
            for z in (-h, 0, h): out[round(q[0] + nx * r - ny * z), round(q[1] + ny * r + nx * z)] = 'W' if r > l * .6 else 'b' if z > 0 else 'y'
    return ink(out)
def oil(c, s, lv): return dict(k='n', g='b', l='y', W='W').get(c, c) if c in 'kglW' else c
def oiled(px, lv, t=0): return {(x, y): 'W' if c == 'l' and (x * .7 + y - t) % 26 < 3 else {'k': 'n', 'g': 'b', 'l': 'y'}.get(c, c) for (x, y), c in px.items()}
# ---- what it sheds: a scale that tumbles, flashing; it lies a moment in the grass, then swims home
class Mote:
    def __init__(s, lv, x, y, up, vx, vy, vu, z=2): s.lv, s.x, s.y, s.up, s.vx, s.vy, s.vu, s.z = lv, x, y, up, vx, vy, vu, z; s.t = 0; s.seed = random.randrange(99); s.down = 0; s.life = 90; s.a = s.seed * 11.0; s.v = 0
    def step(s, me):
        s.t += 1; s.z = -12 if abs(s.x - me.x) < 22 else 2
        if s.down:
            s.down += 1; go = 3 + s.seed % 5
            if s.down > go: tx, ty = me.x - 2 * me.f, me.y; d = math.dist((s.x, s.y), (tx, ty)); s.v = min(5.5, s.v + .45); w = math.sin(s.t * .5 + s.seed) * 1.2; ux, uy = (tx - s.x) / max(1, d), (ty - s.y) / max(1, d); ox, oy = s.x, s.y; s.x += ux * s.v - uy * w; s.y += uy * s.v * .8 + ux * w * .4; s.up += (12 - s.up) * .12; s.a = math.degrees(math.atan2(s.y - oy, s.x - ox)); s.life = s.t if d < 8 else s.life
            return
        s.x += s.vx + math.sin(s.t * .45 + s.seed) * .45; s.y += s.vy; s.up += s.vu; s.vx *= .92; s.vy *= .92; s.vu = max(-1.1, s.vu - .2); s.a = math.degrees(math.atan2(-s.vu, s.vx or .01))
        if s.up <= 0: s.up = 0; s.down = 1
    def draw(s, sc):
        px = {}; lies = s.down and s.up <= .5
        if lies: px = {(0, 0): 'b', (1, 0): 'W' if (s.t + s.seed) % 9 < 2 else 'y', (2, 0): 'b', (1, 1): 'n'}
        else: fish(px, 0, 0, s.a, 3.6 + (s.lv > 1) * .8, s.t * .42 + s.seed, 1.2)
        sc.put(Cell(ink(px), True), s.x, s.y + 1, lift=s.up, shadow=False, z=s.z)
# ---- its way through the air: a school in a bow, one body at its head, then row on row, then single ones that trail
def draw(s, sc, t):
    for m in s.motes: m.draw(sc)
    W = s.way
    if len(W) < 2 or not any(q[5] for q in W[1:]): return
    me = s.c.me; px = {}; head = {}; n = len(W); was = None; f = 1; S = []
    for i in range(1, n):
        if not W[i][5]: continue
        A, B = W[i - 1], W[i]; st = max(2, round(max(math.radians(abs(B[2] - A[2])) * B[3] / .8, math.hypot(B[0] - A[0], B[1] - A[1]) / 1.5)))
        for j in range(st): q = (j + 1) / st; S.append((*(lerp(A[k], B[k], q) for k in range(4)), (n - i - q) / 5, B[2] - A[2], B[0] - A[0], B[1] - A[1]))
    for x, y, a, L, age, da, dx, dy in S:
        if age >= 1: continue
        r_ = math.radians(a); u, v = math.cos(r_), math.sin(r_); f = 1 if da >= 0 else -1; tx, ty = -v * L * math.radians(da) + dx, u * L * math.radians(da) + dy; go = math.degrees(math.atan2(ty, tx)) if abs(tx) + abs(ty) > .5 else a
        if age < .13 and abs(da) > 4:                # its head: one bright crescent
            r = L * .66
            while r <= L * 1.03: k = (r / L - .66) / .37; X, Y = round(x + u * r), round(y + v * r); (age < .13 * (.35 + .65 * math.sin(math.pi * min(1, k * 1.05)))) and head.__setitem__((X, Y), 'W' if k > .3 else 'y'); r += .5
        b = math.floor((math.radians(a) * L + x + y * .5) / 4.2)
        if b == was: continue
        was = b
        for j in range(2, 8):
            k = j / 7.5; e = noise2(b, j, 3); r = L * (k + .12)
            if r < 7 or e < age * 1.15 - .05 + (1 - k) * .42: continue
            fish(px, x + u * r - tx * .1 * age, y + v * r - ty * .1 * age, go + (e - .5) * 34 - f * 8, (6.4 - 3 * age) * (1 if s.level > 1 else .9), e * 9 + t * .3 * (age > .3), 1.6 - .5 * age)
    px = {**ink(px), **ink(head)}
    if px: sc.put(Cell({(x - round(me.x), y): c for (x, y), c in px.items() if y <= 1 + 5 * soft(x, 0, 4)}, True), me.x, me.y, shadow=False, z=.3)
# ---- where it bites: the scales stand out of the wound as one crown of blades, then every blade is a school that bursts apart and curls away
def splash(c, x, y, up, way=0, size=1.0, wide=200, n=None, z=3):
    c.wounds = [w for w in getattr(c, 'wounds', []) if c.t - w[0] < 3]; near_ = sum(abs(w[1] - x) < 12 for w in c.wounds); c.wounds.append((c.t, x))
    if near_: return
    lv = c.metal.level; t0 = c.t; R = random.Random(t0 + round(x)); n = n or (5, 6, 7)[lv - 1]; T = [(way + ((i + .5) / n - .5) * wide + R.uniform(-7, 7), R.uniform(.7, 1.1) * (12, 14, 16)[lv - 1] * size, R.random()) for i in range(n)]; N = 11
    def d(sc, t):
        q = t - t0; k = q / N; px = {}
        if k > 1: return
        if q < 4:
            for i, (a, l, r) in enumerate(T): b = D.blade((0, 0), -a, max(3, l * (.72, 1, 1.05, .8)[q]), (4.2, 4, 3.2, 2.2)[q] * size ** .5, 'W', .35 * (1 if i % 2 else -1)); px.update(ink({w: 'W' if q < 1 else 'y' if v == 'g' and q < 2 else 'b' if v == 'g' else v for w, v in b.items()}))
        if q > 1:
            u = (q - 1) / (N - 1); e = 1 - (1 - u) ** 2.4
            for i, (a, l, r) in enumerate(T):
                for j in range(3):
                    if u > .62 + .13 * j: continue
                    s = 1 if (i + j) % 2 else -1; w = math.radians(a + s * (10 * j + 46 * e * (.5 + r))); m = l * (.45 + (.95 - .2 * j) * e); fish(px, math.cos(w) * m, math.sin(w) * m + 4 * u * u, math.degrees(w) + s * 58 * e, (6 - 2.8 * u) * min(1.15, size ** .3), r * 7 + q * .8 + j, 1.7 - .7 * u)
        sc.put(Cell(body_scale.clear_at(ink(px), c.me, x - c.me.x, y + 1 - up - c.me.y), True), x, y + 1, lift=up, shadow=False, z=z)
    c.each.append(d); c.metal.spray(x, y, up, way, round((2, 3, 5)[lv - 1] * size), 2.2 * size ** .5, wide * .6)
def scar(c, x, y, l=12, f=1, life=38):               # the turf is combed: every blade laid the same way in rows; a few scales are left lying, glint, and are gone home
    lv = c.metal.level; t0 = c.t; sd = random.randrange(99); R = random.Random(sd); lies = [(round(R.uniform(-.7, .7) * l), R.randint(-3, 3), R.randrange(14)) for _ in range(1 + lv // 2)]; w = round(l * .85)
    def d(sc, t):
        k = (t - t0) / life
        if k >= 1: return
        px = {}
        for a in range(-w, w + 1):
            for b in range(-4, 5):
                e = math.hypot(a / w, b / 4.4) + (soft(a * .8, b * 2, sd) - .5) * .5
                if e < 1 - k * k * .9: r = (b * 3 - a * f + round(1.4 * math.sin(a * .3 + sd))) % 9; px.update({(a, b): 'g'} if r < 3 else {(a, b): 'n'} if r == 3 and k < .4 and e < .7 else {})
        for a, b, s in lies:
            if k < .55: px.update({(a, b): 'y', (a + 1, b): 'W' if (t + s) % 13 < 3 else 'y', (a, b + 1): 'n', (a + 1, b + 1): 'n'})
        sc.flat(Cell(px, True), x, y)
    c.each.append(d); c.burst('turf', x, y, 1, 4 + l // 4, 1.6, 180 if f < 0 else 0, 120, lift=1.6, shape='leaf', rest=16, glow=False)
# ---- light held: how it learns. the shoal streams off his arm, settles on it row by row from its feet up, shivers, slides off it as one, and swims home
def learn(c, me, m, f, quick=True):
    keys = shard.keys; keys.press('light', 1); n0, n2, n3 = (3, 9, 12) if quick else (6, 13, 16); shiver = 2 if quick else 5; way_, f.way = f.way, None; f.stunned = 60; f.vx = f.vy = 0; gap = abs(f.x - me.x); want = min(gap + 10, 44 + 14 * f.big); side = 1 if me.x < f.x else -1; G = shard.G
    cell0 = shard.cellof(f.kind).px; h0 = max(1, -min(y for _, y in cell0)); wide = max(abs(x) for x, _ in cell0) * .8; t0 = c.t; st = dict(k=0.0, on=1.0, go=0); aim = max(-52, min(4, math.degrees(math.atan2(f.y - h0 * .6 - me.y + 14, gap - 16))))
    def stream(sc, t):                               # out of his palm in a bow, round it, each to its place in the row that is being laid
        if not st['go']: return
        px = {}; h = me.hand(); a = (me.x + me.f * h[0], h[1] - me.lift); N = 13 + 3 * m.level; top = f.y - me.y - st['k'] * h0
        for i in range(N):
            q = (i / N + (t - t0) * .075) % 1; born = (t - t0 - st['go']) * .13
            if q > born or q < (1 - st['on']) * 1.3: continue
            s = 1 if i % 3 else -1; far_ = f.x - side * wide * (.2 + .8 * noise2(i, 3)) * s; W = curve([a, ((a[0] + f.x) / 2, min(a[1], top) - 6 - 7 * (i % 3)), (far_, top - 2)], 9); j = max(1, min(len(W) - 2, round(q * (len(W) - 1)))); b, d_ = W[j - 1], W[j + 1]; fish(px, W[j][0] - me.x, W[j][1] + (i % 5 - 2) * 2.2 * math.sin(math.pi * q), math.degrees(math.atan2(d_[1] - b[1], d_[0] - b[0])), 5.5, i * 1.1 + t * .3, 1.5)
        dy = max(me.y, f.y) + 2 - me.y; px = body_scale.clear(ink(px), me); sc.put(Cell({(x, y - round(dy)): v for (x, y), v in px.items()}, True), me.x, me.y + dy, shadow=False, z=3) if px else None
    c.each.append(stream); yield from me.play(Key(P(sink=3, lean=-.12, near=(8, -17), head=(-2, 1), hang=G(-16)), n0, (gap - want) * .5, 'both', ang=-60)); m.hide = True; me.stream = [(2, -27, 0), (10, -22, 0), (16, -15, 1)] if m.level == 3 else None; st['go'] = c.t - t0 + 0 or 1; REACH = ((-5, 0), (6, 0)); R_ = P(sink=2, lean=.18, near=(19, -15), far=(16, -10), head=(3, -1), feet=REACH, hang=G(22)); yield from me.play(Key(R_, 3, (gap - want) * .5, 'reach', ang=aim)); f.shake = 1
    def skin(s):
        o, s.over = s.over, []; px = s.cell().px; s.over = o; ys = [y for _, y in px]; y1 = max(ys); h = max(1, y1 - min(ys)); full = cast(px, m.level, t0 * 0 + c.t); k = st['k'] * (h + 5); out = {}
        for (x, y), v in full.items():
            d = k - ((y1 - y) // 3 * 3 + 2.4 * noise2((x + ((y1 - y) // 3 % 2)) // 3, (y1 - y) // 3))
            if d > 0: out[x, y] = 'k' if v == 'k' else 'W' if d < 2.5 else 'y' if d < 5 else v
        return {**stand(px, m.level, c.t, 1, 1.1), **out} if st.get('up') else out
    f.over.append(skin)
    for i in range(n2): st['k'] = EASE['line']((i + 1) / n2); st['on'] = min(1, (n2 - i) / 5); f.stunned = 24; yield from me.play(Key(P(sink=2 + i % 2 * .6, lean=.18, near=(19, -15 + (i % 4 > 1)), far=(16, -10), head=(3, -1 + i % 2 * .5), feet=REACH, hang=G(22)), 1))
    c.each.remove(stream); keys.stage(1); c.jolt = 2
    for i in range(shiver): st['up'] = i < 2; f.shake = 1; yield from me.play(Key(P(sink=3, lean=.14, near=(17, -16), far=(15, -11), head=(3, -1), feet=REACH, hang=G(-20)), 1))
    f.over.remove(skin); f.shake = 0; f.flash = 1; x0, y0 = f.x, f.y; t1 = c.t; n = n3; to = [0, 0]; raw = {(x * (f.f if f.f < 0 else 1), y): v for (x, y), v in shard.cellof(f.kind).px.items()}; scar(c, x0 - side * 9, y0 + 2, 11, -side, 40)
    cells = {}; [cells.setdefault((x // 4, y // 3), []).append((x, y)) for x, y in raw]; order = sorted(cells, key=lambda q: -q[1] * 3 * 0 + q[0] * 4 * side + q[1] * 1.5); y_ = min(y for _, y in raw)
    def double(sc, t):
        k = (t - t1) / n
        if k >= 1: return
        out = {}; Q = cast(raw, m.level, t * 1.6, True, 1.0 if k < .12 else 0); off = 20 if f.big else 15; Y = y0 + 1 - me.y; row = lambda y: off * EASE['out'](max(0, min(1, k * 3 - .55 * (1 - y / y_)))) ; k2 = max(0, (k - .46) / .54)      # it slips off him head first, its feet last
        if k2 <= 0: out = {(round(x0 - side * row(y) + x - me.x), round(Y + y)): v for (x, y), v in Q.items()}
        else:
            hx, hy = to[0] - me.x, to[1]; loose = {}
            for j, q in enumerate(order):
                u = (k2 * 1.75 - j / len(order) * .85) / .8
                if u <= 0: out.update({(round(x0 - side * off + x - me.x), round(Y + y)): Q[x, y] for x, y in cells[q]}); continue
                if u >= 1 or len(cells[q]) < 4: continue
                u = u ** 1.35; cx, cy = x0 - side * off + q[0] * 4 + 2 - me.x, Y + q[1] * 3 + 1; b = 10 * math.sin(math.pi * u) * (1 if j % 3 else -.4); X = lambda u: lerp(cx, hx, u); Yy = lambda u: lerp(cy, hy, u) - 11 * math.sin(math.pi * u) * (1 if j % 3 else -.3); fish(loose, X(u), Yy(u), math.degrees(math.atan2(Yy(u + .05) - Yy(u), X(u + .05) - X(u))), 5.6, j * 1.3 + t * .4, 1.6)
            out.update(ink(loose))
        sc.put(Cell(body_scale.clear(out, me), True), me.x, me.y + 1, shadow=False, z=2)
    c.each.append(double); p0, a0 = me.p, me.ang
    for i in range(n):
        h = me.hand(); to[:] = [me.x + me.f * h[0], h[1]]; yield from me.play(Key(p0.mix(P(sink=1, lean=-.1 * min(1, i / 6), near=(14, -14), hang=G(-10 if i < n // 2 else -20)), min(1, (i + 1) / 4)), 1, -.4, 'line', ang=lerp(a0, -34, min(1, (i + 1) / 3)))); f.stunned = 6
        if i == n - 5: m.know = ([q for q in m.know if q != f.kind] + [f.kind])[-m.level:]; m.now = SHAPES[f.kind]; m.big = .3; m.to(f.kind, 6, 1.0); m.hide = False; me.stream = None
    keys.let('light'); f.way = way_
# ---- the shell he rolls in: he curls up as a scaled beast does, plates in rows round him, their points out behind the way he turns, claws and tail left outside
def shell(c, me, m, R, st):
    def ball(sc, t):
        if not st['on']: return
        k = min(1, st['k']); a0 = st['a']; far = {}; px = {}; f = me.f
        if k >= 1:
            for i in (1, 2, 4, 5): w = i / 6 * math.tau + a0; D_ = own_limb([(math.cos(w) * (R - 1), math.sin(w) * (R - 1) - R, 2.6), (math.cos(w + .22) * (R + 4.5), math.sin(w + .22) * (R + 4.5) - R, 2), (math.cos(w + .1) * (R + 8), math.sin(w + .1) * (R + 8) - R, 1)]); far.update(D_); far[round(math.cos(w + .1) * (R + 8)), round(math.sin(w + .1) * (R + 8) - R)] = 'W'
            far = ink(far)
            for i in (0, 3): w = i / 6 * math.tau + a0; far.update(small(m, 'crab', (math.cos(w) * (R - 1), math.sin(w) * (R - 1) - R), math.degrees(w), .5))
        n = 13
        for x in range(-24, 25):
            for y in range(-24, 25):
                r = math.hypot(x, y); w = math.atan2(y, x)
                if (math.degrees(math.atan2(y, x * f)) - 180) % 360 > 360 * k + 2 or r > R + 3: continue
                ring = int((R + 1.5 - r) / 4.3); b = ((w - a0) / math.tau * (n - 2 * ring) + ring * .5) % 1; a = ((R + 1.5 - r) / 4.3) % 1      # rings of plates; each runs to a point against the way he turns
                tip = R - .3 + (2.6 if ring == 0 or r > R else 0) * (1 - (b * 1.0 if f > 0 else 1 - b)) ** 1.3 - .4
                if r > tip: continue
                l = (x * .55 + y * .85) / R; edge = b < .13 or a < .2 and ring > 0; hot = (math.degrees(w) + t * 14 + r * 5) % 180 < 13
                px[x, y] = 'k' if r < 2.2 or edge and l > -.3 else 'n' if edge else 'W' if hot and l < .3 else ('y' if a < .62 else 'b') if l < -.42 else ('b' if a < .5 else 'n') if l < .2 else 'n' if a < .7 or l < .5 else 'k'
        px = {(x, y - round(R)): v for (x, y), v in px.items()}; sc.flat(Cell({(x, y): 'g' for x in range(-15, 16) for y in range(-2, 4) if (x / 13) ** 2 + ((y - .5) / 2.8) ** 2 <= 1}), me.x, me.y); sc.put(Cell(body_scale.clear_at({**far, **ink(px)}, me, 0, -me.lift), True), me.x, me.y, lift=me.lift, shadow=False, z=3)
    return ball
def own_limb(pts): return D.limb(pts, 'nk', True)
_cone = shard.cone
def cone(c, me, m, S_=1.0, far=58):                  # the blast: the whole school shot out of the horn's mouth at once, one white wedge, then hundreds, then they scatter
    if not mine(): return _cone(c, me, m, S_, far)
    t0 = c.t; h = me.hand(); m.lag = m.lagv = 0; x, y, up = me.x + me.f * (h[0] + m.len() - 1), me.y + 1, -h[1]; f = me.f; R = random.Random(t0); A = [(R.uniform(-1, 1), R.uniform(.25, 1.12), R.random()) for _ in range(round(72 * S_))]; L = far * S_ ** .5
    def d(sc, t):
        k = t - t0
        if k > 12: return
        px = {}
        if k < 3:                                    # one torn white wedge, its rim already scales
            a0, a1 = (0, 2, 20)[k], (30, 50, L * .9)[k]
            for a in range(int(a0), int(a1)):
                w = (3.5 + a * .33) * max(0, min(1, (a1 - a + 9 * (soft(a * .3, k, t0 % 89) - .6)) / 7)) ** .6 * min(1, (a - a0 + 3) / 6)
                for b in range(-round(w) - 1, round(w) + 2):
                    if a > a1 - 11 * soft(b * 1.3, k * 5, t0 % 83): continue
                    e = abs(b) / max(1, w) + (soft(a * .55 - k * 4, b * 1.5, t0 % 97) - .5) * .7
                    if e < (1, .9, .55)[k]: px[a * f, b] = 'W' if e < (.62, .42, .2)[k] else 'y' if e < (.8, .62, .36)[k] else 'b'
        if k > 0:
            for a, v, r in A:
                g = EASE['out'](min(1, k / 9)) * v; q = a * (.36 + .5 * max(0, k - 5) / 7); X = L * g * 1.12; Y = X * q
                if k / 12 > .55 + .45 * r: continue
                fish(px, X * f, Y, math.degrees(math.atan2(q + a * .12 * max(0, k - 4), f)), 7 - k * .3, r * 9 + max(0, k - 3) * .6, 1.7)
        sc.put(Cell(ink(px), True), x, y, lift=up, shadow=False, z=5)
    c.each.append(d); m.spray(x + 14 * f, y, up, 0 if f > 0 else 180, 9, 4.5, 50); c.jolt = 6; [c.burst('turf', x + (14 + 13 * i) * f, y + (i % 3 - 1) * (4 + 2 * i), 1, 3, 2.4, 0 if f > 0 else 180, 50, lift=1.4, shape='leaf', rest=16, glow=False) for i in range(4)]
# ---- the hooks of shard.py
def tongue_(level, at, ang, tg, t, *a, **k): return tongue(level, at, ang, tg, t, *a, **k)
# ---- the shapes he holds: each the one mark its mob is known by, few closed parts in rows of plates; places along the hand's line and across it (over is minus), px at level 2
def poly(*pts, base=(0, 0), to=0, tone=None): return dict(pts=pts, base=base, to=math.radians(to), tone=tone)
def inside(P, x, y):
    o = False
    for (a, b), (c, d) in zip(P, P[1:] + P[:1]):
        if (b > y) != (d > y) and x < (c - a) * (y - b) / (d - b) + a: o = not o
    return o
def build(parts, at, ang, k, t, hot=False, dots=()):
    a = math.radians(ang); u, v = math.cos(a), math.sin(a); fl = -1 if u < -.05 else 1; out = {}; put = lambda p, q: (at[0] + k * (p * u - q * fl * v), at[1] + k * (p * v + q * fl * u))
    for g in parts:
        C = [put(*p) for p in g['pts']]; xs, ys = [x for x, _ in C], [y for _, y in C]; M = {}; cu, cv = math.cos(g['to']), math.sin(g['to'])
        for X in range(math.floor(min(xs)), math.ceil(max(xs)) + 1):
            for Y in range(math.floor(min(ys)), math.ceil(max(ys)) + 1):
                if inside(C, X + .01, Y + .01): dx, dy = (X - at[0]) / k, (Y - at[1]) / k; p, q = dx * u + dy * v, (-dx * v + dy * u) * fl; M[X, Y] = ((p - g['base'][0]) * cu + (q - g['base'][1]) * cv) * k
        q_ = {q: g['tone'] for q in M} if g['tone'] else plates(M, t, hot); out.update(q_ if g.get('bare') else ink(q_))
    for p, q, c in dots: x, y = put(p, q); out[round(x), round(y)] = c
    return out
SIZE = (.88, 1, 1.12)
def calm(ang, k, more=0): return ang * k + more if math.cos(math.radians(ang)) > -.05 else 180 - ((180 - ang + 180) % 360 - 180) * k - more      # it turns less than the hand does
def f_cobra(m, at, ang, k, t, hot):                  # hood spread wide, a low head before it, the fang
    return build([poly((0, -2), (7, -3), (12, -9.5), (18, -11.5), (24, -8), (27, -3), (27, 3), (24, 8), (18, 11.5), (12, 9.5), (7, 3), (0, 2)), poly((25, 1), (30, 3.5), (35, 6.5), (33, 9), (27, 7), (23, 4), tone='b'), poly((23, -4), (28, -6.5), (33, -5.5), (39, -2), (39, 1), (30, 1.5), (24, 3), base=(22, 0))], at, ang, k, t, hot,
        [(36, 2 + j / 2, 'W') for j in range(6)] + [(37, 2, 'W'), (31, 1.5, 'r'), (32, 2.5, 'r'), (33, 2.5, 'r'), (30, -3, 's'), (31, -3, 's'), (17, -5.5, 'y'), (18, -5.5, 'y'), (17, 5.5, 'y'), (18, 5.5, 'y')])
def f_grazer(m, at, ang, k, t, hot):                 # a short low row of blades on one bar; every other one runs to and fro
    r = 2 * math.sin(m.c.t * (1.5 if m.busy else .2)); B = []
    for i in range(4): x = 7 + 7.6 * i + (r if i % 2 else 0); B += [poly((x - 2.4, 1), (x - 1.6, -6), (x + 2, -10), (x + 6.5, -13), (x + 4.4, -7), (x + 3.4, 1), tone='n'), poly((x - 1.6, -1), (x - .8, -6), (x + 2.2, -9.4), (x + 5.4, -12), (x + 2, -7), (x + .6, -1), tone='Wy'[i % 2 if not hot else 0])]
    B = [g for i in range(0, 8, 2) for g in (B[i], dict(B[i + 1], bare=True))]
    return build([*B, poly((0, -1.6), (32, -1.6), (35, 0), (32, 2.6), (0, 2.6))], at, calm(ang, .5, 8), k, t, hot)
HOUND = """
......k.....k...........
.....kbk...kbk..........
.....kynk.kybk..........
.....kynkkkynk..........
....kkynnynnnkk.........
...kynnnnnnnnnnkk.......
..kynbnnnnssnnnnnkkkk...
.kynbnnnnnsknnnnnnnnnkk.
kynbnnnbnnnnnnnnnnnnnkkk
kbnnbnnnbnnnnnnnnnnnnnkk
kynnnbnnnkkkWkkWkkWkkWk.
knbnnnbnnnkrrrrrrrrk....
kbnnbnnnbnnnkWkkWkkk....
.knnnbnnnbnnbbbbbbk.....
..kknnbnnnnnkkkkkk......
....kknnkkkk............""".strip().split('\n')
def f_collie(m, at, ang, k, t, hot):                 # a hound's head: two ears up, a long snout, teeth, a ruff of scales; it never turns over
    fl = 1 if math.cos(math.radians(ang)) >= -.05 else -1; run = t * .8 % 46 - 6; up = {'n': 'b', 'b': 'y', 'y': 'W'}; g = {}; dx, dy = 2 * math.cos(math.radians(ang)), 4 * math.sin(math.radians(ang))
    for y, r in enumerate(HOUND):
        for x, c in enumerate(r):
            if c != '.': X = max(x, 0); d = X + y * .4 - run; g[X, y - 10] = up.get(c, c) if 0 <= d < 4 or hot else 'g' if c == 'b' and -5 <= d < 0 else c
    if k > .8 or k < .3: return {(round(at[0] + dx + fl * x), round(at[1] + dy + y)): c for (x, y), c in g.items()}
    return ink({(round(at[0] + dx + fl * x * .8), round(at[1] + dy + y * .8)): c for (x, y), c in g.items()})
def f_pigeonhole(m, at, ang, k, t, hot):             # a square box, its front one square dark hole with two lights in it; its lid
    w = max(0, m.open + 17) * .75; c, s = math.cos(math.radians(w)), math.sin(math.radians(w)); L = lambda x, y: (10 + x * c + y * s, -9 - x * s + y * c); F = [(10, -9), (30, -9), (30, 10), (10, 10)]; H = [(14.5, -5.5), (26, -5.5), (26, 6), (14.5, 6)]; wall = [poly((10, -9), (30, -9), (30, -5.5), (10, -5.5)), poly((10, 6), (30, 6), (30, 10), (10, 10)), poly((10, -5.5), (14.5, -5.5), (14.5, 6), (10, 6), base=(8, 0)), poly((26, -5.5), (30, -5.5), (30, 6), (26, 6), base=(24, 0))]
    return build([poly((0, -2), (11, -2), (11, 2), (0, 2)), *([] if m.lit else [dict(pts=H, base=(0, 0), to=0, tone='k')]), *wall, dict(pts=[L(-2, -3.5), L(23, -3.5), L(23, 0), L(-2, 0)], base=(8, 0), to=-math.radians(w), tone=None)], at, calm(ang, .35), k, t, hot, [] if m.lit else [(17, 1, 's'), (18, 1, 's'), (17, 2, 's'), (18, 2, 'o'), (22, 1, 's'), (23, 1, 's'), (22, 2, 's'), (23, 2, 'o')])
def f_tripod(m, at, ang, k, t, hot):                 # it stands before him as the tripod does, his hand on a leg, the weight between them; for the blow the legs shoot forward
    b = m.stab; h = lerp(-at[1], 14, b); X, Y = lerp(at[0] + 9, at[0] + 3, b), lerp(-25, at[1], b); out = {}
    for d in (25, 0, -26):
        w = math.radians(lerp(88 + d, ang + d * .75, b)); l = lerp((-Y - (3 if not d else 0)) / math.sin(math.radians(88 + d)), 33 * k, b); q = ink(own_limb([(X, Y, 4), (X + math.cos(w) * l * .55, Y + math.sin(w) * l * .55, 3.4), (X + math.cos(w) * l, Y + math.sin(w) * l, 2)])); n = lambda p: math.hypot(p[0] - X, p[1] - Y); out.update(ink(plates({p: n(p) for p, c in q.items() if c != 'k'}, t, hot))); out[round(X + math.cos(w) * l), round(Y + math.sin(w) * l)] = 'W'
    if b < .4: o = 1.5 * math.sin(t * .12); out.update(ink({(round(X + 5 + o * j / 9), round(Y + 3 + j)): 'n' for j in range(9)})); out.update(ink({(round(X + 5 + o) + i, round(Y + 13) + j): 's' if j < 1 else 'o' for i in (-1, 0, 1) for j in (-1, 0, 1, 2) if abs(i) + (j > 1) < 2}))
    out.update(ink({(round(X) + i, round(Y) + j): 'W' if i + j < -1 else 'y' if i + j < 2 else 'b' for i in range(-3, 4) for j in range(-3, 4) if i * i + j * j < 11})); return out
def f_demon(m, at, ang, k, t, hot):                  # the demon's wing for a blade: one bowed bone, dark skin in three points under it; what is lit burns on the bone
    bone = [(0, 1.5), (0, -1.5), (7, -7), (17, -10.5), (28, -9), (38, -2), (28, -5.5), (18, -7), (9, -3.5)]; skin = [(2, 0), (9, -5), (18, -8), (28, -7), (38, -2), (32, 1), (31, 9), (25, 3), (20, 12), (15, 4), (9, 10), (7, 3)]; o = build([dict(pts=skin, base=(0, 0), to=0, tone='n')], at, ang, k, t); a = math.radians(ang); P = lambda p, q: (at[0] + k * (p * math.cos(a) - q * math.sin(a)), at[1] + k * (p * math.sin(a) + q * math.cos(a)))
    for e in ((31, 8), (20, 11), (9, 9)):
        for i in range(29): q = P(lerp(12, e[0], i / 28), lerp(-5, e[1], i / 28)); o[round(q[0]), round(q[1])] = 'b' if i < 25 else 'y'
    o.update(build([dict(pts=bone, base=(0, 0), to=0, tone=None)], at, ang, k, t, hot))
    fl = {}; F = [(34, -5), (22, -9.5), (10, -8)]
    for i in range(max(1, m.lit)): shard.flame(fl, *P(*F[i]), ((5 + m.c.t // 3 % 2) if not m.lit else 8 + 1.5 * m.level) * min(1, .1 + 1.3 * k), m.c.t, i * 2)
    return {**o, **ink(fl)}
def f_suit(m, at, ang, k, t, hot): return shard.lay(shard.CASE(m.level, m.c.t), (at[0] + 7 * math.cos(math.radians(ang)), at[1] + 7 * math.sin(math.radians(ang)) + 1), ang - 90 if m.busy else 0)
FORMS = dict(cobra=f_cobra, grazer=f_grazer, collie=f_collie, pigeonhole=f_pigeonhole, tripod=f_tripod, demon=f_demon, suit=f_suit)
def held(m, n, at, ang, big, t, f=1):                # any shape in a hand
    if n in FORMS: return FORMS[n](m, at, ang + math.degrees(m.lag) * .7, SIZE[m.level - 1] * big, t, ST['hot'])
    out = {}; a = math.radians(ang + SHAPES[n][0][2]); L0 = SHAPES[n][0][0] * SL[m.level - 1] * big; ST['name'] = n
    for i, g in reversed(list(enumerate(SHAPES[n] if n != m.name or m.k >= m.n else m.now))): g = (*g[:2], g[2] + (m.open * (-1 if i == 0 else 1) if n == 'crab' else 0), *g[3:]); out.update(tongue(m.level, at, ang, g, t + i * 5, big, 0, m.live, f, lag=m.lag * L0))
    if n in shard.EXTRA: out.update(shard.EXTRA[n](m, at, ang + math.degrees(m.lag) * .7, L0, f))
    return out
def part(px, at, ang, g, t):                         # g of it is there: it closes from the hand to its end, scales swim in at the edge; and breaks up the other way
    if g >= 1 or not px: return px
    R = max(math.dist(q, at) for q in px); out = {q: c for q, c in px.items() if c != 'k' and math.dist(q, at) / R + .16 * noise2(q[0] // 4, q[1] // 3, 5) < g * 1.16}; sw = {}; near_ = [q for q in px if g - .06 < math.dist(q, at) / R < g + .34]
    for i in range(min(9, len(near_) // 5)): q = near_[int(noise2(i, 7, 2) * len(near_)) % len(near_)]; fish(sw, q[0], q[1], ang + 180 + 40 * math.sin(i * 2.4 + t * .4), 4.6, i * 1.3 + t * .5, 1.4)
    return ink({**out, **ink(sw)}) if g > .04 else {}
def px(s, at, ang, f=1):
    c, me = s.c, s.c.me; hot = me.smearing or s.hot > 0
    if getattr(s, 'was', None) is None or c.t < 26: s.was, s.old, s.oldn, s.new, s.vis, s.stab, s.lastt = s.name, None, 0, 1, 1, 0, -1
    if s.lastt != c.t:
        s.lastt = c.t; q_ = getattr(s, 'folds', None); s.fold = q_.pop(0) if q_ else min(1, getattr(s, 'fold', 1) + .26); s.cold = 0 if hot else getattr(s, 'cold', 99) + 1; go = 0 if s.hide or s.away and s.name in ('collie', 'suit') else 1; s.vis += max(-.3, min(.3, go - s.vis)); s.stab += ((hot or s.cold < 7) - s.stab) * .5
        if s.name != s.was: s.old, s.oldn, s.new, s.was = s.was if s.vis > .3 else None, 1.0, 0, s.name
        F = [(f.x - me.x) * me.f - f.w * .75 - 8 * f.big for f in getattr(c, 'foes', []) if not f.hidden and abs(f.y - me.y) < 14 and 0 < (f.x - me.x) * me.f < 64]; w = max(.22, min(1, (min(F) - at[0] - 3) / (s.len() * .82))) if F and s.name in HOMES and not hot else 1; s.fit = getattr(s, 'fit', w) + (w - getattr(s, 'fit', w)) * (.8 if hot else .3)      # nothing learnt: he keeps it short before one who stands close
        s.new = min(1, s.new + 1 / max(3, min(5, s.n))); s.oldn -= .3
    a = math.radians(ang); r0 = 1 + (s.level == 3) * 2; q = (at[0] + math.cos(a) * r0, at[1] + math.sin(a) * r0); out = {}; ST.update(hot=hot, since=s.cold, small=False)
    if s.old and s.oldn > 0: out.update(part(held(s, s.old, q, ang, 1, c.t, f), q, ang, min(s.oldn, s.vis), c.t))
    g = min(s.new, s.vis, s.fold ** 2.2 if s.name == 'collie' else 1); g > 0 and out.update(part(held(s, s.name, q, ang, s.big * s.fold * (s.fit if s.name in HOMES else 1), c.t, f), q, ang, g, c.t)); ST.update(hot=False, since=99, name=None); return out
def small(m, n, at, ang, k):
    was = dict(ST); ST.update(name=n, small=True, hot=False, since=99); o = {}; b, m.big = m.big, k
    if n in FORMS: o = FORMS[n](m, at, ang, SIZE[m.level - 1] * k, m.c.t, was['hot'])
    else: ST['hot'] = was['hot']; [o.update(tongue(m.level, at, ang, g, m.c.t, k)) for g in reversed(SHAPES[n])]; n in shard.EXTRA and o.update(shard.EXTRA[n](m, at, ang, SHAPES[n][0][0] * SL[m.level - 1] * k, 1))
    m.big = b; ST.update(was); return o
# ---- what else he knows swims round him, a small tight school a shape; it closes to its shape only for its own blow
def older(me): return {}
def others(m): return [n for n in m.know if n != m.name][::-1]
SCHOOL = ((5, 0), (.4, -3.2), (.4, 3.2), (-4.4, 0), (-6.6, -4.4), (-6.6, 4.4))
LOOP = [115]                                         # frames of one round; scale.py sets it so that a clip ends as it began
def dart(px, x, y, a, tip, lit=False):            # lit: it passes before his legs: its upper side is in the light, cold blue, so that it never lies dark on dark
    u, v = math.cos(math.radians(a)), math.sin(math.radians(a))
    for i in range(-6, 7):
        k = i / 2; w = 1 if -2 < k < 2 else 0
        for z in ((0, 1) if w else (0,)): px[round(x + u * k - v * z), round(y + v * k + u * z)] = tip if k > 1.4 or z == 0 and k > .4 else ('y' if z == (u < 0) else 'b') if lit else 'b' if k > -1.8 else 'n'
def schools(c, me, m):
    S = {}; st = dict(cx=-8.0, lag=0.0, t=-1)
    def d(sc, t):
        O = others(m); O = O[:m.level - 1]; h = me.hand(); hx, hy = me.f * h[0] * 1.0, h[1]; new = t != st['t']; st['t'] = t
        if new: st['cx'] += (-8 * me.f - st['cx']) * .2; st['lag'] += (max(-9, min(9, -me.vx * 1.6)) - st['lag']) * .2
        for i, n in enumerate(O): S.setdefault(n, dict(out=1.0 if t < 27 else 0.0, ph=i * math.pi, back=False))
        for n, q in list(S.items()):
            here = n in O
            if new: q['out'] = min(1, q['out'] + .12) if here else q['out'] - .3; q['ph'] += ((O.index(n) if here else 0) * math.pi - q['ph']) * .15 * here
            if q['out'] <= 0 and not here: del S[n]; continue
            w = math.tau * t / LOOP[0] + q['ph']; at_ = lambda w: (st['cx'] + st['lag'] + 24 * math.cos(w), -12 + 8.5 * math.sin(w)); (x, y), (x2, y2) = at_(w), at_(w + .12); e = EASE['both'](max(0, q['out'])); x, y = lerp(hx, x, e), lerp(hy, y, e) - 6 * math.sin(math.pi * e); a = math.degrees(math.atan2(y2 - y, x2 - x)) if e > .97 else math.degrees(math.atan2(at_(w)[1] - hy, at_(w)[0] - hx)) + (0 if here else 180); front = math.sin(w) > 0 or e < .97; close = 0.0; px = {}
            if m.level > 2 and len(O) > 1 and O.index(n) == 1 if here else False:
                u = me.lash; tx, ty = me.tailto[0] * me.f, -me.tailto[1] - 6; q['back'] = u > 1 or q['back'] and u > 0; sx, sy = -13 * me.f, -20
                if u < 0 and not q['back']: v = min(1, -u / .3); x, y, close = lerp(x, sx, v), lerp(y, sy, v), v * .55; a = 90 + 90 * me.f
                if u > 0 or q['back']:
                    v = max(0, min(1, u if q['back'] else (u + .3) / 1.3)); x, y = (lerp(x, tx, v), lerp(y, ty, v) - 9 * math.sin(math.pi * v)) if q['back'] else (lerp(sx, tx, v), lerp(sy, ty, v)); close = v if q['back'] else .55 + .45 * v; a = 90 + 90 * me.f
                    if not q['back'] or u > .9:
                        for i in range(9): z = (i % 5) / 5; fish(px, lerp(x, sx, z), lerp(y, sy, z) + (i % 3 - 1) * 3 * (1 - z), a, 6 - 2 * z, i + t * .5, 1.5)
                front = front or close > 0
            out = {}
            if close > .02: ST['hot'] = close > .9; g = small(m, n, (x - 7 * math.cos(math.radians(a)), y), a, .74); ST['hot'] = False; out.update(part(g, (x, y), a, close, t))
            if close < .75:
                ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a)); z = 1 - close * .6; bright = lambda i: m.level > 2 and front and (math.sin(w) > .05 + .07 * i or e < .97)      # one after the other they come into the light
                for i, (p, r) in enumerate(SCHOOL): p *= z; r *= z; r += .4 * math.sin(t * .3 - p * .3); dart(px, x + p * ca - r * sa, y + (p * sa + r * ca) * .9, a, 'W' if not i or (t // 5 + i) % 9 == 0 or i < 3 and bright(i) else 'y', bright(i))
                for i in (1,): ww = w - .8; X, Y = at_(ww); X2, Y2 = at_(ww + .1); e > .97 and not close and dart(px, X, Y + 1.5 * math.sin(i * 3 + t * .2), math.degrees(math.atan2(Y2 - Y, X2 - X)), 'y' if bright(0) else 'b', bright(0))
            out = {**ink(px), **out}; X0 = round(me.x)
            sc.put(Cell(body_scale.clear_at(out, me, 0, 0), True), me.x, me.y + (1 if front else -1), lift=me.lift, shadow=False, z=1.2 if front else -1)
    c.each.append(d)
# ---- when he shoots forward he comes apart: his scales are still on the way, they catch up with him
def trunk(me, x, y):                                 # which px of him trail: his trunk's, never a leg's or an arm's, or a lone scale lies before him or between his feet. at level 3 it is a stick and his tail lies over its middle: more of it, above and under the tail
    old = x % 7 == 2 and y % 6 == (x // 7 % 2) * 3 and abs(x) < 12
    if me.asis: return old and y > -22
    return -10 < x < 8 and x % 4 == {-21: 1, -18: 3, -10: 0}.get(y, 9) if me.level > 2 else old and -22 < y < (-8 if x < 6 else -12)
def trail(c, me):
    st = dict(x=None, y=0, Y=0, Z=0, t=-1, f=1); R = []
    def d(sc, t):
        H = [x for x, _ in body_scale.STATE.get('head') or ()]; p = me.live(); X = me.x + me.f * (sum(H) / len(H) if H else 0); Z = me.x + me.f * shard.hx(p); Y = me.y - me.lift + shard.hy(p)
        if st['t'] != t and st['x'] is not None and st['f'] == me.f and (abs(X - st['x']) > 8 if me.asis else math.hypot(Z - st['Z'], Y - st['Y']) > 5.95) and not me.hidden: R.append((t, me.x + st['x'] - X, st['y'], me.x, me.y, [(x * me.f, y - me.lift) for (x, y), v in body_scale.alien.cell(KIND, me.level, me.side_, me.live()).px.items() if v != 'k' and trunk(me, x, y)]))
        st.update(t=t, x=None if me.hidden else X, Y=Y, Z=Z, y=me.y, f=me.f); R[:] = [r for r in R if t - r[0] < 5]
        for t0, x0, y0, x1, y1, Q in R:
            px = {}; k = t - t0; way = 0 if x1 > x0 else 180
            for i, (x, y) in enumerate(Q):
                u = (k + .3 + .9 * noise2(i, 3, 4)) / 5
                if u < 1: fish(px, lerp(x0, x1, u) + x - me.x, y, way, 6.5 * (1 - u * .4), i * .9 + k * .5, 1.5 - .5 * u)
            sc.put(Cell(ink(px), True), me.x, me.y - 1, shadow=False, z=-.6)
    c.each.append(d)
_stage = shard.stage_
def stage_(level, *a, **k):
    o = _stage(level, *a, **k)
    if mine(): c, me, m, F = o; m.kept = lambda *a: {}; m.still = True; schools(c, me, m); trail(c, me)
    return o
_live = shard.Cast.live
def live(s):                                         # his far hand is free: what else he knows swims
    if s.kind != KIND: return _live(s)
    p = super(shard.Cast, s).live(); q = (s.p.lean, s.p.sink, *s.p.head, s.x, s.dir); t = s.c.t
    if getattr(s, 'heldt', -1) != t: s.heldn = getattr(s, 'heldn', 0) + 1 if q == getattr(s, 'heldq', None) and not s.calm and not s.asis else 0; s.heldt, s.heldq = t, q; g = watched(s); s.gaze = lerp(getattr(s, 'gaze', 0.0), g if s.heldn > 4 else 0.0, .3)
    if s.heldn > 4:                                  # he holds a pose for long: he breathes, and his head goes after who runs round before him
        k = min(1, (s.heldn - 4) / 4); b = math.sin((s.heldn - 4) * .5); p.head = (p.head[0] + 1.5 * k * s.gaze, p.head[1] + .8 * k * b); p.sink += .35 * k * (1 + b)
    return p
def watched(s):                                      # -1 near him .. 1 far off: the hound that is out, or whoever moves nearest
    at = s.c.metal.dogat if getattr(s.c.metal, 'dogt', -9) >= s.c.t - 2 and getattr(s.c.metal, 'dogat', None) else next(((f.x, f.y) for f in sorted(getattr(s.c, 'foes', []), key=lambda f: abs(f.x - s.x)) if not f.hidden and (f.x - s.x) * s.f > 0), None)
    return 0.0 if not at else max(-1.0, min(1.0, ((at[0] - s.x) * s.f - 66) / 24))
shard.Cast.live = live
def pounce(s, dx, v=(1, 0)):                         # body_scale's low spring, but his head leaves the crouch slowly, is fast in three frames, and comes down easing
    if s.dir == 'up': yield from body_scale.pounce_up(s, dx); return
    LEAPS = (4.5, 7.6, 11.2, 11.4, 11.2, 7.7, 7.7, 7.6, 7.2, 6, 4.6, 3.3); m = getattr(s.c, 'metal', None); s.calm = False; yield from s.play(Key(P(sink=6, lean=.3, head=(1, 3), near=(9, -4), far=(12, -5), feet=((-4, 0), (2, 0)), hang=dict(cast=dict(turn=8))), 4, -3, 'both')); s.c.dust(s.x, s.y, 7, s.f); s.c.burst('turf', s.x - 6 * s.f, s.y, 0, 6, 1.8, 180 if s.f > 0 else 0, 70, lift=1.4, shape='leaf', rest=16, glow=False); x0, y0, h0, n = s.x, s.y, shard.hx(s.p), len(LEAPS)
    for i in range(n):
        t = (i + 1) / n; w = max(0, 1 - t * 1.05); k = min(1, (i + 1) / 3); g = sum(LEAPS[:i + 1]) / sum(LEAPS); s.lift = 9 * math.sin(math.pi * t); m and m.shed(s.x - 13 * s.f, s.y + (i % 3 - 1) * 2, 8 + s.lift + i % 4 * 2, 1.4 * s.f, 0, .5)
        s.p = P(sink=lerp(6, 1 + 4 * t, k), lean=lerp(.3, .62 * w + .2, k), head=(lerp(1, 3 * w, k), lerp(3, 1.6 * w + 1, k)), near=(lerp(9, 24, w ** .6), lerp(-3, -10, w)), far=(lerp(13, 27, w ** .6), lerp(-3, -13, w)), feet=((-2 - 10 * w, -4 * w), (3 - 7 * w, -8 * w)), hang=dict(cast=dict(turn=20 * w)))
        q = h0 + (dx + 2.55 - h0) * g - shard.hx(s.p) if v[0] else dx * g; s.x, s.y = x0 + q * v[0] * s.f, y0 + q * v[1]; yield
    s.lift = 0; s.c.dust(s.x, s.y, 6, -s.f); s.c.burst('turf', s.x + 8 * s.f, s.y, 0, 4, 1.4, 0 if s.f > 0 else 180, 70, lift=1.2, shape='leaf', rest=16, glow=False); yield from s.play(Key(P(sink=6, lean=.24, head=(1, 3), near=(12, -3), far=(15, -3), feet=((-4, 0), (4, 0)), hang=dict(cast=dict(turn=-20))), 3), Key(s.rest, 6, how='both')); s.p = s.rest; s.calm = True
scene.LEAP[KIND] = pounce
_dog = shard.dog
def dog(c, m, at, face, run, bite_=False):           # it runs together out of the hand, scale on scale, and is gone into it so
    if not mine(): return _dog(c, m, at, face, run, bite_)
    if getattr(m, 'dogt', -9) < c.t - 2: m.dog0 = c.t
    m.dogt = c.t; m.dogat = at; g = min(1, (c.t - m.dog0 + 1) / 5); q = cast(shard.cellof('collie', 'walk', run // 2).px, m.level, c.t); q = part(q, (12, -9), 180, g, c.t); c.sc.put(Cell({(x if face > 0 else -x, y): v for (x, y), v in q.items()}, True), at[0], at[1], lift=at[2] if len(at) > 2 else 0, shadow=True, z=1)
_src = inspect.getsource(shard.arms); _d = {}
exec(_src.replace("me.face('right'); m.still = True", "yield from turned(me, m, 'right'); m.still = True").replace('stand(11)', 'stand(7)').replace('stand(8)', 'stand(5)'), shard.__dict__, _d); shard.SCENES['arms'] = arms = _d['arms']
def shed(s, x, y, up, vx, vy, vu, n=1, z=2):         # one now and then at rest, a handful on a blow
    if vx or vy or vu or s.c.t % 6 == 0: _shed(s, x, y, up, vx, vy, vu, n, z)
def spray(s, x, y, up, way, n, power=2.4, wide=80): _spray(s, x, y, up, way, max(1, round(n * .5)), power, wide)
REST = {1: ((12, -16), -14), 2: ((12, -8), -26), 3: ((14, -13), -22)}
def rest(level): (h, a) = REST[level]; shard.STANCE['right'] = (P(near=h), a); shard.STANCE['down'] = (P(near=body_scale.HAND['down'][level]), -112); shard.STANCE['up'] = (P(near=body_scale.HAND['up'][level], far=body_scale.FAR_UP[level]), -68)
_go = shard.Cast.go
def go(s, dx, dy=0, run=False, hold=None, ang=None, **k): return _go(s, dx, dy, run, hold, (4 if run else -12) if ang is None and s.kind == KIND else ang, **k)
shard.Cast.go = go
def tether(W, t):                                    # the sail's line: scales one behind the other, swimming out along it
    if not mine(): return {(round(p), round(q)): 'W' if i % 7 < 2 else 'k' for i, (p, q) in enumerate(W)}
    px = {}; n = len(W); D = [0]; [D.append(D[-1] + math.dist(a, b)) for a, b in zip(W, W[1:])]; L = D[-1]; m = max(2, round(L / 6.5))      # it leaves his palm: the first scale stays there; none goes up before his face
    for i in range(-1, m):
        d = (4.5 if L > 16 else 1) if i < 0 else 6 + (L - 6) * ((i + t * .16) % m) / m; j = max(1, min(n - 2, next((k for k, q in enumerate(D) if q >= d), n))); a, b = W[j - 1], W[j + 1]
        if i < 0 or W[j][1] > W[0][1] - 3 or W[j][0] > W[0][0] + 4: fish(px, W[j][0], W[j][1] + 1.2 * (i >= 0) * math.sin(i * 1.9 + t * .3), math.degrees(math.atan2(b[1] - a[1], b[0] - a[0])), 4.6, .5 * math.sin(i * 2 + t * .4), 1.2)
    return ink(px)
_src = inspect.getsource(shard.kite); _old = "[line_.__setitem__((round(p), round(q)), 'W' if i % 7 < 2 else 'k') for i, (p, q) in enumerate(way)]"
if _old in _src: shard.TETHER = tether; exec(_src.replace(_old, 'line_.update(TETHER(way, t))').replace("'g' if j == 1 else 'k'", "'g'"), shard.__dict__); shard.SKILL['kite'] = shard.kite
def eye_ring(px, r, t, blink):                       # what the eye looks at: a school that circles the place, closer with every count
    if not mine(): return px
    px = {}; n = max(6, round(r * .55))
    for i in range(n):
        for o, l in ((1, 5.4), (.74, 3.8)): w = (i + (o < 1) * .5) / n * math.tau + t * .11 / o; fish(px, math.cos(w) * r * o, math.sin(w) * r * o * .46, math.degrees(math.atan2(math.cos(w) * .46, -math.sin(w))), l, math.pi / 2 if blink else .4 * math.sin(i * 2 + t * .3), 1.3)
    return ink(px)
_src = inspect.getsource(shard.tripod); _old = 'sc.flat(Cell(px, True), tx, me.y)'
if _old in _src: shard.EYE_RING = eye_ring; exec(_src.replace(_old, 'sc.flat(Cell(EYE_RING(px, r, t, blink), True), tx, me.y)').replace("c.lit(tx, me.y, 30, 4, 'W')", "(None if WHO == 'scale' else c.lit(tx, me.y, 30, 4, 'W'))"), shard.__dict__); shard.SKILL['tripod'] = shard.tripod
def wear(level):
    shard.WHO = KIND; rest(level); ST.update(hot=False, since=99, name=None, small=False)
    for n in ('oil', 'oiled', 'cast', 'Mote', 'splash', 'scar', 'older', 'learn', 'small', 'shell', 'cone', 'stage_', 'dog', 'arms'): setattr(shard, n, globals()[n])
    shard.tongue = tongue_; shard.EXTRA['ogre'] = studs; shard.Metal.draw = draw; shard.Metal.px = px; shard.Metal.shed = shed; shard.Metal.spray = spray

_src = inspect.getsource(shard.a_fight); _d = {}
for _a, _b in (("yield from me.stand(4)", "yield from me.stand(2)"), ("yield from me.settle(3)\n", "yield from me.settle(1)\n"), ("c.go(O.strike(None, 9, 3)); keys.stick(1); yield from wait(3)", "c.go(O.strike(None, 10, 3)); keys.stick(1)"), ("yield from home(c, me, m, X, 70, 6)", "m.to('demon', 5); yield from home(c, me, m, X, 70, 4)")): assert _a in _src; _src = _src.replace(_a, _b)
exec(_src, shard.__dict__, _d); shard.SCENES['a_fight'] = _d['a_fight']      # four short waits less: it ends whole, in the rest it begins with
_src = inspect.getsource(shard.crack)      # the crack: broken, never a bar; it closes from its thin places, back to grass
for _a, _b in (("k > 44", "k > 32"), ("prof((0, 3, 3), (.5, 2.2, 2.2), (1, .2, .2))", "prof((0, 1.9, 1.9), (.5, 1.5, 1.5), (1, .1, .1))"), ("if k < 22: g = min(1, (k + 1) / 2.5) * (1 if k < 13 else max(0, 1 - (k - 13) / 9))", "if k < 17: g = min(1, (k + 1) / 2.5) * (1 if k < 9 else max(0, 1 - (k - 9) / 8))"), ("round(lerp(yy, a2[1], u) - y + j)), 'k' if j < w - 1 else 'w')", "round(lerp(yy, a2[1], u) - y + j) + (0, 1, 2, 0, -1, -2, 0)[(q + i * 2) % 7])  , 'g' if k > 18 + (q * 5 + i * 3) % 11 else 'k' if j < w - 1 and (q + i) % 5 else 'w')")): assert _a in _src, _a; _src = _src.replace(_a, _b)
exec(_src, shard.__dict__)
