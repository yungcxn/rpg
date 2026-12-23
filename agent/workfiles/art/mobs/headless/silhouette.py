# silhouette.py: stage 1, the headless man as flat ink, then in flat colours
from shape import *
COAT, FAR, BOOT, SKIN, HAIR, WOOD, STEEL = 'n', 'k', 'w', 's', 'w', 'u', 'y'
def head_down():                       # 0,0 the fist that holds the hair
    f = Fig().limb(HAIR, 2, (0, 0), (0, 6)).blob(HAIR, 0, 10.5, 5.6, 5.4).poly(SKIN, (-4, 10), (4, 10), (4, 14), (2, 17), (-2, 17), (-4, 14))
    return f.dots('W', (-3, 12), (3, 12)).dots('k', (-2, 12), (2, 12), (-3, 11), (-2, 11), (2, 11), (3, 11)).poly(HAIR, (-4, 15), (4, 15), (1, 20), (-1, 20))
def head_right():
    f = Fig().limb(HAIR, 2, (0, 0), (0, 6)).blob(HAIR, -0.5, 10.5, 5.6, 5.4).poly(SKIN, (0, 9), (5, 9), (7, 13), (5, 14), (5, 16), (0, 15))
    return f.dots('W', (3, 11)).dots('k', (4, 11), (3, 10), (4, 10)).poly(HAIR, (-2, 14), (5, 15), (6, 20), (3, 19))
def axe(f, x0, y0, x1, y1, side):      # blade at x1,y1; side 1 or -1: which way of the shaft it bites
    d = math.hypot(x1 - x0, y1 - y0); ux, uy = (x1 - x0) / d, (y1 - y0) / d; nx, ny = -uy * side, ux * side
    q = lambda a, n: (x1 + ux * a + nx * n, y1 + uy * a + ny * n)
    f.poly(STEEL, q(-2, 0), q(-3, 4), q(-8, 8), q(-5, 10), q(0, 11), q(5, 10), q(6, 8), q(2, 4), q(1, 0))
    return f.limb(WOOD, 1.6, (x0, y0), q(2, 0))
def down():
    f = Fig(); axe(f, -9, -22, -15, -5, 1)
    f.poly(BOOT, (-6, -6), (-2, -6), (-2, 0), (-7, 0)).poly(BOOT, (2, -6), (6, -6), (7, 0), (2, 0))
    f.poly('r', (-3, -31), (3, -29), (3, -26), (-3, -26))
    f.poly(COAT, (-8, -27), (8, -27), (9, -23), (5, -15), (9, -4), (1, -5), (0, -7), (-1, -5), (-9, -4), (-5, -15), (-9, -23))
    f.limb(COAT, 4.5, (-8, -25), (-12, -19)).limb(COAT, 4, (-12, -19), (-12, -14)).blob(SKIN, -12, -13, 2)
    f.limb(COAT, 4.5, (8, -25), (13, -21)).limb(COAT, 4, (13, -21), (18, -26)).add(head_down(), 19, -28).blob(SKIN, 19, -28, 2)
    return f.cell()
def right():
    f = Fig(); axe(f, -4, -18, -21, -6, 1)
    f.poly(BOOT, (-6, -6), (-2, -6), (-3, 0), (-9, 0)).poly(BOOT, (2, -6), (6, -6), (9, 0), (2, 0))
    f.limb(COAT, 4, (5, -24), (11, -21)).limb(COAT, 4, (11, -21), (16, -26)).add(head_right(), 17, -28).blob(SKIN, 17, -28, 2)
    f.poly('r', (0, -31), (5, -29), (5, -26), (0, -26))
    f.poly(COAT, (-3, -27), (7, -27), (8, -22), (4, -15), (7, -4), (0, -5), (-9, -3), (-4, -15), (-5, -22))
    f.limb(COAT, 4.5, (0, -23), (-4, -17)).limb(COAT, 4, (-4, -17), (-7, -15)).blob(SKIN, -8, -15, 2)
    return f.cell()
def windup():                          # leans back, axe far behind the back, the head thrust at what it sees
    f = Fig(); axe(f, -9, -28, -26, -37, 1)
    f.poly(BOOT, (-7, -7), (-3, -7), (-8, 0), (-14, 0)).poly(BOOT, (1, -8), (5, -8), (11, 0), (5, 0))
    f.limb(COAT, 4, (2, -22), (9, -18)).limb(COAT, 4, (9, -18), (15, -21)).add(head_right(), 17, -22).blob(SKIN, 17, -22, 2)
    f.poly('r', (-5, -29), (1, -29), (1, -25), (-5, -25))
    f.poly(COAT, (-8, -25), (3, -27), (5, -21), (2, -14), (7, -5), (-1, -6), (-13, -3), (-7, -14), (-9, -20))
    f.limb(COAT, 4.5, (-6, -23), (-13, -23)).limb(COAT, 4, (-13, -23), (-15, -30)).blob(SKIN, -15, -32, 2)
    return f.cell()
def chop():                            # thrown forward over the axe, the head dragged along behind
    f = Fig(); axe(f, 11, -20, 30, -9, 1)
    f.poly(BOOT, (-6, -9), (-1, -8), (-8, 0), (-14, 0), (-13, -2)).poly(BOOT, (3, -9), (9, -10), (12, 0), (5, 0))
    f.limb(COAT, 4, (0, -21), (-9, -19)).limb(COAT, 4, (-10, -20), (-19, -24)).add(head_down(), -21, -25).blob(SKIN, -21, -25, 2)
    f.poly('r', (10, -28), (14, -26), (11, -21), (7, -23))
    f.poly(COAT, (0, -25), (8, -26), (13, -21), (8, -14), (9, -6), (2, -7), (-10, -4), (-7, -11), (-3, -18))
    f.limb(COAT, 4.5, (8, -21), (12, -16)).limb(COAT, 4, (12, -16), (18, -17)).blob(SKIN, 19, -16, 2)
    return f.cell()
def bowl():                            # a long low lunge, axe high behind, the head let go along the grass
    f = Fig(); axe(f, -7, -19, -24, -25, 1)
    f.poly(BOOT, (-6, -8), (-2, -7), (-15, 0), (-22, 0), (-21, -2)).poly(BOOT, (5, -9), (11, -10), (12, 0), (6, 0))
    f.poly('r', (13, -25), (16, -22), (12, -18), (9, -21))
    f.poly(COAT, (2, -22), (9, -23), (13, -18), (9, -12), (11, -7), (3, -6), (-11, -3), (-8, -10), (-3, -16))
    f.limb(COAT, 4.5, (1, -19), (-6, -20)).limb(COAT, 4, (-6, -20), (-12, -21)).blob(SKIN, -13, -21, 2)
    f.limb(COAT, 4.5, (10, -18), (16, -12)).limb(COAT, 4, (16, -12), (21, -7)).blob(SKIN, 22, -6, 2)
    return f.cell()
def grass():                           # the head on the ground, looking back
    f = Fig(); [f.px.__setitem__((x, y - 18), c) for (x, y), c in head_right().px.items() if y > 4]
    return f.cell().flip()
def feel():                            # both hands where the head should be, the axe let fall
    f = Fig(); axe(f, -5, -1, -21, -1, 1)
    f.poly(BOOT, (-5, -6), (-1, -6), (-1, 0), (-7, 0)).poly(BOOT, (3, -6), (7, -6), (9, 0), (3, 0))
    f.poly('r', (-2, -29), (4, -28), (4, -25), (-2, -25))
    f.poly(COAT, (-7, -26), (9, -26), (9, -22), (6, -15), (10, -4), (2, -5), (1, -7), (0, -5), (-8, -4), (-4, -15), (-7, -22))
    f.limb(COAT, 4, (-7, -24), (-14, -23)).limb(COAT, 3.6, (-14, -25), (-12, -33), (-6, -38)).blob(SKIN, -3, -38, 2)
    f.limb(COAT, 4, (9, -24), (16, -23)).limb(COAT, 3.6, (18, -26), (12, -31)).blob(SKIN, 10, -31, 2)
    return f.cell()
def shown():                           # the player holds it up to him
    c = player('carry', 'left', 0); px = dict(c.px)
    for (x, y), v in ink({(x, y - 45): v for (x, y), v in head_right().px.items() if y > 4}).items(): px[-x, y] = v
    return Cell(px)
K = lambda c: c.flat()
sheet(__file__, [(player('idle', 'down'), 14), (K(down()), 52), (K(right()), 110), (K(windup()), 170), (K(chop()), 225),
    (K(bowl()), 288), (K(grass()), 326), (K(feel()), 366), (shown(), 398), (down(), 442), (right(), 500)], 530, 60, 50)
