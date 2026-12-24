# fight.py: how he is beaten: every cut lights a flame on him, five and they go out in a ring; leave him alone and he throws them away
# himself, a crack for each that finds only turf; the last one gone he is cold coal and falls to ash
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.join(HERE, '..'), HERE]
from moves import *
import draw
from ground import ORB, GLOW, TONGUES, ARC, ASH, Ash, scorch_px, thinned, smear, torn, ring_
F = draw.load()
if F['_count'][0] > 24: sys.exit('over 24 body frames')
c = Show(208, 112, False, 7); me = c.hero(26, 80); BALLS = []
class Dem(Body):                                # flames sit on named spots; the more burn, the hotter his rims; cold spreads from the brow down
    def __init__(s, *a): s.lit = [None] * 5; s.cold = 0; super().__init__(*a); s.per = 6; s.w = 15; s.calm = 12
    def way(s): return {'left': 'r', 'right': 'r', 'down': 'd', 'up': 'u'}[s.dir]
    def side(s): return -1 if s.dir == 'left' else 1
    def count(s): return sum(q is not None for q in s.lit)
    def cell(s):
        q = super().cell(); n = s.count()
        if s.cold: top = min(y for _, y in q.px); return Cell({p: draw.COLD.get(v, v) if p[1] <= top * (1 - s.cold) else v for p, v in q.px.items()})
        if n < 3 or s.flash > 0: return q
        t = {'u': 'o', 'p': 'r'} if n < 5 else {'u': 's', 'p': 'o', **({'w': 'r'} if c.t % 6 < 3 else {})}; return Cell({p: t.get(v, v) for p, v in q.px.items()}, n == 5)
    def spot(s, i):
        x, y = draw.spots(s.way(), s.pose if s.pose in draw.POSES else 'walk1')[i]; k = s.lean if s.dir in ('left', 'right') else 0; return s.x + (x - y * k * s.side() * (1 if s.side() > 0 else -1)) * s.side(), -y + s.lift
    def draw(s, sc):
        super().draw(sc)
        if s.hidden: return
        for i, t0 in enumerate(s.lit):
            if t0 is None: continue
            x, up = s.spot(i); k = c.t - t0; q = draw.FLAME[(c.t // 3 + i) % 3]; q = squash(q, 1.6, 1.7) if k < 4 else squash(q, 1.2, 1.3) if k < 8 else q; sc.put(q, x, s.y + 1, lift=up, shadow=False, z=2)
            if (c.t + i * 3) % 11 == 0: c.rise_('ember', x, s.y + 1, up + 6, 1, 1, .8, 16, shape='dot')
f = Dem(c, F, 132, 76, 'left'); s = Sign(c, f, over=9)
def wait(n):
    for _ in range(n): yield
def delay(n, g): yield from wait(n); yield from g
def scorch(x, y, w=7):
    r = random.Random(int(x * 7 + y)); px = scorch_px(r, w)
    def g():                                    # it greens over again
        for part, n in ((1, 95), (.45, 24)): q = (thinned(r, px, part), x, y); c.lies.append(q); yield from wait(n); c.lies.remove(q)
    c.go(g())
def burning(x, y, n=34):                        # the turf burns a moment: tongues that shrink, embers, smoke
    scorch(x, y); t0 = c.t
    def d(sc, t):
        k = t - t0
        if 0 <= k < n:
            for j, (a, b, m) in enumerate(TONGUES):
                z = m * min(1, .5 + k * .2) * (1 - (k / n) ** 2)
                if z > .35: sc.put(squash(draw.FLAME[(t // 3 + j) % 3], z, z), x + a, y + b, shadow=False)
    c.each.append(d)
    for i in range(n): c.rise_('ember' if i % 2 else 'ash', x, y, 5, 1, 6, .8, 22, shape='dot') if i % 3 == 0 else None; yield
def ball(x, y, up, tx, ty, n, end=None):        # a thrown fire: a white heart, a tail of flakes, a light in the grass under it
    x0, y0 = x, y; b = dict(x=x, y=y, up=up, on=True); BALLS.append(b); vx, vy = (tx - x) / n, (ty - y) / n
    def d(sc, t):
        if b['on']: sc.flat(GLOW, b['x'], b['y'] + 1); sc.put(ORB[t // 2 % 3], b['x'], b['y'], lift=b['up'], shadow=False, z=3)
    c.each.append(d)
    for i in range(n):
        u = (i + 1) / n; b.update(x=x0 + (tx - x0) * u, y=y0 + (ty - y0) * u, up=up + (4 - up) * u ** 1.5)
        for _ in range(2): c.bit(b['x'] + random.uniform(-3, 3), b['y'] - 1, b['up'] + random.uniform(-2, 3), -vx * .12, -vy * .12, .25, 0, 11, 'Wssoorw', shape=random.choice(('flake', 'chip')), sway=.2)
        yield
        if end is None and me.solid and math.hypot(b['x'] - me.x, b['y'] - me.y) < 9 and me.stun == 0: me.hurt(f, 18); c.stop = 5; c.jolt = 6; c.flash = 1; c.burst('ember', me.x, me.y, 12, 22, 2.8, lift=1.8); c.burst('blood', me.x, me.y, 12, 6, 2, 180, 90); b['on'] = False; return
    b['on'] = False; c.jolt = max(c.jolt, 3); c.burst('ember', tx, ty, 3, 16, 2.4, lift=1.9, life=24); c.burst('dirt', tx, ty, 1, 6, 1.6, lift=1.6, shape='chip', rest=20, glow=False); c.go(burning(tx, ty)); end() if end else None
def out_(i):                                    # one flame leaves him
    x, up = f.spot(i); f.lit[i] = None; c.rise_('smoke', x, f.y + 1, up + 3, 3, 1, .8, 26, shape='chip'); return x, up
def throw(tx, ty, n, wind=13, crack=True):      # he takes a flame off his own wing and throws it
    i = max(j for j in range(5) if f.lit[j] is not None); f.pose = 'wind'; f.aim = -.1; x, up = out_(i); hx, hy = draw.hand(f.way()); hold = dict(on=True, t=c.t, x=x, up=up)
    def d(sc, t):                               # it runs from the wing into his hand and swells there
        if not hold['on']: return
        k = min(1, (t - hold['t']) / 6); gx, gu = f.x + hx * f.side(), -hy; z = .5 + .5 * min(1, (t - hold['t']) / wind); sc.put(squash(ORB[t // 2 % 3], z, z), hold['x'] + (gx - hold['x']) * k, f.y + 2, lift=hold['up'] + (gu - hold['up']) * k, shadow=False, z=6)
        c.rise_('ember', gx, f.y + 2, gu + 3, 1, 3, .9, 14, shape='dot') if t % 2 == 0 else None
    c.each.append(d); yield from f.pose_for('wind', wind, shake=5); hold['on'] = False; f.aim = 0; f.lean = .2; a, b = WAY[f.dir]; q = smear(*ARC[f.way()]); f.pose = 'hit'
    fx(c, [q, torn(q)], 0, 0, 0, 2, 4, f.dir == 'left', f); hx, hy = draw.hand(f.way(), 'hit'); c.jolt = 2
    def land():
        s.step(); x, y = s.spot()
    c.go(ball(f.x + hx * f.side(), f.y + 2 + b * 4, max(6, -hy), tx, ty, n, land if crack else None)); yield from f.lunge('hit', 6, a * 4, b * 3); yield from wait(4); f.pose = 'walk1'
def cut():                                      # his cut lights one more
    def on(q):
        q.flash = 2; s.hit(True); s.drop(0); w = -1 if me.x < q.x else 1; c.hit(q.x + 9 * w, q.y + 1, 18, 0 if w < 0 else 180, False, 7, 2); i = q.lit.index(None); q.lit[i] = c.t; x, up = q.spot(i)
        c.burst('ember', x, q.y + 1, up + 3, 9 + 3 * i, 1.7, lift=1.3); q.push = (-.5 * w, 0, 4); q.lean = -.12
    yield from me.swing(f, reach=60, on=on)
def seen(): yield from until(lambda: f.pose == 'wind' and f.shake); yield from wait(3)      # the shake before the throw: go now
def ring():                                     # five: too many to hold, they all go at once
    f.pose = 'wind'; f.aim = -.06; t0 = c.t
    def warn(sc, t):
        k = t - t0
        if k < 20: sc.flat(Cell({q: v for q, v in ring_(6 + k * 1.6, 'o' if t % 4 < 2 else 's').items()}, True), f.x, f.y + 1)
    c.each.append(warn)
    for i in range(20): f.shake = i > 8; f.lift = 3 * math.sin(min(1, i / 16) * math.pi) if i > 6 else 0; c.rise_('ember', f.x, f.y + 1, 14, 2, 18, 1.2, 14, shape='dot'); yield
    f.shake = f.lift = f.aim = 0; f.pose = 'hit'; c.thud(f.x, f.y, 1.6); c.flash = 2; c.jolt = 7; c.stop = 3; scorch(f.x, f.y + 1, 13)
    for i in range(5): f.lit[i] = None; a = math.radians(180 + 72 * i); c.go(ball(f.x + math.cos(a) * 12, f.y + math.sin(a) * 6, 14, max(12, min(196, f.x + math.cos(a) * 74)), max(20, min(106, f.y + math.sin(a) * 40)), 13))
    for k in range(3): c.smoke(f.x - 14 + 14 * k, f.y + 1, 10)
    yield from wait(9); f.pose = 'walk1'
def play():
    c.go(f.walk(124, 76, .5)); yield from me.run(f.x - 34, 78, 2.6); yield from me.walk(f.x - 27, 78, 1.5); yield from until(lambda: f.x <= 124.1); f.dir = 'left'
    for i in range(5): yield from cut(); yield from wait(1); me.dir = 'right'; yield from (me.walk(f.x - 27, 78, 1.4, turn=False) if i < 4 else wait(0))           # the wrong way: hit, hit, hit
    c.go(me.walk(me.x - 12, 80, 1, turn=False)); yield from ring(); yield from wait(6); me.stun = 0                       # he has seen it too late
    f.dir = 'left'; me.dir = 'right'; yield from me.stand(6); c.go(f.walk(118, 74, 1.2)); yield from me.run(66, 78, 2); yield from until(lambda: f.x <= 118); yield from me.walk(f.x - 27, 78, 1.8)
    for i in range(3): yield from cut(); yield from wait(1); yield from me.walk(f.x - 27, 78, 1.4, turn=False)             # three, then stop
    me.dir = 'left'; c.go(delay(6, f.walk(128, 74, 1.2, turn=False))); yield from me.run(52, 80, 3); me.dir = 'right'; yield from wait(2)
    c.go(throw(46, 82, 12)); yield from until(lambda: any(b['on'] and b['x'] < 96 for b in BALLS)); yield from me.roll('down', 26)                       # one, from the side
    yield from until(lambda: f.pose == 'walk1'); f.dir = 'down'; c.go(f.walk(120, 67, 1.6, turn=False)); yield from me.run(104, 106, 2.7); me.dir = 'up'; yield from until(lambda: f.y <= 67); yield from wait(3)
    c.go(me.walk(120, 106, 1.4)); c.go(throw(120, 105, 9)); yield from seen(); yield from me.roll('right', 40); me.dir = 'up'; yield from wait(4)        # two, from below
    c.go(f.walk(104, 92, 1.7)); yield from me.run(176, 60, 3); yield from me.run(134, 36, 3); me.dir = 'down'; yield from until(lambda: f.y >= 92 and f.pose == 'walk1'); f.dir = 'up'; yield from me.walk(116, 36, 1.8); me.dir = 'down'; yield from wait(1)
    c.go(throw(116, 38, 10)); yield from seen(); yield from me.roll('left', 44); me.dir = 'down'; yield from until(lambda: s.cracks() == 3); yield from wait(4); yield from last()
def last():                                     # nothing burns any more: it goes grey from the horns down
    f.dir = 'left'; f.pose = 'walk1'; c.go(me.run(66, 92, 2.4))
    for i in range(16): f.cold = (i + 1) / 16; s.over = 9 - round(14 * f.cold); f.shake = i % 4 == 0; f.pose = 'walk1' if i < 9 else 'spent'; c.rise_('smoke', f.x, f.y + 1, 38 * (1 - i / 16), 2, 13, .8, 30, shape='chip'); yield
    f.shake = 0; f.calm = 99; c.dust(f.x, f.y, 7, -1); yield from until(lambda: me.act == 'idle'); me.dir = 'right'; yield from me.run(f.x - 28, 94, 2.8); yield from wait(2); s.smash()
    def on(q): c.hit(q.x - 9, q.y + 1, 15, 0, True, 14, 7); c.flash = 2; c.jolt = 6; q.push = (.6, 0, 4)
    yield from me.swing(f, reach=60, on=on); f.shake = 1; c.go(me.walk(me.x - 10, 94, 1, turn=False)); yield from wait(6); f.shake = 0
    yield from crumble(); yield from me.stand(12)
def crumble():                                  # from the horns' roots down he runs out as ash; the skull comes down last and lies in it
    a = Ash(F['spent_r']); x0, y0 = f.x, f.y; n = ASH; st = dict(t=0); f.hidden = True
    def d(sc, t):
        k = min(1, st['t'] / n); px = a.heap(k); left = a.left(k, st['t'])
        if px: sc.put(Cell(px), x0, y0 + 1, shadow=False, z=1)
        if left and k < 1: sc.put(Cell(left), x0, y0)
        sc.put(a.head, x0, y0 + 2, lift=a.lift(k), shadow=False, z=3)
    c.each.append(d); c.burst('stone', f.x, f.y, 14, 10, 1.4, lift=1.2, shape='chip', rest=60); s.gone = True
    for i in range(n + 6):
        st['t'] += 1; k = i / n; h = -a.line(k)
        if k < 1:
            for _ in range(4): c.bit(f.x + random.uniform(-10, 26), f.y + 2, max(3, h + random.uniform(-3, 2)), random.uniform(.1, .7), 0, random.uniform(-.2, .8), .05, 30, 'yybbn', shape=random.choice(('dot', 'flake')), sway=.3, bounce=0, glow=False)
        if i == 27: c.thud(f.x - 6, f.y, .5); c.jolt = 3; [c.smoke(f.x + a, f.y + 2, 8) for a in (-10, 18)]
        yield
    for i in range(26): c.rise_('ember', f.x - 6, f.y + 4, 8, 1, 1, .8, 30, shape='dot') if i % 6 == 0 else None; yield    # the last spark goes up out of an eye
c.run(play(), n=516); c.save(__file__); sheet(__file__, F)
