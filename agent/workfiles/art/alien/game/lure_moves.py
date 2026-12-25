# lure_moves.py: the Lure (body lampb) for game.py: him in every pose of lure3.py and lastone.py, without his lamps, so that no pose is drawn once more for a lamp that is out.
# marks: lamp1..3 where a lamp hangs that is home (his own lag in it), seat1..3 its empty place (the shut lid is laid there while the lamp is out or more than 5 px off), hand his near
# hand, sun the middle of the sun he bears. what flies, burns, bites and shines: lurefx_moves.py, lurebeast_moves.py; the coat, the lit grass, smears: the pen (scratch/alien/lure_game/pen.py)
# down and up are drawn new after the picked right ones. walk 1.1, run 2.0 px a tick
from game import *
import lure as base, lure3, lastone as LO, body_lamp
from lure import BACK, CALL, OPEN, LIFT, SHUT, GATHER, both, once
from lure3 import LOW
body_lamp.lamps = lambda s, p: {}                    # they are pictures of their own
class Clock(list):                                   # his mouth arms and lids go by the stage's clock: bent to a round, or held still
    turn = staticmethod(lambda t: t)
    def __setitem__(s, i, t): super().__setitem__(i, s.turn(t))
NOW = body_lamp.NOW = Clock([0])
TAU = math.tau; IDLE = 64; ROUND = 12; HELD = 40; HOME = 36; FISH = 22; BEAT = 32
WALK, RUN = 2.2, 4.0
REST0 = P(hang=dict(fin=dict(turn=7 * math.sin(-.6))))      # the first frame of idle as a pose
POSES = dict(BACK=BACK, CALL=CALL, LOW=LOW, OPEN=OPEN, LIFT=LIFT, SHUT=SHUT, GATHER=GATHER, CROUCH=LO.CROUCH, RAISE=LO.RAISE, BEAR=LO.BEAR, WIND=LO.WIND, HEAVE=LO.HEAVE, ANGLE=LO.ANGLE, TUGGED=LO.TUGGED, HOOKED=LO.HOOKED, FIST=LO.FIST,
    DEEPER=P(sink=6, lean=.28, head=(3, 2), tilt=7, near=(16, -7), far=(5, -5), feet=((-8, 0), (7, 0))))
# from the front and behind his elbows always point away from him, and an arm that comes level with its shoulder is seen short: no bar over chest or chin. elbow 0 marks such a pose
OUT = [False]; _arm, _joint = alien.arm, alien.joint
def arm(kind, level, f, hand, which, p):
    OUT[0] = kind == 'lampb' and f != 'right' and not p.elbow
    try: return _arm(kind, level, f, hand, which, p)
    finally: OUT[0] = False
def joint(a, b, u, l, bend): return _joint(a, b, u, l, max(-1, min(1, (b[1] - a[1]) / 5)) * (-1 if a[0] > 0 else 1) if OUT[0] else bend)
alien.arm, alien.joint = arm, joint
Q = lambda sink, head, near, far, feet=((-3, 0), (3, 0)), tilt=0: P(sink=sink, head=head, near=near, far=far, feet=feet, tilt=tilt, elbow=0)
WIDE = ((-4, 0), (4, 0)); EDIW = ((4, 0), (-4, 0))
DOWN = dict(BACK=Q(2, (0, -1), (-13, -21), (14, -20)), CALL=Q(1, (0, 1.4), (-9, -2), (13, -9)), LOW=Q(5, (0, 3), (-7, 2), (13, -8), ((-5, 0), (4, 1))), OPEN=Q(4, (0, 2), (-8, -2), (8, -3), WIDE), LIFT=Q(-1, (0, -1), (-12, -25), (12, -24)),
    SHUT=Q(2, (0, 1), (-1.5, -7), (2.5, -7)), GATHER=Q(3, (0, 1), (-6, -7), (6, -7)), CROUCH=Q(5, (0, 3), (-7, -4), (7, -4), WIDE), RAISE=Q(0, (0, 0), (-5, -28), (6, -27)), BEAR=Q(4, (0, 2), (-5, -25), (6, -24), ((-5, 0), (5, 0))),
    WIND=Q(5, (0, -2), (-7, -24), (7, -25), ((-4, -1), (5, 1)), -5), HEAVE=Q(4, (0, 4), (-7, 1), (10, -2), ((-5, -1), (4, 2)), 4), ANGLE=Q(5, (0, 2), (-6, 0), (9, -3), ((-4, 0), (5, 1))), TUGGED=Q(6, (0, 4), (-6, 3), (8, 0), ((-5, 0), (5, 1)), 4),
    HOOKED=Q(3, (0, -1), (-8, -22), (11, -19), ((-4, 0), (4, 1)), -4), FIST=Q(4, (0, 2), (-7, -5), (7.5, -5), WIDE), DEEPER=Q(6, (0, 2.6), (-6, 1), (9, -2), ((-4, 0), (5, 1))))
UP = dict(BACK=Q(2, (0, 1), (14, -13), (-14, -14)), CALL=Q(1, (0, -1), (14, -21), (-11, -6)), LOW=Q(5, (0, -1.6), (14, -12), (-12, -6), ((5, 0), (-4, -1))), OPEN=Q(4, (0, 0), (12, -5), (-12, -5), EDIW), LIFT=Q(-1, (0, 0), (13, -25), (-13, -24)),
    SHUT=Q(2, (0, 0), (8, -9), (-8, -9)), GATHER=Q(3, (0, 1), (10, -6), (-10, -6)), CROUCH=Q(5, (0, 1), (9, -5), (-9, -5), EDIW), RAISE=Q(0, (0, 1), (7, -28), (-8, -27)), BEAR=Q(4, (0, 2), (8, -26), (-9, -25), ((5, 0), (-5, 0))),
    WIND=Q(5, (0, 3), (12, -18), (-12, -19), ((4, 1), (-5, -1)), 4), HEAVE=Q(4, (0, -2.4), (9, -23), (-10, -21), ((5, 1), (-4, -2)), -4), ANGLE=Q(5, (0, 0), (12, -16), (-11, -6), ((4, 0), (-5, -1))), TUGGED=Q(6, (0, -2), (11, -20), (-11, -8), ((5, 0), (-5, -1)), -4),
    HOOKED=Q(3, (0, 2.4), (12, -13), (-12, -12), ((4, 0), (-4, -1)), 4), FIST=Q(4, (0, 1), (9, -10), (-9, -9), EDIW), DEEPER=Q(6, (0, .6), (12, -15), (-11, -5), ((4, 0), (-5, -1))))
HANG = dict(down=((-8, -2), (8, -2)), up=((8.5, -2), (-8.5, -2)))      # his hands at rest, which is a picture without hands to go from: from here to a pose and back
def rest_(me): return me.rest if me.side_ == 'right' else P(near=HANG[me.side_][0], far=HANG[me.side_][1], elbow=0, hang=me.rest.hang)
def pose(me, n): return dict(right=POSES, down=DOWN, up=UP)[me.side_][n]
def K(me, n, frames, go=0, how='out'): return Key(pose(me, n), frames, go, how)
def way(me): return dict(right=(1, 0), down=(0, 1), up=(0, -1))[me.dir]
class Him_(Alien):
    def draw(s, sc): f, s.flash = s.flash, 0; super().draw(sc); s.flash = f
def make(c, x, y, level, f):
    me = Him_(c, x, y, 'lampb', level, f, rest=REST0); c.lu = type('L', (), dict(l=level))(); me.S = None; return me
def marks(me):
    o = {}
    for i in range(me.level): (x, y), (a, b) = body_lamp.place(me, i), body_lamp.seat(me, i); o[f'lamp{i + 1}'] = x, y - me.lift; o[f'seat{i + 1}'] = a, b - me.lift
    if me.calm:                                      # at rest crest and lamps breathe with him
        P_, B, _ = alien.picked('lampb', me.level, me.side_)
        for i in range(me.level): dx, dy = alien.shifted(P_, B, f'lamp{i + 1}', me.c.t // 4 % 8); s = math.sin(me.c.t * TAU / 64) * .7; o[f'lamp{i + 1}'] = o[f'lamp{i + 1}'][0] + dx + s, o[f'lamp{i + 1}'][1] + dy; o[f'seat{i + 1}'] = o[f'seat{i + 1}'][0] + dx + s, o[f'seat{i + 1}'][1] + dy
    if me.S and me.S.r > 1: o['sun'] = me.S.x - me.x, me.S.y - me.S.up - me.y
    if me.p.near: h = me.hand(0); o['hand'] = h[0], h[1] - me.lift
    return {k: (round(x), round(y)) for k, (x, y) in o.items()}
def part(r, me): return '' if r.who is me and not r.flat else None
def rolled(script, level, f, warm=0, **k): return film(make, script, level, f, part, marks, warm, **k)
def calm(me, n): me.p = me.rest; me.calm = True; yield from wait(n)
@functools.lru_cache(maxsize=None)
def told(script, level, f): return film(make, script, level, f, count=True)
def acted(script, level, f, tail=0, **k):            # from the first frame of idle back to it
    def s(me): yield from calm(me, IDLE); me.calm = False; yield from script(me); me.p = me.rest; me.calm = False; yield from wait(tail)
    NOW.turn = lambda t: 0
    try: return rolled(s, level, f, IDLE, **k)
    finally: NOW.turn = lambda t: t
def round_(script, level, f, warm, n, **k):          # n frames of something that comes round
    NOW.turn = lambda t: (t - warm) * 64 // n
    try: return rolled(script, level, f, warm, **k)[:n]
    finally: NOW.turn = lambda t: t
def paced(me, run, n, i0=0, ease=0):
    long = 46 if run else 27; v = RUN if run else WALK; dx, dy = way(me)
    for i in range(i0, i0 + n): me.calm = False; k = min(1, (i - i0 + 1) / ease) if ease else 1; me.p = Pose(**scene.GAIT['lampb'](me, i, i * long / ROUND, k, run)); me.p.i = 0; me.x += dx * v * k; me.y += dy * v * k; yield
import scene
def gait(level, f, run): w = ROUND * 8; return round_(lambda me: paced(me, run, w + ROUND + 1), level, f, w, ROUND, go=False)
def run_in(level, f):                                # the sail shuts, he is off; its end is the first frame of run
    n = 6
    def s(me): yield from calm(me, IDLE); yield from paced(me, True, n, ROUND - n, ease=n)
    NOW.turn = lambda t: 0
    try: return rolled(s, level, f, IDLE, go=False)
    finally: NOW.turn = lambda t: t
def halt(level, f):                                  # out of the run: he leans back into the water, the sail opens and holds him
    def s(me):
        yield from paced(me, True, ROUND * 8 + 1); w = 1
        for i in range(12):
            t = (i + 1) / 12; e = math.exp(-i * .34); dx, dy = way(me); me.x += dx * 2.4 * e * (i < 6); me.y += dy * 2.4 * e * (i < 6); me.fold = min(1.06, .4 + i * .12); me.swayto = (1.6 * e, 2 - i * .4); q = e * (i > 0)
            me.p = P(sink=2.6 * math.sin(min(1, (i + 1) / 4) * math.pi) + 1.2 * e, lean=-.16 * q, head=(-q, q) if me.side_ == 'right' else (0, q * 1.4), feet=((5 * q - 3 * (1 - q), 0), (-4 * q + 3 * (1 - q), 0)) if me.side_ == 'right' else ((-3, 0), (3, 0)), hang=dict(feelers=dict(drag=2.4 * q, wave=1.2 * q), fin=dict(turn=-14 * q + REST0.hang['fin']['turn'] * (1 - q)))); yield
        me.p = me.rest; yield from wait(9)
    NOW.turn = lambda t: 0
    try: return rolled(s, level, f, ROUND * 8 + 1)
    finally: NOW.turn = lambda t: t
def dash(me): yield from _dash(me, 56)
def _dash(me, far):
    dx, dy = way(me); g = scene.LEAP['lampb'](me, far, (dx, dy))
    for _ in g: me.calm = False; yield
def struck(me):                                      # back along his way, whichever that is
    x, y = me.x, me.y; dx, dy = way(me)
    for _ in me.struck(-1, 10):
        me.calm = False; d = (x - me.x) * me.f
        if dy: me.x, me.y = x, y - dy * d
        yield
        me.x = x - d * me.f
    me.x, me.y = x - 7 * dx, y - 7 * dy; me.calm = False; me.p = me.rest
def home_(me, n=7): d = (me.x0 - me.x) * way(me)[0] + (me.y0 - me.y) * way(me)[1]; yield from me.play(Key(rest_(me), n, d if abs(d) < 11 else 0, 'both', lift=0)); me.p = me.rest
def begun(me): me.x0, me.y0 = me.x, me.y; me.p = rest_(me)
# ---- the presses
def light(me): begun(me); yield from me.play(K(me, 'BACK', 5, how='both'), K(me, 'LOW', 3, 3, 'snap'), K(me, 'LOW', 6))
def light_all(me): yield from light(me); yield from home_(me)
def light2(me): begun(me); me.p = pose(me, 'LOW'); yield from me.play(K(me, 'BACK', 5, -3, 'both'), K(me, 'LOW', 3, 3, 'snap'), K(me, 'LOW', 6))      # one after another: out of the last one's end, not out of idle
def recall(me): begun(me); yield from me.play(K(me, 'CALL', 4), K(me, 'BACK', 9, how='both')); yield from home_(me, 7)
def lead_pose(me, w, a):                             # lead() of lure.py: his hands go with the lamp, a 0 to 1 how far off it is
    if me.side_ == 'right': return P(sink=1 + .8 * w, lean=.1 * a, head=(a, .5 * w), near=(5 + 8 * a, -13 + 2 * w), far=(6 + 4 * a, -19 - 2 * w), feet=((-4, 0), (4, 0)))
    if me.side_ == 'down': return P(sink=1 + .8 * w, head=(0, .5 * w + a), near=(-9 + 2 * a, -5 + 3 * a + 2 * w), far=(12 + a, -13 + 4 * a - 2 * w), feet=((-3, 0), (3, 0)), elbow=0)
    return P(sink=1 + .8 * w, head=(0, .5 * w - a), near=(12 + a, -14 - 5 * a + 2 * w), far=(-11, -6 - 2 * w), feet=((3, 0), (-3, 0)), elbow=0)
def leading(a, k=0):
    def s(me):
        for i in range(HELD * 3 + 1): me.calm = False; me.p = lead_pose(me, math.sin(i * TAU / HELD), a); yield
    return s
def held_in(me): begun(me); yield from me.play(Key(lead_pose(me, 0, 1), 4, how='out'))
def held_out(me): begun(me); me.p = lead_pose(me, 0, 1); yield from me.play(K(me, 'CALL', 8)); yield from home_(me)
def flare(me): begun(me); me.p = lead_pose(me, 0, 1); yield from me.play(K(me, 'GATHER', 10, how='both'), K(me, 'SHUT', 3, how='snap'), K(me, 'SHUT', 8), K(me, 'CALL', 8)); yield from home_(me)
def heavy(me): begun(me); yield from me.play(K(me, 'OPEN', 7, how='both'), K(me, 'OPEN', 2), K(me, 'LIFT', 5), K(me, 'LIFT', 5 if me.level == 3 else 1), K(me, 'SHUT', 1, 1), K(me, 'SHUT', 11), Key(rest_(me), 9, -1, 'both'))
def home_in(me): begun(me); yield from me.play(K(me, 'OPEN', 6, how='both'), K(me, 'GATHER', 9, how='both'), Key(hand_pose(me, 0), 3, how='both'))      # the pick stands 3 frames, then cuts
def hand_pose(me, w):                                # hands() of lure.py: he looks on, his hands turn slowly as if in water
    if me.side_ == 'right': return P(sink=1 + w, lean=.06, near=(10 + 2 * w, -14 - 3 * w), far=(10 - 2 * w, -20 + 3 * w), feet=((-4, 0), (4, 0)))
    if me.side_ == 'down': return P(sink=1 + w, near=(-11 - 2 * w, -8 - 3 * w), far=(11 - 2 * w, -9 + 3 * w), feet=((-3, 0), (3, 0)), elbow=0)
    return P(sink=1 + w, near=(12 + 2 * w, -9 - 3 * w), far=(-12 + 2 * w, -10 + 3 * w), feet=((3, 0), (-3, 0)), elbow=0)
def turning(me):
    for i in range(HOME * 3 + 1): me.calm = False; me.p = hand_pose(me, math.sin(i * TAU / HOME)); yield
def home_out(me): begun(me); me.p = hand_pose(me, 0); yield from home_(me)
# ---- The Last One: last() of lastone.py, him alone; the sun only as far as it lights him
class Glow: x = y = up = r = 0; held = True
def sunny(me):
    S = me.S = Glow(); S.x, S.y, S.up = me.x, me.y, 30; q = LO.shade(me.c, S); return S, q
FAR = {1: 72, 2: 60, 3: 66}; SPOT = lambda me: (me.x0 + way(me)[0] * FAR[me.level], me.y0 + way(me)[1] * FAR[me.level])
def last(me):
    begun(me); l = me.level; S, q = sunny(me); yield from me.play(K(me, 'CROUCH', 5, how='both')); beat = (9, 7, 5)[l - 1]; N = beat * l; f = me.f; ax, ay = way(me)
    def hand(): X, _, U = me.world(me.hand(0)); return X + 2 * f * abs(ax), U
    def comes(i):
        yield from wait(beat); r1 = LO.SUNR[l - 1] * (i + 1) / l; r0 = S.r; q['k'] = (i + 1) / l
        for a in (.75, 1.3, 1.12, 1): S.r = lerp(r0, r1, a) if a <= 1 else r1 * a; yield
    mid = lambda X: X if ax else me.x + (X - me.x) * .35                                             # seen from the front he bears it over his head
    S.x, S.up = hand(); S.x = mid(S.x)
    def hold():
        while S.held: X, U = hand(); S.x += (mid(X) - S.x) * .7; S.up += (U + S.r * .9 + 2 - S.up) * .7; S.y = me.y; yield
    me.c.go(hold()); yield from both(me.play(K(me, 'RAISE', N - 3, how='both'), K(me, 'BEAR', 7)), *(after(i * beat, comes(i)) for i in range(l)))
    yield from me.play(K(me, 'WIND', 6, -2, 'both')); S.held = False; x0, u0, y0 = S.x, S.up, S.y; r_ = S.r; x, y = SPOT(me)
    def fly():
        for i in range(12): k = (i + 1) / 12; S.x = lerp(x0, x, 1 - (1 - k) ** 1.7); S.y = lerp(y0, y, k if ax else 1 - (1 - k) ** 1.7); S.up = lerp(u0, r_ - 2, k ** 3.4) + 17 * math.sin(min(1, k * 1.05) * math.pi) ** .8 * (1 - k * .4); yield
        S.up = r_ - 2; yield from wait(4)
    yield from both(me.play(K(me, 'HEAVE', 2, 6, 'snap'), K(me, 'HEAVE', 6), K(me, 'ANGLE', 6, how='both')), after(1, fly()))
def far_sun(me): begun(me); S, q = sunny(me); q['k'] = 1; S.r = LO.SUNR[me.level - 1]; S.x, S.y = SPOT(me); S.up = S.r - 2; me.x += way(me)[0] * 4; me.y += way(me)[1] * 4; me.x0, me.y0 = me.x, me.y; return S, q
def fishing(me):
    far_sun(me)
    for i in range(FISH * 3 + 1): me.calm = False; me.p = pose(me, 'ANGLE').mix(pose(me, 'DEEPER'), .5 + .5 * math.sin(i * TAU / FISH)); yield
def tug(me): far_sun(me); me.p = pose(me, 'ANGLE').mix(pose(me, 'DEEPER'), .5); yield from me.play(K(me, 'TUGGED', 2, how='snap'), K(me, 'ANGLE', 4, how='both'))
def haul(me):
    S, q = far_sun(me); me.p = pose(me, 'ANGLE')
    def lit(): yield from wait(3); q['lit'] = me.level < 3; S.up = 40; yield from wait(20); q['lit'] = 1
    yield from both(me.play(K(me, 'TUGGED', 3, 3, 'snap'), K(me, 'TUGGED', 7), K(me, 'HOOKED', 3, -5, 'snap'), K(me, 'HOOKED', 7), K(me, 'FIST', 2, 2, 'snap'), K(me, 'FIST', 13)), lit())
def last_end(me): S, q = far_sun(me); q['k'] = 0; me.p = pose(me, 'FIST'); yield from me.play(Key(rest_(me), 12, -4, 'both'))
def slump(me):                                       # tired: the sail half shut hangs over him, his arms to the grass, his flanks go
    for i in range(BEAT * 3 + 1):
        b = math.sin(i * TAU / BEAT); me.calm = False; me.fold = .6 + .03 * b; me.sail = me.fold; me.sailv = 0; me.swayto = (1, i * TAU / BEAT); r = me.side_ == 'right'
        me.p = P(sink=4.6 + b, lean=.14, head=(1.6 if r else 0, 2.4 + .6 * b), tilt=9 + 2 * b if r else 0, near=(6, -3 + .5 * b) if r else (-8, -1 + .5 * b) if me.side_ == 'down' else (9, -1 + .5 * b), far=(9, -4 + .5 * b) if r else (9, -.5 + .5 * b) if me.side_ == 'down' else (-9, -1 + .5 * b), elbow=int(r), feet=((-5, 0), (5, 0)) if r else ((-4, 0), (4, 0)), hang=dict(feelers=dict(wave=1.2), fin=dict(turn=-16 + 5 * b)), phase=i * TAU / BEAT); yield
NAMES = ('idle', 'walk', 'run_in', 'run', 'halt', 'dash', 'hurt', 'tired', 'light', 'light2', 'light_end', 'recall', 'held_in', 'held', 'held_near', 'held_out', 'flare', 'heavy', 'home_in', 'home', 'home_out', 'last', 'fish', 'tug', 'haul', 'last_end')
def last_at(l): return 5 + (9, 7, 5)[l - 1] * l + 4 + 6      # the frame he heaves
def shifted_(fr, at, f):                             # a lamp torn off him throws him back, 3 3 2 1 px
    a, b = dict(right=(-1, 0), down=(0, -1), up=(0, 1))[f]
    for k, d in zip(fr[at:], (3, 3, 2, 1)): k.L = {n: {(x + a * d, y + b * d): c for (x, y), c in px.items()} for n, px in k.L.items()}; k.marks = {n: (x + a * d, y + b * d) for n, (x, y) in k.marks.items()}
    return fr
FAR_OFF, INTO = 4, 2
def held_on(fr, f):                                  # from the front and behind a lamp that lags would hang in the air over his head: at most FAR_OFF px from its place, and always INTO px into his crest
    near = lambda q, px: min(((a - q[0]) ** 2 + (b - q[1]) ** 2, a, b) for a, b in px)
    for k in fr:
        px = {q for q in k.L[''] if q[1] < -8}
        for j in [n[4:] for n in k.marks if n[:4] == 'lamp']:
            (x, y), (sx, sy) = k.marks[f'lamp{j}'], k.marks[f'seat{j}']; d = math.dist((x, y), (sx, sy))
            if d > FAR_OFF: x, y = sx + (x - sx) * FAR_OFF / d, sy + (y - sy) * FAR_OFF / d
            m, a, b = near((x, y), px); m = math.sqrt(m); r = (3.6, 2.6, 2.2)[int(j) - 1]
            if m > r + 1 - INTO: x, y = lerp(x, a, 1 - (r + 1 - INTO) / m), lerp(y, b, 1 - (r + 1 - INTO) / m)
            k.marks[f'lamp{j}'] = round(x), round(y)
    return fr
def stilled(fr, few):                                # a picture so few px from the one before it is that one
    for a, k in zip(fr, fr[1:]):
        p, q = a.L[''], k.L['']
        if p != q and sum(p.get(v) != q.get(v) for v in {*p, *q}) <= few: k.L = a.L
    return fr
def moves(name, f, level):
    fr = made(name, f, level); fr = stilled(held_on(fr, f), 3 if name == 'idle' else 12) if f != 'right' else fr; hit = dict(light=(5, 'lamp'), light2=(5, 'lamp'), flare=(10, 'flare'), heavy=(20 if level == 3 else 16, 'bite'), last=(last_at(level) + 1, 'sun')).get(name)
    if hit and fr: fr[hit[0]].hit = hit[1]
    return fr
def made(name, f, level):
    if name == 'idle': return rolled(lambda me: calm(me, IDLE * 2), level, f, IDLE)
    if name in ('walk', 'run'): return gait(level, f, name == 'run')
    if name in ('run_in', 'halt'): return globals()[name](level, f)
    if name == 'dash': return acted(dash, level, f, lift=True)
    if name == 'hurt': return acted(struck, level, f, 12)
    if name == 'light': return shifted_(acted(light_all, level, f)[:14], 5, f)
    if name == 'light2': return acted(light2, level, f)[:5] + made('light', f, level)[5:] if level > 1 else []
    if name == 'light_end': return acted(light_all, level, f)[14:]
    if name in SLOW: return every(slow(name, level, f), 2)
    if name == 'flare' and level == 1: return []
    return acted(globals()[name], level, f)
SLOW = ('held', 'held_near', 'home', 'fish', 'tired')      # he sways a px or two in 40 frames: a picture for two of them
def every(fr, n): out = fr[::n]; [setattr(k, 'ticks', 2 * n) for k in out]; return out
def slow(name, level, f):
    if name in ('held', 'held_near'): return round_(leading(1 if name == 'held' else .3), level, f, HELD * 2, HELD)
    if name == 'tired': return round_(slump, level, f, BEAT * 2, BEAT)
    if name == 'home': return round_(turning, level, f, HOME * 2, HOME)
    return round_(fishing, level, f, FISH * 2, FISH, go=False)
def loose(k, i, level):                              # for look: his lamps where they hang
    import lurefx_moves as fx
    out = {}
    for j in range(level, 0, -1):
        if f'lamp{j}' in k.marks: x, y = k.marks[f'lamp{j}']; out.update({(a + x, b + y): c for (a, b), c in fx.lamp_px(level, 'right', j, 0).items()})
    return out
