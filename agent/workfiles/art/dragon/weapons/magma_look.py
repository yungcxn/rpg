# magma_look.py: what the melt makes of him. a Mouth: it stands behind his teeth and runs down jaw and throat. b Mane: hair of melt, a beat behind him. c Wings: bones, and sheets that hang between them
from magma_melt import *
from red import crv, lay, leaf, mass as bodymass
import red
from magma_hide import *
from magma_mane import Mane
class Melted(Dragon):
    """him with the melt of a set. full 1 .. 0: how much of it is on him; hot 0 .. 1: brighter (before a blow)"""
    def __init__(s, c, x, y, level, set_, dir='right', rest=None): s.lamps = []; s.set, s.full, s.heat, s.falls, s.hair = set_, 1., 0., Falls(c, s) if set_ == 'c' else None, None; super().__init__(c, x, y, level, dir, rest); s.part('head', mouth) if set_ == 'a' else None; set_ == 'a' and [s.part(n, lambda px, q, p, w=w: q.side == w and throat(px, q, p)) for n, w in (('arm', True), ('body', False))]; s.hair = Mane(c, s) if set_ == 'b' else None; s.drip = Spray(c, 2.6); s.wet = True
    def cell(s):
        old = red.wing, red.mane_side; L = s.level; me = s
        if s.set == 'c': red.wing = lambda *k, s=1, **w: me.falls.wing(*k, s_=s, **w)
        if s.set == 'b': red.mane_side = lambda px, q, C, *k: old[1](px, q, C, *k) if len(C) < 30 else None
        try:
            q = super().cell()
            return Cell(rimmed(q.px, 1, s.x, s.y, s.c), q.glow)
        finally: red.wing, red.mane_side = old
    def tick(s): super().tick(); s.hair and s.hair.step(); s.falls and s.falls.step(); s.set == 'a' and s.dribble()
    def dribble(s):                                 # a drop leaves the corner of his mouth, hisses where it falls
        n = (34, 22, 12)[s.level - 1]
        if s.dir == 'up' or not s.wet or s.i % n or s.hidden or s.full < .3: return
        x, y, up = s.at('jaws'); r = (.8, .9, 1.)[s.level - 1]; f = s.f if s.dir in ('left', 'right') else 0
        def hiss(p): s.c.puff(p['x'], s.y + 2, 1, 2.6, 'Wue', 12, vu=.35); s.c.burst('ember', p['x'], s.y + 1, 1, 2, .8, lift=1.1, life=9)
        s.drip.add(x - f * (3 + s.i % 5), s.y + 1, up - 1, r, 0, 0, -.1, 1, cb=hiss)
class Falls:
    """the wings of set c. spread 0 folded .. 1 wide: a number of his pose ('spread' in me.m); from each finger the melt falls straight down, with holes, scales drifting down it, drops at its torn hem"""
    ARMS = {1: ((-148, 11, -62, 10), (-158, 20, -186, 19, -212, 17)), 2: ((-142, 13, -64, 13), (-154, 28, -182, 28, -210, 23)), 3: ((-140, 14, -62, 15), (-154, 34, -180, 36, -206, 29))}
    SHUTS = {1: ((-160, 10, -80, 9), (-200, 20, -218, 19, -236, 15)), 2: ((-158, 10, -80, 11), (-198, 25, -217, 22, -236, 18)), 3: ((-156, 11, -80, 13), (-196, 28, -216, 25, -236, 21))}
    FRONT = {1: ((-35, 9, -78, 9), (-20, 17, 18, 17, 52, 15)), 2: ((-32, 10, -74, 12), (-24, 22, 8, 22, 40, 19)), 3: ((-28, 11, -72, 14), (-30, 27, 0, 28, 32, 24))}
    FSHUT = {1: ((-45, 8, -72, 8), (50, 19, 68, 18, 86, 15)), 2: ((-42, 9, -72, 10), (48, 23, 66, 22, 86, 18)), 3: ((-40, 10, -72, 12), (46, 26, 66, 24, 86, 20))}
    REACH = {False: ((22, 13, 6, 15), (4, 27, 30, 25, 60, 18)), True: ((-62, 14, -10, 15), (8, 28, 32, 26, 60, 20))}      # a wing thrown across: the far one over his brow, the near one low past his breast
    def __init__(s, c, me): s.c, s.me, s.open, s.lag, s.tips = c, me, 0., 0., {}; s.near = s.far = 0.; s.turn = 0
    def step(s):
        me = s.me; s.lag += (s.open - s.lag) * .16
        if s.me.i % (13, 9, 5)[me.level - 1] == 0 and me.wet and s.tips and me.dir != 'up': q = random.choice(list(s.tips.values())); me.drip.add(me.x + me.f * q[0], me.y + 1, max(1, -q[1] + me.m['lift']), 1.1, 0, 0, 0, 1)
    def wing(s, px, q, root, wrist, tips, wide, bow, far=False, s_=1, turned=False):
        me, L, t = s.me, s.me.level, s.c.t if s.me.level < 3 or s.open > .03 or s.near or s.far else 0; side = me.dir in ('right', 'left'); o, a = (s.ARMS, s.SHUTS) if side else (s.FRONT, s.FSHUT); u = max(0., min(1.15, s.open)); A, F = [tuple(lerp(x, y, u) for x, y in zip(m, n)) for m, n in zip(a[L], o[L])]; v = (s.far if far else s.near) * side; A, F = [tuple(lerp(x, y, v) for x, y in zip(m, n)) for m, n in zip((A, F), s.REACH[bool(far)])] if v else (A, F); u = max(u, v); z_ = 1 - .45 * math.sin(math.pi * min(1, v)); A = (A[0], A[1] * z_, A[2], A[3] * z_); F = tuple(q * (z_ if i % 2 else 1) for i, q in enumerate(F))
        r = (root[0] if side else abs(root[0]), root[1]); stir = 1.5 * math.sin(me.i * (math.tau / 53 if s.turn or s.me.level > 2 else .11) + far); ray = lambda p, d, l: (p[0] + math.cos(math.radians(d)) * l, p[1] + math.sin(math.radians(d)) * l); d = 9 * far * side
        E = ray(r, A[0] + d, A[1]); W = ray(E, A[2] + d, A[3]); T = [ray(W, F[i] + d + stir * (1 + i * .3), F[i + 1]) for i in (0, 2, 4)]; g = {}; hem = (-9 if side else 7, -11); s.sheet(g, E, W, T, hem, u, far, t, L, side)
        bone = 'wkk' if far else ('rwk', 'rwk', 'wkk')[L - 1]
        for i, tip in list(enumerate(T))[::-1]: m = ((W[0] + tip[0]) / 2, (W[1] + tip[1]) / 2 - 1.2); lay(g, bodymass([(*W, 1.5), (*m, 1.25), (*tip, .4)], bone, (.0, -.8), 8))
        lay(g, bodymass([(*r, 2.8), (*E, 2.2)], 'rwk' if not far else 'wkk')); lay(g, bodymass([(*E, 2.3), (*W, 1.8)], bone if L > 1 else 'rwk' if not far else 'wkk')); x, y = W; lay(g, bodymass([(x, y, 1.2), (x + 2.2, y - 3 - L * .7, .4)], 'uuw' if far else 'ssu'))
        if not far: s.tips = {i: ((x if side else x * s_), y + 4 * u) for i, (x, y) in enumerate(T)}
        px.update({(x * (1 if side else s_), y): v for (x, y), v in g.items()})
    def sheet(s, g, E, W, T, hem, u, far, t, L, side):
        Q = [W]; ends = [*T, hem]
        for a, b in zip(ends, ends[1:]): m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2); Q += ([a] if a is T[0] else []) + [((a[0] * .3 + m[0] * .7) * .72 + W[0] * .28, (a[1] * .3 + m[1] * .7) * .72 + W[1] * .28), b]
        area = red.poly([*Q, E], 'x'); col = {}
        for x, y in area: a, b = col.get(x, (999, -999)); col[x] = min(a, y), max(b, y)
        if not area: return
        full = s.me.full; fall = (4, 12, 22)[L - 1] * (.25 + .75 * u) * full; bottom = -1 if side else 1; heat = s.me.heat
        t0 = t
        for x, (a, b) in col.items():               # turn: a clip of that length begins again, column by column. each column falls as far as it can: strands, no two alike, the hem torn, threads and gaps under it
            t = t0 - s.turn * (s.turn and .1 + .8 * noise2(x // 3, 5, 2) < t0 / s.turn)
            n1 = float(nz(np.array(x * .21 + 5 * far), np.array(t * .035 + L))); n2 = noise2(x, L + 9 * far, 3); long = fall * (.15 + 1.5 * n1 ** 1.5) + (4 + 3 * L) * (n2 > .8) * u; end = min(bottom, b + long)
            for y in range(a, fl(end) + 1):
                v = (y - a) / max(1, end - a); over = y - b; n = float(nz(np.array(x * .36 + 3 * far + L), np.array(y * .13 - t * .12))); m = float(nz(np.array(x * .3 + 30), np.array(y * .1 - t * .06 + 9 * far))); real = (x, y) in area
                melt = L == 3 or L == 2 and (v > .42 + .3 * (n1 - .5) or not real) or L == 1 and (y > b - 3 or not real)
                if not melt: c = ('w', 'k')[far]; kept(x, y, .4) and not far and noise2(x // 3, y // 3) > .55 and (c := 'u')
                else:
                    if L > 1 and u > .35 and m > .73 and .2 < v < .93: continue        # a hole
                    if over > long * .55 and n < .34: continue                          # threads
                    cool = (1 - u) * (.4, .36, .26)[L - 1] + .12 * v; z = n * .75 + cool - .1 * L + .1 - .3 * heat; rim = over > long - 1.6 and over > 0
                    c = 'k' if z > .56 else 'w' if z > .5 else 'r' if z > .43 or rim else 'o' if z > .31 else 's'
                    if far: c = {'s': 'o', 'o': 'r', 'r': 'w', 'w': 'k'}.get(c, c)
                g[x, y] = c
        for c in [c for c in g if (c[0] - 1, c[1]) not in g or (c[0] + 1, c[1]) not in g or (c[0], c[1] + 1) not in g]: g[c] = 'k' if g[c] in 'wk' else {'s': 'o', 'o': 'r'}.get(g[c], 'w')
