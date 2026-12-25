# crowring.py: the crows as a passive (the user 2026-12-25: "not as a weapon", never on him, always round him at a distance, 1 3 5, rare dives): each flies its own wide ring round
# him, one that is free dives at a foe that is not at him yet, takes a piece of it and carries it; what has something in its beak does not dive until it lets it fall
import functools
from scene import *
import crows as OLDC
from crows import art, BIRD
from himself import Mob, start, lurch, knock, until, on_him, claw
SIDE = dict(BIRD, stoop=art('''kkk.........
kbnkkk......
.knbbnkk....
.kknbbbnk...
..kknnbbnkk.
...kknnnnnnk
....kkknnWnk
......kknnkk
........kkyk
..........kb''', 6, 6))
AWAY = dict(up=art('''k...............k
nk.............kn
knk....kkk....knk
knnk..kbnnk..knnk
.knnkkknnnkkknnk.
.kkbnnnnbnnnnbkk.
...kknnnnnnnkk...
.....kknnnkk.....
......knnnk......
......kk.kk......''', 8, 6), mid=art('''.......kkk.......
kkk...kbnnk...kkk
knnkkkknnnkkkknnk
.knbbnnnnnnnbbnk.
..kknnnnbnnnnkk..
....kkknnnkkk....
......knnnk......
......kk.kk......''', 8, 4), down=art('''.......kkk.......
....kkkbnnkkk....
..kkbnnnnnnnbkk..
.knbnnnnbnnnnbnk.
knnkkkknnnkkkknnk
knk...knnnk...knk
kk....kk.kk....kk
k...............k''', 8, 4))
FACE = {-3: {}, 0: {-1: 'W', 1: 'W'}, 1: {0: 'y'}, 2: {0: 'b'}}
def toward(g): top = min(y for x, y in g if abs(x) < 2); return {**g, **{(x, top + 1 + y): c for y, r in FACE.items() if y >= 0 for x, c in r.items()}}
COME = {n: toward(g) for n, g in AWAY.items()}
def bigger(g):                                       # the one that leads: a px more wing and body between the outlines, never a blown up copy
    grow = lambda v: v + (v > 2) + (v > 6) - (v < -2) - (v < -6); px = {}
    for (x, y), c in g.items(): px[grow(x), y + (y > 1) - (y < -1)] = c
    X = [x for x, _ in px]; Y = [y for _, y in px]
    for x in range(min(X), max(X) + 1):
        for y in range(min(Y), max(Y) + 1):
            if (x, y) not in px:
                a, b = (px.get((x - 1, y)), px.get((x + 1, y))), (px.get((x, y - 1)), px.get((x, y + 1)))
                q = a if all(a) else b if all(b) else None
                if q: px[x, y] = q[0] if q[0] == q[1] else 'n' if 'k' not in q else 'k'
    box = [(x, y) for x in range(min(X), max(X) + 1) for y in range(min(Y), max(Y) + 1) if (x, y) not in px]      # what the growing tore open is closed, one px holes only
    for x, y in box:
        if sum((x + a, y + b) in px for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))) > 3: px[x, y] = 'n'
    return px
def bones(g, view):                                  # level 3: the head is bare bone, a dark socket, the wings are torn through
    out = dict(g); eye = [q for q, c in g.items() if c == 'W']
    if view == 'side' and eye:
        ex, ey = eye[0]
        for (x, y), c in g.items():
            if c in 'nb' and -3 <= x - ex <= 1 and abs(y - ey) <= 2: out[x, y] = 'W' if y <= ey + 1 and x > ex - 3 else 's'
            if c in 'yb' and x > ex + 1: out[x, y] = 'W' if c == 'y' else 's'
        out[ex, ey] = 'k'
    elif view == 'come':
        top = min(y for x, y in g if abs(x) < 2)
        for (x, y), c in g.items():
            if abs(x) < 2 and top < y <= top + 3 and c != 'k': out[x, y] = 'k' if y == top + 2 and x else 'W'
    else:
        top = min(y for x, y in g if abs(x) < 2); out.update({(x, y): 'W' if y == top + 1 else 's' for (x, y), c in g.items() if abs(x) < 2 and top < y <= top + 2 and c != 'k'})
    return {(x, y): c for (x, y), c in out.items() if not (abs(x) > 4 and y < 5 and c in 'nb' and noise2(x, y, 7) < .2)}
SHEEN = {1: {'b': 'n'}, 2: dict(b='p', W='s'), 3: dict(b='n')}
TONE = {1: 'nnk', 2: 'pnk', 3: 'nkk'}
@functools.lru_cache(maxsize=None)
def bird(view, pose, level, lead=False, left=False):
    T = dict(side=SIDE, away=AWAY, come=COME)[view]; g = T[pose if pose in T else {'low': 'down', 'land': 'up'}.get(pose, 'mid')]
    g = bigger(g) if lead else g; g = bones(g, view) if level == 3 else g; c = Cell({q: SHEEN[level].get(v, v) for q, v in g.items()}, True); return c.flip() if left else c
SMEAR = {1: 'bnk', 2: 'pnk', 3: 'Wnk'}
BITS = [art(q, 2, 0) for q in ('.kkk. kosok koouk .kuk. ..k..', 'kkkkk kysbk kkbbk ..kuk ..kuk ...k.', '.kk.. ksok. koruk .kuwk ..kk.')]      # what it carries: a plate, a bent bit with its wire, a shard of shell
RING = [(48, 36, 12), (60, 37, 14), (53, 36, 11), (66, 37, 16), (56, 37, 13)]; PACE = .045      # half width, half depth, height; rad a frame
COUNT = {1: 1, 2: 3, 3: 5}; PECKS = {1: 1, 2: 2, 3: 3}; REST = {1: 90, 2: 62, 3: 84}; CARRY = 92; NEAR, FAR, CLEAR = 30, 86, 34
WING = ('up', 'up', 'mid', 'down', 'low', 'down', 'mid')
def ringpose(k): return WING[int(k) % 7]
def turn_(a, b): return (b - a + math.pi) % math.tau - math.pi
class Crow:
    """state ring: its place is asked of the clock alone, so a clip loops; tell, stoop, peck, back leave it and come home to it"""
    def __init__(s, ring, i): s.r, s.i, s.c = ring, i, ring.c; s.rx, s.ry, s.h = RING[i]; s.a0 = .4 + ring.turn + i * math.tau / COUNT[ring.level]; s.laps = max(1, round(PACE * ring.n / math.tau)); s.state = 'ring'; s.k = 0; s.load = None; s.kept = 0; s.lead = i == 0 and ring.level > 1; s.way = 1; s.view, s.pose = 'side', 'mid'; s.trail = []; s.x, s.y, s.up = s.place(); s.tracks = {'way': (None, [])}; s.c.each.append(smear(s, 'way', 4, 1.8 + ring.level * .5, SMEAR[ring.level], z=.3, seed=i))
    def angle(s, t): w = math.tau * t / s.r.n; return s.a0 + s.laps * w + .26 * math.sin((s.laps + 1 + s.i % 3) * w + s.i * 2.1)      # each gains and falls back, none ever passes another
    def place(s, t=None):
        t = s.c.t if t is None else t; a = s.angle(t); q = math.sin(a); wob = 2 * math.sin(a * 2 + s.i)
        return s.r.x + (s.rx + wob) * math.cos(a), s.r.y + 5 + (s.ry + wob * .5) * q, s.h - 3 * q + 1.6 * math.sin(a * 3 + s.i * 2)
    def polar(s, x, y): m = s.r; return math.hypot((x - m.x) / 1.4, y - m.y), math.atan2(y - m.y, (x - m.x) / 1.4)
    def between(s, A, B, k):                         # round him, never across him
        (r, a), (q, b) = s.polar(*A[:2]), s.polar(*B[:2]); e = r + (q - r) * k; w = a + turn_(a, b) * k; return s.r.x + math.cos(w) * e * 1.4, s.r.y + math.sin(w) * e, lerp(A[2], B[2], k)
    def clear(s):                                    # whatever he does, no feather over him: pushed out from his middle, on the view and not on the ground
        m = s.c.me; dx, dy = (s.x - m.x) / 1.15, s.y - s.up - (m.y - m.lift - 10); d = math.hypot(dx, dy) or 1
        if d < CLEAR: s.x += dx * (CLEAR / d - 1) * 1.15; s.y += dy * (CLEAR / d - 1)
    def left_(s): return s.f.hidden or s.f.turn or math.hypot(s.f.x - s.c.me.x, (s.f.y - s.c.me.y) * 1.4) < NEAR - 7      # it is his now
    def look(s, x, y, beat):
        dx, dy = x - s.x, y - s.y; s.view = 'side' if abs(dx) > .6 * abs(dy) else 'away' if dy < 0 else 'come'; s.way = (1 if dx > 0 else -1) if abs(dx) > .2 else s.way; s.pose = ringpose(beat)
    def step(s):
        s.k += 1; t = s.c.t; q = s.place(); s.trail = [e for e in s.trail if t - e[2] <= 6]
        if s.load is not None and s.state == 'ring' and t - s.kept > CARRY: s.drop()
        if s.state == 'ring':
            lifts = math.cos(s.angle(t)) * s.laps < .15; N = s.r.n; rest = N / max(1, round(N / 40)); glide = not lifts and (t + s.i * 11) % rest > 9; s.x, s.y, _ = s.place(t - 1); s.look(*q[:2], t * round(.62 * N / 7) * 7 / N + s.i * 3); s.pose = 'mid' if glide else s.pose; s.x, s.y, s.up = q
        elif s.state == 'tell':                      # it stands on its wings and looks down
            e = min(1, s.k / 6); s.x += (s.at[0] - s.x) * .2; s.y += (s.at[1] - s.y) * .2; s.up = s.at[2] + 8 * EASE['out'](e); s.view = 'side'; s.pose = 'land' if s.k < 7 else 'up'; s.way = 1 if s.f.x > s.x else -1
            if s.left_(): s.home()
            elif s.k >= 9: s.go_('stoop'); s.a = (s.x, s.y, s.up); s.n = max(5, min(8, round(math.dist(s.a[:2], (s.f.x, s.f.y)) / 7)))
        elif s.state == 'stoop':
            if s.left_(): s.home(); return
            k = s.k / s.n; b = s.perch(); s.x, s.y, s.up = s.between(s.a, b, EASE['both'](k) * .4 + k * .6); s.view, s.pose = 'side', 'stoop'; s.trail.append((s.x, s.y - s.up - 1, t))
            if k >= 1: s.go_('peck'); s.x, s.y, s.up = b; s.peck()
        elif s.state == 'peck':                      # held up by its wings, the head goes down, once, twice, three times
            if s.left_(): s.home(); return
            s.x, s.y, s.up = s.perch(); s.view = 'side'; j = s.k % 7; s.pose = 'bow' if j < 3 else 'land'; s.up += (0 if j < 3 else 2)
            if j == 0 and s.k // 7 < PECKS[s.r.level]: s.peck()
            if s.k >= 7 * PECKS[s.r.level] - 2: s.load = s.r.took % 3; s.r.took += 1; s.kept = t; quill(s, 3); s.home()
        else:
            k = s.k / s.n; e = EASE['both'](k); x, y, up = s.between(s.a, s.place(s.t0 + s.n), e); s.look(x, y, s.k * .95); s.x, s.y, s.up = x, y, up + 15 * math.sin(math.pi * k ** .55)
            if s.k >= s.n: s.go_('ring')
        if s.state in ('ring', 'back', 'tell'): s.clear()
    def perch(s): w = -1 if s.a[0] < s.f.x else 1; s.way = -w; return s.f.x + w * (5 if s.f.big else 3), s.f.y + .8, s.f.lift + (27 if s.f.big else 14) * s.f.sq
    def go_(s, state): s.state, s.k = state, 0
    def home(s): s.go_('back'); s.a = (s.x, s.y, s.up); s.t0 = s.c.t; s.n = 30; s.f = None
    def dive(s, f): s.go_('tell'); s.f = f; s.at = (s.x, s.y, s.up); s.a = s.at
    def peck(s):
        f = s.f; c = s.c; w = s.way; f.pecks = getattr(f, 'pecks', 0) + 1; f.flash = 1; f.vx = (.5 if not f.big else 0) * w; f.stunned = max(f.stunned, 5) if not f.big else f.stunned; f.sq = .88 if not f.big else .95; c.go(s.r.spring(f)); c.stop = max(c.stop, 1)
        top = f.lift + (24 if f.big else 12); c.burst('spark', f.x + 2 * w, f.y + 1, top, 4, 1.9, 0 if w > 0 else 180, 120, lift=1.5, life=11, streak=3); c.burst('steel', f.x + 2 * w, f.y + 1, top, 1, 1.4, 0 if w > 0 else 180, 100, lift=2, shape='shard', rest=12, streak=0, life=20)
        if s.r.level == 3 and f.pecks >= 6 and not f.big: s.load = s.r.took % 3; s.r.took += 1; s.kept = c.t; f.wreck(1.5, 9, w)
    def drop(s): n = s.load; s.load = None; s.r.falls.append([n, s.x + 5 * s.way, s.y, max(1, s.up - 2), 0, 0])
    def draw(s, sc):
        low = s.up < 11; sc.flat(Cell({(a, b): 'g' for a in range(-5, 6) for b in (0, 1) if abs(a) + b < (6 if low else 5)}), s.x, s.y); s.tracks['way'][1][:] = [(x, y - s.y, s.y, t) for x, y, t in s.trail]
        q = bird(s.view, s.pose, s.r.level, s.lead, s.way < 0); up = s.up + ((0, 1, 0, -1, -2, -1, 0)[WING.index(s.pose)] if s.state in ('ring', 'back') and s.pose in WING else 0); z = .6 if s.state in ('stoop', 'peck') else 0
        if s.load is not None and s.view != 'away':
            tip = max((x * s.way, y) for (x, y), v in q.px.items() if v in 'ybWs') if s.view == 'side' else (0, min(y for x, y in q.px if abs(x) < 2) + 3); g = dict(BITS[s.load]); shine = (s.c.t + s.i * 5) % 22 < 3
            sc.put(Cell({(a + tip[0] * s.way, b + tip[1]): 'W' if shine and v in 'soy' else v for (a, b), v in g.items()}, True), s.x, s.y, lift=up, shadow=False, z=z + .1)
        sc.put(q, s.x, s.y, lift=up, shadow=False, z=z)
def quill(s, n=1): s.c.burst(TONE[s.r.level], s.x, s.y + 1, s.up + 2, n, 1.2, lift=.9, g=.05, life=26, shape='quill', sway=.4, rest=8, drag=.94, streak=0)
class Ring:
    """the passive itself, for any scene: Ring(c, level, n) with n the frames after which the clip begins again. it follows him a little late and never lets a bird nearer than it is meant to"""
    def __init__(s, c, level, n, on=True, turn=0): s.c, s.level, s.n = c, level, n; s.hidden = s.solid = False; s.x, s.y = c.me.x, c.me.y; s.took = 0; s.falls = []; s.last = -99; s.on, s.turn = on, turn; s.birds = [Crow(s, i) for i in range(COUNT[level])]; c.acts.append(s)
    def spring(s, f):
        yield
        for _ in range(4): f.sq += (1 - f.sq) * .5; yield
        f.sq = 1
    def tick(s):
        me = s.c.me; s.x += (me.x - s.x) * .16; s.y += (me.y - s.y) * .16
        for a in ('x', 'y'): d = getattr(me, a) - getattr(s, a); abs(d) > 5 and setattr(s, a, getattr(me, a) - math.copysign(5, d))
        s.pick(); [b.step() for b in s.birds]
        for q in s.falls:
            if q[3] > 0: q[4] += .3; q[3] -= q[4]; q[1] += .3; q[3] <= 0 and s.c.burst('turf', q[1], q[2], 0, 2, .8, lift=.7, shape='leaf', life=9, glow=False)
            else: q[5] += 1
        s.falls = [q for q in s.falls if q[5] < 22]
    def pick(s):                                     # one that has nothing in its beak, on the side the foe is on, for a foe nobody sits on and who is not at him yet
        out = [b for b in s.birds if b.state in ('tell', 'stoop', 'peck')]
        pair = s.level == 3 and len(out) == 1 and 5 < s.c.t - s.last < 22      # at level 3 a second one goes with the first, at another foe
        if not s.on or not pair and (out or s.c.t - s.last < REST[s.level]): return
        best = None
        for f in s.c.foes:
            d = math.hypot(f.x - s.c.me.x, (f.y - s.c.me.y) * 1.4)
            if f.hidden or f.turn or f.lift > 1 or getattr(f, 'busy', False) or not NEAR + 4 <= d <= FAR or not 12 < f.x < 164 or any(b.f is f for b in out): continue
            for b in s.birds:
                if b.state != 'ring' or b.load is not None: continue
                w = abs(turn_(b.polar(b.x, b.y)[1], b.polar(f.x, f.y)[1]))
                if w < 1.0 and (best is None or w < best[0]): best = (w, b, f)
        if best: best[1].dive(best[2]); s.last = s.last if pair else s.c.t
    def draw(s, sc):
        for n, x, y, up, _, k in s.falls:
            g = BITS[n]; m = min(b for _, b in g) + 4; sc.put(Cell({(a, b - m): v for (a, b), v in g.items() if k < 10 or noise2(a, b, n) > (k - 10) / 12}, True), x, y, lift=max(0, up), shadow=False, z=-1)
        for b in s.birds: b.draw(sc)
def film(c, n, g):
    def whole():
        yield from g
        if abs(c.me.x - c.x0) > 1: yield from c.me.go(c.x0 - c.me.x, speed=1.8, turn=True); c.me.dir = 'right'
        keys.say(); left = n - c.t; print('spare', left) if left < 6 or left > 40 else None; yield from c.me.stand(max(0, left)); c.over = len(c.sc.frames) + 1
    c.over = None; c.run(whole(), n=n + 60); c.sc._close(); return c.sc.frames[:c.over or n + 60]
def begin(level, x, y, n, **k): c, me = start(level, x, y); c.x0 = x; return c, me, Ring(c, level, n, **k)
def arms(level):
    c, me, r = begin(level, 84, 61, 126)
    def go(): yield from me.stand(26); yield from me.go(20); yield from me.stand(6); yield from me.go(-20); me.dir = 'down'; yield from me.stand(14); me.dir = 'right'
    return film(c, 126, go())
def hits(me, foes, kill=True):                       # what the lurch meets
    done = set()
    def on():
        for f in foes:
            if f not in done and not f.hidden and -4 < (f.x - me.x) * me.f < 15 + (6 if f.big else 0):
                done.add(f); knock(me.c, f.x - 6 * me.f, f.y, 9, me.level, me.f, 1.25); me.c.stop = max(me.c.stop, 2); f.j = None; f.busy = f.held_ = False; f.wreck(1.8, 11, me.f) if kill else f.hit(3.4 * me.f, stun=30)
    return on
def comes(c, x, y, to, speed=1.0, big=False, dir=None): f = Mob(c, x, y, big, dir=dir or ('left' if x > c.me.x else 'right')); f.way = to if callable(to) else lambda: to; f.speed = speed; return f
def dive(level):
    L = level; N = {1: 340, 2: 340, 3: 240}[L]; c, me, r = begin(L, 84, 61, N, turn={1: -3.1, 2: 0, 3: 0}[L]); x0 = me.x; birds = r.birds
    def fell(me_, *F): return hits(me_, F)
    def one():
        b = birds[0]; keys.say('one crow, always round him, never on him'); yield from me.stand(26); A = comes(c, 186, 59, (x0 + 52, 59), 1.6); yield from until(lambda: b.state == 'tell', 90); keys.say('it dives at who is not at him yet')
        yield from until(lambda: b.load is not None, 40); keys.say('it keeps what it took. so it does not dive'); A.way = lambda: (x0 + 27, 60); A.speed = 1; yield from until(lambda: A.x < x0 + 30, 50); c.go(A.strike(on_him(me, 26), 14)); yield from me.stand(17); keys.stick(1); yield from lurch(me, 34, hits(me, [A])); keys.stick(-1)
        yield from me.go(x0 - me.x, speed=1.4); keys.stick(); me.dir = 'right'; B = comes(c, 186, 63, (x0 + 52, 62), 1.6); yield from until(lambda: b.load is None, 60); keys.say('it lets it fall: now it can dive again'); yield from until(lambda: b.state == 'back', 110); B.way = lambda: (me.x + 26, 61); yield from until(lambda: B.x < me.x + 34, 40); keys.stick(1); yield from lurch(me, 30, hits(me, [B])); keys.stick(-1); yield from me.go(x0 - me.x, speed=1.4); keys.stick(); me.dir = 'right'; keys.say()
    def two():
        keys.say('three, each on a round of its own'); yield from me.stand(16); A = comes(c, 186, 57, (x0 + 46, 57), 1.8); B = comes(c, -12, 65, (x0 - 52, 65), 1.4); yield from me.stand(18); keys.say('one dives at a time, and pecks twice'); D = comes(c, 196, 71, (x0 + 66, 69), 1.5)
        yield from until(lambda: r.took >= 2, 110); keys.say('who comes gets a piece torn off on the way'); A.way = lambda: (me.x + 25, 60); yield from until(lambda: A.x < me.x + 30, 40); c.go(A.strike(on_him(me, 26), 13)); yield from me.stand(16); keys.stick(1); yield from lurch(me, 36, fell(me, A, D)); keys.stick(); yield from until(lambda: r.took >= 3, 30)
        if not D.hidden: D.way = lambda: (me.x + 18, 61); D.speed = 1.6; yield from until(lambda: D.x < me.x + 24, 30); yield from lurch(me, 14, fell(me, D))
        keys.say('who gets through to him is his'); B.way = lambda: (me.x - 26, 61); B.speed = 1.8; me.dir = 'left'; yield from until(lambda: B.x > me.x - 32, 60); keys.stick(-1); yield from lurch(me, x0 - me.x, fell(me, B)); keys.stick(); me.dir = 'right'
    def three():
        keys.say('five, of feathers and bone'); yield from me.stand(12); A = comes(c, 186, 55, (x0 + 50, 55), 2); B = comes(c, -12, 57, (x0 - 54, 57), 2); D = comes(c, 190, 78, (x0 + 62, 77), 1.6); yield from me.stand(20); keys.say('two at once, never two on the same one')
        yield from until(lambda: r.took >= 4, 120); keys.say('whoever they get to twice falls apart'); yield from until(lambda: sum(f.hidden for f in (A, B, D)) > 0, 80); L_ = [f for f in (A, B, D) if not f.hidden]
        for f in L_: f.way = lambda f=f: (me.x + (26 if f.x > me.x else -26), 61); f.speed = 1.5
        R = [f for f in L_ if f.x > me.x]
        if R: yield from until(lambda: any(f.x < me.x + 34 and not f.hidden for f in R), 50); keys.stick(1); yield from lurch(me, 34, fell(me, *R)); keys.stick()
        Q = [f for f in L_ if not f.hidden and f.x < me.x]
        if Q: me.dir = 'left'; yield from until(lambda: Q[0].x > me.x - 36, 50); keys.stick(-1); yield from lurch(me, x0 - me.x if me.x > x0 + 4 else -20, fell(me, *Q)); keys.stick()
        me.dir = 'right'
    return film(c, N, {1: one, 2: two, 3: three}[L]())
def big(level):
    N = 220; c, me, r = begin(level, 70, 61, N); x0 = me.x
    def go():
        keys.say('a big one: it feels each peck'); B = comes(c, 196, 61, (x0 + 56, 61), 1.2, True); yield from me.stand(30); yield from until(lambda: r.took >= 1, 120); keys.say('and comes on all the same'); B.way = lambda: (me.x + 34, 61); B.speed = .5
        yield from until(lambda: r.took >= 2, 70); yield from until(lambda: B.x < me.x + 44, 60); keys.say('the rest is his'); c.go(B.strike(on_him(me, 34), 14)); yield from me.stand(18); keys.stick(1); yield from lurch(me, 30, hits(me, [B])); keys.stick(); yield from me.stand(8)
    return film(c, N, go())
SCENES = dict(arms=arms, dive=dive, big=big); LEVELS = {'big': (2,)}
