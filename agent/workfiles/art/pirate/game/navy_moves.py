# navy_moves.py: the anchor's body moves, three facings. right: the mockup's own scripts (navy.py) run without foes, each frame his live pose;
# frames under SAME px apart share a body. down, up: Fronts over the same keys, eased as the strip eases, a body each strip frame,
# coat and plaits swinging on after the blow (settled).
# the anchor's angle: the strip's yaw and pitch, the yaw turned by TURNED for down and up; so its sprite is turned, never drawn anew
from game import *
import navy
SAME = 0; TURNED = dict(right=0, down=90, up=-90)
# ---- right: the strip runs
def drive(level, script):
    """the scripts of the strip without its picture: (mode, live pose, yaw, pitch, his f) a frame"""
    c, me, A, _ = navy.deck_a(level, (), 47); me.mute = True; out_ = []; names = []
    def run():
        for name, g in script(c, me, A):
            for _ in g: names.append(name); yield
            names.append(None)
    c.scripts = [run()]; n = 0
    while c.scripts and n < 600:
        n += 1; k = len(names)
        if c.stop > 0: c.stop -= 1; continue
        for g in list(c.scripts):
            try: next(g)
            except StopIteration: c.scripts.remove(g)
        for a in c.acts: a.tick()
        c.t += 1
        new = [q for q in names[k:] if q]
        if new: out_.append((new[-1], me.live(), A.yaw, A.pitch, me.f, A))
    return out_
def lights(c, me, A):
    yield '', me.stand(9); yield 'light1', navy.heave(me, A); yield 'light2', navy.haul(me, A); yield 'light3', navy.over_(me, A); yield 'home', navy.upright(me, A, 12)
def holds(c, me, A): yield '', me.stand(9); yield 'whirl', navy.whirl(me, A, me.level)
def heavies(c, me, A): yield '', me.stand(9); yield 'sink', navy.sunk(me, A); yield 'steer', navy.steer(me, A, (0, 0, 23), (1, 0, 20)); yield 'spring', navy.sprung(me, A)
def blows(c, me, A): yield '', me.stand(9); yield 'sink', navy.sunk(me, A); yield 'torn', navy.taken(me, 1, 6)
@functools.lru_cache(maxsize=None)
def strip():
    got = {}
    for level, s in ((2, lights), (2, holds), (1, holds), (2, heavies), (2, blows)):
        for name, p, yaw, pitch, f, _ in drive(level, s):
            if name: got.setdefault((name, level, s.__name__), []).append((p, yaw, pitch, f))
    g = lambda n, l, s: got[n, l, s]; W2, W1, S = g('whirl', 2, 'holds'), g('whirl', 1, 'holds'), g('steer', 2, 'heavies'); half = [i for i in range(9, 30) if W2[i][3] > 0][:6]; out_ = dict(light1=g('light1', 2, 'lights'), light2=g('light2', 2, 'lights'), light3=g('light3', 2, 'lights'), home=g('home', 2, 'lights'))
    out_['whirl'] = [W2[i] for i in half]; out_['fling'], out_['digin'] = W2[-12:], W1[-8:]
    out_['sink'], out_['steer'] = g('sink', 2, 'heavies'), [S[i] for i in STEER]; out_['spring'], out_['torn'] = g('spring', 2, 'heavies')[:12], g('torn', 2, 'blows'); return out_
STEER = (3, 34, 30, 42, 7, 13)                      # frames of the held heavy: it stands under the grass; it runs, hand over hand (two); the chain is out; its jerk; dug in again
ALIKE = dict(steer=(0, 1, 2, 3, 4, 5), whirl=(0, 1, 2, 3, 4, 5))        # right alone shares bodies here: from the front and behind every frame is another
def apart(a, b): return max(sum(a[0].get(q) != b[0].get(q) for q in set(a[0]) | set(b[0])), *(999 * (math.hypot(u[0] - v[0], u[1] - v[1]) > 1.5) for u, v in zip(a[1], b[1])))        # px of another colour; a hand never more than one px off
@functools.lru_cache(maxsize=None)
def cut():
    """each move as [(key, first, last)]: key (move, frame) names the body shown, a body seen before is taken again (right only: from the front and behind j is drawn)"""
    seen_, out_ = [], {}
    for name, fr in strip().items():
        if name in ALIKE: out_[name] = [((name, i), i, i) for i in range(len(fr))]; continue
        px = [(body_cell('right', 2, 'navy', q[0]), hands('right', 2, q[0])) for q in fr]; i = 0; out_[name] = []
        while i < len(fr):
            old = [(k, p) for k, p in seen_ if apart(p, px[i]) <= SAME]
            if old:
                k, p = min(old, key=lambda q: apart(q[1], px[i])); j = i
                while j + 1 < len(fr) and apart(p, px[j + 1]) <= SAME: j += 1
            else:
                j = i
                while j + 1 < len(fr) and all(apart(px[m], px[j + 1]) <= SAME for m in range(i, j + 1)): j += 1
                k = (name, j); seen_.append((k, px[j]))
            if out_[name] and out_[name][-1][0] == k: out_[name][-1] = (k, out_[name][-1][1], j)
            else: out_[name].append((k, i, j))
            i = j + 1
    return out_
# ---- down and up: the keys of the same scripts, (frames, Front, how eased)
F = Front
def to(lx, ly, rx, ry, lel=(-13, -8), rel=(13, -8), back='', back2=None): return (('to', lx, ly, *lel, back), ('to', rx, ry, *rel, back if back2 is None else back2))
WIDE = ((-2, 0, ''), (2, 1, '')); STEP = ((0, -1, 'far'), (1, 2, 'knee')); PUSH = ((-1, -1, ''), (1, 1, 'sole')); OPEN = ((-2, 1, ''), (2, 1, '')); REST = F()
D_LOW = F(sink=3, x=1, head=(-1, 1), arms=to(-14, -6, -8, -5, (-13, -10), (6, -4), 'back', ''), legs=WIDE, tail=(2, 2), plait=(1, 1), open=1)
D_FLUNG = F(sink=1, head=(0, 3), hat=(0, -1), arms=to(-3, -3, 4, -4, (-13, -6), (13, -7)), legs=STEP, tail=(8, 8), lift=8, wave=2, plait=(-3, 3), short=2, open=2, curl=2)
def one(x, y, ex, ey, left=None): return (left or ('to', -9, -10, -14, -6, 'back'), ('to', x, y, ex, ey, ''))      # from behind: the chain in his right fist, clear of the hat, the red sleeve seen to the shoulder; left: what the other arm does
LOW = ('to', -17, -6, -14, -9, ''); BENT = ('to', -13, -8, -15, -5, '')
U_FLUNG = F(sink=1, x=-1, head=(0, -2), tilt=-.05, arms=one(17, -21, 13, -14, ('to', -17, -16, -15, -9, '')), legs=PUSH, tail=(8, 8), lift=5, wave=2, plait=(-3, 3), open=1, curl=1)      # let go after it: up on his toes, the free arm thrown up
U_SWEPT = F(sink=3, x=2, head=(2, 1), hat=(1, 0), tilt=.06, arms=one(18, -17, 17, -9, ('to', -16, -4, -13, -8, '')), legs=((-3, 1, 'sole'), (2, 0, '')), tail=(9, 2), lift=3, wave=2, plait=(-4, -2), open=1, swing=-4)      # the sweep takes him round: on his right foot, coat and plaits behind it
D_HAULED = F(sink=3, head=(0, -1), hat=(0, -1), tilt=.04, arms=to(-3, -7, 3, -5, (-13, -7), (13, -6)), legs=OPEN, tail=(4, 4), lift=2, plait=(1, -1), open=2, short=1)
U_REACH = F(sink=2, x=-1, head=(0, 1), arms=one(17, -18, 15, -11, BENT), legs=((-2, 1, ''), (2, 0, '')), tail=(2, 2), lift=1, open=1)
U_HAULED = F(sink=3, x=-3, head=(-2, 2), tilt=-.07, arms=one(19, -13, 17, -7, LOW), legs=((-2, 1, ''), (3, 0, '')), tail=(1, 5), lift=1.4, wave=1, plait=(2, 3), open=1, swing=3)
D_HIGH = F(sink=-1, head=(0, -1), arms=to(-2, -26, 3, -23, (-13, -17), (13, -16)), legs=((0, -1, ''), (0, 0, '')), tail=(2, 2), lift=1, open=1)
U_HIGH = F(sink=-1, head=(0, 0), arms=to(-3, -23, 2, -26, (-13, -16), (13, -17)), legs=((0, 0, ''), (0, -1, 'sole')), tail=(2, 2), lift=1, open=1)
D_FELL = F(sink=4, head=(0, 4), hat=(0, 1), arms=to(-3, -2, 4, -3, (-13, -6), (13, -6)), legs=((-1, 0, 'far'), (1, 2, 'knee')), tail=(9, 9), lift=10, wave=3, plait=(-3, 3), short=3, open=3, curl=2)
U_FELL = F(sink=5.5, x=0, head=(0, 2), hat=(0, 1), arms=one(17, -13, 16, -6, ('to', -8, -13, -14, -9, 'back')), legs=((-3, 1, ''), (3, 1, '')), tail=(9, 9), lift=7, wave=3, plait=(-3, 3), open=3, curl=2)      # down with it, on both bent knees
def less(q, **k): q = copy.copy(q); q.__dict__.update(k); return q
D_FELT, U_FELT = less(D_FELL, tail=(3, 3), lift=3, plait=(-1, 1), short=1, curl=0), less(U_FELL, tail=(3, 3), lift=1.4, plait=(-1, 1), curl=0)
D_RISE, U_RISE = less(D_FELT, sink=2, head=(0, 1), hat=(0, 0), legs=WIDE, tail=(2, 2), lift=1, open=1), less(U_FELT, sink=2, head=(0, 0), arms=one(17, -15, 16, -9), legs=WIDE)
D_SQUAT = F(sink=5, head=(0, 2), hat=(0, 1), arms=to(-4, -4, 4, -3, (-14, -6), (14, -5)), legs=OPEN, tail=(2, 2), open=2)
U_SQUAT = F(sink=5, x=-1, head=(-1, 2), hat=(0, 1), tilt=-.04, arms=one(17, -11, 17, -5, BENT), legs=WIDE, tail=(2, 2), open=1)
D_HANG = F(sink=2, head=(0, -1), hat=(0, -1), arms=to(-3, -15, 4, -13, (-14, -10), (14, -11)), legs=OPEN, tail=(3, 3), lift=1, open=1)
U_RIP = F(sink=0, x=-2, head=(-1, -1), tilt=-.1, arms=one(19, -24, 16, -15, LOW), legs=((-1, 0, ''), (2, -2, 'sole')), tail=(7, 4), lift=5, wave=2, plait=(3, 4), open=2, curl=1, swing=-2)
U_HANG = F(sink=2, x=-1, head=(0, 1), tilt=-.03, arms=one(17, -19, 16, -11, ('to', -14, -9, -14, -6, '')), legs=WIDE, tail=(3, 3), lift=1, open=1)
HEEL = ((-2, 0, ''), (3, 3, 'sole'))                 # leant back from us: one heel dug in ahead, its sole seen
D_DUG = F(sink=2, head=(0, 1), arms=to(-3, -2, 4, -1, (-12, -6), (12, -6)), legs=OPEN, tail=(2, 2), lift=1, plait=(1, -1), open=1)
D_BACK = F(sink=3, head=(0, -2), hat=(0, 0), tilt=.05, arms=to(-3, -9, 3, -7, (-15, -8), (15, -7)), legs=HEEL, tail=(7, 7), lift=4, wave=2, plait=(3, -3), open=2, short=2, curl=1)
D_SAT = F(sink=5, head=(1, -2), hat=(0, 0), tilt=.05, arms=to(-3, -9, 3, -7, (-15, -7), (15, -6)), legs=HEEL, tail=(4, 4), lift=2, wave=4, plait=(-1, 1), open=2, short=1)
D_SLUNG = F(sink=3, x=2, head=(1, -1), hat=(0, -1), tilt=.07, arms=to(-13, -9, -6, -6, (-15, -5), (11, -3)), legs=((-3, 3, 'sole'), (2, 0, '')), tail=(3, 8), lift=4, wave=2, plait=(-2, -3), open=2, short=1, curl=1, swing=2)      # hauled past his right hip, he leans away from it
D_SAG = less(D_SLUNG, sink=5, head=(2, -2), hat=(0, 0), arms=to(-13, -8, -6, -5, (-15, -3), (11, -2)), tail=(3, 5), lift=2, wave=4, plait=(1, 1), curl=0)
U_SAT = less(U_HAULED, sink=4, x=-4, head=(-2, 3), arms=one(19, -13, 18, -7, LOW))
U_WOUND = F(sink=3, x=1, head=(2, 1), hat=(1, 0), tilt=.06, arms=to(3, -7, 15, -4, (-12, -9), (15, -9), '', ''), legs=((-1, 0, ''), (3, 1, '')), tail=(1, 3), plait=(-3, -3), swing=-3)
KEYS = dict(
    light1=((9, D_LOW, U_WOUND, 'both'), (3, less(D_LOW, sink=4, head=(-1, 2)), less(U_WOUND, sink=4, x=2, head=(2, 2), swing=-4), 'out'), (4, D_FLUNG, U_SWEPT, 'line'), (7, less(D_FLUNG, sink=2, tail=(5, 5), lift=5, plait=(-1, 1), hat=(0, 0)), less(U_SWEPT, tail=(6, 2), lift=2, plait=(-2, -1), swing=-2), 'out')),
    light2=((6, D_DUG, U_REACH, 'out'), (3, D_SLUNG, U_HAULED, 'out'), (6, D_SAG, U_SAT, 'both')),
    light3=((6, F(sink=3, head=(0, 1), arms=to(-10, -6, -2, -6, (-14, -9), (10, -4)), legs=OPEN, tail=(1, 1), open=1), F(sink=3, head=(0, 1), arms=to(2, -6, 11, -6, (-10, -4), (14, -9), 'back', ''), legs=WIDE, tail=(1, 1)), 'both'), (6, D_HIGH, U_HIGH, 'out'), (3, D_FELL, U_FELL, 'into'), (3, D_FELT, U_FELT, 'out'), (3, D_RISE, U_RISE, 'both')),
    home=((3, less(D_HAULED, head=(0, 0)), U_REACH, 'out'), (6, less(D_HANG, sink=0, arms=to(-5, -19, 5, -18, (-13, -13), (13, -13))), less(U_HANG, sink=0, head=(0, 0), arms=to(-8, -19, 8, -18, (-14, -13), (14, -13), 'back')), 'out'), (4, REST, REST, 'both')),
    fling=((8, less(D_FLUNG, tail=(9, 9), lift=9), less(U_FLUNG, tail=(9, 9)), 'out'), (4, less(D_HAULED, sink=3, head=(0, 0)), U_REACH, 'out')),
    digin=((8, less(D_HAULED, sink=4), less(U_HAULED, sink=4), 'out'),),
    sink=((5, less(D_HIGH, sink=0, arms=to(-5, -21, 5, -20, (-13, -15), (13, -15))), less(U_HIGH, sink=0, arms=one(16, -22, 14, -14, ('to', -9, -20, -13, -14, ''))), 'out'), (4, less(D_FELL, sink=3, tail=(5, 5), lift=5, short=1, plait=(-1, 1)), less(U_FELL, tail=(5, 5), lift=3, plait=(-1, 1)), 'both'), (1, less(D_RISE, sink=3, head=(0, 2)), less(U_RISE, sink=3), 'both')),
    spring=((4, less(D_SQUAT, sink=6, head=(0, 3)), less(U_SQUAT, sink=5.4, head=(-1, 3), arms=one(17, -13, 17, -7, BENT)), 'out'), (3, D_BACK, U_RIP, 'out'), (5, D_HANG, U_HANG, 'both')),
    torn=((4, F(sink=0, head=(0, 5), hat=(0, 0), tilt=.12, arms=to(-15, -14, 15, -16, (-14, -10), (14, -11)), legs=((0, -2, 'far'), (0, 1, 'knee')), tail=(5, 5), lift=3, plait=(3, -3), open=2), F(sink=0, head=(0, 0), hat=(0, -1), tilt=-.1, arms=to(-15, -15, 15, -17, (-14, -10), (14, -11)), legs=((0, 0, ''), (0, -2, 'sole')), tail=(3, 3), lift=3, plait=(-3, 3), open=2), 'out'), (4, D_SQUAT, U_SQUAT, 'out')))
SWUNG = F(sink=2, head=(0, 1), tilt=-.02, arms=one(14, -15, 14, -9), legs=WIDE, tail=(6, 6), lift=3, wave=2, open=1)      # out of the whirl the fist comes out from behind the hat at once
FROM = dict(fling=(None, SWUNG), digin=(None, SWUNG), light1=(REST, REST), light2=(D_FLUNG, less(U_SWEPT, tail=(6, 2), lift=2, plait=(-2, -1), swing=-2)), light3=(D_SAG, U_SAT), home=(D_RISE, U_RISE), sink=(REST, REST), spring=(less(D_SQUAT, sink=3, head=(0, 0), tail=(4, 4), lift=2), less(U_SQUAT, sink=3, head=(-1, 1), tail=(4, 4), lift=1.4)), torn=(D_SQUAT, F(sink=5, head=(0, 2), hat=(0, 1), arms=to(-9, -10, 9, -10, (-15, -5), (15, -5), 'back'), legs=WIDE, tail=(2, 2), open=1)))
def spun(f, u):                                     # held: he hangs against it. u -1 .. 1: from his right hand's side round before him to the left's
    s = u if f == 'down' else -u; a = abs(u)
    if f == 'down': return F(sink=2 + a, x=-2 * s, head=(-s, 1 - a), hat=(0, -1), tilt=-.05 * s, arms=to(-3 + 9 * s, -5 - 2 * a, 3 + 9 * s, -4 - 2 * a, (-13 + 5 * max(0, s), -6), (13 + 5 * min(0, s), -6)), legs=((-2 - max(0, s), 0, ''), (2 - min(0, s), 1, '')), tail=(7 + 2 * s, 7 - 4 * s), lift=5, wave=2 + 2 * u, plait=(-3 * s, -3 * s), short=1, open=2, swing=-2 - s)
    return F(sink=2 + a, x=-2 * s, head=(-s, 1 - a), hat=(0, -1), tilt=-.05 * s, arms=to(-6 + 8 * s, -12 + 4 * a, 6 + 8 * s, -12 + 4 * a, (-13 + 3 * max(0, s), -8), (13 + 3 * min(0, s), -8), 'back' if s > -.3 else '', 'back' if s < .3 else ''), legs=((-2 - max(0, s), 0, ''), (2 - min(0, s), 1, '')), tail=(6 - 3 * s, 6 + 3 * s), lift=3, wave=2 + 2 * u, plait=(-3 * s, -3 * s), open=1, swing=-3 * s)
def held_on(f, i):                                  # the heavy held: slack; hand over hand, from foot to foot (two); the chain is out, he sits back in it; it jerks him a step; heels in again
    m = (0, -1, 1, 0, 0, 0)[i]                      # the side his weight is on
    if f == 'down':
        if i == 0: return F(sink=2, head=(0, 0), arms=to(-3, -6, 3, -5, (-13, -7), (13, -6)), legs=OPEN, tail=(2, 2), open=1)
        if i < 3: return F(sink=3.4, x=2 * m, head=(m, 0), tilt=.05 * m, arms=to(-3 - m, -6 + 3 * m, 3 - m, -6 - 3 * m, (-14, -7 + 2 * m), (14, -7 - 2 * m)), legs=((-3, 0, '') if m < 0 else (-3, 2, 'sole'), (3, 0, '') if m > 0 else (3, 2, 'sole')), tail=(4 - 2 * m, 4 + 2 * m), lift=2, wave=2 + m, plait=(-2 * m, -2 * m), open=1, swing=-2 * m)
        if i == 3: return F(sink=5, head=(0, -2), hat=(0, 0), tilt=-.05, arms=to(-3, -3, 3, -2, (-13, -8), (13, -7)), legs=((-3, 3, 'sole'), (3, 3, 'sole')), tail=(5, 5), lift=2, wave=3, plait=(2, -2), open=2, short=1)
        if i == 4: return less(D_FLUNG, sink=1, head=(0, 5), hat=(0, 0), arms=to(-3, 0, 4, -1, (-12, -5), (12, -6)), legs=((0, -2, 'far'), (0, 3, 'knee')), tail=(4, 4), lift=6, plait=(2, -2), curl=0)
        return less(D_SAT, sink=6, head=(0, -1), arms=to(-3, -7, 3, -5, (-15, -6), (15, -5)), tail=(8, 8), lift=4, plait=(-3, 3))
    if i == 0: return F(sink=2, x=-1, head=(0, 1), arms=one(17, -14, 17, -8), legs=WIDE, tail=(2, 2))
    if i < 3: return F(sink=3.4, x=-1 + 2 * m, head=(m, 1), tilt=.05 * m, arms=one(17 - 2 * m, -15 - 3 * m, 16, -8 - m, ('to', -13, -7 + 3 * m, -15, -5 + 2 * m, '')), legs=((-3, 1, '') if m < 0 else (-1, -1, 'sole'), (3, 1, '') if m > 0 else (1, -1, 'sole')), tail=(3 - m, 3 + m), lift=1.4, wave=2 + m, plait=(-2 * m, -2 * m), swing=-2 * m)
    if i == 3: return F(sink=4, x=-3, head=(-2, 3), tilt=-.07, arms=one(20, -16, 16, -9, LOW), legs=((-3, 1, ''), (3, 0, '')), tail=(2, 4), lift=1, plait=(2, 2), open=1, swing=2)
    if i == 4: return F(sink=2, x=0, head=(1, 1), tilt=.04, arms=one(17, -20, 14, -13, ('to', -14, -10, -14, -6, '')), legs=((-1, 0, ''), (1, -2, 'sole')), tail=(5, 5), lift=4, wave=2, plait=(-2, -2), open=1, curl=1)
    return less(U_SQUAT, tail=(6, 6), lift=2, plait=(-2, 2))
AFTER = dict(light1=15, light2=8, light3=15, home=9, fling=8, digin=1, sink=7, spring=6, torn=5)       # from here on coat, plaits and free hand swing out
def settled(f, name, i, q):
    """what hangs on him lags the blow and dies away; the hem runs in the wind of it"""
    t = i - AFTER.get(name, 99)
    if t < 0: return q
    d = 2 * math.cos(t * 1.15) * math.exp(-t * .09); s = 1 if f == 'down' else 0; arms = list(q.arms)
    if arms[s][0] == 'to': arms[s] = ('to', arms[s][1], arms[s][2] + .5 * d, *arms[s][3:])
    return less(q, arms=tuple(arms), tail=tuple(max(0, v + d) for v in q.tail), lift=max(0, q.lift + .5 * d), wave=q.wave + 1.4 * t, plait=(q.plait[0] + d, q.plait[1] + .8 * d), swing=q.swing + .7 * d)
PASS = {6: (13, -13, 15, -7), 7: (15, -20, 15, -12)}      # over his head from behind: the fist goes up beside the hat, never through it
def faced(f, name, i): p = settled(f, name, i, eased(f, name, i)); return less(p, arms=one(*PASS[i], p.arms[0])) if f == 'up' and name == 'light3' and i in PASS else p
def eased(f, name, i):
    """his pose from the front or behind in the strip's frame i of a move"""
    if name == 'whirl': return spun(f, (i - 2.5) / 2.5)
    if name == 'steer': return held_on(f, i)
    w = 0 if f == 'down' else 1; a = FROM.get(name, (None, None))[w] or spun(f, 0)
    for n, *q, how in KEYS[name]:
        b = q[w]
        if i < n: return blend(a, b, navy.EASE[how]((i + 1) / n))
        i -= n; a = b
    return a
def blend(a, b, k):                                 # base.between drops which arm lies behind him: kept here
    if k > .999: return b
    o = between(a, b, k); o.arms = tuple((*q[:5], 'back') if q[0] == 'to' and (v if k >= .5 else u)[-1] == 'back' else q for q, u, v in zip(o.arms, a.arms, b.arms)); return o
def point(f, yaw, pitch):                           # where it points on the screen, is it behind him, how long it looks
    y, p = math.radians(yaw + TURNED[f]), math.radians(pitch); u, v = math.cos(y) * math.cos(p), math.sin(y) * math.cos(p) * navy.FLAT - math.sin(p)
    return round(math.degrees(math.atan2(v, u))), math.sin(y) * math.cos(p) < -.02, 100 if f == 'right' else foreshortened(math.hypot(u, v))
def foreshortened(k): k = max(30, 5 * round(20 * k)); return 100 if k > 94 else k
FLAT_ = {90: 60, -90: 75, 125: 55}                       # it lies along the field: towards us, and up the screen, there longer, or its flukes sit on his hat like another hat
SLANT = -66                                         # he holds it out past his hat, so the chain leaves his fist aslant and no fluke sits on the hat
UP = dict(light1={**{0: (86, 30), 1: (84, 60), 2: (83, 85), 14: (-31, 75), 15: (-58, 75)}, **{i: (SLANT, 75) for i in range(16, 23)}}, light2={i: (SLANT, 75) for i in range(15)},
    light3={0: (SLANT, 60), 1: (-80, 35), 2: (90, 45), 3: (90, 80), **{i: (SLANT, 75) for i in range(14, 21)}}, home={**dict(enumerate(((-68, 65), (-75, 45), (90, 30), (90, 50), (90, 75)))), 11: (90, 90), 12: (90, 75)}, fling={i: (SLANT, 75) for i in range(12)}, digin={i: (SLANT, 75) for i in range(8)},
    sink=dict(enumerate(((90, 45), (90, 50), (90, 60), (90, 60), (90, 60), (90, 60), (90, 35), (-80, 30), (-72, 50), (SLANT, 65)))), spring=dict(enumerate([(SLANT, 75)] * 8 + [(-70, 70), (-74, 60), (-78, 50), (-84, 30)])), torn={i: (SLANT, 75) for i in range(8)}, steer={i: (SLANT, 75) for i in range(6)})
def ahead(name, i): return UP.get(name, {}).get(i)  # facing up: (angle, long) where yaw and pitch alone would lay it on his heels or over his hat; a fall ahead of him is a length, no swing
HIT = {('light1', 14): 'the crown, first touch', ('light1', 15): 'the crown, full reach', ('light2', 10): 'the flukes bring who is before them', ('light3', 14): 'the fall', ('home', 7): 'the crown, who is behind him', ('sink', 8): 'none: it goes under', ('spring', 4): 'all over it', ('fling', 0): 'the crown, it flies out', ('digin', 0): 'none: it digs in'}
HIT.update({('whirl', i): 'the crown, one foe every 28 ticks' for i in (0,)})
# ---- the gaits: base.py's, the chain in his sword hand. dragged (level 2, 3) or the shank over his shoulder (level 1)
def gait(f, i, run, slung):
    p = stride(f, i, run)
    if f == 'right':
        a = p.feet[0][0]; p.near = (5 - (a > 2), -7 + p.sink) if slung else (-7 - (a > 2), -7 + p.sink); return p
    s = 0 if f == 'down' else 1; arms = list(p.arms)
    if slung: arms[s] = ('to', -9, -8, -15, -5) if f == 'down' else ('to', 11, -14, 15, -6)
    else: arms[s] = ('to', -13, -6, -13, -9, 'back') if f == 'down' else ('to', 13, -6, 13, -9)
    p.arms = tuple(arms); return p
def rested(f, i):                                   # from behind the same drawing as his moves and the swap, else he pops between them
    return Pose(i=i) if f != 'up' else F(sink=BREATH[i], hat=(0, LATE[i] - BREATH[i]))
def dragged(f, i):                                  # the dash: his sword arm is torn back by the chain; the base's hides both under the coat
    p = dash(f, i)
    if f == 'right': return p
    if i == 0: return less(p, sink=2, head=(0, 0), arms=(('to', -14, -10, -13, -6, 'back'), p.arms[1]) if f == 'down' else (p.arms[0], ('to', 14, -7, 14, -9)))
    y = (0, 0, -1, -1, 0)[i]; arms = list(p.arms); s = 0 if f == 'down' else 1; arms[s] = ('to', -14, -14 + y, -13, -10, 'back') if f == 'down' else ('to', 14, -4 + y, 14, -9); p.arms = tuple(arms); p.over = f == 'up'; return p
def struck_(f, i):                                  # the base's blow, the hat no farther than 3 px off his eyes: the head tips instead
    p = hurt(f, i)
    if f == 'down' and i in (2, 3): return less(p, sink=3, head=(0, i - 1), hat=(p.hat[0], 0), arms=(('to', -2, -4, -12, -6), ('to', 5, -3, 12, -7)))      # both hands on the wound, his face over them
    return p if f == 'right' or i > 1 else less(p, hat=(p.hat[0], -1), tilt=p.tilt * 1.3)
BASE = dict(idle=rested, dash=dragged, hurt=struck_)
CARRY = dict(right=(180, False), down=(-90, True), up=(90, False)); SLUNG = dict(right=(-144, True), down=(-112, True), up=(125, False))
GAITS = dict(walk=(5, False, False), run=(3, True, False), walk_slung=(5, False, True), run_slung=(3, True, True)); TICKS = dict(idle=8, dash=3, land=4, hurt=4, tired=10)
NAMES = ('idle', 'walk', 'run', 'walk_slung', 'run_slung', 'dash', 'land', 'hurt', 'tired', 'light1', 'light2', 'light3', 'home', 'whirl', 'fling', 'digin', 'sink', 'steer', 'spring', 'torn')
def moves(name, f, level):
    if name in TICKS: n, _, pose = ACTS[name]; a, b = CARRY[f] if name == 'dash' else (None, False); return [Frame(BASE.get(name, pose)(f, i), TICKS[name], a, behind=b, long=FLAT_.get(a, 100)) for i in range(n)]
    if name in GAITS: t, run, slung = GAITS[name]; a, b = (SLUNG if slung else CARRY)[f]; return [Frame(gait(f, i, run, slung), t, a, behind=b, long=FLAT_.get(a, 100)) for i in range(8)]
    fr = strip()[name]; out_ = []; steer = name == 'steer'
    for k, i, j in cut()[name] if f == 'right' else [(None, i, i) for i in range(len(fr))]:
        ang, back_, long = point(f, fr[j][1], fr[j][2]); hit = next((v for (n, m), v in HIT.items() if n == name and i <= m <= j), '')
        if steer or name == 'spring' and j < 4: ang, back_, long = dict(right=15, down=90, up=-90)[f], f == 'up', dict(right=100, down=60, up=75)[f]
        if f == 'up' and ahead(name, i): (ang, long), back_ = ahead(name, i), not (name == 'light1' and i < 3 or name == 'light3' and i == 3 or name == 'home' and i > 10)
        elif f != 'right' and -125 < ang < -55 and abs(math.sin(math.radians(fr[j][2]))) < .3: long = max(long, FLAT_[-90])
        if f == 'right' and name in ALIKE: k = (name, ALIKE[name][i])
        out_.append(Frame(strip()[k[0]][k[1]][0] if f == 'right' else faced(f, name, j), (10, 8, 8, 10, 8, 14)[i] if steer else 2 * (j - i + 1), ang, behind=back_, hit=hit, long=long))
    return out_
def shut(px):                                       # the head thrown back leaves the neck open: clear px inside him are the beard's shade
    xs = [x for x, _ in px]; ys = [y for _, y in px]; todo = [(min(xs) - 1, min(ys) - 1)]; out_ = set(todo)
    while todo:
        x, y = todo.pop(); new = {(x + a, y + b) for a, b in N4 if min(xs) - 2 < x + a < max(xs) + 2 and min(ys) - 2 < y + b < max(ys) + 2} - out_ - set(px); out_ |= new; todo += new
    return {**px, **{(x, y): 'k' for x in range(min(xs), max(xs) + 1) for y in range(min(ys), max(ys) + 1) if (x, y) not in px and (x, y) not in out_ and y < -3 and abs(x) < 10}}
def dress(px, f, level, p):
    """seen from behind: the sleeves thrown ahead of him keep a red upper edge, or they are two dark balls;
    in the dash the arm on the chain lies over the flying coat"""
    if not isinstance(p, Front): return px
    out_ = dict(px); x = round(p.x)
    if f == 'down': return shut(out_)
    if getattr(p, 'over', False): lay(out_, move(flung(level, 1, p.arms[1], p.sink), x, 0)); return out_
    if p.bow: return px
    for s, a in zip((-1, 1), p.arms):
        if a[0] != 'to' or a[-1] != 'back': continue
        for u in range(8, 20):
            q = x + s * u - (s < 0)
            for y in sorted(y for (c, y), v in px.items() if c == q and v in 'wr' and y < 0)[:1 + (s < 0)]:
                if out_[q, y] == 'w': out_[q, y] = 'r'
    return out_
@functools.lru_cache(maxsize=400)
def laid(level, a, long):                           # the anchor tipped towards us or away: along the shank it shrinks, across it stays (navy.anchor_px in other axes)
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); k = long / 100; far = math.sqrt(1 - k * k) * (1 if s > 0 else -1); was = navy.upon
    navy.upon = lambda yaw, pitch: ((k * c, far, far * navy.FLAT - k * s), (-s, 0, -c), (0, k * (1 if s > 0 else -1), k * navy.FLAT))
    try: return navy.anchor_px.__wrapped__(level, 0, round(-a / 5) * 5)
    finally: navy.upon = was
def held(level):                                    # for the look only: a hand of chain, then the anchor, long hundredths of its length
    def fn(h, ang, long=100):
        a = math.radians(ang); k = long / 100; u, v = math.cos(a) * k, math.sin(a) * k; g = navy.OF[level].gap; px = navy.links([(h[0] + u * g * (i + .5), h[1] + v * g * (i + .5), ang) for i in range(2)], level); x, y = round(h[0] + u * (2 * g + 3)), round(h[1] + v * (2 * g + 3))
        return {**{(p + x, q + y): c for (p, q), c in (navy.anchor_px(level, 0, round(-ang / 5) * 5) if long == 100 else laid(level, ang, long)).items()}, **px}
    return fn
def off(level): return None
