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
        s.gap = .3; s.cell(); s.dead = s.c.t; s.hidden = True; r = random.Random(5); G = {}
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
                    if v is None or age and noise2(x, y, 2) < (age - 26) / 26: continue
                    g[x, y] = {'s': 'o', 'o': 'r', 'r': 'w'}.get(v, 'k') if age > 12 else v
            for c in [c for c in g if any((c[0] + u, c[1] + v) not in g for u, v in ((1, 0), (-1, 0), (0, 1), (0, -1)))]: g[c] = 'k' if g[c] in 'wkn' or age > 8 else g[c]
            sc.flat(Cell({(x, 0): 'g' for x in range(-3, 4)}), fl(b['x']), fl(b['y'])) if not age else None
            sc.put(Cell(g, True), fl(b['x']), fl(b['y']), lift=b['up'], shadow=False, z=2 if not age else -200)
        s.bits = [b for b in s.bits if t - b.get('land', t) < 52]
class Coat:
    """what has baked on him so far: the plates of his own shell, laid over him. on: the numbers of the plates (0 snout 1 jaw 2 brow 3 neck 4 breast 5 flank 6 hip 7 near 8 far foreleg ..). gap: light in its cracks. bake(i): one more, hot first"""
    def __init__(s, c, me, on=()): k = c.me; s.me, s.on, s.gap, s.new = me, set(on), .1, {}; s.ghost = Shell.__new__(Shell); a, e = list(c.acts), list(c.each); s.ghost.__init__(c, me.x, me.y, me.level, 3); c.acts[:] = a; c.each[:] = e; c.me = k; me.over.append(s.px)
    def bake(s, *i): s.on |= set(i); s.new.update({j: s.me.c.t for j in i})
    def px(s, me):
        if not s.on or me.dir not in ('right', 'left'): return {}
        g = s.ghost; g.m, g.dir, g.gap = me.live(), 'right', s.gap; g.cell(); t = me.c.t; o = {}
        for c, i in g.who.items():
            if i in s.on: a = t - s.new.get(i, -99); v = g.last[c]; h = a / 11 + .7 * soft(c[0] + 50, c[1] + 50, 3) - .25; o[c] = v if a > 14 or v == 'k' and a > 1 or h > .75 else 's' if h < .12 else 'o' if h < .42 else 'r'     # it comes out of the melt: hot in patches, black at its edge at once
        return o
