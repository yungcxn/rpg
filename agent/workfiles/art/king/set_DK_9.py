# set_DK_9.py: the cape that kneels: standing still his cape is on hands and knees and he sits on its back; walking it hurries after him
from parts3_DK_9 import *
NAME = 'the cape that kneels'
LINE = 'When he stops, his cape goes down on hands and knees and he sits on it.'
LEVELS = ('The cape bends its back and bows its head for him; he sits there, bored.',
          'It has arms and hands of its own; it trembles under him, sinks, and pushes itself up again. When he walks it crawls after him.',
          'Three of them make a throne: one bears him, two kneel under his hands. His crown of great pearls begins to shine.')
CROWN = {1: '''
Wy....Wy....Wy
yb....yb....yb
.s....so....o.
.ss..ssoo..oo.
sssssssooooouu
WoyoWoyoWoyoyu
ouuuuuuuuuuuww''', 2: '''
......WW......
......Wy......
Wy..Wy.yb..Wy.
yb..yb.so..yb.
.s...s.so..o..
.ss.sssooo.oo.
ssssssssoooouu
sWysoWyooWyouu
ouuuuuuuuuuuww''', 3: '''
......WWy......
......Wyb......
Wy.WW..yb..Wy.Wy
yb.Wy..so..yb.yb
.s..yb.so.yb..o.
.ss.ss.so.oo.oo.
.sssssssoooooou.
.sWWysoWWyoWWyu.
.syybsoyyboyybu.
.ouuuuuuuuuuuww.'''}
KNEEL = {1: (-15, 1, '''
.........yyyyyyyyyyyyyy......
......yyybbbbbbbbbbbbbbyy....
.yyyyybbbbbbbbbbbbbbbbbbbby..
ybbbbbknbbbbbnbbbbbbbnkbbbbn.
ybbbbbnkbbbbnnbnbbbnnnkbbbbn.
bbbbbnnkbbbnknbnnbbnnkkbbbbnn
bbbbnnkkbbnnknnnknbnnkkbbbnnn
nbbnnknkbbnknnnkknnnkkbbbbnnn
nnnnkbnkbbnknbkkknbkkkbbbbbnn
.yyk.yyyyyk.yyk.yyk.yyyyyyyyn'''), 2: (-18, 3, '''
...........yyyyyyyyyyyyyyyy.....
........yyybbbbbbbbbbbbbbbbyy...
.......ybbbbbbbbbbbbbbbbbbbbby..
..yyy.ybbbbknnnbbbbbbbbnkbbbbbn.
.ybbbyknbbbknnnnnnnnnnnnkbbbbbn.
ybbbbbnkbbnknknnknnnknnkybbbbnn.
ybbbbbnkbbnk.kkkkkkkkkkkbbbbbnn.
ybbbbnnkbbnk............bbbbnnn.
.nbbnnk.bbnk...........ybbbnnn..
..nnkk..bbnk........yybbbbbnnk..
.......ssook.......ybbbbbbnnnyy.
......yybbbk.......nnnnnnnnnkbbb
......y.y.y.....................''')}
SITTOP3 = '''
.........WWWWWyyb.........
.......WWWWWsWyybbb.......
.....WWWyWWWWWyybbbbb.....
...ooWyykWWsWyybkbbnoo....
...oook..WWWWyyb..koou....
.........WWsWyyb..........
..........sssoou..........
.........Wybsoobb.........'''
SIT = '''
...WWWWWyyb...
.WWyWWsWyybb..
.WyyWWWWyybbb.
WWybWWsWyybbb.
WyybWWWWybnbbn
WybkWWsWybkbbn
Wybk.sssooubbn
.Wybsssooubbn.
..oosWWyyyoo..
..osWWWyyyoob.
..WWWWyyyyybbb
..kkkkkyyWyybb
...WWyk.kkWyyb
...WWyk..kWyyk
...WWyk...bbbk
...bbn....bbnn
..bbbn........'''
SIT3 = '''
..WWWWWykkkWyyyyb..
.WWyykkk...kkkkWyyb
.WWyk..........Wyyk
.WWyk..........Wyyk
.WWyk..........Wyyk
.WWyk..........Wyyk
.bbbn..........bbnn
bbbbn..........bbbn'''.replace('.bbbn..........bbnn', '.bbbn..........bbnn')
SITR = '''
..WWWy......
.WWWWyyb....
.WWWyyyb....
.WWyyWyb....
.WWybWyb....
.WWybWyb....
.sssyWyyb...
.ssssWWyoo..
.WWWWWWWoou.
.WWWWWWWWyyb
.yyyyyyyyWyyb
.....kkkkkWyb
......WWykWyb
......WWykWyb
......bbbkbbb
..........bbbb'''
COAT = '''
...WWWWyyb...
.WWyWWsyybb.
.WyyWWWyybb.
.WybWWsyynb.
.WybWWWyynb.
.WybsssooKb.
.WybWWsyynb.
.oo.WWWyy.oo'''
def relit(px):                                        # turned to the other side, the light still from the upper left
    q = mirror(px); o = dict(q)
    for (x, y), c in q.items():
        if (x - 1, y) not in q and c == 'n': o[x, y] = 'b'
        if (x - 1, y) not in q and c == 'b': o[x, y] = 'y'
        if (x + 1, y) not in q and c in 'yb' and y < 1: o[x, y] = 'n'
    return o
def sink(fr, t, lv):                                  # how far the back has given way: slowly down, a jerk up
    return round(keyed(t, [(2, 0), (12, 1 + (lv > 1)), (15, 1 + (lv > 1)), (17, 0)]))
def squash(px, s, low=-3): return {(x, y + (s if y < low else 0)): c for (x, y), c in px.items() if not (low - s <= y - 0 < low)} | {(x, y): c for (x, y), c in px.items() if y >= low}
def tremble(t, lv): return (t % 2) if lv > 1 and 11 <= t <= 16 else 0
UP = 5
def bearer(lv, s, tr, bow):                           # the one that carries him, on hands and knees, seen from the side, its head to the left
    k = squash(g(*KNEEL[lv]), s); k = {(x + (tr if y < -3 else 0), y): c for (x, y), c in k.items()}
    k = cut(k, lambda x, y: x > (-8, -11)[lv - 1])
    return stack(k, move(rows((-17, -20)[lv - 1], (-9, -10)[lv - 1], HEAD_L), tr, s + bow))
def helper(t, a):                                     # one of the two beside him, on its knees, his hand on its head: it gives way under the hand, a beat after the other
    n = 1 if a <= t <= a + 5 else 0; q = g(-22, 3, UPRIGHT); return {(x, y + (n if y < 0 else 0)): c for (x, y), c in sorted(q.items(), key=lambda p: p[0][1])}
def seat(fr, t, lv, d):                               # the kneeling ones, behind and before him
    s = sink(fr, t, lv); tr = tremble(t, lv); bow = 1 if 12 <= t <= 17 else 0
    if lv < 3:
        k = bearer(lv, s, tr, bow); return ([k], []) if d == 'down' else ([relit(k)], [])
    if d == 'right': return [move(helper(t, 5), -3, 0), relit(bearer(2, s, tr, bow))], []
    a, b = helper(t, 5), relit(helper(t, 12))
    if d == 'up': return [a, b], []
    f = stack(rows(-10, 2, 'yWyyb..........yWyyb y.y.y..........y.y.y'), move(cut(rows(-6, -7, HEAD_R), lambda x, y: x > -5), tr, s + bow))
    return [a, b], [f]
def kick(px, t):                                      # his heel tells it to stay up
    n = 1 if t in (13, 15) else 0; return {(x + (n if y > -5 and x > 1 else 0), y): c for (x, y), c in px.items()}
def shining(px, t):                                   # level 3: the pearls light up in turn
    o = dict(px); xs = (-8, -5, -1, 3, 6, 99)[t // 4 % 6]
    for (x, y), c in px.items():
        if xs <= x <= xs + 2 and y < -22 and c in 'yb': o[x, y] = {'y': 'W', 'b': 'y'}[c]
    return o
def printed(fr, t, lv):                               # the hands press their marks into the grass
    o = {}
    if fr.act != 'walk' or lv < 2: return o
    for k in range(1, 6):
        a = (t % 3) + 3 * k; odd = ((t - a) // 3) % 2
        x, y = {'down': (-15 if odd else 12, 0), 'up': (-15 if odd else 12, 1), 'right': (-12, -2 if odd else 1), 'left': (10, -2 if odd else 1)}[fr.dir]
        o |= onto(fr, t, a, rows(x, y, 'n.n.n nnnn. .nnn.' if a < 9 else 'n...n .nn.. ..n..'))
    return o
def drape(lv, s, d, t):                               # the cape from his shoulders down into their backs
    y0 = -10 - UP + s
    if d == 'down': return patch(quad((-6, y0), (5, y0), (-9, -7 + s), (8, -7 + s)), fold('ybnkkkkkkkkbnn'), 30, 20)
    if d == 'right': return patch(quad((-4, y0), (0, y0), (-11, -8 + s), (-1, -7 + s), lambda u, v: (1.5 * v * (1 - v) * 4 * (1 - u), 0)), fold('ybbnbnn'), 30, 24)
    w = 9 if lv < 3 else 8; lo = (-5, -4, 2)[lv - 1]
    p = patch(lambda u, v: (lerp(-6, 5, u) + (2 * u - 1) * (w - 6) * v ** .8, lerp(y0, lo - (2.5 if lv == 3 else 1.5) * abs(2 * u - 1) ** 2 * (1 if lv == 3 else -1), v)), fold('ybnnbbnnknnbbnnknnnnkk'), 40, 44)
    if lv == 3:                                       # under its hem the soles of the third one, and his hands on the hoods of the two
        p = stack(rows(-5, 3, 'yWyb.yWyb .yb...yb.'), rows(-13, -14 + s, '..oWWW ooWyyy .oo...'), rows(6, -14 + s, 'WWWo.. yyyWou ...ou.'), p)
    return p
def hurry(fr, t, lv, d):                              # walking: the same cape on its hands and knees behind him
    b = fr.bob; hands = lv > 1
    if d == 'right':
        q = [move(crawler(t, 0, hands=hands), -14, 0)]
        neck = patch(quad((-4, -10 + b), (-1, -10 + b), (-21, -9), (-16, -9), lambda u, v: (0, -math.sin(math.pi * v))), fold('ybbnbnn'), 30, 24)
        return [*([move(crawler(t, 3, dark), -15, -7)] if lv == 3 else []), neck, *q]
    if d == 'down':
        two = [((-14, -15)[lv - 1], (0, 1)[lv - 1], 0)] if lv < 3 else [(13, -4, 3), (-15, 2, 0)]; w = wave(t, 4)
        return [patch(quad((-6, -10 + b), (5, -10 + b), (-14 + w, -1), (12 + w if lv == 3 else 8 + w, 0)), fold('ybnkkkkkkkbnn'), 40, 30), *[move(comer(t, p, hands=hands) if x < 0 else relit(comer(t, p)), x, y) for x, y, p in two]]
    P = lambda u, v: (lerp(-6, 5, u) + (2 * u - 1) * (2 + 2 * (lv == 3)) * v ** .75 + .8 * v * wave(t, 4, -.3 * v), lerp(-10 + b, 1 - 2 * abs(2 * u - 1) ** 2, v))
    return [patch(P, fold('ybnnbbnnknnbbnnknnnnkk'), 54, 50), *([move(goer(t, 0, hands=hands), 0, 3)] if lv < 3 else [move(goer(t, 2), 8, 1), move(goer(t, 0), -7, 4)])]
def dress(fr, level, t):
    lv = level; d = side(fr); rt = fr.dir != 'left'; F = lambda px: flip(px, rt) if rt else relit(px)
    M = lambda px: flip(px, rt)
    hd = headpx(fr)
    if fr.act == 'idle':
        s = sink(fr, t, lv); dy = -UP + s; bk, ft = seat(fr, t, lv, d)
        tilt = 0
        hd = move(hd, 0, dy); dr = drape(lv, s, d, t)
        if d == 'down': body = stack(*bk, dr, *ft, move(kick(g(-7, 1, SIT) if lv < 3 else {**g(-13, -8, SITTOP3), **g(-9, 1, SIT3)}, t), 0, s))
        elif d == 'right': body = stack(*[F(q) for q in bk], M(dr), *[F(q) for q in ft], M(move(g(-4, 0, SITR), 0, s)))
        else: body = stack(*bk, dr)
        if t in (7, 8, 13, 14, 15) and fr.dir != 'up': hd |= eyes(fr, 'u' if t in (7, 8) else 'o', 'k', 'W' if t > 8 else None, dy)      # a slow blink; then he looks down at it
    else:
        dy = 0; bk = hurry(fr, t, lv, d); lg = legs(fr, 'W', 'y', 'b', 'n')
        if d == 'down':
            c = rows(-6, -10 + fr.bob, COAT.replace('K', 'u')); body = stack(*bk, lg, cut(c, lambda x, y: x > -4 and x < 4), arm(fr, -1, 'W', 'y', 'os', y=-9 + fr.bob), arm(fr, 1, 'b', 'n', 'ou', y=-9 + fr.bob))
        elif d == 'up': body = stack(lg, *bk)
        else:
            c = patch(quad((-3, -10 + fr.bob), (1, -10 + fr.bob), (-3, -3), (3, -3)), lambda u, v, x, y: 'so'[u > .6] if y == -6 else pick('Wyyb', u), 20, 24)
            body = stack(*[M(q) for q in bk], lg, M(c), M(arm(fr, 1, 'W', 'y', 'oo', y=-9 + fr.bob, n=5)))
    body.update(hd if d != 'up' else rim(hd))
    cr = crown(CROWN[lv], fr, t, x0=-7 - (lv == 3), k=.12, wide=99, lift=dy, dx={'right': -1, 'left': 1}.get(fr.dir, 0))
    body.update(shining(cr, t) if lv == 3 else cr)
    air = {}
    if lv > 1 and fr.act == 'idle' and 16 <= t <= 21 and not (lv == 3 and d != 'right'):     # it pushes up: earth flies from under its fingers
        k = t - 16; x, y = {'down': (-14, 1), 'right': (16, 1), 'up': (12, 1), 'left': (-18, 1)}[fr.dir]; sx = -1 if x < 0 else 1
        for dx, vy, sh in ((1.4, 2.6, 'uu wu .w'), (.5, 3.4, '.u uw')): air |= rows(round(x + sx * dx * (k + 1)), round(y - vy * (k + 1) + .62 * (k + 1) ** 2), sh if k < 4 else 'uw')
    return done(body, fr, glow=air, ground=printed(fr, t, lv))
