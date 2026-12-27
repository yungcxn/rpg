# w_crack_shapes.py: the twelve stills of Cracked Air (w_crack.py), each a short scene held at its key frame
from w_crack_glass import *
def on(c, g, back=False): (c.back if back else c.front).append(g)
def chips(c, L): on(c, lambda a, t: splinters(a, c, L))
def look_1():                                        # where his fist last was a crack stands, three pieces of the field in it, and it closes again
    def fn(c, me): q = Scar(me.x + 22, me.y - 12); on(c, lambda a, t: q.draw(a, c, 1, t)); chips(c, [(me.x + 21, me.y + 3, 2, .5)])
    return still(1, 100, fn)
def look_2():                                        # splinters stand on knuckles and forearm, one flashes; a small star pane hangs beside his fist
    def fn(c, me): q = Star(me.x + 24, me.y - 13); on(c, lambda a, t: q.draw(a, c, 1, t)); chips(c, [(me.x + 20, me.y + 6, 2.6, .5)])
    return still(2, 96, fn)
def look_3():                                        # the pieces of one great pane hang round him, three still joined; one is him the wrong way round, one is night
    def fn(c, me): q = Round(); on(c, lambda a, t: q.draw(a, c, me, t), True)
    return still(3, 104, fn)
def a_birth():                                       # his fist has stopped in the air: few long cracks, the field between them in whole pieces from another place, joined to the one before by one seam
    def fn(c, me):
        me.p = P['cross']; me.calm = False; me.gust = (-1, .2); crab(c, 153, 74); x, y = me.x + 27, me.y - 10
        A, B = Broken(rayed(x, y, ((-128, 27), (-62, 30), (-24, 25), (28, 33), (96, 25), (150, 17)), .95, 3, (3,)), 5, reach=14), Broken(rayed(x + 58, y - 17, ((-150, 25), (-75, 26), (-8, 32), (62, 27), (132, 22)), .95, 4, (1,)), 8, reach=12)
        A.face = [1, 0, 2, 0, 1, 2, 0]; B.face = [2, 0, 1, 0, 0, 0]; B.off = [(9, 1), (-9, 4), (9, 9), (-6, 3), (5, -5), (-7, 4)]; S = [(x + 3, y - 2), (x + 14, y - 1), (x + 20, y - 11), (x + 31, y - 7), (x + 38, y - 19), (x + 47, y - 13), (x + 56, y - 17)]
        def g(a, t):
            A.draw(a, c, 1, t); B.draw(a, c, 1, t); seam(a, c, S, t, 0); rays(a, c, x, y, ((-128, 31), (-62, 36), (-24, 27), (28, 39), (96, 28))); hole(a, c, x, y, 6.5, t, 3, 6); hole(a, c, x + 58, y - 17, 4.5, t, 5, 5, .4)
        on(c, g); chips(c, [(92, 84, 3, .4), (104, 80, 2.2, 1), (76, 48, 2.6, 2.4), (112, 88, 2, 0)])
    return still(2, 58, fn)
def a_peak():                                        # the picture falls out: the field and who stood on it go down in shards, night behind
    def fn(c, me):
        me.p = P['jab'].but(hands='palm', lean=.45); me.calm = False; me.gust = (-1.6, .8); me.flare = .8
        F = [crab(c, 100, 60), crab(c, 180, 84), big(c, 142, 78)]
        for q, x, y, r, l in ((big(c, 158, 44), 158, 44, 38, 0), (crab(c, 118, 30), 118, 30, 150, 0)): q.z = 2000; q.turn = r; q.tint = {**{k: 'n' for k in LET[1:]}, 'k': 'y', 'W': 'y', 's': 'b', 'o': 'b', 'y': 'b'}
        def g(a, t):
            snap = a.copy(); x, y = me.hand(1); cells = web(x + 3, y, (20, 42, 66, 94, 128, 170), 13, 21, asp=.9, turn=.1); I = ids(cells); gone = []; r = random.Random(4)
            for n, (k, q) in enumerate(cells.items()):
                X, Y = centre(q); th = abs(math.atan2(Y - y, X - x)); d = math.hypot(X - x, Y - y)
                if th < 1.2 and 3 < d < 134 + 10 * math.sin(k[0] * 5): gone.append((n, k, q))
            hole = np.isin(I, [n for n, _, _ in gone]); me_ = (np.hypot(XX - me.x + 1, (YY - me.y + 13) * .85) < 15 + 4 * noise(XX / 4, YY / 4, 3)) & ~hole; I2 = np.where(hole | me_, -1, I); cracked(a, c, cells, I2, 1, 3, power=4, faces=(0, 0, 0, 0, 0, 1, 2)); night(a, hole, t, c.lit)
            e = hole & ~rolled(hole, 0, 1); a[e | (rolled(e, 0, 1) & hole)] = NUM['b']; e = hole & ~rolled(hole, 1, 0); a[e] = NUM['b']; e = ~hole & (rolled(hole, 0, 1) | rolled(hole, 1, 0) | rolled(hole, 0, -1) | rolled(hole, -1, 0)); a[e] = NUM['W']; c.lit |= e
            body = lambda q, w, h: [(q.x - w * 1.25, q.y - h * .55), (q.x - w * .1, q.y - h * 1.2), (q.x + w * .85, q.y - h * .75), (q.x + w * 1.45, q.y + 5), (q.x - w * .45, q.y + 6)]
            for X, Y, w, z, f in ((84, 32, 6, .3, SKY), (136, 14, 4, 1.2, CLEAR), (186, 34, 5, .5, SKY), (92, 88, 9, 2.6, SKY), (134, 54, 4, 2, CLEAR), (112, 106, 6, .9, CLEAR), (188, 58, 4, 2, SHADE)): shard(a, c, [(X - w, Y - w * .5), (X + w * .5, Y - w * 1.2), (X + w * .8, Y + w * .9)], snap, 0, 0, z, 1, 1, None if f is SKY else f, 2, w - 5)
            for q, dx, dy, z, s, f, b in ((body(F[1], 15, 22), -8, 10, .5, .9, CLEAR, 18), (body(F[0], 15, 23), 2, 8, -.5, 1, CLEAR, 14), (body(F[2], 18, 32), 0, 20, .3, 1.1, CLEAR, -20)): shard(a, c, q, snap, dx, dy, z, s, 1, f, 3, b)
        on(c, g); chips(c, [(74, 40, 3, .4), (88, 58, 2.4, 2), (128, 14, 3, 1), (170, 84, 4, 2.4), (30, 92, 2.6, 0)])
    return still(3, 34, fn)
def a_end():                                         # the night is shut; what fell out sticks in the turf, night in it, the foes still in there
    def fn(c, me):
        me.p = P['guard']; me.calm = False; me.flare = .2; F = [(crab(c, 0, GY), 92, 84, 16, 42, -.16), (crab(c, 0, GY), 124, 64, 15, 38, .12), (big(c, 0, GY), 160, 92, 20, 58, .1)]
        for q in F: q[0].hidden = True
        def g(a, t):
            base = a.copy(); sky = a.copy(); night(sky, np.ones_like(sky, bool), t, seed=11, cloud=.95)
            for q, x, y, w, h, s in sorted(F + [(None, 190, 78, 8, 20, -.3), (None, 70, 98, 7, 16, .3), (None, 118, 99, 7, 14, -.2)], key=lambda e: e[2]):
                p = [(x - w * .5, y + 4), (x - w * .75 + s * h, y - h * .62), (x + w * (.35 if s < 0 else -.45) + s * h, y - h), (x + w * .6 + s * h * .8, y - h * (.8 if s < 0 else .55)), (x + w * .55, y + 4)]; v = sky.copy()
                if q:
                    m = {k: z for k, z in rot(q.cell(), 14 if s < 0 else -12).px.items()}
                    for (i, j), k in m.items():
                        X, Y = round(x + i + s * 14), round(y + j - h * .22)
                        if 0 <= X < W and 0 <= Y < H and k != '.': v[Y, X] = NUM['b' if k == 'k' else k]
                m = (np.abs(XX - x) < w * .9) & (np.abs(YY - y - 2) < 3); a[m & (a == NUM['l'])] = NUM['g']; shard(a, c, p, a, deep=2, band=None, see=v)
                for i in range(-w - 4, w + 5): Y = y + (i * i * 7 % 3); X = int(np.clip(x + i, 0, W - 1)); a[Y + 4:Y + 9, X] = base[Y + 4:Y + 9, X]; a[Y + 1:Y + 9, X] = np.where(base[Y + 1:Y + 9, X] == NUM['k'], NUM['l'], base[Y + 1:Y + 9, X]); a[Y:Y + 2, X] = (NUM['wng'[i % 3]], NUM['g']) if abs(i) <= w * .75 else a[Y:Y + 2, X]
        on(c, g); chips(c, [(84, 94, 3, .3), (140, 80, 2.4, 1), (138, 98, 2.6, 2.4), (172, 98, 3, .1)])
    return still(3, 42, fn)
def b_birth():                                       # he has gone through them: the picture is cut through each foe and does not meet itself any more, and they walk on
    def fn(c, me):
        me.p = P['dash']; me.calm = False; me.gust = (-1.4, 0); L = [(crab(c, 30, GY - 6, lambda: (10, GY - 6)), Slip(-20, 21, 8, 2, 24, 16)), (crab(c, 78, GY + 8, lambda: (10, GY + 8)), Slip(24, 21, 8, 5, 24, 16)), (big(c, 122, GY - 2, lambda: (10, GY - 2)), Slip(-28, 21, 14, 7, 32, 24))]
        def g(a, t):
            for f, q in L: q.draw(a, c, f.x, f.y, 8 if f.big else 6, t)
            for x, y, l in ((50, 81, 7), (59, 83, 4), (99, 83, 6), (142, 81, 7), (103, 81, 2)): trace(a, [(x, y), (x + l, y - l * .15)], 'W', 1, c.lit); trace(a, [(x + 1, y + 1), (x + l - 1, y + 1)], 'n', 1, c.lit)
        on(c, g); chips(c, [(140, 88, 2.6, .2), (96, 60, 2.2, 2.6)])
    return still(1, 168, fn)
def b_peak():                                        # he closes his fist, his back to them: the picture is cut along his way and slides apart, and all of them with it
    def fn(c, me):
        me.p = P['guard'].but(sink=1, lean=.2, near=(8, -5), far=(-5, -5), feet=((-5, 0), (4, 0))); me.calm = False; me.gust = (1.4, 1); me.flare = 1
        S = [(crab(c, 0, GY), 28), (crab(c, 0, GY), 66), (crab(c, 0, GY), 100), (big(c, 0, GY), 140)]; T = -.12; at = lambda x: 76 + (x - 90) * T; w = math.degrees(T)
        for q in S: q[0].hidden = True
        U = [(8, at(8)), (46, at(46) - 2), (82, at(82) + 2), (120, at(120) - 1), (166, at(166))]; up = [(4, 58), (40, 38), (78, 46), (116, 24), (156, 36)]; dn = [(20, 100), (54, 96), (88, 106), (124, 90), (160, 84)]
        G = Broken([[U[i], U[i + 1], up[i + 1], up[i]] for i in range(4)] + [[U[i], U[i + 1], dn[i + 1], dn[i]] for i in range(4)], 6, rim='air'); G.face = [2, 0, 1, 0, 0, 2, 0, 1]; G.off = [(9, -4), (10, 5), (8, 9), (12, -7), (-7, 5), (-9, -3), (-6, 6), (-8, -5)]
        def g(a, t):
            G.draw(a, c, 1, t)
            for x, L, d, s_ in ((45, 25, 2, 7), (90, 27, -2, 3), (135, 24, 1, 5)): needle(a, c, x, at(x) + d, T, L, 5.4, t, s_)
            for q in ([(20, at(20) + 2), (12, at(12) - 1), (4, at(4) + 2), (0, at(0))], [(159, at(159) + 1), (164, at(164) - 2), (170, at(170))], [(66, at(66) + 2), (72, at(72) - 2)], [(111, at(111) - 2), (117, at(117) + 1)]): seam(a, c, q)
            for i, (f, x) in enumerate(S):
                h = -14 if f.big else -8; y = at(x) - h
                for p, X, Y in sorted(pieces(f, [(0, h, w)]), key=lambda e: -e[2]): u = Y < h; z = max(v for _, v in p); blit(a, c, p, x + X + (-9 if u else 5), y + Y + z + (-5 if u else 5), (-9, 7, -6, -8)[i] * u, shade=not u)
        on(c, g); r = random.Random(2); chips(c, [(x + r.uniform(-16, 16), at(x) + r.uniform(-34, -20), r.uniform(2, 4.5), r.uniform(-1.6, -.6)) for x in (28, 66, 100, 140, 146) for _ in range(2)])
    return still(3, 184, fn)
def b_end():                                         # the picture is whole again, they are not: each lies in two halves, the round of the cut is night with a star in it
    def fn(c, me):
        S = [(crab(c, 0, GY), 26, 84, -7, 28, 90, 18), (crab(c, 0, GY), 86, 64, -7, -28, 61, -20), (big(c, 0, GY), 134, 94, -11, -28, 97, 80)]
        for q in S: q[0].hidden = True
        def g(a, t):
            r = random.Random(3)
            for f, x, y, h, dx, y2, deg in S:
                low, up = halves(f, h, 3 if f.big else 2.5); z = 26 if f.big else 19; splinters(a, c, [(x + dx * .4 + r.uniform(-z, z), y + r.uniform(1, 8), r.uniform(1.4, 3.8), r.uniform(-.9, .5)) for _ in range(7)])
                low, up = ({(u - min(p)[0] - (max(p)[0] - min(p)[0]) // 2, v): k for (u, v), k in p.items()} for p in (low, up)); blit(a, c, low, x, y); blit(a, c, {(u, v - h): k for (u, v), k in up.items()}, x + dx, y2, deg)
        on(c, g)
    return still(3, 178, fn)
def slot(a, c, p, u0=0, u1=None):                     # the cut in the turf a pane stands in
    for u in range(round(u0), round(p.w if u1 is None else u1)):
        x, y = map(round, p.at(u, 0)); a[y:y + 2, x] = NUM['n']; a[y + 2, x] = NUM['w' if u % 3 else 'g']
        if u % 5 == 1: a[y + 2:y + 4, x - 1] = NUM['g']
CP = (22, 27, (-118, -52, -8, 38, 96, 158))          # where the pane is struck, and its cracks
def c_birth():                                       # one blow, and the air sets: the pane has its edge and its foot in the ground, the last big pieces still come in
    def fn(c, me):
        me.p = P['jab'].but(hands='palm'); me.calm = False; me.gust = (-1.2, .3); p = Pane(82, 58, 54, 54, .6, 3); crab(c, 172, 88); G = Broken(panes(p, *CP), 5, reach=14); G.face = [1, 0, 2, 0, 0, 0]; off = []
        def g(a, t):
            snap = a.copy(); slot(a, c, p); near = [3, 4, 5, 0]; stood(a, c, p, G, CP[0], CP[1], t, 0, alive=near); S = G.off
            for n, dx, dy, z in ((1, 10, -8, .16), (2, 17, 3, -.14)): q = G.q[n]; o = S[n]; shard(a, c, clip(q, [(82, 0), (82, 111), (136, 111), (136, 0)]) or q, snap, dx, dy, z, .94, face=CLEAR, deep=2, band=None, see=None if n > 9 else FACES[G.face[n]][rolled(snap, round(-o[0]), round(-o[1]))])
            x, y = p.at(CP[0], CP[1]); hole(a, c, x, y, 6, t, 3, 6)
        on(c, g); chips(c, [(72, 92, 3, .5), (92, 98, 2, 2), (146, 20, 3, 1), (150, 46, 4, .3), (144, 104, 2.6, 2.6)])
    return still(1, 62, fn)
def c_peak():                                        # the pane stands: what they threw and what they are sticks in it, he is safe behind
    def fn(c, me):
        me.p = P['crouch'].but(near=(9, -8), far=(8, -10), hands='palm'); me.calm = False; me.gust = (-1, .4); q = crab(c, 143, 86); q.lift = 12; q.turn = -24; q.z = 2000; q.stunned = 99; big(c, 178, 92); p = Pane(76, 56, 60, 54, .6, 3); G = Broken(panes(p, *CP), 5, reach=16); G.face = [0, 1, 0, 2, 0, 0]
        def g(a, t):
            slot(a, c, p); stood(a, c, p, G, CP[0], CP[1], t)
            for i, (u, v) in enumerate(((10, 45), (41, 42), (34, 9))): shot(a, c, *p.at(u, v), i + 2)
        on(c, g); chips(c, [(68, 50, 3, 2.4), (64, 64, 2.4, .4), (92, 94, 3, 1)])
    return still(2, 56, fn)
def c_end():                                         # kicked, it went off with all that stuck in it: its foot still stands in the slot, big pieces lie about, the big one is pinned with three
    def fn(c, me):
        me.p = P['front']; me.calm = False; me.gust = (-1.2, .6); q = big(c, 158, 84); q.turn = 14; q.stunned = 99; d = crab(c, 118, 56); d.stunned = 99; d.turn = 180; d.lift = 3; p = Pane(64, 58, 50, 54, .62, 3)
        def g(a, t):
            snap = a.copy(); slot(a, c, p); at = lambda *q: [p.at(u, v) for u, v in q]; far = lambda o, f=CLEAR: f[rolled(snap, *o)]
            for q, f, o, z in ((at((0, 0), (0, 33), (4, 26), (9, 24), (15, 8), (16, 0)), SKY, (6, 9), -8), (at((16, 0), (15, 8), (20, 5), (26, 0)), CLEAR, (4, 0), None), (at((33, 0), (35, 7), (41, 11), (44, 22), (50, 19), (50, 0)), SHADE, (-9, 7), 2)): shard(a, c, q, a, face=CLEAR, deep=2, band=z, see=far(o, f))
            for q, f, o, z in ((((92, 60), (108, 52), (113, 60), (99, 66)), CLEAR, (14, 6), None), (((112, 100), (134, 95), (142, 103), (121, 108)), SKY, (8, -9), 3), (((172, 60), (186, 50), (190, 66)), SHADE, (5, 9), None), (((180, 96), (196, 92), (190, 101)), CLEAR, (9, 9), None)): shard(a, c, q, a, face=CLEAR, deep=1, band=z, see=far(o, f))
            for q in (((133, 52), (139, 48), (142, 52), (158, 62)), ((126, 68), (131, 62), (133, 66), (157, 71)), ((139, 78), (142, 73), (146, 76), (160, 79))): shard(a, c, q, snap, face=None, deep=1)
        on(c, g); chips(c, [(126, 78, 3.4, .5), (100, 96, 2.4, 2), (150, 96, 3, .1), (178, 82, 3, 1.2), (166, 26, 2.4, .8), (146, 32, 2, 2)])
    return still(2, 46, fn)
SHAPES = {n: (globals()[n], 10) for n in ('look_1', 'look_2', 'look_3', 'a_birth', 'a_peak', 'a_end', 'b_birth', 'b_peak', 'b_end', 'c_birth', 'c_peak', 'c_end')}
