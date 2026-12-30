# set_DK_m.py: the night cape: the cloth is a hole into the sky; the sky keeps to the screen, only the cloth moves
from parts2_m import *
NAME = 'the night cape'
LINE = 'His cape is a window into the night sky: he moves and the cloth swings, but the stars in it stand still.'
LEVELS = ('the cape shows a night sky with a few stars', 'a longer cape with a purple and pink star cloud in it, his tunic is sky too, the crown gets star tips',
    'a big moon slides through the cape, stars fall through it and land behind him as sparks')
FLOATS = True
S = 24                                                            # the sky's tile: it drifts a tile in 24 steps while he walks
STARS = ((3, 2, 2), (15, 5, 1), (9, 9, 0), (20, 11, 2), (5, 14, 1), (13, 16, 2), (22, 19, 0), (8, 20, 1), (17, 21, 1), (1, 8, 0), (11, 1, 0), (18, 14, 0), (11, 13, 0), (2, 17, 0), (19, 6, 1), (14, 12, 0), (6, 6, 0), (23, 23, 0), (10, 17, 1), (3, 16, 1), (20, 15, 0), (6, 22, 0), (0, 21, 1))
def cloud(x, y, level_=2):                                                 # the star cloud: one long bank across the tile, torn at the edges
    d = abs(((x + y * 1.0 + 2.2 * math.sin(2 * math.pi * y / S) + (6 if level_ < 3 else 15)) % S) - 12); w = 4.2 + 1.6 * math.sin(2 * math.pi * (x - y) / S * 2) + .8 * math.sin(2 * math.pi * x / S * 5)
    return w - d
def sky(level, t, d, walk):                                      # a function of the screen's px
    dx, dy = rings(d) if walk else (0, 0); ox, oy = dx * t, dy * t; star = {}
    for i, (x, y, big) in enumerate(STARS):
        if level > 1 and 11 < i < 19: continue
        on = (t + i * 5) % 24; put_ = star.__setitem__
        put_((x, y), 'W' if big or on < 14 else 'y')
        if big == 2 and on < 17:
            for a, b in N4: put_(((x + a) % S, (y + b) % S), 'y' if on < 9 else 'b')
        elif big == 1 and on < 6: put_(((x + 1) % S, y), 'y')
    m = moon(t) if level == 3 else {}
    def at_(x, y):
        if (x, y) in m: return m[x, y]
        u, v = (x - ox) % S, (y - oy) % S
        if (u, v) in star: return star[u, v]
        if level > 1:
            c = cloud(u, v, level)
            if c > 3.1: return 'i'
            if c > 1.2 or c > .3 and (u + v) % 2: return 'p'
        if level == 3 and y > -3: return 'b'
        return 'n' if math.sin(2 * math.pi * (u + 2 * v) / S) > -.35 - (y + 6) * .06 else 'k'
    return at_
MOON = grid(-4, 0, '''
..yWWy..
.WWWWWy.
yWWWyyWb
WWWWybWy
WyWWWWWb
yWWWWyyb
.yWyWyb.
..ybbb..''')
def moon(t): return move(MOON, round(-16 + 32 * ((t + 11.5) % N) / N), -2)
CROWN = {1: '''
......kk......
..k..kWWk..k..
.kWk.kWyk.kWk.
kWWykkWbkkWybk
.kyk.kWbk.kbk.
.kWk.kWbk.kyk.
.kWykyWbkyybk.
.kyWyyiiyybbk.
..kkyyppbbkk..
....kkkkkk....''', 2: '''
......kk......
.....kWWk.....
..k.kWWWyk.k..
.kWk.kWyk.kWk.
kWWykkybkkWybk
.kyk.kWbk.kbk.
.kWkykWbkykyk.
.kWykyWbkyybk.
.kyWyyiiyybbk.
..kWyyppbbyk..
...kkkkkkkk...''', 3: '''
......kk......
.....kWWk.....
....kWWWyk....
..k..kyyk..k..
.kWk.kWbk.kWk.
kWWykkWbkkWybk
.kyk.kWbk.kbk.
.kWkWkWbkykyk.
.kWkWyWbyykyk.
.kWyWyiiyyybk.
.kyWyippiybbk.
..kWyyyybbyk..
...kkkkkkkk...'''}
def crown(fr, level, t):
    c = grid(-7, fr.head[2] + 5, CROWN[level], 14)
    if level == 1: top = min(y for _, y in c); c = {q: v if v == 'W' and q[1] < top + 4 else {'W': 'y', 'y': 'b', 'b': 'n'}.get(v, v) for q, v in c.items()}      # old silver, only its stars shine
    if fr.dir == 'up': c = {q: {'i': 'y', 'p': 'b'}.get(v, v) for q, v in c.items()}
    if level > 1: c.update(glint(c, t, 'yb', .3, 1))
    return c
HAIR, FACE = {'u': 'b', 'w': 'n'}, {'o': 'u', 'u': 'w', 'w': 'n'}
def shape(d, level, sw, bob):                                     # the longer cape of 2 and 3
    if d in ('right', 'left'):
        K = {2: [(-10, -5, 0), (-5, -7, 0), (1, -11, -1)], 3: [(-10, -5, 0), (-6, -8, 0), (-1, -13, -1), (1, -16, -3)]}[level]
    elif d == 'up': K = {2: [(-11, -4, 3), (-8, -7, 6), (-3, -9, 8), (2, -11, 10)], 3: [(-11, -4, 3), (-9, -7, 6), (-4, -8, 7), (0, -11, 10), (2, -12, 11)]}[level]
    else: K = {2: [(-10, -6, 5), (-6, -8, 7), (0, -11, 10)], 3: [(-10, -6, 5), (-5, -8, 7), (1, -12, 11)]}[level]
    return cloth(span(K, bob, sw), [(0, 0, 's'), (.3, .2, 'f'), (.36, .25, 's'), (.72, .78, 'f'), (.78, .83, 's')], 1.5 if d in ('up', 'down') else 0, (), lambda u: .9 + .9 * math.sin(u * 14 + (1 if level > 2 else 0)))
def dress(fr, level, t):
    d = fr.dir; walk = fr.act == 'walk'; see = sky(level, t, d, walk); b = bodypx(fr); sw = swing(fr, t, (2, 2.4, 2.4 if d in ('up', 'down') else 2.1)[level - 1], .8, .5)
    cape = {q for q, c in b.items() if fr.part[q] == 'cloth' or d == 'up' and fr.part[q] != 'ink' and q[1] < 0}; tunic = {q for q, c in b.items() if fr.part[q] == 'tunic' and q not in cape}
    body = {q: 'k' for q in b}; back = {}
    if level > 1:
        if d in ('right', 'left'):
            far = shape('right', level, sw, fr.bob); far = far if d == 'right' else mirror(far)
        else: far = shape(d, level, sw, fr.bob)
    else: far = {}
    def paint_(px, rim=True):
        o = {q: see(*q) for q in px}; o.update({q: 'k' for q in px if far.get(q) == 'f' and o[q] == 'n'})
        if rim:
            for q in edge(px, (-1, 0)):
                if o[q] in 'kn': o[q] = 'b'
        if level == 3:                                           # silver hem, brightest where the light comes from
            low = {}
            for x, y in px: low[x] = max(low.get(x, -99), y)
            for x, y in low.items():
                if far and y > -4 and px is not cape: o[x, y] = 'y' if (x + 2 * d.count('t')) % 5 else 'W'
        return o
    if d == 'up':
        win = cape | {q for q in far if q[1] > fr.neck[1]}; body = {**body, **ink4(paint_(win))}
    else:
        back = ink4(paint_(far)) if far else {}
        body.update(paint_(cape))
        if level == 1: body.update({q: 'n' if b[q] == 'u' else 'k' for q in tunic})
        else: body.update({q: {'W': 'y', 'y': 'b', 'i': 'p', 'b': 'n'}.get(c, c) if level == 3 else c for q, c in paint_(tunic, False).items()})
    for q, c in b.items():                                       # legs and hands
        if q in cape: continue
        if fr.part[q] == 'leg' and d != 'up': body[q] = 'b' if c == 'u' else 'n' if c == 'w' else c
        elif c == 'o': body[q] = 'u'
    top = fr.head[3] + 1; col = [q for q in body if q[1] == top and b.get(q) == 'r']
    for q in col: body[q] = 'y' if q[0] < 0 else 'b'
    if level > 1 and d == 'down': body.update({(-1, top): 'W', (0, top): 'y', (-1, top + 1): 'i', (0, top + 1): 'p'})
    glow, ground = {}, {}
    if level == 3: fallen(fr, t, cape | tunic | set(far), glow, ground)
    return finish(Look(put(body, {q: 'n' if c == 'b' and q[1] > fr.head[2] + 4 else c for q, c in dim(fr, HAIR, FACE).items()}, crown(fr, level, t)), back, {}, glow, ground))
LAND = ('W.|yW|.y', '..W.|yWWy|.yWb|..b.', '.y.|yWb|.bb', 'yb|b.', 'b')
def fallen(fr, t, win, glow, ground):                              # one star a round: through the cape, then a spark on the grass behind him
    d = fr.dir; side = -1 if d == 'right' else 1; T = (t - 2) % N; x0, x1 = {'right': (0, -12), 'left': (-1, 11), 'down': (-9, 10), 'up': (-8, 8)}[d]
    if T < 7:
        k = T / 6; x, y = x0 + (x1 - x0) * k, -9 + 9 * k * k
        for i, c in enumerate('WWyb'):
            q = (round(x - (x1 - x0) / 6 * i * .5), round(y - i * 1.1 * k - .3 * i))
            if q in win: glow[q] = c
    elif T < 17:
        X, Y = {'right': (-15, 1), 'left': (14, 1), 'down': (15, 0), 'up': (4, 7)}[d]; vx, vy = SPEED[d] if fr.act == 'walk' else (0, 0); a = T - 7; p = LAND[min(4, a // 2)].split('|')
        ground.update(inside(rows(round(X - vx * a) - len(p[0]) // 2, round(Y - vy * a) - len(p) // 2, ' '.join(p))))
