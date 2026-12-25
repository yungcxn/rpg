"""red: the base of every set of round five: the red wallow's levels 1 and 3 px for px, and a level 2 between them. free/<set>.py starts with: import red; from red import *
a set changes what it needs: red.SIDE[2]['rest'].update(mane=..), red.KEYS[2][:] = [..], red.SKIN, red.BODY, red.HORN .. (the names here are read when he is drawn), and AT[..] = fn(px, q, p) draws into him between his parts:
side: 'back' before all, 'tail' over the tail, 'body' over trunk, neck and hind leg, 'arm' over the near foreleg, 'wing' over the near wing, 'head' over all; front: 'back', 'wing' over both wings, 'body' over breast and forelegs, 'crest' over the mane behind the horns, 'head' over all. p is the pose of this frame (its names: SIDE, FRONT)
KEYS: per level (frame, pose, how it gets there); a pose is what differs from rest; GRIN: from when to when the jaws are open"""
from free import *

HEAD = '''
....kkkkk.........
..kkrrrrrk.....kk.
.krrrrrrrkkk.kkrrk
.krrrkkkrrrrkrrrkk
.kmrrkeEkrrrrrrrrk
.kmmrrkkrrrrrmkskk
.kmmmrrrwkkkkwksk.
.kwmmrkssk.k.kkk..
.kwwjjjksk.kskk...
..kwjjjjkkkkskjk..
...kkwwwjjjjwkk...
.....kkkkkkkk.....'''
OPEN = '''
.......kkk..kkkk..
....kkkrrrkkrrrrk.
..kkrrrkkrrrrrrkrk
.krrrkkeEkrrrrrrmk
.krrrrrkkrrrrkkkk.
.kmrrrrrrrmmkkssk.
.kmmrrrmkssk.kksk.
.kwmmrmkwksk..kk..
.kwwmjjkkwkkkskk..
..kwwjjjkkwwkskkk.
...kkwwjjjjjjjjjk.
.....kkkwwwwwkkk..
........kkkkk.....'''
FACE = '''
....kkkkkk....
..kkrrrrrrkk..
.krrrrrrrrrmk.
krrkkrrrrkkmwk
kmekkkrrkkkewk
.kmeEkrrkEewk.
.kmmkrrrrkmwk.
..kmrrrrrrwk..
..kmrrrrrmwk..
..ksrrrrrmsk..
.kksrrrrrmskk.
.ksrrrrrrmwsk.
.kskkkrrkkksk.
..krrkrrkmwk..
..kskrrrrksk..
..kkskwwkskk..
...kjkkkkjk...
....kjjjjk....
.....kkkk.....'''
ROAR = '''
....kkkkkk....
..kkrrrrrrkk..
.krrrrrrrrrmk.
krrkkrrrrkkmwk
kmekkkrrkkkewk
.kmeEkrrkEewk.
.kmmkrrrrkmwk.
..kmrrrrrrwk..
.kkrkkrrkkwkk.
.ksrrkrrkmwsk.
.ksskrrrrkssk.
.ksksksksksk..
.kwkkkkkkkkwk.
.kwkkwwwwkkwk.
.kjkkwwwwkkjk.
..kjskkkksjk..
..kjjsjjsjjk..
...kkjjjjkk...
.....kkkk.....'''
PAW = '''
.kkkk..
krrrmkk
ksrsmsk
ksksksk'''
PAWF = '''
.kkkkk.
krrrmmk
ksrsmsk
ksksksk'''
# younger bodies: AGE is how long, how high and how thick he is built next to the poses below, YOUTH how far each part has grown (horn, wing, arm, tail, neck, mane, blade), HEADS and PAWS their own drawings
AGE = {1: (1, 1, 1), 2: (1, 1, 1), 3: (1, 1, 1)}; YOUTH = {}; HEADS = {}; PAWS = {}; K = [1, 1, 1]
# hide of each level: m the half tone, j the lower jaw, e the eye; body and neck: how far round the red and the half tone reach (1 none, -1 all)
SKIN = {1: dict(m='w', j='u', e='o', E='o'), 2: dict(m='w', j='w', e='s', E='s'), 3: dict(m='r', j='w', e='W', E='W')}
BODY = {1: (-.12, -.86), 2: (-.3, -.93), 3: (-.42, -.97)}; NECK = {1: (-.4, -.9), 2: (-.42, -.94), 3: (-.45, -.97)}

SIDE = {
 1: dict(rest=dict(tail=[(-9, -11, 3.4), (-14, -8, 2.9), (-18, -4, 2.2), (-22, -2, 1.5), (-25, -4, .7)], trunk=[(-8, -11.5, 3.9), (-3, -14.5, 4.4), (3, -18.5, 5.2)], neck=[(3, -19, 4.6), (7, -21, 3.7), (10, -21.5, 3.3)], head=(8, -27), horn=[(13, -25.5, 1.9), (6, -30, 1.5), (-2, -33, .4)],
          root=(0, -18), wrist=(-8, -22), tips=[(-20, -9), (-17, -5), (-13, -3)], far=0, mane=0, paw=(0, 0)),
     low=dict(trunk=[(-8, -11.5, 3.9), (-3, -14.5, 4.4), (2, -18, 5.2)], neck=[(2, -18, 4.6), (7, -17, 3.7), (11, -15.5, 3.3)], head=(9, -20), horn=[(13, -19, 1.7), (6, -23, 1.4), (-2, -26, .4)], mane=-.1, root=(-1, -18), wrist=(-8, -21), tail=[(-9, -11, 3.4), (-14, -8, 2.9), (-18, -4, 2.2), (-22, -2, 1.5), (-26, -2, .7)]),
     up=dict(tail=[(-9, -11, 3.4), (-14, -9.5, 2.9), (-19, -9, 2.2), (-23, -12, 1.5), (-24, -17, .7)], trunk=[(-8, -11.5, 3.9), (-3, -15.5, 4.4), (3, -20.5, 5.2)], neck=[(3, -21, 4.6), (7, -25.5, 3.7), (9, -29, 3.3)], head=(6, -35), horn=[(10, -34, 1.7), (3, -37, 1.4), (-5, -37, .4)],
          root=(-1, -20), wrist=(-11, -26), tips=[(-27, -19), (-26, -11), (-19, -5)], far=1, mane=1.1)),
 2: dict(rest=dict(tail=[(-9, -10.5, 3.7), (-14, -7, 3.1), (-19, -4, 2.4), (-24, -5, 1.6), (-26, -9, .8)], trunk=[(-8, -11, 4), (-3, -14.5, 4.5), (3, -18.5, 5.4)], neck=[(3, -19.5, 4.7), (6.5, -23, 3.9), (9, -25, 3.5)], head=(7, -30.5), horn=[(12, -28.5, 1.9), (5, -33, 1.5), (-3, -35, .4)],
          root=(-2, -16.5), wrist=(-12, -21), tips=[(-25, -20), (-25, -11), (-19, -5)], far=0, mane=1.05, paw=(0, 0)),
     low=dict(trunk=[(-8, -11, 4), (-3, -14, 4.5), (2, -17.5, 5.4)], neck=[(2, -18.5, 4.7), (6, -20, 3.9), (9, -20.5, 3.5)], head=(7, -26), horn=[(12, -24, 1.9), (4, -28, 1.5), (-4, -29, .4)], mane=.3, root=(-3, -16), wrist=(-12, -20), tips=[(-24, -11), (-22, -6), (-16, -3)]),
     up=dict(tail=[(-9, -11, 3.7), (-15, -10, 3.1), (-20, -9, 2.4), (-25, -13, 1.6), (-26, -19, .8)], trunk=[(-8, -11.5, 4), (-3, -15.5, 4.6), (3, -20, 5.5)], neck=[(3, -21, 4.7), (7, -25.5, 3.9), (10, -28, 3.5)], head=(8, -34), horn=[(13, -32, 1.9), (5, -35.5, 1.5), (-3, -36.5, .4)], root=(-2, -19), wrist=(-13, -28), tips=[(-28, -33), (-31, -22), (-26, -11)], mane=1.35, far=1)),
 3: dict(rest=dict(tail=[(-9, -10, 3.8), (-14, -6, 3.1), (-19, -3, 2.4), (-22, -4, 1.7), (-24, -8, .8)], trunk=[(-8, -10.5, 4), (-3, -13.5, 4.6), (3, -17, 5.6)], neck=[(3, -18, 4.8), (7, -19.5, 4), (10, -20, 3.6)], head=(8, -26), horn=[(13, -24, 1.9), (6, -27, 1.5), (-1, -27, .4)],
          root=(-4, -14), wrist=(-14, -21), tips=[(-23, -28), (-25, -19), (-22, -11)], far=1, mane=1.3, paw=(0, 0)),
     low=dict(trunk=[(-8, -10.5, 4), (-4, -13.5, 4.6), (1, -18, 5.6)], neck=[(1, -19, 4.8), (4, -23, 4), (6, -25.5, 3.6)], head=(3, -31), horn=[(8, -29, 1.9), (0, -32, 1.5), (-7, -32, .4)], root=(-4, -16), wrist=(-13, -21), tips=[(-24, -18), (-25, -11), (-19, -6)], far=0, mane=.7, paw=(4, 9)),
     up=dict(tail=[(-9, -11, 4), (-15, -10, 3.4), (-21, -9, 2.7), (-26, -13, 1.8), (-28, -19, .8)], trunk=[(-8, -11.5, 4.2), (-3, -14.5, 4.8), (4, -17.5, 5.8)], neck=[(4, -19, 5), (9, -21, 4.2), (12, -22.5, 3.8)], head=(11, -28), horn=[(16, -26, 1.9), (9, -29, 1.5), (2, -29, .4)],
          root=(-3, -17), wrist=(-15, -29), tips=[(-26, -41), (-32, -31), (-29, -18)], mane=1.6))}
# front, his left half: top of the face, shoulder, wrist and blade tips, horn from the top of the face
FRONT = {
 1: dict(rest=dict(head=-26, sh=(7, -18, 3.6), horn=[(4, 2, 1.7), (9, -3, 1.4), (15, -6, .4)], wrist=(12, -21), tips=[(20, -5), (17, -2), (14, -5)], mane=.1, tail=[(5, -9, 3), (12, -5, 2.4), (18, -4, 1.7), (21, -9, .7)], paw=0),
     low=dict(head=-20, sh=(7, -18.5, 3.6), wrist=(12, -24), mane=0, tail=[(5, -9, 3), (12, -5, 2.4), (18, -3, 1.7), (23, -4, .7)]),
     up=dict(head=-32, sh=(7, -20, 3.6), wrist=(16, -28), tips=[(27, -11), (22, -5), (15, -6)], mane=1.1, tail=[(5, -9, 3), (13, -7, 2.4), (21, -9, 1.7), (23, -16, .7)])),
 2: dict(rest=dict(head=-30, sh=(7.5, -18, 3.8), horn=[(4, 2, 1.75), (10, -1, 1.45), (17, -5, .4)], wrist=(15, -24), tips=[(25, -13), (22, -5), (17, -3)], mane=.6, tail=[(5, -9, 3), (12, -5, 2.6), (18, -4, 1.9), (22, -8, .8)], paw=0),
     low=dict(head=-24, sh=(7.5, -18, 3.8), wrist=(14, -22), tips=[(22, -7), (18, -3), (14, -5)], mane=.3),
     up=dict(head=-32, sh=(8, -19, 3.8), wrist=(18, -29), tips=[(30, -31), (31, -19), (25, -8)], mane=1.3, tail=[(5, -9, 3), (13, -7, 2.6), (21, -8, 1.9), (24, -15, .8)])),
 3: dict(rest=dict(head=-25, sh=(8, -18, 4), horn=[(4, 2, 1.8), (9, -2, 1.5), (16, -4, .4)], wrist=(17, -30), tips=[(24, -17), (22, -7), (17, -4)], mane=1.1, tail=[(5, -9, 3), (11, -5, 2.8), (17, -3, 2), (20, -6, .8)], paw=0),
     low=dict(head=-30, sh=(8, -19, 4), wrist=(16, -25), tips=[(22, -9), (19, -4), (14, -6)], mane=.5, paw=9),
     up=dict(head=-26, sh=(8.5, -17, 4), wrist=(19, -30), tips=[(28, -43), (30, -29), (28, -14)], mane=1.5, tail=[(5, -9, 3), (12, -6, 2.8), (19, -7, 2), (23, -14, .8)]))}
KEYS = {1: [(2, 'rest', ease), (13, 'low', ease), (17, 'up', snap), (31, 'up', ease), (45, 'rest', ease)], 2: [(46, 'rest', ease), (59, 'low', ease), (63, 'up', snap), (79, 'up', ease), (92, 'rest', ease)], 3: [(92, 'rest', ease), (103, 'low', ease), (105, 'low', ease), (108, 'up', heavy), (124, 'up', ease), (142, 'rest', ease)]}
STAMP = 107

def blend(a, b, k): return [mix(u, v, k) for u, v in zip(a, b)] if isinstance(a, list) else mix(a, b, k)
def pose(q):
    """q.at: a pose of a move (gait.py) in place of the film's"""
    P = (SIDE if q.side else FRONT)[q.lv]; K = KEYS[q.lv]; full = lambda n: {**P['rest'], **P[n]}; o = P['rest']
    for (a, m, _), (b, n, how) in zip(K, K[1:]):
        if a <= q.t < b: k = how(q.t, a, b); o = {i: blend(full(m)[i], full(n)[i], k) for i in P['rest']}
    if hasattr(q, 'at'): o = q.at
    if q.lv in YOUTH:
        Y = YOUTH[q.lv]; grow = lambda root, v, k: tuple(mix(a, b, k) for a, b in zip(root, v)) + tuple(v[len(root):]); o = dict(o); root = o['root'] if q.side else (o['sh'][0], o['sh'][1] - 2); arm = grow(root, o['wrist'], Y['arm'])
        o['tips'] = [tuple(a + (t - w) * Y['wing'] for a, t, w in zip(arm, tip, o['wrist'])) for tip in o['tips']]; o['wrist'] = arm; o['tail'] = [grow(o['tail'][0][:2], v, Y['tail']) for v in o['tail']]
        if q.side: neck = o['neck']; end = grow(neck[0][:2], neck[-1][:2], Y['neck']); dx, dy = end[0] - neck[-1][0], end[1] - neck[-1][1]; o['neck'] = [grow(neck[0][:2], v, Y['neck']) for v in neck]; o['head'] = (o['head'][0] + dx, o['head'][1] + dy); o['horn'] = [(x + dx, y + dy, r) for x, y, r in o['horn']]
        else: o['head'] = mix(o['sh'][1], o['head'], Y['neck'])
        ox, oy = Y['seat'][q.side]; o['horn'] = [(x + ox, y + oy, r) for x, y, r in [grow(o['horn'][0][:2], v, Y['horn']) for v in o['horn']]]
    return types.SimpleNamespace(**o)
GRIN = {1: (18, 31), 2: (62, 82), 3: (107, 126)}; AT = {}; BELLY = True
def at(name, px, q, p): name in AT and AT[name](px, q, p)
def tooth_up(q, j, n, mane):
    """level 1: the mane snaps up from the brow back, lies down again tooth by tooth"""
    top = 2.05 if q.side else 1.1
    return mane if q.lv != 1 or hasattr(q, 'at') else (top * snap(q.t, 14 + (n - 1 - j) * .4, 17 + (n - 1 - j) * .4) * (1 + .1 * math.sin(q.t * 2.4 + j)) if q.t < 28 + j * 2.4 else top * (1 - ease(q.t, 28 + j * 2.4, 34 + j * 2.4)))

def mass(P, tone='rwk', at=(-.2, -.85), n=12, raw=False):
    """rows x y radius in three tones, light from the upper left; at: down to where the first and the second reach"""
    C = P if raw else crv(P, n); C = C if K == [1, 1, 1] else [(x * K[0], y * K[1], r * K[2]) for x, y, r in C]; o = {}
    for x in range(math.floor(min(c[0] - c[2] for c in C)), math.ceil(max(c[0] + c[2] for c in C)) + 1):
        for y in range(math.floor(min(c[1] - c[2] for c in C)), math.ceil(max(c[1] + c[2] for c in C)) + 1):
            d, a, b, r = min((math.hypot(x - a, y - b) / max(r, .3), a, b, max(r, .3)) for a, b, r in C)
            if d <= 1: l = (-(x - a) * .55 - (y - b) * .83) / max(r, 1); o[x, y] = tone[0] if l >= at[0] else tone[1] if l >= at[1] else tone[2]
    return o
def leaf(a, b, wide, bow, tone, at):
    """one blade of leather, of the wing or the mane: root a, tip b, bow: px its middle stands off the straight line"""
    dx, dy = b[0] - a[0], b[1] - a[1]; d = math.hypot(dx, dy) or 1; nx, ny = -dy / d, dx / d; p = lambda u, r: (a[0] + dx * u + nx * bow * math.sin(math.pi * u), a[1] + dy * u + ny * bow * math.sin(math.pi * u), r * wide / 2)
    return mass([p(0, .6), p(.3, 1), p(.6, .74), p(.84, .36), p(1, .1)], tone, at, 7)
def recolour(o, **c): return {k: c.get(v, v) for k, v in o.items()}
def stamped(px, rows, x, y, lv, flip=False): g = {}; grid(g, rows, x, y, flip); px.update(recolour(g, **SKIN[lv]))
WING = {1: ('rwk', (.04, -.6)), 2: ('rwk', (.02, -.6)), 3: ('rwk', (.0, -.6))}
def wing(px, q, root, wrist, tips, wide, bow, far=False, s=1, turned=False):
    tone, at = WING[q.lv]; at = (at[0] + .1, at[1]) if turned and q.lv == 3 else at; tone = 'wkk' if far else tone; p = lambda v: (v[0] * s, v[1])
    wide *= YOUTH.get(q.lv, {}).get('blade', 1)
    for i, tip in list(enumerate(tips))[::-1]:
        v = i / max(1, len(tips) - 1) * .75; lay(px, leaf(p(mix(wrist, root, v)), p(tip), wide, bow * -s, tone, at))
    lay(px, mass([(*p(root), 2.8), (*p(mix(root, wrist, .5)), 2.3), (*p(wrist), 1.9)], 'wwk' if far else 'rwk', (BODY[q.lv][0] - .1, -.8))); x, y = p(wrist); YOUTH.get(q.lv, {}).get('claw', 1) and lay(px, poly([(a * K[0], b * K[1]) for a, b in ((x - 1.5, y), (x + 1.5, y), (x + 2.4 * s, y - 4.5))], 'u' if far else 's'))
def mane_side(px, q, C, mane, a, b, n, long, tone, at):
    m = len(C) - 1
    for j in range(n):
        x, y, r = C[round(m * (a + (b - a) * j / (n - 1)))]; i = min(m, round(m * (a + (b - a) * j / (n - 1)))); x0, y0, _ = C[max(0, i - 4)]; x1, y1, _ = C[min(m, i + 4)]; back = math.atan2(y0 - y1, x0 - x1); up = tooth_up(q, j, n, mane); ln = YOUTH.get(q.lv, {}).get('mane', 1) * long * ((.75, 1, .95, .75) if n == 4 else (.7, .8, .9, .8, .6))[n - 1 - j] * (1 if q.lv == 1 else .45 + .42 * mane)
        turn = back + (.2 + up * 1.02) + .05 * wave(q.t, 6, j * .2) * (q.lv == 3); x, y = x - math.sin(back) * (r - 2.2), y + math.cos(back) * (r - 2.2); lay(px, leaf((x, y), (x + math.cos(turn) * ln, y + math.sin(turn) * ln), (4.8 if q.lv == 1 else 6.5) if n == 4 else 5, -1.2, tone, at))
def leg(px, P, q, foot, far=False, front=False, s=1):
    lay(px, mass(P, 'wkk' if far else 'rwk', (-.2, -1) if far else (BODY[q.lv][0], BODY[q.lv][1]))); x, y = P[-1][:2]; g = {}; rows = PAWS.get(q.lv, PAWF if front else PAW); grid(g, rows, round(x * K[0]) - len(rows.split()[0]) // 2 + foot, round((y + 2) * K[1]) - len(rows.split()) + 1); px.update(recolour(g, r='w' if far else 'r', m='k' if far else 'w', s='u' if far else 's'))
def gloss(px, *strokes):
    for c, *pts in strokes:
        for x, y in ((a * K[0], b * K[1]) for a, b in pts):
            if px.get((round(x), round(y))) in tuple('rwu'): px[round(x), round(y)] = c
def step(P, off, hip=(0, 0)):
    """a leg's four places, its foot off px ahead and up: the knee gives, the root stays on the body"""
    dx, up = off; return [(x + dx * a + hip[0] * h, y - up * b + hip[1] * h, r) for (x, y, r), a, b, h in zip(P, (0, .35, .85, 1), (0, .6, 1, 1), (1, .5, .1, 0))]
def side_view(px, q):
    p = pose(q); go = getattr(p, 'legs', {}); hip = getattr(p, 'hip', (0, 0)); foot = lambda P, n: step(P, go[n], hip if n[0] == 'h' else (0, 0)) if n in go else P; L = q.lv; b = q.b; N = crv([(x, y - b * i / 3, r) for i, (x, y, r) in enumerate(p.neck)]); T = crv([(x, y - b * i / 3, r) for i, (x, y, r) in enumerate(p.trunk)]); S = p.trunk[-1]; wag = getattr(q, 'wag', wave(q.t, 2, .1)); tail = crv(p.tail[:-1] + [(p.tail[-1][0], p.tail[-1][1] - 1.5 * wag, p.tail[-1][2])]); stir = wave(q.t, 3, .3) * (L == 3)
    AT and at('back', px, q, p); near = [(x, y + stir * (1 - i * .4)) for i, (x, y) in enumerate(p.tips)]; off = getattr(p, 'off_wing', None); wing(px, q, (p.root[0] + 1, p.root[1] - 2), *((off[0], off[1:], 5 * p.broad) if off else ((p.wrist[0] + 4, p.wrist[1] - 1), [(x + 5, y - 2) for x, y in near[:3 if L == 1 else 2]], 5)), 1, True)
    leg(px, foot([(S[0] + 1, S[1] + 2, 3.2), (S[0] + 3, -10, 2.2), (S[0] + 5, -5, 1.8), (S[0] + 5, -2, 1.6)], 'ff'), q, 1, True); leg(px, foot([(-8, -10, 3.4), (-11, -6, 2.4), (-15, -4, 1.7), (-14, -2, 1.5)], 'hf'), q, 1, True)
    if L == 3: mane_side(px, q, tail[::-1], p.mane * .8, .3, .95, 5, 6, 'rwk', (.1, -.6))
    lay(px, mass(tail, 'rwk', BODY[L], raw=True)); at('tail', px, q, p)
    horns = lambda: [lay(px, mass([(x + .5, y - 1.2 - q.h, r * .9) for x, y, r in p.horn], 'uuw')), lay(px, mass([(x, y - q.h, r) for x, y, r in p.horn], 'suw', (-.35, -1.1)))]
    if L < 3: horns()
    mane_side(px, q, T + N, p.mane, *((.3, .88, 4, 17) if L == 1 else (.2, .92, 4, 15)), 'rwk', (-.1, -.8))
    lay(px, mass(T, 'rwk', BODY[L], raw=True), mass(N, 'rwu' if L == 1 else 'rwk', NECK[L], raw=True)); leg(px, foot([(-8, -10, 4.4), (-4.5, -8, 2.9), (-10, -4.5, 1.8), (-9, -2, 1.6)], 'hn'), q, 1); at('body', px, q, p)
    fx, fy = p.paw; leg(px, foot([(S[0], S[1] + 3, 4.2), (S[0] - 1.5 + fx * .8, -11 - fy * .6, 2.6), (S[0] + .5 + fx * .8, -5 - fy, 1.8), (S[0] + fx, -2 - fy, 1.6)], 'fn'), q, 1); at('arm', px, q, p)
    if L == 1 and L not in YOUTH: x, y = round(S[0]), round(S[1]); gloss(px, ('s', (x - 1, y + 2), (x, y + 3), (x + 1, y + 4)), ('s', (x + 2, y + 1), (x + 3, y + 2), (x + 3, y + 3)))
    wing(px, q, p.root, p.wrist, near, (5.5, 6.2, 7)[L - 1] * getattr(p, 'broad', 1), 1.5); at('wing', px, q, p)
    if L == 3: horns()
    hx, hy = round(p.head[0]), round(p.head[1]) - q.h
    grin = getattr(q, 'grin', GRIN[L][0] <= q.t < GRIN[L][1]); stamped(px, HEADS.get((L, True), (HEAD, OPEN))[grin], round(hx * K[0]), round(hy * K[1]), L); at('head', px, q, p)

def one_horn(H, s, q): return H
def toward(P, off, way):
    """a leg seen from the front (way 1) or behind (-1): its foot a step ahead lies lower or higher on the ground"""
    dx, up = off; n = len(P) - 1; return [(x, y + (dx * .6 * way - up) * (i / n) ** .8, r) for i, (x, y, r) in enumerate(P)]
def front_view(px, q):
    p = pose(q); go = getattr(p, 'legs', {}); L = q.lv; sx, sy, sr = p.sh; sy -= q.b; hy = round(p.head) - q.h; lean, hx = getattr(p, 'lean', 0), round(getattr(p, 'turn', 0)); wag = getattr(q, 'wag', wave(q.t, 2, .1)); foot = lambda P, n: toward(P, go[n], 1) if n in go else P; stir = wave(q.t, 3, .3) * (L == 3)
    at('back', px, q, p); tail = p.tail[:-1] + [(p.tail[-1][0], p.tail[-1][1] - 1.5 * wag, p.tail[-1][2])]; lay(px, mass(tail, 'rwk', (BODY[L][0] + .25, BODY[L][1])))
    for s in (1, -1): wing(px, q, (sx + lean * s, sy - 2), (p.wrist[0], p.wrist[1] - q.b), [(x, y + stir * (1 - i * .4)) for i, (x, y) in enumerate(p.tips)], (5, 5.3, 5.6)[L - 1] * getattr(p, 'broad', 1), (1.5, .5, -.4)[L - 1], s=s, turned=s > 0)
    at('wing', px, q, p)
    for s in (1, -1): leg(px, foot([(s * 6, -10, 2.4), (s * 7, -7, 1.8), (s * 6, -5, 1.5)], 'hn' if s < 0 else 'hf'), q, -s, True, True)
    lay(px, mass([(lean, sy - 1, 6.8), (lean, sy + 3, 5.8), (0, -11, 3.2)], 'rwk', NECK[L]))
    if L != 2 or BELLY:
        for i, y in enumerate(range(round((round(sy) + 3) * K[1]), round(-8 * K[1]), 3)): wide = range(-round(3 * K[0]), round(3 * K[0])); px.update({(x, y + j): ('s' if x < 0 else 'u') if L < 3 else ('r' if x < 0 else 'w') for x in wide for j in (0, 1)}); px.update({(x, y + 2): 'k' for x in wide})
    for s in (1, -1): up = p.paw if s < 0 else 0; leg(px, foot([(s * sx + lean, sy, sr), (s * (sx + 1.4), -11 - up * .5, 2.3), (s * (sx + .3), -5 - up, 1.7), (s * (sx + .5), -2 - up, 1.6)], 'fn' if s < 0 else 'ff'), q, 0, False, True)
    lay(px, mass([(lean, sy, 5.2), (hx, hy + 6, 4.6)], 'rwk', NECK[L]))
    at('body', px, q, p)
    for i, (x, ln) in enumerate(((-8, .52), (8, .52), (-4.5, .78), (4.5, .78), (0, 1))): up = tooth_up(q, (0, 0, 1, 1, 3)[i], 4, p.mane); ln *= YOUTH.get(L, {}).get('mane', 1) * (11, 11.3, 11.5)[L - 1] * (.3 + .7 * up); lay(px, leaf((x * .55 + hx, hy + 4), (hx + x * (.7 + .35 * up) + .6 * wave(q.t, 6, i * .2) * (L == 3), hy + 1 - ln), (5, 5.5, 6)[L - 1], .6 if x < 0 else -.6 if x else 0, 'rwk', (.0, -.75)))
    for s in (1, -1): lay(px, mass([(x * s + hx, y + hy, r) for x, y, r in one_horn(p.horn, s, q)], 'suw', (-.35 if s < 0 else -.1, -1.1)))
    at('crest', px, q, p)
    grin = getattr(q, 'grin', GRIN[L][0] <= q.t < GRIN[L][1])
    face = HEADS.get((L, False), (FACE, ROAR))[grin].strip('\n'); stamped(px, face, hx - face.index('\n') // 2, round(hy * K[1]), L)
    at('head', px, q, p)

# dust is one torn sheet: a field stretched along the wind, cut where it is thin, so its edge frays the way it is blown
def grain(a, b, seed):
    i, j = math.floor(a), math.floor(b); u, v = (k * k * (3 - 2 * k) for k in (a - i, b - j)); return mix(mix(noise(i, j, seed), noise(i + 1, j, seed), u), mix(noise(i, j + 1, seed), noise(i + 1, j + 1, seed), u), v)
def islands(o):
    """the px of o in pieces that hang together"""
    left = set(o)
    while left:
        todo = [left.pop()]; piece = []
        while todo:
            x, y = c = todo.pop(); piece.append(c)
            for e in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if e in left: left.discard(e); todo.append(e)
        yield piece
def torn(area, thick, blow, cell, sink, seed, thin):
    """area: x0 x1 up1; thick(x, up): 1 in the middle of the cloud, 0 at its edge; blow: how far the wind bends it; sink: px it has come down; thin 0 to 1: how much of it is umber already"""
    x0, x1, top = area; L, S = cell; f = {}; bend = lambda up: blow * (max(0, up) / 40) ** 1.5 * 40
    for x in range(x0 - 2, x1 + 5):
        for up in range(-3, top + 2): f[x, -up] = .72 * grain((x + bend(up)) / S, (up + sink) / L, seed) + .28 * grain((x + bend(up)) / S * 2.1, (up + sink) / L * 2, seed + 9)
    o = {(x, y): n for (x, y), n in f.items() if x0 <= x <= x1 and 0 <= -y <= top and thick(x, -y) > 0 and n + thick(x, -y) > 1}
    for piece in islands(o):
        if len(piece) < 9: [o.pop(c) for c in piece]
    for piece in islands({(x, y) for x in range(x0, x1 + 1) for y in range(-top, 1)} - set(o)):
        if len(piece) < 7: o.update({c: f[c] for c in piece})
    r = {(x, y): 'w' if f[x, y] - f[x + 2, y + 2] > .13 else 'r' for x, y in o}
    for tone in 'wr':
        for piece in islands([c for c in r if r[c] == tone]):
            if len(piece) < 6: r.update(dict.fromkeys(piece, 'rw'[tone == 'r']))
    if thin: r = {(x, y): 'u' if c == 'r' and n + thick(x, -y) < 1 + .4 * thin else c for (x, y), c in r.items() for n in (f[x, y],)}
    return r
def powder(put, q):
    a = q.t - STAMP
    if not 0 <= a < 36: return
    k = snap(a, 0, 5); fall = ease(a, 10, 36); mid = -9 * ease(a, 5, 30)
    thick = lambda x, up: 1.25 - (abs(x - mid) / (16 + 26 * k)) ** 3.2 - (up / ((44 * k + 15 * k * math.exp(-((x + 14) / 12) ** 2) + 12 * k * math.exp(-((x - 21) / 9) ** 2)) * (1 - .68 * fall) + 1)) ** 2.4 - .8 * ease(a, 9, 36) - .5 * max(0, 3 - up) * noise(x // 3, 1)
    o = torn((-38, 38, 55), thick, -.3 - .75 * ease(a, 0, 20), (15, 5), a * .8 if a < 8 else 6.4 + (a - 8) * 1.1, 4 + q.side, ease(a, 17, 32)); o and put(o, 0, -1)
def shade(px, q):
    """he stands dark in his own powder, the light comes back from his front as it drifts off"""
    if q.lv != 3 or not STAMP + 2 <= q.t < STAMP + 20: return
    line = mix(40, -40, ease(q.t, STAMP + 9, STAMP + 20))
    for k, c in px.items():
        if k[0] + k[1] * .3 < line - 8 and c in 'rwus': px[k] = {'r': 'w', 'w': 'k', 'u': 'w', 's': 'u'}[c]
def clean(px):
    """a lone px of hide takes the colour round it"""
    for (x, y), c in list(px.items()):
        if c in 'rwuk':
            near = [px.get((x + a, y + b)) for a in (-1, 0, 1) for b in (-1, 0, 1) if a or b]
            if c not in near and None not in near: px[x, y] = max('rwuk', key=near.count)
def body(px, q): K[:] = AGE[q.lv]; (side_view if q.side else front_view)(px, q); clean(px); shade(px, q)

CLOD = ({(0, 0): 'u', (1, 0): 'u', (0, 1): 'w', (1, 1): 'w', (2, 1): 'w'}, {(0, 0): 'u', (1, 0): 'u', (1, 1): 'w'}, {(0, 0): 'r', (1, 0): 'u', (0, 1): 'u', (1, 1): 'w'})
def burst(put, q):
    """level 1: the dust of the mane, one torn sheet off the whole neck, it leans back and sinks again"""
    a = q.t - 15
    if not 0 <= a < 19: return
    k = snap(a, 0, 4); fade = ease(a, 6, 20); foot = (lambda x: max(17, 25 + x * .7)) if q.side else (lambda x: 33 - abs(x) * .75); c, w = (-7 - a * .5, 8 + 12 * k) if q.side else (-a * .3, 7 + 14 * k)
    thick = lambda x, up: 1.3 - (abs(x - c) / w) ** 2.6 - (max(0, up - foot(x)) / ((5 + (22 if q.side else 19) * k) * (1 - .6 * fade))) ** 2.2 - .75 * fade if up > foot(x) - 9 else 0
    o = torn((-30, 26, 55), thick, -.5 - .4 * ease(a, 0, 14), (10, 4), a * .8, 9 + q.side, ease(a, 8, 17)); o and put({(x, y + 3): c for (x, y), c in o.items()}, 0, -3)
def dust(put, q):
    """level 1: the mane throws its earth up as it stands, that falls fast"""
    for j in range(8):
        x0, up0 = (-7 + j * 1.7, 36) if q.side else (-6 + j * 1.6, 40); at = 16 + j % 3; vx = (j - 3.5) * .42 - (.5 if q.side else 0); y = -3 + j % 3 * 4; a = (q.t - at) % LOOP; x, up, lies = fly(a, vx, 1.2 + noise(j, 1) * 1.2, .26, up0)
        if a < 60 and lies < 9: put(CLOD[j % 2] if not lies else {(i, 0): 'u' if i in (0, 1) else 'w' for i in range(-1, 3)} if lies < 5 else {(0, 0): 'w', (1, 0): 'w'}, x0 + x, y, up)
DYED = [(-30, 1, 5, 0), (-21, 7, 6, 3), (-5, 10, 5, 6), (13, 8, 6, 2), (27, 3, 5, 5)]
def dyed(n, grown, seed):
    """a tuft of grass the dust has fallen on: blades like those of the ground, umber, a few still red"""
    o = {}
    for i in range(0, n * 2 - 1, 2):
        for row in (0, 4) if 1 < i < n * 2 - 3 else (0,): h = round((2 + (noise(i, seed, row) > .4)) * clamp(grown * 1.5 - .5 * noise(i, seed))); o.update({(i - n, row - y): 'r' if (i // 2 + seed) % 3 == 0 and row == 0 else 'u' for y in range(h)})
    return o
def flat(put, q):
    if q.lv == 3:
        for j, (x, y, n, late) in enumerate(DYED):
            o = dyed(n, ease(q.t, STAMP + 14 + late, STAMP + 24 + late) if q.t >= STAMP else 1 - ease(q.t, 40 + late * 5, 66 + late * 5), j + 11); o and put(o, x, y)
def stamp(put, q):
    """level 3: turf and earth leap from under the paw"""
    a = q.t - STAMP; x0 = 4 if q.side else -8
    for j in range(8):
        vx = (j - 3.5) * .5; x, up, lies = fly(max(0, a), vx, 1.6 + noise(j, 7) * 1.5, .22)
        if 0 <= a and lies < 8 and abs(x0 + x) < 36: put({(0, 0): 'l', (1, 0): 'g', (0, 1): 'u', (1, 1): 'w', (2, 1): 'w'} if j % 2 else CLOD[0], x0 + x, 5, up)
    for at, x, up in ((14, -23, 22), (44, -20, 14), (74, -24, 18)) if q.side else ((14, -23, 16), (44, 23, 14), (74, -22, 18)):
        a = (q.t - at) % LOOP; h = up - .5 * a
        if a < 60 and h > 0: put({(i + (n > 0), n): 'u' if n < 1 else 'w' for n in range(2) for i in range(3)}, x + 2 * math.sin(a * .3) - a * .1, 3, h)
        elif a < 60 and h > -4: put({(i, 0): 'u' for i in range(4)}, x - a * .1, 3)

def under(put, q):
    if q.lv == 1: burst(put, q)
    if q.lv == 3: powder(put, q)
def over(put, q):
    if q.lv == 1: dust(put, q)
    if q.lv == 3: stamp(put, q)
