# him.py: the player's own frames off the game's sheet, cut into parts and marked, and him as an actor who wears a level.
# a set of levels is a file with dress(h, fr, level) (brief: agent/plans/player-levels.txt). level 1 is today's man, never dressed.
import copy, functools, math, os, random, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.dont_write_bytecode = True
sys.path[:0] = [HERE, os.path.join(HERE, '..', '..', 'pirate')]
from scene import *                                  # Stage, Foe, Puff, slashmark, near, ahead, noise2, soft, kept, shape, lerp, EASE, ink, Cell, RGB, NIGHT, SHEET, cut
HOME = os.path.dirname(os.path.abspath(__file__))
import keys
from stage import SHEET, BACK, RGB, NIGHT, Scene, Cell, ink, cut, prop
R4 = lambda tx, ty=4: (tx, ty, 4, 1)
W4 = lambda tx, ty, n=4: (tx, ty, n, 3)
def F4(tx, ty): return dict(down=W4(tx, ty), up=W4(tx + 12, ty), right=W4(tx + 24, ty), left=W4(tx + 36, ty))
D4 = ('down', 'up', 'right', 'left')
STRIPS = dict(idle={d: (57 + 2 * i, 0, 2, 1) for i, d in enumerate(D4)}, walk={d: (33 + 6 * i, 0, 6, 1) for i, d in enumerate(D4)}, run={d: W4(10 + 18 * i, 11, 6) for i, d in enumerate(D4)},
    hurt={d: (65 + i, 0, 1, 1) for i, d in enumerate(D4)}, roll=dict(down=(9, 39, 9, 1), up=(0, 39, 9, 1), right=(18, 39, 9, 1)), swing=F4(0, 15),
    back=dict(down=W4(0, 17), up=W4(12, 17), right=R4(41), left=R4(45)), chop=dict(down=R4(49), up=R4(53), right=W4(24, 17), left=W4(36, 17)), thrust=dict(down=W4(48, 17), up=R4(69), right=W4(60, 17), left=W4(72, 17)),
    sweep=F4(8, 13), stab=F4(56, 13), back_cut=dict(down=W4(164, 9), up=W4(176, 9), right=W4(188, 9), left=W4(104, 11)), long_lunge=F4(116, 11), cleave=F4(116, 13), reap=F4(104, 17), hook=F4(104, 19), dash=F4(152, 19),
    spin=F4(104, 21), shiv=F4(104, 23), plunge=F4(104, 29), wellchain_whirl=F4(104, 66), shears_snap=F4(104, 34), boulderhead_slam=F4(104, 50), reach_jab=F4(104, 38), carry={d: (50 + 10 * i, 15, 6, 1) for i, d in enumerate(D4)})
class Frame:
    """one frame of his: px {(x, y): letter}, 0,0 the middle between his feet, y up the screen is minus
    part {(x, y): 'hair' 'face' 'cloth' 'tunic' 'leg' 'hand' 'ink'}; act dir i; roll: True for the tumble
    head (x0, x1, top, chin) of hair and face; neck (x, y) the middle of the first cloth row; hands [(x, y)];
    back -1 0 1 the side his back is on (right facing -1, left 1, else 0); hem the cloth's lowest row; feet the lowest row"""
def _letters(tx, ty, n, w, i):
    c = SHEET.crop(((tx + i * w) * 16, ty * 16, (tx + i * w + w) * 16, ty * 16 + 32)); p = c.load()
    return {(x - w * 8, y - 30): BACK[p[x, y][:3]] for x in range(w * 16) for y in range(32) if p[x, y][3] and p[x, y][:3] in BACK}
@functools.lru_cache(maxsize=None)
def frame(act, dir, i=0):
    S = STRIPS[act]; mirror = dir not in S; tx, ty, n, w = S['right' if mirror else dir]; px = _letters(tx, ty, n, w, i % n)
    if mirror: px = {(-1 - x, y): c for (x, y), c in px.items()}
    f = Frame(); f.px, f.act, f.dir, f.i, f.n, f.roll = px, act, dir, i % n, n, act == 'roll' and i % n not in (0, 8); f.back = {'right': -1, 'left': 1}.get(dir, 0)
    red = lambda y: [x for (x, b), c in px.items() if b == y and c == 'r']; ys = sorted({y for _, y in px}); f.feet = max(ys)
    neck = next((y for y in ys if len(red(y)) >= 3), None); f.part = {}
    if neck is None or f.roll: neck = None
    for (x, y), c in px.items():
        f.part[x, y] = 'ink' if c == 'k' else 'cloth' if c in 'rip' else ('hand' if c in 'oes' else 'hair') if neck is None else ('face' if c in 'oeWs' else 'hair') if y < neck or (y == neck and c in 'oeW') else 'hand' if c in 'oes' else 'leg' if y > f.feet - 4 else 'tunic'
    hd = [q for q, a in f.part.items() if a in ('hair', 'face')] or list(px); f.head = (min(x for x, _ in hd), max(x for x, _ in hd), min(y for _, y in hd), max(y for _, y in hd))
    cl = [q for q, a in f.part.items() if a == 'cloth']; r = red(neck) if neck is not None else [x for x, _ in cl] or [0]; f.neck = (round(sum(r) / len(r)), neck if neck is not None else f.head[3]); f.hem = max([y for _, y in cl] or [0])
    f.hands = _lumps([q for q, a in f.part.items() if a == 'hand']); return f
def _lumps(pts):
    todo = set(pts); out = []
    while todo:
        st = [todo.pop()]; g = list(st)
        while st:
            x, y = st.pop()
            for q in [(x + a, y + b) for a in (-1, 0, 1) for b in (-1, 0, 1)]:
                if q in todo: todo.remove(q); st.append(q); g.append(q)
        out.append((round(sum(x for x, _ in g) / len(g)), round(sum(y for _, y in g) / len(g))))
    return out
@functools.lru_cache(maxsize=None)
def blade(arc, dir, phase):                          # the Hedgecutter of level 1 as the game lays it over him, with its smear
    L = open(f'{HOME}/blades/{arc}_{"right" if dir == "left" else dir}.txt').read().split(); px = {(x - 34, y - 50): L[y][phase * 80 + x] for y in range(80) for x in range(80) if L[y][phase * 80 + x] not in '.?'}
    return {(-1 - x, y): c for (x, y), c in px.items()} if dir == 'left' else px
class Look:
    """what a dress hands back: behind (drawn under him, ink it yourself), body (his px, changed), front (over him), glow (over all, keeps its colours by night)"""
    def __init__(s, body, behind=None, front=None, glow=None): s.body, s.behind, s.front, s.glow = body, behind or {}, front or {}, glow or {}
    def all(s): return {**s.behind, **s.body, **s.front, **s.glow}
class Chain:                                         # cloth, hair, a strap: points that hang from a moving place, pulled by weight, wind and his way
    def __init__(s, n, seg=2.0, weight=.35, wind=(0, 0), damp=.82): s.n, s.seg, s.weight, s.wind, s.damp = n, seg, weight, wind, damp; s.p = None
    def tick(s, x, y, t=0, blow=(0, 0), floor=0):    # x, y: the place it hangs from in world px (y the height as minus); floor: the lowest y a point may reach
        if s.p is None or math.hypot(s.p[0][0] - x, s.p[0][1] - y) > 30: s.p = [[x, y + i * s.seg, 0, 0] for i in range(s.n)]
        s.p[0][:2] = [x, y]
        for i, q in enumerate(s.p[1:], 1):
            g = math.sin(t * .23 + i * .9) * .12 * i / s.n
            q[2] = (q[2] + s.wind[0] * (1 + g * 4) + blow[0] + g) * s.damp; q[3] = (q[3] + s.weight + s.wind[1] + blow[1]) * s.damp; q[0] += q[2]; q[1] = min(floor, q[1] + q[3])
        for _ in range(3):
            for a, b in zip(s.p, s.p[1:]):
                d = math.hypot(b[0] - a[0], b[1] - a[1]) or 1
                if d > s.seg: k = s.seg / d; b[0], b[1] = a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k
        return s
    def px(s, ox, oy, wide, tone):                   # as px round his ground point ox, oy; wide(k) and tone(k, across -1..1) with k 0 at the root, 1 at the end
        out = {}
        for i, (a, b) in enumerate(zip(s.p, s.p[1:])):
            for j in range(4):
                k = (i + j / 4) / (s.n - 1); x, y = lerp(a[0], b[0], j / 4) - ox, lerp(a[1], b[1], j / 4) - oy; d = math.hypot(b[0] - a[0], b[1] - a[1]) or 1; nx, ny = -(b[1] - a[1]) / d, (b[0] - a[0]) / d; w = wide(k)
                for m in range(max(1, math.ceil(w))): c = (m - (math.ceil(w) - 1) / 2); out[round(x + nx * c), round(y + ny * c)] = tone(k, c / max(.5, w / 2))
        return out
LIGHT = dict(l1=('swing', 5, 6, 12, 0, 11), l2=('back', 4, 6, 12, 0, 10), l3=('chop', 8, 7, 18, 7, 25), heavy=('chop', 14, 7, 20, 6, 24), heavy2=('sweep', 12, 7, 22, 7, 30), rise=('back_cut', 5, 6, 14, 0, 20), run=('thrust', 6, 8, 16, 16, 24))  # arc, wind up, out, recover, px of step, ticks till the next may start
class Man(Act):
    """him, wearing level `level` of set `S` (a module). h.mem is yours (a dict for chains and counts, new at each level); h.vx vy his px a frame, h.t frames lived"""
    def __init__(s, c, S, level, x, y, dir='right'):
        super().__init__(c, {}, x, y, dir); s.S, s.level, s.act, s.i, s.arc, s.ph, s.vx, s.vy, s.t, s.mem, s.last, s.phase0 = S, level, 'idle', 0, None, 0, 0, 0, 0, {}, (x, y), 0; s.over = []; c.acts.append(s); c.me = c.me or s
    @property
    def f(s): return -1 if s.dir == 'left' else 1
    def frame(s): return frame(s.act, s.dir, s.i)
    def look(s):
        fr = s.frame()
        if s.level < 2: return Look(dict(fr.px))
        return s.S.dress(s, fr, s.level)
    def tick(s):
        super().tick(); s.vx, s.vy = s.x - s.last[0], s.y - s.last[1]; s.last = (s.x, s.y); s.t += 1
        if s.act == 'idle': s.i = (s.t + s.phase0) // 20 % 2
        if s.level > 1 and hasattr(s.S, 'live'): s.S.live(s.c, s, s.level)
    def set_level(s, n): s.level = n; s.mem = {}
    def tell(s, what, *a):
        if s.level > 1 and hasattr(s.S, what): getattr(s.S, what)(s.c, s, s.level, *a)
    def draw(s, sc):
        if s.hidden: return
        q = s.look(); B = blade(s.arc, s.dir, s.ph) if s.arc else {}; under = B if s.dir == 'up' else {}; over = {} if s.dir == 'up' else B
        px = {**under, **q.behind, **q.body, **q.front}; lo = [x for (x, y) in frame(s.act, s.dir, s.i).px if y > -6] or [0]; r = max(5, (max(lo) - min(lo)) / 2 + 1) - min(4, s.lift * .15); m = (max(lo) + min(lo)) / 2
        sc.flat(Cell({(x, y): 'g' for x in range(-12, 13) for y in range(-2, 4) if ((x - m) / r) ** 2 + ((y - .5) / 2.4) ** 2 <= 1}), s.x, s.y)
        if s.flash > 0: px = {p: 'W' if v != 'k' else 'k' for p, v in px.items()}
        sc.put(Cell(px), s.x, s.y, lift=s.lift, shadow=False, z=s.z + .5)
        if q.glow and s.flash <= 0: sc.put(Cell(q.glow, True), s.x, s.y, lift=s.lift, shadow=False, z=s.z + .52)
        if over: sc.put(Cell(over, True), s.x, s.y, lift=s.lift, shadow=False, z=s.z + .55)
        for g in s.over: g(sc, s)
    def stand(s, n, dir=None):
        s.dir = dir or s.dir; s.act, s.arc = 'idle', None
        for _ in range(n): yield
    def go(s, dx=0, dy=0, run=False):                # the game's pace: walk 2 px a frame of the clip, run 3.5
        v = 3.5 if run else 2; s.toward(s.x + dx, s.y + dy); d = math.hypot(dx, dy); n = round(d / v); s.act, s.arc = 'run' if run else 'walk', None
        for k in range(n):
            s.x += dx / n; s.y += dy / n; s.i = k * (5 if run else 4) // 12 % 6
            if k * (5 if run else 4) % 36 < (5 if run else 4): s.tell('step', run)
            if run and k % 7 == 0: s.c.dust(s.x - 5 * s.f, s.y, 4, s.f)
            yield
        s.act = 'idle'
    def roll(s, dx=60, n=14):
        s.dir = 'right' if dx > 0 else 'left'; s.act, s.arc = 'roll', None; s.solid = False; s.tell('rolled'); s.c.dust(s.x, s.y, 6, s.f)
        for k in range(n): s.i = min(8, k * 9 // n); s.x += dx / n; yield
        s.solid = True; s.act = 'idle'; s.c.dust(s.x, s.y, 4, -s.f)
    def strike(s, name, foes=None, last=False, up=0, vx=1.4, stun=16, **hit):      # one move of the Hedgecutter in the game's ticks; it hits what stands before him at the contact; last: let it end
        arc, a, b, r, step, nxt = LIGHT[name]; s.act, s.arc = arc, arc; done = False; s.tell('struck', name)
        for T in range(0, a + b + r if last else max(nxt, a + b + 2), 2):
            s.ph = 0 if T < a else 1 if T < a + b / 2 else 2 if T < a + b else 3 if T < a + b + 5 else 4; s.i = (0, 1, 1, 2, 3)[s.ph]
            if a <= T < a + b: s.x += step / (b / 2) * s.f
            if s.ph == 2 and not done:
                done = True; big = name in ('l3', 'heavy', 'heavy2')
                for g in (foes if foes is not None else ahead(s.c, 24, 12)): g.hit(vx * s.f * (1.6 if big else 1), 0, up, stun, cut=(-40, 40, 80, 0)[len(name) % 4], size=1.3 if big else .9); s.tell('landed', name, g); s.c.stop = max(s.c.stop, 2 if big else 1)
            yield
        s.act, s.arc = 'idle', None
class Marks(list):
    def __init__(s, c): super().__init__(c.each); s.c = c
    def append(s, d): super().append(s.c._with(d))
class Field(Stage):                                  # the stage: day or night, a ground that can run under him, lights that show the day's grass
    def __init__(s, w=176, h=100, night=False, seed=5):
        super().__init__(w, h, night=night, seed=seed); s.day = Scene(w, 112, False, 7).ground if night else None; s.roll_ = None; s.lights = []; s.slid = (0, 0); s.each = Marks(s); s.each.append(s._lights)
        for n in ('put', 'flat', 'over'): setattr(s.sc, n, s._moved(getattr(s.sc, n)))
        s.off = (0, 0)
    def _moved(s, draw): return lambda cell, x, y, *a, **k: draw(cell, x + s.off[0], y + s.off[1], *a, **k)
    def _with(s, d):                                 # an effect stays on the ground it was born on; d.stays = True: it goes with him instead
        x0, y0 = s.slid
        @functools.wraps(d)
        def moved(*a):
            s.off = (0, 0) if getattr(d, 'stays', False) else (s.slid[0] - x0, s.slid[1] - y0)
            try: return d(*a)
            finally: s.off = (0, 0)
        return moved
    def _add(s, n, d): super()._add(n, s._with(d))
    def run_ground(s, vx=0, vy=0):                   # call once a frame from a script: the ground slides and all that lies or flies over it
        s.slid = (s.slid[0] - vx, s.slid[1] - vy); s.lies = [(c, x - vx, y - vy) for c, x, y in s.lies]
        for q in (*s.bits, *s.puffs, *s.pieces): q.x -= vx; q.y -= vy
        if s.roll_ is None: s.roll_ = [Scene(s.sc.w, 112, s.sc.night, 7).ground, 0, 0]
        g, x, y = s.roll_; x, y = (x + vx) % s.sc.w, (y + vy) % 112; s.roll_[1:] = [x, y]; o = Image.new('RGB', g.size); X, Y = round(x), round(y)
        for a in (0, g.width):
            for b in (0, g.height): o.paste(g, (-X + a, -Y + b))
        s.sc.ground = o.crop((0, 0, s.sc.w, s.sc.h))
    def light(s, x, y, r): s.lights.append((x, y, r))    # by night, this frame only: the grass round x, y as by day, torn at its rim in the game's dither
    def _lights(s, sc, t):
        if s.day is not None:
            p = s.day.load(); out = {}
            for x, y, r in s.lights:
                for a in range(-round(r), round(r) + 1):
                    for b in range(-round(r * .62), round(r * .62) + 1):
                        q = math.hypot(a, b * 1.6) / r; u, v = round(x) + a, round(y) + b
                        if q < 1 and 0 <= u < sc.w and 0 <= v < sc.h and kept(u, v, 1.7 - q * 1.7): out[u, v] = BACK.get(p[u, v], 'g')
            if out: sc.now['flat'].insert(0, (Cell(out, True), 0, 0))
        s.lights = []
