# draw.py: the beekeeper's whole frames from three sides, out of one rig; the stand facing right is the pick px for px, its bees live apart
# his left arm throws the swarm, the right one is grown into the comb; open: the hive torn out of his back, bare ribs in honey
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'picked'))
from base import *
import open6
from open6 import WAX, ZOM
LEG, SKIN, COMB = ('k', 'w', 'u'), ('n', 'g', 'y'), ('w', 'o', 's')
FACE = '''
..ggggyyg..
.ggggggggy.
gggggggggyg
gkkkggkkkgg
gkskggkkkkg
ggkkgkgkkgn
nrggkkggggn
nrrkkkkkkgn
.nkWkWkWkn.
.nkkkkkkkn.
..nWkWkWn..
...nnnnn...'''
NAPE = '''
..ggggyyg..
.gggggggyy.
ggggggggggy
gggngggnggg
gggggggggng
nggggggggnn
nngggggggnn
.nnggggnnn.
..nnnnnnn..'''
OPEN = '.s.s\nssss\nss..'                                               # the hand, fingers spread
def cells_(p, *pts, at=(0, 0)):
    for x, y in pts: p.part(ell(x + at[0], y + at[1], 1.4, 1.2), 'w')
def drip(p, *pts):                               # honey that hangs: a bright bead at the end
    for x, y, l in pts: p.dots('o', *[(x, y + i) for i in range(l)]); p.dots('s', (x, y + l), (x - 1, y + l)); p.dots('W', (x - 1, y + l - 1))
    return p
def boot(p, x, y=0): return p.art('wwwww\nwwwwww', x, y - 1)
# --- facing right: arm (elbow, hand), legs (knee, foot) front and back, body dx dy
SIDE = dict(walk1=dict(arm=((11, -18), (15, -21)), front=(6, 6), back=(-6, -6), d=(0, 0)), walk2=dict(arm=((11, -17), (15, -19)), front=(4, 2), back=(-3, -3), d=(0, -1)),
            wind=dict(arm=((14, -26), (9, -36)), front=(6, 7), back=(-8, -8), d=(-3, 1)), hit=dict(arm=((14, -20), (21, -23)), front=(9, 11), back=(-7, -11), d=(5, 2)),
            limp=dict(arm=((7, -16), (5, -9)), front=(5, 4), back=(-5, -7), d=(0, 0)))
def side(pose, open_):
    q = SIDE[pose]; dx, dy = q['d']; p = P(); m = lambda x, y, *r: (x + dx, y + dy, *r); (a, b), (c, d) = q['front'], q['back']; high = pose == 'wind'
    p.limb(LEG, m(3, -11, 3), (a, -6, 2.4), (b, -2, 2)); p.limb(LEG, m(-3, -11, 3.2), (c, -6, 2.6), (d, -2, 2)); boot(p, b - 2); boot(p, d - 3)
    def arm():
        (ex, ey), (hx, hy) = q['arm']; p.limb(SKIN, m(5, -23, 2.2), (ex + dx, ey + dy, 1.8), (hx + dx, hy + dy, 1.5))
        if pose == 'hit': p.art('y.y\nyyy\nyg.', hx + dx, hy + dy - 2)
    if pose not in ('wind', 'limp'): arm()
    p.shape(LEG, *[m(*k) for k in ((-6, -27), (5, -27), (7, -18), (5, -8), (-6, -8), (-8, -18))], d=2)
    if open_:                                    # only a rim of comb is left, his spine and ribs stand in the hollow
        p.solid(ell(*m(-7, -23), 6, 7.4) | ell(*m(-7, -15), 4.4, 4.4), *WAX, d=1); p.part(ell(*m(-7.4, -22), 4, 5.6) | ell(*m(-7, -15), 2.6, 3), 'k')
        for y in (-26, -23, -20, -17): p.dots('W', *[m(x, y) for x in (-10, -9, -8, -7)]); p.dots('s', m(-6, y + 1), m(-10, y + 1))
        drip(p, (-12 + dx, -17 + dy, 4), (-8 + dx, -11 + dy, 3), (-4 + dx, -13 + dy, 2))
    else:
        p.solid(ell(*m(-9, -24), 7, 7) | ell(*m(-8, -15), 5, 5) | ell(*m(-6, -32), 5, 5), *WAX, d=2)
        cells_(p, (-12, -26), (-8, -28), (-9, -23), (-13, -22), (-5, -24), (-10, -16), (-7, -13), (-7, -33), (-4, -30), (-6, -19), at=(dx, dy))
    tip = 1 if pose == 'hit' else -1 if high else 0
    p.art(ZOM, *m(-2 + tip, -37)); p.part(ell(*m(3 + tip, -33), 2, 2), 'k'); p.dots('s', m(3 + tip, -33)); p.solid(ell(*m(0 + tip, -37), 4, 2.6), *WAX)
    if pose == 'limp': arm()
    if high: arm(); p.art('yy\nyg', 8 + dx, -38 + dy)
    return p
# --- facing down and up: w the side of his good arm on the screen (down right, up left)
EVEN = dict(walk1=dict(arm=((14, -18), (12, -12)), legs=(6, 6), d=0), walk2=dict(arm=((14, -19), (13, -13)), legs=(3, 7), d=-1), wind=dict(arm=((16, -27), (10, -37)), legs=(7, 7), d=1), hit=dict(arm=((15, -17), (12, -8)), legs=(9, 6), d=3))
def even(pose, open_, up):
    q = EVEN[pose]; dy = q['d']; w = -1 if up else 1; p = P(); m = lambda x, y, *r: (x, y + dy, *r); hx = 1 if pose == 'hit' else 0
    def arm():
        (ex, ey), (ax, ay) = q['arm']
        if up and pose == 'hit': ex, ey, ax, ay = 15, -29, 14, -39
        p.limb(SKIN, m(w * 8, -24, 2.6), (w * ex, ey + dy, 2.1), (w * ax, ay + dy, 1.7))
        if pose == 'hit': p.art('y.y.y\nyyyyy\n.yyg.' if up else '.yyg.\nyyyyy\ny.y.y', w * ax - 2, ay + dy - (4 if up else 0))
        else: p.art('yy\nyg', w * ax - 1, ay + dy - (2 if pose == 'wind' else 0))
    def comb_front():                            # past both shoulders, fuller on the side where his right arm went into it
        p.solid(ell(*m(-10, -26), 6.4, 7.4) | ell(*m(-11, -17), 5, 6), *WAX, d=2); p.solid(ell(*m(9, -29), 5, 5.4), *WAX, d=2)
        cells_(p, (-13, -28), (-9, -30), (-13, -23), (-14, -17), (-10, -19), (-11, -14), (11, -31), (12, -27), at=(0, dy))
    def comb_back():
        p.solid(ell(*m(0, -24), 10.4, 8) | ell(*m(1, -14), 8, 6.4) | ell(*m(3, -31), 7.4, 5), *WAX, d=2)
        cells_(p, (-7, -25), (-3, -28), (2, -31), (7, -32), (1, -25), (6, -27), (-4, -21), (8, -22), (3, -20), (-3, -15), (1, -11), (5, -15), (-7, -20), at=(0, dy))
    if up and pose in ('hit', 'wind'): arm()
    if not up and not open_: comb_front()
    for g, x in zip((w, -w), q['legs']): p.limb(LEG, m(g * 3, -11, 3.2), (g * (x - .5), -6, 2.6), (g * x, -2, 2.1)); p.art('wwwww\nwwwwww' if g > 0 else '.wwwww\nwwwwww', g * x - 2 - (g < 0), -1)
    p.shape(LEG, *[m(*k) for k in ((-8, -27), (8, -27), (9, -19), (7, -8), (-7, -8), (-9, -19))], d=2)
    if not up:
        p.mark(tube(m(1, -25, .5), m(0, -10, .5)), 'k')
        if open_: p.solid(ell(*m(-10, -24), 3.4, 4.4), *WAX, d=1); p.part(ell(*m(-10, -24), 1.6, 2.4), 'k'); drip(p, (-11, -19 + dy, 4), (8, -26 + dy, 3))
        else: p.solid(ell(*m(-7, -22), 4, 4.6), *WAX, d=1); cells_(p, (-7, -23), (-6, -19), at=(0, dy)); drip(p, (-9, -12 + dy, 2))
    elif open_:                                  # the whole back stands open
        p.solid(ell(*m(0, -22), 9, 9), *WAX, d=1); p.part(ell(*m(0, -22), 6.8, 7.2), 'k'); p.dots('W', *[m(0, y) for y in range(-28, -15)]); p.dots('s', *[m(1, y) for y in range(-28, -15, 2)])
        for y in (-26, -23, -20, -17): p.dots('W', *[m(g * x, y) for g in (-1, 1) for x in (2, 3, 4)]); p.dots('s', m(-5, y + 1), m(5, y + 1))
        drip(p, (-6, -14 + dy, 4), (3, -13 + dy, 5), (7, -17 + dy, 3))
    if not (up and pose in ('hit', 'wind')) and not (not up and pose == 'wind'): arm()
    y = -37 + dy + (1 if pose == 'hit' and not up else 0); p.art(NAPE if up else FACE, -5 + hx, y); 
    if not up: p.part(ell(3.5 + hx, y + 4, 2.2, 2.2), 'k'); p.dots('s', (3 + hx, y + 4))
    p.solid(ell(-1 + hx, y - .6, 4.4, 2.6), *WAX)
    if up and not open_: comb_back()
    if not up and pose == 'wind': arm()
    return p
def fig(way, pose='walk1', open_=False): return side(pose, open_) if way == 'r' else even(pose, open_, way == 'u')
_hold = {}
def held(way, pose, open_=False):
    k = (way, pose, open_); _hold[k] = _hold.get(k) or Cell(ink(fig(*k).px)); return _hold[k]
def hive(way): return {p: v for p, v in held(way, 'walk1').px.items() if held(way, 'walk1', True).px.get(p) != v and p[1] < -9}      # the px that burst off
def load():
    F = {f'{n}_{w}': held(w, n) for w in 'dru' for n in EVEN}
    for w in 'dru': F[f'open_{w}'] = held(w, 'walk1', True)
    F['openhit_u'], F['dead'] = held('u', 'hit', True), held('r', 'limp', True)
    keep = open6.bees; open6.bees = lambda p, pts: p; pick = cell(open6.bee_b()).px; open6.bees = keep
    assert F['walk1_r'].px == pick, 'the stand is not the picked one'
    F['_count'] = (len(F), 0); return F
if __name__ == '__main__':
    F = load(); print(F['_count']); contact([(k, c) for k, c in F.items() if k != '_count'], '/home/can/Documents/rpg/agent/scratch/mobs/check/bee_sheet.png', 5, 240)
