# b swift: a wing is one crescent that ends in a cut point; the body hangs under it and tips on the wind. glides, then dips
BFLY = [(0, 0), (0, -1), (1, -1), (1, -1), (0, -1), (0, 1), (-1, 1), (0, 1)]
BWNG = [0, 0, 0, 1, 1, 0, -1, -1]; BHEAD = [0, 0, 0, 0, 0, 0, 1, 0]; BTAIL = [0, 0, -1, -1, 0, 1, 1, 0]; BTIP = [0, 1, 1, 0, 0, -1, -1, 0]
RD, BL, NV, ST = 'rrw', 'ybn', 'bbn', 'ssu'
def set_b(F, f, L, i):
    fl = BFLY[i]; w = (fl[0], fl[1] + BWNG[i]); t = BTAIL[i]; tp = BTIP[i]
    if f == 'down':
        for side in (-1, 1):
            left = side < 0; m = (lambda x: x) if left else (lambda x: 64 - x); X = lambda *q: [(m(a[0]), *a[1:]) for a in q]
            tn = BL if left else NV
            if L > 1:
                n = 0
                for x0, y0, x1, y1, c in ((27, 23, 23.8, 34.6 + n, RD), (21, 25, 17.8, 35 + n / 2, tn)):
                    F.put(rag(m(x0), y0, m(x1) + tp, y1, 4, 4.4, c, end='slant' if left else 'back'), at=w)
            tip = (13, 37, 1) if L < 3 else (13, 33, 1)
            out = X((32, 20), (25, 19), (18.6, 22), (14.6, 28), tip, (18, 31.6), (22, 28.2), (27, 26.2), (32, 26))
            lin = X((32, 23.6), (26, 23.4), (21, 25.6), (17, 30), tip, (18, 32), (22, 29.2), (27, 27.2), (32, 27))
            F.put({**blob(out, tn, 1 if left else 0, 1 if left else 2), **blob(lin, RD if left else 'rww', 1, 1)}, at=w)
            if L == 3:
                F.put(blob(X((13, 27, 1), (17.4, 30, 1), (15, 34), (12.4, 36.4), (8, 38.4, 1), (10.8, 34.6), (12.6, 31)), 'Wyb' if left else 'Wyb', 1, 1), at=w)
        for x1, tn in ((25, BL), (39, 'bnn')):
            F.put(rag(32, 29, x1 + (t if x1 < 32 else -t), 42, 6, 5, tn, end='point'), at=fl)
        F.put(blob([(28, 21), (36, 21), (36.6, 27), (35, 32), (32, 34), (30, 32), (28, 27)], BL, 1, 3), at=fl)
        F.put(rows(33, 28, ['ooo', 'oou', 'oou']), at=fl)
        F.put(rag(28.6, 25, 35.6, 25, 3, 3, 'rrw'), at=fl)
        at = (28 + fl[0], 11 + fl[1] + BHEAD[i])
        return at, head(F, 'B', at)
    # right: chest and head forward, the near wing one scythe over the trunk
    fl = (fl[0] + 5, fl[1]); w = (w[0] + 5, w[1])
    for x1, y1, tn in ((14, 39 - t, 'bnn'), (24, 42.4, BL)):
        F.put(rag(29, 33, x1, y1, 5, 4.4, tn, end='point'), at=fl)
    F.put(blob([(34, 23), (40, 24), (41, 28), (37, 34), (31, 38), (26, 36), (29, 29)], BL, 1, 3), at=fl)
    F.put(rag(35, 26.6, 41, 25, 3, 3, 'rrw'), at=fl)
    if L > 1:
        n = 0
        for x0, y0, x1, y1, c in ((29, 28, 22.6, 33.6 + n, RD), (23, 27, 14.6, 32.6 + n, BL), (17, 25, 6, 32 + n, RD)):
            F.put(rag(x0, y0, x1 - tp, y1, 4.4, 4.4, c, end='slant'), at=w)
    tip = (9, 35, 1) if L < 3 else (9, 33, 1)
    out = [(37, 24), (31, 19.6), (23, 19), (15, 23), (10, 29), tip, (14, 31), (20, 28), (27, 28), (34, 31.6), (37, 29)]
    lin = [(36, 27), (29, 24.6), (22, 24.4), (16, 27), (11.6, 31.6), tip, (14, 32), (20, 29.4), (27, 29.4), (34, 32.6), (37, 30)]
    F.put({**blob(out, 'ybb', 2, 0), **blob(lin, RD, 0, 1)}, at=w)
    if L == 3:
        F.put(blob([(14.4, 21, 1), (17.4, 28.4, 1), (13.4, 30.6), (7, 34), (0, 38, 1), (2, 32), (7, 25.6)], 'Wyb', 1, 2), at=w)
    at = (33 + fl[0], 12 + fl[1] + BHEAD[i])
    return at, head(F, 'BR', at)
