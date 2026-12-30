# set_DK_l.py: the standing shadow: the grey man is what is left; his shadow kept the crown, the collar and the will
from parts_k import *
import set_l
NAME = 'the standing shadow'
LINE = 'A dim grey man, and behind him the true king: his own shadow, huge and crowned, a beat late and not quite doing what he does.'
LEVELS = ('the shadow lies on the ground, too big for him, and moves its hands when he does not', 'it has lifted itself off the ground, opens its eyes and lays a hand on his shoulder',
    'it stands: the shadow is the king, its crown takes the light, he is a figure at its feet')
FLOATS = True
def folds(n): return [(0, 0, 'k'), (.04, .03, 'n'), (.1, .07, 'k'), (.28, .22, 'n'), (.32, .25, 'k'), (.66, .72, 'n'), (.7, .75, 'k'), (.86, .9, 'n'), (.89, .94, 'k')]
def hand(P, curl, way=1, tones='bnk', n=4):                      # a long arm, long fingers that hang and close
    a = stroke(P, 5, 3, tones); x, y = P[-1]
    for i in range(n):
        f = i - (n - 1) / 2; a = put(a, stroke([(x + f * 1.3, y), (x + f * 2.1 - way * curl * .5, y + 4 - abs(f) * .6), (x + f * 1.6 - way * curl * 2, y + 8 - abs(f) - curl)], 1.6, 1, 'nk' if i % 2 else 'nn'))
    return a
CROWN = '''
 k.......kk.......k
 kk..k..knnk..k..kk
 knk.kk.knnk.kk.knk
 knkkknkknnkknkkknk
 knnknnknnnnknnknnk
 .knnnnnnkknnnnnnk.
 .knkknnkkkknnkknk.
 ..knnnnnkknnnnnk..
 ...kkkkkkkkkkkk...'''
def crowned(lit, t):                                             # the crown of the shadow: an edge of old light, more a level
    c = rows(-9, -47, CROWN)
    if not lit: return c
    g = {}
    for (x, y), v in c.items():
        if v == 'n':
            edge = c.get((x - 1, y)) == 'k' or c.get((x, y - 1)) == 'k'; g[x, y] = ('s' if x < 3 else 'o') if edge else 'u' if x < 4 else 'w'
        else: g[x, y] = v
    return put(g, {q: 'W' for q in glint(g, t, 'so', .2, 2)})
def head(d, eyes, tilt=0):
    o = {q: 'k' for q in poly([(-6, -41), (5, -41), (6, -35), (3, -30), (-4, -30), (-7, -35)])}
    if d == 'right': o.update({q: 'k' for q in poly([(4, -39), (8, -35), (7, -32), (2, -30)])})
    if eyes:
        E = rows(-5, -36, 'Wy....yW .yW..Wy.') if d != 'right' else rows(3, -36, 'yW .Wy')
        if eyes < 1: E = {q: c for q, c in E.items() if q[1] == -35}
        o.update(E)
    return o
def giant(d, t, walk, eyes=0, lit=False, reach=0., hem=None, arms=2):   # upright, his feet at 0, 42 high
    turns = 2 if walk else 1; s = lambda v: 1.6 * v * wave(t, turns, -.2 - .3 * v); f = round(wave(t, turns, -.3)); c = .5 + .5 * wave(t, turns, .3)
    R = [(9, -27), (12, -34), (17, -43 + f), (13, -42), (11, -46 + f), (8, -42), (4, -43)]
    if d == 'right': F = {q: 'k' for q in poly([(-2, -27), (-8, -30), (-13, -36), (-18, -43 + f), (-13, -43), (-11, -47 + f), (-8, -43), (-4, -44), (0, -36)])}
    else: F = {q: 'k' for q in poly([(-1 - x, y) for x, y in reversed(R)] + R)}
    for (x, y) in F:                                             # pleats and rim of the great collar
        a = math.atan2(-(y + 16), x + .5) / math.pi * 19; F[x, y] = 'n' if a % 1 < .33 else 'k'
        if any((x + p, y + q) not in F for p, q in ((-1, 0), (0, -1))) and y < -29: F[x, y] = 'u' if lit and x < 2 else 'w' if lit else 'b' if x < 0 else 'n'
    F = ink4(F); K = [(-25, -5, 4), (-21, -11, 10), (-11, -10, 9), (0, -14, 13)] if d != 'right' else [(-25, -6, 5), (-21, -10, 6), (-11, -11, 7), (0, -18, 8)]
    B = cloth(span(K, 0, s), folds(5), 1.5, (), hem)
    H = move(put(head(d, eyes), crowned(lit, t)), 0, 6); F = move(F, 0, 6); A = {}
    if d == 'right': H = move(H, 1, 0)
    if arms:
        if d == 'right': A = {} if arms == 1 else hand([(-3, -20), (6, -24), (15 + reach, -23 - reach + c)], c, -1)
        else: A = put(hand([(-11, -20), (-17, -13), (-14 + 2 * reach, -8 - 8 * reach + c)], c, 1), hand([(10, -20), (16, -13), (13, -8 - 3 * c)], 1 - c, -1, 'nnk') if arms > 1 else {})
    if d == 'up': H = {q: v for q, v in H.items() if q[1] < -33 or v in 'Wy'}
    return put(ink4(B), F, H, ink4(A)) if d != 'up' else put(F, ink4(A), ink4(B), {q: v for q, v in F.items() if q[1] < -22}, H)
def cast(t, reach):                                              # the plain outline that lies on the grass: crown, collar, cope, a hand that moves by itself
    o = {q: 'k' for q in poly([(-2, -17), (-2, -20), (-6, -22), (-8, -26), (-8, -31), (-8, -35), (-11, -46), (-6, -40), (-4, -47), (-2, -40), (0, -49), (2, -40), (4, -47), (6, -40), (11, -46), (8, -35), (8, -31), (8, -26), (6, -22), (2, -20), (2, -17)])}
    o.update({q: 'b' for q in o if -36 <= q[1] <= -34}); o.update({q: 'k' for q in poly([(-3, -17), (3, -17), (11, -15), (10, -8), (13, 0), (-13, 0), (-10, -8), (-11, -15)])})
    c = .5 + .5 * wave(t, 2, .2); return put(o, hand([(9, -14), (17, -12 - 2 * reach), (20, -16 - 10 * reach)], c, -1, 'kkk'), hand([(-9, -14), (-16, -11), (-15, -8)], 1 - c, 1, 'kkk'))
def lay(px, shear, sx, sy):                                      # the upright shadow laid on the grass, its edge a shade paler
    o = {}; xs = range(-CX + 1, W - CX - 1)
    for y in range(-FEET + 1, 1):
        Y = y / sy
        for x in xs:
            q = (round((x - shear * -Y) / sx), round(Y))
            if q in px: o[x, y] = 'n' if px[q] == 'b' or px[q] == 'n' and (q[0] + q[1]) % 3 else 'k'
    for (x, y) in list(o):
        if any((x + a, y + b) not in o for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))) and (x + y) % 2 and y > -20: o[x, y] = 'n'
    return o
GREY = dict(W='y', e='y', s='b', o='b', u='b', w='n', r='n', p='n', i='n', b='n', n='n', y='b', k='k')
def man(fr, level, t):                                           # what is left of him: his own face and cope without colour, the crown gone dull
    hd = {q: GREY[c] for q, c in headpx(fr).items()}; hd = {q: 'k' if headpx(fr)[q] == 'W' and level == 3 else c for q, c in hd.items()}
    C = {q: {'W': 'y', 's': 'y', 'o': 'b', 'u': 'b', 'r': 'k'}.get(c, 'n' if c in 'yb' else 'k') for q, c in set_l.cope(fr, 1, t).items()}
    if level > 1:                                                # the shadow climbs up his cope
        top = (-4, -7)[level - 2]
        for x, y in C:
            if y > top + 2 * math.sin(x * .9 + 2 * math.pi * t / N) + (x % 3 == 0): C[x, y] = 'k' if (x * 3 + y) % 11 else 'n'
    cr = {q: {'W': 'y', 's': 'u', 'o': 'w', 'u': 'w', 'r': 'k', 'i': 'k', 'p': 'k'}.get(c, c) for q, c in set_l.crown(fr, 1).items()}
    if fr.dir in ('down', 'right'): th = {q: {'y': 'b', 'r': 'k', 'i': 'k'}.get(c, 'n' if c != 'k' else c) for q, c in set_l.throat(fr).items()}
    else: th = {}
    return put(ink4(C), hd), put(th, cr)
WISP = ('.n.|nkn|.k.', '.k|kn|nk|.k', 'n.|kk|.n', '.k|k.|.n', 'k|n')
def dress(fr, level, t):
    q = _dress(fr, level, t) if fr.dir != 'left' else Look(*(mirror(p) for p in (lambda z: (z.body, z.behind, z.front, z.glow, z.ground))(_dress(at(fr.act, 'right', t), level, t))))
    for n in ('behind', 'glow', 'ground'): setattr(q, n, inside(getattr(q, n)))
    return finish(q)
def _dress(fr, level, t):
    d = fr.dir; walk = fr.act == 'walk'; body, front = man(fr, level, t); late = t - 2; back, glow, ground = {}, {}, {}
    T = t % N; look_ = 1 if (d != 'up' or 8 < T < 19) else 0
    if T in (20, 22) and d != 'up' or d == 'up' and T in (9, 18): look_ = .5
    if T == 21 and d != 'up': look_ = 0
    reach = max(0, wave(t, 1, -.25))
    if level == 1:
        g = lay(sway(cast(late, reach), lambda y: 1.5 * -y / 44 * wave(late, 4 if walk else 1)), .42, .95, .74); ground = {(-1 - x, y): c for (x, y), c in g.items()} if d == 'right' else g
    elif level == 2:
        cut = lambda u: 7 + 3 * math.sin(u * 17 + 2 * math.pi * t / N) + 2 * math.sin(u * 31)
        g = giant(d, late, walk, look_, False, reach, cut, 1); dx, dy = (5, 6) if d != 'right' else (-7, 6); back = {(x + dx, y + dy): c for (x, y), c in g.items()}
        P = poly([(-9, 1), (-3, -6), (dx - 10, -9), (dx + 11, -9), (dx + 14, -3), (9, 2), (0, 4)]) if d != 'right' else poly([(8, 2), (4, -6), (dx + 9, -9), (dx - 12, -9), (dx - 15, -2), (-6, 3)])
        ground = {q: 'k' for q in P}
        for x, y in P:
            if any((x + a, y + b) not in P for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))): ground[x, y] = 'n'
        X = [(dx - 11, -8, 0), (dx + 12, -9, 8), (dx + 4, -6, 16)]; back = put({q: c for q, c in sparks(t, X, 10, 9, 2, WISP).items()}, back)
        R = [(dx + 8, -13), (dx + 11, -10), (7, -9 + fr.bob)] if d != 'right' else [(dx - 1, -13), (dx - 4, -9), (-4, -9 + fr.bob)]
        h = put(stroke(R, 3.4, 2.4, 'bnk')); x, y = R[-1]
        for i in range(3): h = put(h, stroke([(x + i * 2 - 1, y), (x + i * 2 - 1, y + 2), (x + i * 2 - (i < 1), y + 4 - (i == 0) - (reach > .5 and i == 2))], 1.4, 1, 'nn'))
        front = put(front, {q: c for q, c in ink4(h).items()})
    else:
        bob = -1 if walk and (t - 2) % 6 in (2, 5) else 0
        g = giant(d, late, walk, look_, True, reach); dx, dy = (0, -1 + bob) if d != 'right' else (-7, -1 + bob); back = move(g, dx, dy)
        X = [(-16, -8, 0), (15, -12, 5), (-19, -20, 10), (17, -26, 14), (12, -4, 19)] if d != 'right' else [(-22, -8, 0), (-20, -18, 6), (-24, -4, 12), (4, -4, 18)]
        back = put(sparks(t, X, 11, 12, 3, WISP), back)
        P = [(x, y) for x in range(-24, 25) for y in range(-4, 7) if (x / 21) ** 2 + ((y - 0) / 4.6) ** 2 < 1 + .45 * math.sin(math.atan2(y, x) * 11 + 2 * math.pi * t / N)]
        ground = {(x + dx, y): 'k' if (x / 19) ** 2 + (y / 3.6) ** 2 < 1 else 'n' for x, y in P}
    return Look(body, back, front, glow, ground)
