import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'slasher'))
from pix import *
HAT = '''
.......wwwww.......
......uuwwwww......
......uwwwwww......
.....uuwwwwwww.....
.....ppppppppp.....
.uuuuwwwwwwwwwwww..
uuuwwwwwwwwwwwwwwww
.kkkkkkkkkkkkkkkkk.
'''
HEAD_D = grid(HAT + '''
...wWWWWWWWWWyw....
....WrrkWWkrry.....
....WrrkWWkrry.....
....WWWWWWWyyb.....
.....WWWWWyyb......
......WWWWyb.......
......WWWyyb.......
.......WWyb........
.......WWy.........
........Wy.........
''')
HEAD_R = grid('''
.......wwwww...........
......uuwwwww..........
......uwwwwww..........
.....uuwwwwwww.........
.....ppppppppp.........
.uuuuwwwwwwwwwwww......
uuuwwwwwwwwwwwwwwww....
.kkkkkkkkkkkkkkkkk.....
....wwWWWWWWW..........
....wwWWrrrkWWWW.......
....wwWWrrrkWWWWWWW....
....kwyWWWWWWWWWWWWWW..
....kwyyWWWyyyyyyyWWWW.
.....kwyyybbbb...byyyWy
......wwwk.........byyy
....................byy
''')
HEAD_U = grid(HAT + '''
....wwwwwwwwwww....
....uwwwwwwwwwk....
....uwwwwwwwwkk....
.....wwwwwwwkk.....
.....wwwwwwwkk.....
''')
FLASK = grid('''
..ss..
..WW..
.WiiW.
WiipppW
WipppnW
WpppnnW
.WnnnW.
''')
def glove(f, x, y): f.solid(tube((x, y, 2), (x + .1, y, 2), smooth=False), 'k', 'n', 'b', 1, 1)
def flask(f, x, y): f.stamp(FLASK, round(x) - 3, round(y) - 1)
def coat(f, b, lean, hem, back=False, w=8):              # hem: how far the skirt swings
    f.solid(poly((-5 + lean, -17 + b), (5 + lean, -17 + b), (7 + lean * .6, -11 + b), (w + hem, -2), (w - 2 + hem, -1), (-w + 2 + hem, -1), (-w + hem, -2), (-7 + lean * .6, -11 + b)), 'k', 'w', 'w', 1, 1)
    f.mark(poly((-6 + lean, -17 + b), (-2 + lean, -17 + b), (-4 + hem * .7, -2), (-w + 1 + hem, -2), (-7 + lean * .6, -11 + b)), 'u')
def feet(f, *xs):
    for x, up in xs: f.solid(tube((x - .8, -1.2 - up, 1.8), (x + .8, -1.2 - up, 1.8), smooth=False), 'k', 'k', 'n', 1, 1)
def front(head, step=((-3.5, 0), (3.5, 0)), hx=0, hy=0, b=0, lean=0, hem=0, arm=((-6, -15), (-9.5, -12), (-9, -9)), off=((6, -15), (9, -11), (8, -7)), jar=True, back=False, w=8, over=False):
    f = Fig(); feet(f, *step)
    if back: arm, off = [(-x, y) for x, y in arm], [(-x, y) for x, y in off]
    def limb(p, hold):
        f.limb('k', 'w', 'u', *[(x + lean, y + b, r) for (x, y), r in zip(p, (2.9, 2.6, 2.5))]); x, y = p[-1][0] + lean, p[-1][1] + b + (1.5 if p[-1][1] > p[0][1] else -1.5)
        if hold: flask(f, x, y + (2 if p[-1][1] > p[0][1] else -7))
        glove(f, x, y)
    if back: limb(off, False); limb(arm, jar); coat(f, b, lean, hem, True, w)
    else:
        coat(f, b, lean, hem, w=w); f.mark(poly((-.6 + lean, -16 + b), (.6 + lean, -16 + b), (.6 + hem, 0), (-.6 + hem, 0)), 'k'); limb(off, False)
        if not over: limb(arm, jar)
    f.stamp(head, -9 + hx + lean, (-28 if not back else -28) + hy + b)
    if over: limb(arm, jar)
    return f.done()
def side(step=((-2, 0), (3, 0)), hx=0, hy=0, b=0, lean=0, hem=0, arm=((-1, -15), (-1, -11), (3, -9)), off=None, jar=True, w=6, over=True):
    f = Fig(); feet(f, *step)
    if off: f.limb('k', 'w', 'w', *[(x + lean, y + b, 2.5) for x, y in off]); glove(f, off[-1][0] + lean + 1, off[-1][1] + b)
    def limb():
        f.limb('k', 'w', 'u', *[(x + lean, y + b, r) for (x, y), r in zip(arm, (2.9, 2.6, 2.4))]); up = arm[-1][1] < arm[0][1]; x, y = arm[-1][0] + lean + .5, arm[-1][1] + b + (-1.5 if up else 1.2)
        if jar: flask(f, x, y + (-7 if up else 2))
        glove(f, x, y)
    if not over: limb()
    coat(f, b, lean, hem, w=w)
    if over: limb()
    f.stamp(HEAD_R, -9 + hx + lean, -28 + hy + b)
    return f.done()
UP = ((-6, -15), (-12, -18), (-13, -24))
F = [('walk1_d', front(HEAD_D)), ('walk2_d', front(HEAD_D, ((-3.5, 2), (3.5, 0)), 0, 0, 1, 0, 1, ((-6, -15), (-10, -13), (-11, -10)), ((6, -15), (8, -11), (6, -8)), w=9)),
     ('wind_d', front(HEAD_D, ((-5, 0), (5, 0)), 1, 0, 0, 1, -1, UP, ((6, -15), (11, -14), (12, -17)), w=9)),
     ('hit_d', front(HEAD_D, ((-6, 0), (5, 0)), 0, 3, 2, 0, 1, ((-6, -14), (-8, -9), (-3, -4)), ((6, -15), (12, -15), (14, -11)), False, w=10, over=True)),
     ('walk1_r', side()), ('walk2_r', side(((-5, 0), (6, 0)), 0, 0, 1, 1, -1, ((-1, -15), (0, -11), (5, -10)), w=8)),
     ('wind_r', side(((-4, 0), (5, 0)), 0, 0, 0, -2, 1, ((-2, -15), (-9, -18), (-11, -24)), ((2, -14), (7, -13), (9, -16)), w=8, over=False)),
     ('hit_r', side(((-7, 0), (8, 0)), 1, 3, 2, 4, -3, ((0, -14), (6, -10), (11, -7)), ((-2, -14), (-8, -14), (-11, -11)), False, 9)),
     ('walk1_u', front(HEAD_U, back=True)), ('walk2_u', front(HEAD_U, ((-3.5, 0), (3.5, 2)), 0, 0, 1, 0, 1, ((-6, -15), (-10, -13), (-11, -10)), ((6, -15), (8, -11), (6, -8)), back=True, w=9)),
     ('wind_u', front(HEAD_U, ((-5, 0), (5, 0)), -1, 0, 0, -1, 1, UP, ((6, -15), (11, -14), (12, -17)), back=True, w=9)),
     ('hit_u', front(HEAD_U, ((-6, 0), (5, 0)), 1, 2, 2, 1, -1, ((-6, -15), (-11, -19), (-8, -25)), ((6, -15), (12, -15), (14, -11)), False, back=True, w=10))]
def dead():
    f = Fig(); feet(f, (13, 5), (12, 0))
    f.solid(poly((-6, -8), (2, -9), (12, -8), (13, 0), (3, 2), (-6, 0)), 'k', 'w', 'w', 1, 1); f.mark(poly((-6, -8), (2, -9), (12, -8), (11, -6), (-6, -5)), 'u')
    f.limb('k', 'w', 'u', (-3, -1, 2.6), (2, 3, 2.4), (6, 4, 2.2)); glove(f, 8, 4)
    f.stamp({(y, x): c for (x, y), c in HEAD_R.items() if y >= 8}, -20, -9)
    f.stamp({(x, y): c for (x, y), c in grid(HAT).items()}, -34, -5); return f.done(8)
F += [('dead', dead())]
bottle = Fig().stamp(FLASK, -3, -6).done(); turn = Fig().stamp({(y, 5 - x): c for (x, y), c in FLASK.items()}, -3, -6).done()
F += [('fx_flask1', bottle), ('fx_flask2', turn)]
write(__file__, F); look(F, '/tmp/lane3/a.png', k=5)
