# a crossbar: the pole through both sleeves tips like a scale, the body swings under it from side to side
AFLY = [(0, 0), (1, 0), (1, -1), (1, 0), (0, 0), (-1, 0), (-1, -1), (-1, 0)]
ATIP = [0, 1, 1, 1, 0, -1, -1, -1]; AHEAD = [0, 0, -1, -1, 0, 0, 1, 1]; ARAG = [1, 1, 0, -1, -1, -1, 0, 1]
OC = 'oou'
def set_a(F, f, L, i):
    fl = AFLY[i]; t = ATIP[i]; r = ARAG[i]; q = L == 3
    n = 0
    if f == 'down':
        lp, rp = (17, 23 + t), (47, 28 - t)
        for (x, y), s in ((lp, -1), (rp, 1)):
            if q: F.put(rag(x, y, x + 9 * s, y - s * .8, 4, 3, 'Wyb', end='point'), at=fl)
            else:
                F.put(rag(x, y, x + 4 * s, y - s * .4, 3, 3, 'uww'), at=fl)
                F.each(rag(x, y - 1, x + 2 * s, y - 4, 2.6, 2.4, 'ssu', end='point'), rag(x, y + 1, x + 2.4 * s, y + 5, 2.6, 2.4, 'ssu', end='point'), at=fl)
            if L > 1:
                x0 = x - 1.6 * s * 1; s0 = 'slant' if s < 0 else 'back'
                if q: F.put(rag(x0 - 4 * s, y + 2, x0 - 4 * s + r, y + 8, 4, 4, 'ipp' if s < 0 else 'ppn', end=s0), at=fl)
                F.put(rag(x0, y + 1, x0 + s + r, y + 8 + n, 5, 5.4, 'rrw', end=s0), at=fl)
        F.put(rag(31, 26, 17, 23 + t, 6, 6, 'oou'), at=fl)
        F.put(rag(33, 26, 47, 28 - t, 6, 6, 'ouw'), at=fl)
        F.put(line([(19, 21 + t), (19, 26 + t)], 'w'), line([(45, 26 - t), (45, 31 - t)], 'k'), at=fl, only=True)
        for x0, x1, y1, tn, e in ((28, 26, 37, 'oou', 'slant'), (36, 38, 37, 'ouw', 'back'), (32, 32, 41, 'oou', 'slant')):
            F.put(rag(x0, 30, x1 + r, y1, 5, 5.4, tn, end=e), at=fl)
        F.put(blob([(27, 22), (37, 22), (38, 26), (37, 34), (32, 35), (27, 34), (26, 26)], OC, 1, 4), at=fl)
        F.put(line([(32, 27), (32, 34)], 'w'), at=fl, only=True)
        F.put(rows(33, 30, ['ybb', 'bbb', 'bbn']), at=fl)
        F.put(rows(26, 25, ['.rrrrrrrrrww.', 'rrrrrrrrrrrww', 'rrrrrrrrrrwww', '..rrrrrrrww..']), at=fl)
        at = (27 + fl[0] + AHEAD[i], 16 + fl[1])
        k = head(F, 'A', at); F.put(rows(at[0] - 4, at[1] - 6, heads.HAT)); return at, k
    # right: the same pole seen from the side, near end low in front, far end behind the chest
    lp, rp = (19, 30 + t), (45, 26 - t)
    if q: F.put(rag(rp[0], rp[1], 54, 24.6 - t, 4, 3, 'yyb', end='point'), at=fl)
    else: F.put(rag(rp[0], rp[1], 48, 25.6 - t, 3, 3, 'uww'), at=fl)
    if L > 1: F.put(rag(45, 27 - t, 46 + r, 34 - t, 5, 5, 'rrw', end='back'), at=fl)
    F.put(rag(36, 27, 45, 26 - t, 5, 5, 'uww'), at=fl)
    for x0, x1, y1, tn, e in ((29, 22, 37, 'uuw', 'slant'), (35, 34, 38, 'uww', 'back'), (32, 28, 41, 'oou', 'slant')):
        F.put(rag(x0, 31, x1 + r, y1, 5, 5.4, tn, end=e), at=fl)
    F.put(blob([(29, 22), (36, 22), (38, 26), (37, 34), (32, 35), (28, 34), (27, 26)], 'uuw', 1, 3), at=fl)
    F.put(rows(28, 25, ['.rrrrrrrww.', 'rrrrrrrrrww', '.rrrrrrrww.']), at=fl)
    if q: F.put(rag(lp[0], lp[1], 9, 32 + t, 4, 3, 'Wyb', end='point'), at=fl)
    else:
        F.put(rag(lp[0], lp[1], 14.6, 30.8 + t, 3, 3, 'uww'), at=fl)
        F.each(rag(19, 29 + t, 16, 26 + t, 2.6, 2.4, 'ssu', end='point'), rag(19, 31 + t, 17, 36 + t, 2.6, 2.4, 'ssu', end='point'), at=fl)
    if L > 1:
        if q: F.put(rag(25, 31 + t, 23.4 + r, 36 + t, 4, 4, 'ipp', end='slant'), at=fl)
        F.put(rag(21, 31 + t, 18.6 + r, 36 + t, 5, 5.4, 'rrw', end='slant'), at=fl)
    F.put(rag(33, 27.4, 19, 30 + t, 6, 6.4, 'oou'), at=fl)
    F.put(line([(21, 27 + t), (21, 33 + t)], 'w'), at=fl, only=True)
    F.put(rows(26, 27, ['yyb', 'bbb', 'bbn']), at=fl)
    at = (30 + fl[0] + AHEAD[i], 16 + fl[1])
    k = head(F, 'AR', at); F.put(rows(at[0] - 4, at[1] - 6, heads.HATR)); return at, k
