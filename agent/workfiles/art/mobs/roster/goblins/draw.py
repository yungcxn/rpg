import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'skeleton'))
from bits import *
FRONT = '''
......bnnnn......
....bbnnnnnnn....
...bbnnnnnnnnn...
s..bnkkkkkkknn..u
ussbkwuuuuuwknuuw
.wukukkkukkkwuuw.
..wkukosusokwuw..
...nkuussuwwkn...
...nnkussuwknn...
....nnkssuknn....
.....nnsunnn.....'''
SIDE = '''
......bnnnn......
....bbnnnnnnn....
...bbnnnnnnnnk...
...bnnnnnkkkkk...
s..bnnnnkwwwwwu..
ussbnnnkwksssuu..
.wuuunnkuukksuuu.
..wwuunkwuuuuusus
....nnnnkwuuwwwuu
....nnnnnkwwk..uw
.....nnnnnkk.....'''
BACK = '''
......bnnnn......
....bbnnnnnnn....
...bbnnnnknnnn...
s..bnnnnnknnnn..u
ussbnnnnnknnnnuuw
.wubnnnnnnknnnuw.
..wnnnnnnnnnnnw..
...nnnnnnnnnnn...
...nnnnnnnnnnn...
....nnnnnnnnn....
.....nnknnnn.....'''
SKIN = ('w', 'u', 's')
def knife(p, x, y, turn, edge=True):                    # a long curved knife, the grip at x, y; turn 0 points right
    p.shape('www', (-3, -1), (1, -1), (1, 1), (-3, 1), at=(x, y), turn=turn, edge=edge)
    return p.shape('yyW', (1, -1.6), (7, -2), (12, -4.5), (9, .6), (5, 1.8), (1, 1.6), at=(x, y), turn=turn, d=1, edge=edge)
def hand(p, x, y): return p.art('ssu\nuuw', x - 1, y - 1)
def foot(p, x, y, side=1): return p.art('ssuu' if side > 0 else 'ssuu', x - (0 if side > 0 else 2), y)
def coat(p, *pts): return p.shape('knb', *pts, d=1)
def front(step, h=0):
    p = P(); a, b = (0, -2) if step == 1 else (-2, 0)
    p.limb(SKIN, (-2, -4, 1.4), (-4, -1.5 + a, 1.3)); foot(p, -5, a, -1); p.limb(SKIN, (3, -4, 1.4), (5, -1.5 + b, 1.3)); foot(p, 4, b)
    coat(p, (-5, -10), (6, -10), (7, -3), (4, -4), (1, -2), (-2, -4), (-5, -3)); p.art('uuuuuuuuuw', -4, -6, edge=False)
    p.limb(SKIN, (-5, -8, 1.4), (-8, -6, 1.3), (-7, -4, 1.3)); hand(p, -7, -4)
    knife(p, 9, -4, -44 if step == 1 else -56); p.limb(SKIN, (6, -8, 1.4), (9, -7, 1.3), (9, -5, 1.3)); hand(p, 9, -4)
    return p.art(FRONT, -8, -19 + h)
def side(step, h=0):
    p = P()
    if step == 1: p.limb(SKIN, (1, -4, 1.4), (5, -1.5, 1.3)); foot(p, 4, 0); p.limb(SKIN, (-2, -4, 1.4), (-5, -1.5, 1.3)); foot(p, -6, 0)
    else: p.limb(SKIN, (1, -4, 1.4), (1, -2, 1.3)); foot(p, 1, -1); p.limb(SKIN, (-1, -4, 1.4), (-1, -1, 1.3)); foot(p, -2, 0)
    coat(p, (-6, -11), (3, -11), (5, -6), (3, -3), (-1, -4), (-4, -2), (-7, -4)); p.art('uuuuuuuuw', -5, -6, edge=False)
    x = 2 if step == 1 else 4
    knife(p, x + 1, -5, -8 if step == 1 else 4); p.limb(SKIN, (-2, -9, 1.5), (-3, -6, 1.3), (x, -5, 1.3)); hand(p, x, -5)
    return p.art(SIDE, -6, -19 + h)
def back(step, h=0):
    p = P(); a, b = (0, -2) if step == 1 else (-2, 0)
    knife(p, -9, -5, -112 if step == 1 else -122)
    p.limb(SKIN, (-2, -4, 1.4), (-4, -1.5 + a, 1.3)); foot(p, -5, a, -1); p.limb(SKIN, (3, -4, 1.4), (5, -1.5 + b, 1.3)); foot(p, 4, b)
    p.limb(SKIN, (-5, -8, 1.4), (-8, -7, 1.3), (-8, -5, 1.3)); hand(p, -8, -5); p.limb(SKIN, (6, -8, 1.4), (8, -6, 1.3), (7, -4, 1.3)); hand(p, 7, -4)
    coat(p, (-5, -10), (6, -10), (7, -3), (4, -4), (1, -2), (-2, -4), (-5, -3)); p.art('uuuuuuuuuw', -4, -6, edge=False)
    return p.art(BACK, -8, -18 + h)
def wind_r():                                           # down on its haunches, the knife far behind
    p = P(); p.limb(SKIN, (2, -3, 1.6), (6, -4, 1.5), (5, -1, 1.3)); foot(p, 4, 0)
    p.limb(SKIN, (1, -7, 1.4), (6, -7, 1.3), (9, -9, 1.3)); p.art('.s.s\nssu.\n.uus', 8, -11)
    p.limb(SKIN, (-4, -3, 1.6), (-8, -3, 1.5), (-9, -1, 1.3)); foot(p, -10, 0)
    coat(p, (-8, -9), (2, -10), (4, -5), (2, -2), (-3, -3), (-7, -2)); p.art('uuuuuuuuw', -6, -5, edge=False)
    knife(p, -11, -10, 200); p.limb(SKIN, (-4, -7, 1.5), (-8, -6, 1.4), (-10, -9, 1.3)); hand(p, -10, -10)
    return p.art(SIDE, -6, -16)
def hit_r():                                            # thrown at you, off the ground, the knife first
    p = P(); p.limb(SKIN, (-6, -8, 1.5), (-11, -7, 1.4), (-14, -9, 1.3)); p.art('su\nss\nuw', -17, -11)
    p.limb(SKIN, (-5, -6, 1.6), (-8, -4, 1.4), (-13, -4, 1.3)); p.art('su\nss\nuw', -16, -5)
    p.limb(SKIN, (-2, -12, 1.4), (-6, -15, 1.3), (-9, -14, 1.3)); hand(p, -10, -14)
    coat(p, (-9, -10), (2, -14), (5, -9), (-1, -5), (-8, -4)); p.mark(tube((-4, -10, 1), (-2, -5, 1)), 'u')
    p.art(SIDE, -3, -20); knife(p, 12, -6, 4); p.limb(SKIN, (2, -8, 1.5), (6, -5, 1.4), (11, -6, 1.3)); return hand(p, 11, -6)
def wind_d():
    p = P(); p.limb(SKIN, (-3, -3, 1.6), (-7, -4, 1.5), (-7, -1, 1.3)); foot(p, -8, 0, -1); p.limb(SKIN, (3, -3, 1.6), (7, -4, 1.5), (7, -1, 1.3)); foot(p, 6, 0)
    coat(p, (-5, -9), (6, -9), (6, -2), (1, -1), (-5, -2)); p.art('uuuuuuuuuw', -4, -4, edge=False)
    p.limb(SKIN, (-5, -7, 1.4), (-9, -8, 1.3), (-10, -5, 1.3)); p.art('ssu.\nuusu\ns.s.', -12, -5)
    knife(p, 11, -14, -38); p.limb(SKIN, (6, -7, 1.4), (11, -8, 1.4), (11, -12, 1.3)); hand(p, 11, -14)
    return p.art(FRONT, -8, -16)
def hit_d():                                            # stretched out low towards you, the knife under the hood
    p = P(); p.limb(SKIN, (-3, -5, 1.6), (-8, -7, 1.5), (-11, -5, 1.3)); foot(p, -13, -4, 1); p.limb(SKIN, (3, -5, 1.6), (8, -7, 1.5), (11, -5, 1.3)); foot(p, 11, -4)
    coat(p, (-5, -13), (6, -13), (7, -4), (1, -2), (-6, -4)); p.art(FRONT, -8, -13)
    p.limb(SKIN, (-6, -6, 1.4), (-9, -4, 1.3), (-8, 0, 1.3)); p.art('ssu.\nuusu\ns.s.', -10, 1)
    knife(p, 4, 3, 92); p.limb(SKIN, (6, -6, 1.5), (8, -2, 1.4), (4, 1, 1.3)); return hand(p, 4, 2)
def wind_u():
    p = P(); p.limb(SKIN, (-3, -3, 1.6), (-7, -4, 1.5), (-7, -1, 1.3)); foot(p, -8, 0, -1); p.limb(SKIN, (3, -3, 1.6), (7, -4, 1.5), (7, -1, 1.3)); foot(p, 6, 0)
    knife(p, -11, -14, 215); p.limb(SKIN, (-5, -7, 1.4), (-11, -8, 1.4), (-11, -12, 1.3)); hand(p, -11, -14)
    p.limb(SKIN, (6, -7, 1.4), (10, -8, 1.3), (11, -5, 1.3)); hand(p, 11, -5)
    coat(p, (-5, -9), (6, -9), (6, -2), (1, -1), (-5, -2)); p.art('uuuuuuuuuw', -4, -4, edge=False)
    return p.art(BACK, -8, -16)
def hit_u():
    p = P(); knife(p, -3, -24, -86); p.limb(SKIN, (-6, -14, 1.5), (-7, -19, 1.4), (-4, -22, 1.3)); hand(p, -3, -23)
    p.limb(SKIN, (6, -14, 1.4), (10, -17, 1.3), (11, -14, 1.3)); hand(p, 11, -14); p.art(BACK, -8, -21)
    p.limb(SKIN, (-3, -6, 1.6), (-6, -3, 1.4), (-5, 0, 1.3)); p.art('su\nss\nuw', -6, 0); p.limb(SKIN, (3, -6, 1.6), (6, -4, 1.4), (8, -1, 1.3)); p.art('su\nss\nuw', 8, -1)
    coat(p, (-5, -12), (6, -12), (5, -4), (1, -5), (-4, -3)); return p.art('uuuuuuuuw', -4, -8, edge=False)
def dead():
    p = P(); knife(p, 14, 2, 12); p.limb(SKIN, (-6, -2, 1.6), (-12, -4, 1.4), (-15, -2, 1.3)); p.limb(SKIN, (-6, 0, 1.6), (-11, 1, 1.4), (-15, 1, 1.3)); p.art('ss\nsu\nuw', -18, -3); p.art('ss\nsu\nuw', -18, 1)
    coat(p, (-8, -5), (2, -6), (4, 2), (-7, 2)); p.limb(SKIN, (0, 0, 1.4), (6, 3, 1.3), (11, 2, 1.3)); hand(p, 12, 2)
    return p.art('''
.....u.......
....us.......
...bnnnnnn...
..bbnnnnkkwu.
.bbnnnnkwwwus
.bnnnnkwkkuus
.bnnnnkwuuusw
.nnnnnkkwuuw.
..nnnnnnkk...
...sunnn.....
...ww........''', 1, -8)
if __name__ == '__main__':
    write(__file__, 'goblin: n b hood and coat, u skin, s its light, w its shade; the second colour is a recolour in fight.py', {
        'walk1_d': front(1), 'walk2_d': front(2, 1), 'wind_d': wind_d(), 'hit_d': hit_d(), 'walk1_r': side(1), 'walk2_r': side(2, 1), 'wind_r': wind_r(), 'hit_r': hit_r(),
        'walk1_u': back(1), 'walk2_u': back(2, 1), 'wind_u': wind_u(), 'hit_u': hit_u(), 'dead': dead()})
