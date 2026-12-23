from base import *
from open2 import BONE, ribs
from open5 import FUR, DEEP, STEEL
import glob, stage
HOUND = '''
..k.k........
.wkwk........
.wwwwww......
wwwkkwwwu....
wwksowwwwuuk.
wwwwwwwwwwkk.
.wwwwkkkkkkk.
..wwkrWkWkW..
...wkrrkkk...
...wwwWkWk...
....wwwww....'''
SMALL = '''
.k.k.....
.wkww....
wwkkwwu..
wwksowwuk
wwwwwkkkk
.wwkrWkW.
..wwWkWk.
...wwww..'''
def flamebit(p, x, y): return p.art('..o.\n.oso\nosWo\noWso\n.oo.', x, y, edge=False)
def dog(p, ember=True, spine=True):
    p.limb(FUR, (9, -11, 2.4), (12, -6, 1.8), (11, -1, 1.6)); p.limb(FUR, (-9, -10, 2.6), (-14, -7, 1.8), (-11, -1, 1.5)); p.limb(FUR, (-12, -14, 1.6), (-19, -16, 1.2), (-24, -22, .7)); p.solid(tube((-10, -13, 4.4), (-2, -14, 4.8), (7, -15, 6.4)), 'k', 'w', 'u', d=2)
    if ember: [p.mark(tube((x, -17, .6), (x - 1, -10, .7)), 'r') or p.dots('o', (x, -14), (x - 1, -13)) for x in (-4, -1, 2)]
    if spine: [p.shape(('k', 'k', 'w'), (-1.6, 1), (0, -4), (1.6, 1), at=(x, y), turn=-25) for x, y in ((-9, -18), (-5, -19), (-1, -20))]
    p.limb(FUR, (5, -12, 3), (6, -6, 2), (4, -1, 1.7)); p.limb(FUR, (-10, -12, 3.6), (-15, -7, 2.2), (-15, -1, 1.7)); [p.art('s.s', x, 0, edge=False) for x in (5, 12, -14, -10)]; return p
def hel_a():                                    # three necks out of one chest, three full heads
    p = P(); p.limb(FUR, (8, -18, 3), (9, -25, 2.4)); p.art(HOUND, 6, -37); dog(p); p.limb(FUR, (9, -15, 3), (15, -13, 2.6)); p.art(HOUND, 14, -18); p.limb(FUR, (8, -18, 3.4), (12, -23, 2.8)); return p.art(HOUND, 11, -29)
def hel_b():                                    # heads bud from the whole back like boils, small ones still blind
    p = dog(P(), spine=False); p.limb(FUR, (9, -17, 3.4), (14, -18, 3)); p.art(HOUND, 13, -24)
    for x, y, f in ((-14, -23, True), (-7, -28, False), (1, -31, False)): p.limb(FUR, (x + 5, -16, 2.6), (x + 4, y + 6, 2.2)); p.art(SMALL, x, y, flip=f)
    p.solid(ell(-3, -18, 2.6, 2.4), *DEEP); p.solid(ell(5, -20, 2.4, 2.4), *DEEP); return p
def hel_c():                                    # only necks: fire stands in the stumps, the heads run with him as burning skulls
    p = dog(P()); 
    for (x, y), (u, v) in (((8, -19), (9, -26)), ((9, -17), (17, -22)), ((9, -14), (18, -14))): p.limb(FUR, (x, y, 3), (u, v, 2.4)); p.solid(ell(u + .5, v, 2.6, 2.2), *DEEP); flamebit(p, round(u) - 1, round(v) - 6)
    return p
def head_c(k=0): p = P(); [flamebit(p, x, y) for x, y in ((-10, -10), (-7, -13), (-13, -8))]; return p.art(HOUND.replace('w', 's').replace('u', 'W'), -6, -14)
def head_a(): p = P(); p.solid(tube((-5, -7, 2.6), (-9, -6, 1.8)), *DEEP); [p.dots('r', q) for q in ((-12, -6), (-13, -5), (-15, -7), (-14, -4))]; return p.art(HOUND, -5, -13)
OG, OGH = ('n', 'g', 'y'), '''
....gggggg....
...glllllgg...
..glllllllgg..
..gllgggllgg..
gg.nnnnlnnnngg
lggnWknlnWknlg
.nggggglgggnn.
..gggglllggg..
.gggnggggnggg.
.ggnkkkkkkngg.
.ggWgggggWggg.
..nggggggggn..
...nnnnnnnn...'''
def ogre():                                     # a swamp brute: green over navy, a hide waistcoat, moss and a stump for a club
    p = P(); C = ('w', 'u', 's'); p.shape(C, (-5, -1.6), (8, -2.4), (14, -5), (27, -6), (29, -2), (28, 5), (14, 4.6), (8, 2), (-5, 1.6), at=(19, -11), turn=-78, d=2); p.mark(tube((22, -33, 1), (24, -24, 1)), 'g')
    for g in (-1, 1): p.limb(('w', 'u', 'u'), (g * 6, -10, 5), (g * 8, -4, 4.4)); p.solid(ell(g * 9, -1, 6, 2.8), 'k', 'w', 'u')
    p.solid(ell(0, -17, 13.5, 11) | ell(0, -26, 13.5, 7), *OG, d=3, up=1); p.solid(ell(0, -16, 9.5, 9), 'u', 's', 'W', d=2, up=1); p.dots('u', (0, -13), (1, -13)); 
    for g in (-1, 1): p.shape(('k', 'w', 'u'), (g * 3, -33), (g * 13, -31), (g * 14, -16), (g * 11, -8), (g * 8, -10), (g * 7, -20), d=2)
    p.shape(('w', 'u', 'o'), (-12, -9), (12, -9), (12, -6), (-12, -6)); p.art('sss\nsks\nsss', -1, -9)
    for g in (-1, 1): p.limb(OG, (g * 14, -26, 5), (g * 19, -19, 4.8), (g * 18.5, -12, 4.4), d=2); p.solid(ell(g * 19, -9, 5, 4.4), *OG, d=2); p.art('n.n\nn.n', g * 19 - 1, -8, edge=False)
    p.art(OGH, -7, -42); return p.art('ll.l\n.lgl', -1, -44)
def old(name, frame, table):
    f = stage.cells(os.path.join(os.path.dirname(HERE), 'roster', name, 'x.py')); return f[frame].recolour(table)
WOLF = {'n': 'w', 'b': 'w', 'y': 'u', 'W': 's'}; GREY = {'i': 'b', 'e': 'y', 'o': 'b'}
if __name__ == '__main__':
    print({n: {c for c in old('headless', 'walk1_r', {}).px.values()} for n in 'x'}, {c for c in old('wolves', 'walk1_r', {}).px.values()})
    contact([('a', hel_a()), ('b', hel_b()), ('c', hel_c()), ('ha', head_a()), ('hc', head_c()), ('ogre', ogre())] + [('w', old('wolves', f, WOLF)) for f in ('walk1_r', 'wind_r', 'hit_r', 'walk1_d')] + [('h', old('headless', f, GREY)) for f in ('walk1_r', 'wind_r', 'walk1_d')] + [('i', old('imp', f, {})) for f in ('walk1_r', 'wind_r', 'walk1_d')], '/home/can/Documents/rpg/agent/scratch/mobs/picked/open7.png', 5, 250)
