# storm_kit.py: what the storm chapter needs over arena.py: bolts, the fern they burn into turf, forks in the earth, the dust cloud, his mane blade by blade, his horns
from arena import *
lay = red.lay
R = lambda v: math.floor(v + .5)
def val(v): return v() if callable(v) else v
def jag(a, b, seed, amp, step=6.5):                 # corners of a bolt on the picture from a to b, thrown off its line to one side, then the other
    dx, dy = b[0] - a[0], b[1] - a[1]; d = math.hypot(dx, dy) or 1; n = max(2, R(d / step)); nx, ny = -dy / d, dx / d; o = [a]
    for i in range(1, n): u = (i + (noise2(i, 3, seed) - .5) * .7) / n; k = amp * (1 if (i + seed) % 2 else -1) * (.25 + .95 * noise2(i, 7, seed)) * min(1, 3 * u, 3 * (1 - u)); o.append((a[0] + dx * u + nx * k, a[1] + dy * u + ny * k))
    return o + [b]
def ribbon(P, r0, r1, off=0.):                      # px along corners, half width r0 to r1
    o = set(); D = [math.dist(p, q) for p, q in zip(P, P[1:])]; T = sum(D) or 1; at = 0
    for (p, q), d in zip(zip(P, P[1:]), D):
        for i in range(max(1, R(d * 2)) + 1):
            u = i / max(1, R(d * 2)); r = r0 + (r1 - r0) * (at + d * u) / T; x, y = p[0] + (q[0] - p[0]) * u + off, p[1] + (q[1] - p[1]) * u + off; m = max(0, math.ceil(r))
            o |= {(R(x) + i, R(y) + j) for i in range(-m, m + 1) for j in range(-m, m + 1) if math.hypot(i, j) <= r + .2}
        at += d
    return o
def forks(P, n, seed, long):                        # side branches off the corners, each leans on along the bolt
    out = []
    for j in range(n):
        i = 1 + int(noise2(j, 11, seed) * (len(P) - 2)) if len(P) > 2 else 0; p, q = P[i], P[min(len(P) - 1, i + 1)]; a = math.atan2(q[1] - p[1], q[0] - p[0]) + (1 if j % 2 else -1) * (.55 + .5 * noise2(j, 5, seed)); l = long * (.5 + .7 * noise2(j, 9, seed)); e = (p[0] + math.cos(a) * l, p[1] + math.sin(a) * l); out.append(jag(p, e, seed + j * 7 + 1, 1.9, 6.5))
    return out
def bolt(a, b, seed, w=1., lv=2, age=2, life=8, nf=3, amp=None):
    """one bolt a to b on the picture at its age: a thin leader, the full white stroke, a second one beside it, then it tears and cools"""
    d = math.dist(a, b); amp = amp if amp is not None else min(7, 2 + d * .07); s = seed + (0 if age < 3 else 13); P = jag(a, b, s, amp); F = forks(P, nf, s, 7 + d * .13 + lv * 1.5); px = {}
    if age <= 0:
        lay(px, {q: 's' for f in F for q in ribbon(f, 0, 0)}, {q: 's' for q in ribbon(P, 0, 0)}); return px
    if age <= life * .45:
        r = w * (1 if age < 3 else .55); O = {}
        for f in F: O.update({q: 'o' for q in ribbon(f, .6 * min(1, w), 0, .5)}); O.update({q: 's' for q in ribbon(f, 0, 0)})
        O.update({q: 'o' for q in ribbon(P, r + 1.1, r + .8, .5)}); O.update({q: 's' for q in ribbon(P, r + .5, r + .3)}); O.update({q: 'W' for q in ribbon(P, r, max(0, r - .4))}); [O.update({q: 'W' for q in ribbon(f[:2], 0, 0)}) for f in F]; lay(px, O); return px
    k = (age - life * .45) / (life * .55); c = 's' if k < .3 else 'o' if k < .7 else 'r'; keep = lambda q: soft(q[0] * 1.3, q[1] * 1.3, seed) > .22 + .55 * k
    O = {q: c for q in ribbon(P, .5 * (k < .4), 0) if keep(q)}; O.update({q: 'or'[k > .4] for f in F for q in ribbon(f, 0, 0) if keep(q)}); lay(px, O, ink='k' if k < .7 else 'w'); return px
def show(sc, px, y, z=4):                           # px of the picture at the depth y
    px and sc.put(Cell({(X, Y - R(y)): v for (X, Y), v in px.items()}, True), 0, R(y), shadow=False, z=z)
flatpt = lambda p: (p[0], p[1] - p[2])
def strike(c, a, b, lv=2, w=1., life=8, nf=3, amp=None, z=5):      # a, b: (x, y, height) or how to get it
    t0 = c.t; seed = random.randrange(999)
    def d(sc, t):
        k = t - t0
        if k < life: p, q = val(a), val(b); show(sc, bolt(flatpt(p), flatpt(q), seed, w, lv, k, life, nf, amp), max(p[1], q[1]), z)
    c.each.append(d)
def fern(c, x, y, r, lv=2, ang=None, wide=math.tau, arms=5, life=None):
    """the mark a lightning burns into turf: it branches as it runs, white, then embers (2), glass that stands (3), then soot the grass takes back"""
    seed = random.randrange(999); t0 = c.t; px = {}; life = life or (54, 66, 78)[lv - 1]; c.until = max(getattr(c, 'until', 0), t0 + life - 10)
    def grow(p, a, l, d, n):
        e = (p[0] + math.cos(a) * l, p[1] + math.sin(a) * l); s = R(p[0] * 7 + p[1] * 13) + n; P = jag(p, e, seed + s, 1.6, 4)
        for i, (u, v) in enumerate(zip(P, P[1:])):
            for q in ribbon([u, v], 0, 0): px.setdefault((q[0], R(q[1] * .5)), d + math.dist(p, q))
            if n and i: [grow(v, a + s_ * (.6 + .4 * noise2(i, n, seed)), l * .42, d + math.dist(p, v), n - 1) for s_ in ((1 if i % 2 else -1,) if i % 2 or lv == 3 else ())]
    for j in range(arms): grow((0, 0), (ang or 0) + (j + .5 + (noise2(j, 1, seed) - .5) * .5) / arms * wide - (wide / 2 if ang is not None else 0), r * (.7 + .5 * noise2(j, 2, seed)), 0, 1)
    def d(sc, t):
        k = t - t0
        if k >= life: return
        o = {}
        for q, far in px.items():
            a = k - far / 9
            if a < 0 or (k > life - 24 and noise2(*q, seed) < (k - life + 24) / 24): continue
            o[q] = 'W' if a < 3 else 's' if a < 6 else 'o' if a < (9, 20, 26)[lv - 1] + 10 * noise2(*q, 3) else 'w' if a < life * .55 else 'g'
            if a < (9, 16, 20)[lv - 1]: o.setdefault((q[0], q[1] + 1), 'w')
        sc.flat(Cell(o), x, y)
    c.each.append(d)
    if lv == 3:
        for j in range(4): a = noise2(j, 21, seed) * 6.3; glass(c, x + math.cos(a) * r * .55, y + math.sin(a) * r * .28, 5 + 4 * noise2(j, 22, seed), life - 26, 2 + j)
def glass(c, x, y, h, life=40, late=0):             # a splinter of molten sand: it stands up out of the turf, white, then dark glass, then it falls to crumbs
    t0 = c.t + late; lean = random.uniform(-2.5, 2.5)
    def d(sc, t):
        k = t - t0
        if 0 <= k < life: g = min(1, (k + 1) / 3); px = {}; lay(px, {q: 'W' if k < 5 or q[0] <= lean * -q[1] / h - .4 else 'o' if k < 14 else 'w' for q in ribbon([(0, 0), (lean * g, -h * g)], 1.1, 0) if q[1] <= 0}); sc.put(Cell(px, True), x, y, shadow=False)
        if k == life: c.burst('steel', x, y, 2, 4, 1, lift=.8, shape='flake', rest=6, streak=0, life=8)
    c.each.append(d)
def zap(c, f, lv, w=1., vx=1.5, up=1.6, kill=False, rays=None):    # the touch itself: a white star torn to forks, the body black and white, its light on the grass
    f.hit(vx, up=up, scrap=False, stun=18); t0 = c.t; seed = random.randrange(999); n = rays or (3, 4, 5)[lv - 1]; x, y, h = f.x, f.y, f.high + f.lift; l = (11, 14, 18)[lv - 1] * (.7 + .3 * w) * (1.25 if f.big else 1); f.flash = 3
    def d(sc, t):
        k = t - t0
        if k > 6: return
        O = {}; m = (.7, 1.1, 1, .85, .8, .7, .5)[k]
        for j in range(n):
            a = (j + .5 * (noise2(j, 1, seed + k // 2) - .5)) / n * math.tau + .4; q = l * m * (.65 + .6 * noise2(j, 2, seed)); s = q * .45 if k > 2 else 0; P = jag((x + math.cos(a) * s, y - h + math.sin(a) * s), (x + math.cos(a) * q, y - h + math.sin(a) * q * .8), seed + j + k // 2, 1.8, 7)
            if k < 4: O.update({p: 'o' for p in ribbon(P, 1.3, .2, .5) if p not in O}); O.update({p: 'W' for p in ribbon(P, .9 if k < 3 else 0, 0)})
            else: O.update({p: 'so r'[min(3, (k - 4) * 2)].strip() or 'o' for p in ribbon(P, 0, 0)})
        px = {}; lay(px, O, ink='k' if k < 5 else 'w'); show(sc, px, y, 7)
    c.each.append(d); c.lit(x, y, 16 + 5 * lv * w); c.burst('spark', x, y + 1, h, 4 + 3 * lv, 2.6, lift=1.5, life=12); lv > 1 and c.burst('ember', x, y + 1, h, 3 * lv, 1.8, lift=2, life=22); lv == 3 and c.burst('stone', x, y + 1, h, 5, 2.4, lift=2.6, shape='shard', rest=20, streak=0, life=26)
    if kill: f.wreck(1.6 + .3 * lv, 10)
def leaps(c, x, y, h, lv, w=.4, life=6, lean=0): strike(c, (x, y, 0), (x + lean, y, h), lv, w, life, 2 if h > 24 else 1 if h > 12 else 0, 3.2)
def earth(c, x, y, ang, long, lv, speed=6, kill=(), w=1., fin=26, onhit=None, hits=None):
    """lightning in the ground: the turf cracks open on its way, white inside, short bolts leap out behind its front, whoever stands on it gets it from below"""
    seed = random.randrange(999); a = math.radians(ang); far = val(long); e = (x + math.cos(a) * far, y + math.sin(a) * far * .55); P = jag((x, y), e, seed, 5, 9); W_ = gait.crv([(p[0], p[1], 0) for p in P], 1) if 0 else []; t0 = c.t; done = hits if hits is not None else set(); path = []
    for p, q in zip(P, P[1:]): n = max(1, R(math.dist(p, q))); path += [(p[0] + (q[0] - p[0]) * i / n, p[1] + (q[1] - p[1]) * i / n) for i in range(n)]
    life = 40; c.until = max(getattr(c, 'until', 0), t0 + life + 14)
    def d(sc, t):
        k = t - t0; N = min(len(path), R((k + 1) * speed)); o = {}
        if k > life + len(path) / speed: return
        for i in range(N):
            X, Y = R(path[i][0]), R(path[i][1]); g = k - i / speed; thick = 1 if g < 9 and w > .6 else 0
            if g > life - 16 and noise2(X, Y, seed) < (g - life + 16) / 16: continue
            for j in range(-1 - thick, 2 + thick): o.setdefault((X, Y + j), 'k' if g < 14 else 'w')
            v = 'W' if g < 5 else 's' if g < 8 else 'o' if g < (11, 18, 24)[lv - 1] else 'k'
            for j in range(-(thick and g < 5), 1 + thick * (g < 7)): o[X, Y + j] = v
        sc.flat(Cell(o), 0, 0)
    c.each.append(d)
    def g():
        i = 0; lastup = 4
        while i < len(path):
            i = min(len(path), i + speed); X, Y = path[i - 1]
            if i - lastup >= 15: lastup = i; leaps(c, X, Y + 1, 7 + 5 * lv * w * noise2(i, 1, seed) + 3, lv, .3 * w, 6, 3 * math.cos(a)); c.burst('dirt', X, Y, 1, 3, 1.3, lift=1.8, shape='chip', rest=12, glow=False)
            for f in c.foes:
                if f not in done and not f.hidden and abs(f.x - X) < f.w and abs(f.y - Y) < 9:
                    done.add(f); leaps(c, f.x, f.y + 2, (28, 34, 42)[lv - 1], lv, w, 9); zap(c, f, lv, w, 1.2 * math.cos(a), 2.2); fern(c, f.x, f.y + 2, 9 + 2 * lv, lv)
                    if kill == 'all' or f in kill: c.go(after(6, one(lambda f=f: f.wreck(2, 11))))
                    if onhit: onhit(f)
            yield
        fern(c, *e, 7 + 2 * lv, lv, a, 2.4, 3); leaps(c, *e, fin * (.7 + .15 * lv), lv, .6 * w, 8)
    c.go(g()); return e
def one(fn): fn(); yield
# the cloud of his own dust: red where light is on it, umber, black below, lit from inside when it rubs
def stormy(w, h, t, seed, lit=0, tear=0.):
    """middle at 0, w and h half its size: his torn sheets heaped up, the belly dark with rags hanging off it"""
    r = math.ceil(w) + 3; H2 = math.ceil(h * 2.6) + 3; u0 = h * 1.05; LOBE = ((-.62, .34, .72), (-.18, .4, 1.25), (.3, .36, .95), (.68, .28, .55)); sway = [.05 * math.sin(t * .07 + j * 2) for j in range(4)]
    def thick(x, up):
        e = min(((x / w - m - sway[j]) / v) ** 2 + ((up - u0) / (h * q) if up > u0 else (u0 - up) / (h * (.35 + .8 * red.grain(x / (w * .15) - t * .01, 5, seed)))) ** 2 for j, (m, v, q) in enumerate(LOBE)); return 1.45 - e - 1.3 * tear
    o = red.torn((-r, r, H2), thick, -.1, (max(3, h * .4), max(3.5, w * .22)), t * .1, seed, 0); px = {}
    glow = [(noise2(j, t // 3, seed) * 1.4 - .7) * w for j in range(lit)]
    for (x, y), c in o.items():
        up = -y - u0; k = up / h + (.25 if c == 'r' else -.1); q = 'r' if k > .3 and c == 'r' else 'w' if k > -.3 else 'n' if c == 'r' else 'k'; n = red.grain(x / 3.5, y / 2.5, seed + t // 3)
        if any(math.hypot(x - g, up * 1.4) < h * (.35 + .75 * n) for g in glow): q = 'W' if n > .62 else 's' if n > .45 else 'o'
        px[x, y + R(u0)] = q
    o = {}; lay(o, px); return o
# his weapon
SPREAD = {1: (3, .84, .46, 10.5), 2: (4, .84, .3, 11), 3: (5, .8, .22, 12)}       # blades, first and last place on the neck and back, px long
def mane_(old):
    def fn(px, q, C, mane, a, b, n, long, tone, at):
        me = getattr(q, 'me', None)
        if n != 4 or not hasattr(me, 'blades'): return old(px, q, C, mane, a, b, n, long, tone, at)
        L = q.lv; N, b0, b1, ln = SPREAD[L]; m = len(C) - 1; me.tips = []
        for j in range(N)[::-1]:
            i = R(m * lerp(b0, b1, j / (N - 1))); x, y, r = C[i]; x0, y0, _ = C[max(0, i - 4)]; x1, y1, _ = C[min(m, i + 4)]; back = math.atan2(y0 - y1, x0 - x1); u = me.blades[j]; k = max(0, u); live = .06 * math.sin(me.c.t * .9 + j * 2) * k
            turn = back + .12 + k * (1.5 - .06 * j) + live; l = ln * (.72 + .62 * k) * (.82, 1, 1.05, .95, .8)[j]; x, y = x - math.sin(back) * (r - 2.2), y + math.cos(back) * (r - 2.2); tip = (x + math.cos(turn) * l, y + math.sin(turn) * l); me.tips.append((j, tip[0] * red.K[0], tip[1] * red.K[1]))
            if L > 1 and j % 2: v = turn + .5 * (.4 + k); lay(px, red.leaf((x - 1, y), (x + math.cos(v) * l * .72, y + math.sin(v) * l * .72), 3.6, -.6, 'rwk', (.2, -.6)))
            lay(px, red.leaf((x, y), tip, 6 - .4 * k, -1 + k, tone, at))
            if k > .6 and me.lit[j] > 0:
                g = me.lit[j]; s = (lerp(x, tip[0], 1 - .5 * g), lerp(y, tip[1], 1 - .5 * g)); px.update(red.recolour(red.leaf(s, tip, 3.4, 0, 'aab', (.1, -2)), a='s', b='o')); px.update({(R(lerp(s[0], tip[0], v) * red.K[0]), R(lerp(s[1], tip[1], v) * red.K[1])): 'W' for v in (.6, .75, .9, 1)})
    return fn
red.mane_side = mane_(red.mane_side)
HORN = {1: ([[(0, 0, 2), (-5, -4, 1.7), (-7, -10, .4)]], [[(2.5, -1, 1.7), (1, -6, 1.3), (-1, -11, .4)]]),       # near, far: side branches first, the horn itself last; kinked like a bolt from 2 on
        2: ([[(-7, -4, 1.4), (-13, -5, .4)], [(0, 0, 2.1), (-7, -4, 1.9), (-5, -9, 1.5), (-13, -17, .4)]], [[(3, -1, 1.8), (-1, -6, 1.5), (2, -11, 1.3), (-4, -19, .4)]]),
        3: ([[(-7, -4, 1.6), (-14, -3, .4)], [(-7, -11, 1.5), (-14, -12, .4)], [(0, 0, 2.3), (-7, -4, 2), (-5, -10, 1.8), (-13, -15, 1.3), (-14, -22, .4)]], [[(6, -9, 1.4), (12, -12, .3)], [(3, -1, 2), (2, -6, 1.7), (7, -11, 1.5), (3, -17, 1.1), (6, -23, .4)]])}
STUFF = {1: 'suw', 2: 'sow', 3: 'wkk'}               # bone, bone burnt orange, sand gone to black glass
def horn_rows(me, i, base, front=0):
    a = math.radians(me.tilt * 100); g = me.horned[i]; k = red.K; out = []
    for B in HORN[me.level][i if not front else 0]:
        B = [(-x * front if front else x, y, r) for x, y, r in B]; B = [((x * math.cos(a) - y * math.sin(a)), (x * math.sin(a) + y * math.cos(a)), r) for x, y, r in B]; out.append([(base[0] + x * g, base[1] + y * g, max(.4, r * (.4 + .6 * g))) for x, y, r in B])
    return out
def draw_horn(px, me, B, dim=False):
    tone = STUFF[me.level]; tone = tone if not dim else {1: 'uuw', 2: 'uuw', 3: 'wkk'}[me.level]
    for b in B: lay(px, red.mass(b, tone, (-.2, -1.1)))
    if me.level > 1:                                # 2: the scar of a bolt burnt round it; 3: a white vein in the glass
        for b in B[-1:] if me.level == 2 else B:
            for j, (x, y) in enumerate((lerp(p[0], q[0], v / 6), lerp(p[1], q[1], v / 6)) for p, q in zip(b, b[1:]) for v in range(6)):
                q = R(x * red.K[0]), R(y * red.K[1])
                if me.level == 3: px[q] = 'W' if (j + me.c.t // 2) % 9 < 5 else 's'
                elif j % 4 == 1: px[q] = 'r'; px[q[0] + 1, q[1]] = 'r'
def horns_side(px, q, p):
    me = q.me; b = p.horn[0]; b = (b[0], b[1] + 1); me.ht = {}
    for i in (1, 0):
        if me.horned[i] > .05: B = horn_rows(me, i, b); draw_horn(px, me, B, i == 1); me.ht[i] = [(x * red.K[0], y * red.K[1]) for x, y, _ in B[-1]]
        else: x, y = b[0] + 2.5 * i, b[1] - i; lay(px, {(R(x * red.K[0]) + u, R(y * red.K[1]) + v): ('W' if me.c.t % 14 < 4 else 'o') if v == -2 else 'u' for u, v in ((-1, 0), (0, 0), (1, 0), (-1, -1), (0, -1), (0, -2))})
def crest(px, q, p):
    me = q.me; hx, hy = R(getattr(p, 'turn', 0)), R(p.head) - q.h; me.ht = {}; me.tips = []; N, _, _, ln = SPREAD[me.level]; W_ = (0, -5, 5, -9, 9)[:N]
    for j in range(N)[::-1]: x = W_[j]; k = me.blades[j]; l = ln * (.5 + .55 * k) * (1, .9, .9, .7, .7)[j]; tip = (hx + x * (1.1 + .35 * k), hy + 2 - l); lay(px, red.leaf((hx + x * .6, hy + 5), tip, 5 - k, 0, 'rwk', (0, -.75))); me.tips.append((j, tip[0] * red.K[0], tip[1] * red.K[1])); k > .6 and me.lit[j] > 0 and px.update(red.recolour(red.leaf((lerp(hx + x * .6, tip[0], .5), lerp(hy + 5, tip[1], .5)), tip, 2.6, 0, 'aab', (.1, -2)), a='s', b='W'))
    for i, s in ((0, -1), (1, 1)):
        if me.horned[i] > .05: B = horn_rows(me, i, (hx + 4 * s, hy + 2), s); draw_horn(px, me, B, s > 0); me.ht[i] = [(x * red.K[0], y * red.K[1]) for x, y, _ in B[-1]]
def behind(me):                                     # from behind: the lit blades stand along his spine
    if me.dir != 'up': return
    px = {}; p = me.p; N, _, _, ln = SPREAD[me.level]; me.tips = []; y0 = p.sh[1] - 3
    for j in range(N): y = lerp(y0, -11, j / (N - 1)); k = me.blades[j]; tip = ((-1) ** j * 1.5 * k, y - ln * (.35 + .5 * k)); lay(px, red.leaf((0, y + 3), tip, 5 - k, 0, 'rwk', (0, -.75))); me.tips.append((j, tip[0] * red.K[0], tip[1] * red.K[1])); k > .6 and me.lit[j] > 0 and px.update(red.recolour(red.leaf((tip[0] * .5, (y + tip[1]) / 2), tip, 2.6, 0, 'aab', (.1, -2)), a='s', b='W'))
    return px
def alive(me):
    """what lives on him: 1 a snap between the horns now and then; 2 and sparks run down the mane; 3 an arc climbs between the horns without end"""
    t = me.c.t; px = {}; L = me.level; per = {1: 34, 2: 26, 3: 16}[L]; u = t % per; T = dict((j, (x, y)) for j, x, y in getattr(me, 'tips', []))
    if len(getattr(me, 'ht', {})) == 2 and not me.quiet and me.tilt < .3 and u < (4, 6, 14)[L - 1]:
        k = 1 if L < 3 else min(1, .25 + u / 9); at = lambda P: (lambda i, v: (lerp(P[i][0], P[i + 1][0], v), lerp(P[i][1], P[i + 1][1], v)))(min(len(P) - 2, int(k * (len(P) - 1))), k * (len(P) - 1) - min(len(P) - 2, int(k * (len(P) - 1)))); a, b = at(me.ht[0]), at(me.ht[1]); m = ((a[0] + b[0]) / 2, min(a[1], b[1]) - (1 + 4 * k * (u / 14)) * (L > 1)); s = t // 2; O = {q: 'o' for q in ribbon(jag(a, m, s, 1.6, 3) + jag(m, b, s + 5, 1.6, 3), .8 if L > 1 else .3, .8 if L > 1 else .3)}; O.update({q: 'W' for q in ribbon(jag(a, m, s, 1.6, 3) + jag(m, b, s + 5, 1.6, 3), 0, 0)}); lay(px, O)
    if L > 1 and T and (me.n or not me.counts):
        j = t // 3 % (len(T) + (3 if L == 2 else 0))
        if j in T and j + 1 in T and me.blades[j] > .6 and me.blades[j + 1] > .6: lay(px, {q: 'W' for q in ribbon(jag(T[j], T[j + 1], t // 2, 2, 3), 0, 0)})
    return px
class Beast(Dragon):                                # the kit's, turned within a step without a stumble
    def tick(s):
        if s.p and hasattr(s.p, 'trunk') != (s.dir in ('left', 'right')): s.cell()
        super().tick()
def Him(c, x, y, L, n=None, dir='right'):
    """him with his storm: n blades stand (None: all, and they are no count), horned: how far each horn has grown, tilt 1: the horns point ahead"""
    me = Beast(c, x, y, L, dir); me.cap = SPREAD[L][0]; me.counts = n is not None; me.n = me.cap if n is None else n; me.blades = [1. if j < me.n else 0. for j in range(me.cap)]; me.lit = [1. if j < me.n else 0 for j in range(me.cap)]; me.horned = [1., 1.]; me.tilt = 0.; me.quiet = False; me.tips = []; me.ht = {}; me.cloudy = L == 3; me.grow = {}
    me.shapes.append(lambda o, m, s: o.update(horn=[(o['horn'][0][0], o['horn'][0][1], .3)] * 3)); me.part('wing', lambda px, q, p: q.side and horns_side(px, q, p)); me.part('crest', crest); me.over += [behind, alive]
    me.to = 0.
    def tick(sc, t):
        me.tilt += max(-.3, min(.3, me.to - me.tilt))
        for j in range(me.cap):
            up = j < me.n; me.blades[j] = min(1.12 if me.blades[j] < 1 else 1, me.blades[j] + .3) if up else max(0, me.blades[j] - .22); me.lit[j] = min(1, me.lit[j] + .34) if up else max(0, me.lit[j] - .5)
        for i in list(me.grow):
            me.grow[i] += 1; k = me.grow[i] - 1
            if k >= 0: me.horned[i] = EASE['out'](min(1, k / 16))
            if k >= 16: del me.grow[i]
    c.each.append(tick)
    if L == 3:
        def over(sc, t):
            if me.hidden or not me.cloudy: return
            x, y, h = me.x - 17 * me.f, me.y, 41 + me.m['lift'] + math.sin(t * .13); lit = 1 if t % 23 in (0, 1, 4, 5, 6) else 0; sc.put(Cell(stormy(14, 6, t, 4, lit), True), x, y, lift=h, shadow=False, z=.7)
            if t % 23 == 5: strike(c, (x + 3 * me.f, y, h - 4), lambda: me.world((me.tips[-1][1], me.tips[-1][2]) if me.tips else (0, -30)), 1, 0, 5, 0, 2)
        c.each.append(over)
    return me
def tip(me, i=0): P = me.ht.get(i) or me.ht.get(1 - i); return me.world(P[-1]) if P else me.at('brow')
def rub(me, n=1):                                   # a blade more stands up: a spark off its root
    if me.n < me.cap: me.n += n; x, y, h = me.world((me.tips[-1 - min(me.n - 1, len(me.tips) - 1)][1], -24)) if me.tips else (me.x, me.y, 26); me.c.burst('spark', x, y + 1, h, 3 + me.level, 1.6, lift=1.4, life=10)
def trail(me, every=5, size=None):                  # the dust he drags himself through; start it with c.go, it ends with me.dusty = False
    me.dusty = True
    while me.dusty:
        if abs(me.vx) + abs(me.vy) > .5: me.c.puff_dust(me.x - 12 * (me.vx > 0) + 12 * (me.vx < 0) + random.uniform(-3, 3), me.y + random.uniform(-3, 1), size or (6.5, 8, 9)[me.level - 1], -1 if me.vx > 0 else 1, 1, 18, z=-1)
        yield from wait(every)
class F(Foe):                                       # the kit's foe, and the crab's own jab played when it strikes
    def __init__(s, *a, **k): super().__init__(*a, **k); s.jabs = 0; s.charge = 0; s.c.each.append(s.arcs)
    def cell(s):
        if s.jabs > 0 and not s.big and s.stunned <= 0: q = CRAB('jab')[min(3, (16 - s.jabs) // 4)]; return Cell(q.flip().px if s.f < 0 else q.px)
        return super().cell()
    def tick(s): s.jabs -= 1; super().tick()
    def arcs(s, sc, t):                             # the charge he carries: one small bolt a blade, it jumps about on him
        if s.hidden: return
        for j in range(s.charge):
            k = (t + j * 5) // 3; a = (.7, 2.4, 1.57)[j % 3] + .5 * (noise2(k, j, 2) - .5); r = s.w + 1; b = (s.x + math.cos(a) * r, s.y - s.lift - s.high * .9 - math.sin(a) * r * .9); e = (b[0] + math.cos(a) * 7, b[1] - math.sin(a) * 8); px = {}; O = {q: 'o' for q in ribbon(jag(b, e, k, 2.4, 3.4), .8, .2, .4)}; O.update({q: 'W' for q in ribbon(jag(b, e, k, 2.4, 3.4), 0, 0)}); lay(px, O); show(sc, px, s.y, 3)
    def strikes(s, way, me, hard=.7):               # walks up, jabs, he flinches
        s.jabs = 16; s.held_ = True; yield from wait(7)
        if s.stunned <= 0 and not s.hidden: me.struck(way, hard)
        yield from wait(9); s.held_ = False
DOWN = (10, 15, 13)
class Pole:                                         # his horn, broken off, its point in the ground or in a foe: the break glows, the lightning wants it
    def __init__(s, c, me, i, x, y, host=None):
        s.c, s.L, s.x, s.y, s.host, s.i, s.t0, s.gone, s.me = c, me.level, x, y, host, i, c.t, False, me; s.lean = random.uniform(-.12, .12) - .2 * me.f; fern(c, x, y, 5 + s.L, s.L); c.thud(x, y, .5); c.each.append(s.draw)
        a, b, r = HORN[s.L][0][-1][-1]; k = 1.15; s.rows = [[((x - a) * k * .7, (b - y) * k, r) for x, y, r in B] for B in HORN[s.L][0]]; s.h = -b * k
    def at(s): return (s.host.x - 2 * s.host.f, s.host.y, s.host.high + 6 + s.host.lift) if s.host else (s.x, s.y, 0)
    def top(s): x, y, h = s.at(); return x + s.lean * s.h * .7 + 3, y, h + s.h * (.6 if not s.host else 1)
    def draw(s, sc, t):
        if s.gone or (s.host and s.host.hidden): return
        x, y, h = s.at(); k = t - s.t0; sh = (1, -1, 1, 0)[k] if k < 4 else 0; px = {}
        for B in s.rows:
            B = [(X - Y * s.lean + sh, Y, r) for X, Y, r in B]; lay(px, red.mass(B, STUFF[s.L], (-.2, -1.1), raw=False) if s.L else {})
            if s.L == 3: [px.update({(R(lerp(p[0], q[0], v / 5)), R(lerp(p[1], q[1], v / 5))): 'W' if (v + t // 2) % 4 else 's'}) for p, q in zip(B, B[1:]) for v in range(5)]
        px = {q: c_ for q, c_ in px.items() if q[1] <= 0}; T = (R(4 + s.lean * s.h), -R(s.h)); [px.update({(T[0] + u, T[1] + v): 'W' if (t // 2 + u) % 3 == 0 else 's' if v < 0 else 'o'}) for u, v in ((-1, 0), (0, 0), (1, 0), (0, -1), (-1, -1))]
        if t % 11 < 4: O = {q: 'o' for q in ribbon(jag(T, (T[0] + (-1) ** (t // 11) * 6, T[1] - 7), t // 2, 2.4, 3), .8, 0)}; O.update({q: 'W' for q in ribbon(jag(T, (T[0] + (-1) ** (t // 11) * 6, T[1] - 7), t // 2, 2.4, 3), 0, 0)}); lay(px, O)
        if not s.host: sc.flat(Cell({(u, v): 'g' for u in range(-7, 8) for v in range(-1, 3) if (u / 7) ** 2 + ((v - .5) / 2) ** 2 < 1}), x + 1, y)
        sc.put(Cell(px, True), x, y, lift=h, shadow=False, z=2 if s.host else 0)
    def shatter(s, late=20):
        if s.gone: return
        x, y, h = s.at(); s.gone = True; [s.c.pieces.append(Piece(p, x + mx, y + random.uniform(-2, 2), h - my, random.uniform(-2, 2), random.uniform(-.5, .5), random.uniform(1.5, 3), spin=.2, rest=30)) for p, mx, my in parts(Cell({q: v for B in s.rows for q, v in ink(red.mass(B, STUFF[s.L], (-.2, -1.1))).items()}), 5)]; s.c.burst('spark', x, y, h + s.h / 2, 10, 2.6, lift=1.6, life=14); s.me.grow[s.i] = -late
def between(c, p, q, r=9):                          # who stands on the line p to q
    o = []
    for f in c.foes:
        if f.hidden: continue
        dx, dy = q[0] - p[0], (q[1] - p[1]); L2 = dx * dx + dy * dy or 1; u = max(0, min(1, ((f.x - p[0]) * dx + (f.y - p[1]) * dy) / L2)); math.hypot(f.x - p[0] - dx * u, (f.y - p[1] - dy * u) * 1.3) <= r and o.append(f)
    return o
def wire(c, a, b, lv, w=.35, on=lambda: True, every=8, kill=3, skip=(), pin=False):      # a bolt that stays: it writhes, and who walks into it is burnt on it
    last = {}; seed = random.randrange(99)
    def d(sc, t):
        if not on(): return
        p, q = val(a), val(b); P = bolt(flatpt(p), flatpt(q), seed + t // 2, w + .3 * (t % 4 < 2), lv, 1, 8, 1 + lv, 4.5); show(sc, P, min(p[1], q[1]) + 2, 2)
        n = max(2, R(math.dist(p[:2], q[:2]) / 5)); sc.flat(Cell({(R(lerp(p[0], q[0], i / n)) + u, R(lerp(p[1], q[1], i / n)) + v): 's' for i in range(1, n) for u in range(-3, 4) for v in (-1, 0, 1) if noise2(i * 9 + u, v, t // 2) > .72}, True), 0, 0)
    def g():
        while on():
            for f in between(c, val(a), val(b), 8):
                if f not in skip and c.t - last.get(f, -99) >= every: last[f] = c.t; zap(c, f, lv, .6, 0 if pin else .5 * (1 if f.x > c.me.x else -1), .6, kill=f.hits + 1 >= kill and not f.big, rays=3); f.stunned = 60 if pin else f.stunned
            yield
    c.each.append(d); c.go(g())
class Cloud:                                        # his dust over the field: size 0 to 3, a size is one bolt; its shadow on the grass is the place it can strike
    W_ = (0, 17, 25, 33); H_ = (0, 6, 8, 10)
    def __init__(s, c, L, x, y): s.c, s.L, s.x, s.y, s.size, s.s, s.t0, s.lit = c, L, x, y, 0, 0., c.t, 0; c.each.append(s.draw)
    def up(s): return s.y - 21
    def draw(s, sc, t):
        s.s += max(-.09, min(.14, s.size - s.s)); s.lit -= 1
        if s.s < .12: return
        i = min(2, int(s.s)); w, h = lerp(s.W_[i], s.W_[i + 1], s.s - i), lerp(s.H_[i], s.H_[i + 1], s.s - i); sc.flat(Cell({(x, y): 'g' for x in range(-R(w), R(w) + 1) for y in range(-R(w * .3), R(w * .3) + 1) if math.hypot(x / w, y / (w * .3)) + .3 * soft(x * .8, y, 4) < 1.05}), s.x, s.y)
        n = 3 if s.lit > 0 else 1 if s.L > 1 and t % (26 - 5 * s.L) in (0, 1, 5, 6) else 0; sc.put(Cell(stormy(w, h, t, 6, n, max(0, .5 - s.s) * 1.2), True), s.x, s.y, lift=s.up(), shadow=False, z=12)
    def belly(s, x=None): return (max(s.x - s.W_[min(3, max(1, s.size))] * .6, min(s.x + s.W_[min(3, max(1, s.size))] * .6, x if x is not None else s.x)), s.y, s.up() + 2)
    def under(s): w = s.W_[max(1, R(s.s))]; return [f for f in s.c.foes if not f.hidden and math.hypot((f.x - s.x) / (w + 5), (f.y - s.y) / (w * .3 + 7)) <= 1]
