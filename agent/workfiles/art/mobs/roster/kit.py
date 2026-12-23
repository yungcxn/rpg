# kit.py: a mob as the game would hold it: a few whole frames, moved, mirrored, lifted, flashed, never redrawn.
# <mob>/cells.txt   the frames (format: ../stage.py head). Names:
#   <pose>_d _r _u  facing down, right, up (left is right mirrored); no ending: one drawing for every side
#   the poses are yours; the usual set: walk1 walk2 (walk1 is the stand too) wind hit, and one dead (no ending)
#   fx_<name>       a small thing beside the body (arrow, bomb, flask), counted apart
#   part_<name>     never shown alone: a part for stack() below
# <mob>/fight.py:
#   import sys, os; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
#   from kit import *
#   F = frames(__file__, budget=14)        reads cells.txt; add = {name: Cell} for frames built by stack()
#   c = Clip(176, 96, night=False)         a frame is 2 game ticks (33 ms); at most 208x112
#   me = c.hero(40, 60, 'right'); foe = c.mob(F, 130, 60, 'left')
#   def hero(): ...yield from me.walk(80, 60)... / def mob(): ...
#   c.run(hero(), mob(), n=130); c.save(__file__); sheet(__file__, F)
# an act (me or foe) has x y dir pose lift shadow hidden solid, and moves by generators, one yield a frame:
#   stand(n)  walk(x, y, speed=1.2)  pose_for(pose, n, shake=0)  lunge(pose, n, dx, dy)  fast first, then settles
#   leap(pose, n, x, y, high)  thrown up and down in an arc     rise(n) / sink(n)  out of / into the ground
#   face(other)  hurt(from_act, push=10)  flash, blood, knocked back; starts by itself, no yield from needed
#   die(from_act)  the dead frame and its pool, by itself
# only me: run(x, y)  roll(dir)  swing(foe, ..)  one sword cut the way he faces: calls hurt on what it reaches
#   thrust the same with the long blade; me.hurt(foe) takes a heart off the bar (c.hearts shows it)
# until(lambda: ...)  waits for a condition.   c.t the frame now
# drawn things that live by themselves (start and forget): c.blood(x, y, way) c.dust(x, y, size) c.smoke(x, y, size)
#   c.spark(x, y) c.fire(x, y, n) c.cloud(x, y, n, 'g') c.spot(x, y, n, w)  a shadow on the ground, w grows to w
#   c.shot(cell, x, y, dx, dy, hit=[acts], lift=10, n=60, high=0)  flies; high: thrown in an arc; returns the shot:
#   .x .y .gone .dx .dy may be changed on the way.   c.prop('tree', x, y)   c.floor(cell, x, y) lies flat and stays
import math, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.dirname(HERE), os.path.join(os.path.dirname(HERE), 'ram'), os.path.join(os.path.dirname(HERE), 'hitman')]
import stage
from stage import Cell, Scene, cells, heart, ink, player, prop, slash, RGB, NIGHT, Image
import gore, importlib.util
_s = importlib.util.spec_from_file_location('ramkit', os.path.join(os.path.dirname(HERE), 'ram', 'kit.py')); _r = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_r); billow = _r.dust
FIRE = [c for n, c in sorted(cells(os.path.join(os.path.dirname(HERE), 'hitman', 'x.py')).items()) if n in ('fire1', 'fire2', 'fire3')]
WAY = {'right': (1, 0), 'left': (-1, 0), 'down': (0, 1), 'up': (0, -1)}
def out(t): return 1 - (1 - max(0, min(1, t))) ** 3
def stack(*parts):                                      # stack((cell, dx, dy), ..): parts laid over each other, a later one on top
    px = {}
    for cell, dx, dy in parts: px.update({(x + dx, y + dy): v for (x, y), v in cell.px.items()})
    return Cell(px)
def frames(script, budget=14, add={}):
    F = {**cells(script), **add}; body = [n for n in F if not n.startswith(('fx_', 'part_'))]
    n = len({tuple(sorted(F[b].px.items())) for b in body}); small = len([1 for f in F if f.startswith('fx_')])
    if n > budget: sys.exit(f'{n} body frames, the budget is {budget}: cut poses, never raise it')
    F['_count'] = (n, small); print(f'{n} body frames of {budget}, {small} small ones')
    return F
def until(test):
    while not test(): yield
class Act:
    def __init__(s, clip, F, x, y, dir, hp=99):
        s.c, s.F, s.x, s.y, s.dir, s.pose, s.lift, s.shadow, s.hidden, s.solid = clip, F, x, y, dir, 'walk1', 0, True, False, True
        s.flash = s.shake = s.steps = 0; s.push = (0, 0, 0); s.deep = 0; s.dead = False; s.high = 12; s.w = 8
        s.feet = ('walk1', 'walk2'); s.per = 5; s.stun = 0; s.tint = None; s.z = 0
    def cell(s):
        d = {'left': 'r'}.get(s.dir, s.dir[0]); n = f'{s.pose}_{d}'
        c = s.F[n if n in s.F else s.pose]
        return c.flip() if s.dir == 'left' else c
    def draw(s, sc):
        if s.hidden: return
        c = s.cell(); dx = (1 if s.c.t % 2 else -1) if s.shake else 0
        if s.tint: c = c.recolour(s.tint)
        if s.flash > 0: c = Cell({p: 'W' if v != 'k' else 'k' for p, v in c.px.items()}, True)
        if s.deep: c = Cell({(x, y + s.deep): v for (x, y), v in c.px.items() if y + s.deep <= 0}, c.glow)
        if s.dead: sc.flat(c, s.x, s.y) if s.F.get('dead') else None; return
        sc.put(c, s.x + dx, s.y, lift=s.lift, shadow=s.shadow and not s.deep, z=s.z)
    def tick(s):
        s.flash -= 1; vx, vy, n = s.push
        if n > 0: s.x += vx; s.y += vy; s.push = (vx * .72, vy * .72, n - 1)
    def stand(s, n):
        s.pose = s.feet[0]
        for _ in range(n): yield
    def pose_for(s, pose, n, shake=0):
        s.pose = pose
        for i in range(n): s.shake = i >= n - shake; yield
        s.shake = 0
    def toward(s, x, y): s.dir = ('right' if x > s.x else 'left') if abs(x - s.x) >= abs(y - s.y) else ('down' if y > s.y else 'up')
    def face(s, other): s.toward(other.x, other.y)
    def walk(s, x, y, speed=1.2, turn=True):
        if turn: s.toward(x, y)
        while math.hypot(x - s.x, y - s.y) > speed:
            d = math.hypot(x - s.x, y - s.y); s.x += (x - s.x) / d * speed; s.y += (y - s.y) / d * speed
            s.steps += 1; s.pose = s.feet[s.steps // s.per % len(s.feet)]; yield
        s.x, s.y = x, y; s.pose = s.feet[0]
    def lunge(s, pose, n, dx=0, dy=0):
        s.pose = pose; x, y = s.x, s.y
        for i in range(n): s.x, s.y = x + dx * out((i + 1) / n), y + dy * out((i + 1) / n); yield
    def leap(s, pose, n, x, y, high=20):
        s.pose = pose; a, b = s.x, s.y
        for i in range(1, n + 1): t = i / n; s.x, s.y, s.lift = a + (x - a) * t, b + (y - b) * t, 4 * high * t * (1 - t); yield
        s.lift = 0; s.c.dust(s.x, s.y, 5)
    def rise(s, n, tall=30):
        s.hidden = False
        for i in range(n): s.deep = round(tall * (1 - out((i + 1) / n))); yield
    def sink(s, n, tall=30):
        for i in range(n): s.deep = round(tall * ((i + 1) / n) ** 2); yield
        s.hidden, s.deep = True, 0
    def _away(s, by):
        d = math.hypot(s.x - by.x, s.y - by.y) or 1; return (s.x - by.x) / d, (s.y - by.y) / d
    def hurt(s, by, push=10, blood=True):
        if s.dead: return
        a, b = s._away(by); s.flash = 2; s.push = (a * push * .3, b * push * .3, 8); s.stun += 1
        if blood: s.c.blood(s.x, s.y, 1 if a >= 0 else -1, s.high)
    def die(s, by):
        if s.dead: return
        s.hurt(by, 12); s.lift = 0; s.dead = True; s.pose = 'dead'; s.c.pool(s.x, s.y)
class Hero(Act):
    def __init__(s, clip, x, y, dir): super().__init__(clip, {}, x, y, dir); s.act, s.i, s.cut, s.high = 'idle', 0, None, 13
    def cell(s): return player('flash' if s.flash > 0 else s.act, s.dir, s.i)
    def draw(s, sc):
        if s.hidden: return
        f, s.flash = s.flash, 0; keep = s.act
        c = player('hurt' if f > 0 else s.act, s.dir, 0 if f > 0 else s.i); s.flash = f
        sc.put(c, s.x, s.y, lift=s.lift)
        if s.cut and s.i in (1, 2, 3): sc.put(slash(s.dir, s.i), s.x, s.y, z=1, shadow=False)
    def stand(s, n):
        s.act = 'idle'
        for _ in range(n): s.i = s.c.t // 16; yield
    def walk(s, x, y, speed=1.3, turn=True, act='walk'):
        if turn: s.toward(x, y)
        while math.hypot(x - s.x, y - s.y) > speed:
            d = math.hypot(x - s.x, y - s.y); s.x += (x - s.x) / d * speed; s.y += (y - s.y) / d * speed
            s.act = act; s.steps += 1; s.i = s.steps // 3; yield
        s.x, s.y, s.act, s.i = x, y, 'idle', 0
    def run(s, x, y, speed=2.4): yield from s.walk(x, y, speed, act='run')
    def roll(s, dir, far=40):
        s.dir, s.act = dir, 'roll'; a, b = WAY[dir]; s.solid = False
        for i in range(12): s.i = min(8, i * 9 // 12); v = far * (out((i + 1) / 12) - out(i / 12)) * .5 + far / 24; s.x += a * v; s.y += b * v; s.solid = i >= 10; yield
        s.act, s.i, s.solid = 'idle', 0, True
    def swing(s, *foes, last=False, reach=26, act='swing', on=None):   # last: the cut that kills
        s.act = act; s.cut = act == 'swing'
        for i in range(10):
            s.i = (0, 0, 1, 1, 2, 2, 3, 3, 3, 3)[i]
            if i == 3:
                if foes and not any(math.hypot(f.x - s.x, f.y - s.y) <= reach and not f.hidden for f in foes): print(f'warning: the cut at frame {s.c.t} reaches nobody')
                for f in foes:
                    if math.hypot(f.x - s.x, f.y - s.y) <= reach and not f.hidden and not f.dead:
                        if on: on(f)
                        else: f.die(s) if last else f.hurt(s, 6)
            yield
        s.act, s.i, s.cut = 'idle', 0, None
    def thrust(s, *foes, **k): yield from s.swing(*foes, act='thrust', **k)
    def hurt(s, by, push=12, blood=True, harm=1): super().hurt(by, push, blood); s.c.hearts -= harm; s.c.lost = s.c.t
class Shot:
    def __init__(s, c, cell, x, y, dx, dy, hit, lift, n, high, on, spin):
        s.c, s.cell, s.x, s.y, s.dx, s.dy, s.hit, s.lift, s.n, s.high, s.on, s.spin, s.age, s.gone = c, cell, x, y, dx, dy, hit, lift, n, high, on, spin, 0, False
    def tick(s):
        if s.gone: return
        s.x += s.dx; s.y += s.dy; s.age += 1; t = s.age / s.n
        s.up = s.lift * (1 - t) + 4 * s.high * t * (1 - t) if s.high else s.lift
        for a in s.hit:
            if not s.high and a.solid and not a.dead and not a.hidden and abs(a.x - s.x) < a.w and abs(a.y - s.y) < 8:
                s.gone = True; a.hurt(s) if not s.on else s.on(a); return
        if s.age >= s.n: s.gone = True; s.on(None) if s.on and s.high else None
    def draw(s, sc):
        if s.gone or not s.age: return
        c = s.cell[s.age // s.spin % len(s.cell)] if isinstance(s.cell, (list, tuple)) else s.cell
        sc.put(c, s.x, s.y, lift=s.up)
class Clip:
    def __init__(s, w=176, h=96, night=False, seed=7, pond=None):
        if w > 208 or h > 112: sys.exit('a clip is at most 208x112')
        s.sc = Scene(w, h, night, seed); s.acts, s.live, s.still, s.lies, s.shots, s.t, s.hearts, s.full, s.lost = [], [], [], [], [], 0, 3, 3, -99
        s.each = []
        if pond: s.sc.pond(*pond)
    def hero(s, x, y, dir='right'): a = Hero(s, x, y, dir); s.acts.append(a); return a
    def mob(s, F, x, y, dir='left'): a = Act(s, F, x, y, dir); s.acts.append(a); return a
    def prop(s, name, x, y): s.still.append((prop(name), x, y))
    def floor(s, cell, x, y): s.lies.append((cell, x, y))
    def shot(s, cell, x, y, dx, dy, hit=(), lift=10, n=60, high=0, on=None, spin=3):
        q = Shot(s, cell, x, y, dx, dy, list(hit), lift, n, high, on, spin); s.shots.append(q); return q
    def _add(s, n, draw): s.live.append((s.t, n, draw))
    def blood(s, x, y, way=1, high=12): k = len(s.live); s._add(400, lambda t: gore.blood(s.sc, x, y, t, way, high, seed=k, n=5))
    def pool(s, x, y, size=12): s._add(400, lambda t: gore.puddle(s.sc, x, y, t, size))
    def dust(s, x, y, size=6, way=1):
        def d(t):
            k = min(1, .5 + t * .2) * (1 - (t / 21) ** 2)
            l = [q for q in ((-way * t * .4 - 5, size * k, t, t * .15), (5 + t * .4, size * .8 * k, t, t * .1)) if q[1] >= 4.2]
            if l: s.sc.put(billow(l, way), x, y, shadow=False)
        s._add(20, d)
    def smoke(s, x, y, size=11):
        def d(t):
            k = min(1, .45 + t * .2) * (1 - (t / 26) ** 2)
            c = billow([(-6, size * k, t, t * .5), (6, size * .9 * k, t, t * .4), (0, size * 1.1 * k, t, 6 + t * .6)])
            s.sc.put(c.recolour({'s': 'W', 'u': 'y'}), x, y, shadow=False, z=3)
        s._add(22, d)
    def spark(s, x, y):
        def d(t):
            px = {}
            for a, l in ((20, 9), (75, 7), (130, 10), (200, 8), (250, 6), (310, 9)):
                for r in range(round(l * t / 6), round(l * (t + 3) / 6)): px[round(math.cos(math.radians(a)) * r), round(math.sin(math.radians(a)) * r)] = 'W' if t < 3 else 's'
            if px: s.sc.over(Cell(ink(px) if t < 2 else px, True), x, y)
        s._add(6, d)
    def fire(s, x, y, n=30): s._add(n, lambda t: s.sc.put(FIRE[t // 3 % 3], x, y, shadow=False, z=-1))
    def cloud(s, x, y, n=60, letter='g', size=13, drift=0):    # a low cloud that stands, breathes and thins out
        low = {'g': 'n', 'p': 'n', 'l': 'g', 'y': 'b'}.get(letter, 'w')
        def d(t):
            k = min(1, .3 + t * .1) * min(1, (n - t) / 14)
            if k < .15: return
            px = {}                                               # gas: three flat drifts that slide over each other, their rims let the grass through
            for j, (dx, dy, w) in enumerate(((-6, 0, 1.25), (5, -5, 1.05), (1, -10, .75))):
                cx, r = dx + 3 * math.sin(t * .07 + j * 2.1), size * w * k
                for X in range(-34, 35):
                    for Y in range(-9, 10):
                        a = math.atan2(Y * 2.6, X); m = 1 + .13 * math.sin(3 * a + t * .09 + j) + .09 * math.sin(7 * a - t * .06 + j * 2)
                        d2 = math.hypot(X, Y * 2.6) / (r * m); q = (round(cx) + X, dy + Y)
                        if d2 < .62 or (d2 < 1 and (q[0] + q[1]) % 2 == 0): px[q] = low if Y > r * .16 else letter
            s.sc.put(Cell(px), x - drift * t, y, shadow=False, z=2)
        s._add(n, d)
    def spot(s, x, y, n, w=9):                                # x, y may be functions of the age
        def d(t):
            r = max(2, w * (t + 1) / n); a, b = (x(t) if callable(x) else x), (y(t) if callable(y) else y)
            s.sc.flat(Cell({(i, j): 'n' for i in range(-20, 21) for j in range(-9, 10) if (i / r) ** 2 + (j / (r * .42)) ** 2 <= 1}), a, b)
        s._add(n, d)
    def run(s, *scripts, n=130):
        scripts = list(scripts)
        for _ in range(n):
            for g in list(scripts):
                try: next(g)
                except StopIteration: scripts.remove(g)
            for a in s.acts: a.tick()
            for q in s.shots: q.tick()
            sc = s.sc; sc.frame()
            for a in s.lies: sc.flat(*a)
            for a in s.still: sc.put(*a)
            for t0, k, d in s.live:
                if 0 <= s.t - t0 < k: d(s.t - t0)
            for a in s.acts: a.draw(sc)
            for q in s.shots: q.draw(sc)
            for e in s.each: e(sc, s.t)
            if s.hearts < s.full:
                for i in range(s.full): sc.over(heart('full' if i < s.hearts else 'cracked' if s.t - s.lost < 8 and i == s.hearts else 'empty'), 12 + 15 * i, 18)
            s.t += 1
        if scripts: print(f'warning: {len(scripts)} script(s) still running at the last frame')
    def save(s, script, name='fight'): s.sc.save(script, name)
def sheet(script, F, cols=0):                                 # every frame the game would hold: rows by pose, sides across
    names = [n for n in F if not n.startswith(('part_', '_'))]; rows = {}
    for n in names:
        base, _, side = n.rpartition('_')
        if n.startswith('fx_'): rows.setdefault('~fx', []).append(n)
        elif side in ('d', 'r', 'u') and base: rows.setdefault({'d': 0, 'r': 1, 'u': 2}[side], []).append(n)
        else: rows.setdefault(8, []).append(n)
    box = lambda n: (min(x for x, _ in F[n].px), min(y for _, y in F[n].px), max(x for x, _ in F[n].px), max(y for _, y in F[n].px))
    lines = [rows[k] for k in sorted(rows, key=lambda k: 9 if k == '~fx' else k)]; W = H = 4; spots = []
    if '~fx' in rows:                                          # the small ones wrap at the width of the bodies' rows
        wide = lambda l: sum(box(n)[2] - box(n)[0] + 6 for n in l); most = max([300, *map(wide, lines[:-1])]); small = [[]]
        for n in lines.pop(): small.append([n]) if small[-1] and wide(small[-1] + [n]) > most else small[-1].append(n)
        lines += small
    for l in lines:
        up = max(-box(n)[1] for n in l); down = max(box(n)[3] for n in l); x = 5
        for n in l: b = box(n); spots.append((n, x - b[0], H + up)); x += b[2] - b[0] + 6
        W = max(W, x); H += up + down + 6
    s = Scene(W + 2, H + 2); s.frame()
    for n, x, y in spots: s.put(F[n], x, y, shadow=n[:3] != 'fx_' and n != 'dead')
    s._close(); d = os.path.dirname(os.path.abspath(script)); im = s.frames[0]; im.save(f'{d}/sheet.png')
    k = max(1, min(8, 1500 // im.width)); im.resize((im.width * k, im.height * k), 0).save(f'{d}/sheet_look.png')
    n, small = F['_count']; open(f'{d}/count.txt', 'w').write(f'{n} {small}\n'); print(f'sheet {im.size}, look at {k}x')
