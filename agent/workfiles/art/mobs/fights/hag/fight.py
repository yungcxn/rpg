# fight.py: how she is beaten: looked at she is stone and a blade only glints; look away and her candle burns: at each flicker she is
# a step nearer, a crack each; turn round before the claw falls, and at the third crack turn into her lunge: stone in the leap, break her
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.join(HERE, '..'), HERE]
from moves import *
import draw
F = draw.load()
if F['_count'][0] > 24: sys.exit('over 24 body frames')
STONE = {'W': 'y', 's': 'b', 'e': 'b', 'o': 'n', 'u': 'n', 'r': 'n', 'w': 'n', 'i': 'b', 'g': 'n', 'l': 'b'}
WICK = {**{('walk1', w): q for w, q in draw.WICK.items()}, ('walk2', 'r'): (17, -24), ('walk2', 'd'): (0, -15), ('walk2', 'u'): (-14, -29), ('wind', 'r'): (11, -21), ('hit', 'r'): (12, -46), ('wind', 'd'): (0, -15), ('hit', 'd'): (0, -11), ('wind', 'u'): (-14, -29), ('hit', 'u'): (-14, -25)}
c = Show(208, 112, True, 9); me = c.hero(50, 82)
def wait(n):
    for _ in range(n): yield
def delay(n, g): yield from wait(n); yield from g
class Hag(Body):                                # k: how far the stone has climbed, 0 flesh, 1 all stone
    def __init__(s, *a): s.k, s.free, s.flame, s.dark = 1, False, 0, 0; super().__init__(*a); s.w = 13; s.cache = {}
    def way(s): return {'left': 'r', 'right': 'r', 'down': 'd', 'up': 'u'}[s.dir]
    def seen(s): a, b = WAY[me.dir]; dx, dy = s.x - me.x, s.y - me.y; d = dx * a + dy * b; return not s.free and d > 0 and d > abs(dx * b + dy * a) * .9
    def cell(s):
        s.calm = 7 if s.k <= 0 else 10 ** 9; q = super().cell()
        if s.k <= 0: return q
        line = min(y for _, y in q.px) * s.k; return Cell({p: STONE.get(v, v) if s.k >= 1 or p[1] > line else v for p, v in q.px.items()})
    def wick(s): x, y = WICK[s.pose, s.way()]; return x * (-1 if s.dir == 'left' else 1), y
    def tick(s):
        super().tick(); was = s.k; s.k = min(1, s.k + .34) if s.seen() else max(0, s.k - .25); s.dark -= 1
        if s.hidden: return
        if was < 1 <= s.k: c.burst('stone', s.x, s.y + 1, 14, 9, 1.4, lift=1.1, shape='flake', glow=False); s.shake = 0
        if was >= 1 > s.k: c.burst('stone', s.x, s.y + 1, 18, 14, 1.7, lift=1.4, shape='chip', rest=16, glow=False)
        if s.k <= 0 and s.dark <= 0 and c.t % 4 == 0: x, y = s.wick(); c.rise_('ember', s.x + x, s.y + 1, -y + 2, 1, 1, .8, 13, shape='dot')
f = Hag(c, F, 126, 76, 'left'); s = Sign(c, f)
c.each.append(lambda sc, t: setattr(s, 'over', 8 if f.dir == 'up' else 0))   # from behind her wreath stands over the hump
LIGHT = [Cell({(x, y): 'g' if (x * 3 + y * 5) % 11 < 2 else 'l' for x in range(-r, r + 1) for y in range(-r // 2, r // 2 + 1) if (d := math.hypot(x, y * 2.1) / r) < .72 or (d < 1 and (x + y) % 2 == 0)}, True) for r in (17, 19, 21)]
def candle(sc, t):                              # her light: a pool on the turf, a tongue that leans; out in a flicker, out in stone
    if f.hidden or f.k > 0 or f.dark > 0: return
    x, y = f.wick(); sc.flat(LIGHT[(t // 3 * 5 + t // 7) % 3], f.x + x * .7, f.y + (6 if f.dir == 'down' else -3 if f.dir == 'up' else 1)); d = (-1, 0, 1, 0)[t // 3 % 4]
    sc.put(Cell({(0, 0): 'W', (0, -1): 's', (1, -1): 's', (-1, -1): 'o', (d if d > 0 else 0, -2): 's', (0, -3): 'o', (d, -4): 'o'}, True), f.x + x, f.y + 1, lift=-y - 2, shadow=False, z=3)
c.each.append(candle)
def live(g):                                    # what she does stands still while he looks
    for _ in g:
        yield
        while f.k > 0: yield
def flicker(n=6): f.dark = n; x, y = f.wick(); c.burst('smoke', f.x + x, f.y + 1, -y + 2, 3, .4, lift=.8, g=0, life=14, shape='flake', glow=False)
def creep(far=13, crack=True):                  # the light goes out, and when it burns again she is nearer
    f.face(me); yield from live(wait(5)); flicker(6); yield from live(wait(2)); d = math.hypot(me.x - f.x, me.y - f.y); x, y = f.x, f.y; f.pose = 'walk2'
    for i in range(4): k = out((i + 1) / 4); f.x, f.y = x + (me.x - x) / d * far * k, y + (me.y - y) / d * far * k; c.ghost(f, 'n', 9) if i % 2 == 0 else None; yield
    c.dust(f.x, f.y, 5, 1 if f.x > x else -1); f.pose = 'walk1'; x, y = f.wick(); c.rise_('ember', f.x + x, f.y + 1, -y + 2, 7, 2, 1.1, 18, shape='dot'); c.jolt = max(c.jolt, 1)
    if crack: s.step()
def raise_(n): f.pose = 'wind'; f.lean = -.05; yield from live(f.pose_for('wind', n, shake=3))
def claws(a0, a1, r, cy, flat=.8):              # what the nails leave in the air: four thin lines
    px = {}
    for i in range(120):
        t = i / 119; a = math.radians(a0 + (a1 - a0) * t)
        for j in range(4):
            if t > .12 * j and t < 1 - .05 * j: q = r - j * 4; px[round(math.cos(a) * q), round(cy + math.sin(a) * q * flat)] = 'W' if t > .45 else 'y'
    return Cell(ink(px), True)
def look(way): me.dir = way
def cut(flip=False):
    def on(q): s.hit(True); s.drop(); a, b = WAY[me.dir]; c.hit(q.x - a * 9, q.y + 1 - b * 4, 14, 0 if a > 0 else 180, True, 11, 3); c.burst('stone', q.x - a * 8, q.y + 1, 12, 5, 1.3, lift=1, shape='flake', glow=False); me.push = (-a * 1.2, -b * 1.2, 4)
    yield from me.swing(f, reach=60, on=on)
def play():
    yield from me.walk(f.x - 27, 80, 2.2); yield from me.stand(6); yield from cut(); yield from wait(2); yield from cut(); yield from me.stand(6)                  # looked at: a statue
    look('left'); c.go(me.walk(34, 82, 1.35)); yield from until(lambda: me.x < 82); yield from creep(14); yield from until(lambda: me.x < 52); yield from creep(14); yield from until(lambda: me.act == 'idle'); yield from raise_(9)              # his back too long
    f.pose = 'hit'; q = claws(-100, 40, 34, -16); fx(c, [q, Cell({p: v for p, v in q.px.items() if v == 'W'}, True)], 0, 0, 0, 2, 4, True, f); x = f.x; g = f.lunge('hit', 4, me.x + 35 - x, 2); yield from g
    c.scripts[:] = [g for g in c.scripts if getattr(g, '__name__', '') != 'walk']; me.act = 'idle'; me.hurt(f, 15); s.drop(0); c.stop = 4; c.jolt = 5; c.burst('blood', me.x, me.y, 13, 13, 2.7, 180, 90); yield from wait(8); f.pose = 'walk1'; look('right'); yield from me.stand(6)
    yield from side(); yield from below(); yield from above(); yield from last()
def side():                                     # 1: past her and on, his back to her
    yield from me.roll('down', 26); yield from me.run(f.x + 26, 108, 3.2); yield from me.run(f.x + 54, 82, 3); look('right'); yield from until(lambda: f.k <= 0); yield from me.stand(3); yield from creep(15); yield from raise_(9); look('left'); yield from me.stand(10)
def below():                                    # 2: she stands over him, he looks at us
    yield from me.run(f.x + 36, 100, 2.8); f.pose = 'walk1'; c.go(up_to(f.x, 58)); yield from me.run(f.x + 2, 106, 2.6); look('down'); yield from until(lambda: f.k <= 0 and abs(f.y - 58) < 1); yield from me.stand(3); yield from creep(11); yield from raise_(9); look('up'); yield from me.stand(10)
def up_to(x, y): yield from live(f.walk(x, y, 1.6, turn=False)); f.face(me)
def above():                                    # 3: round behind her, he looks away up the picture
    yield from me.roll('right', 44); f.pose = 'walk1'; c.go(up_to(f.x, 98)); yield from me.run(f.x + 40, 60, 3.2); yield from me.run(f.x + 1, 36, 3.2); look('up'); yield from until(lambda: f.k <= 0 and abs(f.y - 98) < 1); f.face(me); yield from me.stand(2); yield from creep(8); yield from raise_(9); look('down'); yield from me.stand(10)
def last():                                     # hot: she can not wait any more; round into the leap
    look('left'); f.pose = 'walk1'; yield from me.run(f.x - 42, 46, 3.2); yield from me.run(f.x - 66, 82, 3.2); look('left'); f.dir = 'left'; yield from until(lambda: f.k <= 0); c.go(up_to(f.x, 80)); yield from until(lambda: abs(f.y - 80) < 1); yield from me.stand(2); yield from creep(6, False); yield from raise_(9)
    f.pose = 'hit'; x = f.x; q = claws(-100, 40, 34, -16); fx(c, [q], 0, 0, 0, 2, 4, True, f); n = 0
    while f.x > me.x + 50: f.x -= 3.6; n += 1; c.ghost(f, 'n', 6) if n % 2 else None; yield
    look('right'); s.smash(); c.stop = 6; c.flash = 1
    for i in range(7): f.x -= 1.1 * (1 - i / 7); c.burst('dirt', f.x - 14, f.y + 1, 1, 2, 1.4, 180, 90, lift=1.1, shape='flake', glow=False); yield                # stone, she still slides
    yield from me.stand(9); f.free = False; done = []
    def on(q): done.append(1); c.hit(f.x - 25, f.y + 1, 12, 0, True, 20, 8); c.flash = 2; c.jolt = 8
    yield from until_cut(on, done)
    x, y = f.x, f.y; wx, wy = f.wick(); shatter(c, f, 20, 1.5, None, 1.7, 100, way=1.5); c.burst('stone', x, y, 14, 30, 2.7, lift=1.9, shape='chip', rest=70, life=40); c.thud(x, y, 1.4); c.go(veil(x + 6, y)); c.go(stub(x + wx - 4, y + 12, -wy)); yield from me.stand(68)
def until_cut(on, done):
    g = me.swing(f, reach=60, on=on)
    while not done: next(g); yield
    c.go(g)
def veil(x0, y):                                # it comes down slowly, last of her
    px = {(x, v): 'W' if (x * 2 + v) % 7 else 'y' for x in range(-9, 10) for v in range(-5, 4) if abs(x) < 9 - abs(v) * .8 - (x + v) % 3}; n = 56; at = [0, 0, None]; c.each.append(lambda sc, t: sc.put(at[2], at[0] + 6, y + 9, lift=at[1] + 4, shadow=at[1] < 20, z=2) if at[2] else None)
    for i in range(n): k = i / (n - 1); a = math.sin(i * .15); at[:] = [x0 + a * 11 * (1 - k * .6) - i * .1, 46 * (1 - k), ground_(squash(bend(Cell(ink(px)), .55 * a * (1 - k)), 1 + .2 * k, 1 - .45 * k))]; yield
def stub(x, y, up):                             # the candle falls out of the stone hand, burns on in the grass, goes out
    p = Piece(ink({(0, 0): 'W', (1, 0): 's', (0, 1): 'W', (1, 1): 's', (0, 2): 'W', (1, 2): 's', (0, -1): 'k'}), x, y, up, -.2, .15, 1.2, .24, .2, 400, .3, z=3); c.pieces.append(p); life = {'n': 0}
    def d(sc, t):
        n = life['n']
        if n < 48 or (n < 56 and n % 4 < 2): r = LIGHT[0] if n < 30 else Cell({q: v for q, v in LIGHT[0].px.items() if math.hypot(q[0], q[1] * 2) < 17 - (n - 30) * .4}, True); sc.flat(r, p.x, p.y + 1); sc.put(Cell({(0, 0): 's', (0, -1): 'o' if t % 4 < 2 else 's', (t // 3 % 2, -2): 'o'}, True), p.x + 2, p.y + 1, lift=p.up + 3, shadow=False, z=5)
    c.each.append(d)
    for i in range(56): life['n'] = i; yield
    life['n'] = 99; [c.rise_('smoke', p.x + 2, p.y + 1, 5, 1, 1, .6, 30, shape='flake', glow=False) for _ in range(5)]
c.run(play(), n=520); c.save(__file__); sheet(__file__, F)
print('script ends ok' if not c.scripts else [getattr(g, '__name__', g) for g in c.scripts])
