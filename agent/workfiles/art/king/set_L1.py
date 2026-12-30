# set_L1.py: the painted king: an ink drawing, then flat paint, then thick oil; his cape is one stroke of a wide brush
from parts3_L1 import *
from parts3_L11 import spanned
NAME = 'the painted king'
LINE = 'At level one he is a sketch, at level three an oil painting, and his cape is one single brush stroke.'
LEVELS = ('An ink drawing on white paper: only his face, the rim of the crown and one short red stroke have colour.',
          'Flat clean colour: gold, white and a red stroke down to the ground that ends in bristles and drips.',
          'Paint laid on thick: the stroke goes round him in an S, longer than he is, and the crown is three fat dabs of gold.')
CROWN = {1: (-7, '''
W.....W.....W
WW...WkW...WW
WkW..WkW..WkW
WWkWWWkWWWkWy
WWWWWWWWWWWyy
WkWkWWWWWykyy
sssssssssssoo'''), 2: (-7, '''
.s....s....s.
sss..sss..sso
sss.sssss.soo
ssssssssssooo
srrsssrrssrro
sssssssssoooo'''), 3: (-8, '''
s.....Ws......s
Ws....Wso....so
Wsso.WWsso.Wsso
.Wsso.Wsso.sso.
.WWsssWssossou.
..WsssWssssou..
.ssWWsssssooou.
.rrrWWrrrrrrww.''')}
TRUNK = {1: '''
..WWkWWkWW..
.WWWWkkWWWW.
.WWWWkWWWky.
.WWWWkWWkyy.
.kWWWkWWykk.
..kkkkkkkk..
..WWkkkWky..
.WWkkkkkWky.
WWkWkkkkWWky''', 2: '''
..sswWWwso..
.sssswwsoso.
.ssssssosoo.
.ssssssosoo.
.ssossssoso.
.rrrrssrrrw.
.ssossssooo.
sssosssosooo
ssossssosooo''', 3: '''
..WWWWssoo..
.WWWssWsoou.
.WWssWWsoou.
.WssWWssoou.
.WsWWsssoou.
.rrrWWrrrww.
.WWssssooou.
WWsssksssouu
WssWkkssooUu'''.replace('U', 'u')}
ARM = {1: '.WW WWk WkW WWk .oo', 2: '.WW WWy WWy WWy .oo', 3: 'WWs WWy WWb Wyb soo .oo'}
ARM2 = {1: 'Wy. Wky kWy Wky oo.', 2: 'WW. Wyy Wyy Wyy oo.', 3: 'Wso Wyb yyb ybb soo oo.'}
SIDE = {1: '.WWWW. WWWWW. WWWWy. WWWWy. WWWky. kkkkk. WWkyy. WWkWky WkWWky', 2: '.sssw. sssss. sssso. sssso. sssoo. rrrrw. sssso. ssosso ssosoo',
        3: '.ssso. WWsso. WsWso. WWsso. Wssou. rWWrw. WWsso. WsWsso Wsssou'}
def way(lv, d):                                        # the path of the stroke at rest: its end, at level 3 the S round him
    return curve(*{'down': (((2, -9), (8, -6), (12, -1)), ((2, -9), (11, -6), (14, 0), (19, 3)), ((3, -7), (12, -8), (15, -3), (6, 1), (-9, 1), (-15, 5), (-6, 8), (8, 8), (21, 4))),
             'right': (((-3, -9), (-7, -6), (-11, -2)), ((-3, -9), (-8, -6), (-12, 0), (-20, 2)), ((-3, -7), (-10, -8), (-15, -3), (-12, 2), (-2, 5), (8, 6), (22, 3))),
             'up': (((-2, -9), (0, -5), (2, 2)), ((0, -8), (1, -3), (-2, 3), (4, 9)), ((0, -7), (1, -2), (-3, 4), (1, 9), (11, 10), (23, 9)))}[d][lv - 1])
def thick(a, *spots): return lambda s: next((c for x, y, c in spots if x < s < y), a)
def hair(a, at): return lambda s: 'w' if s > at else a if isinstance(a, str) else a(s)      # a lane that runs dry: from here on it is a dark line between the bristles
LANES = (thick('r', (.08, .4, 'o'), (.46, .66, 'o')), hair(thick('r', (.14, .3, 's'), (.5, .6, 's')), .64), thick('r', (.2, .26, 'W'), (.52, .6, 'W'), (.66, .8, 'o')), hair(thick('r', (.3, .46, 'w')), .56), 'r', hair('w', .5), thick('w', (.6, 1, 'r')), 'w')
ENDS = (.88, .84, .96, .86, 1., .88, .93, .82)
def dab(age, c):                                        # a drop of paint: falls, lies, dries
    a, b = {'r': ('r', 'w'), 's': ('s', 'o'), 'W': ('W', 'y')}[c]
    if age < .12: return rows(0, -4, f'{a}. {a}{b}')
    if age < .22: return rows(0, -2, f'{a}. {a}{b} {a}{b}')
    if age < .3: return rows(-1, 0, f'.{a}{a}. {a}{a}{a}{b}')
    if age < .72: return rows(-1, 0, f'.{a}{a}. {a}{a}{b}{b} .{b}{b}.')
    if age < .9: return rows(-1, 0, '.ww. wwww'.replace('w', b if b != 'o' else 'u'))
    return rows(0, 1, 'ww' if a == 'r' else 'uu')
def dabs(fr, lv, t, spots, life):                       # spots (x, y, birth, colour)
    o = {}
    for x, y, b, c in spots:
        a = (t - b) % N
        if a < life: dx, dy = drift(fr, a); o |= {} if abs(dx) + abs(dy) > 24 else move(dab(a / life, c), round(x) + dx, round(y) + dy)
    return {(x, y): c for (x, y), c in o.items() if -33 < x < 32 and -45 < y < 20}
def ways(lv, act, d, t):                               # the two long edges of the band of paint: it begins at both shoulders as a cape does
    go = act == 'walk'; a = wave(t, 1); b = wave(t, 1, -.12); c = wave(t, 1, -.22); r = lambda i, k=0.: wave(t, 2, -i + k) * go
    if d == 'down':
        x, y, w = ((9, 0, 9), (13, 3, 11), (16, 5, 14))[lv - 1]; g = lv - 1; u = 1.6 * r(0) + .5
        if not go: x, y, a, b, c, u = (6, 9, 11)[lv - 1], y + 1, 1, 1, 1, 0
        lift = lambda q: y - (.16 + .05 * lv) * abs(x * c) * (q > 0) + u * (q > 0)
        return curve((-7, -9), (-9 - g + x * .5 * b, -4), (x * c - w, lift(-c))), curve((7, -9), (9 + g + x * .5 * b, -4), (x * c + w, lift(c)))
    if d == 'up':
        x, y, w = ((3, 2, 6.5), (6, 8, 8), (10, 15, 7.5))[lv - 1]
        if lv == 3 and not go:                         # at rest it runs on over the grass to his side
            q = .8 * a; return curve((-7, -9), (-9, -2), (-10 + q, 6), (-4 + q, 12), (9, 14 + .6 * b)), curve((7, -9), (8, -4), (6 + q, 0), (11 + q, 3), (24, 6 + .6 * b))
        if not go: a, b, c = .3 * a, -.5 + .1 * a, .8 + .1 * b
        return curve((-7, -9), (-8 - .35 * x * a, -2), (-8 + .3 * x * b, (y - 4) * .6), (x * c - w, y)), curve((7, -9), (8 - .35 * x * a, -2), (8 + .3 * x * b, (y - 4) * .6), (x * c + w, y - 1))
    if not go: x, y = ((-12, 0), (-18, 4), (-20, 5))[lv - 1]; return curve((-2, -9), (-7, -6), (x - 3, y - 3)), curve((-2, -3), (-4, -1), (x + 5, y + 2))
    g = (.9, 1.5, 2)[lv - 1]
    return (curve(*{1: ((-2, -10), (-8, -9 + g * r(.2)), (-15, -6 + g * r(.4))), 2: ((-2, -10), (-9, -9 + g * r(.2)), (-16, -7 + g * r(.4)), (-24, -5 + g * r(.6))), 3: ((-2, -10), (-9, -10 + g * r(.2)), (-19, -7 + g * r(.45)), (-31, -6 + g * r(.7)))}[lv]),
            curve(*{1: ((-2, -4), (-7, -2 + g * r(.15)), (-13, 1 + g * r(.35))), 2: ((-2, -3), (-8, -1 + g * r(.15)), (-14, 2 + g * r(.35)), (-22, 5 + g * r(.55))), 3: ((-2, -3), (-9, 0 + g * r(.15)), (-18, 5 + g * r(.4)), (-29, 7 + g * r(.65)))}[lv]))
#        the bristles, from one edge to the other: a flat coat of red with streaks along it, never light on one side and dark on the other
BRISTLE = {1: 'rrwrr', 2: 'rwrrowr', 3: 'rrwrsrwrr'}
WETEND = {1: (.62, .92, .56, .82, .6), 2: (.66, .84, .6, .8, .56, .84, .62), 3: (.7, .8, .64, .76, .68, .8, .62, .74, .66)}     # to here a bristle lays paint, on from here only every second one still draws
DRYEND = {1: (.86, 0, .84, 0, .9), 2: (.92, 0, 1.06, 0, 1., 0, .94), 3: (.9, 0, 1.06, 0, 1.12, 0, 1.02, 0, .94)}
def band(fr, lv, t, d):                                # -> the stroke, and what its dry end leaves on the grass (no ink: paint)
    go = fr.act == 'walk'; A, B = ways(lv, fr.act, d, t); L = BRISTLE[lv]; n = len(L); jag = (.0, .12, .04, .16, .07, .13, .02, .1, .05); per = 12 if go else 24
    age = (t + (9 if d == 'down' else 6 * go)) % per if go else (t - 4) % 24; f0 = age * (.17 if go else .11)                    # the new coat runs down it from the shoulder
    def tone(s, v, dry=False):
        i = min(n - 1, int(v * n)); z = WETEND[lv][i]; f = f0 - jag[i] * (f0 < 1.2)
        if dry: return '.' if s < z - .06 or s > DRYEND[lv][i] / 1.12 else 'r' if i % 2 == n // 2 % 2 and s < f and age < per * .7 else 'w'
        if s > z: return '.'
        dry_ = 1.05 - (age - per * .66) / (per * .33) + jag[i]                                                # and dries again from its end up
        if s > f or s > dry_: return 'r' if L[i] == 'w' or i % 3 == 1 and s < .4 else 'w'
        if f - .13 < s and lv > 1: return ('W' if lv == 3 and s > f - .07 else 's') if i % 3 == 1 else 'o' if i % 2 else 'r'
        c = L[i]
        if s > f - .13 and lv == 1: return 'r'
        if c == 's': c = 'o' if .3 < s < .62 else 'r' if s < .2 or lv < 3 else 's' if s < .3 else 'r'
        if c == 'o': c = 'o' if .12 < s < .5 else 'r'
        if c == 'w' and s < .22 + .05 * i % .2: c = 'r'
        return c
    return whole(spanned(A, B, tone), 6), spanned(A, B, lambda s, v: tone(s, v, True))
def swirl(t, d):                               # level 3 at rest: the stroke goes round him in an S
    w = lambda s: 8.5 - ease(s * 2); e = ENDS; p0 = way(3, d); a = pulse(t, 6, 14, 15, 23); L = LANES[::-1] if d == 'right' else LANES
    q = lambda s: (p0(s)[0], p0(s)[1] + .9 * a * math.sin(pi * s))
    px = brush(q, w, L, e, 0, .93 + .07 * quick((t - 3) / 5) if t < 16 else 1 - .07 * ease((t - 16) / 7), dry=(1,))
    g = (t - 2) * .075                                                             # the wet light runs down to the end once
    lit = brush(q, w, L, e, max(0, g - .1), g) if 0 < g < 1.1 else {}
    return {**px, **{k: {'r': 'o', 'o': 's', 's': 'W', 'w': 'r'}.get(c, c) for k, c in lit.items() if k in px}}
def dress(fr, level, t):
    lv, d, b = level, fr.dir, fr.bob; s = 'right' if d == 'left' else d; up = lambda p: move(p, 0, b)
    st, dry = band(fr, lv, t, s) if fr.act == 'walk' or lv < 3 or s == 'up' else (swirl(t, s), {}); bt = boots(fr, s, *{1: 'nkW', 2: 'uwW', 3: 'uwb'}[lv])
    if s == 'down': ls = [st, bt, up(front(fr, TRUNK[lv], ARM[lv], ARM2[lv], ax=(-8, 5)))]
    elif s == 'right': ls = [st, bt, up(side(fr, SIDE[lv], 'WWy'[lv - 1] + 'kyb'[lv - 1], 'o', '' if lv < 3 else 's', 1.8 if lv < 3 else 2.4))]
    else: ls = [bt, up(front(fr, TRUNK[lv], ARM[lv], ARM2[lv], ax=(-8, 5))), st]
    c = up(crown(fr, CROWN[lv][1], CROWN[lv][0]))
    if lv > 1: c = glint(c, t, over='so', at0=4)
    if d == 'left': ls = turned(ls)
    body = stack(*map(keep, ls)); body.update(headpx(fr)); body.update(rim(c))
    m = -1 if d == 'left' else 1
    def end(b): (x0, y0), (x1, y1) = (way(lv, s)(1),) * 2 if fr.act == 'idle' else (q(.95) for q in ways(lv, fr.act, s, b)); return (x0 + x1) / 2, (y0 + y1) / 2     # where the stroke ends when the drop is born
    sp = [(x * m, y, b, c) for x, y, b, c in ((end(9)[0] - 2 * (lv == 3), min(14, max(1, end(9)[1] + 1)), 9, 'r'), (end(19)[0] * .6, min(13, 3 + 5 * (lv - 2) * (fr.act == 'idle')), 19, 's'), (-14, 6, 2, 'r'))[:lv]]
    return Look(close(body), ground={**dabs(fr, lv, t, sp, 14 if fr.act == 'idle' else 7), **(mirror(dry) if d == 'left' else dry)})
