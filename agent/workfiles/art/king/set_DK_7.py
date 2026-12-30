# set_DK_7.py: the window that is not there: a king all in black who is only seen where the bars of light of an unseen window fall on him
from parts3_DK_6 import *
NAME = 'the window that is not there'
LINE = 'The light of a window falls on him, and there is no window.'
LEVELS = ('one bar of light lies over his eyes, wherever he goes; when he stands it opens a little', 'bars of light lie on the grass and on him, and stand still while he walks through; when he stands they go out, all but the one over his eyes', 'the light turns to gold; somebody passes behind the window, and his shadow stops beside the king, reaches for the crown and goes over him')
CROWN = {1: '''
......s.......
......s.......
.s....so....s.
.s....so....o.
.s...Wsoo...o.
.ss..Wsoo..oo.
.Wsssssooooou.
.WspssipsoopU.
.sssssoooouuU.''', 2: '''
.......s.......
.......s.......
.......s.......
s.....sso.....s
s.....Wso.....o
s....WssoU....o
ss...WspoU...oo
sss.WssioUU.ooo
WsssssspooooooU
WspssipspoipspU
.sssssssoooouu.''', 3: '''
........s........
........s........
.......sso.......
s..s...sso...s..s
s..s...sso...o..o
s..s..Wssou..o..o
ss.s..WspoU..o.oo
.ssss.WsioU.oooo.
.WssssssoooooooU.
.WspssipsoopsopU.
.ssssssssoooouuU.
..sWsWsWosososo..'''}
CROWN = {k: v.replace('U', 'u') for k, v in CROWN.items()}
FRONT = {1: [(-11, -7, 6), (-9, -8, 7), (-4, -8, 7), (0, -9, 8)], 2: [(-11, -8, 7), (-9, -10, 9), (-4, -9, 8), (0, -10, 9), (2, -12, 12)], 3: [(-11, -8, 7), (-9, -11, 10), (-5, -10, 9), (-1, -11, 10), (2, -13, 14), (4, -14, 20), (5, -14, 24)]}
SIDE = {1: [(-11, -6, 4), (-9, -6, 4), (-4, -7, 4), (0, -9, 3)], 2: [(-11, -7, 4), (-9, -8, 4), (-4, -9, 4), (0, -13, 4), (2, -16, 3)], 3: [(-11, -7, 4), (-9, -8, 4), (-4, -13, 4), (0, -20, 4), (3, -27, 3)]}
RED = folds([(0, 0, 's'), (.05, .05, 'r'), (.2, .16, 'w'), (.26, .22, 'r'), (.42, .38, 'w'), (.47, .43, 'r'), (.63, .6, 'w'), (.7, .67, 'r'), (.84, .82, 'w'), (.95, .95, 'u')])
def full(fr, level, t):                               # the king as he would look in broad daylight
    d, walk, b = fr.dir, fr.act == 'walk', fr.bob; side, up = d == 'right', d == 'up'; s0 = hang(fr, t, 1.8, .5); sw = (lambda v: -abs(s0(v)) - v * walk) if side else s0
    c = cloth((SIDE if side else FRONT)[level], RED, sw, b)
    c = tongues(c, fingers(t, walk, *(((-9, 0, 1.5), (0, 9, 1.5)) if level == 1 else ((-14, -5, 2), (-5, 4, 2), (4, 24, 2)))), 'os')
    o = ringed(biggest(c)); h = headpx(fr); body = {p: q for p, q in fr.px.items() if p not in h}
    if not up:
        for y in range(-10, 0):                       # coat and shirt between the two sides of the cape
            l, r = (-1, 3) if side else (-4 - (y > -5), 3 + (y > -5))
            for x in range(l, r + 1): o[x, y + (b if y < -6 else 0)] = 'k' if x in (l, r) and not side else 's' if y == -5 else 'n' if y > -5 else 'W' if x < 0 or side else 'y'
    o = over({p: q for p, q in body.items() if p[1] > -3}, o)
    collar = {(x, y + b): ('W' if x < 1 else 'y') if (x + y) % 4 else 'k' for y in (-11, -10) for x in (range(-7, 7) if not side else range(-6, 4))}
    return over(o, ringed(collar), {p: 's' if q == 'o' and p[0] < 0 and not side else q for p, q in h.items()})
PER = 32
def world(fr, t): vx, vy = SPEED[fr.dir] if fr.act == 'walk' else (0, 0); return round(vx * t), round(vy * t)
def bars(level, X, Y, him=False, shut=(0, 0), w=1):       # the bars of the world: where they lie, one slant, two to a stretch of 32, a broad and a narrow one; on him they are thinner; shut: how far each has closed
    u = (X + 2 * Y) % PER; q = 0
    for (a, z), s in zip(((0, 10), (18, 24)) if him or level == 2 else ((0, 10), (18, 25)), shut):
        c, h = (a + z) / 2, (z - a) / 2 * (1 - s) * w; d = abs(u + .5 - c)
        if d < h: q = 1 if him and d > h - 1 else 3 if not him and h > 3.6 and d < h - 2.6 else 2
    return q
def eyebar(x, y, b, wide):                            # the bar that never fails, over his eyes
    u = 2 * (y - b) + x + 24.5; return 2 if -5 - wide < u < 5 + wide * 1.6 else 1 if -7 - wide < u < 7 + wide * 1.6 else 0
WHO = """
......kkkkk........
.....kkkkkkk.......
.....kkkkkkk.......
.....kkkkkkkk......
.....kkkkkkk.......
......kkkkk........
.......kkk.........
.....kkkkkkk.......
...kkkkkkkkkkk.....
..kkkkkkkkkkkkk....
..kkkkkkkkkkkkk....
.kkkkkkkkkkkkkk....
.kkkkkkkkkkkkkkk...
.kkkkkkkkkkkkkkk...
.kkk.kkkkkkk.kkk...
.kkk.kkkkkkk.kkk...
.kkk.kkkkkkk.kkk...
.kk..kkkkkkk..kk...
.....kkkkkkkk......
....kkkkkkkkk......
....kkkkkkkkkk.....
....kkkkkkkkkk.....
...kkkkkkkkkkk.....
...kkkkkkkkkkkk....
...kkkkkkkkkkkk....
"""
STEP = ('....kkk...kkk...... ....kkk...kkk...... ....kkk....kkk..... ...kkk.....kkk..... ...kkkk....kkkk....', '.....kkkkkkk....... .....kkkkkk........ ......kkkkk........ ......kkkkk........ ......kkkkkk.......')
REACH = """
...............kkk.
..............kkkkk
.............kkkkk.
...........kkkkk...
.........kkkkkk....
.......kkkkkk......
......kkkkk........"""
def someone(t, walk):                                 # who passes behind the window: the cells his shadow covers; standing, he stops there and reaches for the crown
    if walk: x = lerp(-50, 50, t / 24)
    else: x = keyed(t, (0, -50), (7, -21), (14, -21), (22, 50)) if t < 22 else -50
    go = walk or not 6 <= t <= 14; q = rows(0, 0, WHO + STEP[t % 6 < 3 if go else 0]); x0, y0 = round(x) - 8, -24 - round(x * .2) - (go and t % 3 == 0)
    if not walk and 8 <= t <= 14: q.update(rows(5, 3 + 2 * (t in (8, 14)), REACH))
    return {(i + x0 + (14 - j) // 5, j + y0) for i, j in q}
def lerp(a, b, k): return a + (b - a) * k
def pool(x, y, S, T=13):                                    # the bars run out into points, the outer ones are shorter: 0 no light here .. 1 full
    v = (x + 2 * (y - 3)) / (30 if S > 40 else 26); s = abs(2 * x - (y - 3)) / 2
    return 0 if abs(v) >= 1 else min(1, max(0, (S * math.sqrt(1 - v * v) - s) / T))
def dress(fr, level, t):
    d = fr.dir
    if d == 'left': return turnq(dress(at(fr.act, 'right', t), level, t))
    b = fr.bob; walk = fr.act == 'walk'; side = d == 'right'; up = d == 'up'; f = level - 1; ground = {}
    man = over(full(fr, level, t), ringed(crown(CROWN[level], -17 + b, t, dx=-1 if side else 0))); ox, oy = world(fr, t)
    open_ = keyed(t, (0, 0), (8, 0), (12, 7), (17, 7), (22, 0)) if level == 1 and not walk else 0
    shut = tuple(keyed(t - k, (0, 0), (6, 0), (10, 1), (13, 1), (18, 0)) for k in (2, 0)) if level == 2 and not walk else (0, 0)      # at level 2 the light fails now and then, all but the bar over his eyes
    o = {}; who = someone(t, walk) if level == 3 else ()
    for (x, y), c in man.items():
        v = eyebar(x, y, b, open_)
        if level > 1 and (x, y) not in who: v = max(v, bars(level, x + ox, y + oy, True, shut))
        o[x, y] = 'k' if v == 0 or c == 'k' else c if v == 2 else DARKER.get(c, c)
    tips = {}; cr = crown(CROWN[level], -17 + b, 12, dx=-1 if side else 0)
    for x, y in cr:                                   # in the dark only the tips of the crown are seen
        if y < -22 + b and all((x + i, y - 1) not in cr for i in (-1, 0, 1)) and o[x, y] == 'k': tips[x, y] = 's' if x < 2 else 'o'
    for x in range(-32, 32):
        for y in range(-44, 20):
            if level == 1: e = pool(x, y + 16 - b, 27 + open_, 13 + 2.4 * open_); inn = e and abs(2 * (y - b) + x + 24.5) < (5 + open_ * 1.3) * e
            else: w = pool(x, y, (27, 34)[f - 1]); inn = w and bars(level, x + ox, y + oy, False, shut, w)
            if inn: ground[x, y] = 's' if level == 3 and inn == 3 else 'l'
            if (x, y) in who and (x + y) % 2 and (abs(x + .5) < 23 or abs(x + .5) < 27 and y % 2 or abs(x + .5) < 30 and y % 2 and (x + y) % 4 == 1): ground[x, y] = 'n'      # he comes out of nothing and goes into it
    glow = {}
    for a, x0, y0, dx, dy in ((0, -20, 2, 9, 9), (9, 12, -14, 8, 10), (15, -26, -2, 11, 8)) if level > 1 else ((11, 11, -20, 6, 7), (13, -19, -8, 7, 6)):   # dust in the light, seen only where a bar lies
        k = (t - a) % N; k2 = k / 12
        if k < 12 and (level > 1 or not walk):
            for (x, y), c in rows(round(x0 + dx * k2 + math.sin(k * .8)), round(y0 + dy * k2), ('.s sW', 'Ws s.', 's. Ws')[k // 2 % 3]).items():
                if ground.get((x, y)) in ('l', 's') and (x, y) not in o: glow[x, y] = c
    return done(Look(over(o, tips, eyes(fr, 'W', 'k')), ground=ground, glow=glow))
DARKER = {'W': 'y', 'y': 'n', 's': 'o', 'o': 'u', 'u': 'w', 'r': 'w', 'w': 'k', 'n': 'k', 'p': 'n', 'i': 'p', 'b': 'n', 'e': 'u'}
