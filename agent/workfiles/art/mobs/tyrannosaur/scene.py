import sys
from body import *
def val(keys, f):
    for (a, p, *_), (b, q, *e) in zip(keys, keys[1:]):
        if a <= f < b: return p + (q - p) * (e[0] if e else lambda t: t)((f - a) / (b - a))
    return keys[-1][1] if f >= keys[-1][0] else keys[0][1]
def path(keys, f):
    for (a, p, *_), (b, q, *e) in zip(keys, keys[1:]):
        if a <= f < b: return mix(p, q, (e[0] if e else both)((f - a) / (b - a)))
    return keys[-1][1] if f >= keys[-1][0] else keys[0][1]
WHITE = {k: 'W' if k != 'k' else 'k' for k in G}
def trench(s, x0, x1, y, k=1):                         # the furrow of a chest: wide, torn, walls thrown up
    a, b = round(x0), round(x1); px = {}
    for x in range(a, b):
        e = min(x - a, (b - x) * 2) + 1; h = min(7 * k, e * .8); w = (x * 7 // 5) % 5 // 2
        for y_ in range(round(-h) - w % 2, round(h * .7) + w % 2 + 1): px[x, y_] = 'k' if abs(y_ + 1) < h * .3 else 'w'
        if h > 2: px[x, round(-h) - w % 2 - 1] = 'u'; px[x, round(h * .7) + w % 2 + 1] = 'u'
    if px: s.flat(Cell(px), 0, y)
def foot(s, x, y):                                     # a three toed print
    s.flat(Cell({q: 'w' for q in poly((-4, -1), (6, -3), (3, 0), (7, 0), (3, 1), (5, 3), (-4, 2))}), round(x), y)
def breath(a, way=1):                                  # steam from the nose: a thin tongue, then two torn rags
    q = (((0, 0, 1.2), (4, 1, 1.6)), ((1, 0, 1.2), (5, 1, 2), (8, 0, 1.4)), ((3, 0, 1.2), (7, 0, 2.2), (12, -1, 1.5)), ((6, 0, 1.3), (10, -1, 2), (15, -3, 1.3)), ((9, -1, 1.2), (13, -2, 1.5), (16, -4, 1)), ((12, -3, 1), (15, -4, 1)))[a]
    px = tube(*q) | (tube((q[0][0], 3, 1.2), (q[0][0] + 4, 3.6, 1.1), smooth=False) if 1 < a < 5 else set()); return Cell({(way * x, y): 'W' for x, y in px})
STONE = prop('rock')
_c = poly((-5, 0), (-5, -4), (-2, -7), (3, -6), (6, -2), (6, 0))
COBBLE = Cell({(x, y): c for (x, y), c in ink({q: 'n' if (q[0] + 2, q[1] + 2) not in _c else 'b' if (q[0] - 1, q[1] - 2) in _c else 'y' for q in _c}).items() if y < 1})
def idle():
    s = Scene(176, 80); Y = 72
    A, B, C = bend(HN, (22, -1)), [(26, -23), (33, -18), (24, -11), (29, -6), (45, 0)], [(26, -23), (38, -20), (30, -14), (36, -10), (-8, 0)]
    OVER = [(0, A), (18, A), (23, B, into), (29, C, out), (44, C), (50, B), (55, A, into), (88, A)]
    for f in range(88):
        s.frame(); a = 2 * math.pi * f / 88; br = 1 if math.sin(a * 2) > .1 else 0
        s.put(player('idle', 'right', f // 22), 11, Y); s.put(front(br, round(1.6 * math.sin(a))), 43, Y)
        p = dict(STAND, far=bend(HF, (46, -1), -4)); up = seg(f, 18, 27) - seg(f, 47, 56); dip = both(up)
        p['spine'] = [(x, y + k * math.sin(a * 1 + .6), r) for (x, y, r), k in zip(p['spine'], (3, 1.8, .6, 0, 0, 0, 0))]
        p = shift(p, 0, (1 - br) * (dip < .1), ('head',)); p['head'] = (p['head'][0], p['head'][1] + 2 * dip); p['turn'] = 8 + 12 * dip; p['near'] = path(OVER, f)
        p['spine'] = p['spine'][:-1] + [(47, -28 + 2 * dip, 4.6)]
        s.put(COBBLE, 112, Y, z=2); s.put(rex(p), 76, Y)
        if 62 <= f < 74: s.over(breath((f - 62) // 2), 147, Y - 24)
    s.save(__file__, 'idle')
def body_at(f, T, x0, xc):                             # T: contact frame. pose, x, lift of a run that ends in a fall
    if f < T - 30: return None
    if f < T:
        i = f - (T - 30); x = xc - 4.6 * (T - f) if f < T - 5 else xc - 2.2 * (T - f); return run((f - T) % 10 + 0, 10), x, 0
    keys = [(T, CATCH), (T + 4, CATCH), (T + 13, TRIP, out), (T + 18, TRIP), (T + 22, FALL, into), (T + 24, tail(DOWN, 1), into), (T + 44, tail(DOWN, 1)), (T + 51, DOWN, into), (T + 54, tail(DOWN, .16), out), (T + 57, DOWN, into),
            (T + 60, DOWN), (T + 64, FOLD, out), (T + 66, FOLD), (T + 68, KICK, out), (T + 71, KICK), (T + 74, LIFT), (T + 77, FOLD, out), (T + 79, FOLD), (T + 81, KICK, out), (T + 84, KICK), (T + 87, LIFT), (T + 90, FOLD, out), (T + 93, FOLD), (T + 95, KICK, out), (T + 99, KICK), (T + 106, DOWN, both), (T + 160, DOWN)]
    x = val([(T, xc), (T + 4, xc), (T + 13, xc + 9), (T + 18, xc + 12), (T + 24, xc + 22), (T + 46, xc + 62, out), (T + 300, xc + 62)], f) + sum(2 * (seg(f, t, t + 2) - seg(f, t + 4, t + 9)) for t in (T + 66, T + 79, T + 93))
    lift = 6 * math.sin(math.pi * seg(f, T + 25, T + 31)) + 2 * math.sin(math.pi * seg(f, T + 31, T + 35)); return path(keys, f), x, lift
def fall_fx(s, sp, f, T, xc, Y):
    if f >= T + 24: x = val([(T, xc), (T + 24, xc + 22), (T + 46, xc + 62, out), (T + 300, xc + 62)], f); trench(s, xc + 42, x + 44, Y)
    I = T + 23
    if I <= f < I + 16:
        s.put(sheet_of_turf((f - I) // 2, 1, 1.5), xc + 88, Y, z=4, shadow=False); s.put(sheet_of_turf((f - I) // 2, -1, 1.2), xc + 40, Y, z=-9, shadow=False)
    for t0, k in ((I + 6, 1.1), (I + 12, .8)):
        if t0 <= f < t0 + 14: x = val([(T + 24, xc + 22), (T + 46, xc + 62, out)], f); s.put(sheet_of_turf((f - t0) // 2, 1, k), x + 68, Y, z=4, shadow=False)
    J = T + 51
    if J <= f < J + 14:
        for way in (-1, 1): s.put(sheet_of_turf((f - J) // 2, way, .6), xc + 56 + way * 5, Y, z=-6, shadow=False)
def fall_bits(sp, T, xc, Y):
    sp.burst(T + 23, xc + 80, Y, 4, 6, 1, 'clod', 4.4, 2.9, 40, seed=4); sp.burst(T + 23, xc + 50, Y, 4, 3, -1, 'clod', 3.4, 2.4, 34, seed=6)
    sp.burst(T + 30, xc + 100, Y, 3, 4, 1, 'clod', 3.4, 2.2, 34, seed=11); sp.burst(T + 36, xc + 122, Y, 7, 4, 1, 'blood', 2.6, 1.9, 110, seed=3)
    for t in (T + 67, T + 80, T + 94): sp.burst(t, xc + 66, Y, 3, 3, -1, 'clod', 3, 2, 20, seed=t)
def treads(s, sp_x, f, f0, T, Y):                      # a print pressed in at every footfall, turf jumping off it
    for t in range(T - 5 * ((T - f0) // 5), T, 5):
        if t > f: break
        x = sp_x(t) + (40 if (T - t) % 10 == 0 else 45); foot(s, x, Y - (0 if (T - t) % 10 == 0 else 4))
        if f < t + 8:
            for way in (-1, 1): s.put(sheet_of_turf(f - t, way, .42), x + way * 6, Y, z=1, shadow=False)
def quake(f, T): return {T + 23: 3, T + 24: 2, T + 25: 1, T + 29: 1, T + 30: 2, T + 31: 1, T + 51: 1}.get(f, 0)
def clap(s, x, y, a):                                   # jaws shut on air: a few short hard strokes off the teeth
    if not 0 <= a < 5: return
    f = {}
    for dx, dy in ((.55, -.85), (1, -.1), (.6, .8)):
        r0, r1, w = 2 + a * 2, 6 + a * 2.4, 1.5 - a * .2; f |= {q: 'W' for q in poly((dx * r0 - dy * w, dy * r0 + dx * w), (dx * r1, dy * r1), (dx * r0 + dy * w, dy * r0 - dx * w))}
    s.over(Cell(ink(f)), x, y)
def special():
    s = Scene(224, 120); Y = 92; sp = Spray(); T, xc = 92, 50; H0, N = T + 106, T + 135; X = xc + 45; R = 64; fall_bits(sp, T, xc, Y)
    sp.burst(T, X, Y, 4, 3, 1, 'clod', 2.4, 1.6, 40, seed=2); sp.burst(H0 + 3, xc + 128, Y, 13, 6, -1, 'blood', 3.2, 2.1, 90, seed=9)
    for t in (52, 58): sp.burst(t, 10, Y, 2, 3, -1, 'clod', 2.4, 1.8, 24, seed=t)
    at = lambda t: mix(-20, xc, max(0, (t - R) / (T - R)) ** 1.2)
    man = [(0, 62), (16, 62), (31, 104, lambda t: t), (53, 180, lambda t: t), (T + 20, 184), (T + 34, 214, out), (H0 - 12, 214), (H0 - 4, 197), (H0 + 13, 197), (H0 + 20, 202), (N, 202)]
    foot_ = lambda p: dict(p, near=PROWL['near'], far=PROWL['far'])
    for f in range(N):
        s.frame(); up = quake(f, T); s.put(prop('pine'), 30, 40, lift=up); s.put(prop('dark'), 196, 36, lift=up); x = val(man, f); lift = 0
        # the beast: a bite that shuts on air; its prey is far, so the head goes up and it runs
        if f < 34: p, bx = path([(0, PROWL), (3, PROWL), (10, WIND, out), (16, WIND), (19, SNAP, into), (20, dict(SNAP, gape=0, turn=10)), (25, dict(SNAP, gape=0, turn=10)), (34, PROWL, both)], f), -20 + 8 * into(seg(f, 16, 19)) - 8 * both(seg(f, 25, 34))
        elif f < R:
            p, bx = path([(34, PROWL), (38, PROWL), (45, foot_(UP), out), (48, foot_(UP)), (51, dict(UP, near=run(7)['near'])), (54, foot_(UP), into), (57, dict(UP, far=run(2)['far'])), (60, foot_(UP), into), (R, run((R - T) % 10))], f), -20
        else: p, bx, lift = body_at(f, T, 0, xc); bx = bx if f >= T else at(f)
        treads(s, at, f, R + 3, T, Y); fall_fx(s, sp, f, T, xc, Y); clap(s, 65, Y - 13, f - 20)
        if f >= T + 60: s.flat(pool(2 + 8 * out(seg(f, T + 60, T + 120))), xc + 124, Y + 2)
        # the stone: it lies there, is lifted, thrown before the feet, knocked on
        hx = lambda t: val(man, t)
        if f < 57: s.put(STONE, 190, Y, z=-1)
        elif f < 60: s.put(STONE, 187, Y, lift=9 * (f - 56), z=2, shadow=False)
        elif f < 66: s.put(STONE, x - 2 * (f > 63), Y, lift=24, z=2, shadow=False)
        elif f < 78: t = (f - 66) / 12; s.put(STONE, 180 + (X - 180) * t, Y, lift=26 * (1 - t) + 24 * math.sin(math.pi * t))
        elif f < T: s.put(STONE, X, Y, lift=4 * math.sin(math.pi * seg(f, 78, 83)), z=1)
        else: s.put(STONE, X - 34 * out(seg(f, T + 4, T + 20)), Y + 5 * seg(f, T + 4, T + 20), lift=9 * math.sin(math.pi * seg(f, T + 4, T + 14)), z=1 if f < T + 4 else -9)
        if 78 <= f < 86:
            for way in (-1, 1): s.put(sheet_of_turf(f - 78, way, .5), X + way * 5, Y, z=-1, shadow=False)
        # the man
        if f < 16: c = player('idle', 'left')
        elif f < 31: c = player('roll', 'right', (f - 16) * 9 // 15)
        elif f < 53: c = player('run', 'right', (f - 31) // 2)
        elif f < 60: c = player('lift', 'right', 0 if f < 57 else 1)
        elif f < 63: c = player('carry', 'left', 0)
        elif f < 73: c = player('throw', 'left', 0 if f < 66 else 1)
        elif f < T + 20: c = player('idle', 'left', f // 20)
        elif f < T + 34: c = player('roll', 'right', (f - T - 20) * 9 // 14)
        elif f < H0 - 12: c = player('idle', 'left', f // 20)
        elif f < H0 - 4: c = player('run', 'left', f // 2)
        elif f < H0 + 13: c = player('chop', 'left', 0 if f < H0 + 2 else 1 if f < H0 + 4 else 2 if f < H0 + 8 else 3)
        elif f < H0 + 20: c = player('walk', 'left', (N - f) // 3)
        else: c = player('idle', 'left', 0)
        s.put(c, x, Y, z=-1, lift=up)
        blade = 32 if H0 - 4 <= f < H0 + 2 else 195 if H0 + 3 <= f < H0 + 13 else None
        if blade: s.put(sword(blade, 19), x + (4 if blade < 90 else -8), Y, lift=11, z=-2 if blade < 90 else 5, shadow=False)
        if H0 + 1 <= f < H0 + 5: s.put(slash('left', 1 + (f - H0 - 1) // 2), x, Y, z=6, shadow=False)
        if H0 + 2 <= f < H0 + 20: k = 1 - seg(f, H0 + 4, H0 + 20); p = dict(p, turn=2 - 14 * k, head=(47, -7 - 4 * k), gape=4 + 14 * k)
        c = rex(p); c = c.recolour(WHITE) if f == H0 + 2 else c
        s.put(c, bx, Y, lift=lift, z=2 if f >= T + 24 else 0, shadow=f < T + 24)
        if T <= f < T + 8: s.put(crack((f - T) // 2, .8), X, Y, lift=6, z=9, shadow=False)
        sp.draw(s, f)
    s.save(__file__, 'special', every=20)
def rim(k=1):                                          # turf burst up round a snout that is in the ground
    b = poly((-15 * k, 3), (-17 * k, -1), (-12 * k, -2), (-12 * k, -6 * k), (-7 * k, -3), (-3, -7 * k), (0, -3), (5 * k, -6 * k), (8 * k, -2), (13 * k, -5 * k), (13 * k, 0), (18 * k, 1), (12 * k, 4), (4, 3), (-6, 5))
    return Cell(ink({q: 'u' if (q[0], q[1] - 2) not in b else 'w' for q in b}))
def hole(k=1):
    b = poly((-15 * k, 0), (-9 * k, -4), (0, -3), (7 * k, -5), (15 * k, -1), (11 * k, 3), (2, 2), (-8 * k, 4)); i = {q for q in b if all((q[0] + a, q[1] + c) in b for a in (-2, 0, 2) for c in (-1, 0, 1))}
    return Cell({q: 'k' if q in i else 'w' for q in b} | {q: 'u' for q in near(b)})
def turned():
    s = Scene(224, 120, seed=11); Y = 92; sp = Spray(); X, B, J, L, N = 86, 90, 141, 164, 188; HITS = (112, 129, 146)
    sp.burst(B, J, Y, 4, 5, 1, 'clod', 3, 2.4, 26, seed=4); sp.burst(B, J, Y, 4, 5, -1, 'clod', 3, 2.4, 26, seed=7)
    for i, h in enumerate(HITS): sp.burst(h, J + 5, Y, 8, 5, -1, 'blood', 3, 1.8, 90, seed=3 + i * 5)
    for t in (103, 121, 138, 156): sp.burst(t, 96, Y, 2, 2, -1, 'clod', 2, 1.6, 14, seed=t)
    sp.burst(L, J, Y, 8, 7, 1, 'clod', 3.4, 3, 60, seed=5); sp.burst(L + 8, 128, Y, 34, 3, 1, 'clod', .8, 1.6, 60, seed=8); sp.burst(L + 15, 130, Y, 32, 2, 1, 'clod', .7, 1.5, 60, seed=9)
    man = [(0, 140), (46, 140), (62, 152), (B - 6, 152), (B + 8, 186, out), (B + 12, 186), (B + 17, 165), (L, 165), (L + 9, 182, out), (N, 182)]
    A = [(0, -8), (4, -2), (13, 14), (25, 33), (28, 38), (42, 55), (44, 57), (58, 70), (63, 72), (N, 72)]
    NEAR, FAR_ = ((4, 13, 14, 56, 6), (28, 43, 56, 98, 19)), ((15, 25, 32, 72, 6), (44, 59, 72, 108, 19))
    def ball(steps, f, a):                              # where a foot is in the world, seen from the body
        x = steps[0][2]
        for t0, t1, x0, x1, h in steps:
            if t0 <= f < t1 and h > 9: return (f - t0) / (t1 - t0), x0 - a, x1 - a
            if t0 <= f < t1: u = (f - t0) / (t1 - t0); return x0 + (x1 - x0) * both(u) - a, h * math.sin(math.pi * u), 4 - 8 * u, 26 * (1 - u) ** 2 - 14 * u * (u < .9)
            if f >= t1: x = x1
        return x - a, 0, -4.5 + max(0, min(8, (a + 14 - x) * .45)), 0
    keys = [(0, PROWL), (26, PROWL), (32, dict(PROWL, head=(47, -14), turn=26)), (54, dict(PROWL, head=(47, -14), turn=26)), (61, PROWL), (67, PROWL), (77, WIND, out), (B - 4, WIND), (B, STUCK, into), (B + 12, STUCK)]
    for h in HITS: keys += [(h - 7, TUG, out), (h - 1, TUG), (h, STUCK), (h + 1, mix(STUCK, TUG, -.35), out), (h + 8, STUCK, both)]
    keys += [(L - 6, TUG, out), (L - 1, mix(STUCK, TUG, 1.35)), (L + 5, LOOSE, out), (N, LOOSE)]; Q = {B: 3, B + 1: 2, B + 2: 1, L: 2, L + 1: 1}
    for f in range(N):
        s.frame(); up = Q.get(f, 0); s.put(prop('birch'), 58, 42, lift=up); s.put(prop('bush'), 176, 34, lift=up); x, a = val(man, f), val(A, f)
        # the stone goes before its feet again; this time it looks, and steps over
        if f < 8: s.put(STONE, x, Y, lift=24, z=2, shadow=False)
        elif f < 19: t = (f - 8) / 11; s.put(STONE, 136 + (X - 136) * t, Y, lift=26 * (1 - t) + 16 * math.sin(math.pi * t))
        else: s.put(STONE, X, Y, lift=4 * math.sin(math.pi * seg(f, 19, 24)), z=-1)
        if 19 <= f < 27:
            for way in (-1, 1): s.put(sheet_of_turf(f - 19, way, .5), X + way * 5, Y, z=-2, shadow=False)
        p = path(keys, f); back = 0
        if f >= B + 5: d = p['spine'][3][0] - 27; back = max(-4, min(0, d))
        p = planted(p, ball(NEAR, f, a), ball(FAR_, f, a), dx=back)
        if f >= L: p['turn'] += 5 * math.sin((f - L) * .8) * (1 - seg(f, L + 4, L + 20)); p['gape'] = 24 - 6 * (f > L + 8 and (f // 4) % 2 and f < L + 18)
        for t, fx in ((13, 56), (25, 72), (43, 98), (59, 108)):
            if t <= f: foot(s, fx + 2, Y)
            if t <= f < t + 8:
                for way in (-1, 1): s.put(sheet_of_turf(f - t, way, .42), fx + 2 + way * 7, Y, z=1, shadow=False)
        # the snout in the turf
        if B <= f < L: j = p['head'][0] - 54; s.flat(hole(1.05), J, Y); s.put(rim(1 if f > B else .7), J + j * .5, Y + 1, z=4, shadow=False)
        elif f >= L: s.flat(hole(1.05), J, Y)
        for t, k in ((B, 1.15), (L, .9)):
            if t <= f < t + 14:
                for way in (-1, 1): s.put(sheet_of_turf((f - t) // 2, way, k), J + way * 7, Y, z=5, shadow=False)
        if f >= HITS[0]: s.flat(pool(1.5 + 6 * out(seg(f, HITS[0], L + 10))), J + 2, Y + 7)
        c = rex(p, mud=1 if f >= L else 0); s.put(c.recolour(WHITE) if f in HITS else c, a, Y, z=2)
        if 78 <= f < 86: s.over(breath((f - 78) // 2), a + 62, Y - 42)
        # the man
        blade = None; h = next((h for h in HITS if h - 7 <= f < h + 8), None)
        if f < 5: c = player('carry', 'left', 0)
        elif f < 14: c = player('throw', 'left', 0 if f < 8 else 1)
        elif f < B - 6: c = player('walk', 'left', (90 - f) // 3) if 46 <= f < 62 else player('idle', 'left', f // 20)
        elif f < B + 8: c = player('roll', 'right', (f - B + 6) * 9 // 14)
        elif f < B + 12: c = player('idle', 'left')
        elif f < B + 17: c = player('run', 'left', f // 2)
        elif h: u = f - h; act = 'swing' if h == HITS[1] else 'chop'; c = player(act, 'left', 0 if u < -1 else 1 if u < 1 else 2 if u < 4 else 3); blade = 32 if u < -1 else 195 if u >= 1 else None
        elif L <= f < L + 9: c = player('walk', 'left', (L + 9 - f) // 2)
        else: c = player('idle', 'left', f // 20)
        s.put(c, x, Y, z=-1 if f < B else 3, lift=up)
        if f >= L + 9: blade = 215
        if blade: s.put(sword(blade, 19), x + (4 if blade < 90 else -8), Y, lift=11 if blade != 215 else 8, z=2 if blade < 90 else 6, shadow=False)
        if h and -1 <= f - h < 3: s.put(slash('left', 1 + (f - h + 1) // 2), x, Y, z=7, shadow=False)
        sp.draw(s, f)
    s.save(__file__, 'turned', every=17)
if __name__ == '__main__':
    for n in sys.argv[1:] or ('idle', 'special', 'turned'): globals()[n]()
