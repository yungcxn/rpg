# draw.py: the lumberjack's whole frames from three sides, out of one rig; the stand facing right is the pick px for px
# a forest machine: cab with one work lamp, chimney on its back, the saw in its right hand (left on the view when it faces
# down, right when it faces up). the trees are drawn turned, not rotated, so that the light stays where it is
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'picked'))
from base import *
import open4
from open4 import IRON, RED, GOLD, STEEL, saw
PUFF = ('n', 'p', 'i')
def turned(at, deg, dx=0, dy=0):                # points of the upright body, tipped round the hips
    a = math.radians(deg); u, v = math.cos(a), math.sin(a)
    return lambda x, y, *r: (at[0] + (x - at[0]) * u - (y - at[1]) * v + dx, at[1] + (x - at[0]) * v + (y - at[1]) * u + dy, *r)
def leg(p, hip, knee, foot, lift=0, way=1, turn=0):   # the foot's sole at y 0 - lift; way 0: seen from before or behind
    f, y = foot, -lift; p.limb(IRON, (*hip, 3), (*knee, 2.4), (f, y - 3, 2)); p.solid(ell(*knee, 3, 3), *RED)
    p.shape(IRON, (-3, -7), (2, -7), (3, -2), (-3, -2), at=(f, y), turn=turn)
    return p.shape(IRON, (-4, -3), (3, -3), (6, 1), (-4, 1), at=(f, y), turn=turn) if way else p.shape(IRON, (-4, -3), (4, -3), (5, 1), (-5, 1), at=(f, y))
def puffs(p, *at):
    for x, y, a, b in at: p.solid(ell(x, y, a, b), *PUFF, d=1)
    return p
SMOKE = ((-11, -45, 3.4, 2.6), (-16, -48, 2.6, 2))
# --- from the side
SIDE = dict(
    walk2=dict(d=(0, -1), far=((4, -10), 1, 0), near=((-1, -10), 3, 2), arm=((-3, -16), (6, -13)), farm=((12, -19), (14, -14)), saw=(9, -13, 5, 27), puff=((-12, -46, 3.4, 2.6), (-18, -48, 2.2, 1.8))),
    run1=dict(d=(2, 0), tilt=13, far=((9, -9), 13, 1), near=((-9, -10), -15, 3), turn=(0, 28), arm=((2, -18), (12, -16)), farm=((15, -20), (19, -17)), saw=(15, -16, 0, 27), puff=((-8, -46, 3.4, 2.4), (-15, -47, 3, 2), (-21, -45, 2, 1.4))),
    run2=dict(d=(2, -2), tilt=13, far=((-4, -11), -10, 5), near=((7, -11), 6, 1), turn=(30, 0), arm=((2, -20), (12, -18)), farm=((15, -22), (19, -19)), saw=(15, -18, 0, 27), puff=((-9, -48, 3, 2.2), (-15, -48, 3.2, 2.2), (-22, -47, 2.2, 1.6))),
    wind=dict(d=(-3, 0), tilt=-9, far=((9, -9), 10, 0), near=((-9, -9), -11, 0), arm=((-15, -29), (-20, -21)), farm=((10, -21), (12, -15)), saw=(9, -17, -34, 26), cord=True, back=True, puff=((-17, -45, 4, 3.4), (-14, -49, 3.4, 2.6))),
    saw=dict(d=(3, 1), tilt=11, far=((9, -8), 11, 0), near=((-8, -9), -13, 0), arm=((3, -14), (13, -12)), farm=((16, -18), (19, -13)), saw=(15, -12, 0, 27), puff=((-6, -46, 4, 3), (-13, -49, 3.4, 2.6))),
    stuck=dict(d=(-7, 2), tilt=-17, far=((9, -8), 14, 0), near=((-6, -8), -3, 0), arm=((2, -20), (10, -13)), farm=((8, -20), (17, -13)), saw=(15, -12, 0, 27), puff=((-22, -42, 2.4, 1.8),)),
    trip=dict(d=(2, 7), tilt=58, far=((-8, -9), -17, 9), near=((-10, -4), -20, 2), turn=(70, 60), arm=((12, -5), (18, -7)), farm=((18, -14), (22, -9)), saw=(22, -8, 26, 25), puff=()),
    bare=dict(d=(-1, 0), tilt=-4, far=((9, -9), 8, 0), near=((-8, -9), -9, 0), arm=((-9, -17), None), farm=((12, -18), (13, -11)), puff=((-12, -45, 2.6, 2),)),
    fear=dict(d=(-4, 1), tilt=-15, far=((9, -10), 12, 4), near=((-7, -8), -10, 0), arm=((-13, -21), None), farm=((13, -31), (15, -39)), wide=True, puff=()))
def claw(p, x, y, up=False): return p.art('bnb\nb.b' if not up else 'b.b\nbnb', round(x) - 1, round(y) - 1)
def cab(p, m, wide=False, puff=()):             # the trunk with all that is fixed to it
    p.shape(GOLD, *[m(*q) for q in ((-10, -32), (6, -34), (10, -27), (9, -15), (-9, -14), (-12, -22))], d=2)
    p.shape(IRON, *[m(*q) for q in ((2, -31), (6, -32), (9, -26), (8, -22), (2, -22))]); x, y = m(5, -28); x, y = round(x), round(y)
    p.art('sW\nss' if not wide else 'WWs\nWWs\nsss', x, y - wide)
    line = {(x, -17 - (x // 3) % 2) for x in range(-9, 9)} | {(x, -18) for x in range(-9, 9, 3)}; p.mark({tuple(round(v) for v in m(*q)) for q in line}, 'k')
    p.shape(IRON, *[m(*q) for q in ((-11, -42), (-7, -42), (-7, -31), (-11, -30))]); return p.mark(poly(*[m(*q) for q in ((-9, -28), (-5, -29), (-6, -24), (-9, -23))]), 'u')
def side(pose):
    q = SIDE[pose]; m = turned((0, -14), q.get('tilt', 0), *q['d']); p = P(); t = q.get('turn', (0, 0)); hip = lambda x: (x + q['d'][0], -14 + q['d'][1])
    leg(p, hip(4), *q['far'], turn=t[0]); leg(p, hip(-4), *q['near'], turn=t[1])
    fa = q['farm']; p.limb(IRON, m(6, -23, 3), (*fa[0], 2.4), (*fa[1], 2.4))
    if 'saw' not in q and pose == 'fear': claw(p, *fa[1], True)
    elif 'saw' not in q: claw(p, *fa[1])
    if q.get('back'): saw(p, *q['saw'])
    cab(p, m, q.get('wide', False)); puffs(p, *q['puff']); s, (e, h) = m(-4, -25, 3.4), q['arm']
    if h is None:                               # the arm ends where the saw was torn out
        p.limb(IRON, s, (*e, 2.6)); x, y = map(round, e); return p.dots('o', (x, y + 1), (x + 1, y + 1)).dots('s', (x, y + 2)).dots('r', (x - 1, y + 2), (x + 1, y + 3))
    p.limb(IRON, s, (*e, 2.8), (*h, 2.6))
    if q.get('cord'): p.dots('W', *[(h[0] + 2 + i, h[1] + 1 + round(i * .12)) for i in range(0, 22)]); p.art('nbb\nkkk', round(h[0]) - 1, round(h[1]) - 1)
    return p if q.get('back') else saw(p, *q['saw'])
# --- from before and behind: the saw toward the eye or away, so its blade is shorter
FRONT = '''
...kkkkkkkk...
..knbbbbbbnk..
.knnnnnnnnnnk.
.knnnkkkknnnk.
.knnkssWWknnk.
.knnkssWWknnk.
.knnkossskknk.
.knnnkkkknnnk.
.knnnnnnnnnnk.
..kkkkkkkkkk..'''
EVEN = dict(                                    # legs: (knee x, y, foot x, lift) right leg, left leg; arm: elbow, hand, saw turn, length
    walk1=dict(a=(8, -9, 8, 0), b=(8, -9, 8, 0), arm=((-16, -20), (-15, -14), 19), up=((16, -20), (15, -14), 19), free=((16, -18), (15, -11))),
    walk2=dict(dy=-1, a=(8, -11, 7, 3), b=(8, -9, 8, 0), arm=((-16, -21), (-15, -15), 19), up=((16, -21), (15, -15), 19), free=((16, -18), (16, -12))),
    run1=dict(dy=1, dx=-1, a=(9, -13, 8, 6), b=(8, -8, 9, 0), arm=((-17, -22), (-16, -17), 18), up=((17, -23), (16, -18), 20), free=((18, -23), (15, -29))),
    run2=dict(dy=0, dx=1, a=(8, -8, 9, 0), b=(9, -13, 8, 6), arm=((-17, -24), (-16, -19), 18), up=((17, -25), (16, -20), 20), free=((18, -18), (19, -12))),
    wind=dict(dy=1, a=(10, -8, 11, 0), b=(10, -8, 11, 0), arm=((-17, -25), (-15, -22), 13), up=((17, -25), (15, -22), 14), free=((17, -30), (21, -36)), cord=True),
    saw=dict(dy=2, dx=-2, a=(9, -8, 11, 0), b=(9, -7, 10, 0), arm=((-17, -18), (-16, -11), 22), up=((17, -20), (16, -17), 22), free=((14, -17), (3, -12))),
    stuck=dict(dy=1, dx=3, a=(11, -7, 13, 0), b=(8, -7, 9, 0), arm=((-11, -20), (-16, -11), 22), up=((11, -21), (16, -17), 22), free=((8, -16), (-7, -12))))
def even(pose, up):
    q = EVEN[pose]; dx, dy = q.get('dx', 0) * (-1 if up else 1), q.get('dy', 0); m = lambda x, y, *r: (x + dx, y + dy, *r); p = P(); g = 1 if up else -1
    for w, (kx, ky, f, l) in ((g, q['a']), (-g, q['b'])): leg(p, m(w * 4, -14), (w * kx, ky), w * f, l, 0)
    e, h, n = q['up' if up else 'arm']; f, k = q['free']; f, k = (f[0] * -g, f[1]), (k[0] * -g, k[1])
    def arm():
        if up: saw(p, *h, -90, n); p.limb(IRON, m(g * 9, -26, 3.2), (*e, 2.8), (h[0], h[1] + 1, 2.4))
        else: p.limb(IRON, m(g * 9, -26, 3.2), (*e, 2.8), (*h, 2.6)); saw(p, *h, 90, n)
    def free():
        p.limb(IRON, m(-g * 9, -26, 3), (*f, 2.6), (*k, 2.4))
        if q.get('cord'):
            n_ = 30; p.dots('s', *[(k[0] + (h[0] - k[0]) * i / n_, k[1] + (h[1] - 3 - k[1]) * i / n_) for i in range(3, n_ - 5)]) if up is False else None; p.art('nbb\nkkk', round(k[0]) - 1, round(k[1]) - 1)
        elif pose not in ('saw', 'stuck'): claw(p, *k, k[1] < -25)
    chimney = lambda x: (p.shape(IRON, *[m(a, b) for a, b in ((x - 2, -42), (x + 2, -42), (x + 2, -30), (x - 2, -30))]), puffs(p, *[m(x + a, b, c, d) for a, b, c, d in dict(walk1=((0, -45, 3.4, 2.6), (4, -48, 2.6, 2)), walk2=((0, -45, 3.4, 2.4), (5, -47, 2.4, 1.8)), run1=((1, -46, 3.4, 2.6), (6, -48, 2.8, 2)), run2=((-1, -46, 3.4, 2.6), (-6, -48, 2.8, 2)), wind=((-1, -45, 4.4, 3.4), (4, -49, 3.4, 2.6)), saw=((0, -46, 4.2, 3), (6, -48, 3, 2.4)), stuck=((-2, -44, 2.4, 1.8),))[pose]]))
    if up:
        arm(); free() if pose in ('saw', 'stuck') else None
        p.shape(GOLD, *[m(*v) for v in ((-9, -34), (9, -34), (12, -27), (11, -15), (-11, -15), (-12, -27))], d=2)
        p.mark({(round(dx) + x, round(dy) - 17 - (x // 3) % 2) for x in range(-11, 11)} | {(round(dx) + x, round(dy) - 18) for x in range(-9, 11, 3)}, 'k')
        p.shape(IRON, *[m(*v) for v in ((-6, -31), (6, -31), (6, -20), (-6, -20))]); [p.mark({(round(dx) + x, round(dy) + y) for x in range(-4, 5)}, 'k') for y in (-28, -25, -22)]
        p.dots('r', m(-9, -28), m(-8, -28), m(8, -28), m(9, -28)); chimney(-3)
        if pose not in ('saw', 'stuck'): free()
        return p
    chimney(4); free() if pose not in ('saw', 'stuck') else None
    p.shape(GOLD, *[m(*v) for v in ((-9, -34), (9, -34), (12, -27), (11, -15), (-11, -15), (-12, -27))], d=2)
    p.art(FRONT, round(dx) - 7, round(dy) - 32, edge=False)
    p.mark({(round(dx) + x, round(dy) - 17 - (x // 3) % 2) for x in range(-11, 11)} | {(round(dx) + x, round(dy) - 18) for x in range(-9, 11, 3)}, 'k'); p.mark({(round(dx) + g * a, round(dy) + b) for a in (9, 10) for b in range(-28, -23)}, 'u')
    if pose in ('saw', 'stuck'): free()
    arm(); return p
# --- the trees: k 0 stands, 1 lies; the top turns on the cut, the stump stays. way: left as it ran, up away, down to the eye
BARK, NEEDLE, LEAF, PALE, WHITE = ('w', 'u', 'o'), ('n', 'g', 'l'), ('n', 'g', 'l'), ('n', 'g', 's'), ('b', 'W', 'W'); CUT = 11
FALL = (0, .1, .28, .52, .8, 1)
def pine(k=0, part='all'):
    p = P(); a = -90 * k; at = (-3 * k, -CUT + (CUT - 5) * k ** 3)
    if part != 'top': p.shape(BARK, (-4, -CUT - 1), (4, -CUT - 1), (4, -4), (7, 0), (3, 1), (0, 0), (-3, 1), (-7, 0), (-4, -4), d=2); p.mark(tube((-1, -9, .5), (-1, -3, .5)), 'w')
    if part == 'stump': return p.solid(ell(0, -CUT, 4.6, 2), 'o', 's', 'W', d=1)
    p.shape(BARK, (-4, 1), (4, 1), (3, -10), (-3, -10), at=at, turn=a, d=2, edge=part != 'all')
    for u, w, h in ((-5, 13, 15), (-15, 11, 15), (-25, 8.6, 13), (-34, 6, 13)):
        n = 7; hem = [(-w + 2 * w * i / n, u + (2.4 if i % 2 == 0 else -.6) - abs(i / n - .5) * 3) for i in range(n + 1)]; p.shape(NEEDLE, *hem, (w * .36, u - h * .62), (0, u - h), (-w * .36, u - h * .62), at=at, turn=a, d=2)
        f = turned((0, 0), a); [p.mark(tube((*[r + s for r, s in zip(f(x0, u - 6), at)], .5), (*[r + s for r, s in zip(f(x0 * 1.5, u - 2), at)], .5)), 'n') for x0 in (-w * .3, w * .25)]
    return p
def lean_(u, k, way):                           # height u on the screen, tipped by k toward the eye (1) or away (-1)
    a = math.radians(90 * k); return -u * math.cos(a) + way * u * (.52 if way > 0 else .4) * math.sin(a)
def apple(k=0, part='all'):                     # falls away from the eye
    p = P(); y = lambda u: -CUT + (CUT - 8) * k ** 3 + lean_(u, k, -1) - 4 * k ** 3
    if part != 'top': p.shape(BARK, (-5, -CUT - 1), (5, -CUT - 1), (5, -5), (10, 0), (5, 0), (1, 2), (-4, 0), (-9, 1), (-5, -5), d=2); p.mark(tube((-1, -9, .5), (-2, -2, .5)), 'w'); p.mark(tube((3, -8, .5), (3, -3, .5)), 'w')
    if part == 'stump': p.solid(ell(0, -CUT, 6, 2.6), 'o', 's', 'W', d=1); return p.mark(ell(0, -CUT, 2.6, 1), 'o')
    def trunk(): p.limb(BARK, (0, y(0), 4.6), (0, y(8), 4.2), (0, y(15), 4), d=2, edge=part != 'all'); p.limb(BARK, (0, y(12), 2.4), (-7, y(19), 1.6)); p.limb(BARK, (0, y(12), 2.4), (7, y(19), 1.6)); return k > .4 and p.solid(ell(0, y(0), 5, 2 + 2.6 * k), 'o', 's', 'W', d=1)
    blobs = ((-9, 20, 7, 5.6), (9, 19, 7, 5.6), (0, 22, 9, 7), (-7, 28, 7, 6), (7, 28, 7.4, 6), (0, 33, 7, 5)); trunk() if k < .4 else None
    for x, u, a, b in blobs if k < .4 else blobs[::-1]: p.solid(ell(x, y(u), a, b), *(LEAF if k < .7 else ('n', 'g', 'g')), d=2)
    trunk() if k >= .4 else None
    for i, (x, u) in enumerate(((-11, 20), (-5, 29), (2, 21), (10, 18), (7, 28), (-1, 34))): p.dots('r', (x, y(u)), (x + 1, y(u)), (x + 1, y(u) + 1), (x, y(u) + 1)); p.dots('i', (x, y(u)))
    return p
def birch(k=0, part='all'):                     # slim, bare to the crown; falls on whoever stands before it
    p = P(); y = lambda u: -CUT * (1 - k ** 3) + lean_(u, k, 1)
    if part != 'top': p.shape(WHITE, (-2, -CUT - 1), (3, -CUT - 1), (3, -3), (5, 1), (-4, 1), (-2, -3), d=1); p.dots('k', (-2, -8), (-1, -8), (1, -5), (2, -5))
    if part == 'stump': return p.solid(ell(.5, -CUT, 3.4, 1.8), 'o', 's', 'W', d=1)
    a, b = sorted((y(0), y(26))); p.part({(x, j) for x in range(-2, 3) for j in range(round(a), round(b) + 1)}, 'W', edge=part != 'all'); p.dots('b', *[(2, j) for j in range(round(a), round(b) + 1)])
    for i, u in enumerate(range(4, 26, 4)): x = -2 if i % 2 else 0; p.dots('k', (x, y(u)), (x + 1, y(u)))
    crown = ((2, 17, 2.8, 2.2), (-7, 20, 3.4, 2.8), (3, 23, 3.6, 3), (-3, 25, 4.2, 3.4), (-9, 27, 3.4, 3), (1, 30, 4, 3.4), (-6, 32, 4.4, 3.6), (-1, 36, 4, 3.4), (-5, 39, 3.4, 3), (-2, 43, 2.4, 2.4))
    for x, u, a, b in crown: p.solid(ell(x, y(u), a, b), *PALE, d=1, edge=False)
    for x, u, a, b in crown[::2]: p.mark(tube((x - 2, y(u) + 2, .5), (x + 2, y(u) + 3, .5)), 'n')
    return p
TREES = dict(pine=pine, apple=apple, birch=birch)
def loose(pose):                                # the saw alone: it goes on its own chain
    p = P()
    if pose == 'up': return saw(p, 0, -8, -90, 20)
    p.shape(IRON, (-4, -13), (3, -13), (3, -11), (-4, -11)); return saw(p, 0, -6, 0, 27)
def legs_():                                    # what stays standing of it
    p = P(); leg(p, (4, -12), (9, -9), 8); leg(p, (-4, -12), (-8, -9), -9); p.shape(GOLD, (-9, -17), (9, -17), (8, -12), (-8, -12), d=1); p.solid(ell(0, -17, 9.4, 3), 'r', 'o', 's', d=1); p.mark(ell(0, -17, 5, 1.4), 'n'); return p.dots('b', (-2, -17), (-1, -17), (2, -18))
def lying(off):                                 # the cab on its back beside them; at the last the arm comes down and the lamp goes out
    p = P(); m = turned((0, -14), -97, 6, 3)
    if off: p.limb(IRON, m(6, -23, 3), (-13, -19, 2.4), (-19, -11, 2.2)); p.art('bnb\nb.b', -20, -9)
    else: p.limb(IRON, m(6, -23, 3), (-10, -24, 2.4), (-9, -33, 2.2)); claw(p, -9, -36, True)
    cab(p, m, True); p.limb(IRON, m(-4, -25, 3.4), m(-9, -19, 2.6)); p.solid(ell(8, -14, 2.8, 9.6), 'r', 'o', 's', d=1); p.mark(ell(8, -14, 1.4, 5), 'n')
    x, y = map(round, m(5, -28)); return p.art('nbn\nbnn\nnnk', x, y - 1) if off else p
def bird(up): return P().art('..nnn...\n.nWnnn..\norrnnnnb\n.rrrnbb.\n..WWW...\n..k.k...' if not up else '....nnb.\n..nnnb..\n.nWnnn..\norrnnnnb\n.rrrnb..\n..WWW...', -3, -5, edge=False)
def load():
    F = {f'{n}_{w}': Cell(ink(even(n, w == 'u').px)) for w in 'du' for n in EVEN}
    F['walk1_r'] = Cell(ink(open4.lum_a().px)); F.update({f'{n}_r': Cell(ink(side(n).px)) for n in SIDE})
    assert F['walk1_r'].px == cell(open4.lum_a()).px, 'the stand is not the pick'
    for n, f in TREES.items():
        F[f'fx_{n}'] = Cell(ink(f().px)); F[f'fx_{n}_stump'] = Cell(ink(f(0, 'stump').px))
        for i, k in enumerate(FALL): F[f'fx_{n}_{i}'] = Cell(ink(f(k, 'top').px))
    F['fx_saw'], F['fx_sawup'] = Cell(ink(loose('side').px)), Cell(ink(loose('up').px)); F['fx_legs'], F['fx_cab'], F['fx_cab_off'] = (Cell(ink(q.px)) for q in (legs_(), lying(False), lying(True))); F['fx_bird'], F['fx_birdup'] = Cell(ink(bird(0).px)), Cell(ink(bird(1).px))
    body = [k for k in F if k[:3] != 'fx_']; F['_count'] = (len(body), len(F) - len(body)); return F
if __name__ == '__main__':
    F = load(); print(F['_count']); C = '/home/can/Documents/rpg/agent/scratch/mobs/check/lumberjack'
    contact([(k, F[k]) for k in F if k[0] != '_' and k[-2:] == '_r'], C + '_r.png', 5, 300); contact([(k, F[k]) for k in F if k[0] != '_' and k[-2:] in ('_d', '_u') and k[:3] != 'fx_'], C + '_du.png', 5, 300); contact([(k, F[k]) for k in F if k[:3] == 'fx_'], C + '_fx.png', 5, 330)
