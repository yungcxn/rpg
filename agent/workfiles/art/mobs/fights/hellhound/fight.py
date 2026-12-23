# fight.py: how he is beaten: each head he shoots leaves a glowing stump; it grows back unless a cut burns it shut
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.join(HERE, '..'), HERE]
from moves import *
import draw
F = draw.load()
if F['_count'][0] > 24: sys.exit('over 24 body frames')
class Hound(Body):
    def __init__(s, c, x, y, dir): super().__init__(c, F, x, y, dir); s.heads = ['shut'] * 3; s.feet = ('run1', 'run2', 'run3'); s.per = 3; s.high = 14; s.w = 16; s.fever = None
    def name(s): return 'dead' if s.pose == 'dead' else f"{s.pose}_{'r' if s.dir in ('left', 'right') else s.dir[0]}"
    def cell(s):
        c = draw.whole(F, s.name(), s.heads, s.c.t); c = c.recolour(s.fever) if s.fever else c; c = breathe(c, s.c.t, 7) if s.pose == 'walk1' else c
        c = c.flip() if s.dir == 'left' else c; k = s.lean * (-1 if s.dir == 'left' else 1) if s.dir in ('left', 'right') else 0; return bend(c, k) if abs(k) > .02 else c
    def neck(s, i): x, y = draw.MOUNT[s.name()][i]; return s.x + (-x if s.dir == 'left' else x), s.y, -y
    def stand(s, n):
        s.pose = 'walk1'
        for _ in range(n): yield
    def jaws(s, how): s.heads = [how if h in ('open', 'shut') else h for h in s.heads]
class Loose(Act):                               # a head alone: thrown, then hopping on what is left of its neck
    def __init__(s, c, x, y, dir): super().__init__(c, F, x, y, dir); s.pose = 'fx_loose1'; s.high = 5; c.acts.append(s)
    def cell(s): d = 'r' if s.dir in ('left', 'right') else s.dir[0]; c = F['fx_rest'] if s.dead else F[f'{s.pose}_{d}']; return c.flip() if s.dir == 'left' else c
    def draw(s, sc):
        if s.dead:
            s.gone = getattr(s, 'gone', 0) + 1
            if s.gone < 46 or (s.gone < 58 and s.gone % 4 < 2): sc.put(s.cell(), s.x, s.y)
            return
        super().draw(sc)
    def thrown(s, x, y, n, h0): 
        a, b = s.x, s.y
        for i in range(1, n + 1): t = i / n; s.x, s.y, s.lift = a + (x - a) * t, b + (y - b) * t, h0 * (1 - t * t); s.pose = 'fx_loose1'; s.c.bit(s.x, s.y, s.lift + 5, 0, 0, .2, .16, 20, 'ember', streak=3); s.c.bit(s.x, s.y, s.lift + 4, 0, 0, 0, .2, 14, 'blood', streak=4) if i % 2 else None; yield
        s.lift = 0; s.c.thud(s.x, s.y, .6)
    def hop(s, x, y, far=12):                   # nearer to x, y in little leaps
        while math.hypot(x() - s.x, y() - s.y) > 13 and not s.dead:
            s.toward(x(), y()); d = math.hypot(x() - s.x, y() - s.y); u, v = (x() - s.x) / d, (y() - s.y) / d
            for i in range(6):
                if s.dead: return
                s.x += u * far / 6; s.y += v * far / 6; s.lift = 7 * math.sin((i + 1) / 6 * math.pi); s.pose = 'fx_loose1' if i < 4 else 'fx_loose2'; yield
            for _ in range(2): yield
    def drop(s): s.dead = True; s.lift = 0; s.c.dust(s.x, s.y, 5); s.c.burst('blood', s.x, s.y, 6, 8, 1.7, lift=1.3); s.c.rise_('smoke', s.x, s.y, 4, 5, 4, .8, 24)
def shoot(c, h, i, x, y, wind=9, n=8):          # the necks go back, one of them lets go of its head
    h.jaws('shut'); h.pose = 'wind'; h.heads[i] = 'open'; h.aim = -.18; suck(c, h, i); yield from h.pose_for('wind', wind, shake=4); h.jaws('open'); h.pose = 'shoot'; h.aim = 0; h.lean = .3; a, b, up = h.neck(i); u, v = WAY[h.dir]; way = {'right': 0, 'left': 180, 'down': 90, 'up': 270}[h.dir]; c.burst('ember', a, b, up, 16, 3, way, 80, lift=.9, life=18); c.burst('blood', a, b, up, 8, 2.6, way, 90, lift=1); c.dust(h.x - u * 10, h.y, 6, -u or 1); c.jolt = 3; h.heads[i] = 'glow'; h.burn[i] = c.t
    l = Loose(c, a, b, h.dir); c.blood(a, b, 1 if h.dir == 'right' else -1, up); h.out[i] = l; l.lift = up - 6; l.g = l.thrown(x, y, n, up - 6); c.live_heads.append(l); h.push = ({'left': 1.6, 'right': -1.6}.get(h.dir, 0), {'down': -1.2, 'up': 1.2}.get(h.dir, 0), 5); yield from h.pose_for('shoot', 7); h.jaws('shut')
def sear(c, h, i):                              # a cut on the glow: it hisses, it is shut, the head outside falls over
    a, b, up = h.neck(i); h.heads[i] = 'scar'; c.hit(a, b, up, 0, True, 14, 4); c.burst('ember', a, b, up, 12, 2, lift=1.6, life=26); [c.rise_('smoke', a, b + 1, up, 3, 4, 1.1, 26, shape='chip') for _ in range(3)]; c.smoke(a, b + 2, 8); c.smoke(a + 4, b + 2, 6); h.flash = 2; h.lean = -.25; c.jolt = 3; (h.sign.hit(), h.sign.step(sum(q == "scar" for q in h.heads))) if h.sign else None
    if h.out[i] and not h.out[i].dead: h.out[i].drop()
def suck(c, h, i):                              # he draws breath: sparks run into the mouth
    a, b, up = h.neck(i)
    for k in range(9): t = k * 2.4; c.bit(a + math.cos(t) * 13, b + 1, up + math.sin(t) * 11, -math.cos(t) * 1.3, 0, -math.sin(t) * 1.1, 0, 9, 'oosW', shape='dot', streak=3)
def gallop(c, h):                               # turf flies, his feet leave embers
    old = None
    while not h.dead:
        if h.pose != old and h.pose[:3] == 'run': u, v = WAY[h.dir]; c.dust(h.x - u * 14, h.y, 5, -u or 1); c.burst('turf', h.x - u * 12, h.y, 1, 4, 1.7, 180 if u > 0 else 0, 80, lift=1.4, shape='leaf', rest=16, glow=False); c.rise_('ember', h.x - u * 10, h.y, 1, 2, 9, .5, 18, shape='dot')
        old = h.pose; yield
RIBS = '''
..........W..WW..WW..W..........
........WW.WW..WW..WW.W....WWW..
.......W..W..W..W..W...W..WWWWW.
......WWWWWWWWWWWWWWWWWWWWWkWkWW
WWW.WWWyWyyWyyWyyWyyWyWWy.WWWWWW
.yWWWy.W..W..W..W..W..Wy...WkWkW
..yy...W..W..W..W..W..W....yWyW.
.......y..yy.yy.yy.y..y.........'''
def kill(c, h):                                 # the fire has no way out: it swells in him, then eats him from the head on
    yield from h.pose_for('walk1', 8, shake=8); h.sign.smash(); h.pose = 'fall'; c.thud(h.x, h.y, 1.2); c.stop = 3
    a, b = {'w': 'r', 'u': 'r', 'r': 'o', 'o': 's'}, {'w': 'o', 'u': 'o', 'r': 's', 'o': 'W', 'k': 'w'}
    for i in range(34):
        beat = max(2, 9 - i // 5); h.fever = (b if i > 24 else a) if i % beat < beat / 2 else (a if i > 24 else None); h.shake = i > 12; c.rise_('ember', h.x, h.y + 1, 12, 1 + i // 12, 18, 1, 24, shape='dot')
        yield
    h.shake = 0; h.fever = b; c.flash = 2; c.stop = 5; c.jolt = 8; yield
    for i in range(3):
        x, y, up = h.neck(i); c.burst('ember', x, y, up, 14, 3.6, (180 if h.dir == 'left' else 0) + (i - 1) * 40, 50, lift=1.6 + i * .4, life=30, streak=6)
    c.burst('ember', h.x, h.y, 14, 34, 2.8, lift=2.6, life=36); c.thud(h.x, h.y, 1.5); f = -1 if h.dir == 'left' else 1; x, y = h.x, h.y; c.floor(Cell({(i, j): 'k' if (i / 22) ** 2 + (j / 4) ** 2 < .7 else 'n' for i in range(-28, 29) for j in range(-6, 7) if (i / 26) ** 2 + (j / 5) ** 2 < 1 + .25 * math.sin(i * 1.1)}), x, y)
    r = RIBS.strip('\n').split('\n'); bones = Cell(ink({((i - 15) * f, j - 7): q for j, l in enumerate(r) for i, q in enumerate(l) if q != '.'})); t0 = c.t; c.each.append(lambda sc, t: sc.put(bones, x, y, shadow=False, z=-1) if t > t0 + 18 else None)
    yield from burn(c, h, 40, -f if f > 0 else -1)
    for i in range(40):
        if i % 3 == 0: c.rise_('ember', x, y, 4, 1, 16, .7, 28, shape='dot')
        if i % 14 == 0: c.smoke(x + (i % 3 - 1) * 8, y, 7)
        yield
def setup(c, h):
    h.burn, h.out, c.live_heads = [0] * 3, [None] * 3, []
def tend(c, h, me, bite=True):                  # stumps smoke and grow, loose heads hunt
    def g():
        while True:
            for i in range(3):
                age = c.t - h.burn[i]
                if h.heads[i] == 'glow':
                    if age % 3 == 0: a, b, up = h.neck(i); c.rise_('ember', a, b + 1, up + 3, 1, 2, .9, 16, shape='dot')
                    if age > h.grow: h.heads[i] = 'bud'; a, b, up = h.neck(i); c.burst('blood', a, b, up, 7, 1.6, lift=1.4)
                elif h.heads[i] == 'bud' and age > h.grow + 14: h.heads[i] = 'shut'; h.lean = .15; h.sign.drop(h.sign.k) if h.sign else None
            for l in list(c.live_heads):
                try: next(l.g)
                except StopIteration:
                    if l.dead or not me: c.live_heads.remove(l); continue
                    if math.hypot(me.x - l.x, me.y - l.y) < 15 and me.solid and bite and c.hearts == 3: me.hurt(l, 9); l.g = l.lunge('fx_loose2', 12)
                    elif c.hearts < 3: k = (h.out.index(l) if l in h.out else 0) * 16 - 8; l.g = l.hop(lambda: me.x + 30, lambda k=k: me.y + k, 9)   # one bite is enough to show it
                    else: l.g = l.hop(lambda: me.x, lambda: me.y)
            yield
    return g()
def fight():
    c = Show(208, 112); c.prop('bush', 196, 36); c.prop('tall', 12, 60); c.prop('rock', 14, 104); me = c.hero(40, 76); h = Hound(c, 158, 76, 'left'); setup(c, h); h.grow = 46; Sign(c, h)
    def cut_stump(i): return lambda f: sear(c, h, i)
    def mob():
        yield from h.stand(8); yield from shoot(c, h, 2, 78, 78); yield from h.stand(44); yield from until(lambda: h.heads[2] == 'shut'); yield from h.stand(6)      # one head: cut, and it grows again
        h.grow = 200; yield from shoot(c, h, 0, 84, 62, 8); yield from shoot(c, h, 1, 92, 92, 7)
        h.jaws('open'); yield from h.pose_for('wind', 9, shake=5); yield from h.walk(34, 78, 5.2); h.dir = 'right'; h.jaws('shut'); yield from h.pose_for('walk1', 4)                     # and the body comes itself
        yield from until(lambda: h.heads[0] == 'scar' and h.heads[1] == 'scar'); yield from h.pose_for('wind', 12, shake=6); h.jaws('open'); yield from h.leap('run2', 9, h.x + 34, 80, 10); yield from h.pose_for('run3', 6); h.dir = 'left'; yield from h.stand(5)
        yield from shoot(c, h, 2, me.x + 4, me.y, 10); yield from h.stand(10); yield from until(lambda: h.heads[2] == 'scar'); yield from kill(c, h)
    def hero():
        yield from me.stand(14); yield from until(lambda: c.live_heads and c.live_heads[0].x < 84); me.act = 'idle'; yield from me.stand(2); l = c.live_heads[0]; yield from until(lambda: math.hypot(l.x - me.x, l.y - me.y) < 25); yield from me.swing(l, on=lambda f: (f.hurt(me, 4), f.drop()))
        yield from me.walk(56, 76, 1); yield from until(lambda: h.pose == 'run1' or h.pose == 'run2'); yield from until(lambda: h.x < 112); yield from me.roll('down', 10); me.dir = 'left'
        yield from until(lambda: h.dir == 'right' and h.pose == 'walk1'); yield from me.walk(h.x + 34, 80, 2.4, turn=False); me.dir = 'left'
        yield from me.swing(h, reach=44, on=cut_stump(1)); yield from me.swing(h, reach=44, on=cut_stump(0)); yield from until(lambda: h.pose == 'wind'); yield from me.stand(8); yield from me.roll('left', 44); me.dir = 'right'
        yield from until(lambda: h.pose == 'wind' and h.dir == 'left'); yield from me.stand(6); yield from me.roll('right', 20); yield from me.walk(h.x - 30, 80, 2.4); me.dir = 'right'; yield from me.swing(h, reach=44, on=cut_stump(2)); yield; yield from me.roll('left', 30); me.dir = 'right'; yield from me.stand(60)
    c.run(tend(c, h, me), mob(), hero(), gallop(c, h), n=372); c.save(__file__)
def moves(dir):
    c = Show(136, 112); a, b = WAY[dir]; h = Hound(c, {'right': 56}.get(dir, 68), {'down': 62, 'up': 92}.get(dir, 76), dir); setup(c, h); h.grow = 40; x, y = h.x, h.y
    def mob():
        yield from h.stand(12); h.jaws('open')
        for i in range(36): h.pose = h.feet[i // 3 % 3]; yield
        h.jaws('shut'); yield from h.stand(5)
        for i in (2, 0, 1): yield from shoot(c, h, i, x + a * 54 + (i - 1) * 16 * abs(b), y + b * (40 if b > 0 else 62) + (i - 1) * 12 * abs(a), 8); h.x, h.y = x, y
        h.pose = 'walk1'
        yield from until(lambda: all(q == 'shut' for q in h.heads)); yield from h.stand(12); h.heads = ['glow'] * 3; h.burn = [c.t] * 3
        for i in range(3): yield from h.stand(5); sear(c, h, i)
        yield from h.stand(5); yield from h.pose_for('walk1', 6, shake=6); c.dust(h.x, h.y, 9); yield from h.pose_for('fall', 14); h.pose = 'dead'; h.dead = True; yield from (None for _ in range(20))
    c.run(tend(c, h, None), mob(), gallop(c, h), n=250); c.save(__file__, f'moves_{dir}')
if __name__ == '__main__': fight(); [moves(d) for d in ('down', 'right', 'up')]; sheet(__file__, F)
