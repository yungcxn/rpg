# set_e2.py: set_e mended (the user 2026-12-30: the catching arm "a bit too curved and long"): one short arm with one elbow, on every side, up and down again. the prodigy: a young duelist, the cape off one shoulder, the crown never quite straight
from parts_e import *
NAME = 'the prodigy, mended'
LINE = 'the gifted son, a duelist: white shirt, dark waistcoat, high boots, the cape off one shoulder and a crown that will not sit straight'
LEVELS = ('a red half cape to the knee, a plain gold band with three points, one side low',
          'the cape falls to the ground and swings out, gold braid over the chest, gold boot cuffs, five points with stones; a glint runs over them',
          'the cape is one wild sheet that never hangs still, cut to a swallow tail with a gold braid, threads of gold burn off it; the high crown slides and his hand catches it')
CROWN = {1: (-7, '''
......s......
s.....s.....s
ss...sso...so
sssssssssssou
uoybuoruoybuu'''), 2: (-7, '''
......W......
......s......
W..W.sso.W..W
s..s.sro.s..s
ssossssosossu
sssssssssssou
urwuuybuurwuu'''), 3: (-8, '''
.......W.......
......sso......
W..W..srs..W..W
so.s.sswoo.s.so
sssssssssssssou
uyboosrwsoybouu''')}
RED = {1: 'rrrwrrrrwrrww', 2: 'rrrwwrrrrwrrrwww', 3: 'rrrwwrrrwwrrrww'}
def crown(fr, lv, t, d):
    x0, g = CROWN[lv]; px = rows(x0, -18 - len(g.split()), g); slide = 0
    if fr.act == 'walk': slide = (0, 0, 0, 1, 1, 0)[(t - 1) % 6] * (lv > 1); lag = at('walk', fr.dir, t - 1).bob
    else: lag = fr.bob; slide = {1: 0, 2: int(t % 24 in (9, 10, 11, 12)), 3: (0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 2, 1, 0, -1, 0, 0, 0, 0, 0, 0, 0)[t % 24]}[lv]
    if lv > 1: px = glint(px, t, at0=14 if lv == 3 else 2)
    if d == 'down': px = move(bend(px, -.22 - .05 * max(0, slide)), -(slide > 1), slide)
    elif d == 'up': px = move(bend(px, .22 + .05 * max(0, slide)), slide > 1, slide)
    else: px = move(bend(px, -.2 if d == 'right' else -.12, 1, 4, 0), -(slide > 1), slide)
    return move(px, 0, lag), slide
def tones(lv):
    f = RED[lv]
    def tone(u, q, x, y): return 's' if lv == 2 and q > .93 and u < .6 else 'o' if lv == 2 and q > .93 else pick(f, u)
    return tone
def wing(pts, w0, w1, up=0, notch=.24):                # the wild cape in the wind: a broad sheet, its end cut to a swallow tail with a gold braid; up: the side the light falls on
    def tone(s, v):
        v = 1 - v if up else v; e = 1 - notch * (1 - abs(v - .55) / .55) - .06 * (v < .3)
        if s > e: return '.'
        if s > e - .1: return 's' if v < .7 else 'o'
        if s > e - .2: return 'w'
        return pick('orrrwrrrrwwrrrww', v)
    return ribbon(curve(*pts), lambda s: w0 + (w1 - w0) * s, tone)
def beat(fr, lv): return (2, .8) if lv == 3 else (4, .8) if fr.act == 'walk' else (2, .6)     # the big sheet of level 3 beats once in two strides
def cape_down(fr, lv, t):
    n, a = beat(fr, lv); w = lambda ph=0.: a * wave(t, n, ph)
    if lv < 3:
        x1, y1 = ((10, -1), (14, 0))[lv - 1]; s = w(-.1) * lv
        return sheet(-10, y1, lambda q: 0 - (lv > 1) * 3 * q, lambda q: 6 + (x1 - 6) * q ** .7 + s * q * q, tones(lv), lambda u: round(1.5 * u + .8 * w(u * .6)) if lv > 1 else round(2 * u))
    return wing([(1, -7), (6, -6), (10, -4 + w(.2)), (13, -4 + 1.3 * w(-.05)), (16, -5 + 1.8 * w(-.25))], 5, 9.5)
def cape_up(fr, lv, t):
    n, a = beat(fr, lv); w = lambda ph=0.: a * wave(t, n, ph)
    top = lambda u, y: y < -11 + 5 * u
    if lv < 3:
        y1 = (-1, 1)[lv - 1]; s = w(-.1) * lv; f = tones(lv); g = lambda u, q, x, y: '.' if y < -11 + round(4 * u) else 's' if lv > 1 and y == -11 + round(4 * u) else f(u, q, x, y)
        return sheet(-11, y1, lambda q: -5 - (2 + 4 * (lv - 1)) * q ** .8 - s * q * q, lambda q: 4 + (2.5 + lv) * q - s * .5 * q * q, g, lambda u: round((1 - u) * 1.4 + .8 * w(u * .7)))
    body = sheet(-11, -3, lambda q: -5 - 2 * q, lambda q: 4 + 2 * q, lambda u, q, x, y: '.' if y < -11 + round(4 * u) else 's' if y == -11 + round(4 * u) else pick(RED[3], u))
    return stack(move(wing([(-2, -6), (-5, -5), (-9, -4 + w(.2)), (-13, -4 + 1.3 * w(-.05)), (-15, -5 + 1.8 * w(-.25))], 6, 7.6, 1), 0, -fr.bob), body)
def cape_side(fr, lv, t, near):
    n, a = beat(fr, lv); w = lambda ph=0.: a * wave(t, n, ph); go = fr.act == 'walk'
    if lv < 3:
        x1, y1 = ((-10, -1), (-15, 0))[lv - 1]; x1 -= go * lv; s = w(-.1) * lv * .8
        return sheet(-10, y1, lambda q: -4.5 + (x1 + 4) * q ** 1.2 - s * q * q, lambda q: (0 if near else -1), tones(lv), lambda u: round((1 - u) * (1 + go) + .8 * w(u * .7)))
    return wing([(-1, -7), (-5, -6), (-9, -5 + w(.2)), (-13, -5 + 1.3 * w(-.05)), (-16, -5 + 1.8 * w(-.25))], 5, 9, 1)
def boots(fr, lv, d):
    q = steps(fr); c = 's' if lv > 1 else 'u'
    if d in ('down', 'up'):
        leg = lambda x, dy, m: move(rows(x, -4, f'bnn. {c}{c}{"o" if lv > 1 else "w"}. uuw. uww. uuw.') if not dy < 0 else rows(x, -4, f'bnn. {c}{c}{"o" if lv > 1 else "w"}. uuw. uww.'), 0, max(0, dy) if False else 0) | ({} if dy < 1 else rows(x, 1, 'uww'))
        a, b = leg(-4, q['l'], 0), leg(1, q['r'], 0); return stack(a, b)
    def leg(p, near):
        dx, dy = p; o = {}
        for y in range(-5, 1):
            x = round(-1 + dx * (y + 5) / 5); o |= {(x + j, y + dy): ('nnn', 'nnn', c * 2 + ('o' if lv > 1 else 'w'), 'uww', 'uww', 'uww')[y + 5][j] for j in range(3)}
            if y == 0: o[x + 3, y + dy] = 'w'
        return o if near else swap(o, 'uso', 'wuu')
    return stack(leg(q['far'], 0), leg(q['near'], 1))
def trunk(fr, lv, d):
    cord = lv > 1
    if d == 'down':
        o = rows(-7, -10, '''
..WWWooeyyy...
.WWWnoooeyWWy.
.WWynnooynyWWy
.WWynsnnnnyWWy
.WyyknsnnnkyWy
.oy.wsswww.yo.
.oo.nnnnnn.oo.''')
        if cord: o |= {p: c for p, c in zip([(-4, -9), (-3, -8), (-2, -7), (-1, -7), (0, -6), (1, -6), (2, -5)], 'sossoso')}
        return o
    if d == 'up': return rows(-7, -11, '''
...yWWWWyy...
..WWWWWWWWWy..
.WWWnnnnnWWWy.
.WWynnnnnnyWWy
.WyynnnnnnyyWy
.WyknnnnnnkyWy
.oy.wwwwww.yo.
.oo.nnnnnn.oo.''')
    return rows(-4, -10, '''
.WWWWWo.
WWynbWWo
yynnbsWW
.nnnbbs.
.nnnnbs.
.wwwwso.
.nnnnnn.''')
def arm(fr, lv, t, slide):                            # the near arm in profile: a full sleeve, the hand swings
    x = {0: 2, 1: 1, 2: -1, 3: -3, 4: -2, 5: 1}[fr.i] if fr.act == 'walk' else 0; x = -x
    p = curve((-1.5, -9), (-2 + x * .3, -7), (-1.5 + x * .8, -4)); return ribbon(p, lambda s: 2.8 - .9 * s, lambda s, v: 'oo'[v > .5] if s > .85 else 's' if s > .74 and lv > 1 else 'W' if v > .35 else 'y', 30)
CATCH = {'half': (-12, 'oo... oss.. WWWWW .yyWW'), 'low': (-15, 'oo... oo... ss... WWy.. WWWWW .yyWW'), 'mid': (-16, 'oo... oo... ss... WW... WWy.. WWWWW .yyWW'), 'high': (-17, 'oo... oo... ss... WW... WWy.. WWWW. .yWWW ..yyW')}
BACKARM = {'half': (-12, '.oo... .osWW. .WWWWW ..yyWW'), 'low': (-15, '.oo... .oo... .ss... .WWy.. .WWWWW ..yyWW'), 'mid': (-16, '.oo... .oo... .ss... .WWy.. .WWWW. ..WWWW ..yyWW'), 'high': (-17, '.oo... .oo... .ss... .WW... .WWy.. .WWWW. ..WWWW ...yWW')}
FARARM = {'half': (-12, 'oo.. oss. .yWW ..yy'), 'low': (-15, 'oo.. oo.. ss.. Wy.. WWy. .yyy'), 'mid': (-16, 'oo.. oo.. ss.. Wy.. Wy.. WWy. .yyy'), 'high': (-17, 'oo.. oo.. ss.. Wy.. Wy.. WWy. .WWy ..yy')}
POSE = {11: 'half', 12: 'low', 13: 'low', 14: 'mid', 15: 'high', 16: 'high', 17: 'half'}
def catching(d, t):                                   # his right hand: over the head from the front, the back and the right, beyond his face from the left
    y, g = {'down': CATCH, 'up': CATCH, 'right': BACKARM, 'left': FARARM}[d][POSE[t % 24]]
    return mirror(rows(-9, y, g)) if d == 'up' else rows({'down': -9, 'right': -8, 'left': -9}[d], y, g)
def sparks(fr, lv, t, d):                             # threads of gold that burn off the hem and go out
    o = {}
    if lv < 3: return o
    side = {'down': 1, 'up': -1, 'right': -1, 'left': 1}[d]
    for i in range(4):
        a = (t + i * 6) % 24; 
        if a > 9: continue
        dx, dy = drift(fr, a); x = side * (13 - 3 * (i % 3)) + round(side * a * .5) + dx * .4; y = -7 + 2 * (i % 2) - a * 1.1 + dy * .4
        s = ('sW so wu', 'Ws ou .w', 'so uw', 'su w.', 'u. .w')[a // 2]; o |= rows(round(x), round(y), s)
    return o
def dress(fr, level, t):
    d, lv = fr.dir, level; side = d in ('right', 'left'); b = fr.bob; head = headpx(fr); cr, slide = crown(fr, lv, t, d); up = lambda p: move(p, 0, b); catch = lv == 3 and fr.act == 'idle' and t % 24 in POSE
    if lv == 3: head = {p: ('u' if c == 'w' and p[1] < -14 + b and (p[0] + p[1] + t // 6) % 3 == 0 else 'o' if c == 'u' and p[1] < -14 + b else c) for p, c in head.items()}
    tk = trunk(fr, lv, d)
    if catch and not side: tk = {p: c for p, c in tk.items() if p[1] < -8 or (p[0] > -5 if d == 'down' else p[0] < 4)}
    bt = boots(fr, lv, d if not side else 'right')
    if d == 'down': ls = [cape_down(fr, lv, t), bt, up(tk)] + ([up(rows(2, -10, 'rrrr. rrrrr wrrrr wrrrr .wrrw .wwrw ..www' if lv == 1 else 'ssooo rrrrrr srrrrr .sooou' if lv == 3 else 'ssoo. rrrrr wrrrr .wrrrr ..wrww ...www'))])
    elif d == 'up': ls = [bt, up(tk), up(cape_up(fr, lv, t))]
    else:
        m = [up(tk)]
        if d == 'right': m = [cape_side(fr, lv, t, 0), bt] + m + ([] if catch else [up(arm(fr, lv, t, slide))])
        else: m = [bt] + m + [cape_side(fr, lv, t, 1)] if lv < 3 else [cape_side(fr, lv, t, 1), bt] + m + [up(rows(-4, -10, '.sssss ssrrrr srrwrr wrrrww .wrrw. ..ww..'))]
        if lv == 2: m.append(up(rows(-3, -10, 'sssoo ouuu.')))      # the braid over the near shoulder
        ls = m if d == 'right' else [mirror(q) for q in m]
    if catch and d == 'left': ls.insert(0, catching(d, t))
    body = stack(*ls); body.update(head); body.update(rim(cr))
    if catch: a = catching(d, t); body.update(rim(a) if d != 'left' else {p: c for p, c in a.items() if p[1] < -13 and p not in head})
    return Look(close(body), glow=sparks(fr, lv, t, d), ground=lawn(12, 3, t, seed=5) if lv == 3 else lawn(8, 2, t, seed=5, n=5) if lv == 2 else {})
