# winter.py: Hard Winter. level 2 carries the winter: snow on his back, icicles under him, the tail one stiff wedge. level 3 is shut in it: slabs of
# ice that creep over him while he stands, break off at a gallop and burst on a blow. me.st: level 2 (snow, clatter), level 3 (ice 0-6, mode, near shoulder 0-3)
from scene import *
import numpy as np, sdf
from beast import Form, N4
FORM = {2: Form(1, m=.1, coat=1, claw=2), 3: Form(2, m=.55, coat=1, claw=3)}
CALM, STREAM, FLOWN, CRACKED, SHUT = range(5)
DOWN = V(0, 0, -1)
unit = lambda a: V(*a) / (np.linalg.norm(a) + 1e-6)
def dist(prims, ng, P):                             # sdf.dist and one mass more, 's': a slab with flat sides (p[2] how far each plane lies out, p[3] their normals): round masses make no ice
    D = np.full((ng, len(P)), 99., np.float32); best = D.copy(); mat = np.zeros((ng, len(P)), np.int16)
    for i, (t, a, b, ra, rb, m, g, k) in enumerate(prims):
        if t == 'c': ba = b - a; pa = P - a; h = np.clip(pa @ ba / max(ba @ ba, 1e-6), 0, 1); q = pa - h[:, None] * ba; d = np.sqrt((q * q).sum(1)) - (ra + (rb - ra) * h)
        elif t == 's': d = ((P - a) @ ra.T - b).max(1)
        else: q = (P - a) @ ra.T; k0 = np.sqrt(((q / b) ** 2).sum(1)) + 1e-6; k1 = np.sqrt(((q / (b * b)) ** 2).sum(1)) + 1e-6; d = k0 * (k0 - 1) / k1
        w = d < best[g]; mat[g][w] = i; best[g][w] = d[w]; h = np.maximum(k - np.abs(D[g] - d), 0) / k; D[g] = np.minimum(D[g], d) - h * h * k * .25
    return D, mat
sdf.dist = dist
CUT = ((14, 96, 170, 268), (38, 112, 205, 290), (-12, 72, 158, 236), (40, 128, 218, 306), (140, 52, 322, 234))      # the sides of three broken panes, in degrees round their middle: four, so that every corner is sharp
FAR = ((1, .85, 1, .8), (.95, .9, .8, 1), (.9, 1, .85, .95), (.74, .84, .9, .66), (.74, .84, .9, .66))
PANES = [{}, {}]                                    # the panes of the last two bodies built: cell_ builds him as posed, then at rest, then asks for the colours
def slab(B, c, n, up, a, b, th, cut, mat, g):       # its middle, the way it faces, its upper side, half as wide, half as high, half as thick
    n = unit(n); x = unit(np.cross(up, n)); y = np.cross(n, x); N, o = [n, -n, V(0, 0, 0)], [th, th, max(a, b) * 1.45]
    for q, f in zip(CUT[cut], FAR[cut]): u, v = math.cos(math.radians(q)), math.sin(math.radians(q)); w = unit(x * u + y * v + n * .12); N.append(w); o.append(f * math.hypot(a * u, b * v))
    PANES[-1][g] = p = ('s', V(*c), V(*o), np.array(N, np.float32), 0, g, B.g.setdefault(g, len(B.g)), .1); B.p.append(p)
def drop(B, at, n, r, g, lean=(0, 0, 0)): B.tuft(at, DOWN + V(*lean), max(n, .2), r * min(1, .4 + n / 4), 'icicle', g, .3)
def mass(B, F, lv, i, P): PANES[:] = [PANES[1], {}]; (snowed if lv == 2 else frozen)(B, F, P, *(P.st or ((3, 0) if lv == 2 else (6, CALM, 3))))
def aside(B, k):                                    # the tail hangs to his left: seen from behind nothing stands between his legs
    for j, p in enumerate(B.p):
        if p[5] in ('tail', 'tailtip'): sh = lambda q: V(q[0] + k * max(0, 14.4 - q[2]), q[1], q[2]); B.p[j] = (p[0], sh(p[1]), sh(p[2]) if p[0] == 'c' else p[2], *p[3:])
def snowed(B, F, P, snow, rattle):
    T, D, w = F.T, F.D, F.w; j = (0, .5, -.5)[rattle]; aside(B, .55)
    B.cap(T((0, .2, 20.6 + .25 * snow)), T((0, -3.4, 18.4 + .25 * snow)), 4.3, 4.1, 'snow', 'snow', .6).cap(T((0, -4.6, 16.4 + .2 * snow)), F.hip + V(0, -1.8, 2.1 + .2 * snow), 3.8, 3.7, 'snow', 'snow', .4)
    for s, sh in ((-1, F.rs), (1, F.ls)):
        e, h = (F.re, F.rh) if s < 0 else (F.le, F.lh); d = unit(h - e); o = V(s * .75, -.1, .7); o = unit(o - d * (o @ d))
        B.ell(sh + V(s * 1.8, -1.4, .9), (1.7, 2.8, 1.7 + .3 * snow), 'snow', 'snow', .8, roll=s * 30)
        B.cap(e + o * 1.7 - d * .8, e + d * 4.4 + o * 1.4, 1.5, .9, 'snow', f'arm{s}', .4)
        drop(B, e + V(s * 1.2, -.8, -.4), 4.6 + j * s, 1.3, f'arm{s}'); drop(B, T((s * 4.7, -3.0, 16.2)), 5.4 - j, 1.6, 'flank'); drop(B, F.hip + V(s * 5.2, -.6, 2.4), 6.0 + j, 1.7, 'flank'); drop(B, F.hip + V(s * 4.6, -3.6, 1.6), 3.8, 1.4, 'flank'); drop(B, T((s * 2.1, -.4 - s, 14.0)), 4.6 + j * s, 1.35, 'belly')
    drop(B, T((0, -3.8, 12.6)), 4.0 - j, 1.3, 'belly'); t = F.tail; B.cap(t + V(2.6, 1.6, 5.4), t + V(5.6, -2.6, -1.2), 2.1, .2, 'icetail', 'tail', .5)
def grown(ice, born): return max(0, min(1, (ice - born) / 2))
def frozen(B, F, P, ice, mode, near):               # ice 7: shut in whole
    if ice > 6 and mode == CRACKED: mode = SHUT
    T, D, w = F.T, F.D, F.w; aside(B, .55)
    def pane(k, c, n, up, a, b, th, cut, g):
        if k > 0: k = (.45 + .55 * k) * (1.16 if mode == SHUT else 1); slab(B, V(*c) + unit(n) * (th * k - .4), n, up, a * k, b * k, th * (.5 + .5 * k), cut, 0, g)
    pane(grown(ice, 3), T((-.4, -5.6, 19.8)), D((-.1, -.45, 1)), D((-.15, 1, .3)), 3.8, 3.4, 1.0, 1, 'ice1')
    pane(grown(ice, 1), F.hip + V(.3, -2.6, 3.8), (.1, -.7, 1), (0, 1, .6), 3.6, 3.4, 1.0, 2, 'ice5')
    for s, sh, e in ((-1, F.rs, F.re), (1, F.ls, F.le)):
        lost = near / 3 if s < 0 and near < 4 else (near - 4) / 3 if s > 0 and near > 3 else 1; k = min(grown(ice, 2 + (s > 0)), lost); L = grown(ice, 2)
        big = 1 if s > 0 else .8
        pane(k, sh + D((s * 1.3, -4.6, .4)), D((s * .85, -.1, .42)), D((0, .55, 1)), 7.4, 5.8, 1.3, 3 + (s > 0), f'ice2{s}')
        pane(k, sh + V(s * 1.0, 1.8, -.6), (s * .5, .8, .3), (s * -.35, 0, 1), 4.4 * big, 5.6 * big, 1.2, 1 - (s > 0), f'ice3{s}')
        pane(min(grown(ice, 0 + (s > 0)), lost), F.hip + V(s * 4.4, -2.0, -.8), (s * 1, -.35, .35), (0, .45, 1), 5.0, 4.0, 1.1, 3 + (s > 0), f'ice4{s}')
        drop(B, e + V(s * 1.4, -.9, -.6), 1.5 + 4.0 * L, 1.35, f'arm{s}'); drop(B, T((s * 2.1, -.2 - s, 14.4)), 1.5 + 4.2 * L, 1.35, 'belly')
        for y, n in ((-3.0, 2.4), (.2, 4.4)): drop(B, F.hip + V(s * 5.0, y, -3.0), n * grown(ice, 1 + (s > 0)), 1.2, f'ice4{s}')
    drop(B, F.le * .4 + F.lh * .6, 1 + 3.6 * grown(ice, 2), 1.2, 'arm1')
    drop(B, T((.2, -3.8, 12.4)), 1.2 + 3.0 * grown(ice, 2), 1.3, 'belly'); t = F.tail; k = .6 + .4 * grown(ice, 0); B.cap(t + V(2.6, 1.6, 5.4), t + V(3 + 3.6 * k, -3.8 * k, -2.0 * k), 3.0 * k, .2, 'icetail', 'tail', .5)
    if mode == SHUT:                                # nothing of him moves: a pane on each forearm and thigh as well
        for s, e, h in ((-1, F.re, F.rh), (1, F.le, F.lh)): pane(1, e * .5 + h * .5 + V(s * 1.2, 0, .6), (s, .3, .3), unit(e - h), 3.0, 4.2, 1.0, 1 - (s > 0), f'ice6{s}'); pane(1, F.hip + V(s * 4.8, 1.2, -5.2), (s, .3, .1), (0, .2, 1), 3.4, 4.0, 1.0, 2, f'ice7{s}')
    if mode in (STREAM, FLOWN):                     # the wet fur streams off him; as he stops it stands so, frozen
        m = 'icicle' if mode == FLOWN else 'mane'; L = 1.25 if mode == FLOWN else 1
        for x, y, z, n, r in ((0, 1, 23.4, 9, 2.0), (-2.8, 0, 22.0, 8, 1.8), (2.8, 0, 22.0, 8, 1.8), (0, -4, 20.4, 8, 2.0), (-3.6, -4, 17.6, 7, 1.7), (3.6, -4, 17.6, 7, 1.7)): B.tuft(T((x, y, z)), V(x * .05, -1, .12), n * L, r, m, 'flown', .5)
        for s, sh, e in ((-1, F.rs, F.re), (1, F.ls, F.le)): B.tuft(sh * .5 + e * .5 + V(s * .8, -.6, 0), (s * .15, -1, .05), 6 * L, 1.6, m, f'arm{s}', .5); B.tuft(F.hip + V(s * 3.2, -1.5, 0), (s * .1, -1, .1), 6 * L, 1.8, m, 'flown', .5)
def seam(p, wide=.42, step=7.5): a, z = p[1] * .8 + p[0] * .35, p[2]; return abs((a + z * .7 + math.sin(z * .9) * .8) % step - step / 2) < wide
def colour(lv, st, i, facing, own, name, v, p, x, y):
    crack = lv == 3 and st and st[1] == CRACKED and (seam(p, .5, 6.5) or seam(p * V(-1, -1, 1), .4, 9))
    if name == 'snow': return 'W' if v > .36 else 'y' if v > .06 else 'b'
    if name == 'icicle': return 'W' if v > .72 else 'y' if v > .2 else 'b'
    if name == 'icetail': return 'y' if v > .3 else 'b'
    if name[:3] == 'ice' and name in PANES[0]:                           # a pane is flat: one tone by its light, a white edge above, a dark one below
        if crack: return 'W'
        (_, _, o, N, *_), (_, c, *_) = PANES[0][name], PANES[1][name]; h = N[3:] @ (p - c).astype(np.float32) - o[3:]; j = int(h.argmax())
        up = N[3 + j][2]; below = o[0] - N[0] @ (p - c)     # below: how far under its upper face, more than nothing on its broken side
        if below > o[0] + o[1] - .3: return 'b'
        if below > .45: return 'W' if up > .4 else 'k' if below > 1.3 else 'b'
        if up > .4 and h[j] > -1.3: return 'W'
        d = (p - c) @ V(0, -.5, -.86); return 'b' if d > .42 * o[4] else 'W' if name[3] == '2' and abs(d + .12 * o[4]) < .5 else 'y'       # flat: the shade under one straight crease, one glint beside it
    c = own()
    if lv == 2 or c not in 'uwnk' or name in ('head', 'muzzle', 'jaw', 'brow', 'cheek', 'ear'): return c
    if crack: return 'W'
    if lv == 3 and st and st[1] in (SHUT, CRACKED) and st[0] > 6: return 'y' if v > .5 else 'b' if v > .1 else 'n'
    if name in ('leg', 'haunch', 'tail', 'tailtip', 'mane'): return 'k' if v < .06 else 'n'
    return {'u': 'w', 'w': 'n' if p[2] < 11 else 'w'}.get(c, c) if name in ('arm', 'fore') else c
def head(px, view, jaw, lv, st):
    px = dict(px); full = not st or lv == 2 or st[0] >= 5
    for (x, y), c in list(px.items()):
        if lv == 2: px[x, y] = 'W' if c in 'ED' and y < -5 else c
        else: px[x, y] = {'E': 'y' if full else 'n', 'D': 'n', 'P': 'n', 'Q': 'n', 'i': 'b' if full and c == 'i' and x < 0 else 'w'}.get(c, c)
    if lv == 2 and view != 'side':                  # rime on the crown and the cheeks
        row = lambda y, t='uwPQEDs': sorted(x for x, b in px if b == y and px[x, b] in t)
        for y in range(-6, 4):
            if y < -2: px.update({(x, y): 'W' if x < 3 else 'y' for x in row(y, 'PQ') if 'k' in (px.get((x, y - 1), 'k'), px.get((x, y - 2), 'k')) and (abs(x) < 4 or view == 'back')})
            elif row(y): px[row(y)[0], y] = 'W'; px[row(y)[-1], y] = 'y'
    if lv == 2 and view == 'side':                  # snow on his brow
        for x in range(-2, 5): y0 = min((y for a, y in px if a == x and y > -7), default=0); px.update({(x, y0 + q): 'W' for q in (1, 2) if px.get((x, y0 + q), 'k') in 'uwPQ'})
    if view != 'back':                              # what froze off his breath under the jaw
        for x, n in ((2, 2), (6, 3), (9, 0)) if view == 'side' else ((-2, 2), (1, 3)):
            n += (lv == 3) * (2 if full else -1); col = [y for a, y in px if a == x]
            if n > 0 and col: y0 = max(col); px.update({(x, y0 + q): 'W' if q == n - 1 else 'y' for q in range(n)})
    return px
def paint(px, F, S, dep, lv, i, P, view):           # every upper edge of ice is white
    if lv == 3: px.update({(x, y): 'W' for (x, y), c in list(px.items()) if c == 'y' and px.get((x, y - 1)) == 'k' and px.get((x, y + 1)) != 'k'})
# ---- what falls, flies and lies: each is born, eased, and gone by growing smaller
def blade(ang, l, w):                               # a splinter: root at 0,0, its tip l away along ang (0 right, -90 up)
    return shape(lambda u, v: None if u < -.5 or u > l or abs(v) > w * (1 - max(0, u) / (l + .8)) + .2 else 'W' if u > l * .62 or v < -w * .3 else 'y' if v < w * .45 else 'b', ang, (l + 1, w + 1))
class Shard:                                        # flies along its own way, sticks in the sod as it came, melts down
    me = None
    def __init__(s, x, y, up, vx, vy, vu, l=8, w=1.3, g=.2, rest=34, z=1): s.x, s.y, s.up, s.vx, s.vy, s.vu, s.l, s.w, s.g, s.rest, s.z = x, y, up, vx, vy, vu, l, w, g, rest, z; s.t = s.lie = 0; s.down = False
    def step(s):
        s.t += 1
        if s.down: s.lie += 1; return
        s.x += s.vx; s.y += s.vy; s.up += s.vu; s.vu -= s.g; s.vx *= .97
        if s.up <= 2 and s.vu < 0: s.up = 0; s.down = True; s.ang = max(-150, min(-30, math.degrees(math.atan2(-2.2, -s.vx))))
    def draw(s, sc):
        k = max(0, (s.lie - s.rest) / 14); l = s.l * min(1, .5 + s.t / 6) * (1 - k * k)
        if l < 1.5 or not s.down and near_head(s, 2): return
        px = blade(s.ang, l * .8, s.w) if s.down else blade(math.degrees(math.atan2(s.vy - s.vu, s.vx)), l, s.w); sc.put(Cell(ink(px), True), s.x, s.y, lift=s.up, shadow=not s.down, z=s.z)
def near_head(s, r):                                # what bursts off him is not drawn before it is clear of his head
    if s.me is None or s.me.F is None: return False
    a, b, _ = s.me.F.S(s.me.F.head.c); return abs(s.x - s.me.x - a) < 10 + r and abs(s.y - s.up - s.me.y - b + s.me.lift) < 7 + r * .8
def off_him(me, q): q.me = me; me.c.pieces.append(q)
class Floe:                                         # a pane off him: tumbles, slides in the grass, breaks in two, lies flat, melts
    me = None
    def __init__(s, x, y, up, vx, vy, vu, r=5, spin=9, g=.26, cut=0, rest=16, z=1): s.x, s.y, s.up, s.vx, s.vy, s.vu, s.r, s.spin, s.g, s.cut, s.rest, s.z = x, y, up, vx, vy, vu, r, spin, g, cut, rest, z; s.t = s.lie = 0; s.a = 0
    def step(s):
        s.t += 1; s.x += s.vx; s.y += s.vy
        if s.lie: s.lie += 1; s.vx *= .84; s.vy *= .8; return
        s.a += 3 * s.spin * (s.t % 3 == 0); s.up += s.vu; s.vu -= s.g
        if s.up <= 0 and s.vu < 0:
            s.up = 0
            if s.vu < -2.2: s.vu *= -.3; s.vx *= .7; s.spin *= .5; s.r *= .86
            else: s.lie = 1
    def draw(s, sc):
        k = max(0, (s.lie - s.rest) / 16); r = s.r * (1 - k * k * .6); px = {}
        if k >= 1 or near_head(s, r): return
        a = s.a if not s.lie else round((s.a - 20) / 90) * 90 + 20; q = [(math.cos(math.radians(a + e)), math.sin(math.radians(a + e)), f) for e, f in zip(CUT[s.cut], FAR[s.cut])]; sq = 2.7 if s.lie else 1.6; R = int(r * 1.5) + 2
        for x in range(-R, R + 1):
            for y in range(-R, R + 1):
                c0, s0 = math.cos(math.radians(a)), math.sin(math.radians(a)); e, g = x * c0 + y * sq * s0, y * sq * c0 - x * s0       # e, g: on the pane itself, where a corner is bitten out
                if all(x * u + y * sq * v <= r * f for u, v, f in q) and not (e > .3 * r and abs(g - .35 * r) < (e - .3 * r) * .8): px[x + (s.lie > 0 and x > y) * (r > 4.8), y] = 'y'
        if s.lie: px = {(x, y): 'W' if (x, y - 1) not in px and x < 1 else 'b' if (x, y + 1) not in px and x > -r * .5 else c for (x, y), c in px.items()}
        else: px = {(x, y): 'W' if (x, y - 1) not in px or abs(x - y * 1.3 - r * .15) < .8 else 'b' if x * .5 + y * sq > r * .42 else c for (x, y), c in px.items()}
        low = max((y for _, y in px), default=0) if s.lie else 0
        sc.put(Cell(ink({(x, y - low): c for (x, y), c in px.items()}), True), s.x, s.y, lift=s.up, shadow=not s.lie, z=s.z)
class Wisp:                                         # snow blown off his back: a torn streamer, grows long, comes apart from behind
    def __init__(s, x, y, up, way, l=10, life=24, z=1): s.x, s.y, s.up, s.way, s.l, s.life, s.z = x, y, up, way, l, life, z; s.t = 0; s.q = random.random() * 6
    def step(s):
        s.t += 1
        if s.t % 3 == 0: s.x += s.way * round(1 + 2.7 * s.t / s.life); s.up += .5
    def draw(s, sc):
        t = s.t // 3 * 3; k = t / s.life              # its form holds for three frames, else it glitters
        if k >= 1: return
        n = s.l * min(1, k * 2.4); px = {}
        for j in range(int(n * max(0, k * 1.9 - .9)), int(n)):
            y = round(math.sin(j * .42 + s.q - t * .16) * 1.4 * j / s.l); h = 1 if j < 2 or j > n - 3 else 2
            if k > .55 and j % 6 == 3: continue
            for e in range(h): px[s.way * j, y - e] = 'y' if e == 0 and h > 1 else 'W'
        if len(px) > 4: sc.put(Cell(px, True), s.x, s.y, lift=s.up, shadow=False, z=s.z)
TUFTS = (((-3, 3, -1), (-1, 6, 0), (1, 4, 0), (3, 5, 1)), ((-2, 4, -1), (0, 5, 0), (2, 3, 1)), ((-3, 2, -1), (-1, 4, 0), (1, 5, 1), (3, 3, 1)))
def tuft(k, n, big=1):                              # grass frozen stiff: blades (at, high, lean) out of one white foot, k 0 to 1 how far up
    px = {}
    if k <= 0: return px
    for x, h, lean in TUFTS[n % 3]:
        h = max(1, round(h * big * k)); px[x, 1] = 'y'; px[x + 1, 1] = 'g'
        for j in range(h): px[x + (lean if j > h * .5 else 0), -j] = 'W'
        px.setdefault((x + 1, 0), 'y'); px[x, 2] = 'g'
    return px
def frost(c, x, y, n=0, life=40, big=1.0):          # where a paw stood: up at once, stands, sinks from its tips
    t0 = c.t; x, y = round(x), round(y)
    def d(sc, t):
        k = (t - t0) / life
        if 0 <= k < 1: sc.flat(Cell(tuft(min(1, k * 9) * min(1, (1 - k) * 2.6), n, big), True), x, y)
    c.each.append(d)
def spike(c, x, y, h, lean, wait=0, life=34, w=1.9):       # ice out of the ground, thrown up fast, sinks slowly
    t0 = c.t + wait
    def d(sc, t):
        k = t - t0
        if 0 <= k < life: l = h * (1 - (1 - min(1, (k + 1) / 4)) ** 3) * (1 - max(0, (k - life + 14) / 14) ** 2); l > 1.5 and sc.put(Cell(ink({q: v for q, v in {**blade(-90 + lean, l, w), **blade(-90 + lean * 2.4 + 14, l * .55, w * .7)}.items() if q[1] <= 0}), True), x, y, shadow=False)
    c.each.append(d)
def shed(me, at, way, power=1.0, r=5, z=1, vu=None): a, b, h = me.world(at); R = random.uniform; me.c.pieces.append(Floe(a, b, max(2, h), way * power * R(.8, 1.3), R(-.35, .35), R(.6, 1.5) * power ** .5 if vu is None else vu, r, way * R(8, 15), cut=random.randrange(3), z=z))
def burst(me, way, size=1.0):                       # all of it goes: panes past the foe, long splinters, snow; out of it he comes dark and steaming
    c = me.c; R = random.uniform; me.mind['steam'] = 34; x, y, h = me.world('nape')
    if size > 1.9:                                  # the peak: five great panes, no more
        for vx, vy, vu, r, j in ((4.3, -.4, .7, 6.4, 3), (3.4, .5, 1.6, 7.2, 1), (2.3, -.3, 2.6, 6.2, 2), (-2.0, -.4, 2.0, 6.6, 1), (-2.7, .5, .8, 6, 4)): off_him(me, Floe(x + way * (vx * 2 + (5 if vx > 0 else -5)), y + vy * 8, max(6, h - 9 + vu * 3), way * vx, vy, vu, r, way * (7 if vx > 0 else -7), cut=j, rest=30))
    else:
        for vx, vy, vu, r, j in ((4.4, -.3, .6, 6, 0), (3.0, .4, 2.2, 6.5, 1), (-1.6, -.3, 2.2, 6, 2)): off_him(me, Floe(x + way * vx * 2, y + vy * 6, max(5, h - 5), way * vx, vy, vu, r, way * 10, cut=j, z=-2))
        for j in range(3): a = math.radians((-38, -8, 16)[j]); p = R(3.6, 4.8); off_him(me, Shard(x + way * 13, y + (-4, 5, 0)[j], max(3, h - 6 - 9 * math.sin(a)), way * math.cos(a) * p, (-.4, .4, 0)[j], -math.sin(a) * p * .8 + .6, R(9, 11), 1.6))
    for j in range(4): c.puff(x - way * R(2, 12), y - 2, R(3, 10), R(3.5, 6), 'WWWyy', round(R(11, 17)), vx=-way * R(.4, 1.2), vu=R(0, .4), z=-1)
def smear(me, h, sw):                               # 2: his claws, rimed, the old end crumbles in blocks. 3: each claw tears a row of long splinters, thick in front, pointed behind, one spur off each
    if me.level == 2: return {q: 'W' if c == 'W' else 'y' for q, c in sw.items() if c != 'b' or (q[0] // 3 + q[1] // 3) % 2}
    a0, b0 = me.at('rs' if h == 'r' else 'ls'); out = {}; fat = dict(sw); [fat.setdefault((x + a, y + b), c) for (x, y), c in sw.items() for a, b in ((1, 0), (0, 1))]
    for (x, y), c in fat.items():
        dx, dy = x - a0, y - b0; r = max(4, math.hypot(dx, dy)); w = math.atan2(dy, dx) / .62; k = w - math.floor(w); edge = any((x + a, y + b) not in fat for a, b in N4)
        if k < 1.2 / (.62 * r) or k < .4 and edge: continue
        out[x, y] = 'W' if c == 'W' and k > .3 or (x, y - 1) not in fat else 'b' if (x, y + 1) not in fat or c == 'b' else 'y'
        if .82 < k < .95 and edge and c != 'b':
            for j in range(1, 4): out.setdefault((round(x + dx / r * j - .5 * j * dy / r), round(y + dy / r * j + .5 * j * dx / r)), 'y' if j < 3 else 'W')
    return out
def off(me): return {'left': 1, 'right': -1}.get(me.dir, -1)       # the side his snow blows to: never before his face
def live(me): (live2 if me.level == 2 else live3)(me)
def live2(me):
    m, c = me.mind, me.c; m.setdefault('snow', 3.0); m.setdefault('next', {'right': 24, 'down': 52, 'left': 80, 'up': 38}[me.dir]); m['rat'] = max(0, m.get('rat', 0) - 1); t = c.t - m.setdefault('t0', c.t)
    if abs(me.vx) < 2.4: m['snow'] = min(3, m['snow'] + 1 / 17)
    if t >= m['next'] and m['snow'] >= 3 and me.calm: m['next'] = t + 92; m['snow'] = .4; clump(me, 'ls' if me.dir == 'left' else 'rs', 0)
    me.st = (int(m['snow']), 1 + m['rat'] // 3 % 2 if m['rat'] else 0)
class Clump(Floe):                                  # snow that slid off: no edges, falls straight, bursts
    def step(s):
        super().step()
        if s.lie == 1: s.lie = 99; [s.c.pieces.append(Floe(s.x + d * 3, s.y + 1 + (d > 0), 1, d * .7, 0, 1.0, 3.4 + .5 * d, d * 14, cut=1 + d, rest=12)) for d in (-1, 1)]       # the crust breaks in two
    def draw(s, sc):
        if s.lie: return
        a = math.degrees(math.atan2(s.vy - s.vu, s.vx)) if abs(s.vx) > .6 else 14 * math.sin(s.cut); l = s.r * (1.5 + min(.5, abs(s.vx) * .2)); w = s.r * .52       # a torn sheet of crust, thick in front, ragged behind; it crumbles as it goes
        px = shape(lambda u, v: None if abs(u) > l or abs(v) > w * (.55 + .45 * min(1, (u + l) / l)) or soft(u + 30 * s.cut + 20, v + 20, 4) < .22 + .02 * s.t * (u < 0) or u < -l * .3 and int(v + s.cut) % 3 == 0 else 'W', a, (l + 1, w + 1))
        for _ in 0, 1: px = {(x, y): c for (x, y), c in px.items() if sum((x + e, y + f) in px for e, f in beast.N4) > 1}
        px = {(x, y): 'y' if (x, y + 1) not in px else c for (x, y), c in px.items()}; sc.put(Cell(ink(px), True), s.x, s.y, lift=s.up, z=s.z)
def clump(me, at, vx, vu=.2, r=3.6, z=1): a, b, h = me.world(at); h -= 6 * (not vx and me.dir in ('up', 'down')); q = Clump(a + (off(me) * 3 if me.dir in ('right', 'left') else 5 * (1 if (at == 'ls') == (me.dir == 'down') else -1)) * (not vx) + vx, b, h + 2, vx, 0, vu, r, 0, cut=random.randrange(3), z=z); q.c = me.c; me.c.pieces.append(q)
def live3(me):
    m, c = me.mind, me.c; t = c.t - m.setdefault('t0', c.t); m.setdefault('ice', 6.0); m.setdefault('near', 3.0); m.setdefault('next', {'right': 22, 'down': 44, 'left': 66, 'up': 34}[me.dir]); mode = CALM; fast = abs(me.vx) > 2.4; m['run'] = m.get('run', 0) + 1 if fast else m.get('run', 0)
    if m.get('shut'): mode = SHUT; m['ice'] = 7
    elif m.get('crack') == 1: m['crack'] = 2; mode = CRACKED
    elif m.get('crack') == 2: m['crack'] = 0; m['ice'] = 0; m['near'] = 3; m['run'] = 0; m['flown'] = 0; m['bare'] = m.get('long', 12); burst(me, m['way'], m['size'])
    elif m.get('hold', 0): mode = CRACKED
    elif fast: mode = STREAM; m['flown'] = 0
    elif m['run'] > 7: mode = STREAM if abs(me.vx) > 1 else FLOWN; m['run'] = m['run'] if mode == STREAM else 0; m['flown'] = 14 if mode == FLOWN else 0; m['ice'] = min(m['ice'], 1)
    elif m.get('flown'):
        m['flown'] -= 1; mode = FLOWN
        if not m['flown']: mode = CALM; needles(me, off(me), .8)
    else: m['run'] = 0; m['bare'] = max(0, m.get('bare', 0) - 1); m['ice'] = min(6, m['ice'] + (not m['bare']) * m.get('rate', 1 / 14))
    if mode == CALM and me.calm and m['ice'] >= 6 and m['near'] >= 3 and t >= m['next']: m['next'] = t + 128; m['near'] = 0; m['side'] = me.dir == 'left'; at = 'ls' if m['side'] else 'rs'; a, b, h = me.world(at); c.pieces.append(Floe(a + (5 * off(me) if me.dir in ('right', 'left') else 8 * (1 if at == 'ls' else -1) * (1 if me.dir == 'down' else -1)), b, h - 3, off(me) * .45, 0, .3, 4.6, off(me) * 5, cut=3, z=2)); a, b, h = me.world('tail'); me.dir in ('right', 'left') and c.pieces.append(Floe(a - off(me) * (2 if me.dir in ('right', 'left') else -5), b + 1, h + 3, off(me) * .9, 0, .8, 3.6, off(me) * 7, cut=2, z=2, rest=26))
    elif m['near'] < 3: m['near'] = min(3, m['near'] + 1 / 24)
    n = int(m['near']); me.st = (int(m['ice']), mode, n + 4 if m.get('side') and n < 3 else n)
    if t and m['ice'] > 3 and (c.t * 1 + len(me.dir) * 5) % (15 if not fast else 5) == 0: x, y, h = me.world('nape'); w = off(me); c.pieces.append(Wisp(x + w * 6, y, h - random.uniform(-1, 5), w, random.uniform(9, 13), z=-1))
    if m.get('steam', 0) > 0:
        m['steam'] -= 1
        if m['steam'] % 4 == 0: x, y, h = me.world(('nape', 'rs', 'tail', 'nape', 'ls')[m['steam'] // 4 % 5]); c.puff(x + off(me) * 3, y, h, random.uniform(2.6, 3.8), 'WWyy', 20, vu=.75, vx=off(me) * .3, z=-1)
    m['cold'] = min(1, m.get('cold', .8) + .02) if not me.vx else max(0, m.get('cold', .8) - .2)
def needles(me, way, power): x, y, h = me.world('nape'); [off_him(me, Shard(x + way * (3 + 3 * j), y + (j % 2) * 2 - 1, h - 3 * j, way * power * (.7 + .25 * j), 0, 1.2 - .2 * j, 8 + j % 2 * 2, 1.4, rest=20)) for j in range(3)]
def step(me, i, run):
    m, c = me.mind, me.c; m['rat'] = 6; b = off(me)
    if i in (0, 3):
        a, _ = me.at('rh' if i == 0 else 'lh'); a *= me.dir in ('right', 'left') or 1; frost(c, me.x + a - 1, me.y + (2 if i else 0) + (0 if me.dir in ('right', 'left') else {'down': 3, 'up': -4}[me.dir]), i // 3 + c.t % 2, 46 if me.level == 3 else 22, 1.25 if me.level == 3 else .8)
    if not run or i % 2: return
    if me.level == 2:
        if m['snow'] >= 1: m['snow'] -= 1; clump(me, 'nape', b * 1.3, 1.0, 3)
    elif m['ice'] >= 1: m['ice'] -= 1; shed(me, ('nape', 'rs', 'ls')[i // 2], b, 1.1, (4.5, 5, 4)[i // 2], z=2 if i == 2 else -1)
def blow(me, foe, way, size):
    m, c = me.mind, me.c; x, y, h = me.world('rs')
    if me.level == 2:
        if m.get('snow', 0) >= 2: m['snow'] = 0; [clump(me, 'nape', way * v, u, r, z=-3) for v, u, r in ((3.0, 1.1, 5), (2.3, 1.7, 3.4))]; [c.puff(x + way * q, y - 2, h + 2, 3.6, 'WWWy', 12, vx=way * 1.3, z=-1) for q in (0, 6)]
        elif c.t - m.get('hit', -9) > 3: off_him(me, Shard(x + way * 8, y, h - 4, way * 3.2, 0, .8, 6, 1.1, rest=14))
        m['hit'] = c.t; return
    if m.get('crack'): return
    if m.get('flown') or m['run'] > 7: m['flown'] = m['run'] = 0; needles(me, way, 3.2); m['steam'] = 16
    elif m['ice'] >= 3: m.update(crack=1, way=way, size=size); c.stop = max(c.stop, 3); size > 1.5 and [spike(c, me.x + way * (24 + 11 * j), me.y + (4, -3)[j], 11 + 3 * j, way * 16, 2 + 3 * j) for j in range(2)]
    elif c.t - m.get('hit', -9) > 3: [off_him(me, Shard(x + way * 8, y + j - 1, h - 3 * j, way * (3.4 - j * .5), 0, 1.4 - j * .5, 7 - j, 1.2, rest=20)) for j in range(3)]
    m['hit'] = c.t
RIM = ((-17, 3), (17, 2), (-6, 7), (9, 6), (-22, -3))
def under(me, sc):
    if me.level == 3 and not me.lift:
        k = me.mind.get('cold', 0) * min(1, .35 + me.mind.get('ice', 6) / 6); s = .72 if me.dir in ('up', 'down') else 1
        for j, (x, y) in enumerate(RIM):
            q = max(0, min(1, k * 2.4 - j * .3))
            if q > .2: sc.flat(Cell(tuft(q, j, .8), True), me.x + x * s, me.y + y)
REAR = P(tilt=-46, rh=(11, 3, 27), lh=(11, 5, 28), chest=(0, -2, 1), head=(0, 1, 0), pitch=-10, jaw=1, mane=1.6, rf=(5, -6, 0), lf=(5, -3, 0))
def PEAK(level):                                    # the ice closes over him, he is a block of it and they come up to look; cracks; it bursts, and a dark wolf stands there
    c = Stage(176, 100); me = Wolf(c, 62, 66, level); m = me.mind; m['next'] = 999; m['ice'] = 2; m['rate'] = 1 / 7; foes = [Foe(c, 146, 59), Foe(c, 160, 75), Foe(c, 176, 66, big=True)]
    for f, x, y in zip(foes, (93, 97, 118), (59, 75, 66)): f.way = (x, y); f.speed = 1.05
    def s():
        yield from me.stand(32); me.calm = False; m['shut'] = 1; yield from wait(26)
        m['shut'] = 0; m['hold'] = 1; m['ice'] = 7; me.tremble = 1; yield from wait(8); me.tremble = 0; m['hold'] = 0; m.update(crack=2, way=1, size=2.0, long=62, rate=1 / 8); c.stop = 4; c.jolt = 9
        for f in foes: f.way = None; f.hit(9 if f.big else 8, (-.5, .5, 0)[foes.index(f)], 3.0, stun=90, spin=15, size=.8)
        yield from me.play(Key(REAR, 3, 0, 'out')); yield from me.play(Key(P(REAR, tilt=-50), 12, 0, 'both')); foes[2].wreck(2.4, 12, 1); yield from me.play(Key(P(REAR, tilt=-47), 10, 0, 'both')); yield from me.play(Key(P(chest=(0, 1, -2), tilt=6, jaw=1), 5, 0, 'into')); c.thud(me.x + 8, me.y + 2, .8); yield from me.play(Key(P(chest=(0, 1, -2), tilt=5, jaw=.8), 12)); yield from me.settle(8); yield from me.stand(46)
        yield from wait(20)
    return c.film(s(), n=160)
