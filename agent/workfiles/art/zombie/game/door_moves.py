# door_moves.py: him with the door (doorrot.py, Between Us), for game.py: a sheet by the body's level; the door is no px here, doorslab_moves.py lays it by its own level on the same frames, and the
# sword in his back is the pen's (num: blade.py, out 0). side: the picked poses. down and up are drawn here, VIEW. idle, walk: the door stands between him and them; idle1 walk1 run1 .. 3: he
# carries it, by the door's level: over his shoulder, dragged by its head, on its edge; take1 .. 3: from there to between them, backward it is put away.
# SCRIPT: two lines of time a move, his poses and the door's ways, both from the first frame
from game import *
import him_moves as H, doorrot as R
from him_moves import F, Key, P, numbers
V = .62                                              # px on the screen of a px ahead when he looks down or up: what he does with the door is as long as the door lies there
BASE = ('idle', 'walk', 'push', 'idle1', 'idle2', 'idle3', 'walk1', 'walk2', 'walk3', 'run1', 'run2', 'run3', 'tired')
HANDS = dict(near=(8, -9), far=(8, -12)); UPRIGHT = P(sink=1, lean=-.25, near=(8, -11), far=(8, -12), feet=((-4, 0), (3, 0))); PUSH = P(sink=3, lean=.55, head=(1, 1), tilt=16, near=(11, -9), far=(11, -11), feet=((-6, 0), (5, 0)))
def carry(l): p = R.K.rest(l); p.sink = (0, 0, 1, 1)[l]; return p
SIDE = dict(rest=P(sink=1, lean=.08, **HANDS), carry1=carry(1), carry2=carry(2), carry3=carry(3), push=PUSH, haul=UPRIGHT,
    draw=P(sink=1, lean=-.12, near=(-5, -8), far=(5, -10), feet=((-4, 0), (3, 0))), arm=P(sink=2, lean=.42, head=(1, 0), tilt=10, near=(12, -9), far=(3, -10), feet=((-5, 0), (5, 0))),
    shove=P(sink=2, lean=.55, near=(11, -8), far=(10, -10), feet=((-6, 0), (4, 0))), lift=P(sink=0, lean=-.3, head=(-1, 0), tilt=-8, near=(7, -12), far=(7, -13), feet=((-4, 0), (3, 0))),
    back=P(sink=3, lean=-.4, head=(-1, 0), tilt=-14, near=(6, -11), far=(6, -13), feet=((-5, 0), (3, 0))), jump=P(sink=0, lean=.5, head=(1, 0), tilt=10, near=(9, -10), far=(9, -12), feet=((-8, -2), (-2, -3))),
    on=P(sink=2, fall=72, near=(8, -14), far=(8, -12), feet=((-3, 0), (2, 0))), on2=P(sink=2, fall=80, near=(8, -14), far=(8, -12), feet=((-3, 0), (2, 0))), crouch=P(sink=4, lean=.6, head=(2, 2), tilt=20, near=(9, -2), far=(8, -2), feet=((-5, 0), (3, 0))),
    hit=P(sink=2, lean=-.5, head=(-1, 0), tilt=-16, near=(6, -13), far=(6, -14), feet=((-2, 0), (4, 0))), under=P(sink=2, fall=-86, near=(4, -12), far=(4, -10), feet=((-3, 0), (3, 0)), hide=('sword', 'tip', 'bush')), heave=P(sink=4, lean=-.15, near=(6, -11), far=(6, -12), feet=((-4, 0), (4, 0))))
VIEW = dict(                                         # near is the hand with the iron: left on the screen from the front, right from behind
    down=dict(rest=F(0, (-5, -2), (7, -5), (0, 0), 1), push=F(30, (-6, 1), (7, 1), (0, 1), 3, ((-3, -4), (3, 3))), haul=F(-12, (-6, -5), (7, -5), (0, -1), 1, ((-3, 1), (3, 1))), draw=F(-7, (-8, -5), (7, -5), (0, -1), 1, ((-3, 0), (3, 1))),
        arm=F(22, (-6, 3), (7, -5), (0, 0), 2, ((-3, -3), (3, 3))), shove=F(26, (0, -1), (7, 0), (0, 0), 2, ((-3, -4), (3, 3))), lift=F(-14, (-6, -7), (7, -8), (0, -1), 0, ((-3, 1), (3, 1))), back=F(-18, (-6, -6), (7, -6), (0, -1), 3, ((-3, -1), (3, 1))),
        jump=F(34, (-7, -1), (7, -1), (0, 1), 0, ((-3, -5), (3, -4))), on=F(64, (-9, 1), (9, 0), (0, 0), 2, ((-3, -7), (3, -8))), on2=F(68, (-9, 1), (9, 0), (0, 0), 2, ((-3, -7), (3, -8))), crouch=F(36, (-7, 1), (7, 1), (0, 1), 4, ((-3, -2), (3, 2))),
        hit=F(-24, (-7, -7), (7, -7), (0, -1), 2, ((-3, 1), (3, 1))), under=F(-88, (-9, -4), (9, -5), (0, 0), 2, ((-3, 4), (3, 5))), heave=F(-10, (-6, -6), (7, -6), (0, -1), 4, ((-4, 0), (4, 1)))),
    up=dict(rest=F(4, (7, -10), (-7, -11), (0, 0), 1), push=F(28, (7, -11), (-7, -12), (0, 0), 3, ((-3, 4), (3, -2))), haul=F(-10, (7, -8), (-7, -9), (0, 1), 1, ((-3, 0), (3, -1))), draw=F(-7, (9, -4), (-7, -10), (0, 1), 1, ((-3, 0), (3, -1))),
        arm=F(20, (8, -13), (-7, -10), (0, 0), 2, ((-3, 3), (3, -2))), shove=F(24, (7, -12), (-7, -12), (0, 0), 2, ((-3, 4), (3, -2))), lift=F(-12, (7, -11), (-7, -12), (0, 1), 0, ((-3, 0), (3, -1))), back=F(-16, (8, -9), (-7, -10), (0, 1), 3, ((-3, 1), (3, -1))),
        jump=F(32, (8, -12), (-8, -13), (0, 0), 0, ((-3, 5), (3, 4))), on=F(60, (11, -14), (-11, -16), (0, 0), 4, ((-4, 3), (4, 2))), on2=F(62, (11, -14), (-11, -16), (0, 0), 4, ((-4, 3), (4, 2))), crouch=F(36, (8, -9), (-8, -10), (0, 1), 4, ((-3, 2), (3, -1))),
        hit=F(-20, (8, -8), (-8, -9), (0, 1), 2, ((-3, 0), (3, -1))), under=F(-52, (9, -3), (-9, -3), (0, 3), 3, ((-3, -2), (3, -3))), heave=F(-10, (7, -8), (-7, -9), (0, 1), 4, ((-4, 0), (4, -1)))))
VIEW['down']['carry1'] = VIEW['down']['carry2'] = VIEW['down']['carry3'] = F(0, (-8, -7), (8, -7)); VIEW['up']['carry1'] = F(4, (8, -8), (-8, -8)); VIEW['up']['carry2'] = VIEW['up']['carry3'] = F(10, (6, -5), (-6, -5), (0, 0), 1)
for _v, _p in VIEW.items():
    for _q in _p.values(): _q.seen = _v
WALL = dict(right=58, down=74, up=74)                # how it stands between them: 90 is square across his way, less turns its face to us (right) or to his right. from the front it stands aside, he looks past its edge
EDGE = 59                                            # falling toward the view it is seen on its edge here, a mere line: that angle is left out. past it we see its other side
WAY = dict(right=0, down=-90, up=90)
def lerp3(a, b, k): return {q: lerp(a[q], b.get(q, a[q]), k) for q in a}
def hung(l, f, w=0, sink=0):                         # where the door is while he carries it, px ahead of him, aside, high, and how it is turned on the screen (door.py hung; from behind it is new: seen
    s = w * .8                                       # past him, 2 and 3 slant from his hands down to the grass behind him)
    if f == 'down': return dict(ahead=-3, aside=-1, h=2 + .5 * s, yaw=8, fall=0, roll=s, over=0)
    if f == 'up': return dict(ahead=-2, aside=8, h=9 + .5 * s, yaw=-12, fall=0, roll=16 + s, over=1) if l == 1 else dict(ahead=-(31, 38)[l - 2], aside=0, h=0, yaw=6, fall=-72, roll=2 * s, over=1)
    return dict(ahead=-18, aside=-1, h=16 - sink + s, yaw=0, fall=-28, roll=76, over=0) if l == 1 else dict(ahead=-35, aside=-2, h=2, yaw=0, fall=-34, roll=66 + s, over=0) if l == 2 else dict(ahead=-43, aside=-1, h=10, yaw=0, fall=-16, roll=86 + s, over=0)
class Leaf(R.Rot):                                   # the door of doorrot.py, no drops and flames of its own (num), its embers breathe out and in again: a round is his sway or a round of his walk
    def skin(s): n = s.me.cycle; t = (s.c.t + s.me.t0) % n; return R.tex(s.L, dict(t=min(t, n - t), dents=s.dents))
    def tick(s): s.me.put(); l, W, _ = s.dim; s.way.append([(q[0], q[1] - q[2]) for q in (s.at(l / 2, -W / 2), s.at(l / 2, W / 2))]); del s.way[:-7]
    def level(s): s.z = (2 if s.over else 0) + s.me.y - s.at(0, 0)[1]      # how deep it lies next to him, the air it tears .6 under that
    def draw(s, sc):
        if s.me.slab: s.shadow = False; R.Free.draw(s, sc)
class Doorman(H.Him):
    """slab 0: he is drawn, 1 2 3: only the door of that level. gate: the door's state, wall: it goes with him, else it stays where it is; give: px it is knocked back"""
    slab = 0; carries = 0; cycle = H.SWAY; backed = False                # backed: it lies on his back
    def __init__(s, c, x, y, level, f):
        super().__init__(c, x, y, level, f); s.x0, s.y0 = x, y; s.give = 0; s.wall = True; s.gap = 13 + (s.slab or 2); s.wide = R.SIZE[s.slab or 2][1]; s.ways = None; s.rest = s.p = s.stance(f'carry{s.carries}' if s.carries else 'rest')
        s.gate = s.guard() if not s.carries else hung(s.carries, f); s.d = Leaf.__new__(Leaf); s.d.me = s; s.d.over = 0; R.K.Slab.__init__(s.d, c, s.slab or 2, 0, 0); s.put()
    def stance(s, n): return (SIDE if s.side_ == 'right' else VIEW[s.side_])[n]
    def guard(s): return dict(ahead=s.gap, aside=s.wide / 2 + 2 if s.side_ == 'down' else 0, h=0, yaw=WALL[s.side_] + WAY[s.side_], fall=0, roll=0, over=int(s.side_ != 'up'))
    def gone(s): return s.x - s.x0 if s.side_ == 'right' else (s.y - s.y0) * (1 if s.dir == 'down' else -1)      # px he went ahead
    def put(s):                                      # the door's state onto the thing itself
        g, d, k = s.gate, s.d, 1 if s.side_ == 'right' else V; a = g['ahead'] * k + (0 if s.wall else s.left - s.gone()) - s.give * k
        if s.side_ == 'right': d.x, d.y = s.x + a, s.y + 1 + g['aside']
        else: d.x, d.y = s.x + g['aside'], s.y + a * (1 if s.dir == 'down' else -1) + (1 if s.dir == 'down' else 0)
        d.h, d.yaw, d.fall, d.roll = g['h'], g['yaw'], g['fall'], g['roll'] - s.give * 1.4; toward = g['fall'] if s.side_ == 'down' else -g['fall'] if s.side_ == 'up' else 0
        if EDGE - 6 < toward < EDGE + 6: d.fall = math.copysign(EDGE + (6 if toward >= EDGE else -6), g['fall'])
        d.over = g['over'] if s.backed or s.side_ != 'down' else int(g['over'] and toward < EDGE); d.level()
    def live(s):
        p = super().live(); p.pitch -= 0 if s.side_ == 'right' else 3 * s.jolt; return p
    def tick(s): s.give = 0 if abs(s.give) < .2 else s.give * .7; super().tick()
    def draw(s, sc): s.slab or super().draw(sc)
    def door(s, *ways):
        """(frames, how, {what of its state changes}) ..: 'stay' in it: from here on it lies where it is; 'home': eased back to between them; 'smear': its edge tears the air"""
        for n, how, to in ways:
            if 'smear' in to: s.d.smear = to['smear']
            if 'stay' in to: s.wall = False; s.left = s.gone()
            if 'home' in to:
                k = 1 if s.side_ == 'right' else V; s.gate['ahead'] += (s.left - s.gone()) / k; s.wall = True; to = s.guard()
            a = dict(s.gate); o = to.get('over', a['over'])
            for i in range(n): s.gate = lerp3(a, {**to, 'over': o}, EASE[how]((i + 1) / n)); s.gate['over'] = o; yield
    def to(s, *steps):                               # (pose, frames, px he goes, how[, lift]) ..
        k = 1 if s.side_ == 'right' else V
        for n, m, go, how, *l in steps: yield from s.play(Key(s.rest if n is None else s.stance(n), m, go * k, how, l[0] if l else 0))
    def home(s, n, go=0): yield from s.to((None, n, go, 'both')); s.p = s.rest; s.calm = True
def both(his, doors): return lambda me: _both(me, his(me), me.door(*doors(me)))
def _both(me, a, b):
    end = object(); x = y = 0
    while x is not end or y is not end:
        x = next(a, end) if x is not end else end; y = next(b, end) if y is not end else end
        if x is not end or y is not end: yield
def across(me): return 90 + WAY[me.side_]
def falls_(me): return dict(yaw=across(me), aside=0, fall=89, h=1, roll=0, stay=1, smear=4, over=int(me.side_ != 'up'))
def laid(me): return dict(smear=0, over=int(me.side_ == 'down'))
def light(me): yield from me.to(('draw', 6, 0, 'out'), ('arm', 2, 7, 'line'), ('arm', 4, 0, 'out')); yield from me.home(7, -7)
def light_door(me):
    y = me.gate['yaw']; g = me.gap; right = me.side_ == 'right'; o = dict(over=0) if right else {}; return (6, 'both', dict(yaw=y - 44, ahead=g - 3, **o)), (6, 'line', {}), (5, 'into', dict(yaw=y, ahead=g, **o)), (2, 'line', dict(over=int(me.side_ != 'up')))
def heavy(me): yield from me.to(('lift', 8, 0, 'out'), ('push', 5, 2, 'line'), ('push', 8, 0, 'out'), ('haul', 9, -2, 'both')); yield from me.home(5)
def heavy_door(me): return (8, 'line', {}), (6, 'into', falls_(me)), (7, 'line', laid(me)), (9, 'both', dict(home=1))
def held_in(me): yield from me.to(('back', 8, -3, 'out'))
def held(me): me.p = me.stance('back'); me.calm = False; yield; yield
def leap(me): me.p = me.stance('back'); yield from me.to(('jump', 4, 12, 'into', 9), ('on', 4, 10, 'line', 7), ('on2', 3, 2, 'out', 4), ('on2', 12, 0, 'out', 4))
def leap_door(me): return (9, 'into', falls_(me)), (14, 'line', laid(me))
def leap_end(me): me.p = me.stance('on2'); me.lift = 4; yield from me.to(('crouch', 9, -21, 'both'), ('haul', 9, 0, 'both')); yield from me.home(5)
def leap_end_door(me): return (9, 'line', {}), (10, 'both', dict(home=1))
def knocked(deep):
    def g(me):
        me.calm = True; me.give = (4 + 2 * deep) / .7; me.jolt = 1.5 * deep / .72; me.jway = 1
        if me.side_ == 'right': me.x -= 2 if deep == 1 else 3
        else: me.y -= (1 if me.dir == 'down' else -1) * (1 if deep == 1 else 2)
        yield from me.stand(8 + 3 * deep)
    return g
def topple(me): yield from me.to(('hit', 3, -3, 'line'), ('under', 4, 0, 'into'), ('under', 24, 0, 'out'))
def topple_door(me):
    l = me.d.dim[0]; low = dict(yaw=across(me), aside=0, fall=-88, h=5, roll=0, over=1, ahead=l - 15); return (7, 'into', low), (6, 'line', {}), (4, 'both', dict(h=8)), (4, 'both', dict(h=5)), (10, 'line', {})
def topple_end(me): me.p = me.stance('under'); yield from me.to(('heave', 9, 0, 'both')); yield from me.home(8)
def topple_end_door(me): return (12, 'both', dict(home=1)),
def push_in(me): yield from me.play(Key(pushing(me, start(me)), 5, 3, 'both'))
def push_end(me): me.p = pushing(me, start(me)); me.give = -5 / .7; yield from me.to(('shove', 3, 0, 'out')); yield from me.home(9)
def start(me): return H.limp_pose(me, 1 - 1 / H.STEP)
def pushing(me, p):
    p = copy.copy(p)
    if me.side_ == 'right': p.lean, p.sink, p.near, p.far = .4, 1.5, (8, -9), (8, -11)
    else: p.pitch += 16; p.sink += .8; r = me.stance('shove'); p.near, p.far = r.near, r.far
    return p
def guarding(me, p):
    p = copy.copy(p); r = me.stance('rest'); p.near, p.far = r.near, r.far; p.lean = p.lean + (.03 if me.side_ == 'right' else 0); p.pitch *= .5; return p
def bearing(l):
    def g(me, p):
        p = copy.copy(p); r = me.stance(f'carry{l}'); p.near, p.far = r.near, r.far; p.pitch += r.pitch
        if me.side_ == 'right': p.lean = max(p.lean, r.lean) if p.lean < .3 else p.lean - .06 * l
        return p
    return g
def take(l): return lambda me: me.home(8)
def take_door(l):
    def g(me): G = me.guard(); return (4, 'into', {**{k: lerp(me.gate[k], G[k], .45) for k in ('ahead', 'aside', 'yaw', 'fall', 'roll')}, 'h': max(me.gate['h'], 4) + 8}), (4, 'out', G)
    return g
def lurch(me): me.named = ['back', 'one', 'two', 'one', 'lies', 'lies', 'up', 'up2']; yield from H.himself.lurch(me, 40, lambda: None)
SCRIPT = dict(light=both(light, light_door), heavy=both(heavy, heavy_door), held_in=held_in, held=held, leap=both(leap, leap_door), leap_end=both(leap_end, leap_end_door), blow=knocked(1), blow2=knocked(2), topple=both(topple, topple_door), topple_end=both(topple_end, topple_end_door), push_in=push_in, push_end=push_end,
    **{f'take{l}': both(take(l), take_door(l)) for l in (1, 2, 3)})
ENDS = ('light', 'heavy', 'leap_end', 'blow', 'blow2', 'topple_end', 'push_end', 'take1', 'take2', 'take3')
HIT = dict(light=(8, 'fist'), heavy=(14, 'ground'), leap=(9, 'ground'), push_end=(1, 'shove'), topple=(7, 'down'))
NAMES = (*BASE, *SCRIPT)
def before(me, name):                                # what the move ahead of it left
    l = me.d.dim[0]; low = {**me.guard(), 'yaw': across(me), 'aside': 0, 'fall': 89, 'h': 1}; k = 1 if me.side_ == 'right' else V
    if name == 'leap_end': me.gate = low; me.wall = False; me.left = me.gone() - 24 * k; me.lift = 4
    if name == 'topple_end': me.gate = {**low, 'fall': -88, 'h': 5, 'over': 1, 'ahead': l - 15}; me.wall = False; me.left = me.gone()
def moves(name, f, level, slab=0, part=H.part, num=numbers, marks=H.marks):
    class Me(Doorman): pass
    Me.slab = slab; Me.carries = int(name[-1]) if name[:-1] in ('idle', 'walk', 'run', 'take') else 0; how = dict(part=part, num=num, marks=marks); kind = name.rstrip('123')
    if name in ('walk', 'push') or kind == 'walk' or kind == 'run':
        fit = guarding if name == 'walk' else pushing if name == 'push' else bearing(Me.carries); n = Me.cycle = H.LEAP if kind == 'run' else H.STEP
        def hold(me):
            me.p = fit(me, me.p); w = math.sin(me.c.t / n * math.tau)
            if Me.carries: me.gate = hung(Me.carries, f, w, me.p.sink)
            else: me.gate = {**me.guard(), 'h': abs(w)}
        return (H.falls if kind == 'run' else H.limp)(f, level, Me, hold, **how)
    if kind == 'idle' or name == 'tired':
        def g(me):
            for i in range(H.SWAY + 1):
                if name == 'tired':
                    k = .5 - .5 * math.cos(i / 12 * math.tau); me.still = 12; me.calm = False; me.p = copy.copy(me.rest); me.p.sink = 3 - k; me.p.head = (me.p.head[0] + (1 if f == 'right' else 0), 2 - .8 * k)
                    if f == 'right': me.p.lean = .3 - .06 * k; me.p.tilt = 14
                    else: me.p.pitch = 20 - 5 * k
                yield
        fr = film(Me, g, level, f, **how)
        if name == 'tired': fr = fr[:12]; [setattr(k, 'ticks', 6) for k in fr]; return fr
        out = [fr[int(i * 4.5)] for i in range(16)]; [setattr(k, 'ticks', 9) for k in out]; return out
    count = [0]
    def make(c, x, y, l, f):
        me = Me(c, x, y, l, f); me.t0 = 1 - count[0] if name in ENDS else 0
        if name[:4] == 'take': me.rest = me.stance('rest')
        before(me, name); me.put(); return me
    if name in ENDS: count[0] = film(make, SCRIPT[name], level, f, count=True)
    fr = film(make, SCRIPT[name], level, f, **how)
    if name in HIT: fr[HIT[name][0]].hit = HIT[name][1]
    return fr
