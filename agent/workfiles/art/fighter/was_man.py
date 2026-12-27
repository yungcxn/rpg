# was_man.py: the man who is too quick to be there: tall on the balls of his feet, side on, rags on his ankles that still fly from the step
# that brought him, a bell in each that never rings. S the poses
from scene import *
import man as kit
HANDS['edge'] = ('ooo.\nsooo\n.ouu', 'uuu.\nouuu\n.uww'); FRONT['over'] = (1, 0, 1, 0); FRONT['open'] = (1, 1, 1, 1)      # edge: an open hand, its side ahead. over: his back to us, his face over the shoulder. open: his chest to us, his face ahead
_torso = kit.torso
def torso(level, view, i, bare):                     # over: the trunk of his back, the head as he looks ahead
    if view not in ('over', 'open'): return _torso(level, view, i, bare)
    return dict(_torso(level, 'up' if view == 'over' else 'down', i, bare)[0]), dict(_torso(level, 'right', i, bare)[1])
RAG = {1: ('su', 'uw'), 2: ('yb', 'bn'), 3: ('rw', 'wk')}
SHIN = {1: ('ssu', 'suu'), 2: ('Wyb', 'ybn'), 3: ('wkk', 'kkk')}
FLY = {1: ((-4, 0), (-8, 0), (-11, 2)), 2: ((-4, -1), (-8, -2), (-12, -1)), 3: ((-4, -1), (-8, -3), (-12, -3), (-16, -1))}
def spline(P, step=.5):                              # points close together on a smooth way through P
    out = []
    for j in range(len(P) - 1):
        p0, p1, p2, p3 = P[max(0, j - 1)], P[j], P[j + 1], P[min(len(P) - 1, j + 2)]; n = max(1, round(math.dist(p1, p2) / step))
        for i in range(n): t = i / n; out.append(tuple(.5 * (2 * p1[z] + (p2[z] - p0[z]) * t + (2 * p0[z] - 5 * p1[z] + 4 * p2[z] - p3[z]) * t * t + (3 * p1[z] - p0[z] - 3 * p2[z] + p3[z]) * t ** 3) for z in (0, 1)))
    return out + [P[-1]]
def strip(chain, w0, w1, tones, seed=0, folds=1):    # a flat band of cloth: lit on one face, dark on the other; at a fold it turns over and is a hair wide; its end torn slantwise
    S = spline(chain); N = len(S); px = {}; last = 0
    for i, (x, y) in enumerate(S):
        k = i / N; q = k * (folds + 1) + .12; near = abs(q - round(q)) if 0 < round(q) <= folds else 1; w = (w0 + (w1 - w0) * min(1, k * 2)) * (1 if near > .16 else .6); face = int(q) % 2; a, b = S[max(0, i - 2)], S[min(N - 1, i + 2)]; d = math.dist(a, b) or 1; u = (-(b[1] - a[1]) / d, (b[0] - a[0]) / d); u = u if u[1] >= 0 else (-u[0], -u[1])
        for j in range(-6, 7):
            o = j / 2
            if abs(o) > w / 2 or (N - i) * .5 < 3 * (.5 + o / w) + (1.4 if abs(o) < .6 else 0): continue
            px[round(x + u[0] * o), round(y + u[1] * o)] = tones[0] if (o < w * .1) == (face == 0) else tones[-1]
    return px
class Rags(Gear):
    """level, t the frame (they flutter), back: which way they fly (the way he came from), long: how far"""
    thigh = ('ybbn', 'bnn')
    def __init__(s, level, t=0, back=1, long=1.0, up=0): s.level, s.t, s.back, s.long, s.up = level, t, back, long, up; s.shin = SHIN[level]
    def fly(s, n):                                   # one band an ankle, the far one shorter
        w = FLY[s.level]; m = .72 if n else 1; yield [(0, 0)] + [(x * s.long * m * s.back, y * (1 + s.up) - n * (q + 1) * (.6, 1, 1.9)[s.level - 1] - .5 + math.sin(s.t * .42 + n * 2.6 - q * 1.2) * (.4 + q * .75)) for q, (x, y) in enumerate(w)]
class Quick(Man):
    LEG = 22; toe = True
    def __init__(s, level, p, gear=None, chains=None):
        was = kit.torso, kit.LEG; kit.torso, kit.LEG = torso, s.LEG
        try: super().__init__(level, p, gear or Rags(level), chains)
        finally: kit.torso, kit.LEG = was
    def leg(s, n):
        g = s.gear; q = {}; F, K, H = s.footat[n], s.kneeat[n], s.hip[n]; a = s.leg_ang[n]; up = s.p.roll or F[1] < -2.5; k = (F[0] - K[0], F[1] - K[1]); d = math.hypot(*k) or 1; u = (k[0] / d, k[1] / d)
        A = (F[0] - u[0] * 1.5, F[1] - u[1] * 1.5) if up else (F[0] - 1, F[1] - 3.5); bone(q, H, K, 4, 3.4, g.thigh[n]); bone(q, K, A, 3.6, 2.6, ('ybbn', 'bnn')[n]); m = (K[0] + (A[0] - K[0]) * .35, K[1] + (A[1] - K[1]) * .35); w = {}; bone(w, m, A, 3.4, 3, g.shin[n]); q.update(w); out = ink(q); b = {}
        if up and not 40 < a < 130: stamp('..rrw\n..rrw\n.rrrw\nrrrrw\nrrrww\n.rww.' if not n else '..rww\n..rww\n.rrww\nrrrww\nrrwww\n.www.', F, a, b)
        else: x, y = round(F[0]), round(F[1]); b.update({(x + i, y - 3 + j): c for j, r in enumerate(('rr...', '.rrr.', '..rrr') if not n else ('ww...', '.www.', '..www')) for i, c in enumerate(r, -2) if c != '.'})      # on the ball of his foot, the heel off the grass
        out.update(ink(b)); f = {}; T = (A[0] - 1, A[1] - 1)
        for w in g.fly(n): f = {**f, **{k: v for k, v in ink(strip([(T[0] + x, T[1] + y) for x, y in w], 1.5, (2.3, 2.6, 2.2)[s.level - 1], RAG[s.level][n], folds=1 if s.level < 3 else 2)).items() if v != 'k' or k not in f}}
        out = {**f, **out}; B = (round(A[0] - (u[0] * 5 + 2 if up else -1)), round(A[1] - (u[1] * 5 + 1 if up else 3)))
        if s.level > 1 or n == 0: out.update({(B[0] + i, B[1] + j): c for j, r in enumerate(('.kkk.', 'kssok', 'kskok', '.kkk.')) for i, c in enumerate(r) if c != '.'})      # the bell, its mouth stopped with a rag
        return out
def S_(**k): return Pose(**{**dict(sink=-11, hands='edge', feet=((-8, 0), (5, 0)), knee=(-.2, -.2), elbow=(0, 0)), **k})
BACK = dict(near=(-18, -7), far=(-15, 0))           # both arms straight out behind him: he has no guard, he will not be there
S = dict(
    stand=S_(lean=.03, **BACK), walk=S_(lean=.03, **BACK, feet=((6, 0), (-7, -1)), knee=(-.5, .4)),
    jab=S_(lean=.22, near=(-15, -11), far=(20, -9), feet=((-12, 0), (6, 0)), elbow=(0, .3)),
    hand=S_(view='over', lean=.1, near=(21, -11), far=(-9, -6), feet=((6, 0), (-9, 0)), elbow=(.3, 0)),
    heel=S_(view='left', lean=-.4, near=(-17, -8), far=(-14, -3), feet=((-2, 0), (23, -23)), knee=(0, -.3), front=(1, 0, 0, 1)),
    kick=S_(lean=-.3, near=(-15, -9), far=(-3, -13), feet=((18, -23), (-3, 0)), knee=(-.6, 0), front=(1, 0, 1, 0)),
    offer=S_(view='open', lean=-.06, near=(-16, -5), far=(14, -4), feet=((-5, 0), (5, 0))),
    drop=S_(view='left', lean=.1, near=(-14, -13), far=(-10, -17), feet=((3, 1), (-8, -9)), knee=(0, .8), front=(1, 0, 1, 0)),
    run=S_(lean=.28, near=(-17, -10), far=(-14, -3), feet=((11, -4), (-13, -6)), knee=(-.9, .9)))
