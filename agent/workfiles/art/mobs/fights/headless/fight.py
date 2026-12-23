# fight.py: how he is beaten: he has no ears but his feet, he throws his head at a run and chops at a roll; walk and he is deaf:
# each blow at a place you have left is a crack; then he throws blind, cut the head back and it knocks him down
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.join(HERE, '..'), HERE]
from moves import *
import draw
F = draw.load()
if F['_count'][0] > 24: sys.exit('over 24 body frames')
c = Show(208, 112, False, 9); me = c.hero(20, 78); f = Body(c, F, 148, 72, 'left'); s = Sign(c, f); f.w = 13; f.per = 6; heads = [F[f'fx_head{i}'] for i in (1, 2, 3, 4)]
def wait(n):
    for _ in range(n): yield
def delay(n, g): yield from wait(n); yield from g
def noise(x, y, big=1):                         # what he hears: rings in the turf that run to him
    t0 = c.t; rings = [Cell({q: v for q, v in ring(4 + 2.6 * i, 'r' if i < 4 else 'w', .42).items() if i < 5 or (q[0] + q[1]) % 2}, True) for i in range(int(5 + 3 * big))]
    c.each.append(lambda sc, t: [sc.flat(rings[k], x, y) for k in (t - t0, t - t0 - 4) if 0 <= k < len(rings)]); c.burst('dirt', x, y, 1, 4, 1.3, 270, 200, lift=1.1, shape='flake', glow=False)
def loud(x, y, speed=2.7):                      # running, a ring at each footfall
    me.toward(x, y); n = 0
    for _ in me.run(x, y, speed):
        n += 1; noise(me.x, me.y) if n % 7 == 1 else None; yield
def soft(x, y, speed=1.0, turn=True): yield from me.walk(x, y, speed, turn)
def roll(way, far): noise(me.x, me.y, 1.6); yield from me.roll(way, far); noise(me.x, me.y, 1)
class Head:                                     # thrown, it bites what is there or the turf, and hops home by itself
    def __init__(h): h.x = h.y = h.up = h.t = 0; h.mode = None; h.vx = 0; h.hurts = True; c.each.append(h.draw)
    def draw(h, sc, t):
        if h.mode is None: return
        k = {'fly': h.t // 2 % 4, 'back': h.t // 2 % 4, 'bite': 0}.get(h.mode, 0); q = heads[k]; low = max(y for _, y in q.px)
        q = q if h.vx >= 0 else q.flip()
        if h.mode == 'bite': q = squash(q, 1.12, .84) if h.t // 2 % 2 else q
        sc.put(Cell({(x, y - low): v for (x, y), v in q.px.items()}), h.x, h.y, lift=h.up)
    def trail(h):
        c.burst('blood', h.x, h.y, h.up + 3, 1, .7, lift=.4, life=16, streak=3)
        if h.t % 2 == 0: c.bit(h.x, h.y, h.up + 8, -h.vx * .12, 0, .1, .03, 11, 'sou', shape='dot')
    def fly(h, x, y, n):                       # flat and quick, straight at the noise
        w = 1 if f.dir == 'right' else -1; a, b = WAY[f.dir]; h.x, h.y, h.mode, h.t = f.x + a * 16 + (14 if f.dir == 'down' else -14 if f.dir == 'up' else 0), f.y + 1 + b * 4, 'fly', 0; h.vx = x - h.x; x0, y0 = h.x, h.y; h.up = 22
        for i in range(n):
            u = (i + 1) / n; h.t += 1; h.x, h.y = x0 + (x - x0) * u, y0 + (y - y0) * u; h.up = 22 - 16 * u ** 2; h.trail(); yield
            if h.hurts and me.solid and math.hypot(h.x - me.x, h.y - me.y) < 10: break
    def bite(h, n=9):
        h.mode = 'bite'; got = math.hypot(h.x - me.x, h.y - me.y) < 14 and me.solid
        if got: me.hurt(f, 6); c.stop = 4; c.jolt = 5; c.burst('blood', me.x, me.y, 12, 12, 2.6, 180, 140); h.up = 8
        else: h.up = 0; c.thud(h.x, h.y, .8); c.burst('turf', h.x, h.y, 2, 9, 1.8, lift=1.8, shape='leaf', rest=30, glow=False)
        for i in range(n):
            h.t += 1
            if got and i % 3 == 0: h.x, h.y = me.x + 4, me.y + 1; c.burst('blood', h.x, h.y, 10, 5, 1.8, lift=1.2); me.shake = 1
            elif i % 3 == 0: c.burst('dirt', h.x, h.y, 1, 3, 1.3, lift=1.3, shape='flake', glow=False)
            yield
        me.shake = 0
    def back(h, bow=18, n=17):
        h.mode = 'back'; x0, y0, u0 = h.x, h.y, h.up
        for i in range(n):
            u = ((i + 1) / n) ** 1.5; a, b = WAY[f.dir]; x, y = f.x + a * 14, f.y + b * 3 + 1; h.vx = x - x0; h.t += 1; h.x = x0 + (x - x0) * u; h.y = y0 + (y - y0) * u + bow * math.sin(math.pi * u); h.up = u0 + (20 - u0) * u + 10 * math.sin(math.pi * u); h.trail(); yield
        h.mode = None; f.pose = 'walk1'; f.lean = -.14; c.burst('spark', f.x + a * 14, f.y + 1, 22, 5, 1.2, life=9)
h = Head()
def throw(x, y, n=13, wind=11):
    yield from f.pose_for('wind', wind, shake=4); f.pose = 'blind'; f.lean = .22; c.burst('blood', f.x, f.y, 28, 6, 1.8, lift=1); a, b = WAY[f.dir]; f.push = (-a * 1.2, -b * 1.2, 4); yield from h.fly(x, y, n)
def smear(a0, a1, r, wide, flat, cy):           # the axe's crescent: broad, as heavy as its head
    px = {}
    for i in range(220):
        t = i / 219; a = math.radians(a0 + (a1 - a0) * t); w = wide * t ** 1.2 * min(1, (1 - t) * 8) ** .5
        for j in range(int(w * 2) + 1): q = r - j / 2; px[round(math.cos(a) * q), round(cy + math.sin(a) * q * flat)] = 'W' if j < w * .7 else 'y' if j < w * 1.4 else 'b'
    return Cell(ink({q: v for q, v in px.items() if sum((q[0] + x, q[1] + y) in px for x, y in ((1, 0), (-1, 0), (0, 1), (0, -1))) > 1}), True)
ARC = {'r': (-122, 30, 37, 10, .85, -20), 'd': (-140, -268, 30, 9, .95, -14), 'u': (-160, -50, 32, 9, .85, -22)}
def chop(n=11, step=6):                         # at the last noise, whoever made it is there or not
    f.pose = 'up'; f.aim = -.08; yield from f.pose_for('up', n, shake=4); f.aim = 0; f.lean = .16; q = smear(*ARC['r' if f.dir in ('left', 'right') else f.dir[0]]); a, b = WAY[f.dir]
    fx(c, [q, Cell({p: v for p, v in q.px.items() if v != 'b' and (v == 'W' or (p[0] + p[1]) % 2)}, True)], 0, 0, 0, 2, 4, f.dir == 'left', f); yield from f.lunge('hit', 4, a * step, b * step)
    x, y = f.x + a * 28 - (5 if b > 0 else -13 if b < 0 else 0), f.y + 2 + b * (9 if b > 0 else 13); c.thud(x, y, 1.5); c.gouge(x, y + 1, 20 if a >= 0 else 160, 15); c.stop = max(c.stop, 2)
def pull(n=10):                                 # the axe is stuck, he tugs it out
    for i in range(n): f.shake = i % 5 < 2; yield
    f.shake = 0; f.pose = 'blind'
def crack():                                    # deaf to you: he stands and turns his stump
    s.step(); c.burst('blood', f.x, f.y + 1, 30, 7, 1.4, 270, 120, lift=1.6)
def cut():
    def on(q): q.flash = 2; s.hit(True); s.drop(0); c.hit(q.x - 7, q.y + 1, 18, 0, True, 9, 2); q.push = (1, 0, 4)
    yield from me.swing(f, reach=60, on=on)
def bleed():
    while not f.hidden:
        if c.t % 9 == 0 and not f.dead: c.burst('blood', f.x + (3 if f.dir == 'right' else -3 if f.dir == 'left' else 0), f.y + 1, 30, 2, .8, 270, 160, lift=.9, streak=3, life=16)
        yield
def play():
    c.go(bleed()); c.go(f.walk(150, 74, .6)); yield from loud(62, 78)                                              # running: he throws at once, and it bites
    f.dir = 'left'; c.go(throw(me.x, me.y)); yield from me.stand(4); yield from until(lambda: h.mode == 'fly'); yield from until(lambda: math.hypot(h.x - me.x, h.y - me.y) < 11 or h.t >= 13); yield from h.bite(9); c.go(h.back(-20, 24)); me.dir = 'right'; yield from wait(3)
    yield from loud(f.x - 27, 76, 3); yield from cut(); noise(me.x, me.y, 1.6); c.go(delay(9, roll('left', 44))); yield from chop(9)            # cutting is loud too: the axe comes down on it
    yield from pull(6); f.pose = 'walk1' if h.mode is None else 'blind'; me.dir = 'right'; yield from me.stand(8)
    c.go(soft(86, 103, 1.4)); f.dir = 'left'; x, y = 90, 78                                                              # 1, from the side: he heard the roll; walk out of the line
    h.hurts = False; yield from throw(x - 12, y, 12, 12); yield from h.bite(10); crack(); c.go(h.back(-16, 26))
    yield from soft(118, 100, 1.2); me.dir = 'right'; yield from until(lambda: h.mode is None); yield from wait(3)
    c.go(roll('right', 40)); yield from wait(8); f.dir = 'down'; f.pose = 'walk1'; yield from wait(3); c.go(below()); yield from until(lambda: h.mode == 'fly'); yield from wait(3)
    yield from loud(150, 99, 2.4); yield from soft(190, 92, 1.8); yield from until(lambda: deaf)
    c.go(above()); yield from until(lambda: s.cracks() == 3); yield from last()
deaf = []
def below():                                    # 2, from below: the head goes where the roll began, the axe where it ended
    yield from throw(112, 103, 9, 9); c.go(h.bite(40)); yield from wait(5); yield from chop(13, 3); crack(); yield from pull(9); deaf.append(1)
def above():                                    # 3, from above: a run behind him, then still
    f.dir = 'right'; c.go(h.back(6, 20)); yield from until(lambda: h.mode is None); c.go(soft(194, 36, 2)); yield from until(lambda: me.y < 38); me.dir = 'left'; c.go(loud(164, 33, 2.6)); yield from wait(5); f.dir = 'up'
    c.go(delay(9, soft(108, 42, 2.1))); yield from throw(192, 36, 7, 9); c.go(h.bite(26)); yield from chop(10, 2); crack(); yield from pull(8)
def last():                                     # hot: he hears nothing at all and throws at random, straight at you; send it back
    yield from until(lambda: me.act == 'idle'); c.go(soft(82, 76, 1.8)); yield from wait(6); f.dir = 'left'; yield from h.back(4, 18); yield from until(lambda: me.x < 84); me.dir = 'right'; f.calm = 4
    for i in range(3): f.lean = (.12, -.12)[i % 2]; f.shake = 1; yield from wait(3)
    f.shake = 0; c.go(throw(58, 76, 17, 14)); yield from until(lambda: h.mode == 'fly' and h.x < me.x + 34); c.go(me.swing()); yield from until(lambda: me.i >= 1)
    h.mode = None; x, y = h.x, h.y; c.hit(x, y, 14, 0, False, 14, 7); c.flash = 2; c.jolt = 5; h.vx = 6; h.mode = 'fly'; x0 = x; c.scripts[:] = [g for g in c.scripts if getattr(g, '__name__', '') != 'throw']
    while h.x < f.x - 8: h.x += 6.4; h.y += (f.y - h.y) * .2; h.up += (22 - h.up) * .3; h.t += 1; h.trail(); c.bit(h.x - 6, h.y, h.up + 6, 0, 0, 0, 0, 6, 'Wsou', shape='dot'); yield
    h.mode = None; s.smash(); c.hit(f.x - 4, f.y + 1, 26, 0, False, 26, 8); c.flash = 1; c.jolt = 8; c.burst('bone', f.x, f.y, 24, 12, 2.6, lift=1.8, shape='chip', rest=50)
    c.pieces.append(Piece({(x - 0, y + 7): v for (x, y), v in heads[0].px.items()}, f.x - 5, f.y + 4, 26, -1.1, .3, 3.8, .22, .22, 200, .5)); f.pose = 'blind'; f.lean = -.35; yield from f.lunge('blind', 7, 9, 0)
    for i in range(9): f.lean = .1 * math.sin(i) + .03 * i; f.shake = i > 5; yield                                       # stands one moment longer, feels for it
    f.shake = 0; q = f.cell(); f.hidden = True; now = [q]; at = (f.x, f.y); fall = lambda sc, t: sc.put(now[0], *at) if now[0] else None; c.each.append(fall)
    for i in range(9): now[0] = ground_(rot(q, -80 * heavy((i + 1) / 9))); yield
    now[0] = None; q = F['dead'].flip(); lie = (f.x - 6, f.y + 2); c.each.append(lambda sc, t: sc.put(q, *lie)); c.thud(f.x - 6, f.y + 2, 1.4); c.burst('blood', f.x - 16, f.y + 2, 5, 18, 2.2, 180, 120, lift=1.6, streak=6, rest=30); c.pool(f.x - 22, f.y + 3, 13)
    yield from me.stand(60)
c.run(play(), n=518); c.save(__file__); sheet(__file__, F)
