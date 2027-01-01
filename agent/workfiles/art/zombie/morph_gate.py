# morph_gate.py: what only a dead man passes, four ideas of the page zombie-morph. every clip: the man comes up the way and is turned back, then the zombie comes and
# goes through. the way runs up the screen, the gate stands across it, as the pirate's hedge does
from morph_kit import *
import crows
W, H, X = 144, 128, 72
class Goer(Both):
    """the man on foot, up or down the way; then he is the zombie: .dies()"""
    def __init__(s, c, y): super().__init__(c, X, y, 2); s.dir = 'up'; s.pic = man('idle', 0, 'up')
    def tread(s, y1, speed=1.0, face=None, x1=None):
        x0, y0 = s.x, s.y; x1 = s.x if x1 is None else x1; d = math.dist((x0, y0), (x1, y1)); n = max(1, round(d / speed)); f = face or ('up' if y1 < y0 else 'down')
        for i in range(n): k = (i + 1) / n; s.x, s.y = lerp(x0, x1, k), lerp(y0, y1, k); s.pic = man('move', i // 3 % 6, f); yield
        s.pic = man('idle', 0, f)
    def look(s, n, move='idle', i=0, f='up'):
        for _ in range(n): s.pic = man(move, i, f); yield
    def dies(s, y): s.x, s.y = X, y; s.lift = 0; s.pic = None; s.p = s.rest; s.calm = True; s.dir = 'up'; s.fetters_up()
    def fetters_up(s): s.warm = False; s.chains = {'wrist': sets.lay(s.anchor('wrist'), 90, 8, 1, C.LINKS['wrist'])}
def block(x, y, w, seed):                            # one old slab of the wall, lit from the upper left
    px = {}
    for i in range(w):
        for j in range(7):
            v = 'y' if (j == 0 or i == 0) and noise2(x + i, y + j, seed) > .25 else 'n' if j == 6 or i == w - 1 else 'b'; r = soft((x + i) * 1.3, (y + j) * 1.6, seed)
            px[x + i, y + j] = 'n' if r > .76 and v == 'b' else 'b' if r > .7 and v == 'y' else v
    return px
@functools.lru_cache(maxsize=None)
def wall(x0, x1, h=22, seed=3):                      # px round (0, foot): its top seen from above, its face to us
    px = {}; rows = h // 7
    for r in range(rows):
        x = x0 - (r % 2) * 5; n = 0
        while x < x1: w = 9 + round(5 * noise2(r, n, seed)); px.update({q: v for q, v in block(x, -7 * (r + 1) + 1, w, seed + r * 7 + n).items() if x0 <= q[0] < x1}); x += w; n += 1
    top = -7 * rows
    for x in range(x0, x1):
        e = round(1.6 * soft(x, 1, seed))
        for j in range(6 - e): px[x, top - j] = 'W' if j == 5 - e and noise2(x, j, seed) > .3 else 'y' if soft(x, j * 2, seed + 4) > .34 else 'b'
        if noise2(x // 3, 5, seed) > .6: px.update({(x, top + j): 'g' for j in range(round(3 * noise2(x, 6, seed)))})
        if noise2(x // 2, 8, seed) > .45: px.update({(x, -j): 'g' for j in range(round(3.4 * noise2(x, 9, seed)))})
    return ink(px)
def trod(c, seed=2):                                 # the way itself: worn earth up the middle
    px = {}
    for y in range(0, H):
        for x in range(-13, 14):
            if abs(x) + 5 * soft(x, y, seed) < 13 and soft(x * .8, y * .8, seed + 5) > .33: px[x, y] = 's' if soft(x, y * 1.7, seed + 9) > .24 else 'o'
    c.floor(Cell(px), X, 0)
def film(c, g, n=420):
    end = []
    def whole(): yield from g; end.append(c.t)
    fr = c.film(whole(), n=n); return fr[:end[0] if end else n]
class Tall(Stage):                                   # the mobs' kit allows no clip this high, so only its scene is another
    def __init__(s, seed): super().__init__(seed=seed); s.sc = type(s.sc)(W, H, False, seed)
def stage_(seed=5): c = Tall(seed); trod(c); me = Goer(c, H + 6); me.hidden = False; return c, me
def cough(c, me, f, n=2):
    for _ in range(n):
        s_ = 1 if f == 'down' else -1; c.burst('iipp', me.x, me.y + 2 * s_, 12, 6, 1.4, 90 * s_, 90, lift=.7, g=.06, drag=.9, life=16, shape='flake'); me.pic = moved(man('hurt', 0, f), 0, 1); yield from wait(3); me.pic = man('hurt', 0, f); yield from wait(5)
# ---- a: Bad Air. it runs out of a broken old pipe and is too heavy to rise: it fills the hollow, wall to wall
DEEP = 6                                             # px it stands over the ground
def thick(x, y, t):                                  # how thick it lies at a place: two slow sheets that slide over one another
    a = soft(x * .30 + t * .035, y * .52 - t * .012, 3); b = soft(x * .22 - t * .028 + 40, y * .4 + 9, 8); return .55 * a + .45 * b
def edge_(x, y, t): u, v = abs(x + 4) / 64, (y - 71) / 22; return 1 - (u ** 2.6 + abs(v) ** 2.6) ** .8 - .8 * soft(x * .24 + t * .04, y * .36, 12) + .16 - .12 * soft(x * 1.1, y * 1.1 + t * .1, 5)
def bank(row, t, me):                                # a sheet of it four px deep, lifted off the ground: whoever stands in it is in it to the hips. px round (X, row)
    px = {}
    for x in range(-66, 67):
        for y in range(row - 3, row + 1):
            e = edge_(x, y, t)
            if me and (g := math.hypot((X + x - me.x) / 9, (y - me.y - 1) / 5)) < 1: e -= .5 * (1 - g)
            if e < 0: continue
            up = edge_(x, y - 2, t) < 0 or edge_(x - 2, y - 1, t) < 0; low = edge_(x, y + 2, t) < 0; q = thick(x, y, t); r = thick(x + 1, y + 1.6, t)
            v = 'i' if up else 'n' if low else 'i' if .52 < q < .6 and r < q else 'n' if q < .37 else 'p'
            px[x, y - row - DEEP] = v
            if low:
                for j in range(1, DEEP - 1): kept(X + x, y + j, .95 - j / DEEP) and px.setdefault((x, y - row - DEEP + j), 'n' if j < 4 else 'p')
    return px
PIPE = '''....kkkkkkk....
..kkyyybbbbkk..
.kyWkkkkkkkbnk.
.kykkkkkkkkknk.
kyykkkkkkkkknbk
kybkkkkkkkkknbk
kybkkpkkkpkknnk
.kbkkppkppkknk.
.kbnkippipknnk.
..knnkkikknnk..
...kkkikikkk...'''
def bird_dead(c, x, y): q = Cell({(a, -b - 6): v for (a, b), v in crows.BIRD['sit'].items()}); c.sc and c.lies.append((q, x, y))
def air(level):
    c, me = stage_(); on = [None]; scorched = {}
    for x in range(-60, 61):
        for y in range(44, 99):
            if (abs(x + 4) / 60) ** 2.6 + abs((y - 72) / 24) ** 2.6 < 1 - .5 * soft(x * .5, y * .5, 6): scorched[x, y] = 'u' if soft(x, y, 8) > .42 else 'w' if soft(x, y, 8) > .26 else 'o'
    c.floor(Cell(scorched), X, 0); [bird_dead(c, X + a, b) for a, b in ((-27, 99), (24, 96))]; pipe = Cell({(x - 7, y - 11): v for y, r in enumerate(PIPE.split()) for x, v in enumerate(r) if v != '.'}, True)
    c.still += [(Cell(wall(-72, -24, 21)), X, 48), (Cell(wall(25, 73, 21, 8)), X, 48), (pipe, X - 40, 49.5)]
    def d(sc, t):
        for r in range(50, 99, 4): sc.put(Cell(bank(r, t, on[0]), True), X, r, shadow=False, z=0)
        for k in range(3): y = (t * .5 + k * 7) % 21; w = 2 + y / 7; sc.put(Cell({(x, 0): 'i' if abs(x) < w - 1 else 'p' for x in range(-round(w), round(w) + 1)} | {(x, 1): 'p' for x in range(-round(w) + 1, round(w))}, True), X - 40 + math.sin(t * .2 + k), 51 + y * .45, lift=5 - y * .1, shadow=False, z=1)
    c.each.append(d)
    def go():
        yield from me.tread(94, 1.4); yield from me.look(5); on[0] = me; yield from me.tread(80, .8); yield from cough(c, me, 'up', 1); yield from me.tread(74, .35)
        yield from cough(c, me, 'up', 2); yield from me.tread(104, 1.9, 'down', X - 3); yield from cough(c, me, 'down', 2); yield from me.look(4, f='down'); yield from me.tread(H + 24, 1.6); yield from wait(10)
        me.dies(H + 10); yield from me.go(0, 72 - me.y, 1.25); yield from me.stand(26); yield from me.go(0, -10 - me.y, 1.25); on[0] = None; yield from wait(8)
    return film(c, go())
# ---- b: No Heartbeat. an old gate that listens: a round glass over the bars, a line on it that jumps with every heart near it
def post(x0):
    px = {}
    for x in range(12):
        for y in range(-37, 1): r = soft(x + x0, y * 1.2, 5); px[x0 + x, y] = 'k' if x in (0, 11) or y in (-37, 0) else 'W' if x == 2 and r < .7 else 'y' if x < 4 else 'b' if x < 8 else 'n'
        for y in (-27, -14): px[x0 + x, y] = 'k'; px[x0 + x, y + 1] = 'y' if 0 < x < 8 else 'n'
    for x, y in ((3, -33), (8, -33), (3, -4), (8, -4)): px[x0 + x, y] = 'k'; px[x0 + x, y + 1] = 'W'
    for q in list(px):
        r = soft(q[0] * 1.1, q[1], 14)
        if px[q] in 'ybn' and r > .66: px[q] = 'u' if r < .74 else 'w'
    return px
def lintel(line, hot, lit):                          # the beam over the bars and its glass; line {x: y}
    px = {}
    for x in range(-28, 29):
        for y in range(-46, -34): r = soft(x, y * 1.4, 7); px[x, y] = 'k' if y in (-46, -35) or abs(x) == 28 else 'W' if y == -45 and r < .7 else 'y' if y < -42 else 'b' if y < -38 else 'n'; px[x, y] = 'u' if px[x, y] in 'ybn' and r > .68 else px[x, y]
    for x in range(-13, 14):
        for y in range(-55, -30):
            d = math.hypot(x, y + 42)
            if d < 12.6: px[x, y] = 'k' if d > 11.4 or 8.6 < d < 9.7 else 'W' if d >= 9.6 and x + y + 42 < -8 else 'y' if d >= 9.6 and x + y + 42 < 3 else 'b' if d >= 9.6 else 'k' if (x + 60) % 4 and (y + 80) % 4 else 'n'
    for x, y in line.items():
        if abs(x) < 9 and math.hypot(x, y) < 8.6: px[x, -42 + y] = hot
    for x, y in ((-5, -47), (-4, -48), (-3, -48)): px[x, y] = 'y'
    for i, x in enumerate((-22, 21)):                # two lamps
        for a in range(3):
            for b in range(3): px[x + a - 1, -42 + b] = {None: 'w', 'r': 'r', 'l': 'l'}[lit]
        px[x - 1, -42] = {None: 'u', 'r': 'e', 'l': 'W'}[lit]
    return px
def bars(up):                                        # five of them, sharp at the foot; up px they have gone into the beam
    px = {}
    for x in (-14, -7, 0, 7, 14):
        for y in range(-36, 1):
            Y = y - up
            if Y < -36: continue
            for a in range(-1, 3): px[x + a, Y] = 'k' if a in (-1, 2) or y > -1 else 'y' if a == 0 and soft(x, y, 3) > .3 else 'u' if soft(x, y, 3) > .6 else 'b'
    for y in (-24, -10):
        if y - up > -36: [px.__setitem__((x, y - up + j), 'kybk'[j]) for x in range(-16, 17) for j in range(4)]
    return px
def pulse(age):                                      # one beat on the glass, the way a heart draws itself
    return {0: 0, 1: -1, 2: -1, 3: 1, 4: -6, 5: -7, 6: 5, 7: 3, 8: 0, 9: -2, 10: -2, 11: -1}.get(age, 0)
def heart_(level):
    c, me = stage_(); S = dict(beats=[], hot='l', lit=None, up=0, on=False); FOOT = 58
    c.still += [(Cell(wall(-72, -27, 21)), X, FOOT), (Cell(wall(28, 73, 21, 8)), X, FOOT)]; L, R = Cell(ink(post(-28)), True), Cell(ink(post(17)), True); c.still += [(L, X, FOOT + .5), (R, X, FOOT + .5)]
    def d(sc, t):
        line = {}
        for x in range(-8, 9):
            y = 0
            if S['on']:
                for b in S['beats']: y = y or pulse(round((t - b) * 1.6 - (8 - x)) if False else round((t - b) * 1.6) - (x + 8))
            line[x] = y
        full = {}
        if S['on']:
            for x in range(-8, 9): a, b = line[x], line.get(x + 1, line[x]); full.update({(x, 0): 0}); [pts.add((x, y)) for y in range(min(a, b), max(a, b) + 1)] if (pts := S.setdefault('pts', set())) is not None else 0
        px = lintel({}, 'l', S['lit'])
        for x, y in S.pop('pts', set()):
            if math.hypot(x, y) < 8.6: px[x, -42 + y] = S['hot']
        sc.put(Cell(bars(S['up'])), X, FOOT, shadow=False, z=.2); sc.put(Cell(ink(px), True), X, FOOT + .6, shadow=False, z=.4)
    c.each.append(d)
    def hearts():                                    # it hears him: the nearer the quicker
        while True:
            if me.pic is not None and me.y < 112 and not me.hidden:
                S['on'] = True; S['beats'] = [*S['beats'][-3:], c.t]; yield from wait(round(lerp(9, 17, min(1, (me.y - FOOT) / 46))))
            else: yield
    def go():
        c.go(hearts()); yield from me.tread(FOOT + 12, 1.2); S['lit'] = 'r'; yield from me.look(12)
        me.pic = man('lift', 0, 'up'); c.jolt = 1; yield from wait(6); yield from me.look(6, 'lift', 1); c.jolt = 1; yield from me.look(14); S['hot'] = 'r'; yield from me.look(16); yield from me.tread(H + 20, 1.5); S.update(on=False, lit=None, hot='l'); yield from wait(12)
        me.dies(H + 10); S['on'] = True; yield from me.go(0, FOOT + 12 - me.y, 1.25); yield from me.stand(24)            # nothing. it waits for one
        S['lit'] = 'l'; yield from me.stand(8); c.jolt = 2
        for i in range(16): S['up'] = round(33 * EASE['both']((i + 1) / 16)); i % 4 == 1 and (c.burst('uuw', X + random.uniform(-15, 15), FOOT + 1, 34, 2, .5, lift=.2, life=18, glow=False)); yield
        yield from me.go(0, 26 - me.y, 1.25); me.p = me.rest; me.calm = True
        for i in range(5): S['up'] = round(33 * (1 - EASE['into']((i + 1) / 5))); yield
        c.thud(X, FOOT + 1, .8); S['lit'] = None; yield from me.go(0, -10 - me.y, 1.25); S['on'] = False; yield from wait(8)
    return film(c, go())
# ---- c: Nobody Alive. a field full of crows between two dead trees; who has a heart in him does not get through them
def tree(seed, flip=False):                          # dead: a bent trunk, limbs that taper out and hold nothing
    px = {}; r = random.Random(seed)
    def limb(x, y, a, l, w, turn):
        for i in range(round(l)):
            k = i / l; a += turn / l + r.uniform(-.1, .1); x += math.cos(a); y -= math.sin(a); ww = w * (1 - .55 * k)
            for q in range(-math.floor(ww), math.ceil(ww)): px[round(x + q * math.sin(a)), round(y + q * math.cos(a))] = 'u' if q < -ww * .25 and noise2(i, q, seed) > .35 else 'w' if q < ww * .6 else 'n'
            if w > .7 and i > l * .35 and i % max(3, round(l / 3.2)) == 0: s_ = r.choice((-1, 1)); limb(x, y, a + s_ * r.uniform(.6, 1.0), l * r.uniform(.45, .62), ww * .55, -s_ * .7)
        if w > .7:
            for s_ in (-1, 1): limb(x, y, a + s_ * r.uniform(.3, .6), l * r.uniform(.5, .62), w * .42, s_ * .5)
    limb(0, 0, math.pi / 2 + .12, 21, 2.7, -.35); px.update({(x, 0): 'w' for x in range(-5, 5)}); px.update({(-6, 1): 'w', (5, 1): 'w'}); px = {((-x if flip else x), y): v for (x, y), v in px.items()}; return ink(px)
SPOTS = [(-46, 60), (-37, 71), (-31, 56), (-24, 66), (-16, 58), (-9, 68), (-3, 57), (4, 66), (10, 56), (16, 69), (23, 60), (30, 71), (36, 58), (44, 67), (-20, 75), (20, 77), (0, 76), (-42, 48), (41, 47), (12, 47), (-12, 48)]
class Guard(crows.Crow):
    def __init__(s, c, i, spot): s.home = spot; s.i = i; s.mind = 'sit'; super().__init__(c, 1, s.nest, False, i); s.heed = 0
    def nest(s): return X + s.home[0], s.home[1], (s.home[2] if len(s.home) > 2 else 0), 1 if s.i % 2 else -1
    def pose(s):
        if s.fly or s.still: return super().pose()
        if s.heed: return ('look' if (s.c.me.x < s.x) == (s.way > 0) else 'sit'), 0
        return super().pose()
def alive_(level):
    c, me = stage_(); F = crows.Flock(c); T = [(tree(5), X - 50, 52), (tree(9, True), X + 52, 53)]
    for q, x, y in T: c.still.append((Cell(q), x, y))
    F.all += [Guard(c, i, q) for i, q in enumerate(SPOTS)] + [Guard(c, 30 + i, q) for i, q in enumerate(((-55, 52.6, 30), (-45, 52.6, 27), (47, 53.6, 28), (57, 53.6, 31)))]; B = F.all
    c.still += [(Cell(wall(-72, -58, 14)), X, 50), (Cell(wall(60, 73, 14, 8)), X, 50)]
    def go():
        yield from me.tread(98, 1.4)
        for b in B: b.heed = 1                       # every head turns
        yield from me.look(14); yield from me.tread(88, .5); order = sorted(B, key=lambda b: math.dist((b.x, b.y), (me.x, me.y))); c.jolt = 1
        for i, b in enumerate(order): b.beat = i; b.still = False; q = (random.uniform(-26, 26), random.uniform(-9, 3), 6 + i * 2.1 % 30); b.to(lambda q=q, b=b: (me.x + q[0] + 5 * math.sin(c.t * .5 + b.i), me.y - 8 + q[1], q[2] + 3 * math.sin(c.t * .7 + b.i * 2), 1 if math.sin(c.t * .5 + b.i) > 0 else -1), 7, 5, i // 3, lambda b=b: setattr(b, 'still', True), True)
        yield from me.look(7, 'hurt')
        for i in range(30):                          # one black wall that comes at him
            me.y += .95; me.x = X + 2 * math.sin(i); me.pic = man('hurt' if i % 6 < 3 else 'lift', 0, 'up' if i < 16 else 'down'); i % 3 == 0 and c.burst('nnk', me.x, me.y + 1, 12, 2, 1.5, lift=.8, g=.06, life=20, shape='quill', sway=.4, rest=8); i % 8 == 2 and setattr(c, 'jolt', 2); yield
        c.go(me.tread(H + 24, 2.2)); yield from wait(4)
        for i, b in enumerate(order): b.still = False; b.to(b.nest, 18 + i % 6, 10, i % 5); b.heed = 0
        yield from wait(36); me.dies(H + 10); c.go(me.go(0, 88 - me.y, 1.25)); yield from wait(20)
        for b in B: b.heed = 1
        yield from wait(22); yield from me.stand(10)
        for b in B:
            b.heed = 0
            if abs(b.home[0]) < 15 and len(b.home) == 2: w = (b.home[0] + (11 if b.home[0] >= 0 else -11), b.home[1] + 1); b.home = w; b.to(b.nest, 9, 5, abs(b.i * 5) % 14)       # they make room, no more than that
        yield from wait(8); r = B[4]; r.to(lambda: (me.x + 11, me.y - .6 if me.dir == 'up' else me.y, 15 + 0, -1), 16, 10); r.z = 2                             # and one rides with him
        yield from me.go(0, -12 - me.y, 1.25); yield from wait(8)
    return film(c, go())
# ---- d: Under the Wall. nothing in it opens. before it and behind it the earth is loose
def loose(seed, k=0.0, t=0):                         # a bed of dug earth, seen from above; k: it swells
    px = {}
    for x in range(-16, 17):
        for y in range(-7, 8):
            d = (x / 15) ** 2 + (y / 6.4) ** 2 + .5 * (soft(x, y * 1.4, seed) - .5)
            if d < 1: n = soft(x * 1.2, y * 1.8, seed + 2); px[x, y] = 'k' if n < .16 else 'w' if n < .52 else 'u' if n < .8 else 'o' if y < 2 else 'u'
    return px
def heap(k, seed=3):                                 # it rises where he is under it
    px = {}
    for x in range(-13, 14):
        h = 7 * k * max(0, 1 - (x / 12.5) ** 2) ** .7 + 1.5 * k * (soft(x, 3, seed) - .4)
        for j in range(round(h)): px[x, 2 - j] = 'o' if j > h - 1.6 and soft(x, j, seed) > .4 else 'u' if j > h * .45 else 'w'
    return px
def under(level):
    import morph_years as Y
    c, me = stage_(); FOOT = 62; A, B = FOOT + 22, FOOT - 33; c.still.append((Cell(wall(-72, 73, 21, 4)), X, FOOT)); c.lies += [(Cell(loose(3)), X, A), (Cell(loose(9)), X, B)]; K = {A: 0, B: 0}; hand_ = [0, 0]
    c.each.append(lambda sc, t: [K[y] > .05 and sc.put(Cell(ink(heap(K[y]))), X, y + 1, shadow=False, z=.3) for y in (A, B)] and None); c.each.append(lambda sc, t: hand_[0] and sc.put(Cell(Y.hand(*hand_), True), X + 2, B + 1, shadow=False, z=.6))
    def spill(y, n=7): c.burst('uuw', X, y + 2, 2, n, 1.5, lift=1.6, shape='chip', rest=26, glow=False, life=30)
    def go():
        yield from me.tread(FOOT + 9, 1.3); yield from me.look(6)
        for i in range(3): yield from me.look(4, 'lift', 0); me.pic = moved(man('lift', 1, 'up'), 0, -1); c.jolt = 1; c.burst('stone', X, FOOT + 1, 10, 3, 1, 90, 90, lift=.6, life=12, glow=False); yield from wait(5)
        yield from me.look(8); yield from me.tread(A, .8, 'down'); yield from me.look(8, f='down'); yield from me.tread(H + 22, 1.5); yield from wait(8)
        me.dies(H + 10); yield from me.go(0, A - me.y, 1.25); yield from me.stand(10); me.calm = False; me.dir = 'down'
        yield from me.play(Key(P(sink=3, pitch=30, feet=((-3, 0), (3, 0))), 6, how='into'), Key(P(sink=4, pitch=78, feet=((-3, 0), (3, 0))), 5, how='into')); c.thud(X, A + 2, .7); yield from me.play(Key(me.p, 5)); whole = me.cell().px; low = max(y for _, y in whole); me.chains.clear(); me.shade = .5
        for i in range(12): k = EASE['both']((i + 1) / 12); me.pic = {(x, y + round(k * 5)): v for (x, y), v in whole.items() if y + 5 * k < 6 - 16 * k * (.6 + .5 * soft(x, 1, 6)) + 9 * (1 - k)}; K[A] = .75 * math.sin(k * math.pi * .8); i % 3 == 0 and spill(A, 4); yield      # it takes him
        me.hidden = True; me.pic = {}
        for i in range(8): K[A] = max(0, K[A] - .09); yield
        for i in range(12): i % 4 == 0 and (setattr(c, 'jolt', 1), c.burst('stone', X + random.uniform(-9, 9), FOOT - 24, 2, 2, .8, lift=.5, life=16, glow=False)); yield      # something goes by under the wall
        for i in range(8): K[B] = .7 * EASE['out']((i + 1) / 8); i % 3 == 0 and spill(B, 4); yield
        c.jolt = 2; spill(B, 10)
        for i in range(12): hand_[:] = [(.5, .9, 1, 1, 1, 1, 1, 1, .9, .8, .6, .3)[i], (0, 0, -1, -1, 0, 1, 1, 0, 0, 0, 0, 0)[i]]; yield
        hand_[0] = 0; me.y = B + 1; me.hidden = False; me.dir = 'up'; me.shade = 8; spill(B, 10); up = P(sink=4, pitch=34, feet=((-3, 0), (3, 0)))
        for i in range(8): k = (i + 1) / 8; body = zombie.cell(2, 'up', up).px; top = round(14 * (1 - EASE['out'](k))); me.pic = {(x, y + top): v for (x, y), v in body.items() if y + top <= 1}; K[B] = .7 * (1 - k); yield
        me.pic = None; me.fetters_up(); yield from me.play(Key(up, 3), Key(me.rest, 8, how='both')); me.calm = True; c.burst('uuw', me.x, me.y + 1, 14, 9, 1.2, lift=.6, shape='chip', rest=16, glow=False); yield from me.stand(8); yield from me.go(0, -12 - me.y, 1.25); yield from wait(8)
    return film(c, go())
SCENES = dict(air=air, heart=heart_, alive=alive_, under=under); LEVELS = {n: (2,) for n in SCENES}
