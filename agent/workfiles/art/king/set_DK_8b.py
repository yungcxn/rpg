# set_DK_8b.py: the gap: two tall hooded ones hold a split crown over the slit between them, and the king is in there
from parts5_DK_8b import *
NAME = 'the gap'
LINE = 'Two tall hooded ones walk side by side and hold a crown over the gap between them. The king is in the gap, and whichever way you go round them, the gap faces you.'
LEVELS = ('they stand shoulder to shoulder; one yellow eye looks out of the slit between them and moves after you',
          'red fingers push the slit open from the inside and his face looks out, until the two press it shut again',
          'the gap stands open and goes deep; he is far back, and nearer each time you look, then all at once he hangs out of it with his mouth torn open, and it slams shut')
HALF = {1: '''
......o
.o....ou
.ou..oou
oouk.ouu
ouuukouu
uouuuouu
wrrwrrwr
wwkwwkww''', 2: '''
......o.
.o....ou
.ou...ou
oou..oouu
ouuk.ouuw
uouukouuw
uuouuouuu
wrrwrrwrr
wwkwwkwwk''', 3: '''
.......o.
.o.....ou
.ou....ou
oou...oouu
oouk..ouuw
ouuuk.ouuw
uouuukouuw
uuouuuouuu
wrrwwrrwwr
wrkwwrkwwr
.wkwwkwwkk'''}
# the hood of the one on the left: from the front its black opening hangs down to the gap
HOOD = {'down': '''
....kkk...
...kbnkk..
..kbnkkkk.
..kbnkkkkk
.kbnkkkknk
.kbnkkkkkk
.kbkkkkkkk
.kbkkkkkkk
.kbnkkkkkk
.kbnkkkkkk
kbnnkkkkkk
kbnkkkkkkk
kbnkkknkkk''', 'up': '''
....kkk...
...kbnkk..
..kbnnkkk.
..kbnkkkkk
.kbnkkknkk
.kbnkkknkk
.kbkkkknkk
.kbkkkknkk
.kbnkkkkkk
.kbnkkkkkk
kbnnkkkkkk
kbnkkkkkkk
kbnkkknkkk''', 'right': '''
..kkkk....
.kbbnkkk..
.kbnkkkkk.
kbnkkkkkkk
kbnkkkkknk
kbnkkkkkkk
kbkkkkkkkk
kbkkkkkkkk
kbkkkkkkkk
kbnkkkkkkk
.kbnkkkkkk
.kbnkkkkkk
kbnkkknkkk'''}
# the arm that holds his half of the crown: a sleeve, a wrist thin as bone, fingers up over the metal
ARM = '''
..kkk...
.kbyyyk.
kbnkkkk.
kbyynyyk
kbnkkkk.
kbyynyk.
.kbnkkk.
.kbyyk..
..kbn...
..kyb...
..kyb...
..kbn...
.kkkkk..
kbnkkkk.
kbnkkkk.
kkkkkk..'''
RUST = dict(b='u', n='w')
FOLD = folds([(0, 0, 'b'), (.1, .06, 'n'), (.2, .13, 'k'), (.5, .4, 'n'), (.58, .46, 'k'), (.8, .74, 'n'), (.86, .79, 'k')])
SIZE = {1: dict(x=0, top=-36, keys=[(-25, -10, 0), (-21, -12, 0), (-10, -11, 0), (3, -13, 0)]),
        2: dict(x=-1, top=-38, keys=[(-27, -11, 1), (-22, -14, 1), (-10, -12, 1), (3, -16, 1)]),
        3: dict(x=-4, top=-40, keys=[(-29, -14, 1), (-23, -17, 1), (-10, -14, 1), (3, -19, 1)])}
def breadth(level, wide, burst=False, blow=None):                         # half the gap's breadth at row y; wide 0 shut, 1 as far as this level opens
    top, pts = {1: (-18, [(-19, .6), (-15, 1.8), (-12, 2.6), (-8, 2.1), (-3, 1.2), (3, .8)]), 2: (-19, [(-20, 2), (-17, 6.5), (-12, 7.6), (-6, 8), (-1, 5.6), (3, 3)]),
                3: (-28, [(-29, .6), (-24, 1.8), (-18, 5), (-12, 7), (-4, 9), (3, 10.4)])}[level]
    if blow is not None: return lambda y: 0 if y < top else curve([(-29, .6), (-19, 3), (-13, 6.4), (-7, 6), (-3, 5.6 + 1.5 * blow), (3, 5.4 + 5 * blow)], y)
    if burst: pts = [(-29, .6), (-25, 5), (-20, 8.6), (-14, 9.4), (-6, 8), (3, 9.4)]
    return lambda y: 0 if y < top else max(.6, curve(pts, y) * wide)
def robe(fr, level, t, s, nod=0):                            # the left one (s -1) or the right one, whole, before the gap cuts him
    z = SIZE[level]; walk = fr.act == 'walk'; down_ = 0 if s < 0 else 2; lag = 0 if s < 0 else 4
    q = cloth([(y + (down_ if i < 2 else 0), l, r) for i, (y, l, r) in enumerate(z['keys'])], FOLD, hang(fr, t + lag, 1.1, .25))
    q = tongues(q, fingers(t + lag, walk, (-40, -10, 2), (-10, -5, 3), (-5, 10, 1)))
    hood = rows(z['x'] - 10 + nod, z['top'] + down_ + max(0, nod), HOOD[fr.dir])
    if s > 0 and fr.dir == 'right': hood = {(2 * (z['x'] + nod) - 11 - x, y): c for (x, y), c in hood.items()}       # both look where they go
    q = ringed(over(q, hood))
    if s > 0: q = {p: RUST.get(c, c) for p, c in q.items()}
    return q if s < 0 else mirror(q)
def pair(fr, level, t, nod):
    a, c = robe(fr, level, t, -1, nod), robe(fr, level, t, 1, nod)
    return over({p: q for p, q in c.items() if p[0] >= 0}, {p: q for p, q in a.items() if p[0] < 0})
TINY = '''
...kk...
..kwwk..
.kwwwwk.
.kkrrkk.
.ksrrsk.
.kkrrkk.
..kwwk..
.kwrwkk.
.kwwwkk.
.krwkwk.
.kkwkwk.
..kwkwk.
..kkkkk.'''
MID = '''
....k.kk...
..kkwkwkk..
.kwwkwwkwk.
.kwkwwkwwk.
.kkkkkkkkk.
.kwrkrrkwk.
.kkksrskkk.
..krrrrrk..
..kkrrrkk..
..kwwwwkk..
.kwwwkkwk..
.krwwkkkrk.
.kkwkkkkkk.
..kwwkkkk..
..kwkkwkk..
...kk.kk...'''
BUST = '''
.....kkkk......kkkk....
...kkwrrwk....kwrrwkk..
..kwrrwwwwk..kwwwwrrwk.
.kwrwwwkwwkkkkwwkwwwrwk
kwrwwkkwwkkkkkkwwkkwwwk
kwrwkkwwkkkkkkkkwwkkwwk
kwwkkkwwkkkkkkkkwwkkkwk
.kkk.kkkkkkkkkkkkkk.kk.'''                             # his shoulders, pushed out of the gap
CLAW = '''
....kkkkk....
...kwwrrwk...
...kwrrrwk...
....kwrrk....
....kwrrk....
...kwrrrrkk..
..kwrrrrrwwk.
.krkrwrkrkwrk
krk.krk.krkrk
krk.krk.krkkw
kwk.krk.krk.k
.k..krk.kwk..
....kwk..k...
.....k.......'''                                       # the one hand that comes out below
def lunge(fr, t):                                     # he is in front of them all at once: his own head, lower and nearer, the mouth torn open down to his chest
    f = at('idle', 'down', 0); dy = 3 if t < 18 else 4; m = {p: c for p, c in head(f, '8').items()} | eyes(f, 's', 's'); end = -1 if t < 18 else 1
    q = over(move(rows(-12, -11, BUST), 0, dy), move(rows(-1, -5, CLAW), 0, dy - 3), ringed(move(m, 0, dy)))
    top = -11 + dy
    for y in range(top, end + 1):
        n = y in (top, end); xs = range(-2 + (y == end), 2); q.update({(x, y): 'k' for x in xs}); q[-3 + (y == end), y] = 'r'; q[2 - (y == end), y] = 'r' if y < end - 2 else 'w'; q.setdefault((-4, y), 'k'); q[-4 + (y == end), y] = q[3 - (y == end), y] = 'w' if y < end - 1 else 'k'
    q.update({(x, end + 1): 'w' for x in range(-1, 2)}); q.update({(-2, top): 'y', (-2, top + 1): 'W', (1, top): 'y', (0, end): 'y'}); return q
def play(level, act, t):                              # (how wide the gap stands, who is in it)
    if act == 'walk': return (1, (.62, .72)[t % 6 in (1, 2, 3)], (.3, .42, .5, .42, .34, .3)[t % 6])[level - 1], 'man'
    if level == 1: return 1, 'man'
    if level == 2: return keyed(t, (0, 1), (11, 1), (13, .3), (18, .3), (19, .62), (21, .62), (23, 1)), 'man'
    return clock(t, (0, 1), (19, .1), (23, .55)), clock(t, (0, 'tiny'), (8, 'mid'), (12, 'man'), (17, 'face'), (19, 'none'), (23, 'tiny'))
DIM = dict(r='w', w='k', s='k', W='w')
def inner(fr, level, t, who, h, wide):                      # what stands in the gap: red dark that goes deep, the gap's own shape again and again, and him
    o = {}; b = fr.bob
    for y in range(-30, 4):
        for x in range(-12, 12):
            if abs(x + .5) >= h(y): continue
            k = next(i / 20 for i in range(1, 21) if abs(x + .5) < i / 20 * h(-10 + (y + 10) * 20 / i)) if level > 1 else 0
            gx, gy = (0, 0) if level == 2 else dict(tiny=(3.4, 7.5), mid=(5.2, 9.5), man=(7.6, 12), face=(0, 0), none=(0, 0))[who]
            lit = gx and level > 1 and ((x + .5) / gx) ** 2 + ((y + 10) / gy) ** 2 < 1; path = level == 3 and y > -4 and abs(x + .5) < 2.5 + .7 * (y + 4) and who != 'face'
            o[x, y] = 'w' if who == 'face' and y > -25 or lit or path or level == 3 and who in ('tiny', 'mid') and (.7 < k <= .8 or k > .95) else 'k'
    f = at(fr.act, 'down', t); m = man(f, '8'); hd = head(f, '8')
    m = {p: c if p in hd else DIM.get(c, c) for p, c in m.items()}
    if level > 1: m = {p: c if p in hd or c == 'r' and level == 3 and p[1] > -9 else 'k' for p, c in m.items()}      # his cloth is black, the gap's red behind it
    if level == 2: m = {p: c for p, c in m.items() if p in hd or p[1] < -1} | {(x, y): 'k' for x in range(-10, 9) for y in range(-8 + b, -5 + b)}      # both arms out against the cloth
    if level == 1: m = move(m, clock(t, (0, 1), (10, -2), (22, 1)), 0) if fr.act == 'walk' or t not in (8, 9, 20, 21) else {}
    if who == 'tiny': m = rows(-4, -16, TINY)
    if who == 'mid': m = rows(-6, -18, MID)
    if who in ('none', 'face'): m = {}
    if level > 1 and who != 'face': m = ringed(m)
    o.update({p: c for p, c in m.items() if p in o}); return {p: 'r' for p in o} if wide < .15 else o
def hands(level, act, t, h, b):                       # L2: his own fingers round both edges of the gap, pushing: they spread over the black cloth
    o = {}
    for s, y0, n in ((-1, -9, (3, 4, 4, 3)), (1, -7, (3, 4, 4, 3))):
        if s > 0 and act == 'idle' and 13 <= t < 19: continue                 # shut: only one hand is caught in it
        for i in range(4):
            y = y0 + 2 * i + b; e = math.ceil(h(y)); f = {**{(-e - j, y): 'r' for j in range(0, n[i])}, (-e + 1, y): 'w', (-e - n[i], y + 1): 'r'}; o.update(f if s < 0 else mirror(f))
    return o
def dress(fr, level, t):
    d = fr.dir
    if d == 'left': return turnq(dress(at(fr.act, 'right', t), level, t))
    b = fr.bob; walk = fr.act == 'walk'; wide, who = play(level, fr.act, t); h = breadth(level, wide, who == 'face', (0, .35, .8, 1, .7, .3)[t % 6] if walk and level == 3 else None); two = pair(fr, level, t, -1 if who == 'face' else 1 if who == 'none' else 0); body = over(two, {p: c for p, c in inner(fr, level, t, who, h, wide).items() if p in two})
    edge = {1: 'nw', 2: 'ww', 3: 'ww' if who == 'none' else 'rr'}[level]
    for x, y in two:                                  # the cloth's edge along the gap
        if y > -19 - 9 * (level == 3) and h(y) <= abs(x + .5) < h(y) + 1 and -28 < y < 2: body[x, y] = 'w' if edge == 'rr' and walk and y < -8 else edge[x > 0]
    if level == 2: body.update({p: c for p, c in ringed(ringed(hands(level, fr.act, t, h, b))).items() if h(p[1]) <= abs(p[0] + .5) and p in body or c != 'k'})
    g = HALF[level].split(); w = len(g[0]); sp = round((1, 1, 3)[level - 1] * wide); y = (-19, -19, -23)[level - 1]
    for s in (-1, 1):
        yy = y + (s > 0); q = over(ringed(low(HALF[level], -w - sp, yy)), rows(-w - sp - (3 if level == 3 else 4), yy - 5, ARM))
        body = over(body, q if s < 0 else mirror(q))
    if who == 'face': body = over(body, lunge(fr, t))
    return done(Look(tidy(body)))
