# sword_moves.py: him with the sword in his back that is the weapon (sword.py a, Driven Through), for game.py: every pose of the three lights, of leaning and walking on, of hauling it through
# himself and of falling on it. a sheet by the body's level; the sword is no px here but numbers (num: x y lean turn high dug notch stood sheer, blade.py says what they mean) and swordfx_moves.py.
# side: the picked poses. down and up are drawn here, VIEW. which moves a sword's level plays, and when: PLAY
from game import *
import him_moves as H, zombie, sword as S
from him_moves import F, Key, P, marks, part, numbers
NAMES = ('chest', 'chest_again', 'chest_end', 'rip', 'rip_end', 'heave', 'heave_end', 'lean_in', 'lean', 'shrug', 'haul', 'haul_up2', 'haul_up3', 'haul_low1', 'haul_low2', 'haul_low3', 'haul_end', 'back', 'held', 'topple', 'rise')
PLAY = {1: dict(light=('chest', 'chest_again'), haul=('haul', 'haul_low1', 'haul_end'), stages=(33,), haul_out=3.6), 2: dict(light=('chest', 'rip'), haul=('haul', 'haul_up2', 'haul_low2', 'haul_end'), stages=(22, 33), haul_out=5.6),
        3: dict(light=('chest', 'rip', 'heave'), haul=('haul', 'haul_up3', 'haul_low3', 'haul_end'), stages=(11, 22, 33), haul_out=7)}      # stages: how many frames of back each stage has gone; level 1 skips to every third, 2 to every second
SIDE = dict(drawn=S.DRAWN, chest=S.CHEST, low=S.LOW, rip=S.RIP, grab=S.GRAB,
    hang=P(sink=2, lean=-.1, head=(-1, 0), near=(-7, -3), far=(-4, -4), feet=((-3, 0), (5, -1)), fall=-20), over=P(sink=3, lean=.22, head=(1, 2), tilt=16, near=(6, 0), far=(8, -1), feet=((-9, 0), (4, 0)), fall=9),
    haul=P(sink=2, lean=.04, head=(-1, 0), tilt=-6, near=(-7, -8), far=(-4, -5), feet=((-6, 0), (5, 0)), fall=-5),
    back1=P(sink=2, lean=-.04, head=(-1, 0), near=(-6, -2), far=(3, -2), feet=((3, 0), (6, -1)), fall=-16), back2=P(sink=2, lean=-.04, head=(-1.5, 0), near=(-6, -2), far=(3, -2), feet=((3, 0), (6, -1)), fall=-28),
    back3=P(sink=2, lean=-.04, head=(-2, 0), near=(-6, -2), far=(3, -2), feet=((3, 0), (6, -1)), fall=-37), falls=P(sink=2, lean=0, head=(-1, 0), near=(-7, -4), far=(-5, -5), feet=((0, 0), (3, 0)), fall=8),
    falls2=P(sink=2, near=(-6, -6), far=(-4, -7), feet=((0, 0), (3, 0)), fall=30), flat=P(sink=1, near=(-7, -7), far=(5, -12), feet=((0, 0), (3, 0)), fall=84), rise=P(sink=3, lean=.2, head=(1, 2), near=(6, -1), far=(8, -3), feet=((-3, 0), (4, 0)), fall=34))
def rip_at(fall): q = copy.copy(S.RIP); q.fall = fall; return q
SIDE['up2'], SIDE['up3'] = rip_at(-14), rip_at(-22)
VIEW = dict(                                         # near is the hand with the iron: left on the screen from the front, right from behind; the other one is on the hilt's side
    down=dict(drawn=F(-13, (-8, -4), (8, -4), (0, -1), 2, ((-3, 0), (3, 1))), chest=F(6, (-10, -5), (10, -6), (0, -1), 2, ((-3, -4), (3, 3))), low=F(26, (-8, 0), (8, 0), (0, 0), 3, ((-3, -3), (3, 2))),
        rip=F(-22, (-9, -4), (9, -5), (0, -1), 2, ((-3, -1), (3, 3))), hang=F(-20, (-8, -5), (8, -5), (0, -1), 2, ((-3, 0), (3, 2))), over=F(40, (-7, 1), (8, 0), (0, 1), 3, ((-3, -5), (3, 3))),
        grab=F(16, (-7, -2), (9, -14), (0, 0), 1, ((-3, -2), (3, 2))), haul=F(-4, (-8, -4), (9, -8), (0, 0), 2, ((-3, -3), (3, 3))), up2=F(-14, (-9, -4), (9, -5), (0, -1), 2, ((-3, -1), (3, 3))), up3=F(-22, (-9, -4), (9, -6), (0, -1), 2, ((-3, -1), (3, 3))),
        back1=F(-16, (-8, -3), (8, -3), (0, -1), 2, ((-3, 2), (3, 3))), back2=F(-28, (-8, -3), (8, -3), (0, -1), 2, ((-3, 3), (3, 4))), back3=F(-37, (-8, -2), (8, -2), (0, -2), 2, ((-3, 3), (3, 5))),
        falls=F(12, (-9, -5), (9, -5), (0, 0), 2, ((-3, 0), (3, 1))), falls2=F(34, (-9, -4), (9, -5), (0, 0), 2, ((-3, 0), (3, 1))), flat=F(70, (-9, 1), (9, -1), (0, 0), 2, ((-3, -7), (3, -8))), rise=F(32, (-9, 0), (9, 0), (0, 0), 4, ((-4, 0), (4, -1)))),
    up=dict(drawn=F(-12, (8, -3), (-8, -4), (0, 1), 2, ((-3, 1), (3, 0))), chest=F(6, (10, -5), (-10, -4), (0, 1), 2, ((-3, 3), (3, -2))), low=F(24, (9, -4), (-9, -3), (0, 1), 3, ((-3, 2), (3, -2))),
        rip=F(-20, (9, -4), (-9, -4), (0, 1), 2, ((-3, 2), (3, -1))), hang=F(-18, (8, -4), (-8, -5), (0, 1), 2, ((-3, 1), (3, -1))), over=F(36, (9, -10), (-9, -11), (0, 0), 2, ((-3, 4), (3, -2))),
        grab=F(14, (8, -1), (-8, -4), (0, 0), 1, ((-3, 2), (3, -1))), haul=F(-3, (8, -4), (-9, -7), (0, 0), 2, ((-3, 3), (3, -2))), up2=F(-13, (9, -4), (-9, -4), (0, 1), 2, ((-3, 2), (3, -1))), up3=F(-20, (9, -4), (-9, -5), (0, 1), 2, ((-3, 2), (3, -1))),
        back1=F(-14, (8, -3), (-8, -3), (0, 1), 2, ((-3, -1), (3, -2))), back2=F(-25, (8, -2), (-8, -3), (0, 1), 2, ((-3, -2), (3, -3))), back3=F(-33, (8, -1), (-8, -2), (0, 2), 2, ((-3, -3), (3, -4))),
        falls=F(10, (9, -5), (-9, -5), (0, 0), 2, ((-3, 1), (3, 0))), falls2=F(32, (10, -8), (-9, -9), (0, 0), 2, ((-3, 1), (3, 0))), flat=F(64, (11, -14), (-11, -16), (0, 0), 4, ((-4, 3), (4, 2))), rise=F(34, (9, -5), (-9, -6), (0, 2), 4, ((-4, 0), (4, 1)))))
for _v, _p in VIEW.items():
    for _q in _p.values(): _q.seen = _v
class Swordsman(H.Him):
    """no sword on him; bend, notch, stood, sheer, dug: what a move does with it, eased as sword.py eases"""
    def __init__(s, *a): super().__init__(*a); s.bend = 0; s.notch = s.notchto = 0; s.stood = s.stoodto = 0; s.sheer = 0; s.dug = 0
    def live(s): p = super().live(); p.hide = (*p.hide, 'sword', 'tip'); return p
    def stance(s, n): return (SIDE if s.side_ == 'right' else VIEW[s.side_])[n]
    def to(s, *steps):                               # (pose, frames, px he goes, how) ..
        yield from s.play(*(Key(s.rest if n is None else s.stance(n), k, go, how) for n, k, go, how in steps))
    def tick(s):
        super().tick()
        for n in ('notch', 'stood'): a, b = getattr(s, n), getattr(s, n + 'to'); setattr(s, n, b if abs(b - a) < .06 else a + (b - a) * .45)
    def home(s, n): yield from s.to((None, n, 0, 'both')); s.p = s.rest; s.calm = True
def moves(name, f, level):
    def g(me):
        me.falling = name in ('topple', 'rise', 'back', 'held')
        yield from SCRIPT[name](me)
    ends = name in ('chest_end', 'rip_end', 'heave_end', 'shrug', 'haul_end', 'rise'); before = START.get(name)
    def make(c, x, y, l, f):
        me = Swordsman(c, x, y, l, f); me.t0 = 0
        if before: me.p = me.stance(before); me.calm = False
        if ends: me.t0 = 1 - count
        if name == 'lean': me.still = 13
        if name in ('held', 'topple', 'back'): me.bend = -20 if name != 'back' else 0
        if name == 'rise': me.stood = me.stoodto = 1; me.sheer = 9
        return me
    count = 0
    if ends: count = film(make, g, level, f, part, marks, count=True)
    fr = film(make, g, level, f, part, marks, num=numbers, warm=13 if name == 'lean' else 0); fr = fr[:13] if name == 'lean' else fr
    if name in HIT: fr[HIT[name][0]].hit = HIT[name][1]
    return fr
START = dict(chest_again='chest', chest_end='chest', rip='chest', rip_end='rip', heave='rip', heave_end='over', haul_up2='haul', haul_up3='haul', haul_low1='haul', haul_low2='up2', haul_low3='up3', haul_end='low', held='back3', topple='back3', rise='flat')
HIT = dict(chest=(9, 'thrust'), chest_again=(8, 'thrust'), rip=(7, 'up'), heave=(9, 'ground'), shrug=(7, 'throw'), haul=(10, 'out'), topple=(3, 'ground'))
def walk_pose(me, w): a = math.sin(w * math.tau); d = 1 if me.dir == 'down' else -1; return P(sink=2 + .6 * abs(a), lean=.26, head=(-1, 1 + .5 * a), tilt=6, near=(-7, -3 + a), far=(-4, -4), feet=((-7 + 7 * w, -.8 * (w < .5)), (6 - 8 * w, 0))) if me.side_ == 'right' else F(18 + 4 * abs(a), (-9 * d, -3 + a), (9 * d, -4 - a), (round(a), .5), 2 + .6 * abs(a), ((-3, d * (-3 + 5 * w)), (3, d * (3 - 5 * w))), (0, 0, 0), me.side_)
def lean(me):
    me.calm = False; x, y = me.x, me.y; go = 0; d = 1 if me.dir == 'down' else -1
    for i in range(27):
        w = i / 13 % 1; go += 1.15 * (.55 + .7 * math.sin(math.pi * w)); me.p = walk_pose(me, w)
        if me.side_ == 'right': me.x = x + go
        else: me.y = y + d * go
        yield
def lean_in(me): yield from me.play(Key(walk_pose(me, 0), 5, 2, 'both'))
def from_walk(fn):
    def g(me): me.p = walk_pose(me, 0); me.calm = False; yield from fn(me)
    return g
def haul(me): me.notchto = 1.3; yield from me.to(('grab', 9, -3, 'both')); me.notch = me.notchto = 0; yield from me.to(('haul', 2, 6, 'snap'), ('haul', 4, 0, 'out'))
def back(me):
    for i in range(3): me.bend = -20 * S.ss(i / 3); yield from bent(me.to((f'back{i + 1}', 11, -1, 'both')), me, i)
def bent(g, me, i):
    for n, _ in enumerate(g): me.bend = -20 * S.ss((i + (n + 1) / 11) / 3); yield
def topple(me):
    me.dug = 1
    for n, _ in enumerate(me.to(('falls', 4, 3, 'into'))): me.bend = -20 * (1 - S.ss(min(1, (n + 1) / 3))); yield
    yield from me.to(('falls2', 2, 1, 'line')); me.stoodto = 1; me.sheer = 9; yield from me.to(('flat', 4, 0, 'into'), ('flat', 10, 0, 'out'))
def rise(me):
    yield from me.to(('rise', 9, 3, 'both')); me.stoodto = 0; me.sheer = 0; yield from me.to(('low', 6, 2, 'both')); yield from me.home(7)
def held(me): me.p = me.stance('back3'); yield; yield
SCRIPT = dict(chest=lambda me: me.to(('drawn', 7, -2, 'both'), ('chest', 3, 9, 'into'), ('chest', 4, 0, 'out')), chest_again=lambda me: me.to(('drawn', 6, -2, 'both'), ('chest', 3, 9, 'into'), ('chest', 4, 0, 'out')), chest_end=lambda me: me.home(6), rip=lambda me: me.to(('low', 5, 2, 'both'), ('rip', 3, 2, 'snap'), ('rip', 5, 0, 'out')), rip_end=lambda me: me.home(6),
    heave=lambda me: me.to(('hang', 7, -2, 'both'), ('over', 3, 15, 'into'), ('over', 5, 0, 'out')), heave_end=lambda me: me.home(7), lean_in=lean_in, lean=lean, shrug=from_walk(lambda me: chain(me.to(('low', 5, 0, 'both'), ('rip', 3, 4, 'snap'), ('rip', 6, 0, 'out')), me.home(5))),
    haul=haul, haul_up2=lambda me: me.to(('up2', 3, 0, 'snap'), ('up2', 4, 0, 'out')), haul_up3=lambda me: me.to(('up3', 3, 0, 'snap'), ('up3', 4, 0, 'out')), **{f'haul_low{i}': lambda me: me.to(('low', 5, 0, 'both')) for i in (1, 2, 3)}, haul_end=lambda me: chain(me.to(('low', 3, 0, 'out')), me.home(5)), back=back, held=held, topple=topple, rise=rise)
chain = itertools.chain
OUT = dict(chest=2, chest_again=2, haul_low1=3, haul_low2=4, haul_low3=5, chest_end=2, rip=2, rip_end=2, heave=3, heave_end=3, lean_in=3, lean=3, shrug=3, haul=3, haul_up2=4, haul_up3=5, haul_end=4, back=4, held=4, topple=4, rise=0)
