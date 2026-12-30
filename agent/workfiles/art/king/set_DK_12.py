# set_DK_12.py: the kings he beat: small beaten kings on taut ropes, and his boot on the neck of one
from parts3_DK_10 import *
NAME = 'the kings he beat'
LINE = 'He drags the kings he beat behind him, and stands on the neck of one.'
LEVELS = ('He tugs at a rope, and an empty crown jumps after him over the grass.',
          'The first king he beat lies on the rope: he is dragged along by his hands, and pulled off his knees again. A strip of his red robe is sewn into the cape.',
          'Two kings now. At every stop one of them lies under his boot and the other bows his head. Their crowns are bent into his.')
FLOATS = True
CROWN = {1: '''
...s.......o...
...s...s...o...
.o.ss.sso.oo.y.
.oosssssoooooy.
.ossWssssooouu.
ssWsssssoooooou
sskksskksookkou
uuuuuuuuwwwwwww''', 2: '''
......W........
..y...Wy....s..
..y..WWy...so..
.WWy.WWyy.sso..
.WWyyWWyysssoo.
.WWWWWyybWssoo.
yyyyybbbssssoou
ssssssssooooouu
sskksskksookkou
uuuuuuuuuwwwwww''', 3: '''
.......s........
......ssW...y...
.W....sso...Wy..
.Wy..ssso..WWy..
.WWy.sssooWWyy..
.WWyyssroowWyyb.
.WWWWsrrooWyybb.
..yybssrooyybb..
uooosssssoooouuw
sssWssssssoooouu
sskksskkssookkou
.uuuuuuuuwwwwww.'''}
COAT = '''
....yybbbn....
..yybbssbbnn..
.ybbbbsobbbnn.
.yybbbssbbnbn.
.ybybbsobbnbn.
.ybybbssbbnbn.
.ybuuuuuwwwbn.
.oobbbsobbnou.'''
SIDE = '''
..ybbbn...
..ybbbbn..
..ybbbbn..
..ybbbbn..
..ybbbbn..
..ybbbbn..
..uuuuww..
..ybbbbn..'''
# the beaten: men with hair, a beard and a small crown, tied by the wrists: a body, a head, a crown, each its own piece. the one in red black haired (white he is santa), the one in blue brown
RED = dict(R='r', r='w', H='n', h='k', c='s', d='o', f='o', g='u')
BLUE = dict(R='y', r='b', H='u', h='w', c='W', d='y', f='o', g='u')
HEAD = '.HHHHH.. HHHHHf.. HHHffff. HhHfkff. HhHffffg .hHHfff. ..hHHHH. ...hHh..'
RING_ = 'c..c..c. ccc.ccd. .cccccd. .ddddd..'
KNEELS = '....RRRRr..... ...RRRRRRr.... ...RRrRRRRr... ..RRRrRRRfff.. ..RRrRRRrggfff ..RRrRRRrr.gff .RRRRRRRRRRr.. uuRRRRRRRRRRr. uu.rrrrrrrrrr.'
DRAGGED = '......RRRRRR.......... ...RRRRRrRRRRr........ .RRRRRRrRRRRRRr....... uuRRRRrrRRRRRff....... uuRRrrrRRRrrrffffffff. uu.rrrrrrrrrr.ggggffff'
FELLED = '...RRRRR....... .RRRRRRRRRRR... RRRrRRRRRRRRr.. RRRrRRRrRRRrrr. uRRrRRrrRRrrr.. uurrrrrrrrr....'
def tint(text, m): return ' '.join(''.join(m.get(c, c) for c in r) for r in text.split())
def rope(a, b, sag=0.):                               # a taut rope: a light and a dark strand in turn
    n = max(2, round(2 * max(abs(a[0] - b[0]), abs(a[1] - b[1])))); o = {}
    for i in range(n + 1):
        u = i / n; x, y = round(lerp(a[0], b[0], u)), round(lerp(a[1], b[1], u) + sag * 4 * u * (1 - u)); o[x, y] = 'so'[(x + y) // 2 % 2]
    return o
def cape(fr, t, lv, d):
    K = {'down': [(-10, -7, 6), (-7, -9, 8), (0, -10 - lv, 9 + lv)], 'up': [(-11, -6, 5), (-9, -8, 7), (0 + (lv > 2), -9 - lv, 8 + lv)], 'right': [(-10, -6, -1), (-7, -8, -1), (0 + (lv > 2), -10 - 2 * lv, 0)]}[d]
    sw0 = hang(fr, t, 2., .5); walk = fr.act == 'walk'
    sw = (lambda v: -abs(sw0(v)) - (2 * v if walk else 0)) if d == 'right' else sw0
    red = [(.04, .02, 'r'), (.2, .19, 'w'), (.25, .24, 'r'), (.3, .3, 'w')] if lv > 1 else [(.05, .04, 'b'), (.3, .28, 'n')]
    blue = [(.68, .68, 'y'), (.74, .74, 'b'), (.8, .8, 'y'), (.88, .88, 'b'), (.95, .95, 'n')] if lv > 2 else [(.68, .68, 'n'), (.74, .74, 'b'), (.86, .85, 'n')]
    f = folds([(0, 0, 'y'), *red, (.34, .34, 'b'), (.4, .4, 'n'), (.46, .46, 'b'), (.6, .6, 'n'), (.65, .65, 'n'), *blue] if d != 'down' else [(0, 0, 'y'), (.06, .05, 'r' if lv > 1 else 'b'), (.16, .16, 'w' if lv > 1 else 'n'), (.3, .3, 'k'), (.7, .7, 'n'), (.86, .84, 'y' if lv > 2 else 'b'), (.95, .94, 'n')])
    c = cloth(K, f, sw, fr.bob); w = 12
    c = tongues(c, (lambda x: 2 * (abs(x + .5) / w) ** 2.2) if d != 'right' else (lambda x: 0), 'uo')
    c = {**c, **{p: 's' for p in c if c[p] == 'o' and p[0] < 2}}
    return cut(c, lambda x, y: y < -3 or abs(x + .5) > 6) if d == 'down' else c
def man(kind, at_, body, hx, hy, slip=0, lift=0, eyes_=''):    # one of the beaten: body its grid, the head at hx, hy; slip, lift: his crown slides or jumps; eyes_ the letters for an open eye
    m = (RED, BLUE)[kind]; q = rows(0, 0, tint(body, m)); h = rows(hx, hy, tint(HEAD, m)); cr = rows(hx + slip, hy - 3 - lift, tint(RING_, m))
    if eyes_: h |= {(hx + 4, hy + 3): eyes_[0], (hx + 5, hy + 3): eyes_[1]}
    return move(stack(q, h, cr), *at_)
def dragged(kind, x, y, nod=0, lift=0, slope=0.):     # pulled over the grass by his wrists; x, y the place of his hands; slope: how much his feet lie further up or down the grass
    m = (RED, BLUE)[kind]; q = {(a, b + round(slope * (21 - a))): c for (a, b), c in rows(0, 0, tint(DRAGGED, m)).items()}; k = round(slope * 6)
    return move(stack(q, rows(12, -4 + nod + k, tint(HEAD, m)), rows(12, -7 + nod + k - lift, tint(RING_, m))), x - 21, y - 5)
def kneels(kind, x, y, lean=0, bow=0, lift=0):        # on his knees, bound hands before him; x, y the lowest row of his feet; lean: pulled over by the rope
    q = man(kind, (0, 0), KNEELS, 4 + bow, -6 + bow, bow // 2, lift); return {(x + a + round(lean * max(0, 8 - b) / 8), y + b - 8): c for (a, b), c in sorted(q.items(), key=lambda k: k[0][1])}
def felled(kind, x, y, p, slip):                      # flat on his belly, the boot on his neck: p how deep it presses
    q = man(kind, (0, 0), FELLED, 13, -3 + p, slip, 0, 'Wk' if p else ''); arm_ = rows(10, 5, tint('fffffffff.ff .ggggfffffg. .......ff...', (RED, BLUE)[kind])); return move(stack(q, arm_), x, y)
LOOSE = ('.s..s..o. .ss.so.oo .ssssooou .srssroou ..uuuuww.', '..s..s... .ss.ss..o .sssssooo sssssooou .uuwwwww.', '....s.... .s.ss..o. .sssssoo. .sssroou. ..uuwww..')
SPARKLE = ('.W. WsW .W.', 'W.W .s. W.W', 's.s ... s.o')
CLOD = ('.uu uuw .ww', 'u.. .uw w..', '..u u.. ...')
def puff(x, y, a, sx=1):                              # earth or a spark thrown up: two pieces, a 0..5
    if not 0 <= a <= 5: return {}
    o = {}
    for vx, vy in ((1.3, 2.2), (-.8, 1.7)): o |= rows(round(x + sx * vx * a), round(y - vy * a + .45 * a * a), CLOD[a // 2])
    return o
def hopping(u, h): return round(4 * h * u * (1 - u)) if 0 < u < 1 else 0
def leg_up(x0, y0, x1, y1):                           # his leg, the knee high, the boot on the neck: x1, y1 the middle of its sole
    kx, ky = x1 - 3, min(y0, y1) - 3; cells = {}
    for (a, b), (c, d_) in (((x0, y0), (kx, ky)), ((kx, ky), (x1 - 1, y1 - 3))):
        for i in range(17):
            px, py = round(lerp(a, c, i / 16)), round(lerp(b, d_, i / 16))
            for j in range(3): cells[px + j, py] = 'n' if j == 2 else 'b'
    for (x, y) in list(cells): cells[x, y] = 'y' if (x, y - 1) not in cells else cells[x, y]
    cells |= {(x, y + 1): 'n' for x, y in cells if (x, y + 1) not in cells and x < kx}
    return stack(cells, rows(x1 - 2, y1 - 3, 'ouuw.. ouuw.. ouuuw. wwwwww'))
JERK = (0, 1, 2, 3, 1, 0); SAG = (1.6, 1., .4, 0, 0, .8)          # he lies, the rope goes taut, he comes after with a jerk
def captives(fr, t, lv, d):                           # (behind him, before him, ropes, ground, air) in the right hand drawing
    walk = fr.act == 'walk'; back, front, ropes, air = [], [], [], {}; hand = {'down': (-6, -3), 'right': (-2, -5), 'up': (-6, -3)}[d]
    if walk:
        if lv == 1:
            x, y = {'down': (-17, -6), 'right': (-22, 2), 'up': (-9, 14)}[d]; u = (t % 6) / 6; h = hopping(u, 5); g_ = LOOSE[(t % 6 // 2)]
            back.append(rows(x - 4, y - 4 - h, g_)); ropes.append(rope(hand, (x + (3 if d != 'up' else 0), y - 3 - h), .8)); air |= puff(x, y, t % 6, -1); return back, front, ropes, air
        sl = {'down': -.4, 'right': 0, 'up': .4}[d]    # they lie the way the rope pulls: up the grass when he comes down, down it when he goes up
        for i, (x, y) in enumerate({'down': [(-9, 4), (-7, -8)], 'right': [(-9, 6), (-7, -6)] if lv > 2 else [(-9, 4)], 'up': [(-9, 3), (-3, 10)]}[d][:lv - 1]):
            s = (t + 3 * i) % 6; j = min(JERK[s], 2); nod = 1 if s in (4, 5) else 0; x -= j; y += round(sl * j)
            (front if d == 'up' or i == 0 else back).append(dragged(i, x, y, nod, 1 if s == 4 else 0, sl)); r = rope({'down': (-7, -6), 'right': (-4, -7), 'up': (-2, -2)}[d] if i else hand, (x, y), SAG[s])
            if d != 'up' and i: back.append(r)
            else: ropes.append(r)
            if s in (3, 4, 5): air |= puff(x - 20, y + round(20 * sl), s - 3, -1)
        return back, front, ropes, air
    if lv == 1:
        x, y = {'down': (-19, 4), 'right': (-19, 3), 'up': (-19, 4)}[d]; a = t - 8; h = hopping(a / 8, 6); x += round(tide(t, (8, 0), (16, 3), (18, 3), (23, 0)))
        g_ = LOOSE[0 if a < 0 or a > 7 else (1, 1, 2, 2, 2, 2, 1, 1)[a]]; front.append(rows(x - 4, y - 4 - h, g_)); hand = (hand[0] + (1 if 7 <= t <= 9 else 0), hand[1] - (1 if 7 <= t <= 9 else 0))
        ropes.append(rope(hand, (x + 3, y - 3 - h), 0 if 7 <= t <= 16 else 1.2))
        if a in (8, 9, 10): air |= rows(x - 6, y - 5, SPARKLE[a - 8])
        return back, front, ropes, air
    x, y = {'down': (-31, 5), 'right': (-30, 3), 'up': (-31, 5)}[d]
    if lv == 2:                                       # he tugs: the kneeling king is pulled off his knees onto his face, and gets up again slowly
        ln = clock(t, (0, 0), (7, 2), (8, 4), (16, 3), (19, 2), (21, 1), (23, 0)); flat_ = 9 <= t <= 15; pull = 1 if 7 <= t <= 12 else 0; hand = (hand[0] + 2 * pull, hand[1] - pull)
        if flat_: hx, hy = x + 23 - (t > 10), y - 1; front.append(dragged(0, hx, hy, 1 if t in (9, 10) else 0, 2 if t == 9 else 1 if t == 10 else 0))
        else: hx, hy = x + 13 + round(ln * .5), y - 3; front.append(kneels(0, x, y, ln, 1 if ln < 2 else 0, 1 if t == 8 else 0))
        ropes.append(rope(hand, (hx, hy), 0 if pull else 1.6 if not flat_ else 1.))
        if 9 <= t <= 14: air |= puff(x + 18, y, t - 9)
        return back, front, ropes, air
    p = tide(t, (6, 0), (11, 2), (16, 2), (22, 0)); bow = 1 if 10 <= t <= 19 else 0; X, Y = {'down': (1, 1), 'right': (2, -2), 'up': (6, -5)}[d]      # the old one bows when the other is pressed down
    front.append(kneels(0, x, y, 0, bow)); ropes.append(rope(hand, (x + 13, y - 3), 1.6)); q = felled(1, X, Y, p, 1 if p == 2 else 0)
    if d == 'up': back.append(q)
    else: front.append(q); front.append(leg_up(*((1, -4) if d == 'down' else (-1, -5)), X + 10, Y + 1 + p // 2))
    if 10 <= t <= 15: air |= puff(X + 21, Y + 5, t - 10)
    return back, front, ropes, air
def tide(t, *keys): return round(keyed(t, keys))
def dress(fr, level, t):
    d = side(fr); rt = fr.dir != 'left'; lv = level; M = lambda px: flip(px, rt); b = fr.bob; walk = fr.act == 'walk'
    c = cape(fr, t, lv, d); lg = legs(fr, 'b', 'n', 'u', 'w'); back, front, ropes, air = captives(fr, t, lv, d)
    if lv == 3 and not walk and d != 'up': lg = {p: q for p, q in lg.items() if p[0] < 0} if d == 'down' else lg
    if d == 'down': body = stack(c, lg, rows(-7, -10 + b, COAT))
    elif d == 'up': body = stack(lg, c)
    else: body = stack(M(c), lg, M(rows(-5, -10 + b, SIDE)), M(arm(fr, 1, 'y', 'b', 'oo', y=-9 + b)))
    body |= rim(headpx(fr)) if d == 'up' else headpx(fr)
    body |= crown(CROWN[lv], fr, t, x0=-7 - (lv == 3), wide=5, dx={'right': -1, 'left': 1}.get(fr.dir, 0))
    if d == 'down': ropes = [*ropes, rows(-7, -4 + b, 'oo ou')] if lv < 3 or not walk else [*ropes, rows(-7, -4 + b, 'oo ou'), rows(5, -5 + b, 'oo ou')]
    R = [M(r) for r in ropes]; back = [M(q) for q in back]; front = [M(q) for q in front]
    body = stack(*back, *([] if d == 'down' and walk else R), body, *front) if d == 'up' and walk else stack(*back, body, *R, *front)
    return done(body, fr, glow=M(air))
