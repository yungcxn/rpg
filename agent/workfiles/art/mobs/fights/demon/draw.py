# draw.py: the demon's whole frames from three sides, out of one rig; the stand facing right is the pick px for px
# SPOTS: where his five flames sit, by pose and side (the wing's rim, then the brow); COLD: spent, he is dead coal
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'picked'))
from base import *
import open1
CHAR, SKIN, HORN, RIB = ('k', 'w', 'u'), ('k', 'n', 'p'), ('k', 'n', 'b'), ('w', 'u', 'o')
COLD = {'r': 'k', 'o': 'b', 'u': 'n', 'w': 'n', 's': 'y', 'e': 'b', 'p': 'n', 'W': 'y', 'i': 'b'}
POSES = ('walk1', 'walk2', 'wind', 'hit', 'spent')
SKULL = '''
..eeeee...
.eeeeeeee.
essssseeee
eskkkskkks
.skrkskrks
.ssssskkss
..skssssss
..skWkWkW.
...kkkkkk.
..uWkWkW..'''
FACE = '''
..eeeeeee..
.eeeeeeeee.
eesssssssee
eskkkskkkse
eskrkskrkse
.sskkskkss.
..ssskssss.
..ssskksss.
..WkWkWkW..
..kkkkkkk..
...WkWkW...'''
NAPE = '''
..eeeeeee..
.eeeeeeeee.
eeeessseeee
eeessssssse
eesssssssse
.essssssss.
..ssssssu..
...uuuuu...'''
# --- facing right: wing (root, wrist, tips and notches), its fingers' ends, trunk and head shift, near and far foot, the long arm
WING = dict(fold=((0, -24), (-8, -40), (-17, -36), (-25, -26), (-28, -13), (-22, -16), (-19, -8), (-14, -13), (-10, -5), (-4, -12)),
            hop=((0, -24), (-9, -41), (-19, -38), (-28, -29), (-32, -17), (-25, -19), (-22, -11), (-16, -15), (-11, -7), (-4, -12)),
            open=((0, -24), (-7, -45), (-20, -49), (-34, -42), (-41, -28), (-32, -30), (-29, -18), (-21, -23), (-15, -11), (-4, -13)),
            back=((0, -24), (-13, -38), (-26, -36), (-38, -27), (-42, -15), (-33, -19), (-28, -10), (-20, -16), (-13, -7), (-4, -12)),
            hang=((-2, -20), (-9, -29), (-18, -23), (-24, -12), (-27, 0), (-21, -4), (-17, 1), (-13, -4), (-9, 1), (-4, -8)))
SIDE = dict(walk1=dict(wing='fold', d=(0, 0), far=((10, -11), (8, -1)), near=((4, -10), (-1, -2)), arm=((8, -16), (12, -5)), claw=(10, -3)),
            walk2=dict(wing='hop', d=(1, -2), far=((10, -11), (10, -1)), near=((3, -11), (-6, -2)), arm=((9, -17), (16, -6)), claw=(14, -4)),
            wind=dict(wing='open', d=(-3, -1), far=((9, -11), (9, -1)), near=((2, -10), (-3, -2)), arm=((-9, -15), (-13, -25)), claw=(-15, -29)),
            hit=dict(wing='back', d=(4, 1), far=((13, -10), (13, -1)), near=((3, -9), (-5, -2)), arm=((12, -15), (22, -18)), claw=(23, -20)),
            spent=dict(wing='hang', d=(2, 5), far=((11, -8), (9, -1)), near=((4, -8), (-1, -2)), arm=((9, -10), (15, -3)), claw=(13, -1)))
def side(pose):
    q = SIDE[pose]; dx, dy = q['d']; p = P(); m = lambda x, y, *r: (x + dx, y + dy, *r); w = WING[q['wing']]; w = w if pose == 'spent' else [m(*a) for a in w]
    p.shape(SKIN, *w, d=1)
    for t in w[2:5]: p.solid(tube((*m(-3, -24 if pose != 'spent' else -22), 1.4), (w[1][0], w[1][1] + 1, 1.2), (*t, .7)), *RIB, edge=False)
    (a, b), (c, e) = q['far'], q['near']; p.limb(CHAR, m(3, -9, 3), (*a, 2.4), (*b, 2)); p.limb(CHAR, m(-3, -9, 4), (*c, 3.2), (*e, 2.2)); p.art('u.u.u', b[0] - 1, 0); p.art('u.u.u', e[0] - 1, 0)
    p.limb(CHAR, m(-3, -10, 4.4), m(-1, -17, 5), m(3, -22, 4.6), d=2); h = (0, 0) if pose != 'spent' else (3, 3); n = lambda x, y, *r: m(x + h[0], y + h[1], *r)
    p.solid(tube(n(3, -29, 1.8), n(-3, -33, 1.4), n(-2, -39, .6)), *HORN); p.solid(tube(n(8, -30, 1.8), n(13, -34, 1.4), n(12, -40, .6)), *HORN); p.art(SKULL, *n(1, -32))
    (a, b) = q['arm']; p.limb(CHAR, m(1, -20, 3), (*a, 2.2), (*b, 1.8)); x, y = q['claw']
    if pose == 'wind': return p.art('W.W.W\nu.u.u\n.uuu.', x, y)
    if pose == 'hit': return p.art('u.WW\nuu..\nuuWW\nuu..\n..WW', x, y)
    return p.art('u.u.u\nW.W.W', x, y)
# --- facing down and up: half a wing (w the screen side), the throwing arm is the right one on the screen
HALF = dict(fold=((3, -25), (11, -40), (18, -35), (22, -24), (22, -9), (18, -14), (15, -4), (12, -10), (8, -3), (5, -12)),
            hop=((3, -25), (12, -42), (20, -38), (25, -27), (26, -13), (21, -17), (17, -8), (13, -13), (9, -6), (5, -12)),
            open=((3, -25), (11, -45), (24, -48), (36, -39), (42, -25), (33, -28), (29, -17), (21, -22), (14, -11), (5, -14)),
            back=((3, -25), (14, -41), (25, -40), (35, -30), (38, -17), (30, -21), (26, -12), (19, -17), (13, -8), (5, -12)),
            hang=((3, -20), (12, -28), (19, -22), (24, -11), (26, 0), (21, -4), (17, 1), (13, -4), (9, 1), (5, -9)))
EVEN = dict(walk1=dict(wing='fold', dy=0, feet=(9, 9), arm=((11, -13), (5, -3))), walk2=dict(wing='hop', dy=-2, feet=(8, 11), arm=((12, -14), (7, -4))),
            wind=dict(wing='open', dy=-1, feet=(10, 10), arm=((15, -19), (17, -30))), hit=dict(wing='back', dy=2, feet=(11, 9), arm=((10, -9), (4, 1))), spent=dict(wing='hang', dy=6, feet=(10, 10), arm=((11, -8), (6, 0))))
def back_(half): return [(x + (2 if 0 < i < 2 else 0), y + (6 if i == 1 else 2 if i == 2 else 1 if i == 0 else 0)) for i, (x, y) in enumerate(half)]    # seen from behind the wrists sit lower, the horns stand over them
def even(pose, up):
    q = EVEN[pose]; dy = q['dy']; p = P(); m = lambda x, y, *r: (x, y + dy, *r); half = HALF[q['wing']]; half = back_(half) if up else half; half = half if pose == 'spent' else [m(*a) for a in half]
    def wings():
        for w in (-1, 1):
            pts = [(w * x, y) for x, y in half]; inner = [(w * -1, pts[0][1]), *pts, (w * -1, -7 + dy)] if up else pts; p.shape(SKIN, *inner, d=1)
            for t in pts[2:5]: p.solid(tube((w * (2 if up else 4), pts[0][1], 1.4), (pts[1][0], pts[1][1] + 1, 1.2), (*t, .7)), *RIB, edge=False)
    def legs():
        for w, f in zip((-1, 1), q['feet']): p.limb(CHAR, m(w * 4, -9, 3.6), (w * (f + 2), -9 + dy // 2, 2.8), (w * f, -2, 2.2)); p.art('u.u.u', w * f - 2, 0)
    def arm(w, a, b, claw=True, root=(6, -20)):
        p.limb(CHAR, m(w * root[0], root[1], 3), (w * a[0], a[1], 2.3), (w * b[0], b[1], 1.9)); x, y = w * b[0] - 2, b[1]
        if claw: p.art('W.W.W\nu.u.u' if b[1] < -20 else 'u.u.u\nW.W.W', x, y - 4 if b[1] < -20 else y + 1)
    def head():
        u = 3 if up else 0
        [p.solid(tube(m(w * 4, -30 - u, 1.8), m(w * 10, -34 - u, 1.4), m(w * 9, -41 - u, .6)), *HORN) for w in (-1, 1)]; k = 3 if pose == 'spent' else 0
        p.art(NAPE if up else FACE, *m(-5, -33 + k - u))
    rest = EVEN['walk1']['arm']; other = ((11, -13 + dy // 2), (5, -3)) if pose != 'spent' else q['arm']
    if up:
        a, b = ((10, -29), (7, -42)) if pose == 'hit' else q['arm']
        if pose == 'hit': arm(1, a, b)
        legs(); p.limb(CHAR, m(0, -10, 5.4), m(0, -17, 6.4), m(0, -22, 6), d=2); head(); wings()
        if pose == 'wind': arm(1, a, b, root=(3, -23))
        for y in range(-24, -7, 3): p.dots('u', m(0, y)); p.dots('w', m(0, y + 1), m(1, y))
        return p
    wings(); legs(); p.limb(CHAR, m(0, -10, 5.4), m(0, -17, 6.4), m(0, -21, 6), d=2); [p.mark(tube(m(w * 1, y, .5), m(w * 4, y - 1, .5)), 'k') for w in (-1, 1) for y in (-16, -13, -10)]
    arm(-1, *other); arm(1, *q['arm']) if pose != 'hit' else None; head()
    if pose == 'hit': p.limb(CHAR, m(7, -20, 3.4), (11, -10, 2.8), (5, 0, 2.6)); p.art('uu.uu.uu\nWW.WW.WW\nW..W..W.', 1, 1)
    return p
def fig(way, pose): return side(pose) if way == 'r' else even(pose, way == 'u')
def spots(way, pose):                           # five: the wing's tips first, the brow last
    if way == 'r': dx, dy = SIDE[pose]['d'] if pose != 'spent' else (0, 0); w = WING[SIDE[pose]['wing']]; return [(x + dx, y + dy) for x, y in (w[1], w[3], w[2], w[4])] + [(6 + SIDE[pose]['d'][0], -32 + SIDE[pose]['d'][1])]
    dy = EVEN[pose]['dy']; w = HALF[EVEN[pose]['wing']]; w = back_(w) if way == 'u' else w; k = dy if pose != 'spent' else 0; return [(w[1][0], w[1][1] + k), (-w[1][0], w[1][1] + k), (w[3][0], w[3][1] + k), (-w[3][0], w[3][1] + k), (0, -33 + dy - (3 if way == 'u' else 0))]
def hand(way, pose='wind'): return {'r': {'wind': (-13, -30), 'hit': (26, -18)}, 'd': {'wind': (17, -34), 'hit': (5, 0)}, 'u': {'wind': (17, -34), 'hit': (7, -45)}}[way][pose]
FLAME = [Cell({(x - 2, y - 6): v for y, r in enumerate(rows) for x, v in enumerate(r) if v != '.'}, True) for rows in
         (('..r..', '..o..', '.ro..', '.oso.', 'rosor', 'osWso', '.oso.'), ('.r...', '..r..', '..or.', '.oso.', 'rosor', 'osWso', '.oso.'), ('...r.', '..r..', '.oor.', '.oso.', 'rosor', 'osWso', '.oso.'))]
def load():
    F = {f'{n}_{w}': Cell(ink(fig(w, n).px)) for w in 'rdu' for n in POSES}
    assert F['walk1_r'].px == cell(open1.dem_c()).px, 'the stand is not the picked one'
    F['_count'] = (len(F), 3); return F
if __name__ == '__main__':
    F = load(); print(F['_count']); figs = []
    for k, q in F.items():
        if k == '_count': continue
        n, w = k.split('_'); px = dict((q.recolour(COLD) if n == 'spent' else q).px)
        if n != 'spent': [px.update({(x + a, y + b): v for (a, b), v in FLAME[i % 3].px.items()}) for i, (x, y) in enumerate(spots(w, n))]
        figs.append((k, Cell(px)))
    contact(figs, '/home/can/Documents/rpg/agent/scratch/mobs/check/dem_sheet.png', 4, 330)
