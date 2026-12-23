import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'nightmare'))
from pen import *
R, D, H, B = 'r', 'w', 'n', 'w'  # skin, its far side, horn, fur
def flame(p, x, y, size, lean=0):  # a lick off a horn's point: 0 none, 1 lit, 2 standing tall; lean lays it over
    if not size: return
    x, y = round(x), round(y); h = 5 if size == 1 else 8; k = 1 if size == 1 else 1.6
    p.poly('o', (x - 1.5 * k, y + 1), (x - 2 * k + lean * .2, y - h * .35), (x - .4 + lean * .6, y - h * .6), (x + 1 + lean, y - h),
           (x + 1.6 * k + lean * .5, y - h * .5), (x + 2 * k + lean * .2, y - h * .2), (x + 1.4 * k, y + 1))
    p.poly('s', (x - 1, y + 1), (x + lean * .2, y - h * .4), (x + 1.4, y + 1))
SPOT = [(22, -1), (21, -12), (8, -20)]  # a horn's three points off its root: two thorns outside, the tip turned in
def horns(p, x, y, lit=(0,) * 6, tilt=0, lean=0, run=0, wide=1, dy=(0, 0)):
    def t(s, a, b): a *= s * wide; return x + a * math.cos(tilt) - b * math.sin(tilt), y + a * math.sin(tilt) + b * math.cos(tilt)
    for s in (-1, 1):
        b = [(2, 0, 2.4), (8, 2, 2.6), (14, 0, 2.3), (16, -7, 2), (14, -15, 1.4), (8, -20, .6)]
        p.limb(H, *[(*t(s, a, q), r) for a, q, r in b])
        p.limb(H, (*t(s, 13, 1), 1.6), (*t(s, *SPOT[0]), .5)); p.limb(H, (*t(s, 15, -9), 1.6), (*t(s, *SPOT[1]), .5))
        if run: p.limb('o', *[(*t(s, a, q), r * .55) for a, q, r in b[:run]])
    for i, (s, k) in enumerate(((-1, 0), (-1, 1), (-1, 2), (1, 2), (1, 1), (1, 0))): flame(p, *t(s, *SPOT[k]), lit[i], lean)
def goat(p, c, hip, knee, hock, hoof, toe=1):
    p.limb(c, (*hip, 3), (*knee, 2.6), (*hock, 1.3), (hoof[0], hoof[1] - 1, 1.1)); p.poly('k', (hoof[0] - 2, 0), (hoof[0] - 1, -3), (hoof[0] + 2 + toe, -3), (hoof[0] + 3 + toe, 0))
def arm(p, c, *j):
    p.limb(c, (*j[0], 1.8), (*j[1], 1.4), (*j[2], 1.1))
def claw(p, c, x, y, dirs):
    p.disc(c, x, y, 1.7)
    for dx, dy in dirs: p.limb(c, (x, y, .8), (x + dx, y + dy, .5))
def head_down(p, y):
    p.poly(R, (-3, y - 6.5), (3, y - 6.5), (4, y - 5), (5, y - 2), (4, y + 1), (2, y + 4), (0, y + 8), (-2, y + 4), (-4, y + 1), (-5, y - 2), (-4, y - 5))
    p.poly(B, (-2, y + 3), (3, y + 3), (0, y + 9)); p.dot('s', (-3, y - 1), (-2, y), (2, y), (3, y - 1))
def head_right(p, x, y):
    p.poly(R, (x - 4, y - 5), (x - 3, y - 6.5), (x + 1, y - 6.5), (x + 3, y - 5), (x + 5, y - 2), (x + 7, y + 1), (x + 5, y + 3), (x - 2, y + 3), (x - 5, y - 1))
    p.poly(B, (x + 1, y + 2), (x + 5, y + 2), (x + 5, y + 9)); p.dot('s', (x + 3, y - 1), (x + 2, y - 1))
def down(lit=(0,) * 6):
    p = Pen(); p.limb(B, (2, -12, 1.2), (10, -8, 1), (14, -10, .9), (13, -15, .8), (16, -18, .5))
    for s in (-1, 1):
        goat(p, B, (s * 2, -13), (s * 6, -9), (s * 4, -5), (s * 6, 0), 0)
        arm(p, R, (s * 5, -21), (s * 11, -16), (s * 5, -11))
    p.poly(R, (-6, -23), (7, -23), (3, -12), (-2, -12)); p.poly(B, (-3, -14), (4, -14), (4, -11), (1, -7), (-3, -11))
    horns(p, 0, -28, lit); head_down(p, -25); return p.cell()
def right(lit=(0,) * 6):
    p = Pen(); p.limb(B, (-5, -13, 1.2), (-11, -9, 1), (-15, -11, .9), (-14, -16, .8), (-17, -19, .5))
    goat(p, D, (-1, -13), (6, -10), (3, -5), (6, 0)); goat(p, B, (-4, -13), (0, -9), (-6, -5), (-4, 0))
    p.limb(R, (1, -22, 2.8), (-2, -17, 2.3), (-3, -13, 2.3)); p.disc(B, -3, -13, 3)
    horns(p, 2, -29, lit, wide=.85); head_right(p, 3, -25)
    arm(p, R, (0, -21), (-6, -17), (-6, -12)); claw(p, R, -6, -11, [(-2, 1), (0, 2)]); return p.cell()
def flick(lit=(1, 0, 0, 0, 0, 0)):  # a long low lunge, the back of the claw whipped through
    p = Pen(); p.limb(B, (-9, -10, 1.3), (-16, -12, 1), (-21, -9, .9), (-26, -12, .5))
    goat(p, D, (-6, -10), (-9, -8), (-15, -6), (-17, 0)); goat(p, B, (-3, -10), (5, -9), (3, -4), (8, 0))
    arm(p, D, (1, -18), (-6, -18), (-10, -24)); claw(p, D, -10, -24, [(-2, -2), (1, -3)])
    p.limb(R, (6, -18, 2.8), (1, -14, 2.4), (-4, -11, 2.4)); p.disc(B, -4, -11, 3.2)
    horns(p, 8, -25, lit, .16, wide=.85); head_right(p, 10, -21)
    arm(p, R, (6, -17), (14, -11), (22, -15)); claw(p, R, 23, -15, [(4, -4), (5, -1), (4, 2), (1, 4)]); return p.cell()
def count(lit=(2,) * 6):  # reared up on the hooves, one bent arm before the face, the other behind him
    p = Pen(); p.limb(B, (-4, -15, 1.3), (-10, -8, 1), (-14, -4, .9), (-19, -6, .5))
    goat(p, D, (0, -15), (4, -11), (1, -6), (3, 0)); goat(p, B, (-3, -15), (-1, -10), (-5, -6), (-3, 0))
    p.limb(R, (-2, -25, 2.8), (-3, -20, 2.3), (-2, -15, 2.3)); p.disc(B, -2, -15, 3)
    horns(p, -1, -32, lit, -.05, wide=.85); head_right(p, 0, -28)
    arm(p, D, (-3, -24), (-9, -20), (-6, -15))
    arm(p, R, (1, -23), (9, -14), (17, -19)); claw(p, R, 17, -20, [(0, -4), (2, -3), (-3, -2)]); return p.cell()
def snap(lit=(2,) * 6):  # thrown forward and down out of it, the hand closed, every flame laid over
    p = Pen(); p.limb(B, (-6, -11, 1.3), (-12, -15, 1), (-15, -21, .9), (-13, -26, .5))
    goat(p, D, (-4, -11), (-7, -9), (-13, -6), (-14, 0)); goat(p, B, (-1, -11), (6, -9), (4, -4), (8, 0))
    arm(p, D, (2, -17), (-6, -14), (-12, -17)); claw(p, D, -12, -17, [(-3, -1), (-2, 2)])
    p.limb(R, (6, -18, 2.8), (1, -14, 2.4), (-2, -12, 2.4)); p.disc(B, -2, -11, 3.2)
    horns(p, 9, -25, lit, .3, 9, wide=.85); head_right(p, 11, -21)
    arm(p, R, (6, -17), (15, -9), (23, -12)); p.disc(R, 24, -12, 2.2); return p.cell()
def paid():  # struck in the ribs: the body a bow backward, the fire runs down the horns into the head
    p = Pen(); p.limb(B, (-1, -10, 1.3), (-8, -5, 1), (-13, -3, .9), (-18, -3, .5))
    goat(p, D, (3, -11), (9, -10), (5, -5), (10, 0)); goat(p, B, (0, -11), (5, -8), (0, -4), (2, 0))
    p.limb(R, (-6, -21, 2.8), (-1, -17, 2.4), (2, -12, 2.4)); p.disc(B, 1, -11, 3.2)
    horns(p, -10, -26, (0,) * 6, -.7, run=4, wide=.85); head_right(p, -9, -23)
    arm(p, R, (-3, -20), (5, -25), (11, -21)); claw(p, R, 12, -21, [(3, -2), (3, 1), (1, 3)])
    arm(p, R, (-7, -18), (-13, -12), (-19, -14)); claw(p, R, -19, -14, [(-3, -2), (-3, 1), (-1, 3)]); return p.cell()
POSE = {'down': down(), 'down6': down((1,) * 6), 'right': right(), 'flick': flick(), 'count': count(), 'snap': snap(), 'paid': paid()}
if __name__ == '__main__':
    W, HH = 460, 150; s = Scene(W, HH); s.frame(); f = lambda c, x, y, **k: s.put(c.flat(), x, y, **k)
    s.put(player('idle', 'down'), 14, 66); f(POSE['down'], 54, 66); f(POSE['right'], 112, 66); f(POSE['down6'], 172, 66)
    s.put(POSE['down'], 240, 66); s.put(POSE['right'], 298, 66); s.put(POSE['down6'], 358, 66); s.put(POSE['count'], 420, 66)
    f(POSE['flick'], 34, 140); s.put(player('hurt', 'left'), 67, 140); f(POSE['count'], 118, 140); f(POSE['snap'], 180, 140); f(POSE['paid'], 252, 140)
    s.put(POSE['flick'], 312, 140); s.put(POSE['snap'], 368, 140); s.put(POSE['paid'], 434, 140)
    s._close(); s.frames[0].save('silhouette.png'); s.frames[0].resize((W * 4, HH * 4), 0).save('silhouette_look.png')
