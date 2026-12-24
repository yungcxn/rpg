# wrap.py: The Wound Cloth, one long dusty red cloth, a turn more round him at each level: neck, mouth, brow and chest, the whole head
# the turns are drawn by hand for each side of his head (GRID, x -10..9; '_' shows what is under them, 'x' takes it away); the free ends are ribbons that hang from the nape
from him import *
GRID = {}
def grid(name, top, rows, x0=-10): GRID[name] = {(x + x0, top + y): c for y, r in enumerate(rows.split()) for x, c in enumerate(r) if c not in '._'}
grid('2down', -11, '''
...kkk________kkk...
..kurrkkkkkkkkrrwk..
..kurrrrrrrrrrrwwk..
..kwwrrrrrrrrwwrrk..
...kkwwwwwwwwrrrwk..
...kurrrrrrrrrrwwk..
....kwwwwwwwwwwkk...
.....kkkkkkkkkk.....''')
grid('2right', -12, '''
...kkk..............
..kurrkkk...........
..kurrrrrkkkkkk.....
..kwrrrrrrrrrrwk....
...kwwrrrrrrwwrrk...
...kukwwwwwwrrrwk...
...kurrrrrrrrrwwk...
....kwwwwwwwwwkk....
.....kkkkkkkkk......''')
grid('2up', -14, '''
...kk..........kk...
..kurkkkkkkkkkkrwk..
..kurrrrrrrrrrrrwk..
..kwwrrrrrrrrwwrrk..
..kurwwwwwwwwrrrwk..
..kwrrrrrrrrrrrwwk..
...kwwwrrrrrwwwwk...
....kkkwwwwwkkkk....
.......kkkkk........''')
# 3 is laid over 2: the turn over mouth and nose, close to the head
grid('3down', -13, '''
....ku________wk....
....kur__rr__rwk....
....kurrrrrrrrwk....
..kurkwwrrrrwwkrwk..
..kurrkkkkkkkkrwwk..
..kwwrrrrrrrrwwrrk..
...kkwwwwwwwwrrrwk..
...kurrrrrrrrrrwwk..
....kwwrrrrrrwwkk...
.....kkwurrrwkk.....
.......kwwwwk.......
........kkkk........''')
grid('3right', -15, '''
...kkk..............
...kurkkk...........
...kurrrrkk_________
...kwrrrrrrrrrrrk...
..kukwwrrrrrrrrwk...
..kurrkkwwwwwwwk....
..kwrrrrkkkkkkk.....''')
grid('3up', -16, '''
....kkk......kkk....
....kurrkkkkrrwk....
...kkwrrrrrrrrwkk...
..kurkwwwwwwwwkrwk..
..kurrkkkkkkkkrrwk..''')
# 4: a band round the brow, a lock falls over it, his hair stands out above it; a turn slants over the trunk
grid('4down', -22, '''
........k.kk........
.......kukwukkk.....
....k.kwuuuwwuwk....
...kukuuuwuwuwuk....
...kwuuwuwwwuwwwk...
...kwuwwwuwwuwwwk...
...kkwkrwkrrkwkkk...
...kurkrkrrrrkrwk...
...kwwrrrrrwwwwk....
....kkkkoooooouk....''')
grid('4right', -22, '''
.........k.kkk......
......kkkukwuuk.....
.....kwuuwwuwwwk....
....kuuwuwwuwuuwk...
....kuwwwuwwwuwwk...
....kwuwwuwwkwkkk...
...kwuwwwkwkrrkrk...
...kwwkwkurrrrwwk...
...kkwkurrrkwwok....''')
grid('4up', -22, '''
.........kkk........
.....k.kkuuuk.k.....
....kukuuwuwwkuk....
.....kwwwwuwwuuk....
....kuuwwwuwuuwuk...
....kwuwwuwwuwwwk...
...kkwkwkuwkwkwkk...
...kurrkrkrrkrrwk...
...kwrrrrrrrrrwwk...
...kkwwwwrrwwwwkk...''')
grid('4sdown', -8, '''
..kwwrrrrrrrrrrrwk..
...kkkkkkkurrrrwwk..
...kuuukkurrrrwwk...
...kuukurrrrwwkuk...
...kkurrrrwwkkwwk...
...kurrrwwkkwwwwk...
...krrwwkkwwwkkk....
....kkkkk...........''')
grid('4sright', -4, '''
.....kkurrwkkk......
.....kwkurrwwk......
.....kwwkurrwk......
......kwwkwwk.......''')
grid('4sup', -8, '''
...kurrwwwwwwwwwk...
...kwurrrkkkkkkk....
...kkwurrrrkk.......
.....kkwurrrrkk.....
.......kkwurrrrkk...
.........kkwwrrwk...
...........kkwwwk...
.............kkk....''')
# 5: drawn whole: one thick fold over the brow, one over mouth and nose, they meet at the back of his head; his hair stands out above as at 4; a heavy turn on the shoulders
grid('5down', -23, '''
........k.kk........
.......kukwukkk.....
....k.kwuuuwwuwk....
...kukuuuwuwuwuk....
...kuuuwuwwwuwwwk...
...kwuwwuuwwuwwwk...
...kwwkuwkwwkwwkk...
...kkkrkwkrrkwkwk...
...kurrrkrrrrkrwk...
...kwwwwwwwrrrwwk...
...kurowwoowworwk...
...kwroWkookWorwk...
...kkrwoooooowrkk...
..kkwrrwwoowwrrwkk..
.kurrkwrrrrrrwkrrwk.
.kurrrkkkkkkkkrrrwk.
.kwwrrrrrrrrrrrwwwk.
..kkwwwwrrrrwwwwkk..
...kukkkwwwwkkkwk...
...kuuuuuuuuuwwwk...
...kkkwwrrrwwwwkk...
....kwwwwwwwwwwk....
....kkkuukuuwkkk....''')
grid('5right', -23, '''
.........k.kkk......
......kkkukwuuk.....
.....kwuuwwuwwwk....
....kuuwuwwuwuuwk...
...kkuwwwuwwwuwwk...
...kwuuwwuuwwuwwk...
...kwuwwkwwkwkwkk...
...kwwkwkwkrkrrwk...
...kwkurkrrrrrwwk...
...kkurrrrwkwwok....
...kurrrwwkoWkok....
...kwrrwwkwoooook...
...kkwrrrkkwoowk....
..kurkwrrrrrrrrk....
..kurrkkwwwwwwwk....
..kurrrrkkkkkkkrk...
..kwrrrrrrrrrrrwk...
..kkwwwrrrrrrwwwk...
...kkkwwwwwwwkkk....
....kuuukkkkuuk.....
....kwwrrwwwwwk.....
....kwwwwwwwwkk.....''')
grid('5up', -23, '''
.........kkk........
.....k.kkuuuk.k.....
....kukuuwuwwkuk....
....kwwwwwuwwuuk....
...kuuuwwwuwuuwuk...
...kwwuuwuwwuwwwk...
...kwuwwwwwwwuwwk...
...kkwwkwwkwkwwkk...
...kurkrkurrkrrwk...
...kurrrrrrrrrwwk...
...kwwrrrrrrwwwwk...
....kkwwwwwwwwkk....
..kkurkkkkkkkkrwkk..
.kurrrrrrrrrrrrrwwk.
.kwwrrrrrrrrrrrwwwk.
..kkwwwrrrrrrwwwkk..
...kkkkwwwwwwkkkk...
...krrrkkkkkkrwwk...
...kkrrrrrrrrwwkk...
...kuuwrrwwwwwwwk...
...kwwwwwwwwwwkwk...
..kkkkwwwwwwkkkwwk..''')
RIP = {'i': 'r', 'p': 'w'}
HEAD = {}
for d_ in ('down', 'right', 'up'): f_ = frame('idle', d_, 0); HEAD[d_] = {q: c for q, c in f_.px.items() if f_.part[q] in ('hair', 'face') or c == 'k' and q[1] < -11 - (d_ != 'right')}
def turned(px, d): return {(-1 - x, y): c for (x, y), c in px.items()} if d == 'left' else px
def side(d): return 'right' if d == 'left' else d
@functools.lru_cache(maxsize=None)
def seat(act, dir, i):                               # which way his drawn head looks in this frame and how far it is from its place at rest; None: the tumble
    fr = frame(act, dir, i); best = (0,)
    for d in D4:
        t = turned(HEAD[side(d)], d)
        for ox in range(-7, 8):
            for oy in range(-6, 7):
                n = sum(fr.px.get((x + ox, y + oy)) == c for (x, y), c in t.items()) / len(t)
                if n > best[0]: best = (n, d, ox, oy)
    return best[1:] if best[0] > .9 else None
# a free end: where it hangs from, its angle at rest from joint to joint (0 to his right hand's side of the picture, 90 down), drawn over him or under him, its length
SEG = 1.7
END = {('3', 'down'): [((5, -7), (70, 66, 66, 60, 38, 12), 1, .9)], ('3', 'right'): [((-5, -10), (150, 124, 108, 100, 108, 124), 0)], ('3', 'up'): [((-3, -10), (150, 122, 108, 100, 112, 126), 1)],
       ('4', 'down'): [((5, -7), (70, 66, 66, 60, 38, 12), 1, .9)], ('4', 'right'): [((-5, -10), (150, 124, 108, 100, 108, 124), 0)], ('4', 'up'): [((-3, -10), (150, 122, 108, 100, 112, 126), 1)],
       ('5', 'down'): [((4, -7), (74, 68, 64, 58, 40, 12, -8), 0, .92), ((-2, -8), (118, 104, 92, 84, 80), 1, .85)], ('5', 'right'): [((-6, -10), (152, 132, 112, 100, 104, 122, 146), 0, 1.02), ((-5, -8), (104, 92, 84, 80, 84), 0, .85)], ('5', 'up'): [((2, -9), (48, 74, 88, 96, 84, 66), 1, .85), ((-2, -9), (142, 118, 100, 92, 104, 122), 1, 1.02)]}
def ribbon(P, w0=2.6, w1=1.2, near=None, dark=0, fold=0):    # a flat band along the points, 2 px and a little more at its root, 1 at its tip, wine on the shaded edge; in motion it twists once (fold: its shaded side out); dark: the second end shows its wine side; near(i): is this joint before him -> (behind, front)
    out = ({}, {}); n = len(P) - 1; L = n * 10
    for j in range(L + 1):
        i = min(n - 1, j // 10); u = j / 10 - i; a, b = P[i], P[i + 1]; x, y = lerp(a[0], b[0], u), lerp(a[1], b[1], u); d = math.hypot(b[0] - a[0], b[1] - a[1]) or 1; nx, ny = -(b[1] - a[1]) / d, (b[0] - a[0]) / d; k = j / L
        if nx + ny * .6 > 0: nx, ny = -nx, -ny           # +v is the lit edge
        twist = max(0, 1 - abs(k - .5) / .1) * fold; w = lerp(w0, w1, k) - twist * .6
        for q in range(-round(w * 2), round(w * 2) + 1):
            v = q / 4
            if abs(v) > w / 2: continue
            shade = twist > .3 or v < -w * .1; out[1 if near and near(i) else 0][round(x + nx * v), round(y + ny * v)] = ('r' if v > w * .22 and not twist else 'w') if dark else 'w' if shade else 'r'
    return out
# how the ends fly in a blow, he faces right: (frame, angle from 180 behind him over 270 above to 360 ahead, how far drawn out, 1: round him flat over the ground)
FLY = dict(l1=(((3, 156, 1.0, 0), (6, 244, 1.4, 0), (9, 236, 1.3, 0), (15, 150, 1, 0)), ((3, 120, 1, 0), (6, 176, 1.2, 0), (9, 170, 1.15, 0), (15, 118, 1, 0))),
    l2=(((2, 128, 1, 0), (5, 184, 1.3, 0), (8, 178, 1.2, 0), (15, 124, 1, 0)), ((2, 150, 1.05, 0), (5, 244, 1.5, 0), (8, 236, 1.4, 0), (15, 130, 1, 0))),
    l3=(((3, 190, 1.2, 0), (5, 258, 1.6, 0), (8, 268, 1.7, 0), (11, 226, 1.4, 0), (16, 150, 1.1, 0), (20, 128, 1, 0)), ((3, 150, 1.1, 0), (6, 186, 1.35, 0), (9, 178, 1.3, 0), (13, 150, 1.1, 0), (19, 122, 1, 0))),
    heavy=(((4, 150, 1.0, 0), (6, 200, 1.3, 0), (8, 264, 1.75, 0), (11, 272, 1.75, 0), (14, 228, 1.5, 0), (18, 160, 1.15, 0), (24, 128, 1, 0)), ((5, 130, 1, 0), (8, 176, 1.35, 0), (11, 190, 1.35, 0), (15, 168, 1.2, 0), (20, 134, 1.05, 0), (25, 122, 1, 0))),
    heavy2=(((4, 170, 1.1, .4), (7, 250, 1.2, 1), (10, 370, 1.4, 1), (13, 470, 1.4, 1), (17, 545, 1.2, .7), (23, 488, 1, 0)), ((5, 130, 1.1, .4), (9, 180, 1.2, 1), (12, 290, 1.4, 1), (15, 400, 1.4, 1), (19, 500, 1.1, .6), (24, 488, 1, 0))))
FLY['open'] = (((3, 20, 1.2, 1), (7, 150, 1.3, 1), (12, 262, 1.2, .5), (18, 128, 1, 0)), ((3, 200, 1.2, 1), (7, 330, 1.3, 1), (12, 452, 1.2, .5), (18, 480, 1, 0))); FLY['rise'] = FLY['l1']; FLY['run'] = FLY['l2']
# how they stream when he goes: each joint's angle, a wave runs through it on top
STREAM = dict(side=((212, 204, 188, 172, 164, 172, 190), (146, 158, 176, 192, 196, 184)), down=((62, 46, 24, 2, -18, -30, -16, 6), (104, 118, 142, 166, 188, 204, 190)), up=((128, 112, 98, 84, 92, 106), (60, 74, 86, 98, 88)))
def near_(a, to): return a + round((to - a) / 360) * 360
class End:                                           # a free end of the cloth: every joint does what the one before it did, a little later; it hangs as drawn, streams behind his way, is thrown by a blow (FLY)
    def __init__(s, n, k): s.n, s.k, s.a, s.w, s.l, s.path, s.t0, s.P, s.at, s.flat, s.long, s.go, s.wave, s.dir = n, k, None, [0.0] * n, 1.0, None, 0, [], None, 0.0, 1, 0, 0, ''
    def throw(s, path, t): s.path = ((0, s.a[0], s.l, s.flat), *path) if s.a else None; s.t0 = t
    def tick(s, h, at, rest, flip, floor):
        rest = [*rest, *[rest[-1]] * s.n][:s.n]; rest = [180 - a if flip else a for a in rest]
        if s.a is None: s.a = [float(a) for a in rest]; s.at = at; s.l = s.long
        t = h.t; s.dir = h.dir; g = .5 if math.hypot(at[0] - s.at[0], at[1] - s.at[1]) > 3 else 1; s.at = tuple(lerp(p, q, g) for p, q in zip(s.at, at)); go = s.go = min(1, math.hypot(h.vx, h.vy) / 3.2); ph = s.k * 2.1
        if s.path and t - s.t0 > s.path[-1][0] + s.n: s.path = None
        if s.path:                                   # thrown: the root goes the drawn way, the rest runs after it
            f = {'left': -1}.get(h.dir, 1); turn = {'down': 90, 'up': -90}.get(h.dir, 0); base = s.path[0][1]
            K = [s.path[0]] + [(k, (a if f > 0 else 180 - a) + turn, l, fl) for k, a, l, fl in s.path[1:]]; m = near_(K[1][1], base) - K[1][1]; K = [K[0]] + [(k, a + m, l, fl) for k, a, l, fl in K[1:]]; K[-1] = (K[-1][0], near_(rest[0], K[-2][1]), s.long, 0)     # whatever way he looks, it comes home to where it hangs
            def way(q):
                q = max(0, q)
                for u, v in zip(K, K[1:]):
                    if q <= v[0]: e = EASE['both']((q - u[0]) / max(1, v[0] - u[0])); return [lerp(a, b, e) for a, b in zip(u[1:], v[1:])]
                return K[-1][1:]
            for i in range(s.n): s.a[i] = lerp(s.a[i], way(t - s.t0 - i * .8)[0] + math.sin(t * .8 - i * 1.1 + ph) * 5 * i / s.n, .85); s.w[i] = 0
            _, s.l, s.flat = way(t - s.t0 - 1)
        else:
            m = near_(rest[0], s.a[0]) - rest[0]; still = 1 - go; gust = max(0, math.sin(t * .045 + ph * .25)) ** 5 * still * (0, 0, 0, .3, .35, .6)[h.level]; f = 1 if h.vx >= 0 else -1
            for i in range(s.n):
                k = (i + 1) / s.n; to = rest[i]
                if go > .1: q = STREAM['side' if abs(h.vx) >= abs(h.vy) else 'down' if h.vy > 0 else 'up'][s.k]; q = q[min(i, len(q) - 1)]; to = lerp(to, near_(q if f > 0 else 180 - q, to), min(1, go * 1.4))
                to += math.sin(t * .06 - i * .7 + ph) * 5 * k * still * (t > 14) - gust * 60 * k * (-1 if (rest[i] % 360) < 90 or (rest[i] % 360) > 270 else 1) * -1
                s.w[i] = (s.w[i] + (to + m - s.a[i]) * (.36 - .16 * k)) * .62; s.a[i] += s.w[i]
            s.l += (((.86 - .1 * (h.level > 4) if h.dir == 'down' else 1.1 if h.level < 5 else .84) if go > .1 else s.long) - s.l) * .2; s.flat += (0 - s.flat) * .3
        s.wave += ((go * 38 if not s.path else 26 * (1 - s.flat)) - s.wave) * .3; A = [a + math.sin(t * .62 - i * 1.05 + ph) * s.wave * min(1, .3 + i * .25) for i, a in enumerate(s.a)]
        x, y = s.at; s.P = [(x, y)]
        for i in range(s.n): r = math.radians(A[i]); x += math.cos(r) * SEG * s.l; y = min(floor, y + math.sin(r) * SEG * s.l); s.P.append((x, y))
        if s.flat > .02:                             # swept round: it lies in a coil about his hips, opening to its tip, each joint where the one before it was
            for i, (x, y) in enumerate(s.P):
                r = math.radians(s.a[max(0, i - 1)]); R = 8.5 + i * .72 * s.l; s.P[i] = lerp(x, math.cos(r) * R, s.flat), min(floor, lerp(y, s.at[1] + 4 + math.sin(r) * R * .44, s.flat))
    def draw(s, over):                               # never over his face: what is thrown above its own root goes behind him
        return ribbon(s.P, near=lambda i: math.sin(math.radians(s.a[i])) > 0 if s.flat > .3 else over and not (s.dir == 'down' and s.go > .2) and s.P[i + 1][1] > s.at[1] - .5, dark=s.k and s.dir != 'down', fold=min(1, abs(s.l - s.long) * 4 + s.go))
def ends(h, level, d, ox, oy):                       # every free end of this level, ticked once a frame -> behind, front
    M = h.mem; flip = d == 'left'; T = END.get((str(level), side(d)), ()) or [((-5, -9), (130, 120), 0)]; E = M.setdefault('ends', [End(4 if level < 3 else 8 - i if level > 4 else 6, i) for i in range(len(T))]); out = ({}, {})
    for e, (o, ang, over, *long) in zip(E, T):
        e.long = long[0] if long else 1
        if M.get('at') != h.t: e.tick(h, ((-1 - o[0] if flip else o[0]) + ox, o[1] + oy), ang, flip, -1.4 + h.lift)
        if level < 3 and e.l < 1.08: continue        # at 2 it is only a corner, tucked in until a blow pulls it out
        for a, b in zip(out, e.draw(over)): a.update(ink(b)) if b else 0
        if M.get('open'): e.throw(FLY['open'][e.k], h.t)
    M['open'] = 0
    M['at'] = h.t; return out
def skirt(name): return {q: c for q, c in GRID[name].items() if q[1] >= -2}
def dress(h, fr, level):
    q = wound_(h, fr, level)
    if h.c.sc.night:                                 # by night the upper lit edge of every fold stays dusty red, else the turns drown in one brown
        a = {**q.behind, **q.body, **q.front}; q.glow = {p: 'u' for p, c in a.items() if c == 'r' and a.get((p[0], p[1] - 1)) == 'k' and a.get((p[0] - 1, p[1])) == 'r'}
    return q
def wound_(h, fr, level):
    if fr.act == 'roll' and fr.i in (0, 8) and fr.dir in ('down', 'up'): fr = frame('walk', fr.dir, 2)     # he ducks into it and comes up out of it, whole
    if fr.roll or fr.act == 'roll' and fr.i == 0: return tumble(h, fr, level)
    at = seat(fr.act, fr.dir, fr.i); body = {q: RIP.get(c, c) if fr.part[q] == 'cloth' else c for q, c in fr.px.items()}
    if at is None: return Look(body)
    d, ox, oy = at; s = side(d); still = fr.act == 'idle'; M = h.mem
    def lay(name, dx=0, dy=0, lo=-99):
        for (x, y), c in turned(GRID[name], d).items():
            if y < lo or y >= -2 and not still and level > 4: continue
            if c == 'x': body.pop((x + ox + dx, y + oy + dy), None)
            else: body[x + ox + dx, y + oy + dy] = c
    if level > 2 and d != 'down':                    # his old cape lies in the shade of the new turns, only its lit edge stays red
        for (x, y), a in fr.part.items():
            if a == 'cloth' and body[x, y] == 'r' and fr.px.get((x - 1, y)) != 'k' and fr.px.get((x - 2, y)) != 'k': body[x, y] = 'w'
    if level > 3:                                    # the hair is drawn anew: what the cloth leaves free
        for (x, y) in turned(HEAD[s], d):
            if y < -17: body.pop((x + ox, y + oy), None)
    for n in range(2, level + 1):
        if (n == level or level != 5) and n != 4 or level == 4: lay(str(n) + s)
    if level == 4: lay('4s' + s)
    if fr.act not in ('idle', 'walk', 'run', 'hurt'):   # his arm comes out of the cloth: his brown sleeve, so that no end of cloth is taken for an arm, the hand on top
        hand = [q for q, a in fr.part.items() if a == 'hand' and (q[0] * h.f > 1 or d in ('down', 'up'))]
        if hand:
            hx, hy = sum(x for x, _ in hand) / len(hand), sum(y for _, y in hand) / len(hand); sx, sy = ({'right': 2, 'left': -3}.get(d, 4 if hx > 0 else -5) + ox, -6 + oy); arm = {}
            for j in range(13):
                u = j / 12; x, y = lerp(sx, hx, u), lerp(sy, hy, u)
                for a in (-1, 0, 1): arm[round(x), round(y) + a] = 'u' if a < 0 else 'w'
            q = ink({**arm, **{p: fr.px[p] for p in hand}}); body.update({p: c for p, c in q.items() if c != 'k' or p in body or p not in arm}) if d != 'up' else 0
    behind, front = ({q: c for q, c in part.items() if q[1] < 2 + h.lift} for part in ends(h, level, d, ox, oy))
    return Look(body, behind, front)
# the tumble: where his head is in the seven frames to the right (middle, the way of its crown), the turns go round it as they lie at rest
ROLL = {0: (1, -14, .1, -1), 1: (0, -13, .15, -1), 2: (4.5, -6, 1, -.2), 3: (0, -5.5, 0, 1), 4: (-4.5, -5, -1, .1), 5: (0, -9.5, 0, -1), 6: (0, -13, .15, -1), 7: (1.5, -14.5, .1, -1)}
def tumble(h, fr, level):
    body = {q: RIP.get(c, c) if fr.part[q] == 'cloth' else c for q, c in fr.px.items()}; f = -1 if fr.dir == 'left' else 1; M = h.mem
    if fr.dir in ('up', 'down'):                     # over his head toward us or away: the turns run over the ball, one after the other, the way he rolls
        q = [p for p, c in fr.px.items() if c in 'uw' and fr.part[p] != 'cloth']; cx, cy = sum(x for x, _ in q) / len(q), sum(y for _, y in q) / len(q); R = max(4, max(abs(x - cx) for x, y in q)); T = max(4, max(abs(y - cy) for x, y in q)); s = 1 if fr.dir == 'down' else -1
        for n in range((0, 0, 1, 1, 2, 2)[level]):
            ph = fr.i * .9 - .9 + n * 1.5; v = (ph / math.pi * 2 + 1) % 2 - 1; W = (1.2, 1.6, 1.5, 2.1)[level - 2]
            for x, y in q:
                u = (x - cx) / R; m = (y - cy) * s - v * T * 1.1 + (u * u - .4) * 2.4 * (1 if v < 0 else -1) + u * 1.2
                if abs(m) < W + .7: body[x, y] = 'k' if m * s > W else 'w' if m * s > W * .3 or u > .7 else 'r'
        at, way = (round(cx), round(cy) - (0 if s > 0 else -2)), 330 if s > 0 else 148
    else:
        X, Y, ux, uy = ROLL[fr.i]; X = X if f > 0 else -1 - X; ux *= f; g = math.hypot(ux, uy); ux, uy = ux / g, uy / g; fx, fy = -uy * f, ux * f; ring = {}
        for x in range(-13, 13):
            for y in range(-22, 1):
                p = (x - X) * ux + (y - Y) * uy; q = (x - X) * fx + (y - Y) * fy; c = body.get((x, y))
                if -8.6 < p < -4.4 - .06 * q * q * .5 and abs(q + .8) < 6.4 - .28 * (p + 6.5) ** 2 and y < 0: ring[x, y] = 'w' if p < -7.2 or q < -4.6 and p < -6 else 'u' if p > -5.4 and q < -2 and abs(q) > 3 else 'r'
                if c is None or c == 'k' or p < -5.6 or fr.part[x, y] == 'cloth': continue
                if level > 2 and p < (-3.9 if level < 5 else -5) + .12 * min(0, q + 1): body[x, y] = 'w' if p < -5 else 'r'
                elif level > 3 and (-1.4 < p < .9 + .16 * q * (level < 5) or level == 5 and p < .9 and q < -2): body[x, y] = 'w' if p < -.6 or q < -5 else 'r'
        ring = ink(ring); head = {p for p in body if (p[0] - X) * ux + (p[1] - Y) * uy > -4.8}; body.update({p: c for p, c in ring.items() if p not in head and p[1] < 1})
        at, way = (round(X - ux * 6 - fx * 3), min(-2, round(Y - uy * 6 - fy * 3))), 180 if f > 0 else 0
    if level < 3: return Look(body)
    E = M.setdefault('ends', [End(8 - i if level > 4 else 6, i) for i in range(1 + (level > 4))]); behind = {}
    for e in E:
        flat = fr.dir in ('up', 'down')
        if M.get('at') != h.t:
            e.path = None; w = near_(way + ((18 if e.k else -14) * f if not flat else -116 * e.k if fr.dir == 'up' else -120 * e.k), e.a[0] if e.a else way); e.a = e.a or [float(way)] * e.n; e.at = tuple(lerp(p, q, .6) for p, q in zip(e.at or at, at)); e.l += (((1.15 if fr.dir == 'up' else 1) - .4 * e.k if flat else 1.35) - e.l) * .4; e.flat *= .6
            for i in range(e.n): e.a[i] += (w + ((math.sin(h.t * .6 - i * .5 + e.k * 1.7) * 24 - i * 8) * (1 - 2 * e.k) if fr.dir == 'up' else (i * 24 - 12 + math.sin(h.t * .6 - i * .5 + e.k * 1.7) * 26) * (1 - 2 * e.k) if flat else math.sin(h.t * .85 - i * .95 + e.k * 2.4) * (16 + 9 * i)) - e.a[i]) * (.6 - .05 * i); e.w[i] = 0
            x, y = e.at; e.P = [(x, y)]
            for i in range(e.n): r = math.radians(e.a[i]); x += math.cos(r) * SEG * e.l; y = min(-.6, y + math.sin(r) * SEG * e.l); e.P.append((x, y))
        behind.update(ink(ribbon(e.P, dark=e.k, fold=1)[0]))
    M['at'] = h.t; return Look(body, behind) if fr.dir != 'up' else Look(body, front={q: c for q, c in behind.items() if q[1] < 2})
# what comes off it: a brown thread that rocks down and is gone, dust shaken out of the cloth where an end cracks, a swipe in the grass where the ends go round low
THREAD = ({(0, 0): 'u', (1, 0): 'u', (2, 1): 'w', (3, 1): 'w'}, {(0, 1): 'w', (1, 0): 'u', (2, 0): 'u', (3, 1): 'w'})
def thread(c, x, y, up, vx, k):
    q = dict(x=x, up=up, vx=vx, lie=0, t=0)
    def d(sc, t):
        if q['lie'] or q['t'] > 15: return
        q['t'] += 1
        if q['up'] > 0: q['vx'] *= .88; q['x'] += q['vx'] + math.sin(q['t'] * .32 + k * 2) * .5; q['up'] -= .7 + .4 * abs(math.cos(q['t'] * .32 + k * 2))
        else: q['lie'] = 1; return
        sc.put(Cell(THREAD[(q['t'] // 5 + k) % 2]), q['x'], y, lift=max(0, q['up']), shadow=False, z=4)
    c.each.append(d)
FLAKE = ({(0, 0): 'u', (1, 0): 'u', (2, 0): 'w', (0, 1): 'u', (1, 1): 'w'}, {(0, 0): 'e', (0, 1): 'u', (1, 1): 'w'}, {(0, 0): 'u', (1, 0): 'w', (1, 1): 'w', (0, 1): 'u'})
def flakes(c, x, y, up, n):                          # old dust, shaken out in crumbs: out fast, hanging, down
    t0 = c.t
    def d(sc, t):
        k = t - t0
        if k > 11: return
        for i in range(n - 1):
            a = i * 2.4 + .7; r = 9 * (1 - .78 ** k); sc.put(Cell(FLAKE[2 if k > 7 else i % 2]), x + math.cos(a) * r, y, lift=max(0, up + math.sin(a) * r * .7 - .06 * k * k), shadow=False, z=4)
    c.each.append(d)
def crack(c, h, k, level):                           # the end is out as far as it goes: its tip cracks
    e = h.mem.get('ends', [])
    if k < len(e) and e[k].P: x, y = e[k].P[-1]; up = max(2, -y); flakes(c, h.x + x, h.y, up, 3); thread(c, h.x + x, h.y + 1, up, .6 * h.f, k)
def swipe(c, h, level, at=2.4):                      # one stroke of a broom, not a ring: pointed, broad in the middle, torn
    x, y, t0, W = h.x, h.y, c.t, 9 + 2 * level; seed = c.t + int(at * 9)
    def d(sc, t):
        k = t - t0; fade = max(0, (k - 20) / 20); px = {}
        if k > 40: return
        for j in range(round(90 * min(1, k / 5))):
            u = j / 90; a = at + u * 2.5; w = math.sin(u * math.pi) ** .7 * (1.2 + .35 * level); R = W - 3 + 6 * u
            for r in range(-3, 4):
                if abs(r) > w: continue
                X, Y = round(math.cos(a) * (R + r)), round(math.sin(a) * (R + r) * .45 + 1); n = soft(X * 2, Y * 2, seed)
                if n > .30 + fade * .75: px[X, Y] = 'w' if n > .66 + fade * .3 and r > 0 else 'g'
        sc.flat(Cell(px), x, y)
    c.each.append(d)
def later(c, n, fn):
    t0 = c.t
    def d(sc, t):
        if t - t0 == n and not d.done: d.done = True; fn()
    d.done = False; c.each.append(d)
def live(c, h, level): pass
def step(c, h, level, run): pass
def rolled(c, h, level):
    if level > 2: thread(c, h.x - 3 * h.f, h.y + 1, 9, -.6 * h.f, 0)
def struck(c, h, level, move):
    for e, p in zip(h.mem.get('ends', []), FLY[move]): e.throw(tuple((k, a, 1 + (l - 1) * (1, .65, .95, 1)[level - 2], fl) for k, a, l, fl in p), h.t)
    if move == 'heavy2' and level > 2: later(c, 5, lambda: swipe(c, h, level))
def landed(c, h, level, move, foe):
    if level > 2 and move in ('l3', 'heavy'): later(c, 1, lambda: crack(c, h, level > 4, level))
    if level > 2 and move == 'heavy2': later(c, 2, lambda: crack(c, h, 0, level))
# the change: he takes the loose cloth and turns himself into it, a turn runs up round him from the grass to its place, closes, and the ends open out
UP = {2: 10, 3: 13, 4: 17, 5: 19}
def rise(c, h, level):
    n = {2: 13, 3: 14, 4: 15, 5: 18}[level]; t0 = c.t; turns = 1.6 + .25 * level + .35 * (level > 4); swipe(c, h, min(5, level + 1)) if level > 3 else c.dust(h.x, h.y, 4); level > 4 and swipe(c, h, 5, 5.6)
    def wound(sc, t):
        k = (t - t0 + 1) / n * .9
        if t - t0 >= n: return
        for m in range(1 + (level > 4)):
            head = EASE['both'](k) * turns * math.tau + m * math.pi; P = []; tail = 4.4 * math.sin(min(1, k * 1.3) * math.pi * .5) * (1 - max(0, k - .75) * 1.2)
            for j in range(9):
                a = head - tail * (1 - j / 8); q = max(0, k - .30 * (1 - j / 8)); R = lerp(17, 7.5, EASE['both'](q)); P.append((math.cos(a) * R, -lerp(1, UP[level] - 5 * m, EASE['both'](q)) + math.sin(a) * R * .36))
            A, B = ribbon(P[::-1], 3.6, 2.6, lambda i: P[8 - i][1] > -lerp(1, UP[level] - 5 * m, EASE['both'](max(0, k - .30 * i / 8))))
            if A: sc.put(Cell(ink(A)), h.x, h.y, shadow=False, z=h.z + .4)
            if B: sc.put(Cell(ink(B)), h.x, h.y, shadow=False, z=h.z + .6)
    wound.stays = True; c.each.append(wound); W = ('down', 'left', 'up', 'right')
    for k in range(n):
        h.act, h.arc, h.dir = 'idle', None, W[int(EASE['both'](k / (n - 1)) * (4 if level < 4 else 8) + .5) % 4]; yield
    h.dir = 'down'; h.set_level(level); h.mem['open'] = 1; yield
    for i in range(level - 1): thread(c, h.x + (6 - 5 * i), h.y + 2 - i % 3, 10 + 3 * (i % 3), (.8, -.8)[i % 2], i)
    if level > 3: c.dust(h.x, h.y, 5)
    for _ in range(4): yield
