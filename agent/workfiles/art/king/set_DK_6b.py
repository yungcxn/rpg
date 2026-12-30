# set_DK_6b.py: a boy held out like bait by somebody one cannot see: the crown up there is on that one's head
from parts5_DK_6b import *
NAME = 'the crown is on somebody taller'
LINE = 'The crown is not on his head. It is on whoever holds him.'
LEVELS = ('somebody tall, thin and black stands behind him under the crown, lays long fingers over his head and lifts his chin', 'under the crown two lights look out of two holes, a violet coat stands open and he hangs in it by his arms', 'the open coat is a mouth with teeth from top to hem; it shuts over him and opens again')
FLOATS = True
CROWN = '''
.......s........
s......so......o
so.....so......u
so..s..so.....uw
so..so.soo....uw
so..so.soo.k..uw
soo.so.soou.u.uw
sooosooooouuuuuw
kwwwwwwwwwwwwwwk
ssoouoouuouuuwww
soouuuuuuuuuwwww
kwwwwwwwwwwwwwwk'''
def crown(x, y, k, t): return hung(CROWN, x, y, k, t, 3, 'o', 's', 1.6)
# the dark under the crown: no face, two pits in it, far back in each a light
VOID = {'down': 'kkkkkkkkkkkkk kkkkkkkkkkkkk kknnkkkkknnkk kknkkkkkkknkk kknkkkkkkknkk kkknnkkknnkkk kkkkkkkkkkkkk', 'right': 'kkkkkkkkkkkkk kkkkkkkkkkkkk kkkkkkkkknnk. kkkkkkkkkknk. kkkkkkkkkknk. kkkkkkkknnkk. kkkkkkkkkkk..'}
def lights(d, look):                                  # look 0: straight at you, 1: down at him
    e = ((3, -1), (9, 1)) if d == 'down' else ((9, 1),)
    return {(x - 6, y): c for x, s in e for (x, y), c in ({(x, 3): 'W', (x, 4): 'W', (x - s, 4): 'y', (x, 5): 'b'} if look == 0 else {(x, 4): 'W', (x, 5): 'b'}).items()}
# the coat: y, outer left, inner left, inner right, outer right
COAT = {('down', 2): [(-33, -6, -5, 4, 5), (-26, -8, -6, 5, 7), (-22, -12, -9, 8, 11), (-17, -15, -12, 11, 14), (-10, -15, -11, 10, 14), (-3, -16, -9, 8, 15)],
        ('down', 3): [(-33, -6, -5, 4, 5), (-26, -8, -6, 5, 7), (-21, -13, -10, 9, 12), (-15, -16, -13, 12, 15), (-8, -17, -13, 12, 16), (0, -18, -12, 11, 17), (4, -20, -12, 11, 19)],
        ('right', 2): [(-33, -7, -2, 4, 5), (-26, -8, -2, 5, 6), (-22, -11, -3, 7, 8), (-17, -13, -5, 10, 11), (-10, -13, -5, 9, 11), (-3, -16, -5, 8, 10)],
        ('right', 3): [(-33, -7, -2, 4, 5), (-26, -9, -2, 6, 7), (-21, -12, -4, 8, 9), (-15, -14, -5, 11, 13), (-8, -15, -6, 11, 13), (0, -19, -6, 11, 13), (4, -24, -7, 11, 14)]}
LEFTF = folds([(0, 0, 'i'), (.14, .08, 'p'), (.45, .3, 'n'), (.6, .42, 'p'), (.75, .66, 'n'), (.85, .76, 'p')])
RIGHTF = folds([(0, 0, 'p'), (.3, .2, 'n'), (.5, .4, 'p'), (.7, .62, 'n'), (.85, .84, 'k')])
BACKF = folds([(0, 0, 'i'), (.05, .04, 'p'), (.17, .13, 'n'), (.23, .18, 'p'), (.38, .32, 'n'), (.43, .36, 'i'), (.47, .4, 'p'), (.6, .56, 'n'), (.67, .63, 'p'), (.8, .77, 'n'), (.86, .83, 'p'), (.94, .93, 'n')])
def throat(x, y, u, v):                               # wet: red where it opens behind him, long dark runs in it, a wet edge here and there
    k = (x + 40) % 9; w_ = abs(u - .5) + .5 * max(0, v - .72) + .02 * ((x * 5) % 7)
    return 'w' if w_ > .36 or v < .29 + .5 * (u - .5) ** 2 or k in (1, 6) and v > .38 + .05 * (x % 3) else 'r'
FANGS = {-1: ((.27, 4, 3), (.38, 6, 4), (.51, 4, 3), (.64, 5, 4), (.76, 9, 5), (.9, 5, 3)), 1: ((.32, 5, 4), (.45, 3, 3), (.57, 6, 4), (.7, 5, 3), (.82, 8, 5), (.94, 4, 3))}
def shut(t): return clock(t, (0, 0), (6, .08), (7, .14), (8, .2), (9, .27), (10, .34), (11, .75), (12, 1), (19, .7), (20, .3), (21, .1), (22, 0))
def coat(fr, level, t, c, sw):                        # (what is seen inside, the two halves with their edges)
    d = fr.dir; ks = COAT[d, level]; y0, y1 = ks[0][0], ks[-1][0]; inn, out = {}, {}
    mid = -1 if d == 'down' else 5
    for y in range(y0, y1 + 1):
        v = (y - y0) / (y1 - y0); a, b, e, f = at_keys(ks, y); s = sw(v); tight = 2.2 * c * math.sin(math.pi * min(1, v * 1.1))
        b, e = lerp(b, mid - .5, c), lerp(e, mid + .5, c); a, b, e, f = (round(q + s) for q in (a + tight, b, e, f - tight))
        for x in range(b, e + 1):
            u = (x - b + .5) / (e - b + 1)
            if level == 2: inn[x, y] = 'k' if v < .32 or u < .1 or u > .93 or v > .93 or v > .6 and (x - round(s)) % 5 == 3 else 'w'
            else: inn[x, y] = 'k' if v < .24 + .5 * (u - .5) ** 2 or u < .06 or u > .96 else throat(x - round(s), y, u, v)
        for x in range(a, b + 1): out[x, y] = LEFTF((x - a + .5) / (b - a + 1), v, x, y)
        for x in range(e, f + 1): out[x, y] = RIGHTF((x - e + .5) / (f - e + 1), v, x, y)
        if level == 2: out[b, y], out[e, y] = 'u' if y % 4 else 'o', 'w'
        else: out[b, y], out[e, y] = 'k', 'k'
    cuts = fingers(t, fr.act == 'walk', *(((-20, -11, 2), (-11, -3, 3), (3, 11, 3), (11, 20, 2)) if d == 'down' else ((-25, -14, 2), (-14, -4, 2), (4, 14, 2))))
    out = tongues(out, cuts, 'w'); return inn, out
def teeth(fr, level, t, c, sw):                       # few, long, no two alike, dirty at the root, bent down
    d = fr.dir; ks = COAT[d, level]; y0, y1 = ks[0][0], ks[-1][0]; mid = -1 if d == 'down' else 5; o = {}
    for side in (1, -1):
        for v, L, h in FANGS[side]:
            y = round(y0 + v * (y1 - y0)); a, b, e, f = at_keys(ks, y); px = {}; s = sw(v); x0 = round(lerp(b if side < 0 else e, mid + side * .5, c) + s)
            if v < .6: L = round(L * (.6 + .4 * c)); h = round(h * (.7 + .3 * c))
            if d == 'right': L = round(L * (.8 if side < 0 else .6))
            for i in range(-1, L):
                n = max(1, round((h - .6) * (1 - (i + .5) / L))); m = y + round(1.6 * (max(0, i) / L) ** 2 * h / 3)
                for j in range(n):
                    px[x0 - side * (i + 1), m + j] = 'w' if i < 0 else ('b' if i == 0 else 'W' if j < n - 1 or n == 1 else 'y') if side < 0 else ('b' if i == 0 else 'W' if j == 0 and i > 1 else 'y')
            o = over(o, ringed({p: q for p, q in px.items() if a + s - 1 < p[0] < f + s + 1 and p[1] < y1}))
    return o
# the boy as he hangs
HANG = {'down': '''
.kppppppppk.
.kpppppkppk.
.kbbbpnnnbk.
..kbbbnnnk..
..kbbnbnnk..
..kbbbnnnk..
..kpkkkknk..
..kbnkknnk..
..kbnk.knk..
..kbnk.knk..
...kyk.kbk..
...kyk..kbk.
....k....k..''', 'right': '''
.kpppppk..
.kpppppbk.
.kppnpbbk.
..kpnnbbk.
..kppnbbk.
..kppnbbk.
..kpkknnk.
..kpknnk..
.kppknnk..
.kpknbnk..
..kknbk...
...kybk...
...kybk...
....kk....'''}
def sleeve(pts, hand_): return ringed({**limb(pts, 'b', 'n', 3), **{(pts[-1][0] + a, pts[-1][1] + b): c for a, b, c in hand_}})
def boy(fr, t, side_, legs_=0, drop=0):               # side_ -1..1: the way his head has fallen
    d = fr.dir; b = fr.bob; g = HANG[d].split(); tr = rows(-6 if d == 'down' else -5, -13, HANG[d])
    if legs_: tr = lines({(x + round(legs_ * max(0, (y + 7) / 6)), y): c for (x, y), c in tr.items()}, lambda x, y: 0)
    h = move(head(fr, '6'), 0, -b); x0 = 0 if d == 'down' else 1
    h = {(x + round(2 * side_ + side_ * -.16 * (y + 11)), y + (abs(side_) > .5)): c for (x, y), c in h.items()} if d == 'down' else {(x + 1 - round(.12 * (y + 11)), y + 1): c for (x, y), c in h.items()}
    h = plugged(h)
    A = lambda *p: ringed({**limb(p, 'y', 'b'), **{(round(x), round(y)): 'b' for x, y in p[1:-1]}})      # his bare arms, the sleeves slid down
    if d == 'down': arms = over(ringed(limb([(-5, -11), (-8, -10)], 'b', 'n')), A((-9, -11), (-11, -13), (-12, -20)), ringed(limb([(4, -10), (7, -9)], 'n', 'n')), A((8, -9), (10, -11), (11, -17)))
    else: arms = over(ringed(limb([(-3, -10), (-5, -12)], 'b', 'n')), A((-6, -13), (-7, -15), (-6, -20)))
    return tr, arms, h
def plugged(px):
    o = dict(px)
    for x, y in list(px):
        for a, b in N4:
            q = (x + a, y + b)
            if q not in o and sum((q[0] + i, q[1] + j) in px for i, j in N4) >= 3: o[q] = px.get((q[0], q[1] + 1), px.get((q[0] - 1, q[1]), 'k'))
    return o
def grips(d, dy):                                     # black fingers close round each wrist, out of the dark of the coat
    G = lambda x, y, m: {(x + (i if m > 0 else 3 - i), y + j): c for j, r in enumerate(('nnb.', '....', '.nnb')) for i, c in enumerate(r) if c != '.'}
    if d == 'right': return move(ringed(G(-7, -20, 1)), 0, dy)
    return move(over(ringed(G(-13, -20, 1)), ringed(G(10, -17, -1))), 0, dy)
# level 1: the one who stands behind him: black, a long thin neck, hanging shoulders, nothing else to see; y, left, right
TALL = {'down': [(-31, -3, 2), (-27, -3, 2), (-25, -5, 4), (-22, -8, 7), (-20, -8, 7), (-17, -6, 5), (-1, -5, 4)],
        'right': [(-31, -4, 1), (-27, -5, 0), (-24, -8, 0), (-21, -10, 0), (-16, -10, -1), (-6, -9, -1), (-1, -10, -1)],
        'up': [(-31, -3, 2), (-27, -3, 2), (-25, -5, 4), (-22, -8, 7), (-20, -8, 7), (-17, -4, 3), (-8, -3, 2), (1, -4, 3)]}
def tall(d, dip, sw):                                 # dip: how far the crown has sunk, the neck gives way
    o = {}; ks = TALL[d]
    for y in range(-31 + dip, ks[-1][0] + 1):
        a, b = at_keys(ks, y - dip * max(0, min(1, (-22 - y) / 6))); s = sw((y + 31) / 31)
        a, b = round(a + s), round(b + s)
        for x in range(a, b + 1): o[x, y] = 'n' if x == a or x == b and y % 5 < 3 or d == 'up' and y > -24 and x - a == 4 and y % 7 else 'k'
    return ringed(tongues(o, lambda x: (x * 3) % 4 * .7, ''))
def holds(d, k, up):                                  # his two hands: one over the hair from above, one round the jaw; k 0..1 how tight, up: the chin is lifted that far
    u = -up; F = lambda *p: finger(p, 'b', 'y', 'n'); A = lambda *p: ringed(limb(p, 'n', 'k'))
    if d == 'down': return over(
        A((-8, -21), (-14, -14), (-12, -11), (-9, -13)), move(many([F((-8, -13), (-6, -14), (-6, -11 + k)), F((-8, -15), (-6, -18), (-4, -17 + k)), F((-8, -16), (-6, -21), (-2, -21), (0, -18 + k))]), 0, u + 1),
        A((7, -21), (12, -13), (12, -8), (8, -8)), many([F((8, -7), (5, -7), (3, -8)), F((8, -9), (5, -9 + u), (1, -8 + u), (-3, -10 + u)), F((8, -10), (7, -13 + u))]))
    if d == 'right': return over(
        A((-7, -21), (-13, -17), (-9, -20), (-6, -20)), many([F((-6, -17), (-4, -17), (-3, -15 + k)), F((-6, -20), (-3, -21), (1, -20), (2, -18 + k))]),
        ringed(limb([(-6, -19), (-10, -11), (-6, -7), (-4, -7)], 'b', 'n')), many([F((-3, -6), (0, -5), (2, -6)), F((-3, -8), (1, -8 + u), (4, -9 + u))]))
    return over(A((-8, -21), (-14, -14), (-12, -11), (-9, -13)), many([F((-9, -15), (-7, -19), (-5, -20)), F((-9, -14), (-6, -16), (-5, -15))]),
        A((7, -21), (12, -13), (11, -9), (8, -10)), many([F((8, -11), (6, -14), (5, -13)), F((8, -9), (5, -11), (4, -9))]))
def pose(fr, t, level):                               # crown: x, y, tilt; how tight
    if fr.act == 'walk': return (1.2 * wave(t, 2, -.1), 1 if t % 12 in (3, 4, 9, 10) else 0, .05 * wave(t, 2), 0) if level > 1 else (wave(t, 1, -.1), 1 if 6 < t < 15 else 0, 0, 0)
    if level == 1: return 0, clock(t, (0, 0), (5, 1), (8, 2), (11, 3), (13, 4), (15, -1), (17, 0)), clock(t, (0, 0), (9, -.05), (15, 0)), clock(t, (0, 0), (5, .5), (10, 1), (18, 0))
    return 0, clock(t, (0, 0), (7, 1), (10, 2), (19, 1), (22, 0)), 0, 0
def dress(fr, level, t):
    d = fr.dir
    if d == 'left': return turnq(dress(at(fr.act, 'right', t), level, t))
    walk = fr.act == 'walk'; side = d == 'right'; up = d == 'up'; sx, sy, k_, tight = pose(fr, t, level); behind, front, ground = {}, {}, {}
    ground = tidy({p: c for p, c in dents(fr, t, 10, 1 + (level > 1), back=4).items() if -33 < p[0] < 32 and -44 < p[1] < 19}) if walk or level < 3 else {}
    x0 = (-1 + 2 * walk) if side else 0; k0 = .16 if side else -.1 * (-1 if up else 1)
    if level == 1:
        him = man(fr, '6'); hx = head(fr, '6'); b = fr.bob; lift = 3 if not walk and 15 <= t <= 17 else 1
        him = over({p: c for p, c in him.items() if p not in hx}, move(hx, 0, -lift if not up else 0))
        him = {**{(x, fr.head[3] + i): 'kkbyybbnkk'[x + 5] for x in range(-5, 5) for i in (0, 1, 2)}, **him} if d == 'down' else plugged({**{(x, fr.head[3] + i): 'kybbk'[x + 1] for x in range(-1, 4) for i in (0, 1)}, **him} if side else him)
        dy = round(sy); hs_ = move(holds(d, tight, lift), 0, b); s1 = hang(fr, t, 1.2, .4); x1 = round(sx); sw = lambda v: x1 * (1 - v) + (-abs(s1(v)) - v if side and walk else s1(v))
        tl = tall(d, dy, sw); cr = crown((-2 if side else 0) + sx, -32 + sy, k0 + k_, t); tl = over(tl, ringed(rows(-6 + round(sx) - side, -31 + dy, ' '.join(('kkkkkkkkkkkk nkkkkkkkkkkk nkkkkkkkkkkk nkkkkkkkkkkk .nkkkkkkkkk. ..nkkkkkkk..').split()))))     # a head without a face
        return done(Look(over(him, tl, hs_) if up else over(tl, him, hs_), {}, cr, {}, ground))
    c = 0 if level == 2 else .1 + .1 * wave(t, 4) if walk else shut(t)
    s0 = hang(fr, t, 1.6, .5); sw = (lambda v: -abs(s0(v)) - 1.5 * v) if side and walk else s0
    if up: return back(fr, level, t, c, sw, x0 + sx, sy, k0 + k_, ground)
    inn, out = coat(fr, level, t, c, sw); hs = (-1 if t < 13 else 1 if t < 22 else 0) if not walk else (1 if t % 12 < 6 else .4)
    if level == 2 and not walk: hs = clock(t, (0, -1), (12, -.5), (13, 1), (21, .4), (22, -.6))
    lag = 0 if not walk else (-1.6 if side else 1.2 * wave(t, 4, .1)); jerk = 0 if walk else -clock(t, (0, 0), (12, 1), (14, 0)) if level == 2 else 0
    tr, arms, h = boy(fr, t, hs, lag); hh = jerk
    halves = ringed(out); tt = teeth(fr, level, t, c, sw) if level == 3 else {}
    first = tt if c < .5 else {}; tt = {} if first else tt
    body = over(ringed(inn), halves, first, move(tr, 0, hh), move(arms, 0, hh), move(h, 0, hh + 1), move(grips(d, hh), 0, 0))
    if level == 2 or walk:                            # his breath: it sinks out of the dark onto the boy's hair
        a = clock((t - 2) % N, (0, 0), (2, 1), (5, 2), (8, 3), (10, -1))
        if a >= 0: body.update({p: q for p, q in rows(-1 + side * 3, -25 + a, ('.nn. n...', '.nbn. nn..n', '.nn.n n..n. .n...', '..n.. n...n')[a]).items() if body.get(p) in ('w', 'r', 'k')})
    look_ = 0 if 12 <= t <= 18 and not walk else 1
    v = rows(-6, -32, VOID[d]); lx = lights(d, look_); v.update({(x, y - 32): q for (x, y), q in lx.items()}); v = move(v, round(x0 + sx) + side, round(sy))
    body = over(body, halves if c >= .5 else {}, tt, v)
    return done(Look(body, {}, crown(x0 + sx, -33 + walk + sy, k0 + k_, t), {}, ground))
PALM_ = '..i.... i.ini.. ininini ininini inininn .iiippn .iipppn ..ippn. ...nn..'
PRESS = {(x, y): 'p' for x in range(-12, 12) for y in range(-23, -4) if ((x + .5) / 12) ** 2 + ((y + 14) / 10) ** 2 <= 1}
PRESS.update({p: 'n' for a in (((-6, -21), (-9, -24)), ((5, -21), (8, -24)), ((-5, -9), (-8, -4)), ((4, -9), (7, -4)), ((0, -5), (0, -1))) for p in line(a)})
PRESS.update({p: 'i' for a in (((-5, -22), (-7, -25)), ((3, -22), (5, -25)), ((-6, -8), (-10, -4)), ((-1, -5), (-2, -1))) for p in line(a)})
PRESS.update(rows(-5, -22, '..iiiiii.. .iippppnn. iippppppnn ikkkppkkkn ikkkppkkkn ipkkipkkpn ippniinppn .ippnnppn. .ipkkkkpn. .inkkkknn. ..nkkkkn.. ..nkkkkn.. ..pnkknn.. ..ipnnpn.. ...ippn...'))
PRESS.update(rows(-12, -19, PALM_)); PRESS.update({(-1 - x, y): c for (x, y), c in rows(-12, -15, PALM_).items()})
def back(fr, level, t, c, sw, x, sy, k, ground):
    ks = COAT['down', level]; y0, y1 = ks[0][0], ks[-1][0]; o = {}
    for y in range(y0, y1 + 1):
        v = (y - y0) / (y1 - y0); a, _, _, f = at_keys(ks, y); s = sw(v); tight = 3 * c * math.sin(math.pi * min(1, v * 1.1)); a, f = round(a + s + tight), round(f + s - tight)
        for q in range(a, f + 1): o[q, y] = BACKF((q - a + .5) / (f - a + 1), v, q, y)
    walk = fr.act == 'walk'; cuts = fingers(t, walk, *((-20, -8, 3), (-8, 0, 2), (0, 9, 3), (9, 20, 2))); o = ringed(tongues(o, cuts, 'uw'))
    feet_ = {}
    if level == 2:
        l = round(1.2 * wave(t, 4, .1)) if walk else 0; feet_ = move(rows(-4, -4, 'kbk.kbk. kyk.kbk. kyk..kbk .k....k.'), l, 0)
    if level == 3 and 11 <= t <= 19: o.update({(x + round(sw(.5)), y): c_ for (x, y), c_ in PRESS.items()})      # he screams into the cloth from inside: the same drawing standing and walking
    if level == 2 and not walk and 13 <= t <= 17:      # his hand from inside
        o.update(rows(-8, -17, 'i..i.i.. pi.pipi. .pipipn. .ippppnk ..ipppnk ..ippnk. ...nnk..'))
    return done(Look(over(feet_, o), {}, crown(x, -33 + sy, k, t), {}, ground))
