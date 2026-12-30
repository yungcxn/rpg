# set_DK_15.py: the gate he took: a city's gate of planks and iron hangs on his back as his cape; standing, both leaves of level 3 swing round him and shut
from parts3_DK_14 import *
NAME = 'the gate he took'
LINE = "He tore out a city's gate and wears it as his cape."
LEVELS = ('A broken leaf of the gate drags behind him and keeps slipping; he heaves it up again.',
          'A whole leaf, iron, ring and all. He sets it down behind him, and somebody still knocks on it.',
          'Both leaves, with iron spikes on top. When he stops they shut round him, and his eyes look out of the hatch.')
# the city's walls, in iron: merlons, then a gate tower, then three towers with light in their windows
CROWN = {1: '''
Wyb.Wyb.ybn.bbn
yyb.yyb.ybn.bbn
yyyyybbbbbbbbnn
.ykbbkbbkbbkbn.
.ybbbbbbbbbbnn.
.sosososososou.
.nnnnnnnnnnnkk.''', 2: '''
.....W.yb.n....
.....Wyybbn....
Wyb..yysobn.bbn
yyb..yysobn.bbn
yyyybyybbbnbbnn
.ykbbyybbbnbkn.
.ybbbbbbbbbbnn.
.sosososososou.
.nnnnnnnnnnnkk.''', 3: '''
......W.y.n......
......yybbn......
W.yb..ysobn..b.bn
yybb..ysobn..bbbn
ysob..yybbn..bson
ysob..ybkbn..bson
yybb..yskon..bbnn
yybbyyyskobbbbbnn
.ybbbbbbbbbbbbnn.
.sWssososososouu.
.nnnnnnnnnnnnkkk.'''}
CX0 = {1: -8, 2: -8, 3: -9}
WOOD = 'uwu'
def leaf(W_, H_, cor, top, side=1, lamp=0, bands=(.2, .74), dark=0, hatch=None, low=lambda x: 0, per=4):
    # a leaf W_ by H_ laid between its corners a b (above) c d (below); top(x): how much of it is missing above at x px from its outer edge; side 1: it meets the other at its right edge
    def tone(u, v, X, Y):
        x = (u if side > 0 else 1 - u) * W_; y = v * H_; t0 = top(x)
        if y < t0 or y > H_ - low(x): return None
        if hatch and hatch(X, Y): return None
        inner = W_ - x
        for i, b in enumerate(bands):
            c = b * H_
            if abs(y - c) < 1.6 and y - t0 > .5:
                if abs(y - c) < .8 and (x + 1) % per < 1: return 'y' if not dark else 'b'
                return ('b' if y < c - .5 else 'n') if not dark else 'n' if y < c else 'k'
        if y - t0 < 1.1 or y - t0 < 2.1 and dark == 0: return ('b' if y - t0 < 1.1 else 'n') if not dark else 'n'
        if x < 1: return 'o' if side > 0 and not dark else 'w'
        if inner < 1 and lamp and not dark: return 's' if side > 0 else 'o'
        if inner < 1: return 'o' if side < 0 and not dark else 'w'
        k = int(x // per)
        if x % per < 1: return 'so'[(int(y) // 3 + k) % 2] if lamp and .46 < v < .8 and k % 2 else 'k'
        if dark: return 'wwk'[int(x % per) - 1] if dark < 2 else 'wkk'[int(x % per) - 1]
        g_ = (int(y) * 7 + k * 5) % 11                # grain
        return 'uuw'[int(x % per) - 1] if g_ else 'w'
    return patch(quad(*cor), tone, 90, 90)
def arch(W_, deep): return lambda x: deep * (max(0, 1 - x / W_)) ** 1.8
def jag(*tops): return lambda x: tops[min(len(tops) - 1, max(0, int(x // 4)))] + (.7 if x % 4 > 2 else 0)
def turned(cx, cy, w, h, lean, sx=1.):                # corners of a leaf that hangs at cx, cy (the middle of its upper edge) and leans by an angle
    c, s = math.cos(lean), math.sin(lean); f = lambda x, y: (cx + (x * c - y * s) * sx, cy + x * s + y * c); return f(-w / 2, 0), f(w / 2, 0), f(-w / 2, h), f(w / 2, h)
SPIKE = ('.W. .W. yyb yyb ybn .n. .b. .n.', '.W. .W. yyb ybn .n. .b. .n.', '...W .yyb .ybn .bn. .n.. .b.. .n..')
def spiked(q, xs, bent=None):                         # iron spearheads out of the upper edge of a leaf; one is bent
    o = {}
    for i, x in enumerate(xs):
        t_ = min((y for a, y in q if a == x), default=None)
        if t_ is not None: g = SPIKE[2 if i == bent else i % 2]; o |= rows(x - 1, t_ - len(g.split()) + 1, g)
    return stack(o, q)
def torn(q, y, way):                                  # a hinge broken off short: a stub of iron, longer it is the handle of a pan
    x = (max if way > 0 else min)(a for a, b in q if b == y); g = rows(0, -1, 'by. bbn nnk'); g = g if way > 0 else {(-a, b): c for (a, b), c in g.items()}
    return stack(q, move(g, x, y))
def knocker(x, y, up=0, big=1):                        # the brass ring: up 1 it is lifted, ready to fall
    return rows(x - 2, y, ('.sWo. .n.n. s...o s...u .oou.', '.sWo. sn.no s...u .oou.')[up] if big else ('.so. s..u .ou.', 'sso. .ou.')[up])
HOLDS = '''
....bbnnnnnk....
.bbbbnnnnnnknnn.
bbnkbnnnnnkkknnk
bnk.bnnnnnkk.knk
bn..bnnnnnkk..nk
oo..bnnnnnkk..ou
....uuuuuuww....
....bnnnknnk....
....bnk..nnk....
....bnk..nnk....
....bnn..nnk....
....kkk..kkk....'''
def man(fr, lv, t, sx=0):                             # the king under it: mail, a belt, the two hinge straps of the gate over his shoulders
    r = fr.dir == 'right'; b = fr.bob; lg = legs(fr, 'n', 'k', 'b', 'n')
    if fr.dir == 'up' and lv == 3 and fr.act == 'idle': return rim(rows(-8, -11, HOLDS))
    tr = {(x, y): ('bnnnnk' if r else 'bnnnnnkk')[x + (3 if r else 4)] for y in range(-10 + b, -2) for x in range(-3 if r else -4, 3 if r else 4)}
    for (x, y) in list(tr):
        if (x + y) % 2 == 0 and y < -5: tr[x, y] = 'b' if x < 1 else 'n'
    for x in range(-4, 4):
        if (x, -5 + b) in tr: tr[x, -5 + b] = 's' if x in (-1, 0) else 'u'
    if not r:
        for x in (-3, 2): tr |= {(x, y + b): 'u' if x < 0 else 'w' for y in range(-10, -5)}
    arms_ = [arm(fr, 1, 'b', 'n', 'oo', y=-9 + b, n=5)] if r else [arm(fr, -1, 'b', 'n', 'oo', y=-9 + b, n=4), arm(fr, 1, 'n', 'k', 'ou', y=-9 + b, n=4)]
    return stack(lg, tr, *arms_)
def slip(t): return keyed(t, ((0, 0), (4, 0), (12, 2), (14, 2), (16, -1), (18, 0)))
KNOCK = (8, 11)
def knocked(t): return any(t in (k, k + 1) for k in KNOCK)
def furrow(fr, t, x, y, lv, life=8):                  # the corner scratches the ground open: a torn line, clods beside it
    g = {}
    for a in range(0, life):
        n = (t - a) % 4
        if fr.dir == 'right': g |= onto(fr, t, a, rows(x - 3, y, ('wwuwww ..kk.u', 'wwkwuw u.....', '.wwww. ...kk.', 'wuwwww .k..kk')[n] if a < 5 else ('.ww... ......', '..wuw. ......')[n % 2]))
        elif fr.dir == 'up' and a < 2: g |= onto(fr, t, a, rows(x - 1, y - 1, ('.w. uw. .w. .w. .wu ..w', 'w.. .w. .wu .w. uw. .w.')[n % 2] if a == 0 else ('.w. ... .w. .w. ... .w.', '.w. .w. ... .wu ... ...')[n % 2]))
    return g
def crumb(t, t0, x, y, seed=0):                       # dust that falls from the wood
    a = (t - t0) % N; return rows(x + (a > 3), round(y + a * a * .32), ('su', 'su .w', 's. uw', 'u. .w')[min(3, a // 2)]) if a < 8 else {}
def dress(fr, level, t):
    lv, d, b, w = level, fr.dir, fr.bob, fr.act == 'walk'
    if d == 'left': return turnq(dress(at(fr.act, 'right', t), lv, t))
    r = d == 'right'; hd = headpx(fr); M = man(fr, lv, t); g, gl = {}, {}; bl = late(fr, t, 2) if w else 0
    C = crown(CROWN[lv], fr, t, x0=CX0[lv] - r + 1, k=.08, wide=99, over='bon' if lv < 3 else 'bou')
    sw = SWING[(fr.i - 1) % 6] if w else 0
    if lv == 1:
        s = 0 if w else slip(t); top = jag(6, 1, 4, 9, 3, 0); top2 = jag(0, 3, 9, 4, 1, 6)
        if r: q = leaf(8, 21, turned(-6, -19 + s + bl, 8, 21, .5 + .02 * sw), jag(4, 0, 6), 1, bands=(.36, .78)); body = stack(q, M, hd)
        elif d == 'down': q = leaf(22, 23, turned(1, -21 + s + bl, 22, 23, -.2 + .025 * sw), top, 1, bands=(.4, .8), low=lambda x: 6 if x < 4 else 3 if x < 8 else 0); q |= knocker(12 + (sw > 0), -8 + round(s) + bl); body = stack(q, M, hd)
        else: q = leaf(22, 23, turned(-1, -16 + s + bl, 22, 23, .2 - .025 * sw), top2, 1, bands=(.4, .8), low=lambda x: 3 if 14 < x < 19 else 0); q |= knocker(-9 - (sw > 0), -4 + round(s) + bl); body = stack(M, hd, q)
        cx, cy = (-16, 1) if r else (13, 1) if d == 'down' else (-15, 7)
        if w: g = furrow(fr, t, cx, cy + 1, lv)
        elif 15 <= t < 21: gl = puff(cx + 2, cy, (t - 15) / 6, 1) | puff(cx - 2, cy, (t - 15) / 6, -1)
    elif lv == 2:
        j = 0 if w else -1 if t in KNOCK else 0; up = 0 if w else 1 if any(t in (k - 2, k - 1) for k in KNOCK) else 0; top = arch(24, 8)
        lean = .035 * sw
        if r: q = leaf(9, 28, turned(-6, -25 + bl, 9, 28, .3 if w else .06), arch(9, 5), -1, bands=(.22, .5, .82), per=3); body = stack(q, M, hd)
        elif d == 'down': q = leaf(24, 28, turned(0, -26 + bl + j, 24, 28, lean), top, 1, bands=(.3, .82)); body = stack(q, M, hd)
        else: q = leaf(24, 28, turned(-1, -20 + bl + j, 24, 28, -lean), top, -1, bands=(.3, .82)); q |= knocker(-1 - sw // 2, -8 + bl + j, up); body = stack(M, hd, q)
        cx, cy = (-13, 3) if r else (0, 0) if d == 'down' else (-12, 9)
        if w and d != 'down': g = furrow(fr, t, cx, cy, lv) | (furrow(fr, t, 10, cy, lv) if d == 'up' else {})
        if not w:
            for i, k in enumerate(KNOCK): gl |= crumb(t, k, 11 - 3 * i if not r else -12 + 2 * i, -20 if d != 'up' else -13) | crumb(t, k + 1, -11 if not r else -9, -12)
    else: return shut(fr, t, M, hd, C) if not w else opened(fr, t, M, hd, C, bl, sw)
    return done({**body, **C}, fr, glow=gl, ground=g)
def opened(fr, t, M, hd, C, bl, sw):
    r = fr.dir == 'right'; d = fr.dir; f = .03 * sw; g = {}
    if r:
        q = leaf(10, 28, turned(-7, -24 + bl, 10, 28, .34), arch(10, 5), -1, 1, bands=(.22, .5, .82), per=3); q = torn(spiked(q, (-10, -6)), -10, -1); body = stack(q, M, hd); g = furrow(fr, t, -16, 2, 3) | furrow(fr, t, -13, 5, 3)
    else:
        y0 = -27 if d == 'down' else -20; L = leaf(15, 28, ((-16, y0 + bl + f * 9), (-1, y0 + bl), (-15, y0 + 28 + f * 9), (-1, y0 + 28)), arch(15, 9), 1, 1, bands=(.36, .84)); R = leaf(15, 28, ((0, y0 + bl), (15, y0 + bl - f * 9), (0, y0 + 28), (14, y0 + 28 - f * 9)), arch(15, 9), -1, 1, bands=(.36, .84))
        q = torn(spiked({**L, **R}, (-14, -9, 8, 13), 3 if d == 'down' else 0), y0 + 11, 1 if d == 'down' else -1)
        if d == 'up': q |= knocker(-5, y0 + 13 + bl) | knocker(4, y0 + 13 + bl); body = stack(M, hd, q); g = furrow(fr, t, -15, 9, 3) | furrow(fr, t, 13, 9, 3)
        else: body = stack(q, M, hd)
    return done({**body, **C}, fr, ground=g)
def ajar(t): return keyed(t, ((0, 0), (7, 0), (12, 4), (14, 4), (15, 0)))      # the leaves open a hand wide and slam
def fingers_(x, y, way): return rows(x if way > 0 else x - 3, y, 'kkkk koos kouu koou kkkk' if way > 0 else 'kkkk soou uuuk oouk kkkk')     # his hand round the edge of a leaf
def shut(fr, t, M, hd, C):
    d = fr.dir; r = d == 'right'; o = round(ajar(t)); g, gl = {}, {}; jolt = -1 if t == 15 else 0; br = 1 if 3 <= t % 12 < 9 else 0
    face = {p: {'o': 'u', 'u': 'w', 'w': 'k'}.get(c, c) for p, c in hd.items()}; f1 = lambda x: 6 * max(0, 1 - x / 16) ** 1.2     # a pointed arch, square below: a barrel has round shoulders
    if d == 'up':
        q = leaf(16, 28, ((-16, -24), (-1, -24), (-16, 4), (-1, 4)), f1, 1, 1, bands=(.36, .84), dark=1) | leaf(16, 28, ((0, -24), (15, -24), (0, 4), (15, 4)), f1, -1, 1, bands=(.36, .84), dark=1)
        for (x, y), c in list(q.items()):             # what is lit in there shines on the inside of the wood
            k = math.hypot((x + .5) / (10 + o), (y + 7) / 11)
            if k < 1 and c in 'wk': q[x, y] = {'w': 'u', 'k': 'k'}[c]
        q = torn(spiked(q, (-14, -9, 8, 13), 0), -12, -1); body = stack(q, M, hd)
    elif r:
        hatch = lambda x, y: 0 <= x <= 5 and -14 <= y <= -10; e = 7 + o // 2
        q = leaf(21, 29, ((-14, -26), (e, -26), (-14, 3), (e, 3)), (lambda x: 6 * max(0, 1 - x / 12) ** 1.2), 1, 0, bands=(.29, .84), hatch=hatch); q = torn(spiked(q, (-12,)), -13, -1)
        body = stack(hd, q) | {(x, y): face.get((x, y), 'k') for x in range(0, 6) for y in range(-14, -9)} | eyes(fr)
        body |= {(x, -9): 'n' for x in range(-1, 7)} | rows(4 + o // 2, -6, 'kkk koo kou koo kkk' if o else '...') | knocker(-2, -6, 0, 0) | {(e, y): 's' if y % 4 else 'W' for y in (*range(-8, -6), *range(0, 4))}
    else:
        hatch = lambda x, y: -6 <= x <= 5 and -14 <= y <= -10; low = o * .4
        L = leaf(16, 28, ((-16, -26), (-1 - o, -26 + low), (-16, 2), (-1 - o, 2 + low)), f1, 1, 0, bands=(.3, .84), hatch=hatch); R = leaf(16, 28, ((0 + o, -26 + low), (15, -26), (0 + o, 2 + low), (15, 2)), f1, -1, 0, bands=(.3, .84), hatch=hatch)
        body = stack(rows(-6, 2, 'bbbn....bnnn bnnn....nnnk'), torn(spiked({**L, **R}, (-14, -9, 8, 13), 3), -13, 1)) | {(x, y): face.get((x, y), 'k') for x in range(-6, 6) for y in range(-14, -9)}
        body |= {(x, -9): 'n' for x in range(-6 - o // 2, 6 + o // 2)} | {(x, y): 'bn'[x > 0] for x in (-7, 6) for y in range(-14, -8)} | eyes(fr)
        for y in range(-8, 3):
            for x in range(-max(1, o), max(1, o)): body[x, y] = ('W' if y % 5 == 1 else 's') if o == 0 else 'k' if abs(x + .5) < 2 and o > 3 else 'W' if abs(x + .5) > o - 1 else 's'
        body |= fingers_(-4 - o, -7, 1) | fingers_(3 + o, -7, -1) if o else knocker(-8, -8) | knocker(7, -8)
        if o > 1: g = pool(6, 10, o, .8)
    if d != 'up' and 15 <= t < 21:
        a = (t - 15) / 6; gl = puff(12 if not r else 8, 2, a, 1) | puff(-13 if not r else -10, 2, a, -1)
    return done({**body, **move(C, 0, jolt)}, fr, glow=gl, ground=g)
