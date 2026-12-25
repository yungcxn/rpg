# tree_moves.py: the tree in his mouth for game.py (timber.py a, Falls Both Ways). the body is drawn without it; layers tree0 .. tree3 are the tree with that much earth in its roots:
# the game shows the layer of the load he has now. a move ending in a digit is played with that load, the heavier the slower. planted the tree is no part of him: stand_moves.py
from game import *
import timber as W, tree as R, base_moves as base, types
N2 = R.noise2
NAMES = ('idle', 'walk', 'run', 'dash', 'land', 'halt', 'hurt', 'tired', *(f'pound{w}' for w in range(4)), 'pound_end', *(f'plough{w}' for w in range(4)), 'plough_end', 'nose', 'roll', 'roll_end', 'plant', 'shove', 'shove_end', 'climb', 'cling', 'ride', 'off', 'take')
def band(A, now, l, wide, sd, X=0, Y=0):                            # straight down or up its smear is a line: as wide as the root ball there, thin at its old end
    while len(A) > 3 and sum(math.dist(p[1], q[1]) for p, q in zip(A, A[1:])) > 74: A = A[1:]      # a picture is at most 80 px high
    n = len(A); px = {}; far = sum(math.dist(A[i][1], A[i + 1][1]) for i in range(n - 1)); wide = min(wide, far * .55)      # a short way makes no wide bar
    if far < 7: return {}
    for i in range(n - 1):
        (t0, a), (t1, b) = A[i], A[i + 1]; m = max(1, math.ceil(math.dist(a, b)))
        for h in range(m):
            k = (i + (h + 1) / m) / (n - 1); w = wide * k ** .5; x, y = lerp(a[0], b[0], (h + 1) / m) - X, lerp(a[1], b[1], (h + 1) / m) - Y; late = now - A[-1][0]
            for u in range(-math.ceil(w), math.ceil(w) + 1):
                v = abs(u) / max(w, .6); z = (u + 60) // (1 if l == 1 else 2); r = N2(z, sd, 7); start = .18 + .6 * r * (.5 + .5 * v) + .13 * late      # torn streaks, each begins at another height
                if v > 1 or k < start or k > 1 - .3 * v * v - .12 * r or l == 1 and u % 2: continue      # its front is round and torn too
                e = (k - start) / (1 - start)
                if l == 1: c_ = 'W' if e > .6 else 'y' if e > .3 else 'b'
                elif l == 2: c_ = 's' if e > .75 and r < .5 else 'o' if e > .5 else 'u' if e > .2 else 'w'
                else: c_ = 'W' if e > .8 and r < .3 else 'b' if e > .6 and r < .5 else 'p' if e > .45 else 'n' if e > .15 else 'k'
                px[round(x + u), round(y)] = c_
    return ink(px) if l > 1 else px
def turn(f, az): return 0 if f == 'right' else (-90 if f == 'down' else 90) * abs(math.cos(math.radians(az)))      # seen along its plane it is a stick: he turns the trunk in his teeth
class Bite(W.Bite):
    kept = None; low = True                          # its smear lies behind him, tree.py smear
    dir = property(lambda s: s.kept, lambda s, v: s.__dict__.setdefault('kept', v))
    def __init__(s, *a): s.__dict__['kept'] = a[4]; super().__init__(*a)
    def trace(s):
        A = [(t, p[8]) for t, p in s.arc if s.c.t - t < (4, 5, 7)[s.level - 1]]
        if s.dir != 'right' and len(A) > 2 and max(q[0] for _, q in A) - min(q[0] for _, q in A) < 10: return band(A, s.c.t, s.level, (s.T.ball if s.T else 5) * (1.5 if s.level == 1 else 1.05), getattr(s, 'seed', 0), s.x, s.y)
        got = []; R.smear(types.SimpleNamespace(put=lambda c, *a, **k: got.append(c.px)), s); return got[0] if got else {}
def steep(f): R.SINK = .42 if f == 'right' else .72    # from the front or behind the tree lies longer on the ground: at .42 the ball vanished behind him
def state(me):
    T = me.T
    if not T: return None
    return tuple(me.grip_()), me.az, me.el, me.gr, me.lift, T.load, round(T.fat, 3), tuple(round(b, 2) for b in T.bend), T.roll, T.t, T.fist
def as_like(level, f, pose, F, dep):                 # from behind his back hides the tree in his teeth: on another body it lies as much further from him as that one is thicker there, so it is on his back what it was on his own level's; where that one had no px, as much as in the middle
    like = {}; px, _ = beast.cell_(f, level, pose, F.i, draw=lambda px, F, S, d: like.update(d)); both = [dep[q] - like[q] for q in dep if q in like]; more = sum(both) / max(1, len(both))
    return {**{q: v - more for q, v in dep.items() if q not in px}, **{q: like[q] for q in px if q in like}}
def worn(level, states, f, pose):
    def draw(px, F, S, dep):
        steep(f); plain = dict(px); out = {}; F.S = S; F.yaw = round((beast.YAW[f] + pose.spin) % 360 / 5) * 5 % 360
        near = as_like(level, f, pose, F, dep) if f == 'up' and COAT else dep
        for n, q in states:
            if q is None: continue
            g, az, el, gr, lift, load, fat, bend, roll, t, fist = q; T = R.Tree(level, 0, load, True); T.fat, T.bend, T.roll, T.t, T.fist = fat, list(bend), roll, t, fist; T.tw = turn(f, az)
            m = Bite.__new__(Bite); m.__dict__.update(kept=f, level=level, T=T, az=az, el=el, gr=gr, lift=lift, x=0, y=0, F=F, p=pose, over=[], tint=None, where={}, raw=lambda: {**plain, R.DEP: near}, grip_=lambda: g)
            out[n] = {k: c for k, c in m.cell().px.items() if plain.get(k) != c}
            if level == 3 and 'crow0' not in out: out.update(crows([(x, lift - up) for x, up in m.where.get('seats', [])], f))
        px['lay'] = out
    return None, draw
def crows(seats, f):                                 # level 3: each of the three as it sits on its twig, a layer of its own, gone while it flies
    return {f'crow{j}': {((-a if f == 'right' else a) + round(x), b + round(y)): c for (a, b), c in R.CROW['sit'].items()} for j, (x, y) in enumerate(seats)}
def finish(px, k, f, level, at): return {'': {q: c for q, c in px.items() if q != 'lay'}, **{a: b for n, v in px['lay'].items() for a, b in (split(f'tree{n}', v) if isinstance(n, int) else {n: v}).items()}}
WEAR['tree'], FINISH['tree'] = worn, finish
def film(level, script, f, loads=None):              # the script once with every load; a frame's tree goes to the layer of the load it has then
    runs = []; steep(f)
    for n in loads if loads is not None else range(level + 1):
        def start(me, n=n): me.T.load = n; me.T.fat = float(n); me.turned(); me.T.t = 0; yield from script(me)
        random.seed(5); runs.append(filmed(Bite, level, start, f, lambda me: (me.T.load if me.T else 0, state(me)), x=80))
    out = []
    for i, k in enumerate(runs[0]): k.kit = ('tree', tuple(sorted({r[i].kit[0]: r[i].kit[1] for r in runs}.items()))); out.append(k)
    return out
SWAY = {1: 18, 2: 48.3, 3: 57.1}                     # frames its roots and bark take to swing once
def carried(fr, level, f, hold=None, turns=0):       # moves of the body alone, the tree as he holds it. hold: (az, el, gr) of its own; turns: the ball's
    steep(f); c = Stage(176, 100); me = Bite(c, 80, 62, level, f); me.turned(); n = len(fr); once = max(1, round(n / SWAY[level]))
    for i, k in enumerate(fr):
        k.pose = Pose(k.pose); k.pose.jaw = max(k.pose.jaw, .45); me.p = k.pose; me.breath = k.breath; me.calm = False; S_ = []
        for w in range(level + 1):
            me.T.load, me.T.fat, me.T.t = w, float(w), i / n * SWAY[level] * once
            if hold: me.az, me.gr = hold[0], hold[1]; me.el = R.ground_el(me, 13)
            me.T.roll = 360 * turns * i / n; me.lift = k.lift; g = W._mouth(level, k.breath % 8, k.pose.key(), W._P(k.pose)); S_.append((w, (g, me.az, me.el, me.gr, k.lift, w, float(w), (0, 0), me.T.roll, me.T.t, 0)))
        k.kit = ('tree', tuple(S_))
    return fr
def ended(pose, az, el):                             # out of a blow's last pose, home
    def s(me): me.p = pose(me) if callable(pose) else pose; me.az = az if me.dir != 'left' else -az; me.el = el(me); me.gr = W.BW(me); yield from me.settle(8)
    return s
def nose(me): yield from me.play(K(R.CROUCH, 5, 0, 'both', az=0, el=-14, gr=W.BW(me)))
def rolling(level, f):                               # light held: he pushes the ball on before him; two strides, the ball once round
    G = [{**g, 'chest': (0, 3, -4), 'tilt': 12, 'pitch': 10} for g in WALK]; n = 20; fr = []
    for i in range(n): q = i / n * 12; j = int(q); p = Pose(**G[j % 6]).mix(Pose(**G[(j + 1) % 6]), q - j); fr.append(Frame(p, 2, 0, base.cl(p, f, level)))
    return carried(fr, level, f, (0, W.BW(types.SimpleNamespace(level=level))), 1)
K = R.K
def shove(me): me.T = None; me.p = me.rest; yield from me.play(Key(P(R.CROUCH, tilt=4), 5, -6, 'both'), Key(P(tilt=16, chest=(0, 6, -1), rh=(5, 4, 6), lh=(4, 14, 14), rf=(5, -14, 0), lf=(5, -8, 0), jaw=1, mane=2), 2, 10, 'line'))
def shove_end(me): me.T = None; me.p = P(tilt=16, chest=(0, 6, -1), rh=(5, 4, 6), lh=(4, 14, 14), rf=(5, -14, 0), lf=(5, -8, 0), jaw=1, mane=2); yield from R.settle_back(me); yield from me.play(Key(me.rest, 6, 0, 'both'))
A_, B_ = (P(tilt=-52, rh=(2, 8, 28), lh=(2, 9, 18), rf=(3, 1, 3), lf=(3, 3, 9), jaw=.6, pitch=-10), P(tilt=-52, rh=(2, 9, 18), lh=(2, 8, 28), rf=(3, 3, 9), lf=(3, 1, 3), jaw=.6, pitch=-10))
def on(me, d): me.y += d * (me.dir == 'down') - d * (me.dir == 'up'); me.x += d * (me.dir == 'right')
def hand(i): return A_.mix(B_, .5 - .5 * math.cos(i * 1.3))
def climb(me):                                       # heavy held: up the trunk, hand over hand, a stage at a time
    me.T = None; L = R.LEN[me.level]; N = 8 + me.level; yield from me.play(Key(P(R.CROUCH), 4, -1, 'both'))
    for i in range(N): me.p = hand(i); me.lift = L * .55 * (i + 1) / N; on(me, 3 if i < 3 else 0); yield
def cling(me):                                       # he hangs in the crown as long as it is held, his weight goes to and fro
    me.T = None; N = 8 + me.level; me.lift = R.LEN[me.level] * .55
    for i in range(16): me.p = hand(N - 1).mix(P(hand(N - 1), tilt=-44, pitch=2, chest=(0, 1, -1)), .5 - .5 * math.cos(i / 16 * math.tau)); yield
def ride(me):                                        # let go: his weight tips it, he comes down on it
    me.T = None; L = R.LEN[me.level]; r = L * .62; a = 0
    for i in range(12): e = 90 * (1 - ((i + 1) / 12) ** 2.6); b = math.cos(RD(e)) * r; on(me, b - a); a = b; me.lift = math.sin(RD(e)) * r + 3; me.p = Pose(P(tilt=-34 + 44 * (1 - e / 90), rh=(3, 12, 6), lh=(3, 13, 10), rf=(4, -5, 2), lf=(4, 1, 2), jaw=1, mane=2, tail=(7, 0), squat=2)); yield
def off(me):                                         # he springs back off it to its foot
    me.T = None; me.p = P(tilt=10, rh=(3, 12, 6), lh=(3, 13, 10), rf=(4, -5, 2), lf=(4, 1, 2), jaw=1, mane=2, tail=(7, 0), squat=2); me.lift = 5; d = -R.LEN[me.level] * .62 - 12
    J = P(tilt=-26, rh=(5, 14, 10), lh=(5, 15, 14), rf=(4, 6, 4), lf=(4, 3, 6), jaw=.6, squat=1); yield from me.play(Key(P(LANDED, squat=5), 5, 0, lift=5), Key(P(R.CROUCH), 3, 0, 'both', lift=4), Key(J, 4, d * .5, 'line', lift=15), Key(J, 4, d * .42, 'line', lift=7), Key(LANDED, 2, d * .08, lift=0), Key(me.rest, 4, 0, 'both'))
RD = math.radians
def take(me):                                        # he bites it at the foot and heaves it up
    T, me.T = me.T, None; me.p = me.rest; yield from me.play(Key(P(R.CROUCH, pitch=24, jaw=1), 4, 2, 'both')); me.T = T; T.load = 0; T.fat = 0.; me.az, me.el, me.gr = 180, 0, W.HOLD[me.level - 1]; me.old = (me.az, 0)
    h = me.home(); a = h[1]; yield from me.play(K(P(tilt=-16, pitch=-10), 4, -2, 'both', az=180 if a > 0 else -180, el=14), K(P(tilt=-6), 6, 0, 'both', az=a, el=h[2] + 14, gr=h[3])); yield from me.settle(5)
SCRIPT = dict(nose=nose, plant=lambda me: W.plant_(me), shove=shove, shove_end=shove_end, climb=climb, cling=cling, ride=ride, off=off, take=take,
    pound_end=ended(R.DOWN2, 0, lambda me: R.ground_el(me, 16) + 6), plough_end=ended(R.SW2, -36, lambda me: R.ground_el(me, 14)), roll_end=ended(P(**{**WALK[0], 'chest': (0, 3, -4), 'tilt': 12, 'pitch': 10}), 0, lambda me: R.ground_el(me, 13)))
@functools.lru_cache(maxsize=None)
def moves(name, f, level):
    w = int(name[-1]) if name[-1].isdigit() else 0
    if w > level: return []
    if name == 'roll': return rolling(level, f)
    if name[:-1] in ('pound', 'plough'):
        fr = film(level, W.pound_ if name[1] == 'o' else W.plough, f, (w,)); fr[(4 + w // 2 + 4 + w + 1 + 2 if name[1] == 'o' else 6 + w + 4) - 1].hit = name; return fr
    if name in SCRIPT:
        fr = film(level, SCRIPT[name], f, (0,) if name in ('shove', 'shove_end', 'climb', 'cling', 'ride', 'off', 'take') else None)
        if name in ('plant', 'shove', 'ride'): fr[dict(plant=11, shove=6, ride=11)[name]].hit = name
        return fr
    return carried([copy.copy(k) for k in base.moves(name, f, level)], level, f)
def prove():                                         # body and tree laid together against the picked actor run live, facing right
    with get_context('fork').Pool(int(os.environ.get('N', 6))) as p: print('\n'.join(p.map(proved, [(l, n) for l in (1, 2, 3) for n in ('pound0', f'pound{l}', f'plough{l}', 'plant')])))
def proved(q):
    l, name = q; w = int(name[-1]) if name[-1].isdigit() else 0; fr = moves(name, 'right', l); c = Stage(176, 100, seed=5); me = W.Bite(c, 80, 62, l); random.seed(5); me.T.load, me.T.fat, me.T.t = w, float(w), 0; me.turned(); me.T.t = 0; off_ = []; steep('right')
    for k, _ in zip(fr, dict(po=W.pound_, plo=W.plough, pla=W.plant_)[name[:2] if name[:2] == 'po' else name[:3]](me)):
        me.tick(); live = me.cell().px; px, _ = one((*k.key('right', l)[:2], k.pose, k.breath, k.cl, k.kit)); L = finish(px, k, 'right', l, {}); n = f'tree{me.T.load if me.T else w}'; mine = {**L[''], **L.get(n, {}), **L.get(n + 'b', {})}; off_.append(sum(live.get(a) != mine.get(a) for a in {*live, *mine}))
    return f'{name} level {l}: {len(off_)} frames, px off: middle {sorted(off_)[len(off_) // 2]}, worst {max(off_)} at frame {off_.index(max(off_))}'
