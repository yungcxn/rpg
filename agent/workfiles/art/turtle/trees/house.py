# house.py: c, The Left House: he slips out of his shell, kicks it through three of them, runs round bare and is in it again on the far side
from fight import *
c = Clip(208, 112, seed=3); c.prop('stump', 194, 24); c.prop('rock', 12, 104); g = Grass(c, 26, 108)
me = Him(c, 40, 58, 'right'); me.high = 20
foes = [c.mob(GOB, x, y, 'left') for x, y in ((150, 46), (176, 76), (206, 52))]
class House:
    def __init__(s): s.x, s.y, s.on, s.turn, s.v, s.trail, s.low, s.lift = 0, 0, False, 0, 0, [], 0, 0; c.each.append(s.draw)
    def draw(s, sc, t):
        px = {}
        for j, (x, y, t0) in enumerate(s.trail):  # the groove it cuts: torn turf, dark in the middle
            if t - t0 < 80:
                X = round(x); k = 1 if t - t0 < 50 else 0
                for q, v in ((-7, 'g'), (-6, 'u'), (-5, 'w'), (0, 'u'), (1, 'w'), (2, 'w')):
                    if h(X // 3, q, 3) < (.92 if k else .5): px.setdefault((X, round(y) + q), v)
        sc.flat(Cell(px), 0, 0)
        if s.on: s.turn += s.v; sc.put(shell(s.turn, low=s.low), s.x, s.y, lift=s.lift)
    def slide(s, x, y, n, ease=False):
        a, b = s.x, s.y
        for i in range(1, n + 1):
            q = out(i / n) if ease else i / n
            for z in range(12): p = (out((i - z / 12) / n) if ease else (i - z / 12) / n); s.trail.append((a + (x - a) * p, b + (y - b) * p, c.t))
            s.x, s.y = a + (x - a) * q, b + (y - b) * q
            if i % 2: clod(c, s.x - 10 * (1 if x > a else -1), s.y, 3, c.t, 'guw', 6, 8, 10)
            yield
H = House(); kicked, hits = [False], [0]
def bare(n, run=True, lean=0): return moved(walk(me.dir, n, slow=2, bare=True), 0, -(n // 2 % 2) if run else 0)
def foe(k):
    f = foes[k]; x, y = ((104, 48), (134, 78), (166, 46))[k]; yield from f.stand(2 + 2 * k)
    for _ in f.walk(x, y, 1.7):
        if f.dead: return
        yield
    f.pose = 'walk1'
def struck(f, way):
    f.die(H); f.push = (way * 4, -.4, 8); c.spark(f.x, f.y - 9); H.lift = 0; g.press(lambda X, Y: math.hypot(X - f.x, (Y - f.y) * 1.5) < 18, way, 24)
def house():
    yield from until(lambda: kicked[0]); H.v = 34
    yield from H.slide(foes[0].x - 12, foes[0].y + 1, 8); struck(foes[0], 1)
    for _ in range(3): yield        # it bites, then it is thrown on
    yield from H.slide(foes[1].x - 6, foes[1].y - 3, 8); struck(foes[1], 1)
    for _ in range(3): yield
    yield from H.slide(foes[2].x - 8, foes[2].y + 5, 8); struck(foes[2], 1)
    for _ in range(3): yield
    H.v = 26
    for i in H.slide(178, 82, 22, True): H.v = 26 * (1 - out(c.t % 1)) if False else max(3, H.v * .93); yield i
    H.v = 0
def him():
    yield from me.rest(20); yield from me.hold(6, lambda i: moved(body('right', 3, 0), 0, min(i, 2)))
    H.x, H.y, H.on = me.x + 2, me.y, True; me.bare = True; x = me.x; c.dust(me.x, me.y, 7)
    def slip(i): me.x = x - 26 * out((i + 1) / 8); H.low = .8 * math.exp(-i / 2) * math.cos(i); return bare(0, False)
    yield from me.hold(8, slip); yield from me.hold(9, lambda i: bare(0, False))
    x = me.x                                                            # the kick: two steps, the whole man behind it
    yield from me.hold(5, lambda i: moved(bare(i + 1), -i // 2)); 
    def run(i): me.x = x + 16 * inn((i + 1) / 5); return bare(2 + i)
    yield from me.hold(5, run); kicked[0] = True; c.spark(me.x + 14, me.y - 8); c.dust(me.x + 8, me.y, 9); yield from me.hold(5, lambda i: moved(bare(2), 3 - i // 2))
    for x, y in ((66, 98), (120, 104), (150, 98)): yield from me.go(x, y, 3, slow=2)
    yield from until(lambda: H.v < 7)
    a, b = me.x, me.y                                                    # head first into it
    def dive(i): q = (i + 1) / 9; me.x, me.y, me.lift = a + (H.x - a) * q, b + (H.y - 2 - b) * q, 60 * q * (1 - q) + 6 * q; return moved(bare(3), 0)
    yield from me.hold(9, dive); me.lift = 0; me.x, me.y = H.x, H.y; me.hidden = True; me.bare = False; H.low = 1; c.dust(H.x, H.y, 10); clod(c, H.x, H.y, 7, 77, 'guw', 14, 12)
    for i in range(9): H.low = max(0, 1 - i / 5); H.turn += 4 - i // 2; H.lift = 2 * (i % 2) if 3 < i < 8 else 0; yield
    H.on = False; me.hidden = False; me.dir = 'left'; me.jolt = 3; c.dust(me.x, me.y, 8); yield from me.hold(6, lambda i: moved(body('left', 3, 0), 0, 0 if i > 2 else 1)); yield from me.rest(34)
c.run(him(), house(), *[foe(k) for k in range(3)], n=222); wide(c, 'c_house', [10, 24, 28, 36, 46, 52, 57, 62, 68, 76, 86, 98, 106, 112, 130])
