from pen import *
# n shade, u back, s belly and jaw line, w deep; the head is a third of it
def scutes(p, pts):
    for x, y in pts: p.poly('w', (x - 2, y + 2), (x + .5, y - 2), (x + 3, y + 2))
def leg(p, c, x, y, dx, h=5):
    p.tube(c, (x, y, 2.3), (x + dx, y + h - 2, 1.7)); p.poly(c, (x + dx - 2, y + h - 2), (x + dx + 3, y + h - 2), (x + dx + 5, y + h), (x + dx - 2, y + h))
def right():     # lies in wait: one long low line, the tail tip up, teeth outside the lip
    p = Pen(76, 30)
    leg(p, 'w', 23, 18, -3, 6); leg(p, 'w', 41, 18, 2, 6)
    p.tube('u', (2, 10, 1), (6, 14, 1.8), (13, 16.5, 2.8), (21, 16, 4), (30, 15.5, 4.6), (39, 16, 4.2)); scutes(p, ((8, 12), (13, 12), (19, 11), (25, 10), (31, 10), (37, 11)))
    p.tube('s', (14, 20, 1), (24, 20, 1.4), (38, 20, 1.6), (46, 19, 1.4), n=20)
    leg(p, 'u', 18, 19, -3, 6); leg(p, 'u', 37, 19, 3, 6)
    p.poly('u', (39, 11), (44, 10), (45, 7), (49, 7), (51, 11), (59, 14), (64, 14), (65, 12), (69, 12), (71, 14), (71, 17), (42, 18))
    p.poly('s', (43, 17), (70, 17), (69, 20), (48, 21), (42, 20))
    for x in (52, 58, 64): p.row(x, 17, 'WWW'); p.row(x, 18, 'WW')
    p.px(47, 9, 'o')
    return p.cell(34, 24)
def back(p):     # tail, trunk and the four splayed legs, running up the picture
    p.tube('u', (28, 1, 1), (31, 6, 1.8), (28, 12, 2.6), (23, 17, 4), (21, 24, 6.4), (21, 31, 6), (21, 36, 5))
    for m in (1, -1):
        f = lambda x: 21.5 + m * x
        p.tube('u', (f(5), 22, 2.2), (f(10), 21, 2), (f(12), 25, 1.6)); p.tube('u', (f(5), 32, 2.2), (f(11), 32, 2), (f(12), 37, 1.8))
        p.poly('u', (f(10), 25), (f(15), 25), (f(16), 28), (f(10), 28)); p.poly('u', (f(9), 37), (f(15), 37), (f(16), 40), (f(9), 40))
    for y, x in ((9, 30), (14, 26), (19, 22), (24, 21), (29, 21)): p.poly('w', (x - 1.5, y), (x + .5, y - 2), (x + 2.5, y), (x + .5, y + 3))
def down():      # from the front: the snout at the bottom, back and tail run away up the picture
    p = Pen(50, 66); back(p)
    p.poly('u', (15, 35), (28, 35), (29, 41), (26, 46), (25, 53), (27, 55), (27, 59), (25, 61), (18, 61), (16, 59), (16, 55), (18, 53), (17, 46), (14, 41))
    p.poly('u', (13, 37), (18, 35), (18, 41), (14, 42)); p.poly('u', (25, 35), (30, 37), (29, 42), (25, 41)); p.px(15, 39, 'o'); p.px(27, 39, 'o')
    for y in (46, 51): p.row(15, y, 'WWW'); p.row(16, y + 1, 'WW'); p.row(25, y, 'WWW'); p.row(25, y + 1, 'WW')
    p.row(18, 57, 'nn'); p.row(18, 58, 'nn'); p.row(23, 57, 'nn'); p.row(23, 58, 'nn')
    return p.cell(21, 61)
def gape_down():  # wide, from the front: the upper jaw stands up over the back, one red pit framed by teeth
    p = Pen(50, 66); back(p); n = lambda *q: [(21.5 + (x - 21.5) * .76, y) for x, y in q]
    p.poly('s', *n((6, 38), (37, 38), (33, 50), (28, 59), (24, 63), (19, 63), (15, 59), (10, 50)))
    p.poly('u', *n((6, 41), (8, 33), (13, 24), (15, 18), (28, 18), (30, 24), (35, 33), (37, 41), (30, 39), (22, 36), (13, 39)))
    p.poly('r', *n((11, 38), (16, 27), (19, 22), (24, 22), (27, 27), (32, 38), (29, 49), (25, 57), (23, 60), (20, 60), (18, 57), (14, 49)))
    p.poly('w', *n((13, 38), (17, 34), (26, 34), (30, 38), (26, 43), (17, 43))); p.row(18, 19, 'nn'); p.row(23, 19, 'nn')
    p.px(12, 36, 'o'); p.px(30, 36, 'o')
    for x, y in ((17, 25), (15, 31), (15, 46), (17, 53)): p.row(x, y, 'WW'); p.row(x, y + 1, 'WWW'); p.row(41 - x, y, 'WW'); p.row(40 - x, y + 1, 'WWW')
    return p.cell(21, 62)
def gape():      # wide: the fore body pushed up, the upper jaw stands up, red throat
    p = Pen(76, 42)
    leg(p, 'w', 22, 30, -3, 6); leg(p, 'w', 41, 28, 3, 8)
    p.tube('u', (1, 32, 1), (7, 33, 1.8), (14, 30, 3.2), (22, 27, 4.8), (31, 25, 5.4), (40, 22, 5.2)); scutes(p, ((9, 28), (14, 25), (20, 21), (26, 19), (32, 17), (38, 15)))
    p.tube('s', (15, 32, 1), (25, 32, 1.4), (38, 29, 1.6), (45, 26, 1.4), n=20)
    leg(p, 'u', 17, 31, -3, 5); leg(p, 'u', 37, 28, 2, 8)
    p.poly('r', (43, 20), (51, 12), (55, 18), (56, 28), (48, 28))
    p.poly('u', (40, 16), (42, 13), (43, 9), (47, 9), (49, 11), (56, 2), (59, 0), (63, 2), (62, 6), (50, 20), (44, 24))
    p.poly('s', (43, 23), (50, 25), (66, 29), (67, 32), (62, 33), (48, 30), (42, 27))
    for x, y in ((54, 15), (58, 10)): p.poly('W', (x - 1, y), (x + 2, y - 3), (x + 3, y + 2))
    for x, y in ((55, 27), (61, 28)): p.poly('W', (x, y), (x + 3, y + 1), (x + 2, y - 4))
    p.px(45, 11, 'o')
    return p.cell(34, 36)
def slammed():   # beaten shut: chin driven into the ground, rump and tail thrown up behind
    p = Pen(76, 42)
    leg(p, 'w', 24, 26, -1, 10); leg(p, 'w', 43, 30, 5, 6)
    p.tube('u', (8, 2, 1), (4, 8, 1.8), (6, 15, 3), (15, 20, 4.4), (26, 22, 5.4), (36, 26, 5)); scutes(p, ((14, 13), (20, 14), (26, 15), (32, 18)))
    p.tube('s', (14, 25, 1.2), (24, 28, 1.4), (34, 32, 1.4), n=20)
    leg(p, 'u', 19, 25, -3, 11); leg(p, 'u', 38, 31, 5, 5)
    p.poly('u', (36, 21), (42, 20), (43, 17), (47, 18), (49, 23), (57, 28), (60, 26), (64, 28), (66, 33), (40, 33))
    p.poly('s', (40, 32), (65, 33), (65, 36), (44, 36))
    for x in (50, 55, 60): p.row(x, 32, 'WWW'); p.row(x, 33, 'WW')
    p.px(45, 20, 'o')
    return p.cell(34, 36)
def bow():       # the tail is coming: the whole animal bent, head and tail tip on the same side
    p = Pen(66, 44)
    p.tube('w', (32, 11, 2), (30, 5, 1.8)); p.poly('w', (28, 5), (32, 5), (35, 2), (28, 2))
    p.tube('u', (16, 25, 2.4), (8, 25, 2), (5, 30, 1.7)); p.poly('u', (3, 30), (7, 30), (10, 33), (3, 33))
    p.tube('u', (40, 14, 5), (30, 14, 5.6), (21, 19, 6), (18, 27, 5), (24, 35, 3.8), (35, 38, 3), (46, 36, 2), (54, 30, 1)); 
    for x, y in ((38, 12), (31, 12), (24, 15), (19, 20), (17, 27), (22, 34), (30, 37), (38, 37)): p.poly('w', (x - 1.5, y + .5), (x + .5, y - 1.5), (x + 2.5, y + .5), (x + .5, y + 3))
    leg(p, 'u', 38, 18, 2, 7); leg(p, 'u', 26, 24, 3, 6)
    p.poly('u', (38, 8), (43, 8), (44, 5), (48, 6), (49, 10), (57, 13), (60, 11), (64, 13), (64, 18), (42, 20), (38, 19))
    p.poly('s', (42, 18), (64, 17), (63, 20), (44, 22))
    for x in (50, 56): p.row(x, 17, 'WWW'); p.row(x, 18, 'WW')
    p.px(46, 8, 'o')
    return p.cell(30, 41)
def belly():     # gives up: on its back, pale belly up, four legs in the air, jaw thrown back
    p = Pen(76, 34)
    p.tube('u', (1, 24, 1), (8, 25, 1.8), (15, 23, 3), (22, 20, 4.8), (32, 19, 6), (41, 20, 5))
    p.tube('s', (6, 23, 1), (15, 20, 2), (23, 17, 3.8), (32, 16, 4.6), (41, 18, 3.6), (45, 20, 2.6))
    for c, x, dx in (('w', 23, 2), ('w', 44, 2), ('u', 15, -2), ('u', 36, -2)):   # limp, bent at the wrist
        p.tube(c, (x, 15, 2.4), (x + dx, 8, 1.7)); p.poly(c, (x + dx - 2, 8), (x + dx - 2, 5), (x + dx + 4, 5), (x + dx + 4, 8), (x + dx, 7))
    p.poly('s', (43, 16), (67, 19), (68, 21), (44, 23)); p.poly('u', (43, 22), (68, 21), (68, 25), (62, 26), (54, 25), (48, 27), (43, 26))
    for x in (52, 57, 62): p.row(x, 21, 'WW'); p.row(x, 22, 'WWW')
    return p.cell(34, 26)
def eyes():      # all that shows in the water: brows, nose, a line of back
    p = Pen(60, 14)
    p.poly('u', (30, 10), (32, 5), (36, 5), (38, 10)); p.poly('u', (48, 10), (50, 7), (54, 7), (55, 10)); p.px(35, 7, 'o')
    for x in (6, 12, 18): p.poly('w', (x, 10), (x + 2.5, 6), (x + 5, 10))
    return p.cell(28, 10)
if __name__ == '__main__':
    r, d, g, s, b, v, f = right(), down(), gape(), slammed(), bow(), belly(), gape_down()
    P = player('idle', 'down')
    rows = [(P, 14, 40, 'col'), (r, 66, 40, 'ink'), (d, 128, 68, 'ink'), (f, 172, 68, 'ink'), (r, 228, 40, 'col'), (d, 290, 68, 'col'), (f, 334, 68, 'col'),
            (g, 40, 112, 'ink'), (s, 124, 112, 'ink'), (b, 210, 114, 'ink'), (v, 290, 110, 'ink'),
            (g, 40, 158, 'col'), (s, 124, 158, 'col'), (b, 210, 162, 'col'), (v, 290, 156, 'col')]
    sheet(__file__, 0, 360, 168, rows)
