# fight.py: how he is beaten: cut down his bones fly wide and creep home; left alone he stands up whole and quicker;
# tread on a bone and it is dust, he stands up without it: no sword, no board, one leg, and the next blow is the last
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.join(HERE, '..'), HERE]
from moves import *
import draw
F = draw.load()
if F['_count'][0] > 24: sys.exit('over 24 body frames')
c = Show(208, 112, False, 7); me = c.hero(44, 80); have = set(draw.ALL); _hold = {}
def held(way, pose):
    k = (way, pose if pose in draw.SIDE else 'walk1', tuple(sorted(have))); _hold[k] = _hold.get(k) or Cell(ink(draw.fig(*k).px)); return _hold[k]
f = Rig(c, F, 170, 78, 'left', held); s = Sign(c, f); loose = []; pile = dict(k=None, lumps=[], at=[]); rnd = random.Random(2)
def wait(n):
    for _ in range(n): yield
def delay(n, g): yield from wait(n); yield from g
def part(n):                                    # one part alone, mirrored as he stands
    a, b = draw.fig('r', 'walk1', (n,)).px, draw.fig('r', 'walk1', ()).px; px = {q: v for q, v in a.items() if b.get(q) != v and v != 'k'}; px = ink(draw.leg(draw.P(), (-2, -11), (-6, -6), (-9, -1)).px) if n == 'leg' else ink(px); px = {(x * f.side(), y): v for (x, y), v in px.items()}
    mx = round(sum(x for x, _ in px) / len(px)); my = round(sum(y for _, y in px) / len(px)); return {(x - mx, y - my): v for (x, y), v in px.items()}, mx, my
class Bone:                                     # flung out, lies, then hitches home a px or two at a time
    def __init__(b, n, x, y, lie): b.n = n; b.px, b.mx, b.my = part(n); b.x0, b.y0, b.x1, b.y1, b.lie, b.t, b.gone, b.home = f.x + b.mx, f.y, x, y, lie, 0, False, False; b.x, b.y, b.up = b.x0, b.y0, -b.my; loose.append(b)
    def step(b):
        b.t += 1; k = b.t / 16; d = math.hypot(f.x - b.x, f.y - b.y) or 1
        if k <= 1: b.x = b.x0 + (b.x1 - b.x0) * k; b.y = b.y0 + (b.y1 - b.y0) * k; b.up = -b.my * (1 - k) + 80 * k * (1 - k); c.thud(b.x, b.y, .5) if k == 1 else None
        elif d < 9: b.home = True; b.up = 0
        elif b.t > b.lie and b.t % 6 < 3: b.x += (f.x - b.x) / d * 1.3; b.y += (f.y - b.y) / d * 1.3; b.up = 1; c.burst('dirt', b.x, b.y, 1, 1, .9, lift=.8, shape='flake', glow=False) if b.t % 6 == 0 else None
        else: b.up = 0
    def draw(b, sc):
        r = b.t // 3 % 4 if b.t < 16 else (0 if max(x for x, _ in b.px) >= max(y for _, y in b.px) else 1); px = {((x, y), (-y, x), (-x, -y), (y, -x))[r]: v for (x, y), v in b.px.items()}
        if b.t > b.lie and b.t % 6 < 3 and not b.home: px = bend(Cell(px), .12).px
        low = max(y for _, y in px); sc.put(Cell({(x, y - low): v for (x, y), v in px.items()}), b.x, b.y, lift=b.up, shadow=b.t >= 16)
def scene(sc, t):
    for b in loose:
        if b.gone: continue
        b.step() if c.stop <= 0 else None; b.draw(sc)
    if pile['k'] is None: return
    for i, (px, mx, my) in enumerate(pile['lumps']):
        k = max(0, min(1, pile['k'] * 1.5 + my * .012)); low = max(y for _, y in px); u = heavy(k); ax, ay = pile['at'][i]; sc.put(Cell(px), f.x + mx + (ax - mx) * u, f.y + ay * u, lift=max(0, -my - (-my - low) * u) if u else -my, shadow=u > .9, z=1 if i % 2 else 0)
c.each.append(scene)
def fold(a, b, n):
    for i in range(n): pile['k'] = a + (b - a) * (i + 1) / n; yield
def fall(*bones):                               # the blow that breaks him: trunk to a heap, the parts wide
    trunk = Cell(ink(draw.fig('r', 'walk1', ()).px)); trunk = trunk.flip() if f.dir == 'left' else trunk; pile['lumps'] = parts(trunk, 10, 11); pile['at'] = [(mx * .8 + rnd.uniform(-5, 5), rnd.uniform(-2, 4)) for _, mx, my in pile['lumps']]
    f.hidden = f.dead = True; c.jolt = 4; [Bone(*b) for b in bones]; yield from fold(0, 1, 14); c.thud(f.x, f.y, 1); c.burst('bone', f.x, f.y, 4, 10, 1.6, lift=1.4, shape='chip', rest=20)
def rise():
    [setattr(b, 'gone', True) for b in loose if b.home]; have.clear(); have.update({b.n for b in loose if b.home}); loose.clear(); c.burst('bone', f.x, f.y, 6, 8, 1.4, shape='flake'); yield from fold(1, 0, 14); pile['k'] = None; f.hidden = f.dead = False; f.flash = 1; c.jolt = 2
def tread(b, speed=3):                          # the foot comes down, it is dust
    while math.hypot(b.x - me.x, b.y - me.y) > 5: d = math.hypot(b.x - me.x, b.y - me.y); me.toward(b.x, b.y); me.x += (b.x - me.x) / d * min(speed, d); me.y += (b.y - me.y) / d * min(speed, d); me.act = 'run'; me.steps += 1; me.i = me.steps // 3; yield
    me.act = 'idle'; me.i = 0; b.gone = True; c.stop = 3; c.jolt = 4; c.burst('bone', b.x, b.y + 1, 2, 18, 2.1, lift=1.5, shape='chip', rest=40); c.dust(b.x - 4, b.y, 6, -1); c.dust(b.x + 4, b.y, 6, 1); r = random.Random(int(b.x)); c.floor(Cell({(x, y // 3): v for (x, y), v in b.px.items() if r.random() < .3 and v != 'k'}), b.x, b.y); s.step()
    for i in range(4): me.lift = (2, 1, 0, 0)[i]; yield
SMEAR = {}
def smear(a0, a1, r, wide, flat, cy):           # the falchion's crescent, broad at its head
    px = {}
    for i in range(200):
        t = i / 199; a = math.radians(a0 + (a1 - a0) * t); w = wide * t ** 1.4 * min(1, (1 - t) * 9) ** .5
        for j in range(int(w * 2) + 1): q = r - j / 2; px[round(math.cos(a) * q), round(cy + math.sin(a) * q * flat)] = 'W' if j < w * .8 else 'y' if j < w * 1.5 else 'b'
    return Cell(ink({q: v for q, v in px.items() if sum((q[0] + x, q[1] + y) in px for x, y in ((1, 0), (-1, 0), (0, 1), (0, -1))) > 1}), True)
ARC = {'r': (-110, 24, 33, 7, .8, -18), 'd': (200, 60, 28, 7, .8, -8), 'u': (-20, -130, 30, 7, .8, -24)}
def strike(n, step=7, lands=False, soon=None):
    f.aim = -.1; yield from f.pose_for('wind', n, shake=4); a, b = WAY[f.dir]; f.aim = 0; f.lean = .18
    if 'arm' in have: q = smear(*ARC[f.way()]); fx(c, [q, Cell({p: v for p, v in q.px.items() if v == 'W'}, True)], 0, 0, 0, 2, 4, f.dir == 'left', f)
    if lands: me.hurt(f, 16); c.stop = 3; c.jolt = 4; c.burst('blood', me.x, me.y, 13, 9, 2.4, 180 if a < 0 else 0, 90)
    else: c.gouge(f.x + a * 26, f.y + 3 + b * 14, 20, 12)
    yield from f.lunge('hit', 6, a * step, b * step); yield from wait(3); f.pose = 'walk1'
def cut(way=0, **k):
    def on(q): q.flash = 2; s.hit(True); s.drop(min(s.k, 3)); c.hit(q.x + (7 if me.x > q.x else -7), q.y + 1, 16, 0 if me.dir == 'right' else 180, True, 9, 2); q.push = (1.4 if me.x < q.x else -1.4, 0, 5)
    yield from me.swing(f, reach=60, on=on, **k)
def play():
    c.go(me.walk(70, 82, 1)); yield from f.walk(112, 80, 1.8); c.go(delay(6, me.roll('left', 30))); yield from strike(12); me.dir = 'right'; yield from me.run(f.x - 28, 82, 2.6)
    yield from cut(); yield from wait(2); yield from cut(); yield from fall(('arm', 146, 64, 20), ('board', 72, 96, 22), ('leg', 136, 98, 20))                     # left alone: all of it comes home
    c.go(me.walk(68, 74, 1, turn=False)); me.dir = 'right'
    for i in range(70):
        yield
        if all(b.home for b in loose): break
    for b in loose: b.home = True
    yield from rise(); me.dir = 'right'; f.dir = 'left'; yield from f.walk(me.x + 34, 80, 2.8); yield from strike(7, 8, True); me.dir = 'right'; yield from wait(3)
    c.go(delay(3, me.roll('down', 22))); f.dir = 'left'; yield from strike(7); yield from me.run(f.x + 4, 104, 2.6); me.dir = 'up'; f.dir = 'down'; c.go(delay(4, me.roll('right', 34))); yield from strike(9); yield from wait(2)
    f.dir = 'right'; yield from me.run(f.x + 32, 76, 2.8); me.dir = 'left'; yield from wait(2); yield from cut(); yield from cut(); x = f.x
    c.go(fall(('board', x + 62, 98, 40), ('arm', x - 40, 66, 60), ('leg', x + 34, 62, 34))); yield from until(lambda: len(loose) == 3 and pile['k'] == 1); board, arm, leg = loose
    yield from tread(leg); yield from tread(board); yield from me.run(x + 14, 96, 3.2); yield from tread(arm, 3.2)
    me.dir = 'right'; yield from me.stand(6); f.dir = 'left'; yield from rise(); f.calm = 5
    for i in range(18): f.lift = abs(math.sin(i * .52)) * 4; f.x -= .7; c.dust(f.x, f.y, 4) if i % 6 == 5 else None; yield             # nothing left but one leg and his teeth: he hops at you
    f.lift = 0; c.go(delay(8, me.roll('down', 18))); yield from f.pose_for('wind', 9, shake=4); f.lean = .2; yield from f.lunge('hit', 6, -9, 0); f.pose = 'walk1'; me.dir = 'up'; yield from me.run(f.x + 25, 84, 2.8); me.dir = 'left'; f.dir = 'right'; yield from wait(3)
    s.smash(); yield from me.swing(reach=60); c.hit(f.x + 6, f.y, 18, 180, True, 18, 7); c.flash = 2; c.jolt = 6; q = f.cell(); f.hidden = True
    for px, mx, my in parts(q, 13, 6): c.pieces.append(Piece(px, f.x + mx, f.y + rnd.uniform(-3, 5), -my, -.9 + mx * .08 + rnd.uniform(-1.4, .8), rnd.uniform(-.3, .4), rnd.uniform(1.4, 3.4), .24, rnd.choice((.2, -.2, .3)), 90))
    c.burst('bone', f.x, f.y, 16, 34, 2.8, 180, 200, lift=1.8, shape='chip', rest=60, life=40); c.thud(f.x, f.y, .8); yield from me.stand(70)
c.run(play(), n=505); c.save(__file__); sheet(__file__, F)
