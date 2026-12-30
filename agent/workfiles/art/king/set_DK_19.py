# set_DK_19.py: between two blinks: the red boy, and for the length of a blink somebody taller stands in his place, with the same eyes on the same feet
from parts3_DK_17 import *
NAME = 'between two blinks'
LINE = 'Every time he blinks, he is somebody else.'
LEVELS = ('a boy in red; when he blinks, a tall black king stands in his place for a moment, and one corner of his red cape stays black', 'the crown and the cape of the other one no longer go away with the blink', 'now he is the other one, tall and black with bright eyes, and only while he blinks you still see the boy')
FLOATS = True
BLINK = {'idle': (9,), 'walk': (9,)}; LONG = 3     # once a loop: lid, three pictures of somebody else, lid
BOYC = '''
.#...........#.
###.###.###.###
###.###.###.###
###############
.#rr##ri##rr##.
.#wr##rr##wr##.
..###########..
..ukuuukuuuku..
..###########..'''
OTHER = '''
........#........
........#........
#......###......#
#......###......#
##.....###.....##
##..#..###..#..##
##..#.#####.#..##
###.#.#####.#.###
###.#########.###
####.#######.####
.###############.
.###############.
.###############.
..#############..
..#############..'''
OTHER2 = '''
.........#.........
#...#...###...#...#
##..##..###..##..##
.##.###.###.###.##.
.######.###.######.
.#################.
.#################.
..###############..
..###############..'''
def othercrown(level, back=False):                    # a black crown that opens upward: five blades with wide air between them, one line of gold across it
    g = (OTHER if level == 3 else OTHER2).split(); h = len(g); px = mask('\n'.join(g), 0, 9 if level == 3 else 10); p = {}; nb = h - 6
    for (x, y) in px:
        top = (x, y - 1) not in px; left = (x - 1, y) not in px; blade = y + h - 1 < nb; right = (x + 1, y) not in px
        p[x, y] = ('y' if x < 3 else 'b') if top and blade else ('b' if x < 3 else 'p') if left else ('n' if blade and not right else 'k') if blade else 'n' if x < 0 else 'k'
    for (x, y) in list(p):
        if y == -2: p[x, y] = 'i' if x < -1 else 'p'
        elif y == -1: p[x, y] = 'k' if x % 3 == 0 else 'n'
        elif y == 0: p[x, y] = 'p' if x < 2 else 'n'
        else:
            q = (y + h - 1) / (h - 1); X = x if not back else -1 - x; gx = -9 + q * 15
            if abs(X - gx) < 1.2: p[x, y] = 's' if X < gx else 'o'
    return ringed(p)
OF = folds([(0, 0, 'b'), (.04, .04, 'p'), (.13, .11, 'n'), (.22, .18, 'k'), (.3, .25, 'p'), (.37, .33, 'n'), (.47, .45, 'k'), (.6, .6, 'n'), (.67, .69, 'k'), (.8, .8, 'n'), (.88, .88, 'k')])
RF = folds([(0, 0, 'i'), (.05, .05, 'r'), (.2, .17, 'w'), (.27, .24, 'r'), (.45, .4, 'w'), (.5, .46, 'r'), (.68, .66, 'w'), (.76, .75, 'r'), (.88, .88, 'w')])
def line(px, pts, w=1.1):                             # the one gold line over his cloth
    o = dict(px)
    for (x, y), c in px.items():
        if pts[0][0] <= y <= pts[-1][0]:
            g = curve(pts, y)
            if abs(x - g) < w and all((x + a, y) in px for a in (-1, 1)): o[x, y] = 's' if x < g else 'o'
    return o
def robe(fr, level, t, big):                          # the cloth of the other one: slabs of shoulders, closed at 3
    d = fr.dir; side = d == 'right'; up = d == 'up'; walk = fr.act == 'walk'; sw = hang(fr, t, 1.5, .5); br = 0 if walk else -round(keyed(t, (0, 0), (5, 1), (9, 1), (13, 0)))
    if side:
        k = {2: [(-14, -8, 1), (-11, -10, 2), (-5, -10, 1), (0, -14, 1), (3, -18, 0)], 3: [(-18, -10, -1), (-13, -10, 2), (-9, -10, 6), (-2, -11, 5), (3, -20, 7), (6, -28, 7)]}[level]; s2 = lambda v: -abs(sw(v)) - (1.5 * v if walk else 0)
        n = {2: ((-19, -11, 2), (-11, -4, 2), (-4, 2, 1)), 3: ((-30, -19, 2), (-19, -8, 3), (-8, 7, 2))}[level]
    else:
        k = {2: [(-14, -9, 8), (-11, -12, 11), (-5, -12, 11), (3, -15, 14)], 3: [(-19, -9, 8), (-14, -11, 10), (-8, -11, 10), (-1, -11, 10), (4, -14, 13), (8, -17, 16)]}[level]; s2 = sw
        n = {2: ((-16, -6, 3), (-6, 5, 3), (5, 15, 3)), 3: ((-16, -9, 3), (-9, -1, 2), (-1, 7, 3), (7, 15, 2))}[level]
    px = cloth([(y + (br if y < -4 else 0), a, b) for y, a, b in k], OF, s2)
    if level == 2 and not up:
        l = (lambda y: curve([(-14, -2), (-10, -6), (3, -8)], y)) if not side else (lambda y: curve([(-14, 0), (-10, -3), (3, -6)], y)); r = (lambda y: curve([(-14, 1), (-10, 5), (3, 7)], y)) if not side else lambda y: 99
        px = {(x, y): ('s' if x == round(l(y)) else 'o' if x == round(r(y)) else 'w' if y < -1 else 'k') if round(l(y)) <= x <= round(r(y)) and y > -10 else c for (x, y), c in px.items()}
    else:
        pts = [(-14, 7), (-9, 4), (-4, -4), (1, -6), (7, 3)] if not side else [(-13, 4), (-7, 1), (-1, -7), (5, -11)]
        if up: pts = [(y, -1 - x) for y, x in pts]
        px = line(px, pts)
    return ringed(biggest(tongues(px, fingers(t, walk, *n), 'yb' if level == 3 else 'so')))
def dark(fr): return {p: {'o': 'k', 'u': 'k', 'w': 'k', 'r': 'k', 'W': 'W'}.get(c, c) for p, c in headpx(fr).items()} | {p: 'n' for p in headpx(fr) if fr.part[p] == 'face' and p[1] - fr.bob >= -10}
def other(fr, level, t):
    d = fr.dir; side = d == 'right'; up = d == 'up'; b = fr.bob
    r = robe(fr, level, t, 1); c = othercrown(level, up); c = move(glint(c, t, 1, 1.5, 2, 'so', 'W'), -1 if side else 0, -16 + b)
    if level == 2: return r, c
    h = over(dark(fr), eyes(fr, 'W', 's')); neck = {(x, y): 'k' for x in range(-6, 5) for y in range(-13, -9)}
    return over(neck, r, h, c) if not up else over(h, r, c)
def shirt(fr):                                        # his own body, a white shirt front and a gold belt in it
    o = {}; b = fr.bob
    for (x, y), c in fr.px.items():
        if y > fr.head[3] and fr.part[x, y] == 'tunic' and c != 'k':
            if fr.dir == 'down' and -4 <= x <= 2 and -9 <= y - b <= -5: c = 's' if x == -1 and (y - b) % 2 else 'W' if x < 1 else 'y'
            elif fr.dir == 'right' and x >= 0 and -9 <= y - b <= -5: c = 'W'
            elif y - b == -4: c = 's' if x < 0 else 'o'
        o[x, y] = c
    if fr.dir == 'down': o.update({(x, -4 + b): 's' if x < 0 else 'o' for x in range(-4, 3) if (x, -4 + b) in o})
    return o
def boy(fr, t, trace=True):
    d = fr.dir; side = d == 'right'; up = d == 'up'; b = fr.bob; walk = fr.act == 'walk'; sw = hang(fr, t, 1.7, .5)
    if side: c = cloth([(-10, -5, 1), (-5, -9, 0), (0, -15, 0), (2, -19, -1)], RF, lambda v: -abs(sw(v)) - (1.5 * v if walk else 0)); n = ((-20, -9, 2), (-9, 0, 1))
    else: c = cloth([(-10, -7, 6), (-5, -10, 9), (2, -14, 13)], RF, sw); n = ((-15, -5, 2), (-5, 4, 2), (4, 14, 2))
    c = ringed(biggest(tongues(c, fingers(t, walk, *n), 'so')))
    cr = move(ringed(glint(solidtone(mask(BOYC, 0), 'ssssoou'), t, 12, 1.6, 2, 'so', 'W')), -1 if side else 0, -16 + b)
    me = shirt(fr); me = {p: q for p, q in me.items() if not (up and p[1] > fr.head[3])}
    return over(c, me, cr) if not up else over(me, c, cr)
FL = ('..ppp .pnnk nnnkk nkk.. k....', '..pp .nnk nkk.', '.pn nk.', 'pn k.')
def flakes(t, fr, spots, born, life=8):               # what is left of the other's outline: pieces that hang, then sink and thin out
    vx, vy = SPEED[fr.dir] if fr.act == 'walk' else (0, 0); o = {}
    for b0 in born:
        for i, (x, y) in enumerate(spots):
            a = (t - b0 - LONG) % N - (i % 2) * .5
            if 0 <= a < life - i % 2: o.update(rows(round(x + math.copysign(a * .35, x) - vx * a * .5), round(y + .09 * a * a - vy * a * .5), FL[min(3, int(a * 4 / life))]))
    return o
SPOT = {'x': ((-20, -15), (10, -34), (16, -8), (-13, -30)), 's': ((-16, -14), (-13, -31), (7, -33), (-22, -3))}
def stay(t, act):                                     # how much of the blink is still there: 1 right after it, then it goes back slowly
    return max(0, 1 - max(0, min((t - b - LONG + .5) % N for b in BLINK[act])) / 8)
BLADE = '''
bpnk
ppnk
ppnk
pnnk
pnkk
pnkk
pnkk
.nkk
.nkk
.nkk
.nkk'''
def remains(px, fr, e, to, far):                      # the other one's colours draw back over his cloth, the edge runs in steps with the folds
    if e <= 0: return px
    o = dict(px)
    for (x, y), c in px.items():
        if far(x, y) < e and c in to: o[x, y] = to[c]
    return o
def dress(fr, level, t):
    d = fr.dir
    if d == 'left': return turnq(dress(at(fr.act, 'right', t), level, t))
    side = d == 'right'; up = d == 'up'; behind = {}; born = BLINK[fr.act]; on = any(b <= t < b + LONG for b in born); lid = any(t in (b - 1, b + LONG) for b in born)
    shut = {p: 'u' if level < 3 else 'n' for p in eyes(fr)} if lid else {}
    e = 0 if on else max(.34 if level == 1 else 0, stay(t, fr.act))
    if level == 1:
        body = other(fr, 3, t) if on else over(remains(boy(fr, t), fr, e, dict(r='p', w='k', s='i', o='p', i='b', u='n'), lambda x, y: 9 if y < -10 + fr.bob else (12 - x) / 17 + (y % 5) * .012 if not side else (x + 17) / 16), shut)
        if not on and e > .08:
            n = 2 + round(11 * e); q = ringed(rows(0, -n, ' '.join(BLADE.split()[:n]))); bx = 3 if not side else -9; behind = move(q, bx if not up else -4 - bx, -20 + fr.bob)
    elif level == 3:
        body = boy(fr, t) if on else over(remains(other(fr, 3, t), fr, e * .95, dict(n='r', k='w', p='r', b='i'), lambda x, y: 9 if y < -8 else abs(x + .5 + (2 if side else 0)) / 13 + max(0, (-y - 4)) * .17), shut)
        if on and d == 'down': body.update({(-1, -11): 'w', (0, -11): 'w'})
    else:
        r, c = other(fr, 2, t); h = headpx(fr); me = {p: q for p, q in shirt(fr).items() if p[1] > fr.head[3]}
        if on: me = {p: {'r': 'p', 'u': 'n', 'w': 'k', 'o': 'n', 'W': 'n', 'y': 'k'}.get(q, q) for p, q in me.items()}; h = over(dark(fr), eyes(fr))
        body = over(r, me, h, shut, c) if not up else over(me, h, r, c)
    glow = flakes(t, fr, SPOT['s' if side else 'x'], born)
    return done(Look(body, behind, {}, glow, {}))
