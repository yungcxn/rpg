# reed_gear.py: what the reed wears. 1 split cane along forearms and shins, bound in red. 2 and a bow of dark horn down his back. 3 steel splints, three leaves of spring steel over his shoulder
from reed_body import *
SLAT = {1: ('sko', 'oku'), 2: ('oop', 'uuw'), 3: ('WkyW'[:3], 'ykb')}; SHIN = {1: ('sko', 'oku'), 2: ('bkp', 'nkw'), 3: ('Wky', 'ykb')}; TIP = {1: 'so', 2: 'sp', 3: 'Wy'}      # lit slat, gap, dark slat for near, far; the ends past the joint
def curve(P, n=60):                                     # a smooth line through points
    out = []; m = len(P) - 1
    for i in range(n + 1):
        u = min(m - .001, i / n * m); j = int(u); t = u - j; p = [P[max(0, min(m, j + k))] for k in (-1, 0, 1, 2)]
        out.append(tuple(.5 * (2 * p[1][z] + (p[2][z] - p[0][z]) * t + (2 * p[0][z] - 5 * p[1][z] + 4 * p[2][z] - p[3][z]) * t * t + (3 * p[1][z] - p[0][z] - 3 * p[2][z] + p[3][z]) * t ** 3) for z in (0, 1)))
    return out
def slats(a, b, tones, n, more=4, tip='s', bind=(.2,)):    # two straight splints along a limb from b (wrist, ankle) past a (elbow, knee), a dark gap between them, one end longer, bound in red
    px = {}; d = math.dist(a, b) or 1; u, v = (a[0] - b[0]) / d, (a[1] - b[1]) / d; bone(px, b, (a[0] + u * more * .5, a[1] + v * more * .5), 3.2, 3.2, tones); q = {}
    bone(q, (a[0] + u * more * .5, a[1] + v * more * .5), (a[0] + u * more, a[1] + v * more), 1.6, 1, tip[n]); px.update(q)
    for k in bind: p = (b[0] + u * d * k, b[1] + v * d * k); bone(px, (p[0] - v * 2, p[1] + u * 2), (p[0] + v * 2, p[1] - u * 2), 1.4, 1.4, 'rw'[n])
    return px
class Canes(Gear):
    def __init__(s, level): s.level = level
    def hand(s, at, ang, n, m):
        if m.p.near is None and not m.bow: e, h = ((-6, -8), (-11.5, -6.5)) if n == 0 else ((4, -7), (9, -7.5))
        else: e = m.elbow[n]; d = math.dist(e, at) or 1; h = (at[0] + (e[0] - at[0]) * 3 / d, at[1] + (e[1] - at[1]) * 3 / d)
        return slats(e, h, SLAT[s.level][n], n, 5, TIP[s.level], (.2, .8) if s.level == 2 else (.3,))
    def knee(s, at, ang, n, m):
        f = m.footat[n]; d = math.dist(at, f) or 1; k = 1.5 if f[1] < -2.5 else 2.5; b = (f[0] + (at[0] - f[0]) * k / d, f[1] + (at[1] - f[1]) * k / d); return slats(at, b, SHIN[s.level][n], n, 3.5, TIP[s.level], (.5,))
    def on(s, m):
        if m.bow: return {}
        px = {}
        for n in (1, 0): x, y = m.footat[n]; px.update(ink(slats((x, y - 4), (x, y - 2), SHIN[s.level][n], n, 2, TIP[s.level], (0,))))
        return px
    def back(s, m, t, o):                               # a place at his back: t from belt 0 to nape 1, o px behind
        if m.bow: return m.on_spine(t, -o * (-1 if m.p.view == 'left' else 1))
        return -.5 - o, -5 - 7 * t
    def under(s, m): return {} if s.level == 1 else s.horn(m) if s.level == 2 else s.leaves(m)
    def horn(s, m):                                     # the bow: held at his belt, both tips stand off him, one behind his heel, one behind his nape
        B = lambda t, o: s.back(m, t, o); side = -1 if m.p.view == 'left' else 1; w0 = B(-.1, 6); hip = m.belt if m.bow else (-.5, -5); fx = (m.footat[0][0] + m.footat[1][0]) / 2 if m.bow and not m.p.air else hip[0] - UP(m.p.roll)[0] * 9; fy = m.footat[0][1] if m.bow and not m.p.air else hip[1] - UP(m.p.roll)[1] * 9
        gx, gy = hip[0] - fx, hip[1] - fy; d = math.hypot(gx, gy) or 1; ux, uy = gx / d, gy / d; D = lambda e, o: (hip[0] - ux * e + uy * o * side, hip[1] - uy * e - ux * o * side); bent = m.p.a[1] * side / 90 if m.bow else 0; tight = 1 - .45 * min(1, max(0, -bent)) - .5 * min(1, max(0, bent)); fore = min(1, max(0, bent * 1.4)); low = [D(d * lerp(.5, .8, fore), lerp(18 * tight, 9, fore)), D(d * lerp(.5, .66, fore), lerp(14 * tight, 7, fore)), D(d * .25, lerp(8.5, 7, fore))]
        L = curve([*low, w0, B(.55, 7), B(1.05, 10.5 * tight), B(1.45, 15 * tight), B(lerp(1.4, 1.75, fore), 19 * tight)], 90); L = [(x, min(y, -2)) for x, y in L]; px = {}; n = len(L) - 1
        for i, (x, y) in enumerate(L):
            q = abs(i / n - .45) * 2; w = 2.4 - 1.2 * q; j = min(n - 1, i); e = math.dist(L[j], L[j + 1]) or 1; u, v = (L[j + 1][0] - L[j][0]) / e, (L[j + 1][1] - L[j][1]) / e
            for k in range(-4, 5):
                o = k / 2
                if abs(o) <= w / 2: px[round(x - v * o), round(y + u * o)] = 's' if q > .84 else 'p' if o * side < 0 else 'w'
        for i in (34, 46): x, y = L[i]; px.update({(round(x + a), round(y + b)): 'r' for a in (-1, 0, 1) for b in (0, 1)})
        return px
    def leaves(s, m):                                   # three leaves of spring steel out of his belt, unequal; shut while he stands, the more he is bent the wider they fan
        px = {}; side = -1 if m.p.view == 'left' else 1; b = min(1, abs(m.p.a[1] - m.p.a[0]) / 50 + abs(m.p.a[0]) / 90) if m.bow else 0
        x0, y0 = s.back(m, .1, 4); base = m.p.a[0] if m.bow else 0; more = (m.p.a[1] - m.p.a[0]) if m.bow else 0
        for l, g0, g1 in ((18, -44, -84), (24, -26, -52), (29, -8, -20)):
            L = [(x0, y0)]; g = lerp(g0, g1, b) * side
            for i in range(l * 2): t = i / (l * 2); u = UP(base + g + more * t * .8 - side * 14 * t * t); L.append((L[-1][0] + u[0] / 2, L[-1][1] + u[1] / 2))
            n = len(L) - 1; q = {}
            for i, (x, y) in enumerate(L):
                j = min(n - 1, i); d = math.dist(L[j], L[j + 1]) or 1; u, v = (L[j + 1][0] - L[j][0]) / d, (L[j + 1][1] - L[j][1]) / d; r = 2.4
                for k in range(-4, 5):
                    z = k / 2
                    if abs(z) <= r / 2: q[round(x - v * z), round(y + u * z)] = 'k' if i == n - 5 and abs(z) < .4 else 'W' if z * side < -.3 else 'y' if i > n - 8 else 'b'
            px.update(ink(q))
        return px
