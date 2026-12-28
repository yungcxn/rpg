# w_kept_stone.py: the two drawings that carry the weapon (fix round). keep(): the kept stone, one broken block with a high and a low end, turf on it when
# cold, red in its cracks, then black plates over a white heart that sheds flakes. pieces he wears: w_kept_c.py. python3 w_kept_stone.py -> stone.png
from w_kept import *
STONE_ = (np.array([(-1.0, -.62, .4), (.1, -.86, .56), (1.22, -.66, .3), (1.0, -.55, -.42), (-.35, -.74, -.5), (-1.24, -.4, -.2),
                    (-1.06, .72, .3), (-.42, .98, .5), (1.02, -.02, .34), (.9, .1, -.38), (-.1, .66, -.46), (-.8, .95, -.2)]),
          [[5, 4, 3, 2, 1, 0], [6, 7, 10, 11], [7, 8, 9, 10]] + [[i, (i + 1) % 6, 6 + (i + 1) % 6, 6 + i] for i in range(6)])
CELLS = np.array([(-.85, .45, .3), (.05, -.05, .55), (1.05, -.4, .2), (-.75, -.5, .3), (.5, .35, 0), (-.5, .95, 0), (.75, -.75, .4), (.4, -.3, -.6), (-.9, .1, -.4)])
def solid(a, c, mesh, R, x, y, size):                # flat faces, back to front: (mask, its px as places on the solid, how lit, up it looks, its corners) a face
    V, F = mesh; P3 = V * size @ R.T; S = P3 @ CAM.T; pt = [(x + q[0], y - q[1]) for q in S]; cen = P3.mean(0); out = []
    for f in F:
        q = P3[f]; nor = sum(np.cross(q[j] - q[0], q[j + 1] - q[0]) for j in range(1, len(q) - 1)); nor /= np.linalg.norm(nor) or 1; nor = -nor if nor @ (q.mean(0) - cen) < 0 else nor
        if (CAM @ nor)[2] > .02: out.append((float(S[f].mean(0)[2]), f, float(nor @ LITE)))
    for _, f, d in sorted(out, key=lambda q: q[0]):
        poly = [pt[j] for j in f]; m = fill(a, poly, None)
        if m.sum() < 2: continue
        A = np.array([(px, py, 1) for px, py in poly]); K = np.linalg.lstsq(A, V[f], rcond=None)[0]; yield m, np.stack((XX[m], YY[m], np.ones(m.sum())), 1) @ K, d, poly
def edges(a, poly, m, d, tones):                     # the edges of a lit face that look up and left
    cx, cy = sum(p[0] for p in poly) / len(poly), sum(p[1] for p in poly) / len(poly)
    for e in zip(poly, poly[1:] + poly[:1]):
        if (e[0][0] + e[1][0]) / 2 * .5 + (e[0][1] + e[1][1]) / 2 < cx * .5 + cy - .5: q = np.zeros_like(m); dotted(q, e); a[q & m & (grain(4, 4, 9) > .25)] = NUM[tones]
def seam(O, size, cells=CELLS, part=1.0, seed=3):    # px from the nearest break between two plates; only part of the breaks are there
    D = np.sqrt(((O[:, None, :] - cells[None]) ** 2).sum(2)); i = np.argsort(D, 1)[:, :2]; p = np.arange(len(O)); v = (D[p, i[:, 1]] - D[p, i[:, 0]]) * size * .62; n = len(cells); lo, hi = np.minimum(i[:, 0], i[:, 1]), np.maximum(i[:, 0], i[:, 1]); return np.where(hash_(lo, hi, seed) < part, v, 9.0), i[:, 0]
def keep(a, c, x, y, r, heat=0, spin=0, t=0, tilt=(16, 28)):        # the kept stone at x, y, r half its length; heat 0 1 2 on it, spin degrees in the picture
    R = rot3(0, 0, -spin) @ rot3(tilt[0], tilt[1], 0); M = np.zeros((H, W), bool); h = min(2, max(0, round(heat)))
    for m, O, d, poly in solid(a, c, STONE_, R, x, y, r):
        M |= m; now = np.full(len(O), NUM['k' if d < -.1 else 'n' if d < .5 else 'b'] if h == 0 else NUM['k' if d < .3 else 'n' if d < .9 else 'b' if h == 1 else 'n']); v, cell = seam(O, r, part=(.0, .7, 1)[h]); a[m] = now
        if h == 0:
            chip = np.zeros((H, W), bool); chip[m] = hash_(cell, cell * 5, 7) < .3; a[m & chip] = NUM['k' if d < .5 else 'n']; v0, _ = seam(O, r, part=.3); z = np.zeros((H, W), bool); z[m] = v0 < .7; a[z] = NUM['k']; lay = O[:, 1] * 3.1 + .5 * zig(O[:, 0] * 2 + O[:, 2], 5); e = lay - np.floor(lay) < 2.1 / r; z[:] = False; z[m] = e & (hash_(np.floor(O[:, 0] * 2.2).astype(int), np.floor(lay).astype(int), 4) > .4); a[z & (abs(d) < .9)] = NUM['k' if d < .62 else 'n']
        edges(a, poly, m, d, ('y' if d > .5 else 'b') if h == 0 else 'b') if d > (.1 if h == 0 else .45) else None
        if h == 0:                                   # turf on its high end, blades hang down its sides
            g = O[:, 0] + .55 * O[:, 2] - 1.1 * (O[:, 1] - .62) + .5 * (grain(2.2, 3, 5)[m] - .5); q = a[m]; blade = grain(1.3, 9, 6)[m]; q[(g < -.62 + .5 * (blade - .5)) & (O[:, 1] > .15)] = NUM['g']; q[(g < -.8) & (O[:, 1] > .4) & (d > .2)] = NUM['l']; a[m] = q
        else:
            q = a[m]
            for k, z in ((('w', 1.25), ('r', .7)), (('r', 1.75), ('o', 1.25), ('W', .75)))[h - 1]: q[v < z] = NUM[k]
            a[m] = q
    o = grown(M) & ~M; a[o] = NUM['k']
    if h == 2: e = o & (noise(XX / 2.6, YY / 2.6 + t * .5, 8) > .36); a[e] = NUM['o']; e2 = grown(e) & ~grown(M) & (noise(XX / 2, YY / 2 + t * .7, 5) > .62); a[e2] = NUM['r']
    if h == 1: e = o & (noise(XX / 3, YY / 3 + t * .3, 8) > .66); a[e] = NUM['w']
    c.lit |= M | o; return M
def flakes(a, c, pts, r, t, heat=2):                 # crust that tears off a stone in flight: angular bits along its way, white to red to nothing
    n = len(pts)
    for i in range(0, n, 3):
        u = i / max(1, n - 1); x, y = pts[i]; o = r * (hash_(i + t // 5, 7, 2) * 2 - 1) * 1.15; q = r * (hash_(i + t // 5, 3, 6) * 2 - 1) * .8
        if hash_(i, t // 4, 9) < .45: crumb(a, c, x + o, y + q, (1.0 + 2.4 * u) * (r / 14), t * .5 + i, 3 if u > .75 else 2 if u > .4 else 1, i)
# what he wears: four unlike pieces. a face is (tone, corners) with u along the limb from its end toward the body, v ahead of it; joints between the plates stay dark
PIECE = dict(
    N=[('n', ((1.5, -2.6), (1.5, 1.2), (9, 1.0), (8.2, -2.4))), ('b', ((1.5, 1.2), (1.5, 4.4), (8.6, 4.8), (9, 1.0))), ('n', ((10, -1.6), (10, 1.6), (14, 1.2), (13, -.8))), ('b', ((10, 1.6), (9.6, 5.8), (14, 1.2)))],
    F=[('n', ((1.5, -3.0), (1.5, 1.6), (6.4, 2.2), (7.4, -3.4))), ('b', ((1.5, 1.6), (1.5, 4.8), (5.2, 5.2), (6.4, 2.2))), ('n', ((8.2, -3.2), (7.4, 2.0), (10.6, 1.0), (11.2, -2.6)))],
    n=[('n', ((5.6, -5.2), (5.6, 5.0), (-1.4, 5.4), (-2.0, -5.4))), ('b', ((5.6, -5.2), (4.4, -7.0), (-2.6, -7.2), (-2.0, -5.4))), ('b', ((-1.4, 5.4), (-1.6, 2.4), (-5.6, 2.6), (-5.2, 5.2))), ('n', ((-1.8, 1.6), (-2.0, -1.6), (-6.4, -1.6), (-6.2, 1.8))), ('b', ((-2.0, -2.4), (-2.0, -5.4), (-5.4, -5.2), (-5.6, -2.4)))],
    f=[('n', ((4.6, -2.6), (3.6, 3.2), (-6.0, 1.0), (-1.6, -3.0))), ('b', ((4.6, -2.6), (-1.6, -3.0), (-6.0, 1.0), (.6, -.4)))])
CRACK = dict(N=((3, 4), (5.4, .6), (7.4, 2.6), (9.4, -.6)), F=((2, 3), (4.4, -.4), (6.6, .8), (9.6, -1.4)), n=((5, -3.6), (2, .8), (-1, -1.2), (-4.6, .8)), f=((3.6, 0), (.6, -1.2), (-1.4, 1), (-4, .4)))
for _k, _s, _d in (('n', .9, -2.6), ('f', 1.0, -1.6)): PIECE[_k] = [(t, tuple((u * _s + _d, v * _s) for u, v in q)) for t, q in PIECE[_k]]; CRACK[_k] = tuple((u * _s + _d, v * _s) for u, v in CRACK[_k])
def _in(poly, x, y): r = False; [r := r ^ ((ay > y) != (by > y) and x < (bx - ax) * (y - ay) / (by - ay) + ax) for (ax, ay), (bx, by) in zip(poly, poly[1:] + poly[:1]) if ay != by]; return r
@functools.lru_cache(maxsize=None)
def piece(k, ang, heat=1, size=1.0):                 # px round the end of the limb; ang: where the limb comes from, 0 straight above it, degrees toward his front
    A = math.radians(ang); at = lambda u, v: ((u * math.sin(A) + v * math.cos(A)) * size, (-u * math.cos(A) + v * math.sin(A)) * size); px = {}; edge_ = {}; R = round(16 * size)
    for t, poly in PIECE[k]:
        q = [at(*p) for p in poly]; f = {(x, y) for x in range(-R, R + 1) for y in range(-R, R + 1) if _in(q, x + .01, y + .013)}
        for p in f: px[p] = t; edge_.pop(p, None)
        for x, y in f:
            if (x - 1, y - 1) not in f and ((x, y - 1) not in f): edge_[x, y] = 'y' if t == 'b' else 'b'
            elif (x + 1, y) not in f and (x, y + 1) not in f: edge_[x, y] = 'k' if t == 'n' else 'n'
    px.update(edge_); L = [at(*p) for p in CRACK[k]]; hot = [p for p in dots(L) if p in px]
    if k == 'n': top_ = min(y for _, y in px); [px.__setitem__((x, y), 'l' if y < top_ + 2 + (x * 7 % 3 > 0) else 'g') for x, y in list(px) if y < top_ + 3 + x * 5 % 3 and x < 1 and (x * 11 + 3) % 5]      # turf still on it
    for i, (x, y) in enumerate(hot):
        if heat > 1:
            for q in ((x + 1, y), (x, y + 1)) + (((x - 1, y), (x, y - 1)) if heat > 2 else ()):
                if q in px and q not in hot: px[q] = 'r'
    for i, (x, y) in enumerate(hot): px[x, y] = 'krsW'[min(3, heat)] if heat != 1 or i % 7 < 4 else 'k'
    return px | {q: 'k' for x, y in px for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)) if q not in px}
if __name__ == '__main__':
    import sys; from w_kept import boulder; g = nums(Air(3).sc.ground); from w_kept_a import TONE, SIZE_; rows = []
    from types import SimpleNamespace as N_; from fits import figure; L = N_(lit=np.zeros((H, W), bool))
    for j in range(3):
        a = g.copy()
        for h in range(3): M = Rock(boulder((7, 9, 11.5)[h], 5), 25 + j * 40, 40, 30 + j * 30, 1, 7, 2, 1.1).draw(a, L, 30 + h * 70, 26); T_ = [np.array([NUM[m_.get(q, q)] for q in LET]) for m_ in (dict(w='k', r='k', s='k'), dict(n='w', b='r', y='r', W='s', w='o', r='s'), dict(n='s', b='W', y='W', k='o', w='o', r='r'))]; a[M] = T_[h][a[M]]
        for h in range(3): keep(a, L, 30 + h * 70, 78, (10, 12, 14.5)[h], h, j * 47, j)
        for h in range(3): keep(a, L, 30 + h * 70, 26, (10, 12, 14.5)[h], h, 141 + j * 60, j) if j == 9 else None
        rows.append(Image.fromarray(PAL[a]))
    o = Image.new('RGB', (W * 3, H + 504)); [o.paste(q, (W * j, 0)) for j, q in enumerate(rows)]; [o.paste(q.crop((0, 56, W, H)).resize((W * 3, 168), 0), (0, 0 + H + 168 * j)) for j, q in enumerate(rows)]; o.save(f'{OUT}/kept/stone.png')
