# tree.py: Uprooted, the tree the werewolf fights with. a Down to the Stump, b Root Ball, c Timber (plans/form-wolf.txt 4; scratch/wolf/tree/page.txt)
# the tree is no prop of beast.py: a skeleton of limbs of its own, drawn crisp (bark, twigs of one px) and laid into him by depth
from scene import *
import random, copy
RD = math.radians; SINK = .42                        # how much of a depth the view shows as down: more than his body's .25, so a sweep to him or away still reads
LEN = (0, 38, 43, 53); CUT = {1: (99, 23, 14, 0), 2: (99, 27, 17, 0), 3: (99, 33, 21, 0)}; BALL = (0, 2.4, 5.6, 6.0); FAT = (0, 1.7, 3.3, 4.4)
def axes(az, el):                                    # along the tree, across it in its plane of lift, across to his left. az 0 ahead, + to his left; el 90 upright, over 90 back over him
    ca, sa, ce, se = math.cos(RD(az)), math.sin(RD(az)), math.cos(RD(el)), math.sin(RD(el)); return (sa * ce, ca * ce, se), (-sa * se, -ca * se, ce), (ca, -sa, 0)
def grown(lv, seed=0):
    """-> trunk points [(s, a, b, r)], limbs [(s0, kind, [(s, a, b, r)])], twig ends to hang things on"""
    R = random.Random((11, 23, 41)[lv - 1] + seed); L = LEN[lv]; limbs = []; ends = []
    wob = {1: (0, .9, -.5, .8, -.6, 0), 2: (0, 2.2, -1.6, 1.4, -1.0, 1.2), 3: (0, -1.8, 1.6, -.8, 1.0, 2.0)}[lv]
    trunk = [(L * k / 5, w, w * .4, FAT[lv] * (1 - (.75 if lv == 1 else .62 if lv == 2 else .66) * (k / 5) ** 1.1)) for k, w in enumerate(wob)]
    def on(s): k = min(4, int(s / L * 5)); q = s / L * 5 - k; return [lerp(a, b, q) for a, b in zip(trunk[k], trunk[k + 1])]
    def branch(s0, ang, phi, n, r, curl=0, fork=1, kind='wood', at=None):
        p = list(at or on(s0)); p[0] = at[0] if at else s0; out_ = [(p[0], p[1], p[2], r)]; a = ang; m = 4
        for i in range(m):
            q = n / m; a += curl; p = [p[0] + math.cos(RD(a)) * q, p[1] + math.sin(RD(a)) * math.cos(RD(phi)) * q, p[2] + math.sin(RD(a)) * math.sin(RD(phi)) * q]; out_.append((*p, max(.4, r * (1 - (i + 1) / m * .8))))
        limbs.append((s0, kind, out_)); ends.append((s0, out_[-1][:3]))
        if fork:
            for j, (w, g) in enumerate(((2, 34), (3, -30))[:1 + (fork > 1)]): branch(s0, a + g, phi + 15 * (j * 2 - 1), n * (.55 - .1 * j), max(.45, r * .55), -curl * .6, fork - 1 if fork > 1 and j == 0 else 0, kind, out_[w][:3])
    if lv == 1:
        for s0, ang, phi, n in ((15, 62, 180, 9), (20, 52, 0, 12), (25, 50, 185, 12), (29, 40, 10, 10), (33, 34, 175, 7), (27, 52, 95, 8)): branch(s0, ang, phi, n, .8, -7, 1)
        for ang, phi, n in ((150, 10, 6), (140, 175, 7), (165, 90, 6), (150, -80, 6), (172, 0, 7)): branch(1, ang, phi, n, .8, 6, 0, 'root')
    if lv == 2:
        for s0, ang, phi, n, r in ((17, 62, 0, 9, 1.9), (22, 54, 180, 13, 2.0), (29, 40, 15, 13, 1.7), (34, 44, 190, 10, 1.4), (26, 60, 95, 9, 1.3), (32, 55, -85, 9, 1.2), (40, 16, 60, 8, 1.2)): branch(s0, ang, phi, n, r, -8, 2)
        for ang, phi, n in ((118, 0, 9), (125, 180, 10), (150, 40, 10), (155, 215, 10), (120, 95, 8), (120, -90, 9), (175, 0, 9)): branch(0, ang, phi, n, 1.3, 10, 1, 'root')
    if lv == 3:
        for s0, ang, phi, n, r in ((21, 72, 0, 14, 2.4), (27, 60, 182, 17, 2.7), (35, 44, 12, 19, 2.6), (41, 40, 186, 16, 2.0), (31, 64, 95, 12, 1.7), (38, 58, -88, 12, 1.6), (49, 24, 30, 11, 1.7), (50, 30, 200, 9, 1.4)): branch(s0, ang, phi, n, r, -9, 2)
        for ang, phi, n in ((100, 0, 13), (106, 180, 14), (143, 15, 15), (150, 195, 15), (112, 95, 12), (112, -90, 12)):
            p = on(0); a = ang; mid = (math.cos(RD(a)) * n * .6, math.sin(RD(a)) * math.cos(RD(phi)) * n * .6, math.sin(RD(a)) * math.sin(RD(phi)) * n * .6); limbs.append((0, 'root', [(0, 0, 0, 2.4), (*mid, 1.7)]))
            for g in (-38, -4, 30): branch(0, a + g, phi, n * .7, 1.25, 15, 0, 'root', mid)      # a hand: a palm, three fingers that curl in
    return trunk, limbs, ends
WOOD = {1: 'nbyWW', 2: 'kwwuu', 3: 'knppi'}; RAW = {1: 'osW', 2: 'osW', 3: 'wrs'}
def bark(lv, kind, s, v, val, raw):                  # one px of wood: tone by the light, the marks of its kind
    k = 0 if val < -.18 else 1 if val < .2 else 2 if val < .62 else 3 if val < .86 else 4; n = noise2(int(s // 2.6), int(v * 2 + 5), lv)
    if lv == 1: k = max(0, k - 1) if kind == 'wood' and noise2(int(s // 1.5), 7, 3) < .2 and v < .3 else k
    if lv == 2:
        m = soft(int(s * .8) + 40, int(v * 3) + 9, 8)
        if kind == 'wood' and raw and m > .66: return 'uos'[min(2, max(0, k - 1))]      # the bark is off
        if val > (.05 if raw else .3) and m < .62 and kind == 'wood': return 'n' if val < .2 else 'l' if val > .8 and m < .5 else 'g'
        k = max(0, k - 1) if n < .22 else k
    if lv == 3:
        if kind == 'wood' and raw and abs(math.sin(v * 5 + s * .16 + math.sin(s * .4))) < .24: return 'k'
        if val > .8: return 'i' if n > .4 else 'b'
        if kind == 'root': return 'k' if val < -.2 else 'n' if val < .25 else 'p' if val < .7 else 'i'
    return WOOD[lv][k]
class Tree:
    """stage 0 whole, 1 the crown gone, 2 a stump. load 0..3 earth in the roots. flip: held by the crown's end, the roots strike. notch 0..3 cuts at its foot"""
    def __init__(s, lv, stage=0, load=0, flip=False, seed=0): s.lv, s.stage, s.load, s.flip, s.notch = lv, stage, load, flip, 0; s.trunk, s.limbs, s.ends = grown(lv, seed); s.bend = [0, 0]; s.fat = float(load); s.t = 0; s.seed = seed; s.bare = 0; s.fist = 0; s.roll = 0; s.open = 1
    earth = True                                     # False: drawn without the earth in its roots
    tw = 0                                           # degrees it is turned about its own trunk: most of its limbs grow in one plane
    @property
    def long(s): return min(LEN[s.lv], CUT[s.lv][s.stage] + 6 * (s.lv == 1 and s.flip))
    @property
    def ball(s): return BALL[s.lv] + s.fat * (1.7, 2.1, 2.5)[s.lv - 1]
    def place(s, at, az, el, yaw, gr, soft_=True):       # -> a place on it -> px round the feet, nearness, height
        d, u, v = axes(az, el); c, q = math.cos(RD(yaw)), math.sin(RD(yaw)); L = LEN[s.lv]; way = -1 if s.flip else 1; bu, bv = s.bend if soft_ else (0, 0); K = max(8, L - gr if way > 0 else gr + 6); X0, Y0, N0 = beast.screen((at[0], at[1] * beast.Q, at[2]), yaw)
        ct, st = math.cos(RD(s.tw)), math.sin(RD(s.tw))
        def place(l, a=0, b=0):
            if s.tw: a, b = a * ct - b * st, a * st + b * ct
            l = (l - gr) * way; k = max(0, l / K) ** 2; a += bu * k; b += bv * k; x, y, z = (d[i] * l + u[i] * a + v[i] * b for i in range(3)); near = y * c - x * q; return X0 + x * c + y * q, Y0 + near * SINK - z, N0 + near, at[2] + z
        return place
    def drawn(s, at, az, el, yaw, gr, low=0, r0=0):
        """at: the grip (out, fwd, up) round the feet. -> {(x, y): (letter, nearness)}, place(). gr: how far from the root's end the grip is; low: height of the ground"""
        place = s.place(at, az, el, yaw, gr); px = {}; cut = s.long
        def put(x, y, z, c_, h):
            if h < low - .4: return
            o = px.get((x, y))
            if o is None or z >= o[1]: px[x, y] = (c_, z)
        def seg(A, B, ra, rb, kind, s0, s1, raw):
            dx, dy = B[0] - A[0], B[1] - A[1]; n = math.hypot(dx, dy)
            if max(ra, rb) < .85:
                m = max(1, round(max(abs(dx), abs(dy))))
                for i in range(m + 1): t = i / m; put(round(A[0] + dx * t), round(A[1] + dy * t), lerp(A[2], B[2], t) + .3, WOOD[s.lv][(3, 2, 3)[s.lv - 1]] if dx < abs(dy) * 3 else WOOD[s.lv][2], lerp(A[3], B[3], t))
                return
            r = max(ra, rb); ux, uy = (dx / n, dy / n) if n > .01 else (1, 0)
            for x in range(math.floor(min(A[0], B[0]) - r), math.ceil(max(A[0], B[0]) + r) + 1):
                for y in range(math.floor(min(A[1], B[1]) - r), math.ceil(max(A[1], B[1]) + r) + 1):
                    e, f = x - A[0], y - A[1]; t = max(0, min(1, (e * ux + f * uy) / n if n > .01 else 0)); ox, oy = e - dx * t, f - dy * t; w = lerp(ra, rb, t); m = math.hypot(ox, oy) / w
                    if m > 1: continue
                    side = (-ox * uy + oy * ux) / w; lit = (-.5 * ox - .68 * oy) / w + .62 * math.sqrt(1 - m * m)
                    if raw and s.notch:              # the cut the claws made: a wedge bitten into the one trunk, open to where he stands
                        D = (.55, .66, .84)[s.notch - 1]; dp = (1 + side * s.open) / 2; g = abs(lerp(s0, s1, t) - (9, 12, 14)[s.lv - 1]); hh = (2.4, 3.2, 4.2)[s.notch - 1] * (1 - dp / D)
                        if dp < D and g < hh + .8:
                            if g < hh - .9: continue
                            put(x, y, lerp(A[2], B[2], t) + w, 's' if lerp(s0, s1, t) < (9, 12, 14)[s.lv - 1] else 'o', lerp(A[3], B[3], t) + 1); continue
                    put(x, y, lerp(A[2], B[2], t) + math.sqrt(1 - m * m) * w * .8, bark(s.lv, kind, lerp(s0, s1, t), side if uy <= .2 else -side, lit, raw), lerp(A[3], B[3], t) + 1)
        for s0, kind, pts in s.limbs:
            if (kind == 'wood' and s0 > cut - 3) or s0 < r0 and kind == 'root' and r0: continue
            if s.lv == 3 and kind == 'root': fl = 1 + .2 * math.sin(s.t * .11 + pts[-1][1]) - .25 * s.fist; pts = [(p[0] * (2 - fl), p[1] * fl, p[2] * fl, p[3]) for p in pts]      # the hands open and shut
            if s.lv == 1 and s.flip and kind == 'root': pts = [(p[0] * 1.5 - 1, p[1] * 1.9, p[2] * 1.9, p[3] * 1.35) for p in pts]      # held by the crown, the roots are what is seen
            P_ = [place(*p[:3]) for p in pts]
            for i in range(len(pts) - 1): seg(P_[i], P_[i + 1], pts[i][3], pts[i + 1][3], kind, pts[i][0], pts[i + 1][0], False)
        for a, b in zip(s.trunk, s.trunk[1:]):
            if a[0] >= cut: break
            t = min(1, (cut - a[0]) / (b[0] - a[0])); b = [lerp(p, q_, t) for p, q_ in zip(a, b)]
            if s.stage: a, b = (*a[:3], a[3] * 1.12), (*b[:3], b[3] * 1.12)
            seg(place(*a[:3]), place(*b[:3]), a[3], b[3], 'wood', a[0], b[0], True)
        if s.stage and cut:                          # torn wood where it broke: long pale spikes
            w = FAT[s.lv]
            for j, (o, l) in enumerate(((-.8, 3), (-.25, 6), (.3, 4), (.8, 7))): seg(place(cut - 1, o * w, 0), place(cut + l * (.55 + .2 * s.lv), o * w * 1.1, 0), max(.9, w * .42), .3, 'raw', 0, 1, False); [px.__setitem__(p_, (RAW[s.lv][j % 3], px[p_][1] + .2)) for p_ in line_(place(cut, o * w, 0), place(cut + l * (.55 + .2 * s.lv), o * w * 1.1, 0)) if p_ in px]
        R = s.ball
        if s.earth and (s.lv > 1 or s.fat > .2):     # the earth in the roots: lumps, stones, grass still on it
            A = place(-R * .45, 0, 0); m = math.ceil(R * 1.2)
            for x in range(-m, m + 1):
                for y in range(-m, m + 1):
                    e = math.hypot(x, y * 1.06) / R + (soft(x + 40, y + 40, 5 + s.lv) - .5) * .42
                    if e > 1: continue
                    lit = (-.5 * x - .68 * y) / R + .5 * math.sqrt(max(0, 1 - e * e)); cr, sr = math.cos(RD(s.roll)), math.sin(RD(s.roll)); X_, Y_ = round(x * cr + y * sr), round(-x * sr + y * cr); n = noise2((X_ + 40) // 2, (Y_ + 40) // 2, 3 + s.lv); stone = noise2((X_ + 60) // 3, (Y_ + 61) // 3, 9) < .1 + .05 * s.fat
                    c_ = ('n' if lit < 0 else 'b' if lit < .55 else 'y') if stone else 'k' if lit < -.35 else ('w' if lit < .3 else 'u') if n > .25 else ('k' if lit < .1 else 'w')
                    if s.lv == 3 and not stone: c_ = {'u': 'w', 'w': 'n' if n < .5 else 'w'}.get(c_, c_)
                    put(round(A[0]) + x, round(A[1]) + y, A[2] + math.sqrt(max(0, 1 - e * e)) * R * .5, c_, A[3] + R)
        s.hang(px, place, put); return px, place
    def hang(s, px, place, put):                     # what lives on it
        t = s.t; cut = s.long
        if s.stage == 0:
            E = [e for z, e in s.ends if z > 12]; pick = {1: (0, 3, 6, 9, 12), 2: (2, 7), 3: tuple(range(0, len(E), 2))}[s.lv]
            for j in pick:                           # the last leaves rattle
                if j >= len(E) or j % 5 < s.bare: continue
                x, y, z, h = place(*E[j]); o = round(math.sin(t * .35 + j * 2) * .8 - s.bend[1] * .1); f = (t // 5 + j) % 4
                for a, b, c_ in {1: ((0, 1, 's'), (o, 2, 'o'), (o + 1, 2, 's')), 2: ((0, 1, 'g'), (o, 2, 'g'), (o + 1, 1, 'l')), 3: ((0, 1, 'r'), (o, 2, 'r'), (o + 1, 1, 'w' if f else 'r'), (o, 3, 'w'), (o - 1, 2, 'r'))}[s.lv]: put(round(x) + a, round(y) + b, z + 1, c_, h)
        if s.lv == 2:
            for j, (l, n) in enumerate(((9, 6), (15, 8), (24, 7))):       # bark hangs off in strips and swings
                if l > cut - 2: continue
                x, y, z, h = place(l, -FAT[2] * .8, 0); w = math.sin(t * .13 + j * 2) * .22 - s.bend[1] * .05 - s.bend[0] * .05; a = 0
                for i in range(n): a += w * .5; X = round(x + a); [put(X + g, round(y) + i, z + 1.5, 'uwk'[g] if i < n - 1 else 'w', h - i) for g in (0, 1)]
            for j, (l, o) in enumerate(((7, 1), (12, 1), (19, 1))):       # shelves of fungus, the one warm light on it
                if l > cut - 2: continue
                x, y, z, h = place(l, o * FAT[2] * .75, .8); x, y = round(x), round(y); [put(x + a, y + b, z + 3, c_, h) for a, b, c_ in ((-2, 0, 's'), (-1, 0, 's'), (0, 0, 's'), (1, 0, 'o'), (-1, -1, 'W'), (0, -1, 's'), (-1, 1, 'o'), (0, 1, 'w'))]
def line_(A, B): m = max(1, round(max(abs(B[0] - A[0]), abs(B[1] - A[1])))); return [(round(lerp(A[0], B[0], i / m)), round(lerp(A[1], B[1], i / m))) for i in range(m + 1)]
def inkz(px):                                        # its outline, as near as what it goes round
    o = dict(px)
    for (x, y), (c, z) in px.items():
        for a, b in N4:
            q = (x + a, y + b)
            if q not in px and (q not in o or o[q][1] < z): o[q] = ('k', z)
    return o
N4 = beast.N4
CROW = dict(sit=('.kkk..', 'skWkk.', '.kkbkk.', '.kkbbkk', '..kkkbkk', '...k..kk'), up=('kk...kk.', '.kbk.kbk', '..kbkbk.', 'skkkkkkk', '..kkkk..'), mid=('........', 'kbbk.kbk', '.kkbbkk.', 'skkkkkkk', '...kkk..'), down=('........', '........', 'skkkkkkk', '.kkbbkk.', 'kbk..kbk'))
CROW = {k: {(x - 3, y - (5 if k == 'sit' else 3)): c for y, r in enumerate(v) for x, c in enumerate(r) if c != '.'} for k, v in CROW.items()}
def own(fn):                                         # draws where it lies, over him too
    def d(s, sc):
        c = getattr(s, 'c', None) or s.me.c; c.free = True; fn(s, sc); c.free = False
    return d
class Crow:                                          # sits on a twig, goes up at a blow, comes back by itself; sent at a foe it dives, strikes, goes up again
    def __init__(s, me, j): s.me, s.j = me, j; s.fly = 0; s.x = s.y = 0; s.up = 0; s.f = 1; s.n = 0; s.prey = None; s.dy = 0
    def seat(s):
        q = s.me.where.get('seats', [])
        return q[s.j % len(q)] if q else None
    def scare(s, n=34): s.n = n + s.j * 5; s.a0 = random.uniform(.6, 1.6) + s.j * 2.1; s.fly = max(1, s.fly)
    def dive(s, foe): s.prey = foe; s.scare(44) if not s.fly else None; s.n = max(s.n, s.fly + 24)
    def step(s):
        q = s.seat()
        if not s.fly:
            if q is None: s.scare(20); return
            s.x, s.up = q; s.y = s.me.y; s.f = s.me.f; return
        s.fly += 1; ho = q or (s.me.x - 20 * s.me.f, 40 + s.j * 4); a = s.a0 + s.fly * .16; k = min(1, s.fly / 12); p = s.prey
        if p and p.hidden: p = s.prey = None
        if p and s.fly > 5:
            dx, du = p.x - s.x, p.lift + p.high + 3 - s.up; m = math.hypot(dx, du) or 1; v = min(m, 5.4); s.x += dx / m * v; s.up += du / m * v; s.f = 1 if dx > 0 else -1
            if m < 6: s.prey = None; p.hit(1.5 * s.f, 0, 2, 20, 8 * s.f); clap(s.me.c, p.x, p.y, p.high + 2, 3, .5); s.me.c.burst('kkn', p.x, p.y, 12, 3, 1.8, lift=1.6, shape='quill', g=.08, life=20, sway=.4, glow=False)
            return
        if s.fly < s.n: tx, tu = s.me.x + math.cos(a) * (30 + 6 * s.j), 50 + 9 * math.sin(a * 1.4 + s.j) + s.j * 3
        else: tx, tu = ho; k = 1
        g = .1 if s.fly < s.n else min(.5, .1 + (s.fly - s.n) * .03); dx, du = (tx - s.x) * g, (tu - s.up) * g; m = math.hypot(dx, du); z = min(1, 4.2 / max(m, .1)); s.x += dx * z; s.up += du * z + (.8 if s.fly < 6 else 0); s.f = 1 if dx > 0 else -1
        if s.fly > s.n and q and math.hypot(s.x - q[0], s.up - q[1]) < 2: s.fly = 0
    def draw(s, sc):
        k = 'sit' if not s.fly else 'down' if s.prey and s.fly > 5 else ('up', 'mid', 'down', 'mid')[(s.fly // (1 if s.fly < 10 else 2) + s.j) % 4]; px = CROW[k]; px = px if s.f < 0 else {(-x, y): c for (x, y), c in px.items()}
        if s.fly: px = ink(px)
        sc.put(Cell(px, True), s.x, s.me.y, lift=s.up, shadow=False, z=7)
    draw = own(draw)
DEP = (9999, 9999)                                   # where his px carry how near each lies, out of the pose's cache
def stash(px, F, S, dep, me): px[DEP] = dep
class K(Key):
    """a Key that also takes the tree: g the grip (out, fwd, up), az el its way, gr how far from the root he holds it, two 0 left paw alone .. 1 both. sweep: it smears"""
    def __init__(s, pose, n, go=0, how='out', g=None, az=None, el=None, gr=None, two=1, sweep=False, **k): super().__init__(pose, n, go, how, **k); s.g, s.az, s.el, s.gr, s.two, s.sweep = g, az, el, gr, two, sweep
class Woods(Wolf):
    def __init__(s, c, x, y, lv, dir='right', stage=0, load=0, flip=False):
        super().__init__(c, x, y, lv, dir); s.T = Tree(lv, stage, load, flip); s.paint = stash; s.key = lambda me: 'tree'; s.two = 0; s.G, s.az, s.el, s.gr = s.home(); s.was = None; s.sweep = False; s.arc = []; s.where = {}; s.now_ = None; s.vel = (0, 0); s.crows = [Crow(s, j) for j in range(3)] if lv == 3 and not flip and not stage else []; s.old = (s.az, s.el)
        for q in s.crows: c.each.append(lambda sc, t, q=q: (q.step(), q.draw(sc)))
        c.each.append(lambda sc, t: smear(sc, s))
    def home(s): lv = s.level; return ((7.0, 11.5, 10.5), -10, (132, 134, 136)[lv - 1], (7, 9, 11)[lv - 1]) if not (s.T and s.T.flip) else ((7.0, 11.5, 9.5), -10, (126, 138, 140)[lv - 1], (22, 20, 23)[lv - 1])
    def live(s):
        q = Pose(super().live())
        if not s.T: return q
        off = 1.4 + beast.MM[s.level - 1] * 1.2; d = axes(s.az, s.el)[0]; w = -1 if s.T.flip else 1; g = s.grip_()
        l = g if s.two < .02 else tuple(a + b * 6.5 * s.two for a, b in zip(g, d)); q.lh = (l[0] - off, l[1], l[2]); q.ld = None
        if s.two > .02: r = (-g[0] - off, g[1], g[2]); q.rh = r if s.two > .98 else beast.swung(q.rh or Pose.HOME['rh'], r, s.two); q.rd = None
        return q
    def grip_(s): return s.G if s.two > .02 else (s.G[0], s.G[1], s.G[2] + s.p.hip[2] * .7 + (.6 * beast.BREATH[s.breath % 8] if s.calm else 0))
    def yaw(s): return round((beast.YAW[s.dir] + s.p.spin) % 360 / 5) * 5 % 360
    def spot(s, l, a=0, b=0):                        # a place on the tree -> x, y, height in the world
        x, y, _, h = s.T.place(s.grip_(), s.az, s.el, s.yaw(), s.gr)(l, a, b); return s.x + x, s.y, -y + s.lift
    def tick(s):
        super().tick()
        if not s.T: return
        T = s.T; T.t += 1; yaw = beast.YAW[s.dir] + s.p.spin; ve = max(-40, min(40, s.el - s.old[1])); va = max(-40, min(40, ((s.az + s.p.spin * -1 - s.old[0]) + 180) % 360 - 180)); s.old = (s.az - s.p.spin, s.el); m = (.32, .2, .2)[s.level - 1]
        T.bend[0] += (-ve * m - T.bend[0]) * .4; T.bend[1] += (-va * m - T.bend[1]) * .4; T.fat += (T.load - T.fat) * .35
        alive(s)
    def sample(s, T, st):                            # the way its outer half takes, for the smear
        g, az, el, gr, x, y, l, yaw = st; f = T.place(g, az, el, yaw, gr, False); far = T.long if not T.flip else 0; near_ = gr + (T.long - gr) * .25 if not T.flip else gr * .55; out_ = []
        for j in range(9): q = f(lerp(near_, far + (3 if not T.flip else -T.ball), j / 8)); out_.append((x + q[0], q[1] - l + y))
        return out_
    def seats_(s): E = sorted((q for q in s.T.ends if q[0] > 20), key=lambda q: q[1][1]); return [E[i] for i in (0, 4, 9) if i < len(E)]      # the twigs that stand up while he carries it
    def state(s): return (s.G, s.az, s.el, s.gr, s.x, s.y, s.lift, beast.YAW[s.dir] + s.p.spin)
    def cell(s):
        px = dict(s.raw()); dep = px.pop(DEP, {})
        if s.T and not px: place = s.T.place(s.grip_(), s.az, s.el, s.yaw(), s.gr); s.where['seats'] = [(s.x + a, s.lift - b + 1) for a, b in (place(*e)[:2] for z, e in s.seats_())]      # the dry run: the crows must live alike
        if s.T and s.T.stage < 3 and px:
            tr, place = s.T.drawn(s.grip_(), s.az, s.el, s.yaw(), s.gr, -s.lift); s.where['seats'] = [(s.x + a, s.lift - b + 1) for a, b in (place(*e)[:2] for z, e in s.seats_())]
            h = beast.screen(s.F.head.c, s.yaw()); bias = FAT[s.level] * .8 + 1.2; front = s.F.yaw < 30 or s.F.yaw > 330; face = 5 if front else 7
            for q, (c_, z) in inkz(tr).items():
                if q in px:
                    w = dep.get(q)
                    if w is None: w = max((dep[u] for a, b in N4 if (u := (q[0] + a, q[1] + b)) in dep), default=h[2] + 2)
                    if math.hypot((q[0] - h[0]) / (1 if front else 1.35), q[1] - h[1] + 1) < face and not 120 < s.F.yaw < 240: continue
                    if w > z - bias: continue
                px[q] = c_
        for g in s.over: px.update(g(s))
        return Cell({q: s.tint.get(v, v) for q, v in px.items()} if s.tint else px, True)
    def play(s, *ks):
        s.calm = False
        for k in ks:
            a, x, y, l0 = s.p, s.x, s.y, s.lift; g0, z0, e0, r0, t0_ = s.G, s.az, s.el, s.gr, s.two; s.sweep = k.sweep if isinstance(k, K) else False; k_ = k if isinstance(k, K) else K(k.pose, k.n, k.go, k.how, two=s.two)
            for i in range(k.n):
                was = s.state()
                for j in range(1, 7):
                    t = lerp(EASE[k.how](i / k.n), EASE[k.how]((i + 1) / k.n), j / 6); s.p = a.mix(k.pose, t)
                    if s.dir in ('up', 'down'): s.y = y + k.go * t * (1 if s.dir == 'down' else -1); s.x = x + k.side * t
                    else: s.x = x + k.go * t * s.f; s.y = y + k.side * t
                    if k.lift is not None: s.lift = lerp(l0, k.lift, t)
                    s.G = tuple(lerp(p, q, t) for p, q in zip(g0, k_.g or g0)); s.az = lerp(z0, z0 if k_.az is None else k_.az, t); s.el = lerp(e0, e0 if k_.el is None else k_.el, t); s.gr = lerp(r0, r0 if k_.gr is None else k_.gr, t); s.two = lerp(t0_, k_.two, t)
                    if s.sweep and s.T:
                        if i == 0 and j == 1 and (not s.arc or s.c.t - s.arc[-1][0] > 1): s.arc = []; s.seed = random.randrange(99)
                        s.arc.append((s.c.t, s.sample(s.T, s.state())))
                yield
            s.sweep = False
    draw = own(Wolf.draw)
    def settle(s, n=8):
        g, az, el, gr = s.home(); yield from s.play(K(s.rest, n, how='both', lift=0, g=g, az=az, el=el, gr=gr, two=0)); s.calm = True
def smear(sc, me):                                   # by level: 1 the twigs rake, 2 a torn crescent of bark and raw wood, 3 a night dark sweep with a pale rim
    A = [(t, p) for t, p in me.arc if me.c.t - t < (4, 5, 7)[me.level - 1]]; me.arc = A
    if len(A) < 3: return
    lv = me.level; px = {}; n = len(A); sd = getattr(me, 'seed', 0); now = me.c.t; run = 0
    for i in range(n - 1):
        (t0, p), (t1, q) = A[i], A[i + 1]; k = (i + 1) / n; old = now - t1; m = max(1, math.ceil(math.dist(p[8], q[8]) * 1.2)); run += math.dist(p[8], q[8])
        for h in range(m):
            f = h / m
            for j in range(0, 33):
                r = j / 32; a = r * 8; b = min(7, int(a)); X = lerp(lerp(p[b][0], p[b + 1][0], a - b), lerp(q[b][0], q[b + 1][0], a - b), f); Y = lerp(lerp(p[b][1], p[b + 1][1], a - b), lerp(q[b][1], q[b + 1][1], a - b), f)
                if lv == 1:
                    lane = int(r * 11)
                    if lane % 2 or lane < 3 or k < .2 + .5 * noise2(lane, sd, 1) or (old > 1 and soft(run + h, lane * 9, sd) < .25 * old): continue
                    c_ = 'W' if k > .75 else 'y' if k > .5 else 'b'
                else:
                    edge = 1 - r; lo = (.5 if lv == 2 else .28) + (1 - k) * .45; tear = soft((run + h) * .6, r * 26, sd)
                    if r < lo or tear < (1 - k) * .55 + old * .1 - (r > .85) * .15: continue
                    if lv == 2: c_ = 's' if edge < .07 and k > .4 else 'o' if edge < .2 else 'u' if edge < .36 or tear > .62 else 'w'
                    else: c_ = 'W' if edge < .05 and k > .45 else 'y' if edge < .1 and k > .2 else 'b' if edge < .16 else 'p' if tear > .66 and r > .5 else 'n' if tear > .3 else 'k'
                px[round(X - me.x), round(Y - me.y)] = c_
    if px:
        if lv == 1: px = {**{(x, y + 1): 'n' for (x, y), v in px.items() if v == 'W'}, **px}
        sc.put(Cell({q: c for q, c in (ink(px) if lv > 1 else px).items() if q[1] < 6}, True), me.x, me.y, shadow=False, z=-.5)
def alive(s):                                        # what falls off it while he just stands, by level
    t = s.c.t; lv = s.level; T = s.T
    if T.stage > 2: return
    if T.flip or T.stage: 
        if lv > 1 and t % (9 - 2 * int(T.fat)) == 0: x, y, u = s.spot(-T.ball * .5); s.c.bit(x + random.uniform(-T.ball, T.ball) * .7, y, max(1, u - T.ball * .6), 0, 0, 0, .2, 30, 'uwk', shape='flake', rest=14, glow=False)
        return
    if lv == 1 and t % 26 == 5: x, y, u = s.spot(26, 4); s.c.bit(x, y, u, -.3, 0, .1, .02, 46, 'soou', shape='leaf', sway=.7, rest=16)
    if lv == 2:
        if t % 8 == 0: x, y, u = s.spot((7, 12, 19)[t // 8 % 3], 2); s.c.rise_('sso', x, y, u - 2, 1, 2, .35, 22, shape='dot', sway=.4)
        if t % 13 == 3: x, y, u = s.spot(-3); s.c.bit(x + random.uniform(-4, 4), y, max(1, u - 5), 0, 0, 0, .2, 30, 'uwk', shape='chip', rest=16, glow=False); s.c.bit(x + 3, y + 1, max(1, u - 6), .2, 0, 0, .2, 30, 'uuw', shape='flake', rest=14, glow=False)
    if lv == 3:
        if t % 15 == 4: x, y, u = s.spot(random.uniform(28, 48), random.uniform(-12, 12)); s.c.bit(x, y, u, -.2, 0, .1, .022, 60, 'rrrw', shape='leaf', sway=.8, rest=20)
        if t % 34 == 10: x, y, u = s.spot(44, 4); s.c.bit(x, y, u, -.2, 0, .2, .016, 60, 'kkn', shape='quill', sway=.9, rest=18, glow=False)
def film(c, g):                                      # as long as its script runs, to the frame
    end = []
    def whole(): yield from g; end.append(len(c.sc.frames) + 1)
    c.run(whole(), n=300); c.sc._close(); return c.sc.frames[:end[0] if end else 300]
class Grove(Stage):                                  # nothing that flies, bursts or smokes is drawn over his body: it goes by behind him
    def __init__(s, *a, **k):
        super().__init__(*a, **k); s.free = s.crowd = False; put = s.sc.put
        def behind(cell, x, y, lift=0, flip=False, shadow=True, z=0):
            me = s.me
            if me and not s.free and me.last:
                X, Y = round(x) - round(me.x), round(y) - round(lift) - round(me.y) + round(me.lift); cell = cell.flip() if flip else cell; flip = False; px = {q: v for q, v in cell.px.items() if (q[0] + X, q[1] + Y) not in me.last}; cell = Cell(px, cell.glow)
                if not px: return
            put(cell, x, y, lift, flip, shadow, z)
        s.sc.put = behind
def scrapped(c, f, n=6, power=1.0, way=0):           # a foe in lumps: thrown clear of him, behind him, soon gone
    q = f.cell(); f.hidden = True; me = c.me; w0 = 1 if f.x >= me.x else -1; L = parts(q, n, 3)
    for px, mx, my in L[:max(3, len(L) - n // 5)]:
        w = way or w0; X = f.x + mx; end = X + w * random.uniform(8, 42) * power; end = me.x + w0 * random.uniform(32, 48) if abs(end - me.x) < 32 else end; vu = random.uniform(1.6, 3.4); h = max(1, f.lift - my); air = (vu + math.sqrt(vu * vu + .68 * h)) / .34
        c.pieces.append(Piece(px, X, f.y - random.uniform(4, 9), h, (end - X) / air, 0, vu, .34, random.choice((-.2, .15, .25)), 10, 0, z=-3))
WHIRL = []
def whirl_(k):                                       # the game's own stun sign (sheet row 49, cells 21 to 24)
    if not WHIRL:
        from PIL import Image
        p = Image.open(os.path.join(ROOT, 'assets', 'sheet.png')).convert('RGBA').load(); near_ = lambda v: min((c for c in 'kwnruglosipbyeW' if c in RGB), key=lambda c: sum((a - b) ** 2 for a, b in zip(RGB[c], v)))
        for j in range(21, 25): WHIRL.append(Cell({(x - 3, y - 3): near_(p[j * 16 + x, 49 * 16 + y][:3]) for x in range(16) for y in range(16) if p[j * 16 + x, 49 * 16 + y][3]}, True))
    return WHIRL[k % 4]
class Mob(Foe):                                      # rocks when struck and swings back; keeps 17 px of its own; a big one is felled and lies under what fell on it, or slumps with the stun's whirl over it
    lv = 0; pin = 0; deep_ = 0; laid = 0; jar = 0; whirl = 0; last_ = False; side = 1
    def hit(s, vx=1.5, *a, **k):
        s.hits -= not k.get('scrap', True)
        up = k.get('up', a[1] if len(a) > 1 else 0)
        if not s.big and up: far = up * 4.4 + 5; room = (160 - s.x if vx > 0 else s.x - 16); vx = math.copysign(min(abs(vx), max(.4, room / far)), vx)      # thrown as far as the picture goes
        super().hit(vx, *a, **k)
        if s.big: s.jar = 5; s.vx = 0 if s.pin > 0 else vx * .45; s.lv += 0 if s.pin > 0 else max(-.12, min(.12, vx * .04)); s.sq = 1 if s.pin > 0 else .93
        elif not s.vu: s.lv += max(-.2, min(.2, vx * .07))
    def daze(s, n): s.stunned = s.whirl = n; s.side = 1 if s.x > s.c.me.x else -1
    def under(s, n): s.pin = n; s.side = 1 if s.x > s.c.me.x else -1; s.lean = s.lv = 0
    def tick(s):
        air = s.lift > 0; super().tick(); s.lean += s.lv; s.pin -= 1; s.jar -= 1; s.whirl -= 1; s.shake = s.jar > 0; s.z = -4 if s.pin > 0 or s.laid else 0
        if (s.hits or s.last_) and not s.hidden and not s.big:
            if not -14 < s.x < 190: s.hidden = True; return
            if air and s.lift <= 0 and (s.last_ or s.hits > 1 and s.stunned < 24): s.wreck(way=1 if s.vx > 0 else -1); return      # the second fall is its last
        s.laid = min(1, s.laid + .3) if s.pin > 0 else max(0, s.laid - .2)
        if s.pin > 0: s.stunned = max(s.stunned, 6); s.vx = s.lean = s.lv = 0; return
        if s.lift <= 0 and not s.grip and not s.hidden:
            for o in s.c.foes:
                d = s.x - o.x; m = 17 + 7 * (s.big or o.big)
                if o is not s and not o.hidden and o.lift < 6 and abs(d) < m and abs(s.y - o.y) < 9: s.x += (1 if d > 0 or (d == 0 and s.c.foes.index(s) > s.c.foes.index(o)) else -1) * min(1.4, (m - abs(d)) * .3) * (.3 if s.big else 1)
        s.sq += ((.9 if s.whirl > 0 else 1) - s.sq) * .3; s.lv = (s.lv - (s.lean - (.2 * s.side if s.whirl > 0 else 0)) * .22) * .74
    def cell(s):
        k = s.lean; s.lean = k if abs(k) > .02 else 0; q = super().cell(); s.lean = k
        if s.laid > .05: a = EASE['into'](s.laid) * 82 * s.side; q = ground_(rot(q, a)); d = round(10 * s.laid * s.side); q = Cell({(x - d, y): v for (x, y), v in q.px.items()}, q.glow)
        if s.deep_: d = round(s.deep_); q = Cell({**{(x, y + d): v for (x, y), v in q.px.items() if y + d <= 0}, **{(x, y): HEAP[x, y] for x, y in HEAP if y > -(d + 1) * (1 - (x / 17) ** 2) - soft(x + 20, 4, 3) * 2.4}}, q.glow)
        return q
    def draw(s, sc):
        super().draw(sc)
        if s.whirl > 6 and not s.hidden: sc.over(whirl_(s.c.t // 5), s.x + 4 * s.side, s.y - 31)
    def wreck(s, power=1.8, n=6, way=0):
        if s.hidden: return
        s.stunned = 0; s.sq = 1; s.lean = 0; scrapped(s.c, s, 10 if s.big else 6, 1.3 if s.big else 1, 0 if s.big else (way > 0) - (way < 0)); s.c.burst('ember', s.x, s.y, s.high, 5, 2.4, lift=1.5, life=14); s.c.puff(s.x, s.y, s.high, 6 if s.big else 5, 'Wyyb', 12, vu=.5)
    def to(s, me, gap=22, speed=.5, dy=0): s.way = lambda: (me.x + (gap if s.x > me.x else -gap), me.y + dy); s.speed = speed; return s
    draw = own(draw)
def mark(c, x, y, px, life=42):                      # torn ground: comes whole, goes in tatters
    t0 = c.t
    def d(sc, t):
        k = (t - t0) / life
        if k < 1: sc.flat(Cell({q: v for q, v in px.items() if k < .55 or soft(q[0] + 50, q[1] * 2 + 50, 3) > (k - .55) * 2.2}), x, y)
    c.each.append(d)
def dent(c, x, y, lv, size=1.0):                     # its own mark: 1 raked and torn turf, 2 a hollow with a rim of clods, 3 a hollow that runs out in cracks like roots
    px = {}; sd = random.randrange(99); R = random.Random(sd)
    if lv == 1:
        for j in range(-2, 3):
            n = round((16 - abs(j) * 3) * size); o = R.randint(-4, 4); y_ = j * 1.9
            for i in range(-n // 2, n // 2):
                y_ += R.choice((0, 0, .5, -.4)); h = (1 - abs(2 * i / n)) * 2.2 * (.4 + soft(i + 20, j * 9 + 30, sd))
                for b in range(max(0, round(h))): px[i + o, round(y_ + (i / n) ** 2 * 5) + b] = 'w' if b == 0 and h > 1.3 else 'u' if h > 1 else 'g'
    else:
        r = (0, 0, 10, 12)[lv] * size
        for a in range(-round(r) - 3, round(r) + 4):
            for b in range(-round(r / 2) - 2, round(r / 2) + 3):
                q = math.hypot(a, b * 2.3) / r + (soft(a + 30, b * 2 + 30, sd) - .5) * .6
                if q < 1: px[a, b] = ('k' if q < .45 else 'w') if b < r * .1 or q < .5 else 'u' if lv == 2 else 'n'
                elif q < 1.16: px[a, b] = 'g'
        for j in range(5 if lv == 2 else 7):
            a = j / (5 if lv == 2 else 7) * math.tau + R.uniform(-.3, .3); X, Y = math.cos(a) * r * .8, math.sin(a) * r * .35; n = round((6 if lv == 2 else 11) * size * R.uniform(.6, 1.2))
            for i in range(n):
                X += math.cos(a); Y += math.sin(a) * .45; a += R.uniform(-.6, .6); px[round(X), round(Y)] = 'k' if lv == 3 else 'w'
                if lv == 3 and i < n * .6: px[round(X), round(Y) + 1] = 'n'; px[round(X) + 1, round(Y)] = 'k'
    mark(c, x, y, px, 40)
def wood(lv, n=6, R=random):                         # a splinter: a long torn sliver, thick at its foot, pale where it broke, dark under
    px = {}; n += R.randint(0, 3); sl = R.choice((-.5, -.25, .3, .5)); th = R.choice((1, 1, 2)) if lv > 1 else 1
    for i in range(n):
        y = round(i * sl); px[i - n // 2, y] = RAW[lv][1] if i > n * .55 else WOOD[lv][3 if lv < 3 else 4]; px.setdefault((i - n // 2, y + 1), 'k' if lv > 1 else 'n')
        if th > 1 and i < n * .6: px[i - n // 2, y - 1] = WOOD[lv][2]
    return px
def splinters(c, x, y, up, lv, n, way=1, power=2.6, lift=2.6):
    for i in range(-(-n * 2 // 3)): a = random.uniform(-.4, .9); p = power * random.uniform(.6, 1.2); c.pieces.append(Piece(wood(lv, random.randint(4, 6 + lv)), x + random.uniform(-3, 3), y - 5, up + 3 + random.uniform(-3, 4), way * math.cos(a) * p, 0, lift * random.uniform(.5, 1.2), .24, random.choice((-.3, .2, .3)), random.randint(5, 11), glow=True, z=-3))
def clap(c, x, y, up, lv, size=1.0, way=0):          # the burst of a blow: 1 a bundle of pale twigs, 2 raw wood torn open, 3 black thorns round a white heart
    t0 = c.t; R = random.Random(random.randrange(99)); m = (6, 7, 10)[lv - 1]; T_ = [(way + j / m * 360 + R.uniform(-17, 17), R.uniform(.55, 1.15)) for j in range(m)]
    def d(sc, t):
        k = t - t0
        if k > 5: return
        px = {}; r = (8, 11, 14)[lv - 1] * size * (.75, 1, 1.12, 1.18, 1.2, 1.2)[k]; hole = (0, 0, .3, .55, .75, .88)[k]
        for a, l in T_:
            ca, sa = math.cos(RD(a)), math.sin(RD(a)); L_ = r * l; w0 = (1.3, 2.3, 2.6)[lv - 1] * size ** .5 * (1 - k * .13)
            for i in range(round(L_ * hole), round(L_) + 1):
                q = i / L_; w = w0 * max(0, 1 - q) ** .8 if lv > 1 else .7
                for j in (-2, -1, 0, 1, 2):
                    if abs(j) <= w: px[round(ca * i - sa * j), round((sa * i + ca * j) * .85)] = {1: 'WWy', 2: 'Wso', 3: 'Wpk'}[lv][min(2, int(q * 2.4 + k * .35))]
        sc.put(Cell(ink(px) if lv > 1 or k < 2 else px, True), x, y + 3, lift=up, shadow=False, z=6)
    c.each.append(d)
HEAP = {(x, y): ('u' if (v := soft(x + 40, y * 1.6 + 40, 12)) > .55 and y < -1 else 'w' if v > .3 else 'k' if v > .16 else 'b') for x in range(-16, 17) for y in range(-12, 2) if y < 1 or soft(x + 9, 3, 7) > .45}
def furrow(c, x, y, h=2.0, life=36, w=5):            # torn as he goes: one uneven trench in two tones, turf turned up at its rim. tied to the ground, so its parts join
    X0 = round(x); px = {}
    for a in range(-w, w + 1):
        g = X0 + a; o = soft(g * .22, 9, 6) * 5 - 2.5; v = 1.9 * soft(g * .45, 3, 4) - .25; t = -h * v + o; b = h * v + o
        if v < .22: continue
        for q in range(-7, 8):
            if t <= q <= b: px[a, q] = 'k' if q < t + (b - t) * .4 and soft(g, q, 8) > .3 else 'w'
            elif t - 1.6 < q < t and noise2(g // 2, q, 3) > .55: px[a, q] = 'u'
            elif b < q < b + 1.6 and noise2(g // 2, q, 5) > .4: px[a, q] = 'g'
    mark(c, X0, y, px, life)
    if noise2(X0, 1, 2) > .5: s_ = random.choice((-1, 1)); c.bit(x, y + s_ * h, 2, random.uniform(-.5, .5), s_ * .5, 1.2, .2, 16, 'uw', shape='chip', rest=12, glow=False)
def root_(px, X, Y, ang, n, r, curl, lv):            # one thick root, bent, thin at its end, lit from the left
    a = ang; dark, mid, lit = {1: 'nby', 2: 'wwu', 3: 'npi'}[lv]
    for i in range(round(n * 2)):
        q = i / (n * 2); w = r * (1 - q * .7); X += math.cos(RD(a)) * .5; Y -= math.sin(RD(a)) * .5; a += curl / (n * 2)
        for x in range(math.floor(X - w), math.ceil(X + w) + 1):
            for y in range(math.floor(Y - w), math.ceil(Y + w) + 1):
                m = math.hypot(x - X, y - Y)
                if m <= w: px[x, y] = lit if x - X < -w * .2 and y - Y < w * .5 else mid if x - X < w * .5 else dark
    return X, Y
def hand(c, x, y, lv, f=1, size=1.0, hold=7, shut=1.0, wait_=0):     # a hand of roots out of the turf: up in 4, shuts over f's side, holds, goes down
    t0 = c.t + wait_
    def d(sc, t):
        k = t - t0
        if not 0 <= k < 11 + hold: return
        if k == 0: c.burst('dirt', x, y, 1, 4, 1.4, lift=2, shape='chip', rest=10, glow=False); dent(c, x, y, max(2, lv), .45)
        up = EASE['out'](min(1, (k + 1) / 4)); z = max(0, min(1, (k - 3) / 4)); z = z * z * (3 - 2 * z) * shut; gone = max(0, (k - 6 - hold) / 5); px = {}; h = 11 * size
        X, Y = root_(px, 0, 4, 90 + 14 * f, h + 4, 2.7 * size, -(24 + 26 * z) * f, lv); base = 90 - (18 + 36 * z) * f
        for j, (o, l) in enumerate(((-34, 8), (-8, 10), (20, 9.5))): root_(px, X, Y, base - o * f, l * size * (.8 + .2 * up), 1.45 * size, -(30 + 105 * z) * f, lv)
        root_(px, X, Y + 3, base - 70 * f, 6 * size, 1.3 * size, (10 + 60 * z) * f, lv)
        dn = round((1 - up) * (h + 12) + gone * gone * (h + 14)); px = {(a, b + dn): v for (a, b), v in px.items() if b + dn <= 0}
        if px: sc.put(Cell({q: v for q, v in ink(px).items() if q[1] < 2}, True), x, y, shadow=False, z=1)
    c.each.append(d)
def fingers(c, x, y, n=2, wide=16): hand(c, x - wide * .85, y - 3, 3, 1, .8, 5); hand(c, x + wide * .85, y + 2, 3, -1, .9, 5, wait_=1)
def inkp(px): o = ink(px); return {q: ('p' if v == 'k' and q not in px and (q[0] + 1, q[1]) in px and q[1] % 3 == 0 else v) for q, v in o.items() if q[1] <= 1}
def slam(c, me, x, y, size=1.0, hands=True):                     # wood on the ground
    lv = me.level; c.jolt = max(c.jolt, 2 + lv); c.dust(x - 6, y, 6, -1); c.dust(x + 6, y, 6, 1); dent(c, x, y, lv, size); clap(c, x, y, 4, lv, (.8, 1, 1.15)[lv - 1] * size, 20)
    c.burst('dirt', x, y, 1, round((5, 8, 8)[lv - 1] * size), 2.2 * size ** .5, lift=2.6, shape='chip', rest=12, glow=False); c.burst('turf', x, y, 1, 4, 2, lift=1.6, shape='leaf', rest=12, glow=False)
    if lv > 1: c.puff(x - 9 * size, y, 4, 5 * size, 'suw' if lv == 2 else 'bnk', 18, vx=-1.1, vu=.25); c.puff(x + 9 * size, y, 4, 5 * size, 'suw' if lv == 2 else 'bnk', 18, vx=1.1, vu=.25)
    if lv == 3 and hands: fingers(c, x, y, 2, 15 * size)
    if lv == 3: c.burst('kkn', x, y, 8, 4, 2.2, lift=2.2, shape='quill', g=.08, life=26, sway=.4, glow=False); [q.scare(26) for q in me.crows if not q.fly]
    if lv == 1: splinters(c, x, y, 4, 1, 3, me.f, 1.6, 2)
# ---- his blows. az for the far side is + while he faces right: a wide swing goes round behind him, never over him
def az(me, a): return -a if me.dir == 'left' else a
def tw(me, k): return -k if me.dir == 'left' else k
SW0 = lambda me: P(tilt=-14, twist=tw(me, 26), chest=(0, -3, -2), squat=2, rf=(6, -10, 0), lf=(6, 1, 0), pitch=6, jaw=.2, tail=(3, 0))
SW1 = lambda me: P(tilt=10, twist=tw(me, -30), chest=(0, 5, -2), squat=2, rf=(6, -9, 0), lf=(6, 4, 0), jaw=1, tail=(6, 2))
SW2 = lambda me: P(tilt=4, twist=tw(me, -36), chest=(0, 3, -3), squat=3, rf=(6, -9, 0), lf=(6, 5, 0), jaw=.6, roll=tw(me, -8), pitch=8, tail=(4, 3))
UP = P(tilt=-48, pitch=-15, jaw=.8, mane=2, rf=(6, -6, 0), lf=(6, 1, 0), tail=(-3, 0))
DOWN = P(tilt=24, chest=(0, 5, -5), squat=4, pitch=12, jaw=1, rf=(6, -10, 0), lf=(6, -4, 0), mane=2, tail=(8, 0))
DOWN2 = P(tilt=18, chest=(0, 4, -4), squat=3, pitch=14, jaw=.4, rf=(6, -10, 0), lf=(6, -4, 0), tail=(6, 0))
CROUCH = P(squat=5, tilt=14, chest=(0, 0, -5), pitch=2, rf=(6, -9, 0), lf=(6, -2, 0), tail=(3, 0), jaw=.3)
def GR(me): return (7, 8.5, 10)[me.level - 1]
def tipd(me): return me.G[1] * .87 + (me.T.long - me.gr if not me.T.flip else me.gr + me.T.ball)       # how far before him it reaches
def under(me, extra=2, dy=13, back=0): return ahead(me.c, tipd(me) + extra, dy, back)
def sweep(me, big=1.0, last=False):                    # a: the whole crown round, from behind his far side to before him
    c = me.c; lv = me.level; n = (0, 6, 7, 8)[lv]
    yield from me.play(K(SW0(me), n, -3, 'both', g=(0, 8, 12), az=az(me, 128), el=26, gr=GR(me)), K(SW0(me), 2, 0, g=(0, 7, 12), az=az(me, 138), el=24))
    yield from me.play(K(SW1(me), 4, 9, 'line', g=(0, 14, 10), az=az(me, 6), el=2, sweep=True))
    for f in under(me): clap(c, f.x, f.y, 9, lv, .8, 0); f.hit(me.f * (3.2 + lv * .6) * big, random.uniform(-.3, .3), 1.6 + .3 * lv, 20, me.f * 9, scrap=lv > 1); f.last_ = last
    twigs(me); c.jolt = 2 + lv
    yield from me.play(K(SW2(me), 2, 2, 'line', az=az(me, -34), el=-2, sweep=True), K(SW2(me), 5, 1, az=az(me, -44), el=-3))
def back(me, big=1.0, last=True):                                # and back again, low, rising at its end
    c = me.c; lv = me.level
    yield from me.play(K(SW2(me), 4, -2, 'both', g=(0, 10, 8), az=az(me, -62), el=2)); yield from me.play(K(SW1(me), 3, 7, 'line', g=(0, 14, 10), az=az(me, 4), el=2, sweep=True))
    for f in under(me): clap(c, f.x, f.y, 9, lv, .9, 180); f.last_ = last; f.hit(me.f * 3 * big, random.uniform(-.3, .3), 2.8 if last else 2.2, 22 if last else 44, -me.f * 9, scrap=lv > 1)
    twigs(me); c.jolt = 2 + lv
    yield from me.play(K(SW0(me), 3, 2, 'line', g=(0, 9, 14), az=az(me, 84), el=16, sweep=True), K(SW0(me), 5, 0, az=az(me, 100), el=24))
def twigs(me, n=None): lv = me.level; x, y, u = me.spot(me.T.long * .85); me.c.burst(('Wys', 'uso', 'rrw')[lv - 1], x, y, max(4, u), n or 4 + 2 * lv, 2.4, 0 if me.f > 0 else 180, 120, lift=1.8, shape='leaf' if lv == 3 else 'shard', streak=0, rest=14, life=22); splinters(me.c, x, y, max(4, u), lv, 1 + lv // 2, me.f) if not me.T.flip else None
def smash(me, go=10, size=1.0, wreck=False, rear=0):
    """from as high as he can, down flat before him"""
    c = me.c; lv = me.level
    yield from me.play(K(CROUCH, 4, -2, 'both', g=(0, 6, 13), az=0, el=118, gr=GR(me)), K(UP, 5 + rear, 0, 'out', g=(0, -1, 34), az=0, el=128), K(UP, 2, 1, g=(0, -2, 35), az=0, el=138))
    yield from me.play(K(UP, 1, 2, 'line', g=(0, 6, 33), az=0, el=100, sweep=True, lift=3), K(DOWN, 2, go, 'line', g=(0, 15, 7), az=0, el=-5, sweep=True, lift=0)); land(me, size, wreck, wreck and me.T.stage == 0 and me.level == 3 and me.c.crowd)
def land(me, size=1.0, wreck=False, keep=False):
    c = me.c; T = me.T; x = me.x + me.f * tipd(me) * .8; slam(c, me, x, me.y + 1, size); T.fist = 1
    for j, f in enumerate(sorted(under(me, 4), key=lambda f: abs(f.x - me.x))):
        if keep and j and not f.big: continue
        if wreck and not f.big: f.wreck(2.2, way=me.f)
        else: f.hit(me.f * 1.6, 0, 3, 26, me.f * 6)
def hold_(me, n=3, pose=None): yield from me.play(K(pose or DOWN, n, 0)); me.T.fist = 0 if me.T else 0
# a: heavies
def grab(c, f, n=26, lv=3):                          # level 3: two of them shut on a foe and keep it where it is
    hand(c, f.x - 11, f.y + 1, lv, 1, .95, n - 6); hand(c, f.x + 11, f.y + 2, lv, -1, .95, n - 6, wait_=1); f.hit(0, 0, 0, n + 6, scrap=False); f.held_ = True
    def g():
        for i in range(n): f.vx = 0; f.jar = 1 if i % 6 < 2 else 0; f.shake = i % 6 < 2; f.stunned = max(f.stunned, 6); yield
        f.held_ = False; f.shake = 0
    c.go(g())
class Log:                                           # level 2: the crown that broke off goes on by itself, turning, through whoever stands behind
    def __init__(s, c, px, x, y, up, f, lv): s.c, s.x, s.y, s.up, s.f, s.lv = c, x, y, up, f, lv; s.px = px; s.v = 4.2; s.vu = 2.2; s.a = 0; s.n = 0; s.done = set(); c.each.append(s.draw)
    def draw(s, sc, t):
        if s.n < 0: return
        s.n += 1; s.x += s.v * s.f; s.v *= .93; s.up += s.vu; s.vu -= .36; s.a += s.f * s.v * 5.5; c = s.c
        if s.up <= 0 and s.vu < 0: s.up = 0; s.vu = -s.vu * .5 if s.vu < -1 else .9; c.burst('dirt', s.x, s.y, 1, 4, 1.6, lift=1.8, shape='chip', rest=10, glow=False); furrow(c, s.x, s.y, 1.6, 30, 5)
        for f in near(c, s.x, s.y, 14, 13):
            if f not in s.done: s.done.add(f); clap(c, f.x, f.y, 8, s.lv, .8, 0); f.last_ = True; f.hit(s.f * 5, 0, 3.4, 22, s.f * 12); c.jolt = 4
        q = rot(Cell(s.px), s.a % 360).px
        if s.v < 1.5 or not 4 < s.x < 172:
            for p, mx, my in parts(Cell(q), 6, 4): c.pieces.append(Piece(p, s.x + mx, s.y - 3, max(1, s.up + 7 - my), s.f * random.uniform(-.4, 1.4), 0, random.uniform(1, 2.4), .3, .2, 10, 0, z=-3))
            s.n = -1; return
        sc.put(Cell(q, True), s.x, s.y, lift=s.up + 7, shadow=True, z=-1)
def snap(me, stage):                                 # what is above the new break: 1 and 3 in lumps, clear of him; 2 rolls on whole
    c = me.c; T = me.T; q = (me.grip_(), me.az, me.el, me.yaw(), me.gr, -me.lift); a = {k: v[0] for k, v in T.drawn(*q)[0].items()}; T.stage = stage; b = T.drawn(*q)[0] if stage < 3 else {}; px = {k: v for k, v in a.items() if k not in b}
    if len(px) > 12:
        mx, my = (sum(q_[j] for q_ in px) / len(px) for j in (0, 1))
        if me.level == 2 and stage == 1: Log(c, ink({(x - round(mx), y - round(my)): v for (x, y), v in px.items()}), me.x + mx, me.y - 1, 5, me.f, 2)
        else:
            for q_, mx, my in parts(Cell(px), max(2, min((5, 5, 7)[me.level - 1], len(px) // 10 + 2)), 4): c.pieces.append(Piece(q_, me.x + mx, me.y - 6, max(1, -my - 4), me.f * random.uniform(1.4, 3.4), 0, random.uniform(1.6, 3.2), .26, random.choice((-.2, .2, .3)), 10, 0, z=-3))
    if stage and me.crows and stage == 1: [q_.scare(60) for q_ in me.crows]
def streak(c, f, way, n=9):                           # torn air behind a foe that flies flat
    P_ = []; sd = random.randrange(99)
    def d(sc, t):
        if not f.hidden and f.lift > 0 and len(P_) < n: P_.append((f.x, f.lift + f.high))
        elif P_: P_.pop(0)
        if len(P_) < 2: return
        px = {}; x1, u1 = P_[-1]
        for j, o in enumerate((-6, -1, 4)):
            for i in range(round(abs(x1 - P_[0][0]) * (.9 - .22 * j))):
                k = i / max(1, abs(x1 - P_[0][0])); u = P_[max(0, min(len(P_) - 1, round((1 - k) * (len(P_) - 1))))][1]
                if soft(i + sd, j * 9, sd) > .25 + k * .4: px[round(-way * (i + 7)), round(o - (u - u1))] = 'W' if k < .35 else 'y' if k < .7 else 'b'
        sc.put(Cell(px, True), x1, f.y, lift=u1, shadow=False, z=-1)
    c.each.append(d)
def brk(me, go=8, jump=False, hold=0):                # the heavy: down with all his weight, and it breaks on them a stage shorter. 2: the crown rolls on; 3: hands hold who stood beside it
    c = me.c; T = me.T; lv = me.level; st = T.stage
    yield from (leap(me, go, 1.15 + .1 * st, True) if jump else smash(me, go, 1.15 + .1 * st, True, 1)); c.stop = 2 + (lv > 1); c.jolt = 5 + lv
    x, y, u = me.spot(CUT[lv][st + 1] if st < 2 else 8); snap(me, st + 1); splinters(c, x, y, max(5, u), lv, 4 + lv, me.f, 3.2, 3.4)
    if lv == 3 and st == 0: [grab(c, f, hold or 24) for f in near(c, x + 16 * me.f, me.y, 34, 13) if not f.big and not f.held_]
    if st == 2: me.T = None
    yield from me.play(K(DOWN, 4, 0), K(DOWN2, 5, -1, 'both'))
def bat(me, up=False):                                # with the bare trunk: short, hard, one foe flies flat and far
    c = me.c; lv = me.level
    if up: yield from me.play(K(SW2(me), 5, -2, 'both', g=(0, 6, 7), az=az(me, -150), el=-6), K(SW1(me), 3, 9, 'line', g=(0, 15, 12), az=az(me, -10), el=8, sweep=True))
    else: yield from me.play(K(SW0(me), 5, -3, 'both', g=(0, 7, 13), az=az(me, 130), el=20, gr=GR(me)), K(SW1(me), 3, 9, 'line', g=(0, 15, 10), az=az(me, 0), el=0, sweep=True))
    for f in under(me, 5):
        clap(c, f.x - 4 * me.f, f.y, 9, lv, 1.25, 0); f.last_ = True; f.hit(me.f * 9, 0, 1.9, 30, me.f * 16)
        if f.stunned and not f.big: streak(c, f, me.f)
        c.stop = 3
    c.jolt = 4; twigs(me, 5)
    yield from me.play(K(SW2(me), 2, 1, 'line', az=az(me, 40 if up else -30), el=30 if up else -2, sweep=True), K(SW2(me), 5, 0, az=az(me, 52 if up else -38)))
def pound(me, n=2):                                   # the stump, both paws, straight down on it
    c = me.c; lv = me.level
    for i in range(n):
        yield from me.play(K(UP, 5 - i, 1, 'out', g=(0, 1, 33), az=0, el=100 + 20 * (i % 2), gr=GR(me)), K(DOWN, 2, 6, 'line', g=(0, 16, 7), az=0, el=-14, sweep=True))
        x = me.x + me.f * 24; slam(c, me, x, me.y + 1, .8 + .2 * i)
        for f in under(me, 5): f.wreck(1.6, way=me.f * .6) if i == n - 1 and not f.big else f.hit(me.f * .5, 0, 0, 20)
        yield from me.play(K(DOWN, 3, 0))
def leap(me, go=36, size=1.0, wreck=False):           # his long flat bound, the tree back over him, and down out of it
    c = me.c; me.solid = False; yield from me.play(K(CROUCH, 5, -3, 'both', g=(0, 5, 14), az=0, el=126, gr=GR(me), two=1)); c.dust(me.x - 6 * me.f, me.y, 8, -me.f); c.burst('turf', me.x - 6 * me.f, me.y, 1, 5, 2, 180 if me.f > 0 else 0, 70, lift=1.8, shape='leaf', rest=12, glow=False)
    B = P(BOUND, tilt=-4, rf=(4, -16, 6), lf=(4, -18, 9), jaw=1, mane=2); yield from me.play(K(B, 3, go * .4, 'line', g=(0, 4, 25), az=0, el=148, lift=13), K(P(B, tilt=-22), 3, go * .36, 'line', g=(0, 2, 30), el=140, lift=15), K(UP, 1, go * .1, 'line', g=(0, 6, 33), el=100, sweep=True, lift=11), K(DOWN, 2, go * .14, 'line', g=(0, 15, 7), az=0, el=-5, sweep=True, lift=0)); land(me, size, wreck, me.T.stage == 0 and me.level == 3); me.solid = True
def mow(me, dx, speed=3.0):                           # light held: the crown down before him, he runs; all in its way is swept along
    c = me.c; lv = me.level; yield from me.play(K(CROUCH, 5, -2, 'both', g=(0, 12, 7), az=0, el=0, gr=GR(me)))
    me.dir = 'right' if dx > 0 else 'left'; x1 = me.x + dx; n = 0; got = []
    while (x1 - me.x) * me.f > speed:
        n += 1; q = n * speed / 6.2; i = int(q) % 6; me.calm = False; A, B = ({**G, 'chest': (0, 3, -3), 'pitch': 4, 'jaw': .8} for G in (RUN[i], RUN[(i + 1) % 6])); me.p = Pose(**A).mix(Pose(**B), q % 1); me.x += speed * me.f; me.two = 1; me.el = 1 + 3 * math.sin(n * 1.3); me.az = az(me, 9 * math.sin(n * .7)); me.G = (0, 13, 7)
        X = me.x + me.f * tipd(me)
        for f in under(me, 0, 12):
            if f.big: f.hit(me.f * 1.2, 0, 0, 8, scrap=n % 5 == 0); continue
            if f not in got: got.append(f); clap(c, f.x, f.y, 8, lv, .8, 0); f.hit(0, 0, 0, 10); c.jolt = 3
            j = got.index(f); f.x += (X - (4 + 15 * j) * me.f - f.x) * .4; f.stunned = 10; f.lift = 2 + 3 * abs(math.sin(n * .7 + j)); f.turn = 14 * math.sin(n * .8 + j); f.vx = me.f * speed; f.vu = 0
        furrow(c, X - 12 * me.f, me.y + 1, .8 + .5 * lv, 30, 4)
        if n % 2 == 0: c.burst('turf', X - 8 * me.f, me.y + random.uniform(-3, 5), 2, 1 + lv, 2, 180 if me.f > 0 else 0, 100, lift=1.8, shape='leaf', rest=10, glow=False)
        if n % 4 == 0: c.dust(me.x - 9 * me.f, me.y, 5, me.f); twigs(me, 2)
        yield
    for f in got: f.last_ = not f.big; f.hit(me.f * 6, 0, 3, 24, me.f * 12)
    yield from me.play(K(SW2(me), 3, 5, az=az(me, -26), el=8, sweep=True), K(SW2(me), 4, 2, az=az(me, -34), el=6))
def rip(me, stages=1):                                # heavy held: the next one out of the ground under them. each stage held, it breaks the turf one place further
    c = me.c; lv = me.level; T = Tree(lv); x = me.x + me.f * 17
    yield from me.play(K(P(tilt=26, chest=(0, 5, -7), squat=5, pitch=10, rh=(3, 17, 1), lh=(4, 18, 1), rf=(6, -9, 0), lf=(6, -4, 0), jaw=.5, tail=(6, 0)), 6, 2, 'both', two=0)); p = me.p
    N_ = 5 + 3 * stages; F_ = [x + me.f * 27 * j for j in range(stages)]
    for i in range(N_):
        me.tremble = 1; h = (i + 1) / N_; me.p = Pose(p, tilt=26 - 14 * h, chest=(0, 5 - 3 * h, -7 + 4 * h), mane=1 + h); s_ = min(stages, 1 + i // 4); keys.stage(s_)
        for j, X in enumerate(F_[:s_]):              # the turf swells and tears wherever it has reached
            if i % 4 == 0: c.jolt = 2; c.burst('dirt', X, me.y, 1, 3, 1.6 + h, lift=1.8 + h, shape='chip', rest=10, glow=False)
            if i % 3 == 0: r = 5 + (11 if j == 0 else 7) * min(1, (i - 4 * j + 2) / 8); mark(c, X, me.y + 1, {(a, b): ('k' if soft(a, b, 7) < .3 else 'w') if b > -1 or soft(a + 9, b, 5) < .5 else 'u' for a in range(-14, 15) for b in range(-5, 6) if math.hypot(a, b * 2.6) + 6 * soft(a + 30, b + 30, 4 + j) < r}, 16)
            for f in near(c, X, me.y, 15, 12): f.stunned = 5; f.lift = 1 + (i % 2) * 2 * (not f.big)
        yield
    me.tremble = 0; me.T = T; T.load = 0; me.G, me.az, me.el, me.gr, me.two = (0, 15, 2), 0, 90, LEN[lv] * .8, 0; me.vel = (0, 0); me.old = (0, 90); keys.let('heavy'); c.dust(x - 6, me.y, 7, -1); c.dust(x + 6, me.y, 7, 1); c.burst('dirt', x, me.y, 2, 9 + 2 * lv, 2.6, lift=3.6, shape='chip', rest=12, glow=False); dent(c, x, me.y + 1, max(2, lv), 1.1); c.jolt = 7; clap(c, x, me.y, 8, lv, 1.1, 30)
    def up(X, r): [(setattr(f, 'last_', True), f.hit(me.f * (1.6 if (f.x - X) * me.f >= 0 else .7), 0, 4.3, 24, 12)) if not f.big else f.hit(me.f * 5, 0, 0, 40) for f in near(c, X, me.y, r, 13)]
    up(x, 20)
    def on(X, j): c.jolt = 5; clap(c, X, me.y, 5, lv, .8, 90); hand(c, X - 6, me.y, lv, 1, 1.05 + .12 * j, 4, .35); hand(c, X + 7, me.y + 1, lv, -1, .9 + .12 * j, 4, .35); up(X, 17); yield
    for j, X in enumerate(F_[1:]): c.go(after(4 + 4 * j, on(X, j)))
    if lv == 3: me.crows = me.crows or [Crow(me, j) for j in range(3)]; [q.scare(30) for q in me.crows]
    yield from me.play(K(Pose(CROUCH), 3, 0, 'out', g=(0, 15, 16), el=90, gr=LEN[lv] * .62, two=1), K(UP, 5, -2, 'out', g=(0, 5, 33), el=86, gr=GR(me) + 4, two=1), K(P(UP, tilt=-40), 3, 0, g=(0, 3, 33), el=98, gr=GR(me), two=1)); g, a, e, q = me.home(); yield from me.play(K(me.rest, 7, 0, 'both', g=g, az=a, el=e, gr=q, two=0)); me.calm = True
def guest(c, x, y, n, big=False, left=False):         # walks in to where the clip began with one, so the loop closes
    m = Mob(c, -12 if left else 188, y, big, dir='right' if left else 'left'); m.way = (x, y); m.speed = abs(x - m.x) / n; return m
def bash(G, me):                                      # a big one draws back and rams him
    w = 1 if me.x > G.x else -1; G.side = -w
    for i in range(6): G.lean += (-.2 * w * (i + 1) / 6 - G.lean) * .5; yield
    while abs(me.x - G.x) > 33: G.lean = .3 * w; G.x += w * min(8, abs(me.x - G.x) - 32); G.steps += 2; yield
    G.c.jolt = 5; clap(G.c, (G.x + me.x) / 2, me.y, 12, 1, 1.1); me.flash = 2; G.c.dust(me.x, me.y, 7, -w); yield from me.play(Key(HURT, 3, w * me.f * 12, 'snap', lift=4), Key(HURT, 3, w * me.f * 12, lift=0), Key(me.rest, 3, how='both'))
def arms(l):
    c = Grove(176, 100); me = Woods(c, 72, 70, l)
    def s():
        yield from me.stand(22); yield from me.go(22)
        for a in (90, 180, 270, 360): yield from me.play(K(Pose(spin=-a), 7, how='both', two=0)); yield from wait(2)
        me.p = Pose(); yield from me.go(-46, run=True); yield from me.go(24); yield from me.settle(4); yield from me.stand(16)
    return c.film(s(), n=128)
# ---- b: the roots strike, held by the other end. every blow on the ground leaves earth in them
def bw(me): return K_B[me.level - 1]
K_B = (21, 19, 22)
def loads(me, x, y):
    T = me.T; c = me.c; T.load = min(me.level, T.load + 1); c.burst('dirt', x, y, 2, 5 + 2 * T.load, 1.2, lift=1.4, shape='chip', rest=10, glow=False)
def ground_el(me, z=9): T = me.T; return -math.degrees(math.asin(max(-.6, min(.6, (z - T.ball * .75) / (me.gr + T.ball * .45)))))
def hammer(me, go=8):                                 # over his back and down: the more in the roots, the slower up, the wider the hole
    c = me.c; T = me.T; lv = me.level; w = round(T.load * 1.4); r = T.load
    yield from me.play(K(CROUCH, 3 + w // 2, -2, 'both', g=(0, 6, 13), az=0, el=126, gr=bw(me)), K(UP, 3 + w, 0, 'both', g=(0, 0, 32), az=0, el=136), K(UP, 1, 2, 'line', g=(0, 7, 31), el=98, sweep=True, lift=2 + r), K(DOWN, 2, go, 'line', g=(0, 14, 9), az=0, el=ground_el(me), sweep=True, lift=0))
    x = me.x + me.f * (tipd(me) - T.ball); slam(c, me, x, me.y + 1, .8 + .22 * r); T.fist = 1; c.jolt = 3 + 2 * r
    for f in near(c, x, me.y, 13 + 5 * r, 12): f.hit((1 if f.x >= x else -1) * (1.2 + r * .5), 0, 2.4 + r * .7, 22, 8)
    yield from me.play(K(DOWN, 2, 0)); loads(me, x, me.y); T.fist = 0; yield from me.play(K(DOWN2, 4 + w // 2, 0, 'both', el=ground_el(me)))
def drag(me):                                         # low round from his far side, the roots plough
    c = me.c; T = me.T; lv = me.level; r = T.load
    yield from me.play(K(SW0(me), 6 + r, -2, 'both', g=(0, 8, 11), az=az(me, 125), el=8, gr=bw(me)), K(SW1(me), 4, 9, 'line', g=(0, 14, 9), az=az(me, 0), el=ground_el(me) + 2, sweep=True))
    x = me.x + me.f * (tipd(me) - T.ball)
    for f in under(me, 4): clap(c, f.x, f.y, 8, lv, .9 + .15 * r); f.hit(me.f * (3.4 + r), 0, 2 + .5 * r, 24, me.f * 10)
    c.jolt = 3 + r; c.burst('dirt', x, me.y, 2, 8 + 3 * r, 2.4, 0 if me.f > 0 else 180, 90, lift=2, shape='chip', rest=14, glow=False)
    [furrow(c, x - me.f * j, me.y + 1, (2.4, 2, 1.2)[j // 8] + .4 * r, 36, 5) for j in (0, 8, 16)]
    yield from me.play(K(SW2(me), 3, 1, 'line', az=az(me, -30), sweep=True)); loads(me, x, me.y); yield from me.play(K(SW2(me), 5, 0, az=az(me, -36)))
class Rock:                                          # a lump out of the roots: turns, sheds earth, bursts where it lands, and only there it hits
    def __init__(s, c, me, x, y, up, far, dy, r, air): s.c, s.me, s.x, s.y, s.up, s.r, s.n = c, me, x, y, up, r, 0; s.vx = far / air; s.vy = dy / air; s.g = .3; s.vu = (s.g * air * air / 2 - up) / air; s.sd = random.randrange(99); s.on = True; c.each.append(s.draw)
    def draw(s, sc, t):
        if not s.on: return
        s.n += 1; s.x += s.vx; s.y += s.vy; s.up += s.vu; s.vu -= s.g; lv = s.me.level; R = math.ceil(s.r) + 1; a = s.n * .45; ca, sa = math.cos(a), math.sin(a); px = {}
        if s.up <= 0:
            s.on = False; c = s.c; c.thud(s.x, s.y, .3 + s.r * .08); c.burst('stone', s.x, s.y, 2, 4, 1.8, lift=1.8, shape='chip', rest=16, streak=0); dent(c, s.x, s.y, max(2, lv), s.r * .1); clap(c, s.x, s.y, 3, lv, .3 + s.r * .08, 20)
            for f in near(c, s.x, s.y, 9 + s.r, 11): f.hit(1.6 if s.vx > 0 else -1.6, 0, 2 + s.r * .25, 26, 9); f.big and bury(f, 95)
            return
        for x in range(-R, R + 1):
            for y in range(-R, R + 1):
                u, v = x * ca + y * sa, -x * sa + y * ca; e = math.hypot(u, v * 1.15) / s.r + (soft(u + 30, v + 30, s.sd) - .5) * .5
                if e < 1: l = (-.5 * x - .7 * y) / s.r; st = s.sd % 3 == 0; px[x, y] = ('y' if l > .3 else 'b' if l > -.3 else 'n') if st else ('u' if l > .25 else 'w' if l > -.4 else 'k') if lv < 3 else ('p' if l > .45 else 'n' if l > -.2 else 'k')
        for i in range(1, 5): 
            if (s.n + i) % 2: px.setdefault((round(-s.vx * i * 1.3), round(s.vu * i * 1.1)), 'w'); px.setdefault((round(-s.vx * i * 1.3) + 1, round(s.vu * i * 1.1)), 'u')
        sc.put(Cell(ink(px), True), s.x, s.y, lift=max(0, s.up), shadow=s.up < 30, z=4)
def bury(f, n=70):                                    # a big one sinks to its knees in what came down on it
    f.stunned = n
    def g():
        for i in range(n): f.deep_ = min(8, f.deep_ + 2) if i < n - 10 else max(0, f.deep_ - .8); f.stunned = max(f.stunned, 4) if i < n - 12 else f.stunned; yield
        f.deep_ = 0
    if not f.deep_: f.c.go(g())
def fling(me):                                        # the heavy: a jerk, and all of it flies off ahead
    c = me.c; T = me.T; lv = me.level; n = T.load
    yield from me.play(K(SW2(me), 7 + n, -4, 'both', g=(0, 5, 9), az=az(me, 180), el=4, gr=bw(me))); yield from me.play(K(UP, 4, 7, 'line', g=(0, 12, 22), az=az(me, 180), el=132, sweep=True, lift=2));
    me.az = 0; me.el = 180 - me.el if me.el > 90 else me.el; yield from me.play(K(P(UP, tilt=-10, chest=(0, 4, 0), jaw=1), 1, 2, 'line', g=(0, 14, 20), az=0, el=44, sweep=True, lift=0)); x, y, u = me.spot(-T.ball * .5); T.load = 0; T.fat *= .3; c.jolt = 5 + n
    clap(c, x, y, u, lv, .8 + .2 * n, -30 if me.f > 0 else 210); c.burst('dirt', x, y, u, 8 + 2 * n, 3.4, 0 if me.f > 0 else 180, 80, lift=1.6, shape='chip', rest=10, glow=False)
    for i in range(1 + 3 * n): Rock(c, me, x, y + random.uniform(-2, 2), u, me.f * (14 + 62 * (i + .5) / (1 + 3 * n)), random.uniform(-9, 9), 2.4 + (i % 3) * .8 + n * .5, 16 + i % 4 * 2)
    yield from me.play(K(P(UP, tilt=-4, chest=(0, 4, -1), jaw=1), 5, 1, g=(0, 14, 19), el=38), K(DOWN2, 7, 0, 'both', g=(0, 13, 10), el=ground_el(me)))
def roll(me, dx, speed=2.5):                          # light held: he pushes the ball before him, it turns and takes up more
    c = me.c; T = me.T; lv = me.level; me.dir = 'right' if dx > 0 else 'left'; yield from me.play(K(CROUCH, 5, 0, 'both', g=(0, 13, 9), az=0, el=ground_el(me), gr=bw(me))); x1 = me.x + dx; n = 0
    while (x1 - me.x) * me.f > speed:
        n += 1; q = n * speed / 3.8; i = int(q) % 6; me.calm = False; A, B = ({**G, 'chest': (0, 4, -4), 'tilt': 12, 'pitch': 6, 'jaw': .6} for G in (WALK[i], WALK[(i + 1) % 6])); me.p = Pose(**A).mix(Pose(**B), q % 1); me.x += speed * me.f; me.two = 1; me.G = (0, 13, 9); me.el = ground_el(me); T.roll += me.f * speed / T.ball * 57
        x = me.x + me.f * (tipd(me) - T.ball)
        if n % 11 == 10 and T.load < lv: loads(me, x, me.y)
        for f in [f for f in under(me, 2, 11) if f.lift < 4]: f.hit(me.f * (2.6 + .4 * T.load), random.uniform(-.8, .8), 1.8 + .5 * T.load if not f.big else 0, 16, me.f * 12, scrap=not f.stunned > 12)
        furrow(c, x - 5 * me.f, me.y + 1, 1.4 + .5 * T.load, 32, 4)
        if n % 2 == 0: c.burst('dirt', x + 4 * me.f, me.y, 1, 2, 1.4, 180 if me.f > 0 else 0, 140, lift=1.4, shape='chip', rest=10, glow=False)
        yield
def whirl(me, turns=3, dx=0):                         # heavy held: round and round, a lump goes off with every half turn
    c = me.c; T = me.T; lv = me.level; yield from me.play(K(CROUCH, 6, 0, 'both', g=(0, 12, 12), az=0, el=8, gr=bw(me))); n = 0; ang = 0; vel = 12; W = P(tilt=6, chest=(0, -2, -2), squat=3, rf=(7, -8, 0), lf=(7, -3, 0), jaw=1, mane=2, tail=(8, 0)); tot = 360 * turns; last = 0
    while ang < tot:
        if n % 9 == 0: keys.stage(min(lv, 1 + int(lv * ang / tot)))
        a0 = ang; vel = min(vel + 3, 34) if ang < tot - 200 else max(10, vel - 3); ang = min(tot, ang + vel); me.two = 1; me.sweep = True
        if not me.arc: me.seed = random.randrange(99)
        for j in range(1, 7): me.p = Pose(W, spin=-lerp(a0, ang, j / 6) * me.f); me.el = 5; me.az = 0; me.x += dx / tot * (ang - a0) / 6; me.arc.append((c.t, me.sample(T, me.state())))
        x, y, u = me.spot(-T.ball * .5); X = me.T.place(me.grip_(), 0, 5, me.yaw(), me.gr)(-T.ball)[0]
        for f in near(c, me.x, me.y, tipd(me) + 3, 14):
            if (f.x - me.x) * X > 0 and abs(X) > 12 and f.stunned < 8: clap(c, f.x, f.y, 8, lv, .8); f.hit((1 if f.x > me.x else -1) * 4, 0, 2.6, 18, 12)
        if ang - last > 150 and T.load > 0 and vel > 20:
            last = ang; s_ = 1 if X > 0 else -1
            for i in range(2): Rock(c, me, x, y, 12, s_ * random.uniform(16, 48), random.uniform(-14, 14) * (i * 2 - 1), 3 + i, 14 + 3 * i)
            if ang > tot * (1 - (T.load - 1) / max(1, me.level)) * .9: T.load -= 1
        if n % 2 == 0: c.dust(me.x + random.uniform(-9, 9), me.y + 2, 5, random.choice((-1, 1)))
        n += 1; yield
    T.load = 0; me.sweep = False; me.p = Pose(W, spin=0); yield from me.play(K(DOWN2, 7, 3, 'out', g=(0, 13, 10), el=ground_el(me)))
# ---- c: it stands where he puts it, and falls where he strikes it
def scoop(me):                                        # b, level 3: up from under them, the full ball lifts one off the ground, and
    c = me.c; T = me.T; lv = me.level
    yield from me.play(K(SW2(me), 6, -3, 'both', g=(0, 6, 8), az=az(me, 178), el=-2, gr=bw(me)), K(SW1(me), 1, 3, 'line', g=(0, 12, 8), az=az(me, 90), el=-4, sweep=True), K(DOWN2, 1, 4, 'line', g=(0, 14, 8), az=0, el=ground_el(me), sweep=True)); got = under(me, 5)
    x = me.x + me.f * (tipd(me) - T.ball); furrow(c, x, me.y + 1, 3, 36, 10); c.burst('dirt', x, me.y, 2, 10, 2.2, -90, 80, lift=3.4, shape='chip', rest=10, glow=False); c.jolt = 5; c.stop = 2
    for f in got: clap(c, f.x, f.y, 8, lv, 1.2, -80); f.hit(me.f * .5, 0, 6.2, 40, me.f * 14)
    yield from me.play(K(P(UP, tilt=-30), 3, 2, 'line', g=(0, 12, 26), el=74, sweep=True), K(UP, 4, 0, 'out', g=(0, 4, 33), el=112))
    yield from me.play(K(UP, 2, 0, g=(0, 1, 34), el=122), K(UP, 1, 4, 'line', g=(0, 7, 33), el=96, sweep=True, lift=5), K(DOWN, 2, 8, 'line', g=(0, 14, 9), el=ground_el(me), sweep=True, lift=0)); x = me.x + me.f * (tipd(me) - T.ball); slam(c, me, x, me.y + 1, 1.35); c.jolt = 8; c.stop = 3
    for f in got + near(c, x, me.y, 24, 12):
        if not f.hidden: f.hit(0, 0, 0, 30) if f.big else (setattr(f, 'lift', 0), f.wreck())
    yield from me.play(K(DOWN, 3, 0)); T.fist = 0; yield from me.play(K(DOWN2, 5, 0, 'both', el=ground_el(me)))
class Stand:
    def __init__(s, me):
        s.me, s.T, s.c, s.level = me, me.T, me.c, me.level; s.el = 90; s.z = -4; s.f = me.f; s.x, s.y = me.x + me.f * 14, me.y - 1; s.arc = []; s.seed = 0; s.shake = 0; s.on = True; s.c.each.append(s.draw); s.lift = 0; me.st = s; me.T = None; s.T.open = me.f; s.ground()
    def ground(s):                                   # what holds it: roots that grip the turf, earth thrown up round it, a torn patch that stays
        lv = s.level; R = random.Random(lv); w = (8, 11, 14)[lv - 1]; h = (2.6, 3.8, 4.4)[lv - 1]; px = {}
        for x in range(-w, w + 1):
            t = h * .7 * (1 - (abs(x) / w) ** 1.2) * (.5 + 1.0 * soft(x + 30, 5, lv)); b = 2.4 * (1 - (x / w) ** 2) * (.6 + .7 * soft(x + 9, 2, lv))
            for y in range(-math.ceil(t), math.ceil(b) + 1):
                if -t <= y <= b: px[x, y] = 'u' if y < -t + 1.4 and x < w * .5 else 'k' if y > b - 1 or soft(x + 5, y + 50, 4) < .22 else 'w'
        for j in range((5, 6, 8)[lv - 1]): sd = 1 if j % 2 else -1; root_(px, sd * FAT[lv] * .4, (-3.5, -5, -6.5)[lv - 1] + j * .5, 270 + sd * (22 + 7 * j), w * (.6 + .09 * j) * R.uniform(.85, 1.1), (.9, 1.5, 2.0)[lv - 1], sd * (52 - 6 * j), lv)
        s.mound = ink(px); s.torn = {(a, b): 'g' for a in range(-w - 6, w + 7) for b in range(-4, 7) if math.hypot(a / (w + 4), (b - 1) / 4.2) + (soft(a + 30, b + 30, 9) - .5) * .7 < 1}
    def args(s): return (0, 0, s.z), 0, s.el, 90 * s.f, 0
    def spot(s, l, a=0): x, y, _, h = s.T.place(*s.args())(l, a); return s.x + x, s.y, -y
    def draw(s, sc, t):
        if not s.on: return
        T = s.T; T.t += 1; T.fat += (T.load - T.fat) * .3; T.bend[0] += (s.shake * math.sin(t * 1.6) - T.bend[0]) * .5; q, place = T.drawn(*s.args()); E = sorted((e for e in T.ends if e[0] > 20), key=lambda e: -e[0])[:12:4]; s.me.where['seats'] = [(s.x + place(*e[1])[0], 1 - place(*e[1])[1]) for e in E]
        L = (LEN[s.level] - 4) * math.cos(RD(s.el)); sc.flat(Cell(s.torn), s.x, s.y + 1)
        if L > 6: sc.flat(Cell({(round(x * s.f), y): 'g' for x in range(0, round(L) + 8) for y in range(-3, 5) if abs(y - .5) < 1.4 + 2.4 * soft(x + 30, 7, 2) + (x > L * .6) * 1.2}), s.x, s.y)
        s.c.free = True; sc.put(Cell({k: v[0] for k, v in inkz(q).items() if k[1] < 7}, True), s.x, s.y, shadow=False, z=0); smear(sc, s); s.c.free = False; sc.put(Cell(s.mound, True), s.x, s.y + 1, shadow=False, z=-.4)
def plant(me):                                        # the heavy: rammed upright into the turf
    c = me.c; lv = me.level; me.T.stage = 0
    yield from me.play(K(CROUCH, 4, -1, 'both', g=(0, 9, 14), az=0, el=112, gr=15), K(UP, 6, 0, 'out', g=(0, 7, 34), el=92, gr=15), K(UP, 1, 0, g=(0, 7, 35), el=90), K(P(DOWN, tilt=12), 2, 3, 'line', g=(0, 16, 11), el=90)); st = Stand(me); slam(c, me, st.x, me.y + 1, .8); st.shake = 3; c.jolt = 5
    for f in near(c, st.x, me.y, 18, 12): f.hit((1 if f.x > st.x else -1) * 2.6, 0, 2.6, 24, 9)
    yield from me.play(Key(P(DOWN, tilt=12, rh=(1, 15, 10), lh=(1, 15, 14)), 3)); st.shake = 0; return st
RAKE_W = P(tilt=-22, twist=-30, rh=(8, 0, 27), lh=(7, 9, 4), chest=(0, -2, 0), rf=(5, -8, 0), lf=(5, -1, 0), jaw=.3)
RAKE = P(tilt=6, twist=30, rh=(0, 17, 7), lh=(8, 4, 5), chest=(0, 4, -1), rf=(5, -9, 0), lf=(5, 1, 0), jaw=1)
LAKE_W = P(tilt=-16, twist=30, lh=(9, 1, 25), rh=(5, 11, 4), rf=(5, -7, 0), lf=(5, -3, 0), jaw=.4)
LAKE = P(tilt=8, twist=-28, lh=(0, 17, 7), rh=(8, 4, 5), chest=(0, 4, -1), rf=(5, -2, 0), lf=(5, -9, 0), jaw=1)
def cut(me, k=0):                                     # his claws at its foot: whoever stands there and the wood itself
    c = me.c; st = me.st; lv = me.level; A, B, h = ((RAKE_W, RAKE, 'r'), (LAKE_W, LAKE, 'l'))[k % 2]; me.tone = ('Wyb', 'sou', 'Wpn')[lv - 1]; yield from me.play(Key(A, 5, -2, 'both'), Key(B, 2, 5, 'line', h))
    st.T.notch = min(lv, st.T.notch + 1); n = st.T.notch; st.shake = 2 + n; x = st.x; splinters(c, x, me.y + 2, 8, lv, 3 + n, -me.f, 1.6, 2.4); clap(c, x, me.y, 8, lv, .8 + .1 * n, 20); c.jolt = 3; st.el = 90 - 2.5 * n
    for f in near(c, x + 5 * me.f, me.y, 19, 12): f.hit(me.f * 3, 0, 1.8, 22, 8)
    yield from me.play(Key(B, 3), Key(P(B, tilt=0), 3, -3, 'both')); st.shake = 0
def gash(c, st, h, n=10):                             # what his claws leave down the trunk: three torn tracks, bright, then raw wood
    t0 = c.t; sd = random.randrange(99); f = st.f
    def d(sc, t):
        k = t - t0
        if k >= n or not st.on: return
        px = {}; lo = 8
        for j in range(3):
            for i in range(lo, round(h) - 4 * j):
                q = (i - lo) / (h - lo); x = (j - 1) * 3 + round((soft(i * .5, j * 7, sd) - .5) * 2.5) - f
                if q > 1 - (k - 3) / (n - 3) * .8 or k > 2 and noise2(i // 2, j, sd) < k * .06: continue
                px[x, -i] = 'W' if k < 3 else 's' if k < 6 else 'o'
                if k < 5: px[x + f, -i] = 'y' if k < 2 else 'o'
        sc.put(Cell(ink(px) if k < 4 else px, True), st.x, st.y + 1, shadow=False, z=1)
    c.each.append(d)
def rend(me):                                         # c, from level 2: up on it, and both paws all the way down the trunk
    c = me.c; st = me.st; lv = me.level; me.tone = ('Wyb', 'sou', 'Wpn')[lv - 1]; h = (0, 9, 15)[lv - 1]; A = P(tilt=-46, rh=(1, 10, 30), lh=(1, 11, 33), rf=(5, -3, 0), lf=(5, 2, 2), jaw=.8, mane=2, pitch=-12)
    yield from me.play(Key(P(CROUCH), 4, -3, 'both'), Key(A, 4, 4, 'out', lift=h), Key(A, 2, 0, lift=h + 1)); st.shake = 3; me.thick = 1.6
    yield from me.play(Key(P(tilt=-6, rh=(1, 16, 14), lh=(1, 16, 18), rf=(5, -9, 2), lf=(5, 1, 0), jaw=1, mane=2, chest=(0, 2, 0)), 2, 0, 'line', 'rl', lift=h * .5), Key(P(RAKE, twist=0, tilt=16, lh=(1, 17, 5), rh=(1, 17, 4), squat=4, mane=2), 2, 2, 'line', 'rl', lift=0))
    gash(c, st, 30 + h); st.T.notch = min(lv, st.T.notch + 1); x = st.x; c.jolt = 5; c.stop = 2; clap(c, x + 6 * me.f, me.y, 9, lv, 1.3, 20); splinters(c, x, me.y, 16, lv, 5 + lv, me.f, 3, 3); st.el = 90 - 2.5 * st.T.notch
    for f in near(c, x + 12 * me.f, me.y, 30, 13): f.hit(me.f * 4, 0, 2.6, 26, 9 * me.f)
    if lv == 3: [q.scare(30) for q in me.crows if not q.fly]
    yield from me.play(Key(P(RAKE, twist=0, tilt=16, lh=(1, 17, 5), rh=(1, 17, 4), squat=4), 4), Key(P(), 4, -2, 'both')); st.shake = 0; me.thick = 1.1
def limb(lv):                                         # a dead branch as thick as his arm, forked
    px = {}; X, Y = root_(px, 0, 0, 24, 13 + 2 * lv, 1.3 + .3 * lv, -34, lv); root_(px, 5, -2, 62, 7, 1.0, 20, lv); root_(px, 9, -4, -28, 6, .9, -20, lv); return ink({(x - 7, y + 3): v for (x, y), v in px.items()})
def shaken(me, n=26):                                 # light held: both paws on the trunk. 1 dead wood comes down round it, 2 whole limbs, 3 the crows go for them
    c = me.c; st = me.st; lv = me.level; H = P(tilt=-26, rh=(0, 13, 20), lh=(0, 13, 26), rf=(5, -7, 0), lf=(5, -1, 0), jaw=.7, pitch=-15, mane=2); yield from me.play(Key(H, 5, 1, 'both')); k = 0
    for i in range(n):
        st.shake = 4 + lv; me.p = Pose(H, chest=(0, 1.6 * math.sin(i * 1.6), 0), tilt=-26 + 5 * math.sin(i * 1.6))
        if i % 6 == 1:
            x = st.x + (26, -36, 38, -24, 18, -44, 30, 44)[k % 8] * me.f + random.uniform(-4, 4); y = me.y + random.uniform(-3, 3); k += 1; big = lv > 1 and k % 2 == 1; c.pieces.append(Piece(limb(lv) if big else wood(lv, 7 + lv), x, y, 44, 0, 0, -1, .3, .2, 8, 0, glow=True)); c.go(after(13, fallen(c, x, y, lv, big)))
        if lv == 3 and i % 5 == 2: F = [f for f in near(c, st.x, me.y, 64, 14)]; Q = [q for q in me.crows if not q.prey]; F and Q and Q[0].dive(F[i // 5 % len(F)])
        if i % 3 == 0: x, y, u = st.spot(30 + random.uniform(-8, 10), random.uniform(-9, 9)); c.bit(x, y, u, random.uniform(-.4, .4), 0, 0, .04, 40, ('soou', 'gglw', 'rrrw')[lv - 1], shape='leaf', sway=.6, rest=12)
        yield
    st.shake = 0
def fallen(c, x, y, lv, big=False):
    c.dust(x - 4, y, 5, -1); c.dust(x + 4, y, 5, 1); clap(c, x, y, 3, lv, .9 if big else .55); c.jolt = max(c.jolt, 4 if big else 2)
    for f in near(c, x, y, 17 if big else 14, 13): f.hit((1.4 if f.x > x else -1.4), 0, 2.4, 20, 7)
    yield
def crash(me, size=1.0):                              # all along where it lies. one cut knocks them over, two crush, three: hands take hold of who stands beside it and crush them too
    c = me.c; st = me.st; lv = me.level; n = st.T.notch; L = LEN[lv]; c.stop = 2 + (n > 1); c.jolt = 6 + n; st.T.fist = 1; st.T.bend[0] = 3
    for k in (.45, .95): slam(c, me, st.x + st.f * L * k, me.y + 1 + 3 * (k < .5), size * (.8 + .15 * n) * (.7 + .3 * k), k > .5)
    for f in c.foes:
        d = (f.x - st.x) * st.f
        if f.hidden or abs(f.y - me.y) > 12: continue
        if n > 2 and not f.big and L + 9 <= d < L + 40: grab(c, f, 18); c.go(after(18, squeezed(f))); continue
        if not 2 < d < L + 9: continue
        if f.big: f.hit(0, 0, 0, 60); f.under(40 + 10 * n)
        elif n > 1: f.wreck(2)
        else: f.last_ = True; f.hit(st.f * 1.5, random.choice((-.6, .6)), 3, 34, 9)
    splinters(c, st.x + st.f * L * .8, me.y, 6, lv, 3 + lv, st.f, 2.4, 3)
def fall(me, to=None, n=None, ride=False):             # el 90 to 0: it hangs, then it comes
    st = me.st; f0 = st.f; st.f = to or me.f; k = st.T.notch; n = n or 15 - 2 * k; e0 = st.el if st.f == f0 else 180 - st.el; me.c.seed = 0; L = LEN[me.level]
    for i in range(n):
        for j in range(6):
            e = e0 * (1 - ((i + (j + 1) / 6) / n) ** 2.6); st.el = e; st.z = lerp(-4, 3, (1 - e / 90) ** 2); q = st.T.place(*st.args()); st.arc.append((st.c.t, [(st.x + (p := q(L * (.35 + .65 * m / 8)))[0], st.y + p[1]) for m in range(9)])) if i > n * .45 else 0
        if ride: r = L * .62; me.x = st.x + st.f * math.cos(RD(st.el)) * r; me.lift = math.sin(RD(st.el)) * r + 3; me.p = Pose(P(tilt=-34 + 44 * (1 - st.el / 90), rh=(3, 12, 6), lh=(3, 13, 10), rf=(4, -5, 2), lf=(4, 1, 2), jaw=1, mane=2, tail=(7, 0), squat=2))
        yield
    st.el = 0; st.arc = st.arc[-14:]
KICK = P(tilt=-30, rh=(9, -4, 8), lh=(8, -2, 14), rf=(4, 9, 12), lf=(5, -6, 0), jaw=1, chest=(0, -4, 0), pitch=-6)
def squeezed(f): clap(f.c, f.x, f.y, 8, 3, .8); f.wreck(); yield
def topple(me):                                       # the heavy again: his shoulder into it, it goes the way he faces
    c = me.c; st = me.st; yield from me.play(Key(P(CROUCH, tilt=4), 5, -6, 'both'), Key(P(tilt=16, chest=(0, 6, -1), rh=(5, 4, 6), lh=(4, 14, 14), rf=(5, -14, 0), lf=(5, -8, 0), jaw=1, mane=2), 2, 10, 'line')); st.shake = 4; c.stop = 1; c.jolt = 4; clap(c, st.x, me.y, 14, me.level, .9); st.T.fist = 0; c.dust(st.x, st.y, 7, -me.f)
    c.go(settle_back(me)); yield from fall(me); st.shake = 0; crash(me)
    if st.T.notch == 2:                               # so heavy that it comes off the ground once more
        for e in (4, 7, 8, 6, 2, 0): st.el = e; yield
        slam(c, me, st.x + st.f * LEN[me.level] * .8, me.y + 1, .8); [f.hit(0, 0, 0, 20) for f in c.foes if f.pin > 0]
def settle_back(me): yield from me.play(Key(P(tilt=8, chest=(0, 2, -2), rf=(5, -9, 0), lf=(5, -3, 0), jaw=.6, mane=2), 8, -2, 'both'))
def ride(me, stages):                                 # heavy held: up the trunk, his weight tips it, he comes down with it, and off it backward to its foot
    c = me.c; st = me.st; L = LEN[me.level]; x0 = me.x
    for f in c.foes:                                  # they wait where he was, not where he climbs to
        if callable(f.way) and not f.hidden: q = f.way(); f.way = (q[0], q[1])
    yield from me.play(Key(P(CROUCH), 4, -1, 'both')); C = (P(tilt=-52, rh=(2, 8, 28), lh=(2, 9, 18), rf=(3, 1, 3), lf=(3, 3, 9), jaw=.6, pitch=-10), P(tilt=-52, rh=(2, 9, 18), lh=(2, 8, 28), rf=(3, 3, 9), lf=(3, 1, 3), jaw=.6, pitch=-10)); N_ = 8 + stages
    for i in range(N_): k = (i + 1) / N_; me.p = C[0].mix(C[1], .5 - .5 * math.cos(i * 1.3)); me.lift = L * .55 * k; me.x = lerp(x0, st.x - me.f * 6, min(1, k * 3)); st.shake = 2; keys.stage(min(stages, 1 + i * stages // N_)); splinters(c, st.x, me.y, me.lift + 6, me.level, 1, -me.f, 1, 1) if i % 3 == 0 else None; yield
    keys.let('heavy'); yield from fall(me, n=12, ride=True); st.T.notch, k = max(st.T.notch, stages), st.T.notch; crash(me, 1.12); st.T.notch = k; me.lift = 5; yield from me.play(Key(P(LANDED, squat=5), 5, 0, lift=5), Key(P(CROUCH), 3, 0, 'both', lift=4)); d = (st.x - st.f * 12 - me.x) * me.f
    B = P(tilt=-26, rh=(5, 14, 10), lh=(5, 15, 14), rf=(4, 6, 4), lf=(4, 3, 6), jaw=.6, squat=1); yield from me.play(Key(B, 4, d * .5, 'line', lift=15), Key(B, 4, d * .42, 'line', lift=7), Key(LANDED, 2, d * .08, lift=0)); c.dust(me.x, me.y, 7, me.f)
def pick(me):                                         # he takes it up again by the foot
    c = me.c; st = me.st; tx = st.x - st.f * 12
    if abs(tx - me.x) > 4: yield from me.go(tx - me.x, 0, run=abs(tx - me.x) > 34)
    me.dir = 'right' if st.f > 0 else 'left'; yield from me.play(Key(P(CROUCH, rh=(1, 15, 5), lh=(1, 16, 5)), 4, 0, 'both')); st.on = False; T = me.T = st.T; T.notch = 0; T.fist = 0; me.G, me.az, me.el, me.gr, me.two = (0, 15, 4), 0, 0, 7, 1; me.old = (0, 0); me.st = None; dent(c, st.x, st.y + 1, max(2, me.level), .9); c.burst('dirt', st.x, st.y, 1, 5, 1.4, lift=1.8, shape='chip', rest=10, glow=False)
    yield from me.play(K(CROUCH, 5, -2, 'both', g=(0, 12, 11), el=34, gr=9), K(P(tilt=-24, jaw=.6, rf=(5, -7, 0), lf=(5, -2, 0)), 5, 0, 'both', g=(3, 9, 18), az=-6, el=104, gr=GR(me)))
def crab(c, me, x, y, speed=.5, dy=0, gap=22): return Mob(c, x, y, dir='left' if x > me.x else 'right').to(me, gap, speed, dy)
def due(c, me, n, gap=30, dy=0, left=False):         # one that will have come up to him in n frames
    x = -10 if left else 184; m = crab(c, me, x, me.y + dy, 1, dy, gap); m.speed = max(.6, (abs(x - me.x) - gap) / n); return m
def late(c, me, gap): due(c, me, 32, gap); yield
def home(c, me, x=58, y=70, n=9):                    # back to where the clip began, as it began
    if abs(me.x - x) > 3 or abs(me.y - y) > 3: yield from me.go(x - me.x, y - me.y, speed=3 if abs(me.x - x) > 18 else 1.8, run=abs(me.x - x) > 18)
    if me.dir != 'right': me.dir = 'right'
    yield from me.settle(6); yield from me.stand(n)
def meet(test, most=60):
    for _ in range(most):
        if test(): return
        yield
def close(me, gap=34): return lambda: any(abs(f.x - me.x) < gap and (f.x - me.x) * me.f > 0 for f in me.c.foes if not f.hidden and f.stunned <= 0)
def push(*fs, n=3): [f.hit(0, 0, 0, n, scrap=False) for f in fs]
def back_off(me, dx):                                 # a low bound away from them, face to them again: room for a run
    d = me.dir; yield from me.dash(dx, 8); me.dir = d
def a_light(l):
    x0 = (58, 48, 44)[l - 1]; c = Grove(176, 100); me = Woods(c, x0, 70, l); crab(c, me, 104, 70, .8)
    def s():
        keys.say('light: one wide sweep, far reach'); yield from me.stand(6); yield from meet(close(me, 42 + 4 * l)); keys.tap('light'); due(c, me, 30, 34 + 2 * l, -3); due(c, me, 32, 51 + 2 * l, 3); yield from sweep(me, last=True); yield from me.settle(2); keys.say(('light, light: and back again', 'light three times: down on them', 'light three times: a leap ends it')[l - 1]); yield from meet(close(me, 38 + 4 * l))
        keys.tap('light'); yield from sweep(me, .2); keys.tap('light'); yield from back(me, .7 if l == 1 else .3, l == 1)
        if l == 2: keys.tap('light'); yield from smash(me, 14, 1.1, True); yield from hold_(me); yield from me.play(K(DOWN2, 4, 0, 'both'))
        if l == 3: keys.tap('light'); yield from leap(me, 34, 1.15, True); c.stop = 3; yield from hold_(me); yield from me.play(K(DOWN2, 4, 0, 'both'))
        yield from me.settle(4); crab(c, me, 170, 68, 2.3, -2, 28); crab(c, me, 188, 73, 2.3, 2, 45); yield from back_off(me, 34 - me.x); keys.say('light held: he runs and mows them along'); keys.press('light'); yield from mow(me, (92, 84, 74)[l - 1] - me.x); keys.let('light'); guest(c, 104, 70, 36); yield from me.settle(6); yield from home(c, me, x0)
    return film(c, s())
def a_heavy(l):
    c = Grove(176, 100); me = Woods(c, 44, 70, l); crab(c, me, 90, 70, .8); l > 1 and crab(c, me, (0, 0, 126, 117)[l], 72, .8, 2, (0, 0, 70, 58)[l])
    c.crowd = l == 3
    def s():
        keys.say(('heavy: he breaks the tree on them', 'heavy: it breaks, the crown rolls on', 'heavy: it breaks, root hands hold on')[l - 1]); yield from me.stand(6); yield from meet(close(me, 44 + 2 * l)); keys.tap('heavy'); l == 1 and due(c, me, 42, 30); yield from brk(me, hold=34); l == 2 and due(c, me, 32, 30)
        keys.say('shorter now: light hits one, far harder'); yield from me.settle(3); H_ = [f for f in c.foes if f.held_ and not f.hidden]
        if H_ and H_[0].x - me.x > 34: yield from me.go(H_[0].x - me.x - 32, speed=2.6)
        yield from meet(lambda: any(0 < f.x - me.x < tipd_(me) for f in c.foes if not f.hidden), 40); keys.tap('light'); due(c, me, 30, 32, 1); yield from bat(me)
        keys.say('heavy again: only a stump is left'); yield from me.settle(3); yield from meet(close(me, 42), 24); keys.tap('heavy'); due(c, me, 38, 28); yield from brk(me, 5)
        yield from meet(close(me, 36), 24); keys.tap('light'); [due(c, me, 34 + 8 * j, 19 + 27 * j, 2 * j - 1) for j in range(l)]; yield from pound(me, 1); me.T = None; keys.say(('heavy held: he tears up a new one', 'held: a new one, and roots further on', 'held: a new one, and hands in a row')[l - 1])
        yield from me.play(K(DOWN2, 4, 0, 'both', two=0)); keys.press('heavy', l); yield from rip(me, l); guest(c, 90, 70, 22); l > 1 and guest(c, (0, 0, 126, 117)[l], 72, 22); yield from home(c, me, 44, n=6)
    return film(c, s())
def tipd_(me): return 13 + CUT[me.level][1] - GR(me) + 4
def a_big(l):
    c = Grove(176, 100); me = Woods(c, 44, 70, l); G = Mob(c, 108, 70, True).to(me, 34, 1)
    def s():
        keys.say('a big one stands through the sweeps'); yield from me.stand(8); yield from meet(close(me, 48)); keys.tap('light'); yield from sweep(me); yield from me.settle(4); yield from meet(close(me, 48))
        keys.say('a tree broken on its head stuns it'); keys.tap('heavy'); yield from brk(me, 6); G.daze(90); yield from me.settle(3); keys.say('stunned: the short tree has time'); yield from me.go(max(2, G.x - me.x - 32), speed=2.4); keys.tap('light'); yield from bat(me); yield from me.settle(3); keys.tap('light'); yield from bat(me, True); yield from me.settle(3)
        keys.say('and the last of it breaks it for good'); keys.tap('heavy'); yield from smash(me, 6, 1.3, False, 2); c.stop = 3; snap(me, 2); G.wreck(2.4, 10, me.f); yield from hold_(me); keys.say('heavy held: the next tree'); me.T = None; crab(c, me, 172, 70, 2.2, 0, 18); yield from me.play(K(DOWN2, 5, 0, 'both', two=0)); keys.press('heavy', l); yield from rip(me, l); guest(c, 108, 70, 30, True); yield from home(c, me, 44)
    return film(c, s())
def a_fight(l):
    c = Grove(176, 100); me = Woods(c, 50, 70, l); crab(c, me, 108, 67, .8, -3); crab(c, me, 126, 74, .8, 4)
    def s():
        keys.say('long tree: sweep them off the field'); yield from me.stand(5); yield from meet(close(me, 54)); keys.tap('light'); yield from sweep(me, last=True); G = Mob(c, 188, 70, True); G.way = (150, 70); G.speed = .9; due(c, me, 40, 28, -2); due(c, me, 40, 45, 3); yield from me.settle(2)
        keys.say('light held: mown, into the big one'); keys.stick(-1, 0); yield from back_off(me, 30 - me.x); keys.stick(1, 0); keys.press('light'); yield from mow(me, 44, 3.6); G.hit(3, 0, 0, 6); clap(c, G.x - 8, G.y, 14, 3, 1); keys.let('light'); keys.stick(0, 0); G.way = None; keys.say('its blow: he must stand it'); yield from bash(G, me); G.way = None
        keys.say('heavy in a leap: the tree on its head'); keys.stick(1, 0); keys.tap('heavy'); yield from brk(me, max(6, G.x - me.x - 34), True); keys.stick(0, 0); G.daze(90); keys.say('stunned: the trunk, then the stump'); keys.tap('heavy'); yield from brk(me, max(2, G.x - me.x - 30)); G.daze(60); keys.tap('light'); yield from pound(me, 1); c.stop = 3; G.wreck(2.4, 10, me.f)
        me.T = None; me.dir = 'left'; keys.stick(-1, 0); [crab(c, me, -6 - 20 * j, 69 + 3 * j, 2.6, 2 * j - 1, 20 + 27 * j) for j in range(3)]; yield from me.play(K(DOWN2, 4, 0, 'both', two=0)); keys.say('heavy held: a new one, up from under them'); keys.press('heavy', 3); yield from rip(me, 3); guest(c, 108, 67, 26); guest(c, 126, 74, 26); yield from home(c, me, 50, n=6); keys.stick(0, 0)
    return film(c, s())
def ballman(c, x, l, load=0): return Woods(c, x, 70, l, stage=1, flip=True, load=load)
def b_light(l):
    x0 = (50, 48, 46)[l - 1]; c = Grove(176, 100); me = ballman(c, x0, l); crab(c, me, 104, 70, .8)
    def s():
        keys.say('light: the roots pound, and take up earth'); yield from me.stand(6); yield from meet(close(me, 46)); keys.tap('light'); yield from hammer(me); l > 1 and crab(c, me, 164, 68, 1.8, -2)
        if l > 1: keys.say('then low: the fuller, the harder it hits'); yield from meet(close(me, 46)); keys.tap('light'); yield from drag(me); l > 2 and crab(c, me, 172, 70, 2, 0)
        if l > 2: yield from meet(close(me, 40)); keys.say('full: up from under, down on it'); keys.tap('light'); yield from scoop(me)
        yield from me.settle(5); me.T.load = min(me.T.load, l); crab(c, me, 168, 72, 1.3, 2, 44); crab(c, me, 188, 67, 1.3, -3, 62); yield from back_off(me, 38 - me.x); keys.say('light held: he rolls it, it grows too'); keys.press('light'); yield from roll(me, (100, 94, 86)[l - 1] - me.x); keys.let('light'); guest(c, 104, 70, 34); yield from me.play(K(DOWN2, 5, 0)); yield from me.settle(7); me.T.load = 0; yield from home(c, me, x0)
    return film(c, s())
def b_heavy(l):
    c = Grove(176, 100); me = ballman(c, 46, l); crab(c, me, 98, 70, .7)
    def s():
        yield from me.stand(6); keys.say('light fills the roots with earth and stone')
        for i in range(l): keys.tap('light'); yield from (hammer(me, 4) if i % 2 == 0 else drag(me))
        crab(c, me, 156, 66, 1.2, -3, 66); crab(c, me, 134, 73, 1.2, 3, 48); yield from me.settle(4); keys.say('heavy: one jerk, all of it flies ahead'); keys.tap('heavy'); yield from fling(me); yield from me.settle(4)
        keys.say('fill it again')
        for i in range(1 if l != 2 else 2): keys.tap('light'); yield from (hammer(me, 3) if i % 2 == 0 else drag(me))
        crab(c, me, 172, 69, 1.8, -1, 36); crab(c, me, -6, 72, 1.8, 2, 32); yield from wait(3); keys.say('heavy held: he whirls, it flies all ways'); keys.press('heavy', l); yield from whirl(me, 2 + (l > 1)); keys.let('heavy'); guest(c, 98, 70, 34); yield from me.settle(5); yield from home(c, me, 46)
    return film(c, s())
def b_big(l):
    c = Grove(176, 100); me = ballman(c, 46, l); G = Mob(c, 118, 70, True).to(me, 56, .4)
    def s():
        keys.say('a big one: fill the roots first'); yield from me.stand(6); keys.tap('light'); yield from hammer(me, 2); keys.tap('light'); yield from drag(me); yield from me.settle(4); keys.say('heavy: it is buried to the knees'); keys.tap('heavy'); yield from fling(me); yield from meet(lambda: G.deep_ > 0, 12); yield from me.settle(4)
        yield from me.go(max(2, G.x - me.x - 42), run=True); keys.say('it can not step or turn: pound it'); keys.tap('light'); yield from hammer(me, 4); keys.tap('light'); yield from hammer(me, 4); G.wreck(2.4, 10, me.f); guest(c, 118, 70, 34, True); yield from me.settle(5); me.T.load = 0; yield from home(c, me, 46)
    return film(c, s())
def b_fight(l):
    c = Grove(176, 100); me = ballman(c, 58, l); crab(c, me, 124, 68, .6, -2, 44); crab(c, me, -6, 72, .7, 2, 44)
    def s():
        keys.say('light: he misses, yet the roots fill'); yield from me.stand(6); keys.tap('light'); yield from hammer(me); keys.tap('light'); yield from drag(me); yield from me.settle(4); G = Mob(c, 186, 72, True).to(me, 48, .9)
        keys.stick(-1, 0); keys.say('rolled on, it goes through them'); keys.press('light'); yield from roll(me, 62 - me.x, 2.8); keys.let('light'); yield from me.settle(4); keys.stick(1, 0); me.dir = 'right'; keys.say('full: heavy throws it all ahead'); keys.tap('heavy'); yield from fling(me); yield from meet(lambda: G.deep_ > 0, 12); yield from me.dash(max(12, G.x - me.x - 50), 9); keys.stick(0, 0)
        keys.say('buried: now it can only take it'); keys.tap('light'); yield from hammer(me, 5); crab(c, me, 6, 74, 1.7, 2, 30); keys.say('held: he whirls till the roots are bare'); keys.press('heavy', l); me.T.load = 3; yield from whirl(me, 3); keys.let('heavy'); G.hidden or G.wreck(2.4, 10, 1); guest(c, 124, 68, 34); guest(c, -6, 72, 34, left=True); yield from me.settle(5); keys.stick(-1, 0); yield from home(c, me, 58); keys.stick(0, 0)
    return film(c, s())
def c_light(l):
    c = Grove(176, 100); me = Woods(c, 56, 70, l); crab(c, me, 116, 70, .6, 0, 32)
    def s():
        keys.say('heavy sets the tree in the ground'); yield from me.stand(6); keys.tap('heavy'); yield from plant(me); keys.say(('light: claws, at them and at its foot', 'light: claws at its foot, then all of him', 'light: claws at its foot, then all of him')[l - 1]); yield from me.play(Key(P(), 3, how='both'))
        for i in range(max(2, l) if l < 3 else 2): keys.tap('light'); yield from cut(me, i)
        if l > 1: keys.tap('light'); yield from rend(me)
        crab(c, me, 172, 68, 2, -2, 40); crab(c, me, 4, 73, 1.4, 3, 26); keys.say(('light held: he shakes dead wood down', 'light held: shaken, whole limbs fall', 'light held: shaken, the crows strike')[l - 1]); yield from wait(8); keys.press('light'); c.go(after(18 + 4 * l, late(c, me, (40, 46, 50)[l - 1]))); yield from shaken(me, 32 + 4 * l); keys.let('light'); yield from me.play(Key(P(), 4, how='both')); keys.say('heavy: over it goes, on all in its line'); keys.tap('heavy'); yield from topple(me); yield from wait(3); yield from pick(me); guest(c, 116, 70, 30); yield from me.settle(8); yield from home(c, me, 56)
    return film(c, s())
def c_heavy(l):
    c = Grove(176, 100); me = Woods(c, 44, 70, l); crab(c, me, 96, 69, .3, -1, 38); crab(c, me, 116, 72, .3, 2, 56); l > 2 and crab(c, me, 150, 70, .3, 0, 88)
    def s():
        keys.say('heavy: the tree stands where he puts it'); yield from me.stand(5); keys.tap('heavy'); yield from plant(me); keys.say(('light: one cut into its foot', 'light: two cuts, it will fall harder', 'light: three cuts, hands will wake')[l - 1])
        for i in range(l): keys.tap('light'); yield from cut(me, i)
        keys.say(('heavy: it falls the way he strikes it', 'heavy: it falls, leaps up, falls again', 'heavy: it falls, hands take the rest')[l - 1]); keys.tap('heavy'); yield from topple(me); yield from wait(4); yield from pick(me); yield from me.settle(5); due(c, me, 40, 33, -1); due(c, me, 40, (49, 52, 56)[l - 1], 2); l > 2 and due(c, me, 40, 90, 0); keys.tap('heavy'); yield from plant(me); keys.say('heavy held: up it, and down with it'); keys.press('heavy', l); yield from ride(me, l); yield from pick(me); guest(c, 96, 69, 24); guest(c, 116, 72, 24); l > 2 and guest(c, 150, 70, 24); yield from me.settle(6); yield from home(c, me, 44, n=7)
    return film(c, s())
def c_big(l):
    c = Grove(176, 100); me = Woods(c, 44, 70, l); G = Mob(c, 128, 70, True).to(me, 46, .5)
    def s():
        keys.say('plant it before the big one comes'); yield from me.stand(6); keys.tap('heavy'); yield from plant(me); keys.tap('light'); yield from cut(me, 0); keys.tap('light'); yield from cut(me, 1); yield from meet(lambda: G.x - me.x < 52, 20); keys.say('the tree comes down on it: it lies'); keys.tap('heavy'); yield from topple(me); G.pin = 70; yield from me.play(Key(P(), 4, how='both')); keys.say('while it is under, he is free to tear')
        yield from me.dash(max(8, G.x - me.x - 20), 9); me.tone = 'sou'
        for A, B, h in ((RAKE_W, RAKE, 'r'), (LAKE_W, LAKE, 'l'), (RAKE_W, RAKE, 'r')): keys.tap('light'); yield from me.play(Key(A, 4, 0, 'both'), Key(B, 2, 2, 'line', h)); G.hit(1, 0, 0, 20); clap(c, G.x + 4, G.y, 10, l, 1, 20); c.jolt = 3; c.stop = 1; yield from me.play(Key(B, 3))
        G.pin = 0; G.wreck(2.4, 10, 1); yield from me.play(Key(P(), 5, how='both')); yield from pick(me); guest(c, 128, 70, 30, True); yield from me.settle(7); yield from home(c, me, 44)
    return film(c, s())
def c_fight(l):
    c = Grove(176, 100); me = Woods(c, 84, 70, l); G = Mob(c, 14, 71, True).to(me, 56, .5)
    def s():
        keys.say('his place, his tree'); yield from me.stand(6); me.dir = 'left'; keys.stick(-1, 0); keys.tap('heavy'); yield from plant(me); keys.stick(0, 0); keys.say('three cuts at its foot'); keys.tap('light'); yield from cut(me, 0); keys.tap('light'); yield from cut(me, 1); K_ = crab(c, me, 184, 70, 2.8, 0, 20); keys.tap('light'); yield from cut(me, 2)
        keys.say('it falls the way he strikes it'); keys.tap('heavy'); yield from topple(me); me.dir = 'left'; keys.say('struck in the back: he turns on it'); yield from wait(5); yield from meet(lambda: abs(K_.x - me.x) < 23, 16); K_.hit(-2, 0, 0, 5, scrap=False); clap(c, me.x + 9, me.y, 10, 1, .6); yield from me.struck(-1, 8); me.dir = 'right'; me.tone = 'Wpn'; keys.stick(1, 0); keys.tap('light'); yield from me.play(Key(RAKE_W, 3, -2, 'both'), Key(RAKE, 2, 6, 'line', 'r')); K_.last_ = True; K_.hit(5, 0, 3, 24, 12); clap(c, K_.x, K_.y, 9, 3, .9); c.stop = 1; yield from me.play(Key(RAKE, 3))
        me.dir = 'left'; keys.stick(-1, 0); G.pin = 0; G.wreck(2.4, 10, -1); yield from pick(me); yield from me.go(-34, run=True, speed=3.6); me.dir = 'right'; keys.stick(1, 0); [due(c, me, 44, 34 + 18 * j, 2 * j - 1) for j in range(3)]
        keys.say('a new place'); keys.tap('heavy'); yield from plant(me); keys.stick(0, 0); keys.say('held: up the trunk, down with the crown'); keys.press('heavy', l); yield from ride(me, l); yield from pick(me); guest(c, 14, 71, 20, True, True); yield from me.settle(3); yield from home(c, me, 84, n=5)
    return film(c, s())
SCENES = dict(arms=arms, a_light=a_light, a_heavy=a_heavy, a_big=a_big, a_fight=a_fight, b_light=b_light, b_heavy=b_heavy, b_big=b_big, b_fight=b_fight, c_light=c_light, c_heavy=c_heavy, c_big=c_big, c_fight=c_fight); LEVELS = {q + '_big': (2,) for q in 'abc'} | {q + '_fight': (3,) for q in 'abc'}
