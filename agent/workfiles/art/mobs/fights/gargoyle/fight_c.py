# fight_c.py: the husks. three alike statues in the dark, one of them is him. he is stone only inside a crust: break the two he is not
# in, and the one he comes out of while he is out; with none left the night air has him bare
from garg import *
c = Show(208, 112, True, 21); me = c.hero(14, 100); SPOT = dict(A=(46, 62), B=(104, 54), C=(162, 62)); f = Garg(c, *SPOT['B'], 'down'); s = Sign(c, f); f.stone = 60; f.home = 'B'; alive = {'A', 'B', 'C'}
FULL, OPEN = chalk(held('d', 'walk1')), draw.husk('d')
def stand_(sc, t):
    for k in alive:
        if k != f.home: sc.put(OPEN, *SPOT[k])
c.each.append(stand_)
def peep(n=16):                                 # the only live thing in three statues: two eyes
    e = Cell({p: 'W' for p in held('d', 'walk1').eyes}, True); t0 = c.t; c.each.append(lambda sc, t: sc.put(e, f.x, f.y, shadow=False, z=1) if 0 <= t - t0 < n and f.home and (t - t0) % 12 < 9 else None)
def slip():                                     # he goes out of the front of it, the crust stays
    f.shake = 1; yield from wait(4); f.shake = 0; x, y = f.x, f.y; c.burst('chalk', x, y + 4, 14, 16, 2.4, 90, 170, lift=1.2, shape='chip', rest=30, glow=False); f.stone = 0; f.home = None; f.dir = 'down'; c.jolt = 3
    for i in range(7): f.y = y + 14 * out((i + 1) / 7); f.lift = 5 * math.sin(math.pi * (i + 1) / 7); yield
    f.lift = 0
def into(k):                                    # and back in: it closes over him
    x, y = SPOT[k]; yield from f.tramp(x, y + 13, 2.1); f.dir = 'up'
    for i in range(6): f.y = y + 13 - 13 * (i + 1) / 6; f.lift = 4 * math.sin(math.pi * (i + 1) / 6); yield
    f.lift = 0; f.dir = 'down'; f.home = k; f.stone = 60; c.dust(x - 8, y, 6, -1); c.dust(x + 8, y, 6, 1); f.chips(5, 1); c.jolt = 2
def smash(k, way):                              # an empty one: a shell, it goes at one blow
    x, y = SPOT[k]; me.face(type('q', (), dict(x=x, y=y)))
    if way: me.dir = way
    c.go(me.swing()); yield from wait(4); alive.discard(k); c.stop = 3; c.jolt = 6; clang(c, x, y + 2, 14, 0, 3); s.step(); r = random.Random(4)
    for px, mx, my in parts(OPEN, 17, 6): d = math.hypot(mx, my + 14) or 1; c.pieces.append(Piece(px, x + mx, y + r.uniform(-2, 5), -my, mx / d * 1.5 + r.uniform(-.3, .3), r.uniform(-.2, .5), r.uniform(1, 2.6), .27, r.choice((-.15, .1, .16)), 44, .3))
    c.burst('chalk', x, y, 12, 26, 2.8, lift=1.6, shape='chip', rest=60, glow=False); c.smoke(x, y, 9); yield from wait(6)
def bare(on=True):                              # a cut on the flesh: it bleeds and closes again in the next crust
    return lambda q: (c.hit(f.x, f.y + 1, 14, 0, False, 12, 3), s.hit(True), s.drop(s.k), setattr(f, 'flash', 2), setattr(f, 'push', (1.6 if f.x > me.x else -1.6, 0, 6)))
def play():
    yield from me.walk(70, 92, 1.35); me.dir = 'up'; yield from wait(8); yield from me.walk(98, 92, 1.1); peep(30); me.dir = 'right'; yield from wait(22)                       # past the middle one: two eyes behind you
    c.go(delay(3, turn_())); yield from slip(); f.dir = 'down'; c.go(delay(10, me.roll('left', 34))); yield from f.rake(12, 4); me.dir = 'right'
    f.dir = 'left'; yield from me.run(f.x - 26, f.y + 4, 2.4); me.dir = 'right'; yield from me.swing(f, reach=60, on=bare()); c.go(me.walk(120, 88, 1.0)); yield from into('C')              # a cut in the flesh, he is off into the next
    c.go(me.run(142, 72, 2.2)); yield from until(lambda: me.x > 138); yield from wait(4); me.dir = 'right'; yield from me.swing(f, reach=60, on=lambda q: f.clink(me)); yield from wait(3)      # on him: stone
    f.shake = 1; yield from wait(7); f.shake = 0; f.dir = 'left'; f.home = 'C'; yield from out_('left', True); yield from wait(4)
    c.go(chase(22)); yield from me.run(118, 74, 2.5); yield from smash('B', 'up')                                                                                                       # 1: the empty one behind you
    yield from until(lambda: f.pose == 'walk1' and not busy); me.face(f); f.face(me); c.go(delay(9, me.roll('right', 44))); yield from f.rake(13, 10); f.dir = 'left'; c.go(into('A')); yield from me.run(150, 80, 2.5); me.dir = 'up'; yield from me.walk(158, 80, 1.5); yield from smash('C', 'up')   # 2: the one he left
    yield from until(lambda: f.home == 'A'); peep(60); yield from me.run(84, 78, 2.6); yield from me.walk(78, 74, 1.2); me.dir = 'left'; yield from wait(12)                          # one left, he sits in it: stand before it
    c.go(delay(5, me.roll('down', 26))); yield from slip(); f.dir = 'right'; yield from f.rake(11, 26); me.dir = 'up'; c.go(turn2()); yield from me.run(52, 84, 2.8); yield from smash('A', 'up')   # 3: out of the last one, too far
    yield from until(lambda: turned); me.face(f); yield from creep(); me.face(f)
    s.smash(); yield from me.run(f.x - 27, f.y + 3, 2.4); me.dir = 'right'; yield from me.swing(f, reach=60, act='chop', on=lambda q: c.hit(f.x - 2, f.y + 2, 16, 0, False, 26, 8)); c.flash = 2; c.jolt = 7; f.pose = 'wind'; f.dir = 'left'; f.push = (1.2, 0, 6)
    for i in range(12): f.stone = 1 + i * 5; yield                                                                                                                              # now it takes him, hand raised, and the wind takes that
    yield from wait(16); yield from blow_away(); yield from wait(34)
def turn_(): me.dir = 'up'; yield
turned = []; busy = []
def out_(way, hit):                             # he tears out sideways, through his own shell
    c.burst('chalk', f.x - 8, f.y + 2, 14, 16, 2.6, 180, 120, lift=1.2, shape='chip', rest=30, glow=False); f.stone = 0; f.home = None; f.dir = way; f.y += 8; f.pose = 'wind'; yield from wait(5); f.smear(); yield from f.lunge('hit', 3, -8, 2)
    if hit: bled(c, me, f, 180, 16)
    yield from wait(8); f.pose = 'walk1'
def chase(n):
    busy.append(1); yield from wait(6); yield from f.tramp(132, 84, 1.15); busy.clear()
def turn2():
    yield from wait(4); f.dir = 'left'; f.shake = 1; yield from wait(16); f.shake = 0; turned.append(1)
def creep():                                    # he sits down to be stone and it does not hold: to the knees, off, to the hips, off
    f.dir = 'left'
    for top in (9, 15, 11):
        for i in range(9): f.stone = max(1, round(top * ease((i + 1) / 9))); f.shake = i > 5; yield
        f.shake = 0; f.stone = 0; c.burst('chalk', f.x, f.y + 2, 5, 12, 1.8, lift=.9, shape='chip', rest=40, glow=False); c.rise_('ash', f.x, f.y, 24, 2, 8, .7, 24); yield from wait(3)
def blow_away(n=46):                            # from the raised hand down, all to dust on the wind
    q = f.cell(); f.hidden = True; x0, y0, t0 = f.x, f.y, c.t; r = random.Random(5); xs = [x for x, _ in q.px]; ys = [y for _, y in q.px]; when = {p: ((p[1] - min(ys)) / 44 * .7 + (p[0] - min(xs)) / 60 * .3) * n + r.uniform(-4, 4) for p in q.px}
    c.each.append(lambda sc, t: sc.put(Cell({p: ('W' if when[p] - (t - t0) < 3 and v != 'k' else v) for p, v in q.px.items() if when[p] > t - t0}), x0, y0) if t - t0 < n + 6 else None)
    for i in range(n + 4):
        for p in [p for p in q.px if i <= when[p] < i + 1 and q.px[p] != 'k'][::3]: c.bit(x0 + p[0], y0 + 1, -p[1], r.uniform(1.2, 2.6), r.uniform(-.2, .2), r.uniform(.1, .7), 0, 30, 'chalk', shape='dot', drag=.99, sway=.4, glow=False)
        yield
c.run(play(), n=580); c.save(__file__, 'c')
