# fight.py: how he is beaten: skull and horns turn every cut from the front; his hook drags you onto the horns, and to gore he rears
# up: the belly gapes beside the apron for a moment. Let him haul you in and stab as you arrive; too late and he tosses you
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.join(HERE, '..'), HERE]
from moves import *
import draw
F = draw.load()
if F['_count'][0] > 24: sys.exit('over 24 body frames')
c = Show(208, 112, False, 9); me = c.hero(56, 86); f = Body(c, F, 146, 84, 'left'); s = Sign(c, f); f.w = 16; f.per = 7; f.calm = 12
tip = [None]; slack = [0]; wounds = [0]; HOOK = F['fx_hook']; CHEST = 11
def wait(n):
    for _ in range(n): yield
def delay(n, g): yield from wait(n); yield from g
def side(): return -1 if f.dir == 'left' else 1
def hand():                                     # where the chain leaves the fist now, on the screen: x and height over his feet row
    w = 'r' if f.dir in ('left', 'right') else f.dir[0]; x, y = draw.HAND[w].get(f.pose, (0, -20)); k = f.lean if w == 'r' else 0
    if w == 'r': x = (x + round(-y * (k if abs(k) > .02 else 0))) * side()
    return f.x + x, f.y + y - f.lift
def chain(sc, t):
    if tip[0] is None: return
    x, y, up, own = tip[0]; x1, y1 = hand(); y0 = y - up; far = math.hypot(x1 - x, y1 - y0); n = max(1, round(far / 1.5)); row = max(y, f.y) + 1 if f.dir != 'up' else y + 1; px = {}
    for i in range(n + 1):
        k = i / n; sag = math.sin(k * math.pi) * slack[0] * min(6, far * .12); a, b = round(x + (x1 - x) * k), round(y0 + (y1 - y0) * k + sag - row); link = i // 2 % 2
        px[a, b] = 'W' if link else 'y'; px.setdefault((a, b + 1) if abs(x1 - x) > abs(y1 - y0) else (a + 1, b), 'b' if link else 'n')
    sc.put(Cell(ink(px)), 0, row, shadow=False, z=1); sc.put(HOOK if x1 > x else HOOK.flip(), x, row, lift=row - y0 - 2, shadow=False, z=2)
c.each.append(chain)
def steel(sc, t):                               # his long blade, up to the hilt in the belly
    if me.act != 'thrust' or me.i not in (1, 2): return
    w = f.dir; a, up = AT[w]; back = 5 if me.i == 2 else 0; (x0, y0), (x1, y1) = dict(left=((me.x + 9, me.y - 11), (f.x + a - back, f.y - up)), right=((me.x - 9, me.y - 11), (f.x + a + back, f.y - up)), down=((me.x + 5, me.y - 15), (f.x + a, f.y - up + 3 + back)), up=((me.x + 7, me.y - 9), (f.x - 4, f.y - 30 - back)))[w]; row = max(me.y, f.y) + 1 if w != 'up' else me.y + 1; px = {}; n = max(1, round(math.hypot(x1 - x0, y1 - y0))); flat = abs(x1 - x0) > abs(y1 - y0)
    for i in range(n + 1): p, q = round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n) - row; px[p, q] = 'W' if i > 2 else 's'; px[(p, q + 1) if flat else (p + 1, q)] = 'y' if i > 2 else 'u'
    sc.put(Cell(ink(px), True), 0, row, shadow=False, z=2 if w != 'up' else 0)
c.each.append(steel)
def drip():                                     # each stab leaves him leaking more
    while not f.hidden:
        if wounds[0] and c.t % (13 - 3 * wounds[0]) == 0: c.burst('blood', f.x + 4 * side(), f.y + 1, 14, 1, .4, lift=.3, streak=0, shape='dot', rest=50, glow=False)
        yield
def tramp(x, y, speed=1.0, turn=True):
    n = 0
    for _ in f.walk(x, y, speed, turn):
        n += 1; f.lift = (0, 1, 1, 0)[n // 3 % 4]
        if n % 14 == 7: c.dust(f.x - 6 * side(), f.y, 5, -side()); c.jolt = max(c.jolt, 1)
        yield
    f.lift = 0
def whirl(n):                                   # the hook goes round over his head, faster and faster: the warning
    f.pose = 'wind'; f.aim = -.08; a = 0
    for i in range(n):
        a += .45 + .35 * i / n; x, y = hand(); r = 9 + 6 * ease(i / 8); u, v = math.cos(a) * r, math.sin(a) * r * .42; slack[0] = 0; tip[0] = (x + u, f.y, f.y - y - v, 1)
        old = [(math.cos(a - q * .11) * r, math.sin(a - q * .11) * r * .42) for q in range(1, 15)]; c.each.append((lambda t0, px, x, y: lambda sc, t: sc.put(Cell(px, True), x, f.y + 2, lift=f.y + 2 - y, shadow=False, z=1) if t == t0 else None)(c.t, {(round(p), round(q)): 'W' if j < 5 else 'y' if j < 10 else 'b' for j, (p, q) in reversed(list(enumerate(old)))}, x, y))
        f.shake = i > n - 4; yield
    f.shake = 0; f.aim = 0
def throw(n=6):                                 # it flies straight at your chest and bites
    f.pose = 'throw'; f.lean = .1; f.aim = .04; c.dust(f.x, f.y, 6, -side()); slack[0] = .5
    for i in range(n):
        x, y = hand(); k = (i + 1) / n; a, b = me.x, me.y - CHEST; q = (x + (a - x) * k, y + (b - y) * k); d = me.y; tip[0] = (q[0], d, d - q[1], 1); c.burst('spark', q[0], d, d - q[1], 1, .5, lift=.2, life=6, streak=0, shape='dot'); yield
    slack[0] = 0; me.act, me.i = 'hurt', 0; me.flash = 2; c.hit(me.x, me.y + 1, CHEST, 0 if f.x < me.x else 180, False, 9, 3); c.jolt = 3; f.aim = 0
def held():                                     # the hook sits in you
    return (me.x, me.y, CHEST + me.lift, 1)
def haul(x, y, pulls=3, fast=8, rest=4):        # hand over hand, each pull a jerk
    x0, y0 = me.x, me.y; me.act, me.i = 'hurt', 0; me.solid = False; a, b = x - x0, y - y0; back = math.degrees(math.atan2(b, a))
    for j in range(pulls):
        f.pose = 'pull2' if f.dir == 'up' else ('pull1', 'pull2')[j % 2]; f.lean = .03; f.aim = -.1; slack[0] = 0; c.jolt = max(c.jolt, 1)
        for i in range(fast):
            k = (j + out((i + 1) / fast)) / pulls; me.x, me.y = x0 + a * k, y0 + b * k; tip[0] = held(); me.lift = (0, 1, 2, 2, 1, 1, 0, 0)[min(7, i)]
            c.burst('dirt', me.x, me.y, 1, 2, 1.3, back, 80, lift=1.2, shape='chip', rest=26, glow=False); c.burst('turf', me.x, me.y, 1, 1, 1.2, back, 80, lift=1.2, shape='leaf', rest=18, glow=False) if i % 2 else None
            if i == 1: c.dust(me.x, me.y, 5, 1 if a > 0 else -1)
            yield
        if j < pulls - 1:
            slack[0] = .6; f.aim = .02; f.pose = 'throw' if f.dir == 'up' else f.pose              # his back to you: one fist only, the other's chain ran through the shield
            for _ in range(rest): tip[0] = held(); yield
def rear(): f.pose = 'rear'; f.lean = 0; f.aim = -.04; slack[0] = .8; c.burst('smoke', f.x + 5 * side(), f.y + 1, 30, 4, .8, lift=.6, g=-.01, life=14, shape='flake', glow=False)
def loose(n=9):                                 # the hook comes free and flies home
    x, y, up, _ = tip[0]; slack[0] = .3
    for i in range(n): k = (i + 1) / n; a, b = hand(); tip[0] = (x + (a - x) * k, y + (f.y - y) * k, (up + (f.y - b - up) * k) + 16 * math.sin(k * math.pi), 1); yield
    tip[0] = None
AT = dict(left=(-4, 17), right=(4, 17), down=(-2, 17), up=(0, 20))
def stab():                                     # in the moment you arrive
    def on(q):
        way = dict(left=0, right=180, down=270, up=90)[f.dir]; a, up = AT[f.dir]; wounds[0] += 1; f.flash = 2; s.hit(); s.step(); c.hit(f.x + a, f.y + 2, up, way, False, 22, 5); c.jolt = 5; c.go(gush())
        for i in range(3): c.pieces.append(Piece(ink({(0, 0): 's', (1, 0): 's', (2, -1): 'u'}), f.x + a, f.y + 2, up + i * 3, (i - 1) * 1.1 - side() * .5, .5, 2.2 + i * .3, .2, .2, 40))
        if f.dir == 'up': c.go(point())
    me.act = 'idle'; me.dir = dict(left='right', right='left', down='up', up='down')[f.dir]; me.solid = True
    yield from me.thrust(f, reach=60, on=on)
def point():                                    # seen from behind the steel comes out through his back
    q = Cell(ink({(0, 0): 'W', (0, 1): 'W', (1, 0): 'y', (1, 1): 'y', (0, 2): 'W', (1, 2): 'b', (0, 3): 'W', (1, 3): 'r', (0, 4): 'r'}), True); t0 = c.t; c.each.append(lambda sc, t: sc.put(q, f.x, f.y + 2, lift=22, shadow=False, z=2) if t - t0 < 9 else None); c.burst('blood', f.x, f.y + 2, 20, 12, 2, 90, 90, lift=.8); yield
def gush():
    for i in range(12): a, up = AT[f.dir]; c.burst('blood', f.x + a, f.y + 2, up - 2, 2, 1.3, None, 360, lift=.9 - i * .05); yield
def reel(dx, dy, n=16):                         # he staggers back with the belly open, folds, and closes himself
    x, y = f.x, f.y; f.aim = -.14
    for i in range(n):
        k = out((i + 1) / n); f.x, f.y = x + dx * k, y + dy * k; f.shake = i < 8
        if i % 6 == 2: c.dust(f.x, f.y, 5); c.jolt = max(c.jolt, 1)
        yield
    f.shake = 0; f.aim = 0; f.pose = 'walk1'; f.lean = .1
def tossed(dx, n=15, high=14):                  # off the horns, over the grass
    x = me.x; me.solid = False; me.act, me.i = 'hurt', 0
    for i in range(n):
        k = (i + 1) / n; me.x = x + dx * k; me.lift = 15 * (1 - k) + 4 * high * k * (1 - k); c.bit(me.x, me.y, me.lift + 10, 0, 0, 0, .1, 9, 'blood', shape='dot') if i % 2 else None; yield
    me.lift = 0; c.thud(me.x, me.y, .9)
    for i in range(6): me.x += dx * .025; me.lift = (2, 3, 2, 1, 0, 0)[i]; yield
    yield from wait(5); me.act = 'idle'; me.solid = True
def clink():                                    # he only lowers his head
    def on(q): s.hit(True); s.drop(0); clang(c, q.x - 20, q.y + 1, 24, 180, 4); f.lean = -.05
    c.go(delay(1, lower())); yield from me.swing(f, reach=60, on=on)
def lower():
    f.lean = 0; low[0] += 1; mine = low[0]; f.pose = 'gore'; yield from wait(12)
    if low[0] == mine: f.pose = 'walk1'
low = [0]
def lump(px):                                   # the biggest piece that hangs together
    left, best = set(px), set()
    while left:
        now, todo = set(), [left.pop()]
        while todo: q = todo.pop(); now.add(q); near_ = [(q[0] + a, q[1] + b) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))]; hit = [n for n in near_ if n in left]; left.difference_update(hit); todo += hit
        best = max(best, now, key=len)
    return {q: v for q, v in px.items() if q in best}
def opened():                                   # the seam gives, stitch by stitch, from the belly to the brow; then he comes apart
    f.shake = 1; q = f.cell(); x, y = f.x, f.y; cx = -side()
    line = lambda v: cx + (1 if v % 4 < 2 else 0) + round((-v - 16) * .12) * side(); body = q.px; top, low = min(v for _, v in body), max(v for _, v in body); f.hidden = True; t0 = c.t; N = 22; mid = -17
    def tear(sc, t):
        k = t - t0
        if k > N: return
        g = ease(k / N); a, b = mid + (top - mid) * g, mid + (low - mid) * min(1, g * 1.6); px = dict(body)
        for v in range(round(a), round(b) + 1):
            w = 1 + round(2.4 * max(0, 1 - abs(v - (a + b) / 2) / max(1, (b - a) / 2)) * g); l = line(v)
            for u in range(-w, w + 1):
                if (l + u, v) in px: px[l + u, v] = 'W' if abs(u) == w and v % 4 == 0 else 'r' if abs(u) == w else 'k' if g > .5 and abs(u) < w - 1 else 'w'
        sc.put(Cell(px), x + (k % 2 if k < N - 5 else (-1, 1)[k % 2]), y)
    c.each.append(tear); n = 0
    for i in range(N + 1):
        g = ease(i / N); v = mid + (top - mid) * g; c.burst('blood', x + line(round(v)), y + 1, -v, 2, 1.5, None, 360, lift=1.1)
        if i % 4 == 1: n = (n + 1) % 2; c.pieces.append(Piece(ink({(0, 0): 's', (1, 0): 's', (2, -1): 'u'}), x + line(round(v)), y + 1, -v, (1.3, -1.3)[n], .3, 1.8, .2, .25, 60)); c.jolt = 1
        yield
    c.stop = 4; c.flash = 1; c.jolt = 6; t1 = c.t; HEAD = -29; f.pose = 'walk1'; f.lean = 0; body = type(f).__mro__[1].cell(f).px      # the arms drop as he dies
    L, R = {}, {}; bone = {(u * side(), v) for u in range(-12, 11) for v in range(-60, HEAD)}
    for (u, v), w in body.items():
        if v < HEAD and (u, v) in bone: continue
        (L if u < line(v) else R)[u, v] = w
    L, R = lump(L), lump(R)
    for h, w in ((L, -1), (R, 1)):
        for u, v in [p for p in h if (p[0] - w, p[1]) not in h and (p[0] - w, p[1]) in body]:
            h[u, v] = 'r'; [h.__setitem__((u + w * j, v), 'W' if v % 4 == 0 and -26 < v < -8 else 'i' if j == 1 else 'r') for j in (1, 2) if h.get((u + w * j, v), 'k') != 'k']
    HL, HR = Cell(ink(L)), Cell(ink(R)); skull = draw.P(); draw.horns(skull, 0, 0, ((3, -9), (-3, -11), (-7, -17)), ((8, -9), (14, -12), (15, -18))); skull.art(draw.SKULL, 0, -11); SK = {(u - 6, v): w for (u, v), w in ink(skull.px).items()}; SK = SK if side() > 0 else {(-u, v): w for (u, v), w in SK.items()}; dark = {p: 'k' if w == 'r' else w for p, w in SK.items()}
    def fall(sc, t):
        k = heavy((t - t1) / 17); hop = (0, 1, 2, 1, 0)[min(4, max(0, (t - t1 - 17) // 2))] if t - t1 > 17 else 0
        for h, w in ((HL, -1), (HR, 1)): sc.put(ground_(rot(h, w * 84 * k)) if k else h, x + w * 8 * k, y + (4 * k if w == side() else 0), lift=hop, z=-5)
        j = t - t1 - 5; up = 34 if j < 0 else max(0, 34 - .32 * j * j)
        if up == 0: b = j - 10.3; up = max(0, 9 * math.sin(b / 9 * math.pi)) if b < 9 else max(0, 3 * math.sin((b - 9) / 5 * math.pi)) if b < 14 else 0
        sc.put(Cell(SK if j < 22 or (j < 30 and j % 4 < 2) else dark), x + 4 * side(), y + 3, lift=up, shadow=False, z=3)
    c.each.append(fall); c.pool(x, y, 22)
    for i in range(17): c.burst('blood', x, y, 26 - i, 3, 1.9, None, 360, lift=1.3); c.burst('meat', x, y + 1, 16 - i * .6, 1, 1.3, lift=1.3, shape='chip', rest=90, glow=False); yield
    c.thud(x - 16, y, 1); c.thud(x + 16, y, 1); c.burst('meat', x, y + 2, 4, 16, 2.1, lift=1.9, shape='chip', rest=90, glow=False); c.burst('bone', x, y + 2, 5, 7, 1.9, lift=1.9, shape='shard', rest=90, glow=False)
    for i in range(18): c.rise_('smoke', x, y, 5, 1, 14, .5, 22, shape='flake', glow=False) if i % 5 == 0 else None; yield
def play():
    c.go(drip()); c.go(tramp(132, 84, 1.0)); yield from me.walk(60, 85, .9); yield from me.run(98, 85, 2.8); yield from until(lambda: f.pose == 'walk1' and f.lift == 0 and f.x <= 132)
    yield from clink(); yield from clink(); c.go(me.roll('left', 46)); yield from tramp(140, 84, 1.3, turn=False); me.dir = 'right'                       # from the front: bone
    yield from whirl(12); yield from throw(); yield from haul(f.x - 33, 85); rear(); yield from wait(10)                                      # dragged in, and he only stands there
    tip[0] = None; f.lean = .1; f.aim = .12; yield from f.lunge('gore', 3, -5, 0); me.lift = 15; me.hurt(f, 0); c.stop = 5; c.jolt = 7; c.burst('blood', me.x, me.y, 14, 18, 2.8, 230, 120, lift=1.8); c.go(tossed(-56)); yield from wait(9); f.aim = 0; f.pose = 'walk1'
    yield from until(lambda: me.act == 'idle'); me.dir = 'right'
    yield from whirl(12); yield from throw(5); yield from haul(f.x - 30, 84, 3, 7, 3); rear(); c.go(delay(4, loose())); yield from par(stab(), delay(4, reel(12, -2, 13)))                   # 1, from the side
    c.go(me.run(100, 108, 2.4)); yield from tramp(106, 66, 2.2); f.dir = 'down'; yield from until(lambda: me.act == 'idle'); me.dir = 'up'; yield from wait(1)
    yield from whirl(12); yield from throw(5); yield from haul(f.x - 4, 91, 2, 7, 3); rear(); c.go(delay(4, loose())); yield from par(stab(), delay(4, reel(0, -1, 13)))            # 2, from below
    c.go(round_()); yield from tramp(128, 86, 2.4); yield from tramp(110, 106, 2.4); f.dir = 'up'; yield from until(lambda: me.act == 'idle' and me.x == 88); me.dir = 'down'; yield from wait(1)
    yield from whirl(12); yield from throw(5); yield from haul(f.x - 17, 65, 2, 7, 3); rear(); c.go(delay(4, loose())); yield from par(stab(), delay(4, reel(0, 0, 13)))           # 3, from above
    c.go(me.run(58, 88, 2.8)); yield from tramp(134, 88, 2.2); f.dir = 'left'; yield from until(lambda: me.act == 'idle'); me.dir = 'right'
    yield from whirl(11); yield from throw(4); yield from haul(f.x - 30, 88, 1, 9, 0); rear(); s.smash(); me.act = 'idle'; me.dir = 'right'                                      # one great pull, and you ride it
    c.go(delay(5, loose(7))); yield from me.thrust(f, reach=60, on=last); c.go(me.roll('left', 40)); yield from opened(); me.dir = 'right'; yield from me.stand(9)
def last(q): f.flash = 2; c.flash = 2; c.hit(f.x - 4, f.y + 2, 17, 0, False, 30, 9); c.jolt = 8; f.shake = 1
def round_(): yield from me.run(76, 70, 2.8); yield from me.run(88, 36, 2.8)
def par(*gs):
    gs = list(gs)
    while gs:
        for g in list(gs):
            try: next(g)
            except StopIteration: gs.remove(g)
        if gs: yield
c.run(play(), n=520); print('hearts', c.hearts, 'cracks', s.k, 'split', s.split); c.save(__file__); sheet(__file__, F)
