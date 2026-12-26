"""paws_held: what set a, It Stays Under Me, is made of: his far arm short and red on top, the one that lies under the paw with its head out before the toes, how it breaks there, furrows"""
from paws_moves import *
from show import parts as show_parts
class FeetA(Feet):
    """a's own: the far arm starts below the chest and is as long as the near one; lane: a paw set down on one who lies n px further up the view"""
    def __init__(s, me): super().__init__(me, 'a'); s.lane = {}; s.steps = me.step; me.step = s.step if me.level > 1 else me.step; s.R = dict(me.rest); me.c.each.append(s.breathes)
    def breathes(s, sc, t):                          # seen from ahead or behind he breathes with his shoulders, then shifts his weight
        me = s.me; R = s.R
        if me.calm or me.level == 1 and me.dir in ('up', 'down'): k = 0 if me.dir in ('left', 'right') else math.sin(t / (11 if me.level == 1 else 18) * math.tau); me.rest['chest'] = (R['chest'][0], R['chest'][1] + (2.1 - .4 * me.level) * k); me.rest['head'] = (R['head'][0], R['head'][1] + (2.7 - .5 * me.level) * k); me.m.update({n: me.rest[n] for n in ('chest', 'head')} if me.level == 1 and me.dir in ('up', 'down') else {})
    def one(s, px, n, far=False, hind=False):
        x, y = s.spot(n); up = max(0, -y - s.lane.get(n, 0)); hold = n in s.lane; s.put(px, side(s.kind, s.L, min(up, 3.4) if hold else up, far, hind, 1.12 if up > 2 or hold else 1.16 if s.L == 3 and not hind else 1, s.me.c.t, s.heat), x - 1, y)
    def arm(s, px, p, n, far=False):
        x, y = s.spot(n); S = p.trunk[-1]; w = (2.5, 3., 3.5)[s.L - 1]; r = red.AGE[s.L]; a = (S[0] + (2 if far else 0)) * r[0], (S[1] + (8 if far else 4)) * r[1]; h = HAND['a'][s.L - 1] * 1.2; b = lerp(a[0], x - 1, .5) - (1.5 if not far else -1), lerp(a[1], y - h, .5) + (2 if far else 0)
        g = {}; red.lay(g, flesh([(*a, w * 1.15), (*b, w), (x - 1.4, y - h * 1.5, w * .95), (x - 1, y - h, w)], 'rwk', (-.2, -.8), 7, True))
        if far: g = {q: v if v != 'r' or any(g.get((q[0], q[1] - i), 'k') == 'k' for i in (1, 2, 3, 4)) else 'w' for q, v in g.items()}
        red.lay(px, {q: v for q, v in g.items()})
    def step(s, x, y, size=1.0):                    # 2: a nick in the turf before each forepaw, 3: four scores, long, uneven; the grass closes them
        me = s.me; lv = me.level; me.level = min(2, lv); s.steps(x, y, size * lv / me.level); me.level = lv; t0 = me.c.t; f = me.f; L = s.L
        if me.dir not in ('left', 'right') or (x - me.x) * f < 4: return
        rows = ((0, 9, -5), (3, 6, -2)) if L == 2 else ((-3, 10, -4), (0, 18, -9), (3, 14, -5), (6, 8, -1)); g = {(f * (o + i), j + (i > n * .6) * (1 if j > 0 else 0)): 'k' if i < n * .75 else 'w' for j, n, o in rows for i in range(n)}
        me.c.each.append(lambda sc, t: t - t0 < 26 and sc.flat(Cell({q: v for q, v in g.items() if noise2(*q, 3) > (t - t0 - 12) / 14}), x + 5 * f, y)); L == 3 and me.c.burst('dirt', x + 4 * f, y, 1, 3, 1.2, 180 if f > 0 else 0, 70, lift=1.2, shape='chip', rest=8, glow=False)
class Held:
    """a small one under his paw: it was running, so its head, claws, forelegs stick out before the toes and kick, its rear is dark under the paw. sink px of it are in the sods: the count"""
    def __init__(s, c, f, me, name='near'): s.c, s.f, s.me, s.name, s.sink, s.alive, s.white = c, f, me, name, 2, True, 2; f.hidden = True; c.each.append(s.draw)
    def draw(s, sc, t):
        if not s.alive: return
        f = s.f; w = s.me.f; K = CRAB('walk'); u = (t + 5 * (s.name == 'far')) % 22; q = K[(t // 2 if u < 14 else 0) % len(K)]; q = q.flip() if w < 0 else q; k = round(s.sink); s.white -= 1; bob = (0, 1, 2, 1)[t // 2 % 4] if u < 14 else 0
        far, nearer = pit(12, k / 3.2, 4 + (s.name == 'far')); sc.flat(Cell(far), f.x + 3 * w, f.y - 1); g = {}
        for (a, b), v in q.px.items():
            y = b + k - (bob if a * w > 1 else 0)
            if y <= 1: g[a, y] = ('W' if s.white > 0 and v != 'k' else v) if a * w > -6 else 'k' if v in 'kn' or a * w > -8 else 'w'
        sc.put(Cell(g), f.x, f.y, shadow=False, z=-1); sc.put(Cell({(a, b): v for (a, b), v in nearer.items() if a * w > -7}, True), f.x + 3 * w, f.y, shadow=False, z=1)
    def end(s): s.alive = False; s.me.F.lane.pop(s.name, None)
def runs(c, f, way, n=8):                            # it sees the paw go up, stops, turns its back, two steps
    f.way = None; f.stunned = 0; yield; yield
    f.dir = 'right' if way > 0 else 'left'; f.way = lambda: None
    for i in range(n - 2):
        if f.hidden: return
        f.x += .7 * way; f.steps += 2; yield
def pinA(c, me, f, quick=8):
    """he rears, it turns to run, the paw comes down on its rear"""
    keep = f.x; f.x += .7 * me.f * (quick - 2); go = reach_to(me, f.x - 15 * me.f, ONA); f.x = keep; c.scripts.append(runs(c, f, me.f, quick)); yield from me.play(Key(UP, quick, go * .5, 'both')); f.way = None; cut(me, 'near'); go = reach_to(me, f.x - 15 * me.f, ONA); me.F.lane['near'] = 0; yield from me.play(Key(ONA, 3, go, 'hang')); me.smear_off()
    P = Held(c, f, me); struck_(c, f); c.jolt = 3; turf(c, f.x + 12 * me.f, f.y, 7, 6, 2, 1.6, 1.8); c.burst('spark', f.x + 6 * me.f, f.y, 6, 6, 2.2, lift=1.3, life=12); return P
ONA = dict(hip=(-1, 1), chest=(0, -4), head=(-3, -4), fn=(20, 8), ff=(1, 0), hn=(-2, 0), wing=.2, tail=.2)
def press_(k, x=0): return {**ONA, 'hip': (3 + k, -2 * k), 'chest': (3 + 2 * k, -2 + 2.6 * k), 'head': (2 + k, -1 + 1.5 * k), 'fn': (20 + x, 8 - 3 * k), 'wing': .5 + .3 * k, 'tail': .6, 'grin': 1}
def lift_(k, x=0): return {**ONA, 'hip': (0, 1), 'chest': (-1 + k, -7), 'head': (-4, -5), 'fn': (20 + x, 8 - 3 * (k - 1)), 'wing': .7, 'tail': -.3, 'grin': 0}
def leans(c, me, k, Ps, far=None):
    """one stage: the shoulders go up, the weight comes down, his jaws over it; 3 px of it go into the sods. far(k): the other paw's place"""
    go = lambda p, kk: reach_to(me, Ps[0].f.x - 15 * me.f, p)
    p = {**lift_(k), **(far(k - 1) if far else {})}; yield from me.play(Key(p, 5, go(p, k), 'both')); p = {**press_(k), **(far(k) if far else {})}; a = Ps[0].sink; g = me.play(Key(p, 3, go(p, k), 'hang'))
    for i in range(3): next(g); [setattr(P, 'sink', lerp(a, 2 + 3 * k, (i + 1) / 3)) for P in Ps]; yield
    next(g, None)
    for P in Ps: struck_(c, P.f); P.white = 2; turf(c, P.f.x + 6 * me.f, P.f.y + 1, 9, 6 + 2 * me.level, k, 1.5, 1.8); c.burst('spark', P.f.x + 8 * me.f, P.f.y, 6, 5, 2, lift=1.2, life=10)
    stage(k); c.jolt = 1 + k; yield from me.play(Key({**p, 'head': (p['head'][0], p['head'][1] + 2)}, 3))
def squirt(c, P, n=8):
    """it breaks under the paw: its parts come out to both sides from under it, low, behind the paw, never on it"""
    f = P.f; w = P.me.f; P.end(); f.hidden = False; f.stunned = 0; f.flash = 0; q = f.cell(); f.hidden = True; f.way = None
    for i, (px, mx, my) in enumerate(sorted(show_parts(q, n, 3), key=lambda p: p[1])):
        side_ = -1 if i < n * .4 else 1; p = Quick(px, f.x - 7 * w + side_ * random.uniform(9, 13), f.y - random.uniform(1, 3), random.uniform(1, 5), side_ * random.uniform(1.6, 3.6), random.uniform(-.5, .3), random.uniform(.6, 1.9), g=.4, spin=random.choice((-.15, .15, .2)), rest=16, bounce=0, z=-9); c.pieces.append(p)
    for s_ in (0, 180): c.burst('ember', f.x - 7 * w + (12 if not s_ else -12), f.y - 1, 2, 6, 2.6, s_, 40, lift=.8, life=14); c.burst('dirt', f.x - 7 * w + (16 if not s_ else -14), f.y - 2, 1, 3, 2.4, s_, 40, lift=1., shape='chip', rest=10, glow=False)
def crush(c, me, Ps, far=None):
    p = {**lift_(3), **(far(2) if far else {}), 'grin': 1}; yield from me.play(Key(p, 5, 0, 'both')); q = {**press_(2.4), 'chest': (9, 5), 'head': (5, 5), 'fn': (21, 0), **({'ff': (far(3)['ff'][0], far(3)['ff'][1] - 2)} if far else {})}; yield from me.play(Key(q, 2, reach_to(me, Ps[0].f.x - 12 * me.f, q), 'hang'))
    for P in Ps: struck_(c, P.f); squirt(c, P); hole(c, P.f.x, P.f.y, 24)
    c.jolt = 5; c.stop = 3; yield from me.play(Key({**q, 'head': (5, 7)}, 3)); yield from wait(4)
def steps_back(c, f, n=9, px=8):                     # its face to him, a step
    x = f.x + px * (1 if f.x > c.me.x else -1); f.way = None; f.dir = 'left' if f.x > c.me.x else 'right'; f.stunned = 0; a = f.x; old = f.cell
    f.way = lambda: None
    for i in range(n): f.x = lerp(a, x, ease01((i + 1) / n)); f.steps += 2; yield
    f.way = None
def furrows(c, x, y, way, long, seed=1, life=46):
    """four claws let the ground go: four furrows run out, unlike in length and start, earth thrown at their heads; -> fn(t) how far the longest is"""
    t0 = c.t; R = [(-5, -.15, .66, 13), (-2, -.03, 1., 1), (2, .05, .84, 7), (5, .11, .5, 17)]; V = 9.; G = []
    for j, s_, k, o in R:
        g = {}
        for i in range(int(long * k)):
            u = i / (long * k); w = (2.6 if k > .8 else 1.8) * (1 - u) ** .5 * min(1, (i + 2) / 14) * (1 if soft(i * .5, j, seed) > .2 else .4); yy = j + s_ * i + 1.3 * math.sin(i * .11 + j)
            for e in range(px_(yy - w * .5), px_(yy + w) + 1): g[way * (i + o), e] = (i + o, 'k' if e <= yy + w * .3 else 'w')
            if noise2(i // 3, j, seed) > .55: g[way * (i + o), px_(yy - w * .5) - 1] = (i + o, 'l' if noise2(i, j) > .4 else 'u')
        G.append(g)
    def d(sc, t):
        a = t - t0
        if a > life: return
        for g, (j, s_, k, o) in zip(G, R):
            head = min(a * V, long * k); sc.flat(Cell({q: v for q, (i, v) in g.items() if i - o <= head and noise2(*q, 7) > (a - life + 13 - i * .04) / 13}), x, y)
            if a * V < long * k: hx = x + way * (o + head); hy = y + j + s_ * head; c.burst('dirt', hx, hy, 1, 1 + a % 2, 1.5, 0 if way > 0 else 180, 70, lift=1.9, shape='chip', rest=12, glow=False)
    c.each.append(d); return lambda t: (t - t0) * V
