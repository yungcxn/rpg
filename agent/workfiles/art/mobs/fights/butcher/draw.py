# draw.py: the butcher's whole frames from three sides, out of one rig; the stand from the side is the pick px for px
# cleaver in the right hand, hook in the left; to haul he needs both, so the cleaver goes into the meat of his own shoulder
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'picked'))
from base import *
import open5
from open5 import FLESH, DEEP, BONE, cleaver, hook
HIDE = ('w', 'u', 's')
SKULL = '''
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
......ussss...'''
LOW = '''
.....ssssss....
...ssWWWWWWs...
..sWWWWWWWWWs..
.usWWWWkkkWWWs.
.usWWWWkrkWWWW.
.ussWWWkkkWWWs.
..usssWWWWWWs..
..uuksWWWWWs...
...ukWsWWWs....
...kWkssWks....
...ukksWkks....
....kWkssss....
.....usssu.....'''
FRONT = '''
..sWWWWWWWs..
.sWWWWWWWWWs.
.WWWWWWWWWWs.
kkkWWWWWWWkkk
krkWWWWWWskrk
kkkWWWWWWskkk
.ssWWWWWWsss.
..usWWWWssu..
...sWWWWss...
...sWWWWss...
..sWWWWWWss..
..skkWWWkks..
..uskWWWksu..
...usWWWsu...
...kWkWkWk...
....usssu....'''
FOREHEAD = '''
..ssWWWWWss..
.sWWWWWWWWWs.
sWWWWWWWWWWWs
WWWWWWWWWWWWs
WWWWWWWWWWWss
sWWWWWWWWWWss
kkkWWWWWWskkk
krkWWWWWsskrk
.kksWWWWsskk.
...sWWWWss...
...skWWsks...
....ksssk....'''
BACK = '''
...sWWWWss...
..WWWWWWWss..
.WWWWWWWWWss.
.WWWWWWWWsss.
.sWWWWWWssss.
.ssWWWWsssss.
.usssssssssu.
..uusssssuu..
...uuukuuu...
.....kkk.....'''
FIST = '''
.iii.
iiirr
rrkrr
irrrk
.rkr.'''
def fist(p, x, y): return p.art(FIST, round(x) - 2, round(y) - 2)
def horns(p, x, y, l, r):                       # l, r: three points from the root to the tip
    for h in (l, r): p.solid(tube(*[(a + x, b + y, w) for (a, b), w in zip(h, (1.8, 1.6, .6))]), *BONE)
def links(p, *pts):                             # a slack piece of the chain between his hands
    px = {}
    for a, b in zip(pts, pts[1:]):
        n = max(1, round(math.hypot(b[0] - a[0], b[1] - a[1]) / 1.0))
        for i in range(n + 1): q = (round(a[0] + (b[0] - a[0]) * i / n), round(a[1] + (b[1] - a[1]) * i / n)); px[q] = 'yWb'[len(px) % 3]
    for q in near(px):
        if q in p.px: p.px[q] = 'k'
    p.px.update(px)
def slit(p, x, y, h, w=3):                      # the belly gapes at the seam: ribs, and the red behind them
    p.part(ell(x, y, w, h), 'w'); p.mark(ell(x + .4, y + .4, w - 1, h - 1.2), 'k')
    for j in range(-int(h) + 3, int(h) - 1, 3): p.dots('W', *[(x + i, y + j) for i in range(-int(w) + 1, int(w) - 1)])
    p.dots('r', (x, y - 1), (x, y + 2), (x + 1, y + 2)); [p.dots('e', (x - w - .5, y + j)) for j in range(-3, 4)]
def seam(p, *pts):
    p.mark(tube(*[(*q, .6) for q in pts]), 'w'); a, b = pts[0], pts[-1]
    for i, y in enumerate(range(int(a[1]) + 3, int(b[1]) - 1, 3)):
        x = min(pts, key=lambda q: abs(q[1] - y))[0]; p.dots('k', (x - 1 + i % 2, y), (x, y), (x + 1, y))
def buried(p, x, y, t, line):                   # the cleaver in his back: what is under the line is in the meat, and it runs down
    q = cleaver(P(), x, y, t); px = {c: v for c, v in q.px.items() if c[1] < line}; low = [c for c in px if c[1] == line - 1]
    for c in near(px):
        if c in p.px: p.px[c] = 'k'
    p.px.update(px); [p.dots('w', (c[0], line)) for c in low]; a = min(c[0] for c in low); p.dots('r', (a + 1, line + 1), (a + 1, line + 2), (a + 4, line + 1), (a + 4, line + 2), (a + 4, line + 3), (a + 6, line + 1))
# from the side: d the trunk, h the head, near far (hip knee foot), hook and hand the two arms, cl the cleaver (x y turn) or None: in his back
REST = dict(d=(0, 0), h=(0, 0), near=((-5, -10), (-8, -5), (-7, -1)), far=((4, -10), (7, -5), (5, -1)), left=((6, -25), (13, -21), (17, -24)), right=((-7, -26), (-11, -17), (-4, -11)), cl=(-2, -11, 20), hook=(16, -23))
SIDE = dict(walk1=REST, walk2=dict(REST, d=(0, -1), h=(0, -1), near=((-4, -11), (-3, -5), (0, -1)), far=((3, -11), (1, -6), (-4, -3)), left=((6, -26), (13, -23), (17, -26)), right=((-7, -27), (-10, -18), (-2, -13)), cl=(0, -13, 14), hook=(16, -25)),
            wind=dict(d=(-2, 0), h=(-3, 0), near=((-6, -10), (-10, -5), (-10, -1)), far=((4, -10), (9, -6), (9, -1)), left=((5, -26), (14, -29), (18, -38)), right=((-9, -26), (-15, -18), (-12, -10)), cl=(-10, -10, 34)),
            throw=dict(d=(4, 1), h=(6, 2), near=((-3, -10), (-8, -6), (-12, -1)), far=((6, -10), (12, -6), (12, -1)), left=((9, -24), (17, -24), (25, -23)), right=((-3, -25), (-11, -20), (-15, -13)), cl=(-14, -11, 118)),
            pull1=dict(d=(-3, 1), h=(-3, 2), near=((-6, -9), (-9, -5), (-8, -1)), far=((3, -9), (10, -6), (12, -1)), left=((4, -24), (12, -18), (8, -13)), right=((-8, -25), (4, -19), (18, -21)), stuck=(-17, -40, 52)),
            pull2=dict(d=(-6, 2), h=(-7, 3), near=((-8, -8), (-12, -5), (-9, -1)), far=((0, -8), (9, -6), (13, -1)), left=((1, -23), (10, -20), (17, -21)), right=((-11, -24), (-14, -14), (-3, -13)), stuck=(-20, -38, 48)),
            rear=dict(d=(-3, -1), h=(-5, -4), near=((-6, -11), (-10, -6), (-9, -1)), far=((3, -11), (8, -6), (7, -1)), left=((5, -27), (14, -32), (19, -40)), right=((-10, -27), (-19, -29), (-22, -39)), stuck=(-17, -43, 50)),
            gore=dict(d=(5, 3), h=(0, 0), near=((-2, -9), (-8, -6), (-13, -1)), far=((8, -9), (14, -6), (14, -1)), left=((7, -20), (0, -13), (-6, -8)), right=((-3, -23), (-13, -22), (-20, -16)), stuck=(-9, -39, 58)))
def side(pose):
    q = SIDE[pose]; dx, dy = q['d']; hx, hy = q['h']; p = P(); m = lambda x, y, *r: (x + dx, y + dy, *r); low = pose == 'gore'
    for name, r in (('far', 3.4), ('near', 3.8)): a, b, c = q[name]; p.limb(DEEP, (*a, r), (*b, 2.4 if name == 'far' else 2.6), (*c, 2))
    for name in ('far', 'near'): c = q[name][2]; p.art('kkk', c[0] - 1, c[1] + 1)
    s, e, h = q['left']; back = pose not in ('pull1',)
    if 'stuck' in q: cleaver(p, *q['stuck'])
    if back: p.limb(DEEP, (*s, 3), (*e, 2.4), (*h, 2))
    if 'hook' in q: hook(p, *q['hook'])
    elif pose != 'pull1': fist(p, *h)
    p.solid(ell(*m(0, -18), 12, 11) | ell(*m(-1, -26), 10, 7), *FLESH, d=3)
    if pose == 'rear': p.shape(HIDE, *[m(*v) for v in ((5, -26), (10, -25), (14, -16), (15, -5), (11, -9), (9, -5), (7, -13))], d=2); p.mark(poly(*[m(*v) for v in ((9, -18), (12, -17), (13, -9), (10, -11))]), 'r'); slit(p, *m(2, -17), 8, 3.6)
    else: p.shape(HIDE, *[m(*v) for v in ((2, -26), (10, -25), (13, -15), (10, -4), (6, -7), (3, -4), (1, -12))], d=2); p.mark(poly(*[m(*v) for v in ((6, -18), (10, -17), (9, -9), (6, -11))]), 'r')
    p.mark(tube(*[m(*v, .6) for v in ((-4, -30), (-6, -20), (-4, -9))]), 'w'); [p.dots('k', *[m(*v) for v in ((-7 + (i % 2), y), (-6, y), (-5, y))]) for i, y in enumerate(range(-27, -10, 3))]
    if low: horns(p, 0, 0, ((16, -30), (25, -33), (33, -29)), ((17, -24), (27, -24), (34, -18))); p.art(LOW, 7, -32)
    else: horns(p, hx, hy, ((3, -36), (-2, -39), (-4, -45)), ((7, -36), (12, -40), (12, -46))); p.art(SKULL, hx, -38 + hy)
    if not back: p.limb(DEEP, (*s, 3), (*e, 2.4), (*h, 2))
    s, e, w = q['right']
    if pose == 'pull1': links(p, h, (13, -13), w); fist(p, *h)
    if pose == 'pull2': links(p, w, (6, -11), q['left'][2])
    p.limb(FLESH, (*s, 3.8), (*e, 3), (*w, 2.4)); return cleaver(p, *q['cl']) if 'cl' in q else fist(p, *w)
# facing down he has the cleaver on the left of the view, facing up on the right; right: the arm of the cleaver, given for the view from the front
EVEN = dict(walk1=dict(d=0, h=0, legs=(0, 0), right=((-9, -27), (-15, -20), (-15, -12)), left=((9, -27), (15, -21), (16, -14)), cl=(-15, -10, 78), hook=1),
            walk2=dict(d=-1, h=-1, legs=(0, 2), right=((-9, -28), (-15, -21), (-14, -13)), left=((9, -28), (15, -21), (17, -15)), cl=(-14, -11, 70), hook=1),
            wind=dict(d=0, h=0, legs=(0, 0), right=((-9, -27), (-16, -21), (-17, -13)), left=((9, -28), (17, -33), (15, -42)), cl=(-17, -11, 100)),
            throw=dict(d=2, h=3, legs=(0, 0), right=((-9, -26), (-17, -23), (-19, -15)), left=((9, -25), (15, -19), (9, -11)), cl=(-19, -13, 112)),
            pull1=dict(d=1, h=2, legs=(1, 0), right=((-9, -26), (-14, -17), (-2, -8)), left=((9, -26), (16, -20), (8, -20))),
            pull2=dict(d=1, h=1, legs=(0, 1), right=((-9, -26), (-16, -21), (-7, -20)), left=((9, -26), (14, -16), (4, -8))),
            rear=dict(d=-1, h=-4, legs=(0, 0), right=((-9, -28), (-18, -30), (-21, -40)), left=((9, -28), (18, -31), (20, -41))),
            gore=dict(d=4, h=0, legs=(0, 0), right=((-9, -24), (-18, -28), (-25, -23)), left=((9, -24), (18, -28), (25, -23))))
def even(pose, up):
    q = EVEN[pose]; p = P(); w = -1 if up else 1; dy = q['d']; hy = q['h']; m = lambda v, *r: (v[0] * w, v[1], *r); body = lambda x, y, *r: (x * w, y + dy, *r)
    for g, l in ((-1, q['legs'][0]), (1, q['legs'][1])): p.limb(DEEP, (g * 5, -10, 3.8), (g * 7, -5 - l, 2.6), (g * 7, -1 - l, 2.2)); p.art('kkkk', g * 7 - 2 + (g < 0), -l)
    right, left = q['right'], q['left']; s = (lambda v: (abs(v[0]) * (1 if v[0] * w > 0 else -1), v[1])) 
    def arm(pts, tones, r=3.6): a, b, c = [m(v) for v in pts]; p.limb(tones, (*a, r), (*b, 2.8), (*c, 2.3)); return c
    ahead = pose in ('throw', 'pull1', 'pull2')                       # the arms reach before him: over him from the front, behind him from the back
    def r_():
        c = arm(right, FLESH)
        cleaver(p, q['cl'][0] * w, q['cl'][1], q['cl'][2] if not up else 180 - q['cl'][2]) if 'cl' in q else fist(p, *c)
    def l_():
        c = arm(left, DEEP, 3.4)
        if 'hook' in q: hook(p, c[0] - (1 if not up else 2), c[1] + 1, w)
        else: fist(p, *c)
    if up and ahead:                                                     # reaching away from the eye: the hands come out above the shoulders
        far = dict(throw=(((9, -26), (15, -32), (12, -40)), None), pull1=(((9, -26), (18, -22), (10, -26)), ((-9, -26), (-16, -30), (-11, -37))), pull2=(((9, -26), (16, -30), (12, -37)), ((-9, -26), (-19, -21), (-11, -26))))[pose]
        c = arm(far[0], DEEP, 3.4); fist(p, *c)
        if far[1]: fist(p, *arm(far[1], FLESH))
        else: r_()
    if up and not ahead and pose != 'walk1' and pose != 'walk2': l_(); r_()
    if up and pose == 'gore': horns(p, 0, 0, ((-5, -32), (-11, -36), (-10, -43)), ((5, -32), (11, -36), (10, -43)))
    if not up and 'cl' not in q: cleaver(p, -13, -41 + dy, 60)
    p.solid(ell(0, -18 + dy, 12, 11) | ell(0, -26 + dy, 11, 7), *FLESH, d=3)
    if up:
        p.mark(tube((0, -31 + dy, .8), (1, -20 + dy, .8), (0, -10 + dy, .8)), 'r'); [p.dots('e', (0, y + dy), (1, y + dy)) for y in range(-29, -9, 4)]
        for g in (-1, 1): p.mark(tube((g * 4, -26 + dy, .6), (g * 8, -22 + dy, .6)), 'r'); p.mark(tube((g * 4, -21 + dy, .6), (g * 8, -17 + dy, .6)), 'r'); p.mark(tube((g * 5, -34 + dy, .7), (g * 3, -28 + dy, .7)), 'u')
        p.part({(x, y + dy) for x in range(-12, 13) for y in (-13, -12)} & set(p.px), 'u', edge=False); p.dots('s', *[(x, -13 + dy) for x in range(-11, 6)])
        p.art('ss.ss\nsusus\n.sss.\n.u.u.\ns..u.\n...s.', -2, -14 + dy)
    else:
        if pose == 'rear': p.shape(HIDE, *[(x, y + dy) for x, y in ((3, -27), (10, -26), (14, -15), (14, -4), (10, -8), (7, -4), (5, -13))], d=2); p.mark(poly((8, -18 + dy), (11, -17 + dy), (12, -9 + dy), (9, -10 + dy)), 'r'); slit(p, -2, -17 + dy, 8, 4)
        else:
            p.shape(HIDE, *[(x, y + dy) for x, y in ((-2, -27), (9, -26), (12, -15), (10, -3), (6, -6), (3, -3), (0, -6), (-2, -12))], d=2); p.mark(poly((3, -19 + dy), (8, -18 + dy), (8, -9 + dy), (4, -11 + dy)), 'r')
            p.mark(tube((-5, -30 + dy, .6), (-6, -20 + dy, .6), (-5, -9 + dy, .6)), 'w'); [p.dots('k', (-7 + i % 2, y + dy), (-6, y + dy), (-5, y + dy)) for i, y in enumerate(range(-27, -10, 3))]
    HL, HR = ((-4, 1), (-10, -2), (-13, -9)), ((4, 1), (10, -3), (12, -10))
    if up:
        if pose != 'gore': horns(p, 0, -37 + hy, HL, HR); p.art(BACK, -6, -39 + hy)
        if 'cl' not in q: buried(p, 19, -38 + dy, 140, -28 + dy)
        if pose in ('walk1', 'walk2'): l_(); r_()
        return p
    if pose in ('rear', 'wind'): l_()
    if pose == 'rear': r_()
    if pose == 'gore': r_(); l_(); horns(p, 0, 0, ((-6, -28), (-14, -25), (-11, -12)), ((6, -28), (14, -25), (11, -12))); p.art(FOREHEAD, -6, -32); return p
    horns(p, 0, -37 + hy, HL, HR); p.art(FRONT, -6, -39 + hy)
    if pose == 'wind': r_()
    elif pose == 'pull1': l_(); links(p, m(left[2]), (10, -13), (4, -9), m(right[2])); r_()
    elif pose == 'pull2': r_(); links(p, m(right[2]), (-8, -12), (-2, -9), m(left[2])); l_()
    elif pose != 'rear': r_(); l_()
    return p
POSES = ('walk1', 'walk2', 'wind', 'throw', 'pull1', 'pull2', 'rear', 'gore')
def fig(way, pose): return side(pose) if way == 'r' else even(pose, way == 'u')
# where the chain leaves the hand, per facing and pose
HAND = dict(r=dict(wind=(18, -40), throw=(27, -23), pull1=(20, -21), pull2=(19, -21), rear=(19, -42), gore=(-6, -8)),
            d=dict(wind=(15, -44), throw=(9, -9), pull1=(-2, -6), pull2=(4, -6), rear=(20, -43), gore=(25, -21)),
            u=dict(wind=(-15, -44), throw=(-12, -42), pull1=(11, -39), pull2=(-12, -39), rear=(-20, -43), gore=(-25, -21)))
def load():
    F = {f'{n}_{w}': Cell(ink(fig(w, n).px)) for w in 'dru' for n in POSES}
    assert F['walk1_r'].px == ink(open5.but_b().px), 'the stand from the side is not the pick'
    F['fx_hook'] = Cell(ink({(0, 0): 'W', (1, 0): 'W', (2, 0): 'y', (-1, 1): 'W', (-1, 2): 'W', (0, 3): 'W', (1, 3): 'y', (1, 2): 'W'}))
    F['_count'] = (24, 1); return F
if __name__ == '__main__':
    F = load(); contact([(k, c) for k, c in F.items() if k != '_count'], '/home/can/Documents/rpg/agent/scratch/mobs/check/butcher_sheet.png', 7, 270)
