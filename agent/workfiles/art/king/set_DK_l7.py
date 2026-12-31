# set_DK_l7.py: DK_l5 richer (the user 2026-12-31): the shadow is not behind him any more, it is the cape he wears
from parts6_DK_l6 import *
import set_DK_l6 as six
from set_DK_l3 import collar
from set_DK_l5 import OLD as OLDCROWN
NAME = 'the standing shadow, his cape'
LINE = 'A king of black smoke whose cape is his own shadow. It holds on to him, and it takes the gold out of his crown.'
LEVELS = ('A dark hand is the clasp of his cape, and the hem of it feels its way over the grass.', 'Its arms lie round his neck as a collar, and its crowned head looks over his shoulder and leans down to his ear.',
    'It stands up out of the cape, crowned with his gold. Then it shuts the cape over him: only two crowns are left and one pair of eyes.')
FLOATS = True
def val(K, y):                                         # a line down the cloth: keys (y, x)
    if y <= K[0][0]: return K[0][1]
    for (a, u), (b, v) in zip(K, K[1:]):
        if y <= b: return u + (v - u) * (y - a) / (b - a)
    return K[-1][1]
def panel(A, B, y0, hem, pat, sw=lambda y: 0, edge=None):      # cloth between two lines, its folds run down with it; hem(u) its lowest row; edge: a letter for the lowest row but one
    o = {}
    for y in range(y0, 14):
        l, r = round(val(A, y) + sw(y)), round(val(B, y) + sw(y))
        for x in range(l, r + 1):
            u = (x - l + .5) / (r - l + 1); h = hem(u)
            if y <= h: o[x, y] = edge if edge and h - 1.9 < y <= h - .9 and pat[min(len(pat) - 1, int(u * len(pat)))] != 'k' else pat[min(len(pat) - 1, int(u * len(pat)))]
    return o
CLASP = '''
..kkkkk..
.kbyybnk.
kbybbbnnk
kbkbknknk
kbkbknknk
.k.kbk.k.
...kkk...'''
HOLD = '''
...kkkkk..
..kbybbnk.
.kbbybbnnk
kbybkbbknk
kybkbbkknk
kyk.kbkbnk
.k.kybkbk.
...kkk.k..'''                                         # it lies on his breast from the shoulder on, the fingers go down across it
FIST = '''
.kkkk.
kbybnk
kbknkk
kbnbnk
.kkkk.'''
BIGEYES = {'full': 'Wy...........yW yWWy.......yWWy .yWWWy...yWWWy. ..byyy...yyyb..', 'half': '............... yWy.........yWy .yWWWy...yWWWy. ...byy...yyb...', 'slit': '............... ............... .yyb.......byy. ...yyy...yyy...', 'shut': '............... ............... .nn.........nn. ...nnn...nnn...'}   # the eyes in the back of the cape: steep, their inner corners low, a wide gap between them
SMALL = {'full': 'Wy....yW .yW..Wy.', 'half': '........ yWy..yWy', 'slit': '........ yy....yy', 'shut': '........ nn....nn'}
DULL = dict(o='u', u='w', w='n', s='o')
def head(d, x, y, level, look, t, hot=0):              # level 2: its crown is darker than his till his gold falls into it
    c = six.crown(d, level, x, y, t, hot); return over(rows(x - 6, y - 9, six.NAPE) if d == 'up' and level == 2 else six.face(d, x, y, look), {p: DULL.get(q, q) for p, q in c.items()} if level == 2 and hot < .3 else c)
def reach(m, u, x0, y0, far, t, ph):                   # a finger of the hem: it feels forward over the grass and draws back
    k = .5 + .5 * math.sin(TAU * (t / N + ph)); return ([(x0, y0 - 5), (x0 + m * 2, y0 - 1), (x0 + m * (3 + far * .5 * k), y0 + 1.4), (x0 + m * (4 + far * k), y0 + 2.4 - k)], 6, 1.1, .8, ph)
def cape(d, level, t, walk, b, look, k):               # levels 1 and 2: the cape on his own shoulders
    big_ = level == 2; sw = lambda y: (1.1 if walk else .5) * max(0, (y + 9) / 9) * math.sin(TAU * k * (t - 1) / N); z = 1.6 if big_ else 0; back, front = {}, {}
    if d == 'right':
        q = 8 if walk else 0; w = 1.2 * math.sin(TAU * k * t / N)
        L = [([(-5, -9 + b), (-9 - z, -5), (-12 - z - q * .6, -1 - q * .2), (-16 - z - q * 1.2, 2 - q * .3 + w)], 7, 1.4, 1.2, .1), ([(-4, -6), (-7, -2), (-9 - q * .7, 2), (-12 - z - q * 1.1, 5 - q * .2 - w * .3)], 7, 1.2, 1.2, .45)]
        back = mass([poly([(-3, -11 + b), (-7 - z, -7), (-10 - z, 0), (-2, 1), (0, -10 + b)])], L, t, k, 'bnkp', 1, [([(-4, -9), (-7, -4), (-10, 1)], 'n')])
        front = ink4(panel([(-11 + b, -5), (-7, -7), (0, -10 - z)], [(-11 + b, 0), (-7, -1), (0, -3)], -11 + b, lambda u: 1.4 + 1.2 * math.sin(u * 7 + TAU * k * t / N), 'bnnkkn', sw))
    elif d == 'down':
        for m in (-1, 1): back = over(back, mass([], [reach(m, 0, m * 9 - (m < 0), 0, 4 + z, t * k, .2 + .4 * (m > 0)), reach(m, 0, m * 5 - (m < 0), 2, 3 + z, t * k, .7 + .3 * (m > 0))], t, k, 'bnkp', 1))
        o = lambda m: [(-11 + b, m * 1 - (m < 0)), (-7, m * 3 - (m < 0)), (0, m * 5 - (m < 0))]; H = lambda m: [(-11 + b, m * 5 - (m < 0)), (-8, m * (7.5 + z * .5) - (m < 0)), (0, m * (10 + z) - (m < 0))]
        hem = lambda p: lambda u: 1.6 + 1.3 * math.sin(u * 6 + p + TAU * k * t / N)
        front = over(ink4(panel(H(-1), o(-1), -11 + b, hem(0), 'bnnkkn', sw)), ink4(panel(o(1), H(1), -11 + b, hem(2), 'bnkkkp', sw)))
    else:
        T = [reach(m, 0, x0, 2, f + z, t * k, p) for m, x0, f, p in ((-1, -9, 3, 0), (-1, -3, 1, .6), (1, 3, 2, .3), (1, 9, 4, .85))]
        if walk: T = [([(p[0][0], -3), (p[1][0], 1), (p[2][0], 5), (p[3][0], 9 + 1.5 * math.sin(TAU * k * t / N + i))], 7, 1.2, 1.3, .2 * i) for i, (p, *_) in enumerate(T)]
        F = [([(a, -10 + b), (a * 1.5 + sw(-5), -5), (a * 2.1 + sw(0), 0), (a * 2.4 + sw(2), 4)], c) for a, c in ((-4, 'b'), (-3, 'n'), (-1.2, 'n'), (1.4, 'n'), (2.4, 'n'), (4, 'p'))]
        front = mass([poly([(-5, -11 + b), (-9 - z * .6, -8 + b), (-11 - z, 1), (10 + z, 1), (8 + z * .6, -8 + b), (4, -11 + b)])], T, t, k, 'bnkp', 1, F)
        front.update(rows(-5, -7, SMALL[look]) if not big_ else rows(-8, -7, BIGEYES[look]))
    return back, front
def dress(fr, level, t):
    d, walk = fr.dir, fr.act == 'walk'; T = t % N; b = fr.bob; k = 4 if walk else 1; body, cr = man5(fr, level, t); return (one, two, three)[level - 1](fr, d, walk, T, b, k, body, cr)
def one(fr, d, walk, T, b, k, body, cr):
    g = 0 if walk else keys(T, (0, 0.), (5, 0.), (9, 1.), (11, .72), (13, 1.), (15, 1.), (20, 0.)); m = -1 if d == 'right' else 1
    look = 'slit' if walk else 'half' if 10 <= T <= 16 else 'slit' if T in (8, 9, 17, 18) else 'shut'; back, front = cape(d, 1, T, walk, b, look, k); far = {}
    if g > .12:                                        # one hand of it goes out over the grass, feels twice, and is drawn back
        P = [(m * 7, -3), (m * (8 + 5 * g), -5 - 2 * g), (m * (9 + 13 * g), 1 + g)]; far = limb(P, 'bnn', 4.4, 2., PLANT if m > 0 else turnover(PLANT), (4, 2) if m > 0 else (5, 2)) if g > .45 else ink4(stroke(P, 4.4, 1.6, 'bnn'))
    pull = 10 <= T <= 16 and not walk                  # it lies across his throat and tightens while the other hand is out
    grip = {'down': over(limb([(9, -8 + b), (7, -10 + b), (5, -9 + b)], 'bnn', 3.4, 3.), rows(-2 - pull, -10 + b, HOLD)), 'right': over(limb([(-7, -8 + b), (-5, -10 + b), (-3, -9 + b)], 'bnn', 3.4, 3.), rows(-6 + pull, -10 + b, turnover(HOLD))), 'up': {}}[d]
    bits = fly(T, 15, 9, [(m * 20, 1), (m * 23, 0), (m * 25, 3)], WISP) if not walk else fly(T, 2, 10, {'down': [(11, 0), (15, -6), (16, -12)], 'up': [(9, 6), (11, 11), (10, 16)], 'right': [(-18, 0), (-24, -2), (-30, 0)]}[d], WISP)
    body = put(body, cr) if d == 'up' else put(body, front, grip, smokehead(fr, T == 3), cr)
    return closed(Look(body, over(bits, far, back) if d != 'up' else {}, over(bits, far, front) if d == 'up' else {}, {}, pool(11, 3, T, m, 1)))
def two(fr, d, walk, T, b, k, body, cr):
    if d == 'up': cr = OLDCROWN(fr, 2, T)[1]
    sd = 1.; near = 0. if walk else keys(T, (0, 0.), (6, 0.), (8, -.3), (12, 1.), (17, 1.), (22, 0.)); dip = round(2 * near)     # it leans down to his ear, stays there, and rises again
    look = 'half' if walk or 9 <= T <= 18 else 'slit'; back, front = cape(d, 2, T, walk, b, look, k); lag = late(fr, T); q = 1 if d == 'right' else 0
    x = round(14 - 2 * near) if not q else round(-11 + 2 * near); y = -18 + dip + lag; hot = 1 - (T - 7) / 5 if 7 <= T < 12 else 0; e = 'slit' if near > .5 or T == 3 and not walk else 'open'
    up_ = poly([(x - 3, y - 1), (x - 7, y + 4), (3, -4), (12, 1), (21 + near, 2), (x + 7, y + 11), (x + 8, y + 5), (x + 6, y + 2), (x + 3, y + 1), (x + 3, y - 1)] if not q else [(x + 3, y - 1), (x + 5, y + 4), (0, -4), (-10, 1), (-19 + near, 2), (x - 5, y + 11), (x - 6, y + 5), (x - 4, y + 2), (x - 3, y + 1), (x - 3, y - 1)]); m = -1 if q else 1; neck = mass([up_], [], T, k, 'bnkp', 1, [([(x + m * 5, y + 6), (x + m * 4.5, y + 11), (m * 18, 0)], 'n'), ([(x + m * 2, y + 7), (x + m * 1.5, y + 11), (m * 14, 0)], 'n')])      # its neck, its shoulder and its back, bent over him
    h = over(neck, head(d, x, y, 2, e, T, hot))
    a = -11 + b; arms = {}
    if d == 'down': arms = over(limb([(7, a + 1), (5, a + 3), (1, a + 5)], 'nnk', 3.6, 2.6), limb([(-8, a + 1), (-6, a + 3), (-2, a + 5)], 'bnn', 3.6, 2.6), rows(-5, a + 4, CLASP))
    elif q: arms = limb([(-6, a + 1), (-3, a + 4), (2, a + 5)], 'bnn', 3.8, 2.6, CLASP, (2, 1)); arms = {p: c for p, c in arms.items() if p[0] < 7}
    else: arms = over(rows(-10, a, GRIP), rows(2, a, turnover(GRIP)))
    m = -1 if q else 1; S = {'down': ((-11, 0, -18, -2, -21, -9), (11, -1, 18, -4, 20, -12)), 'up': ((-11, 1, -18, 0, -21, -7), (11, 0, 18, -3, 20, -11)), 'right': ((-13, 0, -19, -3, -22, -10), (-12, 2, -20, 0, -26, -4))}[d]
    if walk: S = {'down': ((-11, -2, -17, -9, -18, -18), (11, -2, 17, -8, 19, -17)), 'up': ((-11, 5, -14, 10, -13, 17), (11, 5, 14, 11, 15, 17)), 'right': ((-19, -2, -25, -5, -31, -6), (-18, 3, -25, 2, -31, 4))}[d]
    torn = over(*(fly(T, t0, 10, [(p[0], p[1]), (p[2], p[3]), (p[4], p[5])], WISP) for t0, p in zip((9, 21), S)))
    gold = {}
    if near < .2 or walk: s = -1 if x < 0 else 1; gold = fly(T, 1, 6, [(s * 5 if not q else 1, -21 + b), (x - s * 1, y - 17), (x, y - 13)], GOLD[:4])
    if d == 'up': return closed(Look(put(body, cr), {}, over(torn, h, front, arms), gold, pool(13, 4, T, 0, 1)))
    return closed(Look(put(body, front, arms, smokehead(fr, T == 3), cr), over(torn, back, h) if not q else over(torn, h, back), {}, gold, pool(13, 4, T, m, 1)))
LINING = 'ybnnpkkkkkpnnbyb'
def three(fr, d, walk, T, b, k, body, cr):
    op = 1.35 + .15 * math.sin(TAU * 4 * T / N) if walk else keys(T, (0, 1.), (5, 1.), (8, 1.35), (11, 0.), (15, 0.), (16, .32), (17, .66), (18, 1.05), (19, 1.4), (21, .95), (22, 1.)); shut = op < .25
    if d == 'up': cr = OLDCROWN(fr, 3, T)[1]
    cr = six.pale(cr); lag = late(fr, T); s = math.sin(TAU * k * (T - 1) / N); lo = round(1.4 * max(0, 1 - op)); y = -21 + lag + lo; look = 'shut' if op < .5 else 'slit' if op > 1.25 else 'open'; w = max(0, op - 1) * 6; torn, front = {}, {}
    sw = lambda v: (1. if walk else .6) * s * max(0, (v + 10) / 10); hem = lambda p, h=2.4: lambda u: h - (3 * walk if d == 'down' else 0) + (2.4 if walk else 1.5) * math.sin(u * 7 + p + TAU * k * T / N); burst = not walk
    top = lambda x: move(collar(d, True), x, y + 18)
    if d == 'down':
        H = lambda m: [(v, m * a - (m < 0)) for v, a in ((-19 + lo, 6), (-16 + lo, 10), (-8, 12 + w * .7), (0, 14 + w), (4, 15 + w + 3 * walk))]; O = lambda m: [(v, m * a * min(op, 1.15) - (m < 0) + (op < .15) * m) for v, a in ((-19 + lo, 2), (-14, 7.4), (-6, 8.6), (0, 9.4 + walk * 1.5), (4, 10 + walk * 2))]
        lin = panel(H(-1), H(1), -19 + lo, hem(0, 1.4), LINING, sw); inner = {p: ('n' if c == 'b' else 'k' if c in 'ynp' else c) if p[1] < -15 else c for p, c in lin.items()}
        back = over(top(0), ink4(inner), head(d, 0, y, 3, look, T)); L = ink4(panel(H(-1), O(-1), -18 + lo, hem(0), 'bnnkkkny' if not shut else 'bnnkknkk', sw, 'b')); R_ = ink4(panel(O(1), H(1), -18 + lo, hem(2.5), 'bkknkkkp', sw, 'n')); front = over(R_, L)
        for m in (1, -1):
            hy = -8 + 2 * min(1, op) + b; hx = m * (9.6 * op + 2.2) if op > .3 else -m * 1.5; S = (m * 9 - (m < 0), -16 + lo); a = limb([S, (m * (13.5 + w * .8), -12), (hx, hy)], 'bnn' if m < 0 else 'nnk', 3.6, 2.6, FIST if m < 0 else turnover(FIST), (3, 2)); front = over(front, a)
        run = [(-7, -20 + b), (-9, y - 1), (-11, y - 6), (-7, y - 11)]; x = 0
    elif d == 'right':
        q = 9 if walk else 0; x = -4; F = [(-19 + lo, -1 + 4 * (1 - min(1, op))), (-10, lerp(9, -3.4, min(1.1, op))), (0, lerp(10, -5, min(1.2, op))), (4, lerp(10, -6, min(1.2, op)))]; B = [(-19 + lo, -9), (-10, -13 - w * .5 - q * .3 + 1.4 * s * walk), (0, -17 - w - q), (4, -19 - w - q * 1.2)]; X = [(-18, 1), (-10, 6), (0, 9 + w * .4), (4, 10)]
        back = over(top(1), ink4(panel(F, X, -17, hem(1, 1.2), 'kkkkpnnkb', sw)) if not shut else {}, head(d, x, y, 3, look, T)); front = ink4(panel(B, F, -18 + lo, hem(0, 2.4 - q * .1), 'bnnkkbnkkkny' if not shut else 'bnnkkbnkknkkkp', sw, 'b'))
        hx, hy = val(F, -8) - 1, -8 + b; front = over(front, limb([(-7, -15 + lo), (-9 + 6 * (1 - min(1, op)), -10), (hx, hy)], 'bnn', 3.8, 2.6, FIST, (3, 2))); run = [(-7, -20 + b), (x - 5, y - 1), (x - 8, y - 6), (x - 5, y - 11)]
    else:
        x = 8; lk = 'half' if walk or op < .9 and 9 <= T <= 11 or T in (17, 18) else 'full' if shut else 'shut' if T in (7, 8) else 'slit' if T in (20, 21, 22) else 'half'; z = w * .7 - 2.4 * (1 - min(1, op))
        e = 4 if walk else 0; TT = [([(a, -3), (a * 1.12, 1), (a * 1.2 + s, 3 + e * .6), (a * 1.35 + 1.6 * s, h + e * 1.6)], 8, 1.4, 1.2, i * .21) for i, (a, h) in enumerate(((-9, 6), (-2, 6), (6, 7), (14, 5)))]
        FF = [([(8 + a * .5, y + 3), (6 + a, -11), (4 + a * 1.35 + sw(-3), -3), (3 + a * 1.5 + sw(2), 5)], c) for a, c in ((-8, 'b'), (-7, 'n'), (8, 'p'), (7, 'n'))] + [([(3, -13), (3, -9), (2, -5)], 'n'), ([(-4, 0), (-2, 3), (-3, 6)], 'n'), ([(10, 0), (8, 3), (10, 6)], 'n')]
        front = over(mass([poly([(x - 4, y + 1), (x - 9, y + 5), (-3, -11 + b), (-9, -9 + b), (-11 - z, -2), (-13 - z, 2), (18 + z, 2), (17 + z, -4), (18, -10), (x + 9, y + 5), (x + 4, y + 1)])], TT, T, k, 'bnkp', 1, FF), top(x), head(d, x, y, 3, look, T), rows(-4, -7, BIGEYES[lk]), rows(-10, -11 + b, GRIP))
        run = [(-4, -21), (-3, -26), (x - 9, y - 11), (x - 5, y - 10)]
    if not walk:                                       # when it opens again the air throws shreds out, one after the other, never the same way
        for t0, m, u, v in ((17, -1, 13, -5), (18, 1, 14, -9), (19, -1, 8, 2)): torn.update(fly(T, t0, 9, [((x if d == 'up' else 0) * .5 + m * 13, -6 + v * .5), (m * (13 + u * .6), -8 + v), (m * (13 + u), -4 + v)], SHRED))
    else: torn = over(*(fly(T, t0, 9, L, WISP) for t0, L in zip((2, 13), {'down': [[(14, -4), (19, -11), (20, -20)], [(-14, -3), (-20, -9), (-22, -18)]], 'up': [[(17, 5), (20, 10), (19, 18)], [(-12, 6), (-14, 11), (-12, 18)]], 'right': [[(-24, -4), (-28, -7), (-32, -6)], [(-17, -12), (-24, -16), (-32, -13)]]}[d])))
    glow = {} if shut and d != 'up' else stream([(i, j) for i, j in run], T); lit = over(grasslight(-25 if d != 'right' else -3, 0 if d != 'right' else 1, op > 1.1), grasslight(23 if d != 'right' else -1, 1 if d != 'right' else -2, op > 1.1, -1)) if op > .55 and d != 'up' else {}; ground = over(lit, pool(14, 4, T, 0 if d == 'down' else 2 if d == 'up' else -4, 0))
    if d == 'up': return closed(Look(put(body, cr), {}, over(torn, front), glow, ground))
    if op > .8: body = {p: 'y' if c == 'b' and p[1] > -11 else c for p, c in body.items()}
    look = 'n..n' if T in (1, 7) else 'Wy.yW' if 2 <= T <= 6 else ''      # a pair of eyes opens in a fold of the cape and shuts again
    if walk: look = 'n..n' if T in (6, 15) else 'Wy.yW' if 7 <= T <= 14 else ''
    if look: ex = 10 if d == 'down' else -14; front = over(front, {p: 'k' for p in poly([(ex - 1, -7), (ex + 5, -7), (ex + 5, -3), (ex - 1, -3)]) if p in front and front[p] != 'k' and all((p[0] + i, p[1]) in front for i in (-1, 1))}, rows(ex + (look[0] == 'n'), -5, look))
    if shut and d == 'down': cr = move(cr, 0, 1); gaze = rows(-4, -12, six.EYES['wide' if 13 <= T <= 14 else 'slit']) if T > 11 else {}
    elif shut: cr = move(cr, 0, 1); gaze = rows(3, -13, six.SEYES['wide' if 13 <= T <= 14 else 'slit']) if T > 11 else {}
    else: gaze = {}
    return closed(Look(body, over(torn, back), over(front, gaze, cr), glow, ground))
dress = left_of(dress)
