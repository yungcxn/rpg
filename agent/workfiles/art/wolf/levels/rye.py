# rye.py: the Rye Wolf. level 2 his coat dried to ripe, golden blades with bent, heavy tips; level 3 burnt black, a few long yellow blades left on him, each ends in a black hook, and a wave
# runs through them from tail to nape, off his arms and into the ground, where the rye stands up for him. a blade is a drawn stroke between points in 3d, the rye is drawn stalks
from scene import *
from beast import Form
import numpy as np
FORM = {2: Form(1, m=-.3, coat=1, claw=2), 3: Form(1, m=-.1, coat=1, claw=3)}
N = 12                                               # the wave's places from the tail (1) to the hands (N); 0: none
def crest(u, n):                                     # how a blade at u (0 tail, 1 hands) stands while the wave is at n: lies down before it, up in it, sinks after
    if not n: return 0
    d = u - (n - 1.5) / (N - 2); return -.5 if .06 < d <= .2 else 1 if -.07 < d <= .06 else .5 if -.2 < d <= -.07 else 0
def unit(v): v = V(*v); return v / (np.linalg.norm(v) + 1e-6)
def stroke(px, S, dep, keep, at, d, e, L, w, burnt, hot, lv, B=.32):    # one blade: root at a point, along d, its end bent to e. whole px shifts only, so its shape never shimmers
    q = V(*at); a, b, near = S(q * V(1, beast.Q, 1)); a, b = round(a), round(b); c = q + d * L * .7; t2 = q + d * L * .84 + e * L * B; pts = []
    f = lambda v: S(v * V(1, beast.Q, 1)); o = f(q); m, z = f(c), f(t2); n = 40
    for i in range(n + 1):
        t = i / n; k = [(1 - t) ** 2 * o[j] + 2 * t * (1 - t) * m[j] + t * t * z[j] for j in range(3)]; pts.append((k[0] - o[0], k[1] - o[1], k[2], t))
    way = sum(math.dist(p[:2], r[:2]) for p, r in zip(pts, pts[1:])); own = {}
    if way < 5.5: return
    R = range(-math.ceil(L) - 3, math.ceil(L) + 4)
    for x in R:
        for y in R:
            j = min(range(n + 1), key=lambda i: (pts[i][0] - x) ** 2 + (pts[i][1] - y) ** 2); p = pts[j]; t = p[3]; r = w * (1 if t < .6 else max(.4, 1 - (t - .6) * 1.5) if lv < 3 else min(1, .62 + t * 1.6) if t < burnt + .12 else max(.5, 1.12 - (t - burnt - .12) / (.88 - burnt) * .62)); g = math.hypot(p[0] - x, p[1] - y)
            if g > r: continue
            u = pts[min(n, j + 1)], pts[max(0, j - 1)]; ax, ay = u[0][0] - u[1][0], u[0][1] - u[1][1]; h = math.hypot(ax, ay) or 1; nx, ny = -ay / h, ax / h; nx, ny = (nx, ny) if ny < 0 or ny == 0 and nx < 0 else (-nx, -ny); up = (x - p[0]) * nx + (y - p[1]) * ny
            own[a + x, b + y] = (('k' if t > burnt + .06 else 'u' if t > burnt - .05 else 'o' if up < -.35 and not hot else 's') if lv > 2 else 's' if up > -.3 or hot else 'o', p[2])
    ok = lambda q, z: q not in keep and px.get(q) != 'W' and dep.get(q, -99) < z + 2.2 and q[1] <= 0
    for q, (c, z) in own.items():
        for u, v in beast.N4 if c != 'k' else ():
            r = (q[0] + u, q[1] + v)
            if r not in own and ok(r, z): px[r] = 'k'
    for q, (c, z) in own.items():
        if ok(q, z): px[q] = c
def headset(F, S, P, lv, i, view):
    h = F.head; hx, hy, _ = S(h.c); jaw = 2 if P.jaw > .4 else 1 if P.jaw > .15 or (P.jaw == 0 and i % 8 in (5, 6)) else 0; H = beast.headpx(view, jaw, round(P.pitch / 15) * 15, lv, P.st); m = -1 if view == 'side' and F_left(S) else 1
    ox, oy = math.floor(hx + .5), math.floor(hy - 1 + .5); return {(ox + x * m, oy + y) for x, y in H}
def F_left(S): return S(V(0, 1, 0))[0] < S(V(0, 0, 0))[0]
def paint(px, F, S, dep, lv, i, P, view):
    n = P.st[0] if P.st else 0; T, D = F.T, F.D; m = max(0, P.mane - 1) * .8; b = beast.BREATH[i % 8] * .9; keep = headset(F, S, P, lv, i, view); sick = lv > 2; back = V(1, 1 / beast.Q, 1)
    rs, ls, re, le = (q * back for q in (F.rs, F.ls, F.re, F.le)); tl = F.tail * back; Lb = []        # root, lie, up, bend, length, width, burnt from, place of the wave
    if sick:
        W = 1.35; BR = .6
        if view == 'back':
            for x, y, z, u, l in ((-4.2, -4.0, 17.2, .55, 11), (4.4, -4.0, 18.0, .52, 12)): Lb.append((T((x, y, z + b)), D((x * .04, -.75, -1)), D((0, -1, .5)), (x * .1, -.8, -.8), l, W, BR, u))
        else:
            for y, z, u, l in ((2.4, 23.4, .68, 16), (-2.8, 20.4, .52, 17), (-7.0, 16.0, .36, 15)): Lb.append((T((0, y, z - .6 + b)), D((0, -1, .4)), D((0, -.4, 1)), (0, -.45, -1), l, W, BR, u, .4))
        for s in (-1, 1):
            sh, el = (rs, re) if s < 0 else (ls, le)
            if view != 'side': Lb.append((T((s * 3.4, -.6, 20.6 + b)), D((s * 1, -.3, .78)), D((s * .5, -.3, 1)), (s * .4, -.1, -1), 13 - (s > 0), 1.7, .52, .76, .75))
            else: Lb.append((sh + V(s * .8, .4, 2.0), (s * .6, -.95, -.5), (s, -.4, .8), (s * .1, -.5, -1), 12, W, BR, .8))
            Lb.append((sh * .45 + el * .55 + V(s * 1.4, 0, .6), (s * .7, -.9, -.8), (s, -.4, .4), (0, -.3, -1), 11.5 + (s > 0), W, BR - .04, .9))
            if view != 'back': Lb.append((F.hip + V(s * 3.8, .6, 1.4), (s * .45, -1, -.35), (s * .7, -.5, .7), (0, -.5, -1), 12 + (s < 0), W, BR, .24))
    else:
        W = 1.3
        if view == 'back':
            for x, y, z, u, l in ((-3.8, 1.0, 21.0, .62, 10), (3.4, .6, 21.4, .6, 9), (0, -.6, 21.0, .55, 11), (-2.4, -4.0, 17.4, .4, 10), (2.8, -3.6, 17.8, .4, 11)): Lb.append((T((x, y, z + b)), D((x * .09, -.7, -1)), D((0, -1, .5)), (x * .12, -.5, -1), l, W, 2, u))
        else:
            for y, z, u, l in ((2.4, 22.6, .66, 11), (-2.0, 20.4, .5, 11), (-6.4, 16.6, .34, 10)): Lb.append((T((0, y, z - .8 + b)), D((0, -1, .12)), D((0, -.5, 1)), (0, -.8, -1), l, W, 2, u))
        for s in (-1, 1):
            sh, el = (rs, re) if s < 0 else (ls, le)
            Lb += [(sh + V(s * .4, .2, 1.4), (s * 1, -.8, -.45), (s, -.4, .8), (s * .5, -.2, -1), 9.5, W, 2, .8), (sh * .5 + el * .5 + V(s * 1.4, 0, .6), (s * .6, -.9, -.9), (s, -.4, .4), (0, -.2, -1), 8 + (s > 0), W, 2, .9), (F.hip + V(s * 3.6, .4, 2.2), (s * .7, -1, -.55), (s * .7, -.5, .7), (0, -.2, -1), 9 - s, W, 2, .24)]
            if view != 'back': Lb.append((T((s * 3.2, -2.4 + s, 18.6 + b)), D((s * .5, -1, -.4)), (s, 0, 1), (0, -.4, -1), 9, W, 2, .5))
        if view == 'side': Lb.append((F.hip + V(0, -3.4, 2.4), (.2, -1, -.9), (.2, -1, .6), (0, 0, -1), 9, W, 2, .06))
    out = []
    for at, lie, up, bend, L, w, burnt, u, *B in Lb:
        a = (crest(u, n) if sick else 0) + m; k = max(0, min(1, a)) * .52; d = unit(unit(lie) * (1 - k) + unit(up) * k + (V(0, 0, a * .6) if a < 0 else 0)); e = unit(V(*bend) - (V(0, 0, n * .35) if not sick else 0)); out.append((S(V(*at) + d * L * .3)[2], at, d, e, L, w, burnt, sick and crest(u, n) == 1, *B))
    for z, at, d, e, L, w, burnt, hot, *B in sorted(out, key=lambda q: q[0]): stroke(px, S, dep, keep, at, d, e, L, w, burnt, hot, lv, *B)
def place(name, p):                                  # u of the wave for a px of his hide
    return {'tail': .08, 'tailtip': .0, 'haunch': .26, 'arm': .84, 'fore': .95}.get(name) if name in ('tail', 'tailtip', 'haunch', 'arm', 'fore') else .36 + (p[1] + 7) / 11 * .4 if name in ('body', 'mane') else None
def colour(lv, st, i, facing, own, name, v, p, x, y):
    c = own(); n = st[0] if st else 0
    if lv == 2:
        if name in ('tail', 'tailtip') and facing == 'down': return 'u' if v > .5 else 'w'      # seen from behind it hangs between his legs: dark
        if name in ('body', 'mane', 'arm', 'haunch', 'tail', 'tailtip'): return 'o' if v > .42 else 'u' if v > .12 else 'w'
        if name == 'fore': return 'u' if v > .3 else 'w'
        return 'w' if c in 'bn' else c
    u = place(name, p); hot = u is not None and crest(u, n) == 1
    if hot: return 'u' if v > .3 else 'w'
    return 'w' if v > (.55 if name in ('body', 'mane', 'arm', 'haunch', 'tail') else .42) else 'k'
def head(px, view, jaw, lv, st):
    t = dict(E='u', D='w', P='o', Q='u', i='s') if lv == 2 else dict(E='w', D='k', P='w', Q='k', i='u'); return {q: t.get(c, c) for q, c in px.items()}
# ---- what comes off him and what stands up for him: every part has step() -> alive and draw(sc)
def add(c, *parts):
    if not hasattr(c, 'rye'):
        c.rye = []
        def d(sc, t):
            for q in list(c.rye):
                if q.step(): q.draw(sc)
                else: c.rye.remove(q)
        c.each.append(d)
    for q in parts: q.c = c
    c.rye += parts
def faced(s, up):                                    # on the 20 x 14 px round his head: nothing of ours is drawn there
    me = s.c.me; F = me.F
    if F is None: return False
    x, y, _ = F.S(F.head.c); return abs(s.x - me.x - x) <= 10 and abs(s.y - up - me.y + me.lift - y) <= 7
def stalk(px, x0, h, lean, y0=0, line='k'):                   # one stalk, bent by lean (0 up, 1.5 flat): a thin stem, a long ear of two rows of grain, its beard; the ears of a tuft cover each other
    x, y, w = x0, y0, 1 if lean >= 0 else -1; H = max(3, round(h)); e = min(7, max(3, round(H * .5))); lean = abs(lean); flat = lean > .85; ear = {}
    for t in range(H):
        k = t / H; a = min(1.55, lean * (.25 + k * k)); q = (round(x), round(y)); x += math.sin(a) * w; y -= math.cos(a)
        if t < H - e: px[q] = 's' if t else 'g'
        else:
            j = t - H + e; ear[q] = 's'
            if 0 < j < e - 1: ear[(q[0], q[1] + 1) if flat else (q[0] - w, q[1])] = 'o' if j == 1 or line == 'k' and j % 2 else 's'
    for (a, b) in ear:
        for u, v in beast.N4: px[a + u, b + v] = line
    px.update(ear); q = (round(x), round(y)); px[q] = 's'; px[q[0] + (w if lean > .3 else 0), q[1] - (not flat)] = 's'
class Tuft:                                          # a few stalks that shoot up, sway, are thrown flat along way and lie there till they are grass again
    def __init__(s, x, y, h, way=1, wait=0, stay=12, n=3, wide=4, lie=26, lean=.25): s.x, s.y, s.h, s.way, s.t, s.stay, s.lie, s.lean = round(x), round(y), h, way, -wait, stay, lie, lean; s.st = [((j - (n - 1) / 2) * wide + random.uniform(-.8, .8), random.uniform(.78, 1.1), random.random() * 6, 0) for j in range(n)]
    def step(s): s.t += 1; return s.t < 4 + s.stay + 6 + s.lie
    def draw(s, sc):
        t = s.t
        if t <= 0: return
        up = (.45, .85, 1.12, 1.05)[t - 1] if t < 5 else 1; f = max(0, t - 4 - s.stay) / 6
        if f < 1:
            px = {}
            for x, k, p, _ in s.st: stalk(px, x, s.h * k * up, s.way * (s.lean * min(1, t / 5) + .14 * math.sin(t * .4 + p * .25)) * (1 - f) + s.way * 1.5 * f ** 1.6)
            sc.put(Cell(px), s.x, s.y, shadow=False)
        else: sc.flat(Cell(pressed(s.st, s.h, s.way, (t - 10 - s.stay) / s.lie)), s.x, s.y)
def pressed(st, h, way, k):                          # laid stalks: short, all one way, sand, then dull, then the grass has them again
    px = {}; c, d = ('s', 'g') if k < .5 else ('g', 'g')
    for j, (x, q, p, _) in enumerate(st):
        l = max(2, round(h * q * (1 if k < .55 else 1 - (k - .55) * 1.6)))
        for i in range(l): px[round(x) + way * i, (j * 2) % 3 - 1 + (i > l * .6)] = c if i > l * .45 else d
    return px
HUSK = (((0, 0, 's'), (1, 0, 's'), (2, -1, 's'), (3, -1, 'o'), (1, 1, 'o')), ((0, 0, 's'), (0, 1, 's'), (1, 2, 'o'), (1, 1, 's')), ((0, 0, 'o'), (1, 1, 's'), (2, 1, 's'), (3, 2, 's')))
class Husk:                                          # an empty shell of the ear: tumbles, sails, lies, is gone
    def __init__(s, x, y, up, vx=0, vy=0, vu=0, g=.03, drag=.96, rest=20, wait=0): s.x, s.y, s.up, s.vx, s.vy, s.vu, s.g, s.drag, s.rest, s.t, s.lie = x, y, up, vx, vy, vu, g, drag, rest, -wait, 0; s.p = random.random() * 6
    def step(s):
        s.t += 1
        if s.t <= 0: return True
        if s.up <= 0: s.up = 0; s.lie += 1; return s.lie < s.rest
        s.vu = max(-.75 if s.g < .1 else -9, s.vu - s.g); s.x += s.vx + (math.sin(s.t * .22 + s.p) * .45 if s.g < .1 else 0); s.y += s.vy; s.up += s.vu; s.vx *= s.drag; s.vy *= s.drag; return True
    def draw(s, sc):
        if s.t <= 0 or not s.lie and faced(s, s.up): return
        if s.lie: sc.flat(Cell({(a, b): c if s.lie < s.rest * .6 else 'g' for a, b, c in HUSK[0]}), s.x, s.y); return
        sc.put(Cell(ink({(a - 1, b): c for a, b, c in HUSK[(s.t // 4 + int(s.p)) % 3]})), s.x, s.y, lift=s.up, shadow=False, z=4)
def husks(c, x, y, up, n, way, power=2.2, spread=1.5):
    add(c, *(Husk(x, y + random.uniform(-2, 2), up + random.uniform(-3, 3), way * power * random.uniform(.5, 1.2), random.uniform(-.3, .3) * power, random.uniform(.3, 1) * spread, .14, .95, 22) for _ in range(n)))
CLAW_ = {(x - 6, y - 5): c for y, r in enumerate(('.kkk...', 'kkwkk..', 'kk.kwk.', 'k...kkk', '.....kk')) for x, c in enumerate(r) if c != '.'}
class Stuck:                                         # a black hook left in the foe: sits, comes loose, falls
    def __init__(s, foe, dx, up, way, n): s.foe, s.dx, s.up, s.way, s.n, s.t = foe, dx, up, way, n, 0; s.x = s.y = s.h = s.v = 0
    def step(s):
        s.t += 1
        if s.t <= s.n and not s.foe.hidden: s.x, s.y, s.h = s.foe.x + s.dx, s.foe.y, s.up + s.foe.lift; return True
        s.n = 0; s.v -= .22; s.h = max(0, s.h + s.v); s.x -= s.way * .5 * (s.h > 0); s.down = getattr(s, 'down', 0) + (s.h <= 0); return s.down < 16
    def draw(s, sc): None if faced(s, s.h) else sc.put(Cell({(a * s.way, b): c for (a, b), c in CLAW_.items()}), s.x, s.y + 1, lift=s.h, shadow=False, z=3)
# ---- him in play
BEAT = [n for n in range(1, N + 1) for _ in range(3)]; TURN = 72      # a place of the wave stands three frames: nothing on him blinks
START = dict(right=6, down=24, left=42, up=60)       # four of him side by side do not bow in step
FWD = dict(right=(1, 0), left=(-1, 0), down=(0, 1), up=(0, -1))
def live(me):
    c, M = me.c, me.mind; add(c); t = c.t + (TURN - START[me.dir]) if me.calm and not me.vx else 0
    if me.level == 2:
        k = c.t - M.get('step', -99); me.st = ((1, 1, 1, 2, 2, 2, 1, 1, 1)[k] if 0 <= k < 9 else 1 if me.calm and me.breath % 8 in (3, 4, 5) else 0,)
        if t and t % TURN == 20: a, b = me.at('rs'); add(c, Husk(me.x + a - 3 * me.f, me.y + 3, -b + 2))
        return
    if 'wave' in M: me.st = (M['wave'],); return
    if t:
        q = t % TURN; me.st = (BEAT[q] if q < len(BEAT) else 0,); M['w'] = 0
        if q == 14: a, b = me.at('tail'); add(c, Husk(me.x + a, me.y + 2, -b + 3, -.4 * me.f))
        return
    M['w'] = M.get('w', 0) + (0 if c.t % 3 else 2 if abs(me.vx) > 2.4 else 1); me.st = (int(M['w']) % (N + 1),)
def step(me, i, run):
    c = me.c; a, b = FWD[me.dir]; way = a or (1 if i % 2 else -1); me.mind['step'] = c.t; sick = me.level > 2; s = 1 if i % 2 else -1
    if run:
        x, y = me.at('tail'); add(c, *(Husk(me.x + x, me.y + random.uniform(-3, 2), -y + me.lift + random.uniform(-3, 4), -a * random.uniform(.6, 1.6), -b * .8, random.uniform(.2, .9), .07, .95, 16) for _ in range(1 + (i % 2) * sick)))
        if sick: add(c, Tuft(me.x - a * 25 + (0 if a else s * 13), me.y - 8 * (a != 0) + b * 8, 15, way, 0, 7, 3, 4, 26, .55), Flat(me.x + (0 if a else -s * 7), me.y + 4 * (a != 0), way))
        else: add(c, Flat(me.x - a * 6 + (0 if a else s * 6), me.y + s * 4 * (a != 0), way))
    elif i % 3 == 0:
        if sick: add(c, Tuft(me.x - a * 27 + (0 if a else s * 9), me.y - (20 if b > 0 else -14) * abs(b) - 3 * (a != 0), 13, way, 0, 10, 3, 4, 26, .4), Flat(me.x + a * 6 + (0 if a else -s * 5), me.y + 3 * (a != 0) + b * 4, way))
        else: add(c, Flat(me.x + a * 6 + (0 if a else s * 5), me.y + 3 * (a != 0) + b * 4, way))
class Flat:                                          # grass pressed the way he went; level 2 leaves no more than that
    def __init__(s, x, y, way): s.x, s.y, s.way, s.t = round(x), round(y), way, 0; s.st = [(random.uniform(-3, 3), random.uniform(.8, 1.2), 0, 0) for _ in range(3)]
    def step(s): s.t += 1; return s.t < 40
    def draw(s, sc): sc.flat(Cell(pressed(s.st, 6, s.way, s.t / 40)), s.x, s.y)
def smear(me, h, sw):                                # the claws' way. 2: white claws that dry to straw; 3: blades of rye, burnt black at the claw, bearded like an ear along the old end
    if me.level == 2: return {q: dict(W='W', y='s', b='o')[c] for q, c in sw.items() if c != 'b' or (q[0] + 2 * q[1]) % 5}
    sx, sy = me.at('rs' if h == 'r' else 'ls'); hx, hy = me.at(h + 'h'); out = {}
    for (x, y), c in sw.items():
        rim = [(a, b) for a, b in beast.N4 if (x + a, y + b) not in sw]; d = math.hypot(x - hx, y - hy); out[x, y] = 'k' if d < 8 and c == 'W' else 'u' if d < 11 and c == 'W' else 's' if c == 'W' or c == 'y' and (x * 2 + y) % 7 else 'o' if c == 'y' or (x + y) % 5 else 'u'
        if c != 'W' and (x + 2 * y) % 6 == 0 and any((a * (x - sx) + b * (y - sy)) > 0 for a, b in rim):
            u, v = x - sx, y - sy; r = math.hypot(u, v) or 1
            for j in (1, 2, 3): out.setdefault((round(x + u / r * j - me.f * j * .5), round(y + v / r * j)), 's')
    return out
def blow(me, foe, way, size):
    c = me.c; husks(c, foe.x + way * 7, foe.y - 2, foe.high + foe.lift, round(4 * min(1.5, size)), way, 2.8)
    if me.level < 3: return
    add(c, *(Stuck(foe, dx * way, foe.high + u + 3, way, 16 + 3 * j) for j, (dx, u) in enumerate(((-3, 2), (1, 6), (-5, -3))[:2 + (size > 1.2)])))
    if size >= 1.3 and c.t - me.mind.get('row', -99) > 20: me.mind['row'] = c.t; add(c, *(Tuft(foe.x + way * (17 + 11 * j), foe.y - 9 + 5 * j, 15 - j, way, 1 + j * 3, 7, 3, 4, 20, .6) for j in range(2)))
DARK = dict(s='u', o='w', k='k', g='g')
EYES = {(x - 7, y - 6): c for y, r in enumerate(('..kk.......kk..', '.kkkkk...kkkkk.', '.ksskkkkkkkssk.', 'kksWWskkksWWskk', '.kkksWkkkWskkk.', '..kkkkkkkkkkk..', '....kkk.kkk....')) for x, c in enumerate(r) if c != '.'}      # what is left of him in there: two eyes in the dark
class Field:                                         # a whole field of it that runs up along x, lies down behind what goes through it, and is thrown flat from a middle
    def __init__(s, x, y, w, d, h, speed, me, foe):
        s.x0, s.me, s.foe, s.t, s.speed, s.h, s.flat = x - w, me, foe, 0, speed, h, None; r = random.Random(9); s.rows = []; s.trod = {}
        for j, v in enumerate(range(y - d, y + d + 1, 5)):
            half = w * max(0, 1 - ((v - y) / (d + 4)) ** 2) ** .4; s.rows.append((v, [(u + r.uniform(-1.4, 1.4) + (j % 2) * 3, r.uniform(.84, 1.12), r.random()) for u in range(round(x - half + r.uniform(0, 9)), round(x + half - r.uniform(0, 9)), 6)]))
    def fall(s, x, y): s.flat = (s.t, x, y)
    def step(s): s.t += 1; return s.flat is None or s.t - s.flat[0] < 60
    def laid(s, low, x, y, a, b, k, p):              # a stalk on the ground: along a, b; sand, dull, grass
        n = math.hypot(a, b) or 1; c, d = ('s', 'g') if k < .4 + p * .2 else ('g', 'g'); l = 8 if k < .6 else 8 * (1.6 - k)
        for i in range(max(0, round(l))): low[round(x + a / n * i), round(y + (p - .5) * 4 + b / n * i * .7)] = c if i > 3 else d
    def draw(s, sc):
        me, foe, low, m = s.me, s.foe, {}, len(s.rows)
        for j, (y, row) in enumerate(s.rows):
            px = {}
            for x, k, p in row:
                t = s.t - (x - s.x0) / s.speed - p * 2.5
                if t <= 0: continue
                h = s.h * (.3 if foe.y - 2 < y < foe.y + 14 and abs(x - foe.x) < 13 or s.flat and abs(x - me.x - 8) < 22 and me.y < y < me.y + 24 else 1); up = h * k * (1 - (1 - min(1, t / 6)) ** 3) * (1.1 if 5 < t < 8 else 1); lean = .22 + .16 * math.sin(s.t * .13 - x * .07) + 1.0 * math.exp(-((t - 5) / 4) ** 2); dx, dy = x - me.x, (y - me.y) * 1.6
                if s.flat:
                    a, b = x - s.flat[1], y - s.flat[2]; f = (s.t - s.flat[0] - math.hypot(a, b * 1.5) / 11) / 4
                    if f >= 1: s.laid(low, x, y, a, b, (f - 1) / 9, p); continue
                    if f > 0: lean = (abs(lean) * (1 - f) + 1.5 * f) * (1 if a > 0 else -1)
                if (x, y) in s.trod:
                    if not s.flat or f <= 0: s.laid(low, x, y, 1, 0, 0, p); continue
                if me.lift < -2 and not s.flat:
                    if abs(dy) < 13 and dx < -9: s.trod[x, y] = 1
                    near = max(0, 1 - math.hypot((dx - 12) * .8, dy) / 24); lean += 1.6 * near ** .7 * (1 if dx > -6 else -.3)
                over = me.lift < -2 and not s.flat and abs(dx - 2) < 19 and -10 < dy < 24
                if over: q = {}; stalk(q, x, up * .85, lean, line='k'); px.update({k: DARK[c] for k, c in q.items()})
                else: stalk(px, x, up, lean, line='k' if j == 0 else 'w')
            if px: sc.put(Cell(px), 0, y, shadow=False)
        if me.lift < -2 and not s.flat and me.F: x, y, _ = me.F.S(me.F.head.c); sc.put(Cell(EYES if me.x + x > s.x0 + 18 else {}), me.x + round(x), me.y + 30, lift=30 - round(y) + round(me.lift), shadow=False, z=9)
        sc.flat(Cell(low), 0, 0) if low else None
def PEAK(level):                                     # the wave runs off him, a field stands up; he goes down into it, only the hooks of his back cut through; he breaks out over the foe and it all lies flat
    c = Stage(176, 104); me = Wolf(c, 28, 62, level); foe = Foe(c, 138, 62, big=True); low = P(COIL, st=()); M = me.mind; high = P(tilt=-46, rh=(8, 6, 32), lh=(8, 8, 33), chest=(0, -2, 1), head=(0, 1, 0), pitch=-10, jaw=1, mane=1.6, rf=(5, -6, 0), lf=(5, -3, 0)); fall = P(tilt=20, squat=3, rh=(5, 15, 1.8), lh=(5, 17, 1.8), chest=(0, 3, -5), rf=(5, -7, 0), lf=(5, -4, 0), jaw=1, mane=1.4)
    def wave():
        M['wave'] = 0; yield from wait(8)
        for n in (1, 2, 4, 5, 7, 8, 9, 11, 12): M['wave'] = n; yield from wait(3)
        M['wave'] = 0; yield from wait(12)
        while me.x < 150 and c.t < 80:
            for n in range(1, N + 1, 2): M['wave'] = n; yield from wait(3)
        M['wave'] = 0
    def s():
        yield from me.stand(10); yield from me.play(Key(low, 14, -2, 'both')); yield from me.play(Key(P(low, tilt=12, jaw=.6), 6, 2, 'into')); f = Field(105, 64, 64, 23, 18, 6, me, foe); add(c, f); c.jolt = 2; yield from me.play(Key(low, 9, 0)); foe.dir = 'right'
        yield from me.go(16, speed=1.6); foe.dir = 'left'; yield from me.play(Key(low, 7, 9, 'both', lift=-8)); x = me.x
        for i in range(13): k = (i + 1) / 13; me.x = lerp(x, 108, k * k * (3 - 2 * k)); me.lift = -8 + 2.5 * math.sin(k * math.pi) * abs(math.sin(i * .7)); me.p = P(low, chest=(0, -3, -6 + math.sin(i * .9))); foe.dir = 'right' if i == 9 else foe.dir; yield
        for i in range(5): foe.dir = 'left' if i == 2 else foe.dir; yield
        husks(c, me.x + 4, me.y, 14, 10, 1, 1.6, 3); husks(c, me.x - 4, me.y, 14, 7, -1, 1.4, 3); yield from me.play(Key(high, 5, 4, 'out', lift=15)); yield from me.play(Key(P(high, tilt=-50), 4, 2, 'line', lift=17)); f.fall(me.x + 22, me.y); yield from me.play(Key(fall, 3, 10, 'into', lift=0)); c.thud(me.x + 14, me.y + 2, 1.5); c.stop = 2; foe.hit(2, 0, 0, stun=20, size=1.6); yield from me.play(Key(fall, 5)); foe.wreck(2.2, 14, 1); husks(c, foe.x, foe.y, 10, 8, 1, 2.4, 2); yield from me.play(Key(fall, 7)); yield from me.settle(8); M.pop('wave', None); me.calm = False
        yield from me.go(28 - me.x, speed=2.6); me.dir = 'right'; M['wave'] = 0; yield from me.stand(16)
    return c.film(s(), wave(), n=162)
