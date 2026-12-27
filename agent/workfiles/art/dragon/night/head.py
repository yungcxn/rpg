"""head: his head, the one the user loves (Banked Fire of the last page), for both bases and every version. SIDE is that head px for px, FACE is new and narrow: 14, 15, 16 wide"""
from night import *
ODD = {1: 0, 2: 1, 3: 0}
SIDE = {
 1: ('''
....kkkkkk....
..kkABBBBBkk..
.kABBBBBBBBAk.
kABBBkkBBBBBAk
kBBBBkkkkkBBBk
kBBBBCkSEVkBBBk
kCBBBCkEEVkBkBk
kCCBBBCkEEkBBBk
.kCCCBBCkkCCCk.
..kCCCCkkkkkk..
..kkCCCCBBBk...
....kkkkkkk....''', '''
....kkkkkk.....
..kkABBBBBkk...
.kABBBBBBBBAk..
kABBBkkBBBBBAk.
kBBBBkkkkkBBBBk
kBBBBCkSEVkBkBk
kCBBBCkEEVkBBBk
kCCBBBCkEEkBBk.
.kCCCBBkkkkWkk.
..kCCCCkmmmmk..
..kCCCCkkmmkk..
...kkCCBBBBk...
.....kkkkkk....'''),
 2: ('''
.....kkkkkk......
..kkkAAAABBkk....
.kABBBBBBBBBAkk..
kABBBkkBBBBBBBAk.
kBBBBkkkkkBBBBBAk
kBBBBCkSVEEkBBBBk
kCBBBCCkEVEkBBkBk
.kCCBBCCkkkBBBBBk
.kCCxBBBBBCCCCCk.
..kkCxCCkkkkkkkk.
....kkCCBBBBBBk..
......kkkCCkkk...
.........kk......''', '''
.....kkkkkkk......
..kkkAAAABBBkkk...
.kABBBBBBBBBBBAkk.
kABBBkkBBBBBBBBBAk
kBBBBkkkkkBBBBBkBk
kBBBBCkSVEEkBBBBBk
kCBBBCCkEVEkBBBBBk
.kCCBBCCkkkBBBBBk.
.kCCxBBBBBCCCCCCk.
..kCCxCkWkkkkkWk..
..kCCCxkmmmmmmk...
...kCCCCkmmmkWk...
....kkCCCCkkBBk...
......kkCBBBBBk...
........kkkkkk....'''),
 3: ('''
.....kkkkkkk.......
..kkkAAAAABBkkk....
.kABBBBBBBBBBBAkk..
kABBBBkkBBBBBBBBAk.
kBBBBBkkkkkkBBBBBAk
kBBBBBCkSVEEkBBBBBk
kCBBBBCCkEVEkBBBkBk
kCCBBBBCCkkkBBBBBBk
.kCCxBBBBBBBCCCCCk.
.kkCCxCCCkkkkkkkkk.
...kkCCCCBBBBBBCk..
.....kkkCCCCCkkk...
........kkkkk......''', '''
.....kkkkkkkk.......
..kkkAAAAABBBkkk....
.kABBBBBBBBBBBBAkk..
kABBBBkkBBBBBBBBBAk.
kBBBBBkkkkkkBBBBBBAk
kBBBBBCkSVEEkBBBBkBk
kCBBBBCCkEVEkBBBBBBk
kCCBBBBCCkkkBBBBBBBk
.kCCxBBBBBBBCCCCCCk.
.kCCCxCCkWWkkkkkWk..
..kCCCxkmmmmmmmmk...
..kCCCCkmmmmmmkk....
...kCCCCkkmmmkWkk...
....kkCCCCkkkBBBk...
......kkkCBBBBkk....
.........kkkkk......''')}
FACE = {
 1: ('''
...kkkk
.kkABBB
kABBBBB
kBBBBBB
kkkkBBB
kSEVkBB
kEEVEkB
kEEVEkB
kkEEkBB
.kkkBBB
.kABBBB
..kBkBB
..kCBBB
..kCCkk
...kkCC
.....kk''', '''
...kkkk
.kkABBB
kABBBBB
kBBBBBB
kkkkBBB
kSEVkBB
kEEVEkB
kEEVEkB
kkEEkBB
.kkkBBB
.kABBBB
..kBkBB
..kCBBB
..kCkkk
..kkkmm
...kCkm
....kCC
.....kk'''),
 2: ('''
...kkkkk
..kAABBB
.kABBBBB
kABBBBBB
kBBBBBBB
kkkkkBBB
kSEVkBBB
kkEVEkBB
.kkEEkBB
.kCkkBBB
.kCBBBBB
..kABBBB
..kABkBB
..kCBBBB
...kCkkk
....kkCC
......kk''', '''
...kkkkk
..kAABBB
.kABBBBB
kABBBBBB
kBBBBBBB
kkkkkBBB
kSEVkBBB
kkEVEkBB
.kkEEkBB
.kCkkBBB
.kCBBBBB
..kABBBB
..kABkBB
..kCBBBB
..kCkkkk
..kkWkmm
...kCkmm
...kCkkm
....kCCk
.....kkk'''),
 3: ('''
....kkkk
..kkAABB
.kAABBBB
kABBBBBB
kBBBBBBB
kkkkkBBB
kSEEVkBB
kkSEVEkB
.kkkEVkB
.kCCkkBB
.kCCBBBB
..kAABBB
..kABBBB
..kABkBB
..kCBBBB
..kCCBkk
...kkkBB
.....kkk''', '''
....kkkk
..kkAABB
.kAABBBB
kABBBBBB
kBBBBBBB
kkkkkBBB
kSEEVkBB
kkSEVEkB
.kkkEVkB
.kCCkkBB
.kCCBBBB
..kAABBB
..kABBBB
..kABkBB
..kCBBBB
..kCkkkk
..kkWkmm
..kCkWmm
...kCkmm
...kCkkm
....kCCk
.....kkk''')}
EYE = dict(E='G', S='F', V='k')
SEAT = {1: dict(ears=(3, 4), crown=(6, 0), nape=(1, 5), jaw=(6, 10), mouth=(13, 9), nose=(13, 6)), 2: dict(ears=(3, 4), crown=(8, 0), nape=(1, 6), jaw=(7, 11), mouth=(15, 10), nose=(15, 6)), 3: dict(ears=(3, 3), crown=(8, 0), nape=(1, 6), jaw=(8, 11), mouth=(17, 10), nose=(17, 7))}
# ears: seat on the skull (front: from the middle, left ear), then (turn, long, wide) at rest and risen; they lie back along the skull, from the front only their ends are seen, below the top
EARS = {True: {1: [((0, 4), (174, 8, 4.4), (146, 8, 4.2))], 2: [((0, 4), (176, 11, 5), (146, 12, 5)), ((1, 8), (196, 6, 3.2), (172, 8, 3.4))], 3: [((0, 4), (176, 13, 5.6), (143, 14, 5.6)), ((1, 8), (194, 8, 4), (170, 10, 4)), ((5, 1), (172, 6, 2.6), (128, 7, 3.2))]},
        False: {1: [((-5, 4), (199, 5.6, 4.2), (152, 7, 4))], 2: [((-5, 4), (198, 7.8, 4.8), (148, 11, 4.8)), ((-6, 8), (206, 4, 2.8), (176, 7, 3.2))], 3: [((-5, 4), (197, 9.2, 5.4), (146, 13, 5.4)), ((-6, 8), (206, 5, 3.2), (174, 9, 3.8)), ((-4, 1), (160, 3, 2.6), (122, 7, 3))]}}
def lobe(root, turn, long, wide, far=False):
    """an ear plate: broad near its root, a long slant to a point, its upper plane lit"""
    c, s = math.cos(math.radians(turn)), -math.sin(math.radians(turn)); up = -1 if c >= 0 else 1; w = wide / 2; at = lambda u, v: (root[0] + c * u - s * v * up, root[1] + s * u + c * v * up)
    o = {}
    for (x, y) in poly([at(-1.5, w * .7), at(long * .3, w), at(long * .72, w * .75), at(long, w * .1), at(long * .62, -w * .8), at(long * .25, -w), at(-1.5, -w * .7)]): v = (-(x - root[0]) * s + (y - root[1]) * c) * up; o[round(x), round(y)] = 'B' if v > -w * .15 else 'C'
    o = {k: 'A' if c_ == 'B' and (k[0], k[1] - 1) not in o else c_ for k, c_ in o.items()}
    return {k: {'A': 'B', 'B': 'C'}.get(c_, c_) for k, c_ in o.items()} if far else o
def ears(q, x, y, side, up=0., s=1):
    """his ears as px, hindmost first; up 0 laid back .. 1 risen; from the front s 1 the left one, -1 the right one"""
    twitch = 8 * bump(q.t % LOOP, 8, 10, 10, 14) * (1 - up) * (s == 1); out = []
    for i, (at, rest, risen) in list(enumerate(EARS[side][q.lv]))[::-1]:
        if i == 2 and not side and up < .3: continue          # the crown ear lies flat behind the skull
        turn, long, wide = mix(rest, risen, up); turn -= twitch * (i == 0); o = lobe((x + at[0], y + at[1]), turn, long, wide)
        out.append(o if s == 1 else {(2 * x - 1 - ODD[q.lv] - a, b): {'A': 'B', 'B': 'C'}.get(c, c) for (a, b), c in o.items()})
    return out
def head(px, q, x, y, side, jaw=0, eye=EYE, crack=lambda a, b: 'C', mark=None, hot=0.):
    """the head: from the side its upper left corner is at x, y; from the front x is its middle, y its top. jaw 0 shut 1 open; crack(x, y) -> the letter of his cracks; mark(x, y, c) -> c: a version's marks on hide px, x y counted from the corner or the middle; hot: light in his mouth, 0 to 1"""
    g = {}; rows = (SIDE if side else FACE)[q.lv][int(bool(jaw))]
    if side: grid(g, rows, 0, 0)
    else:
        for j, r in enumerate(rows.strip('\n').split('\n')):
            n = len(r)
            for i, c in enumerate(r):
                if c not in '. ': g[i - n, j] = c; g.setdefault((n - 1 - i - ODD[q.lv], j), {'A': 'B'}.get(c, c))
    low = max(b for (a, b), c in g.items() if c in 'ESV'); o = {}
    for (a, b), c in g.items():
        if c == 'x': c = crack(x + a, y + b)
        elif c == 'm': up = g.get((a, b - 1), 'k') == 'k'; c = 'k' if hot < .3 or up and hot < .7 else 'H' if up or hot < .55 else 'G'
        elif c in 'ESV': c = eye[c] if not q.blink else 'k' if b == low else 'B'
        elif c in 'ABC' and mark: c = mark(a, b, c)
        o[x + a, y + b] = c
    px.update(o); return o
if __name__ == '__main__':
    import banked; print('side px off the old head:', sum(a != b for l in SIDE for u, v in zip(SIDE[l], banked.SIDE[l]) for a, b in zip(u, v)))
