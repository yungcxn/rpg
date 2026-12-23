# d strawclaw: the straw arm is too heavy, it drags him down and he heaves it up again
DFLY = [(0, 0), (0, 1), (0, 1), (0, 1), (0, 0), (0, -1), (0, -1), (0, 0)]
DARM = [(0, 0), (0, 0), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (0, 0)]; DHEAD = [0, 0, 1, 1, 0, 0, -1, -1]; DTAIL = [0, 0, 1, 1, 0, 0, -1, -1]
O, R = 'sou', 'rrw'
def set_d(F, f, L, i):
    fl = DFLY[i]; q = L == 3; m = DARM[i]; ar = (fl[0] + m[0], fl[1] + m[1]); t = DTAIL[i]; g = 2 * q; e = L > 1
    tip = dict(tip=('WWy', 5)) if q else {}; bd = 'rrw' if not q else 'ybn'
    def claw(st, x0, x1, y, h):
        g = {}
        P = Frame()
        for a in st: P.put(rag(*a[:6], O, end='point', bend=a[6], **tip))
        band = {(x, y + j): bd[0] if x < x0 + (x1 - x0) * .4 else bd[1] if x < x0 + (x1 - x0) * .75 else bd[2] for x in range(x0, x1 + 1) for j in range(h)}
        P.put({k: c for k, c in band.items() if k in P.p}, ink=False)
        for x in range(x0, x1 + 1):
            for k in ((x, y - 1), (x, y + h)):
                if k in P.p: P.p[k] = 'k'
        F.put(P.p, at=ar)
    if f == 'down':
        for a, tn in (((30, 28, 27 + t, 39, 5, 5), R), ((36, 28, 38 + t, 39, 5, 5), 'ppn'), ((33, 28, 33 + t, 43, 6, 5.4), R)):
            F.put(rag(*a, tn, end='slant'), at=fl)
        F.each(rag(43, 31, 41, 38, 2.6, 2.6, O, end='point'), rag(44, 31, 45, 38, 2.6, 2.6, 'suu', end='point'), at=(fl[0], fl[1] - m[1]))
        F.put(rag(38, 24, 44, 32, 5.4, 5, 'rrw', bend=-1), at=(fl[0], fl[1]))
        F.put(blob([(28, 21), (37, 21), (39, 25), (37.6, 32), (33, 34), (28, 32), (26, 26)], R, 1, 2), at=fl)
        F.put(line([(33, 26), (33, 33)], 'w'), at=fl, only=True)
        if e: F.each(rag(24, 25, 13 - g, 20 - g / 2, 4 + g / 4, 3.6, O, end='point'), rag(22, 28, 11 - g, 27, 4, 3.6, O, end='point'), *([rag(26, 23, 18, 15, 4, 3.6, O, end='point')] if q else []), at=ar)
        claw([(29, 23, 27, 40, 4.4, 4.4, 1), (26, 22, 13 - g / 2, 38, 4.6, 4.8, 2), (28, 22, 20, 41, 5, 5, 2)], 12, 29, 31 - e, 1 + 2 * e)
        at = (28 + fl[0], 17 + fl[1] + DHEAD[i]); x, y = at
        F.each(rag(x + 7, y + 6, x + 15, y + 4, 4, 3.6, 'uuw', end='point'), rag(x + 3, y + 6, x - 5, y + 3, 4, 3.6, 'soo', end='point'), rag(x + 7, y + 4, x + 12, y - 2, 4, 3.6, 'ouu', end='point'), rag(x + 3, y + 4, x - 1, y - 3, 4, 3.6, 'sso', end='point'), rag(x + 5, y + 3, x + 6, y - 5, 4.4, 4, 'soo', end='point'))
        return at, head(F, 'D', at)
    # right: the coat blows back, the claw hangs from the shoulder over the trunk
    for a, tn in (((31, 29, 15 + t, 36, 6, 5), R), ((33, 30, 21 + t, 41, 6, 5), 'ppn'), ((36, 28, 35 + t, 38, 5, 5), R)):
        F.put(rag(*a, tn, end='slant'), at=fl)
    F.put(blob([(29, 21), (37, 21), (41, 25), (40, 32), (35, 36), (28, 36), (25, 32), (26, 25)], R, 1, 1), at=fl)
    if e: F.each(rag(30, 26, 18 - g, 20 - g / 2, 4 + g / 4, 3.6, O, end='point'), rag(29, 28, 16 - g, 27, 4, 3.6, O, end='point'), *([rag(32, 24, 24, 16, 4, 3.6, O, end='point')] if q else []), at=ar)
    claw([(32, 24, 40.6, 40, 4.6, 4.6, 1.8), (29.6, 24, 25, 41, 4.6, 4.6, 1.4), (31, 24, 31.4, 43, 5, 5, 1.4)], 22, 37, 32 - e, 1 + 2 * e)
    at = (32 + fl[0], 17 + fl[1] + DHEAD[i]); x, y = at
    F.each(rag(x + 3, y + 7, x - 6, y + 6, 4, 3.6, 'ouu', end='point'), rag(x + 8, y + 3, x + 9, y - 4, 4, 3.4, 'ouu', end='point'), rag(x + 3, y + 4, x - 6, y - 1, 4, 3.6, 'soo', end='point'), rag(x + 5, y + 3, x + 1, y - 5, 4.4, 4, 'soo', end='point'))
    return at, head(F, 'DR', at)
