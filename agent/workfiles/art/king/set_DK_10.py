# set_DK_10.py: the petals: a mild boy in pale cloth, petals fall on him, and in the drift round his feet people lie asleep
from parts3_DK_10 import *
NAME = 'the petals'
LINE = 'Soft petals fall on him all day, and somebody lies under them.'
LEVELS = ('Petals lie round his feet, and a stiff white hand sticks out of them. Now and then it closes.',
          'His cape falls apart into petals. Under them a man lies with his mouth open, and his last breath still lifts a petal.',
          'Three dead men lie in the petals. The one in the middle opens his eyes and a hand comes up for the hem.')
FLOATS = True
CROWN = {1: '''
......We......
.....WWei.....
.s....ei....o.
.ss...so...oo.
.sWs.sWoo.oWo.
WWWWssWWooWWoo
sssssssoooooou''', 2: '''
......WW......
.....WWee.....
.We..eWei..We.
WWei..ei..WWei
.ei.s.so.o.ei.
.sssssssooooo.
WWsWWWsWWWoWWo
sssssssssooooo
ouuuuuuuuuuuuw''', 3: '''
.......WW.......
......WWee......
..WW..eWei..WW..
.WWee..ei..WWee.
.eWei.ssoo.eWei.
WW.ei.soo..ei.We
eeisssssoooooeei
.sWssWWssWWooWo.
.WWWWeeWWeeWWWo.
.ssssssssoooooo.
.ouuuuuuuuuuuuw.'''}
COAT = '''
...WWssWWe...
..WWWssWWee..
.WWWWsoWWeei.
.WeWWssWWeie.
.WeWWsoWWeie.
.WeWWssWWeie.
.Wesssssooee.
.WeWWWeWWeie.'''
SIDE = '''
..eWWee...
..eWWeei..
..eWWeei..
..eWWeei..
..eWWeei..
..essoou..
..eWWeei..
.eeWWeei..'''
# those below: grown men with beards, their skin gone white, sunk into the petals, heads fallen to the side, mouths open; the middle one looks out as far as his nose
DEAD = '..hhhhh... .hhhhhhhh. .hWeeeeyh. .heeeeeyyh .hbbeebbyh .eknyeknye .yeeWeyyy. .hyeWyyyh. .hhhhhhhh. .hhkkkkhh. ..hkkkkh.. ..hhhhhh.. ...hhhh...'
OUT_ = '..hhhhhhh.. .hhWeeeyhh. .heeeeeeyh. .heeyeyeyh. .hbbbebbbh. .yeeeeeeee. .yeeWeeyyy. .hyeWyeyyh. .hhhhhhhhh.'
HAIRS = (dict(h='w'), dict(h='n'), dict(h='u'))
def lying(x, y, k, right=False, breath=0):            # a head that has fallen to the side; breath: the jaw sinks
    q = {(a + round((5 - b) * (.45 if right else -.45)), b): c for (a, b), c in rows(0, 0, DEAD).items()}
    if not breath: q = {(a, b - (b > 10)): c for (a, b), c in q.items() if b != 10}
    return move({p: HAIRS[k].get(c, c) for p, c in q.items()}, x, y)
def staring(x, y, k, open_):                          # the one in the middle: lids half down, then wide open
    q = {p: HAIRS[k].get(c, c) for p, c in rows(x, y, OUT_).items()}
    return q | rows(x + 1, y + 5, ('ybkkekkbe', 'yknyeknye', 'yWkeeWkWe')[open_]) | (rows(x + 1, y + 4, 'hbbyebbyh'.replace('h', HAIRS[k]['h'])) if open_ == 2 else {})
CLAW = ('.y..y... .Wy.yb.y yWy.yb.y yWyyybyb .WyyyyYb .WyyybY. ..Wyb... ..Wyb... ..ssu... ..nbn... ..nbn...', '........ .yy.yb.. yWWyybby yWyyybyb .WyybyYb .WyyybY. ..Wyb... ..Wyb... ..ssu... ..nbn... ..nbn...', '........ ........ .yyyyyb. yWnynbnb yWyyyyYb .WyyybY. ..Wyb... ..Wyb... ..ssu... ..nbn... ..nbn...')   # a hand gone stiff in the air: open, closing, shut
CLAW = tuple(c.translate(str.maketrans('WybY', 'WWyb')) for c in CLAW)
BOOT = '.uuw. uoouw uuuuw uuuww .wwww .uuww .uuww'
def mir(text): return ' '.join(r[::-1] for r in text.split())
LEAF = ('.aab. aabbc .bcc.', '..aa. aabbb .bbc.', '.aaa. abbbc ..cc.')
def drift(cx, cy, rx, ry, bumps, seed, by=lambda x: 0):   # petals on petals, no edge of cloth: light on top, dark and rotten towards the grass; by(x): how far a wave lifts them
    o = {}; h = lambda x, y: max([0] + [b * max(0, 1 - ((x - a) / rx_) ** 2 - ((y - c) / ry_) ** 2) ** .5 for a, c, rx_, ry_, b in bumps])
    for j in range(-int(ry) // 2 - 2, int(ry) // 2 + 3):
        for i in range(-int(rx) // 4 - 2, int(rx) // 4 + 3):
            x = cx + 4 * i + 2 * (j % 2) + round(1.4 * rnd(seed, i, j) - .7); y = cy + 2 * j + round(1.2 * rnd(seed, i, j, 1) - .6); r = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
            if r > .8 + .4 * rnd(seed, i, j, 2): continue
            v = (h(x, y) - h(x - 2, y - 2)) * .5 - .75 * (y - cy) / ry - .25 * (x - cx) / rx + .5 * rnd(seed, i, j, 3)
            m = dict(zip('abc', 'Wei' if v > .75 else 'eei' if v > .3 else 'eip' if v > -.1 else 'ipp' if v > -.45 else 'ppn'))
            o |= {p: m[c] for p, c in rows(round(x - 2), round(y - 1 + by(x)), LEAF[int(rnd(seed, i, j, 4) * 3)]).items()}
    return {p: ('n' if c == 'p' else 'p' if c == 'i' else c) if (p[0], p[1] + 1) not in o else c for p, c in o.items()}
def over(px, x0, x1, y, seed, tones='eip'):           # petals that lie over what sinks: a torn row of them
    o = {}
    for i, x in enumerate(range(x0, x1 - 2, 3)): o |= {p: dict(zip('abc', tones))[c] for p, c in rows(x, y + round(1.6 * rnd(seed, i) - .8), LEAF[(i + seed) % 3]).items()}
    return o
def scale(x, y, sh):                                  # overlapping petals as cloth: a petal is 8 wide, 5 high
    r = y // 5; u = (x + 4 * (r % 2)) % 8; v = y % 5
    c = ('eeeeeeei', 'eWWeeeei', 'eWeeeeii', 'ieeeeiip', 'pieeiipp')[v][u]
    return {'W': 'e', 'e': 'i', 'i': 'p', 'p': 'p'}[c] if sh else c
def tide(t, *keys): return round(keyed(t, keys))
def cape(fr, t, lv, d):
    keys = {'down': [(-10, -7, 6), (-7, -9, 8), (-3, -9 - lv, 8 + lv), (0 + (lv > 1), -10 - 2 * lv, 9 + 2 * lv)],
            'up': [(-11, -5, 4), (-9, -7, 6), (-4, -8 - lv, 7 + lv), (0 + (lv > 1), -9 - 2 * lv, 8 + 2 * lv)],
            'right': [(-10, -6, -1), (-6, -8 - lv // 2, -1), (-3, -9 - lv, -1), (0 + (lv > 1), -11 - 2 * lv, 0)]}[d]
    sw0 = hang(fr, t, 1.8, .5); walk = fr.act == 'walk'
    sw = (lambda v: -abs(sw0(v)) - (2 * v if walk else 0)) if d == 'right' else sw0
    f = folds([(0, 0, 'W'), (.1, .08, 'e'), (.24, .2, 'i'), (.34, .3, 'e'), (.5, .46, 'W'), (.56, .52, 'e'), (.7, .68, 'i'), (.8, .78, 'e'), (.88, .86, 'i'), (.95, .95, 'p')] if d != 'down' else
              [(0, 0, 'W'), (.06, .06, 'e'), (.14, .14, 'i'), (.2, .22, 'p'), (.8, .75, 'p'), (.86, .8, 'i'), (.95, .93, 'p')])
    c = cloth(keys, f, sw, fr.bob)
    c = tongues(c, lambda x: (0, 0, 0, 0, 1, 1 + (lv > 1), 1 + (lv > 1), 1)[(x + 40) % 8] if d == 'up' else (0, 0, 1, 1)[(x + 40) % 4])
    if lv > 1:
        for (x, y) in list(c):
            if y > (-4 if lv == 2 else -99) and (d != 'down' or abs(x + .5) > 7):
                xx = x - round(sw(max(0, (y + 10) / 11))); c[x, y] = scale(xx, y + 24, xx > (5 if d != 'right' else -4))
    return c
def bed(fr, t, lv, d):                                # who lies there
    if fr.act == 'walk': return train(fr, t, lv, d)
    x0 = {'down': 0, 'up': 0, 'right': -13}[d]; y0 = {'down': 3, 'up': 4, 'right': 1}[d]; br = 1 if t % 12 >= 6 else 0
    if lv == 1:
        q = drift(x0, y0, 14, 4.5, [(x0 + 2, y0 + 1, 9, 6, 4)], 4); X = x0 + 8 if d != 'right' else x0 - 9
        cl = clock(t, (0, 0), (9, 1), (11, 2), (17, 1), (19, 0)); return stack(q, rows(X, y0 - 9, CLAW[cl])) | over(q, X - 2, X + 10, y0 - 1, 2) | over(q, X, X + 9, y0 + 1, 3, 'ipn')
    if lv == 2:
        q = drift(x0, y0 + 2, 17, 6, [(x0 - 1, y0 + 3 - br, 8, 7, 4 + br), (x0 + 8, y0 + 4, 6, 6, 3)], 7); a = t - 11; up = (0, 1, 4, 6, 7, 7, 6, 5, 3, 2, 1, 0)[a] if 0 <= a < 12 else 0      # a petal lies on his mouth: his breath blows it up, and it comes down again
        k = 1 if 8 <= t <= 13 else 0; q = stack(q, rows(x0 + 11, y0 - 4, BOOT), lying(x0 - 14, y0 - 7, 0, breath=k), rows(x0 + 2, y0 - 6, CLAW[1]))
        q |= over(q, x0 - 16, x0 - 3, y0 + 5, 5) | over(q, x0 - 15, x0 - 2, y0 + 7, 1, 'ppn') | over(q, x0, x0 + 9, y0 + 1, 2) | over(q, x0 + 9, x0 + 17, y0 + 1, 3, 'ipp')
        return q | rows(x0 - 9 + (1 if 3 <= a <= 7 else 0), y0 - up, PETAL[(a // 2 if 0 < a < 11 else 0) % 4])
    q = drift(x0, y0 + 5, 18, 8, [(x0 - 9, y0 + 8, 7, 7, 4), (x0 + 9, y0 + 7, 7, 7, 4), (x0, y0 + 11, 6, 6, 4)], 3); eye = clock(t, (0, 1), (3, 0), (5, 1), (8, 2), (18, 1))
    r = tide(t, (6, 0), (10, 8), (15, 8), (20, 0)); q = stack(q, lying(x0 - 15, y0 - 5, 0), lying(x0 + 6, y0 - 4, 2, True, 1), staring(x0 - 5, y0 + 2, 1, eye))
    q |= over(q, x0 - 18, x0 - 6, y0 + 6, 5) | over(q, x0 + 6, x0 + 18, y0 + 8, 2, 'ipp') | over(q, x0 - 7, x0 + 7, y0 + 11, 1) | over(q, x0 - 6, x0 + 5, y0 + 13, 4, 'ppn')
    if r > 0: q = stack(q, cut(rows(x0 + 2, y0 + 7 - r, CLAW[1 if r > 6 else 0]), lambda x, y: y < y0 + 7)) | over(q, x0 + 1, x0 + 10, y0 + 6, 6)
    return q
def train(fr, t, lv, d):                              # walking the drift is drawn after him, and they with it
    s = round(1.6 * wave(t, 2)); hop = 1 if t % 6 in (1, 2) else 0; x0, y0 = {'down': (9 + s, -5), 'up': (s, 5), 'right': (-14, 1 - hop)}[d]
    lag = lambda x: round(.8 * math.sin(2 * math.pi * (t / 12 - x / 26))); H = lambda px, x: move(px, 0, lag(x))
    if lv == 1:
        x0 += {'down': 5, 'up': 0, 'right': 1}[d]; X = x0 + {'down': 4, 'up': -4, 'right': -10}[d]; q = drift(x0, y0 + 2, 11 if d != 'up' else 10, 4.5, [(x0, y0 + 3, 8, 6, 4)], 4, lag)
        return stack(q, H(rows(X, y0 - 7, CLAW[0]), X)) | over(q, X - 2, X + 10, y0 + 1 + lag(X), 2) | over(q, X, X + 9, y0 + 3 + lag(X), 3, 'ipn')
    if lv == 2:
        k = 1 if d == 'right' else -1; X = lambda x, w=0: x0 + k * x - (w if k < 0 else 0); y0 += d == 'up'
        q = drift(x0, y0 + 2, 16, 5.5, [(X(-1), y0 + 4, 8, 8, 4), (X(8), y0 + 5, 7, 7, 3)], 7, lag); f = lambda x, w: H(rows(X(x, w), y0 - 4, BOOT), X(x))
        q = stack(q, f(8, 5), H(lying(X(-13, 10), y0 - 7, 0, k < 0, hop), X(-10))); a, b = X(-16, 13), X(6, 11)
        return q | H(over(q, a, a + 13, y0 + 5, 5), X(-10)) | H(over(q, b, b + 11, y0 + 1, 3), X(9))
    if d == 'down': y0 -= 1
    if d == 'right': x0 += 1
    q = drift(x0, y0 + 5, 17, 7.5, [(x0 - 9, y0 + 7, 7, 7, 4), (x0 + 9, y0 + 7, 7, 7, 4)], 3, lag)
    q = stack(q, H(lying(x0 - 14, y0 - 5, 0, breath=hop), x0 - 10), H(lying(x0 + 6, y0 - 4, 2, True, 1), x0 + 10), H(staring(x0 - 5, y0 + 1, 1, 1), x0))
    return q | H(over(q, x0 - 17, x0 - 5, y0 + 6, 5), x0 - 10) | H(over(q, x0 + 6, x0 + 17, y0 + 8, 2, 'ipp'), x0 + 10) | H(over(q, x0 - 7, x0 + 7, y0 + 10, 1), x0) | H(over(q, x0 - 6, x0 + 5, y0 + 12, 4, 'ppn'), x0)
def shed(fr, t, lv):                                  # petals the train loses lie on the grass
    o = {}
    if fr.act != 'walk': return o
    for i in range(lv + 1):
        a = (t - i * 24 // (lv + 1)) % (24 // 1); x, y = {'right': (-24, 2 + 3 * (i % 2)), 'left': (22, 2 + 3 * (i % 2)), 'up': (-9 + 6 * i, 10), 'down': (4 + 7 * i, -12)}[fr.dir]
        if a < 7: o |= onto(fr, t, a, rows(x, y, '.We eei .ii' if a < 4 else '.e. ei.'))
    return o
def falling(fr, t, lv):                               # petals, few and slow, only over him; from level 3 on whole blossoms among them
    o = {}; vx, vy = SPEED[fr.dir] if fr.act == 'walk' else (0, 0); many = (2, 3, 3)[lv - 1]
    for i in range(many):
        a = (t + i * 24 // many) % 24; x = (-15, 13, -12)[i] + 2 * math.sin(a * .55 + i) - vx * .12 * (a - 11); y = -44 + 1.8 * a - vy * .02 * a
        if a > 22: continue
        o |= petal(x, y, a // 3 + i) if not (lv == 3 and i == 1) else rows(round(x), round(y), ('.WW. WssW eWWe .ie.', '.We. WsWe eWsi .ei.')[a // 3 % 2])
    return o
def dress(fr, level, t):
    d = side(fr); rt = fr.dir != 'left'; lv = level; M = lambda px: flip(px, rt); b = fr.bob
    c = cape(fr, t, lv, d); lies = bed(fr, t, lv, d); lg = legs(fr, 'W', 'e', 'u', 'w'); walk = fr.act == 'walk'
    if d == 'down': body = stack(*([lies, c, lg, rows(-7, -10 + b, COAT)] if walk else [c, lg, rows(-7, -10 + b, COAT), lies]))
    elif d == 'up': body = stack(*([lg, lies, c]))
    else: body = stack(M(c), M(lies), lg, M(rows(-5, -10 + b, SIDE)), M(arm(fr, 1, 'W', 'e', 'oo', y=-9 + b, n=5)))
    body |= rim(headpx(fr)) if d == 'up' else headpx(fr)
    body |= crown(CROWN[lv], fr, t, x0=-7 - (lv == 3), wide=5, dx={'right': -1, 'left': 1}.get(fr.dir, 0))
    return done(body, fr, glow=falling(fr, t, lv), ground=shed(fr, t, lv))
