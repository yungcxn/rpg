# set_DK_8.py: the gap: two people in black, and their inner edges cut the king out of the light between them
from parts3_DK_6 import *
NAME = 'the gap'
LINE = 'Two people in black walk side by side, and the king is the space between them.'
LEVELS = ('two hooded people keep the boy between them, a hand on each of his shoulders; when he stands they put their heads together over him', 'the boy is gone: he is only light in the gap between the two, with his hair, his cape and his eyes, and they hold the crown over it; now and then they close the gap', 'they stand apart and bow to him, holding the crown up over the gap, and the light falls through it onto the grass: another pale king')
CROWN = {1: '''
......s......
.s...Wso...o.
WsoksssooksoU
kssssooooooUk
WsbssspooobUU
kUUUUUUwwwwwk''', 2: '''
......ss......
.s...WssU...o.
WsU..WsoU..soU
.s.k..so..k.o.
WssksWsookosoU
WssssssooooooU
kUUUUUUwwwwwwk
WsbsssipsoobUU
.UUUUUUwwwwww.''', 3: '''
.......s.......
......Wso......
.s.....s.....o.
WsU...Wso...soU
.s.s..Wso..o.o.
.ssWk.sso.ksoo.
WssssksskoksooU
WsssssspoooooUU
kUUUUUUUwwwwwwk
WsbssWspiosobUU
WssssssioooooUU
kUUUUUUUwwwwwwk
.WsWsWsWososoU.'''}
CROWN = {k: v.replace('U', 'u') for k, v in CROWN.items()}
# one of the two, the one on the left: he looks down at the king, only mouth and chin in the light; his inner side is cut away by the gap
HOOD = {'down': '''
.....kkkkk...
...kkbbnnnkk.
..kbbnnnnnnk.
.kbbnnkkkknnk
.kbnnkkkkkknk
kbbnkkkkkkknk
kbnnkuuuukknk
kbnnkuoouuknk
kbbnkukkukkkk
.kbnnkuuuknk.
.kkbbnnnnkk..''', 'up': '''
.....kkkk....
...kkbbnnkk..
..kbbnnnnnnk.
..kbnnnnnnnnk
.kbbnnnnnnnnk
.kbnnnnnnknnk
.kbnnnnnnknnk
.kbnnnnnkknnk
.kbbnnnnknnnk
..kbnnnnknnkk
..kkbbnnnnkk.''', 'right': '''
...kkkkkk....
..kbbbnnnkk..
.kbbnnnnnnnk.
.kbnnnnnnnnkk
kbbnnnnnnkkkk
kbnnnnnnkkkkk
kbnnnnnnkkkkk
kbnnnnnnkkkkk
kbbnnnnnnkkk.
.kbnnnnnnkk..
.kkbbnnnkk...'''}
def folk(level, d, walk, t, lag, b):                  # shoulders and cloak under a hood, round x 0
    f = level - 1; u = (0, 3, 4)[f]; g = (0, 0, 3)[f]
    if d == 'right': keys = [(-12 - u, -3, 3), (-11 - u, -6, 4), (-9 - u, -7, 5), (-5, -5, 5), (-1, -6, 4), (3, -8 - g, 4 + g // 2)]; pat = SIDEFOLD
    else: keys = [(-12 - u, -3, 4), (-11 - u, -6, 6), (-9 - u, -7, 8), (-6, -5, 9), (-1, -5, 10), (3, -7 - g, 11)]; pat = BACKFOLD if d == 'up' else FOLD
    s0 = hang(fr_(d, walk, t), t + lag, 1.5, .4); sw = (lambda v: -abs(s0(v)) - v * walk) if d == 'right' else s0
    return biggest(tongues(cloth(keys, pat, sw, b), fingers(t + lag, walk, (-12 - f, -3, 2), (-3, 10, 2)), 'bn'))
HAND = 'kkkk... nbnokk. nnbeeok bnbeook kkkkkk.'
GRIP = '..kkkkk .kbkeok .knboek .kbkook .knnkk. .knnk.. kknnk..'
ARM_ = '......kkk. .....keeok ....kkeook ....kbsok. ...kbnnk.. ..kbbnnk.. ..kbnnnk.. .kbbnnnk.. .kbnnnnk.. .kbnnnk... .kbnnkk...'
def fr_(d, walk, t): return at('walk' if walk else 'idle', d, t)
FOLD = folds([(0, 0, 'b'), (.1, .08, 'n'), (.34, .24, 'k'), (.42, .32, 'n'), (.66, .56, 'k'), (.74, .66, 'n'), (.92, .9, 'k')])
BACKFOLD = folds([(0, 0, 'b'), (.1, .08, 'n'), (.3, .22, 'k'), (.36, .3, 'b'), (.42, .36, 'n'), (.66, .6, 'k'), (.72, .68, 'n'), (.92, .92, 'k')])
SIDEFOLD = folds([(0, 0, 'b'), (.14, .1, 'n'), (.44, .34, 'k'), (.52, .44, 'n'), (.76, .7, 'k'), (.84, .8, 'n'), (.95, .95, 'k')])
WINE = dict(b='u', n='w')
BODY = {'down': [(-11, -4, 3), (-10, -5, 4), (-8, -6, 5), (-4, -6, 5), (0, -7, 6), (2, -7, 6)], 'up': [(-12, -4, 3), (-10, -5, 4), (-8, -6, 5), (-5, -6, 5), (0, -7, 6), (2, -8, 7)],
        'right': [(-10, -3, 1), (-8, -4, 2), (-4, -4, 2), (0, -6, 3), (2, -7, 3)]}
# the king out of light, rows -18 to 0: hair, face, scarf, a closed cape, no legs
LIT = {'down': '''
..yyyyyyyyyy..
.yyyyyyyyyyyy.
.ybyybyybyyyb.
.ybWybWWbWyyb.
.ybWWWWWWWWyb.
.ybWWWWWWWWbb.
..bWWWWWWWWb..
...bbbbbbbb...
...yyyyyyyb...
..WyyyyybbbW..
.WWWbbbbWWWWy.
.WWWWbbWWWWyy.
.WWWWbbWWWWyy.
.WWyWbbWyWWyy.
.WWyWbbWyWWyy.
.WWyWbbWyWWyy.
.WWyWybWyWWyy.
.WyyWyyWyyWyy.
.yyyyyyyyyyyy.''', 'right': '''
..yyyyyyyyy...
.yyybyyybyyy..
.yyybyybbWWb..
.ybyybybWWWW..
..ybbybWWWWW..
..ybbyWWWWWWW.
...bbbWWWWWb..
...ybbbbbbb...
...yyyyybb....
...WWWyyWWy...
..WWWWbyWWy...
..WWyWbyWWy...
..WWyWbyWyy...
..WWyWbyWyy...
.WWyWWbyWyy...
.WWyWWbyWyy...
WWyyWWbyWyyy..
WWyWWyyyWyyy..
yyyyyyyyyyyy..''', 'up': '''
..yyyyyyyyyy..
.yyybyyyybyyy.
.yybyyybyyyby.
.ybyybyyybyyy.
.yyybyybyybyy.
..ybyybyybyy..
...bbbbbbbb...
...yyyyyybb...
..WWyyyyyyWW..
.WWWWWyWWWWWy.
.WWyWWyWWyWWy.
.WWyWWWWWyWWy.
.WWyWWyWWyWWy.
WWWyWWyWWyWWyy
WWyyWWyWWyyWyy
WWyWWWyWWWyWyy
WyyWWyyWWWyWyy
yyyyyyyyyyyyyy
yyyyyyyyyyyyyy'''}
LIT = {k: v.split() for k, v in LIT.items()}
def gap(fr, wide, sw):                                # his px; wide: 1 as he is, 0 shut, over 1 broader at the hem
    b = fr.bob; m = 0 if fr.dir == 'right' else -.5; g_ = LIT[fr.dir]; o = {}
    for y in range(-20 + b, 3):
        row = {x - 7: c for x, c in enumerate(g_[max(0, min(18, y + 18 - (b if y < -6 else 0)))]) if c != '.'}; l, r = min(row), max(row)
        v = max(0, (y + 10) / 12); g = wide if wide <= 1 else 1 + (wide - 1) * v
        if wide < 1 and y < -10 + b: l, r = max(l, m - 7 * (.2 + .8 * wide)), min(r, m + 7 * (.2 + .8 * wide))
        for x in range(round(m + (l - m) * g + sw(v)), round(m + (r - m) * g + sw(v)) + 1): o[x, y] = row.get(round(m + (x - sw(v) - m) / max(.2, g)), 'y')
    return o
def moves(level, act, t):                             # (how wide the gap stands, how deep the two bow, are his eyes shut)
    if act == 'walk': return 1 + .15 * (level == 3), .34 * (level == 3), t in (13,)
    if level == 1: return 1, -keyed(t, (0, 0), (6, 0), (10, 1), (16, 1), (21, 0)), t in (12, 13)
    if level == 2: return keyed(t, (0, 1), (8, 1), (11, 0), (16, 0), (20, 1)), 0, 8 <= t < 18
    b = keyed(t, (0, .34), (6, .34), (11, 1), (17, 1), (22, .34)); return 1 + .22 * b, b, t in (3,)
SHADE = ('''
.yyyyyyyyyyyy.
.yyyyyyyyyyyy.
.yyyyyyyyyyyy.
..yyyyyyyyyy..
....yyyyyy....
..yyyyyyyyyy..
.yyyyyyyyyyyy.
.yyyyyyyyyyyy.
..yyyyyyyyyy..
..ssssssssss..
..ssssssssss..
..ss..ss..ss..
..s...ss...s..''', '''
yyyyyyyyyyyyyy
yyyyyyyyyyyyyy
yyyyyyyyyyyyyy
.yyyyyyyyyyyy.
..yyyyyyyyyy..
....yyyyyy....
..yyyyyyyyyy..
.yyyyyyyyyyyy.
.yyyyyyyyyyyy.
.yyyyyyyyyyyy.
.yyyyyyyyyyyy.
.ssssssssssss.
.ssssssssssss.
.sss..ss..sss.
.ss...ss...ss.
.s....ss....s.''')
def shade(fr, bow):                                   # what the gap throws on the grass: a pale king, one shape from his feet to his crown; longer when the two bow
    return rows(-7, 2, SHADE[bow > .7])
FLECK = ('.WW WWy yy.', '.WW yy.', 'Wy y.', 'y')
def flecks(fr, level, t, wide, bow):                  # light that gets out when the gap opens: a few flakes that rise beside the crown and go out
    if fr.act == 'walk' or level == 1: return {}
    o = {}
    for a, x, dx, up_ in ((14, -9, -3, 9), (15, 9, 4, 11), (16, -7, -5, 7)) if level == 2 else ((9, 10, 3, 8), (11, -10, -4, 10), (13, 10, 6, 9), (15, -10, -2, 8)):
        k = (t - a) % N
        if k < 8: o.update(rows(round(x + dx * ease(k / 7)), round((-8 if level == 2 else 0) - up_ * ease(k / 8) * 1.4), FLECK[k // 2]))
    return o
def dress(fr, level, t):
    d = fr.dir
    if d == 'left': return turnq(dress(at(fr.act, 'right', t), level, t))
    b = fr.bob; walk = fr.act == 'walk'; side = d == 'right'; up = d == 'up'; f = level - 1; ground, glow = {}, {}
    s0 = hang(fr, t, 1.4, .3); sw = (lambda v: -abs(s0(v)) - v * walk) if side else s0
    wide, bow, shut = moves(level, fr.act, t); X = ((12, 13, 14) if not side else (10, 11, 12))[f] - round(3 * (1 - min(1, wide))); H = (-21, -24, -26)[f]
    G = gap(fr, wide, sw)
    def one(s):
        lag = 0 if s < 0 else 3; bb = b if s < 0 else (-1 if walk and (t + 3) % 6 in (2, 5) else 0); hb = bow if s < 0 or level < 3 else moves(3, fr.act, (t - 1) % N)[1]
        q = ringed(folk(level, d, walk, t, lag, bb)); h = move(rows(-6, 0, HOOD[d]), 0, H + bb)
        if side: return move(over(q, move(h, round(s * 1.5 * hb), round((3 if hb > 0 else -1) * hb))), s * X - (0 if s < 0 else 1), 0)
        q = over(q, move(h, round(-2 * hb), round((3 if hb > 0 else -1) * hb))); return move(q if s < 0 else mirror(q), s * X, 0)
    a, c = one(-1), one(1); c = {p: WINE.get(q, q) for p, q in c.items()}; two = {}
    for s, q in ((-1, a), (1, c)):
        q = {p: v for p, v in q.items() if p not in G and (p[0] < 0) == (s < 0)}; inn = {p for p in q if any((p[0] + i, p[1] + j) in G for i, j in N4)}
        two = over(two, q, {p: 'k' for p in inn})
        if level > 1:                                 # the light of the gap on their inner edges
            for x, y in inn:
                p = (x + s, y)
                if p in q and p not in inn and y > -14: two[p] = ('b' if level == 2 else 'y') if s < 0 else ('u' if level == 2 else 'o')
    if level == 1:
        body = over({p: q for p, q in two.items() if p not in fr.px}, fr.px)
        if shut: body.update(eyes(fr, 'u', 'k'))
    else:
        body = over({(x, y): 'k' for x in range(-10, 10) for y in range(-14, 2)}, {p: 'k' for p in grow({p: 1 for p in G})}, G, two)
        e = eyes(fr, 'b', 'k')
        if not shut: body.update(e)
        elif wide > .8: body.update({p: 'y' for p in e})
    if bow < .7:                                      # no chink of grass between a hood and his head
        for y in range(-19 + b, -9):
            for x in range(-9, 9): body.setdefault((x, y), 'k')
    cr = ringed(crown(CROWN[level], -18 + b + (level == 2 and wide < .5), t))
    if not side:                                      # their hands: on his shoulders, then at his crown
        for s in (-1, 1):
            h = rows(-10, -11 + b, HAND) if level == 1 else rows(-12, -21 + b, GRIP) if level == 2 else rows(-15, -23 + b, ARM_)
            body.update(h if s < 0 else {p: WINE.get(q, q) for p, q in mirror(h).items()})
    if level == 3: ground = shade(fr, bow)
    glow = flecks(fr, level, t, wide, bow)
    return done(Look(tidy(over(body, cr)), ground=ground, glow=glow))
