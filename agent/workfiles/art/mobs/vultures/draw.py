# draw.py: the vultures from the silhouettes' shapes, shaded -> cells.txt; then scene.py
from pen import *
def mir(m, q): return [(2 * m - x, y) for x, y in q]
out = {}
def shade(g):             # light from the upper left on whole edges, dark on the lower right; two px wide clusters
    up = {'n': 'b', 'W': 'W', 'r': 'r', 'w': 'w', 's': 's'}; lo = {'n': 'w', 'W': 'y', 'r': 'w', 's': 'u', 'w': 'w'}; new = {}
    for (x, y), c in g.items():
        a = (x - 1, y - 2) not in g or (x - 2, y - 1) not in g; b = (x + 1, y + 1) not in g and (x + 1, y) not in g or (x, y + 1) not in g and (x + 1, y + 2) not in g
        new[x, y] = up.get(c, c) if a and c == 'n' else lo.get(c, c) if b and c in 'nW' else c
    for _ in range(2):
        for q, c in list(new.items()):
            N = [new.get((q[0] + i, q[1] + j)) for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))]
            if c not in N and c in 'bwny':
                M = [m for m in N if m in tuple('nbw')]
                if M: new[q] = max(sorted(set(M)), key=M.count)
    g.update(new)
def keep(name, p, ax, ay, marks=()):
    shade(p.g)
    for x, y, t in marks: p.row(x, y, t)
    out[name] = (p, ax, ay)
def legs(p, a, b, y0, y1):
    for x in (a, b): p.line('s', x, y0, x, y1); p.row(x - 1, y1 + 1, 'sss')
def front(name, d=0, look=0, blink=False):   # the head sunk between the raised wing shoulders, beak before the ruff
    p = Pen(30, 30); legs(p, 9, 15, 20, 21)
    p.poly('w', (7, 9 + d), (18, 9 + d), (17, 18), (12.5, 21), (8, 18))
    L = [(1, 9 + d), (2, 4 + d), (5, 1 + d), (8, 2 + d), (10, 7 + d), (10, 12 + d), (9, 17), (7, 23), (4, 20), (2, 15)]
    p.poly('n', *L); p.poly('n', *mir(12.5, L))
    p.poly('W', (6, 7 + d), (9, 5 + d), (16, 5 + d), (19, 7 + d), (18, 12 + d), (14.5, 14.5 + d), (10.5, 14.5 + d), (7, 12 + d))
    x = look; k = 'r' if blink else 'k'
    shade(p.g)
    p.tube('r', (12.5 + x, 5.5 + d, 3.4), (12.5 + x, 8 + d, 3)); p.poly('s', (10.5 + x, 9 + d), (14.5 + x, 9 + d), (14.5 + x, 12 + d), (13 + x, 15.5 + d), (11.5 + x, 13 + d)); 
    p.row(10 + x, 10 + d, 'w'); p.row(14 + x, 10 + d, 'w'); p.row(13 + x, 11 + d, 'u'); p.row(13 + x, 12 + d, 'u')
    p.row(10 + x, 7 + d, k); p.row(14 + x, 7 + d, k); p.row(11 + x, 3 + d, 'ii')
    for f in ((4, 13), (5, 14), (5, 15), (20, 13), (19, 14), (19, 15)): p.row(f[0], f[1] + d, 'w')
    out[name] = (p, 13, 22)
HEAD = lambda p, x, y, open_=0: (p.tube('r', (x - .9, y + .2, 2.9), (x - .4, y + .2, 2.9)), p.poly('s', (x + 1.8, y - 2), (x + 5, y - 2), (x + 7.2, y), (x + 7.2, y + 4.4), (x + 5, y + 3.4), (x + 4, y + 2), (x + 1.6, y + 2.4)),
    open_ and p.poly('s', (x, y + 2.4), (x + 3, y + 3), (x + 4, y + 6), (x + 2, y + 5)))
def eye(p, x, y): return [(math.floor(x), math.floor(y) - 1, 'k'), (math.floor(x) + 6, math.floor(y) + 1, 'u'), (math.floor(x) + 6, math.floor(y) + 2, 'u')]
def side(name, d=0, hd=(0, 0), step=0):
    p = Pen(36, 30); p.line('s', 12 + step, 19, 12 + step, 21); p.row(11 + step, 22, 'sss'); p.line('s', 15 - step, 18, 15 - step, 21); p.row(15 - step, 22, 'sss')
    p.poly('w', (9, 12), (17, 11), (17, 17), (13, 20), (9, 19))
    p.poly('n', (1, 23), (4, 14 + d), (7, 8 + d), (11, 5 + d), (16, 5 + d), (19, 9 + d), (16, 14 + d), (11, 18), (5, 23), (3, 21))
    p.tube('W', (16, 7 + d, 1.8), (18, 10 + d, 2.2), (17, 13 + d, 1.7))
    hx, hy = 24 + hd[0], 8 + d + hd[1]
    p.tube('r', (19, 11 + d, 1.4), (22 + hd[0] * .5, 12.5 + d + hd[1] * .4, 1.4), (hx, hy + 2, 1.5)); HEAD(p, hx, hy)
    keep(name, p, 14, 22, [(8, 13 + d, 'w'), (7, 14 + d, 'w'), (7, 15 + d, 'w'), (12, 11 + d, 'w'), (11, 12 + d, 'w'), (10, 13 + d, 'w'), (10, 14 + d, 'w')] + eye(p, hx, hy))
def soar(name='soar'):
    import silhouette as S; q = S.soar_pen(); keep(name, q, 25, 15, [(24, 21, 'k'), (26, 21, 'k')])
def stoop(name, stretch=0):
    p = Pen(30, 60); t = 14 - stretch
    p.poly('n', (12.5, t), (15, 9 + 14), (18, 4 + 14 - stretch * .6), (20, 14 + 14), (22, 23 + 14), (19, 29 + 14), (12.5, 33 + 14), (6, 29 + 14), (3, 23 + 14), (5, 14 + 14), (7, 18 - stretch * .6), (10, 23))
    p.poly('w', (10, 28), (15, 28), (17, 41), (12.5, 45), (8, 41)); p.tube('W', (8.5, 43, 1.7), (12.5, 45, 2), (16.5, 43, 1.7))
    p.tube('r', (12.5, 45, 1.5), (12.5, 48, 2.3)); p.poly('s', (11, 50), (14.6, 49.5), (14.6, 53), (13, 56), (11.6, 53))
    keep(name, p, 13, 55, [(11, 47, 'k'), (14, 47, 'k'), (6, 33, 'w'), (6, 34, 'w'), (7, 35, 'w'), (7, 36, 'w'), (18, 33, 'w'), (18, 34, 'w'), (17, 35, 'w'), (17, 36, 'w')])
def land(name, up=1):     # hits: leans back, feet thrown forward; up 1 wings high, 0 beaten down
    p = Pen(56, 50); 
    if up:
        p.poly('n', (24, 24), (20, 12), (15, 9), (10, 12), (9, 18), (14, 28))
        for q in (((20, 14), (14, 11), (15, 5), (19, 0), (19, 6)), ((15, 10), (10, 13), (8, 9), (7, 3), (11, 6)), ((10, 12), (9, 18), (4, 15), (0, 10), (5, 11))): p.poly('n', *q)
        p.poly('n', (24, 22), (26, 13), (30, 11), (33, 13), (28, 19)); p.poly('n', (26, 14), (29, 6), (33, 1), (31, 12)); p.poly('n', (30, 11), (35, 8), (40, 8), (34, 14))
    else:
        p.poly('n', (24, 19), (16, 17), (9, 20), (7, 26), (12, 28), (20, 27))
        for q in (((12, 18), (5, 19), (0, 25), (4, 25), (10, 26)), ((9, 22), (3, 28), (1, 34), (6, 31), (12, 28)), ((12, 26), (8, 32), (8, 39), (12, 34), (17, 28))): p.poly('n', *q)
        p.poly('n', (24, 20), (32, 22), (37, 27), (34, 31), (28, 27)); p.poly('n', (33, 23), (40, 26), (43, 32), (38, 30), (34, 30))
    p.poly('n', (6, 36), (13, 28), (19, 33), (10, 40)); p.tube('n', (22, 23, 4), (17, 31, 4))
    p.tube('w', (23, 24, 3), (20, 31, 3.4)); p.tube('W', (22, 19, 1.8), (26, 21, 2.2), (26, 24, 1.8))
    p.tube('r', (28, 21, 1.4), (31, 20, 1.5)); HEAD(p, 33, 20)
    p.tube('w', (23, 32, 2.4), (27, 33, 1.6))
    p.poly('s', (27, 32), (32, 32), (37, 28), (38, 30), (34, 34), (39, 35), (39, 37), (32, 36), (34, 41), (32, 41), (28, 35))
    keep(name, p, 20, 41, eye(p, 33, 20) + ([(16, 14, 'w'), (16, 15, 'w'), (17, 16, 'w'), (17, 17, 'w'), (12, 16, 'w'), (13, 17, 'w'), (14, 18, 'w')] if up else []))
def tear(name, k):        # k 0 neck drawn back, 1 stretched out into it, 2 hauling, beak full
    p = Pen(56, 42); o = (0, -1, -2)[k]
    p.poly('n', (20 + o, 23), (18 + o, 13), (14 + o, 10), (9 + o, 13), (8 + o, 19), (12 + o, 26))
    for q in (((19, 14), (13, 12), (12, 6), (14, 1), (17, 7)), ((14, 10), (9, 14), (5, 9), (3, 4), (8, 7)), ((9, 13), (9, 20), (4, 17), (0, 13), (5, 13))): p.poly('n', *[(x + o, y + (4 if k == 1 else 0) * (1 - y / 26)) for x, y in q])
    p.line('s', 17, 29, 22, 33); p.line('s', 12, 29, 16, 33); p.row(22, 34, 'sss'); p.row(16, 34, 'sss')
    p.tube('n', (9 + o, 28, 2), (14 + o, 25, 4), (19 + o, 23, 3.4)); p.poly('n', (1 + o, 32), (8 + o, 25), (11 + o, 29), (4 + o, 35))
    p.tube('w', (14 + o, 27, 2.4), (19 + o, 25, 2.4)); p.tube('W', (20 + o, 19, 1.8), (22 + o, 22, 2.2), (21 + o, 25, 1.7))
    N = [((24, 20), (27, 16)), ((28, 24), (34, 28)), ((27, 23), (30, 25))][k]; (ax, ay), (bx, by) = N
    p.tube('r', (22 + o, 22, 1.4), (ax + o, ay, 1.4), (bx + o, by, 1.6)); HEAD(p, bx + o + 1, by, k < 2)
    M = eye(p, bx + o + 1, by) + [(14 + o, 16, 'w'), (14 + o, 17, 'w'), (15 + o, 18, 'w'), (15 + o, 19, 'w'), (11 + o, 18, 'w'), (12 + o, 19, 'w')]
    if k == 2: M += [(bx + o + 6, by + 4, 'rrr'), (bx + o + 6, by + 5, 'rrr'), (bx + o + 7, by + 6, 'rr'), (bx + o + 7, by + 7, 'r')]
    keep(name, p, 17, 34, M)
def down_(name, d=0):     # torn: on its side, one wing thrown out
    p = Pen(50, 24)
    p.poly('n', (14, 16), (10, 6), (5, 2), (3, 4), (6, 10), (1, 8), (1, 11), (8, 18)); p.tube('n', (8, 18, 2.6), (15, 17, 4.4), (22, 17, 3.6)); p.poly('n', (0, 18), (7, 15), (8, 21), (1, 22))
    p.tube('w', (16, 19, 2.6), (22, 18.5, 2.4)); p.tube('W', (24, 14, 1.8), (25, 17, 2.2), (24, 20, 1.5)); p.tube('r', (26, 18, 1.4), (30, 20 - d, 1.4), (33, 20 - d, 2.2)); p.poly('s', (34, 18 - d), (38, 19 - d), (39, 22), (35, 21))
    p.line('s', 14, 12, 17, 8); p.line('s', 18, 12, 21, 9); p.row(16, 7, 'sss'); p.row(20, 8, 'sss')
    keep(name, p, 18, 21, [(33, 19 - d, 'k'), (15, 16, 'rr'), (14, 17, 'rrrr'), (15, 18, 'rrr')])
def tree():
    p = Pen(70, 70)
    def b(*pts): 
        n = len(p.g); p.tube('u', *pts)
    b((30, 66, 5), (31, 54, 3.8), (29, 40, 3.4), (32, 26, 2.6), (30, 14, 1.8), (33, 4, .9)); b((29, 44, 2.6), (20, 36, 2), (10, 34, 1.7), (3, 28, .9)); b((31, 32, 2.2), (42, 27, 1.8), (53, 27, 1.6), (62, 20, .9)); b((14, 34, 1.3), (11, 27, .9)); b((50, 27, 1.2), (54, 33, .9)); b((31, 18, 1.4), (38, 12, .9)); b((30, 16, 1.2), (24, 9, .9))
    p.poly('u', (20, 69), (27, 60), (34, 60), (42, 69), (35, 67), (30, 69), (26, 67))
    for (x, y) in list(p.g):
        if (x + 1, y) not in p.g or (x + 2, y) not in p.g and (x - 2, y) in p.g or (x, y + 1) not in p.g: p.g[x, y] = 'w'
    for y in (44, 45, 46, 52, 53, 54, 55): p.row(29, y, 'w')
    out['tree'] = (p, 30, 67)
if __name__ == '__main__':
    front('front1'); front('front2', 1); front('front3', 0, 1); front('front4', 0, 0, True)
    side('side1'); side('side2', 1); side('side3', 0, (-1, 3)); side('hop1', 0, (1, 1), 2); side('hop2', 1, (0, 0), -2); side('hurt', 2, (-2, 1), 1)
    soar(); stoop('stoop1'); stoop('stoop2', 9); land('land1'); land('flap', 0); tear('tear1', 0); tear('tear2', 1); tear('tear3', 2); down_('dead1'); down_('dead2', 1); tree()
    with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'cells.txt'), 'w') as f:
        for name, (p, ax, ay) in out.items():
            x0, x1 = min(x for x, _ in p.g), max(x for x, _ in p.g); y0, y1 = min(y for _, y in p.g), max(y for _, y in p.g)
            f.write(f'cell {name} at {ax - x0} {ay - y0}\n' + '\n'.join(''.join(p.g.get((x, y), '.') for x in range(x0, x1 + 1)) for y in range(y0, y1 + 1)) + '\n\n')
    print(len(out), 'cells')
