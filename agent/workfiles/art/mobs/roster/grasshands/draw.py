import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'slasher'))
from pix import *
CLODS = grid('''
....w.......w...
.uuww.uw...uww..
uuwwwuwwwuuwwww.
.wwwkkkkkkkkwwww
...wwkkkkkkwww..
''')
def base(f): f.stamp(CLODS, -7, -4)
def finger(f, *pts): f.limb('u', 'e', 'W', *[(x, y, r) for (x, y), r in zip(pts, (1.6, 1.5, 1.4, 1.2))], smooth=False); f.dots('w', (pts[-1][0] - .5, pts[-1][1] - .5))
def dirt(f, *at):
    for x, y, r in at: f.mark(tube((x, y, r), (x + 1.5, y + 1, r), smooth=False), 'u')
def reach(deep=0):
    f = Fig(); d = deep
    f.limb('u', 'e', 'W', (1, 0, 2.6), (0, -6 + d, 2.4), (0, -10 + d, 2.6))
    finger(f, (3, -13 + d), (7, -15 + d), (10, -13 + d), (11, -10 + d))
    f.solid(tube((-1, -12 + d, 3.4), (1, -12.5 + d, 3.2), smooth=False), 'u', 'e', 'W', 1, 1)
    finger(f, (-3, -11 + d), (-7, -12 + d), (-9, -15 + d))
    for x0, x1, x2, h in ((-3, -5, -4, 6), (-.5, -1, 1, 8.5), (2, 3.5, 6, 7.5)): finger(f, (x0, -14 + d), (x1, -14 - h * .55 + d), (x2, -14 - h + d))
    dirt(f, (0, -5 + d, 1.2), (-2, -11 + d, .9)); base(f); return f.done(1)
def grab():
    f = Fig(); f.limb('u', 'e', 'W', (3, 0, 2.7), (3, -4, 2.6), (1, -7, 2.8)); f.solid(tube((-2, -8, 3.6), (2, -8, 3.4), smooth=False), 'u', 'e', 'W', 1, 1)
    for i, (x, y) in enumerate(((-6, -11), (-2.5, -12.5), (1.5, -12.5), (5, -11))): finger(f, (x, y), (x - .5, y + 3), (x + 1, y + 6))
    finger(f, (5, -7), (1, -4.5), (-4, -4.5)); dirt(f, (3, -2, 1)); base(f); return f.done(1)
def lopped():
    f = Fig(); base(f); f.limb('u', 'e', 'W', (0, -1, 2.6), (0, -4, 2.5), smooth=False); f.solid(tube((-1, -6, 1.6), (1, -6, 1.6), smooth=False), 'w', 'r', 'r', 1, 1)
    f.limb('u', 'e', 'W', (12, 1, 2.4), (17, 0, 2.5), smooth=False); f.solid(tube((11, -1, 1.5), (11, 2, 1.5), smooth=False), 'w', 'r', 'r', 1, 1)
    f.solid(tube((19, 0, 3.2), (20, 0, 3.2), smooth=False), 'u', 'e', 'W', 1, 1)
    for a in (((20, -3), (22, -6), (25, -5)), ((22, -2), (26, -3), (28, 0)), ((22, 1), (26, 1), (27, 4)), ((20, 3), (22, 6), (25, 7))): finger(f, *a)
    return f.done(9)
F = [('tip', reach(9)), ('reach', reach()), ('grab', grab()), ('dead', lopped())]
def tuft(sway):
    f = {}
    for x, h, k in ((-7, 7, -2), (-5, 10, -1), (-3, 8, 0), (-1, 12, 0), (1, 9, 1), (3, 11, 1), (5, 8, 2), (7, 6, 3)):
        for i in range(h):
            q = i / h; X = round(x + k * q + sway * q * q * 3.4); f[X, -i] = 'g'
            if i < h - 3: f[X + 1, -i] = 'n' if i < 1 + h // 4 else 'g'
    return Cell(f)
F += [('fx_grass1', tuft(0)), ('fx_grass2', tuft(1))]
write(__file__, F); s = Scene(200, 50); s.frame(); s.put(player('idle', 'right'), 20, 40)
for i, (n, c) in enumerate(F): s.put(c, 55 + i * 34, 40, shadow=False)
s.put(prop('tall'), 185, 40); s._close(); s.frames[0].resize((1400, 350), 0).save('/tmp/lane3/b.png')
