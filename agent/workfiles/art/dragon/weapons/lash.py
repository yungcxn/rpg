# lash.py: chapter 4, the tail (plan: agent/plans/form-dragon.txt part 3, 4). a: a mind of its own, b: who is marked, c: three ends. the nine tails: lash_rig.py, the crack and what it does: lash_air.py
from lash_rig import *
def scene_(L, kind, x=90, y=84, dir='right'): c = Stage(); c.puff_dust = lambda *a, **q: puffs(c, *a, **q); c.lit = lambda *a, **q: lit_(c, *a, **q); me = Beast(c, x, y, L, dir); c.home = (x, y, dir); return c, me, Lash(c, me, kind=kind)
def arms(kind):
    def go(L):
        """he stands, it lives; walks; from the front and from behind; home"""
        c, me, T = scene_(L, kind); closes(c, T)
        def life():
            while True: z = c.t % 36; T.rat = (math.sin((z - 6) / 12 * math.pi) * math.sin(c.t * 2.1) if 6 < z < 18 else 0) * (L == 2); T.tight = max(0, math.sin(c.t / 40 * math.tau)); yield
        c.go_ = life(); c.each.append(lambda sc, t: next(c.go_))
        def g(): yield from me.stand(34); yield from me.go(26, 0); yield from me.turn('down'); yield from me.stand(10); yield from me.turn('up'); yield from me.stand(8); yield from me.turn('left'); yield from me.go(-26, 0); yield from me.turn('right')
        return closing(c, g(), 230, 6)
    return go
SCENES = dict(arms_a=arms('a'), arms_b=arms('b'), arms_c=arms('c'))
LEVELS = {}
# ---- the shapes alone. the tail comes in from past the left edge: somebody is there
from lash_air import *
from tail import coil, SNAPT
def alone(L, kind, x=-10, y=82, h=9): c = Stage(); c.lit = lambda *a, **q: lit_(c, *a, **q); T = Lash(c, None, L, root=(x, y, h), kind=kind); T.still = 1.; return c, T
def done(c, g, n): c.run(g(), n=n); c.sc._close(); return c.sc.frames[:n]
FLAT = {1: (0, 6, 0, -8, 1.45), 2: (0, 5, 0, -8, 1.25), 3: (0, 4, 0, -7, 1.2)}
def run_(T, L, X, Y, n=6):
    """the hump goes down the links, the end lies back on itself, and is thrown straight"""
    T.pin = None
    for i in range(n): T.hump = .08 + .74 * i / (n - 1); T.amp = (7, 10, 13)[L - 1] * min(1, (i + 1) / 2); yield
    for i in range(3): T.fold = (.45, .85, 1)[i]; T.hump = .9; T.amp *= .72; yield
    T.smear_on(); T.fold = 0; T.amp = 0; T.hump = -1; T.pin = (X, Y, 5, 1)
def shape_crack(L):
    c, T = alone(L, 'b'); X = (52, 72, 92)[L - 1]
    def g():
        T.to(FLAT[L], 1); yield from wait(6); yield from run_(T, L, X, 84); yield; crackle(c, X + 8 + 3 * L, 85, 6, 0, L); yield from wait(3); T.smear_off(); yield from wait(6); T.pin = None; T.to((0, 2, 0, -10, 1.), 14); yield from wait(60)
    return done(c, g, 78)
def shape_smear(L):
    c, T = alone(L, 'a', 60, 84, 10)
    def g():
        T.to((190, 30, 0, 40, 1.1), 1); yield from wait(6); T.smear_on(); T.to((0, 8, 0, -14, 1.35), 6, 'both', .3); yield from wait(7); T.smear_off(); yield from wait(12); T.smear_on(); T.to((-178, 4, 0, -10, 1.3), 6, 'both', .3); yield from wait(7); T.smear_off(); yield from wait(12)
    return done(c, g, 46)
def shape_line(L):
    """the mark walks out, bends; the turf splits along it; a crack at 40, 65, 90"""
    c = Stage(); c.lit = lambda *a, **q: lit_(c, *a, **q); W_ = [(24, 78), (62, 80), (90, 86), (118, 80)][:1 + L] ; far = [0.]; live = [True]; D = [0]; [D.append(D[-1] + math.dist(a, b)) for a, b in zip(W_, W_[1:])]
    def way():
        o = [W_[0]]
        for i in range(1, len(W_)):
            if far[0] >= D[i]: o.append(W_[i])
            else: u = (far[0] - D[i - 1]) / (D[i] - D[i - 1]); o.append((lerp(W_[i - 1][0], W_[i][0], u), lerp(W_[i - 1][1], W_[i][1], u))); break
        return o
    crease(c, way, lambda: live[0])
    def g():
        for i in range(24): far[0] = D[-1] * EASE['both']((i + 1) / 24); yield
        yield from wait(5); r = Rip(c, W_, L, life=66); live[0] = False
        for i in range(1, len(W_)):
            a = r.to; b = r.L * D[i] / D[-1]
            for j in range(3): r.to = lerp(a, b, (j + 1) / 3); yield
            (x0, y0), (x, y) = W_[i - 1], W_[i]; an = math.degrees(math.atan2((y - y0) / .7, x - x0)); cone(c, x, y, 5, an, L, (.7, .82, 1)[i - 1 + 3 - L]); lobes(c, x + 2, y + 1, an, L, .8); c.burst('turf', x, y, 1, 4 + L, 2, an, 200, lift=2, shape='leaf', rest=12, glow=False); held(c, 2 if i == len(W_) - 1 else 1); c.jolt = 2 + L
        yield from wait(80)
    return done(c, g, 100)
def shape_mark(L):
    """one, two, three splits on a small one and a big one; then all of them go"""
    c = Stage(); c.lit = lambda *a, **q: lit_(c, *a, **q); F = [Marked(c, 62, 84), Marked(c, 118, 84, big=True)]
    def g():
        yield from wait(5)
        for i in range(L):
            for f in F: f.flash = 2; f.shake = True; f.cut_()
            yield from wait(3); [setattr(f, 'shake', False) for f in F]; yield from wait(11)
        for i in range(10): [setattr(f, 'gape', i / 9) or setattr(f, 'shake', i > 5) for f in F]; yield
        for f in F: f.shake = False; f.burst_(-12, L)
        F[0].wreck(2.0, 3); F[1].stunned = 20; held(c, 2); yield from wait(24)
    return done(c, g, 40 + 14 * L)
def shape_zig(L):
    """one lash, nearest first, from split to split; each goes off as it is struck; who has none is passed by"""
    c = Stage(); c.lit = lambda *a, **q: lit_(c, *a, **q); at = [(46, 92), (84, 66), (122, 98), (160, 72)][:1 + L]; F = [Marked(c, x, y, big=(i == 3)) for i, (x, y) in enumerate(at)]; Foe(c, 88, 92); [f.cut_() for f in F for _ in range(1 + (f.big or L == 3))]
    def g():
        yield from wait(12); P = [(4, 74)] + [(f.x, f.y - f.high) for f in F]; Zig(c, P, L, 2)
        for a, f in zip(P, F): yield from wait(2); an = math.degrees(math.atan2(f.y - f.high - a[1], f.x - a[0])); f.burst_(an, L); f.big or f.wreck(2., 3, 1 if f.x > a[0] else -1); f.stunned = 16
        held(c, 2); yield from wait(30)
    return done(c, g, 44)
def shape_bore(L):
    """drawn in, wound tight, bored out straight along the turf, sprung open: a crack for each end"""
    c, T = alone(L, 'c', -6, 82, 10); X = (62, 84, 100)[L - 1]
    def g():
        T.to((0, 2, 0, 4, .75), 1); yield from wait(4)
        for i in range(16): u = EASE['both'](i / 15); T.wind = (1, 1.8, 2.6)[L - 1] * u; T.open = 1 - .97 * u; T.x_ = 0; T.root_ = (4 - 7 * u + (i > 9) * (i % 2), 82, 10); yield
        T.root_ = (2, 82, 8); r = Rip(c, [(28, 86), (X + 8, 86)], L, .75, 50); T.smear_on(); T.pin = (X, 84, 6, 1)
        for i in range(3): r.to = r.L * (i + 1) / 3; T.wind += .5; yield
        T.smear_off(); T.open = 1.5; T.wind = 0; T.paint(1); E = [(T.x + x + 8 * math.cos(q), T.y + y + 8 * math.sin(q), math.degrees(q)) for x, y, q in T.ends]
        for x, y, a in E if L > 1 else [(X + 16, 80, 0)]: cone(c, x, y + 6, 6, a, L, .72); lobes(c, x, y + 7, a, L, .7)
        held(c, 2); c.jolt = 4; yield from wait(10); T.pin = None; T.open = 1.; T.to((0, 2, 0, 4, .9), 14); yield from wait(30)
    return done(c, g, 60)
SCENES.update(shape_crack=shape_crack, shape_smear=shape_smear, shape_line=shape_line, shape_mark=shape_mark, shape_zig=shape_zig, shape_bore=shape_bore)
# ---- one blow of each set as black blocks, five key poses, ten frames each, no effect
def black(F):
    ground = {RGB['l'], RGB['g']}; o = []
    for f in F: q = Image.new('RGB', f.size, RGB['l']); a, b = f.load(), q.load(); [b.__setitem__((x, y), RGB['k']) for x in range(f.width) for y in range(f.height) if a[x, y] not in ground]; o.append(q)
    return o
def poses(kind, *K):
    def go(L):
        c, me, T = scene_(L, kind, 84, 84); me.shadow_ = me.steps_ = False
        def g():
            for body, tail, more in K:
                T.pin = None; T.arch_to = 0; T.wind = 0; T.open = 1.; T.head = None
                more and more(T, me, L); T.to(tail, 1, 'both', 0) if tail else T.rest(); yield from me.play(Key(body, 1)); yield from wait(9)
        c.run(g(), n=50); c.sc._close(); return black(c.sc.frames[:50])
    return go
def at_(dx, h=4, arch=0, **k):
    def f(T, me, L): T.pin = (me.x + dx * (.72, .86, 1)[L - 1], me.y + 1, h, 1); T.arch_to = arch; [setattr(T, a, b) for a, b in k.items()]
    return f
def turned_(d, **k): return lambda T, me, L: (setattr(me, 'dir', d), [setattr(T, a, b) for a, b in k.items()])
BITE = dict(chest=(3, 3), head=(6, 5), wing=.2)
from PIL import Image
SCENES.update(
    pose_a=poses('a', ({}, None, None), (dict(chest=(1, 0), head=(3, 1)), (180, 96, 0, -46, .8), None), (dict(hip=(-1, -1), chest=(2, 2), head=(5, 4), grin=1), (180, 12, 0, -14, 1.3), at_(-86, 6)), (BITE, (180, 24, 0, -30, 1.0), None), (dict(chest=(1, 1), head=(3, 2)), (180, -4, 0, 84, 1.), None)),
    pose_b=poses('b', ({}, None, None), (coil(), (180, 30, 0, 72, 1.05), None), (dict(hip=(0, -2), chest=(0, 1), head=(2, 2), wing=-.3), (180, 74, 0, 58, .95), None), ({**SNAPT}, (180, 120, 0, 60, 1.5), at_(84, 3, 26)), (dict(hip=(-1, 1), chest=(-1, 2), head=(1, 2), wing=.1), (180, 52, 0, 30, 1.05), None)),
    # c held: he wheels his back to them and lets go; from under or over him it would be no straight bore, and rude
    pose_c=poses('c', ({}, None, None), (coil(hip=(3, 3), chest=(2, 3)), (180, 4, 0, 6, .72), turned_('left', wind=2.2, open=.05)), (dict(hip=(-3, 0), chest=(-2, 2), head=(3, 3), wing=-.3), (180, 0, 0, 0, 1.4), at_(86, 7, wind=2.4, open=.05)), (dict(hip=(-3, 0), chest=(-2, 2), head=(2, 2), wing=-.4), (180, 0, 0, 0, 1.4), at_(86, 7, open=1.45)), (dict(chest=(-1, 2), head=(-2, 1)), (180, 14, 0, 10, 1.), turned_('right'))))
LEVELS.update(pose_a=(2,), pose_b=(2,), pose_c=(2,))
from lash_play import MOVES, closes, play_ as closing
SCENES = {n: SCENES[n] for n in ('arms_a', 'arms_b', 'arms_c', 'shape_crack', 'shape_smear', 'shape_line', 'shape_mark', 'shape_zig', 'shape_bore', 'pose_a', 'pose_b', 'pose_c')}
SCENES.update(MOVES); LEVELS.update({n: (2,) for n in MOVES if n.endswith('_big')}); LEVELS.update({n: (3,) for n in MOVES if n.endswith('_fight')}); LEVELS.update({n: (1,) for n in MOVES if n.endswith('_rule')})
