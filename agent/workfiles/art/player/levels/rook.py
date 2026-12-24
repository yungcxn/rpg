# rook.py: The Rook: black feathers under his red scarf, a row more a level, they fall off him and never quite run out.
# 2 a few feathers under the scarf; 3 a closed mantle on the shoulders; 4 the cape's hem in feathers, a red band between; 5 black from neck to hem, feathers in his hair, a long red end on it.
from him import *
N4 = ((1, 0), (-1, 0), (0, 1), (0, -1))
# ---- one feather hangs from its root: wine where the light finds it, black to the point; slope: px aside a row, light: 3 a rust shaft in black, 2 rust edge, 1 wine, 0 nearly black
BODY = {3: ('.kk.', 'kwkk', 'kukk', 'kwkk'), 2: ('uwkk', 'uwkk', 'uwkk', 'wkkk'), 1: ('wwkk', 'wwkk', 'wkkk', 'wkkk'), 0: ('wkkk', 'wkkk', 'kkkk', 'kkkk')}
def feather(px, x, y, slope, n, light):
    aside = 0 if slope < 0 else 2 if slope > 0 else 1    # its point turns the way it hangs
    for i in range(n):
        left = n - 1 - i; row = BODY[light][min(3, i * 4 // n)] if left > 1 else '.' * aside + BODY[light][3][1:3] if left else '.' * (aside + (aside > 1)) + 'k'
        for c, q in enumerate(row):
            if q != '.': px[x + c + round(slope * i), y + i] = q
# a row: (x, y, slope, long, light), x of the left edge and y from the middle of his neck; drawn in this order, the topmost last
LAY = dict(
  down={
    2: [(-4, 2, -.1, 7, 3), (0, 2, .1, 8, 3), (-7, 1, -.2, 7, 3), (3, 1, .3, 7, 3)],
    3: [(-9, 4, 0, 5, 2), (6, 4, 0, 5, 1), (-4, 4, 0, 5, 1), (3, 4, 0, 5, 0), (0, 3, 0, 5, 1), (-6, 0, -.4, 6, 2), (4, 0, .4, 6, 1), (-3, 2, 0, 4, 1), (2, 2, 0, 4, 1)],
    'hem': [(-5, 7, 0, 5, 1), (3, 7, 0, 5, 1), (-8, 8, -.2, 4, 2), (6, 7, .2, 5, 1)],
    4: [(-3, 3, 0, 4, 1), (1, 3, 0, 4, 0), (-6, 0, -.4, 5, 2), (4, 0, .4, 5, 1)],
    5: [(-3, 8, 0, 4, 1), (1, 8, 0, 4, 0), (-6, 8, 0, 5, 1), (4, 8, 0, 5, 1), (-1, 7, 0, 5, 1), (-8, 7, 0, 5, 2), (6, 7, 0, 5, 1), (-7, 4, -.2, 5, 1), (5, 4, .2, 5, 1), (-4, 5, 0, 5, 2), (2, 5, 0, 5, 1), (-6, 1, -.4, 6, 2), (4, 1, .4, 6, 1), (-3, 2, 0, 4, 1), (1, 2, 0, 4, 1), (-6, 0, -.7, 4, 2), (4, 0, .7, 4, 1)]},
  right={
    2: [(1, 1, 0, 8, 3), (-5, 1, -.4, 8, 3)],
    3: [(-5, 5, -.2, 5, 1), (-2, 4, 0, 5, 1), (2, 4, 0, 5, 0), (2, 1, 0, 5, 0), (0, 1, 0, 5, 1), (-3, 1, 0, 5, 1), (-6, 1, -.3, 6, 2)],
    'hem': [(2, 7, 0, 4, 0), (-2, 7, 0, 5, 1), (-5, 6, -.6, 6, 2)],
    4: [(2, 2, 0, 4, 0), (-2, 1, 0, 4, 1), (1, 1, 0, 4, 1), (-5, 0, -.4, 5, 2)],
    5: [(1, 7, 0, 4, 0), (-2, 7, 0, 5, 1), (-5, 6, -.5, 6, 2), (1, 4, 0, 5, 1), (-2, 4, 0, 5, 1), (-5, 4, -.4, 5, 1), (1, 2, 0, 6, 1), (-2, 1, 0, 5, 1), (-5, 1, -.4, 5, 2), (-6, 0, -.7, 4, 2)]},
  up={
    2: [(-7, 1, -.2, 8, 3), (4, 1, .2, 7, 3), (-2, 2, 0, 7, 3)],
    3: [(-8, 4, -.2, 5, 2), (-4, 4, 0, 5, 1), (0, 4, 0, 5, 1), (4, 4, .2, 5, 0), (-6, 1, -.4, 5, 2), (2, 1, .4, 5, 1), (-2, 1, 0, 5, 1)],
    'hem': [(-4, 8, 0, 4, 1), (0, 8, 0, 4, 0), (-6, 8, 0, 5, 1), (2, 8, 0, 5, 0), (-2, 8, 0, 6, 1), (-8, 7, -.2, 6, 2), (4, 7, .2, 6, 1)],
    4: [(-4, 2, 0, 5, 1), (0, 2, 0, 5, 1), (-7, 1, -.3, 6, 2), (3, 1, .3, 6, 1)],
    5: [(-6, 9, 0, 4, 1), (2, 9, 0, 4, 1), (-2, 9, 0, 5, 1), (-8, 8, -.2, 5, 2), (4, 8, .2, 5, 1), (-6, 5, -.4, 5, 1), (2, 5, .4, 5, 1), (-4, 6, 0, 5, 1), (0, 6, 0, 5, 1), (-6, 2, -.4, 6, 2), (2, 2, .4, 6, 1), (-4, 3, 0, 5, 1), (0, 3, 0, 5, 1), (-7, 0, -.7, 4, 2), (3, 0, .7, 4, 1)]})
WEARS = {2: (2,), 3: (3,), 4: ('hem', 'band', 4), 5: (5,)}
def grid(ax, ay, text): return {(ax + x, ay + y): c for y, r in enumerate(text.strip('\n').split('\n')) for x, c in enumerate(r.strip()) if c != '.'}
BAND = dict(down=grid(-8, 5, '''
.rrr...........ww.
rrrrr..........www
wrrr...........www'''), right=grid(-6, 4, '''
.rrrrrrrw
rrrrrrrww
rrrrrrrww
wrrrrrwww'''), up=grid(-8, 5, '''
.rrrrrrrrrrrwwww.
rrrrrrrrrrrrwwwww
rrrrrrrrrrrwwwwww
rrrrrrrrrrwwwwwww'''))
SCARF = dict(down=grid(-6, 0, '''
.rrrrrrrrrrr..
rrrrrrrrrrrrww
.wwwrrrrwwww..'''), right=grid(-5, -1, '''
rr........
rrrrrrrr..
wrrrrrrrw.
.wwrrrww..'''), up=grid(-6, 0, '''
.rrrrrrrrrr.
rrrrrrrrrrww
.wwrrrrwwww.'''))
END = dict(down=grid(-3, 2, '''
krrrk.
krrrwk
krrrwk
krrrwk
.krrwk
.krrwk
.krkrk
..k.k.'''), right=grid(-4, 2, '''
krrrk.
krrrwk
krrrwk
krrrwk
krrwk.
krrwk.
krkrk.
.k.k..'''), up=grid(-1, 2, '''
krrrk..
krrrwk.
krrrwk.
.krrrwk
.krrrwk
..krrwk
..krkrk
...k.k.'''))
# one feather behind the ear from level 3 on, from the middle of his crown (x) and its top row; it lies back flat; at 5 a second behind the other ear: from the side one is seen
QUILLS = (dict(down=grid(4, 4, '''
.kk.
kuuk
kuwk
kukk
kukk
.kuk
.kkk
..kk'''), right=grid(-9, 5, '''
.......kk
...kkkkuk
.kkkkuukk
kkuuukkk.
.kkkkk...'''), up=grid(-7, 3, '''
.......kkk
.....kkkuk
....kkkuk.
...kkkuk..
..kkkukk..
.kkkukk...
.kkkkk....
kkkk......''')),
  dict(down=grid(-7, 5, '''
.kk.
kuuk
kuwk
kukk
kkk.
.k..'''), right=grid(-10, 4, '''
.........kk
.....kkkkuk
...kkkkuukk
..kkkuuukk.
kkkkuukkk..
.kkkkkk....'''), up=grid(2, 6, '''
kkk...
kukk..
.kukk.
.kkukk
..kkkk
...kk.''')))
WORN = {2: 0, 3: 1, 4: 1, 5: 2}
def mir(px): return {(-1 - x, y): c for (x, y), c in px.items()}
# ---- motion: one slow spring for the rows (sway, px aside at the hem, minus: behind him), a later one for the red end, rows that lift from the hem up
def extent(fr):                                      # how far the frame's own cape stands out behind him, px more than at rest
    if fr.act == 'roll': return 0
    g = lambda q: [x - q.neck[0] for (x, y), a in q.part.items() if a == 'cloth' and y > q.neck[1] + 2] or [0]; r = frame('idle', fr.dir, 0)
    if fr.back: return max(0, max(x * fr.back for x in g(fr)) - max(x * fr.back for x in g(r)))
    return (min(g(fr)) + max(g(fr)) - min(g(r)) - max(g(r))) / 2
def state(h, fr, level):
    M = h.mem
    if 's' not in M: M.update(s=0., v=0., e=0., ev=0., t=h.t - 1, up=0., dir=fr.dir, bob=0., ny=fr.neck[1], q=0.)
    if M['t'] != h.t:
        M['t'] = h.t; f = -1 if fr.dir == 'left' else 1; side = fr.back != 0; go = math.hypot(h.vx, h.vy) if fr.act in ('walk', 'run') else abs(h.vx) * .5
        if M['dir'] != fr.dir: M['v'] += {'right': -1, 'left': -1}.get(fr.dir, 1.6 if M['dir'] == 'left' else -1.6); M['s'] = 0 if (M['dir'] in ('right', 'left')) != side else M['s'] * -.5; M['dir'] = fr.dir
        x = extent(fr); aim = -1 * go - .55 * min(8, x) if side else .45 * max(-6, min(6, x)) - .5 * h.vx
        if fr.act in ('walk', 'run'): aim += math.sin((fr.i + .5) * math.pi / 3) * (.8 if side else 1.5) * (1.3 if fr.act == 'run' else 1)
        stiff, B = .3, M.get('blow')
        if B:                                        # wind up: his cloth swings the other way; the blow tears it after him; he stops, it flies past him and settles
            k = h.t - B[0]; n, b, way, far = B[1:]; sg = 1 if side else f
            if k < n: aim = -way * sg * 2.6 * far * k / n
            elif k < n + b: aim, stiff = way * sg * 9 * far, .75; M['e'] += (way * sg * 9 * far - M['e']) * .5
            elif k < n + b + 4: aim = -way * sg * 6 * far
            else: M['blow'] = None
        for w in [w for w in M.get('kicks', ()) if w[0] <= h.t]: M['v'] += w[1] * (1 if side else f); M['ev'] += w[1] * .6 * (1 if side else f); M['kicks'].remove(w)
        M['v'] = (M['v'] + (aim - M['s']) * stiff) * .68; M['s'] = max(-7, min(6, M['s'] + M['v'])); M['ev'] = (M['ev'] + (M['s'] * 1.15 - M['e']) * .2) * .74; M['e'] = max(-9, min(8, M['e'] + M['ev']))
        want = min(1, go / 3.5) * .9 if not side else 0; M['up'] += (want - M['up']) * .25
        dy = fr.neck[1] - M['ny'] if fr.act != 'roll' else 0; M['ny'] = fr.neck[1]; M['q'] = M['q'] * .4 - max(-1.5, min(1.5, dy)) * .8
        if fr.act == 'spin': M['s'], M['e'] = (-5, -6.5) if side else (5, 6.5)
    return M
def raised(M, t, y):                                 # 0 lies, 1 stands: the row at y (0 neck, 9 hem) of every wave that runs; the hem first, the neck last
    top = 0
    for t0, long, far, slow in M.get('waves', ()):  # born, frames it stands, how high up it runs (0 hem to 1 neck), frames a row
        o = 1 - min(9, y) / 9
        if o > far: continue
        k = t - t0 - o * slow * 9; a = k / 3 if k < 3 else 1 if k < 3 + long else 1 - (k - 3 - long) / 4; top = max(top, min(1, a))
    return max(0, top)
def wave(h, long=2, far=1, slow=.7, wait=0): W = h.mem.setdefault('waves', []); W[:] = [w for w in W if h.t - w[0] < 40][-3:] + [(h.t + wait, long, far, slow)]
def rows(px, L, M, t, side, f, born=None):           # a layout with its sway, its lift and its age; born: frames since the change into this level
    s, up = M['s'], M['up']
    for i, (x, y, slope, n, l) in enumerate(L):
        if born is not None:
            k = born - (9 - y) * .9 - (abs(x + 2) * .25)
            if k < 0: continue
            n = max(2, min(n, 2 + round(k * 1.3)))
        d = min(1, max(0, y + 1.5) / 9); wide = (1 if x <= -4 else 1 if x < 0 else .75) if side else 1; r = raised(M, t, y); a = s * wide
        if up: r = max(r, up * max(0, math.sin(t * .75 + y * .8)) * .55 * d)
        out = (x + 1.5) / 7 if not side else -1 if x <= -4 else 0; X = x + a * d * .62; Y = y - abs(a) * d * .3 - up * d * 1.4; S = slope + a * (.045 + .05 * d)
        if r > .15: Y -= r * 1.6; S += out * r * .42; n = max(3, n - (r > .6)); l = 3 if r > .5 and l else min(3, l + 1)
        X, S = round(X), max(-1.3, min(1.3, S)); feather(px, X if f > 0 else -4 - X, round(Y), S * f, n, l)
def swung(d, s, y0=2, far=8):                        # the red end: hangs from the scarf, its tip goes farthest and lifts
    out = {}
    for (x, y), c in sorted(d.items(), key=lambda q: q[0][1]): k = max(0, y - y0) / far; out[x + round(s * k ** 1.4), y - round(abs(s) * k * .3)] = c
    return out
def streamed(d, s, t, x0, y0=2):                     # the red end as cloth: it keeps its length, bends more the farther from its knot, a wave runs down it when it flies
    if abs(s) < 1: return swung(d, s, y0)
    out = {}; far = max(y for _, y in d) - y0 + 1; fly = min(1, abs(s) / 6); long = 1 + .3 * fly; way = []; x, y = x0, float(y0)
    for i in range(far * 4 + 1):                     # its middle line, four points a row
        k = i / (far * 4); a = math.copysign(min(1.75, abs(s) * .19 * (.55 + .75 * k)), s) + math.sin(t * .85 - k * 4.2) * .55 * fly * k; way.append((x, y, a)); x += math.sin(a) * long / 4; y += math.cos(a) * long / 4
    for ink_ in (True, False):
        for (px, py), c in d.items():
            if (c == 'k') == ink_:
                for q in range(4):
                    X, Y, a = way[min(len(way) - 1, (py - y0) * 4 + q)]; o = (px - x0) * (1 - .3 * fly)
                    for r in (-.25, .25) if ink_ else (0,): out[round(X + (o + r) * math.cos(a)), round(Y - (o + r) * math.sin(a))] = c
    return out
def vane(px, x, y, ang, n, l=2):                     # one feather lying at any angle, 0 to the right, 90 down: for the tumble
    a = math.radians(ang); u, v = math.cos(a), math.sin(a)
    for i in range(n * 2):
        k = i / 2
        for j in (-1, 0, 1):
            if k > n - 1.5 and j: continue
            c = 'k' if j > 0 or k > n - 1.5 else ('u' if l > 1 else 'w') if j < 0 and k < n * .55 else 'w' if j < 0 or l == 0 else 'k'
            px[round(x + u * k - v * j), round(y + v * k + u * j)] = c
STANDS = {('right', 0): (-2, -9), ('right', 1): (-2, -8), ('right', 6): (-2, -8), ('right', 7): (-2, -9), ('right', 8): (-1, -9), ('down', 0): (0, -11), ('down', 7): (0, -8), ('down', 8): (0, -9), ('up', 0): (0, -13), ('up', 8): (0, -12)}
def dark(px, part, level, ny):                       # his own cape under the feathers: red up to 3, its lower half black at 4, all of it at 5
    if level < 4: return dict(px)
    q = dict(px)
    for (x, y), c in px.items():
        if c in 'rip' and part.get((x, y)) == 'cloth' and (level == 5 or y > ny + 6): q[x, y] = 'u' if c == 'i' else 'w' if (x * 2 + y) % 5 else 'k'
    return q
def tape(way, wide=3):                               # a red band along a way of points, its lower edge wine, the last px thin
    out = {}; n = len(way)
    for i, (x, y) in enumerate(way):
        a, b = way[max(0, i - 1)], way[min(n - 1, i + 1)]; d = math.hypot(b[0] - a[0], b[1] - a[1]) or 1; u, v = -(b[1] - a[1]) / d, (b[0] - a[0]) / d
        if v < 0: u, v = -u, -v
        w = wide if i < n * .8 else max(1, wide - 1)
        for m in range(w): o = m - (w - 1) / 2; out.setdefault((round(x + u * o), round(y + v * o)), 'w' if m == w - 1 and w > 1 else 'r')
    return out
def tumble(h, fr, level):                            # in the roll the feathers lie along the turn, pressed to him, and the red winds round him once and flies after
    f = -1 if fr.dir == 'left' else 1; P = list(fr.px); x0, x1, y0, y1 = min(x for x, _ in P), max(x for x, _ in P), min(y for _, y in P), max(y for _, y in P); cx, cy = (x0 + x1) / 2, (y0 + y1) / 2; rx, ry = (x1 - x0) / 2 - 1.5, (y1 - y0) / 2 - 1.5
    side = fr.back != 0; back, front = {}, {}; spin = fr.i * 48; long = {2: 4, 3: 5, 4: 8, 5: 11}[level]; skin = {p for p, c in fr.px.items() if c in 'oesWy'}
    if side:
        N = {2: 3, 3: 4, 4: 6, 5: 7}[level]
        for j in range(N):
            b = math.radians(200 + spin + j * 360 / N * (1 if level > 3 else .7)); x, y = cx + f * math.cos(b) * (rx - .5), cy + math.sin(b) * (ry - .5); t = math.degrees(b) - 78
            if y < y1 - 2: vane(front if level > 3 and j % 2 else back, x, y, t if f > 0 else 180 - t, 7 if level > 3 else 5, 2 if math.sin(b) < 0 else 1)
        turn = [(cx + math.cos(math.radians(a)) * (rx - 1), cy + math.sin(math.radians(a)) * (ry - 1)) for a in range(-70 + 66 * max(0, min(3, fr.i - 2)), -160, -8)]; x, y = turn[-1]
        tail = [(x - i * .9, y + i * .12 + math.sin(i * .75 - fr.i * 1.5) * min(1.8, i * .28)) for i in range(1, long)]
        m = lambda W: [(cx + f * (a - cx), b) for a, b in W]
        front.update(tape(m(turn), 3 if level > 2 else 2)); back.update(tape(m(tail), 3 if level > 3 else 2))
    else:                                            # rolled towards us his back comes over the top and down: the rows with it, their points up; rolled away they show as a fringe round him
        down = fr.dir == 'down'; w = -1 if down else 1; N = {2: 3, 3: 4, 4: 5, 5: 6}[level]
        for j in sorted(range(N), key=lambda j: -abs(j - (N - 1) / 2)):
            k = (j - (N - 1) / 2) / max(1, (N - 1) / 2); vane(back, cx + .5 + k * rx, cy, w * (90 - k * (14 if down else 38)), round(ry * .75 + 2.5 + (j + fr.i) % 2 - abs(k) * 1.5), 2 if k < 0 else 1)
        if down and fr.i < 5:
            root = y0 + 5 + (y1 - y0 - 5) * (fr.i - 1) / 3
            for r in range(2 if level > 3 else 1):
                n = 4 if level > 2 else 3
                for j in range(n): vane(front, cx + (j - (n - 1) / 2) * (2 * rx / n) + r, root - r * 0 + 3 * r - 1, -90 + (j - (n - 1) / 2) * 7, 6, 2 if j < n / 2 else 1)
            front.update(tape([(cx - rx + 1 + i, root + 2 + math.sin(i / (2 * rx) * math.pi) * 1.5) for i in range(round(2 * rx))], 2))
        if not down and fr.i > 5:                    # away from us: up out of the turn, the rows fall back over his back
            n = 4 if level > 2 else 3; [vane(front, cx + (j - (n - 1) / 2) * (2 * rx / n), cy - 1, 90 - (j - (n - 1) / 2) * 7, 6, 2 if j < n / 2 else 1) for j in range(n)]; front.update(tape([(cx - rx + 1 + i, cy - 2 + math.sin(i / (2 * rx) * math.pi)) for i in range(round(2 * rx))], 2))
        a = cx + rx * .35; o = -1 if down else 1; back.update(tape([(a + i * .35 * (1 if down else 1.8) + math.sin(i * .8 - fr.i * 1.5) * min(1.5, i * .25), (y0 + 2 if down else cy + ry * .3) + o * i * .9) for i in range(max(4, long - 3))], 3 if level > 3 else 2))
    lo = fr.feet + 1; front = {p: c for p, c in front.items() if p in fr.px or side and level > 3}
    back = {p: c for p, c in ink(back).items() if p[1] <= lo}; q = dark(fr.px, {p: 'cloth' for p in fr.px}, level, -99); front = {p: c for p, c in ink(front).items() if p not in skin and p[1] <= lo}
    if level > 2: q = {p: 'w' if c == 'u' and (p[0] + p[1]) % 3 == 0 else c for p, c in q.items()}
    return Look(q, back, front)
def crown(fr): top = fr.head[2]; X = [x for (x, y), a in fr.part.items() if a == 'hair' and y < top + 8] or [0]; return (min(X) + max(X)) / 2, top
def neck(fr):                                        # where the scarf sits: a pose that hides it (a leap, a squat) may not pull the dress off his neck
    (a, t), (b, u) = crown(fr), crown(r := frame('idle', fr.dir, 0)); x, y = a + r.neck[0] - b, t + r.neck[1] - u; g = 4 if fr.back else 2
    return round(max(x - g, min(x + g, fr.neck[0]))), max(y - 2, min(y + 2, fr.neck[1]))
ROUND = ('down', 'left', 'up', 'right')
def dress(h, fr, level):
    if fr.act == 'spin': fr = copy.copy(fr); fr.dir = ROUND[(ROUND.index(fr.dir) + fr.i) % 4]; fr.back = {'right': -1, 'left': 1}.get(fr.dir, 0)   # the whirl's frames turn round, the dress with them
    M = state(h, fr, level); v = fr.dir; side = v in ('right', 'left'); V = 'right' if side else v; nx, ny = neck(fr) if fr.act != 'roll' else fr.neck; f = -1 if v == 'left' else 1
    if fr.act == 'roll':
        if (V, fr.i) not in STANDS: return tumble(h, fr, level)
        nx, ny = STANDS[V, fr.i]; nx = -1 - nx if f < 0 else nx
    if fr.act == 'idle' and v == 'down': nx = -1
    born = h.t - M['born'] if 'born' in M and h.t - M['born'] < 16 else None; px = {}; lay = lambda d: px.update(mir(d) if f < 0 else d)
    def worn(lv, born):
        for part in WEARS[lv]:
            if part == 'band':
                if born is None or born > 5: lay({p: c for p, c in swung(BAND[V], M['s'] * .5, 3, 7).items() if (mir({p: 0}).popitem()[0] if f < 0 else p) not in px})
                continue
            L = LAY[V][part]
            if f < 0: L = [(x, y, s, n, l if l == 3 else 2 if l == 0 and y > 3 else 1) for x, y, s, n, l in L]
            rows(px, L, M, h.t, side, f, born)
    if born is not None and born < 11 and level > 2: worn(level - 1, None)
    worn(level, born); lay(SCARF[V]); e = M['e']
    if level == 5 and (born is None or born > 7): lay(streamed(END[V], e, h.t, {'down': -.5, 'right': -1.5, 'up': 2}[V]))
    if level == 4 and V == 'down' and (born is None or born > 7): lay(swung({p: c for p, c in END[V].items() if p[1] < 5}, e, 2, 7))
    px = {(x + nx, y + ny): c for (x, y), c in px.items() if y + ny <= fr.feet + 2}
    head = {p for p, a in fr.part.items() if a in ('hair', 'face')} if fr.act != 'roll' else {p for p, c in fr.px.items() if p[1] < ny - 0 and c != 'k' and c not in 'rip'}
    hold = head | {p for p, c in fr.px.items() if c == 'k' and p[1] <= ny and any((p[0] + a, p[1] + b) in head for a, b in N4)}
    if fr.act != 'idle':                              # his hands work, the feathers make room for them
        hand = {p for p, c in fr.px.items() if c in 'oes' and p not in head}; hold |= hand | {p for p in fr.px if any((p[0] + a, p[1] + b) in hand for a, b in N4)}
    px = {p: c for p, c in px.items() if p not in hold}; front = {p: c for p, c in {**{(x + a, y + b): 'k' for (x, y), c in px.items() if c != 'k' for a, b in N4}, **px}.items() if p not in hold}
    x0, x1, top, _ = fr.head
    if fr.act == 'roll': X = [x for x, _ in head] or [0]; x0, x1, top = min(X), max(X), min(y for _, y in head)
    m = (x0 + x1 + 1) // 2; late = round(M['q'])
    many = WORN[level] if born is None or born > 9 else WORN.get(level - 1, 0)
    for q in QUILLS[1:many] if side and many > 1 else QUILLS[:many]: front.update({(x + m, y + top + (late if x < 0 or not side else 0)): c for (x, y), c in (mir(q[V]) if f < 0 else q[V]).items()})
    body = dark(fr.px, fr.part, level, ny) if born is None or born > 8 else dict(fr.px)
    whole = {**body, **front}; front = {p: c for p, c in front.items() if c != 'k' or p in fr.px or any((p[0] + a, p[1] + b) in whole for a, b in N4)}   # no point hangs on by a corner
    glow = {p: 'u' for p, c in front.items() if c == 'u' and p[1] > ny}      # by night the lit edges of the feathers stay
    return Look(body, None, front, glow)
# ---- what falls off him: single feathers, thrown a little, then they rock down, lie a breath and are gone
def bits(text): r = text.split('/'); return {(x - len(r[0]) // 2, y - len(r) // 2): c for y, l in enumerate(r) for x, c in enumerate(l) if c != '.'}
FLAT, TILT, STEEP, LAST = bits('.kkwk/uuukk'), bits('uk../kuk./.kwk/..kk'), bits('.u/ku/kw/kk/k.'), bits('uuk')
def plume(sc, x, y, up, turn, z=0): sc.put(Cell(FLAT if abs(turn) < .4 else {(a if turn > 0 else -a, b): c for (a, b), c in (STEEP if abs(turn) > 1.3 else TILT).items()}), x, y, lift=up, shadow=False, z=z)
def fall(c, x, y, up, vx=0, vu=0, seed=0):
    t0 = c.t; p = random.Random(seed * 7 + t0); ph, w, wide, drop = p.uniform(0, 6), p.uniform(.17, .22), p.uniform(3.5, 5.5), p.uniform(.5, .66); out = lambda k: 1 - math.exp(-k / 5)
    def at(k): e = min(1, k / 9); return x + vx * 5 * out(k) + (math.sin(ph + k * w) - math.sin(ph)) * wide * e, up + vu * 5 * out(k) - drop * k * e - math.cos(2 * (ph + k * w)) * .9 * e
    down = next((k for k in range(1, 200) if k > 4 and at(k)[1] <= 0), 200)
    def d(sc, t):
        k = t - t0
        if k < 0 or k > down + 15: return
        if k >= down: sc.put(Cell(FLAT if k < down + 11 else LAST), at(down)[0], y, lift=0, shadow=False, z=-.4); return
        a, h = at(k); plume(sc, a, y, h, 1.5 * (1 if vx >= 0 else -1) if k < 4 and vu > .6 else math.cos(ph + k * w) * 1.2)
    c.each.append(d)
FAR = {2: 1, 3: 1, 4: .75, 5: 1}
def live(c, h, level):
    M = h.mem; t = h.t; was = M.get('was'); M['was'] = h.act
    if was == 'roll' and h.act != 'roll':            # out of the roll he shakes them flat again
        wave(h, 1, 1, .5); [fall(c, h.x - h.f * 5 + i * 4, h.y + i - 1, 8 + i * 2, -h.f * .3 + i * .3, .5, i) for i in range({2: 0, 3: 1, 4: 1, 5: 2}[level])]
    if h.act != 'idle': M['still'] = 0; return
    q = M['still'] = M.get('still', 0) + 1; every, first = {2: (170, 60), 3: (130, 40), 4: (90, 30), 5: (52, 18)}[level]
    if q % every == first: s = 1 if q // every % 2 else -1; wave(h, 0, {2: 1, 3: .7, 4: .3, 5: 1}[level], .7); fall(c, h.x + s * 7, h.y + 1, {2: 8, 3: 9, 4: 5, 5: 9}[level], s * .35, .1, level)
def step(c, h, level, run):
    n = h.mem['steps'] = h.mem.get('steps', level) + 1; e = {2: 99, 3: 9, 4: 5, 5: 3}[level] if run else {5: 6, 4: 11}.get(level, 99)
    if n % e == 0: b = {'right': (-1, 0), 'left': (1, 0), 'down': (0, -1), 'up': (0, 1)}[h.dir]; fall(c, h.x + b[0] * 8 + (n % 2 * 8 - 4) * (b[0] == 0), h.y + b[1] * 2, 8, b[0] * .5, .4, n)
def rolled(c, h, level): [fall(c, h.x + (i - 1) * 4, h.y + (i % 2) * 3 - 1, 9 + i % 3 * 3, -h.f * (.3 + .25 * i), .8 + .2 * (i % 2), i) for i in range({2: 1, 3: 1, 4: 2, 5: 3}[level])]
BLOW = dict(l1=(-1, .7), l2=(1, .75), l3=(-1, 1), heavy=(-1, 1.05), heavy2=(1, 1.1), run=(-1, 1), rise=(1, .8))
def struck(c, h, level, move):                       # the rows stand up from the hem while he winds up, the blow tears them flat after him, then all of it flies past him and lies down
    a, b = LIGHT[move][1:3]; big = move in ('heavy', 'heavy2', 'l3'); n = (a + 1) // 2; way, far = BLOW.get(move, (-1, .8)); h.mem['blow'] = (h.t, n, b // 2 + 1, way, far)
    h.mem['waves'] = []; wave(h, 1 if big else 0, 1 if big else {2: 1, 3: 1, 4: .4, 5: .6}[level], max(.12, (n - 3) / 9 if big else .1)); wave(h, 0, 1, .55, n + b // 2 + 3)
def landed(c, h, level, move, foe):
    big = move in ('l3', 'heavy', 'heavy2'); n = {2: 1, 3: 1, 4: 2, 5: 2}[level] if big else (level > 3 and move == 'l1')
    for i in range(n): fall(c, h.x + h.f * (5 + i * 2), h.y + 2 - i, 9 + i * 2, h.f * (1.1 + .45 * i), .9 + .35 * i, i + len(move))
# ---- the change into each level
def path(c, n, at, wait=0):                          # one feather on a drawn way: at(k 0..1) -> x, y, up, turn
    t0 = c.t + wait
    def d(sc, t):
        k = t - t0
        if 0 <= k < n: plume(sc, *at(k / n))
    c.each.append(d)
def grown(h, level): h.set_level(level); h.mem['born'] = h.t
def rise(c, h, level):
    x, y = h.x, h.y; h.dir, h.act, h.arc = 'down', 'idle', None
    if level == 2:                                   # one black feather comes down out of nowhere, rocks past his face and slips under the scarf; the others follow it out
        path(c, 13, lambda k: (x + 11 * math.cos(k * 7.2) * (1 - k * .75), y + 2, 40 - 31 * k - 1.6 * math.cos(k * 14.4), -math.sin(k * 7.2) * 1.2)); yield from h.stand(12); grown(h, 2); yield from h.stand(5); wave(h, 1, 1, .2); yield from h.stand(3)
    elif level == 3:                                 # a shudder: they push out from under the scarf over both shoulders
        h.act, h.i = 'hurt', 0
        for k in range(5): h.x = x + (1 if k % 2 else -1); yield
        grown(h, 3)
        for k in range(4): h.x = x + (1 if k % 2 else 0) * (k < 3); yield
        h.x = x; h.act = 'idle'; yield from h.stand(3); wave(h, 1, 1, .3); fall(c, x - 8, y + 1, 9, -.6, .7, 1); yield from h.stand(8)
    elif level == 4:                                 # he turns his back: the red hem goes to feathers from below, he swings round and it settles
        yield from h.stand(3, 'right'); yield from h.stand(2, 'up'); grown(h, 4); yield from h.stand(9, 'up'); wave(h, 1, .5, .5); [fall(c, x + s * 6, y + 1, 5, s * .6, .5, s + 2) for s in (-1, 1)]; yield from h.stand(3, 'left'); yield from h.stand(5, 'down')
    else:                                            # he bows; what he has shed comes back, low round him and in; he stands up black, every row on end, and lays them down
        h.act, h.i = 'roll', 0
        for j in range(6):
            a0 = j * math.pi / 3
            path(c, 10, lambda k, a0=a0: (x + math.cos(a0 + k * 3.6) * (24 - 19 * k * k), y + math.sin(a0 + k * 3.6) * (11 - 8 * k), 1 + 9 * k * k, -math.sin(a0 + k * 3.6) * 1.3), wait=j % 3)
        for k in range(8): yield
        grown(h, 5)
        for k in range(5): h.act, h.i = 'roll', 0; yield
        h.act = 'idle'; wave(h, 3, 1, .3); h.mem.setdefault('kicks', []).append((h.t + 6, 2.5))
        yield from h.stand(5); [fall(c, x + s * 7, y + 1 + (s > 0), 8 + 3 * i, s * (.5 + .4 * i), .7 + .4 * i, i + s + 3) for i in range(2) for s in (-1, 1)]; yield from h.stand(4)
