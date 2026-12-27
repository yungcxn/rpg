# ropes_line.py: the matter of the style: posts (a split stake, a tarred beam, an iron), the line between them (hemp, chain with rags, red hot wire),
# the turf that gives like a hide where a foe is slammed, bursts and torn air. px dicts {(x, y): letter}
from scene import *
HEADS = {1: """
......us.
......uw.
......uw.
.s....uww
.su..suww
.suu.uuww
..suwuuww""", 2: """
uuuuuuuw.
ybbbbbnk.
.bnwnnn..
.bnnnnk..""", 3: """
..b......
..bb.byy.
.yybybnnb
..ybnuk.n
..ybnuk.u
..ybnwk..""" }
SHAFT = {1: ('..suwuuww', '..suuuuww', '..suuwuww', '..suuwuw.', '..uuuwuww', '..suuuuww', '..suuuww.', '..suwuuww', '..suwuuww'), 2: ('.bnnwnk..', '.bnnwnk..', '.bnnnnk..', '.wnnnnk..', '.bnwnnk..', '.bnwnnk..', '.bnnnnk..', '.bnnnuk..'), 3: ('..ybnuk', '..ybnuk', '..ybnuk', '..ubnwk', '..uunuk', '..ybnuk', '..ybnwk', '..ybnuk')}
SLIM = {1: (("...us", "s..uw", "su.uw", "suwuw"), ('suuuw',) * 5 + ('uuuww', 'suwuw')), 2: (("uuuuuw", "ybbbbk", ".bnnk."), ('.bnnk', ) * 6 + ('.bwnk', '.wnnk')), 3: ((".b.yy", ".bbb.", ".bnk."), ('.bnk.',) * 5 + ('.unk.', '.uwk.', '.bnk.'))}      # as they stand on his back
TIED = {1: 6, 2: 7, 3: 7}                           # px under the top where the line is made fast: shoulder height, on the plain shaft
def post(level, foot, top, seed=1, root=True, tie=True, hot=0, thin=False, bent=0):
    """a post from its foot to its top: 1 a stake split off a trunk, two uneven splinters, bark on one side | 2 a squared tarred beam, its end beaten flat,
    an iron band | 3 a rail, L in section, torn off, a strip of it bent out. flat, all corners; nothing at the top glows. root: the turf it broke; tie: the line's turns"""
    q = {}; dx, dy = top[0] - foot[0], top[1] - foot[1]; d = math.hypot(dx, dy) or 1; u = (dx / d, dy / d); v = (-u[1], u[0]); way = -1 if seed % 2 else 1; mid = 2 if thin else 4
    head, body = SLIM[level] if thin else (HEADS[level].split(), SHAFT[level]); wet = random.Random(seed).randrange(7); mirror = way if level != 2 and not thin else 1
    def at(t, e):                                    # t px under the top, e across: the letter there
        i, j = int(t), round(e * mirror) + mid; r = head[i] if i < len(head) else body[(i - len(head) + wet) % len(body)]; return r[j] if 0 <= i and 0 <= j < len(r) else '.'
    if abs(dx) <= abs(dy) * .75:                     # it stands: rows stay whole, each a little beside the one under it
        n = round(abs(dy)); s = 1 if dy <= 0 else -1
        for i in range(n + 1):
            x = round(top[0] - dx * i / max(1, n)); y = round(top[1]) + i * s
            for e in range(-5, 6):
                if (c := at(i, e if s > 0 else -e)) != '.': q[x + e, y] = c
    else:
        x0, x1 = sorted((foot[0], top[0])); y0, y1 = sorted((foot[1], top[1]))
        for y in range(math.floor(y0) - 6, math.ceil(y1) + 7):
            for x in range(math.floor(x0) - 6, math.ceil(x1) + 7):
                a, b = x - top[0], y - top[1]; t = -(a * u[0] + b * u[1]); e = a * v[0] + b * v[1]
                if -.5 <= t <= d and (c := at(max(0, t), e)) != '.': q[x, y] = c
    out = ink(q)
    if tie:                                          # it is made fast here: two turns that lie flat on the shaft, crossing, and a loose end
        h = TIED[level]; pt = lambda t, e: (top[0] - u[0] * t + v[0] * e, top[1] - u[1] * t + v[1] * e); w = (2.6, 3, 2.6)[level - 1]; T = {1: 'su', 2: 'yb', 3: 'or'}[level]; b = {}
        for t in (h - 1.5, h + 1.5):
            for i in range(-6, 7):
                e = i / 6 * w; p = pt(t - e * .3, e); p = round(p[0]), round(p[1]); b[p] = (T[0] if e < w * .4 else T[1]) if level != 2 else 'k' if i % 4 == 0 else 'W' if t < h else 'y'
                if level < 3: b[p[0], p[1] + 1] = 'w' if level == 1 else 'n' if i % 4 == 0 else 'b'
        e = pt(h + 2, -w * way); bone(b, e, (e[0] - way * 1.2, e[1] + 4 + seed % 2), 1, 1, ' uyr'[level] * 2) if level < 3 else 0; out.update(b)
    if root:                                        # one side heaved up, the other torn flat
        x, y = round(foot[0]), round(foot[1]); clod = {}; m = way
        for a_, h in ((-5, 1), (-4, 1), (-3, 2), (-2, 1), (2, 1), (3, 2), (4, 3), (5, 4), (6, 2), (7, 1)):
            for j in range(h): clod[x + a_ * m, y + 1 - j] = 'g' if j == h - 1 else 'n' if j == h - 2 else 'w'
        out.update({(x + a_, y + 1): 'k' for a_ in range(-3, 4)}); out.update(ink(clod)); out.update({(x - 7 * m, y + 2): 'k', (x - 8 * m, y + 2): 'k', (x + 9 * m, y + 2): 'k'})
    return out
def hang(a, b, sag, n=14): return [(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n + sag * 4 * (i / n) * (1 - i / n)) for i in range(n + 1)]
def walk(pts, step=1):                              # points a px apart along a way, with the way's angle
    out = []; left = 0
    for a, b in zip(pts, pts[1:]):
        d = math.dist(a, b)
        if d < .01: continue
        t = left
        while t < d: out.append((a[0] + (b[0] - a[0]) * t / d, a[1] + (b[1] - a[1]) * t / d, math.atan2(b[1] - a[1], b[0] - a[0]))); t += step
        left = t - d
    return out
def rag(at, l, blow=0, seed=0, tones='rrw'):        # a torn strip that hangs from the chain, blown by blow
    q = {}; x, y = at; w = 3.2
    for i in range(l):
        k = i / l; x += blow * (.5 + k) + math.sin(i * .8 + seed) * .4; y += 1 - min(.7, abs(blow) * .5); ww = w * (1 - k * .5)
        for j in range(-2, 3):
            if abs(j) <= ww / 2 and not (k > .55 and (j + seed) % 3 == 0): q[round(x + j), round(y)] = tones[0] if j < 0 else tones[1] if j < 1 else tones[2]
    return ink(q)
def line(level, pts, seed=0, rags=(), pull=0, blow=0, strain=None, cold=False):
    """the line along pts. rags: where along it (0 to 1) a strip hangs; pull 0 to 1: how taut (its twist opens, it glows); strain: a point where it is about to give"""
    W = walk(pts); n = len(W) or 1; q = {}; top = {}; far = lambda x, y: math.dist((x, y), strain) if strain else 99
    if level == 1:
        for i, (x, y, a) in enumerate(W):
            u, v = -math.sin(a), math.cos(a); u, v = (u, v) if v >= 0 else (-u, -v); X, Y = round(x), round(y); t = i % 5; q[X, Y] = 'w' if t == 4 else 's'; q[round(x + u), round(y + v)] = 'w' if t == 3 else 'u'
        out = ink(q)
        for i, (x, y, a) in enumerate(W):           # loose ends of hemp
            if noise2(i, seed, 3) > (.9 if far(x, y) > 9 else .72): u, v = -math.sin(a), math.cos(a); s = 1 if i % 2 else -1; [top.__setitem__((round(x + u * s * k + (k > 2)), round(y + v * s * k)), 's') for k in (2, 3)]
        return {**top, **out}
    if level == 2:
        out = {}
        for i, (x, y, a) in enumerate(W):
            t = (i + seed) % 6; u, v = -math.sin(a), math.cos(a); u, v = (u, v) if v >= 0 else (-u, -v)
            if t < 4:
                for s in (-1, 0, 1): q[round(x + u * s), round(y + v * s)] = 'k' if s == 0 and t in (1, 2) else 'W' if s < 0 else 'b' if s > 0 else 'y'
            else: q[round(x), round(y)] = 'y'
        out = ink(q)
        for j, r in enumerate(rags): x, y, a = W[min(n - 1, int(r * n))]; out = {**rag((x, y + 1), 5 + (j * 5 + seed) % 4, blow, j + seed), **out} if r != .5 or n > 20 else {**out, **rag((x, y + 1), 5, blow, j)}
        return out
    out = {}
    for i, (x, y, a) in enumerate(W):
        X, Y = round(x), round(y); u, v = -math.sin(a), math.cos(a); hot = not cold and (pull > .3 or noise2(i // 5, seed, 2) > .45); q[X, Y] = 'r' if cold else 'W' if pull > .5 and far(x, y) < 14 else 's' if hot else 'o'; u, v = (u, v) if v >= 0 else (-u, -v); out.setdefault((round(x + u), round(y + v)), 'r' if hot else 'w')
        if pull > .5 and far(x, y) < 12: out[round(x - u), round(y - v)] = 'o'
    return ink({**out, **q})
def strand(level, pts, seed=0, pull=0, light=False, lit=9, rags=(), blow=0):
    """one of the two strands of the line at rest and at work: a px or two of matter and its dark underside, so that two lie over each other with grass
    between. pull: how taut (wire: how hot, lit px round its middle whitest); light: two tones up, while a body lies in it"""
    q = {}; W = walk(pts); n = len(W) or 1; under = {}
    for i, (x, y, a) in enumerate(W):
        X, Y = round(x), round(y); t = (i + seed) % 6; steep = abs(math.sin(a)) > .8; low = (X + 1, Y) if steep else (X, Y + 1); lower = (X + 2, Y) if steep else (X, Y + 2)
        if level == 1: q[X, Y] = 'W' if light and t < 4 else 'u' if t == 5 and not light else 's'; under.setdefault(low, 's' if light and t % 3 else 'u'); under.setdefault(lower, 'w')
        elif level == 2: q[X, Y] = 'W' if t < 3 or light else 'y'; under.setdefault(low, 'y' if light else 'k' if t in (1, 4) else 'b'); under.setdefault(lower, 'n' if light else 'k')
        else:
            hot = pull * 1.2 + (noise2(i // 5, seed, 2) - .4) * .7; mid = abs(i - n / 2) < lit * 3; q[X, Y] = 'W' if light and mid else 's' if hot > .45 or light else 'o' if hot > .05 else 'r'; under.setdefault(low, 'o' if light else 'r' if hot > .3 else 'w')
    out = {**under, **q}
    for j, r in enumerate(rags): x, y, a = W[min(n - 1, int(r * n))]; out = {**rag((x, y + 2), 4 + (j * 5 + seed) % 4, blow, j + seed), **out}
    return out
def wound(level, E, H, n):                          # what is wound round a forearm: uneven, some skin left
    q = {}; at = lambda t: (E[0] + (H[0] - E[0]) * t, E[1] + (H[1] - E[1]) * t); T = {1: ('sso', 'uuw'), 2: ('Wyb', 'ybn'), 3: ('nnk', 'nnk')}[level][n]
    for a, b in (((.18, .4), (.52, .84)) if level < 3 else ((.12, .86),)): bone(q, at(a), at(b), 3.8, 3.6, T)
    if level == 3: bone(q, at(.3), at(.36), 3.8, 3.8, 'or'); bone(q, at(.62), at(.68), 3.6, 3.6, 'or')
    return q
def span(level, A, B, push=None, half=4, sag=3, blow=0, seed=0, lean=1.0, high=20, back=()):
    """two posts and the line between them, their feet at A and B. push: where a body lies in it (the line goes round it, half px to each side of the push);
    the posts lean toward it. -> what lies behind the body, what lies before it (the nearer post)"""
    top = []
    for i, P_ in enumerate((A, B)):
        l = (-2.5, 1.5)[i]
        if push: dx, dy = push[0] - P_[0], push[1] - (P_[1] - high); d = math.hypot(dx, dy) or 1; l = l * .3 + dx / d * 6.5 * lean
        top.append((P_[0] + l, P_[1] - high + abs(l) * .25 - (0, 2)[i]))
    tie = [(P_[0] + (t[0] - P_[0]) * .7, P_[1] + (t[1] - P_[1]) * .7) for P_, t in zip((A, B), top)]
    if push:
        s = 1 if push[0] >= (A[0] + B[0]) / 2 else -1; px, py = push; way = [tie[0]] + [(px - s * (abs(j) / 3) ** 2 * 1.6, py + j * half / 3) for j in (-3, -2, -1, 0, 1, 2, 3)] + [tie[1]]
        if A[1] > B[1]: way = [tie[0]] + way[1:-1][::-1] + [tie[1]]
    else: way = hang(*tie, sag, 20)
    n = {1: (), 2: (.16, .33, .7, .88) if push else (.2, .45, .8), 3: ()}[level]; L = line(level, way, seed, n, 1 if push else 0, blow, push)
    far, near_ = (0, 1) if A[1] <= B[1] else (1, 0); F = (A, B); behind = {**post(level, F[far], top[far], seed + 3), **L}; return behind, post(level, F[near_], top[near_], seed + 5)
def wedges(spec, tones='Wso', core=.5):             # a burst: a few solid torn wedges out of one place. spec: (angle, length, half width px at its root, bend px)
    q = {}; R = max(p[1] for p in spec) + 3; T = [(math.cos(math.radians(a)), math.sin(math.radians(a)), l, w, (b + [0])[0]) for a, l, w, *b in spec]
    for x in range(-R, R + 1):
        for y in range(-R, R + 1):
            best = 9
            for c, s, l, w, b in T:
                m, o = x * c + y * s, -x * s + y * c; k = m / l
                if k < -.12 or k > 1: continue
                k = max(0, k); d = abs(o - b * k * k); e = w * (1 - k) + .3
                if d <= e: best = min(best, max(k * .95, d / e * .62 + k * .3))
            if best < 9: q[x, y] = tones[0] if best < core else tones[1] if best < core + .22 else tones[2]
    return ink(q)
def torn(pts, w0, w1, tones='Wyb', seed=0, end=0., thin=False):  # air torn along a way: three to five long splinters side by side with grass between them, no two alike; they lie closest at the limb (its last point). end 0 to 1: it goes
    q = {}; W = walk(pts, .5); n = len(W); m = max(2, round(w1 / (2.3 if thin else 1.7))); r = random.Random(seed)
    for s in range(m):
        side = (s - (m - 1) / 2) / max(1, m - 1) * 2; a0, a1 = r.uniform(0, .5) + end * .3, 1 - abs(side) * r.uniform(.05, .3) - end * r.uniform(0, .3); fat = r.uniform(.5, 1.1 if thin else 1.7) * (1 - end * .5); fat = max(fat, 1 if thin else 1.5) if s == m // 2 else fat
        for i in range(int(n * a0), int(n * a1)):
            x, y, a = W[min(i, n - 1)]; k = (i / n - a0) / max(.01, a1 - a0); w = fat * min(1, k * 1.6) * min(1, (1 - k) * 5 + .25); o = side * (w0 + (w1 - w0) * (i / n)) * (1.5 if thin else 1); u, v = -math.sin(a), math.cos(a)
            for j in range(-4, 5):
                if abs(j / 2) <= w: p = (round(x + u * (o + j / 2)), round(y + v * (o + j / 2))); c = tones[0] if k > .45 and j <= 0 else tones[1] if k > .2 else tones[2]; q[p] = c if q.get(p) != tones[0] else tones[0]
    e = ink(q); return {p: c for p, c in e.items() if c != 'k' or q.get((p[0], p[1] - 1)) or q.get((p[0] + 1, p[1])) == tones[0]}
def clods(at, n=6, seed=0, high=16, wide=20):       # bits of turf thrown up: grass on one side, earth on the other, all corners
    r = random.Random(seed); q = {}
    for i in range(n):
        x = at[0] + (i / (n - 1) * 2 - 1) * wide + r.uniform(-3, 3); y = at[1] - high * r.uniform(.25, 1) * (1 - abs(i / (n - 1) - .5)); R = (('ggg', '.nw'), ('.gg', 'gnw', 'w..'), ('g..', 'gg.', '.nw'))[i % 3]
        q.update(ink({(round(x) + b, round(y) + a): c for a, l in enumerate(R) for b, c in enumerate(l) if c != '.'}))
    return q
def spray(level, at, way, n=7, seed=0, far=12):     # what flies off the line: hemp ends, links and shreds, drops of hot iron. long along their way, never round
    r = random.Random(seed); q = {}
    for i in range(n):
        a = math.radians(way + r.uniform(-48, 48)); d = far * r.uniform(.35, 1.15); x, y = at[0] + math.cos(a) * d, at[1] + math.sin(a) * d; big = i % 3 == 0; l = (4 if big else 2) + (level == 1); T = {1: 'su', 2: 'Wy' if big else 'rw', 3: 'sor' if big else 'or'}[level]; c = {}
        for j in range(l): X, Y = round(x + math.cos(a) * j), round(y + math.sin(a) * j + (j == l - 1 and i % 2)); c[X, Y] = T[max(0, len(T) - 1 - j * len(T) // l)]; c.setdefault((X, Y + 1), T[-1]) if big and j < l - 1 else None
        q.update(ink(c) if big and level > 1 else c)
    return q
def hide(posts, at, deep, level=2, seed=0):
    """the turf between the posts gives like a stretched hide: its blades stand in rows and every row sags to the place struck, folds run from there to
    the posts. posts: their feet; at: the deepest place; deep: px, under 0 it stands up as a hump. grass all over: no edge, no hole"""
    q = {}; C = at; xs = [p[0] for p in posts]; ys = [p[1] for p in posts]; rx = max(abs(x - C[0]) for x in xs); ry = max(abs(y - C[1]) for y in ys)
    A = [math.atan2((y - C[1]) / ry, (x - C[0]) / rx) for x, y in posts]
    def down(x, y):
        u, v = (x - C[0]) / rx, (y - C[1]) / ry; r = math.hypot(u, v) / 1.25; th = math.atan2(v, u); f = max([0] + [math.exp(-((th - a + math.pi) % math.tau - math.pi) ** 2 * 14) for a in A])      # along a fold it hangs higher
        return 0 if r >= 1 else deep * (1 - r) ** 1.25 * (1 - .3 * f * min(1, r * 3)), f, r
    for y2 in range(round(min(ys)) * 2 - 8, round(max(ys)) * 2 + 9):
        y = y2 / 2
        for x in range(round(min(xs)) - 8, round(max(xs)) + 9):
            z, f, r = down(x, y)
            if r >= 1: continue
            sx, sy = down(x + 1, y)[0] - z, down(x, y + 1)[0] - z; Y = round(y + z); lit = -sx * .55 - sy * .8; row = (y - C[1] + 40) % 4; c = 'l'
            if abs(z) > 1.5 and lit < -.75: c = 'g'
            nth = int((y - C[1] + 40) // 4); blade = row < 2.6 - (x + nth) % 3 * .5 and (x + nth * 3 + int(noise2(x // 6, nth, seed) * 3)) % 3 == 0      # blades in rows, short upright strokes, no lines
            if blade and r < .92: c = 'g'
            low = z / abs(deep) + (soft(x * .7, y, seed) - .5) * .16
            if deep > 0 and low > .16 + (f > .6) * .1: c = 'n' if blade else 'g'      # down in it the shade lies, two tones: its rows dark, at the bottom the other way round
            if deep > 0 and low > (.62, .52, .44)[level - 1]: c = 'g' if blade else 'n'
            q[x, Y] = c
    return q
def ramming(level, seed=0):                         # the turf where a post is driven in: clods to one side more than to the other, three cracks
    q = {}
    for a, l in ((8, 14), (160, 5), (38, 7)):
        x = y = 0; t = math.radians(a)
        for i in range(l): x += math.cos(t); y += math.sin(t) * .5 + (soft(i, a, seed) - .5) * .9; q[round(x * 1.2), round(y) + 1] = 'k' if i < l * .6 else 'w'
    up = {}
    for i, (a, l, w) in enumerate(((-24, 14, 4.4), (-52, 11, 4), (-84, 7, 3.4), (-128, 5, 3))): t = math.radians(a); b = {}; bone(b, (math.cos(t) * 4, math.sin(t) * 2.5), (math.cos(t) * l, math.sin(t) * l), w, 1.4, ('gnw', 'gnw', 'gwn', 'gnn')[i]); up.update(ink(b))
    return {**q, **up}
def give(deep, level=2, wide=46, tall=16, seed=0):
    """the turf as a net of blades: rows of short blades like the game's own, every row bent down toward the middle as it sinks, close together on the near
    lip, far apart on the far wall. deep px, under 0 it stands up as a hump. the far wall lies in the shade of the grass; ink only in the middle third"""
    q = {}; far = 1 if deep > 0 else -1; D = abs(deep)
    def at(x, y):
        r = math.hypot(x / wide, y / tall); z = (1 - r * r) ** 1.9 if r < 1 else 0; k = clamp_(deep, 0, 16) / 16 * z
        return x * (1 - .3 * k), y + deep * z, r, z
    if D > 2:                                        # the shaded side: a crescent, torn at its edge
        for y2 in range(-tall * 2, tall * 2 + 1):
            for x in range(-wide, wide + 1):
                y = y2 / 2; X, Y, r, z = at(x, y); m = soft(x * .5, y, seed + 2) - .5
                if D * z > 2.2 + m * 2.4 and (y + 1.5 + m * 3) * far < 0 - abs(x) * .04 and z > .16: q[round(X), round(Y)] = 'g'
    for n, y in enumerate(range(-tall + 2, tall + 1, 4)):
        for x in range(-wide, wide + 1):
            if (x + n * 2) % 3 or noise2(x // 9, n, seed) < .16: continue
            X, Y, r, z = at(x, y)
            if r > .96: continue
            h = 2 + (noise2(x, n, seed) > .5) + (deep * z > 4); lean = clamp_(-x / 14, -1, 1) * clamp_(deep * z / 7, -1, 1)
            for i in range(h):
                p = round(X - lean * i * .8), round(Y) - i; q[p] = "n" if deep > 5 and r < .3 else 'g' if q.get(p) != 'g' else 'l'
    if deep > 5:                                     # its bottom: torn rows of ink, wide and flat, never one patch
        for x in range(-13, 14):
            for y in range(-3, 5):
                X, Y, r, z = at(x, y)
                if math.hypot(x / 13, y / 4.5) + (soft(x * .5, y * 2, seed) - .5) * .9 < clamp_((deep - 3) / 8, 0, 1): q[round(X), round(Y)] = 'g' if (x + y * 2) % 4 == 0 else 'k' if y > 1 and level > 1 and abs(x) < 7 else 'n'
    return q
def clamp_(v, a, b): return max(a, min(b, v))
def ringline(level, a, b, slack=0, ring=0, t=0, seed=2):
    """the one line on the far side, from post to post. slack px more sag as the posts lean in | ring 1..0: snapped tight, it swings between its ends, three bows, and is lit"""
    P = hang(a, b, 5 * (1 - ring) + slack, 24)
    if ring: P = [(x, y + math.sin(i / 24 * math.pi * 3) * 4.5 * ring * (1 if t % 2 else -1)) for i, (x, y) in enumerate(P)]
    return strand(level, P, seed, .3 if not ring else 1, ring > .45, rags=(.24, .5, .77) if level == 2 else (), blow=ring * (1 if t % 2 else -1))
