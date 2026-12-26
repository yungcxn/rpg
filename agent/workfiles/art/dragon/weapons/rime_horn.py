"""rime_horn: the frost antlers from the side as a real pair, two ways of growing: a swept, b upright. from the front and from behind they are frost_horn's, px for px.
all numbers: x ahead, y up is minus, from the root of the beam. a row of points is a bough: x, y, thickness; the first is the beam, the others stand in the order they grow in, as many as from the front"""
import frost_horn as horn
from frost_horn import *

SIDE = dict(
    a={1: [[(0, 0, 1.6), (-7, -5, 1.3), (-13, -8, 1), (-16, -14, .5)], [(-2, -2, 1), (3, -5, .8), (6, -10, .5)], [(-8, -6, 1), (-8, -11, .8), (-4, -16, .5)]],
       2: [[(0, 0, 2), (-10, -7, 1.7), (-20, -10, 1.3), (-29, -15, .9), (-28, -25, .5)], [(-3, -3, 1.4), (5, -7, 1.1), (10, -14, .5)], [(-18, -9, 1.2), (-18, -14, .9), (-14, -19, .5)], [(-9, -6, 1.4), (-8, -14, 1), (-1, -23, .5)], [(5, -7, 1), (12, -8, .8), (17, -12, .5)]],
       3: [[(0, 0, 2.4), (-12, -10, 2.1), (-26, -14, 1.7), (-36, -20, 1.2), (-39, -32, .5)], [(-3, -3, 1.7), (7, -8, 1.3), (14, -17, .5)], [(-18, -12, 1.6), (-18, -22, 1.1), (-10, -31, .5)], [(-11, -9, 1.6), (-9, -15, 1.1), (-4, -20, .5)], [(7, -8, 1.2), (17, -10, .9), (23, -15, .5)], [(-28, -15, 1.3), (-28, -22, .9), (-24, -27, .5)], [(-18, -22, 1), (-24, -27, .8), (-24, -35, .5)]]},
    b={1: [[(0, 0, 1.6), (-5, -5, 1.4), (-6, -11, 1.1), (-2, -18, .6)], [(-2, -2, 1.1), (5, -5, .9), (9, -10, .5)], [(-5, -7, 1), (-10, -9, .8), (-12, -14, .5)]],
       2: [[(0, 0, 2), (-7, -8, 1.7), (-9, -18, 1.3), (-3, -30, .5)], [(-3, -3, 1.4), (6, -7, 1.1), (13, -15, .5)], [(-9, -14, 1.2), (-16, -20, .9), (-17, -28, .5)], [(-8, -12, 1.3), (1, -17, 1), (7, -26, .5)], [(6, -7, 1), (14, -8, .8), (20, -13, .5)]],
       3: [[(0, 0, 2.4), (-9, -10, 2), (-12, -23, 1.6), (-4, -37, .5)], [(-3, -3, 1.7), (8, -8, 1.3), (17, -18, .5)], [(-12, -18, 1.4), (-21, -25, 1), (-22, -35, .5)], [(-10, -13, 1.6), (1, -19, 1.2), (9, -31, .5)], [(8, -8, 1.2), (18, -10, .9), (26, -16, .5)], [(-12, -25, 1.2), (-15, -32, .9), (-13, -39, .5)], [(1, -19, 1), (10, -21, .8), (17, -28, .5)]]})
SET = dict(a=dict(near=(-3, 1), far=(5, -4), turn=8, coat=.7, thin=.72), b=dict(near=(-3, 1), far=(4, -3), turn=9, coat=1., thin=.72))
@functools.lru_cache(None)
def bent(set_, L):
    """the boughs as close rows, and of each: out of which it grows and how far along that one"""
    C = [crv(B, 14) for B in SIDE[set_][L]]; R = [(0, 0.)]
    for i, c in enumerate(C[1:], 1): d, p, j = min((math.dist(c[0][:2], q[:2]), p, j) for p in range(i) for j, q in enumerate(C[p])); R.append((p, j / (len(C[p]) - 1)))
    return C, R
def tree_(P, set_, L, wood, hoar, gleam=9., thin=1., fringe=True, wild=1.):
    """wood, hoar: of every bough how far it has grown, 0 .. 1; gleam: where a white light runs along them, 0 root .. 1 ends"""
    C, R = bent(set_, L); trunk, frost = {}, {}
    for i, c in enumerate(C):
        w = wood[i]
        if w < .08: continue
        n = max(2, round(len(c) * w)); D = [(*P.at(q), max(.5, q[2] * thin * min(1, .35 + (n - j) / 5 if w < 1 else 1))) for j, q in enumerate(c[:n])]; [trunk.setdefault(q, 'y') for a, b in zip(D, D[1:]) for q in stroke(a[:2], b[:2], 0)]; fat = [q for q in D if q[2] > .72]; fat and trunk.update(red.mass(fat, 'Wyb', (.1, -.75), raw=True))
        for j, (x, y, r) in enumerate(D):                  # the light that runs up in them, and the white end of what grows
            if abs(j / len(c) * (.6 if not i else .4) + (.6 * (i > 0)) - gleam) < .13 or w < 1 and j > n - 3: trunk[math.floor(x + .5), math.floor(y + .5)] = 'W'
        if not fringe: continue
        run, k = 0., 0; last = D[0]
        for j, (x, y, r) in enumerate(D):
            run += math.dist(last[:2], (x, y)); last = (x, y); u = j / (len(c) - 1); grow_ = min(1, (hoar[i] * 1.25 - u) * 4)
            if run < (2.3 if i else 2.) or u < (.16 if i else .2) or grow_ <= 0: continue
            run = 0; k += 1; v = noise2(k, i, L + 20)
            if v < .2: continue
            a, b = D[max(0, j - 1)], D[min(len(D) - 1, j + 1)]; m = math.dist(a[:2], b[:2]) or 1; tx, ty = (b[0] - a[0]) / m, (b[1] - a[1]) / m; nx, ny = (ty, -tx) if P.f > 0 else (-ty, tx)
            l = ((1.6 + 1.7 * L) if not i else (1.6 + .8 * L)) * (.45 + .8 * v) * grow_ * (1.15 - .7 * u) * wild; q = math.atan2(ny * .8 + ty * .6, nx * .8 + tx * .6); e = (x + math.cos(q) * (r + l), y + math.sin(q) * (r + l))
            frost.update(stroke((x + math.cos(q) * r, y + math.sin(q) * r + 1), (e[0], e[1] + 1), 'y'))
            if L == 3 and not i and k % 2 and l > 4: s = q + .7; m_ = (x + math.cos(q) * (r + l * .45), y + math.sin(q) * (r + l * .45)); frost.update(stroke(m_, (m_[0] + math.cos(s) * l * .5, m_[1] + math.sin(s) * l * .5), 'y'))
            frost.update(stroke((x, y), e, 'W'))
    frost.update({(x + a, y + b): 'y' for x, y in list(frost) for a, b in ((1, 0), (0, 1)) if (x + a, y + b) not in frost and (x + 2 * a, y + 2 * b) in frost and any((x + a + m, y + b + n) in trunk for m, n in ((1, 0), (-1, 0), (0, 1), (0, -1)))})       # no black between two needles
    return [(trunk, 'k'), ({q: v for q, v in frost.items() if q not in trunk}, None)] if fringe else [(trunk, 'n')]

class Rime(horn.Head):
    """frost_horn's Head (look a), another side view; what the plays set (full, half, bare, tilt) is read here, and every bough grows by itself: beam, then boughs from where they stand on it, then the hoar"""
    slow = 1; pen = mask = None; dark = frozenset()
    def __init__(s, me, set_='b'):
        s.set = set_; n = len(SIDE[set_][me.level]); s.n = n; s.W = {k: None for k in ('near', 'far')}; s.H = {}; s.was = (1., False, False); s.gleam = 9.; s.kept = 0; s.on = []; super().__init__(me, 'a')
    def goal(s, full): n = full * s.n; return [1. if n - i > .97 else 0. if n - i < .12 else max(.35, n - i) for i in range(s.n)]
    def settle_(s): s.W = {k: s.goal(0 if s.bare or s.half and k == 'near' else s.full) for k in ('near', 'far')}; s.H = {k: list(v) for k, v in s.W.items()}; s.was = (s.full, s.half, s.bare)
    def grows(s):
        if s.W['near'] is None: s.settle_()
        full, half, bare = s.was; z = lambda: [0.] * s.n; none = lambda k: (s.W.update({k: z()}), s.H.update({k: z()}))
        if s.bare and not bare: [f(('near', 'far')) for f in s.on]; none('near'); none('far')
        if s.half and not half: [f(('near',)) for f in s.on]; none('near')
        if half and not s.half: s.kept = 30
        if s.full > full + .004 and s.gleam > 1.3: s.gleam = -.1
        s.kept -= 1; s.gleam = 9 if s.span and s.span - len(s.me.c.sc.frames) < 9 else min(9, s.gleam + .17); T = s.goal(min(1, s.full + max(0, s.full - full) * 6)); s.was = (s.full, s.half, s.bare); C, R = bent(s.set, s.me.level)
        for k in ('near', 'far'):
            if s.bare or s.half and k == 'near': continue
            W, H = s.W[k], s.H[k]; old = list(W)
            for i, g in enumerate(T):
                if g > W[i] and (not i or old[R[i][0]] > min(.96, R[i][1] + .05)): W[i] = min(g, W[i] + 1 / (7 if not i else 5) / s.slow)
                elif g < W[i] and not (k == 'far' and s.kept > 0) and H[i] < .35: W[i] = max(g, W[i] - 1 / 7)
            ready = all(W[i] >= g - .01 for i, g in enumerate(T))
            for i in range(s.n):
                if T[i] >= W[i] - .01 and ready and W[i] > .3: H[i] = min(1, H[i] + 1 / 7 / s.slow)
                elif T[i] < W[i] - .01 and not (k == 'far' and s.kept > 0): H[i] = max(0, H[i] - 1 / 5)
    def side_(s, k, P):
        s.W['near'] is None and s.settle_(); L, t = s.me.level, s.now(); d = SET[s.set]; H = list(s.H[k]); young = s.n - 1 - (t // 40) % (3 if L > 1 else 2); q = t % 40
        if k == 'near' or s.half: H[young] *= 1 - ease01(q / 3) if q < 3 else ease01((q - 5) / 26)
        return tree_(P, s.set, L, s.W[k], H, s.gleam, 1 if k == 'near' else d['thin'], k == 'near' or s.half, d['coat'])
    def slant(s): return s.lean()
    def root(s, k, p, q=0):
        L = s.me.level; c = s.close(); d = SET[s.set]; a, b = d[k]; z = (.7, .85, 1)[L - 1] if k == 'near' else (1, .95, 1)[L - 1]; hx, hy = round(p.head[0]), round(p.head[1]) - q
        if k == 'near': return hx + (4, 5, 6)[L - 1] + a * z, hy + (6, 4, 3)[L - 1] + b
        return hx + (4, 5, 6)[L - 1] + a * z, hy + (6, 4, 3)[L - 1] + b * z
    def far(s, px, q, p):
        if q.side and not s.bare: G = s.side_('far', Pen(*s.root('far', p, q.h), s.slant() + SET[s.set]['turn'])); s.dark = {k for g, _ in G for k in g}; [lay_(px, g, {} if s.half else FAR) for g in G]
    def near(s, px, q, p):
        """his face stays before the ice: from the eye on nothing lies over it"""
        if not q.side: return
        hx, hy = round(p.head[0]), round(p.head[1]) - q.h; a, b = EYE[q.lv]; face = {(x, y): v for (x, y), v in px.items() if x >= hx + a - 2 and y >= hy + b - 2 and y < hy + b + 14}; P = Pen(*s.root('near', p, q.h), s.slant())
        if s.bare or s.half: lay_(px, red.mass([(*P.at((0, 1)), 1.8), (*P.at((-1, -3)), 1.4)], 'Wyb', raw=True))
        if not s.bare: G = s.side_('near', P) if not s.half else []; [lay_(px, g) for g in G]; me = s.me; y = me.y - me.m['lift']; s.pen = (me.x + me.f * P.x, y + P.y, P.tilt, me.f, me.c.t); s.mask = (me.x, y, me.f, s.dark | {k for g, _ in G for k in g}, set(face))      # where they are, for the strokes and the white frame
        px.update(face); swept(px)
    def breathes(s, sc, t): s.grows(); super().breathes(sc, t)
