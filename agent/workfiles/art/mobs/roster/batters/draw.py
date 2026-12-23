# draws cells.txt: the man in letters, his iron bat laid through his fists. e o u skin, u w leather, b y W iron
import sys, os, math; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kit; from kit import _r as R, Cell, ink, stack
HEAD = '''
....eeeee.....
...eeooooo....
..eeooooooo...
..eoooooooo...
..ooooukkkkk..
..ooouookWoo..
..ooouoooooou.
...uowwwwwwo..
....uwkwkww...
'''
WALK1 = '''
...uuuwwwww....
..uuuuuuwwww...
..uoouuuwwwww..
..eeoouuwwwww..
..eooouuwwwee..
..uooooooooeeo.
...uoooooooooo.
...wuuuuuwwoo..
...kkkkkskkkk..
...nnnnnnnnnn..
...nnnnnknnnn..
...nnnnkknnnn..
...nnnk.knnnn..
...uww...uww...
...uwww..uwww..
'''
WALK2 = '''
...uuuwwwww....
..uuuuuuwwww...
..uoouuuwwwww..
..eeoouuwwwww..
..eooouuwwwee..
..uooooooooeeo.
...uoooooooooo.
...wuuuuuwwoo..
...kkkkkskkkk..
...nnnnnnnnn...
....nnnnnnn....
....nknnnnn....
....nnknnn.....
....wuwww......
....uuwwww.....
'''
WIND = '''
......uuuuwwww....
.....uuuuuuwwww...
.eeeooouuuuwwwww..
eeooooooouuwwwww..
eoooooooouuwwwww..
.ooouuuouuuwwwww..
......uuuuuuwww...
......uuuuuuwww...
......kkkkkskkk...
.....nnnnnnnnnnn..
....nnnnnnnnnnnnn.
...nnnnnn..knnnnn.
...nnnn.....knnnn.
..uwwn.......uww..
..uwwww......uwww.
'''
HIT = '''
.....uuuuwwww......
....uuuuuuwwwww....
....uuuooouwwwww...
....uueoooooooooee.
....uuueeooooooeeoo
....uuuuuuooooooooo
...uuuuuuwwwww.oo..
...uuuuuuwwwww.....
..kkkkkskkkkk......
..nnnnnnnnnnn......
.nnnnnnnnnnnnn.....
nnnnnnn.knnnnnn....
nnnnn.....nnnnn....
uwwn.......uww.....
uwwww......uwwww...
'''
DEAD = '''
....eeee......................
..eeooooo.uuuuuuu.............
.eoooooowwuuuuuuuwkknnnnn.....
.eoookkowwuuuuuuuwksnnnnnnuww.
.ooookkwwwwuuuuwwwkknnnnnnuwww
..uooouwwweeooowwwkknnnn..uww.
...uuuu..eeoooooo...nnnnnnuww.
..........uoo..ooo......nnuw..
'''
BALL = '''
..bbb...
.byybbb.
bbyybbnn
bbbbbbnn
bbbbbnnn
.bbnnnn.
..nnnn..
'''
def letters(t, ax, bottom=0):
    rows = t.strip('\n').split('\n'); return {(x - ax, y - len(rows) + 1 + bottom): c for y, r in enumerate(rows) for x, c in enumerate(r) if c != '.'}
def bat(x, y, deg, L=19):                               # a flat iron bat held at x, y; the grip runs through the fists
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg)); at = lambda k, o: (x + c * k - s * o, y + s * k + c * o)
    px = {q: 'u' for q in R.poly(at(-4, -1.1), at(7, -1.1), at(7, 1.1), at(-4, 1.1))}
    b = R.poly(at(6, -1.6), at(9, -3.6), at(L - 2, -3.8), at(L, -2.4), at(L, 2.4), at(L - 2, 3.8), at(9, 3.6), at(6, 1.6))
    for q in b: px[q] = 'n' if (q[0] + 1, q[1] + 1) not in b else 'y' if (q[0] - 1, q[1] - 1) not in b else 'b'
    for z in (at(11, 1.5), at(L - 4, -1)): px.update({(math.floor(z[0]) + i, math.floor(z[1]) + j): t for i, j, t in ((0, 0, 'u'), (1, 0, 'u'), (0, 1, 'w'), (1, 1, 'w'))})
    return Cell(ink(px))
def man(body, ax, hx, hy, grip, deg, fist, behind=False):
    b = letters(body, ax); h = {(x + hx, y + hy): v for (x, y), v in letters(HEAD, 7).items()}; m = Cell(ink({**b, **h}))
    f = Cell(ink({(grip[0] + i, grip[1] + j): 'e' if i + j < 1 else 'o' for i, j in fist}))
    return stack((bat(*grip, deg), 0, 0), (m, 0, 0)) if behind else stack((m, 0, 0), (bat(*grip, deg), 0, 0), (f, 0, 0))
FIST = [(i, j) for i in (-1, 0, 1) for j in (-1, 0, 1)]; TWO = FIST + [(i + 3, j) for i, j in FIST]
w1 = man(WALK1, 7, 0, -15, (7, -9), -66, FIST)
w2 = man(WALK2, 7, 0, -14, (7, -8), -66, FIST)
wi = man(WIND, 9, 3, -14, (-8, -11), -128, FIST)
hi = man(HIT, 8, 4, -14, (10, -10), 8, TWO[:9])
dead = stack((bat(-12, -9, 4), 0, 0), (Cell(ink(letters(DEAD, 15))), 0, 0))
ball = letters(BALL, 4)
tail = {q: 'W' for q in R.poly((-24, -4), (-3, -8), (-3, 1))}; tail.update({q: 'y' for q in R.poly((-15, -3), (-3, -6), (-3, 0))})
R.write_cells(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'cells.txt'), [('walk1', w1), ('walk2', w2), ('wind', wi), ('hit', hi), ('dead', dead), ('fx_ball', Cell(ink(ball))), ('fx_fast', stack((Cell(ink(tail)), 0, 0), (Cell(ink(ball)), 0, 0)))])
