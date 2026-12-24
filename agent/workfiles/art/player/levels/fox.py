# fox.py: The Red Fox (hood and pelt). 2 his scarf gets an edge of rust fur; 3 a fox's pelt round the shoulders, its brush on a cord at his belt;
# 4 a hood of his red cloth with a fur rim round his face; 5 the hood lies lower, under it the pelt down his back to the hem, pale at the flanks, the brush full, its tip white.
from him import *
def grid(top, text):                                 # drawn on him as he stands: column 0 is x -10, '.' leaves what is under it
    return {(x - 10, top + y): c for y, r in enumerate(text.strip('\n').split('\n')) for x, c in enumerate(r) if c != '.'}
def mir(px): return {(-1 - x, y): c for (x, y), c in px.items()}
def at(px, dx, dy): return {(x + dx, y + dy): c for (x, y), c in px.items()}
FUR = {                                              # rust: the hide u, its lit tufts o on their upper left, clefts and shade w; the ink is drawn anew round every pose
(2, 'down'): grid(-10, '''
...oo..........uu...
..ooourrrrrrrrrouu..
..oouuurrrrrrouuuw..
...uuwuuorruouuuw...
....wwuuuooouuww....
......wwuuuww.......'''),
(2, 'right'): grid(-11, '''
...oo...............
..ooourrrrr.........
..oouuuurrrr........
...uuuwuuoooo.......
....wwuuoouuuw......
......wwuuwwww......
........ww..........'''),
(2, 'up'): grid(-12, '''
......rrrrrrrr......
...ooorrrrrrrroou...
..ooouurrrrroouuuw..
...ouuuooooouuuuw...
..oouuuuuuuuuwuuuw..
...uwuuwuuuuwuuww...
.....wwkwuuwkww.....
........w..w........'''),
(3, 'down'): grid(-10, '''
..ooorrrrrrrrrroou..
.ooouuurrrrrrouuuuw.
..ouuuwurrruouuuww..
.oouuwuuukkoouuwuuw.
.ouuuuuwuk.ouuuuuww.
..uuwuuwk...uuuwuw..
..ouuwu.....uuuwuw..
...w..w......w.w....'''),
(3, 'right'): grid(-12, '''
...oo...............
..oooo..............
..oouuurrrrr........
...oouuuurrroo......
..ooouuwuuroouu.....
..oouuuuuooouuuw....
...ouuwuoouuuwuw....
....wuwuuwuuuww.....
.....www..wuww......'''),
(3, 'up'): grid(-12, '''
......rrrrrrrr......
..ooourrrrrrrroouu..
..oouuurrrrrroouuw..
...oouuuurruoouuuw..
..oouuwuuoouuuuuuw..
.ooouuuuoouuuwuuuuw.
..ouuuwuouuuuwuuww..
..uwuuuwuuuuwuuwuw..
...w.wuuuuuuuuww....
......wuuuuuww......
........wuuw........
.........ww.........'''),
(5, 'down'): grid(-10, '''
.oo..............uu.
.ooo............uuw.
.ooouu........uuuuw.
.oouuuuo....ouuuuuw.
..ouuuuo....ouuwuw..
..ouuwuo....ouuuuw..
.oouuuuo....owuuw...
.oouuwuo....ouuuw...
.ouuuuuo....ouuuw...
.ouuwuuo....ouuww...
..uwuuo......owu....
..w..w........w.....'''),
(5, 'right'): grid(-10, '''
.oo.................
.oouuuuuuuu.........
.ooouuuuuuuo........
.oouuuwuuuoo........
..ouuuuuuuoo........
..oouuuuwuoo........
..oouuwuuuo.........
.oouuuuwuoo.........
.ouuuwuuuoo.........
.oouuwuuuo..........
..uuwuuwuo..........
..w..uw.ww..........
.....w..............'''),
(5, 'up'): grid(-10, '''
.oo..............uw.
.ooouuuuuuuuuuuuuuw.
.eouuuuuuwwuuuuuuew.
..eouwuuuwwuuuwuuew.
..eouuuuuwwuuuuuuew.
..eouuwuuwwuuwuuuew.
..eouuuuwwwuuuuuuew.
.eoouuuuwwwwuuuuuew.
.eouuwuuwwwwuuwuuew.
.eouuuuuwwwuuuuuuew.
..eowuuwwuuwwuuwew..
...w.wuw.uw.wuw.w...
......w......w......'''),
}
def bare(g):                                         # only the filling: the ink is drawn anew round every pose
    return {q: c for q, c in g.items() if c != 'k' or all((q[0] + a, q[1] + b) in g for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))}
FUR = {q: bare(g) for q, g in FUR.items()}; FUR.update({(4, d): FUR[3, d] for d in ('down', 'right', 'up')})
HOOD = {                                             # 4: his red cloth against the back of his head, a thin rim of fur; 5: dropped to his shoulders, hair and face free, its red between his face and the pelt
(4, 'down'): grid(-16, '''
....r..........r....
....r..........r....
....r..........r....
....r..........r....
...rr..........rw...
..rrro........urww..
..rrroorrrrrruurrw..
..rrrrorrrrrrurrrw..
...wrrrrrrrrrrrrw...
.....wwrrrrrrww.....'''),
(5, 'down'): grid(-14, '''
....r..........r....
....r..........r....
...rr..........rw...
..rroo........uuww..
..rroourrrrrwuuwrw..
...rroorrrrrwuurw...
....wwrrrrrrrrww....'''),
(4, 'right'): grid(-15, '''
....oo..............
...rroo.............
...rrruo............
..rrrrruo...........
..rrrwrruu..........
.rrrrwrrruo.........
.rrrrwrrrruuw.......
.wrrrwrrrrrruw......
..wwrrrwwrrrrw......
....wwww.www........'''),
(5, 'right'): grid(-14, '''
...eoo..............
...reoo.............
...rrreoo...........
...rrrreoo..........
...rrrrwreoouu......
...wrrrwrrreoouw....
....wwrrrrrrrrrw....
......wwwwwww.......'''),
(4, 'up'): grid(-13, '''
.....rrrrrrrrww.....
...ooooouuuuuuuuw...
...rooouuuuuuuuww...
...rrrrrrrrrrrwrw...
....rrrrrrrrrwrw....
.....rrrrrrrwrw.....
......wrrrrwrw......
........wrww........'''),
(5, 'up'): grid(-13, '''
.....rrrrrrrrww.....
...eeoooouuuuuuuw...
...rroouuuuuuwwrw...
...rrrrrrrrrrrwrw...
....wrrrrrrrrwrw....
......wwrrrrww......'''),
}
HEAD = {'down': (-6, -20), 'right': (-6, -20), 'up': (-5, -20)}; NECK = {'down': (-1, -10), 'right': (-2, -10), 'up': (0, -11)}; HIP = {}
#            points, step, fattest, where it hangs from the neck and how it curls at rest (0 ahead, 90 down, 180 back)
TAIL = {3: (6, 1.75, 1.7), 4: (6, 1.75, 2.0), 5: (7, 1.5, 2.75)}; CORD = 2.2; SLIM = {'down': .82, 'right': 1, 'up': .9}
ROOT = {'down': (7, 5), 'right': (-3, 5), 'up': (4, 6)}
CURL = {3: dict(down=(84, 92), right=(128, 160), up=(92, 122)), 4: dict(down=(84, 92), right=(130, 164), up=(92, 126)), 5: dict(down=(84, 90), right=(118, 152), up=(92, 136))}
#            what the brush does in a blow: frame, where it points at its root, how far it curls on
WHIP = dict(l1=((0, 140, 10), (1, 118, -10), (2, 204, 6), (6, 196, -16), (11, 160, 20)), l2=((0, 196, 0), (1, 232, 10), (2, 164, 0), (7, 172, 8), (12, 166, 16)),
    l3=((0, 160, 10), (2, 110, -36), (4, 212, 0), (8, 206, -20), (13, 190, -30), (18, 162, 20)), heavy=((0, 150, 0), (5, 100, -46), (7, 212, 0), (12, 206, -24), (17, 168, 10)),
    heavy2=((0, 190, 20), (4, 112, -40), (6, 188, 0), (10, 186, 6), (13, 222, 12), (16, 230, 16), (20, 200, -20), (25, 166, 20)))
def view(fr):                                        # the whirl turns him through all four sides
    o = ('right', 'down', 'left', 'up'); return o[(o.index(fr.dir) + fr.i) % 4] if fr.act == 'spin' else fr.dir
def turn_to(a, b, k): return a + ((b - a + 180) % 360 - 180) * k
class Brush:                                         # it wants to lie in its curl, his way and his blows bend it, every point is later than the one before: the tip comes to rest last
    def __init__(s, n, seg): s.n, s.seg, s.q, s.old, s.root = n, seg, [[0, 0, 0, 0] for _ in range(n)], [], None
    def tick(s, x, y, a, b, floor, wag=lambda k: 0, stiff=1, long=1, cord=CORD):
        A = B = 0; P = [(0, 0)]; L = [cord] + [s.seg * long] * (s.n - 2)
        for i in range(1, s.n): k = (i - .5) / (s.n - 1); t = math.radians(a + ((b - a + 180) % 360 - 180) * k ** 1.2 + wag(k)); A += math.cos(t) * L[i - 1]; B += math.sin(t) * L[i - 1]; P.append((A, B))
        if s.root is None or math.hypot(x - s.root[0], y - s.root[1]) > 30: s.root = (x, y); [q.__setitem__(slice(0, 2), p) for q, p in zip(s.q, P)]
        dx, dy = x - s.root[0], y - s.root[1]; s.root = (x, y); s.old = [s.pts()] + s.old[:2]
        for i, (q, p) in enumerate(zip(s.q, P)):
            if not i: continue
            k = i / (s.n - 1); f = min(.9, lerp(.5, .2, k) * stiff); q[0] -= dx * k * .55; q[1] -= dy * k * .55
            q[2] = (q[2] + (p[0] - q[0]) * f) * .66; q[3] = (q[3] + (p[1] - q[1]) * f) * .66; q[0] += q[2]; q[1] += q[3]
        for a_, b_, l in zip(s.q, s.q[1:], L):
            d = math.hypot(b_[0] - a_[0], b_[1] - a_[1]) or 1; w = max(l * .8, min(l * 1.12, d)) / d; b_[0], b_[1] = a_[0] + (b_[0] - a_[0]) * w, min(floor - y, a_[1] + (b_[1] - a_[1]) * w)
    def pts(s): return [(s.root[0] + q[0], s.root[1] + q[1]) for q in s.q]
def cord(P, ox, oy, low):                            # what it hangs on, from the belt to its bound end
    (x0, y0), (x1, y1) = P[:2]; n = max(1, round(math.hypot(x1 - x0, y1 - y0) * 1.5)); return {(round(lerp(x0, x1, i / n) - ox), min(low, round(lerp(y0, y1, i / n) - oy))): 's' for i in range(n + 1)}
def fluff(P, level, ox, oy, low, big=1, tip=True):   # the brush over its points: thin root, fat past its middle, a slim point; lit from the upper left
    n, seg, R = TAIL[level]; R *= big; P = P[1:] if len(P) == n else P; n = len(P); N = (n - 1) * 6; out = {}; pale = {3: .86, 4: .84, 5: .74}[level]
    for j in range(N + 1):
        k = j / N; i = min(n - 2, j // 6); f = j / 6 - i; a, b = P[i], P[i + 1]; r = (R * (.26 + .74 * math.sin(min(1, k / .58) * math.pi / 2)) if k < .58 else R * (1 - ((k - .58) / .42) ** 1.35) + .35); cx, cy = lerp(a[0], b[0], f) - ox, min(lerp(a[1], b[1], f) - oy, low - r)
        for X in range(math.floor(cx - r), math.ceil(cx + r) + 1):
            for Y in range(math.floor(cy - r), math.ceil(cy + r) + 1):
                q = (X - cx) ** 2 + (Y - cy) ** 2
                if q <= r * r + .25 and q / max(.4, r * r) < out.get((X, Y), (99,))[0]: out[X, Y] = (q / max(.4, r * r), k, ((X - cx) * .75 + (Y - cy) * .66) / max(r, .8), j)
    px = {}
    for (X, Y), (_, k, s, j) in out.items():
        if Y > low: continue
        px[X, Y] = ('W' if level > 3 and s < .3 else 'e') if tip and k > pale else 'r' if tip and k < .13 else 'o' if s < (.02 if j % 7 < 4 else -.45) else 'u' if s < (.6 if j % 7 < 5 else .3) else 'w'
    return px
def smear(B, h, f):                                  # flung, its outer half leaves a torn bow of fur where it came through, two frames long
    C = [[(x - h.x, y - h.y + h.lift) for x, y in p] for p in (B.old[1], B.old[0], B.pts())]; out = {}
    for j, (p, q) in enumerate(zip(C, C[1:])):
        d = math.hypot(q[-1][0] - p[-1][0], q[-1][1] - p[-1][1])
        if not 3 < d < 22: continue
        for i in range(30):
            k = .5 + .5 * i / 29; z = k * (len(p) - 1); a = min(len(p) - 2, int(z)); at = lambda c: (lerp(c[a][0], c[a + 1][0], z - a), lerp(c[a][1], c[a + 1][1], z - a)); (x0, y0), (x1, y1) = at(p), at(q)
            for m in range(round(d * 2)):
                w = m / d / 2; X, Y = round(lerp(x0, x1, w)), round(lerp(y0, y1, w))
                if Y < h.lift and (j or k * 2 - 1 > .85 - w * .7): out[X if f > 0 else -1 - X, Y] = ('e' if k > .92 else 'o' if k > .68 else 'u') if j else 'u'
    return out
def mood(h, fr):                                     # once a frame: the pelt's own spring (s aside, g down, up it bristles)
    m = h.mem; ny = fr.neck[1] - h.lift
    if m.get('now') == h.t: return
    m['now'] = h.t; s, v = m.get('s', (0, 0)); v = (v + (max(-4.5, min(4.5, -h.vx * 1.25)) - s) * .3) * .7; m['s'] = (s + v, v)
    g, u = m.get('g', (0, 0)); u = (u + max(-2, min(2, (m.get('ny', ny) - ny) * .7)) - g * .4) * .62; m['g'] = (max(-2, min(2, g + u)), u); m['ny'] = ny
    m['up'] = max(0, m.get('up', 0) - .14)
def aim(h, fr, level, v):                            # where the brush wants to point now: root angle, end angle, wag, stiffness; right facing, mirrored by who calls
    a, b = CURL[level]['right' if v == 'left' else v]; m = h.mem; f = -1 if v == 'left' else 1; sp = math.hypot(h.vx, h.vy); k = min(1, sp / 3.2); side = v in ('left', 'right'); t = h.t + h.phase0 * 5
    if v == 'left': a, b = 180 - a, 180 - b
    W = m.get('whip')
    if W:
        K = WHIP.get(W[0], WHIP['l1']); n = h.t - W[1]
        if n > K[-1][0] + 2: m['whip'] = None
        else:
            q = [e for e in K if e[0] <= n][-1]; z = next((e for e in K if e[0] > n), q); w = 0 if z is q else (n - q[0] + 1) / (z[0] - q[0]); A, C = turn_to(q[1], z[1], w), lerp(q[2], z[2], w)
            if side: return (A, A + C, None, 2.2) if f > 0 else (180 - A, 180 - A - C, None, 2.2)
            return (90 + (A - 160) * .7, 90 + (A - 160 + C) * .8, None, 2)
    if k > .15:
        if side: way = (186 if f > 0 else -6); wag = lambda i: math.sin(t * .52 - i * 3.2) * (10 + 26 * i) * k * f; return turn_to(a, way - 14 * f, k), turn_to(b, way + 10 * f, k), wag, 1.1
        wag = lambda i: math.sin(t * .4 - i * 2.4) * ((8 + 24 * i) if v == 'down' else (14 + 34 * i)) * k; return (lerp(a, -12, min(1, k * 1.3)), lerp(b, -84, min(1, k * 1.3)), wag, 1.1) if v == 'down' else (lerp(a, 90, k), lerp(b, 90, k), wag, 1.1)
    c = t % 76; flick = 46 * math.sin((c - 50) / 14 * math.pi * 2) * (1 - (c - 50) / 14) if 50 <= c < 64 else 0; d = f if side else 1
    return a, b, lambda i: (math.sin(t * .085 - i * 1.6) * 13 * i + flick * i * i) * d, .8
def brush(h, fr, level, v, big=1):
    n, seg, _ = TAIL[level]; m = h.mem; B = m.setdefault('brush', Brush(n, seg)); V = 'right' if v == 'left' else v; x, y = ROOT[V]; nx, ny = fr.neck; nx = -1 - nx if v == 'left' else nx; hx = hip(fr, v)
    x = nx + x + hx * .6; x = -1 - x if v == 'left' else x; y = min(ny + y, fr.feet - 5); oy = h.y - h.lift
    if m.get('seen') != h.t: m['seen'] = h.t; a, b, wag, stiff = aim(h, fr, level, v); B.tick(h.x + x, oy + y, a, b, h.y - .6, wag or (lambda k: 0), stiff, (big if not m.get('whip') else 1.66) * ((1 if m.get('whip') else .85 - .13 * min(1, math.hypot(h.vx, h.vy) / 3)) if V == 'down' else 1))
    return B, {**cord(B.pts(), h.x, oy, h.lift - 1), **fluff(B.pts(), level, h.x, oy, h.lift - 1, big * SLIM[V])}
def hip(fr, v):                                      # how far his hips stand before or behind his neck, against how he stands at rest; right facing
    f = -1 if v == 'left' else 1; q = [x if f > 0 else -1 - x for (x, y), a in fr.part.items() if a in ('tunic', 'leg') and y > fr.feet - 7]; n = fr.neck[0] if f > 0 else -1 - fr.neck[0]; V = 'right' if v == 'left' else v
    return max(-4, min(4, (sum(q) / len(q) if q else n) - n - {'right': 1.6, 'down': .6, 'up': 0}[V])) if fr.act != 'idle' else 0
def belt(fr, v, px, part, lay):                      # a rope round his middle, over hide and tunic, from 3 on: the brush is tied to it, he did not grow it
    y = min(fr.neck[1] + (6 if v == 'up' else 5), fr.feet - 5); no = ('hand', 'face', 'hair'); row = [x for (x, b), c in {**px, **lay}.items() if b == y and c != 'k' and part.get((x, b)) not in no]
    if not row: return {}
    lo, hi = min(row), max(row); return {**{(x, y + 1): 'w' for x in range(lo + 1, hi) if lay.get((x, y + 1), 'k') != 'k'}, **{(x, y): 'u' if (x - lo) % 5 == 3 else 's' for x in range(lo, hi + 1) if part.get((x, y)) not in no}}
def hung(g, h, fr, v, amt=1, reach=1.0):             # the pelt in any pose: from neck to hip along his lean, its lower half late, never past the ground; row by row, no row torn
    m = h.mem; V = 'right' if v == 'left' else v; f = -1 if v == 'left' else 1; ax, ay = NECK[V]; nx, ny = fr.neck; nx = -1 - nx if f < 0 else nx
    ys = [y for _, y in g]; y0, y1 = min(ys), max(ys); s, bris = m.get('s', (0, 0))[0] * f, m.get('up', 0); sag = m.get('g', (0, 0))[0]; H = y1 - ay; low = fr.feet; sp = min(1, math.hypot(h.vx, h.vy) / 3.2); L = hip(fr, v) if V == 'right' else hip(fr, v) * .5
    room = max(3, min(H, low - ny)); room = max(3, round(min(low - ny, room * (1 - (.3 if V == 'right' else .16) * sp) + sag * (y1 - ay) / 11))); out = {}
    for Y in range(y0 - ay, room + 1):
        y = Y if Y <= 0 else round(Y * H / room); k = max(0, Y / max(1, room)); d = L * k + s * amt * k ** 1.3 + (math.sin(h.t * .55 - k * 3.4) * 1.1 * k * sp if amt else 0)
        if k > reach: continue
        row = {x: c for (x, b), c in g.items() if b == y + ay}
        if not row: continue
        lo, hi = min(row), max(row)
        for x, c in row.items(): out[round(x - ax + nx + d), Y + ny] = c
        if bris > .15 and Y % 3 != 1:                # it bristles: its tufts a px longer at the sides, every third two
            for q in range(1, 1 + min(2 if Y % 3 == 2 else 1, round(bris * 1.6))): out[round(lo - ax + nx + d) - q, Y + ny + (q > 1)] = 'o' if V != 'right' or Y % 2 else 'u'; V != 'right' and out.__setitem__((round(hi - ax + nx + d) + q, Y + ny + (q > 1)), 'u' if Y % 2 else 'w')
    return out
BACK_AT = (180, 180, 250, 340, 30, 165, 180, 180, 180)  # in the roll: where his back is, frame by frame; clockwise, right facing
COVER = {'down': ((-.2, .5), (-.05, .75), (.1, .95), (.3, 1.1), (.55, 1.15), (.6, 1.1), (-.12, .5)), 'up': ((-.2, .4), (-.2, .3), (.5, 1.15), (.35, 1.1), (.15, 1), (-.05, .85), (-.15, .6))}  # rolling at us or away: what part of him, top to bottom, the pelt covers
@functools.lru_cache(maxsize=None)
def upright(dir, i):                                 # dive and rise of the sideways roll: he still has a neck, the pelt hangs on it as ever
    o = frame('roll', dir, 0); g = copy.copy(o if i == 7 else frame('roll', dir, i)); g.i = i; g.roll = False
    if i == 7: return g
    f = -1 if dir == 'left' else 1; g.neck = (o.neck[0] + f, o.neck[1]); a = o.head; g.head = (a[0] + f, a[1] + f, a[2] + 1, a[3] + 1); g.part = {(x, y): 'ink' if c == 'k' else ('face' if c in 'oeWs' else 'hair') if y < g.neck[1] else 'cloth' if c in 'rip' else 'hand' if c in 'oes' else 'leg' if y > g.feet - 4 else 'tunic' for (x, y), c in g.px.items()}; return g
TUFT = ('uoouuw', 'uouuuw', 'wuuuww'); RUST = {'r': 'u', 'i': 'u', 'p': 'w'}
#            the ball: where the brush lies round it, from his belt to its tip, then the red of cape or hood that shows beside it; right facing
WRAP = {('right', 2): ((-9, -4), (-10, -10), (-6, -15), (0, -15), (4, -13)), ('right', 3): ((-1, -18), (5, -18), (9, -13), (9, -6), (6, -1)),
    ('right', 4): ((7, -13), (9, -8), (8, -3), (3, 0), (-2, 0)), ('right', 5): ((-5, 0), (-10, -2), (-10, -8), (-7, -13), (-3, -15)),
    ('down', 1): ((2, -14), (5, -17), (4, -20), (0, -21)), ('down', 2): ((3, -12), (6, -15), (9, -13), (10, -8)), ('down', 3): ((4, -14), (9, -12), (10, -7), (8, -2), (3, 0)), ('down', 4): ((9, -12), (10, -7), (8, -2), (3, 0), (-2, 0)),
    ('down', 5): ((9, -10), (10, -5), (7, -1), (1, 0)), ('down', 6): ((4, -5), (7, -4), (9, -6), (9, -10)), ('down', 7): ((4, -5), (7, -4), (9, -5), (9, -8)),
    ('up', 1): ((4, -7), (8, -5), (10, -8), (9, -13)), ('up', 2): ((4, -4), (9, -4), (11, -8), (9, -13)), ('up', 3): ((3, -2), (8, -3), (10, -8), (8, -14)), ('up', 4): ((0, -1), (6, -1), (10, -4), (9, -11)),
    ('up', 5): ((-2, 0), (5, 0), (9, -4), (10, -9), (9, -14)), ('up', 6): ((-3, 0), (4, 0), (9, -3), (9, -8), (5, -11)), ('up', 7): ((7, -9), (9, -5), (7, -1), (1, 0))}
REDS = {('down', 1): (-7, 6, -9), ('down', 2): (-6, 5, -6), ('up', 6): (-6, 7, -8), ('up', 7): (-6, 7, -7)}
def along(P, n):                                     # n points at even steps on a bent line
    D = [0]; [D.append(D[-1] + math.hypot(b[0] - a[0], b[1] - a[1])) for a, b in zip(P, P[1:])]; out = []
    for i in range(n): t = D[-1] * i / (n - 1); j = next((j for j in range(len(P) - 2, 0, -1) if D[j] <= t), 0); k = (t - D[j]) / (D[j + 1] - D[j]); out.append((lerp(P[j][0], P[j + 1][0], k), lerp(P[j][1], P[j + 1][1], k)))
    return out
def balled(h, fr, level):                            # from 3 on: hair, face and red stay seen in the ball, the brush lies close round it and turns with it
    f = -1 if fr.dir == 'left' else 1; V = 'right' if f < 0 else fr.dir; px = dict(fr.px if f > 0 else mir(fr.px)); n, seg, _ = TAIL[level]; W = along(WRAP[V, fr.i], n - 1); limb = {q for q, c in px.items() if c in 'oeWs'}
    B = h.mem.setdefault('brush', Brush(n, seg)); w = [(x if f > 0 else -1 - x, min(y, -1)) for x, y in [W[0]] + W]; x0, y0 = w[0]
    if h.mem.get('seen') != h.t: h.mem['seen'] = h.t; B.old = [B.pts()] + B.old[:2] if B.root else []; B.root = (h.x + x0, h.y - h.lift + y0); B.q = [[x - x0, y - y0, 0, 0] for x, y in w]
    if (V, fr.i) in REDS:
        a, b, y = REDS[V, fr.i]
        for x in range(a, b + 1): px.update({(x, y + j): c for j, c in ((0, 'r' if x < b - 2 else 'w'), (1, 'w' if x > b - 4 or level < 4 else 'r')) if (x, y + j) in px and (x, y + j) not in limb})
    q = ink(fluff([(0, 0)] + W, level, 0, 0, 0)); front = {p: c for p, c in q.items() if p[1] <= 1 and p not in limb and not (c == 'k' and p in px and px[p] == 'k')}
    back = {} if (V, fr.i) not in (('down', 1), ('down', 2), ('down', 6), ('down', 7)) else front; front = {} if back else front
    return Look(*(mir(p) if f < 0 else p for p in (px, back, front)))
def tumbled(h, fr, level):                           # he is a ball: the pelt goes round with him, tufts out, the hood between it and his hair, the brush flung round behind the spin
    f = -1 if fr.dir == 'left' else 1; side = fr.dir in ('left', 'right'); px = fr.px if f > 0 else mir(fr.px); cx = sum(x for x, _ in px) / len(px); cy = sum(y for _, y in px) / len(px); thick = (0, 0, 1.2, 1.9, 2.1, 2.7)[level]; out = {}
    behind = {}; body = {q: RUST.get(c, c) for q, c in px.items()} if level > 2 else dict(px); n, seg, _ = TAIL.get(level, (0, 0, 0)); limb = lambda q: px.get(q) in ('o', 'e', 'W', 's')
    if side:
        th = BACK_AT[fr.i]; wide = (0, 0, 44, 66, 72, 86)[level]; edge = {}
        for (x, y) in px: a = round(math.degrees(math.atan2(y - cy, x - cx)) / 12) % 30; edge[a] = max(edge.get(a, 0), math.hypot(x - cx, y - cy))
        mid = lambda t: edge.get(round(t / 12) % 30, 7)
        for x in range(-18, 19):
            for y in range(-26, 2):
                r = math.hypot(x - cx, y - cy); t = math.degrees(math.atan2(y - cy, x - cx)); u = (t - th + 180) % 360 - 180
                if abs(u) > wide + (26 if level > 3 else 0) or u < -wide: continue
                E = min(10.5, (mid(t) + mid(t - 12) + mid(t + 12)) / 3); tuft = ((u + 200) % 30) / 30; top = E - .4 + thick * (.5 + .85 * tuft if abs(u) < wide * .85 else .3)
                if r > top or r < E - 2.6 - thick * .5 or limb((x, y)): continue
                l = (x - cx) * -.6 + (y - cy) * -.8; hood = level > 3 and u > wide - 14; d = r - E
                out[x, y] = ('r' if l > -4 else 'w') if hood else 'w' if tuft < .16 and d > -2.4 else 'o' if l > 0 and tuft > .42 and d > -.9 or l > 4 and tuft > .66 else 'u' if l > -5.5 or tuft > .7 else 'w'
        t = th - wide * .8; q = min(9.5, mid(t)) - .5; x, y = cx + math.cos(math.radians(t)) * q, cy + math.sin(math.radians(t)) * q; a, b = t - 40, t - 150
    else:
        ya, yb = COVER[fr.dir][fr.i - 1]; y0, y1 = min(y for _, y in px), max(y for _, y in px); H = y1 - y0; ya, yb = round(y0 + H * ya), min(1, round(y0 + H * yb)); head_low = fr.i < 4 if fr.dir == 'down' else fr.i > 5
        wide = {y: (min(x for x, b in px if b == y), max(x for x, b in px if b == y)) for y in range(y0, y1 + 1)}
        for y in range(ya, yb + 1):
            lo, hi = wide[max(y0, min(y1, y))]; over_ = max(0, y0 - y, y - y1); g = round(thick * .6) + ((y - ya) % 3 == 1) - over_ * 2; end = yb - y if head_low else y - ya
            for x in range(lo + 1 - g, hi + g):
                if limb((x, y)): continue
                k = (x - lo) / max(1, hi - lo); z = (y - ya) % 3; tuft = (x + (y - ya) // 3 % 2 * 3) % 6
                out[x, y] = ('w' if k > .75 or tuft == 4 and end else 'r') if level > 3 and end < 2 else TUFT[z][tuft] if k < .5 else {'o': 'u'}.get(TUFT[z][tuft], TUFT[z][tuft]) if k < .82 else 'w'
        x, y, a, b = cx - 4 if fr.dir == 'down' else cx + 4, cy + (-1 if fr.dir == 'down' else 2), 215 if fr.dir == 'down' else 70, 350 if fr.dir == 'down' else 190
    front = {q: c for q, c in ink(out).items() if c != 'k' or not limb(q)}
    if level > 2:
        B = h.mem.setdefault('brush', Brush(n, seg))
        if f < 0: x, a, b = -1 - x, 180 - a, 180 - b
        if h.mem.get('seen') != h.t: h.mem['seen'] = h.t; B.tick(h.x + x, h.y - h.lift + y, a, b, h.y - .6, stiff=1.5)
        q = ink(fluff(B.pts(), level, h.x, h.y - h.lift, h.lift - 1)); q = q if f > 0 else mir(q)
        if side: front = {**q, **front}
        else: behind = {b: c for b, c in q.items() if b[1] <= 1}
    front = {q: c for q, c in front.items() if q[1] <= 1}
    return Look(*(mir(p) if f < 0 else p for p in (body, behind, front)))
def dress(h, fr, level):                             # by night the white tip of the brush is a dull brown, never blue
    q = worn(h, fr, level)
    if h.c.sc.night: over = {**q.behind, **q.body, **q.front}; q.glow = {**q.glow, **{p: 'u' for d in (q.behind, q.front) for p, c in d.items() if c == 'W' and over[p] == 'W' and (d is q.front or p not in q.body and p not in q.front)}}
    return q
def worn(h, fr, level):
    mood(h, fr)
    if fr.roll and fr.dir in ('left', 'right') and fr.i in (1, 6, 7): fr = upright(fr.dir, fr.i)
    if fr.roll: return balled(h, fr, level) if level > 2 else tumbled(h, fr, level)
    v = view(fr); V = 'right' if v == 'left' else v; f = -1 if v == 'left' else 1; m = h.mem; px, part = (mir(fr.px), mir(fr.part)) if f < 0 else (fr.px, fr.part); K = m.get('grow', 1); front = {}; behind = {}
    skin = {q for q, a in part.items() if a in ('hand', 'face')}; hair = {q for q, a in part.items() if a == 'hair'}
    fur = hung(FUR[level, V], h, fr, v, .5 if level < 3 else 1, K); lay = ink(fur); ny = fr.neck[1]
    lay = {q: c for q, c in lay.items() if q in fur or not (q in skin or q in hair and q[1] < ny)}; lay = {q: c for q, c in lay.items() if not (q in skin and (q[1] >= ny or V == 'right'))}
    if V == 'right':                                 # from the side the pelt lies on his back: arm, tunic and legs stay his own, an ink edge between
        own = {q for q, a in part.items() if a in ('tunic', 'leg', 'hand') and q[1] > ny + (3 if level > 4 else 5)}; keep = {q: c for q, c in lay.items() if q not in own}
        lay = {**keep, **{q: 'k' for q in own if lay.get(q, 'k') != 'k' and any(keep.get((q[0] + a, q[1] + b), 'k') != 'k' for a, b in ((-1, 0), (0, -1)))}}
    tail = {}
    if level > 2:
        big = m.get('fat', 1) * (1 + ((.2, .2, .08)[level - 3] if V == 'right' else .1) * min(1, max(math.hypot(h.vx, h.vy) / 3.4, m.get('whip') is not None))); B, t = brush(h, fr, level, v, big); tail = ink(t) if f > 0 else mir(ink(t)); tail = {q: c for q, c in tail.items() if q not in skin}
    hood = {}
    if level > 3 and m.get('low', 0) > -5:
        a = fr.head; hx, hy = HEAD[V]; x0 = -1 - a[1] if f < 0 else a[0]; g = at(HOOD[level, V], x0 - hx, a[2] - hy - m.get('low', 0)); s = m.get('s', (0, 0))[0] * f
        if V == 'right': g = {(x + round(s * .28 * max(0, min(1, (-6 - (x - x0)) / -9 + .2))), y): c for (x, y), c in g.items()}
        hood = ink(g); hood = {q: c for q, c in hood.items() if q in g or q not in skin and not (q in hair and V != 'right')}; hood = {q: c for q, c in hood.items() if px.get(q) != 'W' and part.get(q) != 'hand'}
    if level > 2: lay.update(belt(fr, V, px, part, lay))
    if V == 'right': front = {**lay, **hood}; behind = tail
    elif V == 'down': front = {**lay, **({q: c for q, c in tail.items() if q[0] > fr.neck[0] + 4 and q[1] > ny + 5} if level > 4 else {}), **hood}; behind = tail      # from the front it hangs behind his leg, at 5 over the edge of the long hide
    else: front = {**lay, **tail, **hood}
    if V == 'right' and level > 2:
        front.update({q: c for q, c in tail.items() if q[0] <= fr_x(fr, f) and q[1] > ny + (-9 if m.get('whip') else 3)})
    if level > 2 and m.get('whip') and len(B.old) > 1: behind = {**smear(B, h, f), **behind}
    if f < 0: front, behind = mir(front), mir(behind)
    return Look({q: 'w' if level > 4 and c == 'u' and fr.part.get(q) == 'tunic' else c for q, c in fr.px.items()}, behind, front)      # 5: a dark coat under the pelt, so the man is seen in it
def fr_x(fr, f): return (fr.neck[0] if f > 0 else -1 - fr.neck[0]) - 2      # the brush lies over the pelt behind his hip, under it before it
class Tuft(Piece):                                   # a lock of loose hair: thrown, soon slowed by the air, rocks down, lies, thins out in 8 frames
    def __init__(s, *a, **k): super().__init__(*a, **k); s.swing = random.random() * 6
    def step(s):
        if not s.down: s.vx *= .9; s.vy *= .9; s.vu = max(-.8, s.vu * .93); s.x += math.sin(s.t * .3 + s.swing) * .5
        super().step()
    def draw(s, sc):
        if s.lie > 8 or s.t <= s.wait: return
        a = s.px[1 if s.down else int(s.t * .16 + s.swing) % 2]; m = 1 if math.sin(s.swing) > 0 else -1; low = max(y for _, y in a)
        sc.put(Cell({(x * m, y - low): 'w' if s.lie > 5 else c for (x, y), c in a.items() if s.lie < 4 or x > (s.lie - 4) // 2}), s.x, s.y, lift=s.up, shadow=False, z=s.z)
def lock(*rows): return {(x, y): c for y, r in enumerate(rows) for x, c in enumerate(r) if c != '.'}
LOCKS = ((lock('.oou', 'ouw.', 'uw..'), lock('oou.', 'wuuw')), (lock('oo..', 'uou.', '.wuw'), lock('.oou', 'uuww')), (lock('.oo', 'ouw', 'uw.'), lock('ooou', '.uww')))
def tufts(c, x, y, up, n, power=1.2, way=0, wide=360, lift=.9):
    for i in range(n): a = math.radians(way + ((i + .5) / n - .5) * wide + random.uniform(-18, 18)); v = power * random.uniform(.6, 1.3); c.pieces.append(Tuft(LOCKS[(i + c.t) % 3], x + random.uniform(-3, 3), y + random.uniform(-1, 2), max(1, up + random.uniform(-3, 3)), math.cos(a) * v, math.sin(a) * v * .4, lift * random.uniform(.6, 1.4), g=.09, rest=8, bounce=0, z=-2))
def swept(c, x, y, r, a, b, life=40, wide=2.6):      # the brush has gone through the grass: a bent streak, laid dark, torn at its thin end, gone after 40 frames
    t0 = c.t; seed = random.randrange(999); px = {}
    for i in range(120):
        k = i / 119; t = math.radians(lerp(a, b, k)); w = wide * math.sin(min(1, k * 1.15 + .12) * math.pi) ** .7
        for j in range(-8, 9): q = (round(math.cos(t) * (r + j / 8 * w)), round(math.sin(t) * (r * .3 + j / 8 * w * .5))); px[q] = max(px.get(q, 0), 1 - abs(j / 8) * .55 - soft(*q, seed) * .75)
    def d(sc, t):
        k = (t - t0) / life
        if k < 1: sc.flat(Cell({q: 'w' if e > .8 and k < .4 else 'g' for q, e in px.items() if e > .22 + k * .7}), x, y)
    c.each.append(d)
def live(c, h, level):                                # at rest the brush flicks (aim); at 5 a lock comes loose with it
    if level > 4 and h.act == 'idle' and (h.t + h.phase0 * 5) % 76 == 60: tufts(c, h.x + {'right': -9, 'left': 9, 'down': 8, 'up': -8}[h.dir], h.y, 5, 1, .8, 180 if h.dir in ('right', 'up') else 0, 60, .7)
def step(c, h, level, run):
    if level < 3 or not run: return
    b = {'right': -1, 'left': 1}.get(h.dir, 0); k = h.mem['foot'] = (h.mem.get('foot', 0) + 1) % 4; x = h.x + b * 9; y = h.y + (0 if b else -3 if h.dir == 'down' else 3)
    if k == 1: tufts(c, x, y, 6, 1, .5, 180 if b < 0 else 0, 60, .7)
    if level == 5 and k % 2 == 0: c.burst('turf', x + b * 5, y, 1, 3, 1.1, 180 if b < 0 else 0 if b else 90, 90, lift=1.0, shape='leaf', rest=12, glow=False)
def rolled(c, h, level):
    tufts(c, h.x, h.y, 8, (0, 0, 1, 1, 1, 2)[level], 1.2); f = h.f
    def later(sc, t, t0=c.t):
        if t == t0 + 9 and level > 3: swept(c, h.x - f * 4, h.y - 2, 11 + level, *((200, 60) if f > 0 else (-20, 120)), wide=1 + .4 * level)
    c.each.append(later)
def struck(c, h, level, move): h.mem['whip'] = (move, h.t)
def landed(c, h, level, move, foe):
    big = move in ('l3', 'heavy', 'heavy2'); h.mem['up'] = 1 + .5 * big; f = h.f
    tufts(c, h.x - f * 5, h.y, 9, (0, 0, 0, 0, 0, 1)[level] + big, 1.1, 180 if f > 0 else 0, 130, 1.1)
    if big and level > 3: swept(c, h.x - f * 2, h.y - 2, 12 + 2 * level, *((175, 50) if f > 0 else (5, 130)), wide=1 + .4 * level); c.dust(h.x - f * 14, h.y, 2 + level - 3, -f)
def coil(h, level, st):                              # a brush that runs round him: st a (where its tip is, degrees), y (height), r (how wide), big, len (degrees)
    n = TAIL[level][0]
    def half(front):
        def g(sc, m):
            if st.get('off'): return
            P = [(math.cos(t) * st['r'], -st['y'] + math.sin(t) * st['r'] * .36) for t in (math.radians(st['a'] - st['len'] * (1 - i / (n - 1))) for i in range(n))]; px = ink(fluff(P, level, 0, 0, 0, st['big']))
            px = {q: c for q, c in px.items() if (q[1] > -st['y'] - 1) == front}; px and sc.put(Cell(px), m.x, m.y, shadow=False, z=.9 if front else .1)
        return g
    return [half(True), half(False)]
def soft_(k): return k * k * (3 - 2 * k)
def turned(h, i): h.act, h.i = 'spin', i % 4
def rise(c, h, level): h.dir = 'down'; yield from {2: rise2, 3: rise3, 4: rise4, 5: rise5}[level](c, h)
def rise2(c, h):                                     # loose hair comes out of the grass, winds in round his neck, and is a collar; it bristles once
    R = [(random.uniform(0, 360), random.uniform(20, 28), i % 3, i * .8) for i in range(9)]; st = {'t': 0}
    def g(sc, m):
        for a, r, j, w in R:
            k = (st['t'] - w) / 9
            if 0 <= k < 1: e = soft_(k); t = math.radians(a + 170 * e); q = LOCKS[j][int(st['t'] * .3 + w) % 2]; sc.put(Cell(q), m.x + math.cos(t) * lerp(r, 5, e) - 1, m.y + math.sin(t) * lerp(r, 5, e) * .45, lift=lerp(0, 11, e) + 5 * math.sin(k * math.pi), shadow=False, z=.6 if math.sin(t) > 0 else -.4)
    h.over.append(g)
    for k in range(11): st['t'] = k; h.act, h.i = 'idle', 0; yield
    h.set_level(2); h.mem['grow'] = .3
    for k in range(5): st['t'] = 11 + k; h.mem['grow'] = min(1, .3 + .18 * k); yield
    h.over.remove(g); h.mem['grow'] = 1; h.mem['up'] = 1.6; tufts(c, h.x, h.y, 11, 2, 1.2, 0, 360); yield from h.stand(4)
def rise3(c, h):                                     # a brush runs a ring round his feet, climbs him as he turns with it, and is the pelt; its end drops out last and bobs
    st = dict(a=250, y=9, r=2, big=.6, len=10); C = coil(h, 4, st); h.over += C
    for k in range(13):
        q = k / 12; e = soft_(q); o = soft_(min(1, k / 4)); st.update(a=250 + 480 * q ** 1.1, y=lerp(9, 1 + 10 * e, o), r=lerp(2, lerp(17, 9, e), o), big=lerp(.6, 1.1, o), len=min(200, 10 + 38 * k)); k > 2 and turned(h, (k - 3) // 2)
        if k in (1, 4): tufts(c, h.x, h.y, 3, 1, 1.4); [c.burst('turf', h.x + 15 * f, h.y + 1, 1, 2, 1.2, 0 if f > 0 else 180, 90, lift=1.2, shape='leaf', rest=12, glow=False) for f in (-1, 1)]
        yield
    [h.over.remove(g) for g in C]; h.set_level(3); h.act, h.i = 'idle', 0; h.mem['up'] = 1.6; c.jolt = 2; tufts(c, h.x, h.y, 10, 2, 1.4, 0, 180)
    for f in (.25, .5, .9, 1.25, 1.12, .96, 1): h.mem['fat'] = f; yield
def rise4(c, h):                                     # he bends, takes hold behind him, and draws the red hood up against his head; it falls a little back
    h.set_level(4); h.mem['low'] = -7
    for k in range(4): h.act, h.i = 'cleave', 3 if k < 2 else 2; yield
    for k in range(6): h.mem['low'] = round(lerp(-5, 1, soft_((k + 1) / 6))); h.act, h.i = ('cleave', 2 if k < 2 else 3) if k < 4 else ('idle', 0); yield
    h.mem['up'] = 1.5; tufts(c, h.x, h.y, 14, 2, 1.3, 0, 360); c.dust(h.x - 6, h.y, 3, -1); c.dust(h.x + 6, h.y, 3, 1); h.mem['whip'] = ('l1', h.t)
    for y in (1, 1, 0, -1, -1, 0): h.mem['low'] = y; yield
def rise5(c, h):                                     # down on his heels; the great brush sweeps the grass flat round him, twice, and closes over him; he stands up in it and shakes it out
    st = dict(a=250, y=9, r=2, big=.6, len=10); C = coil(h, 5, st); h.over += C
    for k in range(14):
        q = k / 13; e = soft_(max(0, (q - .45) / .55)); o = soft_(min(1, k / 4)); st.update(a=250 + 560 * q ** 1.15, y=lerp(9, 1 + 6 * e, o), r=lerp(2, lerp(20, 8, e), o), big=lerp(.6, lerp(.9, 1.5, q), o), len=min(230, 10 + 34 * k)); h.act, h.i = 'cleave', 3 if k < 2 else 2
        if k in (4, 7): swept(c, h.x, h.y - 1, 18, 180 * (k == 7), 180 * (k == 7) + 190, 44, 3.4)
        if k in (3, 5, 7): [c.burst('turf', h.x + 20 * f, h.y + 1, 1, 2, 1.6, 0 if f > 0 else 180, 90, lift=1.4, shape='leaf', rest=14, glow=False) for f in (-1, 1)]
        yield
    [h.over.remove(g) for g in C]; h.set_level(5); h.act, h.i = 'idle', 0; h.mem['up'] = 2.6; c.jolt = 4; tufts(c, h.x, h.y, 12, 3, 1.9, 0, 360, 1.3); [c.dust(h.x + 8 * f, h.y, 6, f) for f in (-1, 1)]
    for j, f in enumerate((1.5, 1.4, 1.2, .95, .95, 1.05, 1, 1)):
        h.mem['fat'] = f; h.mem['s'] = ((3, -3, 2, -2, 1, -1, 0, 0)[j], 0); j == 1 and h.mem.update(whip=('heavy', h.t)); yield
PASSIVES = {}
