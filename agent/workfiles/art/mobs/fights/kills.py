# kills.py: eighteen mobs, each its shield cracked its own way (never by hitting alone) and its own end, a short clip each; the picked px moved, bent and broken, no new frames
# kills.py [name..] writes kills/<name>.png
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, os.path.join(HERE, '..', 'picked')]
from moves import *
import open1 as A, open2 as B, open5 as E, open6 as G, open7 as H, again as Z, open3 as C3, open4 as D
from base import P
HERE = os.path.dirname(os.path.abspath(__file__))
K = lambda p: Cell(ink(p.px)) if not isinstance(p, Cell) else p
def wait(n):
    for _ in range(n): yield
def par(*gs):
    gs = list(gs)
    while gs:
        for g in list(gs):
            try: next(g)
            except StopIteration: gs.remove(g)
        yield
def set_(w=176, h=96, night=False, seed=7): return Show(w, h, night, seed)
def cut(me, f, way=0, metal=False, n=12, stop=3, right=None):      # his blade meets it
    def on(q): q.flash = 2; q.sign.hit(right is False); q.sign.step() if right else None; q.push = ((1.6 if me.dir == 'right' else -1.6), 0, 6); q.c.hit(q.x + (-6 if me.dir == 'right' else 6), q.y + 1, 16, 0 if me.dir == 'right' else 180, metal, n, stop); q.lean = .2 if (me.dir == 'right') == (q.dir == 'right') else -.2
    yield from me.swing(f, reach=46, on=on)
def fire(c, x, y, up, n=3): c.rise_('ember', x, y, up, n, 4, 1.1, 20, shape='flake')
def beekeeper():
    c = set_(); me = c.hero(82, 78); f = Fig(c, K(G.bee_b()), 114, 78, 'left'); s = Sign(c, f); home = [f]; bees = [[f.x, f.y, 26, i * 2.4, 0] for i in range(20)]
    def swarm(sc, t):
        for i, b in enumerate(bees):
            h = home[0]
            if h is None: continue
            r = 9 + i % 5 * 2.4; a = t * (.19 + i % 3 * .05) + b[3]; k = (.075 + i % 4 * .012) if h is not f else .2; b[0] += (h.x - b[0]) * k; b[1] += (h.y + 1 - b[1]) * k; b[2] += ((24 if h is f else 15) - b[2]) * k
            sc.put(Cell({(0, 0): 's', (1, 0): 'k', (2, 0): 's', (0 + t % 2, -1): 'W', (1 + t % 2, -1): 'W'}, True), b[0] + math.cos(a) * r * .8, b[1], lift=max(2, b[2] + math.sin(a * 1.3 + i) * 9), shadow=False, z=8)
    c.each.append(swarm)
    def play():
        yield from wait(8); yield from cut(me, f, metal=True, n=0, stop=2, right=False); c.burst('bee', f.x - 8, f.y, 20, 12, 2.4, 180, 160, lift=1); home[0] = me; me.dir = 'left'
        for i, (x, y) in enumerate(((54, 86), (22, 78), (26, 52))): yield from me.run(x, y, 2.7); s.step()
        yield from wait(6); c.dust(me.x, me.y, 5, -1); yield from me.roll('right', 40); yield from me.run(98, 76, 3.3); me.dir = 'right'; s.smash(); yield from cut(me, f, n=6, stop=6); c.flash = 2; yield
        c.burst('goo', f.x, f.y, 26, 34, 3, lift=2.4, life=34, streak=6, rest=40); q = f.cell(); hive = Cell({p: v for p, v in q.px.items() if v in 'sok' and p[1] < -14 and p[0] > -3}); c.jolt = 6
        for px, mx, my in parts(hive, 9, 4): c.pieces.append(Piece(px, f.x + mx, f.y + 2, -my, mx * .09 + random.uniform(-.6, .8), random.uniform(-.2, .3), random.uniform(1.6, 3), .24, .15, 70))
        f.base = Cell({p: ({'s': 'w', 'o': 'w'}.get(v, v) if (-p[0], p[1]) in hive.px else v) for p, v in f.base.px.items()}); f.shake = 1; yield from wait(8); f.shake = 0; home[0] = None
        for i, b in enumerate(bees): c.bit(b[0], b[1], b[2], math.cos(i) * .9, 0, .9 + i % 4 * .3, 0, 60, 'sksksksk', shape='dot', sway=.8)
        yield from f.topple(1); c.burst('goo', f.x + 12, f.y, 3, 10, 1.4, lift=1, rest=60); yield from wait(60)
    c.run(play(), n=196); return c
def headless():
    c = set_(); me = c.hero(16, 76); F = cells(os.path.join(HERE, '..', 'roster', 'headless', 'x.py')); g = lambda n: F[n].recolour(H.GREY); f = Fig(c, g('walk1_r'), 126, 76, 'left'); s = Sign(c, f); heads = [g(f'fx_head{i}') for i in (1, 2, 3, 4)]
    def play():
        c.go(steps()); yield from me.run(36, 76, 1.9); s.drop(0); f.lean = .2; yield from me.stand(6)
        for x in (43, 50, 57): yield from me.walk(x, 76, .5); s.step()
        yield from me.stand(4); yield from f.wind(12); f.base = g('blind_r'); c.go(f.blow(7, -5)); c.burst('blood', f.x - 8, f.y, 24, 8, 2, 180, 80); q = c.shot(heads, f.x - 14, 76, -3.4, 0, lift=17, n=90, spin=2)
        yield from until(lambda: q.x < me.x + 30); hit = []; c.go(me.swing()); yield from until(lambda: me.i >= 1); q.dx = 5.2; q.dy = 0; q.lift = 16; s.smash(); c.hit(q.x, q.y, 16, 0, False, 10, 6); c.flash = 1
        yield from until(lambda: q.x > f.x - 8); q.gone = True; c.hit(f.x - 4, f.y, 20, 0, False, 14, 6); c.jolt = 7; c.burst('bone', f.x, f.y, 20, 10, 2.4, lift=1.6, shape='chip', rest=40)
        c.pieces.append(Piece(heads[0].px, f.x - 4, f.y + 3, 22, -.6, .25, 3.2, .22, .25, 90, .5)); f.calm = False; f.lean = .3; yield from f.lunge('walk1', 6, 7, 0); f.base = g('dead'); f.lean = 0; f.calm = False; c.thud(f.x, f.y, 1.1); yield from f.lunge('walk1', 5, 5, 0); c.burst('blood', f.x + 2, f.y, 6, 8, 1.6, lift=1.2); c.pool(f.x + 4, f.y, 9); yield from wait(60)
    def steps():
        while me.x < 35:
            if c.t % 6 == 0: c.burst('dirt', me.x, me.y, 1, 3, 1.2, 180, 90, lift=1, shape='flake', glow=False); x = me.x; c.each.append((lambda t0, x: lambda sc, t: sc.over(Cell({(round(math.cos(a / 8) * (t - t0) * 2), round(math.sin(a / 8) * (t - t0) * .7)): 'r' for a in range(-7, 8)}, True), x + 10, 66) if 2 < t - t0 < 11 else None)(c.t, x))
            yield
    c.run(play(), n=190); return c
def hag():
    c = set_(night=True); me = c.hero(64, 76, 'right'); f = Fig(c, K(A.hag_a()), 142, 76, 'left'); s = Sign(c, f); STONE = {'W': 'y', 's': 'b', 'e': 'b', 'o': 'n', 'u': 'n', 'r': 'n', 'w': 'n', 'i': 'b', 'g': 'n', 'l': 'b'}; own = f.base
    def play():
        f.base = own.recolour(STONE); yield from wait(12); me.dir = 'left'; yield from wait(5); f.base = own
        for i in range(3):
            yield from par(f.blow(6, -13, 0, .22), me.stand(6)); s.step(); c.rise_('ember', f.x - 13, f.y, 22, 6, 2, 1, 16, shape='dot'); yield from me.stand(8)
            if i == 0: me.dir = 'right'; f.base = own.recolour(STONE); s.drop(1); f.calm = False; c.burst('stone', f.x, f.y, 16, 6, 1, shape='flake'); yield from me.stand(12); me.dir = 'left'; f.base = own; f.calm = True; yield from me.stand(5)
        c.go(f.leap('walk1', 9, me.x + 22, 76, 7)); f.calm = False; f.lean = .3
        yield from me.stand(6); me.dir = 'right'; s.smash(); c.flash = 1; c.stop = 5; yield from until(lambda: not f.lift); f.lean = .3; f.calm = False; top = min(y for _, y in f.base.px)
        for i in range(12): line = top * (i + 1) / 12; f.base = Cell({p: STONE.get(v, v) if p[1] > line else v for p, v in own.px.items()}); f.lean = .3; c.burst('stone', f.x, f.y, -line, 2, 1, shape='flake', g=.1); yield
        f.lean = .3; yield from me.stand(8); f.lean = .3; f.tick = lambda: None; yield from me.swing(f, reach=60, on=lambda q: c.hit(f.x - 8, f.y, 14, 0, True, 16, 7)); c.flash = 2; c.jolt = 7
        shatter(c, f, 17, 1.9, None, 1.7); c.burst('stone', f.x, f.y, 14, 26, 2.6, lift=1.8, shape='chip', rest=50, life=40); c.thud(f.x, f.y, 1.3); c.go(veil()); yield from me.stand(60)
    def veil():
        px = {(x, y): 'W' if (x + y) % 5 else 'y' for x in range(-6, 7) for y in range(-3, 2) if abs(x) < 6 - abs(y)}; x0 = f.x + 6
        for i in range(52): k = i / 52; c.now = (x0 + math.sin(i * .16) * 9 - i * .15, 44 * (1 - k) ** 1.2, bend(Cell(ink(px)), .5 * math.sin(i * .16))); yield
    c.now = None; c.each.append(lambda sc, t: sc.put(c.now[2], c.now[0], f.y + 2, lift=c.now[1], shadow=c.now[1] < 14) if c.now else None); c.run(play(), n=205); return c
def demon():
    c = set_(); me = c.hero(64, 78); f = Fig(c, K(B.P and A.dem_c()), 122, 78, 'left'); s = Sign(c, f, over=13); lit = [3]; own = f.base; spots = ((4, 47), (15, 43), (25, 31))
    def flames(sc, t):
        for i in range(lit[0]): sc.put(FIRE[(t // 3 + i) % 3], f.x + spots[i][0], f.y + 2, lift=spots[i][1] - 6, shadow=False)
    c.each.append(flames)
    def play():
        yield from me.stand(8)
        for i, (dx, dy, ro) in enumerate(((-3.6, 0, 'down'), (-3.6, .3, 'up'), (-3.8, 0, 'down'))):
            yield from f.wind(8); lit[0] -= 1; c.go(f.blow(6, -3)); q = c.shot(FIRE, f.x - 16, f.y, dx, dy * (1 if me.y > 78 else 0), lift=12, n=40, spin=2); c.burst('ember', f.x - 16, f.y, 18, 9, 2, 180, 80); s.step(); c.go(trail(c, q)); yield from me.stand(3); yield from me.roll(ro, 22 if i % 2 == 0 else 26); me.dir = 'right'; f.x += 3; yield from me.stand(5)
        COLD = {'r': 'n', 'o': 'b', 'u': 'n', 'w': 'k', 's': 'y', 'e': 'y'}; top = min(y for _, y in own.px)
        for i in range(14): f.base = Cell({p: COLD.get(v, v) if p[1] < top * (1 - (i + 1) / 14) else v for p, v in own.px.items()}); c.rise_('smoke', f.x, f.y + 1, 30, 1, 12, .8, 30, shape='chip'); yield
        f.calm = False; f.sy = .95; yield from me.run(f.x - 30, 78, 2.6); s.smash(); yield from me.swing(f, reach=60, on=lambda q: c.hit(f.x - 8, f.y, 18, 0, True, 12, 6)); c.flash = 1
        for q in (0, 1, 2): c.burst('ember', f.x, f.y, 20, 9, 2, lift=1.4); f.shake = 1; yield from me.stand(4)
        heap(c, f, 18, 70); c.burst('ash', f.x, f.y, 20, 40, 1.9, lift=1.9, g=.05, life=54, shape='flake', sway=.4, glow=False); [c.smoke(f.x + d, f.y + 1, 11) for d in (-12, 2, 14)]; yield from me.stand(16); c.jolt = 4
        for i in range(24): c.rise_('ember', f.x, f.y + 1, 4, 1, 1, .8, 34, shape='dot') if i % 5 == 0 else None; yield
        yield from me.stand(34)
    c.run(play(), n=205); return c
def trail(c, q):
    while not q.gone: c.bit(q.x, q.y, q.lift, -q.dx * .2, 0, .5, 0, 13, 'ember', shape='flake'); yield
def vultures():
    c = set_(); me = c.hero(80, 74); bird = K(Z.vul_r1()); f = Fig(c, bird, 60, 40, 'right'); f.lift = 200; s = Sign(c, f); fly = [True]; lie = Cell({(-y - 15, x // 1 - 4): v for (x, y), v in player('idle', 'down').px.items()}); f.shadow = False
    spot = s.spot; s.spot = lambda: (f.x, f.y - 6) if fly[0] else spot()          # only his shadow is there: the pile stands on it
    def shade(sc, t):
        if fly[0]: sc.flat(K(Z.shade(t // 8 % 2)), f.x, f.y)
    c.each.append(shade); down = []; c.each.append(lambda sc, t: sc.put(lie, me.x, me.y + 2) if down else None)
    def round_(n, r):
        for i in range(n): a = c.t * .1; f.x, f.y = 84 + math.cos(a) * r, 66 + math.sin(a) * r * .42; yield
    def play():
        yield from par(round_(24, 60), me.walk(88, 74, .6)); me.hidden = True; down.append(1); c.thud(88, 76, .5)
        for i in range(3): yield from round_(15, 56 - 14 * i); s.step()
        x, y = f.x, f.y
        for i in range(12): k = ease((i + 1) / 12); f.x, f.y = x + (116 - x) * k, y + (76 - y) * k; yield
        f.dir = 'left'; f.x, f.y = 116, 76; f.shadow = True
        for i in range(11): f.lift = 70 * (1 - ((i + 1) / 11) ** 2); fly[0] = i < 6; c.bit(f.x, f.y, f.lift + 20, random.uniform(-1, 1), 0, .5, .03, 30, 'feather', shape='quill', sway=.5); yield
        f.lift = 0; c.thud(f.x, f.y, .8); yield from wait(9); down.clear(); me.hidden = False; me.dir = 'right'; c.dust(me.x, me.y, 5); s.smash(); yield from me.thrust(f, reach=60, on=lambda q: c.hit(f.x - 6, f.y, 16, 0, False, 14, 7)); c.flash = 1; c.jolt = 6
        c.burst('blood', f.x, f.y, 18, 14, 2.6, 0, 160); shatter(c, f, 8, 1.1, None, 1.2, 60)
        for i in range(34): a = i * 2.4; c.bit(f.x, f.y + 1, 20 + i % 9, math.cos(a) * 2.4, math.sin(a) * .8, 1.2 + i % 5 * .35, .035, 70, 'nnnnkk', shape='quill', drag=.93, sway=.55, rest=40, bounce=0, glow=False)
        yield from me.stand(80)
    c.run(play(), n=205); return c
def skeleton():                                 # beaten down his bones fly wide and creep back; trodden on they are dust, he stands up without them
    c = set_(); me = c.hero(62, 78); q = P(); Z.leg(q, (2, -11), (7, -7), (5, -1)); q.bone((4, -20), (10, -14)); q.shape(('k', 'w', 'u'), (-5, -13), (5, -13), (4, -5), (2, -8), (0, -4), (-3, -7), (-6, -5)); Z.ribs(q, -3, -22, 4, 10, -.3)
    for x, y in ((-5, -13), (-7, -16), (-8, -19), (-7, -22), (-4, -25), (0, -26)): q.art('Ws\nsu', x, y)
    q.art(Z.SKULL, 4, -30); arm = P(); arm.bone((-3, -22), (-8, -15)); arm.bone((-8, -15), (-13, -17)); Z.blade(arm, -13, -17, -128, 18); arm.art('Ws\nWs', -14, -18); leg = P(); Z.leg(leg, (-2, -11), (-6, -6), (-9, -1)); board = P(); Z.shield(board, 4, 4)
    f = Fig(c, K(Z.skel_s()), 112, 78, 'left'); s = Sign(c, f); left = K(q).flip(); lumps = parts(left, 10, 11); rnd = random.Random(2); at = [(mx * .8 + rnd.uniform(-5, 5), rnd.uniform(-2, 4)) for _, mx, my in lumps]; st = [None]; loose = []
    def mid(p): z = K(p).flip().px; mx = round(sum(x for x, _ in z) / len(z)); my = round(sum(y for _, y in z) / len(z)); return {(x - mx, y - my): v for (x, y), v in z.items()}, mx, my
    class Bone:                                 # one part on its own: flung out, lies, then hitches home a px or two at a time
        def __init__(b, p, x, y, wait): b.px, mx, my = mid(p); b.x0, b.y0, b.u0, b.x1, b.y1, b.wait, b.t, b.gone = f.x + mx, f.y, -my, x, y, wait, 0, False; b.x, b.y, b.up = b.x0, b.y0, b.u0; loose.append(b)
        def step(b):
            b.t += 1; k = b.t / 16
            if k <= 1: b.x = b.x0 + (b.x1 - b.x0) * k; b.y = b.y0 + (b.y1 - b.y0) * k; b.up = b.u0 * (1 - k) + 4 * 20 * k * (1 - k)
            elif b.t > b.wait and b.t % 6 < 3: d = math.hypot(f.x - b.x, f.y - b.y) or 1; b.x += (f.x - b.x) / d * 1.1; b.y += (f.y - b.y) / d * 1.1; b.up = 1; c.burst('dirt', b.x, b.y, 1, 1, .9, lift=.8, shape='flake', glow=False) if b.t % 6 == 0 else None
            else: b.up = 0
        def draw(b, sc):
            r = b.t // 3 % 4 if b.t < 16 else (0 if max(x for x, _ in b.px) > max(y for _, y in b.px) else 1); px = {((x, y), (-y, x), (-x, -y), (y, -x))[r]: v for (x, y), v in b.px.items()}
            if b.t >= 16 and b.t > b.wait and b.t % 6 < 3: px = bend(Cell(px), .12).px
            low = max(y for _, y in px); sc.put(Cell({(x, y - low): v for (x, y), v in px.items()}), b.x, b.y, lift=b.up, shadow=b.t >= 16)
    def bones(sc, t):
        for b in loose: b.step() if c.stop <= 0 else None; None if b.gone else b.draw(sc)
        if st[0] is None: return
        for i, (px, mx, my) in enumerate(lumps):
            k = max(0, min(1, st[0] * 1.5 + my * .012)); low = max(y for _, y in px); u = heavy(k); sc.put(Cell(px), f.x + mx + (at[i][0] - mx) * u, f.y + at[i][1] * u, lift=max(0, -my - (-my - low) * u) if u else -my, shadow=u > .9, z=1 if i % 2 else 0)
    c.each.append(bones)
    def go(a, b, n):
        for i in range(n): st[0] = a + (b - a) * (i + 1) / n; yield
    def tread(b, speed):                        # runs over it: the foot comes down, it is dust
        while math.hypot(b.x - me.x, b.y - me.y) > 5: d = math.hypot(b.x - me.x, b.y - me.y); me.toward(b.x, b.y); me.x += (b.x - me.x) / d * min(speed, d); me.y += (b.y - me.y) / d * min(speed, d); me.act = 'run'; me.steps += 1; me.i = me.steps // 3; yield
        me.act = 'idle'; me.i = 0; b.gone = True; c.stop = 3; c.jolt = 4; c.burst('bone', b.x, b.y + 1, 2, 16, 2.1, lift=1.5, shape='chip', rest=40); c.dust(b.x - 4, b.y, 6, -1); c.dust(b.x + 4, b.y, 6, 1); r = random.Random(int(b.x)); left_ = {(x, y // 3): v for (x, y), v in b.px.items() if r.random() < .3 and v != 'k'}; c.floor(Cell(left_), b.x, b.y); s.step()
        for i in range(4): me.lift = (2, 1, 0, 0)[i]; yield
    def play():
        yield from me.walk(82, 78, 1.4); yield from cut(me, f, metal=True, right=False); yield from me.stand(3); yield from cut(me, f, metal=True, n=16, stop=5, right=False); f.hidden = f.dead = True; c.jolt = 4
        a, b, l = Bone(arm, 152, 68, 24), Bone(board, 56, 88, 40), Bone(leg, 140, 91, 32); yield from go(0, 1, 14); c.thud(f.x, f.y, 1); c.burst('bone', f.x, f.y, 4, 8, 1.6, lift=1.4, shape='chip', rest=20); yield from me.stand(8)
        yield from tread(b, 2.9); yield from me.run(92, 90, 3); yield from tread(l, 3); yield from tread(a, 3); me.dir = 'left'; yield from me.stand(5); f.dir = 'right'
        yield from go(1, 0, 20); c.burst('bone', f.x, f.y, 14, 6, 1.4, shape='flake')
        for i in range(24): f.lift = abs(math.sin(i * .5)) * 3; f.x += .2; yield from hop(i)
        me.dir = 'right'; s.smash(); yield from me.swing(reach=60); c.hit(f.x - 6, f.y, 18, 0, True, 18, 7); c.flash = 2; c.jolt = 6
        for px, mx, my in lumps: c.pieces.append(Piece(px, f.x + mx, f.y + rnd.uniform(-3, 5), -my, .9 + mx * .08 + rnd.uniform(-.8, 1.4), rnd.uniform(-.3, .4), rnd.uniform(1.4, 3.4), .24, rnd.choice((.2, -.2, .3)), 50))
        st[0] = None; c.burst('bone', f.x, f.y, 16, 30, 2.8, 0, 200, lift=1.8, shape='chip', rest=40, life=40); c.thud(f.x, f.y, .8); yield from me.stand(70)
    def round_(): yield from me.run(f.x - 6, 92, 3); yield from me.run(f.x - 26, 80, 3); me.dir = 'right'
    def hop(i):
        if i % 6 == 5: c.dust(f.x, f.y, 5)
        if i == 2: c.go(round_())
        yield
    c.run(play(), n=250); return c
def ogre():
    c = set_(h=104); me = c.hero(72, 90); f = Fig(c, K(Z.ogre2()), 118, 88, 'left'); s = Sign(c, f); spot = (84, 93); whole = f.base; CX, CY = 24, -24; club_ = Cell({(x - CX, y - CY): v for (x, y), v in whole.px.items() if x > 19 and y < CY - 4}); rest = Cell({p: v for p, v in whole.px.items() if not (p[0] > 19 and p[1] < CY - 4)})
    def arm(a): f.base = Cell({**rest.px, **{(x + CX, y + CY): v for (x, y), v in rot(club_, a).px.items()}}) if a else whole
    def lift(n):
        for i in range(n): arm(-38 * ease((i + 1) / (n * .7))); yield
    def smash(n):
        for i in range(n): arm(-38 + 158 * out((i + 1) / 4)); yield
    def back(n):
        for i in range(n): arm(120 * (1 - ease((i + 1) / n))); yield
    def crack(n):
        px = {}
        for i in range(5 + n * 2):
            a = i * 2.4; r = 5 + n * 5
            for j in range(r): px[round(math.cos(a + math.sin(j * .7) * .25) * j), round(math.sin(a + math.sin(j * .7) * .25) * j * .42)] = 'k' if j < r * .7 else 'w'
        return Cell(px)
    def play():
        yield from me.stand(6)
        for i in range(2):
            yield from par(f.wind(17, -.16), lift(17)); yield from par(f.blow(7, -5, 0, .2), smash(7), me.roll('left', 26) if i == 0 else me.roll('left', 24)); c.thud(*spot, 1.7); c.floor(crack(i), *spot); s.step(); c.stop = 3; me.dir = 'right'; f.calm = False; yield from me.stand(6); f.calm = True; yield from par(back(14), f.walk(118, 88, 1, turn=False), me.walk(72, 90, 1.4))
        yield from par(f.wind(18, -.18), lift(18)); yield from par(f.blow(7, -16, 3, .22), smash(7), me.roll('left', 28)); me.dir = 'right'; c.jolt = 9; c.stop = 4; c.flash = 1; s.step(); c.thud(f.x, f.y, 2.2); c.floor(crack(3), f.x, f.y); hole = Cell({(x, y): 'k' if (x / 24) ** 2 + (y / 6.5) ** 2 < .8 else 'w' for x in range(-26, 27) for y in range(-8, 9) if (x / 24) ** 2 + (y / 6.5) ** 2 < 1 + .15 * math.sin(x)}); c.floor(hole, f.x, f.y); f.calm = False; f.shadow = False
        for i in range(12): f.deep = round(17 * out((i + 1) / 12)); f.lean = .06 * math.sin(i); arm(120 * (1 - i / 11)); c.burst('dirt', f.x, f.y + 5, 1, 2, 1.6, lift=1.6, shape='chip', rest=20, glow=False); yield
        for i in range(16): f.lean = .12 * math.sin(i * .9); c.burst('turf', f.x, f.y + 4, 1, 1, 1.5, lift=1.3, shape='leaf', rest=16, glow=False); yield
        yield from me.run(f.x - 30, 92, 3); s.smash(); yield from me.swing(f, reach=60, act='chop', on=lambda q: c.hit(f.x - 6, f.y + 6, 22, 0, False, 16, 7)); f.flash = 2; c.flash = 1; me.push = (-1.5, 0, 6)
        for i in range(26): f.deep = 17 + round(34 * heavy((i + 1) / 26)); f.lean = .1 * math.sin(i * .8); c.rise_('goo', f.x, f.y + 5, 1, 1, 14, 1, 14) if i % 3 == 0 else None; c.burst('dirt', f.x, f.y + 5, 1, 2, 1.4, lift=1.5, shape='chip', rest=24, glow=False); yield
        f.hidden = True; c.thud(f.x, f.y + 2, 1.8); c.jolt = 6; mound = {(x, y): 'u' if (x * 3 + y * 7) % 5 else 'o' for x in range(-20, 21) for y in range(-7, 5) if (x / 20) ** 2 + (y / (7 if y < 0 else 4)) ** 2 < 1}; club = rot(Cell({(x, y): 'u' if x < 1 else 'w' for x in range(-3, 4) for y in range(-20, 1) if abs(x) < 1.6 + -y * .11}), 14); c.floor(Cell(ink(mound)), f.x, f.y + 2); t0 = c.t; x, y = f.x, f.y; c.each.append(lambda sc, t: sc.put(bend(Cell(ink(club.px)), .1 * math.sin((t - t0) * 1.2) * max(0, 1 - (t - t0) / 16)), x + 6, y + 1, shadow=False)); yield from me.stand(60)
    c.run(play(), n=285); return c
def wolves():                                   # the one at your back leaps: step aside and it flies into its own leader
    c = set_(w=192); T = H.WOLF; W = lambda n: H.old('wolves', n, T); me = c.hero(82, 78); f = Fig(c, W('walk1_r'), 134, 78, 'left'); a = Fig(c, W('walk1_r'), 176, 58, 'left'); b = Fig(c, W('walk1_r'), 20, 70, 'right'); s = Sign(c, f); f.base = Cell({p: ('r' if v == 'u' and p[1] < -12 and (p[0] + p[1]) % 3 == 0 else v) for p, v in f.base.px.items()}); own = f.base
    def trot(q, x, y, v=1.6):
        q.dir = 'right' if x > q.x else 'left'
        while math.hypot(x - q.x, y - q.y) > v: d = math.hypot(x - q.x, y - q.y); q.x += (x - q.x) / d * v; q.y += (y - q.y) / d * v; q.steps += 1; q.base = W('walk1_r' if q.steps // 5 % 2 else 'walk2_r') if q is not f else own; q.lift = (0, 1, 1, 0)[q.steps // 3 % 4]; yield
        q.x, q.y, q.lift = x, y, 0; q.base = own if q is f else W('walk1_r')
    def leap(q, way, aside):                    # crouch, eyes on his back, the jump; he rolls off the line, the leader stands in it
        q.dir = 'right' if way > 0 else 'left'; q.calm = False; q.base = W('wind_r')
        for i in range(15): q.shake = i > 9; c.burst('dirt', q.x - way * 10, q.y, 1, 1, 1.3, 180 if way > 0 else 0, 50, lift=1, shape='chip', rest=14, glow=False) if i % 4 == 0 else None; yield
        q.shake = 0; q.base = W('hit_r'); c.dust(q.x - way * 8, q.y, 8, -way); x0, y0 = q.x, q.y; x1 = f.x - way * 20; n = max(12, round(abs(x1 - x0) / 6)); c.go(aside)
        for i in range(n): k = (i + 1) / n; q.x = x0 + (x1 - x0) * k; q.y = y0 + (78 - y0) * k; q.lift = 4 * 15 * k * (1 - k) + 5 * k; c.ghost(q, 'n', 5) if i % 3 == 1 else None; yield
        c.hit(f.x - way * 8, f.y + 1, 14, 0 if way > 0 else 180, False, 16, 6); c.jolt = 6; s.step(); f.flash = 2; f.calm = False; f.base = W('hit_r'); c.burst('turf', f.x, f.y, 1, 10, 1.9, lift=1.6, shape='leaf', rest=24, glow=False); xf, xq = f.x, q.x
        for i in range(12): u = out((i + 1) / 12); f.x = xf + way * 9 * u; q.x = xq - way * 13 * u; q.lift = 5 * (1 - u) + 10 * u * (1 - u); q.turn = -way * 40 * math.sin(u * math.pi); f.lean = .3 * (1 - u) * (1 if (way > 0) == (f.dir == 'right') else -1); yield
        q.turn = q.lift = 0; f.base = own; f.dir = 'left' if q.x < f.x else 'right'; yield from f.wind(4, -.16); f.base = W('hit_r'); yield from f.blow(5, 5 * (1 if f.dir == 'right' else -1)); f.base = own; f.calm = True; q.base = W('walk1_r'); q.calm = True
    def play():
        yield from me.stand(8); me.dir = 'right'
        yield from leap(b, 1, delay(6, me.roll('down', 14))); c.go(trot(b, 24, 58, 2.4)); yield from wait(3); me.act = 'idle'; yield from me.run(me.x + 26, 91, 3); yield from me.run(172 - 6, 82, 3); me.dir = 'left'; c.go(trot(f, 104, 78, 1.8)); yield from trot(a, 186, 74, 2); yield from me.stand(2)
        yield from leap(a, -1, delay(3, me.roll('up', 26))); c.go(trot(a, 178, 58, 2)); f.dir = 'right'; me.dir = 'left'; c.go(trot(b, 16, 78, 1.6)); yield from me.run(74, 56, 3.2); yield from me.run(58, 76, 3); me.dir = 'right'; f.dir = 'left'; yield from me.stand(2)
        yield from leap(b, 1, delay(3, me.roll('up', 24))); c.go(trot(b, 26, 60, 2.4)); me.dir = 'right'; c.go(me.walk(me.x, 78, 1.6, turn=False)); yield from trot(f, 134, 78, 1.8); f.dir = 'left'; me.dir = 'right'; yield from me.stand(2)
        f.calm = False; f.base = W('wind_r'); a.lean = b.lean = -.1
        for i in range(17): f.shake = i > 8; c.rise_('smoke', f.x - 16, f.y + 1, 8, 1, 2, .5, 14, shape='flake') if i % 3 == 0 else None; yield
        f.shake = 0; f.base = W('hit_r'); x0 = f.x; s.smash(); c.go(me.thrust(reach=90))
        for i in range(8): k = (i + 1) / 8; f.x = x0 + (me.x + 24 - x0) * k; f.lift = 4 * 14 * k * (1 - k) + 7 * k; c.ghost(f, 'n', 5) if i % 2 else None; yield
        c.hit(f.x - 10, f.y + 1, 16, 0, False, 26, 9); c.flash = 2; c.jolt = 7; yield; xf = f.x; f.base = W('dead')
        for i in range(10): u = out((i + 1) / 10); f.x = xf + 16 * u; f.lift = 7 * (1 - u) + 14 * u * (1 - u); yield
        f.lift = 0; c.thud(f.x + 4, f.y, 1); c.burst('blood', f.x, f.y, 8, 14, 2.4, 0, 140, lift=1.4); yield from wait(12); c.pool(f.x + 6, f.y, 10)
        for q, x in ((a, 230), (b, -40)): c.go(run(q, x))
        yield from me.stand(60)
    def run(q, x):
        q.dir = 'right' if x > q.x else 'left'; yield from q.wind(8)
        while abs(q.x - x) > 4: q.x += 3 if x > q.x else -3; q.lift = abs(math.sin(q.x * .16)) * 5; q.base = W('walk1_r' if int(q.x) // 9 % 2 else 'hit_r'); c.burst('turf', q.x, q.y, 1, 1, 1.4, lift=1.3, shape='leaf', rest=14, glow=False); yield
        q.hidden = True
    c.run(play(), n=375); return c
def cobra():
    c = set_(); me = c.hero(34, 76); f = Fig(c, K(B.cob_c()), 142, 76, 'left'); s = Sign(c, f); own = f.base; pools = (112, 92, 72)
    def spit(x):
        yield from f.wind(8); c.go(f.blow(6, -2)); f.x += 2; c.burst('poison', f.x - 12, f.y, 26, 8, 2, 180, 60); q = c.shot(Cell(ink({(i, j): 'p' if i < 1 else 'i' for i in range(-1, 3) for j in range(-1, 2)}), True), f.x - 12, 76, (x - f.x + 12) / 14, .15, lift=26, n=14, high=16); yield from wait(14); c.floor(Cell({(i, j): 'p' if (i / 10) ** 2 + (j / 4) ** 2 < .75 else 'n' for i in range(-12, 13) for j in range(-5, 6) if (i / 10) ** 2 + (j / 4) ** 2 < 1 + .2 * math.sin(i * 2)}), x, 78); c.burst('poison', x, 78, 1, 12, 1.6, lift=1.7, rest=4)
    def bubble():
        while not f.hidden: c.rise_('poison', random.choice(pools), 78, 1, 1, 7, .5, 12, shape='dot') if c.t > 40 and c.t % 5 == 0 else None; yield
    def play():
        c.go(bubble())
        for x in pools: yield from spit(x)
        yield from me.stand(4); c.go(me.walk(24, 76, .8, turn=False)); top = min(y for _, y in own.px)
        for i, x in enumerate(pools):
            yield from f.walk(x, 77, 1.9); f.lift = 0; s.step(); f.flash = 1; c.burst('poison', f.x, f.y, 5, 14, 1.9, lift=1.8); c.jolt = 2
            eaten = {'g': 'p', 'l': 'i'}; f.base = Cell({p: (eaten.get(v, v) if p[1] > top * (i + 1) / 3 or (p[0] * 5 + p[1] * 3) % 7 < i * 2 else v) for p, v in own.px.items()})
            q = f.cell(); r = random.Random(i); rag = [p for p in q.px if p[1] < -8]; [c.pieces.append(Piece(ink({(u, v): 'l' if v == 0 else 'g' for u, v in ((0, 0), (1, 0), (2, 0), (3, 0), (1, 1), (2, 1), (3, 1), (4, 1), (2, 2), (5, 2))}), f.x + p[0], f.y, -p[1], r.uniform(-1, 1.4), .2, 1.6, .16, .2, 24)) for p in r.sample(rag, 4)]
        yield from f.wind(10); s.smash(); yield from me.run(f.x - 26, 76, 2.8); yield from me.swing(f, reach=60, on=lambda q: c.hit(f.x - 4, f.y, 18, 0, False, 6, 7)); c.flash = 1; c.burst('poison', f.x, f.y, 18, 30, 2.8, lift=2, life=30); f.calm = False; f.base = f.base.recolour({'g': 'p', 'l': 'i', 'n': 'p', 's': 'i'}); c.go(me.roll('left', 22))
        t0 = c.t; x = f.x; c.each.append(lambda sc, t: sc.flat(Cell({(i, j): 'p' if (i / 24) ** 2 + (j / 6) ** 2 < .7 * min(1, (t - t0) / 26) else 'n' for i in range(-30, 31) for j in range(-8, 9) if (i / 24) ** 2 + (j / 6) ** 2 < min(1, (t - t0) / 26) * (1 + .15 * math.sin(i * 1.7))}), x, 77))
        for i in range(30): k = heavy((i + 1) / 30); f.sy = max(.08, 1 - k * .95); f.sx = 1 + k * .6; f.lean = .1 * math.sin(i * .7) * (1 - k); c.rise_('poison', f.x, f.y + 1, 6, 1, 12, .9, 16, shape='flake'); yield
        f.hidden = True; me.dir = 'right'; sk = Cell(ink({(i, -(1 if i % 2 else 2)): 'W' if i % 3 else 'y' for i in range(-14, 12)} | {(-15 + i, -j): 'W' for i in range(5) for j in range(1, 5)} | {(-14, -3): 'k', (-12, -3): 'k'})); c.each.append(lambda sc, t: sc.put(sk, x, 77, shadow=False))
        for i in range(55): c.rise_('poison', x, 79, 1, 1, 18, .5, 14, shape='dot') if i % 4 == 0 else None; yield
    c.run(play(), n=258); return c
def sackman():
    c = set_(w=192); me = c.hero(36, 78); f = Fig(c, K(G.sac_a()), 152, 78, 'left'); s = Sign(c, f); own = f.base
    def spin(x, n, r):
        x0 = f.x; f.calm = False
        for i in range(n):
            a = i * r; f.x = x0 + (x - x0) * (i + 1) / n; k = math.cos(a); f.sx = max(.35, abs(k)); f.dir = 'left' if k > 0 else 'right'; f.lift = abs(math.sin(a)) * 2
            c.each.append((lambda t0, a, x: lambda sc, t: sc.put(Cell(ink({(round(math.cos(a + q * .09) * (25 - q * .06)), round(math.sin(a + q * .09) * 8)): 'W' if q < 14 else 'y' for q in range(24)}), True), x, f.y + 2, lift=13, shadow=False, z=3 if math.sin(a) > 0 else -4) if 0 <= t - t0 < 2 else None)(c.t, a, f.x)); c.burst('turf', f.x, f.y, 1, 1, 2.2, lift=1.4, shape='leaf', rest=14, glow=False); c.dust(f.x, f.y, 5, 1 if i % 2 else -1) if i % 6 == 0 else None; yield
        f.sx = 1; f.lift = 0; f.calm = True
    def play():
        yield from f.wind(12, -.2); yield from par(spin(66, 24, .95), delay(9, me.roll('up', 34))); f.dir = 'left'; s.step(); yield from f.wind(6, .15)
        me.dir = 'right'; yield from par(spin(132, 26, .8), delay(2, me.walk(66, 60, 1))); f.dir = 'left'; s.step(); yield from f.wind(6, .2); yield from par(spin(96, 26, .55), me.walk(48, 76, 1.4)); s.step(); f.dir = 'left'; f.calm = False; me.dir = 'right'
        for i in range(26): f.lean = .32 * math.sin(i * .42); f.x += math.cos(i * .42) * .9; yield
        f.lean = 0; yield from me.run(f.x - 26, 78, 3); s.smash(); yield from me.swing(f, reach=60, on=lambda q: c.hit(f.x - 5, f.y, 20, 0, False, 8, 6)); c.flash = 1; f.shake = 1
        for i in range(5): c.burst('splinter', f.x + (i % 2 * 12 - 6), f.y, 10 + i * 6, 5, 1.8, lift=1.3, streak=3); c.jolt = 2; yield from wait(3)
        f.shake = 0; shatter(c, f, 6, 1.3, None, 1.9, 60, 9); c.burst('splinter', f.x, f.y, 22, 34, 2.6, lift=2.2, life=44, g=.12, streak=4, rest=50); c.burst('blood', f.x, f.y, 16, 14, 2.2); c.thud(f.x, f.y, 1); c.jolt = 5; yield from me.roll('left', 30); me.dir = 'right'; yield from me.stand(60)
    c.run(play(), n=232); return c
def delay(n, g): yield from wait(n); yield from g
def butcher():
    c = set_(); me = c.hero(26, 78); f = Fig(c, K(E.but_b()), 122, 78, 'left'); s = Sign(c, f); tip = [None]
    HOOK = Cell(ink({(0, 0): 'W', (1, 0): 'W', (2, 0): 'y', (-1, 1): 'W', (-1, 2): 'W', (0, 3): 'W', (1, 3): 'y', (1, 2): 'W'}), True)
    def chain(sc, t):
        if tip[0] is None: return
        x, up = tip[0]; x1, u1 = f.x - 14, 18; n = max(1, int(abs(x1 - x) / 3)); px = {}
        for i in range(n): k = i / n; sag = math.sin(k * math.pi) * min(5, n * .3) * c.sag; px.update({(round(x + (x1 - x) * k), round(-(up + (u1 - up) * k - sag))): 'y' if i % 2 else 'b', (round(x + (x1 - x) * k) + 1, round(-(up + (u1 - up) * k - sag))): 'n'})
        sc.put(Cell(ink(px)), 0, f.y + 1, shadow=False, z=2); sc.put(HOOK, x, f.y + 2, lift=up, shadow=False, z=3)
    c.each.append(chain); c.sag = 1
    def play():
        yield from f.wind(13, -.26); c.go(f.blow(6, -4)); x0 = f.x - 14
        for i in range(9): tip[0] = (x0 + (me.x + 4 - x0) * out((i + 1) / 9), 14); yield
        c.hit(me.x + 2, me.y, 14, 180, True, 8, 3); me.flash = 2; c.sag = 0; yield from wait(6); f.lean = -.25; near = f.x - 24; x0 = me.x; me.act = 'hurt'; me.i = 0
        for j in range(3):
            a, b = x0 + (near - x0) * j / 3, x0 + (near - x0) * (j + 1) / 3; f.lean = -.3; c.sag = 0
            for i in range(8): me.x = a + (b - a) * out((i + 1) / 8); tip[0] = (me.x + 4, 14); c.burst('dirt', me.x, me.y, 1, 2, 1.2, 180, 70, lift=1, shape='flake', glow=False, rest=20); c.dust(me.x, me.y, 4, -1) if i == 1 else None; yield
            s.step(); c.sag = .5; yield from wait(4 if j < 2 else 14)
        tip[0] = None; s.smash(); c.flash = 2; c.go(me.thrust(f, reach=60, on=lambda q: None)); yield from wait(3); c.hit(f.x - 8, f.y, 18, 0, False, 20, 9); c.jolt = 7; yield from wait(9); f.shake = 1
        for i in range(10): c.burst('blood', f.x, f.y, 8 + i * 3, 3, 1.8, lift=1.2); yield
        q = f.cell(); f.hidden = True; x, y = f.x, f.y; t0 = c.t; cx = sum(p[0] for p in q.px) // len(q.px); L = {p: v for p, v in q.px.items() if p[0] + (p[1] % 4 < 2) <= cx}; R = {p: v for p, v in q.px.items() if p[0] + (p[1] % 4 < 2) > cx}
        for h, w in ((L, -1), (R, 1)): e = [p for p in h if (p[0] + w * -1, p[1]) not in h and (p[0] - w, p[1]) in q.px]; h.update({p: 'r' for p in e}); h.update({(p[0] + w, p[1]): 'W' if p[1] % 4 == 0 else 'i' for p in e if (p[0] + w, p[1]) in h})
        c.go(me.roll('left', 44))
        def fall(sc, t):
            k = heavy((t - t0) / 18)
            for h, w in ((L, -1), (R, 1)): sc.put(ground_(rot(Cell(h), w * 82 * k)) if k else Cell(h), x + w * 7 * k, y, z=w)
        c.each.append(fall); yield from wait(17); c.thud(x - 14, y, 1); c.thud(x + 16, y, 1); c.pool(x, y, 17); c.burst('meat', x, y, 6, 18, 2, lift=1.9, shape='chip', rest=60); yield from me.stand(60)
    c.run(play(), n=190); return c
def suit():
    c = set_(h=112); c.sc.sky = 16; me = c.hero(28, 80); f = Fig(c, K(Z.suit_h()), 92, 78, 'left'); s = Sign(c, f); own = f.base
    def gasp(up=1): c.burst('soul', f.x - 10, f.y, 34, 7, 1.2, 200, 90, lift=1, g=-.02, life=22, shape='flake')
    def play():
        c.cloud(94, 80, 58, 'p', 15); yield from me.stand(8); c.go(me.walk(40, 80, 1.1)); yield from wait(30); yield from me.run(66, 82, 2.6); yield from cut(me, f, stop=4); c.jolt = 3
        for i in range(12): f.x += 2.2 * (1 - i / 12); f.lift = 0; yield
        c.go(me.walk(60, 82, 1, turn=False)); me.dir = 'right'
        for i in range(3):
            f.calm = False; gasp(); s.step(); f.base = own.recolour(({}, {'b': 'p'}, {'b': 'p', 'n': 'p', 'y': 'i'})[i])
            for j in range(17 - 3 * i): f.lean = .12 * math.sin(j * (.6 + i * .25)); f.sy = 1 - .05 * abs(math.sin(j * .5)); yield
        s.smash(); s.due = -99; f.sy = 1; c.go(me.stand(100)); yield from f.topple(1, 11); f.base = own.recolour({'n': 'n', 'b': 'n', 'y': 'b'})
        for i in range(5):
            h = (13, 10, 8, 5, 3)[i]; n = (9, 8, 7, 6, 5)[i]; c.burst('soul', f.x + 22, f.y, 6, 5, 1.4, lift=1, shape='dot', life=14)
            for j in range(n): k = (j + 1) / n; f.lift = 4 * h * k * (1 - k); f.turn = 90 + (22 if i % 2 else -22) * math.sin(k * math.pi); f.x += .5 if i % 2 else -.3; yield
            f.lift = 0; f.turn = 90; c.thud(f.x + 14, f.y, .7 - i * .1); yield from wait(3 + i)
        lamp = [p for p, v in own.px.items() if v in 'sWo' and p[1] < -40]; c.go(light()); yield from wait(60)
    def light():
        x, y = f.x + 42, f.y + 2
        for i in range(44): c.bit(x + math.sin(i * .2) * 5, y, 6 + i * 1.1, 0, 0, .2, 0, 7, 'Wso', shape='chip'); yield
    c.run(play(), n=228); return c
def gunslinger():
    c = set_(w=192); me = c.hero(38, 78); f = Fig(c, K(D.gun_c()), 146, 78, 'left'); s = Sign(c, f, last=6); SHOT = Cell(ink({(0, 0): 'W', (1, 0): 's', (2, 0): 's', (3, 0): 'o', (4, 0): 'o'}), True)
    def shoot(up, sound=0):
        f.lean = -.14; x = f.x - 30; c.burst('spark', x, f.y, up, 9, 2.4, 180, 60, lift=.5, life=9); c.rise_('smoke', x, f.y, up, 3, 2, .6, 18, shape='chip'); c.bit(f.x - 6, f.y + 2, up, 1.1, .3, 1.8, .2, 24, 'sso', shape='dot', rest=40); q = c.shot(SHOT, x, 78, -5.6, 0, lift=up - 2, n=40); s.step(); c.jolt = 1; return q
    def play():
        yield from f.wind(9, -.1); f.calm = True
        for i in range(5):
            q = shoot(26 if i % 2 else 18)
            if i in (0, 3): yield from wait(4); yield from me.roll('up' if i == 0 else 'down', 24); me.dir = 'right'
            elif i == 1: c.go(gouges(q)); yield from wait(9)
            else: yield from wait(9)
        yield from me.stand(8); yield from f.wind(16, -.2); f.calm = True; q = shoot(18); yield from until(lambda: q.x < me.x + 40); c.go(me.swing()); yield from until(lambda: q.x < me.x + 24); q.cell = SHOT.flip(); q.dx = 7; clang(c, q.x, me.y + 1, 16, 0, 6); c.flash = 1
        yield from until(lambda: q.x > f.x - 10); q.gone = True; s.smash(); clang(c, f.x - 6, f.y + 1, 20, 0, 6); c.flash = 1; hot = f.base.recolour({'n': 'r', 'b': 'o', 'w': 'r'}); own = f.base; f.calm = False
        for i in range(6): w = 1 if i % 2 else -1; f.base = hot; f.lean = .26 * w; f.x += w * 3; f.lift = 3; c.hit(f.x + w * 5, f.y + 1, 12 + i * 5, 0 if w > 0 else 180, True, 11, 1); c.jolt = 4; yield from wait(3); f.base = own; f.lift = 0; yield from wait(4 if i < 4 else 2)
        c.flash = 2; c.stop = 3; q = f.cell(); hat = {p: v for p, v in q.px.items() if p[1] < -36}; f.base = Cell({p: v for p, v in f.base.px.items() if p[1] >= -36}); shatter(c, f, 14, 1.8, None, 1.9, 60); c.burst('spark', f.x, f.y, 20, 34, 4, lift=2, life=28); c.thud(f.x, f.y, 1.4); [c.smoke(f.x + d, f.y + 1, 11) for d in (-10, 8)]; h = Cell({(x, y + 38): v for (x, y), v in hat.items()}); x, y, t0 = f.x, f.y, c.t
        c.each.append(lambda sc, t: sc.put(rot(h, 24 * math.sin((t - t0) * .17) * max(0, 1 - (t - t0) / 60)), x + 8 * math.sin((t - t0) * .17) * max(0, 1 - (t - t0) / 70), y + 5, lift=max(0, 44 * (1 - (t - t0) / 58)), z=6)); yield from me.stand(80)
    def gouges(q): yield from until(lambda: q.x < 62); q.gone = True; c.burst('dirt', 58, 82, 1, 9, 1.6, lift=1.9, shape='chip', rest=20, glow=False); c.burst('turf', 58, 82, 1, 6, 1.6, lift=1.7, shape='leaf', rest=20, glow=False)
    c.run(play(), n=238); return c
def lumberjack():
    c = set_(w=192, h=112); me = c.hero(48, 98); f = Fig(c, K(D.lum_a()), 156, 96, 'left'); s = Sign(c, f); tree = prop('pine'); T = [0, True]; tx, ty = 78, 95
    c.each.append(lambda sc, t: sc.put(rot(tree, T[0]) if T[0] else tree, tx + (T[2] if len(T) > 2 else 0), ty, z=2) if T[1] else sc.put(prop('stump'), tx, ty, z=-1))
    def play():
        yield from me.stand(6); yield from f.wind(16, -.18); f.calm = False; saw = c.t
        while f.x > 120: f.x -= 2.6; f.lean = .16; f.lift = c.t % 2; c.burst('turf', f.x + 8, f.y, 1, 2, 1.7, 0, 70, lift=1.3, shape='leaf', rest=14, glow=False); c.rise_('smoke', f.x + 14, f.y, 44, 1, 2, .8, 20, shape='chip'); me.i = c.t // 16; yield
        f.lift = 0; c.jolt = 5; c.stop = 3; me.dir = 'right'
        for i in range(3):
            s.step() if i < 2 else None
            for j in range(13): f.shake = 1; c.burst('splinter', tx + 6, ty + 1, 13, 3, 2.5, 0, 80, lift=1.4, streak=3, life=18); T[0] = (1 if j % 2 else -1) * (.8 + i * .6); c.burst('leaf', tx, ty, 46, 1, 1.4, g=.05, life=40, shape='leaf', sway=.4, rest=14, glow=False) if j % 3 == 0 else None; yield
            if i < 2: f.lean = -.2; yield from wait(5)
        f.shake = 0; f.lean = .1; c.go(shove()); yield from wait(8); s.step(); f.dir = 'left'
        for i in range(17): T[0] = 86 * heavy((i + 1) / 17); f.lean = -.12; yield
        T[1] = True; s.smash(); c.flash = 2; c.stop = 7; c.jolt = 9; f.sy = .3; f.sx = 1.3; f.lean = 0; f.y = 101; c.each.append(lambda sc, t: sc.put(prop('stump'), tx - 6, ty, z=-3)); c.thud(f.x, f.y, 2.2); c.burst('leaf', f.x, f.y, 8, 40, 2.8, lift=2.2, g=.07, life=60, shape='leaf', drag=.95, sway=.4, rest=30, glow=False); c.burst('spark', f.x, f.y, 6, 20, 3.4, lift=1.8); c.burst('stone', f.x, f.y, 6, 12, 2.4, lift=2.2, shape='chip', rest=50); yield
        for i in range(60): c.rise_('smoke', f.x + 6, f.y + 1, 8, 1, 4, .9, 26, shape='chip') if i % 3 == 0 else None; c.burst('spark', f.x - 6, f.y, 6, 5, 1.8, lift=1, life=10) if i in (14, 27, 33) else None; me.i = c.t // 16; yield
    def shove(): yield from me.run(tx - 20, 97, 2.4); yield from me.swing(); c.hit(tx - 4, ty + 1, 16, 0, True, 6, 3)
    c.run(play(), n=212); return c
def cursed():
    c = set_(w=192); me = c.hero(56, 78); f = Fig(c, K(Z.cur_a()), 120, 78, 'left'); s = Sign(c, f); own = f.base
    def cut_(reach, roll):
        yield from f.wind(11, -.22); a0, a1 = -70, 60; px = {}
        for i in range(220):
            t = i / 219; a = math.radians(a0 + (a1 - a0) * t); w = 9 * t ** 1.3 * min(1, (1 - t) * 8) ** .5
            for j in range(int(w * 2)): r = reach - j / 2; px[-round(math.cos(a) * r), round(math.sin(a) * r * .6)] = 'k' if j < 3 else 'w' if j < w else 'r'
        px = {q: v for q, v in px.items() if sum((q[0] + u, q[1] + v2) in px for u, v2 in ((1, 0), (-1, 0), (0, 1), (0, -1))) > 1}
        thin = {q: 'r' for q in px if (q[0] + q[1]) % 2 and math.hypot(q[0], q[1] / .6) > reach - 3}; c.go(f.blow(7, -5)); fx(c, [Cell(px, True), Cell(px, True), Cell(thin, True)], f.x, f.y, 16, 2, 4); c.gouge(f.x - reach * .8, f.y + 5, 160, 18); c.burst('blood', f.x - reach * .7, f.y, 10, 8, 2, 180, 90); yield from me.roll(*roll); me.dir = 'right'; s.step(); yield from f.walk(120, 78, 1.1, turn=False)
    def play():
        yield from me.stand(6); yield from cut_(38, ('left', 12)); yield from cut_(50, ('left', 14)); yield from cut_(62, ('left', 14)); f.calm = False; hand = (f.x + 24, f.y + 2)
        for i in range(14): f.shake = 1; f.lean = -.02 * i; yield
        s.smash(); c.flash = 2; c.stop = 5; c.jolt = 5; yield; q = own; bones = own.recolour({'u': 'n', 'r': 'w', 's': 'y', 'e': 'y', 'o': 'b', 'n': 'k', 'b': 'n'})
        for i in range(42):
            k = i / 42; f.sx = 1 - .55 * k; f.sy = 1 - .12 * k; f.lean = -.15 * math.sin(i * .5) * (1 - k); f.base = bones if i > 20 and i % 4 < 2 or i > 32 else q
            for _ in range(3): c.bit(f.x + random.uniform(-6, 6), f.y + 1, random.uniform(8, 34), random.uniform(-1.4, .4), 0, random.uniform(-.2, .8), 0, 15, 'rrrw', streak=6, at=(hand[0], hand[1]))
            yield
        f.shake = 0; x, y = f.x, f.y; heap(c, f, 9, 14); c.burst('ash', x, y, 18, 26, 1.4, lift=1.4, g=.04, life=44, sway=.4, glow=False); t0 = c.t; sword = Cell(ink({(i, -j): ('r' if j % 5 == 2 and i == 0 else 'k' if i else 'w') for i in (-1, 0, 1) for j in range(2, 22)} | {(i, -22): 'r' for i in range(-3, 4)} | {(0, -j): 'w' for j in range(23, 28)}))
        c.each.append(lambda sc, t: sc.put(bend(sword, .12 * math.sin((t - t0) * .9) * max(0, 1 - max(0, t - t0 - 9) / 20)), hand[0], hand[1] - 2, lift=max(0, 60 - (t - t0) * 6.6), z=-2)); hat = Cell({(u, v + 30): w for (u, v), w in own.flip().px.items() if v < -29}); c.each.append(lambda sc, t: sc.put(rot(hat, 20 * math.sin((t - t0) * .15) * max(0, 1 - (t - t0) / 44)), x, y + 3, lift=max(0, 30 * (1 - (t - t0) / 42)), z=4))
        yield from wait(9); c.thud(*hand, .7); yield from me.stand(70)
    c.run(play(), n=228); return c
def berserker():                                # roll through under the axe: he hacks after you and takes off his own arm
    c = set_(h=104); me = c.hero(66, 88); D = E.DEEP; SX, SY = 6, -28; have = {'claw', 'low', 'back'}; mad = [0]; ang = [0.0]
    claw = P(); claw.limb(D, (5, -21, 2.2), (13, -17, 1.8), (18, -20, 1.5)); claw.art('W.W\nW.W', 18, -22); low = P(); low.limb(D, (-5, -20, 2.4), (-10, -13, 2), (-4, -9, 1.6)); low.art('W.W\nW.W', -3, -9); back = P(); back.limb(D, (-7, -28, 3.6), (-14, -25, 2.8), (-16, -32, 2.2)); E.axe(back, -16, -33, -112, 17)
    front = P(); E.axe(front, 14, -32, -40, 17); front.limb(D, (6, -28, 2.8), (12, -26, 2.2), (14, -32, 1.8)); blade = Cell({(x - SX, y - SY): v for (x, y), v in K(front).px.items()})
    def torso():                                # E.ber_b without its arms: legs, trunk, head and horns
        p = P(); p.limb(D, (3, -13, 2.8), (8, -8, 2), (5, -1, 1.6)); p.limb(D, (-3, -13, 3), (-8, -8, 2.2), (-8, -1, 1.6)); p.art('kWkW', 4, 0); p.art('kWkW', -10, 0); p.solid(E.ell(0, -18, 6.4, 7) | E.ell(0, -27, 10, 6), *D, d=2); [p.mark(E.tube((x, y, .5), (x + 6, y + 2, .5)), 'W') for x, y in ((-4, -24), (-4, -20), (-3, -16))]; p.shape(E.FUR, (-6, -14), (7, -14), (6, -6), (2, -9), (-2, -5), (-7, -8))
        p.solid(E.tube((2, -37, 2), (-5, -42, 1.5), (-5, -48, .6)), *E.BONE); p.art('..wrrrr...\n.wrrrrrrr.\nwrrkkrrrrr\nwrrkkkrrkk\nrrrksorrrr\nwrrkkrkkkk\n.wrrkWkWkW\n..wkkkkkk.\n..wrWkWkW.\n...wrrrr..', 1, -39); p.solid(E.tube((9, -38, 1.8), (14, -42, 1.4), (13, -47, .6)), *E.BONE); return K(p)
    trunk = torso(); stump = {'claw': (7, -21), 'low': (-7, -20), 'back': (-10, -28)}; PART = {'claw': K(claw), 'low': K(low), 'back': K(back)}
    def pose():                                 # the front arm behind the trunk while it is up, before it once it comes down
        px = {}; arm = {(x + SX, y + SY): v for (x, y), v in (rot(blade, ang[0]) if ang[0] else blade).px.items()}; over = abs(ang[0]) > 45
        if not over: px.update(arm)
        if 'claw' in have: px.update(PART['claw'].px)
        px.update(trunk.px)
        for n in ('low', 'back'): px.update(PART[n].px) if n in have else None
        for n, (x, y) in stump.items():
            if n not in have: px.update({(x + i, y + j): 'k' for i in range(-3, 4) for j in range(-3, 4) if abs(i) + abs(j) < 5}); px.update({(x + i, y + j): 'r' for i in range(-2, 3) for j in range(-2, 3) if abs(i) + abs(j) < 4}); px.update({(x, y): 'W', (x + 1, y): 'W', (x, y + 1): 's'})
        if over: px.update(arm)
        q = Cell(px); return q.recolour({'r': 'o', 'w': 'r', 'i': 's'}) if mad[0] and c.t % (12 - 3 * mad[0]) < 2 else q
    f = Fig(c, pose(), 100, 86, 'left'); s = Sign(c, f); side = lambda: 1 if f.dir == 'right' else -1
    def live():
        while True:
            if not f.hidden: f.base = pose()
            if mad[0] and c.t % max(1, 7 - 2 * mad[0]) == 0: c.rise_('blood', f.x, f.y + 1, 30, 1, 10, .9, 18, shape='flake')
            for n, (x, y) in stump.items():
                if n not in have and c.t % 4 == 0 and not f.turn: c.burst('blood', f.x + x * side(), f.y + 1, -y, 1, 1.1, 0 if x * side() > 0 else 180, 60, lift=.6, streak=3)
            yield
    def smear(a0, a1):                          # what the axe left in the air between two angles
        px = {}; lo, hi = sorted((a0, a1)); n = max(2, round((hi - lo) / 2))
        for i in range(n + 1):
            u = i / n; u = u if a1 > a0 else 1 - u; a = math.radians(lo + (hi - lo) * i / n - 48)
            for r in range(round(27 - 9 * u), 28): px[round(SX + math.cos(a) * r) * side(), round(SY + math.sin(a) * r)] = 'W' if r > 25 else 's' if u > .7 else 'o' if u > .35 else 'r'
        fx(c, [Cell(px, True), Cell({q: v for q, v in px.items() if (q[0] + q[1]) % 2}, True)], f.x, f.y, 0, 2, 4)
    def hack(part, to, way, n):                 # the axe goes up slowly; he is through before it falls; it finds an arm of his own
        f.calm = False
        for i in range(n): u = ease((i + 1) / (n * .75)); ang[0] = (-34 if to > 0 else 30) * u; f.lean = -.14 * u; f.shake = i > n - 5; yield
        f.shake = 0; c.go(me.roll(way, 58)); a0 = ang[0]; yield; yield
        for i in range(3): was = ang[0]; ang[0] = a0 + (to - a0) * out((i + 1) / 3); f.lean = .16; smear(was, ang[0]); yield
        have.discard(part); x, y = stump[part]; w = side(); mad[0] = min(3, mad[0] + 1); s.step(); c.hit(f.x + x * w, f.y + 1, -y, 0 if x * w > 0 else 180, False, 26, 6); c.jolt = 6; c.flash = 1
        z = PART[part].px; z = {(a * w, b): v for (a, b), v in z.items()}; mx = round(sum(a for a, _ in z) / len(z)); my = round(sum(b for _, b in z) / len(z)); c.pieces.append(Piece({(a - mx, b - my): v for (a, b), v in z.items()}, f.x + mx, f.y + 3, -my, (1 if x * w > 0 else -1) * 1.25, -.12 if part == 'low' else .1, 3.2, .24, .22, 260, .3))
        for i in range(9): f.lean = .16 * (1 - i / 9) + .05 * math.sin(i * 2); yield
        me.dir = 'left' if me.x > f.x else 'right'
        for i in range(7): ang[0] = to * (1 - ease((i + 1) / 7)); f.dir = ('right' if me.x > f.x else 'left') if i == 3 else f.dir; yield
        ang[0] = 0
    def play():
        c.go(live()); yield from me.stand(5); yield from cut(me, f, stop=3, right=False); mad[0] = 1; c.burst('blood', f.x, f.y, 30, 8, 1.6, lift=1.4); f.x = 100; yield from me.stand(3)
        yield from hack('claw', 74, 'right', 15); yield from hack('low', 128, 'left', 12); yield from hack('back', -98, 'right', 10)
        f.calm = False; mad[0] = 0; x0 = f.x; w = side()                 # one arm left: the axe goes up, further than he can hold it
        for i in range(30): u = ease((i + 1) / 26); ang[0] = -78 * u; f.lean = -.1 * u + .05 * math.sin(i * .8) * u; f.x = x0 - w * 3 * u + math.sin(i * .8); f.shake = i > 20; yield
        f.shake = 0; f.lean = 0; c.go(near(f.x)); up = s.spot()[1]; s.spot = lambda: (f.x - w * 20 * abs(f.turn) / 90, up + (f.y - 22 - up) * abs(f.turn) / 90); yield from f.topple(-w, 12); c.jolt = 8; c.dust(f.x - w * 30, f.y, 9, -w); yield from until(lambda: ready)
        s.smash(); yield from me.swing(act='chop'); x = f.x - w * 22; c.hit(x, f.y + 1, 8, 90, False, 30, 9); c.flash = 2; c.jolt = 8; c.burst('blood', x, f.y + 1, 6, 40, 3, lift=2.8, life=38, streak=7, rest=40); yield
        for i in range(22): c.burst('blood', x, f.y + 1, 6, 2, 1.2 * (1 - i / 26), 270, 60, lift=2.2 * (1 - i / 26), streak=5, rest=30); f.shake = i < 8; yield
        f.shake = 0; c.pool(x, f.y + 5, 19); yield from me.stand(60)
    ready = []
    def near(x0): yield from wait(9); yield from me.run(x0 - side() * 30, 94, 3); me.dir = 'up'; ready.append(1)
    c.run(play(), n=300); return c
def cowboy():
    c = set_(w=208, h=112); me = c.hero(70, 94); both = K(G.cow_b()); b = P(); G.bike(b, 'b'); [b.bone((-16 + i * 3, -17), (-20 + i * 2, -11)) for i in range(3)]; b.solid(G.tube((14, -22, 1.6), (18, -27, 1.4), (24, -26, .6)), *G.BONE); bike = K(b); r = P(); G.cow(r, 'b'); r.art(G.SKULL, -9, -45); r.art(G.HAT, -13, -51); r.limb(('k', 'w', 'u'), (-10, -32, 2.6), (-15, -25, 2.2), (-9, -21, 1.8)); man = Cell({(x + 4, y + 6): v for (x, y), v in K(r).px.items()}); f = Fig(c, both, 190, 88, 'left'); s = Sign(c, f); taut = [None]
    def rope(sc, t):
        if taut[0]: x0, u0 = f.x - 8, 34; x1, u1 = me.x, 14; sc.line(x0, f.y - u0, x1, me.y - u1, 's'); sc.line(x0, f.y - u0 + 1, x1, me.y - u1 + 1, 'o'); [sc.put(Cell(ink({(i, -j): 's' for i in range(-5, 6)}), True), me.x, me.y + 1, lift=12, shadow=False) for j in (0,)]
    c.each.append(rope)
    def ride(q, x, speed, turn=None):
        q.dir = 'right' if x > q.x else 'left'; w = 1 if x > q.x else -1; q.calm = False
        while abs(q.x - x) > speed: q.x += w * speed; q.lift = c.t % 4 < 2; q.lean = .1; c.dust(q.x - w * 18, q.y, 6, -w) if c.t % 3 == 0 else None; c.burst('dirt', q.x - w * 14, q.y, 1, 2, 2, 180 if w > 0 else 0, 60, lift=1.2, shape='chip', rest=12, glow=False); c.rise_('ember', q.x - w * 20, q.y, 8, 1, 2, .3, 9, shape='dot'); yield
        q.lift = 0
    def loop():
        for i in range(400):
            if not taut[0] and s.k == 0 and f.x > 90: a = c.t * .5; c.each.append((lambda t0, a: lambda sc, t: sc.put(Cell(ink({(round(math.cos(q / 12 * math.pi) * 10 + math.cos(a) * 3), round(math.sin(q / 12 * math.pi) * 3)): 's' if q % 3 else 'o' for q in range(24)})), f.x - 4, f.y + 1, lift=58, shadow=False) if t == t0 else None)(c.t + 1, a))
            yield
    def play():
        yield from ride(f, 132, 2.6); taut[0] = 1; s.step(); c.jolt = 2; me.dir = 'right'; me.act = 'hurt'
        for i in range(20): f.x += .9; me.x += .7 if i > 6 else 0; c.dust(f.x - 16, f.y, 6, -1) if i % 4 == 0 else None; c.burst('dirt', me.x, me.y, 1, 1, 1.4, 180, 60, lift=1, shape='flake', glow=False); f.dir = 'right'; f.lean = .16; yield
        yield from me.swing(); taut[0] = None; s.step(); c.hit(me.x + 16, me.y, 20, 0, True, 10, 5); f.base = bike; g = Fig(c, man, f.x, f.y, 'right'); s.act = g; f.lean = .3; c.go(away()); x0 = g.x
        for i in range(12): k = (i + 1) / 12; g.x = x0 - 22 * k; g.lift = 4 * 14 * k * (1 - k); g.turn = -90 * k; g.calm = False; yield
        g.lift = 0; g.turn = -90; c.thud(g.x - 10, g.y, 1.1); c.go(me.walk(62, 104, 1.2)); 
        for i in range(20): g.x -= .5; g.lift = i // 4 % 2; yield
        s.step(); c.go(dodge()); yield from until(lambda: abs(f.x - g.x + 6) < 12); s.smash(); c.flash = 2; c.stop = 7; c.jolt = 8; c.hit(g.x, g.y, 8, 180, False, 20, 7); f.lift = 9; shatter(c, g, 11, 1.7, None, 2.4, 60, 3, -1.2); c.burst('bone', g.x, g.y, 6, 20, 2.8, 180, 200, lift=2.2, shape='chip', rest=50); yield from me.stand(60)
    def away(): yield from ride(f, 236, 3.6); f.y = 89; yield from wait(16); f.wild = 1; yield from ride(f, -50, 5.2)
    def dodge(): me.dir = 'right'; yield from me.stand(200)
    c.go = (lambda go: lambda g: go(g))(c.go); c.run(play(), loop(), n=205); return c
def imp():
    c = set_(h=108); F = cells(os.path.join(HERE, '..', 'roster', 'imp', 'x.py')); me = c.hero(34, 88); Q = [Fig(c, F['walk1_r'], x, y, 'left') for x, y in ((104, 66), (148, 80), (108, 100))]; s = [Sign(c, q) for q in Q]; B = [F['fx_fireball1'].px, F['fx_fireball2'].px]; at = [None]
    def ball(sc, t):
        if at[0]: x, y, up = at[0]; sc.put(Cell(B[t // 2 % 2], True), x, y, lift=up, z=3); c.bit(x, y, up + 3, random.uniform(-.3, .3), 0, .6, 0, 12, 'ember', shape='flake')
    c.each.append(ball)
    def hold(q, n):
        q.base = F['wind_r']; q.sign.over = 16; at[0] = (q.x, q.y, 28)
        for i in range(n): q.lift = (0, 1, 2, 1)[i // 2 % 4]; at[0] = (q.x, q.y, 28 + q.lift); yield
        q.base = F['hit_r']; q.lift = 0; q.lean = .25
    def throw(a, b, n=11, x=None):
        x0, y0 = a.x, a.y; x1, y1 = b.x, b.y
        for i in range(n): k = (i + 1) / n; at[0] = (x0 + (x1 - x0) * k, y0 + (y1 - y0) * k, 26 + 4 * 14 * k * (1 - k)); yield
        a.base = F['walk1_r']
        if a in Q: a.sign.over = 0
    def play():
        c.go(me.walk(56, 88, .5))
        for i, (a, b) in enumerate(((0, 1), (1, 2), (2, 0))):
            yield from hold(Q[a], 14); yield from throw(Q[a], Q[b]); [g.step() for g in s]
        yield from hold(Q[0], 14); yield from throw(Q[0], Fake(me.x + 14, me.y), 8); c.go(me.swing()); at[0] = (me.x + 16, me.y, 14); yield; yield; yield
        c.hit(me.x + 16, me.y, 14, 0, True, 12, 6); c.flash = 1; [setattr(q, 'lean', -.2) for q in Q]; c.go(flee()); yield from throw(Fake(me.x + 16, me.y), Fake(118, 84), 9); at[0] = None; x, y = 118, 84; [g.smash() for g in s]; c.flash = 3; c.stop = 7; c.jolt = 9
        c.burst('ember', x, y, 8, 60, 4.2, lift=2.8, life=38, streak=6); c.burst('spark', x, y, 8, 24, 5, lift=1.6, life=20); [c.smoke(x + a, y + b, 13) for a, b in ((-16, 0), (0, 5), (16, 0), (0, -9))]; c.thud(x, y, 2); c.floor(Cell({(i, j): 'k' if (i / 26) ** 2 + (j / 10) ** 2 < .6 else 'n' for i in range(-34, 35) for j in range(-14, 15) if (i / 28) ** 2 + (j / 11) ** 2 < 1 + .2 * math.sin(math.atan2(j * 2.5, i) * 9)}), x, y)
        for i, q in enumerate(Q):
            q.hidden = True; d = math.hypot(q.x - x, q.y - y) or 1; soot = Cell({p: {'r': 'w', 'o': 'u', 's': 'o', 'u': 'w'}.get(v, v) for p, v in F['hit_r'].flip().px.items()}); mid = min(p[1] for p in soot.px) // 2; c.pieces.append(Piece({(a, b - mid): v for (a, b), v in soot.px.items()}, q.x, q.y, 14, (q.x - x) / d * 1.9 + .3, (q.y - y) / d * .2, 3.4 + i * .4, .26, .22 if i % 2 else -.22, 90, .2))
        for i in range(70): c.rise_('ember', x, y, 3, 1, 22, .8, 26, shape='dot') if i % 2 == 0 else None; me.act = 'idle' if me.act != 'swing' else me.act; yield
    def flee():
        yield
    c.run(play(), n=190); return c
class Fake:
    def __init__(s, x, y): s.x, s.y, s.base = x, y, None
ALL = dict(beekeeper=beekeeper, headless=headless, hag=hag, demon=demon, vultures=vultures, skeleton=skeleton, ogre=ogre, wolves=wolves, cobra=cobra, sackman=sackman, butcher=butcher, suit=suit, gunslinger=gunslinger, lumberjack=lumberjack, cursed=cursed, berserker=berserker, cowboy=cowboy, imp=imp)
if __name__ == '__main__':
    import traceback
    os.makedirs(f'{HERE}/kills', exist_ok=True)
    for n in sys.argv[1:] or ALL:
        try: c = ALL[n](); c.sc.save(f'{HERE}/kills/x.py', n)
        except Exception: print('FAILED', n); traceback.print_exc(limit=-2)
