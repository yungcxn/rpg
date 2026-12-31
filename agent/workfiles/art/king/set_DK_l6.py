# set_DK_l6.py: DK_l5 richer (the user 2026-12-31): the three levels are the standing up of the shadow
from parts6_DK_l6 import *
NAME = 'the standing shadow, it gets up'
LINE = 'A king of black smoke whose shadow gets up from the grass, level by level, and takes the gold out of his crown.'
LEVELS = ('The shadow lies on the grass. Its head and one arm have come up beside him, and it pulls.', 'It is up to the waist and holds on to his shoulder. Smoke runs off it back to the ground, drops of gold climb into its crown.',
    'It stands behind him in a coat of torn smoke, his gold runs up into its burning crown. Then it bends down over him and lays both hands on him.')
FLOATS = True
FACE = '''
...kkkkkk...
..knnkkkkk..
.knkkkkkkkk.
kkkkkkkkkkkk
kkkkkkkkkkkk
kkkkkkkkkkkk
kkkkkkkkkkkk
.kkkkkkkkkk.
..kkkkkkkk..
...kkkkkk...'''
SIDE = '''
...kkkkkk..
..knnkkkkk.
.knkkkkkkkk
kkkkkkkkkkk
kkkkkkkkkkk
kkkkkkkkkkk
kkkkkkkkkkk
.kkkkkkkkk.
..kkkkkkk..
...kkkkk...'''
EYES = {'open': 'Wy....yW .yW..Wy.', 'slit': '........ .yW..Wy.', 'wide': 'Wy....yW WWy..yWW .y....y.', 'shut': '........ .n....n.'}
SEYES = {'open': '.yW Wy.', 'slit': '... yWy', 'wide': '.yW yWW .y.', 'shut': '... nn.'}
def face(d, x, y, look):                               # its head by the middle of its chin
    if d == 'up':                                      # from behind: the pleats of the collar run up into the crown
        o = rows(x - 6, y - 9, FACE); o.update({q: 'n' for a in (-4, -1, 2) for q in {(round(i), round(j)) for i, j in curve([(x + a * .5, y + 1), (x + a * .8, y - 3), (x + a * 1.2, y - 7)], 9)} if q in o}); return o
    if d == 'right': return over(rows(x - 6, y - 9, SIDE), rows(x + 1, y - 6, SEYES[look]))
    return over(rows(x - 6, y - 9, FACE), rows(x - 4, y - 6, EYES[look]))
CROWN2 = '''
......kk......
.k...kook...k.
kuk.kouuuk.kwk
kukkkouuukkwwk
kuuukouwuuwuwk
.kuuuuuuuwwwk.
.kwnwuwnwuwnk.'''
CROWN3 = '''
.....kssk.....
k....ksok....k
sk..kssook..ko
ssk.ksWook.kou
ksskssWoookouk
ksssssssooooik
.kssssooooouk.
.kuwsuwouwuwk.'''.replace('i', 'u')
S2 = '''
.....kk....
.k..kook.k.
kukkouuukwk
kukkouuuwwk
kuuouwuuuwk
.kuuuuuwwk.
.kwnwuwnwk.'''
S3 = '''
.....kssk..
k....ksok.k
sk..kssookk
sskkksWooko
ksssssWooou
ksssssooouk
.kssssoouk.
.kuwsuwuwk.'''
def crown(d, level, x, y, t, hot=0):                   # its crown on that head, by the same middle
    g = {('f', 2): CROWN2, ('f', 3): CROWN3, ('r', 2): S2, ('r', 3): S3}['r' if d == 'right' else 'f', level]; h = len(g.split()); c = rows(x - 7 + (d == 'right'), y - 8 - h + 1, g)
    if level == 2 and hot: c = {p: {'u': 'o', 'w': 'u', 'o': 's', 'n': 'w'}.get(q, q) if p[1] > y - 8 - 7 * hot else q for p, q in c.items()}
    if level == 3: c = over(c, glint(c, t, 'so', .1, 2))
    return c
def ruff(d, x, y, t, turns, level=3, back=(0, 0)):     # the great collar of DK_l5, torn: it stands up behind its head and its upper edge licks like smoke
    s = lambda p, a: a * math.sin(TAU * (turns * t / N + p)); u, v = back; T = []; F = []; O = []
    P = [(m, a, h, r, p + (m > 0) * .4) for m in ((-1, 1) if d != 'right' else (-1,)) for a, h, r, p in ((8.5, -14, 5, 0), (12, -10, 5, .3), (11.5, -4, 4, .6))] if level == 3 else [(1, 8, -12, 4.4, .4), (1, 10.5, -7, 4.4, .7)] + ([(-1, 8, -8, 4, 0)] if d != 'right' else [])
    if level == 2 and d == 'right': P = [(-1, 8, -13, 5, .4), (-1, 11.5, -8, 5, .7)]
    for m, a, h, r, p in P:
        q = [(x + m * 2, y + 4), (x + m * a * .6, y + h * .2 + 1), (x + m * (a - .6) + u * .5, y + h * .65 + v * .5), (x + m * (a + .4 + s(p, 1.)) + u, y + h + s(p + .3, .9) + v)]; T.append((q, r, 1.4, .5, p)); F.append(([(i - m * .5, j + 1) for i, j in q[:3]], 'n' if m < 0 or d == 'up' and level == 3 else 'p'))
    return mass([poly([(x - 6, y - 4), (x + 5, y - 4), (x + 6, y + 6), (x - 7, y + 6)])], T, t, turns, 'bnkp', 1, F)
def dress(fr, level, t):
    d, walk = fr.dir, fr.act == 'walk'; T = t % N; b = late(fr, t); k = 4 if walk else 1; body, cr = man5(fr, level, t); return (one, two, three)[level - 1](fr, d, walk, T, b, k, body, cr)
def push(px, dy, low=-3): return {(x, y + (dy if y < low else 0)): c for (x, y), c in sorted(px.items(), key=lambda q: q[0][1])} if dy else px
def spill(d, m, t, k, x0, x1, y1=1):                    # level 1: what still lies on the grass, from his feet to where it comes up
    o = band([(0, 0), (m * x0 * .5, 2.5), (m * x0, 2), (m * x1, y1)], 6, 11, t, .8, k, .2); return {p: 'n' if (p[0], p[1] - 1) not in o and p[0] % 7 < 5 else 'k' for p in o}
LOW = '''
...kkkkk...
..kbbbnnk..
.kbnnkkkkk.
kbnkkkkkkkk
kbnkkkkkkpk
kbkkkkkkkpk
knkkkkkkkpk
.kkkkkkkkk.
.kkkkkkkkk.
..kkkkkkk..
...kkkkk...'''
LOWSIDE = '''
...kkkkk..
.kkbbnnkk.
kbbnnkkkkk
kbnkkkkkkk
kbkkkkkkkk
kbkkkkkkkk
knkkkkkkkk
.kkkkkkkk.
..kkkkkkk.
...kkkkk..'''
SLITS = {'narrow': 'y......y .yW..Wy.', 'glare': 'y......y .WW..WW.', 'shut': '........ .n....n.'}
SLIT = {'narrow': '...y yWW.', 'glare': '...y .WW.', 'shut': '.... .nn.'}
CLAW = '''
...kkkkk...
..kbbnnnk..
.kbbnnnnnk.
.kbnbnknnk.
kbnkbnknknk
kbk.kbk.knk
kbk.kbk.kbk
.k..kbk..k.
.....k.....'''                                        # a hand on the grass, its three long fingers forward
def one(fr, d, walk, T, b, k, body, cr):               # it creeps: the head low between the shoulders, one long arm goes out ahead and pulls the rest after it
    m = -1 if d == 'right' else 1; s = math.sin(TAU * 4 * T / N); w = lambda p, a=1.1: a * math.sin(TAU * (k * T / N + p))
    if walk: up, far, heave = max(0, s), .5 + .5 * math.cos(TAU * 4 * T / N), .5 - .5 * s
    else: up = keys(T, (0, 0.), (5, 0.), (8, 1.), (9, .8), (10, 0.)); far = keys(T, (0, 0.), (6, 0.), (8, .4), (10, 1.), (18, 1.), (22, 0.)); heave = keys(T, (0, 0.), (7, 0.), (9, -.4), (13, 1.), (17, 1.), (22, 0.))
    look = 'narrow' if walk or T < 9 or T > 18 else 'glare' if T > 9 else 'shut'
    X = {'down': 17, 'up': 17, 'right': -19}[d]; h = round(3 * heave); x, y = X, -9 - h; o = lambda *L: [(x + i, y + j) for i, j in L]
    trail = {'down': [(X + 5, -1), (X + 9, -5 + w(0)), (X + 11, -10)], 'up': [(X, 2), (X + 1, 8 + w(0)), (X - 1, 15)], 'right': [(X - 3, 1), (X - 8, 3 + w(0)), (X - 12, 1)]}[d] if walk else [(X + m * 4, 2), (X + m * 7, 4), (X + m * (10 + w(0)), 4)]
    back = o((-3, -1), (-7, 1), (-9, 4)) + [(X - 8, -3), (X - 10, 3), (X + 10, 3), (X + 8, -3)] + o((10, 5), (10, 2), (7, 0), (2, -1)) if d != 'right' else o((2, -2), (-3, -1), (-7, 2)) + [(X - 9, -3), (X - 11, 3), (X + 9, 3), (X + 6, -3)] + o((7, 3), (6, -1))
    bust = mass([poly(back)], [(trail, 5.5, 1., .6, .1)] if d != 'up' or not walk else [], T, k, 'bnkp', 1, [] if d == 'right' else [([(x - 4, y + 4), (x - 5, y + 8), (X - 4, 1)], 'n'), ([(x + 4, y + 4), (x + 5, y + 8), (X + 4, 1)], 'n')])
    head = over(rows(x - 5, y - 8, LOW), {} if d == 'up' and (walk or look == 'narrow') else rows(x - 4, y - 3, SLITS[look])) if d != 'right' else over(rows(x - 2, y - 8, LOWSIDE), rows(x + 3, y - 3, SLIT[look]))
    S = o((7, 3) if d != 'right' else (-2, 4))[0]
    if d == 'right': E = (lerp(-19, -15, far) - 2 * up, lerp(0, -8, far) - h * .5 - 5 * up); H = (lerp(-10, -4, far), lerp(2, 4, far) - 8 * up)
    elif d == 'down': E = (28.5, lerp(-10, -8, far) - h * .8 - 5 * up); H = (lerp(26, 27, far), lerp(1, 5, far) - 6 * up)
    else: E = (28.5, -11 - h * .6 - 4 * up); H = (lerp(26, 27, far), lerp(0, -3, far) - 5 * up)
    arm = limb([S, ((S[0] + E[0]) / 2, (S[1] + E[1]) / 2 - 1.5), E, H] if d != 'right' else [S, E, H], 'bnn', 4.2, 2.2, CLAW, (5, 1))
    if d != 'right': arm = over(limb([o((-7, 4))[0], (X - 10, -3 - h * .5), (X - 7, 1 + 2 * (walk and s < 0))], 'nnk', 3.6, 2.4, CLAW.replace('b', 'n').replace('nnn', 'nnk'), (5, 1)), arm)
    drip = lambda t0, x0, y0: fly(T, t0, 7, [(x0, y0), (x0 + m, y0 + 4), (x0 + m, 4)], DROP)
    drops = {} if walk else over(drip(12, X + (11 if m > 0 else -9), -4), drip(17, X - m * 11 if d != 'right' else X + 13, -3))
    return closed(Look(put(body, cr), {}, over(bust, head, arm, drops), {}, spill(d, m, T, k, 12, 20)))
def two(fr, d, walk, T, b, k, body, cr):
    m = -1 if d == 'right' else 1; u = keys(T, (0, 0.), (5, -1.), (8, 3.), (15, 3.), (20, 0.)) if not walk else 1.4 + b; press = not walk and 7 <= T <= 15
    if press: body, cr = push(body, 1), move(cr, 0, 1)
    if d == 'up': cr = OLDCROWN(fr, 2, T)[1]; cr = move(cr, 0, 1) if press else cr
    X, Y, G = {'down': (9, -21, (5, -11)), 'up': (11, -19, (-5, -11)), 'right': (-8, -21, (-3, -11))}[d]; x, y = round(X), round(Y - u + 1); e = {'down': -4, 'up': 4, 'right': 0}[d] if walk else 0; z = 6 if walk and d == 'right' else 0
    run = [([(x + m * 5, y + 5), (x + m * 8, y + 12), (x + m * 8, -3), (x + m * (13 + z), 2 + e)], 5, 1.4, 1.4, .1), ([(x + m * 2, y + 12), (x + m * 4, -4), (x + m * 6, 2), (x + m * (9 + z), 5 + e)], 6, 1.2, 1.2, .6)]
    if d != 'right': run = [([(x + 4, y + 6), (x + 7, y + 13), (x + 8, -1), (x + 11, 3 + e)], 9, 1.4, 1.2, .1)]
    torso = mass([poly([(x - 5, y + 1), (x - 8, y + 5), (x - 5, y + 10), (x - 5, -3), (x - 7, 2), (x + 6, 2), (x + 4, -3), (x + 4, y + 10), (x + 7, y + 5), (x + 4, y + 1)])], run, T, k * 2, 'bnkp' if d == 'right' else 'bnkn', 1, [([(x + m * 2, y + 6), (x + m * 3, -8), (x + m * 5, 0)], 'n')])
    hot = 0
    for t0 in (2, 13): a = (T - t0 - 9) % N; hot = max(hot, 1 - a / 5 if a < 5 else 0)
    look = 'slit' if press else 'shut' if T == 18 and not walk else 'open'
    fig = over(torso, warmed(ruff(d, x, y, T, k * 2, 2), x, y - 11, 11 * hot), face(d, x, y, look), crown(d, 2, x, y, T, hot))
    far = limb([(x - 6, y + 6), (x - 11, y + 12 + .4 * u), (x - 12, 0)], 'bnn', 4.2, 2.4, CLAW, (5, 1)) if m < 0 else limb([(x + 7, y + 6), (x + 12.4, y + 11 + .4 * u), (23, 1)], 'nnp', 4.2, 2.4, CLAW, (5, 1))      # it leans on this arm: close to the body, no gap between
    if walk: far = limb([(x - 6, y + 6), (x - 11, y + 11), (x - 11 + round(1.6 * math.sin(TAU * 4 * T / N)), y + 16)], 'bnn', 4.2, 2.6, CLAW, (5, 1)) if m < 0 else limb([(x + 7, y + 6), (x + 12, y + 12), (x + 11 + round(1.2 * math.sin(TAU * 4 * T / N)), y + 17)], 'nnp', 4.2, 2.6, CLAW, (5, 1))
    gx, gy = G; gy += (1 if press else 0) + fr.bob; S = (x - m * 7, y + 6) if d == 'up' else (x + m * 3, y + 7) if d == 'down' else (x - 1, y + 8)
    near = limb([S, ((S[0] + gx) / 2 - (3 if d != 'down' else -5), (S[1] + gy) / 2 - 1), (gx, gy - 1)], 'bnn', 3.6, 2.4, GRIP if d != 'down' else turnover(GRIP), (3, 1) if d != 'down' else (4, 1))
    c0 = -7 if d != 'right' else 5; way = {'down': [(-5, -21), (-12, -27), (x - 13, y - 13), (x - 2, y - 12)], 'up': [(-5, -21), (-10, -27), (x - 13, y - 13), (x - 2, y - 12)], 'right': [(4, -21), (11, -26), (x + 11, y - 14), (x + 1, y - 12)]}[d]
    shed = over(fly(T, 6, 10, [(x + m * 10, y + 5), (x + m * 14, y + 14), (x + m * 13, 2)], WISP), fly(T, 17, 10, [(x + m * 9, y + 7), (x + m * 12, y + 15), (x + m * 17, 4)], WISP)) if not walk else fly(T, 3, 10, {'down': [(x + 9, y + 8), (x + 15, y + 6), (x + 19, y - 2)], 'up': [(x + 9, y + 8), (x + 13, y + 16), (x + 15, 12)], 'right': [(x - 9, y + 8), (x - 16, y + 9), (x - 23, y + 6)]}[d], WISP)
    gold = over(*(fly(T, t0, 9, way, GOLD) for t0 in (2, 13))); ground = pool(13, 4, T, X, 1)
    if d == 'up': return closed(Look(put(body, cr), {}, over(far, shed, fig, near), gold, ground))
    return closed(Look(put(body, cr), over(far, shed, fig), near, gold, ground))
def pale(cr):                                          # his crown when the gold is gone out of it: dull, a little light on the near points only
    x0 = min((x for x, _ in cr), default=0); y0 = min((y for _, y in cr), default=0); return {(x, y): {'W': 'W' if x < x0 + 5 and y < y0 + 3 else 'y', 'y': 'b' if x > x0 + 4 else 'y', 'b': 'n'}.get(c, c) for (x, y), c in cr.items()}
NAPE = '''
...kkkkkk...
..kbbnnkkk..
.kbbnnnkkkk.
kbbnnnkkkkkk
kbnnnkkkkkpk
kbnnnkkkkkpk
kbnnkkkkkkpk
.kbnnkkkkpk.
.kknnkkkkkk.
..kknnkkkk..'''
LAID = '''
..kkkkk..
.kbybnnk.
kbybbnnnk
kbkbkbknk
kbkbkbknk
kbkbknknk
kykbk.k.k
.k.k.....'''                                         # a hand laid on his shoulder from above, its fingers hang down over his chest
def back_(X, x, y, T, k, s, e, walk):                  # it from behind: a neck, two shoulders, a waist, three broad tongues of torn coat
    w = lambda p: math.sin(TAU * (k * T / N + p)); L = [([(X - 4, -9), (X - 6, -3), (X - 8 + w(0) * .8 + s, 2 + e * .5), (X - 11 + w(.1) + 2 * s, 4 + e)], 12, 3., .7, 0), ([(X + 4, -9), (X + 6, -3), (X + 9 + w(.4) * .8 + s, 1 + e * .5), (X + 14 + w(.5) + 2 * s, 4 + e * .9)], 12, 2.4, .7, .4), ([(X + 1, -9), (X + 1, -2), (X + 2 + w(.7) * .7 + s, 2 + e * .7), (X + 4 + w(.8) + 2 * s, 5 + e * 1.5)], 13, 3., .7, .7)]
    body = [poly([(x - 4, y + 2), (x - 9, y + 4), (x - 12, y + 7), (x - 11, y + 11), (X - 7, -8), (X - 8, -2), (X + 7, -2), (X + 6, -8), (x + 10, y + 11), (x + 11, y + 7), (x + 8, y + 4), (x + 3, y + 2)])]
    o = mass(body, L, T, k, 'bnkp', 1); lit = poly([(x - 9, y + 6), (x - 3, y + 5), (x - 2, y + 9), (X - 4, -7), (X - 5, -8)]) | poly([(X - 6, -5), (X - 2, -7), (X - 4 + s, 1), (X - 9 + s, 3)]) | poly([(X + 2, -6), (X + 4, -7), (X + 7 + s, 1), (X + 5 + s, 2)])
    o.update({q: 'n' for q in lit if o.get(q) == 'k' and all((q[0] + i, q[1] + j) in o for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)))}); return o
def three(fr, d, walk, T, b, k, body, cr):
    if walk: bend, up, on, look = 0., (0., 0.), (1., 1.), 'open'
    else:                                              # one hand goes up and comes down on him, then the other; under them it bends close; then it lets go of him
        bend = keys(T, (0, 0.), (5, 0.), (7, -.25), (12, 1.), (17, 1.), (22, 0.)); look = 'slit' if 10 <= T <= 18 else 'shut' if T == 21 else 'open'
        up = keys(T, (0, 0.), (4, 0.), (7, 1.), (9, 0.)), keys(T, (0, 0.), (7, 0.), (10, 1.), (12, 0.)); on = keys(T, (0, 0.), (7, 0.), (9, 1.), (18, 1.), (22, 0.)), keys(T, (0, 0.), (10, 0.), (12, 1.), (17, 1.), (21, 0.))
    press = max(on)
    if d == 'up': cr = OLDCROWN(fr, 3, T)[1]
    cr = pale(cr)
    if press > .9 and not walk: body, cr = push(body, 1), move(cr, 0, 1)
    X = {'down': 0, 'up': 10, 'right': -5}[d]; x, y = {'down': (.6 * bend, -22 + 4 * bend), 'up': (10 - 5 * bend, -20 + 4 * bend), 'right': (-5 + 4 * bend + walk, -22 + 4 * bend)}[d]; x, y = round(x), round(y) + b; s = math.sin(TAU * 4 * T / N) if walk else 0
    if d == 'right':
        q = 7 if walk else 0; A = [([(-9, -12), (-13, -6), (-15 - q, 0 - q * .5), (-20 - q * 1.3, 3 - q * .7)], 8, 1.4, 1.4, .1), ([(-7, -8), (-9, -2), (-11 - q, 3 - q * .3), (-14 - q * 1.5, 6 - q * .4)], 8, 1.2, 1.2, .5), ([(-4, -5), (-4, 0), (-4 - q * .6, 4), (-6 - q, 7 - q * .3)], 7, 1.2, .9, .8)]
        coat = mass([poly([(x - 5, y + 2), (x - 8, y + 6), (-14, -9), (-13, 0), (1, 0), (2, -10), (x + 4, y + 6), (x + 3, y + 2)])], A, T, k, 'bnkp', 1, [([(-10, -15), (-12, -7), (-15, 0)], 'n'), ([(-6, -10), (-8, -4), (-9, 2)], 'n')])
    elif d == 'up': coat = back_(X, x, y, T, k, s, 4 if walk else 0, walk)
    else:
        e = {'down': -3, 'up': 4}[d] if walk else 0; o = 1 if walk else 0; w = lambda m, a, B, c, e: ([(X + m * a, -10), (X + m * (a + 2) + s * .5, -4 + e * .3), (X + m * B + s, 1 + e), (X + m * c + 2 * s, 5 + e * 1.4)], 7, .9, 1.1, .1 * a + .3 * (m > 0))
        coat = mass([poly([(x - 5, y + 2), (x - 10, y + 5), (X - 8, -11), (X - 8, -4), (X - 10, 0), (X + 9, 0), (X + 7, -4), (X + 7, -11), (x + 9, y + 5), (x + 4, y + 2)])], [w(-1, 5, 10 + o, 16 + o, e), w(1, 4, 10 + o, 17 + o, e - 1), w(-1, 1, 3, 6, max(e, 0)), w(1, 0, 3, 7, max(e, 0) - 1)] , T, k, 'bnkp', 1)
    fl = .5 + .5 * math.sin(TAU * 5 * T / N) if not walk else .5; col = warmed(ruff(d, x, y, T, 4 if walk else 2, 3, (-3 * walk, 0) if d == 'right' else (0, 0)), x, y - 13, 9.5 + 1.5 * fl); hd = over(rows(x - 6, y - 9, NAPE) if d == 'up' else face(d, x, y, look), crown(d, 3, x, y, T))
    back, front = over(coat, col, hd), {}
    for m in (-1, 1):
        if d == 'right' and m < 0: continue
        U, O = (up[0], on[0]) if m < 0 or d == 'right' else (up[1], on[1])
        S = {'down': (x + m * 8 - (m < 0), y + 5), 'up': (x + m * 9 - (m < 0), y + 7), 'right': (x - 3, y + 7)}[d]; B = 1 if press > .9 and not walk else b
        rest = {'down': [(S[0] + m * 4, S[1] + 6), (m * 14, -6 + b)], 'up': [(X + m * 13, -10), (X + m * 13 - (m < 0), -4 + b)], 'right': [(-11, -9), (-9, -3 + b)]}[d]
        high = {'down': [(m * 17 - (m < 0), -25), (m * 9 - (m < 0), -19)], 'up': [(-10, -25), (-8, -18)] if m < 0 else [(X + 12, -12), (X + 8, -10)], 'right': [(-14, -23), (-5, -19)]}[d]
        laid_ = {'down': [(m * 13.5 - (m < 0), -10 + 2 * bend), (m * 6 - (m < 0), -13 + B)], 'up': [(-7, -17), (-6, -12 + B)] if m < 0 else [(X + 11, -8), (X + 6, -7)], 'right': [(-9, -16), (-3, -12 + B)]}[d]
        P = [S] + mix(mix(rest, laid_, O), high, U); held = O > .3 or U > .3; g = LAID if held else HANG; w = (4, 1) if held else (3, 0)
        if m > 0 and d != 'right': g = turnover(g); w = (len(g.split()[0]) - 1 - w[0], w[1])
        if d == 'up' and m > 0 and held: g = None
        a = limb(P, 'bnn' if m < 0 or d == 'right' else 'nnk', 4., 2.6, g, w)
        if d == 'up' and m > 0 and held: back = over(a, back)      # round to his other side: only the elbow is seen
        elif held or d != 'down': front = over(front, a)
        else: back = over(back, a)
    if walk: torn = over(*(fly(T, t0, 9, L, WISP) for t0, L in zip((2, 10, 18), {'down': [[(12, -6), (18, -12), (19, -22)], [(-12, -6), (-19, -11), (-21, -20)], [(10, -12), (20, -17), (23, -27)]], 'up': [[(X + 9, -2), (X + 13, 8), (X + 14, 17)], [(X - 7, 2), (X - 10, 10), (X - 9, 18)], [(X + 11, -12), (X + 17, -4), (X + 18, 8)]], 'right': [[(-17, -4), (-24, -7), (-31, -6)], [(-14, -13), (-22, -16), (-31, -14)], [(-19, 1), (-25, 3), (-31, 2)]]}[d]))); back = over(torn, back)
    r = d == 'right'; glow = blaze([(x - 6 + r * 0, y - 14, 1), (x - 1 + r, y - 15, 2), (x + 6 - 2 * r, y - 14, 1)], T)
    run = {'down': [(-7, -20), (x - 11, y + 0), (x - 13, y - 6), (x - 8, y - 11)], 'right': [(-7, -21), (x - 7, y - 1), (x - 10, y - 6), (x - 6, y - 11)], 'up': [(-4, -21), (-3, -25), (x - 9, y - 11), (x - 5, y - 10)]}[d]; glow = over(stream([(p, q + fr.bob * (i == 0)) for i, (p, q) in enumerate(run)], T), glow)
    dx, dy = (-14, 0) if r and walk else (0, 0)
    for t0, m, far in ((3, 1, 8), (11, -1, 13), (12, 1, 14), (19, -1, 7)) if not walk else ((1, -1, 8), (9, -1 if r else 1, 9), (17, -1, 11)): glow.update(fly(T, t0, 9, [(x + m * 6, y - 13), (x + m * (6 + far * .5) + dx * .4, y - 14), (x + m * (6 + far * .9) + dx * .8, y - 4), (x + m * (6 + far) + dx, y + 14)], EMBER))
    ground = over(grasslight(X - 27, -2), grasslight(X + 21, 0, 1, -1), pool(14, 4, T, X, 0))
    if d == 'up': return closed(Look(put(body, cr), {}, over(back, front), glow, ground))
    return closed(Look(put(body, cr), back, front, glow, ground))
from set_DK_l5 import OLD as OLDCROWN
dress = left_of(dress)
