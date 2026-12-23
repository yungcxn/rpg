# fight.py: how they are beaten: the scarred one lifts his head and calls, and the wolf at your back leaps; stand so that he is
# behind the leap, step aside, it flies into its own leader; after three he comes himself: meet his leap, without him the rest run
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.join(HERE, '..'), HERE]
from moves import *
import draw
F = draw.load()
if F['_count'][0] > 24: sys.exit('over 24 body frames')
S = draw.scarred(F); c = Show(208, 112, False, 7); me = c.hero(96, 72, 'right')
class Wolf(Body):
    def __init__(w, F, x, y, d): super().__init__(c, F, x, y, d); w.busy = False; w.per = 4; w.w = 10
f, a, b = Wolf(S, 156, 66, 'left'), Wolf(F, 186, 96, 'left'), Wolf(F, 20, 50, 'right'); s = Sign(c, f)
def wait(n):
    for _ in range(n): yield
def delay(n, g): yield from wait(n); yield from g
def call(n=16):                                 # the tell: his head goes up, rings off his muzzle; all look at you
    f.face(me); f.pose = 'call'; x, y, up, t0, w = f.x + (12 if f.dir == 'right' else -12 if f.dir == 'left' else 0), f.y, 27, c.t, f.dir
    def rings(sc, t):
        k = t - t0
        if 0 <= k < n:
            for r in (k % 9 + 2, k % 9 + 11): sc.put(Cell({(round(math.cos(math.radians(q)) * r * 1.2), round(-math.sin(math.radians(q)) * r)): 'W' if r < 11 else 'y' for q in range(35, 146, 5 if r < 11 else 9)}, True), x, y, lift=up, shadow=False, z=5)
    c.each.append(rings); yield from wait(n); f.pose = 'walk1'
def leap(w, tx, ty, hit=None, n=13, wind=13):       # crouch, then the jump along the line; hit: the leader stands in it
    if hit: tx, ty = hit.x, hit.y
    w.dir = ('right' if tx > w.x else 'left') if abs(tx - w.x) > abs(ty - w.y) else ('down' if ty > w.y else 'up'); p, q = WAY[w.dir]; w.pose = 'wind'
    for i in range(wind): w.shake = i > wait_shake; c.burst('dirt', w.x - p * 10, w.y - q * 5, 1, 1, 1.3, 180 if p > 0 else 0, 60, lift=1, shape='chip', rest=14, glow=False) if i % 4 == 0 else None; yield
    w.shake = 0; w.pose = 'hit'; c.dust(w.x - p * 8, w.y, 8, -p or 1); x0, y0 = w.x, w.y
    if hit: tx, ty = hit.x - p * 17, hit.y - q * 9
    for i in range(n): k = (i + 1) / n; w.x, w.y, w.lift = x0 + (tx - x0) * k, y0 + (ty - y0) * k, 56 * k * (1 - k) + (4 * k if hit else 0); c.ghost(w, 'n', 5) if i % 3 == 1 else None; yield
    if not hit: w.lift = 0; c.dust(w.x, w.y, 6); c.burst('turf', w.x, w.y, 1, 6, 1.5, lift=1.3, shape='leaf', rest=18, glow=False); w.pose = 'walk1'; return
    c.hit(hit.x - p * 8, hit.y + 1, 13, {'right': 0, 'left': 180, 'down': 90, 'up': 270}[w.dir], False, 18, 6); c.jolt = 6; s.step(); hit.flash = 2; hit.pose = 'wind'; c.burst('turf', hit.x, hit.y, 1, 10, 1.9, lift=1.6, shape='leaf', rest=24, glow=False); xf, yf, xw, yw = hit.x, hit.y, w.x, w.y; w.pose = 'roll' if p else 'hit'
    for i in range(12): u = out((i + 1) / 12); hit.x, hit.y = xf + p * 10 * u, yf + q * 6 * u; w.x, w.y, w.lift = xw - p * 14 * u, yw - q * 8 * u, 5 * (1 - u) + 40 * u * (1 - u); yield
    w.lift = 0; hit.face(w); hit.pose = 'wind'; w.pose = 'wind'; yield from wait(3); g, h = WAY[hit.dir]; hit.lean = .2; yield from hit.lunge('hit', 5, g * 5, h * 3); c.burst('blood', w.x, w.y, 9, 5, 1.6, 0 if g > 0 else 180, 90, lift=1); yield from wait(3); hit.pose = 'walk1'; w.pose = 'walk1'      # he bites it off him
wait_shake = 7
def play():
    yield from par(f.walk(148, 70, 1.4), b.walk(34, 64, 1.4), a.walk(178, 92, 1.2)); f.face(me)
    yield from call(); c.go(leap(b, me.x - 4, me.y, None, 10)); yield from wait(8); me.dir = 'left'; yield from wait(14)                       # the first one lands: he looked at the leader
    me.hurt(b, 14); c.stop = 3; c.jolt = 4; c.burst('blood', me.x, me.y, 12, 10, 2.4, 0, 90); b.dir = 'right'; yield from wait(8); c.go(b.walk(30, 74, 2.4)); yield from wait(4)
    me.dir = 'right'; yield from me.run(f.x - 24, 72, 2.8); yield from plain(); f.dir = 'left'; yield from f.lunge('hit', 6, -8, 0); f.pose = 'walk1'; c.go(me.roll('left', 40)); yield from wait(12)   # cutting him: only the glint
    me.dir = 'right'; me.y = 74; yield from par(f.walk(146, 74, 1.4, turn=False), b.walk(26, 74, 1.4), me.walk(98, 74, 1)); f.dir = 'left'; me.dir = 'right'
    yield from call(); c.go(delay(16, me.roll('down', 26))); yield from leap(b, 0, 74, f); me.dir = 'right'                                     # from the side
    c.go(b.walk(36, 60, 2)); c.go(a.walk(134, 104, 1.8)); yield from f.walk(132, 42, 1.8); f.dir = 'down'; yield from me.run(132, 72, 2.8); me.dir = 'up'; a.dir = 'up'; yield from wait(3)
    yield from call(); c.go(delay(15, me.roll('left', 34))); yield from leap(a, 132, 30, f, 10)                                                # from below, up the picture
    c.go(a.walk(180, 84, 2)); c.go(b.walk(98, 34, 2.2)); yield from me.run(104, 66, 2.8); me.dir = 'down'; yield from f.walk(100, 94, 2.2); f.dir = 'up'; b.dir = 'down'; yield from wait(4)
    yield from call(); c.go(delay(15, me.roll('right', 34))); yield from leap(b, 100, 110, f, 10)                                               # from above, down
    c.go(b.walk(26, 56, 2.2)); c.go(a.walk(186, 62, 1.6)); c.go(me.run(150, 80, 2.4)); yield from f.walk(84, 82, 1.8); yield from wait(4); me.dir = 'left'; f.dir = 'right'; a.dir = 'left'; b.dir = 'right'
    f.pose = 'wind'
    for i in range(17): f.shake = i > 8; c.rise_('smoke', f.x + 16, f.y + 1, 8, 1, 2, .5, 14, shape='flake') if i % 3 == 0 else None; yield
    f.shake = 0; f.pose = 'hit'; x0, y0 = f.x, f.y; s.smash(); c.go(me.thrust(reach=90))
    for i in range(8): k = (i + 1) / 8; f.x, f.y, f.lift = x0 + (me.x - 24 - x0) * k, y0 + (me.y - y0) * k, 56 * k * (1 - k) + 7 * k; c.ghost(f, 'n', 5) if i % 2 else None; yield
    c.hit(f.x + 10, f.y + 1, 16, 180, False, 26, 9); c.flash = 2; c.jolt = 7; yield; xf = f.x; f.pose = 'dead'; f.held = True
    for i in range(10): u = out((i + 1) / 10); f.x = xf - 16 * u; f.lift = 7 * (1 - u) + 14 * u * (1 - u); yield
    f.lift = 0; c.thud(f.x - 4, f.y, 1); c.burst('blood', f.x, f.y, 8, 14, 2.4, 180, 140, lift=1.4); yield from wait(12); c.pool(f.x - 6, f.y, 10)
    for w, x in ((a, 240), (b, -40)): c.go(flee(w, x))
    yield from me.stand(60)
def plain():
    def on(q): q.flash = 2; s.hit(True); s.drop(0); c.hit(q.x - 7, q.y + 1, 12, 0, False, 8, 2)
    yield from me.swing(f, reach=60, on=on)
def par(*gs):
    gs = list(gs)
    while gs:
        for g in list(gs):
            try: next(g)
            except StopIteration: gs.remove(g)
        yield
def flee(w, x):
    w.dir = 'right' if x > w.x else 'left'; yield from w.pose_for('wind', 8)
    while abs(w.x - x) > 4: w.x += 3 if x > w.x else -3; w.lift = abs(math.sin(w.x * .16)) * 5; w.pose = 'walk1' if int(w.x) // 9 % 2 else 'hit'; c.burst('turf', w.x, w.y, 1, 1, 1.4, lift=1.3, shape='leaf', rest=14, glow=False); yield
    w.hidden = True
c.run(play(), n=525); c.save(__file__); sheet(__file__, F)
