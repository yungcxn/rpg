# drape_wing.py: chapter drape, round 4: him with the melt wings of round 3 (magma_look c, px for px at rest), and what the new plays need of them:
# to(near=, far=): a wing led from pose to pose (upper arm, forearm, three fingers: way in degrees, 0 ahead, 90 down, and px); white 0..1: how hot the sheets stand between bones that go black; full: how much hangs on them
from magma_look import *
from magma_look import Foe as Foe_
from magma_play import film, opened, burn, dead, fixed, toward, P, scraps, fade, come, only, home
from dusk import Dusk
from types import SimpleNamespace
import arena, back
SIZE = {1: .74, 2: 1., 3: 1.1}
DOOR = dict(near=(-128, 13, -78, 14, -150, 31, -180, 30, -208, 25), far=(-58, 14, -66, 16, -52, 31, -18, 30, 16, 25))       # both leaves open: one stands up behind his breast, one before his brow
AJAR = dict(near=(-150, 11, -84, 12, -196, 25, -214, 23, -232, 19), far=(-120, 11, -76, 12, -176, 24, -200, 22, -226, 18))
class Drapes(Falls):
    def __init__(s, c, me): super().__init__(c, me); s.white = 0.; s.roof = 0.; s.now_ = {}; s.edge = {}; s.bare = 0.; s.REACH = dict(Falls.REACH); s.face = {}; s.sgn = 1      # face: seen from behind or from the front, by the side of the view 1 or -1: the four numbers of the arm, the six of the fingers; outer: the side whose melt hangs, hangs: which sheet that is
    def lead(s, which, pose): v = tuple(q * (SIZE[s.me.level] if i % 2 else 1) for i, q in enumerate(pose)); s.now_[which] = v; s.REACH[which == 'far'] = (v[:4], v[4:]); setattr(s, which, 1.)
    def rest_(s, which):                            # where the wing is when it is not led: the numbers of magma_look
        L = s.me.level; u = clampu(s.open); A, F = [tuple(lerp(x, y, u) for x, y in zip(m, n)) for m, n in zip(s.SHUTS[L], s.ARMS[L])]; d = 9 * (which == 'far'); return (A[0] + d, A[1], A[2] + d, A[3], *[q + d * (i % 2 == 0) for i, q in enumerate(F)])
    def to(s, n, how='both', back=False, **ways):   # a script: the wings named go there in n frames; back: home to rest, then let go of
        L = s.me.level; k0 = SIZE[L]; a = {w: s.now_.get(w) if getattr(s, w) else s.rest_(w) for w in ways}; b = {w: s.rest_(w) if back else tuple(q * (k0 if i % 2 else 1) for i, q in enumerate(v)) for w, v in ways.items()}
        for i in range(n):
            t = EASE[how]((i + 1) / n)
            for w in ways: s.lead(w, [lerp(x, y, t) / (k0 if j % 2 else 1) for j, (x, y) in enumerate(zip(a[w], b[w]))])
            yield
        if back: [(setattr(s, w, 0.), s.now_.pop(w, None)) for w in ways]
    def home(s, n=8, how='both'): return s.to(n, how, True, **{w: None for w in list(s.now_)})
    def wing(s, px, q, root, wrist, tips, wide, bow, far=False, s_=1, turned=False):
        g = {}; s.skin = set(); L = s.me.level; s.sgn = s_; v = s.me.dir in ('up', 'down') and s.face.get(s_)
        if v: v = [p * (SIZE[L] if i % 2 else 1) for i, p in enumerate(v)]; s.FRONT = s.FSHUT = {L: (v[:4], v[4:])}
        super().wing(g, q, root, wrist, tips, wide, bow, far, s_, turned)
        if v: del s.FRONT, s.FSHUT
        if s.white > .02:
            k = s.white
            for c, v in g.items():
                x = (c[0] if s.me.dir in ('right', 'left') else c[0] * s_, c[1]); n = noise2(c[0] // 2, c[1] // 3, 11)
                g[c] = ({'s': 'W', 'o': 'W' if n < k * 1.3 - .3 else 's', 'r': 's' if n < k else 'o', 'w': 'o' if n < k * .8 else 'r', 'k': s.inner(c, far, k), 'u': 'o'} if x in s.skin else {'r': 'w' if k > .4 else 'r', 'w': 'k', 'u': 'w'}).get(v, v)
        if s.roof > .02:                            # a black roof: the melt goes in, only the cracks between the scales shine, wider with roof
            for c in g:
                if c in s.skin: a = float(nz(np.array(c[0] * .16 + 3 * far), np.array(c[1] * .2 + 5))); b = float(nz(np.array(c[0] * .2 + 40), np.array(c[1] * .14 + 2 * far))); e = min(abs(a - .5), abs(b - .47) * 1.3); g[c] = 's' if e < .008 * s.roof else 'o' if e < .02 * s.roof else 'r' if e < .038 * s.roof else 'n' if a > .7 and not far else 'k'
        px.update(g)
    def inner(s, c, far, k):                        # the dark skin lit from behind: hot toward the hem, dim at the bones, a few black scales in it
        e = s.edge.get(far); W = e[1]; q = min(1.3, math.dist(c, W) / 30); n = float(nz(np.array(c[0] * .17 + 9), np.array(c[1] * .15 + 4))); z = q * .75 + n * .6 + k * .25
        return 's' if z > 1.12 else 'o' if z > .92 else 'r' if z > .56 else 'w'
    def sheet(s, g, E, W, T, hem, u, far, t, L, side):
        b = set(g); P = (E, W, [*T, hem])
        if side or not s.face: s.edge[far] = P
        else: m = lambda p: (p[0] * s.sgn, p[1]); s.edge[s.face['hangs'] if s.sgn == s.face['outer'] else 'in'] = (m(E), m(W), [m(p) for p in P[2]])
        super().sheet(g, E, W, T, hem, u, far, t, L, side); s.skin = set(g) - b
clampu = lambda v: max(0., min(1.15, v))
class Winged(Melted):
    def __init__(s, c, x, y, level, dir='right', rest=None): super().__init__(c, x, y, level, 'c', dir, rest); s.falls = Drapes(c, s)
    def cell(s):
        if s.dir != 'up' or not s.falls.face: return super().cell()
        old = back.wing; back.wing = lambda px, q, root, wrist, tips, wide, bow, far=False, s=1, turned=False: me.falls.wing(px, q, root, wrist, tips, wide, bow, far, s, turned); me = s
        try: return super().cell()
        finally: back.wing = old
class Foe(Foe_):
    """lit: 1 the hard light strikes it from the side beam (+1 from the left): white edge there, black behind; burnt_ 0..1: it goes black, glowing cracks; cast: it stands still, a black cast with light in its cracks"""
    def __init__(s, *k, **w): s.lit = 0.; s.beam = 1; s.char = 0.; s.cast = None; s.heat = 1.; s.black = False; super().__init__(*k, **w)
    def cell(s):
        if s.cast: return s.cast.cell()
        q = super().cell()
        if s.lit <= 0 and s.char <= 0: return q
        if s.black and s.lit <= 0:                  # shut in black skin: its own form stays, navy where it was light, hot cracks through it, wider while they are young
            o = {}; k0 = s.c.t // 6
            for (a, b), v in q.px.items():
                e = abs(float(nz(np.array(a * .19 + s.x // 9), np.array(b * .24 + 3.))) - .5); o[a, b] = 'k' if v == 'k' else ('s' if e < .022 else 'o') if e < .045 + .012 * (noise2(a // 4, k0) > .5) else 'b' if v in 'W' else 'n' if v in 'Bbs' or (a, b - 1) not in q.px else 'n' if noise2(a // 3, b // 3, 5) > .72 else 'k'
            return Cell(o, True)
        w = s.beam * s.f; o = {}; px = q.px
        for (a, b), v in px.items():
            i = next((i for i in range(1, 5) if (a - w * i, b) not in px), 5)
            if s.lit > 0: o[a, b] = 'W' if i < 3 else ('s' if v not in 'kwn' else 'W') if i == 3 and s.lit > .5 else 'k' if v in 'kwn' or i == 5 else 'w'
            else: o[a, b] = 'k' if v in 'kwn' or noise2(a, b, 2) < s.char * .8 else 'w' if noise2(a // 2, b // 2, 4) < s.char * 1.2 else v
            if s.char > .3 and s.lit <= 0 and (i < 2 or (a, b - 1) not in px or i < 4 and noise2(a // 2, b // 2 + s.c.t // 5, 9) < .3): o[a, b] = 's' if noise2(a, b + s.c.t // 3, 1) < .35 else 'o' if v != 'k' or i < 2 else 'r'
        return Cell(o, True)
def him(L, x, y): c = Stage(); me = c.me = Winged(c, x, y, L); return c, me
def cut(c, n): c.sc._close(); return c.sc.frames[:n]
