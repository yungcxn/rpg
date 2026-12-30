# set_DK_o.py: the bargain: down his middle runs a seam. his right half is the prince in wine and gold, his left half what he owes: flat black, one pink eye, half a beat late
from parts2_o import *
NAME = 'the bargain'
LINE = 'One side of him is the prince, the other side is what he owes: black, with one pink eye, and always half a step late.'
LEVELS = ('the seam reaches his neck, half his face lies in the dark', 'half his head is black and the seam eats into the crown', 'half the crown is black glass and the dark half of the cape is long and moves by itself')
# crowns, left half gold, right half its own drawing
GOLD = {1: '.k....k kWk..kW kssk.ks kWsskWs kssssss kWsssWi ksssssi kuossss .kkuooo ...kkkk',
        2: '......k .k...kW kWk..kW kssk.ks kWsk.kW ksssksW kWsssWi ksrssii kWssssi kuossss .kkuooo ...kkkk',
        3: '......k .....kW .k...kW kWk..kW kssk.ks kWsk.ks kssskWs kWWsWWi ksrssii ksssssi kWsssss kuossss .kkuooo ...kkkk'}
DARK = {1: 'k....k. sk..kok sk.ksok sokssok sssssok posssok psosouk soooouk oouukk. kkkk...',
        2: 'k...... sk...k. sk..kok sk.ksok sk.koik sokoipk psoipnk pninpnk npnnpnk npnnnnk ppnnkk. kkkk...',
        3: '.....k. k...kik ik..kik ik.kipk ink.kpk pnkkink pnkipnk pnninpk npnpnnk nnnpnik npnnnnk ppnnnnk nppnkk. kkkk...'}
WAY = (0, 0, -1, -1, 0, -1, -1, 0, 0, 0, -1, -1); HUE = 'iipipp'
def seam(y, t): return 0 if -17 <= y <= -10 else WAY[(y + t // 2) % 12]
def hue(y, t, level=1):                               # pink and purple that climb; at 3 a white spark runs up it
    k = (y + 3 * t) % 36; return 'eWe'[k] if level == 3 and k < 3 else HUE[(y + t) % 6]
def crown(level, b, d):
    low = -16 + b; g, k = grid(GOLD[level], -7, low), grid(DARK[level], 0, low)
    if d == 'down': return over(g, k)
    if d == 'up': return over(plain(relit(turn(g))), turn(k))
    if d == 'right': return {p: ({'W': 'i', 's': 'p', 'o': 'n', 'u': 'n', 'r': 'p', 'i': 'p'}.get(c, c) if p[0] < (-9, -5, -3)[level - 1] + (p[1] - low) // 5 else c) for p, c in over(g, relit(turn(plain(g)))).items()}
    return over(turn(k), k)
def plain(px): return {p: {'i': 's', 'r': 's', 'p': 'o'}.get(c, c) for p, c in px.items()}
def relit(px): return {p: {'W': 's', 's': 'o', 'o': 'u'}.get(c, c) for p, c in px.items()}
def halves(px, t, cut, dark, flip=False):             # split a head: over the seam it is his other half
    o = {}
    for (x, y), c in px.items():
        far = x < seam(y, t) + 1 if flip else x > seam(y, t) - 1
        o[x, y] = dark(c, x, y) if far else c
    return o
GOLDHEM = {1: 'o', 2: 'sso', 3: 'ssso'}
DIM = dict(o='w', u='n', w='k', e='u', W='i')
def black(c, x, y): return 'k'
def tail(t, act, level):                              # the dark cape half, moving by itself: a long tongue to one side
    w = wave(t, 2, .1) if act == 'idle' else math.sin(2 * math.pi * (t - 1.5) / 6); w2 = wave(t, 1, -.2) if act == 'idle' else math.sin(2 * math.pi * (t - 3) / 6); return w, w2
def dress(fr, level, t):
    b, d = fr.bob, fr.dir; walk = fr.act == 'walk'; late = at(fr.act, d, (t - 1) % N if walk else (t - 2) % N); hd = head(fr); cr = crown(level, b, d)
    sw = hang(fr, t); sl = hang(late, t - 1.5, 1.8); f = level - 1; wv, w2 = tail(t, fr.act, level); body, front, behind, ground = {}, {}, {}, {}
    if d in ('down', 'up'):
        m = 1 if d == 'down' else -1                  # the dark side on the picture's right from the front, on its left from behind
        side = lambda px: px if d == 'down' else turn(px)
        ft = {p: c for p, c in feet(fr).items() if (p[0] < 0) == (d == 'down')}; fl = {p: 'k' for p in feet(late) if (p[0] >= 0) == (d == 'down')}
        hem = (-1, 0, 1)[f]
        pc = cloth([(-10, -5, -1), (-9, -7, -1), (-4, (-7, -8, -8)[f], -1), (hem, (-8, -9, -9)[f], -1)], folds([(0, 0, 'r'), (.45, .3, 'w'), (.62, .55, 'r'), (.85, .8, 'w')]) if d == 'down' else folds([(0, 0, 'w'), (.3, .25, 'r'), (.55, .5, 'w'), (.7, .62, 'r')]), sw, b)
        pc = hemmed(pc, GOLDHEM[level], 1 + (level == 3)); pc = hemmed(pc, 'o', 1, 3) if level == 3 else pc; reach = ((-1, 7, 0), (1, 9, 1), (3, 13, 5))[f]
        dk = cloth([(-10, 0, 4), (-8, 0, 6), (-4, 0, 7 + f)] + [((-1, 0, 1)[f], (0, 1, 3)[f], (7, 9, 11)[f] + wv * f), (reach[0], (0, 2, 8)[f] + wv * f, reach[1] + wv * f * 1.5)], lambda u, v, x, y: 'n' if abs(u - .45 - .2 * v) < .06 and .25 < v < .9 or f and abs(u - .75) < .05 and v > .3 else 'k', sl, b)
        behind = over(side(dk), side(pc) if d == 'down' else turn(pc))
        body = over(ft, fl)
        if d == 'down':
            coat = {1: '.kksoo krrwww krrkww krwkww krwkww kookww koekoo .kkrww ..krww', 2: '.kksso kerwkw krrkww krwkww krskww kssksw koekso .kkrww ..krww', 3: '.ksssW ksssow kssokw koukow krwkww ksskWs koekso .kkrww ..krww'}[level]
            c = grid(coat, -6, -2); c = {(x, y + (b if y < -4 else 0)): v for (x, y), v in c.items()}
            dkf = grid('kkkkk.. kkknkk. kkkknkk kkkkknk kkkkknk kknkkkk kknkkkk kknkkk. kkkkk..', 0, -2); lb = late.bob; dkf = {(x, y + (lb if y < -4 else 0)): v for (x, y), v in dkf.items()}
            body = over(body, dkf, c)
        else:
            body = over(body, behind); behind = {}
        if d == 'down': dimd = (lambda c, x, y: DIM.get(c, 'k')) if level == 1 else (lambda c, x, y: 'i' if c == 'W' else 'k'); hd = halves(hd, t, 0, dimd)
        else: hd = halves(hd, t, 0, (lambda c, x, y: {'u': 'n', 'w': 'k'}.get(c, 'k')) if level == 1 else black, True)
        if d == 'down' and level > 1: hd.update({(2, -13 + b): 'p', (1, -12 + b): 'p', (2, -12 + b): 'e' if t % 24 < 21 else 'p', (3, -12 + b): 'i'})
        body = over(body, hd, cr); top = {1: -10, 2: -20, 3: -29}[level]
        s = {}
        for y in range(top + b, 1):
            x = seam(y, t); x = x if d == 'down' else -1 - x
            if body.get((x, y), 'k' if (x, y) not in body else 'n') and (x, y) in body and y < 0: s[x, y] = hue(y, t, level)
        front = s
    else:
        body, behind, front = profile(fr, late, level, t, hd, cr, sw, sl, wv)
    if level > 1:                                     # the black foot leaves a black print, pink at the edge before it goes
        px = prints(fr, t, lambda a: '.kkk kkkk .kk.' if a < .35 else '.kpk kkkp .pk.' if a < .7 else '.p.. ..ki .i..', 6, ((0, 3 if d in ('down', 'left') else -3),))
        ground = {p: c for p, c in px.items()}
    return done(Look(body, behind, front, {}, ground))
def profile(fr, late, level, t, hd, cr, sw, sl, wv):    # his right side is all prince, the debt only trails behind him; his left side is all debt
    debt = fr.dir == 'left'; walk = fr.act == 'walk'; b, f = fr.bob, level - 1; pull = 2.5 if walk else 0; q = at(fr.act, 'right', t)
    ft = {p: ('k' if debt else c) for p, c in feet(late if debt else fr).items()}; ft = turn(ft) if debt else ft
    near = sl if debt else sw; s1 = lambda v: -abs(near(v)) * .8 - pull * v + (.4 if not walk else 0); s2 = lambda v: -abs(sl(v)) - pull * v * 1.2
    long = [(-10, -4, -1), (-8, -5, -1), (-4, -6 - f, -1)]
    short = long + [((-1, 0, 0)[f], (-7, -8, -9)[f], -2)]; far = long + [((-1, 1, 3)[f], (-8, -14, -18)[f] - round(wv * f * 1.2), (-3, -3, -7)[f])]
    red = hemmed(cloth(short, folds([(0, 0, 'w'), (.2, .25, 'r'), (.6, .5, 'w'), (.75, .72, 'r')]), s1, b), GOLDHEM[level], 1 + (level == 3))
    if level > 1: red = hemmed(hemmed(red, 'o', 1, level), 'w', 1, level + 1)
    dark = cloth(far, lambda u, v, x, y: 'n' if abs(u - .35 - .1 * v) < .07 and v > .2 else 'k', s2, b)
    swing = round(STRIDE[(t - (1 if debt else 0)) % 6] * .7) if walk else 0
    chest = cloth([(-10, -1, 1), (-9, -1, 2), (-5, -1, 1), (-2, -2, 2)], (lambda u, v, x, y: 'k') if debt else (lambda u, v, x, y: 'so'[x > 0] if y <= -10 + b else 'o' if y == -4 else 'r' if x == 2 or u > .7 and y > -4 else 'w'), bob=b)
    arm = {}
    for j in range(6):
        x = -1 + round(swing * j / 5); y = -9 + j + b
        for i, c in enumerate('knkk' if debt else 'krwk' if j < 4 - (level > 1) else 'ksok' if j <= 4 else 'koek'): arm[x - 2 + i, y] = c
    if debt: arm = {p: c for p, c in arm.items()}
    else:
        if level == 3: arm.update({(-3, -9 + b): 'k', (-2, -9 + b): 's', (-1, -9 + b): 'o', (-2, -8 + b): 'o'})
    edge = {}
    if debt:                                         # the prince is only a line of wine and gold along his front, the seam between them
        lo = max(y for _, y in chest)
        for y in range(-9 + b, lo + 1): edge[3 if y != -5 else 2, y] = 's' if y == -4 else 'r'; edge[2 if y != -5 else 1, y] = hue(y, t, level)
        sliver = cloth([(p[0], p[1] - 1, p[2]) for p in short], folds([(0, 0, 'r')]), s1, b)
        body = over(ft, chest, edge, dark, arm)
        hd = {p: ('i' if c == 'W' else 'k' if level > 1 else DIM.get(c, 'k')) for p, c in hd.items()}
        if level > 1: hd.update({(-4, -13 + b): 'e', (-3, -13 + b): 'i', (-4, -14 + b): 'p'})
        q = over(turn(body), hd, cr); return q, {}, {}
    seamed = {}
    if level > 1:                                     # by level the debt creeps round the back of his head
        for (x, y), c in list(hd.items()):
            m = (0, 0, -4, -3)[level] + seam(y + 20, t)
            if x <= m: hd[x, y] = hue(y, t, level) if x == m and c != 'k' else 'k'
    for y in range(-8 + b, max(y for _, y in red) + 1):          # where the wine cape ends the seam runs down its edge
        xs = [x for x, z in red if z == y]
        if xs:
            seamed[min(xs), y] = hue(y, t, level)
            if level > 1 and y > -7: seamed[min(xs) + 1, y] = 'p' if hue(y, t) == 'i' else 'w'
    return over(dark, ft, red, seamed, chest, arm, hd, cr), {}, {}
