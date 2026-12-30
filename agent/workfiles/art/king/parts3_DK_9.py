# parts3_DK_9.py: the people of cloth of DK_9: heads in hoods with pale faces, one who kneels upright, one on all fours from every side, limbs that keep their hands on the ground
from parts3_DK_26 import *
def mass(cells, tones='ybn', deep=()):                # a form out of px lit from the upper left: light edge, body, dark edge
    s = set(cells); o = {}
    for x, y in s:
        up, left, low, right = (x, y - 1) not in s, (x - 1, y) not in s, (x, y + 1) not in s, (x + 1, y) not in s
        o[x, y] = tones[2] if low or right and not up else tones[0] if up or left else tones[1]
    for p in deep:
        if p in o: o[p] = tones[2]
    return o
def bone(pts, w):                                     # the px of a limb w thick along a broken line
    o = set()
    for (x, y), (u, v) in zip(pts, pts[1:]):
        n = max(1, round(2 * max(abs(u - x), abs(v - y))))
        for i in range(n + 1):
            a, b = lerp(x, u, i / n), lerp(y, v, i / n); o |= {(math.floor(a - w / 2 + 1 + j), math.floor(b - w / 2 + 1 + k)) for j in range(w) for k in range(w)}
    return o
def dark(px): return {p: {'y': 'b', 'b': 'n', 'W': 'y'}.get(c, c) for p, c in px.items()}
# heads: a hood with its seam and its point, in it a pale face with shut eyes
HEAD_L = '''
...yyyyy....
..ybbbbbbb..
.knnnnbbbbbn
.kWWWynbbbbn
.kWkkynbbbkn
kWWWWynbbn.k
.kWWyynbnn..
.kyyybnnn...
..kkkkkn....'''
HEAD_R = '\n'.join(r[::-1] for r in HEAD_L.split()).replace('yyyyy', 'yyyyb')
UPRIGHT = '''
....yyyyb......
...ybbbbbn.....
.yybbbbnnnnk...
.ybbbbnyWWWk...
.nkbbbnykkWk...
.k.bbbnyWWWWk..
...nnbnyyWWk...
..yynnnbyyyk...
.ybbbbnkkkk....
ybbbbbnk...yy..
ybbbbnkbbbbbby.
ybbbbnkkbbbbWWy
nbbbbbnkkkkkky.
nbbbbbbbnk.....
ybbnkkkkbbbbn..
ybnbbbbbbbbbbn.
yyynnnnnnnnnnk.'''
FOOT_ = {0: (0, 0), 1: (2, 0), 2: (4, 0), 3: (3, 2), 4: (1, 2), 5: (-1, 1)}
def step6(t, ph): return FOOT_[(t + ph) % 6]          # a hand or a knee over the six steps of the walk: on the ground it goes back, then up and forward
def crawler(t, ph=0, tone=lambda q: q, hands=True, bowed=0):   # on all fours after him, to the right: hips at x -12, shoulders at -4, the face before them; 0, 0 on the ground under its shoulders
    hop = (0, 0, 1, 0, 0, 1)[(t + ph) % 6]; Y = -hop
    def hand(p):
        x, l = step6(t, ph + p); x = 2 - x + 2; q = mass(bone([(-3, -5 + Y), (-3 + (x + 3) * .35, -2), (x, 0 - l)], 3))
        return stack(q, rows(x - 1, 0 - l, 'yyy. WWyy y.y.' if hands else 'ybn. bbbn'))
    def knee(p):
        x, l = step6(t, ph + p); x = -10 - x + 2; return mass(bone([(-12, -4 + Y), (x + 1, -1 - l // 2)], 4) | bone([(x + 1, 1 - l // 2), (x - 5, 1 - l)], 2), 'bbn')
    back = lambda x: -9 + Y - 1.6 * math.sin(math.pi * min(1, max(0, (x + 16) / 9))) + (.5 if x > -7 else 0) + max(0, -14 - x) * 1.1
    torso = mass({(x, y) for x in range(-17, 1) for y in range(-13, -2 + Y) if back(x) <= y <= -3 + Y - (1.5 if -10 < x < -5 else 0)}, 'ybb')
    fold_ = {(x, y + Y): c for x, y, c in ((-10, -7, 'n'), (-9, -6, 'n'), (-9, -5, 'n'), (-8, -4, 'n'))}; torso |= {p: c for p, c in fold_.items() if p in torso}
    kn = knee(0); torso |= {p: 'n' for p in rim(kn) if p in torso and p not in kn}
    far = [dark(knee(3)), dark(hand(0))]; near = [stack(torso) | {**{p: c for p, c in stack(kn).items() if p not in torso}, **kn}, hand(3)]
    return tone(stack(*far, *near, move(rows(-3, -11, HEAD_R), 0, Y + bowed)))
COMING = '''
....yyyybb.....
...ybbbbbbbn...
...ybbbnbbbn...
...ybbbnbbbn...
...ybbbnbbbnn..
..yybbbbbbbbn..
..ybbbbbbbbbn..
.ybbnbbbbbbbbn.
.ybnkbbbbbnybn.
.ybnk......ybn.
.ybn.......ybn.
.hhb.......ybn.
hHHhb......hhb.
h.h.b.....hHHhb
..........h.h.b'''
def comer(t, ph=0, tone=lambda q: q, hands=True):     # the same, coming towards us at his side, its face turned up to him: 0, 0 between its hands
    s = (t + ph) % 6; q = COMING.split()
    if s >= 3: q = [*(r for r in q[:10]), '.ybn.......hhb.', '.ybn......hHHhb', '.hhb......h.h.b', 'hHHhb..........', 'h.h.b..........']
    q = ' '.join(q).replace('H', 'W' if hands else 'b').replace('h', 'y' if hands else 'b'); up = -(s % 3 == 2); return tone(stack(rows(-7, -14 + up, q), move(rows(-5, -8, HEAD_R), (s >= 3), up)))
GOING = '''
.....yyybb.....
....ybbbbbn.HH.
....ybbbbbn.hHh
.HH.bbbbbnn.ybb
hHhb.nnnnnkybbn
.ybbkyybbbbbbn.
..ybbbbbbbbbn..
...bbbbnbbbn...
...ybbbnbbbn...
...ybbbnbbbn...
..yybbbnbbbbn..
..ybbbbnbbbbn..
..ybbbnknbbbn..
..ybbnk.kbbnn..
..yWyk..kbbn...
...yb...yWyn...
.........yb....'''
def goer(t, ph=0, tone=lambda q: q, hands=True):      # and going away: its hood and its back, one hand and the other knee ahead in turn; 0, 0 under its hood
    s = (t + ph) % 6; q = rows(-7, -3 - (s % 3 == 2), GOING.replace('H', 'W' if hands else 'y').replace('h', 'y' if hands else 'b'))
    return tone(q if s < 3 else {p: {'y': 'b', 'n': 'n'}.get(c, c) if p[0] > 5 else c for p, c in relight(mirror(q)).items()})
def relight(q):
    o = dict(q)
    for (x, y), c in q.items():
        if (x - 1, y) not in q and c in 'nb': o[x, y] = 'yb'['bn'.index(c)]
        if (x + 1, y) not in q and c in 'yb': o[x, y] = 'n'
    return o
