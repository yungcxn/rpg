# set_DK_11b.py: the spotless one, new: what he wipes off himself lives under him, and at 3 it has climbed out and holds him by the hem
from parts5_DK_20b import *
NAME = 'the spotless one'
LINE = 'He is white and stays white. All the blood he wipes off himself lies under him, and it is somebody.'
LEVELS = ('Blood runs over his white hands. He wipes them, they are white again. The pool under him does not dry.',
          'Something lies in the pool: hands and a face without eyes press up from inside, as if under a wet sheet, and slide after his shoes.',
          'It has climbed out as far as the hips. It drags itself after him on its elbows, its fist in his white hem, and looks up at you. He does not look.')
FLOATS = True
CROWN = {1: '''
.......k........
.k....kWk.....k.
kWk..kkWk...kkWk
kWyk.kWWyk.kWyyk
kWWykWWWyykWWyyk
.kWWWWWyWyyyyyk.
.knnnnnnnnnnnnk.
.kkkkkkkkkkkkkk.''', 2: '''
.......k........
......kWk.......
.k....kWk.....k.
kWk..kWWyk..kkWk
kWWk.kWWyk.kWyyk
.kWWkkWWykkWyyk.
.kWWWyWWyyWyyyk.
.kWWWWWyWyyyyyk.
.kbnWnnbnnynnbk.
.knnnnnnnnnnnnk.
.kkkkkkkkkkkkkk.''', 3: '''
.......k........
......kWk.......
k.....kWk......k
Wk....kWyk....kW
kWk..kWWyk..kkWy
kWWk.kWnyk.kWyyk
.kWnkkWnykkWnyk.
.knWnyknkyWnkyk.
.knnkWnknnykknk.
.kknkkkknkkknkk.
.kknkkkkkkknkkk.
.kkkkkkkkkkkkkk.'''}     # white enamel; at 3 the black has climbed half of it
KEYS = {'down': {1: [(-10, -6, 5), (-1, -6, 5)], 2: [(-10, -6, 5), (-6, -7, 6), (1, -11, 10)], 3: [(-10, -6, 5), (-6, -7, 6), (0, -12, 10), (3, -15, 12)]},
        'up': {1: [(-11, -5, 4), (-10, -7, 6), (-1, -7, 6)], 2: [(-11, -5, 4), (-10, -7, 6), (-5, -7, 6), (1, -10, 9)], 3: [(-11, -5, 4), (-10, -7, 6), (-5, -8, 7), (4, -13, 11)]},
        'right': {1: [(-10, -4, -1), (-6, -5, -1), (-1, -6, -2)], 2: [(-10, -4, -1), (-6, -6, -1), (1, -12, -2)], 3: [(-10, -4, -1), (-6, -7, -1), (0, -13, -2), (3, -20, -3)]}}
PAT = {'down': 'WWbkkkkkkkkbyyb', 'up': 'WWWbWWWyWWWWbWyb', 'right': 'WWbWWybWyb'}
def cloth(fr, t, lv):                                  # smooth, straight, heavy: not one fold wrong, a hem like a cut
    d = fr.dir; s = walkway(fr, t, .5 + .4 * lv, .6, .9); sw = (lambda v: -abs(s(v)) - (1.5 * v if fr.act == 'walk' else 0)) if d == 'right' else s
    hem = (lambda u, x: round((1, 2, 3)[lv - 1] * abs(2 * u - 1) ** 2.4)) if d != 'right' else (lambda u, x: round((0, 1, 2)[lv - 1] * (1 - u) ** 2))
    c = cape(KEYS[d][lv], PAT[d], sw, fr.bob, hem, 'by' if lv == 1 else 'nbW', .2)
    if d == 'up':                                      # cut open behind, straight as a knife, his black shoes' dark in it; his hair falls over the collar
        y1 = KEYS[d][lv][-1][0]
        for y in range(-6, y1 + 1):
            for x in range(-1, 1 + (y > -3) + (y > 0)):
                p = round(x + sw((y + 11) / (y1 + 11))), y
                if p in c: c[p] = 'k'
            p = round(-2 + sw((y + 11) / (y1 + 11))), y
            if p in c: c[p] = 'y'
    return c
def wet(cells, tone='w'):                              # blood that lies: black red, ink towards the grass above, a red wet rim towards you
    o = {}
    for x, y in cells:
        o[x, y] = ('r' if (x * 7 + y) % 5 else 'W') if (x, y + 1) not in cells and (x // 3) % 4 != 1 else 'k' if (x, y - 1) not in cells or (x - 1, y) not in cells or (x, y + 1) not in cells else tone
    return o
def pool(fr, t, lv):                                   # (cells, middle): under him; walking it slides after his shoes
    d = fr.dir; walk = fr.act == 'walk'; s = math.sin(2 * math.pi * t / 6)
    rx, ry = ((11, 3.4), (17, 8))[lv - 1]; cx, cy = (1, 2) if lv == 1 else (1, 8)
    if walk: cx, cy, rx, ry = {'right': (-4 - 5 * lv, 2 + 3 * (lv - 1), rx - lv + s, ry), 'down': (0, -4, rx + 2, ry + .6 + .4 * s), 'up': (0, 5 + 2 * lv, rx, ry + .4 * s)}[d]
    c = ell(cx, cy, rx, ry, .13, lv + 1); R = random.Random(5 + lv)
    for i in range(3 + 2 * lv):                        # what ran out of it, long and thin
        a = R.random() * 6.28; x, y = cx + math.cos(a) * rx * .9, cy + math.sin(a) * ry * .9
        c |= {(round(x + math.cos(a) * j), round(y + math.sin(a) * j * .4)) for j in range(2 + R.randrange(4))}
    return {p for p in c if p[1] < 20 and -33 < p[0] < 32}, (round(cx), round(cy))
SHEET = {'face': (
'.............',
'...rrrrrr.... ..rrwwwwwrk.. .rrwwwwwwwrk. .rrrwwwrrwwk. .rkkkrwkkkwk. .rkkkrwkkkwk. .rwkwrwwkwwk. .rrwrwwkrwwk. ..rwwwwwwwk.. ..rwkkkkwwk.. ...rkkkkwk... ....wkkwk....',
'...rrWWrrr... ..rWrrrrrrwk. .rWrrwwwrrwwk .rrrrwwrrrrwk rrkkkrrkkkkwk rrkkkkrkkkkwk .rwkkrrwkkwwk .rrwrWrkwrwwk ..rrrrrwrrwk. ..rrkkkkkrwk. ..rwkkkkkkwk. ..rrkkkkkkwk. ...rkkkkkwk.. ...rrwkkwwk.. ....rwwwwk...'),
         'hand': (
'..........',
'...r..r... .r.rk.rkr. .rkrk.rkrk ..rrkrrrk. ..rrrrrk.. ...rwwk...',
'...W..r... ...rk.rk.. .W.rk.rk.r .rkrk.rkrk .rkrkrrkrk ..rrkrrrk. r.rrrrrwk. .rrrwrwk.. ...rrwwk..')}
def pressed(kind, x, y, k): r = SHEET[kind][k].split(); return rows(x - len(r[0]) // 2, y - len(r) + 1, SHEET[kind][k])      # what is under the sheet: a relief in the blood, k how far it is up
TRUNK = {'down': (-7, '...kknnnnkk... .kkWWknnkWykk. .kWWWWkkWWyyk. ..kWWWWyWyyk.. ..kWWbWyWbyk.. ..kWWbWyWbyk.. ..kWWbWyWbyk.. ..kWybWyybyk.. ..kWybyyybbk.. ...kkkkkkkk...'),
         'right': (-5, '.knnnnbkk .kWWWknk. .kWWWWWyk .kWWWWWyk .kWWWWbyk .kWWWWbyk .kWWWWbyk .kWWyWbyk .kWyyybk. .kkkkkkk.')}
ARM = {'down': ('.kkk kWWk kWyk kWyk kWyk kWyk kWWk kWWk .kk.', 'kkk. kWyk kWbk kWbk kybk kybk kWyk kyyk .kk.'), 'right': ('.kk. kWWk kWyk kWyk kWyk kWyk kWWk kWyk .kk.',)}
WIPE = {'down': 'kkk........kkk kWWk......kWyk kWWk......kWbk kWWWkkkkkkWybk .kWWWWkWWWyyk. ..kkkWWWWWkk.. ....kWkWyk.... .....k.kk.....', 'right': '.kk.... kWWk... kWWk... kWWkkkk .kWWWWWk ..kkWyWk ....kkk.'}      # one hand laid over the other
def youth(fr):                                         # his head, the player's: combed hair in ice blue, ink where it meets the white face, a red pupil in each black socket
    h = head(fr, '11'); o = {}; b = fr.bob; side = fr.dir == 'right'; near_ = lambda x, y: [fr.part.get((x + a, y + c)) == 'face' for a, c in N4]
    for (x, y), c in h.items():
        if fr.part[x, y] == 'hair':
            if c != 'k':
                l = fr.px[x, y]; c = 'y' if l == 'u' or x < (1 if fr.dir == 'up' else -2) and y < -14 + b else 'b'
                if fr.dir != 'up' and y < -13 + b and (near_(x, y)[2] or sum(near_(x, y)) > 1): c = 'k'
                elif sum(near_(x, y)) > 1 and y >= -13 + b: c = 'W'
                elif l == 'u' and x < 0 and (x + y) % 3 == 0: c = 'W'
            if side and y >= -12 + b and x >= -1 and c != 'k': c = 'W' if x > 1 else 'y'      # his jaw
        elif fr.part[x, y] == 'face' and c != 'k': c = 'y' if x > 2 and not side else 'W'
        o[x, y] = c
    for (x, y), q in eyes(fr, 'k', 'r').items(): o[x, y] = q; o[x, y - 1] = 'b'
    return o
def hands(fr, t, lv):                                  # (trunk and arms, blood): blood wells out of his cuffs and runs down his fingers; he lays one hand over the other, once, and they are white
    d, b, walk = fr.dir, fr.bob, fr.act == 'walk'
    if d == 'up': return {}, {}
    x0, g = TRUNK[d]; o = rows(x0, -10 + b, g); run_ = {}; down = d == 'down'
    s_ = (0, -1, -1, 0, 0, 0)[t % 6] if walk else 0; z = (0, 0, 0, 0, -1, -1)[t % 6] if walk else 0
    if not walk and 14 <= t < 18 and lv < 3: o.update(rows((-7 if down else -4) + (0, 1, 0, -1)[t - 14], -9, WIPE[d]))
    elif down: o.update(rows(-8, -9 + b + s_, ARM[d][0])); o.update(rows(4, -9 + b + z, ARM[d][1]))
    else: o.update(rows(-3 + (2, 1, 0, -1, 0, 1)[t % 6] * walk, -9 + b, ARM[d][0]))
    if lv == 3 or walk: return o, run_
    if t < 14:
        for x, n, t0 in ((-7, 6, 1), (-6, 8, 5), (6, 6, 3), (5, 8, 7)) if down else ((-2, 6, 1), (-1, 8, 5)):      # down each finger, one after the other, then off it to the ground
            a = t - t0
            if a >= 0: run_.update(run(x, -5, min(n, 1 + a), wet=min(n - 1, a)))
    elif t < 17: a = t - 14; run_.update(rows(-3 if down else 1, -3 + 2 * a, ('rrWrrr .r.rw. .r..r. ...... ......', '.r.Wr. .w..r. .r.... ......', '.w..r. ....w.')[a]))      # it all comes off at once
    return o, run_
STEP = {'v': ('.rr rrw rww ... rw.', '.w. w.w .w. ... .w.'), 'h': ('rr.rrr wr.rrw', 'w..w.w .w.w..')}
def bloody(fr, t):                                     # his shoes are white, what they leave is not
    o = {}
    if fr.act != 'walk': return o
    v = fr.dir in ('up', 'down')
    for n in range(8):
        a = (t - 3 * n) % N
        if 1 <= a <= (3 if fr.dir == 'down' else 5): x, y = ((-5, 1)[n % 2], 0) if v else (-3, (0, 2)[n % 2]); o.update(world(fr, t, 3 * n, 6, rows(x, y, STEP['v' if v else 'h'][a > 3])))
    return o
def flesh(cells):                                      # him, out of nothing but blood: black red, wet along the upper left
    o = {}
    for x, y in cells:
        up_, le = (x, y - 1) not in cells, (x - 1, y) not in cells; e = (x + 1, y) not in cells or (x, y + 1) not in cells
        o[x, y] = 'r' if up_ or le and y % 3 else 'k' if e else 'w'
        if up_ and le: o[x, y] = 'W' if (x * 3 + y) % 11 == 0 else 'r'
    return o
LOOK = '.kk..kk. kWr.kWr. kWk.kkWk kWkrrkWk .rkwwkr. .rrrrrr. .rkWkkr. .rkkkkr. .wkkkkw. .wkkkkw. .rkkykr. ..wkkw.. ...ww...'      # two white eyes that run red, a mouth far too long
def headof(view, look, x, y):                          # the player's own head in blood, no crown; look: he has lifted it, eyes white, the mouth hangs open
    f2 = at('idle', view, 0); o = {}
    for p, c in headpx(f2).items():
        hair = f2.part[p] == 'hair'; o[p] = c if c == 'k' else ({'u': 'w', 'w': 'k'}.get(c, 'w') if hair else {'o': 'w', 'u': 'k', 'w': 'k'}.get(c, 'w'))
        if hair and (p[0] - 1, p[1] - 1) in f2.px and f2.px[p[0] - 1, p[1] - 1] == 'k' and p[0] < 2: o[p] = 'r'
    if view == 'down':
        o.update({(a, b): 'k' for a in (-3, -2, 1, 2) for b in (-13, -12)})
        if look: o.update(rows(-4, -15, LOOK.replace('kWr.kWr.', 'kWk.kkWk')))
    if view == 'right' : o.update({(2, -13): 'W', (3, -13): 'W', (1, -13): 'k', (4, -13): 'k', (3, -10): 'k', (2, -10): 'k', (3, -11): 'k'})
    return move(rim(o), x, y)
def claw(x, y, s=1): q = rows(0, 0, '.rr. rwwr w.ww w.w. w..w'); return {(x + s * a, y + b): c for (a, b), c in q.items()}
def climbed(c, fist, r):                               # black goes up the white cloth from his fist, along the folds
    o = dict(c)
    for (x, y), q in c.items():
        dx, dy = x - fist[0], y - fist[1]; a = math.atan2(dy * .6, dx); m_ = math.hypot(dx * 1.25, dy * .62); k = r * (1 + .3 * math.sin(7 * a) + .16 * math.sin(13 * a + 1))
        if m_ < k: o[x, y] = 'k' if m_ < k - 2 else 'n' if m_ < k - 1 else 'w'
    return o
def crawler(fr, t):                                    # where he is: (head x, y, view, look, shoulders, hips, elbow, claw, pool, side), and how far the black has climbed
    d = fr.dir
    if fr.act == 'walk':
        p = t % 12; pull = (0, 1, 2, 3, 3, 2, 1, 0, 0, 0, 0, 0)[p]; reach_ = (0, 0, 0, 0, 1, 2, 3, 4, 4, 3, 2, 1)[p]; look = 12 <= t < 21
        if d == 'right': X = -19 - pull; return dict(h=(X, 11), view='down' if look else 'right', look=look, sh=(X - 1, 3), hip=(-26, 9), el=(X + 3, 9), cl=(X + 5 + reach_, 9), foot=4.6, pool=(-26, 11, 4.4, 2.4), r=9)
        if d == 'down': X, Y = 16, 7 - pull; return dict(h=(X, Y), view='down' if look else 'up', look=look, sh=(X, Y - 8), hip=(X + 6, Y - 16), el=(X - 6, Y - 2), cl=(X - 8, Y - 1 + reach_), pool=(X + 6, Y - 18, 7, 4), r=9)
        X, Y = 9, 13 + pull // 2; return dict(h=(X, Y), view='down' if look else 'up', look=look, sh=(X, Y - 8), hip=(X + 4, 16), el=(X + 9, Y - 6), cl=(X + 10, Y - 8 - reach_), pool=(X + 4, 17, 11, 2.6), r=9)
    k = keyed(t, [(0, 0), (9, 4)]) if t < 14 else 4 - (t - 13) * 2 if t < 16 else 0; k = round(k); look = t >= 14; m = -1 if d == 'right' else 1; low = 1 if 10 <= t < 14 else 0
    if d == 'up': X, Y = 10, 13 + k // 2 + low; return dict(h=(X, Y), view='down' if look else 'up', look=look, sh=(X, Y - 8), hip=(X + 3, 16), el=(X + 9, Y - 5), cl=(X + 9, Y - 1), pool=(X + 4, 17, 12, 2.8), r=11 - k)
    X, Y = (13 + k) * m, 18 + low; return dict(h=(X, Y), view='down' if look else 'up', look=look, sh=(X + 1 * m, Y - 9), hip=(21 * m, 14), el=(X - 7 * m, Y - 6), cl=(X - 9 * m, Y - 4), pool=(20 * m, 15, 8.6, 4), r=11 - k)
def hemof(c, d, walk):                                 # where he has it in his fist
    a, z = {'right': (-15, -13) if walk else (-7, -5), 'up': (2, 5), 'down': (9, 11) if walk else (4, 5)}[d]
    return max((p for p in c if a <= p[0] <= z), key=lambda p: (p[1], p[0]))
def wetman(q, fist, up):
    (hx, hy), (sx, sy), (ix, iy), (ex, ey), (cx, cy) = q['h'], q['sh'], q['hip'], q['el'], q['cl']; s = 1 if sx >= fist[0] else -1; B = set()
    for i in range(16): u = i / 15; B |= ell(lerp(sx, ix, u), lerp(sy, iy, u), 6.4 - 1.6 * u, 3.6 - .6 * u)
    trunk = flesh(B)
    for i in (5, 8, 11):                               # his ribs, and the back bone between them
        u = i / 15; x, y = round(lerp(sx, ix, u)), round(lerp(sy, iy, u)); trunk.update({p: c for p, c in rows(x - 3, y - 1, '.rr..rr. rkkr.kkr k....k').items() if p in B})
    trunk = rim(trunk); low = {p for p in ell(ix, iy + 2, q.get('foot', 7), 2.8, .2, 1) if p[1] < 19 and p[0] > -32}; trunk = over(rim({p: 'w' for p in low}), {p: c for p, c in trunk.items() if p not in low or p[1] <= iy}, {p: 'k' if (p[0] * 3) % 7 == 0 else 'r' for p in low if (p[0], p[1] + 1) not in low}); near = rim(limb([(sx - 5 * s, sy), (ex, ey), (cx, cy)], 2, 'rw')); far = rim(limb([(sx - 3 * s, sy - 2), ((sx - 3 * s + fist[0]) / 2 + 2 * s, (sy + fist[1]) / 2 + (2 if not up else 0)), fist], 2, 'rw'))
    hand = claw(cx - (0 if s > 0 else -2), cy, -s if s > 0 else 1); grip = rim({(fist[0] + a, fist[1] + b): c for (a, b), c in rows(-1, -2, 'rWr rww kwk').items()})
    return over(trunk, near, rim(hand), headof(q['view'], q['look'], hx, hy)), far, grip
def dress(fr, level, t):
    lv, d, b, walk = level, fr.dir, fr.bob, fr.act == 'walk'; m = man(fr, '11'); h = youth(fr); trunk = {p: c for p, c in m.items() if p not in h and (p[1] >= -2 or d == 'up')}
    c = cloth(fr, t, lv); ar, dr = hands(fr, t, lv); dx = -1 if d == 'right' else 0; ground, front = {}, {}
    if lv == 3: q = crawler(fr, t); fist = hemof(c, d, walk); c = climbed(c, fist, q['r'])
    body = over(rim(c), trunk, ar, h) if d != 'up' else over(trunk, rim(c), rows(-4, -11 + b, 'nnnnnnnn'), h)
    body.update(crown(CROWN[lv], fr, -18, dx))
    if lv < 3:
        cells, (cx, cy) = pool(fr, t, lv); ground = wet(cells)
        if lv == 1: ground.update(rows(cx - 7, cy, 'WW'))
        else:
            k = (2 if t >= 17 or t < 1 else 1 if t < 3 or t > 9 else 0) if not walk else (1, 2, 2, 2, 2, 1)[t % 6]
            for kind, x, y in (('hand', -11, 4 - 2 * k), ('hand', 11, 5 - k), ('face', 0, 3 + 2 * k)): ground.update({p: q_ for p, q_ in pressed(kind, cx + x, cy + y, k).items() if p in cells or k == 2 and p[1] < 20})
        ground = over(bloody(fr, t), ground)
    else:
        px, py, rx, ry = q['pool']; cells = ell(px, py, rx, ry, .14, 2) | {(round(px + (hx_ := q['h'][0] - px) * i / 20), round(py + (q['sh'][1] + 3 - py) * i / 20) + j) for i in range(20) for j in (0, 1, 2)}
        ground = wet({p for p in cells if p[1] < 20 and -33 < p[0] < 32}); man_, arm_, grip = wetman(q, fist, d == 'up')
        ground = over(bloody(fr, t), ground)
        if walk and d == 'down': ground.update(man_); front = over(arm_, grip)
        else: front = over(arm_, man_, grip) if d != 'up' else over(man_, arm_, grip)
    return seal(Look(body, {}, front, dr, ground))
dress = both(dress)
