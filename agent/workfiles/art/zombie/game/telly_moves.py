# telly_moves.py: him with the old screen (tellycable.py, tellymix.py: On its Cable, held: he comes out), for game.py: a sheet by the body's level. the set is no px here, tube_moves.py lays it by its own
# level on the same frames; the cable is the game's: a rope from mark hand to tube's num plug. a set of level 1 hangs from his fist (idle1 walk1 ..), 2 and 3 are dragged by the cable over his shoulder
# (idle2 walk2 ..). hurt is him's own (him_moves.py), the cable in the hand that hangs. every move but idle, walk, run, dash, land ends in one stance (STAND) and home1, home2 lead from it to how he carries it; round: 36 places he turns through as it goes round him
# SCRIPT: two lines of time a move, his poses and the set's ways, both from the first frame. the set: al, la px of ground ahead of him and to his right, z its foot over the ground, yaw the way its glass
# looks (0 at us, 90 right), tip degrees it leans the way he looks, roll it tumbles about its glass, w 1: measured from his fist, else from his feet
from game import *
import him_moves as H, telly as T, tellycable as TC, tellymix as TM
from him_moves import Key, P, numbers
import zombie
D = .6; BASE = dict(right=0, down=90, up=-90)
OUT = TC.OUT; HOLD = TM.HOLD; N_ = 14                # the cable let out by count, px; frames of a light's sweep
HANG = T.CARRY[1]; DRAG = P(near=(-2, -12), far=(3, -12), lean=.28, sink=1.8, head=(1, 1), tilt=3); STAND = P(near=(6, -8), far=(3, -6), lean=.06, sink=1.4)
# where it lies at rest, stands before him, lands: (ahead, to his right, yaw) by its level. from the front and behind it keeps to one side, else it would hide him
REST = dict(right={1: (15, 1, 24), 2: (-22, -1, 16), 3: (-27, -1, 16)}, down={1: (3, 13, -20), 2: (-30, -9, 16), 3: (-34, -11, 16)}, up={1: (2, 13, 50), 2: (-46, -12, 16), 3: (-54, -15, 16)})
SET = dict(right={1: (27, 1.5, 24), 2: (33, 1.5, 24), 3: (35, 1.5, 24)}, down={1: (30, 12, 20), 2: (38, 17, 20), 3: (42, 21, 20)}, up={1: (26, -10, 140), 2: (30, -15, 140), 3: (32, -19, 140)})
LAND = dict(right={1: (36, 1.5, 20), 2: (41, 1.5, 20), 3: (44, 1.5, 20)}, down={1: (44, 5, 10), 2: (52, 7, 10), 3: (56, 9, 10)}, up={1: (38, 3, 160), 2: (44, 4, 160), 3: (48, 4, 160)})
def turnto_(a, b): return a + (b - a + 180) % 360 - 180
class Cabler(H.Him):
    """tube 0: he is drawn, 1 2 3: only the set of that level. S: where the set is"""
    tube = 0; falls = False; hang = False; count = 1; came = ''      # came: which move the set comes from
    def __init__(s, c, x, y, level, f):
        super().__init__(c, x, y, level, f); s.base = BASE[f]; s.L = s.tube or 2; s.rest = s.p = s.posed(HANG if s.hang else DRAG); s.two = True; s.S = {}; s.v = [0.0] * 3; s.sim = None; s.lie(); s.world = None
    def lie(s): al, la, yaw = REST[s.side_][s.L]; s.S = dict(al=al, la=la, z=(2.5 if s.L == 1 else 0), yaw=yaw, tip=0 if s.L == 1 else 6, roll=0, w=0)
    def live(s):                                     # while he acts his thorn sways in steps of three frames: a third of the pictures
        p = super().live(); p.t = p.t if s.calm else p.t // 3 * 3; return p
    def posed(s, p):
        if s.side_ == 'right': return p
        d = 1 if s.dir == 'down' else -1; q = H.faced(p, d); a, b = p.near or (0, -3); e, g = p.far or (a, b); top = -9 if d > 0 else -11
        q.near = (-d * (3 + .12 * abs(a)), max(top, b) + d * a * .35); q.far = (d * (2 + .12 * abs(e)), max(top, g) + d * e * .35); return q
    def reach(s, th, sink=1.8):                      # both hands at the cable, his weight against its pull: th degrees round him, 0 ahead, 90 to his right
        if s.side_ == 'right': a = math.radians(th); x = math.cos(a); return P(near=(5 + 5 * x, -10 + 3 * math.sin(a)), far=(3 + 4 * x, -8 + 2 * math.sin(a)), sink=sink, lean=-.26 * x, head=(round(-x), 0), feet=((-4, 0), (4, 0)))
        a = math.radians(th + s.base); x, y = math.cos(a), math.sin(a); d = 1 if s.dir == 'down' else -1; q = H.F(-15 * math.cos(math.radians(th)), (5 * x - d * 2, -8 + 3 * y), (5 * x + d * 2, -8 + 3 * y), (round(-x), 0), sink, ((-3, 0), (3, 0)), v=s.dir); return q
    def ground(s):                                   # the middle of its foot, px of ground right and toward us, from his feet
        S = s.S; a = math.radians(s.base); u, v = math.cos(a), math.sin(a); h = s.hand(0); return S['al'] * u - S['la'] * v + S['w'] * h[0], S['al'] * v + S['la'] * u + S['w']
    def draw(s, sc):
        s.flash = 0
        if s.tube: s.set_(sc); return
        if s.falls: H.wake(s, sc)
        super().draw(sc); p = s.live(); g = {}
        for h, far in ((p.near, False), (p.far if s.two else None, True)):
            if h and not (s.side_ == 'up' and abs(h[0]) < 5): at = zombie.arm(s.side_, h, int(far), p)[1]; g.update({at: 'e', (at[0] + 1, at[1]): 'p', (at[0], at[1] + 1): 'p', (at[0] + 1, at[1] + 1): 'p'})
        g = g if s.f > 0 else {(-x, y): c for (x, y), c in g.items()}
        if g: sc.who = 'grip'; sc.put(Cell(ink(g), True), s.x, s.y, lift=s.lift, shadow=False, z=1.6); sc.who = s
    # the set's ways: generators that change S
    def go_(s, n, how='both', arc=None, **to):       # to another place; arc: (px aside, px up, degrees tipped) on its way
        a = dict(s.S)
        for i in range(n):
            q = EASE[how]((i + 1) / n) if isinstance(how, str) else how((i + 1) / n)
            for k, v in to.items(): s.S[k] = lerp(a[k], v, q)
            if arc: m = math.sin(q * math.pi); s.S['la'] += arc[0] * m; s.S['z'] += arc[1] * max(0, m) ** .8; s.S['tip'] += arc[2] * m
            yield
    def orbit(s, n, th0, th1, r1, z1, how='both', roll=0.0):      # round him on its cable, its glass away from him
        S = s.S; r0 = math.hypot(S['al'], S['la']); z0, tip0, w0, roll0 = S['z'], S['tip'], S['w'], S['roll']; y0 = S['yaw']
        for i in range(n):
            q = EASE[how]((i + 1) / n) if isinstance(how, str) else how((i + 1) / n); th = lerp(th0, th1, q); r = lerp(r0, r1, q); a = math.radians(th); want = 90 - th - s.base; k = min(1, (i + 1) / 5)
            S.update(al=math.cos(a) * r, la=math.sin(a) * r, z=lerp(z0, z1, q), tip=tip0 * (1 - k), w=lerp(w0, 1, k), roll=roll0 + roll * q, yaw=y0 + ((want - y0 + 180) % 360 - 180) * k if k < 1 else want); yield
    def tofist(s):                                   # the same place, measured from his fist
        S = s.S; h = s.hand(0); a = math.radians(s.base); S['al'] -= math.cos(a) * h[0] * (1 - S['w']); S['w'] = 1
    def back(s, n, arc=(-10, 2, 0)): al, la, yaw = REST[s.side_][s.L]; return s.go_(n, arc=arc, al=al, la=la, z=2.5 if s.L == 1 else 0, yaw=turnto_(s.S['yaw'], yaw), tip=0 if s.L == 1 else 6, roll=round(s.S['roll'] / 360) * 360, w=0)
    def hanging(s, far=0):                           # level 1: a weight on a string: it lags and swings; far: that much further ahead of his fist
        al, la, yaw = REST[s.side_][1]; h0 = s.rest.near; h = s.hand(0); a = math.radians(s.base); u, v = math.cos(a), math.sin(a); want = [s.x + (al + far) * u - la * v + h[0] - round(h0[0]), s.y / D + (al + far) * v + la * u, max(0, -h[1] - round(-h0[1]) + 2.5)]
        if s.sim is None: s.sim = want[:]
        for i in range(3): s.v[i] = (s.v[i] + (want[i] - s.sim[i]) * .16) * .8; s.sim[i] += s.v[i]
        s.sim[2] = max(0, s.sim[2]); x, y = s.sim[0] - s.x, s.sim[1] - s.y / D; go = s.v[0] * u + s.v[1] * v; s.S.update(al=x * u + y * v, la=-x * v + y * u, z=s.sim[2], yaw=yaw + s.v[0] * 4, tip=max(-34, min(34, -go * 9)), roll=0, w=0)
    def drawn(s, slack=0):                           # level 2, 3: it stays where it is till the cable is tight, then it comes, and hops
        al, la, yaw = REST[s.side_][s.L]; a = math.radians(s.base); u, v = math.cos(a), math.sin(a); k = 1 if s.side_ == 'right' else 1 / D; here = (s.x * u + s.y * v) * k; s.world = here + al if s.world is None else s.world; x0 = s.world; s.world = max(s.world, here + al - slack); go = s.world - x0
        s.S.update(al=s.world - here, tip=s.S['tip'] + ((18 if go > .15 else 6) - s.S['tip']) * .3, z=max(0, min(6, go * 1.1 - 2)) if go > 2 else max(0, s.S['z'] - 1.6))
    def set_(s, sc): pass                            # tube_moves.py
def part(r, me): return 'grip' if r.who == 'grip' else H.part(r, me)
def marks(me): m = H.marks(me); x, y = me.hand(0); m['hand'] = (x * me.f, y); return m
def both(his, ways): return lambda me: _both(his(me), ways(me))
def _both(a, b):
    end = object(); x = y = 0
    while x is not end or y is not end:
        x = next(a, end) if x is not end else end; y = next(b, end) if y is not end else end
        if x is not end or y is not end: yield
def keyed(me, *ks):                                  # (pose, frames, px he goes, how) ..
    k = 1 if me.side_ == 'right' else .62
    for p, n, go, how in ks: yield from me.play(Key(me.posed(p) if not p.seen else p, n, go * k, how))
def turning(me, n, a, b, how): p0 = me.p; me.calm = False; return _turning(me, n, a, b, how, p0)
def _turning(me, n, a, b, how, p0):
    for i in range(n): q = EASE[how]((i + 1) / n) if isinstance(how, str) else how((i + 1) / n); me.p = p0.mix(me.reach(lerp(a, b, q)), min(1, (i + 1) / 6)); yield
SWEEP = lambda t: t * t * (2.2 - 1.2 * t)
A0, A1, A2, A3 = 150, -78, -92, 170                  # where a light begins, ends, runs out to, and where the next, coming back, ends (and runs out to A3 + 14)
def wind(me): return turning(me, 8, 180, A0, 'both')
def wind_way(me): me.tofist(); th = math.degrees(math.atan2(me.S['la'], me.S['al'])) % 360; return me.orbit(8, th if me.L > 1 else th + 0, A0, 18 + 3 * me.L, 3 + me.L)
def chain_(*g):
    for q in g: yield from q
def there(me): yield from turning(me, N_, A0, A1, SWEEP); yield from turning(me, 4, A1, A2, 'out')
def there_way(me): n = me.count; R = OUT[me.L][n - 1]; yield from me.orbit(N_, A0, A1, R, 5 + 2 * n, SWEEP, -360 * (me.L == 1)); yield from me.orbit(4, A1, A2, R, 9 + 2 * n, 'out')
def back(me): yield from turning(me, N_, A2, A3, SWEEP); yield from turning(me, 4, A3, A3 + 14, 'out')
def back_way(me): n = me.count; R = OUT[me.L][n - 1]; yield from me.orbit(N_, A2, A3, R, 5 + 2 * n, SWEEP, 360 * (me.L == 1)); yield from me.orbit(4, A3, A3 + 14, R, 9 + 2 * n, 'out')
def ends(me): return keyed(me, (STAND, 6, 0, 'both'))
def ends_way(me):                                    # the first six of fourteen frames of its way home; home has the rest
    g = me.back(14); return (next(g) for _ in range(6))
def home(me): yield from keyed(me, (HANG if me.hang else DRAG, 8, 0, 'both')); me.p = me.rest; me.calm = True
def home_way(me): return me.back(8, (0, 0, 0))
def heavy_in(me): return turning(me, 7, 0, 180, 'both')
def heavy_in_way(me): me.tofist(); return me.orbit(7, 0 if me.side_ == 'right' else 70, 178, 24, 5)
UP_ = P(near=(-4, -14), far=(-2, -13), lean=-.3, head=(-1, 0), sink=2.6, feet=((-5, 0), (4, 0))); DOWN_ = P(near=(10, -7), far=(8, -5), lean=.46, head=(1, 2), tilt=12, sink=3.6, feet=((-6, 0), (6, 0)))
def heavy(me): yield from keyed(me, (UP_, 9, -3, 'both'), (DOWN_, 6, 6, 'into'), (DOWN_, 12, 0, 'line'), (STAND, 10, 0, 'both'))
def heavy_way(me):                                   # up behind him, over, down before him with one corner first; then it falls back on its foot
    S = me.S; al, la, yaw = LAND[me.side_][me.L]; r0 = abs(S['al']); h = T.LV[me.L]['box'][0]; y0 = S['yaw']; l0 = S['la']; w0 = S['w']; t0 = S['tip']
    def arc(ang, r, tip, q): a = math.radians(ang); S.update(al=math.cos(a) * r, la=lerp(l0, la, q), z=max(h * .45, 9 + math.sin(a) * r * .72 * (1 if me.side_ == 'right' else .8) + h * .3) - h / 2, tip=tip, yaw=lerp(y0, turnto_(y0, yaw), min(1, q * 2)), w=w0 * (1 - q), roll=0)
    for i in range(9): q = EASE['both']((i + 1) / 9); arc(lerp(182, 116, q), lerp(r0, al * .62, q), lerp(t0, -50, q), q / 2); yield
    for i in range(6): q = ((i + 1) / 6) ** 1.8; arc(lerp(116, -8, q), lerp(al * .62, al, q), lerp(-50, 34, q), .5 + q / 2); yield
    yield from wait(12); yield from me.go_(7, 'both', z=0, tip=0, al=al - 2)
def set_in(me): return keyed(me, (P(near=(3, -9), far=(1, -8), lean=.26, sink=2.6, feet=((-5, 0), (4, 0))), 6, 0, 'both'))
def set_in_way(me): return wait(6)
def put(me): yield from keyed(me, (P(near=(4, -15), far=(2, -13), lean=-.14, sink=1, feet=((-5, 0), (4, 0))), 5, 0, 'both'), (P(near=(10, -8), far=(8, -6), lean=.34, sink=3.2, head=(1, 1), feet=((-6, 0), (5, 0))), 6, 0, 'into'), (HOLD[0], 10, 0, 'out'))
def put_way(me): al, la, yaw = SET[me.side_][me.L]; L = me.L; side = me.side_; yield from me.go_(11, 'both', (dict(right=-16, down=10, up=-14)[side], 9 + 3 * L, 12), al=al, la=la, yaw=turnto_(me.S['yaw'], yaw), tip=0, z=0, w=0, roll=0)
def lean(e):                                         # leans back against what wants out: a round of 21 frames
    def g(me):
        me.calm = False
        for i in range(22): k = i // 3 / 7; p = copy.copy(HOLD[e - 1]); p.lean -= .05 * math.sin(k * math.tau * (2 if e == 3 else 1)); me.p = me.posed(p); yield
    return g
def pull(a, b): return lambda me: keyed(me, (HOLD[b - 1], 6, -.5, 'both'))
def letgo(me): yield from keyed(me, (P(near=(3, -9), far=(0, -7), lean=-.46, sink=3.6, head=(-1, 0), feet=((-8, 0), (3, 0))), 4, -3, 'out'), (STAND, 12, 0, 'both'))
def take(me): yield from keyed(me, (P(near=(9, -9), far=(7, -7), lean=.2, sink=2), 6, 0, 'both'), (P(near=(-1, -12), far=(-3, -9), lean=-.3, sink=3, feet=((-6, 0), (4, 0))), 6, 0, 'both'), (STAND, 6, 0, 'both'))
def take_way(me): yield from wait(6); yield from me.back(12, (dict(right=-14, down=10, up=-14)[me.side_], 3 + 2 * me.L, 0))
def lurch(me): me.named = ['back', 'one', 'two', 'one', 'lies', 'lies', 'up', 'up2']; yield from H.himself.lurch(me, 40, lambda: None)
def lurch_way(me):
    for i in range(37): me.hanging(7 if 4 < i < 34 else 0) if me.L == 1 else me.drawn(9); yield
    yield from me.go_(9, 'both', **_rest(me))
def _rest(me): al, la, yaw = REST[me.side_][me.L]; return dict(al=al, la=la, z=2.5 if me.L == 1 else 0, yaw=yaw, tip=0 if me.L == 1 else 6)
def simmed(me):                                      # it follows by itself, as long as the film goes
    while True: me.hanging() if me.L == 1 else me.drawn(); yield
SCRIPT = dict(wind=(wind, wind_way), there=(there, there_way), back=(back, back_way), there_end=(ends, ends_way), back_end=(ends, ends_way), home=(home, home_way), heavy_in=(heavy_in, heavy_in_way), heavy=(heavy, heavy_way), set_in=(set_in, set_in_way), put=(put, put_way),
    pull12=(pull(1, 2), lambda me: wait(6)), pull23=(pull(2, 3), lambda me: wait(6)), letgo=(letgo, lambda me: wait(16)), take=(take, take_way))
BY = ('idle', 'walk', 'run', 'dash', 'land', 'home', 'wind', 'set_in')      # what is told apart by how it is carried: name + 1 hangs, 2 dragged
NAMES = (*(f'{n}{k}' for n in BY for k in (1, 2)), 'tired', 'there', 'there_end', 'back', 'back_end', 'round', 'heavy_in', 'heavy', 'put', 'lean1', 'lean2', 'lean3', 'pull12', 'pull23', 'leanwalk', 'letgo', 'stand', 'take'); ONLY = {'round': ('right',)}
HIT = dict(heavy=((15, 'lands'),), put=((10, 'down'),), letgo=((0, 'out'),))
def before(me, name):                                # what the move ahead of it left, him and set
    S = me.S; f = me.side_
    def at(th, r, z): a = math.radians(th); S.update(al=math.cos(a) * r, la=math.sin(a) * r, z=z, yaw=90 - th - me.base, tip=0, roll=0, w=1)
    n = me.count; R = OUT[me.L][n - 1]
    if name == 'there': me.p = me.reach(A0); at(A0, 18 + 3 * me.L if n == 1 else R, 3 + me.L if n == 1 else 9 + 2 * n)
    if name in ('back', 'there_end'): me.p = me.reach(A2); at(A2, R, 9 + 2 * n)
    if name == 'back_end': me.p = me.reach(A3 + 14); at(A3 + 14, R, 9 + 2 * n)
    if name == 'home':
        me.p = me.posed(STAND)
        if me.came != 't': at(A3 + 14 if me.came == 'b' else A2, R, 9 + 2 * n); [None for _ in ends_way(me)]
    if name == 'heavy' and me.L == 1: me.p = me.reach(180); at(178, 24, 5)
    if name == 'put': me.p = me.posed(P(near=(3, -9), far=(1, -8), lean=.26, sink=2.6, feet=((-5, 0), (4, 0))))
    if name in ('lean1', 'lean2', 'lean3', 'pull12', 'pull23', 'leanwalk', 'letgo', 'take', 'stand'): al, la, yaw = (LAND if me.came == 'h' else SET)[f][me.L]; S.update(al=al, la=la, z=0, yaw=yaw, tip=0, roll=0, w=0); me.p = me.posed(HOLD[dict(pull23=1, lean2=1, lean3=2, letgo=1).get(name, 0)] if name not in ('take', 'stand') else STAND)
    if name not in BY and name != 'tired' or name == 'home': me.calm = False
def round_(me):                                      # 36 places of 10 degrees about him, clockwise from his right as we see it; he looks after it; 14 to 22 he looks left, mirrored in the px: there the sword's num mirrors too
    for i in range(37):
        W = i * 10 % 360; me._dir = 'right' if W < 50 or W > 310 else 'down' if W <= 130 else 'left' if W < 230 else 'up'; me.base = {'right': 0, 'left': 180, 'down': 90, 'up': -90}[me._dir]; th = turnto_(0, W - me.base) if me._dir != 'left' else 180 - W
        me.calm = False; me.p = me.reach(th); me.base = 0; a = math.radians(W); R = OUT[me.L][2]; me.S.update(al=math.cos(a) * R, la=math.sin(a) * R, z=9 + me.L, yaw=90 - W, tip=0, roll=0, w=1); yield
def moves(name, f, level, tube=0, part=part, num=numbers, marks=marks, count=1, cls=None):
    base = name.rstrip('123') if name not in ('lean1', 'lean2', 'lean3', 'pull12', 'pull23') else name; k = name[-1] if base in BY else '2'; C_ = cls or Cabler
    class Me(C_): hang = k == '1'
    Me.tube = tube; Me.count = count; how = dict(part=part, num=num, marks=marks); steps = [None]
    def simulate(me):
        steps[0] = steps[0] if steps[0] and steps[0][0] is me else (me, simmed(me)); next(steps[0][1])
    if base in ('walk', 'run', 'leanwalk'):
        def hold(me):
            if base == 'leanwalk': al, la, yaw = SET[me.side_][me.L]; me.S.update(al=al, la=la, z=0, yaw=yaw, tip=0, roll=0, w=0); w = me.c.t / H.STEP % 1; r = HOLD[1]; q = copy.copy(me.p); h = me.posed(r); q.near, q.far, q.head, q.sink = h.near, h.far, h.head, 1.6 + q.sink * .6; q.lean = r.lean + .3 * (q.lean - .1); q.pitch = h.pitch + .3 * q.pitch; me.p = q; return
            q = copy.copy(me.p); r = me.rest; bob = round(q.sink * .8); q.near = (r.near[0], r.near[1] + bob); q.far = r.far and (r.far[0], r.far[1] + bob)
            if me.side_ == 'right': q.lean = (r.lean + .3 * (q.lean - .1)) if base == 'walk' else max(q.lean, r.lean) * .92
            else: q.pitch = q.pitch * (.5 if base == 'walk' else .8) + r.pitch * .5
            me.p = q; simulate(me)
        return (H.falls if base == 'run' else H.limp)(f, level, Me, hold, **how)
    if base in ('idle', 'tired', 'stand'):
        def g(me):
            before(me, base)
            if base == 'tired': me.still = 12; me.calm = False
            if base == 'stand': me.rest = me.p = me.posed(STAND); me.calm = True
            for i in range(H.SWAY + 1):
                if base == 'tired': u = .5 - .5 * math.cos(i / 12 * math.tau); me.p = copy.copy(me.posed(P(sink=3, lean=.36, head=(1, 2), tilt=16, near=(4, -6), far=(7, -4), feet=((-4, 0), (4, 0))))); me.p.sink = 3 - u; me.p.head = (me.p.head[0], me.p.head[1] - .8 * u)
                yield
        fr = film(Me, g, level, f, **how)
        if base == 'tired': fr = fr[:12]; [setattr(q, 'ticks', 6) for q in fr]; return fr
        out = [fr[int(i * 4.5)] for i in range(16)]; [setattr(q, 'ticks', 9) for q in out]; return out
    if base == 'round': return film(Me, round_, level, f, go=False, **how)[:36]
    if base in ('lean1', 'lean2', 'lean3'): return film(lambda *a: _made(Me, a, base), lean(int(base[-1])), level, f, **how)[:21]
    if base in ('dash', 'land'): Me.falls = True; script = lambda me: _whole(lurch(me), lurch_way(me))
    else: script = both(*SCRIPT[base])
    n = [0]; ends_ = base in ('dash', 'land', 'home')
    def make(c, x, y, l, f): me = _made(Me, (c, x, y, l, f), base); me.t0 = 1 - n[0] if ends_ else 0; return me
    if ends_: n[0] = film(make, script, level, f, count=True)
    fr = film(make, script, level, f, **how)
    for i, w in HIT.get(base, ()): fr[i].hit = w
    if base in ('dash', 'land'): fr[H.DROP - 1].hit = 'lands'; return fr[:H.DROP] if base == 'dash' else fr[H.DROP:]
    return fr
def _made(cls, a, name): me = cls(*a); before(me, name); return me
def _whole(a, b):                                    # as long as a goes
    for _ in a: next(b, None); yield
