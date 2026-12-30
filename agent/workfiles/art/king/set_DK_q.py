# set_DK_q.py: still rain: it rains only on him; he walks and it pours, he stops and every drop stops in the air
from parts2_q import *
NAME = 'still rain'
LINE = 'It rains only on him: he walks and it pours, he stands and the drops stop in the air.'
LEVELS = ('His cloak is soaked and drips; a few drops hang round him when he stands.', 'A whole shower as wide as his cape goes with him, and he leaves wet prints.',
    'The drops are big and hang round him like jewels, silver water runs off his crown and down his long cape.')
CROWN = {1: '''
......kk......
.kk..kyyk..kk.
kyk..kybk..kbk
kybk.kbnk.kbnk
kyybkybbnkbbnk
kybbbbbnbnnnnk
kknbbbbnnnnnkk
.kkkkkkkkkkkk.''', 2: '''
......kk......
.....kWyk.....
kk...kybk...kk
kyk.kkybkk.kbk
kybkykybkbkbnk
kybbybbnkbbbnk
kyybbbWybbnnnk
kybbbnynnbnnnk
kknbbbbnnnnnkk
.kkkkkkkkkkkk.''', 3: '''
......kk......
.....kWyk.....
kk...kybk...kk
kWk.kWyybk.kyk
kyk..kybk..kbk
kybkkkybkkkbnk
kWybkWybnkybnk
kyybWyybnybbnk
kWyyyWnnkybbnk
kyybbynnkbnbnk
kybyybbbbnnnnk
kkkbbybbnnnkkk
..kkkkkkkkkk..'''}
TOP = dict(up=-11, down=-10, right=-10)
SHAPE = {('up', 1): (((-11, -4), (-8, -6), (0, -8)), ((-11, 3), (-8, 5), (0, 7)), 'nnkkkbnkkkknkkkkkbkkk', 0),
    ('up', 2): (((-11, -5), (-8, -7), (1, -9)), ((-11, 4), (-8, 6), (1, 8)), 'bnkkkbnkkkkkbnkkknkk', 1),
    ('up', 3): (((-11, -5), (-9, -8), (-4, -9), (1, -9)), ((-11, 4), (-9, 7), (-4, 7), (1, 8)), 'ybnkkbnkkkkybnkkkbnkkn', 1),
    ('down', 1): (((-10, -6), (0, -8)), ((-10, 4), (0, 7)), 'bkkkkkkkkkkkkn', 0),
    ('down', 2): (((-10, -6), (-7, -7), (1, -9)), ((-10, 5), (-7, 6), (1, 8)), 'ybkkbkkkkkkkbnkkkn', 0),
    ('down', 3): (((-10, -6), (-8, -8), (1, -10)), ((-10, 5), (-8, 7), (1, 9)), 'ybnkkbkkkkkkkkbnkkbnkn', 1),
    ('right', 1): (((-10, -4), (-6, -6), (0, -7)), ((-10, 0), (-6, -1), (0, 0)), 'nnkkbkkn', 0),
    ('right', 2): (((-10, -4), (-6, -6), (-3, -8), (1, -9)), ((-10, 0), (-6, -1), (1, -1)), 'bnkkbnkkkb', 1),
    ('right', 3): (((-10, -5), (-7, -6), (-2, -8), (1, -11)), ((-10, 1), (-6, 0), (1, 0)), 'ybnkkbnkkkybnkk', 1)}
WET = dict(hair=dict(u='n', w='k'), face=dict(o='u', u='w'), cloth=dict(r='n', w='k', u='b'), tunic=dict(u='n', w='k', r='n'), leg=dict(u='n', w='k', r='n'), hand=dict(o='u', u='w', r='n'))
HANG = {1: ((-10, -16), (9, -21), (-9, -5), (10, -8), (4, -34)),
    2: ((-12, -23), (10, -27), (-10, -12), (10, -14), (-13, -4), (12, -5), (-5, -35), (4, -40), (-11, -34), (13, -20)),
    3: ((-13, -26), (12, -30), (-14, -13), (13, -17), (-9, -36), (15, -7), (-4, -42), (5, -39), (-13, -42), (16, -24), (11, -42), (-17, -19), (-17, -34), (16, -38), (-15, -4))}
SMALL = 'b\ny\nW'; DROP = '.y\nyb\nWn'; GEM = '.y.\n.y.\nyWb\nybb\n.n.'
def bead(x, y, lv, i): return rows(x, y, SMALL if lv == 1 or lv == 2 and i % 3 == 2 else DROP if lv == 2 or i > 5 else GEM)
SPLASH = ('y.y\n.W.', 'y...y\n.y.y.', 'b...b')
def standing(lv, t, d):
    o = {}
    for i, (x, y) in enumerate(HANG[lv]):
        a = (t - i * 24 // len(HANG[lv])) % N if i % 3 == 0 else 99             # one lets go at a time, a new one comes together in its place
        dy = round(.8 * math.sin(TAU * (t / N + i * .381)))
        if a > 14: o.update(bead(x, y + dy, lv, i))
        elif a < 6:
            yy = y + round(1.4 * a * a + dy)
            if yy < 0: o.update(rows(x, yy, 'n\nb\ny\nW' if a else SMALL))
            elif yy < 26: o.update(rows(x - 1, 1, SPLASH[0]))
        elif a == 6: o.update(rows(x - 2, 1, SPLASH[1]))
        elif a == 7: o.update(rows(x - 2, 2, SPLASH[2]))
        elif a > 11: o.update(rows(x, y, 'b\ny'))
    return o
def pouring(lv, t, d, top):                                                     # straight on him; from the side it slants against his way
    o = {}; n = {1: 8, 2: 18, 3: 26}[lv]; w = {1: 9, 2: 12, 3: 14}[lv]; P = 6; sl = .45 if d == 'right' else .1; g = 'Wyb' if lv == 1 else 'Wyybn'
    for i in range(n):
        x1 = round(-w + 2 * w * ((i * .618 + .1) % 1)) - 5 * (d == 'right'); a = (t + i * 5 + i // 3) % P; on = x1 in top and i % 3; y1 = top[x1] if on else 1 + i % 3
        if a < 5:
            y = y1 - 9 * (4 - a) - (i * 5 % 8) * (a < 4)
            for k, c in enumerate(g):
                if y - k - 1 > -46: o[x1 + round((y1 - y + k + 1) * sl), y - k - 1] = c
        elif i % 2: o.update(rows(x1 - 1, y1 - 2, SPLASH[0]))
        elif not on: o.update(rows(x1 - 2, y1 - 1, SPLASH[2]))
    return o
def wet(a, foot): return rows(-2, 0, 'nbyyn\n.nbn.' if a < 4 else 'nbbn\n.nn.' if a < 8 else 'n.bn')
def run(px, lv, t, d, walk):                                                    # silver water running down the folds of the cape
    if lv < 2: return px
    o = dict(px); F = 2 if walk else 1; cols = {2: (-4, 3), 3: (-6, -2, 2, 6)}[lv] if d != 'right' else {2: (-4,), 3: (-7, -3)}[lv]
    for i, c in enumerate(cols):
        y = -10 + ((t * F + i * 7) % 24) * .75
        for k in range(3 + lv):
            for (x, yy) in ((c, round(y) - k),):
                if o.get((x, yy)) in ('k', 'n', 'b'): o[x, yy] = 'W' if k == 0 else 'y' if k < 3 else 'b'
    return o
def dress(fr, lv, t):
    if fr.dir == 'left': return flipped(dress(at(fr.act, 'right', t), lv, t))
    d, walk = fr.dir, fr.act == 'walk'; body, hd = split(him_in(fr, {**WET, 'cloth': dict(r='nbb'[lv - 1], w='nkn'[lv - 1] if d == 'down' else 'k', u='bby'[lv - 1]), 'tunic': dict(u='nbb'[lv - 1], w='kkn'[lv - 1], r='n')}), fr)
    L, R, pat, y1 = SHAPE[d, lv]; c = cape(fr, t, L, R, pat, y1, (.7 if walk else .3) * (1 + lv * .2), 4 if walk else 1, top=TOP[d], lean=-1.5 * walk * (d == 'right'))
    c = inked(run(c, lv, t, d, walk)); cr = crowned(CROWN[lv], fr); cr = gleam(cr, t, 3, 1.4, 1 + lv, dict(n='b', b='y', y='W'))
    locks = {'down': {(-6, y): 'k' for y in range(-14, -10)} | {(5, y): 'k' for y in range(-14, -10)}, 'up': rows(-5, -13, 'nkkbkknkkn\nkknkkkknkk\n.kknkkkkk.'), 'right': rows(-6, -13, 'nkk\nknk\n.kn')}[d]
    hd = {**hd, **move(locks, 0, fr.bob)}
    q = Look(body, c, {**hd, **cr}) if d == 'down' else Look(body, {}, {**c, **hd, **cr})
    if lv == 3:                                                                 # the crown runs over
        for i, x in enumerate((-6, -3, 1, 4)):
            a = (t * (2 if walk else 1) + i * 5) % 12
            if a < 7 and (d != 'down' or i in (0, 3)):
                for k in range(3): q.front[x - (d == 'right'), -15 + fr.bob + min(4, a) - k + 1] = 'Wyb'[k]
    seal(q); q.glow = clip(pouring(lv, t, d, topof(flat(q))) if walk else standing(lv, t, d))
    q.ground = trail(fr, t, wet) if walk else rows(-9, 1, '..bb.....yb....\n.nbybnn.nbbyyn.\n...nnbb..nn....') if lv > 1 else {}
    return q
