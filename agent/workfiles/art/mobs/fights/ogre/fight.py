# fight.py: how he is beaten: his belly swallows every cut; but where his club falls the ground stays broken: stand on that place
# again and again, a crack each time he strikes it; then he walks over it after you and it does not hold him
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.join(HERE, '..'), HERE]
from moves import *
import draw
F = draw.load()
if F['_count'][0] > 24: sys.exit('over 24 body frames')
c = Show(208, 112, False, 11); me = c.hero(34, 88); f = Body(c, F, 178, 82, 'left'); s = Sign(c, f); f.w = 18; f.per = 8; f.calm = 13; P = (96, 84); rnd = random.Random(4)
REACH = dict(left=(-38, 3), right=(38, 3), down=(13, 13), up=(18, -15)); STEP = 5
def wait(n):
    for _ in range(n): yield
def delay(n, g): yield from wait(n); yield from g
def tramp(x, y, speed=.9, turn=True):           # each foot comes down with his whole weight
    n = 0
    for _ in f.walk(x, y, speed, turn):
        n += 1; f.lift = (0, 0, 1, 1, 2, 1, 1, 0)[n % 8]
        if n % 16 == 8: c.dust(f.x + 9, f.y, 5); c.jolt = max(c.jolt, 1)
        elif n % 16 == 0: c.dust(f.x - 9, f.y, 5, -1); c.jolt = max(c.jolt, 1)
        yield
    f.lift = 0
def broken(n):                                  # the place, worse with each blow
    px = {}
    for x in range(-24, 25):
        for y in range(-10, 11):
            r = math.hypot(x / (5 + 4.4 * n), y / (2 + 1.75 * n)) * (1 + .12 * math.sin(math.atan2(y * 2.4, x) * 5 + 1))
            if r < 1 and n > 1: px[x, y] = 'w' if (x * 5 + y * 3) % 7 else 'u'
    for i in range(6 + n * 2):
        a = i * 2.4 + .4; l = 7 + n * 5
        for j in range(l): u = a + math.sin(j * .55 + i) * .22; q = (round(math.cos(u) * j), round(math.sin(u) * j * .42)); px[q] = 'k' if j < l * .75 else 'w'; px.setdefault((q[0], q[1] + 1), 'u') if j < l * .5 else None
    return Cell(px)
rift = [0]; c.each.append(lambda sc, t: sc.flat(BROKEN[rift[0]], *P) if rift[0] else None); BROKEN = [None] + [broken(i) for i in (1, 2, 3, 4)]
def fissure(x, y, dx, dy, n=15, speed=5.2):     # the blow runs on through the turf: a jagged tear, small ones off it
    px = {}; x0, y0, t0 = x, y, c.t; c.each.append(lambda sc, t: sc.flat(Cell({q: v for q, v in px.items() if t - t0 < 34 or (q[0] * 7 + q[1] * 3) % 9 > (t - t0 - 34) / 3}), x0, y0) if px and t - t0 < 61 else None); done = False; off = 0; r = random.Random(int(x * 3 + dx * 5 + dy))
    def tear(a, b, w):
        for k in range(9): q = (round(a[0] + (b[0] - a[0]) * k / 8), round(a[1] + (b[1] - a[1]) * k / 8)); px[q] = 'k'; [px.setdefault((q[0] + j * abs(dy), q[1] + j * abs(dx)), 'k' if j < w else 'w') for j in range(1, w + 1)]
    for i in range(n):
        was = (x - x0 + dy * off, y - y0 + dx * off); x += dx * speed; y += dy * speed * .8; off = r.uniform(-3.4, 3.4) if i < n - 1 else 0; now = (x - x0 + dy * off, y - y0 + dx * off); tear(was, now, 2 if i < n - 5 else 1)
        if i % 3 == 1: g = r.choice((-1, 1)); l = r.uniform(5, 9); tear(now, (now[0] + dx * l * .7 + dy * g * l, now[1] + dy * l * .6 + dx * g * l * .6), 1)
        c.burst('dirt', x, y, 1, 3, 1.2, lift=2.2, shape='chip', rest=16, glow=False); c.burst('turf', x, y, 1, 2, 1.2, lift=1.9, shape='leaf', rest=10, glow=False)
        if not done and me.solid and abs(me.x - x) < 9 and abs(me.y - y) < 8: done = True; me.hurt(f, 14); c.stop = 4; c.jolt = 6; c.burst('blood', me.x, me.y, 10, 10, 2.4, 270, 160, lift=1.8)
        yield
def smear(a0, a1, r, wide, flat, cx, cy):       # a tree goes through the air
    px = {}
    for i in range(260):
        t = i / 259; a = math.radians(a0 + (a1 - a0) * t); w = wide * t ** 1.1 * min(1, (1 - t) * 7) ** .5
        for j in range(int(w * 2) + 1): q = r - j / 2; px[round(cx + math.cos(a) * q), round(cy + math.sin(a) * q * flat)] = 'W' if j < w * .5 else 's' if j < w * 1.1 else 'o' if j < w * 1.6 else 'u'
    return Cell(ink({q: v for q, v in px.items() if sum((q[0] + x, q[1] + y) in px for x, y in ((1, 0), (-1, 0), (0, 1), (0, -1))) > 1}), True)
ARC = {'r': (-128, 18, 44, 14, .9, 0, -16), 'd': (-70, 74, 34, 12, 1, 4, -18), 'u': (-10, -88, 34, 11, .9, 6, -26)}
def smash(n=17):
    f.aim = -.12; yield from f.pose_for('wind', n, shake=5); f.aim = 0; f.lean = .16; q = smear(*ARC['r' if f.dir in ('left', 'right') else f.dir[0]]); a, b = WAY[f.dir]
    fx(c, [q, Cell({p: v for p, v in q.px.items() if (p[0] + p[1]) % 2}, True)], 0, 0, 0, 2, 4, f.dir == 'left', f); yield from f.lunge('hit', 3, a * STEP, b * STEP)
    x, y = f.x + REACH[f.dir][0], f.y + REACH[f.dir][1]; c.thud(x, y, 2); c.burst('splinter', x, y, 3, 7, 2.2, lift=1.8, shape='chip', rest=24, glow=False); c.stop = 4; c.jolt = 8; rift[0] = min(4, rift[0] + 1)
    c.go(fissure(x, y, a, b, 15 if a else 9)); again = rift[0] > 1
    if again: s.step()
    for i in range(12): f.lean = .16 * (1 - i / 12) + .03 * math.sin(i * 1.6); yield
    f.pose = 'walk1'
def cut():
    def on(q): q.flash = 2; s.hit(True); s.drop(s.k); c.hit(q.x - 11, q.y + 1, 16, 0, True, 7, 2); c.go(wobble())
    yield from me.swing(f, reach=60, on=on)
def wobble():                                   # the belly takes it and gives it back
    cell = type(f).cell
    for k in (1.1, .94, 1.05, .98, 1): f.cell = lambda k=k: squash(cell(f), k, 2 - k if k > 1 else 1); yield; yield
    del f.cell
def toss():                                     # a stump at you while you are far off
    f.aim = -.08; yield from f.pose_for('toss', 17, shake=4); f.aim = 0; f.lean = .24; f.pose = 'walk1'; q = F['fx_stump']; turn = []
    low = Cell({(x, y + 7): v for (x, y), v in q.px.items()})
    for a in (0, 90, 180, 270): turn.append(rot(low, -a))
    x, y = me.x, me.y; n = 17
    def land(_):
        c.thud(x, y, 1.7); c.stop = 3; c.burst('splinter', x, y, 5, 22, 2.8, lift=2.4, shape='chip', rest=50, life=36, glow=False); r = random.Random(3)
        for px, mx, my in parts(Cell({p: v for p, v in q.px.items()}), 5, 4): c.pieces.append(Piece(px, x + mx, y, -my, mx * .16, r.uniform(-.3, .4), r.uniform(1.4, 2.6), .26, .2, 60))
    c.shot(turn, f.x - 8, f.y, (x - f.x + 8) / n, (y - f.y) / n, lift=52, n=n, high=16, on=land, spin=3); yield from wait(8)
def sink():
    hole = Cell({(x, y): 'k' if (x / 25) ** 2 + (y / 7) ** 2 < .8 else 'w' for x in range(-28, 29) for y in range(-9, 10) if (x / 25) ** 2 + (y / 7) ** 2 < 1 + .14 * math.sin(x)}); c.floor(hole, f.x, f.y - 1); rift[0] = 4; f.shadow = False; c.thud(f.x, f.y, 2.4); c.jolt = 9; c.stop = 4
    for i in range(10): f.deep = round(16 * out((i + 1) / 10)); f.pose = 'wind' if i < 7 else 'walk1'; f.lean = .1 * math.sin(i * 1.3); c.burst('dirt', f.x, f.y + 5, 1, 3, 1.9, lift=1.9, shape='chip', rest=20, glow=False); yield
def flail():
    i = 0
    while not over: i += 1; f.pose = 'wind' if i // 9 % 2 else 'walk1'; f.lean = .13 * math.sin(i * .7); c.burst('turf', f.x, f.y + 4, 1, 1, 1.6, lift=1.5, shape='leaf', rest=16, glow=False); yield
over = []
def play():
    c.go(me.walk(46, 88, .7)); yield from tramp(164, 82); c.go(delay(20, me.roll('down', 26))); yield from toss()                                  # far off: a stump
    f.dir = 'left'; c.go(tramp(P[0] + 38 + STEP, P[1] - 3, 1.5)); yield from wait(9); me.dir = 'right'; yield from me.run(100, 90, 2.4); yield from me.run(P[0] + 12, 86, 2.4); yield from until(lambda: f.pose == 'walk1' and f.lift == 0 and f.x < P[0] + 44)
    yield from cut(); yield from cut(); c.go(delay(6, me.roll('left', 40))); yield from smash(13); me.dir = 'right'; yield from wait(8)                    # hitting him: nothing; straight back: the ground runs after you
    c.go(me.walk(P[0] - 3, P[1] + 2, 1.5)); yield from tramp(P[0] + 38 + STEP, P[1] - 3, .9, turn=False); yield from until(lambda: me.act == 'idle'); me.dir = 'right'
    c.go(delay(11, me.roll('down', 30))); yield from smash(16); me.dir = 'up'                                                                    # 1, from the side
    c.go(tramp(P[0] - 13, P[1] - 13 - STEP, 1.5)); yield from wait(6); yield from me.walk(P[0] + 6, P[1] + 15, 1); me.dir = 'up'; yield from until(lambda: f.lift == 0 and f.x < P[0] - 12); f.dir = 'down'; yield from me.walk(P[0] + 3, P[1] + 5, 1.2)
    c.go(delay(9, me.roll('right', 44))); yield from smash(15); me.dir = 'left'                                                              # 2, from below
    c.go(round_()); yield from wait(12); yield from until(lambda: ready); yield from me.walk(P[0] + 15, P[1] + 1, 1.5); me.dir = 'down'; c.go(delay(6, me.roll('right', 56))); yield from smash(15)        # 3, from above
    me.dir = 'left'; f.dir = 'right'; f.lean = .2; yield from tramp(P[0], P[1] + 3, 1.3); yield from sink(); c.go(flail()); yield from me.run(f.x + 31, 88, 2.6); me.dir = 'left'; yield from wait(2)
    s.smash(); yield from me.swing(f, reach=60, act='chop', on=lambda q: c.hit(f.x + 8, f.y + 6, 24, 180, False, 20, 8)); over.append(1); f.flash = 2; c.flash = 2; c.jolt = 7; me.push = (1.6, 0, 7); f.pose = 'wind'
    for i in range(28): f.deep = 16 + round(56 * heavy((i + 1) / 28)); f.lean = .12 * math.sin(i * .8); c.burst('dirt', f.x, f.y + 5, 1, 3, 1.6, lift=1.7, shape='chip', rest=24, glow=False); c.rise_('ash', f.x, f.y + 5, 2, 1, 16, .7, 20) if i % 3 == 0 else None; yield
    f.hidden = True; rift[0] = 0; c.thud(f.x, f.y + 2, 2); c.jolt = 6; heap_ = draw.P(); [heap_.solid(draw.ell(x, y, w, h), 'k', 'w', 'u', d=1) for x, y, w, h in ((-15, 1, 7, 3), (15, 2, 7, 3), (-8, -2, 8, 4), (9, -2, 8, 4), (0, 0, 10, 5), (-5, 3, 6, 3), (7, 4, 5, 2))]; heap_.dots('l', (-20, -1), (-19, -2), (21, 0), (20, -1), (-2, 6)); heap_.dots('o', (-9, -5), (8, -5), (0, -4), (-1, -4)); c.floor(Cell(ink(heap_.px)), f.x, f.y + 1)
    mark = Cell(ink({q: v for q, v in draw.club(draw.P(), 0, 6, -84).px.items() if q[1] <= 0})); x, y, t0 = f.x + 7, f.y + 1, c.t; c.each.append(lambda sc, t: sc.put(bend(mark, .14 * math.sin((t - t0) * 1.1) * max(0, 1 - (t - t0) / 20)), x, y, shadow=False)); yield from me.stand(50)
ready = []
def round_(): yield from tramp(P[0] - 34, P[1] - 4, 1.7); yield from tramp(P[0] - 18, P[1] + 15 + STEP, 1.7); f.dir = 'up'; ready.append(1)
c.run(play(), n=520); c.save(__file__); sheet(__file__, F)
