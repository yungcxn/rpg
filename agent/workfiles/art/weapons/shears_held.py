# shears_held.py: three rival held heavies for the Shears' set Open, Shut: finger down opens them, finger up shuts them, and he never turns by himself
# a All In One Shut: he runs with them open, who is ahead is taken along, one shut for all. b One Half Stays: a half stands in the ground, a cord to the other
# in his hand; let go, both come together over all between. c It Falls When I Shut Them: each push of the stick a run through somebody, let go, all fall at once
# the blade is shears_skin's look c, Not Steel At All: bronze gone dark, black glass, a horn ground to an edge; its import swaps smear, meet and tuft in shears too
from arms import *
import keys, shears_skin as K, shears as S
K.NOW[0] = 'c'; K.THREAD['c2'] = ('s', 's', 's'); K.GLINT['c2'] = 'Wb'
from shears import B, Mob, Land, fx, later, lay, sliver, nick, meet, pair, push, comes, snippets, noise2
R = random.Random(11)
C = lambda c, *a, **k: c.pieces.append(Piece(*a, **k)) or c.dead.append(c.pieces[-1])
class Held(S.Shearer):
    """between: px the far half lies behind the foes, the near one before them. lone: his second half is out of his hands"""
    lone = False
    def hand(s, off=False): return (9 - 2 * off, -9) if s.dir == 'up' and s.act == 'shears_snap' and s.held else super().hand(off)      # looking up the shut pair stands beside his head, never on it
    def draw(s, sc):
        b, off, th = s.between, s.off, s.weapon.thread
        if s.lone: s.off = None; s.weapon.thread = 'cut'
        if b:
            class Deep:
                flat = staticmethod(sc.flat)
                def put(_, cell, x, y, lift=0, flip=False, shadow=True, z=0): sc.put(cell, x, y, lift=lift, flip=flip, shadow=shadow, z=-b if abs(z - s.z - .59) < .004 else b if abs(z - s.z - .57) < .004 else z)
            Hero.draw(s, Deep())
        else: Hero.draw(s, sc)
        s.off = off; s.weapon.thread = th
def half(level, ang, way): return K.skin(f'c{level}', ang, 10, way)
def scene(level, x, y=62, ground='grass', dir='right'): c = Land(ground=ground); return c, Held(c, x, y, level, dir)
def X_(h): return 32 if h.dir != 'up' else 4            # how far the shut halves lie across each other; looking up they stay close
def charge(h, stages, per=8, last=8):                   # the loved opening: a stage wider each, the spring trembles; the finger stays down
    keys.press('heavy', stages); h.calm = False; W = (40, 62, 84, 100)
    for i in range(stages):
        yield from h.play(B('shears_run', 0, per - 3, ang=-W[i + 1] * .8, ang2=W[i + 1] * .62, how='out', go=-1, at=(5, -9), h2=(3, -5))); keys.stage(i + 1); h.tremble = 1
        x, y, up = h.tip(); h.c.burst('spark', x, y, max(2, up), 3 + i * 2, 1.4, 180, 120, life=9); yield from h.play(B('shears_run', 0, 3, at=(5, -9), h2=(3, -5))); h.tremble = 0
    yield from h.play(B('shears_run', 0, last, ang=-W[stages] * .86, ang2=W[stages] * .66, at=(5, -9), h2=(3, -5)))
def wake(h, one=False, n=15, wide=1.0):                 # the run leaves two thin torn lines low over the grass, one on each side of his way, and they end well behind him; one: only the half in his hand draws
    c, l = h.c, h.l; x0, y0 = h.x, h.y; seed = R.randrange(99); V = h.dir in ('up', 'down'); W = (6, 7, 9)[l - 1] + 2 * V
    def d(sc, k):
        dx, dy = h.x - x0, h.y - y0; L = math.hypot(dx, dy); a = max(0, k - 6) / (n - 6)
        if L < 14 or a >= 1: return
        ux, uy = dx / L, dy / L; nx, ny = (1, 0) if V else (0, .75); px = {}; e = L - (12 if not V else 16)
        for sd in ((1,) if one else (-1, 1)):
            lag = 5 * (sd > 0) + 3
            for i in range(round(lerp(lag, e, a ** 1.4)), round(e - 4 * (sd < 0))):
                m = soft(i * .32, sd * 4 + 3, seed); t = i / max(1, e)
                if m < .15 + .6 * a + .12 * (t < .2): continue
                o = sd * (W + (soft(i * .12, 9, seed + sd) - .5) * 3); x, y = round(x0 + ux * i + nx * o), round(y0 + uy * i + ny * o - 2); px[x, y] = 'W'; fat = m > .42 and t > .2 and k < 10
                if fat: px[(x + 1, y) if V else (x, y + 1)] = ('b', 'k', 'n')[l - 1]
                if fat and l == 3: px[(x - 1, y) if V else (x, y - 1)] = 'W'
                if l == 2 and i % 3: px[(x + sd * 3 + round(math.sin(i * .3 + k) * 1.4), y) if V else (x, y + sd * 3 + round(math.sin(i * .3 + k) * 1.4))] = 's'
        sc.flat(Cell(px), 0, 0)
    fx(c, n, d)
# ---- what is done to them: cut along lines, the parts leave each other, lie, go
def split(px, lines):                                   # lines: (slope, off) through the body, off px up from its feet
    out = {}
    for (x, y), v in px.items(): out.setdefault(tuple(y + off < slope * x for slope, off in lines), {})[x, y] = v
    return [q for q in out.values() if len(q) > 13]
def apart(c, foe, lines, power=1.0, way=0, up=1.6, rest=26, dust=6, fan=.9):     # it comes apart along the cuts, bright along the cut faces, the upper parts slide off first
    if foe.hidden: return
    foe.dark = -99; foe.lean = 0; q = foe.cell().px; foe.hidden = True; foe.way = None; high = foe.high
    for P in split(q, lines):
        rim = {p: ('W' if v != 'k' and any((p[0] + a, p[1] + b) in q and (p[0] + a, p[1] + b) not in P for a, b in ((0, 1), (0, -1), (1, 0), (-1, 0), (0, 2), (0, -2))[:6 if high > 15 else 4 if len(P) > 40 else 0]) else v) for p, v in P.items()}
        X = sum(x for x, _ in P) / len(P); Y = sum(y for _, y in P) / len(P); low = max(y for _, y in P); top = Y < -high * .9; f = 1 if X >= 0 else -1
        C(c, {(x - round(X), y - low): v for (x, y), v in rim.items()}, foe.x + X, foe.y + (1 if top else 0), max(0, -low + foe.lift), way * (1 if top else .35) + f * power * (fan if top else .3), 0, up * (1.1 if top else .25) * power, .33, 0, rest=getattr(c, 'rest_', rest), bounce=.2)
    dust and c.dust(foe.x, foe.y, dust, 1)
SLOPE = (.45, -.4, .15)
def one(foe, i=0): return [(SLOPE[i % 3], foe.high * 1.05)]
def cross(foe): return [(.8, foe.high * 1.05), (-.8, foe.high * 1.05)]
def topple(c, foe, slope, off, f=1, rest=34):            # a big one: the upper part slides down along the cut, tips over and lies; the legs stand a moment, then sit down
    if foe.hidden: return
    foe.dark = -99; foe.lean = 0; q = foe.cell().px; foe.hidden = True; foe.way = None; up, low = {}, {}
    for (x, y), v in q.items(): (up if y + off < slope * x else low)[x, y] = v
    face = lambda P: {p: ('W' if v != 'k' and any((p[0] + a, p[1] + b) in q and (p[0] + a, p[1] + b) not in P for a, b in ((0, 1), (0, -1), (1, 0), (-1, 0), (0, 2), (0, -2))) else v) for p, v in P.items()}
    up, low = face(up), face(low); X = sum(x for x, _ in up) / len(up); Y = max(y for _, y in up) - 4; up = {(x - round(X), y - round(Y)): v for (x, y), v in up.items()}; x0, y0, n = foe.x, foe.y, 17
    def d(sc, k):
        gone = max(0, (k - n - rest + 14) / 14); ebb = lambda q: q if not gone else {p: ('W' if soft(p[0] * .7, p[1] * .7, 4) < gone + .12 else v) for p, v in q.items() if soft(p[0] * .7, p[1] * .7, 4) > gone}       # it goes as grain blown off it, lit where it breaks
        sc.put(Cell(ebb(low if k < n - 3 else squash(Cell(low), 1.06, .86).px)), x0, y0)
        s = min(1, k / n); a = 78 * f * max(0, (s - .3) / .7) ** 1.8; m = 26 * s ** 1.5; P = up if a == 0 else rot(Cell(up), a).px; b = max(y for _, y in P); h_ = max(0, lerp(-Y, b, s ** 2.2))
        sc.put(Cell(ebb(P)), x0 + X + f * m, y0 + 2, lift=h_, shadow=False, z=2)
        if k == n - 1: c.thud(x0 + X + f * m, y0 + 2, .9)
    fx(c, n + rest, d)
def shred(h, foe, n=1.0):                               # what the edges clip off it: tufts (1), snipped threads with them (2), thick tufts and chips (3); never thrown at him
    if foe.hidden: return
    l, T = h.l, S.hue(h, foe); f = 1 if foe.x > h.x else -1; f = f if abs(foe.x - h.x) > 6 else R.choice((-1, 1)); S.wool(h.c, foe.x + 5 * f, foe.y, foe.high + 3, max(2, round((4, 4, 6)[l - 1] * n)), (2.4, 2.6, 3)[l - 1], 0 if f > 0 else 180, 100, (1.2, 1.4, 2)[l - 1], 1.8, 6, (T[0], T[1], T[1] if l < 3 else T[2]), g=.34); l == 2 and snippets(h.c, foe.x, foe.y + 1, foe.high, 4, 0 if f > 0 else 180, 1.6)
def strike(h, foe, power=1.4, up=1.2, stun=26): push(h, foe, power, up, stun)
# ---- a: All In One Shut
SLOT = ([(39, 0)], [(34, 4), (55, -5)], [(37, 5), (55, -5), (71, 4)])      # the row ahead of the points: px before him, px to the side
def torn(P, l, seed, old=0, fat=0):                     # a line torn in the turf along P: crooked, now thin now wide, with gaps, its far lip lit
    px = {}; L = 0
    for A, D in zip(P, P[1:]):
        m = max(1, round(math.hypot(D[0] - A[0], D[1] - A[1]) * 1.3))
        for q in range(m):
            L += 1; x, y = lerp(A[0], D[0], q / m), lerp(A[1], D[1], q / m); s = soft(L * .5, 9, seed); o = (soft(L * .22, 5, seed) - .5) * 5; V = abs(D[0] - A[0]) < abs(D[1] - A[1]); x, y = round(x + o * V), round(y + o * (not V))
            if s < .3 + old * .7 or L < 5: continue
            w = (1, 1, 2)[l - 1] + (s > .62) + (fat and s > .45)
            for i in range(w): px[x, y + i] = 'k' if i == 0 and w > 1 else 'w'
            if s > .56 and w > 1: px[x, y - 1] = 'u' if l != 2 or L % 5 else 's'
            if l == 3 and s > .6: px[x + 1, y - 2] = 'u'
    return px
def furrow(c, a, b, l, life=40):                        # ploughed by a point from a to b in three frames
    seed = R.randrange(99); fx(c, life, lambda sc, k: sc.flat(Cell(torn([a, (lerp(a[0], b[0], min(1, (k + 1) / 3)), lerp(a[1], b[1], min(1, (k + 1) / 3)))], l, seed, max(0, (k - life + 14) / 14), 1)), 0, 0))
def scratch(h, foes=(), life=40):                                # the two open tips tear the grass: 1 a score, 2 finer with thread left in it, 3 two furrows; they bend together where he shuts
    c, l = h.c, h.l; T = [[], []]; seed = R.randrange(99); end = [None]; V = ((-13, 12), (-17, 15), (-21, 18))[l - 1]
    def d(sc, k):
        old = 0 if end[0] is None else max(0, (c.t - end[0] - life + 14) / 14)
        if old >= 1: return
        u = h.weapon.reach * .86 + 7; z = 1 if end[0] is None else max(0, 1 - (c.t - end[0]) / 4); far = max([12] + [q - u + 10 for q in h.row_])
        if end[0] is None or z > 0: [T[j].append(h.ground(u + (1 - z) * far, V[j] * (math.sin(math.pi * (.5 + .5 * (1 - z))) if z else 0))) for j in (0, 1)]
        if len(T[0]) < 2: return
        px = {}; [px.update(torn(T[j], l, seed + j * 7, old)) for j in (0, 1)]
        sc.flat(Cell(px), 0, 0)
    fx(c, 240, d); return lambda: end.__setitem__(0, c.t)
def carry(h, foes, take):                               # whom the open points reach goes along ahead of them, in a row, a step apart
    got = h.got = []; up = h.dir in ('up', 'down'); h.row_ = []
    def slot(i): u, v = SLOT[take - 1][i]; return h.ground(u * (1.16 if up else 1), v)
    def g():
        while h.taking:
            for f in foes:
                if f not in got and len(got) < take and not f.hidden and not f.big:
                    x, y = slot(len(got)); a = (x - f.x) * h.f if not up else (y - f.y) * (-1 if h.dir == 'up' else 1)
                    if a >= -2: got.append(f); h.row_.append(SLOT[take - 1][len(got) - 1][0]); f.way = None; f.held_ = True; f.stunned = 40; f.flash = 1; h.c.burst('spark', f.x - 8 * h.f * (not up), f.y + 1, 6, 4, 2, 0 if h.f > 0 else 180, 100, life=9); h.c.jolt = max(h.c.jolt, 1)
            for i, f in enumerate(got):
                x, y = slot(i); t = h.c.t; f.vx = f.vy = f.vu = 0; f.x += max(-24, min(24, x - f.x)); f.y += (y - f.y) * .7; f.stunned = max(f.stunned, 8); f.lean = -.2 * h.f * h.fast + .07 * math.sin(t * .9 + i * 2); f.lift = (1 if (t + i * 2) % 4 < 2 else 0) + h.fast
                if t % 3 == i % 3 and h.fast > .2: h.c.dust(f.x - 5 * h.f, f.y + 2, 2, -h.f)
            yield
        for f in got: f.held_ = False; f.lean = 0; f.lift = f.vu = 0
    h.c.go(g())
W_A = (50, 54, 58)
def scoop(h, foes, dist, take=None, n=11, drag=8, stick=True):    # the stick pushed while they stand open: the run, everybody ahead is taken along; heavy at the end of it, they still kick between the halves
    take = take or h.l; w = W_A[h.l - 1]; h.solid = False; h.taking = True; h.fast = 1; carry(h, foes, take); done = scratch(h); wake(h)
    h.l == 2 and net(h, n + drag + 2)
    k = dict(up=(0, -1), down=(0, 1), left=(-1, 0), right=(1, 0))[h.dir]; keys.stick(*k); far = dist
    yield from h.play(B('shears_run', 1, n, ang=-w, ang2=w * .74, how='out', go=dist * .86, at=((7, 8, 10)[h.l - 1], -10), h2=(6, -4), back=False)); h.fast = .3; h.c.dust(h.x, h.y, 4, -h.f)
    if drag:
        for i in range(drag): h.fast = .3 * (1 - i / drag); yield from h.play(B('shears_run', 2 if i < 3 else 1, 1, ang=-w + (3 if i % 2 else -2), ang2=w * .74 + (-3 if i % 2 else 2), go=dist * .14 / drag, at=((7, 8, 10)[h.l - 1], -10), h2=(6, -4), back=False))
    keys.stick(); done()
def net(h, n):                                          # level 2: two gold threads run from either tip round the row and hold it together
    c = h.c
    def d(sc, k):
        if not h.taking: return
        a, b = h.tip(), h.tip(off=True); A, E = (a[0], a[1] - a[2]), (b[0], b[1] - b[2]); u0 = h.weapon.reach * .6 + 8; end = max([u0 + 9] + [u + 10 for u in h.row_]) + 4 * h.fast; far, near_ = {}, {}
        tone = lambda i, j: 'W' if (i + k * 2) % 17 < 2 else 's' if (i + j * 5) % 13 else 'o'
        for j in (0, 1):
            if not h.row_: continue
            for sd, T, px in ((-1, A, far), (1, E, near_)):
                for i in range(91):
                    t = i / 90; q = 1 - (1 - t) ** 1.6; m = math.cos(t * math.pi / 2) ** .5; x, y = h.ground(lerp(u0, end + j * 3, q), sd * (12 + j * 2) * m * (-1 if h.dir == 'down' else 1)); g = min(1, t * 5); px[round(lerp(T[0], x, g)), round(lerp(T[1], y - 4 - 2 * j + math.sin(i * .3 + k) * .6, g))] = tone(i, j)
        lay(sc, far, h.y, -14); lay(sc, near_, h.y, 14)
    fx(c, n, d)
def around(h, u0, u1, up=8, wide=1.0):                   # the shut of a: from either tip a cut runs out round the whole row, they meet beyond the last and close flat through all of them
    c, l = h.c, h.l; rough = K.WAY[h.look][1]; W = (2.6, 2.9, 4)[l - 1] * wide; seed = R.randrange(99); V = h.dir in ('up', 'down'); P0 = h.x, h.y; u0 = min(u0, u1 - 30); D = min((13, 16, 19)[l - 1], (u1 - u0) * .36)
    at = lambda u, v: (lambda q: (P0[0] + q[0], P0[1] + q[1] - up))(h.scr(u * (1.16 if V else 1), v))
    G = [[at(lerp(u0, u1, i / 24), sd * b * (min(1, .45 + i / 14) if i < 8 else ((24 - i) / 16) ** 1.15)) for i in range(25)] for b in (D, D * .3, 1.2, .6) for sd in (-1, 1)]
    def d(sc, k):
        m = min(3, k)
        for j, sd in enumerate((-1, 1)):
            px = sliver(G[m * 2 + j], W * (1.05, 1, .8, .6, .45, .3)[k], lambda a, t, x, y: None if k > 2 and soft(x, y, seed) < (k - 2) * .2 else 'W' if a * sd < .3 else 's' if l == 1 else 'k' if l == 2 else rough(a * sd, t, 0, x, y, seed), (0, 0, 0, .3, .55, .75)[k], 1, sd if l == 3 else 0); lay(sc, ink(px) if k < 5 else px, P0[1], -16 if sd < 0 and k == 0 else 16, True)
    fx(c, 6, d)
def allshut(h):                                         # the finger goes up: one shut round the whole row; level 3 the horn throws them open by itself, the second meets them as they come down
    keys.let('heavy'); c, l = h.c, h.l; h.taking = False; got = [f for f in getattr(h, 'got', []) if not f.hidden]; c.busy = max(c.busy, len(c.sc.frames) + 14); h.weapon.thread = None; a0 = max(-74, h.ang - 10); side = h.scr(1, 0)[0]; row = getattr(h, 'row_', []) or [30]; end = row[-1] + 11
    def bite(go, power, up, high, wide):
        yield from h.play(B('shears_snap', 1, 1, ang=-26, ang2=20, how='line', go=go, at=(8, -11), h2=(8, -4))); T = [f for f in got if not f.hidden]; around(h, h.weapon.reach * .7 + 6, end - go + 4, high, wide); c.jolt = 3 if T else 1; c.stop = 2 if T else 0; [(push(h, f, power, up, 26), setattr(f, 'flash', 0), l < 3 and later(c, 1, lambda f=f: setattr(f, 'flash', 2))) for f in T]      # the white comes a frame after, so the cuts round them are seen
        x, y = h.pt(end - go + 3, 0, high); T and c.burst('spark', x, h.y if side else y + high, high, 5 + l, 2.6, 0 if side >= 0 else 180, 90, life=9, streak=3)
    shutting = lambda hold, tail: h.play(B('shears_snap', 1, 1, ang=22, ang2=-22, at=(8, -12), h2=(8, -3)), B('shears_snap', 2, hold, ang=X_(h), ang2=-X_(h), at=(8, -12), h2=(8, -3)), B('shears_snap', 3, tail, ang=28, ang2=50, how='both', at=(7, -7), h2=(4, -6)))
    def parts(cuts, power, up, fan, n):
        yield; yield
        for i, f in enumerate(got): f.held_ = False; shred(h, f, n); apart(c, f, cuts(f, i), power, (.9 + .8 * i) * side, up, fan=fan)
    if l < 3: yield from bite(8, .8, 1, 8, 1); c.go(parts(one, .9, 1.5, .3, .6)); yield from shutting(6, 6); h.solid = True; return
    yield from bite(6, .25, 3.5, 9, 1); yield from shutting(4, 1); yield from h.play(B('shears_shear', 0, 4, ang=-80, ang2=64, how='out', go=-1, at=(6, -11), h2=(6, -4))); K.shed(h, h.x + 6 * h.f, h.y, 8, 3, 180 if h.f > 0 else 0, 90, 1.2)
    yield from bite(5, .5, .6, 17, 1.1); c.go(parts(lambda f, i: cross(f) if i == 1 else one(f, i), 1.1, 1.8, .5, .25)); yield from shutting(6, 6); h.solid = True
def a_rule(level):
    c, h = scene(level, 34); a = Mob(c, 84, 62, 'crab'); b = Mob(c, -14, 58, 'imp', 'right'); d = Mob(c, -40, 66, 'crab', 'right')
    def go():
        keys.say('FINGER DOWN: THEY OPEN'); yield from h.stand(9); yield from charge(h, 1, 7, 3); keys.say('PUSHED: HE RUNS, IT COMES ALONG'); yield from scoop(h, [a], 74, 2, 13, 10); keys.say('FINGER UP: SHUT'); comes(b, h, 48, 2.6); comes(d, h, 70, 3); yield from allshut(h); yield from h.stand(4)
        h.dir = 'left'; keys.say('TWO OF THEM: OPEN WIDER'); yield from h.stand(5); yield from charge(h, 2, 7, 2); b.way = d.way = None; keys.say('BOTH COME ALONG'); yield from scoop(h, [b, d], 42, 2, 12, 10); keys.say('ONE SHUT FOR BOTH'); yield from allshut(h); yield from h.stand(4)
        h.dir = 'right'; keys.say('NOBODY THERE'); yield from h.stand(3); yield from charge(h, 1, 7, 1); yield from scoop(h, [], 52, 2, 12, 2); keys.say('THEY SHUT ON AIR'); yield from allshut(h); yield from h.stand(99)
    return c.film(go(), n=210)
# ---- b: One Half Stays
@functools.lru_cache(maxsize=3000)
def giant(level, ang, long, way):                       # the half as it is, its blade drawn out to long px from ring to tip, the grip stays as small and goes dark: only while the great pair moves
    T = half(level, 0, way); u0 = min(x for x, _ in T); g = 3 - u0; k = max(.6, (long - g) / (S.REACH[level - 1] - 3)); v = max(1, k ** .55); dim = dict(W='w', y='w', b='n', e='w', o='w', u='w', s='u', r='w')
    return shape(lambda a, b: dim.get(T.get((round(a + u0), round(b))), T.get((round(a + u0), round(b)))) if a < g else T.get((round((a - g) / k + 3), round(b / v))), ang, (math.ceil(long) + 2, 16))
def stood(level, way, lean=0):                          # a half that stands in the ground: its point is sunk and stays, its ring looks up and leans by lean degrees to the right
    r = S.REACH[level - 1] - (4, 5, 6)[level - 1]; a = math.radians(90 + lean); return {(round(x - math.cos(a) * r), round(y - math.sin(a) * r)): v for (x, y), v in half(level, round(90 + lean) % 360, way).items() if y - math.sin(a) * r <= 0}
TALL = (24, 34, 46)
class Line:
    """the pair as wide as he ran: one half stands at x0, y0, the other hangs from his hand, a cord from ring to ring over everybody between. let go, the cord pulls the rings
    together: both halves tip up on their points towards each other, drawn out as long as the line needs, then the points run in from both ends. s.way: the opening o a frame"""
    def __init__(s, h): s.h, s.x, s.y, s.state, s.k, s.lean = h, h.x + 2 * h.f, h.y, 'open', 0, 0; s.f = h.f; s.l = h.l; s.up = 0; s.dir = h.dir; h.lone = True; fx(h.c, 400, s.draw); C(h.c, {(0, 0): 'w', (1, 0): 'u'}, s.x, s.y, 1, -1, 0, 1.5, rest=12); h.c.burst('dirt', s.x, s.y, 1, 6 + 3 * s.l, 1.3, lift=1.6, shape='chip', rest=20, glow=False); h.c.jolt = 1 + s.l // 2
    def ring(s): r = s.h.weapon.reach + 3 - (4, 5, 6)[s.l - 1]; return s.x + math.sin(math.radians(s.lean)) * r, s.y, r
    def ends(s): h = s.h; return (s.x, s.y), (h.x + h.scr(-16, 0)[0], h.y + h.scr(-16, 0)[1])
    def draw(s, sc, k):
        c, h, l = s.h.c, s.h, s.l; s.k += 1
        if s.state == 'gone': return
        if s.state == 'open':
            pull = min(1, math.hypot(h.x - s.x, h.y - s.y) / (40, 60, 90)[l - 1]); s.lean = 8 * pull * s.f * (1 if s.dir in ('left', 'right') else 0) + math.sin(s.k * 1.1) * (1 + pull)
            sod = {(x, y): 'w' if (x + y) % 3 else 'u' for x in range(-4, 5) for y in range(-1, 2) if abs(x) + abs(y) * 2 <= 4 + (x % 3 == 0)}; sc.flat(Cell({**{(x, y): c.rim for x in range(-7, 8) for y in range(-1, 3) if (x / 7) ** 2 + (y / 2.5) ** 2 < 1}, **sod}), s.x, s.y); sc.put(Cell(stood(l, -s.f, s.lean)), s.x, s.y, shadow=False); x, y, u = s.ring(); s.cord(sc, (x, y - u), s.fist(), 1); return
        s.close(sc)
    def fist(s): b = s.h.hand(); return s.h.x + b[0] - s.h.scr(2, 0)[0], s.h.y + b[1] - 1 - s.h.lift
    def cord(s, sc, A, E, slack, z=.5):                  # 1 a leather thong, 2 gold threads, three deep, 3 a rope of the wool, twisted; from A to E on the screen
        h, l = s.h, s.l; (x0, y0), (x1, y1) = A, E; L = math.hypot(x1 - x0, y1 - y0); far = min(1, L / (40, 60, 90)[l - 1]); n = max(8, round(L))
        for j in range((1, 3, 1)[l - 1]):
            px = {}; sag = (3 + 9 * (1 - far) + (math.sin(s.k * .5 + j) + 5 * j) * (l == 2) + math.sin(s.k * .7) * .8) * slack
            for i in range(n + 1):
                t = i / n; x, y = lerp(x0, x1, t), lerp(y0, y1, t) + sag * 4 * t * (1 - t)
                if l == 3: px.update({(round(x), round(y) + e): ('W', 'y', 'b')[(i + e * 2 + s.k // 3) // 2 % 3] if e < 2 else 'k' for e in (0, 1, 2)}); px.setdefault((round(x), round(y) - 1), 'k')
                elif l == 2: px[round(x), round(y)] = 'W' if (i - s.k * 2 + j * 9) % 23 < 2 else 's' if (i + j * 3) % 7 else 'o'
                else: px[round(x), round(y)] = 'u' if i % 6 else 'e'; px[round(x), round(y) + 1] = 'w'
            lay(sc, px, (s.y + h.y) / 2 + 2 if s.dir != 'down' else s.y, z)
    def shape(s, o, home=0):                             # the two halves at an opening o (1 as he left them, 0 the points meet, below 0 crossed), home 0..1: back to their own size -> point, angle, long each
        (x0, y0), (x1, y1) = s.e0, s.e1; mx, my = (x0 + x1) / 2, (y0 + y1) / 2; up = s.dir in ('up', 'down'); own = S.REACH[s.l - 1] + 6; side = 1 if s.dir == 'up' else -1; O = []
        P = (mx + side * lerp(30, own * .55, home), my - 5) if up else (mx, my - lerp(s.tall * (.68 + .32 * min(1, abs(o))), own * .55, home))
        for x, y in (s.e0, s.e1): a = (mx + (x - mx) * o, my + (y - my) * o - (2 if up else 0)); d = math.hypot(a[0] - P[0], a[1] - P[1]); O.append((a, math.degrees(math.atan2(a[1] - P[1], a[0] - P[0])), lerp(max(s.tall * 1.25, d * 1.28), own, home)))
        return O
    def halves(s, sc, O, old=None):
        l = s.l; up = s.dir in ('up', 'down'); rings = []
        for j, (a, ang, long) in enumerate(O):
            r = math.radians(ang); ox, oy = a[0] - math.cos(r) * long, a[1] - math.sin(r) * long; rings.append((ox + math.cos(r) * 4, oy + math.sin(r) * 4)); left = (a[1] < O[1 - j][0][1]) != (s.dir == 'down') if up else s.e0[0] < s.e1[0] if j == 0 else s.e1[0] < s.e0[0]; back = (a[1] < O[1 - j][0][1] if s.o > 0 else j == 0) if up else j == 0; z = -14 if back else 9 if not up else 1
            if old and old[j][0] != a:                   # what the edge leaves behind it: a torn fan of light from the crossing to where the point was
                q, m, tr = old[j][0], 18, {}; X, Y = a[0] - math.cos(r) * long * .7, a[1] - math.sin(r) * long * .7
                for i in range(m + 1):
                    w = i / m; bx, by = lerp(q[0], a[0], w), lerp(q[1], a[1], w)
                    for e in range(20, 61):
                        v = e / 60
                        if w < .3 + .7 * (1 - v) + .3 * (soft(e * .6, i * .4 + j * 7, s.t) - .5): continue
                        tr[round(lerp(X, bx, v)), round(lerp(Y, by, v) - 3 * math.sin(w * math.pi) * v)] = 'W' if w > .6 else 'y' if l != 2 else 's'
                lay(sc, ink(tr) if len(tr) > 40 else tr, a[1], z - .1, True)
            sc.put(Cell({(x + round(ox), y + round(oy) - round(a[1])): v for (x, y), v in giant(l, round(ang) % 360, round(long), -1 if left else 1).items()}), 0, a[1], shadow=False, z=z)
        return rings
    def close(s, sc):
        l, k = s.l, s.t; s.t += 1; o = s.o = s.way[min(k, len(s.way) - 1)]; O = s.shape(o)
        if k >= len(s.way): return s.rest(sc, k - len(s.way), o)
        if k < TIP_:                                     # they tip up on their points towards each other, longer with every frame
            u = ((k + 1) / TIP_) ** 1.2; T = []; own = S.REACH[l - 1] + 6
            for (a, ang, long), (a0, g0) in zip(O, s.was): T.append(((lerp(a0[0], a[0], u), lerp(a0[1], a[1], u)), g0 + ((ang - g0 + 180) % 360 - 180) * u, lerp(own, long, u)))
            r = s.halves(sc, T); s.cord(sc, r[0], r[1], 0); return
        r = s.halves(sc, O, s.shape(s.way[k - 1])); s.cord(sc, r[1], s.fist(), .8)
    def rest(s, sc, k, o):                               # crossed over the cut, back to their own size in three frames; the cord tightens, then whips the shut pair home to his hand
        l, h = s.l, s.h; n = s.hold; up = s.dir in ('up', 'down'); mx, my = (s.e0[0] + s.e1[0]) / 2, (s.e0[1] + s.e1[1]) / 2; side = 1 if s.dir == 'up' else -1; q = min(1, (k + 1) / 3); own = S.REACH[l - 1] + 6
        if k < n:
            w = math.sin(k * 1.9) * 2 * max(0, 1 - k / 7); far = math.dist(s.e0, s.e1) / 2; want = -(5, 6, 8)[l - 1] / far; r = s.halves(sc, s.shape(lerp(o, want, q) - w / far, q)); s.cord(sc, r[1], s.fist(), 1 - k / n); return
        t = min(1, (k - n + 1) / 6); u = t ** 1.6; b = h.hand(); x, y, v = lerp(mx + (side * 18 if up else 0), h.x + b[0], u), lerp(my, h.y, u), lerp(18 if not up else 5, -b[1], u) + math.sin(math.pi * t) * 14; g = math.degrees(math.atan2(my - h.y, mx - h.x)) if up else (180 if mx < h.x else 0)
        for j in (0, 1): sc.put(Cell(half(l, round(g + (8 - 16 * j)) % 360, 1 if j else -1)), x, y, lift=v, shadow=False, z=3 + j * .1)
        s.cord(sc, (x, y - v), (h.x + b[0], h.y + b[1]), 0, 2)
        if t >= 1: s.state = 'gone'; h.lone = False; h.held = True; h.c.burst('spark', h.x + b[0], h.y + 1, -b[1], 4, 1.5, 0, 200, life=8)
TIP_ = 3; OPEN2 = (.1, .55, .85, .92, .88, .8)          # frames they need to tip together; the horn's own spring: open again, wide, held a moment
LONG = (40, 60, 90); HANG = 149
def plant(h, foes, dist, n=5, hit=.15):                  # the stick pushed: one half goes into the ground, he is through all of them with the other
    k = dict(up=(0, -1), down=(0, 1), left=(-1, 0), right=(1, 0))[h.dir]; keys.stick(*k); h.solid = False
    yield from h.play(B('shears_shear', 0, 3, ang=-50, ang2=80, how='both', go=-1, at=(5, -11), h2=(4, -12)), B('shears_shear', 1, 1, ang=-30, ang2=90, how='line', at=(7, -9), h2=(3, -6)))
    h.line = Line(h); wake(h, True, wide=1.1); x0, y0 = h.x, h.y; done = []
    def touch():
        for _ in range(n + 2):
            for f in foes:
                if f not in done and not f.hidden and ((f.x - x0) * h.f > 0 if h.dir in ('left', 'right') else (f.y - y0) * (h.y - y0) > 0) and (abs(h.x - x0) >= abs(f.x - x0) if h.dir in ('left', 'right') else abs(h.y - y0) >= abs(f.y - y0)): done.append(f); f.way = None; push(h, f, hit, 0, 26); S.slashmark(h.c, f, 12, 7)
            yield
    h.c.go(touch())
    yield from h.play(B('shears_run', 1, n, ang=-14, how='both', go=dist, at=(8, -9), h2=(-3, -7))); h.c.thud(h.x, h.y, .3 + .15 * h.l); h.c.jolt = 2
    yield from h.play(B('shears_run', 2, 3, ang=60, go=4, at=(2, -10), h2=(-3, -6))); keys.stick(); yield from h.play(B('shears_run', 2, 3, ang=HANG, how='out', go=2, at=(-7, -9), h2=(4, -7))); h.solid = True
def lay_line(h, dx=0, dy=0, n=8):                       # the finger still down: he walks on, the cord runs out behind him, the line lies where he wants it
    h.calm = False; keys.stick((dx > 0) - (dx < 0), (dy > 0) - (dy < 0)); m = max(1, round(math.hypot(dx, dy) / 1.7)) if dx or dy else n
    for k in range(m):
        h.act, h.i = ('move', k * 4 // 12 % 6) if dx or dy else ('shears_run', 2); h.held = True; h.own = (-7, -9 + (k % 6 < 3) * (1 if dx or dy else 0)); h.own2 = None; h.ang = HANG + 2 * math.sin(k * .8); h.x += dx / m; h.y += dy / m; h.tremble = 0 if dx or dy else k % 5 == 0; yield
    h.tremble = 0; keys.stick()
def together(h, foes, kill=None):                       # the finger goes up: the two halves of the great pair shut over all between; level 3 they spring wide open again and shut once more
    keys.let('heavy'); L, l, c = h.line, h.l, h.c; L.e0, L.e1 = L.ends(); L.t = 0; L.k = 0; L.o = 1; L.tall = TALL[l - 1] * (1.35 if any(f.big and not f.hidden for f in foes) else 1); L.hold = getattr(h, 'brief', 0) or (9, 9, 9)[l - 1]; x, y, u = h.tip(); g = h.turned(h.ang)
    L.was = (((L.x, L.y), 90 + L.lean), ((x, y - u), g)); bite = [.85, .42, .05, -.2]; L.way = [1] * TIP_ + bite + ([*OPEN2, .38, -.03, -.24] if l == 3 else []); K1 = TIP_ + 2; K2 = len(L.way) - 2; mx, my = (L.e0[0] + L.e1[0]) / 2, (L.e0[1] + L.e1[1]) / 2; half_ = math.dist(L.e0, L.e1) / 2 or 1
    T = [f for f in foes if not f.hidden and math.hypot(f.x - mx, f.y - my) <= half_ + 8]; h.held = False; L.state = 'shut'; h.calm = False; h.act, h.i, h.own = 'shears_snap', 1, None; hit = set(); h.thrown = True; D = {f: math.hypot(f.x - mx, f.y - my) / half_ for f in T}
    for k in range(len(L.way) + 1):
        o = L.way[min(k, len(L.way) - 1)]
        for i, f in enumerate(T):
            w = 1 if k <= K1 + 1 else 2; d = D[f] if w == 1 else 0
            if (i, w) not in hit and not f.hidden and ((w == 1 and k >= TIP_ and o <= d + .12) or (w == 2 and k >= K2)):
                hit.add((i, w)); v = 1 if mx > f.x else -1
                if f.big: f.hit(v * 2, 0, 0, 30, scrap=False); S.slashmark(c, f, 60 * v, 14); shred(h, f, 1.4); getattr(f, 'last', False) and later(c, 3, lambda f=f, v=v: topple(c, f, .35 * -h.f, f.high * .95, -h.f))
                elif l == 3 and w == 1: f.hit(v * .4 * d, 0, 3.4, 30, scrap=False); S.slashmark(c, f, 40 * v, 11)
                else: f.hit(v * .5 * d, 0, 0, 20, scrap=False); later(c, 1, lambda f=f, i=i, v=v: (shred(h, f, .5 if l < 3 else .25), apart(c, f, cross(f) if l == 3 and i == 1 else one(f, i), 1.0 + .15 * l, (1.1 if f.x > mx else -1.1) * (.6 if L.dir in ('up', 'down') else 1), 1.4 + .2 * l, fan=.3)))
        if k == K1 or l == 3 and k == K2: c.jolt = 3; c.stop = 2 if T else 0; meet(h, mx, my + 10, 19 if T else 11, (1.2 + .15 * l) * (1 if T else .6) * (.6 if L.dir in ('up', 'down') else 1)); c.thud(mx, my, .3 + .25 * l)
        if k == TIP_: [furrow(c, (lerp(e[0], mx, .08), e[1] + 2), (mx + (e[0] - mx) * .1, my + 2), l) for e in (L.e0, L.e1)]
        if k == 1: h.i = 2; h.own = None
        yield
    for k in range(L.hold + 7):
        if k == 3: h.act, h.i = 'idle', 0
        if k == L.hold - 2: h.act, h.i = 'shears_run', 0; h.own = (-8, -8)
        yield
    h.calm = True; h.ang = 180 if h.dir in ('left', 'right') else h.ang; h.ang2 = 170
def b_rule(level):
    c, h = scene(level, 30); h.brief = 9; a = Mob(c, 57, 62, 'crab'); b = Mob(c, -14, 62, 'imp', 'right'); d = Mob(c, -40, 62, 'crab', 'right')
    def go():
        keys.say('FINGER DOWN: THEY OPEN'); yield from h.stand(6); yield from charge(h, 1, 7, 2); keys.say('PUSHED: ONE HALF STAYS, HE RUNS'); yield from plant(h, [a], 64); keys.say('OPEN AS WIDE AS HE RAN'); yield from lay_line(h, n=9); keys.say('FINGER UP: THEY SHUT'); comes(b, h, 38, 3); comes(d, h, 60, 3.4); yield from together(h, [a])
        h.dir = 'left'; keys.say('TWO OF THEM'); yield from h.stand(3); yield from charge(h, 1, 6, 1); b.way = d.way = None; yield from plant(h, [b, d], 76); keys.say('BOTH ARE BETWEEN'); yield from lay_line(h, n=4); keys.say('ONE SHUT FOR BOTH'); yield from together(h, [b, d])
        h.dir = 'right'; keys.say('NOBODY BETWEEN'); yield from h.stand(3); yield from charge(h, 1, 6, 1); yield from plant(h, [], 60); keys.say('THEY SHUT ON GRASS'); yield from together(h, []); yield from h.stand(99)
    return c.film(go(), n=210)
# ---- c: It Falls When I Shut Them
def mark(c, foe, l, ang, k0=0):                         # he is through it: it stands as it stood, the cut lies across it from edge to edge and the upper part has slipped a px along it
    if getattr(foe, 'cuts', None): foe.cuts.append((ang, c.t)); return
    foe.cuts = [(ang, c.t)]; q = foe.cell(); still = dict(q.px); foe.way = None; foe.vx = foe.vy = 0; foe.t0 = c.t; foe.flash = 2; seed = R.randrange(99)
    def cell():
        px = dict(still); k = c.t - foe.t0; hi = foe.high * 1.05
        for n, (a, t) in enumerate(foe.cuts):
            m = math.tan(math.radians(a)); slip = min(2, (c.t - t) // 4) + (foe.big and c.t - t > 8); f = 1 if a > 0 else -1; new = {}; dim = l == 3 and c.t - t >= 4
            for (x, y), v in px.items():
                up = y + hi < m * x; new[(x + f * slip, y + round(abs(m) * slip * .6)) if up else (x, y)] = v
            px = new; xs = [x for (x, y) in px if abs(y + hi - m * x) < 1.3]
            if not xs: continue
            lo, up_ = min(xs), max(xs); g = (c.t - t) * 2.2 % 34
            for x in range(lo - 2, up_ + 3):
                y = m * x - hi; z = abs((x - lo) / max(1, up_ - lo) - g / 12)
                for i in range(math.ceil(max(1, abs(m)))): px[x, round(y) + i] = 'W' if z < .3 else 'k' if dim else 'W' if c.t - t < 4 or lo <= x <= up_ else ('y', 's', 'W')[l - 1]
                if (lo <= x <= up_) and c.t - t >= 4 and not dim: px[x, round(y) + math.ceil(max(1, abs(m)))] = 'k'
        return Cell(px, q.glow)
    foe.cell = cell
    if hasattr(foe, 'shown'): foe.shown = cell
class Lane:
    """the way of one run: two thin cuts stay in the grass, one on either side of whom he passed; as the blades shut they spring together under him"""
    def __init__(s, h): s.h, s.x0, s.y0, s.x1, s.y1, s.open, s.shut, s.seed = h, h.x, h.y, h.x, h.y, True, None, R.randrange(99); s.run = True; fx(h.c, 400, s.draw)
    def draw(s, sc, k):
        c, l = s.h.c, s.h.l
        if s.run: s.x1, s.y1 = s.h.x, s.h.y
        z = 1 if s.shut is None else max(0, 1 - (c.t - s.shut) / 3); old = 0 if s.shut is None else max(0, (c.t - s.shut - 14) / 22)
        if old >= 1: return
        dx, dy = s.x1 - s.x0, s.y1 - s.y0; L = math.hypot(dx, dy) or 1; nx, ny = -dy / L, dx / L; W = (5, 6.5, 9)[l - 1] * z; px = {}
        for sd in (-1, 1):
            for i in range(round(L * 1.4)):
                e = i / 1.4; t = e / L; w = W * math.sin(math.pi * (.06 + .88 * t)) ** .5; n = soft(e * .5, sd * 5, s.seed)
                if n < .2 + old * .8 + (.12 if z else 0): continue
                o = (soft(e * .24, 3, s.seed) - .5) * 6; x, y = round(s.x0 + dx * t + nx * (w * sd + o)), round(s.y0 + dy * t + ny * (w * sd * .8 + o) + 2); px[x, y] = 'k' if n > .4 or not z else 'w'
                if n > .5: px[x, y + 1] = ('w', 's', 'w')[l - 1] if z else 'w'
                if n > .62 and l == 3: px[x, y - 1] = 'u'; px[x + 1, y - 2] = 'u'
                if s.shut is not None and c.t - s.shut < 5: px[x, y - 1] = 'W'
        sc.flat(Cell(px), 0, 0)
def ties(h, foes):                                      # level 2: a gold thread from the cut in each to the ring in his fist; it runs out as he goes and pulls taut
    def d(sc, k):
        if h.lanes_shut: return
        b = h.butt(); X, Y = h.x + b[0], h.y + b[1]
        for j, f in enumerate(foes):
            if f.hidden or not getattr(f, 'cuts', None): continue
            x0, y0 = f.x, f.y - f.high; L = math.hypot(X - x0, Y - y0); sag = max(0, 7 - 7 * h.taut) + math.sin(k * 1.3 + j) * .7; px = {}
            for i in range(round(L * 1.2) + 1): t = i / max(1, round(L * 1.2)); px[round(lerp(x0, X, t)), round(lerp(y0, Y, t) + sag * 4 * t * (1 - t))] = 'W' if (i - k * 3) % 29 < 2 else 's' if i % 8 else 'o'
            lay(sc, px, max(f.y, h.y) + 1, .3)
    fx(h.c, 400, d)
W_C = (46, 54, 62); CROSS = ((50, -26), (22, -58), (38, -46), (62, -14))      # level 3: no two crosses alike
def pass_(h, foes, dx, dy=0, n=5, first=False):         # one push of the stick, one run right through; who was passed keeps standing. the finger stays down, the blades stay open
    l, c = h.l, h.c; w = W_C[l - 1]
    if first: h.lanes, h.lanes_shut, h.passed, h.taut = [], False, [], 0; l == 2 and ties(h, h.passed)
    keys.stick((dx > 0) - (dx < 0), (dy > 0) - (dy < 0)); want = 'right' if dx > 0 else 'left' if dx < 0 else h.dir; h.solid = False
    if want != h.dir and h.dir in ('left', 'right') and dx: h.dir = want; yield from h.play(B('turn', 1, 2, ang=-w, ang2=w * .74, at=(6, -9), h2=(4, -5)))
    yield from h.play(B('shears_run', 0, 2, ang=-w * 1.1, ang2=w * .8, go=-2, at=(5, -9), h2=(3, -5))); wake(h); L = Lane(h); h.lanes.append(L); x0, y0 = h.x, h.y; Dn = math.hypot(dx, dy)
    def touch():
        for _ in range(n + 1):
            for f in foes:
                if not f.hidden and (f, L) not in h.passed and math.hypot(h.x - x0, h.y - y0) >= math.hypot(f.x - x0, f.y - y0) - 2 and all(f is not g for g in h.passed): h.passed.append(f); mark(c, f, l, 24 if f.big else CROSS[len(h.passed) % 4][0] if l == 3 else (24, 22, 18)[len(h.passed) % 3] * (-1 if dx > 0 else 1)); l == 3 and mark(c, f, l, CROSS[len(h.passed) % 4][1]); S.slashmark(c, f, 22 * (-1 if dx > 0 else 1), f.w + 3, 4); c.jolt = max(c.jolt, 2)
            yield
    c.go(touch()); s = 1 if h.dir in ('left', 'right') else -1 / .74 if h.dir == 'up' else 1 / .74
    yield from h.play(B('shears_run', 1, n, ang=-w * .5, ang2=w * .45, how='both', go=abs(dx) if h.dir in ('left', 'right') else dy * s, side=dy if h.dir in ('left', 'right') else 0, at=(8, -9), h2=(8, -5))); L.run = False; keys.stick(); c.dust(h.x, h.y, 5, -h.f)
    yield from h.play(B('shears_run', 2, 3, ang=-w, ang2=w * .74, how='out', go=3, at=(7, -11), h2=(6, -4))); h.solid = True
def wait(h, n):                                         # his back to them, both halves wide open, trembling; behind him nobody falls
    w = W_C[h.l - 1]
    for k in range(n): h.taut = min(1, h.taut + .12); h.tremble = k % 6 == 5; yield from h.play(B('shears_run', 2, 1, ang=-w - 6 * min(1, k / 6), ang2=w * .74 + 5 * min(1, k / 6), at=(7, -11), h2=(6, -4)))
    h.tremble = 0
def flare(c, foe, l, cuts):                             # the shut is seen on whoever carries a cut: each cut lights up along its own line and beyond it, in the one frame they all fall; it tears as it goes
    x, y, H = foe.x, foe.y, foe.high * 1.05; seed = R.randrange(99); half_ = foe.w * .5 + (8, 11, 17)[l - 1]; W = (2, 2, 1.5)[l - 1] + .6 * bool(foe.big)
    def d(sc, k):
        px = {}; g = (1, 1.15, 1.15, 1.1, 1, .9, .8)[k]
        for a in cuts:
            u, v = math.cos(math.radians(a)), math.sin(math.radians(a)); P = [(x + u * e * half_ * g / 10, y - H * .92 + v * e * half_ * g / 10) for e in range(-10, 11)]
            for i in range(20):
                for q in range(4): t = (i + q / 4) / 20; X, Y = lerp(P[0][0], P[-1][0], t), lerp(P[0][1], P[-1][1], t); w = W * (1, 1.1, .9, .7, .5, .35, .25)[k] * math.sin(math.pi * t) ** 1.2; [px.__setitem__((round(X - v * j / 2), round(Y + u * j / 2)), 'W' if l != 1 or j < 1 else 's') for j in range(-round(w * 2), round(w * 2) + 1) if k < 3 or soft(X * .8, Y * .8 + j, seed) > (k - 2) * .17]
        lay(sc, ink(px) if k < 4 else px, y, 6, True)
    fx(c, 7, d)
def snapshut(h, still=6):                               # the finger goes up: they click shut before him and everybody he passed comes apart in that very frame
    keys.let('heavy'); c, l = h.c, h.l; h.calm = False
    yield from h.play(B('shears_snap', 1, 1, ang=-16, ang2=12, how='line', at=(8, -11), h2=(8, -4))); click(h); h.lanes_shut = True; [setattr(L, 'shut', c.t) for L in h.lanes]; T = [f for f in h.passed if not f.hidden]; c.jolt = 3 if T else 0; c.stop = 2 if T else 0
    for i, f in enumerate(T):
        a = [q for q, _ in f.cuts]; l < 3 and shred(h, f, .6 if len(T) < 3 else .3); l == 2 and snippets(c, f.x, f.y + 1, f.high, 5, 0, 2); flare(c, f, l, a); topple(c, f, math.tan(math.radians(a[0])), f.high * 1.05, 1 if a[0] > 0 else -1) if f.big else apart(c, f, [(math.tan(math.radians(q)), f.high * 1.05) for q in a], (.9, 1.1, 1.1)[l - 1], .5 * (1 if f.x > h.x else -1), (1.3, 1.6, 1.9)[l - 1]); c.thud(f.x, f.y, .25 + .12 * l + .4 * f.big)
    yield from h.play(B('shears_snap', 1, 1, ang=X_(h) * .8, ang2=-X_(h) * .8, at=(8, -12), h2=(8, -3)), B('shears_snap', 2, still, ang=X_(h), ang2=-X_(h), at=(8, -12), h2=(8, -3)), B('shears_snap', 3, 6, ang=28, ang2=50, how='both', at=(7, -7), h2=(4, -6)))
def click(h):                                           # before him nothing but the two halves: a glint of three px where they cross, on the steel itself
    a = h.hand(); x, y = h.x + a[0], h.y + a[1]; u, v = h.scr(9, 0); fx(h.c, 3, lambda sc, k: lay(sc, {(round(x + u) + i, round(y + v + 3) + j): 'W' for i, j in ((0, 0), (1, -1), (-1, 1), (0, -1))[:4 - k]}, h.y, 2, True))
def c_rule(level):
    c, h = scene(level, 30); c.rest_ = 8; a = Mob(c, 66, 62, 'crab'); b = Mob(c, -14, 54, 'imp', 'right'); d = Mob(c, -30, 72, 'crab', 'right')
    def go():
        keys.say('FINGER DOWN: THEY OPEN'); yield from h.stand(9); yield from charge(h, 1, 7, 3); keys.say('PUSHED: HE IS RIGHT THROUGH IT'); yield from pass_(h, [a], 68, first=True); keys.say('IT STANDS. THE CUT IS IN IT'); yield from wait(h, 18); keys.say('FINGER UP: IT FALLS'); yield from snapshut(h); yield from h.stand(3)
        b.way = lambda: (62, 54); d.way = lambda: (72, 74); b.speed = d.speed = 3; keys.say('TWO OF THEM: PUSH TWICE'); yield from h.stand(8); yield from charge(h, 2, 6, 2); yield from pass_(h, [b], -62, -8, first=True); yield from wait(h, 3); yield from pass_(h, [d], 66, 20); keys.say('BOTH STILL STAND'); yield from wait(h, 9); keys.say('BOTH FALL AT ONCE'); yield from snapshut(h); yield from h.stand(5)
        keys.say('NOBODY PASSED'); h.dir = 'left'; yield from h.stand(3); yield from charge(h, 1, 6, 1); yield from pass_(h, [], -60, first=True); yield from wait(h, 4); keys.say('ONLY A CLICK'); yield from snapshut(h); yield from h.stand(99)
    return c.film(go(), n=210)
# ---- the heavies, one a level
def first(h, foe, n=2):                                 # the loved pairs, on who stands before him
    for i in range(n): keys.tap('light'); yield from pair(h, i, foe)
def a_heavy(level):
    c, h = scene(level, (136, 46, 24)[level - 1], dir='right' if level == 3 else 'left'); z = Mob(c, h.x + 40 * h.f, 62, 'crab', 'left' if level == 3 else 'right'); P = [Mob(c, 200 + 26 * i, y, k) for i, (y, k) in enumerate((((62, 'imp'),), ((66, 'imp'), (58, 'crab')), ((66, 'crab'), (56, 'imp'), (68, 'grazer')))[level - 1])]
    if level == 1: P[0].x, P[0].dir = -30, 'right'
    def go():
        keys.say('THE LIGHT PAIRS'); yield from h.stand(8); yield from first(h, z); S.dies(z, h.f)
        if level > 1: h.dir = 'right'
        for i, p in enumerate(P): comes(p, h, (56, 44, 46)[level - 1] + (0, 28, 22)[level - 1] * i, 3.8)
        yield from h.stand((14, 14, 12)[level - 1]); keys.say(('HELD: THEY OPEN', 'HELD: A STAGE WIDER, ROOM FOR TWO', 'HELD: WIDEST, ROOM FOR THREE')[level - 1]); yield from charge(h, level, 8, 6)
        for p in P: p.way = None
        keys.say(('PUSHED: IT COMES ALONG', 'BOTH HANG IN THE THREADS', 'ALL THREE COME ALONG')[level - 1]); yield from scoop(h, P, (46, 52, 44)[level - 1], level, (11, 12, 13)[level - 1], (8, 9, 10)[level - 1]); keys.say(('LET GO: SHUT', 'LET GO: ONE SHUT FOR BOTH', 'LET GO: ALL IN ONE, AND THE HORN SPRINGS')[level - 1]); yield from allshut(h); yield from h.stand(99)
    return c.film(go(), n=210)
def b_heavy(level):
    c, h = scene(level, (130, 34, 22)[level - 1], dir='left' if level == 1 else 'right'); z = Mob(c, h.x + (-40 if level == 1 else 40), 62, 'crab', 'right' if level == 1 else 'left'); P = [Mob(c, x, y, k, 'right' if x < 0 else 'left') for x, y, k in (((-14, 62, 'imp'),), ((-20, 62, 'imp'),), ((190, 62, 'imp'), (-12, 60, 'grazer')))[level - 1]]
    def go():
        keys.say('THE LIGHT PAIRS'); yield from h.stand(8); yield from first(h, z, (2, 1, 1)[level - 1])
        if level == 1: S.dies(z, -1); comes(P[0], h, 27, 5); yield from h.stand(13)
        if level == 2: P[0].way = lambda: (h.x - 26, 62); P[0].speed = 1.6
        if level == 3: P[0].way = lambda: (78, 62); P[0].speed = 4; P[1].way = lambda: (-4, 61)
        if level > 1: z.x = max(z.x, h.x + 32)
        keys.say(('HELD, AND PUSHED: ONE HALF STAYS', 'HELD, AND PUSHED: ONE HALF STAYS', 'HELD LONGEST: THE LONGEST LINE')[level - 1]); yield from charge(h, level, 8, 6); P[0].way = P[0].way if level == 2 else None; P[0].way = (lambda: (12, 62)) if level == 2 else None
        T = [z, *P] if level > 1 else P; yield from plant(h, T if level != 2 else [z], (68, 68, 82)[level - 1])
        if level == 1: yield from lay_line(h, n=9)
        else:
            keys.say(('', 'HE WALKS ON, THE REST COME AFTER HIM', 'THEY COME AFTER HIM, INTO THE LINE')[level - 1]); X = h.line.x
            if level == 2: P[0].way = lambda: (X + 19, 62); P[0].speed = 2.6; yield from lay_line(h, 14, 5); yield from lay_line(h, n=7)
            else: P[1].way = lambda: (X + 16, 61); P[1].speed = 3.6; yield from lay_line(h, 10, 8); yield from lay_line(h, n=12)
            for p in P: p.way = None
        keys.say(('LET GO: SHUT', 'LET GO: ALL BETWEEN ARE CUT', 'LET GO: SHUT, SPRING OPEN, SHUT')[level - 1]); yield from together(h, T); yield from h.stand(99)
    return c.film(go(), n=210)
def c_heavy(level):
    c, h = scene(level, (140, 36, 26)[level - 1], (62, 60, 56)[level - 1], dir='left' if level == 1 else 'right'); y = h.y; z = Mob(c, h.x + (-40 if level == 1 else 40), y, 'crab', 'right' if level == 1 else 'left'); P = [Mob(c, a, b, k, 'right' if a < 0 else 'left') for a, b, k in (((-30, 62, 'imp'),), ((-20, 78, 'imp'), (196, 58, 'grazer')), ((190, 50, 'imp'), (-16, 78, 'grazer'), (200, 86, 'crab')))[level - 1]]
    def go():
        keys.say('THE LIGHT PAIRS'); yield from h.stand(8); yield from first(h, z, (2, 1, 1)[level - 1])
        if level == 1: z.x = min(z.x, h.x - 34); P[0].way = lambda: (z.x - 25, 62); P[0].speed = 3.4
        if level == 2: P[0].way = lambda: (76, 80); P[1].way = lambda: (104, 58); P[0].speed = P[1].speed = 3
        if level == 3: P[0].way = lambda: (90, 52); P[1].way = lambda: (50, 74); P[2].way = lambda: (78, 84); [setattr(p, 'speed', 3.2) for p in P]
        keys.say(('HELD: THEY OPEN', 'HELD: TWO STAGES, TWO RUNS', 'HELD: THREE STAGES, THREE RUNS')[level - 1]); yield from charge(h, level, 8, 6 + 8 * (level == 1)); A = [z, *P]
        if level == 1: keys.say('PUSHED: THROUGH BOTH'); yield from pass_(h, A, -82, first=True); keys.say('BOTH STAND. THE CUT IS IN THEM'); yield from wait(h, 20)
        else:
            keys.say('RIGHT THROUGH'); yield from pass_(h, [z, P[1 if level == 2 else 0]], (88, 88)[level - 2], (0, -4)[level - 2], first=True); yield from wait(h, 4); keys.say('PUSHED BACK: THROUGH THE NEXT')
            if level == 2: yield from pass_(h, [P[0]], -86, 22); keys.say('NOBODY FALLS YET'); yield from wait(h, 13)
            else: yield from pass_(h, [P[1]], -90, 26); yield from wait(h, 4); keys.say('AND A THIRD'); yield from pass_(h, [P[2]], 86, 5); keys.say('FOUR STAND. NOBODY FALLS YET'); yield from wait(h, 13)
        keys.say(('LET GO: BOTH FALL', 'LET GO: ALL THREE FALL AT ONCE', 'LET GO: ALL FOUR FALL AT ONCE')[level - 1]); yield from snapshut(h, 9); yield from h.stand(99)
    return c.film(go(), n=210)
# ---- against a big one, its club in its fist all the time
def blow(c, m, x, n=9):                                 # the ogre: club up, then down on the spot x
    m.way = None; m.show = 'wind'
    for _ in range(n): yield
    m.show = 'hit'; c.thud(x, m.y + 2, 1); 
    for _ in range(7): yield
    m.show = None
def a_big(level):
    c, h = scene(level, 24, 80, 'lawn'); g = Mob(c, 86, 80, 'ogre'); a = Mob(c, 52, 82, 'crab')
    def go():
        keys.say('A SMALL ONE, AND ITS OGRE BEHIND IT'); yield from h.stand(8); g.show = 'wind'; yield from charge(h, 2, 7, 5); keys.say('THE SMALL ONE COMES ALONG'); X = g.x
        def bite():
            while h.x < X - 12: yield
            g.show = None; S.slashmark(c, g, 34, 15); g.hit(1, 0, 0, 30, scrap=False); shred(h, g, 1.5); c.jolt = 3; yield; yield; yield; S.slashmark(c, g, -34, 15); g.hit(.6, 0, 0, 44, scrap=False)
        c.go(bite()); yield from scoop(h, [a], 88, 2, 12, 7); keys.say('SHUT. THE OGRE IS TOO BIG TO CARRY'); yield from allshut(h); yield from h.stand(3)
        h.dir = 'left'; g.dir = 'right'; keys.say('IT LIFTS ITS CLUB AGAIN'); c.go(blow(c, g, h.x - 14, 15)); yield from h.stand(5); keys.stick(1); h.dir = 'right'; yield from h.go(6, run=True); keys.stick(); h.dir = 'left'; yield from h.stand(5); keys.say('OPEN'); yield from charge(h, 2, 7, 5); keys.say('THROUGH IT, SHUT INSIDE IT'); X = g.x; keys.stick(-1)
        l_ = h.l; h.solid = False; h.fast = 0; h.taking = False; h.got = []; h.between = 13; wake(h); yield from h.play(B('shears_run', 1, 4, ang=-54, ang2=40, how='both', go=h.x - X - 16, at=(8, -10), h2=(6, -4), back=False)); keys.stick()
        def fall(): yield; g.hit(-1, 0, 0, 20, scrap=False); shred(h, g, 1.6); yield; yield; topple(c, g, .35, g.high * .95, 1)
        c.go(fall()); keys.let('heavy'); h.between = 0; yield from h.play(B('shears_snap', 1, 1, ang=-12, ang2=10, how='line', go=10, at=(8, -11), h2=(8, -4))); flare(c, g, l_, [19]); meet(h, X, h.y, 20, 1.5); c.jolt = 4; c.stop = 2
        yield from h.play(B('shears_run', 1, 3, ang=20, ang2=-20, how='out', go=34, at=(8, -11), h2=(8, -4)), B('shears_run', 2, 9, ang=30, ang2=-26, how='out', go=6, at=(8, -10), h2=(8, -4))); h.solid = True; yield from h.stand(99)
    return c.film(go(), n=210)
def b_big(level):
    c, h = scene(level, 34, 80, 'heath'); g = Mob(c, 75, 80, 'ogre')
    def go():
        keys.say('THE OGRE LIFTS ITS CLUB'); yield from h.stand(8); c.go(blow(c, g, 58, 22)); yield from charge(h, 2, 7, 5); keys.say('ONE HALF STAYS, HE IS PAST IT'); yield from plant(h, [g], 94); keys.say('IT STANDS BETWEEN THEM'); yield from lay_line(h, n=9); keys.say('LET GO: SHUT ON IT'); g.stunned = 0; yield from together(h, [g]); yield from h.stand(2)
        keys.say('IT TURNS TO HIM'); g.dir = 'right'; h.dir = 'left'; g.stunned = 0; c.go(blow(c, g, g.x + 20, 18)); yield from h.stand(4); yield from charge(h, 2, 7, 4); keys.say('BACK, PAST IT AGAIN'); yield from plant(h, [g], 104); yield from lay_line(h, n=6); keys.say('LET GO: IT FALLS IN TWO'); g.last = True; yield from together(h, [g]); yield from h.stand(99)
    return c.film(go(), n=210)
def c_big(level):
    c, h = scene(level, 26, 78, 'sand'); g = Mob(c, 76, 78, 'ogre'); a = Mob(c, 200, 84, 'crab')
    def go():
        keys.say('THE OGRE LIFTS ITS CLUB'); yield from h.stand(10); g.show = 'wind'; a.way = lambda: (94, 91); a.speed = 2.2; yield from charge(h, 2, 8, 6); keys.say('RIGHT THROUGH IT'); yield from pass_(h, [g], 92, -4, first=True); keys.say('THE CLUB HANGS IN THE AIR'); yield from wait(h, 24); a.way = None
        keys.say('AND THE SMALL ONE'); yield from pass_(h, [a], -86, 16); keys.say('BOTH STAND. THE FINGER IS STILL DOWN'); yield from wait(h, 22); keys.say('LET GO: THE BIG ONE COMES APART TOO'); yield from snapshut(h, 12); yield from h.stand(99)
    return c.film(go(), n=210)
def a_updown(level):
    c = Land(); c.rest_ = 14; h = Held(c, 62, 90, level, 'up'); a = Mob(c, 58, 59, 'crab'); b = Mob(c, 68, 39, 'imp'); d = Mob(c, 112, 74, 'crab'); d.hidden = True
    def go():
        keys.say('LOOKING UP'); yield from h.stand(6); yield from charge_v(h); yield from scoop(h, [a, b], 24, 2, 9, 7); keys.say('ONE SHUT FOR BOTH'); yield from allshut(h); yield from h.stand(2); d.hidden = False; keys.stick(1, -1); yield from h.go(48, 36 - h.y, run=True); keys.stick(); keys.say('LOOKING DOWN'); yield from h.stand(4, 'down'); yield from charge_v(h); yield from scoop(h, [d], 34, 2, 9, 7); keys.say('SHUT BELOW HIM'); yield from allshut(h); yield from h.stand(99)
    return c.film(go(), n=176)
def charge_v(h):                                        # the same opening, looking up or down
    keys.press('heavy', 2); h.calm = False
    for i in (0, 1): yield from h.play(B('shears_run', 0, 6, ang=-(44, 66)[i], ang2=(44, 66)[i], how='out', at=(5, -9), h2=(3, -5))); keys.stage(i + 1); h.tremble = 1; yield from h.play(B('shears_run', 0, 3, at=(5, -9), h2=(3, -5))); h.tremble = 0
def b_updown(level):
    c = Land(); c.rest_ = 16; h = Held(c, 84, 88, level, 'up'); h.brief = 8; a = Mob(c, 86, 63, 'crab'); b = Mob(c, 84, 57, 'imp'); b.hidden = True
    def go():
        keys.say('LOOKING UP: ONE HALF STAYS BELOW'); yield from h.stand(4); yield from charge_v(h); yield from plant(h, [a], 66); yield from lay_line(h, n=4); keys.say('SHUT ALONG THE WAY HE RAN'); yield from together(h, [a]); b.hidden = False; keys.say('LOOKING DOWN: IT STAYS ABOVE'); yield from h.stand(3, 'down'); yield from charge_v(h); yield from plant(h, [b], 62); yield from lay_line(h, n=4); keys.say('SHUT'); yield from together(h, [b]); yield from h.stand(99)
    return c.film(go(), n=176)
def c_updown(level):
    c = Land(); c.rest_ = 14; h = Held(c, 86, 90, level, 'up'); a = Mob(c, 88, 62, 'crab'); b = Mob(c, 86, 62, 'imp'); b.hidden = True
    def go():
        keys.say('LOOKING UP: RIGHT THROUGH'); yield from h.stand(4); yield from charge_v(h); yield from pass_(h, [a], 0, -52, first=True); keys.say('IT STANDS BELOW HIM'); yield from wait(h, 10); keys.say('LET GO: IT FALLS'); yield from snapshut(h); yield from h.stand(4); b.hidden = False; keys.say('LOOKING DOWN'); yield from h.stand(3, 'down'); yield from charge_v(h); yield from pass_(h, [b], 0, 48, first=True); keys.say('IT STANDS ABOVE HIM'); yield from wait(h, 9); keys.say('LET GO: IT FALLS'); yield from snapshut(h); yield from h.stand(99)
    return c.film(go(), n=176)
NAMES = [f'{s}_{k}' for s in 'abc' for k in ('rule', 'heavy', 'big', 'updown')]
SCENES = {k: globals()[k] for k in NAMES}; LEVELS = {k: (2,) for k in NAMES if 'heavy' not in k}
