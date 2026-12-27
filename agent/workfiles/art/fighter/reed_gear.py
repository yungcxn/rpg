# reed_gear.py: what the drawn bow wears. 1 split cane along forearms and shins, bound in red. 2 and a bow of dark horn down his back. 3 steel splints, three leaves of spring steel over his shoulder
from reed_body import *
SLAT = {1: ('sko', 'sko'), 2: ('oop', 'oup'), 3: ('WkyW'[:3], 'ykb')}; SHIN = {1: ('sko', 'oku'), 2: ('bkp', 'nkw'), 3: ('Wky', 'ykb')}; TIP = {1: 'so', 2: 'sp', 3: 'Wy'}      # lit slat, gap, dark slat for near, far; the ends past the joint
def curve(P, n=60):                                     # a smooth line through points
    out = []; m = len(P) - 1
    for i in range(n + 1):
        u = min(m - .001, i / n * m); j = int(u); t = u - j; p = [P[max(0, min(m, j + k))] for k in (-1, 0, 1, 2)]
        out.append(tuple(.5 * (2 * p[1][z] + (p[2][z] - p[0][z]) * t + (2 * p[0][z] - 5 * p[1][z] + 4 * p[2][z] - p[3][z]) * t * t + (3 * p[1][z] - p[0][z] - 3 * p[2][z] + p[3][z]) * t ** 3) for z in (0, 1)))
    return out
def slats(a, b, tones, n, more=4, tip='s', bind=(.2,)):    # two straight splints along a limb from b (wrist, ankle) past a (elbow, knee), a dark gap between them, one end longer, bound in red
    px = {}; d = math.dist(a, b) or 1; u, v = (a[0] - b[0]) / d, (a[1] - b[1]) / d; bone(px, b, (a[0] + u * more * .5, a[1] + v * more * .5), 3.2 - .6 * n, 3.2 - .6 * n, tones); q = {}
    bone(q, (a[0] + u * more * .5, a[1] + v * more * .5), (a[0] + u * more, a[1] + v * more), 1.6, 1, tip[n]); px.update(q)
    for k in bind: p = (b[0] + u * d * k, b[1] + v * d * k); bone(px, (p[0] - v * 2, p[1] + u * 2), (p[0] + v * 2, p[1] - u * 2), 1.4, 1.4, 'rw'[n])
    return px
class Canes(Gear):
    def __init__(s, level): s.level = level
    def hand(s, at, ang, n, m):
        e = m.elbow[n]; d = math.dist(e, at) or 1; h = (at[0] + (e[0] - at[0]) * 3 / d, at[1] + (e[1] - at[1]) * 3 / d)
        return slats(e, h, SLAT[s.level][n], n, 5, TIP[s.level], (.2, .8) if s.level == 2 else (.3,))
    def knee(s, at, ang, n, m):
        f = m.footat[n]; d = math.dist(at, f) or 1; k = 1.5 if f[1] < -2.5 else 2.5; b = (f[0] + (at[0] - f[0]) * k / d, f[1] + (at[1] - f[1]) * k / d); return slats(at, b, SHIN[s.level][n], n, 3.5, TIP[s.level], (.5,))
    def back(s, m, t, o):                               # a place at his back: t from belt 0 to nape 1, o px behind
        return m.on_spine(t, -o * (-1 if m.p.view == 'left' else 1))
    def under(s, m): return {} if s.level == 1 else s.horn(m) if s.level == 2 else s.leaves(m)
    def horn(s, m):                                     # the bow of dark horn, its grip between his shoulders, both tips stand clear of him; the further he is drawn the further both tips come back
        side = -1 if m.p.view == 'left' else 1; b = m.p.bent; G = s.back(m, m.p.grip, 6); ax = m.p.tilt * side + (m.p.a[0] if m.p.air else 0); u = UP(ax); z = m.p.size; D = lambda e, o: (G[0] + u[0] * e * z + u[1] * o * z * side, G[1] + u[1] * e * z - u[0] * o * z * side)
        L = curve([D(-14 + 8 * b, 3 + 9 * b), D(-9 + 4 * b, .5 + 5 * b), D(-5 + b, 1.8 * b), D(0, 0), D(6, 1.8 * b), D(14 - b, .5 + 5 * b), D(20 - 2 * b, 3 + 9 * b)], 110); L = [(x, min(y, -2)) for x, y in L]; px = {}; n = len(L) - 1
        for i, (x, y) in enumerate(L):
            q = abs(i / n - .5) * 2; w = 3 - 1.6 * q ** 2; j = min(n - 1, i); e = math.dist(L[j], L[j + 1]) or 1; c, v = (L[j + 1][0] - L[j][0]) / e, (L[j + 1][1] - L[j][1]) / e
            for k in range(-4, 5):
                if abs(k / 2) <= w / 2: px[round(x - v * k / 2), round(y + c * k / 2)] = 'w'
        for i in (20, 90): px[round(L[i][0]), round(L[i][1])] = 's'
        return px
    def leaves(s, m):                                   # three leaves of spring steel out of his belt, unequal; shut while he stands, the more he is drawn the wider they fan
        px = {}; side = -1 if m.p.view == 'left' else 1; b = m.p.bent
        x0, y0 = s.back(m, .1, 4); base = m.p.a[0]; more = (m.p.a[1] - m.p.a[0])
        for l, g0, g1 in ((18, -44, -84), (24, -26, -52), (29, -8, -20)):
            L = [(x0, y0)]; g2 = {18: 4, 24: 14, 29: 24}[l] + m.p.tail - base; g = lerp(lerp(g0, g1, b) * side, g2, max(0, min(1, (-4 - m.p.tilt) / 50))) if not m.p.air else g2      # tilt -54: he ducks, they lie flat along his back
            for i in range(l * 2): t = i / (l * 2); u = UP(base + g + more * t * .8 - side * 14 * t * t); L.append((L[-1][0] + u[0] / 2, L[-1][1] + u[1] / 2))
            n = len(L) - 1; q = {}
            for i, (x, y) in enumerate(L):
                j = min(n - 1, i); d = math.dist(L[j], L[j + 1]) or 1; u, v = (L[j + 1][0] - L[j][0]) / d, (L[j + 1][1] - L[j][1]) / d; r = 2.4
                for k in range(-4, 5):
                    z = k / 2
                    if abs(z) <= r / 2: q[round(x - v * z), round(y + u * z)] = 'k' if i == n - 5 and abs(z) < .4 else 'W' if z * side < -.3 else 'y' if i > n - 8 else 'b'
            px.update(ink(q))
        return px
