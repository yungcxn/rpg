"""behind: the Red Lining from behind (q.back), on the front's bones: the cloak closed over his back, split below, the tail out of the split towards us, the skull over it without a face. shroud.stand comes here; HUNG are the folds of one half at rest, spine first
the skull is the front face's own outline, so front and back are one head; its hair is NAPE, by hand"""
from night import *
import head as head_, arms
from arms import sol
HUNG = {
 1: [[(1, -14), (1.5, -8), (3, -1)], [(3, -14), (4, -8), (6, 0)], [(6, -14), (8, -8), (9.5, 0)], [(9, -14), (12, -8), (13.5, 0)], [(10.5, -13), (15, -7), (17, 0)]],
 2: [[(1, -20), (1.5, -12), (3, -5)], [(3, -20), (4, -12), (6.5, -4)], [(7, -20), (8.5, -12), (10, -5)], [(10.5, -19), (13, -12), (14, -4)], [(13, -18), (16.5, -11), (17, -6)]],
 3: [[(1, -24), (1.5, -13), (4, -1)], [(4, -24), (5, -13), (8, 0)], [(9, -24), (10.5, -13), (12.5, 0)], [(14, -23.5), (16, -12), (16, 0)], [(17, -22), (19.5, -12), (19.5, -1)]]}
TAIL = {1: [(0, -5, 2.6), (.5, -1, 2.3), (3, 2.5, 1.8), (8, 3, 1.2), (12, 1, .7)], 2: [(0, -10, 2.8), (0, -4, 2.5), (1, 1, 2.1), (6, 4, 1.6), (13, 4, 1.1), (17, 1, .7)], 3: [(0, -9, 3.8), (0, -3, 3.4), (2, 2, 2.8), (8, 5, 2.2), (16, 5, 1.5), (21, 1.5, .8)]}
NAPE = {1: '''
..u.u..
.uuuuu.
..uwuuw
.uuwuw.
..uuww.
..uuw..
...uw..
...w...''', 2: '''
...u.u...
..uuuuu..
.uuuwuuu.
..uuwuuw.
.uuuwuw..
..uuuwuw.
..wuuwuw.
...uuww..
...wuw...
...uuw...
...wu....
....w....''', 3: '''
...u...u..
..uuu.uuu.
.uuuuuuuu.
..uuuwuuuw
.uuuuwuuw.
..uuuwuuww
.uuuuwuuw.
..wuuuwuw.
..uuuuwuw.
...wuuwww.
...uuuwuw.
...wuuww..
....uuw...
....wuw...
.....uw...
.....w....'''}
def skull(q, x, y):
    """the outline of his front head, filled as one round mass lit from the upper left"""
    g = {}; head_.head(g, q, x, y, False); top = min(b for a, b in g); low = {1: 12, 2: 13, 3: 15}[q.lv]; g = {p for p in g if p[1] - top < low}; o = {}; w = max(a for a, b in g) - x + 1; m = x - .5
    for a, b in g:
        if any((a + i, b + j) not in g for i, j in ((1, 0), (-1, 0), (0, -1), (0, 1))): continue
        l = -(a - m) / w * .6 - (b - top - low * .45) / low * .9; o[a, b] = 'A' if (a, b - 2) not in g and l > .3 or (a - 2, b) not in g and l > .35 else 'B' if l > -.12 else 'C' if l > -.6 else 'D'
    return o
def paw(px, q, x, y):
    r = {1: '.kkk.\nkBBCk\nkBCBk\nkkkkk', 2: '.kkkk.\nkBBBCk\nkBCBCk\nkkkkkk', 3: '..kkk..\n.kBBBk.\nkBBBCCk\nkBCBCBk\nkkkkkkk'}[q.lv].split('\n'); grid(px, '\n'.join(r), round(x) - len(r[0]) // 2, round(y) - len(r) + 1)
def stand(px, q, P):
    import shroud as S
    r = S.rig(q); lv = q.lv; put = lambda part, o: lay(px, S.hide(q, part, o)); T = 'ABCD'; q.edge = {}; u = max(S.width(q, a) for a in (r.near, r.far)); wide = u > .3
    P.hip = r.trunk[-1][:2]; P.breast = r.trunk[0][:2]; hx = r.head[0]; hy = r.head[1] + round({1: 1, 2: 3, 3: 4}[lv] * (1 - u)); top = r.trunk[0][1]; r.top = hy; cue = lambda name: S.cue(q, name, px, P, r); cue('back')
    def wings():
        for a in (r.far, r.near): S.sleeve(px, q, r, a, a is r.far, P)
    def the_head():
        [lay(px, S.hide(q, 'ear', e)) for s in (1, -1) for e in head_.ears(q, hx, hy, False, r.up, s)]; lay(px, S.hide(q, 'head', skull(q, hx, hy)))
    def mane():
        g = {}; n = len(NAPE[lv].strip().split('\n')[1]); grid(g, NAPE[lv], hx - n // 2, hy + head_.CROWN - (1 if lv == 1 else 2)); f = S.ask(q, 'hair'); t = f(q) if f else 'uuw'; lay(px, {k: {'u': t[1], 'w': t[2]}[c] for k, c in g.items()})
    def legs():
        for hip, (x, y), far, kn in r.legs: z = 1.15 if wide else 1.; put('leg', sol([(hip[0] * z, hip[1] - 1, 3.4 if lv < 3 else 4.6), (kn[0] * z, kn[1], 2.6 if lv < 3 else 3.4), (x * z, y - 2, 1.7)], T if x < 0 else 'BCCD')); paw(px, q, x * z - (x < 0), y)
    def tail(below=-99):
        if getattr(r, 'docked', False): P.tail = TAIL[lv][0][:2]; return      # a weapon wears another one there (weapons/tail_rig.py)
        t = TAIL[lv]; w = math.sin(2 * math.pi * q.c / 48); lifted = u * {1: 1, 2: 2, 3: 3}[lv]
        R = [(x + w * .35 * j * j / 4, y - lifted * j * .5 - (w * .3 * j if j > 2 else 0), v) for j, (x, y, v) in enumerate(t)]
        if wide: d = r.trunk[-1][1] - t[0][1]; R = [(x, y + d * (1 - j / (len(t) - 1)) + 2 * u, v) for j, (x, y, v) in enumerate(R)]
        whole = {}; lay(whole, S.hide(q, 'tail', sol(R, T))); px.update({k: c for k, c in whole.items() if k[1] >= below}); P.tail = R[-1][:2]
    trunk = [(x, y, w * S.SLIM[lv] * 1.05) for x, y, w in r.trunk[::-1] + r.neck]
    if wide: wings(); [px.pop(k) for k in list(px) if k[1] > 1 + (q.m['lift'] if S.moving(q) else S.lift(q))]; cue('wing'); the_head(); cue('crest'); legs(); put('trunk', sol(trunk, T)); spine(px, q, trunk); cue('body'); mane(); tail(); cue('tail')
    else:                                                              # the cloak lies over the root of the tail, its hem ends before it
        the_head(); cue('crest'); legs(); put('trunk', sol(trunk, T)); tail(); wings(); [px.pop(k) for k in list(px) if k[1] > 1]; cue('wing'); cue('body'); mane(); tail({1: -1, 2: -4, 3: -2}[lv]); cue('tail')
    P.nape = P.skull = P.mouth = P.eye = P.nose = (hx, hy); P.back = [(0, top)]; cue('head')
def spine(px, q, trunk):
    """small knots down his bare back, a lit px and a dark one"""
    C = crv(trunk, 6); n = {1: 3, 2: 4, 3: 5}[q.lv]
    for i in range(n): x, y, w = C[int((i + .5) / n * (len(C) * .75))]; x, y = round(x), round(y); [px.update({(x + a, y + b): c}) for a, b, c in ((-1, 0, 'A'), (0, 0, 'B'), (0, 1, 'D'), (-1, 1, 'C')) if (x + a, y + b) in px]
