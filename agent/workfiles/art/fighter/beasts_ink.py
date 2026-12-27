# beasts_ink.py: the brush of the ink beasts. a stroke sets down thick, runs, and leaves dry: split into hairs, the grass seen between them.
# a Stroke is points (x, y, width) with the root at his or the beast's feet; draw(level, grow, gone) gives its px at any moment of its life.
from scene import *
INKS = {0: dict(body='k', hair='k', red='k', cut=None), 1: dict(body='n', hair='b', red='b', cut=None), 2: dict(body='k', hair='n', red='r', cut='r'), 3: dict(body='k', hair='W', red='r', cut='W')}      # thin grey ink | black and red | black with the white of the paper in it
FAT = {0: 1, 1: .66, 2: 1, 3: 1}
def way(P, n=None):                                 # a smooth way through the points; every sample x, y, width, share of the length
    S = []; Q = [P[0], *P, P[-1]]
    for a, b, c, d in zip(Q, Q[1:], Q[2:], Q[3:]):
        m = max(2, int(math.dist(b[:2], c[:2]) * 3))
        S += [tuple(.5 * (2 * b[z] + (c[z] - a[z]) * t + (2 * a[z] - 5 * b[z] + 4 * c[z] - d[z]) * t * t + (3 * b[z] - a[z] - 3 * c[z] + d[z]) * t ** 3) for z in (0, 1, 2)) for t in (i / m for i in range(m))]
    S.append(tuple(P[-1])); L = [0]; [L.append(L[-1] + math.dist(a[:2], b[:2])) for a, b in zip(S, S[1:])]; T = L[-1] or 1
    return [(x, y, max(.8, w), l / T) for (x, y, w), l in zip(S, L)], T
class Stroke:
    """pts (x, y, w); dry: where along it the ink runs out (0..1), split: how deep the hairs part at its end (share of the length),
    cuts: (at, wide px, slant, depth -1..1) wedges of grass torn into it from one edge, red: the second colour, cap: how it sets down, part: px of grass between two hairs at the end (a wing), run: how much grass the hairs leave on the way"""
    def __init__(s, *pts, seed=0, dry=.55, split=.25, cuts=(), red=False, hairs=1.5, cap=True, part=0, white=True, run=.25): s.white, s.run = white, run; s.pts, s.seed, s.dry, s.split, s.cuts, s.red, s.hairs, s.cap, s.part = pts, seed, dry, split, cuts, red, hairs, cap, part
    def at(s, dx=0, dy=0, k=1, turn=0, flip=False):
        c, n = math.cos(math.radians(turn)), math.sin(math.radians(turn)); f = -1 if flip else 1
        return Stroke(*[((x * c - y * n) * k * f + dx, (x * n + y * c) * k + dy, w * k) for x, y, w in s.pts], seed=s.seed, dry=s.dry, split=s.split, cuts=s.cuts, red=s.red, hairs=s.hairs, cap=s.cap, part=s.part, white=s.white, run=s.run)
    def draw(s, l=2, grow=1, gone=0, fat=None):
        fat = fat or FAT[l]; S, T = way([(x, y, w * fat) for x, y, w in s.pts]); I = INKS[l]; px = {}; best = {}; tip = grow
        for i, (x, y, w, u) in enumerate(S):
            if u > tip: break
            a, b = S[max(0, i - 1)], S[min(len(S) - 1, i + 1)]; d = math.dist(a[:2], b[:2]) or 1; ux, uy = (b[0] - a[0]) / d, (b[1] - a[1]) / d; r = w / 2
            for X in range(math.floor(x - r - 1), math.ceil(x + r + 2)):
                for Y in range(math.floor(y - r - 1), math.ceil(y + r + 2)):
                    e, f = X - x, Y - y; along = e * ux + f * uy; o = -e * uy + f * ux; D = math.hypot(e, f)
                    if D > r + .12 or (abs(along) > .75 and not (i < 2 and s.cap)): continue
                    if (X, Y) not in best or abs(along) + D * .02 < best[X, Y][0]: best[X, Y] = (abs(along) + D * .02, u, o, w)
        for q, (_, u, o, w) in best.items():
            n = max(2, round(w / s.hairs)); v = (o / w + .5) * n; j = max(0, min(n - 1, int(v))); h = noise2(j, 7, s.seed); g = noise2(j, 13, s.seed + 3)
            wet = max(0, (u - s.dry) / max(.05, 1 - s.dry)); life = 1 - s.split * h ** .8
            if w > 1.7 and grow >= 1 and u > life: continue
            if s.part and wet > 0 and 0 < v - .001 < n and min(v - int(v) if j else 9, 1 - v + int(v) if j < n - 1 else 9) * w / n < s.part * wet / 2: continue
            if not s.part and w > 2.4 and wet > 0 and soft(j * 3 + s.seed * 5, u * T * .3, s.seed) < wet * .7 - .02: continue
            if not s.part and w * (1.5 if l == 1 else 1) > 5 and .1 < u and 0 < j < n - 1 and soft(j * 3 + 60, u * T * .2, s.seed + 2) < s.run: continue      # the run of the hairs, grass in it
            cut = next((k for k in s.cuts if abs((u - k[0]) * T - (o / w) * k[2]) < k[1] * (.7 if l == 1 else 1) / 2 * max(0, 1 - (o / w * 2 * (1 if k[3] < 0 else -1) + 1) / 2 / abs(k[3]))), None)
            if cut and not I['cut']: continue
            if gone and (soft(j * 3 + 40, u * T * .4 + 9, s.seed) < gone * 1.25 - .15 * (1 - u) or u > 1.25 - gone): continue
            c = I['red'] if s.red else I['body']
            if s.red and l > 1 and (j == n - 1 or w < 2.2 and g < .3): c = 'w' if l == 2 else 'r'
            if not s.red:
                if l == 3 and s.white and w > 3 and j == n // 2 and u > .12 and soft(u * T * .5, s.seed, 5) > .5: c = 'W'
                elif l == 1 and (j == 0 and w > 2.5 or wet > .3 and g < .5): c = I['hair']
                elif l == 2 and w > 4 and j == 0 and soft(u * T * .4, s.seed, 5) > .55: c = 'n'
            if cut: c = I['cut']
            if l == 1 and w > 2.2:                      # the thin ink: wet and dark where it sets down, an ink edge on its lower side
                if u < .3 and c == 'b': c = 'n'
                if u < .12 or (q[0], q[1] + 1) not in best: c = 'k'
            px[(q[0], q[1] - round(gone * gone * 12 * h)) if gone else q] = c      # what goes, climbs
        return px
def dab(text, x, y, l=2):                           # a print of the brush, its lower left at x, y. # ink, r red, W the paper, h an eye, t a tongue
    I = INKS[l]; R = text.split(); x, y = round(x), round(y); return {(x + i, y - len(R) + 1 + j): {'#': I['body'], 'r': I['red'], 'c': I['cut'] or 'l', 'h': 'yrr'[l - 1] if l else 'k', 't': 'urr'[l - 1] if l else 'k'}.get(c, c) for j, r in enumerate(R) for i, c in enumerate(r) if c != '.' and not (c == 'c' and not I['cut'])}
