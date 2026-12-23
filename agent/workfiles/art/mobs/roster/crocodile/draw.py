# draw.py: the crocodile from the parts of ../../crocodile/draw.py -> cells.txt (change poses here)
import os, sys
D = os.path.dirname(os.path.abspath(__file__)); sys.dont_write_bytecode = True; sys.path.insert(0, os.path.join(D, '..', '..', 'crocodile'))
import importlib.util; _s = importlib.util.spec_from_file_location('old', os.path.join(D, '..', '..', 'crocodile', 'draw.py')); old = importlib.util.module_from_spec(_s); _s.loader.exec_module(old)
Pen, REST, WIDE, LUNGE, mix, side, X0, Y0 = old.Pen, old.REST, old.WIDE, old.LUNGE, old.mix, old.side, old.X0, old.Y0
side('walk1_r', REST, (9, -6))
side('walk2_r', [(-34, -8, 1), (-28, -7, 1.8)] + [(x, y - 1, r) for x, y, r in REST[2:]], (9, -7), feet=((-11, 0), (-17, -1), (9, 0), (3, -2)))
side('hit_r', mix(WIDE, LUNGE, .55), (12, -12.5), -40, 13, feet=((-20, 0), (-13, -1), (7, 0), (13, -1)))
old.front(); old.belly()
def grid(name): p, ax, ay = old.out[name]; return {(x - ax, y - ay): c for (x, y), c in p.g.items()}
def pace(g):                 # the legs of one side forward, of the other back; the tail swung over to the other side
    out = {}
    for (x, y), c in g.items():
        d = 0 if abs(x) < 8 or y < -41 or y > -13 else min(2, abs(x) - 7) * (1 if x < 0 else -1); out[x - round(max(0, -41 - y) * 1.15), y + d] = c
    return out
def turned(g):               # the same beast from above, going away: the snout on top, no teeth to be seen, no eyes
    out = {(x, -54 - y): c for (x, y), c in g.items()}
    for (x, y), c in list(out.items()):
        if c in 'osWk' and abs(x) < 10: out[x, y] = 'n'
        if y < -51: out[x, y] = 'b' if x < 0 else 'n'
    for m in (-1, 1): out[m * 3, -50] = 'k'
    return out
F = {n: grid(n) for n in ('walk1_r', 'walk2_r', 'hit_r')}
F['walk1_d'] = grid('down1'); F['walk2_d'] = pace(F['walk1_d']); F['hit_d'] = grid('dgape3'); F['walk1_u'] = turned(F['walk1_d']); F['walk2_u'] = turned(F['walk2_d']); F['dead'] = {(x, y): c for (x, y), c in grid('belly0').items()}
p = Pen(60, 80); q = lambda c, *a: p.poly(c, *[(30 + x + .5, 70 + y) for x, y in a])    # the jaws torn open, from behind: the lower one lies out ahead
q('s', (-6, -34), (6, -34), (5.6, -44), (4, -53), (2.6, -55), (-2.6, -55), (-4, -53), (-5.6, -44)); q('u', (4, -34), (6, -34), (5.6, -44), (4, -53), (2.6, -55), (1.6, -55), (3, -44)); q('r', (-4, -34), (4, -34), (3.6, -45), (2, -51), (-2, -51), (-3.6, -45)); q('w', (-3, -34), (3, -34), (2, -42), (-2, -42))
for m in (-1, 1):
    for y in (-50, -45, -40): a = 30 + m * (4 if y < -47 else 5); p.row(a - (m > 0), 70 + y, 'WW'); p.row(a, 70 + y - 1, 'W')
q('n', (-8, -26), (8, -26), (8, -34), (6, -39), (3.6, -41), (-3.6, -41), (-6, -39), (-8, -34)); q('b', (-8, -30), (-8, -34), (-6, -39), (-3.6, -41), (0, -41), (-4, -38), (-5.6, -33)); q('w', (5, -28), (8, -28), (8, -34), (6, -39), (5, -37), (5.6, -33))
jaw = {(x - 30, y - 70): c for (x, y), c in p.g.items()}; body = {(x, y): c for (x, y), c in F['walk1_u'].items() if y > -32}
F['hit_u'] = {**{(x, y): 'k' for x, y in jaw for x, y in ((x + 1, y), (x - 1, y), (x, y + 1)) if (x, y) in body and y < -26}, **{}}; F['hit_u'] = {**body, **F['hit_u'], **jaw}
def text(name, g, opt=''):
    x0, x1 = min(x for x, _ in g), max(x for x, _ in g); y0, y1 = min(y for _, y in g), max(y for _, y in g)
    return f'cell {name} at {-x0} {-y0}{opt}\n' + '\n'.join(''.join(g.get((x, y), '.') for x in range(x0, x1 + 1)) for y in range(y0, y1 + 1)) + '\n'
WATER = '''cell water at 24 9 noink
................................kkkkk.............
...............................kuuuukk............
...............................kssokwwk....kkkk...
.....kkk...kkkk...kkkk...kkkk.kuwkkwwwkk..kuuwwk..
...kkuuwkkkuuwwkkkuuwwkkkuuwwkuuwwwwwwwwkkwuwwwwk.
.kkuuwwwwuuwwwwwuuwwwwwuuwwwwwwwwwwwwwwwwwwwwwwwk.
kuwwwwnwwwwwnnwwwwwnnwwwwwnnwwwwwnnwwwwwwwnnwwwnk.
knnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnnk.
yyWWyyy.yyyyWWWyyyyy.yyyyyyWWyyyyyy.yyyWWWyyyyyyyy
...yyyyyWy....yyyyyyyyyWWyy....yyyyyyyyy....yyyy..
'''
SPLASH = '''cell fx_splash1 at 13 10 noink
......y.........y.........
.....yWy...y...yWy........
......y...yWy...y....y....
..y.......yWy.......yWy...
.yWy..yy..yWWy..yy...y....
..yy..yWy.yWWy.yWy..yy....
...yy.yWWyyWWWyyWWy.yy....
...yWy.yWWWWWWWWWyyWy.....
....yWWyWWWWWWWWWWWyy.....
.....yWWWWWyyyWWWWWyy.....
.......yyyyyyyyyyyy.......
cell fx_splash2 at 16 6 noink
...yy..........y.........yy.....
..yWy....yy...yWy...yy...yWy....
...y....yWy....y....yWy...y.....
.yy...yyyy...........yyyy....yy.
yWWyyyWWy..............yWWyyyWWy
.yyWWWWyyyyyyyyyyyyyyyyyyWWWWyy.
....yyyyyyyyWWWWWWWWyyyyyyy.....
'''
if __name__ == '__main__':
    with open(f'{D}/cells.txt', 'w') as f: f.write('# made by draw.py: change the poses there\n' + ''.join(text(n, F[n]) for n in ('walk1_d', 'walk2_d', 'hit_d', 'walk1_r', 'walk2_r', 'hit_r', 'walk1_u', 'walk2_u', 'hit_u', 'dead')) + WATER + SPLASH)
