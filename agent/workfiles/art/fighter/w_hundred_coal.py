# w_hundred_coal.py: the matter of The Hundred: coal that burns. a form is a few cornered blocks (Block: a closed way in units of its own size, u ahead,
# v down), each with a bevel lit from the upper left, a black seam where one lies on the next, cracks that glow, heat only on its striking face.
# fist(..) is a hand of it with fire streaming off the wrist. Layer: px gathered, one dark outline
from blaze import *
import ground
def rot2(x, y, d): c, s = math.cos(math.radians(d)), math.sin(math.radians(d)); return x * c - y * s, x * s + y * c
class Layer:
    def __init__(s): s.p = np.zeros((H, W), int)
    def lens(s, x, y, ang, L, w, tones='rro', bend=0, fat=.3):       # one stroke of the brush from x, y along ang: pointed at both ends, fat near its root; tones edge, body, core
        n = max(3, round(L * 1.4)); a = math.radians(ang); P = []
        for i in range(n + 1): q = i / n; P.append((x, y, w / 2 * (min(1, q / fat) ** .6 if q < fat else (1 - (q - fat) / (1 - fat)) ** .9))); b = a + math.radians(bend) * q; x += math.cos(b) * L / n; y += math.sin(b) * L / n
        for c, k in zip(tones, (1, .62, .3)):
            for X, Y, r in P:
                r = r * k
                if k < 1 and r < .55: continue
                R = max(.5, r); x0, x1, y0, y1 = max(0, math.floor(X - R)), min(W, math.ceil(X + R) + 1), max(0, math.floor(Y - R)), min(H, math.ceil(Y + R) + 1)
                if x0 < x1 and y0 < y1: m = np.hypot(XX[y0:y1, x0:x1] - X, YY[y0:y1, x0:x1] - Y) <= R + .05; s.p[y0:y1, x0:x1][m] = NUM[c]
        return s
    def stamp(s, a, lit=None, rim='k'):              # outlined, on the picture
        m = s.p > 0
        if rim:
            e = ground.grow(m) & ~m; a[e] = NUM[rim]
            if lit is not None: lit[e] = True
        a[m] = s.p[m]
        if lit is not None: lit[m] = True
        return m
LIGHT = (-.5, -.86)
FIST = (                                             # name, the way round it, how far ahead its hot face begins; the last lies on top
    ('hand', ((-1.02, -.38), (-.62, -.86), (.10, -.94), (.22, .80), (-.42, .92), (-.98, .50)), 9),
    ('f4', ((-.06, .50), (.40, .50), (.60, .56), (.62, .92), (.10, .98), (-.10, .84)), .44), ('f3', ((-.04, .06), (.46, .02), (.84, .10), (.84, .46), (.44, .54), (-.04, .50)), .62),
    ('f2', ((-.04, -.44), (.50, -.50), (.96, -.36), (.95, .02), (.46, .06), (-.04, .04)), .72), ('f1', ((-.08, -.96), (.42, -1.02), (.76, -.84), (.78, -.46), (.44, -.42), (-.08, -.44)), .56),
    ('thumb', ((-.74, -.20), (-.36, -.58), (.12, -.44), (.40, -.06), (.36, .26), (.12, .34), (-.10, -.02), (-.50, .16)), 9))
SMALL = (                                            # below 11.5: fewer edges, a square back, four heads of fingers that stand clear of it
    ('hand', ((-1.05, -.55), (-.75, -.88), (.20, -.92), (.20, .88), (-.60, .92), (-1.05, .55)), 9),
    ('f4', ((-.05, .50), (.66, .50), (.70, .60), (.70, .98), (-.05, .98)), .40), ('f3', ((-.05, .0), (.90, .0), (.96, .1), (.96, .5), (-.05, .5)), .60),
    ('f2', ((-.05, -.50), (1.0, -.50), (1.08, -.4), (1.08, .0), (-.05, .0)), .70), ('f1', ((-.05, -1.0), (.76, -1.0), (.86, -.88), (.86, -.50), (-.05, -.50)), .50),
    ('thumb', ((-.70, -.30), (.05, -.42), (.38, .0), (.30, .34), (-.02, .30), (-.62, .12)), 9))
OPEN = (                                             # the hand let go: fingers straight and apart, as it comes home
    ('hand', ((-1.0, -.40), (-.60, -.78), (.02, -.80), (.14, .66), (-.42, .80), (-.96, .44)), 9),
    ('f4', ((-.05, .40), (.40, .46), (.84, .60), (.80, .84), (.34, .76), (-.08, .72)), .6), ('f3', ((.0, .06), (.56, .08), (1.22, .16), (1.20, .42), (.52, .40), (.0, .36)), .9),
    ('f2', ((.0, -.36), (.60, -.38), (1.34, -.36), (1.34, -.10), (.56, -.04), (.0, -.02)), 1.0), ('f1', ((-.06, -.78), (.50, -.84), (1.10, -.92), (1.14, -.66), (.52, -.52), (-.06, -.44)), .8),
    ('thumb', ((-.70, -.50), (-.34, -.80), (-.06, -1.14), (.22, -1.36), (.40, -1.18), (.12, -.84), (-.10, -.44)), 9))
STUCK = (                                            # knuckles gone into foe or ground: the back of the hand, the thumb on it, cloth round the wrist; no bright face
    ('cuff', ((-1.55, -.66), (-.80, -.70), (-.80, .70), (-1.55, .66)), 9), ('hand', ((-.86, -.72), (-.50, -.92), (.30, -.96), (.30, .96), (-.55, .92), (-.86, .70)), 9),
    ('f4', ((.10, .52), (1.0, .50), (1.0, .96), (.10, .96)), 9), ('f3', ((.10, .02), (1.0, .02), (1.0, .50), (.10, .50)), 9), ('f2', ((.10, -.48), (1.0, -.48), (1.0, .0), (.10, .0)), 9), ('f1', ((.10, -.98), (1.0, -.96), (1.0, -.50), (.10, -.50)), 9),
    ('thumb', ((-.62, -.40), (.02, -.62), (.52, -.12), (.44, .24), (.10, .16), (-.50, .06)), 9))
CUFFED = (('cuff', ((-1.62, -.60), (-.95, -.66), (-.95, .66), (-1.62, .60)), 9),) + FIST       # the fist from its back or thumb, its wrist in cloth
FRONT = (                                            # the great one from its closed side, as it comes down: four fingers folded in, their ends in the palm, the thumb across them
    ('cuff', ((-1.75, -.60), (-.98, -.74), (-.98, .74), (-1.75, .60)), 9), ('hand', ((-1.05, -.70), (-.62, -.98), (.20, -.98), (.20, .98), (-.70, .98), (-1.05, .66)), 9),
    ('t4', ((-.34, .52), (-.20, .46), (.40, .46), (.40, .94), (-.20, .96)), 9), ('t3', ((-.42, .02), (-.28, -.02), (.44, -.02), (.44, .46), (-.30, .46)), 9), ('t2', ((-.44, -.46), (-.30, -.50), (.44, -.50), (.44, -.02), (-.30, -.02)), 9), ('t1', ((-.30, -.94), (-.16, -.98), (.38, -.98), (.38, -.50), (-.18, -.50)), 9),
    ('f4', ((.36, .48), (.80, .48), (.90, .58), (.86, .94), (.36, .98)), .60), ('f3', ((.40, .0), (.92, .0), (1.02, .10), (1.0, .44), (.40, .48)), .72), ('f2', ((.40, -.50), (.94, -.50), (1.04, -.38), (1.02, -.02), (.40, .0)), .74), ('f1', ((.34, -1.0), (.80, -1.0), (.92, -.86), (.90, -.52), (.34, -.50)), .60),
    ('thumb', ((-.86, -.98), (-.40, -1.10), (-.02, -.74), (.16, .02), (.10, .40), (-.12, .50), (-.36, .30), (-.44, -.20), (-.80, -.52)), 9))
def place(x, y, S, ang, f): return lambda u, v: (lambda q: (x + q[0] * f, y + q[1]))(rot2(u * S, v * S, ang))
def plates(S, sx, sy, cell, seed=1):                 # the coal's own cracks: cells in the form's own px; how near a border, which cell
    i, j = np.floor(sx / cell), np.floor(sy / cell); D = []; I = []
    for a in (-1, 0, 1):
        for b in (-1, 0, 1): p, q = i + a, j + b; hx, hy = hash_(p.astype(np.int64), q.astype(np.int64), seed), hash_(p.astype(np.int64), q.astype(np.int64), seed + 7); D.append(np.hypot(sx - (p + .15 + .7 * hx) * cell, sy - (q + .15 + .7 * hy) * cell)); I.append(hx + hy)
    D, I = np.array(D), np.array(I); o = np.sort(D, 0); n = np.take_along_axis(I, D.argmin(0)[None], 0)[0]; return o[1] - o[0], n
def blocks(L, form, x, y, S, ang=0, f=1, t=0, heat=0.0, seed=1, cell=None):
    """the form on the layer L; heat -.3 (dying) to .5 (white hot): how far the fire goes back from the striking face"""
    T = place(x, y, S, ang, f); c, q = math.cos(math.radians(ang)), math.sin(math.radians(ang)); dx, dy = (XX - x) * f, YY - y; u, v = (dx * c + dy * q) / S, (-dx * q + dy * c) / S; allm = np.zeros((H, W), bool); bev = max(1.05, S * .085); big_ = S >= 15
    gap, who = plates(S, u * S + 90, v * S + 90, cell or max(5.0, S * .3), seed) if S >= 10 else (None, None); alive_ = noise(XX / 5 - f * t * .22, YY / 4, seed + 3)
    for name, way, hot in form:
        P = [T(*p) for p in way]; m = ground.poly(P)
        if not m.any(): continue
        D = np.full((H, W), 99.0); shade = np.zeros((H, W)); face = np.zeros((H, W), bool); cx, cy = sum(p[0] for p in P) / len(P), sum(p[1] for p in P) / len(P)
        for (p0, p1), (w0, w1) in zip(zip(P, P[1:] + P[:1]), zip(way, way[1:] + way[:1])):
            ex, ey = p1[0] - p0[0], p1[1] - p0[1]; l = math.hypot(ex, ey) or 1; nx, ny = ey / l, -ex / l
            if (cx - p0[0]) * nx + (cy - p0[1]) * ny > 0: nx, ny = -nx, -ny
            k = np.clip(((XX - p0[0]) * ex + (YY - p0[1]) * ey) / (l * l), 0, 1); d = np.hypot(XX - p0[0] - k * ex, YY - p0[1] - k * ey); n = d < D; D[n] = d[n]; shade[n] = nx * LIGHT[0] + ny * LIGHT[1]; face[n] = min(w0[0], w1[0]) > hot - .05
        e = ground.grow(m) & ~m; L.p[e & (allm | (L.p > 0))] = NUM['k']; allm |= m; edge = D < bev
        tone = np.full((H, W), NUM['r']); back_ = (u < -.35 + .35 * (alive_ - .5) - heat) & (name in ('hand', 'thumb')); low = v > (.45 if name == 'hand' else 9); tone[back_ | low] = NUM['w']
        if who is not None and name != 'toes': tone[(who < .62) & (u < hot - .1)] = NUM['w']; tone[who < .3] = NUM['k' if big_ else 'w']
        tone[edge & (shade < -.25)] = NUM['w']; tone[edge & (shade < -.7) & big_] = NUM['k']; top = edge & (shade > .45); tone[top] = NUM['r']; tone[top & (alive_ > .62 - heat * .4) & (u > -.4)] = NUM['o']
        if gap is not None: g = (gap < (1.0 if S < 24 else 1.5)) & ~edge; glow = u * .45 + alive_ * .9 + heat; tone[g] = NUM['k']; tone[g & (glow > .22)] = NUM['r' if big_ else 'w']; tone[g & (glow > .50)] = NUM['o']; tone[g & (glow > .72)] = NUM['s']
        elif name != 'hand': tone[(np.abs(u - .22 - .2 * (v - way[0][1])) < .55 / S) & (D > .8) & (hot < 5)] = NUM['w']
        if hot < 5:                                  # the face that strikes: yellow, its upper corner white, torn at its back
            z = (u - hot) * S + (alive_ - .5) * S * .3 + (.06 + heat * .5) * S + .7; mid = (way[2][1] + way[3][1]) / 2; low = edge & (shade < -.4)
            tone[z > 0] = NUM['o']; tone[z > max(.9, S * .045)] = NUM['s']; tone[(z > max(2.0, S * .15)) & (v < mid + .06)] = NUM['W']; tone[(z > 0) & low] = NUM['r']; tone[(z > S * .2) & low & big_] = NUM['o']
        if form is STUCK and name[0] == 'f': tone[:] = NUM['r']; tone[(u > .62) & ~top] = NUM['w']; tone[top] = NUM['o']
        if name == 'cuff':                           # cloth wound round: turns with a lit upper edge, the last one charred
            z = (u - way[0][0]) * S; w_ = max(2.0, S * .2); r_ = (z + .22 * v * S) % w_; tone[:] = NUM['b']; tone[r_ < max(1.0, S * .045)] = NUM['n']; tone[(r_ > w_ - max(1, S * .06)) & (v < .25)] = NUM['y']; tone[(v > .38) & big_] = NUM['n']; tone[(z < 1.2 + 1.5 * alive_) & (z < S * .2)] = NUM['r']
        L.p[m] = tone[m]
    return allm
def stream_(a, lit, x, y, S, ang, f, t, L=2.2, seed=1, n=4, wide=.8, at=-.35, rise=.3, teeth=3.2, only=None):
    """fire off the wrist: n long tongues of nested points that all look back, the last point torn off and flying; grass is seen between them"""
    r = random.Random(seed); c, q = math.cos(math.radians(ang)), math.sin(math.radians(ang)); dx, dy = (XX - x) * f, YY - y; u, v = (dx * c + dy * q) / S, (-dx * q + dy * c) / S; B = at - u; L = L + .55; run = t * .16; best = np.full((H, W), 9.0); low = np.zeros((H, W), bool)
    for i in range(n):
        z = (i + .5) / n * 2 - 1; l = L * (r.uniform(.95, 1.15) if i % 2 == (n > 3) else r.uniform(.55, .78)) * (1 + .12 * math.sin(t * .5 + i * 2)); ph = r.uniform(0, 6); w = max(2.6 / S, 1.5 * wide / n * r.uniform(.8, 1.25)); k = B / l; kk = np.clip(k, 0, 1)
        mid = z * wide * (1 + .12 * kk) + (.03 + .17 * kk) * np.sin(kk * 4.6 * l / 2 + ph - t * .5) - (rise * kk * kk * l * c if abs(c) > .3 else 0); d = np.abs(v - mid) / w; T = teeth * l / 2.2; p = kk * T - run * (1 + .2 * (i % 2)) + ph - d * .42; saw = 1 - (p - np.floor(p))
        h = np.where(k < .1, .9, (1 - kk) ** .7 * (.52 + .7 * saw)); torn = np.floor(kk * T + ph - d * .42 - run * (1 + .2 * (i % 2))) != np.floor(ph - run * (1 + .2 * (i % 2)) + .62 * T); m = (k > -.2) & (k < 1) & (d < h); m &= torn | (saw > .34) | (S < 9)
        e = d / np.maximum(h, .05) * .55 + np.clip((B - .5) / l, 0, 1) * .85 + np.where(v > mid, .13, -.05) + (1 - saw) * .12; g = m & (e < best); best[g] = e[g]; low[g] = (v > mid)[g] if f * c > -9 else False
    m = best < 5
    if only is not None: m &= only
    a[m] = NUM['r']; a[m & low & (best > .86)] = NUM['w']; a[m & (best < .60)] = NUM['o']; a[m & (best < .52)] = NUM['s']; a[m & (best < .14)] = NUM['W']; lit[m] = True; return m
RANK = {c: i for i, c in enumerate('.kwrosW')}; NUMRANK = np.array([RANK.get(c, 0) for c in LET])
def fist(a, lit, x, y, S, ang=0, f=1, t=0, tail=2.2, heat=0.0, seed=1, form=FIST, rim='k', floor=None, n=None, eat=0.0, wings=0, bury=None, rise=.3):
    """x, y its middle, S half its height (7 to 46); ang down is +, f -1 looks left; tail how many S its fire is long; eat 0 .. 1: it burns away from the
    wrist to the knuckles, a glowing edge runs through it; wings: its fire leaves in two, so many degrees to both sides (a blow straight up or down)"""
    b = None if floor is None else a.copy(); c, q = math.cos(math.radians(ang)), math.sin(math.radians(ang)); cut = -1.35 + 2.85 * eat
    if tail and eat < .92:
        for d in ((-wings, wings) if wings else (0,)): stream_(a, lit, x, y, S, ang + d, f, t, tail * (1 - .85 * eat), seed + (d > 0), n or (3 if S < 11 else 4 if S < 22 else 6), at=max(-1.2 if form in (STUCK, CUFFED, FRONT) else -.35, cut), rise=rise)
    form = SMALL if form is FIST and S < 11.5 else form; L = Layer(); m = blocks(L, form, x, y, S, ang, f, t, heat - eat * .2, seed)
    if eat:
        u = ((XX - x) * f * c + (YY - y) * q) / S - cut - .7 * (noise(XX / max(2.5, S * .3), YY / max(2.5, S * .3), seed + 5) - .5); on_ = L.p > 0; L.p[on_ & (u < 2.6 / S)] = NUM['r']; L.p[on_ & (u < 1.2 / S)] = NUM['s']; L.p[u < 0] = 0
    if bury is not None:                             # knuckles in what they struck: cut off along a torn line that glows
        u = ((XX - x) * f * c + (YY - y) * q) / S - bury - .25 * (noise(XX / 2.2, YY / 2.2, seed + 6) - .5); on_ = L.p > 0; L.p[on_ & (u > -1.5 / S)] = NUM['r']; L.p[on_ & (u > -.6 / S) & (noise(XX / 2, YY / 2 + t * .1, seed) > .45)] = NUM['s']; L.p[u > .5 / S] = 0
    if b is not None: k = YY > floor; L.p[k] = 0; a[k] = b[k]
    L.stamp(a, lit, rim if eat < .7 else None); return m
if __name__ == '__main__':                           # the matter on the grass, 1x beside 4x
    a = nums(Air(3).sc.ground); lit = np.zeros((H, W), bool)
    fist(a, lit, 26, 14, 7); fist(a, lit, 62, 14, 9, seed=2, t=3); fist(a, lit, 32, 40, 12, seed=3); fist(a, lit, 22, 74, 9, 50, seed=4); fist(a, lit, 58, 78, 11, -90, seed=5); fist(a, lit, 20, 98, 8, 0, -1, form=OPEN); fist(a, lit, 80, 98, 10, 0, form=OPEN); fist(a, lit, 152, 54, 40, 0, seed=4, tail=1.5)
    o = Image.fromarray(PAL[a]); o.save(f'{OUT}/hundred/parts_1x.png'); z = Image.new('RGB', (W * 5, H * 7)); z.paste(o.resize((W * 5, H * 5), 0), (0, 0)); z.paste(o.resize((W * 2, H * 2), 0), (0, H * 5)); z.save(f'{OUT}/hundred/parts.png')
