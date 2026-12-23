from base import *
BONE, RUST = ('u', 's', 'W'), ('w', 'u', 's')
def ribs(p, x, y, n=4, w=8, lean=0):            # a rib cage from the side: dark inside, bowed ribs in front
    p.part({(i, j) for j in range(y, y + n * 2 + 1) for i in range(round(x + lean * (j - y)), round(x + lean * (j - y)) + w)}, 'k')
    for r in range(n): a = round(x + lean * r * 2); b = y + r * 2; p.dots('W', *[(a + i, b) for i in range(w - 2)]); p.dots('s', (a + w - 2, b), (a + w - 1, b + 1)); p.dots('u', (a, b + 1))
    return p
SKULL = '''
..WWWWW...
.WWWWWWss.
WWWWWWWsss
WWsWkkWskk
WssWkkrskk
.ssWkkskks
..usssskss
...uskWkWk
...ukkkkk.
....sWkWk.
....ussss.'''
def leg(p, *q):
    for a, b in zip(q, q[1:]): p.bone(a, b)
    p.dots('W', *[(q[-1][0] + i, q[-1][1]) for i in range(1, 4)]); return p.dots('s', (q[1][0], q[1][1] + 1), (q[1][0] - 1, q[1][1]))
def blade(p, x, y, turn, l=17):                 # a broad rusty falchion
    p.shape(('u', 'y', 'W'), (3, -1.6), (l - 4, -2.6), (l, -4), (l - 1, 1), (l - 5, 2.2), (3, 1.6), at=(x, y), turn=turn); a = math.radians(turn); at = lambda u, v: (x + u * math.cos(a) - v * math.sin(a), y + u * math.sin(a) + v * math.cos(a))
    p.dots('u', at(9, 1), at(10, 1), at(10, 0), at(6, -1)); return p.shape(('w', 'w', 'u'), (-3, -1), (3, -1), (3, 1), (-3, 1), at=(x, y), turn=turn)
def skel_a():                                   # hunched, the spine a bow, skull hung low before the chest
    p = P(); leg(p, (2, -11), (7, -7), (5, -1)); leg(p, (-2, -11), (-6, -6), (-9, -1)); p.bone((8, -21), (13, -16)); p.bone((13, -16), (17, -19))
    p.shape(('k', 'w', 'u'), (-5, -13), (5, -13), (4, -5), (2, -8), (0, -4), (-3, -7), (-6, -5)); ribs(p, -3, -22, 4, 10, -.3)
    for x, y in ((-5, -13), (-7, -16), (-8, -19), (-7, -22), (-4, -25), (0, -26)): p.art('Ws\nsu', x, y)
    p.art(SKULL, 4, -30); p.bone((-3, -23), (-6, -15)); p.bone((-6, -15), (1, -12)); blade(p, 3, -12, -20); return p.art('Ws\nWs', 1, -13)
def skel_b():                                   # what is left of a knight: helmet, half a breastplate, a split shield
    p = P(); leg(p, (3, -11), (6, -6), (5, -1)); leg(p, (-2, -11), (-4, -6), (-6, -1)); p.solid(tube((-4, -7, 1.8), (-6, -1, 1.8)), 'n', 'b', 'y')
    p.bone((-5, -23), (-10, -17)); p.bone((-10, -17), (-14, -21)); blade(p, -14, -22, -118, 19)
    ribs(p, -5, -22, 4, 10); p.bone((-1, -13), (2, -12)); p.shape(('n', 'b', 'y'), (-6, -24), (3, -24), (1, -20), (4, -17), (0, -13), (-6, -14), d=1); p.dots('u', (-3, -18), (-2, -17), (-4, -21)); p.shape(('w', 'r', 'r'), (-6, -14), (4, -13), (2, -6), (0, -9), (-2, -5), (-6, -8))
    p.art(SKULL, -4, -34); p.art('''
...nnbbb...
..bbyyybbb.
.byyyybbbbn
.byybbbbbnn
bbbbbbnnnnn
bbn......
bn.......
bn.......''', -5, -36); p.art('r.\nrr\nwr\n.w', -8, -37)
    p.shape(('w', 'u', 'o'), (6, -23), (15, -21), (14, -15), (16, -12), (12, -5), (6, -10), d=2); p.mark(tube((10, -22, .8), (11, -7, .8)), 'n'); p.dots('y', (8, -19), (13, -19), (9, -12)); return p
def skel_c():                                   # put together wrong: two rib cages, one arm of a giant's bones
    p = P(); leg(p, (2, -11), (5, -6), (3, -1)); leg(p, (-3, -11), (-7, -7), (-7, -1)); p.shape(('k', 'n', 'b'), (-6, -13), (4, -13), (3, -6), (0, -9), (-3, -5), (-6, -8))
    ribs(p, -4, -19, 3, 8); ribs(p, -7, -27, 4, 13); p.bone((-7, -26), (-12, -20)); p.bone((-12, -20), (-9, -14)); p.art('s.s', -10, -12)
    for x, y in ((-7, -14), (-8, -18), (-9, -22), (-8, -26)): p.art('Ws\nsu', x, y)
    p.art(SKULL, 0, -36); p.limb(BONE, (4, -26, 2.6), (12, -26, 1.9), (17, -20, 2.8)); p.limb(BONE, (17, -20, 2.8), (17, -11, 1.8), (16, -6, 2.6)); p.mark(tube((8, -26, .5), (14, -23, .5)), 'u')
    for a, b in (((13, -4), (10, 0)), ((16, -3), (16, 1)), ((19, -4), (22, 0))): p.bone(a, b)
    return p.solid(ell(16, -5, 4, 2.6), *BONE)
ROT = ('k', 'w', 'p')
def hood(p, pts, holes): 
    p.shape(('n', 'p', 'i'), *pts, d=1)
    for x, y, r in holes: h = ell(x, y, r, r * 1.2); [p.px.pop(q, None) for q in h]; p.px.update({q: 'k' for q in near(h) if q in p.px})
    return p
def coil(p, tones=('n', 'p', 'i')): p.solid(tube((-20, -1, .8), (-13, -2, 1.8), (-4, -3, 3), (6, -3, 3.4)), *tones); return p.solid(tube((9, -3, 3.4), (8, -8, 3.2), (-2, -8, 3.2), (-6, -5, 3)), *tones)
CSK = '''
..WWWWss...
.WWWWWWsss.
WWWkkkWWsss
sWWkokWWskk
ssWkkkWssss
.sssssskkkk
..uskkkkkW.
..usskk.kW.
...ussssk..
....ussss..'''
def cob_a():                                    # the hood in rags with holes, the neck down to the ribs
    p = P(); coil(p); p.limb(('n', 'p', 'i'), (4, -9, 3), (-3, -15, 3), (0, -23, 3), (4, -29, 2.6))
    p.mark(tube((-2, -11, 3), (-3, -18, 2.6)), 'k'); 
    for y in (-18, -16, -14, -12): p.dots('W', (-4, y), (-3, y), (-2, y)); p.dots('s', (-1, y), (-5, y))
    hood(p, [(3, -33), (-4, -31), (-9, -25), (-8, -20), (-10, -16), (-5, -18), (-3, -14), (0, -19), (4, -22), (6, -28)], ((-5, -25, 1.6), (-3, -20, 1.3), (1, -24, 1))); p.mark(ell(2, -27, 1.4, 2.4), 'r')
    p.art('''
..ppiii....
.pppppiii..
ppppkkpppp.
npppsrppppp
nppppppkkkk
.nnnkkkkkW.
..nnrrrkkW.
..nnnnrr...
...nnnnn...''', 1, -36); p.dots('l', (12, -28), (12, -26)); p.dots('g', (12, -27)); return p
def cob_b():                                    # a skull on a bare spine, the hood hangs between long rib bones
    p = P(); coil(p, ('w', 'u', 's')); p.mark(tube((-3, -8, 1), (6, -8, 1)), 'k'); [p.dots('W', (x, -9), (x, -8)) for x in (-3, -1, 1, 3, 5)]
    p.shape(('w', 'r', 'r'), (2, -31), (-7, -30), (-12, -24), (-9, -21), (-10, -15), (-6, -18), (-3, -13), (2, -20), d=1)
    for a, b in (((1, -29), (-10, -26)), ((0, -26), (-9, -20)), ((0, -22), (-5, -15))): p.bone(a, b, edge=False)
    for x, y in ((5, -11), (2, -13), (0, -16), (0, -19), (1, -22), (2, -25), (4, -28)): p.art('Ws\nsu', x, y)
    return p.art(CSK, 1, -37)
def cob_c():                                    # swollen, its skin coming off in rags, toadstools and boils on the neck
    p = P(); coil(p, ('n', 'g', 'y')); p.limb(('n', 'g', 'y'), (4, -9, 3.6), (-4, -15, 4), (-1, -23, 4.4), (5, -29, 3.4)); p.shape(('n', 'g', 'y'), (6, -34), (-3, -33), (-9, -27), (-8, -19), (-3, -17), (4, -22), (7, -28), d=1)
    p.shape(('u', 's', 'W'), (-9, -21), (-3, -20), (0, -14), (-3, -9), (-5, -14), (-8, -11)); p.shape(('u', 's', 'W'), (3, -10), (9, -9), (10, -3), (7, -5), (5, -1), (3, -5))
    for x, y in ((-6, -30), (-8, -25), (-1, -13)): p.art('.ii.\nirrr\nrrrw\n.ss.', x - 3, y - 2)
    for x, y in ((-3, -26), (0, -21), (-4, -3)): p.art('ss\nso', x, y)
    return p.art('''
..ggyyy....
.gggggyyy..
ggggkkgggg.
nggksskgggg
ngggkkgkkkk
.nnggkkkkW.
..nnrrrkkW.
..nngggrr..
...nnnnng..''', 3, -36)
if __name__ == '__main__':
    contact([('a', skel_a()), ('b', skel_b()), ('c', skel_c()), ('a', cob_a()), ('b', cob_b()), ('c', cob_c())], '/home/can/Documents/rpg/agent/scratch/mobs/picked/open2.png', 6, 210)
