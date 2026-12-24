# hatched.py: he climbs out of his own hide. level 2: his back has split, one new wing is out, the other still sticks in a sack of old skin;
# level 3: out, four wings, and when he bolts his old hide stays standing where he stood, then caves in. DRAKE_LOOK=hatched python3 build.py show_levels
# st at 3: (0 him, open L R in twentieths, raised L R in 3 degrees, late in a turn in 4 degrees, dry 0 to 9, lash); at 2: (0, open, raised, how far the stuck wing strains 0 to 4, lash, turned to us in 10 degrees); (9 the hide, 1 its wings alone 2 the rest)
from scene import *
import numpy as np
import skulls
from drake import unit, around, turn2, cr, bend as hem_
FORM = {2: Form(1.6, head=2), 3: Form(2.45, head=3)}
mat('old', 'kwuu', .5, True); mat('oldfar', 'kww', .9, True); mat('free', 'kwww', .8); mat('freefar', 'kk', .9); mat('gap', 'kk', 1); mat('thumb', 'kus', .9)
REST = {2: (0, 14, 2, 0), 3: (0, 8, 8, 0, 0, 0, 0)}
I = lambda o, *v: float(np.interp(o, (0, .4, 1), v))

def free(B, F, s, o, e, b, P, size=1, lit=False):                      # one of the new wings: root on the back, elbow, wrist with its claw, three long fingers
    side = 'L' if s > 0 else 'R'; far = F.arms[side].far and not lit; k = F.k; q = F.q; phi = math.radians(12 + 62 * q); tr = F.f['trunk'][2]
    h = around(V(s * math.cos(phi), -math.sin(phi), 0), V(0, 0, 1), b); lean = P.tilt * .5; h, up = (V(v[0], *turn2(v[1], v[2], lean)) for v in (h, V(0, 0, 1)))
    root = F.T((s * 2.8 * k, tr[1] - 4 * k + (7 * k if far else 0), tr[2] + tr[3] - 1.6 * k)); e += 2 if far else 0
    at = lambda a, l: (h * math.sin(math.radians(a - e)) + up * math.cos(math.radians(a - e))) * l * k * size
    el = root + at(I(o, 44, 66, 60), I(o, 7, 7, 8)); wr = el + at(I(o, -14, 14, 36), I(o, 7, 7.5, 15))
    tips = [wr + at(I(o, *a), I(o, *l)) for a, l in (((150, 80, 58), (15, 22, 31)), ((165, 112, 92), (17, 23, 33)), ((178, 146, 128), (15, 20, 27)))]
    F.new = getattr(F, 'new', {}); F.new[f'new{side}'] = tips[0]; n = f'new{side}'; sk, bo, li = ('freefar', 'farbone', 'dim') if far else ('free', 'bone', 'limb'); fl = root - h * 1 * k - up * 1 * k if lit else F.T((s * 2 * k, F.f['trunk'][1][1] - 1 * k, F.f['trunk'][1][2] + 2 * k))
    B.tube(f'{n}arm', [(*root, 2.6 * k), (*el, 2 * k), (*wr, 1.5 * k)], li, f'{n}arm', 4)
    for j, (a, c) in enumerate(zip(tips, tips[1:])): B.skin(f'{n}skin{j}', wr, hem_(a, c, wr, .2), sk, n, .6, -.7, j)
    B.skin(f'{n}skin2', wr, hem_(tips[2], fl, wr, .22) + [root], sk, n, .6, -.7, 2); B.skin(f'{n}skin3', el, [fl, root], sk, n, .6, -.7, 3)
    for j, t in enumerate(tips): B.tube(f'{n}bone{j}', [(*wr, 1.0), (*((wr + t) * .5 + up * 1.2 * k), .95), (*t, .5)], bo, n, 3)
    B.thorn(f'{n}thumb', wr, up * .9 + F.D((0, .7, 0)) * q + V(-s * .35, 0, 0) * (1 - q), 5 * k, 1.1, 'thumb' if not far else 'farbone', f'{n}thumb')

def pod(B, F, s, j, P):                             # at level 2 the other wing still sticks in the old hide: a shut bud, torn open at the top, its claw already through
    side = 'L' if s > 0 else 'R'; k = F.k; q = F.q; phi = math.radians(16 + 58 * q); tr = F.f['trunk'][2]; far = F.arms[side].far; n = f'pod{side}'; li, sk, bo, old = ('dim', 'freefar', 'farbone', 'oldfar') if far else ('limb', 'free', 'bone', 'old')
    h = V(s * math.cos(phi), -math.sin(phi), 0); up = V(0, 0, 1); root = F.T((s * 2.8 * k, tr[1] - 4 * k + (5 * k if far else 0), tr[2] + tr[3] - 2.4 * k)); e = math.radians(j * 5)
    def at(x, z): x, z = x * math.cos(e) + z * math.sin(e), z * math.cos(e) - x * math.sin(e); return root + (h * x + up * z) * k * 1.12
    w = at(3.4, 11.5 + j * .5); t = at(9 + j * 1.2, 20 + j * .8); B.tube(f'{n}arm', [(*at(1.6, 5), 2 * k), (*w, 1.9 * k), (*at(5.8 + j * .5, 16 + j * .6), 1.5 * k), (*t, .5)], li, f'{n}w', 4); B.thorn(f'{n}claw', w - h * .8 * k, up - h * .25, 4.6 * k, 1.1, 'thumb', f'{n}claw')
    B.skin(f'{n}skin', w, [t, at(8.6 + j, 14.6), at(10 + j, 11.5), at(7.6, 8.6), at(5, 6)], sk, f'{n}w', .6, -.7, 0); B.tube(f'{n}bone', [(*w, 1.1 * k), (*at(10 + j, 11.5), .5)], bo, f'{n}w', 3)
    B.tube(f'{n}sack', [(*at(0, 0), 3 * k), (*at(1.6, 4.5), 3.7 * k), (*at(3.2, 9), 2.9 * k)], old, n, 5)
    for a, b, l in ((-.8, .8, 5), (1, .5, 6)): B.thorn(f'{n}lip{l}', at(3.2 + a * 1.8, 8), h * a + up * b, l * k, 1.8 * k, old, n)

def plates(B, F):                                   # what is left of the old hide: a few torn plates, their ends lifted, red under them
    k = F.k; tr = F.f['trunk']; line = [F.T((0, y, z + r * .7)) for _, y, z, r in tr]
    B.tube('gap', [(*p, r * k) for p, r in zip(line, (.6, 1.8, 2.2, 1.6))], 'gap', 'gap', 4)
    for j, s, l in ((1, 1, 5), (1, -1, 6), (3, 1, 6)): B.thorn(f'lip{j}{s}', line[j] + F.D((s * 2.2 * k, 0, -.6 * k)), F.D((s * .7, -.9, .8)), l * k, 2.2 * k, 'old', f'lip{j}{s}')
    for j, s, l in ((1, 0, 6), (3, 0, 6)):
        a, b = F.neckline[j], F.neckline[j + 1]; ax = unit(b[:3] - a[:3]); u = unit(V(0, 0, 1) - ax[2] * ax); B.thorn(f'scute{j}', a[:3] + u * (a[3] - 1.2 * k), u * .75 - ax, l * k, 2.4 * k, 'old', f'scute{j}')

def lash(me):                                        # the tail blow: the tail straight and long as a whip, laid on the foe while his rump looks there -> one whole number for st
    p = me.p; m = me.mind
    if me.calm or p.squat < 3 or abs(p.tail[2]) < 12 or not (p.spin < 20 and p.spin > -300): m['whip'] = None; return 0
    y = math.radians(drake.YAW[me.dir] + p.spin); best = None
    for f in me.c.foes:
        dx, dy = f.x - me.x, f.y - me.y; o, w = dx * math.cos(y) - dy * math.sin(y), dx * math.sin(y) + dy * math.cos(y); a = math.degrees(math.atan2(o, -w)); l = math.hypot(dx, dy)
        if not f.hidden and abs(a) < 80 and l < 62 * me.k and (best is None or l < best[1]): best = a, l
    a, l = best or (32, 34 * me.k); q = m.get('whip') or (32, 26 * me.k); q = m['whip'] = (q[0] + (a - q[0]) * .75, q[1] + (l - q[1]) * .7); return (round(q[0] / 8) + 12) * 24 + round(q[1] / 3)
def whip(B, F, n):
    a, l = math.radians((n // 24 - 12) * 8), n % 24 * 3; k = F.k; r = F.tailline[0]; d = V(math.sin(a), -math.cos(a), 0); back = V(0, -1, 0); t = B.get('tail'); pts = []
    for u in (0, .2, .42, .64, .84, 1): g = V(*r[:3]) * (1 - u) + (d * l + V(0, 0, 7 * k)) * u + (back * l * .25 + V(0, 0, 3 * k)) * u * (1 - u) * 2; pts.append((*g, lerp(3.4 * k, .5, u ** .8)))
    t.pts = np.array(pts, float); t.steps = 5; t.mat = 'limb'; F.tail = t.pts[-1, :3]; F.tailline = t.pts
def mass(B, F, lv, i, P):
    st = P.st or REST[lv]; n = {2: 4, 3: 7}[lv]
    if st[0] != 9 and len(st) > n and st[n]: whip(B, F, st[n])
    if st[0] == 9:
        husk3d(B, F, P); own = lambda n: n[:3] == 'arm' or n[:4] in ('skin', 'spar', 'claw')
        if len(st) > 1: B.p = [p for p in B.p if own(p.name) == (st[1] == 1)]
        if len(st) > 1 and st[1] == 1: F.heads = []
        if len(st) > 1 and st[1] == 2: F.arms['L'].planted = F.arms['R'].planted = False
        return
    if lv == 3:
        for s, o, e in ((1, st[1], st[3]), (-1, st[2], st[4])): free(B, F, s, o / 20, e * 3, st[5] * 4, P)
        return
    B.drop('mane'); plates(B, F); free(B, F, -1, st[1] / 20, st[2] * 3, st[5] * 10 if len(st) > 5 else 0, P, .88, True); pod(B, F, 1, st[3], P)

def husk3d(B, F, P):                                # the empty hide: his old shape, open down the back
    k = F.k; tr = F.f['trunk']; line = [F.T((0, y, z + r * .75)) for _, y, z, r in tr] + [F.neckline[3, :3] + (0, 0, 2.6 * k)]
    B.tube('gap', [(*p, r * k) for p, r in zip(line, (1, 2.4, 3, 3, .8))], 'gap', 'gap', 4)
    for j in range(1, 4):
        for s in (1, -1): B.thorn(f'lip{j}{s}', line[j] + F.D((s * 2.6 * k, 0, 0)), F.D((s * .8, -.35, 1)), (4 + j % 2 * 2) * k, 1.8 * k, 'old', f'lip{j}{s}')

def wing(w, F, lv, st, i):
    st = st or REST[lv]
    if st[0] == 9: w.holes = {0: ((.5, .6, .2, .16),), 1: ((.45, .7, .16, .12),), 2: ((.5, .6, .2, .14),)}; w.hem = lambda k, t: .16 * (int(t * 7 + k) % 2)
    if lv == 2: w.tips = [w.tips[0], *w.tips[2:]] if len(w.tips) > 3 else w.tips; return
    g = (1 - w.open) * (.8 if st[0] == 9 else 1)                                   # at 3 the walking pair is folded tight: below legs, above wings
    if g < .05: return
    u = unit(w.wr - w.el); out = V(w.side * .8, -.5, 0) * (1 - F.q) + V(0, -1, 0) * F.q; out = unit(out - (out @ u) * u); n = len(w.tips)
    for j, t in enumerate(w.tips):
        x = j / max(1, n - 1); a = math.radians(128 + 34 * x); l = (14 + 7 * x) * F.k; p = w.hub + (u * math.cos(a) + out * math.sin(a)) * l; w.tips[j] = t + (p - t) * g
    if g > .6: w.spar = [w.spar if isinstance(w.spar, str) else 'bone', None, None, w.spar] if n > 2 else w.spar

def colour(c, part, m, v, p, lv, st, i, x, y):
    st = st or REST[lv]
    if lv == 3 and len(st) > 6 and st[6] and c == 'r':
        return 'u' if p[1] < -30 + st[6] * 7 + (abs(int(p[0] + p[2])) % 4) else None

def head(face, view, jaw, lv, st, size):
    H = {2: dict(front=[(2.6, -2, 1.5), (5.6, -5, 1.3), (6, -8, .9)], side=[(1.4, -2.6, 1.5), (-3, -5, 1.2), (-6, -6, .9)]), 3: dict(front=[(2.6, -3.4, 1.6), (5.4, -8, 1.3), (6, -13, .9), (4.6, -17, .4)], side=[(1.4, -4, 1.7), (-4, -7, 1.4), (-10, -8.6, .9), (-16, -8, .4)])}[lv]
    if view in ('front', 'quarter', 'back'):
        for s in (-1, 1): skulls.horn(face, [(s * x * (.7 if view == 'quarter' and s > 0 else 1), y, r) for x, y, r in H['front']], *'Hh', under=view != 'back')
    else:
        skulls.horn(face, [(x * .9 + 3, y - 1, r * .8) for x, y, r in H['side']], 'h', 'h', under=True); skulls.horn(face, H['side'], *'Hh')
    return face

def paint(px, F, S, dep, lv, i, P, view):
    if not (P.st and P.st[0] == 9): F.at.update({n: S(p)[:2] for n, p in F.new.items()})

def live(me):
    m = me.mind; t = me.c.t; m.setdefault('stood', (me.x, me.y, me.dir)); v = math.hypot(me.vx, me.vy); yaw = drake.YAW[me.dir] + me.p.spin; d = (yaw - m.get('yaw', yaw) + 180) % 360 - 180; m['yaw'] = yaw
    if v > 12: v = 0                                # set to another place, not run
    if not me.calm: m['since'] = t + 1
    still = (t - m.get('since', 0)) % 144            # his airing starts from when he came to rest
    if me.level == 2:
        p = me.p; q = m.setdefault('wing', [.7, 6.]); clap = t - m.get('clap', -99); c = still
        o, e = .7 + .05 * math.sin(c / 48 * math.tau), 6 + 2 * math.sin(c / 48 * math.tau)                      # still wet: he spreads it, it shakes, sinks, is pulled up again
        if me.calm: u = EASE['both'](max(0, min(1, (c - 40) / 14))) * (1 - EASE['both'](max(0, min(1, (c - 74) / 10)))); w = math.sin(max(0, min(1, (c - 74) / 34)) * math.pi); o += .3 * u - .22 * w; e += 10 * u + (3 if u > .9 and c % 4 < 2 else 0) - 16 * w
        elif max(p.ro, p.lo) > .3 or p.tilt < -18: o, e = 1, 18
        elif v > 1.9: g = math.cos(me.ph * math.tau); o, e = .5 + .25 * g, -12 + 26 * g
        elif v > .2: e = 3 + 7 * math.sin(me.ph * math.tau)
        if clap < 11: o, e = (1, 30) if clap < 2 else (1, -46) if clap < 6 else (.6, -16)
        k = .5 if clap < 11 or not me.calm else .35; q[0] += (o - q[0]) * k; q[1] += (e - q[1]) * k
        kick = lambda s: (0, 1, 3, 4, 3, 1, 2, 3, 2, 1, 0)[c - s] if 0 <= c - s < 11 else 0; j = max(kick(12), kick(100), kick(122)) if me.calm else (2, 4, 3, 1)[t // 3 % 4] if clap < 12 or v > 1.9 else 1 + t // 5 % 2
        def seen(b): y = math.radians(yaw); f = math.radians(12 + 62 * abs(math.sin(y))); h = around(V(-math.cos(f), -math.sin(f), 0), V(0, 0, 1), b); return abs(h[0] * math.cos(y) + h[1] * math.sin(y))
        b = 0 if seen(0) > .5 else min((b for b in range(-60, 61, 10) if seen(b) > .5), key=abs, default=0)      # never edge on to us in a turn
        me.st = (0, round(q[0] * 20), round(q[1] / 3), j, lash(me), b // 10); fall(me, v); return
    p = me.p; q = m.setdefault('wing', [[.4, 0.], [.4, 0.], [0., 0.], [0., 0.], 0.])
    clap = t - m.get('clap', -99); air = max(p.ro, p.lo) > .3 or p.tilt < -18; hz = (p.rh[2] + p.lh[2]) / 2
    for j in (0, 1):
        c = (still - 3 * j) % 144; o, e = .4 + .05 * math.sin(c / 48 * math.tau), 1.5 * math.sin(c / 48 * math.tau)
        if me.calm and 'left' != m.get('no'):                                  # he airs them once: open slowly, shiver, shut by a third
            u = EASE['both'](max(0, min(1, (c - 42) / 16))) * (1 - EASE['both'](max(0, min(1, (c - 86) / 18)))); o += .4 * u; e += 12 * u + (3 if u > .9 and c % 4 < 2 else 0)
            o -= .16 * math.sin(max(0, min(1, (c - 28) / 14)) * math.pi)
        elif air: o, e = 1, (hz - 24) * 1.5 if max(p.ro, p.lo) > .3 else 14
        elif v > 1.9: g = math.cos(me.ph * math.tau); o, e = .5 + .3 * g, -14 + 34 * g
        elif p.jaw > .6 or p.squat > 5: o, e = .75, 14
        elif v > .2: o, e = .34, -4 + 7 * math.sin(me.ph * math.tau + j * math.pi)
        if clap < 11: o, e = (1, 34) if clap < 2 else (1, -62) if clap < 6 else (.6, -20)
        if 'force' in m: o, e = m['force'][j] if isinstance(m['force'], list) else m['force']
        k = .55 if clap < 11 or air else .3 if not me.calm else .5
        q[j][0] += (o - q[j][0]) * k; q[2 + j][0] += (e - q[2 + j][0]) * k
    q[4] = max(-56, min(56, (q[4] - d) * .8)); q[4] = 0 if abs(q[4]) < 3 else q[4]
    me.st = (0, round(q[0][0] * 20), round(q[1][0] * 20), round(q[2][0] / 3), round(q[3][0] / 3), round(q[4] / 4), m.get('dry', 0), lash(me))
    m['fast'] = m.get('fast', 0) + 1 if v > 1.9 else 0
    if v < .3: m['stood'] = (me.x, me.y, me.dir)
    ran = m.get('ph', me.ph) != me.ph and v > 1.7; leapt = me.lift > 0 and p.tilt > 0 and 4 < p.squat < 6.5 and min(p.rh[1], p.lh[1]) > 2; m['ph'] = me.ph
    if (ran or leapt) and t - m.get('left', -999) > 150: m['left'] = t; husk(me, *m['stood'])

LEAF = [{(x, y): c for y, r in enumerate(rows) for x, c in enumerate(r) if c != '.'} for rows in (('.kkk.', 'kuuuk', 'kwuk.', '.kk..'), ('.kk.', 'kuuk', '.kwk', '..k.'), ('kkkk.', 'kuuuk', '.kkk.'), ('..kk', '.kuk', 'kwuk', 'kkk.'))]
RAG = [{(x, y): c for y, r in enumerate(rows) for x, c in enumerate(r) if c != '.'} for rows in (('.kkkk..', 'kuuuukk', 'kuwuuuk', '.kkwuk.', '...kk..'), ('..kkk.', '.kuuk.', 'kuuwk.', 'kuukuk', '.kwuuk', '..kkk.'), ('.kk.kk.', 'kuukuuk', 'kwuuuk.', '.kkkk..'), ('.kkk..', 'kuuuk.', 'kuwuuk', '.kuuk.', '..kk..'))]
def flake(c, x, y, up, vx=0, vy=0, vu=0, big=0):     # a scale of dry hide as big as a leaf: rocks down, lies, shrivels
    s = dict(x=x, y=y, up=up, vx=vx, vy=vy, vu=vu, t=0, low=0, r=random.randrange(4), w=random.random() * 6)
    def d(sc, t):
        if s['low'] > 29: return
        s['t'] += 1
        if s['up'] > 0: s['vu'] = max(-.75, s['vu'] - .16); s['up'] = max(0, s['up'] + s['vu']); s['vx'] *= .93; s['vy'] *= .93; s['x'] += s['vx'] + math.sin(s['t'] * .22 + s['w']) * .75; s['y'] += s['vy']; g = (RAG if big else LEAF)[(s['r'] + s['t'] // 6) % 4]
        else: s['low'] += 1; g = RAG[2] if big and s['low'] < 16 else LEAF[2] if s['low'] < 24 else {(0, 0): 'k', (1, 0): 'u', (2, 0): 'k'}
        sc.put(Cell(g, True), s['x'] - 2, s['y'], lift=s['up'] + 2, shadow=False, z=.7)
    c.each.append(d)
def fall(me, v):                                     # level 2 loses his hide in scales: only while he walks or runs
    if v >= .3 and me.c.t % (40 if v < 1.9 else 22) == 5: x, y, u = me.world('hip'); flake(me.c, x + random.uniform(-5, 5), y, max(6, u - 2), -me.vx * .2, -me.vy * .2)

def over(me, sc):                                    # running: two torn lines off the tips of the laid back wings, longest while he flies
    v = math.hypot(me.vx, me.vy); g = math.sin(max(0, min(1, (me.ph % 1 - .35) / .6)) * math.pi)
    if me.level != 3 or me.calm or not 2.4 < v < 12 or g < .2: return
    side = me.dir in ('left', 'right')
    for j, h in enumerate(('rtip', 'ltip')):
        n = round((15 if j else 11) * g); f = -1 if me.vx > 0 or me.vy > 0 else 1; px = {}
        a0 = me.F.at['new' + ('R' if h == 'rtip' else 'L')]
        for i in range(2, n):
            q = (round(a0[0]) + f * i, round(a0[1]) + round(i * i * .012)) if side else (round(a0[0]), round(a0[1]) + f * i); px[q] = 'W' if i < n * .7 else 'y'; px.setdefault((q[0], q[1] + 1), 'y') if side and 3 < i < n * .5 else None
        sc.put(Cell(px, True), me.x, me.y, lift=me.lift, shadow=False, z=.4)

def recut(px, F, t):                                 # his px as dry hide: two tones, a hole for an eye, a gash in the flank, one sees the grass through
    o = {q: {'r': 'u', 's': 'u', 'o': 'k', 'W': 's'}.get(c, c) for q, c in px.items()}; eyes = [q for q, c in px.items() if c == 'o']; gone = {(x + a, y + b) for x, y in eyes for a, b in ((0, 0), (1, 0), (-1, 0), (0, -1))}
    for m, r in (('rs', 2.4), ('ls', 2.4)): a, b = F.at[m]; gone |= {(x, y) for x in range(round(a) - 4, round(a) + 5) for y in range(round(b) - 2, round(b) + 9) if abs(x - a + (y - b) * .3) < r * (1 - ((y - b - 3) / 5) ** 2)}
    for q in gone: o.pop(q, None)
    for x, y in gone: [o.__setitem__(q, 'k') for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)) if q in o]
    return o
HUSK0 = Pose(rh=(1, 1, 0), lh=(1, 1, 0), st=(9,)); LOW = Pose(HUSK0, squat=5, chest=(0, 3, -3), head=(0, 4, -7), pitch=10, st=(9,)); HUSK2 = Pose(HUSK0, squat=4, head=(1, -3, -7), pitch=36, tilt=6, chest=(0, 0, -5), st=(9,)); HUSK3 = Pose(HUSK0, squat=9, head=(2, -2, -4), pitch=20, tilt=8, chest=(0, 2, -5), rh=(6, 5, 0), lh=(7, 3, 0), tail=(10, -8, 0), roll=6, st=(9,))
OPEN = Pose(HUSK0, head=(0, 1, -6), pitch=24, tilt=4, st=(9,))      # the shell he climbs out of: its head hangs, its back lies free
def rim(px): return {(a, b): 'k' if v != 'k' and any(q not in px for q in ((a + 1, b), (a - 1, b), (a, b + 1), (a, b - 1))) else v for (a, b), v in px.items()}
def sink(px, sy, lean=0):                            # falls in on itself, from the top; lean: px its top goes to the side
    o = {}
    for (a, b), v in px.items(): q = (round(a + lean * min(1, -b / 30) * (1 - sy)), round(b * sy)); o[q] = v if o.get(q, 'k') == 'k' else o[q]
    return rim(o)
def pulled(px, dir, k, far):                         # it hangs on him still: its front is drawn long after him, tears row by row, springs back
    a = 0 if dir in ('left', 'right') else 1; f = 1 if dir in ('right', 'down') else -1; at = [q[a] * f for q in px]; lo, hi = min(at), max(at); o = {}
    for q, v in px.items():
        r = (q[1 - a] + 90) // 5; let = 2 + r * 7 % 4; u = max(0, ((q[a] * f - lo) / (hi - lo) - .35) / .65); s = far * (1 if k < let else .45 if k == let else 0); g = lambda u: u * u * s; n = round(g(u)); m = round(g(max(0, u - 1 / (hi - lo) / .65)))
        for e in range(min(n, m), n + 1): w = [0, 0]; w[a] = q[a] + e * f; w[1 - a] = q[1 - a]; o[tuple(w)] = v
    return rim(o)
def rent(px, k):                                     # its back tears from the neck up, hot inside, then the two halves part and curl out of the way
    s = 4 * EASE['both'](max(0, min(1, (k - 5) / 9))); n = min(16, max(0, k - 1) * 3); o = {}; top = min((b for a, b in px if abs(a) < 6), default=-30)
    for (a, b), v in px.items(): g = max(0, 1 - abs(a) / 13) * min(1, max(0, (-19 - b) / 8)); f = 1 if a >= 0 else -1; o[round(a + f * s * g * 1.3), round(b - s * g * .5)] = v
    for i in range(n):
        b = top + 15 - i; w = max(.5, s * .8 * min(1, i / 6)); m = (0, 1, 1, 0, -1, -1)[i // 2 % 6]
        for a in range(-9, 10):
            if abs(a - m) <= w + 1.2 and b > top - 2: o[a, b] = 'k' if abs(a - m) > w or s > 1.5 and abs(a - m) < w - 1 else 'o' if i < n - 2 else 'r'
    return o
def husk(me, x, y, dir, stay=30, flat=60, hatch=0):  # torn off him it stands where he stood, its head sinks, the knees give, last the wings fall over, and it lies flat and frays
    c = me.c; t0 = c.t; lv = me.level; me.mind.pop('crush', 0); down = stay + 26; last = {}; mix = lambda a, b, u: a.mix(b, max(0, min(1, u)))
    def part(p, n): q = Pose(p); q.st = (9, n); return recut(*drake.cell(dir, lv, q, 0), 0)
    def form(k):
        if k < hatch: return rent(recut(*drake.cell(dir, lv, mix(HUSK0, OPEN, EASE['both'](min(1, k / 7))), 0), k), k)
        if hatch: return rent(recut(*drake.cell(dir, lv, OPEN, 0), 0), hatch) if k < down else sink(rent(recut(*drake.cell(dir, lv, OPEN, 0), 0), hatch), .36)
        if k < stay: return recut(*drake.cell(dir, lv, mix(LOW, HUSK0, EASE['both'](min(1, k / 8))), 0), k)
        k -= stay
        if k < 11: return recut(*drake.cell(dir, lv, mix(HUSK0, HUSK2, EASE['both'](k / 11)), 0), k)
        o = sink(part(mix(HUSK2, HUSK3, (k - 11) / 7), 2), lerp(1, .36, EASE['into'](min(1, (k - 11) / 8)))); u = EASE['into'](max(0, min(1, (k - 15) / 11))); o.update(sink(part(mix(HUSK2, HUSK3, (k - 11) / 12 * .5), 1), lerp(1, .36, u), -9 * me.f)); return o
    def d(sc, t):
        k = t - t0 + last.get('skip', 0)
        if 'crush' in me.mind and 'skip' not in last and k < down: last['skip'] = down - k; k = down
        if k < 0 or k > down + flat: return
        if k in (stay + 19, down): [flake(c, x + s * random.uniform(8, 20), y + random.uniform(-1, 2), 2, s * random.uniform(.5, 1.3), 0, .5) for s in (-1, 1)]
        if k <= down:
            px = form(k); last['px'] = px
            if not hatch and k < 14:                 # shown only as far as he has left it
                a = 0 if dir in ('left', 'right') else 1; f = 1 if dir in ('right', 'down') else -1; gone = math.hypot(me.x - x, me.y - y); px = pulled(px, dir, k, min(17, gone)); px = rim({q: v for q, v in px.items() if q[a] * f <= gone + 7 - q[1 - a] % 3})
            sc.put(Cell(px, True), x, y, shadow=False, z=-1); return
        w = (k - down) / flat; n = {q: v for q, v in last['px'].items() if soft(q[0] + 30, q[1] * 2 + 30, 4) * .5 + .5 * (1 - min(1, math.hypot(q[0] / 26, (q[1] + 5) / 9))) > (w - .45) * 1.5}
        sc.flat(Cell({q: 'u' if v == 's' else v for q, v in rim(n).items()}), x, y + 1)
    c.each.append(d)

def blow(me, foe, way, size):
    c = me.c; m = me.mind
    if me.level == 2: m['clap'] = c.t; [flake(c, foe.x - way * 6 + random.uniform(-3, 3), foe.y, foe.high + 4, way * random.uniform(1.5, 3.4), random.uniform(-.8, .8), random.uniform(.8, 2), j < 1) for j in range(2)]; return
    if c.t - m.get('clap', -99) > 16: m['clap'] = c.t; gust(me)
def gust(me, wait=4, big=1.0, ways=None):            # the new wings clap down: the grass goes flat in front of the wind, a thin torn strand of it off each wing tip, dry scales go with it
    c = me.c; t0 = c.t + wait; x0, y0 = me.x, me.y; n = 11; a, b = me.ahead(1); a, b = a - me.x, b - me.y; ways = ways or [(a, b, -1), (a, b, 1)]
    def d(sc, t):
        k = t - t0
        if k < 0 or k > n: return
        if k == 0: [flake(c, x0 + dx * 18 + dy * s * 8, y0 + s * abs(dx) * 7 + dy * 8, 5, dx * random.uniform(2.4, 5) + s * dy, dy * 2 + random.uniform(-.5, .5), random.uniform(.8, 1.8)) for dx, dy, s in ways for _ in range(2)]
        u = EASE['out'](k / n); far = (22 + 30 * u) * big; L = (7, 12, 15, 16, 15, 13, 11, 8, 6, 4, 3, 2)[k] * big
        for dx, dy, s in ways:
            px, low = {}, {}; put = lambda o, m, w, v: o.__setitem__((round(dx * m), round(w)) if dx else (round(w * 1.6), round(dy * m * .8)), v)
            for i in range(round(L)): q = i / L; put(px, far - i, (7 + 5 * u - 3 * math.sin(q * 1.9)) * s, 'W')
            for j in range(5):                       # blades pressed outward, in tufts, they stand up again from the near end
                m = 20 + j * 8
                if m < far + 3 and k < 6 + j: [put(low, m * big + e, (9 + (j * 5) % 7 - e // 3) * s + h, 'g') for h in (0, 3) for e in range(5)]
            sc.flat(Cell(low), x0, y0 + 2); k < 9 and sc.put(Cell(px, True), x0, y0 + 1, lift=1, shadow=False, z=-5 if dx and s < 0 else 3)
    c.each.append(d)
def crust(me):                                       # over his px while the hide dries: the head last, and the cracks that open along him before he bursts
    n = me.mind.get('dry', 0); px = me.F and drake.cell(me.dir, me.level, P(me.p, st=me.st), me.breath)[0]
    if n < 9 or not px: return {}
    o = {q: {'r': 'u', 's': 'u'}.get(v, v) for q, v in px.items()}; k = me.mind.get('crack', 0)
    for sx, sy, a in ((-9, -25, 165), (-9, -25, 95), (-7, -27, -75), (9, -25, 15), (9, -25, 85), (7, -27, -105)):      # from both shoulders down the arms and up into the wings, hot at the root; his face is left alone
        a = math.radians(a); x, y = sx * me.k, sy * me.k
        for i in range(k * 5): b = 1 if i // 3 % 2 else -1; x += math.cos(a) + b * .7 * math.sin(a); y += math.sin(a) + b * .7 * math.cos(a); q = (round(x), round(y)); o.update({q: 'o' if i < k * 3.4 else 'k'}) if o.get(q) in ('u', 'w') else None
    return o
def PEAK(level):                                     # his hide dries on him; its back splits, horns, head, one wing, the other come up out of it; he stands over it on four wings and comes down on what he was
    c = Stage(); me = Drake(c, 108, 109, level, 'down'); m = me.mind; m['left'] = 999; whole = me.cell
    def cut(): return Cell({(x, y): v for (x, y), v in whole().px.items() if y - me.lift < -23}, True)     # what of him is still inside
    def s():
        yield from me.stand(12); me.over.append(crust)
        for i in range(20): m['force'] = (lerp(.4, .12, i / 19), lerp(0, -10, i / 19)); m['dry'] = round(9 * (i + 1) / 20); me.breath = 0; yield
        yield from c.hold(3); me.tremble = 1
        for i in range(8): m['crack'] = 1 + i // 2; yield
        me.tremble = 0; me.over.clear(); m['dry'] = 0; m['force'] = (.1, -16); husk(me, me.x, me.y, 'down', 60, 34, 32); me.cell = cut; me.z = -3; me.lift = -20; me.calm = False; me.p = P(squat=0, pitch=14); c.jolt = 3
        yield from me.play(Key(P(pitch=14), 5), Key(P(pitch=10), 6, 0, 'both', lift=-7), Key(P(pitch=10), 2), Key(P(pitch=-6, jaw=.4), 6, 0, 'both', lift=17))
        m['force'] = [(.1, -16), (1, 24)]; c.jolt = 2; yield from me.play(Key(P(roll=-5, look=-8, jaw=.4), 5, 0, 'out', lift=19)); m['force'] = (1, 24); c.jolt = 2; yield from me.play(Key(P(roll=3, look=0, jaw=.8, pitch=-8), 5, 0, 'out', lift=21))
        for j in range(12): a = random.uniform(-1, 1); flake(c, me.x + a * 12, me.y - 2, 24 + random.uniform(-6, 10), a * 3.6, random.uniform(-.6, 1), random.uniform(1, 3.2), j % 3)
        me.cell = whole; c.jolt = 5; c.stop = 1; m['force'] = (1, 30); yield from me.play(Key(SAIL, 5, 0, 'out', lift=25)); me.z = 0
        for i in range(15): w = math.sin(i * .5); m['force'] = (1, 24 + 8 * w); me.p = P(SAIL, pitch=-20, jaw=1, head=(0, 4, 3 + w)); me.lift = 25 + 2 * w; yield
        m['force'] = (1, 40); yield from me.play(Key(P(UPBEAT, jaw=.6), 4, 0, 'both', lift=29)); m['force'] = (1, -62); gust(me, 4, 1.1, [(x, 0, s) for x in (-1, 1) for s in (-1, 1)]); yield from me.play(Key(BEAT, 3, 0, 'into', lift=14), Key(DOWN, 2, 0, 'line', lift=0)); c.dust(me.x - 6, me.y, 8, -1); c.dust(me.x + 6, me.y, 8, 1); c.jolt = 5; m['crush'] = True
        for j in range(6): a = random.uniform(-1, 1); flake(c, me.x + a * 16, me.y + 1, 4, a * 3, random.uniform(-.8, .8), random.uniform(.8, 2), j % 2)
        del m['force']; yield from me.play(Key(P(DOWN, squat=9), 6)); m['no'] = 'left'; yield from me.settle(12); yield from me.stand(45)
    return c.film(s(), n=170)
