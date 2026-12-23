# fight.py: how he is beaten: steel does nothing to him and in the open his three turns end in a short reel; stand before
# something that does not give way and step aside: the cleaver bites into it and he hangs on his own arm; three times, then
# the seams that hold him have had enough, and those he was sewn from go home
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.join(HERE, '..'), HERE]
from moves import *
import draw
F = draw.load()
if F['_count'][0] > 24: sys.exit('over 24 body frames')
c = Show(208, 112, False, 21); me = c.hero(122, 90); rnd = random.Random(6)
TREE, STONE, STUMP = [29, 84, 'fx_tree', 0], [94, 103, 'fx_stone', 0], [177, 66, 'fx_stump', 0]
TURN = (('spin_r', 0), ('spin_dr', 0), ('spin_d', 0), ('spin_dr', 1), ('spin_r', 1), ('spin_ur', 1), ('spin_u', 0), ('spin_ur', 0)); FACE = dict(right=0, down=2, left=4, up=6)
class Sack(Body):
    phase = left = None
    def cell(s):
        if s.phase is not None: n, m = TURN[round(s.phase) % 8]; q = s.F[n]; return q.flip() if m else q
        q = super().cell(); return q if s.left is None else Cell({p: v for p, v in q.px.items() if s.left.get(p)})
f = Sack(c, F, 192, 82, 'left'); s = Sign(c, f); f.w = 16; f.per = 7; f.calm = 11
def wait(n):
    for _ in range(n): yield
def delay(n, g): yield from wait(n); yield from g
def things(sc, t):                              # what stands on the meadow; struck, it shudders
    for q in (TREE, STONE, STUMP): k = t - q[3]; sc.put(bend(F[q[2]], .05 * math.sin(k * 1.5) * max(0, 1 - k / 16)) if q[3] and k < 16 and q is TREE else F[q[2]], q[0] + ((1, -1)[k % 2] if q[3] and k < 7 and q is not TREE else 0), q[1])
c.each.append(things)
def sweep(sc, t):                               # the blade's way through the air, half before him, half behind
    if f.phase is None: return
    a1 = f.phase * 45; near, far = {}, {}
    for i in range(150):
        k = i / 149; a = math.radians(a1 - 150 * (1 - k)); w = 9 * k ** 1.3
        for j in range(int(w * 2) + 1):
            r = 35 - j / 2; x, y = round(math.cos(a) * r), round(math.sin(a) * r * .78) - 21
            if k < .45 and (x + y) % 2: continue
            (near if math.sin(a) > 0 else far)[x, y] = 'W' if j < w * .7 else 'y' if j < w * 1.4 else 'b'
    for px, z in ((near, 3), (far, -4)): sc.put(Cell(px, True), f.x, f.y + z, lift=f.lift + z, shadow=False) if px else None
c.each.append(sweep)
def flies(sc, t):                               # they live in the sack; shaken awake they go round his head
    if f.pose != 'reel' or f.hidden or f.left is not None: return
    for i in range(6): a = t * .33 + i * 1.05; sc.put(Cell({(0, 0): 'k', (1, 0): 'k', (0, -1): 'W' if (t + i) % 4 < 2 else 'y', (1, -1): 'W' if (t + i) % 4 >= 2 else 'y'}, True), f.x - 2 + math.cos(a) * 15, f.y + (3 if math.sin(a) > 0 else -3), lift=36 + math.sin(a) * -5 + math.sin(a * 2 + i) * 2 + (3 if math.sin(a) > 0 else -3), shadow=False)
c.each.append(flies)
TRAIL = dict(right=(-31, -1), left=(31, -1), down=(-29, -11), up=(23, 3))
def sprint(x, y, speed=3.1, turn=True):         # the iron opens the turf behind him
    if turn: f.toward(x, y)
    n = 0; f.aim = .06; keep = f.feet, f.per; f.feet, f.per = ('run1', 'run2'), 4; was = None; long = math.hypot(x - f.x, y - f.y) > 20
    for _ in f.walk(x, y, speed, False):
        n += 1; f.lift = (0, 1, 2, 1)[n % 4]; u, v = TRAIL[f.dir]; u += f.x; v += f.y + (n * 7 % 5 == 0) - (n * 3 % 4 == 0); px = {}
        for k in range(9) if was and long else ():
            i, j = round((was[0] - u) * k / 8), round((was[1] - v) * k / 8); px[i, j] = 'k'; px.setdefault((i, j + 1), 'w'); px.setdefault((i + 1, j), 'w'); (n * 5 + k) % 4 or px.setdefault((i, j - 1), 'g'); (n * 3 + k) % 5 or px.setdefault((i + 1, j + 2), 'u')
        c.floor(Cell(px), u, v) if px else None; was = u, v
        c.burst('dirt', u, v, 2, 3, 1.6, 0 if f.dir == 'left' else 180 if f.dir == 'right' else 270, 100, lift=1.8, shape='chip', rest=14, glow=False); c.burst('turf', u, v, 2, 2, 1.5, lift=1.7, shape='leaf', rest=14, glow=False); c.dust(f.x, f.y, 5, 1 if f.dir == 'left' else -1) if n % 4 == 1 else None
        yield
    f.feet, f.per = keep; f.lift = f.aim = 0
def spin(x, y, n=33, dir=None):                 # three whole turns that travel; ends as it faces
    f.dir = dir or f.dir; end = FACE[f.dir]; x0, y0 = f.x, f.y
    for i in range(n):
        k = (i + 1) / n; u = k ** 1.35; f.phase = end + 24 - 24 * (1 - (.25 * k + .75 * u)); f.x, f.y = x0 + (x - x0) * u, y0 + (y - y0) * u; f.lift = i % 4 // 2
        a = math.radians(f.phase * 45); c.burst('turf', f.x + math.cos(a) * 20, f.y + math.sin(a) * 9, 1, 1, 2, math.degrees(a) + 90, 40, lift=1.5, shape='leaf', rest=10, glow=False); c.dust(f.x + (13 if i % 2 else -13), f.y + 2, 5, 1 if i % 2 else -1) if i % 5 == 0 else None
        if me.solid and me.stun == 0 and abs(me.x - f.x) < 32 and abs(me.y - f.y) < 19: me.hurt(f, 17); c.hit(me.x, me.y + 1, 14, 180 if me.x < f.x else 0, False, 16, 5); c.flash = 2; c.jolt = 6
        yield
    f.lift = 0
def reel(n):
    f.phase = None; f.pose = 'reel'; x0 = f.x
    for i in range(n): f.lean = .17 * math.sin(i * .36); f.x = x0 + 5 * math.sin(i * .18); f.lift = i % 9 == 0; yield
    f.pose = 'walk1'; f.lean = 0; f.dir = 'left'
def cut():                                      # stitched up as he is, there is nobody in there to feel it
    def on(q): q.flash = 2; s.hit(True); s.drop(s.k); a = 1 if me.x < q.x else -1; c.hit(q.x - 9 * a, q.y + 1, 18, 0 if a > 0 else 180, True, 6, 2); c.burst('splinter', q.x - 8 * a, q.y, 18, 6, 1.4, lift=1.4, streak=3, glow=False)
    yield from me.swing(f, reach=60, on=on)
def bite(q, sort, x, y, up):                    # it holds: the turn ends in his own shoulder
    f.phase = None; f.pose = 'stuck'; q[2] += '_cut'; q[3] = c.t; c.stop = 6; c.flash = 2; c.jolt = 8; s.step(); a, b = WAY[f.dir]; back = {'left': 0, 'right': 180, 'down': 270, 'up': 90}[f.dir]
    c.burst(sort, x, y, up, 26, 3.4, back, 200, lift=2.4, life=34, shape='chip', streak=6 if sort == 'spark' else 0, rest=40, glow=sort == 'spark'); clang(c, x, y, up, back, 6) if sort == 'spark' else c.hit(x, y, up, back, True, 6, 6)
    if sort != 'spark': c.thud(q[0], q[1], 1)
def tug(n, end='left'):                         # he hangs on it; each pull costs him a thread
    a_ = -1 if f.dir == 'right' else 1
    for i in range(n):
        k = i % 8; f.lean = -(.05 + .13 * (k / 7) ** 2) * 1 if f.dir in ('left', 'right') else 0; f.shake = k > 4; f.lift = 0
        if k == 7: c.burst('splinter', f.x, f.y, 24, 7, 1.8, lift=1.8, streak=4, life=26, rest=12, glow=False); c.dust(f.x + a_ * 14, f.y + 2, 5, a_); c.jolt = 1
        yield
    a, b = WAY[f.dir]; f.shake = 0; f.lean = 0; f.pose = 'walk1'; f.dir = end or f.dir
    for i in range(6): v = out((i + 1) / 6) - out(i / 6); f.x -= a * 10 * v; f.y -= b * 6 * v; yield
# --- his end
SEEDS = dict(purple=((13, -28), (18, -26)), red=((-17, -16), (-18, -6)), green=((-11, -25), (-17, -22)), head=((-3, -36), (-3, -28)), belly=((-3, -20), (4, -17)), legs=((-4, -4), (6, -4), (0, -7)))
ink_of = dict(purple='pi', red='riyWb', green='g', head='soW', belly='n', legs='nw')
def part_of():                                  # each px of the reel to the one it came from
    out_ = {}
    for p, v in F['reel'].px.items():
        out_[p] = min(SEEDS, key=lambda n: min((p[0] - a) ** 2 + (p[1] - b) ** 2 for a, b in SEEDS[n]) - (60 if v in ink_of[n] and v != 'k' else 0))
    return out_
def whole(px):                                  # the biggest lump alone, no loose ink
    left, best = set(px), []
    while left:
        lump, edge = [], [left.pop()]
        while edge:
            x, y = edge.pop(); lump.append((x, y))
            for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if q in left: left.remove(q); edge.append(q)
        best = max(best, lump, key=len)
    return {q: px[q] for q in best}
def drop(name, vx, vu, spin=.12, rest=400, up=0):
    px = {p: v for p, v in F['reel'].flip().px.items() if PART[-p[0], p[1]] == name} if f.dir == 'left' else {p: v for p, v in F['reel'].px.items() if PART[p] == name}
    for p in PART:
        if PART[p] == name: f.left[p] = False
    px = whole(px); mx, my = round(sum(x for x, _ in px) / len(px)), round(sum(y for _, y in px) / len(px)); q = Piece(ink({(x - mx, y - my): v for (x, y), v in px.items()}), f.x + mx, f.y + rnd.uniform(-2, 4), -my, vx, .15, vu, .26, spin, rest, .32); c.pieces.append(q)
    c.burst('splinter', f.x + mx, f.y, -my, 12, 2, lift=1.8, streak=4, life=30, rest=30, glow=False); c.jolt = 2; return q
PART = part_of()
def soul(name, x, y, high, look):               # up out of the heap, one look back, then home
    q = F['fx_' + name]; q = q.flip() if look else q; t0 = c.t
    def d(sc, t):
        k = t - t0; tall = -min(b for _, b in q.px)
        if k < 10: sink = round(tall * (1 - out(k / 10))); sc.put(Cell({(a, b + sink): v for (a, b), v in q.px.items() if b + sink <= 0}, True), x, y, shadow=False); return
        g = max(0, k - 26); u = g * g * .05; thin = u / high
        if thin > 1: return
        sc.put(Cell({(a + round(1.6 * math.sin(b * .35 + t * .22) * min(1, g / 14)), b): v for (a, b), v in q.px.items() if not (thin > .45 and (a + b) % 2) and not (thin > .75 and b % 2)}, True), x + 3 * math.sin(g * .09), y, lift=u + (k // 8 % 2 if k < 26 else 0), shadow=k < 30)
        if k % 5 == 0: c.rise_('soul', x, y, u, 1, 5, .3, 22, shape='dot')
    c.each.append(d)
def mark(w): print(w, len(c.sc.frames), 'hearts', c.hearts)
def play():
    c.go(me.run(145, 88, 2)); yield from f.walk(170, 82, 1.5); yield from until(lambda: me.act == 'idle'); me.dir = 'right'
    yield from cut(); yield from cut(); mark('cut')                                                          # steel on cloth: nothing
    f.dir = 'left'; c.go(delay(4, me.walk(140, 88, 1, turn=False))); f.aim = -.05; yield from f.pose_for('wind', 11, shake=5); f.aim = 0; yield from spin(148, 82, 29); mark('spun'); c.go(reel(24)); me.dir = 'right'
    yield from me.run(f.x - 25, 87, 2.6); me.dir = 'right'; yield from cut(); yield from me.roll('left', 44); c.go(me.run(47, 85, 3.4))        # out of breath he is no softer
    yield from until(lambda: f.pose == 'walk1' and me.x < 80); c.go(delay(9, face('right'))); yield from f.pose_for('wind', 10, shake=4); yield from sprint(106, 82, 3.6); c.go(delay(15, me.roll('down', 24))); yield from spin(67, 83, 29)
    bite(TREE, 'splinter', 38, 86, 17); c.pieces.append(Piece(ink({(i, round(i * .3)): 'u' for i in range(-6, 7)} | {(2, -1): 'u', (3, -2): 'u'}), 14, 88, 44, .2, .1, 0, .2, .1, 60)); mark('tree'); yield from wait(6)       # the dead tree, from the side
    c.go(round_stone()); yield from tug(13, 'right'); yield from sprint(74, 59, 3); f.dir = 'right'; yield from f.walk(94, 58, 2); f.dir = 'down'
    yield from f.pose_for('wind', 9, shake=4); c.go(delay(5, me.roll('right', 48))); yield from sprint(94, 66, 2.4); yield from spin(95, 84, 27)
    bite(STONE, 'spark', 94, 105, 18); mark('stone'); yield from wait(6)                                      # the stone, from above
    c.go(before_stump()); yield from tug(13, 'right'); yield from sprint(122, 86, 3.4); f.dir = 'down'; yield from sprint(142, 106, 3.4, turn=False); f.dir = 'up'; yield from f.pose_for('wind', 9, shake=4)
    yield from sprint(144, 99, 2.6); c.go(delay(1, me.roll('down', 26))); yield from spin(153, 80, 27); bite(STUMP, 'splinter', 177, 68, 14); mark('stump'); yield from wait(6); me.dir = 'left'       # the stump, from below
    yield from tug(13, 'left'); f.dir = 'right'; c.go(reel(200)); yield from wait(4); yield from end()
def face(d): me.dir = d; yield
def round_stone(): yield from until(lambda: me.act == 'idle'); yield from me.run(70, 106, 2.6); yield from me.run(75, 84, 2.6); yield from me.walk(94, 83, 1.6); me.dir = 'up'
def before_stump(): yield from until(lambda: me.act == 'idle'); yield from me.run(178, 85, 2.4); me.dir = 'left'
def end():
    yield from me.run(f.x + 27, 88, 2.6); me.dir = 'left'; s.smash(); yield from me.swing(f, reach=60, on=lambda q: c.hit(f.x + 3, f.y + 4, 20, 180, False, 10, 8)); c.scripts[:] = [g for g in c.scripts if g.__name__ != 'reel']; c.flash = 2; c.jolt = 6; f.lean = 0; f.aim = 0; f.lift = 0
    f.left = {p: True for p in PART}; hook = [1.0]; x0 = f.x                                                       # the point caught the long thread: it runs out of him
    def thread(sc, t):
        if hook[0] <= 0: return
        x1, y1, x2, y2 = me.x - 6, 12, f.x + 1, 26 - 14 * (1 - hook[0]); n = int(x1 - x2); sc.put(Cell({(i, -round(y2 + (y1 - y2) * i / n + math.sin(i * .5 - t * .9) * 1.3)): 's' if i % 5 else 'W' for i in range(n)}, True), x2, f.y, shadow=False, z=8)
    c.each.append(thread); c.go(me.walk(min(199, f.x + 50), 90, 1.8, turn=False))
    def pull(n):
        for i in range(n): f.shake = 1; hook[0] = max(.05, hook[0] - .022); c.burst('splinter', f.x + rnd.uniform(-5, 5), f.y, 28 - 20 * (1 - hook[0]), 1, 1.3, lift=1.3, streak=3, life=16, glow=False) if i % 2 else None; yield
    yield from pull(8); drop('purple', .1, 1.2); yield from pull(7); drop('green', -.7, .8); drop('red', -1.3, .7, .1); yield from pull(7); drop('head', .25, 2.4, .1); hook[0] = 0; yield from wait(6)
    drop('belly', -.1, .8, 0); c.burst('splinter', f.x, f.y, 14, 40, 2.6, lift=2.4, life=44, g=.13, streak=3, rest=60, glow=False); c.burst('blood', f.x, f.y, 14, 16, 2.2); c.thud(f.x, f.y, 1); f.shake = 0
    for i in range(12): f.x -= .8; f.lift = (0, 1, 2, 1)[i // 2 % 4]; yield                              # the legs do not know yet
    drop('legs', -.2, .3, .05); f.hidden = True; c.thud(f.x, f.y, .7); me.dir = 'left'; yield from wait(8)
    for n, dx, dy, high, look in (('big', -4, 2, 62, False), ('dog', -54, -1, 62, True), ('braid', 24, 12, 66, False), ('thin', -28, 0, 62, False)): soul(n, x0 + dx, f.y + dy, high, look); yield from wait(5)
    me.dir = 'left'; yield from me.stand(54); print('play over at frame', len(c.sc.frames))
c.run(play(), n=int(os.environ.get('N', 520))); print('hearts', c.hearts, 'cracks', s.k, 'end at', c.t); c.save(__file__); sheet(__file__, F)
