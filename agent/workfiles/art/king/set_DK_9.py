# set_DK_9.py: the cape that kneels: standing still his cape is on hands and knees and he sits on its back; walking it hurries after him
from parts3_DK_26 import *
NAME = 'the cape that kneels'
LINE = 'When he stops, his cape goes down on hands and knees and he sits on it.'
LEVELS = ('The cape bends its back and bows its head for him; he sits there, bored.',
          'It has arms and hands of its own; it trembles under him, sinks, and pushes itself up again. When he walks it crawls after him.',
          'Three of them make a throne: one bears him, two hold his arms. His crown of great pearls begins to shine.')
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
SIDE3 = (-20, 2, '''
......yyyy.....
....yybbbbyyy..
...ybbbbbkbbby.
..ybbbbbkbbbbby
..ybbbbbkbbbbbn
.ybbbbbnkbbbbnn
.ybbbbbnkkbbnnk
.ybbbbnnbbkkkk.
.ybbbbnkbbbbbbb
.ybbbbnkkkbbbyy
.ybbbbnnkkkkkyy
.ybbbbnnnkkkkkk
.ybbbbbnnnkkkkk
.bbbbbbbbbnnkkk
.bbbbbbbbbbbnnk
.nbbbbnnbbbbbnk
ynnbbnnnnbbbbnk
yyybbnnnnnnnnnk''')
FRONT3 = (-10, 4, '''
ybn..............ybn
bbn...yyyyyyy....bbn
bbn..ybbbbbbbn...bbn
bbn.ybbbbbbbbnn..bbn
bbn.ybbbbbbbbnn..bbn
bbn.bbbbbbbbnnn..bbn
bbn.nbbbbbbnnnk..bbn
sso..nnbbbnnnk...ssu
yyb...nnnnnnk....ybb
y.y..............y.y''')
SIDEF = (-21, 2, '''
.....yyyyy.....
...yybbbbbby...
..ybbbbbbbbbbn.
.ybbbyyyybbbbnn
.ybbybbbbbkbbnn
ybbybbbbbbnkbnn
ybbybbbbbbnkbnn
ybbybbbbbbnkbnn
ybbkbbbbbnnkbnn
ybbkkbbbnnkkbnn
ybbnkknnnkkkbnn
.bbnkkkkkkkbbnn
.bbbnkkkkkbbbnk
.bbbnkkkkkbbbnk
.ssonknknkssonk
.yyybnknknyybnk
.y.y..kkk.y.y..''')
SITTOP3 = '''
.........WWWWWyyb.........
.......WWWWWsWyybbb.......
.....WWWyWWWWWyybbbbb.....
...ooWyykWWsWyybkbbnoo....
...oook..WWWWyyb..koou....
.........WWsWyyb..........
..........sssoou..........
.........Wybsoobb.........'''
BACK3 = (-20, 1, '''
........yyyyb...
......yybbbbbn..
.....ybbbbbbbbn.
....ybbbbbnbbbn.
...ybbbbbnkbbbn.
..ybbbbbnnkknnk.
..ybbbbnnbbbkk..
.ybbbbbnybbbbbbb.
.ybbbbnnkybbbbbbbyy
.ybbbbnnkkknnnnbbyy
.ybbbbnnkkkk.
.ybbbbbnnkkk.
.ybbbbbnnnkk.
.ybbbbbbnnkk.
ybbbbbbbbnnk.
ybbbbbbbbnnnk
bbbbbbbbbbnnk
nbbbbbbbbbbnnk
nnnbbbbbbbbbnk
yynnnbbbbbbbnk
yybbbbbbbbbnnk
bbbnnnnnnnnnnk''')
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
SIT3 = '\n'.join(SIT.split()[10:11]) + '''
..kkWyykkWyyk.
...WWyk..Wyyk.
...bbnk..bbnk.'''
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
def seat(fr, t, lv, d):                               # the kneeling ones, behind and before him
    s = sink(fr, t, lv); tr = tremble(t, lv); bow = 1 if 12 <= t <= 17 else 0
    if lv < 3:
        k = squash(g(*KNEEL[lv]), s); k = {(x + (tr if y < -3 else 0), y): c for (x, y), c in k.items()}
        k = {(x, y + (bow if x < -9 and y < 1 else 0)): c for (x, y), c in k.items()}
        return ([k], []) if d == 'down' else ([relit(k)], [])
    if d == 'right':
        k = relit(squash(g(*KNEEL[2]), s)); b = g(*BACK3)
        return [b], [move(k, 1, 0)]
    S3 = SIDE3 if d == 'up' else SIDEF
    a = squash(g(*S3), 1 if 5 <= t <= 10 else 0); b = squash(g(*S3), 1 if 12 <= t <= 16 else 0)
    f = squash(g(*FRONT3), s, -1); f = {(x + (tr if y < 0 else 0), y): c for (x, y), c in f.items()}
    if d == 'up': return [a, relit(b)], []
    return [a, relit(b)], [f]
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
    w = 9 if lv < 3 else 8; lo = (-5, -4, 4)[lv - 1]
    p = patch(lambda u, v: (lerp(-6, 5, u) + (2 * u - 1) * (w - 6) * v ** .8, lerp(y0, lo - (2.5 if lv == 3 else 1.5) * abs(2 * u - 1) ** 2 * (1 if lv == 3 else -1), v)), fold('ybnnbbnnknnbbnnknnnnkk'), 40, 44)
    if lv == 3:                                       # the third one's bent back shows through the cloth, his hands beside it
        p |= {q: c for q, c in g(-6, 2, '...yyyyybb... .yybbbbbbbn. ybbbbbbbbbnn ybbbbbbbbbnn bbbbnkbbbbnn bbbnkkkbbbnk .bbnkkkkbbnk').items()}
        p = stack(p, rows(-9, 2, 'yyb yyb y.y'), rows(6, 2, 'ybb yyn y.y'))
    return p
HAND = '.yyb yyybn y.y.'
def hurry(fr, t, lv, d):                              # walking: the same cape on its hands and knees behind him; [behind him], over
    b = fr.bob; w = lambda p, n=4: wave(t, n, -p); st = [(0, -1)[w(p) > 0] for p in (0, .5)]; fw = [round(2 * w(p + .25)) for p in (0, .5)]
    if d == 'down':
        W_ = (11, 12, 14)[lv - 1]
        def P(u, v):
            k = abs(2 * u - 1); hump = (0, 1.5, 3)[lv - 1] * math.exp(-((v - .62) / .16) ** 2)
            return lerp(-6, 5, u) + (2 * u - 1) * ((W_ - 6) * v ** .7 + hump), lerp(-10 + b, (0, 1, 1)[lv - 1] - 1.2 * (1 - k), v) + (w(.1 + .5 * (u > .5)) * .7 * v)
        o = [patch(P, fold('ybbnbnkkkkkkkkkkbnbbnn'), 50, 40)]
        if lv > 1: o += [move(rows(-W_ - 3, 0, '.sso yyybb y.yb'), 0, st[0] * 2 + 1), move(rows(W_ - 2, 0, 'sso. yybbn yb.n'), 0, st[1] * 2 + 1)]
        if lv == 3: o += [move(rows(x, -9, '.yyyyy. ybbbbbn ybbbbbn bbbbbnn nbbbnnk .nnnnk.'), 0, st[k]) for k, x in enumerate((-14, 7))]
        return o, []
    if d == 'up':
        W_, lo = ((9, 2), (11, 5), (14, 7))[lv - 1]
        P = lambda u, v: (lerp(-6, 5, u) + (2 * u - 1) * (W_ - 6) * v ** .75 + .8 * v * w(.3 * v), lerp(-10 + b, lo - 2.5 * abs(2 * u - 1) ** 2 + .6 * w(u), v))
        p = patch(P, fold('ybnnbbnnknnbbnnknnnnkk'), 54, 50); hs = []
        for i, (x, y) in enumerate({1: [(0, -1)], 2: [(0, 1)], 3: [(-8, 0), (0, 3), (8, 0)]}[lv]):       # bent backs under the cloth
            q = rows(x - 5, y - 4, '...yyyb... .yybbbbbn. ybbbbbbbnn ybbbnbbbnn bbbnknbbnk .bnkkknnk.'); p |= {k: c for k, c in move(q, 0, round(.8 * w(.33 * i))).items() if k in p}
        if lv > 1: hs = [move(rows(-W_ - 3, 1, '..yb .ybb yybb yyyb y.y.'), 0, 2 * st[0] + 1), move(rows(W_ - 2, 1, 'yb.. ybn. ybbn yybn .y.y'), 0, 2 * st[1] + 1)]
        return [*hs, p], []
    def one(i, dx, dy):                               # one of them on hands and knees, shorter than under him; arm and knee in turn
        r = round(.8 * w(.33 * i)); a = fw[i % 2]; up = 2 * st[(i + 1) % 2]; x0, y1, txt = KNEEL[min(lv, 2)]; q = {}
        for (x, y), c in g(0, 1, txt).items():
            if 14 <= x < 22: continue
            if x >= 22: x -= 8
            if lv == 1: q[x, y + (r if y < -1 else 0)] = c; continue
            m, n = x, y + (r if y < -4 else 0)
            if 7 <= x <= 12 and y > -5 or x == 6 and y > -1: m, n = x - round(a * min(1, (y + 5) / 4)), y + (up if y > -4 else 0)
            elif x > 12 and y > -3: m = x + round(a * .6)
            if (m, n) not in q or c != 'k': q[m, n] = c
        return [move(relit(q), -5 + dx, dy)]
    neck = patch(quad((-4, -10 + b), (-1, -10 + b), (-17, -8), (-11, -8)), fold('ybbnbnn'), 30, 24)
    return [*(one(1, -2, -6) if lv == 3 else []), *one(0, 0, 0), neck], []
def dress(fr, level, t):
    lv = level; d = side(fr); rt = fr.dir != 'left'; F = lambda px: flip(px, rt) if rt else relit(px)
    M = lambda px: flip(px, rt)
    hd = headpx(fr)
    if fr.act == 'idle':
        s = sink(fr, t, lv); dy = -UP + s; bk, ft = seat(fr, t, lv, d)
        tilt = 0
        hd = move(hd, 0, dy); dr = drape(lv, s, d, t)
        if d == 'down': body = stack(*bk, dr, *ft, move(kick(g(-7, 1, SIT) if lv < 3 else {**g(-13, -8, SITTOP3), **g(-7, -4, SIT3)}, t), 0, s))
        elif d == 'right': body = stack(*[F(q) for q in bk], M(dr), *[F(q) for q in ft], M(move(g(-4, 0, SITR), 0, s)))
        else: body = stack(*bk, dr)
        if t in (7, 8, 13, 14, 15) and fr.dir != 'up': hd |= eyes(fr, 'u' if t in (7, 8) else 'o', 'k', 'W' if t > 8 else None, dy)      # a slow blink; then he looks down at it
    else:
        dy = 0; bk, _ = hurry(fr, t, lv, d); lg = legs(fr, 'W', 'y', 'b', 'n')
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
    if lv > 1 and fr.act == 'idle' and 16 <= t <= 21:     # it pushes up: earth flies from under its fingers
        k = t - 16; x, y = {'down': (-14, 1), 'right': (12, 1), 'up': (12, 1), 'left': (-14, 1)}[fr.dir]; sx = -1 if x < 0 else 1
        for dx, vy, sh in ((1.4, 2.6, 'uu wu .w'), (.5, 3.4, '.u uw')): air |= rows(round(x + sx * dx * (k + 1)), round(y - vy * (k + 1) + .62 * (k + 1) ** 2), sh if k < 4 else 'uw')
    return done(body, fr, glow=air, ground=printed(fr, t, lv))
