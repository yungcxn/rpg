# bell.py: a, The Bell: his back to three of them, every blow stays in a tooth, then all of them leave his mouth as one note
from fight import *
c = Clip(208, 112, seed=11); c.prop('rock', 22, 30); c.prop('stump', 14, 104); g = Grass(c, 24, 108, 56)
me = Him(c, 46, 74, 'right'); foes = [c.mob(BONE, 176 + 10 * k, y, 'left') for k, y in enumerate((58, 76, 94))]; me.high = 20
SPOT = [(78, 62), (84, 76), (79, 90)]; ORDER = [1, 0, 2, 1, 0]; go = [False] * 3; done = [0]
def blow(k):
    n = len(me.lit); me.lit.add(n); me.jolt = 7; ty = (-13, -18, -23, -28, -33)[n]
    ringing(c, me.x + 16, me.y + ty, 1, 9 + n, 1 + n * .12); c.spark(me.x + 15, me.y + ty)
    g.press(lambda x, y: math.hypot((x - me.x - 8) * .8, (y - me.y) * 1.6) < 14 + 6 * n and h(x, y, n) < .5, 1, 10 + n * 4); done[0] += 1
def foe(k):
    f = foes[k]; yield from f.stand(4 + 5 * k); yield from f.walk(*SPOT[k], 1.9)
    f.dir = 'left'; my = [j for j, q in enumerate(ORDER) if q == k]
    for j in my:
        f.pose = 'walk1'; yield from until(lambda: c.t >= T0 + j * 12); yield from f.pose_for('wind', 9, shake=3); x = f.x
        yield from f.lunge('hit', 2, -7, 0); blow(k); yield from f.pose_for('hit', 3); f.pose = 'walk1'; yield from f.lunge('walk1', 6, x + 3 - f.x, 0)
    yield from until(lambda: me.dir == 'down'); yield from f.pose_for('walk1', 4); yield from f.lunge('walk1', 8, 5, 0)
T0 = 46
WAVES = []
def wave(n, last):  # one kept blow let go: a front of torn turf and dust with a bright lip, thick in the middle, two or three tears in it
    x0 = me.x + 14; A = .62 + .05 * n; T = 6 + n * 1.8 + 4 * last
    def d(t):
        r = 12 + t * 5.2; k = min(1, .5 + t * .14) * (1 - max(0, t - 18) / 16) ; px = {}
        for Y in range(-54, 55):
            for X in range(4, 200):
                q = math.hypot(X, Y * 1.18); w = r - q
                if not 0 <= w < 22: continue
                a = math.atan2(Y * 1.18, X)
                if abs(a) > A: continue
                e = math.cos(a / A * 1.57) ** .6; c4 = h(int((a + 2) * r / 5), n, int(w / 4)); tear = h(int((a + 2) * 9), n, 5) < .14 + max(0, t - 14) * .035
                th = (T * e - (2.5 + 3 * c4)) * k + 2.4 * e * k
                if tear and w > 1 or tear and t > 8 or w > th: continue
                px[X, Y] = 'W' if w < 1.4 else 's' if w < 1.4 + th * .34 else 'o' if w < 1.4 + th * .5 and c4 > .4 else 'u' if c4 > .55 else 'g'
        lip = dict(px)
        for (X, Y), v in px.items():
            if v == 'W': lip.setdefault((X + 1, Y), 'k'); lip.setdefault((X, Y + 1), 'k'); lip.setdefault((X, Y - 1), 'k')
        x1 = x0 + r; g.press(lambda x, y: 0 < x1 - x < 9 and abs(y - me.y) * 1.1 < (x - x0) * math.tan(A), 1, 34 + 10 * n)
        c.sc.put(Cell(lip), x0, me.y - 3, shadow=False, z=-8)
        if t % 3 == 0 and t < 24: clod(c, x0 + r * .96, me.y + (h(n, t) - .5) * r * .9, 3, n * 40 + t, 'guw', 5, 8, 11)
        for f in foes:
            if not f.dead and abs(x1 - f.x) < 5 and f.hitby != n:
                f.hitby = n; f.push = (3 if not last else 5, (f.y - me.y) * .03, 8); f.flash = 2; f.wounds += 1; f.dir = 'left'
                if f.wounds == 3: c.spark(f.x, f.y - 12); f.pose = 'heap'; f.fell = True
                if f.wounds == 5: f.pose, f.dead = 'dead', True; clod(c, f.x, f.y, 7, n, 'Wsu', 12)
    c._add(34, d)
def him():
    yield from me.rest(8)
    yield from me.turn('down', 'left', each=4); yield from until(lambda: done[0] == 5)
    for i in range(16):  # full: he hums, the grass creeps away from him
        me.jolt = 1 + i % 2; me.look = None
        if i % 5 == 0: ringing(c, me.x + 14, me.y - 24, 1, 6, .9); g.press(lambda x, y: math.hypot((x - me.x) * .7, (y - me.y) * 1.5) < 20 + i and h(x, y, i) < .6, 1, 16)
        yield
    for k, n in (('left', 3), ('down', 4)):
        me.dir = k; me.look = None
        for _ in range(n): yield
    c.dust(me.x, me.y, 9); me.dir = 'right'
    def b(up, o, i=0, glow=True): return lay(body('right', 3, 0, me.has, me.lit, head=False), long(4, -25, 4 + 6 * up, -31 + 3 * up, o, glow=glow))
    yield from me.hold(6, lambda i: moved(b(.1, False), -min(i, 3)))   # breath drawn
    for n in range(4, -1, -1):
        me.lit.discard(n); wave(4 - n, n == 0); me.jolt = 2; yield from me.hold(7, lambda i: moved(b(1.2 - i * .06, True), 2 if i < 2 else 0))
    yield from me.hold(16, lambda i: b(1 - i / 22, i < 9, glow=i < 4)); yield from me.rest(34)
for f in foes: f.hitby, f.wounds, f.fell, f.lean = -1, 0, False, 0
def alive(k):
    for _ in foe(k):
        if foes[k].fell: return
        yield
c.run(him(), *[alive(k) for k in range(3)], n=222); wide(c, 'a_bell', [6, 30, 48, 58, 70, 94, 108, 122, 128, 132, 138, 144, 150, 158, 176])
