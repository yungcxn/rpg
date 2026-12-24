"""maw.py: The Long Mouth, a level set. His mouth does not end at his head: the gap runs on down the neck, at level 2 half way, at 3 to the chest, and never quite shuts.
one jaw (keel, two rims) hangs on a hinge F.h under the neck; v 0 the hinge to 1 the chin. The gap, the fire in it and the fangs are laid by paint() between the two lips as they stand in 3d.
st = (tear 0 shut to 8 wide, fire: how far it reaches up the gap, 0 to 7, flick 0 to 2 its shape)"""
from scene import *
import numpy as np, skulls, sys
from drake import headpx, unit, cr, smoothstep, around, turn2
FORM = {2: Form(1.6, head=2), 3: Form(2.4, head=3)}
mat('throat', 'kwrr', .5, True); mat('under', 'kww', .8, True); mat('lip', 'krr', .9)
CARRY = {2: ((0, 6.5), (1.5, 0)), 3: ((0, 10), (6, -1.5))}      # fwd, up: how the head is carried, seen from the front, from the side
HINGE = {2: .3, 3: .0}; GAPE = {2: 50, 3: 44}         # where on the neck the gap ends, how many degrees it falls open
KEEL = {2: ((0, 2.2), (.35, 3.2), (.8, 2.4), (1, 1.6)), 3: ((0, 2.6), (.3, 4.2), (.75, 3), (1, 2))}      # how thick the jaw is along v
WIDE = {2: ((0, 3), (.4, 4.4), (.8, 3.4), (1, 2)), 3: ((0, 4.4), (.35, 6), (.75, 4), (1, 1.8))}         # half its width
SNOUT = {2: ((4.4, -3.6), (11.4, -4.4)), 3: ((5, -4), (14, -5))}          # the lip of the drawn face, corner and tip, from the head's middle: ahead, up
FANG = {2: (('u', .3, 4), ('l', .62, 3.4), ('l', .93, 3)), 3: (('l', .24, 4), ('u', .4, 7.5), ('l', .6, 4.6), ('l', .77, 3), ('l', .95, 4.6))}      # which lip, where on it, how long
GULLET = {2: ((0, 4.6), (.5, 5), (.85, 3.6), (1, 2.2)), 3: ((0, 6), (.4, 7), (.8, 5.6), (1, 3))}; FRONT = {2: ((-1, .5, 3), (1, .65, 4)), 3: ((-1, .5, 5), (1, .62, 7), (-1, .86, 4))}         # the same as seen from the front: side, where, how long
along = lambda T, v: float(np.interp(v, *zip(*T)))
REST = {2: 2, 3: 4}                                   # how wide the gap stands at rest
def opened(P, lv): return max((P.st[0] if P.st else REST[lv]) / 8, smoothstep((P.jaw - .15) / .75) * .9)
def mass(B, F, lv, i, P):
    yaw = sys._getframe(1).f_locals['yaw']; cs = math.cos(math.radians(yaw)); k, q = F.k, F.q; o = opened(P, lv); n = F.neckline.copy(); f, up = (a + (b - a) * q for a, b in zip(*CARRY[lv]))
    free = 1 - smoothstep((P.head[1] + max(0, -P.head[2] - 3)) / 11); d = V(0, f, up * (1 - .7 * max(0, -cs))) * k * (.25 + .75 * free); d[2] += max(0, min(9 * k, (4 + 17 * o) * k - (F.head[2] + d[2] - 5 * k))) * (lv == 3 or .7)      # his own jaw keeps the head off the ground
    e = np.linspace(0, 1, 9)[:, None]; e = e * e * (3 - 2 * e); old = n[:, :3].copy(); n[:, :3] += d * e; B.get('neck').pts = n
    for p in B.p:
        if p.name.startswith('mane'): j = int(np.argmin(((old - p.pts[0, :3]) ** 2).sum(1))); p.pts = p.pts.copy(); p.pts[:, :3] += d * e[j]
    F.neckline = n; F.head = F.head + d; F.heads[0].c = F.head; F.mouth = F.mouth + d; F.neck, F.nape = n[4, :3], n[6, :3]
    face = lambda a, z: F.head + around(V(0, *turn2(a, z, P.pitch)), V(0, 0, 1), -P.look); c = cr(n, 33); T = np.gradient(c[:, :3], axis=0); roof = []; short = {'away': .72, 'back': .72, 'quarter': .7}.get(drake.view_of(yaw + P.look)[0], 1)
    for j in np.linspace(HINGE[lv] * 32, 24, 5).round().astype(int): t = unit(T[j]); s = unit(V(1, 0, 0) - t[0] * t); roof.append(c[j, :3] + np.cross(t, s) * c[j, 3] * (.8 if j > 4 else .55))
    roof = cr(np.array(roof[:4 if lv == 3 else 3] + [face(a * short, z) for a, z in SNOUT[lv]]), 13); roof[0] = roof[0] + F.D(V(0, 0, -2.5 * k * (lv == 3))); h = roof[0]; reach = roof[-1] - h; ax = unit(np.cross(reach, (0, 0, 1))); L = np.linalg.norm(reach); deg = o * GAPE[lv] * (1 + 1.6 * max(0, cs) * (1 - o)); vs = np.linspace(0, 1, 13); F.jaw = []
    for v, u in zip(vs, roof):
        m = u - h; m = m + (reach * v * 1.02 - m) * min(1, o * 1.6) * .8; m = h + around(m, ax, -deg * (1.7 - .7 * v)); t = around(unit(reach), ax, -deg); g = unit(np.cross(t, ax)); r = along(KEEL[lv], v) * k * (1 - .15 * o); m = V(m[0], m[1], max(m[2], 2 * r * .9 + .6)); F.jaw.append((*m, r, along(WIDE[lv], v) * k * (1 + .25 * o)))
    F.jaw = np.array(F.jaw); F.form_ = FORM[lv].head; F.roof, F.h, F.ax, F.o, F.L, F.g, F.lv = roof, h, ax, o, L, g, lv
    B.tube('keel', np.column_stack([F.jaw[:, :3] + g * F.jaw[:, 3:4] * (1 if lv == 3 else .8), F.jaw[:, 3]]), 'under' if q > .4 else 'throat', 'keel', 2)
    for e in (-1, 1): B.tube(f'rim{e}', np.column_stack([F.jaw[:, :3] + ax * e * F.jaw[:, 4:5] * .8 + g * .6, np.full(13, .55 * k + (.35 if lv == 3 else 0))]), 'lip' if o > .2 else 'under', 'keel', 2)
def fang(px, dep, a, b, near, bare):              # tapered, 2 px at the root, 1 at the tip, in its own ink
    n = max(2, round(math.hypot(b[0] - a[0], b[1] - a[1]) * 2)); own = set(); steep = abs(b[1] - a[1]) >= abs(b[0] - a[0])
    for j in range(n + 1):
        t = j / n; x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t; q = round(x), round(y); own.add(q)
        if t < .5: own.add((q[0] + (1 if b[0] <= a[0] else -1), q[1]) if steep else (q[0], q[1] + 1))
    own = {q for q in own if dep.get(q, -99) <= near and q not in bare}
    for x, y in own:
        for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if q not in own and dep.get(q, -99) <= near and px.get(q) != 'W' and q not in bare: px[q] = 'k'
    for q in own: px[q] = 'W'
def facing(px, F, S, dep, bare, hx, hy, o, hot, flick):       # from the front: one dark wedge from the cheeks down to the chin, a red lip on each side, fangs pointing in
    lv = F.lv; cx, cy, near = S(F.jaw[-1, :3]); y0 = round(hy) + (8 if lv == 3 else 6); yb = max(y for x, y in bare if abs(x - hx) <= 2); y1 = max(round(cy) + 1, y0 + 4); y1 = min(y1 + 2, -3 if o < .6 else 0); own = {}
    half = lambda v: along(GULLET[lv], v) * (1 + .15 * o); mid = lambda v: hx + (cx - hx) * v
    for y in range(y0, y1 + 1):
        v = (y - y0) / (y1 - y0); w, m = half(v), mid(v)
        for x in range(math.floor(m - w - 2), math.ceil(m + w + 2) + 1):
            d = w - abs(x - m); d *= .8 if v > .6 else 1; z = (1 - v) / (hot * .95) + abs(x - m - math.sin(v * 8 + flick * 2.1) * 1.2) / (w * .8) * (1.4 - v * .7); own[x, y] = 'k' if d < 0 else 'r' if d < 1 or y == y1 else 's' if z < .3 and lv == 3 else 'o' if z < .8 else 'r' if z < 1.1 else 'k' if o < .5 or z > 1.8 else 'w'
            if d < -1: del own[x, y]
    for x in range(round(cx - half(1)), round(cx + half(1)) + 1): own[x, y1 + 1] = 'w' if own.get((x, y1)) != 'k' else 'k'; own.setdefault((x, y1 + 2), 'k')
    lay = {q for q in own if q not in bare and dep.get(q, -99) <= near + 4}
    for q in lay: px[q] = own[q]
    for e, v, long in FRONT[lv]:
        y = yb + 1 + round(v * (y1 - yb - 1)); v = (y - y0) / (y1 - y0); x = mid(v) + e * (half(v) - .9); T = {(round(x - e * j * .22) - e * b, y - j) for j in range(round(long)) for b in ((0, 1) if j < long * .55 else (0,))}
        for q in {(a + i, b + j) for a, b in T for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))} & lay: px[q] = 'k' if px[q] != 'W' else 'W'
        for q in T & lay: px[q] = 'W'
def paint(px, F, S, dep, lv, i, P, view):
    sn, cs = math.sin(math.radians(F.yaw)), math.cos(math.radians(F.yaw)); tear, fire, flick = P.st or (REST[lv], 2 * (lv == 3), 0); J = F.jaw; near = -1 if sn > 0 else 1; o = F.o
    lip = lambda v, e: V(*(np.interp(v, np.linspace(0, 1, 13), J[:, c]) for c in range(3))) + F.ax * e * along(WIDE[lv], v) * F.k * (1 + .25 * o) * .8; top = lambda v, e=0: V(*(np.interp(v, np.linspace(0, 1, 13), F.roof[:, c]) for c in range(3))) + F.ax * e * 3 * F.k
    for j in range(7): F.at[f'edge{j}'] = S(lip(j / 6, near))[:2]
    F.at['hinge'] = S(F.h)[:2]; F.at['chin'] = S(lip(1, 0))[:2]
    if cs < -.45: return
    side = abs(sn) > .5; edge = lambda v: (top(v, near), lip(v, near)); most = .84 - .4 * o; hot = (.42 if lv == 3 else .2) + .09 * fire + .2 * o; done = {}; lick = set(); bare = set()
    for hd in F.heads[:1]: hv, left = drake.view_of(F.yaw + hd.look); hx, hy, _ = S(hd.c); hx = math.floor(abs(hx) + .5) * (1 if hx >= 0 else -1); bare = {(x + hx, y + math.floor(hy + .5)) for x, y in headpx(hv, 2 if hd.jaw > .55 else 1 if hd.jaw > .2 else 0, round(hd.pitch / 10) * 10, F.form_, lv, P.st, left)}
    if not side: return facing(px, F, S, dep, bare, hx, hy, o, hot, flick)
    for j in range(121):
        v = j / 120 * max(most, min(.96, hot * .95)); a, b = map(S, edge(v)); gap = math.hypot(a[0] - b[0], a[1] - b[1]); n = max(1, math.ceil(gap * 1.6)); mid = .52 - max(0, v - .5) * .5 + .1 * math.sin(v * 9 + flick * 2.1)
        for m in range(n + 1):
            t = m / n; q = round(a[0] + (b[0] - a[0]) * t), round(a[1] + (b[1] - a[1]) * t)
            w = abs(t - mid) * 2; z = v / hot + w * .55; c = 'k' if z > 1.0 or min(t, 1 - t) * gap < 1 else 'r' if z > .84 else 'o' if z > .34 else 's'
            if o > .35 and c == 'k' and min(t, 1 - t) * gap >= 1: c = 'w' if z > 1.35 else 'r'
            if v > most - max(0, o - .4) * .5 * math.sin(math.pi * t):
                if c in 'kw' or z > .95: continue
                lick.add(q)
            done[q] = c
    for x, y in lick: [done.setdefault(p, 'k') for p in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)) if p not in px]
    n0 = S(F.head)[2] + 4.2 * F.k
    for q, c in done.items():
        if dep.get(q, -99) <= n0 and q not in bare: px[q] = c
    for _ in 0, 1:                                   # no grass through a slit between web and tooth
        for x, y in list(done): [px.__setitem__(p, 'k') for p in ((x + 1, y), (x, y - 1), (x, y + 1)) if p not in px and sum(r in px for r in ((p[0] + 1, p[1]), (p[0] - 1, p[1]), (p[0], p[1] + 1), (p[0], p[1] - 1))) > 2]
    up = unit(around(V(0, 0, 1), F.ax, -o * GAPE[lv] * .6))
    for which, v, long in FANG[lv]:
        a, b = edge(v)[::-1 if which == 'l' else 1]; long = min(long * min(1.3, .8 + o * .6), max(3.6 if v < .7 else 2.2, np.linalg.norm(a - b) * 1.15))
        r = lip(v, near) if which == 'l' else top(v, near); fang(px, dep, S(r), S(r + ((up if which == 'l' else V(0, 0, -1)) + unit(F.roof[-1] - F.h) * -.15) * long), n0 + 3.4 * F.k, bare)
CUT = {2: {8: 8, 9: 10, 10: 14, 11: 16, 12: 16}, 3: {9: 9, 10: 10, 11: 15, 12: 16, 13: 19, 14: 19}}; TEETH = {2: ((10, 10),), 3: ((11, 11), (15, 11))}
def head(face, view, jaw, lv, st, size):              # the face has no jaw of its own from the side: that is the long one
    if view.startswith(('front', 'quarter')): face = skulls.bare(view, 0, size)
    if view == 'side':
        (ax, ay), rows, _ = skulls.FACE['side', size]; face = {q: c for q, c in skulls.bare('side', 0, size).items() if q[0] + ax >= CUT[size].get(q[1] + ay, 0)}
        for x, y in TEETH[size]:
            for a, b, c in ((0, 0, 'T'), (0, 1, 'T'), (-1, 0, 'k'), (1, 0, 'k'), (0, 2, 'k'), (-1, 1, 'k'), (1, 1, 'k')):
                if c == 'T' or (x + a - ax, y + b - ay) not in face: face[x + a - ax, y + b - ay] = c
    g = 1 if lv == 3 else .72
    if view in ('side', 'away'):
        skulls.horn(face, [(1, -5, 1.2 * g + .3), (-5 * g, -9.4 * g, 1.1 * g), (-11 * g, -11 * g, .4)], light='h', dark='h', under=True); skulls.horn(face, [(-1, -3, 1.6 * g + .3), (-7 * g, -6 * g, 1.4 * g), (-15 * g, -6 * g, .4)])
    else:
        for s in (-1, 1): skulls.horn(face, [(s * 4, -4, 1.6 * g + .2), (s * 7.8 * g, -6.4 * g, 1.4 * g), (s * 10 * g, -11 * g, .4)] if view != 'back' else [(s * 4, -2, 1.6 * g + .2), (s * 8 * g, -4 * g, 1.4 * g), (s * 10.4 * g, -8.4 * g, .4)], under=view != 'back')
    return face
class Flame:                                          # a tongue of fire: born thin, fat in the middle of its life, torn off its root, gone from the root up
    def __init__(s, x, y, up, size, way=90, life=12, vx=0, vu=.5, z=1, bend=0, smoke=False, wait=0): s.x, s.y, s.up, s.size, s.way, s.life, s.vx, s.vu, s.z, s.bend, s.smoke, s.t, s.seed = x, y, up, size, way, life, vx, vu, z, bend, smoke, -wait, random.randrange(99)
    def draw(s, sc):
        s.t += 1
        if s.t < 1: return True
        k = s.t / s.life; s.x += s.vx; s.up += s.vu; s.vx *= .93
        if k > 1: return False
        L = s.size * min(1, .45 + k * 2.2) * (1 - max(0, k - .7)); W = max(1.1, s.size * (.27 if s.size > 9.5 else .2) * math.sin(math.pi * min(1, .25 + k * .75)) + .3); torn = max(0, (k - .5) * 1.5)
        def f(u, v):                                  # how cold it is there, 0 the core
            q = u / L; v -= math.sin(q * 3.4 + s.seed + s.t * .55) * s.size * .15 * q + s.bend * q * q * L * .3
            if not torn <= q <= 1: return
            j = abs(v) / max(.3, W * 1.35 * (1 - q) ** .85 * min(1, .45 * (torn == 0) + (q - torn) * 3.2 + .08)); return j * .55 + q * .55 + k * .4 + (0 if s.size > 6 else .2) + 1e-3 if j <= 1 else None
        s.px = {(q[0] + round(s.x), q[1] + round(s.y - max(0, s.up))): c for q, c in shape(f, -s.way, (L, W + s.size * .4)).items()}; return True
def burn(sc, L):                                      # all fire of one depth is one fire: one body, one outline
    for key in sorted({(q.z, q.smoke) for q in L if isinstance(q, Flame) and q.t > 0}):
        G = [q for q in L if isinstance(q, Flame) and (q.z, q.smoke) == key and q.t > 0]; o = {}; X, Y = round(G[0].x), round(max(q.y for q in G))
        for g in G:
            for (x, y), c in g.px.items(): o[x - X, y - Y] = min(c, o.get((x - X, y - Y), 9))
        big = len(o) > 7; o = {q: 'w' if key[1] else 's' if c < .4 else 'o' if c < .92 else 'r' for q, c in o.items()}; sc.put(Cell(ink(o), True) if big else Cell({}, True), X, Y, shadow=False, z=key[0])
class Scorch:                                         # burnt grass: two or three torn strokes that lean with the run, each of its own length; orange, then ink, then the grass comes back from the ends
    def __init__(s, x, y, l, way=1, life=120): s.x, s.y, s.way, s.life, s.t, s.seed = x, y, way, life, 0, random.randrange(35); a = l * random.uniform(.42, .62); s.cuts = ((-l * .5, 1, a), (-l * .5 + a + 1, -1, l * random.uniform(.25, .4)), (-l * .1, 3, l * .3))[:3 if l > 14 else 2]
    def draw(s, sc):
        s.t += 1; k = s.t / s.life; px = {}
        for x0, y0, l in s.cuts:
            l = l * (1 - max(0, k - .5) * 1.9)
            for a in range(math.ceil(l)):
                u = a / max(1, l); h = 1.9 * math.sin(math.pi * min(1, .15 + u * .85)) ** .6; y = y0 - u * 2.2
                for b in range(-2, 3):
                    if abs(b) <= h + .6: core = abs(b) <= h - .35; px[math.floor(x0 + a) * s.way, math.floor(y) + b] = 'o' if core and s.t < 7 - 4 * u else 'k' if core and k < .45 else 'w' if core and k < .75 else 'g' if core else px.get((math.floor(x0 + a) * s.way, math.floor(y) + b), '.')
        sc.flat(Cell({q: v for q, v in px.items() if v != '.'}, True), s.x, s.y); return k < 1
def fx(me, thing):
    if 'fx' not in me.mind:
        me.mind['fx'] = L = []; me.c.each.append(lambda sc, t: (L.__setitem__(slice(None), [q for q in L if q.draw(sc)]), burn(sc, L)))
    me.mind['fx'].append(thing)
def flame(me, mark, size, way=90, dx=0, **k): x, y, up = me.world(mark); fx(me, Flame(x + dx, y + 1, up, size, way, **k))
TORN = {2: (5, 7, 8, 7, 5, 1, 0, 0, 1), 3: (6, 8, 8, 8, 8, 8, 8, 7, 4, 0, 0, 0, 1, 2)}; HELD = {2: (0, 0, 0, 0, 0, 1), 3: (0, 0, 0, 0, 0, 0, 1, 2)}      # how wide the gap stands, frame by frame: torn open by a blow, shut on a bite
CLIMB = (1, 1, 2, 2, 3, 4, 5, 6, 6, 5, 3, 2)          # once in 72 frames the fire comes up the gap as far as the snout
def live(me):
    t, lv, M = me.c.t, me.level, me.mind; run = abs(me.vx) + abs(me.vy); tear, fire = REST[lv], (1 if lv == 3 else 0); q = M.get('tear'); w = t % 72; shut = me.p.pitch > 14 and me.p.jaw < .1
    if me.calm: tear += (12 <= w < 40) * (1 if lv == 2 else -1); fire = CLIMB[(w - 16) // 3] - (lv == 2) * 2 if 16 <= w < 52 else fire
    if run > 2.2: tear, fire = (5 if lv == 3 else 3) + (t // 3 % 4 in (1, 2)), 6 if lv == 3 else 3
    if shut: tear, fire = 0, 0
    if 'hold' in M: tear = M['hold']
    if q: tear = q.pop(0); fire = 7 if lv == 3 else 4
    if me.p.jaw > .3: fire = max(fire, 5 if lv == 3 else 3)
    fire = max(0, fire)
    if me.calm and lv == 3 and w == 41 and me.dir != 'up' and not q: side = me.dir in ('left', 'right'); flame(me, 'chin', 9 if side else 8, 90 - me.f * 16, dx=me.f * (1 if side else 5), life=12, vx=me.f * .12, vu=.7, z=-1, bend=me.f * .5)
    M['fast'] = M.get('fast', 0) + 1 if run > 2.2 else 0
    if M['fast'] > 3 and me.F and abs(me.vx) > abs(me.vy) and t % (3 if lv == 3 else 6) == 0: flame(me, 'edge1', (13 if lv == 3 else 8) + t % 3, 180 - 6 if me.vx > 0 else 6, dx=-3 * me.f, life=9, vx=me.vx * .45, vu=.1, z=-1)
    if M.get('spew'):                                # after a bite the fire leaves him on the side of the foe, four tongues in four frames
        way, j = M['spew']; M['spew'] = [way, j + 1] if j < 4 else None
        if j: flame(me, 'chin', 9 + 3 * (j % 3), (12 if way > 0 else 168) + (j - 2.5) * 20 * way, dx=-way * 3, life=9 + j, vx=way * 1.7, vu=.3, z=.4, bend=.5 * way)
    me.st = (tear, fire, (t // 4) % 3)
def step(me, i, run):
    if me.level == 3 and run and i == 0: x, y = me.ahead(2 * me.k); fx(me, Scorch(x, y + 1, 17, me.f, life=72))
def blow(me, foe, way, size):
    lv = me.level; new = me.c.t - me.mind.get('hit', -9) > 3; me.mind['hit'] = me.c.t
    bite = me.p.pitch > 14 and me.p.jaw < .1
    if (size == 1 or bite) and not foe.big: foe.vx *= .45 if size == 1 else .1      # a claw or a bite leaves him where the next blow still reaches
    if not new: return
    me.mind["tear"] = list((HELD if bite else TORN)[lv])
    if bite and lv == 3: me.mind['spew'] = [way, 0]; fx(me, Scorch(foe.x - way * 6, foe.y + 2, 17, way))
def PEAK(level):
    c = Stage(); me = Drake(c, 104, 92, level, 'right'); M = me.mind
    UPR = P(tilt=-20, squat=2, chest=(0, -2, 1), head=(0, -3, 3), pitch=-10, rh=(3, 1, 0), lh=(3, 1, 0), mane=1.6, tail=(0, 6, 0)); OPEN = P(tilt=-6, squat=3, chest=(0, 2, 0), head=(0, 0, 4), pitch=-20, mane=2, rh=(6, 2, 0), lh=(6, 2, 0), ro=.25, lo=.25, tail=(0, 16, 0))
    def hold(n, tear):
        for i in range(n): M['hold'] = tear; M['roar'] = i; yield
    def s():
        yield from me.stand(8); M['hold'] = 1; yield from me.play(Key(P(COIL, head=(0, -5, -6), pitch=10, squat=8), 12, 0, 'both')); yield from me.play(Key(UPR, 12, 0, 'both')); M.pop('hold')
        M['tear'] = [2, 5, 8]; c.jolt = 4; yield from me.play(Key(OPEN, 3, 0, 'snap')); M['hold'] = 8; me.tremble = 1; x, y, up = me.world('hinge')
        for i in range(30):
            w = math.sin(i * .9); me.p = P(OPEN, head=(w * .6, 1, 4 + w), pitch=-20 + 4 * w)
            if i < 24:
                big = 17 + 13 * math.sin(math.pi * min(1, (i + 4) / 24)); u = .62 + ((i * 5) % 8 / 7 - .62) * min(1, .15 + i / 9); arch = 1 - abs(u - .5)
                fx(me, Flame(x + 7, y - 3, up + 1, big, -12 + (i * 37) % 30, 13, vx=3.1, vu=.35, z=-1, bend=.4))
                fx(me, Flame(x - 13 + u * 40, y - 7, 16 * arch - 6 + 4 * (u > .6), big * (.45 + .8 * arch), 90 + (.5 - u) * 60, 15, vx=(u - .5) * 1.4, vu=1, z=-4, bend=(.5 - u)))
                if i % 2: fx(me, Flame(x + 14, y + 1, up - 2, 10, 4, 8, vx=2.4, vu=.1, z=1, bend=.4))
                M['hold'] = 8 - (i % 4 == 3)
            if i in (2, 10, 18): fx(me, Scorch(x + 18 + i * 1.8, y + (5, 1, 4)[i // 8], (20, 13, 17)[i // 8], life=62)); c.jolt = max(c.jolt, 2)
            yield
        M["hold"] = 0; me.tremble = 0; M['tear'] = [5, 0]; yield from me.play(Key(P(squat=5, head=(0, 3, -4), pitch=12, chest=(0, 2, -1)), 5, 0, 'into')); c.jolt = 5; c.thud(*me.ahead(12), .6); x, y, up = me.world('mouth')
        for j in range(3): fx(me, Flame(x + 6 + j * 2, y - 1, up + 4, 8 - j, 50 + j * 20, 18 + 3 * j, vx=.7 - .2 * j, vu=.5, smoke=True, wait=2 + 3 * j))
        yield from me.play(Key(P(squat=4, head=(0, 2, -3), pitch=8), 10)); M['hold'] = 1; yield from me.settle(12); M['hold'] = 2; yield from me.stand(3); M.pop('hold'); yield from me.stand(47)
    return c.film(s(), n=144)
