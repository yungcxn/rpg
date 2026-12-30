# set_L7.py: the kite cape: he flies his own cape on a gold cord; it climbs when he walks, sinks and lies down on his shoulders when he stands
from parts3_L7 import *
NAME = 'the kite cape'
LINE = 'He flies his own cape like a kite.'
LEVELS = ('The wind gets under his cape, lifts it and pulls him along by the neck.',
          'The cape lets go: it flies on a gold cord with a red tail, and lies down on his shoulders when he stands.',
          'A great kite with a gold crown on it and three tails; it pulls so hard that he takes long floating steps.')
CROWN = {1: ('''
......s.......
......so......
.s....so....s.
.so...so...so.
.so..ssoo..ou.
sWssssooooosou
ssssWsssooooou
.ooooooouuuuu.''', '''
.........s....
.........so...
.s.......so..s
.so......so..o
.so.....ssoo.o
sWsssssssoooso
ssssssWsssooou
.oooooooouuuu.''', '''
......s.......
......so......
.s....so....s.
.so...ou...ou.
.so..soou..ou.
ssssooooooouou
sssooooooooouu
.ooooooouuuuu.'''), 2: ('''
......Wy......
.....Wyyb.....
......yb......
.s....so....s.
.so...so...so.
.so...so...ou.
.so..ssoo..ou.
sWssssooooosou
ssrssWrrsoosru
.ooooooouuuuu.''', '''
.........Wy...
........Wyyb..
.........yb...
.s.......so..s
.so......so..o
.so......so..o
.so.....ssoo.o
sWsssssssoooso
ssrsssssWrrosu
.oooooooouuuu.''', '''
......Wy......
.....Wyyb.....
......yb......
.s....so....s.
.so...ou...ou.
.so...ou...ou.
.so..soou..ou.
ssssooooooouou
sssoooooooooou
.ooooooouuuuu.'''), 3: ('''
.......Wy.......
......Wyyb......
.....Wyyybb.....
.Wy...yybb...Wy.
Wyyb...yb...Wyyb
.yb....so....yb.
.so....so....ou.
.so...ssoo...ou.
.sso..ssoo..oou.
sWssssssooooosou
ssrrsWsyyssorrou
sssssssssooooouu
.oooooooouuuuuu.''', '''
..........Wy....
.........Wyyb...
........Wyyybb..
.Wy......yybb.W.
Wyyb......yb.Wyb
.yb.......so..yb
.so.......so..ou
.so......ssoo.ou
.sso.....ssoo.ou
sWssssssssooosou
ssrrssssWsyyosru
ssssssssssooooou
.oooooooouuuuuu.''', '''
.......Wy.......
......Wyyb......
.....Wyyybb.....
.Wy...yybb...Wy.
Wyyb...yb...Wyyb
.yb....so....yb.
.so....ou....ou.
.so...soou...ou.
.sso..soou..oou.
sssssooooooooouu
ssooossoossoooou
sssoooooooooouuu
.oooooooouuuuuu.''')}
def crowned(fr, lv, t, s):
    g = CROWN[lv][{'down': 0, 'right': 1, 'up': 2}[s]]; return glint(crown(fr, g, -7 if lv < 3 else -8), t, 'so', 18)
EMB = ('s..ss..s', 's.ssso.s', 'ssssssoo', 'sosrrsoo', '.soooou.')   # the crown on the great kite
def field(lv, q=0):                                    # the kite's cloth by its corners: u v 0,0 top 1,0 right 1,1 foot 0,1 left; q: how far it is in shade
    def tone(u, v):
        e = min(u, v, 1 - u, 1 - v); d = v - u; s = u + v
        if lv == 3:
            if e < .1: return 'W' if s < 1.25 else 'y'
            if abs(d) < .035 or abs(s - .84) < .035: return 'n'
            return 'y' if s < .84 and d > 0 else 'b' if d > 0 or s < .84 else 'n' if e < .2 else 'b'
        if s < .84: return 'W' if d > 0 else 'b' if e > .08 else 'y'
        return 'b' if d > 0 and e > .1 else 'n' if d > 0 else 'W' if e > .22 else 'y'
    return tone
def kite(lv, c, tilt, size, sag=(0, 0), squeeze=1.):   # a kite round c, its arm of size, tilt in turns (0 upright)
    a = tilt * 2 * pi; r = lambda x, y: (c[0] + (x * cos(a) - y * sin(a)) * squeeze, c[1] + x * sin(a) + y * cos(a))
    T, R, B, L = r(0, -size), r(size * .92, -size * .2), r(0, size * 1.12), r(-size * .92, -size * .2)
    px = patch(T, R, B, L, field(lv), sag)
    if lv == 3:
        x0, y0 = round(c[0] + sag[0] * .7) - 4, round(c[1] + sag[1] * .7) - 3
        em = rows(x0, y0, ' '.join(EMB)); ink_ = {p for p in rim(em) if p not in em}
        px |= {p: 'n' for p in ink_ if p in px} | {p: q for p, q in em.items() if p in px}
    return px, B
def tail(p, way, long, t, lane, fr, amp=2.2):          # a red ribbon with bows, from p along way; a wave runs down it
    n = int(long); wx, wy = way; h = math.hypot(wx, wy); wx, wy = wx / h, wy / h; o = {}
    k = 4 if fr.act == 'walk' else 1
    f = lambda s: (p[0] + wx * s * long - wy * amp * s ** .7 * sin(2 * pi * (k * t / N - s * 1.1 + lane * .3)), p[1] + wy * s * long + wx * amp * s ** .7 * sin(2 * pi * (k * t / N - s * 1.1 + lane * .3)))
    o |= ribbon(f, lambda s: 1.9 - .7 * s, lambda s, v: 'r' if v < .6 else 'w', n * 3)
    x, y = map(round, f(.97)); return o | rows(x - 2, y - 1, BOW[lane % 3])
BOW = ('WW.WW .WyW. Wy.yy', 'ss.ss .sos. so.oo', 'WW.WW .WyW. Wy.yy')
def cord(p, q, sagy=3): f = curve(p, ((p[0] + q[0]) / 2 + 1, (p[1] + q[1]) / 2 + sagy), q); return {tuple(map(round, f(i / 60))): 's' if i % 14 < 9 else 'o' for i in range(61)}
VEST = {1: '.oouuuuw. .ouuuuuw. .ouuuuuw. .wwwwwww. .ouuuuuw. .ouuuuww. .uuuuwww.',
        2: '.oouuuuw. .ouuuuuw. .ouuuuuw. .rrrrrww. .ouuuuuw. .ouuuuww. .uuuuwww.',
        3: '.oouuuuw. .ossssuw. .ouussuw. .rrssrww. .ouuuuuw. .ouuuuww. .osssoou.'}
ARMS = ('WWy WWy WWy yyb .oo', 'WWy WWy Wyy yyb oo.')
def dress(fr, level, t):
    lv, d, b = level, fr.dir, fr.bob; s = 'right' if d == 'left' else d; walk = fr.act == 'walk'
    lift = ((0, 1, 1, 0, 1, 1)[t % 6] if lv == 3 and walk else 0); tug = int(not walk and lv > 1 and 8 <= t <= 12); b -= tug; up = lambda p: move(p, 0, b - lift)
    bt = move(boots(fr, s, 'u', 'w', 'n'), 0, -lift); back, over = [], []
    if walk: back, over = flying(fr, lv, t, s, b - lift)
    else: back, over = lying(fr, lv, t, s)
    if s == 'down': man = [bt, up(front(fr, VEST[lv], *ARMS))]
    elif s == 'up': man = [bt, up(front(fr, VEST[lv], *ARMS))]
    else: man = [bt, up(side(fr, '.uuuu. ouuuuw ouuuuw ouuuuw wwwwww ouuuuw ouuuww', 'Wy'))]
    ls = [*back, *man, *over]
    if d == 'left': ls = [mirror(q) for q in ls]
    cr = crowned(fr, lv, t, s); cr = move(mirror(cr) if d == 'left' else cr, 0, b - lift)
    body = stack(*map(keep, ls)); body.update(move(headpx(fr), 0, -lift - tug)); body.update(rim(cr)); return Look(close(body), glow=loose(fr, lv, t, s, d))
def flying(fr, lv, t, s, b):                           # [behind him], [over him]
    sw, fl = wave(t, 1, .1), wave(t, 4, .3); size = (8, 9, 12.5)[lv - 1]
    if s == 'down': c, tilt, way = (16 + 2.4 * sw, (-20, -29, -28)[lv - 1] - 1.4 * wave(t, 2)), .05 + .035 * sw, (.55 - .3 * sw, 1)
    elif s == 'right': c, tilt, way = ((-14, -19, -19)[lv - 1] + 1.2 * sw, (-15, -25, -27)[lv - 1] - 2.2 * wave(t, 1, .35)), -.07 + .03 * sw, (-.5, 1)
    else: c, tilt, way = (3.5 * sw, (-1, 0, -2)[lv - 1] + 1.2 * wave(t, 2)), .05 * sw, (-.3 * sw, .7)
    if lv == 1:
        if s == 'down': px = patch((1, -10 + b), (6 + sw, -25 + fl), (22 + 1.5 * sw, -21 - 2 * sw), (13 + sw, -7 + fl), CAPE1, (2, -2))
        elif s == 'right': px = patch((-2, -10 + b), (-8, -21 + fl), (-24, -17 - 2 * sw + fl), (-13, -4 + fl), CAPE1, (-2, -1))
        else: px = patch((-.5, -14 + b), (11 + sw, -3 - fl), (3 * sw, 9 + .7 * fl), (-12 + sw, -3 + fl), field(1), (sw, 1))
        return ([], [px]) if s == 'up' else ([px], [])
    px, foot = kite(lv, c, tilt, size, (fl * .6, 1)); neck = {'down': (1, -10 + b), 'right': (-3, -10 + b), 'up': (0, -10 + b)}[s]
    at_ = c if s != 'up' else (c[0], c[1] - size + 1); long = (0, 13, (14, 17, 8)[('down', 'right', 'up').index(s)])[lv - 1]
    if s == 'up': long = (0, 9, 13)[lv - 1]; way = (.8 - .9 * sw, 1) if lv == 2 else (0, .7)
    tails = [tail((foot[0] + (i - 1) * 1.5 * (lv == 3), foot[1]), (way[0] + (i - 1) * (.55 if s != 'up' else 1.6) * (lv == 3), way[1] * (1 if s != 'up' or i == 1 else .8)), long - 2 * (i % 2), t - i, i, fr) for i in ((1,) if lv == 2 else (0, 2, 1))]
    cd = cord(neck, (at_[0], at_[1] + (size * .9 if s != 'up' else 0)), 3 if s != 'up' else 1)
    return ([], [*tails, px, cd]) if s == 'up' else ([*tails, px, cd], [])
def CAPE1(u, v): return field(1)(v, u)
def lying(fr, lv, t, s):                               # the kite asleep on his shoulders; once in the loop a gust gets under it, it sinks, a last corner turns over
    a = pulse(t, 2, 9, 11, 18) * (.6, .8, 1)[lv - 1]; w = (9, 11, 14)[lv - 1]; y1 = (-1, 0, 2)[lv - 1]; T = field(lv); f = life(t, 17, 5); n = (0, 1, 3)[lv - 1]
    if s == 'down':
        l = patch((0, -11), (-8, -10), mid((-w, y1), (-w - 2, y1 - 4), a), (-1, y1 - 1), lambda u, v: CLOTH(lv, u, v), (-1, 0))
        q = mid((w - 1, y1), (w + 8, -16), a); r = patch((0, -11), mid((7, -10), (8, -14), a), q, mid((1, y1 - 1), (8, -3), a), lambda u, v: CLOTH(lv, u, v, 1), (1 + 2 * a, -2 * a))
        tails = [tail((q[0] - 2, q[1] + 1), mid((1, (.1, .95, .45)[i] if lv > 2 else .3), ((-.25, .35, .05)[i], 1), a), (10, 9, 12)[i], t, i, fr, 1.1) for i in range(n)]
        return [*tails, l, r, *corner(f, q, 1)], ([rows(-6, -11, YOKE[lv])] if lv > 1 else [rows(-5, -11, YOKE[1])])
    if s == 'up':
        L, R, B = (-w + 1, -5 + (lv == 1)), mid((w - 1, -5 + (lv == 1)), (w + 5, -13), a), mid((0, y1 + 3), (6, y1 - 3), a)
        px = patch((-.5, -13), R, B, L, field(lv), (1.5 * a, 1))
        if lv == 3: px = emblem(px, (.6 * a, -5))
        return [], [*[tail((B[0], B[1] - 1), ((1, .35), (-1, .45), (.25, 1))[i] if lv > 2 else (1, .6), (15, 15, 9)[i], t, i, fr, 1.1) for i in range(n)], px, rows(-5, -12, YOKEUP[lv]), *corner(f, (R[0] - 1, R[1] + 2), 1)]
    back = (6, 9, 13)[lv - 1]; q = mid((-back, y1 + 1), (-back - 8, -11), a)
    px = patch((1, -11), mid((-4, -11), (-6, -13), a), q, mid((1, y1 - 2), (-2, y1 - 5), a), lambda u, v: CLOTH(lv, u, v, 2 * (lv < 3)), (-1 - a, -a))
    return [tail((q[0] + 2, q[1] + 1), mid((-1, (.0, .8, .35)[i] if lv > 2 else .15), ((.25, -.35, -.05)[i], 1), a), (9, 8, 11)[i], t, i, fr, 1.1) for i in range(n)], [px, *corner(f, q, -1)]
YOKE = {1: 'WWWWbbbbyb .WyyWbbbn. ...yWbn...', 2: 'WWWWWbbbbbyb WyyyyWbbbbnn .Wyyy.sobbn. ..Wy...bn..', 3: 'WWWWWsobbbyy WyyybWsbbbny Wyybbssoobny .Wybn.ob.ny. ..Wy....yy..'}
YOKEUP = {1: '.WWWWWbbb. ...WWbb...', 2: '.WWWWWbbbn .. ..'.split()[0], 3: '.ssssssoo.'}
FLAP = ('.WW WWr Wrr', 'WW. rWW rrW', '.W. rrW .WW', '.. rW WW', 'WW .W')
def corner(f, q, side):                                # the corner that turns over last, its red back shows
    if f is None: return []
    g = FLAP[f]; px = rows(0, 0, g); return [move(px if side > 0 else mirror(px), round(q[0]) - (2 if side > 0 else -2), round(q[1]) - 3)]
def emblem(px, c):
    em = rows(round(c[0]) - 5, round(c[1]) - 3, ' '.join(EMB)); return px | {p: 'n' for p in rim(em) if p in px} | {p: q for p, q in em.items() if p in px}
def CLOTH(lv, u, v, r=0):                              # one half of it hanging: a white hem, long folds from the shoulder
    if u > .86 or v > .88: return 'WyW'[r]
    k = u + .12 * math.sin(v * 3)
    if lv < 3 and r == 2: return 'W' if v > u * 1.1 + .1 else 'y' if v > u * 1.1 - .12 else 'b'
    if lv < 3: return ('y' if k < .4 else 'W') if not r else ('n' if k < .35 else 'b')
    return ('n' if k < .25 else 'y' if k < .45 or k > .7 else 'b') if not r else ('n' if k < .3 or .5 < k < .66 else 'b')
SEED = ('W.W .W. .u.', 'WyW .W. .u.', 'W.y .y. .w.', '.y. ..u')
BIT = ('WW.WW .WyW. Wy.yy', '.WW WWy yy.', 'W.W .y. y.y', '.Wy yy.', 'W. .y')
SMALL = ('.W. Wyb .b. .r. ..r', '..W .yb .b. r.. .r.', '.W. Wyb .b. .r. r..', '.y .b r.')
def loose(fr, lv, t, s, d):                            # what the pull tears loose: seeds off the grass, a bow off the tail, at the end small kites of its own
    o = {}; shapes = (SEED, BIT, SMALL)[lv - 1]; walk = fr.act == 'walk'; m = -1 if d == 'left' else 1
    for i, (b, x, y) in enumerate(((2, -14, -4), (13, -20, -10)) if walk else ((9, 19, (-8, -6, -3)[lv - 1]),)):
        a = life(t, b, 10)
        if a is None: continue
        if not walk: o |= at_rest(shapes, a, -x - 4 if s == 'right' else x, y, -.5 if s == 'right' else .5, m); continue
        if s == 'down': x, y = -x - 2, y - 2
        if s == 'up': x, y = -x if i else x - 2, y + 8
        dx, dy = SPEED[s]; x += -dx * .28 * a; y += -a * (1.3 if s != 'up' else -.2) - dy * .1 * a + sin(a * .8 + i)
        g = rows(0, 0, shapes[min(len(shapes) - 1, a * len(shapes) // 10)]); o |= move(g if m > 0 else mirror(g), round(x) if m > 0 or not walk else -round(x), round(y))
    return keep(rim(o))
def at_rest(shapes, a, x, y, way, m):
    g = rows(round(x + way * a), round(y - 1.1 * a + sin(a)), shapes[min(len(shapes) - 1, a * len(shapes) // 10)]); return mirror(g) if m < 0 else g
