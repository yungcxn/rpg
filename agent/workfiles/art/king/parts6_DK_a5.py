# parts6_DK_a5.py: what DK_a5 and DK_a6 share: the smoke man of DK_a4 in cloth with long folds, his iron crowns, a train that is cloth and river, the drawn hand it ends in, light on the grass, small drawn clusters
from kingkit import *
from parts5_DK_l5 import smokehead, edged, hold, mask, again
from parts_a import seal, grow, inked, curve, lerp, N4
from parts2_a import own, along
TAU = 2 * math.pi
ease = lambda k: (lambda q: q * q * (3 - 2 * q))(min(1., max(0., k)))
def key(t, pts):                                      # a value out of keyed steps [(t, v)], eased between them, once in 24
    t %= N; pts = [*pts, (pts[0][0] + N, pts[0][1])]; t = t + N if t < pts[0][0] else t
    for (a, x), (b, y) in zip(pts, pts[1:]):
        if a <= t <= b: return lerp(x, y, ease((t - a) / (b - a)))
    return pts[0][1]
def noise(x, y=0): return (x * 73 + y * 151 + (x * y) % 7 * 31) % 97 / 97
def cloth(y0, y1, L, R, folds, hem=lambda u: 0, sw=lambda k: 0., up=0):   # rows y0..y1 between two edges, folds (u at the top, u at the hem, letter), hem(u) rows more or less, sw(k) px aside at k 0..1 down
    o = {}
    for y in range(y0, y1 + 5):
        k = (y - y0) / (y1 - y0); k_ = min(1., k); a, b = curve(L, min(y, y1)), curve(R, min(y, y1)); s = sw(k); w = round(b + s) - round(a + s)
        for x in range(round(a + s), round(b + s) + 1):
            u = (x - round(a + s) + .5) / (w + 1)
            if y <= y1 + hem(u): o[x, y + (up if k < .45 else 0)] = next(c for p, q, c in reversed(folds) if u >= lerp(p, q, k_))
    return o
def tongues(ends): return lambda u: next((lerp(lo, hi, max(0, math.sin(math.pi * (u - a) / (b - a))) ** .7) for a, b, lo, hi in ends if a <= u <= b), 0)
def swing(t, walk, amp, idle=.6, lag=1.1): return lambda k: (amp * math.sin(TAU * (t / 6 - .16 * lag * k)) if walk else idle * math.sin(TAU * (t / N - .2 * k))) * max(0., k - .25) ** 1.3
def cut(px): return {p: c for p, c in px.items() if -33 <= p[0] <= 32 and -45 <= p[1] <= 20}
def ribbon(path, wide, t, tone, n=90):                # cloth along a line on the ground: path(u) its middle, wide(u) half its breadth, tone(u, v) v -1..1 across (minus is the far side)
    o, best = {}, {}
    for i in range(n + 1):
        u = i / n; x, y = path(u); x1, y1 = path(max(0, u - .02)); x2, y2 = path(min(1, u + .02)); m = math.hypot(x2 - x1, y2 - y1) or 1; nx, ny = -(y2 - y1) / m, (x2 - x1) / m; w = wide(u)
        if ny < 0 or ny < .05 and nx < 0: nx, ny = -nx, -ny
        for j in range(-int(w * 3) - 1, int(w * 3) + 2):
            v = j / (w * 3 + 1); q = x + nx * v * w, y + ny * v * w * .72; p = round(q[0]), round(q[1]); d = math.hypot(q[0] - p[0], q[1] - p[1])
            if d < best.get(p, 9): best[p] = d; o[p] = tone(u, v)
    return o
def alive(t, spots, pics, move_):                     # drawn clusters: spots (x, y, birth, life, seed), pics young to old, move_(k, seed) -> dx, dy
    o = {}
    for x, y, b, life, z in spots:
        k = ((t - b) % N) / life
        if k < 1: dx, dy = move_(k, z); o.update(rows(round(x + dx), round(y + dy), pics[min(len(pics) - 1, int(k * len(pics)))].replace('|', ' ')))
    return o
WISP = ('.nnk.|nkkkk|kkkkp|.kkp.', '..nn.|.nkkk|nkkkp|.kkp.', '...nn|..nkk|.nkkp|.kpp.|.k...', '...n.|..nkp|..kp.|.kp..|.k...', '..nn|..kp|.kp.|.k..', '..n|.np|.k.')     # smoke that leaves a back, broad, then it bends and thins
SPARK = ('ei|ro', '.e|io|r.', 'i.|or|.w', 'r|w')         # a red spark with a tail that falls
EMBER = ('.s.|soo|ou.|.w.', 's..|oo.|.ro|..w', '..s|.oo|or.|w..', '.o|ou|r.', 'o.|.u')   # an ember that rises and turns
BAND = '''
kosuuouuuuuwuwwk
kukwkkirkkwkkuwk
kuuuuwuuwuwwwwwk
.kkkkkkkkkkkkkk.'''
def grown(fr, top=-9): return {p: 'k' for p in own(fr, {}, top)}
def river(pts, wide, t, turns, amp, tips, light=None, waves=0., draw=1., wake=(.15, 1.)):   # the train: cloth along 4 points with long folds, waves run down it; tips (v, length) the shreds it ends in; light: where the red runs (u, heat); draw: how much of it lies out
    P = [(pts[0][0] + (x - pts[0][0]) * draw, pts[0][1] + (y - pts[0][1]) * draw) for x, y in pts]
    ph = lambda u: TAU * (t / N * turns - u * 1.1)
    def path(u):
        x, y = along(P, min(u, 1.)); q = max(0, u - 1); x2, y2 = along(P, .94); x1, y1 = along(P, 1.); m = math.hypot(x1 - x2, y1 - y2) or 1; dx, dy = (x1 - x2) / m, (y1 - y2) / m; s = amp * min(1.2, u) * math.sin(ph(u))
        return x + dx * q * 20 - dy * s, y + dy * q * 20 + dx * s * .7 - (waves * max(0, math.sin(ph(u) + .8)) * min(1, u * 3) if waves else 0)
    def w(u): return wide(min(u, 1.)) * (1 + (.16 * math.sin(ph(u) + .8) if waves else 0))
    long_ = 1 + max(n for _, n in tips) / 20
    def tone(u, v):
        u *= long_
        if u > 1 and not any(abs(v - c) < .34 * (1 - (u - 1) * 20 / n) + .02 for c, n in tips if (u - 1) * 20 < n): return '.'
        crest = math.sin(ph(u) + .8) if waves else -.2; f = v + .12 * math.sin(ph(u) * 1 + 1)
        if light and 0 <= light[0] - u < .34:           # a streak: hot in front, thin and dark behind
            q = (light[0] - u) / .34
            if abs(f) < .34 * (1 - q) + .04: return ('i', 'r', 'u', 'w')[min(3, int(q * 3.2 + (1.05 - light[1]) * 2 + abs(f) * 2))]
        if v < -.72: return 'b' if crest > .1 or not waves and u < .25 else 'n'
        if v > .74: return 'p' if (u * 7 + .4) % 1 < .72 else 'k'
        if waves and crest > .55 and v < -.1: return 'n'
        if -.3 < f < -.12 and u > .1 or .28 < f < .42 and .12 < u < .8: return 'n'
        return 'k'
    o = {p: c for p, c in ribbon(lambda q: path(q * long_), lambda q: w(q * long_), t, tone).items() if c != '.'}
    return {**{p: 'k' for p in grow({p: 1 for p, c in o.items() if c != 'k'})}, **o}, path
def reddened(px, near, up=dict(b='r', y='i', n='w', p='r')):    # the edges that a red light touches: near(x, y) 0..1
    e = {p for p in px if any((p[0] + a, p[1] + b) not in px for a, b in N4)}; e2 = {p for p in px if p not in e and any((p[0] + a, p[1] + b) in e for a, b in N4)}
    return {p: up.get(c, c) if p in e2 | e and c in up and near(*p) > .5 else c for p, c in px.items()}
CLAW = {                                              # the hand a train ends in, drawn: wrist on the left, thumb above, three long fingers of 2 px with grass between them: open, half, clutching the ground
'open': """
....kk.........
....knk.....kk.
.....knk..kknnk
nnnn.knkkknnkk.
kkkknnkknnkk...
kkkkkkkkk......
kkkkkkkknnnnnk.
ppkkkkkkkkkkkkk
..ppkkkkk......
....pkkknnk....
......pkkknnk..
........pkkknk.
..........p.kk.""", 'half': """
....kkk........
....knnk.......
.....kknkkk....
nnnnkknkknnnk..
kkkknnkkkkkkkk.
kkkkkkkkk..pkk.
kkkkkkkknnn.kk.
ppkkkkkkkkkkpk.
..ppkkkkk..kkk.
....pkkknk..k..
......pkkkk....
.......p.kk....
.........k.....""", 'clutch': """
......kkk....
...kkknnnkk..
nnnnnnkkkknk.
kkkknkkknkknk
kkkkknkk.kkkk
ppkkkkkk..pkk
..ppkkkk..kk.
...pk.pkk.k..
...pk..pk....
....k...k...."""}
WRIST = {'open': 6, 'half': 6, 'clutch': 4}
def claw(x, y, pic, slope=0., flip=False, letters='knp'):   # its wrist at x, y; slope: rows down a px onwards; flip: it points left
    o = {}
    for (i, j), c in rows(0, -WRIST[pic], CLAW[pic]).items(): o[round(x) + (-i if flip else i), round(y) + j + round(i * slope)] = letters['knp'.index(c)]
    return o
