from base import *
from open2 import SKULL, BONE, ribs
from open5 import FUR, STEEL, CLOTH, DEEP, cleaver, BEAR
SACK, COAT, WAX, STRAW = ('u', 'o', 's'), ('k', 'n', 'b'), ('u', 'o', 's'), ('w', 'u', 'o')
def legs2(p, tones=COAT, w=0): p.limb(tones, (3, -11, 3), (6 + w, -6, 2.4), (6 + w, -2, 2)); p.limb(tones, (-3, -11, 3.2), (-6 - w, -6, 2.6), (-6 - w, -2, 2)); p.art('wwwww\nwwwwww', 4 + w, -1); return p.art('wwwww\nwwwwww', -9 - w, -1)
def sac_a():                                    # sewn from many: arms of three skins, the sack torn open on real teeth
    p = legs2(P(), w=1); p.limb(('n', 'p', 'i'), (7, -25, 3.4), (13, -19, 3), (17, -13, 3)); p.solid(ell(0, -17, 9, 9) | ell(0, -25, 11, 7), *COAT, d=3); p.mark(tube((-6, -29, .7), (3, -11, .8)), 'w'); [p.dots('s', (-6 + i * 2, -27 + i * 4), (-4 + i * 2, -28 + i * 4)) for i in range(4)]
    p.art('''
...oss......
..uoosss....
...ussso....
..usssssso..
.uossssssso.
.usskkssskkk
uosskrkssskr
uossskkssssk
uossssssssku
uosssskkkkkk
.uosskWkkWkk
.uuokkrrrrrk
..uukkkWkkW.
...uuoskkk..''', -1, -41); p.limb(('n', 'g', 'y'), (-8, -26, 4), (-12, -17, 3.4), (-9, -13, 3)); p.mark(tube((-14, -19, .8), (-9, -18, .8)), 'k'); p.limb(DEEP, (-9, -12, 3), (-4, -9, 2.8)); return cleaver(p, -2, -9, 24)
def sac_b():                                    # the sack is all of him: a bulging bag on legs, things push from inside
    p = P(); p.limb(COAT, (4, -9, 3), (7, -5, 2.4), (6, -2, 2)); p.limb(COAT, (-4, -9, 3), (-7, -5, 2.4), (-7, -2, 2)); p.art('wwwww\nwwwwww', 4, -1); p.art('wwwww\nwwwwww', -10, -1); p.limb(DEEP, (9, -20, 2.6), (15, -17, 2.2), (18, -22, 2)); p.art('e.e\nee.', 17, -25)
    p.solid(ell(0, -18, 13, 12) | ell(1, -27, 9, 6) | ell(-10, -24, 5, 4), 'w', 'u', 's', d=2); p.solid(poly((-3, -31), (5, -31), (8, -38), (3, -36), (-1, -40), (-5, -36)), 'w', 'u', 's'); p.mark({(x, -32) for x in range(-4, 7)}, 'k')
    for a, m, b in (((-4, -29), (-7, -20), (-6, -9)), ((3, -29), (2, -26), (4, -24)), ((8, -13), (6, -10), (3, -8))): p.mark(tube((*a, .6), (*m, .7), (*b, .6)), 'w')
    p.part(poly((4, -25), (13, -23), (13, -17), (9, -12), (6, -17)), 'k'); p.art('W.k', 10, -22, edge=False); p.dots('r', (7, -22), (11, -20)); p.limb(('n', 'p', 'i'), (8, -15, 1.4), (11, -10, 1.3), (10, -7, 1)); p.art('i.i\ni.i', 9, -7); p.mark({(x, y) for x in range(-7, -2) for y in range(-15, -10)}, 'r'); [p.dots('s', (x, -16), (x, -10)) for x in (-7, -5, -3)]
    p.limb(DEEP, (-10, -21, 3), (-13, -13, 2.6), (-6, -8, 2.2)); return cleaver(p, -4, -8, 20)
def sac_c():                                    # tall and bony, the sack over a horse's long skull, a cleaver for each hand
    p = P(); p.bone((3, -13), (7, -7)); p.bone((7, -7), (5, -1)); p.bone((-2, -13), (-5, -7)); p.bone((-5, -7), (-8, -1)); p.art('sWW', 5, 0); p.art('sWW', -8, 0); p.bone((5, -28), (13, -24)); p.bone((13, -24), (17, -28)); cleaver(p, 18, -29, -40)
    p.shape(COAT, (-6, -31), (5, -32), (7, -22), (6, -10), (3, -6), (0, -10), (-3, -4), (-6, -9), (-10, -6), (-9, -20), d=2); p.mark(tube((3, -28, .6), (3, -12, .6)), 'k'); p.dots('s', (5, -26), (5, -22), (5, -18)); p.art('''
..uoss.......
.uosssoo.....
.ossssssso...
uoskkssssssso
uosrkksssskks
uossssssssskk
uuossssssssss
.uuookkkkkkkk
..uuokkWkkWk.
..wruokkkk...
..rw.uussss..''', -1, -42); p.limb(COAT, (-5, -28, 2.4), (-10, -20, 2), (-5, -13, 1.6)); return cleaver(p, -3, -12, 30)
def wheel(p, x, y, r=7): p.solid(ell(x, y, r, r), 'k', 'k', 'n'); p.part(ell(x, y, r - 3, r - 3), 'n'); p.solid(ell(x, y, r - 4, r - 4), *STEEL); return p
def bike(p, kind):
    wheel(p, -14, -7); wheel(p, 16, -7); p.bone((9, -20), (16, -8), 'by'); p.shape(CLOTH, (-14, -14), (-4, -13), (8, -17), (11, -13), (4, -6), (-8, -6)); p.solid(ell(-2, -9, 4.4, 4), *STEEL); p.mark({(x, y) for x in range(-6, 3) for y in (-11, -9, -7)}, 'n')
    p.bone((-6, -5), (-20, -4), 'by'); p.shape({'a': ('w', 'r', 'i'), 'b': BONE, 'c': ('w', 'u', 's')}[kind], (-1, -19), (8, -20), (11, -15), (4, -12), (-2, -13), d=2); p.shape(('k', 'w', 'u'), (-18, -17), (-12, -17), (-1, -16), (-3, -13), (-16, -13)); p.bone((9, -21), (6, -26), 'by')
    if kind == 'b': p.art('''
.WWWWs....
WWWWWWWss.
WWkkWWWWss
.WkrkWWWkk
.ssssssWWs
...ukWkWk.''', 10, -23)
    else: p.solid(ell(13, -18, 2.6, 2.6), 'u', 's', 'W')
    return p
HAT = '''
......uuu.uu.......
.....wuuuuuuw......
.....wuuuuuww......
.....kkkkkkkk......
uu..wwwwwwwwwww..uu
.uuuuuuuuuuuuuuuuu.
...wwwwwwwwwwwwww..'''
ZOM = '''
.ggggyyg.
ggggggggy
ggkkgggkk
ngskggksk
nggggggkg
nnrrggggg
.nrkkkkkk
.nnWkWkW.
..nkkkkk.
..nnWkWn.
...nnnn..'''
def cow(p, kind):
    p.limb(('k', 'n', 'b'), (-7, -19, 3), (1, -17, 2.6), (1, -9, 2)); p.art('uuuuu\nwwwwww', 0, -8); p.limb(('n', 'g', 'y'), (-3, -31, 1.8), (3, -28, 1.6), (7, -27, 1.5))
    p.shape({'a': ('w', 'u', 'o'), 'b': ('k', 'w', 'u'), 'c': ('w', 'r', 'r')}[kind], (-11, -34), (-2, -35), (0, -26), (-2, -18), (-12, -17), (-13, -26), d=2)
    p.part(poly((-5, -30), (-1, -30), (-1, -22), (-5, -22)), 'k'); [p.dots('W', *[(x, y) for x in range(-5, -1)]) for y in (-29, -26, -23)]; p.art('rr.\nrrr\nwrrr', -5, -36); return p
def cow_a():                                    # the plain one: a rotten rider, hat, lasso swung over his head
    p = cow(bike(P(), 'a'), 'a'); p.art(ZOM, -9, -46); p.art(HAT, -14, -52); p.limb(('w', 'u', 'o'), (-10, -32, 2.6), (-17, -38, 2), (-18, -45, 1.6)); r = {(round(-20 + 13 * math.cos(math.radians(a))), round(-55 + 4 * math.sin(math.radians(a)))) for a in range(0, 360, 4)}; p.part(r, 's'); p.bone((-18, -46), (-16, -52), 'us'); return p
def cow_b():                                    # rider and machine both dead: a steer's skull for a headlamp, ribs over the wheel
    p = bike(P(), 'b'); [p.bone((-16 + i * 3, -17), (-20 + i * 2, -11)) for i in range(3)]; cow(p, 'b'); p.solid(tube((14, -22, 1.6), (18, -27, 1.4), (24, -26, .6)), *BONE); p.art(SKULL, -9, -45); p.art(HAT, -13, -51); p.limb(('k', 'w', 'u'), (-10, -32, 2.6), (-15, -25, 2.2), (-9, -21, 1.8)); [p.dots('s', (-11 + i, -19 + (i % 2)), (-11 + i, -18 + (i % 2))) for i in range(5)]; return p
def cow_c():                                    # grown into the saddle: no legs, the bike's hoses go up into his ribs
    p = bike(P(), 'c'); p.limb(DEEP, (-3, -10, 1), (-9, -13, 1.4), (-6, -21, 1.6)); p.limb(DEEP, (3, -10, 1), (4, -18, 1.2), (-2, -24, 1.4)); p.limb(('n', 'g', 'y'), (-3, -31, 2), (3, -28, 1.8), (7, -26, 1.6)); p.shape(('n', 'g', 'y'), (-12, -34), (-1, -35), (2, -26), (-2, -17), (-9, -15), (-12, -24), d=2); p.part(poly((-5, -31), (1, -31), (0, -22), (-4, -21)), 'k')
    for y in (-30, -27, -24): p.dots('W', *[(x, y) for x in range(-5, 1)])
    p.shape(('w', 'u', 'o'), (-14, -35), (-7, -36), (-6, -24), (-9, -16), (-15, -14), (-19, -18), (-15, -25)); p.art(ZOM, -7, -46); p.art(HAT, -14, -51, flip=True); p.limb(('w', 'u', 'o'), (-10, -31, 2.8), (-12, -23, 2.2), (-3, -23, 1.8)); return p.shape(STEEL, (0, -1.6), (16, -1.6), (16, 1), (5, 1), (0, 4), (-3, 3), at=(-1, -24), turn=-6)
def bees(p, pts):
    for x, y in pts: p.art('.W\nsk', x, y, edge=False)
    return p
def bee_a():                                    # wax in a coat: the straw hive for a head, black hole, comb where the chest is
    p = P(); p.shape(('n', 'p', 'i'), (-6, -21), (6, -21), (9, -9), (10, 0), (6, -2), (3, 0), (-1, -2), (-5, 0), (-12, 0), (-9, -10), d=2); p.shape(WAX, (0, -20), (6, -20), (8, -9), (2, -7)); [p.dots('w', (x, y), (x + 1, y)) for y in range(-18, -8, 2) for x in range(2 + (y // 2) % 2, 7, 3)]
    for r, (w, y) in enumerate(((10, -21), (11, -24), (11, -27), (10, -30), (8, -33), (5, -36))): p.solid(ell(0, y, w, 2.4), *STRAW, d=1)
    p.part(ell(6, -26, 3, 3), 'k'); p.dots('s', (5, -27), (7, -26)); p.limb(('n', 'p', 'i'), (-6, -19, 2.8), (-8, -12, 2.4), (0, -9, 2)); p.art('oss\nuos', 1, -11); return bees(p, ((13, -30), (16, -25), (12, -20), (-13, -32), (-15, -24), (18, -33)))
def bee_b():                                    # a dead man worn as a hive: combs burst from back and skull
    p = legs2(P(), ('k', 'w', 'u')); p.limb(('n', 'g', 'y'), (5, -23, 2.2), (11, -18, 1.8), (15, -21, 1.5)); p.shape(('k', 'w', 'u'), (-6, -27), (5, -27), (7, -18), (5, -8), (-6, -8), (-8, -18), d=2); p.solid(ell(-9, -24, 7, 7) | ell(-8, -15, 5, 5) | ell(-6, -32, 5, 5), *WAX, d=2)
    for x, y in ((-12, -26), (-8, -28), (-9, -23), (-13, -22), (-5, -24), (-10, -16), (-7, -13), (-7, -33), (-4, -30), (-6, -19)): p.part(ell(x, y, 1.4, 1.2), 'w')
    p.art(ZOM, -2, -37); p.part(ell(3, -33, 2, 2), 'k'); p.dots('s', (3, -33)); p.solid(ell(0, -37, 4, 2.6), *WAX); return bees(p, ((-19, -30), (-20, -22), (-15, -36), (4, -42), (12, -34), (16, -28)))
def bee_c():                                    # the queen's guard: a wasp's own body upright, the hive hung from her like a gown
    p = P(); [p.bone(a, b, 'wu') for a, b in (((3, -20), (12, -12)), ((12, -12), (10, -1)), ((-2, -19), (-10, -11)), ((-10, -11), (-13, -1)), ((4, -24), (13, -22)), ((13, -22), (16, -27)))]
    p.shape(('b', 'y', 'W'), (-3, -28), (-12, -38), (-20, -34), (-16, -26), (-5, -24)); 
    for w, y in ((3, 0), (6, -3), (8, -6), (9, -9), (8, -12), (5, -15)): p.solid(ell(-1, y, w, 2.2), *STRAW, d=1)
    p.part(ell(2, -6, 2.4, 2.4), 'k'); p.solid(ell(0, -21, 4.6, 6), ('w'), 'o', 's', d=2); p.mark({(x, y) for x in range(-6, 7) for y in (-24, -23, -20, -19)}, 'k'); p.art('''
......k..k
.....k..k.
..oooo.k..
.ooosso...
oorrrkoo..
oorirrkos.
.orrrrkoo.
..oorrooo.
...kuuk...
...uk.uk..''', -2, -37); return bees(p, ((10, -8), (13, -4), (-13, -8), (-16, -14), (11, -16)))
if __name__ == '__main__':
    contact([('a', sac_a()), ('b', sac_b()), ('c', sac_c()), ('a', bee_a()), ('b', bee_b()), ('c', bee_c()), ('a', cow_a()), ('b', cow_b()), ('c', cow_c())], '/home/can/Documents/rpg/agent/scratch/mobs/picked/open6.png', 5, 250)
