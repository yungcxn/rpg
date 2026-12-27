"""wyvern: number 4, no forelegs. The arm is one long Z: shoulder, elbow over the back, knuckle claw in the grass, the fingers folded up behind it. He crawls on all four, draws light out of the ground through the claws and vaults off his arms.
SIDE, FRONT: per level the poses rest, low (before the vault), up (in the air); a pose is points only, arm lengths U F, the elbow is found by knee()"""
from night import *
import re
COAT = 'violet'
TONES = dict(black=dict(M='n', N='k'))

HEAD = {1: '''
........kkkk..
.....kkkAAABk.
...kkAABBBBBBk
..kAABBBBBBkBk
.kABkkkkBBBBCk
.kABkWsksBBCk.
kABBksskskCkk.
kABBksskskkMk.
kBBBBkkkBkMMk.
kBBBBBBCkMNk..
.kBBBCCkMNk...
..kkCCkNkk....
....kkkk......''',
2: '''
...........kkkk..
........kkkAAABk.
......kkAABBBBBBk
....kkAABBBBBkBBk
...kAABkkkkBBBBCk
..kABBkWsksBBBCk.
.kABBBkkskkkCCkk.
.kABBBBkkkkBCkMk.
.kBBBBBBBBCCkMMk.
.kBBBBBBBCkkMMk..
.kBBBBBCCkMMNk...
..kBBBCCkMNNk....
...kkCCkNNkk.....
.....kkkkk.......''',
3: '''
..............kkkk..
...........kkkAAABk.
.........kkAABBBBBBk
.......kkAABBBBBkBBk
.....kkAABBBBBBBBBCk
....kAABkkkkkBBBBCCk
...kABBkWskskBBBCCk.
..kABBBksskskBBCkkk.
..kABBBBkskkkBCCkMMk
..kBBBBBBkkkkBCkMMk.
..kBBBBBBBBCCkkMMk..
..kBBBBBBBCCkMMMk...
..kBBBBBBCCkMMNk....
...kBBBCCCkMNNk.....
....kkBCCkNNkk......
......kkkkkk........'''}
OPEN = {1: '''
......kkkk....
....kkAABBkk..
..kkAABBBBBBk.
.kAABBBBBBkBBk
kABkkkkBBBBCCk
kABkWsksBCkkk.
kABksskskCkHk.
kABksskskkGHk.
kBBBBkkBkHGkkk
kBBBBBCkHGkMMk
.kBBBCCkkkMMk.
..kkCCNNMMkk..
....kkkkkk....''',
2: '''
.........kkkk....
......kkkAABBkk..
....kkAABBBBBBBk.
..kkAABBBBBBkBBBk
.kAABkkkkBBBBCCCk
.kABkWsksBBCCkkk.
kABBkkskkkCkkHk..
kABBBkkkkCkGHHk..
kBBBBBBBCkGFGHkk.
kBBBBBBCCkGGHkMMk
.kBBBBBCkHHkkMMk.
.kBBBBCCkkkMMMk..
..kkBCCNNMMMkk...
....kkkkkkkk.....''',
3: '''
............kkkk....
.........kkkAABBkk..
.......kkAABBBBBBBk.
.....kkAABBBBBBBkBBk
....kAABBBBBBBBBBCCk
...kABBkkkkkBBBCCCk.
..kABBkWskskBBCCkkk.
.kABBBksskskBBCkWk..
.kABBBBkskkkBCkHk...
.kBBBBBBkkkkCkGHk...
.kBBBBBBBBBCkGFGHkk.
.kBBBBBBBBCCkFGHkWMk
.kBBBBBBBCCkGGHkMMk.
..kBBBBBCCkHHkkMMk..
..kBBBCCCNkkkMMMk...
...kkBCCNNMMMMkk....
.....kkkkkkkkk......'''}
FACE = {1: '''
....kkkkk
..kkAAABB
.kABBBBAA
kABBBBABB
kBkkkBBkB
kkWskkBBB
kkssksBBB
.kksskCBB
.kBkkCCkk
..kBCkkBA
..kkkBBBB
....kNMMB
.....kkkk''',
2: '''
......kkkk
...kkkAABB
.kkAABBBAA
kABBBBBABB
kBBBBBABkB
kBkkkkBBBB
kkWskskBBB
.kksskskBB
.kCkssCBBB
..kBkkCCkk
..kBBCkkBA
...kBkBBBB
...kkNMMBB
....kkNMMM
.....kkNNN
.......kkk''',
3: '''
.......kkkkk
....kkkAAABB
..kkAABBBAAA
.kABBBBBABBB
kABBBBBABBBB
kBBAAABABkBB
kBkkkkkBBkBB
kkWskskkBBBB
.kksskskCBBB
.kCkssskCBBB
.kBCkkkCCkkk
..kBBCCkkBAA
..kkBCkBBBBB
...kkNMMBBBB
....kkNMMMMM
.....kkNNNMM
......kkNMNN
........kkkk'''}
GAPE = {1: '''
....kkkkk
..kkAABAA
.kABBBABB
kBkkkBBkB
kkWskkBBB
kkssksBBB
.kksskCkk
.kCkkCkHG
.kCCCkHGF
..kCNkHGG
..kkNNkHH
....kNMkk
.....kkkk''',
2: '''
......kkkk
...kkkAABB
.kkAABBBAA
kABBBBBABB
kBkkkkABkB
kkWskskBBB
.kksskskBB
.kCkssCBkk
..kCkkCkWH
..kCCCkHGG
..kCCNkHGF
...kkNkHGG
....kNMkHH
.....kNMkk
......kkkk''',
3: '''
.......kkkkk
....kkkAAABB
..kkAABBBAAA
.kABBBBBABBB
kABBAAABABkB
kBkkkkkBBBkB
kkWskskkBBBB
.kksskskCBBB
.kCkssskCBkk
.kCCkkkCkkWH
.kCCCCCkWHGG
..kCCCNkHGGF
..kkCCNkHGFF
...kkNNNkHGF
....kkNMkHHG
.....kkNMkkk
.......kkkkk'''}
SKULL = {1: (1, 9), 2: (3, 11), 3: (4, 12)}                       # where the neck meets the grid

SIDE = {
 1: dict(rest=dict(trunk=[(-6, -6, 4), (-2, -7, 4.2), (2, -8.5, 4.2)], neck=[(2, -9, 3.6), (4, -12, 3.2), (5, -14, 3)], ears=[(-6, 1), (-5, 7)], sh=(1, -9), kn=(8, -1), U=10, F=21, tips=[(-9, -22), (-14, -15), (-15, -5)], at=(-6, -2),
                    far=(3, -1), hind=(-3, 0), tail=[(-8, -3, 2.4), (-13, -2, 1.7), (-15, -6, 1.1)]),
         low=dict(trunk=[(-6, -6, 4), (-2, -6, 4.2), (2, -7, 4.2)], neck=[(2, -7.5, 3.6), (5, -10, 3.2), (6, -12, 3)], sh=(2, -8), tips=[(-10, -19), (-16, -11), (-15, -3)], ears=[(-6, 1), (-6, 5)]),
         up=dict(trunk=[(-5, -7, 4), (-2, -9.5, 4.2), (1, -12.5, 4.2)], neck=[(1, -13, 3.6), (4, -17, 3.2), (5, -19, 3)], ears=[(-7, -4), (-7, 1)], sh=(0, -14), kn=(-5, -25), U=7, F=9, tips=[(-15, -33), (-21, -23), (-18, -13)], at=(-6, -8),
                 far=(3, -3), hind=(-2, 0), tail=[(-8, -5, 2.4), (-14, -6, 1.6), (-18, -10, 1)])),
 2: dict(rest=dict(trunk=[(-8, -15.5, 3.4), (-2, -17, 3.2), (4, -19, 4)], neck=[(4, -20, 3.4), (7.5, -24, 2.7), (6.5, -29, 2.5)], ears=[(-7, 5), (-7, 9)], sh=(4, -19), kn=(10, -1), U=10, F=27.5, tips=[(-19, -29), (-22, -22), (-19, -13)], at=(-8, -14),
                    far=(2, -5), hind=(-9, 0), tail=[(-9, -14, 2.6), (-14, -8, 2), (-20, -5, 1.4), (-24, -7, .8)]),
         low=dict(trunk=[(-9, -11, 3.8), (-3, -11, 3.6), (4, -11.5, 4.4)], neck=[(4, -13, 3.7), (8, -15, 3), (9, -19, 2.8)], sh=(4, -13), tips=[(-23, -29), (-29, -21), (-28, -13)], ears=[(-9, 1), (-9, 5)]),
         up=dict(trunk=[(-8, -13, 3.8), (-3, -17, 3.6), (2, -22, 4.4)], neck=[(2, -23, 3.7), (6, -28, 3), (7, -33, 2.8)], ears=[(-9, -4), (-9, 1)], sh=(0, -23), kn=(-5, -44), U=11, F=16, tips=[(-24, -58), (-35, -44), (-31, -26)], at=(-9, -13),
                 far=(12, -6), hind=(-8, 0), tail=[(-10, -12, 2.8), (-17, -10, 2), (-24, -11, 1.4), (-29, -16, .8)])),
 3: dict(rest=dict(trunk=[(-11, -11.5, 4.8), (-3, -12, 5), (5, -11.5, 6)], neck=[(6, -13, 5), (10, -17, 4.2), (10, -23, 3.7)], ears=[(-9, 4), (-9, 9)], sh=(4, -13), kn=(13, -1), U=17, F=32, tips=[(-13, -38), (-21, -34), (-25, -26)], at=(-10, -13),
                    far=(3, -4), hind=(-10, 0), tail=[(-13, -10, 3.6), (-18, -6, 2.6), (-21, -6, 1.7), (-22, -11, 1)]),
         low=dict(trunk=[(-11, -10, 4.8), (-3, -9, 5), (4, -8.5, 6)], neck=[(5, -10, 5), (10, -13, 4), (11, -18, 3.6)], sh=(3, -11), tips=[(-19, -35), (-25, -28), (-27, -20)], ears=[(-11, 0), (-11, 5)]),
         up=dict(trunk=[(-10, -13, 4.8), (-3, -17, 5), (4, -22, 6)], neck=[(5, -24, 5), (10, -29, 4), (11, -34, 3.6)], ears=[(-11, -5), (-12, 1)], sh=(2, -25), kn=(-4, -48), U=13, F=17, tips=[(-28, -66), (-43, -49), (-40, -28)], at=(-11, -14),
                 far=(15, -5), hind=(-12, 0), tail=[(-13, -11, 3.6), (-20, -8, 2.6), (-27, -8, 1.7), (-33, -12, 1)]))}
FRONT = {
 1: dict(rest=dict(top=-24, trunk=[(0, -9, 5), (0, -5, 4.5)], sh=(4, -9), kn=(9, -1), U=6, F=10, tips=[(15, -14), (17, -9), (15, -3)], at=(4, -4), ears=[(17, -17)], hind=(3, 0), knee=(5, -4), tail=[(4, -4, 2), (11, -2, 1.6), (14, -6, 1)]),
         low=dict(top=-20, trunk=[(0, -6, 5), (0, -4, 4.5)], sh=(4, -8), ears=[(17, -12)]),
         up=dict(top=-27, trunk=[(0, -12, 4.6), (0, -7, 4)], sh=(4, -14), kn=(12, -24), U=7, F=8, tips=[(22, -32), (25, -21), (19, -11)], at=(4, -8), ears=[(18, -31)], hind=(5, -2), knee=(6, -6), tail=[(4, -4, 2), (12, -5, 1.6), (16, -9, 1)])),
 2: dict(rest=dict(top=-36, trunk=[(0, -16, 5.2), (0, -12, 4.4)], sh=(5, -16), kn=(11, -1), U=8, F=17, tips=[(19, -24), (23, -18), (22, -10)], at=(4, -12), ears=[(18, -29), (13, -23)], hind=(3.4, 0), knee=(5.4, -7), tail=[(3, -10, 2), (11, -4, 1.8), (17, -4, 1.3), (21, -9, .8)]),
         low=dict(top=-30, trunk=[(0, -11, 5.2), (0, -9, 4.4)], sh=(6, -13), ears=[(20, -21), (15, -16)]),
         up=dict(top=-39, trunk=[(0, -20, 4.8), (0, -13, 3.8)], sh=(5, -23), kn=(17, -40), U=10, F=15, tips=[(35, -53), (40, -36), (31, -20)], at=(4, -14), ears=[(21, -45), (18, -33)], hind=(6, -6), knee=(7, -12), tail=[(0, -11, 2.4), (2, -4, 2), (10, -1, 1.4), (17, -5, .8)])),
 3: dict(rest=dict(top=-38, trunk=[(0, -14, 7), (0, -9, 6)], sh=(8, -13), kn=(14, -1), U=10, F=18, tips=[(22, -25), (25, -19), (24, -11)], at=(6, -10), ears=[(20, -30), (15, -23)], hind=(4, 0), knee=(6, -6), tail=[(4, -8, 3), (13, -4, 2.4), (16.5, -4.5, 1.7), (18.5, -8.5, 1)]),
         low=dict(top=-30, trunk=[(0, -10, 7), (0, -7.5, 6.6)], sh=(8, -11), tips=[(24, -23), (27, -17), (26, -9)], ears=[(23, -20), (18, -14)]),
         up=dict(top=-43, trunk=[(0, -23, 6.6), (0, -16, 4.4)], sh=(7, -25), kn=(21, -44), U=12, F=18, tips=[(41, -60), (46, -40), (40, -23)], at=(5, -18), ears=[(25, -48), (21, -35)], hind=(7, -9), knee=(9, -14), tail=[(0, -14, 3), (3, -5, 2.4), (12, -1, 1.7), (20, -5, 1)]))}

def sol(P, tones='ABCD', cut=(.3, .03, -.55), n=5, raw=False):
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
def knee(a, b, u, f, side):
    """two bones from a to b: the joint, on the given side of the way"""
    dx, dy = b[0] - a[0], b[1] - a[1]; d = max(.1, math.hypot(dx, dy)); k = (d * d + u * u - f * f) / (2 * d); k = max(-u, min(u, k)); h = math.sqrt(max(0, u * u - k * k)); return a[0] + dx / d * k + dy / d * h * side, a[1] + dy / d * k - dx / d * h * side
def turn(a, p, w, r, k):
    """a finger from one pose to the next by its angle and length, not straight through the body"""
    (x, y), (u, v) = [(p[0] - a[0], p[1] - a[1]), (r[0] - w[0], r[1] - w[1])]; s, e = math.atan2(y, x), math.atan2(v, u); d = (e - s + math.pi) % (2 * math.pi) - math.pi; l = mix(math.hypot(x, y), math.hypot(u, v), k); return s + d * k, l
def line(a, b):
    n = max(1, round(max(abs(b[0] - a[0]), abs(b[1] - a[1])))); return [(round(mix(a[0], b[0], i / n)), round(mix(a[1], b[1], i / n))) for i in range(n + 1)]
def pose(q):
    P = (SIDE if q.side else FRONT)[q.lv]; r, l, u = ({**P['rest'], **P[n]} for n in ('rest', 'low', 'up')); t = q.t
    a = bump(t, 24, 34, 34, 40) + .55 * bump(t, 76, 82, 83, 94); k = q.open; over = .07 * bump(t, 40, 44, 45, 52); o = {}
    late = snap(t, 37, 46) if t < 50 else k                          # the breast goes up first, over arms that still stand: he pushes off
    for n in r:
        if n != 'tips': o[n] = mix(mix(r[n], l[n], a), u[n], late if n in ('kn', 'U', 'F', 'far', 'hind', 'knee') else k)
    o['late'] = late; s = late + over; k = late; o['tips'] = []
    for i, tip in enumerate(r['tips']):
        e = clamp((s * 1.18 - .09 * i)) if k < 1 else 1 + over; g, m = turn(r['kn'], mix(tip, l['tips'][i], a), u['kn'], u['tips'][i], e); g += math.sin((t - 48) * .3 - i * .5) * .08 * k * (-1 if u['kn'][0] < u['sh'][0] or u['sh'][0] < 0 else 1); o['tips'].append((o['kn'][0] + math.cos(g) * m, o['kn'][1] + math.sin(g) * m))
    return o
def step(q, a, b, S=6, A=2, B=32): return (-S * clamp((q.t - A) / (B - A)) + S * ease(q.t, a, b), bump(q.t, a, (a + b) / 2, (a + b) / 2, b)) if A < q.t < B else (0, 0)
def vault(q): return max(0, bump(q.t, 37, 46, 64, 77)) * {1: 2, 2: 5, 3: 9}[q.lv]
def lift(q): return round(vault(q) + (math.sin((q.t - 46) * .3) * .8 * q.open if q.lv > 1 else 0))
def shadow(q): return {1: 13, 2: 15, 3: 19}[q.lv] - round(vault(q) * .5)

def wing(px, q, sh, el, wr, tips, at, far=False):
    """skin first, a panel between each two fingers, deep behind the finger that casts on it, then the bones"""
    M, N = ('N', 'N') if far and q.open > .3 else ('N', 'D') if far else ('M', 'N'); k = q.open; skin = {}; F = list(tips) + [at]; cx = lambda a, b, g: mix(mix(a, b, .5), wr, g)
    for i, (a, b) in enumerate(zip(F, F[1:])):
        last = i == len(F) - 2; g = (.12 + .16 * k) if not last else .1 + .12 * k; mid = cx(a, b, g); edge = [(a[0], a[1], 0), (*mix(mix(a, b, .28), wr, g * .8), 0), (*mid, 0), (*mix(mix(a, b, .74), wr, g * .8), 0), (b[0], b[1], 0)]
        if q.lv == 3 and k > .3: edge.insert(3, (*mix(mix(a, b, .58), wr, g * (2 if i != 1 else 2.6)), 0))
        p = poly([wr] + [e[:2] for e in edge] + ([sh, el] if last else []), M); s, e = math.atan2(a[1] - wr[1], a[0] - wr[0]), math.atan2(b[1] - wr[1], b[0] - wr[0]); d = (e - s + math.pi) % (2 * math.pi) - math.pi
        for x, y in p:
            v = ((math.atan2(y - wr[1], x - wr[0]) - s + math.pi) % (2 * math.pi) - math.pi) / (d or 1)
            if v < (.36 + .1 * math.sin(i * 2)) * (.5 if far and k > .3 else 1): p[x, y] = N
        skin.update(p)
    lay(px, skin)
    for i, f in enumerate(tips[::-1]):
        way = line(wr, f)
        for j, (x, y) in enumerate(way):
            if far: px[x, y] = 'k'; continue
            px[x, y] = 'B'
            if k > .3 or i == len(tips) - 1 or j > len(way) * .55: px[x, y + 1] = 'k'
    return skin
def arm(px, q, sh, el, wr, far=False, cut=(.3, .03, -.55)):
    T = 'BCDD' if far else 'ABCD'; z = .7 if far and q.open > .3 else 1; r = [v * z for v in {1: (2.4, 1.7, 1.4), 2: (2.7, 1.7, 1.4), 3: (3.8, 2.4, 1.7)}[q.lv]]
    lay(px, sol([(*sh, r[0]), (*mix(sh, el, .6), r[0] * .8), (*el, r[1])], T, cut)); lay(px, sol([(*el, r[1] * .95), (*mix(el, wr, .28), r[1] * 1.25), (*mix(el, wr, .62), r[1] * .9), (*wr, r[2] * .95)], T, (.3, -.2, -.7)))
def spur(px, el, s):
    """3 only: a thorn at the elbow"""
    x, y = el; o = poly([(x - 2, y + 1), (x - 2 * s, y - 7), (x + 2, y)], 'B'); lay(px, o); t = min(o, key=lambda k: k[1]) if o else None
    if t: px[t] = 'A'
def claw(px, q, wr, far=False):
    """the knuckle: a pad and the claw before it"""
    x, y = round(wr[0]), round(wr[1]); a = 'C' if far else 'B'; w = 'y' if far else 'W'
    grid(px, {1: f'''
.kkk.
k{a}{a}kk
k{a}Ck{w}
.kkkk''', 2: f'''
.kkkk.
k{a}{a}{a}kk
kC{a}Ck{w}
.kkkkk''', 3: f'''
..kkkk..
.k{a}{a}{a}kk.
k{a}{a}{a}Ck{w}k
kCC{a}Ck{w}{w}
.kkkkkkk'''}[q.lv], x - (2 if q.lv < 3 else 3), y - {1: 2, 2: 2, 3: 3}[q.lv])
def leg(px, q, hip, foot, far=False):
    T = 'BCDD' if far else 'ABCD'; r = {1: (3.2, 1.6), 2: (3.6, 1.6), 3: (4.8, 2)}[q.lv]; fx, fy = foot; h = {1: 3, 2: 5, 3: 4.5}[q.lv]; heel = (fx - 2.5, fy - h); knee_ = (hip[0] + {1: 4, 2: 5, 3: 5}[q.lv], mix(hip[1], fy, .5))
    lay(px, sol([(*heel, r[1]), (fx - 1, fy - 1.5, r[1])], T)); lay(px, sol([(*hip, r[0]), (*mix(hip, knee_, .7), r[0] * .85), (*heel, r[1])], T)); a = 'C' if far else 'B'; w = 'y' if far else 'W'; x, y = round(fx), round(fy)
    grid(px, f'''
.kkkk.
k{a}{a}{a}kk
k{a}Ck{a}{w}
kkkkkk''' if q.lv > 1 else f'''
.kkk.
k{a}{a}kk
kkkk{w}''', x - 2, y - (3 if q.lv > 1 else 2))
def fins(px, q, tail, side):
    (a, b, _), (x, y, _) = tail[-2:]; g = math.atan2(y - b, x - a); L = {1: 6, 2: 7, 3: 8.5}[q.lv]; at = lambda d, l: (x + math.cos(g + d) * l, y + math.sin(g + d) * l)
    for s in ((-1,) if q.lv == 1 else (1, -1)):
        s *= 1 if x < a else -1; f = 1 if s > 0 or q.lv == 1 else 0; lay(px, poly([at(3.1, 1.5), at(s * 1.3, L * .45), at(s * .85, L), at(s * .35, L * .72), at(s * .1, L * .5)], 'M' if f else 'N'))
        for x1, y1 in line((x, y), at(s * .85, L * .8)): px[x1, y1] = 'B'
def ear(px, q, root, d, w, tone='ABCD', inner=None):
    x, y = root; e = (x + d[0], y + d[1]); m = mix(root, e, .5); lay(px, sol([(x, y, w * .7), (*m, w), (*e, .5)], tone))
    if inner:
        for x, y in line(mix(root, e, .3), mix(root, e, .75)): px[x, y + 1] = inner
def bones(q, *paths):
    """the light in the bones: climbs from the claws while he draws it, stands while he hangs, fades"""
    o = {}; go = ease(q.t, 16, 42); off = ease(q.t, 66, 84); b = 'H'
    if not 0 < go or off >= 1: return o
    for path in paths:
        n = len(path)
        for i, (x, y) in enumerate(path):
            v = i / n
            if v < go * 1.25 and v >= off * 1.05: d = go * 1.25 - v; o[x, y] = 'F' if d < .1 and go < 1 else 'G' if d < .35 or (q.open > .5 and (i + q.t) % 9 < 3) else 'H'
    return o

def fingers(px, q, wr, tips):
    """in the air the light runs on out of the wrist into the fingers: 2 the first one, 3 all, and it drips off their ends"""
    if q.lv < 2 or q.open < .5: return
    go = ease(q.t, 42, 50); off = ease(q.t, 58, 72)
    for f in tips[:1 if q.lv == 2 else 3]:
        way = line(wr, f); n = len(way)
        for i, p in enumerate(way):
            v = i / n
            if off * 1.1 <= v < go * 1.1: px[p] = 'F' if go < 1 and go * 1.1 - v < .15 else 'G' if (i - q.t) % 11 < 4 else 'H'
def flat(put, q):
    """he draws it out of the ground: the grass goes dark round the claws, light runs to them in roots"""
    go = ease(q.t, 12, 24) - ease(q.t, 30, 37); R = {1: 4, 2: 5.5, 3: 7.5}[q.lv] * go
    if R < 1: return
    for j, (x, up) in enumerate(q.claws):
        x = round(x); put({(a, b): 'g' for a in range(-9, 10) for b in range(-4, 5) if math.hypot(a, b * 1.9) < R + noise(a, b, j) * 2 - .6}, x, 0); o = {}
        n = {1: 2, 2: 3, 3: 5}[q.lv]; fade = q.t > 30
        for r in range(n):
            g = (r + .3 + j * .5) * 2 * math.pi / n; L = round((R + 3) * (.8 + .5 * noise(r, j, 4))); run = (q.t * .7 + r * 3) % 9; last = None
            for i in range(2, L):
                w = math.sin(i * .8 + r * 2) * .3; k = round(math.cos(g + w) * i), round(math.sin(g + w) * i * .55); hot = (i + run) % 9 < 3
                if fade and not hot: last = k; continue
                for v in line(last, k) if last else [k]: o[v] = 'G' if hot else 'H'
                last = k
        put(o, x, 0)
def over(put, q):
    """his fire: a torn breath up into the sky, from the front past the snout, between the eyes, 1 only a hiccup of it"""
    up = lift(q); lv = q.lv
    for s in (1,):
        x, y = q.mouth; g = -.75 if q.side else -math.pi / 2; small = 1
        if lv > 1: breath(put, q, x, y, up, g, {2: 16, 3: 25}[lv] + (0 if q.side else 4), {2: 3.8, 3: 6}[lv], -s * q.side)
        n = {1: 5, 2: 8, 3: 14}[lv]
        for i in range(n):
            age = q.t - 47 - i * 22 / n
            if 0 <= age < 10 and (lv == 1 or i % 3 == 0): k = noise(i, 7 + s) - .5; d = {1: 2, 2: 8, 3: 14}[lv] * small; put({(0, 0): 'FGGH'[int(age // 4)], (0, -1): 'GHHn'[int(age // 4)]}, x + math.cos(g) * (d + age * .6) + k * age * .5, 0, up - y - math.sin(g) * d + age * .9)
def breath(put, q, x, y, up, g, L, W0, turn):
    """a torn flame: it leaves the mouth with a gap before the lips, grows wider, barbs run out along both its edges, its end tears off in tongues"""
    a = ease(q.t, 44, 52); z = ease(q.t, 60, 72); o = {}; gap = 2; barb = lambda v: (v % 1) ** 1.6
    if a <= 0 or z >= 1: return
    for i in range(-48, 49):
        for j in range(-52, 12):
            r0 = math.hypot(i, j); e = g + turn * min(1.3, r0 / L) * .4; r = i * math.cos(e) + j * math.sin(e); v = (r - gap) / L; d = -i * math.sin(e) + j * math.cos(e)
            if v < 0 or v > a * 1.15 or v < z * 1.15: continue
            d += math.sin(r * .3 - q.t * .55) * W0 * .34 * v; w = (.9 + W0 * v ** .75) * (.5 + .62 * barb(r / (4.5 + W0) - q.t * .19 + (.45 if d > 0 else 0))); w = max(1.05, w * (min(1, .45 + (v - z) * 6) if z > 0 else 1))
            tear = abs(d + W0 * .5 * math.sin(r * .17 - q.t * .2)) if v > a * .62 else 9; end = (v - a * .62) / (a * .53)
            k = abs(d) / w + z * (.15 + .75 * soft(i * .9 + 40, j * .9 + 60 + q.t * .8, 5))
            if k > 1 or tear < end * 1.9 - .2 or (end > 0 and k > 1.15 - end * .75 * (1 if int(d > 0) else .6)): continue
            o[i, j] = 'F' if k < .5 and v < .4 * a and (q.side or v > .12) else 'G' if k < .62 and v < .8 else 'H'
    todo = set(o)
    while todo:                                                       # crumbs of light under four px are not drawn
        c = [todo.pop()]
        for i, j in c:
            for p in ((i + 1, j), (i - 1, j), (i, j + 1), (i, j - 1)):
                if p in todo: todo.discard(p); c.append(p)
        if len(c) < 5: [o.pop(p) for p in c]
    put({(x + i, y + j): c for (i, j), c in o.items()}, 0, 0, up)
def side(px, q):
    p = pose(q); lv = q.lv; b, h = q.b, q.h; dy = lambda v, k=1: (v[0], v[1] - b * k, *v[2:]); T = [dy(v, j / 2) for j, v in enumerate(p['trunk'])]; sh = dy(p['sh']); ground = 1 - q.open
    na, fa, nh, fh = step(q, 10, 19), step(q, 24, 32), step(q, 3, 11), step(q, 17, 25); A = {1: 2, 2: 3, 3: 3}[lv]
    kn = (p['kn'][0] + na[0], p['kn'][1] - na[1] * A); shift = lambda f, w, w0: [(x + (w[0] - w0[0]) * .8, y + (w[1] - w0[1]) * .8) for x, y in f]; el = knee(sh, kn, p['U'], p['F'], -1); tips = shift(p['tips'], kn, p['kn'])
    fx, fy = p['far']; fw = (p['kn'][0] + fx * (1 if q.open else 1) + fa[0], p['kn'][1] + (fy if q.open > .3 else 0) * q.open - fa[1] * A); fs = (sh[0] + 3, sh[1]); fel = knee(fs, fw, p['U'], p['F'], -1); k = mix(3, fx, q.open); ftips = [(x + k + (8 - i * 1.5) * q.open * (lv / 3) + fa[0] * .8, y + mix(2, fy, q.open)) for i, (x, y) in enumerate(p['tips'])]
    sway = math.sin(2 * math.pi * q.t / 96); tail = [(x, y - b * .5 + math.sin(2 * math.pi * q.t / 48 - j) * j * .45, r) for j, (x, y, r) in enumerate(p['tail'])]
    wing(px, q, fs, fel, fw, ftips, p['at'], True); arm(px, q, fs, fel, fw, True)
    if p['late'] < .5: claw(px, q, fw, True)
    hip = T[0][:2]; tuck = q.open * (lv > 1); hx, hy = p['hind']; leg(px, q, (hip[0] + 3, hip[1] + 1), (hx + 5 + fh[0] * .8, hy - fh[1] * 2 - tuck * 1), True)
    lay(px, sol(tail)); fins(px, q, tail, True); lay(px, sol(T)); leg(px, q, hip, (hx + nh[0] * .8, hy - nh[1] * 2))
    N = [(x, y - b, r) for x, y, r in p['neck']]; N[-1] = (N[-1][0], N[-1][1] - h + b, N[-1][2]); gx, gy = SKULL[lv]; ox, oy = round(N[-1][0]) - gx - 1, round(N[-1][1]) - gy; twitch = 2 * bump(q.t, 6, 8, 9, 12) + 2 * bump(q.t, 86, 88, 89, 92); e1, e2 = p['ears']; root = (ox + gx + (1 if lv > 1 else 1), oy + gy - 5)
    low = 2 * (1 - q.open) * (lv == 1); ear(px, q, (root[0] + 2, root[1] - 2 + low), (e1[0] + 1, e1[1] - 3 + low * 1.5), {1: 1.7, 2: 1.7, 3: 2}[lv], 'BCDD')
    lay(px, sol(N)); ribs(px, q, crv([(T[-1][0] + 1, T[-1][1] + 1, T[-1][2])] + N, 4))
    H = (OPEN if q.glow > .55 else HEAD)[lv]; H = shut(H) if q.blink else H; grid(px, H, ox, oy); ear(px, q, root, (e1[0], e1[1] - twitch), {1: 2.2, 2: 2, 3: 2.4}[lv], inner='M')
    if lv > 1: ear(px, q, (root[0] - 1, root[1] + 4), (e2[0] * .6, e2[1] * .6), 1.4)
    wing(px, q, sh, el, kn, tips, p['at']); arm(px, q, sh, el, kn)
    if p['late'] < .5: claw(px, q, kn)
    if lv == 3: spur(px, el, -.5)
    px.update(bones(q, line(kn, el) + line(el, sh))); fingers(px, q, kn, tips)
    q.mouth = (ox + len(H.split('\n')[1]) - (3 if lv < 3 else 4), oy + {1: 7, 2: 9, 3: 11}[lv]); q.claws = [(kn[0] + 1, na[1]), (fw[0] + 1, fa[1])]
def shut(H):
    """lids: the eye's rows become hide, its last one the line of the lid"""
    R = H.split('\n'); E = [j for j, r in enumerate(R) if 's' in r]
    for j in E: R[j] = re.sub('[Ws][Wsk]*', lambda m: ('k' if j == E[-1] else 'B') * len(m[0]), R[j])
    return '\n'.join(R)
def ribs(px, q, C, at=.2, front=False):
    """the soft bands of throat and breast, C from breast to jaw; his light climbs in them"""
    way = 0; up = ease(q.t, 34, 48); off = ease(q.t, 68, 86); L = [0]
    for a, b in zip(C, C[1:]): L.append(L[-1] + math.hypot(b[0] - a[0], b[1] - a[1]))
    for (a, b), l0, l1 in zip(zip(C, C[1:]), L, L[1:]):
        n = max(1, round((l1 - l0) * 2)); d = math.hypot(b[0] - a[0], b[1] - a[1]) or 1; nx, ny = -(b[1] - a[1]) / d, (b[0] - a[0]) / d
        for i in range(n):
            x, y, r = mix(a, b, i / n); w = l0 + (l1 - l0) * i / n; v = w / L[-1]; j = int(w) // 3
            if int(w) % 3 == 2: continue
            hot = v < up * 1.2 and v >= off * 1.1; c = ('G' if hot and (up * 1.2 - v < .3 or (j + q.t // 3) % 4 == 0) else 'H') if hot else 'M' if int(w) % 3 == 1 or front else 'N'
            for u in range(math.ceil(r * 2)):
                u = u / 2 / r
                if front:
                    for s in (1, -1):
                        k = round(x + s * u * r * at), round(y)
                        if k in px: px[k] = c if s < 0 or hot or u < .5 else 'N'
                elif at < u <= 1.02:
                    k = round(x + nx * u * r), round(y + ny * u * r)
                    if px.get(k, '.') in 'ABCDMN' and k in px: px[k] = c
def face(px, H, x, y):
    """the whole head from its left half; the far cheek turns from the light, not the half of the face"""
    for j, r in enumerate(H.strip('\n').split('\n')):
        n = len(r)
        for i, c in enumerate(r):
            if c in '. ': continue
            far = n - 1 - i; px[x - far, y + j] = c; px[x + far + 0, y + j] = {'A': 'B', 'W': 's' if 's' in r else 'W', 'M': 'N' if far > 3 else 'M', 'B': 'C' if far > n * .62 - j * .12 else 'B'}.get(c, c)
def throat(px, q, y0, y1, w0, w1):
    """the soft skin under the jaw, from the front: folds that hang in bows, torn up as they run into the breast; his light climbs in them"""
    up = ease(q.t, 34, 48); off = ease(q.t, 68, 86)
    for y in range(round(y0), round(y1) + 1):
        v = (y - y0) / max(1, y1 - y0); w = mix(w0, w1, v)
        for x in range(-math.ceil(w), math.ceil(w) + 1):
            u = abs(x) / w; f = (y - y0 + u * u * 2.2) % 3
            if u > 1 or px.get((x, y)) not in tuple('ABCD') or (v > .45 and (f >= 2 or u > 1.25 - v * .7 + .25 * (int((y - y0) / 3) % 2) * (1 if x < 0 else -1))): continue
            hot = 1 - v < up * 1.2 and 1 - v >= off * 1.1; px[x, y] = ('G' if f < 1 and u < .6 else 'H') if hot and f < 2 else 'n' if hot else 'N' if f >= 2 or u > .72 or (x > 0 and f >= 1) else 'M'
def front(px, q):
    p = pose(q); lv = q.lv; b, h = q.b, q.h; T = [(x, y - b, r) for x, y, r in p['trunk']]; A = {1: 2, 2: 3, 3: 3}[lv]; na, fa, nh, fh = step(q, 10, 19), step(q, 24, 32), step(q, 3, 11), step(q, 17, 25); air = p['late'] > .5
    tail = [(x, y + math.sin(2 * math.pi * q.t / 48 - j) * j * .4, r) for j, (x, y, r) in enumerate(p['tail'])]; lay(px, sol(tail)); fins(px, q, tail, False); arms = []
    for s, st in ((1, fa), (-1, na)):
        sh = (p['sh'][0] * s, p['sh'][1] - b); kn = (p['kn'][0] * s, p['kn'][1] - st[1] * A); el = knee(sh, kn, p['U'], p['F'], s * 1); tips = [(x * s, y - st[1] * A * .8) for x, y in p['tips']]; wing(px, q, sh, el, kn, tips, (p['at'][0] * s, p['at'][1])); arms.append((s, sh, el, kn, tips))
    for s, st in ((1, fh), (-1, nh)):                                 # on the ground they stay in the dark under him, one toe line; only in the air they show
        x, y = p['hind']; kx, ky = p['knee']; hy = T[-1][1]; r = {1: 2.2, 2: 2.4, 3: 3.2}[lv]; T4 = 'CCCD' if not air else 'BCDD' if s > 0 else 'BBCD'; lay(px, sol([(s * x, y - 1.5 - st[1] * 2, 1.7), (s * kx, ky, r * .75), (s * 2, hy, r)], T4)); a = 'C' if s > 0 or not air else 'B'; w = 'W' if air else 'k'; v = a if air else 'B'
        grid(px, f'.kkkk.\nk{v}C{v}Ck\nk{w}k{w}kk' if lv > 1 else f'.kkk.\nk{a}{a}{a}k\nk{w}k{w}k', round(s * x) - (2 if lv == 1 else 3), round(y - st[1] * 2) - 2)
    top = round(p['top']) - h; H = (GAPE if q.glow > .55 else FACE)[lv]; R = H.strip('\n').split('\n'); w = len(R[0]); jaw = top + len(R); N = [(0, T[0][1] - 1, T[0][2] * .8), (0, jaw - 4, T[0][2] * .72)]
    lay(px, sol(T[::-1] + N)); throat(px, q, jaw - 3, T[-1][1] + 1, T[0][2] * .68, T[0][2] * .5)
    if not air:                                                       # the belly lies in the dark under the breast, in every coat
        for (x, y), c in list(px.items()):
            if abs(x) < 10 and {1: -5, 2: -12, 3: -8}[lv] + abs(x) * .3 < y < -1 and c in 'ABCDMN': px[x, y] = 'k'
    for s, sh, el, kn, tip in arms:
        arm(px, q, sh, el, kn, cut=(.3, -.3, -.8) if s < 0 else (.3, .03, -.55))
        if p['late'] < .5: claw(px, q, kn)
        if lv == 3: spur(px, el, -1.6 * s)
        px.update(bones(q, line(kn, el) + line(el, sh))); fingers(px, q, kn, tip)
    for s in (1, -1):
        for j, (x, y) in list(enumerate(p['ears'][:1 if lv == 1 else 2]))[::-1]: r = (s * (w - 3), top + {1: 5, 2: 6, 3: 7}[lv] + j * 3); ear(px, q, r, (s * x - r[0], y - h - r[1]), {1: 2.7, 2: 2.8, 3: 3.4}[lv] - j * .9, ('ABCD' if s < 0 else 'BBCD') if j == 0 else 'ACCD' if s < 0 else 'BCCD', 'M' if j == 0 else None)
    q.mouth = (0, top + {1: 9, 2: 11, 3: 12}[lv]); q.claws = [(-p['kn'][0], na[1]), (p['kn'][0], fa[1])]
    face(px, shut(H) if q.blink else H, 0, top)
def body(px, q): (side if q.side else front)(px, q)
