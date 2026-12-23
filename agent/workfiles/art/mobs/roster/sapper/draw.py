# draws cells.txt: a hooded man under a great powder keg. u w leather, o W his lenses, r the kegs, n y iron
import sys, os, math; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kit; from kit import _r as R, Cell, ink, stack
D = '''
.....uuuuu......
...uuuuuuuww....
..uuuuuuuwwww...
..uuuwwwwwwwww..
..uuwkkkkkkkww..
..uwkoWkkoWkkw..
..uwkookkookkw..
..uwwkkkkkkkww..
..uuuwwwwwwwww..
.uuuwwsswwwwwww.
.uuwwwwsswwwwww.
.eewwwwwsswwwee.
.eewkkkkkkkkwee.
.ee.nnnnnnnn.ee.
'''
R_ = '''
....uuuuuu....
..uuuuuuuuww..
.uuuuuuuwwwww.
.uuuuuwkkkkkw.
.uuuuwkkkkoWk.
.uuuuwkkkkook.
..uuuuwwkkkk..
.ssuuuwwwww...
.usssuuwwww...
.uuussuwwww...
.uuuuuwweee...
..kkkkkkeee...
..nnnnnneee...
'''
U = '''
.....uuuuu......
...uuuuuuuww....
..uuuuuuuwwww...
..uuuuuuuwwww...
..uuuuuuuwwww...
..uuuuuuuwwww...
..uuuuuuwwwww...
..uuuuwwwwwww...
..uuuwwwwwwwww..
.uuuwwwwwwwwwww.
.uuwwwwwwwwwwww.
.eewwwwwwwwwwee.
.eewkkkkkkkkwee.
.ee.nnnnnnnn.ee.
'''
LEG = {'D1': '...nnnnknnnn....\n...nnnk.knnn....\n...www...www....', 'D2': '...nnnnknnnn....\n...wwwk.knnn....\n........wwww....',
       'R1': '..nnnnknnnn...\n.nnnnk.knnnn..\n.wwww...wwww..', 'R2': '...nnnnnnn....\n...nnkwwnn....\n...wwwwww.....'}
LEG['D3'] = '\n'.join(l[::-1] for l in LEG['D2'].split('\n'))
HIT_D = '''
.....uuuuu......
...uuuuuuuww....
..uuuuuuuwwww...
..uuuwwwwwwwww..
..uuwkkkkkkkww..
..uwkoWkkoWkkw..
.uuwkookkookkww.
.uuwwkkkkkkkwww.
nuuuwwwwwwwwwwwn
nnuuwwwwwwwwwwnn
nnnwwee..eewwnnn
www..ee..ee..www
'''
HIT_R = '''
.......uuuuuu.......
.....uuuuuuuuww.....
...uuuuuuuuwwwww....
..uuuuuuuuwkkkkkw...
.uuuuuuuuwkkkkoWk...
.uuuuuuuuwkkkkook...
.uuuuuuuuuwwkkkk....
.nnuuuuuuuwwwww.....
nnnnkkuuuuuuwwwee...
nnnnnnnn.uuuuuuuee..
nnnkknnnn....uueee..
wwww.wwwww..........
'''
HIT_U = '''
.....uuuuu......
...uuuuuuuww....
..uuuuuuuwwww...
..uuuuuuuwwww...
..uuuuuuuwwww...
..uuuuuuwwwww...
..uuuuuuwwwww...
.uuuuuwwwwwwwww.
nuuuwwwwwwwwwwwn
nnuuwwwwwwwwwwnn
nnnwkkkkkkkkwnnn
www..........www
'''
DEAD = '''
....uuuuuu...............
..uuuuuuuuuuuww..........
.uuuuuuuuuuwwwwwwnnnnn...
.uuwwkkkkwwwwwwwwnnnnnww.
.uwwkkookwwwwwwwwnnnnnww.
..wwwkkkkwweewwwknnnnnnww
....wwww..eee....nnn..ww.
'''
KEG = '''
.wwwwwww.
rrrrrrrrw
kkkkkkkkk
rirrrrrww
rirrrrrww
rirrrrrww
kkkkkkkkk
rrrrrrrww
.wwwwwww.
'''
def letters(t, ax):
    rows = t.strip('\n').split('\n'); return {(x - ax, y - len(rows) + 1): c for y, r in enumerate(rows) for x, c in enumerate(r) if c != '.'}
def body(t, leg, ax, drop=0, bare=False):               # bare: without the hands, they hold the keg
    b = {(x, y - 3 + drop): v for (x, y), v in letters(t, ax).items() if not (bare and v == 'e')}
    return Cell(ink({**b, **letters(leg, ax)}))
def spark(i): return {(1, -10): 'u', (2, -11): 'u', (3, -12): 'W', (3, -13): 'o', (4, -12): 's', **({(4, -13): 'W', (2, -13): 's', (3, -14): 'o'} if i else {(4, -14): 'o', (5, -13): 's', (4, -13): 's'})}
def keg(i): return Cell({**ink(letters(KEG, 4)), **spark(i)})
def arms(*tubes): return Cell(ink({q: ('u' if q[1] > min(y for _, y in t) + 3 else 'e') for t in tubes for q in t}))
def arm(x0, y0, x1, y1): return R.tube((x0, y0, 1.7), (x1, y1, 1.7), smooth=False)
def barrel():                                           # the great powder keg on his back; feet row = its bottom
    f = R.Fig(); f.solid(R.poly((-6, -17), (6, -17), (7.6, -13), (8, -8.5), (7.6, -4), (6, 0), (-6, 0), (-7.6, -4), (-8, -8.5), (-7.6, -13)), 'w', 'r', 'r', 2)
    f.mark(R.poly((-6, -15), (-4, -15), (-4, -2), (-6, -2)), 'i')
    for y in (-13, -4): f.mark({(x, j) for x in range(-9, 9) for j in (y, y + 1)}, 'n'); f.mark({(x, y) for x in range(-7, -1)}, 'y')
    f.mark({(x, y) for x in (-2, 3) for y in (*range(-10, -5), -2, -15)}, 'w')
    f.mark({(x, -17) for x in range(-9, 9)}, 'u'); f.mark({(x, -16) for x in range(-9, 9)}, 'w')
    return Cell({**ink(f.px), (0, -19): 'u', (1, -20): 'u', (2, -21): 's', (0, -18): 'u'})
S = barrel()
lean = Cell({(x - y // 5, y): v for (x, y), v in S.px.items()})
down = [stack((S, 0, -5 + d), (body(D, LEG[l], 8, d), 0, 0)) for l, d in (('D2', 0), ('D3', 1))]
up = [stack((body(U, LEG[l], 8, d), 0, 0), (S, 0, -5 + d)) for l, d in (('D2', 0), ('D3', 1))]
right = [stack((S, -6, -5 + d), (body(R_, LEG[l], 5, d), 0, 0)) for l, d in (('R1', 0), ('R2', 1))]
K = keg(1)
wind_d = stack((S, 0, -5), (body(D, LEG['D1'], 8, 0, True), 0, 0), (K, 0, -20), (arms(arm(-7, -8, -6, -21), arm(7, -8, 6, -21)), 0, 0))
wind_u = stack((K, 0, -20), (arms(arm(-7, -8, -6, -21), arm(7, -8, 6, -21)), 0, 0), (body(U, LEG['D1'], 8, 0, True), 0, 0), (S, 0, -3))
wind_r = stack((S, -7, -3), (body(R_, LEG['R1'], 5, 0, True), 0, 0), (K, 5, -18), (arms(arm(0, -8, 2, -20)), 0, 0))
hit_d = stack((S, 0, -6), (Cell(ink(letters(HIT_D, 8))), 0, 0))
hit_u = stack((Cell(ink(letters(HIT_U, 8))), 0, 0), (S, 0, -3))
hit_r = stack((lean, -6, -5), (Cell(ink(letters(HIT_R, 9))), 0, 0))
dead = stack((R.spin(S, 1), -14, 1), (Cell(ink(letters(DEAD, 11))), 0, 0))
# the blast, in three pieces: middle, beam, end; turned by quarters for the four arms. a: 0 white hot, 1 fire, 2 going out
UP = (0, 1, 2, 4, 5, 6, 5, 2, 0, 1, 2, 3, 3, 2, 1, 0)     # tongues that lean outward, another row below
LOW = (1, 2, 2, 1, 0, 0, 1, 2, 4, 5, 4, 1, 0, 1, 2, 2)
def fire(shape, a):                                     # shape(x) -> half the width there
    T = (('o', 's', 'W', 'W'), ('r', 'o', 's', 'W'), ('w', 'r', 'o', 'o'))[a]; k = (.8, 1, .7)[a]; px = {}
    for x in range(16):
        h = shape(x)
        if h is None: continue
        hi, lo = h + (UP[x] - 2) * k * h / W[a], h + (LOW[x] - 2) * k * h / W[a]
        for y in range(-math.ceil(hi), math.ceil(lo) + 1):
            if -hi <= y <= lo: e = min(hi + y, lo - y); px[x, y] = T[0] if e < 1.6 else T[1] if e < 3.4 else T[2] if e < 5.4 else T[3]
    return px
W = (7, 6.5, 3.4)
beam = lambda a: fire(lambda x: W[a], a)
end = lambda a: fire(lambda x: W[a] * math.sqrt(max(0, 1 - (x / 15) ** 2)) if x < 15 else None, a)
def mid(a):
    r = (11, 10.5, 6)[a]; T = (('o', 's', 'W'), ('r', 'o', 's'), ('w', 'r', 'o'))[a]; px = {}
    for x in range(-13, 14):
        for y in range(-13, 14):
            d = math.hypot(x, y) - math.cos(math.atan2(y, x) * 8) * 1.2
            if d <= r: px[x, y] = T[0] if d > r - 2 else T[1] if d > r - 5 else T[2]
    return px
def edge(px): return Cell({q: v for q, v in ink(px).items() if 0 <= q[0] < 16})
def turn(px): return {(-y, x): v for (x, y), v in px.items()}
out = [('walk1_d', down[0]), ('walk2_d', down[1]), ('wind_d', wind_d), ('hit_d', hit_d), ('walk1_r', right[0]), ('walk2_r', right[1]), ('wind_r', wind_r), ('hit_r', hit_r),
       ('walk1_u', up[0]), ('walk2_u', up[1]), ('wind_u', wind_u), ('hit_u', hit_u), ('dead', dead), ('fx_keg1', keg(0)), ('fx_keg2', keg(1))]
for a in range(3): out += [(f'fx_mid{a}', Cell(ink(mid(a)))), (f'fx_beam{a}', edge(beam(a))), (f'fx_end{a}', edge(end(a)))]
R.write_cells(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'cells.txt'), out)
