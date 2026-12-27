"""raven: number 6, black with a purple tint. feathers, not skin: every quill is a fuse; as he opens, blue runs down the shafts and stands as a flame on each tip
shapes of his own: blade (one feather, or a finger of a wing), mass (a limb in three tones), down (a whelp's fluff), edge (the outline, last of all)
letters of his own: feathers wear 1 2 3 until sheen() has passed over them: A B E, or Q R E in the sheen; S T a young quill's sheath; M N bare skin
levels are tables: heads by hand (SKULL + SHUT or GAPE from the side, MASK + LIPS or CRY from the front); WING, SIDE, FRONT; ear tufts and ruff: (angle, length, x, y from the head's corner, width), last one nearest; at rest they lie low, open they rise"""
from night import *
COAT = 'violet'; DARK = dict(E='k', M='w', N='n', S='w', T='w'); PALE = dict(E='W', M='e', N='i', S='b', T='n')
TONES = dict(violet=dict(DARK, Q='b', R='n'), black=dict(DARK, Q='p', R='n'), white=dict(PALE, Q='e', R='W'), pink=dict(PALE, Q='y', R='W'))
rad = math.radians
def G(rows, x, y, flip=False): o = {}; grid(o, rows, x, y, flip); return o
def mass(P, at=(.1, -.5), tone='ABC', n=12):
    """rows x y radius: lit edge, plane, shade; at: down to where plane and shade reach"""
    C = crv(P, n) if len(P) > 1 else P; o = {}
    for x in range(math.floor(min(c[0] - c[2] for c in C)), math.ceil(max(c[0] + c[2] for c in C)) + 1):
        for y in range(math.floor(min(c[1] - c[2] for c in C)), math.ceil(max(c[1] + c[2] for c in C)) + 1):
            d, a, b, r = min((math.hypot(x - a, y - b) / max(r, .3), a, b, max(r, .3)) for a, b, r in C)
            if d <= 1: o[x, y] = tone[1] if (-(x - a) * .5 - (y - b) * .87) / max(r, 1) >= at[0] else tone[2]
    for (x, y), c in list(o.items()):
        if c == tone[1] and (x, y - 1) not in o: o[x, y] = tone[0]
    return o
def blade(a, deg, ln, w, bow=0., tone='123', lit=None, blunt=.55, end=0):
    """one feather from a, deg 0 ahead 90 up, w wide; lit: 0 to 1, how far blue has run down its shaft; end: how much of its tip is lit"""
    ux, uy = math.cos(rad(deg)), -math.sin(rad(deg)); nx, ny = uy, -ux
    if nx * -.5 + ny * -.87 < 0: nx, ny, bow = -nx, -ny, -bow
    R = math.ceil(ln + w); o = {}
    for x in range(math.floor(a[0]) - R, math.ceil(a[0]) + R + 1):
        for y in range(math.floor(a[1]) - R, math.ceil(a[1]) + R + 1):
            dx, dy = x - a[0], y - a[1]; u = (dx * ux + dy * uy) / ln
            if not -.02 <= u <= 1: continue
            v = dx * nx + dy * ny - bow * math.sin(math.pi * u); h = w / 2 * min(1, .55 + u * 1.6) * (1 if u < blunt else math.sqrt(max(0, 1 - ((u - blunt) / (1 - blunt)) ** 2)))
            if abs(v) <= max(h, .5): o[x, y] = tone[0] if v > h - 1 else tone[1] if v > -h * .35 else tone[2]
            if end and u > 1 - end and v > -h * .5 and (x, y) in o: o[x, y] = tone[0]
            if abs(v) <= .55 and lit is not None and u < lit: o[x, y] = 'F' if u > lit - .2 else 'G' if u > lit - .5 else 'H'
    return o
def tip(a, deg, ln): return a[0] + math.cos(rad(deg)) * ln, a[1] - math.sin(rad(deg)) * ln
def dim(o): d = {'1': '2', '2': '3', '3': 'C', 'A': 'B', 'B': 'C'}; return {k: d.get(c, c) for k, c in o.items()}
def edge(px):
    for x, y in [p for p in px if any(e not in px for e in ((p[0] + 1, p[1]), (p[0] - 1, p[1]), (p[0], p[1] + 1), (p[0], p[1] - 1)))]: px[x, y] = 'k'
def sheen(px, q):
    """a slow light over the feathers, once there and back a loop"""
    c = 24 * wave(q.t, 1); m = {'1': 'A', '2': 'B', '3': 'E'}
    for (x, y), v in px.items():
        if v in m: d = abs(x * .8 - y * .6 - 6 - c); px[x, y] = {'1': 'Q', '2': 'R'}.get(v, 'E') if d < 7 else m[v]
def ring(px, *parts, ink='D'): lay(px, *parts, ink=ink)
def face(rows, x, y):
    """a head from the front, its left half; the right one: A is B, 4 (B on the left) is C"""
    o = {}
    for j, r in enumerate(rows.strip('\n').split('\n')):
        n = len(r)
        for i, c in enumerate(r):
            if c not in '. ': o[x - n + i, y + j] = c.replace('4', 'B'); o[x + n - 1 - i, y + j] = {'A': 'B', '4': 'C'}.get(c, c)
    return o
def candle(px, x, y, high, t, seed):
    """a small flame on the tip of a feather, its foot at x y"""
    if high < 1.5: return
    n = high * (1 + .16 * math.sin(t * 1.1 + seed * 2.3)); lean = math.sin(t * .6 + seed * 1.7) * 1.2; o = {}
    for r, up, c in ((1.9, 1, 'H'), (1.2, .72, 'G'), (.6, .45, 'F')): o.update({k: c for k in tube([(x, y - .5, r), (x, y - n * .35 * up, r * .95), (x + lean, y - n * up, .3)], 'HH')})
    px.update(o)
PAW = '''
..BBB..
.BBBBB.
CBBABAB
CCkCkCk'''
PAWF = '''
.ABBB.
ABBBBC
ABABAC
CkCkCk'''
# a head is its skull and one of two jaws. the eye: W y, ! its slit; o shut it is one line. he is feathered to below the eyes, ticks of light on brow and cheek; the muzzle is bare
SKULL = {1: '''
....kkkkkk....
..kkAAAAAAkk..
.kAABBABBBBAk.
kABBABBBABBBAk
kBACkkkkkBBBAk
kACkkkkkkkBBBk
kBCkWyy!ykBBBk
kACkyyy!ykCBkk
kCCCkyyykCBBBk
.kACCkkkCBBBBk''', 2: '''
.....kkkkkk.....
..kkkAAAAAAkk...
.kAABBABBBBBAk..
kABBABBBABBBBAk.
kBACCkkkkkBBBBAk
kACCkkkkkkkBBBAk
kBCkWyy!ykkCBBBk
.kACkyyy!kCBBkBk
.kCCCkkkkCCBBBBk''', 3: '''
......kkkkkkk.....
...kkkAAAAAAAkk...
.kkAABBBABBBBBAkk.
kAABBAABBBABBBBBAk
kBAACCkkkkkBBBBBAk
kACCkkkkkkkkBBBBBk
kBCCkWyy!ykkkBBBBk
kABCCkyyy!kCCBBkBk
.kCACCkkkkCCBBBBBk'''}
SHUT = {1: '''
kABCCACCCBBBBk
.kkCCCkkkkkkk.
...kCCCABBBk..
....kkkkkkk...''', 2: '''
kABCCACCCBBBBBk.
.kkACCCkkkkkkkk.
..kCCCkkABBBBk..
...kkkCCBBBkk...
.....kkkkkk.....''', 3: '''
kABCCABCCCBBBBBBCk
.kkACCCCkkkkkkkkk.
..kCABCkkABBBBBk..
...kkCCCCBBBBkk...
.....kkkkkkkk.....'''}
GAPE = {1: '''
kABCCACCBBBBk.
.kkCCkkkkkkk..
..kCCkHGFHk...
...kCCkHGHk...
....kkCkkBk...
......kkkk....''', 2: '''
kABCCACCBBBBBBBk
.kkACCkkkkkkkkk.
..kCCkHHGkkWkWk.
..kACkHGFGHkk...
...kCCkHGGHkWk..
....kkCkkkkkBk..
......kCBBBBk...
.......kkkkk....''', 3: '''
kABCCABCCBBBBBBBCk
.kkACCCkkkkkkkkkk.
..kCABCkHHGkkWkWk.
..kACCkHGFFGHkk...
...kCCBkHGGGHkWk..
....kkCCkkkkkkBk..
......kkCBBBBBk...
........kkkkkk....'''}
MASK = {1: '''
.....kkkkk
...kkAAAAB
..kAABBBBB
.kABBAABBA
kABBBBBBBB
kkkkkkBBBB
kkWyyykk4B
kkyyy!yk4B
kkyyy!yk4B
.kkyyykk4B''', 2: '''
.....kkkkkk
...kkAAAAAB
.kkABBBBBBB
kABBBAABBAA
kBAABBBBBBB
kkkkkBBBBBB
kkkkkkk4BBB
kWyy!kk4BBB
.kyy!yk44BB
.kkyykk4BBB''', 3: '''
......kkkkkk
...kkkAAAAAB
.kkAABBBBBBB
kABBBAABBAAB
kBAABBBBBBBB
kkkkkBAABBBB
kkkkkkk4BBBB
kWyy!ykk4BBB
.kyy!yykk4BB
.kkyyykk44BB
.kACkkk4BBBB'''}
LIPS = {1: '''
.kACkk4BkB
..kkC44BBB
....k44BBB
....kkk4kk
......kk4B
........kk''', 2: '''
.kAACC4BkBB
..kkC44BBBB
....k44BBBB
....kk44kkk
.....kkk44B
.......kkkk''', 3: '''
..kAC44BkBBB
..kkC44BBBBB
....k44BBBBB
....kk44kkkk
.....kkk444B
.......kkkkk'''}
CRY = {1: '''
.kACkk4BkB
..kkC44BBB
....k44BBB
....k4kkkk
....k4kHGG
.....k4HGF
......kkkk''', 2: '''
.kAACC4BkBB
..kkC44BBBB
....k44BBBB
....k4kkkkk
....k4kWHHH
....k4kHGGG
.....k4kHGF
......kk4kk
........kkk''', 3: '''
..kAC44BkBBB
..kkC44BBBBB
....k44BBBBB
....k4kkkkkk
....k4kWkHHH
....k4kkHGGG
....k44kHGFF
.....k44kkkk
......kkk44B
.........kkk'''}
HEAD, MAW, FACE, YAWN = ({n: a[n] + b[n] for n in a} for a, b in ((SKULL, SHUT), (SKULL, GAPE), (MASK, LIPS), (MASK, CRY)))
def go(a, b, k): return [mix(p, r, k) for p, r in zip(a, b)] if isinstance(a, list) else mix(a, b, k)
def stage(q):
    "arm first, then the hand, a small swing past the end"
    o = q.open; over = .07 * math.sin(math.pi * clamp((q.t - 43) / 9)) if 43 <= q.t <= 52 else 0; return ease(o, 0, .75), ease(o, .2, 1) + over + .02 * math.sin(q.t * .5) * o
# side: per level the arm shut and open (shoulder, elbow, wrist), feathers: (how many, the first shut: root angle length, the last shut, first and last angle open, length first and last open, width shut and open)
WING = {
 1: dict(shut=[(-1, -13), (-6, -14), (-4, -15)], open=[(-1, -13), (-6, -18), (-5, -22)], far=[(2, -13), (0, -19), (3, -22)], wide=1.5, hand=(3, (-3, -13, 172, 9), (-3, -10, 190, 7), (88, 168), (10, 8), 2.6, 3.2), arm=(2, (-1, -13, 178, 6), (-1, -10, 196, 5), (178, 200), (6, 5), 3, 3.4), mid=(3, (1, -13, 190, 5), (0, -10, 205, 4), (130, 210), (5, 5), 3.4, 3.4), top=(2, (1, -13, 200, 3), (1, -11, 210, 3), (170, 190), (3, 3), 3, 3)),
 2: dict(shut=[(5, -21), (-3, -19), (5, -18)], open=[(-4, -20), (-13, -28), (-10, -40)], far=[(1, -21), (0, -32), (5, -42)], wide=2.1, hand=(6, (0, -20, 212, 29), (2, -12, 219, 17), (98, 172), (24, 21), 3, 3.8), arm=(4, (3, -20, 211, 17), (5, -11, 220, 10), (176, 212), (15, 11), 3.6, 4.4), mid=(5, (6, -20, 210, 9), (8, -11, 220, 6), (120, 212), (8, 7), 3.6, 4), top=(3, (8, -20, 214, 5), (9, -13, 222, 4), (150, 190), (6, 5), 3.4, 3.4)),
 3: dict(shut=[(6, -20), (-5, -17), (6, -17)], open=[(-4, -17), (-15, -26), (-11, -40)], far=[(2, -18), (0, -30), (6, -42)], wide=2.6, hand=(7, (0, -20, 187, 24), (0, -14, 193, 12), (100, 176), (24, 21), 3.6, 5), arm=(6, (3, -20, 188, 17), (3, -11, 192, 8), (176, 214), (20, 14), 3.6, 5), mid=(6, (9, -19, 189, 11), (8, -10, 194, 7), (118, 212), (11, 9), 3.6, 4.4), top=(4, (12, -18, 196, 6), (11, -12, 205, 5), (150, 190), (7, 6), 3.6, 4))}
def wing(px, q, near, tips):
    w = WING[q.lv]; arm, hand = stage(q); up = q.b * (1 - q.open); off = (0, 0) if near else (4, -2); swing = 0 if near else -42; W = w['wide']
    S, E, K = [(x + off[0] * (1 - arm), y + off[1] * (1 - arm) - up) for x, y in go(w['shut'], w['open' if near else 'far'], arm)]; F = []; bone = mass([(*S, W), (*E, W * .85), (*K, W * .6)])
    for kind in ('hand', 'arm', 'mid', 'top'):
        n, a, b, fan, long, thin, wide = w[kind]
        for i in range(n):
            k = i / (n - 1); f = round(k * 3) / 3 if n > 3 else k; x, y, d, l = mix(a, b, f); d += (k - f) * 6 - (0 if near else 7); r = mix(K, E, {'hand': .12 * k, 'arm': .15 + .8 * k, 'mid': k * .95}[kind]) if kind != 'top' else mix(mix(K, E, .55), S, k)
            r = mix((x + off[0], y + off[1] - up), r, hand); d = mix(d, mix(*fan, k) + swing, hand); l = mix(l, mix(*long, k), hand); F.append((kind, r, d, l, mix(thin, wide, hand), i))
            if kind == 'hand': tips.append((*tip(r, d, l), near, i))
    if not near: n = w['hand'][0]; F[:n] = F[:n][::-1]
    for j, (kind, r, d, l, wd, i) in enumerate(F):
        if kind == 'mid' and F[j - 1][0] == 'arm' and arm > .15: ring(px, bone if near else dim(bone))
        p = quill(q, r, d, l, wd, mix(.45, .7, hand), kind, i); ring(px, p if near or i == 0 and kind == 'hand' else dim(p), ink='C')
def quill(q, r, d, l, w, blunt, kind, i, end=0):
    """one feather of a wing with the light in its shaft; at level 2 every other long one still sits in its pale sheath"""
    lit = (q.glow * 1.5 - .3) * (.7 if q.lv == 2 else 1) if q.glow > .16 and kind == 'hand' and (q.lv > 1 or i == 0) else None; p = blade(r, d, l, w, 1.2 if q.lv > 1 else .4, lit=lit, blunt=blunt, end=end)
    if q.lv == 2 and kind == 'hand' and i % 2 or q.lv == 1 and kind == 'hand':
        s = blade(r, d, l * .62, 1.9 if q.lv == 2 else 2, 1.2 * .8 if q.lv > 1 else .3, tone='SST', blunt=.95); far = l * .5; p = {k: c for k, c in p.items() if math.hypot(k[0] - r[0], k[1] - r[1]) > far or k in s}; p.update({k: c for k, c in s.items() if lit is None or p.get(k) not in ('F', 'G', 'H')})
    return p
def flames(px, q, tips, high):
    for x, y, near, i in tips:
        if q.glow > .6: candle(px, x, y + 1, high * ease(q.glow, .6, 1) * (1 if near else .8), q.t, i)
def fan(px, root, angles, ln, w, sway=0.):
    """feathers that lie over each other as one, the middle one last"""
    mid = sum(angles) / len(angles)
    for d in sorted(angles, key=lambda d: -abs(d - mid)): ring(px, blade(root, d + sway, ln - abs(d - mid) * .07, w, 0, blunt=.4, end=.2), ink='C')
def streamer(px, P, deg, ln): ring(px, tube(P, '22')); ring(px, blade(P[-1][:2], deg, ln, 3, .6, blunt=.3), ink='C')
def plumes(o):
    """small feathers on a mass where it is dark: short strokes that lie back, the sheen passes over them too"""
    for (x, y), c in list(o.items()):
        k = (x + y // 3 * 3) % 6
        if c == 'C' and (y % 3 == 0 and k in (1, 2) or y % 3 == 1 and k == 0) and all(e in o for e in ((x + 1, y), (x - 1, y), (x, y + 2))): o[x, y] = '2'
    return o
def fluff(P, step=3.8, long=5, lean=40, seed=0):
    """a mass in down: tufts all round its edge, they lie back and down, small ticks of light on it"""
    m = mass(P); cx, cy = (sum(p[i] for p in m) / len(m) for i in (0, 1)); rim = sorted((p for p in m if any((p[0] + a, p[1] + b) not in m for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))), key=lambda p: math.atan2(p[1] - cy, p[0] - cx)); o = set(m); last = None
    for x, y in rim:
        if last and math.hypot(x - last[0], y - last[1]) < step: continue
        last = x, y; d = math.degrees(math.atan2(cy - y, x - cx)); d += lean * math.sin(rad(d - 250)) * -1; o |= set(blade((x - math.cos(rad(d)) * 2, y + math.sin(rad(d)) * 2), d, long + noise(x, seed) * 1.4, 3.2, blunt=.3))
    o = {k: m.get(k, 'C') for k in o}
    for (x, y), c in list(o.items()):
        l = -(x - cx) * .5 - (y - cy) * .87; o[x, y] = 'A' if (x, y - 1) not in o and l > 0 else 'B' if l > -1.5 else 'C'
        if (y + seed) % 3 == 0 and (x + (y // 3) * 2) % 5 in (0, 1) and (x, y - 1) in o and (x, y + 2) in o: o[x, y] = 'A' if l > 0 else 'B' if l < -1.5 else 'C'
    return o
def bald(x, y, r=2): return {(x + i, y + j): 'M' if j == 1 - r or j == 0 and i < 0 else 'N' for i in range(-r, r + 1) for j in range(-r + 1, r) if abs(i) + abs(j) <= r}
def soften(o):
    """a head's rim is C and its mouth line D, black in the dark coats, shades in the white ones; ink stays round eyes and jaws"""
    at = lambda x, y: 'D' if all(e in o for e in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))) else 'C'
    return {(x, y): at(x, y) if c == 'k' and not any(o.get((x + a, y + b)) in ('W', 'y', 's', '!', 'H') for a in (-1, 0, 1) for b in (-1, 0, 1)) else c for (x, y), c in o.items()}
def seen(rows, q, mouth, eye='Wy!'):
    """the head as it is this frame: jaws, lids"""
    r = (mouth if q.glow > .55 and (q.lv > 1 or q.t % 10 < 7) else rows)[q.lv]
    if not q.blink: return r.replace('!', 'k')
    L = r.split('\n'); at = [i for i, l in enumerate(L) if any(c in l for c in eye[1:])]; return '\n'.join(l if i not in at else ''.join(('k' if i == at[-1] else 'C') if c in eye else c for c in l) for i, l in enumerate(L))
SIDE = {
 1: dict(head=(1, -23), trunk=[(-7, -8, 4.6), (-1, -9, 5)], neck=[(0, -11, 4.4), (5, -13, 4)], thigh=[(-8, -7, 3.6), (-8, -4, 2.6)], shank=[(-8, -4, 2.2), (-8, -2, 2)], hpaw=-11, fore=[(1, -7, 3), (1, -4, 2.2), (1, -2, 2)], fpaw=-1, hind2=[(-4, -6, 3), (-4, -2, 1.8)], hpaw2=-6, fore2=[(5, -7, 2.6), (6, -2, 1.8)], fpaw2=4,
         tail=[(-10, -9, 2.4), (-13, -9, 1.6)], fan=((-9, -9), 9, (148, 166, 184, 202)), long=(), ruff=(), ears2=((140, 6, 5, 2, 3),), ears=((120, 5, 7, 2, 3), (196, 6, 2, 6, 3), (132, 6, 5, 2, 3), (156, 8, 3, 3, 3.4)), skull=2),
 2: dict(head=(5, -35), trunk=[(-7, -17, 3.2), (-1, -17.5, 3.4), (6, -17, 4.8)], neck=[(5, -20, 3.4), (7, -24, 2.8), (9, -27, 2.8)], thigh=[(-8, -15, 3.4), (-5, -10, 2.4)], shank=[(-5, -10, 2), (-9, -6, 1.5), (-8, -2, 1.4)], hpaw=-10, fore=[(5, -16, 3), (6, -9, 1.7), (5, -2, 1.5)], fpaw=3, hind2=[(-4, -14, 3), (-1, -9, 1.9), (-4, -6, 1.4), (-3, -2, 1.3)], hpaw2=-5, fore2=[(7, -15, 2.4), (11, -8, 1.6), (11, -2, 1.4)], fpaw2=9,
         tail=[(-9, -16, 2.4), (-13, -13, 1.6), (-17, -12, 1.2)], fan=((-12, -13), 13, (142, 155, 168, 181)), long=(), ruff=((238, 7, 3, 13, 3.6), (226, 7, 1, 11, 3.6), (212, 7, 0, 8, 3.6)), ears2=((158, 10, 5, 2, 3.6),), ears=((188, 7, 1, 6, 3.4), (168, 11, 3, 3, 3.8)), skull=0),
 3: dict(head=(8, -26), trunk=[(-9, -12, 4), (-3, -13, 4), (4, -13, 5.2)], neck=[(5, -14, 4.8), (10, -16, 4.4), (13, -18, 4)], thigh=[(-9, -10, 4.6), (-6, -6, 3)], shank=[(-7, -6, 2.6), (-11, -4, 1.9), (-10, -2, 1.8)], hpaw=-12, fore=[(5, -12, 4), (4, -6, 2.5), (5, -2, 1.9)], fpaw=3, hind2=[(-4, -12, 3.4), (-3, -6, 2), (-4, -2, 1.6)], hpaw2=-5, fore2=[(8, -11, 3), (13, -6, 2), (12, -2, 1.7)], fpaw2=10,
         tail=[(-9, -11, 3.6), (-13, -8, 2.6), (-16, -6, 1.8)], fan=((-12, -7), 12, (146, 158, 170, 182, 194)), long=((-9, -10, 160), (-3, -2, 180)), ruff=((262, 9, 7, 12, 4.4), (244, 11, 5, 12, 4.4), (226, 13, 3, 11, 4.4), (208, 14, 1, 9, 4.4), (190, 14, 1, 7, 4.4)), ears2=((164, 11, 6, 2, 4), (150, 9, 6, 2, 3.4)), ears=((190, 9, 2, 7, 4), (177, 12, 2, 5, 4.2), (165, 13, 4, 3, 4.6)), skull=0)}
def side(px, q):
    v = types.SimpleNamespace(**SIDE[q.lv]); b, h = q.b, q.h; s = wave(q.t, 1); u = q.open; tips = []; X, Y = v.head[0], v.head[1] - h; lift = lambda P, n: [(x, y - n, r) for x, y, r in P]; twitch = 14 * bump(q.t, 8, 10, 12, 18); young = q.lv == 1
    wing(px, q, False, tips); [ring(px, dim(blade((X + x + 2, Y + y - 1), d - u * 22, l, w, 1))) for d, l, x, y, w in v.ears2]
    ring(px, dim(mass(v.hind2)), dim(G(PAW, v.hpaw2, -3))); ring(px, dim(mass(v.fore2)), dim(G(PAW, v.fpaw2, -3)))
    for a, z, d in v.long: streamer(px, [(-16, -7, .6), (-19, a, .5), (-21, z - s, .5)], d + 8 * s, 5)
    fan(px, v.fan[0], [d + (d - 170) * .5 * u for d in v.fan[2]], v.fan[1] + 2 * u, 4, 4 * s)
    ring(px, mass(v.tail))
    if young: ring(px, fluff([*lift(v.trunk, b), *lift(v.neck, b)])); ring(px, fluff(v.thigh, 3, 2.4, seed=1), G(PAW, v.hpaw, -3)); ring(px, mass(v.fore), G(PAW, v.fpaw, -3)); px.update(bald(-9, -10 - b))
    else:
        ring(px, plumes(mass(lift(v.trunk, b)))); ring(px, plumes(mass(lift(v.neck, (b + h) / 2))))
        ring(px, (fluff(v.thigh, 3, 3) if q.lv == 2 else mass(v.thigh)), mass(v.shank), G(PAW, v.hpaw, -3)); ring(px, plumes(mass(lift(v.fore[:1], b) + v.fore[1:])), G(PAW, v.fpaw, -3))
    wing(px, q, True, tips)
    if q.lv == 2: ring(px, fluff([(6, -19 - b, 3), (8, -23 - h, 2.4)], 3, 3.4, seed=2))
    for d, l, x, y, w in v.ruff: ring(px, blade((X + x, Y + y), d - u * 34, l + 2 * u, w, 1, blunt=.45, end=.25), ink='C')
    ring(px, soften(G(seen(HEAD, q, MAW), X, Y)))
    for d, l, x, y, w in v.ears: ring(px, blade((X + x, Y + y), d - u * 32 - twitch * (d < 175), l, w, 1), ink='C')
    return tips
# from the front: k is 0 at the first feather, 1 at the last; arm shut, arm open (shoulder, elbow, wrist); feathers: how many, shut (root, first and last angle, length), open (first and last angle, length first and last), width shut and open
FRONT = {
 1: dict(head=-24, arm=([(6, -11), (8, -10), (8, -11)], [(6, -12), (10, -14), (12, -18)]), wide=1.4, hand=(4, (9, -12), (-20, -70), 6, (88, 8), (9, 7), 2.6, 3.4), sec=(2, (8, -11), (-50, -80), 5, (-50, -80), (6, 5), 3, 3.4), mid=(2, (8, -12), (-30, -80), 4, (0, -70), (5, 4), 3.2, 3.2), haunch=(6, -4, 3), hpaw=4, chest=[(-.5, -8, 8)], fore=(3, 2.2), fpaw=0, ruff=(), ears=((-34, 8, 6, 9, 3.8), (-2, 9, 6, 6, 4)), tail=()),
 2: dict(head=-34, arm=([(4, -20), (8, -17), (8, -21)], [(4, -21), (12, -30), (21, -36)]), wide=2, hand=(6, (9, -20), (-60, -84), 18, (66, -44), (23, 20), 3, 4), sec=(4, (9, -20), (-58, -92), 12, (-54, -88), (15, 12), 3.4, 4.2), mid=(4, (8, -20), (-50, -90), 8, (30, -84), (8, 7), 3.4, 4), haunch=(6, -8, 3), hpaw=5, chest=[(-.5, -19, 4.6), (-.5, -14, 4)], fore=(3.5, 1.6), fpaw=1, ruff=((9, 14, 80), (5, 8, 42)), ears=((-34, 11, 7, 9, 4.2), (-9, 13, 7, 6, 4.6)), tail=(4, 18, 32, 46)),
 3: dict(head=-29, arm=([(7, -19), (12, -15), (11, -20)], [(6, -20), (15, -30), (25, -35)]), wide=2.8, hand=(7, (11, -18), (-48, -84), 17, (62, -48), (20.4, 18), 3.8, 5), sec=(5, (11, -18), (-50, -94), 11, (-56, -90), (17, 14), 3.8, 5), mid=(5, (10, -19), (-40, -100), 6, (40, -88), (9, 9), 3.8, 4.4), haunch=(8, -7, 3.8), hpaw=8, chest=[(-.5, -15, 7.5), (-.5, -10, 6)], fore=(4.5, 2.2), fpaw=2, ruff=((11, 18, 84), (6, 10, 50)), ears=((-42, 12, 8, 10, 4.4), (-22, 14, 8, 8, 4.6), (-3, 13, 8, 5, 4.6)), tail=(-8, 5, 18, 31, 44, 57))}
def front(px, q):
    v = types.SimpleNamespace(**FRONT[q.lv]); b, h = q.b, q.h; s = wave(q.t, 1); u = q.open; tips = []; Y = v.head - h; arm, hand = stage(q); F0 = -10 if q.lv == 3 else -14
    if q.lv == 3: [streamer(px, [(17, F0, .6), (*tip((18, F0), d + 6 * s, 7), .5)], d + 10 * s, 4) for d in (12, 62)]
    if v.tail: fan(px, (11, F0 + 2), v.tail, 15 if q.lv == 3 else 14, 4, 4 * s)
    if v.tail: ring(px, mass([(5, F0 + 2, 3), (12, F0 + 4, 2.2), (17, F0, 1.5)]))
    X = lambda m, x: m * x - (m < 0); hx, hy, hr = v.haunch; back = lambda: [ring(px, mass([(X(m, hx), hy, hr)]), G(PAWF, v.hpaw if m > 0 else -v.hpaw - 6, -3)) for m in (-1, 1)]; hand < .3 and back()
    for m in (-1, 1):
        at = lambda x, y: (m * x - (m < 0), y - b * (1 - u)); turn = lambda d: d if m > 0 else 180 - d; S, E, K = go(*v.arm, arm); F = []; bone = mass([(*at(*p), v.wide * n) for p, n in ((S, 1.1), (E, .9), (K, .6))])
        for kind in ('hand', 'sec', 'mid'):
            n, root, shut, ls, wide, long, thin, broad = getattr(v, kind)
            for i in range(n): k = i / (n - 1); r = {'hand': (K[0] + (1 - k) * v.wide, K[1] + k), 'sec': mix(K, S, .1 + .7 * k), 'mid': mix(K, S, k)}[kind]; F.append((kind, at(*mix(root, r, hand)), turn(mix(mix(*shut, round(k * q.lv) / q.lv), mix(*wide, k), hand)), mix(ls, mix(*long, k), hand), mix(thin, broad, hand), i))
        if m > 0 and hand < .3: F = [f for kind in ('hand', 'sec', 'mid') for f in F[::-1] if f[0] == kind]   # the light comes from the left: on his left wing the outer ones lie on top
        for j, (kind, r, d, l, w, i) in enumerate(F):
            if kind == 'mid' and F[j - 1][0] == 'sec': ring(px, bone)
            ring(px, quill(q, r, d, l, w, mix(.6, .7, hand), 'arm' if kind == 'sec' else kind, i, (kind != 'mid') * .22 * (1 - hand)), ink='C')
            if kind == 'hand': tips.append((*tip(r, d, l), True, i))
    hand < .3 or back()
    C = [(x, y - b, r) for x, y, r in v.chest]; ring(px, fluff(C) if q.lv == 1 else plumes(mass(C, at=(.15, 0))))
    if q.lv == 2: ring(px, mass([(-.5, -20 - b, 3.4), (-.5, -27 - h, 3)])); 
    top = v.chest[0][1] + 3; x, r = v.fore
    for m in (-1, 1): ring(px, mass([(X(m, x), top - b, r * 1.5), (X(m, x + .5), top / 2, r * 1.1), (X(m, x), -2, r)]), G(PAWF, v.fpaw if m > 0 else -v.fpaw - 6, -3))
    if q.lv == 2: ring(px, fluff([(-.5, -20 - b, 3.6)], 3, 3.4, seed=2))
    for n, l, a in v.ruff:
        for i in sorted(range(n), key=lambda i: -abs(i - (n - 1) / 2)): k = i / (n - 1) * 2 - 1; ring(px, blade((-.5 + k * 5, Y + 9), -90 + k * a + 14 * u, l * (.6 + .4 * abs(k)) + 2 * u, 4.4, 0, blunt=.45, end=.25), ink='C')
    twitch = 16 * bump(q.t, 8, 10, 12, 18)
    for m in (-1, 1):
        for d, l, ex, ey, w in v.ears: d = d + 46 * u + (twitch if m > 0 else 0); ring(px, blade((m * ex - .5, Y + ey), d if m > 0 else 180 - d, l + 3 * u, w, 1, blunt=.5, end=.2), ink='C')
    ring(px, soften(face(seen(FACE, q, YAWN), 0, Y))); return tips
def body(px, q): tips = (side if q.side else front)(px, q); edge(px); sheen(px, q); flames(px, q, tips if q.lv == 3 else tips[-3:-2] if q.lv == 1 else [], 7 if q.lv == 3 else 5)
def over(put, q):
    """what flies off him as the wings are out: 1 a lock of down, 2 husks of the young quills, 3 a feather that burns up before it lies"""
    a = q.t - 47
    if not 0 <= a < 44: return
    if q.lv == 3:
        x, y = (-19, -46) if q.side else (38, -34); ln = 10 * (1 - ease(a, 16, 36)); w = math.sin(a * .24); d = 200 + 26 * w; o = {}
        if a > 38: return
        if ln > 2: ring(o, blade((0, 0), d, ln, 3.4, 1, tone='ABC')); edge(o)
        a > 9 and candle(o, *tip((0, 0), d, ln), 7 * ease(a, 9, 16) * (1 - ease(a, 33, 40)), q.t, 3); put(o, x + 5 * w, 3, -y - a * .95)
    if q.lv == 2:
        for i, (x, y) in enumerate(((-16, -44), (4, -50), (-20, -36)) if q.side else ((-30, -40), (33, -36), (26, -46))):
            g = a - 1 - i * 3; f = max(0, -y + .6 * g - .07 * g * g)
            if 0 <= g < 34: put({(0, 0): 'S', (1, 0): 'S', (2, 0): 'T', (0, 1): 'T'} if (g // 4 + i) % 2 or f == 0 else {(0, 0): 'S', (0, 1): 'S', (0, 2): 'T', (1, 0): 'T'}, x + (i - 1) * .35 * min(g, 30), 2 + i, f)
    if q.lv == 1 and a < 30:
        w = math.sin(a * .3); put({(0, 0): 'A', (1, 0): 'A', (-1, 1): 'B', (0, 1): 'B', (1, 1): 'C', (2, -1): 'B'}, (-12 if q.side else 12) + 3 * w, 2, 16 + 8 * snap(a, 0, 8) - a * .7)
