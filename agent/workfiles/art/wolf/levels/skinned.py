# skinned.py: Already Skinned. men had his pelt half off, then he got up. 2: both forearms bare, the hide pushed up over the elbows; 3: skinned to the
# hips, the pelt in his own brown hangs there, crawls back up him, its empty forelegs (one torn short) feel for his arms, until he tears it down again
# me.st (n, f, q): n how far the pelt has climbed (-1 it is off him, 0 hips to 15 his whole back and both arms; at 2 how far the hide crept down, 0 to 2),
# f his flesh (0 at ease, 1 2 the strands take turns, 3 drawn pale), q how the empty forelegs trail (0 hang, 1 2 dragged at a walk, 3 to 5 stream at a gallop)
from scene import *
import numpy as np
from beast import Form, Pose, V, Q, headpx, N4, N8
FORM = {2: Form(1, m=0, coat=1, claw=2), 3: Form(1, m=.7, coat=1, claw=3)}
FLESH = ('delt', 'bi', 'tri', 'fore', 'wrist', 'pec', 'lat', 'trap', 'loin', 'neck', 'gut')
SEEN = {}
ZIG = (0, 1.9, -.9, 1.2, -1.3, 2.3, -.3, 1.5, -1.1)
def fold(B, F, c, ax, rx, rz, r, lip, g, n, T=None, zig=.6):    # the torn edge of the hide: a roll of fur that runs up and down, pink teeth of its raw side before it
    T = T or (lambda p: V(*p)); ax = V(*ax); ax = ax / np.linalg.norm(ax); x = V(1, 0, 0) - ax * ax[0]; x = x / np.linalg.norm(x); z = np.cross(x, ax); z = z if z[2] > 0 or abs(z[2]) < .1 else -z; pts = []
    for j in range(n):
        a = math.tau * (j + .25) / n; o = x * rx * math.cos(a) + z * rz * math.sin(a); p = V(*c) + o + ax * ZIG[j % 9] * zig; u = o / np.linalg.norm(o); q = T(p); pts.append(q); e = T(p + ax * (r * .5 + 1.2 + lip * (1.2 + (j * 5 % 3))) - u * .3)
        B.cap(T(p + ax * r * .3), e, lip * 1.2, .5, 'roll', g, .3)
    for p, q in zip(pts, pts[1:] + pts[:1]): B.cap(p, q, r, r, 'fold', g, .8); d = T(V(0, 0, 0) + ax * (r * .6 + .5)) - T(V(0, 0, 0)); w = lip * (.9 if g != 'pelt' or (p + q)[2] > 2 * c[2] - 3 else .45); B.cap(p + d, q + d, w, w, 'roll', g, .3)
def drop(B, *mats): B.p[:] = [p for p in B.p if not mats[0](p)]
HIP, NECK = V(0, -7.4, 12.2), V(0, 2.4, 19.2); AX = NECK - HIP
WAY = ((.04, 5.8, 5.0), (.3, 5.6, 5.8), (.5, 6.0, 5.8), (.66, 6.8, 6.0), (.84, 9.6, 6.4), (1.02, 9.8, 6.0))      # the roll's place on the trunk, its half width and height
def mass(B, F, lv, i, P):
    n, f, q = P.st or (0, 0, 0); F.tilt = P.tilt; (cuffs if lv == 2 else flayed)(B, F, n, f, q)
def cuffs(B, F, n, f, q):                            # one idea: both forearms bare to over the elbow, the hide pushed up there in a torn heap
    for j, p in enumerate(B.p):                      # the bare forearm is thinner than it was
        if p[5] == 'fore': B.p[j] = (*p[:3], p[3] * .84, p[4] * .84, *p[5:])
    for s, sh, e, h in ((-1, F.rs, F.re, F.rh), (1, F.ls, F.le, F.lh)):
        g = f'arm{s}'; n_ = max(0, n - 1); t = n_ * .08; c = e + (h - e) * t if n_ else e + (sh - e) * (.62 - .5 * n); ax = (h - e) if n_ else (h - sh); ax = ax / (np.linalg.norm(ax) + 1e-6)
        B.cap(e, e + (sh - e) * .6, 2.2, 2.5, 'fore', g, .4); fold(B, F, c, ax, 3.3, 3.3, 1.7, .75, g, 7, zig=.45); B.cap(sh + V(s * 1.5, -.4, 1.4), c - ax * 1.6, 4.0, 3.7, 'arm', g, 1.2)
        for a, l in ((20, 4.0), (75, 3.0), (130, 6.4), (200, 4.4), (285, 4.0)):      # fur hangs over the torn edge
            x = V(math.cos(math.radians(a)) * s, -math.sin(math.radians(a)), 0); x = x - ax * (x @ ax); B.tuft(c + x * 3.9 - ax * 2.2, x * .55 + ax * .5 + V(0, -.1, -.75), l, 1.7, 'arm', g)
    loose(B, 4)
    for y, z, l in ((1.6, 23.8, 5.6), (-2.2, 22.2, 7.0), (-6.0, 18.8, 6.2)): B.tuft(F.T((0, y, z)), F.D((0, -1, .35)), l, 3.0, 'body', 'body')
def loose(B, n):                                     # the hide cut free at one end sits loose at the other: it bags at the thighs
    for a, h, r, s in [(p[1], p[2], p[3], 1 if p[1][0] > 0 else -1) for p in B.p if p[5] == 'leg' and p[3] > 2.9]:
        for t in (.3, .85): B.tuft(a + (h - a) * t + V(s * r * .6, -r * .5, -.2), (s * .6, -.8, -1), n * (1.3 - .4 * t), 1.7, 'leg', f'leg{s}', 1.2)
def flayed(B, F, n, f, q):
    drop(B, lambda p: p[5] in ('tail', 'tailtip', 'arm', 'fore', 'mane', 'tuft') and not (p[5] == 'mane' and p[3] > 3)); T = F.T; n = n / 3; n < 0 or loose(B, 4)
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
        B.cap(T((s * 2.6, 5.2, 18.6)), T((s * 5.0, 4.6, 19.0)), 2.7, 2.2, 'pec', 'body', .4).cap(T((s * 5.2, .4, 18.0)), T((s * 2.8, -4.4, 14.8)), 2.6, 1.6, 'lat', 'body', .4)
        B.cap(T((s * 1.6, 1.0, 23.4)), T((s * 5.4, 1.6, 21.4)), 2.0, 1.7, 'trap', 'body', .4).cap(T((s * 1.3, .0, 22.2)), T((s * 1.2, -5.6, 16.4)), 1.5, 1.5, 'loin', 'body', .4)
    B.cap(F.hip + V(0, -2.6, 1.6), F.tail * V(1, .92, 1) + V(0, 0, 2.5), 1.5, .5, 'tail', 'tail')
    if n < 0: F.tips = []; return
    t, rx, rz = (float(np.interp(n, range(6), [w[k] for w in WAY])) for k in range(3)); c = HIP + AX * t; at = lambda x, y, z: T((x, *(c + AX / 11.9 * y)[1:] + V(-.57, .82, 0)[:2] * z))
    fold(B, F, c, AX, rx, rz, 1.9, 1.35, 'pelt', 11, T, .8); B.cap(T(HIP), T(c - AX * .06), 4.5, min(rz, 5.6) + .1, 'pelt', 'pelt', 1.2)
    for j, a in enumerate((-10, 25, 60, 95, 130, 165, 190)):     # the peeled hide falls back over itself in torn flaps
        x, z = math.cos(math.radians(a)), math.sin(math.radians(a)); l = (5.6, 3.8, 6.4)[j % 3] * .8 * (1.5 if j == 3 else 1); B.tuft(at(x * (rx + .6), -.6, z * (rz + .4)), F.D((x * .7, -1, z * (.5 if j == 3 else .1))), l, 1.9, 'pelt', 'pelt')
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
        if s > 0:                                    # one was torn off short: a raw ragged end, no paw
            z = m + (z - m) * .35; B.cap(a, m, 1.9, 1.7, 'sleeve', g, .6).cap(m, z, 1.7, 1.4, 'sleeve', g, .6); u = z - a; u = u / (np.linalg.norm(u) + 1e-6); F.tips.append(z)
            for o_, l in ((-1.2, 2.6), (.2, 1.4), (1.3, 3.2)): B.cap(z + V(0, o_, 0), z + V(0, o_ * 1.3, 0) + u * l, .8, .4, 'roll', g, .3)
            continue
        B.cap(a, m, 1.9, 1.3, 'sleeve', g, .6).cap(m, z, 1.2, 1.9, 'sleeve', g, .6); F.tips.append(z)
        d = (z - m) / (np.linalg.norm(z - m) + 1e-6); [B.cap(z + V(0, o_, 0) + d * 1.2, z + V(0, o_ * 1.3, 0) + d * 3.2, .7, .5, 'nail', g, .3) for o_ in (-1.2, 0, 1.2)]
STREAM = {1: ((-7.2, 1.0), (-13.2, -7.2)), 2: ((-6.6, .2), (-10.2, -9.0)), 3: ((-7.4, 1.6), (-15.4, -2.6)), 4: ((-7.0, 3.4), (-15.0, 3.6)), 5: ((-7.6, 2.2), (-15.8, .6))}
def flesh(v, f, name, p):                            # clean red shapes, wine where the light ends; the strands take turns by a shade, never by bits
    if f == 3: return 'r' if v < .16 else 'e'
    v += .22 if name in ('lat', 'loin') else 0; v += (0, .12, -.12)[f] * (1 if name in ('delt', 'fore', 'lat', 'pec', 'loin') else -1); return 'k' if v < -.2 else 'w' if v < .24 else 'r' if v < 1.02 or name not in ('delt', 'fore', 'haunch') else 'i'
def furry(v): return 'k' if v < .1 else 'w' if v < .62 else 'u'
def colour(lv, st, i, facing, own, name, v, p, x, y):
    n, f, q = st or (0, 0, 0); c = None
    if name == 'roll': c = ('r' if lv == 3 and facing == 'down' else 'i') if v < .3 else 'e'
    elif name == 'nail': c = 'W'
    elif name in ('claw', 'nose'): c = own()
    elif name == 'paw': c = 'w' if v > .2 else 'k'
    elif name in ('fold', 'pelt', 'sleeve'): c = furry(v + (.2 if name == 'sleeve' else 0))
    elif name in ('leg', 'haunch', 'tail', 'tailtip'): c = flesh(v, f, name, p) if n < 0 else furry(v)
    elif lv == 2: c = flesh(v, f, name, p) if name == 'fore' else furry(v) if name in ('arm', 'body', 'mane', 'tuft') else own()
    elif name in FLESH or name in ('body', 'mane', 'head', 'cheek', 'ear', 'jaw', 'muzzle', 'brow'): c = flesh(v, f, name, p)
    else: c = own()
    SEEN[x - 32, y - 46] = (name, c); return c
def head(px, view, jaw, lv, st):                     # level 3: ears, crown and nape are bare too, the fur ends in a cut over the brow; the face stays
    if lv == 2: return px
    n = st[0] if st else 0; t = dict(zip('EDPQi', 'uwuwi')) if n >= 14 else dict(zip('EDPQi', 'rwrww')); return {q: 'w' if view == 'back' and n < 14 and q[1] > -1 and c in 'PQ' and (q[0] == 0 or abs(q[0]) == 3 + (q[1] > 4)) else t.get(c, c) for q, c in px.items()}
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
            if n in FLESH and (x, y) not in H and px.get((x, y)) == c and c in 'rie':
                for q in ((x + 1, y), (x, y + 1)):
                    if (m := near.get(q, (n,))[0]) in FLESH and m != n and q not in H: px[x, y] = 'r' if f == 3 else 'w'
    clean(px, H, 'rwuie', 4 if lv == 3 else 3)
    if lv == 3 and f != 3:                           # pale sinews: along the arm, down the neck, both sides of the spine
        for s, sh, e, h in ((-1, F.rs, F.re, F.rh), (1, F.ls, F.le, F.lh)):
            sinew(px, F, S, dep, H, sh + V(s * 3.4, .6, 1.4), sh + (e - sh) * .62 + V(s * 2.4, .4, 0), 'e'); sinew(px, F, S, dep, H, e + (h - e) * .3 + V(s * 1.8, .7, .3), h + V(s * .9, 0, 1.4), 'e')
            if view == 'back': a, b = (F.T(V(s * 2.4, y, z)) * V(1, Q, 1) for y, z in ((.4, 24.2), (-3.4, 19.4))); sinew(px, F, S, dep, H, a, b, 'e')
def clean(px, H, of, least):                         # no lone bits: a spot smaller than least px takes the colour round it
    seen = set()
    for q in list(px):
        if q in seen or q in H or px[q] not in of: continue
        c = px[q]; spot = [q]; seen.add(q); edge = []
        for x, y in spot:
            for a, b in N4:
                u = (x + a, y + b)
                if px.get(u) == c and u not in H: u in seen or (seen.add(u), spot.append(u))
                elif px.get(u, 'k') in of and u not in H: edge.append(px[u])
        if len(spot) < least and edge: px.update(dict.fromkeys(spot, max(sorted(set(edge)), key=edge.count)))
TUFT = ({(0, 0): 'n', (1, 0): 'n', (2, -1): 'b', (3, -2): 'b', (1, -1): 'b', (0, 1): 'n', (-1, 1): 'n'}, {(0, 0): 'n', (1, 0): 'b', (2, 0): 'b', (0, 1): 'n', (-1, 2): 'n', (3, -1): 'b'}, {(0, 0): 'b', (1, 1): 'n', (0, 1): 'n', (-1, 0): 'b', (2, 2): 'n'})
BROWN = dict(n='w', b='u')
def clear(me, px, x, y):                             # nothing of ours on the 20 x 14 px round his head
    if not me.F or me.hidden: return px
    a, b, _ = me.F.S(me.F.head.c); a += me.x - x; b += me.y - me.lift - y; return {q: c for q, c in px.items() if abs(q[0] - a) > 11 or abs(q[1] - b) > 8}
def smear(me, h, sw):                                # the claws' way in his own stuff. 2: white claws that run out red; 3: torn strips of flesh round a pale sinew, threads hang off them
    out = {}; l3 = me.level == 3
    for (x, y), c in sw.items():
        core = all((x + a, y + b) in sw for a, b in N4)
        if c == 'b' and (x * 2 + y) % 5 == 0: continue
        out[x, y] = (('e' if core else 'r') if c == 'W' else 'r' if c == 'y' else 'w') if l3 else 'W' if c == 'W' else 'e' if c == 'y' else 'r'
    if l3:
        for (x, y), c in sw.items():
            if c != 'W' and x % 5 == 2 and (x, y + 1) not in sw:
                for j in range(1, 3 + (x // 5) % 3): out.setdefault((x - me.f * (j // 2), y + j), 'r' if j < 3 else 'w')
    return out
class Hair(Piece):                                   # a tuft let go by the hide: thrown, then it sinks, swaying
    def step(s): super().step(); s.vu = max(s.vu, -1.1); s.vx *= .93; s.x += 0 if s.down else math.sin(s.t * .3 + s.seed) * .3
    def draw(s, sc):
        if s.lie > s.rest or s.lie > 6 and s.t % 4 < 2: return
        k = int((s.t - s.lie) * s.spin) % 4; sc.put(Cell(clear(s.me, {((x, y), (-y, x), (-x, -y), (y, -x))[k]: c for (x, y), c in s.px.items()}, s.x, s.y - s.up)), s.x, s.y, lift=s.up, shadow=False, z=s.z)
def shed(me, n, power, x=0, up=16, way=0):           # n tufts off the edge of the hide
    for i in range(n):
        a = math.radians(random.uniform(20, 160) if not way else 90 - way * random.uniform(20, 75)); p = power * random.uniform(.5, 1); q = TUFT[random.randrange(3)]; t = {k: BROWN[c] for k, c in q.items()}
        h = Hair(ink(t), me.x + x + random.uniform(-4, 4), me.y - 2, up + random.uniform(-4, 4), math.cos(a) * p, 0, math.sin(a) * p, .17, random.choice((-.12, .12)), 15, 0, z=-1); h.seed = i; h.me = me; me.c.pieces.append(h)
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
    m = me.mind; m['k'] = m.get('k', 14) + 1 if me.calm and not me.vx else 0; k = m['k'] % 72; n = 0 if k < 16 else min(2, (k - 16) // 14) if k < 62 else 0
    f = 3 if m.get('hot', -9) > me.c.t else 1 if 62 <= k < 65 or me.vx and m.get('band', 0) % 3 == 0 else 2 if 65 <= k < 68 or me.vx and m.get('band', 0) % 3 == 1 else 0
    if me.calm and k == 62: shed(me, 3, 1.4, -9 * me.f if me.dir in ('left', 'right') else random.choice((-10, 10)), 24)
    me.st = (n, f, 0)
CLIMB = ((24, 0), (36, 3), (44, 2.6), (56, 6), (64, 5.6), (76, 10), (83, 9.7), (94, 15), (108, 15), (110, 11), (112, 4), (114, 0), (999, 0))
def climbed(me):                                     # 3: the pelt climbs in pulls, slips back a little each time; still too long and it has him, then he tears it down
    m = me.mind; c = me.c; t = c.t; n0 = m.get('n', 0); still = me.calm and not me.vx and me.lift == 0
    if 'n!' in m: n = m['n!']                        # a scene holds it
    elif still: m['k'] = (m.get('k', -1) + 1) % 150; k = m['k']; n = float(np.interp(k, [a for a, _ in CLIMB], [b for _, b in CLIMB]))
    else: m['k'] = 0; n = max(0, n0 - 5)
    if n0 >= 5 and n < n0 - 2.2 and t - m.get('torn', -99) > 12: m['torn'] = t; m['hot'] = max(t + 2, m.get('hot', 0)); 'n!' in m or shed(me, 2 + round(n0 / 5), 2.4, -7 * me.f if me.dir in ('left', 'right') else random.choice((-10, 10)), 18); c.dust(me.x - 9 * me.f, me.y, 5, me.f)
    m['n'] = n; hot = m.get('hot', -9) > t or still and 'n!' not in m and 108 <= m['k'] < 110
    if me.vx and abs(me.vx) > 2.6: q = 3 + (0, 2, 1, 2)[t // 2 % 4]
    elif me.vx or m.get('way') is not None and me.y != m['way']: q = 1 + t // 6 % 2
    else: q = 0
    m['way'] = me.y; walk = q and me.lift == 0; band = m.get('band', 0) % 3
    me.st = (round(n), 3 if hot else (1, 2, 0)[band] if walk else 0, q)
    if walk and q < 3 and 'n!' not in m: dragged(me)
    if q > 2 and n >= 0 and t % 6 == 0: shed(me, 1, .8, -11 * me.f, 15)
def blow(me, foe, way, size):                        # his strands are drawn taut and one lets go: a cord whips past the foe the way the blow went, curls up, is gone
    m = me.mind; m['hot'] = me.c.t + 2; c = me.c; t0 = c.t; n = me.level - 1; x0 = foe.x + way * 3; y0 = foe.y + 3; up = foe.high * 1.7 + foe.lift + 2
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
            sc.put(Cell(clear(me, ink(px), x0 + way * k * .5, y0 - up - h + 4), True), x0 + way * k * .5, y0, lift=up + h - 4, shadow=False, z=4)
    c.each.append(d); shed(me, me.level, 1.5, -10 * me.f, 12)
HAUL = Pose(tilt=-16, squat=3, chest=(0, -3, -1), head=(0, -1.5, 1), pitch=-15, jaw=1, rh=(7, 7, 1.8), lh=(8, 10, 6), rf=(5, -6, 0), lf=(5, -3, 0), mane=1.3)
SUNK = Pose(tilt=12, squat=6, chest=(0, -1, -7), head=(0, 0, -1), pitch=15, rh=(7, 8, 1.8), lh=(7, 10, 1.8), rf=(5, -5, 0), lf=(5, -3, 0))
HIGH = Pose(tilt=-46, rh=(10, 7, 11), lh=(10, 13, 17), rd=(.3, .8, -.5), ld=(.2, 1, .1), chest=(0, -2, 1), head=(0, 1, 0), pitch=-15, jaw=1, rf=(5, -6, 0), lf=(5, -3, 0))
SLAM = Pose(tilt=20, squat=3, rh=(5, 13, 1.8), lh=(6, 15, 1.8), chest=(0, 3, -5), rf=(5, -7, 0), lf=(5, -4, 0), jaw=1)
def disc(px, a, b, r, q, fn):                        # a limb of the loose hide: a stroke from a to b, r thick at a, q at b
    n = max(1, round(math.dist(a, b) * 2))
    for j in range(n + 1):
        k = j / n; x, y, w = a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k, r + (q - r) * k
        for u in range(math.floor(x - w), math.ceil(x + w) + 1):
            for v in range(math.floor(y - w), math.ceil(y + w) + 1):
                if (u - x) ** 2 + (v - y) ** 2 <= w * w: px[u, v] = fn(((u - x) + (v - y) * 1.6) / (w + .1))
def thrown(ang, flip, limp):                         # the whole pelt in the air: ang how far it has turned, flip 1 its fur to us, -1 its raw side, limp how its ends hang
    c, s = math.cos(math.radians(ang)), math.sin(math.radians(ang)); wide = max(.6, abs(flip)); px = {}; fur = flip > 0
    at = lambda a, b: (a * c - b * wide * s, a * s + b * wide * c + limp * (a / 8) ** 2 * 3)
    skin = (lambda v: 'u' if v < -.25 else 'w') if fur else (lambda v: 'e' if v < -.2 else 'i'); limb = (lambda v: 'u' if v < -.5 else 'w') if fur else (lambda v: 'i')
    disc(px, at(-8, 0), at(-14, 1.5), 1.6, .8, limb); paw = at(11, 10)
    for a, b, r, q in ((at(-5, 3), at(-10, 8), 2.4, 1.5), (at(-5, -3), at(-10, -8), 2.4, 1.5), (at(5, 3), paw, 2.3, 1.6), (at(5, -3), at(8, -8), 2.3, 1.5)): disc(px, a, b, r, q, limb)
    for b in (-3.4, 0, 3.4): disc(px, at(7, b), at(11 - abs(b) * .4, b * 1.2), 1.4, .6, lambda v: 'e' if fur else 'r')
    for j in range(17): a = j - 8; disc(px, at(a, -2.6), at(a, 2.6), 2.4 - .5 * (abs(a) > 5) + .5 * (j % 5 == 1), 2.4 - .5 * (abs(a) > 5) + .5 * (j % 4 == 2), skin)
    if not fur: disc(px, at(-6, 0), at(6, 0), .7, .7, lambda v: 'r')
    for o in (-1.3, 1.3): px[round(paw[0] + o), round(paw[1] + 1.6)] = 'W'
    return ink(px)
def lying(h, L, reach, f, mid=0.):                   # on the ground: h how high its middle stands, L how long, reach how far the empty foreleg feels ahead, f its way
    px = {}; top = lambda x: 2.4 + h * max(0, math.cos(math.pi * max(-.5, min(.5, (x - mid) / L)))) ** 1.2 + (x % 4 == 1) * .8; e = L / 2; disc(px, (-e, -1), (-e - 5, .4), 1.6, .8, lambda v: 'w'); disc(px, (-e + 4, -.5), (-e - 1, 1.5), 1.8, 1.2, lambda v: 'w')
    for x in range(-round(e), round(e) + 1):
        t = top(x) * (1 if abs(x) < e - 1 else .6); low = 2 if x % 5 < 2 else 1
        for y in range(-round(t), low + 1): px[x, y] = 'e' if y == low else 'i' if y == low - 1 and x % 5 < 2 else 'u' if (y + t) < 1.6 + t * .3 - x * .12 else 'w'
        if h > 4 and x in (round(mid - L * .2), round(mid + L * .22)):
            for y in range(-round(t * .6), 0): px[x + (y > -3), y] = 'k'
    for b in (-2, 0): disc(px, (e - 1, b), (e + 2.4 + b * .6, b + .6), 1.1, .5, lambda v: 'e')
    disc(px, (e - 3, 0), (e + reach, .6), 2.0, 1.6, lambda v: 'u' if v < -.4 else 'w'); x = round(e + reach + 2)
    for y in (-1, 1): px[x, y] = px[x + 1, y] = 'W'
    return ink({(a * f, b): c for (a, b), c in px.items()})
def PEAK(level):                                     # the hide takes him whole and drags him down; he bursts out of it raw to the tail, throws it over a crab, comes down on both; it crawls back to him
    c = Stage(176, 100); me = Wolf(c, 52, 66, level); m = me.mind; a = Foe(c, 178, 67); a.speed = 1.5; a.way = (102, 67); H = {}
    def climb(a, b, n, how='both'):
        for i in range(n): m['n!'] = lerp(a, b, EASE[how]((i + 1) / n)); yield
    def loose_hide(sc, t):
        if H: sc.put(Cell(H['px']), H['x'], H['y'], lift=H.get('up', 0), shadow=H.get('up', 0) > 3, z=H.get('z', 1))
    c.each.append(loose_hide)
    def fly(n):
        x0, x1 = me.x - 8, 102
        for i in range(n): k = (i + 1) / n; H.update(px=thrown(-65 + 425 * k, math.cos(k * math.tau) + .01, .5 + math.sin(k * math.pi)), x=lerp(x0, x1, k), y=67, up=30 * (1 - k) + 8 * k + 110 * k * (1 - k), z=5); yield
        a.hidden = True; H.update(up=0, z=-1); c.dust(94, 68, 6, -1); c.dust(110, 68, 6, 1); i = 0
        while 'flat' not in H: H['px'] = lying(8 + 1.6 * math.sin(i * 1.1), 20 + (i // 3 % 2), 2 + (i // 4 % 2), 1, 3 * math.sin(i * .8)); i += 1; yield
        for h in (1, 3.4, 2.4, .8, .4): H['px'] = lying(h, 23, 3, 1); yield
    def crawl(to, n):                                # hunches, reaches, drags itself after
        x0 = H['x']; go = 4
        for i in range(n): q = i / n * go; k = q % 1; w = math.sin(k * math.pi); H.update(px=lying(6.5 * w, 21 - 8 * w, 6 - 5 * w, -1), x=lerp(x0, to, (int(q) + EASE['both'](k)) / go), y=67); yield
        for i in range(4): H.update(px=lying(5 + 3.4 * i, 15 - i, 3, -1, 1.5), x=to - 2 * i, z=3); yield
        H.clear(); m['n!'] = 0
    def s():
        m['n!'] = 0; yield from me.stand(10); c.go(climb(0, 5, 9)); yield from me.stand(9)
        c.go(climb(5, 9, 8, 'out')); yield from me.play(Key(HAUL, 5, -3)); yield from me.play(Key(Pose(HAUL, tilt=-10, jaw=.3), 5, 1, 'both'))
        c.go(climb(9, 15, 9, 'out')); yield from me.play(Key(Pose(HAUL, tilt=-20, roll=8), 5, -2)); yield from me.play(Key(SUNK, 8, 4, 'into')); c.dust(me.x + 8, me.y, 6, 1); c.dust(me.x - 8, me.y, 6, -1); yield from me.play(Key(Pose(SUNK, squat=7), 4)); me.tremble = 1; yield from me.play(Key(Pose(SUNK, squat=8, jaw=.3), 7, 0, 'into')); me.tremble = 0
        m['n!'] = -1; m['hot'] = c.t + 3; c.go(fly(15)); yield from me.play(Key(HIGH, 3, 0, 'line')); c.stop = 2; c.jolt = 5; yield from me.play(Key(Pose(HIGH, tilt=-50, pitch=-30), 9)); yield from me.play(Key(Pose(HIGH, tilt=-40), 5, 0, 'both')); yield from me.play(Key(COIL, 8, -2, 'both'))
        yield from me.play(Key(HIGH, 6, 20, 'line', lift=9)); yield from me.play(Key(SLAM, 3, 11, 'into', 'r', lift=0)); H['flat'] = 1; c.thud(me.x + 15, me.y + 2, 1.5); c.stop = 2; c.jolt = 5; m['hot'] = c.t + 2; a.hidden = False; a.x += 9; shatter(c, a, 6, 1.8, None, 1.9, 50, 3, 1.6)
        yield from me.play(Key(SLAM, 8)); yield from me.settle(5); H.pop('flat'); c.go(crawl(62, 27)); yield from me.go(52 - me.x, speed=2.4); yield from me.stand(1)
        while H: yield
        yield from me.play(Key(HAUL, 4, 2)); yield from me.play(Key(me.rest, 6, -2, 'both')); me.dir = 'right'; me.calm = True; yield from me.stand(20)
    return c.film(s(), n=170)
