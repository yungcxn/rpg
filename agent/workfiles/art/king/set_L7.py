# set_L7.py: the kite cape: he flies his own cape on a gold cord; it climbs when he walks, sinks and lies down on his shoulders when he stands
from parts3_L7 import *
NAME = 'the kite cape'
LINE = 'He flies his own cape like a kite.'
LEVELS = ('The wind gets under his cape, lifts it and pulls him along by the neck.',
          'The cape lets go: it flies on a gold cord with a red tail, and lies down on his shoulders when he stands.',
          'A great kite with three gold bars and a long tail; it pulls so hard that he floats a little at every step.')
CROWN = {1: ('''
......s.......
......so......
.s....so....s.
.so...so...so.
.so..ssoo..ou.
sWssssooooosou
ssssWsssooooou
.ooooooouuuuu.''', '''
.......s......
.......so.....
.s.....so...s.
.so....so...o.
.so...ssoo..ou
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
.......Wy.....
......Wyyb....
.......yb.....
.s.....so...s.
.so....so...o.
.so....so...o.
.so...ssoo..ou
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
........Wy......
.......Wyyb.....
......Wyyybb....
..W....yybb...W.
.Wyb....yb...Wyb
..so....so....o.
..so....so....o.
.sso...ssoo..oou
.sso...ssoo..oou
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
def field(lv, q=0):                                    # the kite's cloth by its corners: u v 0,0 top 1,0 right 1,1 foot 0,1 left; q: how far it is in shade
    def tone(u, v):
        e = min(u, v, 1 - u, 1 - v); d = v - u; s = u + v
        if lv == 3:                                    # a white seam, three slanted gold bars on blue
            if e < .1: return 'W' if s < 1.25 else 'y'
            z = (v - .17) / .75 * 3 + .1
            if .1 < z < 3 and z % 1 < .56: return 's' if u < .45 else 'o' if u < .75 else 'u'
            return 'y' if e < .17 and s < 1 else 'b' if d > -.45 else 'n'
        if s < .84: return 'W' if d > 0 else 'b' if e > .08 else 'y'
        return 'b' if d > 0 and e > .1 else 'n' if d > 0 else 'W' if e > .22 else 'y'
    return tone
def kite(lv, c, tilt, size, sag=(0, 0), squeeze=1.):   # a kite round c, its arm of size, tilt in turns (0 upright)
    a = tilt * 2 * pi; r = lambda x, y: (c[0] + (x * cos(a) - y * sin(a)) * squeeze, c[1] + x * sin(a) + y * cos(a))
    T, R, B, L = r(0, -size), r(size * .92, -size * .2), r(0, size * 1.12), r(-size * .92, -size * .2)
    px = patch(T, R, B, L, field(lv), sag)
    return px, (L, B, R)
def tail(p, way, long, t, lane, fr, amp=2.2, w=3.2):   # a red ribbon from p along way, a wave runs down it, it narrows to a point and shows its dark back where it turns
    n = int(long); wx, wy = way; h = math.hypot(wx, wy); wx, wy = wx / h, wy / h; k = 4 if fr.act == 'walk' else 1; z = lambda s: 2 * pi * (k * t / N - s * max(.5, long / 19) + lane * .3)
    f = lambda s: (p[0] + wx * s * long - wy * amp * min(1, 2 * s) * sin(z(s)), p[1] + wy * s * long + wx * amp * min(1, 2 * s) * sin(z(s)))
    return ribbon(f, lambda s: w * (1 - .8 * s ** 1.5), lambda s, v: ('r' if v < .62 else 'w') if cos(z(s)) > -.45 else 'w' if v < .7 else 'r', n * 5)
def trail(pts, t, w=2.2):                              # the ribbon at rest: it lies on the grass in one soft wave that creeps through it, its dark back shows where it turns, its end is forked
    long = sum(math.dist(p, q) for p, q in zip(pts, pts[1:])); f = curve(*pts); n = int(long * 5); z = lambda q: 2 * pi * (q * long / 13 - t / N)
    def p(q): (x0, y0), (x1, y1) = f(max(0, q - .03)), f(min(1, q + .03)); h = math.hypot(x1 - x0, y1 - y0) or 1; a = 1.5 * min(1, 3 * q) * sin(z(q)); x, y = f(q); return x - (y1 - y0) / h * a, y + (x1 - x0) / h * a
    return ribbon(p, lambda q: w + 1.8 * max(0, q - .75) * 4, lambda q, v: '.' if q > 1 - 4 / long and abs(v - .5) < .3 * (q - 1 + 4 / long) * long / 4 + .06 else 'r' if cos(z(q)) > -.7 else 'w', n)
def cord(p, q, sagy=3): f = curve(p, ((p[0] + q[0]) / 2 + 1, (p[1] + q[1]) / 2 + sagy), q); return {tuple(map(round, f(i / 60))): 's' if i % 14 < 9 else 'o' for i in range(61)}
VEST = {1: '.oouuuuw. .ouuuuuw. .ouuuuuw. .wwwwwww. .ouuuuuw. .ouuuuww. .uuuuwww.',
        2: '.oouuuuw. .ouuuuuw. .ouuuuuw. .rrrrrww. .ouuuuuw. .ouuuuww. .uuuuwww.',
        3: '.oouuuuw. .osssooy. .ouuuuuw. .osssoou. .ouuuuuw. .osssoou. .uuuuwww.'}
ARMS = ('WWy WWy WWy yyb .oo', 'WWy WWy Wyy yyb oo.')
def dress(fr, level, t):
    lv, d, b = level, fr.dir, fr.bob; s = 'right' if d == 'left' else d; walk = fr.act == 'walk'
    lift = ((0, 1, 2, 3, 2, 1)[t % 6] if lv == 3 and walk else 0); tug = int(not walk and lv > 1 and 8 <= t <= 12); b -= tug; up = lambda p: move(p, 0, b - lift)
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
    sw, fl = wave(t, 1, .1), wave(t, 4, .3); size = (8, 9.5, 12)[lv - 1]
    if s == 'down': c, tilt, way = (16 + 2.4 * sw, (-20, -29, -28)[lv - 1] - 1.4 * wave(t, 2)), .05 + .035 * sw, (.55 - .3 * sw, 1)
    elif s == 'right': c, tilt, way = ((-14, -19, -18)[lv - 1] + 1.2 * sw, (-15, -25, -27)[lv - 1] - 2.2 * wave(t, 1, .35)), -.07 + .03 * sw, (-.5, 1)
    else: c, tilt, way = (3.5 * sw, (-1, 0, -4)[lv - 1] + 1.2 * wave(t, 2)), .05 * sw, (-.3 * sw, .7)
    if lv == 1:
        px = blown(fr, t, s, b, sw)
        return ([], [px]) if s == 'up' else ([px], [])
    px, foot = kite(lv, c, tilt, size, (fl * .6, 1)); neck = {'down': (1, -10 + b), 'right': (-3, -10 + b), 'up': (0, -10 + b)}[s]
    at_ = c if s != 'up' else (c[0], c[1] - size + 1); long = (0, 13, (14, 17, 8)[('down', 'right', 'up').index(s)])[lv - 1]
    if s == 'up': long = (0, 12, 13)[lv - 1]; way = (.1 - .3 * sw, 1)
    tails = [tail(foot[1], way, long, t, 0, fr, 2.6 if lv == 3 else 2., 3.8 if lv == 3 else 3.)]
    cd = cord(neck, (at_[0], at_[1] + (size * .9 if s != 'up' else 0)), 3 if s != 'up' else 1)
    return ([], [*tails, px, cd]) if s == 'up' else ([*tails, px, cd], [])
def blown(fr, t, s, b, sw):                            # level 1: the cape stands out in the wind from his shoulders, waves run down it, its end flaps
    P = {'down': [(3, -9 + b), (10, -13 + b), (17, -15 - sw), (29, -15 - 2 * sw)], 'right': [(-2, -8 + b), (-9, -11 + b), (-16, -12 - sw), (-29, -12 - 2 * sw)], 'up': [(0, -11 + b), (sw, -4), (2 * sw, 3), (3 * sw, 12)]}[s]
    f = curve(*P); z = lambda q: 2 * pi * (4 * t / N - q * 1.1); up = s == 'up'
    def p(q): x, y = f(q); h = 2.2 * q * sin(z(q)); return (x + h * .6, y) if up else (x, y + h)
    def tone(q, v):
        end = (.97 - .10 * v if not up else .97 - .5 * abs(v - .5) ** 1.6) + .035 * cos(v * 11 + 2 * pi * 4 * t / N); k = v + .1 * sin(z(q))
        if q > end: return '.'
        if q > end - .11: return 'W' if v < .6 else 'y'
        return 'W' if k < .16 else 'y' if k < .36 else 'b' if k < .5 else 'n' if k < .56 else 'y' if k < .72 else 'b' if k < .88 else 'n'
    return ribbon(p, lambda q: (7 + 11 * q ** .8) if up else (4 + 11 * q ** .7), (lambda q, v: tone(q, v)) if s != 'right' else (lambda q, v: tone(q, 1 - v)), 120)
def lying(fr, lv, t, s):                               # the kite asleep on his shoulders; once in the loop a gust gets under it, it sinks, a last corner turns over
    a = pulse(t, 2, 9, 11, 18) * (.6, .8, 1)[lv - 1]; w = (9, 11, 14)[lv - 1]; y1 = (-1, 0, 2)[lv - 1]; T = field(lv); f = life(t, 17, 5); n = (0, 1, 3)[lv - 1]
    if s == 'down':
        l = patch((0, -11), (-8, -10), mid((-w, y1), (-w - 2, y1 - 4), a), (-1, y1 - 1), lambda u, v: CLOTH(lv, u, v), (-1, 0))
        q = mid((w - 1, y1), (w + 7, -7), a); r = patch((0, -11), mid((7, -10), (9, -11), a), q, mid((1, y1 - 1), (7, -1), a), lambda u, v: CLOTH(lv, u, v, 1), (1 + 3 * a, -2.5 * a))
        x, y = q[0] - 2, q[1]; tails = [] if lv == 1 else [trail([(x, y)] + [(w - 3 + dx, y1 + dy) for dx, dy in (((7, 4), (13, 3), (17, 7)) if lv == 2 else ((8, 5), (16, 5), (19, 10), (12, 13), (3, 13)))], t)]
        return [*tails, l, r, *corner(f, q, 1)], ([rows(-6, -11, YOKE[lv])] if lv > 1 else [rows(-5, -11, YOKE[1])])
    if s == 'up':
        w = (9, 11, 12)[lv - 1]; R, L, B = (w - 1, -5), mid((-w + 1, -5), (-w - 5, -10), a), mid((0, y1 + 4), (-5, y1 - 1), a)
        px = patch((-.5, -13), R, B, L, field(lv), (-1.5 * a, 1))
        x, y = B[0], B[1] - 1; tails = [] if lv == 1 else [trail([(x, y)] + [(dx, y1 + 3 + dy) for dx, dy in (((-6, 5), (-12, 4), (-17, 7)) if lv == 2 else ((-8, 3), (-16, 4), (-22, 8), (-17, 12), (-8, 12)))], t)]
        return [], [*tails[::-1], px, rows(-5, -12, YOKEUP[lv]), *corner(f, (L[0] + 1, L[1] + 2), -1)]
    back = (6, 9, 13)[lv - 1]; q = mid((-back, y1 + 1), (-back - 6, -8), a)
    px = patch((1, -11), mid((-4, -11), (-6, -13), a), q, mid((1, y1 - 2), (-2, y1 - 5), a), lambda u, v: CLOTH(lv, u, v, 2 * (lv < 3)), (-1 - a, -a))
    x, y = q[0] + 2, q[1]; tails = [] if lv == 1 else [trail([(x, y)] + [(2 - back + dx, y1 + 1 + dy) for dx, dy in (((-6, 4), (-11, 3), (-15, 7)) if lv == 2 else ((-7, 4), (-13, 5), (-16, 10), (-10, 13), (-2, 13)))], t)]
    return tails, [px, *corner(f, q, -1)]
YOKE = {1: 'WWWWbbbbyb .WyyWbbbn. ...yWbn...', 2: 'WWWWWbbbbbyb WyyyyWbbbbnn .Wyyy.sobbn. ..Wy...bn..', 3: 'WWWWWsobbbyy WyyybWsbbbny Wyybbssoobny .Wybn.ob.ny. ..Wy....yy..'}
YOKEUP = {1: '.WWWWWbbb. ...WWbb...', 2: '.WWWWWbbbn .. ..'.split()[0], 3: '.ssssssoo.'}
FLAP = ('.WW WWr Wrr', 'WW. rWW rrW', '.W. rrW .WW', '.. rW WW', 'WW .W')
def corner(f, q, side):                                # the corner that turns over last, its red back shows
    if f is None: return []
    g = FLAP[f]; px = rows(0, 0, g); return [move(px if side > 0 else mirror(px), round(q[0]) - (2 if side > 0 else -2), round(q[1]) - 3)]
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
