# fight.py: how he is beaten: count. Six ribs glow, each shot puts one out; while one is lit steel only rings on him. All dark,
# he throws the coat open to load, and only then is there something to hit. Three times: the six rolled through two by two; one
# struck back down his own barrel, which takes three with it; six spent on a stone. Then five go off inside him
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.join(HERE, '..'), HERE]
from moves import *
import draw
F = draw.load()
if F['_count'][0] > 24: sys.exit('over 24 body frames')
c = Show(208, 112, False, 23); c.sc.sky = 16; me = c.hero(102, 77); rnd = random.Random(8); OIL = 'kkn'
def wait(n):
    for _ in range(n): yield
def delay(n, g): yield from wait(n); yield from g
class Slinger(Body):
    def __init__(s, *a): s.lit, s.pop, s.holes = [True] * 6, [-99] * 6, []; super().__init__(*a); s.w = 12; s.per = 5; s.calm = 12
    def key(s): return f"{s.pose}_{ {'left': 'r', 'right': 'r'}.get(s.dir, s.dir[0]) }"
    def cell(s):
        px = dict(F[s.key()].px); t = s.c.t
        for i, r in enumerate(F['_ribs'][s.key()]):
            new = t - s.pop[i] < 4
            for q in r: px[q] = 'W' if new or s.lit[i] and ((t // 4 + i) % 9 == 0 or px[q] == 'y') else 'y' if s.lit[i] else 'n' if px[q] == 'y' else 'k'
        for x, y in s.holes: px.update({(x, y): 'k', (x + 1, y): 'k', (x, y + 1): 's' if any(s.lit) else 'k'}) if (x, y) in px else None
        q = Cell(px); q = breathe(q, t, s.calm) if s.pose == 'walk1' and not s.push[2] > 0 and s.calm else q; q = bend(q, s.lean) if abs(s.lean) > .02 and s.dir in ('left', 'right') else q
        return q.flip() if s.dir == 'left' else q
    def at(s, i):                               # where rib i is: x, height
        r = F['_ribs'][s.key()][i]; x = sum(q[0] for q in r) / len(r); return s.x + (-x if s.dir == 'left' else x), -sum(q[1] for q in r) / len(r)
    def mouth(s, far): x, y = F['_mouth'][s.key()][0 if far and s.dir in ('left', 'right') else 1]; return s.x + (-x if s.dir == 'left' else x), -y
    def out(s, i): s.lit[i] = False; s.pop[i] = s.c.t; x, u = s.at(i); s.c.rise_('smoke', x, s.y + 2, u, 2, 2, .7, 16, shape='flake')
    def fill(s, i): s.lit[i] = True; s.pop[i] = s.c.t; x, u = s.at(i); s.c.burst('soul', x, s.y + 2, u, 4, 1, lift=.6, g=0, life=8, shape='dot')
f = Slinger(c, F, 188, 72, 'left'); s = Sign(c, f); STONE = [102, 31, 'fx_stone', 0]; scars = []
def rock(sc, t):
    q, k = F[STONE[2]], t - STONE[3]; sc.put(Cell({**q.px, **{p: v for m in scars for p, v in m.items() if q.px.get(p, 'k') != 'k'}}) if STONE[2] == 'fx_stone' else q, STONE[0] + ((1, -1)[k % 2] if STONE[3] and k < 4 else 0), STONE[1])
c.each.append(rock)
class Round:                                    # one shot: from the mouth to a place, height and all
    cells = {}
    def __init__(r, x, y, up, tx, ty, tup, speed=6, on=None, hits=True):
        r.x, r.y, r.up, r.on, r.hits, r.age, r.gone = x, y, up, on, hits, 0, False; far = math.hypot(tx - x, (ty - tup) - (y - up)); r.n = max(2, round(far / speed)); r.v = ((tx - x) / r.n, (ty - y) / r.n, (tup - up) / r.n)
        a = round(math.degrees(math.atan2(r.v[1] - r.v[2], r.v[0])) / 15) * 15; r.cell = r.cells.setdefault(a, Cell(ink({p: v for p, v in rot(Cell({q: v for q, v in F['fx_shot'].px.items() if v != 'k'}), a).px.items()}), True)); c.shots.append(r)
    def tick(r):
        if r.gone: return
        r.x += r.v[0]; r.y += r.v[1]; r.up += r.v[2]; r.age += 1
        if r.hits and me.solid and abs(me.x - r.x) < 8 and abs(me.y - r.y) < 9: r.gone = True; me.hurt(f, 17, False); c.stop = 5; c.flash = 2; c.jolt = 6; c.hit(me.x, me.y + 1, 14, 180 if r.v[0] < 0 else 0, False, 16, 5)
        elif r.age >= r.n: r.gone = True; r.on(r) if r.on else None
    def draw(r, sc): sc.put(r.cell, r.x, r.y, lift=r.up) if r.age and not r.gone else None
def flame(k):                                   # out of the mouth, to the right
    px = {}
    for a, l, w in ((0, 13, 3), (-32, 8, 2), (32, 8, 2), (-75, 5, 1.6), (75, 5, 1.6)):
        for q in draw.poly((0, -w), (l * k, 0), (0, w), turn=a): px[q] = 'W' if math.hypot(*q) < 5 * k else 's' if math.hypot(*q) < 9 * k else 'o'
    return px
FLAME = {a: [Cell(ink(rot(Cell(flame(k)), a).px), True) for k in (1, .7)] for a in range(-180, 181, 15)}
def bang(x, y, up, a): a = (round(a / 15) * 15 + 180) % 360 - 180; fx(c, FLAME[a], x, y, up, 1, 4); c.burst('spark', x, y, up, 6, 2.6, a, 50, lift=.6, life=9); c.rise_('smoke', x, y, up, 3, 2, .6, 18, shape='chip'); c.jolt = max(c.jolt, 2)
def fire(far, rib_, tx, ty, tup=1, speed=6, on=None, hits=True, wind=0):       # raises that arm, holds, shoots; the gun jumps, a rib goes out, the shell drops
    f.pose = 'aim1' if far else 'aim2'; yield from wait(wind); x, up = f.mouth(far); y = f.y + 2; r = Round(x, y, up, tx, ty, tup, speed, on or turf, hits); bang(x, y, up, math.degrees(math.atan2(r.v[1] - r.v[2], r.v[0])))
    f.out(rib_); f.pose = 'kick1' if far else 'kick2'; f.lean = -.09; d = {'left': 1.2, 'right': -1.2}.get(f.dir, 1.4 if far else -1.4) * rnd.uniform(.7, 1.2); c.bit(f.x + d * 6, f.y + 3, up - 2, d, rnd.uniform(.1, .5), 2, .22, 26, 'sso', shape='flake', rest=46); return r
def turf(r):
    if not (0 < r.x < 208): return
    c.burst('dirt', r.x, r.y, 1, 8, 1.7, lift=2, shape='chip', rest=20, glow=False); c.burst('turf', r.x, r.y, 1, 6, 1.6, lift=1.7, shape='leaf', rest=18, glow=False); c.floor(Cell({(a, b): 'k' if abs(a) + abs(b) * 2 < 3 else 'w' for a in range(-3, 4) for b in (-1, 0, 1) if abs(a) + abs(b) < 4}), r.x, r.y); c.jolt = max(c.jolt, 1)
def dry():                                      # the hammer falls on nothing, twice; then the coat goes wide
    for g in (1, 2): f.pose = f'aim{g}'; f.shake = 1; x, up = f.mouth(g == 1); c.rise_('ash', x, f.y + 2, up, 2, 1, .5, 14, shape='dot'); yield from wait(3); f.shake = 0
    f.pose = 'open'; f.calm = 0; c.dust(f.x - 10, f.y, 6); c.dust(f.x + 10, f.y, 6, -1); c.burst('ash', f.x, f.y + 3, 16, 9, 1.8, lift=1.2, shape='flake', life=20, glow=False); c.jolt = 2
def cut(open_=False, act='swing', way=None):
    def on(q):
        a = 1 if q.x > me.x else -1; way_ = (0 if a > 0 else 180) if way is None else way
        if not open_: q.flash = 2; s.hit(True); s.drop(s.k); clang(c, q.x - 10 * a, q.y + 5, 20, 180 - way_, 3); me.push = (-a * 1.3, 0, 5); return
        s.step(); q.pose = 'hit'; q.flash = 1; c.stop = 6; c.flash = 2; c.jolt = 6; x, y, u = (q.x, q.y + 4, 19) if way != 90 else (q.x + 8, q.y + 2, 24); c.hit(x, y, u, way_, True, 20, 6); c.burst(OIL, x, y, u, 16, 2.6, way_, 150, lift=1.6, streak=5, rest=40, life=30, glow=False); c.burst('steel', x, y, u, 7, 2, way_, 200, lift=2.2, shape='shard', rest=40, life=40, glow=False)
        q.push = {None: (a * 2, 0, 8), 270: (0, -1.2, 7), 90: (-1.3, -.3, 7)}[way]
    yield from me.swing(f, reach=60, on=on, act=act)
def reel(n=8):
    f.lean = 0
    for i in range(n): f.lift = (2, 3, 2, 1, 0, 0, 1, 0)[i % 8] if i < 8 else 0; yield
    f.pose = 'walk1'; f.calm = 12; f.lift = 0
def load_(each=3, shut=2):                      # rib by rib, from the belt up
    for i in range(6): f.fill(i); yield from wait(each)
    yield from wait(shut); f.pose = 'walk1' if f.pose == 'open' else f.pose; f.calm = 12
def dive(dir, far):                             # a roll that leaves his picture behind him
    g = me.roll(dir, far)
    for i, _ in enumerate(g):
        if i % 3 == 1: c.ghost(me, 'y', 6)
        if i == 9: c.dust(me.x, me.y, 5)
        yield
def go(x, y, speed=2.6, face=None): yield from me.run(x, y, speed); me.dir = face or me.dir
def to(x, y, speed, face): yield from f.walk(x, y, speed); f.dir = face
def mark(w): print(w, len(c.sc.frames), 'hearts', c.hearts, 'cracks', s.k)
def play():
    # the wrong way: he is lit, and steel rings on him; the first of six takes a heart
    c.go(go(143, 76, 2.9, 'right')); yield from to(170, 72, 1.7, 'left'); yield from until(lambda: me.act == 'idle'); yield from cut(); yield from cut(); mark('rings')
    yield from fire(True, 0, me.x - 6, me.y, 12, wind=9); yield from until(lambda: c.hearts < 3); yield from wait(4); c.go(flee()); f.pose = 'walk1'; yield from wait(8); f.fill(0); yield from wait(4); mark('hurt')
    # 1, from the side: two and two and two, and through between them
    f.pose = 'aim1'; yield from until(lambda: me.act == 'idle' and me.x < 80); yield from wait(1)
    for i in range(3):
        r = yield from fire(True, 2 * i, me.x, me.y, 8, on=past, wind=2); c.go(through(r)); yield from wait(3); yield from fire(False, 2 * i + 1, me.x, me.y, 8, on=past, wind=1); yield from wait(3); yield from until(lambda: me.act != 'roll'); me.i = 0
    c.go(delay(3, go(f.x - 25, 76, 3))); yield from dry(); yield from until(lambda: me.act == 'idle'); me.dir = 'right'; yield from wait(6); yield from cut(True); mark('side'); c.go(go(175, 91, 3, 'up')); yield from reel(3)
    # 2, from below: one is sent back up the barrel it came from
    c.go(delay(2, load_(2))); yield from to(146, 52, 3.4, 'down'); f.pose = 'aim1'; yield from wait(4); c.go(delay(3, dive('left', 40))); yield from fire(True, 0, me.x, 92, 0, 4.6); yield from wait(7); f.pose = 'aim2'; yield from until(lambda: me.act == 'idle'); me.dir = 'up'; me.x = f.x - 10
    x = me.x; back = []; yield from fire(False, 1, x, me.y - 6, 16, 4.6, on=back.append, hits=False, wind=3); c.go(delay(3, me.swing(act='chop'))); yield from until(lambda: back); r = back[0]; clang(c, r.x, r.y, 16, 270, 6); c.flash = 1; f.pose = 'aim2'; hot = []; mx, mu = f.mouth(False); Round(r.x, r.y, 16, mx, f.y + 2, mu, 7, hot.append, False); yield from until(lambda: hot)
    c.stop = 5; c.flash = 1; bang(mx, f.y + 3, mu, 90); clang(c, mx, f.y + 3, mu, 90, 5); c.burst('steel', mx, f.y + 3, mu, 9, 2.4, lift=2.4, shape='shard', rest=40, life=40, glow=False); f.pose = 'kick2'; f.jam = True
    for i in (2, 3, 4): f.shake = 1; yield from wait(2); f.out(i); a, u = f.at(i); c.burst('spark', a, f.y + 3, u, 7, 2, lift=1.2, life=12); c.jolt = 2
    f.shake = 0; c.go(delay(4, dive('left', 20))); yield from fire(True, 5, me.x, 92, 0, 4.6, wind=3); yield from wait(1); c.go(back_up()); yield from dry(); yield from until(lambda: me.act == 'idle' and me.y < 74); me.dir = 'up'; yield from cut(True, 'chop', 270); mark('below'); c.go(shelter()); yield from reel(3); f.jam = False
    # 3, from above: the stone takes all six
    c.go(delay(2, load_(2))); f.dir = 'down'; yield from f.walk(107, 94, 3.2); f.dir = 'up'; yield from until(lambda: me.act == 'idle' and me.y < 24); me.dir = 'down'; f.pose = 'aim1'; yield from wait(2)
    for i, (a, u) in enumerate(((4, 9), (-3, 13), (6, 14), (0, 7), (-6, 9), (2, 15))): c.go(fire(i % 2 == 0, i, STONE[0] + a, STONE[1] + 1, u, 4.6, on=off, hits=False, wind=2)); yield from wait(7 if i < 1 else 5)
    yield from wait(1); c.go(delay(4, round_him())); yield from dry(); yield from until(lambda: me.act == 'idle' and me.x > 132); me.dir = 'left'; yield from wait(3); yield from cut(True, 'swing', 90); mark('above')
    yield from end()
def past(r): Round(r.x, r.y, r.up, r.x - 130 if r.v[0] < 0 else r.x + 130, r.y, r.up, 8.5)          # on over the grass, out of the picture
def round_him(): yield from go(130, 24, 4); yield from go(135, 62, 4, 'left')
def flee(): yield from until(lambda: me.push[2] <= 0); me.dir = 'left'; yield from dive('left', 40); yield from go(64, 77, 3.4, 'right')
def through(r): yield from until(lambda: r.x < me.x + 17 or r.gone); me.dir = 'right'; yield from dive('right', 27)
def back_up(): yield from until(lambda: me.act == 'idle'); yield from go(f.x + 1, 70, 3, 'up')
def shelter(): yield from go(117, 62, 4); yield from go(82, 40, 4); yield from go(98, 17, 4, 'down')
def off(r):                                     # it leaves a white star on the stone and whines away
    n = len(scars); a, b = round(r.x - STONE[0]), round(r.y - r.up - STONE[1]); scars.append({(a + i, b + j): 'W' if abs(i) + abs(j) < 2 else 'k' for i, j in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1), (2, 1), (-2, -1), (2, -2), (-2, 2))}); STONE[3] = c.t
    c.burst('spark', r.x, r.y, r.up, 9, 2.8, 90, 170, lift=1.4, life=14); c.burst('stone', r.x, r.y, r.up, 5, 1.7, 90, 160, lift=1.6, shape='chip', rest=24, glow=False); c.jolt = max(c.jolt, 2)
    if n < 5: d = (1, -1, 1, -1, 1)[n]; Round(r.x, r.y, r.up, r.x + d * 130, r.y + (-14, 10, 20, -8, -4)[n], r.up + (20, 8, 6, 24, 30)[n], 6.4, lambda q: None, False); return
    STONE[2] = 'fx_split'; c.stop = 4; c.flash = 1; c.jolt = 6; c.thud(*STONE[:2], 1.2); c.burst('stone', STONE[0], STONE[1], 10, 16, 2.4, lift=2.2, shape='chip', rest=40, life=36, glow=False)
c.each.append(lambda sc, t: c.rise_('ash', f.mouth(False)[0], f.y + 3, f.mouth(False)[1], 1, 2, .8, 20) if getattr(f, 'jam', False) and t % 3 == 0 and f.pose in ('aim2', 'kick2') else None)
def hole(i):                                    # one of his own goes off inside: a beam out through the coat, and he jumps
    x, u = f.at(i); f.out(i); a = (-28, 200, -70, 160, -115)[i % 5]; w = 1 if i % 2 else -1; f.pose = ('hit', 'open', 'hit', 'kick1', 'hit')[i % 5]; f.x += 3 * w; f.lift = 3; f.flash = 1
    u_, v_ = math.cos(math.radians(a)), math.sin(math.radians(a)); ray = {(round(u_ * r - v_ * k * r / 48), round(v_ * r + u_ * k * r / 48)): 'W' if abs(k) < 3 else 's' for r in [q / 2 for q in range(4, 88)] for k in range(-6, 7) if r < 26 + 14 * (k % 2) + 3 * (k % 3) - abs(k)}      # a wedge of light, wider with the way
    fx(c, [Cell(ray, True), Cell({q: v for q, v in ray.items() if math.hypot(*q) > 14 and (math.hypot(*q) < 30 or (q[0] + q[1]) % 2)}, True), Cell({q: 's' for q in ray if math.hypot(*q) > 22 and (q[0] + q[1]) % 2}, True)], x, f.y + 3, u, 2, 4); c.burst('spark', x, f.y + 3, u, 12, 3.2, a, 60, lift=1, life=16); c.burst(OIL, x, f.y + 3, u, 5, 2, a, 80, lift=1.4, streak=4, rest=40, life=26, glow=False); c.jolt = 4; c.stop = 2
    f.holes.append(((-7, -20), (6, -16), (-9, -11), (7, -24), (-4, -7))[i % 5])
def end():
    c.go(go(146, 76, 3, 'left')); c.go(delay(3, load_(1, 0))); yield from reel(3); yield from to(74, 73, 3, 'right'); yield from until(lambda: me.act == 'idle'); me.dir = 'left'; f.aim = -.05; f.pose = 'aim1'; yield from wait(5); f.aim = 0; back = []
    yield from fire(True, 5, me.x - 14, me.y, 14, 6, on=back.append, hits=False); yield from until(lambda: c.shots[-1].x > me.x - 34); c.go(me.swing()); yield from until(lambda: back); r = back[0]; clang(c, r.x, r.y, 14, 180, 7); c.flash = 2; f.pose = 'aim2'; hot = []; Round(r.x, r.y, 14, f.x + 5, f.y + 3, 19, 7.5, hot.append, False); yield from until(lambda: hot)
    s.smash(); c.stop = 8; c.flash = 2; c.jolt = 6; c.hit(f.x + 4, f.y + 4, 19, 180, True, 18, 8); f.pose = 'hit'; f.calm = 0; f.lean = 0; yield from wait(3); mark('in him'); f.lift = 0
    for i in range(5):                                                                                             # five were left: he counts them himself
        hole(i); yield from wait(2); f.lift = 0; f.pose = 'open' if i % 2 else 'aim2'; f.shake = 1; yield from wait((5, 4, 3, 2, 1)[i]); f.shake = 0
    f.pose = 'walk1'
    for i in range(11): x, u = f.at(i % 6); c.rise_('smoke', x, f.y + 2, u, 1, 6, .8, 22, shape='flake'); f.lean = .011 * i; yield
    yield from burst_()
def burst_():
    x, y = f.x, f.y; f.hidden = True; c.stop = 4; c.flash = 2; c.jolt = 8; c.thud(x, y, 1.5); [c.smoke(x + d, y + 1, 11) for d in (-11, 9)]; c.burst('spark', x, y, 20, 34, 4.2, lift=2.2, life=28); c.burst(OIL, x, y, 18, 18, 3, lift=2, streak=5, rest=70, life=34, glow=False); c.burst('steel', x, y, 20, 14, 2.6, lift=2.6, shape='shard', rest=90, life=50, glow=False)
    for i in range(9): l = 5 + i % 3 * 3; c.pieces.append(Piece(ink({**{(a, 0): 'y' for a in range(-l // 2, l // 2)}, **{(a, 1): 'b' for a in range(-l // 2, l // 2)}}), x, y + (-9, -10, 13, 1, -1, 13, -8, 5, 12)[i], 14 + i * 2, (-.8, .85, -.8, 1.05, -1.2, .8, 1.5, -1.6, 1.5)[i], 0, rnd.uniform(2, 3), .3, rnd.choice((-.3, .25, .35)), 200, .3))
    gun_ = F['fx_gun'].px; mid = {(a, b + 3): v for (a, b), v in gun_.items()}; c.pieces.append(Piece(mid, x - 6, y + 3, 26, -1.05, .3, 3, .3, .3, 200, .3)); t0 = c.t
    def left(sc, t):                            # the coat goes up like a tent in the wind and comes down with nobody in it; the hat takes its time
        k = t - t0
        if k < 24: h = 13 * math.sin(min(1, k / 13) * math.pi / 2) if k < 13 else 13 * (1 - heavy((k - 13) / 10)); q = squash(F['fx_coat'], 1 + .05 * math.sin(k), 1 if k < 15 else max(.45, 1 - (k - 15) * .06)); sc.put(bend(q, .12 * math.sin(k * .5)), x, y, lift=h)
        else: sc.put(squash(F['fx_heap'], 1, 1.25 - .25 * min(1, (k - 24) / 4)) if k < 28 else F['fx_heap'], x, y)
        u = min(1, k / 9); h = 40 + 30 * out(u) if k < 9 else max(11, 70 - 59 * (k - 9) / 31); a = max(0, 1 - max(0, k - 12) / 32); sc.put(rot(F['fx_hat'], 22 * math.sin(k * .22) * a) if k < 40 else F['fx_hat'], x + 15 * math.sin(k * .22) * a, y + 1, lift=h + (1 if k in (42, 43) else 0), z=4, shadow=k > 9)
        if k == 40: c.dust(x, y, 4)
        e = min(1, k / 38); ex = x + 8 + 27 * out(e); eh = abs(math.sin(min(1, k / 30) * math.pi * 2.5)) * 16 * (1 - min(1, k / 30)); dead = k > 48 or (k > 38 and k // 4 % 3 == 0); q = F['fx_eye']; sc.put(rot(q, k * 24) if k < 38 else q.recolour({'s': 'w', 'W': 'n'}) if dead else q, ex, y + 9, lift=eh)
    c.each.append(left); me.dir = 'left'; yield from me.stand(20); c.thud(x, y, .8); [c.rise_('smoke', x + d, y, 6, 3, 4, .6, 30, shape='flake') for d in (-10, 10)]; yield from me.stand(41); mark('done')
c.run(play(), n=int(os.environ.get('N', 530))); print('hearts', c.hearts, 'cracks', s.k); c.save(__file__); sheet(__file__, F)
