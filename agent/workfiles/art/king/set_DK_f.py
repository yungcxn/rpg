# set_DK_f.py: the thousand eyes: a still black shape, and his court looks out of the cloth
from parts_e import *
NAME = 'the thousand eyes'
LINE = 'a still black shape without a face that glides; eyes open in the cloth of his cloak, look about and close, and the crown is a ring of eyes in gold lids'
LEVELS = ('a narrow black bell, three eyes that wake one after the other; the lids of the crown sleep, now and then one opens',
          'broad and hunched, seven eyes that wander under the cloth, all turn at once to where he goes; the crown is awake',
          'a mountain of cloth with one great eye in the breast and a dozen round it, eyes bulge out of its edge; more open in the shadow under him, and those he leaves behind him watch until they close')
BIG = '...WWWWW... .WWWWWWWWy. WWWWWWWWWyy .yWWWWWyyy. ...yyyyy...'
def eye(size, o, g=0, h=0):                          # o 0 shut 1 half 2 open, g h where it looks; 0,0 its middle
    if size == 1:
        if not o: return rows(-1, 0, 'ppw')
        return rows(-1, -1, 'pip') | {(x, 0): 'k' if x == g else 'W' if x < 1 else 'y' for x in (-1, 0, 1)} | ({(0, 1): 'w'} if o > 1 else {})
    if size == 2:
        if not o: return rows(-3, 0, 'p.....w .ppppw.')
        px = rows(-3, -1, '.piiip. pWWWWyw .wyyyw.') if o > 1 else rows(-3, -1, '....... pppppww .WWWyw.')
        for (x, y), c in {(g, -1 if h < 0 else 0): 'r', (g + 1, 0): 'k', (g, 0): 'k', (g, 1): 'r', (g + 1, 1): 'k'}.items():
            if o > 1 or y == 1: px[x, y] = c
        return px
    if not o: return rows(-6, 0, 'pp.........ww .pppp...pwww. ...ppppwww...')
    px = rim(rows(-5, -2, BIG), 'p') if o > 1 else rim(rows(-5, 0, 'WWWWWWWWWyy .yWWWWWyyy. ...yyyyy...'), 'p')
    px = {p: 'i' if c == 'p' and p[1] < 0 and p[0] < 2 else 'w' if c == 'p' and p[1] > 0 else c for p, c in px.items()}
    for (x, y), c in rows(-2 + g * 2, -2, '.rrr. rrWkr rkkkr rkkkw .rww.').items():
        if (x, y) in px and px[x, y] in 'Wy': px[x, y] = c
    return px
def life(i, t, lv):                                  # when eye i is open: each its own beat, one long look in 24 steps
    a = (t + i * 7) % 24; o = 0 if a < 3 else 1 if a == 3 else 2 if a < 20 else 1 if a == 20 else 0
    if lv == 1: a = (t + i * 8) % 24; o = 0 if a < 8 else 1 if a in (8, 22) else 2 if a < 22 else 0
    return o
def gaze(i, t, fr):                                  # they wander, then all look the same way
    if fr.act == 'walk': return {'right': 1, 'left': -1}.get(fr.dir, 0), {'up': -1}.get(fr.dir, 0)
    return ((0 if t % 24 > 13 else (-1, 0, 1, 1, 0, -1)[(t // 4 + i) % 6]), 0)
def crown(fr, lv, t):
    g = {1: '''
..s...s...s..
.sAo.sBo.sCo.
sAAAsBBBsCCCo
.sAo.sBo.sCo.
sssssssssssoo
uoouuoouuoouu''', 2: '''
.......s.......
..s...sBo...s..
.sAo.sBBBo.sCo.
sAAAosBBBosCCCo
.sAo..sBo..sCo.
sssssssssssssoo
osroosrsoosroou
uuouuuouuuouuuu''', 3: '''
........s........
.......sso.......
.s....sBBBo....s.
sDo.s.BBBBB.s.sEo
DDDosAsBBBosCosEE
sDo.sAAsBosCCo.Eo
.so..sAo.s.sCo.o.
.sssssssssssssso.
.uoouoouuoouoouu.
..uuouuuouuuouu..'''}[lv]
    rs = g.split(); w = len(rs[0]); x0, y0 = -(w // 2) - 1 + (w == 17), -len(rs); px = rows(x0, y0, g); at_ = {}
    for p, c in px.items():
        if c in 'ABCDE': at_.setdefault(c, []).append(p)
    for i, c in enumerate('DABCE'):
        if c not in at_: continue
        ps = at_[c]; xs = [x for x, _ in ps]; ys = [y for _, y in ps]; cx, cy = round(sum(xs) / len(xs)), round(sum(ys) / len(ys)); a = (t + 3 * i) % 24
        o = (a < 5 if lv == 1 else a > 2 if lv == 2 else a > 1); gx = gaze(i, t, fr)[0]
        for x, y in ps: px[x, y] = ('W' if x <= cx else 'y') if o else 'p' if y <= cy else 'w'
        if o:
            wide = max(xs) - min(xs) > 3
            for q in ([(cx + gx, cy), (cx + gx, cy + 1), (cx + gx, cy - 1)] if wide else [(cx + gx, cy), (cx + gx, cy + 1)]):
                if q in px and px[q] in 'Wy': px[q] = 'k'
            if wide: px.update({q: 'r' for q in ((cx + gx - 1, cy), (cx + gx + 1, cy)) if px.get(q) in ('W', 'y')})
        else: px.update({q: 'k' for q in ps if q[1] == cy})
    return px
FOLD = 'bnkknnkkkknkkkknnkkkknkkk'
def cloak(lv, d, t, go):
    n, a = (4, 1.) if go else (1, .6); w = lambda ph=0.: a * wave(t, n, ph); side = d == 'right'
    def tone(u, q, x, y):
        c = pick(FOLD, u + .04 * wave(t, n, -.3 * q) * q)
        return 'n' if c == 'b' and q > .55 else c
    if side:
        y0, y1, L, R = {1: (-17, 0, lambda q: -3.4 - 3 * q ** .4 - 6 * q ** 2, lambda q: 2 + 3.4 * q ** .4), 2: (-20, 0, lambda q: -7 - 7 * q ** 1.4 + 2 * (q < .06), lambda q: 4 + 3 * q ** .7), 3: (-20, 1, lambda q: -5 - 3.5 * q ** .4 - 6 * q ** 2, lambda q: 3 + 5 * q ** .5)}[lv]
    else:
        y0, y1, L, R = {1: (-17, 0, lambda q: -3 - 4.8 * q ** .28 - 2 * q * q, lambda q: 2 + 4.8 * q ** .28 + 2 * q * q), 2: (-19, 0, lambda q: -4 - 8 * q ** .22 - q, lambda q: 3 + 7.5 * q ** .34 + q), 3: (-20, 1, lambda q: -4 - 6 * q ** .3 - 3 * q ** 3, lambda q: 3 + 6 * q ** .3 + 3 * q ** 3)}[lv]
    k = (0, 2, 2)[lv - 1]; m = (3, 4, 5)[lv - 1]
    return sheet(y0, y1, lambda q: L(q) + w(.1) * q * q * (1.4 if side else .8), lambda q: R(q) + w(0) * q * q * .8, tone, lambda u: max(0, round(k * abs(sin(pi * (u * m + .06 * w(.3)))) ** .7 + (.6 * w(u) if lv == 1 else 0))))
EYES = {('down', 1): [(-3, -11, 2), (3, -7, 2), (-3, -4, 1)], ('down', 2): [(-6, -13, 2), (4, -14, 2), (5, -7, 2), (-3, -8, 2), (-8, -5, 1), (0, -3, 1)],
        ('down', 3): [(0, -10, 3), (-7, -16, 2), (7, -15, 2), (-9, -5, 2), (8, -4, 2), (-1, -3, 2), (-11, -10, 1), (11, -1, 1)],
        ('up', 1): [(2, -13, 2), (-3, -8, 2), (4, -4, 1)], ('up', 2): [(0, -11, 2), (-7, -13, 2), (6, -14, 2), (-5, -6, 2), (6, -6, 1), (0, -3, 1)],
        ('up', 3): [(0, -7, 3), (-7, -14, 2), (7, -13, 2), (0, -16, 2), (-10, -4, 2), (10, -5, 2), (-11, -9, 1), (3, -2, 1), (-11, 0, 1)],
        ('right', 1): [(0, -12, 2), (-3, -6, 2), (3, -4, 1)], ('right', 2): [(1, -14, 2), (-5, -11, 2), (2, -7, 2), (-9, -4, 2), (-2, -4, 1), (4, -2, 1)],
        ('right', 3): [(0, -10, 3), (-5, -16, 2), (-9, -5, 2), (6, -4, 2), (-2, -3, 2), (7, -8, 1), (-12, -2, 1), (-9, -11, 1)]}
def hood(lv, d):                                      # the head: black, no face
    g = {1: '.nnnkkkkk. nnkkkkkkkk nkkkkkkkkk nkkkkkkkkk nnkkkkkkkk .nkkkkkkk.', 2: '.nnnkkkkk. nnkkkkkkkk nkkkkkkkkk nkkkkkkkkk nkkkkkkkkk .nkkkkkkk.', 3: 'nnnkkkkkkk nnkkkkkkkk nkkkkkkkkk nkkkkkkkkk nkkkkkkkkk .nkkkkkkk.'}[lv]
    return rows(-5 + (d == 'right'), -24 - (lv == 3), g)
def under(fr, t):                                     # eyes in the shadow at his feet; walking, they stay behind and shut
    o = {}
    if fr.act == 'idle':
        pool = {(x, y): 'n' if (x + y) % 2 or (x / 15) ** 2 + ((y - 2) / 3.) ** 2 < .7 else 'k' for x in range(-17, 17) for y in range(-1, 7) if ((x + .5) / 17) ** 2 + ((y - 2) / 4.2) ** 2 < 1 + .12 * sin(x * 1.3 + t * pi / 12)}
        for i, (x, y, s) in enumerate(((-11, 4, 2), (3, 4, 2), (11, 3, 1), (-3, 5, 1))):
            a = (t + i * 6) % 24
            if a < 14: o |= move(rim(eye(s, 1 if a in (0, 13) else 2, gaze(i, t, fr)[0])), x, y)
        return {**pool, **o}
    for b in range(4):
        a = (t - b * 6) % 24; dx, dy = drift(fr, a); x, y = ((-7, 2), (6, 3), (-2, 4), (9, 2))[b] if fr.dir in ('down', 'up') else ((0, 1), (0, 4), (0, 2), (0, 5))[b]
        if a < (n := 6 if fr.dir in ('left', 'right') else 3): o |= move(rim(eye(2, 2 if a < n - 2 else 1 if a < n - 1 else 0, *gaze(b, t, fr))), x + dx, y + dy)
    return {(x, y): c for (x, y), c in o.items() if abs(x) < 38 and abs(y) < 20}
def dress(fr, level, t):
    d, lv = fr.dir, level; s = 'right' if d == 'left' else d; go = fr.act == 'walk'; body = rim(cloak(lv, s, t, go)); n = 4 if go else 1
    f2 = fr
    if d == 'left': f2 = at(fr.act, 'right', t)
    for i, (x, y, size) in enumerate(EYES[s, lv]):
        o = life(i, t, lv) if size < 3 else (0 if t % 24 == 11 else 1 if t % 24 in (10, 12) else 2); g, h = gaze(i, t, f2) if s != 'up' or not go else (0, -1)
        wx = round(1.3 * wave(t, 1, i * .37)) if lv > 1 and size < 3 else 0; e = move(eye(size, o, g, h), x + wx, y); body.update({p: c for p, c in rim(e).items() if p in body or c != 'k' or size < 3 and lv == 3})
    body.update(rim(hood(lv, s))); c = move(bend(crown(f2, lv, t), 0, 1, 4), s == 'right', (-22, -22, -23)[lv - 1]); body.update(rim(c))
    body = close(body)
    return Look(mirror(body) if d == 'left' else body, ground=under(fr, t) if lv == 3 else {})
