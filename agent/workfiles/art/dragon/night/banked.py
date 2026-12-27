"""banked: coal lying over a fire. The hide is plates (hide(): cells round seeds on a tube), the gap between two is a crack, its light goes by its way from the breast (lum). wings: burnt sheets (sheet()), rim and veins smoulder.
letters of its own before it is dressed: Q the shadow he throws on himself (shade()); the head grids know x a crack, m the mouth, E S V eye, its light, its slit"""
from night import *
COAT = 'black'
TONES = dict(black=dict(Q='k'), white=dict(D='n', F='y', H='b', Q='b'), pink=dict(D='p', F='y', H='b', Q='i'), violet=dict(D='k', Q='k'))
rad = math.radians

# head grids: side looks right; front is the left half
SIDE = {
 1: ('''
....kkkkkk....
..kkABBBBBkk..
.kABBBBBBBBAk.
kABBBkkBBBBBAk
kBBBBkkkkkBBBk
kBBBBCkSEVkBBBk
kCBBBCkEEVkBkBk
kCCBBBCkEEkBBBk
.kCCCBBCkkCCCk.
..kCCCCkkkkkk..
..kkCCCCBBBk...
....kkkkkkk....''', '''
....kkkkkk.....
..kkABBBBBkk...
.kABBBBBBBBAk..
kABBBkkBBBBBAk.
kBBBBkkkkkBBBBk
kBBBBCkSEVkBkBk
kCBBBCkEEVkBBBk
kCCBBBCkEEkBBk.
.kCCCBBkkkkWkk.
..kCCCCkmmmmk..
..kCCCCkkmmkk..
...kkCCBBBBk...
.....kkkkkk....'''),
 2: ('''
.....kkkkkk......
..kkkAAAABBkk....
.kABBBBBBBBBAkk..
kABBBkkBBBBBBBAk.
kBBBBkkkkkBBBBBAk
kBBBBCkSVEEkBBBBk
kCBBBCCkEVEkBBkBk
.kCCBBCCkkkBBBBBk
.kCCxBBBBBCCCCCk.
..kkCxCCkkkkkkkk.
....kkCCBBBBBBk..
......kkkCCkkk...
.........kk......''', '''
.....kkkkkkk......
..kkkAAAABBBkkk...
.kABBBBBBBBBBBAkk.
kABBBkkBBBBBBBBBAk
kBBBBkkkkkBBBBBkBk
kBBBBCkSVEEkBBBBBk
kCBBBCCkEVEkBBBBBk
.kCCBBCCkkkBBBBBk.
.kCCxBBBBBCCCCCCk.
..kCCxCkWkkkkkWk..
..kCCCxkmmmmmmk...
...kCCCCkmmmkWk...
....kkCCCCkkBBk...
......kkCBBBBBk...
........kkkkkk....'''),
 3: ('''
.....kkkkkkk.......
..kkkAAAAABBkkk....
.kABBBBBBBBBBBAkk..
kABBBBkkBBBBBBBBAk.
kBBBBBkkkkkkBBBBBAk
kBBBBBCkSVEEkBBBBBk
kCBBBBCCkEVEkBBBkBk
kCCBBBBCCkkkBBBBBBk
.kCCxBBBBBBBCCCCCk.
.kkCCxCCCkkkkkkkkk.
...kkCCCCBBBBBBCk..
.....kkkCCCCCkkk...
........kkkkk......''', '''
.....kkkkkkkk.......
..kkkAAAAABBBkkk....
.kABBBBBBBBBBBBAkk..
kABBBBkkBBBBBBBBBAk.
kBBBBBkkkkkkBBBBBBAk
kBBBBBCkSVEEkBBBBkBk
kCBBBBCCkEVEkBBBBBBk
kCCBBBBCCkkkBBBBBBBk
.kCCxBBBBBBBCCCCCCk.
.kCCCxCCkWWkkkkkWk..
..kCCCxkmmmmmmmmk...
..kCCCCkmmmmmmkk....
...kCCCCkkmmmkWkk...
....kkCCCCkkkBBBk...
......kkkCBBBBkk....
.........kkkkk......''')}
FACE = {
 1: ('''
....kkkk
..kkABBB
.kABBBBB
kABBBBBB
kBkkBBBB
kkSEkkBB
kkEEVEkB
kkEEVEkB
kCkEEkBB
.kCkkBBB
.kABBBBB
..kBBkBB
..kCBBBB
...kCkkk
....kkCC
.....kkk''', '''
....kkkk
..kkABBB
.kABBBBB
kABBBBBB
kBkkBBBB
kkSEkkBB
kkEEVEkB
kkEEVEkB
kCkEEkBB
.kCkkBBB
.kABBBBB
..kBBkBB
..kCBBBB
..kCkkkk
...kkkmm
...kCkkm
....kCCC
.....kkk'''),
 2: ('''
....kkkkkk
..kkAAABBB
.kABBBBBBB
kABBBBBBBB
kkkkBBBBBB
kEEVkkBBBB
kkSVEEkBBB
.kkEVEkBBB
.kCCkkBBBB
..kCBBBBBB
..kAABBBBB
..kABBkBBB
..kCBBBBBB
...kCBBkkk
....kkkBBB
......kkkk''', '''
....kkkkkk
..kkAAABBB
.kABBBBBBB
kABBBBBBBB
kkkkBBBBBB
kEEVkkBBBB
kkSVEEkBBB
.kkEVEkBBB
.kCCkkBBBB
..kCBBBBBB
..kAABBBBB
..kABBkBBB
..kCBBBBBB
..kCkkkkkk
...kkWkmmm
...kCkkmmm
...kCkkkmm
....kCCCkk
.....kkkCC
........kk'''),
 3: ('''
....kkkkkkk
..kkAAABBBB
.kAABBBBBBB
kABBBBBBBBB
kkkkkBBBBBB
kEEEVkkBBBB
kkSEVEEkBBB
.kkkEVEkBBB
.kCCkkkBBBB
..kCBBBBBBB
..kAAABBBBB
..kABBBkBBB
..kCBBBBBBB
..kCCBBBBBB
...kCCBBkkk
....kkkkBBB
......kkkkk''', '''
....kkkkkkk
..kkAAABBBB
.kAABBBBBBB
kABBBBBBBBB
kkkkkBBBBBB
kEEEVkkBBBB
kkSEVEEkBBB
.kkkEVEkBBB
.kCCkkkBBBB
..kCBBBBBBB
..kAAABBBBB
..kABBBkBBB
..kCBBBBBBB
..kCCBBBBBB
..kCkkkkkkk
...kkWkkmmm
...kCkWkmmm
...kCkkkmmm
....kCCkkmm
.....kkCCkk
.......kkCC
.........kk''')}
PAW = {1: '''
.kkkk.
kBBBBk
kCkCkCk
.kkkkk.''', 2: '''
.kkkkk.
kABBBBk
kBCkCkCk
.kkkkkk.''', 3: '''
.kkkkkk.
kABBBBBk
kBCCkCCkk
kCkCkCkCk
.kkkkkkk.'''}
PAWF = {1: '''
.kkkk.
kBBBCk
kCkCkk
.kkkk.''', 2: '''
.kkkkk.
kABBBCk
kCkCkCk
.kkkkk.''', 3: '''
.kkkkkk.
kABBBBCk
kBCkCCkk
kCkCkCkk
.kkkkkk.'''}

# a body: rows x y r; every part (rest, shown). wings: root, then bones as (angle, length): arm, fore, fingers; hem: where the last sheet hangs on him
def B(**k): return types.SimpleNamespace(**k)
S = {
 1: B(tail=[(-6, -8, 2.8), (-9, -5, 2.3), (-11.5, -3, 1.7), (-13.5, -4, 1.1)], tail2=[(-6, -8.5, 2.8), (-10, -7, 2.3), (-13, -7, 1.7), (-15, -10, 1.1)], fin=(5, 3.2), trunk=[(-6, -9.5, 3.9), (-1, -10.5, 3.7), (4, -11.5, 4.4)], neck=[(4, -12, 4), (7, -14.5, 3.7)], head=(1, -25), head2=(1, -27),
      fore=[(4, -9, 2.5), (3.6, -5, 1.7), (4.5, -2, 1.6)], hind=[(-6, -8.5, 3.6), (-5, -5, 2.1), (-7, -2, 1.6)], far=(3.6, .5),
      root=(1, -13), arm=((150, 4), (125, 5)), hand=((60, 2), (80, 4)), fingers=(((215, 10), (225, 8), (240, 5)), ((130, 10), (165, 12), (200, 10))), hem=(-3, -10), off=(((150, 4), (85, 5)), ((60, 2), (95, 4)), ((120, 8), (88, 10), (58, 9)), (6, -14)),
      ears=[((3, 4), (172, 9, 4), (134, 8, 3.2)), ((6, 1), (158, 5, 3), (108, 4, 2.4))], cut=(1.2, .9)),
 2: B(tail=[(-10, -13, 3), (-14, -9, 2.5), (-17, -5, 1.9), (-20, -5, 1.2)], tail2=[(-10, -13.5, 3), (-15, -12, 2.5), (-19, -11, 1.9), (-22, -15, 1.2)], fin=(6, 3.6), trunk=[(-8, -14, 4.3), (-3, -15.5, 4), (3, -18, 5.3)], neck=[(3, -19.5, 4.2), (7, -23.5, 3.3), (8.5, -27, 3.1)], head=(4, -36), head2=(6, -40),
      fore=[(3.6, -16, 3.6), (3, -10, 2.2), (4.6, -5, 1.6), (5, -2.5, 1.7)], hind=[(-8, -13, 4.4), (-5, -8, 2.7), (-9, -5, 1.9), (-8, -2, 1.9)], far=(5, 1.5),
      root=(-2, -21), arm=((160, 6), (122, 9)), hand=((72, 4), (78, 9)), fingers=(((212, 20), (220, 18), (230, 14), (241, 10)), ((112, 16), (142, 25), (172, 29), (203, 25))), hem=(-6, -17), off=(((150, 6), (76, 13)), ((55, 5), (84, 9)), ((112, 14), (86, 19), (62, 21), (40, 17)), (8, -20)),
      ears=[((3, 4), (184, 11, 4.8), (134, 12, 4.6)), ((2, 8), (208, 7, 4), (172, 8, 3.8))], cut=(1.1, .95)),
 3: B(tail=[(-13, -12.5, 3.6), (-17, -8, 3), (-19.4, -5, 2.2), (-21, -6, 1.4)], tail2=[(-13, -13.5, 3.6), (-19, -11.5, 3), (-24, -11, 2.2), (-27, -15, 1.4)], fin=(5, 4), trunk=[(-11, -14, 5), (-4, -17, 4.9), (4, -19.5, 6.8)], neck=[(4, -20, 6), (9, -19.5, 4.8), (12, -18.5, 4.4)], head=(8, -27), head2=(10, -33),
      fore=[(3.5, -15, 4.3), (3, -9.5, 2.8), (4.6, -5.5, 2), (5, -3, 2)], hind=[(-11, -13, 5), (-8.5, -8, 3), (-13, -5, 2), (-12.5, -2.5, 1.9)], far=(5.5, 1.5),
      root=(0, -25), arm=((150, 5), (125, 10)), hand=((115, 3), (75, 10)), fingers=(((205, 23), (213, 22), (224, 18), (242, 13)), ((112, 21), (142, 34), (170, 39), (196, 35))), hem=(-9, -18), off=(((150, 6), (66, 9)), ((60, 5), (80, 9)), ((110, 19), (82, 26), (56, 30), (31, 27)), (12, -24)),
      ears=[((3, 3), (178, 13, 5.4), (124, 14, 5)), ((2, 8), (200, 8, 4.4), (158, 9, 4)), ((7, 1), (168, 7, 3.6), (118, 7, 3.4))], cut=(1.05, .95))}
F = {
 1: B(tail=[(2, -7, 2.8), (8, -5, 2.2), (13, -5, 1.6), (15, -8, 1)], tail2=[(2, -7, 2.8), (9, -7, 2.2), (15, -9, 1.6), (17, -13, 1)], fin=(6, 3.2), trunk=[(0, -12, 4.8), (0, -9, 4.6)], fore=[(3.7, -9, 2.4), (3.9, -5, 1.8), (4, -2, 1.7)], hind=[(5.5, -8, 2.8), (8, -5, 2.2), (8, -4, 1.7)], head=-24, head2=-26,
      root=(4, -13), arm=((35, 3), (45, 5)), hand=((80, 2), (45, 4)), fingers=(((-70, 9), (-80, 8), (-95, 6)), ((40, 9), (0, 11), (-35, 9))), hem=(4, -9), ears=[((-6, 4), (174, 8, 4.4), (126, 7, 3.2)), ((-3, 2), (150, 5, 3), (104, 4, 2.4))]),
 2: B(tail=[(2, -12, 3), (9, -8, 2.4), (15, -6, 1.8), (18, -9, 1.1)], tail2=[(2, -12, 3), (10, -11, 2.4), (18, -12, 1.8), (21, -18, 1.1)], fin=(8, 3.6), trunk=[(0, -20, 6), (0, -14, 5.4)], fore=[(4.6, -16, 3.2), (4.4, -8, 2.2), (4.4, -2, 2)], hind=[(6.5, -12, 3.6), (8.5, -7, 2.4), (8.5, -4, 2)], head=-33, head2=-35,
      root=(5, -22), arm=((-8, 6), (48, 10)), hand=((0, 5), (38, 10)), fingers=(((-80, 19), (-90, 18), (-101, 15), (-116, 11)), ((68, 14), (32, 21), (2, 21), (-32, 20))), hem=(5, -15), ears=[((-7, 5), (174, 12, 5.4), (128, 11, 3.8)), ((-7, 9), (210, 6, 3.6), (160, 7, 3)), ((-4, 2), (170, 3, 2.4), (104, 5, 2.4))]),
 3: B(tail=[(3, -13, 4), (11, -9, 3), (16, -6, 2.2), (18.5, -9, 1.4)], tail2=[(3, -13, 4), (13, -11, 3), (21, -12, 2.2), (25, -18, 1.4)], fin=(8, 4), trunk=[(0, -22, 8), (0, -15, 6.8)], fore=[(6.4, -17, 4), (6.4, -9, 2.8), (6.6, -3, 2.4)], hind=[(9, -14, 4.6), (12, -8, 3), (12.4, -5, 2.3)], head=-31, head2=-35,
      root=(7, -25), arm=((-38, 7), (38, 11)), hand=((-12, 6), (46, 9)), fingers=(((-78, 20), (-88, 19), (-99, 17), (-112, 13)), ((74, 21), (40, 25), (12, 22.4), (-16, 23))), hem=(7, -17), ears=[((-8, 5), (174, 14, 7), (122, 13, 4.8)), ((-9, 9), (196, 9, 4.6), (156, 9, 3.8)), ((-6, 2), (168, 4, 3), (100, 7, 3.2))])}

def go(q):
    """how far the parts of the show are: arm first, then the fingers, a small overshoot"""
    t = q.t % LOOP; return B(arm=snap(t, 34, 41) - ease(t, 71, 82), hand=snap(t, 36, 46) - ease(t, 67, 80) + .07 * bump(t, 40, 44, 45, 51), sink=bump(t, 28, 33, 34, 38), up=ease(t, 36, 44) - ease(t, 68, 82), jaw=39 <= t < 64)
def lum(q, d):
    """light in a crack d px from the breast: a thin pulse goes out with each breath; in the show the front runs out and all behind it burns"""
    t = q.t % LOOP; reach = {1: 0, 2: 21, 3: 200}[q.lv]
    if d > reach: return 0
    calm = 1 - bump(t, 36, 44, 78, 90); beat = (t + 8) % 48 / 48 * 78 - 4; low = .62 * math.exp(-((d - beat) / 5.) ** 2) + (.36 if d < 9 else 0)
    front = 100 * ease(t, 37, 58); burn = clamp((front - d) / 7) * q.glow; ripple = .5 + .5 * math.sin(d * .55 - t * .62)
    return max(low * calm, burn * (.5 + .3 * ripple + .45 * clamp(1 - d / 26)))
def ember(v): return 'F' if v > .84 else 'G' if v > .47 else 'H' if v > .22 else 'D'

def hide(q, P, seeds, way, tilt=0., gap=.52, crust=1., far=False, raw=False):
    """a limb of plates: P its rows, seeds places (along 0 to 1, across -1 to 1); way(x, y): px from the breast; crust: up to where along it is broken, beyond it the hide is whole"""
    C = P if raw else crv(P, 12); n = len(C) - 1; at = []
    for u, v in seeds:
        i = min(n, round(u * n)); x, y, r = C[i]; (a, b, _), (c, d, _) = C[max(0, i - 2)], C[min(n, i + 2)]; m = math.hypot(c - a, d - b) or 1; at.append((x + (d - b) / m * v * r, y - (c - a) / m * v * r))
    base = tube(C, 'BC', raw=True); o = {}; cell = {}
    for x, y in base:
        k, u, r, a, b = min((math.hypot(x - a, y - b) / max(r, .3), i / n, r, a, b) for i, (a, b, r) in enumerate(C)); l = (-(x - a) * .55 - (y - b) * .83) / max(r, 1)
        if u > crust or len(at) < 2: o[x, y] = 'A' if (x, y - 1) not in base and l > .4 else 'B' if l > -.1 + tilt else 'C'; continue
        D = sorted(((x - s) ** 2 + (y - w) ** 2, j) for j, (s, w) in enumerate(at))[:2]; j = D[0][1]; s, w = at[j]; s2, w2 = at[D[1][1]]
        if (D[1][0] - D[0][0]) / (2 * math.hypot(s - s2, w - w2) + .01) < gap: o[x, y] = 'x'; continue
        cell[x, y] = j; o[x, y] = 'B' if l > -.1 + tilt else 'C'
        if (x, y - 1) not in base and l > .4: o[x, y] = 'A'
    if far: o = {k: {'A': 'B', 'B': 'C'}.get(c, c) for k, c in o.items()}
    return {k: ember(lum(q, way(*k)) * (.7 if far else 1)) if c == 'x' else c for k, c in o.items()}
def shade(px, o, reach=2):
    """the shadow a limb throws on what of him lies behind it: limbs are told apart at 1x, the outline stays"""
    px.update({k: 'Q' for k in {(x + i, y + j) for x, y in o for i in range(-reach, reach + 1) for j in range(-reach, reach + 1) if abs(i) + abs(j) <= reach} if px.get(k, 'k') != 'k'})
def part(px, o): shade(px, o); lay(px, o)
def shard(q, root, turn, long, wide, d, broken=False, far=False, glow=None):
    """a splinter of coal: one lit plane, one dark, a crack down its middle"""
    x, y = root; c, s = math.cos(rad(turn)), -math.sin(rad(turn)); at = lambda u, v: (x + c * u - s * v, y + s * u + c * v); w = wide / 2; tip = [(long * .86, -w * .5), (long * .8, w * .1), (long * .94, w * .45)] if broken else [(long, 0)]
    o = poly([at(-1, -w * .8), at(long * .38, -w), *[at(*p) for p in tip], at(long * .66, w * .3), at(long * .56, w * 1.05), at(-1, w * .7)], 'C'); up = -1 if (c * .83 + s * .55) >= 0 else 1
    for (a, b) in list(o):
        u, v = (a - x) * c + (b - y) * s, -(a - x) * s + (b - y) * c
        if v * up > .35: o[a, b] = 'C' if far else 'B'
        if (a, b - 1) not in o and not far and v * up > 0 and u > long * .15: o[a, b] = 'A'
        g = lum(q, d + u) if glow is None else glow
        if abs(v) < .55 and u < long * .62 and g > .22: o[a, b] = ember(g)
    return o
def bones(root, arm, hand, tips, s=1):
    f = lambda p, a, l: (p[0] + s * math.cos(rad(a)) * l, p[1] - math.sin(rad(a)) * l); e = f(root, *arm); w = f(e, *hand); return e, w, [f(w, *t) for t in tips]
def sheet(px, q, w, a, b, seed, d, lit=True, bite=.2, hole=True, w2=None, g_=1.):
    """one burnt sheet between two fingers w-a, w-b: rim bitten and smouldering, holes, a vein with twigs; it keeps its own places while it folds"""
    la, lb = math.dist(w, a), math.dist(w, b); far = max(la, lb); wide = math.dist(a, b); o = {}; N = math.ceil(far * 2.2) + 1; K = math.ceil(wide * 2.2) + 2; t = q.t % LOOP
    for i in range(N + 1):
        for j in range(K + 1):
            u, v = i / N, j / K; rag = 1 - bite * math.sin(math.pi * v) - .16 * noise(int(v * 5 + seed * 9), seed, 4) * (0 < v < 1)
            if u > rag: continue
            x, y = (mix(mix(w[n], (w2 or w)[n], v), mix(a[n], b[n], v), u) for n in (0, 1)); p = round(x), round(y); o.setdefault(p, (u, v, rag))
    holes = set()
    if hole and wide > 12:                                                # one hole, burnt through where the skin is widest
        x, y = (mix(mix(w[n], a[n], .66), mix(w[n], b[n], .66), .55) for n in (0, 1)); holes = {k for k in o if math.hypot((k[0] - x) * .8, k[1] - y) + soft(k[0] - x, k[1] - y, seed) < 2.4}
    keep = {k: v for k, v in o.items() if k not in holes}; out = {}; near = lambda x, y, m: any((x + i, y + j) in m for i, j in ((1, 0), (0, 1), (-1, 0), (0, -1)))
    for (x, y), (u, v, rag) in keep.items():
        c = 'M' if v < mix(.7, .42 - .3 * u, clamp(g_ * 2)) else 'N'; g = lum(q, d + u * far) * lit
        if near(x, y, holes): c = 'G' if g > .5 else 'H' if g > .15 else 'N'
        elif u > .3 and u > rag - .12 and lit and q.lv == 3 and soft(x * .5 + seed * 5 + t * .16, y * .5, 3) > .56 and any((x + i, y + j) not in o for i, j in ((1, 0), (0, 1), (-1, 0), (0, -1))): c = 'G' if g > .6 else 'H'
        out[x, y] = c
    if g_ > .3: return lay(px, out)
    for x, y in out: px.update({k: 'k' for k in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)) if k not in px})
    px.update(out)
def lead(px, q, a, b, d, r):
    """one vein, a long clean line: its heart by the light that has come so far, a blue rim while it burns"""
    n = math.ceil(math.dist(a, b) * 2); core = {}; hem = {}
    for i in range(n + 1):
        x, y = mix(a, b, i / n); g = lum(q, d + math.dist(a, b) * i / n); k = r * (1 - .6 * i / n)
        if g < .3: continue
        c = 'F' if g > .8 and k > .5 else 'G' if g > .42 else 'H'; core[round(x), round(y)] = c
        if k > .8 and g > .6: core[round(x), round(y) + 1] = 'G' if c == 'F' else 'H'
    px.update(core)
def wing(px, q, p, root, arms, hands, fingers, hem, g, d, s=1, far=False):
    m = lambda two, k: tuple(mix(u, v, k) for u, v in zip(*two)); e, w, tips = bones(root, m(arms, g.arm), m(hands, g.hand), [m((a, b), g.hand - .06 * i * (1 - g.hand)) for i, (a, b) in enumerate(zip(*fingers))], s)
    dw = d + math.dist(root, e) + math.dist(e, w); L = q.lv; n = len(tips)
    inner = [*tips, hem]
    for i in range(n - 1, -1, -1): sheet(px, q, w, inner[i], inner[i + 1], i + 3 * L + (7 if far else 0), dw, L > 2, .24 if i else .16, L > 2 and i == 1 and not far and g.hand > .6, e if i == n - 1 else None, g.hand)
    tone = 'BC' if not far else 'CC'
    for i in range(n - 1, -1, -1):
        if i and g.hand < .3: continue
        a = tips[i]; r = (.5, .8, 1.05)[L - 1]; lay(px, tube([(*w, r), (*mix(w, a, .5), r * .8), (*a, .35)], 'AB' if i == 0 and not far and g.hand < .5 else 'BC', -.1), ink=None if g.hand > .5 else 'k')
        if L > 2: lead(px, q, w, a, dw, 1.05)
        if L > 2 and g.hand > .5 and 0 < i: m = mix(w, a, .42); lead(px, q, m, mix(mix(w, a, .8), mix(w, tips[i - 1], .8), .55), dw + math.dist(w, m), .4)
    lay(px, hide(q, [(*root, (2.2, 2.6, 3.4)[L - 1]), (*e, (1.6, 1.9, 2.6)[L - 1])], [(.2, .3), (.75, -.3)] if L > 1 else [], lambda x, y: d + math.dist(root, (x, y)), 0, far=far)); lay(px, hide(q, [(*e, (1.6, 1.9, 2.5)[L - 1]), (*w, (1.2, 1.5, 2)[L - 1])], [(.15, 0), (.8, .1)] if L > 1 else [], lambda x, y: d + math.dist(root, e) + math.dist(e, (x, y)), 0, far=far))
    if L > 1: turn = mix(-80, 95, g.arm) if not q.side else mix(165, 95, g.arm); lay(px, shard(q, w, turn if s > 0 else 180 - turn if g.arm else 180 - turn, (0, 4, 6)[L - 1], (0, 2.4, 3)[L - 1], dw, far=far))
def stamp(px, q, rows, x, y, d, flip=None):
    """a head: its cracks and mouth take their light, its eyes shut"""
    g = {}; (half(g, rows, x, y, dict(A='B')) if flip is None else grid(g, rows, x, y)); hot = clamp(q.glow * 1.25); L = q.lv; ys = [p[1] for p, c in g.items() if c in 'ESV']; low = max(ys) if ys else 0
    for (a, b), c in list(g.items()):
        if c == 'x': c = ember(lum(q, d(a, b)))
        if c == 'm': up = g.get((a, b - 1), 'k') == 'k'; c = 'k' if hot < .3 or up and hot < .7 else 'H' if up or hot < .55 else 'G'
        if c in 'ESV': c = ({'E': 'G', 'S': 'F', 'V': 'k'}[c] if not q.blink else 'k' if b == low else 'B')
        g[a, b] = c
    shade(px, g); px.update(g)
def paw(px, q, x, y, front=False, far=False):
    r = (PAWF if front else PAW)[q.lv]; g = {}; w = len(r.strip().split('\n')[1]); grid(g, r, round(x) - w // 2 + (0 if front else 1), round(y) - len(r.strip().split('\n')) + 1); px.update({k: {'A': 'B', 'B': 'C'}.get(c, c) if far else c for k, c in g.items()})
LEG = [(.12, .4), (.3, -.5), (.55, .5), (.8, -.3)]
def tail(px, q, P, d, flat=False):
    x, y, _ = P[-1]; x0, y0, _ = P[-2]; turn = math.degrees(math.atan2(y0 - y, x - x0)); long, wide = q.S.fin; w = ease(q.t % LOOP, 36, 46) - ease(q.t % LOOP, 68, 82); long, wide = long * (1 + .55 * w), wide * (1 + .35 * w); sway = 6 * wave(q.t, 2, .2)
    lay(px, shard(q, (x, y), turn - 34 + sway, long * .85, wide, d + 26, far=True)); lay(px, hide(q, P, [(.04, .3), (.2, -.4), (.36, .4), (.52, -.3), (.68, .3), (.86, 0)] if q.lv > 1 else [], lambda a, b: d + math.dist(P[0][:2], (a, b)), .05)); lay(px, shard(q, (x, y), turn + 26 + sway, long, wide, d + 26))
def swing(P, P2, k, q): P = mix(P, P2, k); w = wave(q.t, 2, .1); return [(x, y - w * 1.3 * max(0, i - 1) / 2, r) for i, (x, y, r) in enumerate(P)]
def splinters(px, q, p, place, g, s=None, far=False):
    """his ears: folded they lie back along the neck, short broad ends beside the skull from the front; they rise as he opens. -> their tips"""
    L = q.lv; t = q.t % LOOP; hot = max(q.glow * 1.1, .5 if L < 3 else .3); tips = []
    for i, (at, rest, up) in list(enumerate(p.ears))[::-1]:
        turn, long, wide = mix(rest, up, g.up); turn += (10 * bump(t, 8, 10, 10, 14) * (1 - g.up) if i == 0 and not far and s != -1 else 0) * (-1) + 2 * q.h
        x, y = place(*at)
        if s == 1: turn = 180 - turn
        lay(px, shard(q, (x, y), turn, long, wide, 20, broken=(L == 3 and i == 1 and s != -1), far=far, glow=hot if i < 2 else 0)); tips.append((x + math.cos(rad(turn)) * (long - 1), y - math.sin(rad(turn)) * (long - 1)))
    return tips
def tongues(px, q, at):
    """small blue tongues out of the cracks of his back while the light is full"""
    for (x, y, r), h, s in at:
        up = h * clamp(q.glow * 1.5 - .5)
        if up > 2: lay(px, {(round(x) + a, round(y - r + 2) + b): c for (a, b), c in flame(q.t, up, h * .5 + 1.5, s, -1.5, 'HGF').items()}, ink=None)
def spill(px, q, x, y, s=0):
    """fire that runs out of his jaws, once: from the side a lick ahead, from the front (s -1, 1) up over a corner of the mouth"""
    t = q.t % LOOP; k = bump(t, 46, 50, 56, 63) * (.8 + .2 * math.sin(t * 1.9)); long = {1: 6, 2: 10, 3: 12}[q.lv] * k
    if long < 2: return
    f = flame(q.t, long * (1 if not s else .75), {1: 4.5, 2: 6, 3: 7}[q.lv] * (1 if not s else .6), 3 + s, s * 1.5, 'HHGF', 10); px.update({(x - b, y + 1 + a - round(abs(b) * .25)) if not s else (x + a, y + b): c for (a, b), c in f.items() if s or b > -3 or soft(b + t * 1.3, a * 1.4, 5) < .72 + b * .02})
def wicks(px, q, at):
    """level 1: his ears burn at their ends like wicks"""
    for i, (x, y) in enumerate(at):
        up = 7 * clamp(q.glow * 1.5 - .5)
        if up > 2: px.update({(round(x) + a, round(y) + b): c for (a, b), c in flame(q.t, up, 4, i, -1, 'HGF', 10).items()})
def side(px, q):
    p = q.S; g = go(q); L = q.lv; b = q.b; k = g.up; sink = g.sink * (1, 1, 2)[L - 1]; T = [(x, y - b * i / 2 + sink * i / 2, r + (.3 * k)) for i, (x, y, r) in enumerate(p.trunk)]; N = [(x, y - b + sink - (0, 1.5, 3)[min(i, 2)] * k, r) for i, (x, y, r) in enumerate(p.neck)]
    breast = (T[-1][0] + 4, T[-1][1] + 3); way = lambda x, y: math.hypot(x - breast[0], y - breast[1]); hx, hy = mix(p.head, p.head2, k); hy += -q.h + sink; hx, hy = round(hx), round(hy); root = (p.root[0], p.root[1] - b + sink)
    a, h, f, hem = p.off; wing(px, q, p, (root[0] + 4, root[1] + 1), (p.arm[0], a[1]), (p.hand[0], h[1]), (p.fingers[0][:len(f)], f), hem, g, 14, far=True)
    tail(px, q, swing(p.tail, p.tail2, k, q), 16)
    dx, dy = p.far
    for P, sx in ((p.hind, dy + 2.5), (p.fore, dx)): Q = [(x + sx, y - (1.5 if i else 0) * (1), r * .92) for i, (x, y, r) in enumerate(P)]; lay(px, hide(q, Q, LEG if L == 3 else [], way, .3, far=True)); paw(px, q, Q[-1][0], -1, far=True)
    C = crv(T + N, 12); n = len(C) - 1
    if L > 1: tongues(px, q, [(C[round(u * n)], h, s) for u, h, s in ([(.12, 6, 1), (.3, 8, 2)] if L == 2 else [(.08, 8, 1), (.2, 11, 2), (.34, 13, 3)])])
    # the hump: slabs that stand out of the back
    for u, long, wide, turn in {1: [(.55, 3.5, 4, 120), (.75, 3, 3.5, 125)], 2: [(.3, 6, 6, 158), (.5, 7, 6.5, 146), (.72, 6, 5, 150)], 3: [(.2, 7, 7, 160), (.38, 9, 9, 150), (.56, 9, 9, 140)]}[L]:
        x, y, r = C[round(u * n)]; lift = (1.6 if L == 3 else .8) * q.glow * k; lay(px, shard(q, (x, y - r + 1.5 - lift), turn - 8 * k, long + 1, wide, way(x, y - r) + 1))
    seeds = {1: [(.5, .6), (.62, -.2), (.74, .5), (.9, .2)], 2: [(.02, .3), (.2, -.4), (.36, .6), (.52, -.3), (.6, .8), (.76, 0), (.9, .7), (.98, -.6)], 3: [(.02, .4), (.14, -.5), (.24, .6), (.36, -.2), (.44, .8), (.54, -.6), (.6, .4), (.72, -.2), (.78, .9), (.86, -.8), (.94, .3)]}[L]
    lay(px, hide(q, C, seeds, way, -.2, raw=True, crust=2))
    part(px, hide(q, p.hind, LEG if L == 3 else [(.05, .3), (.3, -.4)] if L == 2 else [], way, -.06, crust=1 if L == 3 else .35)); paw(px, q, p.hind[-1][0], 0)
    part(px, hide(q, [(x, y - (b if i == 0 else 0), r) for i, (x, y, r) in enumerate(p.fore)], LEG if L == 3 else [(.05, .3), (.3, -.4)] if L == 2 else [], way, -.06, crust=1 if L == 3 else .5)); paw(px, q, p.fore[-1][0], 0)
    wing(px, q, p, root, p.arm, p.hand, p.fingers, p.hem, g, 11)
    tips = splinters(px, q, p, lambda a, b: (hx + a + 3, hy + b - 1), g, far=True); stamp(px, q, SIDE[L][g.jaw], hx, hy, lambda x, y: way(x, y), False); g.jaw and spill(px, q, hx + (9, 12, 14)[L - 1], hy + (9, 10, 11)[L - 1]); tips = splinters(px, q, p, lambda a, b: (hx + a, hy + b), g); L == 1 and wicks(px, q, tips)
def front(px, q):
    p = q.S = F[q.lv]; g = go(q); L = q.lv; b = q.b; k = g.up; sink = g.sink * (1, 1, 2)[L - 1]; T = [(x, y - b * (i == 0) + sink * (i == 0), r) for i, (x, y, r) in enumerate(p.trunk)]; breast = (0, T[0][1] + 6); way = lambda x, y: math.hypot(x - breast[0], y - breast[1])
    top = round(mix(p.head, p.head2, k) - q.h + sink); tail(px, q, swing(p.tail, p.tail2, k, q), 18)
    for s in (1, -1): Q = [(x * s, y, r) for x, y, r in p.hind]; lay(px, hide(q, Q, LEG if L == 3 else [], way, .15 if s < 0 else .4)); paw(px, q, Q[-1][0], -3 if L > 1 else -2, True, s > 0)
    for s in (1, -1): wing(px, q, p, (p.root[0] * s, p.root[1] - b + sink), p.arm, p.hand, p.fingers, (p.hem[0] * s, p.hem[1]), g, 12, s)
    for u, long, wide, turn in {1: [], 2: [(5, 5, 6, 40), (-3, 6, 7, 138)], 3: [(6, 6, 9, 38), (-6, 6, 8, 142), (-1, 7, 15, 97)]}[L]: lay(px, shard(q, (u, T[0][1] - T[0][2] + 2 - 1.5 * q.glow * k), turn, long, wide, 14))
    seeds = {1: [(0, .4), (0, -.5), (.4, .1)], 2: [(0, .6), (0, -.6), (.2, 0), (.5, .7), (.55, -.6), (.75, .1), (1, .5), (1, -.5)], 3: [(0, .7), (0, -.2), (0, -.8), (.25, .35), (.35, -.55), (.55, .75), (.55, 0), (.75, -.7), (.8, .4), (1, 0), (1, .8), (1, -.6)]}[L]
    lay(px, hide(q, T, seeds, way, -.2, crust=1 if L > 1 else -1))
    for s in (1, -1): Q = [(x * s, y - (b if i == 0 else 0), r) for i, (x, y, r) in enumerate(p.fore)]; lay(px, hide(q, Q, LEG if L == 3 else [(.05, .3), (.3, -.4)] if L == 2 else [], way, .0 if s < 0 else .12, crust=1 if L == 3 else .5)); paw(px, q, Q[-1][0], 0, True, s > 0)
    if L > 1: x, y, r = T[0]; lay(px, hide(q, [(0, y - 2, r * .8), (0, y + r * .55, r * .62)], [(0, .5), (0, -.5), (.6, .45), (.7, -.3), (1, .2)], way, -.2))
    for s in (1, -1): tips = splinters(px, q, p, lambda a, c: (-a * s if s > 0 else a, top + c), g, s); L == 1 and wicks(px, q, tips)
    stamp(px, q, FACE[L][g.jaw], 0, top, lambda x, y: way(x, y))

def body(px, q): q.S = S[q.lv]; (side if q.side else front)(px, q)
FLAKE = ({(0, 0): 'k', (1, 0): 'k', (0, -1): 'n'}, {(0, 0): 'k', (1, 0): 'n', (1, -1): 'k', (2, 0): 'k'}, {(0, 0): 'k', (0, -1): 'k'})
def over(put, q):
    L, t = q.lv, q.t % LOOP; far = 30 if q.side else 34
    if L == 3:
        def soot(age, s):
            wide = 46 <= (q.t - age) % LOOP < 74; x = (noise(s, 1) * 1.6 - .8) * far if wide else (-24 + 14 * noise(s, 1) if q.side else (1 if s % 2 else -1) * (14 + 6 * noise(s, 2))); up = (34 + 14 * noise(s, 3) if wide else 17 + 4 * noise(s, 3)) - age * (.7 if wide else .42)
            if up < 0 or age > (34 if wide else 44) + 10 * noise(s, 8): return
            hot = wide and age < 14 + 8 * noise(s, 5); px = dict(FLAKE[s % 3]); px = {p: ('G' if age < 9 else 'H') if hot else c for p, c in px.items()}; put(px, x + 2.2 * math.sin(age * .23 + s), 1, up)
        bits(q, [(4, 1), (22, 2), (80, 3), (48, 4), (50, 5), (53, 6), (57, 7), (61, 8), (66, 9), (70, 10)], 70, soot)
