"""leopard: number 9, a dragon in a snow leopard's coat: long and low, flat skull, a ruff, paws like snow shoes, a thick ringed tail; at 3 he lies and gets up as he opens. Rings and rosettes wake one after another, the light runs out along the wings' rim and burns there as a hem
SIDE, FRONT: per level the poses rest and up; SPOTS: the rosettes on his thigh"""
from night import *
import re
COAT = 'white'
TONES = dict(black=dict(X='b', Y='n', M='n', N='k'), violet=dict(X='p', Y='w', M='w', N='k'), white=dict(M='W', N='y'), pink=dict(M='W', N='e'))

HEAD = {1: '''
.....kkkkkk....
...kkABBBBBkk..
..kABCBBBBBBBk.
.kABBBkkkkBBBBk
kABBBkWskskBkBk
kBCBBksskskBBBk
kBBBBksskskBBCk
kBBCBBkkkkBBBCk
.kBBBBBBBCkkkk.
.kCBBBBCkkCCCk.
..kkCCCCCCCDk..
....kkkkkkkk...''',
2: '''
......kkkkkk.....
...kkkABBBBBkkk..
..kABBXXBBBBBBBk.
.kABBBBkkkkkBBBBk
kABBBBkkWskskBkBk
kBBBBBkssksskBBBk
kBXXBBBkskskBBBCk
kBBBBBBBkkkBBBBCk
.kBBBBBBBBBCkkkk.
.kCBBBBBCCkkCCCk.
..kkCCCCCCCCCDk..
....kkkkkkkkkk...''',
3: '''
......kkkkkkk.......
...kkkAABBBBBkkk....
..kAABBXXBBBBBBBkk..
.kABBBBBkkkkkBBBBBk.
kABBBBBkkWskskBBBkBk
kBXXBBBkssksskBBBBBk
kBBBBBBBkskskBBBBBCk
kBBBBBBBBkkkBBBBBBCk
.kBBBBBBBBBBCCkkkkk.
.kCBBBBBBBCkkkCCCCk.
..kCCBBBCCCCCCCDDk..
...kkCCCCCCCDDkkk...
.....kkkkkkkkk......'''}
OPEN = {1: '''
.....kkkkkk....
...kkABBBBBkk..
..kABCBBBBBBBk.
.kABBBkkkkBBBBk
kABBBkWskskBkBk
kBCBBksskskBBCk
kBBBBksskskkkk.
kBBCBBkkkCkHGk.
.kBBBBBBCkHGFk.
.kCBBBBCCCkHGHk
..kkCCCCCCCkCDk
....kkkkkkkkkk.''',
2: '''
......kkkkkk.....
...kkkABBBBBkkk..
..kABBXXBBBBBBBk.
.kABBBBkkkkkBBBBk
kABBBBkkWskskBkBk
kBBBBBkssksskBBCk
kBXXBBBkskskBCkk.
kBBBBBBBkkkCkkWk.
.kBBBBBBBBCkHGGk.
.kCBBBBBCCkHGFGk.
..kCCCCCCCCkHGkCk
...kkkCCCCCCkkCDk
......kkkkkkkkkk.''',
3: '''
......kkkkkkk.......
...kkkAABBBBBkkk....
..kAABBXXBBBBBBBkk..
.kABBBBBkkkkkBBBBBk.
kABBBBBkkWskskBBBkBk
kBXXBBBkssksskBBBBBk
kBBBBBBBkskskBBBCCCk
kBBBBBBBBkkkBBCkkkk.
.kBBBBBBBBBCCkGkWk..
.kCBBBBBBBCCkHGGHk..
..kCCBBBBCCkHGFGkk..
..kCCCCCBCCkkHGkWCk.
...kkCCCCCCCCkkkCDk.
.....kkkCCCCCCCDDk..
........kkkkkkkkk...'''}
FACE = {1: '''
....kkkkk
..kkABBBB
.kABBBBBB
kABBBBBBB
kBkkkBBBB
kkWskkBBB
kBkskskBB
.kkksskBB
.kBCkkBBB
.kBCCBBkB
..kCCBBBB
..kkCBBBB
...kkBkkk
....kkCCC
......DDD''',
2: '''
.....kkkkkk
...kkABBBBB
.kkABBBBBBB
kABBBXXBBBB
kXkkkBBBBBB
kkWskkkBBBB
kBkkskskBBB
.kBkksskBBB
.kBCCkkCBBB
..kBCCCBkBB
..kkCCBBBBB
...kCBBBBBB
...kkCBkkkk
....kkkCCCC
.......DDDD''',
3: '''
.......kkkkkk
....kkkABBBBB
..kkABBBBBBBB
.kABBBXXBBBBB
kABBBBBBBBBBB
kXkkkBBBBBBBB
kkkWskkkBBBBB
kBkssskskBBBB
kBBkksssskBBB
.kBCCkkkkBBBB
.kBBCCCBBBBBA
..kBCCCBBkBBB
..kkCCCBBBBBB
...kCCBBBBBBB
...kkCBBkkkkk
....kkCkCCCCC
......kkCCCCC
........DDDDD'''}
GAPE = {1: '''
....kkkkk
..kkABBBB
.kABBBBBB
kABBBBBBB
kBkkkBBBB
kkWskkBBB
kBkskskBB
.kkksskBB
.kBCkkBBB
.kBCCBBkB
..kCCBBkk
..kCCBkHG
...kCkHGF
...kkCkHG
.....kkkk''',
2: '''
.....kkkkkk
...kkABBBBB
.kkABBBBBBB
kABBBXXBBBB
kXkkkBBBBBB
kkWskkkBBBB
kBkkskskBBB
.kBkksskBBB
.kBCCkkCBBB
..kBCCCBkBB
..kCCCBBBkk
..kCCBBkkHH
..kkCCkHHGG
...kkCkHGFF
....kkCkHGF
......kkkkk''',
3: '''
.......kkkkkk
....kkkABBBBB
..kkABBBBBBBB
.kABBBXXBBBBB
kABBBBBBBBBBB
kXkkkBBBBBBBB
kkkWskkkBBBBB
kBkssskskBBBB
kBBkksssskBBB
.kBCCkkkkBBBB
.kBBCCCBBBBBA
..kBCCCBBkBBB
..kCCCBBBBBkk
..kCCCBBBkkHH
..kCCCBkkWHGG
..kkCCCkHHGGF
...kkCCkHGGFF
....kkCCkHGFF
......kkCkHHG
........kkkkk'''}
RING = {1: ['.CC\nCDC', 'CC.\n.CC'], 2: ['XX.\nXYX', '.X\nXX', 'XXY\n.X.'], 3: ['.XX.X\nXoo.X\nX*oo.\n..oX.\nXX.X.', 'XX.\no.X\n.XX', 'XX.X\n.oo.\nX.XX']}

# plates round the head: root, end at rest, end when he opens, width
EARS = {1: [(4, 5, -6, 7, -6, -1, 2.6)], 2: [(4, 6, -8, 8, -9, -1, 2.7), (4, 10, -4, 14, -8, 8, 1.8)], 3: [(5, 7, -9, 8, -10, -2, 3.3), (5, 11, -5, 15, -10, 8, 2.2)]}
EARF = {1: [(6, 5, 16, 4, 16, -2, 2.8)], 2: [(8, 6, 19, 5, 20, -2, 3), (7, 10, 14, 11, 17, 7, 1.9)], 3: [(10, 7, 22, 6, 23, -3, 3.7), (9, 11, 17, 13, 21, 8, 2.4)]}
SIDE = {
 1: dict(rest=dict(trunk=[(-6, -6, 5), (-1, -7, 5), (3, -8.5, 4.4)], neck=[(4, -9, 4.4), (5, -13, 4)], head=(1, -21), ruff=(5, -9.5, 4.6, 3.8), fore=[[(3, -7), (3, -4), (4, 0)], [(6, -7), (7, -4), (8, -1)]], hind=[[(-6, -5), (-2, -5), (-5, -2), (-2, 0)], [(-2, -5), (1, -5), (-1, -2), (1, -1)]],
                    tail=[(-8, -5, 2.8), (-13, -3.5, 3.4), (-17, -6, 3.5), (-17, -11.5, 3.2), (-13, -14.5, 2.4)], root=(-1, -11), wrist=(0, -13), lobes=[(-10, -14), (-12, -11), (-10, -8)], at=(-5, -8)),
         up=dict(trunk=[(-5, -7, 5), (-1, -10, 5.2), (3, -13, 4.6)], neck=[(4, -14, 4.4), (5, -18, 4)], head=(1, -26), ruff=(5, -14.5, 4.8, 4), fore=[[(4, -12), (6, -10), (9, -11)], [(6, -12), (9, -11), (12, -14)]], hind=[[(-5, -6), (-1, -5), (-4, -2), (-2, 0)], [(-1, -6), (3, -5), (1, -2), (4, -1)]],
                 tail=[(-7, -5, 3), (-13, -4, 3.7), (-18, -6, 3.8), (-20, -11.5, 3.7), (-17, -16.5, 3.2), (-12, -18, 2.4)], root=(-1, -15), wrist=(-5, -21), lobes=[(-12, -31), (-20, -25), (-17, -16)], at=(-6, -10))),
 2: dict(rest=dict(trunk=[(-10, -14.5, 4.2), (-2, -14, 3.7), (6, -15, 4.6)], neck=[(6, -16, 4.4), (9, -20, 3.6), (9, -24, 3.4)], head=(4, -32), ruff=(9, -18, 4.6, 4.6), fore=[[(6, -14), (4, -8), (6, -4), (6, 0)], [(9, -14), (9, -8), (11, -4), (12, -1)]], hind=[[(-10, -13), (-6, -8.5), (-11.5, -5), (-9, 0)], [(-7, -13), (-2, -8.5), (-6, -5), (-3, -1)]],
                    tail=[(-13, -14, 2.7), (-17, -10.5, 2.9), (-18.5, -6, 3), (-22.5, -4.5, 2.9), (-24, -9.5, 2.3)], root=(2, -18), wrist=(3, -23), lobes=[(-21, -18), (-16, -13.5), (-11, -12)], at=(-5, -13)),
         up=dict(trunk=[(-10, -14.5, 4.2), (-2, -13.5, 3.7), (6, -14, 4.6)], neck=[(6, -15, 4.4), (11, -18, 3.6), (12, -20, 3.4)], head=(8, -28), ruff=(11, -16, 4.6, 4.6), fore=[[(6, -13), (4, -8), (8, -4), (9, 0)], [(9, -13), (11, -8), (14, -4), (16, -1)]], hind=[[(-10, -13), (-6, -8.5), (-12.5, -5), (-11, 0)], [(-7, -13), (-2, -8.5), (-7, -5), (-5, -1)]],
                 tail=[(-13, -15, 2.7), (-19, -14, 2.9), (-25, -11, 3), (-30, -13, 2.9), (-31, -19, 2.3)], root=(3, -18), wrist=(-1, -32), lobes=[(-12, -51), (-29, -45), (-33, -31), (-23, -19)], at=(-9, -15))),
 3: dict(rest=dict(trunk=[(-8, -11, 6.4), (-2, -11, 6), (6, -13, 6.4)], neck=[(7, -14, 6.2), (10, -19, 5), (11, -24, 4.4)], head=(4, -35), ruff=(10, -17, 6.6, 6), fore=[[(6, -12), (3, -5), (7, -3.5), (11, 0)], [(9, -12), (8, -6), (12, -4), (16.5, -1)]], hind=[[(-9, -10), (-1, -8), (-4, -3), (1, 0)], [(-4, -10), (4, -7), (2, -3), (6, -1)]],
                    tail=[(-13, -11, 2.8), (-19, -8, 3.3), (-22, -4.2, 3.5), (-24.5, -6, 3), (-25, -11, 2.3)], root=(2, -18), wrist=(3, -23), lobes=[(-25, -18), (-19, -13.5), (-13, -12)], at=(-6, -13)),
         up=dict(trunk=[(-11, -17, 6.4), (-2, -16.5, 5.6), (7, -18, 6.4)], neck=[(8, -19, 6.2), (13, -24, 5), (14, -28, 4.4)], head=(9, -39), ruff=(12, -22, 7, 6.4), fore=[[(7, -16), (5, -9), (8, -5), (9, 0)], [(11, -16), (13, -9), (16, -5), (18, -1)]], hind=[[(-11, -16), (-6, -10), (-13, -6), (-11, 0)], [(-7, -16), (-1, -10), (-6, -6), (-4, -1)]],
                 tail=[(-16, -17, 2.8), (-22, -15, 3.4), (-28, -10, 3.6), (-35, -9, 3.4), (-40, -13, 3), (-41, -19, 2.3)], root=(4, -23), wrist=(0, -42), lobes=[(-13, -66), (-33, -58), (-40, -41), (-29, -25)], at=(-10, -19)))}
FRONT = {
 1: dict(rest=dict(top=-21, trunk=[(0, -9, 5.4), (0, -5, 6)], ruff=(0, -9, 6.5, 4), fore=[(3, -7), (3.6, -4), (4, 0)], hind=[(6, -5), (7, -4), (7, -1)], tail=[(4, -5, 2.8), (10, -3.5, 3.4), (14.5, -6, 3.5), (14.5, -11.5, 3.2), (11, -14.5, 2.4)], root=(5, -10), wrist=(8, -13), lobes=[(13, -12), (14, -8), (11, -5)], at=(5, -6)),
         up=dict(top=-26, trunk=[(0, -14, 5.2), (0, -7, 5.8)], ruff=(0, -14, 6.5, 4.4), fore=[(4, -11), (7, -10), (9, -13)], root=(5, -14), wrist=(10, -20), lobes=[(18, -30), (25, -23), (20, -14)], at=(5, -9), tail=[(4, -5, 3), (11, -4, 3.7), (17, -6, 3.8), (19, -11.5, 3.7), (17, -17, 3.2), (13, -19, 2.4)])),
 2: dict(rest=dict(top=-33, trunk=[(0, -17, 5), (0, -13, 4.4)], ruff=(0, -17, 6.4, 5), fore=[(4, -14), (4.6, -7), (4.6, 0)], hind=[(5, -12), (7, -7), (7, -2)], tail=[(2, -13, 2.7), (11, -12, 2.9), (17, -8, 3), (21, -10, 2.8), (21, -15.5, 2.3)], root=(4, -19), wrist=(8, -23), lobes=[(13, -16), (13, -11), (10, -8)], at=(5, -13)),
         up=dict(top=-29, trunk=[(0, -14, 5), (0, -14, 4.4)], ruff=(0, -14, 6.8, 5.2), fore=[(5, -11), (7, -6), (7.6, 0)], hind=[(5, -12), (9, -7), (9, -2)], root=(5, -17), wrist=(14, -31), lobes=[(25, -50), (40, -43), (41, -28), (28, -17)], at=(5, -12), tail=[(2, -12, 2.7), (11, -8, 2.9), (18, -6, 3), (23, -10, 2.8), (23, -16, 2.3)])),
 3: dict(rest=dict(top=-35, trunk=[(0, -15, 7), (0, -9, 7)], ruff=(0, -16, 9, 6.4), fore=[(5.4, -11), (6.4, -6), (6, 0)], hind=[(10, -8), (12, -5), (12, -2)], tail=[(8, -9, 2.8), (17, -8, 3.4), (22.5, -5, 3.5), (19, -2.6, 3.4), (14, -3, 2.6)], root=(6, -21), wrist=(12, -26), lobes=[(19, -17), (19, -11), (15, -8)], at=(8, -11)),
         up=dict(top=-40, trunk=[(0, -21, 6.8), (0, -17, 6)], ruff=(0, -21, 9.4, 7), fore=[(6, -17), (7.4, -9), (7, 0)], hind=[(7, -15), (11, -9), (11.5, -2)], root=(6, -25), wrist=(18, -43), lobes=[(30, -64), (46, -56), (46, -39), (33, -25)], at=(7, -17), tail=[(3, -17, 2.8), (13, -14, 3.4), (20, -9, 3.6), (27, -9, 3.3), (31, -14, 2.9), (30, -20, 2.3)]))}
for P in (SIDE, FRONT):                                                # one finger more in the open wing, it lies on the last one when he shuts it
    for lv in (2, 3): P[lv]['rest']['lobes'].append(P[lv]['rest']['lobes'][-1])
    for lv in (1, 2, 3):                                               # and a tail of as many joints in both
        for a, b in (('rest', 'up'), ('up', 'rest')):
            t = P[lv][a].get('tail')
            if t: t += [t[-1]] * (len(P[lv][b].get('tail', t)) - len(t))
# markings on the thigh, from the hip: x, y, turn of waking 0 to 1
SPOTS = {1: [(-4, -4, .2), (0, -2, .4)], 2: [(-3, -3, .1), (1, -1, .25), (-3, 1, .4), (1, 4, .5)], 3: [(-6, -4, 0), (2, 0, .15), (-3, 3, .3)]}

def sol(P, tones='ABCD', cut=(.3, -.12, -.62), n=5, raw=False):
    """a tube lit from the upper left: A only on its edge, B the lit plane, C, D"""
    C = P if raw else crv(P, n); o = {}; S = list(zip(C, C[1:])) or [(C[0], C[0])]
    for x in range(math.floor(min(c[0] - c[2] for c in C)), math.ceil(max(c[0] + c[2] for c in C)) + 1):
        for y in range(math.floor(min(c[1] - c[2] for c in C)), math.ceil(max(c[1] + c[2] for c in C)) + 1):
            best = 9
            for (a, b, r), (d, e, s) in S:
                u, v = d - a, e - b; k = clamp(((x - a) * u + (y - b) * v) / (u * u + v * v or 1)); g, h, w = a + u * k, b + v * k, max(.6, r + (s - r) * k); z = math.hypot(x - g, y - h) / w
                if z < best: best, l = z, (-(x - g) * .6 - (y - h) * .8) / w
            if best <= 1: o[x, y] = l
    return {(x, y): tones[0] if l > cut[0] and ((x - 1, y) not in o or (x, y - 1) not in o) else tones[1] if l > cut[1] else tones[2] if l > cut[2] else tones[3] for (x, y), l in o.items()}
def line(a, b): n = max(1, round(max(abs(b[0] - a[0]), abs(b[1] - a[1])))); return [(round(mix(a[0], b[0], i / n)), round(mix(a[1], b[1], i / n))) for i in range(n + 1)]
def pose(q):
    P = (SIDE if q.side else FRONT)[q.lv]; r = P['rest']; u = {**r, **P['up']}; t = q.t; k = q.open + .06 * bump(t, 41, 44, 45, 53) - .1 * bump(t, 25, 33, 33, 37); o = {n: mix(r[n], u[n], k) for n in r if n not in ('lobes', 'wrist')}
    e = clamp(k * 1.5) if q.open < 1 else k; o['wrist'] = mix(r['wrist'], u['wrist'], e); R = r['lobes']; o['lobes'] = []           # the elbow first, then lobe after lobe
    for i, v in enumerate(u['lobes']):
        a = R[min(i, len(R) - 1)]; g = clamp(k * 1.35 - .08 * i) if q.open < 1 else k; s, l = mixturn(r['wrist'], a, u['wrist'], v, g); s += .05 * math.sin(q.t * .32 - i * .6) * q.open; o['lobes'].append((o['wrist'][0] + math.cos(s) * l, o['wrist'][1] + math.sin(s) * l))
    return o
def mixturn(a, p, w, r, k): s, e = math.atan2(p[1] - a[1], p[0] - a[0]), math.atan2(r[1] - w[1], r[0] - w[0]); d = (e - s + math.pi) % (2 * math.pi) - math.pi; return s + d * k, mix(math.hypot(p[0] - a[0], p[1] - a[1]), math.hypot(r[0] - w[0], r[1] - w[1]), k)
def wake(q, at):
    """how awake the light in a ring is, 0 to 1; at: its turn"""
    return ease(q.t, 36 + at * 16, 42 + at * 16) - ease(q.t, 66 + at * 12, 76 + at * 12)
def mark(px, q, x, y, at, j=0, own='ABCDMN'):
    """one marking on hide only; 3: a ring, its light inside"""
    R = RING[q.lv]; g = R[j % len(R)].split('\n'); w = wake(q, at); lit = w > .35 and q.lv > 1; halo = {}
    for b, row in enumerate(g):
        for a, c in enumerate(row):
            p = round(x) + a, round(y) + b
            if c == '.' or px.get(p) not in tuple(own): continue
            px[p] = ('F' if w > .6 or c == '*' else 'G') if c in '*o' and lit else {'*': 'C', 'o': 'B'}.get(c, c) if c in '*o' else 'H' if lit and c in 'XY' else c
            halo[p] = 1
    if lit and w > .6:
        for a, b in list(halo):
            for p in ((a - 1, b), (a, b - 1), (a + 1, b), (a, b + 1)):
                if p not in halo and px.get(p) in ('A', 'B', 'C'): px[p] = 'G'
def fur(px, q, cx, cy, rx, ry, tones='BC', n=13, seed=0):
    """a ruff: two rows of pointed locks, the lower row in shade; it breathes"""
    for ring, (z, c) in enumerate(((1.16, tones[1]), (.86, tones[0]))):
        P = []
        for i in range(n * 2):
            g = math.pi * 2 * (i + ring) / (n * 2) + .1; r = z * (1.0 + (.2 if i % 2 else -.1) * (1.1 if math.sin(g) > -.2 else .3)) + .03 * math.sin(q.t * .13 + i); P.append((cx + math.cos(g) * rx * r - (.8 if math.sin(g) > 0 and i % 2 else 0), cy + math.sin(g) * ry * r + (1.2 if math.sin(g) > .2 and i % 2 else 0)))
        o = poly(P, c); lay(px, {p: ('D' if ring == 0 and p[0] > cx + rx * .55 else 'A' if (p[0], p[1] - 1) not in o and p[0] < cx else 'C' if ring and p[0] > cx + rx * .45 and p[1] > cy else v) for p, v in o.items()}, ink='k' if ring == 0 else None)
def wing(px, q, root, wrist, tips, at, far=False):
    """broad and round as an owl's: the rim swells between the fingers; one calm plane, on it owl's bars, broken: short strokes that never meet a finger or each other"""
    lv = q.lv; k = q.open; dx, dy = wrist[0] - root[0], wrist[1] - root[1]; s = -1 if (tips[0][0] - wrist[0]) < 0 else 1; el = (root[0] + dx * .5 + s * 4 * k * lv / 3, root[1] + dy * .35); F = list(tips) + [at]; skin = {}; rim_ = []
    for i, (a, b) in enumerate(zip(F, F[1:])):
        last = i == len(F) - 2; g = lambda v, z: mix(mix(a, b, v), wrist, z); swell = (.1 if last else .08) * (.4 + .6 * k); edge = [a, g(.25, swell * .8), g(.5, swell), g(.75, swell * .75), b]; rim_ += edge[:4]
        p = poly([wrist] + edge + ([root, el] if last else []), 'M'); s0, s1 = math.atan2(a[1] - wrist[1], a[0] - wrist[0]), math.atan2(b[1] - wrist[1], b[0] - wrist[0]); d = (s1 - s0 + math.pi) % (2 * math.pi) - math.pi; R = [math.hypot(x - wrist[0], y - wrist[1]) for x, y in edge]
        for x, y in p:
            r = math.hypot(x - wrist[0], y - wrist[1]); v = clamp(((math.atan2(y - wrist[1], x - wrist[0]) - s0 + math.pi) % (2 * math.pi) - math.pi) / (d or 1)); u = min(3.99, v * 4); m = r / max(1, mix(R[int(u)], R[int(u) + 1], u % 1)); deep = (1 - m) * mix(R[0], R[-1], v)
            z = (deep + (3.4 if i % 2 else 0) - 2.2 + abs(v - .5) * 3) / {1: 6, 2: 8, 3: 10}[lv]; f = z - math.floor(z); long = .2 + .09 * math.sin(i * 2.4 + math.floor(z) * 1.9); mid_ = .56 + .1 * math.cos(i * 3 + math.floor(z) * 2.2)
            bar = 0 <= z < {1: 1, 2: 2, 3: 2}[lv] and f < .32 and abs(v - mid_) < long and not last and not far; c = 'N' if v < .13 or (last and v > .82) else 'M'
            if far: c = 'D' if v < .22 else 'C'
            w = wake(q, .55 + z * .12 + i * .06) if bar and lv == 3 else 0
            if k < .25 and not far: ax, ay = tips[0][0] - wrist[0], tips[0][1] - wrist[1]; al = math.hypot(ax, ay) or 1; run, off = ((x - wrist[0]) * ax + (y - wrist[1]) * ay) / al, abs((x - wrist[0]) * ay - (y - wrist[1]) * ax) / al; n = int(run / 6); p[x, y] = ('C' if lv == 1 else 'X') if lv > 1 and run > al * .3 and (run + off * .5) % 6 < 2 and 2 + n % 2 < off < 5.5 + n % 2 else 'N' if off < 1.6 else 'M'; continue
            p[x, y] = ('H' if w > .3 else 'X') if bar and k > .25 else c
        skin.update(p)
    lay(px, skin)
    for f in tips[::-1] if k > .3 else tips[:1]:
        for x, y in line(wrist, f): px[x, y] = 'D' if far else 'C'
    r = {1: (1.9, 1.3), 2: (2.5, 1.6), 3: (3.2, 2)}[lv]; T = 'BCDD' if far else 'ABCD'; lay(px, sol([(*root, r[0]), (*el, r[1])], T)); lay(px, sol([(*el, r[1]), (*wrist, r[1])], T))
    if lv > 1 and not far: x, y = round(wrist[0]), round(wrist[1]); grid(px, 'kk.\nkWk\n.kk', x if s > 0 else x, y - 4, s < 0)
    return rim_ + [at]
def paw(px, q, x, y, far=False, front=False):
    a, b = ('C', 'D') if far else ('B', 'C'); g = {1: f'.kkkk.\nk{a}{a}{a}{b}k\nk{a}k{a}kk\n.kkkkk', 2: f'.kkkkk.\nk{a}{a}{a}{a}{b}k\nk{a}k{a}k{b}k\n.kkkkkk', 3: f'..kkkkk..\n.k{a}{a}{a}{a}{a}kk\nk{a}{a}{a}{a}{a}{a}{b}k\nk{a}{a}k{a}k{a}{b}k\n.kkkkkkkk'}[q.lv]; h = g.count('\n'); w = {1: 3, 2: 3, 3: 4}[q.lv]; grid(px, g, round(x) - w + (0 if front else 1), round(y) - h)
def limb(px, q, P, far=False, hind=False, front=False):
    """hip, knee, heel, foot: the thigh lies as a mass of its own over the shank"""
    T = 'BCDD' if far else 'ABCD'; r = {1: (3.6, 2.1), 2: (3.8, 1.9), 3: (5.6, 2.7)}[q.lv] if hind else {1: (2.6, 2.1), 2: (2.9, 1.9), 3: (4.1, 2.8)}[q.lv]; f = P[-1]; foot = (f[0] - .5, f[1] - 2)
    if hind and not front: lay(px, sol([(*P[1], r[1] * 1.15), (*P[2], r[1] * .95), (*foot, r[1])], T)); paw(px, q, *f, far, front); lay(px, sol([(*P[0], r[0]), (*mix(P[0], P[1], .55), r[0] * .86), (*P[1], r[1] * 1.2)], T))
    else: lay(px, sol([(*P[0], r[0])] + [(*p, r[1] * 1.08) for p in P[1:-1]] + [(*foot, r[1])], T)); paw(px, q, *f, far, front)
def tail(px, q, P, front):
    """thick as his leg, dark rings all the way down it that wake one after another, a pair of fins at its end"""
    lv = q.lv; tap = bump(q.t, 4, 8, 9, 14) + bump(q.t, 12, 15, 16, 22) * .7; n = len(P); P = [(x, y - (tap * 2 + 1.2 * math.sin(2 * math.pi * q.t / 96)) * max(0, j - n + 3) / 2 * (1 if lv != 2 else .5), r) for j, (x, y, r) in enumerate(P)]; C = [c for i, c in enumerate(crv(P, 6)) if i == 0 or True]; C = [c for i, c in enumerate(C) if i == 0 or math.hypot(c[0] - C[i - 1][0], c[1] - C[i - 1][1]) > .05]; L = [0]
    for a, b in zip(C, C[1:]): L.append(L[-1] + math.hypot(b[0] - a[0], b[1] - a[1]))
    (a, b, _), (x, y, _) = C[-4], C[-1]; g = math.atan2(y - b, x - a); F = {1: 5, 2: 7, 3: 9}[lv]; at = lambda d, l: (x + math.cos(g + d) * l, y + math.sin(g + d) * l)
    for s in ((-1,) if lv == 1 else (1, -1)):
        o = poly([at(2.6 * s, 1.6), at(s * 1.25, F * .55), at(s * .8, F * (1 if s < 0 else .86)), at(s * .42, F * .8), at(s * .12, F * .4)], 'M' if s < 0 else 'N')
        for p in o:
            if math.hypot(p[0] - x, p[1] - y) > F * .74 and lv > 1: o[p] = 'X'
        lay(px, o)
    o = sol(C, raw=True); step_ = {1: 6.5, 2: 5.6, 3: 6.6}[lv]
    for (x, y), c in o.items():
        i = min(range(len(C)), key=lambda i: (C[i][0] - x) ** 2 + (C[i][1] - y) ** 2); u = L[-1] - L[i]; ring = u % step_ > step_ - {1: 2, 2: 2.3, 3: 2.6}[lv]; v = 1 - u / L[-1]
        if ring and v > .12: w = wake(q, .45 + v * .5) if lv > 1 else 0; o[x, y] = 'C' if lv == 1 else ('G' if w > .7 and c in 'AB' else 'H') if w > .3 else 'Y' if c in 'CD' and lv == 3 else 'X'
    q.tip = C[-1][:2]; lay(px, o)
def shut(H):
    """lids: the eye becomes hide, its last row the line of the lid"""
    R = H.split('\n'); E = [j for j, r in enumerate(R) if re.search('s', r)]
    if E: R[E[0] - 1] = re.sub('(?<=.)kk+(?=[ABC])', lambda m: 'B' * len(m[0]), R[E[0] - 1])
    for j in E: R[j] = re.sub('[AWs][Wsk]*s', lambda m: ('k' if j == E[-1] else 'B') * len(m[0]), R[j])
    return '\n'.join(R)
def ears(q): return round(2 * bump(q.t, 26, 28, 28, 31)), round(2 * bump(q.t, 84, 86, 87, 90))

def side(px, q):
    p = pose(q); lv = q.lv; b, h = q.b, q.h; T = [(x, y - b * j / 2, r) for j, (x, y, r) in enumerate(p['trunk'])]; (hx, hy), e = p['head'], ears(q); hx, hy = round(hx), round(hy) - h
    root, wr, W = p['root'], p['wrist'], p['lobes']; d = mix(3, 8, q.open); up = lambda v, z=0: (v[0] + z, v[1] - b)
    wing(px, q, up(root, 3), up(wr, d), [up(v, d * 1.1 + 2 * q.open) for v in W], up(p['at'], 4), True)
    limb(px, q, p['hind'][1], True, True); limb(px, q, p['fore'][1], True)
    tail(px, q, p['tail'], False)
    lay(px, sol([(x, y - b, r) for x, y, r in p['neck']])); lay(px, sol(T)); limb(px, q, p['fore'][0]); limb(px, q, p['hind'][0], False, True); S = [(p['hind'][0][0][0] + x, p['hind'][0][0][1] + y, a) for x, y, a in SPOTS[lv]]
    for j, (x, y, a) in enumerate(S): mark(px, q, x, y, a, j)
    rx = p['ruff']; fur(px, q, rx[0], rx[1] - b, rx[2], rx[3], 'BC', {1: 8, 2: 9, 3: 11}[lv])
    E = EARS[lv]; o_ = q.open; at = lambda k, a: ((hx + a[0], hy + a[1]), (hx + mix(a[2], a[4], o_), hy + mix(a[3], a[5], o_) - e[k]))
    ear(px, lv, *[(x + 3, y - 2) for x, y in at(1, E[0])], E[0][6] * .8, True)
    H = (OPEN if q.glow > .55 else HEAD)[lv]; grid(px, shut(H) if q.blink else H, hx, hy); [ear(px, lv, *at(0, a), a[6]) for a in E[::-1]]
    q.rim = wing(px, q, up(root), up(wr), [up(v) for v in W], up(p['at']))
    q.mouth = hx + len(H.split('\n')[1]) - 2, hy + {1: 8, 2: 9, 3: 10}[lv]; q.spots = S
def ear(px, lv, a, b, w, far=False):
    """a broad plate that runs out into a dark tuft; a shaded hollow along it"""
    d = math.hypot(b[0] - a[0], b[1] - a[1]) or 1; u, v = (b[0] - a[0]) / d, (b[1] - a[1]) / d; o = sol([(*a, w * .8), (*mix(a, b, .4), w), (*mix(a, b, .75), w * .62), (*b, .4)], 'BCCD' if far else 'ABBC')
    for p in o:
        x, y = p[0] - a[0], p[1] - a[1]; m, n = (x * u + y * v) / d, abs(-x * v + y * u)
        if m > .74: o[p] = 'Y' if far else 'X'
        elif lv > 1 and not far and .2 < m < .6 and n < w * .28: o[p] = 'C'
    lay(px, o)
def front(px, q):
    p = pose(q); lv = q.lv; b, h = q.b, q.h; T = [(x, y - b * (1 - j), r) for j, (x, y, r) in enumerate(p['trunk'])]; top = round(p['top']) - h; e = ears(q); q.rim = []; two = lambda P, s: [(x * s, y) for x, y in P]
    for s in (1, -1): q.rim.append(wing(px, q, (p['root'][0] * s, p['root'][1] - b), (p['wrist'][0] * s, p['wrist'][1] - b), [(x * s, y - b) for x, y in p['lobes']], (p['at'][0] * s, p['at'][1])))
    low = lv == 3 and q.open <= .5
    if not low: tail(px, q, p['tail'], True)
    for s in (1, -1): limb(px, q, two(p['hind'], s), s > 0 or q.open > .5 or lv == 2, True, True)
    S = [(s * p['hind'][0][0] + x - 1, p['hind'][0][1] + y + 2, a) for s in (1, -1) for x, y, a in SPOTS[lv][:3]] if lv == 3 and not low else []
    for j, (x, y, a) in enumerate(S): mark(px, q, x, y, a, j)
    if low: tail(px, q, p['tail'], True)
    lay(px, sol(T))
    if low: px.update({(x, y): 'k' for x in range(-5, 6) for y in range(-8, 0)})     # the dark under the breast
    for s in (1, -1): limb(px, q, two(p['fore'], s), False, False, True)
    r = p['ruff']; fur(px, q, r[0], r[1] - b, r[2], r[3], 'BC', {1: 9, 2: 10, 3: 14}[lv])
    [ear(px, lv, (s * a[0], top + a[1]), (s * mix(a[2], a[4], q.open), top + mix(a[3], a[5], q.open) - e[s > 0]), a[6], s > 0 and k > 0) for k, a in list(enumerate(EARF[lv]))[::-1] for s in (1, -1)]
    H = (GAPE if q.glow > .55 else FACE)[lv]; face(px, shut(H) if q.blink else H, 0, top)
    q.mouth = 0, top + {1: 11, 2: 13, 3: 15}[lv]; q.spots = S
def face(px, H, x, y):
    for j, r in enumerate(H.strip('\n').split('\n')):
        n = len(r)
        for i, c in enumerate(r):
            if c not in '. ': far = n - 1 - i; px[x - far, y + j] = c; px[x + far, y + j] = {'A': 'B', 'B': 'C' if far > n * .66 - j * .1 else 'B'}.get(c, c)
def body(px, q): (side if q.side else front)(px, q)
def lift(q): return round({1: 3, 2: 0, 3: 0}[q.lv] * bump(q.t, 36, 42, 43, 50))
def over(put, q):
    """his fire: the rings let their light go; it runs out along the wings' rim and burns there, a low torn hem of flame; 1 only sneezes one"""
    if q.lv == 1:
        x, y = q.mouth
        for i in range(2):                                            # past the snout and up between the eyes from the front, off his nose from the side
            age = q.t - 47 - i * 7
            if 0 <= age < 13: spark(put, x + (1 + age * .8 if q.side else math.sin(age * .5 + i * 3) * 1.2), -y - 1 + age * (.5 if q.side else 1.7), age / 13, i)
        return
    for j, r in enumerate([q.rim] if q.side else q.rim): hem(put, q, r, j)
    for i, (x, y, at) in enumerate(q.spots[::2] if q.side else []):
        age = q.t - 46 - at * 18; life = 24
        if 0 <= age < life: spark(put, x + 1 + math.sin(age * .35 + i * 2) * 1.6 + (noise(i, 1) - .5) * .4 * age, 1 - y + age * 1.2, age / life, i, False)
def hem(put, q, R, j):
    """flame along the outer rim: tongues on a closed seam of light, they lean out and up, high near the first finger, gone at the hip"""
    a = ease(q.t, 45, 56); z = ease(q.t, 62, 74); P = []; o = {}
    if a <= 0 or z >= 1: return
    for u, v in zip(R[:-2], R[1:-1]): n = max(1, round(math.hypot(v[0] - u[0], v[1] - u[1]) * 2)); P += [mix(u, v, m / n) for m in range(n)]
    n = len(P); high = {2: 5, 3: 7}[q.lv]; s = -1 if P[n // 2][0] < P[0][0] else 1
    for i, (x, y) in enumerate(P):
        v = i / n
        if v > a or v < z: continue
        c = i / 13 - q.t * .1 + j * .37; u = c % 1; tooth = ((1 - u) ** 1.3 if u > .18 else u / .18) ** (1 + 4 * z); h = high * (1 - .5 * v) * min(1, (a - v) * 6 + .2) * (min(1, (v - z) * 5) if z else 1) * (.18 + tooth * (.45 + .75 * noise(math.floor(c), 5 + j))) + 1
        b = P[min(n - 1, i + 2)]; e = P[max(0, i - 2)]; tx, ty = b[0] - e[0], b[1] - e[1]; m = math.hypot(tx, ty) or 1; nx, ny = ty / m * -s, tx / m * s; nx, ny = (nx, ny) if nx * s - ny > 0 else (-nx, -ny); dx, dy = nx * .55 + s * .1, ny * .45 - .75
        for k in range(-2 if h > 2 else -1, math.ceil(h * 2)): w = k / 2 / h; g = (round(x + dx * k / 2), round(y + dy * k / 2)); c_ = 'F' if w < .3 and h > 3 else 'G' if w < .62 and h > 2 else 'H'; o[g] = min(o.get(g, c_), c_, key='FGH'.index)
    put({(x, y - 1): c for (x, y), c in o.items() if sum((x + g, y + k) in o for g, k in ((1, 0), (-1, 0), (0, 1), (0, -1))) > 1 or o.get((x, y + 1))}, 0, 0, 0)
def spark(put, x, up, k, i, big=False):
    """a small flame that thins as it climbs"""
    g = ['.n..\nnHn.\nnGHn\nnFGHn\nnFFGn\n.nnn.' if big else '.nn.\nnHn.\nnGHn\nnFGn\n.nn.', '.n.\nnHn\nnGn\n.n.', '.n\nHn\nH.', 'H\nn'][min(3, int(k ** 1.7 * 4.2))].split('\n'); put({(a - 1, b - len(g) + 1): {'n': 'H', 'H': 'G'}.get(c, c) for b, r in enumerate(g) for a, c in enumerate(r) if c != '.'}, x, 0, up)
