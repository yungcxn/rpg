# irons_moves.py: him at the irons (irons.py a, It Keeps Coming), for game.py: a sheet by the body's level. only what he does with them: idle, walk, run, dash, land, halt, hurt, tired are him's own (him_moves.py),
# the chain hangs from mark wrist, the second one of irons 3 from mark ankle. iron and chain are no px here: iron_moves.py has their pictures, iron.py says where they are and when they are thrown (THROW)
# jerk: light, the iron lies behind him and comes past; jerkback: it lies ahead and comes back; haul: a round of his run while light is held; stop: let go of it, his heels in the turf; heavy: over his head,
# lands on 21; heavy3: the same at irons 3, the wall is wide, he falls to his knees behind it; round: heavy held, 36 places by where the iron is about him (0 right, 9 toward us), the game runs it by the iron;
# letfly: let go; taken: instead of its second half at irons 3, from frame 9 on, and after stop when it was hot: the iron takes him along, flat. all but haul and round end on the first frame of idle
from game import *
import him_moves as H, irons as I
from him_moves import P, Key, numbers, marks
NAMES = ('jerk', 'jerkback', 'haul', 'stop', 'heavy', 'heavy3', 'round', 'letfly', 'taken'); ONLY = dict(round=('right',))
HIT = dict(jerk=((8, 'throw'),), jerkback=((8, 'throw'),), stop=((0, 'throw'),), heavy=((7, 'throw'), (21, 'lands')), heavy3=((7, 'throw'), (21, 'lands')), letfly=((0, 'throw'), (8, 'lands')), taken=((0, 'throw'), (11, 'lies')))
class Puller(H.Him):
    def live(s): p = super().live(); p.t = p.t if s.calm else p.t // 3 * 3; return p      # while he acts his thorn sways in steps of three frames: a third of the pictures
def keyed(me, *ks, k=.62):                           # (pose, frames, px he goes, how) .. ; k: how much of it from the front and behind
    k = 1 if me.side_ == 'right' else k; me.calm = False
    for p, n, go, how in ks: yield from me.play(Key(p, n, go * k, how))
def ends(me, *ks, k=.62): yield from keyed(me, *ks, k=k); me.p = me.rest; me.calm = True
def jerk(w, a, b): return lambda me: ends(me, (a, 8, 2 * w, 'both'), (b, 3, 3 * w, 'line'), (b, 3, 0, 'out'), (P(sink=1, lean=.12 * w, near=(6 * w, -4), feet=((-2, 0), (4, 0))), 5, 0, 'both'), (me.rest, 6, 0, 'both'))
def heavy(o, go): return lambda me: ends(me, (I.O0, 7, -1, 'both'), (I.O1, 6, 1, 'out'), (o, 3, go, 'line'), (o, 11, 0, 'line'), (P(sink=2, lean=.3, head=(1, 0), near=(8, -2), far=(5, -3), feet=((-5, 0), (4, 0))), 7, 0, 'both'), (me.rest, 8, 0, 'both'))
def lies(me):                                        # from behind only the arm with the iron is ahead: both up, he waves
    if me.side_ != 'up': return I.FLAT if me.side_ == 'right' else H.VIEW['down']['lies']
    q = copy.copy(H.VIEW['up']['lies']); q.near, q.far = (8, -16), (-9, -4); return q
def risen(me): return P(sink=4, lean=.6, head=(2, 1), tilt=16, near=(8, 0), far=(6, -1), feet=((-7, 0), (2, 0))) if me.side_ == 'right' else H.VIEW[me.side_]['up']
SCRIPT = dict(jerk=jerk(1, I.W0, I.W1), jerkback=jerk(-1, I.B0, I.B1), heavy=heavy(I.O2, 6), heavy3=heavy(I.O3, -3),
    stop=lambda me: ends(me, (I.DIG, 5, 5, 'out'), (I.DIG, 6, 0, 'line'), (P(sink=2, lean=.25, near=(9, -5), far=(6, -6), feet=((-1, 0), (5, 0))), 4, 2, 'out'), (P(sink=1, near=(5, -3)), 5, 0, 'both'), (me.rest, 7, 0, 'both')),
    letfly=lambda me: ends(me, (I.W1, 3, 3, 'line'), (I.W1, 10, 0, 'line'), (P(sink=2, lean=.2, near=(8, -4), far=(5, -5)), 6, 0, 'both'), (me.rest, 7, 0, 'both')),
    taken=lambda me: ends(me, (P(sink=3, lean=.8, near=(10, -9), far=(9, -11), feet=((-8, 0), (-3, -1))), 3, 5, 'into'), (lies(me), 4, 5.5, 'line'), (lies(me), 7, 2.5, 'out'), (lies(me), 5, 0, 'line'), (risen(me), 7, 0, 'both'), (P(sink=2, lean=.2, near=(4, -2)), 6, 0, 'both'), (me.rest, 7, 0, 'both'), k=.25))
def about(me):                                       # 36 places of 10 degrees round him, clockwise as we see it; he looks after the iron, 14 to 22 left, mirrored in the px: there the sword's num mirrors too
    for i in range(37):
        W = i * 10 % 360; a = math.radians(W); c, s = math.cos(a), math.sin(a); me._dir = ('right', 'down', 'left', 'up')[round(W / 90) % 4]; me.calm = False; go = math.sin(3 * a); q = P(sink=2 + abs(go), lean=-.37 * (me.side_ == 'right'), tilt=6)
        if me.side_ == 'right': q.near, q.far, q.feet = (9, -8 + 2 * s), (8, -6), ((-1 - 2 * go, 0), (6, 0))
        else: q.seen = me.side_; q.tilt = 0; q.near, q.far, q.feet = (-2 + 8 * c, -5), (3 + 6 * c, -6), ((-4, -max(0, go)), (4, -max(0, -go)))
        me.p = q; yield
def moves(name, f, level):
    if name == 'round': return film(Puller, about, level, f, H.part, marks, go=False, num=numbers)[:36]
    if name == 'haul':
        def hold(me): q = copy.copy(me.p); h = P(near=(-9, -7), far=(-6, -8)); h = h if me.side_ == 'right' else H.faced(h, 1 if me.dir == 'down' else -1); q.near, q.far = h.near, h.far; me.p = q
        return H.falls(f, level, Puller, hold)
    base = SCRIPT[name]; begin = I.W1 if name == 'taken' else None
    def script(me):
        if begin: me.p = begin if me.side_ == 'right' else H.faced(begin, 1 if me.dir == 'down' else -1)
        yield from base(me)
    fr = H.acted(script, f, level, Puller)
    for i, w in HIT.get(name, ()): fr[i].hit = (fr[i].hit + '+' if fr[i].hit else '') + w
    return fr
