# plough_moves.py: him before the plough (plough.py a Turned Under, ploughwheat.py), for game.py: a sheet by the body's level, one for all three ploughs. plough, rope and wheat are no px here: furrow.py is the rule
# idle, walk, run, halt; light; light held: pull1, pull (rounds of 15 frames, 1.5 px a frame, level 3 of the plough .8), pull2; stamp: heavy; heavy held: haul2 (two stages, 12 frames each) or haul3, its last frame
# stands while he holds on, then burst; about: he turns to his other side and heaves it round himself, he ends facing there; dash, land: the lurch; hurt, tired
# num: the sword at rest (blade.py), then rope <x> <y> <strap> <ax> <ay> <bx> <by>: where the rope leaves his shoulder; strap 1: it lies over him from a to b, his fist, bowed up between them (furrow.py strap)
from game import *
import him_moves as H, plough as K, himself, zombie
from him_moves import P, Key, numbers
REST = K.REST; TAUT, THROW = K.TAUT, K.THROW; SHORT = .62; SPEED = {1: 1.5, 2: 1.5, 3: .8}; HAND = (5, -7); STAGE = 12
NAMES = ('idle', 'walk', 'run', 'halt', 'light', 'pull1', 'pull', 'pull2', 'stamp', 'haul2', 'haul3', 'burst', 'about', 'dash', 'land', 'hurt', 'tired')
HIT = dict(light=(10, 'pulls'), stamp=(7, 'stamps'), burst=(2, 'bursts'))
DOWN = P(sink=4, lean=.9, head=(3, 3), tilt=28, near=(9, 0), far=(10, 0), feet=((-6, 0), (3, 0))); BACK = P(sink=3.4, lean=-.5, head=(-2, 0), tilt=-14, near=(8, -9), far=(9, -7), feet=((-3, 0), (6, 0)))
F = H.F
SEEN = {                                             # the same poses from the front and from behind: both fists on the rope over the shoulder of his iron hand, or both in the earth before him
    'taut': dict(down=F(-12, (-5, -9), None, (0, -1), 2.4, ((-4, 1), (4, -1))), up=F(-12, (6, -8), (-6, -6), (0, 1), 2.4, ((-4, -1), (4, 1)))),
    'throw': dict(down=F(36, (-5, -5), None, (0, 2), 3, ((-3, -4), (4, 2)), (0, 0, -8)), up=F(34, (6, -7), (-6, -6), (0, 1), 3, ((-4, 4), (3, -1)), (0, 0, -8))),
    'back': dict(down=F(-20, (-5, -10), None, (0, -2), 3.4, ((-5, 2), (5, 2))), up=F(-20, (7, -7), (-6, -7), (0, 2), 3.4, ((-5, -1), (5, -1)))),
    'fists': dict(down=F(33, (-6, 1), (5, 1), (0, 2), 4, ((-3, -3), (3, -2)), (0, 0, -8)), up=F(36, (8, -8), (-8, -8), (0, 1), 4, ((-4, 3), (4, 1)), (0, 0, -8))),
    'lean': dict(down=F(27, (-5, -6), None, (0, 1), 2, None), up=F(24, (6, -7), (-6, -6), (0, 1), 2, None)),
    'knee': dict(down=F(4, (-6, -8), None, (0, 0), 0, ((-3, 0), (4, -5))), up=F(6, (6, -7), None, (0, 0), 0, ((-4, -5), (3, 0)))),
    'heel': dict(down=F(-6, (-6, -8), None, (0, 0), 3, ((-3, 1), (4, -4))), up=F(-4, (7, -7), (-7, -4), (0, 0), 3, ((-5, 4), (3, 0))))}
for _q in SEEN.values():
    for _f, _p in _q.items(): _p.seen = _f
def as_(me, pose, name): return pose if me.side_ == 'right' else SEEN[name][me.side_]
class Ox(H.Him):
    fall = False
    def __init__(s, c, x, y, level, f): super().__init__(c, x, y, level, f); s.rest = s.p = REST
    def draw(s, sc): s.fall and not s.steel and H.wake(s, sc); super().draw(sc)
def rope(me, off=(0, 0)):                            # from the front and behind it runs over the shoulder of his iron hand
    p = me.live(); f = me.side_; s = round(p.sink)
    if f == 'right':
        q = (-3, -9 + s); a = (-3 + round(4 * p.lean), -10 + s)
        if abs(p.fall) > 1: w = math.radians(p.fall); q = a = (q[0] * math.cos(w) - (q[1] + 3) * math.sin(w), -3 + q[0] * math.sin(w) + (q[1] + 3) * math.cos(w))
    else: d = 1 if f == 'down' else -1; q = a = (-3.5 * d, -9.5 + s + zombie.tipped(5, f, p.pitch))
    h = me.hand(0) if p.near else a; b = (h[0] - 1, h[1] - 1) if f == 'right' else h; on = int(p.near is not None and not me.fall); return f'rope {q[0] + off[0]:.2f} {q[1] + off[1]:.2f} {on} ' + ' '.join(f'{v:.2f}' for v in (a[0] + off[0], a[1] + off[1], b[0] + off[0], b[1] + off[1]))
def num(me, R, off): return [*numbers(me, R, off), rope(me, off)]
def go_(me): return 1 if me.side_ == 'right' else SHORT
def K_(me, pose, n, go=0, how='out', **k): return Key(pose, n, go * go_(me), how, **k)
def calm(me): me.p = me.rest; me.calm = True; me.tremble = 0
# the picked moves (plough.py yank, pull, swing; ploughwheat.py stamp, burst_): his part of them; the plough's, the furrow's and the wheat's is in furrow.py
def light(me, go=16, side=0): A, B = as_(me, TAUT, 'taut'), as_(me, THROW, 'throw'); yield from me.play(K_(me, A, 8, -2)); yield from me.play(K_(me, B.mix(A, .3), 2, 3, 'into')); yield from me.play(K_(me, B, 4, go - 1, side=side)); yield from me.play(Key(B, 5)); yield from me.settle(8)
def pull1(me): yield from me.play(K_(me, as_(me, TAUT, 'taut'), 5, -1))
def tread(me, i):
    w = i / 15 % 1; s_ = math.sin(w * math.tau); c = math.cos(w * math.tau); me.calm = False
    me.p = P(sink=2 + .8 * abs(s_), lean=.62 + .1 * s_, head=(1, 1), tilt=16 + 4 * s_, near=(6, -6), far=(4, -5), feet=((5 * c, -1.4 * max(0, -s_)), (-5 * c, -1.4 * max(0, s_))), sword=(0, 0, 3 * s_))
    if me.side_ != 'right': d = 1 if me.dir == 'down' else -1; q = copy.copy(SEEN['lean'][me.dir]); q.pitch += 5 * s_; q.sink = me.p.sink; q.head = (round(.7 * s_), 1 + .5 * abs(s_)); q.feet = ((-3, 2.4 * c * d - 1.4 * max(0, -s_ * d)), (3, -2.4 * c * d - 1.4 * max(0, s_ * d))); q.sword = me.p.sword; me.p = q
def pull(me, far, dy=0, speed=1.5):                  # far px on; the game: as long as he holds
    n = round(abs(far) / speed); mx, my = me.x, me.y
    for i in range(n): k = (i + 1) / n; tread(me, i); me.x = mx + far * k; me.y = my + dy * k; yield
def pull2(me): yield from me.settle(7)
def about(me, dir=None, n=11, dx=0, dy=0):
    dir = dir or dict(right='left', left='right', down='up', up='down')[me.dir]; x0, y0, d0 = me.x, me.y, me.dir; me.calm = False; me.lock = False
    for i in range(n):
        t = (i + 1) / n; k = t * t * (3 - 2 * t); me.x, me.y = x0 + dx * k, y0 + dy * k; me.dir = dir if t > .5 else d0; w = math.sin(k * math.pi)
        me.p = P(sink=1 + 2 * w, lean=-.25 * w + .14, tilt=8, near=(6, -6 - 2 * w), feet=((-4, 0), (4, 0))); yield
    me.lock = True; calm(me)
def stamp(me):
    a, b, c = ([Key(as_(me, P(sink=0, lean=.34, tilt=12, near=(5, -8), far=(5, -7), feet=((2, -6), (1, 0))), 'knee'), 6), K_(me, as_(me, P(sink=3, lean=-.2, tilt=-4, near=(6, -9), far=(6, -8), feet=((-9, 0), (3, 0))), 'heel'), 2, -2, 'line')], [Key(as_(me, P(sink=3, lean=-.1, near=(6, -8), far=(6, -7), feet=((-9, 0), (3, 0))), 'heel'), 8)], 9); yield from me.play(*a); yield from me.play(*b); yield from me.settle(c)
def haul(me, stages):
    me.calm = False; A, B = as_(me, TAUT, 'taut'), as_(me, BACK, 'back')
    for st in range(stages):
        for i in range(STAGE): me.p = A.mix(B, (st + (i + 1) / STAGE) / stages); me.tremble = st * .8; yield
def burst(me):
    me.tremble = 0; yield from me.play(K_(me, as_(me, P(sink=4, lean=1.0, head=(3, 3), tilt=30, near=(9, 0), far=(10, 0), feet=((-6, 0), (3, 0))), 'fists'), 3, 4, 'into')); yield from me.play(Key(as_(me, DOWN, 'fists'), 14)); yield from me.settle(12)
def lurch(me): me.fall = True; me.named = ['back', 'one', 'two', 'one', 'lies', 'lies', 'up', 'up2']; yield from himself.lurch(me, 40, lambda: None)
def hurt(me): me.struck(-1 if me.dir != 'down' else 1); yield from me.stand(12)
def halt(me): me.p = P(sink=1, lean=.55, head=(1, 1), tilt=14, near=HAND, far=(-4, -6), feet=((-6, 0), (6, 0))); me.calm = False; yield from me.play(K_(me, P(sink=3, lean=.5, head=(1, 2), tilt=18, near=(6, -6), far=(3, -4), feet=((-2, 0), (6, 0))), 3, 5), K_(me, P(sink=2, lean=-.08, head=(-1, 0), tilt=-4, near=(6, -7), feet=((-2, 0), (3, 0))), 5, 1, 'both')); yield from me.settle(5)
def round_(me): yield from pull(me, 45)
SCRIPT = dict(light=light, pull1=pull1, pull2=pull2, stamp=stamp, haul2=lambda me: haul(me, 2), haul3=lambda me: haul(me, 3), burst=burst, about=about, dash=lurch, land=lurch, hurt=hurt, halt=halt)
def last(pose, name):                                # as the move before leaves him
    def put(me): me.p = as_(me, pose, name); me.calm = False
    return put
FIRST = dict(pull2=last(P(sink=2, lean=.62, head=(1, 1), tilt=16, near=(6, -6), far=(4, -5), feet=((5, 0), (-5, 0))), 'lean'), burst=last(BACK, 'back'), haul2=last(TAUT, 'taut'), haul3=last(TAUT, 'taut'))
RESTS = ('light', 'pull2', 'stamp', 'burst', 'about', 'dash', 'land', 'hurt', 'halt')      # end on the first frame of idle, the thorn's sway too
def make_(name):
    def make(c, x, y, l, f, t0=0): me = Ox(c, x, y, l, f); me.t0 = t0; g = FIRST.get(name); g and g(me); return me
    return make
def moves(name, f, level):
    make = make_(name); how = dict(part=H.part, marks=H.marks, num=num); d = dict(right=(1, 0), down=(0, 1), up=(0, -1))[f]
    if name in ('walk', 'run'):
        def hold(me):
            q = copy.copy(me.p); me.p = q
            if me.side_ == 'right': q.near = HAND; q.lean = max(q.lean, .3 if name == 'walk' else .6)
            else: s = 1 if me.dir == 'down' else -1; q.near = (-7.5 * s, -7 + 1.5 * s); q.pitch += 8 if name == 'walk' else 3
        return (H.falls if name == 'run' else H.limp)(f, level, make, hold, **how)
    if name == 'pull':
        def g(me):
            x, y = me.x, me.y; me.still = 15
            for i in range(46): tread(me, i); q = 1.5 * (i + 1) * go_(me); me.x, me.y = x + d[0] * q, y + d[1] * q; yield
        return film(make, g, level, f, **how, warm=15)[:15]
    if name == 'idle':
        fr = film(make, lambda me: me.stand(73), level, f, **how); out = [fr[int(i * 4.5)] for i in range(16)]; [setattr(k, 'ticks', 9) for k in out]; return out
    if name == 'tired':
        def g(me):
            me.still = 12; me.calm = False
            for i in range(13): k = .5 - .5 * math.cos(i / 12 * math.tau); me.p = P(sink=3 - k, lean=.34 - .1 * k, head=(1, 2 - .8 * k), tilt=16 - 3 * k, near=(6, -5 - k), far=(6, -1), feet=((-3, 0), (3, 0)), sword=(0, 0, -4 + 3 * k)); yield
        fr = film(make, g, level, f, **how)[:12]; [setattr(k, 'ticks', 6) for k in fr]; return fr
    script = SCRIPT[name]; mk = make
    if name in RESTS: n = film(make, script, level, f, count=True); mk = lambda c, x, y, l, f: make(c, x, y, l, f, 1 - n)
    fr = film(mk, script, level, f, **how)
    if name in ('dash', 'land'): fr[H.DROP - 1].hit = 'lands'; fr = fr[:H.DROP] if name == 'dash' else fr[H.DROP:]
    if name in HIT: i, w = HIT[name]; fr[i].hit = w
    return fr
