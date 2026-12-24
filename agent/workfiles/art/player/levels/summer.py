# summer.py: Long Summer. the same august for decades, only he grows older. hair is the clock: 2 loose to the shoulders, 3 tied high,
# 4 a heavy tail and a full beard, 5 half tied, silver with brown left in it. heads are drawn by hand on the head he has in every frame; what hangs is Sway.
from him import *
# ---- the head he has in a frame: which side of him, how far it is off its place at rest
def _tpl(d): return {q: c for q, c in frame('idle', d, 0).px.items() if q[1] <= (-13 if d == 'up' else -11) and c != 'r'}
@functools.lru_cache(maxsize=None)
def headof(act, dir, i):
    f = frame(act, dir, i); best = None
    for d in (dir,) + tuple(q for q in D4 if q != dir):
        T = _tpl(d)
        for dy in sorted(range(-6, 10), key=abs):
            for dx in sorted(range(-9, 10), key=abs):
                bad = 0
                for (x, y), c in T.items():
                    if f.px.get((x + dx, y + dy)) != c:
                        bad += 1
                        if best and bad >= best[0]: break
                if best is None or bad < best[0]: best = (bad, d, dx, dy)
        if best[0] < 9: break
    return best if best[0] < 20 else None
def mirror(px): return {(-1 - x, y): c for (x, y), c in px.items()}
# ---- heads: rows of x -13 .. 12; '~' his own px of the frame, '.' nothing; ink is laid round by itself
AGE = {'1': 'W', '2': 'y', '3': 'w'}
def grid(top, text):
    assert all(len(r) == 26 for r in text.split()), [r for r in text.split() if len(r) != 26]
    return {(i - 13, top + j): AGE.get(c, c) for j, r in enumerate(text.split()) for i, c in enumerate(r) if c != '.'}
HEAD = {
(2, 'down'): grid(-20, '''
...........u.wu...........
.........uwuuuwwuw........
.......u.uuuwuwuwuuw......
.......wuuwuwwuuwwww......
......uwuwwuwwwuwwwww.....
......uuwuwwowwwowwuw.....
.......uwuwooooowwuw......
.......uw~~~~~~~~wuw......
......uuw~~~~~~~~wuww.....
......uww.w~uu~w.wwuw.....
'''),
(2, 'right'): grid(-20, '''
............u.wuu.........
.........wuuwwuwwwu.......
.......uuuwuwwuwuuww......
......uuwwwwuwwwuwwuw.....
......uwwuwwwuwwwow.......
.....uuwwuwwwwuooo~.......
.....uwwuwwuwwow~~~.......
......uwwuwwuwu~~~~.......
.....uuwuwwuw.u~~~~~......
.....uw.uww..wwwww........
'''),
(2, 'up'): grid(-20, '''
............uuu...........
........u.uuwuww.u........
.......u.wwwwuwwuuu.......
.......uuuwwwuwuuwuw......
......uwuuwuwwuwwuww......
......uuwwuwwuwwwuwww.....
.......uwwuwwuwuwwuw......
......uuwuuwwuwwuwwuw.....
......uwuwuwwwuwuwwww.....
.......wuw.wuww.wuw.......
'''),
(3, 'down'): grid(-20, '''
..........uuuwwu..........
.........uuwuuwwww........
.........uwuuwuwwww.......
........uuwuwwuwuww.......
........uwwuwwwuwww.......
........uwwoooowwww.......
........uoooooooow........
........~~~~~~~~~~........
.........~~~~~~~~.........
.........wwuoowww.........
'''),
(3, 'right'): grid(-20, '''
...........uuwwu..........
.........uuwuuwwwu........
........uuwuwwuuwww.......
........uwuuwwwuwww.......
........wuwwuwwwooo.......
........uwwoowwoooo.......
........wuwoouoww~~.......
.........uwwouo~~~~.......
.........wwwwwuoooo.......
.............wwuuww.......
'''),
(3, 'up'): grid(-20, '''
...........uuuw...........
.........uuwuwwww.........
........uuwuuwwuww........
........uwuwuwwwuww.......
........uuwwuwwuwww.......
........wuuwwwwwuww.......
........wwuwwwwuwww.......
.........wwwuwwwww........
'''),
(4, 'down'): grid(-20, '''
..........uuuwwu..........
........uuwuuwwuwww.......
.......uuwuwwuwwuwww......
.......uwuwwuwwwuwww......
.......WuwwwwwwwwwyW......
.......yWwoooooowWyw......
.......ywooooooowyw.......
.......y~~~~~~~~~~y.......
........w~~~~~~~~w........
........wwwuoouwwww.......
'''),
(4, 'right'): grid(-20, '''
...........uuwwu..........
........uuuwuuwwwuu.......
.......uuwwuwwuuwwuw......
.......uwuwwuwwwuwww......
.......uwwuwwwyyooo.......
.......uwuwwwyyoooo.......
.......wuwwoyyoww~~.......
........uwwoyw~~~~~.......
.........wuwwww~~oo.......
..........wwuwwwuwww......
'''),
(4, 'up'): grid(-20, '''
...........uuuw...........
........uuuwuwwwww........
.......uuwuuwwuwwuw.......
.......uwuwuwwwuwuww......
.......yuwwuwwuwwwyw......
.......yywwuwwwwwyyw......
.......wyuwwuwwuwyww......
........wwuwwwwwwww.......
.........wwuuwwww.........
'''),
(5, 'down'): grid(-20, '''
.........wuwywuww.........
........yuuwyuwuyw........
.......yWyuwWuuwywy.......
.......WywwuyuuwyuW.......
......yWywuoooouwyWy......
......WWwooooooooyWy......
......Wyuoooooooouyw......
......yw~~~~~~~~~~yw......
.......yu~~~~~~~~uy.......
........wwwuoouwww........
'''),
(5, 'right'): grid(-20, '''
..........uuwwuu..........
........uuwuuWwwuu........
.......uwuuwWyuwwuw.......
......uwwuwWyuwwuwy.......
......rruWWyuwyyooo.......
......rrWWyuwyyoooo.......
.......WWyuowyoww~~.......
.......WyywoyW~~~~~.......
.......WWywwwyWy~oo.......
........Wywwwywyww........
'''),
(5, 'up'): grid(-20, '''
.........yuwWywuy.........
........yWuwWywuyw........
.......WyWuwWwuwyuw.......
.......WWyuwWwuwyWy.......
.......yWWyyrrwyyWw.......
.......WyyuWrrywuyw.......
.......WWyuWWywuyyw.......
.......yWywWWywuywu.......
.......WyywWWywuyyw.......
........WywWWywuyw........
'''),
}
BEARD = {'down': grid(-10, '''
........wyyyuuyyyw........
.........wyWyyWyw.........
'''), 'right': grid(-10, '''
............wyyyWw........
.............wyyw.........
''')}
# ---- the cloth folded over his shoulders, 0,0 the neck of the frame
FOLD = {
(4, 'down'): grid(0, '''
........rrrrrrrrrr........
.......rrrrrrrrrrr........
'''),
(4, 'right'): grid(0, '''
.........rrrrrrr..........
.........rrrrrrw..........
'''),
(4, 'up'): grid(0, '''
..........rrrrrr..........
........rrrrrrrrrr........
'''),
(5, 'down'): grid(0, '''
.....rrrrrrrrrrrrrrrr.....
....rrrrrrwkkkkkwrrrrw....
....rrrrw........wrrrw....
'''),
(5, 'right'): grid(0, '''
.........rrrrrrr..........
........rrrrrrrrr.........
........rrrrrrrrw.........
'''),
(5, 'up'): grid(0, '''
.......rrrrrrrrrr.........
.....rrrrrrrrrrrrrr.......
....rrrrrrrrrrrrrrrw......
'''),
}
SCARF = grid(0, '''
........rrwwuwwrrr........
........rrrrwwrrrrw.......
.........rrrrrrrrw........
...........rrw............
''')
# ---- what hangs: a direction that is pulled by weight, wind and his way, and runs down the thing with a delay
class Sway:
    """one feel for a thing that hangs: v() the pull now, at(k) the pull k frames ago. heavy things answer late and swing long"""
    def __init__(s, drag=.42, stiff=.16, damp=.74, wind=(-.10, 0), breeze=.10): s.drag, s.stiff, s.damp, s.wind, s.breeze = drag, stiff, damp, wind, breeze; s.g = [wind[0], 1.0]; s.d = [0, 0]; s.past = [tuple(s.g)] * 40; s.at0 = None; s.dir = None
    def tick(s, x, y, dir, t):
        if s.at0 is None: s.at0 = (x, y); s.dir = dir
        vx, vy = x - s.at0[0], y - s.at0[1]; s.at0 = (x, y)
        if dir != s.dir or abs(vx) > 12 or abs(vy) > 12:
            a = {'right': -1, 'left': 1}.get(dir, 0) - {'right': -1, 'left': 1}.get(s.dir, 0); s.d[0] += .28 * (a or 1); s.d[1] -= .12; vx = vy = 0; s.dir = dir
        want = (s.wind[0] * (1 + .8 * math.sin(t * .047)) + s.breeze * math.sin(t * .115) - vx * s.drag, 1 - vy * s.drag + s.wind[1])
        for i in (0, 1): s.d[i] = (s.d[i] + (want[i] - s.g[i]) * s.stiff) * s.damp; s.g[i] += s.d[i]
        s.past = [tuple(s.g)] + s.past[:39]
    def at(s, k): i = min(38, max(0, k)); a, b = s.past[int(i)], s.past[int(i) + 1]; f = i - int(i); return lerp(a[0], b[0], f), lerp(a[1], b[1], f)
def spine(sway, root, n, rest=(0, 1), stiff=.0, late=.55, f=1, floor=2, up=-9):     # points a px apart from root down; rest: the way it grows, stiff 0..1 how long it keeps it
    x, y = root; out = [(x, y)]
    for i in range(1, n + 1):
        k = i / n; gx, gy = sway.at(i * late); gy = max(up, gy); keep = max(0, 1 - k / max(.01, stiff)) * 1.6 if stiff else 0; ax, ay = gx * f + rest[0] * keep, gy + rest[1] * keep; d = math.hypot(ax, ay)
        if d < .05: ax, ay, d = 0, 1, 1
        x, y = x + ax / d, min(floor, y + ay / d); out.append((x, y))
    return out
def lock(pts, wide, tone):                            # a lock of hair along its spine: wide(k) px, tone(k, a): a 0 the lit edge .. 1 the dark one
    out = {}; n = len(pts) - 1
    for i in range(n):
        (x0, y0), (x1, y1) = pts[i], pts[i + 1]; flat = abs(x1 - x0) > abs(y1 - y0)
        for j in (0, .5):
            k = (i + j) / n; w = max(1, round(wide(k))); x, y = lerp(x0, x1, j), lerp(y0, y1, j); o = (w - 1) / 2
            for m in range(w):
                a = m / (w - 1) if w > 1 else 0; q = (round(x), round(y - o + m)) if flat else (round(x - o + m), round(y)); out[q] = tone(k, a, i)
    return out
def inked(px, on, hair=()):                          # ink round a part, none where it lies on hair of his: hair parts by tone
    out = {}
    for (x, y) in px:
        for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if q not in px and q not in hair: out[q] = 'k'
    return {**out, **px}
BROWN = lambda k, a, i: 'u' if a < .4 and i % 5 != 3 else 'w'
SILVER = lambda k, a, i: 'u' if .4 < a < .7 and i % 6 > 3 else 'W' if a < .45 and k < .85 else 'w' if a > .75 or k > .9 else 'y'      # steel, brown still in it
BEARD4 = lambda k, a, i: 'y' if k > .7 else 'w' if a in (0, 1) or i % 3 == 1 and a > .5 else 'u'
TAIL4 = lambda k, a, i: 'w' if a > .6 or i % 4 == 3 else 'u'
def tied(at, tone, tie='r', n=2): return lambda k, a, i: tie if at <= i < at + n else tone(k, a, i)
def sheet(sway, A, B, ra, rb, n, tone, hem, f=1, stiff=1.6, late=.8, cols=7, floor=0):       # the cape: columns that hang from A .. B, filled; tone(u, v), hem(u) 0..1 how far down it reaches
    C = [spine(sway, (lerp(A[0], B[0], c / (cols - 1)), lerp(A[1], B[1], c / (cols - 1))), n, (lerp(ra[0], rb[0], c / (cols - 1)), lerp(ra[1], rb[1], c / (cols - 1))), stiff, late, f, floor) for c in range(cols)]; out = {}
    for c in range(cols - 1):
        for i in range(n * 2 + 1):
            v = i / (n * 2); j = min(n - 1, i // 2); g = i / 2 - j; p = [lerp(C[c][j][z], C[c][j + 1][z], g) for z in (0, 1)]; q = [lerp(C[c + 1][j][z], C[c + 1][j + 1][z], g) for z in (0, 1)]; m = max(1, math.ceil(2 * math.hypot(q[0] - p[0], q[1] - p[1])))
            for z in range(m + 1):
                u = (c + z / m) / (cols - 1)
                if v <= hem(u): out[round(lerp(p[0], q[0], z / m)), round(lerp(p[1], q[1], z / m))] = tone(u, v)
    return out
# ---- the roll: where the head sits (dx, dy) when it is upright, else the box of its hair, where the hair streams from and where the cape
ROLL = {
('right', 0): (0, 2), ('right', 1): (0, 3), ('right', 5): (0, 8), ('right', 6): (0, 3), ('right', 7): (0, 2), ('right', 8): (0, 1), ('down', 0): (0, 1), ('down', 8): (0, 1), ('up', 0): (-1, -1), ('up', 8): (-1, 0),
('right', 2): ((1, -11, 8, 0), (5, -10, -.4, -1), (-4, -10, -1, -.5)), ('right', 3): ((-6, -8, 5, 0), (4, -2, 1, -.2), (4, -12, .3, -1)), ('right', 4): ((-7, -11, 0, 0), (-5, -9, -1, -.3), (2, -3, -.4, .4)),
('down', 1): ((-7, -17, 6, -5), (0, -14, 0, -1), (0, -9, 0, -1)), ('down', 2): ((-7, -12, 6, -2), (0, -9, 0, -1), (0, -8, 0, -1)), ('down', 3): ((-7, -9, 6, 0), (0, -5, 0, -1), (0, -7, 0, -1)), ('down', 4): ((-7, -8, 6, 0), (0, -3, 0, -1), (0, -5, 0, -1)),
('down', 5): (None, None, (0, -3, 0, -1)), ('down', 6): (None, None, (0, -4, 0, -1)), ('down', 7): (None, None, (0, -9, 0, -1)),
('up', 1): ((-7, -17, 6, -14), None, (0, -9, 0, 1)), ('up', 2): ((-7, -17, 6, -14), None, (0, -9, 0, 1)), ('up', 3): ((-7, -16, 6, -13), None, (0, -8, 0, 1)), ('up', 4): (None, None, (0, -8, 0, 1)),
('up', 5): ((-7, -9, 6, 0), (0, -2, 0, 1), None), ('up', 6): ((-7, -8, 6, 0), (0, -4, 0, 1), (0, -7, 0, 1)), ('up', 7): ((-7, -17, 6, -4), (0, -7, 0, 1), (0, -8, 0, 1))}
def wrap(body, a, b, n, whole):                              # the cape goes round the ball with him: his outline drawn out to one side, folds along it, the hem last and torn
    out = {}; r = math.hypot(a, b) or 1; a, b = a / r, b / r; rows = {}; [rows.setdefault(y, []).append(x) for x, y in body]; hull = {(x, y) for y, X in rows.items() for x in range(min(X), max(X) + 1)} if whole else body
    for t in range(0 if whole else 1, n + 1):
        for (x, y) in hull:
            q = (round(x + a * t), round(y + b * t)); along = x * b - y * a
            if q not in body and q not in out and not (t == n and math.sin(along * 1.1) > .2): out[q] = 'w' if t == n or abs(along - 3) < 1 or along < -5 else 'u' if t == n - 1 and n > 3 else 'r'
    return out
def tumble(M, px, fr, d, level, f):                   # head over heels: the hair streams off the ball, the cape comes after it
    box, hair, cloth = ROLL[d, fr.i]; H, T, C = M['hair'], M['tail'], M['cape']; body = dict(px); behind, front = {}, {}
    if box and level == 5:
        for (x, y), c in px.items():
            if box[0] <= x <= box[2] and box[1] <= y <= box[3] and (c == 'u' or c == 'w' and ((x + 7) % 7 in (1, 2) if d != 'right' else (x + y) % 7 == 3)): body[x, y] = 'yWyuyWu'[(x + 7) % 7] if d != 'right' else 'WyuyyWu'[(x + y) % 7]
    if cloth and level > 3 and d == 'up':
        x, y, a, b = cloth; n = 9 if level == 5 else 8; S = sheet(C, (x - b * 4.5, y), (x + b * 4.5, y), (-b * .5, b * 2.4), (b * .5, b * 2.4), n, lambda u, v: patched(u, v, .55, .85, .4, .7) or ('w' if abs(u - .45) < .07 or u > .9 or v > .9 else 'u' if v > .74 else 'r'), lambda u: 1 - .16 * (math.sin(u * 23) > .5) * (level == 5), f)
        front.update({q: c for q, c in ink(S).items() if not (q in body and body[q] in 'soeW')})
    elif cloth and level > 3: behind.update(ink(wrap(body, cloth[2], cloth[3], 4 if level == 5 else 3, d == 'down')))
    if hair:
        x, y, a, b = hair
        if level == 2: Q = [(x - b * 3, y + a * 3, a - b * .5, b + a * .5, 5), (x + b * 3, y - a * 3, a + b * .5, b - a * .5, 5)]; W, tone = (lambda k: 4 - 2.5 * k), BROWN
        elif level == 5: Q = [(x, y, a, b, 9)]; W, tone = (lambda k: 1.2 + 2 * math.sin(k * 2.7)), SILVER      # one white streak
        else: Q = [(x, y, a, b, 13 if level == 3 else 10)]; W, tone = (lambda k: 2 + 2.2 * math.sin(k * 2.6)), tied(1, BROWN)
        Z = {}
        for x, y, a, b, n in Q: Z.update(lock(spine(T, (x, y), n, (a * 1.8, b * 1.8), .9, .5, f, 0), W, tone))
        if d == 'up': front.update(inked(Z, body))
        else: behind.update(ink(Z))
    return Look(body, behind, front)
def dress(h, fr, level):
    M = h.mem
    if 't' not in M: M['hair'], M['tail'], M['cape'] = Sway(.40, .2, .74), Sway(.34, .15, .80), Sway(.26, .10, .80, (-.06, 0), .05); M['t'] = None
    spec = None; hd = None
    if fr.act == 'roll':
        spec = ROLL[fr.dir if fr.dir != 'left' else 'right', fr.i]; hd = (0, fr.dir, spec[0] * (1 if fr.dir != 'left' else -1), spec[1]) if len(spec) == 2 else None
    else: hd = headof(fr.act, fr.dir, fr.i)
    dx, dy = (hd[2], hd[3]) if hd else (0, 6 if spec else 0)
    if M['t'] != h.t:
        for s in (M['hair'], M['tail'], M['cape']): s.tick(h.x + dx, h.y - h.lift + dy, fr.dir, h.t)
        M['t'] = h.t; o = M.get('open', 0); M['open'] = o + ({'idle': 0, 'walk': .3, 'run': .55, 'carry': .2, 'hurt': .3, 'roll': 0}.get(fr.act, 1) - o) * .45
    d = hd[1] if hd else fr.dir; f = 1
    px = dict(fr.px)
    if d == 'left': px = mirror(px); d = 'right'; f = -1; dx = -dx
    q = worn(M, px, fr, d, dx, dy, level, f) if hd else tumble(M, px, fr, d, level, f) if spec else Look(px)
    if f < 0: q = Look(mirror(q.body), mirror(q.behind), mirror(q.front), mirror(q.glow))
    if 'line' in M:                                   # half way into the next summer: older on one side of the line, on the other still the man before
        now, h.mem = h.mem, M['was']; was = dress(h, fr, level - 1) if level > 2 else Look(dict(fr.px)); h.mem = now; n = round(M['line']); z = 0 if M['side'] else 1; A, B = q.all(), was.all()
        px = {**{p: c for p, c in A.items() if p[z] < n}, **{p: c for p, c in B.items() if p[z] >= n and (z or p[0] < 8)}}; q = Look(px, glow={p: M['edge'] for p, c in px.items() if M['edge'] and p[z] in (n, n - 1) and c not in 'kW'})
    h.look_px = q.all(); return q
def flow(sway, d, f, much):                            # how far a px of the loose hair is carried: more the further it is from the brow
    gx, gy = sway.at(1); gx, gy = max(-1.6, min(1.6, gx * f)), max(-1.2, min(1, gy)); rx, ry = sway.at(4); rx = max(-1.6, min(1.6, rx * f))
    def disp(x, y):
        if d == 'right': k = max(0, min(1, (-1 - x + max(0, y + 16) * .4) / 9)); return min(1.5, rx * much * k), (min(1, gy) - 1 - max(0, -gx) * .5) * much * k
        k = max(0, min(1, (y + 17) / 7)) * min(1, (abs(x + .5) / 5 if d == 'down' else 1)); return rx * much * k, (gy - 1) * much * k * .8
    return disp
def warp(G, disp):                                    # bent by whole px, looked up backwards so that nothing tears; his face stays
    out = {}
    for x in range(-19, 19):
        for y in range(-27, -4):
            a, b = disp(x, y); q = (round(x - a), round(y - b)); c = G.get(q)
            if c == '~': c = '~' if (x, y) == q else None
            if G.get((x, y)) in ('~', 'o'): c = G[x, y]
            if c: out[x, y] = c
    return out
def worn(M, px, fr, d, dx, dy, level, f):
    H, T = M['hair'], M['tail']; at = lambda x, y: (x + dx, y + dy); base = _tpl(d if d != 'right' else 'right')
    g0 = HEAD[level, d]; bend = (lambda x, y: (0, 0)) if level > 2 else flow(H, d, f, 1.8)
    if level == 2: g0 = warp(g0, bend)
    G = {(x + dx, y + dy): c for (x, y), c in g0.items()}
    body = {q: c for q, c in px.items() if not ((q[0] - dx, q[1] - dy) in base and q not in G and q[1] - dy < -11 or (q[0] - dx, q[1] - dy) in base and px[q] == 'k' and q[1] - dy < -12 and G.get(q) != '~')}
    if fr.act == 'roll':
        rest = frame('idle', d, 0).px; box = {'right': (-8, -22, 5, -12), 'down': (-8, -22, 6, -11), 'up': (-8, -22, 6, -12)}[d]
        body = {(x, y): c for (x, y), c in px.items() if not (box[0] <= x - dx <= box[2] and box[1] <= y - dy <= box[3] and (c not in 'rip' or d == 'up'))}; head = {(x, y): (rest.get((x - dx, y - dy), 'k') if c == '~' else c) for (x, y), c in G.items()}
    else: head = {q: (px.get(q, 'k') if c == '~' else c) for q, c in G.items()}
    body = {**body, **inked(head, {}, {q for q, c in body.items() if c == 'r' and q[1] - dy >= -10} if d == 'down' else ())}
    if level > 2:
        for q in {'down': ((-3, -14), (-3, -11))[:2 if level == 3 else 1]}.get(d, ()): head[at(*q)] = body[at(*q)] = 'r' if level == 3 else 'e'
    hair = set(head); behind, front = {}, {}; C = M['cape']; at_ = lambda x, y: (lambda b: at(x + b[0], y + b[1]))(bend(x, y)); L = lambda sway, x, y, n, rest, stiff, wide, tone, late=.55: lock(spine(sway, at_(x, y), n, rest, stiff, late, f, 2, .1), wide, tone); nx, ny = fr.neck; nx = nx if f > 0 else -1 - nx
    if fr.act == 'roll': nx, ny = (-2 if d == 'right' else 0) + dx, (-10 if d != 'up' else -11) + dy
    if level == 2:
        for x, y, n, g in dict(down=((-7, -11, 4, (-.5, 1)), (6, -11, 4, (.6, 1))), right=((-7, -12, 5, (-.7, 1)), (-4, -11, 4, (-.2, 1))), up=((-5, -11, 4, (-.3, 1)), (0, -11, 4, (0, 1)), (4, -11, 4, (.3, 1))))[d]: front.update(L(H, x, y, n, g, .6, lambda k: 3 - 2 * k, BROWN))
        front = inked(front, body, hair)
    if level == 3:
        x, y, g, st = dict(down=(5, -15, (1.6, -.2), .5), right=(-5, -18, (-1.2, -1), .5), up=(0, -17, (.2, -.3), .2))[d]; tail = L(T, x, y, 13, g, st, lambda k: 2 + 2.2 * math.sin(k * 2.6), tied(1, BROWN))
        if d == 'up': front = inked(tail, body, hair)
        else: behind = ink(tail)
        low = max((q[1] for q, c in body.items() if c == 'r'), default=0); body = {q: 'u' if d != 'down' and c == 'r' and (q[1] > low - 2 or q[1] == low - 2 and q[0] % 3 == 0) and q[1] > ny + 3 else c for q, c in body.items()}
        if d == 'down': front.update(inked({(x + nx, y + ny): c for (x, y), c in SCARF.items()}, body, hair))
        elif d == 'right': front.update(inked(L(H, 2.5, -11, 3, (.2, 1.4), 1.5, lambda k: (5, 5, 4, 2)[round(k * 3)], BROWN), body, hair))
    if level > 3:
        o = M['open']; old = level == 5; keep = {q: c for q, c in body.items() if q in head or c in 'oes'}; n = 12 if old else 11
        def red(u, v, folds=(.30, .68), side=.93): return 'w' if (old and v > .93) or side < u or any(abs(u - p - (p - .5) * .1 * v) < .036 for p in folds) and v > .2 else 'u' if v > (.80 if old else .92) else 'r'
        def patch(u, v): return patched(u, v, .42, .62, .50, .72) or red(u, v)
        torn = (lambda u: 1 - .14 * (math.sin(u * 23) > .55) - .1 * (math.sin(u * 41 + 1) > .7)) if old else (lambda u: 1)
        if d == 'down':
            w = .62 if old else .40; behind = ink(sheet(C, (nx - 5, ny), (nx + 6, ny), (-w, .8), (w, .8), n, lambda u, v: red(u, v) if abs(u - .5) > .3 else 'w', lambda u: torn(u) * (1 - .5 * min(1, o * 1.6) * (abs(u - .5) < .31)), f))
            if old:
                half = lambda a, b, ra, rb, out: sheet(C, (nx + a, ny + 1), (nx + b, ny + 1), (ra, 1), (rb, 1), 8, lambda u, v: patched(u, v, .3, .95, .45, .75) if out < 0 and patched(u, v, .3, .95, .45, .75) else 'w' if (u > .8 if out > 0 else u > .85) or abs(u - .42) < .1 and v > .35 else 'u' if v > .86 else 'r', lambda u: 1 - .16 * (math.sin(u * 9 + out) > .5), f, floor=-1)
                S = {**half(-8, -4 - o, -.10, -.02 - .5 * o, -1), **half(5 + o, 9, .02 + .5 * o, .10, 1)}; behind = ink(sheet(C, (nx - 7, ny), (nx + 8, ny), (-.1, 1), (.1, 1), 9, lambda u, v: 'w', lambda u: .72 + .28 * (abs(u - .5) > .36), f, floor=-2))
            else: S = sheet(C, (nx - 5, ny), (nx + 5 - 7 * o, ny), (-.35, .9), (.2 - .5 * o, 1), 9, lambda u, v: patched(u, v, .2, .5, .5, .8) or red(u, v, (.12, .6), .9), lambda u: 1 - .62 * u, f)
            for q, c in list(body.items()):
                if c == 'k' and -7 < q[1] < -1 and all((q[0] + a, q[1] + b) in body for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))): body[q] = 'w'
                elif c == 'k' and q[1] >= -1 and behind.get((q[0], q[1] + 1), 'k') != 'k' and behind.get(q, 'k') != 'k': del body[q]
        elif d == 'right':
            far = [(x if f > 0 else -1 - x, y) for (x, y), a in fr.part.items() if a == 'cloth']; e = min(far, key=lambda q: q[0] - q[1] * .8, default=(-3, -1)); g = (e[0] - nx, max(-2, e[1] - ny)); r = math.hypot(*g) or 1; w = M.setdefault('fly', [g[0] / r, g[1] / r]); w[0] += (g[0] / r - w[0]) * .5; w[1] += (g[1] / r - w[1]) * .5
            S = sheet(C, (nx - 3, ny), (nx + (3 if old else 2) - 3 * o, ny), (w[0] * (.8 if old else 1) - (.28 if old else .15), w[1]), (.12 + (w[0] * .5 - .12) * o, 1), n, lambda u, v: patched(u, v, .3, .62, .5, .74) or red(u, v, (.34, .7), .9), lambda u: torn(u) * (1 - .32 * u * u), f)
        else: w = .14 if old else .35; a = 8 if old else 4; S = sheet(C, (nx - a, ny), (nx + (7 if old else 5), ny), (-w - .12 * o, .8), (w + .12 * o, .8), n, patch, lambda u: torn(u) * (1 - o * (.16 + .09 * math.sin((M['t'] or 0) * .55 + u * 7))), f, floor=-1 if old else 0)
        if d == 'up' and o > .5: keep.update({q: px[q] for q, a in fr.part.items() if a == 'tunic' and q[1] < -5 and px.get(q, 'k') != 'k'})
        F = {(x + nx + (d != 'right'), y + ny): c for (x, y), c in FOLD[level, d].items()}; body = {**body, **inked({**S, **F}, {}, hair), **keep}
    if level == 4:
        t = tied(1, TAIL4, 's' if d != 'down' else 'r', 1)
        if d == 'down': front = {**inked(L(T, 5, -11, 8, (.3, 1), .3, lambda k: 3.4 - 2.2 * k, t), body, hair), **inked(L(H, 0, -10, 4, (0, 1.4), 1.5, lambda k: (8, 7, 6, 4, 2)[round(k * 4)], BEARD4), body, hair)}
        elif d == 'right': front = {**inked(L(T, -6, -13, 11, (-1.6, .7), .8, lambda k: 3.8 - 2.6 * k, t), body, hair), **inked(L(H, 2.5, -11, 5, (.2, 1.4), 1.5, lambda k: (6, 5, 5, 4, 3, 1)[round(k * 5)], BEARD4), body, hair)}
        else: front = inked(L(T, 0, -13, 11, (0, 1), .3, lambda k: 4 - 2.8 * k, t), body, hair)
    if level == 5:                                    # half tied: what is swept back is held at the crown, the rest falls behind his neck
        W = lambda k: 4 - 2 * k; Z = {}
        for x, y, n, g in dict(down=((6, -12, 6, (.25, 1)),), right=((-6, -12, 7, (-.35, 1)),), up=((-5, -11, 4, (-.2, 1)), (5, -11, 4, (.2, 1)), (0, -13, 9, (0, 1))))[d]: Z.update(L(T, x, y, n, g, .7, W if d == 'up' else (lambda k: 2) if d == 'down' else lambda k: 4.4 - 2.2 * k, SILVER))
        front = inked(Z, body, hair)
        if d == 'down': body.update({q: 's' if 0 <= q[0] - nx < 2 else 'u' for q in ((x + nx, ny + 5) for x in range(-3, 5)) if body.get(q) in ('u', 'w')})
        if d in BEARD: front.update(inked({at(x, y): c for (x, y), c in BEARD[d].items()}, body, hair))
    if fr.act == 'roll': body = {(x, y): c for (x, y), c in body.items() if c != 'k' or any(body.get((x + a, y + b), 'k') != 'k' for a in (-1, 0, 1) for b in (-1, 0, 1))}
    return Look(body, behind, front)
def patched(u, v, u0, u1, v0, v1):                    # a square of other cloth sewn on
    if u0 <= u <= u1 and v0 <= v <= v1: return 'n'
# ---- what the summer sheds: born on the ground behind his heels, laid into the grass layer under every figure, so it can never lie over him;
# it stays low and leaves to one side with the wind. 2 dry straw, 3 down of thistles, 4 grasshoppers and dust, 5 no thing at all: the low light on what is there
U = random.uniform
BITS = dict(straw=('.ss|su.', 'ss.|.us', 's..|.su', '..s|us.'), down=('.W.|WWy|.w.', 'WW.|yWy|..w', '.WW|yW.|w..'), hop=('..w|uu.', 'uuw'), mote=('s.|os', '.s|so', 'ss|o.'), dry=('uu.|.wu', '.uw|u..'))
BITS = {n: [{(x, y): c for y, r in enumerate(t.split('|')) for x, c in enumerate(r) if c != '.'} for t in T] for n, T in BITS.items()}
def lee(h): return -h.f if h.dir in ('left', 'right') else -1      # the side the wind takes things to: away from his way, never past him
def heel(h, k=0): f = h.f if h.dir in ('left', 'right') else 0; return h.x - (6 + k) * f + (0 if f else lee(h) * 5), h.y - 1 + (3 if h.dir == 'up' else -2 if h.dir == 'down' else 0)
def bit(c, kind, x, y, way, power=1.0, wait=0, lift=1.0):          # one small thing on its way: way -1 1 the side it leaves to
    T = BITS[kind]; q = [x, y, 1.0, way * power * U(.7, 1.2), U(-.12, .16), lift * U(.7, 1.2)]; t0, r, lie = c.t + wait, random.randrange(9), [None]
    def d(sc, t):
        k = t - t0
        if k < 0: return
        if kind in ('down', 'mote'):
            n = 30 if kind == 'down' else 20
            if k >= n: return
            q[3] = q[3] * .94 + way * .05; q[2] = min(7, max(1, q[2] + (q[5] + math.sin(k * .35 + r) * .5) * .3)); q[5] *= .9; q[0] += q[3]; q[1] += q[4]
            px = T[(r + k // 7) % len(T)]; px = dict(list(px.items())[:3]) if k > n - 6 else px
        else:
            if lie[0] is None:
                q[0] += q[3]; q[1] += q[4]; q[2] += q[5]; q[5] -= .2 if kind == 'hop' else .13; q[3] *= .99 if kind == 'hop' else .95
                if q[2] <= 0: q[2] = 0; lie[0] = k
            elif k - lie[0] > 14: return
            px = T[(0 if lie[0] is None else 1)] if kind == 'hop' else T[(r + (lie[0] or k) // 4) % len(T)]; px = dict(list(px.items())[:2]) if lie[0] is not None and k - lie[0] > 10 else px
        if q[2] > 1.5: sc.flat(Cell({(0, 0): 'g', (1, 0): 'g'}), q[0], q[1] + 1)
        sc.flat(Cell({(a if q[3] >= 0 else 1 - a, b - 1): v for (a, b), v in px.items()}, kind == 'mote'), q[0], q[1] - q[2])
    c.each.append(d)
def veil(c, x, y, up, long, high, vx, n, wait=0, z=None):          # dust the wind draws out: a thin torn band, its lower edge dark; z None: in the grass, under every figure
    t0 = c.t + wait; r = random.randrange(99)
    def d(sc, t):
        k = (t - t0) / n
        if not 0 <= k < 1: return
        px = {}; L = long * (.5 + .5 * EASE['out'](min(1, k * 2)))
        for a in range(round(L)):
            u = a / L; w = high * math.sin(math.pi * u) ** .7 * (.75 + .5 * soft(a, r, r)); m = round(math.sin(a * .21 + r + t * .12) * 1.4)
            for b in range(round(w)):
                if soft(a + t * .6, b * 2.4 + r, r) > .30 + k * .5: px[round(a - L / 2), m - b] = 'u' if b < w * .45 else 's'
        px = {q: v for q, v in px.items() if (q[0] + 1, q[1]) in px or (q[0] - 1, q[1]) in px}; at = x + vx * (t - t0), y - up
        if z is None: sc.flat(Cell(px), *at)
        else: sc.put(Cell(px), at[0], y, lift=up, shadow=False, z=z)
    c.each.append(d)
def bent(c, x, y, spots, tip, n=24):                               # grass laid over: a blade of 4 to 5 px each, dark root, lit tip; it stands up again one by one within 40 frames
    t0 = c.t; S = [(round(x + a), round(y + b), f, m, n + 14 * noise2(i, m, 3)) for i, (a, b, f, m) in enumerate(spots)]
    def d(sc, t):
        k = t - t0
        for a, b, f, m, end in S:
            if k < end: L = m if k < end - 5 else 2; sc.flat(Cell({(i * f, -(i * i) // 9 if L > 2 else -i): tip if i > L - 3 and k < 9 else 'g' for i in range(L)}), a, b)
    c.each.append(d)
def swath(c, x, y, f, r, n, tip): bent(c, x, y, [(f * r * math.cos(a) + U(-1, 1), r * .5 * math.sin(a), f, 4 + i % 2) for i in range(n) for a in [math.radians(-75 + 150 * (i + .5) / n + U(-6, 6))]], tip)      # what the edge went over
# ---- 5: the sun stands low and to the left of him, for good
def laid(px0, sc, x, y, k, turn=0.0, tone='g', torn=0):            # the shadow of a figure's px, long on the grass away from the low sun; torn 0..1 eats it from its end
    a = math.radians(24 + turn); u, v = math.cos(a) * 1.25 * k, math.sin(a) * .8 * k; px = {}
    for (p, q) in px0:
        if q <= 0:
            for j in (0, .5):
                if torn and soft(p * 2 + 7, q * 1.2, 5) * .5 - q / 24 > 1.45 - torn * 1.5: continue
                px[round(p * .55 + (j - q) * u), round((j - q) * v - p * .2) + 1] = tone
    sc.flat(Cell(px), x, y)
def evening(sc, h, k=1.0, turn=0.0, tone='g'): q = getattr(h, 'look_px', None) if h.level > 1 else None; laid(q or h.frame().px, sc, h.x, h.y, k, turn, tone)
def edge(px, tone):                                                # the one px of him that the low sun finds: inside the ink, on the left and on the crown
    return {(x, y): tone for (x, y), c in px.items() if c not in 'k' and ((x - 1, y) not in px or px[x - 1, y] == 'k' and (x - 2, y) not in px or px.get((x, y - 1)) == 'k' and (x, y - 2) not in px and y < -6)}
def warm(k, n): return 's' if k < n * .6 else 'o'
def lit(c, foe, long, n):                                          # a blow lands and for a moment the sun is on the foe: a warm edge, its shadow flung out long, the grass beside it takes the light
    t0 = c.t; y0 = foe.y; tuft = [(6 + 7 * i, (-3, 6, 0, 8)[i % 4] + 3 * i, 1, 4) for i in range(2 if long < 1.7 else 4)]
    def d(sc, t):
        k = t - t0
        if k >= n or foe.hidden: return
        px = foe.cell().px; laid(px, sc, foe.x, foe.y, long * EASE['out'](min(1, (k + 1) / 4)), torn=.35 + .65 * max(0, k - 3) / (n - 3)); sc.put(Cell(edge(px, warm(k, n)), True), foe.x, foe.y, lift=foe.lift, shadow=False, z=foe.z + .6)
    c.each.append(d); bent(c, foe.x + 6, foe.y, tuft, 's', 6)
def sunlit(sc, h):                                                 # his own evening: the long shadow, longer for a breath after a blow, and the warm edge on him
    m = h.mem; w = m.get('sun', 0); m['sun'] = max(0, w - 1); evening(sc, h, 1 + .55 * EASE['both'](min(1, w / 9)))
    if w > 2 and h.flash <= 0: sc.put(Cell(edge({**h.look_px}, 's' if w > 5 else 'o'), True), h.x, h.y, lift=h.lift, shadow=False, z=h.z + .53)
def live(c, h, level):
    m = h.mem; still = abs(h.vx) + abs(h.vy) < .2
    if 'over' not in m: m['over'] = 1; h.over = [sunlit] if level == 5 else []
    t = h.t + h.phase0 * 3 + level * 13
    if still and h.act == 'idle' and level < 5 and t % 64 == 0: x, y = heel(h); bit(c, {2: 'straw', 3: 'down', 4: 'hop'}[level], x, y, lee(h), .9, lift=1.2 if level != 4 else 1.4)
def step(c, h, level, run):
    m = h.mem; m['n'] = n = m.get('n', 0) + 1; x, y = heel(h); w = lee(h)
    if level == 2 and (run or n % 2): bit(c, 'straw', x, y, w, 1.0 if run else .6)
    elif level == 3 and (run or n % 2): bit(c, 'down', x, y, w, .9 if run else .5, lift=1.6 if run else 1)
    elif level == 4:
        if n % (2 if run else 3) == 0: bit(c, 'hop', x, y, w, 1.4, lift=1.5)
        elif run: veil(c, x, y + 1, 0, 11, 3, w * .7, 12)
    elif level == 5:
        side = 2 if n % 2 else -2; bent(c, x, y + side, [(0, 0, w, 5), (2 * w, -2, w, 4)], 's')
        if run and n % 2: bit(c, 'mote', x, y, w, .5)
def rolled(c, h, level):
    f = h.f
    if level < 4: [bit(c, {2: 'straw', 3: 'down'}[level], h.x + f * k * 10 - 6 * f, h.y - 1, -f, U(.6, 1.3), 2 + k * 3, 1.5) for k in range(5)]
    elif level == 4: [bit(c, 'hop', h.x + f * k * 18 - 6 * f, h.y - 2, -f, 1.5, 2 + k * 5, 1.7) for k in range(3)]; [veil(c, h.x + f * k * 14 - 4 * f, h.y + 1, 0, 16, 3, -f * .6, 15, 2 + k * 4) for k in range(3)]
    else: bent(c, h.x, h.y, [(f * k * 6 - 4 * f, (k * 5 % 7) - 3, f, 4 + k % 2) for k in range(8)], 's')
BIG = ('l3', 'heavy', 'heavy2')
def struck(c, h, level, move):
    if move in BIG and level == 5: h.mem['sun'] = max(h.mem.get('sun', 0), 4)
def landed(c, h, level, move, foe):
    f = h.f; big = move in BIG; x, y = foe.x + 7 * f, foe.y - 1
    if level == 5: lit(c, foe, 2.3 if big else 1.6, 10 if big else 7); h.mem['sun'] = 11 if big else 7; big and swath(c, h.x + 4 * f, h.y, f, 20, 4, 's'); return
    swath(c, h.x + 4 * f, h.y, f, 19, 8 if big else 4, {2: 's', 3: 'y', 4: 'u'}[level])
    if level == 2: [bit(c, 'straw', x + U(-3, 3), y + U(-3, 3), f, U(1.2, 2.4), k // 2, 1.7) for k in range(5 if big else 2)]
    elif level == 3: [bit(c, 'down', x + U(-3, 3), y + U(-3, 3), f, U(.9, 2.2), k, 2) for k in range(5 if big else 2)]
    else: [bit(c, 'hop', x, y + 4 * k - 4, f, 1.5 + .3 * k, k * 2, 1.5 + .2 * k) for k in range(3 if big else 1)]; [veil(c, x + 5 * k * f, y + 5 * k - 2, 0, 26, 4, f * 1.1, 16, k * 3) for k in range(2 if big else 1)]
# ---- the change: a run of summers in under a second. his shadow is the hand of the clock
def wheel(c, h, n, turns, end=0):                     # the sun goes round him: n frames, eased, so many turns
    t0 = c.t
    def d(sc, t):
        k = (t - t0) / n
        if 0 <= k < 1: q = k * k * (3 - 2 * k); evening(sc, h, .55 + .45 * abs(math.cos(q * turns * math.pi)), q * turns * 360 + end)
    c.each.append(d)
def grown(c, h, n, cut):                              # dry grass stands up behind him and beside him, never before him; then the wind takes it, stalk by stalk, to one side
    t0 = c.t; S = [(x, y, high, i * 3 % 5) for i, (x, y, high) in enumerate(((-17, 1, 8), (-15, -4, 13), (-12, -2, 11), (-9, -6, 15), (-5, -7, 12), (0, -8, 13), (4, -7, 11), (8, -6, 15), (11, -3, 12), (14, -5, 14), (17, 0, 9)))]
    def d(sc, t):
        k = t - t0
        for i, (x, y, high, late) in enumerate(S):
            if k >= cut + (18 - x) / 6: continue
            g = high * EASE['out'](max(0, min(1, (k - late) / (n - 5)))); lean = -math.sin(k * .3 + i) * .6 - max(0, k - cut + 5) * .5; px = {}
            for j in range(round(g)): b = round(lean * (j / high) ** 2 * 2); px[b, -j] = 'u' if j < 3 else 's'; px.setdefault((b + 1, -j), 'w' if j < 3 else 'u')
            if g > 6: b = round(lean * 2 * (g / high) ** 2); px.update({(b, -round(g)): 's', (b - 1, -round(g) - 1): 's', (b, -round(g) - 1): 'o', (b - 1, -round(g) - 2): 's'})
            sc.flat(Cell(px), h.x + x, h.y + y)
    c.each.append(d)
    for x, y, high, late in S[::2]: bit(c, 'straw', h.x + x, h.y + y, -1, 2.0, round(cut + (18 - x) / 6), 1.6)
def thistles(c, h, blow):                             # four thistles behind him, two to a side: they grow, flower, go to seed; the pull of his hair sends the white heads off to one side
    t0 = c.t; S = ((-17, -1, 9, 0), (-12, -5, 13, 2), (11, -5, 12, 1), (16, -2, 10, 3))
    def d(sc, t):
        k = t - t0
        for i, (x, y, high, late) in enumerate(S):
            if k > blow + 14 + i * 2: continue
            g = round(high * EASE['out'](max(0, min(1, (k - late) / 6)))) if k < blow + 9 else max(0, round(high * (1 - (k - blow - 8) / 7))); px = {(0, -j): 'w' for j in range(g)}; px.update({(1, -j): 'g' for j in range(g)})
            if g > 5: px.update({(-1, -4): 'g', (-2, -5): 'w', (2, -6): 'g', (3, -7): 'w'})
            if g > 6 and k < blow + i: b = -g; px.update({(-1, b): 'w', (0, b): 'u', (1, b): 'w', **({(-1, b - 1): 'p', (0, b - 1): 'i', (1, b - 1): 'p', (0, b - 2): 'i'} if k < blow - 4 + i else {(-1, b - 1): 'W', (0, b - 1): 'W', (1, b - 1): 'y', (0, b - 2): 'W', (-1, b - 2): 'W', (1, b - 2): 'W'})})
            sc.flat(Cell(px), h.x + x, h.y + y)
    c.each.append(d)
    for i, (x, y, high, late) in enumerate(S): [bit(c, 'down', h.x + x, h.y + y - high * .6 * (j == 0), -1 if x < 0 else 1, 1.4, blow + i + j * 2, .6) for j in (0, 1)]
def whip(h, x, y=0):                                  # a pull at all that hangs on him
    for q in ('hair', 'tail', 'cape'):
        if q in h.mem: h.mem[q].d[0] += x; h.mem[q].d[1] += y
def turn_(h, to, k, n, a, b, edge=None, side=False):   # he changes along a line that runs over him, k 0..n: what it has passed is the new man
    if k == 0: old = h.mem; h.set_level(to); h.mem.update(was=old, side=side, edge=edge)
    if k < n: h.mem['line'] = lerp(a, b, EASE['both'](k / (n - 1)))
    elif 'line' in h.mem: [h.mem.pop(q) for q in ('line', 'was', 'side', 'edge')]
def rise(c, h, level):
    if level == 2:                                    # one summer long he stood still
        grown(c, h, 12, 12); wheel(c, h, 18, 1)
        for k in range(22):
            if k >= 7: turn_(h, 2, k - 7, 6, -24, 2)
            if k in (13, 15, 17): whip(h, -.5, -.15)
            yield
    elif level == 3:                                  # he turns away to tie it back; the thistles have gone to seed
        wheel(c, h, 19, 2); thistles(c, h, 11)
        for k in range(22):
            h.dir = 'down' if k < 3 else 'left' if k < 5 else 'up' if k < 13 else 'right' if k < 15 else 'down'
            if k == 9: h.set_level(3)
            if k == 10: whip(h, -.7, -1.1)
            if k == 15: whip(h, .5, -.4)
            yield
        h.dir = 'down'
    elif level == 4:                                  # a dry year: the wind draws dust past him in thin veils, and where it has passed he is older
        wheel(c, h, 21, 3)
        for i, (y, up, l, high) in enumerate(((-5, 15, 40, 5), (-2, 7, 50, 6), (-4, 22, 32, 4), (-1, 1, 54, 6), (-5, 13, 36, 5), (-3, 4, 44, 6))): veil(c, h.x - 58, h.y + y, up, l, high, 5.2, 21, i * 2)
        for k in range(24):
            if 3 < k < 17: whip(h, .13, -.03)
            if k >= 8: turn_(h, 4, k - 8, 6, -13, 14, 'u', True)
            if k in (10, 14, 18): bit(c, 'hop', h.x + 8, h.y - 2 + k % 3, 1, 1.7, 0, 1.8)
            yield
    else:                                             # the sun stays low for good: the silver runs down him from the crown
        wheel(c, h, 9, 1)
        for k in range(22):
            if k >= 4: turn_(h, 5, k - 4, 12, -27, 4, 's')
            if k in (8, 11, 14): bit(c, 'mote', *heel(h), -1, .7)
            if k == 16: whip(h, -.6, -.5); h.mem['sun'] = 12
            yield
# ---- the passives. a blow of the foe is read on a bar over it: the lit part is when a parry counts, the white mark is now
def parry_keys(frames, at):                           # the strip knows light and heavy: the parry key is drawn in the picture's corner, lit from its press on
    for f, im in enumerate(frames):
        on = any(a <= f < a + 6 for a in at); w = keys.width('parry') + 6; im.paste(RGB['W'] if on else RGB['n'], (2, 2, 2 + w, 11))
        if not on: im.paste(RGB['k'], (3, 3, 1 + w, 10))
        keys.write(im, 5, 4, 'parry', RGB['k'] if on else RGB['y'])
    return frames
def wipe(frames, at, n=4):                            # from one try to the next: the new picture comes in from the left over n frames, none is empty
    old = frames[at - 1]; w, h = old.size
    for i in range(n): x = round(w * (i + 1) / (n + 1)); frames[at + i].paste(old.crop((x, 0, w, h)), (x, 0))
    return frames
class Tell:                                           # the bar over a foe while it winds up: open .. HIT is the window, now walks along it
    HIT = 26
    def __init__(s, c, foe, open_, was=None): s.foe, s.open, s.was, s.now, s.done = foe, open_, was, 0, 0; c.each.append(s.draw)
    def draw(s, sc, t):
        if s.done > 12: return
        if s.done: s.done += 1
        px = {(x, y): 'k' for x in range(-1, s.HIT + 2) for y in range(-1, 4)}; px.update({(x, y): 'n' for x in range(s.HIT + 1) for y in range(3)}); px.update({(x, y): 's' if s.was is None or x >= s.was else 'o' for x in range(s.open, s.HIT + 1) for y in range(3)}); px.update({(min(s.HIT, s.now), y): 'W' for y in range(-2, 5)}); sc.over(Cell({(x - s.HIT // 2, y): v for (x, y), v in px.items()}, True), s.foe.x, s.foe.y - 28)
def notch(foe): foe.over = [lambda g: {(0, -19): 'W', (1, -19): 'k', (1, -18): 'W', (2, -18): 'k', (2, -17): 'W', (3, -17): 'k', (-1, -18): 'k', (0, -17): 'k', (1, -16): 'k', (0, -20): 'k', (0, -18): 'k'}]
def ward(m, up):                                      # his parry: the blade goes up before him and stands there up frames, then it sinks
    m.act, m.arc = 'chop', 'chop'
    for k in range(up + 5): m.i, m.ph = (0, 0) if k < up else (3, 4); yield
    m.act, m.arc = 'idle', None
def assault(c, m, foe, open_, was, press, at, clean, start=0):       # one blow of a foe, a frame a step of the bar; he presses at step press; the blade stands as long as the window is
    H = Tell.HIT; x0 = foe.x; w = None; foe.held_ = True; way = 1 if m.x > foe.x else -1; tell = Tell(c, foe, open_, was)
    for k in range(start, H + 1):
        tell.now = k; foe.lean = (-.35 if k < H - 5 else .5) * way * min(1, (k - start) / 8) * foe.f; foe.x = x0 - way * 5 * EASE['out'](min(1, (k - start) / 12)) if k < H - 5 else lerp(x0 - way * 5, m.x - way * 15, EASE['into']((k - H + 6) / 6))
        if k == press: at.append(len(c.sc.frames)); w = ward(m, H - open_)
        if w and next(w, 'end') == 'end': w = None
        yield
    foe.lean = 0; tell.done = 1; foe.held_ = False
    if clean: c.hit(m.x + 9 * m.f, m.y, 11, 0, True, 10, 3); foe.hit(2.2 * -way, 0, 1.2, 26, scrap=False); whip(m, -.5 * m.f, -.3); m.tell('landed', 'l1', foe); m.act, m.arc = 'back', 'back'
    else: m.act, m.arc, m.i = 'hurt', None, 0; m.flash = 3; c.hit(m.x, m.y, 10, 0 if way > 0 else 180, False, 9, 2); c.jolt = 4
    for k in range(10 if clean else 14):
        if clean: m.i, m.ph = (1, 2) if k < 2 else (2, 3) if k < 5 else (3, 4)
        else: m.x += way * 1.6 * (1 - k / 14)
        yield
    m.act, m.arc = 'idle', None
def known():                                          # 3: a foe he has parried once gets a wider window, that foe only
    c = Field(); m = Man(c, SELF, 3, 74, 66, 'right'); a = Foe(c, 108, 66); b = Foe(c, 200, 66); at = []
    def go():
        keys.say('first time: press late, the window is short'); yield from m.stand(6); yield from assault(c, m, a, 20, None, 22, at, True); notch(a)
        keys.say('parried once: he knows this foe now'); a.way = lambda: (108, 66) if abs(a.x - 108) > 3 else None; a.speed = 1.4; yield from m.stand(11); a.way = None; a.dir = 'left'
        keys.say('its window is twice as long: early is fine'); yield from assault(c, m, a, 14, 20, 15, at, True)
        keys.say('another foe, never parried yet'); a.way = lambda: (230, 40); a.speed = 3; b.way = lambda: (108, 66) if abs(b.x - 108) > 4 else None; b.speed = 5; yield from m.stand(16); b.x = 108; b.way = None; b.dir = 'left'
        keys.say('pressed as early: the blade is down again'); yield from assault(c, m, b, 20, None, 15, at, False); yield from m.stand(12, 'right')
    return parry_keys(c.film(go(), n=168), at)
class Wind:                                           # his stamina under him: five pips
    def __init__(s, c, m, full=5): s.m, s.n, s.lit, s.shake = m, full, 0, 0; c.each.append(s.draw)
    def draw(s, sc, t):
        px = {(x, y): 'k' for x in range(-1, 26) for y in range(-1, 4)}
        for i in range(5): px.update({(i * 5 + a, b): ('W' if s.lit > 0 and s.lit % 4 > 1 else 's' if s.lit > 0 else 'l') if i < s.n else 'n' for a in range(4) for b in range(3)})
        s.lit -= 1; s.shake -= 1; sc.over(Cell({(x - 12, y): v for (x, y), v in px.items()}, True), s.m.x + (s.shake % 2 if s.shake > 0 else 0), s.m.y + 8)
def free():                                           # 5: after a clean parry the next blow costs nothing; then the same two keys at level 4
    c = Field(); at = []; m = Man(c, SELF, 5, 66, 64, 'right'); a = Foe(c, 100, 64); w = Wind(c, m, 2)
    def heavy(cost, last=False):
        keys.tap('heavy'); w.n -= cost; w.shake = 8 if cost else 0; yield from m.strike('heavy', foes=[a], up=0, vx=.9, last=last)
    def go():
        keys.say('level 5: stamina for one heavy'); yield from m.stand(5, 'right'); yield from assault(c, m, a, 20, None, 22, at, True, 6)
        w.lit = 16; keys.say('a clean parry: the next blow is free'); yield from m.stand(2); yield from heavy(0); w.lit = 0
        keys.say('so there is one more in him'); yield from heavy(2, True); yield from m.stand(8)
        c.bits.clear(); c.puffs.clear(); c.cut = len(c.sc.frames); m.set_level(4); m.over = []; m.x, m.last, m.dir, w.n = 66, (66, 64), 'right', 2; a.x, a.vx, a.stunned, a.dir = 100, 0, 0, 'left'
        keys.say('level 4, the same keys'); yield from m.stand(6, 'right'); yield from assault(c, m, a, 20, None, 22, at, True, 6)
        yield from m.stand(2); keys.say('the first heavy takes it all'); yield from heavy(2, True)
        keys.say('and there is no second one'); keys.tap('heavy'); w.shake = 14; yield from m.stand(18)
    return parry_keys(wipe(c.film(go(), n=170), c.cut), at)
SELF = sys.modules[__name__]
PASSIVES = {3: known, 5: free}
