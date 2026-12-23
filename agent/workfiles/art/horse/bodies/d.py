from h import *
BEATS = dict(neck='0,0 0,0 0,0 0,1 0,1 0,1 0,0 0,0', mane='0,0 0,0 0,0 0,0 1,0 1,0 1,0 0,0', ribs='0,0 0,1 0,1 0,1 0,0 0,0 0,0 0,0', hide='0,0 0,0 0,1 0,1 0,1 0,1 0,0 0,0', flap='0,0 0,0 0,0 0,0 -1,0 -1,0 -1,0 0,0', head='0,0 0,0 0,0 0,0 0,1 0,1 0,0 0,0', tail='0,0 -1,0 -1,0 -1,0 0,0 0,0 0,0 0,0')
LIGHT = {'1': 'ooosssoo'}
SKULL_R = '''
..p.............
..pn............
..pppppnW.......
.pnnnkkksWWW....
pnnnsk1kksssWW..
pnnsskkkkssssWWW
nnsssssskksssssW
nnssssssskksskss
knsssssssuukkkss
.nnssssuusskkkkk
..nnssu..ussssWs
....u.....uuuss.
'''
SKULL_R = bend(SKULL_R, (11, 14))
SKULL_D = '''
..p......p..
..pp....pn..
..pnkkkkpn..
..knpppnnk..
..npWWpnnn..
.pnWWWWsnnn.
pkkkWWWWkkkn
WkkkkWWkkkks
Wkk1kWWk1kks
sWkkWWWWkksu
.sWkWWWWksu.
..WskWWksu..
..WskWWksu..
...skWWks...
...skWWks...
...WWWWsu...
..WkWWWWku..
..WkkWWkku..
...WWWWsu...
...usssu....
'''
def right(L):
    f = Fig(BEATS, LIGHT)
    far = f.part('far')
    far.put(poly((19, 28), (26, 28), (24, 36), (21, 37)) if L == 1 else poly((19, 28), (23, 28), (23, 36), (21, 37)), 'k').put(bar(2, (21, 36), (22, 43)) | rect(22, 45, 25, 46) | rect(22, 44, 24, 44), 'n')
    far.put(poly((34, 30), (40, 30), (37, 38), (35, 38)), 'k').put(bar(2, (35, 37), (34, 43)) | rect(34, 45, 37, 46) | rect(34, 44, 36, 44), 'n').rim()
    tail = f.part('tail', move='tail')
    tail.vol(poly((13, 21), (8, 20), (4, 25), (3, 34), (5, 41), (7, 36), (9, 42), (11, 35), (11, 28), (14, 25)), 'p', 'k', 'k', 2, 0).rim()
    if L > 1: # the barrel behind the ribs, open below
        f.part('depth').put(poly((19, 23), (37, 23), (38, 33), (33, 30), (26, 29), (20, 30)), 'k')
    legs = f.part('legs')
    if L == 3:
        legs.vol(bar(3, (18, 33), (12, 37)), 's', 's', 'u').vol(rect(12, 38, 14, 43) | rect(11, 36, 14, 38), 'W', 's', 'u').art(12, 44, 'Wssu.\nWsssu').put(rect(12, 46, 16, 46), 'u').rim()
        f.part('femur').vol(bar(4, (14, 28), (18, 33)), 'W', 's', 'u').rim()
    else: legs.vol(poly((13, 27), (21, 26), (20, 32), (15, 38), (11, 37)), 'p', 'n', 'k', 2, 1).vol(rect(11, 36, 14, 38) | rect(12, 38, 14, 43), 'p', 'n', 'n').art(12, 44, 'pnnn.\nnnnnn').put(rect(12, 46, 16, 46), 'n').rim()
    body = f.part('body')
    P = poly((11, 24), (15, 20), (20, 20), (26, 22), (33, 19), (42, 20), (46, 26), (45, 31), (41, 35), (33, 36), (26, 36), (20, 34), (13, 30))
    if L == 3: P = poly((22, 21), (27, 20), (33, 18), (42, 20), (46, 26), (45, 31), (41, 35), (35, 35), (33, 31), (34, 28), (31, 25), (27, 25))
    if L == 2: P -= poly((21, 30), (26, 30), (33, 30), (33, 36), (21, 36))
    O = poly((21, 26), (25, 24), (31, 25), (33, 28), (31, 33), (26, 33), (24, 31)) if L == 1 else poly((20, 25), (28, 24), (34, 26), (34, 32), (27, 31), (20, 30)) if L == 2 else set()
    body.vol(P - O, 'p', 'n', 'n', 2, 0).put({q for q in P - O if any((q[0] + d, q[1] + e) in O or L == 3 and (q[0] + d, q[1] + e) not in P and q[0] < 36 and q[1] > 21 for d, e in ((-1, 0), (0, -1)))}, 'r').rim()
    if L == 1: body.put({(x, y + 1) for x, y in O} - O, 'w').put(O, 'k')
    ribs = f.part('ribs', move='ribs')
    for x, y, n in {1: ((24, 26, 5), (28, 25, 7)), 2: ((21, 25, 5), (25, 25, 6), (29, 25, 7)), 3: ((21, 26, 5), (25, 26, 8), (29, 26, 9))}[L]:
        Q = {(x + (1 if j in (0, n) or (n > 6 and j > n - 3) else 0) + q, y + j) for j in range(n + 1) for q in range(2)}
        ribs.put(Q, 's').put({(p, q) for p, q in Q if (p - 1, q) not in Q}, 'W')
    if L > 1: ribs.rim()
    if L == 3: # the hind part has lost its hide
        f.part('spine').vol(bar(2, (15, 24), (24, 24)), 'W', 'W', 's').rim()
        f.part('hip').vol(poly((12, 24), (17, 23), (18, 27), (16, 30), (12, 29), (11, 26)), 'W', 's', 'u').rim()
        body.z = 75
    if L > 1: # torn edges that hang over the ribs
        fl = f.part('flap', move='flap')
        for T in ([((33, 27), (37, 27), (37, 39), (35, 37), (34, 41), (32, 33))] if L == 2 else [((17, 20), (27, 20), (28, 26), (24, 23)), ((33, 25), (38, 25), (38, 37), (36, 35), (34, 39), (33, 31))]): fl.vol(poly(*T), 'r' if T[0][0] > 30 else 'p', 'n', 'n', 1, 0)
        fl.rim()
    fore = f.part('fore', move='hide')
    fore.vol(poly((37, 27), (45, 27), (45, 34), (41, 36), (38, 33)), 'p', 'n', 'k', 1, 1)
    f.part('shin').vol(rect(41, 35, 44, 37) | rect(42, 37, 44, 43), 'W', 's', 'u').art(42, 44, 'Wssu.\nWsssu').put(rect(42, 46, 46, 46), 'u').rim()
    neck = f.part('neck', move='neck')
    N = poly((30, 21), (35, 17), (41, 16), (47, 18), (47, 24), (45, 30), (39, 29), (34, 26))
    neck.vol(N, 'p', 'n', 'k', 1, 1).rim(only=lambda x, y: y < 18 or x > 45)
    mane = f.part('mane', on='neck', move='mane')
    mane.vol(poly((27, 21), (31, 15), (37, 11), (42, 11), (44, 15), (41, 20), (39, 18), (37, 23), (35, 20), (32, 26), (31, 21)) if L < 3 else poly((25, 21), (27, 18), (24, 18), (30, 13), (37, 10), (42, 10), (44, 15), (41, 22), (39, 19), (37, 26), (35, 21), (31, 27), (30, 22)), 'p', 'k', 'k', 2, 0).rim()
    head = f.part('head', on='neck', move='head'); head.art(41, 11, SKULL_R).rim()
    f.save(f'd{L}_right')
def down(L):
    f = Fig(BEATS, LIGHT); M = 63; G = lambda s: (lambda q: mirror(q, M) if s else q)
    hl = f.part('hindlegs')
    for s in (0, 1): hl.put(G(s)(bar(2, (28, 34), (28, 41)) | rect(27, 41, 29, 43)), 'n')
    legs = f.part('legs'); g = G(1)
    legs.vol(poly((21, 30), (26, 30), (25, 37), (21, 37)), 'p', 'n', 'n').vol(rect(22, 37, 24, 44) | rect(21, 36, 24, 38), 'W', 's', 'u').put(rect(21, 45, 25, 46), 'u').put(rect(21, 45, 23, 45), 's')
    legs.vol(g(poly((21, 30), (26, 30), (25, 38), (24, 44), (22, 44), (21, 38))), 'p', 'n', 'n', 1, 0).put(g(rect(21, 45, 25, 46)), 'n').rim()
    f.part('inside').put(poly((24, 23), (39, 23), (40, 34), (37, 38), (26, 38), (23, 34)), 'k')
    ribs = f.part('ribs', move='ribs')
    for s in (0, 1):
        for p in {1: [((29, 32), (27, 34))], 2: [((28, 31), (25, 33)), ((28, 35), (26, 37))], 3: [((28, 31), (23, 33)), ((28, 35), (25, 37))]}[L]: ribs.put(G(s)(bar(2, *p)), 'u' if s else 's')
    neck = f.part('neck', move='neck'); neck.vol(poly((27, 16), (36, 16), (38, 25), (25, 25)), 'n', 'n', 'k', 1, 2).rim()
    body = f.part('body', move='hide')
    for s in (0, 1):
        P = G(s)({1: poly((30, 21), (25, 21), (21, 24), (19, 30), (20, 36), (23, 38), (25, 36), (26, 32), (27, 28)),
                  2: poly((30, 21), (24, 21), (20, 24), (18, 31), (18, 39), (21, 36), (23, 38), (24, 34), (25, 29), (27, 26)),
                  3: poly((28, 20), (23, 20), (18, 23), (16, 30), (14, 38), (17, 37), (18, 42), (20, 37), (21, 31), (22, 26), (25, 23))}[L])
        body.vol(P, 'n' if s else 'p', 'n', 'n' if s else 'n', 1, 0)
        if s: body.put({q for q in P if (q[0], q[1] - 2) not in P and q[1] < 27}, 'p')
        body.put({q for q in P if (q[0] + (-1 if s else 1), q[1]) not in P and q[1] > 25}, 'r')
    body.rim()
    mane = f.part('mane', on='neck', move='mane')
    mane.vol(poly((35, 14), (34, 12), (31, 12), (27, 13), (24, 17), (20, 22), (20, 27), (22, 24), (23, 28), (25, 23), (27, 19), (29, 13), (34, 13)), 'p', 'k', 'k', 2, 0).rim()
    head = f.part('head', on='neck', move='head'); head.art(26, 11, SKULL_D).rim()
    f.save(f'd{L}_down')
if __name__ == '__main__':
    for L in (1, 2, 3): right(L); down(L)
