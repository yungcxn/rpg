# set_l.py: the great collar: a king as a procession of one: a wide pleated collar round his neck, a stiff bell of a cope, no feet
from parts_k import *
NAME = 'the great collar'
LINE = 'A procession of one man: a huge pleated collar lies wide open round his neck, pale inside and dark outside, a stiff cope falls to the ground, and he glides.'
LEVELS = ('a scalloped collar with a gold edge, one gold hem, a low wide crown', 'the collar spreads far over the shoulders, the cope opens over a rose robe, a second gold band',
    'a second, wider collar under the first, a shoulder cape, the cope sweeps out behind him, gold runs along the bands and lights the grass')
F1 = '''
 .k....kkkk....k.
 ksk.kkksokkk.kok
 kssksoksokssksuk
 kWsssososososouk
 .ksrsosrrosoruk.
 ..kssssooooouk..
 ...kkkkkkkkkk...'''
F2 = '''
 .k....k..k....k.
 ksk..kWkksk..kok
 kskkkkskkokkkkok
 kssksoksrokssouk
 ksWsssorrosssouk
 .kssisssoosiouk.
 .ksspsssooopouk.
 ..kssssooooouk..
 ...kkkkkkkkkk...'''
F3 = '''
 .......kk.......
 .k....kWsk....k.
 ksk.k.kssk.k.kok
 kskkskkrikkskkok
 kssksoksroksksuk
 kssssosrrosssouk
 ksWsssossososouk
 .kssisssoosiouk.
 .ksspsssooopouk.
 ..kssssooooouk..
 ...kkkkrikkkk...
 .......kk.......'''
def crown(fr, level):
    c = hang((F1, F2, F3)[level - 1], -8, -16 + (level == 3)); c = swap(c, 'rip', 'uou') if fr.dir == 'up' else c
    return move(c, 0, fr.bob)
PALE = dict(sky='WWyyb', sand='eessu')                             # the inner face, lit side to dark side
def tone(c, x, w, fold):                                         # one letter for a column: folds dark, the right side in shade
    k = .5 + x / (2 * w + 1) + (0 if fold else -.08); v = c[max(0, min(len(c) - 1, int(k * len(c))))]; return v if not fold else dict(W='y', y='b', e='s', s='u', u='w', b='n', n='k', p='n', w='k')[v]
def ruff(w, t, inner, outer, low=0, top=-15, view='down', lobe=4):       # a wide low collar: one closed cloth round the neck, scalloped, gold on its edge
    ins, out = {}, {}; dip = round(.7 * wave(t, 1, -.1 * low))
    for x in range(-w - 1, w + 1):
        u = abs(x + .5) / (w + .5); q = (abs(x + .5) + .5) % lobe; notch = q < 1 and .2 < u < (.75 if low else .9); m = dip if u > .8 else 0
        a = round(top + (4.6 if view == 'up' else 4) * u ** 2.4) + notch + m + low        # the edge behind his head, highest at the nape
        r = round(-6.2 - 1.9 * u ** 2) + notch + m + low       # the edge in front, falling to the throat like a wide lapel
        z = round(-6.6 - 1.4 * u ** 2) + notch + m + low if view == 'up' else r + 1 + (.2 < u < .8)     # its foot on the shoulders
        gold = 's' if x < -w * .1 else 'o' if x < w * .55 else 'u'
        if view == 'up':
            for y in range(a, max(a + 2, z) + 1): out[x, y] = gold if y in (a, z) else tone(outer, x, w, q < 1)
            continue
        for y in range(a, r + 1): ins[x, y] = gold if y == a else tone(PALE[inner], x, w, notch or q < 1)
        for y in range(r, max(r + 1, z) + 1): out[x, y] = gold if y == r else tone(outer, x, w, q < 1)
    return ins, out
def cup(w, t, inner, outer, low=0, walk=False, lobe=4):          # the same collar from his right: a cup behind the head that falls open towards the face
    ins, out = {}, {}; dip = round(.7 * wave(t, 1, -.1 * low)) + (walk and low < 2) * 0; x0, x1 = -w, 5
    for x in range(x0, x1 + 1):
        v = (x - x0) / (x1 - x0); q = (x - x0) % lobe; notch = q == lobe - 1 and v < .85; m = dip if v < .2 else 0
        r = round(-13.4 + 5.6 * v ** 1.2) + notch + m + low           # the near edge, from the nape down to the throat
        a = round(-15.6 + 2.2 * max(0, v - .5)) + m + low         # the far edge, seen over it
        z = max(r + 2, (-5 if x > -6 else -6 + round((1.1 if low else 1.7) * (x + 6))) + min(low, 3))
        gold = 's' if v < .5 else 'o' if v < .85 else 'u'
        for y in range(a, r): ins[x, y] = gold if y == a else PALE[inner][min(4, 1 + int(3 * v) + notch)]
        for y in range(r, max(r + 1, z) + 1): out[x, y] = gold if y == r or low and y == z else tone(outer, v * 13 - 6.5, 6, q == lobe - 1)
    return ins, out
WIDE = {1: ((10, 'sky', 'ybbnn', 0),), 2: ((13, 'sky', 'ybbnn', 0),), 3: ((16, 'sand', 'ppppw', 3), (12, 'sky', 'ybbnn', 0))}     # level 3: a second collar under the first
BLUE = [(0, 0, 'b'), (.1, .08, 'y'), (.2, .16, 'b'), (.36, .3, 'n'), (.44, .38, 'b'), (.62, .58, 'b'), (.68, .66, 'n'), (.8, .8, 'n')]
ROSE = [(0, 0, 'e'), (.3, .3, 'i'), (.75, .75, 'p')]
def cope(fr, level, t):
    d, b = fr.dir, fr.bob; walk = fr.act == 'walk'; sw = swing(fr, t, 1.4, .5, .45); side = d == 'right'
    HEM = 'ssWssooooouu'
    if side:
        drag = (lambda v: -(1.2 + .6 * level) * v * v) if walk else (lambda v: 0)
        K = {1: [(-11, -5, 3), (-7, -6, 4), (2, -8, 5)], 2: [(-11, -5, 3), (-7, -7, 4), (-1, -9, 5), (2, -12, 6)], 3: [(-11, -5, 3), (-7, -7, 4), (-2, -10, 5), (3, -15, 6)]}[level]
    else:
        drag = None
        K = {1: [(-10, -6, 5), (-7, -7, 6), (2, -9, 8)], 2: [(-10, -6, 5), (-7, -8, 7), (-2, -9, 8), (2, -11, 10)], 3: [(-10, -6, 5), (-7, -8, 7), (-3, -10, 9), (3, -12, 11)]}[level]
        if d == 'up': K = [(y - (i == 0), l, r) for i, (y, l, r) in enumerate(K)]
        if d == 'up' and level == 3: K[-1] = (6, -12, 11)
    if d == 'up' and level == 2: K[-1] = (4, -11, 10)
    B = {1: [(3, 2, HEM)], 2: [(3, 2, HEM), (6, 1, 'soou')], 3: [(4, 3, HEM), (3, 1, 'pipspipspips'), (7, 1, 'soou')]}[level]
    o = cloth(span(K, b, sw, drag), BLUE, 2.6 if not side else 1.8, B)
    if not side and level < 2 or d == 'up':                      # the broad stripe down the middle
        for y in range(-10 + b, 3):
            m = round(sw((y + 10) / 12)) - 1
            if o.get((m, y), 'b') not in 'bny': break            # it ends on the first band, so the two never cross
            for j, c in enumerate('ssou'):
                if (m - 1 + j, y) in o and o[m - 1 + j, y] in 'bny': o[m - 1 + j, y] = c if (y % 4 or j in (0, 3)) else 'r'
    if side:
        for y in range(-9 + b, 1):                               # the opening edge: gold, a little before the middle of his trunk
            m = round(1 + 2.4 * (y + 9) / 10 + sw((y + 10) / 12) + (drag((y + 10) / 12) if drag else 0) * .6)
            for j, c in enumerate('so' if level < 3 else 'sou'):
                if (m + j, y) in o and o[m + j, y] in 'bny': o[m + j, y] = c
    return o
def opening(fr, level, t, o):                                    # from level 2 the cope stands open in front over the robe
    b = fr.bob; sw = swing(fr, t, 1.4, .5, .45); f = {}
    for y in range(-8 + b, 4):
        v = (y + 8) / 9; w = 1.2 + (3.4 if level == 2 else 4.4) * v; m = -.5 + sw((y + 10) / 12)
        for x in range(math.floor(m - w - 1), math.ceil(m + w + 1) + 1):
            if (x, y) not in o: continue
            u = (x - m) / w
            if abs(x - m) <= w: f[x, y] = 'i' if u < -.35 else 'e' if u < .05 else 'i' if u < .5 else 'p'
            elif abs(x - m) <= w + 1.6: f[x, y] = 's' if x < m else 'o'
    for x, y in f:
        if (x, y + 1) not in f and f[x, y] in 'eip' and y > -3: f[x, y] = 's' if x < -1 else 'o' if x < 3 else 'u'
    return f
def shoulder(fr, level, t):                                      # level 3: a stiff cape over the shoulders, scalloped, with stones
    b = fr.bob; side = fr.dir == 'right'
    K = [(-11, -5, 3), (-8, -7, 4), (-4, -8, 5)] if side else [(-11, -6, 5), (-8, -8, 7), (-4, -9, 8)]
    return cloth(span(K, b, swing(fr, t, .5, .3, .4)), [(0, 0, 'n'), (.08, .08, 'b'), (.3, .3, 'n'), (.4, .4, 'b'), (.62, .62, 'n')], 2.4, [(1, 1, 'ssssooouu')])
def seam(px, on): return put({q: 'n' for q in ink4(px) if q in on}, px)
def throat(fr): return rows(-5, -11 + fr.bob, 'kbyynnbbnk .kbnrinnk. ..ksrrok.. ...kkkk...') if fr.dir == 'down' else rows(-4, -11 + fr.bob, 'kbynnnk .kbnnrk .kkkkkk')
def dress(fr, level, t): return finish(_dress(fr, level, t))
def _dress(fr, level, t):
    d, b = fr.dir, fr.bob
    if d == 'left': q = _dress(at(fr.act, 'right', t), level, t); return Look(*(mirror(p) for p in (q.body, q.behind, q.front, q.glow, q.ground)))
    hd, cr = headpx(fr), crown(fr, level); C = cope(fr, level, t); back, front, glow, ground = {}, {}, {}, {}
    cape = seam(shoulder(fr, level, t), C) if level == 3 else {}; ins, out = {}, {}
    for w, inner, outer, low in WIDE[level]:
        a, o = cup({10: 8, 13: 9, 12: 9, 16: 11}[w], t, inner, outer, low, fr.act == 'walk') if d == 'right' else ruff(w, t, inner, outer, low, view=d); ins = put(ins, ink4(move(a, 0, b))); out = put(out, ink4(move(o, 0, b)))
    if d == 'up': body = put(ink4(C), cape, hd); front = put(out, cr)
    else:
        if d == 'right': out = {q: c for q, c in out.items() if q not in hd or q[0] < -3}
        body = put(ink4(C), hd); front = put(opening(fr, level, t, C) if level > 1 and d == 'down' else {}, cape, {q: c for q, c in ins.items() if q not in hd}, out, throat(fr), cr)
    A = put(back, body, front)
    if level > 1:
        G = glint(cr, t, 's', wide=2); glow.update({q: c for q, c in G.items() if A.get(q) == cr[q]})
    if level == 3:
        band = {q: c for q, c in A.items() if c in 'so' and q[1] > -6 and q not in hd}; glow.update(glint(band, t, 'so', .4, 3, 2, 0)); ground = shine(t, fr, tuple((x + (x > 0) * 2 - 1, y + 2) for x, y in TUFTS))
        X = [(-17, 1, 0), (15, 0, 8), (-14, -2, 16)] if d != 'right' else [(-18, 0, 0), (-14, -3, 8), (10, 1, 16)]; glow.update(sparks(t, X, 11, 8, 1.5))
    return Look(body, back, front, glow, ground)
