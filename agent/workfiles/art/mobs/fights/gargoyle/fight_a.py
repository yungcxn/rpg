# fight_a.py: the throat. he sits down, stone to the neck, and spits a hard jet; his head follows you and it can not turn back while
# he spits: run round him and he screws off his own head, a thread a round
from garg import *
import sys
c = Show(208, 112, False, 9); me = c.hero(22, 84); f = Garg(c, 172, 74, 'left'); s = Sign(c, f); O = (104, 76)
class Jet:                                      # the water runs where the mouth looked a moment ago, so it bends like a whip
    def __init__(j, a): j.a, j.on, j.len, j.past, j.wet, j.total, j.fan = a, False, 0, [], [], 0, 0; c.each.append(j.draw)
    def mouth(j, a):
        h = f.head; return dict(r=(13, 0), l=(-13, 0), d=(0, 5), u=(0, -5))[h], 22 + f.screw
    def at(j, u, a):                            # px on the ground and height of the water at u of its way
        (mx, my), h = j.mouth(a); r = 50 * u * j.len; return f.x + mx * (1 - u) + math.cos(a) * r * (1 if u else 0), f.y + my * (1 - u) + math.sin(a) * r * .64, h * (1 - u ** 2.4)
    def step(j, to, rate):                      # turns toward you, never back
        d = (to - j.a + math.pi) % (2 * math.pi) - math.pi; d = max(-.02, min(rate, d)); j.a += d; j.total += max(0, d); f.head = 'rdlu'[round(j.a / (math.pi / 2)) % 4]; j.past.insert(0, j.a); j.past = j.past[:9]
        j.len = min(1, j.len + .16) if j.on else max(0, j.len - .2)
        if j.len > .3: x, y, _ = j.at(1, j.past[-1]); j.wet.append((x, y, c.t, random.random())); c.burst('water', x, y, 1, 3, 2, 0, 360, lift=1.7, streak=0, shape='flake', rest=0, life=15)
        return d
    def end(j): return j.at(1, j.past[-1])
    def draw(j, sc, t):
        px = {}
        for x, y, t0, r in j.wet:
            k = (t - t0) / 70
            if k < 1:
                for a in range(-5, 6):
                    for b in range(-2, 3):
                        if (a / 5) ** 2 + (b / 2.4) ** 2 <= (1 - k) + .1: px[round(x - f.x) + a, round(y - f.y) + b] = 'b' if k < .12 and (a + b) % 3 == 0 else 'g'
        if px: sc.flat(Cell(px), f.x, f.y)
        if j.len <= 0 or not j.past: return
        out_, foot = {}, 0; n = 70
        for i in range(n + 1):
            u = i / n; g = j.past[min(len(j.past) - 1, round(u * 8))]; x, y, h = j.at(u, g); w = 1.4 + 1.9 * u + .5 * math.sin(i * .5 - t * 1.4); foot = max(foot, y)
            for a in range(-3, 4):
                for b in range(-3, 4):
                    if a * a + b * b <= w * w: q = (round(x + a - f.x), round(y - h + b - f.y)); v = 'W' if (i - t * 5) % 17 < 9 and b <= 0 else 'y' if b < 1.2 else 'b'; out_[q] = v if out_.get(q) != 'W' else 'W'
        x, y, _ = j.end(); r = 5 + t % 3
        for a in range(24): p = (round(x - f.x + math.cos(a / 24 * 6.283) * r), round(y - f.y + math.sin(a / 24 * 6.283) * r * .5)); out_.setdefault(p, 'W' if a % 3 else 'y')
        rim = {p: ('n' if v == 'k' else v) for p, v in ink(out_).items()}; sc.put(Cell({p: v for p, v in rim.items()}, True), f.x, f.y, shadow=False, z=(foot - f.y if f.head != 'u' else -6))
def ang(): return math.atan2((me.y - f.y) / .64, me.x - f.x)
def gurgle(n):                                  # the tell: it works its way up the throat, drops fall from the lip
    for i in range(n):
        f.gape = i > n * .4; f.shake = i > n * .55
        if i % 2: c.burst('water', f.x + dict(r=11, l=-11, d=0, u=0)[f.head], f.y + 2, 17 + f.screw, 1 + i // 6, .9, 90, 200, lift=.5, streak=0, life=12)
        yield
    f.shake = 0
def circle(turns, speed, r=46, ry=29, back=None):   # you run round him ahead of the water
    a = ang(); a0 = a; me.act = 'run'
    while a - a0 < turns * 2 * math.pi:
        a += speed / math.hypot(r * math.sin(a), ry * math.cos(a)); x, y = f.x + math.cos(a) * r, f.y + math.sin(a) * ry; d = math.hypot(x - me.x, y - me.y) or 1; k = min(1, (speed + .8) / d)
        dx, dy = (x - me.x) * k, (y - me.y) * k; me.x += dx; me.y += dy; me.dir = ('right' if dx > 0 else 'left') if abs(dx) > abs(dy) else ('down' if dy > 0 else 'up'); me.act = 'run'; me.steps += 1; me.i = me.steps // 3; yield
    me.act = 'idle'; me.i = 0
def spit(jet, rounds, rate, hit=False):         # each round he wrings his neck one thread further
    jet.on = True; jet.len = 0; goal = jet.total + rounds * 2 * math.pi; start = jet.total; done = 0; caught = False
    while jet.total < goal - .5:
        jet.step(ang() - (0 if hit and not caught else .3), rate); f.lean = 0; now = jet.total - start; f.screw = min(12, int((jet.total + .5) / (2 * math.pi) * 4)); s.over = f.screw
        if c.t % 5 == 0: c.jolt = max(c.jolt, 1)
        if c.t % 9 == 0: c.burst('chalk', f.x + random.randint(-4, 4), f.y + 1, 19 + f.screw, 2, 1.2, lift=.8, shape='flake', rest=14, glow=False)
        x, y, _ = jet.end()
        if hit and not caught and jet.len > .9 and math.hypot(me.x - x, (me.y - y) * 1.4) < 15: caught = True; me.hurt(f, 15, False); c.stop = 3; c.jolt = 5; c.burst('water', me.x, me.y, 10, 22, 3.2, math.degrees(jet.a), 150, lift=1.8); wet.append(c.t)
        if int((now + .5) / (2 * math.pi)) > done: done += 1; snap()
        yield
    if int(round((jet.total - start) / (2 * math.pi) + .1)) > done: snap()
wet = []
def snap():
    s.step(); c.stop = 3; c.jolt = 5; c.hit(f.x, f.y + 2, 18 + f.screw, 0, True, 12, 3); c.burst('chalk', f.x, f.y + 1, 18, 14, 2.4, lift=1.4, shape='chip', rest=40, glow=False)
def dry(jet, n=12):
    jet.on = False
    for i in range(n): jet.step(jet.a, 0); (c.burst('water', *jet.end()[:2], 3, 1, 1, lift=.8) if i % 3 == 0 else 0); yield
    f.gape = False; jet.past = []
def cut(chop=False):
    yield from me.swing(f, reach=60, on=lambda q: f.clink(me) if f.stone else (c.hit(f.x - 10, f.y + 1, 14, 0, False, 6, 2), f.sign.hit(True), f.sign.drop(f.sign.k), setattr(f, 'flash', 2)))
def play():
    jet = Jet(math.pi)
    c.go(me.walk(70, 84, 1.3)); yield from f.tramp(112, 78, 1.25); yield from until(lambda: me.act == 'idle'); yield from f.set_(6); me.dir = 'right'; yield from me.run(88, 82); yield from cut(); yield from wait(3); yield from cut()     # he sits: stone
    yield from f.shed(4); c.go(delay(11, me.roll('left', 38))); yield from f.rake(15, 8); me.dir = 'right'
    c.go(me.walk(62, 92, 1.2)); f.dir = 'left'; yield from f.tramp(*O, .9); f.dir = 'down'; f.head = 'l'; yield from f.set_(10, 15); jet.a = math.pi - .2; yield from gurgle(18)     # stone to the neck, the throat is alive
    c.go(first()); yield from spit(jet, 1.02, .078, True); yield from dry(jet); yield from wait(4); back = jet.a
    yield from f.shed(5); f.head = None; f.dir = 'right' if me.x > f.x else 'left'; c.go(delay(10, me.roll('left' if me.x < f.x else 'right', 26))); yield from f.rake(13, 6); me.face(f)
    yield from f.tramp(O[0], O[1], 1); f.dir = 'down'; jet.a = ang() - .5; f.head = 'rdlu'[round(jet.a / (math.pi / 2)) % 4]; yield from f.set_(8, 15); c.go(delay(9, circle(2.25, 3.1))); yield from gurgle(12)
    yield from spit(jet, 2.0, .105); c.go(sputter(jet)); yield from until(lambda: me.act == 'idle')
    me.face(f); yield from wait(5); x = f.x - 26 if me.x < f.x else f.x + 26; yield from me.run(x, f.y + 3, 2.6); me.face(f); s.smash(); w = 1 if me.x < f.x else -1
    yield from me.swing(f, reach=60, act='chop', on=lambda q: c.hit(f.x, f.y + 4, 24, 0 if w > 0 else 180, False, 20, 7)); c.flash = 2; c.jolt = 7
    h = {(x, y + 4): v for (x, y), v in draw.skull().px.items()}; f.head = ''; f.screw = 0; jet.len = 0; jet.past = []; q = Piece(h, f.x, f.y + 5, 26, w * 1.25, .3, 3.4, .22, w * .2, 400, .45); c.pieces.append(q); f.stone = 60; c.go(drool(q))
    c.go(fountain()); yield from wait(66); f.shake = 1; yield from wait(8); c.thud(f.x, f.y, 1.8); heap(c, f, 18, 300, None); c.jolt = 6; yield from wait(60)
def first():                                    # you stand there a moment too long, then you run
    yield from until(lambda: wet); yield from wait(9); yield from circle(1.18, 2.75)
def sputter(jet):
    jet.on = False
    while f.head != '':
        jet.step(jet.a + .3 * math.sin(c.t * .9), .2); f.shake = 1
        if c.t % 3 == 0: c.burst('water', f.x + random.randint(-6, 6), f.y + 2, 22 + f.screw, 3, 1.4, 270, 300, lift=1.6, streak=3)
        yield
    f.shake = 0
def drool(q):                                   # the head lies there and still runs
    yield from until(lambda: q.down)
    for i in range(70):
        if i % 2: c.burst('water', q.x, q.y + 2, 4, 1, .9, 90, 160, lift=.4, streak=0, life=14)
        if i % 12 == 0: c.floor(Cell({(a, b): 'g' for a in range(-9 - i // 12, 10 + i // 12) for b in range(-3, 4) if (a / (6 + i / 14)) ** 2 + (b / 3) ** 2 <= 1}), q.x, q.y + 2)
        yield
def fountain():                                 # the water goes on without him
    for i in range(74):
        k = 1 - i / 74
        for _ in range(4): c.bit(f.x + random.uniform(-1.5, 1.5), f.y + 1, 18, random.uniform(-.9, .9), random.uniform(-.3, .3), 1 + 3 * k * random.uniform(.8, 1.1), .2, 40, 'water', streak=5)
        yield
c.run(play(), n=690); c.save(__file__, 'a')
