from base import *
from open2 import ribs, SKULL, BONE
FLESH, DEEP, FUR, STEEL, CLOTH = ('r', 'i', 'e'), ('w', 'r', 'i'), ('k', 'w', 'u'), ('n', 'b', 'y'), ('k', 'n', 'b')
def hook(p, x, y, f=1): return p.art('yy.\nWy.\n.Wy\n..Wy\ny..W\nWy.W\n.WWy' if f > 0 else '.yy\n.yW\nyW.\nyW..\nW..y\nW.yW\nyWW.', x, y)
def cleaver(p, x, y, t): p.shape(('w', 'w', 'u'), (-4, -1), (4, -1), (4, 1), (-4, 1), at=(x, y), turn=t); p.shape(('b', 'y', 'W'), (4, -2), (15, -3), (15, 5), (5, 5), at=(x, y), turn=t); a = math.radians(t); return p.dots('r', *[(x + u * math.cos(a) - v * math.sin(a), y + u * math.sin(a) + v * math.cos(a)) for u, v in ((13, 4), (12, 4), (14, 3), (11, 4), (14, 4))])
def but_a():                                    # a side of beef walking upright, no head: the open ribs are the jaw
    p = P(); p.limb(FLESH, (4, -11, 3.6), (7, -5, 2.4), (6, -1, 1.8)); p.limb(DEEP, (-5, -11, 4), (-9, -5, 2.6), (-8, -1, 1.8)); p.art('WWWs', 5, 0); p.art('WWWs', -9, 0); p.limb(DEEP, (6, -30, 3), (14, -26, 2), (17, -19, 1.6))
    p.solid(ell(-2, -20, 11, 11) | ell(-3, -29, 10, 7), *FLESH, d=3); p.mark(tube((-9, -30, 1), (-10, -18, 1.2), (-6, -10, .8)), 'W'); p.part(poly((1, -34), (10, -30), (12, -20), (8, -11), (1, -13), (-2, -23)), 'k'); p.solid(ell(4, -22, 3, 3.4), 'w', 'r', 'o')
    for y, l in ((-32, 8), (-28, 11), (-24, 12), (-20, 12), (-16, 9)): [p.dots('s', (round(x), round(y - math.sin(x / (l + 1) * 3) * 1.6) + 1)) or p.dots('W', (round(x), round(y - math.sin(x / (l + 1) * 3) * 1.6))) for x in range(-1, l + 1)]
    p.solid(tube((-3, -35, 2), (0, -38, 1.6)), *BONE); hook(p, 16, -19); p.limb(FLESH, (-7, -30, 3.6), (-11, -21, 2.8), (-5, -14, 2.2)); return cleaver(p, -3, -14, 38)
def but_b():                                    # a slaughtered boar on its hind legs, split and sewn, an apron of its own hide
    p = P(); p.limb(DEEP, (4, -10, 3.4), (7, -5, 2.4), (5, -1, 2)); p.limb(DEEP, (-5, -10, 3.8), (-8, -5, 2.6), (-7, -1, 2)); p.art('kkk', 4, 0); p.art('kkk', -8, 0); p.limb(DEEP, (6, -25, 3), (13, -21, 2.4), (17, -24, 2)); hook(p, 16, -23)
    p.solid(ell(0, -18, 12, 11) | ell(-1, -26, 10, 7), *FLESH, d=3); p.shape(('w', 'u', 's'), (2, -26), (10, -25), (13, -15), (10, -4), (6, -7), (3, -4), (1, -12), d=2); p.mark(poly((6, -18), (10, -17), (9, -9), (6, -11)), 'r'); p.mark(tube((-4, -30, .6), (-6, -20, .6), (-4, -9, .6)), 'w'); [p.dots('k', (-7 + (i % 2), y), (-6, y), (-5, y)) for i, y in enumerate(range(-27, -10, 3))]
    p.solid(tube((3, -36, 1.8), (-2, -39, 1.6), (-4, -45, .6)), *BONE); p.solid(tube((7, -36, 1.8), (12, -40, 1.6), (12, -46, .6)), *BONE); p.art('''
..WWWWss.....
.WWWWWWsss...
WWWkkkWWsss..
sWWkrkWWssss.
ssWkkkWWsssskk
.sssssWWWsssks
..usskkssssss.
...uskkkWkWkW.
....ukkkkkkk..
....uusWkWk...
......ussss...''', 0, -38); p.limb(FLESH, (-7, -26, 3.8), (-11, -17, 3), (-4, -11, 2.4)); return cleaver(p, -2, -11, 20)
def but_c():                                    # hung: a rack with four chains, a heap of meat that climbs along on its hooks
    p = P(); [p.bone(a, b, 'nb') for a, b in (((-12, -8), (-16, -1)), ((12, -8), (16, -1)), ((-6, -7), (-7, -1)), ((6, -7), (8, -1)))]
    p.solid(ell(0, -13, 13, 8) | ell(3, -19, 9, 8), *DEEP, d=3); p.mark(tube((-9, -16, .7), (-4, -10, .7)), 'w'); p.mark(tube((-5, -17, .7), (0, -11, .7)), 'w'); p.mark(ell(-8, -9, 2, 1.4), 'e'); p.mark(ell(8, -9, 2, 1.4), 'e')
    for g, x, y, u, v in ((1, 8, -23, 17, -31), (-1, -6, -20, -16, -29), (1, 11, -16, 21, -16)): p.limb(DEEP, (x, y, 2.6), (u, v, 2)); [p.dots('y' if i % 2 else 'n', (u + g * (i // 3), v + 2 + i)) for i in range(7)]; hook(p, u + (0 if g > 0 else -4), v + 9, g)
    p.part(ell(6, -19, 6, 5), 'k'); p.art('W.W.W.W\n.......\n.......\n.......\n.W.W.W.', 3, -22, edge=False); return p
TUSK = '''
...uu..........
..uwwu.uu......
..uwwuuuuuu....
.wuuuuuuuuuu...
wwuukkkuuuuuuu.
wwwuksouuuuussu
wwwwkkwuuuuuikk
wwwwwwwwuuuuiii
.wwWWwwwwwwwikk
.wwsWWkkkkkkww.
..wwsWWkWkWkk..
...wwsWwwwww...
....wwsW.......'''
BEAR = '''
..uu..........
.uwwuuuu......
.uwwuuuuuu....
.wuuuuuuuuu...
wwuukkkuuuuukk
wwwuksouuuuukk
wwwwkkwuuuuuuu
wwwwwwwkkkkkkk
.wwwwwkWkkWkkW
..wwwwkrrrrrk.
...wwwwkWkkWk.
....wwwwwwww..'''
def axe(p, x, y, t, l=20): p.shape(('w', 'u', 's'), (-5, -1), (l, -1), (l, 1), (-5, 1), at=(x, y), turn=t); return p.shape(STEEL, (l - 6, -1), (l - 9, -8), (l + 2, -9), (l + 1, -1), (l + 1, 1), (l - 5, 1), at=(x, y), turn=t, d=2)
def ber_a():                                    # a boar's head and bristles, all of it in the shoulders
    p = P(); p.limb(FUR, (4, -11, 3.6), (8, -7, 2.6), (6, -2, 2)); p.limb(FUR, (-4, -11, 4), (-9, -7, 2.8), (-8, -2, 2)); p.art('kkkk', 5, 0); p.art('kkkk', -10, 0); axe(p, 16, -16, -64); p.limb(FUR, (7, -25, 3.6), (14, -21, 3), (16, -16, 2.4))
    p.solid(ell(0, -16, 8, 7) | ell(0, -25, 12, 8), *FUR, d=3); p.shape(('w', 'r', 'r'), (-8, -12), (9, -12), (6, -4), (2, -7), (-2, -3), (-8, -6))
    for x, y, u, v in ((-11, -27, -17, -31), (-8, -31, -13, -37), (-4, -33, -7, -40), (1, -34, 0, -41)): p.solid(tube((x, y, 1.8), (u, v, .5)), 'k', 'w', 'u')
    p.mark(tube((-4, -26, .6), (3, -20, .6)), 'r'); p.art(TUSK, 2, -37); p.limb(FUR, (-8, -26, 4.4), (-12, -16, 3.4), (-5, -11, 2.8)); return axe(p, -4, -11, 18)
def ber_b():                                    # flayed and horned, four arms, an axe in two, the others tear
    p = P(); p.limb(DEEP, (3, -13, 2.8), (8, -8, 2), (5, -1, 1.6)); p.limb(DEEP, (-3, -13, 3), (-8, -8, 2.2), (-8, -1, 1.6)); p.art('kWkW', 4, 0); p.art('kWkW', -10, 0); axe(p, 14, -32, -40, 17); p.limb(DEEP, (6, -28, 2.8), (12, -26, 2.2), (14, -32, 1.8)); p.limb(DEEP, (5, -21, 2.2), (13, -17, 1.8), (18, -20, 1.5)); p.art('W.W\nW.W', 18, -22)
    p.solid(ell(0, -18, 6.4, 7) | ell(0, -27, 10, 6), *DEEP, d=2); [p.mark(tube((x, y, .5), (x + 6, y + 2, .5)), 'W') for x, y in ((-4, -24), (-4, -20), (-3, -16))]; p.shape(FUR, (-6, -14), (7, -14), (6, -6), (2, -9), (-2, -5), (-7, -8))
    p.solid(tube((2, -37, 2), (-5, -42, 1.5), (-5, -48, .6)), *BONE); p.art('''
..wrrrr...
.wrrrrrrr.
wrrkkrrrrr
wrrkkkrrkk
rrrksorrrr
wrrkkrkkkk
.wrrkWkWkW
..wkkkkkk.
..wrWkWkW.
...wrrrr..''', 1, -39); p.solid(tube((9, -38, 1.8), (14, -42, 1.4), (13, -47, .6)), *BONE); p.limb(DEEP, (-5, -20, 2.4), (-10, -13, 2), (-4, -9, 1.6)); p.art('W.W\nW.W', -3, -9); p.limb(DEEP, (-7, -28, 3.6), (-14, -25, 2.8), (-16, -32, 2.2)); return axe(p, -16, -33, -112, 17)
def ber_c():                                    # a bear's pelt grown fast to a hunched thing, axes grown into the wrists
    p = P(); p.limb(FUR, (5, -10, 4), (8, -5, 3), (7, -1, 2.4)); p.limb(FUR, (-6, -10, 4.4), (-9, -5, 3), (-8, -1, 2.4)); p.art('s.s.s', 6, 0); p.art('s.s.s', -9, 0); p.limb(FUR, (9, -22, 4), (17, -17, 3), (20, -10, 2.4)); p.shape(STEEL, (-2, -4), (4, -8), (8, 0), (4, 8), (-2, 4), at=(21, -7), turn=60, d=2)
    p.solid(ell(-2, -18, 12, 10) | ell(2, -24, 12, 8), *FUR, d=3); [p.shape(FUR, (-2, 2), (0, -4), (2, 2), at=(x, y), turn=t) for x, y, t in ((-12, -22, -60), (-9, -28, -35), (-4, -31, -15), (-13, -15, -80))]
    p.mark(tube((-2, -24, .8), (4, -13, .8)), 'r'); p.art(BEAR, 4, -34); p.limb(FUR, (-6, -24, 5), (-9, -13, 3.8), (0, -7, 3)); return p.shape(STEEL, (-2, -5), (5, -9), (9, 0), (5, 9), (-2, 5), at=(3, -6), turn=18, d=2)
if __name__ == '__main__':
    contact([('a', but_a()), ('b', but_b()), ('c', but_c()), ('a', ber_a()), ('b', ber_b()), ('c', ber_c())], '/home/can/Documents/rpg/agent/scratch/mobs/picked/open5.png', 6, 200)
