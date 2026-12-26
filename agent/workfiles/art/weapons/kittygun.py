# kittygun.py: the cat held like a rifle at three levels (black tom, ginger, snow kitten) and three things added to its light: a too close, b hackles, c its shadow
# the cats are the game's own cells to the px (row 78 of the sheet: aim fire kick leap rake); ears, tail, coat and paws are laid round them. a round is 3 ticks, a frame here 2
from arms import *
import keys
from show import halves
SAFE = f'{HERE}/../kittygun'
COAT = {1: ('b', 'n', 'k'), 2: ('s', 'o', 'u'), 3: ('W', 'W', 'y')}                             # light, body, shade
CELL = dict(aim=0, fire=1, kick=2, leap=3, rake=4)
FLASH = {1: dict(down=(14, 25), up=(18, 9), right=(28, 22), left=(3, 21)), 2: dict(down=(13, 26), up=(18, 9), right=(26, 22), left=(5, 21)), 3: dict(down=(13, 24), up=(18, 9), right=(25, 22), left=(6, 21))}
KICK = dict(down=(0, -3), up=(0, -2), right=(-1, -2), left=(1, -2))
ROUNDS = {1: (3, 3, 5), 2: (4, 4, 7), 3: (5, 5, 9)}
WAY = dict(right=(1, 0), left=(-1, 0), up=(0, -1), down=(0, 1))
def fx(c, n, fn, wait=0): t0 = c.t + wait; c.each.append(lambda sc, t: fn(sc, t - t0) if 0 <= t - t0 < n else None)
def later(c, n, fn):
    def g():
        for _ in range(n): yield
        fn()
    c.go(g())
def flip(px, f): return px if f > 0 else {(-1 - x, y): v for (x, y), v in px.items()}
CUES = []
def cue(c, word): CUES.append((len(c.sc.frames), word))
@functools.lru_cache(maxsize=None)
def cell(l, d, name):
    tx = (0, 40, 80)[l - 1] + D4.index(d) * 10 + CELL[name] * 2; q = SHEET.crop((tx * 16, 78 * 16, tx * 16 + 32, 78 * 16 + 32)).load(); return {(x - 16, y - 30): BACK[q[x, y][:3]] for x in range(32) for y in range(32) if q[x, y][3]}
@functools.lru_cache(maxsize=None)
def drawn(name):                                        # the game's own flash and rounds: cells of 16
    L = [r.replace(' ', '') for r in open(f'{SAFE}/{name}.txt') if r.strip() and r[0] != '#']; return [{(x, y): L[y][i * 16 + x] for y in range(16) for x in range(16) if L[y][i * 16 + x] != '.'} for i in range(len(L[0]) // 16)]
# ---- the cat
def tail(l, t, lash, brush, low=0):                     # over his arm and down along his coat, the tip flicks out behind, always open: thin, or a bottle brush. right facing
    L, M, D = COAT[l]; n = (12, 12, 9)[l - 1]; px = {}; x, y = (2, 2, 3)[l - 1], (-7, -7, -6.6)[l - 1] + low; wag = math.sin(t * (.13 + .4 * lash)) * (.5 + .5 * lash)
    for i in range(n * 2):
        k = i / (n * 2 - 1); a = (lerp(104, 150, k / .6) if k < .6 else lerp(150, 236, (k - .6) / .4)) + 34 * wag * k; x += math.cos(math.radians(a)) * .5; y = min(0, y + math.sin(math.radians(a)) * .5)
        w = .5 + brush * (.4 + 1.5 * math.sin(k * 2.7)) * (1 if i % 4 < 2 else .6); tone = (M, D)[i // 4 % 2] if l == 2 else M if k < .8 else L
        for u in range(-3, 4):
            for v in range(-3, 4):
                if u * u + v * v <= w * w + .1: px[round(x + u), round(y + v)] = L if u + v < 0 and brush > .3 else tone
    return {q: v for q, v in px.items() if q[1] <= 2}
def coat(base, l, k, f, t, cx=None):                    # the coat on end round its own cell: k 0 smooth to 1; spikes of two lengths, none before the mouth
    if k < .05: return {}
    L, M, D = COAT[l]; xs = [x for x, _ in base]; ys = [y for _, y in base]; cx, cy = (min(xs) + max(xs)) / 2 - f * (1.5, .5, 0)[l - 1], (min(ys) + max(ys)) / 2 + .5; out = {}; R = {}; long = (3.4, 4.2, 6.4)[l - 1] * k
    for (x, y) in base: a = round(math.degrees(math.atan2(y - cy, x - cx)) / 12); R[a % 30] = max(R.get(a % 30, 0), math.hypot(x - cx, y - cy))
    for x in range(-22, 23):
        for y in range(-26, 5):
            a = math.degrees(math.atan2(y - cy, x - cx)); d = math.hypot(x - cx, y - cy); i = a / 12; b = max(R.get(math.floor(i) % 30, 3), R.get(math.ceil(i) % 30, 3)); ahead_ = math.cos(math.radians(a)) * f; saw = abs((a / (24 if l != 3 else 20) + t // 3 * .5) % 1 - .5) * 2
            up = max(0, -math.sin(math.radians(a))); s = long * (.35 + .65 * saw) * (1 if -.35 < ahead_ < .72 else .3 if ahead_ > 0 else .35) * ((.25 + .95 * up) if l == 1 else 1)
            if d <= b + s and y <= 1 and (f == 0 or x * f > (4 if y < -11 else 0)): out[x, y] = (L if (x - cx) * -.5 + (y - cy) * -.85 > d * .15 or saw > .8 and d > b + s * .5 else D if y > cy + b * .55 and l != 1 else M)
    return out
def limb(l, x, y, ang, r, claws=True, wide=0):           # a paw out: shoulder at x, y, r long, toes and three claws. right facing
    L, M, D = COAT[l]; W = (1.5, 1.3, 1.1)[l - 1] + wide
    def fn(u, v):
        if 0 <= u <= r and abs(v) <= W + (.7 if u > r - 3 else 0): return L if v < -.4 else (D if l == 2 and int(u) % 4 == 2 else M)
    px = ink(shape(fn, ang, (r + 1, 4))); a = math.radians(ang)
    if claws:
        for v in (-2, 0, 2):
            for u in range(1, 4): px[round(math.cos(a) * (r + u) - math.sin(a) * (v + u * .3)), round(math.sin(a) * (r + u) + math.cos(a) * (v + u * .3))] = 'W'
    return {(p + round(x), q + round(y)): v for (p, q), v in px.items()}
class Cat:
    """l; name the cell shown; dx dy off its place (dx ahead); fur 0..1; ears 0 up 1 back; lash 0..1 how hard the tail beats; paws [(ang, r)]; out: not in his arms"""
    reach = 14
    def __init__(s, l): s.l = l; s.name, s.dx, s.dy, s.fur, s.ears, s.lash, s.paws, s.out, s.t = 'aim', 0, 0, 0, 0, 0, [], False, 0; s.want = 0; s.lick = 0; s.shut = 0; s.brush = 0; s.back = 0
    def live(s, h): s.t += 1; s.fur += (s.want - s.fur) * .34; s.dx *= .6; s.dy *= .6; s.brush += (max(s.fur, s.lash * .35) - s.brush) * .4
    def nudge(s, h):
        n, i = h.frame_(); st = [(0, 0), (0, 1), (0, 0)] * 2
        if n == 'cat_idle': return (0, (0, 1)[i])
        if n == 'cat_move': return st[i]
        if n == 'cat_run': return ([(1, 2), (1, 1), (0, -1)] * 2)[i] if h.dir in ('right', 'left') else ([(0, 2), (0, 1), (0, -1)] * 2)[i]
        if n == 'roll': return (0, (3, -4, -8, -11, -12, -11, -8, -4, 0)[i])
        return (0, 1) if n == 'hurt' else (0, 0)
    def body(s, d, f):                                  # its cell with ears, eyes, coat; f 1 right
        b = dict(cell(s.l, d, s.name)); side = d in ('right', 'left')
        if side and s.name in ('aim', 'fire', 'kick') and s.ears > .5:      # ears laid back: the tip goes, a dark flat stroke lies on the neck
            top = min(y for _, y in b); ear = [q for q in b if q[1] < top + 2]; x0 = round(sum(x for x, _ in ear) / len(ear)); [b.pop(q) for q in ear]
            for x in [x for x, y in b if y == top + 2]: b[x, top + 2] = 'k'
            for i, (u, v) in enumerate(((-1, 2), (-2, 2), (-3, 1), (-4, 1))): b[x0 + u * f, top + v] = COAT[s.l][0] if i < 3 else 'k'; b.setdefault((x0 + u * f, top + v - 1), 'k'); b.setdefault((x0 + u * f, top + v + 1), COAT[s.l][1])
        if s.shut > 0 or s.t % 70 in (30, 31, 32): b = {q: (COAT[s.l][2] if v in 'l' else v) for q, v in b.items()}
        return b
    def px(s, d, f, move=(0, 0)):
        b = s.body(d, f); side = d in ('right', 'left'); o = {}; F = coat(b, s.l, s.fur, f if side else 0, s.t)
        if side and s.name in ('aim', 'fire', 'kick'): o.update(ink(flip(tail(s.l, s.t, s.lash, s.brush), f)))
        o.update(ink(F)); o.update(b)
        if s.l == 1 and side: o.update({q: 'b' for q in F if F[q] == 'b' and q not in b})
        for a, r in s.paws: o.update(flip(limb(s.l, (6, 6, 5)[s.l - 1], (-7, -7, -7)[s.l - 1], a, r), f) if side else limb(s.l, 2 if d == 'up' else -2, -16 if d == 'up' else -5, a, r))
        mx, my = move; return {(x + mx, y + my): v for (x, y), v in o.items()}
    def draw(s, h, at, ang):
        if s.out or h.act == 'roll' and 0 < h.i < 8: return {}              # he rolls round it: never on his hood
        n = s.nudge(h); f = h.f; side = h.dir in ('right', 'left'); nm = s.name
        if h.act == 'hurt': s.name = 'kick'
        o = s.px(h.dir, f, (round(n[0] * f + (s.dx * f if side else 0)), round(n[1] + s.dy + (s.dx * WAY[h.dir][1] * .6 if not side else 0)))); s.name = nm; return o
class Him(Hero):
    """him with the cat in his arms, always"""
    def __init__(s, c, x, y, level, dir='right'): super().__init__(c, x, y, level, dir); s.l = level; s.cat = s.weapon = Cat(level); s.held = True; s.act = 'cat_idle'; s.vis = 0
    def tick(s):
        super().tick()
        if s.act == 'cat_idle': s.i = s.t // 20 % 2
    def stand(s, n, dir=None):
        s.dir = dir or s.dir; s.act, s.i, s.held = 'cat_idle', 0, True
        for _ in range(n): yield
    def go(s, dx=0, dy=0, run=False, face=None, v=None):
        v = v or (3.5 if run else 2); s.toward(s.x + dx, s.y + dy) if not face else setattr(s, 'dir', face); n = max(1, round(math.hypot(dx, dy) / v)); s.held = True
        for k in range(n):
            s.act = 'cat_run' if run else 'cat_move'; s.x += dx / n; s.y += dy / n; s.i = k * (5 if run else 4) // 12 % 6
            if run and k % 7 == 0: s.c.dust(s.x - 5 * s.f, s.y, 4, s.f)
            yield
        s.act, s.i = 'cat_idle', 0
    def roll(s, dx=60, n=14): yield from super().roll(dx, n); s.held = True; s.act = 'cat_idle'
    def draw(s, sc):
        if s.act == 'roll': s.held = True
        super().draw(sc)
    def pose(s, i, n=1, clip='cat_aim'):
        s.act, s.i, s.held = clip, i, True
        for _ in range(n): yield
    def mouth(s):                                       # off his ground point: x, y on the screen
        q = FLASH[s.l][s.dir]; k = KICK[s.dir] if s.cat.name == 'kick' else (0, 0); return q[0] - 16 + k[0] + round(s.cat.dx * WAY[s.dir][0]), q[1] - 30 + k[1] + round(s.cat.dy)
# ---- what he loves: rounds, flash, plume, embers
class Round:
    def __init__(s, h, kind='bullet', turn=0, speed=12, far_=96, hot=None):
        m = h.mouth(); s.c, s.h, s.kind = h.c, h, kind; w = WAY[h.dir]; a = math.radians(turn); s.vx, s.vy = (w[0] * math.cos(a) - w[1] * math.sin(a)) * speed, (w[0] * math.sin(a) + w[1] * math.cos(a)) * speed; s.dir = h.dir
        s.up = 8; s.x, s.y = h.x + m[0], (h.y if w[0] else h.y + m[1] + s.up + (6 if w[1] < 0 else 0)); s.far = far_; s.gone = False; s.t = 0; s.x -= s.vx * .5; s.y -= s.vy * .5; s.on = {}
        q = drawn(kind)[{0: 4, -1: 0, 1: 8}[w[1]]]; s.px = {((x - 8) * (w[0] or 1), y - 8): v for (x, y), v in q.items()}; h.c.shots.append(s)
    def tick(s):
        if s.gone: return
        s.t += 1; x0, y0 = s.x, s.y; s.x += s.vx; s.y += s.vy; s.far -= math.hypot(s.vx, s.vy)
        for f in sorted(s.c.foes, key=lambda f: abs(f.x - x0) + abs(f.y - y0)):
            if f.hidden or f in s.on or f.lift > 16: continue
            if (min(x0, s.x) - f.w * .55 <= f.x <= max(x0, s.x) + f.w * .55 and abs(f.y - (s.y + s.vy * 0)) <= 9) if s.vx * s.vx > s.vy * s.vy else (abs(f.x - s.x) <= 9 and min(y0, s.y) - 6 <= f.y <= max(y0, s.y) + 6): s.strike(f); return
        if s.far <= 0: s.gone = True
        if s.kind != 'pellet' or s.t % 2: s.c.bit(s.x - s.vx * random.random(), s.y + random.uniform(-1, 1), s.up, s.vx * .06, random.uniform(-.2, .2), .3, .16, 16, 'soor', shape='flake')
    def strike(s, f):
        s.gone = True; w = 1 if s.vx >= 0 else -1; k = dict(bullet=.5, pellet=.7, slug=2.6)[s.kind]; x = f.x - f.w * .5 * w if s.dir in ('right', 'left') else s.x; up = max(4, min(f.high + 3, 8)); v = 1 if s.dir in ('right', 'left') else 0
        f.hit(k * w * v, k * .5 * (0 if v else WAY[s.dir][1]), 1.6 if s.kind == 'slug' else 0, 14 if s.kind == 'slug' else 6, scrap=False); f.flash = 1 if f.hits % 2 or s.kind == 'slug' else 0; f.stunned = 0 if (f.big or getattr(f, 'hard', 0)) and s.kind == 'bullet' else f.stunned; f.vx *= not getattr(f, 'hard', 0); s.c.burst('spark', x, f.y + 1, up, 4 if s.kind != 'slug' else 14, 2.4, 180 if w > 0 else 0, 120, lift=1.2, life=11); s.c.burst('steel', x, f.y + 1, up, 1 if s.kind != 'slug' else 5, 1.4, 180 if w > 0 else 0, 100, lift=2, shape='shard', rest=20, streak=0, life=18)
        star = {(a, b): 'W' if abs(a) + abs(b) < 3 else 's' for a in range(-4, 5) for b in range(-4, 5) if a * b == 0 and abs(a + b) < 5 or abs(a) == abs(b) and abs(a) < 3}; fx(s.c, 2, lambda sc, k: sc.put(Cell(ink(star) if k == 0 else {q: 's' for q in star if abs(q[0]) + abs(q[1]) < 3}, True), x, f.y + 2, lift=up, shadow=False, z=6)); s.h.landed and s.h.landed(f, 9 if s.kind == 'slug' else 1)
    def draw(s, sc):
        if not s.gone and s.t: sc.put(Cell(s.px, True), s.x, s.y, lift=s.up, shadow=False, z=4)
Him.landed = None
def spit(h, kind='burst', lit=0):                      # the flash before the mouth, as the game has it; no smoke, it has none
    c = h.c; m = h.mouth(); d = h.dir; w = WAY[d]; x, y = h.x + m[0], h.y; Q = drawn(kind + '_flash'); ux = 1 if w[0] >= 0 else -1
    def cell_(i):
        q = Q[i]
        if w[0]: return {((a - 1) * ux, b - 8): v for (a, b), v in q.items()}
        return {(b - 8, (a - 1) * w[1]): v for (a, b), v in q.items()}
    up = -m[1]; fx(c, len(Q), lambda sc, k: sc.put(Cell(cell_(k), True), x, y, lift=up, shadow=False, z=.7 if d != 'up' else .45)); lit and c.lit(h.x + w[0] * 22, h.y + (4 if w[0] else w[1] * 20), lit, 2)
    c.burst('ember', x + w[0] * 6, y + (0 if w[0] else w[1] * 4), up, 2 if kind == 'burst' else 9, 2.6, 0 if ux > 0 and w[0] else 180 if w[0] else w[1] * 90, 60, lift=.6, life=12)
# ---- what it loses: bones, tufts, down
def bones(t): return {(x - 4, y - 2): v for y, r in enumerate(t.split('/')) for x, v in enumerate(r) if v != '.'}
BONES = (bones('.....W.W./WW.W.W.WW/WkWyWyWy./WW.y.y.yW/.....y...'), bones('.W...W/WWyyyWW/.WyyyW/.y...y'))
class Bone(Piece):                                      # it lies flat the moment it is down, then goes
    def draw(s, sc):
        if s.down and not s.flat_: s.spin = 0; s.flat_ = True
        super().draw(sc)
    flat_ = False
def bone(h, k=None, vx=None, up=9):                     # the tom's spent rounds, three at the most: a little fish, a little bone, thrown out like brass
    if sum(isinstance(p, Bone) and p.lie <= p.rest for p in h.c.pieces) >= 3: return
    f = h.f; k = random.randrange(2) if k is None else k; p = Bone(ink(BONES[k]), h.x + 4 * f, h.y + random.uniform(3, 7), up, (vx if vx is not None else random.uniform(.6, 1.6)) * f, random.uniform(-.3, .8), random.uniform(1.8, 2.8), spin=.18, rest=12, bounce=0); h.c.pieces.append(p)
class Tuft:                                             # a tuft of its coat: thrown out, held by the air, sinks swaying, lies, goes
    SH = {1: ((0, 0, 0), (1, 0, 0), (1, 1, 1), (2, -1, 0), (0, 1, 1)), 2: ((0, 0, 0), (1, 0, 0), (2, 0, 1), (1, 1, 1), (0, -1, 0), (-1, 0, 1)), 3: ((0, 0, 0), (1, 0, 0), (2, -1, 0), (1, 1, 1), (-1, 1, 1), (3, -1, 1), (3, -2, 0))}
    def __init__(s, c, l, x, y, up, vx, vy, vu, rest=9): s.c, s.l, s.x, s.y, s.up, s.vx, s.vy, s.vu, s.rest = c, l, x, y, up, vx, vy, vu, rest; s.t = s.lie = 0; s.down = False; s.p = random.random() * 6; s.k = random.randrange(4); s.n = random.randrange(4, 8)
    def step(s):
        s.t += 1
        if s.down: s.lie += 1; return
        s.vx = s.vx * .84 + s.c.wind * .1; s.vy *= .84; s.vu = max(-.42, s.vu * .84 - .09); s.x += s.vx + math.sin(s.t * .28 + s.p) * .55; s.y += s.vy; s.up += s.vu
        if s.up <= 0: s.up = 0; s.down = True
    def draw(s, sc):
        if s.lie > s.rest or s.lie > s.rest - 10 and s.lie % 4 < 2: return
        L, M, D = COAT[s.l]; k = (s.k + s.t // 8 * (not s.down)) % 4; two = {1: ('b', 'n'), 2: ('s', 'o'), 3: ('W', 'b')}[s.l]
        px = {((x, y), (-y, x), (-x, -y), (y, -x))[k]: two[v] for x, y, v in Tuft.SH[s.l][:s.n]}; sc.put(Cell(ink(px) if s.l == 1 else px), s.x, s.y, lift=s.up, shadow=False, z=1)
def fluff(h, n, power=2.2, at=None):                    # puffed off all round
    live_ = [p for p in h.c.pieces if isinstance(p, Tuft) and p.lie <= p.rest]; n = max(0, min(n, 9 - len(live_))); power *= 1.25 if h.l == 3 else 1
    x, y = at or (h.x + 7 * h.f, 8)
    for i in range(n): a = random.random() * math.tau; h.c.pieces.append(Tuft(h.c, h.l, x + math.cos(a) * 4, h.y + random.uniform(-3, 5), y + math.sin(a) * 3, math.cos(a) * power * random.uniform(.6, 1.3), random.uniform(-.6, .8), math.sin(a) * power * .7 + .8))
def arms(level):
    c = Field2(); h = Him(c, 40, 62, level); k = h.cat
    def go():
        keys.say(('THE TOM. HE SPITS OUT SMALL BONES', 'THE GINGER. IT SHEDS', 'THE KITTEN. ALL COAT')[level - 1]); yield from h.stand(16); k.lash = .3; keys.stick(1, 0); yield from h.go(38); yield from h.go(38, run=True); keys.stick(); yield from h.stand(5)
        if level == 1:
            for i in range(9): k.name = 'fire' if i % 4 < 2 else 'aim'; yield
            k.name = 'kick'; k.dy = -1; bone(h, 0, 1.6, 12); yield from h.stand(3); k.name = 'aim'
        elif level == 2:
            for i in range(14): k.paws = [(-20 + 50 * (i // 3 % 2), 4 + i // 3 % 2)]; k.want = .35; i % 7 == 2 and fluff(h, 2, 1.4); yield
            k.paws = []; k.want = 0
        else:
            k.shut = 1
            for i in range(12): k.dx = (1.6, -1.6)[i // 2 % 2]; k.want = 1; i % 4 == 1 and fluff(h, 2, 1.8); yield
            k.shut = 0; k.want = 0
        k.lash = .1; yield from h.stand(24)
    return c.film(go(), n=90)
# ---- a's claws: three or four torn strokes of its coat, each of its own length and weight, grass between them, thick where they bite and drawn out to a hair
STROKES = {1: ((-8, .12, .86, 1.5), (0, 0, 1, 2.1), (7.5, .2, .92, 1.2)), 2: ((-7.5, .18, .8, 1), (0, 0, 1, 1.6), (7, .1, .88, 1.1)), 3: ((-11, .1, .74, .7), (-4, 0, .96, 1.3), (3, .16, 1, 1), (9.5, .04, .7, .7))}   # side, from, to, half width
def ribbon(c, at, path, W, l, n=7, grow=2, split=False, up=0, z=5):        # path(u 0..1) -> x, y off at; W its half width; at (x, y) or a call
    body = {1: 'b', 2: 'o', 3: 'y'}[l]; rim = {1: 'k', 2: 'w', 3: 'n'}[l]; seed = random.randrange(99); S = 240; pts = [path(i / S) for i in range(S + 1)]; nor = []; z0 = W / (4.6, 5.4, 6.6)[l - 1]
    for i in range(S + 1): a, b = pts[max(0, i - 1)], pts[min(S, i + 1)]; d = math.hypot(b[0] - a[0], b[1] - a[1]) or 1; nor.append((-(b[1] - a[1]) / d, (b[0] - a[0]) / d))
    def d(sc, k):
        head = min(1, (k + 1) / grow); old = 0 if k < grow else ((k - grow + 1) / (n - grow + 1)) ** 1.2; px = {}; top = {}
        for j, (v, e0, e1, w) in enumerate(STROKES[l]):
            for i in range(int(e0 * S), int(min(e1, head + .04 * (j % 2)) * S) + 1):
                if i > S: break
                r = (i / S - e0) / (e1 - e0); wide = w * (.75 + .25 * z0) * min(1, r * 6 + .3) * (1 - r) ** .55 * (1.15 - old * .9)
                if r < old * .75 or r > .55 and soft(i // 5 + seed, j * 7, seed) < (r - .55) * .8 + old * .3: continue
                off = v * (.55 + .45 * z0) * (.9 + .2 * r) + math.sin(r * 5 + j * 2) * .7; x, y = pts[i][0] + nor[i][0] * off, pts[i][1] + nor[i][1] * off; m = math.ceil(wide)
                for a in range(-m, m + 1):
                    if abs(a) <= wide + .2: q = round(x + nor[i][0] * a), round(y + nor[i][1] * a); (top if a <= wide * .25 - .3 else px)[q] = 'W' if a <= wide * .25 - .3 and k < n - 2 and r < .7 else body
        px = {**px, **top}; x, y = at() if callable(at) else at; edge = {q: (rim if v == 'k' else v) for q, v in ink(px).items()} if px else {}
        if not split: sc.put(Cell(edge, True), x, y, lift=up, shadow=False, z=z)
        else: sc.put(Cell({q: t for q, t in edge.items() if q[1] < split}, True), x, y - 6, lift=up - 6, shadow=False, z=-1); sc.put(Cell({q: t for q, t in edge.items() if q[1] >= split}, True), x, y, lift=up, shadow=False, z=z)
    fx(c, n, d)
# ---- b's swipe: the coat on end thrown forward, a bottle brush as long as he is tall: hairs stand off both its sides, no two alike, and let go one by one
def crest(c, at, path, long, l, n=9, grow=2, z=5, side=1, squash_=1):
    N = (6, 9, 13)[l - 1]; L, M, D = {1: ('y', 'b', 'n'), 2: ('W', 's', 'o'), 3: ('W', 'W', 'y')}[l]; S = 200; pts = [path(i / S) for i in range(S + 1)]; rnd = random.Random(random.randrange(99)); H = []
    for i in range(N * 3):
        u = min(.99, max(.01, (i + .5) / (N * 3) + rnd.uniform(-.015, .015))); k = int(u * S); a, b = pts[max(0, k - 2)], pts[min(S, k + 2)]; g = math.hypot(b[0] - a[0], b[1] - a[1]) or 1; tx, ty = (b[0] - a[0]) / g, (b[1] - a[1]) / g; q = side * (1 if i % 3 else -1); H.append((u, pts[k], (-ty * q, tx * q), (tx, ty), long * (.45 + .55 * math.sin(math.pi * min(1, u * .85 + .1))) * (1 if i % 3 else .6) * rnd.uniform(.55, 1.1), rnd.random()))
    def d(sc, k):
        head = min(1, (k + 1) / grow); old = 0 if k <= grow else (k - grow) / (n - grow); px = {}; top = {}
        for i in range(int(old * .9 * S), int(head * S) + 1):
            u = i / S; w = (.4 + long * .13 * math.sin(math.pi * u ** .7) ** .8) * (1 - old * .8)
            if soft(i // 6, 3, len(H)) < old * 1.5: continue
            for q in H[min(len(H) - 1, int(u * len(H)))][2:3]:
                for r in range(-math.ceil(w), math.ceil(w) + 1): px[round(pts[i][0] + q[0] * r), round(pts[i][1] + q[1] * r)] = D if r < 0 else M
        for u, p, o, t, ln, s in H:
            if u > head or old > .25 + .75 * s: continue
            fly = max(0, old - .1) * 9 * (.4 + s); m = max(3, round(ln * 1.6)); start = int(m * min(.7, old * 1.1)); base = (1.7, 2.2, 2.7)[l - 1] * (1 if ln > long * .5 else .7)
            for i in range(start, m + 1):
                r = i / m; w = base * (1 - r) ** .75 + .1; x, y = p[0] + o[0] * (r * ln + fly) - t[0] * r * r * ln * (.15 + .5 * s), p[1] + o[1] * (r * ln + fly) - t[1] * r * r * ln * (.15 + .5 * s)
                for v in range(-4, 5):
                    if abs(v) <= w: (top if r > .55 else px)[round(x + t[0] * v), round(y + t[1] * v)] = L if r > .55 else (M if v >= 0 else D)
        px.update(top); x, y = at; px and sc.put(Cell(ink({(a, round(b * squash_)): v for (a, b), v in px.items()}), True), x, y, shadow=False, z=z)
    fx(c, n, d)
def arc(cx, cy, rx, ry, a0, a1, f=1): return lambda u: ((cx + math.cos(math.radians(lerp(a0, a1, u))) * rx) * f, cy + math.sin(math.radians(lerp(a0, a1, u))) * ry)
def line(*P):                                           # a smooth way through points
    def g(u):
        n = len(P) - 1; i = min(n - 1, int(u * n)); t = u * n - i; q = [P[max(0, i - 1)], P[i], P[i + 1], P[min(n, i + 2)]]; return tuple(.5 * (2 * q[1][a] + (q[2][a] - q[0][a]) * t + (2 * q[0][a] - 5 * q[1][a] + 4 * q[2][a] - q[3][a]) * t * t + (3 * q[1][a] - q[0][a] - 3 * q[2][a] + q[3][a]) * t ** 3) for a in (0, 1))
    return g
def furrows(c, foe, l, slope=.5, life=34, off=0, up=None):       # three cuts stand open in what was raked: hot, then black. a new rake wipes the last
    if foe.hidden: return
    foe.cut_ = (c.t, slope, life, off, -(up or foe.high))
    if getattr(foe, 'torn_', 0): return
    old = foe.cell; foe.torn_ = 1
    def cell_():
        q = old(); t0, slope, life, off, mid = foe.cut_; k = c.t - t0
        if k > life: return q
        px = dict(q.px); w = 10 if foe.big else 7
        for i in (-1, 0, 1):
            for a in range(-w + abs(i) * 2, w + 1 - abs(i) * 2):
                x, y = a, round(mid + i * 5 + off + a * slope * foe.f + abs(a) * .12)
                if (x, y) in q.px: px[x, y] = 'W' if k < 4 else 's' if k < 9 else 'o' if k < 20 else 'r'
                if k > 2 and (x, y + 1) in q.px: px[x, y + 1] = 'k'
        return Cell(px, q.glow)
    foe.cell = cell_
def scratches(c, x, y, f, L=22, life=42, gap=4, seed=4):         # three furrows torn in the turf, earth thrown up on their near lip
    px = {}
    for j in range(3):
        n = L - (j != 1) * 5
        for i in range(n):
            q = i / n; yy = (j - 1) * gap + round(math.sin(q * 2.2 + j) * 1.2); a = round((i + j * 3) * f); px[a, yy] = 'k' if .15 < q < .7 else 'w'
            if .1 < q < .85: px[a, yy + 1] = 'u' if noise2(i, j, seed) < .7 else 'w'
            if noise2(i, j + 9, seed) < .3: px[a, yy - 1] = 'g'
    fx(c, life, lambda sc, k: sc.flat(Cell({q: v for q, v in px.items() if noise2(q[0], q[1], seed) > (k - life * .6) / (life * .4)}), x, y)); c.burst('dirt', x + 8 * f, y, 1, 5, 1.8, 0 if f > 0 else 180, 70, lift=1.6, shape='chip', rest=16, glow=False)
def heels(h, n=4):                                      # his heels plough as the cat pushes him
    c = h.c; f = h.f; x, y = h.x, h.y; fx(c, 40, lambda sc, k: [sc.flat(Cell({(a * f + b, r): 'w' if r % 2 == 0 else 'u' for a in range(n) for r in (0, 1) if noise2(a, r + b, 3) > (k - 24) / 16}), x + dx * f, y + dy) for dx, dy, b in ((3, 0, 0), (-3, -3, 1))])
def gone(c, f, way=0, power=1.5):
    if f.hidden: return
    cue(c, 'foe-breaks'); f.stunned = 0; shatter(c, f, 9 if not f.big else 13, power, None, 1.7, 20, 3, way); c.burst('steel', f.x, f.y, f.high, 6, 2, lift=2.2, shape='shard', rest=20, streak=0, life=22); c.burst('ember', f.x, f.y, f.high, 6, 2, lift=1.5, life=14)
def comes(h, foe, d=18, speed=.6, y=None): foe.way = lambda: (h.x + (d if foe.x > h.x else -d), h.y if y is None else y); foe.speed = speed; return foe
def crowd(c, h):                                        # nobody stands in another or in him, nobody is thrown out of the picture
    def d(sc, t):
        L = [f for f in c.foes if not f.hidden and not f.grip]
        for i, a in enumerate(L):
            for b in L[i + 1:]:
                if abs(a.x - b.x) < 17 and abs(a.y - b.y) < 9: w = .8 if a.x >= b.x else -.8; a.x += w * (not a.big); b.x -= w * (not b.big)
            if h.solid and abs(a.x - h.x) < 17 and abs(a.y - h.y) < 9: a.x += 1.2 if a.x >= h.x else -1.2
            if a.x > 164 and a.vx > 0 or a.x < 10 and a.vx < 0: a.vx = 0
    c.each.append(d)
def mortal(h):                                          # a foe bears .left rounds, then it breaks
    def hurt(f, n=1):
        f.left = getattr(f, 'left', 99) - n
        if f.left <= 0: gone(h.c, f, 1.2 if f.x > h.x else -1.2)
    h.landed = hurt; return hurt
def field(level, x, y, dir='right', ground='grass', night=False): c = Field2(ground=ground, night=night); h = Him(c, x, y, level, dir); crowd(c, h); mortal(h); return c, h
# ---- the bursts as they are, and the cat under them alive
def burst(h, n, on=None, wide=0, step=0, last=True, wind=3):
    k = h.cat; c = h.c; k.ears = 1; k.lash = .8; h.act, h.i = 'cat_aim', 0
    for i in range(wind): k.dx = -1 - i * .4; yield
    r = 0; cue(c, 'burst')
    for q in range(math.ceil(n * 1.5)):
        if (2 * q) % 3 == 0 or (2 * q + 1) % 3 == 0:
            k.name = 'fire'; h.i = 1; k.dx = -1.8; k.dy = (0, -1.4)[r % 2]; spit(h); Round(h, turn=random.uniform(-wide, wide)); h.x -= step * h.f * (h.dir in ('left', 'right'))
            if step >= 1 and r % 2 == 0: heels(h, round(step * 2) + 1)
            shed(h, r); on and on(r, n); r += 1
        else: k.name = 'aim'; h.i = 0
        yield
    if last:
        k.name = 'kick'; h.i = 2; k.dx = -1; yield from h.c.hold(3); k.name = 'aim'; h.i = 0; yield
def shed(h, r):
    if h.dir not in ('left', 'right'): return
    if h.l == 1 and r and r % 4 == 0: bone(h, r // 4 % 2)
    if h.l > 1 and r % 4 == 0: fluff(h, 1, 1.6)
def auto(h, frames, on=None, dx=0, wide=0):             # held: a round every three ticks, he walks slowly
    k = h.cat; k.ears = 1; k.lash = 1; r = 0; frames > 6 and cue(h.c, 'burst')
    for q in range(frames):
        if q % 3 != 2: k.name = 'fire'; k.dx = -1.8; k.dy = (0, -1.4)[r % 2]; q % 3 == 0 and (spit(h), Round(h, turn=random.uniform(-wide, wide)), shed(h, r), on and on(r, frames // 3)); r += q % 3 == 0
        else: k.name = 'aim'
        if dx: h.act = 'cat_move'; h.i = q // 4 % 6; h.x += dx * h.f
        else: h.act = 'cat_aim'; h.i = k.name == 'fire'
        yield
    k.name = 'aim'
def calm(h, n, dir=None): h.cat.ears = 0; h.cat.lash = .15; h.cat.want = 0; h.cat.name = 'aim'; yield from h.stand(n, dir)
def slug(h):
    k = h.cat; k.name = 'fire'; h.act, h.i = 'cat_aim', 1; spit(h, 'blast', 34); Round(h, 'slug'); h.c.jolt = 3; cue(h.c, 'heavy-round'); yield; yield
    k.name = 'kick'; h.i = 2
# ---- the heavy and the pounce as the game has them
def blast(h, hop=0):
    k = h.cat; k.ears = 1; k.lash = .6; h.act, h.i = 'cat_aim', 0
    for i in range(5): k.dx = -1; yield
    k.name = 'fire'; h.i = 1; spit(h, 'blast', 34); cue(h.c, 'blast'); D = (24, 18, 12)[h.l - 1]
    for i in range(7): Round(h, 'pellet', (i / 6 * 2 - 1) * D, 8, 56 + h.l * 14)
    h.c.jolt = 2; yield; k.name = 'kick'; h.i = 2
    for i in range(6): h.x -= hop / 6 * h.f; h.lift = math.sin((i + 1) / 6 * math.pi) * 5 * bool(hop); yield
    h.lift = 0; k.name = 'aim'; h.i = 0; yield; yield
class Out:                                              # the cat out of his arms: a cell on its own way. pos (x, y ground, up), name, dir, turn
    def __init__(s, h, x, y, up): s.h, s.x, s.y, s.up, s.name, s.f, s.turn, s.fur, s.on = h, x, y, up, 'leap', h.f, 0, 0, True; h.cat.out = True; h.c.each.append(s.draw); s.z = 6
    def draw(s, sc, t):
        if not s.on: return
        b = cell(s.h.l, 'right' if s.f > 0 else 'left', s.name); m = 7 * s.f; px = {(x - m, y + 7): v for (x, y), v in b.items()}; b = px
        if s.fur: px = {**ink(coat(b, s.h.l, s.fur, 0, t)), **b}
        if s.turn: px = rot(Cell(px), s.turn * s.f).px
        sc.flat(Cell({(x, y): 'g' for x in range(-6, 7) for y in range(-1, 3) if (x / 6) ** 2 + ((y - .5) / 2) ** 2 <= 1}), s.x, s.y); sc.put(Cell(px), s.x, s.y, lift=s.up, shadow=False, z=s.z)
    def fly(s, x, y, up, n, high=0, name='leap', spin=0, how='line'):
        x0, y0, u0 = s.x, s.y, s.up; s.name = name; s.f = 1 if x >= x0 else -1
        for i in range(n): k = EASE[how]((i + 1) / n); s.x, s.y, s.up = lerp(x0, x, k), lerp(y0, y, k), lerp(u0, up, k) + math.sin(k * math.pi) * high; s.turn = spin * k; yield
        s.turn = 0
    def home(s, n=5, high=8, spin=0):
        h = s.h; x0, y0, u0 = s.x, s.y, s.up; s.name = 'leap'
        for i in range(n): k = (i + 1) / n; s.x, s.y, s.up = lerp(x0, h.x + 7 * h.f, k), lerp(y0, h.y + 1, k), lerp(u0, 8, k) + math.sin(k * math.pi) * high; s.f = 1 if h.x >= x0 else -1; s.turn = spin * k; yield
        s.on = False; h.cat.out = False; h.act, h.i = 'cat_aim', 0; h.cat.dy = 2; cue(h.c, 'cat-home')
def pounce(h, foe, wait=16):                            # held heavy: it growls, leaps, three rakes, home
    k = h.cat; k.ears = 1; k.lash = 1; keys.press('heavy', 1); h.act, h.i = 'cat_aim', 0; cue(h.c, 'growl')
    for i in range(wait): k.dx = -1.5 + (i % 2) * .8; i == 8 and keys.stage(1); yield
    keys.let('heavy'); o = Out(h, h.x + 7 * h.f, h.y + 1, 8); h.act, h.i = 'cat_aim', 3; cue(h.c, 'pounce'); foe.held_ = True; yield from o.fly(foe.x - 5 * h.f, foe.y + 2, foe.high + 2, max(2, round(abs(foe.x - h.x) / 8)), 2)
    for i in range(3):
        o.name = 'rake'; foe.hit(.2 * h.f, 0, 0, 12, scrap=True); cue(h.c, "rake"); yield; yield; o.name = 'leap'; yield; yield
    h.landed(foe, 6); foe.held_ = False; o.f = -h.f; yield from o.home(max(3, round(abs(foe.x - h.x) / 10)), 3)
# ---- a Too Close: within a tile it is the paw
WIDE = (4.6, 5.4, 6.6)
def close(h, reach=30, dy=11): return [f for f in ahead(h.c, reach, dy) if f.lift < 8]
def slap(h, which, wind=5, k=1.0, end=3, step=4, hits=1, hi=0, drag=0):         # 1 a rake down, 2 back up, 3 both paws at once: it goes flying
    c, l, f, q = h.c, h.l, h.f, h.cat; q.ears = 1; q.lash = 1; r = (11, 10, 9)[l - 1]; A = {1: (-105, 48), 2: (70, -80), 3: (-90, -8)}[which]; h.act, h.i = 'cat_aim', 2; q.name = 'aim'
    for i in range(wind): q.dx = -2.5; q.paws = [(A[0] + (i % 2) * 8, r - 3)] + ([(80 - i % 2 * 8, r - 3)] if which == 3 else []); yield
    h.i = 3; q.name = 'fire'; x, y = h.x + 11 * f, h.y; w = WIDE[l - 1] * k; R = (15, 17, 19)[l - 1] * k; cue(c, 'paw')
    if which < 3: ribbon(c, (x, y + 3), arc(hi * .5, -9 - hi, R, R * 1.05, A[0], A[1], f), w, l, 5 if l == 2 and end < 3 and not step else 7)
    else: ribbon(c, (x, y + 3), arc(-2, -9, R + 3, R * 1.1, -96, -4, f), w * .9, l, 8); ribbon(c, (x, y + 3.2), arc(-2, -7, R + 3, R * .75, 100, 4, f), w * .8, l, 8)
    for i in range(2):
        q.dx = 9; h.x += step / 2 * f; t = (i + 1) / 2; q.paws = [(lerp(A[0], A[1], t), r + 1)] + ([(lerp(80, 8, t), r + 1)] if which == 3 else [])
        if i == 1:
            for g in close(h):
                big = which == 3; g.hit((4.2 if big else .8) * f, 0, 2.6 if big else 0, 22 if big else 16, spin=0, scrap=True, size=1.4 if big else 1); g.stunned = 16; furrows(c, g, l, {1: .6, 2: -.6, 3: 0}[which], up=g.high + hi if hi else None); drag and setattr(g, 'vx', -drag * f); cue(c, 'claw-contact'); h.landed(g, hits)
            if which == 3: scratches(c, x + 2 * f, y + 6, f, (16, 24, 30)[l - 1]); c.stop = 2
            fluff(h, (0, 3, 4)[l - 1], 2, (x + 6 * f, 9))
        yield
    for i in range(end): q.dx = 7 - i; yield
    q.paws = []; q.name = 'aim'; h.i = 0; yield
def near_blow(h, n, foe=None):                          # blow n of the chain, by level
    if h.l == 1: yield from slap(h, n)
    elif h.l == 2: yield from (slap(h, 1, 4, .9, 0, 3, drag=2.4 * (n == 3)) if n != 2 else slap(h, 2, 4, .9, 0, 3)); yield from (slap(h, 2, 1, 1.1, 2, 2) if n == 1 else slap(h, 1, 1, 1.1, 2, 2) if n == 2 else slap(h, 3, 2, 1.25, 3, 4))
    else: yield from (round_it, through, off_it)[n - 1](h, foe or (close(h, 40) or [None])[0])
def leaves(h, wind=4):
    k = h.cat; k.ears = 1; k.lash = 1; h.act, h.i = 'cat_aim', 2
    for i in range(wind): k.dx = -2.5; k.dy = 1; k.want = .5; yield
    k.want = 0; h.act, h.i = 'cat_aim', 3; cue(h.c, 'kitten-leaps'); return Out(h, h.x + 8 * h.f, h.y + 1, 9)
def round_it(h, g):                                     # 3.1 all fours round the foe and back in his hands
    c, f = h.c, h.f; o = yield from leaves(h); gx, gy = g.x, g.y; P = lambda u: (math.cos(math.radians(200 + 520 * u)) * 21 * f, -13 + 10 * u + math.sin(math.radians(200 + 520 * u)) * 8)
    ribbon(c, lambda: (g.x, g.y + 3), P, 5, 3, 11, 5, split=-6)
    for i in range(6):
        u = (i + 1) / 6; p = P(u); o.x, o.y, o.up = g.x + p[0], g.y + 4, -p[1]; o.f = f if i % 3 else -f; o.name = ('leap', 'rake')[i % 2]
        if i in (1, 3, 5): g.hit(.3 * f, 0, 0, 16, size=.8); furrows(c, g, 3, (.6, -.6, .1)[i // 2]); fluff(h, 1, 2, (g.x, 10)); cue(c, 'claw-contact')
        yield
    h.landed(g, 1); yield from o.home(4, 6)
def through(h, g):                                      # 3.2 low between its legs, round, and back over its shoulder
    c, f = h.c, h.f; o = yield from leaves(h, 3); d = abs(g.x - h.x); P = line((8, -6), (d, -3), (d + 24, -5), (d + 30, -14), (d + 14, -22), (d - 10, -19)); Q = lambda u: (P(u)[0] * f, P(u)[1]); x0, y0 = h.x, h.y
    ribbon(c, (x0, y0 + 4), Q, 5.5, 3, 11, 5); scratches(c, g.x - 6 * f, g.y + 3, f, 30)
    for i in range(6):
        p = Q((i + 1) / 6); o.x, o.y, o.up = x0 + p[0], y0 + 5, -p[1]; o.f = f if i < 3 else -f; o.name = 'leap'
        if i in (1, 4): g.hit((-.6 if i > 2 else .5) * f, 0, 0, 16, size=1); furrows(c, g, 3, -.5 if i < 3 else .5); fluff(h, 2, 2, (g.x, 12)); cue(c, 'claw-contact')
        yield
    h.landed(g, 1); yield from o.home(4, 3)
def off_it(h, g, throw=3.4):                            # 3.3 on its head, both hind legs, off it with a turn: that throws it
    c, f = h.c, h.f; o = yield from leaves(h, 4); yield from o.fly(g.x - 3 * f, g.y + 2, g.high + 7, 3, 5); o.fur = .5
    for i in range(6):
        o.name = 'rake' if i % 2 else 'leap'; o.x = g.x - 3 * f + (i % 2) * f
        if i % 2: g.hit(0, 0, 0, 14, size=.6); furrows(c, g, 3, (.5, -.5)[i // 2 % 2]); fluff(h, 2, 2.4, (g.x, 16)); cue(c, 'claw-contact')
        yield
    T = g.high + 11; P = [line((-4, -T), (8, 3 - T), (21, 11 - T), (33, 24 - T)), line((-4, 5 - T), (3, 13 - T), (12, 20 - T), (24, 25 - T))]; [ribbon(c, (g.x, g.y + 4 + i * .2), lambda u, p=p: (p(u)[0] * f, p(u)[1]), 6.6 - 2 * i, 3, 9 - i) for i, p in enumerate(P)]; g.hit(throw * f, 0, 2.8, 26); scratches(c, g.x - 8 * f, g.y + 5, f, 34); c.stop = 2; c.jolt = 4; cue(c, 'thrown'); h.landed(g, 2); o.fur = 0; yield from o.home(8, 1, -360)
def flurry(h, times=5):                                 # held, near: paw after paw
    c, l, f, q = h.c, h.l, h.f, h.cat; q.ears = 1; q.lash = 1; r = (11, 10, 9)[l - 1]
    for n in range(times):
        a, b = ((-95, 40), (60, -75))[n % 2]; h.act, h.i = 'cat_aim', 3; q.name = ('fire', 'aim')[n % 2]; cue(c, 'paw'); R = (14, 16, 20)[l - 1]
        ribbon(c, (h.x + 12 * f, h.y + 3), arc(0, -9 + (n % 3 - 1) * 2, R, R * .9, a, b, f), WIDE[l - 1] * (.8, .85, 1)[l - 1], l, 6)
        for i in range((5, 4, 3)[l - 1]):
            q.dx = 8 - i; q.paws = [(lerp(a, b, min(1, (i + 1) / 2)), r + 1)]
            if i == 1: [(g.hit(.5 * f, 0, 0, 12, size=.7), furrows(c, g, l, .6 if n % 2 == 0 else -.6, 26), cue(c, 'claw-contact'), h.landed(g, .5)) for g in close(h)]; l > 1 and fluff(h, 1, 2, (h.x + 18 * f, 9))
            yield
    q.paws = []; q.name = 'aim'
KIND = ('crab', 'imp', 'wolf')
def gap_to(h, g, d=21, most=60):
    for _ in range(most):
        if abs(g.x - h.x) < d and g.lift <= 0: return
        yield
def a_light(level):
    c, h = field(level, 58, 62); a = Mob(c, 138, 62, KIND[level - 1]); a.left = 16 + level * 4
    def go():
        keys.say('FAR AWAY IT IS THE GUN'); comes(h, a, 18, .9); yield from h.stand(10); keys.tap('light'); yield from burst(h, ROUNDS[level][0], last=level < 3); h.cat.name = 'aim'
        a.speed = 3; yield from gap_to(h, a); a.held_ = True; keys.say('TOO CLOSE: NO ROUND, THE PAW'); yield from calm(h, 2)
        for n in (1, 2, 3): keys.tap('light'); yield from near_blow(h, n, a); level < 3 and (yield from calm(h, 1))
        b = Mob(c, -14, 64, KIND[level - 1], dir='right'); b.left = 99; comes(h, b, 18, 2)
        while a.lift > 0: yield
        keys.say('THROWN BACK TO WHERE THE FIRE IS BEST'); keys.tap('light'); a.left = ROUNDS[level][2] - 2; yield from burst(h, ROUNDS[level][2], last=False)
        yield from calm(h, 2, 'left'); keys.stick(-1, 0); yield from gap_to(h, b)
        b.held_ = True; keys.press('light'); keys.stick(); keys.say('HELD: PAW AFTER PAW, THEN FIRE ON'); yield from flurry(h, (4, 5, 5)[level - 1]); yield from (slap(h, 3, 2) if level < 3 else off_it(h, b, 2))
        b.left = 3; yield from auto(h, (15, 15, 12)[level - 1]); keys.let('light'); keys.say(); yield from calm(h, 19)
    return c.film(go(), n=400)
def a_big(level):                                       # it is not thrown: raked over the skull it strikes blind, and he has stepped aside
    c, h = field(level, 54, 58, ground='heath'); g = Mob(c, 142, 58, 'butcher'); g.left = 99; hi = 13
    def go():
        keys.say('A BIG ONE IS NOT THROWN'); comes(h, g, 25, 1.5); yield from h.stand(8); keys.tap('light'); yield from burst(h, 4); keys.tap('light'); yield from burst(h, 4, last=False); g.speed = 2.6; yield from gap_to(h, g, 28); g.held_ = True
        g.show = 'wind'; yield from calm(h, 3); keys.tap('light'); yield from slap(h, 1, 4, .9, 0, 2, hi=hi); g.show = 'wind'; yield from slap(h, 2, 1, 1.1, 2, 2, hi=hi); g.stunned = 0
        keys.say('CLAWED OVER THE EYES IT STRIKES BLIND'); X, Y = h.x + 2, h.y; g.show = 'wind'; g.tremble = 1; h.cat.ears = 1; keys.stick(0, 1); yield from h.go(-6, 22, face='right', v=3); keys.stick()
        for i in range(5): g.shake = i % 2; yield
        g.shake = 0; g.show = 'hit'; c.thud(X, Y + 2, 1.2); cue(c, 'its-blow-lands-wide'); yield from h.stand(9); g.show = None
        keys.stick(-1, 0); yield from h.go(-8, -10, face='right'); keys.stick(); g.way = lambda: (h.x + 26, h.y); g.held_ = False; g.speed = .8; keys.tap('light'); yield from burst(h, 7, wide=1); g.speed = 2.4; keys.say('BACK AT IT: BOTH PAWS'); yield from calm(h, 2); yield from gap_to(h, g, 29); g.held_ = True; keys.tap('light'); yield from near_blow(h, 3); g.stunned = 26
        yield from calm(h, 1); keys.press('light'); g.left = 9; keys.say('IT REELS, AND THE FIRE HAS IT'); yield from auto(h, 27); keys.let('light'); keys.say(); yield from calm(h, 18)
    return c.film(go(), n=400)
def struck(h, foe, wind=5):                              # a big one's blow lands on him; he goes with it, and rolls out
    foe.show = 'wind'; yield from h.stand(wind); foe.show = 'hit'; cue(h.c, 'he-is-hit'); h.flash = 2; h.c.jolt = 3
    for i in range(6): h.x -= (3 - i * .4) * h.f; h.act = 'hurt'; h.i = 0; yield
    foe.show = None; h.act = 'cat_idle'; yield
def a_fight(level):
    c, h = field(level, 42, 62, ground='wheat'); A = Mob(c, 132, 60, 'imp'); B = Mob(c, 160, 66, 'skeleton'); A.left, B.left = 7, 8
    def go():
        keys.stick(1, 0); comes(h, A, 18, .8); comes(h, B, 18, .5); yield from h.stand(1); yield from h.go(18, run=True); keys.stick(); keys.tap('light'); yield from burst(h, 5, last=False); A.speed = 3; yield from calm(h, 1); yield from gap_to(h, A)
        A.held_ = True; A.left = 40; keys.tap('light'); yield from round_it(h, A); keys.tap('light'); yield from off_it(h, A, 2.6); A.held_ = False; A.speed = .4; A.left = 4; keys.tap('heavy'); D = Mob(c, -10, 64, 'wolf', dir='right'); D.left = 40; comes(h, D, 17, 2); B.left = 2; yield from blast(h); gone(c, B, 1)
        C = Mob(c, 186, 62, 'butcher'); C.left = 99; comes(h, C, 33, 2.8); yield from calm(h, 1, 'left'); keys.stick(-1, 0); yield from gap_to(h, D, 24, 20); D.held_ = True; keys.stick(); keys.press('light'); yield from flurry(h, 3); yield from off_it(h, D, 2.2); gone(c, D, -1); keys.let('light')
        yield from calm(h, 1, 'right'); yield from gap_to(h, C, 36, 30); C.held_ = True; yield from struck(h, C); keys.stick(-1, 0); yield from h.roll(-20, 9); h.dir = 'right'; keys.stick(); yield from pounce(h, C, 9); C.left = 8; keys.tap('light'); yield from burst(h, 9); yield from calm(h, 15)
    return c.film(go(), n=400)
# ---- b Hackles: every burst makes it angrier, the third ends in a swipe out of his arms
def scorched(h, L, wide=.42, life=34):                  # a burnt fan in the grass before him
    f = h.f; w = WAY[h.dir]; c = h.c; px = {}; seed = random.randrange(99)
    for u in range(14, 14 + L):
        r = (u - 8) * wide
        for v in range(-round(r) - 1, round(r) + 2):
            q = abs(v) / max(1, r); g = noise2(round(v / max(1, r) * 9), u // 9, seed); e = (u - 14) / L
            if g < .62 - e * .42 - q * .18: a, b = (round(u * f), round(v * .6)) if w[0] else (v, round(u * w[1] * .6)); px[a, b] = 'n' if g < .3 - e * .2 else 'w' if g < .46 else 'g'
    fx(c, life, lambda sc, k: sc.flat(Cell({q: v for q, v in px.items() if noise2(q[0], q[1], seed) > (k - life * .55) / (life * .45)}), h0[0], h0[1])); h0 = (h.x, h.y + 1)
RISE = (.3, .65, 1)
def angry(h, n):                                        # burst n of the chain
    l = h.l; k = h.cat; k.want = RISE[n - 1]; k.dy = -1; fluff(h, (1, 2, 4)[n - 1] * (1 if l < 3 else 2), 1.8 + n * .3); cue(h.c, ('', 'growl', 'hiss')[n - 1] or 'coat-rises')
    yield from burst(h, ROUNDS[l][n - 1], wide=(0, 1.5, 3.5)[n - 1], step=(0, .5, 1.4)[n - 1], last=n < 3, wind=(3, 4, 5)[n - 1])
    if n == 3: scorched(h, (26, 38, 52)[l - 1]); [springs(h, g, (22, 26, 30)[l - 1], 6) for g in sorted((g for g in ahead(h.c, 130, 14) if not g.big), key=lambda g: abs(g.x - h.x))[:1]]; yield from swipe(h)
def swipe(h, k=1, kill=True):                            # out of his arms, from below up through who is there: small ones die of it. the ginger has a second one, back down
    c, l, f, q = h.c, h.l, h.f, h.cat; r = (13, 12, 12)[l - 1]; h.act, h.i = 'cat_aim', 2; q.name = 'kick'
    for i in range(4): q.dx = -3; q.dy = 1; q.want = 1.15; q.paws = [(96 + i % 2 * 8, r - 3)]; yield
    R = (19, 26, 34)[l - 1]; long = (9, 12, 16)[l - 1]
    for w in ((1, 2) if l == 2 else (1,)):
        A = (92, -62) if w == 1 else (-84, 60); h.i = 3; q.name = 'fire'; cue(c, 'swipe'); x = h.x + 6 * f
        if w == 2:
            for i in range(3): q.dx = 2; q.paws = [(-96 - i * 4, r)]; yield
        crest(c, (x, h.y + 4), arc(R * .1, -9 - R * .1, R * .86, R * .74, A[0], A[1], f), long, l, 10, side=(1 if w == 1 else -1) * f)
        for i in range(2):
            q.dx = 10; h.x += 2 * f; q.paws = [(lerp(A[0], A[1], (i + 1) / 2), r + 2)]
            if i:
                for g in ahead(c, 16 + R + long * .7, 13):
                    end = kill and (not g.big or getattr(g, 'fell', 0)) and w == (2 if l == 2 else 1); g.hit((3.2 if w == (2 if l == 2 else 1) else .3) * f, 0, 2.4 if end else 0, 24, cut=None, size=1.5); furrows(c, g, l, -.6 if w == 1 else .6); cue(c, 'claw-contact')
                    if end: later(c, 3, lambda g=g: gone(c, g, 1.6 * f))
                    elif g.big: h.landed(g, 4 / (l == 2 and 2 or 1))
                c.stop = 2; c.jolt = 3 + (l == 3) * 2; fluff(h, (3, 5, 7)[l - 1], 3, (x - h.x + R * f, 14))
            yield
    for i in range(4): q.dx = 8 - i * 1.4; q.paws = [(A[1] + (i * 4 if A[1] > 0 else -i * 4), r + 1 - i)]; yield
    q.paws = []; q.name = 'aim'; h.i = 0; yield
    if l == 3 and k == 1: yield from tumble(h)
    q.want = 0
def tumble(h):                                          # level 3's heavy round throws the kitten out of his arms, ahead of him; long in the air it twists once and is back
    k = h.cat; k.want = .9; yield from slug(h); fluff(h, 5, 3); f = h.f; o = Out(h, h.x + 10 * f, h.y + 1, 9); h.act, h.i = 'cat_aim', 3; k.fur = .3; k.want = 0; x = h.x
    P = line((11, 12), (17, 28), (24, 38), (27, 37), (22, 24), (10, 8))
    for i in range(10): u = (i + 1) / 10; p = P(u); o.x, o.up = x + p[0] * f, p[1]; o.name = 'leap'; o.f = f if i < 5 else -f; o.turn = (-50, -44, -24, 10, 60, -60, -10, 20, 30, 14)[i]; o.fur = .3 if i < 6 else 0; yield
    o.on = False; h.cat.out = False; h.act, h.i = 'cat_aim', 0; k.dy = 3; cue(h.c, 'cat-home'); yield
def springs(h, g, d=24, n=8, high=10, wait=0):          # a foe leaps at him, into what waits for it
    def go():
        yield from h.c.hold(wait); x0, y0 = g.x, g.y; g.held_ = True; g.grip = True
        for i in range(n): k = (i + 1) / n; g.stunned = 0; g.x = lerp(x0, h.x + (d if x0 > h.x else -d), k); g.y = lerp(y0, h.y, k); g.lift = math.sin(k * math.pi) * high * (k < 1); yield
        g.grip = None; g.lift = 0
    if not g.hidden: cue(h.c, 'foe-springs'); h.c.go(go())
def roll_by(h, dx, dy, n):                              # a roll that passes beside who stands there
    for _ in h.roll(dx, n): h.y += dy / n; yield
def storm(h, frames, back=.8):                          # held: the coat stays up and he goes backwards under it
    h.cat.want = 1; frames > 6 and cue(h.c, 'hiss'); yield from auto(h, frames, on=lambda r, n: (r % 3 == 0 and fluff(h, 1, 2.4), r % 4 == 1 and heels(h, 4)), dx=-back, wide=3)
def b_light(level):
    c, h = field(level, 64, 62); a = Mob(c, 150, 62, KIND[level - 1]); a.left = 99
    def go():
        keys.say('EVERY BURST MAKES THE CAT ANGRIER'); comes(h, a, 24, .7); yield from h.stand(12)
        for n in (1, 2, 3): keys.tap('light'); n == 3 and keys.say('ON END: THEN IT TAKES A SWIPE ITSELF'); yield from angry(h, n); n < 3 and (yield from h.stand(3))
        yield from calm(h, (6, 4, 1)[level - 1]); b = Mob(c, -12, 62, KIND[level - 1], dir='right'); b.left = 99; b.hard = 1; comes(h, b, 20, 2); yield from calm(h, 6, 'left'); keys.stick(-1, 0); yield from h.stand(2); keys.stick(); keys.press('light'); keys.say('HELD: IT COMES ON UNDER THE FIRE'); b.speed = 1.7; yield from storm(h, 24); b.speed = (2.6, 2.6, 3)[level - 1]
        for _ in range(12):
            if abs(b.x - h.x) < (27, 33, 38)[level - 1]: break
            yield from storm(h, 3)
        b.held_ = True; keys.let('light'); keys.say('LET GO: THE SWIPE ENDS IT'); yield from swipe(h, .99); keys.say(); yield from calm(h, 18)
    return c.film(go(), n=400)
def b_big(level):
    c, h = field(level, 84, 64, ground='beach'); g = Mob(c, 164, 64, 'ogre'); g.left = 99
    def go():
        keys.say('IT WALKS INTO THE FIRE'); comes(h, g, 34, .9); yield from h.stand(8); keys.tap('light'); yield from angry(h, 1); keys.tap('light'); yield from angry(h, 2); keys.press('light'); keys.say('HELD: HE GIVES GROUND, IT FOLLOWS'); g.speed = 1.5; yield from storm(h, 42, .9); g.speed = 3; yield from gap_to(h, g, 37, 20); g.held_ = True; g.show = 'wind'; keys.let('light'); keys.say('THE SWIPE BREAKS ITS BLOW'); yield from swipe(h); g.show = None; g.hit(3, 0, 0, 26); yield from calm(h, 5)
        for n in (1, 2): keys.tap('light'); yield from angry(h, n)
        g.held_ = False; g.speed = 3; g.way = lambda: (h.x + 40, h.y); g.fell = True; keys.tap('light'); yield from angry(h, 3); keys.say(); yield from calm(h, 20)
    return c.film(go(), n=400)
def b_fight(level):
    c, h = field(level, 60, 54, ground='sand'); A = Mob(c, 132, 54, 'wolf'); B = Mob(c, 176, 56, 'skeleton'); A.left, B.left = 99, 9
    def go():
        comes(h, A, 30, .8); comes(h, B, 62, .7); yield from h.stand(5); keys.tap('light'); yield from angry(h, 1); keys.tap('light'); yield from angry(h, 2); keys.tap('light'); yield from angry(h, 3)
        gone(c, B, 1.4); D = Mob(c, -10, 54, 'imp', dir='right'); D.left = 4; comes(h, D, 22, 3); yield from calm(h, 2, 'left'); yield from gap_to(h, D, 36, 14); keys.tap('heavy'); G = Mob(c, 190, 55, 'berserker'); G.left = 99; comes(h, G, 33, 2); yield from blast(h, 10); gone(c, D, -1.4)
        yield from calm(h, 1, 'right'); keys.press('light'); yield from storm(h, 9, .6); G.speed = 5; yield from gap_to(h, G, 37, 20); keys.let('light'); G.held_ = True; yield from struck(h, G, 4); keys.stick(1, 1); yield from roll_by(h, min(66, 140 - h.x), 13, 11); h.dir = 'left'; keys.stick(); G.dir = 'right'; yield from pounce(h, G, 6)
        G.held_ = False; G.speed = 2; G.fell = True; comes(h, G, 36, 2); keys.tap('light'); yield from angry(h, 3); yield from calm(h, 15)
    return c.film(go(), n=400)
# ---- c Its Shadow: every flash throws it over the grass behind him; the smaller the cat, the bigger. it is no light, it is what the light leaves out. only a look: it hurts nobody
def within(P, x, y):
    r = False; j = P[-1]
    for i in P:
        if (i[1] > y) != (j[1] > y) and x < (j[0] - i[0]) * (y - i[1]) / (j[1] - i[1]) + i[0]: r = not r
        j = i
    return r
LEN = {1: 47, 2: 76, 3: 110}
def stroke_(P, w0, w1):                                 # a limb: a way of points, thick to thin
    g = line(*P); L = [g(i / 14) for i in range(15)]; a, b = [], []
    for i, p in enumerate(L):
        q, r = L[max(0, i - 1)], L[min(14, i + 1)]; d = math.hypot(r[0] - q[0], r[1] - q[1]) or 1; w = lerp(w0, w1, i / 14); a.append((p[0] - (r[1] - q[1]) / d * w, p[1] + (r[0] - q[0]) / d * w)); b.append((p[0] + (r[1] - q[1]) / d * w, p[1] - (r[0] - q[0]) / d * w))
    return a + b[::-1]
def seen(kind, up, sway):                               # the cat as the light sees it, from the front, laid on the grass: u away from his feet, v across; its ears lie farthest off. up: paws raised 0..1
    both = lambda H: H + [(u, -v) for u, v in H[::-1]]; S = []
    if kind == 1:
        S.append(both([(0, 5), (5, 9), (12, 11), (19, 9), (24, 6.5), (27, 10), (31, 12.5), (35, 12.5), (38, 12), (47, 11.5), (40, 4), (39, 0)])); S.append(stroke_([(4, 6), (5, 17), (14, 22 + sway * 2), (24, 19 + sway * 4), (31, 23 + sway * 5)], 2.6, 1.5))
    elif kind == 2:
        S.append(both([(0, 13), (0, 7), (15, 4), (15, 0)])); S.append(both([(3, 12), (14, 13), (24, 17), (32, 13), (36, 10), (32, 21), (39, 18), (37, 24), (45, 17), (52, 14), (56, 14), (64, 15.5), (76, 18), (63, 8), (58, 5), (57, 0), (15, 0), (15, 3), (3, 7)]))
        if up: S.append(stroke_([(22, 14), (30, 28), (42, 31), (52, 27)], 5, 4.5)); [S.append(stroke_([(50, 27 + a), (56, 27 + a * 1.6), (62, 25 + a * 1.9)], 1.7, .5)) for a in (-4, 0, 4)]
    else:
        mane = []
        for i in range(6): r = i / 5; mane += [(36 + r * 26 - 9, 34 - 10 * r + (3 if i % 2 else 0)), (38 + r * 26, 22 - 7 * r)]
        S.append(both([(0, 17), (0, 9), (18, 5), (22, 0)])); S.append(both([(2, 16), (16, 14), (28, 20), *mane, (66, 14), (69, 17), (66, 24), (74, 21), (73, 26), (81, 21), (87, 21), (98, 26), (112, 27), (104, 17), (94, 8), (90, 5), (89, 0), (20, 0), (18, 5), (2, 9)]))
        for s in (1, -1):
            P = [(24, 9 * s), (35, (31 - 2 * sway) * s), (48, (42 + sway * s * 2) * s), (64, 37 * s)] if up else [(26, 15 * s), (16, 30 * s), (6, 31 * s)]
            S.append(stroke_(P, 7, 5)); e, k = P[-1], (1 if up else -1); [S.append(stroke_([(e[0] - 3 * k, e[1] + a), (e[0] + 7 * k, e[1] + a * 1.6), (e[0] + 15 * k, e[1] + a * 1.7 - 3 * s)], 2.2, .5)) for a in (-5.5, 0, 5.5)]
    return S
@functools.lru_cache(maxsize=400)
def seen_px(kind, up, sway, k, far_):                   # far_ sideways: he looks right or left. k size in twentieths; the picture's ground is seen flat, so what goes away from the eye is short
    S = seen(kind, up, sway); z = k / 20; su, sv = (z, z * .6) if far_ else (z * .62, z * .56); out = []; B = [(min(p[0] for p in P), max(p[0] for p in P), min(p[1] for p in P), max(p[1] for p in P)) for P in S]
    for a in range(0, round(118 * su)):
        for b in range(-round(56 * sv), round(56 * sv) + 1):
            u, v = a / su, b / sv
            if any(q[0] <= u <= q[1] and q[2] <= v <= q[3] and within(P, u, v + .01) for P, q in zip(S, B)): out.append((a, b))
    return out
DARKER = {'l': 'g', 'g': 'n', 's': 'o', 'o': 'u', 'y': 'b', 'W': 'y', 'u': 'w', 'b': 'n', 'n': 'k', 'r': 'w', 'w': 'k'}
class Shade:
    """the shadow of the cat: kind and size a burst; flash() a round: it lies there that frame, each time thrown a little elsewhere; dies(): with the last flash it runs back under his feet"""
    def __init__(s, h): s.h, s.kind, s.size, s.up, s.on, s.step, s.lamp, s.end = h, 1, 1, 0, 0, 0, 0, 0; h.c.each.append(s.draw)
    def flash(s, up=0): s.on = 1; s.up = up; s.step += 1; s.lamp = 1; s.end = 0
    def dies(s): s.end = 4
    def draw(s, sc, t):
        if not s.on and not s.end: return
        k = 1 if s.on else (0, .22, .5, .8)[s.end - 1]; s.on = 0; s.end = max(0, s.end - 1)
        if not k: return
        h = s.h; W = WAY[h.dir]; far_ = W[0] != 0; j = s.step % 4; z = s.size * (1, .9, 1.05, .94)[j] * (1 if far_ else {1: 1.5, 2: .95, 3: .75}[s.kind]); skew = (.05, -.07, .1, -.02)[j]; lay = sc.ground.load(); gw, gh = sc.ground.size; px = {}; night = h.c.sc.night; x0, y0 = round(h.x), round(h.y)
        for a, b in seen_px(s.kind, s.up, (0, 1, 0, -1)[j], round(z * 20), far_):
            a_ = a * k; x, y = (-round(a_) * W[0], math.floor(b + a * skew + .5)) if far_ else (math.floor(b + a * skew * 1.4 + .5), -round(a_) * W[1]); X, Y = x0 + x, y0 + y
            if 0 <= X < gw and 0 <= Y < gh: c = BACK.get(lay[X, Y], 'l'); px[x, y] = ('k' if c == 'n' else 'n') if night else DARKER.get(c, 'n')
        sc.flat(Cell(px, True), x0, y0)
SHADES = {1: ((1, .7), (1, .95), (1, 1.2)), 2: ((1, 1.1), (2, .8), (2, 1.05)), 3: ((1, 1.2), (2, 1), (3, 1))}
def throws(h, n, s, extra=0, last=True):                # burst n: its shadow, bigger each time; on the last two rounds of the third it lifts its paws
    s.kind, s.size = SHADES[h.l][n - 1]; N = ROUNDS[h.l][n - 1] + extra; cue(h.c, 'shadow-' + ('small', 'grows', 'whole')[n - 1])
    def on(r, m):
        s.flash(n == 3 and r >= m - (4 if h.l == 3 else 2))
        if r == m - 1: s.last_ = True
    yield from burst(h, N, on=on, last=False); s.dies(); k = h.cat; k.name = 'kick'; h.i = 2; k.dx = -1; yield from h.c.hold(3); k.name = 'aim'; h.i = 0; yield
class Lamp:                                             # by night every flash shows the field
    def __init__(s, h, sh): s.h, s.s, s.k = h, sh, 0; h.c.each.insert(0, s.d)
    def d(s, sc, t):
        if s.s.lamp: s.k, s.s.lamp = 5, 0
        s.k -= 1
        if s.k > 0: s.h.c.light(s.h.x - 26 * s.h.f, s.h.y, 60 + 10 * s.k); s.h.c.light(s.h.x + 24 * s.h.f, s.h.y, 26 + 6 * s.k)
def pace(h, s, frames, dx=0):                           # held: with each round it lies another way, the paws up and down
    s.kind, s.size = SHADES[h.l][2]; yield from auto(h, frames, on=lambda r, m: s.flash(r // 2 % 2), dx=dx)
    if frames > 6: s.dies()
def c_light(level):
    c, h = field(level, (74, 92, 116)[level - 1], 62); s = Shade(h); a = Mob(c, 158, 62, KIND[level - 1]); a.left = 99
    def go():
        keys.say('EVERY FLASH THROWS ITS SHADOW'); comes(h, a, 30, .5); yield from h.stand(10)
        for n in (1, 2, 3):
            keys.tap('light'); n == 2 and keys.say(('IT GROWS WITH EVERY BURST', 'THAT IS NOT THE SHADOW OF A CAT', 'THAT IS NOT THE SHADOW OF A CAT')[level - 1])
            if n == 3: a.left = ROUNDS[level][2] - 1
            yield from throws(h, n, s); yield from h.stand(5 if n < 3 else 2)
        b = Mob(c, -10, 62, KIND[level - 1], dir='right'); b.left = 99; b.hard = 1; comes(h, b, 34, 1.3); keys.stick(-1, 0); yield from calm(h, 1, 'left'); yield from h.go(-(6, 20, 44)[level - 1]); keys.stick(); yield from h.stand(2); keys.press('light'); keys.say('HELD: WITH EACH ROUND IT JUMPS'); later(c, 32, lambda: setattr(b, 'left', 4)); yield from pace(h, s, 45); keys.let('light'); keys.say(); yield from calm(h, 20)
    return c.film(go(), n=400)
def c_big(level):
    c, h = field(level, 80, 60, ground='lawn'); s = Shade(h); g = Mob(c, 160, 60, 'banger'); g.left = 99
    def go():
        keys.say('THE SHADOW IS ONLY A LOOK'); comes(h, g, 30, .9); yield from h.stand(8)
        for n in (1, 2): keys.tap('light'); yield from throws(h, n, s); yield from h.stand(2)
        g.speed = 1.6; keys.press('light'); yield from pace(h, s, 24, -1); keys.let('light'); g.speed = 3.4; yield from calm(h, 1); yield from gap_to(h, g, 33, 20); g.held_ = True; yield from struck(h, g, 4); keys.stick(1, 0); yield from roll_by(h, 56, 12, 11); h.dir = 'left'; keys.stick(); g.held_ = False; g.speed = 2.4; comes(h, g, 34, 2.4); yield from h.stand(4)
        keys.say('HE TURNS, IT FALLS THE OTHER WAY'); keys.tap('light'); g.left = ROUNDS[level][2] + 1; g.speed = .5; yield from throws(h, 3, s, 3); keys.say(); yield from calm(h, 20)
    return c.film(go(), n=400)
def c_fight(level):
    c, h = field(level, 98, 62, night=True); s = Shade(h); Lamp(h, s); A = Mob(c, 164, 60, 'wolf'); A.left = 9
    def go():
        comes(h, A, 34, .8); yield from h.stand(5); keys.stick(1, 0); yield from h.go(12); keys.stick()
        for n in (1, 2): keys.tap('light'); yield from throws(h, n, s); yield from h.stand(1)
        B = Mob(c, -8, 63, 'imp', dir='right'); B.left = 8; comes(h, B, 30, 2.4); keys.stick(-1, 0); yield from calm(h, 1, 'left'); yield from h.go(-24, run=True); keys.stick(); keys.tap('light'); yield from throws(h, 3, s)
        D = Mob(c, 186, 61, 'skeleton', dir='left'); D.left = 99; comes(h, D, 30, 3); keys.stick(1, 0); yield from calm(h, 3, 'right'); keys.stick(); yield from gap_to(h, D, 60, 24); keys.tap('heavy'); s.kind, s.size = 3, 1.05; later(c, 5, lambda: s.flash(1)); later(c, 6, lambda: s.flash(1)); later(c, 7, s.dies); D.left = 5; yield from blast(h, 8); D.left = 3; C = Mob(c, 196, 62, 'ogre', dir='left'); C.left = 99; comes(h, C, 36, 1.4); keys.press('light'); yield from pace(h, s, 12); keys.let('light')
        keys.stick(1, 0); yield from h.roll(34, 12); keys.stick(); h.act = 'cat_idle'; C.speed = 2.8; yield from gap_to(h, C, 38, 24); C.held_ = True; yield from struck(h, C, 4); yield from calm(h, 2); yield from pounce(h, C, 9); C.held_ = False; C.speed = .4
        keys.tap('light'); C.left = 9; yield from throws(h, 3, s); yield from calm(h, 17)
    return c.film(go(), n=400)
# ---- looking up and down
def rake_ud(h, which, k=1.0, fur=False):                   # the same paws where he looks: over his head and partly behind it, or below his feet
    c, l, q = h.c, h.l, h.cat; w = WAY[h.dir][1]; q.ears = q.lash = 1; h.act, h.i = 'cat_aim', 2; A = (205, 335) if w < 0 else (155, 25); A = A[::-1] if which == 2 else A
    for i in range(3): q.dx = -2; q.paws = [(A[0], 9)]; yield
    h.i = 3; cue(c, 'paw'); R = 21 * k; y = h.y + w * 15 + (4 if w > 0 else 0)
    if fur: B = [270 + (a - 270) * 1.05 + 14 * (which * 2 - 3) for a in A] if w < 0 else [90 + (a - 90) * 1.05 + 14 * (3 - which * 2) for a in A]; crest(c, (h.x, y - 2), arc(0, -4 - w * 11 * k, 20 * k, 17 * k, *B), 11, l, 9, z=5 if w < 0 else 16, side=(-1 if A[1] > A[0] else 1))
    elif which < 3: ribbon(c, (h.x, y), arc(0, -4 - w * 7 * k, R, 11 * k, *A), 4.6 * k, l, 8)
    else: [ribbon(c, (h.x, y + g / 9), arc(0, -4 - w * 9 * k, R, 13 * k, a0, 270 if w < 0 else 90), 4.6 * k, l, 8) for g, a0 in enumerate((A[0] - 12 * w * -1, A[1] + 12 * w * -1))]
    for i in range(2):
        q.dx = 7; h.y += w; q.paws = [(lerp(A[0], A[1], (i + 1) / 2), 13)]
        if i:
            for g in c.foes:
                if not g.hidden and abs(g.x - h.x) < 16 and 0 < (g.y - h.y) * w < 34 * k: big = which == 3 or fur and which == 2; g.hit(0, (3.6 if big else .5) * w, 2.4 if big else 0, 18, size=1.2); furrows(c, g, l, (.5, -.5, 0)[which - 1]); cue(c, 'claw-contact'); h.landed(g, 1); fur and which == 2 and later(c, 3, lambda g=g: gone(c, g))
            fluff(h, 3, 2, (h.x + 6, 10 if w < 0 else 2)); c.stop = 2 if which == 3 else 0
        yield
    for i in range(3): yield
    q.paws = []; h.i = 0; yield
def updown(kind):
    def fn(level):
        c, h = field(level, 88, 62 if kind != 'c' else 54, 'up'); s = Shade(h) if kind == 'c' else None
        def half(d):
            w = WAY[d][1]; g = Mob(c, 88, h.y + w * (46 if kind != 'c' else 30), 'imp', dir='left'); g.left = 99; near_ = 22 if w > 0 else 21; g.way = lambda: (h.x, h.y + w * (near_ if kind != 'c' else 28)); g.speed = 1.2 if kind == 'a' else .5; yield from h.stand(4 if d == 'up' else 2, d)
            if kind == 'a':
                g.y = h.y + w * 34; keys.tap('light'); yield from burst(h, 3, last=False); g.speed = 4
                for _ in range(9):
                    if abs(g.y - h.y) <= near_ + 1: break
                    yield
                g.held_ = True
                for n in (1, 2, 3): keys.tap('light'); yield from rake_ud(h, n)
                for _ in range(6): yield
                if d == 'up': g.left = 2; keys.tap('light'); yield from burst(h, 3, last=False)
                g.left = 0; h.landed(g)
            elif kind == 'b':
                for n in (1, 2, 3):
                    keys.tap('light'); k = h.cat; k.want = RISE[n - 1]; fluff(h, n + 1, 2, (h.x, 14 if w < 0 else 6)); cue(c, ('coat-rises', 'growl', 'hiss')[n - 1])
                    if n == 3: g.speed = 1.4; g.hard = 1; g.way = lambda: (h.x, h.y + w * (25 if w < 0 else 30))
                    yield from burst(h, (4, 4, 7)[n - 1], last=False, wide=n - 1)
                g.speed = 6; yield; yield; g.held_ = True; cue(c, 'swipe'); yield from rake_ud(h, 1, 1.25, True); cue(c, 'swipe'); yield from rake_ud(h, 2, 1.25, True); k.want = 0
            else:
                for n in (1, 2, 3):
                    keys.tap('light'); n == 3 and setattr(g, 'left', 6); yield from throws(h, n, s)
                    if n < 3: yield from h.stand(2)
            yield from calm(h, 6)
        def go():
            keys.say('LOOKING UP'); keys.stick(0, -1); yield from half('up'); keys.stick(0, 1); keys.say('LOOKING DOWN'); yield from h.go(0, 6 if kind == 'c' else -14, face='down', v=2); keys.stick(); yield from half('down'); keys.say(); yield from calm(h, 12)
        return c.film(go(), n=400)
    fn.__name__ = kind + '_updown'; return fn
def trim(fn, tail=15):                                  # a clip is as long as its script
    def g(level):
        keys_n = {}; old = Field2.film
        def film(c, script, n=400):
            end = [n]
            def run_(): yield from script; end[0] = min(n, len(c.sc.frames) + 1)
            fr = old(c, run_(), n=n); CUES_OF[fn.__name__, level] = [q for q in CUES if q[0] < end[0]]; return fr[:end[0]]
        CUES.clear(); Field2.film = film
        try: return fn(level)
        finally: Field2.film = old
    return g
CUES_OF = {}
SCENES = {k: trim(v) for k, v in {**{q + '_updown': updown(q) for q in 'abc'}, **{n: globals()[n] for n in ('arms', 'a_light', 'a_big', 'a_fight', 'b_light', 'b_big', 'b_fight', 'c_light', 'c_big', 'c_fight')}}.items()}; LEVELS = {**{s + '_big': (2,) for s in 'abc'}, **{s + '_fight': (3,) for s in 'abc'}, **{s + '_updown': (2,) for s in 'abc'}}
