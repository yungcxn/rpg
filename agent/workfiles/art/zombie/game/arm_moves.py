# arm_moves.py: him with his own far arm in the other hand (arm.py, armheavy.py: It Holds On), for game.py: a sheet by the body's level. the arm is no px here: limb_moves.py has it on the same frames by its own
# level, limb.py is the pen's rule. a move's last figure is what his hand has: 0 nothing (it hangs on a foe), 1 an arm of level 1, 2 one of level 2 or 3; without a figure it is one for all.
# mark hand: where the arm's root is. the far arm is gone in every frame, its empty sleeve is in his px. where he looks: haul, sling_in, hurl at the foe; drag_in, dragwalk, drag_end away from it;
# turn is two frames (his feet) of whichever way the arm points while it goes round; sling_end, hurl_end the way the foe came down. down after haul, or after lift: the game turns him first if need be
# order: wind light (on 3 to 5 it meets) light_end; shoulder, head (on 9); haul down (on 7) or haul down lift down, down_end; drag_in dragwalk.. then drag_end | sling_in turn.. sling_end | hurl (on 18) hurl_end
from game import *
import him_moves as H, himself, zombie, arm as A
from him_moves import P, Key, numbers
WIND, FELL = A.WIND, A.FELL
from armheavy import LIFT, DOWN
STOOP = P(sink=4, lean=.3, head=(1, 2), tilt=16, near=(8, -3), feet=((-5, 0), (6, 0)))
SWING = P(sink=4, lean=-.2, head=(0, 1), tilt=8, near=(9, -4), feet=((-3, 0), (5, 0)))
HURL = (P(sink=4, lean=.3, head=(1, 2), tilt=16, near=(7, -3), feet=((-5, 0), (5, 0))), P(sink=0, lean=-.1, head=(-1, 0), tilt=-10, near=(0, -18), feet=((-4, 0), (4, 0))), P(sink=4, lean=-.42, head=(-3, 1), tilt=-20, near=(-9, -8), feet=((-5, 0), (5, 0))), P(sink=4, lean=.42, head=(3, 1), tilt=20, near=(9, -8), feet=((-5, 0), (5, 0))))
SHOULDER = (P(sink=2, lean=-.2, head=(-1, 0), tilt=-8, near=(-6, -4), feet=((-4, 0), (2, 0))), P(sink=2, lean=.62, head=(0, 2), tilt=18, near=(-5, -6), feet=((-8, 0), (4, 0))))
HEAD = (P(sink=0, lean=-.34, head=(-3, -1), tilt=-26, near=(-4, -2), feet=((-3, 0), (4, 0))), P(sink=4, lean=.6, head=(4, 4), tilt=40, near=(-3, -5), feet=((-6, 0), (5, 0))))
class Cloth(A.Sleeve):
    """the empty sleeve, on a clock that closes with his: it has hung there a while before the first frame"""
    def __init__(s, me): s.me = me; s.p = None; s.pull = None; s.v = [[0, 0] for _ in range(4)]
    def root(s):
        m = s.me; p = m.live()
        if m.side_ == 'right': return m.placed((-2.6 + 5 * p.lean, -8 + round(p.sink)), p)
        return (4.4 if m.side_ == 'down' else -5.4), -9 + round(p.sink) + (zombie.tipped(5, m.side_, p.pitch) if p.pitch else 0)
    def go(s, t):
        m = s.me; low, m.y = m.y, m.y; s.tick(None, t * math.tau / (m.still or H.SWAY) / .06); p = m.live(); r = s.root()
        if m.side_ != 'right' and p.pitch >= 30:     # he lies or nearly: it lies beside him, it does not hang over him
            for q in s.p[1:]: q[1] = min(q[1], m.y + r[1] + 2.5)
class Armer(H.Him):
    k = 0; wake_ = False; cloth = None
    def __init__(s, c, x, y, level, f): super().__init__(c, x, y, level, f); s.rest = s.p = s.resting(); s.cloth = Cloth(s); s.hung = False
    def resting(s):
        if not s.k: return P()
        h = s.hold_(); q = P(near=h); q.seen = '' if s.side_ == 'right' else s.side_; return q
    def hold_(s): one = s.k == 1; return (6, -11) if one and s.side_ == 'right' else (4 + (s.level == 3), -5) if s.side_ == 'right' else (-7 if s.side_ == 'down' else 7, -8 if one else -3)
    def live(s):
        p = super().live(); p.t = p.t if s.calm else p.t // 3 * 3; p.far = None; p.hide = (*p.hide, 'far') if 'far' not in p.hide else p.hide; return p
    def placed(s, q, p):                             # a px of his as it lies once he is turned round his feet
        if abs(p.fall) < 1: return q
        a = math.radians(p.fall); x, y = q; x, y = x * math.cos(a) - (y + 3) * math.sin(a), -3 + x * math.sin(a) + (y + 3) * math.cos(a); o = copy.copy(p); zombie.cell(s.level, s.side_, o); return x, y + o.down_
    def hand(s, which=0):
        p = s.live()
        if p.near: q = zombie.arm(s.side_, p.near, 0, p)[1]
        else: q = dict(right=(0, -2), down=(-5, -2), up=(5, -2))[s.side_]; q = (q[0], q[1] + round(p.sink * .5) + (round(zombie.tipped(3, s.side_, p.pitch)) if p.pitch else 0))
        return s.placed(q, p)
    def tick(s):
        super().tick()
        if not s.hung: s.hung = True; [s.cloth.go(i - 90 + s.c.t + s.t0) for i in range(90)]
        s.cloth.go(s.c.t + s.t0)
    def draw(s, sc):
        if s.wake_: H.wake(s, sc)
        super().draw(sc)
        if not s.hidden: sc.who = s; sc.put(Cell(s.cloth.px(s), True), s.x, s.y, lift=s.lift, shadow=False, z=.4 if s.side_ == 'right' else .6)
def marks(me): m = H.marks(me); x, y = me.hand(0); m['hand'] = (x * me.f, y); return m
def keyed(me, *ks):                                  # (pose, frames, px he goes, how) ..
    me.calm = False; k = 1 if me.side_ == 'right' else .62
    for p, n, go, how in ks: yield from me.play(Key(p, n, go * k, how))
def rests(me, n): return keyed(me, (me.rest, n, 0, 'both'))
def dragged(me):                                     # the pose of who hauls something heavy after him, over whatever his feet do
    p = copy.copy(me.p); h = H.faced(P(near=(-6, -5), lean=.34, tilt=16), 1 if me.dir == 'down' else -1) if me.side_ != 'right' else None; bob = round(p.sink * .6)
    if h is None: p.near = (-6, -5 + bob); p.lean = .34 + .5 * (p.lean - .15); p.tilt = 16; p.head = (1, 1)
    else: p.near = (h.near[0], h.near[1] + bob); p.pitch = h.pitch + .4 * p.pitch
    return p
def drag_pose(me): was = me.p; me.p = H.limp_pose(me, 0); q = dragged(me); me.p = was; return q
def body(me, a, b): return keyed(me, (a, 6, -2, 'both'), (b, 3, 7, 'into'), (b, 3, 0, 'line'), (me.rest, 6, 0, 'both'))
SCRIPT = dict(                                       # (what the move ahead of it left: a pose, None: at rest; his poses)
    wind=(None, lambda me: keyed(me, (WIND, 4, -2, 'both'))), light=(WIND, lambda me: keyed(me, (WIND, 3, 0, 'line'), (FELL, 3, 5, 'into'), (FELL, 3, 0, 'line'))), light_end=(FELL, lambda me: rests(me, 6)),
    shoulder=(None, lambda me: body(me, *SHOULDER)), head=(None, lambda me: body(me, *HEAD)), take=(None, lambda me: take(me)),
    haul=(None, lambda me: keyed(me, (STOOP, 5, 0, 'both'), (LIFT, 7, -2, 'out'), (LIFT, 4, 0, 'line'))), down=(LIFT, lambda me: keyed(me, (LIFT, 3, 0, 'line'), (DOWN, 4, 5, 'into'), (DOWN, 6, 0, 'line'))),
    lift=(DOWN, lambda me: keyed(me, (LIFT, 7, -2, 'out'), (LIFT, 2, 0, 'line'))), down_end=(DOWN, lambda me: rests(me, 7)), drag_in=(None, lambda me: keyed(me, (drag_pose(me), 5, 0, 'both'))), drag_end=(drag_pose, lambda me: rests(me, 6)),
    sling_in=(None, lambda me: keyed(me, (SWING, 5, 0, 'both'))), sling_end=(lambda me: turn_pose(me, 0), lambda me: keyed(me, (turn_pose(me, 0), 5, 0, 'line'), (me.rest, 7, 0, 'both'))),
    hurl=(None, lambda me: keyed(me, (HURL[0], 7, 0, 'both'), (HURL[1], 5, 0, 'line'), (HURL[2], 6, 0, 'into'), (HURL[2], 6, 0, 'line'))), hurl_end=(HURL[3], lambda me: rests(me, 9)), land_end=(lambda me: H.VIEW[me.side_]['up2'] if me.side_ != 'right' else P(sink=2, lean=.12, tilt=8), lambda me: rests(me, 6)))
def take(me):                                        # he bends and gives it his hand; from here on it is held
    k, me.rest = me.rest, P(); me.p = P(); yield from keyed(me, (P(sink=4, lean=.34, head=(1, 2), tilt=18, near=(9, -2), feet=((-5, 0), (4, 0))), 4, 0, 'both'), (k, 5, 0, 'both')); me.rest = k
def turn_pose(me, i): side = me.side_ == 'right'; q = P(sink=3, lean=.3, head=(1, 1), tilt=14, near=(9, -4)) if side else H.F(0, (-8, -2) if me.side_ == 'down' else (8, -4), None, (0, 1), 3, v=me.side_); q.feet = ((-4, 0), (4, 0)) if i == 0 else ((-2, 0), (5, 0)); return q
def lurch(me): me.named = ['back', 'one', 'two', 'one', 'lies', 'lies', 'up', 'up2']; yield from himself.lurch(me, 40, lambda: None)
BY = dict(idle='012', walk='012', land_end='012', hurt='012', take='12', wind='12', light_end='012', down_end='12', sling_end='2', hurl_end='2'); FREE = ('shoulder', 'head', 'haul', 'drag_in', 'drag_end', 'sling_in', 'hurl')      # FREE: they begin with an empty hand
NAMES = (*(n + k for n, K in BY.items() for k in K), 'run', 'dash', 'land', 'tired', 'light', 'shoulder', 'head', 'haul', 'down', 'lift', 'drag_in', 'dragwalk', 'drag_end', 'sling_in', 'turn', 'hurl')
HIT = dict(light=(3, 'meets'), shoulder=(9, 'hit'), head=(9, 'hit'), down=(7, 'lands'), hurl=(18, 'lands'), take=(3, 'takes')); ENDS = ('land_end', 'hurt', 'light_end', 'shoulder', 'head', 'down_end', 'drag_end', 'sling_end', 'hurl_end', 'take')
def base_(name): return name[:-1] if name[-1] in '012' else name
def begun(me, base):
    at = SCRIPT[base][0] if base in SCRIPT else None
    if at is not None: at = at(me) if callable(at) else at; me.p = H.faced(at, 1 if me.dir == 'down' else -1) if me.side_ != 'right' and not at.seen else at; me.calm = False
def moves(name, f, level, cls=Armer, k=None, part=H.part, num=numbers, marks=marks, rounds=4):
    base = base_(name); k = k if k is not None else int(name[-1]) if name[-1] in '012' else 0; how = dict(part=part, num=num, marks=marks)
    class Me(cls): pass
    Me.k = k; Me.move = base
    if base in ('walk', 'dragwalk'):
        def hold(me):
            if base == 'dragwalk': me.p = dragged(me); return
            if not k: return
            p = copy.copy(me.p); r = me.rest; p.near = (r.near[0], r.near[1] + round(p.sink * .8)); me.p = p
        return H.limp(f, level, Me, hold, rounds, **how)
    if base == 'run': return H.falls(f, level, Me, lambda me: None, rounds, **how)
    if base in ('dash', 'land'):
        Me.wake_ = True; fr = film(Me, lurch, level, f, **how)
        fr = fr[:-6]; fr[H.DROP - 1].hit = 'lands'; return fr[:H.DROP] if base == 'dash' else fr[H.DROP:]
    if base == 'idle':
        def g(me): yield from me.stand(H.SWAY + 1)
        fr = film(Me, g, level, f, **how); out = [fr[int(i * 4.5)] for i in range(16)]; [setattr(q, 'ticks', 9) for q in out]; return out
    if base == 'tired':                              # hangs in himself; what he holds hangs with him
        def g(me):
            me.calm = False; me.still = 12
            for i in range(12 * (rounds + 1) + 1): q = .5 - .5 * math.cos(i / 12 * math.tau); me.p = P(sink=3 - q, lean=.34 - .1 * q, head=(1, 2 - .8 * q), tilt=16 - 3 * q, near=(6, -1), feet=((-3, 0), (3, 0)), sword=(0, 0, -4 + 3 * q)) if f == 'right' else H.F(26 - 8 * q, (-7, -1) if f == 'down' else (8, -1), None, (0, 1 - q), 3 - q, None, (0, 0, -4 + 3 * q), f); yield
        fr = film(Me, g, level, f, warm=12 * rounds, **how)[:12]; [setattr(q, 'ticks', 6) for q in fr]; return fr
    if base == 'turn':
        def g(me):
            for i in range(2): me.p = turn_pose(me, i); me.calm = False; me.still = 12; yield
            yield
        return film(Me, g, level, f, **how)[:2]
    if base == 'hurt':
        def script(me): me.struck(-1 if f != 'down' else 1); yield from me.stand(12)
    else: script = SCRIPT[base][1]
    n = [0]
    def make(c, x, y, l, f): me = Me(c, x, y, l, f); begun(me, base); me.t0 = 1 - n[0] if base in ENDS else 0; return me
    if base in ENDS: n[0] = film(make, script, level, f, count=True)
    fr = film(make, script, level, f, **how)
    if base in HIT: i, w = HIT[base]; fr[i].hit = w
    return fr
