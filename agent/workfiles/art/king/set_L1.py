# set_L1.py: the painted king: an ink drawing, then flat paint, then thick oil; his cape is one stroke of a wide brush
from parts4_L1 import *
NAME = 'the painted king'
LINE = 'At level one he is a sketch, at level three an oil painting, and his cape is one single brush stroke.'
LEVELS = ('An ink drawing on white paper, shaded with a few pen lines: only his face, the rim of the crown and one short red stroke have colour.',
          'Flat clean colour: gold, white and a red stroke that reaches the ground and ends in bristle marks.',
          'Thick wet oil paint: standing, the stroke lies round him in a great S with a gold ridge; walking, the S flies behind him. His hand lays each new coat.')
CROWN = {1: (-7, '''
W.....W.....W
WW...WkW...WW
WkW..WkW..WkW
WWkWWWkWWWkkW
WWWWWWWWWWkWW
WkWkWWWWWkWWk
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
..WWWkkWWk..
.WWWWWWWkWW.
.WWWWWWkWWW.
.WWWWWkWWWk.
.WWWWWWWWkW.
.WWkWWWWkWW.
.WkWWWWkWWW.
.kWWWWWWWWk.
WWWWWWWWWkWW''', 2: '''
..sssssoso..
.sssssssoso.
.srrssssooo.
.ssrrsssooo.
.sssrrssooo.
..ssssrroo..
..sssssrro..
.sssssssoro.
sssssoossooo''', 3: '''
..WWWssWso..
.WWWssWWsoo.
.WssWWWssou.
.WsWWWsssou.
.WWWWssWsou.
..WWssWWso..
..WssWWsso..
.WWsWWsssou.
WWsWWssssouu'''}
ARM = {1: '.WW WWW WWW WWW .oo', 2: '.WW WWy WWy WWy .oo', 3: 'WWs WWy WWb Wyb soo .oo'}
ARM2 = {1: 'WW. WkW WWW WkW oo.', 2: 'WW. Wyy Wyy Wyy oo.', 3: 'Wso Wyb yyb ybb soo oo.'}
SIDE = {1: '.WWWW. WWWWkW WWWkWW WWWWWk WWWWkW WWWkWW WWWWWk WWWWkW WWWkWW', 2: '.ssss. ssssso sssrro ssrrso srrsso rsssso sssso. ssssoo sssooo',
        3: '.WWso. WWsso. WsWso. WsWWso WWWsso WWsWo. WsWso. WWWsso WWsssu'}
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
REST = {'down': {1: ((2, -7), (9, -7), (15, -2)), 2: ((1, -8), (10, -7), (16, 0), (25, 2)), 3: ((1, -7), (12, -8), (17, -4), (4, -1), (-15, 0), (-22, 6), (-14, 13), (2, 14), (18, 13.6), (30, 13))},      # the way of the stroke when he stands
        'right': {1: ((-2, -7), (-8, -6), (-14, -2)), 2: ((-2, -7), (-9, -7), (-15, 0), (-24, 3)), 3: ((-2, -7), (-11, -8), (-20, -4), (-23, 4), (-14, 11), (0, 12.4), (16, 12), (30, 12))},
        'up': {1: ((-.5, -9), (-1, -5), (2, 0)), 2: ((-.5, -9), (-1.5, -3), (0, 3), (8, 8)), 3: ((-.5, -9), (-1.5, -3), (-6, 4), (-6, 10), (4, 14.6), (17, 14), (30, 14))}}
WIDE = {'down': ((8, 7), (11, 10), (10, 9)), 'right': ((7, 7), (9, 10), (9, 9.6)), 'up': ((14, 9), (14, 11), (14, 9.6))}
def path(fr, lv, t, d):                                # -> the line of the stroke, its width along it, how the brush is held
    a = wave(t, 1); w0, w1 = WIDE[d][lv - 1]; w1 += (lv - 1) * (fr.act == 'walk'); wide = lambda s: w0 + (w1 - w0) * ease(s * 2.2)
    if fr.act == 'idle':
        P = REST[d][lv]; n = len(P) - 1; return curve(*((x + .5 * a * (0 < i < n), y - .5 * a * (0 < i < 3)) for i, (x, y) in enumerate(P))), wide, None
    amp = (1.2, 2.4, 4.)[lv - 1]; r = lambda s: wave(t, 4, -s * (.35, .6, .85)[lv - 1])
    if d == 'right': L = (11, 20, 28)[lv - 1]; return (lambda s: (-2 - L * s, -7 + (3, 4, 5)[lv - 1] * s + amp * r(s) * min(1, s * 1.8))), wide, (0, -1)
    if d == 'up': L = (10, 18, 27)[lv - 1]; return (lambda s: (-.5 + amp * wave(t, 2, -s * (.3, .5, .8)[lv - 1]) * min(1, s * 1.7), -9 + L * s)), wide, (1, 0)
    b = wave(t, 2, -.1); c = wave(t, 2, -.3); e = wave(t, 2, -.5)
    return curve(*{1: ((1, -8), (8, -7 + b * .6), (13, -2 + c)), 2: ((1, -8), (10, -9 + b), (17, -4 + c), (23, 0 + e)), 3: ((1, -8), (10, -10 + b), (16 + .8 * b, -5 + 1.4 * b), (17 + c, 2 + 1.8 * c), (24, 7 + 1.6 * e), (33, 4 + 2.4 * e))}[lv]), wide, None
ENDS = (.93, 1., .95, .99, .90, .97, .93, 1., .94, .98, .91)                                                 # one flat torn edge: a bristle stops a px or two from its neighbour
STREAKS = {2: ('o', 0, 1.), 4: ('w', .3, .8), 6: ('o', .55, 1.1), 8: ('w', .8, .7)}                           # what the bristles draw along it: letter, where its dashes begin, how long they are
FLICK = {1: ('WW.. WkW. .WWo', 'WW.o WkWW ....'), 2: ('WW.. Wyy. .Wyo', 'WW.o Wyyy ....'), 3: ('Wso.. Wyb.. .ybso', 'Wso.o Wybs. .....')}   # his left hand goes out and lays the stroke
def arm2(fr, lv, t): return ARM2[lv] if fr.act == 'walk' or fr.dir == 'up' or not 3 <= t % 24 < 10 else FLICK[lv][4 <= t < 8]
def stroke(fr, lv, t, d):
    p, w, lay = path(fr, lv, t, d); go = fr.act == 'walk'; k = (6, 9, 11)[lv - 1]; per = 12 if go else 24; age = (t - (0 if go else 4)) % per; long = span_(p)
    f = age * (.13 if go else .095); f = 9 if f > 1.15 else f; solid = 1 - (3.5, 4.5, 15 if not go else 7)[lv - 1] / long        # the new coat runs down it from the shoulder; up to solid the paint covers, then only every second bristle draws
    def tone(s, v, q, l):
        i = min(k - 1, int(v * k)); x = s * long
        if s > 1 - (1 - ENDS[i]) * 40 / long * .6: return '.'
        j = int(v * w(s)); e = (s - solid) / (1 - solid)                                                       # dry: two bristles draw, one does not; near the end only one
        if e > (0, .5, 0)[j % 3] + (.0, .25, .1, .3)[j % 4] - .1 * (j % 3 == 2) and j % 3: return '.'
        h = (f - s) * long - i * .4; wet = 0 < h and (age < per * .8 or s < .5)
        if lv == 1: return 'w' if q < 1.1 and l < -.3 and s < solid or i in (2, 4) and 3 + i < x < 8 + i else 'r'
        if 0 < h < (2.2 if lv == 3 else 1.5) and i % 5 != 3: return 'W' if h < 1 and lv == 3 else 's'
        if lv == 2: return 'o' if i == 2 and x > 4 and x % 13 < 9 else 'w' if i == 5 and x > 8 and s < solid and (x + 5) % 14 < 9 else 'r'
        if q < 1.05 and l > .12: return 'W' if wet and x % 11 < 3 else 's' if wet or x % 11 < 6 else 'o'
        c, a, n = STREAKS.get(i, ('r', 0, 0)); u = (x + a * 23) % 23
        return c if u < 14 * n and x > 5 else 'r'
    px, at_ = pasted(p, w, tone, lay=lay); return px, at_, solid
def dress(fr, level, t):
    lv, d, b = level, fr.dir, fr.bob; s = 'right' if d == 'left' else d; up = lambda p: move(p, 0, b); go = fr.act == 'walk'
    st, at_, solid = stroke(fr, lv, t, s); bt = boots(fr, s, *{1: 'nkW', 2: 'uwW', 3: 'uwb'}[lv])
    cut = solid if go or lv < 3 else {'down': .2, 'right': .13, 'up': .27}[s]                                 # so far it is his cape, then paint on the grass
    cape = {p: c for p, c in st.items() if at_[p] <= cut}; lies = edged(st, at_, solid)
    if s == 'right': man = [bt, up(side(fr, SIDE[lv], 'WWy'[lv - 1] + 'Wyb'[lv - 1], 'o', '' if lv < 3 else 's', 1.8 if lv < 3 else 2.4))]
    else: man = [bt, up(front(fr, TRUNK[lv], ARM[lv], arm2(fr, lv, t), ax=(-8, 5)))]
    if s == 'down' and lv > 1: man.insert(0, up(rows(-9, -11, 'srrrrrrrrrrrrrrrrr srrrrrrrrrrrrrrrrr srrrrrrrrrrrrrrr. .rrrrrrrrrrrrrrr.' if lv > 2 else 'rrrrrrrrrrrrrrrrr rrrrrrrrrrrrrrrrr .rrrrrrrrrrrrrrr.')))   # it begins across both shoulders
    c = up(crown(fr, CROWN[lv][1], CROWN[lv][0]))
    if lv > 1: c = glint(c, t, over='so', at0=4)
    if d == 'left': man = turned(man); cape, lies = mirror(cape), mirror(lies)
    body = stack(*map(keep, man + [cape] if s == 'up' else [cape] + man)); top = {**headpx(fr), **rim(c)}; body.update(top); body = close(body)
    over = set(top) | (set() if s == 'up' else set(stack(*man))); lies = keep(lies)
    seam = {p: c for p, c in lies.items() if p in body and p not in over and body[p] != c}                  # the cape runs out into the paint without a line
    e = path(fr, lv, 0, s)[0](.93); m = -1 if d == 'left' else 1
    sp = [((e[0] - 3) * m, min(14, max(1, e[1] + 2)), 9, 'r'), (e[0] * .55 * m, min(13, max(3, e[1] + 1)), 19, 's'), (-14 * m, 6, 2, 'r')][:lv if not go else min(lv, 2)]
    return Look(body, glow=seam, ground={**dabs(fr, lv, t, sp, 14 if not go else 7), **lies})
