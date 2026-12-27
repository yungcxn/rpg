"""cat: 1 Night Cat, the panther that flies: head low, shoulder blades high, two wing blades crossed over the hips; a zip of plates down the back, the light runs through it from nape to tail end
helpers other dragons may use: vol (a tube lit in four tones), leaf (a flat plate or ear), wing (joints to a wing), far (a part turned from the light)"""
from night import *
COAT = 'black'
TONES = dict(black=dict(R='k'), violet=dict(R='k'), white=dict(R='b'), pink=dict(R='i'))      # R a ring on a lit plane

def lit(P, b=.12, d=-.6, edge=1., n=14, raw=False):
    """rows (x, y, radius) -> px in A B C D: A one px along the edge that faces the light, b: how far round B reaches, d: where D starts"""
    C = P if raw else crv(P, n); o = {}
    for x in range(math.floor(min(c[0] - c[2] for c in C)), math.ceil(max(c[0] + c[2] for c in C)) + 1):
        for y in range(math.floor(min(c[1] - c[2] for c in C)), math.ceil(max(c[1] + c[2] for c in C)) + 1):
            m, a, e, r = min((math.hypot(x - a, y - e) / max(r, .3), a, e, max(r, .3)) for a, e, r in C)
            if m <= 1: v = (-(x - a) * .55 - (y - e) * .83) / r; o[x, y] = 'B' if v > b else 'C' if v > d else 'D'
    for x, y in list(o):
        if o[x, y] == 'B' and edge and (x, y - 1) not in o and (x + 1, y - 1) not in o or o[x, y] == 'B' and edge and (x - 1, y) not in o and (x - 1, y - 1) not in o: o[x, y] = 'A'
    return o
FAR = dict(A='B', B='C', C='D', M='N', X='Y')
def far(o): return {k: FAR.get(c, c) for k, c in o.items()}
def aside(o): return {k: 'B' if c == 'A' else c for k, c in o.items()}      # the half of a front view a little from the light
def leaf(a, b, wide, bend=0., tone='ABC', at=.35):
    """a pointed plate from a to b, widest at `at` of its way, bent sideways by bend px; lit on its upper edge"""
    (x, y), (u, v) = a, b; d = math.hypot(u - x, v - y) or 1; nx, ny = -(v - y) / d, (u - x) / d; mid = (x + (u - x) * at + nx * bend, y + (v - y) * at + ny * bend)
    o = {}; P = crv([(x, y, wide * .55), (*mid, wide), (u, v, .3)], 12)
    for i, j in ((i, j) for i in range(math.floor(min(x, u) - wide - abs(bend)) - 1, math.ceil(max(x, u) + wide + abs(bend)) + 2) for j in range(math.floor(min(y, v) - wide - abs(bend)) - 1, math.ceil(max(y, v) + wide + abs(bend)) + 2)):
        m, p, q, r = min((math.hypot(i - p, j - q) / max(r, .5), p, q, max(r, .5)) for p, q, r in P)
        if m <= 1: o[i, j] = tone[1] if (-(i - p) * .5 - (j - q) * .85) / r > -.1 else tone[2]
    for i, j in list(o):
        if (i, j - 1) not in o and o[i, j] == tone[1]: o[i, j] = tone[0]
    return o
def line(a, b, c):
    n = max(1, round(max(abs(b[0] - a[0]), abs(b[1] - a[1])))); return {(round(a[0] + (b[0] - a[0]) * i / n), round(a[1] + (b[1] - a[1]) * i / n)): c for i in range(n + 1)}
def turn(f, o, k):
    """a bone (dx, dy) from folded f to open o, by angle and length, the short way round"""
    a, b = math.atan2(f[1], f[0]), math.atan2(o[1], o[0]); d = (b - a + math.pi) % (2 * math.pi) - math.pi; r = mix(math.hypot(*f), math.hypot(*o), k); return r * math.cos(a + d * k), r * math.sin(a + d * k)
def spread(t, late=0., over=.07):
    """how far a joint is open, elbow late 0, wrist .3, fingers 1: each a little after the one before, a small overshoot, and home in the other order"""
    return snap(t, 34 + 4 * late, 41 + 5 * late) - ease(t, 70 - 5 * late, 83 - 4 * late) + over * bump(t, 40 + 4 * late, 43 + 4 * late, 44 + 4 * late, 53)
def wing(px, S, fold, open_, t, root=None, arm=1.8, sag=.2, tone=lambda o: o, bars='MN', claw=2, ribs='B'):
    """fold and open_: (elbow from the shoulder, wrist from the elbow, [finger ends from the wrist ..]); root: where the skin ends at the body when folded, when open"""
    ke, kw, kf = spread(t), spread(t, .4), spread(t, 1.); add = lambda p, d: (p[0] + d[0], p[1] + d[1])
    E = add(S, turn(fold[0], open_[0], ke)); R = add(E, turn(fold[1], open_[1], kw)); T = [add(R, turn(f, o, kf)) for f, o in zip(fold[2], open_[2])]; root = mix(root[0], root[1], kf); ends = T + [root]
    s = mix(.06, sag, clamp(kf)) + .08 * bump(t, 34, 40, 42, 50); out = [S, E, R, T[0]]
    for a, b in zip(ends, ends[1:]):
        m = mix(a, b, .5); m = mix(m, R, s); out += [p[:2] for p in crv([a, m, b], 5)[1:]]
    if kf < .12:
        o = poly(out + [S], 'C'); up = lambda p, n: all((p[0], p[1] - i) in o for i in range(1, n + 1))
        lay(px, tone({**{p: 'A' if not up(p, 1) else 'B' if not up(p, 3) else c for p, c in o.items()}, **{k: v for k, v in lit([(*S, arm * 1.2), (*R, arm)], -.1).items()}})); return E, R, T
    skin = poly(out + [S], 'N'); ang = lambda p: math.atan2(p[1] - R[1], p[0] - R[0]); A = [ang(p) for p in ends]
    for p in skin:
        a = ang(p)
        for u, v in zip(A, A[1:]):
            d = (v - u + math.pi) % (2 * math.pi) - math.pi; f = ((a - u + math.pi) % (2 * math.pi) - math.pi) / (d or 1)
            if 0 <= f <= 1: skin[p] = bars[0] if f < .36 and math.hypot(p[0] - R[0], p[1] - R[1]) > .3 * mix(math.hypot(T[0][0] - R[0], T[0][1] - R[1]), 0, .2) else bars[1]; break
    [skin.update(line(R, p, ribs)) for p in T[1:]]
    skin = tone(skin); skin.update({p: 'B' for r in T[1:] for p in line(R, r, 'B') if p in skin}); lay(px, skin); lay(px, tone(lit([(*R, arm * .8), (*mix(R, T[0], .5), .9), (*T[0], .4)], -.6)), ink=None); lay(px, tone(lit([(*S, arm * 1.25), (*E, arm), (*R, arm * .9)], -.1)), ink='k')
    if claw: a = add(R, (claw * .4, -claw)); lay(px, line(R, a, 'W' if ke > .3 else 'A'))
    return E, R, T
def calm(px, own, to=None):
    """a lone px of the letters own takes the letter most of its neighbours have, or to"""
    for (x, y), c in list(px.items()):
        if c in own and y < -1:
            n = [px.get((x + i, y + j), '') for i in (-1, 0, 1) for j in (-1, 0, 1) if i or j]
            if c not in n and '' not in n: k = [e for e in n if e in own]; px[x, y] = to or (max(sorted(k), key=k.count) if k else c)
GOLD = {'1': 's', '2': 'k', '3': 'W'}
def art(rows, dx=0, dy=0, see=GOLD, shut=False):
    """a drawn part -> px. an eye: 1 iris, 2 slit, 3 glint, their colours in see; shut: the lid is down"""
    rows = rows.strip('\n').split('\n'); low = max((j for j, r in enumerate(rows) if set(r) & set('123')), default=0)
    return {(dx + i, dy + j): (('B', 'k')[j == low] if shut else see[c]) if c in '123' else c for j, r in enumerate(rows) for i, c in enumerate(r) if c not in '. '}
def both(rows, dx, dy, shut=False, see=GOLD, dark=dict(A='B', B='B', C='D')):
    """a head from the front: its left half drawn, the right one turned a little from the light, the glint on the same side in both eyes"""
    L = art(rows, 0, 0, see, shut); R = rows.strip('\n').split('\n'); n = len(R[0]); o = {}
    for (x, y), c in L.items(): o[dx - n + x, dy + y] = c; o[dx + n - 1 - x, dy + y] = c if y < 2 and c == 'B' else dark.get(c, c)
    for y, r in enumerate(R):
        x = r.find('3')
        if x >= 0 and not shut: m = x + len(r[x:]) - len(r[x:].lstrip('123')) - 1; o[dx + n - 1 - x, dy + y] = see['1']; o[dx + n - 1 - m, dy + y] = see['3']
    return o

HEAD = {3: '''
.....AAAAA........
..AAABBBBBAAA.....
.ABBBBBBBBBBBAA...
ABAAAABBBBBBBBBAA.
BBBBkkkkABBBBBBBBA
BBBBk311kkBBBBBkBB
CBBCk11211kBBBBBBC
CCBCCkk111kCBBBCCC
.CCCCCkkkCCCCCCCk.
.ABCCCkkkkkkkkkk..
..CBBBBBBBBCCCC...
....DDCCCCCDDD....''', 2: '''
....AAAA........
..AABBBBAAA.....
.ABBBBBBBBBAA...
ABAAABBBBBBBBA..
BBBkkkkABBBBBBA.
BBCk311kkBBBBkBB
CBCk11211kBBBBBC
.CBCkk11kCBBBCCC
.CCCCkkkkkkkkkk.
..ABBBBBBBCCCC..
....DDCCCCDDD...''', 1: '''
...AAAAA......
..ABBBBBAA....
.ABBBBBBBBAA..
ABAAABBBBBBBA.
BBBkkkABBBBBBA
BBk311kABBBBkB
CBk1121kBBBBBC
CBk1121kCBBCCC
.CCk11kCkkkkk.
..ABkkBBBCCC..
....DDCCCDD...'''}
FACE = {3: '''
.....AAAAAA
..AAABBBBBB
.ABBBBBBBBC
ABBBBBBBBBB
AAABBBBBBBC
kkkAABBBBBB
k311kABBBBB
k11211kBBBB
Ckk111kCABB
.BCCkkCCABB
.CCCCCCCABB
..ABCCCABBB
...BBCCBBkB
.....CCBBBB
......CCkkk
......kkBBB
.......DDDD''', 2: '''
....AAAAA
.AAABBBBB
ABBBBBBBC
ABBBBBBBB
AAABBBBBC
kkkABBBBB
k31kkABBB
k1121kBBB
Ck111kCBB
.BCkkCABB
.CCCCCABB
..ABCCBkB
....CCBBB
.....Ckkk
.....kBBB
......DDD''', 1: '''
...AAAAA
.AABBBBB
ABBBBBBB
ABBBBBBC
AAABBBBB
kkkABBBB
k311kABB
k1121kBB
k1121kBB
Ck111kBB
.CCkkCBB
..ACCBkB
...BCCkk
....kkBB
.....DDD'''}
# the same heads with the mouth open: the light sits deep in the throat
cut = lambda rows, n, more: '\n'.join(rows.strip('\n').split('\n')[:n]) + more
OPEN = {3: cut(HEAD[3], 7, '''
CCBCCkk111kCBBBCCk
.CCCCCkkkkkCCCCCk.
.ABCCkFGHkkkWkWk..
..CBBCkFGHHkkkkk..
...CBBCkkGHHkkW...
...DCBBCCkkkkkBk..
....DCCBBBBBBBB...
......DDCCCCCC....'''), 2: cut(HEAD[2], 7, '''
.CBCkk11kCCCCCk.
.CCCCkkkkkWkWk..
..ABCkFGHkkkk...
..CBCCkkGHHkW...
...DCBBCkkkkBk..
.....DCCBBBBB...
.......DDDDD....'''), 1: cut(HEAD[1], 7, '''
CBk1121kCCCCk.
.CCk11kkGGkW..
..ABkkkHFGk...
...CBBCkkkBk..
.....DCBBBB...''')}
OPENF = {3: cut(FACE[3], 13, '''
....CCBBBBB
....CCkkkkk
....CkWkkkk
.....kWkkkk
.....kkkkHH
.....BkkHGG
.....CBkHGF
......BkkHG
......CBkkk
.......BBBB
.......DDCC'''), 2: cut(FACE[2], 12, '''
....CBBBB
....Ckkkk
....kWkkk
....kWkkH
....BkkHG
.....BkGF
.....CBkH
......BBB
......DDD'''), 1: cut(FACE[1], 12, '''
...CBkkk
...BkkHH
...BkkHG
...CBkkH
....CBkk
.....DCB''')}
PAW = '''
.AAAB.
ABBBBB
BkBBkB'''
PAWF = '''
.AAB.
ABBBC
BkBkB'''
def leg(px, P, paw, at, b=.12, tone=lambda o: o): lay(px, tone({**lit(P, b), **art(paw, *at)}))
def twitch(t, at, n=7): return bump(t % 96, at, at + 2, at + 3, at + n)
def ear(px, q, x, y, rest, up, at, tone=lambda o: o, side=1, stir=12, k=None):
    """a head plate from its root: (degrees, long, wide) at rest and with his wings open; 0 points back (left), 90 up; at: the frame it twitches"""
    d, long, wide = mix(rest, up, clamp(spread(q.t, .4)) if k is None else k); r = math.radians(d + stir * twitch(q.t, at)); lay(px, tone(leaf((x, y), (x - side * long * math.cos(r), y - long * math.sin(r)), wide, -.6 * side, at=.45)))
def flipped(v): return tuple(flipped(e) for e in v) if isinstance(v[0], (tuple, list)) else (-v[0], v[1])
def wings(px, S, fold, open_, t, root, m=1, **k):
    """wing() for either side of a front view: m -1 is the left one"""
    if m < 0: S, fold, open_, root = (-S[0], S[1]), (flipped(fold[0]), flipped(fold[1]), [flipped(f) for f in fold[2]]), (flipped(open_[0]), flipped(open_[1]), [flipped(f) for f in open_[2]]), flipped(root)
    return wing(px, S, fold, open_, t, root, **k)

def talk(q): return 44 <= q.t < (68 if q.lv > 1 else 54)
def way(C):
    w = [0]; [w.append(w[-1] + math.hypot(q[0] - p[0], q[1] - p[1])) for p, q in zip(C, C[1:])]; return w
def zipper(px, C, n, high, q, start, stop, side=1, lean=1.4):
    """a row of n small plates along the curve C (x, y, radius) on its upper side; from frame start to stop the light runs along it: they stand up and blue shows under them"""
    W = way(C); at = lambda f: min(range(len(C)), key=lambda i: abs(W[i] - f * W[-1])); top = {}
    for k in range(n * 3 + 1):
        f = k / (n * 3); i = at(f); x, y, r = C[i]; a, b = C[max(0, i - 2)], C[min(len(C) - 1, i + 2)]; d = math.hypot(b[0] - a[0], b[1] - a[1]) or 1; tx, ty = (b[0] - a[0]) / d, (b[1] - a[1]) / d; nx, ny = ty * side, -tx * side
        s = start + (stop - start) * f; up = bump(q.t, s, s + 4, 66 + 10 * f, 72 + 10 * f); p = lambda u, v=0: (round(x + nx * (r + u) + tx * v), round(y + ny * (r + u) + ty * v))
        if up > .3: top[p(-.4)] = 'F' if up > .8 and (k + q.t // 2) % 4 else 'G'; top[p(-1.4)] = 'G' if up > .7 else 'H'
        if k % 3 == 1: lay(px, {**line(p(-.5), p(high * (.7 + .9 * up), lean * (1 + up)), 'B'), p(high * (.7 + .9 * up), lean * (1 + up)): 'A'})
    px.update(top)
PAIR = ("""
.....
A.B..
ABAB.""", """
A..B.
AB.AB
.AHAB""", """
A...B
AB.GB
.BGFA
.HFGH""", """
A.H..B
AB.G.B
.AGFAB
.BFWGH
..HGH.""")
def spine(px, C, n, q, start, stop):
    """level 3, wings up: n pairs of plates from nape to tail root part one after another, a blue flame in the slot between the two of a pair, dark between the pairs"""
    W = way(C)
    for k in range(n):
        f = (k + .5) / n; i = min(range(len(C)), key=lambda i: abs(W[i] - f * W[-1])); s = start + (stop - start) * k / (n - 1); up = bump(q.t, s, s + 5, 67 + 1.4 * k, 74 + 1.4 * k); r = PAIR[min(3, int(up * 3.99))].strip('\n').split('\n')
        lay(px, art('\n'.join(r), round(C[i][0]) - 2, round(C[i][1]) - len(r) + 2))
ROSE = {3: ((1, 0), (2, 0), (0, 1), (3, 1), (0, 2), (2, 3), (1, 3)), 2: ((1, 0), (0, 1), (2, 1), (1, 2), (0, 2)), 1: ((0, 0), (1, 0), (1, 1))}
def rosettes(o, at, q, back=0):
    """rings in a part o: dark on its lit plane, navy on its black; the sheen that wanders from head to tail twice a loop lights them"""
    s = 16 - (q.t % 48) / 48 * 44
    for x, y in at:
        for a, b in ROSE[q.lv]:
            p = x + a, y + b - back
            if o.get(p) in ('B', 'A'): o[p] = 'R'
            elif o.get(p) in ('C', 'D'): o[p] = 'A' if abs(p[0] - s) < 5 else 'X'
    return o
TONGUE = ("""
...H..
..HG..
.HGG.H
.HGFGH
HGFFGH
HGFFG.""", """
.H....
.HH...
..GH.H
.HGGHH
HGFGGH
.GFFGH""", """
H..H..
...HH.
.H.GH.
HGHGG.
HGGFGH
.GFFGH""", """
....H.
..H...
.HG...
.HGG.H
HGFGGH
HGFFGH""")
def licks(px, q, x, y, a, b, small=0):
    """a blue flame stands on a point between the frames a and b"""
    if a <= q.t < b: r = TONGUE[(q.t - a) // 2 % 4].strip('\n').split('\n')[2 if q.t - a < 2 or b - q.t <= 3 else small:]; grid(px, '\n'.join(r), round(x) - 3, round(y) - len(r) + 1)

def back(px, q, x, low, high):
    """the zip seen from the front: pairs of plates up the back, each parts over its own slot of light, the nearest one first"""
    n = (low - high) // 4 + 1
    for k in range(n - 1, -1, -1):
        y = low - 4 * k; s = 41 + 10 * k / n; up = bump(q.t, s, s + 5, 66 + 2 * k, 73 + 2 * k); w = round(up * 1.6); o = {}
        for m in (-1, 1):
            a = m * (w + 1); c = 'AB' if m < 0 else 'BC'; o.update({(x + a, y): c[0], (x + a + m, y): c[1], (x + a + m, y - 1): c[0], (x + a, y - 1): c[1], (x + a + m * (1 + w), y - 2): c[0]})
        for i in range(-w, w + 1): o[x + i, y] = 'H' if i or up < .5 else 'G'; o[x + i, y - 1] = 'H' if abs(i) > 1 or up < .5 else 'G' if i else 'F'
        if up > .8: o.update({(x + i, y - 2): 'G' if i else 'F' for i in (-1, 0, 1)})
        lay(px, o)
def hiccup(px, q, x, y, dx, up=.5):
    """level 1: more smoke than fire: one small blue flame hops out of him and goes out as two sparks"""
    a = q.t - 46
    if 0 <= a < 9: grid(px, ("H.\nHG", ".H..\nHGH.\nHFGH\n.HH.", "..H..\n.HG.H\nHGFGH\nHGFGH\n.HHH.", ".H..H\n.HH..\nHG.GH\n.HGH.")[a // 2 if a < 8 else 3], x + round(a * dx), y - round(a * up))
    elif 9 <= a < 17: X, Y = x + round(9 * dx), y - round(9 * up) - (a - 9) // 2; c = 'G' if a < 13 else 'H'; px.update({(X, Y): c, (X, Y - 1): 'H', (X + 3, Y - 2): c, (X + 3, Y - 3): 'H'})

def side3(px, q):
    b, h, t = q.b, q.h, q.t; o = spread(t, .3); sw = wave(t, 2); b += round(2 * o); h += round(7 * o); 
    T = crv([(-12, -19, 3.4), (-16, -13, 2.5), (-18, -7, 2), (-21, -4 - sw * .3, 1.6), (-23, -6 - sw, 1.3)], 12); x, y, _ = T[-1]
    lay(px, far(leaf((x, y + 1), (x + 3, y - 8 - sw), 1.8, .8))); lay(px, lit(T, raw=True, b=-.1)); lay(px, leaf((x, y + 1), (x - 2, y - 8 - sw), 2, -1)); zipper(px, T[4:-14], 4, 1.4, q, 48, 55, -1); licks(px, q, x + 1, y - 7, 54, 70)
    W2 = lambda: wing(px, (6, -26 - b), ((-7, 0), (5, -3), [(-25, 12), (-23, 14), (-18, 14)]), ((4, -11), (8, -12), [(13, -16), (-3, -20), (-15, -10), (-19, 5)]), t + 4 * ease(t, 64, 71), ((-9, -16), (-2, -20)), 1.7, tone=far)
    if o > .12: W2()
    leg(px, [(5, -17 - b, 3.6), (7, -10, 2), (4, -6, 1.5), (5, -2, 1.3)], PAW, (4, -2), tone=far)
    leg(px, [(-8, -16 - b, 4), (-4, -10, 2.2), (-9, -6, 1.5), (-7, -2, 1.3)], PAW, (-8, -2), tone=far)
    lay(px, rosettes(lit([(-10, -18 - b, 5), (-4, -18 - b, 4), (3, -18.5 - b, 5.6), (4, -18.5 - b, 5.4)], .3), [(-6, -17), (-1, -18)], q, b))
    leg(px, [(-11, -17 - b, 5.2), (-8, -10, 2.8), (-14, -6, 1.7), (-13, -2, 1.4)], PAW, (-14, -2), -.2); rosettes(px, [(-14, -19), (-11, -14)], q, b)
    if o > .15: lay(px, leaf((-13, -20 - b), (-13 - 9 * o, -20 - b - 2 * o), 1.7, -.5))
    lay(px, lit([(3, -21 - b, 6), (8, -18 - (b + h) / 2, 4.9), (12, -14 - h, 4.4)], .3))
    if o <= .12: W2()
    leg(px, [(1, -23 - b, 4), (6, -14 - b, 3), (11, -8, 2.1), (12, -3, 1.6)], PAW, (11, -2), .1); rosettes(px, [(2, -20)], q, b)
    wing(px, (0, -24 - b), ((-6, 3), (5, -4), [(-22, -7), (-20, -3), (-17, 0), (-12, 3)]), ((-8, -10), (0, -15), [(-28, -10), (-37, 1), (-33, 12), (-22, 20)]), t, ((-9, -19), (-1, -24)))
    if o > .12: spine(px, crv([(9, -20 - h), (5, -24 - (b + h) / 2), (0, -26 - b), (-5, -22 - b), (-10, -22 - b), (-14, -19 - b)], 8), 5, q, 41, 53)
    if q.glow > .4: lay(px, {k: 'F' if c in 'AB' and q.glow > .8 else 'G' if c in 'AB' else 'H' for k, c in lit([(8, -12 - (b + h) / 2, 1.2), (11, -8 - h, 1.7), (14, -7 - h, 1.2)], .1).items()}, ink=None)
    else: zipper(px, crv([(9, -20 - h, 0), (6, -23 - (b + h) / 2, 0), (3, -26 - b, 0), (0, -27 - b, 0)], 6), 4, 1.4, q, 40, 45, -1)
    x, y = 8, -20 - h
    ear(px, q, x + 5, y + 1, (30, 6, 1.6), (66, 8, 1.8), 60, far); ear(px, q, x + 3, y + 2, (22, 9, 1.8), (52, 12, 2.1), 10, far)
    lay(px, art((OPEN if talk(q) else HEAD)[3], x, y, shut=q.blink))
    ear(px, q, x + 2, y + 9, (-14, 7, 1.7), (-4, 8, 1.9), 50); ear(px, q, x + 5, y + 1, (24, 6, 1.5), (50, 8, 1.7), 28); ear(px, q, x + 1, y + 4, (8, 10, 2.1), (32, 12, 2.3), 4)
def side2(px, q):
    b, h, t = q.b, q.h, q.t; o = spread(t, .3); sw = wave(t, 2); b += round(o); h += round(o)
    T = crv([(-9, -20, 2.8), (-13, -16, 2), (-15, -9, 1.6), (-18 - sw * .4, -6, 1.3), (-20 - sw, -9, 1)], 12); x, y, _ = T[-1]
    lay(px, far(leaf((x, y + 1), (x + 4, y - 4), 1.4, .6))); lay(px, lit(T, raw=True, b=.1)); lay(px, leaf((x, y + 1), (x - 1 - sw, y - 6), 1.6, -.6))
    W2 = lambda: wing(px, (4, -25 - b), ((-6, 2), (5, -3), [(-22, 9), (-20, 11), (-16, 11)]), ((3, -8), (6, -9), [(8, -12), (-4, -14), (-12, -6), (-14, 5)]), t, ((-8, -18), (-3, -20)), 1.4, tone=far)
    if o > .12: W2()
    leg(px, [(7, -19 - b, 3), (10, -11, 1.8), (9, -3, 1.4)], PAW, (8, -2), tone=far)
    leg(px, [(-4, -17 - b, 3.6), (0, -10, 2), (-4, -6, 1.4), (-3, -2, 1.3)], PAW, (-4, -2), tone=far)
    lay(px, lit([(-7, -20 - b, 4), (-1, -20 - b, 3.6), (4, -20 - b, 4.7), (5, -20 - b, 4.6)], .3))
    leg(px, [(-8, -18 - b, 4.4), (-6, -12, 2.4), (-11, -7, 1.6), (-9, -2, 1.4)], PAW, (-10, -2), -.45); rosettes(px, [(-9, -17), (-3, -18)], q, b)
    if o <= .12: W2()
    lay(px, lit([(4, -20 - b, 4.4), (8, -21 - b, 3.8), (10, -25 - h, 3.4)], -.1))
    leg(px, [(3, -19 - b, 4), (4, -12, 2.4), (2, -7, 1.7), (3, -2, 1.5)], PAW, (2, -2), -.4); rosettes(px, [(3, -17)], q, b)
    wing(px, (1, -23 - b), ((-5, 3), (5, -4), [(-25, 6), (-22, 8), (-17, 9)]), ((-6, -7), (0, -11), [(-20, -7), (-26, 3), (-20, 13)]), t, ((-8, -18), (-6, -19)), 1.5)
    zipper(px, crv([(6, -29 - h, 0), (4, -25 - (b + h) / 2, 0), (1, -23 - b, 0), (-2, -23 - b, 0)], 6), 4, 1.2, q, 42, 47, -1)
    x, y = 5, -32 - h
    ear(px, q, x + 4, y + 2, (26, 8, 1.7), (56, 10, 1.9), 10, far)
    lay(px, art((OPEN if talk(q) else HEAD)[2], x, y, shut=q.blink))
    ear(px, q, x + 2, y + 8, (-24, 6, 1.5), (-10, 6, 1.6), 50); ear(px, q, x + 3, y + 3, (4, 9, 2), (32, 11, 2.1), 4)
def side1(px, q):
    b, h, t = q.b, q.h + (44 <= q.t < 47), q.t; o = spread(t, .3); sw = wave(t, 2)
    T = crv([(-7, -4, 2.6), (-10, -2, 1.8), (-13, -3 , 1.4), (-15, -6 - sw * .6, 1)], 12); x, y, _ = T[-1]
    lay(px, lit(T, raw=True, b=.1)); lay(px, leaf((x, y + 1), (x - 1 - sw, y - 6), 1.6, -.5))
    wing(px, (2, -11 - b), ((-3, 1), (3, -2), [(-8, -3), (-6, 0)]), ((-1, -4), (0, -5), [(-4, -8), (-10, -5), (-9, 1)]), t, ((-4, -8), (-2, -9)), 1.1, tone=far, claw=0)
    leg(px, [(4, -8, 2.4), (6, -4, 1.8), (6, -2, 1.6)], PAW, (5, -2), tone=far)
    lay(px, lit([(-5, -6, 5), (-1, -8 - b, 4.4), (2, -10 - b, 4)], .2))
    leg(px, [(-5, -5, 4.6), (-3, -3, 3), (-4, -2, 2)], PAW, (-5, -2), -.4); rosettes(px, [(-6, -7), (-3, -5), (-5, -4)], q)
    leg(px, [(1, -8 - b, 3), (1, -4, 2), (1, -2, 1.7)], PAW, (0, -2), -.1)
    wing(px, (-3, -10 - b), ((-3, 1), (2, -2), [(-8, 1), (-6, 4)]), ((-3, -4), (-2, -4), [(-9, -5), (-12, 1), (-8, 6)]), t, ((-6, -7), (-5, -9)), 1.3, claw=0)
    x, y = 0, -20 - h
    ear(px, q, x + 4, y + 2, (28, 7, 1.8), (52, 8, 1.9), 10, far)
    lay(px, art((OPEN if talk(q) else HEAD)[1], x, y, shut=q.blink)); ear(px, q, x + 2, y + 2, (-54, 9, 2), (-24, 9, 2.1), 4, lambda o: {k: 'B' if c == 'C' else c for k, c in o.items()}, stir=30); hiccup(px, q, x + 13, y + 8, .7)

def front3(px, q):
    b, h, t = q.b, q.h, q.t; o = spread(t, .3); sw = wave(t, 2); b += round(2 * o); h += round(2 * o); near = lambda o: o
    T = crv([(5, -16, 3.2), (12, -18, 2.4), (17, -22, 1.8), (18 + sw * .5, -27, 1.4), (17 + sw, -30, 1.1)], 12); x, y, _ = T[-1]
    lay(px, far(leaf((x, y + 1), (x + 6, y - 5), 2, .8))); lay(px, lit(T, raw=True, b=-.1)); lay(px, leaf((x, y + 1), (x - 4 + sw, y - 7), 2, -.8)); zipper(px, T[14:-6], 4, 1.4, q, 50, 56, 1); licks(px, q, x + 1, y - 6, 55, 70)
    W = lambda m: wings(px, (7, -25 - b), ((4, -1), (0, 2), [(15, 9), (14, 11), (11, 12), (6, 10)]), ((7, -9), (6, -11), [(27, -2), (24, 8), (16, 15), (7, 20)]), t, ((3, -15), (7, -16)), m, tone=aside if m > 0 else near)
    for m in (-1, 1): leg(px, [(m * 8, -14, 4.6), (m * 12, -8, 3), (m * 11, -5, 2)], PAWF, (m * 11 - 2, -6), .3, far)
    if o > .12: W(-1); W(1)
    lay(px, lit([(0, -24 - b, 6), (0, -18 - b, 8)], .35)); back(px, q, 0, -20 - h, -31 - b)
    if o <= .12: W(1); W(-1)
    for m in (1, -1): leg(px, [(m * 7, -25 - b, 4.4), (m * 10, -16 - b, 3.8), (m * 8, -9, 2.6), (m * 9, -3 - (m > 0), 2)], PAWF, (m * 9 - 2, -2 - (m > 0)), .1)
    lay(px, lit([(0, -18 - b, 6), (0, -12 - b, 5.4)], .5))
    y = -21 - h
    for m in (1, -1):
        T_ = near if m < 0 else aside; ear(px, q, m * 5, y + 2, (30, 6, 1.9), (68, 9, 2), 28 if m < 0 else 60, T_, -m); ear(px, q, m * 9, y + 5, (6, 8, 2.4), (36, 13, 2.6), 4 if m < 0 else 10, T_, -m); ear(px, q, m * 9, y + 10, (-24, 6, 1.9), (-8, 8, 2), 50 if m < 0 else 74, T_, -m)
    lay(px, both((OPENF if talk(q) else FACE)[3], 0, y, q.blink))
def front2(px, q):
    b, h, t = q.b, q.h, q.t; o = spread(t, .3); sw = wave(t, 2); b += round(o); h += round(o); near = lambda o: o
    T = crv([(4, -16, 2.4), (10, -14, 2), (15, -9, 1.6), (18 + sw * .5, -11, 1.3), (18 + sw, -15, 1)], 12); x, y, _ = T[-1]
    lay(px, far(leaf((x, y + 1), (x + 4, y - 4), 1.5, .6))); lay(px, lit(T, raw=True, b=.1)); lay(px, leaf((x, y + 1), (x - 3 + sw, y - 6), 1.6, -.6))
    W = lambda m: wings(px, (5, -23 - b), ((4, 0), (0, 2), [(11, 15), (9, 16), (5, 14)]), ((5, -7), (4, -8), [(21, -3), (20, 7), (11, 14)]), t, ((3, -14), (4, -14)), m, arm=1.5, tone=aside if m > 0 else near)
    for m in (-1, 1): leg(px, [(m * 4, -16, 3.4), (m * 8, -10, 2), (m * 7, -5, 1.5)], PAWF, (m * 7 - 2, -5), .3, far)
    W(1); W(-1)
    lay(px, lit([(0, -21 - b, 5), (0, -15 - b, 4.2)], .35))
    for m in (1, -1): leg(px, [(m * 4, -21 - b, 2.8), (m * 6.6, -13, 2.1), (m * 4.6, -7, 1.7), (m * 5.5, -2, 1.6)], PAWF, (round(m * 5.5) - 2, -2), -.05)
    rosettes(px, [(-6, -20), (4, -21)], q, b)
    lay(px, lit([(0, -17 - b, 2.6), (0, -20 - b, 3.6), (0, -24 - h, 3.6)], -.1))
    y = -34 - h
    for m in (1, -1): T_ = near if m < 0 else aside; ear(px, q, m * 7, y + 4, (10, 8, 2.1), (42, 11, 2.2), 4 if m < 0 else 10, T_, -m); ear(px, q, m * 7, y + 9, (-26, 5, 1.6), (-10, 6, 1.7), 50 if m < 0 else 74, T_, -m)
    lay(px, both((OPENF if talk(q) else FACE)[2], 0, y, q.blink))
def front1(px, q):
    b, h, t = q.b, q.h + (44 <= q.t < 47), q.t; o = spread(t, .3); sw = wave(t, 2)
    for m in (1, -1): wings(px, (4, -10 - b), ((4, -1), (1, 0), [(5, 4), (3, 5)]), ((3, -4), (2, -4), [(10, -3), (10, 4), (5, 7)]), t, ((3, -6), (3, -6)), m, arm=1.3, claw=0, tone=aside if m > 0 else lambda o: o)
    lay(px, lit([(0, -9 - b, 4.6), (0, -5, 6)], .3))
    for m in (1, -1): leg(px, [(m * 6, -5, 3), (m * 7, -2, 2)], PAWF, (m * 7 - 2, -2), .2, far)
    T = crv([(7, -3, 2), (12, -2, 1.6), (14, -5 - sw * .5, 1)], 12); x, y, _ = T[-1]; lay(px, lit(T, raw=True, b=.1)); lay(px, leaf((x, y + 1), (x + 1 + sw, y - 6), 1.6, .5))
    for m in (1, -1): leg(px, [(m * 2.6, -8, 2), (m * 2.6, -2, 1.7)], PAWF, (round(m * 2.9) - 2, -1), .1)
    y = -22 - h
    ear(px, q, 6, y + 4, (12, 9, 2.3), (44, 9, 2.4), 10, aside, -1); lay(px, both((OPENF if talk(q) else FACE)[1], 0, y, q.blink)); ear(px, q, -9, y + 3, (-66, 10, 2), (-34, 9, 2.1), 4, side=1, stir=30); hiccup(px, q, -2, y + 14, .2, -.4)
def body(px, q): globals()[('side' if q.side else 'front') + str(q.lv)](px, q); calm(px, 'AB', 'C')
