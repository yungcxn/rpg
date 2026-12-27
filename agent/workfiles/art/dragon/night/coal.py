"""coal: Banked Fire, finished in two bodies: coal.c1 on four legs, coal.c1w the wyvern on arms.rig. Black coal lies over a fire; the light is under him and breathes. From the side banked.py's dragon px for px (mended: an edge under the jaw and
along the shut wing, awake a few thick cracks on whole hide), the front new. The wyvern walks on his fists: each one set down strikes light up its arm (beat) and leaves a crack in the grass (crack)
A VERSION IS A LAYER: coal_<v>.py beside this file (coal_c2.py is played as coal.c2 and coal.c2w), from coal import *, and any of these names in it; what it leaves out stays c1's. Every hook serves both bodies, all coats, 1 2 3 (q.lv q.side q.w q.coat q.t q.glow q.open)
  WEARS = ('black', 'violet')        its coats, the best one first      TONES = {'white': {'H': 'p'}, ..}      in a coat a letter of its own, last of all
  hide(q, x, y, c, part) -> letter       each px of hide, c its A B C D; part: trunk leg arm tail paw plate thorn claw fin ear finger (the head: mark)
  light(q, x, y, v, part) -> letter       each px of a crack; v its heat 0 to 1, below .22 it is a dark seam, -1 not broken yet at this level; part as above, also head, vein (the long lines in the wing), rim (its smouldering edge), flame (all fire). the night in the cracks: letter by x y, not by v
  WIDE = .4                               px the cracks are wider
  lining(q, x, y, u, v, c, far) -> letter   each px of wing skin, c its M N: u 0 at the wrist 1 at the hem, v 0 at the first finger 1 at the flank; shut too. a band of stars: abs(u - .6) < .15
  rag(q, v, cut, far) -> cut               how far the skin reaches at v, 1 a whole hem, .5 torn half way
  eye(q) -> dict(E= S= V=)  the eye, its light, its slit      mark(q, x, y, c, side) -> letter   hide px of the head, x y from its corner, from the front from its middle
  ears(px, q, rows, place, up, s, far, low) -> tips   his ears instead of ours: call splinters with rows of your own, or draw; rows ((seat), (turn, long, wide) laid back, the same risen; from the front bend and blunt as well, see plate), place(*seat) -> x y, s None side -1 left 1 right; tips: main ear last
  breath(px, q, P)                         instead of his blue fire (t 45 to 66) out of P.mouth along P.aim; lambda *a: None for none
  trace(q, age, seed) -> {(x, y): letter}  instead of the crack a fist leaves in the grass, its middle 0 0, age 0 to 40; crack(q, age, seed) gives ours as heat
  after(px, q, P)                          painted last, on the body        under over flat(put, q, P)   behind him, before him, on the grass: air(put, q, px, x, y) sets px at a place of the body, put(px, x, y, up) on the ground at x, up px high        SOOT = False   no falling soot
P, the places of this frame, x y as in px (feet at 0, up is minus): skull (its corner, front: middle top) brow eye (one, two from the front) mouth aim (degrees his fire goes) jaw nape breast hip foot tail (its end); ears (near, far tip); near and far, the arms or wings, each with shoulder elbow
  knuckle tips (finger ends), P.shoulder P.elbow P.knuckle are the near one's; back rows (x, y, radius) from hip to neck, its top at y - radius; plates (x, y, turn), the ends of the slabs on his back, none from the front: take P.back there
level 3 alone, at rest: the fire is in his shut wings (seam, asks light as vein, in the light coats as arm). light coats: pale shades his face and the skin round the eye, a mark of your own replaces it. arms is arms.py with rig as this body stands: ask arms.rig here, never arms.py itself
to build with: lum(q, d) the heat d px from the breast, ember(v), shard, river (a crooked crack), scales, sheet, flame, air. letters as in night.py, and Q the shadow he throws on himself"""
from night import *
import head as head_, arms as arms_
def rig(q):
    """arms.rig as this body stands: from the front fists wide outside his feet (grass between arm, breast and foot, or he is a bowl), in the air the tail behind his hip and out beside it, not down between his feet. the versions get it as arms.rig too"""
    r = arms_.rig(q)
    if q.lv == 2:
        kx, ky = YOUNG; m = lambda p: (p[0] * kx, p[1] * ky, *(v * .95 for v in p[2:])); x, y, _ = r.neck[-1]; r.head = round(r.head[0] - x * (1 - kx)), round(r.head[1] - y * (1 - ky)); r.legs = [(m(l[0]), m(l[1]), l[2], *map(m, l[3:])) for l in r.legs]; r.trunk, r.neck, r.tail = ([m(p) for p in P] for P in (r.trunk, r.neck, r.tail))
        for a in (r.near, r.far): a.sh, a.el, a.at = m(a.sh), m(a.el), m(a.at); a.kn = m(a.kn); a.tips = [m(p) for p in a.tips]
    if q.side: return r
    k = late(q); r.tail = mix(r.tail, [(x, y + math.sin(2 * math.pi * q.t / 48 - j) * j * .45, w) for j, (x, y, w) in enumerate(FTAIL[q.lv])], k)
    for a in (r.near, r.far): a.kn = mix(a.kn[0], FKN[q.lv] * a.s, 1 - k), a.kn[1]
    return r
arms = types.SimpleNamespace(**{**vars(arms_), 'rig': rig})
COAT = 'black'
TONES = dict(black=dict(Q='k'), white=dict(D='n', F='y', G='b', H='b', Q='b'), pink=dict(D='p', F='y', G='b', H='b', Q='i'), violet=dict(D='k', Q='k'), red=dict(D='w', F='y', G='b', H='b', Q='r'))
rad = math.radians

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
YOUNG = .92, .87                                                       # level 2: his body narrower and lower than drawn, his head as it is: half grown stays below 3
def young(p):
    kx, ky = YOUNG; m = lambda P: [(x * kx, y * ky, r * .95) for x, y, r in P]; f = lambda P: tuple((a, l * .93) for a, l in P); o = B(**vars(p)); dy = p.neck[-1][1] * (1 - ky) if hasattr(p, 'neck') else -4
    for n in ('tail', 'tail2', 'trunk', 'neck', 'fore', 'hind'):
        if hasattr(p, n): setattr(o, n, m(getattr(p, n)))
    o.root, o.hem = ((x * kx, y * ky) for x, y in (p.root, p.hem)); o.arm, o.hand = f(p.arm), f(p.hand); o.fingers = tuple(f(P) for P in p.fingers)
    if hasattr(p, 'head'): dx = p.neck[-1][0] * (1 - kx); o.head, o.head2 = ((x - dx, y - dy) for x, y in (p.head, p.head2)); a, h, g, hem = p.off; o.off = f(a), f(h), f(g), (hem[0] * kx, hem[1] * ky)
    else: o.top, o.top2 = p.top - dy, p.top2 - dy
    return o
S[2] = young(S[2])
def go(q):
    """how far the parts of the show are: arm first, then the fingers, a small overshoot"""
    t = q.t % LOOP; return B(arm=snap(t, 34, 41) - ease(t, 71, 82), hand=snap(t, 36, 46) - ease(t, 67, 80) + .07 * bump(t, 40, 44, 45, 51), sink=bump(t, 28, 33, 34, 38), up=ease(t, 36, 44) - ease(t, 68, 82), jaw=39 <= t < 64)
def lum(q, d):
    """light in a crack d px from the breast: a thin pulse goes out with each breath; in the show the front runs out and all behind it burns"""
    t = q.t % LOOP; reach = {1: 0, 2: 21, 3: 200}[q.lv]
    if d > reach: return -1.
    calm = 1 - bump(t, 36, 44, 78, 90); beat = (t + 8) % 48 / 48 * 78 - 4; low = .62 * math.exp(-((d - beat) / 5.) ** 2) + (.36 if d < 9 else 0)
    front = 100 * ease(t, 37, 58); burn = clamp((front - d) / 7) * q.glow; ripple = .5 + .5 * math.sin(d * .55 - t * .62)
    return max(low * calm, burn * (.5 + .3 * ripple + .45 * clamp(1 - d / 26)))
def ember(v): return 'F' if v > .84 else 'G' if v > .47 else 'H' if v > .22 else 'D'


# ---- the versions: what coal_<v>.py has of the hooks, his own look where it has none
KNOWN = {}
def version(v):
    if v not in KNOWN:
        try: KNOWN[v] = importlib.import_module('coal_' + v)
        except ModuleNotFoundError as e:
            if e.name != 'coal_' + v: raise
            KNOWN[v] = types.SimpleNamespace()
    return KNOWN[v]
def ask(q, name, own=None): v = getattr(q.V, name, None); return own if v is None or v is globals().get(name) else v      # what a version only has by import * is ours, no hook
def tint(q, o, part): f = ask(q, 'hide'); return {k: f(q, *k, c, part) if c in 'ABCD' else c for k, c in o.items()} if f else o
def light(q, x, y, v, part): f = ask(q, 'light'); return f(q, x, y, v, part) if f else dict(F='W', G='y', H='b', D='n')[ember(v)] if part == 'flame' else dict(F='W', G='W', H='y', D='y')[ember(v)] if part in ('vein', 'rim') and q.coat not in ('black', 'violet') else ember(v)

def hide(q, P, seeds, heat, tilt=0., gap=.52, crust=1., far=False, raw=False, part='trunk', great=None, fine=12):
    """a limb of plates: P its rows, seeds places (along 0 to 1, across -1 to 1); heat(x, y) the light a crack has there; crust: up to where along it is broken, beyond it the hide is whole; great: the pairs of plates between which light still runs when he is awake, there wider; the other cracks are dark seams then (None: all run); fine: steps of the curve, 40 on a straight slanting limb"""
    C = P if raw else crv(P, fine); n = len(C) - 1; at = []; wide = .45 * clamp(q.glow * 1.6 - .7) * (q.lv == 3 and great is not None) + ask(q, 'WIDE', 0)
    for u, v in seeds:
        i = min(n, round(u * n)); x, y, r = C[i]; (a, b, _), (c, d, _) = C[max(0, i - 2)], C[min(n, i + 2)]; m = math.hypot(c - a, d - b) or 1; at.append((x + (d - b) / m * v * r, y - (c - a) / m * v * r))
    base = tube(C, 'BC', raw=True); o = {}; run = {}
    for x, y in base:
        k, u, r, a, b = min((math.hypot(x - a, y - b) / max(r, .3), i / n, r, a, b) for i, (a, b, r) in enumerate(C)); l = (-(x - a) * .55 - (y - b) * .83) / max(r, 1)
        if u > crust or len(at) < 2: o[x, y] = 'A' if (x, y - 1) not in base and l > .4 else 'B' if l > -.1 + tilt else 'C'; continue
        D = sorted(((x - s) ** 2 + (y - w) ** 2, j) for j, (s, w) in enumerate(at))[:2]; j = D[0][1]; s, w = at[j]; s2, w2 = at[D[1][1]]; edge = (D[1][0] - D[0][0]) / (2 * math.hypot(s - s2, w - w2) + .01); runs = great is None or tuple(sorted((j, D[1][1]))) in great
        if edge < gap + wide * runs: run[x, y] = 1 if runs else 1 - clamp(q.glow * 2.4 - .5), edge > gap; o[x, y] = 'D'; continue
        o[x, y] = 'B' if l > -.1 + tilt else 'C'
        if (x, y - 1) not in base and l > .4: o[x, y] = 'A'
    if far: o = {k: {'A': 'B', 'B': 'C'}.get(c, c) for k, c in o.items()}
    o = tint(q, o, part)
    for (x, y), (runs, brim) in run.items():
        o[x, y] = light(q, x, y, heat(x, y) * (.7 if far else 1) * runs - .3 * brim, part)
    return o
def shade(px, o, reach=2):
    """the shadow a limb throws on what of him lies behind it: limbs are told apart at 1x, the outline stays"""
    px.update({k: 'Q' for k in {(x + i, y + j) for x, y in o for i in range(-reach, reach + 1) for j in range(-reach, reach + 1) if abs(i) + abs(j) <= reach} if px.get(k, 'k') != 'k'})
def part(px, o): shade(px, o); lay(px, o)
def shard(q, root, turn, long, wide, d, broken=False, far=False, glow=None, name='plate', dull=False):
    """a splinter of coal: one lit plane, one dark, a crack down its middle; dull: no lit edge"""
    x, y = root; c, s = math.cos(rad(turn)), -math.sin(rad(turn)); at = lambda u, v: (x + c * u - s * v, y + s * u + c * v); w = wide / 2; tip = [(long * .86, -w * .5), (long * .8, w * .1), (long * .94, w * .45)] if broken else [(long, 0)]
    o = poly([at(-1, -w * .8), at(long * .38, -w), *[at(*p) for p in tip], at(long * .66, w * .3), at(long * .56, w * 1.05), at(-1, w * .7)], 'C'); up = -1 if (c * .83 + s * .55) >= 0 else 1; run = {}
    for (a, b) in list(o):
        u, v = (a - x) * c + (b - y) * s, -(a - x) * s + (b - y) * c
        if v * up > .35: o[a, b] = 'C' if far else 'B'
        if (a, b - 1) not in o and not far and not dull and v * up > 0 and u > long * .15: o[a, b] = 'A'
        g = lum(q, d + u) if glow is None else glow
        if abs(v) < .55 and u < long * .62 and g > .22: run[a, b] = g
    return {**tint(q, o, name), **{k: light(q, *k, g, name) for k, g in run.items()}}
def bones(root, arm, hand, tips, s=1):
    f = lambda p, a, l: (p[0] + s * math.cos(rad(a)) * l, p[1] - math.sin(rad(a)) * l); e = f(root, *arm); w = f(e, *hand); return e, w, [f(w, *t) for t in tips]
def sheet(px, q, w, a, b, seed, d, lit=True, bite=.2, hole=True, w2=None, g_=1., span=(0, 1), far=False):
    """one burnt sheet between two fingers w-a, w-b: rim bitten and smouldering, holes; it keeps its own places while it folds; span: where of the whole wing it is, 0 the first finger 1 the flank"""
    la, lb = math.dist(w, a), math.dist(w, b); long = max(la, lb); wide = math.dist(a, b); o = {}; N = math.ceil(long * 2.2) + 1; K = math.ceil(wide * 2.2) + 2; t = q.t % LOOP; cut = ask(q, 'rag'); line = ask(q, 'lining')
    for i in range(N + 1):
        for j in range(K + 1):
            u, v = i / N, j / K; rag = 1 - bite * math.sin(math.pi * v) - .16 * noise(int(v * 5 + seed * 9), seed, 4) * (0 < v < 1)
            if cut: rag = cut(q, mix(*span, v), rag, far)
            if u > rag: continue
            x, y = (mix(mix(w[n], (w2 or w)[n], v), mix(a[n], b[n], v), u) for n in (0, 1)); p = round(x), round(y); o.setdefault(p, (u, v, rag))
    holes = set()
    if hole and wide > 12:                                                # one slit, torn along the fingers where the skin is widest: it opens with the wing, ragged, a thread still across it
        x, y = (mix(mix(w[n], a[n], .6), mix(w[n], b[n], .6), .5) for n in (0, 1)); m = [mix(a[n], b[n], .5) - w[n] for n in (0, 1)]; z = math.hypot(*m); c, d = m[0] / z, m[1] / z; gape = 1.7 * clamp((g_ - .6) * 3)
        for k in o:
            u, v = (k[0] - x) * c + (k[1] - y) * d, (k[1] - y) * c - (k[0] - x) * d + math.sin(((k[0] - x) * c + (k[1] - y) * d) * .55) * .9
            if abs(u) < 7 and round(u) != 3 and abs(v) < gape * (1 - (u / 7.5) ** 2) * (.7 + .6 * noise(round(u), seed)): holes.add(k)
    keep = {k: v for k, v in o.items() if k not in holes}; out = {}; near = lambda x, y, m: any((x + i, y + j) in m for i, j in ((1, 0), (0, 1), (-1, 0), (0, -1)))
    for (x, y), (u, v, rag) in keep.items():
        c = 'M' if v < mix(.7, (.78 if q.w and not far else .42) - .3 * u, clamp(g_ * 2)) else 'N'; g = lum(q, d + u * long) * lit
        if near(x, y, holes): c = light(q, x, y, .6 if g > .5 else .3, 'rim') if g > .15 and ((x, y + 1) in holes or (x + 1, y) in holes) else 'N'
        elif u > .3 and u > rag - .12 and lit and q.lv == 3 and soft(x * .5 + seed * 5 + t * .16, y * .5, 3) > .56 and any((x + i, y + j) not in o for i, j in ((1, 0), (0, 1), (-1, 0), (0, -1))): c = light(q, x, y, .6 if g > .6 else .3, 'rim')
        out[x, y] = line(q, x, y, u, mix(*span, v), c, far) if line else c
    if g_ > .3: return lay(px, out)
    for x, y in out: px.update({k: 'k' for k in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)) if k not in px})
    px.update(out)
def lead(px, q, a, b, d, r):
    """one vein, a long clean line: its heart by the light that has come so far, a blue rim while it burns"""
    n = math.ceil(math.dist(a, b) * 2); core = {}
    for i in range(n + 1):
        x, y = mix(a, b, i / n); g = lum(q, d + math.dist(a, b) * i / n); k = r * (1 - .6 * i / n); p = round(x), round(y)
        if g < .3: continue
        core[p] = light(q, *p, g if k > .5 else min(g, .8), 'vein')
        if k > .8 and g > .6: core[p[0], p[1] + 1] = light(q, p[0], p[1] + 1, .7 if g > .84 else .4, 'vein')
    px.update(core)
def fan(px, q, w, tips, hem, e, d, g, far=False, first=1.):
    """the skin and fingers of a wing from its wrist w: hindmost sheet first; g 0 shut 1 spread"""
    L = q.lv; n = len(tips); inner = [*tips, hem]
    for i in range(n - 1, -1, -1): sheet(px, q, w, inner[i], inner[i + 1], i + 3 * L + (7 if far else 0), d, L > 2, .24 if i else .16, L > 2 and i == 1 and not far and g > .6, e if i == n - 1 else None, g, (i / n, (i + 1) / n), far)
    for i in range(n - 1, -1, -1):
        if i and g < .3: continue
        a = tips[i]; r = (.5, .8, 1.05)[L - 1]; lay(px, tint(q, tube([(*w, r), (*mix(w, a, .5), r * .8), (*a, .35)], 'AB' if i == 0 and not far and g < .5 else 'BC', -.1), 'finger'), ink=None if g > .5 else 'k')
        if L > 2 and (i < 3 or g < .5): lead(px, q, w, a, d, 1.05)
def wing(px, q, root, arms_, hands, fingers, hem, g, d, s=1, far=False):
    m = lambda two, k: tuple(mix(u, v, k) for u, v in zip(*two)); e, w, tips = bones(root, m(arms_, g.arm), m(hands, g.hand), [m((a, b), g.hand - .06 * i * (1 - g.hand)) for i, (a, b) in enumerate(zip(*fingers))], s); L = q.lv
    de = d + math.dist(root, e); dw = de + math.dist(e, w); fan(px, q, w, tips, hem, e, dw, g.hand, far)
    lay(px, hide(q, [(*root, (2.2, 2.6, 3.4)[L - 1]), (*e, (1.6, 1.9, 2.6)[L - 1])], [(.2, .3), (.75, -.3)] if L > 1 else [], lambda x, y: lum(q, d + math.dist(root, (x, y))), 0, far=far, part='arm')); lay(px, hide(q, [(*e, (1.6, 1.9, 2.5)[L - 1]), (*w, (1.2, 1.5, 2)[L - 1])], [(.15, 0), (.8, .1)] if L > 1 else [], lambda x, y: lum(q, de + math.dist(e, (x, y))), 0, far=far, part='arm'))
    if L > 1: turn = mix(70, 95, g.arm) if not q.side else mix(165, 95, g.arm); lay(px, shard(q, w, turn if s > 0 else 180 - turn, (0, 4, 6)[L - 1], (0, 2.4, 3)[L - 1], dw, far=far, name='claw'))
    return B(elbow=e, wrist=w, tips=tips)
CHIN = {1: (11, 4, 13), 2: (12, 4, 15), 3: (13, 5, 16, 2)}                # the columns of the side head that step up one px each as he looks into the sky; never through the eye
LID = {1: (3, 7), 2: (4, 7), 3: (5, 8)}                                   # the front head: the row of ink over the eye, the last row of the eye
def socket(lv, side):
    """the skin under and behind the eye, from the front not the bridge of the snout -> px of the head"""
    if (lv, side) not in SOCKETS:
        rows = (head_.SIDE if side else head_.FACE)[lv][0].strip('\n').split('\n'); g = {(i if side else i - len(r), j): c for j, r in enumerate(rows) for i, c in enumerate(r)}; eye = [p for p, c in g.items() if c in 'ESV']; low = min(b for _, b in eye)
        o = {(a, b) for (a, b), c in g.items() if c in 'ABC' and b >= low and any(abs(a - u) + abs(b - v) <= 2 for u, v in eye) and (side or a < -3)}; SOCKETS[lv, side] = o if side else o | {(-1 - a - head_.ODD[lv], b) for a, b in o}
    return SOCKETS[lv, side]
SOCKETS = {}; SHADOW = dict(white='n', pink='p', red='w')
def pale(q, x, y, c, side):
    """the light coats: a white face without planes is a cow's. from the front the snout is a lit ridge with falling sides, the brow has a shade over the lid and no blaze; from the side the skin round the eye is dark, so that the pale eye stands in it"""
    if (x, y) in socket(q.lv, side): return SHADOW[q.coat]
    if side: return c
    m = -x - 1 if x < 0 else x + head_.ODD[q.lv]; a, b = LID[q.lv]
    if y <= a: return 'B' if c == 'C' and x < 0 else 'C' if y == a - 1 and m > 1 and c != 'A' else c
    return 'C' if y > b + 1 and (m > 1 or x > 0) else c
def skull(px, q, x, y, side, jaw, way, tilt=0):
    """his head: head.py's, its cracks and mouth take their light; tilt: px his chin is up"""
    o = {}; mark = ask(q, 'mark') or (None if q.coat in ('black', 'violet') else pale); shades = mark and (lambda a, b, c: mark(q, a, b, c, side)); eye = ask(q, 'eye'); eye = eye(q) if eye else head_.EYE if q.coat in ('black', 'violet') else dict(E='y', S='W', V='k'); head_.head(o, q, x, y, side, jaw, eye, lambda a, b: light(q, a, b, lum(q, way(a, b)), 'head'), shades, clamp(q.glow * 1.25))
    up = lambda a: -sum(a - x >= c for c in CHIN[q.lv][:tilt]) if side else 0; o = {(a, b + up(a)): c for (a, b), c in o.items()}; shade(px, o, 2 if side else 1); px.update(o); return up
def paw(px, q, x, y, front=False, far=False):
    r = (PAWF if front else PAW)[q.lv]; g = {}; w = len(r.strip().split('\n')[1]); grid(g, r, round(x) - w // 2 + (0 if front else 1), round(y) - len(r.strip().split('\n')) + 1); px.update(tint(q, {k: {'A': 'B', 'B': 'C'}.get(c, c) if far else c for k, c in g.items()}, 'paw'))
LEG = [(.12, .4), (.3, -.5), (.55, .5), (.8, -.3)]
def tail(px, q, P, d, fin):
    x, y, _ = P[-1]; x0, y0, _ = P[-2]; turn = math.degrees(math.atan2(y0 - y, x - x0)); long, wide = fin; w = ease(q.t % LOOP, 36, 46) - ease(q.t % LOOP, 68, 82); long, wide = long * (1 + .55 * w), wide * (1 + .35 * w); sway = 6 * wave(q.t, 2, .2)
    lay(px, shard(q, (x, y), turn - 34 + sway, long * .85, wide, d + 26, far=True, name='fin')); lay(px, hide(q, P, [(.04, .3), (.2, -.4), (.36, .4), (.52, -.3), (.68, .3), (.86, 0)] if q.lv > 1 else [], lambda a, b: lum(q, d + math.dist(P[0][:2], (a, b))), .05, part='tail', great=TAIL)); lay(px, shard(q, (x, y), turn + 26 + sway, long, wide, d + 26, name='fin'))
    return x + math.cos(rad(turn)) * long * .7, y - math.sin(rad(turn)) * long * .7
def swing(P, P2, k, q): P = mix(P, P2, k); w = wave(q.t, 2, .1); return [(x, y - w * 1.3 * max(0, i - 1) / 2, r) for i, (x, y, r) in enumerate(P)]
def ears(px, q, rows, place, up, s=None, far=False, low=0.): return ask(q, 'ears', splinters)(px, q, rows, place, up, s, far, low)
def splinters(px, q, rows, place, up, s=None, far=False, low=0.):
    """his ears: they lie back along the neck, from the front only their ends beside the skull; they rise as he opens. low: degrees they sink as he looks up. -> their tips"""
    L = q.lv; t = q.t % LOOP; hot = max(q.glow * 1.1, .5 if L < 3 else .3); tips = []
    for i, (at, rest, risen) in list(enumerate(rows))[::-1]:
        turn, long, wide, *bow = mix(rest, risen, up); turn += (10 * bump(t, 8, 10, 10, 14) * (1 - up) if i == 0 and not far and s != -1 else 0) * (-1) + 2 * q.h + low
        x, y = place(*at)
        if s is not None:
            lay(px, plate(q, (x, y), turn, long, wide, *bow, s=s, glow=q.glow if i == 0 else 0)); e = turn + bow[0] * .3; tips.append((x - s * math.cos(rad(e)) * (long - 1), y - math.sin(rad(e)) * (long - 1))); continue
        lay(px, shard(q, (x, y), turn, long, wide, 20, broken=(L == 3 and i == 1), far=far, glow=hot if i < 2 else 0, name='ear')); tips.append((x + math.cos(rad(turn)) * (long - 1), y - math.sin(rad(turn)) * (long - 1)))
    return tips
def plate(q, root, turn, long, wide, bend=0., blunt=0., s=-1, glow=0.):
    """head.py's front ear, with his light along its middle"""
    o, run = head_.plate(q, root, turn, long, wide, bend, blunt, s); return {**tint(q, o, 'ear'), **{p: light(q, *p, glow, 'ear') for p, u in run.items() if glow > .3 and .25 < u < .75}}
def tongues(px, q, at):
    """small blue tongues out of the cracks of his back while the light is full"""
    for (x, y, r), h, s in at:
        up = h * clamp(q.glow * 1.5 - .5)
        if up > 2: lay(px, {(round(x) + a, round(y - r + 2) + b): light(q, round(x) + a, round(y - r + 2) + b, dict(H=.3, G=.6, F=.9)[c], 'flame') for (a, b), c in flame(q.t, up, h * .5 + 1.5, s, -1.5, 'HGF').items()}, ink=None)
def seam(px, q, a, b, at=0., on='ABCDMNQkn'):
    """level 3 alone, at rest: the fire has got into his shut wings. one long line smoulders from wrist to tip and every breath sends a bright piece down it; at: how much later than the breath"""
    k = 1 - clamp(q.open * 4); n = max(1, round(math.dist(a, b))); head_at = ((q.t + 6) % 48 / 48 - at) * 1.5
    if q.lv < 3 or k <= 0: return
    for i in range(n + 1):
        u = i / n; x, y = round(mix(a[0], b[0], u)), round(mix(a[1], b[1], u)); d = head_at - u; v = (.3 + (.62 * (1 - d / .42) if 0 <= d < .42 else 0)) * k
        if px.get((x, y)) in tuple(on) and v > .22: px[x, y] = light(q, x, y, v, 'vein' if q.coat in ('black', 'violet') else 'arm')
def wicks(px, q, at):
    """level 1: his ears burn at their ends like wicks"""
    for i, (x, y) in enumerate(at):
        up = 7 * clamp(q.glow * 1.5 - .5)
        if up > 2: px.update({(round(x) + a, round(y) + b): light(q, round(x) + a, round(y) + b, dict(H=.3, G=.6, F=.9)[c], 'flame') for (a, b), c in flame(q.t, up, 4, i, -1, 'HGF', 10).items()})
SLABS = {1: [(.55, 3.5, 4, 120), (.75, 3, 3.5, 125)], 2: [(.3, 6, 6, 158), (.5, 7, 6.5, 146), (.72, 6, 5, 150)], 3: [(.2, 7, 7, 160), (.38, 9, 9, 150), (.56, 9, 9, 140)]}
SEEDS = {1: [(.5, .6), (.62, -.2), (.74, .5), (.9, .2)], 2: [(.02, .3), (.2, -.4), (.36, .6), (.52, -.3), (.6, .8), (.76, 0), (.9, .7), (.98, -.6)], 3: [(.02, .4), (.14, -.5), (.24, .6), (.36, -.2), (.44, .8), (.54, -.6), (.6, .4), (.72, -.2), (.78, .9), (.86, -.8), (.94, .3)]}
def slabs(px, q, C, rows, way, k, dull=False):
    """slabs of coal that stand out of the back -> their tips (x, y, turn)"""
    n = len(C) - 1; o = []
    for u, long, wide, turn in rows:
        x, y, r = C[round(u * n)]; lift = (1.6 if q.lv == 3 else .8) * q.glow * k; at = (x, y - r + 1.5 - lift); turn -= 8 * k; lay(px, shard(q, at, turn, long + 1, wide, way(x, y - r) + 1, dull=dull)); o.append((at[0] + math.cos(rad(turn)) * long, at[1] - math.sin(rad(turn)) * long, turn))
    return o
def farwing(px, q, root, p, a, h, f, hem, g):
    """the wing behind him opens away from us: a fan that grows out from behind his neck, its fingers never one bunch on an upright arm (a hand)"""
    k = g.hand
    if k < .06: return wing(px, q, root, (p.arm[0],) * 2, (p.hand[0],) * 2, (p.fingers[0][:len(f)],) * 2, p.hem, g, 14, far=True)
    s = clamp(.38 + .62 * k) if k < 1 else k; mid = sum(t for t, _ in f) / len(f); two = lambda v: (v, v); low = 72 * (1 - k)
    return wing(px, q, root, two((a[1][0] + low, a[1][1] * s)), two((h[1][0] + low, h[1][1] * s)), two(tuple((mid + (t - mid) * mix(.9, 1, k) + low, l * s) for t, l in f)), hem, g, 14, far=True)
def side(px, q):
    p = S[q.lv]; g = go(q); L = q.lv; b = q.b; k = g.up; sink = g.sink * (1, 1, 2)[L - 1]; T = [(x, y - b * i / 2 + sink * i / 2, r + (.3 * k)) for i, (x, y, r) in enumerate(p.trunk)]; N = [(x, y - b + sink - (0, 1.5, 3)[min(i, 2)] * k, r) for i, (x, y, r) in enumerate(p.neck)]
    breast = (T[-1][0] + 4, T[-1][1] + 3); way = lambda x, y: math.hypot(x - breast[0], y - breast[1]); heat = lambda x, y: lum(q, way(x, y)); hx, hy = mix(p.head, p.head2, k); hy += -q.h + sink; hx, hy = round(hx), round(hy); root = (p.root[0], p.root[1] - b + sink)
    a, h, f, hem = p.off; fw = farwing(px, q, (root[0] + 4, root[1] + 1), p, a, h, f, hem, g)
    end = tail(px, q, swing(p.tail, p.tail2, k, q), 16, p.fin); dx, dy = p.far
    for P, sx in ((p.hind, dy + 2.5), (p.fore, dx)): Q = [(x + sx, y - (1.5 if i else 0) * (1), r * .92) for i, (x, y, r) in enumerate(P)]; lay(px, hide(q, Q, LEG if L == 3 else [], heat, .3, far=True, part='leg', great=HIND)); paw(px, q, Q[-1][0], -1, far=True)
    C = crv(T + N, 12); n = len(C) - 1
    if L > 1: tongues(px, q, [(C[round(u * n)], h, s) for u, h, s in ([(.12, 6, 1), (.3, 8, 2)] if L == 2 else [(.08, 8, 1), (.2, 11, 2), (.34, 13, 3)])])
    plates_ = slabs(px, q, C, SLABS[L], way, k, L == 3 and k < .3)
    lay(px, hide(q, C, SEEDS[L], heat, -.2, raw=True, crust=2, great=GREAT.get(L)))
    part(px, hide(q, p.hind, LEG if L == 3 else [(.05, .3), (.3, -.4)] if L == 2 else [], heat, -.06, crust=1 if L == 3 else .35, part='leg', great=HIND)); paw(px, q, p.hind[-1][0], 0)
    part(px, hide(q, [(x, y - (b if i == 0 else 0), r) for i, (x, y, r) in enumerate(p.fore)], LEG if L == 3 else [(.05, .3), (.3, -.4)] if L == 2 else [], heat, -.06, crust=1 if L == 3 else .5, part='leg', great=FORE)); paw(px, q, p.fore[-1][0], 0)
    L == 3 and k < .4 and rimlight(px, [(4, -12.6), (7, -12.4), (10, -13.4), (13, -14)], 'B')
    w = wing(px, q, root, p.arm, p.hand, p.fingers, p.hem, g, 11)
    if L == 3 and g.hand < .3: a = w.tips[0]; rimlight(px, [w.elbow, w.wrist, a], 'A', 'ABCDMNQk'); rimlight(px, [(w.wrist[0], w.wrist[1] + 2), (a[0] + 3, a[1] + 1)], 'k', 'ABCDMNQ'); seam(px, q, (w.wrist[0] - 1, w.wrist[1] + 2), (a[0] + 4, a[1] + 1))
    back = ears(px, q, p.ears, lambda a, b: (hx + a + 3, hy + b - 1), k, far=True); up = skull(px, q, hx, hy, True, g.jaw, way); tips = ears(px, q, p.ears, lambda a, b: (hx + a, hy + b), k); L == 1 and wicks(px, q, tips)
    return named(q, hx, hy, up, breast, C, end, plates_, (tips[-1], back[-1]), limb(root, w), limb((root[0] + 4, root[1] + 1), fw), p.fore[-1][:2], T[0][:2])
def rimlight(px, P, tone='A', on='CDQk'):
    """a lit edge along the points P, only where he is dark already"""
    for a, b in zip(P, P[1:]): px.update({p: tone for p in arms.line(a, b) if px.get(p) in tuple(on)})
GREAT = {2: {(2, 3), (5, 6), (6, 7), (0, 1)}, 3: {(7, 9), (9, 10), (3, 7), (2, 3), (1, 2), (8, 10), (7, 10)}}; HIND = {(0, 1)}; FORE = {(0, 1), (1, 2), (2, 3)}; TAIL = {(1, 2), (3, 4)}
F = {
 1: B(tail=[(2, -7, 2.8), (7, -5, 2.2), (10, -4.5, 1.6), (11.5, -7.5, 1)], tail2=[(2, -7, 2.8), (9, -7, 2.2), (15, -9, 1.6), (17, -13, 1)], fin=(4.4, 3), trunk=[(0, -11, 3.6), (0, -7.5, 4.2)], fore=[(3, -8.5, 2.2), (3.5, -5, 1.5), (3.8, -2, 1.5)], hind=[(4.8, -5.5, 2.6), (6.2, -4, 2), (6.2, -3, 1.6)], top=-24, top2=-26,
      root=(2.6, -11.5), arm=((8, 3), (45, 5)), hand=((20, 2), (45, 4)), fingers=(((-92, 7), (-105, 6), (-118, 5)), ((40, 9), (0, 11), (-35, 9))), hem=(3.6, -6)),
 2: B(tail=[(2, -11, 3), (7.6, -7, 2.4), (12, -4.5, 1.8), (14, -7.5, 1.1)], tail2=[(2, -12, 3), (10, -11, 2.4), (18, -12, 1.8), (21, -18, 1.1)], fin=(6.5, 3.6), trunk=[(0, -24, 2.8), (0, -18, 4.9), (0, -13, 4)], fore=[(3.4, -16, 2.9), (3, -8, 1.9), (3.2, -2, 1.8)], hind=[(5.2, -10, 3), (6.8, -6, 2.1), (6.8, -3.5, 1.8)], top=-37, top2=-40,
      root=(3.6, -18), arm=((-4, 6), (48, 10)), hand=((28, 4), (38, 10)), fingers=(((-99, 15), (-108, 13), (-118, 10), (-130, 7)), ((68, 14), (32, 21), (2, 21), (-32, 20))), hem=(4, -11)),
 3: B(tail=[(3, -12, 4), (9.5, -8, 3), (13.5, -5, 2.2), (15.6, -8, 1.4)], tail2=[(3, -13, 4), (13, -11, 3), (21, -12, 2.2), (25, -18, 1.4)], fin=(7, 4), trunk=[(0, -24, 4.4), (0, -19, 6.8), (0, -13, 5.4)], fore=[(5.2, -16.5, 3.8), (4.7, -9, 2.5), (5, -3, 2.2)], hind=[(7.2, -12, 3.8), (9.2, -7.5, 2.7), (9.2, -4.5, 2.2)], top=-36, top2=-40,
      root=(5, -20), arm=((-6, 7), (38, 11)), hand=((24, 5), (46, 9)), fingers=(((-98, 19), (-106, 16), (-115, 13), (-126, 9)), ((74, 21), (40, 25), (12, 22.4), (-16, 23))), hem=(6, -13))}
F[2] = young(F[2]); F[2].fore = [(x + .9, y, r) for x, y, r in F[2].fore]; F[2].root = F[2].root[0] + 1.6, F[2].root[1] + 1.6; F[2].top -= 1; F[2].top2 -= 1
# his ears from the front are plates of their own (plate): seat from the middle, then (turn, long, wide, bend, blunt) laid back and risen. they grow behind the skull, their ends stand past it one over the other: a row of splinters, no two triangles (a cat), no lobes (a cow)
EARS = {1: [((-4, 5), (152, 8, 3.2, -12, 0), (134, 10, 3.4, -12, 0)), ((-5, 8), (180, 5.5, 2.6, -12, 0), (164, 7, 2.8, -12, 0)), ((-2, 2), (124, 4.5, 2.6, 8, 0), (108, 6, 2.8, 8, 0))],
        2: [((-4, 6), (152, 11, 3.8, -12, 0), (136, 13, 4, -12, 0)), ((-6, 9), (178, 6.8, 3, -12, 0), (160, 9.5, 3.2, -12, 0)), ((-2, 2), (126, 4.5, 2.6, 8, 0), (110, 7, 2.8, 8, 0))],
        3: [((-5, 5), (156, 12, 4, -14, 0), (138, 15, 4.2, -14, 0)), ((-6, 9), (177, 8.5, 3.2, -14, 0), (162, 11, 3.4, -14, 0)), ((-6, 12), (201, 6, 2.8, -10, 0), (188, 8, 3, -10, 0)), ((-3, 2), (128, 5, 3, 10, 0), (112, 9, 3.2, 8, 0))]}
FSLABS = {1: [], 2: [], 3: []}
def front(px, q):
    p = F[q.lv]; g = go(q); L = q.lv; b = q.b; k = g.up; sink = g.sink * (1, 1, 2)[L - 1]; T = [(x, y - b * (i == 0) + sink * (i == 0), r) for i, (x, y, r) in enumerate(p.trunk)]; breast = (0, p.trunk[-2][1] + 5); way = lambda x, y: math.hypot(x - breast[0], y - breast[1]); heat = lambda x, y: lum(q, way(x, y)); top = round(mix(p.top, p.top2, k) - q.h + sink)
    end = tail(px, q, swing(p.tail, p.tail2, k, q), 18, p.fin)
    for s in (1, -1): Q = [(x * s, y, r) for x, y, r in p.hind]; lay(px, hide(q, Q, LEG if L == 3 else [], heat, .15 if s < 0 else .4, part='leg', great=HIND)); paw(px, q, Q[-1][0], -3 if L > 1 else -2, True, s > 0)
    W = [wing(px, q, (p.root[0] * s, p.root[1] - b + sink), p.arm, p.hand, p.fingers, (p.hem[0] * s, p.hem[1]), g, 12, s) for s in (1, -1)][::-1]
    for w in W if g.hand < .3 else (): seam(px, q, (w.wrist[0], w.wrist[1] + 2), (w.tips[0][0], w.tips[0][1] - 2))
    plates_ = []
    for u, long, wide, turn in FSLABS[L]: at = (u, T[0][1] - T[0][2] + 2 - 1.5 * q.glow * k); lay(px, shard(q, at, turn, long, wide, 14)); plates_.append((at[0] + math.cos(rad(turn)) * long, at[1] - math.sin(rad(turn)) * long, turn))
    lay(px, hide(q, T, [], heat, .0)); breast_(px, q, 0, T[-2][1] + 1.5, T[-2][2], heat)
    for s in (1, -1): Q = [(x * s, y - (b if i == 0 else 0), r) for i, (x, y, r) in enumerate(p.fore)]; part(px, hide(q, Q, (LEG if s < 0 else LEG2) if L == 3 else [(.05, .3), (.3, -.4)] if L == 2 else [], heat, .0 if s < 0 else .12, crust=1 if L == 3 else .5, part='leg', great={(0, 1), (1, 2)} if s < 0 else {(1, 2)})); paw(px, q, Q[-1][0], 0, True, s > 0)
    L == 1 and breast_(px, q, 0, T[-2][1] + 1.5, T[-2][2], heat)
    tips = [ears(px, q, EARS[L], lambda a, c: (-a * s - 1 if s > 0 else a, top + c), k, s) for s in (1, -1)]; L == 1 and [wicks(px, q, e[-1:]) for e in tips]
    up = skull(px, q, 0, top, False, g.jaw, way); at = lambda s: (p.root[0] * s, p.root[1] - b + sink)
    return named(q, 0, top, up, breast, crv(T[::-1], 12), end, plates_, (tips[1][-1], tips[0][-1]), limb(at(-1), W[0]), limb(at(1), W[1]), p.fore[-1][:2], (0, T[-1][1]))
LEG2 = [(.05, -.5), (.42, .5), (.6, -.4), (.95, .2)]
BREAST = {1: [[(-1, -.6), (1, .2), (0, 1)]], 2: [[(-2, -1.2), (1.4, -.6), (-2, .1), (2.4, .9)]], 3: [[(-3, -1.3), (1.6, -.8), (-2.6, -.1), (3.4, .5), (1, 1.3)]]}
def river(px, q, ways, heat, name='trunk'):
    """a great crack drawn by hand over whole hide: a crooked line, 2 px wide while he is awake"""
    for P in ways:
        for a, b in zip(P, P[1:]):
            for x, y in arms.line(a, b):
                if px.get((x, y)) is None: continue
                v = heat(x, y); px[x, y] = light(q, x, y, v, name)
                if q.lv > 1 and q.glow > .5 and (x + 1, y) in px and px[x + 1, y] not in 'FG': px[x + 1, y] = light(q, x + 1, y, v - .35, name)
def breast_(px, q, x, y, r, heat):
    if q.lv == 1: heat = lambda a, b: max(.28 + .4 * max(0, wave(q.t, 2, .05)), q.glow * .95)
    river(px, q, [[(x + a, y + b * r) for a, b in P] for P in BREAST[q.lv]], heat)
# ---- the wyvern, on arms.rig
def beat(q, a, d):
    """the light a knuckle strikes up its arm: heat d px above the knuckle; 1 gets to the elbow, 2 to the shoulder, 3 on into the breast"""
    if not a.set: return 0
    age = (1 - a.set) * 12; reach = math.dist(a.kn, a.el) + (0, math.dist(a.el, a.sh), 60)[q.lv - 1]; front = 3 + age * (2.2, 3.2, 4.2)[q.lv - 1]
    return 0 if d > reach else math.exp(-((d - front) / 6) ** 2) * (1.1 - age * .02) if d > front else max(.0, 1.02 - (front - d) * .035 - age * .03)
ARM = {1: (2.3, 1.7, 1.3), 2: (2.9, 2, 1.5), 3: (3.9, 2.7, 1.8)}
THORNS = {1: [(0, 4, 2.6, 0)], 2: [(-1.5, 5, 3, 24), (1, 7, 3.4, -4)], 3: [(-2.5, 6, 3.4, 34), (1, 9, 4.2, 2)]}
STIPS = {1: [(-10, -13), (-10, -9)], 2: [(-17, -18), (-13, -12)], 3: [(-23, -21), (-17.5, -14)]}      # side, shut: where the two blades of the wing end: over the hip, thigh and tail stay free
def warm(q, r): return lambda x, y: max(lum(q, r.way(x, y)), *(beat(q, a, math.dist(a.kn, a.el) + math.dist(a.el, a.sh) + math.dist(a.sh, (x, y))) for a in (r.near, r.far)))
def late(q): return snap(q.t, 37, 46) if q.t < 50 else q.open
def skin(px, q, r, a, far=False):
    """the wing that hangs on an arm: shut it is two closed blades over the hip, open one burnt sheet"""
    L = q.lv; d = r.way(*a.sh) + math.dist(a.sh, a.el) + math.dist(a.el, a.kn)
    if q.side and far and late(q) <= .22: return
    if late(q) > .22: return fan(px, q, a.kn, a.tips, a.at, a.el, d, late(q), far)
    root = mix(a.el, a.kn, .3 if q.side else .72); n = len(a.tips); line = ask(q, 'lining'); cut = ask(q, 'rag')
    for i in range(min(1, L - 1), -1, -1):                              # two blades: a third lay on the tail
        tip = a.tips[i]; long = math.dist(root, tip); ux, uy = (tip[0] - root[0]) / long, (tip[1] - root[1]) / long; nx, ny = uy * a.s, -ux * a.s; wide = (3.4, 5, 7)[L - 1] * (1.15 * 6 / 7 if not q.side else 1); o = {}; run = {}
        if q.side and ny > 0 or not q.side and nx * a.s < 0: nx, ny = -nx, -ny
        at = lambda u, v: (root[0] + ux * long * u + nx * v, root[1] + uy * long * u + ny * v)
        for (x, y) in poly([at(0, wide * .3), at(.45, wide * .42), at(1, 0), at(.8, -wide * .5), at(.62, -wide * .45), at(.5, -wide * .75), at(.25, -wide * .55), at(0, -wide * .4)]):
            u = ((x - root[0]) * ux + (y - root[1]) * uy) / long; v = (x - root[0]) * nx + (y - root[1]) * ny; o[x, y] = 'B' if v > -wide * .22 else 'n' if v > -wide * .42 else 'N'
        for (x, y), c in list(o.items()):
            if c == 'n': o[x, y] = 'M' if L > 1 else 'N'
            rim_ = any(p not in o for p in ((x, y - 1), (x - 1 if nx <= 0 else x + 1, y)))
            if c == 'B': o[x, y] = 'BC'[not rim_] if far else 'A' if rim_ else 'B'
            if line and o[x, y] in 'MN': o[x, y] = line(q, x, y, clamp(math.dist((x, y), root) / long), (i + .5) / n, o[x, y], far)
        o = tint(q, o, 'finger'); shade(px, o, 1); lay(px, o); i or not q.side or far or seam(px, q, at(.08, -wide * .2), at(.86, -wide * .12), .1)
def scales(px, q, a, b, wa, wb, n, heat, s=1, far=False, name='arm'):
    """a bone in broken plates, each over the one before and standing out behind it; the light is in the gaps between them"""
    long = math.dist(a, b); ux, uy = (b[0] - a[0]) / long, (b[1] - a[1]) / long; nx, ny = uy, -ux
    if (nx if not q.side else -ny) * (s if not q.side else 1) < 0: nx, ny = -nx, -ny
    lit = nx * -.5 + ny * -.86; bed = tube([(*a, wa), (*mix(a, b, .4), wa * 1.05), (*b, wb)], 'CC', n=30); lay(px, bed); part_ = long / n
    for i in range(n):
        u0, u1 = part_ * i - (1.2 if i else 0), part_ * (i + 1) - .4; w = mix(wa, wb, i / max(1, n - 1)); at = lambda u, v: (a[0] + ux * u + nx * v, a[1] + uy * u + ny * v); o = {}
        for x, y in poly([at(u1, w * .75), at(mix(u0, u1, .45), w * 1.1), at(u0 - 1.5, w * 2.1), at(u0 + 1.4, w * .3), at(u0 + .2, -w * 1.05), at(u1, -w * .9)]): v = (x - a[0]) * nx + (y - a[1]) * ny; o[x, y] = 'B' if v * (1 if lit > -.2 else -1) > -w * .15 else 'C'
        o = {(x, y): 'A' if c == 'B' and not far and (x, y - 1) not in o else ('C' if far and i % 2 else c) for (x, y), c in o.items()}; gap = {p for x, y in o for p in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)) if p not in o}
        for p in gap: g = heat(*p) * (.75 if far else 1) if all((p[0] + a, p[1] + b) in bed for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))) else 0; px[p] = light(q, *p, g, name) if g > .22 else 'k'
        px.update(tint(q, o, name))
def arm(px, q, r, a, far=False, name='arm', only=''):
    """an arm of broken coal: thorns behind the elbow, plates, a fist"""
    L = q.lv; w = ARM[L] if q.side else [v * .82 for v in ARM[L]]; up, low = math.dist(a.sh, a.el), math.dist(a.el, a.kn); T = .3 if far or not q.side else 0; root = r.way(*a.sh)
    heat = lambda x, y: max(lum(q, root + math.dist(a.sh, (x, y))), beat(q, a, low + math.dist(a.el, (x, y)))); fore = lambda x, y: max(lum(q, root + up + math.dist(a.el, (x, y))), beat(q, a, math.dist(a.kn, (x, y))))
    ux, uy = (a.el[0] * 2 - a.sh[0] - a.kn[0], a.el[1] * 2 - a.sh[1] - a.kn[1]); turn = math.degrees(math.atan2(-uy, ux)); m = math.hypot(ux, uy) or 1; ax, ay = -uy / m, ux / m
    if only != 'low': lay(px, hide(q, [(*a.sh, w[0]), (*mix(a.sh, a.el, .55), w[0] * .85), (*a.el, w[1])], {1: [], 2: [(.1, .4), (.6, -.4)], 3: [(.2, .5), (.6, -.4)]}[L if q.side else 1], heat, T, far=far, part=name, fine=40))
    if only == 'up': return
    q.side and not far and shade(px, tube([(*a.el, w[1]), (*a.kn, w[2])]))
    tips = []
    for off, long, wide, lean in THORNS[L] if q.side else THORNS[L][-1:]:
        if not q.side: off, lean, long = 0, 0, long * .5
        at = (a.el[0] + ax * off, a.el[1] + ay * off); lay(px, shard(q, at, turn + lean, long + w[1] * .6, wide, 0, far=far, glow=heat(*a.el), name='thorn')); tips.append((at[0] + math.cos(rad(turn + lean)) * long, at[1] - math.sin(rad(turn + lean)) * long))
    scales(px, q, a.el, a.kn, w[1], w[2], {1: 2, 2: 3, 3: 3}[L] - (not q.side), fore, a.s, far, name)
    if a.hand: arms.claw(px, q, a.kn, far)
    elif L > 1: lay(px, shard(q, a.kn, 100 if a.s > 0 else 80, (0, 5, 7)[L - 1], (0, 2.6, 3.4)[L - 1], 0, far=far, glow=lum(q, root + up + low), name='claw'))
    return tips
def wleg(px, q, hip, foot, heat, far=False):
    L = q.lv; r = {1: (3, 1.6), 2: (3.5, 1.6), 3: (4.6, 2)}[L]; fx, fy = foot; high = {1: 3, 2: 5, 3: 4.5}[L]; heel = (fx - 2.5, fy - high); knee = (hip[0] + {1: 4, 2: 5, 3: 5}[L], mix(hip[1], fy, .5)); o = hide(q, [(*hip, r[0]), (*mix(hip, knee, .7), r[0] * .85), (*heel, r[1]), (fx - 1, fy - 1.5, r[1])], LEG[:2] if L == 3 else [(.05, .3), (.35, -.4)] if L == 2 else [], heat, .3 if far else -.35, crust=1 if L == 3 else .4, far=far, part='leg', great=HIND)
    (lay if far else part)(px, o); paw(px, q, fx - 1, round(fy), far=far)
WSLABS = {1: [(.35, 3.5, 4, 150)], 2: [(.2, 5, 5, 168), (.42, 6, 5.5, 160)], 3: [(.1, 7, 6, 170), (.28, 8, 8, 160), (.46, 8, 8, 150)]}
WSEEDS = {1: SEEDS[1], 2: SEEDS[2], 3: SEEDS[3]}
def wside(px, q):
    r = arms.rig(q); L = q.lv; k = r.up; g = late(q)
    for a in (r.near, r.far): back = (0, 1, 3)[L - 1] * g; a.sh = a.sh[0] - back, a.sh[1] + back * .5; m = mix(a.sh, a.kn, .5); a.el = mix(a.el, (m[0] - (3, 5, 7)[L - 1], m[1] + 2), g)
    x, y, w = r.trunk[-1]; breast = (x + 2, y + 3); r.way = lambda a, b: math.hypot(a - breast[0], b - breast[1]); heat = warm(q, r); tilt = {1: 1, 2: 2, 3: 2}[L] + (k > .5) + (k > .5 and L > 1); hx, hy = r.head
    away = (2, 6, 8)[L - 1] * g; f = r.far; f.sh, f.el, f.kn = ((x - away * d, y) for (x, y), d in ((f.sh, .5), (f.el, 1), (f.kn, 1))); f.tips = [(x - away, y) for x, y in f.tips]
    r.near.tips = [mix(p, u, 1 - clamp(g * 3)) for p, u in zip(r.near.tips, STIPS[L])] + r.near.tips[2:]
    r.tail = [(x0 + (x - x0) * mix(.73, 1, g), y, w) for x0 in (r.tail[0][0],) for x, y, w in r.tail]; skin(px, q, r, r.far, True); arm(px, q, r, r.far, True); wleg(px, q, r.legs[0][0], (r.legs[0][1][0] + (0, 1, 2)[L - 1], r.legs[0][1][1]), heat, True); end = tail(px, q, r.tail, 16, S[L].fin)
    C = crv(r.trunk + r.neck, 12); n = len(C) - 1
    if L > 1: tongues(px, q, [(C[round(u * n)], h, s) for u, h, s in ([(.12, 6, 1), (.3, 8, 2)] if L == 2 else [(.08, 8, 1), (.2, 11, 2), (.34, 13, 3)])])
    plates_ = slabs(px, q, C, WSLABS[L], r.way, k); lay(px, hide(q, C, WSEEDS[L], heat, -.2, raw=True, crust=2, great=GREAT.get(L)))
    wleg(px, q, *r.legs[1][:2], heat)
    p = S[L]; back = ears(px, q, p.ears, lambda a, b: (hx + a + 3, hy + b - 1), k, far=True, low=tilt * 3); up = skull(px, q, hx, hy, True, r.jaw, r.way, tilt); tips = ears(px, q, p.ears, lambda a, b: (hx + a, hy + b), k, low=tilt * 3); L == 1 and wicks(px, q, tips)
    skin(px, q, r, r.near); arm(px, q, r, r.near)
    return named(q, hx, hy, up, breast, C, end, plates_, (tips[-1], back[-1]), fist(r.near), fist(r.far), r.legs[1][1], r.trunk[0][:2], 8 * tilt)
FTIPS = {1: [(12.5, -15), (12.5, -9), (10, -5)], 2: [(15.5, -20.5), (16, -13.5), (12.5, -7)], 3: [(19.4, -26), (20, -17.5), (16.5, -10)]}
FEL = {1: (9.5, -8), 2: (12, -13), 3: (15, -18)}
FKN = {1: 8.5, 2: 11, 3: 14.5}
FTAIL = {1: [(4, -7, 2.4), (10, -6, 1.8), (15, -9, 1.1)], 2: [(3, -14, 2.8), (10, -11, 2.2), (17, -11, 1.6), (22, -17, 1)], 3: [(4, -17, 3.4), (13, -12, 2.8), (22, -12, 2), (28, -19, 1.2)]}      # in the air
def wfront(px, q):
    r = arms.rig(q); L = q.lv; k = r.up; top = r.head[1] - {1: 0, 2: 2, 3: 2}[L]; shut = 1 - late(q); low = (0, 1, 1)[L - 1] * shut * (1 - bump(q.t, 24, 34, 34, 40)); top += round(low); r.trunk = [(x, y + low * (i == 0) - 2 * shut * i, w * mix(.88, (.88, .76)[i], shut)) for i, (x, y, w) in enumerate(r.trunk)]
    for a in (r.near, r.far): a.sh = a.sh[0] * .95, a.sh[1] + 1; a.el = mix(a.el, (FEL[L][0] * a.s, FEL[L][1] - q.b), shut); a.tips = [mix(p, (a.s * x, y - q.b), shut) for p, (x, y) in zip(a.tips, FTIPS[L])]
    r.neck = [(0, r.trunk[0][1] - 1, r.trunk[0][2] * .75), (0, top + {1: 14, 2: 15, 3: 15}[L], (3, 2.8, 3.8)[L - 1])]; breast = (0, r.trunk[0][1] + 2); r.way = lambda a, b: math.hypot(a - breast[0], b - breast[1]); heat = warm(q, r)
    r.tail = [(x * mix(.72, 1, late(q)), y, w) for x, y, w in r.tail]; end = tail(px, q, r.tail, 18, F[L].fin); skin(px, q, r, r.far, True); skin(px, q, r, r.near)
    for hip, (x, y), far, kn in r.legs: lay(px, hide(q, [(*hip, 2.8), (*kn, 2.3), (x, y - 2, 1.7)], [], heat, .4 if far else .15, far=far, part='leg')); paw(px, q, x, round(y), True, far)
    for a, far in ((r.far, True), (r.near, False)): arm(px, q, r, a, far, only='up')
    lay(px, hide(q, r.trunk[::-1] + r.neck, [], heat, .0)); breast_(px, q, 0, r.trunk[0][1] + .5, r.trunk[0][2], heat)
    arm(px, q, r, r.far, True, only='low'); arm(px, q, r, r.near, only='low')
    for a in (r.near, r.far): (x, y), (u, v) = a.el, a.tips[0]; seam(px, q, (x + a.s, y + 4), (mix(x, u, .75), mix(y, v, .75)))
    tips = [ears(px, q, EARS[L], lambda a, c: (-a * s - 1 if s > 0 else a, top + c), k, s) for s in (1, -1)]; L == 1 and [wicks(px, q, e[-1:]) for e in tips]
    up = skull(px, q, 0, top, False, r.jaw, r.way)
    return named(q, 0, top, up, breast, crv(r.trunk[::-1] + r.neck, 12), end, [], (tips[1][-1], tips[0][-1]), fist(r.near), fist(r.far), r.legs[1][1], r.trunk[-1][:2])
def lift(q): return arms.lift(q) if q.w else 0
def shadow(q): return arms.shadow(q) if q.w else .5
def fire(px, q, P):
    """his blue fire, once. from the side five tongues out of one root, each its own way, that let go of him one after the other. from the front it comes toward us: a ball he spits, down the screen and growing, its tongues blown back to his jaws, and before it is down between his legs it bursts to all sides: never a beard that hangs from him"""
    L = q.lv; t = q.t % LOOP - 45
    if not 0 <= t < 19: return
    o = {}; x0, y0 = math.ceil(P.mouth[0]), round(P.mouth[1])
    if q.side:
        a = rad(P.aim); c, s = math.cos(a), -math.sin(a); long = (11, 19, 29)[L - 1]; tip = long * (1 - (1 - clamp(t / 9)) ** 2) + max(0, t - 9) * .8; root = 1.5 + long * .85 * ease(t, 8, 18); fat = (.8, 1.1, 1.4)[L - 1] * (1 - .5 * ease(t, 11, 19))
        for x in range(-6, 48):
            for y in range(-30, 24):
                u, v = x * c + y * s, -x * s + y * c + math.sin(x * .3 - t * .8) * .8 * clamp(x / 14); k = u / long; best = 0
                for n, (lean, start, far) in enumerate(((0, 0, 1), (.2, .18, .86), (-.17, .1, .74), (.1, .42, 1.04), (-.26, .4, .98))):      # five tongues out of one root, each its own way: thick in its first third, a hooked point; the outer ones start further on
                    a0, a1 = max(root, start * tip + ease(t, 9, 17) * long * .18 * n), far * tip
                    if not a0 <= u <= a1: continue
                    z = (u - a0) / max(1, a1 - a0); mid = lean * u * (1 + .25 * math.sin(t * .7 + n)) + (1 if lean > 0 else -1) * z * z * 1.2 * (n > 0); h = fat * (1.5, 1.35, 1.3, 1.1, 1.1)[n] * (.35 + z * 2.2 if z < .3 else 1.01 - ((z - .3) / .7) ** 1.3)
                    if abs(v - mid) <= max(h, .5): best = max(best, 1.15 - abs(v - mid) / max(h, .8) * .5 - k * .5 - .035 * max(0, t - 6))
                if best: o[x0 + x, y0 + y] = max(.25, best)
    else:
        R = (3, 4.6, 6.6)[L - 1] * (.4 + .6 * ease(t, 0, 8)) * (1 - ease(t, 8, 15)); fall = (2, 3.5, 5)[L - 1] * clamp(t / 10); cy = R * .5 + fall; tail = (4, 6.5, 9)[L - 1] * bump(t, 1, 6, 9, 14) + 1
        for x in range(-12, 13) if R > .8 else ():
            sway = x - math.sin(t * .8) * .8; i = math.floor(x / 2.6 + 40.5); peak = (.35 + .65 * noise(i, t // 3, 4)) * (1 - .7 * abs(x / 2.6 + 40.5 - i - .5)) * tail
            for y in range(-24, 24):
                v = y - cy; r = math.hypot(x, v) / R
                if v >= 0 and r > 1 + .18 * math.sin(x * 1.9 + t) or v < 0 and (abs(sway) > R * (1 + .06 * v) or -v > math.sqrt(max(0, R * R - x * x)) + peak) or y < -1: continue
                o[x0 + x, y0 + y] = max(.25, 1.22 - math.hypot(x * 1.05, v if v > 0 else v * .62) / R * .8 - .03 * max(0, t - 8))
        o.update({(x, y): .3 if q.coat in ('black', 'violet') else .1 for x, y in o if any(p not in o for p in ((x + 1, y), (x - 1, y), (x, y + 1)))})
        for n, a in enumerate((8, 172, 48, 134, -28, 206)[:2 + 2 * (L - 1)]):                                                                # it bursts: licks to all sides, each a point that flies before its own tail
            age = t - 8 - n % 3 * .8
            if 0 <= age < 9: far = R * .6 + (1.1, 1.7, 2.3)[L - 1] * (1 - .86 ** age) / .14; c, d = math.cos(rad(a)), math.sin(rad(a)); w = (1, 1.4, 1.9)[L - 1] * (1 - age / 10); l = (3, 4.5, 6.5)[L - 1] * (1 - age / 13); b = x0 - .5 + c * far, y0 + cy + d * far; o.update({p: .75 if age < 3 else .5 if age < 6 else .3 for p in tube([(*b, w), (b[0] + c * l * .5, b[1] + d * l * .5 - .6, w * .7), (b[0] + c * l, b[1] + d * l - 2, .3)], 'HH', n=6)})
    for x, y in [(x + 1, y) for x, y in o if (x + 1, y) not in o]:                                                                        # no holes: they would be closed in ink
        if all(any((x + a * n, y + b * n) in o for n in (1, 2)) for a, b in ((1, 0), (0, 1), (0, -1))): o[x, y] = .3
    px.update({p: light(q, *p, m, 'flame') for p, m in o.items()})
def limb(sh, w): return B(shoulder=sh, elbow=w.elbow, knuckle=w.wrist, tips=w.tips)
def fist(a): return B(shoulder=a.sh, elbow=a.el, knuckle=a.kn, tips=a.tips)
def named(q, hx, hy, up, breast, back, end, plates_, ear_, near, far, foot, hip, aim=0):
    L = q.lv; at = lambda p: (hx + p[0], hy + p[1] + up(hx + p[0])); f = lambda n: at(head_.SEAT[L][n])
    if q.side: eye, mouth, jaw = (at(((8, 6), (9, 6), (10, 6))[L - 1]),), at(((14, 10), (16, 11), (18, 11))[L - 1]), f('jaw')
    else: mouth = (hx - .5, hy + (16, 17, 19)[L - 1]); eye, jaw, aim = ((-5, hy + 6), (4, hy + 6)), mouth, -90
    return B(skull=(hx, hy), brow=f('crown') if q.side else (0, hy), eye=eye, mouth=mouth, jaw=jaw, nape=f('nape') if q.side else (0, hy + 4), breast=breast, back=back, plates=plates_, tail=end, ears=ear_, near=near, far=far, shoulder=near.shoulder, elbow=near.elbow, knuckle=near.knuckle, foot=foot, hip=hip, aim=aim)
def tone(q, px): t = ask(q, 'TONES', {}).get(q.coat); return {p: t.get(c, c) for p, c in px.items()} if t else px
def body(px, q):
    q.V = version(q.v); P = q.P = ((wside if q.side else wfront) if q.w else side if q.side else front)(px, q); ask(q, 'breath', fire)(px, q, P)
    f = ask(q, 'after'); f and f(px, q, P); low = [p[0] for p in px if -6 < p[1] <= 1] or [0]; q.low = min(low), max(low); px.update(tone(q, px))
def air(put, q, px, x, y):
    """px at a place of the body, x y as in P: it goes up with him"""
    put(px, x, 1, lift(q) - y + 1)
SETS = ((19, 0, 33), (32, 1, 33), (82, 0, 94), (82, 1, 94))                # the frames a fist comes down, whose, and till when it slides on with him
def crack(q, age, seed):
    """the crack a fist leaves in the grass, its middle at 0, 0 -> {px: heat}: it runs out, glows, goes out from its ends"""
    L = q.lv; life = (22, 30, 40)[L - 1]; n = (3, 4, 5)[L - 1]; long = (4.5, 7, 10.5)[L - 1] * min(1, .4 + age / 4) * (1 - .75 * ease(age, life * .5, life)); o = {}
    if age >= life: return o
    for i in range(n):
        a = 2 * math.pi * (i + .5 * noise(seed, i)) / n + seed; l = long * (.65 + .35 * noise(i, seed)); m = (math.cos(a - .35) * l * .5, math.sin(a - .35) * l * .24); e = (math.cos(a) * l, math.sin(a) * l * .45)
        for u, (p, r) in enumerate((((0, 0), m), (m, e))):
            for x, y in arms.line(p, r): o[x, y] = clamp(1.1 - age / life * 1.05 - .3 * u) if age > 2 else 1
    return {p: v for p, v in o.items() if v > .05}
def flat(put, q):
    t = q.t % LOOP
    if not q.w:
        a, b = q.low; m, r = (a + b) / 2, (b - a) / 2 + 1; put({(x, y): 'g' for x in range(-44, 45) for y in range(-3, 5) if ((x - m) / r) ** 2 + ((y - .5) / 3.4) ** 2 <= 1}, 0, 0)
    for at, who, still in SETS if q.w else ():
        age = (t - at) % LOOP
        if age > 40: continue
        u = types.SimpleNamespace(**vars(q)); u.t = min(at + age, still); r = arms.rig(u); a = (r.near, r.far)[who]; own = ask(q, 'trace')
        o = own(q, age, at + who) if own else {p: 'W' if v > .84 else 'y' if v > .47 else 'b' if v > .2 else 'n' for p, v in crack(q, age, at + who).items()}
        if o: put(tone(q, o), round(a.kn[0]) + 1, 0 if q.side and who else 1)
    f = ask(q, 'flat'); f and f(lambda px, x, y, up=0: put(tone(q, px), x, y, up), q, q.P)
def under(put, q): f = ask(q, 'under'); f and f(lambda px, x, y, up=0: put(tone(q, px), x, y, up), q, q.P)
FLAKE = ({(0, 0): 'k', (1, 0): 'k', (0, -1): 'n'}, {(0, 0): 'k', (1, 0): 'n', (1, -1): 'k', (2, 0): 'k'}, {(0, 0): 'k', (0, -1): 'k'})
def soot(put, q):
    """level 3: soot falls off him at rest, hot flakes out of the open wings"""
    far = 30 if q.side else 34
    def flake(age, s):
        wide = 46 <= (q.t - age) % LOOP < 74; x = (noise(s, 1) * 1.6 - .8) * far if wide else (-24 + 14 * noise(s, 1) if q.side else (1 if s % 2 else -1) * (13 + 5 * noise(s, 2))); up = (34 + 14 * noise(s, 3) if wide else 14 + 4 * noise(s, 3)) - age * (.7 if wide else .42)
        if up < 0 or age > (34 if wide else 44) + 10 * noise(s, 8): return
        hot = wide and age < 14 + 8 * noise(s, 5); px = {p: ('G' if age < 9 else 'H') if hot else c for p, c in FLAKE[s % 3].items()}; put(px, x + 2.2 * math.sin(age * .23 + s), 1, up)
    bits(q, [(4, 1), (22, 2), (80, 3), (48, 4), (50, 5), (53, 6), (57, 7), (61, 8), (66, 9), (70, 10)], 70, flake)
def over(put, q):
    if q.lv == 3 and ask(q, 'SOOT', True): soot(put, q)
    f = ask(q, 'over'); f and f(lambda px, x, y, up=0: put(tone(q, px), x, y, up), q, q.P)
class Coats(dict):
    """each version names its coats itself"""
    def get(s, v, d=None): return getattr(version(v), 'WEARS', d)
COATS_OF = Coats()
