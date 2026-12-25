# shovel_moves.py: him with the shovel (shovelload.py, loadhill.py: The Load), for game.py: a sheet by the body's level; the shovel is no px here, spade_moves.py lays it by its own level on the same
# frames; the sword in his back is the pen's (num: blade.py, out 0). side: the picked poses. down and up are drawn here: faced() turns the pose, both hands go onto the shaft. he carries it before him,
# level, so that the heap is seen; when he runs it scrapes behind him: run_in, run_out. the heap is no matter of these sheets: how much lies on it the game knows, where it lies is in spade's num.
# dash, land: the lurch, he keeps hold of it and gets up with it. grip: his hands, laid over the shovel where it is before him.
# SCRIPT: two lines of time a move, his poses and the shovel's ways, both from the first frame. th: 0 level, 90 down, -90 up, past it over his head to behind; psi: the way it points about him, 0 ahead,
# 90 his right, 180 behind
from game import *
import him_moves as H, shovelload as S
from him_moves import Key, P, numbers
from shovel import LV, REST, AT, FLAT
V = .62                                              # px on the screen of a px on the ground toward us
LEAN = dict(right=0, down=-40, up=-22); TRAIL = -34; LOW = 13                    # from the front and behind it points this far to his left, so that it is seen past him; dragged; how steep it lies dragged
BASE = ('idle', 'walk', 'run', 'run_in', 'run_out', 'tired', 'hurt')
TURN = P(sink=1.6, lean=-.2, near=(5, -7), feet=((-3, 0), (3, 0))); UPON = P(sink=0, lean=-.16, head=(0, -1), near=(1, -18), far=(4, -16), feet=((-4, 0), (4, 0))); DRAG = P(sink=1, lean=.5, near=(-5, -5)); HUNG = P(sink=3, lean=.34, head=(1, 2), tilt=16, near=(5, -6), far=(9, -5), feet=((-4, 0), (4, 0)))
POSE = dict(rest=S.CARRY, up=S.RAISE, stab=S.STAB, heave=S.HEAVE, over=S.OVER, flung=S.FLUNG, turn=TURN, upon=UPON, drag=DRAG, hung=HUNG)
def ways(L, f):                                      # th or (th, psi) in each stance: from the front and behind no way may end pointing into our eye (th -32, 148 from the front, 32, -148 from
    side = {}                                        # behind), and what goes up goes up beside his face
    if f == 'down': side = dict(up=(-34, -34), stab=(36, 14), dig=(32, 14), heave=(-46, -38), held=(-42, -36), hail=(-56, -40), wrench=(-40, -38))
    if f == 'up': side = dict(up=-20, stab=(16, -34), dig=(14, -34), heave=-36, held=-32, back=-116, back2=-120, in_=(11, -14), down=8, sunk=10, wrench=-40)
    W = {**dict(rest=S.AHEAD[L], up=-26, stab=34, dig=30, heave=-34, held=-30, hail=-48, back=-150, back2=-156, down=14, sunk=18, over=-95, in_=22, wrench=-40, hung=17), **side}; return {k: q if isinstance(q, tuple) else (q, 0) for k, q in W.items()}
def proj(f, th, psi):                                # a px along the shaft on the screen
    t, p = math.radians(th), math.radians(psi); a, b, d = math.cos(t) * math.cos(p), math.cos(t) * math.sin(p), math.sin(t)
    return (a, V * b + d) if f == 'right' else (-b, V * a + d) if f == 'down' else (b, -V * a + d)
class Digger(H.Him):
    """slab 0: he is drawn, 1 2 3: only the shovel of that level. th, psi, at, dug (0..1 of the blade in the ground), cut (side: below this px it is in the ground), two: both hands on it"""
    slab = 0; turning = falls = False
    def __init__(s, c, x, y, level, f):
        super().__init__(c, x, y, level, f); L = s.slab or 2; s.W = ways(L, f); s.rest = s.p = s.stance('rest'); (s.th, s.psi), s.at = s.W['rest'], S.HOLD[L]; s.dug = 0; s.cut = None; s.two = True; s.slant = LEAN[f]; s.air = 0; s.T = []; s.shown = True
    def stance(s, n): return s.posed(POSE[n])
    def posed(s, p):
        if s.side_ == 'right': return p
        d = 1 if s.dir == 'down' else -1; q = H.faced(p, d); a, b = p.near or (0, -3); q.near = (-d * ((5 if d > 0 else 3) if p.far else 6), b + d * a * V + (1.5 if d > 0 and p.far else 0)); q.far = None; return q
    def way(s, n, **k): return dict(th=s.W[n][0], psi=s.W[n][1], **k)
    def bearing(s): k = max(0, min(1, s.psi / 180)); return s.psi + (s.slant + (TRAIL - s.slant) * k if s.slant else 0)
    def shaft(s): return proj(s.side_, s.th, s.bearing())
    def live(s):
        p = super().live()
        if s.side_ != 'right' and s.two and p.near: x, y = s.shaft(); p.far = (p.near[0] + x * 6, p.near[1] + y * 6)
        return p
    def before(s):                                   # is it before him in the view
        f = s.side_; p = s.bearing() % 360; a = math.cos(math.radians(s.th)) * math.cos(math.radians(p)); return not 168 < p < 192 if f == 'right' and not s.turning else math.sin(math.radians(p)) >= -.05 if f == 'right' else a > -.05 if f == 'down' else a < .05
    def draw(s, sc):
        s.flash = 0
        if s.slab: s.spade(sc); return
        if s.falls: H.wake(s, sc)
        super().draw(sc)
        if s.before():
            p = s.live(); g = {}
            for h in (p.near, p.far if s.side_ != 'right' and s.two else None):
                if h: at = zombie_arm(s, h, h is p.far, p); g.update({at: 'e', (at[0] + 1, at[1]): 'p', (at[0], at[1] + 1): 'p', (at[0] + 1, at[1] + 1): 'p'})
            sc.who = 'grip'; sc.put(Cell(ink({(x * s.f, y): v for (x, y), v in g.items()}), True), s.x, s.y, lift=s.lift, shadow=False, z=1.6); sc.who = s
    def ways_(s, *steps):
        """(frames, how, {what of its state changes}) ..: dug, cut, air (frames its edge tears the air from here on), two, slant are set at once but for dug"""
        for n, how, to in steps:
            for k in ('cut', 'air', 'two', 'slant'):
                if k in to: setattr(s, k, to[k])
            a = {k: getattr(s, k) for k in ('th', 'psi', 'at', 'dug')}; to = {k: to.get(k, a[k]) for k in a}
            for i in range(n):
                q = EASE[how]((i + 1) / n) if not isinstance(how, float) else EASE['into']((i + 1) / n) * how + (i + 1) / n * (1 - how)
                for k in a: setattr(s, k, lerp(a[k], to[k], q))
                yield
    def to(s, *steps):                               # (pose, frames, px he goes, how) ..
        k = 1 if s.side_ == 'right' else V
        for n, m, go, how in steps: yield from s.play(Key(s.rest if n is None else s.stance(n), m, go * k, how))
    def home(s, n): yield from s.to((None, n, 0, 'both')); s.p = s.rest; s.calm = True
import zombie
def zombie_arm(me, h, far, p): return zombie.arm(me.side_, h, int(far), p)[1]
def part(r, me): return 'grip' if r.who == 'grip' else H.part(r, me)
def both(his, ways): return lambda me: _both(his(me), me.ways_(*ways(me)))
def _both(a, b):
    end = object(); x = y = 0
    while x is not end or y is not end:
        x = next(a, end) if x is not end else end; y = next(b, end) if y is not end else end
        if x is not end or y is not end: yield
def ready(me): L = me.slab or 2; return me.way('rest', at=S.HOLD[L], dug=0, cut=None)
def light(me): yield from me.to(('up', 5, -2, 'out'), ('stab', 4, 7, 'into'), ('stab', 1, 0, 'line'), ('heave', 4, 4, 'out'), ('heave', 3, 0, 'out')); yield from me.home(6)
def light_way(me): return (5, 'out', me.way('up')), (4, 'into', me.way('stab', dug=.8, cut=2)), (1, 'line', {}), (4, 'line', me.way('heave', dug=0, air=5)), (3, 'out', me.way('held', cut=None)), (6, 'both', ready(me))
def hail(me): yield from me.to(('stab', 4, 4, 'into'), ('heave', 3, 2, 'out'), ('heave', 1, 0, 'out'))
def hail_way(me): return (4, 'into', me.way('dig', dug=.7, cut=2)), (3, 'line', me.way('hail', dug=0)), (1, 'line', dict(cut=None))
def heavy(me): yield from me.to(('over', 8, -3, 'both'), ('over', 3, 0, 'line'), ('flung', 5, 10, 'into'), ('flung', 7, 0, 'out')); yield from me.home(9)
def heavy_way(me): return (8, 'both', me.way('back')), (3, 'line', me.way('back2')), (5, .6, me.way('down', air=6)), (7, 'out', me.way('sunk')), (9, 'both', ready(me))
def spin_in(me): yield from me.to(('turn', 6, 0, 'both'))
def spin_in_way(me): return (6, 'both', dict(th=LOW, psi=180 - (TRAIL if me.slant else 0), at=AT[me.slab or 2])),
def drive(me): yield from me.to(('upon', 6, 0, 'out'), ('flung', 5, 6, 'into'), ('flung', 11, 0, 'line'), ('over', 5, -6, 'out')); yield from me.home(9)
def drive_way(me): return (6, 'out', me.way('over', air=9)), (3, .9, dict(th=lerp(me.W['over'][0], me.W['in_'][0], .4), psi=.4 * me.W['in_'][1])), (2, 'line', me.way('in_', dug=.4, cut=3)), (11, 'line', {}), (5, 'out', me.way('wrench', dug=0)), (9, 'both', ready(me))
def hurt(me):
    me.struck(-1 if me.dir != 'down' else 1); yield from me.stand(12)
def hurt_way(me): return (2, 'out', dict(th=me.W['rest'][0] + 9)), (10, 'both', ready(me))
def lurch(me): me.named = ['back', 'one', 'two', 'one', 'lies', 'lies', 'up', 'up2']; yield from H.himself.lurch(me, 40, lambda: None)
def lurch_way(me): return (5, 'both', dict(th=LOW, psi=180, at=AT[me.slab or 2], two=False)), (10, 'line', {}), (6, 'both', dict(th=3)), (10, 'line', {}), (16, 'both', {**ready(me), 'two': True})
SCRIPT = dict(light=both(light, light_way), hail_in=both(hail, hail_way), hail=both(hail, hail_way), hail_end=both(lambda me: me.home(6), lambda me: ((6, 'both', ready(me)),)), heavy=both(heavy, heavy_way), spin_in=both(spin_in, spin_in_way), drive=both(drive, drive_way), hurt=both(hurt, hurt_way))
ENDS = ('dash', 'land', 'light', 'hail_end', 'heavy', 'drive', 'hurt', 'run_out'); NAMES = (*(n for n in BASE if n not in SCRIPT), *SCRIPT, 'spin', 'dash', 'land'); ONLY = dict(spin=('right',))
HIT = dict(light=((8, 'dig'), (11, 'up')), hail_in=((5, 'toss'),), hail=((5, 'toss'),), heavy=((14, 'fling'),), drive=((10, 'down'),))
def before(me, name):                                # what the move ahead of it left
    if name in ('hail', 'hail_end'): me.p = me.stance('heave'); me.th, me.psi = me.W['hail']; me.calm = False
    if name == 'drive': me.p = me.stance('turn'); me.th = -180 - LOW; me.psi = -me.slant; me.at = AT[me.slab or 2]; me.calm = False
def held(me, p, lean=None, bob=0):                   # his walk with it: hands and shovel stay, a px down in every drop
    q = copy.copy(p); r = me.stance('rest'); q.near = (r.near[0], r.near[1] + bob); q.far = r.far and (r.far[0], r.far[1] + bob)
    if lean is not None: q.lean = lean if me.side_ == 'right' else q.lean
    q.pitch *= .4; return q
def round_(me):                                      # 36 places about him, 10 degrees each, clockwise from his right; he looks after it
    me.slant = 0; me.turning = True; me.th = LOW; me.at = AT[me.slab or 2]; me.calm = False
    for i in range(37):
        W = i * 10 % 360; me._dir = 'right' if W < 50 or W > 310 else 'down' if W <= 130 else 'left' if W < 230 else 'up'; me.psi = {'right': W, 'left': 180 - W, 'down': W - 90, 'up': W + 90}[me._dir]; a = math.radians(W)
        me.p = me.stance('turn'); me.two = me.side_ != 'right'
        if me.two: me.p.near = (3 * math.cos(a), -6 + 2 * math.sin(a)); me.p.far = (4 * math.cos(a), -6)
        yield
def moves(name, f, level, slab=0, part=part, num=numbers, marks=H.marks):
    class Me(Digger): pass
    Me.slab = slab; how = dict(part=part, num=num, marks=marks)
    if name == 'walk':
        def hold(me): w = me.c.t / H.STEP % 1; me.p = held(me, me.p, .02 + .3 * (me.p.lean - .1), round(1.1 * math.sin(math.pi * min(1, (w - .38) / .62 * 1.5))) if w > .38 else 0)
        return H.limp(f, level, Me, hold, **how)
    if name in ('run', 'run_in'):
        def hold(me):
            k = 1 if name == 'run' else EASE['both'](min(1, max(0, (me.c.t - H.LEAP + 1) / H.LEAP))); a = math.sin(me.c.t / H.LEAP * math.tau); r = me.stance('rest'); d = me.stance('drag'); q = copy.copy(me.p); near = tuple(lerp(u, v, k) for u, v in zip(r.near, d.near)); q.near = (near[0] + (a if me.side_ == 'right' else 0) * k, near[1]); two = k < .5
            if me.side_ == 'right': q.far = r.far if two else q.far
            elif not two: q.far = None
            me.two = two; me.p = q; me.th, me.psi, me.at = lerp(me.W['rest'][0], LOW, k), 180 * k, lerp(S.HOLD[me.slab or 2], AT[me.slab or 2], k)
        return H.falls(f, level, Me, hold, **how)
    if name in ('idle', 'tired'):
        def g(me):
            if name == 'tired': me.th, me.psi = me.W['hung']; me.still = 12; me.calm = False
            for i in range(H.SWAY + 1):
                if name == 'tired': k = .5 - .5 * math.cos(i / 12 * math.tau); me.p = copy.copy(me.stance('hung')); me.p.sink = 3 - k; me.p.head = (me.p.head[0], me.p.head[1] - .8 * k)
                yield
        fr = film(Me, g, level, f, **how)
        if name == 'tired': fr = fr[:12]; [setattr(k, 'ticks', 6) for k in fr]; return fr
        out = [fr[int(i * 4.5)] for i in range(16)]; [setattr(k, 'ticks', 9) for k in out]; return out
    if name == 'spin': return film(Me, round_, level, f, go=False, **how)[:36]
    if name == 'run_out':
        def halt(me): me.p = me.posed(P(sink=1, lean=.55, head=(1, 1), tilt=14, near=(-5, -5), feet=((-6, 0), (6, 0)))); me.two = False; me.calm = False; me.th, me.psi, me.at = LOW, 180, AT[me.slab or 2]; yield from me.play(Key(me.posed(P(sink=3, lean=.45, head=(1, 2), tilt=18, near=(1, -4), feet=((-2, 0), (6, 0)))), 3, 5), Key(me.posed(P(sink=2, lean=-.12, head=(-1, 0), tilt=-4, near=(5, -8), far=(9, -9), feet=((-2, 0), (3, 0)))), 5, 1, 'both')); yield from me.home(6)
        script = lambda me: _both(halt(me), me.ways_((2, 'into', dict(psi=165)), (6, 'both', {**ready(me)}), (1, 'line', dict(two=True))))
    elif name in ('dash', 'land'): Me.falls = True; script = lambda me: _both(lurch(me), me.ways_(*lurch_way(me)))
    else: script = SCRIPT[name]
    count = [0]
    def make(c, x, y, l, f): me = Me(c, x, y, l, f); me.t0 = 1 - count[0] if name in ENDS else 0; before(me, name); return me
    if name in ENDS: count[0] = film(make, script, level, f, count=True)
    fr = film(make, script, level, f, **how)
    for i, w in HIT.get(name, ()): fr[i].hit = w
    if name in ('dash', 'land'): fr[H.DROP - 1].hit = 'lands'; return fr[:H.DROP] if name == 'dash' else fr[H.DROP:]
    return fr
