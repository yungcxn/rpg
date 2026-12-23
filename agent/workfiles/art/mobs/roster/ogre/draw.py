import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'skeleton'))
from bits import *
FRONT = '''
....ippppp....
..iippppppnn..
.iipppppppppn.
.ippppnnppppn.
.pnnnnpppnnnnn
ppnkssnpnsskppn
pppnkkpppkknppn
.nppppiippppnn.
..pppkkkkkkppn.
..pWkkkkkkkkWn.
..pWpnnnnnnpWn.
...npppppppnn..
.....nnnnn.....'''
SIDE = '''
....ippppp...
..iipppppppn.
.iipppppppppn
.ippppppnnnnn
.ippnnpppnkssn
.ppnkppppnnkkpp
.ppnnppppppppip
.pppppppnnnnppp
..ppppppkkkkkkp
..npppWkkkkkkWp
...nppWpnnnnpWp
....nnnpppppnn.'''
BACK = '''
....ippppp....
..iippppppnn..
.iipppppppppn.
.ippppppppppnn
.ppppppppppnnn
ippppppppppppnn
ippppppppppppnn
.pppnnnnnnppnn.
..ppppppppppn..
..nnnnnnnnnnn..
...npppppppn...'''
SKIN = ('n', 'p', 'i')
def ell(x, y, a, b): return {(i, j) for i in range(int(x - a) - 1, int(x + a) + 2) for j in range(int(y - b) - 1, int(y + b) + 2) if ((i + .5 - x) / a) ** 2 + ((j + .5 - y) / b) ** 2 <= 1}
def club(p, x, y, turn, k=1, edge=True):                     # a torn up trunk with nails; the grip at x, y; turn 0 points right
    p.shape('wuu', (-5, -1.6), (8 * k, -2.4), (14 * k, -5), (27 * k, -6), (29 * k, -2), (28 * k, 5), (14 * k, 4.6), (8 * k, 2), (-5, 1.6), at=(x, y), turn=turn, d=2, edge=edge)
    a = math.radians(turn); at = lambda u, v: (round(x + u * math.cos(a) - v * math.sin(a)), round(y + u * math.sin(a) + v * math.cos(a)))
    p.mark(poly((11 * k, 0), (26 * k, -1), (26 * k, 1), (11 * k, 1.2), at=(x, y), turn=turn), 'w'); p.mark(poly((13 * k, -4), (24 * k, -5), (24 * k, -4), (13 * k, -3), at=(x, y), turn=turn), 's')
    for u, v, du, dv in ((25 * k, -6, .4, -1), (17 * k, -5, .2, -1), (23 * k, 5, .4, 1), (15 * k, 5, .2, 1), (28 * k, 0, 1, 0)):
        q = {at(u + du * m * .5, v + dv * m * .5): 'W' if m > 4 else 'y' for m in range(0, 8)}; [p.px.setdefault(e, 'k') for e in near(q)]; p.px.update(q)
    return p
def fist(p, x, y): return p.solid(ell(x, y, 5, 4.4), *SKIN, d=2, up=1).art('n.n\nn.n', round(x) - 1, round(y) + 1, edge=False)
def foot(p, x, y, side): p.solid(ell(x, y - 1.5, 5.5, 3), *SKIN, d=1); return p.art('i.i.i', round(x) - 4 + (3 if side > 0 else 0), round(y), edge=False)
def fur(p, *pts): return p.shape(('w', 'w', 'u'), *pts, d=2)
def leg(p, *pts): return p.solid(tube(*pts), *SKIN, d=2, up=1)
def arm(p, *pts): return p.solid(tube(*pts), *SKIN, d=2, up=1)
def trunk(p, x, y, back=False):                              # shoulders and belly, the belly's middle at x, y
    p.solid(ell(x, y - 1, 12.5, 11) | ell(x, y - 9, 13.5, 7.5), *SKIN, d=3, up=1)
    if back: p.mark(tube((x, y - 13, 1), (x, y + 2, 1)), 'n'); p.mark(tube((x - 8, y - 9, 1), (x - 4, y - 6, 1)), 'n'); return p.mark(tube((x + 8, y - 9, 1), (x + 4, y - 6, 1)), 'n')
    p.mark(tube((x - 7, y - 3, 1), (x - 1, y + 3, 1)), 'n'); p.art('i.i.i', round(x) - 7, round(y), edge=False); return p.art('nn\nnn', round(x) + 4, round(y) + 3, edge=False)
def front(step, h=0):
    p = P(); a, b = (0, -3) if step == 1 else (-3, 0)
    leg(p, (-6, -9, 5), (-8, -4 + a, 4.6)); foot(p, -9, a, -1); leg(p, (6, -9, 5), (8, -4 + b, 4.6)); foot(p, 9, b, 1)
    club(p, 19, -10 + h, -82 if step == 1 else -74); trunk(p, 0, -17 + h); fur(p, (-11, -11), (11, -11), (10, -4), (6, -6), (3, -2), (-1, -5), (-5, -2), (-10, -5))
    arm(p, (-13, -26 + h, 5.4), (-18, -19 + h, 4.8), (-17, -11 + h, 4.6)); fist(p, -17, -8 + h)
    arm(p, (13, -26 + h, 5.4), (19, -20 + h, 4.8), (19, -13 + h, 4.6)); fist(p, 19, -10 + h)
    return p.art(FRONT, -7, -38 + h)
def torso_r(p, x, y): 
    p.solid(ell(x + 1, y, 11, 10) | ell(x - 2, y - 9, 10.5, 8), *SKIN, d=3, up=1); return p.mark(tube((x + 4, y - 4, 1), (x + 8, y + 2, 1)), 'n')
def side(step, h=0):
    p = P(); club(p, -8, -9 + h, 158 if step == 1 else 164) if False else None
    if step == 1: leg(p, (3, -9, 5), (8, -4, 4.4)); foot(p, 9, 0, 1); leg(p, (-4, -9, 5), (-8, -4, 4.4)); foot(p, -7, 0, 1)
    else: leg(p, (3, -9, 5), (3, -6, 4.4)); foot(p, 5, -3, 1); leg(p, (-3, -9, 5), (-3, -4, 4.4)); foot(p, -1, 0, 1)
    arm(p, (8, -25 + h, 4.6), (13, -18 + h, 4.2), (14, -12 + h, 4)); fist(p, 14, -9 + h)
    torso_r(p, 0, -17 + h); fur(p, (-10, -11), (11, -11), (9, -4), (4, -6), (1, -2), (-4, -5), (-10, -3)); p.art(SIDE, 0, -38 + h)
    club(p, 1, -13 + h, 206 if step == 1 else 202); arm(p, (-5, -26 + h, 5.6), (-9, -18 + h, 5), (0, -13 + h, 4.6)); return fist(p, 1, -12 + h)
def back(step, h=0):
    p = P(); a, b = (0, -3) if step == 1 else (-3, 0)
    leg(p, (-6, -9, 5), (-8, -4 + a, 4.6)); foot(p, -9, a, -1); leg(p, (6, -9, 5), (8, -4 + b, 4.6)); foot(p, 9, b, 1)
    club(p, -19, -10 + h, -98 if step == 1 else -106)
    arm(p, (-13, -26 + h, 5.4), (-19, -20 + h, 4.8), (-19, -13 + h, 4.6)); fist(p, -19, -10 + h)
    arm(p, (13, -26 + h, 5.4), (18, -19 + h, 4.8), (17, -11 + h, 4.6)); fist(p, 17, -8 + h)
    trunk(p, 0, -17 + h, True); fur(p, (-11, -11), (11, -11), (10, -4), (6, -6), (3, -2), (-1, -5), (-5, -2), (-10, -5)); return p.art(BACK, -7, -38 + h)
def wind_r():                                                # bent back, the trunk high behind him
    p = P(); leg(p, (3, -9, 5), (10, -9, 4.8), (11, -4, 4.4)); foot(p, 13, 0, 1); leg(p, (-6, -9, 5), (-11, -6, 4.8), (-12, -4, 4.4)); foot(p, -11, 0, 1)
    club(p, -11, -42, 196); arm(p, (2, -29, 4.6), (2, -37, 4.4), (-6, -42, 4.2))
    torso_r(p, -3, -18); fur(p, (-13, -12), (9, -12), (8, -5), (3, -7), (0, -3), (-5, -6), (-12, -4)); p.art(SIDE, -2, -37)
    arm(p, (-9, -28, 5.6), (-15, -35, 5), (-11, -42, 4.6)); return fist(p, -10, -43)
def hit_r():                                                 # the whole weight thrown after it
    p = P(); leg(p, (3, -10, 5), (9, -8, 4.8), (9, -4, 4.4)); foot(p, 11, 0, 1); leg(p, (-7, -10, 5), (-14, -7, 4.8), (-19, -4, 4.2)); foot(p, -19, 0, 1)
    fur(p, (-14, -18), (4, -16), (5, -6), (1, -8), (-3, -4), (-7, -7), (-13, -5)); p.solid(ell(-3, -18, 10, 8) | ell(5, -22, 11, 8), *SKIN, d=3)
    club(p, 21, -9, 10, k=.95); arm(p, (12, -21, 4.6), (18, -15, 4.4), (22, -10, 4)); p.art(SIDE, 7, -31)
    arm(p, (3, -24, 5.8), (9, -14, 5.2), (18, -9, 4.6)); return fist(p, 20, -8)
def wind_d():
    p = P(); leg(p, (-6, -9, 5), (-12, -8, 4.8), (-12, -4, 4.4)); foot(p, -13, 0, -1); leg(p, (6, -9, 5), (12, -8, 4.8), (12, -4, 4.4)); foot(p, 13, 0, 1)
    club(p, 1, -45, -14); trunk(p, 0, -17); fur(p, (-11, -10), (11, -10), (10, -4), (6, -6), (3, -2), (-1, -5), (-5, -2), (-10, -5)); p.art(FRONT, -7, -35)
    arm(p, (-13, -27, 5.4), (-17, -36, 4.8), (-6, -44, 4.4)); arm(p, (13, -27, 5.4), (17, -36, 4.8), (6, -44, 4.4)); fist(p, -4, -45); return fist(p, 4, -45)
def hit_d():
    p = P(); leg(p, (-6, -11, 5), (-14, -10, 4.8), (-15, -6, 4.4)); foot(p, -16, -2, -1); leg(p, (6, -11, 5), (14, -10, 4.8), (15, -6, 4.4)); foot(p, 16, -2, 1)
    trunk(p, 0, -18, True); p.art(FRONT, -7, -29); club(p, 0, -6, 90, k=.62)
    arm(p, (-13, -24, 5.6), (-14, -14, 5), (-5, -7, 4.6)); arm(p, (13, -24, 5.6), (14, -14, 5), (5, -7, 4.6)); fist(p, -4, -6); return fist(p, 4, -6)
def wind_u():
    p = P(); leg(p, (-6, -9, 5), (-12, -8, 4.8), (-12, -4, 4.4)); foot(p, -13, 0, -1); leg(p, (6, -9, 5), (12, -8, 4.8), (12, -4, 4.4)); foot(p, 13, 0, 1)
    arm(p, (-13, -27, 5.4), (-17, -36, 4.8), (-6, -44, 4.4)); arm(p, (13, -27, 5.4), (17, -36, 4.8), (6, -44, 4.4))
    trunk(p, 0, -17, True); fur(p, (-11, -10), (11, -10), (10, -4), (6, -6), (3, -2), (-1, -5), (-5, -2), (-10, -5)); p.art(BACK, -7, -34)
    club(p, -1, -45, 194); fist(p, -4, -45); return fist(p, 4, -45)
def hit_u():
    p = P(); club(p, 0, -35, -90, k=.6); arm(p, (-13, -25, 5.4), (-14, -32, 4.8), (-5, -36, 4.4)); arm(p, (13, -25, 5.4), (14, -32, 4.8), (5, -36, 4.4)); fist(p, -4, -36); fist(p, 4, -36)
    leg(p, (-6, -9, 5), (-10, -5, 4.8), (-13, -3, 4.4)); foot(p, -14, 1, -1); leg(p, (6, -9, 5), (10, -5, 4.8), (13, -3, 4.4)); foot(p, 14, 1, 1)
    p.art(BACK, -7, -34); trunk(p, 0, -17, True); return fur(p, (-11, -12), (11, -12), (10, -4), (6, -6), (3, -2), (-1, -5), (-5, -2), (-10, -5))
def dead():
    p = P(); club(p, -22, 7, 8, k=.9); leg(p, (-10, -5, 5), (-19, -8, 4.6), (-24, -5, 4.4)); leg(p, (-10, 1, 5), (-19, 2, 4.6), (-25, 2, 4.4))
    p.solid(ell(-26, -6, 3, 5), *SKIN, d=1); p.solid(ell(-27, 2, 3, 5), *SKIN, d=1)
    arm(p, (12, -8, 5), (20, -13, 4.6), (25, -10, 4.2)); p.solid(ell(2, -3, 13, 9.5), *SKIN, d=3); p.mark(tube((0, -8, 1), (5, -2, 1)), 'n'); fur(p, (-13, -11), (-5, -11), (-3, -4), (-6, 0), (-4, 5), (-13, 5))
    p.art(FRONT.replace('s', 'k'), 12, -9); arm(p, (9, 1, 5.4), (13, 7, 4.8), (22, 8, 4.4)); return fist(p, 25, 8)
CRACK = ('''
.....k........
k....kk....kk.
.kk.kwk...kk..
..kkkkkkkkkwkk
...kwwkkwkkkk.
.kkkk..kkk..kk
kk..k...kk....
....kk...k....''', '''
..k.......k...
..kk.....kk..k
k..kkk..kwkkkk
kkkkwkkkkkkk..
..kkkkwwkkwk..
....kk.kkk.kk.
...kk...k...kk
...k....kk....''', '''
...........k..
.kk...k...kk..
..kkkkk.kkk...
k..kwwkkkwkkk.
kkkkkkkkkkk.kk
..kkw..kwkk...
.kk.k...k.kk..
.k......k.....''')
CLOD = ('''
......uu......
.....suuw.....
..s..uuww..u..
.suw.uwww.suw.
.uww.uuww.uww.
suwwwuwwwuuwww
uwwwkwwwwkwwww''', '''
..uu......u...
.suww....suw..
..ww..u...w...
.....suw......
..u..uwww..u..
.suw.uwww.suw.
uwwwkwwwkkuwww''')
def fx(rows):
    p = P(); return p.art(rows, -7, -len(rows.strip().split('\n')) + 1)
if __name__ == '__main__':
    write(__file__, 'ogre: p skin, i its light, n its shade, w u fur and club, W y nails and teeth', {
        'walk1_d': front(1), 'walk2_d': front(2, 1), 'wind_d': wind_d(), 'hit_d': hit_d(), 'walk1_r': side(1), 'walk2_r': side(2, 1), 'wind_r': wind_r(), 'hit_r': hit_r(),
        'walk1_u': back(1), 'walk2_u': back(2, 1), 'wind_u': wind_u(), 'hit_u': hit_u(), 'dead': dead(),
        'fx_crack1': (fx(CRACK[0]), 'noink'), 'fx_crack2': (fx(CRACK[1]), 'noink'), 'fx_crack3': (fx(CRACK[2]), 'noink'), 'fx_clod1': fx(CLOD[0]), 'fx_clod2': fx(CLOD[1])})
