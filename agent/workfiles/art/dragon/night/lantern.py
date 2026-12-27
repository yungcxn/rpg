"""lantern: number 7 of the new dragon's round: thin skinned, his light stands behind ribs and finger bones; sails shut upright over his back; shapes of the hide from sky.py"""
import re
from night import *
from sky import PI, solid, on, outline, line, turn, fan, skin, sickle, ridge, leg, moved, dim, dot, PAW, PAWF
COAT = 'white'
# J a bone before the light, K a bone in the dark; V W-less eye: V iris, U its light side
TONES = dict(black=dict(Q='k', R='n', J='k', K='b', V='b', U='y'), violet=dict(Q='k', R='n', J='k', K='p', V='p', U='i'), white=dict(Q='W', R='y', J='n', K='W', V='y', U='b'), pink=dict(Q='W', R='e', J='w', K='W', V='i', U='p'))
def cutin(face, at, rows): return '\n'.join(face.strip('\n').split('\n')[:at] + rows.split())
SIDEHEAD = {1: '''
...kkkkkk.....
.kkAAAAAAkk...
kABBBBBBBBAk..
kABBkkkkBBBAk.
kBBk1132kBBBAk
kBBk1132kBBkBk
kB6kk32kkBBBBk
kB556kkkBBBBkk
kC5555BkkkkkCk
.kkC55CCCCCkk.
...kkkkkkkkk..''', 2: '''
....kkkkkk......
..kkAAAAAAkk....
.kABBBBBBBBAkk..
kABBBBBBBBBBBAk.
kBBkkkkkkBBBBBAk
kBBkk1132kBBBBBk
kB66kk132kBBBkBk
kB6566kkkkBBBBBk
kB65556BBBBBBBkk
.kC65576kkkkkkCk
..kkC66CCCCCCkk.
....kkkkkkkkk...''', 3: '''
.....kkkkkkk.......
...kkAAAAAAAkk.....
..kABBBBBBBBBAkk...
.kABBBBBBBBBBBBAkk.
.kBBBkkkkkkBBBBBBAk
kBBBkkk1132kBBBBBBk
kBBB66kk1322kBBBkBk
kBB6556kkkkkBBBBBBk
kBB65556BBBBBBBBBBk
kBB67555766BBBBBCkk
.kC65755566kkkkkkCk
.kCC655766CCCCCCCk.
..kkCC666CCCCCCkk..
....kkkkkkkkkkkk...'''}
SIDEOPEN = {1: cutin(SIDEHEAD[1], 7, 'kB556kkkBBkkk. kC5555kHFGk.. .kC555kHHk... ..kkCCBkk.... ....kkkk.....'),
            2: cutin(SIDEHEAD[2], 8, 'kB65556BBkkkkk.. .kC6557kHGFFk... .kCC655kHGGHk... ..kkC66BkkkBk... ....kkCCCBBk.... ......kkkkk.....'),
            3: cutin(SIDEHEAD[3], 9, 'kBB67555766BBkkkkk. .kC6575556kkHHGk... .kCC65576kHGFFFk... ..kCC6666kHGGGHk... ...kkCC666kkkkBk... .....kkCCCCBBBk.... .......kkkkkkk.....')}
FACE = {1: '''
....kkkkkk
..kkAAAAAA
.kABBBBBBB
kABBBBBBBB
kkkkkkBBBB
kk2222kBBB
kk11311kBB
kBk131kkBB
kBBkkkBBBB
k555BBBBBB
k5555BBBkB
.k555BBBBB
.kC55kkkkk
..kkkCCCCC
.....kkkkk''', 2: '''
.....kkkkkkk
...kkAAAAAAA
.kkABBBBBBBB
kABBBBBBBBBB
kkkkkkBBBBBB
kk222kkkBBBB
kBk1311kCBBB
kBBk311kCBBB
kB66kkkkCBBB
kC6556CBBBBB
.k6555CBBkBB
.kC665CBBBBB
..kkC6Ckkkkk
...kkkkCCCCC
......kkkkkk''', 3: '''
......kkkkkkkk
...kkkAAAAAAAA
.kkAABBBBBBBBB
kAABBBBBBBBBBB
kBBBBBBBBBBBBB
kkkkkkkBBBBBBB
kk2222kkkBBBBB
kBk11311kCBBBB
kBBk1311kCBBBB
kB66kkkkkCBBBB
kC65556BBCBBBB
.k67555CBBBkBB
.kC6575CBBBBBB
..kC666CBBBBBB
..kkkC6Ckkkkkk
...kkkCkCCCCCC
.....kkkCCCCCC
........kkkkkk'''}
ROAR = {1: cutin(FACE[1], 11, '.k5555kkkk .kC55kHHHH ..kC5kHGGG ..kCCkHHGG ...kCCkkkk ....kkCCCC ......kkkk'),
        2: cutin(FACE[2], 11, '.kC6556Bkkkk ..kC66kkHHHH ..kC6kHHGGGG ...kCkHGGFFF ...kCCkHGGGG ....kCCkHHHH .....kkCkkkk .......kCCCC ........kkkk'),
        3: cutin(FACE[3], 13, '..kC66566Bkkkk ..kC666kkkHHHH ...kC6kkHHGGGG ...kCCkHHGGFFF ....kCkHGGFFFF ....kCCkHGGGGG .....kCCkHHHHH ......kkCkkkkk ........kCCCCC .........kkkkk')}
L = {
 1: dict(trunk=[(-6, -7.4, 3.8), (-1, -7.9, 3.6), (3, -8.8, 3.8)], neck=[(3, -9.5, 3.5), (6, -12.5, 3.4)], head=(1, -22), tail=[(-7, -7, 2.4), (-10, -4, 1.7), (-12, -3, 1.2), (-13, -4, .9)],
    legs=dict(ff=[(6, -6, 2.3), (7.6, -4, 1.7), (8, -2.5, 1.4)], fh=[(-2.5, -5, 2.3), (-1.5, -2.5, 1.5)], nh=[(-6.5, -6.2, 3.5), (-4.5, -4.5, 2.3), (-7, -2.5, 1.6)], nf=[(3, -7.4, 2.9), (2.5, -4.5, 2), (3.4, -2.5, 1.6)]),
    sail=dict(root=(-1, -10), arm=(120, 2, 110, 3), hand=(100, 1, 80, 2), fingers=[(92, 6, 66, 8), (118, 7.5, 104, 10), (146, 7.5, 142, 9.5), (172, 9, 174, 11)], bows=(-.12, -.1, .05, .2), hold=((-5, -9), (-5, -9))), fin=2.6,
    ears=[(4, -18, 168, 8, 4.4, 26)]),
 2: dict(trunk=[(-10, -13.4, 3.5), (-4, -14, 3), (3, -15.4, 3.7), (6, -16, 3.6)], neck=[(5, -17.5, 3.5), (8.5, -21.5, 3), (12, -24.5, 3)], head=(6, -34), tail=[(-11, -13, 2.5), (-15, -8, 1.8), (-17.5, -5, 1.3), (-19, -6, .9)],
    legs=dict(ff=[(8.5, -13, 2.5), (10.5, -7.5, 1.7), (11, -3, 1.3)], fh=[(-5, -11, 2.7), (-1.5, -7.5, 1.8), (-4.5, -3, 1.2)], nh=[(-10, -12, 4), (-6.5, -8, 2.4), (-11.5, -5.5, 1.4), (-10.5, -2.5, 1.3)], nf=[(4, -14.2, 3.4), (3, -8.5, 1.9), (5, -3, 1.4)]),
    sail=dict(root=(0, -17), arm=(130, 4, 108, 9), hand=(105, 2, 78, 7), fingers=[(92, 12, 66, 18), (110, 15, 92, 23), (128, 16.5, 116, 23), (147, 16, 140, 24), (166, 21, 166, 31)], bows=(-.12, -.05, -.1, .16, .3), hold=((-10, -14), (-10, -14))), fin=3.3,
    ears=[(11, -28.5, 178, 13, 4.8, 26)]),
 3: dict(trunk=[(-13, -11.8, 4.4), (-6, -12.4, 4), (2, -14, 4.8), (7, -14.8, 4.8)], neck=[(6, -16.5, 4.6), (10, -19.5, 4), (13, -21.5, 3.8)], head=(8, -31), tail=[(-14, -11, 3.2), (-18, -6.5, 2.4), (-19.5, -3.5, 1.7), (-20, -4.5, 1.1)],
    legs=dict(ff=[(10, -12.4, 3.3), (13, -7, 2.1), (13.5, -3.5, 1.6)], fh=[(-7, -10, 3.5), (-3, -6.5, 2.3), (-6, -3.5, 1.5)], nh=[(-13, -10.5, 4.9), (-9.5, -7, 2.9), (-14.5, -4.5, 1.8), (-14, -2.5, 1.6)], nf=[(5.5, -13.2, 4.4), (4, -8, 2.5), (6, -3.5, 1.7)]),
    sail=dict(root=(-1, -16), arm=(128, 5, 108, 12), hand=(100, 2, 76, 8), fingers=[(84, 13, 58, 22), (99, 16, 80, 28), (114, 18, 100, 29), (130, 18, 121, 32), (148, 18, 143, 30), (165, 20, 166, 39)], bows=(-.12, -.04, -.12, -.06, .2, .3), hold=((-14, -14), (-13, -14))), fin=3,
    ears=[(14, -24.8, 177, 17, 5.4, 26)])}
F = {
 1: dict(trunk=[(-5, -11.4, 3.9), (0, -12, 4), (5, -11.4, 3.9)], breast=[(-3, -9, 3.6), (3, -9, 3.6)], tail=[(6, -5, 2), (10, -3.5, 1.5), (13, -3.5, 1.1), (14, -5, .9)], head=-20, legs=dict(h=[(7.6, -6.5, 3.2), (9, -4, 2), (9.4, -2.5, 1.5)], f=[(5, -8.6, 3.1), (4.8, -5, 2.2), (4.4, -2.5, 1.7)]),
    sail=dict(root=(5, -11), arm=(30, 3, 30, 5), hand=(70, 1, 55, 2), fingers=[(80, 4, 86, 8), (56, 5, 50, 10), (28, 6, 16, 10), (-4, 7, -18, 12)], bows=(-.1, -.1, .05, .2), hold=((6, -8), (6, -8))), fin=2.6, ears=[(6.5, -14.5, 26, 8, 4.4, -14)]),
 2: dict(trunk=[(-4, -16, 4.1), (0, -18, 4.4), (4, -16, 4.1)], breast=[(-4, -13, 3.8), (4, -13, 3.8)], tail=[(6, -8.5, 2.3), (11, -4.5, 1.7), (15, -3.5, 1.3), (17, -4.5, .9)], head=-31, legs=dict(h=[(7.6, -11, 3.2), (9.6, -6.5, 1.8), (10, -3, 1.3)], f=[(5.6, -14, 3.4), (6, -8, 2), (5.4, -3, 1.5)]),
    sail=dict(root=(6, -15), arm=(14, 6, 26, 10), hand=(50, 1, 52, 6), fingers=[(62, 7, 94, 15), (44, 9, 68, 21), (26, 9, 42, 23), (8, 7.5, 16, 21), (-14, 11.5, -14, 25)], bows=(-.12, -.05, -.08, .2, .3), hold=((8, -11), (8, -11))), fin=3.3, ears=[(8.5, -22, 28, 8.5, 4.8, -14)]),
 3: dict(trunk=[(-7, -16.4, 5.5), (0, -19, 6.4), (7, -16.4, 5.5)], breast=[(-5, -12, 4.8), (5, -12, 4.8)], tail=[(9, -7, 3), (13, -4.6, 2.2), (15.5, -3.5, 1.6), (17, -4.6, 1.1)], head=-28, legs=dict(h=[(11.4, -9.4, 4.2), (13.6, -5.6, 2.4), (14, -3.5, 1.7)], f=[(8.4, -13.6, 4.5), (8.8, -7.6, 2.7), (8, -3.5, 1.9)]),
    sail=dict(root=(9, -14), arm=(8, 6, 27, 10), hand=(50, 1, 52, 6), fingers=[(66, 7.5, 100, 18), (50, 9.5, 78, 25), (35, 9.5, 56, 26), (20, 8.5, 32, 25), (4, 7.5, 9, 21), (-16, 11, -16, 25.5)], bows=(-.12, -.04, -.12, -.06, .2, .3), hold=((12, -10), (12, -10))), fin=3.6, ears=[(10.5, -18.5, 30, 10, 5.4, -14)])}

def lit(q, part):
    """how bright a part is, 0 to 1; the light goes from the cheeks down and out: 0 cheeks 1 throat 2 ribs 3 sails"""
    if q.lv < (1, 2, 2, 3)[part]: return 0
    return bump(q.t, 36 + part * 3, 44 + part * 3, 70 + (3 - part) * 2, 78 + (3 - part) * 2)
def tone(v): return 'F' if v > .62 else 'G' if v > .3 else 'H' if v > .06 else None
def deep(v): return 'F' if v > 1.05 else 'G' if v > .42 else 'H' if v > .06 else None
def glowing(px, P, amt, beat, a, b, rib=3.2, mid=(.5, .2), n=12):
    """the hide along P from a to b (0 to 1 of its way) lit from within, ribs dark before it; beat: the dull heart at rest"""
    C = crv(P, n); way = [0]; [way.append(way[-1] + math.hypot(q[0] - p[0], q[1] - p[1])) for p, q in zip(C, C[1:])]
    for x, y in solid(P, n=n):
        if px.get((x, y)) not in tuple('ABQCD'): continue
        d, i = min((math.hypot(x - c[0], y - c[1]) / c[2], i) for i, c in enumerate(C)); v = way[i] / way[-1]; j, k = max(0, i - 2), min(len(C) - 1, i + 2); tx, ty = C[k][0] - C[j][0], C[k][1] - C[j][1]; u = d * (1 if (y - C[i][1]) * abs(tx) - (x - C[i][0]) * ty * (1 if tx > 0 else -1) > 0 else -1)
        if not a <= v <= b: continue
        far = math.hypot((v - mid[0]) / (b - a) * 1.5, (u - mid[1]) * .85) + (soft(x * 1.4 + 50, y * 1.4 + 50, 4) - .5) * .3; bone = rib and u > -.6 and (way[i] - u * u * 1.6) % rib < 1
        c = deep(amt * 1.5 - far * .75) if amt > .05 else None
        if bone: px[x, y] = 'J' if c else 'C' if u > -.3 and px[x, y] in 'ABQ' else px[x, y]
        elif c: px[x, y] = c
        elif far < beat: px[x, y] = 'G' if far < beat * .55 else 'H'
def cloth(g, bows):
    P = [g.root, g.el, g.wr, g.tips[0]]; ends = g.tips + [g.hold]
    for a, b, bow in zip(ends, ends[1:], bows): m = mix(mix(a, b, .5), g.wr, bow); P += [mix(mix(a, m, .5), mix(a, b, .25), -.3 if bow < 0 else .3), m, mix(mix(b, m, .5), mix(a, b, .75), -.3 if bow < 0 else .3), b]
    return poly(P, 'k')
def sail(px, q, g, amt, bows, bones=True, far=False):
    """one round sail: dull skin with pale bones; lit from its root outward the bones turn dark"""
    s = cloth(g, bows); r = g.root; reach = max(math.hypot(t[0] - r[0], t[1] - r[1]) for t in g.tips); o = {}
    for x, y in s:
        d = math.hypot(x - r[0], y - r[1]) / reach + (soft(x * .8 + 70, y * .8 + 70, 7) - .5) * .28
        o[x, y] = (tone(amt * 1.34 - d * .95) if amt > .05 else None) or ('N' if far or d > .62 else 'M')
    on(px, o, crease='k')
    if not bones and len(g.tips) > 4: [px.__setitem__(k, 'K') for k in line(g.wr, g.tips[1])[:-1] if k in o]
    if bones:
        for t in g.tips:
            for k in line(g.wr, t)[:-1]:
                if k in o: px[k] = 'J' if o[k] in 'FGH' else 'K' if not far else 'M'
    on(px, solid([(*g.root, 1.9), (*g.el, 1.5), (*g.wr, 1.2)], hi=0, far=far), crease='D')
def lobes(px, q, a, r, dirs, amt):
    """the tail's end: two small round sails"""
    for d in dirs:
        c = turn(a, d, r * .9); s = solid([(*a, r * .3), (*c, r * .52), (*turn(a, d, r * 2.1), r * .12)]); on(px, {k: ('F' if amt > .7 and v in 'AB' else 'G' if amt > .35 else 'M' if v in 'ABQ' else 'N') for k, v in s.items()}, crease='k')
        for k in line(a, turn(a, d, r * 1.5)): px[k] = 'J' if amt > .35 else 'K'
def feeler(px, a, d, l, w, c, amt, far=False):
    """a moth's feeler: a broad thin plate laid back, combed along its lower side, a drop of light at its end"""
    s = sickle(a, d, l, w, c, far=far); out = lambda k: math.hypot(k[0] - a[0], k[1] - a[1]); e = max(s, key=out)
    for k in s:
        if (k[0], k[1] - 1) in s and round(out(k)) % 3 == 0: s[k] = 'N' if far else 'M'
    on(px, s, crease='k'); px.update({(e[0] + i, e[1] + j): 'F' if amt > .3 and i + j < 1 else 'M' if far else 'G' for i in (0, 1) for j in (0, 1)}); return e
def face(px, rows, x, y, q, front=False):
    """a head grid: 1 2 3 the eye, 5 6 7 the cheek; the side away from the light and the under side lie in shade"""
    rows = rows if front else '\n'.join(re.sub('^([.]*)k(?=[^k])', r'\1.', r) for r in rows.strip('\n').split('\n')); g = {}; (half(g, rows, x, y, dict(A='B', C='D')) if front else grid(g, rows, x, y)); a = lit(q, 0); on5 = a > .25 or q.lv == 3 and a > .1
    for (i, j), c in list(g.items()):
        if c in 'BQ' and (any((i + d, j) not in g for d in ((2, 3, 4) if front else (2,))) or (i, j + 2) not in g): g[i, j] = 'C'
    m = {'5': 'F' if a > .7 else 'G' if on5 else 'M' if q.lv == 1 else 'C', '6': 'G' if a > .5 else 'H' if on5 else 'Q', '7': 'J' if on5 else 'C'}
    m.update({'1': 'Q', '2': 'k', '3': 'Q'} if q.blink else {'1': 'F' if a > .8 else 'V', '2': 'G' if a > .8 else 'U', '3': 'k'}); on(px, {k: m.get(c, c) for k, c in g.items()}, crease='D' if not front else None)
def pockets(px, low, big=60):
    """ground shut in between plate, neck and wing is his shade"""
    xs = [x for x, y in px]; ys = [y for x, y in px]; box = (min(xs) - 1, max(xs) + 1, min(ys) - 1); out = set(); todo = [(box[0], box[2])]
    while todo:
        p = todo.pop()
        if p in out or p in px or not (box[0] <= p[0] <= box[1] and box[2] <= p[1] <= 1): continue
        out.add(p); todo += [(p[0] + 1, p[1]), (p[0] - 1, p[1]), (p[0], p[1] + 1), (p[0], p[1] - 1)]
    px.update({(x, y): 'D' for x in range(box[0], box[1]) for y in range(box[2], low) if (x, y) not in px and (x, y) not in out})
def tongue(px, x, y, high, wide, q, seed, lean=0., ahead=False):
    if high > 1: [px.__setitem__((round(x) - j, round(y) + i + round(.04 * j * abs(j))) if ahead else (round(x) + i, round(y) + j), c) for (i, j), c in flame(q.t, high, wide, seed, lean, 'HGF', 12).items()]
def breath(px, x, y, r, q, s=1):
    """light runs out of his mouth in soft balls that curl up and go out"""
    for i in range(7):
        age = q.t - 60 - i * 1.7
        if 0 <= age < 12:
            v = age / 12; a = x + s * (1 + 4.2 * r * (1 - (1 - v) ** 1.3)); b = y - 9 * v * v + (i % 2) * 1.6; c = r * (.5 + .75 * v) * (1 if v < .6 else 1 - (v - .6) * 1.6)
            for k, t in ((1, 'H'), (.74, 'G'), (.44, 'F')):
                if c * k > .5 and v < {'H': 1, 'G': .8, 'F': .5}[t]: px.update({p: t for p in tube([(a, b, c * k), (a + s * .8, b - .4, c * k)], raw=True) if t != 'H' or px.get(p) not in ('F', 'G')})
def wicks(px, q, g, amt):
    """his fire stands on the ends of the finger bones, one after the other, as on candles"""
    if q.lv > 2:
        for i, t in enumerate(g.tips): tongue(px, t[0], t[1] - 1, 7 * bump(q.t, 56 + i * 1.5, 60 + i * 1.5, 67, 73), 3.6, q, i + g.s)
def flat(put, q):
    """he lights the grass about him: blades of it catch the light, the near ones first"""
    a = lit(q, 3)
    if a > .1:
        for i, (x, y) in enumerate(((-24, 4), (-31, -1), (-15, 7), (4, 8), (20, 6), (30, 2), (-39, 3), (39, 5), (34, -4), (-6, 5))):
            if math.hypot(x, y * 3) < 46 * a: put({(j * 2, -v): 'F' if v == n - 1 and n > 2 else 'G' for j, n in enumerate((2, 3, 2) if i % 2 else (3, 2)) for v in range(n)}, x, y)
def candles(px, q, E):
    """half grown his fire only reaches the ends of the feelers"""
    if q.lv == 2: [tongue(px, x, y - 1, 8 * bump(q.t, 57 + i * 2, 61 + i * 2, 67, 73), 4, q, i) for i, (x, y) in enumerate(E)]
def body(px, q):
    if q.lv not in (L if q.side else F): return
    e = snap(q.t, 33, 41) - ease(q.t, 70, 83); f = snap(q.t, 35, 45) + .06 * bump(q.t, 38, 43, 44, 50) - ease(q.t, 66, 80); (side if q.side else front)(px, q, e, f)
def beat(q): return .3 + .16 * max(0, wave(q.t, 4)) if q.lv > 1 else 0
def side(px, q, e, f):
    p = L[q.lv]; b = -q.b; up = lambda P: [(x, y + b, r) for x, y, r in P]; sway = 5 * wave(q.t - 44, 5) * bump(q.t, 42, 47, 60, 68) + 1.2 * wave(q.t, 2); w = moved(p['sail'], 0, b)
    far = moved({**w, 'fingers': [(*v[:2], v[2] - 42, v[3] * .94) for v in w['fingers']], 'arm': (*w['arm'][:2], w['arm'][2] - 34, w['arm'][3])}, 3, 0); G = fan(far, e, f, 1, sway); sail(px, q, G, lit(q, 3) * .8, w['bows'], f > .3, True)
    for n in ('ff', 'fh'): leg(px, p['legs'][n], PAW[q.lv], True)
    sw = 1.5 * wave(q.t, 2, .2); T = [(x, y + sw * max(0, i - 1) / 2, r) for i, (x, y, r) in enumerate(p['tail'])]; lobes(px, q, T[-1][:2], p['fin'], (108 + 3 * sw, 176 + 3 * sw), lit(q, 2) if q.lv > 2 else 0); on(px, solid(T))
    on(px, solid(up(p['trunk'])), solid(up(p['neck'])))
    leg(px, p['legs']['nh'], PAW[q.lv]); leg(px, p['legs']['nf'], PAW[q.lv]); glowing(px, up(p['trunk']), lit(q, 2), beat(q), .08, .98, 3.2, (.62, .1)); q.lv > 1 and glowing(px, up(p['neck']), lit(q, 1), 0, .1, 1, 0, (.6, .35)); g = fan(w, e, f, 1, sway); sail(px, q, g, lit(q, 3), w['bows'])
    h = -q.h - round(2 * f); tw = 9 * bump(q.t, 6, 8, 9, 13); a = lit(q, 0)
    for x, y, d, l, wd, c in p['ears']: feeler(px, (x + 2, y + h - 2), d - 9 - 22 * f, l, wd, c, a, True)
    E = [feeler(px, (x, y + h), d - 22 * f - tw * (i == 0), l, wd, c, a) for i, (x, y, d, l, wd, c) in enumerate(p['ears'])]
    face(px, (SIDEOPEN if 59 < q.t < 74 else SIDEHEAD)[q.lv], p['head'][0], p['head'][1] + h, q)
    pockets(px, -14 if q.lv > 1 else -8); outline(px); candles(px, q, E); wicks(px, q, G, 1); wicks(px, q, g, 1); x, y = p['head']; breath(px, x + (7, 9, 10)[q.lv - 1], y + h + (10, 10, 11)[q.lv - 1], (1.7, 2.5, 3.4)[q.lv - 1], q)
def front(px, q, e, f):
    p = F[q.lv]; b = -q.b; sw = 1.5 * wave(q.t, 2, .2); sway = 5 * wave(q.t - 44, 5) * bump(q.t, 42, 47, 60, 68) + 1.2 * wave(q.t, 2); T = [(x + sw * max(0, i - 1) / 2, y, r) for i, (x, y, r) in enumerate(p['tail'])]
    GG = [fan(moved(p['sail'], 0, b), e, f, s, sway) for s in (1, -1)]; [sail(px, q, g, lit(q, 3), p['sail']['bows'], f > .3) for g in GG]
    lobes(px, q, T[-1][:2], p['fin'], (80 + 3 * sw, 5 + 3 * sw), lit(q, 2) if q.lv > 2 else 0); on(px, solid(T))
    for s in (1, -1): leg(px, p['legs']['h'], PAWF[q.lv], True, s)
    on(px, solid([(x, y + b, r) for x, y, r in p['trunk']])); P = [(x, y + b, r) for x, y, r in p['breast']]; on(px, solid(P)); a = lit(q, 2)
    if q.lv > 1:
        for x, y in solid(P):
            far = math.hypot(x / 6.5, (y + (10, 15, 14)[q.lv - 1]) / 8) + (soft(x * 1.4 + 50, y * 1.4 + 50, 4) - .5) * .3; c = deep(a * 1.5 - far * .75) if a > .05 else None; bone = (y + abs(x) // 2) % 3 == 0 and abs(x) > 0 or x == 0
            if y < -4 and px.get((x, y)) in tuple('ABQCD'):
                if bone: px[x, y] = 'J' if c else 'C' if abs(x) < 4 else px[x, y]
                elif c: px[x, y] = c
                elif far < beat(q): px[x, y] = 'G'
    for s in (1, -1): leg(px, p['legs']['f'], PAWF[q.lv], s=s)
    h = -q.h - round(2 * f); tw = 9 * bump(q.t, 6, 8, 9, 13); A = lit(q, 0)
    E = []
    for s in (1, -1):
        for i, (x, y, d, l, w, c) in list(enumerate(p['ears']))[::-1]: d += 34 * f + tw * (s == 1); E += [feeler(px, (x * s, y + h), d if s == 1 else 180 - d, l, w, c * s, A)]
    face(px, (ROAR if 59 < q.t < 74 else FACE)[q.lv], 0, p['head'] + h, q, True); outline(px); candles(px, q, E); [wicks(px, q, g, 1) for g in GG]
    for s in (1, -1): breath(px, s * (1, 1, 2)[q.lv - 1], p['head'] + h + (13, 14, 14)[q.lv - 1], (1.2, 1.7, 2.3)[q.lv - 1], q, s)
