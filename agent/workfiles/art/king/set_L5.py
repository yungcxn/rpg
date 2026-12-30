# set_L5.py: the riders on the hem: gold horsemen on the border of his cape; he walks, they gallop, he stands, they rear and breathe
from parts3_L4 import *
NAME = 'the riders on the hem'
FLOATS = True
LINE = 'When he walks, the gold horsemen on his cape gallop.'
LEVELS = ('One gold rider on a half cape.', 'The cape goes all round him, and three riders hunt a stag along its hem.', 'A long train, and the stag leaps off the cloth with a rider after it, over the grass and back in.')
HEAD = {1: '......s s....ss ss....s .s.ss.s .ssWsss sssssss bssbssb .uuuuuu', 2: '......W .....ss s....ss ss....s sW.ss.s .ssWsss sssssss rssbssr .uuuuuu',
        3: '.......W ......Ws s.....ss ss.....s sWs.ss.s .ss.sW.s ..sssssW .sWssWss .rssbssr ..uuuuuu'}
B = 12                                                 # the border: a gold line, 10 rows of navy, a gold line
SHAPE = {('down', 1): (-10, 21, 5), ('down', 2): (-22, 21, 6), ('down', 3): (-25, 24, 10), ('up', 1): (-11, 16, 5), ('up', 2): (-21, 20, 7), ('up', 3): (-25, 24, 14), ('right', 1): (-20, 0, 3), ('right', 2): (-29, 0, 5), ('right', 3): (-33, 0, 9)}   # x0, x1, the row of the hem
CUTS = {'up': ((-20, 2), (-2, 3), (16, 2)), 'down': ((-19, 1), (-4, 1), (9, 2))}   # where the hem of the long train is cut, how deep: one px each side runs with it
def cut(s, x): return max((n if x == a else n // 2 if abs(x - a) == 1 else 0) for a, n in CUTS[s])
def hem(fr, lv, t, s):                                 # the columns, the row of the hem there, the row the cloth begins at
    x0, x1, y1 = SHAPE[s, lv]; walk = fr.act == 'walk'; sw = round((1.3 if walk else .7) * wave(t, 4 if walk else 1, -.2)); xs = range(x0 + sw * (s != 'down' or lv < 3), x1 + 1 + sw * (s != 'right')); lo, hi = xs[0], xs[-1]
    def low(x):
        if s == 'right': k = (-3 - x) / (-3 - lo); return round(1 + (y1 - 1) * ease(k * 2) - (2 if lv < 3 else 3) * max(0, k * 4 - 3) ** 2)
        if s == 'down' and lv == 3 and not walk: return round(-1 + 11 * math.sqrt(max(0, 1 - (abs(x + .5) / (hi + .5)) ** 2.2)) - cut(s, x))   # a round train: he stands on it; walking it opens before his feet
        if s == 'up' and lv == 3: u = (x - lo) / (hi - lo); return round(y1 - 5 * abs(2 * u - 1) ** 2.4 - cut(s, x - lo + x0))
        if s == 'down': k = min(1, max(0, abs(x + .5) - 5) / 6); e = max(0, abs(x + .5) - 17) / (4 + (lv == 3)) if x > 0 or lv > 1 else 0; return round(2 + (y1 - 2 - 4 * (lv == 3)) * ease(k) - (2 + (lv == 3)) * e * (x > 0 or lv > 1))
        u = abs(2 * (x - lo) / (hi - lo) - 1); return round(y1 - (3 if lv < 3 else 4) * max(0, u - .55) / .45 - (lv > 1) * (1 - ease(u * 3)))
    def top(x):
        if s == 'right': k = max(0, (-4 - x) / (-4 - lo)); return round(-10 + (low(lo) - 1 + 10) * k ** (2, 1.9, 1.6)[lv - 1])
        if s == 'up': w = hi if x > 0 else -lo; k = max(0, abs(x + .5) - 5) / (w - 5); return round(-11 + (y1 - 5 + 11) * k ** (1.3 if lv < 3 else .8))
        if lv == 3 and s == 'down': return round(-10 + 9 * (max(0, abs(x + .5) - 6) / (hi - 5.5)) ** .8)
        w = hi if x > 0 else -lo; k = max(0, abs(x + .5) - 5) / max(5, w - 5); return round(-11 + (y1 + 9) * k ** 1.9)
    return xs, low, top
def fold(x, y):                                        # three deep folds from the collar to the cuts of the hem, shade beside each
    q = (y + 11) / 25; k = (6 + 19 * q ** 1.25) / 25; d = [x - X * k for X in (-19.5, -1.5, 16.5)]
    return 'k' if q > .3 and any(-.5 <= a < .5 for a in d) else 'w' if any(-.6 <= a < 1 + 1.6 * q for a in d) or x > 21 * k else 'r'
def cape(fr, lv, t, s):                                # the cloth, and the cells of the border the riders live in
    xs, low, top = hem(fr, lv, t, s); x0_ = SHAPE[s, lv][0]; o, band = {}, set(); lo, hi = xs[0], xs[-1]; y9 = SHAPE[s, lv][2]
    for x in xs:
        u = (x - lo) / (hi - lo); y1, y0 = low(x), top(x)
        for y in range(y0, y1 + 1):
            k = y1 - y
            if k == 0: c = 's' if u < .7 else 'o'
            elif k == B - 1: c = 's' if u < .5 else 'o'
            elif k < B - 1: c = 'n'; band.add((x, y))
            elif s == 'up' and lv == 3: c = fold(x - (hi + lo + 1) / 2, y)
            else: w = 6 + (hi - 6) * (y + 11) / (y9 + 11); c = pick('rrwrrrrwrrrrwrww', .5 + x / 2 / w) if s == 'up' else 'w' if (x + (y + 10) // 2) % 6 == 0 else 'r'
            o[x, y] = c
    if lv == 3 and (s == 'up' or s == 'down' and fr.act == 'idle'):
        for a, n in CUTS[s]: x = a + lo - x0_; o |= {(x + (0 if s == 'up' or j < 3 else 1 if a < 0 else -1), low(x) - j): 'k' for j in range(3 + n)}      # each cut runs up into the border as a fold
    for x, y in band:                                  # the light on its outer edge, the shade on the other
        if u and (x, y - 1) not in o and x < 0: o[x, y] = 'b'
    return o, band, low
GRAZE = '.W......W.W.. .oooooo.WWW.W .ooooooo..WWW .oooooooooo.. .oo.u.ouoooo. .o..u..ou.ooo .o..u..ou..oo .o..u..ou....'
def startled(t):                                       # the stag standing: it grazes, hears the horse rear, leaps once on the spot, looks -> its picture, how high it is
    if t < 5 or t > 20: return GRAZE, 0
    if t in (6, 12): return STAG[1], 0
    return (STAG[0], (2, 3, 3, 2, 1)[t - 7]) if 6 < t < 12 else (STAGSTAND, 0)
def ride(fr, lv, t, s):                                # who is on the cloth now: (grid, x)
    walk = fr.act == 'walk'; g = lambda k: GALLOP[(t + k) % 4]; rear = STAND[t % 8 // 4] if not 6 <= t < 17 else REAR[0 if t in (6, 7, 16) else t // 2 % 2] ; st = lambda k: STAND[(t + k) % 24 > 17]
    if lv == 1:
        x = {'down': 12, 'up': 2, 'right': -10}[s]; return [(g(0), x + round(1.4 * wave(t, 2)))] if walk else [(rear, x)]
    long = {'down': 72, 'up': 76, 'right': 72}[s]; x0 = {'down': -13, 'up': -11, 'right': -20}[s]; gap = long // 4; kinds = (0, 1, 0, 0)
    if not walk: at_ = {'down': (-12, 12), 'up': (-10, 9), 'right': (-21, -9)}[s] if lv == 2 or s != 'down' else (-13, 14); at_ = (-11, 8) if lv == 3 and s == 'up' else at_; at_ = (-24, -9) if lv == 3 and s == 'right' else at_; return [(rear, -16)] if s == 'right' and lv == 2 else [(rear, at_[0]), (st(4) if s == 'right' else None, at_[1])]
    if lv == 3: w, c = {'down': (66, 39), 'up': (58, 29), 'right': (50, 42)}[s]; return [(g(k), (k * w // 2 + round(t * w / N)) % w - c) for k in (0, 1)]
    return [(STAG[(t + k) // 2 % 2] if kinds[k] else g(k), (x0 + k * gap + round(t * long / N) + long // 2) % long - long // 2) for k in range(4)]
OUT_ = {'down': ((13, 5), (22, 8), (25, 13), (17, 18), (3, 18), (-12, 18), (-25, 16)), 'up': ((14, 10), (22, 10), (24, 15), (16, 18), (2, 18), (-13, 18), (-25, 15)), 'right': ((-2, 7), (9, 8), (18, 9), (23, 13), (17, 17), (2, 18), (-12, 17), (-25, 14))}
def path(s, v): return curve(*OUT_[s])(v)
def runners(fr, t, s):                                 # level 3: the stag leaps off the cloth and a rider after it: behind him, before him, the gold thread they draw
    back, fore, line = {}, {}, {}
    if fr.act == 'idle': return back, fore, line
    for i, late in ((1, 6), (0, 0)):
        v = ((t - late) % N) / 19
        if v > 1: continue
        x, y = path(s, v); x1, _ = path(s, min(1, v + .02)); x2, _ = path(s, max(0, v - .02)); g = GALLOP[t % 4] if i else STAG[t // 2 % 2]; px = horse(g)
        if x1 < x2: px = mirror(px)
        o = rim(move(px, round(x), round(y))); (back if s == 'up' and y < 2 else fore).update(o)
        for j in range(60):
            q = v - .03 - j * .004
            if q > 0: a, b = path(s, q); line.setdefault((round(a), round(b)), 's' if j < 22 else 'o' if j < 42 else 'u')
    return back, fore, line
DUST = ('.ss sso .o.', '.s. sso o..', 's.. .o. o..', 's. .o')
def dust(fr, lv, t, s):                                # gold dust off the hooves: behind him as they gallop, under the one that rears as he comes down
    o = {}
    if fr.act == 'idle':
        a = t - 17; x = {'down': (18, -7, -13)[lv - 1], 'up': (8, -4, -11)[lv - 1], 'right': (-3, -14, -14)[lv - 1]}[s]; y = SHAPE[s, lv][2] + (-1 if lv == 3 and s != 'right' else 1)
        return keep(move(rows(-1, -1, DUST[a // 2]), x + a // 2, y - (0, 1, 2, 2, 1, 1, 0)[a])) if 0 <= a < 7 else o
    x0, x1, y1 = SHAPE[s, lv]
    for i in range(lv):
        a = (t - 5 * i) % 12; x = (x0 + 5 + 9 * i) if s != 'up' else (x0 + 6, x1 - 6, 0)[i]
        if a < 8: dx, dy = drift(fr, a); o |= move(rows(-1, -1, DUST[a // 2]), x + round(dx * .5), y1 + 1 + round(dy * (.2 if lv == 3 and s == 'down' else .5)) - round(3 * sin(pi * a / 8)))
    return keep(o)
def dress(fr, lv, t):
    d, b = fr.dir, fr.bob; s = 'right' if d == 'left' else d; up = lambda p: move(p, 0, b)
    c, band, low = cape(fr, lv, t, s)
    stag, high = startled(t)
    for g, x in ride(fr, lv, t, s): c.update({p: q for p, q in move(horse(g) if g else mirror(horse(stag)), x, low(x) - 1 - (0 if g else high)).items() if p in c and p[1] < low(p[0])})   # standing the stag has turned round to them
    far, near, line = runners(fr, t, s) if lv == 3 else ({}, {}, {}); bt = boots(fr, s, 'u', 'w', 'W')
    collar = rows(-7, -10, '.sssssssssssso ssooooooooooou') if s != 'right' else rows(-6, -10, '.ssssss ssooooo')
    if s == 'down': ls = [c, bt, up(front(fr, '.WWWWWWy. .WWWWWWyy. .WWsWWsyy. .WWWWWWyy. .WWsWWsyy. .WWWWWWyy. .ssssooo. .WWWWyyy.', 'Wy Wy Wy ss oo', 'yb yb yb oo ou')), up({p: q for p, q in collar.items() if not -4 < p[0] < 3})]
    elif s == 'up': ls = [bt, c, up(collar)]
    else: ls = [c, bt, up(side(fr, '.WWWy. WWWWWy WWWWWy WWWWyy WWWWyy WWWWyy ssssoo WWWWyy', 'Wy', cuff='s')), up(collar)]
    cr = up(gleam(bend(sym(HEAD[lv], -17), 0, 1, 4), t, 1)); g = {**line, **dust(fr, lv, t, s)}
    if d == 'left': ls = turned(ls); far, near, g = mirror(far), mirror(near), mirror(g)
    body = stack(*map(keep, ls)); body.update(headpx(fr)); body.update(rim(cr)); body = close({**keep(far), **body}); return Look(body, glow={**{p: c for p, c in g.items() if p not in body}, **keep(near)}, ground=lit(fr, t) if lv == 3 else {})
