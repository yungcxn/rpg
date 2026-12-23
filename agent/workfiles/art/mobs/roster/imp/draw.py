from pix import *
B = ('k', 'w', 'r'); H = ('u', 's', 'W')
FACE = '''
..rrrrww..
.rrrrwwww.
rrrwwwwwwk
rkkwwwwkkw
wsskwwkssw
wwskwwksww
.wwwkkwww.
..wwwwww..
...wwww...'''
BACK = '''
..rrrrww..
.rrrrwwww.
rrrrwwwwww
rrrwwwwwww
rwwwwwwwwk
wwwwwwwwkk
.wwwwwwkk.
..wwwwkk..'''
SIDE = '''
..rrrrr....
.rrrrrrw...
rrrrwwwww..
rrwwwkkkkk.
rwwwwkssk..
rwwwwkkswrr
wwwwwwwwwwr
.wwwwwwwkk.
..kkwwww...
.....ww....'''
def horns(f, x, y):
    for s in (-1, 1):
        f.limb(H, (x + s * 3, y - 7, 1.7), (x + s * 7, y - 8.5, 1.6), (x + s * 8.5, y - 12, 1.3), (x + s * 7, y - 14.5, .9))
def ears(f, x, y):
    for s in (-1, 1): f.body(B, (x + s * 4, y - 5), (x + s * 9, y - 6), (x + s * 5, y - 1), d=1)
def tail(f, *p):
    f.limb(B, *p); x, y, _ = p[-1]
    f.body(('w', 'r', 'r'), (x - 3, y + 1), (x, y - 5), (x + 4, y + 2), (x, y), d=1)
def legs(f, a=0, b=0, w=0):
    for s, up in ((-1, a), (1, b)):
        f.limb(B, (s * 2, -7, 2), (s * (5 + w), -5 - up, 1.8), (s * (3 + w), -1.6 - up, 1.5)); f.body(B, (s * (3 + w) - 3, -up), (s * (3 + w) - 2, -3 - up), (s * (3 + w) + 2, -3 - up), (s * (3 + w) + 3, -up), d=1)
def front(back, pose):
    f = Fig()
    if not back: tail(f, (3, -6, 1.4), (9, -5, 1.3), (11, -9, 1.2), (12, -12, 1))
    if pose == 'stand':
        legs(f); f.body(B, (-4, -11), (4, -11), (3, -4), (-3, -4))
        for s in (-1, 1): f.limb(B, (s * 4, -10, 1.6), (s * 7, -8, 1.5), (s * 6, -5, 1.5)); f.fist(s * 6, -4.5, ('w', 'r', 'r'))
        h = (0, -9)
    if pose == 'wind':
        legs(f, w=1); f.body(B, (-4, -12), (4, -12), (3, -5), (-3, -5)); h = (0, -9)
    if pose == 'hit':
        legs(f, w=2); f.body(B, (-5, -11), (5, -11), (4, -4), (-4, -4)); h = (0, -5)
    x, y = h
    if back: tail(f, (0, -6, 1.5), (6, -4, 1.4), (10, -7, 1.3), (9, -12, 1))
    if pose == 'wind':
        for s in (-1, 1): f.limb(B, (s * 3, -9, 1.6), (s * 10, -10, 1.6), (s * 11, -18, 1.5), (s * 7, -23, 1.5)); f.fist(s * 6, -23.5, ('w', 'r', 'r'))
    if pose == 'hit':
        for s in (-1, 1): f.limb(B, (s * 5, -9, 1.7), (s * 9, -8, 1.6), (s * 8, -3.5, 1.5)); f.body(('w', 'r', 'r'), (s * 8 - 2, -5), (s * 8 + 2, -5), (s * 8 + 3, -1), (s * 8 - 3, -1), d=1)
    horns(f, x, y); ears(f, x, y); f.stamp(BACK if back else FACE, x - 5, y)
    return f.cell()
def side(pose):
    f = Fig()
    if pose == 'stand':
        tail(f, (-3, -4, 1.5), (-9, -2, 1.4), (-14, -4, 1.3), (-14, -8, 1))
        leg(f, 2, -6, 5, 1); f.body(B, (-6, -11), (2, -12), (3, -4), (-4, -4), d=3); leg(f, -2, -6, 0, 0); h = (3, -9)
    if pose == 'wind':
        tail(f, (-3, -5, 1.5), (-9, -6, 1.4), (-13, -3, 1.3), (-15, -7, 1))
        leg(f, 1, -6, 6, 0); f.body(B, (-7, -11), (0, -12), (3, -5), (-3, -4)); leg(f, -2, -6, -6, 0); h = (-1, -10)
    if pose == 'hit':
        tail(f, (-5, -6, 1.5), (-10, -8, 1.4), (-12, -12, 1.3), (-9, -16, 1))
        leg(f, 0, -5, -7, 0); f.body(B, (-6, -8), (3, -11), (6, -6), (-2, -3)); leg(f, 2, -5, 6, 0); h = (8, -5)
    x, y = h
    if pose == 'wind': f.limb(('k', 'k', 'w'), (1, -11, 1.5), (8, -13, 1.5), (8, -20, 1.5), (3, -24, 1.4))
    f.stamp(SIDE, x - 4, y); f.body(B, (x - 2, y - 5), (x - 8, y - 6), (x - 2, y - 1), d=1)
    f.limb(H, (x + 0, y - 7, 1.7), (x - 4, y - 10, 1.6), (x - 9, y - 11, 1.3), (x - 12, y - 9, .9))
    if pose == 'stand': f.limb(B, (-2, -9, 1.8), (-1, -5, 1.7), (4, -5, 1.6)); f.fist(5, -5, ('w', 'r', 'r'))
    if pose == 'wind': f.limb(B, (-5, -10, 1.7), (-11, -13, 1.6), (-9, -20, 1.5), (-4, -24, 1.4)); f.fist(-3, -24, ('w', 'r', 'r')); f.fist(2.5, -24, ('w', 'r', 'r'))
    if pose == 'hit': f.limb(B, (0, -8, 1.8), (4, -3, 1.7), (11, -3, 1.6)); f.fist(12, -3, ('w', 'r', 'r'))
    return f.cell()
def leg(f, x, y, to, up):
    f.limb(B, (x, y, 2.1), (max(x, to) + 1, y + 3 - up, 1.8), (to - 1, -2 - up, 1.5)); f.body(B, (to - 3, -up), (to - 2, -3 - up), (to + 1, -3 - up), (to + 4, -up), d=1)
def dead():
    f = Fig(); f.limb(B, (6, -4, 1.7), (13, -3, 1.6), (17, -6, 1.2)); f.body(B, (-4, -7), (6, -6), (7, -1), (-4, -1)); f.limb(B, (6, -3, 2), (11, -6, 1.7), (14, -2, 1.5))
    f.limb(H, (-7, -6, 1.7), (-5, -9, 1.6), (-8, -12, 1.3), (-11, -11, .9)); f.limb(H, (-13, -3, 1.6), (-17, -4, 1.4), (-18, -7, 1))
    f.stamp('''
..rrwwwww.
.rwwwwwwww
rwwkwwwwww
rwkkwwwwww
wwwwwwwwww
.wwwwwwww.
..wwwww...''', -14, -1)
    f.limb(B, (-1, -4, 1.7), (3, -1.5, 1.6), (-4, -1.6, 1.6)); return f.cell()
def ball(k):
    f = Fig(); f.part(poly(*[((-6, 1), (-3, -5), (-1, -3 - k), (2, -8 + 2 * k), (3, -3), (6, -5 + k), (5, 2), (1, 5), (-4, 4))][0]), 'r')
    f.mark(tube((0, 0, 3.4), (1, -2, 2.6)), 'o'); f.mark(tube((0, 1, 1.9), (1, 0, 1.4)), 's'); c = ink(f.px); return Cell(c, True)
N = {}
for p, n in (('stand', 'walk1'), ('wind', 'wind'), ('hit', 'hit')): N |= {f'{n}_d': front(False, p), f'{n}_r': side(p), f'{n}_u': front(True, p)}
N |= {'dead': dead(), 'fx_fireball1': ball(0), 'fx_fireball2': ball(2).flip()}
save(__file__, N)
