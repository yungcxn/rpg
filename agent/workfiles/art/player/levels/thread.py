# thread.py: The Red Thread: his cape tears and he darns it, each time with more thread, until the thread is what holds him together.
# the cape is drawn by hand for a level and a side as it hangs at rest (GRID, column 10 is his middle, row 0 his scarf); it hangs from his
# neck in every pose, its free edge lags and swings (hang), the stitches are stamped on after that, so no pose tears a stitch (SEAM)
from him import *
GRID, SEAM = {}, {}
def grid(level, dir, text, x0=-10): GRID[level, dir] = {(i + x0, j): c for j, l in enumerate(text.strip('\n').split('\n')) for i, c in enumerate(l) if c != '.'}
grid(2, 'down', '''
....krrrrrrrkrrk.....
...krrrrrrrkkuuk.....
..krrrrrrrkerruk.....
..krrrrrrrkkuuuk.....
..krrrrrrkerruwwk....
.krrrrrrrkkuuwwwk....
.krrrrrrkerrwwwwk....
.krrrrrwkkkwwwwwk....
..kkkkkkukkkkwkk.....''')
grid(2, 'up', '''
......krrrrrrk.......
.....krrrrrrkkk......
....krrrrrrkwwrk.....
...krrrrrerrrerrk....
...krrrrkwwkkrrrk....
...krrrerrrerrrrwk...
...krrrkwwkkrrrrwk...
..krrrerrrerrrrwwk...
..krrrkwwkkrrrwwwk...
..krrerrrerrrwwwwwk..
..krrkwwkkrrwwwwwwk..
...kkkkkkkkkkkkkkk...''')
grid(2, 'right', '''
....krrrrrrruk.......
....krrrrrrkuk.......
...krrrrrerewk.......
...krrrrrkkuuk.......
...krrrrerewuk.......
...krrrrkkwwuk.......
..krrrrerewwuk.......
..krrrrkkwwkk........
..krrrrrkkwk.........
...kkrrkk.kwk........
.....kkkkwwk.........''')
grid(2, 'left', '''
......kurrrrrrk......
......kukrrrrrrk.....
......kuukrrrrrrk....
......kuwkrrrrrkkk...
......kuwkrrrerrrek..
......kwwkrrkwwkkrk..
.......kwkrerrrerrk..
.......kwkkwwkkrrwk..
.......kwerrrerrwwk..
.......kkkkkkkkkkk...
........kwwkk........''')
grid(3, 'down', '''
...kkrrrrrrrkrrrk....
..krrrrrrrrkerrrrk...
..kkerrrrrrkkrerekk..
..krkkrrrrkerkwwwwk..
..krrkerrrkkrewwwwk..
.krrrrkkrkerrkwwwwk..
.krrrrrkekkkrewwwkk..
.krrrrrrkkrrrkwwkk...
..kkkkkkkukkkkkk.....''')
grid(3, 'up', '''
......krrrrrrk.......
.....krrrrrrkkkk.....
....krrrrrrkerrrk....
...krrrrrrrkkrrrrk...
...krrrrrrkerrrrrk...
...krrrrrrkkrrrrrwk..
...krrrrrkerkkrrrwk..
..krrrrrrkkwwekrrwk..
..krrrrrkewwwwkkrwk..
..krrrrrkkwwwwwekkk..
..krrrrkewwkwwwwkek..
...kkkkkkkkkkkkkkk...''')
grid(3, 'right', '''
...kkrrrrrrruk.......
..krrrrrrrrkuk.......
..kkerrrrrerek.......
.krrkkrrrrkkuk.......
.krrrkerrerewk.......
.kekekekerkkwk.......
.kwwwwwwkerewk.......
kwwwwwwwekkwk........
kwwwwwwwkrwk.........
.kkkkkkkk.kwk........
.......kkkwwk........''')
grid(3, 'left', '''
......kurrrrrrkk.....
......kukkrrrrrrek...
......kuwkerrrekkk...
......kuwrkkrkkerrk..
......kuwrrekerrrrk..
......kwwrkekekekek..
.......kwkewwwwwwwk..
.......kwkkwwwwwwwwk.
.......kwkewwwwwwwwk.
.......kkkkwwwwwwwkk.
........kwkkkkkkkk...''')
grid(4, 'down', '''
...kkrrrrrrrrrrkk....
..kwwwrrrrrrrwwwwk...
..kwwwwwwrrwwwwwwk...
..kwwwwwwwkwwwwwkk...
.kwwkwwwwwkkwwwwwwk..
.kwwkwwwwkkkkwwkwwk..
.kwwwwwwkkwkkkwkwwk..
.kwwwwwkkkwwkkkwwwk..
.kkwwwkkkkkkkkkkwkk..
..kkkkk.......kkkk...''')
grid(4, 'up', '''
......krrrrrrk.......
.....kwrrrrrwwk......
....kwwwwwwwwwwk.....
...kwwwwwwwwwwwwk....
...kwwkwwwwwwwwwk....
..kwwwkwwwwwwwkwwk...
..kwwwkwwwkwwwkwwk...
..kwwwwwwkkkwwkwwk...
.kwwkwwwkkkkkwwwwwk..
.kwwkwwkkwkkkkwwwwk..
.kwwwwkkkwkkwkkwwwk..
.kkwwkkkkwkkwkkkwkk..
..kkkk.kkkkkkk.kkk...''')
grid(4, 'right', '''
...kkrrrrrrrk........
..kwwwrrrrrrek.......
..kwwwwwwrrwkk.......
..kwwwwwwwwwkk.......
.kwwwkwwwwwwek.......
.kwwwkwwwwwkkk.......
.kwwwwwwwkkkkk.......
kwwwwwwwkkwkek.......
kwwkwwwkkkwkkk.......
kwwkwwkkkwkkk........
.kkwkkkkkkkk.........
..kkkkkkk............''')
grid(5, 'down', '''
...kkrrrrrrrrrrkk....
..kwwwkrrrrrrkwwwk...
..kwwwwkkkkkkwwwwk...
..kwwwwkkkkkkwwwwk...
..kwwwwkkkkkkwwwwk...
.kwwwwwkkkkkkwwwwwk..
.kwwwwwkkkkkkwwwwwk..
.kwwwwwkkkkkkwwwwwk..
.kwwkwwwkkkkwwkkwwk..
.kwk.kwwkkkkwwk.kwk..
.kk..kwkwwkwwk..kwwk.
..k...k.kk.kk....kwk.
..................k..''')
grid(5, 'up', '''
......krrrrrrk.......
.....kwrrrrrrwk......
...kkwwkkkkkkwwkk....
...kwwwkkkkkkwwwk....
..kwwwwkkkkkkwwwwk...
..kwwwwkkkkkkwwwwk...
..kwwwwkkkkkkwwwwk...
.kwwwwwkkkkkkwwwwwk..
.kwwwwwkkkkkkwwwwwk..
.kwwkwwwkkkkwwkwwwk..
.kwwkkwwkkkkwwkkwwk..
.kwk.kwwkkkkwwk.kwwk.
.kk...kwkwwkwk..kwwk.
..k...kk.kk.k....kwk.
..................k..''')
grid(5, 'right', '''
......kkrrrrrrrk........
.....kwwkkrrrrkk........
.....kwwwwkkkkwk........
....kwwwwwkkkkwwk.......
....kwkwwwkkkkwwk.......
...kwwkwwwkkkkwwk.......
...kwkwwwwkkkkwwk.......
..kwwkwwwwkkkkwwk.......
..kwkkwwwkkkkkwwk.......
.kwwk.kwwkkkkkkwk.......
.kwk..kwwk.kkwwk........
kwk...kwk...kwwk........
kk....kk.....kk.........''', -13)
# the stamped seams: grid points from his neck on, then the stitch: x a cross of 3 px, X the lacing of 5
SEAM[4, 'down'] = [((0, 2), (0, 3), (-5, 8), 'x'), ((2, 5), (6, 8), 'x')]
SEAM[4, 'up'] = [((0, 1), (0, 5), (-6, 11), 'x'), ((2, 7), (6, 11), 'x')]
SEAM[4, 'right'] = [((2, 4), (-5, 11), 'x')]
SEAM[5, 'down'] = [((0, 2), (0, 10), 'X')]
SEAM[5, 'up'] = [((0, 2), (0, 12), 'X')]
SEAM[5, 'right'] = [((-1, 2), (-1, 11), 'X')]
def mirrored(px): return {(-1 - x, y): c for (x, y), c in px.items()}
for l in (4, 5):
    GRID[l, 'left'] = mirrored(GRID[l, 'right']); SEAM[l, 'left'] = [(*[(-1 - x, y) for x, y in s[:-1]], dict(s='z', z='s').get(s[-1], s[-1])) for s in SEAM[l, 'right']]
# the loose ends: where one is sewn on (grid x, y), its length in links, is it seen from this side
ENDS = {3: dict(down=((6, 6, 3),), up=((7, 8, 4),), right=((-7, 7, 4),)), 4: dict(down=((-7, 5, 5), (3, 8, 3)), up=((-7, 7, 5), (2, 10, 3)), right=((-8, 7, 4), (1, 8, 3))),
    5: dict(down=((-5, 1, 6), (5, 1, 7)), up=((-5, 2, 8), (5, 2, 6)), right=((-8, 6, 7), (-3, 8, 5)))}
for l in ENDS: ENDS[l]['left'] = tuple((-1 - x, y, n) for x, y, n in ENDS[l]['right'])
TOP = dict(down=-10, up=-11, right=-10, left=-10); N4 = ((1, 0), (-1, 0), (0, 1), (0, -1)); SHADE = {2: 'r', 3: 'r', 4: 'w', 5: 'k'}
REST = {d: frame('idle', d, 0) for d in D4}
def stitch_(rows): return tuple(((x - len(r) // 2, y - len(rows) // 2), c) for y, r in enumerate(rows) for x, c in enumerate(r) if c != '.')
STITCH = dict(x=stitch_(('r.r', '.e.', 'r.r')), X=stitch_(('r...r', '.r.r.', '..e..', '.r.r.', 'r...r')), s=stitch_(('.r', 'r.')), z=stitch_(('r.', '.r')))
PACE = dict(x=4, X=4, s=3, z=3)

def swing(fr):                                       # how far his own drawn cape stands off in this pose, px at the hem: mine follows it
    a = [x for (x, y), p in fr.part.items() if p == 'cloth' and y >= fr.hem - 3]; b = REST[fr.dir]; c = [x for (x, y), p in b.part.items() if p == 'cloth' and y >= b.hem - 3]
    if not a or not fr.back: return 0
    v = (min(a) if fr.back < 0 else max(a)) - (min(c) if fr.back < 0 else max(c)) - (anchor(fr)[0]); return max(-5, min(5, v))
def anchor(fr):                                      # what the pose moves his shoulders from where they are at rest
    top = min((y for (_, y), a in fr.part.items() if a == 'cloth'), default=fr.neck[1]) if fr.act == 'roll' else fr.neck[1]           # going down into the roll his arm hides the neck: the first row of cloth is it
    r = REST[fr.dir]; mid = lambda f: (f.head[0] + f.head[1]) / 2; return round(mid(fr) - mid(r)) if not fr.back else round((mid(fr) - mid(r) + fr.neck[0] - r.neck[0]) / 2), top - r.neck[1]
def hang(h, fr, level, m):                           # the free edge as a weight on a spring: lean px at the hem, mid the belly of the cloth that goes first, up how it lifts
    if 'lean' not in m: m.update(lean=0., v=0., mid=0., up=0., at=-1, dir=fr.dir, kick=0., wide=0., ends={}, taut=0., pull=0, was=(h.x, h.y))
    if m['dir'] != fr.dir: m['v'] += m['lean'] * .5 * (1 if m['dir'] in ('up', 'down') else -1); m['lean'] *= .3; m['mid'] *= .3; m['dir'] = fr.dir
    if m['at'] == h.t: return m
    m['at'] = h.t; vx = max(-4, min(4, h.vx)); vy = max(-4, min(4, h.vy)); side = bool(fr.back); go = min(3.5, math.hypot(vx, vy)); wave = math.sin(h.t * (.105 + go * .125) + level) * (.7 + go * .3)
    aim = -vx * ((.85, .85, .75, .5)[level - 2] if side else .55) + (0 if fr.roll else swing(fr) * (.8, .7, .55, .3)[level - 2]) + wave + m['kick']; m['kick'] *= .72; m['v'] = (m['v'] + (aim - m['lean']) * .16) * .78; m['lean'] = max(-8, min(8, m['lean'] + m['v'])); m['mid'] += (m['lean'] * .5 + m['v'] * .6 - m['mid']) * .5
    m['up'] += (min(1, go / 3.5) * (.8 if vy >= 0 else .35) - m['up']) * .18; m['wide'] *= .8
    if m['pull'] > 0:                                # he winds up: every loose thread runs straight to his fist; then all let go at once
        m['pull'] -= 1; m['taut'] += (1 - m['taut']) * .45
        if m['pull'] == 0: m['kick'] -= 6 * h.f * side; m['fling'] = (h.f * 3.4, -1.6)
    else: m['taut'] *= .35
    return m
def warp(h, m, dir, dx, dy):                         # grid place -> px round his feet
    top = TOP[dir] + dy; back = {'right': -1, 'left': 1}.get(dir, 0); L, M, U, W, t = m['lean'], m['mid'], m['up'], 1 + m['wide'], h.t
    def to(x, y):
        v = max(0, min(1.15, y / 11)); d = M * 4 * v * (1 - v) + L * v * (2 * v - 1) if v < 1 else L * v; q = max(0, min(1, (2.5 + x * back + (back > 0)) / 7)) if back else .55 + .45 * min(1, abs(x) / 6)
        off = (L * back > 0) * abs(L) * .42 * v * q if back else 0; flut = math.sin(x * .8 - t * .42) * v * U * .9
        return x * (1 + (W - 1) * v) + round(d * q) + dx, y * (1 - U * (.10 if back else .16)) + top + round(flut - off)
    return to
def line_(a, b):
    n = max(abs(b[0] - a[0]), abs(b[1] - a[1]), 1); return [(round(lerp(a[0], b[0], i / n)), round(lerp(a[1], b[1], i / n))) for i in range(int(n) + 1)]
def along(pts, step, start=1.5):                     # places every step px on a line through pts
    out, left = [], start
    for a, b in zip(pts, pts[1:]):
        d = math.hypot(b[0] - a[0], b[1] - a[1])
        while left <= d: out.append((lerp(a[0], b[0], left / d), lerp(a[1], b[1], left / d))); left += step
        left -= d
    return out
@functools.lru_cache(maxsize=None)
def cloth(level, dir):                               # the drawn cape without the ink round it: that is laid anew in each pose
    g = GRID[level, dir]; H = max(y for _, y in g); out = dict(g)
    for (x, y), c in g.items():
        if c == 'k' and any((x + a, y + b) not in g and (y + b >= 0) for a, b in N4): out.pop((x, y))
    return out
def laid(h, m, fr, level):                           # the cape in this pose, px round his feet
    dx, dy = anchor(fr); to = warp(h, m, fr.dir, dx, dy); g = cloth(level, fr.dir); best = {}
    for (x, y), c in g.items():
        for a in (-.45, -.15, .15, .45):
            for b in (-.45, 0, .45):
                X, Y = to(x, y); X += a; Y += b; p = (round(X), round(Y)); e = (X - p[0]) ** 2 + (Y - p[1]) ** 2 + (a * a + b * b)
                if p[1] < (1 if fr.back and abs(p[0] - dx) > 6 else 2) and (p not in best or e < best[p][0]): best[p] = (e, c)
    return {p: c for p, (_, c) in best.items()}, to
def sewn(out, to, level, dir, done=1, gleam=-9, main=None):     # the thick stitches: a dark groove, then crosses one can count; done: how much of each seam is sewn; gleam: the stitch that is strained just now
    thread = {}
    for s in SEAM.get((level, dir), ()):
        *pts, kind = s
        for a, b in zip(pts, pts[1:]):
            for p in line_(to(*a), to(*b)):
                if p in out: out[p] = 'k'
        spots = along(pts, PACE[kind], 2 if kind == 'X' else 1.5)
        for i, q in enumerate(spots):
            if i >= len(spots) * done: break
            X, Y = to(*q); hot = abs(i * PACE[kind] - gleam) < 2.2
            for (a, b), c in STITCH[kind]:
                p = (round(X) + a, round(Y) + b)
                if p in out: thread[p] = 'e' if hot else c; s is SEAM[level, dir][0] and main is not None and main.add(p)
    return thread
def ends(h, m, fr, level, to, spots=None):           # the loose ends, each a thread of links; taut: pulled straight to his fist, let go they whip and hang
    out = {}; ox, oy = h.x, h.y - h.lift; fist = fr.hands[0] if fr.hands else (5 * (h.f if fr.back else 1), -6); new = m.get('ends_at') != h.t; tug, throw = m['taut'], m.get('fling', (0, 0))
    lag = (h.x - m['was'][0] - max(-4, min(4, h.vx)), (h.y - m['was'][1] - max(-4, min(4, h.vy))) * (.35 if fr.dir == 'down' else 1)) if new else (0, 0)          # where the ground runs and he does not, the air still does
    for i, (x, y, n) in enumerate(spots if spots is not None else ENDS.get(level, {}).get(fr.dir, ())):
        ax, ay = to(x, y); ax, ay = round(ax) + ox, round(ay) + oy; q = m['ends'].get(i)
        if q is None or len(q) != n or math.hypot(q[0][0] - ax, q[0][1] - ay) > 22: q = m['ends'][i] = [[ax, ay + j * 1.6, 0, 0] for j in range(n)]
        if new:
            q[0][:2] = [ax, ay]
            for j, p in enumerate(q[1:], 1):
                p[0] += lag[0]; p[1] += lag[1]; air = math.sin(h.t * .15 + i * 2 - j * .7) * (.07 + .09 * min(3.5, math.hypot(h.vx, h.vy)))
                p[2] = (p[2] + (air if fr.back == 0 or abs(h.vx) < 1 else 0) + throw[0] * j / n) * .84; p[3] = (p[3] + .30 + throw[1] * j / n + (air * 1.6 if abs(h.vx) >= 1 else 0)) * .84; p[0] += p[2]; p[1] = min(h.y, p[1] + p[3])
                if tug > .05: gx, gy = ox + fist[0], oy + fist[1]; k = j / (n - 1); p[0] = lerp(p[0], lerp(ax, gx, k), tug); p[1] = lerp(p[1], lerp(ay, gy, k), tug); p[2] *= .4; p[3] *= .4
            for _ in range(2):
                for a, b in zip(q, q[1:]):
                    d = math.hypot(b[0] - a[0], b[1] - a[1]); lim = 1.6 + tug * 2.4
                    if d > lim: b[0], b[1] = a[0] + (b[0] - a[0]) * lim / d, a[1] + (b[1] - a[1]) * lim / d
        flat = abs(q[-1][0] - q[0][0]) > abs(q[-1][1] - q[0][1])
        for j, (a, b) in enumerate(zip(q, q[1:])):
            wa, wb = ((0, 1, 0, -1)[(k + i) % 4] * (k > 0) * (tug < .3) for k in (j, j + 1)); wa, wb = (0, 0) if flat or level == 5 and not fr.back else (wa, wb)
            for p in line_((a[0] - ox + wa, a[1] - oy), (b[0] - ox + wb, b[1] - oy)): out[p] = 'e' if tug > .5 and (h.t + i + j) % 4 == 0 else 'r'
    if new: m['ends_at'] = h.t; m['was'] = (h.x, h.y); m.pop('fling', None)
    return {p: c for p, c in out.items() if p[1] <= 0}
def wear(h, fr, level, m):
    m = hang(h, fr, level, m)
    if fr.roll: return tumbled(h, fr, level, m)
    body = dict(fr.px); part = fr.part; px, to = laid(h, m, fr, level); hot = (h.t - m.get('gleam', -99)) * 1.7
    if level < 4:                                    # 2 and 3: the stitches are drawn into the cloth; not sewn yet they gape, strained they gleam
        low = m.get('done', 1) * 14 + TOP[fr.dir]; px = {p: ('k' if p[1] > low else 'W' if abs(p[1] - TOP[fr.dir] - hot) < 1.6 else c) if c == 'e' else c for p, c in px.items()}
    main = set(); sew = sewn(px, to, level, fr.dir, m.get('done', 1), hot, main); keep = ('hair', 'face', 'hand')
    for p, a in part.items():                        # his own drawn cape shows where mine does not reach: the same cloth
        if a == 'cloth' and p not in px and fr.act != 'idle': body[p] = 'r' if p[1] <= fr.neck[1] + 1 else SHADE[level]
    rim = {(x + a, y + b) for x, y in px for a, b in N4} - set(px)
    for p in rim:
        if p not in body or part.get(p) in ('tunic', 'leg'): body[p] = 'k'
    for p, c in {**px, **sew}.items():
        if part.get(p) not in keep and not (part.get(p) == 'ink' and p[1] < fr.neck[1]): body[p] = c
        else: sew.pop(p, None)
    if fr.act != 'idle':
        for (x, y), a in part.items():
            if a == 'hand':
                for q in N4:
                    p = (x + q[0], y + q[1])
                    if p in px and part.get(p) != 'hand': body[p] = 'k'; sew.pop(p, None)
    loose = ends(h, m, fr, level, to); return threaded(h, body, {p: c for p, c in loose.items() if part.get(p) not in keep}, {p: c for p, c in sew.items() if p in main}, px)
def threaded(h, body, loose, sew, px=()):            # the loose threads over him, and by night the one seam down his middle keeps its red, all other thread goes dim
    for p in ink(loose) if h.act == 'idle' else [(x, y + 1) for x, y in loose]:          # on the move a thread is one px with its shade under it, no cord
        if p not in loose and p not in body: body[p] = 'k'
    body.update(loose); glow = {}
    if h.c.sc.night: glow = {p: 'r' for p in sew if body.get(p) in ('r', 'e') and p not in loose}; glow.update({p: 'r' for p in px if px[p] == 'e' and body.get(p) == 'e'} if px else {})
    return Look(body, glow=glow)
def shown(fr):                                       # the side he shows in a frame: in a spin it is not the way he faces
    n = [x for (x, y), a in fr.part.items() if a == 'face']; e = [x for (x, y), c in fr.px.items() if c == 'W' and fr.part[x, y] == 'face']; mid = (fr.head[0] + fr.head[1]) / 2; d = 'up' if len(n) < 4 and not e else fr.dir if not e else 'down' if max(e) - min(e) > 3 else 'right' if e[0] > mid else 'left'
    if d != fr.dir: fr = copy.copy(fr); fr.dir = d; fr.back = {'right': -1, 'left': 1}.get(d, 0)
    return fr
def dress(h, fr, level):
    m = h.mem
    if fr.act in ('spin', 'wellchain_whirl'): fr = shown(fr); m['wide'] = max(m.get('wide', 0), .18)
    new = m.get('mix'); q = wear(h, fr, level, m)
    if new:                                          # a change under way: where new(x, y) is false he still wears the level before
        o = wear(h, fr, level - 1, m.setdefault('old', {})) if level > 2 else Look(dict(fr.px)); q = Look({**{p: c for p, c in o.body.items() if not new(*p)}, **{p: c for p, c in q.body.items() if new(*p)}}, glow={**{p: c for p, c in o.glow.items() if not new(*p)}, **{p: c for p, c in q.glow.items() if new(*p)}})
    return m['paint'](q) if 'paint' in m else q
def tumbled(h, fr, level, m):                        # the roll: the cape goes round with him, its torn edge flies behind the turn, and his own thread winds round him like a spool
    body = dict(fr.px); xs = [x for x, _ in body]; ys = [y for _, y in body]; f = -1 if fr.dir == 'left' else 1; tall = fr.dir in ('up', 'down'); cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2; part = fr.part; seen = {}; sew = {}
    A, B, C = (('r', 'r', 'w'), ('r', 'r', 'w'), ('w', 'w', 'k'), ('k', 'w', 'k'))[level - 2]; turn = fr.i / 9 * math.tau
    if tall:                                         # toward us or away: the cape is a broad band that comes over him from one side and goes under on the other
        W, H = 7.6, 6.6; cy = -H + .4; way = 1 if fr.dir == 'down' else -1; tilt = way * turn + (math.pi if way < 0 else 0) + math.pi
        for x in range(-9, 9):
            for y in range(-15, 1):
                u, v = (x + .5 - cx) / W, (y + .5 - cy) / H
                if u * u + v * v > 1: continue
                b = math.asin(max(-1, min(1, v / math.sqrt(max(.02, 1 - u * u))))) - tilt; b = (b + math.pi) % math.tau - math.pi
                if abs(b) > 1.75 - .25 * (int((x + 9) / 3) % 2) - .3 * abs(u): continue
                seen[x, y] = C if u + v > .75 or math.sin(b * 3.1 + u * 2.4 + 1) > .86 else A if u + v < .15 else B
                k = round((b + 2) * H / 4 * 1.25); q = (b + 2) * H * 1.05 % 4
                if level < 4: s_ = x + .5 - cx - b * 3; hit = abs(s_) < 1.6 and (int(s_ + 9) + int((b + 2) * H)) % 3 == 0; q = 0
                else: hit = abs(abs(x + .5 - cx) - abs(q - 2) * 1.2) < .62 or level > 4 and abs(abs(x + .5 - cx) - 5.2) < .6 and q < 2
                if hit: sew[x, y] = 'e' if q < 1 and level < 4 or abs(x + .5 - cx) < .6 else 'r'
        hole = {p for p, c in fr.px.items() if c in 's' or c == 'o'}; hole |= {(x + a, y + b) for x, y in hole for a, b in N4}; hole |= {(x + a, y + b) for x, y in hole for a in (-1, 0, 1) for b in (-1, 0, 1) if (x + a, y + b) in fr.px}
        ball = ink(seen); body.update({p: c for p, c in ball.items() if p not in hole}); sew = {p: c for p, c in sew.items() if p not in hole}; body.update(sew); back = [(cx - 5, cy), (cx + 5, cy), (cx, cy - 3), (cx, cy + 2)]
    else:
        cl = [p for p, a in part.items() if a == 'cloth']; mx, my = (sum(x for x, _ in cl) / len(cl), sum(y for _, y in cl) / len(cl)) if cl else (cx - 4 * f, cy); a0 = math.atan2(my - cy, (mx - cx) * f); R = 7; tail = []
        for p in cl: seen[p] = A if (p[0] - cx) * f + p[1] - cy < 2 else B
        if fr.i in (1, 6, 7):                        # still or again on his feet: the cape flies out behind as he dives, falls back on him as he comes up
            sx, sy = mx, min(y for _, y in cl) + 2.5; T = {1: (-11, -2.5), 6: (-10.5, -1), 7: (-8.5, 3.5)}[fr.i]; T = (T[0] - .4 * level, T[1])
            for i in range(61):
                u = i / 60; x, y = sx + T[0] * u * f, sy + T[1] * u + math.sin(u * 4 + h.t * .8) * 1.1 * u; wide = lerp(2.4, 3.9, u)
                for j in range(-8, 9):
                    p = (round(x + wide * j / 8 * .35 * f), min(0, round(y + wide * j / 8)))
                    if part.get(p) not in ('face', 'hair') and u < (1, .8, .93, .72, .9, .78)[(j + 8) // 3]: seen[p] = A if j < 1 else B if j < 6 else C
                if i % (13 if level < 4 else 22) == 8 and u < .95: sew.update({(round(x) + b, min(0, round(y) + d)): c for (b, d), c in (STITCH['x'] if level > 3 else stitch_(('.e', 'e.')))})
                if i in (44, 52, 60): tail.append((x, y))
        else:
          for i in range(97):                          # u from the scarf to the torn hem: the hem drags behind the turn and stands off
            u = i / 96; a = a0 + .75 - u * (2.3 + .12 * level); thick = 4.6 * (1 - .62 * u) * (1 if u < .72 or i % 14 > 4 else .45); off = u * u * (3.2 + .35 * level)
            for j in range(12):
                r = R - 2.2 + off + j / 11 * thick; p = (round(cx + math.cos(a) * r * f), min(0, round(cy + math.sin(a) * r * .95)))
                if part.get(p) != 'face' and fr.px.get(p) not in ('s', 'o', 'W', 'e'): seen[p] = A if j > 7 else B if j > 3 else C
            if i % (13 if level < 4 else 24) == 6 and u < .9:
                r = R - 2.2 + off + thick * .5; X, Y = round(cx + math.cos(a) * r * f), round(cy + math.sin(a) * r * .95); T = STITCH['x'] if level > 3 else stitch_(('e.', '.e')) if (math.cos(a) * math.sin(a)) * f > 0 else stitch_(('.e', 'e.'))
                sew.update({(X + b, min(0, Y + d)): c for (b, d), c in T})
            if i in (70, 84, 96): tail.append((cx + math.cos(a) * (R + off) * f, min(-1, cy + math.sin(a) * (R + off) * .95)))
        body.update(ink(seen)); sew = {p: c for p, c in sew.items() if p in seen}; body.update(sew); back = [tail[2], tail[1], tail[0], (cx, cy)]
    for n in range(min(1, level - 2) if tall or 1 < fr.i < 6 else 0):                       # the winding thread: rings round the spool, tipped a third of a turn each
        lean = n * 1.05 + (.4 if tall else turn * f + .5); r0 = 6.4
        for i in range(40):
            t = i / 39 * math.pi; x, y = math.cos(t) * r0, math.sin(t) * (2.2 + n * .6); p = (round(cx + x * math.cos(lean) - y * math.sin(lean)), min(0, round(cy + x * math.sin(lean) + y * math.cos(lean))))
            if p in body and body[p] not in 'seWo' and part.get(p) != 'face': body[p] = 'r'; sew[p] = 'r'
    spots = tuple((*back[i % 4], n) for i, (_, _, n) in enumerate(ENDS.get(level, {}).get(fr.dir, ()))); loose = ends(h, m, fr, level, lambda x, y: (x, y), spots)
    return threaded(h, body, {p: c for p, c in loose.items() if p not in body or part.get(p) not in ('face', 'hand')}, sew)
# what his thread does to the world: scraps fall off him, a blow drags a loose end through the foe and leaves it stitched, his way is sewn into the grass
SNIP = [[{(x - 2, y): v for y, r in enumerate(g.split('/')) for x, v in enumerate(r) if v != '.'} for g in q.split()] for q in ('rr..../.wrr../...wr r..rr/wrrw. .rrrr/rw..w', '.rrr./rw.wr ..rr/.rw./rw.. rrr../w.wrr', 'rrr.../..wrrr rr../.wr./..rr .rr.r/rw.rw')]          # curled thread: two turns in the air, then lying
CLOTH = [[{(x - 2, y): v for y, r in enumerate(g.split('/')) for x, v in enumerate(r) if v != '.'} for g in q.split()] for q in ('arr../.arrr/..www arr/.rr/.ww .arrr/www.w', 'rrr./arrr/.ww. .ar./arr./wrw. rrrr./.wwww')]
class Scrap(Piece):                                  # thrown, soon held by the air, turns over on its way down, lies a moment
    def __init__(s, *a, **k): super().__init__(*a, g=.2, rest=5, bounce=0, **k); s.swing = random.random() * 6
    def step(s):
        if not s.down: s.vx *= .91; s.vy *= .91; s.vu = max(-1.3, s.vu); s.x += math.sin(s.t * .3 + s.swing) * .45
        super().step()
    def draw(s, sc):
        if s.lie > 5 or s.t <= s.wait: return
        a, b, l = s.px; q = l if s.down else (a, b)[int(s.t * .2 + s.swing) % 2]; low = max(y for _, y in q); sc.put(Cell({(x, y - low): 'w' if s.down and v != 'k' else v for (x, y), v in q.items()}), s.x, s.y, lift=s.up, shadow=not s.down and s.up < 30, z=s.z)
def scraps(c, x, y, up, n, way=0, power=1.5, wide=120, kind=None, level=3, z=.6):
    dark = lambda g: {p: {'a': 'w', 'r': 'w', 'w': 'k'}[v] if level > 3 else {'a': 'r'}.get(v, v) for p, v in g.items()}
    for i in range(n):
        a = math.radians(way + ((i + .5) / n - .5) * wide + random.uniform(-14, 14)); v = power * random.uniform(.7, 1.3); q = random.choice(SNIP) if kind != 'cloth' else [dark(g) for g in random.choice(CLOTH)]
        c.pieces.append(Scrap(q, x, y + random.uniform(-1, 1), max(1, up + random.uniform(-3, 3)), math.cos(a) * v, math.sin(a) * v * .4, random.uniform(.5, 1.1), z=z))
def under(px): return {**{(x, y + 1): 'k' for x, y in px}, **px}             # a thread's shade
def lash(c, h, foe, big=0, wait=0, low=False):       # a loose end of his is dragged after the blade: thrown over, straight through the foe, taut, then it sags and is drawn home
    t0 = c.t + wait; far = [0, 0]; s_ = -1 if low else 1
    def d(sc, t):
        k = t - t0
        if not 0 <= k < 7: return
        if k < 4: far[:] = min(46, abs(foe.x - h.x) + 1 + 3 * big), foe.lift + h.y - foe.y
        f = h.f; out = {}; reach = (.4, .9, 1, 1, .8, .45, .18)[k]; bow = (-3, 9, 4, 0, -4, -6, -3)[k]; wave = (0, 2, 1.2, 0, 1.2, 1.6, 1)[k]; q = None
        for i in range(61):
            u = i / 60; x = far[0] * reach * u - (8 if k == 0 else 0) * math.sin(u * math.pi); y = 8 + s_ * bow * math.sin(u * math.pi) * (1 if k else -1) + wave * math.sin(u * 9 - k * 1.9) * u + far[1] * u; p = (round(f * x), -round(max(0, y)))
            for r in line_(q, p) if q else [p]: out[r] = 'e' if k == 3 and u > .6 else 'r'
            q = p
        sc.put(Cell(under(out), True), h.x + 5 * f, h.y + 1, lift=h.lift, shadow=False, z=1.3)
    c.each.append(d)
def cross(k, r, born=0):                             # one cross stitch, r px a leg: one leg after the other goes through, then it is pulled tight
    out = {}; n = min(1, k / 2.5); m = max(0, min(1, (k - 2.5) / 2.5))
    for a in range(-r, r + 1):
        u = (a + r) / (2 * r)
        for w in range(1 + (r > 2)):
            if u <= n: out[a + w, -a] = 'r'
            if u <= m: out[a + w, a] = 'r'
    if k >= 4: out[0, 0] = 'e' if k > 7 else 'W'
    return out
def sew_foe(c, foe, n, r, wait=1, life=30, slant=False):     # the wound is sewn: n stitches over the foe, pulled tight till it shrinks, then they burst and hang down
    t0 = c.t + wait; gap = 2 * r + 2; M = foe.__dict__.setdefault('sewn', [0]); M[0] = mine = t0
    def d(sc, t):
        k = t - t0
        if k < 0 or k > life or foe.hidden or M[0] != mine: return
        out = {}
        for i in range(n):
            q = k - i * 2; X = round((i - (n - 1) / 2) * gap)
            if q < 0: continue
            if k < life - 8:
                g = cross(q, r - (1 if 6 < q < 12 and r > 2 else 0)); g = {(x, y): v for (x, y), v in g.items() if x in (-y, 1 - y)} if slant else g; out.update({(X + x, y): v for (x, y), v in g.items()})
            else: j = k - life + 8; out.update({(X + x * (1 + (a > 0)), a * 2 // 2 + j * j // 6): 'r' if j < 5 else 'w' for x in (-1, 1) for a in range(-1, 3 - j // 3)})         # burst: what is left of it falls
        if n > 1 or r > 3:
            if 8 <= k < 12: foe.sq = 1.1
            elif k == 12: foe.sq = 1
        sc.put(Cell(under(out), True), foe.x, foe.y + 2, lift=foe.high + foe.lift, shadow=False, z=5)
    c.each.append(d)
LEGS = dict(a=((-2, 2), (-1, 1), (0, 0), (1, -1), (2, -2)), b=((-2, -2), (-1, -1), (0, 0), (1, 1), (2, 2)))
def sew_ground(c, spots, r=2, wait=0, each=2, tear=0):       # thin crosses in the grass, one after the other: two legs go through, it is pulled tight, the thread slips out; tear: the ground is open there first and shuts stitch by stitch. r 0: only a short running stitch
    t0 = c.t + wait; seed = random.randrange(99); x0, y0 = spots[0]; N = len(spots); lead = 2 if tear else 0; last = lead + N * each + 13
    def d(sc, t):
        k = t - t0
        if k < 0 or k > last: return
        out = {}
        if tear:
            b = spots[-1][0] - x0; f = 1 if b > 0 else -1; n = abs(round(b)) + 7
            for i in range(n):
                near = min(N - 1, max(0, round((i - 3) / max(1, n - 7) * (N - 1)))); shut = max(0, min(1, (k - lead - near * each - 3) / 4)); u = i / (n - 1); y = round(lerp(0, spots[-1][1] - y0, u) + 1.2 * math.sin(i * .9 + seed)); w = min(1, (k + 1) / 2) * tear * (1 - shut) * math.sin(math.pi * min(1, u * 1.1 + .06)) * (.6 + .8 * noise2(i // 2, 3, seed))
                if u > (k + 1) / 2 or shut >= 1 or w <= .2: continue
                for v in range(-round(w), round(w) + 1): out[f * (i - 3), y + v] = 'k' if abs(v) < w - .4 or v < 0 else 'w'
        for i, (x, y) in enumerate(spots):
            q = k - lead - i * each
            if q < 0 or q > 12: continue
            X, Y = round(x - x0), round(y - y0) + (N > 2) * ((i * 7 + seed) % 3 - 1)
            if not r:
                for a in range(-1, 2):
                    if a + 1 <= q and a + 1 > q - 9: out[X + a, Y] = 'r' if q < 3 else 'w'
                continue
            tight = q > 6; legs = LEGS['a'][:2 + 2 * int(q) + (q > 0)] + (LEGS['b'][:max(0, int(q) * 2 - 3)] if q > 1 else ())
            for a, b in legs:
                if tight and abs(a) > 1 or q > 10 and a < q - 11: continue
                out[X + a, Y + b] = 'w' if q > 8 else 'e' if q == 7 and a == 0 else 'r'
        out and sc.flat(Cell(out), x0, y0)
    c.each.append(d)
def live(c, h, level):
    m = h.mem
    if h.act == 'idle' and level > 2 and h.t % (110 - 10 * level) == 40: m['gleam'] = h.t                 # at rest a pull runs down the seam now and then: it holds
def step(c, h, level, run):                          # from 4 on his run sews: a short stitch behind his foot, soon drawn out
    m = h.mem; m['foot'] = 1 - m.get('foot', 0); b = -h.f if h.dir in ('right', 'left') else 0; away = 1 if h.dir == 'up' else -1 if h.dir == 'down' else 0
    if level > 3 and run and (level > 4 or m['foot']): sew_ground(c, [(h.x + b * 7 + (0 if b else (2 * m['foot'] - 1) * 3), h.y + away * 5 + (m['foot'] if b else 0))], 0)
def rolled(c, h, level):
    m = h.mem; m['gleam'] = h.t + 12; f = h.f; h.mem['wound'] = h.t
    if level < 4: scraps(c, h.x - 4 * f, h.y, 6, 1, 180 if f > 0 else 0, 1.1, 80, 'cloth', 4)
    else: sew_ground(c, [(h.x + f * (3 + i * 8), h.y + 1) for i in range(4)], 0 if level < 5 else 2, 3, 2)      # his way is a seam; when he stands the thread comes back to him
def struck(c, h, level, move):
    m = h.mem; a = LIGHT[move][1]; m['pull'] = a // 2 + 1 if level > 2 else 0; m['kick'] = m.get('kick', 0) + 2.2 * h.f
def landed(c, h, level, move, foe):
    m = h.mem; big = move in ('l3', 'heavy', 'heavy2'); f = h.f; way = 0 if f > 0 else 180; m['gleam'] = h.t; m['fling'] = (f * (4 + 2 * big), -1.2); m['kick'] = m.get('kick', 0) + f * (3 + 2 * big); odd = move in ('l2', 'heavy2')
    if level == 2:
        if big: sew_foe(c, foe, 1, 3, slant=True, life=22); scraps(c, h.x - 5 * f, h.y, 8, 2, 180 - way, 1.2, kind='cloth', level=4)
        return
    if level == 3:
        sew_foe(c, foe, 1, 4 if big else 3, slant=not big, life=26); big and lash(c, h, foe, 1, low=odd); big and scraps(c, h.x - 5 * f, h.y, 8, 1, 180 - way, 1.2, kind='cloth', level=4); return
    lash(c, h, foe, big, low=odd); heavy = big and move != 'l3'
    if level == 4: sew_foe(c, foe, 1 + big, 3, 2, 26); heavy and sew_ground(c, [(h.x + f * (13 + i * 8), h.y + 2) for i in range(3)], 2, 4, 2, 1.2); return
    big and lash(c, h, foe, 1, 1, not odd); sew_foe(c, foe, 1 + big, 4, 2, 28)               # 5: two ends tie the foe up; once they are home the ground rips and is sewn shut
    if heavy: sew_ground(c, [(h.x + f * (12 + i * 8), h.y + 2) for i in range(5)], 2, 5, 2, 2)
    if big: c.jolt = max(c.jolt, 4); m['wide'] = .22
def holes(level):                                    # where his front is sewn, from the neck down, px round his feet at rest
    if level < 4: p = sorted((x, y + TOP['down']) for (x, y), v in GRID[level, 'down'].items() if v == 'e'); p.sort(key=lambda q: q[1]); return p[::2]
    return [(round(x), round(y + TOP['down'])) for s in SEAM[level, 'down'] for x, y in along(s[:-1], PACE[s[-1]], 2)]
def needle(c, h, level, n, side=1):                  # the seam is sewn stitch by stitch: the thread runs out of the last hole to his hand, out and back once a stitch, then one hard tug
    m = h.mem; dx, dy = anchor(h.frame()); P = [(x + dx, min(-1, y + dy)) for x, y in holes(level)]
    for k in range(n):
        u = (k + 1) / n; m['done'] = u; x, y = P[min(len(P) - 1, int(k / n * len(P)))]; w = abs(math.sin((k + 1) / n * math.pi * max(2, n // 4))); X, Y = round(x + side * (3 + 8 * w)), round(y - 2 - 4 * w)
        def over(q, a=(x, y), b=(X, Y), w=w):
            mid = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + 2.5 * (1 - w)); L = {p: 'r' for p in line_(a, mid) + line_(mid, b)}; N = {(b[0] + side * i, b[1] - i): ('b', 'W', 'y')[i] for i in range(3)}; N = {**{(x, y + 1): 'k' for x, y in N}, **N}; return Look(q.body, q.behind, {**under(L), **N}, q.glow)
        m['paint'] = over; yield
    m.pop('paint'); m['done'] = 1; m['gleam'] = h.t; m['wide'] = -.16; c.jolt = max(c.jolt, 2)
def pose(h, act, i, n):
    for _ in range(n): h.act, h.i = act, i; yield
def rise(c, h, level):
    h.dir = 'down'; h.act = 'idle'; yield from {2: rise2, 3: rise3, 4: rise4, 5: rise5}[level](c, h); h.act, h.i = 'idle', 0
def rise2(c, h):                                     # the cape rips from the neck to the hem; he looks at it, and sews it shut
    h.set_level(2); m = h.mem; m['done'] = 0; st = [-14]; m['mix'] = lambda x, y: y < st[0]
    for k in range(4):
        st[0] = (-9, -5, -1, 9)[k]; h.act, h.i = ('hurt', 0) if k < 3 else ('idle', 0)
        if k == 1: scraps(c, h.x + 4, h.y + 1, 9, 3, 0, 1.5, 160, 'cloth', 2); c.jolt = 3; c.dust(h.x + 6, h.y, 3, 1)
        yield
    m.pop('mix'); m['kick'] = 5; yield from h.stand(4); yield from needle(c, h, 2, 12); scraps(c, h.x + 5, h.y + 1, 7, 1, 0, .9); yield from h.stand(3)
def rise3(c, h):                                     # it tears the other way; the wind blows a dark rag against him, he takes it, and darns it on
    st = {'k': 0.}
    def rag(sc, s):
        q = st['k']; X = lerp(44, 6, q ** .8); t = math.sin(q * 8 + 1.2) * (1 - q) * .7; px = {}
        for x in range(-4, 5):
            for y in range(-2, 4):
                if (x, y) in ((-4, -2), (4, 3), (-1, 3), (2, -2)): continue
                px[x, round(y + t * x)] = 'w' if y < 2 and x < 3 else 'k' if (x + y) % 2 else 'w'
        sc.put(Cell(ink(px)), s.x + X, s.y + 1, lift=5 + 5 * math.sin(q * 9) * (1 - q), shadow=False, z=.9)
    h.over.append(rag)
    for k in range(9): st['k'] = k / 8; h.act, h.i = ('hurt', 0) if k == 7 else ('idle', 0); k == 3 and scraps(c, h.x - 5, h.y + 1, 8, 2, 180, 1.2, 120, 'cloth', 3); yield
    h.over.remove(rag); h.set_level(3); m = h.mem; m['done'] = 0; m['kick'] = -6; c.jolt = 3; c.dust(h.x + 7, h.y, 4, 1); scraps(c, h.x + 7, h.y + 1, 7, 2, 0, 1.4, 140, 'cloth', 4)
    yield from pose(h, 'cleave', 1, 3); yield from needle(c, h, 3, 10, -1); m['fling'] = (5, -3); yield from h.stand(3)
def rise4(c, h):                                     # the red goes out of the cloth from the hem up; then the crosses go in, one after the other, each with a jerk
    h.set_level(4); m = h.mem; m['done'] = 0; st = [2.]; m['mix'] = lambda x, y: y > st[0] + soft(x + 20, y, 3) * 5 - 2.5
    for k in range(9): st[0] = lerp(2, -17, ((k + 1) / 9) ** 1.3); h.act, h.i = 'cleave' if k > 4 else 'idle', 0 if k <= 4 else 1; k % 3 == 1 and scraps(c, h.x + (-1) ** k * 7, h.y + 1, 7, 1, 180 if k % 2 else 0, 1, 60, 'cloth', 3); yield
    m.pop('mix'); n = 5
    for k in range(n): m['done'] = (k + 1) / n; m['wide'] = -.14; m['kick'] = (-1) ** k * 4; h.act, h.i = 'cleave', 2 if k % 2 else 1; m['gleam'] = h.t - 3 * k; yield; yield
    m['done'] = 1; c.jolt = 3; [c.dust(h.x + f * 7, h.y, 4, f) for f in (-1, 1)]; scraps(c, h.x, h.y - 3, 4, 2, -90, 1.6, 200, z=.1); m['fling'] = (-6, -4); m['gleam'] = h.t; yield from h.stand(3)
def rise5(c, h):                                     # every seam lets go: all his thread runs out over the grass in one long coil, then it is wound home, turns him like a spool, and laces him shut
    st = {'k': 0}; TURNS = 2.1
    def coil(front):
        def g(sc, s):
            k = st['k']; out = min(1, (k + 1) / 6); wind = max(0, min(1, (k - 7) / 9)); R = lerp(lerp(9, 31, EASE['out'](out)), 7.5, wind ** 1.4); H = 13 * min(1, wind * 1.6); px = {}; q = None; n = 170
            for j in range(round(n * min(1, out * 1.1)) + 1):
                u = j / n
                if u < wind * .55: continue
                a = u * TURNS * math.tau + .6 - wind * 9 - out; r = lerp(6.5, R, u ** .8) * (1 + (1 - wind) * (.2 * math.sin(u * 17 + 1) + .11 * math.sin(u * 41))); x, y = math.cos(a) * r + (1 - wind) * 3.5 * math.sin(u * 27) * u, math.sin(a) * r * .42 + (1 - wind) * 1.8 * math.sin(u * 33 + 2) * u; p = (round(x), round(y - H * (1 - u * .75) - 3 * (1 - out)))
                if (y > 0) == front:
                    for z in line_(q, p) if q and abs(q[0] - p[0]) + abs(q[1] - p[1]) < 7 else [p]: px[z] = 'e' if wind > .1 and (j - k * 11) % 57 < 9 else 'r'
                q = p
            px and sc.put(Cell(under(px), True), s.x, s.y + 1, shadow=False, z=.9 if front else .1)
        return g
    F, B = coil(True), coil(False); h.over += [F, B]; scraps(c, h.x, h.y - 3, 4, 3, -90, 1.8, 200, 'cloth', 4, z=.1); c.jolt = 2
    for k in range(7): st['k'] = k; h.mem['done'] = 1 - (k + 1) / 7; h.act, h.i = ('hurt', 0) if k < 2 else ('cleave', 1); h.mem['wide'] = .05 * k; yield
    h.set_level(5); m = h.mem; m['done'] = 0; edge = [0.]; m['mix'] = lambda x, y: y > edge[0]
    for k in range(12):
        st['k'] = 7 + k; edge[0] = 2 - 2.4 * k; h.act, h.i = 'idle', 0; h.dir = ('down', 'right', 'up', 'left')[(k // 2 + 1) % 4] if k < 10 else 'down'; m['done'] = max(0, (k - 3) / 8); k % 3 == 0 and c.dust(h.x + (-1) ** k * 9, h.y + 2, 2, (-1) ** k); yield
        if k == 8: m.pop('mix')
    h.over.remove(F); h.over.remove(B); m['done'] = 1; m['wide'] = -.25; m['gleam'] = h.t; yield from pose(h, 'hurt', 0, 2)
    m['wide'] = .3; m['fling'] = (0, -6); [c.dust(h.x + f * 8, h.y, 6, f) for f in (-1, 1)]; c.jolt = 4; scraps(c, h.x, h.y - 3, 4, 3, -90, 2, 200, z=.1); sew_ground(c, [(h.x + a, h.y + 3 + abs(a) % 3) for a in (-20, -11, 12, 21)], 2, 1, 2)
    yield from pose(h, 'cleave', 1, 3); yield from h.stand(3)
