# scene.py: idle, special, turned
import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from stage import *
M = cells(__file__)
from blood import *
STAR = [art('....W..../W...W...W/.WW.W.WW./..WWWWW../WWWWWWWWW/..WWWWW../.WW.W.WW./W...W...W/....W....', None, 4, True),
        art('.....W...../.W...W...W./.WW.....WW./..W.....W../.........../WWW.....WWW/.........../..W.....W../.WW.....WW./.W...W...W./.....W.....', None, 5, True)]
DUST = [art('.uu.../uuuu../uuuuuu'), art('..uu..../.uuuu.uu/uuuu..uu'), art('.uu/uuu/uu.', raw=True)]
PLUME = [art('bb.../.bbbn/..nn.'), art('..b/.bb/bbn/bn.'), art('.bbbb/bbnn.'), art('b../bb./nbb/.nb')]
_sh = {}
def _finger(x0, y0, x1, y1, w): n = math.hypot(x1 - x0, y1 - y0); u, v = -(y1 - y0) / n * w, (x1 - x0) / n * w; return [(x0 + u, y0 + v), (x1 + u, y1 + v), (x1 - u, y1 - v), (x0 - u, y0 - v)]
_wing = [[(1, -5.6), (6, -8.2), (12, -9.4), (18, -7.8), (22, -4), (22.6, .4), (20, 4.4), (15.6, 5.4), (12.6, 2.6), (9, 1.6), (4, 3.4), (1, 5)],
         _finger(18, -3.4, 26.4, -.2, 2.1), _finger(17, -1, 23, 7.4, 2.1), _finger(14.6, 0, 16.4, 10, 2.1)]
FLY = _wing + [[(-x, y) for x, y in q] for q in _wing] + [[(-2.6, -6), (2.6, -6), (2.4, 5), (5.4, 13.4), (0, 14.6), (-5.4, 13.4), (-2.4, 5)],
       [(-2.4, -5), (-3, -10), (-1.8, -13), (0, -16), (1.8, -13), (3, -10), (2.4, -5)]]   # head up: broad bowed wings, 3 blunt fingers
def _in(q, X, Y):
    r = False
    for (x0, y0), (x1, y1) in zip(q, q[1:] + q[:1]):
        if (y0 > Y) != (y1 > Y) and X < (x1 - x0) * (Y - y0) / (y1 - y0) + x0: r = not r
    return r
def shadow(a, k=.72):          # a bird's shadow flying towards a degrees, k its size; squashed, for it lies on the ground
    a = round(a / 15) * 15 % 360; k = round(k, 2)
    if (a, k) not in _sh:
        t = math.radians(a + 90); ca, sa = math.cos(t), math.sin(t); px = {}
        for y in range(-34, 35):
            for x in range(-34, 35):
                n = 0
                for i in (-.33, 0, .33):
                    for j in (-.33, 0, .33):
                        X, Z = (x + i) / k, (y + j) / (k * .85); u, w = X * ca + Z * sa, -X * sa + Z * ca; n += any(_in(q, u, w) for q in FLY)
                if n >= 5: px[x, y] = 'n'
        near = lambda q: sum((q[0] + i, q[1] + j) in px for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        add = [(x, y) for x in range(-34, 35) for y in range(-34, 35) if (x, y) not in px and near((x, y)) >= 3]; cut = [q for q in px if near(q) < 2]
        for q in add: px[q] = 'n'
        for q in cut: px.pop(q)
        _sh[a, k] = Cell(px)
    return _sh[a, k]
class Fx:
    def __init__(s): s.ev = []
    def drops(s, f, x, y, z, vs):
        spray(s.ev, f, x, y, z, vs)
    def plumes(s, f, x, y, z, n, k=1):
        for i in range(n): s.ev.append(('plume', f + i % 2, x, y, z, k * (-2.4 + 4.8 * ((i * 5) % n) / max(1, n - 1)), (0, -1.1, .9, -.4, 1.5, .2)[i % 6], 2.2 + (i * 7 % 4) * .5, i))
    def add(s, kind, f, *a): s.ev.append((kind, f) + a)
    def draw(s, S, f):
        for e in s.ev:
            k, t = e[0], f - e[1]
            if t < 0: continue
            if k == 'drop': draw_drop(S, e, t)
            elif k == 'plume':       # up fast, then it sails down from side to side
                _, _, x, y, z, vx, vy, vz, n = e; vx *= (1, .55, 1.2, .8, .4)[n % 5]; d = 1 - .84 ** t; h = z + vz * 6 * d - .55 * max(0, t - 5)
                X = x + vx * 6 * d + (math.sin(t * .35 + n) * 2.5 if t > 5 else 0); c = PLUME[(n + (t // 5 if h > 0 else 0)) % 4]
                if h > 0: S.put(c, X, y + vy * 6, lift=h, shadow=False)
                elif t < 110: S.flat(c, X, y + vy * 6)
            elif k == 'leaf' and t < 90:
                _, _, x, y, z, vx, vz, n = e; h = z + vz * min(t, 6) - .9 * max(0, t - 4); d = 6 * (1 - .85 ** t)
                if h > 0: S.put(LEAF[(n + t // 4) % 4], x + vx * d + math.sin(t * .4 + n) * 1.5, y, lift=h, shadow=False, z=9)
                elif n % 2 < 1 or n % 3: S.flat(LEAF[n % 4], x + vx * 6, y)
            elif k == 'star' and t < 5: S.put(STAR[t > 1], e[2], e[3], lift=e[4], shadow=False, z=40)
            elif k == 'dust' and t < 9: S.put(DUST[min(2, t // 3)], e[2] + e[4] * (1 - .8 ** t) * 5, e[3], lift=t // 3, shadow=False, z=2)
            elif k == 'pool': S.flat(pool(t, e[4]), e[2], e[3])
def hearts(S, x, y, n, f=-9):          # the life of a body, over its head; f frames since it was hurt
    for i in range(3):
        k = 'full' if n >= i + 1 else 'half' if n > i else 'empty'
        for q in ('empty', k): S.over(heart(q), x - 11 + 11 * i, y + (1 if 0 <= f < 6 and (f + i) % 2 else 0))
def out3(t): t = max(0, min(1, t)); return 1 - (1 - t) ** 3
def io(t): t = max(0, min(1, t)); return t * t * (3 - 2 * t)
def turn(cell, k):
    cy = -8; px = {(x, y - cy): c for (x, y), c in cell.px.items()}
    for _ in range(k % 4): px = {(-y, x): c for (x, y), c in px.items()}
    return Cell({(x, y + cy): c for (x, y), c in px.items()})
RING, SQ = 31, .56
def back(f, f0): return io((f - f0) / 7) - io((f - f0 - 27) / 10)       # 1 while one stoops: the others draw off
def place(f, x, y, R, b): r = math.radians(f * 5 + b * 120); return x + R * math.cos(r), y + SQ * R * math.sin(r)
def ring(S, f, x, y, R, birds, k=.72):          # the wheel: birds are the places on it still taken
    for b in birds: S.flat(shadow(math.degrees(math.atan2(SQ * math.cos(math.radians(f * 5 + b * 120)), -math.sin(math.radians(f * 5 + b * 120)))), k), *place(f, x, y, R, b))
def stooping(S, f0, f, x, y, frm):     # the tell, 15 frames: one shadow leaves the wheel, stands, grows; then 6 down
    t = f - f0
    if 0 <= t < 21:
        u = io(t / 6); S.flat(shadow(90, .72 + .52 * max(0, t - 5) / 15), frm[0] + (x - frm[0]) * u, frm[1] + (y - frm[1]) * u)
    if 15 <= t < 21: S.put(M['stoop1' if t < 16 else 'stoop2'], x, y, lift=(6 - (t - 14)) * 26, shadow=False, z=3)
    return t >= 21
def man(S, p): S.put(player(*p[:3]), p[3], p[4]); p[0] in ('swing', 'chop') and p[2] in (1, 2) and S.put(slash(p[1], p[2]), p[3], p[4], z=1, shadow=False)
def cut_(m, d, x, y, act='swing', wind=6):
    b = -1 if d == 'left' else 1
    m += [(act, d, 0, x - 2 * b, y)] * wind + [(act, d, 1, x + 3 * b, y)] + [(act, d, 2, x + 5 * b, y)] * 3 + [(act, d, 3, x + 4 * b, y)] * 5
def go(m, n, act, d, x0, x1, y0, y1=None, rate=2, e=None):
    y1 = y0 if y1 is None else y1
    for k in range(n): u = (k + 1) / n; u = e(u) if e else u; m.append((act, d, k // rate, x0 + (x1 - x0) * u, y0 + (y1 - y0) * u))
def idle():
    s = Scene(176, 112)
    for f in range(90):
        s.frame(); br = f // 15 % 2; s.put(M['tree'], 58, 96)
        s.put(M['front4' if f in range(40, 44) else 'front3' if 52 < f < 80 else 'front2' if br else 'front1'], 40, 96, lift=33, shadow=False, z=2)
        s.put(M['side3' if 20 < f < 46 else 'side2' if not br else 'side1'], 86, 96, lift=43, shadow=False, z=2)
        hop = [h for h in (30, 60, 86) if 0 <= f - h < 4]; x = (116, 121, 111, 116)[sum(f >= h + 2 for h in (30, 60, 86))]
        s.put(M['hop1' if hop else 'side3' if 38 < f < 56 else 'side2' if br else 'side1'], x, 100, lift=(2, 4, 3, 0)[f - hop[0]] if hop else 0, flip=62 <= f < 88)
        s.put(player('idle', 'down', f // 16), 152, 100)
    s.save(__file__, 'idle')
TEAR = ('tear1', 'tear1', 'tear2', 'tear2', 'tear3', 'tear3', 'tear3', 'tear3')
def carcass(t):       # the herd beast on its back; its flank is opened wider while they eat
    c = turn(mob('grazer', 1), 2); r = [(-3, -8), (-2, -8), (-2, -7), (-1, -7), (-1, -6), (0, -9), (1, -9), (1, -8), (2, -8), (2, -7)]
    if t > 10: r += [(x, y) for x in range(-3, 4) for y in (-8, -7, -6)]
    if t > 24: r += [(x, y) for x in range(-5, 5) for y in (-9, -8, -7, -6, -5)]
    w = {(x, -5) for x in range(-4, 4)} if t > 24 else set()
    return Cell({q: 'k' if e == 'k' else 'w' if q in w else 'r' if q in r else e for q, e in c.px.items()})
def special():
    W, H, Y = 224, 122, 92; s = Scene(W, H); m = []; fx = Fx(); gx0 = 156
    go(m, 22, 'walk', 'right', 36, 52, Y, rate=4); go(m, 10, 'idle', 'up', 52, 52, Y, rate=9); go(m, 10, 'idle', 'down', 52, 52, Y, rate=9)
    A = 30; hitA = A + 21                                  # the first stoop, at him: he rolls out from under it
    del m[A + 15:]; go(m, 14, 'roll', 'right', 52, 98, Y, rate=1, e=lambda t: 1 - (1 - t) ** 1.6); m[-14:] = [q[:2] + (min(8, k * 9 // 13),) + q[3:] for k, q in enumerate(m[-14:])]
    go(m, 14, 'idle', 'left', 98, 98, Y, rate=9); go(m, 12, 'run', 'right', 98, 124, Y)
    h = []
    for r in range(2): h.append(len(m) + 7); cut_(m, 'right', 124, Y, 'chop' if r else 'swing')
    go(m, 200, 'idle', 'right', 127, 127, Y, rate=16)
    B = h[1] + 58; hitB = B + 21; N = hitB + 58; del m[hitB + 26:]; go(m, 40, 'walk', 'left', 127, 98, Y, rate=4)
    for i, t in enumerate(h): fx.add('star', t, gx0 - 3, Y, 9); fx.drops(t, gx0, Y + 1, 9, [(2.6, .3, 2.2), (1.3, .8, 3), (3.4, -.1, 1.7), (1.9, -.4, 3.3), (.8, 1.2, 2.1)][:4 + i])
    for k in (0, 1): fx.add('dust', hitA, 52, Y + 2, 3 * (2 * k - 1))
    fx.plumes(hitA, 52, Y, 14, 4)
    gx = lambda f: gx0 + (6 * out3((f - h[0]) / 6) if f < h[1] else 6 + 16 * out3((f - h[1]) / 12)) if f >= h[0] else gx0
    GX = gx(999); fx.add('star', hitB, GX, Y, 8); fx.plumes(hitB, GX, Y, 16, 4); fx.drops(hitB, GX, Y + 1, 10, [(1.8, .5, 2.6), (-1.6, .8, 3), (2.9, .9, 1.8), (-3, .2, 2), (.5, 1.4, 2.6), (-2.2, 1.3, 1.6)]); fx.add('pool', hitB + 6, GX, Y + 3, 24)
    for k in range(5): fx.drops(h[1] + 12 + 9 * k, GX + (4, -4, 0, 5, -3)[k], Y + 2, 5, [(0, .3, .4)])
    rx = lambda f: (lambda t: m[max(0, min(len(m), t))][3])(max(0, f - 7))
    slide = h[1] + 24                                       # held first: he is free of it, it goes over
    for f in range(N):
        s.frame(); p = m[f]; fx.draw(s, f); man(s, p)
        x = rx(min(f, slide)); u = io((f - slide) / 24); cx = x + (GX - x) * u; R = RING + 44 * (back(f, A) + back(f, B))
        birds = [0, 1, 2] if f < A or f > hitA + 34 else [1, 2]
        if f >= B: birds = [1, 2] if f < hitB + 14 else [1] if f < hitB + 24 else []
        ring(s, f, cx, Y - 2, R, birds)
        stooping(s, A, f, 52, Y, place(A, rx(A), Y - 2, RING, 0)); stooping(s, B, f, GX, Y, place(B, GX, Y - 2, RING, 0))
        t = f - hitA                                        # it hits the ground, sits in its own dust, beats itself up again
        if 0 <= t < 34:
            if t < 7: s.put(M['land1'], 52, Y, z=1)
            elif t < 15: s.put(M['side2'], 52, Y, z=1)
            else: k = t - 15; s.put(M['flap' if k // 3 % 2 else 'land1'], 52 - k * .8, Y, lift=k * k * .42, z=1)
        if f < h[0]: s.put(mob('grazer', f // 6 if f % 60 < 26 else 1), gx0, Y)
        elif f < hitB:
            c = mob('grazer', 1); fl = [t for t in h if 0 <= f - t < 2]
            if fl: c = c.recolour({q: 'W' for q in 'nbyuo'})
            else: c = Cell({**c.px, **{q: 'r' for q in ((-3, -8), (-2, -8), (-2, -7), (-1, -7), (-1, -6), (0, -9), (1, -9), (1, -8), (0, -8), (-2, -6), (-2, -5)) if f > h[1] or q[0] < 0}})
            j = max(0, 8 - (f - h[1] - 5) ** 2 * .3) if 0 <= f - h[1] < 12 else 0
            s.put(c, gx(f), Y, lift=j + (1 if f > h[1] + 14 and f // 8 % 2 else 0))
        else:
            t = f - hitB; c = carcass(t); s.put(c, GX, Y + min(3, t), z=9 if t >= 8 else 0, shadow=False)
            if t < 8: s.put(M['land1'], GX - 4, Y, lift=6, z=2)
            else: s.put(M[TEAR[(t - 8) // 3 % 8]], GX - 21 - 6 * out3((t - 8) / 8), Y + 1, z=2)
            for t0, dx, fl in ((14, 27, True), (24, -1, False)):   # the other two drop in to eat
                t = f - hitB - t0
                if 0 <= t < 8: s.put(M['land1'], GX + dx, Y + (1 if fl else -17), lift=(7 - t) * 10, flip=fl, z=-9 if not fl else 3)
                elif t >= 8 and fl: s.put(M[TEAR[(t // 3 + 5) % 8]], GX + dx, Y + 1, flip=True, z=3)
                elif t >= 8: s.put(M['front3' if t // 12 % 2 else 'front1'], GX + dx, Y - 15)
        hearts(s, p[3], Y - 26, 2); g = 3 if f < h[0] else 2 if f < h[1] else 1 if f < hitB else 0
        t = [f - q for q in (*h, hitB) if f >= q]; s_ = t[-1] if t else -9
        if f < hitB + 14: hearts(s, gx(f), Y - (21 if f < hitB else 42), g, s_)
    s.save(__file__, 'special')
def bush(w, h):       # cut out of the crown of the game's dark tree, flat below
    c = cut(736, 864, 32, 30); px = {(x, y + 29 - h): e for (x, y), e in c.px.items()}; m = {}
    for (x, y), e in px.items():
        n = (abs(x) / (w / 2)) ** 3 + max(0, (y + h * .45) / (h * .45)) ** 5
        if y <= 0 and n <= 1.15: m[x, y] = e
    out = {(x, y): e for (x, y), e in m.items() if e != 'k' or all(q in m for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))}
    return Cell(ink(out))
LEAF = [art('gg./ggn/.nn'), art('.gg/ggn/nn.'), art('g./gg/gn/.n'), art('gggg/.nn.')]
def shaded(cell, x, y, sh, up):      # a shadow slides over the crown too, higher up the picture than on the ground
    return Cell({(a, b): NIGHT[e] if b < -up * .5 and any((x + a - sx, y + b + up - sy) in c.px for c, sx, sy in sh) else e for (a, b), e in cell.px.items()})
def turned():      # the wheel points at whoever is dying, also at one who hides
    W, H, Y = 224, 126, 96; s = Scene(W, H); m = []; fx = Fx(); CX, FY = 162, 94; BX, BY = 160, 103
    go(m, 14, 'idle', 'right', 34, 34, Y, rate=16); go(m, 12, 'idle', 'up', 34, 34, Y, rate=16); go(m, 8, 'idle', 'right', 34, 34, Y, rate=16)
    go(m, 40, 'walk', 'right', 34, 126, Y, rate=4); go(m, 10, 'idle', 'right', 126, 126, Y, rate=16)
    chop = len(m) + 7; cut_(m, 'right', 127, Y); go(m, 16, 'idle', 'right', 131, 131, Y, rate=16)
    up = len(m) - 4; hit = len(m) + 15 + 7; go(m, 15, 'idle', 'right', 131, 131, Y, rate=16); cut_(m, 'right', 133, Y, 'chop')
    go(m, 6, 'idle', 'right', 136, 136, Y, rate=16); back0 = len(m); go(m, 28, 'walk', 'left', 136, 92, Y, rate=4); go(m, 200, 'idle', 'right', 92, 92, Y, rate=16)
    B = back0 + 6; hitB = B + 21; N = hitB + 54; FX = 162; LX = FX + 8
    for k in range(9): fx.add('leaf', chop + k % 2, BX + (-1, 1)[k % 2] * (7 + k % 4 * 2), BY + k % 3 * 2, 12 + k * 5 % 9, (-1, 1)[k % 2] * (1 + k * 7 % 5 * .5), 1 + k * 3 % 4 * .4, k)
    fx.drops(hit, FX + 13, FY + 1, 8, [(2.6, .3, 2.2), (1.3, .8, 3), (3.4, -.1, 1.7), (1.9, -.4, 3.3), (.8, 1.2, 2.1), (2.9, .9, 2.6)]); fx.add('star', hit, FX - 3, FY, 13)
    fx.add('pool', hit + 14, LX, FY + 3, 26); fx.plumes(hitB, LX, FY, 16, 4); fx.add('dust', hitB, LX, FY + 4, -3); fx.add('dust', hitB, LX, FY + 4, 3)
    TREES = [(prop('pine'), 145, 72, 40), (prop('dark'), 178, 73, 34)]; SIDE = [(bush(24, 17), 204, 84)]; B0 = bush(32, 27)
    def half(keep, dx=0): return Cell(ink({q: e for q, e in B0.px.items() if e != 'k' and keep(q)}))
    low = half(lambda q: q[1] > -5 - (0, 2, 3, 1, 0, 2, 0)[(q[0] + 21) // 3 % 7]); hi = half(lambda q: q[1] <= -10 + q[0] * .3); lo = half(lambda q: q[1] > -10 + q[0] * .3)
    TRAIL = [(108, 111), (117, 107), (126, 109), (134, 105), (142, 108), (148, 105)]
    for f in range(N):
        s.frame(); p = m[f]
        for i, (x, y) in enumerate(TRAIL): s.flat(FLECK[i % 4], x, y)
        fx.draw(s, f); R = 46 + 34 * back(f, B); birds = [0, 1, 2] if f < B else [1, 2] if f < hitB + 12 else [1] if f < hitB + 22 else []
        if birds: ring(s, f, CX, Y - 4, R, birds)
        stooping(s, B, f, LX, FY, place(B, CX, Y - 4, 46, 0))
        sh = [(c, x, y) for c, x, y in s.now['flat'] if c in _sh.values()]
        for c, x, y, u in TREES: s.put(shaded(c, x, y, sh, u), x, y)
        for c, x, y in SIDE: s.put(shaded(c, x, y, sh, 8), x, y)
        man(s, p); t = f - chop                      # the bush over him: whole, struck, cut down to its foot
        if t < 0: s.put(shaded(B0, BX, BY, sh, 10), BX + (1 if f % 60 in (24, 25, 28, 29) else 0), BY)
        elif t < 5: s.put(lo, BX, BY); s.put(hi, BX + 2 + 3 * t, BY, lift=3 - t * t * .5, shadow=False, z=1)
        else: s.put(low, BX, BY)
        if f < hit:
            n = 'man_sit' if f < up + 4 else 'man_knee' if f < up + 11 else 'man_up'; c = M[n]
            s.put(c, FX + (0 if f < up + 11 else -1), FY + (f // 16 % 2 if n == 'man_sit' and f < chop else 0), flip=True)
        else:
            t = f - hit; c = M['man_hurt']
            if t < 2: s.put(c.recolour({q: 'W' for q in 'nwrugospbiyeW'}), FX + 1, FY, flip=True)
            elif t < 10: s.put(c, FX + 1 + 6 * out3((t - 2) / 8), FY, flip=True)
            else: s.put(M['man_dead'], LX, FY + 1, lift=(5, 2, 0, 1)[t - 10] if t < 14 else 0, z=8 if f >= hitB + 8 else 0)
        if f >= hitB:
            t = f - hitB
            if t < 8: s.put(M['land1'], LX - 2, FY, lift=6, z=2)
            else: s.put(M[TEAR[(t - 8) // 3 % 8]], LX - 21 - 6 * out3((t - 8) / 8), FY + 2, z=2)
            for t0, dx, fl in ((14, 27, True), (24, -1, False)):
                t = f - hitB - t0
                if 0 <= t < 8: s.put(M['land1'], LX + dx, FY + (2 if fl else -14), lift=(7 - t) * 10, flip=fl, z=-4 if not fl else 3)
                elif t >= 8 and fl: s.put(M[TEAR[(t // 3 + 5) % 8]], LX + dx, FY + 2, flip=True, z=3)
                elif t >= 8: s.put(M['front3' if t // 12 % 2 else 'front1'], LX + dx, FY - 12)
        hearts(s, p[3], p[4] - 26, 3)
        if chop + 5 <= f < hit + 12: hearts(s, FX + 4, FY - 38, .5 if f < hit else 0, f - hit)
    s.save(__file__, 'turned')
if __name__ == '__main__':
    for n in sys.argv[1:] or ('idle', 'special', 'turned'): globals()[n]()
