# fight.py: how she is beaten: steel only makes the swollen skin spit; but what she spits stays on the turf and eats her too: keep
# a pool between you and her, thrice, till the skin is off; then one blow at the bare spine
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.join(HERE, '..'), HERE]
from moves import *
import draw
F = draw.load(); G = draw.stages(F)
if F['_count'][0] > 24: sys.exit('over 24 body frames')
class Cobra(Body):                              # reared she sways from the coil up; the stage of her skin picks the frames
    stage, sway = 0, 1.0
    def cell(s):
        w = {'left': 'r'}.get(s.dir, s.dir[0]); n = 'bare' if s.stage == 3 else s.pose; q = (G[f'{n}_{w}{s.stage}'] if s.stage in (1, 2) else F[f'{n}_{w}']); q = q.flip() if s.dir == 'left' else q
        if n in ('low', 'hit'): return q
        a = math.sin(s.c.t * .17) * 2.2 * s.sway + s.lean * 26 * (-1 if s.dir == 'left' else 1) * (s.dir in ('left', 'right')); top = min(y for _, y in q.px)
        return Cell({(x + round(a * max(0, (-9 - y) / (-9 - top)) ** 1.4), y): v for (x, y), v in q.px.items()})
c = Show(208, 112, False, 23); me = c.hero(58, 74); f = Cobra(c, F, 180, 64, 'left'); s = Sign(c, f, over=2); f.w = 16; f.per = 7; rnd = random.Random(6)
def wait(n):
    for _ in range(n): yield
def delay(n, g): yield from wait(n); yield from g
class Pool:                                     # it creeps out over the turf, turns slowly in itself, blisters
    def __init__(s, x, y, size=1.0): s.x, s.y, s.t0, s.size, s.now = x, y, c.t, size, 0; s.a = rnd.random() * 6; c.each.append(s.draw)
    def draw(s, sc, t):
        s.now += (s.size - s.now) * .16; a, b = 17 * s.now, 7 * s.now; px = {}
        if s.now < .1: return
        for x in range(-34, 35):
            for y in range(-14, 15):
                u = math.atan2(y * 2.4, x); r = math.hypot(x / a, y / b) / (1 + (.13 if s.size < 1.1 else .06) * math.sin(3 * u + s.a) + .08 * math.sin(5 * u + s.a * 2))
                if r < 1.16: px[x, y] = 'k' if r > 1.02 else 'n' if r > .8 else 'p'
        for i in range(3):                                          # the gloss drifts
            u = s.a + i * 2.1 + t * .02; x, y = round(math.cos(u) * a * .45), round(math.sin(u) * b * .45); [px.__setitem__((x + j, y), 'i') for j in range(4) if px.get((x + j, y)) == 'p']
        k = (t + int(s.a * 9)) % 34; x, y = round(math.cos(s.a + t // 34 * 2.4) * a * .5), round(math.sin(s.a + t // 34 * 2.4) * b * .4)
        if k < 12: r = 1 + k // 5; [px.__setitem__((x + i, y - j), 'i' if j + i < r else 'p') for i in range(-r, r + 1) for j in range(r + 1) if i * i + j * j <= r * r + 1]; [px.__setitem__((x + i, y - j), 'k') for i in range(-r - 1, r + 2) for j in range(r + 2) if r * r + 1 < i * i + j * j <= (r + 1) ** 2 + 1]; px[x - 1, y - r + 1] = 'W'
        elif k == 12: c.burst('poison', s.x + x, s.y + y, 2, 5, 1.1, lift=1.3, life=12, streak=0)
        sc.flat(Cell(px), s.x, s.y)
pools = []
MOUTH = dict(left=(-18, 28, 2), right=(18, 28, 2), down=(0, 27, 3), up=(0, 30, -2))
def spit(x, y, n=14, size=1.0):                 # the throat swells, the hood opens, then out it comes in an arc
    f.aim = -.1; yield from f.pose_for('wind', 11, shake=4); f.aim = 0; f.lean = .16; f.pose = 'spit'; dx, up, dy = MOUTH[f.dir]; x0, y0 = f.x + dx, f.y + dy
    c.burst('poison', x0, y0, up, 12, 2.4, dict(left=180, right=0, down=90, up=270)[f.dir], 70, lift=1); c.jolt = 1
    def land(_): pools.append(Pool(x, y, size)); c.burst('poison', x, y, 1, 20, 2.3, lift=2, life=24); c.rise_('smoke', x, y, 2, 6, 12, .5, 26, glow=False); c.jolt = 2; c.go(sizzle(x, y))
    q = c.shot([F['fx_glob'], squash(F['fx_glob'], 1.25, .8)], x0, y0, (x - x0) / n, (y - y0) / n, lift=up, n=n, high=17, on=land, spin=2); c.go(drip(q, n)); yield from wait(6); f.pose = 'walk1'
def drip(q, n):
    for _ in range(n - 1):
        yield
        if q.age: c.bit(q.x, q.y, q.up, rnd.uniform(-.3, .3), 0, .3, .16, 13, 'poison', streak=3)
def sizzle(x, y):
    for i in range(26): c.rise_('poison', x, y, 1, 1, 13, .6, 12, shape='dot') if i % 3 == 0 else None; yield
def glide(x, y, speed=1.4, turn=True):          # no feet: a trail of pressed grass, a little faster as the coil pushes
    n = 0; f.sway = 1.5
    for _ in f.walk(x, y, speed, turn):
        n += 1; f.shadow = dry()
        if n % 4 == 0: trail(f.x, f.y, n)
        if n % 14 == 0: c.dust(f.x - WAY[f.dir][0] * 14, f.y, 4, -WAY[f.dir][0] or 1)
        yield
    f.sway = 1.0
def dry(): return not any(math.hypot((f.x - p.x) / (24 * p.size), (f.y - p.y) / (10 * p.size)) < 1 for p in pools)
def trail(x, y, n):
    t0 = c.t; off = round(math.sin(n * .4) * 2); px = {(i, off + j): 'g' for i in range(-5, 6) for j in range(-1, 2) if abs(i) + abs(j) * 2 < 7}
    c.each.append(lambda sc, t: sc.flat(Cell(px if t - t0 < 40 else {q: v for q, v in px.items() if q[1] == off}), x, y) if t - t0 < 60 else None)
def strike(far, n=14, hits=True):               # flat on the turf, then all of her at the heels
    f.pose = 'low'; f.shadow = dry(); c.dust(f.x, f.y, 5)
    for i in range(n): f.shake = i > n - 6; c.rise_('dirt', f.x, f.y, 1, 1, 12, .4, 10, shape='flake', glow=False) if i % 4 == 0 else None; yield
    f.shake = 0; a, b = WAY[f.dir]; c.ghost(f, 'n', 6); x, y = f.x, f.y; f.pose = 'hit'; done = False
    for i in range(6):
        k = out((i + 1) / 6); f.x, f.y = x + a * far * k, y + b * far * k; c.burst('turf', f.x + a * 20, f.y + b * 8, 1, 3, 1.8, math.degrees(math.atan2(b, a)) + 180, 120, lift=1.4, shape='leaf', rest=16, glow=False); c.ghost(f, 'n', 5) if i in (1, 2) else None
        hx, hy = f.x + a * 26, f.y + (12 if b > 0 else -16 if b < 0 else 0)
        if hits and not done and me.solid and abs(me.x - hx) < 14 and abs(me.y - hy) < 12: done = True; me.hurt(f, 13); c.stop = 5; c.jolt = 5; c.burst('blood', me.x, me.y, 4, 12, 2.4, 180 if a < 0 else 0, 120, lift=1.6); c.burst('poison', me.x, me.y, 5, 8, 1.6, lift=1.4)
        yield
    c.dust(f.x + a * 22, f.y + b * 8, 5, a or 1); c.jolt = max(c.jolt, 2); yield from wait(7); f.pose = 'low'; yield from wait(3); f.pose = 'walk1'
def cut():                                      # the skin gives, closes, and spits out of the cut
    def on(q): q.flash = 2; s.hit(True); s.drop(s.k); d = 1 if me.dir == 'right' else -1; c.hit(q.x - 8 * d, q.y + 1, 17, 0 if d > 0 else 180, False, 0, 2); c.burst('poison', q.x - 8 * d, q.y + 1, 17, 12, 2.6, 180 if d > 0 else 0, 90, lift=1.4); q.lean = .14
    yield from me.swing(f, reach=46, on=on)
class Rag(Piece):
    def draw(s, sc):
        if s.lie > s.rest or (s.lie > s.rest - 14 and s.lie % 4 < 2): return
        k = int((s.t - s.lie) * s.spin) % 4 if not s.down else 0; px = {((x, y), (-y, x), (-x, -y), (y, -x))[k]: v for (x, y), v in s.px.items()}; low = max(y for _, y in px) if s.down else 0
        (sc.flat(Cell({(x, y - low): v for (x, y), v in px.items()}), s.x, s.y) if s.down else sc.put(Cell(px), s.x + math.sin(s.t * .22 + s.y) * 2, s.y, lift=s.up, shadow=False))
def rags(n, pale):                              # skin comes off in strips, sails down, stays lying limp
    for i in range(n):
        w = rnd.randint(7, 10); t = ('u', 's', 'W') if i < pale else ('n', 'p', 'i') if i % 2 else ('n', 'g', 'y'); px = {}; bow = rnd.choice((-1, 1))
        for x in range(w):
            y0 = round(bow * math.sin(x / (w - 1) * math.pi) * 1.6); h = 1 if x in (0, w - 1) else 2 + (x * 3 + i) % 3 // 2
            for y in range(h): px[x - w // 2, y0 + y] = t[2] if y == 0 and x < w - 3 else t[0] if y == h - 1 and h > 2 else t[1]
        c.pieces.append(Rag(ink(px), f.x + rnd.uniform(-8, 8), f.y + rnd.uniform(1, 5), rnd.uniform(12, 32), (-1 if i % 2 else 1) * rnd.uniform(.5, 1.7), rnd.uniform(-.1, .3), rnd.uniform(.8, 2), .1, rnd.choice((-.08, .08, .11)), 40, 0))
def eat(p, then=None):                                     # she is on it: it climbs her, the skin goes, the shield cracks
    f.pose = 'wind'; f.shake = 1; f.sway = 0; f.shadow = False; p.size *= .72; s.hard = False
    for i in range(9): a = i * 2.4; c.rise_('poison', f.x, f.y + 2, i * 2, 3, 13, 1.2, 14, shape='flake'); c.burst('poison', f.x + math.cos(a) * 13, f.y + 1, 2, 2, 1.1, lift=2.2, life=16); yield
    f.stage += 1; f.shake = 0; c.go(then) if then else None; f.flash = 2; s.step(); c.stop = 4; c.jolt = 5; rags(6 if f.stage < 3 else 9, 3 if f.stage < 3 else 0); c.burst('poison', f.x, f.y, 18, 26, 2.8, lift=1.8, life=26); c.burst('meat', f.x, f.y, 16, 8, 1.8, lift=1.8, shape='chip', rest=30); f.sway = 2
    for i in range(11): f.pose = 'wind' if i // 4 % 2 == 0 else 'spit'; f.lean = .1 * math.sin(i * 1.3) * (1 - i / 11); c.rise_('smoke', f.x, f.y + 1, 14, 1, 10, .8, 20, glow=False) if i % 3 == 0 else None; yield
    f.lean = 0; f.pose = 'walk1'; f.sway = 1
def rattle():                                   # bare: she smokes and shakes, nothing holds her up but the bones
    while not over: f.lean = .08 * math.sin(c.t * .5); f.sway = 1.6; c.rise_('smoke', f.x, f.y + 1, rnd.uniform(4, 30), 1, 8, .7, 18, glow=False) if c.t % 4 == 0 else None; c.rise_('poison', f.x, f.y + 3, 2, 1, 14, .6, 12, shape='dot') if c.t % 5 == 0 else None; yield
over = []
def end():                                      # the spine snaps, the skull flies, the coil runs out into its own pool; the bones float up and stay
    q = f.cell(); f.hidden = True; x, y = f.x, f.y; t0 = c.t; low = min(yy for _, yy in q.px)
    edge = max(a for a, b in q.px if b < low + 11) - 13; head = {p: v for p, v in q.px.items() if p[1] < low + 11 and p[0] >= edge}; body = {p: v for p, v in q.px.items() if p not in head and p[1] < -11}; base = Cell({p: v for p, v in q.px.items() if p[1] >= -11})
    hx = sum(p[0] for p in head) // len(head); hy = low + 6; c.pieces.append(Piece({(a - hx, b - hy): v for (a, b), v in head.items()}, x + hx, y + 2, -hy, (-19 - hx) / 30, 0, 3.4, .3, .13, 14, 0))
    for px, mx, my in parts(Cell(body), 9, 5): c.pieces.append(Piece(px, x + mx, y + 1, -my, rnd.uniform(-.7, .4), rnd.uniform(-.1, .2), rnd.uniform(1.2, 2.6), .2, rnd.choice((-.14, .14, .18)), 15, 0))
    big = pools[2]; big.x, big.y = x - 3, y; big.size = 1.65
    def melt(sc, t):
        k = (t - t0) / 30
        if k < 1: q = squash(base, 1 + .5 * k, max(.12, 1 - k)); sc.put(Cell(ink({p: {'n': 'n', 'k': 'n'}.get(v, v) for p, v in q.px.items()})), x, y + 1, shadow=False, z=-1)
    c.each.append(melt)
    for i in range(30):
        c.rise_('poison', x, y + 2, 2, 2, 18, .9, 16, shape='flake'); c.rise_('smoke', x, y, 8, 1, 14, .8, 24, glow=False) if i % 3 == 0 else None
        if i in (18, 22, 26): c.burst('poison', x - 26 + i, y + 2, 1, 10, 1.6, lift=2.1, life=18); c.jolt = 2
        yield
    c.burst('poison', x, y + 2, 1, 26, 2.4, lift=2.2, life=26); c.jolt = 4; t1 = c.t; bones = F['dead']
    def rise(sc, t):                            # up through the poison, then half in it for good
        k = t - t1; d = round(9 * (1 - out(k / 16))) + (1 if k > 16 and (k // 16) % 2 else 0) + 1
        sc.put(Cell({(a, b + d): v for (a, b), v in bones.px.items() if b + d <= 0}), x - 6, y + 3, shadow=False)
        for a in range(-24, 27): sc.flat(Cell({(0, 0): 'i' if (a + t // 6) % 5 else 'p'}), x - 6 + a, y + 4) if any((a, b) in bones.px for b in (-d, -d - 1)) else None
    c.each.append(rise)
log = lambda what: print(c.t, what)
def play():
    c.go(delay(15, me.roll('right', 30))); yield from spit(58, 74)                                                                  # the first pool, where he stood
    f.dir = 'left'; c.go(me.walk(110, 84, 2.2)); yield from wait(9); me.dir = 'right'; c.go(delay(16, me.roll('down', 26))); yield from spit(110, 84)
    c.go(delay(2, me.run(160, 92, 3))); yield from wait(5); f.dir = 'down'; yield from until(lambda: me.x > 136); me.dir = 'up'; c.go(delay(17, me.roll('left', 34))); yield from spit(166, 84)
    f.dir = 'left'; yield from until(lambda: me.act == 'idle'); yield from me.run(154, 66, 3.2); me.dir = 'right'; log('cuts'); yield from cut(); yield from cut()                     # hitting her: nothing but spray
    c.go(delay(5, me.walk(134, 66, 1.5, turn=False))); yield from strike(28, 13)                                                                      # straight back: she has his heel
    me.act = 'idle'; me.dir = 'right'; c.go(delay(4, me.roll('up', 24))); c.go(delay(17, seq(me.run(98, 48, 2.8), me.run(62, 52, 2.8), me.run(24, 64, 2.8), me.run(20, 74, 2.8), face('right')))); yield from strike(30, 10)
    f.dir = 'left'; yield from glide(100, 66, 1.9); yield from until(lambda: me.x < 70); log('one')
    yield from glide(58, 74, 1.75, turn=False); me.dir = 'right'; yield from eat(pools[0], delay(6, seq(me.run(34, 100, 2.8), me.run(110, 107, 2.8), face('up'))))                                                       # 1, from the side
    log('two'); f.dir = 'right'; yield from glide(110, 57, 2.3); f.dir = 'down'; yield from until(lambda: me.y > 106 and me.act == 'idle')
    yield from f.pose_for('wind', 4); yield from glide(110, 84, 1.8); yield from eat(pools[1], seq(wait(9), me.roll('right', 34), me.run(196, 108, 2.8), me.run(197, 60, 2.8), me.run(188, 48, 2.4), face('down')))                                                                 # 2, from below
    log('three'); yield from strike(8, 6); f.dir = 'right'; yield from glide(166, 110, 2.6); f.dir = 'up'
    yield from until(lambda: me.y < 62); yield from glide(166, 84, 1.5); yield from eat(pools[2], delay(8, me.run(200, 64, 2.8)))                                               # 3, from above
    log('bare'); f.dir = 'right'; c.go(rattle()); yield from until(lambda: me.act == 'idle'); yield from me.run(193, 86, 2.6); me.dir = 'left'; yield from wait(3)
    log('blow'); s.smash(); yield from me.swing(f, reach=46, act='chop', on=lambda q: c.hit(f.x + 2, f.y + 2, 18, 180, True, 16, 8)); over.append(1); c.flash = 2; c.jolt = 7; c.burst('bone', f.x, f.y, 18, 18, 2.6, 180, 200, lift=2, shape='chip', rest=30); me.push = (1.6, 0, 7); c.go(delay(9, seq(me.roll('up', 26), face('left')))); yield from end(); me.dir = 'left'; log('rest'); yield from me.stand(34); log('over')
def seq(*gs):
    for g in gs: yield from g
def face(d): me.dir = d; yield
c.run(play(), n=int(sys.argv[1]) if len(sys.argv) > 1 else 508); print('end t', c.t, 'hearts', c.hearts, 'cracks', s.k, 'split', bool(s.split), 'pools', len(pools)); c.save(__file__); sheet(__file__, F)
