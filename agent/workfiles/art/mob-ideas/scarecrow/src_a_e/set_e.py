# e dangler: he hangs still from the yoke, then a jerk runs through him and the arms swing out of step
EFLY = [(0, 0), (0, 0), (0, 0), (0, 0), (0, -2), (0, -1), (0, 0), (0, 1)]
ESW1 = [-1, 0, 1, 1, 0, -1, -2, -2]; ESW2 = [0, 1, 1, 0, -1, -2, -1, 0]; EHEAD = [(0, 0), (0, 0), (0, 0), (0, 0), (0, 1), (-1, 1), (-1, 0), (0, 0)]; ELEG = [0, 0, 1, 1, 0, 0, -1, -1]
def set_e(F, f, L, i):
    fl = EFLY[i]; s1, s2, g = ESW1[i], ESW2[i], ELEG[i]; q = L == 3; h = EHEAD[i]
    def hand(x, y, s):
        y -= 1
        if L == 1: F.put(rag(x, y - 1, x, y + 2, 3, 3, 'orr' if s < 0 else 'rrw'), rag(x - 1.4, y + 2, x - 2.4, y + 5, 2.4, 2.4, 'rrr'), rag(x + 1.4, y + 2, x + 2.4, y + 5, 2.4, 2.4, 'rww'), at=fl); return
        tn = 'sou' if L == 2 else 'Wyb'; k = 6 if L == 2 else 7; b = 0 if L == 2 else .8
        F.each(rag(x + 1, y + 1, x + 3, y + k, 2.6, 2.6, tn, end='point', bend=-b), rag(x - 1, y + 1, x - 3, y + k, 2.6, 2.6, tn, end='point', bend=b), rag(x, y + 1, x, y + k + 1, 2.6, 2.6, tn, end='point'), at=fl)
        F.put(rag(x, y - 1, x, y + 1.4, 4.6, 4.6, 'rrw'), at=fl)
    if f == 'down':
        if q:
            F.put(rag(32, 19, 14, 18.4, 3, 3, 'ouw'), at=fl); F.put(rag(32, 19, 50, 18.4, 3, 3, 'uuw'), at=fl)
            F.put(rag(17.4, 17, 17.4, 20, 3.4, 3.4, 'rrw'), at=fl); F.put(rag(46.6, 17, 46.6, 20, 3.4, 3.4, 'rrw'), at=fl)
        for x0, x1, y1, tn, e in ((30, 29 + g, 44, 'bbn', 'slant'), (34.6, 35.4 + g, 40, 'bnn', 'back')):
            F.put(rag(x0, 32, x1, y1, 4, 4, tn, end=e), at=fl)
        F.put(coat([(28, 21), (36, 21)], [(37, 27), (36.4, 30), (38, 36), (35, 34), (33, 37), (31, 34), (27, 37), (28, 30), (27, 27)], 'ipn', [((32, 30), (31, 34), 'n')], 1, 2), at=fl)
        for s, sw, tn in ((-1, s1, 'ipp'), (1, s2, 'ppn')):
            X = 32 + s * 11.4
            if L > 1:
                F.put(rag(X - s, 22, X + s * 4.4 + sw, 33, 4, 4, 'ybb' if s < 0 else 'bbn', end='slant' if s < 0 else 'back'), at=fl)
            hand(X + sw, 33, s)
            F.put(rag(X, 20, X + sw, 33, 4.4, 4, tn), at=fl)
        F.put(blob([(20, 23), (18.4, 19), (22, 16.4), (32, 17.6), (42, 16.4), (45.6, 19), (44, 23), (38, 22), (32, 24), (26, 22)], 'ipn', 1, 1), at=fl)
        if q: F.put(rag(27, 17.6, 37, 17.6, 2.4, 2.4, 'ouu'), at=fl)
        F.put(rag(32 , 20, 32, 25, 4, 4, 'rrw'), at=fl)
        at = (27 + fl[0] + h[0], 19 + fl[1] + h[1])
        return at, head(F, 'E', at)
    # right: a thin bent back, the head hangs off it, the near arm straight down over the trunk
    for x1, y1, tn in ((26 + g, 40, 'nnn'), (20 + g, 44, 'bbn')):
        F.put(rag(28, 31, x1, y1, 4, 4, tn, end='slant'), at=fl)
    if q:
        F.put(rag(31, 19, 24, 16, 4, 3.4, 'ouw'), at=fl)
    F.put(rag(35, 21, 38, 34 - 2, 3.4, 3, 'nnn'), at=(fl[0] + s2, fl[1]))
    F.put(blob([(29, 17), (36, 18), (39, 22), (35, 25), (33.6, 30), (34, 35), (30, 33), (27, 36), (25, 33), (24.6, 26), (25, 20)], 'ppn', 1, 3), at=fl)
    F.put(rag(36, 20, 40, 24, 4, 3.4, 'rrw'), at=fl)
    if L > 1: F.put(rag(28, 23, 21 + s1, 34 + q, 4, 4.4, 'ybb', end='slant'), at=fl)
    hand(30.6 + s1, 33, -1)
    F.put(rag(30.4, 21, 30.6 + s1, 33, 5, 4, 'iip'), at=fl)
    if q: F.put(rag(28, 18.6, 32.6, 18.6, 3.4, 3.4, 'rrw'), at=fl)
    at = (36 + fl[0] + h[0], 20 + fl[1] + h[1])
    return at, head(F, 'ER', at)
