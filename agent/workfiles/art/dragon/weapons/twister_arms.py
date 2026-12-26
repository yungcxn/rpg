# twister_arms.py: what makes the wind, on him: Clubs (a: horn at the wrists, carried high), Ruff (b), Gills (c), each 1 2 3, with the numbers of its pose. used by twister.py only
from arena import *
from red import leaf, lay, mass, mix, poly
from twister_air import *
ORG = dict(ca=116., cr=18., fa=-52., fr=25., fold=0., ruff=.74, spin=0., gill=.35, sa=64., sr=13., sd=0.)      # near and far wrist: degrees (0 ahead, 90 up) and reach; fold 1 the leather is spread; ruff 1 it stands; gill 1 they are wide
def K(pose, n, go=0, how='out', side=0): return Key({**ORG, **pose}, n, go, how, side)
def pol(a, r): a = math.radians(a); return math.cos(a) * r, -math.sin(a) * r
def add(p, q, k=1.): return p[0] + q[0] * k, p[1] + q[1] * k
def behind(fn):                                 # seen from behind the part lies over him
    def over(me):
        px = {}; me.dir == 'up' and fn(px, gait.types.SimpleNamespace(me=me, side=False, back=True), me.p); return px
    return over
class Beast(Dragon):
    def __init__(s, c, x, y, L, set_):
        super().__init__(c, x, y, L, rest={**ORG, **(dict(wing=.55) if set_ == 'c' else {})}); s.set_ = set_; s.quiet = False; s.alive = 0.; s.closing = False
        c.each.insert(0, lambda sc, t: setattr(s, 'alive', max(0., s.alive - .125) if s.closing else min(1., s.alive + .1)))      # what lives on him begins and ends still, so a clip can begin again
        if set_ == 'a': s.shapes.append(_clubs); s.part('wing', lambda px, q, p: q.back or clubs_front(px, q, p)); s.over.append(behind(clubs_front)); s.part('tail', lambda px, q, p: q.side and club(px, s, s.far_, s.farway, True)); s.part('wing', lambda px, q, p: q.side and club(px, s, p.wrist, s.nearway))
        if set_ == 'b': s.part('wing', _ruff); s.part('crest', lambda px, q, p: q.back or ruff_front(px, q, p)); s.over.append(behind(ruff_front))
        if set_ == 'c': s.part('wing', _gills); s.part('wing', gills_front); c.each.append(s._blows)
    def play(s, *ks): s.m = {**ORG, **s.m}; yield from super().play(*ks)
    def go(s, *a, **k): s.m = {**ORG, **s.m}; yield from super().go(*a, **k)
    def _blows(s, sc, t):                           # out of each slit a torn band runs back along him and round behind his tail, the wind has begun to turn
        if s.hidden or s.tint or s.quiet or s.alive <= 0: return
        F, B = {}, {}; g = s.m.get('gill', .35); lv = s.level; side = s.dir in ('right', 'left')
        for i in range(lv + 1):                     # low at the slit, over his back at its end
            R = (21, 25, 29)[lv - 1] + 2 * i; hi = (24, 29, 33)[lv - 1] + 3 * (i % 2); L = (2.7 + .2 * lv - .5 * i) * (.8 + .2 * math.sin(t * .13 + i * 2)) * (.6 + .55 * g) * s.alive; a0 = 1.75 + .3 * i; m = int(L * R)
            for e in range(m):
                u = e / m; a = a0 + u * L; z = math.sin(a); w = (1 + (1.6 + .5 * lv) * math.sin(math.pi * u ** .6)) * (.6 + .7 * soft(e * .5 - t * .6, i * 7, 3))
                if soft(e * .45 - t * .5, i * 9, 4) < .16 + .3 * u: continue
                x = (math.cos(a) * R - 1) * (1 if side or i % 2 else -1); y = 9 + 5 * i + (hi - 9 - 5 * i) * min(1, u * 1.5) ** .8 - z * 2
                for j in range(max(1, round(w))): (F if z > 0 else B)[math.floor(x + .5), math.floor(-y + j + .5)] = ('y' if j == 0 and u < .75 else 'n') if z < 0 else 'W' if j == 0 and u < .3 else 'y' if j == 0 else 'b' if j == 1 else 'n'
        fl = lambda D: Cell({(s.f * a, b): v for (a, b), v in D.items()}, True)
        lift = s.m['lift']; F and sc.put(fl(F), s.x, s.y + 1, lift=lift, shadow=False, z=s.z + 1); B and sc.put(fl(B), s.x, s.y - 1, lift=lift, shadow=False, z=s.z - 1)
def _clubs(o, m, me):
    if 'root' not in o:                             # from the front and behind: both arms stand off him, wrist high
        g = lambda n: m.get(n, ORG[n]); A = g('sa') + 2 * me.alive * math.sin(me.c.t * .11); B = A + g("sd"); sh = o['sh']; o['wrist'] = add((sh[0], sh[1]), pol(A, g('sr'))); me.right_ = add((sh[0], sh[1]), pol(B, g('sr'))); me.wide = (A, B)
        o['tips'] = [add(o['wrist'], q) for q in ((9, 10), (4, 15), (-1, 15), (-4, 12))][:len(o['tips'])]; return
    lv = me.level; r = o['root']; g = lambda n: m.get(n, ORG[n]); sway = 1.5 * me.alive * math.sin(me.c.t * .11); grow = (.9, 1., 1.1)[lv - 1]
    def arm(a, rr, off):
        w = add(add(r, off), pol(a + sway, rr * grow)); f = g('fold') * (1 if a > 60 else .25); n = 3 + (lv == 3); T = [add(w, pol(lerp((178 + i * 13) if a > 60 else 150 + i * 12, a + 96 + i * 26, f), ((25, 21, 16, 12)[i] + 7 * f) * grow)) for i in range(n)]; return w, T
    o['wrist'], o['tips'] = arm(g('ca'), g('cr'), (0, 0)); me.nearway = g('ca'); W, T = arm(g('fa'), g('fr'), (3, -2)); o['off_wing'] = [W] + T; me.far_ = W; me.farway = g('fa'); o['broad'] = .82
HORN = (([(-6, -2), (-5, 3), (-3, 8), (6, 12), (9, 8), (4, 3), (6, -4), (0, -3)], [(-3, 8), (6, 12), (8, 8.4), (0, 4.4)], ((0, -3, 1, 3),)),
        ([(-7, -3), (-6, 3), (-10, 9), (-1, 8), (0, 12), (10, 12), (12, 6), (6, 3), (13, -6), (3, -6)], [(-1, 9), (0, 11), (10, 12), (9.6, 8), (0, 6)], ((1, -5, 1, 6), (6, -2, 5, 7))),
        ([(-6, -4), (-5, 3), (-10, 8), (-7, 11.5), (2, 13), (10, 11.5), (12, 6), (6, 1), (8, -6), (0, -6)], [(-7, 8), (-6, 10), (2, 11), (8, 9.5), (5, 4), (-2, 4)], ()))
def club(px, me, w, a, far=False, turn=None):
    """horn grown out of the wrist, all flats and corners: 1 a wedge with a flat striking face, 2 a stepped face, a spur behind, plates down the arm, 3 a broad axe with a hot edge"""
    lv = me.level; K_ = red.AGE[lv]; d = pol(a, 1); n = (-d[1], d[0]); n = turn or (n if n[0] > 0 or abs(n[0]) < .1 and n[1] < 0 else (-n[0], -n[1])); z = .8 if far else 1; P = lambda u, v: ((w[0] + (d[0] * u + n[0] * v) * z) * K_[0], (w[1] + (d[1] * u + n[1] * v) * z) * K_[1]); body, face, rills = HORN[lv - 1]; E = [P(*q) for q in body]
    if lv > 1:                                      # plates that overlap toward the root
        for u in (-13, -9): lay(px, poly([P(u, -2.5), P(u + 1, 4.5), P(u + 6, 3), P(u + 5, -2.5)], 'k' if far else 'w'), poly([P(u + 1, 1), P(u + 1.6, 3.6), P(u + 4, 3), P(u + 3, 1)], 'w' if far else 'u'))
    lay(px, poly(E, 'k' if lv == 3 else 'w'), poly([P(*q) for q in face], ('k' if lv < 3 else 'n') if far else ('u', 'u', 'n')[lv - 1]))
    for a_, b_, c_, d_ in rills:                    # deep cracks across the bone
        for i in range(12): x, y = mix(P(a_, b_), P(c_, d_), i / 11); q = (math.floor(x + .5), math.floor(y + .5)); q in px and px.__setitem__(q, 'k')
    F = [P(*q) for q in ([body[2], body[3]] if lv == 1 else [body[4], body[5]] if lv == 2 else body[2:7])]
    for a_, b_ in zip(F, F[1:]):                    # worn where it strikes; at 3 the hot edge, never whole
        for i in range(10):
            x, y = mix(a_, b_, i / 9); q = (math.floor(x + .5), math.floor(y + .5)); g = soft(i + a_[0] * 3, me.c.t * .35 * me.alive if lv == 3 else 2, 7)
            if lv == 3: g > .3 and px.__setitem__(q, 'u' if far else 'W' if g > .75 else 's' if g > .45 else 'o')
            elif g > .35 and q in px: px[q] = 'u' if far else 's'
def clubs_front(px, q, p):
    me = q.me
    if q.side: return
    for s in (-1, 1): a = me.wide[s > 0]; club(px, me, (p.wrist[0] * s if s < 0 else me.right_[0], p.wrist[1] if s < 0 else me.right_[1]), a if s > 0 else 180 - a, q.back, (s * .5, .87) if not q.back else (s * .87, -.5))
RIB = (1.14, .8, 1.02, .7, 1.08, .86, 1.18, .74, .96, .82, 1.06)
TORN = (.7, .48, .78, .6, .42, .74, .54, .78, .46, .66, .6)      # how far out the hide still holds between two ribs
def ring_(px, me, C, d, R, o, spin, tone, n, arc=(), hole=False, hot=False, seed=0):
    nx, ny = d[1], -d[0]
    def pt(a, r): c, z = math.cos(a), math.sin(a); e = R * r; q = .62 * z * o - .62 * (1 - o) + .1 * o * r; w = c * o + (1 - o) * c * .3; return C[0] + nx * e * w + d[0] * e * q, C[1] + ny * e * w + d[1] * e * q
    S = []
    for i in range(n): a = TAU * i / n + spin; b = TAU * (i + 1) / n + spin; S.append((math.sin((a + b) / 2), i, a, b))
    for z, i, a, b in sorted(S):
        l, l2 = RIB[(i + seed) % n % 11], RIB[((i + 1) % n + seed) % n % 11]; in_ = TORN[(i + seed) % 11]; m = (a + b) / 2; lit = math.cos(m) > -.2; c = tone[2] if z < -.25 else tone[0] if lit else tone[1]
        if i not in arc:                            # hangs from both ribs, torn down between them, never the same twice
            u = .3 + .4 * ((i * 7 + seed) % 5) / 4; lay(px, poly([pt(a, .15), pt(a, l * .93), pt(lerp(a, b, u * .5), lerp(l, in_, .6)), pt(lerp(a, b, u), in_), pt(lerp(a, b, .5 + u * .5), lerp(l2, in_, .75)), pt(b, l2 * .84), pt(b, .15)], c))
            if z > -.25 and o > .4:                 # its inner half lies in the dark behind his head
                for k in range(26): x, y = pt(lerp(a, b, (k % 13) / 13), .2 + .22 * (k > 12)); q = (math.floor(x + .5), math.floor(y + .5)); q in px and px.__setitem__(q, 'k')
        if hole and i % 3 != 1 and o > .5: x, y = pt(m, in_ * .72); x, y = math.floor(x), math.floor(y); [px.__setitem__(q, 'k') for q in ((x, y), (x + 1, y), (x, y + 1), (x + 1, y + 1)) if q in px]
        if hot and i not in arc:
            for k in range(7): x, y = pt(lerp(a, b, k / 7), lerp(l, in_, 1 - abs(k / 3.5 - 1)) * .92); q = (math.floor(x + .5), math.floor(y + .5)); v = soft(k * 2 + i * 5, me.c.t * .3 * me.alive, seed); q in px and v > .3 and px.__setitem__(q, 's' if v > .55 else 'o')
        for k in range(12, 28):                     # the rib: bent bone, seen on the outer half only, its point past the hide
            u = k / 26; x, y = pt(a + .22 * (u - .4) ** 2 * (1 if i % 2 else -1), l * 1.04 * u); q = (math.floor(x + .5), math.floor(y + .5)); px[q] = 'u' if z < -.25 or o < .4 or i % 3 == 1 and k < 22 else 's' if k > 14 else 'u'; k < 22 and px.__setitem__((q[0] - 1, q[1]), 'k')
def ruff_front(px, q, p):                       # a torn wheel of hide behind his face; from behind its dark side
    if q.side: return
    me = q.me; lv = me.level; K_ = red.AGE[lv]; o = max(.3, min(1.1, me.m.get('ruff', .74))); C = (0, (p.head + 6) * K_[1]); R = (18, 20, 22)[lv - 1] * (.45 + .55 * o) * (.72 if q.back else 1); sp = me.m.get('spin', 0); n = 11
    for turn, (R_, tone, off) in enumerate(((R, 'w', 0), (R * .66, 'k', .3)) if lv == 3 else ((R, 'w', 0),)):
        for i in range(n):
            if lv == 1 and i in (0, 3, 4, 7, 10): continue
            a, b = (TAU * (i + e) / n + off + sp * (1 - 2 * turn) for e in (0, 1)); l, l2 = (RIB[(j + 4 * turn) % n] * (1 if lv < 3 or not turn else .9) for j in (i, (i + 1) % n)); in_ = TORN[(i + turn) % n]; pt = lambda a, r: (C[0] + math.cos(a) * R_ * r, C[1] + math.sin(a) * R_ * r * .86); up = math.sin((a + b) / 2) < .1
            lay(px, poly([pt(a, .2), pt(a, l * .95), pt(lerp(a, b, .22), lerp(l, in_, .6)), pt(lerp(a, b, .5), in_), pt(lerp(a, b, .75), lerp(l2, in_, .7)), pt(b, l2 * .86), pt(b, .2)], 'k' if turn or q.back and i % 3 == 1 else 'w' if q.back else 'u' if up else 'w'))
            for k in range(12, 24): x, y = pt(a + .2 * (k / 23 - .4) ** 2 * (1 if i % 2 else -1), l * 1.04 * k / 23); px[math.floor(x + .5), math.floor(y + .5)] = 'u' if q.back else 's' if k > 12 else 'u'
def gills_front(px, q, p):                      # the lips stand off both flanks, seen edge on
    if q.side: return
    me = q.me; lv = me.level; K_ = red.AGE[lv]; o = max(me.m.get('gill', .35), .5 + .5 * me.alive * math.sin(me.c.t * .17)); 
    for s in (-1, 1):
        for i in range(lv + 1):
            x, y = 9.5 + .6 * i, -4.5 - i * (5.2, 4.6, 4.8)[lv - 1]; l = (6, 8, 10)[lv - 1] + 3 * o - i; S = [(s * a * K_[0], b * K_[1]) for a, b in ((x - 1, y + 2), (x + l, y - 1.5), (x + l * .5, y - 2.6), (x - 1, y - 2.4))]; lay(px, poly(S, 'w' if q.back else 'u'))
            for e in range(int(l * .7)): X, Y = math.floor(s * (x + e) * K_[0] + .5), math.floor((y - .3 - e * .1) * K_[1] + .5); (X, Y) in px and px.__setitem__((X, Y), 'k' if lv < 3 else 'o' if e > 2 else 's')
def _ruff(px, q, p):
    me = q.me; lv = me.level
    if not q.side: return
    N = p.neck; h = p.head; c = N[-2]; b = N[0]; dx, dy = h[0] + 3 - b[0], h[1] + 5 - b[1]; d = math.hypot(dx, dy) or 1; d = (dx / d, dy / d * .5); C = (c[0] + .5, c[1] + 1); o = max(0, min(1.1, me.m.get('ruff', .12) + .05 * me.alive * math.sin(me.c.t * .13))); R = (20, 24, 27)[lv - 1]; C = add(C, d, -6 * o); C = (C[0], C[1] - (1, 4, 4)[lv - 1]); sp = me.m.get('spin', 0)
    if lv == 1: ring_(px, me, C, d, R, o, .45 + sp, 'uww', 9, arc=(2, 4, 8))
    if lv == 2: ring_(px, me, C, d, R, o, .3 + sp, 'uww', 9, (), True)
    if lv == 3: ring_(px, me, add(C, d, -3), d, R, o, (.3 + sp), 'uww', 9, (), False, True); ring_(px, me, add(C, d, 3), d, R * .55, min(1.1, o * 1.15), -.5 - sp * 1.4, 'kkk', 7, (), False, True, 3)
def _gills(px, q, p):
    """slits that gape behind the foreleg, one after the other: a dark mouth, behind it a lip of hide that stands off him past the belly"""
    me = q.me; lv = me.level; t = me.c.t
    if not q.side: return
    K_ = red.AGE[lv]; S = (p.trunk[-1][0] * K_[0], p.trunk[-1][1] * K_[1]); n = (2, 3, 4)[lv - 1]; g0 = me.m.get('gill', .35); gap = (6, 6, 6.6)[lv - 1]
    for i in range(n)[::-1]:
        o = max(g0, .45 + .55 * me.alive * math.sin(t * .17 - i * 1.1)); big = (1.15, .8, 1., .7)[i]; x = S[0] - 3 - (0, 1.2, 2.05, 3.)[i] * gap; y = S[1] + (1, 3, 0, 3)[i]; hi = (6, 7, 8.5)[lv - 1] * big; z = (1.6 + 1.6 * o + .5 * lv) * big; low = y + hi + (5, 2, 4, 2)[i] + lv * .5
        lay(px, poly([(x + 1, y - hi), (x - z, y - hi - 1), (x - z - 2.5, y), (x - z - 4.5 - o, low), (x - 1, y + hi - 1)], 'w'), poly([(x - z * .8, y - hi - .5), (x - z - 1, y - 1), (x - z - 3.5 - o, low - 1), (x - z - 1.5, y + hi * .5)], 'r'), poly([(x + 1.6, y - hi + 1), (x - z * .6, y - hi + 1.5), (x - z, y + hi * .3), (x - z * .5, y + hi - 1.5), (x + 2, y + hi * .3)], 'k'))
        for k in range(-3, 0): X, Y = math.floor(x - z - .8 + .5), math.floor(y + k / 4 * hi + .5); (X, Y) in px and px.__setitem__((X, Y), 's')
        if lv == 3 and i % 2 == 0:
            for k in range(-3, 4): u = k / 4; X, Y = math.floor(x - z * .3 + .5), math.floor(y + u * hi * .7 + .5); soft(k * 2, t * .3 * me.alive + i * 5, 3) > .3 and px.__setitem__((X, Y), 's' if o > .8 and abs(u) < .4 else 'o')
