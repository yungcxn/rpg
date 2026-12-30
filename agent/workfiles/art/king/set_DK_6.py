# set_DK_6.py: the crown is on somebody taller: a boy, and over him in empty air the crown of the one who stands there with him
from parts3_DK_6 import *
NAME = 'the crown is on somebody taller'
LINE = 'The crown is not on his head. It is on whoever stands there with him.'
LEVELS = ('a heavy crown hangs in the air above him; when he stops it bows down to look at him, and there are bigger footprints beside his', 'two calm eyes open under the crown, over a collar with nobody in it', 'a long violet coat with empty sleeves hangs round the boy, and nobody is seen in it')
FLOATS = True
CROWN = {1: '''
.s....Ws....o.
Wso.w.so.w.sou
.skkukssku.kou
WskkwkssokwkoU
WsskkkssokkooU
WssssssssooooU
kuuuuuuuwwwwwk
sssssspiooooou
ssssssnpooooou
usssssooooouuw
..uuuuuwwwww..''', 2: '''
.......W........
.s....WsU....o..
Wso.w..so..w.sou
.s.kuk.so.kukko.
WskkukWssokwkkoU
WsskkksssokkkooU
WssssssssoooOooU
kuuuuuuuuwwwwwwk
ssipssssipssoipu
sspnssssnpoooppu
usssssssoooooouw
.uussssooouuuww.
...uuuuuwwwww...''', 3: '''
........W.........
.W.....WsU.....s..
Wso.....s.....sou.
.s..w..Wso..w..o..
WsokukkssokkuksoU.
WsskkukssokwkkooU.
WssssssssssoooooU.
kuuuuuuuuuwwwwwwk.
sssspissspioosspi.
sssspnssspnooospn.
kuuuuuuuuuwwwwwwk.
ussssssssooooooow.
.uusssssooooouww..
...uuuuuuwwwww....'''}
CROWN = {k: v.replace('O', 'o').replace('U', 'u') for k, v in CROWN.items()}
PALE = dict(o='e', u='o')
VIO = folds([(0, 0, 'i'), (.06, .05, 'p'), (.17, .14, 'n'), (.24, .2, 'p'), (.4, .34, 'n'), (.46, .42, 'p'), (.62, .6, 'n'), (.7, .68, 'p'), (.82, .8, 'n'), (.93, .92, 'k')])
BACKV = folds([(0, 0, 'i'), (.05, .05, 'p'), (.16, .13, 'n'), (.22, .18, 'p'), (.36, .3, 'n'), (.41, .35, 'i'), (.45, .39, 'p'), (.58, .55, 'n'), (.66, .62, 'p'), (.78, .75, 'n'), (.84, .82, 'p'), (.93, .92, 'n')])
COAT = {2: [(-17, -9, 8), (-15, -12, 11), (-11, -13, 12), (-3, -14, 13)], 3: [(-17, -9, 8), (-15, -12, 11), (-11, -13, 12), (-5, -13, 12), (0, -15, 14), (4, -17, 16)]}
SIDE = {2: [(-17, -8, 0), (-15, -10, 1), (-11, -11, 1), (-3, -13, 0)], 3: [(-17, -8, 0), (-15, -10, 1), (-11, -11, 1), (-5, -13, 0), (0, -17, 1), (4, -22, 2)]}
OPEN = {2: [(-17, -8, 7), (-12, -6, 5), (-3, -8, 7)], 3: [(-17, -8, 7), (-12, -6, 5), (-4, -7, 6), (4, -10, 9)]}
def between(keys, y): return round(curve([(a, l) for a, l, _ in keys], y)), round(curve([(a, r) for a, _, r in keys], y))
def neck(cx, w, y, up):                               # the collar: a ring of cloth seen from above, empty; behind him its far side, before him its near one
    far, near = {}, {}
    for x in range(-w, w):
        u = (x + .5) / w; h = round(2.6 * math.sqrt(max(0, 1 - u * u)))
        for j in range(y - 3 - h, y + 1): far[cx + x, j] = 's' if j == y - 3 - h else 'o' if j == y - 2 - h and u > 0 else 'k' if j > y - h else 'n'
        for j in range(y + h - 3, y + h + 1): near[cx + x, j] = ('s' if u < .1 else 'o') if j == y + h - 3 else 'i' if u < -.7 else 'p' if u < .35 else 'n'
    return far, near
def sleeve(s, sw, side):                              # an empty sleeve: it hangs, and its cuff is a dark hole in gold
    keys = [(-14, -13, -10), (-11, -16, -11), (-6, -17, -12), (-3, -18, -12)] if not side else [(-14, -9, -4), (-11, -10, -4), (-6, -11, -5), (-3, -12, -5)]
    c = cloth(keys, folds([(0, 0, 'i'), (.25, .2, 'p'), (.75, .7, 'n')] if s < 0 or side else [(0, 0, 'n'), (.3, .3, 'p'), (.8, .8, 'n')]), sw)
    y = max(p[1] for p in c); xs = [p[0] for p in c if p[1] == y]; a, z = min(xs), max(xs)
    for x in range(a, z + 1): c[x, y] = 's' if x < z - 1 else 'o'; c[x, y + 1] = 'k' if a < x < z else 'o'
    for x in range(a + 1, z): c[x, y + 2] = 'o' if x < z - 1 else 'u'
    return ringed(c if s < 0 else {(-1 - x, j): q for (x, j), q in c.items()})
def coat(fr, level, t, bow):                          # (behind him, before him)
    d, walk = fr.dir, fr.act == 'walk'; side = d == 'right'; up = d == 'up'; sw0 = hang(fr, t, 1.8, .5)
    sw = (lambda v: -abs(sw0(v)) - (1.5 * v if walk else 0)) if side else sw0; lift = -round(bow)
    c = cloth((SIDE if side else COAT)[level], BACKV if up else VIO, sw)
    if not up:
        for (x, y) in list(c):
            if side: l, r = round(curve([(-17, 0), (-11, -2), (4, -5)], y)), 99
            else: l, r = between(OPEN[level], y)
            v = (y + 17) / ((-3 if level == 2 else 4) + 17); x1 = x - round(sw(v))
            if l <= x1 <= r: c[x, y] = 's' if x1 == l else 'o' if x1 == r else 'k' if x1 in (l + 1, r - 1) or y < -12 else 'n' if (x1 - l) % 5 == 3 else 'k'
            elif not side and x1 > r: c[x, y] = 'pppnnnpnnn'[min(9, x1 - r - 1)]
    cut_ = fingers(t, walk, *({2: ((-17, -8, 2), (-8, 0, 2), (0, 8, 2), (8, 17, 2)), 3: ((-18, -7, 3), (-7, 6, 2), (6, 18, 3))} if not side else {2: ((-15, -8, 2), (-8, 6, 2)), 3: ((-22, -9, 2), (-9, 5, 2))})[level])
    c = ringed(biggest(tongues(c, cut_, 'os' if level == 3 else 'o'))); far, near = neck(-2 if side else 0, 6 if side else 9, -17, up)
    back = over(ringed(far), c) if not up else {}; o = back
    if level == 3:
        lag = hang(fr, t, 2.2, .7, .3); a, b = sleeve(-1, lag, side), {} if side else sleeve(1, lambda v: -lag(v) * .7, side)
        o = over(o, a, b) if not up else over(a, b, c)
    elif up: o = c
    return move(o, 0, lift), move(over(ringed(far), {}), 0, lift) if up else {}, move(ringed(near), 0, lift) if up else {}
V = ('.... WWWW WppW', '.... WWWp .WWp', '.... pWWW pWW.')
def eyes2(d, x, y, look, shut, k):                    # two calm eyes, bigger than his; look 1: down at him
    if d == 'up': return {}
    o = {}
    for a in ((-6, 3) if d == 'down' else (4,)):
        g = ('.... pppp ....' if shut else V[0] if look else V[1] if a < 0 or d != 'down' else V[2]).split()
        o.update(move(ringed(rows(a, 0, ' '.join(g))), 0, round(k * (a + 2) * .6)))
    return move(o, round(x), round(y))
def pose(fr, t):                                      # how far the tall one bows (0..1), his sway and his tilt
    if fr.act == 'walk': return 0, 1.4 * wave(t, 2, -.1), 1 if t % 12 in (3, 4, 9, 10) else 0
    return keyed(t, (0, 0), (7, 0), (11, 1), (17, 1), (22, 0)), 0, 0
def dress(fr, level, t):
    d = fr.dir
    if d == 'left': return turnq(dress(at(fr.act, 'right', t), level, t))
    b = fr.bob; walk = fr.act == 'walk'; side = d == 'right'; up = d == 'up'; bow, sx, sy = pose(fr, t); behind, front, glow, ground = {}, {}, {}, {}
    him = {p: PALE.get(c, c) if fr.part[p] == 'face' else c for p, c in fr.px.items()}
    if bow > .5 and 12 <= t <= 14: him.update(eyes(fr, 'u', 'k'))
    x0 = (-3 - (3 if walk else 0) + 2 * bow) if side else sx; y0 = (-27, -29, -30)[level - 1] + up * (level == 3) + sy + ((2.4, 2, 2)[level - 1] * bow if not up else -.6 * bow)
    k = (.16 + .12 * bow) if side else (-.14 - .08 * bow + (.05 * wave(t, 2) if walk else 0)) * (-1 if up else 1)
    cr = hung(CROWN[level], x0, y0, k, t)
    ground = dents(fr, t, 9, 1 + (level > 1), back=4) if walk or level < 3 else {}
    if level > 1:
        behind, mid, near = coat(fr, level, t, 0)
        if up: him = over(mid, him, behind, near); behind = {}
        front.update(eyes2(d, x0, y0 + 1, bow > .5, t in (14, 15) or walk and t == 5, k))
    front.update(cr)
    return done(Look(him, behind, front, glow, ground))
