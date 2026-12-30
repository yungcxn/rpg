# set_DK_20.py: the eyes that stay: his face has two empty sockets, the eyes hang in the air where he was and shoot home after him
from parts3_DK_20 import *
NAME = 'the eyes that stay'
LINE = 'He walks off and his eyes stay where he stood, looking at you, and then they go after him.'
LEVELS = ('his eyes slip out of his face and come home late', 'eyes, lids and brows stay a whole body behind him, and they weep when he leaves them', 'the whole face stays behind. When he turns his head it still looks at you, weeps, and shoots home in two streaks; under the crown there is nothing')
FLOATS = True
CROWN = {1: '''
.......s.......
.s....Wso....o.
.so..Wssoo..ou.
.ssossssooooou.
.sksksksokokow.
.sksksksokokow.
.uuuuuuuwwwwww.''', 2: '''
.......W.......
.......s.......
.s....Wso....o.
Wso..Wssoo..sou
.sso.WssooooouU
.ssssssssooooU.
.sksksksokokow.
.sksksksokokow.
.uuuuuuuwwwwww.''', 3: '''
........W........
.......Wso.......
.s.....Wso.....o.
Wso.s.WssoU.o.sou
.ssoso.sso.souou.
.sssssssssooooou.
.ssksksksokokouw.
.ssksksksokokouw.
..sssssssoooouw..
..ssssssssoooou..
..uuuuuuuwwwwww..'''}
CROWN = {k: v.replace('U', 'u') for k, v in CROWN.items()}
C = folds([(0, 0, 'b'), (.12, .1, 'n'), (.3, .26, 'k'), (.72, .74, 'n'), (.9, .92, 'k')])
S = folds([(0, 0, 'b'), (.14, .1, 'n'), (.4, .3, 'k'), (.5, .4, 'b'), (.58, .5, 'n'), (.85, .8, 'k')])
B = folds([(0, 0, 'b'), (.08, .06, 'n'), (.22, .17, 'k'), (.28, .22, 'b'), (.38, .32, 'n'), (.5, .47, 'k'), (.55, .52, 'b'), (.62, .6, 'n'), (.8, .8, 'k')])
def front(u, v, x, y): return 'bbbnkkbbnn'[min(9, int(u * 10))] if v > .12 else 'n'
def prof(u, v, x, y): return pick('nbbn', u)
P = dict(amp=2.4, leg=('n', 'k', 'w', 'k'),
    capeF={2: [(-10, -7, 6), (-5, -10, 9), (1, -12, 11)], 3: [(-11, -8, 7), (-6, -10, 9), (0, -15, 11), (4, -24, 11)]},
    capeS={1: [(-10, -5, -2), (-6, -7, -2), (-3, -8, -3)], 2: [(-10, -6, -1), (-5, -10, -2), (1, -15, -2)], 3: [(-11, -6, -1), (-6, -10, -1), (0, -17, -1), (4, -25, -2)]},
    capeB={1: [(-11, -5, 4), (-7, -7, 6), (-2, -8, 7)], 2: [(-11, -6, 5), (-6, -10, 9), (1, -12, 11)], 3: [(-11, -7, 6), (-6, -10, 9), (0, -12, 14), (5, -12, 24)]},
    foldF=C, foldS=S, foldB=B, hem={1: 'b', 2: 'by', 3: 'yyn'},
    cutF={2: ((-12, 0, 3), (0, 12, 3)), 3: ((-25, -14, 2), (-14, -3, 2), (-3, 12, 3))}, cutS={1: ((-8, -2, 1),), 2: ((-15, -8, 2), (-8, -1, 2)), 3: ((-26, -15, 3), (-15, -6, 2), (-6, 0, 2))},
    cutB={1: ((-8, 0, 2), (0, 8, 2)), 2: ((-12, 0, 4), (0, 12, 4)), 3: ((-13, 1, 3), (1, 13, 2), (13, 25, 2))},
    coatF={1: ([(-10, -5, 4), (-6, -5, 4), (-3, -6, 5)], front), 2: ([(-10, -5, 4), (-6, -5, 4), (-1, -7, 6)], front), 3: ([(-10, -5, 4), (-6, -5, 4), (0, -8, 7)], front)},
    coatS={1: ([(-10, -4, 1), (-6, -4, 1), (-3, -5, 2)], prof), 2: ([(-10, -4, 1), (-6, -4, 1), (-1, -5, 3)], prof), 3: ([(-10, -4, 1), (-6, -4, 1), (0, -6, 4)], prof)})
def gaze(fr, t, lv):                                  # how far the eyes are off, and how: away | fly | home
    if fr.act == 'walk':
        vx, vy = SPEED[fr.dir]
        if lv == 3 and fr.dir == 'down': vx, vy = 4.6, .5          # coming towards you it swings out beside his head, never over the crown
        if lv == 1: a = (.4, .55, .7, .8, .5, .2)[t % 6]; return (-round(vx * a), -round(vy * a)), 'near', 0
        a, far = t % 12, lv + 1
        if a <= far: return (-round(vx * a), -round(vy * a)), 'away' if a else 'home', 0
        if a <= far + 2: k = (.62, .22)[a - far - 1]; return (-round(vx * far * k), -round(vy * far * k)), 'fly', k
        return (0, 0), 'home', 0
    if lv == 3:                                       # he turns his head away; the face is slow, stays looking at you, and has to fly after him
        s_ = 1 if fr.dir == 'right' else -1
        if t < 4 or t >= 17: return (0, 0), 'home', 0
        if t < 14: return (s_ * (4, 8, 11, 12)[min(3, t - 4)], (0, 0, 0, 0, 1, 1, 1, 0, 0, 0)[t - 4]), 'away', 0
        k = (.8, .5, .2)[t - 14]; return (round(s_ * 12 * k), 0), 'fly', k
    fx, fy = {1: (11, 0), 2: (14, -1), 3: (12, 0)}[lv]
    if t < 9 or t >= 21: b = (0, 0, 1, 1, 1, 1, 0, 0, 0)[t] if t < 9 else 0; return (fx, fy + b), 'near' if lv == 1 else 'away', 0
    if t < 11: k = (.7, .25)[t - 9]; return (round(fx * k), round(fy * k)), 'near' if lv == 1 else 'fly', k
    if t < 18: return (0, 0), 'home', 0
    k = (.12, .5, .85)[t - 18]; return (round(fx * k), round(fy * k)), 'near' if lv == 1 else 'away', 0
@functools.lru_cache(maxsize=None)
def visage():                                         # his own face as it is, cut out under the crown: fringe, brows, eyes, chin
    fr = at('idle', 'down', 0); q = {p: c for p, c in headpx(fr).items() if p[1] >= -16 and c != 'k' or p in ((-2, -12), (1, -12))}
    return {**{p: ('W' if p[0] in (-3, 2) else 'o') if p in ((-3, -13), (2, -13)) else c for p, c in q.items()}}
BAND = '.ww..ww. owwoowwo oWWooWWo oWkookWo .oo..oo.'
def pieces(lv, how, blink):                           # the eyes by themselves: they always look at you, wide open
    if lv == 1: return rows(-4, -14, '.uu..uu. oWWooWWo oWkookWo .oo..oo.')
    if lv == 2: return rows(-4, -15, BAND.replace('oWWooWWo oWk', 'oooooooo okk').replace('okkookWo', 'okkookko') if blink else BAND)
    return visage() | ({(x, y): 'u' if y > -13 else 'o' for x in (-3, -2, 1, 2) for y in (-13, -12)} if blink else {})
def streaks(fr, off, lv):                             # they fly: each eye a thin line with a bright head
    dx, dy = off; o = {}
    for x in (-3, 2):
        n = 8 if lv == 3 else 5; m = math.hypot(dx, dy) or 1
        for i in range(n):
            q = (round(x + dx + dx / m * i), round(-12 + dy + dy / m * i)); o.setdefault(q, 'WWWyyybb'[min(7, i * 8 // n)])
    return rim(o)
def tear(fr, t, lv, off):                             # one tear: it swells under the eye, falls, lies in the grass
    if lv == 1 or lv == 3 and fr.act == 'walk' and fr.dir == 'down': return {}
    if fr.act == 'idle' and lv == 3: return move(fall((t - 6) % N, 0, 11, -8, 2, ('y', 'y W', '.y Wy .y'), ('.y. yWy', 'y.y', '.y.'), 5), -1 if fr.dir == 'right' else -23, 0)
    if fr.act == 'idle': return fall(t, 0, 10 + (lv == 3), -9 + (lv == 3), 2, ('y', 'y W', '.y Wy .y'), ('.y. yWy', 'y.y', '.y.'), 5)
    a = t % 12 - 2
    if not 0 <= a < 8: return {}
    vx, vy = SPEED[fr.dir]; x, y = -round(vx * (a + 2)), -round(vy * (a + 2)); q = rows(-4 + x, min(1, -8 + 3 * a) + y, '.y Wy .y' if a < 3 else '.y. yWy' if a < 6 else 'y.y'); return q
def dress(fr, level, t):
    lv, d, b, walk = level, fr.dir, fr.bob, fr.act == 'walk'; side = d == 'right'
    if d == 'left': q = dress(at(fr.act, 'right', t), lv, t); return turnq(q)
    L = man(fr, t, lv, P); off, how, k = gaze(fr, t, lv); home = how == 'home'; blink = home and (t in ((14, 15) if lv < 3 else (20, 21)) if not walk else False)
    A = ('b', 'n', 'uw')
    empty = lv == 3 and not home; f2 = at('idle', 'down' if side else 'right', t) if lv == 3 and not walk and 4 <= t < 15 else fr      # his head, turned away
    hd = {}
    for p, c in headpx(f2).items():
        part = f2.part[p]; hd[p] = c if part == 'hair' or lv == 3 and home else ({'o': 'u', 'u': 'w', 'W': 'w'}.get(c, c) if not empty else 'k')
    hd |= eyes(f2, 'k', 'k')
    if home: hd |= eyes(fr, 'W', 'k') if not blink else eyes(fr, 'w', 'w')
    col = rows(-6, -11 + b, 'yy.......yb .yyy...yyb. ..yyyybb') if d == 'down' else rows(-5, -11 + b, 'yyyybb .yybb') if side else {}
    if d == 'down': col = {p: c for p, c in col.items() if p[1] >= -11 + b}
    btn = {(x, y + b): 's' for x, y in ((0, -7), (0, -5), (0, -3))} if d == 'down' else {}
    if d == 'up': body = stack(L['legs'], L['cape'], rows(-5, -12 + b, 'yyyyyyybbb .yyyybbb.'), hd)
    elif side: body = stack(L['cape'], L['legs'], L['coat'], arm(fr, 1, *A, y=-9 + b, n=5), col, hd)
    else: body = stack(L['cape'], L['legs'], L['coat'], btn, arm(fr, -1, *A, y=-9 + b), arm(fr, 1, 'n', 'n', 'uw', y=-9 + b), col, hd)
    body |= crown(CROWN[lv], f2, t, x0=-7 - (lv == 3) - (f2.dir == 'right'), k=0, wide=5)
    air = {}
    if not home:
        air = streaks(fr, off, lv) if how == 'fly' else move(rim(pieces(lv, how, not walk and t in ((5, 6) if lv < 3 else (9, 10)) and lv > 1)), *off)
    if home and d == 'up' and lv == 1: air = {}
    te = tear(fr, t, lv, off)
    return done(body, fr, front=air, glow=te if te and max(p[1] for p in te) < 1 and not walk else {}, ground=te if te and (walk or max(p[1] for p in te) >= 1) else {})
