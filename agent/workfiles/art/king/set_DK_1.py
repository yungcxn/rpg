# set_DK_1.py: the far end: his cloak is a corridor with a lamp at its end, and the boy lives in there: far off while he walks, at the door when he stands
from parts3_DK_1b import *
NAME = 'the far end'
LINE = 'His cloak is a corridor and the boy stands at its far end. Stand still and he comes nearer.'
LEVELS = ('the cloak is a door to a dark room, he steps out of it when he stands', 'a corridor of three arches under a shoulder cape: he runs in it and never gets nearer, until he stops', 'doors along it, one opens as he passes; he arrives, looks out of the arch and is far again, and a moth flies in to the lamp')
CROWN = {1: '......kk...... .k...krsk...k. ksk..krrk..kok ksbkksnnskkbok kWnnsbnnosnnok kssooksskoouuk .kkkkkkkkkkkk.',
         2: '.......kk....... ......kWsk...... .k....krrk....k. ksk...krrk...kok kskkkksnnskkkkok kWbnskbnnksnnkok ksbnosnbnnosnnuk kssskkssoonkuouk ksWssssoooooouuk .kkkkkkkkkkkkkk.',
         3: '.......kk....... ......kWsk...... ......krsk...... .kk...krrk...kk. ksk..ksrrok..kok kskk.knsonk.kkok kWbkksbnnnokknok ksbnskbnnnknsnok ksbnsnbbnnnosnuk kssskkbsonkknouk ksWssssssoooouuk kssooookkoouuuuk .kkkkkkkkkkkkkk.'}
# the boy by how near he is: 6, 11 and 16 px, two steps each; from the front, the right, behind; at the door he is the player himself
SIZES = {'down': {1: ('.kkk. .kok. .rkk. rrkkk .rkk. .k.kk kk...', '.kkk. .kok. .rkk. rrkk. .rkkk .kk.k ...kk'),
                  2: ('..kkkk.. .kuwwuk. kuwuwwwk kwowowwk kWkookWk .koooow. krrrrrrk krruwwuk krruwwwk krrkkwwk .kwkkk.. ..k.....', '..kkkk.. .kuwwuk. kuwuwwwk kwowowwk kWkookWk .koooow. krrrrrrk krruwwuk krruwwwk krrkkwwk ..kkkwk. .....k..'),
                  3: ('...kkkkk.. ..kuwwukk. .kuwuwwuwk .kwwuwwwwk kwwwwwwwwk kwowoowowk kuoooooook kuWkookWuk .kwoooowk. .krrrrrrk. kurrrrwwuk kuuuuwwuuk krruuwwwwk krrrkkwwwk .kkuwkkkk. ..kkkk....',
                      '...kkkkk.. ..kuwwukk. .kuwuwwuwk .kwwuwwwwk kwwwwwwwwk kwowoowowk kuoooooook kuWkookWuk .kwoooowk. .krrrrrrk. kurrrrwwuk kuuuuwwuuk krruuwwwwk krrrkkwwwk .kkkkkwuk. ....kkkk..')},
         'right': {1: ('..kkk ..kko .rkk. rrkkk r.kk. .k..k k...k', '..kkk ..kko ..rk. ..rrk ..rk. ..kk. .kk..'),
                   2: ('..kkkk.. .kwuwuk. kuwwwwuk kwwowwok .kwuoWkk .kkwoook .krrwwk. .krwuuk. .krrwuk. .krrwwk. ..kwkk.. ...k....', '..kkkk.. .kwuwuk. kuwwwwuk kwwowwok .kwuoWkk .kkwoook .krrwwk. .krwuuk. .krrwuk. .krrwwk. ..kkkwk. .....k..'),
                   3: ('...kkkkk.. ..kuwuuwk. .kwuwwuwwk .kuwwwuwwk .kwwwwwwok kwwoowoook .kwouuoowk .kwwouoWko ..kwowwooo ..krkwwwwk .krrrrrk.. ..krrwuuk. ..krrruuk. .krrrwwuk. .krrrkwwk. ..kkwwkkk. ...kkk....',
                       '...kkkkk.. ..kuwuuwk. .kwuwwuwwk .kuwwwuwwk .kwwwwwwok kwwoowoook .kwouuoowk .kwwouoWko ..kwowwooo ..krkwwwwk .krrrrrk.. ..krrwuuk. ..krrruuk. .krrrwwuk. .krrrkwwk. ..kkkkwwk. .....kkk..')},
         'up': {1: ('.kkk. .kkk. .rrk. rrrk. rrrkk .k.k. k....', '.kkk. .kkk. .rrk. .rrrk krrr. .k.k. ....k'),
                2: ('..kkkk.. .kuwuwk. kuwwuwuk kwuwwwwk .kwwwwk. ..krrk.. .krrrwk. krrrrrwk krrrrwwk .kkwkkk. .kwk.kw. ..k...k.', '..kkkk.. .kuwuwk. kuwwuwuk kwuwwwwk .kwwwwk. ..krrk.. .krrrwk. krrrrrwk krrrrwwk .kkkwkk. .wk.kwk. .k...k..'),
                3: ('...kkkk... ..kuwuukk. .kwuwwuwuk .kuuwwwuwk kwwuwuwwwk .kwwwwwwk. ..kkwwkk.. ...krrk... ..krrrrk.. .krrrrrwk. .krrrrrwwk krrrrrrwwk krkrrwwkwk .kkkwkkkk. .kwwk.kwk. ..kk...k..',
                    '...kkkk... ..kuwuukk. .kwuwwuwuk .kuuwwwuwk kwwuwuwwwk .kwwwwwwk. ..kkwwkk.. ...krrk... ..krrrrk.. .krrrrrwk. krrrrrrwk. krrrrrrwwk krkrrwwkwk .kkkkwkkk. .kwk.kwwk. ..k...kk..')}}
def arch(h, top, bot, cx=0):                          # the cells of a round arch: half width h round cx - 0.5
    o = set()
    for y in range(top, bot + 1):
        r = h - ((2 if h > 4 else 1) if y == top else 1 if y == top + 1 and h > 4 else 0)
        o |= {(cx + x, y) for x in range(-r, r)}
    return o
R = .68
def hall(H, top, bot, vy, phase=0., cx=0, slant=0., wide=1., flare=0):      # nested arches down to the lamp; phase 0..1 brings them nearer; slant: how far the end lies to one side
    o = {}; first = arch(round(H * wide), top, bot, cx); zs = [1] + [R ** (k - phase) for k in (1, 2, 3)]; zs = [z for z in zs if z > .4] + [.4]
    n = len(zs); box = {}
    for j, z in enumerate(zs):
        h = max(2, round(H * z * wide)); a, b = round(vy + (top - vy) * z), round(vy + (bot - vy) * z); c = cx - round(slant * (1 - z))
        cell = arch(h, a, b, c) & first; end = j == n - 1; k = min(2, round((1 - z) * 3.4))
        for x, y in cell:
            edge = (x - 1, y) not in cell or (x + 1, y) not in cell or (x, y - 1) not in cell
            floor = y > vy and abs(x + .5 - c) < (y - vy) * h / max(1, b - vy) + .2 and y > vy + (bot - vy) * .4
            o[x, y] = ('W' if edge and flare else 's') if end else ('k', 'u', 'o')[k] if edge and j else ('w', 'u', 'o')[k] if floor else ('k', 'w', 'u')[k]
    return o
def stone(cell):                                      # the arch's own edge: cut stones with gold between
    o = {}
    for x, y in cell:
        if (x - 1, y) not in cell or (x + 1, y) not in cell or (x, y - 1) not in cell: o[x, y] = ('s' if x < -2 else 'o') if (y % 4) else 'k'
    return o
def boy(fr, near, t, x, y):                           # near 0 far .. 6 the player himself, his feet at x, y; between two drawn sizes the bigger one with rows and columns out
    d = fr.dir
    if near >= 5: px = less(fr.px, (-3, 3), (-18, -9, -6, -4)) if near == 5 else fr.px; return footed(px, x, y) if near == 5 else px
    k, small = ((1, 0), (2, 1), (2, 0), (3, 1), (3, 0))[near]; g = rows(0, 0, SIZES[d][k][t % 4 // 2])
    if small: g = less(g, (3, 6) if k == 3 else (2,), (3, 9, 12) if k == 3 else (2, 7))
    return footed(g, x, y)
FRONT = {1: [(-22, -6, 5), (-20, -7, 6), (-16, -8, 7), (-9, -9, 8), (-5, -11, 9), (0, -13, 11)],
         2: [(-22, -6, 5), (-20, -8, 7), (-16, -9, 8), (-10, -9, 8), (-7, -9, 8), (-2, -11, 10), (2, -14, 13)],
         3: [(-22, -6, 5), (-20, -9, 8), (-16, -10, 9), (-10, -9, 8), (-7, -10, 9), (-3, -12, 12), (0, -14, 17), (4, -15, 25)]}
SIDE = {1: [(-22, -6, 4), (-20, -8, 5), (-16, -9, 5), (-12, -8, 5), (-10, -6, 5), (-8, -7, 5), (-3, -8, 5), (0, -10, 4)],
        2: [(-22, -6, 4), (-20, -8, 5), (-16, -9, 5), (-12, -8, 5), (-10, -6, 5), (-8, -7, 5), (-3, -8, 5), (0, -11, 5), (2, -15, 4)],
        3: [(-22, -6, 4), (-20, -8, 5), (-16, -9, 5), (-12, -8, 5), (-10, -6, 5), (-8, -8, 5), (-3, -9, 5), (1, -14, 5), (4, -22, 3)]}
OUT = folds([(0, 0, 'b'), (.1, .06, 'n'), (.22, .14, 'k'), (.28, .2, 'n'), (.4, .3, 'k'), (.62, .6, 'n'), (.72, .68, 'k'), (.8, .76, 'n'), (.92, .9, 'k')])
BACK = folds([(0, 0, 'b'), (.08, .06, 'n'), (.2, .16, 'k'), (.27, .2, 'n'), (.4, .34, 'b'), (.44, .38, 'n'), (.56, .55, 'k'), (.62, .6, 'n'), (.76, .74, 'k'), (.8, .8, 'n'), (.93, .92, 'k')])
HEM = {1: ((-13, -4, 1.1), (-4, 5, 1.1), (5, 12, 1.1)), 2: ((-15, -7, 3), (-7, 0, 2), (0, 7, 2), (7, 14, 3)), 3: ((-19, -11, 4), (-11, -5, 3), (-5, 5, 3), (5, 11, 3), (11, 18, 4))}
HEMR = {1: ((-12, -4, 1.5), (-4, 6, 1.5)), 2: ((-17, -9, 1.6), (-9, -3, 2), (-3, 5, 2)), 3: ((-24, -13, 1.6), (-13, -7, 3), (-7, -1, 3), (-1, 4, 2))}
COME = {1: ((0, 4), (5, 5), (6, 6), (18, 5), (19, 4)), 2: ((0, 0), (3, 1), (5, 2), (6, 3), (8, 4), (18, 3), (19, 2), (21, 1), (22, 0)),
        3: ((0, 0), (2, 1), (4, 2), (5, 3), (6, 4), (7, 5), (8, 6), (18, 5), (19, 4), (20, 3), (21, 2), (22, 1), (23, 0))}
def near(level, t, walk): return (4 if level == 1 else 0) if walk else clock(t, *COME[level])      # he comes slowly, then runs up, stays, and is far again
DEPTH = (.4, .5, .6, .7, .8, .9, 1)
def door(cell, H, op, b):                             # two doors in the near walls; the left one opens on a cold light that falls across the floor
    o = {}
    for y in range(-14 + b, -1):
        for x in (-H, -H + 1): o[x, y] = 'k' if y == -14 + b else ('n', 'yW', 'yW')[op][x + H if op else 0] if y > -13 + b else 'b'
        for x in (H - 2, H - 1): o[x, y] = 'k' if y == -14 + b else 'n' if y > -13 + b else 'b'
    if not op: o[-H + 1, -7 + b] = 's'
    o[H - 2, -7 + b] = 's'
    if op:
        for y, a, c in ((-2, -H + 2, -H + 3 + op), (-1, -H + 1, -H + 4 + 2 * op), (0, -H, -H + 5 + 2 * op)):
            for x in range(a, c): o[x, y] = 'y' if x < c - 2 else 'b'
    return {p: c for p, c in o.items() if p in cell}
MOTH = (('W...W yWnWy ..y..', '.W.W. .WnW. ..y..'), ('W.W .y.', '.W. .y.'), ('Wy', 'W'))
def moth(t, a, b, life=12):                           # flies in from a to b, smaller and smaller, and is gone in the light
    if t >= life: return {}
    u = t / life; x = lerp(a[0], b[0], u ** .8) + 2.2 * math.sin(t * 1.1); y = lerp(a[1], b[1], u) - 4 * math.sin(math.pi * u) + (t % 3 == 1)
    return rows(round(x), round(y), MOTH[min(2, int(u * 3))][t % 2])
MANTLE = {(2, 0): [(-14, -9, 8), (-12, -11, 10), (-10, -13, 12), (-7, -14, 13)], (3, 0): [(-16, -10, 9), (-14, -12, 11), (-12, -13, 12), (-9, -13, 13), (-6, -14, 13), (-4, -15, 13)],
          (2, 1): [(-14, -8, 4), (-12, -10, 5), (-10, -11, 5), (-7, -12, 5)], (3, 1): [(-16, -9, 4), (-14, -11, 5), (-11, -12, 5), (-8, -13, 5), (-4, -16, 5)]}
def mantle(level, side, up, sw, b):                   # a second, shorter cloth over the shoulders: its edge stands off the long one
    if level == 1: return {}
    c = cloth(MANTLE[level, int(side)], BACK if up else OUT, lambda v: sw(.45 * v), b)
    return ringed(tongues(c, (lambda x: scallop(9, 3, .5 if side else 0)(x)) if level == 2 else lambda x: 1.5 * scallop(13, 2, -7)(x) + max(0, x) * .16, 'bn' if level == 2 else 'yb'))
def flare(px, cx, k):                                 # from the side the cloak's front edge falls open towards its hem and lags the step; what is left open takes its neighbour's letter
    o = {}
    for (x, y), c in px.items():
        n = round(k(y)) if x >= cx else 0; o[x + n, y] = c
        if x == cx: o.update({(x + j, y): c for j in range(n)})
    return o
def lit(fr, t, where):                                # the lamp's light lies on the grass as one patch, its edge broken by the blades
    vx, vy = SPEED[fr.dir] if fr.act == 'walk' else (0, 0); ox, oy = round(vx * t), round(vy * t); w = lambda x, y: bool(where(x, y))
    return {(x, y): 'l' for x in range(-32, 33) for y in range(-12, 20) if w(x, y) and ((x + ox) % 64 * 7 + (y + oy) % 48 * 13) % 11 > 1 and (all(w(x + a, y + b) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))) or ((x + ox) * 2 + (y + oy)) % 3)}
def dress(fr, level, t):
    d = fr.dir
    if d == 'left': return turnq(dress(at(fr.act, 'right', t), level, t))
    b = fr.bob; walk = fr.act == 'walk'; side = d == 'right'; up = d == 'up'; sw = hang(fr, t, 2.2, .6); f = level - 1; glow, ground = {}, {}
    if side: s0 = sw; sw = lambda v: -abs(s0(v)) - (1.5 * v if walk else 0)
    c = cloth(SIDE[level] if side else FRONT[level], BACK if up else OUT, sw, b)
    c = biggest(tongues(c, fingers(t, walk, *(HEMR if side else HEM)[level]), ('uo', 'os', 'uso')[f])); body = over(ringed(c), mantle(level, side, up, sw, b)); low = -21 + b
    cr = crown(CROWN[level], low, t, dx=-1 if side else 0)
    H, top, bot = ((2, -10, -4), (4, -15, -1), (6, -19, 0))[f] if up else ((6, -20, 0), (6, -20, 0), (7, -20, 0))[f]
    cx, wide, sl = (1, .6, 3.6) if side else (0, 1, 0); cell = arch(round(H * wide), top + b, bot, cx); vy = -7 if up and level == 1 else -9 + b; ph = (t % 6) / 6 if walk else 0
    st = {p for p in ringed({p: 'k' for p in cell}) if p not in cell and p[1] <= bot and (p[0] <= 5 or not side)}
    st = {p: 'k' if p[1] % 4 == 0 and level > 1 else ('u', 's', 's')[f] if p[0] < cx - 2 or p[1] < top + b and p[0] < cx + 1 else ('w', 'o', 'o')[f] for p in st}
    n = near(level, t, walk); g = {}
    if level == 1:
        if up:                                        # a shutter in his back, the lamp shows in its cracks
            on = 'W' if t % 24 in (9, 10) else 's'
            z = {p: 'w' for p in cell}; z.update({(x, y): on if x == -1 or y == bot else 'o' if x == 0 else 'w' for x, y in z}); who = {}
        else:
            z = {p: 'w' if p[1] > -4 + (p[0] < cx - 4 or p[0] > cx + 3) else 'k' for p in cell}; lx = cx + (1 if side else 4)
            lamp = grid('.k. .u. uso osW uou .w.' if t % 24 not in (3, 4, 15) else '.k. .u. usu oss uou .w.', lx, -12 + b)
            z.update({p: q for p, q in lamp.items() if p in cell}); who = boy(fr, n, t if walk else 0, cx, -2 if n == 4 else -1)
    else:
        z = hall(H, top + b, bot, vy, ph, cx, sl, wide)
        if up: m = (1, 2)[level == 3]; w = max(0, m - n); who = boy(fr, w, t if walk or 0 < n < 7 else 0, 0, round(vy + (bot - vy) * DEPTH[w] / DEPTH[m] * .95))
        else: zz = DEPTH[n]; who = boy(fr, n, t, cx - round(sl * (1 - zz)) - (side and n == 0), round(vy - vy * zz))
        if level == 3 and not up: op = clock(t, (0, 0), (8, 1), (10, 2), (16, 1), (17, 0)) if walk else clock(t, (0, 2), (4, 1), (6, 0), (21, 1), (23, 2)); z.update(door(cell, H, op, b) if not side else {})
        gap = n > 3
        if side: ground = lit(fr, t, lambda x, y: 6 < x < 9 + 5 * level and abs(y + 1) < 1 + (x - 4) * .33 and not (gap and abs(y + 1) < 2))
        else: ground = lit(fr, t, lambda x, y: 1 + level < y < 5 + 3 * level and abs(x + 1) < 3 + y * .7 and not (gap and not up and abs(x) < 4))
        if level == 3 and not up: glow = moth((t + 6) % 24 if not walk else t, (17, -24) if side else (-19, -22), (1, -10) if side else (-1, -11))
    body = over(body, st, z, {p: q for p, q in who.items() if p in cell or side and p[0] > cx and p[1] < -4 and n > 4})
    if side: body = flare(body, cx + 3, lambda y: max(0, (y + 13) / 13) ** 1.5 * (2 + .5 * f + (.8 * wave(t, 4, .3) if walk else .4 * wave(t))) if y < 1 else 2)
    return done(Look(over(body, cr), glow=glow, ground=ground))
