# mane_shell.py: set b of chapter mane. his own shape in black slag plates with nothing inside but fire light: it runs on alone and breaks. and the plates that bake on him
from magma_look import *
from arena import soft
class Shell(Melted):
    """part 1 head, neck, breast and forelegs, torn open behind; 2 to the hips, one wing; 3 the whole beast. built from his own cell, so it is him in every pose. gap 0 shut .. 1 wide; fire 0 .. 1; loose(): it comes apart"""
    def __init__(s, c, x, y, level, part=None, dir='right'):
        me = c.me; s.kind = 0; super().__init__(c, x, y, level, 'b', dir); c.me = me or s; s.kind = part or level; s.gap, s.fire, s.born, s.steps_, s.calm, s.wet = .35, 1., 1., False, False, False; s.dead = None; s.bits = []; s.last = {}; c.each.append(s.fall)
    def tick(s): me = s.c.me; super().tick()
    def seeds(s):                                   # the plates hang on his parts, so they go with them; few, large, unlike in size
        p = s.p; K = []; add = lambda x, y, w=1.: K.append((x, y, w)); T, N, H = p.trunk, p.neck, p.head; hw = s.spot('jaws')[0]
        add(hw - 5, H[1] + 3); add(H[0] + 3, H[1] + 9, .8); add(H[0] + 1, H[1] - 1, .9); add((N[0][0] + N[1][0]) / 2 - 3, N[1][1] + 1, 1.1); add(T[2][0] + 3, T[2][1] + 3, 1.2); add(T[1][0] - 1, T[1][1] + 3, 1.2); add(T[0][0], T[0][1] - 1, 1.1)
        for n in ('near', 'far', 'hnear', 'hfar'): x, y = s.spot(n); add(x, y - 3, 1.)
        for q in p.tips[::2]: add((q[0] + p.wrist[0]) / 2, (q[1] + p.wrist[1]) / 2)
        add(*p.tail[len(p.tail) // 2][:2]); return K
    def cell(s):
        hair, s.hair = s.hair, None; over, s.over = s.over, []; parts, s.parts = s.parts, {}; q = super().cell(); s.hair, s.over, s.parts = hair, over, parts
        if not s.kind: return q
        f = s.f; px = {(f * x, y): v for (x, y), v in q.px.items()}; t = s.c.t
        K = s.seeds(); out = {}; on = set(px)
        if s.dead is None: [on.add((x + a, y + b)) for x, y in px for a, b in ((1, 0), (-1, 0), (0, -1)) if y + b < 0]      # over his skin: a px bigger all round
        a = np.array([(k[0], k[1], k[2]) for k in K]); s.who = {}; g = .3 + .85 * s.gap; low = max(y for _, y in on); top = min(y for _, y in on); have = s.HAVE[s.kind]; rag = (2.6, 1.6, 0)[s.kind - 1]
        for x, y in on:
            jx, jy = x + 2.6 * (soft(x + 60, y + 60, 4) - .5), y + 2.6 * (soft(x + 90, y + 20, 5) - .5); d = np.hypot(a[:, 0] - jx, a[:, 1] - jy) - 2 * a[:, 2]; i, i2 = np.argsort(d)[:2]; far = (d[i2] - d[i]) * .5 * (d[i2] + d[i] + 4) / max(3, math.dist(a[i, :2], a[i2, :2])); edge = any((x + u, y + v) not in on for u, v in ((1, 0), (-1, 0), (0, 1), (0, -1))); v = px.get((x, y), 'k')
            s.who[x, y] = i; deep = (y - top) / max(1, low - top); fire = .8 * soft(x * .8 + 200, y * .55 + t * 1.3, 9) + .45 * deep + .3 * s.fire - .22; limb = y > (-7, -8, -9)[s.level - 1]
            if edge: out[x, y] = 'k'; continue                  # the whole of his outline, always
            head = i < 3 and y > s.spot('brow')[1] + 1
            if head and v in 'soW' and not s.dead: out[x, y] = 's' if v != 'o' else 'o'; continue      # what burns in his own head: eye and throat
            if i not in have and far > 1.5 + .9 * noise2(x // 3, y // 2, 6) and not limb:       # no plate here, only the bars between: one looks in, dark behind, fire from the ground up
                out[x, y] = 's' if fire > .92 else 'o' if fire > .7 else 'r' if fire > .5 else 'w'; continue
            if far < g and not limb and not head and i in have and i2 in have: out[x, y] = 's' if fire > .8 else 'o' if fire > .42 else 'r'; continue
            lit = (x, y - 1) not in on or px.get((x, y - 1), 'k') == 'k'; out[x, y] = 'b' if lit and v in 'sWo' else 'n' if lit or v in 'sour' and noise2(x // 2, y // 2, 8) > .3 else 'k'
        s.last = out; return Cell({(f * x, y): v for (x, y), v in out.items()}, True)
    HAVE = {1: {0, 1, 2, 4, 7, 8, 9, 10}, 2: {0, 1, 2, 3, 4, 6, 7, 8, 9, 10, 12}, 3: set(range(40))}      # the plates that are there: 1 a torn cage, 2 half shut, 3 all of him
    JOIN = ((0, 1, 2), (3,), (4,), (5,), (6,), (7, 8), (9, 10))
    def loose(s, way=1.6, up=2.2, keep=1.):         # it breaks: every plate flies its own way, hot side seen by turns, falls, lies, goes out
        s.gap = .3; s.cell(); s.dead = s.c.t; s.c.until = s.c.t + 46; s.hidden = True; r = random.Random(5); G = {}
        J = {i: n for n, k in enumerate(s.JOIN) for i in k}; [G.setdefault(J.get(i, i), {}).__setitem__(c, s.last[c]) for c, i in s.who.items() if i in s.HAVE[s.kind]]
        for i, g in G.items():
            if len(g) < 3: continue
            cx, cy = sum(c[0] for c in g) / len(g), sum(c[1] for c in g) / len(g); s.bits.append(dict(px={(fl(x - cx), fl(y - cy)): v for (x, y), v in g.items()}, x=s.x + s.f * cx, y=s.y + r.uniform(-4, 5), up=max(2, s.m['lift'] - cy), vx=s.f * way * r.uniform(.5, 1.7) + (cx - 0) * .05 * s.f, vy=r.uniform(-.5, .5), vu=up * r.uniform(.5, 1.5) + (-cy - 14) * .07, a=0., va=r.uniform(-7, 7), t=0))
    def fall(s, sc, t):
        s.dead is None and glow(sc, s.x, s.y, 20 + 3 * s.kind, 1, 1, s.c)
        for b in s.bits:
            b['t'] += 1
            if b['up'] > 0 or b['vu'] > 0: b['x'] += b['vx']; b['y'] += b['vy']; b['up'] += b['vu']; b['vu'] -= .36; b['a'] += b['va']; b['up'] <= 0 and b.update(up=0, vu=0, land=t, a=b['a'])
            age = t - b.get('land', t); a = math.radians(b['a']); ca, sa = math.cos(a), math.sin(a); g = {}; R = 15
            for x in range(-R, R + 1):
                for y in range(-R, R + 1):
                    v = b['px'].get((fl(x * ca + y * sa), fl(-x * sa + y * ca)))
                    if v is None or age and noise2(x, y, 2) < (age - 9) / 13: continue
                    g[x, y] = {'s': 'o', 'o': 'r', 'r': 'w'}.get(v, 'k') if age > 12 else v
            for c in [c for c in g if any((c[0] + u, c[1] + v) not in g for u, v in ((1, 0), (-1, 0), (0, 1), (0, -1)))]: g[c] = 'k' if g[c] in 'wkn' or age > 8 else g[c]
            sc.flat(Cell({(x, 0): 'g' for x in range(-3, 4)}), fl(b['x']), fl(b['y'])) if not age else None
            sc.put(Cell(g, True), fl(b['x']), fl(b['y']), lift=b['up'], shadow=False, z=2 if not age else -200)
        s.bits = [b for b in s.bits if t - b.get('land', t) < 23]
class Coat:
    """what has baked on him so far: the plates of his own shell, laid over him. on: the numbers of the plates (0 snout 1 jaw 2 brow 3 neck 4 breast 5 flank 6 hip 7 near 8 far foreleg ..). gap: light in its cracks. bake(i): one more, hot first"""
    def __init__(s, c, me, on=()): k = c.me; s.me, s.on, s.gap, s.new = me, set(on), .1, {}; s.ghost = Shell.__new__(Shell); a, e = list(c.acts), list(c.each); s.ghost.__init__(c, me.x, me.y, me.level, 3); c.acts[:] = a; c.each[:] = e; c.me = k; me.over.append(s.px)
    def bake(s, *i): s.on |= set(i); s.new.update({j: s.me.c.t for j in i})
    def px(s, me):
        if not s.on or me.dir not in ('right', 'left'): return {}
        g = s.ghost; g.m, g.dir, g.gap = me.live(), 'right', s.gap; g.cell(); t = me.c.t; o = {}
        for c, i in g.who.items():
            if i in s.on: 
                a = t - s.new.get(i, -99); v = g.last[c]; h = a / 11 + .9 * soft(c[0] + 50, c[1] + 50, 3) - .22; rag = noise2(c[0], c[1] // 2, i) if a <= 14 else 0      # it comes out of the melt: torn at its edge, black skins and cracks on it from the first frame
                if a <= 14 and any(g.who.get((c[0] + u, c[1] + w), i) != i for u, w in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    if rag > .3 - a * .02: o[c] = 'k'
                    continue
                crack = a <= 14 and abs(soft(c[0] * 1.1 + 20, c[1] * 1.6 + 70, 4) - .5) < .07; o[c] = v if a > 14 or v == 'k' or h > .7 else 'k' if crack else 's' if h < .1 else 'o' if h < .36 else 'r'
        return o
class Prints:                                       # where the shell trod: pads and claws burnt into the grass, hot, black, gone
    def __init__(s, c, L): s.c, s.L, s.K, s.n = c, L, [], 0; c.each.append(s.draw)
    def tread(s, x, y, f=1): s.n += 1; s.K.append((fl(x), fl(y) + (1 if s.n % 2 else -3), f, s.c.t, s.n))
    def draw(s, sc, t):
        g = {}
        for x, y, f, t0, n in s.K:
            a = t - t0; w = 2 + (s.L > 1)
            if a > 44: continue
            for dx in range(-w - 1, w + 5):
                for dy in range(-2, 3):
                    pad = (dx / (w + .4)) ** 2 + (dy / 1.7) ** 2 < 1; claw = dx in (w + 2, w + 3) and dy in (-2, 0, 2) and dx - w - 2 <= (dy == 0)
                    if not (pad or claw) or noise2(dx, dy, n) < (a - 28) / 16: continue
                    h = a / 20 + .5 * noise2(dx, dy, n + 4) + (.25 if claw else 0); g[x + f * dx, y + dy] = 's' if h < .4 else 'o' if h < .65 else 'r' if h < .95 else 'w' if h < 1.2 else 'k'
        s.K = [k for k in s.K if t - k[3] <= 44]; g and sc.flat(Cell(g), 0, 0)
class Slab:
    """a plate of his coat thrown: angular, black, a lit rim, its hot side ahead, a torn hot streak behind it while it flies; it bites into the grass with one corner, stands there, crumbles. way in degrees on the ground, far px"""
    def __init__(s, c, x, y, up, f, way, far, size=1., seed=1, wait=0, met=None, do=None, burst=None):
        r = random.Random(seed); a = math.radians(way); s.c, s.x, s.y, s.up, s.f, s.wait, s.met, s.do, s.burst = c, x, y, up, f, wait, met, do, burst; s.n = 9; s.vx, s.vy = f * math.cos(a) * far / 9, math.sin(a) * far / 9 * .8; s.vu = (3 - up) / 9 + .18 * 4.5; s.g = .18; s.a, s.va = r.uniform(-30, 30), r.choice((-1, 1)) * r.uniform(13, 21); s.t = 0; s.down = None; s.seed = seed; s.was = []
        s.P = [(math.cos(math.radians(q + r.uniform(-14, 14))) * 7.6 * size * k, math.sin(math.radians(q + r.uniform(-14, 14))) * 5.4 * size * k) for q, k in ((0, 1.15), (68, .95), (138, 1.05), (205, .9), (285, 1.05))]; c.each.append(s.draw)
    def draw(s, sc, t):
        if s.wait > 0: s.wait -= 1; return
        age = 0 if s.down is None else t - s.down
        if age > 34: return
        if s.down is None:
            s.was.append((s.x, s.y - s.up)); s.x += s.vx; s.y += s.vy; s.up += s.vu; s.vu -= s.g; s.a += s.va; s.t += 1
            for f in s.c.foes:
                if s.met is not None and f not in s.met and not f.hidden and abs(f.x - s.x) < 13 and abs(f.y - s.y) < 8: s.met.add(f); s.do(f, s); s.vx *= .35; s.vy *= .35
            if s.t >= s.n or s.up <= 1: s.down = t; s.up = 0; s.a = 62 * s.f + (s.seed * 37 % 40) - 20; s.c.thud(s.x, s.y, .5); s.burst and s.burst(s)
        a = math.radians(s.a); Q = [(x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)) for x, y in s.P]; g = {}; hotq = 1 if not age else max(0, 1 - age / 16)
        for x in range(-12, 13):
            for y in range(-12, 13):
                d = min(((q[0] - p[0]) * (y - p[1]) - (q[1] - p[1]) * (x - p[0])) / max(.1, math.dist(p, q)) for p, q in zip(Q, Q[1:] + Q[:1]))
                if d < 0: continue
                e = x * s.f * .5 + 2.6 - abs(y) * .2 if not age else y * .6; crack = abs(x * math.sin(a + .9) - y * math.cos(a + .9) - 1) < .75; v = 'k' if d < 1 and y > -1 else 'b' if d < 1.9 and y < 0 else 'n' if y < -1.5 else 'k'
                if hotq > .2 and (crack or e > 4.2 + 1.5 * noise2(x, y, s.seed)): v = 's' if hotq > .7 and e > 4.8 else 'o' if hotq > .5 else 'r'
                elif crack: v = 'w'
                g[x, y] = v
        if age: base = max(y for x, y in g) - 3; g = {(x, y - base): v for (x, y), v in g.items() if y - base <= 0 and noise2(x, y, 5) > (age - 20) / 14}
        elif len(s.was) > 1:
            (x0, y0) = s.was[max(0, len(s.was) - 3)]; x1, y1 = s.x, s.y - s.up; T = {}
            for i in range(24):
                k = i / 23; h = 3.4 * k ** .8
                for e in range(-4, 5):
                    if abs(e) <= h and noise2(i // 2, e, s.t) > .5 - .5 * k: T[fl(lerp(x0, x1, k)), fl(lerp(y0, y1, k)) + e] = 's' if k > .75 and abs(e) < 2 else 'o' if k > .45 else 'r'
            sc.put(Cell({(x - fl(s.x), y - fl(s.y)): v for (x, y), v in ink(T).items()}, True), fl(s.x), fl(s.y), shadow=False, z=1.5)
        sc.flat(Cell({(x, 0): 'g' for x in range(-5, 6)}), fl(s.x), fl(s.y)); sc.put(Cell(ink(g) if g and not age else g, True), fl(s.x), fl(s.y), lift=s.up, shadow=False, z=2 if not age else -.2); age < 12 and glow(sc, s.x, s.y, 9, .8, s.seed, s.c)
