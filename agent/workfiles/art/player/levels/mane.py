# mane.py: The Red Mane: his own cloth frays until it is a pelt of its own. 2 the scarf is thick and its end hangs in threads; 3 a ruff of red locks round his neck;
# 4 a second row of locks down to the hem, his chest still open; 5 three rows laid like shingles from the nape down, closed over the chest, the lowest wine. Thread, never a beast; his brown hair stays free.
# every lock hangs from its root on him, lags behind him, stands up on a blow row by row from the neck down and lies down again. 2 and 3 are drawn grids that bend (G, B, bent), 4 and 5 single locks (SHAG, lock).
from him import *
G = dict(                                            # drawn by hand: first column x = -9 from the middle of his neck, first row given; capitals only behind him; right is mirrored for left
    down2=(-1, '''
....rr......rr....
...rrrrrrrrrrrr...
...rrrwwrrrrrrw...
...wrrrrwwwrrww...
....kwwrrrrwkk....
.....kkkkkrrrrk...
........krrrwrk...
........krwrrwk...
........krwrkrk...
........krkrkrk...
.........k.k.k....'''),
    right2=(-1, '''
....rrr...........
...rrrrrrrrrr.....
...rwwrrrrrrr.....
..rrrrwwwwwrw.....
..rrwkrrwwwk......
.rrrwkkkkk........
.rrwrk............
rrwrrk............
rkrkrk............
k.k.k.............'''),
    up2=(-2, '''
.....rrrrrrrr.....
...rrrrrrrrrrrr...
...rrwrrrrrrrww...
...wrrwwwwwwrrw...
...kwrrrrrrrrwk...
.....kkkkrrrrk....
.......krrrrrw....
.......krrwrrw....
.......krwrrwr....
.......krwrkrw....
.......krkrkrk....
........k.k.k.....'''),
    down3=(-1, '''
..Rrrr......rrrR..
.rrrrrrwwrrrrrrrr.
rrrwrrrrrrrrwrrrrr
rrwwrrrwrrwrrrwwrr
rrwrrrwwrrwwrrrwrr
ukkrrwkkrrkkwrrkku
...rrk..uk..krr...
...uk........ku...'''),
    right3=(-3, '''
..rr..............
.rrr..............
rrrrrr............
rrrrrrrrrrrrr.....
.rrrwrrrrrrrrr....
rrrwwrrrwrrrrrr...
rrwwrrrwwrrwrrr...
rwkrrrwwrrrkwrr...
uk.rrwkwrrwk.ur...
...rrk.krrk...k...
...uk...uk........'''),
    up3=(-2, '''
......rrrrrr......
...rrrrrrrrrrrr...
..rrrrwrrrrwrrrr..
.rrrrrwrrrwwrrrrr.
rrrrwrrwrrrwrrwrrr
rrrwwrrwwrrwrrwwrr
rrwkrrrwkrrkwrrkrr
uk.wkrrkwkrrkrrkku
...wwkukwwkrkkukw.
....wwkwwwwkw.kw..'''))
# a lock's bone: column,row of its root > its tip, and its row on him (0 the neck, it rises first); every drawn px goes with the bone it is nearest to. later ones lie over earlier ones
def bones(text): return [(*[(float(a) - 9, float(b)) for a, b in (q.split(',') for q in l.split()[0].split('>'))], int(l.split()[1])) for l in text.split(';')]
B = dict(
    down2=bones('11,4>12,10 0'), right2=bones('4,2>1,8 0'), up2=bones('10,3>11,9 0'),
    down3=bones('2,0>0,4 1;15,0>17,4 1;4,0>4,6 1;13,0>13,6 1;8,0>9,5 0'),
    right3=bones('3,-1>0,5 1;12,1>14,6 1;5,0>3,7 1;9,0>9,7 0'),
    up3=bones('3,0>0,5 1;14,0>17,5 1;5,0>5,6 1;12,0>12,6 1;8,0>8,6 0'))
# from 4 on every lock is a shape of its own, laid like shingles, the lowest row first: root > tip from the middle of his neck, wide, row, tone (1 red, 2 wine with a lit edge), bow aside
def shag(text): return [(*[tuple(map(float, q.split(','))) for q in a.split('>')], float(w), int(r), int(t), float(b)) for a, w, r, t, b in (l.split() for l in text.strip().split('\n'))]
SHAG = dict(
    up4=shag('''
5,3>6.5,10 6 2 1 .5
-6,3>-7.5,10 6 2 1 -.5
2,3>3,11 6 2 1 0
-2,3>-3,11 6 2 1 0
4,-1>7,5 6 1 1 1
-5,-1>-8,5 6 1 1 -1
2,-2>2,6 6 1 1 0
-2,-2>-2,5 6 0 1 0'''),
    down4=shag('''
4.5,3>5,11 6 2 1 .5
-7,3>-7.5,11 6 2 1 -.5
3.5,0>5.5,6 6 1 1 .5
-5,0>-8,6 6 1 1 -1
2,1>3,6 5 1 1 0
-2,0>-2,5 6 0 1 0'''),
    right4=shag('''
1,3>1,10 6 2 1 0
-3,3>-6,11 6 2 1 -.5
4,0>5,6 5 1 1 0
1,0>1,7 6 1 1 0
-4,-2>-8,5 6 1 1 -1
-2,0>-3,6 6 0 1 0'''),
    up5=shag('''
2,5>2,10 5 3 2 0
-3,5>-3.5,10 5 3 2 0
5,3>7,11 6 3 2 .3
-6,3>-7.5,11 6 3 2 -.3
4,1>7,6.5 6 1 1 1.3
-5,1>-8,6.5 6 1 1 -1.3
3.5,-1>7,3 6 0 1 1.3
-4.5,-1>-8,3 6 0 1 -1.3
2.5,-1.5>3.5,5 5 1 1 .3
-3.5,-1.5>-4,4 5 0 1 -.3
0,-1>-.7,12 6 2 1 .8'''),
    down5=shag('''
3.5,5>3.5,10.5 4 3 2 0
-4.5,5>-4.5,10.5 4 3 2 0
5,4>6.5,11 5 3 2 .5
-6,4>-7.5,11 5 3 2 -.5
5,2>7.5,8.5 6 2 1 .8
-6,2>-8.5,8.5 6 2 1 -.8
4.5,0>4,7 5 1 1 .5
-5.5,0>-5,7 5 1 1 -.5
5.5,0>8,4.5 5 0 1 1
-6.5,0>-9,4.5 5 0 1 -1
3.5,-.5>5,4 5 0 1 .5
-4.5,-.5>-6,4 5 0 1 -.5'''),
    right5=shag('''
-1,5>-1,11 5 3 2 0
-2.5,4>-4.5,11 6 3 2 0
-3,3>-8.5,11 7 3 1 -.3
-3,1>-9.5,7 6 2 1 -1
.5,-.7>-.5,5 5 1 1 .3
-2,-.7>-3.5,6 6 1 1 0
-4,-1>-9,3.5 5 0 1 -1.3'''))
def lock(on, a, m, z, wide, tone):                   # one lock from a over m to z: broad at a third of it, a point; lit on its left, its own edge dark on what lies under it
    P = [((1 - k) ** 2 * a[0] + 2 * k * (1 - k) * m[0] + k * k * z[0], (1 - k) ** 2 * a[1] + 2 * k * (1 - k) * m[1] + k * k * z[1]) for k in (i / 15 for i in range(16))]; Q = {}; r = wide / 2 + 1
    for x in range(math.floor(min(p[0] for p in P) - r), math.ceil(max(p[0] for p in P) + r) + 1):
        for y in range(math.floor(min(p[1] for p in P) - r), math.ceil(max(p[1] for p in P) + r) + 1):
            i = min(range(16), key=lambda i: (P[i][0] - x) ** 2 + (P[i][1] - y) ** 2); k = i / 15; d = math.hypot(P[i][0] - x, P[i][1] - y); w = wide / 2 * (.8 + .6 * k if k < .33 else max(.24, ((1 - k) / .67) ** .75))
            if d <= w: s = ((x - P[i][0]) * .85 + (y - P[i][1]) * .5) / w if d else 0; Q[x, y] = k, s
    for (x, y), (k, s) in Q.items():
        for q in ((x + 1, y), (x, y + 1), (x - 1, y)):
            if q in on and q not in Q: on[q] = 'k' if k > .66 else 'w'
    for (x, y), (k, s) in Q.items():                 # its shade falls on the one below
        if (x, y + 1) not in Q and k > .66 and on.get((x, y + 2)) == 'r' and (x, y + 2) not in Q: on[x, y + 2] = 'w'
    for q, (k, s) in Q.items(): on[q] = ('w' if s > .62 else 'r') if tone == 1 else ('r' if s < -.35 else 'w')
def grid(name): y0, t = G[name]; return {(x - 9, y0 + y): c for y, r in enumerate(t.strip('\n').split('\n')) for x, c in enumerate(r) if c != '.'}
@functools.lru_cache(maxsize=None)
def locks(name):
    if name in SHAG: return [(a, (z[0] - a[0], z[1] - a[1]), row, (w, t, b)) for a, z, w, row, t, b in SHAG[name]], {}
    # [(root, bone, row, [(k along it, px across it, x, y, letter)])] and the px that never move: all above their root
    b = B[name]; out = [[] for _ in b]; still = {}
    for (x, y), c in grid(name).items():
        best = None
        for i, (p, q, row) in enumerate(b):
            dx, dy = q[0] - p[0], q[1] - p[1]; n = math.hypot(dx, dy); k = ((x - p[0]) * dx + (y - p[1]) * dy) / n / n; u = ((x - p[0]) * dy - (y - p[1]) * dx) / n; far = abs(u) + max(0, -k, k - 1) * n * (1.4 if k < 0 else 1)
            if best is None or far < best[0]: best = far, i, k, u
        _, i, k, u = best
        if name[-1] == '2' and (k < .02 or abs(u) > 4): still[x, y] = c
        else: out[i].append((k, u, x, y, c))
    return [(p, (q[0] - p[0], q[1] - p[1]), row, o) for (p, q, row), o in zip(b, out)], still
def bent(o, r, p):                                   # a lock's px with its tip at p instead of r, both from its root: it bows, more the nearer the tip; the drawn px itself when nothing pulls
    if math.hypot(p[0] - r[0], p[1] - r[1]) < .5: return {(x, y): c for _, _, x, y, c in o}
    n = math.hypot(*r); m = r[0] * .4 + p[0] * .1, r[1] * .4 + p[1] * .1; nx, ny = r[1] / n, -r[0] / n; best = {}
    for k0, u, x, y, c in o:
        for a, b in ((0, 0), (.34, 0), (-.34, 0), (0, .34), (0, -.34)):
            k = k0 + a; w = u + b; g = max(0, k); h = min(1, g)
            tx, ty = 2 * (1 - h) * m[0] + 2 * h * (p[0] - m[0]), 2 * (1 - h) * m[1] + 2 * h * (p[1] - m[1]); d = math.hypot(tx, ty) or 1; tx, ty = tx / d, ty / d
            if k <= 0: X, Y = x + (nx * b), y + (ny * b); e = abs(a) + abs(b)
            else: bx, by = 2 * (1 - h) * h * m[0] + h * h * p[0] + tx * (g - h) * n, 2 * (1 - h) * h * m[1] + h * h * p[1] + ty * (g - h) * n; X, Y = x - u * nx - k0 * r[0] + bx + ty * w, y - u * ny - k0 * r[1] + by - tx * w; e = abs(a) + abs(b)
            q = round(X), round(Y); e += (abs(q[0] - X) + abs(q[1] - Y)) * .5
            if e < best.get(q, (9,))[0]: best[q] = e, c
    return {q: c for q, (e, c) in best.items()}
@functools.lru_cache(maxsize=None)
def fan(V, level):                                   # where each lock's tip is when the mane stands: spread behind him from beside his hair down to the hem, a gap between any two; (tip from its root, its turn from the neck down)
    K = locks(f'{V}{level}')[0]; out = [None] * len(K); r = {2: 8, 3: 9.5, 4: 10.5, 5: 11.5}[level]; a0, a1 = (0, -10) if level < 3 else (64, -8) if V != 'right' else (48, -8) if level == 3 else (52, -42)
    for s in ((-1,) if V == 'right' else (-1, 1)):
        I = sorted((i for i, k in enumerate(K) if (k[0][0] < .4 if V == 'right' else k[0][0] * s > .9 and (level < 5 or k[2] < 3))), key=lambda i: (K[i][2], K[i][0][1] + K[i][1][1]))
        for j, i in enumerate(I): a = math.radians(a0 + (a1 - a0) * (j / (len(I) - 1) if len(I) > 1 else .5)); out[i] = (-2 - r * math.cos(a) if V == 'right' else s * (2.5 + (r - 2.5) * math.cos(a)) - .5) - K[i][0][0], 2 - (r - .5) * math.sin(a) - K[i][0][1], j * 3 / max(1, len(I) - 1)
    return out
def mir(px): return {(-1 - x, y): c for (x, y), c in px.items()}
def view(fr):                                        # the side he shows: the whirl turns through all four
    if fr.act != 'spin': return fr.dir
    o = ('right', 'down', 'left', 'up'); return o[(o.index(fr.dir) + fr.i) % 4]
def sway(h, V, level, ax, ay, f):                    # his springs, once a frame: where each lock's tip is now, seen from its root
    m = h.mem; key = V, level; K = locks(f'{V}{level}')[0]; S = m.get('locks')
    if S is None or S[0] != key:                     # a turn: the new side comes in still swinging from the old one, out of a roll it still lies behind him and is thrown on
        s = 0 if S is None or S[0][1] != level else -1 if (O.index(S[0][0]) + 1) % 4 == O.index(V) else 1; out = m.pop('flung', 0); S = m['locks'] = [key, [], (h.x * f + ax, h.y + ay - h.lift), -1]
        for r, t, *_ in K if not m.pop('toss', 0) else [(r, (-t[1] * .8, -t[1] * .75)) for r, t, *_ in K]: g = math.hypot(*t) / 8; S[1].append([t[0] + (3.5 * s * (not out) - out * 5 * (V == 'right')) * g, t[1] - (1.5 * abs(s) + out * 3.5) * g, out * 4.5 * g * (V == 'right'), 0])
    if S[3] == h.t: return S[1]
    was, now = S[2], (h.x * f + ax, h.y + ay - h.lift); S[2], S[3] = now, h.t; jx, jy = now[0] - was[0], now[1] - was[1]; vx, vy = h.vx * f, h.vy
    if math.hypot(jx, jy) > 14: jx = jy = 0
    jx -= vx; jy -= vy                               # what the pose alone moved him by
    vx, vy = max(-4.5, min(4.5, vx)), max(-4.5, min(4.5, vy)); hit = [q for q in m.get('kicks', []) if h.t <= q[0] + 9]; m['kicks'] = hit; gait = h.act in ('walk', 'run')
    F_ = fan(V, level)
    for i, ((root, (tx, ty), row, _), p) in enumerate(zip(K, S[1])):
        n = math.hypot(tx, ty); g = n / 8; b = up(h, F_[i][2] if F_[i] else row); s = -1 if root[0] < -.6 else 1
        w = math.sin(h.t * .11 + i * 1.7 + row) * .45 * g
        if gait: w += math.sin(h.t * (.55 if h.act == 'run' else .42) - row * 1.1 + i * .5) * 1.3 * g     # his steps run down through the rows
        ox, oy = tx - vx * 1.7 * g + w, ty - abs(vx) * .75 * g - (vy * 1.0 * g if vy > 0 else vy * .35 * g) + (abs(vy) > 1 and abs(root[0]) > 2) * -1.2 * g; ox += (abs(vy) > 1 and abs(root[0]) > 2) * s * .5 * abs(vy) * g
        if b and F_[i]: ox, oy = lerp(ox, F_[i][0], b), lerp(oy, F_[i][1], b)
        elif b: oy -= 2 * b * g
        calm = V == 'right' and root[0] > .4             # the one before his chest never flies up at his mouth
        for t0, kx, ky, late in hit:                 # a blow: thrown the way it goes, the neck first, the hem last
            if h.t == t0 + round(row * late): p[2] += kx * g * (.25 if calm else 1); p[3] += ky * g * (not calm)
        p[0] -= jx * .7; p[1] -= jy * .7
        k = (.4 if b > .5 else .2) / g ** .5; z = .6 if b > .5 else .74; p[2] = (p[2] + (ox - p[0]) * k) * z; p[3] = (p[3] + (oy - p[1]) * k) * z; p[0] += p[2]; p[1] += p[3]
        d = math.hypot(p[0], p[1]); lim = max(n * (1.05 if h.act == 'idle' and not b else 1.2), b and F_[i] and math.hypot(*F_[i][:2]) * 1.08 or 0)
        if d > lim: p[0] *= lim / d; p[1] *= lim / d
        if calm: p[0] = min(p[0], tx + 2.5); p[1] = max(p[1], ty * .8)
        x = ax + root[0] + p[0]; far = 8.4 if h.act == 'idle' and not b and not hit else 12.4; p[0] += max(0, -far - .6 - x) - max(0, x - far + .8); p[1] = min(p[1], -ay - root[1] + (1 if vy >= -1 else 2))
    return S[1]
O = ('right', 'down', 'left', 'up')
def rises(h, wait, hold, stagger=2, high=1, lie=11): h.mem['up'] = h.t + wait, h.t + wait + hold, stagger, high, lie
def up(h, row):                                      # 0 lies .. 1 stands: the mane rises from the neck down, a row some frames after the one above, and lies down the same way
    a, z, d, high, lie = h.mem.get('up', (-99, -99, 0, 0, 1)); t = h.t - d * row; u = h.t - max(d, 1.7) * row
    return 0 if t < a or u > z + lie else high * EASE['out'](min(1, (t - a + 1) / 4)) * (1 if u < z else 1 - EASE['both']((u - z) / lie))
def grown(h, row):                                   # after a change its rows push out of him, one after the other, a little too far, then right
    t = (h.t - h.mem.get('born', -99) - h.mem.get('slow', 2) * row) / 7
    return 1 if t >= 1.4 else 0 if t <= 0 else min(1, t) * (1 + .22 * math.sin(min(1.4, t) / 1.4 * math.pi))
TURN = dict(right=(0, 15, 95, 175, 250, 320, 350, 360, 360))
WHIRL = {2: ((-10, 8, 5), (20, 10, 4)), 3: ((-50, 8, 5), (-20, 9, 6), (15, 9, 6), (50, 8, 5)), 4: ((-65, 8, 5), (-35, 10, 6), (0, 9, 6), (30, 10, 6), (65, 8, 5)), 5: ((-85, 9, 5), (-55, 11, 6), (-25, 10, 6), (5, 12, 7), (35, 10, 6), (65, 11, 5))}
def tumble(h, fr, level):                            # in the roll the locks are rooted on his back, go over with him and drag behind their own turn
    m = h.mem; left = fr.dir == 'left'; px = mir(fr.px) if left else dict(fr.px); i = fr.i; side = fr.dir in ('left', 'right')
    ys = [y for _, y in px]; xs = [x for x, _ in px]; cy, cx = (min(ys) + max(ys)) / 2, (min(xs) + max(xs)) / 2; T = m.get('whirl'); new = T is None or h.t - T[0] > 2
    if new or T[0] != h.t:
        old = [] if new else T[1]; out = []
        for j, (a, n, w) in enumerate(WHIRL[level]):
            if side:                                 # along the turn, its tip 2 px off the ball
                A = math.radians(180 + TURN['right'][i] + a); rx, ry = (max(xs) - min(xs)) / 2, (max(ys) - min(ys)) / 2; q = A - .75 - .15 * (j % 2); e = (.8 + j % 2) * (i != 2); x, y = cx + math.cos(A) * rx * .5, cy + math.sin(A) * ry * .5; tx, ty = cx + math.cos(q) * (rx + e), cy + math.sin(q) * (ry + e)
            else: A = math.radians(90 + a * .9); r = 4; q = math.radians(90 + a * .38 + 26 * math.sin(i * .95 + .4)); n *= (1, 1, 1.05, .9, .75, .7, .85, 1, 1)[i]
            if not side: x, y = cx + math.cos(A) * r, cy + math.sin(A) * r * .9; tx, ty = x + math.cos(q) * n, y + math.sin(q) * n
            if fr.dir == 'down': e = (a + 10) / (70 if a < -10 else 88) or .1; x, y = cx + 4.5 * e, min(ys) + 5 + abs(e); w *= .72; tx, ty = cx + (6 + 2.5 * (j % 2)) * e + 1.2 * math.sin(i * 1.1 + j), min(0, cy + (3, 2, 4, 6, 7, 6, 6, 7, 8)[i] + (3, -2, 1)[j % 3])      # to us: it falls down over both his sides
            if old: tx, ty = lerp(old[j][2], tx, .55), lerp(old[j][3], ty, .55)
            if ty > 0: tx -= ty * .9 * side; ty = 0       # the grass holds it: it drags out behind him
            y = min(y, -2); out.append((x, y, max(-12, min(11, tx)), ty, w))
        T = m['whirl'] = [h.t, out]
    on, over = {}, {}
    for j, (x, y, tx, ty, w) in enumerate(T[1]):
        mx, my = (x + tx) / 2, (y + ty) / 2; z = -.22 if side or fr.dir == 'up' or tx > cx else .22; lock(on, (x, y), (mx + (y - ty) * z, my - (x - tx) * z), (tx, ty), w, 1 if j % 2 or level < 4 else 2); (j % 2 if side or fr.dir == 'up' else abs(x - cx) > 1.5) and lock(over, (x, y), (mx + (y - ty) * z, my - (x - tx) * z), (tx, ty), w, 1)
    raw = px; px = {q: 'w' if c in 'ri' and level > 3 else c for q, c in px.items()}; on = {q: c for q, c in on.items() if q[1] <= 1}
    over = {q: c for q, c in over.items() if q in px and q[1] <= 1}
    skin = {q for q, c in px.items() if c in 'oesW'}; skin |= {(x + a, y + b) for x, y in skin for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)) if px.get((x + a, y + b)) == 'k'} | {(x + a, y + b) for (x, y), c in px.items() if c == 'W' for a in range(-3, 4) for b in range(-2, 3)}
    on = {q: c for q, c in {**{q: c for q, c in on.items() if q not in px or raw.get(q) in 'rip'}, **over}.items() if q not in skin}; back = {q: c for q, c in ink(on).items() if q in on or q not in px}
    m['flung'] = 1; m['locks'] = None
    return Look(*(mir(p) if left else p for p in (px, {q: c for q, c in back.items() if q not in px}, {q: c for q, c in back.items() if q in px})))
def dress(h, fr, level):
    if fr.act == 'roll' and fr.roll and (fr.dir not in ('left', 'right') or 1 < fr.i < 6): return tumble(h, fr, level)
    V = view(fr); left = V == 'left'; V = 'right' if left else V; f = -1 if left else 1; px, part = (mir(fr.px), mir(fr.part)) if left else (dict(fr.px), fr.part)
    ax, ay = (-6 - fr.head[0] if left and fr.dir == 'left' else fr.head[0] + (5 if V == 'up' else 6)), fr.head[2] + 10
    if left: ax = -1 - fr.head[1] + 6
    if level > 3 + (h.t - h.mem.get('born', -99) < 6): px = {q: 'w' if c in 'rip' and (part.get(q) == 'cloth' or fr.act == 'roll') else c for q, c in px.items()}
    if level > 4 and V == 'right': px = {q: 'u' if part.get(q) == 'cloth' and q[1] > ay + 1 and q[0] > ax else c for q, c in px.items()}   # open at the throat: his tunic
    P = sway(h, V, level, ax, ay, f); K, on = locks(f'{V}{level}'); on = dict(on)
    if h.t - h.mem.get('born', -99) < 13 and level > 2:  # till the new ones have covered it he still wears what he had
        for root, r, row, o in locks(f'{V}{level - 1}')[0]:
            if level < 5: on.update(bent(o, r, r))
            else: lock(on, root, (root[0] + r[0] * .5, root[1] + r[1] * .5), (root[0] + r[0], root[1] + r[1]), o[0], o[1])
    F_ = fan(V, level)
    for i, ((root, r, row, o), p) in enumerate(zip(K, P)):
        G_ = grown(h, row); p = p[0] * G_, p[1] * G_
        if G_ < .12: continue
        if level < 4: on.update(bent(o, r, p)); continue
        w, t, b = o; n = math.hypot(*r); near_ = math.hypot(p[0] - r[0], p[1] - r[1]); a = .5 - min(.4, near_ * .08)
        if F_[i]: w *= 1 - .38 * up(h, F_[i][2])
        lock(on, root, (root[0] + r[0] * a + p[0] * (.5 - a) * .4 - b * r[1] / n * (-1 if r[0] else 1), root[1] + r[1] * a + p[1] * (.5 - a) * .4), (root[0] + p[0], root[1] + p[1]), w * min(1, .4 + .6 * G_), t)
    on = {(x + ax, y + ay): c for (x, y), c in on.items()}; back = {q: c.lower() for q, c in on.items() if c.isupper() and q not in px}; on = {q: c for q, c in on.items() if c.islower()}
    bare = lambda q: q not in px or part.get(q) not in ('face', 'hand') and (level < 4 or (V == 'up' and q[1] > ay - 5 or V == 'right' and q[0] < ax - 3 and q[1] > ay - 4 or q[1] >= ay))
    on = {q: c for q, c in on.items() if bare(q)}
    if level > 3 and V == 'down': on = {q: 'w' if q[1] == ay and abs(q[0] - ax + .5) < 4 else c for q, c in on.items()}      # dark under his chin: a ruff, no beard
    rim = {q: c for q, c in ink(on).items() if q in on or q not in px}; out = [px, ink(back), rim]
    return Look(*(mir(p) if left else p for p in out))
STRAND = dict(lies=('.rrr./rww.r', 'r.rrr/wrw..'), flies=('.rrr/rww.', 'rr../wwrr', 'rr./.wr/..r', 'rrr./.wwr'), last=('.rr/ww.', 'rr./.ww'))
def strand(kind, i): r = STRAND[kind][i % len(STRAND[kind])].split('/'); return Cell({(x - 1, y - len(r) + 1): c for y, l in enumerate(r) for x, c in enumerate(l) if c != '.'})
def shed(c, x, y, h0, vx, vu, seed=0):               # a red thread torn off him: thrown, caught by the air, sinks turning over, gone where it lands; only when he changes, never in a fight (red bits lying about are blood)
    t0 = c.t; drag = lambda k: (1 - .86 ** k) / .14
    at = lambda k: (x + vx * drag(k) + math.sin(k * .3 + seed) * 1.6 * min(1, k / 8), h0 + vu * drag(k) - .32 * max(0, k - 2)); down = next(k for k in range(3, 200) if at(k)[1] <= 0)
    def d(sc, t):
        k = t - t0
        if k < 0 or k > down + 4: return
        a, u = at(min(k, down)); sc.put(strand('last' if k > down + 1 else 'lies' if k >= down else 'flies', seed if k >= down else k // 4 + seed), a, y, lift=max(0, u), shadow=False, z=-.4 if k >= down else 0)
    c.each.append(d)
def live(c, h, level):
    m = h.mem; was = m.get('was'); m['was'] = h.act
    if was == 'roll' and h.act != 'roll': rises(h, 1, 3, 1, {2: 0, 3: .7, 4: .7, 5: 1}[level], 12)
    if h.act != 'idle': m['still'] = 0; return
    q = m['still'] = m.get('still', 0) + 1; every = {2: 999, 3: 96, 4: 80, 5: 62}[level]
    if q % every == every // 2: rises(h, 0, 2, 3, {3: .3, 4: .35, 5: .4}.get(level, 0), 10)      # a shiver runs down it
def struck(c, h, level, move):                       # it stands up while he winds up, is thrown with the blow and lies down after it
    a, b, r = LIGHT[move][1:4]; big = move in ('heavy', 'heavy2', 'l3'); go = (a + 1) // 2; m = h.mem; fx, fy = {'right': (1, 0), 'left': (1, 0), 'down': (0, 1), 'up': (0, -1)}[h.dir]
    high = (level > 2) * (1 if big else .4); rises(h, 0, go + (b // 2 + 3 if big else 0), .9 if big else .5, high, 7 if big else 5)
    p = {2: 4.5, 3: 4, 4: 5, 5: 6}[level] * (.55 if big and level > 2 else .7); m['kicks'] = [(h.t + go, fx * p, fy * p * .7 - (p * .35 if fx else 0), 1), (h.t + go + b // 2 + 3, -fx * p * .4, -p * .15, 1)]
def crawl(c, h, a0, n, wait=0, far=26):              # a red thread comes over the grass to him, in bows, and goes in under his cloth
    t0 = c.t + wait; x, y = h.x, h.y
    def d(sc, t):
        k = (t - t0) / n
        if not 0 <= k < 1.35: return
        px = {}
        for j in range(40):
            q = k - j * .008
            if 0 < q < 1: r = far * (1 - q) ** 1.3 + 3; a = a0 + q * 1.5 + math.sin(q * 14 + a0) * .16; X, Y = round(math.cos(a) * r), round(math.sin(a) * r * .55); px[X, Y] = 'r' if j < 32 else 'w'; px.setdefault((X, Y + 1), 'w')
        if px: sc.flat(Cell(px), x, y)
    c.each.append(d)
def rise(c, h, level):
    x = h.x; h.dir, h.act, h.arc = 'down', 'idle', None
    def new(slow=2): h.set_level(level); h.mem['born'] = h.t; h.mem['slow'] = slow
    if level == 2:                                   # a thread runs in to his scarf, he tugs it tight, its end is thrown over his shoulder and falls
        crawl(c, h, 2.6, 9); yield from h.stand(8); h.act, h.i = 'hurt', 0
        yield; yield; new(); h.mem['toss'] = 1; h.act = 'idle'; yield from h.stand(3); shed(c, x + 5, h.y + 1, 11, .6, .7, 1); yield from h.stand(9)
    elif level == 3:                                 # he shakes himself; the scarf bursts into locks
        crawl(c, h, .4, 9); crawl(c, h, 3.4, 9, 2); yield from h.stand(8); h.act, h.i = 'hurt', 0
        for k in range(9):
            h.x = x + (1 if k % 2 else -1) * (k < 8)
            if k == 3: new(3); rises(h, 3, 5, 1, .9, 9)
            if k == 5: h.act = 'idle'; [shed(c, x + s * 7, h.y + 1, 10, s * .8, .7, s + 2) for s in (-1, 1)]
            yield
        h.x = x; yield from h.stand(9)
    elif level == 4:                                 # he turns his back: the ruff runs on down the cape, row after row, and swings round with him
        yield from h.stand(3, 'right'); yield from h.stand(2, 'up'); [crawl(c, h, a, 7) for a in (.9, 2.3)]; yield from h.stand(4, 'up'); new(3); yield from h.stand(13, 'up'); rises(h, 0, 2, 1, .8, 9); [shed(c, x + s * 7, h.y + 1, 7, s * .8, .6, s + 2) for s in (-1, 1)]; yield from h.stand(4, 'left'); yield from h.stand(8, 'down')
    else:                                            # he crouches, threads come from all sides; he stands up in all of it, every row on end, and it lies down heavy
        h.act, h.i = 'roll', 0; [crawl(c, h, j * math.pi / 3 + .3, 9, j % 3 * 2, 30) for j in range(6)]
        for k in range(11): yield
        new(1); h.act = 'idle'; rises(h, 1, 9, 2, 1, 12); yield from h.stand(6); [shed(c, x + s * 7, h.y + (s > 0) + i, 9 + 3 * i, s * (.7 + .5 * i), .8 + .3 * i, i + s + 3) for i in range(2) for s in (-1, 1)]; yield from h.stand(18)
