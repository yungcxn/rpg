# fight.py: how he is beaten: in his own cloud every cut closes again, he breathes it; get him out of it and he chokes:
# beaten out of it, lured away from it, the case struck shut before it comes; then he lies on the land like any fish
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.join(HERE, '..'), HERE]
from moves import *
import draw
F = draw.load()
if F['_count'][0] > 24: sys.exit('over 24 body frames')
c = Show(208, 112, False, 11); c.sc.sky = 16; me = c.hero(28, 84); rnd = random.Random(4)
def wait(n):
    for _ in range(n): yield
def delay(n, g): yield from wait(n); yield from g
LIGHT = ({}, {'W': 's', 's': 'o', 'o': 'u'}, {'W': 'o', 's': 'u', 'o': 'w'}, {'W': 'u', 's': 'w', 'o': 'n'}, {'W': 'b', 's': 'n', 'o': 'n'})
AIR = ({}, {'b': 'p'}, {'b': 'i', 'n': 'p'}, {'b': 'n'})
class Angler(Body):
    def __init__(s, *a): s.dim = s.air = s.arch = s.turn = 0; s.sy = 1; s.calm = 12; super().__init__(*a); s.w = 14; s.per = 6
    def cell(s):
        n = s.pose if s.pose in F else f"{s.pose}_{ {'left': 'r', 'right': 'r'}.get(s.dir, s.dir[0]) }"; a, b = F['_lamp'][n]; skin = F['_skin'][n]; light, air = LIGHT[s.dim], AIR[s.air]
        px = {q: light.get(v, v) if abs(q[0] - a) + abs(q[1] - b) < 5 and v in 'Wso' else air.get(v, v) if q in skin else v for q, v in F[n].px.items()}
        px[a, b] = '*'; q = Cell(px)                                                       # the lamp's middle goes through every bend
        if s.pose == 'walk1' and not s.push[2] > 0: q = breathe(q, s.c.t, s.calm)
        if s.sy != 1: q = squash(q, 1, s.sy)
        if s.arch: q = ground_(Cell({(x, y - round(s.arch * ((x / 30) ** 2 if s.arch > 0 else (x / 30) ** 2 - 1))): v for (x, y), v in q.px.items()}))
        k = s.lean * (-1 if s.dir == 'left' else 1); q = bend(q, k) if abs(k) > .02 else q
        if s.turn: q = ground_(rot(q, s.turn))
        px = {(x, y + 7): v for (x, y), v in q.px.items()} if n[:3] == 'lie' and not s.turn else dict(q.px); at = next((p for p, v in px.items() if v == '*'), None)
        px = {q: light.get('W', 'W') if v == '*' else v for q, v in px.items()}
        if at:
            r = 4 + s.c.t // 5 % 2
            if s.dim < 2: [px.setdefault((at[0] + x, at[1] + y), 's' if s.dim else 'W') for x, y in ((r, 0), (-r, 0), (0, r), (0, -r), *(((3, 3), (-3, 3), (3, -3), (-3, -3)) if r == 4 and not s.dim else ()))]
        return Cell(px).flip() if s.dir == 'left' else Cell(px)
f = Angler(c, F, 132, 72, 'left'); s = Sign(c, f)
class Fog:                                      # his air: billows behind who stands in it, a low roll before his knees; the wind has it
    def __init__(g, x, y, r=32, wind=-.1): g.x, g.y, g.r, g.wind, g.k, g.aim, g.born = x, y, r, wind, 0, 1, c.t; c.each.append(g.draw)
    def has(g, a): return g.k > .3 and abs(a.x - g.x) < g.r and abs(a.y - g.y) < g.r * .42
    def lump(g, sc, some, y, z, t):              # one body of gas: its upper rim lit, its underside dark, a curl of light in each billow
        body, curl = set(), set()
        for u, up, r, i in some:
            r *= g.k * (1 + .12 * math.sin(t * .11 + i * 1.9)); a = round(u * g.r * (.4 + .6 * g.k) + 3 * math.sin(t * .05 + i * 1.3)); b = round(-up * (.3 + .7 * g.k) + 2 * math.sin(t * .07 + i * 2.3))
            if r < 1.4: continue
            for X in range(-13, 14):
                for Y in range(-11, 12):
                    d = X * X + Y * Y * 1.4
                    if d <= r * r: body.add((a + X, b + Y))
                    if i % 2 and (r - 4) ** 2 < d <= (r - 3) ** 2 and X < 1 and Y < 1: curl.add((a + X, b + Y))
        body |= {(x + d, y) for x, y in body for d in (1, 2) if g.r > 20 and (x + 3, y) in body or g.r > 20 and (x + 4, y) in body}; body = {q for q in body if q[1] <= 2}; px = {}
        for x, y_ in body: px[x, y_] = 'i' if (x - 1, y_ - 1) not in body or (x, y_ - 2) not in body else 'n' if (x + 1, y_ + 2) not in body or (x + 2, y_ + 1) not in body else 'i' if (x, y_) in curl else 'p'
        if px: sc.put(Cell(ink(px)), g.x, y, shadow=False, z=z)
    def draw(g, sc, t):
        g.k += (g.aim - g.k) * .09; g.x += g.wind
        if g.k < .12 and not g.aim: return
        far = [(-.92, 4, 6, 1), (-.62, 9, 9, 2), (-.3, 17, 11, 3), (.05, 24, 11, 4), (.4, 18, 11, 5), (.7, 10, 9, 6), (.98, 5, 6, 7), (-.15, 8, 11, 8), (.3, 6, 10, 9), (-.45, 27, 5, 10), (.55, 30, 4, 11)]
        near = [(-.98, 3, 4.5, 2), (-.74, 5, 7, 3), (-.46, 6, 8, 4), (-.16, 5, 8.5, 5), (.16, 6, 8.5, 6), (.46, 6, 8, 7), (.74, 5, 7, 8), (1, 2, 4.5, 9)]
        n = g.r / 32; g.lump(sc, [(u, up * n, r * n, i) for u, up, r, i in far], g.y - 3, 0, t); g.lump(sc, [(u, up * n, r * n, i) for u, up, r, i in near], g.y + 9, 0, t)
        if t % 5 == 0 and g.aim: c.rise_('poison', g.x + rnd.uniform(-g.r, g.r) * .8, g.y + rnd.uniform(-8, 8), 14, 1, 6, .7, 22, shape='dot')
    def gone(g): g.aim = 0
fogs = []
def mouth(): return f.x + {'left': -10, 'right': 10}.get(f.dir, 0), f.y + 1
def lungs(sc, t):                               # in it he drinks it in; out of it white air goes out of him and none comes back
    if f.pose in ('lie1', 'lie2') or f.hidden: return
    if any(g.has(f) for g in fogs):
        f.air = f.dim = 0
        if t % 3 == 0: x, y = mouth(); a = rnd.uniform(0, 6.3); c.bit(x + math.cos(a) * 22, y, 32 + math.sin(a) * 12, -math.cos(a) * 1.9, 0, -math.sin(a) * 1.1, 0, 11, 'ipi', shape='dot')
    if any(g.has(me) for g in fogs) and me.solid and t % 4 == 0: c.rise_('poison', me.x, me.y, 17, 1, 5, .8, 18, shape='flake')
c.each.append(lungs)
sick = [0, 0]                                   # the poison goes on into him: the outline picked for a poisoned body, bubbles, drips; it wears off outside
def sicken(sc, t):
    inside = any(g.has(me) for g in fogs); sick[0] = sick[0] + 1 if inside else 0; sick[1] = 70 if sick[0] > 9 else sick[1] - 1
    if sick[1] <= 0 or me.hidden: return
    if t % 6 == 0: c.rise_('poison', me.x, me.y + 1, 17, 1, 5, .7, 16, shape='dot'); c.bit(me.x + rnd.uniform(-5, 5), me.y + 1, rnd.uniform(6, 14), 0, 0, 0, .12, 14, 'ipp', shape='dot')
    if sick[1] < 18 and t % 4 < 2: return
    q = me.cell(); tone = 'ip' if inside else 'pi'
    sc.put(Cell({p: tone[(p[1] + t // 3) % 9 == 0] for p, v in q.px.items() if any((p[0] + a, p[1] + b) not in q.px for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))}), me.x, me.y, lift=me.lift, shadow=False, z=.5)
c.each.append(sicken)
def opens(x, y, n=9, after=16, **k):                      # the lid, a breath of time, the cloud
    f.pose = 'open'; yield from wait(n); g = Fog(x, y, **k); fogs.append(g); c.burst('poison', x, y, 14, 18, 2.6, lift=1.8); c.jolt = 2; yield from wait(after); f.pose = 'walk1'
def cut(push=0, glint=True, **k):
    def on(q): q.flash = 2; s.hit(glint); s.drop(s.k) if glint else setattr(s, 'hard', False); d = 1 if q.x > me.x else -1; c.hit(q.x - d * 8, q.y + 1, 17, 0 if d > 0 else 180, False, 9, 3); q.push = (d * push, 0, 8); q.lean = .16 * d * (-1 if q.dir == 'left' else 1) * (1 if q.dir == 'left' else 1)
    yield from me.swing(f, reach=50, on=on, **k)
def gasp(n=4): x, y = mouth(); c.burst('soul', x, y, 33, n, 1.3, {'left': 180, 'right': 0}.get(f.dir, 90), 80, lift=1.2, g=-.02, life=20, shape='flake')
def choke(n, crack=11, blow=None):              # the hands go to the collar, he turns the wrong colour, the light goes down
    f.pose = 'choke'; f.aim = 0; c.dust(f.x, f.y, 5)
    for i in range(n):
        f.air = 1 if i < 6 else 2 if i // 5 % 3 else 1; f.dim = 1 if i < 9 else 2; f.sy = 1 - .05 * abs(math.sin(i * .5)); f.lean = .07 * math.sin(i * .9); f.shake = i % 14 > 9
        if i % 9 == 2: gasp()
        if i == crack: s.step(); f.flash = 1; c.jolt = 3; c.stop = 2
        yield
    f.sy = 1; f.shake = 0; f.lean = 0
def bite(dx, dy, n=13, hits=False):
    f.aim = -.1; yield from f.pose_for('gape', n, shake=5); f.aim = 0; f.lean = .1; yield from f.lunge('bite', 4, dx, dy); x, y = f.x + (30 if dx > 0 else -30 if dx < 0 else 0), f.y + (10 if dy > 0 else 0); c.jolt = 4
    c.thud(x, y, .8) if not hits else None
    if hits: me.hurt(f, 15, False); c.stop = 5; c.jolt = 6; c.burst('blood', me.x, me.y, 12, 14, 2.6, 200, 140, lift=1.8)
    yield from wait(6)
def via(*way, speed=3, face=None):
    for x, y in way: yield from me.run(x, y, speed)
    me.dir = face or me.dir
def play():
    c.go(delay(4, me.walk(62, 82, 1.1))); yield from wait(4); yield from opens(124, 72, 7, 7)                                         # his air comes out of the case
    yield from me.run(98, 77, 3); me.dir = 'right'; yield from cut(); yield from cut(); c.go(me.stand(10)); yield from bite(-10, 1, 11, True)          # in the cloud: nothing holds, and he bites
    f.pose = 'walk1'; yield from me.roll('left', 26); me.dir = 'right'; yield from me.stand(6); yield from me.run(f.x - 27, 76, 3.4); me.dir = 'right'                                  # 1, from the side: blow by blow out of it
    for i in range(3): f.pose = 'walk2' if i % 2 else 'walk1'; c.dust(f.x, f.y, 5); yield from cut(5.6 - i * .3, False); (yield from me.run(f.x - 26, 76, 4)) if i < 2 else None; me.dir = 'right'
    fogs[0].wind = -.5; c.go(me.walk(f.x - 32, 82, 1.6)); yield from choke(24, 8)
    fogs[0].gone(); f.pose = 'walk1'; f.dir = 'down'; c.go(via((140, 94), speed=1.8, face='right')); yield from opens(f.x, f.y, 7, 8, wind=.08)                      # 2, from below: lured off, the cloud stays where it is
    c.go(me.walk(108, 94, 1.9, turn=False)); f.per = 4; yield from f.walk(112, 62, 2.6); f.dir = 'down'; me.dir = 'up'
    c.go(delay(9, me.roll('left', 40))); yield from bite(0, 18, 11); f.pose = 'walk1'; f.dir = 'right'; yield from wait(6); f.dir = 'down'; me.dir = 'right'
    c.go(delay(9, via((66, 46), (92, 32), (134, 32), (141, 54), speed=3.4, face='down'))); yield from choke(33, 9); fogs[1].gone(); f.air = f.dim = 1          # 3, from above: the lid struck shut
    f.dir = 'up'; f.pose = 'open'; yield from wait(5); c.burst('poison', f.x + 22, f.y, 18, 7, 1.2, lift=1.5); yield from until(lambda: me.act == 'idle'); box = [False]
    def shut(q): c.stop = 6; clang(c, f.x + 23, f.y + 2, 17, 90, 6); c.burst('poison', f.x + 22, f.y + 2, 14, 12, 2.6, lift=1); c.jolt = 6; f.pose = 'walk1'; box[0] = True
    c.each.append(lambda sc, t: sc.put(F['fx_case'], f.x + 22 + (t % 2 if t % 12 < 7 else 0), f.y + 1, lift=6, shadow=False) if box[0] else None)
    yield from me.swing(f, reach=60, act='chop', on=shut); me.dir = 'down'; f.shake = 1; yield from wait(7); f.shake = 0; box[0] = False; c.go(delay(12, via((156, 72), (f.x + 31, 84), face='left'))); yield from choke(20, 7)
    f.dir = 'right'; go = choke(99, 999)
    for _ in range(7): next(go); yield
    s.smash(); c.go(go); yield from me.swing(f, reach=60, act='chop', on=lambda q: c.hit(f.x + 5, f.y + 2, 22, 180, False, 22, 8)); go.close(); c.flash = 2; c.jolt = 7; yield from end()
def end():                                      # on the land: he throws himself after his last breath of cloud, lower each time; the wind takes it; the light goes last
    c.go(me.walk(f.x + 58, 90, 1.2, turn=False)); f.shake = 0; f.sy = 1; f.dir = 'right'; f.lean = 0; f.air = 2; f.dim = 0
    x0 = f.x - 91; t0 = c.t; c.each.append(lambda sc, t: sc.put(F['fx_case'], f0 - 14 + (x0 - f0 + 14) * min(1, (t - t0) / 16), 90, lift=4 * 26 * max(0, (t - t0) / 16 * (1 - (t - t0) / 16))) if t - t0 < 17 else sc.put(F['fx_open'], x0, 90)); f0 = f.x
    f.pose = 'lie1'
    for i in range(12): k = heavy((i + 1) / 12); f.turn = 90 * (1 - k); f.x = f0 - 13 - 14 * k; yield
    f.turn = 0; c.thud(f.x, f.y, 1.4); c.stop = 3; g = Fog(x0 + 4, 84, 13, -.02); yield from wait(6)
    for i in range(5):
        h, n = ((18, 11), (14, 10), (9, 8), (5, 7), (2, 6))[i]; f.arch = 0
        for j in range(3 if i < 3 else 5): f.arch = (1 + j) * h * .11; f.pose = 'lie2'; yield                                   # both ends up, then the snap
        c.burst('dirt', f.x, f.y, 1, 4, 1.8, lift=1.4, shape='chip', rest=20, glow=False); g.wind -= .09; f.air = 2 if i < 3 else 1
        for j in range(n): k = (j + 1) / n; f.lift = 4 * h * k * (1 - k); f.arch = -h * .55 * math.sin(k * math.pi); f.x -= .42 * h / n; f.pose = 'lie1'; yield
        f.lift = f.arch = 0; c.thud(f.x - 12, f.y, .9 - i * .16); c.dust(f.x + 14, f.y, 4); [c.bit(f.x - 6, f.y, 24, rnd.uniform(-.4, .4), 0, .9, 0, 16, 'soul', shape='flake') for _ in range(3)] if i < 5 else None; f.dim = min(1, i // 2); yield from wait((1, 2, 3, 5, 5)[i])
    g.gone(); f.air = 3
    for d, n in ((0, 7), (1, 5), (0, 5), (2, 6), (1, 3), (3, 6)): f.pose = 'lie1' if d == 0 else 'lie2'; f.dim = d; yield from wait(n)
    f.dim = 4; x = f.x + F['_lamp']['lie2'][0]; c.rise_('ash', x, f.y + 1, 7, 5, 2, .8, 34, shape='flake'); yield from me.stand(5)
c.run(play(), n=int(sys.argv[1]) if len(sys.argv) > 1 else 534); c.save(__file__); sheet(__file__, F)
