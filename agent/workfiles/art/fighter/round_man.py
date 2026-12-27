# round_man.py: the round hands' own body: tall, legs planted wide in wide trousers, both palms open; what he wears; the poses S
from scene import *
import man as kit
WEAR = {1: ('sou', 'uuw'), 2: ('ybbn', 'bnn'), 3: ('pnk', 'pkk')}
HANDS['open'] = ('..oo\n.soo\n.soo\n.sou\nosou\noouu\n.ou.', '..uo\n.ouu\n.ouu\n.ouw\nuouw\nuuww\n.uw.')      # flat, fingers up, thumb to him: a hand that says halt
class Round(Man):
    REACH = 18, 21
    def __init__(s, level, p, gear=None, chains=None):
        was = kit.ARM, kit.LEG; kit.ARM, kit.LEG = s.REACH
        try: super().__init__(level, p, gear, chains)
        finally: kit.ARM, kit.LEG = was
    def limb(s, n):                                 # blue sleeve, the forearm wound (chalked cloth, a wet cuff, black rag), an open hand
        L = s.level; q = {}; A, E, H = s.shoulder[n], s.elbow[n], s.handat[n]; bone(q, A, E, 4.2, 4.2, ('ybbn', 'bnn')[n]); at = lambda t: (E[0] + (H[0] - E[0]) * t, E[1] + (H[1] - E[1]) * t); bone(q, E, H, 3, 3, ('oou', 'uuw')[n])
        w = {}; bone(w, at(-.1), at((.55, .5, .8)[L - 1]), 4.2, (3.6, 5, 4)[L - 1], WEAR[L][n]); q.update(w)
        if L == 2: bone(q, at(.48), at(.56), 5.4, 5.4, 'WWy' if n == 0 else 'yyb')
        if L == 3: bone(q, at(.7), at(.78), 4, 4, 'or' if n == 0 else 'rw')
        out = ink(q); h = {}
        if L == 3: d = -1 if s.p.view != 'left' else 1; out = {**ink(cloth([E, (E[0] + 3 * d, E[1] + 4), (E[0] + 7 * d, E[1] + 5)], 2.4, 1, 'nk')), **out}
        a = s.arm_ang[n]; k = s.p.hands[n]; stamp(HANDS[k][n], (H[0], H[1] - 2) if k == 'open' else H, a if k != 'open' else max(-25, min(25, a)) if abs(a) < 90 else 0, h)
        if k == 'open' and abs(a) >= 90: h = {(round(2 * H[0]) - x, y): c for (x, y), c in h.items()}
        out.update(ink(h)); return out
    def leg(s, n):                                  # wide red cloth to the middle of the shin, bound below it
        F, K, H = s.footat[n], s.kneeat[n], s.hip[n]; up = F[1] < -2.5 or s.p.roll; a = s.leg_ang[n]; T = F if up else (F[0], F[1] - 2); at = lambda t: (K[0] + (T[0] - K[0]) * t, K[1] + (T[1] - K[1]) * t)
        q = {}; bone(q, at(.4), T, 3.4, 3.2, ('ybbn', 'bnn')[n]); out = ink(q); q = {}; tr = ('orrrw', 'rrww')[n]; bone(q, H, K, 5, 5.4, tr); bone(q, K, at(.62), 5.4, 6.2, tr); out.update(ink(q)); b = {}
        if up and not 50 < a < 125: stamp('.bb\nybn\nybn\nybn\nbnn' if not n else '.nn\nbnn\nbnn\nbnn\nnnn', F, a, b)
        else: x, y = round(F[0]), round(F[1]); b.update({(x + i, y - 2 + j): c for j, r in enumerate(('.bbn..', 'ybbbn.', 'nnnnnn') if not n else ('.bnn..', 'bnnnn.', 'nnnnnn')) for i, c in enumerate(r, -2) if c != '.'})
        out.update(ink(b)); return out
def S_(**k): return Pose(**{**dict(sink=-9, feet=((-11, 0), (9, 0)), knee=(-.3, -.5), hands='open'), **k})
S = dict(
    stand=S_(far=(19, -13), near=(12, -5), elbow=(1, 1)),
    turned=S_(far=(18, -8), near=(-18, -12), elbow=(-.6, .5), view='down', front=(1, 1, 1, 1)),
    push=S_(lean=.24, sink=-8, far=(-17, -14), near=(21, -12), feet=((-14, 0), (9, 0)), elbow=(1, -1), view='down', front=(1, 0, 1, 0), hands=('open', 'palm')),
    shove=S_(lean=.34, sink=-6, near=(20, -1), far=(22, -8), feet=((-19, 0), (11, 0)), elbow=(1, -1), knee=(-.2, -1)),
    back=S_(lean=.1, far=(20, -14), near=(-13, -6), feet=((-12, 0), (9, 0))),
    lay=S_(lean=.02, sink=-9, near=(20, -9), far=(-14, -3), feet=((-10, 0), (9, 0))),
    lead=S_(lean=-.06, near=(-18, -8), far=(14, -14), view='down', front=(1, 1, 1, 1)),
    down=S_(lean=.16, sink=-7, near=(17, 0), far=(-15, -12), feet=((-13, 0), (9, 0)), hands=('palm', 'open')),
    inch=S_(lean=.14, sink=-8, near=(18, -9), far=(-10, -8), feet=((-15, 0), (9, 0)), hands=('open', 'fist')),
    draw=S_(lean=-.1, sink=-6, near=(3, -5), far=(10, -8), feet=((-7, 0), (15, 0)), elbow=(1, 1), knee=(-1, -.2)),
    # the turning: which way his palms and eyes go with what runs on the band. the feet never leave their places
    right=S_(far=(19, -13), near=(12, -5), elbow=(1, 1)),
    front=S_(far=(17, -10), near=(-14, -3), elbow=(-.6, .6), view='down', front=(1, 1, 1, 1)),
    left=S_(near=(-19, -13), far=(-12, -5), elbow=(-1, -1), view='left'),
    behind=S_(near=(-17, -14), far=(18, -16), elbow=(-.6, .6), view='up', front=(0, 0, 0, 0)),
    wide=S_(sink=-6, near=(-20, -10), far=(20, -10), elbow=(-.5, .5), view='down', front=(1, 1, 1, 1), feet=((-14, 0), (12, 0))),
    low=S_(lean=.34, sink=-3, near=(20, 0), far=(-15, -12), feet=((-17, 0), (10, 0)), elbow=(.4, 1), knee=(-.2, -1), hands=('palm', 'open')),
    rise=S_(lean=.2, sink=-9, near=(19, -13), far=(-10, -7), feet=((-12, 0), (8, 0)), elbow=(.6, 1), hands=('palm', 'open')),
    cross=S_(lean=.2, sink=-8, near=(-14, -6), far=(21, -10), feet=((-14, 0), (9, 0)), elbow=(1, .4)),
    out=S_(lean=.2, sink=-6, near=(20, -3), far=(-16, -14), feet=((-17, 0), (9, 0)), elbow=(1, -1), view='up', front=(1, 0, 1, 0), hands=('palm', 'open')),
)
