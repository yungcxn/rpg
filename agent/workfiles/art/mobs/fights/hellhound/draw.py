# draw.py: the hellhound's whole frames from three sides: a body with three bare necks, the heads are parts of their own
# (they fly off, run alone, grow back), laid on the ends of the necks: MOUNT[frame] = top, low, middle
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'picked'))
from base import *
import open7
from open7 import HOUND, SMALL, FUR, DEEP
MOUNT = {}
NECK = (((8, -18, 3), (9, -25, 2.4)), ((9, -15, 3), (15, -13, 2.6)), ((8, -18, 3.4), (12, -23, 2.8)))
HEAD_AT = ((-3, -12), (-1, -5), (-1, -6))       # a head's top left from the end of its neck, facing right
SHUT = '''
..k.k........
.wkwk........
.wwwwww......
wwwkkwwwu....
wwksowwwwuuk.
wwwwwwwwwwkk.
.wwwwwwwwwwk.
..wkWkWkWkk..
...wwwwwww...
....wwwww....'''
def side(name, ff, bf, fn, bn, hips=(0, 0), chest=(0, 0), belly=0, tail=((-12, -14, 1.6), (-19, -16, 1.2), (-24, -22, .7)), ends=None):
    p = P(); c = lambda x, y, *r: (x + chest[0], y + chest[1], *r); h = lambda x, y, *r: (x + hips[0], y + hips[1], *r); ends = ends or [c(*n[1])[:2] for n in NECK]
    p.limb(FUR, c(*NECK[0][0]), (*ends[0], 2.4))
    p.limb(FUR, c(9, -11, 2.4), (*ff[0], 1.8), (*ff[1], 1.6)); p.limb(FUR, h(-9, -10, 2.6), (*bf[0], 1.8), (*bf[1], 1.5)); p.limb(FUR, *[h(*q) for q in tail])
    p.solid(tube(h(-10, -13, 4.4), (-2 + (hips[0] + chest[0]) / 2, -14 + (hips[1] + chest[1]) / 2 + belly, 4.8), c(7, -15, 6.4)), 'k', 'w', 'u', d=2); m = ((hips[0] + chest[0]) / 2, (hips[1] + chest[1]) / 2 + belly)
    for x in (-4, -1, 2): p.mark(tube((x + m[0], -17 + m[1], .6), (x - 1 + m[0], -10 + m[1], .7)), 'r'); p.dots('o', (x + m[0], -14 + m[1]), (x - 1 + m[0], -13 + m[1]))
    for x, y, o in ((-9, -18, hips), (-5, -19, m), (-1, -20, m)): p.shape(('k', 'k', 'w'), (-1.6, 1), (0, -4), (1.6, 1), at=(x + o[0], y + o[1]), turn=-25)
    p.limb(FUR, c(5, -12, 3), (*fn[0], 2), (*fn[1], 1.7)); p.limb(FUR, h(-10, -12, 3.6), (*bn[0], 2.2), (*bn[1], 1.7))
    for q in (fn[1], ff[1], bn[1], bf[1]): p.art('s.s', round(q[0] + (1 if q is not bn[1] else 1)), round(q[1] + 1), edge=False)
    p.limb(FUR, c(*NECK[1][0]), (*ends[1], 2.6)); p.limb(FUR, c(*NECK[2][0]), (*ends[2], 2.8)); MOUNT[name] = [(round(x), round(y)) for x, y in ends]; return p
FRONT = '''
.k.......k.
.wk.....kw.
.wwwwwwwww.
wwuwwwwwuww
wksowwwosku
wwkkwuwkkww
.wwwwuwwww.
..wkkkkkw..
..WkWkWkW..
..krrrrrk..
..kWkWkWk..
...wwwww...'''
FSHUT = '''
.k.......k.
.wk.....kw.
.wwwwwwwww.
wwuwwwwwuww
wksowwwosku
wwkkwuwkkww
.wwwwuwwww.
..wkkkkkw..
..WkWkWkW..
...wwwww...'''
BACKH = '''
.k.....k.
.wk...kw.
.wwk.kww.
.wwwwwww.
wwwukuwww
wwuukuwww
wuuwkwwww
wuwwkwwwk
.wwwkwwk.
..wwwwk..
...www...'''
FSMALL = '''
.k...k.
.wwwww.
wwuwwuw
wkkwkkw
.wwkww.
.WkWkW.
..www..'''
def tall(name, up, legs, dy=0, spread=0, ends=None, tail=0, low=0):   # facing down or up: the long body behind its chest (or rump)
    p = P(); ends = ends or ((0, -28), (-10 - spread, -21), (10 + spread, -21)) ; ends = [(x, y + dy) for x, y in ends]; ends = [ends[0], ends[1], ends[2]]
    f1, f2, b1, b2 = legs
    if not up:
        for w, (x, y) in zip((-1, 1), (b1, b2)): p.limb(FUR, (w * 5, -16 + dy, 3), (w * 9, -10 + dy * .5, 2.2), (x, y, 1.7)); p.art('s.s', x - 1, y + 1, edge=False)
        p.limb(FUR, (0, -22 + dy, 1.8), (tail * .6 + 4, -29 + dy, 1.4), (tail + 7, -34 + dy, .8)); p.solid(ell(0, -18 + dy, 7.4, 7), 'k', 'w', 'u', d=2)
        for x, y in ((-4, -24), (0, -25), (4, -24)): p.shape(('k', 'k', 'w'), (-1.6, 1), (0, -4), (1.6, 1), at=(x, y + dy))
        p.limb(FUR, (0, -20 + dy, 4.4), (*ends[0], 2.6)); p.solid(ell(0, -13 + dy, 7.6, 6.6), 'k', 'w', 'u', d=2); [p.mark(tube((w * 2, -14 + dy, .6), (w * 5, -9 + dy, .6)), 'r') for w in (-1, 1)]; p.dots('o', (-3, -12 + dy), (3, -12 + dy))
        for w, (x, y) in zip((-1, 1), (f1, f2)): p.limb(FUR, (w * 5, -11 + dy, 3), (w * 6, -6 + dy * .5, 2.2), (x, y, 1.8)); p.art('s.s', x - 1, y + 1, edge=False)
        for w, e in zip((-1, 1), ends[1:]): p.limb(FUR, (w * 4, -15 + dy, 3), (*e, 2.6))
    else:
        for w, e in zip((-1, 1), ends[1:]): p.limb(FUR, (w * 4, -20 + dy, 3), (*e, 2.6))
        p.limb(FUR, (0, -22 + dy, 3), (*ends[0], 2.6))
        for w, (x, y) in zip((-1, 1), (f1, f2)): p.limb(FUR, (w * 5, -15 + dy, 2.6), (w * 7, -9 + dy * .5, 2), (x, y, 1.6)); p.art('s.s', x - 1, y + 1, edge=False)
        p.solid(ell(0, -19 + dy, 7.6, 6), 'k', 'w', 'u', d=2); p.solid(ell(0, -13 + dy, 7.4, 7), 'k', 'w', 'u', d=2); [p.mark(tube((w * 2, -20 + dy, .6), (w * 5, -16 + dy, .6)), 'r') for w in (-1, 1)]; p.dots('o', (-3, -19 + dy), (3, -19 + dy))
        for y in (-22, -18, -14): p.shape(('k', 'k', 'w'), (-1.6, 1), (0, -4), (1.6, 1), at=(0, y + dy))
        for w, (x, y) in zip((-1, 1), (b1, b2)): p.limb(FUR, (w * 5, -11 + dy, 3.6), (w * 8, -7 + dy * .5, 2.4), (x, y, 1.8)); p.art('s.s', x - 1, y + 1, edge=False)
        p.limb(FUR, (0, -12 + dy, 1.8), (tail * .5, -5 + dy, 1.5), (tail, 0 + dy, .8))
    MOUNT[name] = [(round(x), round(y)) for x, y in ends]; return p
def bodies():
    F = {}; S = lambda n, *a, **k: F.__setitem__(n, side(n, *a, **k)); T = lambda n, *a, **k: F.__setitem__(n, tall(n, n.endswith('u'), *a, **k))
    S('walk1_r', ((12, -6), (11, -1)), ((-14, -7), (-11, -1)), ((6, -6), (4, -1)), ((-15, -7), (-15, -1)))
    S('run1_r', ((8, -6), (2, -3)), ((-9, -7), (-3, -2)), ((5, -5), (-1, -1)), ((-12, -7), (-6, -1)), (3, -1), (-1, -1), -2, ((-12, -14, 1.6), (-19, -13, 1.2), (-25, -15, .7)))
    S('run2_r', ((16, -9), (21, -6)), ((-17, -8), (-22, -5)), ((13, -7), (18, -3)), ((-16, -7), (-20, -2)), (-2, -3), (2, -4), 1, ((-12, -14, 1.6), (-19, -18, 1.2), (-26, -18, .7)))
    S('run3_r', ((13, -6), (13, -1)), ((-12, -8), (-15, -5)), ((8, -6), (8, -1)), ((-13, -8), (-11, -3)), (1, -2), (2, 1), 0, ((-12, -14, 1.6), (-18, -19, 1.2), (-22, -25, .7)))
    S('wind_r', ((9, -5), (14, -1)), ((-15, -5), (-12, -1)), ((3, -5), (8, -1)), ((-16, -5), (-17, -1)), (-1, 4), (-4, 1), 1, ((-12, -14, 1.6), (-19, -20, 1.2), (-20, -28, .7)), ((-1, -26), (6, -13), (2, -22)))
    S('shoot_r', ((13, -6), (12, -1)), ((-14, -7), (-15, -1)), ((8, -6), (6, -1)), ((-16, -7), (-19, -1)), (-2, 1), (2, 1), 0, ((-12, -14, 1.6), (-20, -14, 1.2), (-26, -12, .7)), ((16, -26), (21, -12), (20, -20)))
    S('fall_r', ((14, -3), (18, -1)), ((-14, -4), (-18, -1)), ((9, -3), (13, -1)), ((-15, -4), (-21, -1)), (0, 7), (0, 8), 0, ((-12, -10, 1.6), (-19, -8, 1.2), (-25, -7, .7)), ((15, -14), (19, -4), (18, -9)))
    a = ((-5, -1), (5, -1), (-9, -3), (9, -3)); T('walk1_d', a); T('run1_d', ((-4, -1), (6, -4), (-7, -5), (9, -3)), dy=-1, tail=-3); T('run2_d', ((-6, 1), (6, 1), (-10, -5), (10, -5)), dy=-4, spread=1); T('run3_d', ((-6, -4), (4, -1), (-9, -3), (7, -5)), dy=-1, tail=3)
    T('wind_d', ((-6, -1), (6, -1), (-10, -3), (10, -3)), dy=2, ends=((0, -31), (-9, -25), (9, -25)), tail=-2); T('shoot_d', ((-6, -1), (6, -1), (-9, -4), (9, -4)), dy=1, ends=((0, -22), (-10, -13), (10, -13))); T('fall_d', ((-9, -1), (9, -1), (-12, -3), (12, -3)), dy=6, ends=((0, -21), (-12, -10), (12, -10)))
    b = ((-7, -5), (7, -5), (-6, -1), (6, -1)); e = ((0, -33), (-10, -27), (10, -27)); T('walk1_u', b, ends=e, tail=2); T('run1_u', ((-6, -6), (8, -4), (-5, -3), (7, -1)), dy=-1, ends=e, tail=-3); T('run2_u', ((-8, -8), (8, -8), (-7, 0), (7, 0)), dy=-4, ends=e, tail=0); T('run3_u', ((-8, -4), (6, -6), (-7, -1), (5, -3)), dy=-1, ends=e, tail=4)
    T('wind_u', b, dy=2, ends=((0, -31), (-9, -24), (9, -24)), tail=5); T('shoot_u', b, dy=0, ends=((0, -37), (-10, -32), (10, -32)), tail=-3); T('fall_u', ((-10, -4), (10, -4), (-9, -1), (9, -1)), dy=6, ends=((0, -31), (-11, -25), (11, -25)), tail=8)
    p = P(); p.limb(FUR, (-10, -8, 2.6), (-16, -11, 2), (-21, -9, 1.6)); p.limb(FUR, (7, -8, 2.4), (12, -12, 1.8), (17, -11, 1.5)); p.solid(tube((-10, -6, 4.6), (-2, -6, 4.6), (7, -6, 5.6)), 'k', 'w', 'u', d=2); [p.mark(tube((x, -9, .6), (x - 1, -2, .7)), 'r') for x in (-4, -1, 2)]
    p.limb(FUR, (-10, -5, 3), (-17, -4, 2), (-22, -2, 1.6)); p.limb(FUR, (5, -4, 2.8), (11, -3, 2), (17, -2, 1.6)); p.limb(FUR, (-13, -6, 1.6), (-20, -7, 1.2), (-27, -4, .7))
    for u in ((13, -10), (17, -7), (15, -3)): p.limb(FUR, (9, -7, 3), (*u, 2.4)); p.solid(ell(u[0] + 1, u[1], 2, 2), 'k', 'k', 'n')
    F['dead'] = p; return F
def parts():
    E = {}; o = lambda rows, x, y: P().art(rows, x, y)
    E['fx_open_r'] = o(HOUND, 0, 0); E['fx_shut_r'] = o(SHUT, 0, 0); E['fx_bud_r'] = o(SMALL, 0, 0)
    E['fx_open_d'] = o(FRONT, 0, 0); E['fx_shut_d'] = o(FSHUT, 0, 0); E['fx_bud_d'] = o(FSMALL, 0, 0); E['fx_shut_u'] = o(BACKH, 0, 0); E['fx_open_u'] = o('\n'.join(BACKH.strip('\n').split('\n')[:-1]), 0, 0); E['fx_bud_u'] = o('.k...k.\n.wwwww.\nwuuwwww\nwuwwwww\n.wwwww.\n..www..', 0, 0)
    E['fx_glow1'] = o('...o....\n..o..s..\n..ossoo.\n.rosWsor\n.osWWWso\n.rosWsor\n..rooor.', -4, -4); E['fx_glow2'] = o('..s.....\n...so...\n.oosWo..\n.rosWsor\n.osWWWso\n.oosWsor\n..rooor.', -4, -4)
    E['fx_scar'] = o('.wuww.\nwkkkkw\nwknnkk\nkknnkw\nwkkkkk\n.wkwk.', -3, -3)
    neck = lambda p, *q: (p.solid(tube(*[(x, y, r) for x, y, r in q]), *DEEP), p)[1]
    a = open7.head_a(); E['fx_loose1_r'] = a; p = neck(P(), (-5, -4, 2.6), (-9, -2, 1.8)); [p.dots('r', q) for q in ((-12, -2), (-13, -1), (-15, -2))]; E['fx_loose2_r'] = p.art(SHUT, -5, -11)
    for w, op, sh in (('d', FRONT, FSHUT), ('u', '\n'.join(BACKH.strip('\n').split('\n')), BACKH)):
        for i, r in ((1, op), (2, sh)):
            p = P(); q = (0, -9 - i, 2.6), (0, -15 + i, 1.8)
            if w == 'd': neck(p, *q); p.dots('r', (-1, -18 + i), (1, -19 + i)); p.art(r, -5, -12 if i == 1 else -10)
            else: p.art(r, -4, -14 if i == 1 else -12); neck(p, (0, -5, 2.6), (0, -1, 1.8)); p.dots('r', (-1, 1), (1, 2))
            E[f'fx_loose{i}_{w}'] = p
    p = P(); p.art(SHUT.replace('so', 'kk'), -6, -9); p.px = {(x, -y - 9): c for (x, y), c in p.px.items()}; E['fx_rest'] = p; return E
def load():
    F = {k: Cell(ink(f.px)) for k, f in bodies().items()}; E = {k: Cell(ink(f.px), 'glow' in k) for k, f in parts().items()}; F.update(E); F['_count'] = (len(F) - len(E), len(E)); return F
OFF = {'r': HEAD_AT, 'd': ((-5, -8), (-6, -7), (-4, -7)), 'u': ((-4, -8), (-5, -8), (-3, -8))}
BUD = {'r': (-2, -5), 'd': (-3, -4), 'u': (-3, -4)}
def whole(F, name, heads, t=0):                 # heads: per neck shut open bud glow scar or None
    d = name[-1]; px = dict(F[name].px)
    if name == 'dead': return F[name]
    for i in (0, 1, 2):
        s = heads[i]; x, y = MOUNT[name][i]
        if s is None: continue
        if s in ('glow', 'scar'): c = F[('fx_glow1' if t // 3 % 2 else 'fx_glow2') if s == 'glow' else 'fx_scar']; a, b = (1, 0) if d == 'r' else (0, 0)
        elif d == 'u' and i:                    # from behind the outer two look aside, in profile
            c = F[f'fx_{s}_r']; a, b = (-2, -5) if s == 'bud' else (-2, -8)
            if i == 1: c = c.flip(); a = -a
        elif s == 'bud': c = F[f'fx_bud_{d}']; a, b = BUD[d]
        else: c = F[f'fx_{s}_{d}']; a, b = OFF[d][i]
        px.update({(x + a + u, y + b + v): q for (u, v), q in c.px.items()})
    return Cell(px)
if __name__ == '__main__':
    F = load(); print(F['_count']); a = whole(F, 'walk1_r', ('open',) * 3).px; b = cell(open7.hel_a()).px; print('px off the pick:', len([q for q in set(a) | set(b) if a.get(q) != b.get(q)]), 'of', len(b))
    out = '/home/can/Documents/rpg/agent/scratch/mobs/check/hound'; row = []
    for n in F:
        if n[0] == '_' or n[:3] == 'fx_': continue
        row.append((n, whole(F, n, {'fall': ('scar',) * 3, 'shoot': ('open', 'glow', 'open')}.get(n.split('_')[0], ('open', 'open', 'open') if 'wind' not in n else ('shut',) * 3))))
    row += [('pick', open7.hel_a()), ('b', whole(F, 'walk1_r', ('bud', 'scar', 'glow'))), ('b', whole(F, 'walk1_d', ('bud', 'scar', 'glow'))), ('b', whole(F, 'walk1_u', ('bud', 'scar', 'glow')))] + [(k, F[k]) for k in F if 'loose' in k or 'rest' in k]
    contact(row, out + '.png', 5, 330)
