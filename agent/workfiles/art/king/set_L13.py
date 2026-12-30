# set_L13.py: the scale king: a straight gold beam lies across his crown, a pan hangs from each end, one with gold, one with salt; his robe is split like them, black and white
from parts3_L10 import *
NAME = 'the scale king'
LINE = 'His crown is a pair of scales, and they are never wrong.'
LEVELS = ('a short beam across the crown, two empty dishes at his ears; it tips, and comes level by itself',
          'the pans hang at his elbows, gold in one, salt in the other; a coin too many slides out',
          'a beam wider than his shoulders, heaped pans at his knees; gold and salt run over the edge until both weigh the same')
CROWN = {1: '''
.......W.......
......sso......
.......s.......
.......s.......
.......s.......
s.....sso.....o
ss....sso....oo
sss..sssoo..ooo
ssssssssooooooo
sspssssisooopoo
ouuuuuuuuuuuuuw''', 2: '''
.......W.......
......sso......
.......s.......
.......s.......
.......s.......
......sso......
W...W.sso.s...s
ss..ss.s.oo..oo
sss.ssssooo.ooo
ssssssssooooooo
sbbsssbbbsoobbo
ouuuuuuuuuuuuuw''', 3: '''
......W.W......
......sWo......
.......s.......
.......s.......
.......s.......
.......s.......
W......s......s
s..W..sso..s..o
su.s..sso..o.ow
su.su.Wrw.so.ow
ssusu.rrw.souow
sssssssooooooow
sbbsssrrwsoobbo
ouuuuuuuuuuuuuw'''}
#      half the beam, its height, pan: half width, how low its rim hangs, heap
SCALE = {1: (10, -24, 2, 9, 0), 2: (13, -25, 3, 15, 2), 3: (16, -27, 4, 20, 3)}
SIDEB = {1: 10, 2: 12, 3: 14}
DISH = {2: ('sssso', '.uuw.'), 3: ('Wssssso', '.suuuw.', '..uuw..'), 4: ('WsssssssO', '.souuuuw.', '..ouuuw..', '...uuw...')}
LOAD = {(3, 0): ('..sWo..', '.sousou'), (3, 1): ('..WW...', '.WWWWy.'), (4, 0): ('...sWo...', '..sousou.', '.sWosouso'), (4, 1): ('...WW....', '..WWWWy..', '.WWWWWyy.')}
LESS = {(3, 0): ('.......', '..ssoo.'), (4, 0): ('.........', '...ssoo..', '.ssosouo.')}
def pan(cx, y, h, heap, salt, less=False):            # a dish seen a little from above, and what is heaped in it
    x0 = round(cx) - h; y = round(y); o = rows(x0, y, ' '.join(DISH[h]).replace('O', 'o')); g = (LESS if less and not salt else LOAD).get((h, int(salt))) if heap else None
    return o | rows(x0, y - len(g), ' '.join(g)) if g else o
def tilt(fr, t, lv):                                  # 1: the gold side is down. standing it tips once, slowly, and comes level again after two small swings
    if fr.act == 'walk': return .3 * wave(t, 4, .1)
    return keys(t, (2, 0), (8, 1), (11, 1), (14.5, -.45), (17.5, .2), (20, 0))
def gear(fr, lv, t, gold=-1):                         # beam and pans; gold: on which side the gold pan hangs. from the side the beam lies slantwise, its near end at his back
    B, by, h, long, heap = SCALE[lv]; pr = fr.dir == 'right'; K = [0, 1.6, 2.2, 3.][lv]; b = fr.bob; ends = []; walk = fr.act == 'walk'
    if pr: B = SIDEB[lv]
    lean = lambda x, k: (-2.4 * x / B if pr else 0) + K * k * gold * x / B
    now = tilt(fr, t, lv); beam = {}
    for x in range(-B, B + 1):
        y = by + b + round(lean(x, now)); beam[x, y] = 's' if x < B * .4 else 'o'
        if lv == 3: beam[x, y + 1] = 'o' if x < 0 else 'u'
    for s in (-1, 1):
        ex, ey = s * B, by + b + round(lean(s * B, now)); beam[ex, ey - 1] = 'W' if s < 0 else 's'
        sw = 1.8 * wave(t, 4, .35 if s == gold else .5) - (1.5 if pr else 0) if walk else 2.2 * (tilt(fr, t - 1, lv) - now) * s * gold
        ry = by + long + lean(s * B, tilt(fr, t - 1, lv)); cx = ex + sw; y1 = ey + (2 if lv > 1 else 1) + (lv == 3); hook = {(ex, y): 's' for y in range(ey + 1, y1 + 1)}
        px = hook | line(ex, y1, cx - h, ry - 1, 'so') | line(ex, y1, cx + h, ry - 1, 'ou')
        ends.append((s, px | pan(cx, ry, h, heap, s != gold, not walk and 10 <= t < 22), cx, ry))
    return beam, ends
BLACK, WHITE = 'nknkkk', 'WWWyWy'
def half(u, q, tones, folds): return tones[1] if any(abs(u - (a + (b - a) * q)) < .055 for a, b in folds) else tones[0]
def hemgold(px, up=1):                                # the lowest px of every column in gold, light over shade
    low = {}
    for x, y in px: low[x] = max(low.get(x, -99), y)
    o = dict(px)
    for x, y in low.items(): o[x, y] = 'o' if x > 2 else 's'
    return o
HEM = {1: (-1, 8, 8), 2: (0, 10, 10), 3: (3, 13, 13)}
def cape_front(fr, lv, t):                            # behind him, its lining turned about: white beside the black half, black beside the white
    y1, a, b = HEM[lv]; s = lambda q: swing(fr, t, [0, 1.1, 1.1, 1.7][lv]) * q; br = fr.bob
    def tone(u, q, x, y): return ('y' if u < .05 or .15 < u < .21 else 'W') if x < 0 else ('n' if .74 < u < .8 or u > .93 else 'k')
    px = sheet(-10 + br, y1, lambda q: -6 - (a - 6) * q ** 1.4 + s(q), lambda q: 5 + (b - 6) * q ** 1.4 + s(q), tone, lambda u: round(abs(2 * u - 1) ** 2 * (2 if lv > 1 else 1)) + (lv == 3) * 1 * (.3 < u < .7) * 0)
    return hemgold(px)
FRONT = {1: '''
..nkkssoWWWy..
.nnkkksoWWWWy.
nnkkkksoWWWkWy
nkknkksoWWWkWy
nkknkksoWyWkWy
ookkkksoWyWkou
.okkkksoWyWky.
..ssssssoooo..''', 2: '''
..nkssssooWy..
.nnkkksoWWWWy.
nnkkkksoWWWkWy
nkknkksoWWWkWy
nkknkksoWyWkWy
sskkkksoWyWkoo
ooknkksoWyWkou
..knkksoWyWy..
..knkksoWyWy..
.ssssssooooou.''', 3: '''
.sssnkssWyooo.
sssskksoWWooou
nnkkkksoWWWkWy
nkknkksoWWWkWy
nkknkksoWyWkWy
sskkkksoWyWkoo
ooknkksoWyWkou
..knkksoWyWy..
.kknkksoWyWWy.
.kknkksoWyWWy.
.ssssssooooou.'''}
def back(fr, lv, t):                                  # from behind: his left is white, his right is black, a gold seam between them, two hems that move apart
    y1, a, b = HEM[lv]; y1 += lv > 1; o = {}; br = fr.bob
    for s in (-1, 1):
        w = lambda q, s=s: swing(fr, t, [0, 1.3, 1.4, 2.][lv], .6, .12 * s) * q ** 1.3
        def tone(u, q, x, y, s=s):
            v = u if s < 0 else u
            if s < 0: return 's' if u > .99 else 'y' if u < .08 or abs(u - .42 - .06 * q) < .07 * (q > .25) or (u > .82 and q > .3) else 'W'
            return 'o' if u < .01 else 'n' if abs(u - .34 - .1 * q) < .06 * (q > .2) or abs(u - .72 - .1 * q) < .05 * (q > .2) else 'k'
        gap = (lambda q: 0) if lv < 3 else (lambda q: 2.2 * max(0, q - .62) / .38)
        L = (lambda q: -5 - (a - 4) * q ** 1.2 + w(q)) if s < 0 else (lambda q: 0 + gap(q) + w(q)); R = (lambda q: -1 - gap(q) + w(q)) if s < 0 else (lambda q: 4 + (b - 4) * q ** 1.2 + w(q))
        o |= hemgold(sheet(-11 + br, y1, L, R, tone, lambda u, s=s: round((1 - u if s < 0 else u) ** 2 * [0, 2, 3, 3][lv])))
    return o
def flank(fr, lv, t, near):                           # from the side: the near half of the cape in its colour, the far one behind it in the other
    br = fr.bob; go = fr.act == 'walk'; o = []; L = [0, 5, 7, 9][lv]; Y = [0, -2, 0, 1][lv]
    for far in (1, 0):
        dark = near ^ (far == 1); w = swing(fr, t, 1.2, .5, .2 + .15 * far); ex = -L - far * (1.5 if go else 1) - (3 + 1.5 * lv if go else 0); ey = Y - far * ((1.5 + .5 * lv) if go else 0) - (1 + .6 * lv if go else 0) + (w if go else 0)
        p = curve((-2.5, -10.5 + br), (-3.5 - .1 * L, -7.5 + br), (-3 + ex * .5, -5.5 + ey * .5 + w * .5), (ex, ey))
        def tone(s, v, d=dark):
            if s > .94: return 'o' if v < .5 else 's'
            return ('n' if .22 < v < .4 and s > .2 or v > .9 else 'k') if d else ('y' if .5 < v < .66 and s > .2 or v < .08 else 'W')
        o.append(ribbon(p, lambda s: 3.5 + (2.5 + 1. * lv) * s, tone, 90))
    return o
def SIDE(near): return '''
.nkkks.
nnkkks.
nkkkks.
nkkkks.
nkkkks.
nknkks.
nknkks.
ssssso.''' if near else '''
.WWWys.
WWWWys.
WWWWys.
WWWWys.
WWyWys.
WWyWys.
WWyWys.
ssssso.'''
COIN = ('.s. sWo .u.', 's. so .u', 'sWo .u.', '.s so u.'); LIE = ('sWo .uu', 'sWo .uu', 'sso .uu', 'so'); SALT = ('W. WW .y', 'WW .W .y', 'W. Wy'); HEAP = ('.W. WWy', '.WW. WWWy', '.W. WWy', 'WWy')
def spill(fr, lv, t, ends, gold):                     # what is too much runs over the edge
    o = {}; walk = fr.act == 'walk'
    if lv == 1: return o
    B, by, h, long, heap = SCALE[lv]
    for s, _, cx, ry in ends:
        out = 1 if cx > 0 else -1; ey = by + long; x = round(sum((SIDEB[lv] if fr.dir in ('right', 'left') else B, h))) * out - (out > 0) * 1
        if s == gold: born = ((0, 1),) if walk else ((9, .3), (11, .55)) if lv == 2 else ((9, .3), (10.5, .6), (13, .4))
        else: born = () if lv == 2 else ((12, 1),) if walk else ((14, .3), (15.5, .5), (17, .2))
        for a, v in born: o |= fall(fr, (t - a) % N if (t - a) % N < 14 else -1, x, ey + (1 if s == gold else 0), 2 + (a % 2), COIN if s == gold else SALT, LIE if s == gold else HEAP, vx=.25 * v * out)
    return inside(o)
def shine(fr, t):                                     # the gold lights the grass under it: a few blades, most when the weight comes down
    o = {}; g = tilt(fr, t, 3) if fr.act == 'idle' else 0
    for i, (x, y) in enumerate(((-19, 2), (-13, 6), (-4, 9), (6, 8), (14, 5), (20, 1))):
        if (t // 4 + i) % 3 or g > .5 and x < 0: o |= rows(x, y, 'l.l .l.')
    return o
def dress(fr, level, t):
    lv, d = level, fr.dir; f = side(fr, t); up = lambda p: move(p, 0, fr.bob); near = d == 'right'
    gold = {'down': -1, 'up': 1, 'right': -1, 'left': 1}[d]; beam, ends = gear(f, lv, t, gold); cr = topped(fr, CROWN[lv])
    bt = boots(f, 'kkn', 'sso', 'nkk', 'kkk') if d != 'left' else boots(f, 'WWy', 'sso', 'WWy', 'Wyy')
    if d in ('down', 'up'): bt = {p: ({'k': 'W', 'n': 'y'}.get(c, c) if (p[0] > -1) == (d == 'down') and c in 'kn' else c) for p, c in bt.items()}
    if d == 'down':
        k = round(tilt(fr, t, lv)) if fr.act == 'idle' else 0        # he feels the weight: one shoulder sinks, the other lifts
        fg = {(x, y + (k if x < -5 else -k if x > 4 else 0)): c for (x, y), c in rows(-7, -10, FRONT[lv]).items()}
        ls = [cape_front(fr, lv, t), bt, up(fg)]
    elif d == 'up': ls = [bt, back(fr, lv, t), up(rows(-5, -11, 'sssssssooo .ssssooo.'))]
    else: ls = [*flank(f, lv, t, near), bt, up(rows(-4, -10, SIDE(near))), up(sleeve(f, *('nks' if near else 'Wys')))]
    if d == 'left': ls = [mirror(q) for q in ls]; beam = mirror(beam); ends = [(-s, mirror(p), -1 - c, r) for s, p, c, r in ends]; gold = -gold
    body = stack(*ls); body.update(headpx(fr)); far, close_ = rim(ends[1][1]), rim(ends[0][1])
    if d in ('down', 'up'): body = {**far, **close_, **body}
    else: body = {**far, **body, **close_}
    body.update(rim(beam)); body.update(rim(cr))
    for (x, y), c in beam.items():
        if abs(x) > 1: body[x, y] = c
    if lv > 1:
        g = glint(beam | cr, t, at0=20, span=44, x0=-14); body.update({p: 'W' for p, c in g.items() if c == 'W' and body.get(p) in ('s', 'o', 'u')})
    return Look(close(body), glow=spill(fr, lv, t, ends, gold), ground=shine(fr, t) if lv == 3 else {})
