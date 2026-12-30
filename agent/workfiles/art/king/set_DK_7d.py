# set_DK_7d.py: the light his crown breaks: the king of DK_7 in the dark; the great cut stone of his crown breaks the light into one joined fan of colours that lies on the grass and runs over him as it turns
from parts5_DK_7b import *
NAME = 'the light his crown breaks'
LINE = 'The stone in his crown breaks the light into its colours, and they sweep round him over the grass.'
LEVELS = ('a cut stone in the crown throws one slim fan of three colours over his cape and the grass; it opens and closes like a breath', 'one full fan of all the colours sweeps round him like the beam of a lighthouse, over his cape in front and away behind his back',
          'the crown itself is cut glass and throws two broad fans that turn round him; when he stands they run together before him, the colours melt into white and gold and he stands there in full red and gold, then they open again')
STONE = {1: '''
......s.......
......s.......
.s....so....s.
.s...yWWb...o.
.s..yWWebp..o.
.ss.WWeebp.oo.
.Wss.eebp.ooU.
.Wsssobpoooou.
.sssssooooouu.''', 2: '''
.......s.......
.......s.......
......yWb......
s....yWWbb....s
s...yWWeebp...o
s...WWWeebp...o
ss..eWeebbp..oo
sss..eebbp..ooo
Wssss.ebp.ooooo
Wssssssboooooou
.sssssssoooouu.''', 3: '''
........W........
........y........
.......yWb.......
W..y..yWWbb..y..b
y..y.yWWeebp.b..b
y..W.WWWeebp.b..p
yW.W.eWeebbp.b.bp
.yWWy.eebbp.bbbp.
.yWWWy.ebp.bbbbp.
.yWWyyb.b.bbbbbp.
.eyWWyyebbbbbpin.
..sWsWsWosososo..'''}
STONE = {k: v.replace('U', 'u') for k, v in STONE.items()}
TAU = 2 * math.pi; FRONT_ = TAU / 4
BANDS = {1: (('r', .8), ('s', 1.2), ('y', 1.)), 2: (('r', .8), ('o', 1.1), ('s', 1.3), ('l', 1.1), ('y', 1.3), ('b', 1.), ('p', .7))}; BANDS[3] = BANDS[2]
SHADE = {'r': 'w', 'o': 'u', 's': 'o', 'l': 'g', 'y': 'b', 'b': 'n', 'p': 'n', 'W': 'y'}
def stained(c, h): return 'k' if c == 'k' else SHADE[h] if c in 'nwup' else h      # a px of his in the light of one colour: his folds stay
def band(level, f, melt=0):                           # f -1..1 across the fan -> its colour; melt: white and gold run out from the middle
    if abs(f) < 1.05 * melt: return 'W' if -.42 * melt < f < .56 * melt or -.86 * melt < f < -.64 * melt else 's'
    bs = BANDS[level]; u = (f + 1) / 2 * sum(w for _, w in bs)
    for c, w in bs:
        u -= w
        if u <= 0: return c
    return bs[-1][0]
FLAT = .5                                             # the grass is seen from above: what lies on it is half as high as it is wide
def fan(level, a, root, wide, far, melt=0):           # one joined fan on the grass from his feet out to where a points: root and wide are half its breadth at his feet and at its far end
    o = {}; ca, sa = math.cos(a), math.sin(a)
    for x in range(-32, 32):
        for y in range(-18, 19):
            X, Y = x + .5, (y - .5) / FLAT; s, d = X * ca + Y * sa, Y * ca - X * sa
            if s < 0: continue
            f = d / (root + (wide - root) * s / far)
            if abs(f) < 1 and s < far * (.86 - .2 * f) and math.hypot(s, d) < max(30, far * .95): o[x, y] = band(level, f, melt)
    return o
def fans(level, t, walk):                             # [(where it points, root, wide, far)], and how far they have melted into one
    if level == 1:
        k = .5 - .5 * math.cos(TAU * t / N * (2 if walk else 1)); return [(TAU * .15, 1.4 + 1.4 * k, 3.6 + 5.4 * k, 23 + 3 * k)], 0
    if level == 2:
        a = TAU * t / N if walk else TAU * .42 * ease(t / 13) if t <= 13 else TAU * (.42 + .58 * ease((t - 13) / 11))
        return [(a + TAU * .04, 2.6, 14, 29)], 0
    if walk: return [(math.pi * t / N + i * math.pi - .2, 3, 16, 29) for i in (0, 1)], 0
    k = ease(t / 9.5) if t < 10 else 1 if t < 14 else 1 + ease((t - 13) / 10); m = keyed(t, (0, 0), (8, 0), (10, 1), (13, 1), (16, 0)); g = 5 * m
    one, two = -.25, math.pi - .25
    return [(p + (FRONT_ - p) * k if k <= 1 else FRONT_ + (q - FRONT_) * (k - 1), 3 + g, 16 + g * 2.6, 29 + g) for p, q in ((one, two), (two, one))], m
def dress(fr, level, t):
    d = fr.dir; walk = fr.act == 'walk'; b = fr.bob; side = d in ('right', 'left')
    base = full(at(fr.act, 'right', t) if d == 'left' else fr, level, t); cr = ringed(crown(STONE[level], -17 + b, t, dx=-1 if side else 0))
    if d == 'left': base = mirror(base); cr = move(ringed(crown(STONE[level], -17 + b, t)), 1, 0)
    lights, melt = fans(level, t, walk); whole = melt > .95; ground = {}
    for a, root, wide, far in lights:
        for p, c in fan(level, a, root, wide, far, melt).items(): ground[p] = c if p not in ground or whole else 'W' if ground[p] in 'lyW' or c in 'lyW' else 's'       # where they meet on the grass, white and gold
    o = {}; edge = {}
    for x, y in base: l, r = edge.get(y, (x, x)); edge[y] = min(l, x), max(r, x)
    for (x, y), c in base.items():
        v = 'k' if c == 'k' or y > -7 + b else DARKER.get(c, c)
        hit = False
        if whole: v = c
        elif c != 'k':
            for a, root, wide, far in lights:
                if math.sin(a) < .1: continue          # it is behind him
                if y < -10 + b:
                    if abs(math.cos(a)) < .6: v = c    # above, the light is not broken yet: his face in its own colours
                    continue
                l, r = edge[y]; r = min(r, 11); l = max(l, -12); q = (y + 11) / 11; mid = (l + r) / 2 + (r - l) / 2 * math.cos(a); h = (root * .9 + 1) * (.75 + .6 * q); f = -(x + .5 - mid) / h
                if abs(f) < 1: v = c if hit or melt > .3 else stained(c, band(level, f)); hit = True      # where both fans meet the light is whole again: his own red and gold
        o[x, y] = v
    return done(Look(over(o, eyes(fr, 'W', 'k'), cr), ground=ground))
