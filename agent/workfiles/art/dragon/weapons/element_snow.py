# element_snow.py: c2, snow: driven flakes in long slanting streaks, hail, low sheets of drift; no bands; the grass is white where it turned. used by element.py
from element_kit import *
class Snow(Kit):
    SAYS = {'his breast: the third, and they burn': 'his breast: the third, and it hails', 'his breast on the third: now they burn': 'his breast on the third: now it hails', 'three blows gave him three, they burn': 'three blows gave him three, with hail in them'}
    def streak(s, D, x, y, dx, dy, l, front, thick):      # one flake, driven: a white head, its way behind it, blue below
        for j in range(fl(l)):
            X, Y = fl(x - dx * j), fl(y + dy * j); q = j / l; D[X, Y] = ('W' if q < .8 else 'y') if front else ('W' if q < .3 else 'y' if q < .7 else 'b')
            if front and thick and q < .7: D[X, Y + 1] = 'W' if q < .25 else 'y'; D.setdefault((X, Y + 2), 'b')
            elif front: D.setdefault((X, Y + 1), 'b')
    def field(s, w, F, B, t, n, R, H, prof, open_=.27):   # many of them on one turning wall; before they climb to the right, behind to the left
        for i in range(n):
            if noise2(i, 21) < w.thin * 1.1: continue
            v = .2 + .13 * noise2(i, 1); k = (i * .618 + t * .009 * (.6 + noise2(i, 3))) % 1; a = i * 2.4 - t * v; z = math.sin(a); r = R * prof(k) * (.82 + .3 * noise2(i, 5)); x, _ = w.axis(k); l = (3 + 8 * abs(z)) * (.55 + .8 * noise2(i, 7)); X, U = x + math.cos(a) * r, k * H - z * r * open_
            if U > 1: s.streak(F if z >= 0 else B, X, -U, 1 if z >= 0 else -1, .5, l, z >= 0, noise2(i, 9) < .2 + .18 * s.L)
    def hail(s, w, F, B, t, n, R, H, prof):
        for i in range(n):
            if noise2(i, 22) < w.thin: continue
            a = i * 1.7 - t * (.17 + .08 * noise2(i, 2)); k = .12 + .8 * ((i * .381 + t * .006) % 1); z = math.sin(a); r = R * prof(k) * 1.08; x, _ = w.axis(k); lay(F if z >= 0 else B, ({(0, 0): 'W', (1, 0): 'W', (2, 0): 'y', (0, 1): 'W', (1, 1): 'y', (2, 1): 'b', (0, 2): 'y', (1, 2): 'b', (-1, 1): 'b'}, {(0, 0): 'W', (1, 0): 'y', (0, 1): 'y', (1, 1): 'b'})[i % 2], x + math.cos(a) * r, -(k * H - z * r * .27))
    def drift(s, w, t, R, n, flat_=.34, tall=6.):         # sheets that run along the ground round its foot: a steep white front, a long torn tail
        F, B = {}, {}
        for i in range(n):
            v = (.17, .12, .2, .145)[i % 4]; a0 = i * TAU / n + .8 * noise2(i, 4) - t * v; long = 1.1 + .9 * noise2(i, 6); r = R * (.8 + .35 * noise2(i, 8)); m = int(long * r) + 1
            for j in range(m):
                u = j / m; a = a0 + u * long; z = math.sin(a); hi = tall * (.6 + .6 * noise2(i, 3)) * min(1, u * 6 + .4) * (1 - u) ** .7 * min(1, w.size * 1.2 if hasattr(w, 'size') else 1)
                for e in range(fl(hi)):
                    if soft(u * 22, e * 1.6 - t * .3, i) < .1 + .55 * u + w.thin * .6 if hasattr(w, 'thin') else soft(u * 22, e * 1.6 - t * .3, i) < .1 + .55 * u: continue
                    (F if z >= 0 else B)[fl(math.cos(a) * r), fl(z * r * flat_ - e)] = 'W' if e > hi * .45 else 'y' if e else 'b'
        return F, B
    def whirl(s, w, sc, t):
        if w.size < .12 and not w.goal or w.thin > .95: return
        F, B = {}, {}; R = w.r * w.size ** .7; H = w.h * w.size; eye = w.eye; prof = w.gain if eye else lambda k: .5 + .3 * k + .75 * max(0, 1 - k / .4) ** 1.6
        for i in range(3 - s.L): thread(w, F, B, t, i + 1, prof, .9, .24, 'Wyb', .5)
        s.field(w, F, B, t, (26, 52, 78)[s.L - 1] + 40 * eye, R, H, prof); s.L > 1 and s.hail(w, F, B, t, 3 * s.L + 4 * eye, R, H, prof)
        f, b = s.drift(w, t, R * (1. if eye else 1.25), 1 + s.L, tall=3 + 1.6 * s.L); F.update(f); B.update(b); put2(sc, w, F, B)
        if w.goal and s.n % 5 == 1: s.white(w.x, w.y, R * (1.05 if eye else 1.2), 38, eye)
        if not w.goal and not getattr(w, 'spent', 0): w.spent = 1; [s.flake(w.x + s.rnd(-1.2, 1.2) * R, w.y + s.rnd(-6, 8), s.rnd(4, w.h)) for _ in range(12 + 12 * s.L)]
    storm = whirl
    def flake(s, x, y, up): f = s.rnd(0, 6); p = s.add(x, y, up, 0, 0, 0, .06, 46, lambda p: {(fl(2 * math.sin(p.t * .22 + f)), 0): 'W', (fl(2 * math.sin(p.t * .22 + f)) + 1, 0): 'y', (fl(2 * math.sin(p.t * .22 + f)), 1): 'b'}, lambda p: s.print_(p.x, p.y, {(0, 0): 'W', (1, 0): 'y', (-1, 0): 'W'}, 16, 8)); p.drag = .93
    def white(s, x, y, r, life, hollow=False):    # the grass white: lying in tufts, thick on one side, a blue lower edge
        px = {}; q = s.n % 5 + 3
        for a in range(-fl(r * 1.15), fl(r * 1.15) + 1):
            for b in range(-fl(r * .4) - 1, fl(r * .4) + 2):
                m = math.hypot(a / r, b / (r * .34 + 1)); m = abs(m - .85) * 1.6 if hollow else m
                if soft(a * 1.1, b * 2.6, q) > .56 + .36 * m + (.0 if s.L > 1 else .05): px[a, b] = 'W'
        px.update({(a, b + 1): 'y' for a, b in list(px) if (a, b + 1) not in px}); s.print_(x, y, px, life, 22)
    def ring(s, w, sc, t):                      # round him, one for each blow: a belt of driven flakes; a second, slanting against it; low drift with hail
        F, B = {}, {}
        for i in range(3):
            g = w.on[i]
            if g <= 0: continue
            up, rr, v, tilt, a0 = w.WAYS[i]; up = (11, 24, 3)[i]; R = w.r * rr * 1.02; sg = 1 if v > 0 else -1
            if i == 2: f, b = s.drift(w, -t, R, 4, tall=6.5 * g); F.update(f); B.update(b)
            for j in range(int((16 + 9 * s.L) * g)):
                a = a0 + v * 1.5 * t - sg * (4.3 * ((j * .618) % 1) ** 1.2); z = math.sin(a); r = R * (.94 + .16 * noise2(j, i)); y = up + (3 + 2 * s.L) * (noise2(j, i + 4) - .3) - z * r * .34 + tilt * math.cos(a) * r; d = sg * (-1 if z >= 0 else 1); l = (3 + 7 * abs(z)) * (.6 + .7 * noise2(j, i + 8))
                if y > 0 and not (z > .5 and noise2(j, 30) < .45): s.streak(F if z >= 0 else B, math.cos(a) * r, -y, d, (.45, -.35, .2)[i], l, z >= 0, noise2(j, i + 12) < .1 + .1 * s.L)
            if i == 2 or s.L == 3:
                for j in range(3): a = a0 + v * 1.4 * t + j * 2.2; z = math.sin(a); lay(F if z >= 0 else B, {(0, 0): 'W', (1, 0): 'W', (0, 1): 'y', (1, 1): 'b', (2, 1): 'b'}, math.cos(a) * R, -max(3, up + 3 - z * R * .34))
        for D, dy in ((B, -3), (F, 4)): D and sc.put(Cell(D, True), w.x, w.y + dy, lift=dy, shadow=False, z=dy * 1.5)
        max(w.on) > .5 and s.n % 9 == 0 and s.white(w.x, w.y, w.r, 34, True)
    def mark(s, c, x, y, rx, ry=None, life=40): s.white(x, y, rx, life)
    def scuff(s, c, x, y, r, life=44): s.white(x, y, r, min(life, 34))
    def spray(s, kind, x, y, up, n, power, way):
        for i in range(n): a = math.radians((way or 0) + s.rnd(-50, 50)); s.add(x, y, max(1, up), math.cos(a) * power * s.rnd(.3, .8), 0, s.rnd(.4, 1.5), .18, 24, lambda p: {(0, 0): 'W', (1, 0): 'y', (0, 1): 'b'})
    def sign(s, f, n):                          # stack, slow: it hangs white on his back and icicles grow: thicker with each
        D = {}; c = min(s.L, n / 7)
        for x in range(-7, 8):
            for e in range(fl(c * .9 + .8 * soft(x * 2, 4, 6))): D[x, -f.high + 2 + abs(x) // 3 - e] = 'W' if e else 'y'
        for x, l in ((-6, 3), (-1, 2), (5, 4)): [D.update({(x, -3 + e): 'W' if e < 1 else 'y'}) for e in range(fl(l * c / 3))]
        return D
