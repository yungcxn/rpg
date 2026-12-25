# plough.py: the Plough: he is where the ox was, it comes behind him on a rope. a turned under, b sown, c in the yoke. the ground itself (Row: a furrow of sods on hinges,
# Pit, earth) is used by spade.py too. space: x right, y toward us, z up; seen at (x, y * .6 - z)
import keys
from scene import *
P = Pose
D = .6
def see(p): return p[0], p[1] * D - p[2]
def earth(x, y, seed=0, lit=0):                       # rust, wine and ink, a lit clod here and there
    n = soft(x, y, seed) + (noise2(x, y, seed + 3) - .5) * .35 + lit
    return 'k' if n < .22 else 'w' if n < .5 else 'u' if n < .84 else 'o'
def poly(px, pts, tone):                              # a filled face, its px nearest
    q = [see(p) for p in pts]; n = len(q); xs, ys = [a for a, _ in q], [b for _, b in q]
    for x in range(math.floor(min(xs)), math.ceil(max(xs)) + 1):
        for y in range(math.floor(min(ys)), math.ceil(max(ys)) + 1):
            on = False
            for i in range(n):
                (a, b), (c, d) = q[i], q[i - 1]
                if (b > y) != (d > y) and x < (c - a) * (y - b) / (d - b) + a + .01: on = not on
            if on: px[x, y] = tone(x, y) if callable(tone) else tone
def rod(px, pts, w, tones):                           # a bent bar through places in space, w from its first to its last
    q = curve([see(p) for p in pts]); n = len(q); w = w if isinstance(w, tuple) else (w, w)
    for i in range(0, n - 1): line(px, q[i], q[min(n - 1, i + 1)], lerp(w[0], w[1], i / n), tones)
def turn3(p, yaw, pitch, roll):                       # along, across, up -> space
    a, b, u = p; r = math.radians(roll); b, u = b * math.cos(r) - u * math.sin(r), b * math.sin(r) + u * math.cos(r); r = math.radians(pitch); a, u = a * math.cos(r) - u * math.sin(r), a * math.sin(r) + u * math.cos(r)
    r = math.radians(yaw); return a * math.cos(r) - b * math.sin(r), a * math.sin(r) + b * math.cos(r), u
LV = {1: dict(rope=36, hitch=(20, 0, 8), h=3.2, rows=1, smear='sou', dust='uuwn'), 2: dict(rope=40, hitch=(23, 0, 7), h=3.8, rows=1, smear='Wyb', dust='yuwn'), 3: dict(rope=46, hitch=(25, 0, 8), h=2.6, rows=3, smear='Wyn', dust='Wyyb')}
def plough_px(level, yaw, pitch=0, roll=0, t=0, live=0):
    """px round the place its share meets the ground; yaw: where its beam points (0 right, 90 toward us). live 0..1: level 3's ribs lit and open"""
    T = lambda a, b, u: turn3((a, b, u), yaw, pitch, roll); parts = []
    def part(at, fn): parts.append((T(*at)[1] + .02 * T(*at)[2], fn))
    if level == 1:
        def plank(px, a, b, w, tones, seed):          # split timber: flat, grain in it, its end cut square
            q, r = see(T(*a)), see(T(*b)); g = {}; line(g, q, r, w, tones); d = math.dist(q, r) or 1; ux, uy = (r[0] - q[0]) / d, (r[1] - q[1]) / d
            for (x, y), v in g.items(): u = (x - q[0]) * ux + (y - q[1]) * uy; px[x, y] = 's' if u > d - 1.2 or u < .8 else 'w' if v != 's' and soft(int(u / 2), int((x * uy - y * ux) * 1.5) + seed, seed) > .66 else v
        part((9, 0, 6), lambda px: (plank(px, (1, 0, 6.5), (22, 0, 9), 3.4, 'suw', 4), rod(px, [T(17, 0, 10.6), T(17, 0, 6.2)], 1.8, 'sW'), rod(px, [T(19.4, 0, 10.8), T(19.4, 0, 6.6)], 1.2, 's')))
        part((-6, 0, 8), lambda px: plank(px, (0, 0, 4), (-9, 0, 17), 3, 'suw', 9)); part((-7, .5, 14), lambda px: plank(px, (-6.5, -5, 13.5), (-6.5, 5, 13.5), 2.2, 'su', 2)); part((-7, .4, 14), lambda px: rod(px, [T(-9.5, 0, 12), T(-4, 0, 14.8)], 1.4, 'su'))
        part((3, 1, 2), lambda px: (poly(px, [T(-3, -.6, 6), T(2, -2.4, 5.6), T(10, 0, -1), T(1, 2.4, 1), T(-3, .6, 2.6)], lambda x, y: 'y'), rod(px, [T(-2, .6, 5.6), T(9, .2, -.6)], 1.4, 'W'), rod(px, [T(-2, 1.4, 2.6), T(8, .4, -1)], 1.3, 'b')))
        part((4, 1.4, 6), lambda px: rod(px, [T(4, .6, 9), T(1.5, .6, 4)], 1.8, 'Wb'))
    elif level == 2:
        def wheel(px):
            for i in range(4): a = i * math.pi / 2 + t * .1 + .4; rod(px, [T(17, 2, 4), T(17 + 3.6 * math.cos(a), 2, 4 + 3.6 * math.sin(a))], 1, 'u')
            for i in range(40): a = i / 40 * math.tau; q = see(T(17 + 5 * math.cos(a), 2, 4 + 5 * math.sin(a))); X, Y = round(q[0]), round(q[1]); px[X, Y] = 'W' if 1.6 < a < 2.6 else 'w' if 4.4 < a < 6.1 else 'r'
            X, Y = map(round, see(T(17, 2, 4))); px[X, Y] = 's'; px[X, Y + 1] = 'w'
        part((8, 0, 8), lambda px: rod(px, [T(25, 0, 7), T(17, 0, 10.5), T(4, 0, 10), T(-7, 0, 8)], (2.6, 3.4), 'ybn'))
        for s in (-1, 1): part((-10, 3 * s, 11), lambda px, s=s: (rod(px, [T(-4, s, 7), T(-10, 2.5 * s, 11), T(-16, 4 * s, 16)], (2.4, 2.2), 'ruw'), rod(px, [T(-14.5, 3.7 * s, 14.6), T(-17, 4 * s, 16.4)], 2.4, 'Wb')))
        part((9, 0, 4), lambda px: rod(px, [T(9, 0, 10), T(10, 0, 4), T(13, 0, 0)], (2.6, 1.2), 'Wb')); part((17, 2.4, 4), wheel)
        def board(px):                                # the curved plate: a low nose, it climbs and turns over to its wing like a wave
            S = [(11, 0, -1, -.4), (6, .8, -1, 3.4), (1, 2, -1, 7), (-4, 4, .6, 9.6), (-9, 6.6, 4, 12), (-13, 9, 9, 14.5), (-15, 10.5, 13, 16)]
            for i, (p, q) in enumerate(zip(S, S[1:])):
                for j, c in enumerate(('byyW', 'byWy', 'nbyW', 'nbby', 'nnby', 'nnbW')[i]):
                    k0, k1 = j / 4, (j + 1) / 4; z = lambda s, k: T(s[0], s[1] + 2.2 * math.sin(k * 3), lerp(s[2], s[3], k)); poly(px, [z(p, k0), z(q, k0), z(q, k1), z(p, k1)], c)
        part((0, 3, 4), board)
    else:
        beat = .5 + .5 * math.sin(t * .11); op = live * 1.2 + .5 * beat
        part((14, 0, 9), lambda px: (rod(px, [T(28, 0, 8), T(20, 0, 10), T(12, 14, 8)], 2.6, 'yb'), rod(px, [T(28, 0, 8), T(18, 0, 10), T(-10, -14, 8)], 2.6, 'yb')))
        for n, o in enumerate((-10, 0, 10)):
            def rib(px, o=o, n=n):
                e, w_ = o * 1.2, o * 1.4; pts = [T(e + 11, w_, -1), T(e + 4, w_, 1), T(e - 1 - op, w_, 6), T(e - 3 - 2 * op, w_, 12), T(e - 1 - 3 * op, w_, 18), T(e + 5 - 3 * op, w_, 22 + op)]
                q = curve([see(p) for p in pts]); N = len(q); g = {}
                for i in range(N - 1): line(g, q[i], q[i + 1], .8 + 4.6 * math.sin(min(1, .1 + i / N * .95) * math.pi), 'n')
                px.update(ink(g)); run = (t * .9 + n * 13) % (N + 30)
                for i, (x, y) in enumerate(q):        # its back is an edge and catches the light; a cold light climbs in it
                    w = .3 + 2 * math.sin(min(1, .1 + i / N * .95) * math.pi); a, b = q[max(0, i - 2)], q[min(N - 1, i + 2)]; m = math.dist(a, b) or 1; nx, ny = (b[1] - a[1]) / m, -(b[0] - a[0]) / m; k = 1 if nx * 1 < 0 or (abs(nx) < .2 and ny < 0) else -1; X, Y = round(x + nx * w * k), round(y + ny * w * k)
                    if i < N * .25 or i > N * .9: px[round(x), round(y)] = 'W' if i < N * .2 or i > N * .94 else 'y'
                    px[X, Y] = 'W' if abs(i - run) < 5 or live > .6 and soft(i, n, 3) > .4 else 'y' if i < N * .75 else 'b'
                    if i % 9 == 4 and N * .25 < i < N * .8: px[round(x - nx * w * k * .4), round(y - ny * w * k * .4)] = 'b'
            part((o, o + 1, 8), rib)
    out = {}
    for _, fn in sorted(parts, key=lambda q: q[0]): px = {}; fn(px); out.update({q: 'k' for q in ink(px)}); out.update(px)
    return out
class Sod:                                            # a slab of the meadow hinged on the near rim: angle 0 it lies shut, 90 it stands, 180 it lies turned over, earth up
    def __init__(s, x0, x1, y, L, seed, a=0): s.x0, s.x1, s.y, s.L, s.seed, s.a, s.to, s.wait, s.rate, s.shut, s.shake = x0, x1, y, L, seed, a, a, 0, 24, False, 0
    def step(s, c):
        if s.wait > 0: s.wait -= 1; return False
        if s.a == s.to: return False
        d = s.to - s.a; r = s.rate * (.45 + 1.1 * abs(math.sin(math.radians(s.a)))) if s.to >= s.a else s.rate * (.35 + (180 - s.a) / 110); s.a = s.to if abs(d) <= r else s.a + r * (1 if d > 0 else -1)
        if s.a == s.to and s.to in (0, 180):
            x = (s.x0 + s.x1) / 2; c.burst('dirt', x, s.y + (3 if s.to else -3), 1, 4, 1.3, lift=1.5, shape='chip', rest=18, glow=False); s.shut = s.to == 0; return True
        return False
    def cell(s, hump=0):                              # no ink of its own: the row inks what hangs together
        a = math.radians(s.a + (s.shake and 6 * math.sin(s.shake * 2.1 + s.seed))); ca, sa = math.cos(a), math.sin(a); px = {}; grass = s.a < 148; T = 2.6 if grass else 1.8; own = noise2(s.seed, 3); W = s.x1 - s.x0 + 1
        for x in range(s.x0, s.x1 + 1):
            e = min(x - s.x0, s.x1 - x); torn = noise2(x // 2, s.seed, 9); L = s.L * (.84 + .3 * own) - 2.2 * torn - (2.2 if e == 0 else .6 if e == 1 else 0); slant = (x - s.x0 - W / 2) * (own - .5) * .35 if not grass else 0
            for i in range(int(L * 2) + 1):
                u = i / 2; hy = hump * math.sin(min(1, u / L) * math.pi) * (1 - .3 * noise2(x // 3, s.seed, 2))
                for th in ((0, T) if not grass else (T, 0)):       # the far side of the slab first: it is seen past the near one
                    y, z = -u * ca - th * sa, u * sa - th * ca * (1 if s.a > 12 or not grass else 0); Y = round(y * D - z - hy + slant)
                    if not grass:                     # earth up: wet and dark in its folds, a lit crest where the slab breaks over, grass hangs out from under it
                        f = u / L; n = soft(x * 1.0 // 1, int(u * 1.3) + s.seed * 5, s.seed); c = ('g' if f < .93 else 'n') if not th else 'k' if x == s.x0 and noise2(int(u), s.seed) > .25 else ('u' if n > .42 else 'w') if f < .3 else 'o' if .3 <= f < .42 and n > .74 else 'k' if n < .2 else 'w' if n < .66 or f > .8 else 'u'
                    elif th: c = 'k' if u > L - .8 else earth(x, int(u), s.seed, -.12)
                    else: c = 'w' if u > L - 1 and s.a > 12 and torn > .4 else 'g' if x == s.x0 and u > L * .4 or (x * 3 + s.seed) % 5 == 0 and int(u + x) % 5 < 3 or s.a > 70 and noise2(x, int(u / 3), s.seed) < .35 or s.a > 40 and u < 2.5 else 'l'
                    px[x, Y] = c
        if s.a <= 12 and (hump or s.shut):            # shut again, never quite: a torn seam
            top = lambda x: round(-(s.L * (.84 + .3 * own) - 2.2 * noise2(x // 2, s.seed, 9)) * D - hump * .2)
            for x in range(s.x0, s.x1 + 1):
                if noise2(x, s.seed) > .25: px[x, top(x)] = 'w' if noise2(x // 2, s.seed) > .45 else 'k'
            for i in range(int(s.L * .8)):
                if noise2(i // 2, s.seed, 4) > .35: px[s.x0, round(-i * D)] = 'w' if i % 5 == 0 else 'g'
        return px
class Row:
    """a furrow along x, its middle at y(x): cut(x, y) opens it on to there; sods lie on its near side; shut(x) closes it from there on. in: who lies in it"""
    all = []
    def __init__(s, c, h=2.6, n=8, seed=None, face=1, sods=True): s.c, s.h, s.n, s.seed, s.cols, s.sods, s.full, s.life, s.with_, s.gone, s.hot = c, h, n, random.randrange(99) if seed is None else seed, {}, [], [], None, sods, False, 0; c.rows.append(s); s.run = 0; s.want = n
    def y(s, x): return s.cols[min(s.cols, key=lambda q: abs(q - x))] if s.cols else 0
    def has(s, x): return s.cols and min(s.cols) + 3 < x < max(s.cols) - 3
    def cut(s, x, y):
        x = round(x)
        if not s.cols: s.cols[x] = y; s.last = x; return
        d = 1 if x > s.last else -1; y0 = s.cols[s.last]; n = abs(x - s.last)
        for i in range(1, n + 1):
            q = s.last + d * i; s.cols[q] = lerp(y0, y, i / n)
            if s.with_: s.run += 1
            if s.with_ and s.run >= s.want: a, b = sorted((q, q - d * (s.want - 1))); s.run = 0; s.want = s.n + round((noise2(len(s.sods), s.seed, 4) - .45) * 7); o = Sod(a, b, s.cols[q] + s.h, (2 * s.h + 2) / D, s.seed + len(s.sods) * 7); o.to = 180; s.sods.append(o)
        if n: s.last = x
    def order(s, x): return sorted(s.sods, key=lambda o: abs((o.x0 + o.x1) / 2 - x))
    def shut(s, x, every=2, rate=26, wait=0):
        for i, o in enumerate(s.order(x)): o.to = 0; o.wait = wait + round(i * every); o.rate = rate
    def raise_(s, a): 
        for o in s.sods: o.to = a; o.rate = 9
    def step(s):
        fell = [o for o in s.sods if o.step(s.c)]
        for o in fell:
            if o.shut: s.closed(o)
        if s.sods and all(o.shut for o in s.sods) and s.life is None: s.life = 46
        if s.life is not None: s.life -= 1; s.gone = s.life <= 0
    def closed(s, o):
        m = (o.x0 + o.x1) / 2; s.c.jolt = max(s.c.jolt, 2)
        for f in s.full:
            if not f.hidden and abs(f.x - m) <= s.n * .8: s.c.bury(f, s)
    def flat(s, sc):
        if not s.cols: return
        lo, hi = min(s.cols), max(s.cols); px = {}; fade = 1 if s.life is None else s.life / 30
        shut = {x for o in s.sods if o.shut for x in range(o.x0, o.x1 + 1)}
        for x, y in s.cols.items():
            if x in shut: continue
            w = min(1, (min(x - lo, hi - x) + 1) / 6) ** .6; h = s.h * w; t, b = round(y - h - 1.4 * noise2(x // 2, 1, s.seed)), round(y + h)
            px[x, t - 1] = 'g'; px[x, b + 1] = 'w' if noise2(x, 2, s.seed) > .4 else 'g'
            for q in range(t, b + 1): px[x, q] = 'k' if q == t else ('o' if noise2(x // 2, q, s.seed) > .88 else 'u') if q == t + 1 and h > 1.5 else ('w' if noise2(x // 2, q, s.seed) > .3 else 'u') if q <= t + max(1, h * .7) and h > 1.5 else 'w' if noise2(x // 3, q, s.seed + 5) > .86 else 'k'
        sc.flat(Cell(px if fade == 1 else {q: v for q, v in px.items() if soft(q[0], q[1] * 2, s.seed) < fade * 1.15}), 0, 0)
        lie, up, shade = {}, {}, {}
        for o in s.sods:
            q = o.cell(s.hot * (s.life or 0) / 46 if o.shut else 0); y0 = round(o.y)
            if fade < 1: q = {k: v for k, v in q.items() if soft(k[0], k[1], s.seed) < fade * 1.3}
            (px2 := lie if o.a > 150 else up if o.a > 12 else shade).update({(x, y + y0): v for (x, y), v in q.items()})
        if shade: sc.flat(Cell(shade), 0, 0)
        if lie: m = round(sum(o.y for o in s.sods) / len(s.sods)); sc.flat(Cell({(x + a, y + b): 'g' for x, y in lie for a, b in ((1, 1), (2, 1), (1, 2)) if (x + a, y + b) not in lie}), 0, 0); sc.put(Cell({(x, y - m): v for (x, y), v in under_ink(lie).items()}), 0, m, shadow=False, z=.5)
        if up: m = round(sum(o.y for o in s.sods) / len(s.sods)); sc.put(Cell({(x, y - m): v for (x, y), v in ink(up).items()}), 0, m, shadow=False, z=1)
def under_ink(px): return {**{(x, y + 1): 'k' for x, y in px if (x, y + 1) not in px and noise2(x // 2, y) > .2}, **px}
class Mob(Foe):                                       # deep: px it has gone into the ground; what is under the near rim is not seen
    def __init__(s, *a, **k): super().__init__(*a, **k); s.deep = 0; s.row = None; s.sinkto = 0; s.rim = 2; s.mud = 0; s.stuck = False; s.crooked = 0
    def tick(s):
        if s.stuck: s.held_ = True
        super().tick(); s.deep += max(-2.5, min(2.5, s.sinkto - s.deep)) if s.lift <= 0 else 0
    def cell(s):
        q = super().cell(); d = round(s.deep)
        if s.crooked: q = Cell({(x, y): v for (x, y), v in rot(q, s.crooked).px.items()}, q.glow)
        if d <= 0: return q
        r = s.rim; px = {(x, y + d): v for (x, y), v in q.px.items() if y + d <= r - (noise2(x + 40, 1) > .5)}; return Cell(px, q.glow)
    def fall_in(s, row, deep=9): s.row = row; s.sinkto = deep; s.stuck = True; s.y = row.y(s.x) + row.h - 1; row.full.append(s); s.vx = s.vy = 0; s.way = None; s.stunned = 0
class Ground(Stage):
    def __init__(s, *a, **k): super().__init__(*a, **k); s.rows = []; s.each.insert(0, s._rows); s.after_ = []
    def _rows(s, sc, t):
        for r in s.rows: r.step(); r.flat(sc)
        s.rows = [r for r in s.rows if not r.gone]
    def bury(s, f, row):                              # the ground shuts over it: it is broken in there, a hump stays and spits out what is left
        x, y = f.x, f.y; f.hidden = True; row.hot = 4; s.thud(x, y, 1.1); s.burst('steel', x, y, 2, 6 if not f.big else 12, 1.7, lift=2.8, shape='shard', rest=34, streak=0, life=30); s.burst('ember', x, y, 2, 7, 1.7, lift=2, life=16); s.puff(x, y, 3, 8, 'ouwn', 20, vu=.3)
class Plough:
    """x, y: where its share meets the ground; it follows him on its rope, or is moved by a script (free)"""
    def __init__(s, me, x=None):
        s.me, s.c, s.level = me, me.c, me.level; q = LV[s.level]; s.R = q['rope']; s.yaw = 0 if me.f > 0 else 180; s.x, s.y = me.x - s.R * me.f, me.y; s.pitch = 7; s.roll = 0; s.lift = 0; s.sunk = 0; s.free = False; s.sag = 5; s.live = 0; s.tied = True; s.team = None; s.rows = []; s.old = []; s.row = None; s.streak = 0; me.c.each.append(s.draw)
        s.grip = None; s.dvx = 0; s.shows = True
    def hitch(s): a = turn3(LV[s.level]['hitch'], s.yaw, s.pitch, s.roll); return s.x + a[0], s.y + a[1] * D, a[2] + s.lift
    def follow(s):
        m = s.me; dx, dy = m.x - s.x, m.y - s.y; d = math.hypot(dx, dy); x0 = s.x
        if d > s.R: k = min((d - s.R) / d, 5 / d); s.x += dx * k; s.y += dy * k
        if d > 14: want = math.degrees(math.atan2(dy / D, dx)); e = (want - s.yaw + 180) % 360 - 180; s.yaw += max(-14, min(14, e * .5))
        if abs(s.x - x0) > .3 and s.c.t % 4 == 0: s.c.burst('turf', s.x, s.y, 0, 1, .7, 180 if m.f > 0 else 0, 60, lift=.8, shape='leaf', rest=12, glow=False)
    def draw(s, sc, t):
        if not s.free: s.follow()
        if not s.shows: return
        q = LV[s.level]; low = lambda px, k=2: {a: v for a, v in px.items() if a[1] <= k}; px = plough_px(s.level, s.yaw, s.pitch, s.roll, t, s.live); g = {a: v for a, v in px.items()}
        if s.sunk > 0: g = {(x, y + round(s.sunk)): v for (x, y), v in px.items() if y + round(s.sunk) <= 2 + round(max(0, math.sin(math.radians(s.yaw)) * 14)) }
        xs = [a for a, b in px]; r0, r1 = min(xs), max(xs); sy = math.sin(math.radians(s.yaw)) * D
        if s.lift < 30: k = min(5, s.lift / 5); sc.flat(Cell({(a, b + round((a - 0) * math.tan(math.radians(s.yaw)) * D * .9) if abs(math.cos(math.radians(s.yaw))) > .5 else b): 'g' for a in range(round(r0 + 2 + k), round(r1 - 1 - k)) for b in range(-1, 4 if s.level < 3 else 5) if noise2(a // 2, b, 3) > (.0 if b in (0, 1) else .35)}), s.x, s.y)
        s.old.append((s.x, s.y, s.lift, g)); del s.old[:-4]
        if s.streak > 0:                              # it leaves itself behind for a moment, torn into streaks
            s.streak -= 1; tones = q['smear']; f = {}
            for i, (x, y, l, p) in enumerate(s.old[:-1]):
                for (a, b), v in p.items():
                    if v != 'k' and soft((a + round(x)) // 4, b * 2, 5) > .62 - .12 * i: f[a + round(x - s.x), b + round(y - s.y - l)] = tones[-1 - i % len(tones)] if i < 2 else tones[0]
            sc.put(Cell(f, True), s.x, s.y, shadow=False, z=-1.5)
        sc.put(Cell(g, True), s.x, s.y, lift=s.lift, shadow=False, z=0)
        if s.level == 3 and t % 7 == 0: a = random.choice((-9, 0, 9)); s.c.puff(s.x + a, s.y + a * .4, 18 + s.lift, 3.2, 'Wyyb', 20, vu=.35, vx=-.15)
        if s.level == 2 and t % 23 == 0: s.c.burst('ember', s.x - 2, s.y, 8 + s.lift, 1, .5, lift=.4, shape='chip', streak=0, rest=10, life=16)
        if s.level == 1 and t % 31 == 0: s.c.burst('turf', s.x, s.y, 5 + s.lift, 1, .3, lift=.2, shape='leaf', rest=16, glow=False)
        if s.team: s.team.traces(sc, t)
        elif s.tied: s.traces(sc, t)
    def traces(s, sc, t):
        m = s.me; h = s.hitch(); hands = [m.world(m.hand(0) if s.grip == 'hands' else (-3, -9 + round(m.p.sink)))]
        if s.level > 1: a = hands[0]; hands.append((a[0], a[1] + 1.5, a[2] - 3))
        for n, a in enumerate(hands):
            d = math.dist(a, h); slack = max(0, s.R - LV[s.level]['hitch'][0] + 1 - d); want = 1 + slack * .55; s.sag += (want - s.sag) * .35; px = {}; N = max(2, int(d * 1.4)); b = (h[0], h[1] + n * 2, h[2] - n)
            for i in range(N + 1):
                k = i / N; x, y, z = (lerp(p, q, k) for p, q in zip(a, b)); z = max(0, z - s.sag * 4 * k * (1 - k) - 0 + (math.sin(t * 2.2 + i) * .6 if s.sag < 1.3 and s.streak else 0)); px[round(x - m.x), round(y - z - m.y)] = (('s' if i % 4 < 2 else 'u') if s.level == 1 else ('W' if i % 5 < 2 else 'y' if i % 5 < 4 else 'n') if s.level == 2 else ('y' if i % 6 < 3 else 'b' if i % 6 < 5 else 'n'))
            if s.level == 3: px.update({(x, y + 1): 'n' for (x, y) in list(px) if (x, y + 1) not in px and x % 3})
            sc.put(Cell(ink(px), True), m.x, max(m.y, s.y) if s.y > m.y else m.y, shadow=False, z=-.4)
STRAP = {1: 'su', 2: 'Wb', 3: 'yn'}
def strap(me):                                        # the rope over his shoulder into his fist
    p = me.live()
    if not getattr(me, 'strapped', True) or p.near is None or me.side_ != 'right': return {}
    h = me.hand(0); px = {}; a, b = (-3 + round(4 * p.lean), -10 + round(p.sink)), (h[0] - 1, h[1] - 1); mid = ((a[0] + b[0]) / 2 + .5, min(a[1], b[1]) - .2)
    for i, (x, y) in enumerate(curve([a, mid, b], 6)): px[round(x), round(y)] = STRAP[me.level][i // 2 % 2]
    return ink(px)
HAUL = dict(near=(5, -7), lean=.14, sink=.6)
REST = P(**HAUL)
def actors(level, x, y, dir='right', w=176, h=100, night=False):
    c = Ground(w, h, night); me = Zombie(c, x, y, level, dir, rest=REST); me.over.append(strap); pl = Plough(me); me.pl = pl; c.fin = False; return c, me, pl
def limp(me, dx, dy=0, run=False, **k): yield from me.go(dx, dy, run=run, hold=dict(near=(5, -7), lean=.3 if not run else .6), **k); me.p = me.rest; me.calm = True
def swing(me, dir, n=11, dx=0, dy=0):                 # at the end of the row he heaves it round himself, on the near side
    pl = me.pl; pl.free = True; x0, y0 = me.x, me.y; r0 = math.hypot(pl.x - me.x, (pl.y - me.y) / D); a0 = math.degrees(math.atan2((pl.y - me.y) / D, pl.x - me.x)); a1 = 180 if dir == 'right' else 0; a0 = a0 % 360 if dir == 'right' else (a0 if a0 > -90 else a0 + 360); me.calm = False
    if dir == 'right' and a0 > 270: a0 -= 360
    for i in range(n):
        t = (i + 1) / n; k = t * t * (3 - 2 * t); a = math.radians(lerp(a0, a1, k)); r = lerp(r0, pl.R * .92, k); me.x, me.y = x0 + dx * k, y0 + dy * k; pl.x, pl.y = me.x + r * math.cos(a), me.y + r * math.sin(a) * D; pl.yaw = math.degrees(a) + 180; pl.streak = 2
        me.dir = dir if t > .5 else me.dir
        me.p = P(sink=1 + 2 * math.sin(k * math.pi), lean=-.25 * math.sin(k * math.pi) + .14, tilt=8, near=(6, -6 - 2 * math.sin(k * math.pi)), feet=((-4, 0), (4, 0))); me.c.dust(pl.x, pl.y, 4, -me.f) if i % 3 == 1 else None; yield
    pl.yaw = 0 if dir == 'right' else 180; pl.free = False; me.p = me.rest; me.calm = True
def arms(level):
    c, me, pl = actors(level, 100, 58)
    def go():
        yield from me.stand(24); yield from limp(me, 26); yield from me.stand(6); yield from swing(me, 'left', 12, 0, 4); yield from limp(me, -30, -4, run=True); yield from me.stand(8); me.dir = 'down'; me.calm = True; yield from me.stand(12); me.dir = 'left'; yield from me.stand(2)
        yield from swing(me, 'right', 12, 4); yield from me.stand(12)
    return c.film(go(), n=128)
# the moves all three sets share
TAUT = P(sink=2.4, lean=-.3, head=(-1, 0), tilt=-10, near=(7, -8), far=(8, -6), feet=((-4, 0), (5, 0)))
THROW = P(sink=3, lean=.9, head=(2, 2), tilt=24, near=(6, -5), far=(-3, -7), feet=((-9, 0), (6, 0)), sword=(0, 0, -8))
def rows_at(level, y): return (y,) if level < 3 else (y - 9, y, y + 9)
def taken(c, pl, rows, f, big=None):                  # the share under a foe: up it goes, turns over, and comes down in the furrow
    row = min(rows, key=lambda r: abs(r.y(f.x) - f.y)); way = pl.me.f
    if f.big:
        f.hit(.5 * way, stun=10); f.way = None; f.held_ = True; f.stuck = True; f.sinkto = 7; f.crooked = -11 * f.f; f.y = row.y(f.x) + row.h - 1; row.full.append(f); c.thud(f.x, f.y, 1); return
    f.hit(.9 * way, up=3.4, spin=-24 * way, stun=40); y0 = f.y
    def fall():
        for i in range(40):
            f.y = lerp(y0, row.y(f.x) + row.h - 1, min(1, i / 12)); yield
            if f.lift <= .3 and i > 6: break
        f.turn = f.spin = 0; f.fall_in(row); c.burst('dirt', f.x, f.y, 2, 6, 1.4, lift=1.6, shape='chip', rest=20, glow=False)
    c.go(fall())
def drag(c, pl, rows, x0, x1, y0, y1, done, reach_=9):       # one step of the share through the ground
    pl.x, pl.y = x1, y1
    for r in rows: r.cut(x1, y1 + (rows.index(r) - 1) * 9 if len(rows) == 3 else y1)
    f0 = 1 if x1 > x0 else -1; T = LV[pl.level]; n = abs(x1 - x0)
    if n > .6: c.burst('dirt', x1 - 4 * f0, y1 + 2, 1, 1 + round(n / 4), 1.3 + n / 8, 90, 120, lift=1.3 + n / 8, shape='chip', rest=18, glow=False); c.burst('turf', x1, y1 + 3, 1, 1 + round(n / 5), 1.6, 70, 120, lift=1.4, shape='leaf', rest=16, glow=False)
    if c.t % (2 if n > 3 else 5) == 0 and pl.level > 1: c.puff(x1 - 6 * f0, y1 + 2, 3, 4 if pl.level == 2 else 5, T['dust'], 18, vu=.25)
    for f in list(c.foes):
        if f in done or f.hidden or f.stuck: continue
        if min(x0, x1) - 7 <= f.x <= max(x0, x1) + 7 and abs(f.y - y1) <= (reach_ if pl.level < 3 else 17): done.append(f); taken(c, pl, rows, f)
def new_rows(c, level): return [Row(c, LV[level]['h'] if level < 3 else 2.2, 8 if level != 2 else 11) for _ in rows_at(level, 0)]
def yank(me, go=16, gap=15, side=0):                  # light: back into the rope, then all of him ahead; it leaps the whole rope and turns under who stands between
    c, pl = me.c, me.pl; keys.tap('light'); yield from me.play(Key(TAUT, 8, -2, 'out')); rows = new_rows(c, me.level); pl.rows = rows; done = []; x0, y0, y1 = pl.x, pl.y, me.y + side; end = me.x + (go - gap) * me.f
    def leap():
        pl.free = True; px = pl.x; n = 8; pl.yaw = 0 if me.f > 0 else 180; pl.sunk = 2; pl.pitch = -4
        for r in rows: r.cut(px, y0 + (rows.index(r) - 1) * 9 if len(rows) == 3 else y0)
        for i in range(n): k = EASE['both'](min(1, (i + 1) / n)); x = lerp(x0, end, k); pl.streak = 3; pl.lift = 3 * math.sin(k * math.pi); pl.live = 1; drag(c, pl, rows, px, x, y0, lerp(y0, y1, k), done); px = x; yield
        pl.lift = 0; c.thud(end, y1, .8 + .2 * me.level); c.jolt = max(c.jolt, 2 + me.level)
        for i in range(8): pl.live = 1 - i / 8; pl.sunk = 2 - i / 4; pl.pitch = -4 + i * 1.3; yield
        pl.sunk = 0; pl.pitch = 7; pl.free = False
    yield from me.play(Key(THROW.mix(TAUT, .3), 2, 3, 'into')); c.go(leap()); c.dust(me.x - 5 * me.f, me.y, 7, me.f); yield from me.play(Key(THROW, 4, go - 1, 'out', side=side)); yield from me.play(Key(THROW, 5)); yield from me.settle(8); return rows
def pull(me, far, gap=18, dy=0, speed=.95, until=None):      # light held: he leans on the rope and walks, and it comes, and nothing stops it
    c, pl = me.c, me.pl; keys.press('light'); yield from me.play(Key(TAUT, 5, -1, 'out')); rows = new_rows(c, me.level); pl.rows = rows; done = []; pl.free = True; d = abs(far); x0, y0, mx, my = pl.x, pl.y, me.x, me.y; end = me.x + far - gap * me.f; n = round(d / speed); pl.yaw = 0 if me.f > 0 else 180; pl.sunk = 2; pl.pitch = -4; px = x0; me.calm = False
    for r in rows: r.cut(px, y0 + (rows.index(r) - 1) * 9 if len(rows) == 3 else y0)
    for i in range(n):
        k = (i + 1) / n; w = i / 15 % 1; s_ = math.sin(w * math.tau); me.x = mx + far * k; me.y = my + dy * k; x = lerp(x0, end, k * (.9 + .1 * k)); pl.live = .8; pl.pitch = -4 + 1.6 * math.sin(i * .7)
        me.p = P(sink=2 + .8 * abs(s_), lean=.62 + .1 * s_, head=(1, 1), tilt=16 + 4 * s_, near=(6, -6), far=(4, -5), feet=((5 * math.cos(w * math.tau), -1.4 * max(0, -s_)), (-5 * math.cos(w * math.tau), -1.4 * max(0, s_))), sword=(0, 0, 3 * s_)); drag(c, pl, rows, px, x, y0, lerp(y0, my + dy, min(1, k * 1.4)), done); px = x
        if i % 7 == 0: c.dust(me.x - 5 * me.f, me.y, 4, me.f); c.jolt = max(c.jolt, 1)
        yield
    keys.let('light')
    def out_():
        for i in range(8): pl.live = .8 - i / 10; pl.sunk = 2 - i / 4; pl.pitch = -4 + i * 1.3; yield
        pl.sunk = 0; pl.pitch = 7; pl.free = False
    c.go(out_()); yield from me.settle(7); return rows
def heel(me, rows, every=2):                          # heavy: his heel on the sod behind him, and the row falls shut away from him
    c = me.c; keys.tap('heavy'); yield from me.play(Key(P(sink=0, lean=.34, tilt=12, near=(5, -8), far=(5, -7), feet=((2, -6), (1, 0))), 7), Key(P(sink=3, lean=-.2, tilt=-4, near=(6, -9), far=(6, -8), feet=((-9, 0), (3, 0))), 2, -2, 'line')); c.thud(me.x - 9 * me.f, me.y, 1.3)
    for r in rows: r.shut(me.x, every, 30)
    yield from me.play(Key(P(sink=3, lean=-.1, near=(6, -8), far=(6, -7), feet=((-9, 0), (3, 0))), 6)); yield from me.settle(9)
def clap(me, rows, stages, flash=False):              # heavy held: he hauls at the rope till every sod in the field stands on edge; let go, and all of it falls shut
    c, pl = me.c, me.pl; keys.press('heavy', stages); pl.free = True; me.calm = False; H = P(sink=3.4, lean=-.5, head=(-2, 0), tilt=-14, near=(8, -9), far=(9, -7), feet=((-3, 0), (6, 0)))
    for st in range(stages):
        for r in rows: r.raise_((60, 92, 112)[st] if stages > 2 else (70, 104)[st])
        for i in range(11):
            k = (st + (i + 1) / 11) / stages; me.p = TAUT.mix(H, k); me.tremble = st * .8; pl.pitch = 7 + 48 * k; pl.live = k
            for r in rows:
                for o in r.sods: o.shake = c.t if st else 0
                if i % 5 == 0 and r.cols: x = random.choice(list(r.cols)); c.burst('dirt', x, r.cols[x] - 2, 6, 1, .6, lift=.5, shape='chip', rest=14, glow=False); c.puff(x, r.cols[x], 2, 3.4, LV[me.level]['dust'], 13, vu=.4) if i == 0 and noise2(st, r.seed) > .5 else None
            yield
        keys.stage(st + 1)
    yield from wait(5); keys.let('heavy'); me.tremble = 0
    for r in rows:
        for o in r.sods: o.shake = 0
        r.shut(me.x, .5, 46, 2)
    yield from me.play(Key(P(sink=4, lean=1.0, head=(3, 3), tilt=30, near=(9, 0), far=(10, 0), feet=((-6, 0), (3, 0))), 3, 4, 'into')); pl.pitch = 0; c.thud(me.x + 8 * me.f, me.y, 1.6); c.jolt = 8
    for g in list(c.foes):                            # who stands before him gets both fists
        if not g.hidden and not g.stuck and 0 < (g.x - me.x) * me.f < 30 and abs(g.y - me.y) < 11: g.hit(2 * me.f, up=1, size=1.4); c.go(after(3, _once(lambda g=g: g.wreck(1.7, 12, me.f))))
    if flash: c.flash = 1; c.stop = 2
    def down():
        for i in range(8): pl.pitch = 7 - 7 * (1 - i / 8); pl.live = 1 - i / 8; yield
        pl.free = False
    c.go(down())
    for r in rows:
        for f in list(r.full):
            if f.big and not f.hidden: f.sinkto = 12; c.go(after(8, _once(lambda f=f: (f.wreck(1.9, 14), c.thud(f.x, f.y, 1.8)))))
    yield from me.play(Key(P(sink=4, lean=.9, head=(3, 3), tilt=28, near=(9, 0), far=(10, 0), feet=((-6, 0), (3, 0))), 12)); yield from me.settle(12)
def _once(fn): fn(); yield
def come(f, me, dx=0, dy=0, speed=.8): f.speed = speed; f.way = lambda: (me.x + dx, me.y + dy); return f
def home(me, x, y, dir='right'):                      # back to where the clip began, the plough round behind him
    if me.dir != dir: yield from swing(me, dir, 11, max(-14, min(14, x - me.x)), max(-12, min(12, y - me.y)))
    if math.dist((me.x, me.y), (x, y)) > 2: yield from limp(me, x - me.x, y - me.y, run=math.dist((me.x, me.y), (x, y)) > 16, turn=False)
    me.x, me.y = x, y; me.dir = dir
def strike(f, me, way):                               # a foe's blow in his back: he does not turn round for it
    for i in range(7): f.lean = -.12 * f.f * i / 6; yield
    f.lean = .3 * f.f; me.struck(way); yield; yield; yield; f.lean = 0
# a: turned under
def a(level):
    c, me, pl = actors(level, 76, 48 if level < 3 else 44); pl.R = 50; pl.x = 26; hx, hy = me.x, me.y; big = level == 2
    def one():
        A = come(Foe_(c, 38, 56), me, -26, 2, 1.0); B = Foe_(c, 100, -8); keys.say('they follow him. the plough lies behind them'); yield from me.stand(8); keys.stick(1); yield from limp(me, 6); keys.stick(); keys.say('light: he pulls. who is between goes under')
        come(B, me, -22, 2, 1.25); r1 = yield from yank(me); come(Foe_(c, 184, 82), me, 34, 3, 1.0); keys.stick(1); yield from limp(me, 26, run=True); keys.stick(); come(Foe_(c, 180, 70), me, 47, -3, 1.7); r2 = yield from yank(me, 14, 14)
        keys.say('light held: he walks, and cuts a long row'); yield from swing(me, 'left', 11, -8, 26); keys.stick(-1); r3 = yield from pull(me, -52, 22, speed=1.4); keys.stick(); keys.say('heavy: the last row falls shut over them'); yield from heel(me, r3, 1.5); yield from me.stand(2)
        keys.say('heavy held: every open row, all at once'); yield from clap(me, r1 + r2, 2); yield from home(me, hx, hy); yield from me.stand(6)
    def two():
        A = come(Foe_(c, 30, 56, True), me, -24, 2, .7); B = Foe_(c, 98, -8); keys.say('a big one follows him. he lets it'); yield from me.stand(8); keys.stick(1); yield from limp(me, 6); keys.stick(); keys.say('light: its feet go in. now it stands crooked')
        come(B, me, -22, 2, 1.25); r1 = yield from yank(me); come(Foe_(c, 184, 82), me, 36, 3, 1.0); keys.stick(1); yield from limp(me, 26, run=True); keys.stick(); r2 = yield from yank(me, 14, 14); c.go(vain(A, 3))
        keys.say('it can only strike where it stands'); yield from swing(me, 'left', 11, -8, 26); keys.stick(-1); r3 = yield from pull(me, -45, 22, speed=1.7); keys.stick(); keys.say('heavy: the last row falls shut'); yield from heel(me, r3, 1.3)
        keys.say('heavy held: all rows close, and it goes under'); yield from clap(me, r1 + r2, 2); yield from home(me, hx, hy); yield from me.stand(6)
    def three():
        A, B = come(Foe_(c, 40, 34), me, -26, -8, .9), come(Foe_(c, 24, 58), me, -34, 9, 1.1); G = come(Foe_(c, 172, 46, True), me, 23, 1, 1.25); keys.say('three shares, three rows. all of them follow'); yield from me.stand(9); r1 = yield from yank(me); keys.say('a big one before him: he goes past it'); yield from me.stand(2)
        c.go(strike(G, me, -1)); yield from me.stand(9); keys.stick(1); G.way = None; G.y = me.y - 6; C = come(Foe_(c, -8, 70), me, 42, 0, 1.6); yield from me.dash(46); keys.stick(); keys.say('now it is between, and he pulls'); r2 = yield from yank(me, 8, 12); c.go(vain(G, 4)); E, F = Foe_(c, 182, 88), Foe_(c, 184, 64); come(E, me, 32, 6, 1.4); come(F, me, 47, -3, 1.8); C.way = lambda: (me.x - 22, me.y + 1)
        yield from swing(me, 'left', 10, -6, 30); c.go(strike(C, me, 1)) if abs(C.x - me.x) < 40 else None; keys.stick(-1); r3 = yield from pull(me, -44, 20, speed=1.5); keys.stick(); keys.say('heavy held: he hauls, and the field stands up')
        yield from clap(me, r1 + r2 + r3, 3, True); yield from home(me, hx, hy); yield from me.stand(5)
    return c.film((one, two, three)[level - 1](), n=240)
def vain(f, n):                                       # held by its feet it strikes and does not reach
    yield from wait(10)
    for _ in range(n):
        for i in range(9): f.lean = .16 * f.f * i / 8 * -1; yield
        for i in range(3): f.lean = .34 * f.f; yield
        for i in range(8): f.lean *= .7; yield
        yield from wait(8)
def shove(me, f): yield from wait(3); f.hit(-2.6 if f.x < me.x else 2.6, up=2, stun=30) if not f.hidden and not f.stuck else None
# b: sown. scrap that falls in a furrow comes up as iron: claws, a hand, a knee, a hip high. they close on who walks through
HIGH = {1: (8, 15), 2: (7, 13, 19), 3: (7, 13, 18)}
STEEL = {1: ('ybn', 'W'), 2: ('bnn', 'r'), 3: ('ykk', 'W')}
class Claw:
    def __init__(s, crop, x, y, d, seed): s.crop, s.x, s.y, s.d, s.seed, s.h, s.bite, s.to, s.born = crop, x, y, d, seed, 0, 0, 0, crop.c.t
    def px(s, t):
        l = s.crop.level; h = s.h; T, tip = STEEL[l]; b = s.bite; sway = .7 * math.sin(t * .09 + s.seed) * (1 - b); d = s.d; q = curve([(0, 1), (-d * (1.5 - 3 * b), -h * .45), (d * (1 + sway + b * 5), -h * (.95 - .3 * b)), (d * (h * .3 + 2 + sway + b * 6), -h * (.8 - .5 * b))]); N = len(q); px = {}
        for i in range(N - 1): line(px, q[i], q[i + 1], lerp(1.8 + h * .12, .7, i / N), T if i > N * .22 or l == 3 else 'ouw')
        if h > 9: r = N * 2 // 5; x, y = q[r]; px[round(x - d * 2), round(y - 1)] = T[0]; px[round(x - d * 3), round(y - 2)] = tip       # a barb
        for x, y in q[-(3 if h > 9 else 2):]: px[round(x), round(y)] = 'W'
        if l == 3 and h > 12 and (t + s.seed * 5) % 40 < 6: x, y = q[int(N * ((t + s.seed * 5) % 40) / 6 * .9)]; px[round(x), round(y)] = 'y'
        return ink(px)
class Crop:
    def __init__(s, c, level): s.c, s.level, s.stage, s.claws, s.t = c, level, 0, [], 0; c.each.append(s.draw)
    def sow(s, x, y, gap=10):
        gap = (gap, gap, gap + 1, gap + 7)[s.level]
        if all(abs(q.x - x) >= gap or abs(q.y - y) > 4 for q in s.claws): n = len(s.claws); s.claws.append(Claw(s, x, y + (1.5 if n % 2 else -1), 1 if n % 2 else -1, n * 3 % 11))
    def grow(s, n=1): s.stage = min(len(HIGH[s.level]), s.stage + n); [s.c.burst('dirt', q.x, q.y, 1, 3, 1, lift=1.6, shape='chip', rest=14, glow=False) for q in s.claws]
    def snap(s):                                      # they all bend in at once and stand up again
        s.c.go(s._snap())
    def _snap(s):
        for i in range(3): [setattr(q, 'bite', (i + 1) / 3) for q in s.claws]; yield
        s.c.jolt = max(s.c.jolt, 5); hurt = [f for f in s.c.foes if not f.hidden and any(abs(q.x - f.x) < 13 and abs(q.y - f.y) < 11 for q in s.claws)]
        for q in s.claws: s.c.burst('spark', q.x + q.d * 5, q.y, s.h() * .7, 2, 1.8, lift=.8, life=10)
        for f in hurt:
            f.hit(0, stun=16, size=1.5); s.c.go(after(5, _once(lambda f=f: (f.wreck(1.2, 12), s.c.burst('steel', f.x, f.y, 6, 5, .9, lift=2, shape='shard', rest=20, streak=0))))) if not f.big else setattr(f, 'hurt_', getattr(f, 'hurt_', 0) + 1)
        yield from wait(6)
        for i in range(12): [setattr(q, 'bite', 1 - ease((i + 1) / 12)) for q in s.claws]; yield
    def h(s): return HIGH[s.level][s.stage - 1] if s.stage else 0
    def draw(s, sc, t):
        for q in s.claws:
            want = s.h(); q.h += max(-1.5, min(1.6, (want - q.h) * .3)) if t - q.born > 4 else 0
            if q.h < 1: continue
            sc.flat(Cell({(x, y): 'k' if abs(x) < 2 and y == 0 else 'w' for x in range(-3, 4) for y in range(-1, 2) if abs(x) + abs(y) * 2 < 4}), q.x, q.y); sc.flat(Cell({(x, 1): 'g' for x in range(1, 3 + round(q.h * .4))}), q.x, q.y); sc.put(Cell(q.px(t), True), q.x, q.y, shadow=False)
        for f in s.c.foes:                            # who walks through is held by the legs
            if s.stage and not f.hidden and not f.stuck and (any(abs(q.x - f.x) < 8 and abs(q.y - f.y) < 7 for q in s.claws) if not f.big else sum(abs(q.x - f.x) < 17 and abs(q.y - f.y) < 12 for q in s.claws) > 2): f.stuck = True; f.hit(0, stun=8, size=.6); f.way = None; s.c.go(wriggle(f))
def wriggle(f):
    while not f.hidden and f.stuck: f.lean = .1 * math.sin(f.c.t * .8) if f.c.t // 12 % 3 == 0 else 0; yield
def over(me, crop, first=False, n=1):                 # light: both fists on the rope, the whole plough goes over his head and comes down before him
    c, pl = me.c, me.pl; keys.tap('light'); pl.free = True; pl.grip = 'hands'; me.strapped = False; f = me.f; a0 = math.atan2(pl.lift + 1, -(pl.x - me.x) * f); r0 = math.hypot(pl.x - me.x, pl.lift); y0 = pl.y; pl.streak = 2
    def at(a, r, k): pl.x = me.x - f * math.cos(a) * r; pl.lift = max(0, math.sin(a) * r); pl.y = lerp(y0, me.y + 1, k); p = 90 - math.degrees(a); pl.yaw = 0 if f > 0 else 180; pl.pitch = -math.degrees(a); pl.roll = 180 * ease((math.degrees(a) - 20) / 120); 
    if not first: a0 = math.pi
    H = P(sink=2.6, lean=-.42, head=(-2, 0), tilt=-12, near=(-6, -15), far=(-3, -16), feet=((-4, 0), (4, 0)), sword=(0, 0, 14)); top = math.radians(60 if first else 72); me.calm = False; p0 = me.p
    for i in range(8): k = ease((i + 1) / 8); me.p = p0.mix(H, k); at(lerp(a0, top, k), lerp(r0, 17, k), k); pl.streak = 2; yield
    yield
    crescent(c, me.x + 3 * f, me.y + 1, 7, 26, (4, 5.5, 8)[me.level - 1], 70, 180, f, LV[me.level]['smear'])
    for i in range(4): k = ((i + 1) / 4) ** 1.6; me.p = H.mix(P(sink=4, lean=.8, head=(2, 3), tilt=26, near=(9, -3), far=(10, -2), feet=((-7, 0), (4, 0))), k); at(lerp(top, math.pi, k), lerp(17, 30, k), 1); pl.streak = 0; me.x += 1.2 * f; yield
    pl.lift = 0; pl.yaw = 180 if f > 0 else 0; pl.pitch = 4; pl.roll = 0; pl.sunk = 3; X = pl.x; c.thud(X, me.y + 1, 1 + .25 * me.level); hit = [q for q in c.foes if not q.hidden and abs(q.x - X) < 15 and abs(q.y - me.y) < 11 + 4 * (me.level == 3)]
    for r in crop.rows: r.cut(X - 14 * f, me.y + 2 + r.o) if not r.cols else None; r.cut(X + 13 * f, me.y + 2 + r.o)
    for q in hit:
        q.hit(.5 * f, up=0, stun=20, size=1.4); q.hp -= 1
        if q.hp <= 0: q.wreck(1.0, 12)
        for i in range(4): c.pieces.append(Piece(ink({(0, 0): 'W', (1, 0): 'y', (0, 1): 'b'}), q.x + random.uniform(-6, 6), me.y + 2 + random.uniform(-1, 3), 14, random.uniform(-.8, .8), 0, random.uniform(1.5, 3), spin=.3, rest=6))
    if hit:
        def up():
            yield from wait(6)
            for r in crop.rows:
                for i in range(3): crop.sow(X + (i - 1) * 11 * f, me.y + 3 + r.o)
            crop.grow(min(2, len(hit)))
        c.go(up())
    yield from me.play(Key(me.p, 5)); pl.sunk = 0; yield from me.play(Key(P(sink=1.4, lean=.2, near=(8, -6), far=(9, -5), feet=((-4, 0), (4, 0))), 5, how='both')); return hit
def crescent(c, x, y, up, r, w, a0, a1, f, tones, n=4, ex=1.15):       # the way of a heavy thing over his head: a thin sickle, wide where it is now, torn where it was
    t0 = c.t; seed = random.randrange(99)
    def d(sc, t):
        k = t - t0 + 1; px = {}
        if k > n + 4: return
        head = lerp(a0, a1, min(1, (k / n) ** 1.6)); tail = lerp(a0, a1, max(0, (k - 3) / 5) ** 1.2)
        for i in range(int((head - tail) * 1.2) + 1):
            a = tail + i / 1.2; j = (a - tail) / max(1, head - tail); h = w * j ** .8 * min(1, (head - tail) / 46) * (1 if k <= n else 1 - (k - n) / 5)
            for m in range(int(h * 2) + 1):
                q = r + 3 - m / 2 * (1.0); u = m / 2 / max(.5, h); X, Y = round(-math.cos(math.radians(a)) * q * ex * f), round(-math.sin(math.radians(a)) * q)
                if j < .45 and soft(int(a / 5), m // 2, seed) > j * 2.1 + .05: continue
                px[X, Y] = tones[0] if u < .35 and j > .35 else tones[1] if u < .75 else tones[2]
        sc.put(Cell(ink(px), True), x, y, lift=up, shadow=False, z=3)
    c.each.append(d)
def let_down(me): me.strapped = True; me.pl.grip = None; me.pl.free = False; me.p = me.rest; me.calm = True
def sown_pull(me, crop, far, **k):                    # light held: the row gets long, and what grows here grows all along it
    c, pl = me.c, me.pl; let_down(me); g = pull(me, far, **k); n = 0; x0 = pl.x
    while True:
        try: next(g)
        except StopIteration as e: return e.value
        for r in pl.rows: r.with_ = True
        n += 1
        if n > 8 and n % 3 == 0:
            for r in pl.rows: crop.sow(pl.x - 12 * me.f, r.y(pl.x) + 1, 11)
        yield
def stamp(me, crop):                                  # heavy: his foot comes down, and the row bites
    c = me.c; keys.tap('heavy'); yield from me.play(Key(P(sink=0, lean=-.16, tilt=-8, near=(5, -9), far=(5, -8), feet=((1, -7), (0, 0))), 8), Key(P(sink=4, lean=.25, head=(0, 2), tilt=16, near=(3, -4), far=(6, -4), feet=((5, 0), (-3, 0))), 2, 2, 'line')); c.thud(me.x + 5 * me.f, me.y, 1.5); crop.snap(); yield from me.play(Key(me.p, 7)); yield from me.settle(9)
def reap(me, crop, stages, x0, flash=False):          # heavy held: the plough slides back through the row, as far as he holds; let go, and it comes home with the whole crop before it
    c, pl = me.c, me.pl; keys.press('heavy', stages); pl.free = True; me.calm = False; H = P(sink=3.4, lean=-.5, head=(-2, 0), tilt=-14, near=(8, -9), far=(9, -7), feet=((-3, 0), (6, 0))); xa = pl.x; f = me.f; pl.pitch = 0; x0 = max([x0] + [q.x + 9 for q in c.foes if q.stuck and not q.hidden]) if f < 0 else x0
    for st in range(stages):
        for i in range(12): k = (st + ease((i + 1) / 12)) / stages; pl.x = lerp(xa, x0, k); me.p = TAUT.mix(H, k); me.tremble = st * .7; pl.live = k; c.dust(pl.x, pl.y, 4, f) if i % 4 == 0 else None; yield
        keys.stage(st + 1)
    yield from wait(4); keys.let('heavy'); me.tremble = 0; X0 = pl.x; end = me.x - 16 * f; pl.sunk = 2; cut = []
    def tear():
        for i in range(8):
            a = pl.x; pl.x = lerp(X0, end, EASE['both']((i + 1) / 8)); pl.streak = 4; pl.lift = 2; c.burst('dirt', pl.x, pl.y + 2, 1, 4, 2, 90, 140, lift=2.4, shape='chip', rest=20, glow=False)
            for q in list(crop.claws):
                if min(a, pl.x) - 6 <= q.x <= max(a, pl.x) + 6: crop.claws.remove(q); c.go(fly(c, q, f, len(cut), me)); cut.append(q)
            for g in list(c.foes):
                if not g.hidden and min(a, pl.x) - 8 <= g.x <= max(a, pl.x) + 8 and abs(g.y - me.y) < 13: g.hit(1.5 * f, stun=20, size=2); c.go(after(6, _once(lambda g=g: g.wreck(1.7, 14, f)))); g.stuck = False
            yield
        pl.lift = 0; pl.sunk = 0; c.thud(pl.x, pl.y, 1.6); c.jolt = 8; crop.stage = 0
        for i in range(8): pl.live = 1 - i / 8; yield
        pl.pitch = 7; pl.free = False
    if flash: c.flash = 1
    c.go(tear()); yield from me.play(Key(THROW, 4, 9, 'into'), Key(P(sink=4, lean=.95, head=(3, 3), tilt=28, near=(9, 0), far=(10, 0), feet=((-6, 0), (3, 0))), 4), Key(P(sink=4, lean=.9, head=(3, 3), tilt=28, near=(9, 0), far=(10, 0), feet=((-6, 0), (3, 0))), 12)); yield from me.settle(12)
def fly(c, q, f, n, me):                              # one claw on its way: over his bent back, turning, into what stands there or into the grass
    x, y, up = q.x, q.y, 6; vx = (4.6 + n % 4 * .7) * f; vy = (n % 5 - 2) * .42; vu = 2.3 + n % 3 * .35; a = 0; px0 = {(x_, y_ + round(q.h / 2)): v for (x_, y_), v in q.px(c.t).items()}; T = STEEL[q.crop.level][0]; end = None; way = []; stuck = None
    def d(sc, t):
        nonlocal end
        if end is None or t - end < 34 and (t - end < 24 or t % 4 < 2):
            g = turned(px0, (0, 0), a); sc.put(Cell(g, True), stuck.x + off[0] if stuck else x, (stuck.y + 1 if stuck else y), lift=off[1] + stuck.lift if stuck else up, shadow=False, z=3)
            if end is None and len(way) > 1: sc.put(Cell({(round(i * -f * 1.0) - 6 * f, j): ('W', T[0], T[1])[min(2, i // 5)] for i in range(12) for j in (0, -1) if j == 0 and i % 7 != 5 or i < 5}, True), x, y, lift=up, shadow=False, z=2)
    c.each.append(d); off = (0, 0)
    for i in range(40):
        x += vx; y += vy; up += vu; vu -= .36; a += 31 * f; way.append(x)
        for g in c.foes:
            if not g.hidden and abs(g.x - x) < 10 and abs(g.y - y) < 12 and up < 26:
                g.hit(1.6 * f, up=1.5, stun=20); g.cut_ = getattr(g, 'cut_', 0) + 1; stuck = g; off = (x - g.x, max(5, up - g.lift)); end = c.t
                if g.cut_ >= (5 if g.big else 1): c.go(after(4, _once(lambda g=g: g.wreck(1.8, 14, f))))
                break
        if stuck: break
        if up <= 2: up = 3; a = 200 * f; end = c.t; c.burst('dirt', x, y, 1, 4, 1.2, lift=1.4, shape='chip', rest=20, glow=False); break
        yield
    if end is None: end = c.t
    yield
def sown(c, level):
    crop = Crop(c, level); crop.rows = [Row(c, 2.4 if level < 3 else 1.8, sods=False) for _ in rows_at(level, 0)]; c.crop = crop
    for i, r in enumerate(crop.rows): r.o = (i - 1) * 9 if level == 3 else 0
    return crop
def b(level):
    X, Y = 92, 64 if level < 3 else 58; c, me, pl = actors(level, X, Y); crop = sown(c, level); big = level > 1
    def go():
        A = Foe_(c, 150 if level < 3 else 138, Y); A.hp = (2, 3, 2)[level - 1]; come(A, me, 29, 0, 1.0)
        if level == 3: Z = come(Foe_(c, 150, Y - 12), me, 27, -9, 1.0); Z.hp = 1; W = come(Foe_(c, 30, Y + 4), me, -17, 2, 1.0)
        keys.say('what breaks in a furrow is seed' if level < 3 else 'three furrows: who he strikes is sown in all'); yield from me.stand(12); keys.say('light: scrap falls in, and iron comes up' if level < 3 else 'light: two struck, and it grows by two'); yield from over(me, crop, True); A.stuck = True
        if level == 3: c.go(strike(W, me, 1)); c.go(after(12, _once(lambda: setattr(W, 'way', lambda: (8, 22) if c.t < 150 else (me.x - 28, me.y - 12)))))
        if level != 1: yield from over(me, crop)
        B = come(Foe_(c, 186, Y + 2, big), me, 16 if not big else 50, 1, 1.1 if not big else .9); keys.say('each blow and it stands higher') if level < 3 else None; yield from over(me, crop); C = come(Foe_(c, 192, Y - 8), me, 34 if not big else 66, -4, 1.3)
        me.dir = 'left'; let_down(me); keys.stick(-1); keys.say('light held: a long row, and they walk into it'); r = yield from sown_pull(me, crop, -40, gap=17, speed=1.2); keys.stick()
        for q in r + crop.rows: q.life = 104
        yield from me.stand(3 if level == 1 else 1); keys.say('heavy: he stamps, and the row bites' if not big else 'heavy: the big one is held, and bitten'); D, E = come(Foe_(c, -14, Y - 4), me, -34, -2, .9), come(Foe_(c, -30, Y + 8), me, -26, 5, 1.0); yield from stamp(me, crop); keys.say('heavy held: back to the end, then it all flies')
        yield from reap(me, crop, 2 if level < 3 else 3, 124, level == 3); keys.stick(1); yield from home(me, X, Y); keys.stick(); yield from me.stand(4)
    return c.film(go(), n=240)
# c: in the yoke. he stands at the handles, one of them is before it
YOKE = {1: 'sou', 2: 'Wbw', 3: 'ykn'}
def yoke_px(level, big=0, k=1.0):                     # a bowed collar with two pegs, seen from before; k how far it is closed round the neck
    w = 6.4 + 2.4 * big + .8 * level; T = YOKE[level]; px = {}; q = curve([(-w, 2), (-w * .55, -2), (0, -3.4), (w * .55, -2), (w, 2)])
    for a, b in zip(q, q[1:]): line(px, a, b, 2.2 + .3 * level, T)
    for d in (-1, 1): line(px, (d * w * .52, 0), (d * w * .42, 3 + 2 * k), 1.4, T[:2]); px[round(d * w), 3] = 'W' if level > 1 else 'u'
    if level == 2: px[0, -4] = px[0, -3] = 'r'
    if level == 3:
        for d in (-1, 1): line(px, (d * w, 1), (d * (w + 3), -6), 1.4, 'yn')
    return ink(px)
class Team:
    """a way through places; its ox at s, the share at s - near, he at s - far. pull 0..1: how taut the traces are (the count: they go from slack to straight to hot)"""
    def __init__(s, me, oxen): s.me, s.pl, s.c, s.oxen = me, me.pl, me.c, oxen; s.pts = None; s.s = 0; s.near, s.far = (43, 56) if me.level == 1 else (46, 61) if me.level == 2 else (50, 64); s.taut = 0; s.hot = 0; s.row = None; s.rows = []; s.pl.team = s
    def way(s, *pts):                                 # on from where the ox is
        old = s.pts and [s.at(s.s - s.far + i * 2) for i in range(int(s.far / 2) + 1)] or [(s.me.x, s.me.y), (s.oxen[0].x, s.me.y)]; q = [(x, y / D) for x, y in [*old, *pts]]; f = [q[0]]
        for a, b in zip(q, q[1:]):
            n = max(1, int(math.dist(a, b))); f += [(lerp(a[0], b[0], (i + 1) / n), lerp(a[1], b[1], (i + 1) / n)) for i in range(n)]
        s.pts = f; s.len = [0]
        for a, b in zip(f, f[1:]): s.len.append(s.len[-1] + math.dist(a, b))
        s.s = min(s.far, s.len[-1])
    def at(s, d):
        import bisect
        i = max(1, min(len(s.pts) - 1, bisect.bisect_left(s.len, d))); k = max(0, min(1, (d - s.len[i - 1]) / ((s.len[i] - s.len[i - 1]) or 1))); a, b = s.pts[i - 1], s.pts[i]; return lerp(a[0], b[0], k), lerp(a[1], b[1], k) * D
    def place(s, cut=True, ox=0):
        o, p, m = s.at(s.s), s.at(s.s - s.near), s.at(s.s - s.far); f = 1 if o[0] >= p[0] else -1
        for i, q in enumerate(s.oxen): q.x, q.y = o[0] + ox * f, o[1] + (i - (len(s.oxen) - 1) / 2) * 15; q.dir = 'right' if s.at(s.s + 2)[0] >= s.at(s.s - 6)[0] else 'left'; q.steps += 2
        px = s.pl.x; s.pl.x, s.pl.y = p; h = s.at(s.s - s.near + 20); s.pl.yaw = math.degrees(math.atan2((h[1] - p[1]) / D, h[0] - p[0])); s.me.x, s.me.y = m; dx, dy = p[0] - m[0], (p[1] - m[1])
        s.me.dir = ('right' if dx > 0 else 'left') if abs(dx) > 3 else ('down' if dy > 0 else 'up')
        if cut and abs(p[0] - px) > .2:
            w = 1 if p[0] > px else -1
            if abs(math.cos(math.radians(s.pl.yaw))) > .8:
                if not s.rows or s.rows[0].way != w: s.rows = new_rows(s.c, s.me.level); [setattr(r, 'way', w) for r in s.rows]; [setattr(r, 'life', 70) for r in s.rows]
                for i, r in enumerate(s.rows): r.cut(p[0], p[1] + ((i - 1) * 9 if len(s.rows) == 3 else 0)); r.life = 70
            s.c.burst('dirt', p[0], p[1] + 1, 1, 2, 1.6, 90, 200, lift=1.6, shape='chip', rest=14, glow=False)
    def ram(s, done, hard=1.0):                       # who stands before the ox gets its head
        for q in s.oxen:
            f = 1 if q.dir == 'right' else -1
            for g in list(s.c.foes):
                if g in s.oxen or g in done or g.hidden or abs(g.x - q.x - 6 * f) > 15 or abs(g.y - q.y) > 12: continue
                done.append(g); g.hit(3.4 * f * hard, (g.y - q.y) * .06, up=3.2, spin=22 * f, stun=40, size=1.4); g.hp -= 1; s.c.stop = max(s.c.stop, 1)
                if g.hp <= 0: s.c.go(after(9, _once(lambda g=g: g.wreck(1.6, 12, f))))
    def traces(s, sc, t):
        h = s.pl.hitch(); l = s.me.level
        for i, q in enumerate(s.oxen):
            if q.hidden: continue
            for d in (-1, 1):
                a = (q.x - 2 * (1 if q.dir == 'right' else -1), q.y + d * 3, 8 + q.lift); n = max(2, int(math.dist(a, h) * 1.3)); px = {}
                for j in range(n + 1):
                    k = j / n; x, y, z = (lerp(u, v, k) for u, v in zip(h, a)); z = max(0, z - (1 - s.taut) * 7 * 4 * k * (1 - k) * .5 + (math.sin(t * 2.4 + j) * .8 if s.taut > .8 else 0)); c = ('s' if j % 4 < 2 else 'u') if l == 1 else ('W' if j % 5 < 2 else 'y' if j % 5 < 4 else 'n') if l == 2 else ('y' if j % 6 < 3 else 'b')
                    if s.hot and (j + t) % 7 < s.hot * 2: c = 'W' if j % 2 else 's' if l < 3 else 'y'
                    px[round(x - q.x), round(y - z - q.y)] = c
                sc.put(Cell(ink(px), True), q.x, q.y, shadow=False, z=-.5 if d < 0 else 1.2)
def yoked(level):                                     # on the ox, as an over of the foe
    def g(f): n = -9 if not f.big else -17; return {(x + (6 if f.f > 0 else -6) * (not f.big), y + n): c for (x, y), c in yoke_px(level, f.big).items()}
    return g
HOLDS = P(sink=1.4, lean=.18, near=(9, -9), far=(10, -8), feet=((-4, 0), (4, 0)))
def cast(me, oxen):                                   # light: the yoke goes over its neck; it bolts, and the plough comes round before him
    c, pl, l = me.c, me.pl, me.level; keys.tap('light'); f = me.f; got = {'k': 0}; me.off = lambda at, a, m: {(x + at[0], y + at[1] - 3): v for (x, y), v in yoke_px(l).items()} if not got['k'] else {}
    yield from me.play(Key(P(sink=2, lean=-.3, tilt=-8, near=(-4, -10), far=(-7, -14), feet=((-4, 0), (3, 0))), 8)); yield from me.play(Key(P(sink=2, lean=.5, tilt=14, near=(8, -8), far=(10, -11), feet=((-5, 0), (6, 0))), 3, 3, 'into')); got['k'] = 1; ox = oxen[0]; x0, y0 = me.x + 10 * f, me.y; n = 7; t0 = c.t; mx = sum(o.x for o in oxen) / len(oxen); my = sum(o.y for o in oxen) / len(oxen)
    def d(sc, t):
        k = (t - t0) / n
        if k > 1: return
        px = turned(yoke_px(l, 0, 0), (0, 0), 0 if abs(k - .5) > .4 else -18 * f); x, y, u = lerp(x0, mx, k), lerp(y0, my, k), 13 + 13 * math.sin(k * math.pi); sc.put(Cell(px, True), x, y, lift=u, shadow=True, z=6); q = {}
        for i in range(24): j = i / 24 * k; q[round(lerp(x0, mx, j) - x), round(lerp(y0, my, j) - y - 9 - 13 * math.sin(j * math.pi))] = YOKE[l][0] if i % 3 else YOKE[l][1]
        sc.put(Cell(ink(q), True), x, y, shadow=False, z=5)
    c.each.append(d); yield from wait(n)
    for o in oxen: o.over.append(yoked(l)); o.way = None; o.held_ = True; o.stunned = 0; o.grip = me; c.burst('steel', o.x, o.y, 12, 4, 1.4, lift=1.4, shape='flake', rest=10, life=14)
    pl.free = True; me.off = None; me.strapped = False; a0 = math.atan2((pl.y - me.y) / D, pl.x - me.x); a1 = 0 if f > 0 else math.pi; a0 += math.tau if f > 0 and a0 < 0 else 0; r0 = math.dist((pl.x, pl.y), (me.x, me.y)); team = Team(me, oxen); xs = [o.x for o in oxen]; X = me.x + team.far * f; Y0 = [o.y for o in oxen]
    for i in range(10):                               # the plough is torn round him on the near side
        k = ease((i + 1) / 10); a = lerp(a0, a1 if f > 0 else a1 + (0 if a0 > 0 else 0), k); a = lerp(a0 if a0 > 0 else a0 + math.tau, 0, k) if f > 0 else lerp(a0 if a0 > -.5 else a0, math.pi, k); r = lerp(r0, team.far - team.near, k); pl.x, pl.y = me.x + math.cos(a) * r, me.y + math.sin(a) * r * D; pl.yaw = math.degrees(a) + 180 - 180 * ease(k); pl.yaw = (0 if f > 0 else 180) + (1 - k) * (90 if f > 0 else -90); pl.streak = 2; team.taut = k * .5
        for o, x, y in zip(oxen, xs, Y0): o.x = lerp(x, X, k); o.y = lerp(y, me.y + (oxen.index(o) - (len(oxen) - 1) / 2) * 15, k); o.dir = me.dir if k > .5 else o.dir; o.steps += 2; o.lean = -.15 * o.f * math.sin(k * 6)
        me.p = me.p.mix(HOLDS, k); yield
    for o in oxen: o.lean = 0
    c.thud(pl.x, pl.y, .8); me.calm = False; me.p = HOLDS; me.team = team; team.way((X + 2 * f, me.y)); team.s = team.far; return team
def ride(me, team, d, n, how='out', cut=True, done=None, power=1.0):       # the ox runs d px of its way in n frames, all of it behind it
    s0 = team.s; done = [] if done is None else done; me.pl.sunk = 2; me.pl.pitch = -3; team.taut = 1
    for i in range(n):
        a = team.s; team.s = s0 + d * EASE[how]((i + 1) / n); v = team.s - a; team.place(cut, 0); team.ram(done, power); w = team.s / 12 * math.tau; s_ = math.sin(w); me.pl.streak = 2 if v > 3 else 0; me.pl.pitch = -3 + 2 * math.sin(team.s * .4)
        side = me.side_ == 'right'; me.p = P(sink=2 + abs(s_), lean=(-.34 if v > 2.5 else -.16) if side else 0, tilt=-8 if side else 0, near=(9, -9 + s_) if side else (-4, -6), far=(10, -8 - s_) if side else (4, -6), feet=((5 * s_ + 2, -1.5 * max(0, math.cos(w))), (-5 * s_ + 2, -1.5 * max(0, -math.cos(w)))) if side else ((-2, -2 * max(0, s_)), (2, -2 * max(0, -s_))))
        for o in team.oxen: o.lift = abs(math.sin(w)) * min(3, v * .7); o.lean = .12 * o.f * min(1, v / 3)
        if i % 3 == 0: c = me.c; c.dust(team.oxen[0].x - 8 * team.oxen[0].f, team.oxen[0].y, 5, team.oxen[0].f); c.dust(me.x, me.y, 4, me.f)
        yield
    for o in team.oxen: o.lift = 0; o.lean = 0
    me.pl.sunk = 0
def jerk(me, team, d, n=11):                          # light, yoked: the reins crack on its back and it bolts
    keys.tap('light'); team.hot += 1; f = me.f; yield from me.play(Key(P(sink=0, lean=-.1, near=(8, -14), far=(9, -14), feet=((-4, 0), (4, 0))), 4), Key(P(sink=3, lean=.3, tilt=10, near=(10, -5), far=(11, -5), feet=((-4, 0), (4, 0))), 2, how='line'))
    for o in team.oxen: o.flash = 2; me.c.burst('spark', o.x - 6 * f, o.y, 14, 4, 1.4, lift=1, life=10)
    end = team.at(team.s); team.way((end[0] + (d + 6) * f, end[1])); team.s = team.far; yield from ride(me, team, d, n)
def steer(me, team, pts, n, power=1.0):               # light held
    keys.press('light'); team.way(*pts); yield from ride(me, team, team.len[-1] - team.s, n, 'both', power=power); keys.let('light')
def sink(me, team, targets=(), far=30):               # heavy: his weight on the handles; the share bites, the plough stands, and it goes on without its neck
    c, pl = me.c, me.pl; keys.tap('heavy'); f = me.f; yield from me.play(Key(P(sink=0, lean=.1, near=(8, -13), far=(9, -13), feet=((-4, 0), (4, 0))), 4)); d0 = P(sink=4, lean=.7, head=(2, 2), tilt=20, near=(10, -3), far=(11, -3), feet=((-6, 0), (3, 0))); pl.sunk = 5; pl.pitch = -14; c.thud(pl.x + 6 * f, pl.y, 1.6); c.puff(pl.x + 6 * f, pl.y, 3, 8, 'ouwn', 20); team.taut = 1; yield from me.play(Key(d0, 2, how='line'))
    oxen = team.oxen; pl.team = None; pl.tied = False
    for o in oxen: c.go(neck(c, o, f, far + 10 * team.hot, targets))
    yield from me.play(Key(d0, 14)); pl.tied = True; unhook(me); yield from me.settle(9)
def neck(c, o, f, far, targets):                      # over its own front: heels up, turned right over, down on its back
    o.grip = o; x0 = o.x; n = 13; way = min(far, 60)
    for i in range(n):
        k = (i + 1) / n; o.x = x0 + way * f * k; o.lift = 17 * math.sin(k * math.pi) if not o.big else 6 * math.sin(k * math.pi); o.turn = (205 if not o.big else 96) * ease(k) * f; o.lean = 0
        for g in list(c.foes):
            if g is not o and not g.hidden and g.over == [] and abs(g.x - o.x) < 14 and abs(g.y - o.y) < 13: g.hit(2.6 * f, up=2, stun=30, size=1.4); g.hp -= 5; c.go(after(5, _once(lambda g=g: g.wreck(1.7, 12, f) if g.hp <= 5 else None)))
        yield
    o.lift = 0; c.thud(o.x, o.y, 1.6); c.jolt = 7; o.over.clear(); yield
    if o.big:                                         # it only lies there, and gets up again, slowly
        o.flash = 3; yield from wait(12)
        for i in range(8): o.turn = 96 * f * (1 - ease((i + 1) / 8)); yield
        o.turn = 0; o.grip = None; return
    o.turn = 0; o.wreck(1.6, 14, .6 * f)
    c.pieces.append(Piece(yoke_px(c.me.level), o.x, o.y + 2, 9, 1.0 * f, .1, 2, spin=.12, rest=26))
def unhook(me): pl = me.pl; pl.team = None; pl.free = True; pl.sunk = 0; me.strapped = True
def loose(me, team, stages, far, flash=False):        # heavy held: the share stays down and they pull with all they have; let go, and they go like a stone out of a sling
    c, pl = me.c, me.pl; keys.press('heavy', stages); f = me.f; d0 = P(sink=4, lean=-.5, head=(-1, 0), tilt=-12, near=(9, -7), far=(10, -6), feet=((-1, 0), (7, 0))); pl.sunk = 4; pl.pitch = -9; p0 = me.p; oxen = team.oxen; x0 = [o.x for o in oxen]; team.taut = 1
    for st in range(stages):
        for i in range(8 if stages < 3 else 7):
            k = (st + (i + 1) / (8 if stages < 3 else 7)) / stages; me.p = p0.mix(d0, min(1, k * 1.6)); me.tremble = 1 if st else 0; team.hot = 1 + 2 * st
            for o, x in zip(oxen, x0): o.x = x + 7 * k * f + (c.t % 2) * (st > 0); o.lean = (.1 + .28 * k) * f; o.steps += 3; c.dust(o.x - 6 * f, o.y, 4 + st, f) if i % 3 == 0 else None
            if i % 3 == 0: c.burst('dirt', x0[0] - 6 * f, oxen[0].y, 1, 3, 2, 180 if f > 0 else 0, 50, lift=1.8, shape='chip', rest=14, glow=False); c.puff(pl.x + 8 * f, pl.y + 1, 2, 4, LV[me.level]['dust'], 14, vu=.3)
            yield
        keys.stage(st + 1)
    yield from wait(4); keys.let('heavy'); me.tremble = 0; pl.team = None; pl.tied = False; pl.pitch = 20; pl.sunk = 0; c.burst('dirt', pl.x + 6 * f, pl.y, 3, 14, 3, 0 if f > 0 else 180, 70, lift=3, shape='chip', rest=24, glow=False); c.jolt = 8
    if flash: c.flash = 1
    for o in oxen: c.go(shot(c, o, f, far, me.level))
    yield from me.play(Key(P(sink=3, lean=-.8, head=(-2, 0), tilt=-18, near=(5, -12), far=(6, -13), feet=((1, 0), (7, 0))), 4, -5, 'out')); yield from me.play(Key(P(sink=4, lean=-.6, head=(-1, 1), tilt=-10, near=(4, -8), far=(6, -9), feet=((1, 0), (7, 0))), 12)); pl.pitch = 7; pl.tied = True; unhook(me); yield from me.settle(10)
def shot(c, o, f, far, level):
    o.grip = o; x0 = o.x; n = 11; old = []; done = [o]; T = LV[level]['smear']; m = o.big
    def d(sc, t):
        if o.hidden and len(old) > 1: old.pop(0)
        for i, (x, y, l) in enumerate(old[-7:]):
            sc.put(Cell({(a, b): T[min(2, (6 - i) // 2)] for a in range(-9, 10) for b in range(-17 if not m else -24, 0) if soft((a + round(x)) // 5, b * 2, 7) > .74 - .05 * i}, True), x, y, lift=l, shadow=False, z=-1)
    c.each.append(d)
    for i in range(n):
        k = (i + 1) / n; o.x = x0 + far * k * f; o.lift = (9 if not m else 3) * math.sin(k * math.pi) + 1; o.lean = .5 * f; old.append((o.x, o.y, o.lift))
        for g in list(c.foes):
            if g not in done and not g.hidden and not g.over and abs(g.x - o.x) < 17 and abs(g.y - o.y) < 14: done.append(g); g.hit(3 * f, up=2.4, stun=30, spin=20 * f, size=1.7); g.hp = 0; c.go(after(4, _once(lambda g=g: g.wreck(2.1, 14, f))))
        yield
    c.thud(o.x, o.y, 1.7); o.over.clear(); o.wreck(2.2, 16, f); c.pieces.append(Piece(yoke_px(level), o.x, o.y + 2, 9, 1.4 * f, 0, 2.4, spin=.15, rest=22))
def c_(level):
    f = 1 if level < 3 else -1; X, Y, r = (62, 42, 78) if level < 3 else (114, 80, 38); c, me, pl = actors(level, X, Y, 'right' if f > 0 else 'left'); G = {1: 56, 2: 61, 3: 64}[level]; v = 1 if r > Y else -1
    def crab(dx, y, way=None, sp=1.0): q = Foe_(c, X + dx * f, y); q.hp = 1; q.dir = 'left' if f > 0 else 'right'; q.speed = sp; q.way = way; return q
    T = dict(first=('there is a place in the yoke for one more', 'the big one is the best ox', 'the black yoke takes two at once')[level - 1], cast=('light: the yoke goes over it. now it pulls',) * 2 + ('light: over both necks, and they pull',), jerk='light again: it bolts, head first', run='light held: it runs, and he steers it' if level < 3 else 'light held: they run, and he steers them',
        sink=('heavy: the plough stops dead. it does not', 'heavy: the plough stops. it falls on its face', 'heavy: the plough stops dead. they do not')[level - 1], last=('heavy held: it pulls till the traces hum', 'heavy held: and now with all its weight', 'heavy held: a big one, till the traces hum')[level - 1])
    def go():
        if level == 2: oxen = [come(Foe_(c, X + 92, Y + 1, True), me, G, 1, 1.4)]
        else: oxen = [come(crab(84 + 8 * i, Y - 7 * (level == 3) + 14 * i), me, G * f, (-7 + 14 * i) if level == 3 else 1, 1.4) for i in range(1 if level == 1 else 2)]
        for q in oxen: q.hp = 9
        B = crab(118, Y + 2, (X + (G + 36) * f, Y + 2)); C = crab(30, r + 24 * v, (X + 34 * f, r), .7); H = crab(-62, r + 4 * v, (X - 26 * f, r - 3 * v), .45) if level > 1 else None; W = crab(-60, Y - 5, lambda: (me.x - 20 * f, me.y + 1), 1.5) if level == 3 else None
        keys.say(T['first']); yield from me.stand(7 if level < 3 else 5); keys.say(T['cast'][level - 1]); t = yield from cast(me, oxen); c.go(strike(W, me, f)) if W else None; yield from wait(2)
        keys.say(T['jerk'] if level < 3 else 'light again: they bolt, heads first'); yield from jerk(me, t, 24, 9); keys.say(T['run']); keys.stick(0, v); L = X - 24 * f; o = t.at(t.s)[0]
        if W: W.way = (X - 40 * f, Y - 4)
        yield from steer(me, t, [(o + 6 * f, Y + 3 * v), (o + 13 * f, Y + 13 * v), (o + 11 * f, r - 9 * v), (o, r), (L, r), (L - 11 * f, r - 9 * v), (L - 11 * f, Y + 9 * v), (L, Y), (X + (G + 2) * f, Y)], 66 if level < 3 else 58, 1.0); keys.stick()
        D_ = crab(118, Y + 2, (X + (G + 32) * f, Y + 2), 1.6); D_.hp = 6; keys.say(T['sink']); yield from sink(me, t); n = [oxen[0]] if level == 2 else [Foe_(c, X + 112 * f, Y, level == 3)]
        if level != 2: come(n[0], me, G * f, 0, 3)
        F = crab(150, Y + 5, (X + (G + 45) * f, Y + 3), 1.6); F2 = crab(130, Y - 26, (X + (G + 38) * f, Y - 10), .8) if level > 1 else None; keys.say('light: and it goes back into the yoke' if level == 2 else 'light: the yoke goes over the next one'); t = yield from cast(me, n); keys.say(T['last']); yield from loose(me, t, 2 if level < 3 else 3, 48, level == 3); yield from swing(me, me.dir, 11); yield from me.stand(4)
    return c.film(go(), n=240)
SCENES = dict(arms=arms, a=a, b=b, c=c_); LEVELS = {}
def Foe_(c, x, y, big=False): return Mob(c, x, y, big, dir='left' if x > 88 else 'right')
if __name__ == '__main__':
    from PIL import Image
    o = Image.new('RGB', (420, 200), RGB['l'])
    for l in (1, 2, 3):
        for j, (yaw, pi, ro) in enumerate(((0, 0, 0), (35, 0, 0), (90, 0, 0), (180, 0, 0), (215, 0, 0), (0, 60, 0), (0, 130, 0))):
            for (x, y), v in plough_px(l, yaw, pi, ro, 10).items(): o.putpixel((max(0, min(419, 30 + j * 60 + x)), max(0, min(199, 45 + (l - 1) * 60 + y))), RGB[v])
    o.resize((1680, 800), 0).save('../../../scratch/zombie/plough/look.png')
