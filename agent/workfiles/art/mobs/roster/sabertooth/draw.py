# sabertooth: writes cells.txt. a heavy cat, high shoulders, a head too big, two teeth as long as a hand
import os, sys
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(D, '..', '..', 'ram'))
from kit import *
FUR, FAR, PALE = ('w', 'u', 'o'), ('w', 'w', 'w'), ('u', 's', 's')
def stamp(f, rows, x, y, sym=False):
    rows = [r + r[-2::-1] for r in rows] if sym else rows
    px = {(x + i, y + j): c for j, r in enumerate(rows) for i, c in enumerate(r) if c != '.'}
    for q in near(px):
        if q in f.px: f.px[q] = 'k'
    f.px.update(px)
def limb(f, pts, r=2.6, far=False, paw=1):
    f.solid(tube(*[(*p, q) for p, q in zip(pts, (r + .6, r, r - .5))], smooth=False), *(FAR if far else FUR), d=2, up=1)
    x, y = pts[-1]; p = {(math.floor(x) + i + (paw > 0) - 2, math.floor(y) - j) for i in range(5) for j in range(3) if not (j == 2 and i in (0, 4))}
    if paw: f.part(p, 'w' if far else 'u'); f.mark({q for q in p if q[1] == math.floor(y)}, 'u' if far else 's')
def stripes(f, *at):
    for x, y, n, k in at: f.mark({(x + (j * k) // 3 + i, y + j) for j in range(n) for i in (0, 1)}, 'w')
SIDE = ['..uu..........', '.uwwu.........', 'uuwuuouuu.....', 'uuuuuuuouuu...', 'uwuuuukkkuuoo.', 'uuwuuuusskuuok', 'wuuuuuuuuuuukk', 'wuwuuuuosssook',
        '.wuuuuosWWsWWs', '..wuuuukWWkWW.', '...wwuuuWWkWW.', '....wwsuWWuW..', '......ssWWs...', '........W.....']
GAPE = ['..uu..........', '.uwwu.....uu..', 'uuwuuouuuuuook', 'uuuuuukkkuuukk', 'uwuuuuusskuook', 'uuwuuuuussssss', 'wuuuuusrWWrrWW', 'wuwuuusrWWrrWW', '.wuuuusrWWr.W.',
        '..wuuuurWW....', '...wuuurrW....', '....wuusrrr...', '.....wuussrrW.', '......wwsssss.']
FRONT = ['.uu....', 'uwwuuuu', 'uwuouwu', 'uukuuwu', 'usskkuu', 'uwsskuo', 'wuuuuoo', 'wuossok', 'uusssok', '.uWWskk', '..WWukk', '..WWkww', '..WW...', '...W...']
ROAR = ['.uu....', 'uwwuuuu', 'uwuouwu', 'ukkkuwu', 'uuskkuo', 'wuossok', 'uoWWskk', 'usWWrrr', 'usWWrww', 'usW.rww', '.sssrrr', '..sWsss', '...ssss']
BACK = ['.uu....', 'uwuuouu', 'uuuowuu', 'uuuuwuu', 'uuwuuuw', '.uuwuuw', '..uuuuu']
def side(b, hf, ff, hn, fn, head, at, tail, st):
    f = Fig(); limb(f, hf, 2.4, True); limb(f, ff, 2.4, True)
    f.solid(tube(*[(*p, 1.5) for p in tail]), *FUR, d=1)
    f.solid(tube(*b), *FUR, d=4, up=2); stripes(f, *st)
    limb(f, hn, 3); limb(f, fn, 2.8); stamp(f, head, *at); return f.cell()
def front(b, legs, head, at, tail=None, st=(), over=True):
    f = Fig()
    if tail: f.solid(tube(*[(*p, 1.6) for p in tail]), *FUR, d=1)
    for q in legs[2:]: limb(f, q, 2.2, True)
    if not over: stamp(f, head, *at, sym=True)
    f.solid(tube(*b), *FUR, d=3, up=2); stripes(f, *st)
    for q in legs[:2]: limb(f, q, 2.6)
    if over: stamp(f, head, *at, sym=True)
    return f.cell()
B = [(-10, -11, 5), (-3, -12, 4.6), (4, -14.5, 5.8), (9, -14, 4.6)]; T = [(-13, -13), (-17, -15), (-17, -18)]
ST = [(-9, -16, 6, -1), (-4, -16, 6, -1), (1, -19, 7, -1)]
out_ = [
 ('walk1_d', front([(0, -17, 5.4), (0, -13, 7)], [[(-6, -10), (-7, -5), (-7, -2)], [(6, -10), (7, -5), (7, -2)]], FRONT, (-6, -17), [(3, -20), (7, -24), (5, -27)], [(-3, -21, 3, 0), (2, -21, 3, 0)])),
 ('walk2_d', front([(0, -16, 5.4), (0, -12, 7)], [[(-6, -10), (-7, -6), (-6, -4)], [(6, -10), (8, -5), (8, -2)]], FRONT, (-6, -16), [(3, -19), (6, -23), (9, -25)], [(-3, -20, 3, 0), (2, -20, 3, 0)])),
 ('wind_d', front([(0, -15, 7.6), (0, -9, 7.4)], [[(-8, -6), (-11, -4), (-11, -2)], [(8, -6), (11, -4), (11, -2)]], FRONT[:12], (-6, -12), [(0, -21), (-5, -25), (-3, -28)], [(-4, -21, 4, 0), (0, -22, 4, 0), (4, -21, 4, 0)])),
 ('hit_d', front([(0, -23, 4.8), (0, -17, 6.4)], [[(-6, -15), (-10, -9), (-9, -4)], [(6, -15), (10, -9), (9, -4)], [(-3, -22), (-6, -25), (-6, -27)], [(3, -22), (6, -25), (6, -27)]], ROAR, (-6, -18), [(0, -27), (2, -31)], [(-3, -27, 3, 0), (2, -27, 3, 0)])),
 ('walk1_r', side(B, [(-8, -8), (-5, -5), (-6, -2)], [(6, -10), (9, -6), (10, -2)], [(-11, -9), (-13, -5), (-11, -2)], [(3, -10), (3, -6), (3, -2)], SIDE, (8, -22), T, ST)),
 ('walk2_r', side(B, [(-9, -8), (-12, -5), (-13, -3)], [(5, -10), (4, -6), (1, -3)], [(-10, -9), (-8, -5), (-5, -2)], [(4, -10), (8, -6), (9, -2)], SIDE, (8, -21), T, ST)),
 ('wind_r', side([(-9, -13, 5.8), (-3, -10, 5), (4, -9, 5.4), (8, -8, 4.4)], [(-7, -8), (-4, -5), (-6, -2)], [(8, -6), (13, -4), (17, -2)], [(-11, -9), (-15, -5), (-11, -2)], [(3, -6), (6, -3), (12, -2)], SIDE[:13], (7, -16), [(-13, -16), (-18, -19), (-16, -23)], [(-10, -19, 6, -1), (-5, -16, 6, -1), (1, -14, 6, -1)])),
 ('hit_r', side([(-12, -13, 4.6), (-4, -15, 4.4), (4, -17, 5.4), (9, -17, 4.4)], [(-13, -12), (-19, -11), (-22, -8)], [(7, -14), (15, -12), (20, -9)], [(-12, -10), (-17, -7), (-20, -3)], [(3, -13), (10, -8), (15, -5)], GAPE, (8, -26), [(-15, -15), (-20, -18), (-23, -17)], [(-12, -18, 6, -1), (-6, -19, 6, -1), (0, -21, 7, -1)])),
 ('walk1_u', front([(0, -14, 6.8), (0, -9, 6.4)], [[(-5, -7), (-6, -4), (-6, -2)], [(5, -7), (6, -4), (6, -2)]], BACK, (-6, -25), None, [(-3, -20, 4, 0), (0, -17, 4, 0), (2, -20, 4, 0)], False)),
 ('walk2_u', front([(0, -14, 6.8), (0, -9, 6.4)], [[(-5, -8), (-6, -6), (-6, -4)], [(5, -7), (7, -4), (6, -2)]], BACK, (-6, -24), None, [(-3, -20, 4, 0), (0, -17, 4, 0), (2, -20, 4, 0)], False)),
 ('wind_u', front([(0, -10, 7), (0, -9, 8)], [[(-8, -6), (-10, -4), (-9, -2)], [(8, -6), (10, -4), (9, -2)]], BACK, (-6, -20), None, [(-4, -17, 5, 0), (0, -14, 4, 0), (4, -17, 5, 0)], False)),
 ('hit_u', front([(0, -20, 5.6), (0, -13, 5)], [[(-4, -10), (-6, -5), (-6, -2)], [(4, -10), (6, -5), (6, -2)], [(-3, -22), (-4, -30), (-4, -33)], [(3, -22), (4, -30), (4, -33)]], BACK, (-6, -30), None, [(-3, -25, 4, 0), (0, -20, 4, 0), (2, -25, 4, 0)], False))]
f = {n: c for n, c in out_}
def tail_on(c, pts):
    g = Fig(); g.px = dict(c.px); g.solid(tube(*[(*p, 1.6) for p in pts]), *FUR, d=1); return g.cell()
f['walk1_u'] = tail_on(f['walk1_u'], [(0, -10), (3, -7), (2, -4)]); f['walk2_u'] = tail_on(f['walk2_u'], [(0, -10), (-3, -7), (-1, -4)])
f['wind_u'] = tail_on(f['wind_u'], [(0, -8), (5, -11), (3, -16)]); f['hit_u'] = tail_on(f['hit_u'], [(0, -10), (0, -4)])
g = Fig(); limb(g, [(-8, -7), (-14, -7), (-18, -5)], 2.2, True); limb(g, [(5, -8), (12, -9), (15, -8)], 2.2, True)
g.solid(tube((-10, -5, 4.4), (-2, -6, 4.8), (6, -6, 5)), *FUR, d=3, up=1); stripes(g, (-9, -9, 4, -1), (-3, -10, 4, -1), (2, -10, 4, -1))
g.solid(tube((-13, -4, 1.5), (-18, -2.5, 1.5)), *FUR, d=1); limb(g, [(-7, -4), (-3, -3), (1, -2)], 2.2); stamp(g, [r for r in SIDE[1:9]] + ['..wwuukWWkWW..'], 7, -10)
f['dead'] = g.cell()
EYE = ['ss.....', 'sWss...', '.sWWss.', '..osWWs', '....oso']   # one eye, slanted; the other is its mirror
eyes = {(k * (x - 10) - (k < 0), y - 5): c for k in (1, -1) for y, r in enumerate(EYE) for x, c in enumerate(r) if c != '.'}
eyes = Cell(ink(eyes))
write_cells(f'{D}/cells.txt', list(f.items()) + [('fx_eyes', eyes)])
