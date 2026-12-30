# parts3_DK_9.py: the people of cloth of DK_9: bowed heads in hoods, dark inside but for a chin, one who kneels upright, one on all fours from every side, limbs that keep their hands on the ground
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
# a head that hangs: a hood, black inside, a chin catches the light
HEAD_R = '''
..yyyb...
.ybbbbbn.
ybbbbbbbn
ybbbnkkkn
ybbnkkkkk
.ybnkkook
..nnkoouk
....kkkk.'''
UPRIGHT = '''
.....yyyb......
....ybbbbbn....
...ybbbbbbbn...
...ybbbnnnbn...
...ybbnkkkkn...
...ybbnkkkkk...
...nbbnkkouk...
....nbbnkuuk...
...yynnnkwk....
..ybbbbnnk.....
.ybbbbbbnk.....
.ybbbnbbbbyooo.
ybbbbnnbbbbouu.
ybbbbnknnnkkk..
ybbbbbnk.......
ybbnbbbbbbbbn..
yynnnnnnnnnnnk.'''
FOOT_ = {0: (0, 0), 1: (2, 0), 2: (4, 0), 3: (3, 2), 4: (1, 2), 5: (-1, 1)}
def step6(t, ph): return FOOT_[(t + ph) % 6]          # a hand or a knee over the six steps of the walk: on the ground it goes back, then up and forward
def fourfoot(L, arms, knees, Y=0, hands=True, legs_=True, bow=0, drop=0, tail=0, high=0):   # a man on hands and knees, to the right: a flat back, a hanging head, straight arms, and the grass to be seen under his belly
    # 0, 0 on the ground under his shoulder; L: how far back his hips are; arms, knees: (x, lifted) far and near; drop: the back gives way; high: longer arms and thighs; tail: without legs he is still cloth, and it swings
    mid = lambda x: round(drop * math.sin(math.pi * min(1, max(0, (x + L) / L))))
    torso = {(x, y) for x in range(-L - 3, 3) for y in range(-10 - high + Y + mid(x) + (x < -L - 1) + (x < -L - 2) + (x > 1), -5 - high + Y + mid(x) - (x > 0))}
    def arm_(p): x, l = p; return stack(mass(bone([(-1, -7 - high + Y), (x, -2 - l)], 3), 'ybn'), rows(x - 1, -1 - l, 'soou o.ou' if hands else 'ybbn bbn.'))
    def leg_(p):
        x, l = p; q = mass(bone([(-L, -6 - high + Y), (-L + x, -2 - l // 2)], 4) | bone([(-L + x, 0 - l // 2), (-L + x - 5, 0 - l)], 2), 'ybn'); return stack(q, rows(-L + x - 8, -2 - l, 'oo. sou oou' if hands else 'bb. bbn bnn'))
    t = mass(torso, 'ybb'); t |= {p: 'n' for p in torso if (p[0], p[1] + 1) not in torso} | {p: 'n' for p in torso if p[0] % 6 == 2 and p[1] - Y > -9 - high + mid(p[0]) + (p[0] // 6) % 2}
    cloth_ = {}
    if not legs_:                                     # level 1: behind the back it is still a cape and runs out over the grass
        c = {(x, y) for x in range(-L - 9, -L + 5) for y in range(-10, 2) if y >= -9 + max(0, (-L - 1 - x)) * 1.2 + tail * max(0, -L - 4 - x) * .2 and y <= 1 - (x % 5 == 0)}
        cloth_ = mass(c, 'ybn'); cloth_ |= {p: 'n' for p in c if (p[0] - p[1] // 3) % 5 == 1 and cloth_[p] == 'b'}
    far = [dark(arm_(arms[0]))] + ([dark(leg_(knees[0]))] if legs_ else []); near = ([leg_(knees[1])] if legs_ else [cloth_]) + [t, arm_(arms[1])]
    return stack(*far, *near, rows(-1, -11 - high + Y + bow, HEAD_R))
def crawler(t, ph=0, hands=True, legs_=True, slope=0.):         # the same, crawling after him; slope: how much further down the grass his feet are than his hands
    hop = (0, 0, 1, 0, 0, 1)[(t + ph) % 6]; f = lambda p, k: (k - step6(t, ph + p)[0], step6(t, ph + p)[1])
    q = fourfoot(11, (f(0, 3), f(3, 3)), (f(3, 3), f(0, 3)), -hop, hands, legs_, hop, 0, wave(t, 4)); return {(x, y + round(-slope * min(0, x))): c for (x, y), c in q.items()}
STOOL = '''
............yyyyyy.....
.........yyybbbbbbyy...
..yyyy.yybbbbbbbbbbby..
.ybbbbybbbbbbnbbbbbbbn.
ybnnkkbbbbbbn.nbbbbbbn.
nkkookknbbn...nbbbbbnn.
.kkouuk.ybbnk.nbbbbnnnn
soooouuynnnnk.nnnnnnkou'''
