# set_DK_11.py: the spotless one: white from crown to boots, and the dirt of it lies under him in his own outline
from parts3_DK_10 import *
NAME = 'the spotless one'
LINE = 'He gets whiter and the ground gets darker.'
LEVELS = ('White clothes, a white crown on a black iron band, and where he stands and steps the grass turns black. He wipes his glove; a drop falls.',
          'All white now. The stain under him has his shape, down to the crown.',
          'The stain has eyes under its crown. When he walks it stays lying, looks after him, and then comes sliding after. The black climbs up his own crown too.')
FLOATS = True
CROWN = {1: '''
s......s......o
WW....WWy....Wy
WWy..WWWyy..WWy
nWWynWWWyynWWyk
bnnnnnnnnnnnnkk
ynnsnnnsnnnonnk
.kkkkkkkkkkkkk.''', 2: '''
.......s.......
s..s..WWy..o..o
W..W..WWy..y..y
WWyWy.WWy.WyyWy
nWWWnyWWynWyynk
bnnnnnsoonnnnkk
ynssnsWsoonoonk
bnnnnnsoonnnnkk
.kkkkkkkkkkkkk.''', 3: '''
........s........
s...s..WWy..o...o
Wy.WWy.WWy.WWy.Wy
WyyWWyyWWyyWWyyWy
nWWWWnWWWynWWyynk
bnWWnnnWynnnyynkk
ynnsnnssoonnonnkk
bnsWsnsWsonsyonnk
ynnsnnnsonnnonnkk
.kkkkkkkkkkkkkkk.'''}     # white enamel on black iron, and the black climbs
HAIR = {1: {}, 2: dict(w='s', u='W', k='k'), 3: dict(w='W', u='y', k='k')}
FACE = {1: {}, 2: dict(o='e', u='o', w='u'), 3: dict(o='e', u='o', w='u')}
COAT = '''
....WWsWWy....
..WWWWsWWWyy..
.WWWWWsWWWyyy.
.WyWWWsWWWyyy.
.WyWWWsWWWyyy.
.WyWWWsWWWyyy.
.WyyyyyyyyyRy.
.WyWWWsWWyyRy.'''
SIDE = '''
..WWWWy...
..WWWWWy..
..WWWWyy..
..WWWWyy..
..WWWWyy..
..WWWWyy..
..yyyyyy..
..WWWWyy..'''
def flathead(fr, lv):                                 # his hair combed flat: nothing sticks out, one line of light runs over it
    q = {}
    for (x, y), c in headpx(fr).items():
        h = fr.part[x, y] in ('hair', 'ink'); q[x, y] = (HAIR if h else FACE)[lv].get(c, c)
        if h and lv > 1 and fr.dir != 'up' and q[x, y] in 'Ws' and ((x - 1, y) not in fr.px or (x + 1, y) not in fr.px or fr.px.get((x + 1, y)) == 'k' or fr.part.get((x, y + 1)) == 'face'): q[x, y] = 'oy'[lv - 2]
    y1 = fr.head[3]
    if fr.dir == 'up':
        for y in range(y1 - 6, y1): q |= {(x, y): c for x, c in ((-3, 'uWy'[lv - 1]), (0, 'uoy'[lv - 1]), (3, 'uoy'[lv - 1]), (4, 'koy'[lv - 1]))}
    return q
SHAPE = '''
..xxxxxxxxxxxxxxxxxx..
xxxxxxxxxxxxxxxxxxxxxx
.xxxxxxxxxxxxxxxxxxxx.
......xxxxxxxxxx......
...xxxxxxxxxxxxxxxx...
..xxxxxxxxxxxxxxxxxx..
..xxxxxxxxxxxxxxxxxx..
..xxxxxxxxxxxxxxxxxx..
...xxxxxxxxxxxxxxxx...
...bbbbbbbbbbbbbbbb...
..xxxxxxxxxxxxxxxxxx..
..xxxxxxxxxxxxxxxxxx..
..xxxxxxxxxxxxxxxxxx..
..xxxxx.xxxxxx.xxxxx..
..xxxx...xxxx...xxxx..
..xxx.....xx.....xxx..
..xx......xx......xx..'''.split()
def aslant(lean, tall, y): n = tall * 4 / 17; return round(lean * min(y, n) + .3 * max(0, y - n))      # his body is pulled out aslant, head and crown lie whole at the far end
def laid(lean, tall):                                 # his shape laid down before him, tall rows of it
    o = {}
    for y in range(tall):
        r = SHAPE[min(len(SHAPE) - 1, int((y + .5) * len(SHAPE) / tall))]; o |= {(x - 11 + aslant(lean, tall, y), y + 1): c for x, c in enumerate(r) if c != '.'}
    return o
def wet(px):                                          # wet black: a cold light along its edge towards us
    return {(x, y): 'n' if (x, y + 1) not in px or (x + 1, y) not in px and (x, y + 2) not in px else 'k' for x, y in px}
def eye2(x, y, look, shut=0):                         # the two eyes of the stain, look (0..2, 0..1) where the pupil sits
    if shut: return rows(x - 4, y + 1, 'yyy..yyy')
    return rows(x - 4, y, 'WW....WW WWW..WWW') | {(x + e + look[0], y + 1): 'k' for e in (-4, 1)}     # slanting, evil
LAG = (0, .55, 1.4, 2.3, 3.1, 3.6, 3.7, 3.2, 2.1, 1., .3, 0)      # how far the stain is behind him: it stays, it looks, it slides after
def stain(fr, t, lv, d):
    walk = fr.act == 'walk'; fat = 1 if not walk and 17 <= t <= 20 else 0
    if lv == 1:
        r = 9 + (tide(t, (0, 0), (15, 0), (18, 3), (23, 0)) if not walk else 1.5 + 1.5 * wave(t, 4)); c = ell(1, 2, r, r * .36, .13, 2)
        return wet(c)
    k = LAG[t % 12] if walk and lv == 3 else (.5 + .25 * wave(t, 4)) if walk else 0; slide = 1 if walk and lv == 3 and t % 12 in (7, 8, 9) else 0
    lean, tall, dx, dy = 2., 17, 0, 0       # it lies aslant like a shadow, never straight under him: that is a plinth
    if d == 'right': dx = -5.2 * k; lean = 2. - .3 * k; tall -= 3 * slide
    if d == 'up': dy = 1.6 * k; tall = 17 - 1.2 * k - 2 * slide
    if d == 'down': lean = 2. - 1.4 * k; dy = -.7 * k; tall -= 3 * slide      # he walks over it: it turns round his heels to the other side
    if lv == 3: dy += .6
    tall = min(round(tall), 19 - round(dy)); own_ = move(laid(lean, tall), round(dx), round(dy)); c = set(own_)
    c |= ell(0, 0, 9, 1.8)
    if walk and k > .3:                               # it still hangs on his heels by a neck
        for i in range(20): u = i / 19; c |= ell(dx * u, 1 + dy * u, 3.5, 1.4)
    if fat: c |= {(x + a, y + b) for x, y in c for a, b in ((1, 0), (-1, 0), (0, 1)) if y > 1}
    o = wet({p for p in c if p[1] <= 19}); o |= {p: 'n' for p, q in own_.items() if q == 'b' and p in o}
    if lv == 3:
        ex, ey = round(dx) + aslant(lean, tall, tall * 6 / 17), round(dy) + round(tall * 6 / 17)
        look_ = ((2 if walk and k > .6 else 1 if t < 8 or walk else (0 if t < 13 else 1)), 0) if d != 'down' or not walk else ((2 if k > .6 else 1), 0)
        o |= eye2(ex, ey, look_, not walk and t in (4, 5) or walk and t % 12 == 10)
    return o
PRINT = {'v': ('.kk kkk kkk ... kk.', '.n. nkn .k. ... n..'), 'h': ('kk.kkk kk.kkk ...kk.', 'n..nk. n.nkn. ......')}
def printed(fr, t, lv):                               # his boots stay white, what they leave is black
    o = {}
    if fr.act != 'walk': return o
    for n in range(8):
        born = 3 * n; a = (t - born) % 24; v = fr.dir in ('up', 'down')
        if a > (3 if fr.dir == 'down' else 4) or a < 1: continue
        g_ = rows(*(((-5, 1)[n % 2], 0) if v else (-3, (-1, 2)[n % 2])), PRINT['v' if v else 'h'][a > 3]); g_ = {(x, -y if fr.dir == 'down' else y): c for (x, y), c in g_.items()}
        o |= onto(fr, t, a, flip(g_, fr.dir != 'left'))
    return o
def run(fr, t, lv, d, c):                             # dirt does not stay on him: a black drop runs down a fold and off the hem
    o = {}
    if lv == 1: return o
    for n in range(lv - 1):
        a = (t - 3 - 12 * n) % 24; x = {'up': (-6, 5), 'down': (-10, 9), 'right': (-7, -10)}[d][n]
        if a > 12: continue
        y = round(-8 + .02 * a * a + .55 * a if a < 9 else -1.5 + 2.2 * (a - 9)); y += (4 if d == 'down' else 0) + (3 if d == 'right' else 0)
        o |= {p: q for p, q in rows(x, y, 'n. kn kk').items()}
    return o
CLOTH = ('eWWWe WWWWW WWWWy eWyye .yy..', 'eWWWe WWWWW WWWny eWnke .yy..', 'eWWWe WWWnk WWnkk eWkke .yk..')
def seg(pts, w=2):                                    # a white sleeve along a broken line, its right and lower side in shade
    cells = set()
    for (x, y), (u, v) in zip(pts, pts[1:]):
        for i in range(13): a = lerp(x, u, i / 12), lerp(y, v, i / 12); cells |= {(round(a[0]) + j, round(a[1]) + k) for j in range(w) for k in range(w)}
    return rim({(x, y): 'y' if (x + 1, y) not in cells or (x, y + 1) not in cells else 'W' for x, y in cells})
def wiping(t, d, b):                                  # he takes a cloth and wipes his glove, twice, exact; then he lets the drop fall
    up = keyed(t, [(4, 0), (7, 1), (17, 1), (20, 0)]); s = (0, 0, 0, 0, 0, 0, 0, -1, 1, 1, -1, -1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)[t]
    dirt = 0 if t < 9 else 1 if t < 12 else 2
    if d == 'down':
        l = seg([(-7, -9), (-7, lerp(-5, -6, up)), (lerp(-7, -2, up), lerp(-4, -6, up))]); r = seg([(5, -9), (5, lerp(-5, -6, up)), (lerp(5, 1, up), lerp(-4, -5, up))])
        o = stack(l, r, rows(-1 + s, -8, CLOTH[dirt])) if up > .6 else stack(l, r)
    else:
        o = seg([(-2, -9), (-1, -6), (lerp(-1, 3, up), lerp(-4, -6, up))]); o = stack(o, rows(3 + s, -8, CLOTH[dirt])) if up > .6 else o
    return o
def drop(t, d):                                       # the drop out of the cloth
    if not 14 <= t <= 18: return {}
    return rows(0 if d == 'down' else 5, (-4, -3, -1, 1, 1)[t - 14], ('.k. .k.', '.k. kkn', '.k. kkk', 'k.k kkk', 'k...k .....')[t - 14])
KEYS = {'down': {1: [(-10, -7, 6), (-7, -9, 8), (-2, -10, 9)], 2: [(-10, -7, 6), (-7, -10, 9), (0, -13, 12)], 3: [(-10, -8, 7), (-8, -10, 9), (-4, -12, 11), (2, -18, 17)]},
        'up': {1: [(-11, -5, 4), (-9, -8, 7), (-2, -10, 9)], 2: [(-11, -5, 4), (-9, -8, 7), (0, -13, 12)], 3: [(-11, -6, 5), (-9, -9, 8), (-4, -11, 10), (2, -18, 17)]},
        'right': {1: [(-10, -5, -1), (-2, -10, 0)], 2: [(-10, -5, -1), (0, -13, 0)], 3: [(-10, -6, -1), (-7, -8, 0), (-4, -11, 0), (2, -23, 0)]}}
def cape(fr, t, lv, d):                               # stiff: a few straight pleats, it swings as one board
    sw = lambda v: (round(1.2 * wave(t, 4)) * v if fr.act == 'walk' else 0) - (1.5 * v if d == 'right' and fr.act == 'walk' else 0)
    f = folds([(0, 0, 'W'), (.16, .13, 'y'), (.22, .18, 'W'), (.4, .38, 'y'), (.46, .43, 'W'), (.64, .63, 'y'), (.7, .69, 'W'), (.84, .82, 'y'), (.94, .93, 'b')] if d != 'down' else [(0, 0, 'W'), (.1, .1, 'y'), (.14, .13, 'W'), (.2, .2, 'b'), (.25, .27, 'n'), (.4, .4, 'k'), (.7, .7, 'n'), (.76, .75, 'b'), (.8, .8, 'W'), (.88, .87, 'y'), (.95, .94, 'b')])
    w = KEYS[d][lv][-1][2]; c = cloth(KEYS[d][lv], f, sw, fr.bob)
    c = tongues(c, (lambda x: (1.4, 2.4, 3)[lv - 1] * (abs(x + .5) / w) ** 2.2) if d != 'right' else (lambda x: 2 * (-x / 24) ** 1.5 if x < 0 else 0))
    c = hemmed(c, 'nb' if lv == 1 else 'so', 1, 0)
    return cut(c, lambda x, y: y < -3 or abs(x + .5) > 6 + (y > 0) - (lv == 3 and y > 0)) if d == 'down' else c      # open in front: his white boots show
def tide(t, *keys): return keyed(t, keys)
def hemmed(c, l, n, up):
    low = {}
    for x, y in c: low[x] = max(low.get(x, -99), y)
    for x, y in low.items():
        for i in range(2): c[x, y - i] = l[1 - i] if l == 'nb' else ('s' if x < 3 else 'o') if i == 1 else 'W' if x < 3 else 'y'
    return c
PAD = {'down': ('.WWW. WWWWy ssssW', -9, 'WWW. WWWyy ooooy', 4), 'right': ('.WWWW. WWWWyy sssooo', -5)}
def dress(fr, level, t):
    d = side(fr); rt = fr.dir != 'left'; lv = level; M = lambda px: flip(px, rt); b = fr.bob; idle = fr.act == 'idle'
    c = cape(fr, t, lv, d); lg = legs(fr, 'W', 'y', 'W', 'y'); dirt = run(fr, t, lv, d, c); c = {**c, **{p: q for p, q in dirt.items() if p in c}}
    if d == 'down':
        arms = wiping(t, d, b) if idle else stack(arm(fr, -1, 'W', 'y', 'WW', y=-9 + b), arm(fr, 1, 'W', 'y', 'Wy', y=-9 + b))
        body = stack(c, lg, rows(-7, -10 + b, COAT.replace('R', 'y')), arms)
        if lv == 3: body = stack(body, rows(PAD[d][1], -11 + b, PAD[d][0]), rows(PAD[d][3], -11 + b, PAD[d][2]))
    elif d == 'up': body = stack(lg, c)
    else:
        body = stack(M(c), lg, M(rows(-5, -10 + b, SIDE)), M(wiping(t, d, b) if idle else arm(fr, 1, 'W', 'y', 'Wy', y=-9 + b)))
        if lv == 3: body = stack(body, M(rows(-5, -11 + b, PAD[d][0])))
    if lv == 3 and d == 'up': body = stack(body, rows(-10, -11 + b, PAD['down'][0]), rows(5, -11 + b, PAD['down'][2]))
    hd = flathead(fr, lv); body |= rim(hd) if d == 'up' else hd
    body |= crown(CROWN[lv], fr, t, x0=-7 - (lv == 3), wide=9, over='so', dx={'right': -1, 'left': 1}.get(fr.dir, 0))
    if idle and d != 'up': body |= {p: q for p, q in M(drop(t, d)).items()}
    gr = {**printed(fr, t, lv), **M({**stain(fr, t, lv, d), **{p: q for p, q in dirt.items() if p not in c}})}
    return done(body, fr, ground=gr)
