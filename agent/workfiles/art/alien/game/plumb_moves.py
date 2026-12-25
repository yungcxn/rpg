# plumb_moves.py: Plumb, The Stone Is Down (plumb.py a_, body_plumb.py greyd) for game.py. pictures: only him. level 1 one picture a frame; 2 and 3 in pieces, back to front as the layers stand
# in the sheet: under cape legs trunk head arm over. the game's pen draws all that is a rule (plumbpen_moves.py holds rules and constants), numbers a frame in plumb_<level>.num.txt, px round his feet, y down:
#   stone <x> <ground y> <height> <angle> <gap> <squash> <pulse 1> <behind 0, before 1> <t> <land x / 40>      the stone, its shadow, the grass that leans to it, its slivers
#   cord <x0 y0> <x1 y1> <sag>          smear <x y of the last places, oldest first>              glow <x0 y0> <x1 y1> <half width>: the violet thread between two pieces, laid before him, so he covers it
#   tie <x0 y0> <x1 y1>: the thread in the gap of a stretched arm, laid last                        needle <j> <x y> <angle> <length> <width> <ring spin> <before 1>
#   streak <j> <x y of the last four places>: behind a splinter faster than 4.6 px a frame
# the scenes show the right side only: down and up are drawn new: every pose has its own front and back (VIEW), every blow its own way there (SWING): wound up at his side, over, out ahead
from game import *
import moves as _kit, scene, plumb, body_levels as bl, body_plumb as bp, body, alien
from plumb import WIND, OUT, STOOP, RAISE, CRADLE, PALM, HOLD, HEEL, WIDE, YANK, F_, light1, light2, light3, back as back_
bl.wear(grey='greyd')
TAU = math.tau; BREATH, IDLE, GAIT_, TAIL = 30, 60, 36, 14; WALK, RUN, DRIFT = 2.2, 4.0, 2.2      # frames; px a frame of two ticks
LAYERS = ('under', 'cape', 'legs', 'trunk', 'head', 'shard', 'arm', 'over'); STASH = {}; LINES = []; CUBE = {}
OUT_ = 3                                             # px his floating arms stand off him from behind, or the cape would hide the blow
snap_ = lambda v, q: round(v / q) * q
def coarse(p):                                       # what no eye sees apart is one pose: under a px at his head and at a tip of the cape
    q = copy.copy(p); q.sink, q.lean, q.tilt, q.head = round(p.sink), snap_(p.lean, .05), snap_(p.tilt, 3), tuple(map(round, p.head)); q.phase = snap_(p.phase % TAU, TAU / 15)
    q.near, q.far = (h and tuple(map(round, h)) for h in (p.near, p.far)); q.feet = p.feet and tuple(tuple(map(round, f)) for f in p.feet)
    q.hang = {n: {k: snap_(v, dict(turn=3, far=.05, wave=.5, drag=1)[k]) for k, v in h.items()} for n, h in p.hang.items()}; return q
_whole = alien.cell
def cell(kind, level, f, p, held=None, off=None, under=None, over=None):      # body_plumb.cell's pieces, each by itself
    p = coarse(p)
    if bl.look(kind) != 'greyd' or level == 1: return _whole(kind, level, f, p, held, off, under, over)
    key = kind, level, f, repr(vars(p)), body.CTX['blink'], body.CTX['swing']; me = bl.NOW[0]; nu = me.nu; side = f == 'right'; O = lambda g: tuple(nu.off[g][:2]) if g in nu.off else bp.HOME[level]['right' if side else 'down'].get(g, (0, 0)); T = {}
    if key not in CUBE:
        G = {}; names = list(body._picked(kind, level, f)[0])
        for g in LAYERS[1:-1]:
            mine = [n for n in names if (bp.group(n) if bp.group(n) not in ('arms', 'armL', 'armR') else 'arm') == g]; q = copy.copy(p); q.hide = tuple({*p.hide, *(n for n in names if n not in mine)})
            if g != 'arm': q.near = q.far = None
            if g != 'legs': q.feet = None
            G[g] = bp._cell(kind, level, f, q).px
        CUBE[key] = G
    for g, px in CUBE[key].items():
        if g != 'arm' or side and not (p.near or p.far): x, y = O(g) if g != 'shard' else (0, 0); T[g] = moved(px, x, y); continue
        if not (p.near or p.far): l, r = O('armL'), O('armR'); T['arm'], T['armb'] = moved({q: c for q, c in px.items() if q[0] < 0}, *l), moved({q: c for q, c in px.items() if q[0] >= 0}, *r); continue
        x, y = (O('trunk')[0], O('trunk')[1] * .5) if level > 2 else (0, 0)
        for w, h in ((0, p.near), (1, p.far)):
            if h:
                a = {'right': ((0, -14), (4, -14)), 'down': ((-6, -14), (6, -14)), 'up': ((6, -14), (-6, -14))}[f][w]; at = alien.arm(kind, level, f, h, w, p)[1]; a = a[0] + p.lean * 8, a[1] + p.sink; full = px; px = bp.cut(px, a, at, 0); d = math.dist(a, at) or 1
                px = {q: c for q, c in px.items() if q in full and c == full[q] and not (.28 < ((q[0] - a[0]) * (at[0] - a[0]) + (q[1] - a[1]) * (at[1] - a[1])) / d / d < .64 and abs((q[0] - a[0]) * (at[1] - a[1]) - (q[1] - a[1]) * (at[0] - a[0])) / d < 6)}
                x_ = x + OUT_ * (-1 if w else 1) * (f == 'up'); LINES.append(('tie', *(lerp(u, v, .28) + o for u, v, o in zip(a, at, (round(x_), round(y)))), *(lerp(u, v, .64) + o for u, v, o in zip(a, at, (round(x_), round(y))))))
        if f == 'up': px = {(a + (OUT_ if a >= 0 else -OUT_), b): c for (a, b), c in px.items()}
        T['arm'] = moved(px, x, y)
    row = lambda g, top: (lambda L: (sum(x for x, _ in L) / len(L), L[0][1]))([q for q in T[g] if q[1] == (min if top else max)(b for _, b in T[g])]) if T.get(g) else None
    for a, b, w in (('head', 'trunk', 3 if level == 2 else 2), ('trunk', 'legs', 2))[:level - 1]:
        A, B = row(a, False), row(b, True)
        if A and B: LINES.append(('glow', A[0], A[1] - 2, B[0], B[1] + 2, w))
    if not p.near and T.get('trunk'):
        for g, s_ in (('arm', 1),) if side else (('arm', -1), ('armb', 1)):
            L, M = list(T.get(g) or ()), list(T['trunk'])
            if L: y = sum(b for _, b in L) / len(L); N = [a for a, b in M if abs(b - y) < 4]; LINES.append(('glow', (max if s_ > 0 else min)(N) if N else 0, y - 1, (min if s_ > 0 else max)(a for a, _ in L), y - 1, 1))
    if f == 'up': bare = p.near and p.near[0] > 5; T = {g: T[g] for g in (('legs', 'trunk', 'cape', 'arm', 'head', 'shard') if bare else ('arm', 'armb', 'legs', 'trunk', 'cape', 'head', 'shard')) if g in T}      # an arm at work floats clear of the cape and before it
    STASH.update({n: px for n, px in {'under': under, **T, 'over': over}.items() if px}); return Cell({**(under or {}), **{q: c for px in T.values() for q, c in px.items()}, **(over or {})}, True)
def moved(px, x, y): x, y = round(x), round(y); return {(a + x, b + y): c for (a, b), c in px.items()}
alien.cell = cell
class Grit_(bp.Apart):                               # his splinters are always the pen's, at rest too
    def step(s): super().step(); s.on = True; [q.update({k: round(q[k], 2) for k in "xya"}) for q in s.Q]      # a hair under a whole px would flip it
    def move(s): c = s.me.c; t = c.t; c.t = s.me.bob() * 10; super().move(); c.t = t
    def rings(s, sc, front): t = s.me.c.t; s.me.c.t = 1; super().rings(sc, front); s.me.c.t = t
bl.PICKS['greyd'] = Grit_
# ---- him from the front and from behind. x: + is the side of the hand that holds the thread (his right: left on the screen from the front, right from behind), y down, round his feet; feet left, right on the screen
def B(near, far, head=(0, 0), sink=0, turn=0, feet=None, wave=1.5, far_=1.0): return near, far, head, sink, turn, feet, wave, far_
VIEW = dict(
    down=dict(WIND=B((16, -23), (-11, -1), (1, -1), 0, 10), OUT=B((7, 1), (-18, -20), (-1, 3), 3, -14, ((-4, 1), (4, -1)), 2, 1.1), STOOP=B((-6, -4), (-15, -4), (-1, 3), 4, -10), RAISE=B((17, -23), (-10, 0), (1, -1), 0, 12, None, 2),
        CRADLE=B((14, -25), (-14, -24), (0, -1), 0, 0, None, 2), WHIRL=B((20, -15), (-20, -15), (0, 1), 1, 0, None, 2.5, 1.2), GULP=B((17, -23), (-17, -23), (0, -1), 0, 0, None, 2.5, 1.15), YANK=B((17, -21), (-12, -2), (1, -2), 2, 14, None, 2),
        PALM=B((9, 1), (-9, 1), (0, 2), 2, 0, None, 2, 1.1), HOLD=B((9, 0), (-11, -1), (0, 1), 0, 6, None, 1.6), HEEL=B((8, 0), (-4, 1), (0, -2), 4, 0, ((-5, 1), (5, 1)), 2, 1.15), WIDE=B((21, -17), (-21, -17), (0, -1), 0, 0, ((-5, 0), (5, 0)), 2, 1.2), HURT=B((15, -19), (-15, -17), (1, -2), 1, 8)),
    up=dict(WIND=B((21, -13), (-9, -5), (1, 1), 1, -10), OUT=B((12, -29), (-19, -9), (-2, -1), -1, 16, ((-4, 0), (3, 2)), 2, 1.1), STOOP=B((-4, -6), (-20, -12), (-1, 2), 4, 14), RAISE=B((19, -25), (-18, -7), (1, -1), 0, -16, None, 2),
        CRADLE=B((15, -26), (-15, -26), (0, 1), 1, 0, None, 2), WHIRL=B((21, -15), (-21, -15), (0, 0), 0, 0, None, 2.5, 1.2), GULP=B((14, -28), (-14, -28), (0, 1), 0, 0, None, 2.5, 1.15), YANK=B((21, -9), (-17, -16), (1, 2), 3, -14, None, 2),
        PALM=B((12, -29), (-14, -27), (0, -1), 0, 0, None, 2, 1.1), HOLD=B((16, -25), (-10, -3), (0, 0), 0, 8, None, 1.6), HEEL=B((12, -28), (-13, -26), (0, 2), 4, 0, ((-5, 1), (5, 1)), 2, 1.15), WIDE=B((21, -18), (-21, -18), (0, 1), 0, 0, ((-5, 0), (5, 0)), 2, 1.2), HURT=B((20, -17), (-20, -15), (-1, 2), 1, 8)))
POSES = {id(v): k for k, v in dict(WIND=WIND, OUT=OUT, STOOP=STOOP, RAISE=RAISE, CRADLE=CRADLE, YANK=YANK, PALM=PALM, HOLD=HOLD, HEEL=HEEL, WIDE=WIDE).items()}
@functools.lru_cache(maxsize=None)
def view(side, name): m = 1 if side == 'up' else -1; (a, b), (c, d), (e, f), k, turn, feet, wave, far = VIEW[side][name]; q = P(near=(a * m, b), far=(c * m, d), head=(e * m, f), sink=k, feet=feet, hang=F_(turn * m, wave=wave, far=far)); q.view = name; return q
class Him_(plumb.Alien):
    drawn = mix = spine = None; spin = 0
    pace, t_, deed, gait = 1, 0, False, 0
    def tick(s): s.t0 = s.c.t - (s.c.t - s.t_) * s.pace; super().tick()
    def bob(s): return 0 if s.deed else TAU * (s.c.t - s.t_) / (s.gait or IDLE)
    def live(s):
        p = super().live(); p.i = int((s.c.t - s.t_) * 8 / IDLE) % 8 if s.calm and not s.deed else 0; return s.faced(p) if s.deed and s.side_ != 'right' and not (p.near or p.far) else p
    def seen(s, p, name=None): return p if s.side_ == 'right' or not (name or p.near or p.far) else view(s.side_, name or POSES.get(id(p), 'HURT'))
    def play(s, *ks): yield from super().play(*(Key(s.seen(k.pose), k.n, k.go, k.how, k.lift, k.side, smear=k.smear) if id(k.pose) in POSES or s.side_ != 'right' and k.pose.near and not hasattr(k.pose, 'view') else k for k in ks))
    def faced(s, p):                                 # a pose without hands told from the side, seen from the front or behind
        d = 1 if s.dir == 'down' else -1; q = copy.copy(p); q.sink = p.sink + max(-1, p.lean * (7 if d > 0 else 4)); q.head = p.head[0] * .3, p.head[1] + d * (p.head[0] * .6 + p.lean * 4); q.tilt = p.tilt * .5
        q.feet = p.feet and tuple((m * 3, y - d * min(0, x + 3) * .4 * (d > 0)) for (x, y), m in zip(p.feet, (-1, 1))); q.lean = 0; h = {k: dict(v) for k, v in p.hang.items()}
        for v in h.values(): v['far'] = v.get('far', 1) + abs(v.get('turn', 0)) * .004; v['turn'] = v.get('turn', 0) * .35
        q.hang = h; return q
    def hand(s, which=0): x, y = super().hand(which); p = s.live(); return ((-x if not (p.near or p.far) else x + (OUT_ if x >= 0 else -OUT_) * (s.level > 1)), y) if s.side_ == 'up' else (x, y)
    def draw(s, sc):
        if s.hidden: return
        STASH.clear(); LINES.clear(); f, s.flash = s.flash, 0; q = s.cell(); up = s.lift + s.hover; L = STASH if STASH and not (s.drawn or s.mix or s.spine or abs(s.spin) >= 2) else {'body': q.px}
        if 'body' in L: LINES.clear()
        for n, px in L.items(): sc.who = n; sc.put(Cell(px, True), s.x, s.y, lift=up, shadow=False, z=.5)
        s.lines = [(n, *(v if j % 2 or n == 'glow' and j == 4 else v - up for j, v in enumerate(q, 1))) for n, *q in LINES]; sc.who = 'pen'; nu = getattr(s, 'nu', None); nu and nu.draw(sc); s.flash = f
REST_ = dict(down={1: (11, 3), 2: (19, 12), 3: (19, 50)}, up={1: (11, 3), 2: (20, 12), 3: (14, 50)})      # beside him, clear of his face
class Stone_(plumb.Stone):
    """facing right as picked. down and up: aim (x to the side of his hand, y down the picture, up), fly3 a way through such places"""
    via = None
    def h_(s): return 1 if s.me.side_ == 'up' else -1
    def fly3(s, pts, n, how):
        m = s.me; h = s.h_(); s.ring = False; Q = [((s.x - m.x) * h, s.y - m.y, s.up), *pts]; s.way = [(a, b, u) for (a, b), (u, _) in zip(curve([q[:2] for q in Q], 24), curve([(q[2], 0) for q in Q], 24))]; s.path = None, pts, n, how, 0; s.smear = True; s.vx = s.vu = s.vy_ = 0.0; s.aim = s.at = None
    def tick(s):
        m = s.me
        if m.side_ == 'right': return super().tick()
        h = s.h_(); s.flash -= 1; s.pulse = max(0, s.pulse - 1); s.gap += (s.gapto - s.gap) * .3; s.sq += (1 - s.sq) * .3; t_ = s.c.t; on = lambda t: s.way[min(len(s.way) - 1, round(t * (len(s.way) - 1)))]
        if s.path:
            _, pts, n, how, i = s.path; q0 = on(EASE[how](i / n)); k0 = EASE[how](i / n); i += 1; k1 = EASE[how](i / n); a, b, s.up = on(k1); s.path = None, pts, n, how, i; s.x, s.y = m.x + h * a, m.y + b
            if math.dist(q0[:2], (a, b)) > 12: s.trail += [(m.x + h * q[0], m.y + q[1] - q[2], t_ - 1 + e) for e, q in ((e, on(lerp(k0, k1, e))) for e in (1 / 3, 2 / 3))]      # its smear keeps to the way it flew
            if i >= n: s.aim = pts[-1]; s.path = None
        else:
            if s.at: X, U, Y = s.at
            else:
                if s.aim: a, b, U = s.aim
                elif s.via: (a, b, U), n = s.via; s.via = ((a, b, U), n - 1) if n > 1 else None
                else: a, U = REST_[m.side_][s.level]; b = 0; U += m.lift + m.hover + math.cos(m.bob() * 2) * 1.2
                X, Y = m.x + h * a, m.y + b
            k = s.k; s.vy_ = getattr(s, 'vy_', 0.0); s.vx, s.vy_, s.vu = ((v + (q - p) * k) * .7 for v, p, q in ((s.vx, s.x, X), (s.vy_, s.y, Y), (s.vu, s.up, U))); v = max(1, math.hypot(s.vx, s.vy_, s.vu) / 6); s.x += s.vx / v; s.y += s.vy_ / v; s.up += s.vu / v
            if m.side_ == 'down':                    # his face stays free: the higher it hangs, the farther it is held off to the side of his hand
                k = max(0, min(1, (6 - (s.y - s.up - m.y + m.lift + m.hover)) / 22)); s.x = min(s.x, m.x - EASE['both'](k) * (s.r + 8 + max(0, s.gap - 2) * .7)) if k > 0 else s.x
        s.x, s.y, s.up = round(s.x, 2) + .001, round(s.y, 2) + .001, round(max(s.r * .55, s.up), 2) + .001; s.dy = s.y - m.y      # never on a tie, the pen would round it either way
        if s.smear: s.trail.append((s.x, s.y - s.up, s.c.t))
        s.trail = [q for q in s.trail if s.c.t - q[2] <= 6]; s.smear = s.smear and bool(s.path); h = s.root(); s.ang += max(-24, min(24, ((math.degrees(math.atan2(-(s.up - h[1]), s.x - h[0])) - s.ang + 180) % 360 - 180) * .5))
    def swept(s):
        T = s.trail
        if s.me.side_ != 'right': s.trail = [(x, y - s.y, t) for x, y, t in T]
        s.last = [(x, y + s.y) for x, y, t in s.trail if s.c.t - t <= 5]; out = super().swept(); s.trail = T; s.last = s.last if out else []; return out
    def cord(s, sc, z, to=None, a=None): x, u = s.root(); g = math.radians(s.ang); s.line = x, s.y - u, s.x - math.cos(g) * (s.r - 1), s.y - s.up - math.sin(g) * (s.r - 1), 1.5 if s.path else 3; super().cord(sc, z)
def make(c, x, y, level, f): me = Him_(c, x, y, 'grey', level, f); me.L = level; me.st = Stone_(c, me); c.down = plumb.Down(c); return me
def part(r, me): return r.who if r.who in ('body', 'armb', *LAYERS) else None
def marks(me): x, y, *_ = me.st.line; return dict(cord=(round(x - me.x), round(y - me.y)), stone=(round(me.st.x - me.x), round(me.st.y - me.st.up - me.y)))
def numbers(me, recs, aside):
    st, (ox, oy) = me.st, aside; n1 = lambda *v: ' '.join(f'{q:.3f}'.rstrip('0').rstrip('.') for q in v); xy = lambda *v: [q - (round(me.x) - ox if j % 2 == 0 else round(me.y) - oy) for j, q in enumerate(v)]
    z = next((r.z for r in reversed(recs) if r.who is st and not r.flat), 0); out = [f'stone {n1(*xy(st.x, st.y), st.up, st.ang % 360, st.gap)} {st.sq:.2f} {int(st.pulse > 0)} {int(z > 0)} {me.c.t} {round(st.x / 40)}', f'cord {n1(*xy(*st.line[:4]), st.line[4])}']
    if len(st.last) > 1: out.append('smear ' + n1(*xy(*(v for q in st.last for v in q))))
    out += [f'{n} {n1(*(v + (ox if j % 2 == 0 else oy) if j < 4 else v for j, v in enumerate(q)))}' for n, *q in me.lines]; nu = getattr(me, 'nu', None)
    if nu: out += [f'needle {j} {n1(*xy(q["x"], q["y"]), q["a"] % 360, *bl.SEAT[me.level, me.side_][j][3:])} {(nu.spin * (1 if j % 2 else -1) + j * 80) % 360:.2f} {int(q["front"])}' for j, q in enumerate(nu.Q)]
    if nu: out += [f'streak {j} ' + n1(*xy(*(v for p in [*q['way'], (q['x'], q['y'])][-4:] for v in p))) for j, q in enumerate(nu.Q) if q['way'] and math.dist(q['way'][-1], (q['x'], q['y'])) > 4.6 and not nu.calm_]
    return out + [f'px {sum(len(r.px) for r in recs if r.who is st and not r.flat or r.who == "pen")}']
def rolled(script, level, f, warm=0, **k): return film(make, script, level, f, part, marks, warm, num=numbers, **k)
def rest(me, n): me.p = me.rest; me.calm = True; me.deed = False; yield from wait(n)
def ready(me): me.t_ = me.c.t + IDLE; yield from rest(me, IDLE)
@functools.lru_cache(maxsize=None)
def told(gs, level, f):
    def s(me):
        for g in gs: yield from g(me)
    return film(make, s, level, f, count=True)
@functools.lru_cache(maxsize=None)
def acted(gs, level, f, tail=TAIL):                  # from the first frame of idle back to it: his breath closes over the whole deed
    n = told(gs, level, f) + tail
    def s(me):
        yield from ready(me); me.deed = True; me.pace = BREATH * max(1, round(n / BREATH)) / n
        for g in gs: yield from g(me)
        yield from wait(tail)
    return rolled(s, level, f, IDLE)
def loop(before, pose, n, level, f):                  # a pose held for ever; `before` leads into it
    def s(me):
        yield from ready(me); me.deed = True
        for g in before: yield from g(me)
        me.t_ = me.c.t; b = me.bob; me.bob = lambda: TAU * (me.c.t - me.t_) / IDLE; me.calm = False
        for _ in range(n * 2): me.p = me.seen(pose); yield
    return rolled(s, level, f, IDLE + told(before, level, f) + n)
def gait(level, f, v, run=False, hold=None, stop=0):
    dx, dy = dict(right=(1, 0), down=(0, 1), up=(0, -1))[f]
    def s(me):
        me.gait = GAIT_; me.pace = BREATH / GAIT_; me.t_ = me.c.t; me.hover = 4 if run else 3; me.calm = False
        if hold: me.st.aim = ahead(me, 50, 17); me.st.gapto = (1.8, 3.4, 4.4)[level - 1]; me.st.k = .24
        for n in range(3 * GAIT_):
            u = TAU * n / GAIT_; w = u / .22; h = scene.GAIT['grey'](me, w, w, 1, run); h['phase'] = 2 * u
            if f != 'right': b, c_ = math.sin(u), math.cos(u); h.update(head=(c_, (f == 'down') + .4 * b), feet=((-3 - c_ * .5, 1 + b), (3 - c_ * .5, 1 - b)))      # his sway closes with the round
            if hold: h.update(hold) if f == 'right' else h.update({k: v for k, v in vars(view(f, 'HOLD')).items() if k in ('near', 'far')})
            me.p = P(**{k: v for k, v in h.items() if k in GAITS}); me.x += dx * v; me.y += dy * v; yield
        if stop: me.gait = 0; me.deed = True; me.t_ = me.c.t; me.pace = 0; me.go_done(); yield from me.play(Key(P(lean=-.14, head=(-1, 0), hang=F_(-14, wave=1)), 4, 5, 'out'), Key(me.rest, 7, 0, 'both')); me.calm = True; yield from wait(stop)
    return rolled(s, level, f, 3 * GAIT_ if stop else 2 * GAIT_, go=bool(stop))
GAITS = ('sink', 'lean', 'head', 'tilt', 'near', 'far', 'feet', 'hang', 'phase')
# ---- the presses, as plumb.py plays them, without foes
def spot(me, a, up):                                 # where it stops in the air. up the picture nearer than aside; down so far that it hangs clear under his feet
    if me.side_ == 'right': return me.x + a, up, me.y
    return me.x, up, me.y + (max(a * .76, up + 34) if me.side_ == 'down' else -a * .76)
def ahead(me, a, up): return (a, up) if me.side_ == 'right' else (0, a if me.side_ == 'down' else -a, up)
# a blow: pose and place it is wound up to, pose it ends in, its way; frames wound up, of the blow, kept; steps ahead, ease. the same time as in plumb.py; w: how far from his side, by level
SWING = dict(
    down=dict(light1=('WIND', lambda w, l: (w, -14, 20), 'OUT', lambda w, l: [(w + 3, 6, 14), (w * .72, 28, 8), (-4, 40, 12)], 7, 4, 3, 6, 'into'),
        light2=('STOOP', lambda w, l: (-w, 6, 7), 'RAISE', lambda w, l: [(-w * .85, 26, 5), (-2, 42, 8), (w * .75, 34, 22)], 6, 4, 3, 4, 'into'),
        light3=('CRADLE', lambda w, l: (w, -4, 30), 'WHIRL', lambda w, l: [(w + 6, 10, 18), (12, 30, 12), (-20, 24, 9), (-38, 4, 9), (-22, -16, 12), (8, -20, 16), (32, -4, 18)], 6, 9, 3, 0, 'both'),
        heavy=('YANK', lambda w, l: (w, -18, 24), 'OUT', lambda w, l: [(w + 6, 4, 15), (w * .8, 34, 16)], 10, 6, 0, 0, 'into')),
    up=dict(light1=('WIND', lambda w, l: (w, 6, 12), 'OUT', lambda w, l: [(w + 6, -8, 14), (w * .8, -30, 14), (-3, (-37, -41, -46)[l - 1], 12)], 7, 4, 3, 6, 'into'),
        light2=('STOOP', lambda w, l: (-w, 6, 7), 'RAISE', lambda w, l: [(-w - 5, -10, 8), (-w * .6, -32, 16), (w * .5, -36, 34)], 6, 4, 3, 4, 'into'),
        light3=('CRADLE', lambda w, l: (w, 2, 34), 'WHIRL', lambda w, l: [(w + 8, 10, 14), (12, 22, 8), (-20, 18, 8), (-38, 2, 9), (-22, -20, 14), (8, -26, 18), (32, -8, 18)], 6, 9, 3, 0, 'both'),
        heavy=('YANK', lambda w, l: (w, 16, 10), 'OUT', lambda w, l: [(w + 8, -4, 14), (w * .8, -32, 18)], 10, 6, 0, 0, 'into')))
SIDE_ = (26, 30, 36)
def blow(name, end=None):
    def s(me):
        w, l = SIDE_[me.L - 1], me.L; wind, at, pose, way, nw, ns, keep, go, how = SWING[me.side_][name]; st = me.st; st.aim = at(w, l); st.via = None; yield from me.play(Key(view(me.side_, wind), nw, how='both', lift=2)); st.fly3(way(w, l), ns, how); yield from me.play(Key(view(me.side_, pose), ns, go, 'into', smear=True)); yield from me.play(Key(view(me.side_, pose), keep, 1))
    return s
def either(picked, name):
    fn = blow(name)
    def s(me): yield from (picked if me.side_ == 'right' else fn)(me)
    return s
light1, light2, light3 = (either(g, n) for g, n in ((light1, 'light1'), (light2, 'light2'), (light3, 'light3')))
def fourth(me): st = me.st; w = SIDE_[2]; st.aim = (21, 45) if me.side_ == 'right' else (w - 4, 14, 46) if me.side_ == 'down' else (7, -21, 45); st.gapto = 4.6; q = me.seen(RAISE, 'GULP'); yield from me.play(Key(q, 9, how='both', lift=5)); yield from me.play(Key(q, 12, lift=5)); st.gapto = 1.8
def back(me, n):
    if me.side_ != 'right': me.st.via = (((26, 32, 34)[me.L - 1], 5 if me.side_ == 'down' else -5, (10, 14, 30)[me.L - 1]), 5)      # it comes home round his side
    yield from back_(me, n)
def home(me): yield from back(me, 7)
def hold_in(me): st = me.st; st.aim = ahead(me, (46, 50, 56)[me.L - 1], 17); st.k = .24; st.gapto = (1.8, 3.4, 4.4)[me.L - 1]; yield from me.play(Key(HOLD, 8, how='both', lift=2))
def let_go(me): me.st.gapto = 1.8; me.st.k = .16; yield from back(me, 7)
def hurl(me):                                        # thrown along the stick, it stops in the air
    st, L = me.st, me.L; x, up = (72, 50, 62)[L - 1], (30, 32, 34)[L - 1]; at = spot(me, x, up); x = abs(at[0] - me.x) + abs(at[2] - me.y)
    st.gapto = 1.8 if L == 1 else 5
    if me.side_ == 'right': st.aim = plumb.over(me, (-18, 20)); yield from me.play(Key(YANK, 10, -2, 'both', lift=1)); st.fly([(-6, 12), (x * .5, 15), (x, up)], 6, 'into', smear=True)
    else: w = SIDE_[L - 1]; _, p, _, way, *_ = SWING[me.side_]['heavy']; st.aim = p(w, L); yield from me.play(Key(YANK, 10, -2, 'both', lift=1)); st.fly3([*way(w, L), (0, at[2] - me.y, up)], 6, 'into')
    yield from me.play(Key(OUT, 6, 6, 'into', lift=0, smear=True)); st.gapto = 4; st.at = at; st.pulse = 4
def show(me): yield from me.play(Key(PALM, 6))
def again(me):                                       # heavy once more while they hang on it: it moves on
    st = me.st; yield from me.play(Key(YANK, 6, 0, 'both')); x0, u0, y0 = st.at or (st.x, st.up, st.y); x1, u1, y1 = spot(me, 90 if me.side_ != 'down' else 130, 30); a = P(); p0 = me.p; st.gapto = 6
    for i in range(9):
        k = EASE['into']((i + 1) / 9) * .6 + (i + 1) / 9 * .4; st.at = lerp(x0, x1, k), lerp(u0, u1, k), lerp(y0, y1, k); st.x, st.up, st.y = st.at; st.trail.append((st.x, -st.up if me.side_ == 'right' else st.y - st.up, me.c.t)); me.p = p0.mix(me.seen(OUT), EASE['into']((i + 1) / 9)); yield
def pull_in(me): st = me.st; st.at = spot(me, 50, (28, 30, 36)[me.L - 1]); st.k = .26; yield from me.play(Key(CRADLE, 6, how='both', lift=1))
STAGE = (22, 10, 10)                                  # frames of a stage of heavy held, by level, as picked
def pull(j):
    def s(me):
        me.calm = False
        N = STAGE[me.L - 1]
        for i in range(N): me.st.gapto = ((3, 3, 3), (4, 6, 6), (9, 17, 13))[me.L - 1][j]; me.p = me.seen(CRADLE).mix(me.seen(HEEL), min(1, (j * N + i) / 9)); yield
        me.st.pulse = 4
    return s
PULL = tuple(pull(j) for j in range(3))
def fling(me): st = me.st; st.gapto = 1.8; st.sq = 1.3; yield from me.play(Key(WIDE, 3, -4, 'snap')); yield from me.play(Key(WIDE, 12, -1)); st.k = .16
def leap_up(s, d=56):                                # the kit's leap away from the viewer: its limbs stood behind on the grass as stilts, here they leave it at once and stream after him
    x0, y0, l = s.x, s.y, s.level; L = [body.Limb((-8, -14), (-15, 0), (-17, 2), bow=8, before=True), body.Limb((7, -14), (14, 0), (16, 1), bow=-8, before=True), body.Limb((-4, -13), (-6, 3), (-7, 8), bow=5, before=True), body.Limb((3, -13), (7, 2), (6, 7), bow=-5, before=True)]
    body.turf_(s, 2); off = body.thrown_by(s, L, d, (0, -1), lambda: body.alone(s, 'feelers', 'spur', 'spurs', 'head')); K = P(sink=4, head=(0, 1), hang=F_(12, far=.85))
    for i in range(3):
        for q in L: q.out = (.45, .8, 1)[i]
        s.calm = False; s.p = s.rest.mix(K, EASE['out']((i + 1) / 3)); yield
    for i in range(12):
        t = (i + 1) / 12; body.glide(s, x0, y0, d, (0, -1), 1 - (1 - t) ** 2.2); s.lift = 15 * math.sin(math.pi * t ** .8); body.let_go(L, i, (1, 1, 0, 0), 3); e = EASE['both'](max(0, min(1, (i - 4) / 6)))
        for q in L: q.out = 1 - e
        s.p = P(head=(0, 1 - t), feet=((-3, 1.5), (3, .5)), hang=dict(feelers=dict(turn=lerp(12, 26 * (1.3 - t), e), wave=2.4 * e, far=lerp(.8, 1.12, e))), phase=i * .5); yield
    off(); s.lift = 0; body.turf_(s, 1); yield from s.play(Key(P(sink=2, hang=F_(-8)), 2), Key(s.rest, 4, how='both'))
def dash(me):
    if me.dir == 'up': yield from leap_up(me); return
    dx, dy = dict(right=(56, 0), down=(0, 56))[me.dir]; yield from me.dash(dx, dy)
def struck(me): me.flash = 1; yield from me.struck(-1, 14)
CHAIN = dict(light1=(light1,), light2=(light1, light2), light3=(light1, light2, light3), light4=(light1, light2, light3, fourth), hurt=(struck,), heavy=(hurl,), heavy2=(hurl, show, again), held_in=(hold_in,))
LEAST = dict(light3=2, light4=3, heavy2=2, pull2=2, pull3=3)
LANDS = dict(light1=10, light2=9, light3=8, light4=9, heavy=15, heavy2=14, fling=1)
NAMES = ('idle', 'walk', 'run', 'halt', 'dash', 'hurt', 'light1', 'light1_end', 'light2', 'light2_end', 'light3', 'light3_end', 'light4', 'light4_end', 'held_in', 'held', 'held_walk', 'held_out', 'heavy', 'heavy_in', 'heavy_on', 'heavy_end', 'heavy2', 'heavy2_end',
    'pull_in', 'pull1', 'pull2', 'pull3', 'pull_on', 'fling', 'fling_end')
def made(name, f, l):
    stem = name[:-4] if name.endswith('_end') else name
    if l < LEAST.get(stem, 1): return []
    if name == 'idle': return idle(l, f)
    if name in ('walk', 'run'): return gait(l, f, RUN if name == 'run' else WALK, name == 'run')
    if name == 'halt': return gait(l, f, RUN, True, stop=TAIL)
    if name == 'held_walk': return gait(l, f, DRIFT, hold=dict(near=(14, -17), far=(8, -13)))
    if name == 'dash': return acted((dash,), l, f)
    if name == 'hurt': return acted((struck,), l, f)
    if name == 'held': return loop((hold_in,), HOLD, IDLE, l, f)
    if name == 'heavy_on': return loop((hurl, show), PALM, IDLE, l, f)
    if name == 'pull_on': return loop((pull_in, *PULL[:l]), HEEL, IDLE, l, f)
    if stem == 'fling' or name[:4] == 'pull':
        gs = (pull_in, *PULL[:l]); a = told(gs, l, f); fr = acted((*gs, fling, home), l, f)
        return fr[:6] if name == 'pull_in' else fr[6 + STAGE[l - 1] * (int(name[4]) - 1):][:STAGE[l - 1]] if name[:4] == 'pull' else fr[a:a + 15] if name == 'fling' else fr[a + 15:]
    if name in ('heavy_in', 'heavy_end'): a = told((hurl,), l, f); fr = acted((hurl, show, home), l, f); return fr[a:a + 6] if name == 'heavy_in' else fr[a + 6:]
    if name == 'held_out': return acted((hold_in, let_go), l, f)[8:]
    gs = CHAIN[stem]; a, b = told(gs[:-1], l, f) if gs[:-1] else 0, told(gs, l, f); fr = acted((*gs, home), l, f); return fr[b:] if name != stem else fr[a:b]
def idle(l, f):
    def s(me): yield from ready(me); me.t_ = me.c.t; yield from rest(me, IDLE)
    return rolled(s, l, f, IDLE)
def moves(name, f, level):
    fr = [copy.copy(k) for k in made(name, f, level)]
    if name in LANDS and fr: fr[LANDS[name]].hit = name
    return fr
