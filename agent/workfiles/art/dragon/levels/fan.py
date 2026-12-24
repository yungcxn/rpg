"""fan.py: The Red Sun, drawn flat, shape on shape, back to front: one line of spines and red skin runs over all of him. DRAKE_LOOK=fan
px: x right, y down, feet at 0. limb: a lit tapered curve; web: skin between spines, each panel with its fold in shadow; draw(): a view and level out of them"""
from scene import *
import math
from skulls import curve
FORM = {2: Form(2, head=2), 3: Form(3, head=3)}
class Px(dict):
    def lay(s, own, ink='k'):                        # one closed shape over what is there
        if ink:
            for x, y in own:
                for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if q not in own: s[q] = ink
        s.update(own)
def limb(pts, lit='r', dark='w', edge=-.25, own=None):
    own = {} if own is None else own; line = curve(pts, 10); R = max(p[2] for p in pts) + 1; xs, ys = [p[0] for p in line], [p[1] for p in line]
    for y in range(math.floor(min(ys) - R), math.ceil(max(ys) + R) + 1):
        for x in range(math.floor(min(xs) - R), math.ceil(max(xs) + R) + 1):
            d, a, b, r = min((math.hypot(x - a, y - b) - r, a, b, r) for a, b, r in line)
            if d <= .05: own[x, y] = lit if -((x - a) * .5 + (y - b) * .85) / max(r, .6) > edge else dark
    return own
def stroke(a, b, bow=0, n=40):                       # the px of a bent line
    dx, dy = b[0] - a[0], b[1] - a[1]; mx, my = (a[0] + b[0]) / 2 - dy * bow, (a[1] + b[1]) / 2 + dx * bow; out = []
    for j in range(n + 1):
        t = j / n; p = tuple(round((1 - t) ** 2 * u + 2 * t * (1 - t) * m + t * t * v) for u, m, v in zip(a, (mx, my), b))
        if p not in out: out.append(p)
    return out
def inside(p, poly):
    x, y = p; c = False
    for (a, b), (d, e) in zip(poly, poly[1:] + poly[:1]):
        if (b > y) != (e > y) and x < (d - a) * (y - b) / (e - b) + a: c = not c
    return c
def off(p, a, b): n = math.hypot(b[0] - a[0], b[1] - a[1]) or 1; return abs((b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0])) / n
def web(roots, tips, cut=.3, fold=.6, lit='r', dark='w', spine='w', hook='s', out=2.5, bow=0, torn=(), core=0):
    """roots, tips: a spine each; cut: how deep the hem hangs in; fold: from where in a panel its shadow side begins; out: how far a spine stands over the hem; torn: panels with a tear; core: how far from the root all is dark; hook: its letter, or one a spine"""
    own = {}; roots = [roots] * len(tips) if isinstance(roots[0], (int, float)) else roots
    def hem(a, b, h, k): t = [j / 8 for j in range(9)]; m = ((a[0] + b[0]) / 2 * (1 - cut * 2) + h[0] * cut * 2, (a[1] + b[1]) / 2 * (1 - cut * 2) + h[1] * cut * 2); return [((1 - q) ** 2 * a[0] + 2 * q * (1 - q) * m[0] + q * q * b[0], (1 - q) ** 2 * a[1] + 2 * q * (1 - q) * m[1] + q * q * b[1]) for q in t]
    for k in range(len(tips) - 1):
        ra, rb, a, b = roots[k], roots[k + 1], tips[k], tips[k + 1]; h = ((ra[0] + rb[0]) / 2, (ra[1] + rb[1]) / 2); e = hem(a, b, h, k)
        if k in torn: e = e[:4] + [tuple(u + (v - u) * .34 for u, v in zip(e[4], h))] + e[5:]
        poly = [ra] + e + [rb]; xs, ys = [p[0] for p in poly], [p[1] for p in poly]
        for y in range(math.floor(min(ys)), math.ceil(max(ys)) + 1):
            for x in range(math.floor(min(xs)), math.ceil(max(xs)) + 1):
                if inside((x + .01, y + .02), poly): u, v = off((x, y), ra, a), off((x, y), rb, b); f = fold[k] if isinstance(fold, (tuple, list)) else fold; own[x, y] = lit if u / (u + v + 1e-6) < f and math.hypot(x - h[0], y - h[1]) >= core else dark
    for k, (r, t) in enumerate(zip(roots, tips)):
        n = math.hypot(t[0] - r[0], t[1] - r[1]) or 1; e = (t[0] + (t[0] - r[0]) / n * out, t[1] + (t[1] - r[1]) / n * out); line = stroke(r, e, bow if not isinstance(bow, (tuple, list)) else bow[k])
        for p in line: own[p] = (hook[k] if len(hook) > 1 else hook) if math.hypot(p[0] - r[0], p[1] - r[1]) > n - .6 else spine
    return own
def grid(s): return {(x, y): c for y, r in enumerate(s.split()) for x, c in enumerate(r) if c != '.'}
def at(g, dx, dy, flip=False): return {((-x if flip else x) + dx, y + dy): c for (x, y), c in g.items()}
HEAD = {('side', 3): grid("""
...kkkkk...........
.kkrrrrrkkk........
krrrrrrrrrrkkk.....
krkkkkrrrrrrrrkkk..
krwkWokkrrrrrrrrrk.
kwwwkkkwwrrrrrrkrrk
kwwwwwwwwwwwwrrrrrk
kwwwwwkWkkWkwwwwwwk
.kwwwkoookkkWkkWkWk
.kwwwkkoookkkkkkkWk
.kwwwwkkWkkWkkkWkk.
..kwwwwwwkkkkkkWk..
...kkwwwwwwwwwwwk..
.....kkkkkkkkkkk..."""), ('side', 2): grid("""
...kkkk.........
.kkrrrrkk.......
.krrrrrrrkkk....
krrkkkrrrrrrkkk.
krwwookrrrrrrrrk
kwwwwkwwwwrrrkrk
kwwwwwwwwwwwwwrk
.kwwwkWkkWkwkWwk
.kkwwwwwwwwkkkWk
...kkwwwwwwwk.k.
.....kkkkkkk...."""), ('front', 3): grid("""
...kk.....kk...
..kwwkkkkkwwk..
.kwwwwrrrwwwwk.
.kwwwwwrwwwwwk.
kkkkwwrrrwwkkkk
kooWkwrrrwkWook
.kkookrrrkookk.
...kkwrrrwkk...
...kwwrrrwwk...
...kwrrrrrwk...
...kwrrrrrwk...
...kkwrrrwkk...
...kWkkkkkWk...
...kWkwwwkWk...
....kkwwwkk....
.....kkkkk....."""), ('front', 2): grid("""
...kkkkkkk...
.kkwwrrrwwkk.
.kwwwrrrwwwk.
kkkkwrrrwkkkk
kookwrrrwkook
.kkookrkookk.
...kwrrrwk...
...kwrrrwk...
...krrrrrk...
...kkrrrkk...
...kWkkkWk...
....kwwwk....
.....kkk.....""")}
FOOT = {'side': grid("""
.........
krrrrrkk.
krrrrrrrk
kwswwswsk
.kskkskk."""), 'front': grid("""
.......
krrrrwk
krrrrwk
ksrswsk
.kskskk""")}
def ease(a, b, k): return [tuple(u + (v - u) * k for u, v in zip(p, q)) for p, q in zip(a, b)]
def fold(a, b, k): a = a + [a[-1]] * (len(b) - len(a)); return ease(a, b, k)
def up(pts, y): return [(p[0], p[1] - y, *p[2:]) for p in pts]
SIDE = {3: dict(thook='rsss', wtorn=(), ftorn=(1,), fcut=.17,
    tail=[(-8, -16, 4.6), (-16, -9, 3), (-23, -10, 2.1), (-26, -17, 1.1)], fan=(-26, -15), fan0=[(-20, -25), (-24, -29), (-28, -27), (-29, -20)], fan1=[(-17, -30), (-22, -36), (-28, -32), (-29, -21)],
    body=[(-8, -17, 4.6), (-1, -21, 5.6), (5, -19, 5.4), (6, -25, 3.6), (9, -29, 3), (14, -28, 2.6)], far=[(1, -14, 3.2), (6, -9, 2.2), (2, -4, 1.4)], farfoot=(1, -4), near=[(-8, -15, 4.6), (-2, -10, 2.7), (-7, -4, 1.6)], foot=(-9, -4),
    arm=[(3, -20, 2.4), (-2, -21, 1.8), (-7, -25, 1.2)], wing=(-7, -25), wing0=[(-9, -31), (-17, -28), (-20, -20), (-9, -13)], wing1=[(-11, -32), (-18, -27), (-21, -19), (-9, -13)], lit=[1, .5, 0], wcut=.19, whook='ssrr',
    frill=(13, -26), frill0=[(1, -36), (-3, -34), (-3, -31), (-6, -29), (-3, -26), (-3, -23), (2, -20)], frill1=[(11, -43), (2, -42), (-4, -39), (-9, -31), (-9, -22), (-3, -14), (7, -10)], fbow=[.1, .1, .1, .1, .08, .05, 0], fhook='sssssss', flit=[1, 1, 1, .9, .8, .8], core=5,
    head=(12, -34), horn=[(16, -32, 1.6), (10, -36, 1.3), (3, -38, .4)]), 2: dict(thook='rss', wtorn=(), ftorn=(1,), fcut=.18,
    tail=[(-8, -12, 4.2), (-15, -6, 2.6), (-21, -6, 1.8), (-24, -11, 1)], fan=(-23, -9), fan0=[(-19, -15), (-24, -19), (-27, -14)], fan1=[(-17, -16), (-23, -21), (-28, -15)],
    body=[(-8, -13, 4.2), (-1, -16, 5), (4, -15, 4.6), (6, -20, 3.2), (9, -23, 2.7), (13, -23, 2.4)], far=[(1, -11, 2.8), (5, -7, 2), (2, -3, 1.3)], farfoot=(0, -4), near=[(-7, -12, 4.2), (-2, -7, 2.5), (-7, -3, 1.5)], foot=(-9, -4),
    arm=[(3, -15, 2.2), (-2, -16, 1.7), (-6, -20, 1.2)], wing=(-6, -20), wing0=[(-9, -26), (-18, -23), (-20, -16), (-12, -10)], wing1=[(-9, -26), (-18, -24), (-21, -16), (-12, -10)], lit=[.6, .35, 0], wcut=.27, whook='ssrr',
    frill=(12, -21), frill0=[(2, -30), (-1, -27), (-3, -23), (0, -19), (5, -15)], frill1=[(7, -36), (-1, -34), (-6, -26), (-3, -17), (5, -11)], fbow=[.1, .1, .1, .08, .05], fhook='sssss', flit=[1, 1, .85, .6], core=5,
    head=(9, -28), horn=[(12, -27, 1.4), (7, -30, 1.1), (1, -31, .4)])}
FRONT = {3: dict(thook='sss', plates=(-14, -11, -8), wtorn=(), ftorn=(1, 3), fcut=.18,
    tail=[(4, -11, 4), (12, -4, 3), (18, -3, 2.2), (23, -5, 1.2)], fan=(21, -4), fan0=[(20, -9), (26, -11), (28, -5)], fan1=[(20, -10), (27, -13), (29, -5)],
    arm=[(6, -17, 2.8), (13, -20, 1.9), (18, -28, 1.4)], wing=(18, -28), wing0=[(20, -34), (28, -29), (28, -19), (22, -12), (9, -9)], wing1=[(21, -33), (29, -27), (29, -18), (22, -11), (9, -9)], lit=[1, .7, .5, 0], wcut=.27, whook='sssrr',
    leg=[(5, -11, 4), (9, -7, 2.8), (7, -4, 2)], foot=(4, -4), body=[(0, -18, 7), (0, -10, 5)],
    frill=(1, -23), frill0=[(9, -34), (12, -31), (14, -26), (13, -20), (8, -13)], frill1=[(13, -43), (22, -38), (28, -27), (23, -15), (12, -7)], fbow=[-.08, -.1, -.08, .06, .08], fhook='sssss', flit=[1, 1, .85, .8], core=6.5,
    head=(-7, -32), horn=[(4, -30, 1.7), (9, -34, 1.4), (9, -40, .4)]), 2: dict(thook='sss', plates=(-9, -6), wtorn=(), ftorn=(1,), fcut=.2,
    tail=[(4, -9, 3.4), (11, -3, 2.4), (18, -3, 1.6), (22, -5, .8)], fan=(20, -4), fan0=[(18, -8), (23, -10), (26, -5)], fan1=[(17, -9), (23, -11), (27, -5)],
    arm=[(5, -14, 2.6), (11, -15, 1.8), (15, -21, 1.3)], wing=(15, -21), wing0=[(17, -27), (25, -21), (24, -10), (10, -5)], wing1=[(18, -27), (25, -20), (24, -10), (10, -5)], lit=[.8, .45, 0], wcut=.27, whook='ssrr',
    leg=[(5, -9, 3.6), (8, -6, 2.6), (7, -3, 1.8)], foot=(4, -4), body=[(0, -14, 6), (0, -8, 4.4)],
    frill=(1, -16), frill0=[(9, -25), (12, -20), (11, -14), (7, -9)], frill1=[(12, -31), (20, -25), (20, -13), (11, -6)], fbow=[-.08, -.1, -.05, .08], fhook='ssss', flit=[1, 1, .8], core=5.5,
    head=(-6, -23), horn=[(4, -21, 1.4), (8, -24, 1.1), (8, -30, .4)])}
def draw(view, lv, a, b, c, y):                      # a frill, b wing and sail, c tail fan: 0 folded to 4 open; y the chest's breath
    p = Px(); front = view == 'front'; J = (FRONT if front else SIDE)[lv]; w = lambda n, k: fold(J[n + '0'], J[n + '1'], min(k / 4, 1.06))
    def lay(own, ink='k'):
        p.lay(own, ink)
        if front: p.lay({(-x, q): {'r': 'r'}.get(m, m) for (x, q), m in own.items()}, ink)
    fan = web(J['fan'], w('fan', c), .22, .6, hook=J['thook'], out=1.5); tail = limb(J['tail'])
    if front: p.lay(fan); p.lay(tail); lay(web(up([J['wing']], y)[0], up(w('wing', b), y), J['wcut'], J['lit'], spine='r', hook=J['whook'], out=1.5, torn=J['wtorn'])); lay(limb(up(J['arm'], y)))
    else: p.lay(web(up([J['wing']], y)[0], up(w('wing', b), y), J['wcut'], J['lit'], spine='r', hook=J['whook'], out=1.5, torn=J['wtorn'])); p.lay(fan); p.lay(tail)
    if front: lay(limb(J['leg'])); lay(at(FOOT['front'], *J['foot']), None); chest = limb(up(J['body'], y), edge=-.45); p.lay({(x, q): 'w' if (q + y) in J['plates'] and abs(x) < 4 else m for (x, q), m in chest.items()})
    else:
        p.lay(limb(J['far'], 'w', 'w')); p.lay({q: {'r': 'w', 's': 'u'}.get(m, m) for q, m in at(FOOT['side'], *J['farfoot']).items()}, None); p.lay(limb([J['body'][0], *up(J['body'][1:], y)])); p.lay(limb(J['near'])); p.lay(at(FOOT['side'], *J['foot']), None)
        p.lay(limb(up(J['arm'], y)))
    lay(web(up([J['frill']], y)[0], up(w('frill', a), y), J['fcut'], J['flit'], bow=J['fbow'], hook=J['fhook'] if a > 1 else 'swswsws'[:len(J['fhook'])], out=1.5, core=J['core'] * (.45 + .55 * min(1, max(a, 0) / 3)), torn=J['ftorn'])); lay(limb(up(J['horn'], y), 's', 'u')); p.lay(at(HEAD[view, lv], J['head'][0], J['head'][1] - y), None)
    return p
def paint(px, F, S, dep, lv, i, P, view):
    a, b, c = P.st or (0, 0, 0); px.clear(); px.update(draw('front' if view in ('front', 'back') else 'side', lv, a, b, c, int(i % 8 in (2, 3, 4, 5))))
def beat(t):                                         # he draws the frill in, throws it open, it trembles, he folds it slowly
    t %= 144
    return 0 if t < 34 else -1 if t < 41 else 2 if t < 43 else 5 if t < 47 else 3 if t < 50 else 5 if t < 53 else 3 + t // 3 % 2 if t < 68 else 4 if t < 98 else 3 if t < 105 else 2 if t < 112 else 1 if t < 121 else 0
def live(me): t = me.c.t; me.st = tuple(round(beat(t - d) * (.8 if d else 1)) for d in (0, 5, 10))
