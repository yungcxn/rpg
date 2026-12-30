# set_DK_17.py: the giant's robe: a boy in the armour of somebody much bigger, whose gloves still move
from parts3_DK_17 import *
NAME = "the giant's robe"
LINE = 'He stole the armour of somebody much bigger, and that one is still in it.'
LEVELS = ('the armour is far too big for him, two huge iron gloves drag over the ground on long sleeves, and sometimes a finger moves', 'the gloves have woken: they walk beside him on their knuckles and strike the ground when he stops', 'the gloves run ahead on the ground, one before the other, and pull him along by the sleeves; when he stops they take him by the shoulders')
FLOATS = True
IRON, DIM = 'Wyybbn', 'ybbbnn'
BRASS = 'Wssoou'
CROWN = {1: '''
......###........
.##..#####..##...
####.##i##.####..
####k#ipi#k####k#
#####k#i#k#####k#
#################
ukuuukuuukuuukuuu
#################''', 2: '''
........#........
.......###.......
.##...#####...##.
####..##i##..####
####k.#ipi#.k####
#####k#ipi#k#####
#######ki########
#################
ukuuukuuukuuukuuu
#################''', 3: '''
.........#.........
........###........
.##.....###.....##.
.###...#####...###.
####.#.##i##.#.####
####k##ipppi##k####
#####k#ipppi#k#####
######k#ipi#k######
#######k#i#k#######
###################
ukuuukuuukukuuukuuu
###################'''}
PAUL = {1: '''
....#####...
..########..
.##########.
###########.
############
kk##########
##kkk######k
.#####kkkkk.
..########..''', 2: '''
...######.....
.##########...
############..
#############.
##############
k#############
#kk###########
###kkkk#####kk
.######kkkkk##
.#############
..k#########k.
...kkkkkkkkk..''', 3: '''
.......####.....
.....########...
...###########..
..#############.
.###############
################
k###############
#kk#############
###kkk##########
#####kkkkkkk####
.###########kkk#
.k############k.
..kkk########k..
..###kkkkkkkk...
...ssssssoooo...'''}
BACK = '''
...#######..
..#########.
...kkkkkkk..
...#######..
..#########.
.##########.
.##########.'''
def digits(p, lens, tone, fat):
    for i, n in enumerate(lens):
        x = -5 + 3 * i
        for j in range(1, round(n) + 1):
            for a in (0, 1): p[x + a, j] = '#'
            if i < 3: p.setdefault((x + 2, j), 'k')
        if n > 3 and not fat: p[x, 1 + round(n) // 2] = 'W' if tone == IRON and i < 3 else 'y'
        if fat: p[x, 1], p[x + 1, 1] = ('s', 'o') if i < 3 else ('o', 'u')
def glove(lens, thumb=5, fat=0, tone='Wyybbn', cuff=True, rust=0, gold=0, turn_=False):   # a right hand seen from its back, knuckles at row 0, thumb to the right; lens: four fingers
    p = mask(BACK if cuff else '\n'.join(BACK.split()[3:]), 0, 6)
    if gold and cuff: p.update({(x, -6): 's' if x < 1 else 'o' for x in range(-4, 5)})
    if rust and cuff: p.update({(2, -6): 'u', (3, -6): 'u', (3, -5): 'w', (-3, -2): 'u', (-2, -2): 'u', (-3, -1): 'w'})
    digits(p, lens, tone, fat)
    for j in range(thumb):
        x = 6 + (1 if j else 0) + (1 if 1 < j < thumb - 1 else 0)
        for a in (0, 1): p[x + a, -2 + j] = '#'
    if thumb: p[5, 0] = p[6, 0] = 'k'
    p = {q: c for q, c in p.items()}
    if turn_: p = {(x, -y): c for (x, y), c in p.items()}
    return ringed(solidtone(p, tone))
def pair(fn, *a, **k):                                # the left one and its brother, turned over but lit from the same side
    l = fn(*a, tone=IRON, **k); r = fn(*a, tone='#', **k); return l, ringed(solidtone({p: c for p, c in flipm(r).items() if c != 'k' or 1}, DIM))
FIST = '''
.oooooooo...
.#########..
..kkkkkkkk..
.#########..
###########.
###########s
#########k#s
##kkkkkkk##o
#k#######k#k
#k########ks
##kkkkkkkk#s
.#########ko
..########..'''
def fistside(tone): return ringed(solidtone({**mask(FIST, 0, 6)}, tone))
def crawl(lens, tone, near, gold=1):                  # the glove flat on the ground, fingers to the right: the near one has its thumb away from us
    p = mask(BACK, 0, 6); p.update({(x, -6): 's' for x in range(-4, 5)}); p[4, -6] = 'o'; digits(p, lens, tone, 0)
    for j in range(5):
        x = 6 + (1 if j else 0) + (1 if 1 < j < 4 else 0)
        for a in (0, 1): p[x + a, -2 + j] = '#'
    p[5, 0] = p[6, 0] = 'k'
    p = {q: '#' if c in 'Wyb' else c for q, c in p.items()}; o = {(y, -x if near else x): c for (x, y), c in p.items()}
    return ringed(solidtone(o, tone))
GRIP = '''
...######..
.#########.
###########
###########'''
def grip(lens, right=False):                          # a hand from behind over a shoulder: its back on top, fingers over the rim, the thumb at his neck
    p = mask(GRIP, 0, 5)
    for i, n in enumerate(lens):
        x = -5 + 3 * i
        for j in range(1, round(n) + 1):
            for a in (0, 1): p[x + a, j] = '#'
            for a in (-1, 2): p.setdefault((x + a, j), 'k')
        p[x, 1] = p[x + 1, 1] = '#'
        if n > 4: p[x - 1, 4] = p[x + 2, 4] = 'k'; p[x, 3] = 's' if not right else 'o'; p[x + 1, 3] = 'o' if not right else 'u'
    for x, y in ((7, -1), (8, -1), (7, 0), (8, 0), (8, 1), (9, 1), (8, 2), (9, 2), (8, 3)): p[x, y] = '#'
    p[6, -1] = p[6, 0] = 'k'
    return ringed(solidtone(flipm(p) if right else p, 'ybbbnn' if right else IRON))
PUFF = ('.yy. yWyb .bb.', '.yWy.. yWWyyb .ybyb.', '.yW.yy. yy..yyb .b..bb.', '.y...y. y.....b .b..b..')
def puff(x, y, age): return rows(round(x), round(y), PUFF[min(3, int(age * 4))])
CLOD = ('.l.l.l. .wuuw..', 'l..u..l .wu.uw.', 'u..l..u .w...w.')
def clods(fr, t, born, spots, life=4):                # what a fist beats out of the ground
    vx, vy = SPEED[fr.dir] if fr.act == 'walk' else (0, 0); o = {}
    for b0, (x, y) in zip(born, spots):
        for rep in ((0, 6, 12, 18) if fr.act == 'walk' else (0,)):
            a = (t - b0 - rep) % N
            if a < life: o.update(rows(round(x - vx * a) - 3, round(y - vy * a) - (a in (1, 2)), CLOD[min(2, int(a * 3 / life))]))
    return o
VIO = 'ippn'
def robe(fr, level, t):
    d = fr.dir; side = d == 'right'; up = d == 'up'; sw = hang(fr, t, 1.6, .4)
    if side:
        k = {1: [(-10, -8, 5), (-4, -9, 6), (0, -13, 8), (3, -17, 9)], 2: [(-10, -8, 5), (-4, -10, 6), (1, -15, 8), (3, -18, 9)], 3: [(-10, -9, 5), (-4, -12, 6), (1, -20, 9), (4, -25, 10)]}[level]; s2 = lambda v: -abs(sw(v)) * .8
    else:
        k = {1: [(-10, -9, 8), (-4, -9, 8), (0, -11, 10), (3, -13, 12)], 2: [(-10, -9, 8), (-4, -9, 8), (1, -11, 10), (4, -13, 12)], 3: [(-10, -11, 10), (-4, -13, 12), (1, -17, 16), (5, -20, 19)]}[level]; s2 = sw
    f = folds([(0, 0, 'i'), (.07, .06, 'p'), (.2, .17, 'n'), (.27, .24, 'p'), (.42, .38, 'n'), (.48, .42, 'i'), (.52, .47, 'p'), (.63, .62, 'n'), (.7, .7, 'p'), (.84, .82, 'n'), (.94, .93, 'k')])
    c = cloth(k, f, s2)
    n = {1: ((-13, -4, 1), (-4, 5, 2), (5, 13, 1)), 2: ((-13, -5, 2), (-5, 4, 1), (4, 13, 2)), 3: ((-20, -11, 2), (-11, -2, 2), (-2, 9, 2), (9, 20, 2))}[level]
    if side: n = {1: ((-17, -8, 2), (-8, 9, 1)), 2: ((-18, -8, 2), (-8, 9, 1)), 3: ((-25, -15, 2), (-15, -4, 2), (-4, 10, 1))}[level]
    return ringed(biggest(tongues(c, fingers(t, fr.act == 'walk', *n), 'yb' if level < 3 else 'yb')))
def sleeve(a, b, w0, w1, sag=0, tone=VIO, off=0.):
    m = ((a[0] + b[0]) / 2 + sag, (a[1] + b[1]) / 2 + 1); return ringed(tube([a, m, b], lambda s: w0 + (w1 - w0) * s, tone, 5, 'n', off=off))
def heave(fr, t): return -round(keyed(t, (2, 0), (7, 1), (11, 1), (15, 0))) if fr.act == 'idle' else at(fr.act, fr.dir, (t - 1) % N).bob
def dress(fr, level, t):
    d = fr.dir
    if d == 'left': return turnq(dress(at(fr.act, 'right', t), level, t))
    walk = fr.act == 'walk'; side = d == 'right'; up = d == 'up'; h = heave(fr, t); T = 2 * math.pi * t / 6; glow, ground = {}, {}
    head = headpx(fr); r = robe(fr, level, t); low = (-10, -11, -10)[level - 1] + h
    ptone, pdim = IRON, DIM
    if level == 3 and not walk: ptone, pdim = 'ybbnnn', 'bbnnnk'       # under the hands that lie on them the plates are dark
    crown_ = ringed(glint(solidtone(mask(CROWN[level], 0), BRASS), t, 3, 1.6, 2, 'so', 'W')); crown_ = move(tilt(crown_, .09) if level == 1 and not side else crown_, -1 if side else 0, -17 + h)
    gorget = lambda x0, x1, y, dy=2: ringed({(x, round(y + dy * math.sqrt(max(0, 1 - ((x + .5) / ((x1 - x0) / 2)) ** 2))) + j): (('y' if x < 2 else 'b') if level < 3 else ('s' if x < 2 else 'o')) if j == 0 else 'b' if x < 3 else 'n' for x in range(x0, x1) for j in range(3)})
    twitch = lambda s: 0 if walk else 3 * keyed(t, (s, 0), (s + 2, 1), (s + 4, 1), (s + 6, 0))
    drum = lambda i, s: 0 if walk else 3 * keyed(t, (s + i, 0), (s + i + 2, 1), (s + i + 3, 0))
    beat_ = 0 if walk else keyed(t, (4, 0), (9, 1), (10, 1), (12, 0))
    if not side:
        P = solidtone(mask(PAUL[level], 0, 6 + 2 * (level == 3)), '#'); PL = ringed(solidtone(mask(PAUL[level], 0, 6 + 2 * (level == 3)), ptone)); PR = ringed(solidtone(flipm(mask(PAUL[level], 0, 6 + 2 * (level == 3))), pdim))
        jl, jr = (math.sin(T), math.sin(T + math.pi)) if walk else (0, 0); xs = (12, 13, 13)[level - 1]
        if level == 1:
            drag = dict(down=-2, up=6)[d] if walk else 2
            GL, GR = (-16, drag + round(1.5 * jl)), (15, drag + 1 + round(1.5 * jr)); gl, _ = pair(glove, [5 - twitch(7), 6 - twitch(8), 6 - twitch(9), 5], rust=1); _, gr = pair(glove, [4, 6, 6, 5], rust=1)
        elif level == 2:
            GL, GR = (-20, 3 + round(3 * jl - 5 * beat_)), (19, 3 + round(3 * jr)); gl, gr = pair(glove, [4, 4, 4, 4], thumb=6, fat=1, gold=1)
            ground = clods(fr, t, (12,) if not walk else (2, 5), ((-20, 8), (19, 8))) if walk else clods(fr, t, (12,), ((-26, 6),)) | clods(fr, t, (12,), ((-14, 8),))
        elif walk:
            y0 = 9 if d == 'down' else -2; n = lambda o_: [5 + round(1.2 * math.sin(T + i * 2.6 + o_)) for i in range(4)]
            X = 13 if d == 'down' else 21; m = (lambda o_: n(o_)) if d == 'down' else lambda o_: [v - 1 for v in n(o_)]
            GL, GR = (-X, y0 + round(3 * jl)), (X, y0 + round(3 * jr)); gl, _ = pair(glove, m(0), gold=1, turn_=up); _, gr = pair(glove, m(2.5), gold=1, turn_=up)
            ground = clods(fr, t, (1, 4), ((-X, y0 + 5), (X, y0 + 5)))
        else:
            if up: GL, GR = (-16, -18 + h), (15, -18 + h); gl, gr = pair(glove, [2, 2, 2, 2], thumb=0, gold=1, turn_=True)
            else: GL, GR = (-16, -16 + h), (15, -16 + h); gl = grip([(6, 8, 8, 7)[i] - drum(3 - i, 4) for i in range(4)]); gr = grip([(6, 8, 8, 7)[i] - drum(i, 14) for i in range(4)], True)
        gl, gr = move(gl, *GL), move(gr, *GR); arms = {}
        if level < 3: arms = over(sleeve((-xs - 1, low - 3), (GL[0] + 1, GL[1] - 5), 7, 7, -2), sleeve((xs, low - 3 + 2 * (level == 1)), (GR[0] - 1, GR[1] - 5), 7, 7, 2, 'pppnn'))
        elif walk and not up: arms = over(*[ringed(tube([(x * 15, -10 + h), (x * 17, -3), (x * 15, (g_ := (GL if x < 0 else GR))[1] - 6)], lambda s: 8 - s, tn, 5, 'n')) for x, tn in ((-1, VIO), (1, 'pppnn'))])
        elif walk: arms = over(*[ringed(tube([(x * 14, -9 + h), (x * 18, -2), (x * 19, (GL if x < 0 else GR)[1] + 7)], lambda s: 8 - s, tn, 5, 'n')) for x, tn in ((-1, VIO), (1, 'pppnn'))])
        elif up: arms = over(sleeve((-15, -10 + h), (-10, 4), 7, 6, 0), sleeve((14, -10 + h), (9, 4), 7, 6, 0, 'pppnn'))
        pl, pr = move(PL, -xs, low), move(PR, xs - 1, low + 2 * (level == 1)); neck = {(x, y): 'k' for x in range(-9, 9) for y in range(-13, -8)}
        body = over({} if level == 3 and not walk else arms, r, arms if level == 3 and not walk else {}, neck, head, pl, pr, move(gorget(-9, 9, -13, 1), 0, h) if up else gorget(-8, 8, -11), crown_)
        behind, front = {}, over(gl, gr)
    else:
        near = ringed(solidtone(mask(PAUL[level], 0, 6 + 2 * (level == 3)), ptone)); farm = narm = gf = {}; j1, j2 = (math.sin(T), math.sin(T + math.pi)) if walk else (0, 0)
        if level == 1:
            dx = -9 if walk else 0; GN, GF = (-9 + dx + round(1.5 * j1), 1), (9 + dx + round(1.5 * j2), -3); gn, _ = pair(glove, [5 - twitch(7), 6 - twitch(8), 6 - twitch(9), 5], rust=1); gf = flipm(glove([5, 5, 5, 4], tone='bbnnn'))
        elif level == 2:
            u1, u2 = (max(0, 3 * math.cos(T)), max(0, 3 * math.cos(T + math.pi))) if walk else (5 * beat_, 0); GN, GF = (round(-5 + 4 * j1), round(7 - u1)), (round(13 + 4 * j2), round(3 - u2)); gn, gf = fistside(IRON), fistside('bbnnn')
            ground = clods(fr, t, (3, 0), ((-2, 6), (14, 2))) if walk else clods(fr, t, (12, 12), ((-12, 7), (4, 8)))
        elif walk:
            n = lambda o_: [5 + round(1.7 * math.sin(T + i * 2.6 + o_)) for i in range(4)]; GN, GF = (14 + round(3 * j1), 8), (20 + round(3 * j2), 0); gn, gf = crawl(n(0), IRON, True), crawl(n(2.5), 'ybbnn', False); ground = clods(fr, t, (1, 4), ((21, 13), (26, 4)))
            farm = ringed(tube([(4, -9 + h), (9, -2), (GF[0] - 6, GF[1])], lambda s: 7 - s, 'pnn', 5, 'n')); narm = ringed(tube([(-9, -9 + h), (-1, -2), (GN[0] - 6, GN[1])], lambda s: 8 - 2 * s, VIO, 5, 'n'))
        else: GN = (-12, -15 + h); gn = grip([(6, 8, 8, 7)[i] - drum(3 - i, 4) for i in range(4)])
        gn = move(gn, *GN); gf = move(gf, *GF) if gf else {}
        if level < 3:
            off = -5 if level == 1 else -11; farm = sleeve((3, -11 + h), (GF[0] - 1, GF[1] + off), 6, 6, 0, 'pnn'); narm = sleeve((-8, low - 3), (GN[0] - (level == 2), GN[1] + off), 8, 7, -1)
        neck = {(x, y): 'k' for x in range(-6, 4) for y in range(-13, -8)}
        behind = over(farm, gf); body = over(r, neck, head, gorget(-7, 7, -11), crown_, narm, move(near, -8 - 2 * (level == 3), low + 1)); front = gn
    if level == 3 and not walk:
        a = (t - 13) % N / 9
        if a < 1: glow = puff((-13 - 4 * a) if side else (11 + 4 * a), -28 - 8 * a, a)
    return done(Look(body, behind, front, glow, ground))
