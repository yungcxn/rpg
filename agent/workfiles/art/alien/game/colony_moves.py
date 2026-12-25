# colony_moves.py: the Colony (body drift, the Drifter) for game.py: him alone, in every move. His line, the beads and what they do are not in these pictures:
# the cord: colonycord.py (numbers and rules for the pen), the beads and trades: colonybead_moves.py, smoke, hits, marks: colonyfx_moves.py
# marks in every frame: root where the cord of the first in line leaves him, back where the cord of the sleeping ones does. walk 1.1, run 2.0 px a tick
# down and up are drawn new after the picked right ones; up after driftback.py
from game import *
import body_colony, colony, colony3
from body_colony import HANG, push, away
TAU = math.tau; IDLE = 56; ROUND = 12; WALK, RUN = 2.2, 4.0
ROOT_, BACK_ = colony.ROOTS['drift']
class Him_(Alien):
    clock = None                                     # life 0 to 1 of a round (his seams, his arms, his breath); None: as the stage's clock goes, a round in 56 frames
    def live(s):
        t = s.c.t; k = s.clock if s.clock is not None else t / IDLE; s.c.t = k % 1 * TAU / .09
        try: p = super().live()
        finally: s.c.t = t
        p.i = int(k * 8 + 1e-6) % 8; return p
    def draw(s, sc): f, s.flash = s.flash, 0; super().draw(sc); s.flash = f
def make(c, x, y, level, f): return Him_(c, x, y, 'drift', level, f)
def way(me): return dict(right=(1, 0), down=(0, 1), up=(0, -1))[me.dir]
def marks(me):                                       # they go as far as his flesh there goes with him
    p = me.live(); go = push(p, me.side_); r = me.side_ == 'right'; o = {}
    for n, (x, u) in (('root', ROOT_), ('back', BACK_)):
        x = x if n == 'root' else -x; x = x if r else abs(x) - 1; dx, dy = go(-u); o[n] = round(x + dx), round(-u + dy - (away(p) * .6 if me.side_ == 'up' else 0) - me.lift)
    return o
def rolled(script, level, f, warm=0, **k): return film(make, script, level, f, his, marks, warm, **k)
def calm(me, n): me.p = me.rest; me.calm = True; yield from wait(n)
def acted(script, level, f, **k):                    # from the first frame of idle back to it; his life stands still, no pose is there twice for it
    def s(me): yield from calm(me, IDLE * 2); me.clock = 0; me.p = me.rest; yield from script(me)
    return rolled(s, level, f, IDLE * 2, **k)
def ending(me, n=22):                                # until the springs are at rest: tight merges what stands
    me.p = me.rest; me.calm = False; still = 0
    for i in range(n): me.calm = True; me.clock = 0; yield
def paced(me, run, n, i0=0, ease=0):
    long = 34 if run else 24; dx, dy = way(me); v = RUN if run else WALK
    for i in range(i0, i0 + n):
        me.calm = False; k = min(1, (i - i0 + 1) / ease) if ease else 1; me.clock = i / ROUND; me.p = Pose(**scene.GAIT['drift'](me, i, i * long / ROUND, k, run)); me.x += dx * v * k; me.y += dy * v * k; yield
import scene
def gait(level, f, run): w = ROUND * 8; return rolled(lambda me: paced(me, run, w + ROUND + 1), level, f, w, go=False)[:ROUND]
def run_in(me): yield from paced(me, True, 6, ROUND - 6, ease=6)
def halt(level, f):                                  # the float swells and holds him, what hangs swings on past
    def s(me):
        yield from paced(me, True, ROUND * 8 + 1); dx, dy = way(me)
        for i in range(7): me.calm = False; me.clock = 0; e = math.exp(-i * .5); me.x += dx * 2.6 * e * (i < 5); me.y += dy * 2.6 * e * (i < 5); me.p = P(sink=2.2 * math.sin((i + 1) / 7 * math.pi), lean=-.22 * math.sin((i + 1) / 7 * math.pi), hang=dict(all=dict(turn=9 * e, puff=.8 * math.sin((i + 1) / 7 * math.pi)))); yield
        yield from ending(me, 14)
    return rolled(s, level, f, ROUND * 8 + 1)
def dash(me):
    for _ in scene.LEAP['drift'](me, 56, way(me)): me.calm = False; yield
    yield from ending(me)
def hurt(me):                                        # back along his way, whichever that is
    x, y = me.x, me.y; dx, dy = way(me)
    for _ in me.struck(-1, 10):
        me.calm = False; d = (x - me.x) * me.f
        if dy: me.x, me.y = x, y - dy * d
        yield
        me.x = x - d * me.f
    me.x, me.y = x - 7 * dx, y - 7 * dy; yield from ending(me)
def take(me):                                        # he walks over a part: he dips to it as it swims up
    me.calm = True
    for h in (16, 15, 15.5, 17): me.led_ = dict(high=h); yield
    yield from ending(me, 12)
SWING = [(-8, 6), (-34, 14), (-42, 15), (-38, 13), (-28, 10), (-14, 5), (4, 1)]
def wound(big): return [(20, -7), (26, -9), (24, -8)] if not big else [(8 + 3 * i, -8) for i in range(9)]
ARMS = dict(down=(P(sink=1, near=(-13, -15), far=(13, -15)), P(near=(-9, 0), far=(9, 0)), P(near=(-9, -4), far=(9, -4))),
            up=(P(sink=2, near=(17, -7), far=(-17, -7)), P(near=(20, -31), far=(-20, -31)), P(near=(19, -14), far=(-19, -14))))
def thrown(me, big=False):                           # body_ of colony.py; from the front and from behind both arms go with what he lets go (driftback.py thrown)
    W = wound(big); claw = me.level > 1; side = me.side_; me.calm = False
    if side != 'right': low, out_, soft_ = ARMS[side]; h0 = P(**HANG) if side == 'up' else P(near=(-9, -4), far=(9, -4))
    for i, (a, tl) in enumerate(W + SWING):
        j = i - len(W); a *= .55 if side == 'down' and j >= 0 else 1; me.led_ = dict(ang=a * (1.25 if big and j >= 0 else 1), tilt=tl if side == 'right' else 0, high=16.5 if j < 0 else 18 if side != 'up' else 19)
        if side == 'right': me.p = P(near=(2, -14) if j < 0 else (14, -15) if j < 4 else (9, -10), far=None) if claw and j < 5 else P()
        else: me.p = h0.mix(low, min(1, (i + 1) / 3)) if j < 0 else low.mix(out_, min(1, (j + 1) / 2)) if j < 4 else out_.mix(soft_, (j - 3) / 3)
        yield
    if side != 'right': yield from me.play(Key(h0, 5, how='both'))
    yield from ending(me)
def heavy(me): yield from thrown(me, True)
PACE = lambda l, i: (7, 5, 2 + i % 2)[l - 1]; BEADS = colony.N
def lead(me, a, tilt, high): me.calm = False; me.led_ = dict(ang=a, tilt=tilt if me.side_ == 'right' else 0, high=high)
def held_arms(me, k):                                # from the front and from behind his arms come up with every one that wakes, as the bow of a wave
    if me.side_ != 'right': low = ARMS[me.side_][0]; me.p = (P(**HANG) if me.side_ == 'up' else P(near=(-9, -4), far=(9, -4))).mix(low, k)
def wake(me):                                        # heavy held: a bead wakes on every stage
    n = BEADS[me.level]
    for i in range(n):
        for j in range(PACE(me.level, i)): lead(me, 6 + 2.6 * i, -6, 18 - .2 * i); held_arms(me, min(1, (i + (j + 1) / PACE(me.level, i)) / n)); yield
def held(level, f):                                  # all are awake, he waits: only the arms and the seams live
    def s(me):
        for i in range(IDLE * 3 + 1): me.clock = i / IDLE; lead(me, 26, -8, 16); held_arms(me, 1); yield
    return rolled(s, level, f, IDLE * 2)[:IDLE]
def line(me):                                        # let go
    n = BEADS[me.level]
    for i in range(12): lead(me, 6 + 2.6 * (n - 1), -6, 18 - .2 * n); held_arms(me, 1); me.cut = True; yield
    me.cut = False
    for j in range(6): lead(me, 26, -8, 16); held_arms(me, 1); yield
    yield from thrown(me)
NAMES = ('idle', 'walk', 'run_in', 'run', 'halt', 'dash', 'hurt', 'take', 'light', 'heavy', 'wake', 'held', 'line')
def trimmed(fr):                                     # what stands at the end once is enough
    while len(fr) > 2 and fr[-1].L == fr[-2].L and fr[-1].marks == fr[-2].marks: fr.pop()
    return fr
def moves(name, f, level):
    if name == 'idle': return rolled(lambda me: calm(me, IDLE * 4), level, f, IDLE * 2)[:IDLE]
    if name in ('walk', 'run'): return gait(level, f, name == 'run')
    if name in ('halt', 'held'): return globals()[name](level, f)
    if name == 'dash': return trimmed(acted(dash, level, f, lift=True))
    fr = acted(thrown if name == 'light' else globals()[name], level, f, go=name != 'run_in')
    if name == 'line': fr = fr[12:]
    if name in ('light', 'heavy', 'line'): fr[dict(light=3, heavy=9, line=9)[name]].hit = 'throw'
    if name == 'wake':
        i = 0
        for k in range(BEADS[level]): fr[i].hit = 'stage'; i += PACE(level, k)
        return fr
    return fr if name == 'run_in' else trimmed(fr)
