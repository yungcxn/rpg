"""paws_feet: the four feet of the dragon as the weapon, toes and claws one by one, his own hide. wear(me, 'a' 'b' 'c'): a broad and heavy, the toes spread under weight; b soot black, the sole
glows when a paw is up; c long bowed digging claws, he walks on the knuckles. his own frame: ahead x, up is minus, feet at 0"""
from arena import *
DARK = {'r': 'w', 'w': 'k', 's': 'u', 'W': 'u', 'u': 'w', 'e': 'u', 'o': 'w', 'y': 'n', 'b': 'n'}
def flesh(P, tone, at, n=5, raw=True): return red.mass(red.crv(P, 6), tone, at, raw=True)     # sizes as they are, not his age's
def px_(v): return math.floor(v + .5)
def line(a, b): n = max(1, math.ceil(max(abs(b[0] - a[0]), abs(b[1] - a[1])) * 1.5)); return [(lerp(a[0], b[0], i / n), lerp(a[1], b[1], i / n), i / n) for i in range(n + 1)]
def bow(a, b, up):                                  # from a to b over a point up px off the straight line
    m = ((a[0] + b[0]) / 2 + (b[1] - a[1]) * up, (a[1] + b[1]) / 2 - (b[0] - a[0]) * up); return [((1 - t) ** 2 * a[0] + 2 * t * (1 - t) * m[0] + t * t * b[0], (1 - t) ** 2 * a[1] + 2 * t * (1 - t) * m[1] + t * t * b[1], t) for t in [i / 16 for i in range(17)]]
def claw(a, b, up, r, hue, notch=0):
    """a bowed horn, r thick at its root a, sharp at b: light on its back, dark under it; notch: a worn bite in the inner edge"""
    g, D = {}, {}
    for x, y, t in bow(a, b, up):
        w = max(.45, r * (1 - t) ** .75)
        for i in range(px_(x - w), px_(x + w) + 1):
            for j in range(px_(y - w), px_(y + w) + 1):
                d = math.hypot(i - x, j - y) / w
                if d <= 1.05 and d < D.get((i, j), 9): D[i, j] = d; k = (-(i - x) * .4 - (j - y) * .9) / w; g[i, j] = hue[2] if t > .8 else hue[0] if k > (.42 if hue == 'swk' else -.15) else hue[1]
    if notch: [g.pop((px_(x), px_(y + r * .7)), None) for x, y, t in bow(a, b, up)[7:9]]
    return g
# toes from far to near: root, knuckle, tip, radius; then the claw's point, its bow. the paw's middle on the ground is 0 0. unlike in length and angle: no rake, no flower
TOES = dict(
 a={1: [((1, -4.4), (4.6, -6.2), (7.4, -4.4), 1.7, (11, -1.8), .3), ((0, -3.6), (3.8, -4), (6, -1.4), 1.8, (9.6, 1), .3), ((-3, -3.6), (-3.2, -3.2), (-3, -1), 1.7, (-.6, 1), .2)],
    2: [((1.6, -5.4), (5.4, -7.8), (9, -5.6), 1.9, (13.8, -2.6), .3), ((.6, -4.6), (4.8, -5), (7.6, -1.6), 2.1, (12.2, 1), .3), ((-3, -4.6), (-3.4, -4), (-3.2, -1), 2., (0, 1), .22)],
    3: [((2, -6), (6, -8.6), (10, -6.4), 2.1, (15, -3), .3), ((1, -5), (5.6, -5.6), (8.6, -1.8), 2.3, (13.6, 1), .3), ((-3, -5), (-3.4, -4.6), (-3, -1.2), 2.2, (.4, 1), .25)]},
 b={1: [((1, -4), (4.4, -6), (7, -5), 1.2, (11.4, -5), .1), ((0, -3), (3.6, -3.4), (6, -1.4), 1.3, (10, .8), .12), ((-2, -3), (-1, -2), (.6, -.8), 1.3, (4, 1), .1)],
    2: [((1, -5), (5, -7.4), (8, -6.6), 1.4, (13.6, -7), .1), ((0, -4), (4.4, -4.2), (7, -1.8), 1.5, (12.4, .6), .12), ((-2, -4), (-1, -2.6), (1, -.9), 1.5, (5, 1), .1)],
    3: [((1, -6), (6, -8.6), (9.4, -7.8), 1.7, (16, -8.6), .1), ((0, -5), (5, -5), (8.2, -2.2), 1.8, (14.6, .4), .12), ((-2, -5), (-1.2, -3), (1.4, -1), 1.8, (6.4, 1), .1)]},
 c={1: [((0, -4.6), (2, -6), (3.6, -5.4), 1.3, (11, .6), .6), ((-1.4, -4), (-.6, -3.6), (.4, -2.4), 1.4, (5, 1), .5)],
    2: [((0, -5.6), (2.4, -6.8), (4.2, -6.4), 1.5, (14.4, .6), .62), ((-1, -5), (0, -5), (1.6, -3.4), 1.6, (7.6, 1), .55), ((-2.6, -5), (-3.4, -4), (-3, -2.6), 1.4, (.6, 1), .4)],
    3: [((0, -6.4), (3, -8.4), (5.2, -8), 1.7, (18.4, .6), .64), ((-1, -6), (0, -6), (2, -4.4), 1.8, (10, 1), .58), ((-2.8, -6), (-3.8, -5), (-3.4, -3), 1.6, (2, 1), .44)]})
WIDE = dict(a=(1.2, 1.4, 1.5), b=(1., 1.2, 1.5), c=(1.7, 2.1, 2.6)); HUE = dict(a=('ssu', 'ssu', 'sWW'), b=('nkk',) * 3, c=('uwk', 'uwk', 'swk')); HAND = dict(a=(3.3, 3.9, 4.4), b=(2.7, 3.2, 3.7), c=(2.6, 3.1, 3.7))
BROAD = 1.3
def spun(p, d, o=(0, -3)): a = math.radians(d); x, y = p[0] - o[0], p[1] - o[1]; return o[0] + x * math.cos(a) - y * math.sin(a), o[1] + x * math.sin(a) + y * math.cos(a)
def inked(o): return {**{e: 'k' for x, y in o for e in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))}, **o}
def disc(x, y, r, hue): return {(a, b): hue for a in range(px_(x - r), px_(x + r) + 1) for b in range(px_(y - r), px_(y + r) + 1) if math.hypot(a - x, b - y) <= r + .2}
def side(kind, L, up=0., far=False, hind=False, spread=1., t=0, heat=.5):
    """one paw from the side; up: how high it hangs, the toes then droop; hind feet are smaller. -> px. b: black pads under heel and toes, the fire stands between them when it is up"""
    d = min(34 if kind == 'b' else 46, up * 9); k = .74 if hind else BROAD if kind == 'a' else 1.; o = {}; R = lambda p: spun((p[0] * k * spread, p[1] * k), d); h = HAND[kind][L - 1] * k; T = [q for i, q in enumerate(TOES[kind][L]) if not (hind and i == 0)]
    if kind == 'b' and up > .9:
        glow = {}
        for q in line(R((-h * .9, .9)), R((T[0][2][0] - 1, 1.6))): f = soft(q[2] * 14, t * .35, 3) + .5 * heat; f > .42 and glow.update(disc(q[0], q[1] + .5, .6 + (.3 + .25 * L) * f * k, 'o' if L == 1 or f < .85 else 's' if L == 2 or f < 1.05 else 'W'))
        o.update(glow)
        for p, r in [((-h * .5, 1.2), 1.5 + .4 * L)] + [((c[0] - .5, 1.2), 1.1 + .25 * L) for a, b, c, *_ in T[:2]]: o.update(disc(*R(p), r * k, 'k'))
    red.lay(o, flesh([(-.6, -h - .6, h), (.8 * h * .4, -h * .9, h * .85)] if up < 3 else [(*R((-.6, -h - .2)), h), (*R((h * .5, -h * .8)), h * .85)], 'rwk', (-.1, -.9), 4, True))
    for i, (a, b, c, r, p, bw) in enumerate(T):
        w = WIDE[kind][L - 1] * k * (1.1 if i == 0 and kind == 'c' else .85 if kind == 'c' else 1); tick = .8 * math.sin(t * .5 + i * 2) if kind == 'c' and L == 3 and up < 1 and t % 60 < 18 else 0
        red.lay(o, claw(R(c), R((p[0], p[1] - max(0, tick))), bw, w, HUE[kind][L - 1], kind == 'c' and L > 1)); red.lay(o, flesh([(*R(a), r * k), (*R(b), r * k * 1.05), (*R(c), r * k * .9)], 'rwk', (-.35, -1.3), 5, True))
        if kind == 'a' and L > 1: x, y = R(b); o[px_(x), px_(y)] = 'e' if L == 3 else 'o'; L == 3 and o.__setitem__((px_(x) - 1, px_(y) + 1), 'e')
        if kind == 'b' and up <= .9: x, y = R((c[0] - .4, .3)); o[px_(x), px_(y)] = 'k'; o[px_(x) - 1, px_(y)] = 'k'; L > 1 and i < 2 and o.__setitem__((px_(x) - 2, px_(y)), 'o')
    if up <= 2: o = {q: v for q, v in o.items() if q[1] <= 1}
    return {q: v if v in 'sW' and kind == 'a' or v in 'os' and kind == 'b' or v == 'r' and kind != 'c' and o.get((q[0], q[1] - 1), 'k') == 'k' else DARK.get(v, v) for q, v in o.items()} if far else o
def front(kind, L, s, up=0., back=False, t=0, hind=False):
    """from the front, s -1 his right .. 1: the toes come toward us. from behind: the heel, the claws show past it to both sides, unlike far"""
    o = {}; k = .75 if hind else 1.2 if kind == 'a' else 1.; h = HAND[kind][L - 1] * k; w = WIDE[kind][L - 1] * k; r = TOES[kind][L][1][3] * k; hue = HUE[kind][L - 1]
    wide, long = dict(a=((3.4, 4.2, 5), (2.6, 3.4, 4.4)), b=((3, 3.6, 4.4), (2.6, 3.4, 4)), c=((2.6, 3.2, 3.8), (6, 8.5, 11)))[kind]; wide, long = wide[L - 1] * k, long[L - 1] * k
    if back:
        for z, m in ((-1, 1), (1, .7)) if s < 0 else ((-1, .7), (1, 1)): red.lay(o, claw((z * h * .6, -h * .9), (z * (h + long * .75 * m), -h * .5 - long * .3 * m * (kind != 'c')), .3 * z, w * .9, hue))
        red.lay(o, flesh([(-h * .3, -h * .9, h * .95), (h * .3, -h * .7, h)], 'rwk', (-.1, -.9), 3, True))
        if kind == 'b': o.update({q: 'k' for q in o if q[1] >= -1})
        return o
    red.lay(o, flesh([(0, -h * 1.1, h), (0, -h * .7, h * .95)], 'rwk', (-.1, -.9), 3, True))
    for z in (-1, 1, 0) if kind != 'c' or L > 1 else (-1, 1):
        x, y = z * wide + s * .5, -.6 - abs(z) * 1.3; q = x + z * long * (.45 if kind != 'c' else .3) + (.8 * s if not z else 0), y + long * (1, .72)[abs(z)] * (.8 if z == s else 1)
        red.lay(o, claw((x, y + .5), q, (.3 if kind == 'c' else .12) * (1 if z > 0 or not z and s > 0 else -1), w, hue)); red.lay(o, flesh([(x * .5, -h, r), (x, y - 1.8, r * 1.1), (x, y, r)], 'rwk', (-.1, -1.), 4, True))
        if kind == 'b' and L > 1 and z: o[px_(x * .5), px_(y + 1)] = 'os'[L > 2 and t % 14 < 9]
        if kind == 'a' and L > 1: o[px_(x), px_(y - 2)] = 'e' if L == 3 else 'o'
    return o
class Feet:
    def __init__(s, me, kind):
        s.me, s.kind, s.L, s.still, s.heat, s.up = me, kind, me.level, False, .5, None; me.feet = s; me.part('tail', s.far); me.part('body', s.hind); me.part('arm', s.near); me.part('back', s.backs); me.under.append(s.behind)
    def spot(s, n): x, y = s.me.spot(n); return x, y
    def put(s, px, g, x, y): px.update({(a + px_(x), b + px_(y)): v for (a, b), v in g.items()})
    def one(s, px, n, far=False, hind=False):
        x, y = s.spot(n); up = max(0, -y); t = s.me.c.t
        s.put(px, side(s.kind, s.L, up, far, hind, 1.12 if s.kind == 'a' and up > 2 else 1, t, s.heat), x - 1, y)
    def arm(s, px, p, n, far=False):                 # the forearm that carries such a paw: a a bear's, b lean, c stands out at the elbow, the wrist bows
        x, y = s.spot(n); S = p.trunk[-1]; w = dict(a=(2.5, 3., 3.5), b=(1.9, 2.2, 2.5), c=(2, 2.4, 2.8))[s.kind][s.L - 1]; r = red.AGE[s.L]; a = (S[0] + (3 if far else 0)) * r[0], (S[1] + 4) * r[1]; h = HAND[s.kind][s.L - 1] * (1.2 if s.kind == 'a' else 1); up = max(0, -y); e = (-1.5, 3, -2.5)['abc'.index(s.kind)]
        b = lerp(a[0], x - 1, .5) + (e if up < 3 or s.kind != 'b' else -1), lerp(a[1], y - h, .5) + (3 if s.kind == 'b' and up > 3 else 0); red.lay(px, flesh([(*a, w * 1.15), (*b, w), (x - 1.4, y - h * 1.5, w * .95), (x - 1, y - h, w)], 'wkk' if far else 'rwk', (-.2, -.8), 7, True))
    def far(s, px, q, p): q.side and (s.kind == 'b' and s.one(px, 'hfar', True, True), s.arm(px, p, 'far', True), s.one(px, 'far', True))
    def hind(s, px, q, p): (s.kind == 'b' and s.one(px, 'hnear', False, True)) if q.side else s.fore(px, q, 1.05)
    def near(s, px, q, p): q.side and (s.arm(px, p, 'near'), s.one(px, 'near'))
    def fore(s, px, q, out):
        for n, z in (('near', -1), ('far', 1)): x, y = s.spot(n); s.put(px, front(s.kind, s.L, z, 0, q.back, s.me.c.t), x * out, min(2 if q.back else 3, y))
    def behind(s, me):                               # from behind his forepaws stand wide past the hind legs: heel, pads, claws to the outer side
        o = {}
        if me.dir == 'up':
            for n, z in (('near', -1), ('far', 1)): x, y = s.spot(n); x = z * (11, 14, 18)[s.L - 1]; y = min(0, y) if y < -4 else -1; red.lay(o, flesh([(x * .6, -14, 2.2 + .5 * s.L), (x, y - 5, 1.8 + .4 * s.L)], 'rwk', (-.1, -.9), 4, True)); s.put(o, front(s.kind, s.L, z, 0, True, me.c.t), x, y)
        return o
    def backs(s, px, q, p):                          # b: the hind ones burn too
        if q.side: return
        for n, z in (('hnear', -1), ('hfar', 1))[:9 * (s.kind == 'b')]: x, y = s.spot(n); s.put(px, front(s.kind, s.L, z, 0, q.back, s.me.c.t, True), x * 1.25, y)
STAND = dict(a=dict(fn=(10, 0), ff=(-3, 0), hn=(-1, 0), hf=(-2, 0), chest=(-1, -1), head=(0, 0)), b=dict(fn=(15, 10), ff=(-4, 0), chest=(-1, -1), head=(-2, -2)), c=dict(fn=(-3, 0), ff=(10, 0), hn=(-1, 0), chest=(1, 1), head=(3, 1)))
def stand(kind, L): return {**STAND[kind], **(dict(fn=(17, 11), head=(-2.5, -3)) if kind == 'b' and L == 3 else {})}
