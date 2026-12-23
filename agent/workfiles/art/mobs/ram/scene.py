import sys
from body import *
W, H, Y = 224, 100, 76
def at(s, pose, nose, lift=0, left=True, cell=None):    # placed by the brow, which is what meets the man
    c = cell or ram(pose); s.put(c, nose + 30 if left else nose - 30, Y, lift=lift, flip=left)
def path(keys, f):                                      # (frame, pose[, ease]) ...
    for (a, p, *_), (b, q, *e) in zip(keys, keys[1:]):
        if a <= f < b: return mix(p, q, (e[0] if e else both)((f - a) / (b - a)))
    return keys[-1][1] if f >= keys[-1][0] else keys[0][1]
def val(keys, f):
    for (a, p, *_), (b, q, *e) in zip(keys, keys[1:]):
        if a <= f < b: return p + (q - p) * (e[0] if e else lambda t: t)((f - a) / (b - a))
    return keys[-1][1] if f >= keys[-1][0] else keys[0][1]
def furrow(s, x0, x1, y):                               # a gouge a hoof beat, torn in two rows, turf thrown up behind each
    a, b = round(x0), round(x1); way = 1 if b > a else -1; f = {}; i = 0
    while i * 7 < abs(b - a) or not i:
        n = math.sin(i * 7.3 + a) * .5 + .5; L = 8 + 4 * n; q = min(1, (abs(b - a) - i * 7) / 7); cx, cy = a + way * i * 7, (-1.5, 1.6)[i % 2] + n - .5; i += 1
        if q < .4: break
        hole = poly(*[(cx + way * u * L * q, cy + v * (1.5 + n * .6)) for u, v in ((-.1, .1), (.2, -1), (.7, -.8), (1, -.1), (.75, .8), (.25, 1))])
        lip = poly(*[(cx + way * u * L * q, cy + v * 2) for u, v in ((-.45, -.5), (-.1, -1.5), (.3, -1), (.1, .3), (.3, 1.4), (-.2, 1.2))])
        for p in lip: f.setdefault(p, 'u')
        for p in hole: f[p] = 'k' if (p[0], p[1] - 1) not in hole else 'w'
        if n > .45: f[round(cx - way * 3), round(cy + (4 if i % 2 else -4))] = f[round(cx - way * 4), round(cy + (4 if i % 2 else -4))] = 'u'
    s.flat(Cell(f), 0, y)
def scenery(s, f=0):
    s.put(prop('pine'), 18, 40); s.put(prop('rock'), 128, 26); s.put(prop('rock'), 142, 31)
def idle():
    s = Scene(136, 72)
    for f in range(80):
        s.frame(); a = 2 * math.pi * f / 40; br = 1 if math.sin(a) > .2 else 0; t = 1 if 30 <= f < 58 else 0
        s.put(player('idle', 'right', f // 20), 16, 60); s.put(front(br, t), 50, 60)
        paw = [(0, STAND), (24, STAND), (30, shift(WAIT, 0, 0, ())), (36, PAW, into), (42, WAIT), (48, PAW, into), (54, WAIT), (62, STAND), (80, STAND)]
        p = path(paw, f); p = shift(p, 0, -br, ('head',)) if f < 24 or f > 62 else p
        s.put(ram(p), 86, 60); idle_dust.draw(s, f)
        if 33 <= f < 74: furrow(s, 100 - 6 * seg(f, 33, 48), 106, 60)
    s.save(__file__, 'idle')
idle_dust = Spray()
for t in (34, 46): idle_dust.burst(t, 102, 60, 2, 3, -1, 'clod', 1.8, 1, 16, seed=t)
def special():
    s = Scene(W, H); sp = Spray(); T, U, C, N = 82, 154, 201, 228
    for t in (39, 45, 134): sp.burst(t, 196, Y, 2, 3, 1, 'clod', 2.2, 1, 16, seed=t)
    sp.burst(T + 1, 70, Y, 13, 6, -1, 'blood', 2.8, 1.8, 26, seed=3); sp.burst(U + 1, 150, Y, 14, 6, 1, 'blood', 3, 1.8, 90, seed=5); sp.burst(C, 178, Y, 20, 7, 1, 'blood', 3, 1.9, 90, seed=9)
    man = [(0, 64), (T - 8, 64), (T, 82, lambda t: t ** 1.3), (T + 5, 78), (T + 22, 24, out), (T + 29, 18, out), (U - 28, 18), (U, 131, lambda t: t ** 1.12), (U + 5, 134), (U + 13, 152, out), (C - 14, 152), (C - 7, 160), (N, 160)]
    brow = [(0, 88), (8, 88), (34, 172), (62, 172), (T, 93, lambda t: t ** 1.35), (T + 5, 90), (T + 15, 66, out), (T + 19, 66), (T + 30, 86), (T + 38, 86), (T + 55, 160), (U - 7, 160), (U, 142, lambda t: t ** 1.2), (U + 5, 140), (U + 19, 176, out), (N, 176)]
    heel = lambda k, d: lambda t: val(k, t) + d
    fur = lambda k, d, t0, t1, f: furrow(s, val(k, t0) + d, val(k, min(f, t1)) + d, Y)
    clouds = [Dust(heel(man, -4), T - 8, T, Y, z=-4), Dust(heel(brow, 24), 63, T, Y, surge=32, z=-2), Dust(heel(brow, 24), U - 7, U, Y, z=-4), Dust(heel(man, -4), U - 28, U, Y, k=.18, surge=18, z=-2, front=-1, gone=24)]
    for f in range(N):
        s.frame(); scenery(s); x, m = val(man, f), val(brow, f); lift = 0
        # both run ups stay in the turf as long as they were: his short, its long; then his long, its short
        if T - 7 <= f: fur(man, -4, T - 8, T, f)
        if 65 <= f < T + 38: fur(brow, 22, 63, T, f)
        elif T + 38 <= f < T + 55 and m + 26 < 194: furrow(s, max(114, m + 26), 194, Y)      # trodden shut as it backs over it
        if U - 27 <= f: fur(man, -4, U - 28, U, f)
        if U - 6 <= f: fur(brow, 22, U - 7, U, f)
        if f >= C + 2: s.flat(pool(1 + 5 * out(seg(f, C + 2, N))), 180, Y + 5)
        # the man
        if f < T - 8: c = player('idle', 'right', f // 20)
        elif f < T: c = lean(player('run', 'right', (f - T + 8) // 2), .1 + .025 * (f - T + 8))
        elif f < T + 5: c = lean(player('flash' if f < T + 2 else 'hurt', 'right'), .1 if f < T + 2 else -.12)
        elif f < T + 11: c = lean(player('hurt', 'right'), -.35)
        elif f < T + 22: c = player('roll', 'left', (f - T - 11) // 2)
        elif f < T + 29: c = player('roll', 'left', 5 + (f - T - 22) // 3)
        elif f < T + 38: c = player('lift', 'right', 1 if f < T + 35 else 0)
        elif f < U - 28: c = player('idle', 'right')
        elif f < U: c = lean(player('run', 'right', (f - U + 28) // 2), .06 + .2 * seg(f, U - 28, U - 4))
        elif f < U + 5: c = lean(player('run', 'right', 1), .34)
        elif f < U + 13: c = lean(player('run', 'right', 2 + (f - U - 5) // 3), .26 - .03 * (f - U - 5))
        elif f < C - 14: c = player('idle', 'right', f // 20)
        elif f < C - 7: c = player('walk', 'right', (f - C + 14) // 2)
        elif f < C + 12: c = player('chop', 'right', 0 if f < C - 1 else 1 if f < C + 1 else 2 if f < C + 5 else 3)
        else: c = player('idle', 'right', f // 20)
        if T + 5 <= f < T + 22: lift = 26 * math.sin(math.pi * seg(f, T + 4, T + 22)) + 1
        elif f < T + 29: lift = 4 * math.sin(math.pi * seg(f, T + 22, T + 28)) if f > T + 22 else 0
        s.put(c, x, Y, lift=lift)
        blade = 148 if C - 7 <= f < C - 1 else -10 if C + 1 <= f < C + 12 else None
        if blade is not None: s.put(sword(blade), x + (-4 if blade > 90 else 8), Y, lift=11, z=-1 if blade > 90 else 2, shadow=False)
        if C - 1 <= f < C + 3: s.put(slash('right', 1 + (f - C + 1) // 2), x, Y, z=3, shadow=False)
        # the ram
        lift = 0
        if f < 8: p = shift(STAND, 0, -(f % 10 > 5), ('head',))
        elif f < 34: p = walk(f - 8, LOW if f > 12 else mix(STAND, LOW, seg(f, 8, 12)), True, 8)
        elif f < 63: p = path([(34, LOW), (37, WAIT), (40, PAW, into), (43, WAIT), (46, PAW, into), (49, LOW), (55, REAR, out), (61, REAR), (63, GATHER, into)], f)
        elif f < T: p = RUN[(f - 63) // 2 % 4]
        elif f < T + 5: p = CLASH
        elif f < T + 34: p = path([(T + 5, CLASH), (T + 9, REACH, out), (T + 16, LOW, out), (T + 19, LOW)], f)
        elif f < T + 30: p = walk(f - T - 19, LOW, True, 6)
        elif f < T + 38: p = path([(T + 30, LOW), (T + 34, STAND), (T + 38, LOW)], f)
        elif f < T + 55: p = walk(f - T - 38, LOW, True, 6)
        elif f < U - 7: p = path([(T + 55, LOW), (T + 59, REAR, out), (U - 9, REAR), (U - 7, GATHER, into)], f)
        elif f < U: p = RUN[(f - U + 7) // 2 % 4]
        elif f < U + 5: p = CLASH
        elif f < U + 19: p = path([(U + 5, CLASH), (U + 9, FLUNG, out), (U + 15, FLUNG), (U + 19, SIT, into)], f); lift = 15 * math.sin(math.pi * seg(f, U + 5, U + 19))
        else:
            p = dict(SIT); a = (f - U - 19) / 5.5; p['turn'] = 26 + 10 * math.sin(a); p['head'] = (21 + 1.4 * math.sin(a), -22 + 3 * math.sin(math.pi * seg(f, U + 19, U + 23)))
            if C <= f < C + 14: k = 1 - into(seg(f, C, C + 14)); p = mix(p, FLUNG, .5 * k)
        c = ram(p)
        if f in (U, C): c = c.recolour({k: 'W' if k != 'k' else 'k' for k in G})
        at(s, p, m, lift, cell=c)
        for t, X in ((T, 88), (U, 138)):
            if t <= f < t + 8: s.put(crack((f - t) // 2, .8), X, Y, lift=15, z=9, shadow=False)
        for c in clouds: c.draw(s, f)
        sp.draw(s, f)
    s.save(__file__, 'special', every=20)
PINE = prop('pine')
def river(s, x0, x1):                                  # the pond's water and ink, its banks bitten out by hand
    im = s.ground; w = SHEET.crop((160, 32, 176, 48)).convert('RGB'); near_, far = (0, 0, 1, 2, 2, 3, 3, 2, 1, 1, 0, -1, -1, 0), (0, 1, 1, 0, -1, -2, -2, -1, 0, 2, 2, 1)
    for y in range(s.h):
        a, b = x0 + near_[y // 4 % 14], x1 + far[y // 5 % 12]
        for x in range(a, b): im.putpixel((x, y), RGB['k'] if x in (a, b - 1) or y and x < x0 + near_[(y - 1) // 4 % 14] or x >= x1 + far[(y - 1) // 5 % 12] else RGB['u'] if x in (a + 1,) else w.getpixel((x % 16, y % 16)))
def tipped(deg):                                       # the pine turned on the foot of its trunk, its ink laid anew
    if not deg: return PINE
    a = math.radians(deg); c, k = math.cos(a), math.sin(a); src = {q: v for q, v in PINE.px.items()}; px = {}
    for x in range(-34, 70):
        for y in range(-70, 24):
            X, Y_ = x * c + y * k, -x * k + y * c; v = src.get((round(X), round(Y_)))
            if v: px[x, y] = v
    core = {q: v for q, v in px.items() if v != 'k' or all((q[0] + i, q[1] + j) in px for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)))}
    return Cell(ink({q: 'n' if v == 'k' else v for q, v in core.items()}))
def bridge():                                          # down: the trunk bare where the boughs broke under it, torn wood at its foot
    px = dict(tipped(90).px); n = lambda x: (0, 1, 3, 2, 0, 0, 2, 1)[x // 3 % 8]
    for x in range(3, 50):
        top, low = -3 - (x < 30), 2 + (x < 24)
        if (x % 17) in (11, 12, 13) : continue
        for y in range(top, low + 1): px[x, y] = 'k' if y in (top, low) else 'o' if y == top + 1 else 'u' if y < low - 1 else 'w'
    for x, y in ((2, -2), (1, -1), (2, 0), (0, 1), (1, 2), (2, 1), (1, 0), (2, -1), (3, -2), (3, -1), (3, 0), (3, 1)): px[x, y] = 's'
    return Cell(ink(px))
def stub():
    f = {(x, y): 'u' if x < 2 else 'w' for x in range(-6, 7) for y in range(-5, 0)}
    for x, h in zip(range(-6, 7), (1, 2, 1, 0, 2, 4, 2, 1, 0, 1, 3, 1, 0)):
        for y in range(h): f[x, -6 - y] = 's'
        f[x, -6] = f.get((x, -6), 'o'); f[x, -5] = 'o' if x < 4 else 'u'
    for x in (-3, 1, 4): f[x, -3] = f[x, -2] = 'w'
    return Cell(ink(f))
WET = {'u': 'W', 'w': 'y', 'k': 'n'}
def turned():
    s = Scene(224, 112, seed=5); river(s, 126, 174); Y = 72; P = 112; sp = Spray(); T, F, D, N = 60, 92, 105, 190; LOG = bridge(); STUB = stub()
    for t in (25, 31): sp.burst(t, 6, Y, 2, 3, -1, 'clod', 2.2, 1, 16, seed=t)
    sp.burst(T, P - 6, Y, 12, 5, -1, 'chip', 2.6, 2.2, 30, seed=4); sp.burst(F + 1, P, Y, 8, 4, -1, 'chip', 1.8, 2, 40, seed=6)
    for i, (X, v) in enumerate(((130, -1.6), (138, -.7), (146, .5), (156, 1.1), (164, 1.9), (150, -.3))): sp.add(D + i % 3, X, Y, 6, v, 2.9 + (i * 3 % 4) * .35, 'water', 1.7, 0, (-14, 13)[i % 2])
    man = [(0, 96), (T - 11, 96), (T + 4, 74, out), (D + 12, 74), (D + 32, 122, lambda t: t), (D + 64, 188, lambda t: t), (N, 188)]
    down = [(0, 0), (T - 11, 0), (T + 2, 24, out), (D + 12, 24), (D + 24, 18), (D + 33, -3), (D + 64, -3), (N, -3)]
    brow = [(0, 64), (6, 64), (24, 34), (44, 34), (T, 100, lambda t: t ** 1.3), (T + 6, 102), (T + 16, 84, out), (F - 12, 84), (F, 68), (D + 40, 68), (D + 62, 92), (N, 92)]
    trail = Dust(lambda t: val(brow, t) - 24, 45, T, Y, z=-2)
    for f in range(N):
        s.frame(); s.put(prop('rock'), 40, 22); s.put(prop('rock'), 54, 27); s.put(prop('birch'), 206, 46); x, m = val(man, f), val(brow, f); y = Y + val(down, f)
        if f >= 46: furrow(s, 12, val(brow, min(f, T)) - 22, Y)
        # the pine: struck, it rocks; it creaks over in two jerks; it goes, lands, bobs in the water
        sway = path([(T, (0,)), (T + 2, (7,), out), (T + 6, (-3,), both), (T + 10, (3,), both), (T + 14, (0,), both), (T + 18, (0,)), (T + 21, (6,), out), (F - 6, (6,)), (F - 3, (12,), out), (F, (13,)), (D, (90,), lambda t: t ** 2.4)], f)[0]
        if f >= F: s.put(STUB, P, Y - 1)
        bob = {0: 2, 1: 3, 2: 3, 3: 1, 4: -1, 5: -2, 6: -2, 7: -1, 8: 0, 9: 1, 10: 1}.get(f - D, 1 if D + 34 <= f < D + 62 and (f // 5) % 2 else 0)
        if f < D: c = tipped(round(sway)) if f >= T else PINE; k = seg(f, F, D); s.put(c, P + 11 * k, Y - 1 - 3 * k, z=-1, shadow=f < F)
        else: s.put(LOG, P + 11, Y - 4 + bob, z=-1, shadow=False)
        if f >= D:                                     # the water it threw up, then what still runs out along the boughs
            for dy, z, row in ((-13, -20, ((132, 11, 1), (143, 15, 0), (155, 13, 1), (167, 9, 2))), (13, 20, ((131, 9, 2), (142, 12, 0), (154, 14, 1), (166, 8, 2)))):
                L = [(X, h * math.sin(math.pi * min(1, .12 + seg(f, D + w, D + 15 + w) * .88)) ** .8, f - D, 0) for X, h, w in row if D + w <= f < D + 15 + w]
                if L: s.put(dust([l for l in L if l[1] >= 3]).recolour({'s': 'W', 'u': 'y', 'w': 'b'}), 0, Y + dy, z=z, shadow=False)
            for i, (X, dy) in enumerate(((132, 16), (147, 14), (160, 11), (137, -20), (154, -16))):
                g = ((f - D) // 6 + i * 2) % 5
                if g < 4: s.flat(Cell({(a, 0): 'y' for a in range(-1 - g * 2, 2 + g * 2) if abs(a) >= g}), X, Y + dy + (g if dy > 0 else -g))
        # the man
        if f < T - 11: c = player('idle', 'left', f // 20)
        elif f < T + 4: c = player('roll', 'left', (f - T + 11) * 9 // 15)
        elif f < D + 12: c = player('idle', 'right', f // 20)
        elif f < D + 64: c = player('walk', 'right', (f - D) // 3)
        else: c = player('idle', 'right' if f < D + 70 else 'left', 0)
        s.put(c, x, y + (bob if 130 < x < 180 else 0), shadow=not 128 < x < 176, z=0 if y > Y else 6)
        # the ram
        if f < 6: p = LOW
        elif f < 24: p = walk(f - 6, LOW, True, 6)
        elif f < 44: p = path([(24, LOW), (26, WAIT), (28, PAW, into), (30, WAIT), (33, PAW, into), (35, LOW), (39, REAR, out), (42, REAR), (44, GATHER, into)], f)
        elif f < T: p = RUN[(f - 44) // 2 % 4]
        elif f < T + 6: p = CLASH
        elif f < T + 16: p = path([(T + 6, CLASH), (T + 11, REAR, out), (T + 16, LOW, into)], f)
        elif f < F - 12: p = dict(LOW); a = (f - T - 16) / 3; p['turn'] = 20 + 9 * math.sin(a); p['head'] = (27 + 1.5 * math.sin(a), -14)
        elif f < F: p = walk(f - F + 12, STAND, True, 6)
        elif f < D + 40: p = path([(F, STAND), (F + 4, dict(WAIT, fn=STAND['fn'], ff=STAND['ff']), out), (D, dict(WAIT, fn=STAND['fn'], ff=STAND['ff'])), (D + 8, STAND), (D + 40, STAND)], f)
        elif f < D + 62: p = walk(f - D - 40, STAND, False, 8)
        else: p = path([(D + 62, STAND), (D + 70, WAIT, out), (N, WAIT)], f)
        at(s, p, m, 0, left=False)
        trail.draw(s, f)
        if T <= f < T + 8: s.put(crack((f - T) // 2, .9), P - 6, Y, lift=14, z=9, shadow=False)
        sp.draw(s, f)
    s.save(__file__, 'turned', every=17)
if __name__ == '__main__':
    for n in sys.argv[1:] or ('idle', 'special', 'turned'): globals()[n]()
