# fight.py: how he is beaten: in his swarm no blow reaches him and the bees sting back; he throws them after you, run far with them: each long
# stretch is a crack, comb breaks off and the next swarm flies quicker; hot: lose them, be back behind him before they are, the hive bursts
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.join(HERE, '..'), HERE]
from moves import *
import draw
F = draw.load()
if F['_count'][0] > 24: sys.exit('over 24 body frames')
c = Show(208, 112, False, 7); me = c.hero(16, 76); torn = []; rnd = random.Random(3); goo = []
def held(way, pose): return draw.held(way, pose if pose in draw.SIDE else 'walk1', bool(torn)) if pose != 'dead' else F['dead']
f = Rig(c, F, 112, 72, 'left', held); s = Sign(c, f); f.w = 14; f.per = 7
def wait(n):
    for _ in range(n): yield
def delay(n, g): yield from wait(n); yield from g
WINGS = [Cell({(0, 0): 's', (1, 0): 'k', (2, 0): 's', (0 + i, -1): 'W', (1 + i, -1): 'W'}, True) for i in (0, 1)]
def tail(dx, dy, n):                            # the quicker they fly the longer the streak behind each: yellow, orange, red
    d = math.hypot(dx, dy) or 1; n = round(n * min(1, d / 3)); return Cell({(round(dx / d * i), round(dy / d * i)): 's' if i < 4 else 'o' if i < 7 else 'r' for i in range(1, n + 1)}, True)
class Swarm:                                    # a middle that flies at its own speed, forty bees that trail round it
    def __init__(w):
        w.x, w.y, w.up, w.mode, w.speed, w.far, w.fast = f.x, f.y, 26, 'seat', 0, 0, 0; w.bees = [[f.x, f.y, 26, i * 2.4, None] for i in range(40)]; c.each.append(w.draw)
    def step(w):
        if w.mode == 'leave': w.x += .5; w.y -= .25; w.up += 1.7; return
        t = {'seat': f, 'home': f, 'hunt': me}.get(w.mode)
        if t is None: return
        d = math.hypot(t.x - w.x, t.y - w.y) or 1; w.far = math.hypot(f.x - w.x, f.y - w.y)
        if w.mode == 'seat': w.x, w.y, w.up = f.x, f.y, 26; return
        w.speed += ((w.fast if w.mode == 'hunt' else 3.2 + .5 * s.k) - w.speed) * .22; v = min(w.speed, d); w.x += (t.x - w.x) / d * v; w.y += (t.y - w.y) / d * v; w.up += ((13 if w.mode == 'hunt' else 24) - w.up) * .15
        if w.mode == 'home' and d < 6: w.mode = 'seat'; f.lean = .1
    def draw(w, sc, t):
        if w.mode == 'gone': return
        w.step() if c.stop <= 0 else None; tight = .8 if w.mode == 'seat' else .62 if w.mode != 'leave' else 1 + (w.up - 26) * .012
        if w.mode in ('hunt', 'home'): sc.flat(Cell({(x, y): 'g' for x in range(-13, 14) for y in range(-5, 6) if (x / 13) ** 2 + (y / 5) ** 2 < 1 and (x + y + t // 2) % 2}), w.x, w.y)
        for i, b in enumerate(w.bees):
            r = 9 + i % 6 * 2.5; a = t * (.17 + i % 3 * .05) * (1 if i % 4 else -1) + b[3]; k = .16 + i % 5 * .04; b[0] += (w.x - b[0]) * k; b[1] += (w.y + 1 - b[1]) * k; b[2] += (w.up - b[2]) * k
            x, y, up = b[0] + math.cos(a) * r * tight * 1.2, b[1] + (math.sin(a) * 4 if w.mode != 'seat' else (1 if math.sin(a) > 0 else -9)), max(2, b[2] + math.sin(a * 1.3 + i) * (13 if w.mode == 'seat' else 8))
            if w.mode == 'hunt' and b[4] and s.k: sc.put(tail(b[4][0] - x, b[4][1] - b[4][2] - y + up, 3 * s.k + 1), x, y, lift=up, shadow=False, z=7)
            b[4] = x, y, up; sc.put(WINGS[(t + i) % 2], x, y, lift=up, shadow=False, z=8)
w = Swarm()
def leak():                                     # each crack leaves a hole the honey runs out of
    while not f.turn:
        for i, (x, y) in enumerate(goo):
            if (c.t + i * 5) % 15 == 0 and goo: q = x if f.way() == 'u' else (-abs(x) - 3) * f.side() if f.way() == 'r' else x - 9; c.bit(f.x + q, f.y + 1, y, 0, 0, 0, .12, 40, 'osso', shape='dot', rest=45, bounce=0)
        yield
def crack():                                    # the comb gives: a lump flies off, honey after it
    s.step(); i = len(goo); goo.append(((-4, 25), (3, 17), (1, 31))[i]); x = {'r': -9 * f.side(), 'd': -11, 'u': 2}[f.way()]; lump = ink({q: 'w' if q in ((0, 0), (3, 1), (1, 3)) else 's' if q[1] < 1 else 'o' for q in ell_(1, 1, 3.2, 2.8)})
    c.pieces.append(Piece(lump, f.x + x, f.y + 2, 24, .9 if x > 0 else -.9, .3, 2.6, .24, .2, 240)); c.burst('goo', f.x + x, f.y + 2, 24, 12, 1.8, lift=1.6, life=26, streak=4, rest=30); c.burst('bee', f.x + x, f.y, 24, 5, 1.5, lift=1.2); f.flash = 1; f.shake = 1; c.go(calm()); c.jolt = 3
def calm(): yield from wait(7); f.shake = 0
def ell_(x, y, a, b): return draw.ell(x, y, a, b)
def send(way, n=13, fast=2.5):                  # he digs in the comb and throws them
    f.dir = way; a, b = WAY[way]; yield from f.pose_for('wind', n, shake=5); f.pose = 'hit'; f.lean = .1 if b == 0 else 0; w.mode, w.fast, w.speed = 'hunt', fast, 5; w.x, w.y, w.up = f.x + a * 24 + (0 if a else 12 if b > 0 else -12), f.y + 2 + b * 6, 20
    c.burst('bee', w.x, w.y, 20, 9, 2.6, 0 if a > 0 else 180 if a < 0 else 90 * b, 80, lift=1, life=14); c.jolt = 2; c.burst('goo', w.x, w.y, 20, 4, 1.6, lift=.8, life=16, streak=3); yield from f.lunge('hit', 5, a * 5, b * 4); yield from wait(9); f.pose = 'walk1'
def path(*pts, speed=2.9):
    for x, y in pts: yield from me.run(x, y, speed)
def lose(way, far=42):                          # through under them: they overshoot, turn and go home
    yield from me.roll(way, far); w.mode = 'home'
def far_crack(n):
    yield from until(lambda: w.mode == 'hunt' and w.far > n); crack()
def seated(): yield from until(lambda: w.mode == 'seat')
def cut():
    def on(q): s.hit(True); s.drop(0); c.hit(q.x - 9, q.y + 3, 18, 0, True, 6, 3); c.burst('bee', q.x - 10, q.y + 2, 18, 14, 2.6, 180, 200, lift=1.2, life=16); q.lean = .06
    yield from me.swing(f, reach=60, on=on)
def play():
    c.go(leak()); c.go(path((f.x - 27, 76), speed=2.6)); yield from wait(16); f.lean = -.05; yield from until(lambda: me.act == 'idle'); me.dir = 'right'            # the wrong way: straight in
    yield from cut(); w.mode, w.fast, w.speed = 'hunt', 4, 4; yield from until(lambda: math.hypot(w.x - me.x, w.y - me.y) < 5); me.hurt(f, 15); c.stop = 3; c.jolt = 4
    for i in range(12): c.burst('spark', me.x + rnd.uniform(-6, 6), me.y + 1, rnd.uniform(4, 18), 2, 1, lift=.5, life=7, streak=2) if i % 2 == 0 else None; me.shake = 1; yield
    me.shake = 0; me.dir = 'left'; yield from lose('left', 34); me.dir = 'right'; yield from me.stand(6); yield from seated()
    c.go(far_crack(66)); c.go(send('left', 13, 2.2)); yield from me.stand(11); yield from path((34, 96), (16, 84), (17, 62)); yield from lose('right', 50)                  # 1, from the side
    c.go(f.walk(112, 66, .5, turn=False)); yield from path((74, 100), (110, 104), speed=2.4); me.dir = 'up'; yield from seated()
    c.go(far_crack(66)); c.go(send('down', 12, 2.4)); yield from me.stand(7); yield from path((150, 103), (186, 96), (193, 74)); yield from lose('up', 40); me.dir = 'left'                # 2, from below
    yield from me.walk(176, 56, 1.6); me.dir = 'left'; f.dir = 'right'; yield from seated()
    c.go(far_crack(70)); c.go(send('right', 11, 2.55)); yield from me.stand(3); yield from path((186, 84), (158, 102), (60, 103), (32, 92), speed=3); yield from lose('up', 44)              # 3, from the other side, right round him
    c.go(f.walk(112, 78, .8, turn=False)); yield from path((58, 34), (88, 34), speed=2.4); me.dir = 'right'; f.dir = 'up'; yield from seated(); f.calm = 4
    c.go(send('up', 10, 2.7)); yield from me.stand(6); yield from path((58, 37), (28, 45), (17, 57)); yield from me.roll('down', 44); yield from path((44, 103), (f.x - 1, f.y + 25), speed=3.4)       # hot: out, under them, back first
    me.dir = 'up'; s.smash(); yield from me.swing(f, reach=60, on=burst); yield from end()
def burst(q):
    lumps = parts(Cell({p: v for p, v in draw.hive('u').items() if v != 'k'}), 13, 4); torn.append(1); goo.clear(); w.mode = 'leave'; w.x, w.y, w.up = f.x, f.y, 26; c.hit(f.x, f.y + 3, 20, 270, False, 0, 8); c.flash = 2; c.jolt = 8
    for px, mx, my in lumps: c.pieces.append(Piece(px, f.x + mx, f.y + 3, -my, mx * .13 + rnd.uniform(-.1, 1), rnd.uniform(.15, .8), rnd.uniform(1.6, 3.4), .24, rnd.choice((.15, -.15, .2)), 200))
    c.burst('goo', f.x, f.y + 3, 24, 46, 3.2, lift=2.6, life=38, streak=6, rest=60)
def end():
    c.go(delay(2, me.roll('left', 34))); f.shake = 1; yield from wait(8); f.shake = 0; f.pose = 'hit'                                  # he reaches up after them
    for i in range(16): c.burst('goo', f.x + rnd.uniform(-6, 6), f.y + 2, 16, 1, .6, lift=.3, life=30, streak=3, rest=50) if i % 2 else None; yield
    f.pose = 'walk1'; me.dir = 'right'; f.dir = 'right'; yield from wait(9); f.calm = 99; f.pose = 'dead'; yield from f.topple(1, 14); x, y = f.x + 18, f.y + 2; c.burst('goo', x, y, 4, 16, 1.8, lift=1.5, life=30, streak=5, rest=60); t0 = c.t
    def pool(sc, t):
        r = 17 * ease((t - t0) / 18); sc.flat(Cell({(a, b): 's' if (a + 2) ** 2 / 20 + (b + 1) ** 2 < 1.6 and r > 9 else 'o' if (a / max(1, r - 1)) ** 2 + (b / max(1, r * .34 - 1)) ** 2 < 1 else 'u' for a in range(-20, 21) for b in range(-8, 9) if (a / max(1, r)) ** 2 + (b / max(1, r * .34)) ** 2 < 1 + .12 * math.sin(a * .9)}), x, y)
    c.each.append(pool); yield from me.stand(30)
c.run(play(), n=516); c.save(__file__); sheet(__file__, F)
