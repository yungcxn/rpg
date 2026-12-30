# set_L13.py: the scale king: a straight gold beam lies across his crown, a pan hangs from each end, one with gold, one with salt; his robe is split like them, black and white
from parts3_L10 import *
NAME = 'the scale king'
LINE = 'His crown is a pair of scales, and they are never wrong.'
LEVELS = ('the rim of his crown runs out into two short arms with an empty dish at each ear; it tips, and comes level by itself',
          'gold weighs against salt at his elbows; a coin slides out, and the salt tips the beam the other way',
          'a beam wider than his shoulders; gold and salt pour from the pans, he takes the beam and brings it level by hand, and in the walk they leave two trails')
# the crown stands on the beam: its rim is the beam, straight, and it tips with it
CROWN = {1: '''
......WW.......
.W....ss....s..
.ss..sWso..oo..
.sssssssoooooo.
.sssspssooiooo.
sssssssssoooooo
ouuuuuuuuuuuuuw''', 2: '''
.......W.......
W.....sWo.....s
ss...ssso....oo
sss.Wssssoo.ooo
ssssssbbsoooooo
sbsssbbbbooooio
sssssssssoooooo
ouuuuuuuuuuuuuw''', 3: '''
.......W.......
......WWo......
W.....sso.....s
Ws..W.rrw.s..so
sss.srrrrwo.ooo
ssssssrrwsooooo
srsssssssooooro
srrssbbbbooorro
sssssssssoooooo
ouuuuuuuuuuuuuw'''}
#      half the beam, its height, pan: half width, how low its rim hangs, heap
SCALE = {1: (12, -17, 2, 7, 0), 2: (14, -17, 3, 10, 2), 3: (17, -17, 4, 13, 3)}
SIDEB = {1: 11, 2: 13, 3: 15}
DISH = {2: ('sssso', '.uuw.'), 3: ('Wssssso', '.suuuw.', '..uuw..'), 4: ('WsssssssO', '.souuuuw.', '..ouuuw..', '...uuw...')}
LOAD = {(3, 0): ('..sWo..', '.sousou'), (3, 1): ('..WW...', '.WWWWy.'), (4, 0): ('...sWo...', '..sousou.', '.sWosouso'), (4, 1): ('...WW....', '..WWWWy..', '.WWWWWyy.')}
LESS = {(3, 0): ('.......', '..ssoo.'), (4, 0): ('.........', '...ssoo..', '.ssosouo.')}
def pan(cx, y, h, heap, salt, less=False):            # a dish seen a little from above, and what is heaped in it
    x0 = round(cx) - h; y = round(y); o = rows(x0, y, ' '.join(DISH[h]).replace('O', 'o')); g = (LESS if less and not salt else LOAD).get((h, int(salt))) if heap else None
    return o | rows(x0, y - len(g), ' '.join(g)) if g else o
def tilt(fr, t, lv):                                  # 1: the gold side is down. standing it tips once, slowly, and comes level again after two small swings
    if fr.act == 'walk': return .3 * wave(t, 4, .1)
    if lv == 2: return keys(t, (1, 0), (6, .7), (8, .7), (12, -1.1), (13.5, -1.1), (17, .35), (20, 0))     # 2: a coin slides out, the salt is the heavier one now
    if lv == 3: return keys(t, (2, 0), (8, 1), (12.5, 1), (14, .75), (17, -.25), (19, 0))                  # 3: it stays down until his hand moves it
    return keys(t, (2, 0), (8, 1), (11, 1), (14.5, -.45), (17.5, .2), (20, 0))
def gear(fr, lv, t, gold=-1):                         # beam and pans; gold: on which side the gold pan hangs. from the side the beam lies slantwise, its near end at his back
    B, by, h, long, heap = SCALE[lv]; pr = fr.dir == 'right'; K = [0, 1.8, 2.4, 3.2][lv]; b = fr.bob; ends = []; walk = fr.act == 'walk'
    if pr: B = SIDEB[lv]
    lean = lambda x, k: (-1.6 * x / B if pr else 0) + K * k * gold * x / B
    now = tilt(fr, t, lv); beam = {}; c0 = -.5
    for i in range(-B, B + 1):
        x = i - (i > 0); y = by + b + round(lean(i, now)); far = abs(i) / B
        beam[x, y] = 's' if i < B * .3 else 'o'
        if far < [0, .72, .8, .86][lv]: beam[x, y + 1] = 'o' if i < 0 else 'u'
        if lv == 3 and far < .66: beam[x, y - 1] = 's' if i < 0 else 'o'
    for s in (-1, 1):
        ex, ey = s * B - (s > 0), by + b + round(lean(s * B, now))
        for q in ({1: ((0, 1),), 2: ((0, 1), (0, 2), (1, 1)), 3: ((0, 1), (0, 2), (0, 3), (1, 1), (1, 2), (2, 1))}[lv]): beam[ex - s * q[0], ey - q[1]] = ('W' if q[0] == 0 else 's') if s < 0 else ('s' if q[0] == 0 else 'o')     # the arm ends in a point of the crown
        sw = 1.8 * wave(t, 4, .35 if s == gold else .5) - (1.5 if pr else 0) if walk else 2.2 * (tilt(fr, t - 1, lv) - now) * s * gold
        ry = by + long + lean(s * B, tilt(fr, t - 1, lv)); cx = ex + sw; y1 = ey + 1; hook = {(ex, ey + 1): 's'}
        px = hook | line(ex, y1, cx - h, ry - 1, 'so') | line(ex, y1, cx + h, ry - 1, 'ou')
        ends.append((s, px | pan(cx, ry, h, heap, s != gold, not walk and (8 if lv == 2 else 10) <= t < 22), cx, ry))
    return beam, ends
def reach(fr, lv, t): return keys(t, (9, 0), (12, 1), (19.5, 1), (22.5, 0)) if lv == 3 and fr.act == 'idle' and (9 < t < 23) else 0
def hand(fr, lv, t, gold, near):                      # 3: he takes the beam and brings it level
    r = reach(fr, lv, t); pr = fr.dir == 'right'; b = fr.bob
    if not r: return {}
    B, by = SIDEB[lv] if pr else SCALE[lv][0], SCALE[lv][1]; x = 9.5 if pr else 10.5 * gold - .5; y = by + b + 1 + (-1.6 * x / B if pr else 0) + 3.2 * tilt(fr, t, lv) * gold * x / B
    a, e, h = ((-.5, -9 + b), (4.5, -6.5 + b), (0, -4 + b)) if pr else ((6 * gold - .5, -9 + b), (9 * gold - .5, -8.5 + b), (7 * gold - .5, -4 + b))
    e = (a[0] + (e[0] - a[0]) * r, e[1] + (1 - r)); h = (h[0] + (x - h[0]) * r + (2.5 * gold if not pr else 2) * sin(pi * r), h[1] + (y - h[1]) * r)
    light, dark = 'nk' if near or not pr else 'Wy'; p = curve(a, e, h); L = math.hypot(e[0] - a[0], e[1] - a[1]) + math.hypot(h[0] - e[0], h[1] - e[1]); z = 1 - 2.2 / L
    arm = ribbon(p, lambda s: 2.8, lambda s, v: '.' if s > z else 's' if s > z - 1.4 / L else light if v > .6 else dark, 50)
    return stack(arm, rows(round(h[0]) - 1, round(h[1]) - (0 if r > .5 else 1), 'sso soo'))      # a small hand, its light on the upper left
def topple(cr, beam, by):                             # the crown leans as its beam leans
    o = {}; at_ = {}
    for x, y in beam: at_[x] = min(at_.get(x, 99), y) if abs(x) < 8 else 0
    return {(x, y + max(-1, min(1, round(sum(at_.get(x + k, by) for k in (0,)) - by)))): c for (x, y), c in cr.items()}
BLACK, WHITE = 'nknkkk', 'WWWyWy'
def half(u, q, tones, folds): return tones[1] if any(abs(u - (a + (b - a) * q)) < .055 for a, b in folds) else tones[0]
def hemgold(px, up=0):                                # the lowest px of every column in gold, light over shade; up: rows of black and white squares over it
    low = {}
    for x, y in px: low[x] = max(low.get(x, -99), y)
    o = dict(px)
    for x, y in low.items():
        o[x, y] = 'o' if x > 2 else 's'
        for j in range(1, up + 1):
            if (x, y - j) in o: o[x, y - j] = 'kW'[((x + 40) // 2 + (j - 1) // 2) % 2] if x < 9 else 'ky'[((x + 40) // 2 + (j - 1) // 2) % 2]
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
def back(fr, lv, t):                                  # from behind: black at his left, white at his right, a gold seam between them, two hems that move apart
    y1, a, b = HEM[lv]; y1 += lv > 1; o = {}; br = fr.bob
    for s in (-1, 1):
        w = lambda q, s=s: swing(fr, t, [0, 1.3, 1.4, 2.][lv], .6, .12 * s) * q ** 1.3
        def tone(u, q, x, y, s=s):
            if s > 0: return 's' if u < .01 else 'b' if u > .93 else 'y' if abs(u - .38 - .1 * q) < .07 * (q > .2) or (u > .8 and q > .3) else 'W'
            return 's' if u > .99 else 'b' if u < .1 and .1 < q < .8 else 'n' if u < .22 or abs(u - .5 - .06 * q) < .07 * (q > .2) or abs(u - .78 - .06 * q) < .05 * (q > .3) else 'k'
        gap = (lambda q: 0) if lv < 3 else (lambda q: 2.2 * max(0, q - .62) / .38)
        L = (lambda q: -5 - (a - 4) * q ** 1.2 + w(q)) if s < 0 else (lambda q: 0 + gap(q) + w(q)); R = (lambda q: -1 - gap(q) + w(q)) if s < 0 else (lambda q: 4 + (b - 4) * q ** 1.2 + w(q))
        o |= hemgold(sheet(-11 + br, y1, L, R, tone, lambda u, s=s: round((1 - u if s < 0 else u) ** 2 * [0, 2, 3, 3][lv])), [0, 0, 2, 4][lv])
    return o
def flank(fr, lv, t, near):                           # from the side: the near half of the cape in its colour, the far one behind it in the other; it falls, and streams low in the walk
    br = fr.bob; go = fr.act == 'walk'; o = []; L = [0, 6, 7.5, 9.5][lv]; Y = [0, -3, -1, 1][lv]
    for far in (1, 0):
        dark = near ^ (far == 0); w = swing(fr, t, .9, .4, .2 + .15 * far); ex = -L - far * (1 + .5 * lv) * (1.2 if go else 1) - 1.5 * go; ey = Y - far * (.8 + .4 * lv) - (.8 + .3 * lv) * go + w * go
        p = curve((-2.2, -10.5 + br), (-3.4, -7.8 + br), (-2.6 + ex * .5, -4.6 + ey * .4 - w * .4), (ex, ey))
        def tone(s, v, d=dark):
            if s > .94: return 'o' if v < .5 else 's'
            return ('b' if v > .9 else 'n' if .3 < v < .48 and s > .2 or v > .78 else 'k') if d else ('b' if v < .1 else 'y' if .5 < v < .66 and s > .2 or v < .24 else 'W')
        o.append(ribbon(p, lambda s: 3.4 + (2. + 1. * lv) * s, tone, 90))
    return o
def SIDE(near): return '''
.nnkks.
nnkkks.
nkkkks.
nkkkks.
ssssso.
nknkks.
nknkks.
ssssso.''' if near else '''
.WWWys.
WWWWys.
WWWWys.
WWWWys.
ssssso.
WWyWys.
WWyWys.
ssssso.'''
COIN = ('.s. sWo .u.', 's. so .u', 'sWo .u.', '.s so u.'); LIE = ('sWo .uu', 'sWo .uu', 'sso .uu', 'so'); SALT = ('W. WW .y', 'WW .W .y', 'W. Wy'); HEAP = ('.W. WWy', '.WW. WWWy', '.W. WWy', 'WWy')
BIG = ('.ss. sWso soou .ou.', '.s. sWo sou .u.', 's o o u', '.s. sWo sou .u.'); BIGLIE = ('.... .ss. sWso .uu.', '.... .ss. sWso .uu.', '.... .... sWo. .uu.', '.... .... .so.')
GOLDHEAP = ('.s. sou', '..s.. .sWo. souou', '...W... ..sso.. .soWsu. sosouou', '...W... ..sso.. .soWsu. sosouou', '..s.. .sWo. souou', '.so.. ouuou', 'oouuu')
SALTHEAP = ('.W. WWy', '..W.. .WWy. WWWyb', '...W... ..WWy.. .WWWyy. WWWWyyb', '...W... ..WWy.. .WWWyy. WWWWyyb', '..W.. .WWy. WWWyb', '.WW.. WWyyb', 'WWyyb')
def pour(x, y0, y1, t, c, thick):                     # a thin fall of coins or of salt, its lights run down with it
    o = {}
    for y in range(y0, y1 + 1):
        k = (y - 2 * t) % 5; o[x, y] = c[0] if k == 0 else c[1] if k < 4 else c[2]
        if thick and k in (1, 2, 3): o[x + 1, y] = c[2]
    return o
def trail(fr, t, x, y, g, long):                      # one thin line on the grass from under the pan to behind him: whole, then thin, then broken
    o = {}; vx, vy = SPEED[fr.dir]; hi, lo = ('ssWsosso', 'ouuouuou') if g else ('WWyWWWyW', 'ybyybyyb'); sx, sy = (vx > 0) - (vx < 0), (vy > 0) - (vy < 0)
    for k in range(long):
        a, b = x - sx * k, y + 1 - sy * k; w = (round(vx * t) + a if vx else round(vy * t) + b) % 8; q = k / long
        if q > .7 and w in (2, 3, 6) or q > .4 and w == 6: continue
        o[a, b] = hi[w]
        if q < .5 and w != 4: o[(a, b + 1) if vx else (a + 1, b)] = lo[w]
    return o
def spill(fr, lv, t, ends, gold):                     # what is too much runs over the edge -> what falls, what lies on the ground
    o = {}; lie = {}; walk = fr.act == 'walk'; pr = fr.dir in ('right', 'left')
    if lv == 1: return o, lie
    B, by, h, long, heap = SCALE[lv]
    for s, _, cx, ry in ends:
        g = s == gold; out = 1 if cx > 0 else -1; edge = (SIDEB[lv] if pr else B) + h; x = edge * out - (out > 0); ey = by + long
        if lv == 2 and not walk:
            if g and 5 <= t < 8: o |= rows(x - 1 - out * (8 - t), ey - 4 + (t > 5), BIG[0])
            if g and t >= 8: o |= fall(fr, t - 8, x - 1, ey - 2, 1, BIG, BIGLIE, vx=.35 * out)
            continue
        if lv == 2:
            for a, v in ((0, 1),) if g else (): o |= fall(fr, (t - a) % N if (t - a) % N < 14 else -1, x, ey + 1, 2 + (a % 2), COIN, LIE, vx=.25 * v * out)
            continue
        c = 'Wso' if g else 'WWy'; floor = (-1 if (cx > 0) == (fr.dir == 'right') else 3) if pr else 3
        if walk:                                      # a trail of gold and one of salt behind him; the pans drip as they swing
            lie |= trail(fr, t, x + (0 if pr else out), floor, g, 13 if not pr or (cx > 0) != (fr.dir == 'right') else 48)
            if (t + (0 if g else 3)) % 6 < 4: o |= pour(round(cx) + h * out - (out > 0) * 0, round(ry) + 1, floor - 1, t, c, False)
        else:
            a = (t - (8 if g else 13)) % N            # first the gold runs, then the salt, until the beam is level
            if a < 7: o |= pour(x, max(ey, round(ry)) + (0 if a < 1 else 1) + max(0, a - 5) * 3, min(floor, ey + 2 + 6 * a), t, c, True)
            if 1 <= a < 18: p = (GOLDHEAP if g else SALTHEAP)[min(6, int((a - 1) / 2) if a < 7 else 3 if a < 11 else 4 if a < 13 else 5 if a < 15 else 6)]; lie |= rows(x - len(p.split()[0]) // 2, floor + 2 - len(p.split()), p)
    return inside(o), inside(lie)
def shine(fr, t):                                     # the gold lights the grass under it: a few blades, most when the weight comes down
    o = {}; g = tilt(fr, t, 3) if fr.act == 'idle' else 0
    for i, (x, y) in enumerate(((-19, 2), (-13, 6), (-4, 9), (6, 8), (14, 5), (20, 1))):
        if (t // 4 + i) % 3 or g > .5 and x < 0: o |= rows(x, y, 'l.l .l.')
    return o
def dress(fr, level, t):
    lv, d = level, fr.dir; f = side(fr, t); up = lambda p: move(p, 0, fr.bob); near = d == 'right'
    gold = {'down': -1, 'up': 1, 'right': -1, 'left': 1}[d]; beam, ends = gear(f, lv, t, gold); cr = topple(topped(fr, CROWN[lv], 0, 0), beam, SCALE[lv][1] + fr.bob - (lv == 3))
    bt = boots(f, 'kkn', 'sso', 'nkk', 'kkk') if d != 'left' else boots(f, 'WWy', 'sso', 'WWy', 'Wyy')
    if d in ('down', 'up'): bt = {p: ({'k': 'W', 'n': 'y'}.get(c, c) if (p[0] > -1) == (d == 'down') and c in 'kn' else c) for p, c in bt.items()}
    arm = hand(f, lv, t, gold, near)
    if d == 'down':
        k = round(tilt(fr, t, lv)) if fr.act == 'idle' else 0        # he feels the weight: one shoulder sinks, the other lifts
        fg = {(x, y + (k if x < -5 else -k if x > 4 else 0)): c for (x, y), c in rows(-7, -10, FRONT[lv]).items() if not (arm and x < -5 and y > -9)}
        ls = [cape_front(fr, lv, t), bt, up(fg)]
    elif d == 'up': ls = [bt, back(fr, lv, t), up(rows(-5, -11, 'sssssssooo .ssssooo.'))]
    else: ls = [*flank(f, lv, t, near), bt, up(rows(-4, -10, SIDE(near))), {} if arm else up(sleeve(f, *('nks' if near else 'Wys')))]
    if d == 'left': ls = [mirror(q) for q in ls]; arm = mirror(arm); beam = mirror(beam); ends = [(-s, mirror(p), -1 - c, r) for s, p, c, r in ends]; gold = -gold
    if d == 'left' and lv == 3:                       # the rear pan hangs before black cloth: its left edge catches the light
        s0, px, cx, ry = ends[0]; ends[0] = (s0, {(x, y): ('s' if (x - 1, y) not in px and y > ry else {'u': 'o', 'o': 's'}.get(c, c) if y < ry - 3 else c) for (x, y), c in px.items()}, cx, ry)
    body = stack(*ls); body.update(headpx(fr)); far, close_ = rim(ends[1][1]), rim(ends[0][1])
    if d in ('down', 'up'): body = {**far, **close_, **body}
    else: body = {**far, **body, **close_}
    band = {p: c for p, c in beam.items() if abs(p[0] + .5) < 8}; body.update(rim({p: c for p, c in beam.items() if p not in band})); body.update(rim(band)); body.update(rim(cr))
    if lv > 1:
        g = glint(beam | cr, t, at0=20, span=44, x0=-14); body.update({p: 'W' for p, c in g.items() if c == 'W' and body.get(p) in ('s', 'o', 'u')})
    body.update(rim(arm)); o, lie = spill(fr, lv, t, ends, gold); return Look(close(body), glow=o, ground=(shine(fr, t) if lv == 3 else {}) | lie)
