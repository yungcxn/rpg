# husk.py: weapon 6, the Husk, on body shell: his own cast skin, empty and amber. sets: a Left Standing, b Worn by Them, c Hatch (scratch/alien/husk/page.txt)
import keys
from scene import *
RND = random.uniform
SMEAR = ('suw', 'Wsu', 'Wyb'); GLOW = ('uw', 'so', 'Wy'); N4 = alien.N4
BARE = ('spur', 'spurs', 'blade', 'blades')          # his own blades went into the skin
SIZE = (1, 1, 1.1)
TONE = ('uuw', 'Wsu', 'WWs'); EDGE = 'kwk'
CLS = {**dict.fromkeys('ybWe', 0), **dict.fromkeys('pi', 1), **dict.fromkeys('nuwr', 2), 'k': 3, 's': 4, 'o': 1}
PALE = {'p': 'y', 'n': 'b', 'b': 'W', 'y': 'W', 'i': 'W', 's': 'e', 'u': 'e'}
# drawn on him once, facing right and from before, in px of his picked body: H on the head, B on the trunk. o torn through, the grass is seen; # the hollow of the face; | the split
FACE = dict(right=(1, -23, ('.####', '######', '######', '######', '######', '.#####', '.#####', '..####')), down=(-4, -23, ('.######.', '########', '########', '########', '########', '.######.', '.######.', '..####..')))
SPLIT = dict(right=((-1, -29, 1), (-3, -27, 1), (-4, -25, 1), (-4, -23, 1), (-4, -21, 1), (-3, -19, 1), (-4, -17, 0), (-5, -15, 0), (-5, -13, 0), (-4, -11, 0), (-3, -9, 0)), down=((0, -30, 1), (-1, -28, 1), (0, -26, 1), (-1, -24, 1)), up=((0, -29, 1), (-1, -27, 1), (0, -25, 1), (-1, -23, 1), (-1, -21, 1), (0, -19, 1), (0, -17, 0), (-1, -15, 0), (0, -13, 0), (0, -11, 0)))
HOLES = dict(right=((0, -14, ('.oo.', 'oooo', 'ooo.', '.o..')), (3, -10, ('oo.', '.oo')), (-3, -5, ('oo', 'oo', '.o'))), down=((-4, -13, ('.oo', 'ooo', 'oo.')), (2, -10, ('oo.', 'ooo', '.o.')), (-4, -5, ('oo', '.o'))))
CRACK = (((-2, -25), (1, -21), (-2, -18), (2, -14)), ((5, -12), (1, -11), (-1, -7), (-5, -8)), ((-6, -14), (-2, -13), (0, -17), (4, -19), (3, -24)))
GROW = (((), ()), ((-19, -12, -5), (-1,)), ((-19, -13, -10, -6, -4), (-3, 1)))     # rows and columns doubled: how much bigger than he
def skin(level, p, face='right', size=1, cracks=0, half=False, t=0, light=0):
    """the empty him in a pose: his own picked px of that level, dried pale, the face a hollow, the back split, holes the grass is seen through.
    1 the back alone: skull, spine and one leg's shell, its ribs torn off ahead. 2 has one arm. 3 is whole. light 0..1: how far the split glows; size: shrunk on who wears it"""
    q = copy.copy(p); q.i = 0; fr = face == 'right'; f_ = 'right' if fr else 'down'; q.far = None if level == 2 else q.far; src = alien.cell('shell', level, f_, q).px; k = q.lean if fr else 0; s = round(q.sink)
    lean = lambda x, y: x + (round(-(y + 7) * k) if y < -7 else 0)
    H = lambda x, y: (lean(x + round(q.head[0]), y + s), y + s + round(q.head[1])); B = lambda x, y: (lean(x, y + s), y + s if y < -7 else y)
    M = set(src); deep = {}; ring = [a for a in M if any((a[0] + i, a[1] + j) not in M for i, j in N4)]; n = 0
    while ring: deep.update(dict.fromkeys(ring, n)); n += 1; ring = [a for a in M if a not in deep and any((a[0] + i, a[1] + j) in deep for i, j in N4)]
    T = TONE[level - 1]; E = EDGE[level - 1]; out = {}
    for a, c in src.items(): m = CLS.get(c, 1); out[a] = E if deep[a] == 0 else 'w' if m == 3 else ('u', 's', 's')[level - 1] if m == 4 else ('s' if (a[0] + 2, a[1]) not in M or (a[0], a[1] + 3) not in M or m == 2 and (a[0] - a[1]) % 5 == 0 and deep[a] > 2 else 'W') if level == 3 else T[m]
    if fr:
        x, y, rows = FACE['right']
    else: x, y, rows = FACE['down']
    hollow = {H(x + i, y + j) for j, r in enumerate(rows) for i, v in enumerate(r) if v == '#'} & {a for a in M if deep[a] > 0 and face != 'up'}
    for a in hollow: out[a] = 'k' if (a[0] - 1, a[1]) in hollow and (a[0], a[1] - 1) in hollow else 'w' if level < 3 else 'n'
    torn = set()
    for x, y, rows in HOLES[f_][:(3, 2, 3)[level - 1]]: torn |= {B(x + i, y + j) for j, r in enumerate(rows) for i, v in enumerate(r) if v == 'o'}
    torn = {a for a in torn if deep.get(a, 0) > 1 and a not in hollow}
    for a in torn: out.pop(a, None)
    for a in torn:                                    # a wall has a thickness: dark above and left of the hole, a lit lip below
        for (i, j), v in (((0, -1), 'w'), ((-1, 0), 'w'), ((0, 1), T[0]), ((1, 0), T[0])):
            b = (a[0] + i, a[1] + j)
            if b in out and deep[b] > 0 and b not in hollow: out[b] = v
    if not half or level == 3:
        for x, y, on in SPLIT[face]:
            for j in (0, 1):
                a = (H if on else B)(x, y + j); w = 1 + (level == 3 and -20 < y < -12)
                for i in range(-1, w + 1):
                    b = (a[0] + i, a[1])
                    if deep.get(b, 0) > 0 and b not in hollow: out[b] = 'k' if level < 3 and 0 <= i < w else 'n' if level == 3 and (i < 0 or i == w or light < .25) else T[0] if i < 0 else 'w' if level < 3 else 'W' if light > .7 and i == 0 else 'y'
    if level == 1: out = back_only(out, src, lean, s) if fr else {(x, y): c for (x, y), c in out.items() if y < -7 + x * 5 % 4}
    if level == 2 and fr: out = {(x, y): c for (x, y), c in out.items() if x < 3 or y < -4 + x * 3 % 3}      # its far leg is a rag
    for w in CRACK[:cracks]:
        for (a, b), (u, v) in zip(w, w[1:]):
            m = max(abs(u - a), abs(v - b)) * 2
            for i in range(m + 1):
                x, y = round(lerp(a, u, i / m)), round(lerp(b, v, i / m)); z = B(x, y)
                if deep.get(z, 0) > 0 and z in out and z not in hollow: out[z] = 'k' if level > 1 else 's'
    if cracks > 1:                                   # pieces have broken out of its outline: the count is seen from afar
        for a, b, r in ((-7, -21, 2.8), (6, -9, 3))[:cracks - 1]: x, y = B(a, b); out = {z: c for z, c in out.items() if math.hypot(z[0] - x, z[1] - y) > r}
    out = whole(out, E)
    if level == 1 and fr:                            # three ribs, broken off ahead
        for y, n in ((-16, 6), (-13, 7), (-10, 5)):
            R = {(a[0], a[1]): 's' if i > n - 3 else 'u' for i in range(n) for a in (B(-1 + i, y + round((i / n) ** 2 * 2)),)}; out.update({a: c for a, c in ink(R).items() if a in R or a not in out})
    ys, xs = GROW[level - 1]
    if ys or xs: out = {(x + a, y - b): c for (x, y), c in out.items() for a in ([sum(-1 for g in xs if x < g)] if x not in xs else [sum(-1 for g in xs if x < g), sum(-1 for g in xs if x < g) - 1]) for b in ([sum(1 for g in ys if y < g)] if y not in ys else [sum(1 for g in ys if y < g), sum(1 for g in ys if y < g) + 1])}
    if size != 1:
        big = {}
        for x in range(-34, 35):
            for y in range(-46, 4):
                c = out.get((round(x / size), round(y / size)))
                if c: big[x, y] = c
        out = big
    return out
RAG = (3, 3, 4, 5, 6, 5, 5, 4, 4, 3, 3, 4, 3, 1, 0, 0, 0, 0, -1, -1, 0, 0, -1, -1, 1, 0, 0, 1, 1, 0, 0, 1, 2, 2, 2, 2, 2)      # from the skull down: how far ahead the torn half still stands, ribs jut out
def back_only(px, src, lean, s):
    M = {}
    for (x, y), c in px.items():
        r = max(0, min(len(RAG) - 1, y - s + 31)); m = RAG[r] + (lean(0, y) if y < -7 else 0)
        if x <= m: M[x, y] = 'k' if 3 < r < 13 and x > m - 4 else c
    return M
def whole(px, e):                                    # what hangs on nothing falls off, a torn rim is closed with the dark edge
    left, best = set(px), set()
    while left:
        a = left.pop(); g = {a}; todo = [a]
        while todo:
            x, y = todo.pop()
            for i in (-1, 0, 1):
                for j in (-1, 0, 1):
                    b = (x + i, y + j)
                    if b in left: left.remove(b); g.add(b); todo.append(b)
        best = max(best, g, key=len)
    if not best: return {}
    px = {a: px[a] for a in best}; air = {(x + i, y + j) for x, y in px for i, j in N4} - set(px); lo = {}; todo = [a for a in air if a[1] == min(y for _, y in air)]; out = set(todo)      # the air round it, not the holes in it
    box = min(x for x, _ in air) - 1, max(x for x, _ in air) + 1, min(y for _, y in air) - 1, max(y for _, y in air) + 1
    while todo:
        x, y = todo.pop()
        for i, j in N4:
            b = (x + i, y + j)
            if b not in px and b not in out and box[0] <= b[0] <= box[1] and box[2] <= b[1] <= box[3]: out.add(b); todo.append(b)
    return {(x, y): e if any((x + i, y + j) in out for i, j in N4) else c for (x, y), c in px.items()}
# ---- how it hangs on his back
def turned(px, a, at=(0, -14)):
    if abs(a) < 2 or not px: return px
    return {(x + at[0], y + at[1]): c for (x, y), c in rot(Cell({(x - at[0], y - at[1]): c for (x, y), c in px.items()}), a).px.items()}
def back(me):
    if me.sk != 'back': return {}
    l, t, p, g = me.level, me.c.t, me.p, me.grown; front = me.dir in ('down', 'up'); w = math.sin(t * .09); lag = max(-4, min(4, me.soft * .6)); dy = round(p.sink); f = math.sin(t * .13) * 2.2; wake = me.wake; glow = .5 + .4 * math.sin(t * .11) + wake * .4 + me.nest * .2; face = me.side_; hold = p.lean * 1.0
    if l == 1: q = P(); ox, oy = (0, -5) if front else (-7, -4); a = 0 if front else -8 + w * 2 - lag * 3 + hold * 30
    elif l == 2: q = P(near=(-12, -16 + f - wake * 3) if front else (-9 - lag * .4 + f * .4, -21 + f - wake * 5), far=None, head=(0, .6 * w)); ox, oy = (0, -7) if front else (-8, -7); a = 0 if front else -3 + w * 2 - lag * 3 + hold * 30
    else: q = P(near=(-14 - f * .4, -18 + f - wake * 3), far=(13, -16 - f), feet=((-4, 0), (4, 0))) if front else P(near=(-12 - lag * .4 + f * .3, -15 + f - wake * 6), far=(-6 + f, -26 - f * .5 - wake * 2), head=(0, .6 * w), feet=((-4 - lag * .5, 0), (0 - lag * .5, 0))); ox, oy = (0, -7) if front else (-8, -7); a = 0 if front else 1 + 2 * w - lag * 2 + hold * 30
    px = skin(l, q, face, light=glow)
    if l < 3 and not front: px = {(x, y): c for (x, y), c in px.items() if y < (-7, -6)[l - 1] + x * 5 % 4}
    if me.nest: g_ = 1 + .11 * me.nest; px = {(x, y): px[q] for x in range(-36, 37) for y in range(-52, 4) for q in ((round(x / g_), round(y / (1 + .05 * me.nest))),) if q in px}
    if g < 1: px = {q: c for q, c in px.items() if -q[1] < 8 + 36 * g + 2 * soft(q[0], 5, 3)}
    return {(x + ox, y + oy + dy): c for (x, y), c in turned(px, a).items()}
class Him(Alien):
    """sk: 'back' the skin hangs on him, 'gone' he is out of it, soft and pale; grown 0..1 a new one coming; nest px it bulges; wake 0..1 it stirs"""
    def __init__(s, c, x, y, level, dir='right'):
        super().__init__(c, x, y, 'shell', level, dir); s.sk = 'back'; s.grown = 1; s.nest = 0; s.wake = 0; s.cracks = 0; s.under = [lambda m: back(m) if m.dir != 'up' else {}]; s.over = [lambda m: back(m) if m.dir == 'up' else {}]; s.pale = 0; s.bend = 0; s.was = 0; s.sting = None; s.over.append(lambda m: sting_px(m)); s.past = []
    def live(s): p = super().live(); p.hide = (*p.hide, *BARE); return p
    def cell(s):                                     # pale runs down him from the head as he comes out, and back up as he hardens; never over the skin itself
        b = dict(alien.cell(s.kind, s.level, s.side_, s.live()).px); lo = lambda x: 32 * (1 - s.pale) - 1 + 2 * soft(x, 0, 2)
        if s.pale > 0: b = {(x, y): PALE.get(c, c) if -y > lo(x) else c for (x, y), c in b.items()}
        un, ov = {}, {}; [un.update(g(s) or {}) for g in s.under]; [ov.update(g(s) or {}) for g in s.over]; q = Cell({**un, **b, **ov}, True); return q.flip() if s.f < 0 else q
    def tick(s):
        super().tick(); c, t, l = s.c, s.c.t, s.level; s.bend += (max(-75, min(75, (s.ang - s.was) * 1.6)) - s.bend) * .5; s.was = s.ang; s.pale = min(1, s.pale + .34) if s.sk != 'back' else max(0, s.pale - .07)
        if s.sk != 'back' or s.hidden: return
        front = s.dir in ('down', 'up'); v = min(1, abs(s.vx) / 2.5); x = s.x + (RND(-9, 9) if front else -s.f * RND(7, 14))
        if t % (13, 8, 5)[l - 1] == 2 or random.random() < v * (.2, .35, .5)[l - 1]: crumb(c, x, s.y - .5, RND(9, (16, 20, 34)[l - 1]) + s.lift, l, -s.vx * .1)
def crumb(c, x, y, up, l, vx=0, vy=0, vu=0):         # 1 a dry flake, turns, lies. 2 a glassy chip that catches light. 3 a crumb of light that sinks and lights the blade it falls on
    if l == 1: c.bit(x, y, up, vx + RND(-.2, .2), vy, vu, .035, 60, 'uuw', shape='flake', sway=.5, rest=16, bounce=0, glow=False, drag=.96)
    elif l == 2: c.bit(x, y, up, vx + RND(-.3, .3), vy, vu + .4, .11, 40, 'WWssu', shape='chip', rest=14, bounce=.4)
    else:
        t0 = c.t; sd = random.random() * 6; n = max(8, round(up / .55))
        def d(sc, t):
            k = t - t0; h = up + vu * min(k, 5) - .55 * k; a = k * .16 + sd
            if h > 0: sc.put(Cell({(0, 0): 'W', (0, -1): 'W', (1, 0): 'y', (1, -1): 'y', (round(-math.cos(a)), -2): 'y'}, True), x + math.sin(a) * 2.2 + vx * min(k, 12), y + vy * k, lift=h, shadow=False, z=3)
            elif k < n + 12: r = (k - n) if k - n < 4 else 4 - (k - n - 4) * .4; sc.flat(Cell({(a, b): 'W' if abs(a) < r * .4 else 'y' for a in range(-4, 5) for b in (-1, 0, 1) if abs(a) + abs(b) * 2 < r and (a + b) % 2 == 0}, True), x + vx * 12, y + vy * n)
        c.each.append(d)
def ground_light(c, me):                             # light falls through it onto the grass: amber, not grey
    def d(sc, t):
        if me.sk != 'back' or me.hidden: return
        r = (6, 8, 12)[me.level - 1]; o = -10 * me.f if me.dir not in ('down', 'up') else 0; sc.flat(Cell({(x, y): GLOW[me.level - 1][(x + y) % 4 == 0] for x in range(-r, r + 1) for y in range(-2, 3) if (x / r) ** 2 + (y / 2.4) ** 2 < 1 and (x + 2 * y + t // 22) % 3 == 0}, True), me.x + o, me.y + 1)
    c.each.append(d)
def stage_(level, x=60, y=66, seed=5):
    c = Stage(seed=seed); g = c.ghost; c.ghost = lambda act, tone='b', n=7: g(act, 'b' if tone == 'p' else tone, 3); me = Him(c, x, y, level); ground_light(c, me); return c, me
def film(c, g, n, *more):                            # as long as its script runs, to the frame
    end = []
    def whole(): yield from g; end.append(len(c.sc.frames) + 1)
    c.run(whole(), *more, n=n + 40); c.sc._close(); return c.sc.frames[:end[0] if end else n + 40]
def arms(level):
    c, me = stage_(level, 50, 68)
    def go():
        yield from me.stand(26); yield from me.go(30); yield from me.stand(6); yield from me.go(38, run=True); yield from me.stand(6); me.dir = 'left'; yield from me.stand(10); yield from me.go(-68, run=True); me.dir = 'down'; yield from me.stand(14); me.dir = 'right'; yield from me.stand(12)
    return film(c, go(), 130)
# ---- foes that strike what they reach, stick in it, wear it, swell
class Mob(Foe):
    def __init__(s, c, x, y, big=False, dir='left'): super().__init__(c, x, y, big, dir); s.jab = 0; s.stuck = None; s.worn = None; s.eggs = []; s.bare = 0; s.calm_ = False; s.over.append(lambda m: worn_px(m)); s.over.append(lambda m: egg_px(m))
    def cell(s):
        if s.jab > 0 and not s.big and s.stunned <= 0:
            q = CRAB('jab')[min(3, (12 - s.jab) // 3)]; px = dict((q.flip() if s.f < 0 else q).px); [px.update(g(s)) for g in s.over]; return Cell(px, True)
        return super().cell()
    def tick(s):
        super().tick(); s.jab -= 1
        if s.stuck and s.stunned > 0: s.stuck = None; s.held_ = False
        if s.stuck: s.x += .5 if s.c.t % 6 < 3 else -.5
        if s.lift <= 0 and not s.grip and not s.hidden and not s.stuck:
            for o in s.c.foes:
                d = s.x - o.x; m = 17 + 7 * (s.big or o.big)
                if o is not s and not o.hidden and o.lift < 6 and abs(d) < m and abs(s.y - o.y) < 9: s.x += (1 if d > 0 or d == 0 and id(s) > id(o) else -1) * min(1.2, (m - abs(d)) * .3) * (.3 if s.big else 1)
    def wreck(s, power=1.8, n=8, way=0):             # few lumps, clear of him, soon gone
        if s.hidden: return
        s.stunned = 0; s.sq = 1; s.worn = None; n0 = len(s.c.pieces); shatter(s.c, s, n, power, None, 1.9, 14, 3, way); d = 1 if s.x > s.c.me.x else -1
        for p in s.c.pieces[n0:]:
            p.z = -2; p.__class__ = Scrap; p.rest, p.bounce, p.g = 99, .2, .36
            if p.vx * d < .5: p.vx = d * RND(.6, 1.6)
        s.c.burst('ember', s.x, s.y, s.high, 8, 2.2, lift=1.5, life=16); s.c.puff(s.x, s.y, s.high, 5, 'Wyyb', 11, vu=.5)
    def strike(s, at, on):                           # walks up to at() and strikes: on(foe) on the frame it lands
        s.way = at; n = 0
        while not s.hidden and (abs(at()[0] - s.x) > 3 or s.stunned > 0) and n < 70: n += 1; yield
        if s.hidden or s.stunned > 0: return
        s.held_ = True
        if s.big:
            for i in range(9): s.lean = -.03 * i * s.f * -1 * -1; yield
            for i in range(2): s.lean = (.1 + .35 * i) * s.f; s.x += 3 * s.f; yield
        else:
            s.jab = 12
            for i in range(6): s.x -= .5 * s.f; yield
            s.x += 5 * s.f
        if s.stunned <= 0 and not s.hidden: on(s)
        for i in range(8 if s.big else 5): s.lean *= .9 if s.stuck else .75; yield
        if not s.stuck: s.held_ = False; s.lean = 0
class Scrap(Piece):                                  # falls, lies and crumbles away, never blinks
    def draw(s, sc):
        if s.lie: q = {a: v for a, v in s.px.items() if noise2(a[0] + 9, a[1], 7) > s.lie / 11}; s.px, keep = q or {(0, 0): 'w'}, s.px; None if s.lie > 11 else super().draw(sc); s.px = keep
        else: super().draw(sc)
class Out:
    """the skin off him, in the land: x, y, f, lift, pose; cracks 0..3; shake frames"""
    def __init__(s, c, x, y, f, level, p, cracks=0, up=0, size=None): s.c, s.x, s.y, s.f, s.level, s.p, s.cracks, s.lift, s.size = c, x, y, f, level, p, cracks, up, size; s.shake = 0; s.gone = False; s.string = None; s.lit = 0; s.turn = 0; s.z = .2; c.each.append(s.draw); s.px = {}; s.swing = 0; s.tracks = dict(claw=(None, [])); s.old = []; c.each.append(smear(s, 'claw', 5, (4, 5, 6.5)[level - 1], SMEAR[level - 1]))
    def draw(s, sc, t):
        if s.gone: return
        px = skin(s.level, s.p, size=s.size or 1, cracks=s.cracks, light=1 if s.lit else .5 + .4 * math.sin(t * .15) + s.cracks * .1)
        if s.turn: px = rot(Cell({(x, y + 14): c for (x, y), c in px.items()}), s.turn).px; px = {(x, y - 14): c for (x, y), c in px.items()}
        if s.f < 0: px = {(-x, y): c for (x, y), c in px.items()}
        s.px = px; o = (t % 2 * 2 - 1) if s.shake > 0 else 0; s.shake -= 1; T = SMEAR[s.level - 1]
        if s.swing > 0 and s.p.near: s.swing -= 1; s.tracks['claw'][1].append((s.x + s.f * (s.p.near[0] + 1), s.p.near[1] - s.lift, s.y, t))
        if s.old and abs(s.x - s.old[-1][1]) > 5:     # going fast it leaves itself behind, torn
            for i, (q, x, up) in enumerate(s.old[::-1]): sc.put(Cell({a: T[1 + i] if v != 'k' else T[2] for a, v in q.items() if soft(a[0] * .7 + i * 9, a[1] * 1.6, 4) > .5 + .14 * i}, True), x, s.y, lift=up, shadow=False, z=-.5 - i * .1)
        s.old = (s.old + [(px, s.x, s.lift)])[-2:]
        if s.string:                                 # two dry threads hold it to his shoulders
            m = s.string
            for j in (0, 1): a = (m.x - 3 * m.f - s.x, -16 + 3 * j - m.lift + s.lift); b = (-6 * s.f, -18 * SIZE[s.level - 1] + 4 * j); q = tentacle([a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + 3), b], 1, 1, TONE[s.level - 1][:2]); sc.put(Cell(q, True), s.x, s.y, lift=s.lift, shadow=False, z=s.z - .1)
        if s.lift < 3: r = 9 * SIZE[s.level - 1]; sc.flat(Cell({(x, y): 'g' if s.level == 1 or (x + y) % 3 else GLOW[s.level - 1][x % 2] for x in range(-14, 15) for y in range(-2, 4) if (x / r) ** 2 + (y / 2.6) ** 2 < 1}, True), s.x, s.y)
        sc.put(Cell(px, True), s.x + o, s.y, lift=s.lift, shadow=False, z=s.z)
    def to(s, p, n, x=None, lift=None, how='out', turn=None):
        a, x0, l0, t0 = s.p, s.x, s.lift, s.turn
        for i in range(n):
            t = EASE[how]((i + 1) / n); s.p = a.mix(p, t); s.x = x0 if x is None else lerp(x0, x, t); s.lift = l0 if lift is None else lerp(l0, lift, t); s.turn = t0 if turn is None else lerp(t0, turn, t); yield
    def crack(s, n=1):
        s.cracks = min(3, s.cracks + n); s.shake = 5; [crumb(s.c, s.x + RND(-6, 6), s.y, RND(8, 24), s.level, RND(-.8, .8), 0, .8) for _ in range(3)]
    def burst(s, power=1, both=False):               # it goes to pieces: walls fly, long splinters go ahead
        if s.gone: return
        s.gone = True; c, l, f = s.c, s.level, s.f; s.px = skin(l, s.p, size=s.size or 1, cracks=1); s.px = {(x * f, y): v for (x, y), v in s.px.items()}; k = (.75, 1, 1.25)[l - 1]
        for px, mx, my in parts(Cell(s.px), (7, 11, 15)[l - 1], 4)[::3]: px = {q: EDGE[l - 1] if v == 'k' else v for q, v in px.items()}; c.pieces.append(Scrap(px, s.x + mx, s.y + RND(-3, 3), -my + s.lift, f * RND(1.4, 3), RND(-.6, .6), RND(.6, 2.2), g=.36, spin=random.choice((-.2, .15, .2)), rest=99, bounce=0, glow=True, z=-1))
        up = 9 if l == 1 else 15 * SIZE[l - 1]; crown(c, s.x + 2 * f, s.y, up, f, l, (13 + 6 * power) * k)
        splinters(c, s.x, s.y, up, f, l, 4 + 3 * power, (26 + 11 * power) * k)
        torn_mark(c, s.x + 6 * f, s.y, l, 12 + 3 * power, f); c.jolt = max(c.jolt, 2 + power); c.dust(s.x, s.y, 6, -f)
def crown(c, x, y, up, f, l, r, n=6):                # the burst itself: broken plates standing out ahead, torn from the root
    t0 = c.t; sd = random.randrange(90); T = SMEAR[l - 1]; A = [(-62, .55), (-34, .8), (-9, 1), (15, .85), (38, .6)][:3 + l] if l > 1 else [(-40, .7), (-8, 1), (24, .75)]
    def d(sc, t):
        k = t - t0
        if k >= n: return
        px = {}
        for j, (a, q) in enumerate(A):
            L = r * q * (.75, 1, 1.06, 1.08, 1.1, 1.1)[k]; W = (3.4, 3.6, 3, 2.4, 1.8, 1.2)[k] * (.7 + .3 * q)
            def fn(u, v, L=L, W=W, j=j):
                m = u / L
                if not .12 < m < 1 or m < (k - 1) * .2 + soft(int(u), int(v) + sd, j) * .25: return
                w = W * (1 - m) ** .6 * (1 if int(m * 5 + j) % 2 else .72); return None if abs(v + math.sin(m * 7 + j) * .9) > w else T[0] if v < -w * .2 and k < 4 else T[1] if v < w * .5 else T[2]
            px.update(shape(fn, a, (L, 8)))
        sc.put(Cell({(a * f, b): v for (a, b), v in ink(px).items() if b < up}, True), x, y, lift=up, shadow=False, z=-.6)
    c.each.append(d)
def splinters(c, x, y, up, f, l, n, reach):          # long slivers of the skin: ahead in a fan, stick in the turf, crumble
    T = SMEAR[l - 1]
    for i in range(round(n)):
        a = (i / max(1, n - 1) - .5) * 1.0; t0 = c.t; L = RND(4, 7) + l; far = reach * RND(.55, 1.05); h0 = up + RND(-5, 6); m = 7 + i % 3
        def d(sc, t, a=a, t0=t0, L=L, far=far, h0=h0, m=m):
            k = t - t0; e = EASE['out'](min(1, k / m)) if k < m else 1; h = max(0, h0 * (1 - (k / m) ** 2))
            if k > m + 18: return
            X, Y = x + f * (6 + far * math.cos(a) * e), y + math.sin(a) * far * .4 * e; an = math.degrees(math.atan2(math.sin(a) * .4 + (h0 / far) * k / m * 1.4, math.cos(a))) if k < m else 58 + a * 30; q = min(L, 3 + k * 2) if k < m else L * .8 * (1 - (k - m) / 18)
            px = {}; [px.update({(round(-math.cos(math.radians(an)) * j) * f, round(-math.sin(math.radians(an)) * j)): T[0 if j < 2 else 1]}) for j in range(round(q))]; [px.setdefault((u, v + 1), T[2]) for u, v in list(px) if k < m]
            sc.put(Cell({**{(u + a_, v + b_): 'k' for u, v in px for a_, b_ in ((0, 1), (0, -1))}, **px} if k < m else px, True), X, Y, lift=h, shadow=False, z=.4)
        c.each.append(d)
def torn_mark(c, x, y, l, r, f=1, n=40):             # turf torn along the blow, two tones, closes again
    t0 = c.t; sd = random.randrange(99); A, B = (('w', 'g'), ('u', 'g'), ('w', 'u'))[l - 1]
    def d(sc, t):
        k = (t - t0) / n
        if k >= 1: return
        sc.flat(Cell({(a, b): A if q < .5 else B for a in range(-round(r), round(r) + 1) for b in range(-5, 6) for q in (math.hypot(a / r, b / 4.4) + (soft(a + sd, b * 2, sd) - .4) * 1.0 + max(0, k - .4) * 1.5,) if q < .8}), x, y)
    c.each.append(d)
def scratch(c, x, y, up, l, ang, r=9, n=5, lines=3): # the claws' own mark on what they hit: three bowed cuts, torn from the start
    t0 = c.t; T = SMEAR[l - 1]
    def d(sc, t):
        k = t - t0
        if k >= n: return
        def fn(u, v):
            for j in range(lines):
                o = (j - (lines - 1) / 2) * 4; b = o - 2.5 * (1 - (u / r) ** 2)
                if abs(u) < r * (1 - .12 * abs(j - 1)) and u / r > -1 + max(0, k - 1) * .5 and abs(v - b) < (1.4 - .22 * k) * (1 - (u / r) ** 2) + .35: return T[0] if k < 3 else T[1]
        sc.put(Cell(ink(shape(fn, ang, (r, 9))), True), x, y, lift=up, shadow=False, z=5)
    c.each.append(d); c.burst('spark', x, y, up, 4 + l, 2.4, ang if abs(ang) < 90 else 180, 90, lift=1.2, life=12)
# ---- a: Left Standing
OPEN = P(sink=0, near=(11, -17), far=(10, -22), feet=((-4, 0), (4, 0)), lean=.02); FOLDED = P(near=(4, -10), far=(6, -13)); HIGH = P(lean=-.2, near=(-2, -27), far=(6, -28), feet=((-6, 0), (4, 0))); RAKE = P(lean=.42, sink=1, near=(15, -7), far=(13, -14), feet=((-7, 0), (6, 0)), head=(2, 1)); RIP = P(lean=.1, near=(12, -26), far=(14, -20), feet=((-6, 0), (5, 0)), head=(1, -1)); CLAP = P(lean=.35, near=(15, -12), far=(15, -14), feet=((-8, 0), (6, 0)), head=(2, 0))
CALM = P(lean=.1, near=(6, -11), feet=((-4, 0), (4, 0))); BRACE = P(sink=2, lean=-.12, near=(3, -8), feet=((-5, 0), (5, 0)), head=(0, 1)); GIVE = P(sink=1, lean=.2, near=(10, -13), feet=((-6, 0), (6, 0)))
def seq(*gs):
    for g in gs: yield from g
def lunge(me, k, foe, end=False):                    # the skin goes ahead of him, strikes, is drawn back; each blow that lands cracks it
    c, l, f = me.c, me.level, me.f; keys.tap('light'); me.wake = 1; pre = (HIGH, RAKE, HIGH)[k]; hit = (RAKE, RIP, CLAP)[k]; far = lambda: max(14, min(26, (foe.x - me.x) * f - 14 - 2 * (l == 3))) if foe else 22
    yield from me.play(Key(BRACE, 5, how='both')); me.sk = 'gone'; o = Out(c, me.x - 8 * f, me.y, f, l, pre, me.cracks, 5); o.string = me; x1 = me.x + far() * f; c.go(seq(o.to(pre, 2, x1 - 3 * f, 3, 'line'), swing_(o, hit, x1))); yield from me.play(Key(GIVE, 4, 2))
    if foe and not foe.hidden and abs(foe.x - x1) < 26 and abs(foe.y - me.y) < 10:
        o.crack(); me.cracks = o.cracks; scratch(c, foe.x - 2 * f, foe.y, foe.high + foe.lift, l, (62, -62, 0)[k] if f > 0 else (118, 242, 180)[k], 7 + l)
        if end and l == 3:                           # it takes it up and breaks it on the ground
            foe.grip = True; c.go(o.to(P(lean=-.05, near=(9, -29), far=(12, -27), feet=OPEN.feet), 7, how='both')); x = foe.x
            for i in range(7): t = ease((i + 1) / 7); foe.lift = 26 * t; foe.x = lerp(x, x1 + 11 * f, t); foe.turn = 25 * t * f; yield
            yield from me.play(Key(BRACE, 3)); c.go(o.to(P(lean=.5, near=(14, -4), far=(15, -8), feet=RAKE.feet, sink=2), 2, how='line'))
            for i in range(2): foe.lift = (12, 0)[i]; yield
            foe.grip = None; torn_mark(c, foe.x, foe.y, 3, 17, f); c.thud(foe.x, foe.y, 1); c.stop = 2; foe.wreck(1.8, 9, f * 1.2)
        elif end: c.thud(foe.x, foe.y, .5); foe.wreck(1.8, 7, 2.4 * f)
        else: foe.hit((1.1, .7)[k % 2] * f, 0, (0, 2.6)[k % 2], 20)
    yield from me.play(Key(GIVE, 4)); c.go(home(me, o)); yield from me.play(Key(CALM, 6, how='both')); me.wake = 0
def swing_(o, hit, x1): o.swing = 3; yield from o.to(hit, 2, x1, 0, 'line')
def home(me, o): x0 = o.x; yield from (_h for _h in _home(me, o, x0))
def _home(me, o, x0):
    a = o.p
    for i in range(6): t = EASE['into']((i + 1) / 6); o.p = a.mix(HIGH, t); o.x = lerp(x0, me.x - 9 * me.f, t); o.lift = 5 * t; yield
    o.gone = True; me.sk = 'back'
def step_out(me, back_=30, tap=True, stand=None, side=0):        # he goes backward out of it, soft and pale: it stands where he stood
    c, l, f = me.c, me.level, me.f; keys.tap('heavy') if tap else None; yield from me.play(Key(P(sink=3, lean=.12, near=(2, -8), head=(1, 1)), 4, how='both')); me.sk = 'gone'; me.pale = 1; o = Out(c, me.x, me.y, f, l, stand or OPEN, me.cracks); o.shake = 3; me.solid = False; x0, y0 = me.x, me.y
    for i in range(3): crumb(c, me.x + RND(-6, 6), me.y, RND(12, 26), l, RND(-.6, .6), 0, .6)
    slip(c, me, l)
    for i in range(6): t = EASE['out']((i + 1) / 6); me.x = x0 - back_ * f * t; me.y = y0 + side * t; me.lift = 5 * math.sin(math.pi * t); me.p = P(lean=.3 * (1 - t) + .05, near=(11 - 5 * t, -12), far=(12 - 5 * t, -14), feet=((-2 + 6 * (1 - t), 0), (3 + 6 * (1 - t), -1)), head=(1, 0)); yield
    me.lift = 0; me.solid = True; c.dust(me.x, me.y, 4, -f); me.cracks = 0; me.out = o; return o
def slip(c, me, l):                                  # a wet pull between him and it: threads that part in the middle
    t0 = c.t; x0, y, f = me.x, me.y, me.f; o = me
    def d(sc, t):
        k = t - t0
        if k > 9: return
        for j, h in enumerate((-20, -14, -8)):
            b = (o.x - x0) + 3 * f; r = [(lerp(-2 * f, b, q / 8), h + 3 * math.sin(q / 8 * math.pi) * (1 + j * .4)) for q in range(9)]; cut = k * .07
            for half in (r[:max(0, round(4.5 - cut * 6))], r[9 - max(0, round(4.5 - cut * 6)):]):
                if len(half) > 1: sc.put(Cell(tentacle(half, 1.3, 1, TONE[l - 1][:1] * 2, edge=j == 0), True), x0, y, shadow=False, z=.1)
    c.each.append(d)
def stick_in(o, room=17):                            # a foe's blow at the skin: the claw goes in and stays
    def on(m): m.stuck = o; o.crack(); scratch(m.c, o.x + 5 * m.f * -1, o.y, 10, o.level, 180 if m.f < 0 else 0, 5, 4, 2)
    return on
def at_skin(o, side, dy=0, gap=17): return lambda: (o.x + side * gap, o.y + dy)
def stab(me, go=12, on=None, tap=True):              # outside it: one quick thin blow of his own soft hand
    keys.tap('light') if tap else None; far = P(lean=.4, sink=1, near=(18, -13), feet=((-9, 0), (7, 0)), head=(2, 0)); yield from me.play(Key(P(lean=-.15, near=(-7, -13), feet=((-3, 0), (4, 0))), 5, how='both'), Key(far, 2, go, 'line', smear=True)); on() if on else None; yield from me.play(Key(far, 4))
def regrow(me, n=22):                                # a new skin comes up on his back, he hardens
    me.sk = 'back'; me.grown = .05
    def g():
        for i in range(n): me.grown = ease((i + 1) / n); yield
        me.grown = 1
    me.c.go(g())
def freed(c, o, vx=3, vy=0, kill=True):              # who hung in it has the whole of the burst
    for m in [m for m in c.foes if not m.hidden and (m.stuck is o or not m.stuck and 0 < (m.x - o.x) * o.f < 52 and abs(m.y - o.y) < 14)]:
        if m.big: m.stuck = None; m.held_ = False; m.hit(5 * o.f, 0, 0, 40, size=2); m.lean = -.3 * o.f
        elif m.stuck is o and kill: m.stuck = None; m.wreck(1.9, 8, 1.6 * o.f)
        else: m.stuck = None; m.held_ = False; m.hit(vx * o.f, vy, 3, 24, 12 * o.f)
def slip_in(me, o):                                  # light held: back along the ground into it; it closes with a blow outward
    c, f = me.c, (1 if o.x > me.x else -1); keys.press('light', 1); yield from me.play(Key(P(sink=4, lean=.3, near=(-6, -8), feet=((-6, 0), (4, 0))), 6)); keys.stage(1); x0 = me.x; o.lit = 1
    for i in range(5): t = EASE['into']((i + 1) / 5); c.ghost(me, 'W', 5); me.x = lerp(x0, o.x, t); me.p = P(lean=.6, sink=3, near=(12, -9), feet=((-12, 0), (-7, -1))); yield
    keys.let('light'); o.gone = True; me.sk = 'back'; me.cracks = 0; me.dir = 'right' if o.f > 0 else 'left'; me.p = P(sink=1, near=(9, -20), far=(9, -14), feet=((-6, 0), (6, 0))); torn_mark(c, me.x, me.y, me.level, 16); crown(c, me.x + 4 * me.f, me.y, 14, me.f, me.level, 15 + 3 * me.level); c.thud(me.x, me.y, .6); me.wake = 1
    for m in near(c, me.x, me.y, 30, 14): m.stuck = None; m.held_ = False; w = 1 if m.x > me.x else -1; m.hit(3.2 * w, 0, 2.6, 24, 9 * w)
    yield from me.play(Key(me.p, 5)); me.wake = 0; yield from me.settle(8)
def comes(c, x, y, way, speed=2.6, dir='left', big=False): m = Mob(c, x, y, big, dir); m.way = way; m.speed = speed; return m
def away(c, *ms):                                    # who is left alive goes off the way it came, before the loop closes
    for m in ms:
        if not m.hidden: m.stuck = None; m.held_ = False; m.speed = 3; m.way = (200, m.y) if m.x > c.me.x else (-24, m.y)
def a_light(level):
    c, me = stage_(level, 58, 66); A = comes(c, 184, 66, lambda: (me.x + 32, 66), 3.6); B = comes(c, 200, 66, lambda: (200, 66)); C = comes(c, -22, 50, lambda: (-22, 50), 2.6, 'right') if level > 1 else None
    def go():
        keys.say('the empty skin strikes for him'); yield from me.stand(16); yield from lunge(me, 0, A); keys.say('every blow puts a crack in it'); B.speed = 3.4; B.way = (152, 66); yield from lunge(me, 1, A, end=level == 1)
        if level > 1: yield from lunge(me, 2, A, True)
        yield from me.settle(4); keys.say('heavy: he steps out, they strike the skin'); B.speed = 4; o = yield from step_out(me, 36); c.go(B.strike(at_skin(o, 1, 0), stick_in(o))); c.go(C.strike(at_skin(o, -.6, -13, 16), stick_in(o))) if C else None
        me.p = P(sink=1, lean=.1, near=(6, -10)); yield from wait_(lambda: B.stuck and (not C or C.stuck), 40); yield from wait(4)
        keys.say('light held: back into it, who hangs is flung' if level > 1 else 'light held: back into it, whole again'); yield from slip_in(me, o); yield from wait(4); away(c, B, *([C] if C else [])); yield from me.stand(24)
    return film(c, go(), 210)
def wait_(test, most=60):
    for _ in range(most):
        if test(): return
        yield
GUARD = (P(lean=.12, near=(13, -13), far=(12, -19), feet=((-6, 0), (5, 0)), sink=1), P(lean=-.06, near=(8, -25), far=(13, -14), feet=((-3, 0), (4, 0))), P(lean=-.1, near=(3, -27), far=(9, -28), feet=((-5, 0), (4, 0))))      # no two stand alike
def chain(me, outs, foes):                           # let go: they burst one after the other, toward the foe
    for q in outs[::-1]: q.lit = 1; yield; q.burst(2 if q is not outs[0] else 3); [freed(me.c, q) for _ in (1,) if q is outs[0] or any(m.stuck is q for m in foes)]; yield from wait(3)
def a_heavy(level):
    c, me = stage_(level, 88, 66); A = comes(c, 186, 66, lambda: (me.x + 32, 66), 3.6); B, C = comes(c, 230, 66, lambda: (196, 66), 2.6), comes(c, 250, 50, lambda: (196, 50), 2.6)
    def go():
        keys.say('two blows: two cracks in the skin'); yield from me.stand(8); yield from lunge(me, 0, A); yield from lunge(me, 1, A); A.speed = 2.4; A.stunned = 0; A.way = None
        keys.say('he steps out of it: its claw sticks'); o = yield from step_out(me, 27); A.stunned = 0; me.p = P(sink=1, lean=.1, near=(6, -10)); c.go(A.strike(at_skin(o, 1), stick_in(o))); yield from wait_(lambda: A.stuck, 40); yield from wait(3)
        keys.say('struck from behind it bursts ahead')
        def pop(): o.burst(3); freed(c, o)
        yield from stab(me, max(3, o.x - me.x - 17), pop); yield from me.play(Key(CALM, 3)); regrow(me, 8); B.speed = C.speed = 4; B.way, C.way = ((148, 66), (160, 48)) if level < 3 else ((166, 66), (150, 46)); yield from me.go((98, 98, 112)[level - 1] - me.x, run=True); keys.press('heavy', level); keys.say(('held: it stands there and waits', 'held: two skins, two are caught', 'held: a skin at every step back')[level - 1]); outs = []
        for n in range(level):
            me.sk = 'back'; me.grown = 1; me.cracks = 1; o = yield from step_out(me, (30, 28, 27)[level - 1], False, GUARD[n], (0, -9, 12, -3)[n + 1] if level > 1 else 0); outs.append(o); keys.stage(n + 1); yield from me.play(Key(CALM, 2))
            if n == 0: c.go(B.strike(at_skin(outs[0], 1, 0), stick_in(outs[0])))
            if n == 1: c.go(C.strike(at_skin(outs[1], .6, -8), stick_in(outs[1])))
        yield from wait_(lambda: B.stuck and (level == 1 or C.stuck), 40); keys.let('heavy'); keys.say('let go: it bursts by itself' if level == 1 else 'let go: one bursts after the other'); yield from me.play(Key(GIVE, 4)); yield from chain(me, outs, (B, C)); away(c, C)
        yield from me.play(Key(GIVE, 3)); regrow(me, 12); yield from me.go(88 - me.x, 66 - me.y, run=True); me.dir = 'right'; me.x, me.y = 88, 66; yield from me.stand(15)
    return film(c, go(), 210)
def a_big(level):
    c, me = stage_(level, 74, 66); G = comes(c, 196, 66, lambda: (max(me.x + 34, 104), 66), 3.4, big=True)
    def go():
        keys.say('its plates hold: his skin cracks'); yield from me.stand(18); yield from lunge(me, 0, G); yield from lunge(me, 1, G); keys.say('it strikes the skin: the hammer is stuck'); G.way = None; G.stunned = 0; o = yield from step_out(me, 28); me.p = P(sink=1, near=(6, -10)); c.go(G.strike(at_skin(o, 1, 0, 21), stick_in(o))); yield from wait_(lambda: G.stuck, 40); c.thud(o.x + 6, o.y, .8); yield from wait(4)
        keys.say('he walks round it, soft and quick'); yield from me.go(40, -20, 4.2, True); yield from me.go(50, 5, 4.2, True); yield from me.go(-4, 15, 3); me.dir = 'left'; G.held_ = True
        for k in range(1):
            def on(): scratch(c, G.x + 7, G.y, 12, level, 180, 7); G.flash = 2; G.lean += -.08; c.burst('spark', G.x + 8, G.y, 12, 6, 2.4, 0, 80)
            yield from stab(me, max(1, me.x - G.x - 24), on)
        yield from me.go(-20, -20, 4.2, True); yield from me.go(o.x - 30 - me.x, 2, 4.6, True); yield from me.go(-3, 66 - me.y, 3); me.dir = 'right'; keys.say('from behind the skin: it bursts in its face')
        def pop(): o.burst(3); G.stuck = None; G.hit(6, 0, 0, 50, size=2); G.lean = .35; c.stop = 2
        yield from stab(me, max(2, o.x - me.x - 17), pop); G.wreck(1.9, 11, 1.2); yield from me.play(Key(CALM, 3)); regrow(me, 14); yield from me.go(74 - me.x if abs(74 - me.x) > 3 else 4); me.dir = 'right'; me.x, me.y = 74, 66; yield from me.stand(16)
    return film(c, go(), 210)
def bitten(me, m):                                   # a foe that touches him strikes him, soft as he is or not
    c = me.c; yield from wait_(lambda: abs(m.x - me.x) < 22 and abs(m.y - me.y) < 8, 24); m.held_ = True; m.jab = 12; yield from wait(5); m.x += 4 * m.f; scratch(c, me.x - 4 * m.f, me.y, 12, 1, 0 if m.f > 0 else 180, 6, 4, 2); yield from me.struck(m.f * me.f, 9); m.held_ = False
def a_fight(level):
    c, me = stage_(level, 46, 66); A = comes(c, 186, 66, lambda: (me.x + 32, 66), 3.4); B = comes(c, 200, 66, lambda: (200, 66)); C = comes(c, 150, -16, lambda: (150, -16)); D = comes(c, -22, 66, lambda: (-22, 66), 3, 'right'); G = comes(c, -30, 66, lambda: (-30, 66), 3, 'right', True)
    def go():
        keys.say('the skin goes ahead of him and strikes'); keys.stick(1); yield from me.go(18, run=True); keys.stick(); B.speed = C.speed = 2.6; yield from lunge(me, 0, A); B.way, C.way = (150, 66), (128, 34); yield from lunge(me, 2, A, True)
        keys.say('he steps out of it, they strike the skin'); B.speed = C.speed = 4; o = yield from step_out(me, 28); me.p = P(sink=1, near=(6, -10)); c.go(B.strike(at_skin(o, 1, 0, 18), stick_in(o))); c.go(C.strike(at_skin(o, .4, -13, 18), stick_in(o))); yield from wait_(lambda: B.stuck and C.stuck, 27)
        keys.say('light held: back into it, both are flung'); D.way = lambda: (me.x - 17, 66) if o.gone else (8, 66); D.speed = 4; yield from slip_in(me, o); away(c, B, C); keys.say('one from behind has him: he turns on it'); G.way = lambda: (22, 66); yield from bitten(me, D); D.way = None
        me.dir = 'left'; keys.press('heavy', 3); keys.say('held: three skins between him and the big one'); outs = []
        for n in range(3):
            me.sk = 'back'; me.grown = 1; me.cracks = 1; o = yield from step_out(me, 24, False, GUARD[n], (-8, 13, -5)[n]); outs.append(o); keys.stage(n + 1)
            if n == 0: c.go(D.strike(at_skin(o, -.9, 10, 14), stick_in(o))); c.go(G.strike(at_skin(o, -1, -2, 24), stick_in(o)))
        yield from wait_(lambda: G.stuck, 26); keys.let('heavy'); yield from me.play(Key(GIVE, 3)); c.flash = 1
        for q in outs[::-1]: q.lit = 1; yield; q.burst(2 if q is not outs[0] else 3); yield from wait(3)
        D.stuck = None; D.wreck(1.8, 7, -1.6) if not D.hidden else None; G.stuck = None; G.hit(-6, 0, 0, 40, size=2); c.stop = 3; yield from wait(3); G.wreck(2, 9, -1.4); regrow(me, 12); keys.stick(-1); yield from me.dash(-54); yield from me.go(46 - me.x, 66 - me.y, run=True); keys.stick(); me.y = 66; me.dir = 'right'; me.x = 46; yield from me.stand(16)
    return film(c, go(), 230)
# ---- b: Worn by Them
SPREAD = P(near=(-14, -19), far=(14, -17), feet=((-6, 0), (6, 0)))
class Hide:
    """the skin with nobody in it, flat: seen whole from before, arms wide, thrown and pulled by two dry threads. x, up from him, a degrees it lies over ahead, w and h how far it stands open"""
    def __init__(s, me): s.me, s.c, s.at, s.old, s.gone, s.x0 = me, me.c, (-8, 24, -8, .8, 1), [], False, 0; s.flat = {(x, y + 16): v for (x, y), v in skin(me.level, SPREAD, 'down', light=.9).items()}; me.sk = 'held'; s.c.each.append(s.draw)
    def px(s, at, t):
        _, _, a, w, h = at; A = math.radians(a); u, v = math.cos(A), math.sin(A); out = {}
        for X in range(-34, 35):
            for Y in range(-34, 35):
                x, y = (X * u + Y * v) / w, (-X * v + Y * u) / h; c = s.flat.get((round(x + .9 * math.sin(y * .28 + t * .9) * min(1, abs(x) / 8)), round(y + 1.2 * math.sin(x * .3 + t * .8) * min(1, abs(x) / 9))))
                if c: out[X, Y] = c
        return out
    def draw(s, sc, t):
        if s.gone: return
        m, f, T = s.me, s.me.f, SMEAR[s.me.level - 1]; x, up = s.at[:2]; q = s.px(s.at, t); X = m.x + f * x
        for i, (o, ox, ou) in enumerate(s.old[::-1]):
            if abs(ox - X) + abs(ou - up) > 5: sc.put(Cell({(f * a, b): T[1 + i] for (a, b), v in o.items() if soft(a * .6 + 9 * i, b * 1.3, 4) > .52 + .12 * i}, True), ox, m.y, lift=ou, shadow=False, z=-.5 - i * .1)
        h = m.hand(); b = (x - h[0] - 5, -up + 6 - h[1])
        for j in (0, 1): sc.put(Cell({(f * a, y): v for (a, y), v in tentacle([(0, 0), (b[0] / 2, b[1] / 2 + 3 + 2 * j), (b[0], b[1] + 5 * j)], 1, 1, TONE[m.level - 1][:2]).items()}, True), m.x + f * h[0], m.y, lift=-h[1] + m.lift, shadow=False, z=-.2)
        sc.flat(Cell({(a, y): 'g' for a in range(-13, 14) for y in range(-2, 3) if (a / 12) ** 2 + (y / 2.5) ** 2 < 1}), X, m.y); sc.put(Cell({(f * a, b): v for (a, b), v in q.items() if b < up + 3}, True), X, m.y + .3, lift=up, shadow=False, z=.4); s.old = (s.old + [(q, X, up)])[-2:]
    def fly(s, *way):                                # places, one a frame
        for at in way: s.at = at; yield
    def to(s, at, n, arc=0, how='both'):
        a = s.at
        for i in range(n): t = EASE[how]((i + 1) / n); s.at = tuple(lerp(p, q, t) for p, q in zip(a, at)); s.at = (s.at[0], s.at[1] + arc * math.sin(math.pi * t), *s.at[2:]); yield
    def home(s, n=6): yield from s.to((-8, 22, 0, .7, .95), n, 6, 'into'); s.gone = True; s.me.sk = 'back'
UPB = P(lean=-.18, near=(-6, -23), feet=((-4, 0), (5, 0)), head=(-1, 0)); DOWNF = P(lean=.35, sink=1, near=(13, -13), feet=((-8, 0), (6, 0)), head=(2, 0)); LOWF = P(lean=.2, near=(12, -19), feet=((-6, 0), (6, 0)), head=(1, 0))
def lash(me, k, foe, both=()):                       # his skin is the net: 0 thrown over it from above; 1 low, and yanked back with who is under it; 2 wide, over two; 3 over his head with who is in it, down on the other side
    c, f, l = me.c, me.f, me.level; keys.tap('light'); me.wake = 1; low = k == 1; yield from me.play(Key(P(lean=.2, sink=2, near=(-3, -9), feet=((-6, 0), (5, 0))) if low else UPB, 6, how='both')); me.wake = 0; h = Hide(me); d = (foe.x - me.x) * f; W = 1.5 if k == 2 else 1.15
    c.go(h.fly(*(((0, 14, 40, 1, .9), (d * .5, 9, 62, 1.15, .95), (d * .85, 9, 76, W, .95), (d, 9, 80, W, .9)) if low else ((3, 30, 14, 1, 1), (d * .5, 32, 36, W, 1), (d * .85, 24, 60, W, 1), (d, 11, 78, W, .9))))); yield from me.play(Key(LOWF if low else DOWNF, 4, 3, 'line'))
    if foe.hidden: yield from h.home(); return
    torn_mark(c, foe.x, foe.y, l, 13); c.thud(foe.x, foe.y, .5); foe.hit(.5 * f, 0, 0, 18, scrap=False); [m.hit(.6 * f, 0, 0, 20) for m in both]; [crumb(c, foe.x + RND(-8, 8), foe.y, 12, l, RND(-1, 1), 0, 1) for _ in range(2 + l)]
    if k == 3 and not foe.big:
        yield from wait(2); foe.grip = True; pull = P(lean=-.25, near=(-5, -24), far=(-2, -26), feet=((-7, 0), (6, 0)), head=(-1, 0)); c.go(me.play(Key(P(lean=.1, near=(6, -25), far=(8, -24), feet=((-6, 0), (6, 0))), 4), Key(pull, 4))); x = me.x
        for i in range(9): a = math.pi * EASE['into'](.25 + .75 * (i + 1) / 9) if i < 8 else math.pi; foe.x = x + f * d * math.cos(a); foe.lift = 29 * math.sin(a); foe.turn = -f * math.degrees(a) * .9; h.at = (d * math.cos(a) + (x - me.x) * f, 12 + foe.lift, 78 - math.degrees(a) * .87, 1.1, .95); yield
        foe.grip = None; foe.turn = 0; foe.lift = 0; torn_mark(c, foe.x, foe.y, 3, 18, -f); c.thud(foe.x, foe.y, 1); c.stop = 2; foe.wreck(1.8, 7, -1.2 * f); [m.wreck(1.6, 6, -f) if not m.worn and m.lift < 2 and abs(m.y - me.y) > 8 else m.hit(-2.4 * f, 0, 2, 16) for m in near(c, foe.x - 8 * f, foe.y, 26, 18) if not m.big]; yield from wait(2)
    else: yield from wait(2)
    if low: foe.hit(-1.1 * f, 0, 3.4, 20, -13 * f)
    c.go(h.home()); yield from me.play(Key(CALM, 7, how='both'))
def worn_px(m):                                      # what it wears: him, smaller the tighter it sits; its own claws and legs look out below
    if not m.worn: return {}
    w = m.worn; t = m.c.t; a = math.sin(t * .8) * 3 * (m.stunned > 0 or m.jab > 0 or w['tight'] < 1); p = P(sink=1, lean=.08 + a * .03, near=(10, -14 + a), far=(9, -20 - a), feet=((-4, 0), (4, 0)), head=(a * .4, 0)); l = w['level']; z = w['tight'] * .95
    px = skin(l, p, size=z, cracks=w['cracks'], light=1 if w['lit'] else .5)
    if m.big: top = min(y for _, y in px); px = {(x, y - top - 34): c for (x, y), c in px.items() if y < top + 17 * z}
    else: px = {(x, y): c for (x, y), c in px.items() if y < -4}
    return {(x * m.f, y): c for (x, y), c in px.items()}
def throw_on(me, foe, tap=True):                     # it flies open, along the stick, and shuts round the first it meets
    c, f, l = me.c, me.f, me.level; keys.tap('heavy') if tap else None; me.wake = 1; yield from me.play(Key(UPB, 7, how='both')); me.wake = 0; h = Hide(me); d = (foe.x - me.x) * f; c.go(h.fly((4, 30, 8, 1.1, 1), (d * .4, 31, 14, 1.3, 1), (d * .7, 27, 16, 1.35, 1), (d * .92, 22, 10, 1.2, 1), (d, 17, 4, .8, 1), (d, 16, 0, .7, 1))); yield from me.play(Key(DOWNF, 6, 3)); h.gone = True; me.sk = 'gone'
    foe.worn = dict(level=l, tight=1, cracks=0, lit=0); foe.stunned = 8; foe.flash = 2; foe.way = None; c.dust(foe.x, foe.y, 7, f); torn_mark(c, foe.x, foe.y, l, 11); [crumb(c, foe.x + RND(-8, 8), foe.y, 18, l, RND(-1, 1), 0, 1) for _ in range(3)]; yield from me.play(Key(DOWNF, 3), Key(CALM, 4, how='both'))
def tear(c, w, way=1):                               # another crack; the third takes it to pieces with who is in it
    q = w.worn
    if not q or w.hidden: return
    q['cracks'] = min(3 if w.held_ is not True or w.big else 2, q['cracks'] + 1); w.flash = 2; w.shake = 1; c.go(calm_down(w)); [crumb(c, w.x + RND(-6, 6), w.y, RND(8, 22), q['level'], RND(-1, 1), 0, 1) for _ in range(3)]
    if q['cracks'] >= 3 and not w.big: rip(c, w, 1)
def calm_down(w): yield from wait(6); w.shake = 0
def rip(c, w, power, both=False):
    q = w.worn; o = Out(c, w.x, w.y, 1 if w.x >= c.me.x else -1, q['level'], OPEN, 3, 0, q['tight']); w.worn = None; o.burst(power, both)
    if not w.big: w.wreck(1.7, 7)
SLOT = ((1, 0), (-.8, -12), (-1, 9))
def pack(c, w, others, n=3, slot=SLOT):              # to them he is what wears his skin: from more than one side they fall on it
    def one(m, side, dy, first):
        yield from wait(first); m.speed = 4
        for _ in range(n):
            if w.hidden or not w.worn or m.hidden: break
            yield from m.strike(at_skin(w, side, dy, 24 if w.big else 18), lambda a: (scratch(c, w.x + 5 * side, w.y, 12, 1, 180 if side > 0 else 0, 5, 4, 2), tear(c, w))); yield from wait(4)
        m.way = None; m.held_ = False
    for m, (side, dy), i in zip(others, slot, (0, 5, 9)): c.go(one(m, side, dy, i))
def shove(me, w, n, into=(), speed=1.4):             # light held: he goes behind who wears it and drives it ahead; let go: it bursts forward
    c, l = me.c, me.level; keys.press('light', 1); yield from me.play(Key(P(lean=.3, near=(13, -13), far=(13, -9), feet=((-7, 0), (6, 0))), 5, max(0, w.x - me.x - 17), 'both')); keys.stage(1); w.stunned = 0; w.held_ = True; hit = set()
    for i in range(n):
        me.p = P(lean=.34, sink=1, near=(13, -13), far=(13, -8), feet=((-7 + 5 * math.sin(i * .7), 0), (5 - 5 * math.sin(i * .7), 0))); me.x += speed; w.x = me.x + 17
        if i % 5 == 0: c.dust(me.x + 10, me.y, 3, 1)
        for m in into:
            if not m.hidden and m not in hit and 0 < m.x - w.x < 19 + 6 * m.big and abs(m.y - w.y) < 13: hit.add(m); m.stuck = None; m.held_ = False; m.hit(3.4, 0, 2.2, 24, 9); scratch(c, m.x - 6, m.y, 10, l, 0, 7, 4, 2); tear(c, w)
        yield
    keys.let('light')
def b_light(level):
    c, me = stage_(level, 46, 66); A = comes(c, 184, 66, lambda: (me.x + 36, 66), 4); B = comes(c, 200, 66, lambda: (200, 66)); C = comes(c, 130, -16, lambda: (130, -16)); wide = level == 2
    def go():
        keys.say('light: his own skin is the net'); yield from me.stand(16)
        if wide: C.speed = 3; C.way = lambda: (me.x + 48, 52)
        yield from lash(me, 0, A); keys.say(('low and back: who is under it comes along', 'the third is wide and falls on two', 'the second: over his head, on the other side')[level - 1])
        if level < 3: yield from lash(me, 1, A); yield from wait_(lambda: A.stunned <= 6 and A.lift <= 0, 20)
        if wide: yield from lash(me, 2, A, (C,)); A.stunned = 0
        if level == 3:
            yield from lash(me, 3, A); w = B; w.speed = 5; w.way = lambda: (me.x + 40, 66); yield from wait_(lambda: w.x < me.x + 46, 24)
        else: w = A; B.speed = 4; B.way = (150, 66)
        keys.say('heavy: on it. now it looks like him'); yield from throw_on(me, w); w.dir = 'right'; o = C if level == 3 else B; pack(c, w, (o,), 1); yield from wait_(lambda: w.worn and w.worn['cracks'] >= 1, 40)
        keys.say('light held: behind it, he drives it ahead'); yield from shove(me, w, (14, 18, 22)[level - 1], (B, C) if w is A else (C,)); yield from me.play(Key(P(lean=-.1, near=(4, -13), far=(5, -10)), 3), Key(GIVE, 2, 3, 'line')); w.held_ = False; rip(c, w, 2)
        for m in near(c, me.x + 36, me.y, 34, 16): m.hit(3, 0, 2.4, 30, 9)
        yield from me.play(Key(GIVE, 4), Key(CALM, 4)); regrow(me, 12); away(c, B, C); yield from me.go(46 - me.x, run=True); me.dir = 'right'; me.x = 46; yield from me.stand(16)
    return film(c, go(), 210)
def shrink(me, w, stages, n=9):                      # heavy held: it sits tighter on it with every stage; let go: all of it flies
    c, l = me.c, me.level; w.held_ = True; w.shake = 1; w.worn['cracks'] = 0
    for k in range(stages):
        for i in range(n): w.worn['tight'] = 1 - (k + i / n) * (.3, .2, .16)[stages - 1]; me.p = P(lean=.1, near=(12 - i % 3, -14), far=(12, -18 + i % 3), feet=((-6, 0), (5, 0))); yield
        keys.stage(k + 1); w.worn['cracks'] = min(3, k + 1); [crumb(c, w.x + RND(-6, 6), w.y, 14, l, RND(-1, 1), 0, 1) for _ in range(3)]
    w.worn['lit'] = 1; yield; yield; keys.let('heavy')
def b_heavy(level):
    c, me = stage_(level, 58, 66); A = comes(c, 186, 66, lambda: (me.x + 38, 66), 4); B, C = comes(c, 214, 66, lambda: (150, 66), 2.2), comes(c, 140, -16, lambda: (132, 34), 1.4)
    def go():
        keys.say('his skin is thrown over the first one'); yield from me.stand(16); yield from throw_on(me, A); A.dir = 'left'; keys.say('they take it for him and tear it apart'); pack(c, A, (B, C), 3); yield from me.settle(4)
        yield from wait_(lambda: A.hidden, 60); yield from wait(3); B.stunned = C.stunned = 0; B.way = None
        if level == 3:                               # the third does not break with him: it takes hold of who tore it
            keys.press('heavy', 3); keys.say('the skin takes the next one by itself'); o = Out(c, A.x, A.y, 1, 3, HIGH, 0, 4); c.go(o.to(CLAP, 6, B.x - 2, 2, 'line')); yield from me.play(Key(P(lean=.1, near=(12, -14), far=(12, -18)), 6)); o.gone = True; w = B; w.worn = dict(level=3, tight=1, cracks=0, lit=0); w.stunned = 30; w.flash = 2; yield from wait(8)
        else: regrow(me, 8); w = B; yield from me.settle(5); keys.press('heavy', level); yield from throw_on(me, w, False)
        c.go(C.strike(at_skin(w, *SLOT[1], 18), lambda m: (scratch(c, w.x, w.y, 14, 1, 90, 5, 4, 2), setattr(w, 'flash', 2)))); keys.say('held: it shrinks on it. let go: it bursts'); yield from shrink(me, w, level); rip(c, w, level)
        if abs(C.x - w.x) < 40: C.stuck = None; C.held_ = False; C.hit(3.4, -.6, 3, 30, 10)
        yield from me.play(Key(GIVE, 6)); regrow(me, 12); yield from me.settle(6); away(c, C); yield from me.stand(42)
    return film(c, go(), 210)
def b_big(level):
    c, me = stage_(level, 58, 66); G = comes(c, 196, 66, lambda: (me.x + 38, 66), 4, big=True); B, C = comes(c, 200, 66, lambda: (200, 66)), comes(c, 140, -16, lambda: (140, -16))
    def go():
        keys.say('too big for it: it fits only its head'); yield from me.stand(18); yield from lash(me, 0, G); yield from throw_on(me, G); G.dir = 'right'; keys.say('blind: the small ones take it for him'); pack(c, G, (B, C), 2); yield from me.settle(6)
        yield from wait_(lambda: G.worn['cracks'] >= 2, 60); keys.say('and it beats about itself'); m = min((B, C), key=lambda q: abs(q.x - G.x))
        def blow(q): (B.hit(3.6, -.4, 3, 40, 12), C.hit(3, .4, 2.6, 40, 10), c.thud(G.x + 14, G.y, 1), torn_mark(c, G.x + 16, G.y, 2, 14))
        G.stunned = 0; yield from G.strike(lambda: (G.x, G.y), blow); keys.say('light held: he strikes from behind it'); keys.press('light', 1); yield from me.play(Key(P(lean=.3, near=(13, -13), feet=((-7, 0), (6, 0))), 6, max(0, G.x - me.x - 24), 'both')); keys.stage(1); yield from wait(4); keys.let('light')
        yield from me.play(Key(P(lean=-.15, near=(-7, -13)), 5), Key(GIVE, 2, 4, 'line')); G.worn['lit'] = 1; yield; rip(c, G, 3); G.hit(5, 0, 0, 40, size=2); c.stop = 2; yield from wait(5); G.wreck(1.9, 12, 1); yield from me.play(Key(GIVE, 5)); regrow(me, 14); away(c, B, C); yield from me.go(58 - me.x); me.dir = 'right'; me.x = 58; yield from me.stand(30)
    return film(c, go(), 210)
def b_fight(level):
    c, me = stage_(level, 44, 66); A = comes(c, 186, 66, lambda: (me.x + 38, 66), 4); B, C = comes(c, 200, 66, lambda: (200, 66)), comes(c, 130, -16, lambda: (130, -16)); D = comes(c, -22, 66, lambda: (-22, 66), 4, 'right'); G = comes(c, 200, 66, lambda: (200, 66), 3.4, big=True)
    def go():
        keys.say('he runs in, his own skin is the net'); keys.stick(1); yield from me.go(18, run=True); keys.stick(); yield from lash(me, 0, A); keys.say('thrown on: they take that one for him'); yield from throw_on(me, A); A.dir = 'right'; pack(c, A, (B, C), 3); yield from me.settle(3)
        yield from wait_(lambda: A.worn and A.worn['cracks'] >= 1, 30); D.way = lambda: (me.x - 17, 66); yield from wait_(lambda: A.hidden, 40); regrow(me, 6); keys.say('one from behind has him'); yield from bitten(me, D); D.way = None; D.stunned = 0; B.way = lambda: (me.x + 40, 66); C.way = None
        keys.stick(-1); me.dir = 'left'; keys.say('over his head with it, down on the other side'); yield from lash(me, 3, D); me.dir = 'right'; keys.stick(); w = B; G.way = lambda: (min(172, w.x + 44), 66); yield from throw_on(me, w); w.dir = 'right'
        keys.say('held: he drives it into the big one'); keys.stick(1); yield from shove(me, w, 12, (G, C), 1.8); keys.stick(); G.way = None; keys.press('heavy', 3); keys.say('held: it shrinks, then all of it flies'); yield from shrink(me, w, 3, 5); c.flash = 1; rip(c, w, 3)
        for m in (C,):
            if not m.hidden and abs(m.x - w.x) < 50: m.wreck(1.6, 6, 1)
        G.hit(6, 0, 0, 50, size=2); c.stop = 2; yield from wait(3); G.wreck(1.9, 9, 1.4); yield; regrow(me, 12); keys.stick(-1); yield from me.dash(-min(52, me.x - 46)); yield from me.go(44 - me.x or 1, run=True); keys.stick(); me.dir = 'right'; me.x = 44; yield from me.stand(14)
    return film(c, go(), 230)
# ---- c: Hatch
def sting_px(me):                                    # out of the husk over his head: a long jointed spine, a needle at its end
    if me.sting is None: return {}
    x, y = me.sting; l = me.level; up = (-30, -34, -44)[l - 1]; q = tentacle([(-7, -17), (-9, up + 6), (lerp(-9, x, .45), up), (x - 5, min(y - 8, up + 9)), (x, y)], (3, 4, 4.6)[l - 1], 1.2, TONE[l - 1], tip=('k', 'W', 's')[l - 1], hooks=(None, 'w', 'w')[l - 1]); way = curve([(-7, -17), (-9, up + 6), (lerp(-9, x, .45), up), (x - 5, min(y - 8, up + 9)), (x, y)]); N = len(way)
    for i in range(6, N - 6, 9):                     # its joints: a dark ring, a thorn on the outer side
        (a, b), (u, v) = way[i - 2], way[i + 2]; d = math.dist((a, b), (u, v)) or 1; nx, ny = (v - b) / d, -(u - a) / d; w = lerp((3, 4, 4.6)[l - 1], 1.2, i / N) / 2
        for j in range(-6, 7): m = j / 6 * (w + .4); q[round(way[i][0] + nx * m), round(way[i][1] + ny * m)] = 'w'
        for j in range(1, 2 + l): q[round(way[i][0] + nx * (w + j)), round(way[i][1] + ny * (w + j))] = 'k' if j == 1 + l else TONE[l - 1][0]
    return q
def egg_px(m):                                       # long swellings: the plate stands off over them, amber comes out of the crack, something bent turns along inside
    out = {}; t = m.c.t
    for j, (z, l) in enumerate(m.eggs):
        cx, cy, tilt = ((-1, -10, -.12), (-6, -6, .3), (5, -7, -.35))[j] if not m.big else ((-1, -20, -.1), (-4, -13, .25), (3, -7, -.2))[j]; L = 3.6 + 2 * z; H = 1 + 1.8 * z + .4 * math.sin(t * (.3 + .2 * z) + j * 2); px = {}; at = math.sin(t * .13 + j * 2) * .55
        for x in range(-math.ceil(L), math.ceil(L) + 1):
            k = x / L
            if abs(k) >= 1: continue
            h = H * (1 - k * k) ** .6; y0 = round(tilt * x); top, low = y0 - round(h), y0 + (abs(k) < .7)
            for y in range(top, low + 1): px[x, y] = ('u' if y > top or k * m.f > .2 else 'o') if y < y0 - (z > .8 and abs(k) < .5) else 'w' if abs(k - at) < .15 or abs(k - at - .22) < .1 and y == low else 'W' if y < low and abs(k) < .4 + .15 * math.sin(t * .2 + j) else 's' if y < low else 'o'
        out.update({(round(cx * m.f) + x, cy + y): v for (x, y), v in ink(px).items()})
    return out
def sting(me, k, foe, held=False):                   # one stab from above, it leaves an egg under the plate
    c, f, l = me.c, me.f, me.level; keys.tap('light') if not held else None; to = lambda: ((foe.x - me.x) * f - 2, -foe.high - 1) if foe else (28, -2); a = (-2, (-34, -40, -50)[l - 1]); me.wake = 1
    for i in range(7): t = ease((i + 1) / 7); me.sting = (lerp(-10, a[0] - 4, t), lerp(-18, a[1], t)); me.p = me.p.mix(P(sink=1.5, lean=.05, near=(5, -9), feet=((-5, 0), (5, 0)), head=(0, 1)), .4); yield
    b = to()
    for i in range(2): t = (.55, 1)[i]; me.sting = (lerp(a[0], b[0], t), lerp(a[1], b[1], t) - (6 if i == 0 else 0)); yield
    if foe and not foe.hidden: scratch(c, foe.x, foe.y, foe.high + 2, l, 70 if f > 0 else 110, 6, 4, 1); foe.flash = 2; foe.stunned = 12; foe.eggs = foe.eggs + [(.5, l)] if len(foe.eggs) < 3 else foe.eggs
    for i in range(4): me.sting = to(); yield
def fold(me):
    a = me.sting or (0, -30)
    for i in range(6): t = EASE['both']((i + 1) / 6); me.sting = (lerp(a[0], -9, t), lerp(a[1], -20, t) - 14 * math.sin(t * math.pi)); me.p = me.p.mix(me.rest, .3); yield
    me.sting = None; me.wake = 0
YOUNG = ((".....kkk..", "...kkWWsk.", "kkkWWkWWsk", "ksWkkWkkk.", ".kk.k.k..."), ("......kkk.", ".kk.kkWWsk", "ksWkWWkWk.", ".kWWkkWkk.", "..kk.k.k.."))
def young(c, x, y, f, l, n, reach, lay=False, prey=None): # pale long young ones: each runs its own straight line ahead, a wake of turf behind it, bites who stands on it, is dust; lay: its bite leaves the next egg
    for i in range(n):
        vy = (i - (n - 1) / 2) * .5; t0 = c.t; st = dict(x=x - f * 5 * (i % 2), y=y + (i - (n - 1) / 2) * 6, on=None, k=0, end=False)
        def d(sc, t, st=st, vy=vy, i=i):
            if st['end']: return
            st['k'] += 1; k = st['k']
            if st['on'] is None:
                st['x'] += f * (3 if k % 9 < 7 else 1.4); st['y'] += vy; h = max(0, 9 - k * 1.8)
                if k % 4 == 0: sc_mark(c, st['x'] - 6 * f, st['y'], l)
                for m in c.foes:
                    if not m.hidden and k > 4 and abs(m.x - st['x']) < 10 and abs(m.y - st['y']) < 9: st['on'] = m; st['at'] = k; m.stunned = 24; m.flash = 2; m.hits += 1; scratch(c, m.x - 4 * f, m.y, 9, l, 0, 5, 4, 2); break
                if abs(st['x'] - x) > reach: st['end'] = True
            else:
                m = st['on']; h = m.high; st['x'], st['y'] = m.x - 6 * f + i * 2 * f, m.y + .2
                if k - st['at'] == 9 or m.hidden:
                    st['end'] = True
                    if not m.hidden and lay: m.eggs = (m.eggs + [(.7, l)])[:3]; m.stunned = 30; m.flash = 2
                    elif not m.hidden: m.wreck(1.5, 6, f) if not m.big else m.hit(2 * f)
            if st['end']: [crumb(c, st['x'] + RND(-3, 3), st['y'], 4, l, RND(-.6, .6), 0, .6) for _ in range(3)]; return
            q = YOUNG[k // 2 % 2]; z = {(u - 5, v - 4): ch for v, row in enumerate(q) for u, ch in enumerate(row) if ch != '.'}
            sc.put(Cell({(u * f, v + 1): ch if ch != 'W' or l > 1 else 's' for (u, v), ch in z.items()}, True), st['x'], st['y'], lift=h, shadow=h < 2, z=1)
        c.each.append(d)
def sc_mark(c, x, y, l): torn_mark(c, x, y, l, 4, 1, 22)
def hatch(me, foes, reach=(56, 66, 80), lay=False):             # heavy: he clicks, they come out
    c, f, l = me.c, me.f, me.level; keys.tap('heavy'); yield from me.play(Key(P(sink=2, head=(1, 2), tilt=10, near=(3, -8), feet=((-5, 0), (5, 0))), 5, how='both')); me.p = P(head=(2, -1), lean=.12, tilt=-8, near=(9, -15), feet=((-5, 0), (5, 0)))
    for m in foes:
        if m.hidden or not m.eggs: continue
        n, z = len(m.eggs), max(q[0] for q in m.eggs); m.eggs = []; crown(c, m.x, m.y, m.high, f, min(2, l), 11 + 3 * n); young(c, m.x + 6 * f, m.y, f, l, n + (z > .8), reach[l - 1], lay) if not m.big else None; torn_mark(c, m.x, m.y, l, 12)
        if m.big: m.hit(3 * f, 0, 0, 40, size=1.6); [c.pieces.append(Scrap(ink({(a, b + a * a // 9): 'o' if b < 0 else 'u' for a in range(-5, 6) for b in (-1, 0, 1) if abs(a) + abs(b) < 6}), m.x + 4 * f, m.y, 12 + 5 * j, f * (1.2 + j), RND(-.6, .6), 2.4, spin=.2, rest=12)) for j in range(3)]; m.tint = {'o': 'w', 's': 'u'}
        else: m.wreck(1.7, 7, .8 * f)
    yield from me.play(Key(me.p, 6)); yield from me.settle(6)
def mother(me, reach=124, row=0, first=True):        # held: his husk opens, a blind one far longer than he comes out behind him, down past his heels, and runs one straight line over all that stands on it
    c, f, l, y = me.c, me.f, me.level, me.y; segs = (6, 9, 14)[l - 1]; W = (3.2, 4, 5.4)[l - 1]; T = TONE[l - 1]; t0 = c.t; x0 = me.x - 8 * f; trod = set(); me.nest = 0; gap = 4 if l < 3 else 5
    def way(u):                                      # out of the split, a loop down behind him, then past
        if u < 16: k = u / 16; return -9 * math.sin(k * math.pi * .9) - 2, 24 * (1 - k * k), -7 * k
        k = min(1, (u - 16) / 34); return u - 20, 0, lerp(-7, row, k * k * (3 - 2 * k))
    def d(sc, t):
        k = t - t0; head = 3.6 * k
        if head - segs * gap > reach + 20: return
        for j in range(segs)[::-1]:
            u = head - j * gap
            if u < 0 or u > reach + 20: continue
            dx, h, dy = way(u); dy += math.sin(u * .11) * 1.6 if u > 30 else 0; r = W * (1.12 if j == 0 else 1 - .55 * (j / segs) ** 1.5) * min(1, .5 + u / 34); px = {}; s_ = math.sin(k * 1.1 + j * 1.3)
            for sd in (1, -1): line(px, (0, -r * .8), (s_ * 3 + 1, (2.5 if sd > 0 else -r * 2 - 1)), 1.2, 'ww')
            for a in range(-7, 8):
                for b in range(-7, 8):
                    q = math.hypot(a * .85, b * 1.1) / r
                    if q < 1: px[a, b - round(r)] = 'w' if a == -round(r * .7) and j else T[0] if a * .2 + b < -r * .2 else T[1] if b < r * .4 else 's' if l == 3 else T[2]
            if j == 0:
                for sd in (-1, 1): line(px, (r - 1, -r), (r + 6, -r + 3.4 * sd + (k % 4 < 2) * sd), 1.4, 'sw')
            X, Y = x0 + f * dx, y + dy; sc.put(Cell(ink({(a * f, b): v for (a, b), v in px.items()}), True), X, Y, lift=h, shadow=h < 1, z=(.6 - j * .01) if u > 54 else -.6 - j * .01)
            if j == 0:
                if k % 4 == 0 and u > 27: torn_mark(c, X - 8 * f, Y, l, 5 + 2 * l, f, 30)
                for m in c.foes:
                    if not m.hidden and m not in trod and abs(m.x - X) < 13 and abs(m.y - Y) < 12: trod.add(m); scratch(c, m.x, m.y, 9, l, 20, 8, 4, 2); m.eggs = []; (m.hit(6 * f, 0, 0, 46, size=2), setattr(m, 'lean', .3 * f)) if m.big else m.wreck(1.7, 6, 1.6 * f)
    c.each.append(d); me.sk = 'gone'
    if first: crown(c, me.x - 8 * f, me.y, 24, -f, l, 9 + 2 * l); [crumb(c, me.x - 8 * f, me.y, 24, l, RND(-1, 1), 0, 1) for _ in range(5)]
def brood(me, stages):                               # the hold: it swells on his back, splits, is out
    keys.press('heavy', stages)
    for n in range(stages):
        for i in range(8): me.nest = 3 * (n + i / 8) / stages; me.wake = 1; me.tremble = i % 2; me.p = me.p.mix(P(sink=3, lean=.28, near=(6, -4), far=(9, -4), feet=((-6, 0), (5, 0)), head=(1, 2)), .3); yield
        keys.stage(n + 1)
    me.tremble = 0; keys.let('heavy'); mother(me) if me.level != 2 else (mother(me, row=-12), mother(me, row=11, first=False)); yield from me.play(Key(P(sink=5, lean=.35, near=(8, -2), far=(11, -3), feet=((-7, 0), (5, 0)), head=(2, 3)), 3), Key(P(sink=4, lean=.3, near=(8, -3), feet=((-7, 0), (5, 0)), head=(1, 2)), 12)); yield from me.settle(8); me.wake = 0
def feed(me, foe, n):                                # light held: the needle stays in, light runs down the spine, the swelling grows
    keys.press('light', 1); c = me.c; e = foe.eggs; foe.held_ = True
    for i in range(n):
        foe.stunned = 4; me.sting = ((foe.x - me.x) * me.f - 2, -foe.high - 1); foe.eggs = [(min(1.4, z + .9 * (i + 1) / n), l) for z, l in e]
        if i % 3 == 0: x, y = me.sting; t0 = c.t; c.each.append(lambda sc, t, t0=t0: sc.put(Cell({(0, 0): 'W', (1, 0): 's', (0, 1): 's', (-1, 0): 'o'}, True), me.x + me.f * lerp(-8, x, min(1, (t - t0) / 8)), me.y, lift=lerp(20, -y, (t - t0) / 8) + 18 * math.sin(math.pi * min(1, (t - t0) / 8)), shadow=False, z=3) if t - t0 <= 8 else None)
        yield
    keys.stage(1); keys.let('light'); foe.held_ = False
def c_light(level):
    c, me = stage_(level, 54, 66); A = comes(c, 184, 66, lambda: (me.x + 30, 66), 4); B, C = comes(c, 200, 62, lambda: (200, 62)), comes(c, 150, 126, lambda: (150, 126))
    def go():
        keys.say('light: a spine out of the husk lays an egg'); yield from me.stand(18); yield from seq(*(sting(me, k, A) for k in range(level))); yield from wait(3); keys.say('light held: he feeds them, they swell'); yield from feed(me, A, 20); B.speed = C.speed = 3; B.way, C.way = (128, 64), (142 if level < 3 else 136, 84); yield from fold(me)
        keys.say(('heavy: a click, they come out and run', 'heavy: a click, they come out and run', 'a click: their bite lays the next egg')[level - 1]); yield from hatch(me, [A], lay=level == 3); yield from wait(18)
        if level == 3: keys.say('and a second click lets those out too'); yield from wait(6); yield from hatch(me, [m for m in (B, C) if m.eggs]); yield from wait(6)
        away(c, B, C); yield from me.stand(26)
    return film(c, go(), 210)
def c_heavy(level):
    c, me = stage_(level, 50, 66); A = comes(c, 184, 66, lambda: (me.x + 30, 66), 4); B = comes(c, 200, 64, lambda: (200, 64))
    def go():
        keys.say('an egg under its plate' if level == 1 else 'two eggs under its plate'); yield from me.stand(18); yield from sting(me, 0, A)
        if level > 1: yield from sting(me, 1, A)
        B.speed = 3; B.way = (120, 65); yield from fold(me); keys.say('a click: they hatch, run ahead and bite'); yield from hatch(me, [A]); yield from wait(14)
        D, E_, F = comes(c, 190, (66, 55, 60)[level - 1], lambda: (me.x + 54, (66, 54, 61)[level - 1]), 3.4), comes(c, 214, (66, 77, 74)[level - 1], lambda: (me.x + 74, (66, 77, 72)[level - 1]), 3.4), comes(c, 232, 66, lambda: (me.x + 98, 63), 3.4) if level == 3 else None
        keys.say('held: the husk swells and splits'); yield from brood(me, level); keys.say(('one long one runs over all in its line', 'two come out, a line on either side', 'the longest one: all in its line')[level - 1]); yield from wait(12); regrow(me, 14); yield from wait(6); away(c, *[m for m in (B, D, E_, F) if m]); yield from me.stand(26)
    return film(c, go(), 210)
def c_big(level):
    c, me = stage_(level, 60, 66); G = comes(c, 196, 66, lambda: (me.x + 34, 66), 4, big=True)
    def go():
        keys.say('three eggs, one under each plate'); yield from me.stand(20); yield from seq(*(sting(me, k, G) for k in range(3))); keys.say('fed, they lift the plates from within'); yield from feed(me, G, 16); yield from fold(me); keys.say('the click: its plates come off'); yield from hatch(me, [G]); yield from wait(4)
        keys.say('bare, it falls to the two long ones'); keys.press('heavy', 2); yield from brood(me, 2); yield from wait_(lambda: G.lean > .1, 14); c.stop = 2; yield from wait(3); G.wreck(1.9, 9, 1.4); yield from wait(4); regrow(me, 14); yield from me.stand(30)
    return film(c, go(), 210)
def c_fight(level):
    c, me = stage_(level, 44, 66); A = comes(c, 186, 66, lambda: (me.x + 30, 66), 4); B, C = comes(c, 200, 62, lambda: (200, 62)), comes(c, 150, 126, lambda: (150, 126)); D = comes(c, -22, 66, lambda: (-22, 66), 4, 'right'); G = comes(c, 200, 66, lambda: (200, 66), 3, big=True)
    def go():
        keys.say('eggs under the first one, fed till they swell'); keys.stick(1); yield from me.go(18, run=True); keys.stick(); yield from sting(me, 0, A); yield from sting(me, 1, A); B.speed = C.speed = 3; B.way, C.way = (124, 64), (138, 84); yield from feed(me, A, 12); yield from fold(me); keys.say('the click: they run for the next ones'); yield from hatch(me, [A])
        D.way = lambda: (me.x - 17, 66); yield from wait(3); keys.say('one from behind has him: a leap, an egg'); yield from bitten(me, D); D.way = None; keys.stick(1); yield from me.dash(26); away(c, B, C); D.stunned = 0; D.way = lambda: (me.x - 28, 66); D.speed = 2; keys.stick(-1); me.dir = 'left'; keys.stick(); yield from sting(me, 0, D); yield from fold(me); yield from hatch(me, [D])
        me.dir = 'right'; G.way = lambda: (min(150, me.x + 52), 66); G.speed = 3.4; keys.say('held to 3: the longest one comes out'); yield from brood(me, 3); yield from wait_(lambda: G.lean > .1, 14); c.stop = 2; yield from wait(2); G.wreck(2, 9, 1.6); yield from wait(2); regrow(me, 12); keys.stick(-1); yield from me.go(44 - me.x, run=True); keys.stick(); me.dir = 'right'; me.x = 44; yield from me.stand(14)
    return film(c, go(), 230)
SCENES = dict(arms=arms, **{f'{k}_{n}': globals()[f'{k}_{n}'] for k in 'abc' for n in ('light', 'heavy', 'big', 'fight')}); LEVELS = {f'{k}_{n}': (l,) for k in 'abc' for n, l in (('big', 2), ('fight', 3))}
