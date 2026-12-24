# rook.py: The Rook: black feathers under his red scarf, a row more a level, they fall off him and never quite run out.
# 2 one row under the scarf; 3 two rows to the elbows, the red cape below; 4 three rows to the hem, red between their tips; 5 all of him, ragged, two long tail feathers behind.
from him import *
N4 = ((1, 0), (-1, 0), (0, 1), (0, -1))
# ---- one feather: 4 wide and long, its left edge lit, the tip round and rust, black inside. ang: degrees its point turns from straight down, to the right plus; light 2 lit, 1 in the shade: a wine edge
TIP = {2: ('ukkk', 'ukkk', 'ukkw', '.uu.', '.kk.'), 1: ('wkkk', 'wkkk', 'wkkw', '.uw.', '.kk.')}
STAND = ('ukkk', 'ukkk', '.ukk', '.uk.', '..k.')           # one that stands runs out in a point
def whole(v): return math.floor(v + .5)
def feather(px, x, y, ang, n, light, stands=False):                # x, y the middle of its root; n long, a shade px under the tip
    a = (ang + 180) % 360 - 180; flat = 48 < abs(a) < 132; up = abs(a) >= 132; T = STAND if stands else TIP[2 if flat or up else light]; t = math.tan(math.radians(90 - abs(a) if flat else a if not up else 180 - a)); t = max(-1.1, min(1.1, t)); x, y = whole(x), whole(y)
    for i in range(n + 1):
        for c, q in enumerate(T[max(0, 4 - (n - i))]):
            if q == '.': continue
            if n > 6 and i < n - 5 and q == 'u': q = 'k'
            if flat: px[x + i * (1 if a > 0 else -1), whole(y - 2 + c + t * i)] = q
            else: px[whole(x - 2 + c + t * i), y + (-i if up else i)] = q
# the rows of a level from the hem up: (x, tip, ang, long, light), x and the tip's place from the middle of his neck; rows lie like a pine cone's
ROW = dict(
  down={2: [[(-5, 6, -18, 5, 2), (6, 6, 18, 5, 1), (-2, 6, 0, 5, 2), (2, 6, 0, 5, 2)]],
    3: [[(-6, 8, -8, 5, 2), (7, 8, 8, 5, 1), (-4, 9, 0, 6, 2), (0, 9, 0, 6, 2), (4, 9, 0, 6, 1)], [(-5, 5, -14, 4, 2), (6, 5, 14, 4, 1), (-2, 5, 0, 4, 2), (2, 5, 0, 4, 2)]],
    4: [[(-6, 12, -5, 4, 2), (6, 12, 5, 4, 1), (0, 12, 0, 4, 2)], [(-6, 7, -8, 4, 2), (7, 7, 8, 4, 1), (-3, 8, 0, 5, 2), (1, 8, 0, 5, 2), (5, 8, 0, 5, 1)], [(-5, 4, -18, 4, 2), (6, 4, 18, 4, 1), (-1, 4, 0, 4, 2), (3, 4, 0, 4, 2)]],
    5: [[(-6, 12, -10, 8, 2), (6, 12, 10, 8, 1)], [(-5, 9, -16, 6, 2), (6, 9, 14, 6, 1), (-3, 10, -5, 7, 2), (3, 10, 5, 7, 1), (0, 9, 0, 6, 2)], [(-5, 5, -26, 5, 2), (6, 5, 26, 5, 1), (-2, 6, 0, 5, 2), (2, 5, 0, 5, 2)]]},
  right={2: [[(-5, 6, -22, 5, 2), (-1, 6, -6, 5, 2), (2, 5, 0, 4, 1)]],
    3: [[(-6, 8, -14, 5, 2), (-3, 9, -4, 6, 2), (1, 9, 0, 6, 1)], [(-4, 5, -20, 4, 2), (0, 5, 0, 4, 2), (4, 5, 0, 4, 1)]],
    4: [[(-6, 12, -10, 4, 2), (-1, 12, 0, 4, 2)], [(-6, 7, -14, 4, 2), (-3, 8, -4, 5, 2), (1, 8, 0, 5, 1)], [(-5, 4, -20, 4, 2), (-1, 4, 0, 4, 2), (3, 4, 0, 4, 1)]],
    5: [[(-5, 11, -26, 8, 2), (-2, 12, -6, 8, 2)], [(-5, 8, -24, 6, 2), (-3, 10, -8, 7, 2), (1, 9, 0, 6, 1)], [(-5, 5, -34, 5, 2), (-1, 6, -4, 5, 2), (3, 5, 0, 4, 1)]]},
  up={2: [[(-5, 7, -14, 5, 2), (5, 7, 14, 5, 1), (-2, 7, 0, 5, 2), (2, 7, 0, 5, 2)]],
    3: [[(-7, 8, -8, 5, 2), (7, 8, 8, 5, 1), (-4, 9, 0, 6, 2), (0, 9, 0, 6, 2), (4, 9, 0, 6, 1)], [(-5, 5, -14, 4, 2), (6, 5, 14, 4, 1), (-2, 5, 0, 4, 2), (2, 5, 0, 4, 2)]],
    4: [[(-6, 12, -5, 4, 2), (6, 12, 5, 4, 1), (0, 13, 0, 4, 2)], [(-7, 7, -8, 4, 2), (7, 7, 8, 4, 1), (-4, 8, 0, 5, 2), (0, 8, 0, 5, 2), (4, 8, 0, 5, 1)], [(-5, 4, -18, 4, 2), (6, 4, 18, 4, 1), (-2, 4, 0, 4, 2), (2, 4, 0, 4, 2)]],
    5: [[(-7, 12, -4, 8, 2), (6, 12, 6, 8, 1), (0, 13, 0, 8, 2)], [(-5, 9, -16, 6, 2), (6, 9, 16, 6, 1), (-3, 10, -3, 7, 2), (3, 10, 3, 7, 1), (0, 9, 0, 6, 2)], [(-5, 5, -26, 5, 2), (6, 5, 26, 5, 1), (-2, 6, 0, 5, 2), (2, 6, 0, 5, 2)]]})
SLIT = dict(down={4: (-6, 6, 5, 12), 5: (-3, 3, 6, 11)}, right={4: (-6, 1, 5, 12), 5: (-5, 1, 6, 11)}, up={4: (-6, 6, 5, 12), 5: (-5, 5, 6, 12)})   # his red cape goes with them, seen between their points: x from, to, y from, to
UNDER = dict(down=(-5, 4, 10), right=(-3, 2, 10), up=(-7, 7, 11))     # from 3 on his red cape is closed under them: x from, to, its lowest row
def grid(ax, ay, text): return {(ax + x, ay + y): c for y, r in enumerate(text.strip('\n').split('\n')) for x, c in enumerate(r.strip()) if c != '.'}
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
def raised(M, t, y):                                 # 0 lies, 1 stands: the row with its tips at y of every wave that runs; they stand up from the hem, they lie down one by one, the topmost first
    top = 0
    for t0, long, far, slow in M.get('waves', ()):  # born, frames till the first lies down, how high up it runs (0 hem to 1 neck), frames a row
        o = 1 - min(9, max(0, y - 5)) / 9
        if o > far: continue
        k = t - t0 - o * slow * 3; down = t - t0 - long - (1 - o) * 9
        if k > 0: top = max(top, min(1, k / 2) if down < 0 else max(0, 1 - down / 4))
    return top
def wave(h, long=6, far=1, slow=.7, wait=0): W = h.mem.setdefault('waves', []); W[:] = [w for w in W if h.t - w[0] < 60][-3:] + [(h.t + wait, long, far, slow)]
def rows(px, level, V, M, t, side, f, born=None):    # the rows of a level with their sway, their lift and their age; born: frames since the change into this level
    s, up = M['s'], M['up']; red = {}
    if level in SLIT[V] and (born is None or born > 9):
        x0, x1, y0, y1 = SLIT[V][level]
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if y < y1 - (x * 5 + t // 9 * (s != 0)) % 3 % 2: X = whole(x + s * min(1, y / 11) * .4); red[X if f > 0 else -1 - X, y] = 'r' if x * 2 - y < -4 or side and x < 0 else 'w'
        px.update(red)
    for row in ROW[V][level]:
        for x, tip, ang, n, l in row:
            y = tip - n + 1
            if born is not None:
                k = born - (13 - tip) * .9 - abs(x + 2) * .25
                if k < 0: continue
                n = max(3, min(n, 3 + round(k * .8)))
            d = min(1, y / 8); wide = (1 if x < 0 else .7) if side else 1; r = raised(M, t, tip); a = s * wide
            if up: r = max(r, up * max(0, math.sin(t * .75 + tip * .8)) * .45 * d)
            X = x + a * d * .5; Y = y - abs(a) * d * .3 - up * d * 1.4; A = ang + a * (3 + 5 * d); out = False
            if side and level == 5 and x < 0 and tip > 9: n += abs(a) > 2.5      # the tail feathers stream out behind him
            if r > .08:                              # it stands: out behind him and up; seen from the front the outer ones out to their side, the middle ones short towards us
                shake = math.sin(t * 1.9 + x + tip) * 4 * r; low = min(8, max(0, tip - 4)); out = x < -3 if side else abs(x + .5) > 4; Y += ((2.6 + low * .85 if out else Y - 1) - Y) * r
                if side: A += ((-(134 - low * 6) if out else -30 if x < 0 else -10) + a * 1.4 - A) * r + shake; n = whole(n + ((min(8, level + 4) + M.get('tall', 0) if out else n - 1) - n) * r); X += ((-3 if out else x) - X) * r
                elif out: g = 1 if x > 0 else -1; A += (g * (78 - low * 3) + a * 3 - A) * r + shake; n = whole(n + (5 - n) * r); X += (g * 5 - X) * r
                else: n = max(2, n - round(2 * r)); A += (x + .5) * 6 * r + shake
                l = 2 if r > .5 else l
            feather(px, whole(X) if f > 0 else -whole(X), whole(Y), max(-150, min(150, A)) * f, n, l, r > .5 and out)
    return {p for p, c in red.items() if px[p] == c}
def vane(px, x, y, ang, n, l=2): feather(px, round(x), round(y), 90 - ang, n, l)     # by the angle on the screen: 0 to the right, 90 down
STANDS = {('right', 0): (-2, -9), ('right', 1): (-2, -8), ('right', 6): (-2, -8), ('right', 7): (-2, -9), ('right', 8): (-1, -9), ('down', 0): (0, -11), ('down', 7): (0, -8), ('down', 8): (0, -9), ('up', 0): (0, -13), ('up', 8): (0, -12)}
def dark(px, part, level, ny):                       # his own cape under the feathers in the roll: red up to 3, wine at 4 and 5
    if level < 4: return dict(px)
    return {p: 'w' if c == 'r' and (p[1] > ny + 4) and part.get(p) == 'cloth' and (p[0] + p[1] * 2) % 7 else c for p, c in px.items()}
def tape(way, wide=3):                               # a red band along a way of points, its lower edge wine, the last px thin
    out = {}; n = len(way)
    for i, (x, y) in enumerate(way):
        a, b = way[max(0, i - 1)], way[min(n - 1, i + 1)]; d = math.hypot(b[0] - a[0], b[1] - a[1]) or 1; u, v = -(b[1] - a[1]) / d, (b[0] - a[0]) / d
        if v < 0: u, v = -u, -v
        w = wide if i < n * .8 else max(1, wide - 1)
        for m in range(w): o = m - (w - 1) / 2; out.setdefault((round(x + u * o), round(y + v * o)), 'w' if m == w - 1 and w > 1 else 'r')
    return out
def tumble(h, fr, level):                            # in the roll the feathers lie down along the turn, rows over the ball, tips after him; his red under them
    f = -1 if fr.dir == 'left' else 1; P = list(fr.px); x0, x1, y0, y1 = min(x for x, _ in P), max(x for x, _ in P), min(y for _, y in P), max(y for _, y in P); cx, cy = (x0 + x1) / 2, (y0 + y1) / 2; rx, ry = (x1 - x0) / 2 - 1.5, (y1 - y0) / 2 - 1.5
    side = fr.back != 0; front = {}; spin = fr.i * 48; skin = {p for p, c in fr.px.items() if c in 'oesWy'}; skin |= {(x + a, y + b) for x, y in skin for a, b in N4 if fr.px.get((x + a, y + b)) == 'k'}
    if side:
        for ring, N, size in {2: ((0, 3, 5),), 3: ((0, 5, 5),), 4: ((0, 6, 6),), 5: ((0, 7, 6),)}[level]:
            for j in range(N):
                b = math.radians(200 + spin + ring * 9 + j * (360 if level > 2 else 220) / N); s = math.sin(b); t = math.degrees(b) - 96
                vane(front, cx + f * math.cos(b) * (rx - .5 - ring), cy + s * (ry - .5 - ring), t if f > 0 else 180 - t, size, 2 if s < .5 else 1)
        if level > 2: front.update({p: c for p, c in tape([(cx + f * math.cos(math.radians(a + spin)) * (rx - 4), cy + math.sin(math.radians(a + spin)) * (ry - 4)) for a in range(20, 250, 10)], 2).items()})     # the scarf goes round with him
    else:                                            # towards us or away: the rows of his back come over the ball, their points down the turn
        down = fr.dir == 'down'; n = {2: 2, 3: 3, 4: 3, 5: 4}[level]; R = {2: 1, 3: 2, 4: 2, 5: 3}[level]; k0 = (fr.i - 1) / 6 if down else 1 - (fr.i - 1) / 6
        for r in range(R):
            m = n - r % 2 * (level > 2); y = y0 + (y1 - y0) * (k0 * 1.1 - .35) + (R - 1 - r) * 4
            for j in range(m): u = j - (m - 1) / 2; vane(front, cx + .5 + u * 4, y, (90 - u * 9) if not down else (90 - u * 9), 6, 2 if u < 1 else 1)
    lo = fr.feet + 1; q = dark(fr.px, {p: 'cloth' for p in fr.px}, level, -99)
    front = {p: c for p, c in front.items() if p not in skin and (side or p in fr.px)}
    front = {p: c for p, c in ink(front).items() if p not in skin and p[1] <= lo}
    return Look(q, None, front)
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
    born = h.t - M['born'] if 'born' in M and h.t - M['born'] < 18 else None; px = {}
    if born is not None and born < 11 and level > 2: rows(px, level - 1, V, M, h.t, side, f)
    slit = rows(px, level, V, M, h.t, side, f, born); px.update(mir(SCARF[V]) if f < 0 else SCARF[V])
    px = {(x + nx, y + ny): c for (x, y), c in px.items() if y + ny <= fr.feet + 3}
    head = {p for p, a in fr.part.items() if a in ('hair', 'face')} if fr.act != 'roll' else {p for p, c in fr.px.items() if p[1] < ny - 0 and c != 'k' and c not in 'rip'}
    hold = head | {p for p, c in fr.px.items() if c == 'k' and p[1] <= ny and any((p[0] + a, p[1] + b) in head for a, b in N4)}
    if fr.act != 'idle':                              # his hands work, the feathers make room for them
        hand = {p for p, c in fr.px.items() if c in 'oes' and p not in head}; hold |= hand | {p for p in fr.px if any((p[0] + a, p[1] + b) in hand for a, b in N4)}
    body = dict(fr.px); red = {(x + nx, y + ny) for x, y in slit}
    if level > 2 and fr.act != 'roll' and (born is None or born > 5):     # the red cape closed under them
        x0, x1, low = UNDER[V]
        for (x, y), c in fr.px.items():
            X = (x - nx) if f > 0 else -1 - (x - nx)
            if x0 <= X <= x1 and 1 < y - ny <= low and (x, y) not in hold and (c != 'k' or all((x + a, y + b) in fr.px for a, b in N4)) and (fr.part[x, y] != 'leg' or fr.act == 'idle'): body[x, y] = 'r' if (x - nx) * 2 - (y - ny) < 0 else 'w'; red.add((x, y))
    px = {p: c for p, c in px.items() if p not in hold}
    for _ in range(2):                               # no grass through a gap between two rows
        for x, y in {(x + a, y + b) for x, y in px for a, b in N4} - set(px) - set(body) - hold:
            if all(any((x + a * k, y + b * k) in px or (x + a * k, y + b * k) in body for k in (1, 2)) for a, b in N4): px[x, y] = 'w'
    front = {p: c for p, c in {**{(x + a, y + b): 'k' for (x, y), c in px.items() if c != 'k' for a, b in N4 if (x + a, y + b) not in red}, **px}.items() if p not in hold}
    whole_ = {**body, **front}; front = {p: c for p, c in front.items() if c != 'k' or p in fr.px or any((p[0] + a, p[1] + b) in whole_ for a, b in N4)}   # no point hangs on by a corner
    glow = {p: 'u' for p, c in front.items() if c == 'u' and p[1] > ny}      # by night the lit edges of the feathers stay
    return Look(body, None, front, glow)
# ---- what falls off him: single feathers, thrown a little, then they rock down, lie a breath and are gone; never more than two in the air
def bits(text): r = text.split('/'); return {(x - len(r[0]) // 2, y - len(r) // 2): c for y, l in enumerate(r) for x, c in enumerate(l) if c != '.'}
FLAT, TILT, STEEP, LAST = bits('kk...../kuuukkk/.kkkkuk'), bits('uu..../kuuk../kkukk./.kkukk/..kkkk/...kk.'), bits('.uk/kuk/kuk/kuk/kkk/kkk/.k.'), bits('kuuk/.kk.')
def plume(sc, x, y, up, turn, z=0): sc.put(Cell(FLAT if abs(turn) < .4 else {(a if turn > 0 else -a, b): c for (a, b), c in (STEEP if abs(turn) > 1.3 else TILT).items()}), x, y, lift=up, shadow=False, z=z)
def fall(c, x, y, up, vx=0, vu=0, seed=0):
    t0 = c.t; air = c.__dict__.setdefault('rook_air', []); air[:] = [q for q in air if q[0] > t0]; own = [q for q in air if abs(q[1] - x) < 40]
    if len(own) > 1: return
    p = random.Random(seed * 7 + t0); ph, w, wide, drop = (-1 if vx >= 0 else 1) * p.uniform(.9, 1.5), p.uniform(.17, .21), p.uniform(4, 5.5), p.uniform(.46, .58); out = lambda k: 1 - math.exp(-k / 5)
    def at(k): e = min(1, k / 9); return x + vx * 5 * out(k) + (math.sin(ph + k * w) - math.sin(ph)) * wide * e, up + vu * 5 * out(k) - drop * k * e - math.cos(2 * (ph + k * w)) * 1.4 * e
    down = next((k for k in range(1, 200) if k > 4 and at(k)[1] <= 0), 200); air.append((t0 + down, x))
    def d(sc, t):
        k = t - t0
        if k < 0 or k > down + 14: return
        if k >= down: sc.put(Cell(FLAT if k < down + 10 else LAST), at(down)[0], y, lift=0, shadow=False, z=-.4); return
        a, h = at(k); plume(sc, a, y, h, 1.5 * (1 if vx >= 0 else -1) if k < 4 and vu > .6 else math.cos(ph + k * w) * 1.2)
    c.each.append(d)
def live(c, h, level):
    M = h.mem; t = h.t; was = M.get('was'); M['was'] = h.act
    if was == 'roll' and h.act != 'roll': wave(h, 5, 1, .5); level > 3 and fall(c, h.x - h.f * 6, h.y, 9, -h.f * .4, .5, 1)     # out of the roll he shakes them flat again
    if h.act != 'idle': M['still'] = 0; return
    q = M['still'] = M.get('still', 0) + 1; every, first = {2: (150, 60), 3: (110, 40), 4: (80, 30), 5: (52, 16)}[level]
    if q % every == first: s = 1 if q // every % 2 else -1; wave(h, 3, {2: 1, 3: .7, 4: .4, 5: .4}[level], .7); fall(c, h.x + s * 10, h.y + 1, {2: 8, 3: 9, 4: 7, 5: 9}[level], s * .35, .1, level)
def step(c, h, level, run):
    n = h.mem['steps'] = h.mem.get('steps', level) + 1; e = {2: 99, 3: 9, 4: 5, 5: 3}[level] if run else {5: 6, 4: 11}.get(level, 99)
    if n % e == 0: b = {'right': (-1, 0), 'left': (1, 0), 'down': (0, -1), 'up': (0, 1)}[h.dir]; fall(c, h.x + b[0] * 8 + (n % 2 * 22 - 11) * (b[0] == 0), h.y + b[1] * 2, 6, b[0] * .5 or n % 2 - .5, .4, n)     # to his side when he runs up or down, never over his head
def rolled(c, h, level): [fall(c, h.x + (i - 1) * 6, h.y + (i % 2) * 3 - 1, 9 + i % 3 * 3, -h.f * (.3 + .25 * i), .8 + .2 * (i % 2), i) for i in range((0, 1, 1, 2)[level - 2])]
BLOW = dict(l1=(-1, .7), l2=(1, .75), l3=(-1, 1), heavy=(-1, 1.05), heavy2=(1, 1.1), run=(-1, 1), rise=(1, .8))
def struck(c, h, level, move):                       # the rows stand up from the hem while he winds up, stay up through the blow and lie down one by one after it
    a, b = LIGHT[move][1:3]; big = move in ('heavy', 'heavy2', 'l3'); n = (a + 1) // 2; way, far = BLOW.get(move, (-1, .8)); h.mem['tall'] = 2 if big else 0; h.mem['blow'] = (h.t, n, b // 2 + 1, way, far)
    wave(h, n + b // 2 + (6 if big else 4), 1, max(.3, (n - 2) / 3))
def landed(c, h, level, move, foe):
    big = move in ('l3', 'heavy', 'heavy2'); n = {2: move == 'heavy', 3: 1, 4: 1 + (move != 'l3'), 5: 2}[level] if big else (level > 3 and move == 'l1')
    for i in range(n): fall(c, h.x - h.f * (5 + i * 5), h.y + 2 - i * 2, 12 + i * 4, -h.f * (.5 + .6 * i), 1 + .3 * i, i + len(move))     # off his back, never before his hands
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
        yield from h.stand(3, 'right'); yield from h.stand(2, 'up'); grown(h, 4); yield from h.stand(9, 'up'); wave(h, 1, .5, .5); [fall(c, x + s * 9, y + 1, 7, s * .9, .6, s + 2) for s in (-1, 1)]; yield from h.stand(3, 'left'); yield from h.stand(5, 'down')
    else:                                            # what he has shed comes back, low round him and in under the scarf; a jolt, he stands up black, every row on end, and lays them down one by one
        for j in range(6):
            a0 = j * math.pi / 3
            path(c, 11, lambda k, a0=a0: (x + math.cos(a0 + k * 3.6) * (24 - 20 * k * k), y + math.sin(a0 + k * 3.6) * (11 - 8 * k), 1 + 11 * k * k, -math.sin(a0 + k * 3.6) * 1.3), wait=j % 3)
        yield from h.stand(9)
        for k in range(3): h.act, h.i, h.x = 'hurt', 0, x + (1 if k % 2 else -1); yield
        h.x = x; grown(h, 5); wave(h, 11, 1, .3); h.mem.setdefault('kicks', []).append((h.t + 12, 2.5))
        yield from h.stand(8); [fall(c, x + s * 8, y + 1 + (s > 0), 11 + 2 * s, s * .6, .8, s + 3) for s in (-1, 1)]; yield from h.stand(3)
