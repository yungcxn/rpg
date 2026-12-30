# set_DK_28.py: swallowed: a tall robe with a bowed crown and nobody's face under it, and between its folds, where he always was, the face of the boy
from parts3_DK_24 import *
NAME = 'swallowed'
LINE = 'A king has swallowed him, and he looks out of its chest.'
LEVELS = ('his own collar has grown up to his nose, and the crown no longer touches his hair', 'crown and hood have moved up off him; his face is left behind in the folds, and now and then they shut', 'the big king is complete: his two hands lie spread on his full belly, left and right of the boy, and pat it')
FLOATS = True
CROWN = {1: '''
.s....s....s.
sWo..sWo..soo
.so..Wso..ou.
.Wso.Wso.oou.
.WssoWsooosu.
.WspssipoopU.
.ssnsspnoonu.
..uuuuuuuww..''', 2: '''
.......s.......
.s....sWo....s.
sWo...Wso...soo
.so..sWsoo..ou.
.Wso.Wssoo.oou.
.WssoWsooosoou.
.WspsssipssopU.
.ssnsssnnssonu.
..uuuuuuuuuww..''', 3: '''
........s........
.......sWo.......
.s....sWWso....s.
sWo....Wso....soo
.sWo..sWsoo..oou.
.Wsoo.Wssoo.ooou.
.WssssWssooosoou.
.WsipssWipsospoU.
.WsppsspposopnuU.
..sssssssooooou..
..uuuuuuuuuuuww..'''}
CROWN = {k: v.replace('U', 'u') for k, v in CROWN.items()}
VIO = [(0, 0, 'i'), (.05, .04, 'p'), (.16, .12, 'n'), (.26, .2, 'p'), (.36, .3, 'n'), (.62, .62, 'n'), (.72, .74, 'k'), (.8, .82, 'n'), (.93, .93, 'k')]
BACKV = [(0, 0, 'i'), (.05, .04, 'p'), (.15, .11, 'n'), (.22, .17, 'p'), (.36, .31, 'n'), (.46, .42, 'p'), (.56, .54, 'n'), (.68, .66, 'k'), (.74, .72, 'n'), (.9, .9, 'k')]
ROBE = {1: [(-11, -6, 5), (-7, -8, 7), (0, -9, 8)], 2: [(-20, -7, 6), (-16, -9, 8), (-9, -10, 9), (1, -12, 11)], 3: [(-21, -7, 6), (-17, -10, 9), (-9, -11, 10), (4, -14, 13)]}
SIDE = {1: [(-11, -6, 1), (-7, -7, 2), (0, -10, 1)], 2: [(-20, -8, 2), (-16, -10, 3), (-9, -10, 4), (1, -14, 3)], 3: [(-21, -8, 2), (-17, -11, 3), (-9, -11, 4), (4, -18, 4)]}
def part(fr, t, level):                                # how far the folds stand open 0..1: a breath, and once they shut on him
    if fr.act == 'walk': return .92 + .08 * wave(t, 4)
    return keyed(t, (0, 1), (3, .92), (6, 1), (10, 0), (13, 0), (18, 1))
def opening(y, w, b): 
    v = (y - b + 21) / 17; return w * math.sin(math.pi * min(1, max(0, v)) ** .8) ** .55 if 0 < v < 1 else 0
HANDS = '''
.....kk...
.kkkkeek..
ksoeeeekkk
ksoeeeeeeek
ksoeeeukkk.
.kueeekeek.
.kekeeukeuk
.kuekeek.k.
..kkkuuk...
.....kk....'''                                      # one big hand laid on the belly from the side, its fingers spread; the other one lies apart, a tone darker
HAND1 = '''
.kkkk....
ksoeekkk.
ksoeeeeek
ksoeeukk.
.kueeeek.
.kekeukek
.kuekeek.
..kkkkk..'''
def hands(): h = grid(HANDS, -13, 0); return over(h, {p: {'e': 'e', 's': 'o', 'o': 'u'}.get(c, c) for p, c in mirror(h).items()})
def hood(fr, level, t, b):                             # the head of the big one: bowed, and nothing in it
    d = fr.dir; y0 = (-26, -28)[level - 2]; side = d == 'right'
    c = cloth([(y0, -5, 2), (y0 + 2, -7, 4), (y0 + 5, -8, 5), (y0 + 9, -8, 3)] if side else [(y0, -5, 4), (y0 + 2, -7, 6), (y0 + 6, -7, 6), (y0 + 9, -6, 5)], folds([(0, 0, 'i'), (.08, .08, 'p'), (.3, .3, 'n')] if d != 'up' else BACKV))
    c = ringed(c)
    if d != 'up':
        for y in range(y0 + 1, y0 + 9):
            v = (y - y0 - 1) / 8; w = 4 * math.sin(math.pi * min(1, .25 + v * .75)) ** .5
            for x in range(-9, 8):
                q = abs(x + .5) if not side else abs(x - 2.5) if x < 6 else 99
                if q < w and (not side or (x, y) in c): c[x, y] = 'k'
                elif q < w + 1 and (x, y) in c and c[x, y] != 'k': c[x, y] = 's' if x < 0 else 'o'
        for x in ((-5, 4) if not side else (6,)):
            if (x, y0 + 2) in c and not side: c[x, y0 + 2] = 's' if x < 0 else 'o'
    return move(c, side * 1, b)
def sleeve(side, sw):
    c = cloth([(-19, -11, -9), (-13, -15, -9), (-5, -16, -10), (-2, -15, -9)] if not side else [(-18, -7, -2), (-12, -8, -1), (-6, -6, 2), (-2, -4, 2)], folds([(0, 0, 'i'), (.14, .14, 'p'), (.55, .5, 'n')]), sw); return ringed(c)
def dress(fr, level, t, head):
    d, b, walk = fr.dir, fr.bob, fr.act == 'walk'; up, side = d == 'up', d == 'right'; k = part(fr, t, level); shut = k < .2
    front, glow, ground = {}, {}, {}
    late_b = at(fr.act, d, (t - 1) % N).bob; sw = hang(fr, t, 1.3, .6)
    swing_ = (lambda v: -abs(sw(v)) - 1.5 * v * walk) if side else sw
    c = cloth((SIDE if side else ROBE)[level], folds(BACKV if up else VIO), swing_, b)
    hem = {1: ((-12, -3, 2), (-3, 4, 1), (4, 12, 2)), 2: ((-15, -4, 2), (-4, 5, 1), (5, 15, 3)), 3: ((-19, -6, 3), (-6, 5, 1), (5, 16, 3))}[level]
    c = ringed(hemmed(hemmed(tongues(c, fingers(t, walk, *hem)), 'so', 1), 'o' if level < 3 else 'su', 1, 1) if level > 1 else hemmed(tongues(c, fingers(t, walk, *hem)), 'so', 1))
    hd = {p: q for p, q in head.items() if p[1] >= -18 + b or level == 1}
    legs = dimmed(feet(fr, -2), dict(r='n', u='w', o='u')); pat = 0 if walk else 1 if t in (13, 15) else 0
    if level == 1:                                      # his own collar, up to the nose; the back of it stands behind his ears
        up_ = 0 if walk else round(1 - k)
        if side: col = grid('..kk....kk .kpnk..kpk .kpnnkkpnk kipnnnnpnk kipnnnnnnk ksssssooook', -6, -8) if not up_ else grid('..kk....kk .kpnkkkpnk .kpnnnnpnk kipnnnnpnk kipnnnnnnk ksssssooook', -6, -8)
        elif up: col = grid('.kkkkkkkkkk. kipnnpnnnnnk kipnnpnnknnk kipnnpnnknkk ksssssoooook', -6, -8)
        else: col = grid('.kk........kk. kipk......knnk kipnkk..kknnnk kipnnnkknnnnnk .kipnnpnnnnnk. .kssssssooook.', -7, -8)
        col = move(col, 0, b - up_)
        cr = atop(CROWN[1], fr, t, -19 - (0 if walk else round(1.4 * (1 - k))))
        body = over(legs, c, sidearm(fr, t, 'pnk', 'ou') if side else {}, hd, col, cr) if not up else over(legs, c, hd, col, cr)
        if not up and up_: body.update(eyes(fr))
    else:
        w = 7.4 * k; inn = {}
        if not up:
            for y in range(-22, -3):
                q = opening(y, w, b)
                if q < 1:
                    if -20 < y - b < -5 and not side: inn[-1, y] = 'k'; inn[0, y] = 'w' if y % 3 else 'k'
                    continue
                for x in range(-9, 9):
                    if side:
                        e = round(5 - 1.45 * q)          # the edge of the fold, drawn back from his profile
                        if x >= e and (x, y) in c or x >= e and (x, y) in hd: inn[x, y] = 's' if x == e else 'r' if x == e + 1 else hd.get((x, y), 'k')
                    else:
                        a = q - abs(x + .5)
                        if a > 0: inn[x, y] = ('s' if x < 0 else 'o') if a <= 1 else ('r' if x < 0 else 'w') if a <= 2 else 'k'
                        if a > 2 and (x, y) in hd: inn[x, y] = hd[x, y]
            if k > .8:
                for p, q in eyes(fr, 'W' if walk or t not in (20, 21) else 'u').items(): inn[p] = q
            if side: inn = {p: q for p, q in ringed(inn).items() if p in inn or p not in c}
        h = hood(fr, level, t, late_b); cr = atop(CROWN[level], fr, t, (-26, -28)[level - 2] + 1, tl=.12 if side else 0, dx=1 if side else 0, dy=late_b - b)
        body = over(legs, c, inn, h, cr)
        if level == 3:
            lag = hang(fr, t, .8, .4, .3); s = sleeve(side, lag); s2 = {} if side else {(-1 - x, y): {'i': 'n', 'p': 'n', 'n': 'k'}.get(q, q) for (x, y), q in sleeve(False, lambda v: -lag(v)).items()}
            if up: s = {p: q for p, q in over(s, s2).items() if p not in c}; body = over(s, body)
            else: body = over(body, move(over(s, s2), 0, b), move(grid(HAND1, 0, 0) if side else hands(), 0, b - pat))
        if not walk:                                     # a button jumps off the full robe; the empty hood breathes out
            glow.update(ringed(fall(t, 11, 6, (-1 if level == 3 else 1) if not side else 6, -5, .2 if level == 3 and not side else .9, 5, ('ss ou', '.s so', 'ss ou', 'sso .u.'), 5)) if not up else {})
            if level == 3 and not up and 15 <= t < 22:
                a = t - 15; glow.update(move(rows(-2, -1, ('.y. yWy', '.yW. yWWy .by.', '.y.y WyWb .bb.', 'y..y .b..', 'b..b')[min(4, a // 2 + (a > 5))]), round((3 if not side else 7) + a * .8), round(-21 - a * .7)))
    return done(Look(body, {}, front, glow, ground))
dress = turned(dress)
