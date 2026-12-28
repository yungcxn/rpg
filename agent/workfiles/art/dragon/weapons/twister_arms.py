# twister_arms.py: what makes the wind, on him: Clubs (a: horn at the wrists, carried high), Ruff (b), Gills (c), each 1 2 3, with the numbers of its pose. used by twister.py only
import arena
from arena import *
from red import leaf, lay, mass, mix, poly
from twister_air import *
ORG = dict(ca=116., cr=18., fa=-20., fr=25., fold=0., ruff=.74, spin=0., gill=.35, sa=64., sr=13., sd=0., face=0., shut=0., bend=0.)      # near and far wrist: degrees (0 ahead, 90 up) and reach; fold 1 the leather is spread; ruff 1 it stands; gill 1 they are wide; face 1 the ruff stands square to his way, shut 1 it has closed ahead of him (twister_ruff.py draws that)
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
        if set_ == 'a': s.shapes.append(_clubs); s.part('wing', lambda px, q, p: q.back or clubs_front(px, q, p)); s.over.append(behind(clubs_front)); s.part('tail', lambda px, q, p: q.side and club(px, s, s.far_, s.farway, True, None, p.root)); s.part('wing', lambda px, q, p: q.side and club(px, s, p.wrist, s.nearway))
        if set_ == 'b': s.shapes.append(_bent); s.part('wing', _ruff); s.part('crest', lambda px, q, p: q.back or ruff_front(px, q, p)); s.over.append(behind(ruff_front))
        if set_ == 'c': s.part('wing', _gills); s.part('wing', gills_front); c.each.append(s._blows)
    def play(s, *ks):
        s.m = {**ORG, **s.m}
        for k in ks:                                # a wrist takes the shorter way round
            for n in ('ca', 'fa') if not callable(k) else (): d = k.pose.get(n, 0) - s.m[n]; s.m[n] += 360 * (d > 180) - 360 * (d < -180)
            yield from super().play(k)
    def go(s, *a, **k): s.m = {**ORG, **s.m}; yield from super().go(*a, **k)
    def _blows(s, sc, t):                           # out of the slits, one after the other, short curls of wind: they roll back over his flank, open, and are torn before his tail ends
        if s.hidden or s.tint or s.quiet or s.alive <= 0: return
        g = s.m.get('gill', .35); lv = s.level; side = s.dir in ('right', 'left'); K_ = red.AGE[lv]; F = {}; n = lv + 1
        for i in range(n + (g > .7)):
            u = t * (.021 + .008 * min(1, g)) + (0, .43, .71, .22, .87)[i]; born = math.floor(u); p = u - born; h = noise2(i, born, 5); m = i % n; sg = 1 if side else 1 if (i + born) % 2 else -1
            if p > .86 or h < .18: continue
            x0, y0 = (-(4 + 6 * m) * K_[0], -(13 + 3 * (m % 2)) * K_[1]) if side else (13 * K_[0], -(6 + 5 * m) * K_[1]); out = p ** .75 * (12 + 3 * lv + 6 * h); R = (3.4 + .8 * lv + 3. * p) * (.7 + .7 * h); low = -1 if h > .72 and side else 1
            cx, cy = (x0 - 3 - out, y0 - low * (3 + (5 + (6 if low > 0 else 0) * h) * math.sin(p * 2.2))) if side else (x0 + 3 + out * .55, y0 - 2 - out * .4); grow = min(1, p * 5) * s.alive; N = 44
            for e in range(2, int(N * grow)):          # a comma: its head rolled in, its tail drawn out toward the slit
                v = e / N; a = 2.9 - 6.6 * v; r = R * (1.15 - .75 * v) if v > .35 else R * (1.15 - .75 * .35) + (.35 - v) * R * 1.7; w = (3.6 + .8 * lv) * (.6 + .8 * h) * math.sin(math.pi * min(1, .05 + .95 * v)) ** 1.2 * (1 - .45 * p)
                if soft(v * 9, born * 3 + i, 4) < .9 * max(0, p - .35) + .1: continue
                X, Y = cx - math.cos(a) * r, cy - low * math.sin(a) * r * .8
                for q in range(round(w)):          # its back is lit, it is thick toward the inside and dark there
                    if q > 1 and soft(v * 11, q * 2 + born, 8) < .3: continue
                    F.setdefault((math.floor(sg * (X + (cx - X) / max(1, r) * q) + .5), math.floor(Y + (cy - Y) / max(1, r) * q + .5)), ('W' if v > .3 else 'y') if q == 0 else 'y' if q == 1 and v > .4 else 'b' if q < 3 else 'n')
        F and sc.put(Cell({(s.f * a, b): v for (a, b), v in F.items()}, True), s.x, s.y + 1, lift=s.m['lift'], shadow=False, z=s.z + 1)
def _bent(r, m, me):                             # bend: the neck in an S, its middle back and down, its upper end over it
    b = m.get('bend', 0); N = r.neck
    if b and len(N) > 2: N[1] = (N[1][0] - 5 * b, N[1][1] + 1 * b, *N[1][2:]); N[2] = (N[2][0] - 1 * b, N[2][1] - 1 * b, *N[2][2:])
def _clubs(o, m, me):
    if 'root' not in o:                             # from the front and behind: both arms stand off him, wrist high
        g = lambda n: m.get(n, ORG[n]); A = g('sa') + 2 * me.alive * math.sin(me.c.t * .11); B = A + g("sd"); sh = o['sh']; o['wrist'] = add((sh[0], sh[1]), pol(A, g('sr'))); me.right_ = add((sh[0], sh[1]), pol(B, g('sr'))); me.wide = (A, B)
        o['tips'] = [add(o['wrist'], q) for q in ((9, 10), (4, 15), (-1, 15), (-4, 12))][:len(o['tips'])]; return
    lv = me.level; r = o['root']; g = lambda n: m.get(n, ORG[n]); sway = 1.5 * me.alive * math.sin(me.c.t * .11); grow = (.9, 1., 1.1)[lv - 1]
    def arm(a, rr, off):
        a += 360 * (a < -100)
        w = add(add(r, off), pol(a + sway, rr * grow)); f = g('fold') * (1 if a > 60 else .25); n = 3 + (lv == 3); T = [add(w, pol(lerp((178 + i * 13) if a > 60 else 150 + i * 12, a + 96 + i * 26, f), ((25, 21, 16, 12)[i] + 7 * f) * grow)) for i in range(n)]; return w, T
    o['wrist'], o['tips'] = arm(g('ca'), g('cr'), (0, 0)); me.nearway = g('ca'); W, T = arm(g('fa'), g('fr'), (3, -2)); o['off_wing'] = [W] + T; me.far_ = W; me.farway = g('fa'); o['broad'] = .82
KNOB = ((((1, 4.5, 4.6, 5.5, 2.), (4, -.5, 9.5, -2.6, 3.)), ((-6, 1), (-4.6, 7), (-1.4, 12), (.4, 10.4), (1.4, 13.4), (2.6, 11), (-1, 6.4), (-1, 2))),
        (((1, 5, 5.4, 6.6, 2.2), (5, .6, 12, -.6, 3.4), (2, -4, 5.4, -8, 2.2)), ((-8, 1), (-7, 8), (-3, 14), (-1.4, 12), (0, 16), (1.4, 12.6), (-2.6, 7), (-2, 2))),
        (((1.6, 5.6, 7, 8, 2.7), (5.4, 1, 14.4, .4, 4.), (3, -4.4, 6.6, -10, 2.7)), ((-10, 1), (-9, 9), (-4.4, 16.4), (-2.4, 14), (-1, 18.6), (.8, 14.6), (-3.8, 8), (-3, 2))))
def club(px, me, w, a, far=False, turn=None, root=None):
    """the wrist itself, swollen: hide of the arm over the joint, knuckles of bone broken through it, no two alike, and a spur ahead of them, snapped off; 3 black horn, embers in the cracks. root: his far side: the arm to it is his, red from the shoulder on, the horn sits at the wrist alone"""
    lv = me.level; K_ = red.AGE[lv]; d = pol(a, 1); n = (-d[1], d[0]); n = turn or (n if n[0] > 0 or abs(n[0]) < .1 and n[1] < 0 else (-n[0], -n[1])); z = (.62 if root else .82) if far else 1; at = lambda u, v: (w[0] + (d[0] * u + n[0] * v) * z, w[1] + (d[1] * u + n[1] * v) * z); P = lambda u, v: (at(u, v)[0] * K_[0], at(u, v)[1] * K_[1]); fat = (.86, 1., 1.14)[lv - 1]
    dot = lambda p, v: (lambda q: q in px and px.__setitem__(q, v))((math.floor(p[0] + .5), math.floor(p[1] + .5))); knobs, spur = KNOB[lv - 1]; E = [P(*q) for q in spur]; bone = ('uuw' if root else 'wwk' if far else 'suw') if lv < 3 else 'nkk'
    if root:
        x0, y0 = root[0] + 4, root[1] + 2; e = at(-3, 0); m, h = ((x0 + e[0]) / 2, (y0 + e[1]) / 2), (.9, 1., 1.15)[lv - 1]; q = max(0, math.dist((x0, y0), e) * .2 * d[0])
        lay(px, mass([(x0, y0, 3.2 * h), (m[0] - n[0] * q, m[1] - n[1] * q, 2.5 * h), (*e, 2. * h)], 'rww', (-.05, -.8)))          # upper arm, elbow, forearm
    lay(px, poly(E, ('k' if lv == 3 else 'w') if far else ('u', 'u', 'k')[lv - 1]))                                    # the spur, its break pale and jagged
    for p, q, v in ((E[1], E[2], 's' if lv < 3 else 'n'), (E[2], E[3], 's' if lv < 3 else 'o'), (E[3], E[4], 's' if lv < 3 else 'W'), (E[4], E[5], 's' if lv < 3 else 'o')): [dot(mix(p, q, i / 9), 'u' if far else v) for i in range(10)]
    for u, v, u1, v1, r in knobs: lay(px, mass([(*at(u, v), r * z), (*at(lerp(u, u1, .55), lerp(v, v1, .35)), r * .72 * z), (*at(u1, v1), .5)], bone, (.1, -.6)))
    lay(px, mass([(*at(-10, 0), 2.2 * z), (*at(-4, .6), 3. * fat * z), (*at(0, 1.4), 3.9 * fat * z), (*at(3, 1.6), 2.9 * fat * z)], 'rww' if root else 'wwk' if far else 'rwk', (-.1, -.75)))
    if lv > 1 and not root:                         # plates of horn that overlap toward the root, on the side he hits with
        for u, h in ((-15, 3.6), (-10, 4.8)): lay(px, poly([P(u, .4), P(u + 1.4, h), P(u + 6, 1.8), P(u + 5, -.6)], 'k' if lv == 3 else 'w' if far else 'u'))
    for i, (u, v, u1, v1, r) in enumerate(knobs):       # the hide is split where the bone comes through
        for k in range(7):
            q = P(lerp(u - 1.6, u + .6, k / 6), lerp(v * .55, v * .95, k / 6)); dot(q, 'k' if lv < 3 or soft(k + i * 5, me.c.t * .3 * me.alive, 7) < .4 else 'u' if far else 's' if k > 3 else 'o')
def clubs_front(px, q, p):
    me = q.me
    if q.side: return
    for s in (-1, 1): a = me.wide[s > 0]; club(px, me, (p.wrist[0] * s if s < 0 else me.right_[0], p.wrist[1] if s < 0 else me.right_[1]), a if s > 0 else 180 - a, q.back, (s * .5, .87) if not q.back else (s * .87, -.5))
RIB = (1.14, .8, 1.02, .7, 1.08, .86, 1.18, .74, .96, .82, 1.06)
TORN = (.7, .48, .78, .6, .42, .74, .54, .78, .46, .66, .6)      # how far out the hide still holds between two ribs
SHORT = .3                                          # the ribs under his throat are shorter than those over his neck: his foreleg stays in sight
def shorn(o): return .62 + .38 * max(0, min(1, (o - .78) / .2))         # at rest the hide between two ribs is torn far down: points that stand apart, the day between them; wide open it holds
def ring_(px, me, C, d, R, o, spin, tone, n, arc=(), hole=False, hot=False, seed=0):
    nx, ny = d[1], -d[0]
    def pt(a, r): c, z = math.cos(a), math.sin(a); e = R * r * (1 - SHORT * max(0, -c)); q = .62 * z * o - .62 * (1 - o) + .1 * o * r; w = c * o + (1 - o) * c * .3; return C[0] + nx * e * w + d[0] * e * q, C[1] + ny * e * w + d[1] * e * q
    S = []
    for i in range(n): a = TAU * i / n + spin; b = TAU * (i + 1) / n + spin; S.append((math.sin((a + b) / 2), i, a, b))
    for z, i, a, b in sorted(S):
        l, l2 = RIB[(i + seed) % n % 11], RIB[((i + 1) % n + seed) % n % 11]; in_ = TORN[(i + seed) % 11] * shorn(o); m = (a + b) / 2; lit = math.cos(m) > -.2; c = tone[2] if z < -.25 else tone[0] if lit else tone[1]
        if i not in arc:                            # hangs from both ribs, torn down between them, never the same twice
            u = .3 + .4 * ((i * 7 + seed) % 5) / 4; lay(px, poly([pt(a, .15), pt(a, l * .93), pt(lerp(a, b, u * .5), lerp(l, in_, .6)), pt(lerp(a, b, u), in_), pt(lerp(a, b, .5 + u * .5), lerp(l2, in_, .75)), pt(b, l2 * .84), pt(b, .15)], c))
            if z > -.25 and o > .4:                 # its inner half lies in the dark behind his head
                for k in range(26): x, y = pt(lerp(a, b, (k % 13) / 13), .2 + .22 * (k > 12)); q = (math.floor(x + .5), math.floor(y + .5)); q in px and px.__setitem__(q, 'k')
        if hole and i % 3 != 1 and o > .5: x, y = pt(m, in_ * .72); x, y = math.floor(x), math.floor(y); [px.__setitem__(q, 'k') for q in ((x, y), (x + 1, y), (x, y + 1), (x + 1, y + 1)) if q in px]
        if hot and i not in arc:
            for k in range(28 if z > -.6 else 0): x, y = pt(lerp(a, b, k / 28), lerp(l, in_, 1 - abs(k / 14 - 1)) * .92); q = (math.floor(x + .5), math.floor(y + .5)); v = soft(k * .4 + i * 5, me.c.t * .3 * me.alive, seed); q in px and v > .52 and px.__setitem__(q, 'y' if v > .7 else 'b')      # it smoulders along the torn edge, in runs
        for k in range(12, 28):                     # the rib: bent bone, seen on the outer half only, its point past the hide
            u = k / 26; x, y = pt(a + .22 * (u - .4) ** 2 * (1 if i % 2 else -1), l * 1.04 * u); q = (math.floor(x + .5), math.floor(y + .5)); px[q] = 'u' if z < -.25 or o < .4 or i % 3 == 1 and k < 22 else 's' if k > 14 else 'u'; k < 22 and px.__setitem__((q[0] - 1, q[1]), 'k'); o < .85 and 14 < k < 24 and z > -.25 and px.__setitem__((q[0] + 1, q[1]), 'u')
def ruff_front(px, q, p):                       # a torn wheel of hide behind his face; from behind its dark side
    if q.side: return
    me = q.me; lv = me.level; K_ = red.AGE[lv]; o = max(.3, min(1.1, me.m.get('ruff', .74))); C = (0, p.head + 8); R = wheel(me) * .86 * (.45 + .55 * o) * (.72 if q.back else 1); sp = me.m.get('spin', 0); n = 11
    for turn, (R_, tone, off) in enumerate(((R, 'w', 0), (R * .66, 'k', .3)) if lv == 3 else ((R, 'w', 0),)):
        for i in range(n):
            if lv == 1 and i in (0, 3, 4, 7, 10): continue
            a, b = (TAU * (i + e) / n + off + sp * (1 - 2 * turn) for e in (0, 1)); l, l2 = (RIB[(j + 4 * turn) % n] * (1 if lv < 3 or not turn else .9) for j in (i, (i + 1) % n)); in_ = TORN[(i + turn) % n] * shorn(o); pt = lambda a, r: (C[0] + math.cos(a) * R_ * r, C[1] + math.sin(a) * R_ * r * .86); up = math.sin((a + b) / 2) < .1
            lay(px, poly([pt(a, .2), pt(a, l * .95), pt(lerp(a, b, .22), lerp(l, in_, .6)), pt(lerp(a, b, .5), in_), pt(lerp(a, b, .75), lerp(l2, in_, .7)), pt(b, l2 * .86), pt(b, .2)], 'k' if turn or q.back and i % 3 == 1 else 'w' if q.back else 'u' if up else 'w'))
            for k in range(28 if lv == 3 and not turn else 0):
                x, y = pt(lerp(a, b, k / 28), lerp(l, in_, 1 - abs(k / 14 - 1)) * .92); w = (math.floor(x + .5), math.floor(y + .5)); v = soft(k * .4 + i * 5, me.c.t * .3 * me.alive, 0)
                if w in px and v > .52: px[w] = 'y' if v > .7 else 'b'
            for k in range(12, 24): x, y = pt(a + .2 * (k / 23 - .4) ** 2 * (1 if i % 2 else -1), l * 1.04 * k / 23); px[math.floor(x + .5), math.floor(y + .5)] = 'u' if q.back else 's' if k > 12 else 'u'
def gills_front(px, q, p):                      # the lips stand off both flanks, seen edge on
    if q.side: return
    me = q.me; lv = me.level; K_ = red.AGE[lv]; o = max(me.m.get('gill', .35), .5 + .5 * me.alive * math.sin(me.c.t * .17)); 
    for s in (-1, 1):
        for i in range(lv + 1):
            x, y = 9.5 + .6 * i, -4.5 - i * (5.2, 4.6, 4.8)[lv - 1]; l = (6, 8, 10)[lv - 1] + 3 * o - i; S = [(s * a * K_[0], b * K_[1]) for a, b in ((x - 1, y + 2), (x + l, y - 1.5), (x + l * .5, y - 2.6), (x - 1, y - 2.4))]; lay(px, poly(S, 'w' if q.back else 'u'))
            for e in range(int(l * .7)): X, Y = math.floor(s * (x + e) * K_[0] + .5), math.floor((y - .3 - e * .1) * K_[1] + .5); (X, Y) in px and px.__setitem__((X, Y), 'k' if lv < 3 else 'o' if e > 2 else 's')
def rim(C, d, R, o, a, r):                      # a point of the open wheel, as ring_ lays it
    c, z = math.cos(a), math.sin(a); e = R * r * (1 - SHORT * max(0, -c)); q = .62 * z * o - .62 * (1 - o) + .1 * o * r; w = c * o + (1 - o) * c * .3; return C[0] + d[1] * e * w + d[0] * e * q, C[1] - d[0] * e * w + d[1] * e * q
UPRIGHT = {1: -.36, 2: -.58, 3: -.57}              # how his neck and head stand at rest, by his body's level: his ruff leans half as far as they do
def wheel(me): return (19, 23, 26)[me.body - 1] * (.95, 1, 1.06)[me.level - 1]      # how far it stands: the size is the body's, what is torn in it the weapon's
def _ruff(px, q, p):
    me = q.me; lv = me.level
    if not q.side: return
    N = p.neck; h = p.head; c = N[-1]; q_ = (h[0] + 8 - N[0][0], h[1] + 9 - N[0][1]); lean = math.atan2(q_[1], q_[0]) - UPRIGHT[q.lv]; d = (math.cos(lean * .5 - .14), math.sin(lean * .5 - .14)); C = (c[0] - 7, c[1] + 4); v = me.m.get('face', 0); d = (lerp(d[0], .97, v), lerp(d[1], -.06, v)); o = max(0, min(1.1, me.m.get('ruff', .12) + .05 * me.alive * math.sin(me.c.t * .13))); R = wheel(me); C = add(C, d, -6 * o); sp = me.m.get('spin', 0); S = arena.him.head.SEAT[q.lv]['mouth']
    me.collar = (C[0], C[1], d, R * min(1, o)); me.brow = (h[0] + S[0] - 11, h[1] + 8); me.rim = lambda a, r: rim(C, d, R, o, a, r); a = -.12 + max(-1.9, min(.35, lean * .8)); me.nape = (h[0] + 6 - 10 * math.cos(a), h[1] + 9 - 10 * math.sin(a), h[0] + 6, h[1] + 9)
    if me.m.get('shut', 0) > .05: return
    if lv == 1: ring_(px, me, C, d, R, o, .1 + sp, 'uww', 9, arc=(2, 4, 8))
    if lv == 2: ring_(px, me, C, d, R, o, .1 + sp, 'uww', 9, (), True)
    if lv == 3: ring_(px, me, add(C, d, -3), d, R, o, .1 + sp, 'uww', 9, (), False, True); ring_(px, me, add(C, d, 3), d, R * .55, min(1.1, o * 1.15), -.5 - sp * 1.4, 'wwk', 7, (), False, True, 3)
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
