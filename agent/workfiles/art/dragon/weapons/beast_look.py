# beast_look.py: how the beast is carried. Worm: its body as points on springs, the head last to stop; REST: where they are in his own frame (he looks right, feet at 0), head first, his mouth last
from exhale_shapes import *
from beast_ink import whole, along, px_of, ROOT, COMB, RIBBON, RIBS, FOLD
KIND = dict(a='Bones in the Fire', b='Smoke and Ember', c='One Long Flame')
# (where he looks, level) -> points, look of the head, crown side, girth, size of the head
REST = {
 'a': {('side', 3): ([(12, -50), (4, -54), (-5, -50), (-8, -41), (-4, -32), (4, -23), (17, -17)], -4, 1, 5.2, .86), ('side', 2): ([(10, -42), (3, -46), (-5, -43), (-7, -35), (-3, -27), (4, -19), (13, -18)], -4, 1, 3.9, .68),
       ('down', 3): ([(10, -50), (1, -54), (-9, -50), (-11, -40), (-3, -31), (5, -22), (3, -11)], 4, 1, 5.2, .86), ('down', 2): ([(8, -46), (0, -50), (-8, -46), (-10, -38), (-3, -30), (4, -22), (3, -15)], 4, 1, 3.9, .68)},
 'b': {('side', 3): ([(21, -39), (12, -40), (4, -34), (-4, -28), (-13, -24), (-24, -22), (-36, -17), (-49, -20)], -2, 1, 4., .86), ('side', 2): ([(17, -35), (10, -36), (3, -30), (-3, -25), (-11, -21), (-20, -19), (-29, -14), (-39, -17)], -2, 1, 3.2, .7),
       ('down', 3): ([(18, -39), (10, -41), (1, -36), (-7, -29), (-15, -24), (-25, -22), (-35, -17), (-46, -19)], 4, 1, 4., .86), ('down', 2): ([(15, -36), (8, -37), (1, -32), (-6, -26), (-13, -21), (-21, -19), (-29, -14), (-38, -16)], 4, 1, 3.2, .7)},
 'c': {('side', 3): ([(15, -45), (7, -47), (1, -41), (5, -31), (13, -23), (11, -13), (1, -13), (-10, -25), (-21, -34), (-32, -36), (-42, -29)], -8, 1, 4.2, .86), ('side', 2): ([(12, -42), (5, -44), (0, -38), (3, -30), (10, -22), (8, -13), (0, -14), (-9, -24), (-18, -31), (-27, -32), (-35, -26)], -8, 1, 3.4, .68),
       ('down', 3): ([(15, -45), (6, -48), (-1, -41), (5, -32), (14, -24), (8, -9), (-6, -8), (-16, -20), (-25, -32), (-35, -35), (-44, -28)], -8, 1, 4.2, .86), ('down', 2): ([(12, -44), (4, -46), (-1, -39), (4, -31), (11, -20), (6, -9), (-5, -9), (-13, -20), (-21, -31), (-29, -33), (-36, -27)], -8, 1, 3.8, .68)}}
NEAR = dict(a=(9, 9), b=(9, 9), c=(.56, 1.1))        # which stretch of the body lies before him, of its length from the head
def lies(me, L):
    """how One Long Flame hangs on him, from its head to his mouth, on the spots of whatever body he has: out of the jaws, down before his breast, round behind the neck and up over the crown (his word: only through the mouth, never through his head)"""
    (x, y), T, (nx, ny) = me.spot('maw'), me.spot('horn')[1], me.spot('nape'); g = (0, .82, 1)[L - 1]
    if me.dir == 'up': return [(-11 * g, T - 19 * g), (-6 * g, T - 21 * g), (-1 * g, T - 21 * g), (4 * g, T - 17 * g), (5 * g, T - 12 * g), (4 * g, T - 7 * g), (2 * g, T - 3 * g), (1, T), (0, T + 3), (0, T + 6)]
    if me.dir == 'down': return [(11 * g, T - 18 * g), (3 * g, T - 21 * g), (-5 * g, T - 16 * g), (-1 * g, T - 7 * g), (10 * g, T - 4 * g), (20 * g, T + 3 * g), (22 * g, y + 1), (14 * g, y + 9 * g), (5 * g, y + 8 * g), (x, y)]
    return [(x - 8 * g, T - 16 * g), (nx - 1, T - 18 * g), (nx - 10 * g, T - 11 * g), (nx - 12 * g, ny - 3 * g), (nx - 7 * g, ny + 8 * g), (nx + 2, ny + 14 * g), (x - 4, y + 12 * g), (x + 6 * g, y + 8 * g), (x + 6 * g, y + 1), (x, y)]
OUT1 = dict(side=[(9, -12), (4, -13), (5, -5), (0, 0)], down=[(13, -6), (8, -9), (5, -1), (0, 0)])      # 1, from his mouth: it slips out between the teeth and stands before his nose, slips in again
def me_at(me): return me.at('maw')
class Worm:
    """s.T: where its points want to be, in his frame; s.world: they are px of the view instead. s.stiff 1: they are there at once. s.cut: how much of it, from the head on, is before him (0 none .. 1 all)"""
    def __init__(s, me, kind, z=1.5):
        s.me, s.c, s.kind, s.L = me, me.c, kind, me.level; s.P = None; s.jaw = .12; s.look = 0.; s.up = 1; s.r = 5.; s.size = .8; s.stiff = 0.; s.world = False; s.body = 1; s.leap = None; s.near = NEAR[kind]; s.on = True; s.rest = True; s.sway = 1.; s.cut = 0.; s.z = z; s.thin = 0.; s.headless = False; s.seed = 3; s.i = 0; s.snap = 0; s.gape = 0.; s.y0 = None; s.k = 1.; s.last = None; s.c.each.append(s.draw)
    def settle(s):
        me, L, t = s.me, s.L, s.now; w, v = math.sin(t * .0982), math.sin(t * .0491 + 1); hx, hy = me.m['chest'][0] + me.m['head'][0] * .4, me.m['chest'][1] + me.m['head'][1] * .4 - me.m['lift']
        if L == 1:
            mx, my = me.spot('maw'); hx = hy = 0; T = [(mx + a, my + b) for a, b in OUT1['down' if me.dir == 'down' else 'side']]; look, up = -4, 1; u = ((t + 14) % 104) / 104; s.k = EASE['both'](min(1, max(0, u / .12))) if u < .8 else 1 - EASE['into']((u - .8) / .08) if u < .88 else 0.; k = max(.02, s.k); m = np.array(T[-1], float)
            s.T = [tuple(m + (np.array(p) - m) * k * (1 + .06 * w)) for p in T]; s.T = [(a + hx, b + hy + 1.2 * v * (1 - i / (len(T) - 1))) for i, (a, b) in enumerate(s.T)]; s.look = look + 16 * math.sin(t * .14) * (k > .9); s.r = 2.1 * k; s.size = .5 * k; s.up = up; s.jaw = .2 + .25 * max(0, math.sin(t * .2)); s.cut = 1.; s.off = me.dir == 'up' or s.k < .15; return
        T, look, up, s.r, s.size = REST[s.kind]['side' if me.side else 'down', L]; b = me.dir == 'up'; own = s.kind == 'c'; T = lies(me, L) if own else T; hx, hy = (0, 0) if own else (hx, hy); n = len(T) - 1; T = [((-x if b and not own else x) + hx * (1 - .2 * i / n) + (1.7 * w if i < 2 else .7 * w) * (i < n), y + hy + 1.5 * math.sin(t * .0982 - i * .8) * (i < n)) for i, (x, y) in enumerate(T)]
        s.T = T; s.up = -up if b else up; s.body = 1; s.look = (180 - look if b else look) + 5 * v; s.cut = 1. if b and s.kind != 'b' else 0.; s.off = False
        q = t % 97; s.jaw = .12 + .16 * max(0, math.sin(t * .0491)); 
        if 60 <= q < 70: s.jaw = (.3, .6, .9, .95, .1, 0, 0, .1, .1, .1)[q - 60]      # it snaps at a spark
        if q == 63 and s.P is not None: x, y = s.P[0]; s.c.burst('ember', x, me.y, me.y - y + 3, 3, 1.1, lift=1, life=14)
    @property
    def now(s): return s.pre + s.c.t if s.leap is None or s.c.t < s.leap[0] else s.c.t - s.leap[1]
    held = -9; pre = 0; rows = None; first = None; comb = 1.; root = .5; back = None; tied = False; ribbon = False; ribs = 1.; fold = False
    def aim(s):
        if s.back: s.back(s); return
        if s.P is None and s.rest and s.L > 1:                 # as if it had hung there for a while: so the last frame meets the first
            s.settle(); s.P = np.array(s.T, float) * (s.me.f, 1) + (s.me.x, s.me.y); s.V = s.P * 0
            for s.pre in range(-24, 0): s.aim()
            s.pre = 0
        if s.rest: s.settle()
        f = s.me.f; T = np.array(s.T, float)
        if not s.world: T = T * (f, 1) + (s.me.x, s.me.y)
        if s.P is None or len(s.P) != len(T): s.P = T.copy(); s.V = T * 0; return
        n = len(T); k = np.linspace(.42, .85, n)[:, None] if s.rest or not s.stiff else np.full((n, 1), s.stiff); d = T - s.P
        if s.rest: s.V = s.V * .52 + d * k * .42; s.P = s.P + s.V; s.P[-1] = T[-1]
        if s.tied: s.P[-1] = T[-1] = s.tied()
        if s.rest and s.first is None and not s.pre: s.first = s.P - (s.me.x, s.me.y)
        if s.rest and s.leap and s.first is not None and s.c.t >= s.leap[0] and len(s.first) == n: u = min(1, (s.c.t - s.leap[0]) / max(1, s.leap[1] - s.leap[0])); s.P = lerp(s.P, s.first * (f, 1) + (s.me.x, s.me.y), u ** 3)
        else: s.P = s.P + d * k; s.V = d * 0
        if s.held >= s.c.t - 1 and not s.rest and not s.back:                  # he moved on after it was laid: its root goes with his jaws on this very frame
            x, y, up = me_at(s.me); m = np.array((x, y - up)); j = np.linspace(0, 1, n)[:, None]; far = min(1., math.hypot(*(m - s.P[-1])) / 30); s.P = (s.P + (m - s.P[-1]) * j ** 2) * (1 - far) + (s.P[0] * (1 - j) + m * j) * far
    def way(s): return Way(smooth([tuple(p) for p in s.P], 8))
    def ang(s): return s.look if s.world or s.me.f > 0 else 180 - s.look
    def draw(s, sc, t):
        if not s.on: return
        s.aim(); s.i += 1
        if getattr(s, 'off', False) and s.rest: return
        FOLD[0] = s.fold or bool(s.back); RIBS[0] = s.ribs; RIBBON[0] = s.L > 1 and (s.rest or s.ribbon); COMB[0] = 1. if s.rest else s.comb; ROOT[0] = (.75 if s.L == 1 else .42) if s.rest else s.root; w = s.way(); up = s.up if s.world or s.me.f > 0 else -s.up; b, h = whole(s.kind, w, s.now, s.L, s.jaw, s.ang(), s.r, up, s.body, s.seed, s.thin, s.size, s.headless, s.gape); gy = s.y0 or s.me.y; s.px = (b, h); FOLD[0] = False
        if s.rows is not None:                       # it lies about on the grass: every stretch of it has its own ground row
            K = np.array(list(b), float).reshape(-1, 2); j = ((K[:, None] - w.P[None]) ** 2).sum(-1).argmin(1) / len(w.P); R = np.interp(j, np.linspace(0, 1, len(s.rows)), s.rows); G = {}
            for (p, v), g in zip(b.items(), R.tolist()): G.setdefault(fl(g / 7) * 7 + 3, {})[p] = v
            [lay(sc, q, g, 0) for g, q in G.items()]; lay(sc, h, s.rows[0] + 3, 0); return
        if s.cut >= 1: b.update(h); lay(sc, crumbs(b), gy + 4, s.z); return
        K = np.array(list(b), float); D = ((K[:, None] - w.P[None]) ** 2).sum(-1).argmin(1) / len(w.P); far = {}; near_ = {}; [(near_ if s.near[0] < d < s.near[1] else far).__setitem__(p, v) for (p, v), d in zip(b.items(), D.tolist())]; lay(sc, crumbs(far), s.me.y - 3, -.5); lay(sc, h, s.me.y - 3, -.4); lay(sc, crumbs(near_), gy + 4, s.z)
class Host(Dragon):
    """he who carries it: his throat glows and sparks stand in his jaws, his hide has a lit edge on the side the beast is"""
    leap = None                                     # (frame, back): from that frame on the fire that lives on him runs so many frames earlier, so that a clip closes
    @property
    def now(s): return s.c.t if s.leap is None or s.c.t < s.leap[0] else s.c.t - s.leap[1]
    @property
    def side(s): return s.dir in ('right', 'left')
    def __init__(s, c, x, y, level, kind, dir='right', rest=None): super().__init__(c, x, y, level, dir, rest); s.part('body', s._throat); s.part('head', s._sparks); s.w = Worm(s, kind); s.over.append(s._lit)
    @property
    def above(s): w = s.w; return max(9., (w.y0 or s.y) - s.y + 9) if w.on and not (s.level == 1 and w.rest) else None
    def _throat(s, px, q, p):                       # seams of blue light run up his neck to the mouth
        if not q.side: return
        t = s.now; C = red.crv(p.neck); m = len(C) - 1; go = (t * .035) % 1.6 - .2
        for (x, y), v in list(px.items()):
            if v not in 'ABCD': continue
            d, i = min((math.hypot(x - a, y - b) / max(r, .5), i) for i, (a, b, r) in enumerate(C))
            if d > .92: continue
            k = i / m; z = abs(k - go) + abs(soft(x * 1.3, y * 1.3, 4) - .5) * .5
            if abs(soft(x * .9 + 5, y * .7, 8) - .5) < (.03, .045, .055)[s.level - 1] and k > .4: px[x, y] = 'y' if z < .2 else 'b'
            elif z < .12: px[x, y] = 'W' if z < .05 else 'b'
    def _sparks(s, px, q, p):                       # embers in the slit of his mouth, a glow in the open jaws
        if q.back: return
        t = s.now; x, y = s.mouth_px(p)
        for a in range(-7, 1) if q.side else range(-3, 3):
            for b in (-1, 0) if not q.grin else (-2, -1, 0, 1):
                e = round(x) + a, round(y) + b
                if px.get(e) in ('k', 'w', 'm') and soft(a * 1.2 - t * .35, b * 1.5 + t * .2, 3) > (.6 if not q.grin else .35): px[e] = 'b' if a < -3 else 'y'
    def mouth_px(s, p):
        if hasattr(p, 'turn'): return p.turn, p.head - him.head.CROWN + him.head.MOUTH[s.body]
        S = him.head.SEAT[s.body]['mouth']; return p.head[0] + S[0], p.head[1] + S[1]
    def _lit(s, me):
        w = s.w
        if not w.on or w.P is None or getattr(w, 'off', False): return {}
        c = s.lastpx if hasattr(s, 'lastpx') else {}; o = {}; P = w.way().P[::4]; Q = np.column_stack([(P[:, 0] - s.x) * s.f, P[:, 1] - s.y + s.m['lift']]); reach = 13 if s.level > 1 else 7; skin = 'pnW' if s.coat == 'violet' else 'Wy'
        E = [(x, y) for (x, y), v in c.items() if v in skin and any(c.get((x + a, y + b), 'k') == 'k' and (x + 2 * a, y + 2 * b) not in c for a, b in ((0, -1), (1, 0), (-1, 0), (0, 1)))]
        if not E: return o
        D = np.hypot(*(np.array(E, float)[:, None] - Q[None]).transpose(2, 0, 1)).min(1)
        for (x, y), d in zip(E, D.tolist()):
            if d < reach + 2 * math.sin(w.now * .5 + x): o[x, y] = 'y' if d < reach * .5 else 'b'
        return o
    def cell(s):
        q = super().cell(); f = s.f; s.lastpx = q.px if f > 0 else {(-x, y): v for (x, y), v in q.px.items()}; return q
def arms(kind):
    def fn(L):
        """he stands, walks, runs and stops, looks at us, goes back"""
        c = Ground(); me = Host(c, 59, 90, L, kind)
        def g():
            yield from me.stand(27); strip.stick(1); yield from me.go(15); yield from me.go(48, run=True); strip.stick(); yield from me.act('halt', 7); yield from me.settle(5); yield from me.stand(9); yield from me.turn('down'); yield from me.stand(20); strip.stick(-1); yield from me.go(59 - me.x, run=True); strip.stick(); me.x = 59; me.leap = me.w.leap = (c.t, 128); yield from me.turn('right'); me.calm = True; me.m = dict(me.rest); me.i = c.t - 128; yield from me.stand(140 - c.t)
        return done(c, g, 129)
    return fn
