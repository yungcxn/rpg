# fight.py: how he is beaten: cut at him as he rides by and you only meet steel and horns; but he must rope you, and while the rope is
# taut it carries him as well: cut it then. Three ropes and he is out of the saddle; be at the bike before he crawls to it, and send it home
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.join(HERE, '..'), HERE]
from moves import *
import draw
HERE = os.path.dirname(os.path.abspath(__file__))
F = draw.load()
if F['_count'][0] > 24: sys.exit('over 24 body frames')
c = Show(208, 112, False, 12); me = c.hero(96, 88); f = Body(c, F, 172, 84, 'left'); s = Sign(c, f); f.w = 20; f.calm = 99; f.aim = 0
rope = {'on': None}; WAIST = 11; tracks = []; roll = [0.0]
def wait(n):
    for _ in range(n): yield
def delay(n, g): yield from wait(n); yield from g
def par(*gs):
    gs = list(gs)
    while gs:
        for g in list(gs):
            try: next(g)
            except StopIteration: gs.remove(g)
        if gs: yield
def side(q): return -1 if q.dir == 'left' else 1
# --- the rope: whirled over him, flying, round you, cut
def hand():                                     # the rope hand on the screen: x, height over his feet row
    w = 'r' if f.dir in ('left', 'right') else f.dir[0]; x, y = draw.HANDS.get(f'{f.pose}_{w}', (0, -30))
    if w == 'r': x = (x + round(-y * f.lean if abs(f.lean) > .02 else 0)) * side(f)
    return f.x + x, f.lift - y
def cord(px, x0, y0, x1, y1, sag=0, hum=0):     # two strands twisted, screen px
    n = max(1, round(math.hypot(x1 - x0, y1 - y0))); flat = abs(x1 - x0) > abs(y1 - y0)
    for i in range(n + 1):
        k = i / n; b = math.sin(k * math.pi); w = sag * b + hum * 2 * max(0, 1 - (c.t - rope.get('lit', -9)) / 5) * math.cos(c.t * 2.6) * b; a, d = (x0 + (x1 - x0) * k, y0 + (y1 - y0) * k + w) if flat or sag else (x0 + (x1 - x0) * k + w, y0 + (y1 - y0) * k)
        a, d = round(a), round(d); tw = i // 2 % 2; px[a, d] = 'W' if hum and (tw or c.t - rope.get('lit', -9) < 5) else 's'; px[(a, d + 1) if flat else (a + 1, d)] = 'o' if tw else 'u'
def hoop(px, x, y, rx, ry, spin=0):             # the open loop
    for i in range(48):
        a = i / 24 * math.pi; px[round(x + math.cos(a) * rx), round(y + math.sin(a) * ry)] = 'W' if (i + spin) % 24 < 5 else 's' if (i + spin) % 6 < 4 else 'o'
def draw_rope(sc, t):
    if rope['on'] is None or f.hidden: return
    hx, up = hand(); hy = f.y - up; row = max(f.y, me.y) + 2; px = {}
    if rope['on'] == 'whirl':
        a = rope['a']; r = rope['r']; x, y = f.x + (hx - f.x) * .35, hy - 9; hoop(px, x, y, r, r * .32, round(-a * 24 / math.pi)); cord(px, hx, hy, x + math.cos(a) * r, y + math.sin(a) * r * .32)
    elif rope['on'] == 'fly':
        k = rope['k']; x1, y1 = me.x, me.y - 22; x = rope['x'] + (x1 - rope['x']) * k; y = rope['y'] + (y1 - rope['y']) * k - 15 * math.sin(k * math.pi); hoop(px, x, y, 12 - 3 * k, 4, t * 3); cord(px, hx, hy, x + (4 if hx > x else -4), y, 5)
    else:
        w = 6 if rope['on'] == 'held' else 9 - 3 * rope['k']; y = me.y - me.lift - (WAIST if rope['on'] == 'held' else 22 - 11 * rope['k']); d = 1 if hx > me.x + 8 else -1 if hx < me.x - 8 else 0
        cord(px, hx, hy, me.x + d * w, y, rope['sag'], rope['hum'])
        for i in range(-round(w), round(w) + 1): b = round(2 * (1 - (i / w) ** 2)); px[round(me.x) + i, round(y) + b] = 's'; px[round(me.x) + i, round(y) + b + 1] = 'o'
    sc.put(Cell(ink({(a, b - round(row)): v for (a, b), v in px.items()}), True), 0, round(row), shadow=False, z=1)
c.each.append(draw_rope)
def whirl(n, r=12):                             # faster and wider: now it comes
    rope.update(on='whirl', a=0.0, r=3)
    for i in range(n): rope['a'] += .55 + .35 * i / n; rope['r'] = 3 + (r - 3) * ease(i / 9); yield
def fly(n=9):
    hx, up = hand(); rope.update(on='fly', x=hx, y=f.y - up - 9, k=0)
    for i in range(n): rope['k'] = (i + 1) / n; yield
    rope.update(on='drop', sag=9, hum=0, k=0)
    for i in range(4): rope['k'] = (i + 1) / 4; yield
    rope.update(on='held', sag=7); me.act, me.i = 'hurt', 0; me.solid = False; c.burst('splinter', me.x, me.y + 1, WAIST, 5, 1.1, lift=.6, life=10)
def taut(): rope.update(sag=0, hum=.8, lit=c.t); c.jolt = max(c.jolt, 3); c.stop = 2; me.act, me.i = 'hurt', 0; me.flash = 0; hx, up = hand(); c.burst('splinter', (hx + me.x) / 2, max(me.y, f.y) + 1, max(me.y, f.y) - (f.y - up + me.y - WAIST) / 2, 9, 1.6, lift=.5, life=12)
def heels(a, b):                                # your heels plough the turf
    way = math.degrees(math.atan2(-b, -a)) + 180; c.burst('dirt', me.x, me.y, 1, 2, 1.5, way, 80, lift=1.3, shape='chip', rest=22, glow=False); c.burst('turf', me.x, me.y, 1, 1, 1.3, way, 80, lift=1.2, shape='leaf', rest=14, glow=False)
    [tracks.append((me.x + j, me.y, c.t, 'w')) for j in (-3, 2)]
def sever(dir):                                 # your blade in the taut rope: it parts, his end whips home, the loop drops off you
    me.act = 'idle'; me.dir = dir; hum = rope['hum']; c.go(me.swing()); yield from until(lambda: me.i >= 1); hx, up = hand(); a, b = me.x, me.y - WAIST; d = math.hypot(hx - a, f.y - up - b); k = 15 / d; x, y = a + (hx - a) * k, b + (f.y - up - b) * k; row = max(me.y, f.y) + 2; way = math.degrees(math.atan2(f.y - up - b, hx - a)); rope['on'] = None; me.solid = True
    c.hit(x, row, row - y, way, True, 16, 6); c.burst('splinter', x, row, row - y, 16, 2.4, way, 200, lift=1, life=26, rest=30, glow=False); c.jolt = 5; s.step(); s.over = 8; t0 = c.t; f.pose = 'off'
    def whip(sc, t):
        k = (t - t0) / 12
        if k >= 1 or f.hidden: return
        hx, up = hand(); hy = f.y - up; px = {}; l = d * (1 - k) * .8 + 6; a = math.radians(way + 180 + 150 * out(k) * (1 if hx > me.x else -1)); u, v = hx, hy
        for i in range(round(l)): g = a + math.sin(i * .3 - t * .9) * .9 * (i / l); u += math.cos(g); v += math.sin(g); px[round(u), round(v)] = 's'; px.setdefault((round(u), round(v) + 1), 'o')
        r = f.y + 3; sc.put(Cell(ink({(p, q - round(r)): w for (p, q), w in px.items()}), True), 0, round(r), shadow=False, z=2)
    c.each.append(whip); lx, ly = me.x, me.y; px = {}; hoop(px, 0, 0, 7, 2); cord(px, 6, 0, 13, 2); loop = Cell(px)
    c.each.append(lambda sc, t: (sc.put(loop, lx, ly + 1, lift=max(0, WAIST - (t - t0) * 2), shadow=False, z=1) if t - t0 < 5 else sc.flat(loop, lx, ly + 1)) if t - t0 < 70 and not (t - t0 > 58 and t % 4 < 2) else None)
# --- the ride: tyres that turn, tracks that stay, dust, sparks from the pipe
def turning(sc, t):
    if tracks: now = [q for q in tracks if t - q[2] < (70 if q[3] == 'g' else 110)]; tracks[:] = now; sc.flat(Cell({(round(x), round(y)): v for x, y, u, v in now if (round(x) * 37 + round(y) * 23) % 53 > (t - u) * (.8 if v == 'g' else .45) + 9 * (v == 'g')}), 0, 0)
    for q in (f, bike):
        if q is None or q.hidden or abs(roll[0]) < .01: continue
        w = {'left': 'r', 'right': 'r'}.get(q.dir, q.dir[0]); a = roll[0]
        if getattr(q, 'turn', 0) or q.pose in ('turnd', 'turnu'): continue
        if w == 'r':
            m = draw.turn(*{'tow': (-9, (-14, -7)), 'off': (13, (16, -7))}.get(q.pose, (0, (0, 0)))); x, y = m(16, -7); px = {}
            for i in range(3): u = a + i * math.tau / 3; px[round((x + 5.4 * math.cos(u) - .5)), round(y + 5.4 * math.sin(u) - .5)] = 'n'; px[round((x + 4.6 * math.cos(u + .3) - .5)), round(y + 4.6 * math.sin(u + .3) - .5)] = 'n'
            for r in range(-2, 3): px[round(x + r * math.cos(a) - .5), round(y + r * math.sin(a) - .5)] = 'y' if r else 'W'
            k = q.lean if abs(q.lean) > .02 else 0; sc.put(Cell({((u + round(-v * k)) * side(q), v): z for (u, v), z in px.items()}), q.x, q.y, lift=q.lift, shadow=False, z=.5)
        else:
            px = {(u, v): 'k' for u in range(-2, 2) for v in range(-9, -1)}; o = int(a * 2) % 4
            for v in range(-9, -1): z = (v + (o if w == 'd' else -o)) % 4; px.update({(-2, v): 'b', (-1, v): 'n'} if z == 0 else {(0, v): 'n', (1, v): 'b'} if z == 2 else {})
            sc.put(Cell(px), q.x, q.y, lift=q.lift, shadow=False, z=.5)
c.each.append(turning)
def trail(q, v, hard=0):                        # what the back wheel throws behind
    a, b = WAY[q.dir]; x, y = q.x - a * 15, q.y - (5 if b > 0 else 0); back = {'right': 180, 'left': 0, 'down': 270, 'up': 90}[q.dir]
    if c.t % 4 == 0 or hard and c.t % 2: c.dust(x - a * 4, y, 5 + hard, -a or random.choice((-1, 1)))
    c.burst('dirt', x, y, 1, 1 + hard * 2, 1.3 + .3 * v, back, 60, lift=1.1 + .3 * hard, shape='chip', rest=12, glow=False)
    if c.t % 3 == 0: c.rise_('ember', q.x - a * 21, q.y, 5, 1, 1, .3, 9, shape='dot') if a else c.rise_('smoke', q.x + random.choice((-9, 9)), q.y, 5, 1, 1, .5, 12, shape='flake', glow=False)
    for i in range(math.ceil(v)): tracks.append((q.x - a * (14 + i), q.y - b * i, c.t, 'g'))
def ride(q, x, y, v, pose=None, dir=None, hard=0):
    if dir: q.dir = dir
    while math.hypot(x - q.x, y - q.y) > v:
        d = math.hypot(x - q.x, y - q.y); a, b = (x - q.x) / d * v, (y - q.y) / d * v; q.x += a; q.y += b; roll[0] += v * .24
        if q is f: f.pose = pose or ('walk1', 'walk2')[c.t // 3 % 2]
        q.lift = int(c.t % 4 < 2) if pose else 0; trail(q, v, hard); yield
    q.x, q.y, q.lift = x, y, 0
def idle(q, n, hot=0):                                 # the engine shakes him
    for i in range(n): q.lift = c.t // 2 % 2; trail(q, 2, 1) if hot else None; roll[0] += 1.2 if hot else 0; c.rise_('smoke', q.x - side(q) * 21, q.y, 5, 1, 1, .5, 14, shape='flake', glow=False) if c.t % 5 == 0 else None; yield
    q.lift = 0
def lamp(x, y, dir, n=18):                      # he is not in the picture yet: two beams from beyond the edge, dust, the ground trembles
    a, b = WAY[dir]; t0 = c.t
    def beam(sc, t):
        k = t - t0
        if not 0 <= k < n + 8: return
        l = 46 * ease((k + 2) / 12); px = {}
        for g in (-1, 1):
            for r in range(round(l)):
                w = 1.4 + r * .1
                if r > l * .72 and (r + g) % 4 > (0 if r > l * .88 else 1): continue
                if k > n and (r + k) % 3: continue
                for j in range(-round(w), round(w) + 1): u, v = r, g * (3 + r * .2) + j; px[(round(a * u + abs(b) * v), round(b * u + abs(a) * v * .6))] = 'W' if abs(j) < w * .4 and r < l * .6 else 's'
        sc.flat(Cell(px, True), x, y)
    c.each.append(beam)
    for i in range(n):
        if i % 4 == 0: c.dust(x + b * (i % 8 - 4) * 3 + a * 3, max(8, y + abs(a) * (i % 3 - 1) * 4), 6, a or (-1, 1)[i // 4 % 2]); c.jolt = max(c.jolt, 1)
        c.burst('dirt', x, max(2, y), 1, 1, 1.8, {'right': 0, 'left': 180, 'down': 90, 'up': 270}[dir], 70, lift=1.6, shape='chip', rest=10, glow=False); yield
bike = None
# --- the story
def flung(x, y, n=15, high=17):
    a, b = me.x, me.y; me.act, me.i = 'hurt', 0; me.solid = False
    for i in range(n): k = (i + 1) / n; me.x, me.y = a + (x - a) * k, b + (y - b) * k; me.lift = 4 * high * k * (1 - k); yield
    me.lift = 0; c.thud(me.x, me.y, .9)
    for i in range(6): me.x -= .5; me.lift = (2, 3, 2, 1, 0, 0)[i]; yield
    yield from wait(5); me.act = 'idle'; me.solid = True
def wrong():                                    # you stand and cut; he does not even look
    def on(q): s.hit(True); s.drop(0); clang(c, me.x + 14, me.y + 1, 18, 0, 4); me.push = (-1.5, 0, 5)
    me.dir = 'right'; yield from until(lambda: f.x < me.x + 50); c.go(me.swing(f, reach=60, on=on)); yield from until(lambda: f.x < me.x + 25); me.act = 'idle'; me.cut = None; me.hurt(f, 0); c.stop = 5; c.jolt = 7; c.burst('blood', me.x, me.y, 12, 14, 2.6, 180, 130, lift=1.7); yield from wait(1)
    yield from flung(66, 98)
def tow(dx, dy, mx, my, n, jerk=6):             # he pulls, you hold: both go, by jerks, and the rope sings
    x, y, u, v = f.x, f.y, me.x, me.y; f.pose = 'tow'
    for i in range(n):
        k = (i // jerk + out((i % jerk + 1) / jerk)) / (n / jerk); f.x, f.y = x + dx * k, y + dy * k; me.x, me.y = u + mx * k, v + my * k; roll[0] += .9; f.lift = int(c.t % 4 < 2); trail(f, 2, 1); heels(mx, my) if mx or my else None; me.lift = int(i % jerk == 0); yield
    f.lift = me.lift = 0
def skid(dx, dy, n=16):                         # nothing holds him back any more
    x, y = f.x, f.y
    for i in range(n):
        k = out((i + 1) / n); f.x, f.y = x + dx * k + (3 * math.sin(i * .9) * (1 - i / n) if dy else 0), y + dy * k; f.shake = i < 6; f.lift = (0, 2, 3, 3, 2, 1, 0)[i] if i < 7 else 0
        if i % 3 == 0: c.dust(f.x + random.choice((-8, 8)), f.y, 6, random.choice((-1, 1)))
        if i > 6: tracks.extend([(f.x - 14 * side(f) + j, f.y, c.t, 'w') for j in range(3)] if dx else [(f.x + j, f.y, c.t, 'w') for j in (-1, 0)])
        yield
    f.shake = 0; f.pose = 'walk1'; s.over = 0; c.jolt = 2
def first():                                    # from the side
    me.dir = 'left'; yield from lamp(0, 78, 'right', 11); c.go(whirl(23)); c.go(me.walk(82, 97, .7)); f.x, f.y = -30, 78; yield from ride(f, 48, 78, 3.5, 'swing', 'right'); f.pose = 'throw'; c.go(fly(9)); yield from ride(f, 118, 78, 3.3, 'throw'); me.dir = 'right'
    f.pose = 'tow'; rope['sag'] = 7; yield from ride(f, 136, 78, 3.3, 'tow'); taut(); yield from tow(24, 0, 24, -3, 15, 5); c.go(tow(5, 0, 5, 0, 3, 3)); yield from sever('right'); yield from skid(16, 0, 13); yield from idle(f, 4)
def second():                                   # he comes down at you
    c.go(me.run(118, 50, 2.5)); f.pose = 'turnu'; yield from ride(f, 186, 66, 2.6, 'turnu'); yield from ride(f, 186, -8, 5, None, 'up'); me.dir = 'up'
    c.go(dash()); yield from lamp(124, 0, 'down', 13); f.x, f.y = 124, -4; f.dir = 'down'; c.go(whirl(23)); yield from ride(f, 124, 70, 3.3, 'swing'); f.pose = 'tow'; c.go(fly(8)); yield from ride(f, 124, 88, 1.5, 'tow'); rope['sag'] = 2; me.dir = 'down'; yield from until(lambda: rope['on'] == 'held')
    taut(); yield from tow(0, 13, 8, 12, 15, 5); c.go(tow(0, 2, 1, 2, 3, 3)); yield from sever('down'); yield from skid(0, 4, 13); yield from idle(f, 4)
def dash(): yield from wait(9); yield from me.roll('left', 44); yield from me.run(72, 40, 2.4); me.dir = 'right'
def third():                                    # round you, and away: this time you do not give an inch
    c.go(behind()); f.dir = 'left'; yield from ride(f, 104, 108, 2.2, 'turnd'); yield from ride(f, 74, 106, 3.2); yield from ride(f, 60, 98, 2.6, 'turnu'); c.go(whirl(17)); yield from ride(f, 60, 84, .85, 'swing', 'up'); me.dir = 'left'; f.pose = 'tow'; c.go(fly(9)); yield from ride(f, 60, 76, .6, 'tow'); rope['sag'] = 2; yield from until(lambda: rope['on'] == 'held')
    taut(); x, y = f.x, f.y; u = me.x
    for i in range(20): roll[0] += 1.4; f.lift = c.t % 4 < 2; f.shake = i > 10; trail(f, 3, 1); me.x = u + 4 * math.sin(i * .5) * (1 - i / 60); f.x = x - me.x * .3 + u * .3; heels(-1, -1) if i % 4 == 0 else None; yield
    f.shake = 0; yield from sever('up'); yield from wait(3)
def behind(): yield from until(lambda: f.x < 104); yield from me.run(92, 33, 3); yield from me.run(114, 42, 3); yield from me.run(134, 62, 3); yield from me.run(110, 102, 3)
def off():                                      # the bike leaps out from under him
    global bike
    s.over = 14; f.lift = 0; yield; bike = Fig(c, F['bike_u'], f.x, f.y, 'up'); bike.pose = 'x'; bike.calm = False; g = Fig(c, F['fall'], f.x, f.y + 1, 'left'); g.calm = False; g.pose = 'x'; f.hidden = True; s.act = g; man[0] = g; c.go(ride(bike, 60, -12, 5, hard=1)); x, y = f.x, f.y; s.over = 8
    for i in range(14): k = (i + 1) / 14; g.x = x + 6 * k; g.y = y + 14 * k; g.lift = 24 * (1 - k) + 4 * 11 * k * (1 - k); g.turn = 25 * (1 - k); yield
    g.lift = g.turn = 0; c.thud(g.x, g.y, 1.5); c.burst('bone', g.x, g.y, 5, 6, 1.6, lift=1.6, shape='shard', rest=40, glow=False)
    for i in range(6): g.lift = (2, 4, 4, 3, 1, 0)[i]; yield
    c.dust(g.x, g.y, 5)
class Lie(Piece):                                # comes to rest flat
    def draw(s, sc):
        if s.down: s.spin = 0
        super().draw(sc)
man = [None]; streaks = Cell({(x + (y * 7) % 9, y): 'W' if y % 3 else 'y' for y in (-24, -19, -13, -8) for x in range(18)}, True)
def call():                                     # up on a knee: come here
    g = man[0]; yield from wait(3); g.dir = 'right'; g.base = F['call']; s.over = 16
    for i in range(16): g.lean = .09 * math.sin(i * .9); yield
    g.lean = 0
def crawl(x):
    g = man[0]; i = 0; s.over = 0
    while not going:
        g.base = F[('crawl1', 'crawl2')[i // 9 % 2]]
        if g.x < x and i % 9 < 5: g.x += .75; c.burst('dirt', g.x - 14, g.y, 1, 1, .8, 180, 60, lift=.8, shape='flake', rest=20, glow=False)
        i += 1; yield
going = []
def home():                                     # it comes when he calls; you are there first
    g = man[0]; b = bike; yield from until(lambda: g.base is F['call']); yield from wait(2); c.go(me.run(150, 106, 2.6)); yield from lamp(207, 90, 'left', 9); b.base = F['bike_r']; b.dir = 'left'; b.x, b.y = 236, 90; c.go(crawl(98)); c.go(there()); yield from ride(b, 164, 90, 4.4, 'x'); roll[0] = 0
    x = b.x
    for i in range(8): b.x = x - 12 * out((i + 1) / 8); b.turn = -7 * math.sin(i / 7 * math.pi); c.dust(b.x - 14, b.y, 6, -1) if i % 3 == 0 else None; tracks.append((b.x + 14, b.y, c.t, 'w')); yield
    b.turn = 0; c.go(shiver(b)); yield from until(lambda: ready); me.dir = 'left'; yield from wait(1)
    def on(q): clang(c, q.x + 20, q.y + 1, 12, 180, 5); going.append(1); c.burst('ember', q.x + 18, q.y + 1, 8, 14, 2.4, 0, 120, lift=1.4)
    yield from me.swing(b, reach=60, on=on, act='swing')
def there(): yield from wait(1); yield from me.run(184, 104, 2.6); yield from me.run(190, 94, 2.6); ready.append(1)
ready = []
def shiver(b):
    while not going: b.lift = c.t // 2 % 2; c.rise_('smoke', b.x + 21, b.y, 5, 1, 1, .5, 14, shape='flake', glow=False) if c.t % 5 == 0 else None; yield
    b.lift = 0
def end():
    g = man[0]; b = bike; yield from until(lambda: going); g.base = F['call']; s.over = 16
    for i in range(10): b.turn = 27 * ease((i + 1) / 7); roll[0] += 1.2; trail(b, 3, 1); c.smoke(b.x + 16, b.y, 7) if i % 5 == 0 else None; g.lean = -.012 * i; yield
    s.smash(); b.turn = 0
    while b.x > g.x + 22: b.x -= 6; b.turn = max(0, b.turn - 6); roll[0] += 1.4; trail(b, 5, 1); fx(c, [streaks], b.x + 30, b.y, 0, 3); yield
    x, y = g.x, g.y; c.flash = 2; c.stop = 9; c.jolt = 9; c.hit(x + 6, y + 2, 14, 180, True, 26, 9); g.lean = -.2; yield; g.hidden = True
    for n, dx, dy, up, vx, vy, vu, spin in (('fx_trunk', -2, 4, 18, .1, .13, 3.2, .2), ('fx_leg', -8, -6, 8, .1, -.62, 2.6, -.22), ('fx_leg', 8, 5, 8, -1.3, .22, 2.1, .25)): c.pieces.append(Lie(F[n].px, x + dx, y + dy, up, vx, vy, vu, .24, spin, 200, .18))
    for i, v in enumerate((-1.2, -.6, .2, .9, 1.4)): l = (6, 8, 7, 5, 6)[i]; c.pieces.append(Lie(ink({**{(j - l // 2, 0): 'W' for j in range(l)}, **{(j - l // 2, 1): 's' for j in range(1, l - 1)}, (-l // 2, -1): 'W', (l - 1 - l // 2, -1): 'W', (-l // 2, 1): 's', (l - 1 - l // 2, 1): 's'}), x + v * 4, y + (-6, 6, -7, 9, -4)[i], 16 + i * 2, v, (-.2, .25, -.15, .2, .05)[i], 2.4 + i % 3 * .6, .24, (.25, -.2, .3)[i % 3], 200, .18))
    c.burst('bone', x, y, 14, 26, 3.2, 180, 230, lift=2.3, shape='shard', rest=120, life=40, glow=False); c.burst('dirt', x, y, 2, 14, 2.4, lift=2, shape='chip', rest=40, glow=False); c.go(skull(x, y)); c.go(delay(8, me.walk(166, 95, 1))); arm[0] = 1; x1 = b.x
    for i in range(20):
        k = out((i + 1) / 20); b.x = x1 - (x1 - 40) * k; b.lift = (0, 3, 5, 4, 2, 0)[i] if i < 6 else 0; roll[0] += .9 * (1 - k); b.turn = -9 * math.sin(max(0, i - 12) / 11 * math.pi) if i > 12 else 0; trail(b, 3, int(i < 10)) if i < 16 else None
        if i > 10: tracks.append((b.x + 14, b.y, c.t, 'w'))
        yield
    b.turn = 0; c.jolt = 2; dead[0] = 1; b.base = Cell({q: 'k' if v == 'r' else v for q, v in F['bike_r'].px.items()})
    while c.t < LAST: c.rise_('smoke', b.x + random.choice((-2, 20)), b.y, 10, 1, 2, .5, 24, shape='flake', glow=False) if c.t % 6 == 0 and c.t < LAST - 30 else None; yield
LAST = 480; dead = [0]; arm = [0]
def limb_(sc, t):                               # his arm still has the horn
    if arm[0] and bike: k = .5 * math.sin(t * .5) * max(.0, 1 - dead[0] * 1) if not dead[0] else 0; sc.put(bend(F['fx_arm'], -k), bike.x - 21, bike.y + 1, lift=bike.lift + 26, shadow=False, z=1)
c.each.append(limb_)
def skull(x, y):                                # it rolls to a stop, and the hat finds it
    q = F['fx_skull']; hat = F['fx_hat']; low = Cell({(a, b + 5): v for (a, b), v in q.px.items()}); st = dict(x=x, up=30, a=0, hx=x, hu=40, on=False, eye=1); X = x + 34; blind = Cell({p: 'k' if v == 'r' else v for p, v in q.px.items()})
    def d(sc, t):
        sk = ground_(rot(low, st['a'])) if st['a'] else (q if st['eye'] else blind); sc.put(sk, st['x'], y + 5, lift=st['up'], z=2)
        sc.put(rot(hat, st['ha']) if st['ha'] else hat, st['hx'], y + 5, lift=st['hu'], z=3, shadow=False)
    st['ha'] = 0; c.each.append(d); n = 34
    for i in range(42):
        k = min(1, i / n); st['x'] = x + (X - x) * out(k * .9) / out(.9); st['up'] = 0 if k >= 1 else 30 * (1 - k * 2.5) + 60 * k if k < .4 else 14 * abs(math.sin((k - .4) / .3 * math.pi)) * (1 - k); st['up'] = max(0, st['up']); st['a'] = 0 if k >= 1 else round(720 * out(k) / 30) * 30 % 360
        j = min(1, i / 40); st['hx'] = x + (X - x) * ease(j) + 12 * math.sin(i * .19) * (1 - j); u = 40 + 26 * math.sin(min(1, j * 2.2) * math.pi / 2); st['hu'] = max(9, u - (u - 9) * ease((j - .25) / .75)); st['ha'] = 0 if j >= 1 else round(14 * math.cos(i * .19))
        yield
    c.dust(X, y + 5, 4); yield from wait(2); st['eye'] = 0
def play():
    c.go(wrong()); yield from idle(f, 7, 1); yield from ride(f, -30, 86, 4.6)
    yield from first(); yield from second(); yield from third(); yield from off(); c.go(home()); c.go(end()); yield from call()
c.run(play(), n=530); print('hearts', c.hearts, 'cracks', s.k, 'split', s.split, 't', c.t); c.save(__file__); sheet(__file__, F)
