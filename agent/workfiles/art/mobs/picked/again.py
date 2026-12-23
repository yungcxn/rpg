# again.py: the second round on six picked mobs: the vulture rotten, its shadow small, the skeleton with the shield, the suit, the cursed swordsman, the ogre's arms
from base import *
from open2 import SKULL, BONE, ribs, leg, blade
from open3 import DARK, SUIT, SHIRT, case, trousers, jacket, vul_a
from open4 import STEEL, IRON, RED, GOLD
import open7
def holes(p, *spots):                           # a hole in the coat: black inside, a frayed rust edge, a rib across it
    for x, y, a, b, r in spots:
        h = ell(x, y, a, b); p.mark(near(h), 'w'); p.mark(h, 'k')
        if r: p.dots('s', *[(q, y) for q in range(int(x - a), int(x + a))]); p.dots('W', (int(x - a), y))
    return p
ROTHEAD = '''
..rrWWs...
.rrWWWWsw.
rrWkkkWsss
wrWkokWssss
.wrWWWssuss
..wrwWuukus
...w.r.kuss
...r....ku.
...r......w'''
def vul_r1():                                   # the mourner gone off: holes, a bare spine in the neck, half the ruff fallen out
    p = P(); p.bone((1, -5), (2, -1), 'uu'); p.bone((-3, -5), (-2, -1), 'uu'); p.art('u.u.u', 1, 0, edge=False); p.art('u.u.u', -4, 0, edge=False)
    p.shape(DARK, (2, -29), (-5, -29), (-11, -22), (-12, -12), (-16, -1), (-12, -6), (-11, -2), (-9, -8), (-7, 0), (-5, -7), (-2, -1), (-1, -9), (2, -3), (3, -9), (6, -4), (7, -16), d=2)
    for a, b in (((-6, -22), (-9, -10)), ((-2, -20), (-4, -9))): p.mark(tube((*a, .6), (*b, .8)), 'k')
    p.mark(poly((1, -22), (5, -23), (6, -15), (4, -10), (1, -13)), 'k'); [p.dots('W', (2, y), (3, y), (4, y)) or p.dots('s', (5, y), (1, y + 1)) for y in (-21, -18, -15)]; p.mark(poly((-11, -13), (-8, -14), (-8, -8), (-10, -5)), 'k'); p.dots('s', (-10, -11), (-9, -11), (-10, -8), (-9, -8)); p.mark(tube((-5, -24, .5), (-6, -19, .5)), 'w')
    p.limb(('w', 'r', 'i'), (2, -27, 2), (8, -31, 1.6), (13, -28, 1.6)); [p.dots('W', q) for q in ((4, -30), (6, -32), (8, -33), (10, -32))]; [p.dots('s', q) for q in ((5, -30), (7, -32), (9, -32), (11, -31))]
    p.shape(('w', 'u', 's'), (-4, -31), (2, -32), (6, -28), (3, -24), (1, -27), (-1, -21), (-3, -26), (-7, -23)); p.dots('W', (-3, -30), (-1, -31), (1, -31)); p.dots('r', (4, -27), (3, -26))
    return p.art(ROTHEAD, 11, -32)
def vul_r2():                                   # further gone: the breast open to the ribs, one wing down to bones and quills, a skull with skin on the crown
    p = P(); p.bone((1, -7), (2, -1)); p.bone((-3, -7), (-2, -1)); p.art('s.s.s', 1, 0, edge=False); p.art('s.s.s', -4, 0, edge=False)
    p.shape(DARK, (2, -29), (-5, -29), (-10, -23), (-10, -14), (-8, -9), (-4, -6), (-1, -9), (4, -8), (7, -17), d=2)
    p.part(poly((0, -25), (6, -24), (7, -15), (4, -9), (-1, -11)), 'k')
    for y, a, b in ((-23, 1, 6), (-20, 0, 7), (-17, 0, 7), (-14, 0, 6), (-11, 1, 4)): p.dots('W', *[(x, y) for x in range(a, b)]); p.dots('s', (b, y), (b, y + 1), (a, y + 1))
    p.mark(ell(3, -15.5, 1.6, 1.4), 'r')
    p.bone((-6, -27), (-12, -21)); p.bone((-12, -21), (-14, -11))
    for x, y, u, v in ((-13, -14, -18, 0), (-12, -14, -13, -1), (-11, -17, -8, -2)): p.shape(DARK, (0, -1.2), (10, -1.8), (15, 0), (10, 1.6), (0, 1.2), at=(x, y), turn=math.degrees(math.atan2(v - y, u - x)))
    p.bone((2, -27), (7, -31)); p.bone((7, -31), (13, -28)); [p.dots('r', q) for q in ((3, -26), (5, -28), (8, -29), (10, -29), (11, -28))]
    p.shape(('w', 'u', 's'), (-7, -30), (-1, -32), (4, -29), (1, -26), (-2, -27), (-4, -22), (-6, -26), (-9, -23)); p.dots('W', (-4, -30), (-2, -31))
    return p.art('''
..rrrWW...
.rrrWWWss.
rrWkkkWsss
.WWkokWssss
.sWkkkssuss
..sssskkkus
...uss..kss
....u...ku.''', 11, -32)
WING = ('..........nn.\n.nnn....nnn..\nnnnnnnnnnn...\nnnnnnnnnnnnnn\nnnnnnnnnnn...\nnnnnn..nnnn..\n.........nnn.', '.........nn\n.nnn...nnn.\nnnnnnnnnn..\nnnnnnnnnnnn\nnnnnnnnnn..\nnnnn..nnnn.')
def shade(up):                                  # the picked bird's shadow drawn new at half its span, the feathers spread like a hand
    p = P(); w = WING[0 if up else 1]
    p.art(w, 1, -6, edge=False); p.art(w, -len(w.split('\n')[0]), -6, edge=False, flip=True); return p.art('.nn.\n.nn.\n.nn.\n.nn.\n.nn.\n.nn.\n.nn.\nnnnn\nnnnn\nn..n', -2, -7, edge=False)
def shield(p, x=0, y=0, turn=0):                # the knight's split shield, px for px, moved
    p.shape(('w', 'u', 'o'), (6, -23), (15, -21), (14, -15), (16, -12), (12, -5), (6, -10), at=(x, y), d=2); p.mark(tube((10 + x, -22 + y, .8), (11 + x, -7 + y, .8)), 'n'); return p.dots('y', (8 + x, -19 + y), (13 + x, -19 + y), (9 + x, -12 + y))
def skel_s():                                   # skel_a with the shield before him, the falchion drawn back
    p = P(); leg(p, (2, -11), (7, -7), (5, -1)); leg(p, (-2, -11), (-6, -6), (-9, -1)); p.bone((4, -20), (10, -14))
    p.shape(('k', 'w', 'u'), (-5, -13), (5, -13), (4, -5), (2, -8), (0, -4), (-3, -7), (-6, -5)); ribs(p, -3, -22, 4, 10, -.3)
    for x, y in ((-5, -13), (-7, -16), (-8, -19), (-7, -22), (-4, -25), (0, -26)): p.art('Ws\nsu', x, y)
    p.art(SKULL, 4, -30); shield(p, 4, 4); p.bone((-3, -22), (-8, -15)); p.bone((-8, -15), (-13, -17)); blade(p, -13, -17, -128, 18); return p.art('Ws\nWs', -14, -18)
PLANT = ('w', 'p', 'i')
def suit_f():                                   # a pitcher plant grown out of the collar: a lidded throat with teeth, the poison stands in it and runs over
    p = trousers(P()); jacket(p, 1); p.limb(('n', 'g', 'y'), (-3, -26, 1.2), (-9, -29, 1), (-13, -25, .8), (-11, -21, .6)); p.shape(PLANT, (-7, -48), (-1, -53), (8, -52), (14, -47), (12, -45), (4, -47), (-2, -44), d=2); p.limb(PLANT, (-5, -47, 1.6), (-6, -42, 1.8))
    p.shape(PLANT, (-7, -43), (10, -42), (8, -34), (5, -29), (4, -26), (-3, -26), (-5, -31), d=3); p.part(ell(2, -42, 8.4, 2.6), 'k'); p.dots('g', *[(x, -41) for x in range(-3, 8)])
    for x in (-5, -2, 1, 4, 7): p.dots('W', (x, -44), (x, -43))
    for x in (-4, -1, 2, 5, 8): p.dots('W', (x, -40), (x, -39)); p.dots('s', (x, -38))
    for a, b in (((-3, -36), (-1, -28)), ((1, -36), (1, -28)), ((5, -36), (3, -29))): p.mark(tube((*a, .5), (*b, .5)), 'r')
    p.dots('l', (9, -39), (9, -38), (9, -36)); p.limb(SUIT, (-4, -23, 3), (-7, -16, 2.4), (-1, -12, 2)); p.art('yg\ngg', 0, -13); return case(p, 1, -6)
def suit_g():                                   # nobody in the suit: only smog in the collar, and the case is the one that lives, it drags him along
    p = trousers(P()); jacket(p, 1); p.shape(SHIRT, (-5, -28), (5, -28), (6, -25), (-5, -25)); p.part(ell(.5, -28, 4.6, 1.5), 'k')
    p.limb(('n', 'p', 'i'), (1, -28, 3), (-2, -33, 3.2), (2, -39, 2.4), (-1, -44, 1.5), (-4, -47, .6), d=1); p.mark(tube((1, -31, .5), (0, -35, .5), (3, -38, .4)), 'n')
    for x, y, r in ((-8, -41, 1.5), (5, -46, 1.2), (-9, -50, .9)): p.solid(ell(x, y, r * 1.3, r), 'n', 'p', 'i', d=1, edge=False)
    p.limb(SUIT, (-3, -23, 3), (3, -19, 2.4), (9, -17, 2)); p.art('.WW\nWWs\n.Ws', 10, -19); B = ('w', 'u', 'o')
    p.shape(B, (12, -19), (26, -25), (28, -20), (14, -14), d=2); p.part(poly((14, -14), (27, -19), (27, -10), (14, -10)), 'k'); p.shape(B, (12, -11), (27, -11), (27, -4), (12, -4), d=2)
    for x in range(15, 28, 3): y = round(-14 - (x - 14) * .4); p.dots('W', (x, y), (x, y + 1)); p.dots('s', (x, y + 2)); p.dots('W', (x - 1, -11), (x - 1, -12)); p.dots('s', (x - 1, -13))
    p.limb(('w', 'r', 'i'), (16, -11, 1.4), (23, -12, 1.4), (29, -9, 1.2), (31, -5, .8)); p.dots('s', (16, -8), (23, -8), (17, -19), (23, -22)); p.mark({(x, -7) for x in range(12, 28)}, 'w'); return p
def suit_h():                                   # an angler from the deep: a jaw wider than the shoulders, its own lamp hung before it
    p = trousers(P()); jacket(p, 2); p.solid(poly((-8, -33), (-4, -41), (4, -43), (11, -39), (14, -34), (15, -27), (9, -24), (0, -25), (-6, -27)), 'k', 'n', 'b', d=2); p.dots('b', (-3, -36), (-1, -32), (-4, -31), (0, -28), (-2, -39))
    p.shape(('k', 'n', 'b'), (-6, -34), (-13, -39), (-14, -33), (-11, -28)); p.part(poly((3, -34), (14, -35), (15, -28), (8, -27), (3, -30)), 'k')
    for x, y in ((5, -34), (8, -34), (11, -35), (14, -35)): p.dots('W', (x, y), (x, y + 1)); p.dots('s', (x, y + 2))
    for x, y in ((6, -28), (9, -28), (12, -28), (15, -29)): p.dots('W', (x, y), (x, y - 1)); p.dots('s', (x, y - 2))
    p.art('.kkk\nkssk\nksrk\n.kk.', 3, -40, edge=False); p.limb(('n', 'n', 'b'), (0, -42, 1.5), (4, -49, 1.2), (11, -51, 1.1), (18, -47, 1), (18, -44, .9)); p.art('.o.\noWs\nsso\n.o.', 17, -43)
    p.limb(SUIT, (-4, -23, 3), (-7, -16, 2.4), (-1, -12, 2)); p.art('nb\nnn', 0, -13); return case(p, 1, -6)
def hat(p, tones=('w', 'u', 's')):
    p.shape(tones, (-13, -35), (-4, -39), (1, -43), (4, -43), (9, -39), (17, -35), (15, -34), (-11, -34), d=2); p.mark(tube((2, -42, .5), (-6, -36, .5)), 'w'); return p.mark(tube((3, -42, .5), (9, -36, .5)), 'w')
def hakama(p, tones=('k', 'n', 'b')):           # wide pleated trousers in the wanderer's own stance, straw sandals
    p.art('uuuuu', 4, 0); p.art('uuuuu', -14, 0); p.shape(tones, (-1, -17), (5, -17), (11, -3), (8, -1), (2, -2), (0, -10)); p.shape(tones, (-4, -17), (2, -17), (0, -8), (-7, -1), (-15, -2), (-12, -8), d=2)
    p.mark(tube((3, -14, .5), (7, -4, .5)), 'k'); p.mark(tube((-2, -13, .5), (-9, -4, .5)), 'k'); return p.mark(tube((-4, -13, .5), (-12, -4, .5)), 'k')
def evil(p, x, y, turn, l=30, tones=('k', 'k', 'w'), vein='r'):   # the wanderer's blade gone black, a lit crack down its length
    p.shape(tones, (4, -1.6), (l - 3, -2.6), (l, -3.4), (l - 3, 1), (4, 1.6), at=(x, y), turn=turn, d=1); a = math.radians(turn); at = lambda u, v: (x + u * math.cos(a) - v * math.sin(a), y + u * math.sin(a) + v * math.cos(a))
    p.dots(vein, *[at(u, -.6 + (u // 3 % 2) * .9) for u in range(5, l - 3)]); p.dots('o', *[at(u, -.4) for u in range(8, l - 4, 6)]); return p.shape(GOLD, (2.6, -2.6), (4.4, -2.6), (4.4, 2.6), (2.6, 2.6), at=(x, y), turn=turn)
def cur_a():                                    # the blade owns him: it has grown up the arm to the neck, one eye is already its own
    p = hakama(P()); evil(p, -9, -14, 164); p.shape(('k', 'w', 'u'), (-4, -29), (5, -29), (6, -20), (4, -14), (-5, -14), (-6, -22), d=2); p.mark(poly((2, -28), (5, -28), (4, -20)), 'n'); p.mark({(x, -16) for x in range(-6, 7)} | {(x, -15) for x in range(-6, 7)}, 'r')
    p.shape(('w', 'w', 'u'), (-3, -30), (2, -30), (2, -22), (-3, -14), (-8, -10), (-11, -12), (-9, -18), (-8, -26), d=2); p.art('kwrkky\nwrkoWk\nwwrkky\n.wwrby\n..wnb.', -1, -34)
    p.limb(('k', 'w', 'r'), (-4, -27, 3), (-10, -21, 2.8), (-9, -15, 2.4))
    for x, y, u, v in ((-7, -26, -12, -31), (-11, -22, -17, -25), (-11, -18, -16, -18)): p.shape(('k', 'w', 'r'), (0, -1.3), (6, 0), (0, 1.3), at=(x, y), turn=math.degrees(math.atan2(v - y, u - x)))
    p.dots('o', (-9, -22), (-6, -25), (-9, -18)); p.mark(tube((-2, -29, .6), (0, -32, .5), (2, -32, .4)), 'r'); hat(p); return p.solid(ell(-9, -14, 2.4, 2.2), 'k', 'w', 'r')
def seal(p, x, y, l=6): return p.art('\n'.join(['WWs', 'WrW', 'rrs', 'WrW', 'rWs', 'Wrs', 'WWs', '.Ws'][:l]), x, y)
def cur_b():                                    # nobody left: robe, hat and sword stand by themselves, held together by paper seals, cold fire inside
    p = P(); p.shape(('k', 'n', 'b'), (-5, -18), (5, -18), (8, -7), (5, -9), (4, -4), (1, -8), (-2, -3), (-5, -7), (-10, -2), (-10, -8), (-14, -5), (-9, -13), d=2)
    p.shape(('y', 'W', 'W'), (4, -1), (27, -2), (30, -3), (27, .6), (4, 1), at=(-9, -14), turn=164, d=1); p.shape(GOLD, (2.6, -2.6), (4.4, -2.6), (4.4, 2.6), (2.6, 2.6), at=(-9, -14), turn=164); seal(p, -24, -11, 5); seal(p, -30, -9, 4)
    p.shape(('k', 'n', 'b'), (-4, -29), (5, -29), (6, -20), (4, -14), (-5, -14), (-6, -22), d=2); p.part(poly((0, -30), (5, -30), (6, -24), (3, -17), (1, -23)), 'k'); p.dots('p', (3, -20), (3, -22), (2, -23), (4, -24)); p.mark({(x, -15) for x in range(-6, 7)}, 'p')
    p.shape(('k', 'n', 'p'), (-3, -30), (1, -30), (1, -22), (-3, -14), (-9, -9), (-13, -11), (-10, -17), (-8, -26), d=2); p.art('..p.p..\n.pippi.\npiyWyip\npyWWWyp\n.piyip.\n..pip..', -1, -35, edge=False); hat(p, ('k', 'n', 'b')); p.mark(tube((2, -42, .5), (-6, -36, .5)), 'b')
    seal(p, 9, -33, 8); seal(p, -8, -33, 6); p.dots('k', (1, -32), (4, -32)); p.limb(('k', 'n', 'p'), (-4, -26, 2.4), (-9, -20, 2.4), (-9, -16, 2.6)); return p.part({(-10, -14), (-9, -14), (-8, -14), (-9, -13)}, 'p')
def cur_c():                                    # killed many times, never allowed to fall: broken blades stand in his back, he bleeds black
    p = P()
    for x, y, t, l in ((-5, -27, -150, 17), (-7, -22, -172, 15), (-2, -29, -122, 15)): p.shape(('b', 'y', 'W'), (0, -1), (l - 6, -1), (l - 6, 1), (0, 1), at=(x, y), turn=t); p.shape(GOLD, (l - 6, -2.4), (l - 4.6, -2.4), (l - 4.6, 2.4), (l - 6, 2.4), at=(x, y), turn=t); p.shape(('w', 'w', 'r'), (l - 4, -1), (l + 2, -1), (l + 2, 1), (l - 4, 1), at=(x, y), turn=t)
    hakama(p, ('k', 'w', 'u')); p.shape(('u', 'y', 'W'), (4, -1), (27, -2), (30, -3), (27, .6), (4, 1), at=(-9, -14), turn=164, d=1); p.shape(GOLD, (2.6, -2.6), (4.4, -2.6), (4.4, 2.6), (2.6, 2.6), at=(-9, -14), turn=164)
    p.shape(('u', 's', 'W'), (-4, -29), (5, -29), (6, -20), (4, -14), (-5, -14), (-6, -22), d=2); p.mark(poly((2, -29), (5, -28), (5, -20), (3, -17)), 'k'); [p.dots('W', (x, y)) for y in (-26, -23, -20) for x in (3, 4, 5)]; p.mark({(x, y) for x in range(-6, 7) for y in (-16, -15)}, 'w'); p.mark(ell(-2, -22, 2, 3), 'r'); p.mark(tube((-2, -20, .8), (-3, -16, .6)), 'w')
    p.art('''
.sWWWW.
sWkkWk
uWkokk
.sWWsW
..kWkW
..sssu''', 0, -35); hat(p); p.dots('k', (-8, -35), (-7, -35), (12, -35), (13, -36)); p.limb(('u', 's', 'W'), (-4, -26, 2.6), (-9, -20, 2.4)); p.bone((-10, -18), (-9, -15)); return p.art('Ws\nWs\nsu', -10, -15)
OGA = ('n', 'g', 'y')
def fist(p, x, y):                              # four fingers over what it holds, the thumb laid across them
    return p.art('''
...gggggg.
.gggllllgn
gggnnnnnnn
glggllllgn
ggnnnnnnnn
glggllllgn
ggnnnnnnnn
.ggglllgn.
..nnnnnn..''', x - 5, y - 4)
def cuff(p, x, y, w): p.shape(('w', 'u', 'o'), (x - w, y - 1.6), (x + w, y - 1.6), (x + w, y + 1.8), (x - w, y + 1.8)); return p.dots('s', (x - w + 2, y), (x, y), (x + w - 2, y))
def ogre2():                                    # the ogre px for px but his arms, hands and the club he now really holds
    p = P(); C = ('w', 'u', 's')
    for g in (-1, 1): p.limb(('w', 'u', 'u'), (g * 6, -10, 5), (g * 8, -4, 4.4)); p.solid(ell(g * 9, -1, 6, 2.8), 'k', 'w', 'u')
    p.solid(ell(0, -17, 13.5, 11) | ell(0, -26, 13.5, 7), *open7.OG, d=3, up=1); p.solid(ell(0, -16, 9.5, 9), 'u', 's', 'W', d=2, up=1); p.dots('u', (0, -13), (1, -13))
    for g in (-1, 1): p.shape(('k', 'w', 'u'), (g * 3, -33), (g * 13, -31), (g * 14, -16), (g * 11, -8), (g * 8, -10), (g * 7, -20), d=2)
    p.shape(('w', 'u', 'o'), (-12, -9), (12, -9), (12, -6), (-12, -6)); p.art('sss\nsks\nsss', -1, -9)
    p.limb(OGA, (-19, -19, 4.4), (-19, -11, 3.6), d=2); p.limb(OGA, (-14, -26, 5.4), (-19, -19, 5), d=2); p.mark(tube((-22, -17, .5), (-17, -16, .5)), 'n'); p.mark(tube((-14, -23, .5), (-16, -20, .5)), 'n'); p.dots('n', (-20, -24), (-18, -26), (-21, -14), (-18, -13)); p.dots('l', (-17, -28), (-16, -28)); cuff(p, -19, -11, 4); p.art('''
..ggggggg..
.gglllllggn
gglllllgggn
gglllggggnn
ggnggngggnn
glnglnglngn
glnglnglngn
gnnglnglnn.
...nn.nn...''', -24, -9)
    p.shape(C, (-7, -1.6), (4, -2), (10, -4), (22, -6.4), (28, -5), (29, 1), (26, 6), (12, 5), (5, 2.2), (-7, 1.8), at=(25, -21), turn=-72, d=2); a = math.radians(-72); at = lambda u, v: (25 + u * math.cos(a) - v * math.sin(a), -21 + u * math.sin(a) + v * math.cos(a))
    for u, v, w, z in ((10, -1, 25, -3), (12, 2, 24, 3)): p.mark(tube((*at(u, v), .5), (*at(w, z), .5)), 'w')
    p.mark(ell(*at(18, 0), 2, 2), 'w'); p.dots('s', at(18, 0)); p.mark(tube((*at(27, 3), 1.4), (*at(21, 5), 1)), 'g'); p.dots('l', at(26, 4), at(23, 5))
    p.limb(OGA, (20, -17, 4.6), (24, -20, 3.8), d=2); p.limb(OGA, (14, -26, 5.4), (19, -18, 5), d=2); p.mark(tube((14, -22, .5), (17, -18, .5)), 'n'); p.mark(tube((16, -14, .5), (21, -14, .5)), 'n'); p.dots('n', (20, -25), (18, -27)); p.mark(tube((20, -22, .5), (23, -16, .5)), 'n'); p.mark(tube((11, -24, .5), (12, -20, .5), (15, -17, .5)), 'n'); p.dots('l', (15, -29), (16, -29), (17, -28)); p.shape(C, (-2, -2), (3, -2), (3, 2), (-2, 2), at=(23, -15), turn=-72, d=1); fist(p, 25, -22)
    p.art(open7.OGH, -7, -42); return p.art('ll.l\n.lgl', -1, -44)
if __name__ == '__main__':
    import open2, open4
    out = '/home/can/Documents/rpg/agent/scratch/mobs/check/again.png'
    contact([('0', vul_a()), ('1', vul_r1()), ('2', vul_r2()), ('s', Cell(shade(1).px)), ('s', Cell(shade(0).px)), ('a', open2.skel_a()), ('s', skel_s()), ('f', suit_f()), ('g', suit_g()), ('h', suit_h()), ('b', open4.mec_b()), ('a', cur_a()), ('b', cur_b()), ('c', cur_c()), ('o', open7.ogre()), ('o', ogre2())], out, 6, 230)
