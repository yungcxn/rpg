# ploughwheat.py: the Plough, a Turned Under with wheat (the user 2026-12-25): old gold grows out of every furrow and stands 4, 6, 8 s; who lands or walks in there gets the game's stun, its stacks run
# out one by one, then it walks free. Heavy: the row falls shut over who is still in it. No grass: what is turned back is earth and broken straw, so it fits any ground. The moves are plough.py's a
from scene import *
import plough as K
from rot import fx
import show
FIELD = {1: 120, 2: 180, 3: 240}; STACKS = {1: 2, 2: 3, 3: 3}; STACK = 15      # frames a field stands; stacks a furrow gives; frames a stack holds (the game's half second)
WHEAT = {1: dict(h=8, ear=3, step=3, ranks=(-1.6, 2.6), stem='uou', dark='w', awn='s'), 2: dict(h=12, ear=4, step=3, ranks=(-1.8, 3.2), stem='uwu', dark='w', awn='o'), 3: dict(h=14, ear=5, step=5, ranks=(1.4,), stem='nwn', dark='k', awn='s')}
DRY = dict(s='u', o='w', W='o', u='w', r='w')
def whirl(k): p = Image.open(os.path.join(ROOT, 'assets/sheet.png')).convert('RGBA').load(); back = {v: c for c, v in show.RGB.items() if c in 'kwnruglosipbyeW'}; return {(x - 3, y): back[p[k * 16 + x, 49 * 16 + y][:3]] for x in range(16) for y in range(16) if p[k * 16 + x, 49 * 16 + y][3]}
WHIRL = [whirl(k) for k in (21, 22, 23, 24)]
def stun(f, n):                                       # the game's: it stands still a while a stack, they drop one by one, none is added while it stands
    c = f.c; W = WHEAT[c.me.level]; tall = W['h'] + W['ear'] + 3
    if getattr(f, 'stuns', 0) or f.hidden: return
    f.stuns = n; f.stun0 = c.t; f.stuck = True; f.held_ = True; f.stunned = 0
    def d(sc, t):
        if f.hidden or not f.stuns: return
        if t - f.stun0 >= STACK:
            f.stuns -= 1; f.stun0 = t
            if not f.stuns: free(f); return
        for i in range(f.stuns): sc.put(Cell(WHIRL[t // 5 % 4], True), f.x, f.y + 3, lift=max(26 if f.big else 17, tall) + i * 3 + max(0, f.lift) + (2 if t - f.stun0 < 2 and i == f.stuns - 1 and n == f.stuns else 0), shadow=False, z=7 + i * .1)
    c.each.append(d)
def free(f):
    f.stuck = f.held_ = False; f.sinkto = 0; f.row and f in f.row.full and f.row.full.remove(f); f.freed = f.row; f.row = None; f.way = getattr(f, 'then', None) or f.way
def taken(c, pl, rows, f, big=None):                  # the share under a foe: up it goes, turns over, and lands on its feet in the furrow
    row = min(rows, key=lambda r: abs(r.y(f.x) - f.y)); way = pl.me.f; f.then = f.way; n = STACKS[pl.level]
    if f.big: f.hit(.5 * way, stun=6); f.y = row.y(f.x) + 1; c.thud(f.x, f.y, 1, False); caught(f, row, n); return
    f.hit(.9 * way, up=3.4, spin=-24 * way, stun=40, size=1.2); y0 = f.y; f.stuck = True
    def fall():
        for i in range(40):
            f.y = lerp(y0, row.y(f.x) + 1, min(1, i / 12)); yield
            if f.lift <= .3 and i > 6: break
        f.turn = f.spin = 0; f.lift = 0; f.vx = f.vy = f.vu = 0; c.burst('dirt', f.x, f.y, 2, 6, 1.4, lift=1.6, shape='chip', rest=20, glow=False); caught(f, row, n)
    c.go(fall())
def caught(f, row, n): f.row = row; f.sinkto = 2; f.vx = f.vy = 0; f in row.full or row.full.append(f); stun(f, n)
OldRow, OldSod = K.Row, K.Sod
class Sod(OldSod):                                    # no grass on it: earth, and straw trodden flat
    def cell(s, hump=0):
        q = super().cell(hump)
        if s.a >= 148: return {a: 'w' if v == 'g' else v for a, v in q.items()}
        out = {}
        for (x, y), v in q.items():
            if v in 'lg' and s.a > 12: v = K.earth(x, y, s.seed, -.1)
            elif v in 'lg': n = noise2((x + y) // 3, y, s.seed); v = 's' if n > .95 else 'o' if n > .87 else 'u' if n > .52 else 'w'
            out[x, y] = v
        return out
def c_foes(row): return [f for f in row.c.foes if not f.hidden and f.lift <= 1 and abs(f.y - row.y(f.x)) < 6]
class Field(OldRow):
    """a furrow and the wheat in it: every column has its own hour, so it comes up behind the share and dies the same way"""
    def __init__(s, c, h=2.6, n=8, **k): super().__init__(c, h, n, **k); s.L = c.me.level; s.born = {}; s.pull = 0; s.stand = FIELD[s.L]; s.down = {}; s.t = 0; s.tall = 1
    def cut(s, x, y):
        super().cut(x, y)
        for q in s.cols: s.born.setdefault(q, s.c.t)
    def raise_(s, a): super().raise_(158); s.pull = {60: .4, 92: .75, 112: 1, 70: .55, 104: 1}[a]
    def closed(s, o):
        for q in range(o.x0, o.x1 + 1) if any(not e.shut for e in s.sods) else s.cols: s.down[q] = True
        m = (o.x0 + o.x1) / 2; s.c.burst('ssou', m, o.y - 2, 3, 4 if s.L < 3 else 3, 1.5, lift=1.9, shape='flake', rest=22, life=26, glow=False); s.c.burst('sou', m, o.y - 2, 5, 1 + s.L, 1.2, lift=2.2, shape='quill', rest=24, life=30, glow=False)
        for f in c_foes(s):                           # whoever is in there, stunned or not
            if abs(f.x - m) <= s.n * .8 + 2 and f not in s.full: s.full.append(f)
        super().closed(o)
    def step(s):
        s.t += 1; c = s.c
        if s.born and s.life is None and c.t - max(s.born.values()) > s.stand + 26: s.life = 30
        for f in c.foes:                              # who walks in there has it as well
            if s.has(f.x) and s.life is None and not f.hidden and f.lift <= 0 and abs(f.y - s.y(f.x)) < 5 and not getattr(f, 'stuns', 0) and getattr(f, 'freed', None) is not s and not f.stuck and s.age(round(f.x)) > 10: f.then = getattr(f, 'then', None) or f.way; caught(f, s, STACKS[s.L])
        if s.L == 2 and s.cols and s.life is None and c.t % 9 == 0: x = random.choice(list(s.cols)); s.age(x) > 20 and c.bit(x, s.cols[x] + 3, 13, .1, .1, 0, .12, 30, 'so', shape='dot', rest=30, glow=False)
        if s.L == 3 and s.cols and s.life is None and c.t % 6 == 0: x = random.choice(list(s.cols)); s.age(x) > 20 and c.rise_('ember', x, s.cols[x], 17, 1, 1, .5, 26, shape='flake')
        super().step()
    def age(s, x): return s.c.t - s.born.get(x, s.c.t)
    def flat(s, sc):
        super().flat(sc)
        if not s.cols or s.life is not None and s.life < 4: return
        W = WHEAT[s.L]; L_ = s.L; c = s.c; me = c.me; lo, hi = min(s.cols), max(s.cols); fold = {x: o.a for o in s.sods for x in range(o.x0, o.x1 + 1)}; bodies = [(f.x, f.y, f.w * .42) for f in c.foes if not f.hidden and f.lift < 6] + [(me.x, me.y, 4)]
        for n, dy in enumerate(W['ranks']):
            px, stalks = {}, []; Y = round(sum(s.cols.values()) / len(s.cols) + dy); L = s.L; step = W['step']
            for x, y in s.cols.items():
                if x in s.down or x - lo < 2 or hi - x < 2: continue
                q = noise2(x, n, s.seed); a = s.age(x) - 3 - 9 * q; g = min(1, a / 9); g = g * (1 + .22 * math.sin(min(1, a / 16) * math.pi)) if a > 0 else 0; dead = max(0, min(1, (s.age(x) - s.stand - 10 * q) / 20)); f_ = fold.get(x, 180); shut = max(0, min(1, (f_ - 15) / 80)) if f_ < 95 else 1
                if g <= 0: continue
                near_ = min((max(0, min(1, (abs(x - bx) - r) / 3)) for bx, by, r in bodies if -4 < y + dy - by < (7 if L < 3 else 19)), default=1); low = 1 if dy < 0 else lerp(.5 if L < 3 else .4, 1, near_); rim = min(1, .45 + min(x - lo, hi - x) / 11) * s.tall
                h = W['h'] * (.62 + .55 * soft(x * 1.1, n * 9, s.seed + 3) + .3 * (q - .5)) * g * low * rim * (.35 + .65 * shut) * (1 - .55 * dead); way = 1 if me.x > x else -1
                lean = 9 * math.sin(c.t * .085 + x * .07 + n) + 22 * (q - .5) + 30 * s.pull * way + 60 * dead * (1 if q > .5 else -1) - 60 * (1 - shut) * way + (1 - near_) * 24 * (1 if x > min(bodies, key=lambda b: abs(b[0] - x))[0] else -1)
                if L == 3 and not s.pull and not dead: t_ = min((f for f in c.foes if not f.hidden), key=lambda f: abs(f.x - x), default=None); lean += 0 if t_ is None else max(-13, min(13, (t_.x - x) * .5))
                for j in range(round(h * .55)): px[x + round(math.sin(math.radians(lean * .5)) * j), round(y + dy - Y - j)] = W['dark'] if noise2(x, j // 3, 5) > .22 else 'u' if L < 3 else 'n'      # the dark between them
                if (x + round(noise2(x // step, n, 8) * (step - 1))) % step == 0: stalks.append((noise2(x, n, 6), x, y + dy - Y, h, lean, dead, q, g))
            for _, x, y, h, lean, dead, q, g in sorted(stalks):
                at = lambda j: (round(x + math.sin(math.radians(lean * min(1.4, j / max(1, h)))) * j), round(y - math.cos(math.radians(lean * min(1.4, j / max(1, h)))) * j)); m = lambda v: DRY.get(v, v) if dead > .25 else v; stem = W['stem'][int(q * 97) % 3]; H_ = round(h); E = 0 if g < .6 else W['ear'] if dead < .6 else 1; side = 1 if lean >= 0 else -1
                for j in range(H_): px[at(j)] = m(stem if j < h * .7 else 'o')
                ear = {}
                for j in range(E):
                    X, Z = at(H_ + j); ear[X, Z] = m('W' if s.pull > .7 and j % 2 or L == 3 and (c.t // 3 + x) % 31 == j else 's'); ear[X + side, Z] = m('s' if j % 2 and L > 1 else 'o')
                    if L == 3 and j % 2: ear[X - side, Z - 1] = m('o')
                for X, Z in list(ear):
                    for d1, d2 in ((-1, 0), (1, 0), (0, 1)): (X + d1, Z + d2) in ear or px.__setitem__((X + d1, Z + d2), W['dark'])
                px.update(ear)
                if E > 1: X, Z = at(H_ + E); px[X, Z] = m(W['awn']); L > 1 and px.setdefault((X + side, Z - 1), m('o'))
            if not px: continue
            g_ = ink(px); sc.put(Cell(g_ if s.life is None else {q: v for q, v in g_.items() if soft(q[0], q[1], s.seed) < s.life / 26}, True), 0, Y, shadow=False, z=.6 if dy > 0 else 0)
K.Row, K.Sod, K.taken = Field, Sod, taken
def rows(c, L):                                       # three side by side: the near ones lower, one sees over them
    R = _rows(c, L)
    if L == 3: R[1].tall, R[2].tall = .84, .68
    return R
_rows = K.new_rows; K.new_rows = rows
def clap(me, rows_, L):                              # the held heavy, and what is said the moment he lets go
    for i, _ in enumerate(K.clap(me, rows_, max(2, L), L == 3)): i == 11 * max(2, L) + 5 and keys.say('let go: every row falls shut'); yield
def begin(L, x=76, y=52): c, me, pl = K.actors(L, x, y); pl.R = 50; pl.x = x - 50; return c, me, pl
def crab(c, x, y, way=None, speed=1.2): f = K.Foe_(c, x, y); f.way = way; f.speed = speed; return f
def after_(me, dx, dy=2): return lambda: (me.x + dx, me.y + dy)
def ended(c, g, n):
    end = []
    def all_():
        yield from g
        for r in c.rows: r.life = min(r.life or 20, 20)
        for p in c.pieces: p.rest = min(p.rest, p.lie + 14)
        yield from wait(18)
        while c.pieces and any(p.lie <= p.rest for p in c.pieces) and len(c.sc.frames) < n - 7: yield
        end.append(len(c.sc.frames) + 6)
    fr = c.film(all_(), n=int(os.environ.get('DEV') or n)); os.environ.get('DEV') and print('ends', end); return fr[:max(end or [n])]
def field(L):                                         # one field from its first ear to its last
    c, me, pl = begin(L, 60, 56); a = crab(c, 78, -10, (78, -10), 1)
    def go():
        keys.say('light held: out of the cut grows wheat'); keys.stick(1); yield from K.pull(me, 88, 22, speed=1.9); keys.stick(); a.way = (78, 60); a.speed = 1.6; yield from me.stand(10)
        keys.say(f'who walks in is stunned: {STACKS[L]} stack' + 's' * (L > 1)); a.then = (78, 130); yield from me.stand(FIELD[L] - 104); keys.say(f'{FIELD[L] // 30} seconds, then it is only straw'); yield from me.stand(44)
    if L < 3: return ended(c, go(), 240)
    fr = ended(c, go(), 290); cut = max(0, len(fr) - 238); keys.LOG[:] = [(max(0, e[0] - cut), *e[1:]) for e in keys.LOG]; return fr[cut:]       # its 8 s are longer than a clip: it starts in the cut
def a_light(L):
    c, me, pl = begin(L); A = crab(c, 38, 58, after_(me, -25), 1.0); B = crab(c, 8, 50, after_(me, -38, -1), 1.0)
    def go():
        keys.say('they follow him. the plough lies behind them'); yield from me.stand(9); keys.stick(1); yield from K.limp(me, 6); keys.stick(); keys.say('light: he pulls. they land in the wheat'); r1 = yield from K.yank(me)
        keys.say('stunned: half a second a stack, then free'); yield from me.stand(16); C = crab(c, 186, 74, after_(me, 28, 26), 1.7); D_ = crab(c, 198, 80, after_(me, 42, 30), 1.7); yield from me.stand(8); keys.say('light held: he walks, a long row behind him')
        yield from K.swing(me, 'left', 11, 14, 26); keys.stick(-1); yield from K.pull(me, -66, 22, speed=1.5); keys.stick(); keys.say('stacks gone: they walk on, out of it'); yield from me.stand(34); [f.hidden or f.wreck(1.3) for f in c.foes]; keys.say(); yield from me.stand(6); yield from K.home(me, 76, 52)
    return ended(c, go(), 240)
def b_heavy(L):
    c, me, pl = begin(L); crab(c, 40, 58, after_(me, -25), 1.0); crab(c, 10, 50, after_(me, -38, -1), 1.0)
    def go():
        yield from me.stand(8); r1 = yield from K.yank(me); keys.say('heavy: the row falls shut over them'); yield from me.stand(5); yield from K.heel(me, r1, 1.5); yield from me.stand(3); keys.say()
        A = crab(c, 186, 56, after_(me, 25), 2.4); B = crab(c, 199, 62, after_(me, 37), 2.4); keys.stick(-1); yield from K.swing(me, 'left', 11, -4, 3); yield from K.limp(me, -14, run=True); keys.stick(); yield from me.stand(8); r2 = yield from K.yank(me, 12, 14); A.then = (150, 116); B.then = (134, 122); A.speed = B.speed = 1.6
        keys.say('too late: the stacks ran out, they left' if L < 3 else 'out of one row, into the next: stunned'); yield from me.stand(15 * STACKS[L] - 2); yield from K.heel(me, r2, 1.5); keys.say(); yield from K.swing(me, 'right', 11, 76 - me.x, 52 - me.y); yield from me.stand(3)
    return ended(c, go(), 240)
def held(L):
    c, me, pl = begin(L, 66); crab(c, 30, 58, after_(me, -25), 1.0); crab(c, 0, 50, after_(me, -38, -1), 1.0)
    def go():
        yield from me.stand(6); r1 = yield from K.yank(me); G = [crab(c, 186 + 12 * i, 84 - 6 * i, after_(me, 28 + 13 * i, 1 - 2 * i), 2.6) for i in range(min(3, 1 + L))]; yield from K.swing(me, 'left', 11, 18, 26); [crab(c, -8 - 13 * i, 54, (46 - 16 * i, 54), 1.7) for i in range(1 + (L > 1))]; yield from me.stand(12); r2 = yield from K.yank(me, 14, 14)
        keys.say('heavy held: all the wheat bows to him'); yield from clap(me, r1 + r2, L); [setattr(f, 'way', (-40 if f.x < 88 else 216, f.y)) or setattr(f, 'speed', 2.6) for f in c.foes]; yield from me.stand(4); keys.say(); yield from K.home(me, 66, 52)
    return ended(c, go(), 240)
def big(L):
    c, me, pl = begin(L); A = K.Foe_(c, 26, 56, True); A.way = after_(me, -24); A.speed = .9; crab(c, 0, 48, after_(me, -40, -2), 1.1)
    def go():
        keys.say('a big one is not thrown, but it is stunned'); yield from me.stand(14); r1 = yield from K.yank(me); yield from me.stand(34); keys.say('its stacks run out: it walks free'); yield from me.stand(26); keys.say('heavy held: the row shuts on its legs'); yield from clap(me, r1, 2); keys.say(); yield from me.stand(4); yield from K.home(me, 76, 52); yield from me.stand(8)
    return ended(c, go(), 240)
SCENES = dict(field=field, light=a_light, heavy=b_heavy, held=held, big=big); LEVELS = {'big': (2,)}
