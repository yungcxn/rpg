from paint import *
# the coat: an open patched coat full of wind, straw ribs on a pole in it; it fills, lifts, then lets the air go
LIGHT = {'1': 'rrooorrr'}
DY = [0, 0, -1, -2, -2, -1, -1, 0]
FILL = [0, .5, 1, 1, .6, 0, -.6, -.6]
ST = ('s', 'o', 'u'); SD = ('o', 'u', 'u'); WD = ('o', 'u', 'w'); RD = ('r', 'r', 'w'); IR = ('W', 'y', 'b')
FACE = '''
.ss........
.sssso.....
...sssooo..
..ssssssou.
.sssssssouw
.skksssskkw
skkkksskkkw
skk1kskk1kw
skkkksskkkw
.skkssssko.
.ssssssoou.
.skksskkou.
.kkkkkkkkk.
..sksskoou.
...sssoow..
'''
FACE_R = '''
ss..........
.ssso.......
..sssoos....
.wuuossss...
wuuoosssss..
wuuosssskks.
wuuosskkkks.
wuuoskkk1ks.
wuuooskkkss.
.wuuoossssss
.wuuooksskss
..wuukkkkkkk
..wuuokssks.
...wuuoss...
'''
def draw(face, lv):
    d = face == 'down'
    def f(c, i):
        y = DY[i]; yh = DY[(i - 1) % 8]; w = FILL[i]; w2 = FILL[(i - 1) % 8]
        if d:
            X = lambda pts, k=0: [(32 + (x - 32) * ((.85, .76, .72)[lv - 1] + .035 * w), 41 - (42 - py) * .93 + y - (abs(x - 32) / 19) * w * 1.0) for x, py in pts]
            S = lambda pts: [(64 - x, q) for x, q in pts][::-1]
            half = [(29, 19), (21, 20)] + {1: [(11, 23), (14, 30), (17, 38), (25, 38), (32, 42)],
                    2: [(9, 22), (13, 29), (13, 35), (20, 36), (22, 41), (27, 39), (32, 42)],
                    3: [(16, 21), (6, 17), (12, 26), (9, 33), (17, 34), (17, 41), (24, 37), (27, 42), (32, 40)]}[lv]
            tails = {1: [], 2: [((10, 24), (8, 29), (10, 34), (7, 39))], 3: [((7, 19), (5, 25), (7, 31), (4, 38))]}[lv]
            for k, p in enumerate(tails):
                c.rib(X(p), (2.4, 3, 3), RD, amp=1.6, i=i, phase=k * .2, fork=3); c.rib(X([(64 - x, q) for x, q in p]), (2.4, 3, 3), RD, amp=-1.6, i=i, phase=k * .2 + .1, fork=3)
            RIBS = (((31, 25), (25, 23), (19, 28)), ((31, 29), (26, 28), (22, 33)), ((31, 33), (28, 32), (25, 37)))
            m = c.poly(X(half + S(half)[1:]), 'b')
            c.poly(X([(29, 20), (21, 20), (3, 18), (8, 36), (17, 30), (30, 24)]), 'y', ink=False, inside=m)
            c.poly(X([(36, 24), (47, 28), (62, 20), (62, 44), (32, 44), (41, 36)]), 'n', ink=False, inside=m)
            c.poly(X([(14, 27), (18, 28), (18, 33), (14, 32)]), 'o', inside=m)
            inn = [(31, 20), (25, 22), (18, 26), (20, 31), (24, 35), (28, 38), (32, 39)]
            o = c.poly(X(inn + S(inn)[1:]), 'k')
            c.rib(X([(32, 20), (32, 31), (32, 40)]), (3, 3, 2), ('o', 'u', 'w'), inside=o)
            for q in (((30, 24), (26, 23.3), (20, 27)), ((30, 29), (27, 27.8), (23, 32)), ((30, 33.6), (28, 33), (26, 37))):
                c.rib(X(q), (2.2, 2.2, 1.6), ('s', 's', 'o'), ink=False, inside=o); c.rib(X([(64 - x, z) for x, z in q]), (2.2, 2.2, 1.6), ('s', 'o', 'u'), ink=False, inside=o)
            for q, t in (([(28, 25), (23, 21), (22, 15), (28, 19)], 'y'), ([(36, 25), (41, 21), (42, 15), (36, 19)], 'n')): c.poly(X(q), t)
            c.put(26, 8 + yh, FACE)
        else:
            X = lambda pts: [(34 + (x - 34) * ((.9, .86, .86)[lv - 1] + (.05 if x < 34 else .02) * w), 41 - (42 - py) * .93 + y - max(0, 30 - x) / 20 * w * 1.2) for x, py in pts]
            for k, p in enumerate({1: [], 2: [((11, 20), (6, 23), (7, 29), (4, 35))], 3: [((11, 17), (4, 21), (6, 28), (3, 35))]}[lv]):
                c.rib(X(p), (2.4, 3, 3), RD, amp=1.6, i=i, phase=k * .2, fork=3)
            o = c.poly(X([(34, 19), (38, 21), (40, 28), (38, 36), (35, 41), (31, 41)]), 'k')
            for q in (((33, 34), (38, 33), (42, 38)), ((33, 28.5), (40, 27.5), (45, 33)), ((34, 23), (40, 22), (46, 27))):
                c.rib(X(q), (3, 3.2, 2), ('s', 's', 'o'))
            c.rib(X([(35, 20), (34, 30), (35, 41.4)]), (3, 3, 2), ('o', 'u', 'w'))
            m = c.poly(X([(37, 19), (29, 18)] + {1: [(20, 19), (12, 21), (14, 27), (11, 34), (19, 36), (22, 41), (30, 41)],
                    2: [(19, 19), (9, 19), (12, 26), (8, 34), (17, 35), (19, 38), (25, 37), (28, 42)],
                    3: [(20, 19), (10, 17), (13, 24), (9, 30), (15, 32), (14, 37), (21, 36), (25, 42), (31, 41)]}[lv] + [(33, 38), (32, 30), (34, 23)]), 'b')
            c.poly(X([(38, 17), (4, 14), (4, 29), (14, 29), (24, 23), (35, 22)]), 'y', ink=False, inside=m)
            c.poly(X([(36, 20), (30, 26), (24, 35), (8, 35), (14, 46), (36, 46)]), 'n', ink=False, inside=m)
            c.poly(X([(22, 31), (27, 30), (28, 36), (23, 37)]), 'o', inside=m)
            c.put(33, 8 + yh, FACE_R)
            c.poly(X([(40, 24), (30, 21), (29, 13), (35, 18), (41, 21)]), 'b')
    return fr(f)
