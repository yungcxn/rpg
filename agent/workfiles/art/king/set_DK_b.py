# set_DK_b.py: the mourner: a black veil from the crown to the ground, a pale face guessed behind it, the violet sash the one colour left
from parts_a import *
import set_b
NAME = 'the mourner'
LINE = 'The same prince, long after: the tall crown gone to cold silver, a black veil falling from it to the ground, his face a guess behind it. He does not walk, he glides, and the violet sash is the only colour he has left.'
LEVELS = ('The veil hangs close and still, the sash shows dimly through it.',
    'Pale hands folded over the veil, a lace hem that drags behind him, the sash end trails out from under it.',
    'The wind has the veil: it stands off him in one long torn sweep, his eyes are open behind it; dusk coloured petals fall and the grass withers where he was.')
K2 = 2 * math.pi
def crown(lv, t, d):
    px = rows(-7, 0, set_b.CROWN[lv]); px = swap(px, 'Wsoui', 'Wybnp')
    if d == 'up': px = {p: 'n' if c == 'p' else c for p, c in px.items()}
    g = glint(px, t, 3, {1: 1.3, 2: 1.3, 3: 1.6}[lv], 1 + (lv > 1), 'ybn'); return {p: {'y': 'W', 'b': 'y', 'n': 'b'}[px[p]] if c != px[p] else c for p, c in g.items()}
FACE = '''
.AAAAAB.
AAAAAABB
AkkAAkkB
BkeAAekC
BAABAABC
.BAAAAB.
..CkkkC.
..BAAC..'''
SFACE = '''
.CBAAA
.CBAAA
CBBAkk
CBBAke
.CBAAAA
.CBBAA
..CBAk
..CBAA
...CB.'''
def face(g, lv): return {p: dict(zip('ABCe', {1: 'bnnk', 2: 'ybnn', 3: 'Wybi'}[lv])).get(c, c) for p, c in g.items()}
def veil(lv, t, d, walk):
    f = 4 if walk else 1; w = lambda a, b=0.: math.sin(K2 * (t / N * f) + a) + b; y0 = -16
    if d in ('down', 'up'):
        y1 = 1 if d == 'down' else {1: 4, 2: 5, 3: 4}[lv]
        L = {1: ((-16, -5), (-10, -5), (-8, -6), (-5, -6), (1, -9), (4, -10)), 2: ((-16, -5), (-10, -5), (-8, -7), (-4, -7), (1, -11), (5, -11)), 3: ((-16, -5), (-10, -5), (-8, -7), (-3, -7), (1, -9), (5, -10))}[lv]
        R = {1: ((-16, 4), (-10, 4), (-8, 5), (-5, 5), (1, 8), (4, 9)), 2: ((-16, 4), (-10, 4), (-8, 6), (-4, 6), (1, 10), (5, 10)), 3: ((-16, 4), (-12, 4), (-9, 8), (-6, 13), (-2, 17), (3, 15), (7, 9))}[lv]
        px = drape(y0, y1, L, R, {1: 'bnkkknkkkkkknkkkkkkk', 2: 'bnkkkknkkkkknnkkkknkkkkk', 3: 'bnkkknkkkkknkkkkknnkkkkknnkkkkkk'}[lv])
        hem = (lambda x: y1 - (abs(x + .5) > 6) * (lv < 3)) if lv < 3 else (lambda x: y1 if x < 4 else y1 - (x - 4) * .42 + 1.4 * math.sin(K2 * t / N * f - x * .55) - (x % 5 == 0) * 2 - (x % 5 in (1, 4)) * 1)
    else:
        n = {1: -8, 2: -14, 3: -23}[lv] - 3 * walk; y1 = 1
        L = {1: ((-16, -6), (-10, -4), (-6, -5), (1, n)), 2: ((-16, -6), (-10, -4), (-7, -6), (-3, -8), (1, n)), 3: ((-16, -6), (-12, -5), (-9, -10), (-7, -17), (-4, n), (1, n + 5))}[lv]
        px = drape(y0, y1, L, ((-16, 4), (-14, 5), (-11, 5), (-9, 3), (-5, 3), (1, 5)), {1: 'nkkbkkkknkkkkkk', 2: 'nkkknkkkbkkkkknkkkkk', 3: 'nkkkknnkkkkkknkkkkknnkkkbkkkkkkk'}[lv])
        hem = (lambda x: 1) if lv < 3 else (lambda x: 1 if x > -6 else 1 + (x + 6) * .1 + 1.3 * math.sin(K2 * t / N * f + x * .5) - (x % 5 == 0) * 2 - (x % 5 in (1, 4)) * 1)
    px = {(x, y): c for (x, y), c in px.items() if y <= hem(x)}; s = set(px)
    low = [(x, y) for x, y in s if (x, y + 1) not in s and y > -9]
    for x, y in low:                                                     # the lace: a light scallop along the hem
        px[x, y] = 'b' if lv > 1 and x % 3 else 'n' if x % 2 else 'k'
        if lv > 1 and x % 3 == 0 and (x, y - 1) in s: px[x, y - 1] = 'b'
    a = {1: .6, 2: .9, 3: 1.1}[lv] * (1.3 if walk else 1)
    return rowshift(px, lambda y: a * w(-y * .38) * min(1, max(0, (y + 9) / 8)))
def sash(px, lv, d):                                                     # over the shoulder to the hip, seen through the cloth: the folds stay dark across it
    for (x, y), c in list(px.items()):
        if not (-6 if d == 'right' else -9) <= y <= -2: continue
        u = {'down': x + (y + 9) * 1.15 - 4, 'up': x - (y + 9) * 1.15 + 5, 'right': x + (y + 9) * .75 - 2}[d]
        if 0 <= u < 3: px[x, y] = 'n' if c in 'nb' and lv < 3 else 'i' if lv == 3 and u < 1 else 'p'
    return px
HANDS = '..kkk..\n.kABBk.\n.kBAAk.\n..kBk..\n...k...'
def petals(t, d, walk, lv):                                              # level 3: they come off the sash, turn over and lie down
    px = {}; vx, vy = SPEED[d] if walk else (0, 0)
    for i in range(3):
        a = (t + i * 8) % N
        if a > (4 if walk else 15): continue
        x0, y0 = dict(down=((9, -8), (14, -7), (-9, -7)), up=((9, -8), (14, -7), (-9, -7)), right=((-11, -9), (-16, -8), (-8, -5)))[d][i]
        x = round(x0 - vx * .6 * a + (0 if walk else 2 * math.sin(a * .7) + a * .25)); y = round(min(3, y0 + a * .8 - vy * .4 * a))
        px.update(rows(x, y, ('ip\n.p', 'ipn', '.i\npn', 'pp\n.n')[a // 2 % 4] if a < 13 else 'pn'))
    return clip(px)
TUFT = ('..s..\nu.u.w\nu.uww\n.uww.', '.s.u\nu.uw\n.uww', 'u.w\nuww')
def withered(t, d, walk):                                                # level 3: dead grass round the hem, and behind him where he went
    px = {}
    for i, (x, y) in enumerate(((-15, 0), (-10, 4), (13, 3), (4, 5), (19, 0)) if d != 'up' else ((-15, 1), (-13, 6), (13, 7), (17, 2), (-3, 10))):
        if not walk: px.update(rows(x - (d == 'right') * 3 * (x > 5), y, TUFT[i % 2]))
    if walk:
        vx, vy = SPEED[d]
        for i in range(4):
            T = 6; a = (t + i * 3) % T; g = (-9, 8, -3, 5)[i]
            x, y = (g - vx * a, 4 - vy * a) if d == 'up' else (g * 1.4, -2 - vy * a) if d == 'down' else (-8 - vx * a, (-1, 3, 1, 4)[i])
            if d == 'down' and a > 1: continue
            px.update(rows(round(x), round(y), TUFT[a // 2]))
    return clip(px)
def dress(fr, lv, t):
    if fr.dir == 'left':
        q = dress(at(fr.act, 'right', t), lv, t); return Look(mirror(q.body), mirror(q.behind), mirror(q.front), mirror(q.glow), mirror(q.ground))
    d, walk = fr.dir, fr.act == 'walk'; h = len(set_b.CROWN[lv].split()); up = {1: 0, 2: 0, 3: 2}[lv]
    cr = move(crown(lv, t, d), -1 if d == 'right' else 0, -14 - h)
    v = sash(veil(lv, t, d, walk), lv, d)
    if d == 'down': v.update(face(rows(-4, -14, FACE), lv))
    if d == 'right': v.update(face(rows(-3, -14, SFACE), lv))
    fold = {(-3 + (y + 14) // 3, y): 'k' if lv == 1 else 'n' for y in range(-14, -6)} if d == 'down' and lv < 3 else {}
    v.update(fold); v = inked(v); front = {}; behind = {}; g = {}
    if lv > 1 and d != 'up': front.update(face(rows(-4 if d == 'down' else 1, -5, HANDS if d == 'down' else '.kkk\nkAAk\n.kBk\n..k.'), lv))
    if lv > 1:                                                           # the sash end, let out from under the veil
        n = {2: 15, 3: 23 if d == 'right' else 16}[lv]; f = 4 if walk else 2; tone = 'ppn' if lv == 2 else 'ipn'
        at_ = lambda i: (-i, (.12 if lv == 2 else -.02 if d != 'right' else .08) * i + 1.6 * min(1, i / 6) * math.sin(K2 * t / N * f - i * .5))
        T = ribbon(n, at_, lambda i: 3 if i < n - 2 else 2, tone); T = inked({p: 'p' if c == 'n' and p[0] < 5 - n else c for p, c in T.items()})
        if d == 'up' and lv == 2: T = mirror(T)
        T = move(T, {'down': -6, 'up': 6 if lv == 2 else -6, 'right': -9 if lv == 2 else -3}[d], -3 if lv == 2 else -5)
        if d == 'right' and lv == 3: front.update(T)
        else: behind = T
    if lv == 3: g = petals(t, d, walk, lv)
    q = Look(v, behind, {**front, **cr}, g, withered(t, d, walk) if lv == 3 else {})
    return seal(q)
