# fold.py: the Shard as the Draper: a tall still black one, a long porcelain face, his skull drawn far back in one sweep; all his metal is one thin sheet, black outside, gold within
# 1: it hangs over one forearm like a matador's cloth, one corner turned; 2: one long length held in both hands, slack behind his thighs, its end on the grass; 3: it stands open in his hand, a fan in sharp pleats
# python3 fold.py [folder] writes fold1_right.txt .. fold3_down.txt; his body is the text here, the sheet is flat planes with straight edges (poly)
import math, sys
D = '/home/can/Documents/rpg/agent/workfiles/art/alien/parts'
BEATS = '''beat breath 0,0 0,0 0,0 0,0 0,1 0,1 0,1 0,1
beat sway1 0,0 0,0 1,0 1,0 1,0 0,0 0,0 0,0
beat sway2 0,0 0,0 0,0 1,0 1,0 1,0 0,0 0,0
beat fan 0,0 0,0 0,0 -1,0 -1,0 -1,0 0,0 0,0
light 1 Wsssssss
light 2 sWssssss
light 3 ssWsssss
light 4 sssWssss
light 5 ssssWsss
light 6 sssssWss
light 7 ssssssWs
light 8 sssssssW
beat back1 0,0 0,0 -1,0 -1,0 -1,0 0,0 0,0 0,0
beat back2 0,0 0,0 0,0 -1,0 -1,0 -1,0 0,0 0,0'''
def rows(x0, y0, text): return {(x0 + x, y0 + y): c for y, r in enumerate(text.strip('\n').split('\n')) for x, c in enumerate(r) if c not in '. '}
def put(q, x, y): return {(a + x, b + y): c for (a, b), c in q.items()}
def part(name, px, tail):
    x0, y0, x1, y1 = min(x for x, _ in px), min(y for _, y in px), max(x for x, _ in px), max(y for _, y in px)
    return f'part {name} at {x0} {y0} {tail}\n' + '\n'.join(''.join(px.get((x, y), '.') for x in range(x0, x1 + 1)) for y in range(y0, y1 + 1))
def side(a, b, p): return (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0])
def sheet(*planes):                                     # flat planes with straight edges, a later one lies on the earlier: ((x, y) .., letter)
    px = {}
    for *P, c in planes:
        for y in range(math.floor(min(p[1] for p in P)), math.ceil(max(p[1] for p in P)) + 1):
            for x in range(math.floor(min(p[0] for p in P)), math.ceil(max(p[0] for p in P)) + 1):
                E = list(zip(P, P[1:] + P[:1])); on = any(abs(side(a, b, (x, y))) < 1e-6 and min(a[0], b[0]) <= x <= max(a[0], b[0]) and min(a[1], b[1]) <= y <= max(a[1], b[1]) for a, b in E)
                if on or sum((a[1] > y) != (b[1] > y) and x < (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1]) + a[0] for a, b in E) % 2: px[x, y] = c
    return px
def bands(name, px, cuts, tail, moves):                 # a hanging sheet in bands from its hold down, each swings a beat after the one above; the last lies on the grass and does not breathe
    out = []
    for j, m in enumerate(moves):
        lo, hi = ([-99] + cuts)[j], (cuts + [999])[j]; q = {p: c for p, c in px.items() if lo <= p[1] < hi}
        if q: out.append(part(name + 'abc'[j], q, ('z 6' if j == 2 else tail) + (f' move {m}' if m else '')))
    return out
HEAD = dict(right=(23, 12, '''
.bbbb........
bbbbbyyW.....
bnnnnbyWWW...
knnnnnnyWWW..
.kknnnnyWWWW.
...kknkkkkWW.
.....nkkskkW.
.....kyyyWWWW
.....knyyWWW.
......kyyWWW.
......knyykk.
.......kyWWW.
........kyW..'''), down=(26, 12, '''
....bbn....
...bnnnk...
..bbnnnkk..
.bbyWWynnk.
.bnWWWWynk.
.bnWWWWynk.
.bkkWWykkk.
.nykkWkkyk.
.nWksWskyk.
..kWWWyyk..
..kyWWyyk..
..kWnkyk...
...kWWyk...
....kyk....'''))
TRUNK = dict(right=(26, 23, '''
..bnk..
..bnk..
.bnk...
.bnkk..
.bnnkk.
.nnnnkk
.nnnnkk
.nnnkk.
.nnnk..
.bnk...
.bnnk..
bnnkk..'''), down=(27, 26, '''
....nk....
...bnk....
...bnk....
.bbnnnkk..
bnnnnnnkk.
.nnnnnkk..
..nnnkk...
..bnnk....
..bnnkk...'''))
LEGS1 = dict(right=dict(legfar=(29, 34, '''
.kkk...
.knnk..
..nnk..
..nnk..
...nk..
...nnk.
...nnk.
....nk.
....nk.
....nk.
....nk.
....nnk'''), legs=(26, 34, '''
bnnnk..
bnnnk..
.bnnk..
.bnk...
.bnk...
..bnk..
..bnk..
..bk...
...bk..
...bk..
...bk..
...bnnk''')), down=dict(legs=(27, 34, '''
..bnnnkk.
.bnnkbnk.
.bnk.bnk.
.bnk..nk.
.bnk..bnk
..bk..bnk
..bnk.bk.
..bnk.bk.
...bk.bk.
...bkbk..
...bkbk..
..bnkbnk.''')))
ARM1 = dict(right=(22, 27, '''
...bnn
..bnk.
.bnk..
.bnk..
bnk...
bnk...
bnk...
bnk...
.bk...
.bnk..
.bnk..
.nnnk.
.n.nn.
.n.n.n
...n..'''), down=(23, 30, '''
...bn
..bnk
.bnk.
.bk..
bnk..
bnk..
bk...
.bk..
.bnk.
.nnk.
.nnnk
.n.nn
.n.n.
...n.'''))
FAR1 = dict(right=(31, 27, '''
kk.............
nkk............
.nnkk..bbbnn...
..nnnbbnnnnnnn.
...nnnnnkkk.nnn
............n.n
..............n'''), down=(34, 29, '''
kk.............
.nkk...........
..nnkk.bbbnn...
...nnnbnnnnnnn.
....nnnnkkk.nnn
............n.n
..............n'''))
CLOTH = '''
....nkn....
....nkn....
....nkns...
...nnkns...
...nnknso..
...nkknso..
...nkknnso.
..nnkknnso.
..nnkknnsso
..nkkknnsso
.nnkkknnsso
.nnkkknnso.
nnnkkkn....
nn.........'''
def cloth(x, y):                                        # gathered in his fingers, three long folds that widen to a slanted hem over the grass, gold where the last one turns over
    return rows(x, y, CLOTH)
def base(L, f, headz=5): return [part(n, rows(*v), f'z {1 + i}') for i, (n, v) in enumerate(L[f].items())] + [part('body', rows(*TRUNK[f]), 'move breath z 3 cover 1'), part('head', rows(*HEAD[f]), f'on body z {headz}')]
def one(f):
    x, y = (39, 31) if f == 'right' else (42, 33)
    return base(LEGS1, f) + [part('armfar', rows(*FAR1[f]), 'on body z 2')] + bands('sheet', gleam(c := cloth(x, y), lambda a, b: (b - y) / 17 if c.get((a - 1, b)) != 's' else None), [y + 5, y + 10], 'on body z 7', ['', 'sway1', 'sway2']) + [part('arm', rows(*ARM1[f]), 'on body z 8')]
LEGS2 = dict(right=dict(legfar=(29, 34, '''
.kkk....
.knnkk..
...nnkk.
...nnk..
....nk..
....nnk.
....nnk.
.....nk.
.....nk.
.....nk.
......nk
......kk'''), legs=(25, 34, '''
.bnnnk
.bnnnk
.bnnk.
.bnnk.
.bnk..
.bnk..
.bnk..
.bk...
.bk...
.bk...
.bk...
.bnnk.''')), down=dict(legs=(26, 34, '''
...bnnnkk.
..bnnkbnk.
..bnk.bnnk
..bnk..bnk
..bk...bnk
.bnk...bk.
.bnk...bk.
.bk....bk.
.bk....bk.
.bk....bk.
.bk....bk.
bnnk...nnk''')))
NEAR2 = dict(right=(15, 28, '''
..........bbn
.........bnnk
........bnk..
......bbnk...
....bbnk.....
..bbnk.......
.bnk.........
bnnk.........
n.kn.........
n..n.........'''))
FAR2 = dict(right=(31, 25, '''
kk........bbbb..
nnkb.....bnnnnn.
.nnbb..bbnk.nnn.
..nnnbbnnk...n..
....nnnkk.......'''), down=(32, 27, '''
..........bbbb..
.kk......bnnnnn.
.nnkb..bbnk.nnn.
..nnnbbnnk...n..
....nnnkk.......'''))
def gleam(px, at, tones='s'):                           # a light runs along the metal, a stretch a beat: at(x, y) in 0 .. 1 on the px that carry it, None elsewhere
    return {q: (str(min(8, 1 + int(k * 8))) if c in tones and (k := at(*q)) is not None else c) for q, c in px.items()}
def stole(dx, dy):                                      # one length held in both hands as a shawl is: over the fingers of the front one, slack behind his thighs, up to the hand at his back; it only ever hangs
    q = sheet(((42, 28), (41, 32), (37, 35), (30, 37), (23, 37), (18, 34), (17, 36), (22, 41), (30, 41), (38, 39), (43, 35), (45, 29), 's'), ((45, 29), (43, 35), (38, 39), (30, 41), (22, 41), (19, 37), (24, 39), (30, 39), (37, 37), (42, 33), 'o'), ((21, 36), (24, 38), (31, 38), (26, 40), (22, 39), 's'), ((40, 32), (42, 32), (36, 37), (33, 37), 's'),
        ((43, 28), (47, 28), (48, 36), (44, 39), 'n'), ((45, 29), (47, 28), (48, 36), (46, 38), 'k'), ((44, 35), (44, 39), (47, 37), 's'))
    return put(gleam(q, lambda x, y: (46 - x) / 50 if (x, y - 1) not in q or q[x, y - 1] not in 'so' else None), dx, dy)
def train(dx):                                          # what is left of it falls straight from the hand at his back and lies thin on the grass, turned over once
    q = sheet(((14, 35), (18, 35), (18, 45), (13, 45), 'n'), ((16, 36), (18, 36), (18, 45), (16, 45), 'k'), ((13, 40), (14, 45), (8, 45), 's'), ((12, 44), (14, 45), (10, 45), 'o'))
    return put(gleam(q, lambda x, y: min(.99, (46 - x) / 50 + .33) if (x, y - 1) not in q else None), dx, 0)
def two(f):
    d = 2 * (f == 'down')
    return base(LEGS2, f) + [part('armfar', rows(*FAR2[f]), 'on body z 2'), part('stole', stole(d // 2, d // 2), 'on body z -3'), part('train', train(0), 'z -4'), part('tip', {q: c for q, c in train(0).items() if q[0] < 11}, 'z -5 move back1'), part('arm', put(rows(*NEAR2['right']), 0, d), 'on body z 8')]
PLEATS = ((97, 25.5, 's', 'n'), (113, 21, 'o', 'k'), (130, 20.5, 's', 'n'), (148, 15.5, 'o', 'k'))      # degrees, length, the plane in the light, the plane in the dark
def pleats(cx, cy, wide=1.0, shut=100, P=PLEATS):       # long narrow blades out of one hold, each a lit plane beside a dark one with their fold between; wide 0: all lie on each other at shut degrees
    out = []; w = 8.6 * (.45 + .55 * wide); at = lambda a, r: (cx + r * math.cos(math.radians(a)), cy - r * math.sin(math.radians(a)))
    for a, r, A, B in reversed(P): a = shut + (a - shut) * wide; T = at(a, r); out += [((cx, cy), at(a - w, r * .78), T, B), ((cx, cy), at(a + w * .9, r * .84), T, B), (at(a + 1, 7), T, at(a + w * .9, r * .84), A)]
    px = sheet(*out); [px.setdefault((round(at(P[0][0] if wide > .5 else shut, r / 2)[0]), round(at(P[0][0] if wide > .5 else shut, r / 2)[1])), 'n') for r in range(26)] if wide < .97 else None
    return gleam(px, lambda x, y: max(0, min(.99, math.dist((x, y), (cx, cy)) / 27)))
LEGS3 = dict(right=dict(legfar=(30, 34, '''
kk......
knk.....
.nnk....
.nnk....
..nnk...
..nnk...
...nk...
...nnk..
....nk..
....nk..
.....nk.
.....nnk'''), legs=(23, 34, '''
...bnnnk.
...bnnnk.
....bnnnk
.....bnnk
.....bnnk
.....bnk.
....bnk..
....bnk..
...bnk...
...bnk...
...bk....
...bnnk..''')), down=dict(legs=(25, 34, '''
....bnnnkk...
...bnnkbnnk..
...bnk..bnk..
..bnnk..bnnk.
..bnk....bnk.
..bnk....bnk.
.bnk.....bnk.
.bnk......bk.
.bk.......bk.
.bk.......bk.
.bk.......bk.
bnnk......nnk''')))
BACK3 = '''
......bn
.....bnk
....bnk.
....bnk.
...bnk..
...bnk..
..bnk...
.bnnk...
.nnn....
..n.....'''
LOW = '''
kk.........
nnk........
.nnk.......
..bnk......
..bnkk.....
...bnnnn.nn
....knnnnn.
......n..n.
......n....'''
def three(f):
    d = f == 'down'
    return base(LEGS3, f) + [part('fan', pleats(19 + d, 34 + 2 * d), 'on body z -9 move fan'), part('arm', rows(18 + 2 * d, 26 + 2 * d, BACK3), 'on body z 8'), part('armfar', rows(31 + 3 * d, 27 + 2 * d, LOW), 'on body z 2')]
if __name__ == '__main__':
    for l, make in ((1, one), (2, two), (3, three)):
        for f in ('right', 'down'): open(f'{(sys.argv[1:] or [D])[0]}/fold{l}_{f}.txt', 'w').write('\n'.join([BEATS] + make(f)) + '\n')
