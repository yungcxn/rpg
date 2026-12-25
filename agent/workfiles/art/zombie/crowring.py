# crowring.py: the crows as a passive (the user 2026-12-25: "not as a weapon", never on him, 1 3 5, rare dives; then "not just in a circle but more distributed ... intelligent"): each flies
# curves of its own to wherever the others are not (flights()), one that is free dives at a foe that is not at him yet, takes a piece of it and carries it; a full beak does not dive
import functools
from scene import *
import himself
W, H, X0, Y0 = 280, 164, 140, 98                       # a wider view than the other chapters': they are further off
class Wide(Stage):                                    # the mobs' kit allows no clip this wide, so only its scene is another
    def __init__(s, seed=5): super().__init__(seed=seed); s.sc = type(s.sc)(W, H, False, 7)
himself.Stage = Wide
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
IN, OUT = (50, 40), (124, 64)                           # half width and depth of the ground they keep clear of, and of what they fly over
@functools.lru_cache(maxsize=None)
def flights(count, n, seed=0):
    """n frames of flight for each bird, about him at 0, 0, that end where they began: [(x, y, height, flaps)]. Every bird always has a place it flies to; near it, it picks the next: of 60 places the
    one furthest from all the others are and are going to, not past him, and never so that it goes round him: how far it has come about him is counted and swings back to nothing. It turns no faster than a bird can, flies faster on the straight,
    slower in the turn, keeps off the others and rises or sinks on the way. The same places come round with the clip, so the way closes by itself; what is left over is spread over it"""
    best = None
    for tr in range(60):
        r = random.Random(seed * 101 + tr); legs = max(3, round(n / (30 + 3 * count ** .5))); G = [[None] * legs for _ in range(count)]; order = sorted((((l + (i * .618) % 1 + r.uniform(-.12, .12)) * n / legs) % n, i, l) for i in range(count) for l in range(legs)); when = {(i, l): t for t, i, l in order}
        def spot():
            a = r.uniform(0, math.tau); q = math.sqrt(r.uniform(0, 1)); return tuple(math.cos(a) * lerp(IN[0], OUT[0], q) if k == 0 else math.sin(a) * lerp(IN[1], OUT[1], q) for k in (0, 1)) + (r.uniform(9, 24),)
        ang = lambda q: math.atan2(q[1] * 1.6, q[0])
        def past(a, b): return min(math.hypot(lerp(a[0], b[0], k / 8) / IN[0], lerp(a[1], b[1], k / 8) / IN[1]) for k in range(9))
        for _ in range(3):
            for t, i, l in order:
                net = 0
                for m in range(1, l): net += turn_(ang(G[i][m - 1]), ang(G[i][m])) if G[i][m] and G[i][m - 1] else 0
                prev = G[i][l - 1]; pp = G[i][l - 2]; others = [G[j][m] for j in range(count) if j != i for m in range(legs) if G[j][m] and (t - when[j, m]) % n < n / legs * 1.3]
                def cost(q):
                    e = sum(900 / (90 + (q[0] - o[0]) ** 2 + 2 * (q[1] - o[1]) ** 2) for o in others)
                    if prev: d = math.hypot(q[0] - prev[0], q[1] - prev[1]); e += abs(d - 80) / 45 + 9 * max(0, 1 - past(prev, q)) + (2 if q[0] * prev[0] > 0 and abs(q[0]) > 60 and abs(prev[0]) > 60 else 0)
                    if prev and l: e += 2.2 * max(0, abs(net + turn_(ang(prev), ang(q))) - (2.6 if count > 1 else 3.6) * (1 - l / legs)) + .5 * max(0, 1.25 - math.hypot(q[0] / IN[0], q[1] / IN[1]))
                    if prev and pp: u, v = (prev[0] - pp[0], prev[1] - pp[1]), (q[0] - prev[0], q[1] - prev[1]); e += .35 * (1 - (u[0] * v[0] + u[1] * v[1]) / (math.hypot(*u) * math.hypot(*v) + 1e-6))
                    return e
                G[i][l] = min((spot() for _ in range(60)), key=cost)
        B = [dict(p=list(G[i][-1]), a=r.uniform(0, math.tau), v=1.8) for i in range(count)]; log = [[] for _ in B]
        for t in range(n * 7):
            for i, b in enumerate(B):
                l = min(range(legs), key=lambda m: (when[i, m] - t) % n); g = G[i][l]; left = max(6, (when[i, l] - t) % n); x, y, h = b['p']; dx, dy = g[0] - x, g[1] - y; d = math.hypot(dx, dy); w = math.atan2(dy, dx) if d > 7 else b['a']
                fx_, fy = x + math.cos(b['a']) * 20, y + math.sin(b['a']) * 20; m = min(math.hypot(x / IN[0], y / IN[1]), math.hypot(fx_ / IN[0], fy / IN[1]))
                if m < 1.12:                              # he is in the way: along beside him, on the side it is on
                    tang = math.atan2(y, x); side = 1 if turn_(tang, w) > 0 else -1; w = w + turn_(w, tang + side * math.pi * .46) * min(1, (1.12 - m) * 5)
                for j, o in enumerate(B):
                    if j != i:
                        ex, ey = x - o['p'][0], (y - h) - (o['p'][1] - o['p'][2]); e = math.hypot(ex, ey)
                        if e < 30: w += turn_(w, math.atan2(ey, ex)) * (1 - e / 30) * .7; b['p'][2] += (.25 if h > o['p'][2] or h == o['p'][2] and i > j else -.25) * (6 < h < 28)
                da = max(-.12, min(.12, turn_(b['a'], w) * .22)); b['turn'] = b.get('turn', 0) * .7 + da * .3; b['a'] += b['turn']; want = max(1.3, min(3.1, d / left)) * (1 - 2.6 * abs(b['turn'])); b['v'] += (want - b['v']) * .1; vu = max(-.45, min(.4, (g[2] - h) / left * 1.5))
                b['p'][0] += math.cos(b['a']) * b['v']; b['p'][1] += math.sin(b['a']) * b['v'] * .82; b['p'][2] += vu
                if t >= n * 5: log[i].append((*b['p'], vu > .16 or want > b['v'] + .35 or abs(b['turn']) > .085))
        gap = max(math.dist(L[0][:3], L[n][:3]) for L in log); close = min(math.hypot(q[0] / IN[0], q[1] / IN[1]) for L in log for q in L); wind = max(abs(sum(turn_(ang(L[t]), ang(L[t + 1])) for t in range(n))) for L in log); e = gap + 90 * max(0, 1.02 - close) + 24 * wind / math.tau + 1.5 * len(set(range(12)) - {int((ang(q) / math.tau + .5) * 12) % 12 for L in log for q in L})
        if best is None or e < best[0]: best = (e, log)
        if e < 1.5: break
    out = []
    for L in best[1]:
        D = [(L[0][k] - L[n][k]) for k in range(3)]; Q = [tuple(L[t][k] + D[k] * t / n for k in range(3)) for t in range(n)]
        out.append([(*Q[t], sum(L[(t + e) % n][3] for e in range(-5, 6)) > 5) for t in range(n)])
    return out, best[0]
def turn_(a, b): return (b - a + math.pi) % math.tau - math.pi
COUNT = {1: 1, 2: 3, 3: 5}; PECKS = {1: 1, 2: 2, 3: 3}; REST = {1: 90, 2: 62, 3: 84}; CARRY = 92; NEAR, FAR, CLEAR = 30, 100, 38
WING = ('up', 'up', 'mid', 'down', 'low', 'down', 'mid')
def ringpose(k): return WING[int(k) % 7]
class Crow:
    """state ring: its place is asked of the clock alone, so a clip loops; tell, stoop, peck, back leave it and come home to it"""
    def __init__(s, ring, i): s.r, s.i, s.c = ring, i, ring.c; s.way_ = flights(COUNT[ring.level], ring.n, ring.seed)[0][i]; s.beat = i * 3; s.state = 'ring'; s.k = 0; s.load = None; s.kept = 0; s.lead = i == 0 and ring.level > 1; s.way = 1; s.view, s.pose = 'side', 'mid'; s.trail = []; s.x, s.y, s.up = s.place(); s.tracks = {'way': (None, [])}; s.c.each.append(smear(s, 'way', 4, 1.8 + ring.level * .5, SMEAR[ring.level], z=.3, seed=i))
    def place(s, t=None): x, y, h, _ = s.way_[(s.c.t if t is None else t) % s.r.n]; return s.r.x + x, s.r.y + 4 + y, h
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
            flaps = s.way_[t % s.r.n][3]; s.beat += .62 if flaps else 0; s.x, s.y, _ = s.place(t - 1); s.look(*q[:2], s.beat); s.pose = s.pose if flaps or s.pose not in ('mid',) else 'mid'; s.beat += .62 if not flaps and ringpose(s.beat) != 'mid' else 0; s.x, s.y, s.up = q
        elif s.state == 'tell':                      # it stands on its wings and looks down
            e = min(1, s.k / 6); s.x += (s.at[0] - s.x) * .2; s.y += (s.at[1] - s.y) * .2; s.up = s.at[2] + 8 * EASE['out'](e); s.view = 'side'; s.pose = 'land' if s.k < 7 else 'up'; s.way = 1 if s.f.x > s.x else -1
            if s.left_(): s.home()
            elif s.k >= 9: s.go_('stoop'); s.a = (s.x, s.y, s.up); s.n = max(5, min(12, round(math.dist(s.a[:2], (s.f.x, s.f.y)) / 8)))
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
    def home(s): s.go_('back'); s.a = (s.x, s.y, s.up); s.t0 = s.c.t; s.n = max(26, min(40, round(math.dist((s.x, s.y), s.place(s.c.t + 30)[:2]) / 2.8))); s.f = None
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
    def __init__(s, c, level, n, on=True, seed=0): s.c, s.level, s.n, s.seed = c, level, n, seed; s.hidden = s.solid = False; s.x, s.y = c.me.x, c.me.y; s.took = 0; s.falls = []; s.last = -99; s.on = on; s.birds = [Crow(s, i) for i in range(COUNT[level])]; c.acts.append(s)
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
            if f.hidden or f.turn or f.lift > 1 or getattr(f, 'busy', False) or not NEAR + 4 <= d <= FAR or not 12 < f.x < W - 12 or any(b.f is f for b in out): continue
            for b in s.birds:
                if b.state != 'ring' or b.load is not None: continue
                w = math.dist((b.x, b.y), (f.x, f.y)) / 60 + (9 if abs(turn_(b.polar(b.x, b.y)[1], b.polar(f.x, f.y)[1])) > 1.7 else 0)      # the nearest one, never one from beyond him
                if w < 2.3 and (best is None or w < best[0]): best = (w, b, f)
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
    c, me, r = begin(level, X0 - 8, Y0, 270)
    def go(): yield from me.stand(110); yield from me.go(26); yield from me.stand(12); yield from me.go(-26); me.dir = 'down'; yield from me.stand(40); me.dir = 'right'
    return film(c, 270, go())
def hits(me, foes, kill=True):                       # what the lurch meets
    done = set()
    def on():
        for f in foes:
            if f not in done and not f.hidden and -4 < (f.x - me.x) * me.f < 15 + (6 if f.big else 0):
                done.add(f); knock(me.c, f.x - 6 * me.f, f.y, 9, me.level, me.f, 1.25); me.c.stop = max(me.c.stop, 2); f.j = None; f.busy = f.held_ = False; f.wreck(1.8, 11, me.f) if kill else f.hit(3.4 * me.f, stun=30)
    return on
def comes(c, x, y, to, speed=1.0, big=False, dir=None): f = Mob(c, x, y, big, dir=dir or ('left' if x > c.me.x else 'right')); f.way = to if callable(to) else lambda: to; f.speed = speed; return f
SEED = {1: 6, 2: 0, 3: 0}
def dive(level):
    L = level; N = {1: 420, 2: 380, 3: 262}[L]; c, me, r = begin(L, X0 - 14, Y0, N, seed=SEED[L]); x0 = me.x; birds = r.birds
    def fell(me_, *F): return hits(me_, F)
    def one():
        b = birds[0]; keys.say('one crow, always about him, never on him'); yield from me.stand(26); A = comes(c, W + 8, Y0 - 2, (x0 + 52, Y0 - 2), 1.6); yield from until(lambda: b.state == 'tell', 90); keys.say('it dives at who is not at him yet')
        yield from until(lambda: b.load is not None, 40); keys.say('it keeps what it took. so it does not dive'); A.way = lambda: (x0 + 27, Y0 - 1); A.speed = 1; yield from until(lambda: A.x < x0 + 30, 50); c.go(A.strike(on_him(me, 26), 14)); yield from me.stand(17); keys.stick(1); yield from lurch(me, 34, hits(me, [A])); keys.stick(-1)
        yield from me.go(x0 - me.x, speed=1.4); keys.stick(); me.dir = 'right'; B = comes(c, W + 8, Y0 + 2, (x0 + 52, Y0 + 1), 1.6); yield from until(lambda: b.load is None, 60); keys.say('it lets it fall: now it can dive again'); yield from until(lambda: b.state == 'back', 110); B.way = lambda: (me.x + 26, Y0); yield from until(lambda: B.x < me.x + 34, 40); keys.stick(1); yield from lurch(me, 30, hits(me, [B])); keys.stick(-1); yield from me.go(x0 - me.x, speed=1.4); keys.stick(); me.dir = 'right'; keys.say()
    def two():
        keys.say('three, each on a way of its own'); yield from me.stand(16); A = comes(c, W + 8, Y0 - 4, (x0 + 46, Y0 - 4), 1.8); B = comes(c, -12, Y0 + 4, (x0 - 52, Y0 + 4), 1.4); yield from me.stand(18); keys.say('one dives at a time, and pecks twice'); D = comes(c, W + 18, Y0 + 10, (x0 + 66, Y0 + 8), 1.5)
        yield from until(lambda: r.took >= 2, 110); keys.say('who comes gets a piece torn off on the way'); A.way = lambda: (me.x + 25, Y0 - 1); yield from until(lambda: A.x < me.x + 30, 40); c.go(A.strike(on_him(me, 26), 13)); yield from me.stand(16); keys.stick(1); yield from lurch(me, 36, fell(me, A, D)); keys.stick(); yield from until(lambda: r.took >= 3, 30)
        if not D.hidden: D.way = lambda: (me.x + 18, Y0); D.speed = 1.6; yield from until(lambda: D.x < me.x + 24, 30); yield from lurch(me, 14, fell(me, D))
        keys.say('who gets through to him is his'); B.way = lambda: (me.x - 26, Y0); B.speed = 1.8; me.dir = 'left'; yield from until(lambda: B.x > me.x - 32, 60); keys.stick(-1); yield from lurch(me, x0 - me.x, fell(me, B)); keys.stick(); me.dir = 'right'
    def three():
        keys.say('five, of feathers and bone'); yield from me.stand(12); A = comes(c, W + 8, Y0 - 6, (x0 + 50, Y0 - 6), 2); B = comes(c, -12, Y0 - 4, (x0 - 54, Y0 - 4), 2); D = comes(c, W + 12, Y0 + 17, (x0 + 62, Y0 + 16), 1.6); yield from me.stand(20); keys.say('two at once, never two on the same one')
        yield from until(lambda: r.took >= 4, 120); keys.say('whoever they get to twice falls apart'); yield from until(lambda: sum(f.hidden for f in (A, B, D)) > 0, 80); L_ = [f for f in (A, B, D) if not f.hidden]
        for f in L_: f.way = lambda f=f: (me.x + (26 if f.x > me.x else -26), Y0); f.speed = 1.5
        R = [f for f in L_ if f.x > me.x]
        if R: yield from until(lambda: any(f.x < me.x + 34 and not f.hidden for f in R), 50); keys.stick(1); yield from lurch(me, 34, fell(me, *R)); keys.stick()
        Q = [f for f in L_ if not f.hidden and f.x < me.x]
        if Q: me.dir = 'left'; yield from until(lambda: Q[0].x > me.x - 36, 50); keys.stick(-1); yield from lurch(me, x0 - me.x if me.x > x0 + 4 else -20, fell(me, *Q)); keys.stick()
        me.dir = 'right'
    return film(c, N, {1: one, 2: two, 3: three}[L]())
def big(level):
    N = 262; c, me, r = begin(level, X0 - 20, Y0, N); x0 = me.x
    def go():
        keys.say('a big one: it feels each peck'); B = comes(c, W + 18, Y0 + 0, (x0 + 56, Y0 + 0), 1.2, True); yield from me.stand(30); yield from until(lambda: r.took >= 1, 120); keys.say('and comes on all the same'); B.way = lambda: (me.x + 34, Y0); B.speed = .5
        yield from until(lambda: r.took >= 2, 70); yield from until(lambda: B.x < me.x + 44, 60); keys.say('the rest is his'); c.go(B.strike(on_him(me, 34), 14)); yield from me.stand(18); keys.stick(1); yield from lurch(me, 30, hits(me, [B])); keys.stick(); yield from me.stand(8)
    return film(c, N, go())
SCENES = dict(arms=arms, dive=dive, big=big); LEVELS = {'big': (2,)}
