# lace.py: the Shard as THE WIREWRIGHT: slender, dark, a long swept skull, an old proud narrow face; his metal is thin copper wire under tension, strung on himself.
# 1: a cradle of strands between the fingers of both hands; 2: they run back over his shoulders to a tall narrow harp on his back; 3: the harp opens, straight ribs in a fan out of his spine, strings between them and down to his fingers.
# python3 lace.py [dir] writes <dir or parts>/lace<level>_<right|down>.txt; body px by hand, every strand one straight or bowed line, a run of light along it
import math, os, sys
PARTS = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'parts')
LET = '123456789ABCDEFGHIJKLMNOPQRSTUVXYZ'
BEATS = '''beat breath 0,0 0,0 0,0 0,0 0,1 0,1 0,1 0,1
beat hum 0,0 1,0 0,0 -1,0 0,0 1,0 0,0 0,0
beat ring 0,0 0,0 -1,0 0,0 1,0 0,0 0,0 0,0
'''
class Sheet:
    def __init__(s): s.of, s.parts = {}, []
    def light(s, seq):                              # a px that changes over the eight beats gets a letter of its own
        if len(set(seq)) == 1: return seq[0]
        if seq not in s.of: s.of[seq] = LET[len(s.of)]
        return s.of[seq]
    def add(s, name, px, tail):
        if name in ('legs', 'body', 'arm', 'armfar', 'armL', 'armR'): px = dusk(px, name in ('armfar', 'armR')); s.body = px if name == 'body' else getattr(s, 'body', {}); px = {(x, y): 'w' if c == 'u' and name == 'arm' and s.body.get((x - 1, y)) == 'u' else c for (x, y), c in px.items()}
        s.parts.append((name, px if name == 'legs' else {(x, y + 1): c for (x, y), c in px.items()}, tail))
    def write(s, name, to=PARTS):
        t = BEATS + ''.join(f'light {l} {q}\n' for q, l in s.of.items())
        for n, px, tail in s.parts:
            x0, y0, x1, y1 = min(x for x, _ in px), min(y for _, y in px), max(x for x, _ in px), max(y for _, y in px)
            t += f'part {n} at {x0} {y0} {tail}\n' + ''.join(''.join(px.get((x, y), '.') for x in range(x0, x1 + 1)) + '\n' for y in range(y0, y1 + 1))
        open(f'{to}/{name}.txt', 'w').write(t)
def rows(x0, y0, text): return {(x0 + x, y0 + y): c for y, r in enumerate(text.strip('\n').split('\n')) for x, c in enumerate(r) if c not in '. '}
def dusk(px, far=False):                            # skin in the dark: the light u one px thin where he is open to the upper left, w, then k over the whole shaded half
    out = {}
    for y in {y for _, y in px}:
        X = sorted(x for x, q in px if q == y); R = []
        for x in X: R[-1].append(x) if R and R[-1][-1] == x - 1 else R.append([x])
        for j, r in enumerate(R):
            n = len(r); dim = far or j
            for i, x in enumerate(r):
                c = px[x, y]; out[x, y] = c if c not in 'uw' else 'u' if not dim and (i == 0 or (x, y - 1) not in px and i < n / 2) else 'k' if n > 2 and i >= n / 2 + .4 else 'w'
    return out
def way(a, b, bow=0):                               # px from a to b, one after another without corners; bow: px its middle stands off the straight line
    d = math.dist(a, b) or 1; nx, ny = -(b[1] - a[1]) / d, (b[0] - a[0]) / d; n = max(1, round(d * 6)); out = []
    for i in range(n + 1):
        k = i / n; h = 4 * k * (1 - k) * bow; q = (math.floor(a[0] + (b[0] - a[0]) * k + nx * h + .5), math.floor(a[1] + (b[1] - a[1]) * k + ny * h + .5))
        if out and out[-1] == q: continue
        if len(out) > 1 and abs(out[-2][0] - q[0]) <= 1 and abs(out[-2][1] - q[1]) <= 1: out.pop()
        out.append(q)
    return out
def strand(s, a, b, tone='s', bow=0, glint=None, dim=0, end='o'):
    """one wire: tone along it, its last px (dim of them) in the shade; glint: the beat its run of light starts"""
    L = way(a, b, bow); n = len(L); px = {}
    for j, q in enumerate(L):
        c = tone if j < n - dim else 'u'; c = end if j in (0, n - 1) and end else c
        if glint is not None: at = (int(j * 8 / n) + glint) % 8; c = s.light(''.join('W' if t == at else c for t in range(8)))
        px[q] = c
    return px
def over(*ps, dark=()): out = {(x + a, y + b): 'k' for p in ps for x, y in p for a, b in dark}; [out.update(p) for p in ps]; return out
def hum(s, name, px, tail, move):                   # a string that sounds: its ends hold, its middle swings
    q = list(px.items()); n = len(q); a, b = n // 4, n - n // 4
    s.add(name + 'a', dict(q[:a]), tail); s.add(name + 'm', dict(q[a:b]), f'{tail} move {move}'); s.add(name + 'b', dict(q[b:]), tail)
def bound(s, f):                                    # one wire laid close under the skull, from its tip down the nape into the rings
    L = [(21, 15), (21, 16), (22, 17), (23, 18), (24, 19), (25, 20), (26, 21), (27, 22), (28, 23), (28, 24), (29, 25)]
    n = len(L); return {q: s.light(''.join('W' if (j * 8 // n) == b else 's' if j > 1 else 'o' for b in range(8))) for j, q in enumerate(L)}
FACE = dict(right=rows(21, 13, '''
....uuuuu.......
..uuwwwwwuu.....
uuwwwwwwwwwuo...
wwwwwwwwwwwwuo..
.wwwwwkwkkkkkoo.
..wwwwkkwkkWWoo.
...wwwwkuuukkuo.
.....wwwuuuuuuoo
......wwwuuuuuoo
......wwwuoouuo.
.......wwuouukk.
.......wwuuuoo..
........wwuuo...'''), down=rows(27, 13, '''
...uuw...
..uwwww..
.uuwowww.
kkuuouukk
wkkkokkkw
wuWkokWuw
.uukokuu.
.ouuouww.
..wuouw..
..uwkww..
...uow...
...wuw...'''))
NECK = dict(right=rows(29, 25, '''
..www
..sso
.www.
.sso.
www..'''), down=rows(30, 25, '''
kkk
sso
wuw
sso
wuw'''))
def one(f, to=PARTS):
    s = Sheet()
    if f == 'right':
        s.add('legs', rows(28, 37, '''
.uwwww...
.uwwkww..
uuwk.kww.
uuwk..ww.
.uwk..ww.
.uwk.kww.
..uw.ww..
..uw.ww..
..uw..w..
..uww.www'''), 'z 1')
        s.add('body', rows(27, 29, '''
..uww..
.uwwww.
uuwwwww
uwwwwww
.uwwww.
..uww..
..uww..'''), 'move breath z 2 cover 1')
        s.add('neck', NECK[f], 'on body z 3'); s.add('head', FACE[f], 'on neck z 5'); s.add('bound', bound(s, f), 'on neck z 6')
        s.add('armfar', rows(33, 26, '''
.....www...
....wwwwww.
...ww.w.w.w
..ww..w.w.w
www........'''), 'on body z 1')
        s.add('arm', rows(28, 30, '''
uw...........
uww..........
.uw..........
.uww.........
..uw.........
..uww.....u.u
...uwwu.u.u.u
....wwwwwwww.
......wwwww..'''), 'on body z 7')
        s.add('strings', over(*(strand(s, (x, 30), (x, y), 's', 0, g, end=None) for x, y, g in ((39, 35, 0), (41, 34, 3), (43, 34, 6)))), 'on body z 6')
        s.parts[-1] = ('strings', over(*(strand(s, (x, 30), (x, y), 's', 0, g, end=None) for x, y, g in ((39, 35, 0), (41, 34, 3), (43, 34, 6)))), 'on body z 6')
    else:
        s.add('legs', rows(28, 37, '''
.uwwww..
.uwwkww.
uuwk.ww.
uuwk.ww.
.uw..ww.
.uw..kww
.uw...ww
.uw...w.
.uw...w.
.uw...ww'''), 'z 1')
        s.add('body', rows(28, 29, '''
.uwwwww.
uwwwwwww
uwwwwwww
.wwwwwk.
..wwwk..
..wwwk..
.wwwwwk.'''), 'move breath z 2 cover 1')
        s.add('neck', NECK[f], 'on body z 3'); s.add('head', FACE[f], 'on neck z 5')
        s.add('armL', rows(24, 30, '''
...uu
..uu.
.uu..
.uw..
.uw..
.uw.u
.uwu.
.uuk.
.uukuu
.uuu.u
..uuu.
...u..'''), 'on body z 7')
        s.add('armR', rows(35, 24, '''
...w..
..uww.
.u.ww.
...uww
..ukww
....ww
...uww
..u.ww
....w.
ww..w.
.ww.ww
..wwww
...ww.'''), 'on body z 7')
        s.add('strings', over(strand(s, (28, 34), (35, 27), 's', 0, 6, end=None), strand(s, (28, 37), (36, 29), 's', 0, 0, end=None), strand(s, (30, 38), (37, 31), 's', 0, 3, end=None), dark=((0, 1),)), 'on body z 6')
    s.write(f'lace1_{f}', to)
def two(f, to=PARTS):
    s = Sheet()
    if f == 'right':
        s.add('legs', rows(24, 37, """
.....uwww......
....uuwwww.....
...uuwkkwww....
...uuw..kww....
..uuw....kww...
..uw......ww...
..uw......kww..
.uw........ww..
uuw........kw..
uuuw.......wwww"""), 'z 1')
        s.add('body', rows(27, 29, """
..uww..
.uwwww.
uuwwwww
uwwwwww
.uwwww.
..uww..
..uww.."""), 'move breath z 2 cover 1')
        s.add('neck', NECK[f], 'on body z 3'); s.add('head', FACE[f], 'on neck z 5'); s.add('bound', bound(s, f), 'on neck z 6')
        s.add('armfar', rows(33, 25, """
........www...
.......wwwwww.
......ww.w.w.w
....sok..w.w.w
..sokk........
wwkk.........."""), 'on body z 1')
        s.add('arm', rows(28, 30, """
uw............
uww...........
.uw...........
.uww..........
..ss..........
..uoo.........
...uss..u.u.u.
....uoo.u.u.u.
.....wwwwwww..
.......wwww..."""), 'on body z 7')
        s.add('strings', over(*(strand(s, (x + 6, 29), (x, y), 's', 0, g, end=None) for x, y, g in ((36, 35, 0), (38, 35, 3), (40, 35, 6)))), 'on body z 6')
        pole = strand(s, (15, 13), (27, 36), 'o', 0, None, end=None)
        s.add('harp', over(strand(s, (15, 14), (28, 27), 's', 0, 0, end=None), strand(s, (17, 19), (27, 29), 's', 0, 3, end=None), strand(s, (20, 25), (27, 32), 's', 0, 6, end=None), pole), 'on body z 0')
    else:
        s.add('legs', rows(26, 37, """
...uwwww....
...uwwkww...
..uuwk.kww..
..uuw...ww..
..uw....kww.
..uw.....ww.
..uw.....ww.
.uw.......w.
.uw.......ww
.uuw......ww"""), 'z 1')
        s.add('body', rows(28, 29, """
.uwwwww.
uwwwwwww
uwwwwwww
.wwwwwk.
..wwwk..
..wwwk..
.wwwwwk."""), 'move breath z 2 cover 1')
        s.add('neck', NECK[f], 'on body z 3'); s.add('head', FACE[f], 'on neck z 5')
        s.add('armL', rows(21, 30, """
......uu
.....uu.
....uu..
....uw..
...uw...
...uw...
..uuw...
..uw..u.
..uu.u..
..uuk..u
..uu.uu.
...uuu.."""), 'on body z 7')
        s.add('armR', rows(35, 24, """
.....w..
....uww.
...u.ww.
.....uww
....ukww
......so
.....uww
....u.so
......w.
ww...ww.
.ww.ww..
..wwww..
...ww..."""), 'on body z 7')
        s.add('strings', over(strand(s, (27, 36), (37, 26), 's', 0, 6, end=None), strand(s, (27, 39), (38, 28), 's', 0, 0, end=None), strand(s, (29, 40), (39, 30), 's', 0, 3, end=None), dark=((0, 1),)), 'on body z 6')
        s.add('harp', over(strand(s, (15, 9), (20, 34), 's', 0, 0, end=None), strand(s, (19, 17), (23, 33), 's', 0, 3, end=None), strand(s, (15, 8), (27, 31), 'o', 0, None, end=None)), 'on body z 0')
    s.write(f'lace2_{f}', to)
def up(px, d=2): return {(x, y - d): c for (x, y), c in px.items()}
def fan(s, T, O, side=''):                          # straight ribs out of one place in his spine, a string from each tip to the middle of the next
    M = (lambda q: (63 - q[0], q[1])) if side == 'r' else lambda q: q; at = lambda q, k: (O[0] + (q[0] - O[0]) * k, O[1] + (q[1] - O[1]) * k)
    s.add('fan' + side, over(*(strand(s, M(t), M(O), 's', 0, 2 * i, end=None) for i, t in enumerate(T))), 'on body z 0')
    for i, (a, b) in enumerate(zip(T[:3], T[1:3])): hum(s, f'string{side}{i}', strand(s, M(a), M(at(b, .5)), 'o', end=None), 'on body z -1', ('hum', 'ring')[i % 2])
def three(f, to=PARTS):
    s = Sheet()
    if f == 'right':
        s.add('legs', rows(28, 35, """
.uwwww..
.uwwww..
.uwwkww.
.uwwkww.
.uwwk.ww
.uww..ww
..uw..ww
..uw.kww
..uw.ww.
..uw.ww.
..uw..w.
..uuw.www"""), 'z 1')
        s.add('body', up(rows(27, 29, """
..uww..
.uwwww.
uuwwwww
uwwwwww
.uwwww.
..uww..
..uww..""")), 'move breath z 2 cover 1')
        s.add('neck', up(NECK[f]), 'on body z 3'); s.add('head', up(FACE[f]), 'on neck z 5'); s.add('bound', up(bound(s, f)), 'on neck z 6')
        s.add('armfar', rows(33, 29, '''
w.........
ww........
.ww.......
.kww......
..ww......
...ww.u.u.
...kwwu.u.
....wwwwu.
......www.'''), 'on body z 1')
        s.add('reins', over(strand(s, (39, 34), (34, 26), 's', 0, 0, end=None), strand(s, (41, 34), (36, 26), 's', 0, 4, end=None)), 'on body z 0')
        s.add('arm', rows(16, 28, """
...........uuw
..........uuw.
..........uw..
.........uuw..
........uuw...
.......uuw....
.u.u.uuuw.....
.u.u.uuw......
.uuuuuu.......
..uuuu........"""), 'on body z 7')
        O, A, B = (27, 29), (9, 8), (6, 30); at = lambda q, k: (O[0] + (q[0] - O[0]) * k, O[1] + (q[1] - O[1]) * k)      # two ribs out of his spine hold parallel strings between them, tight as in a harp
        s.add('fan', over(strand(s, O, A, 'o', end=None), strand(s, O, B, 'o', end=None)), 'on body z 0')
        for i, k in enumerate((.3, .52, .74, .96)): hum(s, f'string{i}', strand(s, at(A, k), at(B, k), 's', 0, 2 * i, end=None), 'on body z -1', ('hum', 'ring')[i % 2])
        s.add('harp', over(strand(s, (18, 30), (18, 33), 's', 0, 1, end=None), strand(s, (22, 30), (22, 33), 's', 0, 5, end=None)), 'on body z -1')
    else:
        s.add('legs', rows(28, 35, """
.uwwwww.
.uwwkww.
.uwwkww.
.uwkkww.
.uwk.ww.
..uw.ww.
..uw.ww.
..uw.ww.
..uw.w..
..uw.w..
..uw.ww.
.uuw.ww."""), 'z 1')
        s.add('body', up(rows(28, 29, """
.uwwwww.
uwwwwwww
uwwwwwww
.wwwwwk.
..wwwk..
..wwwk..
.wwwwwk.""")), 'move breath z 2 cover 1')
        s.add('neck', up(NECK[f]), 'on body z 3'); s.add('head', up(FACE[f]), 'on neck z 5')
        L = rows(17, 28, """
.........uuw
........uuw.
........uw..
.......uuw..
......uuw...
......uw....
.....uuw....
u.u.uuw.....
u.u.uuw.....
uuuuuu......
.uuuu.......""")
        s.add('armL', L, 'on body z 7'); s.add('armR', {(63 - x, y): 'w' for (x, y) in L}, 'on body z 7')
        T = [(20, 7), (14, 11), (10, 18)]
        for d in ('l', 'r'): fan(s, T, (29, 29), d)
        H = [strand(s, (x, y), (x, 34), 's', 0, g, end=None) for x, y, g in ((17, 23, 1), (19, 24, 4), (21, 25, 7))]
        s.add('harp', over(*H, *({(63 - x, y): c for (x, y), c in h.items()} for h in H)), 'on body z -1')
    s.write(f'lace3_{f}', to)
if __name__ == '__main__':
    to = sys.argv[1] if len(sys.argv) > 1 else PARTS
    for f in ('right', 'down'): one(f, to); two(f, to); three(f, to)
