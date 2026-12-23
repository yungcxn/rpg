import math, os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'imp'))
from pix import *
B = ('y', 'W', 'W'); FAR = ('b', 'y', 'y'); C = ('w', 'u', 'o'); BOW = ('w', 'u', 's')
FRONT = '''
...uuuuuu....
..uooouuuuu..
.uoouuuuuuuw.
.uoukkkkkuuw.
.uukWWWWWkuw.
.uuWWWWWWyuw.
.uuWkkWkkyuw.
.uuWkkWkkyuw.
.wuyWWkWyyww.
.wuukWWWykww.
..wukWkWkkw..
..wwkyWyykw..
...wwwwwww...'''
SIDE = '''
...uuuuuu.....
..uooouuuuu...
.uooouuuuuuu..
.uouuuukkkkk..
uoouuukWWWWW..
uouuukWWWWWW..
uuuuukWWWkkW..
uuuuuwyWWkkWW.
wuuuuwyyWWWkk.
.wuuuwkyWWWWW.
.wwuuukkWkWkk.
..wwuuwkyWWW..
...wwwwwkyy...'''
BACK = '''
...uuuuuu....
..uooouuuuu..
.uooouuuuuuw.
.uoouuuuuuuw.
.uouuuuuuuuw.
.uouuuuuuuww.
.uuuuuuuuuww.
.uuuuuuuuwww.
.wuuuuuuuwww.
.wuuuuuuwwww.
..wuuuuuwww..
..wwuuuwwww..
....wuwww....
.....ww......'''
def bow(f, mid, tall, bend, ang, pull=0, arrow=False, back=False):  # mid the grip, ang the way it shoots (0 right, 90 down), pull: how far the string is drawn
    a = math.radians(ang); u = (math.cos(a), math.sin(a)); v = (-u[1], u[0]); at = lambda p, q: (mid[0] + u[0] * p + v[0] * q, mid[1] + u[1] * p + v[1] * q)
    q = (tall, tall * .55, 0, -tall * .55, -tall); tips = [at(-bend, tall), at(-bend, -tall)]; m = at(-bend - pull, 0)
    for t in tips:
        for i in range(41): x, y = round(t[0] + (m[0] - t[0]) * i / 40 - .5), round(t[1] + (m[1] - t[1]) * i / 40 - .5); f.px[x, y] = 'W'
    if arrow:
        s = tube((*m, .9), (*at(7, 0), .9), smooth=False); f.part(s, 's')
        f.part(poly(at(11, 0), at(6, 2.6), at(6, -2.6)), 'y')
    f.limb(BOW, (*at(-bend, q[0]), 1.1), (*at(-bend * .35, q[1]), 1.5), (*at(0, 0), 1.6), (*at(-bend * .35, q[3]), 1.5), (*at(-bend, q[4]), 1.1))
def bones(f, t, *p, r=1.25): f.limb(t, *[(x, y, r) for x, y in p]); f.solid(disc(*p[-1], 1.8), *t, d=1)
def leg(f, t, x0, x1, up=0, way=1):
    f.limb(t, (x0, -9, 1.4), ((x0 + x1) / 2 + way, -5 - up, 1.7), (x1, -2 - up, 1.2)); f.body(t, (x1 - 2, -up), (x1 - 2, -3 - up), (x1 + 1, -3 - up), (x1 + 4 * (way or .6), -up), d=1)
def trunk(f, x, y, side):                                    # ribs over a bare spine, a rag round the hips; y the shoulder row
    f.solid(tube((x, y, 1.6), (x * .3, -9, 1.6)), *B, d=1); w = 4.4 if not side else 3.8
    f.part({(math.floor(x + i), round(y) + j) for i in range(-5, 5) for j in range(0, 8) if (abs(i + .5) / w) ** 2 + ((j - 3.5) / 4.4) ** 2 <= 1.1}, 'W')
    for j in (2, 4, 6): f.mark({(math.floor(x + i), round(y) + j) for i in range(-3, 4)}, 'k')
    f.mark({(math.floor(x + 3), round(y) + j) for j in range(8)} | {(math.floor(x + 2), round(y) + j) for j in (1, 3, 5, 7)}, 'y')
    f.body(C, (-4, -10), (4, -10), (5, -5), (2, -7), (0, -4), (-3, -7), (-5, -5), d=1)
def cape(f, x, y, l, r, low): f.body(C, (x - 4, y - 1), (x + 4, y - 1), (x + r, y + 3), (x + r - 2, y + low - 1), (x + 1, y + low - 3), (x - 1, y + low), (x - 4, y + low - 2), (x - l, y + low + 1), (x - l, y + 3), d=2)
def front(pose, back):
    f = Fig(); m = -1 if back else 1; head = BACK if back else FRONT
    if pose in ('walk1', 'walk2'):
        w = pose == 'walk2'; leg(f, B, -3, -3, 3 * w, 0); leg(f, B, 3, 3, 0, 0); hold = lambda: bow(f, (11 * m, -14 - w), 16, 5, 0 if m > 0 else 180)
        if back: hold()
        trunk(f, 0, -17 + w, False); bones(f, B, (-5 * m, -16), (-8 * m, -11), (-7 * m, -7)); cape(f, 0, -17 + w, 7, 7, 9 if back else 5)
        bones(f, B, (5 * m, -16), (8 * m, -12), (10 * m, -14 - w))
        if not back: hold(); f.solid(disc(11, -14 - w, 1.8), *B, d=1)
        f.stamp(head, -6, -15 + w); return f.cell()
    draw = pose == 'wind'; y = -18 if draw else -14
    leg(f, B, -3, -7, 0, 0); leg(f, B, 3, 7, 0, 0)
    if back:
        bow(f, (0, -31 if draw else -28), 15, 5, 270, 7 if draw else 0, draw); bones(f, B, (4, y + 1), (8, y - 5), (1, -30 if draw else -28))
        if draw: bones(f, B, (-4, y + 1), (-10, y - 1), (-1, -22 + 1))
        trunk(f, 0, y, False)
        if not draw: bones(f, B, (-4, y + 1), (-10, y + 1), (-13, y + 6))
        cape(f, 0, y, 7, 7, 9); f.stamp(head, -6, y + 2); return f.cell()
    trunk(f, 0, y, False); cape(f, 0, y, 7, 7, 5); f.stamp(head, -6, y + (1 if draw else 3))
    bow(f, (0, -5 if draw else -6), 15, 5, 90, 5 if draw else 0, False)
    if draw: f.part(tube((0, -15, .9), (0, -4, .9), smooth=False), 's'); f.part(poly((-3, -4), (3, -4), (0, 1)), 'y'); bones(f, B, (-5, y + 3), (-10, y + 5), (-1, -13))
    else: bones(f, B, (-5, y + 1), (-11, y + 1), (-15, y + 5))
    bones(f, B, (5, y + 2), (8, y + 7), (1, -5 if draw else -6)); return f.cell()
def side(pose):
    f = Fig()
    if pose in ('walk1', 'walk2'):
        w = pose == 'walk2'; a, b = ((3, 5), (-2, -3)) if not w else ((2, -5), (-1, 5)); leg(f, FAR, *a, 2 * w); leg(f, B, *b)
        bones(f, FAR, (2, -16), (6, -12), (10, -14)); bow(f, (11, -14 + w), 15, 5, 0); f.solid(disc(11, -14 + w, 1.8), *FAR, d=1)
        trunk(f, 0, -17 + w, True); bones(f, B, (-1, -16), (-2, -11), (2, -7)); cape(f, -1, -17 + w, 7, 5, 7); f.stamp(SIDE, -7, -15 + w); return f.cell()
    if pose == 'wind':
        leg(f, FAR, 2, 8); leg(f, B, -2, -8, 0, -1); bones(f, FAR, (1, -15), (7, -14), (13, -14)); trunk(f, -2, -17, True); cape(f, -3, -17, 7, 5, 8); f.stamp(SIDE, -8, -17)
        bow(f, (14, -14), 15, 5, 0, 9, True); f.solid(disc(14, -14, 1.8), *FAR, d=1); bones(f, B, (-4, -14), (-12, -15), (-1, -13.5)); return f.cell()
    leg(f, FAR, 2, 9); leg(f, B, -2, -9, 0, -1); bones(f, FAR, (3, -14), (9, -14), (15, -14)); trunk(f, 2, -15, True); cape(f, 0, -15, 9, 6, 5); f.stamp(SIDE, -4, -13)
    bow(f, (16, -14), 16, 4, 0); f.solid(disc(16, -14, 1.8), *FAR, d=1); bones(f, B, (-1, -13), (-8, -12), (-14, -8)); return f.cell()
def dead():
    f = Fig(); bow(f, (-4, -7), 15, 5, 280); f.limb(B, (-9, -2.5, 1.3), (-15, -4, 1.6), (-21, -2, 1.3)); f.limb(B, (-8, -1.6, 1.3), (-14, -1.6, 1.5), (-19, -1.6, 1.3))
    f.body(C, (-9, -5), (0, -7), (9, -5), (10, -1), (4, 0), (-4, -1), (-10, 0), d=2)
    f.part({(x, y) for x in range(-3, 6) for y in range(-5, 0)}, 'W')
    for x in (-1, 1, 3): f.mark({(x, y) for y in range(-5, 0)}, 'k')
    f.limb(B, (6, -2, 1.3), (12, -1.6, 1.3)); f.stamp('''
.WWWWW..
WWWWWWW.
WkkWkkWy
WkkWkkWy
yWWkWWy.
.kWkWky.''', 11, -1); return f.cell()
def arrow(way):
    f = Fig(); f.part(tube((-9, 0, .9), (8, 0, .9), smooth=False), 's'); f.part(poly((13, 0), (7, -3), (7, 2.6)), 'W'); f.part(poly((-7, -1), (-10, -3.2), (-13, -3.2), (-11, 0), (-13, 2.8), (-10, 2.8), (-7, 1)), 'r')
    return Cell(ink({'r': f.px, 'd': {(y, x): v for (x, y), v in f.px.items()}, 'u': {(y, -x): v for (x, y), v in f.px.items()}}[way]))
N = {f'{p}_{d}': g for p in ('walk1', 'walk2', 'wind', 'hit') for d, g in (('d', front(p, False)), ('r', side(p)), ('u', front(p, True)))}
N |= {'dead': dead(), 'fx_arrow': arrow('r'), 'fx_arrowdown': arrow('d'), 'fx_arrowup': arrow('u')}
save(__file__, N, [n for n in N if n[:2] == 'fx'])
