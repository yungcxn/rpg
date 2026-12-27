# black_wall.py: the deed of light 3. where the third breath ends it stands up across its way, a slanting row of five tongues, shut at its foot, a second long; who walks into it is thrown back and wears it; a heavy takes it along as one great fire
from black_fire import *
class Wall:
    """x y: the middle of its foot; f: the way it was breathed; deep: half its width on the ground, up and down the view; life frames. up, pull, stop, on, point as Lie has them"""
    def __init__(s, c, x, y, L, f=1, deep=12, life=36, high=34): s.c, s.x, s.y, s.L, s.f, s.deep, s.life, s.high, s.t0, s.pull, s.up, s.on, s.stop, s.point, s.rx = c, x, y, L, f, deep, life, high, c.t, 0., 0., True, None, (x, y - 14), 0; c.each.append(s.draw)
    def at_(s, v): return s.x + s.f * (25 * v - 3 * v * v), s.y + s.deep * v
    def end(s): s.life = min(s.life, s.c.t - s.t0)
    def solid(s): return s.on and s.pull == 0 and 1 <= s.c.t - s.t0 < s.life
    def near(s, x, y, r=9): v = (y - s.y) / s.deep; return abs(v) < 1.1 and abs(x - s.at_(max(-1, min(1, v)))[0]) < r
    def draw(s, sc, t):
        k = t - s.t0; out = max(0, (k - s.life) / 15)
        if not s.on or k < 0: return
        if out >= 1: s.on = False; return
        N = 5; g = {}
        for i in range(-s.deep - 4, s.deep + 5):          # its foot: burnt, torn, no line
            if soft(i * .7, 4, 11) < .25 + out * 1.6 or k < abs(i / s.deep) * 3.2 + 1: continue
            v = i / s.deep; x, y = s.at_(v); w = (6.5 * (1 - .5 * v * v) + 9 * (soft(i * .9, 3, 7) - .5)) * min(1, (k + 2) / 5) * (1 - out) * (1 - s.pull)
            if w < 2.4: continue
            for a in range(-fl(w) - 1, fl(w) + 2): m = abs(a) + 2 * soft(a * .6, i * .8, 5); m < w + 1 and g.__setitem__((fl(x) + a, fl(y)), 'k' if m < w * .6 else 'n' if m < w else 'g')
        sc.flat(Cell(g), 0, 0)
        for i in range(N):                                # one closed mass at the foot, five torn tongues of unlike height out of it, the nearest last
            v = (2 * i - N + 1) / (N - 1); x, y = s.at_(v); q = Sheet(); j = k - abs(v) * 3.2
            if j < 0: continue
            rise = (.45, .95, 1.18, 1.1, 1.03)[min(4, int(j))] if j < 5 else 1 + .07 * math.sin(k * .5 + i * 2.1); o_ = max(0, min(1, out * 1.35 - .3 * rnd(i, 8))); h = s.high * (.74, 1.16, .60, 1.34, .84)[i] * rise * (1 + .4 * s.up); wd = (7, 8.6, 6.6, 9.4, 7.4)[i] * min(1, .5 + .25 * j)
            if h * (1 - o_) < 3: continue
            up = y + 1 - s.high * .5 * o_ ** 1.5; plume(q, x, up, wd, h, k * 1.3, i * 1.7, min(.9, o_), o_ ** 1.2, bend=s.f * (13, 9, 18, 12, 20)[i], wave=18)
            a = (-1, 1, 1, -1, 1)[i]; plume(q, x + a * wd * .75, up, wd * .62, h * (.62, .44, .72, .5, .58)[i], k * 1.6, i * 2.3 + 1, min(.9, o_), o_ ** 1.2, bend=s.f * 22 + 8 * a, wave=24)
            if not out:                                   # its foot runs into the next one's
                for n in (-1, 1):
                    x2, y2 = s.at_(v + n * .25) if abs(v + n * .25) <= 1 else (x, y)
                    for m in range(3): q.ball(x2, y2 - 1 - 3 * m, 6.5 - 1.4 * m, .9, .5)
            u = (k * .045 + i * .37) % 1; m = h * (.85 + .6 * u); i % 2 and not out and flame(q, x + s.f * m * .22, y - m, -90 + 24 * s.f, 7 * (1 - u) ** .5, 2 * (1 - u) ** .6, .3, 20 * s.f, 20, i)
            top = y - h * .34; d = folds(q.black(k + i * 5, 'W', .30 if not out else .5), k + i * 9); d = {(a, b): c for (a, b), c in d.items() if b <= s.y + s.deep * max(-1.15, min(1.15, (a - s.x) * s.f / 25)) + 5 - 7 * soft(a * .30, i * .5, 6) - 5 * soft(a * .9, i, 4)}; d = {p: ('k' if p[0] % 3 else 'n') if c == 'W' and p[1] > top else c for p, c in d.items()}; lay(sc, cut(pulled(d, *s.point, s.pull, i), 5 if out < .4 else 5 + 220 * (out - .4)), y, .5, True)
