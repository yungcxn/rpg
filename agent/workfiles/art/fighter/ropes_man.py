# ropes_man.py: the pit fighter: tall on long legs, one shoulder bare, an elbow pad, forearms wound; the posts he has left stand on his back
# (one goes with every post he rams in, so the count is seen on him); the poses S
from scene import *
import man as kit
from ropes_line import post, wound, line, hang, rag
SKIN = ('soou', 'uuw'); HANDS['edge'] = ('.ooo..\nsooooo\nouuuu.', '.uuu..\nouuuuu\nuwwww.')      # the open hand laid flat, for the chop
HANDS['half'] = ('.oo..\nsooou\nsou.u\n.ouu.', '.uu..\nouuuw\nouw.w\n.uww.')      # half closed, the palm up: come here
class Corner(Gear):
    """left: how many posts are still on his back (None: all of the level: 2, 3, 4)"""
    thigh = ('orrrw', 'rww'); shin = ('ybbn', 'bnn')
    def __init__(s, level, left=None, bundle=True): s.level, s.left, s.bundle = level, level + 1 if left is None else left, bundle
    PILE = {1: ((0, 28), (4, 22)), 2: ((0, 22), (4.4, 28), (8.8, 20)), 3: ((0, 25), (3.2, 31), (6.6, 19), (9.6, 26))}      # how far behind, length: uneven heads, one bundle, all one way
    def under(s, m):                                 # his cloth first, then the bundle on his back, wound by the line
        out = ink(m.rags) if m.rags else {}
        if not s.left or m.p.roll: return out
        w = -1 if m.p.view == 'left' else 1; k = m.p.lean; a = math.radians(24 + getattr(s, 'tilt', 0)); u = (-(math.sin(a) - k * .7) * w, -math.cos(a)); v = (-math.cos(a) * w, math.sin(a) * .6); f = m.tf((-4 * w, -7)); at = lambda h, o: (f[0] + u[0] * h + v[0] * o, f[1] + u[1] * h + v[1] * o)
        for i, (o, l) in reversed(list(enumerate(s.PILE[s.level][:s.left]))): out.update(post(s.level, at(0, o), at(l, o + (l * (.0, .05, .3, .12)[i] if s.level == 3 else 0)), seed=i + 1, root=False, tie=False, thin=True, bent=4 if s.level == 3 and i == 1 else 0))
        wide = s.PILE[s.level][s.left - 1][0] + 2.6; e = at(12.5, wide); out.update(line(s.level, [e, (e[0] - 2 * w, e[1] + 4), (e[0] - 1 * w, e[1] + 8)], seed=2, cold=True)); out.update(line(s.level, [at(14.4, -2.6), at(12.6, wide)], seed=3, cold=True))
        if s.level == 2: out.update(rag((e[0] - 1.4 * w, e[1] + 6), 6, -.3 * w, 1))
        return out
class Pit(Man):
    REACH = 18, 19
    def __init__(s, level, p, gear=None, chains=None):      # his cloth lies under the bundle, so the kit is given none
        was = kit.ARM, kit.LEG; kit.ARM, kit.LEG = s.REACH; s.rags = {}
        if chains: [s.rags.update(cloth(c)) for c in chains]
        elif not p.roll: s.rags = move(tails(level, p.i % 8), p.head[0] + 10 * p.lean, p.head[1] + p.sink)
        try: super().__init__(level, p, gear, [[KNOT]])
        finally: kit.ARM, kit.LEG = was
    def limb(s, n):
        L = s.level; q = {}; S0, E, H = s.shoulder[n], s.elbow[n], s.handat[n]; back = s.p.view in ('up',)
        bone(q, S0, E, 4.2, 3.6, SKIN[0] if n == 0 else 'bnn'); out = ink(q); q = {}; bone(q, E, H, 3.4, 3.2, ('oou', 'uuw')[n]); out.update(ink(q)); out.update(ink(wound(L, E, H, n)))
        pad = {}; at = lambda d: (E[0] + (H[0] - E[0]) * d, E[1] + (H[1] - E[1]) * d)
        if n == 0: bone(pad, (E[0] + (S0[0] - E[0]) * .22, E[1] + (S0[1] - E[1]) * .22), at(.2), 4.2, 4.2, {1: 'ybn', 2: 'rrw', 3: 'pnk'}[L]); out.update(ink(pad))
        h = {}; stamp(HANDS[s.p.hands[n]][n], H, s.arm_ang[n], h); out.update(ink(h)); return out
    def leg(s, n):
        g = s.gear; q = {}; F, K, H = s.footat[n], s.kneeat[n], s.hip[n]; up = s.p.roll or F[1] < -2.5; a = s.leg_ang[n]; A = F if up else (F[0] - .5, F[1] - 2)
        bone(q, H, K, 5, 4.4, g.thigh[n]); out = ink(q); q = {}; bone(q, K, A, 4, 3.6, g.shin[n]); out.update({k: v for k, v in ink(q).items() if v != 'k' or k not in out}); b = {}
        lace = {}; [bone(lace, (K[0] + (A[0] - K[0]) * t, K[1] + (A[1] - K[1]) * t), (K[0] + (A[0] - K[0]) * (t + .06), K[1] + (A[1] - K[1]) * (t + .06)), 3, 3, {1: 'yb', 2: 'rw', 3: 'rw'}[s.level]) for t in (.12,)]
        out.update({k: v for k, v in lace.items() if out.get(k, 'k') != 'k'})
        if up and not 50 < a < 125: stamp('.bb\nyWb\nybn\nybn\n.bn\nybn\n.nn' if not n else '.nn\nbyn\nbnn\nbnn\n.nn\nbnn\n.nn', F, a, b)
        else: x, y = round(F[0]), round(F[1]); b.update({(x + i, y - 2 + j): c for j, r in enumerate(('ybbn..', 'ybbbn.', 'nnnnnn') if not n else ('bnnn..', 'bnnnn.', 'nnnnnn')) for i, c in enumerate(r, -2) if c != '.'})
        out.update(ink(b)); return out
    def sole(s, n): a = math.radians(s.leg_ang[n]); return s.footat[n][0] + 2 * math.cos(a), s.footat[n][1] + 2 * math.sin(a)
def S_(**k): return Pose(**{**dict(sink=-8, feet=((-9, 0), (7, 0)), knee=(-.3, -.6)), **k})
C = 'claw'
S = dict(
    stand=S_(near=(-9, -4), far=(13, -15), hands=('fist', 'half'), elbow=(1, 1)),                       # come here: the open hand out ahead at the height of his shoulder
    chopup=S_(lean=-.1, near=(-7, -25), far=(12, -10), hands=('edge', 'fist'), front=(0, 0, 1, 0)), chop=S_(lean=.28, sink=-7, near=(17, -10), far=(-5, -8), hands=('edge', 'fist'), feet=((-11, 0), (8, 0))),
    back=S_(lean=.12, sink=-7, view='down', near=(-10, -8), far=(20, -13), hands=('fist', 'edge'), feet=((-9, 0), (9, 0)), front=(0, 1, 1, 1)),
    boot=S_(lean=-.28, sink=-8, near=(-13, -13), far=(3, -10), feet=((18, -16), (-3, 0)), knee=(-1, 0), front=(1, 0, 1, 1)),
    arm=S_(lean=.2, sink=-7, near=(20, -13), far=(-10, -9), hands=('fist', 'fist'), elbow=(-.4, 1), feet=((-11, 0), (9, 0))),
    raise_=S_(lean=-.12, sink=-10, near=(1, -33), far=(9, -33), feet=((-8, 0), (8, 0)), front=(0, 0, 1, 0)), ram=S_(lean=.24, sink=-6, near=(15, -21), far=(18, -22), feet=((-12, 0), (7, 0)), knee=(-.3, -1), elbow=(-1, -1), head=(-1, 1)),
    loaded=S_(lean=.10, sink=-7, near=(-13, -10), far=(-4, -6), feet=((-13, 0), (12, 0)), knee=(-.6, -.6), front=(1, 0, 1, 0), head=(2, -1)),     # he pulls the line like an archer: note 6
    shot=S_(lean=.62, sink=-7, near=(22, -2), far=(-9, -14), elbow=(-1, 1), feet=((-15, -9), (-9, -3)), knee=(-.3, -.8)),
    hold=S_(lean=0, near=(17, -11), far=(18, -16), hands=(C, C)), knee=S_(lean=-.12, sink=-9, near=(15, -20), far=(17, -23), hands=(C, C), feet=((9, -8), (-3, 0)), knee=(-1.9, 0), front=(1, 0, 1, 1)),
    hip=S_(lean=.3, sink=-7, view='down', near=(16, -12), far=(17, -5), hands=(C, C), feet=((-11, 0), (8, 0)), front=(1, 1, 1, 1)),
    over=S_(lean=.18, sink=-8, near=(11, -27), far=(16, -23), hands=(C, C), feet=((-10, 0), (8, 0)), front=(0, 0, 1, 0)),
    lift=S_(lean=0, sink=-9, near=(-9, -24), far=(12, -24), hands=('palm', 'palm'), feet=((-9, 0), (9, 0)), front=(0, 0, 1, 1), view='down'),
    slam=S_(lean=.16, sink=-8, near=(14, -5), far=(16, -8), hands=('palm', 'palm'), feet=((-11, 0), (8, 0)), knee=(-.3, -.6), elbow=(0, 0)),
    ride=S_(lean=-.06, sink=-9, near=(12, -17), far=(15, -20), hands=(C, C), feet=((9, -6), (-5, 0)), knee=(-1.9, -.2), front=(1, 0, 1, 0)),      # behind the big one, on his feet, a knee in its back
)
