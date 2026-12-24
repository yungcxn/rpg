# rye.py: the Rye Wolf. level 2 his coat dried to ripe blades with bent, heavy ears; level 3 burnt black, the corn on him sick with ergot hooks, and a wave
# runs through it from tail to nape, off his arms and into the ground, where the rye stands up for him. blades and hooks are masses, the rye is drawn stalks
from scene import *
from beast import Form
import numpy as np
FORM = {2: Form(1, m=-.3, coat=1, claw=2), 3: Form(1, m=-.1, coat=1, claw=3)}
N = 12                                               # the wave's places from the tail (1) to the hands (N); 0: none
mat('hook', 'kkp', .5, .74)
def crest(u, n):                                     # how a blade at u (0 tail, 1 hands) stands while the wave is at n: lies down before it, up in it, sinks after
    if not n: return 0
    d = u - (n - 1.5) / (N - 2); return -.55 if .11 < d <= .27 else .7 if .05 < d <= .11 else 1 if -.09 < d <= .05 else .5 if -.2 < d <= -.09 else -.25 if -.34 < d <= -.2 else 0
def unit(v): v = V(*v); return v / (np.linalg.norm(v) + 1e-6)
def blade(B, at, lie, up, L, a, g, nod=0, r=1.3, D=lambda d: V(*d)):    # a stiff flat lock and the heavy ear at its end
    k = max(0, a); d = unit(unit(lie) * (1 - k * .8) + unit(up) * k + (V(0, 0, a * .7) if a < 0 else 0)); d = unit(D(d)); q = V(*at) + d * L * .6; s = 1 if lie[0] > 0 else -1 if lie[0] < 0 else 0
    e = unit(d * (.6 + k * .5) + V(s * .2, -.3 + .8 * k, -1 + .75 * k - nod * .35)); m = V(*at) + d * L * .24; B.cap(V(*at) - d * .8, m, r, r * .9, 'root', g, .5).cap(m, q, r * .9, r * .72, 'shaft', g, .5).cap(q, q + e * L * .5, r * 1.0, .35, 'ear', g, .4)
def hook(B, at, d, bend, L, g, r=1.35):              # a black grain grown into a claw: thick root, curved down
    d, e = unit(d), unit(bend); q = V(*at) + d * L * .45; m = q + unit(d * .8 + e) * L * .35; B.cap(at, q, r, r * .85, 'hook', g, .4).cap(q, m, r * .85, r * .6, 'hook', g, .4).cap(m, m + unit(d * .15 + e) * L * .35, r * .6, .2, 'hook', g, .4)
def mass(B, F, lv, i, P):
    n = P.st[0] if P.st else 0; T, D, w = F.T, F.D, F.w; m = max(0, P.mane - 1) * .6; sick = lv > 2; b = beast.BREATH[i % 8] * .9
    nod, wave = (0, n) if sick else (n, 0); L = 8.0 if sick else 6.6; A = lambda u: crest(u, wave) + m; z0 = .7 if sick else .25
    top = ((2.2, 22.8, .72), (-1.4, 21.0, .6), (-5.0, 18.2, .46), (-8.4, 14.8, .33)) if sick else ((1.6, 22.6, .7), (-3.0, 20.0, .52), (-7.6, 15.6, .34))
    for j, (y, z, u) in enumerate(top):
        a = A(u)
        blade(B, T((0, y, z + b)), (0, -1, (1.5, .45, 1.25, .5)[j] if sick else .55), (0, -.95, 1), L * ((1.3, .95, 1.2, .9)[j] if sick else 1), a, f'b{j}', nod, 1.25 if sick else 1.15, D)
        for s in (-1, 1): blade(B, T((s * (3.2 - (j > 1) * .7), y - .4, z - 2.4 + b)), (s * .75, -1, z0 - .2), (s * .8, -.3, 1), L * (.86 if sick else .74), a, f'c{j}', nod, 1.25, D)
    for s in (-1, 1):
        sh, el = (F.rs, F.re) if s < 0 else (F.ls, F.le)
        blade(B, sh + V(s * .4, .9, 1.6), (s * 1, -.3, .1 + z0 * .3), (s * .7, -.1, 1), L * .9, A(.78), f's{s}', nod, 1.35)
        blade(B, sh * .55 + el * .45 + V(s * 1.0, .4, 0), (s * 1, -.55, -.35), (s, -.1, .5), L * .72, A(.88), f't{s}', nod, 1.2)
        hc = F.hip + V(s * 3.4, 0, 0); blade(B, hc + V(s * .4, -.8, .6), (s * .7, -1, -.3 + z0 * .4), (s * .8, -.2, 1), L * .8, A(.24), f'h{s}', nod, 1.3)
        if sick: a = max(-.4, min(.5, A(.74))); hook(B, sh + V(s * .8, -1.6, 1.2), (s * 1, -.75, .8 + a), (s * .35, -.8, -1 - a), 10.5 if s < 0 else 8.5, f'k{s}', 1.5); hook(B, el + V(s * .4, -.4, .4), (s * 1, -.8, .35), (s * .3, -.5, -1), 6.2 if s > 0 else 7.2, f'e{s}', 1.3)
    t = F.tail; q = V(0, -9.6, 14.4) + F.hip - V(0, -7.4, 12.2)
    for s, k in ((-1, .4), (1, .6), (0, 1.0)): blade(B, q * (1 - k) + t * k + V(0, 0, .8 * sick), (s * .6, -1, -.5 + .75 * sick), (s * .5, -1, .5 + sick), L * (.86 if sick else .7), A(.02 + .06 * k), f'l{s}', nod, 1.1)
    if sick:
        for p, u, l, g in (((.8, -3.6, 19.6), .5, 8, 'k0'), ((-.6, -9.6, 14.0), .33, 9, 'k2')): a = max(-.4, min(.5, A(u))); hook(B, T(V(*p) + V(0, 0, b)), D((p[0] * .3, -.7, 1 + a)), D((p[0] * .3, -1, -.75 - a)), l, g, 1.4)
def place(name, p):                                  # u of the wave for a px of his hide
    return {'tail': .08, 'tailtip': .0, 'haunch': .26, 'arm': .84, 'fore': .95, 'paw': 1.04}.get(name) if name in ('tail', 'tailtip', 'haunch', 'arm', 'fore') else .36 + (p[1] + 7) / 11 * .4 if name in ('body', 'mane') else None
def colour(lv, st, i, facing, own, name, v, p, x, y):
    c = own(); n = st[0] if st else 0
    if lv == 2:
        if name == 'ear': return 's' if v > .34 else 'o' if v > .1 else 'u'
        if name == 'root': return 'u' if v > .2 else 'w'
        if name == 'shaft': return 'o' if v > .3 else 'u'
        return c
    u = place(name, p); hot = u is not None and crest(u, n) == 1
    if name == 'ear': return 'W' if n and v > .55 and False else 's' if v > .1 else 'o'
    if name == 'root': return 'o' if v > .4 else 'u'
    if name == 'shaft': return 's' if v > .4 else 'o' if v > .14 else 'u'
    if hot: return 'o' if v > .35 else 'u'
    if name in ('leg', 'paw', 'fore', 'haunch', 'tail', 'tailtip', 'arm'): return 'w' if v > .42 else 'k'
    return 'u' if c == 'u' and v > .7 else 'w' if v > .2 else 'k'
def head(px, view, jaw, lv, st):
    t = dict(E='u', D='w', P='o', Q='u', i='s') if lv == 2 else dict(E='w', D='k', P='w', Q='k', i='p'); px = {q: t.get(c, c) for q, c in px.items()}
    if lv > 2 and view == 'front':                   # his cheeks: two ears that hang
        for s in (-1, 1): px.update({(s * x, y): c for x, y, c in ((7, 4, 'k'), (8, 3, 'k'), (8, 4, 's'), (8, 5, 's'), (9, 5, 's'), (9, 6, 's'), (9, 7, 's'), (9, 8, 'o'), (8, 6, 'o'), (7, 5, 'k'), (8, 7, 'k'))})
    return px
# ---- what comes off him and what stands up for him: every part has step() -> alive and draw(sc)
def add(c, *parts):
    if not hasattr(c, 'rye'):
        c.rye = []
        def d(sc, t):
            for q in list(c.rye):
                if q.step(): q.draw(sc)
                else: c.rye.remove(q)
        c.each.append(d)
    c.rye += parts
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
        if s.t <= 0: return
        if s.lie: sc.flat(Cell({(a, b): c if s.lie < s.rest * .6 else 'g' for a, b, c in HUSK[0]}), s.x, s.y); return
        sc.put(Cell(ink({(a - 1, b): c for a, b, c in HUSK[(s.t // 4 + int(s.p)) % 3]})), s.x, s.y, lift=s.up, shadow=False, z=4)
def husks(c, x, y, up, n, way, power=2.2, spread=1.5):
    add(c, *(Husk(x, y + random.uniform(-2, 2), up + random.uniform(-3, 3), way * power * random.uniform(.5, 1.2), random.uniform(-.3, .3) * power, random.uniform(.3, 1) * spread, .14, .95, 22) for _ in range(n)))
CLAW_ = {(x - 6, y - 5): c for y, r in enumerate(('.kkk...', 'kkpkk..', 'kk.kpk.', 'k...kkk', '.....kk')) for x, c in enumerate(r) if c != '.'}
class Stuck:                                         # a black hook left in the foe: sits, comes loose, falls
    def __init__(s, foe, dx, up, way, n): s.foe, s.dx, s.up, s.way, s.n, s.t = foe, dx, up, way, n, 0; s.x = s.y = s.h = s.v = 0
    def step(s):
        s.t += 1
        if s.t <= s.n and not s.foe.hidden: s.x, s.y, s.h = s.foe.x + s.dx, s.foe.y, s.up + s.foe.lift; return True
        s.n = 0; s.v -= .22; s.h = max(0, s.h + s.v); s.x -= s.way * .5 * (s.h > 0); s.down = getattr(s, 'down', 0) + (s.h <= 0); return s.down < 16
    def draw(s, sc): sc.put(Cell({(a * s.way, b): c for (a, b), c in CLAW_.items()}), s.x, s.y + 1, lift=s.h, shadow=False, z=3)
# ---- him in play
BEAT = [q for n, k in zip(range(1, N + 1), (3, 3, 3, 2, 2, 1, 1, 2, 2, 2, 2, 2)) for q in [n] * k]; TURN = 72
START = dict(right=8, down=26, left=44, up=62)       # four of him side by side do not bow in step
FWD = dict(right=(1, 0), left=(-1, 0), down=(0, 1), up=(0, -1))
def gust(me, n=2, h=12, far=10):                     # the wave leaves his hands: rye stands up in a line before him, one after the other, bows on and is grass again
    a, b = FWD[me.dir]; way = a or 1
    add(me.c, *(Tuft(me.x + a * (far + 9 + 11 * j) + (0 if a else (-8, 7, -2)[j % 3]), me.y + b * (12 + 5 * j if b > 0 else 4 + 6 * j) + (-3, 3, 0)[j % 3] * (a != 0), h - j, way, j * 4, 9, 3, 4, 16, .4) for j in range(n)))
def live(me):
    c, M = me.c, me.mind; add(c); t = c.t + (TURN - START[me.dir]) if me.calm and not me.vx else 0
    if me.level == 2:
        k = c.t - M.get('step', -99); me.st = ((0, 1, 2, 2, 2, 1, 1)[k] if 0 <= k < 7 else 1 if me.calm and me.breath % 8 in (3, 4, 5) else 0,)
        if t and t % TURN == 20: a, b = me.at('rs'); add(c, Husk(me.x + a - 3 * me.f, me.y + 3, -b + 2))
        return
    if 'wave' in M: me.st = (M['wave'],); return
    if t:
        q = t % TURN; me.st = (BEAT[q] if q < len(BEAT) else 0,); M['w'] = 0
        if q == len(BEAT) - 3: gust(me)
        if q == 14: a, b = me.at('tail'); add(c, Husk(me.x + a, me.y + 2, -b + 3, -.4 * me.f))
        return
    M['w'] = M.get('w', 0) + (1 if abs(me.vx) > 2.4 else .5); me.st = (int(M['w']) % (N + 1),)
def step(me, i, run):
    c = me.c; a, b = FWD[me.dir]; way = a or (1 if i % 2 else -1); me.mind['step'] = c.t; sick = me.level > 2; s = 1 if i % 2 else -1
    if run:
        x, y = me.at('tail'); add(c, *(Husk(me.x + x, me.y + random.uniform(-3, 2), -y + me.lift + random.uniform(-3, 4), -a * random.uniform(.6, 1.6), -b * .8, random.uniform(.2, .9), .07, .95, 16) for _ in range(1 + (i % 2) * sick)))
        if sick: add(c, Tuft(me.x + a * 13 + (0 if a else s * 13), me.y - 8 * (a != 0) + b * 8, 15, way, 0, 7, 3, 4, 26, .55), Flat(me.x + (0 if a else -s * 7), me.y + 4 * (a != 0), way))
        else: add(c, Flat(me.x - a * 6 + (0 if a else s * 6), me.y + s * 4 * (a != 0), way))
    elif i % 3 == 0:
        if sick: add(c, Tuft(me.x + a * 14 + (0 if a else s * 13), me.y + b * 4 - 6 * (a != 0), 13, way, 0, 10, 2, 4.5, 26, .4), Flat(me.x + a * 6 + (0 if a else -s * 5), me.y + 3 * (a != 0) + b * 4, way))
        else: add(c, Flat(me.x + a * 6 + (0 if a else s * 5), me.y + 3 * (a != 0) + b * 4, way))
class Flat:                                          # grass pressed the way he went; level 2 leaves no more than that
    def __init__(s, x, y, way): s.x, s.y, s.way, s.t = round(x), round(y), way, 0; s.st = [(random.uniform(-3, 3), random.uniform(.8, 1.2), 0, 0) for _ in range(3)]
    def step(s): s.t += 1; return s.t < 40
    def draw(s, sc): sc.flat(Cell(pressed(s.st, 6, s.way, s.t / 40)), s.x, s.y)
def blow(me, foe, way, size):
    c = me.c; husks(c, foe.x + way * 7, foe.y - 2, foe.high + foe.lift, round(4 * min(1.5, size)), way, 2.8)
    if me.level < 3: return
    add(c, *(Stuck(foe, dx * way, foe.high + u + 3, way, 16 + 3 * j) for j, (dx, u) in enumerate(((-3, 2), (1, 6), (-5, -3))[:2 + (size > 1.2)])))
    if size >= 1.3 and c.t - me.mind.get('row', -99) > 20: me.mind['row'] = c.t; add(c, *(Tuft(foe.x + way * (17 + 11 * j), foe.y - 9 + 5 * j, 15 - j, way, 1 + j * 3, 7, 3, 4, 20, .6) for j in range(2)))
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
                h = s.h * (.5 if foe.y - 2 < y < foe.y + 14 and abs(x - foe.x) < 14 else 1); up = h * k * (1 - (1 - min(1, t / 6)) ** 3) * (1.1 if 5 < t < 8 else 1); lean = .22 + .16 * math.sin(s.t * .13 - x * .07) + 1.0 * math.exp(-((t - 5) / 4) ** 2); dx, dy = x - me.x, (y - me.y) * 1.6
                if s.flat:
                    a, b = x - s.flat[1], y - s.flat[2]; f = (s.t - s.flat[0] - math.hypot(a, b * 1.5) / 11) / 5
                    if f >= 1: s.laid(low, x, y, a, b, (f - 1) / 9, p); continue
                    if f > 0: lean = (abs(lean) * (1 - f) + 1.5 * f) * (1 if a > 0 else -1)
                if (x, y) in s.trod:
                    if not s.flat or f <= 0: s.laid(low, x, y, 1, 0, 0, p); continue
                if me.lift < -2 and not s.flat:
                    if abs(dy) < 13 and dx < -9: s.trod[x, y] = 1
                    near = max(0, 1 - math.hypot((dx - 12) * .8, dy) / 24); lean += 1.6 * near ** .7 * (1 if dx > -6 else -.3)
                stalk(px, x, up, lean, line='k' if j == 0 else 'w')
            if px: sc.put(Cell(px), 0, y, shadow=False)
        sc.flat(Cell(low), 0, 0) if low else None
def PEAK(level):                                     # the wave runs off him, a field stands up; he goes down into it, only the hooks of his back cut through; he breaks out over the foe and it all lies flat
    c = Stage(176, 104); me = Wolf(c, 28, 62, level); foe = Foe(c, 138, 62, big=True); low = P(COIL, st=()); M = me.mind; high = P(tilt=-46, rh=(8, 6, 32), lh=(8, 8, 33), chest=(0, -2, 1), head=(0, 1, 0), pitch=-10, jaw=1, mane=1.6, rf=(5, -6, 0), lf=(5, -3, 0)); fall = P(tilt=20, squat=3, rh=(5, 15, 1.8), lh=(5, 17, 1.8), chest=(0, 3, -5), rf=(5, -7, 0), lf=(5, -4, 0), jaw=1, mane=1.4)
    def wave():
        M['wave'] = 0; yield from wait(8)
        for n, k in zip(range(1, N + 1), (3, 3, 2, 2, 2, 2, 1, 1, 1, 2, 2, 1)): M['wave'] = n; yield from wait(k)
        M['wave'] = 0; yield from wait(12)
        while me.x < 150 and c.t < 88:
            for n in range(1, N + 1): M['wave'] = n; yield
        M['wave'] = 0
    def s():
        yield from me.stand(10); yield from me.play(Key(low, 14, -2, 'both')); yield from me.play(Key(P(low, tilt=12, jaw=.6), 6, 2, 'into')); f = Field(105, 64, 64, 23, 18, 6, me, foe); add(c, f); c.jolt = 2; yield from me.play(Key(low, 9, 0)); foe.dir = 'right'
        yield from me.go(16, speed=1.6); foe.dir = 'left'; yield from me.play(Key(low, 7, 9, 'both', lift=-8)); x = me.x
        for i in range(17): k = (i + 1) / 17; me.x = lerp(x, 108, k * k * (3 - 2 * k)); me.lift = -8 + 2.5 * math.sin(k * math.pi) * abs(math.sin(i * .7)); me.p = P(low, chest=(0, -3, -6 + math.sin(i * .9))); foe.dir = 'right' if i == 12 else foe.dir; yield
        for i in range(9): foe.dir = 'left' if i == 4 else foe.dir; yield
        husks(c, me.x + 4, me.y, 14, 10, 1, 1.6, 3); husks(c, me.x - 4, me.y, 14, 7, -1, 1.4, 3); yield from me.play(Key(high, 5, 4, 'out', lift=15)); yield from me.play(Key(P(high, tilt=-50), 4, 2, 'line', lift=17)); yield from me.play(Key(fall, 3, 10, 'into', lift=0)); f.fall(me.x + 12, me.y); c.thud(me.x + 14, me.y + 2, 1.5); c.stop = 2; foe.hit(2, 0, 0, stun=20, size=1.6); yield from me.play(Key(fall, 5)); foe.wreck(2.2, 14, 1); husks(c, foe.x, foe.y, 10, 8, 1, 2.4, 2); yield from me.play(Key(fall, 7)); yield from me.settle(8); M.pop('wave', None); me.calm = False
        yield from me.go(28 - me.x, speed=2.6); me.dir = 'right'; M['wave'] = 0; yield from me.stand(16)
    return c.film(s(), wave(), n=170)
