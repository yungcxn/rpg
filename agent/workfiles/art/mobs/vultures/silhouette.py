from pen import *
def down():      # hunched: two wing wrists as shoulders, the head hung to one side out of the ruff
    p = Pen(32, 30)
    p.line('s', 13, 23, 13, 25); p.line('s', 19, 23, 19, 25); p.row(11, 26, 'sss'); p.row(18, 26, 'sss')
    p.poly('w', (11, 14), (22, 14), (21, 22), (16.5, 24), (12, 22))
    p.poly('n', (8, 19), (9, 15), (12, 12.5), (15, 14), (15, 18), (14, 22), (10, 27), (8, 23))
    p.poly('n', (27, 18), (26, 12), (23, 9), (19, 13), (19, 18), (20, 22), (24, 27), (26, 23))
    p.tube('W', (13, 14, 1.6), (16.5, 16, 2.2), (20, 14, 1.6))
    p.tube('r', (17, 14, 1.5), (18, 9.5, 1.4), (16, 5.5, 1.4), (12, 5, 2.2))
    p.poly('s', (6, 3), (10, 3), (11, 7), (8, 7), (7, 10), (5, 11), (4, 7))
    return p.cell(17, 26)
def right():
    p = Pen(34, 28)
    p.line('s', 12, 19, 12, 22); p.line('s', 15, 18, 15, 22); p.row(11, 23, 'sss'); p.row(15, 23, 'sss')
    p.poly('w', (9, 12), (17, 11), (17, 17), (13, 20), (9, 19))
    p.poly('n', (1, 23), (4, 14), (7, 8), (11, 5), (16, 5), (19, 9), (16, 14), (11, 18), (5, 23), (3, 21))
    p.tube('W', (16, 7, 1.8), (18, 10, 2), (17, 13, 1.7))
    p.tube('r', (19, 11, 1.3), (22, 12.5, 1.3), (24, 10, 1.4), (24, 8, 2))
    p.poly('s', (25, 6), (28, 6), (30, 8), (30, 12), (28, 11), (27, 9), (25, 10))
    return p.cell(14, 23)
def soar_pen():      # from above, flying down the picture: long straight arms, the split ends spread
    p = Pen(58, 30)
    for m in (lambda x: x, lambda x: 50 - x):
        for q in (((25, 19), (17, 20), (11, 18), (10, 11), (17, 11), (25, 9)), ((13, 19), (6, 20), (0, 18), (4, 16), (12, 15)),
                  ((12, 17), (5, 13), (0, 11), (4, 10), (13, 12)), ((11, 14), (7, 7), (5, 3), (9, 5), (17, 12))):
            p.poly('n', *[(m(x), y) for x, y in q])
    p.poly('n', (21, 3), (23, 4), (25, 3), (27, 4), (30, 3), (28, 11), (22, 11)); p.tube('w', (25, 11, 1.8), (25, 17, 2.6))
    p.tube('W', (22.5, 19, 1.6), (27.5, 19, 1.6)); p.tube('r', (25, 20, 1.4), (25, 22, 2)); p.poly('s', (23.5, 23), (26.5, 23), (25.5, 27), (24.5, 27))
    return p
def soar(): return soar_pen().cell(25, 15)
def stoop():     # falls: wrists wide and low, tips and tail shut to a point above, beak first
    p = Pen(26, 40)
    p.poly('n', (12.5, 0), (15, 9), (18, 4), (20, 14), (22, 23), (19, 29), (12.5, 33), (6, 29), (3, 23), (5, 14), (7, 4), (10, 9))
    p.poly('w', (10, 14), (15, 14), (17, 27), (12.5, 31), (8, 27)); p.tube('W', (9, 29, 1.7), (12.5, 31, 2), (16, 29, 1.7))
    p.tube('r', (12.5, 31, 1.4), (12.5, 34, 2)); p.poly('s', (11, 36), (15, 35), (15, 38), (13, 41), (12, 38))
    return p.cell(13, 40)
def land():      # hits: leans back, both feet thrown forward, wings thrown up behind
    p = Pen(50, 44)
    p.poly('n', (24, 24), (20, 12), (15, 9), (10, 12), (9, 18), (14, 28))
    for q in (((20, 14), (14, 11), (15, 5), (19, 0), (19, 6)), ((15, 10), (10, 13), (8, 9), (7, 3), (11, 6)), ((10, 12), (9, 18), (4, 15), (0, 10), (5, 11))): p.poly('n', *q)
    p.poly('n', (24, 22), (26, 13), (30, 11), (33, 13), (28, 19)); p.poly('n', (26, 14), (29, 6), (33, 1), (31, 12)); p.poly('n', (30, 11), (35, 8), (40, 8), (34, 14))
    p.poly('n', (6, 36), (13, 28), (19, 33), (10, 40)); p.tube('n', (22, 23, 4), (17, 31, 4))
    p.tube('w', (23, 24, 3), (20, 31, 3.4)); p.tube('W', (22, 19, 1.8), (26, 21, 2), (26, 24, 1.8))
    p.tube('r', (28, 21, 1.4), (31, 20, 1.4), (33, 20.5, 2.1)); p.poly('s', (34, 18), (38, 19), (39, 25), (37, 24), (35, 23))
    p.tube('w', (23, 32, 2.4), (27, 33, 1.6))
    p.poly('s', (27, 32), (32, 32), (37, 28), (38, 30), (34, 34), (39, 35), (39, 37), (32, 36), (34, 41), (32, 41), (28, 35))
    return p.cell(20, 41)
def tear():      # hauls: feet braced, the neck a rope, one wing up behind against the pull
    p = Pen(48, 40)
    p.poly('n', (20, 23), (18, 13), (14, 10), (9, 13), (8, 19), (12, 26))
    for q in (((19, 14), (13, 12), (12, 6), (14, 1), (17, 7)), ((14, 10), (9, 14), (5, 9), (3, 4), (8, 7)), ((9, 13), (9, 20), (4, 17), (0, 13), (5, 13))): p.poly('n', *q)
    p.line('s', 17, 29, 22, 33); p.line('s', 12, 29, 16, 33); p.row(22, 34, 'sss'); p.row(16, 34, 'sss')
    p.tube('n', (9, 28, 2), (14, 25, 4), (19, 23, 3.4)); p.poly('n', (1, 32), (8, 25), (11, 29), (4, 35))
    p.tube('w', (14, 27, 2.4), (19, 25, 2.4)); p.tube('W', (20, 19, 1.8), (22, 22, 2), (21, 25, 1.7))
    p.tube('r', (23, 22, 1.3), (27, 22, 1.3), (30, 25, 1.4), (32, 27, 2.1))
    p.poly('s', (33, 25), (37, 26), (39, 30), (37, 30), (35, 29), (34, 29)); p.poly('s', (32, 29), (35, 30), (36, 33), (34, 33))
    return p.cell(17, 34)
def shade(a):    # the ground shadow of a wheeling bird, a = way it flies in degrees; half the bird, clean edges
    q = {}; big = soar().px; ca, sa = math.cos(math.radians(a - 90)), math.sin(math.radians(a - 90))
    for y in range(-14, 15):
        for x in range(-14, 15):
            u, w = x * 1.8, y * 2.1; k = (round(u * ca + w * sa), round(-u * sa + w * ca))
            if k in big: q[x, y] = 'g'
    return Cell(q)
if __name__ == '__main__':
    d, r, a, s, l, t = down(), right(), soar(), stoop(), land(), tear()
    P = player('idle', 'down')
    rows = [(P, 16, 40, 'col'), (d, 46, 40, 'ink'), (r, 78, 40, 'ink'), (d, 122, 40, 'col'), (r, 154, 40, 'col'),
            (a, 28, 74, 'ink'), (s, 72, 96, 'ink'), (l, 106, 96, 'ink'), (t, 152, 96, 'ink')]
    # the ring: shadows wheeling on the ground round the one worst off, wide (two thirds of its life), tight (near death)
    for cx, cy, R, n in ((48, 140, 28, 4), (118, 144, 14, 3)):
        for k in range(n):
            an = 20 + 360 / n * k
            rows.append((shade(an + 90), round(cx + R * math.cos(math.radians(an))), round(cy + .75 * R * math.sin(math.radians(an))), 'shade'))
        rows.append((mob('grazer'), cx, cy + 6, 'col'))
    rows += [(t, 200, 166, 'col'), (a, 166, 128, 'col'), (s, 200, 96, 'col')]
    sheet(__file__, 0, 224, 176, rows)
