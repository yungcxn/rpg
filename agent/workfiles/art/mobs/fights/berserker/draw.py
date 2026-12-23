# draw.py: the berserker's whole frames from three sides, out of one rig; the stand facing right is the pick px for px
# the axe arm turns round its shoulder; the claw, the low arm and the back axe arm are parts he takes off himself
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'picked'))
from base import *
import open5
from open5 import DEEP, FUR, axe
BONE = open5.BONE; ALL = ('claw', 'low', 'back')
HEAD = '''
..wrrrr...
.wrrrrrrr.
wrrkkrrrrr
wrrkkkrrkk
rrrksorrrr
wrrkkrkkkk
.wrrkWkWkW
..wkkkkkk.
..wrWkWkW.
...wrrrr..'''
FACE = '''
...wrrrrw...
..wrrrrrrw..
.wkrriirrkw.
.rkkkrrkkkr.
.rrkokkokrr.
.wrrkrrkrrw.
.wrrrkkrrrw.
..kWkWkWkW..
..kkkkkkkk..
..WkWkWkWk..
...wrrrrw...'''
NAPE = '''
...wrrrrw...
..wrrWsrrw..
.wrrrsrrrrw.
.wrrrWsrrrw.
.wwrrsrrrww.
.wwrrWsrrww.
..wwrsrrww..
...wwWsww...'''
STUMP = {'r': dict(claw=(7, -21), low=(-7, -20), back=(-10, -28)), 'd': dict(claw=(8, -20), low=(-8, -20), back=(-10, -28)), 'u': dict(claw=(8, -20), low=(-8, -20), back=(-10, -28))}
SHOULDER = {'r': (6, -28), 'd': (9, -28), 'u': (9, -28)}
def turn(q, o, a): a = math.radians(a); x, y = q[0] - o[0], q[1] - o[1]; return o[0] + x * math.cos(a) - y * math.sin(a), o[1] + x * math.sin(a) + y * math.cos(a)
def axe_arm(p, way, ang, dx=0, dy=0):           # elbow, hand and axe turned as one round the shoulder
    s = SHOULDER[way]; e, h, t = ((12, -26), (14, -32), -40) if way == 'r' else ((16, -25), (18, -32), -62); e, h = turn(e, s, ang), turn(h, s, ang); o = lambda q: (q[0] + dx, q[1] + dy)
    if ang == 0 and way == 'r': axe(p, *o(h), t, 17); return p.limb(DEEP, (*o(s), 2.8), (*o(e), 2.2), (*o(h), 1.8))
    axe(p, *o(h), t + ang, 17); return p.limb(DEEP, (*o(s), 3.2 if way != 'r' else 2.8), (*o(e), 2.4), (*o(h), 2))
def claws(p, x, y): return p.art('W.W\nW.W', x, y)
def stump(p, x, y): return p.solid(ell(x, y, 2.8, 2.8), 'w', 'r', 'r', d=1).dots('W', (x, y), (x - 1, y), (x, y - 1))
LEGS = dict(walk1=((8, -8, 5), (-8, -8, -8)), walk2=((6, -8, 1), (-6, -8, -3)), wind=((7, -8, 5), (-9, -8, -11)), hit=((12, -8, 12), (-7, -7, -12)))
SHIFT = dict(walk1=(0, 0), walk2=(0, -1), wind=(-2, 0), hit=(4, 3))
def side(pose, have, ang):
    dx, dy = SHIFT[pose]; p = P(); m = lambda x, y, *r: (x + dx, y + dy, *r); (a, b, c), (d, e, f) = LEGS[pose]; over = abs(ang) > 45
    p.limb(DEEP, m(3, -13, 2.8), (a, b, 2), (c, -1, 1.6)); p.limb(DEEP, m(-3, -13, 3), (d, e, 2.2), (f, -1, 1.6)); p.art('kWkW', c - 1, 0); p.art('kWkW', f - 2, 0)
    if not over: axe_arm(p, 'r', ang, dx, dy)
    if 'claw' in have: p.limb(DEEP, m(5, -21, 2.2), m(13, -17, 1.8), m(18, -20, 1.5)); claws(p, *m(18, -22))
    p.solid(ell(*m(0, -18), 6.4, 7) | ell(*m(0, -27), 10, 6), *DEEP, d=2); [p.mark(tube(m(x, y, .5), m(x + 6, y + 2, .5)), 'W') for x, y in ((-4, -24), (-4, -20), (-3, -16))]; p.shape(FUR, *[m(*q) for q in ((-6, -14), (7, -14), (6, -6), (2, -9), (-2, -5), (-7, -8))])
    p.solid(tube(m(2, -37, 2), m(-5, -42, 1.5), m(-5, -48, .6)), *BONE); p.art(HEAD, *m(1, -39)); p.solid(tube(m(9, -38, 1.8), m(14, -42, 1.4), m(13, -47, .6)), *BONE)
    if 'low' in have: p.limb(DEEP, m(-5, -20, 2.4), m(-10, -13, 2), m(-4, -9, 1.6)); claws(p, *m(-3, -9))
    if 'back' in have: p.limb(DEEP, m(-7, -28, 3.6), m(-14, -25, 2.8), m(-16, -32, 2.2)); axe(p, *m(-16, -33), -112, 17)
    for n in ALL: stump(p, *m(*STUMP['r'][n])) if n not in have else None
    if over: axe_arm(p, 'r', ang, dx, dy)
    return p
def even(pose, have, ang, up):                  # down and up: the axe he swings on the right of the screen
    dy = dict(walk1=0, walk2=-1, wind=0, hit=3)[pose]; p = P(); m = lambda x, y, *r: (x, y + dy, *r); over = abs(ang) > 45; f = dict(walk1=(6, 6), walk2=(3, 7), wind=(8, 8), hit=(10, 7))[pose]
    for w, x in zip((1, -1), f): p.limb(DEEP, m(w * 4, -13, 3), (w * (x + 2), -8, 2.4), (w * x, -1, 1.8)); p.art('WkWkW', w * x - 2, 0)
    def upper():
        if 'back' in have: axe(p, *m(-18, -33), -118, 17); p.limb(DEEP, m(-9, -28, 3.2), m(-16, -25, 2.6), m(-18, -32, 2.2))
        if not over or up: axe_arm(p, 'u' if up else 'd', ang, 0, dy)
    def lower():
        if 'claw' in have: p.limb(DEEP, m(7, -21, 2.4), m(14, -17, 2), m(10, -11, 1.6)); claws(p, *m(8, -11))
        if 'low' in have: p.limb(DEEP, m(-7, -21, 2.4), m(-14, -17, 2), m(-10, -11, 1.6)); claws(p, *m(-11, -11))
    upper()
    if up: lower()
    p.solid(ell(*m(0, -18), 7.4, 7) | ell(*m(0, -27), 11, 6), *DEEP, d=2)
    if up: p.dots('W', *[m(0, y) for y in range(-31, -14, 2)]); p.dots('s', *[m(0, y) for y in range(-30, -14, 2)], *[m(1, y) for y in range(-31, -14, 2)]); [p.mark(tube(m(w * 3, y, .5), m(w * 8, y + 2, .5)), 'w') for w in (-1, 1) for y in (-27, -23, -19)]
    else: [p.mark(tube(m(w * 2, y, .5), m(w * 7, y - 1 + i, .5)), 'W') for w in (-1, 1) for i, y in enumerate((-24, -20, -17))]; p.mark(tube(m(0, -25, .5), m(0, -15, .5)), 'w')
    p.shape(FUR, *[m(*q) for q in ((-8, -14), (8, -14), (8, -7), (4, -9), (1, -5), (-3, -8), (-8, -6))])
    if not up: lower()
    [p.solid(tube(m(w * 5, -38, 2), m(w * 11, -42, 1.6), m(w * 11, -49, .6)), *BONE) for w in (-1, 1)]; p.art(NAPE if up else FACE, *m(-6, -41 if up else -40))
    for n in ALL: stump(p, *m(*STUMP['d'][n])) if n not in have else None
    if over and not up: axe_arm(p, 'd', ang, 0, dy)
    return p
def fig(way, pose='walk1', have=ALL, ang=0): return side(pose, have, ang) if way == 'r' else even(pose, have, ang, way == 'u')
_hold = {}
def held(way, pose, have, ang):                 # cells kept, one per state
    k = (way, pose, tuple(sorted(have)), round(ang)); _hold[k] = _hold.get(k) or Cell(ink(fig(way, pose, have, round(ang)).px)); return _hold[k]
def part(way, n):                               # one arm alone: what flies when he hacks it off
    whole, less = fig(way, 'walk1', (n,)).px, fig(way, 'walk1', ()).px; q = P(); w = -1 if n != 'claw' else 1
    if n == 'back': q.limb(DEEP, (-7, -28, 3.4), (-14, -25, 2.8), (-16, -32, 2.2)); axe(q, -16, -33, -112, 17)
    elif way == 'r': q.limb(DEEP, *(((5, -21, 2.2), (13, -17, 1.8), (18, -20, 1.5)) if n == 'claw' else ((-5, -20, 2.4), (-10, -13, 2), (-4, -9, 1.6)))); claws(q, *((18, -22) if n == 'claw' else (-3, -9)))
    else: q.limb(DEEP, (w * 7, -21, 2.4), (w * 14, -17, 2), (w * 10, -11, 1.6)); claws(q, w * 10 - (2 if w > 0 else 1), -11)
    return Cell(ink(q.px))
def load():
    F = {f'{n}_{w}': held(w, n, ALL, a) for w in 'dru' for n, a in (('walk1', 0), ('walk2', 0), ('wind', -34), ('hit', 74))}
    for w in 'dru':
        F[f'hack1_{w}'] = held(w, 'hit', ('low', 'back'), 74); F[f'hack2_{w}'] = held(w, 'hit', ('back',), 128); F[f'hack3_{w}'] = held(w, 'wind', (), -98); F[f'one_{w}'] = held(w, 'walk1', (), 0)
    assert F['walk1_r'].px == cell(open5.ber_b()).px, 'the stand is not the picked one'
    F['_count'] = (len(F), 9); return F
if __name__ == '__main__':
    F = load(); print(F['_count']); contact([(k, c) for k, c in F.items() if k != '_count'], '/home/can/Documents/rpg/agent/scratch/mobs/check/ber3.png', 4, 330)
