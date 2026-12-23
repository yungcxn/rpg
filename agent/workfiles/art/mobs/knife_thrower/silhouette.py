# silhouette.py: the outlines of the knife thrower -> silhouette.png, silhouette_look.png
from kit import *
FRONT = '''
...kkkkk...
..kwwkkkk..
.kwwkkkkkk.
.kkkkkkkkk.
.koeekeeok.
.oewweewwo.
.oeekeekeo.
..oeeeeeo..
.wwwwewwww.
.w.oeeo..w.'''
SIDE = '''
...kkkkk...
..kwwkkkk..
.kwwkkkkkk.
.kkkkkkkee.
.kkkkoeewwe
.kkkooeeke.
..kkooeeeee
...ooeewww.
....oeeo.w.'''
KNIFE = """
.uu.
.uu.
.wu.
wwww
.Wy.
.Wy.
.Wy."""
def head(f, x, y, side=True): return f.grid(x - 5, y, SIDE if side else FRONT)
def fan(f, x, y, mid, spread=30, n=16, count=5):
    for i in [0, 4, 1, 3, 2] if count == 5 else range(count):
        f.knife(x, y, mid + (i - (count - 1) / 2) * spread, n)
    return f.limb('e', (x, y), w=2)
def vest(f, a, b, c, d):          # stripes along the body, a red sash at the belt
    f.poly('s', a, b, c, d); top, low = (a[0] + b[0]) / 2, (c[0] + d[0]) / 2
    for p, l in list(f.px.items()):
        if l != 's' or not min(a[1], b[1]) <= p[1] <= max(c[1], d[1]): continue
        t = (p[1] - a[1]) / max(1, d[1] - a[1]); q = p[0] - round(top + (low - top) * t)
        if q % 3 == 0: f.px[p] = 'w'
    return f.limb('r', (d[0], d[1] + 1), (c[0], c[1] + 1), w=1, line=False)
def arm(f, *pts): return f.limb('o', *pts, w=2)
def leg(f, *pts):
    f.limb('n', *pts, w=2); x, y = pts[-1]; return f.grid(x, y + 1, 'www')
def down():
    f = Fig(); leg(f, (-3, -9), (-3, -2)); leg(f, (2, -9), (3, -2))
    arm(f, (5, -16), (7, -12), (6, -8)); arm(f, (-5, -15), (-8, -11), (-11, -14))
    vest(f, (-4, -17), (4, -17), (3, -10), (-3, -10)); head(f, 0, -27, False)
    return fan(f, -12, -15, 138)
def right():
    f = Fig(); arm(f, (-3, -15), (-6, -11), (-5, -8)); leg(f, (-2, -9), (-3, -2)); leg(f, (1, -9), (2, -2))
    vest(f, (-3, -17), (2, -17), (2, -10), (-2, -10)); head(f, 0, -27)
    arm(f, (0, -14), (4, -10), (9, -13)); return fan(f, 10, -14, 42)
def cocked():      # a short throw: weight on the back foot, the arm behind the ear, the fan before him
    f = Fig(); arm(f, (-7, -16), (-12, -17), (-12, -22)); f.knife(-12, -24, 155, 12, 2)
    leg(f, (-4, -10), (-7, -2)); leg(f, (0, -10), (6, -6), (7, -2))
    vest(f, (-8, -17), (-3, -18), (1, -10), (-4, -10)); head(f, -5, -28)
    arm(f, (-2, -14), (4, -9), (9, -11)); return fan(f, 10, -12, 38)
def thrown():      # let go: the whole body over the front knee, the fan swung out behind
    f = Fig(); arm(f, (0, -14), (-5, -11), (-9, -14)); fan(f, -10, -15, 155)
    leg(f, (-2, -8), (-8, -5), (-14, -2)); leg(f, (3, -8), (9, -7), (9, -2))
    vest(f, (2, -16), (7, -14), (3, -7), (-2, -9)); head(f, 8, -23)
    arm(f, (5, -12), (11, -8), (15, -4)); return f
def wound():       # the sixth: side on, one knee up, the last knife by its point far behind him
    f = Fig(); leg(f, (-3, -11), (-5, -6), (-4, -2))
    vest(f, (-11, -18), (-6, -20), (0, -12), (-5, -10))
    leg(f, (0, -11), (8, -15), (7, -8)); f.knife(-21, -16, 116.6, 15)
    arm(f, (-10, -16), (-16, -11), (-21, -14)); head(f, -9, -30)
    arm(f, (-7, -16), (-1, -13), (4, -18)); return f
def bent():        # picking up: the back an arch, one hand at a knife in the ground, nothing in the other
    f = Fig(); leg(f, (-6, -11), (-9, -7), (-9, -2)); leg(f, (-3, -11), (-3, -2))
    vest(f, (0, -18), (7, -14), (-3, -10), (-7, -13)); head(f, 10, -17)
    f.grid(13, -6, KNIFE); arm(f, (5, -12), (9, -5), (14, -5)); return f
def stuck(): return Fig().grid(-2, -6, KNIFE)
POSES = [down, right, cocked, thrown, wound, bent]
if __name__ == '__main__':
    X = [52, 92, 142, 196, 254, 290]; made = [p().cell() for p in POSES]
    k = stuck().cell(); ringed = [(player('idle', 'down'), 372), (k, 358), (k, 386)]
    over = [(k, 361), (k, 383), (k, 372)]
    sheet(__file__, 400, 88, [(16, over[2:]), (24, over[:2]), (40, [(player('idle', 'down'), 14)] + [(c.flat(), x) for c, x in zip(made, X)] + ringed),
                              (82, [(player('idle', 'right'), 14)] + list(zip(made, X)))])
