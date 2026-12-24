# colony.py: the Colony, a string of small bodies, each with one trade, that swims round the deep one. page.txt has the rules
import keys
from scene import *
N = (0, 3, 5, 7); R0 = (0, 3.1, 3.7, 4.3); ROW = ('sting', 'jaw', 'float', 'lamp', 'hook', 'sting', 'jaw')
TON = ('', 'Wsu', 'sor', 'Wyb'); CORD = ('', 'su', 'rw', 'Wyb'); FLY = ('', 'bone', 'ember', 'steel')
sind, cosd = lambda a: math.sin(math.radians(a)), lambda a: math.cos(math.radians(a))
def clamp(v, a=0, b=1): return max(a, min(b, v))
@functools.lru_cache(maxsize=6000)
def bead(kind, l, R, ang=0, op=0, lit=0):            # one of them, facing right, R px its half height; op: jaws open, bladder blown; lit: its heart beats
    A, B, C = TON[l]; H = ('W', 's', 'W', 's')[l]; px = {}; r = math.ceil(R * 2.9) + 1; U, V = cosd(ang), sind(ang); n = 3 if R < 7 else 4 if R < 13 else 7
    def fn(u, v, X, Y):
        sh = X * .3 + Y; body = A if sh < -.32 else B if sh < .3 else C
        if kind == 'sting':
            if -.3 <= u < 2.6:
                h = .66 * (1 - (u + .3) / 2.9) ** .8 + (.2 * (1 - (u * 1.6) % 1) if R > 7 and .3 < u < 2 else 0)
                if abs(v) < h: return 'W' if v < h * .05 else A if v < h * .5 and l != 1 else B if u < 1.8 else A
            d = math.hypot(u + .75, v * 1.05)
            if d < .85: return H if lit and d < .36 else ('k' if R > 7 and abs(d - .6) < .07 else body)
        if kind == 'jaw':                            # a hooked beak over a thin lower one, needles of every length, thorns down its back
            for s in (-1, 1):
                a, b = u + 1, v; o = op * s; a, b = a * cosd(o) + b * sind(o), -a * sind(o) + b * cosd(o); L_ = 2.6 if s < 0 else 2.2
                if not 0 <= a < L_: continue
                b = b * s + (.42 * (a / L_) ** 4 if s < 0 else -.1 * (a / L_) ** 3); q = a / L_; h = (1.0 if s < 0 else .62) * math.sin(math.pi * min(1, q ** .55 * .97 + .03)) ** .6 + .06; g = math.floor(a * n / 1.7 + (.5 if s > 0 else 0)); w = abs((a * n / 1.7 + (.5 if s > 0 else 0)) % 1 - .5) * 2
                if R > 7 and h - .02 < b < h + .34 * (1 - (a * 2.1) % 1) and .15 < q < .8: return A
                if .1 <= b <= h: return H if lit and math.hypot(a - .62, b - .52) < .17 else 'k' if R > 7 and (b < .19 or abs(math.hypot(a - .1, b) - .75) < .05 or abs(math.hypot(a - .1, b) - 1.05) < .04) else ('k' if R > 7 and math.hypot(a - .62, b - .52) < .24 else A if s < 0 and b > h * (.72 if R > 7 else .6) else B if b > h * (.4 if s < 0 else .7) else C)
                long = (.35 + .5 * noise2(g, s, 5)) * (1.1 - .5 * q)
                if a > .5 and -long * (w - .15) < b < .1 and w > .2 and (op > 6 or s < 0 or R > 7): return 'W'
                if op > 6 and -.12 < b < .12 and a < .7: return 'k'
        if kind == 'float':
            d = math.hypot(u, v); k = 1.05 + .3 * op
            if d < k: return 'W' if math.hypot(u + .35, v + .42) < .3 else H if lit and math.hypot(u - .1, v - .1) < .4 else 'k' if R > 7 and abs((u * 2.2) % 1 - .5) > .45 and v > .2 else body
            if v < 0 and abs(u) < .85 and -v < k + .75 * (1 - abs(u)) * (.55 + .45 * abs(math.sin(u * 5.5))): return A if u < 0 else B
            if v > 0 and v < k + .8 and abs(abs(u) - .45) < .5 / R + .04: return C
        if kind == 'lamp':
            e = math.hypot((u - .75) / .42, v / 1.12)
            if e < 1: return ('W' if e < .55 else 's') if lit else ('s' if e < .5 else 'o' if l < 3 else 'y')
            h = .34 + .72 * ((u + 1.2) / 2) ** 1.5 if u > -1.2 else 0
            if -1.2 < u < .8 and abs(v) < h + (.16 if (u * 3) % 1 < .3 else 0): return body
            if .7 < u < 1.35 and .75 < abs(v) < 1.5 and abs(abs(v) - .7 - (u - .7) * .9) < .22: return A
        if kind == 'hook':
            a, b = u - .75, v - .1; d = math.hypot(a, b); th = math.degrees(math.atan2(b, a)); k = (th + 180) / 285
            if k < 1 and abs(d - 1.12) < .46 * (1 - k) ** .55 + .07: return 'W' if d < 1.12 or k > .7 else B
            if math.hypot(u + .7, v) < .7: return H if lit and math.hypot(u + .7, v) < .32 else body
    for X in range(-r, r + 1):
        for Y in range(-r, r + 1): c = fn((X * U + Y * V) / R, (-X * V + Y * U) / R, X / R, Y / R); px.update({(X, Y): c} if c else {})
    return ink(px)
@functools.lru_cache(maxsize=900)
def mother(R, beat, t, eat=0):                       # the one that bore them: a glass bell that shuts and opens, a gold heart, arms under it
    px = {}; w = 1 + (.16, .06, -.12, -.04)[beat]; h = 1 / w; r = math.ceil(R * 1.4)
    for j, x in enumerate((-.62, -.25, .15, .55)):
        P_ = [(x * R * w, 0)] + [(x * R * w + math.sin(t * .26 + j * 1.3 - q * .9) * q * .7 + x * q, q * R * .33) for q in range(1, 5)]; px.update(tentacle(P_, 2.4 if j in (1, 2) else 1.4, .8, 'Wyb' if j in (1, 2) else 'yb', edge=False))
    for X in range(-r, r + 1):
        for Y in range(-r, r + 1):
            u, v = X / R / w, Y / R / h; low_ = .2 + .2 * abs(math.sin(u * 5.6 + .4))
            if v > low_ or u * u + v * v * 1.02 > 1: continue
            d = math.hypot(u, (v + .22) * 1.15); rib = abs(math.sin(math.asin(clamp(u / max(.05, math.sqrt(max(.01, 1 - v * v))), -1, 1)) * 3.2)); sh = u * .45 + v
            px[X, Y] = ('W' if beat == 0 and d < .24 else 's' if d < .33 else 'o') if d < .43 else 'k' if eat and v > -.05 else 'b' if rib > .96 and v > -.75 else 'W' if sh < -.38 or v > low_ - .13 else 'y' if sh < .28 else 'b'
    return ink(px)
def sprite(rows): return {(x - len(rows[0]) // 2, y - len(rows) + 1): v for y, r in enumerate(rows) for x, v in enumerate(r) if v != '.'}
YOUNG = [ink(sprite(q)) for q in (('.WW.', 'WsoW', 'y..y'), ('WWWW', 'WsoW', '.yy.'), ('.WW.', 'WooW', 'WyyW', 'y..y'))]; SPORE = [ink(sprite(q)) for q in (('.o', 'oo', 's.'), ('oo.', '.or'), ('or', '.o'))]
class Bead:
    def __init__(s, kind, i): s.kind, s.i = kind, i; s.x = s.y = s.up = 0; s.vx = s.vu = s.vy = 0; s.ang = 0; s.op = 0; s.fat = 0; s.R = 0; s.free = False; s.way = []; s.hot = 0; s.f = 1; s.hidden = False; s.face = None; s.on = True; s.shell = None; s.mute = False
class Colony:
    """beads in order (the first is the next to strike), their places round him; a free bead is moved by its script, the others swim to their place"""
    def __init__(s, c, me, order=None):
        s.c, s.me, s.l = c, me, me.level; s.beads = [Bead(k, i) for i, k in enumerate(order or ROW[:N[s.l]])]; s.m = Bead('mother', 9) if s.l == 3 else None; s.life = []; s.marks = []; s.mode = 'round'; s.eat = 0; s.give = None; s.reach = 0; s.k = 0; s.big = None; s.place = None; c.shots.append(s); c.co = s; s.leap = False
        for i, b in enumerate(s.all()): b.x, b.up, b.y = s.slot(i); b.R = R0[s.l]; b.f = me.f
        me.over.append(s.mouth)
    def all(s): return s.beads if not s.m else [b for b in s.beads if not b.shell] + [s.m] + [b for b in s.beads if b.shell]
    REST = (None, [(15, 13, 1), (-14, 9, -1), (-24, 16, -1)], [(17, 14, 1), (-11, 6, -1), (-21, 11, -1), (-26, 22, -1), (-18, 32, -1)], [(20, 15, 1), (13, 3, 2), (-9, 5, -1), (-22, 7, -1), (-31, 17, -1), (-32, 29, -1), (-23, 39, -1), (-10, 44, -2)])
    TAIL = (None, [(-30, 27, -1), (-23, 37, -1), (-10, 41, -1), (3, 39, -1)], [(-5, 39, -1), (8, 40, -1), (19, 34, -1), (25, 24, -1)], [(7, 47, -1), (20, 42, -1), (29, 33, -1), (33, 21, -1)])      # where the shells hang that it gathers
    def slot(s, i):
        me = s.me; L = s.REST[s.l]; k = i - len(L); q = L[i] if k < 0 else s.TAIL[s.l][min(k, 3)]; t = s.c.t; a = (1.3, 1.7, 2)[s.l - 1]; lag = clamp(i * .9, 0, 6)
        return me.x + me.f * q[0] - me.vx * lag + math.cos(t * .11 - i * .8) * a, max(3, q[1] + me.lift + math.sin(t * .13 - i * .95) * a + abs(me.vx) * lag * .4), me.y + q[2]
    def tick(s):
        c, me, l, t = s.c, s.me, s.l, s.c.t; s.k += 1
        for i, b in enumerate(s.all()):
            b.hot -= 1; b.way.append((b.x, b.up, b.y, t)); del b.way[:-9]
            if not b.free:
                x, u, y = s.place(i, b) if s.place else s.slot(i); g = .2 - .012 * i; b.vx = clamp((b.vx + (x - b.x) * g) * .62, -7, 7); b.vu = clamp((b.vu + (u - b.up) * g) * .62, -9, 9); b.x += b.vx; b.up = max(2, b.up + b.vu); b.y += clamp((y - b.y) * .3, -3, 3); b.f = me.f if i == 0 or abs(b.x - me.x) > 6 else b.f
                b.ang = lerp(b.ang, clamp(-b.vu * 5, -50, 50) if i else clamp(-b.vu * 3, -20, 20), .3); b.op = (10 + 9 * math.sin(t * .2 + i)) if b.kind == 'jaw' else 0
            b.R += (R0[l] * (1 + .34 * b.fat) - b.R) * .25 if not b.free or b.fat <= 1 else 0
        if me.calm or l > 1:
            q = random.choice(s.beads)
            if l == 1 and t % 13 == 0 and q.on: c.bit(q.x, q.y, q.up, random.uniform(-.3, .3) - me.f * .2, 0, .5, .05, 26, 'bone', shape='flake', sway=.3, rest=9, glow=False)
            if l == 2 and t % 9 == 0 and q.on: s.life.append(dict(x=q.x, y=q.y, up=q.up + 3, t=0, n=30, s=random.random() * 6))
            if l == 3 and t % 17 == 0: q = s.m; s.life.append(dict(x=q.x + random.uniform(-9, 9), y=q.y + 1, up=q.up - 7, t=0, n=44, s=random.random() * 6))
        for q in s.life:
            q['t'] += 1; k = q['t']
            if l == 2: q['up'] += .55; q['x'] += math.sin(k * .3 + q['s']) * .8
            else: q['up'] += max(0, math.sin(k * .42)) * 1.5 - .25; q['x'] += math.sin(q['s']) * .5 - me.f * .2
        s.life = [q for q in s.life if q['t'] < q['n']]
        if t % 8 == 0:
            for b in s.beads:
                if b.on and b.up < 9 and not b.free: s.mark(b.x, b.y, 4 + l, 26)
        s.marks = [m for m in s.marks if t - m[4] < m[3]]; s.reach += ((1 if s.give else 0) - s.reach) * .45
    def mark(s, x, y, r, life=40, seed=None): s.marks.append((x, y, r, life, s.c.t, random.randrange(99) if seed is None else seed))
    def mouth(s, me):                                # his own mouth arms, drawn as limbs while the picked ones are put away: they hold the string
        if 'feelers' not in me.p.hide or s.leap or me.side_ != 'right': return {}
        g = s.give; T = TONES['deep', me.level]['limb']; out = {}; y0 = me.p.sink; hx = me.p.lean * 9
        for j in range(3):
            a = (9 + j * 1.2 + hx * .6, -5 + j * 1.4 + y0); e = a if not g else ((g[0] - me.x) * me.f, -g[1] + me.lift + (j - 1) * 2.5); d = math.hypot(e[0] - 7, e[1] + 13) or 1; e = (7 + (e[0] - 7) * min(1, 15 / d), -13 + (e[1] + 13) * min(1, 15 / d)); k = s.reach; e = (lerp(a[0], e[0], k), lerp(a[1], e[1], k))
            r = (6 - j + hx, -13 + j * .8 + y0); m = ((r[0] + e[0]) / 2, (r[1] + e[1]) / 2 + (1.5 - j) * 1.6 + math.sin(s.c.t * .3 + j) * .8); out.update(tentacle([r, m, e], 2.6, 1, T, 'p' if me.level > 1 else 'y'))
        return out
    def draw(s, sc):
        c, l, t, me = s.c, s.l, s.c.t, s.me
        for x, y, r, life, t0, sd in s.marks:         # 1 the grass combed down 2 burnt by their spit 3 gone pale as glass, dark at the rim
            k = (t - t0) / life; px = {}
            for a in range(-round(r) - 2, round(r) + 3):
                for b in range(-round(r * .4) - 1, round(r * .4) + 2):
                    d = math.hypot(a, b * 2.4) / r + (soft(a + sd, b * 2, sd) - .5) * .9
                    if d < 1 - k * .8 and ((a + b * 2 + sd) % 3 or l > 1) and soft(a + sd, b + 7, 3) > .32 + k * .3: px[a, b] = 'g' if l == 1 or d > .72 - k * .5 else ('w' if d < .3 else 'u') if l == 2 else ('y' if (a + b) % 3 else 'W') if d < .5 else 'b'
            sc.flat(Cell(px), x, y)
        row = [b for b in s.all() if b.on and not b.hidden]
        for a, b in zip(row, row[1:]): s.cord(sc, a, b)
        for i, b in enumerate(s.all()):
            if b.hidden: continue
            s.smear(sc, b); beat = (t // 4 - i) % (N[l] + 5) < 2 if l > 1 else 0
            if b.shell: q = Cell(b.shell if b.f > 0 else {(-x, y): v for (x, y), v in b.shell.items()}, True)
            elif b.kind == 'mother': q = Cell(mother(round(b.R * 2.35), (0, 0, 1, 1, 2, 2, 2, 3, 3, 3)[t // 3 % 10], t // 2 % 48, s.eat), True)
            else: q = Cell(bead(b.kind, l, round(b.R * 2) / 2, round(b.ang / 15) * 15, round(b.op / 6) * 6 if b.kind == 'jaw' else round(b.op, 1), beat or b.hot > 0), True); q = q if b.f > 0 else q.flip()
            sc.put(q, b.x, b.y, lift=b.up, shadow=False, z=.9 if i else 1.2)
        for q in s.life:
            k = q['t']; n = q['n']; pic = SPORE[min(2, k * 3 // n)] if l == 2 else YOUNG[2 if n - k < 6 else k // 5 % 2]
            sc.put(Cell({p: v for p, v in pic.items() if n - k > 5 or soft(p[0] * 2 + k, p[1] * 2, 4) > .5}, True), q['x'], q['y'], lift=q['up'], shadow=False, z=1)
    def cord(s, sc, a, b):
        dx, du = b.x - a.x, b.up - a.up; d = math.hypot(dx, du)
        if d < 3: return
        sag = min(7, max(0, 26 - d) * .22) + 1; n = max(3, round(d * 2)); px = {}; T = CORD[s.l]; w = (1, 2, 2)[s.l - 1]
        for i in range(n + 1):
            k = i / n; x, y = dx * k, -du * k + math.sin(k * math.pi) * sag + math.sin(k * 6.3 - s.c.t * .4) * min(1.5, d * .03); p = (s.c.t * .05 - k * .5 - a.i) % 1.0
            for j in range(w): px[round(x), round(y) + j] = ('s' if s.l == 3 and p < .14 else T[min(len(T) - 1, j + (s.l == 1 and (i // 3) % 2))])
        y = min(a.y, b.y, s.me.y - 2) if (a.x - s.me.x) * (b.x - s.me.x) < 0 and abs(a.y - s.me.y) < 9 else (a.y + b.y) / 2; sc.put(Cell(ink(px), True), a.x, y, lift=a.up, shadow=False, z=.4)
    def smear(s, sc, b, n=5):                         # 1 one bent blade of bone dust 2 a flame with two tongues 3 a pane of glass, hollow, a gold thread in it
        T = [q for q in b.way if s.c.t - q[3] <= n]
        if b.mute or not b.free and s.big is None: return
        if len(T) < 2 or math.dist(T[-1][:2], T[max(0, len(T) - 3)][:2]) + math.dist((b.x, b.up), T[-1][:2]) < 14: return
        way = curve([(x - b.x, b.up - u) for x, u, *_ in T] + [(0, 0)]); M = len(way); px = {}; l = s.l; R = b.R
        for i, (x, y) in enumerate(way):
            k = (i + 1) / M; p, q = way[max(0, i - 2)], way[min(M - 1, i + 2)]; m = math.dist(p, q) or 1; ux, uy = -(q[1] - p[1]) / m, (q[0] - p[0]) / m; h = R * (.75, .95, 1.15)[l - 1] * k ** (1.2 if l == 1 else .6); j = -h
            while j <= h:
                X, Y = round(x + ux * j), round(y + uy * j); v = abs(j) / max(.1, h); j += .5; tear = soft(X + b.i * 9, Y, 7)
                if k < .5 and tear > k * 2: continue
                if l == 1: px[X, Y] = 'W' if k > .5 and v < .5 else 's' if k > .3 else 'u'
                elif l == 2:
                    if k < .62 and v < .55 - k * .6: continue
                    px[X, Y] = 's' if k > .7 and v < .6 else 'o' if k > .35 else 'r'
                else:
                    if v < .62 and (X + Y) % 2 and k < .85: continue
                    px[X, Y] = 'o' if v < .16 else 'W' if v > .62 and k > .3 else 'y' if k > .4 else 'b'
        sc.put(Cell(ink(px), True), b.x, b.y, lift=b.up, shadow=False, z=.5)
O = dict(hide=('feelers',))
def start(level, x=62, y=76, seed=5, order=None, dir='right'): c = Stage(seed=seed); me = Alien(c, x, y, 'deep', level, dir); return c, me, Colony(c, me, order)
def whole(c, g, quiet=False):                                     # as long as its script runs, to the frame; he glides home for the loop
    end = []; me = c.me; x0, y0 = me.x, me.y
    def run():
        yield from g
        if math.hypot(me.x - x0, me.y - y0) > 3: None if quiet else keys.stick(1 if x0 > me.x else -1); yield from go(c, x0 - me.x, y0 - me.y, True, 3.2); None if quiet else keys.stick()
        me.dir = 'right'; yield from me.stand(14); end.append(len(c.sc.frames))
    c.run(run(), n=340); c.sc._close(); return c.sc.frames[:end[0] if end else 340]
def go(c, dx, dy=0, run=False, speed=1.4, turn=True): yield from c.me.go(dx, dy, speed=speed, run=run, hold=O, turn=turn)
def arms(level):
    c, me, co = start(level, 58, 80)
    def g():
        yield from me.stand(26); yield from go(c, 36); yield from me.stand(8); yield from go(c, -40, run=True); yield from me.stand(12); me.dir = 'down'; yield from me.stand(16); me.dir = 'right'; yield from me.stand(6)
    return whole(c, g(), True)
def both(*gs):
    gs = list(gs)
    while gs:
        for g in list(gs):
            try: next(g)
            except StopIteration: gs.remove(g)
        if gs: yield
class Mob(Foe):                                      # the shared foe: a blow rocks it, ground of its own
    lv = 0; tilt = 0; tiltn = 0; life = 99
    def hit(s, vx=1.5, *a, **k): super().hit(vx, *a, **k); s.lv += clamp(vx * .06, -.2, .2); s.wreck(1.6, 8, .5 * (1 if vx > 0 else -1)) if s.hits >= s.life and not s.hidden else 0
    def tick(s):
        super().tick(); s.lean += s.lv; s.lv = (s.lv - s.lean * .22) * .74; s.lean = s.lean if abs(s.lean) > .02 or abs(s.lv) > .01 else 0; me = s.c.me; s.tiltn -= 1
        if s.tiltn > 0: s.lean = lerp(s.lean, s.tilt, .4)
        if s.lift <= 0 and not s.grip and not s.hidden and not s.held_:
            for o in s.c.foes:
                d = s.x - o.x; m = 20 + 6 * (s.big or o.big)
                if o is not s and not o.hidden and o.lift < 6 and abs(d) < m and abs(s.y - o.y) < 9: s.x += (1 if d > 0 or (d == 0 and id(s) > id(o)) else -1) * min(1.2, (m - abs(d)) * .3) * (.3 if s.big else 1)
            d = s.x - me.x; m = 21 if s.big else 17
            if abs(d) < m and abs(s.y - me.y) < 8: s.x += (1 if d > 0 else -1) * min(2, m - abs(d))
    def nears(s, gap=20, speed=.5, dy=0): me = s.c.me; s.speed = speed; s.way = lambda: (me.x + (gap if s.x > me.x else -gap), me.y + dy); return s
    def wreck(s, power=1.8, n=9, way=0):
        if s.hidden: return
        s.stunned = 0; s.sq = 1; s.lean = 0; shatter(s.c, s, n, power, None, 1.9, 20, 3, way); s.c.burst(FLY[s.c.co.l], s.x, s.y, s.high, 9, 2.4, lift=1.5, life=16, streak=3); s.c.puff(s.x, s.y, s.high, 6, ('', 'Wsuw', 'sorw', 'WWyb')[s.c.co.l], 13, vu=.4)
def pop(c, x, y, up, r=8, ang=0, l=None):            # their hit. 1 a splintered bone 2 a hot flower with a dark heart, it drips 3 glass that parts from its middle
    l = l or c.co.l; t0 = c.t; sd = random.randrange(99); n = (0, 7, 11, 9)[l]; r *= (1, 1, 1, .8)[l]
    def d(sc, t):
        k = t - t0
        if k > 6: return
        g = (.7, 1, 1.12, 1.15, 1.15, 1.1, 1.05)[k] * r; hole = (0, 0, .25, .45, .62, .75, .85)[k]; px = {}; m = math.ceil(g * 1.3)
        for a in range(-m, m + 1):
            for b in range(-m, m + 1):
                q = math.hypot(a, b) / g; th = math.atan2(b, a) + sd; s_ = (th * n / math.tau) % 1; tri = 1 - abs(s_ - .5) * 2; long = .75 + .5 * noise2(int((th * n / math.tau) % n), 3, sd)
                fw = math.cos(math.atan2(b, a) - math.radians(ang)) 
                if l == 2: e = (.26 + .8 * tri ** 1.7) * (.45 + .75 * noise2(int((th * n / math.tau) % n), 5, sd) + .5 * max(0, fw) ** 2)
                else: e = ((.2 if l == 1 else .28) + .9 * tri ** (2.4 if l == 1 else 1.6)) * (long + .4 * max(0, fw) ** 2)
                if q > e or q < hole * (1 if l != 3 else 1.05) * e * .95 or (k > 3 and soft(a + sd, b, sd) < (k - 3) * .22) or (l == 3 and k > 0 and tri < .3): continue
                w = q / e; px[a, b] = ('W' if w < .75 or k == 0 else 's') if l == 1 else ('W' if k == 0 else 's' if w < .5 and k < 3 else 'o' if w < .8 else 'r') if l == 2 else ('W' if w > .45 or k == 0 else 's' if k < 3 else 'y')
        if px: sc.put(Cell(ink(px), True), x, y + 2 if l == 1 else y - 3, lift=up + (0 if l == 1 else -3), shadow=False, z=5 if l == 1 else -.5)
    c.each.append(d); c.burst(FLY[l], x, y, up, (0, 5, 7, 7)[l], 2.4, ang, 130, lift=1.4, life=15, **(dict(shape='shard', streak=0, rest=9) if l != 2 else dict(streak=3))); c.jolt = max(c.jolt, 2)
def first(c): return c.co.beads[0]
def turn_(c, b=None): co = c.co; b = b or co.beads[0]; co.beads.remove(b); co.beads.append(b); b.free = False; b.face = None      # it goes to the back of the line
def fly(c, b, x, up, n, how='out', y=None, arc=0, ang=None, spin=0):
    b.free = True; x0, u0, y0, a0 = b.x, b.up, b.y, b.ang; y = y0 if y is None else y
    for i in range(n):
        t = EASE[how]((i + 1) / n); b.x, b.y, b.up = lerp(x0, x, t), lerp(y0, y, t), max(2, lerp(u0, up, t) + arc * math.sin(math.pi * t)); b.ang = lerp(a0, ang, t) + spin * i if ang is not None else b.ang; yield
def feed(b): b.fat = 1; b.hot = 24                   # what bit is fat and lit till the heavy spends it
def beam(c, b, n=9):                                 # the lamp's stare: a torn cone, it flares and dies from its thin end
    t0 = c.t; sd = random.randrange(99)
    def d(sc, t):
        k = t - t0
        if k > n: return
        L = (12, 24, 31, 33, 33, 33, 32, 30, 27, 24)[min(9, k)] * (.8 + .1 * c.co.l) * (b.R / 4.4) ** .7; px = {}
        for u in range(1, round(L)):
            h = 2 + u * .36
            for v in range(-math.ceil(h), math.ceil(h) + 1):
                q = abs(v) / h; e = u / L + (soft(u + sd, v + k * 2, sd) - .5) * .5
                if q > 1 - .3 * noise2(u // 3, v > 0, sd) or e > 1 or u < (k - 5) * L / 6: continue
                if q > .5 and (u + v) % 2 or k > 6 and (u + v + k) % 2: continue
                px[u * b.f, v] = 'W' if q < .4 and e < .7 else 's' if q < .7 or c.co.l == 2 else 'y'
        sc.put(Cell(px, True), b.x + 3 * b.f, b.y, lift=b.up, shadow=False, z=3)
    c.each.append(d); c.lit(b.x + 22 * b.f, b.y, 22, 6)
def pose(sink=0, lean=0, near=None, far=None, tilt=0, head=(0, 0), feet=((-4, 0), (4, 0)), crest=0): return P(sink=sink, lean=lean, near=near, far=far, tilt=tilt, head=head, feet=feet, hide=('feelers',), hang=dict(crest=dict(turn=crest), fin=dict(turn=crest)))
WIND = dict(sting=pose(1, -.14, (-7, -13), (-3, -15), crest=-10), jaw=pose(0, -.1, (2, -25), (7, -25), -6, crest=-14), float=pose(4, .1, (4, -3), (9, -4), crest=8), lamp=pose(1, -.06, (8, -17), (11, -14), 9), hook=pose(2, -.12, (-6, -20), (0, -22), -8, crest=-8))
CAST = dict(sting=pose(1, .24, (13, -13), (13, -9), crest=14, feet=((-6, 0), (7, 0))), jaw=pose(3, .26, (14, -9), (13, -6), 6, crest=16, feet=((-5, 0), (8, 0))), float=pose(-1, -.05, (10, -24), (13, -20), -6, crest=-8), lamp=pose(0, .06, (13, -18), (-6, -8), 12), hook=pose(3, -.24, (-3, -10), (2, -8), -5, crest=18, feet=((-7, 0), (6, 0))))
def at(c, dx, up=None): return c.me.x + c.me.f * dx
def target(c, reach=52, dy=13, back=4): q = [o for o in ahead(c, reach, dy, back)]; return min(q, key=lambda o: abs(o.x - c.me.x)) if q else None
def wind(c, b, n=5, x=6, up=17):
    c.co.give = (b.x, b.up); yield from both(c.me.play(Key(WIND[b.kind], n, how='both')), fly(c, b, at(c, x), up, n, 'both', c.me.y + 1, ang=0))
def give(c, b, n):                                   # his mouth arms follow the one that goes
    for _ in range(n): c.co.give = (b.x, b.up); yield
def deed(c, b, quick=False, kill=False, power=1.0):  # the trade of one of them on what is in front, or on nothing
    co, me, l = c.co, c.me, c.co.l; f = me.f; o = target(c, 40); far = clamp(abs(o.x - me.x) if o else 34, 22, 44); hx = me.x + f * far; b.f = f; hi = 9 if not o or not o.big else 13; y = o.y + 2 if o else me.y + 1; cast = lambda n=2, go=0: me.play(Key(CAST[b.kind], n, go, 'snap'))
    if b.kind == 'sting':
        yield from both(cast(3, 5), fly(c, b, hx - f * 3, hi, 3, 'line', y, ang=0), give(c, b, 3))
        if o: o.hit(2.6 * f * power, up=1.4); pop(c, hx + f * 3, y, hi, 6 + 2 * l, 0 if f > 0 else 180); feed(b); co.mark(hx, y, 8 + l)
        yield from fly(c, b, hx + f * 5, hi, 3, 'out')
    elif b.kind == 'jaw':
        yield from both(cast(3, 3), fly(c, b, hx - f * 6, hi + 2, 3, 'line', y, arc=9, ang=24), open_(b, 42, 3), give(c, b, 3))
        if o:
            o.grip = o.held_ = True; o.stunned = 20; feed(b)
            yield from open_(b, 0, 1); pop(c, hx - f * 2, y, hi + 4, 5 + 2 * l, -90)
            for i in range(6): s_ = (0, 3, 4, 2, -2, -3)[i]; o.x = hx + f * s_ * .5; b.x = hx - f * 7 + f * s_; b.ang = s_ * 4; o.lean = s_ * .04; yield
            o.grip = o.held_ = False; o.hit(1.7 * f * power, up=.8)
        else: yield from open_(b, 0, 2); yield from wait(2)
    elif b.kind == 'float':
        yield from both(cast(4, 0), fly(c, b, hx, 3, 4, 'both', y, ang=0), give(c, b, 4))
        for i in range(3): b.op = (i + 1) * .4; b.up += 1.5; yield
        if o: o.hit(.7 * f, up=0 if o.big else 4.1, stun=30, spin=11 * f); pop(c, hx, y, 5, 6 + 2 * l, -90); feed(b); co.mark(hx, y, 10 + l)
        yield from fly(c, b, hx, 17, 4, 'out'); b.op = 0
    elif b.kind == 'lamp':
        yield from both(cast(3, 0), fly(c, b, me.x + f * 17, 17, 3, 'out', me.y + 1, ang=14), give(c, b, 3)); beam(c, b); b.hot = 14
        for q in ahead(c, 58, 14): q.hit(.7 * f, stun=42, scrap=False); q.dir = 'right' if f > 0 else 'left'; feed(b)      # blind, it turns away
        yield from wait(6)
    elif b.kind == 'hook':
        yield from both(me.play(Key(pose(1, .22, (14, -15), (12, -12), crest=10), 3, 0, 'snap')), fly(c, b, hx + f * 10, hi + 3, 3, 'line', y, arc=8, ang=10), give(c, b, 3)); yield
        if o: o.grip = True; o.stunned = 20; pop(c, hx + f * 5, y, hi, 5 + l, 180 if f > 0 else 0); feed(b)
        x0 = o.x if o else hx; to = me.x + f * 19
        for i in range(4):
            t = EASE['snap']((i + 1) / 4); b.x = lerp(x0, to, t) + f * 7
            if o and not o.big: o.x = lerp(x0, to, t)
            if o and o.big: o.lean = -.16 * f * t
            if i == 0: me.p = CAST['hook']
            yield
        if o: o.grip = False; o.hit(-.3 * f, up=0, stun=24)
def open_(b, to, n):
    a = b.op
    for i in range(n): b.op = lerp(a, to, (i + 1) / n); yield
def light(c, line=None, n=1, end=True, key=True):    # n of them at one press
    if key: keys.tap('light')
    if line: keys.say(line)
    b = first(c); yield from wind(c, b)
    for i in range(n):
        b = first(c)
        if i: yield from fly(c, b, at(c, 8), 18, 2, 'both', c.me.y + 1, ang=0)
        yield from deed(c, b); b.op = 0 if b.kind == 'jaw' else b.op; turn_(c, b)
    c.co.give = None
    if end: yield from c.me.settle(7)
def work(c, n, line=None):                           # light held: the first in line works on, he glides
    co, me, f = c.co, c.me, c.me.f; keys.press('light'); keys.say(line) if line else 0; b = first(c); two = [b] + ([co.beads[1]] if co.l == 3 else []); yield from wind(c, b); keys.stick(f); r0 = R0[co.l]
    for i in range(n):
        for j, q in enumerate(two):
            m = (i + j * 4) % 8; q.free = True; q.f = f; q.y = me.y + 1 + j; out_ = (6, 14, 21, 20, 15, 9, 6, 5)[m]; q.x = me.x + f * (13 + out_ + (4 if j else 0)); q.up = 9 + (3 if j == 0 else -2) + (2 if i // 8 % 2 else -2) * (j == 0); q.ang = (8 if i // 8 % 2 else -10) if q.kind != 'jaw' else 0; q.op = (30, 44, 0, 0, 10, 20, 30, 30)[m] if q.kind == 'jaw' else 0
            if m == 2:
                for o in ahead(c, 44, 13)[:2]: o.hit((1.5 if co.l < 3 else 1.1) * f, stun=9); pop(c, o.x - 3 * f, o.y + 1, q.up, 4 + 1.5 * co.l, 0 if f > 0 else 180); feed(q)
        k = (i % 8) / 8; me.p = pose(1 + math.sin(i * .8) * .6, .16 + .08 * math.sin(k * 6.3), (12 + 2 * math.sin(k * 6.3), -12), (11 - 2 * math.sin(k * 6.3), -8), crest=8 + 6 * math.sin(k * 6.3), feet=((-5 * math.sin(i * .35), 0), (5 * math.sin(i * .35), 0))); me.x += .5 * f; co.give = (b.x, b.up); yield
    keys.let('light'); keys.stick(); co.give = None
    for q in two: q.op = 0; turn_(c, q)
    yield from me.settle(8)
def gather(c, b, n=9):                               # all the others come up behind the first and go into it, it swells by each; the fat ones count most
    co, me, f = c.co, c.me, c.me.f; rest_ = [q for q in co.beads if q is not b]; fat = sum(bool(q.fat) for q in co.beads); R = (0, 7.5, 9.5, 11)[co.l] + 2.2 * min(3, fat); r0 = b.R; b.free = True; b.fat = 2; b.f = f; co.big = b
    def place(i, q): return (b.x - f * (b.R * 1.3 + 5 + 7 * (i - 1)), b.up + 3 * math.sin(c.t * .5 - i) + i * 2.5, me.y - 1) if q.kind != 'mother' else co.slot(i)
    co.place = place; x0, u0 = b.x, b.up
    for i in range(n): t = (i + 1) / n; b.R = lerp(r0, R, t ** 1.6) + (i % 3 == 2) * .8; b.x = lerp(x0, me.x + f * (10 + R * (1.1 if b.kind != 'float' else .9)), t); b.up = lerp(u0, 13 + R * .4, t); b.y = me.y + 2; b.ang = lerp(b.ang, 0, .4); co.give = (b.x - f * b.R, b.up); yield
    for q in co.beads: q.fat = 0 if q is not b else 2
def scatter(c, b):                                   # it falls apart into the line again
    co = c.co; r = b.R; b.fat = 0; co.place = None; co.big = None; co.give = None
    for i, q in enumerate(co.beads): q.x, q.up, q.y = b.x + math.cos(i * 2.2) * r * .7, b.up + math.sin(i * 2.2) * r * .6, b.y; q.vx, q.vu = -c.me.f * 3, 2.5 * math.sin(i * 2.2) + 2
    pop(c, b.x, b.y, b.up, r * .6); b.R = R0[co.l] * 1.3; turn_(c, b)
def huge(c, line=None, key=True, kill=99, end=True, reach=60):    # heavy: the first does its trade with all the others behind it
    co, me, f, l = c.co, c.me, c.me.f, c.co.l; keys.tap('heavy') if key else 0; keys.say(line) if line else 0; b = first(c); kd = b.kind
    yield from both(me.play(Key(pose(3, -.16, (-6, -18), (-2, -21), -8, crest=-18), 9, how='both')), gather(c, b)); yield
    who = lambda r, back=0: sorted(ahead(c, r, 15, back), key=lambda o: abs(o.x - me.x)); ln = 0; hits = who(reach)
    go_ = lambda: me.play(Key(CAST[kd if kd != 'lamp' else 'sting'], 3, 8, 'snap'))
    if kd == 'sting':
        x1 = (hits[-1].x if hits else me.x + f * reach) - f * b.R * 1.5; yield from both(go_(), fly(c, b, x1, 9, 3, 'line', min([o.y for o in hits] or [me.y]) - 3, ang=0))
        for j, o in enumerate(hits): o.hit(3.4 * f, up=1.6, stun=30, size=1.4, scrap=j < 1); pop(c, o.x, o.y, 10, 9 + 2 * l, 0 if f > 0 else 180)
        c.jolt = 6; co.mark(x1, me.y, 18); c.stop = 2; yield from fly(c, b, x1 + f * 5, 9, 4, 'out')
        for o in hits[:kill]: o.wreck(1.6, way=1.1 * f) if not o.big else 0
        yield from wait(3)
    elif kd == 'jaw':
        x1 = me.x + f * (b.R + 20); yield from both(go_(), fly(c, b, x1, 13, 3, 'line', arc=8, ang=0), open_(b, 48, 3))
        hits = [o for o in c.foes if not o.hidden and -b.R - 4 < (o.x - x1) * f < b.R * 2 + 6 and abs(o.y - me.y) < 14]
        for o in hits: o.held_ = o.grip = True; o.stunned = 30
        yield; yield from open_(b, 0, 2); c.jolt = 7; c.stop = 2; pop(c, x1 + f * b.R * 1.2, me.y + 2, 12, 11 + 2 * l, -90); co.mark(x1 + f * b.R, me.y, 18)
        for i in range(8):
            q = (0, 4, 5, 2, -3, -5, -2, 0)[i]; b.x = x1 + f * q; b.ang = q * 3
            for o in hits: o.lean = q * .05; o.x += f * q * .12
            yield
        for j, o in enumerate(hits): o.held_ = o.grip = False; o.wreck(1.7, way=(.9 - j * 1.2) * f) if j < kill and not o.big else o.hit(2.4 * f, up=2)
        yield from open_(b, 30, 3)
    elif kd == 'float':
        x1 = me.x + f * (reach - 26); yield from both(go_(), fly(c, b, x1, 8, 4, 'both', ang=0)); r = b.R
        for i in range(4): b.R = r * (1 + .12 * (i + 1)); b.up += 2; yield
        for o in hits: o.hit(.6 * f, up=5, stun=40, spin=14 * f); pop(c, o.x, o.y, 8, 10 + 2 * l, -90)
        co.mark(x1, me.y, 20); c.jolt = 5; yield from fly(c, b, x1, 30, 7, 'out')
    elif kd == 'hook':                               # over them, down behind the last, and all come with it
        x1 = me.x + f * reach; yield from both(me.play(Key(pose(0, .26, (14, -20), (12, -16), 5, crest=12), 4, 0, 'snap')), fly(c, b, x1, 15, 4, 'line', arc=16, ang=20)); c.jolt = 5; co.mark(x1, me.y, 14); yield from wait(2)
        hits = who(reach + 6); xs = [o.x for o in hits]; to = [me.x + f * (25 + 18 * j) for j in range(len(hits))]; me.p = CAST['hook']
        for o in hits: o.grip = o.held_ = True; o.stunned = 40
        for i in range(6):
            t = EASE['out']((i + 1) / 6); b.x = lerp(x1, me.x + f * (30 + 8 * len(hits)), t); b.up = 14; b.ang = 20 - 20 * t
            for o, x, z in zip(hits, xs, to): o.x = lerp(x, z, t) if not o.big else o.x; o.lean = .22 * f
            c.co.mark(b.x, me.y, 8, 30) if i % 2 else 0; c.burst('turf', b.x, me.y, 1, 3, 1.8, 180 if f > 0 else 0, 70, lift=1.4, shape='leaf', rest=9, glow=False); yield
        for o in hits: o.grip = o.held_ = False; o.hit(-.4 * f, stun=34); pop(c, o.x, o.y, 9, 8 + l)
    elif kd == 'lamp':
        yield from fly(c, b, me.x + f * 22, 18, 3, 'out', ang=10); beam(c, b, 9); b.hot = 20
        for o in hits: o.hit(1.8 * f, stun=60); o.dir = me.dir
        yield from wait(8)
    scatter(c, b)
    if end: yield from me.settle(9)
def line_up(c, o, line=None, pips=0):                # heavy held: the whole line on one foe, each hangs on where it struck; then all tear free at once
    co, me, f, l = c.co, c.me, c.me.f, c.co.l; pips = len(co.beads); keys.press('heavy', 3); keys.say(line) if line else 0; o.held_ = True; o.stunned = 200; hi = o.high
    yield from me.play(Key(pose(2, -.12, (-3, -22), (3, -24), 8, crest=-14), 8, how='both')); order = list(co.beads); H = [pose(1, .2, (14, -12), (6, -20), 4, crest=10), pose(1, .12, (7, -21), (14, -10), -5, crest=2)]
    for i, b in enumerate(order):
        a = (165, 60, -95, 110, 20, -150, 135, -20)[i] * f; r = 9 + 3 * o.big; b.f = f if math.cos(math.radians(a)) < .3 or f > 0 and i in (0, 3) else -f; x, up = o.x - f * abs(math.cos(math.radians(a))) * r * (1 if b.f == f else -1), hi + math.sin(math.radians(a)) * r * f * .8
        n = max(2, 4 - i // 2); co.give = (b.x, b.up); a_ = 0 if b.kind == 'float' else clamp(-(hi - up) * 4, -50, 50)
        yield from both(me.play(Key(H[i % 2], n, 0, 'out')), fly(c, b, x, max(4, up), n, 'line', o.y + 2, arc=6 if i % 2 else 0, ang=a_)); b.op = 0; o.flash = 2; o.lv += .07 * b.f; pop(c, x, o.y + 2, up, 5 + l, 0); b.hot = 30; b.fat = 1; keys.stage(min(3, round((i + 1) * 3 / len(order)))); yield from wait(max(0, 3 - i // 2)); co.give = None
    if l == 3 and not o.big:                         # the mother comes last and shuts over it
        m = co.m; yield from both(me.play(Key(pose(0, 0, (10, -25), (13, -22), -8, crest=-10), 6, how='both')), fly(c, m, o.x, 34, 6, 'both', o.y + 3)); co.eat = 1
        for i in range(3): m.up = 34 - 7 * (i + 1); m.R = R0[3] * (1 + .12 * (i + 1)); yield
        c.jolt = 6; o.hidden = True; c.stop = 2; yield from wait(3); keys.let('heavy'); co.eat = 0; o.hidden = False
        pop(c, o.x, o.y + 2, 14, 24); o.wreck(2.4, 12); co.mark(o.x, o.y, 22); m.free = False
        for q in near(c, o.x, o.y, 27, 18): q.wreck(2, 8, 1.2 if q.x > o.x else -.8) if not q.big else q.hit(3, size=2)
    else: yield from me.play(Key(pose(3, -.26, (-7, -9), (-4, -8), -6, crest=20), 4, how='both')); keys.let('heavy'); pop(c, o.x, o.y + 2, hi, 13 + 3 * l); co.mark(o.x, o.y, 18); c.jolt = 6; c.stop = 2; o.held_ = False; o.stunned = 30; (o.wreck(2) if not o.big else o.hit(5 * f, stun=60, size=2))
    for i, b in enumerate(order): b.free = False; b.fat = 0; b.vx, b.vu = 6 * math.cos(i * 1.3), 5 * abs(math.sin(i * 1.9))
    yield from me.settle(9)
def a_light(level):
    c, me, co = start(level, 60, 74); foes = [Mob(c, 98, 74), Mob(c, 158, 80)]; foes[0].nears(24, .4)
    def g():
        yield from me.stand(6)
        if level < 3:
            yield from light(c, 'LIGHT: THE FIRST IN LINE STRIKES'); yield from me.stand(8); yield from light(c, 'THEN IT GOES LAST. NEXT: THE JAW'); foes[1].nears(24, .8); yield from me.stand(8); yield from light(c, 'EACH HAS ONE TRADE. THIS ONE LIFTS')
            if level == 2: yield from me.stand(3); yield from light(c, 'THE LAMP BLINDS, THE HOOK PULLS'); yield from me.stand(2); yield from light(c)
        else: yield from light(c, 'LIGHT: THE FIRST TWO, ONE PRESS', 2); foes[1].nears(24, .9); yield from me.stand(8); yield from light(c, 'THEN THEY GO LAST: LIFT AND BLIND', 2); yield from me.stand(8); yield from light(c, 'THE HOOK PULLS IT TO THE STING', 2)
        yield from me.stand(6); yield from work(c, (56, 34, 44)[level - 1], ('HELD: THE FIRST ONE WORKS ON', 'HELD: THE FIRST ONE WORKS ON', 'HELD: THE FIRST TWO WORK ON')[level - 1]); yield from me.stand(4)
    return whole(c, g())
def held_by(c): return [b for b in c.co.beads if b.on]
def out_there(c): return [b for b in c.co.beads if not b.on]
def garden(c):                                       # those off the string: each sits where it fell and does its trade on who comes near
    co = c.co
    def d(sc, t):
        for b in out_there(c):
            if b.on is None: continue
            if b.st == 0:
                b.op = 44 if b.kind == 'jaw' else 0; b.ang = dict(sting=-90, jaw=-90, hook=-30).get(b.kind, 0); b.up = b.lie + .8 * math.sin(t * .2 + b.i); b.rest -= 1
                if t % 20 == b.i * 2: co.mark(b.x, b.y, 7 + co.l, 34)
                q = [o for o in c.foes if not o.hidden and o.lift < 4 and not o.held_ and abs(o.x - b.x) < (22 if b.kind == 'lamp' else 9 + 4 * o.big) and abs(o.y - b.y) < 10]
                if q and b.rest <= 0: b.st = 1; b.prey = q[0]; b.big = False
            if b.st > 0: acts(c, b)
    c.each.append(d)
def acts(c, b):                                      # one trade done from the ground; b.big: all at once, on his word, twice as hard
    k, o, l, pw = b.st, b.prey, c.co.l, 1.5 if b.big else 1; b.st += 1; f = 1 if o is None or o.x >= b.x else -1; b.hot = 4; g = R0[l] * (1.55 if b.big else 1.15)
    b.R += (g - b.R) * .5 if k < 16 else (R0[l] - b.R) * .3
    if o and k < 4 and b.kind != 'lamp': b.x += (o.x - b.x) * .5; b.y += (o.y + 1 - b.y) * .5
    if b.kind == 'sting':
        b.up = b.lie + (3, 10, 15, 14, 12, 9, 6, 4, 2)[min(8, k - 1)] * pw * .8; b.ang = -90
        if k == 3 and o and b.big and o.hits > 6 and not o.big and not o.hidden: o.wreck(1.6, 8); b.prey = None; return
        if k == 2 and o: o.hit(.9 * f, up=2.2 * pw, stun=26); pop(c, o.x, o.y + 1, 11, 6 + 2 * l * pw, -90)
    elif b.kind == 'jaw':
        b.op = 44 if k < 2 else 0; b.up = b.lie + (0, 4, 5, 4, 3)[min(4, k - 1)]
        if o and k == 2: o.held_ = o.grip = True; o.stunned = 34; pop(c, o.x, o.y + 1, 6, 6 + 2 * l * pw, -90)
        if o and 2 < k < 24: o.lean = .12 * math.sin(k * 1.1)
        if o and k == 24: o.held_ = o.grip = False; o.hit(1.2 * f, up=1)
    elif b.kind == 'float':
        b.op = min(1.3, k * .35) if k < 9 else max(0, b.op - .2); b.up = b.lie + min(10, k * 2.5) if k < 9 else lerp(b.up, b.lie, .3)
        if k == 2 and o: o.hit(.8 * f, up=4.2, stun=36, spin=10 * f); pop(c, o.x, o.y + 1, 5, 6 + 2 * l * pw, -90)
    elif b.kind == 'lamp':
        b.f = f; b.ang = 0; b.up = b.lie + 4
        if k == 2: beam(c, b)
        if k == 3 and o: o.hit(1.2 * f, stun=50, scrap=False); o.dir = 'right' if f > 0 else 'left'
    elif b.kind == 'hook':
        b.f = f; b.ang = (40, 10, -40, -70, -60, -30)[min(5, k - 1)]; b.up = b.lie + (6, 12, 9, 4, 2)[min(4, k - 1)]
        if k == 3 and o: o.hit(-2.4 * f * pw, up=1.2, stun=34, spin=-6 * f); pop(c, o.x, o.y + 1, 8, 6 + 2 * l * pw, 180 if f > 0 else 0)
    if k > 25: b.st = 0; b.rest = 22 if not b.big else 40; b.fat = 0
def plant(c, xs, line=None, key=True, dy=(0,)):      # light: the first is thrown off the string, strikes on its way, falls, stays
    co, me, f = c.co, c.me, c.me.f; keys.tap('light') if key else 0; keys.say(line) if line else 0; row = held_by(c)[:len(xs)]; UP_ = pose(1, -.16, (-5, -21), (1, -24), -5, crest=-12)
    for b in row: co.beads.remove(b); co.beads.append(b); b.free = True; b.f = f
    yield from both(me.play(Key(UP_, 5, how='both')), *[fly(c, b, at(c, -4 - 7 * j), 26 - 4 * j, 5, 'both', me.y + 1, ang=-30) for j, b in enumerate(row)])
    for b in row: b.on = None
    def go_(b, x, y):
        up0 = b.up; x0, y0 = b.x, b.y; n = 8; done = set()
        for i in range(n):
            t = (i + 1) / n; b.x, b.y = lerp(x0, x, t), lerp(y0, y, t); b.up = max(5, up0 + (5 - up0) * t ** 2 + 5 * math.sin(t * math.pi)); b.ang = -30 + 90 * t
            for o in near(c, b.x, b.y, 10, 11):
                if id(o) not in done and o.lift < 8 and b.up < 18: done.add(id(o)); o.hit(1.6 * f, up=1); pop(c, o.x, o.y + 1, 9, 5 + 1.5 * co.l, 0)
            yield
        b.lie = 5; b.st = 0; b.rest = 12; b.prey = None; b.big = False; b.on = False; b.up = 5; co.mark(x, y, 11 + co.l, 46); c.burst('turf', x, y, 1, 5, 1.6, lift=1.6, shape='leaf', rest=10, glow=False)
        c.burst('dirt', x, y, 1, 4, 1.3, lift=1.7, shape='chip', rest=10, glow=False)
    for (b, x, y) in zip(row, xs, list(dy) * len(xs)): c.go(go_(b, at(c, x), me.y + 2 + y))
    yield from me.play(Key(CAST['sting'] if len(row) < 2 else pose(1, .2, (13, -14), (12, -8), crest=12), 3, 2, 'snap'), Key(CAST['sting'], 3)); yield from me.settle(6)
def command(c, line=None):                           # heavy: all that lie out there do their trade at once
    co, me = c.co, c.me; keys.tap('heavy'); keys.say(line) if line else 0; yield from me.play(Key(pose(-1, -.06, (7, -26), (11, -25), 8, crest=-20), 7, how='both')); yield
    yield from me.play(Key(pose(5, .14, (11, -3), (13, -2), -4, crest=22, feet=((-6, 0), (7, 0))), 2, 0, 'snap')); c.thud(me.x + 11 * me.f, me.y, .5); c.jolt = 6
    for b in out_there(c):
        q = [o for o in c.foes if not o.hidden and abs(o.x - b.x) < 19 and abs(o.y - b.y) < 15]; b.prey = min(q, key=lambda o: abs(o.x - b.x)) if q else None; b.big = True; b.st = 1; co.mark(b.x, b.y, 14 + co.l)
        if not b.prey: pop(c, b.x, b.y, 8, 6 + 2 * co.l, -90)
    yield from wait(5); yield from me.settle(9)
def tug(c, way, n, line=None, dy=0):                 # light held: all of them hop a step the way of the stick, and again, and land on who is there
    co, me = c.co, c.me; keys.press('light'); keys.say(line) if line else 0; keys.stick(way, 0); yield from me.play(Key(pose(1, .1 * way * me.f, (10, -14), (8, -17), 4), 4, how='both'))
    for j in range(n):
        S_ = [(b, b.x, b.y) for b in out_there(c) if b.on is False]
        for b, *_ in S_: b.on = None; b.st = 0
        for i in range(9):
            t = (i + 1) / 9; w = math.sin(math.pi * t); me.p = pose(1 + w, .16 * way * me.f * w, (10 + 5 * w * way * me.f, -14 + 3 * w), (8 + 6 * w * way * me.f, -18 + 6 * w), 4 * w, crest=12 * w * way * me.f)
            for b, x, y in S_: b.x = x + way * 15 * EASE['both'](t); b.up = 5 + 11 * w; b.ang = -90 + 30 * way * w; b.op = 40 if b.kind == 'jaw' else 0
            yield
        for b, x, y in S_: b.on = False; b.rest = 0; co.mark(b.x, b.y, 9 + co.l, 30)
        yield from wait(5)
    keys.stick(); keys.let('light'); yield from me.settle(7)
def home(c, line=None, kill=9, last=None):           # heavy held: the string finds them one by one; let go, it snaps home through all that stand between
    co, me = c.co, c.me; keys.press('heavy', 3); keys.say(line) if line else 0; L = sorted(out_there(c), key=lambda b: abs(b.x - me.x)); rest_ = held_by(c); co.beads = L[::-1] + rest_; f = me.f; yield from me.play(Key(pose(1, .24, (14, -12), (13, -8), crest=8), 6, how='both'))
    for i, b in enumerate(L): b.on = True; b.free = True; b.st = 0; b.hot = 40; b.op = 0; co.give = (L[0].x, L[0].up); keys.stage(min(3, round((i + 1) * 3 / len(L)))); yield from both(fly(c, b, b.x, 11, 4, 'out', ang=0))
    yield from wait(5); keys.let('heavy'); keys.say(last) if last else 0; hits = {}; c.jolt = 5
    for o in c.foes: o.held_ = False; o.grip = None
    def go_(b, i):
        yield from wait(i * 2); x0, u0, y0 = b.x, b.up, b.y; n = 6 + i // 2
        for j in range(n):
            t = EASE['into']((j + 1) / n) * .5 + (j + 1) / n * .5; b.x = lerp(x0, me.x + f * 12, t); b.up = lerp(u0, 13, t) + 3 * math.sin(j); b.y = lerp(y0, me.y + 1, t)
            for o in near(c, b.x, b.y, 14, 15):
                h = hits.get(id(o), 0)
                if h < 3 and o.lift < 12:
                    hits[id(o)] = h + 1; pop(c, o.x, o.y + 1, 9, 5 + 2 * co.l, 180 if x0 > me.x else 0)
                    if (h == 1 or i >= len(L) - 2) and not o.big and sum(v > 1 for v in hits.values()) <= kill: o.wreck(1.7)
                    else: o.hit(1.1 * (1 if me.x > o.x else -1), up=.8, stun=22)
            yield
        b.free = False; b.hot = 10
    yield from both(me.play(Key(pose(3, -.28, (-8, -12), (-5, -8), -6, crest=22, feet=((-8, 0), (6, 0))), 3, 0, 'snap'), Key(pose(2, -.2, (-9, -10), (-6, -7), -4, crest=8), 6)), *[go_(b, i) for i, b in enumerate(L)]); co.give = None
    yield from me.settle(9); order = sorted(co.beads, key=lambda b: b.i); co.beads = order
def b_start(level, x=60, order=None, y=74): c, me, co = start(level, x, y, order=order or (('jaw', 'sting', 'float'), ('jaw', 'float', 'sting', 'hook', 'lamp'), ('jaw', 'float', 'sting', 'hook', 'lamp', 'sting', 'jaw'))[level - 1]); garden(c); return c, me, co
def b_light(level):
    c, me, co = b_start(level, (54, 50, 50)[level - 1]); A = Mob(c, 150, 74); B = Mob(c, 184, 80); A.nears(26, .8); C_ = Mob(c, 186, 66) if level > 1 else None
    def g():
        yield from me.stand(4)
        if level == 1: yield from plant(c, [40], 'LIGHT: THROWS THE FIRST ONE AHEAD'); yield from me.stand(18); keys.say('IT STAYS THERE AND BITES WHO COMES'); yield from me.stand(16); B.nears(26, .8); yield from plant(c, [62]); yield from me.stand(16)
        elif level == 2: yield from plant(c, [36], 'LIGHT: THROWS THE FIRST ONE AHEAD'); yield from me.stand(8); B.nears(26, .8); yield from plant(c, [56]); keys.say('EACH STAYS AND DOES ITS TRADE'); yield from me.stand(16); C_.nears(30, .8, -6); yield from plant(c, [76]); yield from me.stand(12)
        else: yield from plant(c, [32, 50], 'LIGHT: THROWS TWO, THEY STAY', dy=(0, 6)); yield from me.stand(6); B.nears(26, .9); yield from plant(c, [68, 86], dy=(-4, 5)); keys.say('EACH STAYS AND DOES ITS TRADE'); yield from me.stand(12); C_.nears(30, .9, -6); yield from me.stand(16)
        yield from tug(c, -1 if level == 1 else 1, 2, 'HELD: THE STICK MAKES THEM ALL HOP')
        if level > 2: yield from tug(c, -1, 1)
        yield from me.stand(6); yield from home(c, 'HEAVY HELD CALLS THEM HOME')
    return whole(c, g())
def b_heavy(level):
    c, me, co = b_start(level, 50); foes = [Mob(c, x, y) for x, y in ((106, 74), (140, 80), (152, 66))[:level]]; foes[0].nears(34, .3)
    for o, g_ in zip(foes[1:], (54, 72)): o.nears(g_, .7, (o.y - 74) * .7)
    def g():
        yield from me.stand(4)
        if level == 1: yield from plant(c, [34], 'LIGHTS PUT THEM OUT THERE'); yield from plant(c, [56])
        elif level == 2: yield from plant(c, [32], 'LIGHTS PUT THEM OUT THERE'); yield from plant(c, [52]); yield from plant(c, [72])
        else: yield from plant(c, [30, 48], 'LIGHTS PUT THEM OUT THERE', dy=(0, 5)); yield from plant(c, [66, 84], dy=(-5, 3))
        yield from me.stand(14); yield from command(c, 'HEAVY: ALL STRIKE AT ONCE'); yield from me.stand((30, 20, 24)[level - 1])
        if level == 3: yield from command(c); yield from me.stand(14)
        yield from home(c, 'HELD: THE STRING FINDS THEM AGAIN', last='LET GO: HOME, THROUGH ALL BETWEEN')
    return whole(c, g())
def shell(c, o):                                     # what fell hangs on the end of the string from now on, its own shell
    co = c.co; b = Bead('shell', 20 + len(co.beads)); q = squash(CRAB('hurt')[0], .72, .8).px; b.shell = ink({(x, y + 5): v for (x, y), v in q.items() if v != 'k' or y < -2}); b.x, b.y, b.up = o.x, o.y, o.high; b.vu = 3; b.vx = -2 * c.me.f; b.R = 6; co.beads.append(b); pop(c, o.x, o.y + 1, 8, 8 + 2 * co.l, -90); o.hidden = True; c.burst('ember', o.x, o.y, 8, 6, 2, lift=1.4, life=14)
def trail(c):                                        # the string drags behind him where he went; what it is swept over is stung
    co, me = c.co, c.me
    def place(i, b):
        p = co.all()[i - 1] if i else None; px, pu, py = (p.x, p.up, p.y) if p else (me.x - me.f * 3, 12 + me.lift, me.y - 1); g = 8 + 3 * (bool(b.shell) or b.kind == 'mother'); dx, dy = b.x - px, (b.y - py) * 2; d = math.hypot(dx, dy) or 1
        if abs(me.vx) + abs(me.vy) < 1 or i == 0: return co.slot(i)
        if abs(me.vx) + abs(me.vy) > 1.6:
            for o in near(c, b.x, b.y, 9, 8):
                if o.stunned < 4 and o.lift < 6: o.hit(-1.2 * me.f, stun=20, up=.8); pop(c, o.x, o.y + 1, 8, 5 + co.l, 0)
        k = max(1, d / g) if d > g else 1; return px + dx / k if d > g else b.x - me.f * .3, 10 + (6 if b.kind == 'mother' else 0) + 3.4 * math.sin(c.t * .16 - i * .8) + max(0, i - 4) * 1.8, py + dy / k / 2 + math.sin(i * 1.3) * .6
    co.place = place
def size_(b, l): return 11 if b.shell else 13 if b.kind == 'mother' else (8.5, 8.5, 7.3)[l - 1]
def chain(c): r = [13]; [r.append(r[-1] + (size_(a, c.co.l) + size_(b, c.co.l)) / 2) for a, b in zip(c.co.all(), c.co.all()[1:])]; return r
def whip(c, line=None, low_=False, key=True, join=False, power=1.0):    # light: a jerk of the neck runs down it, and the end cracks
    co, me, f, l = c.co, c.me, c.me.f, c.co.l; keys.tap('light') if key else 0; keys.say(line) if line else 0; W_ = pose(2, -.18, (-7, -15), (-4, -19), 6, crest=-16) if not low_ else pose(4, .02, (-8, -8), (-5, -6), -6, crest=10); L = co.all(); r = chain(c); n = len(L)
    yield from me.play(Key(W_, 6, how='both')); st = [(b.x, b.up, b.y) for b in L]; D = .5 if n > 6 else .8; T_ = 6; end = math.ceil((n - 1) * D + T_)
    for b in L: b.free = True; b.f = f; b.mute = b is not L[-1]
    hitn = set(); c.go(me.play(Key(pose(3, .3, (13, -8), (12, -5), -8, crest=18, feet=((-6, 0), (8, 0))) if not low_ else pose(3, .1, (14, -7), (9, -4), 10, crest=16, feet=((-7, 0), (6, 0))), 5, 5, 'out')))
    for k in range(end + 1):
        for i, (b, (x, u, y)) in enumerate(zip(L, st)):
            t = clamp((k - i * D) / T_); e = EASE['both'](t); m = min(1, k / 3); a = math.radians(lerp(170, 0, e)); bow = 5 * math.sin(clamp((k - i * D) / T_ + .2) * math.pi)
            if low_: X, U, Y = me.x + f * math.cos(a) * r[i], 7 + bow * .4, me.y + 1 - math.sin(a) * r[i] * .32
            else: X, U, Y = me.x + f * math.cos(a) * r[i], 9 + math.sin(a) * r[i] * (.62 if r[i] < 70 else .48) + bow * .5, me.y + 1
            b.x, b.up, b.y = lerp(x, X, m), max(3, lerp(u, U, m)), lerp(y, Y, m); b.ang = clamp(-70 * (1 - e) * (not low_), -70, 0) if not b.shell else 0
            if t > .8:
                for o in near(c, b.x, b.y, 9, 13):
                    if id(o) not in hitn and i < n - 1 and o.lift < 9: hitn.add(id(o)); o.hit(1 * f, stun=18); pop(c, o.x, o.y + 1, 9, 4 + 1.5 * l, 0)
        if k < end: yield
    tip = L[-1]; X = tip.x + f * 5; c.jolt = 4 + l; pop(c, X, tip.y + 1, tip.up, (9 + 3 * l) * power, 0 if f > 0 else 180); co.mark(X, me.y + 1, 13 + 2 * l); c.burst('turf', X, me.y, 1, 8, 2, lift=1.8, shape='leaf', rest=10, glow=False); yield
    if isinstance(join, Mob): shell(c, join); join = False
    for o in near(c, X, me.y, 17, 14):
        if join and not o.big: shell(c, o); join = False
        else: o.hit(2.6 * f * power, up=1.8, stun=26)
    for i in range(3): [setattr(b, 'up', max(3, b.up - .8)) for b in L]; yield
    for b in co.all(): b.mute = b.free = False; b.op = 0
    yield from me.settle(7)
def fling(c, b, vx, vy=0, vu=1.6, n=16):              # a shell let go flies on and breaks on who it meets
    co = c.co; co.beads.remove(b); x, y, up = b.x, b.y, max(6, b.up); t0 = c.t; seen = []
    def d(sc, t):
        k = t - t0
        if seen or k > n: return
        px, py, pu = x + vx * k, y + vy * k, max(4, up + vu * k - .16 * k * k); q = Cell(b.shell, True); hit_ = [o for o in near(c, px, py, 12, 12) if o.lift < 14]
        for j in (2, 1): sc.put(Cell({(a, e): ('u', 'r', 'y')[co.l - 1] for (a, e) in b.shell if (a + e) % 2 == 0 and (j == 1 or e % 2)}), px - vx * j * 1.1, py, lift=pu, shadow=False, z=.5)
        sc.put(rot(q, 90 * (k // 2 % 4)), px, py, lift=pu, z=1)
        if hit_ or k == n or not 6 < px < 170:
            seen.append(1); pop(c, px, py + 1, pu, 8 + 3 * co.l, 0 if vx > 0 else 180); c.burst('steel', px, py, pu, 5, 2, lift=1.8, shape='shard', rest=10, streak=0, life=18); co.mark(px, py, 12)
            for o in hit_[:1]: o.wreck(1.8, way=.7 * (1 if vx > 0 else -1)) if not o.big else o.hit(5 * (1 if vx > 0 else -1), stun=40, size=1.6)
    c.each.append(d)
def spear(c, n, line=None, last=None):               # light held: it goes stiff, one long spear, and he turns with it; let go, what hung on its end flies off
    co, me, f, l = c.co, c.me, c.me.f, c.co.l; keys.press('light'); keys.say(line) if line else 0; L = co.all(); r = chain(c); st = [(b.x, b.up, b.y) for b in L]; hitn = {}
    for b in L: b.free = True; b.f = f; b.op = 0; b.mute = b is not L[-1]
    for k in range(n + 8):
        m = EASE['both'](clamp(k / 7)); q = clamp((k - 7) / (n - 7)); a = math.radians(30 * math.sin(q * math.tau)); keys.stick(0, 1 if math.cos(q * math.tau) > 0 else -1) if k in (8, 8 + n // 4, 8 + 3 * n // 4) else 0
        if k == n: keys.let('light'); keys.stick(); keys.say(last) if last else 0
        push = 9 * EASE['snap'](clamp((k - n) / 4)) if k >= n else -4 * clamp((k - n + 5) / 5)
        for i, (b, (x, u, y)) in enumerate(zip(L, st)):
            R = r[i] + push; b.x, b.up, b.y = lerp(x, me.x + f * (R * math.cos(a) + 2), m), lerp(u, 11 + math.sin(c.t * .9 + i) * .5, m), lerp(y, me.y + 1 + R * math.sin(a) * .62, m); b.ang = clamp(math.degrees(a) * .7, -30, 30) if not b.shell else 0; b.hot = 2
            if m > .8:
                for o in near(c, b.x, b.y, 9, 7):
                    if hitn.get(id(o), -9) < k - 14 and o.lift < 9: hitn[id(o)] = k; o.hit(1.5 * f, 1.4 * math.cos(q * math.tau), up=1, stun=16); pop(c, o.x, o.y + 1, 9, 5 + 1.5 * l, 0)
        if k == n + 2: [o.wreck(1.7, 8, 1.2 * f) for b in L[2:] for o in near(c, b.x, b.y, 12, 12) if not o.big and not o.hidden]      # the thrust goes through who stands in it
        co.give = (L[0].x, L[0].up); me.p = pose(2, .1 + .012 * push, (13, -11), (10, -8), 3 * math.sin(a), crest=8 + 6 * math.sin(c.t * .5), feet=((-6, 0), (7, 0))); yield
    c.jolt = 5; pop(c, L[-1].x + 6 * f, L[-1].y, L[-1].up, 8 + 3 * l, 0 if f > 0 else 180); [fling(c, b, 5 * f, (j - .5) * .5) for j, b in enumerate([b for b in L if b.shell])]; co.give = None
    yield from wait(3)
    for b in co.all(): b.mute = b.free = False
    yield from me.settle(8)
def noose(c, foes, line=None, join=True, key=True, wreck=False):    # heavy: he turns, it runs round them, closes, draws tight
    co, me, f, l = c.co, c.me, c.me.f, c.co.l; keys.tap('heavy') if key else 0; keys.say(line) if line else 0; L = co.all(); n = len(L); big = any(o.big for o in foes); cx, cy = sum(o.x for o in foes) / len(foes), sum(o.y for o in foes) / len(foes); r0 = max(24, max(abs(o.x - cx) for o in foes) + 15); r1 = 10 + 4 * big + 1.1 * max(0, n - 6); st = [(b.x, b.up, b.y) for b in L]
    yield from me.play(Key(pose(2, -.14, (-7, -17), (-3, -20), 6, crest=-14), 5, how='both'))
    for b in L: b.free = True
    for i, b in enumerate(L): b.mute = i % 4 > 0
    N_ = 13; c.go(me.play(Key(pose(2, .24, (14, -13), (13, -9), -5, crest=14), 5, 2, 'out')))
    def ring(k, r, up=9, turns=1.0):
        for i, (b, (x, u, y)) in enumerate(zip(L, st)):
            m = clamp((k - i * .5) / 5); a = math.pi + (k - i * .5) * .33 - i * math.tau * turns / n * .55; X, Y = cx + math.cos(a) * r, cy + math.sin(a) * r * .42; b.x, b.y, b.up = lerp(x, X, m), lerp(y, Y, m), lerp(u, up + (i * 2.2 if big else 0), m) + 5 * math.sin(m * math.pi); b.ang = 0; b.f = 1 if math.sin(a) < 0 else -1; b.op = 30 if b.kind == 'jaw' else 0
    for k in range(N_): ring(k, r0); c.co.mark(L[0].x, L[0].y, 7, 26) if k % 3 == 0 else 0; c.co.give = (L[-1].x, L[-1].up); yield
    for o in foes: o.held_ = o.grip = True; o.stunned = 60
    xs = [(o.x, o.y) for o in foes]
    c.go(me.play(Key(pose(4, -.3, (-8, -10), (-6, -7), -8, crest=22, feet=((-8, 0), (6, 0))), 4, -3, 'snap')))
    for k in range(6):
        t = EASE['into']((k + 1) / 6); ring(N_ + k * 1.8, lerp(r0, r1, t))
        for j, (o, (x, y)) in enumerate(zip(foes, xs)): o.x, o.y = lerp(x, cx + (j - (len(foes) - 1) / 2) * 9, t), lerp(y, cy + (j % 2) * 2 - 1, t); o.sq = 1 + .12 * t * (not o.big); o.lean = .1 * math.sin(k * 2)
        yield
    c.jolt = 6; c.stop = 2; pop(c, cx, cy + 2, 10, 11 + 3 * l, -90); co.mark(cx, cy, 20); yield from wait(2)
    if big:                                          # too heavy to crush: it pulls it off its feet
        for i in range(12): t = EASE['hang']((i + 1) / 12); ring(N_ + 11 + i * .4, r1); [setattr(o, 'lean', -.42 * f * t) or setattr(o, 'sq', 1 - .3 * t) for o in foes]; me.p = pose(4 + math.sin(i * 1.5), -.3 - .1 * t, (-9, -10 + 3 * t), (-7, -7 + 3 * t), -8, crest=22, feet=((-9, 0), (6, 0))); yield
        c.thud(cx, cy, 1.3); c.jolt = 7
    for o in foes:
        o.held_ = o.grip = False; o.sq = 1 if not o.big else .72; o.stunned = 70 if o.big else 0
        if not o.big: (shell(c, o) if join and not wreck else o.wreck(1.7))
    for b in co.all(): b.mute = b.free = False; b.op = 0
    yield from me.settle(5)
def let_all(c, line=None, last=None, n=34, fin=False):          # heavy held: it whirls round him faster and wider; let go, all it gathered flies out, each its own way
    co, me, f, l = c.co, c.me, c.me.f, c.co.l; keys.press('heavy', 3); keys.say(line) if line else 0; L = co.all(); st = [(b.x, b.up, b.y) for b in L]; ph = 0; m_ = len(L); hitn = {}
    for i, b in enumerate(L): b.free = True; b.op = 0; b.mute = i % 4 > 0
    for k in range(n):
        q = k / n; ph += .1 + .34 * q; r = 21 + 13 * q + (l == 3) * 4; keys.stage(1 + int(q * 3)) if k % (n // 3) == 0 and k // (n // 3) < 3 else 0
        for i, (b, (x, u, y)) in enumerate(zip(L, st)):
            m = EASE['both'](clamp(k / 9)); a = ph + math.pi - i * math.tau / max(6, m_); b.x, b.y, b.up = lerp(x, me.x + math.cos(a) * r, m), lerp(y, me.y + math.sin(a) * r * .4, m), lerp(u, 11 + 2 * math.sin(a * 2), m); b.f = 1 if math.sin(a) < 0 else -1; b.ang = 0
            for o in near(c, b.x, b.y, 8, 7):
                if hitn.get(id(o), -9) < k - 12 and o.lift < 9: hitn[id(o)] = k; o.hit(1.6 * (1 if o.x > me.x else -1), stun=12); pop(c, o.x, o.y + 1, 9, 5 + l, 0)
        me.p = pose(1 - 2 * q, .12 * math.sin(ph), (9 + 3 * math.cos(ph), -18 - 5 * q), (4 + 4 * math.sin(ph), -20 - 4 * q), 7 * math.sin(ph), crest=20 * math.sin(ph)); yield
        if k % 5 == 2: a = ph; co.mark(me.x + math.cos(a) * r, me.y + math.sin(a) * r * .4, 9, 24)
    keys.let('heavy'); keys.say(last) if last else 0; S_ = [b for b in L if b.shell]; c.jolt = 7
    for j, b in enumerate(S_): a = (0, 180, 14, 166, -14, 194)[j % 6]; b.x, b.y = me.x + 18 * cosd(a), me.y + 8 * sind(a); fling(c, b, 5.2 * cosd(a), 2.2 * sind(a), 1.4)
    c.go(me.play(Key(pose(2, 0, (13, -16), (-11, -16), 0, crest=-16, feet=((-7, 0), (7, 0))), 3, 0, 'snap'))); Q = [b for b in L if not b.shell]
    for k in range(5):
        for i, b in enumerate(Q): a = ph + math.pi - i * math.tau / len(Q); r_ = r + 13 * EASE['out']((k + 1) / 5); b.x, b.y = me.x + math.cos(a) * r_, me.y + math.sin(a) * r_ * .42
        if k == 1 and fin: [o.wreck(1.8, 12, 1 if o.x > me.x else -1) for o in near(c, me.x, me.y, r + 24, 18)]
        yield
    yield from wait(2)
    for b in co.all(): b.mute = b.free = False
    yield from me.settle(10)
def come(c, o, line=None, low_=False):               # the next one walks to where the end cracks, and is caught by it
    o.stunned = 0; o.nears(chain(c)[-1] + 8, 1.9); yield from until(c, o, chain(c)[-1] + 11, 34); o.held_ = True; yield from whip(c, line, low_, join=o); o.held_ = False
def c_light(level):
    c, me, co = start(level, (56, 48, 44)[level - 1], 76); A = Mob(c, (96, 104, 116)[level - 1], 76); B = Mob(c, 176, 82); A.way = None; C_ = Mob(c, 190, 70) if level > 1 else None
    def g():
        yield from me.stand(4); trail(c); yield from whip(c, 'LIGHT: A WAVE, THE END CRACKS', low_=level == 3); yield from me.stand(6 if level < 3 else 1); B.life = 2 if level < 3 else 4
        if level > 1: C_.life = 2
        if level == 2: A.nears(chain(c)[-1] + 4, 1.4); yield from me.stand(3); yield from whip(c, low_=True); yield from me.stand(2)
        yield from come(c, A, 'WHAT FALLS HANGS ON: IT IS LONGER'); B.nears(chain(c)[-1] - (4 if level < 3 else 14), 1.6); yield from me.stand(10 if level < 3 else 4)
        if level == 3: yield from come(c, C_, 'LONGER: IT REACHES THE NEXT ONE'); yield from me.stand(4)
        elif level == 2: C_.nears(chain(c)[-1] + 2, 1.6, -5); yield from me.stand(4)
        yield from spear(c, (46, 36, 30)[level - 1], 'HELD: IT GOES STIFF AND SWEEPS', 'LET GO: THE SHELL FLIES OFF THE END'); co.place = None; yield from me.stand(8)
    return whole(c, g())
def c_heavy(level):
    c, me, co = start(level, (56, 60, 66)[level - 1], 76); foes = [Mob(c, x, y) for x, y in ((104, 74), (124, 80), (112, 66))[:level]]; late_ = [Mob(c, x, y) for x, y in ((184, 78), (-10, 74), (192, 70))[:level]]
    def g():
        yield from me.stand(4); trail(c); yield from whip(c, 'LIGHT STUNS THEM'); yield from me.stand(5); yield from noose(c, foes, 'HEAVY: IT CLOSES ROUND THEM'); keys.say('WHO WAS IN IT HANGS ON THE STRING')
        for o in late_: o.nears((40, 46, 52)[level - 1], 1.5)
        yield from go(c, 14); yield from me.stand(12); yield from let_all(c, 'HELD: IT WHIRLS, FASTER, WIDER', 'LET GO: THE SHELLS FLY AT THE REST', (36, 40, 46)[level - 1]); co.place = None; yield from me.stand(12)
    return whole(c, g())
def a_heavy(level):
    c, me, co = start(level, (56, 54, 52)[level - 1], 74, order=(('jaw', 'sting', 'float'), ('float', 'sting', 'jaw', 'lamp', 'hook'), ('float', 'lamp', 'hook', 'jaw', 'sting', 'jaw', 'sting'))[level - 1])
    foes = [Mob(c, x, y) for x, y in ((92, 74), (112, 80), (132, 68))[:level]]; D = Mob(c, 186, 76) if level < 3 else None; foes[0].nears(26, .4)
    def g():
        yield from me.stand(4)
        if level == 3: yield from light(c, 'WHO STRUCK COMES BACK FAT', 2)
        else:
            yield from light(c, 'WHO STRUCK COMES BACK FAT')
            if level == 2: yield from light(c)
        yield from me.stand(8); yield from huge(c, 'HEAVY: ALL GO INTO THE FIRST', reach=60 if level < 3 else 76); yield from me.stand(6)
        E_ = D if level < 3 else sorted(foes, key=lambda o: abs(o.x - me.x))[1]; D.nears(30, 2.2) if level < 3 else 0
        for _ in range(24 if level < 3 else 0):
            if abs(D.x - me.x) < 40: break
            yield
        yield from line_up(c, E_, 'HELD: THE WHOLE LINE ON ONE'); yield from me.stand(8)
    return whole(c, g())
def leap(c, dx): c.co.leap = True; yield from c.me.dash(dx); c.co.leap = False
def hurt(c, o=None):                                 # a blow taken; what hung last on the string is torn off and lost
    me, co = c.me, c.co; f = me.f; S_ = [b for b in co.beads if b.shell]
    if o: o.x += -f * 0; o.lv += .16 * (1 if me.x > o.x else -1)
    if S_: fling(c, S_[-1], -3.5 * f, 1.2, 2.2, 12)
    me.flash = 2; H = pose(1, -.32, (5, -18), (9, -14), -14, (-2, 1), crest=20); c.jolt = 4; c.burst('spark', me.x + 8 * f, me.y + 2, 14, 6, 2.4, 180 if f > 0 else 0, 90, life=12); yield from me.play(Key(H, 2, -6, 'snap'), Key(H, 4, -3)); yield from me.settle(6)
def pay(o, n, g):                                    # what was worked open breaks on the n-th blow from here
    o.life = o.hits + n; yield from g
def until(c, o, d, most=40):
    for _ in range(most):
        if abs(o.x - c.me.x) <= d: return
        yield
def a_big(level):
    c, me, co = start(level, 58, 74, order=('hook', 'lamp', 'float', 'sting', 'jaw')); G = Mob(c, 112, 74, True); G.nears(34, .7)
    def g():
        yield from me.stand(8); yield from until(c, G, 42); yield from light(c, 'TOO BIG TO DRAG: THE HOOK HOLDS IT'); G.held_ = True; yield from me.stand(6); yield from light(c, 'THE LAMP BLINDS IT'); yield from me.stand(8)
        keys.tap('light'); keys.say('THE FLOAT LIFTS ITS FRONT'); yield from both(light(c, key=False, end=False), after(10, tip(G))); yield from me.settle(5); keys.say('AND THE STING GOES UNDER'); yield from light(c, key=True); yield from me.stand(8); G.tiltn = 0
        yield from pay(G, 1, huge(c, 'IN THIS ORDER IT IS OPEN: HEAVY')); yield from me.stand(18)
    def tip(o): o.tilt = .42; o.tiltn = 62; o.stunned = 80; yield
    return whole(c, g())
def b_big(level):
    c, me, co = b_start(level, 48, ('sting', 'jaw', 'hook', 'float', 'lamp')); G = Mob(c, 146, 76, True); G.nears(24, .9)
    def g():
        yield from me.stand(4); yield from plant(c, [80], 'LAY THEM IN ITS WAY'); yield from plant(c, [58]); yield from plant(c, [38]); keys.say('EVERY STEP COSTS IT SOMETHING'); yield from me.stand(18)
        yield from command(c, 'HEAVY: ALL AT ONCE, IT STANDS'); yield from me.stand(10); yield from pay(G, 2, home(c, 'HELD: HOME, STRAIGHT THROUGH IT')); yield from me.stand(16)
    return whole(c, g())
def c_big(level):
    c, me, co = start(level, 58, 76); G = Mob(c, 122, 76, True); G.nears(44, .7); trail(c)
    def g():
        yield from me.stand(6); yield from until(c, G, 56); yield from whip(c, 'LIGHT: IT ONLY SHAKES ITSELF'); yield from me.stand(12); yield from noose(c, [G], 'HEAVY: WOUND ROUND IT, TWICE'); keys.say('IT IS PULLED DOWN AND LIES OPEN'); G.lean = -.42; G.tilt, G.tiltn = -.42, 60; yield from me.stand(5)
        yield from whip(c, low_=True); yield from me.stand(4); yield from pay(G, 2, whip(c, 'NOW EVERY CRACK GOES IN', power=1.3)); co.place = None; yield from me.stand(16)
    return whole(c, g())
def a_fight(level):
    c, me, co = start(level, 76, 74, order=('sting', 'jaw', 'float', 'hook', 'sting', 'jaw', 'lamp')); A = Mob(c, 122, 74); B = Mob(c, 14, 78); B.nears(27, .9); B.life = 1; D = Mob(c, 184, 80); D.nears(48, .7, 5); G = Mob(c, 214, 74, True)
    def g():
        yield from me.stand(4); yield from light(c, 'LIGHTS: TWO TRADES A PRESS', 2); me.dir = 'left'; keys.stick(-1); yield; keys.stick(); yield from light(c, 'BEHIND HIM: THE NEXT ONE LIFTS', 1, end=False); yield from me.settle(4); me.dir = 'right'; A.nears(34, 1); G.nears(62, 1.7)
        yield from huge(c, 'HEAVY: THE HOOK, ALL BEHIND IT', end=False); keys.say('LIGHT HELD: STING AND JAW WORK ON'); yield from work(c, 14); [o.wreck(1.7, 8) for o in near(c, me.x + 30, me.y, 30, 14) if not o.big]; G.nears(28, 2.4)
        yield from until(c, G, 31); yield from hurt(c, G); keys.stick(-1); keys.say('A BLOW TAKEN. HIS LEAP'); yield from leap(c, -32); keys.stick(1); me.dir = 'right'; G.nears(32, 2); yield from until(c, G, 40); keys.stick(); yield from pay(G, 1, line_up(c, G, 'HEAVY HELD: ALL SEVEN ON ONE'))
    return whole(c, g())
def b_fight(level):
    c, me, co = b_start(level, 84); A = Mob(c, 150, 74); A.nears(24, .7); B = Mob(c, 4, 78); B.nears(24, .7); D = Mob(c, -34, 84); G = Mob(c, -16, 72, True); A.life = 3; B.life, D.life = 4, 3
    def g():
        yield from me.stand(2); yield from plant(c, [28, 48], 'HE LAYS THEM OUT ON THIS SIDE', dy=(0, 5)); me.dir = 'left'; keys.stick(-1); yield; keys.stick(); yield from plant(c, [30, 50], 'AND ON THAT SIDE', dy=(0, 5)); D.nears(40, 1.2, 6); G.nears(26, .7); yield from me.stand(12)
        yield from command(c, 'HEAVY: ALL STRIKE AT ONCE'); me.dir = 'right'; yield from tug(c, 1, 1, 'HELD: THEY HOP TO WHO IS LEFT'); keys.stick(1); keys.say('HIS LEAP, OVER HIS OWN LINE'); yield from leap(c, 50); me.dir = 'left'; keys.stick(-1); yield; keys.stick()
        yield from pay(G, 2, home(c, 'HEAVY HELD: THE STRING FINDS THEM', last='AND HOME, THROUGH ALL OF THEM'))
    return whole(c, g())
def c_fight(level):
    c, me, co = start(level, 80, 76); A = Mob(c, 148, 76); A.nears(66, .6); B = Mob(c, 2, 80); B.nears(50, .6); D = Mob(c, 188, 72); E_ = Mob(c, -10, 72); G = Mob(c, 200, 78, True); trail(c)
    def g():
        yield; yield from whip(c, 'LIGHT: THE END CRACKS, IT HANGS ON', join=True); me.dir = 'left'; keys.stick(-1); yield; keys.stick(); yield from whip(c, low_=True, join=True); E_.nears(36, 1.4); D.nears(48, 1.8); G.nears(84, 1.2); keys.say('HIS WALK IS A WEAPON TOO')
        keys.stick(-1); yield from leap(c, -30); keys.stick(); me.dir = 'right'; yield from noose(c, [E_] if E_.x > me.x else [D], 'HEAVY: ROUND IT, AND TIGHT')
        G.nears(28, 2.6); yield from until(c, G, 31); yield from hurt(c, G); keys.say('A BLOW TEARS THE LAST SHELL OFF'); yield from let_all(c, 'HEAVY HELD: ROUND AND ROUND', 'LET GO: ALL HE GATHERED', 34, True); co.place = None
    return whole(c, g())
SCENES = dict(arms=arms, a_light=a_light, a_heavy=a_heavy, b_light=b_light, b_heavy=b_heavy, c_light=c_light, c_heavy=c_heavy, a_big=a_big, b_big=b_big, c_big=c_big, a_fight=a_fight, b_fight=b_fight, c_fight=c_fight); LEVELS = {'a_big': (2,), 'b_big': (2,), 'c_big': (2,), 'a_fight': (3,), 'b_fight': (3,), 'c_fight': (3,)}
