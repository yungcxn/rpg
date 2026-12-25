# shape_c.py: twelve shapes the Shard could learn, three ideas each of butcher, sackman, lumberjack, cowboy (scratch/alien/brief9.txt); python3 build.py shape_c [regex]
import math, random
import moves, mob, shard, metal_scale, scale
from scene import *
from scene import stage
from shard import P, G, Key, out_, bite, blow, first, near_to, reach_, sod, shp, prof
from metal_scale import build, poly, fish, tether, plates, calm
SH, F_ = shard.SHAPES, metal_scale.FORMS
B = prof((0, 1, 1), (.5, 4, 4), (1, 1, 1))
def new(name, length, form): SH[name] = shp((length, 0, 0, 0, B)); F_[name] = form
def arc(cx, cy, r, a0, a1, w0, w1, n=9):             # a bowed bar that thins from w0 to w1
    A = [(math.radians(lerp(a0, a1, i / n)), lerp(w0, w1, i / n) / 2) for i in range(n + 1)]; q = lambda s: [(cx + math.cos(a) * (r + s * w), cy + math.sin(a) * (r + s * w)) for a, w in A]; return poly(*q(1), *q(-1)[::-1])
def disc(cx, cy, r, teeth=0, turn=0.0, deep=3, n=20):
    if not teeth: return poly(*[(cx + math.cos(i / n * math.tau) * r, cy + math.sin(i / n * math.tau) * r) for i in range(n)])
    return poly(*[(cx + math.cos(turn + (i + d) / teeth * math.tau) * q, cy + math.sin(turn + (i + d) / teeth * math.tau) * q) for i in range(teeth) for d, q in ((0, r - deep), (.62, r), (.72, r - deep))])
def tone(g, t): return dict(g, tone=t)
# ---- the shapes
def f_hook(m, at, ang, k, t, hot): return build([poly((0, -1.8), (23, -1.8), (23, 1.8), (0, 1.8)), arc(22, -8.5, 8.4, 95, -140, 5, 1), poly((1, -4), (5, -4), (5, 4), (1, 4))], at, ang, k, t, hot, [(15.6, -14, 'W'), (16.4, -15, 'W')])
def f_horns(m, at, ang, k, t, hot): return build([poly((-3, -5), (5, -8), (9, -4), (9, 4), (5, 8), (-3, 5)), arc(9, -15, 12, 100, 2, 8, 1.4), arc(9, 15, 12, -100, -2, 8, 1.4), tone(dict(arc(9, -15, 12, 30, 2, 3.4, 1), bare=True), 'W'), tone(dict(arc(9, 15, 12, -30, -2, 3.4, 1), bare=True), 'W')], at, calm(ang, .4), k, t, hot, [(4, -1, 'r'), (4, 0, 'r')])
def f_skull(m, at, ang, k, t, hot, D=4):             # an ox skull, its two horns, its jaw; behind the jaw the ribs
    w = math.radians(max(0, m.open)); c, s = math.cos(w), math.sin(w); J = lambda x, y: (8 + (x - 8) * c - (y - 4) * s, 4 + (x - 8) * s + (y - 4) * c); ribs = [(*J(12 + 4 * i, 3.5 - d), 'W') for i in range(4) for d in (0, 1, 2)] if m.open > 6 else []
    a = math.radians(calm(ang, .4)); at = (at[0] + D * math.cos(a), at[1] + D * math.sin(a)); return build([poly((-D, -2), (4, -2), (4, 3), (-D, 2)), poly(J(6, 3), J(12, 3.5), J(26, 4), J(27, 8), J(14, 10), J(6, 8)), tone(arc(2, -17, 11, 75, -35, 6, 1), 'y'), poly((3, -8), (10, -12), (18, -10), (23, -4), (31, 0), (31, 5), (24, 5), (12, 5), (4, 4)), tone(arc(14, -19, 11, 95, -25, 6, 1), 'W')], at, calm(ang, .4), k, t, hot, [(15, -5, 'k'), (16, -5, 'r'), (17, -5, 'r'), (16, -4, 'r'), (28, 1, 'k'), (29, 1, 'k')] + [(20 + 2.5 * i, 5.4 + d, 'W') for i in range(4) for d in (0, 1)] + ribs)
def f_rack(m, at, ang, k, t, hot):                   # a butcher's gallows: a post, one arm off it, two hooks under the arm
    hook = lambda q: [poly((17, q - 1.1), (31, q - 1.1), (31, q + 1.1), (17, q + 1.1)), arc(17.5, q - 4.4, 4.4, 88, -110, 3.4, 1.6), tone(dict(arc(17.5, q - 4.4, 4.4, -40, -112, 2.2, 1.4), bare=True), 'W')]
    return build([*hook(14), *hook(27), poly((0, -2.4), (35, -2.4), (35, 2.4), (0, 2.4)), poly((29.5, -6), (35.5, -6), (35.5, 30), (29.5, 30))], at, ang, k, t, hot, [(32, -4, 'k'), (32, 28, 'k')])
def f_cleaver(m, at, ang, k, t, hot): return build([poly((0, -2.4), (13, -2.4), (13, 2.4), (0, 2.4)), poly((11, -6.5), (33, -7.5), (33, 8), (13, 7)), tone(dict(poly((14, 5.4), (32, 6), (32, 8), (14, 7)), bare=True), 'W')], at, ang, k, t, hot, [(28, -4, 'k'), (29, -4, 'k'), (28, -3, 'k'), (29, -3, 'k')])
def f_spade(m, at, ang, k, t, hot): return build([poly((-4, -1.7), (25, -1.7), (25, 1.7), (-4, 1.7)), poly((-7, -5), (-4, -5), (-4, 5), (-7, 5), tone='y'), poly((20, -2.6), (22, -6.6), (33, -6.4), (41, -3.6), (47, 0), (41, 3.6), (33, 6.4), (22, 6.6), (20, 2.6)), tone(dict(poly((20, -.7), (35, -.5), (35, .5), (20, .7)), bare=True), 'k'), tone(dict(poly((33, 4.4), (41, 2), (47, 0), (41, 3.8), (33, 6.6), (22, 6.8), (22, 5)), bare=True), 'W')], at, ang, k, t, hot)
def f_sack(m, at, ang, k, t, hot):                   # cloth: it hangs straight down whatever the hand does; empty it is a rag with a mouth, full it bulges and kicks
    n = int(m.lit); a = math.radians(ang); fl = -1 if math.cos(a) < -.05 else 1; swung = m.busy or hot; o = {}
    if not n:                                        # empty: three folds, the open mouth beside the fist, sewn down one side
        L = 27; W = []; dn = math.radians(ang if swung else 78); wob = math.sin(t * .16) * 1.4
        for i in range(10):
            q = i / 9; b = dn if swung else lerp(dn, math.radians(74 if at[1] < -20 else 40), q); x = at[0] + (math.cos(b) * L * q) * (1 if swung else fl) + (wob * q if not swung else 3 * math.sin(q * 5 + t) * q); y = at[1] + math.sin(b) * L * q; W.append((x, min(y, 0 if not swung else 99), (3, 3.4, 5, 5.8, 6.2, 6.4, 6.6, 6.4, 5.6, 3)[i]))
        M = {}
        for (x0, y0, w0), (x1, y1, w1) in zip(W, W[1:]):
            l = math.dist((x0, y0), (x1, y1)) or 1; ux, uy = (x1 - x0) / l, (y1 - y0) / l
            for s in range(round(l * 2) + 1):
                e = s / (l * 2); w = lerp(w0, w1, e)
                for j in range(-round(w * 2), round(w * 2) + 1): X, Y = round(x0 + ux * l * e - uy * j / 2), round(y0 + uy * l * e + ux * j / 2); Y < 3 and M.__setitem__((X, Y), (j / 2, s + 100 * W.index((x0, y0, w0))))
        N = {q: 5 * abs(v[0] + 1.4 * math.sin(q[1] * .5)) * .9 + q[1] * .7 for q, v in M.items()}; o = plates(N, t, True); o.update({q: 'n' if abs(v[0] + 3) < .6 or abs(v[0] - 2.6) < .5 and v[1] % 100 > 1 else o[q] for q, v in M.items() if q[1] > at[1] + 7 or swung and math.dist(q, at) > 8}); o = ink(o)
        for i in range(2, 9):                        # the seam
            x, y, w = W[i]; e = (round(x + w * .6), round(y - 1)); e in o and o.update({e: 'W', (e[0] + 1, e[1] + 1): 's'})
        o.update(ink({(round(at[0] + fl * p), round(at[1] + q)): 'k' if abs(p - 1) < 4 and q == -6 else 'y' for p, q in [(i, -5 - (i in (-3, -2, 4, 5))) for i in range(-4, 7)] + [(i, -4) for i in range(-3, 6)] + [(i, -3) for i in range(-2, 5)]}))
        return o
    r = (0, 10, 13)[min(2, n)]; e = 13 + r * .8; b = a if swung else math.radians(66 if fl > 0 else 114); C = (at[0] + math.cos(b) * e, at[1] + math.sin(b) * e); C = C if swung else (C[0], min(C[1], -r * .8)); K = [(math.sin(t * .55 + i * 2.3) > .45) * 3.4 for i in range(4)]; M = {}
    for x in range(-20, 21):
        for y in range(-20, 21):
            d = math.hypot(x, y * 1.06) - r - sum(K[i] * max(0, math.cos(math.atan2(y, x) - (.2 + i * 1.5))) ** 6 for i in range(4)) - (1.2 if y > 0 else 0)
            if d < 0: M[round(C[0]) + x, round(C[1]) + y] = 60 + y * 1.1 - x * x / (1.6 * r) + 1.2 * math.sin(x * .8 + t * .3)
    for i in range(19): q = i / 18; w = 2.2 + 3.4 * q * q; X, Y = lerp(at[0], C[0], q * .62), lerp(at[1], C[1], q * .62); [M.__setitem__((round(X - math.sin(b) * j), round(Y + math.cos(b) * j)), 6 + i * .5) for j in range(-round(w), round(w) + 1)]
    o = ink(plates(M, t, hot)); [o.update({(round(C[0]) - 7 + i * 2, round(C[1]) - 3 + round(.09 * (i - 3) ** 2) + d): 'W' if d % 2 == 0 else 's'}) for i in range(8) for d in ((-1, 0, 1) if i % 2 else (0,))]
    X, Y = at[0] + math.cos(b) * 5, at[1] + math.sin(b) * 5; o.update(ink({(round(X - math.sin(b) * j + math.cos(b) * i), round(Y + math.cos(b) * j + math.sin(b) * i)): 'y' for i in (0, 1) for j in range(-3, 4)})); o.update(ink({(round(at[0] - math.cos(b) * i - math.sin(b) * j), round(at[1] - math.sin(b) * i + math.cos(b) * j)): 'b' for i in range(2, 6) for j in range(-i + 1, i)}))
    return o
def f_saw(m, at, ang, k, t, hot):
    v = t * (1.4 if m.busy or hot else .15); T = [(16 + (i * 4 + v) % 23, q + d, 'W') for i in range(6) for q, d in ((-5.2, 0), (-6, 0))] + [(39 - (i * 4 + v) % 23, q, 'W') for i in range(6) for q in (4.6, 5.4)]
    return build([arc(9, -6, 5, -180, 0, 2.4, 2.4), poly((14, -4), (36, -4), (40, 0), (36, 4), (14, 4)), poly((2, -7), (15, -7), (15, 6), (2, 6))], at, ang, k, t, hot, T + [(5, -2, 'r'), (6, -2, 'r'), (5, -1, 'r'), (6, -1, 'r')] + [(18 + i, 0, 'k') for i in range(17)])
def f_disc(m, at, ang, k, t, hot):                   # three lamps on it: one is lit with each bite
    v = t * (.5 if m.busy or hot else .05); a = calm(ang, .4); o = build([poly((0, -2), (20, -2), (20, 2), (0, 2))], at, a, k, t, hot); o.update(turning(25, 0, 15, v, at, a, k, t, False)); o.update(build([poly((6, -3.4), (24, -1.6), (24, 1.6), (6, 3.4)), tone(disc(25, 0, 3.2, n=10), 'n')], at, a, k, t, hot)); w = math.radians(a); n = getattr(m, 'bites', 0)
    for i in range(3):
        e = -math.pi / 2 + i * math.tau / 3; X, Y = at[0] + k * (25 * math.cos(w) + 7.4 * math.cos(e)), at[1] + k * (25 * math.sin(w) + 7.4 * math.sin(e)); o.update(ink({(round(X) + p, round(Y) + q): ('W' if p + q < 0 else 's' if p + q < 2 else 'o') if i < n else 'n' for p in (-1, 0, 1, 2) for q in (-1, 0, 1, 2) if (p, q) not in ((-1, -1), (2, 2), (-1, 2), (2, -1))}))
    return o
def turning(cx, cy, r, v, at, ang, k, t, hot, teeth=11):  # a round blade seen from its side: its scales lie in a turning spiral, never in rows
    a = math.radians(ang); X0, Y0 = at[0] + k * (cx * math.cos(a) - cy * math.sin(a)), at[1] + k * (cx * math.sin(a) + cy * math.cos(a)); M = {}; w = {}
    for x in range(-round(r * k) - 1, round(r * k) + 2):
        for y in range(-round(r * k) - 1, round(r * k) + 2):
            d = math.hypot(x, y) / k; u = (math.atan2(y, x) - v) / math.tau * teeth % 1; R = r - 4.6 * u ** 1.4
            if d < R: M[round(X0) + x, round(Y0) + y] = (d + (math.atan2(y, x) - v) % (math.tau / 3) * 6.6); d > R - 1.7 and u < .55 and w.__setitem__((round(X0) + x, round(Y0) + y), 'W')
    return ink({**plates(M, t, hot), **w})
def sawblade(L, t, move=0):                          # the long saw: a bowed belly full of teeth, an upright handle at each end
    N = 14; bow = lambda q: 3.2 + 3.4 * math.sin(math.pi * q); T = []; n = int((L - 8) // 5)
    for i in range(n): p = 5 + (i * 5 + move) % (L - 9); b = bow(p / L); T += [(p, b + 1, 'W'), (p, b + 2, 'W'), (p + 1, b + 1, 'W'), (p + .9, b, 'W')]
    return [poly(*[(3 + (L - 6) * i / N, -2.6 + 1.2 * math.sin(math.pi * i / N)) for i in range(N + 1)], *[(3 + (L - 6) * i / N, bow(i / N)) for i in range(N, -1, -1)]), *[poly((p - 1.9, -u), (p + 1.9, -u), (p + 1.6, 5.5), (p - 1.6, 5.5), tone='y') for p, u in ((1.5, 4.5), (L - 1.5, 9))]], T
def f_long(m, at, ang, k, t, hot): q, T = sawblade(45, t, t * 1.2 if hot else 0); return build(q, at, ang, k, t, hot, T)
def early_b(c, me, m, S_, key): m.tries = getattr(m, 'tries', 0) + 1; yield from lumberjack_b(c, me, m, S_, key, m.tries == 1)
def f_coil(m, at, ang, k, t, hot):                   # the rope, coiled, its loop open
    a = calm(ang, .3); o = {}; u = lambda p, q: (at[0] + k * (p * math.cos(math.radians(a)) - q * math.sin(math.radians(a))), at[1] + k * (p * math.sin(math.radians(a)) + q * math.cos(math.radians(a)))); rope(o, [u(16 + math.cos(i / 40 * math.tau) * 13, 4 + math.sin(i / 40 * math.tau) * 9) for i in range(41)], t); rope(o, [u(8 + math.cos(i / 24 * math.tau) * 6, 7 + math.sin(i / 24 * math.tau) * 7) for i in range(25)], t); rope(o, [u(5 + math.cos(i / 24 * math.tau) * 5, 5 + math.sin(i / 24 * math.tau) * 8) for i in range(25)], t); return o
def rope(o, W, t=0):                                 # scale behind scale, three px thick, the light runs along it
    M = {}; d = 0
    for a, b in zip(W, W[1:]):
        l = math.dist(a, b) or 1; n = max(1, round(l * 2)); ux, uy = (b[0] - a[0]) / l, (b[1] - a[1]) / l
        for i in range(n): d += l / n; [M.__setitem__((round(lerp(a[0], b[0], i / n) - uy * j), round(lerp(a[1], b[1], i / n) + ux * j)), d) for j in (-1, 0, 1)]
    o.update(ink({q: 'y' if v == 'b' and (q[0], q[1] - 1) not in M else v for q, v in plates(M, t, True, (30, 1.6)).items()})); return o
def tyre(cx, cy, r, v): W = arc(cx, cy, r - 1.8, 0, 359, 4.4, 4.4, 26); return [poly(*[(cx + math.cos(v + s) * (r - 3) * j - math.sin(v + s) * i, cy + math.sin(v + s) * (r - 3) * j + math.cos(v + s) * i) for j, i in ((-1, -.7), (1, -.7), (1, .7), (-1, .7))], tone='y') for s in (0, math.pi / 2)] + [W, tone(disc(cx, cy, 2.6, n=8), 'b')]
def f_wheel(m, at, ang, k, t, hot): v = t * (.6 if m.busy or hot else .05); return build([*tyre(25, 2, 12, v), arc(22, -2, 13, -178, -60, 3.4, 3), poly((0, -1.8), (25, .2), (25, 3.4), (0, 1.8)), poly((1, -7), (4, -7), (4, 5), (1, 5))], at, calm(ang, .35), k, t, hot)
def f_bars(m, at, ang, k, t, hot):                   # his handlebar, wide as a steer's horns, and its lamp
    return build([arc(26, -17, 14, 100, 188, 4, 2.6), arc(24, -17, 14, 80, -25, 4, 2.6), poly((0, -1.8), (17, -2.4), (17, 2.4), (0, 1.8)), disc(23, 0, 7.5), tone(disc(24.5, 0, 5, n=12), 's'), tone(disc(23.6, -1.4, 2.2, n=8), 'W')], at, calm(ang, .35), k, t, hot, [])
for q in (('butcher_a', 27, f_hook), ('butcher_b', 31, f_skull), ('butcher_h', 22, f_horns), ('butcher_c', 34, f_rack), ('sackman_a', 33, f_cleaver), ('sackman_b', 28, f_sack), ('sackman_c', 42, f_spade), ('lumberjack_a', 40, f_saw), ('lumberjack_b', 38, f_disc), ('lumberjack_c', 42, f_long), ('cowboy_a', 29, f_coil), ('cowboy_b', 37, f_wheel), ('cowboy_c', 30, f_bars)): new(*q)
# ---- small helps
def tap(key, k='heavy'): keys.tap(k) if key else None
keys = shard.keys
def draw_(c, fn):                                    # a thing of its own: fn(t) -> list of (px, x, y, z); off() ends it
    on = [1]; c.each.append(lambda sc, t: on[0] and [sc.put(Cell(px, True), x, y, shadow=False, z=z) for px, x, y, z in fn(t)]); return lambda: on.__setitem__(0, 0)
def form(m, n, ang, k=1.0, hot=False, at=(0, 0)): return F_[n](m, at, ang, k, m.c.t, hot)
def grass(c, x, y, way, n=3, power=1.8, up=1): c.burst('dirt', x, y, up, n, power, way, 50, lift=1.8, shape='chip', rest=14, glow=False); c.burst('turf', x, y, up, n, power, way, 60, lift=1.6, shape='leaf', rest=14, glow=False)
def light(go=0, a0=-120, a1=10, up=1.5, vx=3.4, size=1.0, many=2):
    def f(c, me, m, S_, key): yield from blow(me, m, a0, a1, go=near_to(me, c, m) + go, key='light' if key else None, on_=lambda: [bite(c, f, me.f * vx, up, size, stun=22) for f in reach_(c, m, 3)[:many]])
    return f
def inline(c, far, dy=11): me = c.me; q = [f for f in c.foes if not f.hidden and 8 < (f.x - me.x) * me.f < far and abs(f.y - me.y) < dy]; return min(q, key=lambda f: abs(f.x - me.x)) if q else None
def schoolhome(c, me, m, pts, n=9):                  # what lay out there breaks into scales, they swim back into his hand
    t0 = c.t; P0 = [(random.choice(pts), random.random()) for _ in range(26)]
    def fn(t):
        px = {}; h = me.hand(); X, Y = me.x + me.f * h[0], me.y + h[1]
        for i, ((x, y), r) in enumerate(P0):
            k = max(0, min(1, ((t - t0) / n - r * .3) / .7)); k = k * k * (3 - 2 * k)
            if k < 1: a = lerp(x, X, k), lerp(y, Y, k) - 12 * math.sin(k * math.pi) * (r - .3); fish(px, a[0] - me.x, a[1] - me.y, math.degrees(math.atan2(Y - y, X - x)) + 30 * math.sin(i + t * .4), 5, i + t * .5)
        return [(ink(px), me.x, me.y + 1, 1)] if px else []
    off = draw_(c, fn); return off
BK = P(sink=3, lean=-.3, near=(8, -18), head=(-2, 0), hang=G(-24))
# ---- butcher
def butcher_a(c, me, m, S_, key):                    # the hook goes straight out; the first on its line comes in, onto two horns
    tap(key); yield from me.play(Key(BK, 8, -5, 'both', ang=-118)); T = inline(c, 112, 9); x1 = T.x if T else me.x + 100; y1 = -(T.high if T else 9); me.smearing = True; yield from me.play(Key(out_((20, -14)), 2, 9, 'snap', ang=-6, smear=True)); me.smearing = False; h = me.hand(); st = [me.x + h[0] + 14, h[1], 0, 1]; m.hide = True
    def fn(t):
        h = me.hand(); a = (h[0] + 2, h[1]); b = (st[0] - 14 - me.x, st[1] + 2); W = curve([a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + 9 * st[2]), b]); px = tether(W, t * (1 if st[2] else 3)) if b[0] - a[0] > 8 else {}
        return [({**px, **form(m, 'butcher_a', 0, st[3], st[2] < .1, (st[0] - 14 - me.x, st[1] + 3))}, me.x, me.y + (3 if T else 1.5), 1)]
    off = draw_(c, fn); x0 = st[0]; n = max(3, round((x1 - x0) / 15))
    for i in range(n): st[0] = lerp(x0, x1, (i + 1) / n); st[1] = lerp(h[1], y1, (i + 1) / n); yield
    if not T:                                        # nobody on the line: it falls, he hauls it home link by link, his hand is bare
        for i in range(4): st[1] = lerp(y1, 1, (i + 1) / 4); st[2] = (i + 1) / 4; yield
        c.gouge(st[0], me.y + 2, 0, 12); grass(c, st[0], me.y + 1, 0, 3); p0 = me.p; x0 = st[0]
        for i in range(20): k = (i + 1) / 20; q = i % 7 / 7; me.p = p0.mix(P(sink=4, lean=.1 - .34 * math.sin(q * 3.1), near=(20 - 10 * math.sin(q * 3.1), -11), feet=((-8, 0), (7, 0)), hang=G(-10)), min(1, k * 5)); st[0] = x0 - (x0 - me.x - 40) * k; i % 3 == 0 and (c.gouge(st[0], me.y + 2, 0, 6), grass(c, st[0], me.y + 1, 0, 1)); yield
        off(); m.hide = False; yield from me.play(Key(P(sink=1, near=(13, -12)), 6, 0, 'both', ang=me.restang))
        for f, x in zip(c.foes[2:], (110, 138)): f.way = (x, me.y + .5); f.speed = 2.4
        yield from wait(7); return
    T.grip = True; T.stunned = 40; T.flash = 2; c.jolt = 4; c.stop = 2; c.hit(T.x - 6, T.y + 1, T.high, 180, True, 8, 3); T.shake = 1; yield from wait(3)
    m.hide = False; m.vis = 0; x0 = st[0]; X0 = T.x; D = X0 - (me.x + 46); p0 = me.p; HAUL = P(sink=6, lean=-.36, near=(6, -15), far=(9, -10), head=(-3, 0), feet=((-10, 0), (9, 0)), hang=G(-34)); T.y = me.y + 1; m.hide = True
    for i in range(11):
        k = ((i + 1) / 11) ** 1.9; me.p = p0.mix(HAUL, EASE['out'](min(1, (i + 1) / 6))); T.x = X0 - D * k; st[0] = T.x; T.lift = 6 * math.sin(k * math.pi); st[1] = y1 - T.lift; T.stunned = 30; c.gouge(T.x + 4, T.y + 2, 0, 9); grass(c, T.x + 4, T.y, 0, 2); st[3] = 1 if i < 8 else .8
        if i == 6: m.hide = False; m.vis = 0; m.name = m.was = 'butcher_h'; m.now = m.a = m.b = SH['butcher_h']; m.to('butcher_h', 4); me.ang = 0
        yield
    off(); me.smearing = True; yield from me.play(Key(out_((21, -11), .4), 2, 5, 'snap', ang=0, smear=True)); me.smearing = False; T.shake = 0; T.grip = None; T.lift = 2; T.life_ = 99; c.stop = 3; bite(c, T, 5.4, 2.4, .9, way=-30, wide=120, stun=34, jolt=6, star=False); c.hit(T.x - 7, T.y + 1, 11, 180, True, 12, 4); T.life_ = 1; got = []
    for i in range(16):                              # back it flies, into who stood behind it
        for f in c.foes:
            if f is not T and f not in got and not f.hidden and not f.flee and abs(f.x - T.x) < 17 and abs(f.y - T.y) < 9: got.append(f); f.life_ = 99; bite(c, f, 2.6, 2.2, .7, stun=40); c.stop = 1
        yield
        if T.lift <= 0 and i > 2: break
    T.scrap(1); [f.hit(.4, 0, 0, 40) for f in got]; m.to('butcher_a', 7); yield from me.settle(9)
def butcher_b(c, me, m, S_, key):                    # what strikes the skull is turned, and the jaw under it opens
    tap(key); T = min([f for f in c.foes if not f.flee and not f.hidden], key=lambda f: abs(f.x - me.x) + 3 * abs(f.y - me.y)); T.seek(66, .5, 3); GUARD = P(sink=5, lean=-.08, near=(16, -13), far=(13, -8), feet=((-9, 0), (8, 0)), hang=G(-14)); yield from me.play(Key(GUARD, 7, -2, 'both', ang=0)); keys.stick(1)
    for i in range(20):
        me.p = me.p.mix(P(sink=5 + .5 * math.sin(i * .7), lean=-.08, near=(16, -13), far=(13, -8), feet=((-9, 0), (8, 0)), hang=G(-14)), .5); yield
        if abs(T.x - me.x) < 69: break
    T.way = None; hitme = [0]; c.go(T.strike(lambda: hitme.__setitem__(0, 1), 9, 9))
    while not hitme[0]: yield
    keys.stick(); T.show = None; T.held_ = False; T.hits = 0; T.life_ = 99; c.hit(me.x + 48, me.y + 1, 12, 180, True, 12, 4); c.jolt = 5; c.stop = 2; m.hot = 4; T.x = me.x + 62; T.hit(3.2, 0, 2.6, 60); X = me.x; c.gouge(me.x + 2, me.y + 2, 0, 10)
    for i in range(4): me.x -= (4, 3, 1, 0)[i]; me.p = me.p.mix(P(sink=6, lean=-.26, near=(11, -13), far=(9, -8), feet=((-10, 0), (8, 0)), hang=G(-30)), .5); yield
    for i in range(6): m.open = 58 * EASE['out']((i + 1) / 6); me.p = me.p.mix(P(sink=6, lean=-.3, near=(9, -16), head=(-1, 0), hang=G(-32)), .4); yield
    D = T.x - me.x - 42; T.vx = 0; c.gouge(me.x - 6, me.y + 2, 0, 9); yield from me.play(Key(out_((21, -10), .5), 4, max(6, min(44, D)), 'reach', ang=2, smear=True)); T.x = me.x + 43; T.y = me.y + 1; T.lift = 2; T.grip = True; m.open = 26; c.stop = 3; c.jolt = 7; T.flash = 2; sod(c, T.x, T.y, 12, 8); yield
    for i in range(12): m.open = 12 + 12 * (i % 4 == 0) + 5 * (i % 4 == 1); T.x = me.x + 43 + (i % 2) * 2; T.lift = 3 + 3 * (i % 4 < 2); me.p = me.p.mix(P(sink=4, lean=.2 + .1 * (i % 4 < 2), near=(20, -11 - 3 * (i % 4 < 2)), head=(2, 0), feet=((-8, 0), (8, 0)), hang=G(26)), .5); T.stunned = 30; i % 4 == 0 and (c.burst('blood', T.x - 2, T.y + 1, 9, 6, 2.4, 250, 120, lift=1.8, glow=False), setattr(T, 'flash', 1), setattr(c, 'jolt', 3)); yield
    T.grip = None; T.scrap(1); T.hidden = True; m.open = 0; c.jolt = 4; yield from wait(4); yield from me.settle(9)
def claws(c, T, ang, l, n=4):                        # his bare claws across a body: three white lines, long, short, short, that go with it
    t0 = c.t; a = math.radians(ang); ca, sa = math.cos(a), math.sin(a)
    def d(sc, t):
        k = t - t0
        if k >= n: return
        px = {}; w = (2.2, 2.8, 2, 1)[k]
        for o, q in ((0, 1), (-5, .7), (5, .6)):
            L = l * q * (.7 if k == 0 else 1)
            for i in range(-round(L), round(L) + 1):
                h = w * (1 - (i / L) ** 2); r = o - 4 * (1 - (i / L) ** 2); [px.__setitem__((round(ca * i - sa * (j + r)), round(sa * i + ca * (j + r))), 'W') for j in range(-2, 3) if abs(j) <= h / 2 + .2]
        sc.put(Cell(ink(px) if k < 3 else px, True), T.x - 3, T.y + 3, lift=T.high + T.lift + 1, shadow=False, z=7)
    c.each.append(d)
EARTH = {(x, y): 'k' if abs(x) < 4 and y < 1 else 'w' if y > 1 or (x * 3 + y) % 5 == 0 else 'u' for x in range(-9, 10) for y in range(-1, 4) if abs(x) + 2 * abs(y) < 8 + x * 5 % 3}; EARTH.update({(x + d, y - h): 'g' for x, y in ((-10, 1), (-6, 4), (6, 4), (10, 1), (1, 5)) for d, h in ((0, 0), (1, 1), (-1, 1), (0, -1), (1, 0))})
def butcher_c(c, me, m, S_, key):                    # one is hung up; every cut swings him into who stands behind
    tap(key); T = inline(c, 90, 9); yield from me.play(Key(P(sink=5, lean=-.1, near=(9, -8), hang=G(-20)), 7, -3, 'both', ang=20)); d = max(0, min(34, T.x - me.x - 50)); T.y = me.y + 1; yield from me.play(Key(out_((20, -9), .6), 3, d, 'snap', ang=-4, smear=True)); T.life_ = 99; T.flash = 2; c.jolt = 3; T.grip = True; c.hit(T.x - 6, T.y + 1, 9, 180, True, 6, 2); me.smearing = True; x0, l0, g0 = T.x, T.lift, me.x
    for i in range(9):
        k = EASE['both']((i + 1) / 9); me.ang = lerp(-4, -90, k); me.x = g0 - 13 * k; me.p = me.p.mix(P(sink=1, lean=.06, near=(21, -7 - 5 * math.sin(k * 3.1)), head=(1, 0), feet=((-8, 0), (8, -2 * math.sin(k * 3.1))), hang=G(-10)), .4); h = me.hand(); T.x = lerp(x0, me.x + h[0] + 26, k); T.lift = lerp(l0, 5, k) + 12 * math.sin(k * math.pi); T.stunned = 30; yield
    me.smearing = False; m.hide = True; m.vis = 0; X, Y = me.x + me.hand()[0], me.y; c.jolt = 5; sod(c, X, Y, 8, 8); st = [0.0, .05, 0, 16]; ghit = []; HX, HY = 27, 19
    def line_(A, B, t): return tether(curve([A, ((A[0] + B[0]) / 2, (A[1] + B[1]) / 2), B]), t)
    def fn(t): px = form(m, 'butcher_c', -90, 1, False, (0, 0)); return [(EARTH, X, Y + 1, .5), ({**line_((HX, -HY), (T.x - X, -T.lift - T.high - 2), t), **px}, X, Y - 1, -1)]
    off = draw_(c, fn); under = lambda sc, t: sc.flat(Cell({(x, y): 'g' for x in range(0, 38) for y in range(0, 3 if x < 32 else 2)}), X, Y + 3) if fn else None; shade = [1]; c.each.append(lambda sc, t: shade[0] and under(sc, t))
    def swing():
        st[1] -= .04 * math.sin(st[0]); st[0] += st[1]; st[1] *= .985; L = 20 + st[3] * math.sin(st[0]) ** 2; T.x = X + HX + L * math.sin(st[0]); T.lift = max(0, HY + 13 - L * math.cos(st[0]) - 4); T.stunned = 12; T.y = Y + 1
        if st[0] < -.25 and st[1] < 0: st[1] *= -.35; c.jolt = max(c.jolt, 1)      # back it only knocks at the post
        if st[1] > .02 and st[2]:
            for f in c.foes:
                if f is T or f in ghit or f.hidden or f.flee or not 0 < f.x - T.x < (20 if f.big else 15) or abs(f.y - T.y) > 10: continue
                ghit.append(f); c.stop = 2; c.jolt = 5; c.hit((f.x + T.x) / 2, Y + 2, 13, 180, True, 9, 3); st[1] = -.05; f.life_ = 99; f.hit(5, 0, 2.8, 50); f.life_ = 1; f.big and c.go(shard.shoved(f, 16, 8)); f.big or c.go(shard.crash(c, f, 1))
    T.carry = swing; yield from me.play(Key(P(sink=3, lean=-.2, near=(8, -16), hang=G(-14)), 9, -20, 'both', ang=-40)); cut = Key(P(sink=4, lean=-.28, near=(4, -18), hang=G(-24)), 5, -2, 'both', ang=-46)
    for i, (v, R) in enumerate(((.22, 18), (.262, 34))):
        tap(key, 'light'); yield from me.play(cut); yield from me.play(Key(out_((24, -17)), 4, 15 + i, 'snap', ang=20)); c.jolt = 3 + i; claws(c, T, 62, 12 + i); c.burst('blood', T.x + 4, T.y + 1, 14, 5 + 3 * i, 2.4, 0, 60, lift=1.8, glow=False); st[1] = v; st[2] = 1; st[3] = R; T.hits = 0; c.stop = 1
        yield from wait(4); yield from me.play(Key(P(sink=3, lean=-.1, near=(10, -14), hang=G(-8)), 6, -14, 'both', ang=-40))
        while st[1] >= 0 or st[0] > .25: yield
    tap(key); yield from me.play(Key(P(sink=5, lean=.1, near=(23, -8), feet=((-8, 0), (8, 0)), hang=G(10)), 6, X - me.x - 23, 'both', ang=-90)); me.tremble = 1; yield from wait(3); me.tremble = 0; off(); shade[0] = 0; T.carry = None; me.ang = -90; sod(c, X, Y, 10, 10); c.floor(Cell(EARTH), X, Y + 1); c.jolt = 4
    end = lambda: (lambda h, a: (h[0] + HY * math.cos(a) - HX * math.sin(a), h[1] + HY * math.sin(a) + HX * math.cos(a)))(me.hand(), math.radians(me.ang)); ln = [1.0]
    def tow(t): E = end(); B = (T.x - me.x, T.y - me.y - T.lift - T.high - 2); return [({**(line_(E, (lerp(E[0], B[0], ln[0]), lerp(E[1], B[1], ln[0])), t) if ln[0] > .1 else {}), **form(m, 'butcher_c', me.ang, 1, False, me.hand())}, me.x, me.y + 1, 0)]
    off = draw_(c, tow); ph = st[0]; p0 = me.p; UP, OUT = P(sink=0, lean=-.16, near=(15, -21), head=(-1, 0), feet=((-8, 0), (8, 0)), hang=G(-10)), P(sink=1, lean=.14, near=(20, -20), head=(1, 0), feet=((-8, 0), (8, 0)), hang=G(16))
    for i in range(12):                              # up out of the earth, back, and over: he goes round on his line
        a, b = min(1, (i + 1) / 5), max(0, (i - 4) / 7); me.p = p0.mix(UP, EASE['both'](a)) if not b else UP.mix(OUT, EASE['both'](b)); me.ang = -90 if not b else lerp(-90, -44, b ** 1.3); q = lerp(ph, -.35, EASE['both'](a)) if not b else lerp(-.35, 1.75, b ** 1.4); L = 20 + 14 * b; E = end(); T.x = me.x + E[0] + L * math.sin(q); T.lift = max(0, -(E[1] + L * math.cos(q)) - T.high - 2 + T.y - me.y + 4); T.stunned = 30; yield
    T.grip = None; T.life_ = 99; T.hit(4, 0, 2.6, 40); T.life_ = 1; c.go(shard.crash(c, T, 1)); c.jolt = 5; c.stop = 2; me.p = OUT
    for i in range(5): ln[0] = max(0, .7 - .2 * i); me.ang += (5, 4, 3, 1, 0)[i]; yield
    off(); m.hide = False; m.vis = 1; m.name = m.was = 'butcher_c'; m.now = m.a = m.b = SH['butcher_c']; yield from me.settle(9)
# ---- sackman
def sackman_a(c, me, m, S_, key):                    # round and round along the stick, until something does not give way
    tap(key); yield from me.play(Key(P(sink=4, lean=-.24, near=(2, -12), head=(-2, 0), hang=G(-30)), 9, -4, 'both', ang=150)); m.hide = True; m.vis = 0; st = [0.0, 0]; got = []; dirs = ('right', 'down', 'left', 'up'); hitb = None; x0 = me.x
    def fn(t):
        th = st[0]; w0 = math.radians(th); ca, sa = math.cos(w0), math.sin(w0); q = form(m, 'sackman_a', 0, 1, True, (0, 0)); px = {}; near_, far_ = {}, {}; S = (5 * ca, -13 + 2 * sa); H = (13 * ca, -12 + 5.5 * sa); px.update(ink(metal_scale.own_limb([(*S, 3), ((S[0] + H[0]) / 2, (S[1] + H[1]) / 2 + 1, 2.6), (*H, 2.4)])))
        for (x, y), v in q.items(): px[round(H[0] + x * ca - y * sa * .3), round(H[1] + x * sa * .42 + y * (.42 + .5 * abs(ca)))] = v
        far = min(128, st[1])
        for a in range(0, round(far), 2):            # its way: one band right behind the blade, white at its rim, torn to threads at its end
            w = math.radians(th - a - 6); k = a / 128
            for R in range(20, 47):
                X, Y = round(R * math.cos(w)), round(R * math.sin(w) * .42 - 12 + 0)
                if (R - 20) / 26 < k * .8 or k > .7 and soft(a / 4, R * 1.1, 4) < (k - .6) * 1.8: continue
                (near_ if math.sin(w) > 0 else far_)[X, Y] = (a * .62 + R * .3, R > 43 - 3 * (1 - k) and k < .85)
        band = lambda M: ink({q: 'W' if M[q][1] else v for q, v in plates({q: v[0] for q, v in M.items()}, t * 2, True).items()}) if M else {}
        return [(band(near_), me.x, me.y + 8, 0), (band(far_), me.x, me.y - 8, 0), (px, me.x, me.y + sa * 9 + .2, 0)]
    off = draw_(c, fn)
    for i in range(34):
        w = 18 + 14 * min(1, i / 5); st[0] += w; st[1] += w; v = min(4.4, 1 + i * .6); me.dir = dirs[int(((st[0] + 45) % 360) // 90)]; me.p = me.p.mix(P(sink=2, near=(12, -12), far=(-10, -13), feet=((-4, 0), (4, 0)), hang=G(-20)), .45); me.x += v
        if i % 4 == 0: metal_scale.scar(c, me.x - 8, me.y + 6, 13, 1, 34); grass(c, me.x + 20 * (1 - i % 8 / 2), me.y + 9, 90, 3)
        for f in c.foes:
            if f.hidden or f in got or f.flee or abs(f.x - me.x) > (53 if f.big else 38) or abs(f.y - me.y) > 17: continue
            got.append(f)
            if f.big: hitb = f; break
            s = 1 if f.y >= me.y else -1; f.life_ = 99; bite(c, f, 3.4, 2.4, .8, stun=30, vy=s * 1.4, way=60 * s, jolt=3); c.stop = 1; f.life_ = 1; c.go(shard.crash(c, f, 1))
        if hitb or me.x > 128: break
        yield
    me.dir = 'right'; off(); m.hide = False; m.vis = 1; me.ang = 0
    if hitb:                                         # dead stop: the blade stands in him, the shock runs back into his arm
        hitb.stunned = 26; hitb.flash = 1; me.x = hitb.x - 52; me.p = out_((20, -13)); c.hit(hitb.x - 13, me.y + 1, 14, 180, True, 14, 4); c.jolt = 7; c.stop = 3; hitb.y = me.y + 1; hitb.shake = 1; sod(c, me.x + 7, me.y, 8, 7); yield from wait(3); me.tremble = 1.5
        for i in range(9): hitb.stunned = 20; me.p = me.p.mix(P(sink=2, lean=-.2, near=(19, -14), head=(-3, 0), hang=G(20)), .3); yield
        me.tremble = 0; hitb.shake = 0; yield from me.play(Key(P(sink=5, lean=-.34, near=(12, -9), head=(-2, 2), hang=G(-20)), 5, -13, 'out', ang=52)); hitb.stunned = 40; c.burst('blood', hitb.x - 9, me.y + 2, 13, 8, 2.4, 200, 70, lift=1.8, glow=False); c.go(shard.shoved(hitb, 10, 6)); yield from wait(12)
    yield from me.settle(8)
def sackman_b(c, me, m, S_, key):                    # heavy, empty or half full: over whoever is small; full: down it comes and bursts
    tap(key)
    if m.lit < 2 and inline(c, 90, 16) and not inline(c, 60, 16).big if inline(c, 60, 16) else False:
        yield from me.play(Key(P(sink=4, lean=-.2, near=(4, -10), hang=G(-20)), 6, -3, 'both', ang=130)); m.busy = 1; me.ang = 60; me.smearing = True; T = [f for f in c.foes if not f.big and not f.hidden and 0 < f.x - me.x < 78 and abs(f.y - me.y) < 17]; T.sort(key=lambda f: f.x); x0 = me.x; m.meal = []
        for f in T[:2]:
            d = max(4, f.x - me.x - 38); n = max(3, round(d / 7)); yield from me.play(Key(out_((21, -9), .5), n, d, 'out', ang=6)); f.grip = True
            for i in range(3): f.x = lerp(f.x, me.x + 32, .5); f.y = lerp(f.y, me.y - 1, .6); f.lift = 3 * i; f.stunned = 9; yield
            shard.splash(c, f.x, f.y, 8, 0, .7, 300); f.hidden = True; f.lift = 0; m.meal.append(f); m.lit += 1; c.jolt = 2; yield from me.play(Key(P(sink=3, lean=-.1, near=(15, -13), hang=G(-10)), 4, -2, 'both', ang=30))
        me.smearing = False; m.busy = 0; yield from me.play(Key(P(sink=4, lean=-.14, near=(12, -14), head=(-1, 1), hang=G(-12)), 8, 0, 'both', ang=40)); yield from wait(6); return
    yield from me.play(Key(P(sink=6, lean=-.1, near=(4, -7), head=(-2, 1), hang=G(-20)), 6, -3, 'both', ang=120)); m.busy = 1; yield from me.play(Key(P(sink=2, lean=-.34, near=(3, -21), head=(-2, 0), hang=G(-30)), 7, -2, 'both', ang=222)); me.tremble = 1; yield from wait(2); me.tremble = 0; T = first(c); d = max(4, min(30, T.x - me.x - 40)) if T else 10; me.ang = -138; m.olda = -138; m.way.clear(); me.smearing = True; yield from me.play(Key(P(sink=3, lean=.1, near=(17, -22), hang=G(20)), 2, d * .6, 'line', ang=-62, smear=True), Key(out_((21, -11), 1), 2, d * .4, 'line', ang=22, smear=True)); me.smearing = False; X = me.x + 44; c.jolt = 7; c.stop = 3; sod(c, X, me.y + 2, 14, 12)
    if T: bite(c, T, 3, 0, 1.6, stun=40, dmg=4, jolt=7); c.go(shard.shoved(T, 16, 9))
    for i, f in enumerate(getattr(m, 'meal', [])): f.hidden = False; f.grip = None; f.x, f.y, f.lift = X - 8, me.y + (6 if i else -6), 10; f.life_ = 1; f.hits = 5; f.hit((-.6, 1.4)[i % 2], (-1.5, 1.4)[i % 2], 3.6, 40); c.go(shard.crash(c, f, 1))
    m.lit = 0; m.meal = []; shard.splash(c, X, me.y, 10, -90, 1.3, 320); yield from wait(7); m.busy = 0; yield from me.settle(9)
def sackman_c(c, me, m, S_, key, run=None):          # the share runs in the turf behind him; how long the furrow is, so hard it comes up
    run = run or (14, 62)[int(m.lit)]; B = next((f for f in c.foes if f.big and not f.flee), None); x0 = me.x; tap(key); m.busy = 1; yield from me.play(Key(P(sink=4, lean=.2, near=(-8, -10), head=(3, 0), hang=G(20)), 7, 0, 'both', ang=165)); n = 0; px = {}; lit = 0
    keys.stick(1)
    while me.x - x0 < run and not (B and B.x - me.x < 60):
        n += 1; v = min(4.6, 1.4 + n * .35); me.x += v; q = n * v / 9; me.p = P(sink=4 + abs(math.sin(q * 2)), lean=.4, near=(-9, -10), head=(4, 1), feet=((-9 * math.cos(q * 2), -max(0, 4 * math.sin(q * 2))), (9 * math.cos(q * 2), -max(0, -4 * math.sin(q * 2)))), hang=G(34)); me.ang = 164 + 2 * math.sin(n * 1.3); X = me.x - 44; lit = (me.x - x0) / 40; c.gouge(X, me.y + 2, 0, 11); grass(c, X, me.y + 2, 200 + 140 * (n % 2), 1 + round(2 * lit), 1.4 + lit); m.hot = 2 if lit > .5 else 0
        if lit > .5: c.burst('spark', X + 4, me.y + 1, 2, 2, 2.4, 190, 60, lift=1.2)
        yield
    big = min(1, max(.1, (me.x - x0 - 8) / 30)); keys.stick(); tap(key); me.smearing = True; me.ang = 164; T = inline(c, 72, 12); d = max(0, min(12, T.x - me.x - 56)) if T else 6
    yield from me.play(Key(P(sink=5, lean=.1, near=(4, -5), head=(2, 1), feet=((-8, 0), (8, 0)), hang=G(10)), 2, d, 'line', ang=92, smear=True), Key(out_((20, -10), 0), 2, 0, 'line', ang=10, smear=True), Key(P(sink=-1, lean=-.16, near=(14, -22), feet=((-7, 0), (8, 0)), hang=G(-20)), 2, 0, 'line', ang=-62, smear=True)); me.smearing = False
    for f in reach_(c, m, 6, 16)[:3]: f.hits = 0; bite(c, f, .8 + 3.4 * big, 4 * big, .5 + .7 * big, way=-50, wide=110, stun=round(10 + 40 * big), jolt=1 + round(5 * big)); big < .5 and gone(c, f); f.big and big > .5 and c.go(tossed(c, f))
    if big > .5: c.stop = 2; c.go(curtain(c, me.x + 30, me.y))
    else: grass(c, me.x + 30, me.y, 0, 2)
    m.lit = 1; yield from wait(5); m.busy = 0; yield from me.settle(9)
def tossed(c, f):                                    # up out of the ground he goes whole, comes down hard
    f.life_ += 99
    for i in range(18): k = (i + 1) / 18; f.lift = 24 * 4 * k * (1 - k); f.x += .5; f.stunned = 30; yield
    f.lift = 0; c.jolt = 7; c.stop = 2; sod(c, f.x, f.y, 14, 11); c.thud(f.x, f.y, 1.4); f.scrap(1)
def curtain(c, x, y):                                # the furrow's earth goes on where the share came up
    for i in range(9): X = x + 8 * i; c.gouge(X, y + 2, 0, 8); c.burst('dirt', X, y + 1, 1, 6 - i // 2, 2.4 - i * .1, -80, 40, lift=3.4 - i * .25, shape='chip', rest=20, glow=False); c.burst('turf', X, y + 1, 1, 5 - i // 2, 2, -70, 60, lift=3 - i * .2, shape='leaf', rest=20, glow=False); yield
# ---- lumberjack
class Tree:                                          # the game's own pine, cut and falling by its own frames (pack.zig lumberjack pine_side)
    def __init__(s, c, x, y): s.c, s.x, s.y, s.k, s.shake, s.cut, s.off, s.tail = c, x, y, 0, 0, 0, (0, 0), []; c.each.append(s.draw)
    def draw(s, sc, t):
        sc.flat(Cell({(i, j): 'g' for i in range(-11, 12) for j in range(-3, 4) if (i / 11) ** 2 + (j / 3.4) ** 2 < 1}), s.x, s.y); q = lambda i: mob.pose('lumberjack', i, 3)
        if s.k: sc.put(q(1), s.x, s.y, shadow=False)
        T = q(0 if not s.k else 17 + s.k); sc.put(T.flip() if s.k else T, s.x + (t % 2 * 2 - 1) * s.shake + s.off[0], s.y + .2, lift=-s.off[1], shadow=False)
        if s.cut and not s.k: sc.put(Cell({(-6 + i, -5 + j): 'k' if i < s.cut - 2 else 'W' for i in range(round(s.cut)) for j in (0, 1)}, True), s.x, s.y + .5, shadow=False)
        px = {}; s.tail = [(a, b, e, n + 1) for a, b, e, n in s.tail if n < 5]      # what its boughs leave in the air as it comes down: torn green, thin at its start
        for a, b, e, n in s.tail:
            for i in range(24):
                w = math.radians(lerp(a, b, i / 23))
                for r in range(24, 52):
                    X, Y = round(math.sin(w) * r) + 3, round(-math.cos(w) * r) - 5
                    if soft(r * 1.3, i * .5 + r * .3, 4) < .34 + .13 * n + .3 * (1 - i / 23): continue
                    px[X, Y] = 'g' if (r + i // 3) % 5 else 'n'
        px and sc.put(Cell(px, True), s.x, s.y - .5, shadow=False)
    def fall(s, on_):                                # it hangs, creaks, goes, and then there is no holding it
        for i, (n, a, b) in enumerate(((9, 4, 12), (6, 26, 36), (4, 46, 60), (2, 70, 80))):
            s.k = i + 1; i and s.tail.append((a - (16, 0, 22, 26)[i] - 6, a, 1, 0))
            for j in range(n): u = (j / n - .3) * (b - a) * .12; s.off = (u, max(0, u * .5)); s.shake = .5 * (i == 0 and j % 3 == 0); i > 1 and s.c.burst('leaf', s.x + 20, s.y, 26 - 8 * (i - 1), 2, 1.6, -160, 90, lift=.8, shape='leaf', rest=20, glow=False); yield
        s.shake = 0; s.off = (0, 0); s.k = 5; s.tail.append((58, 92, 1, 0)); on_(); yield
def lumberjack_a(c, me, m, S_, key):                 # let go it runs, and nothing stops it but a tree
    tap(key); m.busy = 1; yield from me.play(Key(P(sink=5, lean=-.2, near=(8, -8), hang=G(-20)), 8, -4, 'both', ang=-24)); me.tremble = 1; yield from wait(3); me.tremble = 0; yield from me.play(Key(out_((20, -6), 1.6, 40), 2, 8, 'snap', ang=4, smear=True)); m.hide = True; m.vis = 0; tr = c.tree; st = [me.x + 22, 0]; got = []
    off = draw_(c, lambda t: [({(x, y): v for (x, y), v in form(m, 'lumberjack_a', 0, 1, True, (0, -6 - t % 2)).items() if st[0] + x < tr.x - 6 + tr.cut}, st[0], me.y + 1, 1)]); c.go(me.play(Key(P(sink=2, near=(12, -14), hang=G(0)), 8, -4, 'both'))); v = 2.5
    while st[0] < tr.x - 41:
        v = min(6, v + .5); st[0] = min(tr.x - 40, st[0] + v); c.gouge(st[0] + 12, me.y + 1, 0, 9); grass(c, st[0] + 6, me.y, 185, 2, 2.4); c.burst('spark', st[0] + 30, me.y, 3, 1, 2, 200, 60)
        for f in c.foes:
            if not f.hidden and f not in got and abs(f.x - st[0] - 26) < 18 and abs(f.y - me.y) < 13: got.append(f); bite(c, f, 1, 2.6, .7, vy=2.2, stun=30, way=60, jolt=3); f.life_ = 1; c.go(shard.crash(c, f, 1)); c.stop = 1
        yield
    tr.shake = 1; c.jolt = 3
    for i in range(15): tr.cut = 10 * (i + 1) / 15; c.burst('dirt', tr.x - 5, me.y + 1, 5, 3, 2.4, 190, 50, lift=1.2, shape='chip', rest=14, glow=False); st[0] += .75; yield
    tr.shake = 0; W = [f for f in c.foes if not f.hidden and 14 < f.x - tr.x < 66 and abs(f.y - tr.y) < 14]
    for f in W: f.held_ = True
    def down(): c.jolt = 8; c.stop = 2; [sod(c, tr.x + d, tr.y, 10, 7) for d in (18, 34, 50)]; [(f.hit(.5, 0, 0, 60), f.scrap(1)) for f in W]; [c.burst('leaf', tr.x + 14 + 8 * i, tr.y, 6, 5, 2.6, -90, 200, lift=2.2, shape='leaf', rest=24, glow=False) for i in range(7)]; [c.gouge(tr.x + 16 + 11 * i, tr.y + 5, 0, 9) for i in range(4)]
    c.go(tr.fall(down)); yield from wait(4); off(); m.busy = 0; pts = [(st[0] + 3 * i, me.y - 6 + i % 5) for i in range(12)]; schoolhome(c, me, m, pts, 14); yield from wait(11); m.hide = False; m.to('lumberjack_a', 5); yield from me.settle(18)
def lumberjack_b(c, me, m, S_, key, early=False):    # three bites, a lamp for each, and it is through; drawn back before that the count is gone
    tap(key); T = inline(c, 100, 9) or first(c, 30); m.busy = 1; m.bites = 0; T.y = me.y + 1.5; T.life_ = 99; T.grip = True; deep = [0, 0]
    def cutin(s): return {(round(-9 + i), round(-11 + j - i * .12)): 'W' if abs(j) <= .35 * deep[0] / 5 and i < deep[0] - 2 else 'r' for i in range(round(deep[0])) for j in range(-3, 4) if abs(j) <= (.9 + deep[0] / 6) * (1 - i / (deep[0] + 1))}
    T.over.append(cutin); yield from me.play(Key(P(sink=4, lean=-.24, near=(8, -15), hang=G(-22)), 8, -4, 'both', ang=-50)); yield from me.play(Key(out_((19, -12)), 3, max(4, min(34, T.x - me.x - 61)), 'snap', ang=0, smear=True)); me.x += max(-4, min(4, T.x - me.x - 61)); keys.stick(1)
    for j in range(1 if early else 3):               # it stands and bites, then he shoves him one step on
        T.shake = 1; x0 = T.x
        for i in range(6 if early else (9, 8, 7)[j]):
            me.p = me.p.mix(P(sink=4 + j, lean=.3 + .06 * j, near=(19 + i % 2, -12), head=(1, 0), feet=((-12 - 2 * j, 0), (7, 0)), hang=G(30)), .4); me.x += .45; T.stunned = 30; deep[0] = min((5, 11, 18)[j], deep[0] + 1); c.burst('blood', T.x - 11, me.y + 2, 11, 2 + j, 2.2 + .4 * j, 235, 40, lift=1.6, glow=False); c.burst('steel', T.x - 11, me.y + 2, 11, 1, 2.4, 230, 50, lift=2, shape='shard', rest=12, streak=0, life=20); yield
        m.bites = j + 1; m.hot = 3; T.flash = 2; T.hits += 1 + j; c.jolt = 3 + j; c.stop = 1; T.shake = 0
        if j < 2:
            for q in (5, 3, 1.5, .5): T.x += q; me.x += q; c.gouge(T.x - 4, T.y + 2, 0, 7); grass(c, T.x - 6, T.y + 1, 180, 2); T.stunned = 30; yield
    keys.stick()
    if early:                                        # out too soon: a scratch, the lamp goes dark
        tap(key); yield from me.play(Key(P(sink=3, lean=-.26, near=(9, -13), head=(-1, 1), hang=G(-16)), 5, -9, 'out', ang=-24)); m.bites = 0; T.over.remove(cutin); T.grip = None; m.busy = 0; T.stunned = 12; return
    c.stop = 3; c.jolt = 7; X = T.x; t0 = c.t; deep[0] = 24; T.grip = None; yield from me.play(Key(out_((20, -12), .5), 3, 22, 'snap', ang=0, smear=True)); T.scrap(1)
    def out(t):                                      # through him: a wedge of scales out of his back
        k = (t - t0) / 10; px = {}
        for i in range(30):
            a = (noise2(i, 1, 3) - .5) * 34; r = 8 + 52 * EASE['out'](min(1, k)) * (.35 + .65 * noise2(i, 2, 3))
            if k < 1 and noise2(i, 5, 3) > k - .25: fish(px, math.cos(math.radians(a)) * r, -11 + math.sin(math.radians(a)) * r, a, 6.5 - 3 * k, k * 5 + i, 1.7, 'W' if k < .3 else None)
        return [(ink(px), X + 6, me.y + 1, 2)] if px else []
    draw_(c, out); yield
    for f in c.foes:
        if f is not T and not f.hidden and not f.flee and 0 < f.x - X < 62 and abs(f.y - me.y) < 12: f.life_ = 99; bite(c, f, 3.4, 3, .8, stun=40, star=False); f.life_ = 1; c.go(shard.crash(c, f, 1))
    c.gouge(X + 8, me.y + 2, 0, 14); yield from wait(6); m.busy = 0; m.bites = 0; yield from me.play(Key(P(sink=4, lean=-.2, near=(11, -10), head=(-1, 1), hang=G(-10)), 7, -8, 'out', ang=20)); yield from wait(3); yield from me.settle(8)
def lumberjack_c(c, me, m, S_, key):                 # a saw for two: the big one gets the other end, who stands between them is what they saw
    tap(key); T = next((f for f in sorted(c.foes, key=lambda f: f.x) if f.big and not f.flee and f.x > me.x), None); yield from me.play(Key(P(sink=4, lean=-.3, near=(4, -13), head=(-2, 0), hang=G(-24)), 9, -4, 'both', ang=-34)); me.smearing = True; yield from me.play(Key(out_((20, -14)), 2, 8, 'snap', ang=-4, smear=True)); me.smearing = False; m.hide = True; m.vis = 0; st = [45.0, 0.0, False]
    def fn(t): h = me.hand(); A = (h[0] - 2, h[1]); B = (T.x - 12 - me.x, T.y - me.y - 13 - T.lift); a = math.degrees(math.atan2(B[1] - A[1], B[0] - A[0])); L = min(st[0], math.dist(A, B)) if st[2] is not None else st[0]; q, W = sawblade(L, t, st[1]); return [(build(q, A, a * min(1, L / 70), 1, t, st[2], W), me.x, me.y + .6, 0)]
    off = draw_(c, fn)
    for i in range(5):
        st[0] += (10, 18, 22, 18, 12)[i]; st[1] += 4
        for f in c.foes:                             # whom the blade meets on its way lies in its teeth from now on
            if f is not T and not (f.hidden or f.flee or f.grip) and me.x + 24 < f.x < me.x + 18 + st[0] and abs(f.y - me.y) < 9: f.grip = True; f.z = -5; f.shake = 1; f.flash = 2; f.stunned = 40; c.burst('blood', f.x, me.y + 2, 11, 4, 2, -90, 120, lift=1.6, glow=False)
        yield
    T.y = me.y; T.grip = True; T.stunned = 30; T.flash = 2; c.jolt = 4; c.stop = 1; st[0] = 200; st[2] = True; c.hit(T.x - 12, T.y + 1, 13, 180, True, 6, 2); yield from wait(4); x0, X0 = T.x, me.x; me.p = me.p; got = []
    LO, HI = P(sink=6, lean=-.34, near=(9, -13), head=(-3, 1), feet=((-9, 0), (9, 0)), hang=G(-30)), P(sink=3, lean=.3, near=(21, -14), head=(2, 0), feet=((-10, 0), (7, 0)), hang=G(26)); n = 0
    for j in range(5):                               # he pulls, it pulls back
        p0 = me.p; mine_ = j % 2 == 0; x1 = T.x; X1 = me.x; tx = x0 - (10 if mine_ else -2); mx = X0 + (-4 if mine_ else 3); keys.stick(-1 if mine_ else 0)
        for i in range(8 if j else 9):
            k = EASE['both']((i + 1) / (8 if j else 9)); me.p = p0.mix(LO if mine_ else HI, k); T.x = lerp(x1, tx, k); me.x = lerp(X1, mx, k); st[1] += -3 if mine_ else 3; T.stunned = 8 if mine_ else 0; T.show = None if mine_ else 'wind'; i % 3 == 0 and (c.gouge(T.x + 6, T.y + 1, 0, 7), grass(c, me.x + 8 if mine_ else T.x + 8, me.y + 1, 0, 2))
            for f in c.foes:
                if f is T or f.hidden or f.flee or f in got or not me.x + 24 < f.x < T.x - 14 or abs(f.y - me.y) > 9: continue
                f.grip = True; f.stunned = 20; f.x += (-.6 if mine_ else .6); f.shake = 1; i % 2 and c.burst('blood', f.x, f.y + 1, 10, 2, 2.2, 200 if mine_ else -20, 60, lift=1.6, glow=False)
                if i == 5:
                    n += 1; f.flash = 2; c.jolt = 3; f.hits += 1; f.cuts = getattr(f, 'cuts', 0) + 1; c.hit(f.x, f.y + 1, 11, 0, False, 5, 2)
                    if f.cuts > 1 + (f.x - me.x > 66): got.append(f); f.grip = None; f.shake = f.z = 0; f.hits = 0; s = 1 if f.y > me.y else -1; f.life_ = 99; f.hit(.8, 1.7 * s, 3, 40); f.life_ = 1; c.go(shard.crash(c, f, 1))
            yield
    keys.stick(-1); tap(key); p0 = me.p; T.show = None; x1 = T.x; c.jolt = 5; T.flash = 2; T.stunned = 0
    for i in range(11):                              # he hangs on to it and is torn along, two stumbling steps
        k = (i + 1) / 11; me.p = p0.mix(P(sink=4, lean=-.4, near=(3, -16), head=(-3, 1), feet=((-10, 0), (8, 0)), hang=G(-34)), min(1, EASE['out'](k) * 1.2)); T.x = x1 - 22 * k; T.lift = 5 * abs(math.sin(k * math.tau)); T.steps += 2; st[1] -= 5; i in (5, 10) and (c.gouge(T.x, T.y + 2, 0, 10), grass(c, T.x - 8, T.y + 1, 180, 3), setattr(c, 'jolt', 3)); yield
    off(); h = me.hand(); schoolhome(c, me, m, [(lerp(me.x + 24, T.x - 12, i / 11), me.y - 12) for i in range(12)], 10); c.hit(T.x - 10, T.y + 1, 9, 180, True, 9, 3); c.stop = 2; T.flash = 2; T.stunned = 60; x1 = T.x
    for i in range(5): T.x = x1 - 6 * (i + 1) / 5; T.shake = 1; yield
    T.shake = T.lift = 0; T.flash = 0; T.grip = None; c.jolt = 6; c.stop = 2; n0 = len(c.pieces); y0 = T.y; shatter(c, T, 7, .5, None, 1.0, 22, 3, -.1)
    for i, p in enumerate(c.pieces[n0:]): p.vx -= p.up * .012; p.vy = (-.25, -.05, -.15)[i % 3]; p.y = min(p.y, y0 - 2); p.bounce = .2      # what was high falls farthest on, towards him
    sod(c, T.x - 6, y0, 16, 12); keys.stick(); m.hide = False; m.to('lumberjack_c', 6); yield from wait(8); yield from me.settle(10)
# ---- cowboy
def legs(q, w=1, s=7): return ((-s * math.cos(q) * w, -max(0, 4 * math.sin(q)) * w), (s * math.cos(q) * w, -max(0, -4 * math.sin(q)) * w))
def ring(px, x, y, rx, ry, t, turn=0): W = [(x + math.cos(i / 36 * math.tau) * rx, y + math.sin(i / 36 * math.tau) * ry + math.cos(i / 36 * math.tau) * turn) for i in range(37)]; return rope(px, W, t)
def cowboy_a(c, me, m, S_, key):                     # the loop goes over one; he runs, the rope tows it through the others, then slings it round him
    tap(key); T = inline(c, 60, 9); st = dict(x=me.x + 6, y=me.y, up=42, rx=5, ry=2.5, taut=0); m.hide = True; m.vis = 0; tx, ty = (T.x, T.y) if T else (me.x + 56, me.y)
    def fn(t):                                       # the far half of the loop lies behind whom it holds, the near half before him
        h = me.hand(); b = (st['x'] - me.x, st['y'] - me.y - st['up']); r = lambda i: (b[0] + math.cos(i / 32 * math.tau) * st['rx'], b[1] + math.sin(i / 32 * math.tau) * st['ry']); u = math.atan2(h[1] - b[1], h[0] - b[0]); e = (b[0] + math.cos(u) * st['rx'], b[1] + math.sin(u) * st['ry']); mid = ((h[0] + e[0]) / 2, (h[1] + e[1]) / 2 + st.get('sag', 6)); L = {}, {}, {}; rope(L[0], curve([h, mid, e]) if not st['taut'] else [h, e], t); rope(L[1], [r(i) for i in range(16, 33)], t); rope(L[2], [r(i) for i in range(17)] if not st['taut'] else [r(i) for i in range(-1, 18)], t); y = st['y']
        return [({(p, q + round(me.y) - round(Y)): v for (p, q), v in s.items()}, me.x, Y, 0) for s, Y in ((L[1], y - 1), (L[2], y + 2), (L[0], max(y, me.y) + 1))]
    off = draw_(c, fn)
    for i in range(10):                              # it opens over his head, wider with each turn
        w = i * .9; st['rx'] = 5 + 11 * min(1, i / 7); st['ry'] = 2 + 4 * min(1, i / 7); st['x'] = me.x + 10 + 5 * math.cos(w); st['up'] = 43 + 2 * math.sin(w); me.p = me.p.mix(P(sink=2, lean=-.1, near=(15 + 2 * math.cos(w), -25 + 2 * math.sin(w)), head=(-1, 0), hang=G(-14)), .35); yield
    x0, u0 = st['x'], st['up']; n = 6; p0 = me.p
    for i in range(n): k = (i + 1) / n; st['x'] = lerp(x0, tx, k); st['y'] = lerp(me.y, ty, k); st['up'] = lerp(u0, 9 if T else 1, k ** 1.6) + 8 * math.sin(k * math.pi); me.p = p0.mix(out_((20, -15)), min(1, k * 2)); yield
    if not T:                                        # over nobody: it lies flat in the grass, he has to gather it in
        c.gouge(tx, ty + 1, 0, 9); grass(c, tx, ty + 1, 0, 3); p0 = me.p
        for i in range(11): k = (i + 1) / 11; st['x'] = lerp(tx, me.x + 26, k * k); st['sag'] = 8; me.p = p0.mix(P(sink=4, lean=-.12, near=(12 - 4 * (i % 5 > 2), -12), hang=G(-14)), min(1, k * 3)); yield
        off(); m.hide = False
        for f, q in zip(c.foes[2:], ((74, me.y + 1), (104, me.y + 3), (126, 85))): f.way = q; f.speed = 4
        yield from me.play(Key(P(sink=1, near=(13, -12)), 6, 0, 'both', ang=me.restang)); yield from wait(6); return
    for i in range(4): st['rx'] = lerp(st['rx'], 11, .6); st['ry'] = lerp(st['ry'], 4, .5); st['up'] = 8; me.p = me.p.mix(P(sink=4, lean=-.2, near=(14, -13), hang=G(-20)), .4); T.stunned = 30; st['sag'] = 2; yield
    T.life_ = 99; T.hits = 0; T.flash = 1; c.jolt = 3; T.grip = True; st['taut'] = 0; x9, y9 = me.x, me.y; W = curve([(x9, y9), (x9 + 26, y9 - 14), (x9 + 56, y9 - 15), (x9 + 80, y9 - 12)]); D = [0]; [D.append(D[-1] + math.dist(a, b)) for a, b in zip(W, W[1:])]; d = 0; L = 34; got = []; me.solid = False; n = 0; keys.stick(1)
    def held(): st['x'], st['y'], st['up'] = T.x, T.y, 8 + T.lift; T.stunned = 20
    def strikes():
        for f in c.foes:
            if f in got or f is T or f.hidden or f.flee or abs(f.x - T.x) > 19 or abs(f.y - T.y) > 11: continue
            got.append(f); f.life_ = 99; f.hits = 0; c.hit((f.x + T.x) / 2, max(f.y, T.y) + 2, 9, 0, True, 8, 3); f.hit(3.2, 1.6 if f.y >= T.y - 1 else -1.2, 2.8, 40); f.life_ = 1; c.stop = 2; c.jolt = 4; c.go(shard.crash(c, f, 1))
    while d < D[-1] - 2:
        n += 1; d += min(5.8, 1.5 + n * .5); i = min(len(W) - 1, next((j for j, q in enumerate(D) if q >= d), len(W) - 1)); me.x, me.y = W[i]; q = math.dist((me.x, me.y), (T.x, T.y)); back_ = T.x < me.x - 4; st['taut'] = q > L - 3 and back_; me.p = me.p.mix(P(sink=4 + abs(math.sin(n * .8)), lean=.34, near=(-9, -10) if back_ else (14, -9), head=(3, 0), feet=legs(n * .8), hang=G(30)), .5)
        if q > L and back_: k = (q - L) / q; T.x += (me.x - T.x) * k; T.y += (me.y + 14 - T.y) * k; grass(c, T.x - 5, T.y + 1, 180, 2, 1.8); c.gouge(T.x, T.y + 2, 0, 9); T.lift = 1.5 * abs(math.sin(n * .7))
        held(); strikes(); yield
    p1 = me.p; cx, cy = me.x, me.y; a0 = math.degrees(math.atan2((T.y - cy) / .62, T.x - cx)); R = math.hypot(T.x - cx, (T.y - cy) / .62); st['taut'] = 1; keys.stick(); sod(c, me.x + 7, me.y + 1, 7, 6)
    for i in range(13):                              # he digs his feet in; what hangs on the rope has not stopped, it goes round before him
        k = EASE['into']((i + 1) / 13) * .35 + .65 * (i + 1) / 13; a = math.radians(lerp(a0, 34, k)); T.x = cx + math.cos(a) * R; T.y = cy + math.sin(a) * R * .62; T.lift = 5 * math.sin(k * math.pi); me.p = p1.mix(P(sink=6, lean=-.26, near=(max(-8, min(13, (T.x - cx) * .5)), -10), feet=((-9, 0), (9, 0)), hang=G(-20)), min(1, (i + 1) / 4)); held(); strikes(); i % 2 or (grass(c, me.x + 6, me.y, 0, 2), c.gouge(T.x, T.y + 2, 0, 8)); yield
    off(); T.grip = None; T.y = max(T.y, 60); T.life_ = 99; T.hit(1.2, -.6, 2.4, 40); T.life_ = 1; c.go(shard.crash(c, T, -1)); schoolhome(c, me, m, [(lerp(me.x, T.x, i / 9), lerp(me.y - 12, T.y - 8, i / 9)) for i in range(10)], 10); yield from me.play(Key(P(sink=2, near=(12, -13), hang=G(0)), 8, 0, 'both')); me.solid = True; m.hide = False; m.to('cowboy_a', 5); yield from wait(3)
def cowboy_b(c, me, m, S_, key):                     # the wheel spins on the spot and throws the ground behind him; again, and it has him away
    tap(key); m.busy = 1; H = P(sink=5, lean=-.3, near=(14, -10), head=(-1, 1), feet=((-9, 0), (8, 0)), hang=G(-24)); yield from me.play(Key(H, 9, 15, 'both', ang=22)); me.solid = False; X = me.x + 36; got = []; clods = []; keys.stick(-1)
    def fn(t):                                       # clods: torn turf, earth under it, low over the ground
        o = []
        for q in clods:
            if q[4]: continue
            r = q[5]; px = ink({(a, b): 'g' if b < -r * .3 else 'w' if (a + b + q[6]) % 3 else 'n' for a in range(-r - 1, r + 2) for b in range(-r, r + 1) if math.hypot(a * .8, b) + .9 * soft(a * 2 + q[6], b * 2 + t, 3) < r + .4}); o.append((px, q[0], q[1], 1)); [o.append(({(0, 0): 'n', (1, 0): 'w'}, q[0] + 5 + 4 * j, q[1] - .1, 0)) for j in range(2)]
        return [(({(x, y - round(q)): v for (x, y), v in px.items()}), x_, y_, z) for (px, x_, y_, z), q in zip(o, [h for q in clods if not q[4] for h in (q[2],) * 3])]
    off = draw_(c, fn)
    for i in range(38):
        k = min(1, i / 26); m.hot = 2; me.tremble = .6 + k; me.x += .25 * (-1) ** i; me.p = me.p.mix(H, .3)
        if i % 2 == 0 and i < 32: s = random.choice((-1, 1)); clods.append([X - 9, me.y + 1 + s, 3, 1.9 + .5 * random.random(), 0, 2 + (i > 12) * (i // 2 % 2), i, s * random.uniform(.5, 1.1), 3.4 + 1.8 * k])
        for q in clods:
            if q[4]: continue
            q[0] -= q[8]; q[1] += q[7] * (.9 if q[0] < me.x - 6 else .15); q[2] += q[3]; q[3] -= .27
            f = next((f for f in c.foes if not f.hidden and not f.flee and f.x < me.x and abs(f.x + 6 - q[0]) < 8 and abs(f.y - q[1]) < 10), None)
            if f: q[4] = 1; f.life_ = 99; f.hits += 1; f.stunned = 14; f.flash = 1; f.x -= 1; c.jolt = 1; c.burst('dirt', f.x + 6, f.y + 1, 8, 5, 2, 60, 140, lift=1.4, shape='chip', rest=10, glow=False); f.hits > 3 and (f.hit(-1.4, 0, 2.6, 30), setattr(f, 'life_', 1), setattr(f, 'flee', False), c.go(shard.crash(c, f, -1)), setattr(f, 'hits', -99))
            elif q[2] <= 0: q[4] = 1; c.burst('dirt', q[0], q[1], 1, 3, 1.4, 180, 90, lift=1, shape='chip', rest=18, glow=False)
        c.burst('dirt', X - 4, me.y + 2, 1, 2, 3 + 2 * k, 180 + random.uniform(-6, 6), 8, lift=.9, shape='chip', rest=12, glow=False); i % 3 == 0 and (c.gouge(X - 2 + i % 5, me.y + 2, 0, 11), c.puff(X - 7, me.y + 1, 2, 2.4 + 2 * k, 'owwn', 9, vx=-2.2 - k, vu=.1)); yield
    me.tremble = 0; tap(key); keys.stick(1); x0 = me.x; X1 = x0 + 60; c.jolt = 4; sod(c, X, me.y, 9, 8); me.smearing = True; n = 0
    while me.x < X1:
        n += 1; v = min(9 if n < 6 else 6, 3 + 3 * n) * min(1, (X1 - me.x) / 20 + .25); me.x = min(X1, me.x + v); m.hot = 3; me.p = me.p.mix(P(sink=5, lean=.44, near=(20, -11), head=(4, 1), feet=((-14, -1), (-6, 0)), hang=G(44)), .6); c.gouge(me.x + 34, me.y + 2, 0, 12); grass(c, me.x + 24, me.y + 1, 185, 2, 2.4); n % 2 and c.puff(me.x + 22, me.y + 1, 2, 3.4, 'owwn', 9, vx=-.8, vu=.1)
        for f in c.foes:
            if f in got or f.hidden or f.flee or not 0 < f.x - me.x < 46 or abs(f.y - me.y) > 14: continue
            got.append(f); f.life_ = 99; bite(c, f, 3, 3.6, .8, way=-30, stun=30, jolt=5); f.life_ = 1; c.stop = 2; c.go(shard.crash(c, f, 1))
        yield
        if n > 40: break
    off(); keys.stick(); me.smearing = False; yield from me.play(Key(P(sink=6, lean=-.26, near=(15, -10), feet=((-8, 0), (10, 0)), hang=G(-24)), 5, 4, 'out', ang=10)); me.solid = True; m.busy = 0; yield from me.settle(8)
def st_hot(m): return m.hot > 0
def bike(m, at, tilt, t, v, kick=0):                 # two wheels, a tank, a long fork, the horns of the bar, the lamp
    return build([*tyre(-17, -7.5, 8, v), *tyre(21, -7.5, 8, v), poly((-20, -12), (-9, -15), (4, -13), (9, -16), (14, -14), (10, -7), (4, -3), (-8, -3), (-13, -8)), poly((9, -22), (12, -22), (22, -7), (20, -6)), poly((-26, -13), (-16, -17), (-10, -14), (-20, -11)), tone(poly((-22, -5), (-4, -5), (-4, -2.6), (-22, -2.6)), 'y'), poly((-30, -4), (-16, -6), (-6, -4), (-6, -1.4), (-30, -1)), arc(13, -21, 5, 100, -50, 3.4, 2), disc(21, -16.5, 4.6, n=10), tone(disc(22, -16.5, 2.6, n=8), 's')], at, tilt, 1, t, st_hot(m), [(22, -18, 'W'), (-29, -2, 'k'), (-29, -3, 'r'), (-28, -3, 'o')])
def cowboy_c(c, me, m, S_, key):                     # up on the whole machine: who is small goes under it, who is big is the ramp
    tap(key); yield from me.play(Key(P(sink=6, lean=-.1, near=(13, -9), hang=G(-10)), 7, 0, 'both', ang=20)); m.hide = True; me.solid = False; st = [0.0, 0.0, 0.0]; SIT = P(sink=5, lean=.4, near=(15, -9), far=(13, -9), head=(1, -2), feet=((-5, -4), (5, -3)), hang=G(16)); t0 = c.t
    def fn(t):
        k = (t - t0) / 9; at = (0, 9 - me.lift); q = bike(m, at, st[0], t, st[1]); q = metal_scale.part(q, (0, 0 - me.lift), 0, min(1, k), t); return [(q, me.x, me.y + 1, 0)]
    off = draw_(c, fn); p0 = me.p
    for i in range(10): k = EASE['both']((i + 1) / 10); me.lift = 9 * k; me.p = p0.mix(SIT, k); st[1] += .2; yield
    for i in range(7): st[1] += .9; st[0] = -4 * math.sin(i / 6 * 3.1); me.tremble = 1; grass(c, me.x - 20, me.y + 1, 185, 2, 2.4); c.puff(me.x - 24, me.y, 4, 4, 'owwn', 9, vx=-1.2, vu=.2); yield
    me.tremble = 0; T = next((f for f in sorted(c.foes, key=lambda f: f.x) if f.big and not f.flee and f.x > me.x), None); v = 1.2; n = 0; tx = T.x if T else 999; up = 0; got = []
    while me.x < min(150, tx):
        n += 1; v = min(5.4, v + .55); me.x += v; st[1] += v / 8; a = me.x - (tx - 40)
        if a > 0: k = min(1, a / 40); me.lift = 9 + 15 * k ** 1.3; want = -32 * min(1, k * 1.7); st[0] += max(-15, min(15, want - st[0])); me.p = me.p.mix(P(sink=4, lean=.3, near=(14, -14), far=(12, -14), head=(2, 0), feet=((-5, -4), (5, -3)), hang=G(-10)), .4)
        else: me.p = SIT; c.gouge(me.x - 17, me.y + 2, 0, 10); grass(c, me.x - 20, me.y + 1, 185, 1, 2)
        if T and T not in got and a > 8: got.append(T); bite(c, T, .4, 0, 1, stun=40, dmg=2, jolt=4, way=200, wide=120); c.stop = 1
        yield
    if T: T.stunned = 60; T.flash = 2; T.shake = 1; c.jolt = 5; c.stop = 2; T.lift = 0; sod(c, T.x, T.y, 12, 9)
    x0, x1 = me.x, me.x + 42; u0 = me.lift; land = [0]
    def mark(sc, t):                                 # where he comes down darkens and is pressed flat before he is there, darker the nearer he is
        if not 0 < land[0] < 1.4: return
        k = min(1, land[0]); w = 12 + 20 * k; sc.flat(Cell({(a, b): 'k' if 1 - .28 * k < math.hypot(a / w, b / (w * .32)) and (a // 3 + b) % 3 else 'n' if (a + b * 2) % (4 if k < .5 else 2) == 0 else 'g' for a in range(-round(w), round(w) + 1) for b in range(-round(w * .32), round(w * .32) + 1) if math.hypot(a / w, b / (w * .32)) <= 1}, True), x1, me.y + 1)
    c.each.append(mark)
    for i in range(17): k = (i + 1) / 17; land[0] = k; me.x = lerp(x0, x1, k); me.lift = lerp(u0, 9, k * k) + 11 * math.sin(k * math.pi) * (1 - .3 * k); st[0] += max(-9, min(9, lerp(-34, 12, k) - st[0])); st[1] += .5; me.p = P(sink=2 + 2 * k, lean=.1, near=(14, -14), far=(12, -14), feet=((-5, -4), (5, -3)), hang=G(-30 + 40 * k)); yield
    T and (setattr(T, 'shake', 0), T.scrap(-1)); land[0] = 9; c.jolt = 8; c.stop = 3; st[0] = 0; [sod(c, me.x + d, me.y + 1, 12, 8) for d in (-14, 18)]; c.thud(me.x, me.y, 1.6)
    for f in c.foes:
        if f is not T and not f.hidden and not f.flee and abs(f.x - me.x) < 36 and abs(f.y - me.y) < 18: s = 1 if f.x > me.x else -1; f.life_ = 1; bite(c, f, 3 * s, 3, 1.4, stun=30, vy=.6 if f.y > me.y else -.6, way=-90 + 40 * s, jolt=8); c.go(shard.crash(c, f, s))
    for i in range(7): me.lift = 9 - (4, 5, 3, 1, 0, 0, 0)[i]; me.x += (3, 2.4, 1.8, 1.2, .8, .4, 0)[i]; me.p = me.p.mix(P(sink=7 - i * .5, lean=.24, near=(14, -11), far=(12, -11), feet=((-5, -4), (5, -3)), hang=G(30)), .6); c.gouge(me.x - 17, me.y + 2, 0, 9); yield
    off(); schoolhome(c, me, m, [(me.x - 22 + 5 * i, me.y - 4 - 3 * (i % 4)) for i in range(10)], 11); p1 = me.p; u = me.lift
    for i in range(8): k = (i + 1) / 8; me.lift = u * (1 - k * k); me.p = p1.mix(P(sink=2 + 3 * k, near=(12, -13), hang=G(0)), k); yield
    me.solid = True; m.hide = False; m.to('cowboy_c', 5); yield from wait(3)
# ---- the strips: the same course as the eleven; a mob's three start alike and part after the learning
SAY = {}
def strip(kind, idea, teach, more, say, act, lite, x=40, life=4, pre=None):
    name = f'{kind}_{idea}'; shard.SKILL[name] = lambda c, me, m, heavy=False, S_=1.0, key='auto': (act if heavy else lite)(c, me, m, S_, key)
    def scene_(level):
        SH[kind], F_[kind] = SH[name], F_[name]; (tx, ty), (fx, fy) = teach; c, me, m, F = shard.stage_(level, [(fx, fy, kind), *more], x=x); X = me.x; Y0 = me.y; T = F[0]; T.way = (tx, ty); T.speed = 1.8; pre and pre(c)
        for f in F: f.life_ = 99 if f.big else life
        F[1].life_ = 99
        def go():
            keys.say(f'hold light on a {kind}: ' + say[0]); yield from me.stand(4); T.show = 'wind'; yield from wait(3); yield from shard.learn(c, me, m, T, True); me.rest = P(near=(18, -19), head=(-1, 0)) if name == 'sackman_b' else me.rest; m.to(name, 1); m.k = 1; m.name = m.was = name; T.show = None; keys.say('light: ' + say[1]); T.free = T.flee = True; T.stunned = 0; T.way = (214, 40); T.speed = 3.2
            yield from me.play(Key(me.rest, 6, 0, 'both', ang=me.restang)); yield from shard.SKILL[name](c, me, m); d = X - me.x; name == 'lumberjack_a' or gone(c, F[1]); keys.say('heavy: ' + say[2]); yield from me.play(Key(P(sink=1, near=(13, -12)), 6, d if abs(d) > 2 else 0, 'both', ang=me.restang))
            for f in F: f.way = None if f is not T and not f.flee else f.way
            for _ in range(2 if name in TWICE else 1): yield from shard.SKILL[name](c, me, m, True)
            m.to(name, 5, 1.0); m.lit = 0; m.open = 0; keys.stick(); d = X - me.x; f = min(24, max(9, round(abs(d) / 5))); c.go(shard.back(me, me.x, X, f)); c.go(level_(me, Y0, f)); yield from (walk_back(me, d, f) if abs(d) > 36 else me.settle(f)); me.p = me.rest; me.calm = True; me.ang = me.restang; yield from me.stand(8)
        return shard.film(c, go())
    def run(level):
        metal_scale.wear(level); metal_scale.LOOP[0] = 115; return scene_(level)
    SCENES[name] = run; LEVELS[name] = (2,)
def level_(me, y, n):
    y0 = me.y
    for i in range(n): me.y = lerp(y0, y, EASE['both']((i + 1) / n)); yield
def walk_back(me, d, n):                             # he backs off with his face to them, step for step
    p0 = me.p
    for i in range(n): q = i * .9; k = min(1, (i + 1) / 5); w = min(1, (n - i - 1) / 4); me.p = p0.mix(P(sink=2, lean=-.1 * w, near=me.rest.near, feet=((6 * math.cos(q) * w, -3 * max(0, math.sin(q)) * w), (-6 * math.cos(q) * w, -3 * max(0, -math.sin(q)) * w)), hang=G(-8)), k); me.ang += (me.restang - me.ang) * .3; yield
def gone(c, f): f.flee = True; f.stunned = min(f.stunned, 6); f.way = (f.x + 14, 130); f.speed = 2.8; c.each.append(lambda sc, t: f.y > 112 and setattr(f, 'hidden', True))      # who took the light makes off, out of the heavy's way
SCENES, LEVELS = {}, {}; TWICE = ('cowboy_a', 'butcher_a', 'sackman_b', 'sackman_c', 'lumberjack_b')
BU = ((86, 60), (98, 56)); strip('butcher', 'a', BU, [(92, 82, 'crab'), (160, 89, 'crab'), (160, 54, 'imp')], ('his hook', 'it rips one aside', 'the first on its line comes in'), butcher_a, light(0, 60, -40, 1.6, 1.2))
strip('butcher', 'b', BU, [(92, 82, 'crab'), (136, 71, 'wolf')], ('his skull', 'a thrust of the horns', 'who strikes the skull is bitten'), butcher_b, light(0, -30, 4, 2, 2))
strip('butcher', 'c', BU, [(90, 83, 'crab'), (96, 70, 'crab'), (141, 70, 'imp'), (162, 72, 'banger')], ('his gallows', 'it knocks one off', 'one is hung up. each cut swings him'), butcher_c, light(0, -120, 10, 2, 2))
SA = ((84, 58), (98, 54)); strip('sackman', 'a', SA, [(92, 82, 'crab'), (106, 60, 'crab'), (120, 80, 'imp'), (154, 71, 'ogre')], ('his cleaver', 'one chop', 'he spins till one stands firm'), sackman_a, light(0, -128, 16, 1, 1.6, 1.1))
strip('sackman', 'b', SA, [(90, 82, 'crab'), (108, 70, 'crab'), (128, 71, 'imp'), (156, 71, 'banger')], ('his sack', 'a slap, empty', 'in they go. again: down it comes'), sackman_b, light(0, -120, 20, 0, 1.4, .8))
strip('sackman', 'c', SA, [(92, 82, 'crab'), (116, 70, 'crab'), (152, 71, 'ogre')], ('his spade', 'a slow blow', 'drag it. again: up it comes'), sackman_c, light(0, -130, 14, 1, 2, 1.1))
LU = ((84, 58), (98, 54)); strip('lumberjack', 'a', LU, [(86, 82, 'crab'), (142, 77, 'imp'), (160, 67, 'crab')], ('his saw', 'one long cut', 'it runs, and fells the tree on them'), lumberjack_a, light(0, -60, 24, 1, 1.6), pre=lambda c: setattr(c, 'tree', Tree(c, 122, 71)))
strip('lumberjack', 'b', LU, [(88, 82, 'crab'), (112, 70, 'banger'), (158, 72, 'imp')], ('a round saw', 'it grinds past one', 'three bites and it is through'), early_b, light(0, -70, 12, 1, 2))
strip('lumberjack', 'c', LU, [(86, 83, 'crab'), (150, 70, 'ogre'), (98, 73, 'crab'), (120, 67, 'imp')], ('a saw for two', 'one long cut', 'a big one pulls the other end'), lumberjack_c, light(0, -100, 14, 1, 1.6))
CO = ((90, 56), (104, 52)); CX = 40
strip('cowboy', 'a', CO, [(80, 82, 'crab'), (116, 57, 'crab'), (144, 57, 'imp'), (150, 87, 'crab')], ('his lasso', 'a lash of the coil', 'one on the rope, through the rest'), cowboy_a, light(0, -70, 20, 1, 3, many=1), x=CX)
strip('cowboy', 'b', CO, [(86, 82, 'crab'), (15, 80, 'imp'), (16, 60, 'crab'), (134, 71, 'crab')], ('his front wheel', 'it rolls over one', 'dirt behind. again: he is away'), cowboy_b, light(0, -50, 14, 1, 3), x=CX)
strip('cowboy', 'c', CO, [(80, 82, 'crab'), (92, 71, 'ogre'), (120, 63, 'crab'), (138, 78, 'imp')], ('horns and lamp', 'the horns go in', 'he rides. a big one is a ramp'), cowboy_c, light(0, -30, 6, 2, 3, many=1), x=CX)
