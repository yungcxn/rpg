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
FACE = {1: ('''
...kkkk
.kkAABB
kABBBBB
kkkBBBC
kSEkkBB
kEEVEkB
kkEVEkB
.kkEkkB
..kkkBB
...kABB
...kABB
...kBkB
...kCBB
....kkk''', '''
...kkkk
.kkAABB
kABBBBB
kkkBBBC
kSEkkBB
kEEVEkB
kkEVEkB
.kkEkkB
..kkkBB
...kABB
...kABB
...kBkB
...kCkk
...kkmm
...kCkm
....kCC
.....kk'''),
 2: ('''
....kkkk
.kkkAABB
kAABBBBB
kABBBBBC
kkkkBBBC
kSEVkkBB
kkEEVEkB
.kkkEEkB
..kCkkkB
...kkCBB
....kABB
....kABB
...kABBB
...kBkBB
...kCBBB
....kkkk''', '''
....kkkk
.kkkAABB
kAABBBBB
kABBBBBC
kkkkBBBC
kSEVkkBB
kkEEVEkB
.kkkEEkB
..kCkkkB
...kkCBB
....kABB
....kABB
...kABBB
...kBkBB
...kCkkk
...kWkmm
...kCkmm
....kCkm
.....kCC
......kk'''),
 3: ('''
.....kkk
..kkkAAB
.kAABBBB
kAABBBBC
kBBBBBBC
kkkkkBBC
kSEEVkkB
kkSEVEkB
.kkkkEkB
..kCCkkB
...kkCBB
....kABB
....kABB
....kABB
...kABBB
..kABkBB
..kCBBBB
...kCCkk
....kkkC
.......k''', '''
.....kkk
..kkkAAB
.kAABBBB
kAABBBBC
kBBBBBBC
kkkkkBBC
kSEEVkkB
kkSEVEkB
.kkkkEkB
..kCCkkB
...kkCBB
....kABB
....kABB
....kABB
...kABBB
..kABkBB
..kCkkkk
..kWkkmm
..kCkWmm
...kCkmm
...kCkkm
....kCCk
.....kkk''')}
EYE = dict(E='G', S='F', V='k')
SEAT = {1: dict(ears=(3, 4), crown=(6, 0), nape=(1, 5), jaw=(6, 10), mouth=(13, 9), nose=(13, 6)), 2: dict(ears=(3, 4), crown=(8, 0), nape=(1, 6), jaw=(7, 11), mouth=(15, 10), nose=(15, 6)), 3: dict(ears=(3, 3), crown=(8, 0), nape=(1, 6), jaw=(8, 11), mouth=(17, 10), nose=(17, 7))}
# ears: seat on the skull (front: from the middle, left ear), then (turn, long, wide) at rest and risen; they lie back along the skull, from the front a row of splinters behind the skull, more numbers: bend, blunt (plate)
EARS = {True: {1: [((0, 4), (174, 8, 4.4), (146, 8, 4.2))], 2: [((0, 4), (176, 11, 5), (146, 12, 5)), ((1, 8), (196, 6, 3.2), (172, 8, 3.4))], 3: [((0, 4), (176, 13, 5.6), (143, 14, 5.6)), ((1, 8), (194, 8, 4), (170, 10, 4)), ((5, 1), (172, 6, 2.6), (128, 7, 3.2))]},
        False: {1: [((-4, 5), (152, 8, 3.2, -12, 0), (134, 10, 3.4, -12, 0)), ((-5, 8), (180, 5.5, 2.6, -12, 0), (164, 7, 2.8, -12, 0)), ((-2, 2), (124, 4.5, 2.6, 8, 0), (108, 6, 2.8, 8, 0))],
                2: [((-4, 6), (152, 11, 3.8, -12, 0), (136, 13, 4, -12, 0)), ((-6, 9), (178, 6.8, 3, -12, 0), (160, 9.5, 3.2, -12, 0)), ((-2, 2), (126, 4.5, 2.6, 8, 0), (110, 7, 2.8, 8, 0))],
                3: [((-5, 5), (156, 12, 4, -14, 0), (138, 15, 4.2, -14, 0)), ((-6, 9), (177, 8.5, 3.2, -14, 0), (162, 11, 3.4, -14, 0)), ((-6, 12), (201, 6, 2.8, -10, 0), (188, 8, 3, -10, 0)), ((-3, 2), (128, 5, 3, 10, 0), (112, 9, 3.2, 8, 0))]}}
def lobe(root, turn, long, wide, far=False):
    """an ear plate: broad near its root, a long slant to a point, its upper plane lit"""
    c, s = math.cos(math.radians(turn)), -math.sin(math.radians(turn)); up = -1 if c >= 0 else 1; w = wide / 2; at = lambda u, v: (root[0] + c * u - s * v * up, root[1] + s * u + c * v * up)
    o = {}
    for (x, y) in poly([at(-1.5, w * .7), at(long * .3, w), at(long * .72, w * .75), at(long, w * .1), at(long * .62, -w * .8), at(long * .25, -w), at(-1.5, -w * .7)]): v = (-(x - root[0]) * s + (y - root[1]) * c) * up; o[round(x), round(y)] = 'B' if v > -w * .15 else 'C'
    o = {k: 'A' if c_ == 'B' and (k[0], k[1] - 1) not in o else c_ for k, c_ in o.items()}
    return {k: {'A': 'B', 'B': 'C'}.get(c_, c_) for k, c_ in o.items()} if far else o
def plate(q, root, turn, long, wide, bend=0., blunt=0., s=-1):
    """an ear from the front: grows behind the skull, broad a third of the way out, its line bends by bend degrees, its end a point (blunt 0). light coats: one tone darker than the face before it. s -1 left on the screen, 1 right -> its px, its middle line {(x, y): place 0 to 1}"""
    lit = {}; run = {}; n = max(8, round(long * 4)); x = y = 0.; a = turn - bend / 2; rad = math.radians
    for i in range(n + 1):
        u = i / n; w = wide / 2 * (1 if u < .3 else mix(1, blunt, ((u - .3) / .7) ** 1.6)); c, d = math.cos(rad(a)), -math.sin(rad(a)); nx, ny = (-d, c) if c < 0 else (d, -c)
        for j in range(-6, 7): v = j / 6; p = round(x + nx * v * w), round(y + ny * v * w); lit[p] = max(lit.get(p, -9), v)
        p = round(x), round(y); run[p] = min(u, run.get(p, 9), key=lambda k: abs(k - .5))
        x += c * long / n; y += d * long / n; a += bend / n
    o = {p: 'B' if v > -.35 else 'C' for p, v in lit.items()}; pale = q.coat not in ('black', 'violet'); o = {p: 'A' if c == 'B' and (p[0], p[1] - 1) not in o else 'C' if pale and c == 'B' else 'D' if pale and c == 'C' else c for p, c in o.items()}
    X, Y = round(root[0]), round(root[1]); m = -s; f = lambda o: {(X + a * m, Y + b): c for (a, b), c in o.items()}; o = f(o); o = {p: {'A': 'B', 'B': 'C'}.get(c, c) for p, c in o.items()} if s == 1 and not pale else o
    return o, f(run)
def ears(q, x, y, side, up=0., s=1):
    """his ears as px, hindmost first; up 0 laid back .. 1 risen; from the front s 1 the left one, -1 the right one"""
    twitch = 8 * bump(q.t % LOOP, 8, 10, 10, 14) * (1 - up) * (s == 1); out = []
    for i, (at, rest, risen) in list(enumerate(EARS[side][q.lv]))[::-1]:
        turn, long, wide, *bow = mix(rest, risen, up); turn -= twitch * (i == 0); at = x + at[0], y + at[1]; o = lobe(at, turn, long, wide) if side else plate(q, at, turn, long, wide, *bow)[0]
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
LID = {1: (3, 7), 2: (4, 7), 3: (5, 8)}          # the front head of old: the row of ink over the eye, the last row of the eye
MOUTH = None; CROWN = 0; NOW = None; OLD = dict(FACE), dict(EARS[False])
def wear(name):
    """the face he wears from the front, for every version: one of faces.py, or 'old', the narrow one with the long snout"""
    global MOUTH, CROWN, NOW
    import faces
    f = faces.FACES.get(name); FACE.update(f['rows'] if f else OLD[0]); EARS[False].update(f['ears'] if f else OLD[1]); MOUTH, CROWN, NOW = f and f['mouth'], faces.TOP if f else 0, name
wear(os.environ.get('FACE', 'a'))
if __name__ == '__main__':
    import banked; print('side px off the old head:', sum(a != b for l in SIDE for u, v in zip(SIDE[l], banked.SIDE[l]) for a, b in zip(u, v)))
