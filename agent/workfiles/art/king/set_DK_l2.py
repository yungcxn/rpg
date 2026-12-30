# set_DK_l2.py: the standing shadow, mended: level 1 as in DK_l; at 2 and 3 he stands in front at the player's size, his own shadow gets up behind him, slim, crowned, a beat late
from parts2_h import *
import set_DK_l as old
NAME = 'the standing shadow'; LINE = 'He is grey and still, and the shadow behind him is the king: it wears the greater crown and moves a beat after him.'
LEVELS = ('his shadow lies on the ground, crowned, and moves its hands when he does not', 'the shadow gets up from the grass and leans behind him', 'it stands behind him as on a wall, looks at you, and gold runs from his crown to its crown')
FLOATS = True
C2 = """.......kk.......
.kk...ksuk...kk.
.ksk..kswk..kuk.
.kssk.ksuk.kuwk.
.ksuskksukkuuwk.
.kssuusuuwuuwwk.
.kswkukwukwkwwk.
..kssuuuuuwwwk..
...kkkkkkkkkk..."""
C3 = """.......kk.......
......ksok......
.kk...ksok...kk.
kssk.kWsouk.kouk
.kWskksipokksok.
.kssokspposkouk.
.ksWsosoousoouk.
.kssssoooooouuk.
.ksbsspooposbuk.
..ksWsoooouuuk..
...kkkkkkkkkk..."""
KING = """.......kk.......
.k....knnk....k.
knk.k.knnk.k.knk
knnkkknnnnkkknnk
.knnknnnnnnknnk.
.knnnnnkknnnnnk.
..knnnnnnnnnnk..
...kkkkkkkkkk..."""
GREY = dict(o='b', u='n', w='n', W='W', r='k', s='b')
def shade(d, act, t, level):                                     # his shadow, upright, its feet at 0: his own outline two steps ago, drawn 1.35 times as high; body: what the grass shines through, edge: its clean line
    walk = act == 'walk'; T = t - 2; s = lambda v: 1.5 * v * math.sin(2 * math.pi * (T / 6 if walk else T / N) - 1.4 * v); f = -1 if walk and T % 6 in (2, 5) else 0 if walk else round(.5 + .5 * wave(T, 1, .1)); r = d == 'right'
    H = [(-28, -7, 6), (-19, -7, 6), (-17, -5, 4)] if not r else [(-28, -7, 6), (-22, -7, 7), (-19, -6, 6), (-17, -5, 4)]
    B = [(-17, -4, 3), (-15, -7, 6), (-13, -8, 7), (-6, -8, 7), (0, -10, 9)] if not r else [(-17, -4, 3), (-14, -6, 5), (-6, -7, 5), (0, -10, 5)]
    a = {p: 'k' for p in {**cloth(span(B, 0, lambda v: -s(v)), folds((0, 0, 'k'))), **move(cloth(span(H), folds((0, 0, 'k'))), 0, f)}}
    c = rows(-8, -35 + f, KING); g = {}
    for (x, y), v in c.items():
        lit = v == 'n' and (c.get((x - 1, y)) == 'k' or c.get((x, y - 1)) == 'k')
        g[x, y] = 'k' if v == 'k' else ('s' if x < 1 else 'o' if x < 5 else 'u') if lit and level == 3 else 'u' if level == 3 and x < 4 else 'w' if level == 3 else 'b' if lit and x < 4 else 'n'
    if level == 3: g.update(glint(g, t, 'so', -.08, 2))           # the light on his crown comes to its crown a beat later
    fold = lambda x, y: y > -14 and x == round((4 if not r else -3) + (y + 14) * (.16 if not r else -.16) - s((y + 17) / 17)) or y > -10 and x == round((1 if not r else 0) + (y + 14) * .05 - s((y + 17) / 17))
    for x, y in a: g.setdefault((x, y), ('b' if level == 3 and (x - 1, y) not in a else 'n') if any((x + p, y + q) not in a and (x + p, y + q) not in g for p, q in ((1, 0), (-1, 0))) or fold(x, y) and level == 3 else 'k')
    return g, f, 0
def split(g, t):                                                 # level 2: from the knees down it is still ground: the grass shows through
    loose = lambda x, y: y > -9 + 1.6 * math.sin(x * .9 + 2 * math.pi * t / N)
    return {p: c for p, c in g.items() if not loose(*p)}, {p: 'k' for p in g if loose(*p) and sum(p) % 2}
def eyes(d, f, top, t, level):
    k = t % N
    if level == 2: seen = k in range(12, 19) and d != 'up'
    else: seen = d != 'up' and k != 21 or d == 'up' and 8 < k < 20
    if not seen: return {}
    shut = k in (12, 18, 20, 22, 9, 19) and not (d != 'up' and k in (9,)) and not (level == 3 and k in (12, 18)); y = -26 + f
    E = {(-5, y - 1): 'y', (-4, y): 'W', (-3, y): 'W', (4, y - 1): 'y', (3, y): 'W', (2, y): 'W'} if d != 'right' else {(5, y - 1): 'y', (4, y): 'W', (3, y): 'W', (-1, y - 1): 'b', (0, y): 'y'}
    return {(x, v): 'b' for (x, v) in E if v == y} if shut else E
def man(fr, level, t, head):
    d, b, walk = fr.dir, fr.bob, fr.act == 'walk'; side = d == 'right'; sw = swing(fr, t, 1.3, .6, .5); o = {}
    hd = {p: GREY.get(c, c) for p, c in head.items()}
    o.update(legs(fr, 'b', 'n')); three = level == 3
    if d == 'down':
        o.update(trunk(fr, folds((0, 0, 'n'), (.3, .3, 'b'), (.62, .62, 'n')), -2))
        L, R = ([(-11 + b, -6, -2), (-7, -7, -3), (-1, -8, -5)], [(-11 + b, 1, 5), (-7, 2, 6), (-1, 4, 7)]) if three else ([(-11 + b, -6, 0), (-7, -7, -1), (-2, -7, -2)], [(-11 + b, 0, 5), (-7, 0, 6), (-2, 1, 6)])
        for K, F in ((L, folds((0, 0, 'b'), (.3, .3, 'n'), (.7, .75, 'k'))), (R, folds((0, 0, 'n'), (.35, .3, 'k'), (.75, .75, 'n')))): o.update(edged(cloth(span(K, 0, sw), F, 0, [(1, 1, 'su' if three else 'yb')])))
        if three:
            for y in range(-8 + b, -3): o[-1, y] = 's' if y % 2 else 'k'; o[0, y] = 'u' if y % 2 else 'k'
        o.update(rows(-3, -11 + b, 'kssouk .ksuk.' if three else 'kybbnk .kbnk.'))
    elif d == 'up':
        K = [(-12 + b, -4, 3), (-9 + b, -6, 5), (-5, -7, 6), (-1, -8, 7)]
        o.update(edged(cloth(span(K, 0, sw), folds((0, 0, 'b'), (.14, .1, 'n'), (.34, .3, 'k'), (.44, .42, 'n'), (.66, .66, 'k'), (.88, .9, 'n')), 0, [(1, 1, 'sssoouu' if three else 'yyybbn'), *([(3, 1, 'sokuok')] if three else [])])))
    else:
        o.update(trunk(fr, folds((0, 0, 'n'), (.55, .55, 'b'), (.85, .85, 'n')), -2)); drag = (lambda v: -(2.2 + level * .6) * v * v) if walk else (lambda v: -.8 * v)
        K = [(-11 + b, -5, 1), (-7, -6, 0), (-1, -7, -1)]
        o.update(edged(cloth(span(K, 0, sw, drag), folds((0, 0, 'b'), (.2, .2, 'n'), (.55, .5, 'k'), (.8, .8, 'n')), 0, [(1, 1, 'ssou' if three else 'yybn')])))
        o.update(rows(-3, -11 + b, 'kssouk' if three else 'kybbnk'))
    if d == 'up': o.update({p: c for p, c in hd.items() if p[1] < -12 + b})
    else: o = {**hd, **{p: c for p, c in o.items() if p not in hd or p[1] >= -11 + b and c != 'k'}} if d == 'right' else {**o, **{p: c for p, c in hd.items() if p[1] < -11 + b}}
    c = rows(-8, (-24, -25)[level - 2] + b, C3 if three else C2); return o, {**c, **glint(c, t, 'sou', .1, 2)}
def dress(fr, level, t, head):
    d = fr.dir; walk = fr.act == 'walk'; body, crown = man(fr, level, t, head); g, f, top = shade(d, fr.act, t, level); ground = {}
    g.update(eyes(d, f, top, t, level)); m = -1 if d == 'right' else 1
    lean = (lambda y: m * (3 - .3 * y)) if level == 2 else (lambda y: m * 8); g = {(x + round(lean(y)), y - 1): c for (x, y), c in g.items()}
    back, low = split(g, t) if level == 2 else (g, {})
    ground = {**{(x + (4 if level == 2 else 7) * m, y): 'k' for x in range(-16, 17) for y in range(-4, 4) if (x / 14) ** 2 + (y / 2.7) ** 2 < 1 and (x + y) % 2}, **low}
    if level == 3:                                               # the glow of his crown on the shadow's cloth
        for x, y in crown:
            if crown[x, y] != 'k':
                for a in range(-3, 4):
                    for c in range(-3, 4):
                        if back.get((x + a, y + c)) == 'k' and abs(a) + abs(c) < 5 and (x + a + y + c) % 2: back[x + a, y + c] = 'w'
    return Look(body, back, crown, {}, ground)
new = turned(dress)
def dress(fr, level, t): return old.dress(fr, 1, t) if level == 1 else new(fr, level, t)
