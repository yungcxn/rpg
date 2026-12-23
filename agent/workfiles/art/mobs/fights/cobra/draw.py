# draw.py: the cobra's whole frames from three sides, out of one rig; the stand facing right is the pick px for px
# reared: the neck sways over the coil; flat: she lies on the turf and shoots out at the heels; bare: skull and spine on the coil
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'picked'))
from base import *
import open2
SK = ('n', 'g', 'y'); OLD = ('u', 's', 'W'); ROT = ('n', 'p', 'i')
BOIL = '.ii.\nirrr\nrrrw\n.ss.'; WART = 'ss\nso'
HEAD = '''
..ggyyy....
.gggggyyy..
ggggkkgggg.
nggksskgggg
ngggkkgkkkk
.nnggkkkkW.
..nnrrrkkW.
..nngggrr..
...nnnnng..'''
GAPE = '''
...ggyyyy...
.ggggggyyyy.
gggggkkggggg
gggggsskgggg
nggggkkgkkkW
nngggkkkkkkW
.nnkkrrrk...
.nnkrrrkk...
..nnkrrrkkW.
..nnggkkkkW.
...nnngggg..'''
SHUT = '''
...gggyyg...
.gggkkgyyyg.
gggksskggggg
ngggkkgggggg
nngggggkkkkk
.nnnggggggg.
..nnnnnnnn..'''
FACE = '''
...ggyyg...
..gggyyggg.
.ggggggggg.
ggkkgggkkgg
ggsskgkssgg
ngggkgkgggn
.nkkkkkkkn.
.nkWrrrWkn.
..nkrrrkn..
...nnnnn...'''
FGAPE = '''
...ggyyg...
..gggyyggg.
.ggkgggkgg.
ggsskgkssgg
ngkkkkkkkgn
nkWkkkkkWkn
nkWkrrrkWkn
.nkkrrrkkn.
.nkWrrrWkn.
..nkkkkkn..
...ngggn...'''
FSHUT = '''
...ggyyg...
..gggyyggg.
.gkkgggkkg.
ggsskgkssgg
nggggggggggn
nnkkkkkkknn
.nngggggnn.
..nnnnnnn..'''
BACK = '''
...ggyyg...
..gggyyggg.
.gggyggggg.
ggggggggggg
gggggggnggg
nggngggnggn
.ngggggggn.
.nnggggnnn.
...nnnnn...'''
FSKULL = '''
...WWWWs...
..WWWWWWss.
.WWWWWWWWs.
sWkkkWkkkWs
sWkokWkoksu
.sskWkWkss.
..skkkkks..
.sWkWkWkWs.
.uWkkkkkWu.
..ukkkkku..
...usssu...'''
BSKULL = '''
...WWWWs...
..WWWWWWss.
.WWWWsWWWs.
sWWWWsWWWss
sWWWWsWWssu
.ssWWWWssu.
..sskWkss..
...uskus...'''
KEEP = [2]                                      # how many of her two rags of shed skin still hang: the lower one goes first
def rag(p, n, *pts): return p.shape(OLD, *pts) if n < KEEP[0] else p
def coil(p, wag=0, tones=SK):                   # from the side, the tip behind her
    p.solid(tube((-20 - wag * .5, -1 - wag * .8, .8), (-13 - wag * .5, -2 + wag * .3, 1.8), (-4, -3, 3), (6, -3, 3.4)), *tones); return p.solid(tube((9, -3, 3.4), (8, -8, 3.2), (-2, -8, 3.2), (-6, -5, 3)), *tones)
SIDE = dict(walk1=(0, 0, 0, HEAD), walk2=(2, 1, 1.6, HEAD), wind=(-7, -3, 0, SHUT), spit=(8, 4, 0, GAPE))
def reared(pose):
    dx, dy, wag, head = SIDE[pose]; p = P(); k = lambda y: max(0, (-9 - y) / 24)
    m = lambda x, y, *r: (x + dx * k(y), y + dy * k(y), *r); i = lambda x, y: tuple(round(v) for v in m(x, y)); fat = pose == 'wind'
    coil(p, wag); p.limb(SK, m(4, -9, 3.6), m(-4, -15, 4 + .8 * fat), m(-1, -23, 4.4 + .8 * fat), m(5, -29, 3.4)); f = 2.4 if fat else 0
    p.shape(SK, *[m(*q) for q in ((6, -34), (-3, -33 - f * .4), (-9 - f, -27), (-8 - f, -19), (-3, -17), (4 + f * .4, -22), (7, -28))], d=1)
    rag(p, 0, *[m(*q) for q in ((-9, -21), (-3, -20), (0, -14), (-3, -9), (-5, -14), (-8, -11))]); rag(p, 1, (3, -10), (9, -9), (10, -3), (7, -5), (5, -1), (3, -5))
    for x, y in ((-6 - f, -30), (-8 - f, -25), (-1, -13)): p.art(BOIL, i(x, y)[0] - 3, i(x, y)[1] - 2)
    for x, y in ((-3, -26), (0, -21), (-4, -3)): p.art(WART, *i(x, y))
    if fat: p.mark(ell(*m(3, -25), 2.6, 3), 'p'); p.dots('i', m(2, -26), m(3, -27))              # the throat full of it
    return p.art(head, 3 + dx, -36 + dy)
def low(pose):                                  # flat: the neck folded behind the head, then all of it thrown out
    p = P()
    if pose == 'low':
        p.solid(tube((-22, -1, .8), (-15, -2, 1.8), (-6, -3, 3), (6, -3, 3.2)), *SK); p.solid(tube((8, -3, 3.2), (2, -7, 3.4), (-9, -6, 3.2)), *SK); p.limb(SK, (-9, -7, 3.6), (-8, -13, 4.2), (0, -14, 4.6), (8, -10, 3.4))
        p.shape(SK, (-11, -14), (-6, -19), (2, -19), (8, -15), (8, -9), (-2, -10), (-9, -9), d=1); rag(p, 0, (-6, -9), (1, -10), (2, -4), (-1, -6), (-3, -2), (-6, -5))
        for x, y in ((-9, -17), (-3, -19)): p.art(BOIL, x - 2, y - 2)
        p.art(WART, 1, -15); p.art(WART, -9, -4); return p.art(HEAD, 6, -14)
    p.solid(tube((-20, -2, .8), (-14, -3, 1.8), (-7, -2, 2.6), (-1, -4, 3)), *SK); p.limb(SK, (-6, -4, 2.6), (2, -6, 3.6), (12, -5, 4), (24, -7, 3.2))
    p.shape(SK, (3, -8), (9, -14), (17, -14), (25, -10), (25, -5), (14, -3), (5, -4), d=1); rag(p, 0, (0, -6), (8, -6), (9, -1), (6, -3), (3, 0), (0, -3))
    for x, y in ((8, -14), (14, -15)): p.art(BOIL, x - 2, y - 2)
    p.art(WART, 17, -9); p.art(WART, -8, -4); return p.art(GAPE, 23, -13)
def ring(p, up, wag=0, tones=SK):               # the coil from before or behind, the tip to one side
    s = -1 if up else 1; p.solid(tube((s * 11, -3, 2.4), (s * 18, -2 + wag * .3, 1.6), (s * 23, -3 - wag, .8)), *tones)
    p.solid(tube((-12, -6, 2.8), (0, -9, 3), (12, -6, 2.8)), *tones); p.solid(tube((-13, -5, 2.8), (-6, -2.6, 3.2), (6, -2.6, 3.2), (13, -5, 2.8)), *tones); return p.solid(tube((-7, -9, 2.6), (0, -6.6, 3), (7, -9, 2.6)), *tones)
EVEN = dict(walk1=(0, 0, 0, FACE), walk2=(3, 1, 1.6, FACE), wind=(0, -3, 0, FSHUT), spit=(0, 5, 0, FGAPE))
def chevrons(p, x, y, n=3):                     # what the hood bears behind: pale bands down the spine
    for j in range(n):
        for i in range(-5 + j, 6 - j): q = (x + i, y + j * 4 + abs(i) // 2); [p.dots(v, (q[0], q[1] + d)) for d, v in ((0, 's'), (1, 'o')) if p.px.get((q[0], q[1] + d), 'k') in 'gny']
    return p
def even(pose, up):
    dx, dy, wag, head = EVEN[pose]; p = P(); k = lambda y: max(0, (-9 - y) / 24); m = lambda x, y, *r: (x + dx * k(y), y + dy * k(y), *r); i = lambda x, y: tuple(round(v) for v in m(x, y)); f = 1.18 if pose == 'wind' else 1; g = -1 if up else 1
    if up and pose == 'spit': p.art(BACK, -5, -31)
    ring(p, up, wag); p.limb(SK, m(0, -9, 4.4), m(0, -16, 4.2), m(0, -24, 4))
    hoods = [(-4, -35), (4, -35), (10, -31), (12, -25), (9, -19), (4, -14), (-4, -14), (-9, -19), (-12, -25), (-10, -31)]
    p.shape(SK, *[m(x * f, y) for x, y in hoods], d=2)
    if not up:
        p.solid(tube(m(0, -8, 3), m(0, -17, 3), m(0, -27, 4.6)), *OLD, d=1)
        for y in range(-26, -8, 3): p.mark({(round(dx * k(y)) + x, y + round(dy * k(y))) for x in range(-5, 6)}, 'u')
        if pose == 'wind': p.solid(ell(*m(0, -24), 4.4, 4), 'n', 'p', 'i')
    else: p.dots('y', *[m(x, y) for y in (-15, -12) for x in (-1, 0)]); chevrons(p, *i(0, -28))
    rag(p, 0, *[m(g * x * f, y) for x, y in ((-11, -23), (-5, -21), (-5, -14), (-7, -16), (-8, -10), (-10, -15), (-12, -14))]); rag(p, 1, *[(g * x, y) for x, y in ((4, -8), (11, -8), (11, -1), (9, -4), (7, 0), (4, -3))])
    for x, y in ((-10, -29), (11, -26), (10, -21)): p.art(BOIL, i(g * x * f, y)[0] - 2, i(x, y)[1] - 2)
    for x, y in ((7, -30), (-7, -4), (-7, -25)): p.art(WART, *i(g * x, y))
    return p if up and pose == 'spit' else p.art(BACK if up else head, -5 + dx, -38 + dy)
def lowfront(pose, up):
    p = P(); hit = pose == 'hit'
    if up and hit:
        p.art(BACK, -5, -38); p.shape(SK, (-4, -31), (4, -31), (9, -27), (8, -19), (3, -14), (-3, -14), (-8, -19), (-9, -27), d=1); p.limb(SK, (0, -24, 3.6), (0, -14, 3.6), (0, -7, 3.4)); chevrons(p, 0, -28)
        p.art(BOIL, 7, -28); p.art(BOIL, 6, -23); rag(p, 0, (-8, -21), (-3, -20), (-3, -12), (-5, -14), (-7, -10), (-9, -15)); p.solid(tube((-11, -4, 2.8), (0, -2.8, 3.2), (9, -4, 2.8)), *SK); p.solid(tube((8, -4, 2.2), (15, -2, 1.6), (21, -3, .8)), *SK); return p.art(WART, -8, -4)
    if up:
        p.art(BACK, -5, -23); p.shape(SK, (-5, -17), (5, -17), (12, -13), (12, -9), (5, -6), (-5, -6), (-12, -9), (-12, -13), d=1); chevrons(p, 0, -14, 2); p.art(BOIL, 9, -15); p.art(BOIL, -11, -11); ring_ = ((-14, -5, 2.8), (0, -2.8, 3.2), (14, -5, 2.8)); p.solid(tube(*ring_), *SK); p.solid(tube((-12, -3, 2.2), (-18, -2, 1.6), (-24, -4, .8)), *SK)
        rag(p, 0, (3, -7), (10, -8), (10, -1), (8, -4), (6, 0), (4, -2)); return p.art(WART, -7, -4)
    p.solid(tube((11, -7, 2.2), (18, -6, 1.6), (24, -8, .8)), *SK); p.solid(tube((-13, -9, 2.8), (0, -13, 3), (13, -9, 2.8)), *SK); p.solid(tube((-13, -8, 2.8), (0, -5, 3.2), (13, -8, 2.8)), *SK); p.art(WART, 9, -9)
    if hit:
        p.limb(SK, (0, -7, 3.6), (0, 0, 4), (0, 7, 4)); p.shape(SK, (-4, -5), (4, -5), (11, 0), (12, 6), (5, 11), (-5, 11), (-12, 6), (-11, 0), d=2); p.art(BOIL, -12, -1); p.art(BOIL, 9, 1); p.art(WART, 6, -2); rag(p, 0, (-11, 5), (-6, 6), (-5, 13), (-7, 11), (-9, 15), (-11, 10)); return p.art(FGAPE, -5, 4)
    p.shape(SK, (-5, -13), (5, -13), (13, -9), (13, -4), (5, -1), (-5, -1), (-13, -4), (-13, -9), d=1); p.art(BOIL, -12, -10); p.art(BOIL, 9, -11); rag(p, 0, (-12, -5), (-7, -4), (-6, 2), (-8, 0), (-10, 3), (-12, -1)); return p.art(FACE, -5, -12)
def ribs(p, pts, l, front=True):                # vertebrae up a line, a rib to each side of the upper ones
    for n, (x, y) in enumerate(pts):
        if l[n]: p.bone((x, y), (x - l[n], y + 3)); p.bone((x + 1, y), (x + 1 + l[n], y + 3)) if front else None
    for x, y in pts: p.art('Ws\nsu', x, y)
    return p
def bare(way):                                  # the skin is off: a skull on a spine, the coil eaten, rags on the ribs
    p = P()
    if way == 'r':
        coil(p, 0, ROT); p.mark(ell(1, -8, 4.6, 1.8), 'k'); [p.dots('W', (x, -9), (x, -8)) for x in (-2, 0, 2, 4)]; p.dots('s', (-2, -8), (2, -8))
        p.shape(('w', 'r', 'i'), (1, -31), (-6, -31), (-10, -25), (-8, -20), (-5, -22), (-3, -17), (2, -22)); [p.bone(a, b) for a, b in (((1, -29), (-10, -26)), ((-1, -26), (-10, -20)), ((-2, -22), (-7, -15)))]
        ribs(p, ((4, -12), (1, -14), (-2, -16), (-3, -19), (-2, -22), (-1, -25), (1, -28), (3, -31)), (0,) * 8); p.shape(ROT, (3, -10), (9, -9), (10, -3), (7, -5), (5, -1), (3, -5)); return p.art(open2.CSK, 2, -37)
    up = way == 'u'; ring(p, up, 0, ROT); p.mark(ell(0, -4, 5, 1.6), 'k'); [p.dots('W', (x, -5), (x, -4)) for x in (-4, -2, 0, 2, 4)]
    g = -1 if up else 1; p.shape(('w', 'r', 'i'), *[(g * x, y) for x, y in ((-2, -31), (-9, -28), (-11, -23), (-8, -21), (-7, -16), (-2, -21))]); p.shape(('w', 'r', 'i'), *[(g * x, y) for x, y in ((2, -30), (8, -27), (7, -23), (2, -22))])
    ribs(p, [(-1 + (0, 1, 0, -1)[n % 4], y) for n, y in enumerate(range(-11, -31, -3))], (0, 0, 5, 8, 10, 10, 7)); return p.art(BSKULL if up else FSKULL, -5, -38)
def lies():                                     # what stays: the skull on its cheek, the spine in the curve she fell in, ribs like a comb
    p = P(); q = spline([(-14, -4), (-7, -2), (0, -5), (8, -7), (15, -4), (21, -2), (27, -4)], 5)
    for n, (x, y) in enumerate(q[2:-2]):
        x, y = round(x), round(y)
        if n % 2 == 0 and 2 < n < 17: l = 6 - abs(n - 9) // 3; p.bone((x, y), (x - 2, y - l)); p.bone((x, y + 1), (x - 2, y + 1 + l // 2))
    for n, (x, y) in enumerate(q[2:-1]):
        if n % 2 == 0: p.art('Ws\nsu' if n < 22 else 'W', round(x), round(y))
    return p.art(open2.CSK, -23, -10, flip=True)
def fig(way, pose):
    if pose == 'bare': return bare(way)
    if pose in ('low', 'hit'): return low(pose) if way == 'r' else lowfront(pose, way == 'u')
    return reared(pose) if way == 'r' else even(pose, way == 'u')
POSES = ('walk1', 'walk2', 'wind', 'spit', 'low', 'hit', 'bare')
HOLE = ('.kkkk.\nkWskWk\nkkkkkk\nkWWskk\n.kkkk.', '.kkkkk.\nkWskWsk\nkkkkkkk\nkWWsWsk\nkkkkkkk\n.kWskk.\n..kkk..')
def eaten(c, stage, face=False, back=False):                            # no new frames: her skin goes purple from the ground up, holes with bone in them
    if not stage: return c
    ys = [y for _, y in c.px]; top, bot = min(ys), max(ys); line = bot + (top - bot) * (.42 if stage == 1 else .8); px = {}
    for (x, y), v in c.px.items():
        k = abs(x) - (11 if stage == 1 else 7) + 1.6 * math.sin(y * .8) if face else y - line + 2.4 * math.sin(x * .55) + 1.3 * math.sin(x * 1.3 + 1); px[x, y] = {'g': 'p', 'y': 'i', 'l': 'i', 's': 'i', 'u': 'p'}.get(v, v) if k > 0 else v
    mass = lambda x, y: all(px.get((x + a, y + b), 'k') not in 'kWr' for a in range(-2, 3) for b in range(-1, 2)); spots = []; want = (.8,) if face else (.12, .34, .62)[:stage + 1]
    for w in want:
        near_ = [q for q in px if mass(*q) and all(abs(q[0] - a) + abs(q[1] - b) * 1.3 > 11 for a, b in spots)]
        if near_: spots.append(min(near_, key=lambda q: (abs(q[1] - bot - (top - bot) * w) * 2 + abs(q[0] - (4, -5, 8 if back else 1)[len(spots) % 3]), q)))
    for n, (x, y) in enumerate(spots):
        for j, r in enumerate(HOLE[(n + stage) % 2].split('\n')):
            for i, v in enumerate(r):
                q = (x - 3 + i, y - 2 + j)
                if v != '.' and px.get(q, 'k') != 'k': px[q] = v
    return Cell(px, c.glow)
def stages(F):                                  # the same frames with the skin eaten once and twice, a rag less each time
    G = {}
    for k in (1, 2):
        KEEP[0] = 2 - k
        for w in 'dru':
            for n in POSES[:-1]: G[f'{n}_{w}{k}'] = eaten(Cell(ink(fig(w, n).px)), k, w == 'd' and n in ('low', 'hit'), w == 'u')
    KEEP[0] = 2; return G
def load():
    F = {f'{n}_{w}': Cell(ink(fig(w, n).px)) for w in 'dru' for n in POSES}
    assert F['walk1_r'].px == Cell(ink(open2.cob_c().px)).px, 'the stand is not the pick'
    F['dead'] = Cell(ink(lies().px)); F['fx_glob'] = Cell(ink({q: 'p' for q in ell(0, 0, 3, 3)} | {(-1, -2): 'i', (-2, -1): 'i', (-1, -1): 'W'})); F['_count'] = (len(POSES) * 3 + 1, 1); return F
if __name__ == '__main__':
    F = load(); print(F['_count']); bad = {v for k, c in F.items() if k != '_count' for v in c.px.values()} - set('kwnruglosipbyeW'); print('off palette', bad)
    contact([(k, c) for k, c in F.items() if k != '_count'] + list(stages(F).items()), '/home/can/Documents/rpg/agent/scratch/mobs/check/cobra.png', 4, 380)
