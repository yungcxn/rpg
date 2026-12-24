# skinned.py: Already Skinned. men had his pelt half off, then he got up. 2: forearms bare, the hide rolled up over the elbows; 3: skinned to the
# hips, the pelt a roll round them that crawls back up him, its empty forelegs feel for his arms, until he tears it down again
# me.st (n, f, q): n how far the pelt has climbed (0 to 5; at 2 how far the cuffs crept down, 0 to 2), f his flesh (0 at ease, 1 2 the strands take turns,
# 3 drawn pale), q how far the empty sleeves stream behind him (0 to 2)
from scene import *
import numpy as np
from beast import Form, Pose, V, headpx, N4, N8
FORM = {2: Form(1, m=0, coat=1, claw=2), 3: Form(1, m=.7, coat=1, claw=3)}
FLESH = ('delt', 'bi', 'tri', 'fore', 'wrist', 'pec', 'lat', 'trap', 'loin', 'neck', 'gut')
SEEN = {}
def ring(B, F, c, ax, rx, rz, r, mat, g='pelt', n=9, a0=0, a1=360, T=None, k=.8):      # a roll of hide round c, square to ax
    ax = V(*ax); ax = ax / np.linalg.norm(ax); x = V(1, 0, 0) - ax * ax[0]; x = x / np.linalg.norm(x); z = np.cross(x, ax); z = z if z[2] > 0 or abs(z[2]) < .1 else -z; T = T or (lambda p: V(*p))
    pts = [T(V(*c) + x * rx * math.cos(a) + z * rz * math.sin(a)) for j in range(n + 1) for a in (math.radians(a0 + (a1 - a0) * j / n),)]
    for p, q in zip(pts, pts[1:]): B.cap(p, q, r, r, mat, g, k)
    return pts
def fold(B, F, c, ax, rx, rz, r, lip, g, n, T=None):  # the hide turned over: a roll of fur, before it the pale lip of its raw side
    ax = V(*ax); ax = ax / np.linalg.norm(ax); ring(B, F, c, ax, rx, rz, r, 'fold', g, n, T=T); ring(B, F, V(*c) + ax * (r * .55 + lip * .5), ax, rx + .3, rz + .6, lip, 'roll', g, n, *((-20, 200) if g == 'pelt' else ()), T=T)
def drop(B, *mats): B.p[:] = [p for p in B.p if not mats[0](p)]
HIP, NECK = V(0, -7.4, 12.2), V(0, 2.4, 19.2); AX = NECK - HIP
WAY = ((.2, 5.5, 6.2), (.34, 5.6, 6.0), (.5, 6.0, 5.8), (.66, 6.8, 6.0), (.84, 9.6, 6.4), (1.02, 9.8, 6.0))      # the roll's place on the trunk, its half width and height
def mass(B, F, lv, i, P):
    n, f, q = P.st or (0, 0, 0); F.tilt = P.tilt; (cuffs if lv == 2 else flayed)(B, F, n, f, q)
def cuffs(B, F, n, f, q):
    gi = {v: k for k, v in B.g.items()}
    for j, p in enumerate(B.p):                      # the bare forearm is thinner than it was
        if p[5] == 'fore': B.p[j] = (*p[:3], p[3] * .78, p[4] * .78, *p[5:])
    for s, sh, e, h in ((-1, F.rs, F.re, F.rh), (1, F.ls, F.le, F.lh)):
        g = f'arm{s}'; n_ = max(0, n - 1); t = n_ * .08; c = e + (h - e) * t if n_ else e + (sh - e) * (.36 - .3 * n); ax = (h - e) if n_ else (h - sh)
        fold(B, F, c, ax, 3.5, 3.5, 1.9, .9 - .03 * n, g, 7); B.cap(e + (sh - e) * .55, c, 3.1, 3.7, 'arm', g, 1.2)
    loose(B, 4)
    for j, p in enumerate(B.p):
        if p[5] == 'mane' and p[3] > 3: B.p[j] = (*p[:3], 3.0, 2.8, 'neck', *p[6:])
    c = V(0, .2 + n * .25, 21.1 + n * .2); fold(B, F, c, (0, .72, .7), 5.6, 4.9, 1.9, .9, 'pelt', 9, F.T); B.cap(F.T(c - V(0, .8, .8)), F.T(c - V(0, 3.4, 3.2)), 5.4, 4.4, 'body', 'pelt', 1.2)
    for a in (35, 90, 145): x, z = math.cos(math.radians(a)), math.sin(math.radians(a)); B.tuft(F.T(c + V(x * 5.8, -1.4 - z * 2.6, z * 3.6 - .8)), F.D((x * .5, -1, z * .5)), 4.8, 1.8, 'body', 'pelt')
def loose(B, n):                                     # the hide cut free at one end sits loose at the other: it bags at the thighs
    for a, h, r, s in [(p[1], p[2], p[3], 1 if p[1][0] > 0 else -1) for p in B.p if p[5] == 'leg' and p[3] > 2.9]:
        for t in (.3, .85): B.tuft(a + (h - a) * t + V(s * r * .6, -r * .5, -.2), (s * .6, -.8, -1), n * (1.3 - .4 * t), 1.7, 'leg', f'leg{s}', 1.2)
def flayed(B, F, n, f, q):
    drop(B, lambda p: p[5] in ('tail', 'tailtip', 'arm', 'fore', 'mane', 'tuft') and not (p[5] == 'mane' and p[3] > 3)); T = F.T; loose(B, 4); n = n / 3
    for j, p in enumerate(B.p):                      # leaner by his hide: the neck and the waist
        if p[5] == 'mane': B.p[j] = (*p[:3], 3.3, 2.9, 'neck', *p[6:])
        elif p[5] == 'body' and p[0] == 'c': B.p[j] = (*p[:3], 2.8, 3.4, *p[5:])
        elif p[5] == 'body': B.p[j] = (p[0], p[1], p[2] * V(.9, .92, .9), *p[3:])
    F.arms = arms = ((-1, F.rs, F.re, F.rh), (1, F.ls, F.le, F.lh))
    for s, sh, e, h in arms:
        g = f'arm{s}'; u = e - sh; u = u / (np.linalg.norm(u) + 1e-6); d = h - e; m = e + d * .4; back = V(0, -1, .1) - u * (V(0, -1, .1) @ u); back = back / (np.linalg.norm(back) + 1e-6); out = V(s, 0, 0)
        B.cap(sh + V(s * .9, -.2, 1.0), sh + (e - sh) * .4 + out * .8, 3.2, 1.7, 'delt', g, .4)
        B.cap(sh + (e - sh) * .35 - back * 1.1, sh + (e - sh) * .85 - back * .9, 2.0, 1.3, 'bi', g, .3).cap(sh + (e - sh) * .3 + back * 1.4, e + back * .4, 2.0, 1.3, 'tri', g, .3)
        B.cap(e, m, 1.5, 2.6, 'fore', g, .4).cap(m, e + d * .72, 2.6, 1.2, 'fore', g, .4).cap(e + d * .7, h, 1.15, 1.2, 'wrist', g, .4)
        B.cap(T((s * 2.6, 5.2, 18.6)), T((s * 5.0, 4.6, 19.0)), 2.7, 2.2, 'pec', 'body', .4).cap(T((s * 5.2, .4, 18.0)), T((s * 2.8, -4.4, 14.8)), 2.8, 1.8, 'lat', 'body', .4)
        B.cap(T((s * 1.6, 1.0, 23.4)), T((s * 5.4, 1.6, 21.4)), 2.0, 1.7, 'trap', 'body', .4).cap(T((s * 1.3, .0, 22.2)), T((s * 1.2, -5.6, 16.4)), 1.5, 1.5, 'loin', 'body', .4)
    B.cap(F.hip + V(0, -2.6, 1.6), F.tail * V(1, .92, 1) + V(0, 0, 2.5), 1.5, .5, 'tail', 'tail')
    t, rx, rz = (float(np.interp(n, range(6), [w[k] for w in WAY])) for k in range(3)); c = HIP + AX * t; at = lambda x, y, z: T((x, *(c + AX / 11.9 * y)[1:] + V(-.57, .82, 0)[:2] * z))
    fold(B, F, c, AX, rx, rz, 2.1, 1.35, 'pelt', 10, T); B.cap(T(HIP), T(c - AX * .06), 4.9, min(rz, 5.6) + .2, 'pelt', 'pelt', 1.2)
    for a in (20, 60, 100, 140, 160):                # fur edge behind the roll
        x, z = math.cos(math.radians(a)), math.sin(math.radians(a)); B.tuft(at(x * rx, -1.0, z * rz), F.D((x * .5, -1, z * .5)), 3.4, 1.5, 'pelt', 'pelt')
    F.tips = []; up = max(0, min(1, (-F.tilt - 24) / 16))
    for s, sh, e, h in arms:
        g = f'sleeve{s}'; a = at(s * (rx + .3), 0, 1.0); k = max(0, min(1, (n - (3.2 if s < 0 else 3.6)) / 1.3)); o = V(s, 0, 0)
        if k:                                        # the sleeve has him: closed from the shoulder down
            q1 = min(1, k * 2.2); q2 = max(0, (k - .4) / .6) * .66; z = sh + (e - sh) * q1 if q2 <= 0 else e + (h - e) * q2; d = (e - sh) if q2 <= 0 else h - e; B.cap(sh + V(s * .6, 0, .6), sh + (e - sh) * q1, 4.1, 3.0, 'pelt', f'arm{s}', 1)
            if q2 > 0: B.cap(e, z, 3.0, 2.7, 'pelt', f'arm{s}', 1)
            fold(B, F, z, d, 2.6, 2.6, 1.2, .8, f'arm{s}', 6); F.tips.append(z); continue
        ways = ((a + V(s * 2.8, -7.2, .8), a + V(s * 4.8, -12.0, -8.6)), (a + V(s * 2.4, -5.0, 3.0), a + V(s * 2.8, -2.6, 6.2)), (a + V(s * 1.8, -1.6, 6.8), sh + o * 1.4 + V(0, -.6, 5.2)), (sh + o * 3.0 + V(0, -1.2, 2.4), e + o * 2.6 + V(0, .4, 1.6)), (sh + o * 3 + V(0, -.6, 1.6), e + o * 2 + V(0, .4, 0)))
        j = min(3, int(n)); u = n - j; u = u * u * (3 - 2 * u); m, z = (x * (1 - u) + y * u for x, y in zip(ways[j], ways[j + 1]))
        if n < 1 and q: x, y = STREAM[q]; m, z = m * n + (a + V(s * 2.8, *x)) * (1 - n), z * n + (a + V(s * (4.8 - (q > 2)), *y)) * (1 - n)
        if up and n < 2: m, z = m * (1 - up) + (a + V(s * 5, -7, 4)) * up, z * (1 - up) + (a + V(s * 9, -13 + s * 2, 11 - s * 2)) * up
        B.cap(a, m, 1.6, 1.3, 'sleeve', g, .6).cap(m, z, 1.2, 1.7, 'sleeve', g, .6); F.tips.append(z)
        d = (z - m) / (np.linalg.norm(z - m) + 1e-6); [B.cap(z + V(0, o_, 0) + d * 1.2, z + V(0, o_ * 1.3, 0) + d * 3.2, .7, .5, 'nail', g, .3) for o_ in (-1, 1)]
STREAM = {1: ((-7.2, 1.0), (-13.2, -7.2)), 2: ((-6.6, .2), (-10.2, -9.0)), 3: ((-7.4, 1.6), (-15.4, -2.6)), 4: ((-7.0, 3.4), (-15.0, 3.6)), 5: ((-7.6, 2.2), (-15.8, .6))}
def flesh(v, f, name, p):
    if f != 3 and v < .24 and (p[1] + p[0] * .4) % 3 < 1.1 and v > .05: return 'r'
    band = {'delt': 0, 'fore': 0, 'lat': 0, 'pec': 0, 'loin': 0}.get(name, 1); v += (.0, .16 * (1 - 2 * band), -.16 * (1 - 2 * band), 0)[f]
    if f == 3: return 'r' if v < .2 else 'e' if v < .66 else 'W'
    return 'w' if v < .24 else 'r' if v < .95 or name not in ('delt', 'fore', 'pec') else 'i' if v < 1.12 else 'W'
def furry(v): return 'k' if v < .16 else 'n' if v < .84 else 'b'
def colour(lv, st, i, facing, own, name, v, p, x, y):
    n, f, q = st or (0, 0, 0); c = None
    if name == 'fold' and lv == 2: c = 'k' if v < .1 else 'w' if v < .74 else 'u'
    elif name == 'fold': c = furry(v)
    elif name == 'roll': c = 'u' if v < .2 else 's' if v < .62 else 'e'
    elif name == 'nail': c = 'W'
    elif name in ('pelt', 'sleeve'): c = furry(v + (.2 if name == 'sleeve' else 0))
    elif name in ('paw', 'claw', 'nose'): c = own() if name != 'paw' or lv == 2 else 'w' if v > .2 else 'k'
    elif name in ('leg', 'haunch', 'tail', 'tailtip'): c = furry(v)
    elif lv == 2: c = flesh(v, f, name, p) if name in ('fore', 'neck') else ('k' if v < .1 else 'n' if v < .3 and p[2] < 17 else 'w' if v < .74 else 'u') if name in ('arm', 'body', 'mane') else own()
    elif name in FLESH or name in ('body', 'mane', 'head', 'cheek', 'ear', 'jaw', 'muzzle', 'brow'): c = flesh(v, f, name, p)
    else: c = own()
    SEEN[x - 32, y - 46] = (name, c); return c
def head(px, view, jaw, lv, st):                     # level 3: ears, crown and nape are bare too, the fur ends in a cut over the brow; the face stays
    if lv == 2: return {q: {'P': 'r', 'Q': 'w'}.get(c, c) if view == 'side' and q[0] < -2 and q[1] > -4 or view == 'back' and q[1] > 1 else c for q, c in px.items()}
    n = st[0] if st else 0; t = dict(zip('EDPQi', 'nknkk')) if n >= 14 else dict(zip('EDPQi', 'rwrww')); return {q: 'w' if view == 'back' and n < 14 and q[1] > -1 and c in 'PQ' and (q[0] == 0 or abs(q[0]) == 3 + (q[1] > 4)) else t.get(c, c) for q, c in px.items()}
def sinew(px, F, S, dep, H, a, b, c, on=FLESH):     # a cord on the flesh from a to b, 1 px, where nothing lies before it
    (x, y, u), (x1, y1, u1) = S(a), S(b); m = max(1, round(max(abs(x1 - x), abs(y1 - y))))
    for j in range(m + 1):
        k = j / m; q = (math.floor(x + (x1 - x) * k), math.floor(y + (y1 - y) * k))
        if q not in H and px.get(q, 'k') in 'rwieW' and dep.get(q, 99) < u + (u1 - u) * k + 3.4: px[q] = c
def heads(F, S, P, lv, i, view):                     # the px of the drawn head, as beast.cell_ lays it
    hx, hy, _ = S(F.head.c); jaw = 2 if P.jaw > .4 else 1 if P.jaw > .15 or (P.jaw == 0 and i % 8 in (5, 6)) else 0; H = headpx(view, jaw, round(P.pitch / 15) * 15, lv, P.st); ox, oy = math.floor(hx + .5), math.floor(hy - 1 + .5); m = -1 if F.left else 1
    return {(ox + x * m, oy + y) for x, y in H}
def paint(px, F, S, dep, lv, i, P, view):
    o = S((0, 0, 0)); a = S((0, 1, 0)); F.left = view == 'side' and a[0] < o[0]; H = heads(F, S, P, lv, i, view); near = dict(SEEN); SEEN.clear()
    for (x, y), (n, c) in near.items():              # the empty forelegs keep their line on the dark haunch
        if n == 'sleeve' and any(near.get((x + a, y + b), (n,))[0] in ('pelt', 'leg', 'haunch', 'tail', 'tailtip', 'roll', 'fold') for a, b in N4) and (x, y) in px and (x, y) not in H: px[x, y] = 'k'
    f = P.st[1] if P.st else 0
    if lv == 3:
        for (x, y), (n, c) in near.items():          # a groove where one muscle meets the next
            if n in FLESH and (x, y) not in H and px.get((x, y)) == c and c in 'rieW':
                for q in ((x + 1, y), (x, y + 1)):
                    if (m := near.get(q, (n,))[0]) in FLESH and m != n and q not in H: px[x, y] = 'r' if f == 3 else 'w'
        for s, sh, e, h in ((-1, F.rs, F.re, F.rh), (1, F.ls, F.le, F.lh)):
            u = V(0, 1, 0); a = sh + V(s * 1.4, 0, 3.6); b = sh + (e - sh) * .5 + V(s * 2.6, 0, 0)
            for o in (-.9,): sinew(px, F, S, dep, H, a + u * o * 1.2 + V(s * 1.6, 0, -1.2), b + u * o * .4, 'w' if f != 3 else 'r')
            sinew(px, F, S, dep, H, e + (h - e) * .1 + V(s * 1.6, .9, .3), e + (h - e) * .6 + V(s * 1.6, .7, 0), 'w'); sinew(px, F, S, dep, H, e + (h - e) * .5 + V(s * 1.5, .5, .3), h + V(s * .8, 0, .8), 'W' if f == 3 else 'e')
TUFT = ({(0, 0): 'n', (1, 0): 'n', (2, -1): 'b', (3, -2): 'b', (1, -1): 'b', (0, 1): 'n', (-1, 1): 'n'}, {(0, 0): 'n', (1, 0): 'b', (2, 0): 'b', (0, 1): 'n', (-1, 2): 'n', (3, -1): 'b'}, {(0, 0): 'b', (1, 1): 'n', (0, 1): 'n', (-1, 0): 'b', (2, 2): 'n'})
BROWN = dict(n='w', b='u')
class Hair(Piece):                                   # a tuft let go by the hide: thrown, then it sinks, swaying
    def step(s): super().step(); s.vu = max(s.vu, -1.1); s.vx *= .93; s.x += 0 if s.down else math.sin(s.t * .3 + s.seed) * .3
    def draw(s, sc):
        if s.lie and s.t % 4 < 2: return
        k = int((s.t - s.lie) * s.spin) % 4; sc.put(Cell({((x, y), (-y, x), (-x, -y), (y, -x))[k]: c for (x, y), c in s.px.items()}), s.x, s.y, lift=s.up, shadow=False, z=s.z)
def shed(me, n, power, x=0, up=16, way=0):           # n tufts off the edge of the hide
    for i in range(n):
        a = math.radians(random.uniform(20, 160) if not way else 90 - way * random.uniform(20, 75)); p = power * random.uniform(.5, 1); q = TUFT[random.randrange(3)]; t = {k: BROWN[c] if me.level == 2 else c for k, c in q.items()}
        h = Hair(ink(t), me.x + x + random.uniform(-4, 4), me.y - 2, up + random.uniform(-4, 4), math.cos(a) * p, 0, math.sin(a) * p, .17, random.choice((-.12, .12)), 15, 0, z=-1); h.seed = i; me.c.pieces.append(h)
def flat(c, fn, life, x, y):                         # a mark in the grass: fn(age 0 to 1) -> px
    t0 = c.t
    def d(sc, t):
        k = (t - t0) / life
        if 0 <= k < 1: sc.flat(Cell(fn(k)), x, y)
    c.each.append(d)
PAW = {**{(x, y): 0 for x, y in ((-2, 0), (-1, 0), (0, 0), (1, 0), (-1, 1), (0, 1), (-1, -1), (0, -1))}, (2, -1): 1, (3, 0): 1, (2, 1): 1}
def printed(me, x, y):                               # what his bare hand leaves: raw red, then dark, then torn, gone
    f = me.f; turn = me.dir in ('up', 'down'); v = 1 if me.dir == 'down' else -1; l3 = me.level == 3
    def px(k): return {((b, a * v) if turn else (a * f, b)): 'r' if l3 and k < .4 else 'w' if k < .7 else 'g' for (a, b), w in PAW.items() if k < .85 or not w}
    flat(me.c, px, 95 if l3 else 55, round(x), round(y))
def dragged(me):                                     # a furrow behind each empty foreleg: its claws drag, lift for a moment, drag again
    old = me.mind.get('tips'); new = [(round(me.x + x), round(me.y + min(1, y + 4))) for x, y, _ in (me.F.S(p * V(1, beast.Q, 1)) for p in me.F.tips)]; me.mind['tips'] = new; gone = me.mind['gone'] = me.mind.get('gone', 0) + 1
    if not old or len(old) != len(new) or gone % 16 > 12: return
    for (x, y), (u, v) in zip(old, new):
        n = max(abs(x - u), abs(y - v))
        if 0 < n < 7: px = {(round((x - u) * k / n), round((y - v) * k / n)) for k in range(n + 1)}; flat(me.c, lambda k, px=px: {q: 'w' if k < .3 else 'g' for q in px}, 66, u, v)
def step(me, i, run):
    if i % 3 == 0: h = me.world('rh' if i == 0 else 'lh'); printed(me, h[0], me.y + (1 if i == 0 else -2)) if not run or i == 0 else None
    me.mind['band'] = i
def live(me): (crept if me.level == 2 else climbed)(me)
def crept(me):                                       # 2: the rolled hide works its way down over the raw flesh, is shrugged back up
    m = me.mind; m['k'] = m.get('k', 14) + 1 if me.calm and not me.vx else 0; k = m['k'] % 72; n = 0 if k < 16 else min(6, (k - 16) // 7) if k < 62 else 0
    f = 3 if m.get('hot', -9) > me.c.t else 1 if 62 <= k < 65 or me.vx and m.get('band', 0) % 3 == 0 else 2 if 65 <= k < 68 or me.vx and m.get('band', 0) % 3 == 1 else 0
    if me.calm and k == 62: shed(me, 3, 1.4, -9 * me.f if me.dir in ('left', 'right') else 0, 24)
    me.st = (n, f, 0)
CLIMB = ((24, 0), (36, 3), (44, 2.6), (56, 6), (64, 5.6), (76, 10), (83, 9.7), (94, 15), (108, 15), (110, 11), (112, 4), (114, 0), (999, 0))
def climbed(me):                                     # 3: the pelt climbs in pulls, slips back a little each time; still too long and it has him, then he tears it down
    m = me.mind; c = me.c; t = c.t; n0 = m.get('n', 0); still = me.calm and not me.vx and me.lift == 0
    if 'n!' in m: n = m['n!']                        # a scene holds it
    elif still: m['k'] = (m.get('k', -1) + 1) % 150; k = m['k']; n = float(np.interp(k, [a for a, _ in CLIMB], [b for _, b in CLIMB]))
    else: m['k'] = 0; n = max(0, n0 - 5)
    if n0 >= 5 and n < n0 - 2.2 and t - m.get('torn', -99) > 12: m['torn'] = t; m['hot'] = max(t + 5, m.get('hot', 0)); 'n!' in m or shed(me, 2 + round(n0 / 5), 2.4, -7 * me.f if me.dir in ('left', 'right') else 0, 18); c.dust(me.x - 9 * me.f, me.y, 5, me.f)
    m['n'] = n; hot = m.get('hot', -9) > t or still and 'n!' not in m and 105 <= m['k'] < 110
    if me.vx and abs(me.vx) > 2.6: q = 3 + (0, 2, 1, 2)[t // 2 % 4]
    elif me.vx or m.get('way') is not None and me.y != m['way']: q = 1 + t // 6 % 2
    else: q = 0
    m['way'] = me.y; walk = q and me.lift == 0; band = m.get('band', 0) % 3
    me.st = (round(n), 3 if hot else (1, 2, 0)[band] if walk else 0, q)
    if walk and q < 3 and 'n!' not in m: dragged(me)
    if q > 2 and t % 6 == 0: shed(me, 1, .8, -11 * me.f, 15)
def blow(me, foe, way, size):                        # his strands are drawn taut and one lets go: a cord whips past the foe the way the blow went, curls up, is gone
    m = me.mind; m['hot'] = me.c.t + 4; c = me.c; t0 = c.t; n = me.level - 1; x0 = foe.x + way * 3; y0 = foe.y + 3; up = foe.high * 1.7 + foe.lift + 2
    if m.get('cord') == t0: return
    m['cord'] = t0; bows = [(random.uniform(.7, 1.1), (3, -2)[j], j) for j in range(n)]
    def d(sc, t):
        k = t - t0
        if k > 9: return
        for bow, h, j in bows:
            L = (11 + 3 * me.level) * bow * (.55, .9, 1, 1, .85, .7, .55, .42, .3, .2)[k]; curl = max(0, k - 2) * .34; px = {}; x = y = 0.; a = -.95 + j * .5 + k * .03; N = round(L)
            for i in range(N):
                q = i / N; a += (.085 + curl * q * .22) * (1 if j != 2 else -1); x += math.cos(a); y += math.sin(a); w = 1 if q < .55 and k < 5 else 0
                for b in range(w + 1): px[round(x * way), round(y) + b] = 'W' if k < 2 and q > .3 else 'e' if k < 4 and b == 0 else 'r' if k < 7 else 'w'
            sc.put(Cell(ink(px), True), x0 + way * k * .5, y0, lift=up + h - 4, shadow=False, z=4)
    c.each.append(d); shed(me, me.level, 1.5, 8 * me.f, 16)
HAUL = Pose(tilt=-16, squat=3, chest=(0, -3, -1), head=(0, -1.5, 1), pitch=-15, jaw=1, rh=(7, 7, 1.8), lh=(8, 10, 6), rf=(5, -6, 0), lf=(5, -3, 0), mane=1.3)
SUNK = Pose(tilt=12, squat=6, chest=(0, -1, -7), head=(0, 0, -1), pitch=15, rh=(7, 8, 1.8), lh=(7, 10, 1.8), rf=(5, -5, 0), lf=(5, -3, 0))
HIGH = Pose(tilt=-46, rh=(10, 7, 11), lh=(10, 13, 17), rd=(.3, .8, -.5), ld=(.2, 1, .1), chest=(0, -2, 1), head=(0, 1, 0), pitch=-15, jaw=1, rf=(5, -6, 0), lf=(5, -3, 0))
SLAM = Pose(tilt=20, squat=3, rh=(5, 13, 1.8), lh=(6, 15, 1.8), chest=(0, 3, -5), rf=(5, -7, 0), lf=(5, -4, 0), jaw=1)
def PEAK(level):                                     # the hide takes him whole, drags him down, he goes still; then he bursts out of it, reared, the empty skin thrown up behind him
    c = Stage(176, 100); me = Wolf(c, 84, 66, level); m = me.mind
    def climb(a, b, n, how='both'):
        for i in range(n): m['n!'] = lerp(a, b, EASE[how]((i + 1) / n)); yield
    def s():
        m['n!'] = 0; yield from me.stand(14); c.go(climb(0, 4, 10)); yield from me.stand(12)
        c.go(climb(4, 8, 8, 'out')); yield from me.play(Key(HAUL, 5, -3)); yield from me.play(Key(Pose(HAUL, tilt=-10, jaw=.3), 7, 1, 'both'))
        c.go(climb(8, 12, 8, 'out')); yield from me.play(Key(Pose(HAUL, tilt=-20, roll=8), 5, -3)); yield from me.play(Key(Pose(HAUL, jaw=.3), 6, 1, 'both'))
        c.go(climb(12, 15, 6)); yield from me.play(Key(SUNK, 9, 0, 'into')); c.dust(me.x + 8, me.y, 6, 1); c.dust(me.x - 8, me.y, 6, -1); yield from me.play(Key(Pose(SUNK, squat=7), 12)); me.tremble = 1; m['hot'] = c.t + 9; yield from me.play(Key(Pose(SUNK, squat=8, jaw=.3), 8, 0, 'into')); me.tremble = 0
        c.go(climb(15, 0, 4, 'line')); m['hot'] = c.t + 13; yield from me.play(Key(HIGH, 4, 2, 'line')); c.stop = 2; c.jolt = 5; shed(me, 6, 3.6, -9, 24, -1); shed(me, 2, 3.2, 10, 14, 1)
        yield from me.play(Key(Pose(HIGH, tilt=-50, pitch=-30), 9)); yield from me.play(Key(HIGH, 9, 0, 'both')); yield from me.play(Key(SLAM, 3, 6, 'into')); c.thud(me.x + 12, me.y + 2, 1.3); c.stop = 1; printed(me, me.x + 15, me.y + 2); printed(me, me.x + 17, me.y - 3); m['hot'] = c.t + 3
        yield from me.play(Key(Pose(SLAM, jaw=.4), 7)); yield from me.play(Key(me.rest, 9, 84 - me.x, 'both')); yield from me.stand(16)
    return c.film(s(), n=150)
