# swap.py: he changes his weapon, three ways, each through all eight. a: each comes its own way. b: he shakes it off, its pieces whirl round him and
# close as the next. c: a flat bound, no stop: the old one stays behind, his shadow in the air already carries the next. build.py swap
# him: one actor at a time out of the chapters' own classes; what a chapter adds to the stage goes with it.
from scene import *
import importlib.util
def mine(name):                                      # by its path: mobs/ has a body and a night too
    q = importlib.util.spec_from_file_location(f'wolf_{name}', os.path.join(MINE, f'{name}.py')); m = importlib.util.module_from_spec(q); q.loader.exec_module(m); return m
claws, night, trap, tree, steel, bone, voice, pack, body = map(mine, ('claws', 'night', 'trap', 'tree', 'steel', 'bone', 'voice', 'pack', 'body')); Field, Hound, SLOTS = pack.Field, pack.Hound, pack.SLOTS
MAKE = dict(claws=claws.Claws, night=night.Nox, trap=trap.Jaw, tree=tree.Woods, steel=steel.Steel, bone=bone.Beast, voice=voice.Beast, pack=Wolf)
ORDER = ('claws', 'night', 'trap', 'tree', 'steel', 'bone', 'voice', 'pack')
TUFT = ('uuw', 'pnw', 'pnk')
class Dead(list):                                    # night's marks take themselves off the stage
    def __init__(s, c): super().__init__(); s.c = c
    def append(s, d): s.c.each = [f for f in s.c.each if f is not d]
class Sheet:                                         # takes what an actor draws, as px round a place
    def __init__(s, x, y): s.x, s.y, s.L = round(x), round(y), []
    def flat(s, *a, **k): pass
    def put(s, cell, x, y, lift=0, flip=False, shadow=True, z=0): cell = cell.flip() if flip else cell; s.L.append((y + z, len(s.L), {(a + round(x) - s.x, b + round(y) - round(lift) - s.y): c for (a, b), c in cell.px.items()}))
    def px(s): o = {}; [o.update(p) for _, _, p in sorted(s.L, key=lambda q: q[:2])]; return o
class Him(Act):
    """a: the actor who is on; tone(q, letter) -> letter or None: how each px of the weapon shows while it comes or goes (None: the bare body there)"""
    def __init__(s, c, x, y, level, name): super().__init__(c, {}, x, y, 'right'); s.level, s.a, s.tone, s.own, s.hounds, s.cast = level, None, None, [], [], None; c.acts.append(s); s.take(name, 'right', x, y, home=True)
    def take(s, name, dir=None, x=None, y=None, home=False):   # the next one is on, in the pose the last one stood in
        c, old = s.c, s.a; x, y = x or old.x, y or old.y; dir = dir or old.dir
        c.each[:] = [f for f in c.each if f not in s.own]
        before = list(c.each); a = MAKE[name](c, x, y, s.level, dir=dir); c.acts.remove(a); new = [f for f in c.each if f not in before]; s.own = [lambda sc, t, f=f: f(sc, t) if s.a is a and s.tone is None else None for f in new]; c.each[:] = [f for f in c.each if f not in new] + s.own; s.name, s.a = name, a; c.me = a
        if old: a.p, a.lift, a.calm = old.p, old.lift, False
        if name == 'pack': a.tone = pack.CLAWS[s.level]; s.hounds = [Hound(c, x + p * a.f, y + q, s.level, i, a.f) for i, (p, q) in enumerate(SLOTS[s.level])]; [setattr(h, 'slot', SLOTS[s.level][i]) for i, h in enumerate(s.hounds)]
        return a
    def tick(s): s.a.tick()
    def bare(s): a = s.a; return beast.cell(a.dir, s.level, a.live(), a.breath)[0]
    def full(s): q = Sheet(s.a.x, s.a.y - s.a.lift); s.a.draw(q); [h.draw(q) for h in s.hounds]; return q.px()
    def loose(s): b, f = s.bare(), s.full(); return {q: v for q, v in f.items() if b.get(q) != v}
    def draw(s, sc):
        a = s.a
        if s.tone is None and s.cast is None: a.draw(sc); return
        b = s.bare(); q = Sheet(a.x, a.y - a.lift); a.draw(q); f = q.px(); o = dict(b)
        for q in {*b, *f}:
            if f.get(q) == b.get(q): continue
            v = s.tone(q, f.get(q)) if s.tone else f.get(q)
            if v == '-': o.pop(q, 0)                 # the weapon's shape hides the body here
            elif v: o[q] = v
        if s.cast is None: sc.flat(Cell({(x, y): 'g' for x in range(-13, 14) for y in range(-2, 4) if (x / 12) ** 2 + ((y - .5) / 2.8) ** 2 <= 1}), a.x, a.y)
        else: sc.flat(Cell(s.cast, True), a.x, a.y + 1)
        sc.put(Cell(o, True), a.x, a.y, lift=a.lift, shadow=False, z=.5)
def stage_(level, x=70, y=68): c = Field(5); c.lv = level; c.dead_ = Dead(c); return c, Him(c, x, y, level, 'claws')
def none(q, v): return None
def lumps(c, him, px, n=5, power=1.0, rest=26, up=1.4):          # what comes off him falls beside him in whole pieces
    a = him.a
    for p, mx, my in parts(Cell(px), n, 3) if px else ():
        if len(p) > 3: c.pieces.append(Piece(p, a.x + mx, a.y + random.uniform(-3, 3), max(1, a.lift - my), (mx * .09 + (1.1 if mx >= 0 else -1.1) * random.uniform(.6, 1.3)) * power, random.uniform(-.2, .3), random.uniform(.4, up), g=.34, spin=random.choice((-.16, .13, .2)), rest=rest, bounce=.2, z=-1))
def sunk(c, x, y, px, n=16, dark=True):              # left behind: it goes dark, tears and sinks into the grass
    t0 = c.t; sd = random.randrange(99)
    def d(sc, t):
        k = (t - t0) / n
        if k >= 1 or not px: return
        lo = max(b for _, b in px); q = {(a, b + round(k * k * 14)): ('k' if dark and k > .25 else v) for (a, b), v in px.items() if soft(a, b, sd) > k * 1.1 - .2}
        sc.put(Cell({p: v for p, v in q.items() if p[1] <= max(2, lo)}, True), x, y, shadow=False, z=-3)
    c.each.append(d)
def upto(h, l, seed=0):                              # shows up to a torn height h, its front dark with a pale rim
    def tone(q, v):
        e = h - (-q[1]) - (soft(q[0] * 1.3, q[1], 7) - .5) * 9
        if e < 0: return None
        return ('W' if l == 3 else 'b') if e < 1.2 else 'k' if e < 4 and v else v or '-'
    return tone
# ---- b: his shake. the pieces of the old one whirl round him as fur and close as the next
def tiles(px, m=3):
    T = {}
    for (x, y), v in px.items(): T.setdefault((x // m, y // m), {})[x % m, y % m] = v
    return [(a * m, b * m, p) for (a, b), p in sorted(T.items(), key=lambda q: (q[0][1], q[0][0]))]
def whirl(c, him, A, B, n=19):                       # the pieces of A run together into locks of his fur, go round the upright through him, and part again into B
    t0 = c.t; A, B = tiles(A, 4), tiles(B, 4); l = him.level; N = (9, 12, 15)[l - 1]; L = []; mean = lambda T: (sum(q[0] for q in T) / len(T) + 1.5, sum(q[1] for q in T) / len(T) + 1.5)
    if not A or not B: return
    split = lambda T, i: sorted(T, key=lambda q: math.atan2(q[1] + 16, q[0]))[i * len(T) // N:(i + 1) * len(T) // N] or [T[i % len(T)]]
    for i in range(N): a, b = split(A, i), split(B, i); L.append((a, b, mean(a), mean(b), noise2(i, 3), noise2(i, 9)))
    side = lambda x: 0 if x >= 0 else math.pi
    def d(sc, t):
        front, back = {}, {}; x0, y0 = him.a.x, him.a.y
        if t - t0 >= n: return
        for a, b, ma, mb, w, r in L:
            u = max(0, min(1, (t - t0 - w * 3) / (n - 4))); e = u * u * (3 - 2 * u); s_ = math.sin(math.pi * u); rad = lerp(abs(ma[0]), abs(mb[0]), e) * (1 - s_ * .5) + s_ * (17 + 7 * r)
            th = lerp(side(ma[0]), side(mb[0]) + 2 * math.pi, e); y = lerp(ma[1], mb[1], e) * (1 - s_) + s_ * (-6 - 30 * w); at = lambda q: (math.cos(q) * rad, y + math.sin(q) * rad * .3); to = front if math.sin(th) >= -.05 else back; x_, y_ = at(th)
            away = min(1, u / .26) if u < .5 else min(1, (1 - u) / .2)                       # 0 whole pieces, 1 one lock
            if away < 1:
                for p, q, px in (a if u < .5 else b):
                    if noise2(p, q, 5) < away * .8: continue
                    m = ma if u < .5 else mb; X, Y = x_ + (p - m[0]) * (1 - away * .7), y_ + (q - m[1]) * (1 - away * .7); [to.__setitem__((round(X) + i, round(Y) + j), v) for (i, j), v in px.items()]
            if away > .45:
                T = (('u', 'w', 'r'), ('b', 'n', 'u'), ('i', 'p', 'n'))[l - 1]; K = round((7 + 5 * r + l) * away); wide = (1.5 + .35 * l) * away
                for k in range(K * 2, -1, -1):
                    f = k / (K * 2); q = th - f * K * .062; X, Y = at(q); h = wide * math.sin(min(1, .25 + f * 1.1) * math.pi) ** .7 if f < .7 else wide * (1 - f) * 2; Y += math.sin(f * 5 + r * 6) * f * 2; g = front if math.sin(q) >= -.05 else back
                    for j in range(-3, 4):
                        if abs(j) <= h: g[round(X), round(Y) + j] = T[0] if j < -h * .3 else T[1] if r < .8 or j > 0 else T[2]
        for px, z in ((front, 2), (back, -2)):
            if px: sc.put(Cell(ink(px), True), x0, y0, shadow=False, z=z)
    c.each.append(d)
def shaken(c, him, name):
    a = him.a; yield from a.play(Key(body.CROUCH, 4, how='both')); A = him.loose(); old = him.hounds; him.hounds = []; [setattr(h, 'hidden', True) for h in old]
    for h in old: c.acts.remove(h); c.pack.remove(h)
    rest = him.take(name); rest.p, rest.calm = rest.rest, True; B = him.loose(); rest.p, rest.calm = body.CROUCH, False; him.tone = none; [setattr(h, 'hidden', True) for h in him.hounds]; whirl(c, him, A, B); c.dust(rest.x - 8, rest.y, 4, -1); c.dust(rest.x + 8, rest.y, 4, 1)
    for i, k in enumerate((1.1, -1.2, 1.2, -1)): body.fur(c, rest.x, rest.y, 16, 1 + him.level, him.level, 2.2); yield from rest.play(Key(body.SHAKE(k), 3, how='both'))
    yield from rest.play(Key(rest.rest, 5, how='both')); him.tone = None; [setattr(h, 'hidden', False) for h in him.hounds]; rest.calm = True; rest.flash = 1; c.jolt = max(c.jolt, him.level); c.thud(rest.x, rest.y, .3 + .15 * him.level)
def b(level):
    c, him = stage_(level, 88)
    def s():
        yield from him.a.stand(9)
        for n in ORDER[1:] + ORDER[:1]: yield from shaken(c, him, n); yield from him.a.stand(6)
    return pack.film(c, s())
# ---- c: inside a bound
def shade(px, k=1.0): return body.cast(px, k, .42, .0) if px else {}
def bound(c, him, name, way):
    a = him.a; l = him.level; a.dir = 'right' if way > 0 else 'left'; yield from a.play(Key(body.WHIP, 2), Key(P(body.WHIP, squat=6, tilt=10), 3)); left = him.loose(); old = him.hounds; him.hounds = []
    for h in old: h.slot = None; c.go(gone(c, h, -way))
    sunk(c, a.x, a.y, left if him.name != 'pack' else {}); c.dust(a.x, a.y, 8, way); c.burst('turf', a.x, a.y, 1, 6 * l, 1.8, 180 if way > 0 else 0, 80, lift=1.4, shape='leaf', rest=18, glow=False)
    a = him.take(name, 'right' if way > 0 else 'left'); a.p, a.calm = a.rest, True; F = him.full(); a.p, a.calm = body.WHIP, False; him.tone = none; hs = him.hounds
    a.p, a.calm = a.rest, True; W = him.loose(); a.p, a.calm = body.WHIP, False      # the weapon stands out in it, he himself is only shade
    him.cast = {**shade(F), **{q: 'k' if l == 3 else 'n' for q in shade(W)}} or {(0, 0): 'g'}
    for h in hs: h.hidden = True
    yield from a.play(Key(BOUND, 3, 22, 'line', lift=9), Key(BOUND, 5, 26, 'line', lift=6), Key(LANDED, 2, 6, lift=0)); c.thud(a.x + 6 * a.f, a.y, .5 + .15 * l); c.jolt = max(c.jolt, 1 + l); c.dust(a.x + 8 * a.f, a.y, 7, -a.f)
    for h in hs: h.hidden = False; h.x, h.y = a.x + h.slot[0] * a.f * .3, a.y + h.slot[1] * .4; h.lx, h.ly = h.x, h.y; h.sink = 16
    top = 58 if name in ('tree', 'steel') else 40
    for i in range(7): k = (i + 1) / 7; him.tone = upto(top * k, l); him.cast = {q: v for q, v in him.cast.items() if soft(q[0], q[1], 4) > k * .9 - .1 and abs(q[0]) < 60 * (1.1 - k)} or {(0, 0): 'g'}; a.p = LANDED.mix(a.rest, ease(k)); yield
    him.tone = him.cast = None; a.calm = True
def gone(c, h, way, n=22):                           # a hound of the pack leaves: low, straight off, into the grass
    for i in range(n): h.x += way * min(6, 1 + i * .7); h.rest = 5 + i * .7; yield
    h.hidden = True; c.acts.remove(h); c.pack.remove(h)
def c_(level):
    c, him = stage_(level, 57)
    def s():
        yield from him.a.stand(9); way = 1
        for n in ORDER[1:] + ORDER[:1]: yield from bound(c, him, n, way); way = -way; yield from him.a.stand(5)
        yield from him.a.stand(6)
    return pack.film(c, s())
# ---- a: each its own way. off_ and on_ of every weapon: how it leaves him, how it comes
REACH = P(tilt=24, squat=6, chest=(0, 1, -6), rh=(5, 13, 1.2), lh=(6, 14, 1.2), rf=(5, -5, 0), lf=(5, -3, 0), pitch=26, tail=(2, 0), mane=1.3)
HEAVE = P(tilt=-22, squat=2, chest=(0, -2, 1), rh=(7, 9, 13), lh=(7, 10, 14), rf=(5, -5, 0), lf=(5, -1, 0), pitch=-18, jaw=1, mane=1.8, tail=(-2, 0))
DIG = lambda k: P(tilt=26, squat=6, chest=(k * .8, 1, -7), rh=(5, 10 + 5 * k, 1.2 + 2 * max(0, -k)), lh=(5, 10 - 5 * k, 1.2 + 2 * max(0, k)), rf=(6, -6, 0), lf=(6, -4, 0), pitch=42, tail=(-3, k * 3), mane=1.4)
ARCH = P(tilt=8, squat=1, chest=(0, -2, 1), rh=(7, 9, 1.8), lh=(7, 12, 1.8), pitch=34, tail=(3, 0), mane=2)
FULL = P(tilt=-10, squat=1, chest=(0, 1, 1), rh=(7, 8, 1.8), lh=(7, 11, 1.8), pitch=-24, jaw=.3, mane=1.5, tail=(3, 0))
CALL = P(tilt=6, squat=3, chest=(0, 3, -2), rh=(7, 11, 1.8), lh=(7, 13, 1.8), pitch=-6, jaw=1, mane=2, tail=(5, 0))
def clods(c, x, y, l, way=0, n=5): c.burst('dirt', x, y, 1, n + 2 * l, 1.9, way, 120, lift=2.4, shape='chip', rest=22, glow=False); c.burst('turf', x, y, 1, 3 + 2 * l, 2, way, 160, lift=1.9, shape='leaf', rest=20, glow=False)
def hole(c, x, y, r=7, life=34):                     # torn ground: dark in the middle, a rim of earth, it closes from the rim
    t0 = c.t; sd = random.randrange(99)
    def d(sc, t):
        k = (t - t0) / life
        if k < 1: sc.flat(Cell({(a, b): 'k' if q < .42 else 'w' if q < .78 else 'g' for a in range(-round(r * 1.5), round(r * 1.5) + 1) for b in range(-round(r * .7), round(r * .7) + 1) for q in [math.hypot(a, b * 2.2) / r + (soft(a, b, sd) - .5) * .7 + max(0, k - .45) * 1.7] if q < 1}), x, y)
    c.each.append(d)
def breath(c, him, size=1.2): a = him.a; x, y, u = a.world('mouth'); voice.breath(c, x + 3 * a.f, y + 1, u - 2, a.f, him.level, size, 14 + 2 * him.level)
def fallen(c, him, n=5, power=1.0): lumps(c, him, him.loose(), n, power, rest=9); him.tone = none
def off_claws(c, him):                               # they drop off his paws, one after the other, and the grass takes them
    a = him.a
    for k in (2, 1, 0):
        x, y, u = a.tip('r', 1, .9); px = claws.lone(him.level, k, 60 if a.f > 0 else 120, .75); x += 3 * k * a.f; c.pieces.append(Piece(px, x, y + 1 + k, max(5, u + 6), .35 * a.f, .1, .9, spin=.12, rest=9, z=-1)); a.n = dict(r=k, l=k); yield; yield
def on_claws(c, him):                                # driven out of the bare paws, blow for blow
    a = him.a; a.quiet = True; a.n = dict(r=0, l=0); yield from a.play(Key(REACH, 4))
    for k in (1, 2, 3):
        a.n = dict(r=k, l=k); a.flash = 1; c.jolt = max(c.jolt, him.level); a.tremble = 1
        for h in 'rl': x, y, u = a.tip(h, 1, .5); c.burst('blood', x, y + 1, u + 1, 3 + him.level, 1.7, 0 if a.f > 0 else 180, 90, lift=1.2, life=12)
        yield from wait(3)
    a.tremble = 0; a.quiet = False; x, y, u = a.tip('r', 1); c.burst('spark', x, y + 1, 1, 5 + 3 * him.level, 2.4, 0 if a.f > 0 else 180, 120, lift=1.4, life=10); claws.rakes(c, x - 10 * a.f, x + 2 * a.f, y + 1, him.level, 30); yield from a.play(Key(a.rest, 5, how='both'))
def off_night(c, him):                               # it runs down his arms and into the grass
    l = him.level; night.spill(c, him.a.x + 12 * him.a.f, him.a.y + 1, 5 + 2 * l, l, 22)
    for i in range(6): him.tone = upto(26 * (1 - (i + 1) / 6), l); yield
    him.tone = none
def on_night(c, him):                                # the shade at his feet spreads, his arms go into it and come out black
    a, l = him.a, him.level; him.tone = none; night.spill(c, a.x + 11 * a.f, a.y + 1, 8 + 3 * l, l, 30); yield from a.play(Key(REACH, 6, how='both')); yield from wait(2); him.t0 = c.t
    for i, _ in enumerate(a.play(Key(HEAVE, 5, how='out'), Key(a.rest, 6, how='both'))): him.tone = upto(4 + 42 * (i + 1) / 11, l) if i < 10 else None; yield
def off_trap(c, him):                                # its spring lets go, it falls open and is gone in the grass
    a = him.a; a.breathes = False; a.to = 1; yield from wait(4); W = him.loose(); him.tone = none; clods(c, a.x + 14 * a.f, a.y, 1); sunk(c, a.x, a.y, {(x, y + 3): v for (x, y), v in W.items()}, 14, False); yield
def on_trap(c, him):                                 # it lies in the grass, he puts his paw in, it shuts on him, he tears it out
    a, l = him.a, him.level; a.on = False; a.breathes = False; yield from a.play(Key(P(REACH, rh=(5.5, 10, 9)), 4)); a.on = True; a.open = a.to = 1; hole(c, a.x + 15 * a.f, a.y, 6 + l); clods(c, a.x + 15 * a.f, a.y, l)
    up = lambda q, v: v if q[1] <= -1 + (soft(q[0], 3, 2) > .5) else None; him.tone = up; yield from a.play(Key(REACH, 4, how='into')); a.to = .06; yield; a.snap(); a.flash = 1; c.jolt = 2 + l; c.burst('blood', a.x + 13 * a.f, a.y + 1, 5, 6 + 2 * l, 2, 0, 300, lift=1.4, life=14); a.tremble = 1; yield from wait(4)
    a.tremble = 0; clods(c, a.x + 14 * a.f, a.y, l, 180 if a.f > 0 else 0, 7); him.tone = None; yield from a.play(Key(HEAVE, 4), Key(a.rest, 6, how='both')); a.breathes = True
def off_tree(c, him): a = him.a; fallen(c, him, 6, .8); c.thud(a.x - 12 * a.f, a.y, .6); yield from wait(3)
def on_tree(c, him):                                 # he digs his paws in and tears it out of the ground, root and crown
    a, l = him.a, him.level; a.p, a.calm = a.rest, True; W = him.loose(); a.p, a.calm = him.last, False; him.tone = none; yield from a.play(Key(REACH, 4)); top = -min([b for _, b in W] or [-50]); st = {'h': 1.0}; X = a.x
    def grows(sc, t):                                # its crown breaks the turf behind him, higher with every pull
        if st['h'] > 0 and W: sc.put(Cell({(x, y + round(st['h'] * top)): v for (x, y), v in W.items() if y + round(st['h'] * top) <= 1 + (x % 3 == 0)}, True), X + (c.t % 2), a.y, shadow=False, z=-1)
    c.each.append(grows); xs = sorted(x for x, y in W if y < -top * .6) or [-10]; at = X + xs[len(xs) // 2]; hole(c, at, a.y, 9 + 2 * l, 40)
    for h, p in ((.66, REACH.mix(HEAVE, .3)), (.34, REACH.mix(HEAVE, .6)), (.02, HEAVE)):
        h0 = st['h']; clods(c, at, a.y, l, 0, 5); c.jolt = max(c.jolt, 1 + l)
        for i, _ in enumerate(a.play(Key(p, 5, how='out'))): st['h'] = lerp(h0, h, EASE['out']((i + 1) / 5)); yield
    him.tone = None; st['h'] = 0; c.thud(a.x + 10 * a.f, a.y, .5 + .15 * l); yield from a.play(Key(a.rest, 6, how='both'))
def off_steel(c, him):                               # one jerk, it all falls out of him
    a = him.a; yield from a.play(Key(body.SHAKE(1), 2)); fallen(c, him, 6, 1.3); c.burst('blood', a.x - 3 * a.f, a.y, 22, 5 + 2 * him.level, 1.6, 270, 160, lift=1.4, life=14); yield from a.play(Key(body.SHAKE(-1), 3, how='both'))
def on_steel(c, him):                                # it was in him all the time: it comes up through his back, piece by piece
    a, l = him.a, him.level; a.have = [False] * 3; yield from a.play(Key(ARCH, 4)); a.tremble = 1
    for i in range(3):
        a.have[i] = True; a.jar[i] = 9; a.flash = 1; q = a.ends(i); x, y = q[0], a.y - q[1]; c.jolt = max(c.jolt, 1 + l); c.burst('blood', x, a.y + 1, y, 5 + 2 * l, 2, 270, 100, lift=1.7, life=16)
        for g in (.45, 1.15, 1.05, 1, 1): a.grow = g if i == 0 else 1; yield
    a.tremble = 0; yield from a.play(Key(body.UPHEAD, 4), Key(a.rest, 5, how='both'))
def off_bone(c, him):                                # he lets it fall
    a = him.a; yield from a.play(Key(P(CALL, pitch=14), 2)); W = him.loose(); him.tone = none; sunk(c, a.x, a.y, {(x, y + 8): v for (x, y), v in W.items() if y + 8 <= 2}, 15, False); c.dust(a.x + 14 * a.f, a.y, 5, a.f); yield from wait(2)
def on_bone(c, him):                                 # he digs it up, his head in the hole, and jerks it out
    a, l = him.a, him.level; him.tone = none; hole(c, a.x + 14 * a.f, a.y, 7 + l, 40)
    for k in (1, -1, 1): clods(c, a.x + 10 * a.f, a.y, l, 180 if a.f > 0 else 0, 4); yield from a.play(Key(DIG(k), 3, how='both'))
    clods(c, a.x + 14 * a.f, a.y, l, 0, 8); c.jolt = 1 + l; up = lambda q, v: v if q[1] <= 0 else None; him.tone = up; yield from a.play(Key(DIG(.2), 2)); him.tone = None; yield from a.play(Key(HEAVE.mix(FULL, .5), 4, how='out')); yield from a.settle(6)
def off_voice(c, him): fallen(c, him, 5, .9); breath(c, him); yield from wait(3)
def on_voice(c, him):                                # one long breath in, his chest breaks it out of him, one howl
    a, l = him.a, him.level; him.tone = none; yield from a.play(Key(P(FULL, jaw=.2, chest=(0, -1, 1)), 7, how='both')); a.want = 1.6
    for i in range(6): r = 34 * (i + 1) / 6; him.tone = lambda q, v, r=r: (v or '-') if math.hypot(q[0] + 2, q[1] + 18) < r + (soft(*q, 4) - .5) * 8 else None; a.tremble = 1; yield
    him.tone = None; a.tremble = 0; a.flash = 1; c.jolt = 1 + l; a.want = 0; x, y, u = a.world('mouth'); c.dust(x + 4 * a.f, a.y, 5 + 2 * l, a.f)
    for i in range(3): c.burst('turf', x + (6 + 9 * i) * a.f, a.y + random.uniform(-3, 4), 1, 3 + l, 1.8, 0 if a.f > 0 else 180, 60, lift=1.4, shape='leaf', rest=18, glow=False)
    breath(c, him, 1.7); yield from a.play(Key(CALL, 3), Key(CALL, 5)); yield from a.play(Key(a.rest, 5, how='both'))
def off_pack(c, him):                                # they go, low, into the grass
    for h in him.hounds: h.slot = None; c.go(gone(c, h, -him.a.f))
    him.hounds = []; yield from wait(3)
def on_pack(c, him):                                 # eyes in the grass first, then they are there
    a, l = him.a, him.level; hs = him.hounds; yield from a.play(Key(P(FULL, jaw=.6), 5, how='both')); breath(c, him)
    for h in hs: s = h.slot; h.hidden = False; h.x = a.x + (s[0] * 1.15 - 10) * a.f; h.y = a.y + s[1]; h.lx, h.ly = h.x, h.y; h.slot, h.home, h.eyes = None, s, True
    yield from wait(9)
    for i, h in enumerate(hs): h.eyes = False; h.slot = h.home; h.sink = 14; c.shed(l, h.x, h.y, 5, 0, 2); yield
    yield from a.play(Key(a.rest, 5, how='both')); yield from wait(4)
def own(c, him, name):
    yield from globals()['off_' + him.name](c, him); him.last = him.a.p; him.take(name); [setattr(h, 'hidden', True) for h in him.hounds]; him.tone = None if name in ('claws', 'trap', 'steel', 'pack') else none; yield from globals()['on_' + name](c, him); him.tone = None; him.a.calm = True
def a(level):
    c, him = stage_(level, 88)
    def s():
        yield from him.a.stand(8)
        for n in ORDER[1:] + ORDER[:1]: yield from own(c, him, n); yield from him.a.stand(3)
    return pack.film(c, s())
SCENES = dict(a=a, b=b, c=c_); LEVELS = {}
