# set_DK_23.py: the king they beheaded: a red ribbon at his throat, and a head that comes after the body; at last he lifts it like a hat
from parts3_DK_20 import *
NAME = 'the king they beheaded'
LINE = 'They cut his head off, and he put it back.'
LEVELS = ('a thin gap runs through his neck over the red ribbon, and his head comes a beat after his body', 'the head sits askew over the gap, and he sets it straight with both hands', 'the head hangs in the air over the ribbon, and he lifts it like a hat to greet you')
FLOATS = True
CROWN = {1: '''
.......W.......
.s....Wso......
Wso...Wso..ok..
.sso.WssookoU..
.sssssssookokU.
.sssssssoookoU.
.suusuuouuoU...
.uuuuuuuwwwww..''', 2: '''
.......W.......
......Wso......
.s....Wso...k..
Wso.s.Wso..osk.
.ssoso.so.kookU
.ssssssssokokoU
.sssssssooookU.
.suusuuouuouw..
.ssssssssoooU..
.uuuuuuuwwwww..''', 3: '''
.......W........
......WsU.......
......Wso.......
.W....Wso...ko..
WsU.s.sso..osk..
WsoWso.so.sokoU.
.sosso.sokooksoU
.ssssssssssokoko
.sssssssssoooku.
.suusuusuuouuw..
.sssssssssoooU..
.uuuuuuuuwwwww..'''}
CROWN = {k: v.replace('U', 'u') for k, v in CROWN.items()}
C = folds([(0, 0, 'n'), (.09, .07, 'k'), (.78, .8, 'n'), (.84, .86, 'k')])
S = folds([(0, 0, 'n'), (.12, .08, 'k'), (.4, .3, 'n'), (.48, .38, 'k')])
B = folds([(0, 0, 'n'), (.07, .05, 'k'), (.26, .2, 'n'), (.32, .26, 'k'), (.52, .5, 'n'), (.57, .55, 'k'), (.76, .76, 'n'), (.8, .8, 'k')])
def front(u, v, x, y): return 'yb'[x > 0] if abs(x + .5) > (3 if y < -4 else 2) else 'k' if y >= -2 and x in (-1, 0) else 'W' if x < 1 else 'y'
def prof(u, v, x, y): return pick('byyW', u) if y < -4 else pick('bbyy', u)
P = dict(amp=2.4, leg=('w', 'k', 'n', 'k'),
    capeF={2: [(-10, -7, 6), (-5, -9, 8), (0, -11, 10)], 3: [(-10, -8, 7), (-6, -11, 10), (0, -13, 12), (4, -15, 14)]},
    capeS={1: [(-10, -5, -2), (-6, -7, -2), (-3, -8, -3)], 2: [(-10, -6, -1), (-5, -10, -2), (1, -14, -2)], 3: [(-10, -6, -1), (-6, -10, -1), (0, -15, -1), (4, -21, -2)]},
    capeB={1: [(-10, -5, 4), (-7, -7, 6), (-2, -8, 7)], 2: [(-10, -6, 5), (-6, -9, 8), (0, -11, 10)], 3: [(-10, -7, 6), (-6, -11, 10), (0, -13, 12), (5, -15, 14)]},
    foldF=C, foldS=S, foldB=B, hem={1: 'y', 2: 'by', 3: 'yb'},
    cutF={2: ((-11, 0, 3), (0, 11, 3)), 3: ((-17, -7, 3), (-7, 7, 2), (7, 17, 3))}, cutS={1: ((-8, -2, 1),), 2: ((-14, -8, 2), (-8, -1, 2)), 3: ((-25, -15, 3), (-15, -6, 2), (-6, 0, 2))},
    cutB={1: ((-8, 0, 2), (0, 8, 2)), 2: ((-11, 0, 4), (0, 11, 4)), 3: ((-17, -6, 3), (-6, 6, 4), (6, 17, 3))},
    coatF={1: ([(-9, -5, 4), (-6, -5, 4), (-3, -6, 5)], front), 2: ([(-9, -5, 4), (-6, -5, 4), (-2, -7, 6)], front), 3: ([(-9, -5, 4), (-6, -5, 4), (-1, -7, 6)], front)},
    coatS={1: ([(-9, -4, 1), (-6, -4, 1), (-3, -5, 2)], prof), 2: ([(-9, -4, 1), (-6, -4, 1), (-2, -5, 2)], prof), 3: ([(-9, -4, 1), (-6, -4, 1), (-1, -6, 3)], prof)})
def pose(fr, t, lv):                                  # the head: dx, dy, tilt, and how high his hands are (0..1)
    walk = fr.act == 'walk'; lag = late(fr, t, 2) - fr.bob; side = fr.dir == 'right'
    if walk:
        back = ((-1, -1, -2, -2, -1, -1) if lv > 1 else (-2, -2, -2, -1, -1, -1))[t % 6] if side else 0; sideways = 0 if side else round((.6, 1, 1.4)[lv - 1] * math.sin(2 * math.pi * (t / 6 - (.2 if lv > 1 else .03))))
        if lv == 3: return back - 1, -5 + (0, 0, 1, 1, 0, -1)[t % 6], (-.08 if side else .07 * math.sin(2 * math.pi * t / 6)), 0
        return (back + (lv == 1) if side else sideways), lag, (0 if lv == 1 else -.1 if side else .13), 0
    if lv == 1: return tide(t, (0, 0), (9, 0), (12, 2), (17, 2), (19, 0)) * (-1 if side else 1), 0, 0, 0
    if lv == 2:
        ask = 1 - keyed(t, ((0, 0), (10, 0), (13, 1), (18, 1), (21, 0))); up = keyed(t, ((0, 0), (6, 0), (9, 1), (15, 1), (18, 0)))
        return round(1.4 * ask) * (-1 if side else 1), 0, .15 * ask, up
    up = keyed(t, ((0, 0), (5, 0), (8, 1), (17, 1), (20, 0))); lift = keyed(t, ((0, 0), (8, 0), (11, 1), (15, 1), (18, 0)))
    return round(-3 * lift), -5 - round(4 * lift) + (1 if t in (2, 3, 4, 21, 22) else 0), -.12 * lift, up
def raised(up, side_, top, dx=0):                     # an arm lifted to the head: grey sleeve, white glove with a thumb
    x = 7; y = round(lerp(-3, top, up)); o = reach([(6, -8), (9, round(lerp(-6, -8, up))), (x + 1 + dx, y + 3)], 2.6, lambda s, v: 'y' if v < .5 else 'b')
    g = rows(x - 1 + dx, y - 1, '.WW WWy WWy .y.') if up > .5 else rows(x + dx, y + 2, 'Wy WW'); q = stack(o, g); return q if side_ > 0 else mirror(q)
def tails(fr, t, lv, x, y):                           # the bow at his throat and the two ends of the ribbon: they hang, at 3 they stream off to one side through the gap
    walk, d = fr.act == 'walk', fr.dir; o = {}; ph = t / 6 if walk else t / 12; away = -1 if d != 'down' else 1
    if lv == 1 and d == 'down': return rim(rows(-2, y, 'rr.rr .rrw. .r.w. rr.rw r...r'))
    if lv == 2 and d in ('down', 'up'):
        for s in (-1, 1): o |= rim({(x + (0 if s < 0 else 1) + s * round(1 + j * .35 + (.7 * math.sin(2 * math.pi * (ph - j * .12))) * j / 6) + q, y + 1 + j): 'r' if q == 0 or s < 0 else 'w' for j in range(6 + (s > 0)) for q in (0, 1)})
        return o | rim(rows(x - 2, y, 'rrrrrw .rrrw.'))
    if lv == 1: return rim(rows(x - 1, y - 1, 'rr. rrr .rw .r. .w.' if d == 'up' else '.rr rrw .r. rw. r..'))
    n = {2: 9, 3: 17}[lv]
    for i in ((0, 1) if lv == 3 else (0,)):                                  # two ends, one above the other, apart towards their tips
        m = n - 6 * (1 - i) if lv == 3 else n - 2 * i
        def p(u, i=i):
            w = (1.9 + .5 * i) * u * math.sin(2 * math.pi * (ph - u * .8 + .3 * i))
            return (x + away * u * m, y + w + (-3.5 if i else 3.) * u) if lv == 3 else (x + away * u * (3 + 3 * i), y + w * .6 + u * (n - 2 * i))
        o |= rim(ribbon(p, (lambda q: 1.9 - .5 * q) if lv == 3 else (lambda q: 2.1), lambda q, v: '.' if q > .92 and .3 < v < .7 and lv < 3 else 'w' if .4 < q < .52 else 'r', 60))
    return o | rim(rows(x - (away < 0), y - 1, 'rr rr'))
def dress(fr, level, t):
    lv, d, b, walk = level, fr.dir, fr.bob, fr.act == 'walk'; side = d == 'right'; up = d == 'up'
    if d == 'left': q = dress(at(fr.act, 'right', t), lv, t); return turnq(q)
    L = man(fr, t, lv, P); dx, dy, k, hands = pose(fr, t, lv); A = ('y', 'b', 'Wy')
    if up: dx, k = -dx, -k
    hd = dict(headpx(fr))
    if lv == 3 and not walk and 11 <= t < 15: hd |= eyes(fr, 'w', 'w')
    hc = rim(stack(hd) | crown(CROWN[lv], fr, t, x0=-7 - (side), k=0, wide=5)); hc = move(lean(hc, k), dx, dy)
    if lv < 3: hc = move(hc, 0, -3)
    y = -10 + b
    if up: collar = rows(-6, y - 1, 'n..........n nkkkkkkkkkkn .kkkkkkkkkk.') if lv < 3 else rows(-6, y - 1, 'nnkkkkkkkknn nkkkkkkkkkkn nkkkkkkkkkkn'); band = rows(-4, y - 2, 'rrrrrrrw') if lv < 3 else rows(-4, y - 1, '.rrrrrr.')
    elif side: collar = rows(-6, y - 1, 'nn..... nkk.... nkkkWWy'); band = rows(-3, y, 'rrrrr')
    else: collar = rows(-7, y - 1, 'nn..........kn nkk........kkn .nkkWWWWyykkn.'); band = rows(-4, y, 'rrrrrrrw')
    base = [L['cape'], L['legs'], L['coat']] if not up else [L['legs'], L['cape']]
    ar = []
    if hands < .15 or lv == 3 or side:
        if side: ar = [arm(fr, 1, *A, y=-8 + b, n=4)] if hands < .15 else []
        elif not up: ar = [arm(fr, 1, 'y', 'b', 'Wy', y=-8 + b, n=4)] + ([arm(fr, -1, *A, y=-8 + b, n=4)] if hands < .15 else [])
    body = stack(*base, *ar, collar, band)
    tie = tails(fr, t, lv, -4 if side else (-3 if up and lv != 2 else 0 if lv < 3 else 4), y - (lv == 3) + (0 if d == 'down' else 1))
    raise_ = {}
    if hands >= .15:
        top = -13 + dy - 2 * (lv == 2); s2 = move(raised(hands, -1, top, 0), min(0, dx) if lv == 3 else 0, 0)
        raise_ = s2 if lv == 3 else {**s2, **raised(hands, 1, top)}
        if side: raise_ = move(mirror(raised(hands, -1, top, -5)), -1 + dx, 0)
        if up and lv == 3: raise_ = mirror(raise_)
    puff = {}
    if not walk and lv > 1:
        a = t - (13 if lv == 2 else 18)
        if 0 <= a < 5: puff = {**rows(-9 - a, -11 - a // 2, ('WW yW', '.W Wy', 'y')[a // 2]), **rows(7 + a, -11 - a // 2, ('WW Wy', 'W. yW', 'y')[a // 2])}
    if lv < 3:                                        # the cut: one row of nothing between his chin and the ribbon
        chin = {}
        for x, v in hc: chin[x] = max(v, chin.get(x, -99))
        body = rim({**body, **tie}); tie = {}; body = {(x, v): c for (x, v), c in body.items() if not (x in chin and v <= chin[x] + 1)}
        body |= {(x, v): 'k' for x, v in list(body) if x in chin and v == chin[x] + 2}
    body = {**body, **tie, **hc}
    return done(body, fr, front=raise_, glow=puff)
