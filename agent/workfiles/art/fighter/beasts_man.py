# beasts_man.py: the man who paints with his limbs: bare arms, ink to the shoulder, his stances and what the ink does on him
from beasts_four import *
import man as kit
HANDS.update(beak=('oo...\nsooo.\n.ouou\n..uuk\n...u.', 'uu...\nouuu.\n.uwuw\n..wwk\n...w.'), claws=('.oo.o\nsoook\noooo.\nsoouk\n.uoo.\n...uo', '.uu.u\nouuuk\nuuuu.\nouuwk\n.wuu.\n...wu'),
    spear=('.oo....\nsoooooo\noouuuu.\n.u.....', '.uu....\nouuuuuu\nuuwwww.\n.w.....'), sickle=('.ooo.\nsooooo\noou.ku\n.u..u.', '.uuu.\nouuuuu\nuuw.kw\n.w..w.'))
class Painter(Man):
    REACH = 19, 22
    def __init__(s, level, p, gear=None, chains=None):
        was = kit.ARM, kit.LEG; kit.ARM, kit.LEG = s.REACH
        try: super().__init__(level, p, gear or BARE, chains)
        finally: kit.ARM, kit.LEG = was
    def limb(s, n):                                 # skin; on it the ink
        L = s.level; A, E, H = s.shoulder[n], s.elbow[n], s.handat[n]; q = {}; at = lambda t: (A[0] + (E[0] - A[0]) * t, A[1] + (E[1] - A[1]) * t) if t < 1 else (E[0] + (H[0] - E[0]) * (t - 1), E[1] + (H[1] - E[1]) * (t - 1))
        skin = ('soou', 'ouu')[n]; bone(q, A, E, 4.2, 4, skin); bone(q, E, H, 3.6, 3, skin); lay = lambda a, b, w0, w1, c: bone(w, at(a), at(b), w0, w1, c)
        w = {}
        t = getattr(s.gear, 't', 0) + n * 17; go = lambda every: 1.8 - (t % every) / every * 1.8      # the ink never stands still on him: it climbs from the wrist to the shoulder
        for i in range(0, 58) if L == 1 else (): a = .1 + i / 32; (x, y), (X, Y) = at(a), at(a + .03); d = math.dist((x, y), (X, Y)) or 1; o = 1.7 * math.sin(a * 6.6 + t * .07); w[round(x - (Y - y) / d * o), round(y + (X - x) / d * o)] = 'n'      # 1: one thin line round the arm
        if L == 2: lay(1.0, 1.9, 4.8, 3.6, 'nkk' if not n else 'k'); lay(.92 + .06 * math.sin(t * .09), 1.1, 3, 4.6, 'k'); r = 1.1 + (go(40) / 1.8) * .55; lay(r, r + .22, 1.6, 1.4, 'r')      # 2: black to the elbow, red climbs in it
        if L == 3:                                  # 3: black to the shoulder, the paper cut across it, the cuts climb
            w.update({p: 'k' for p in q})
            for j in range(2): a = (go(66) + j * .9 + .35) % 1.8 + .05; (x, y), (X, Y) = at(a), at(a + .1); d = math.dist((x, y), (X, Y)) or 1; u, v = -(Y - y) / d, (X - x) / d; bone(w, (x - u * 2, y - v * 2), (X + u * 2, Y + v * 2), .7, .7, 'W')
        q.update({k: c for k, c in w.items() if k in q}); out = ink(q); h = {}; stamp(HANDS[s.p.hands[n]][n], H, s.arm_ang[n], h); out.update(ink(h)); return out
class Bare(Gear): sleeve = ('soou', 'ouu')
BARE = Bare()
def S_(**k): return Pose(**{**dict(sink=-7, feet=((-9, 0), (8, 0)), knee=(-.4, -.6)), **k})
S = dict(
    stand=S_(sink=-10, lean=-.02, near=(-13, -4), far=(16, -5), knee=(-.3, -.4), elbow=(1, -1), feet=((-8, 0), (6, 0)), hands='fist'),      # tall, both fists low, elbows out; nothing stands off him
    snake=S_(lean=.04, sink=-6, feet=((-12, 0), (8, 0)), far=(21, -13), near=(-13, -7), elbow=(-1, .4), hands=('palm', 'spear')),
    crane=S_(view='down', sink=-9, feet=((-4, 0), (5, 0)), far=(18, -19), near=(-18, -11), elbow=(-.5, .7), hands='beak', front=(1, 1, 1, 1)),
    tiger=S_(lean=.12, sink=-6, feet=((-13, 0), (9, 0)), far=(17, -19), near=(17, -5), elbow=(.6, 1), hands='claws'),
    mantis=S_(lean=-.04, sink=-7, feet=((-10, 0), (7, -1)), far=(18, -18), near=(15, -6), elbow=(1, 1), hands='sickle'))
def from_(q, l, *strokes, grow=1, gone=0):          # strokes laid from a point of him
    px = {}; [px.update(k.at(*q).draw(l, grow, gone)) for k in strokes]; return px
S.update(
    thrust=S_(lean=.34, sink=-4, feet=((-17, 0), (9, 0)), near=(21, -13), far=(-10, -14), elbow=(.4, -1), hands=('spear', 'beak')),
    hop=S_(lean=-.02, sink=-8, feet=((-5, 1), (8, -9)), near=(17, -25), far=(-14, -17), elbow=(1, -.6), knee=(-.6, -1), hands='beak'),
    rake=S_(lean=.3, sink=-5, feet=((-15, 0), (10, 0)), far=(18, -12), near=(18, -2), elbow=(.8, 1), hands='claws'),
    pull=S_(lean=-.06, sink=-5, feet=((-13, 0), (8, 0)), far=(17, -15), near=(-13, -12), elbow=(1, -.6), hands=('sickle', 'sickle')),
    let=S_(lean=.2, sink=-7, feet=((-13, 0), (8, 0)), far=(20, -13), near=(17, -6), elbow=(.6, 1), hands='palm'),
    ready=S_(lean=.04, far=(18, -15), near=(-15, -9), elbow=(-.6, .8), hands=('claws', 'beak')),
    out=S_(view='down', sink=-7, feet=((-10, 0), (10, 0)), far=(19, -17), near=(-19, -17), elbow=(-.4, .4), hands='palm', front=(1, 1, 1, 1)),
    jaws=S_(lean=.26, sink=-5, feet=((-16, 0), (9, 0)), far=(18, -20), near=(19, -4), elbow=(-.7, 1), hands='spear'),
    stoop=S_(view='right', lean=-.12, sink=-9, feet=((-3, -7), (15, 2)), far=(12, -25), near=(-17, -21), elbow=(-.5, .5), knee=(-1, -.3), hands='beak'),
    tear=S_(view='down', lean=.1, sink=-6, feet=((-13, 0), (11, 0)), far=(18, -21), near=(-17, -2), elbow=(-.5, .5), hands='claws', front=(1, 1, 1, 1)),
    shear=S_(lean=.18, sink=-6, feet=((-13, 0), (9, 0)), far=(18, -21), near=(18, -3), elbow=(-.8, 1), hands='sickle'),
    loom=S_(lean=.16, sink=-6, feet=((-13, 0), (9, 0)), far=(18, -20), near=(19, -8), elbow=(.6, 1), hands='claws'))
CLAW = [Stroke((-1, -5, 4.6), (5, -7, 5), (10, -4, 1.6), seed=1, dry=1, split=0), Stroke((1, 0, 4.6), (7, 1, 5), (12, 5, 1.6), seed=2, dry=1, split=0), Stroke((-2, 4, 4.4), (3, 8, 4.6), (6, 13, 1.6), seed=3, dry=1, split=0)]     # three short thick rakes a hand
HOOK = Stroke((-9, 2, 7), (-3, -5, 6.4), (0, -15, 5), (4, -20, 6.4), (12, -17, 4.6), (17, -9, 2), seed=6, dry=.7, split=.3, cuts=((.36, 2.4, 1, .7), (.5, 2.4, 1, .7)))      # it sets down thick, bends like an elbow, dries out split
QUILL = [Stroke((0, 0, 3.4), (n * .35, n * .5, 5), (n * .5, n, 4.4), seed=n, dry=.55, split=.45, hairs=1.6, part=1) for n in (9, 12, 15, 18)]
DROP = ('..#\n.#.\n.##\n##.\n##.', '.#\n##\n##', '.#\n#.')
def drops(l, at, *q): px = {}; [px.update(dab(DROP[n], at[0] + x, at[1] + y, l)) for n, x, y in q]; return px      # ink that climbs: the point is up
def worn(l, k, m):                                  # what the ink does on him at rest: (behind him, before him)
    A, B = m.handat; a, b = m.shoulder; u, o = {}, {}
    if k == 'stand':
        pass
    if k == 'snake':
        pass
        x, y = B; o.update(Stroke((x - 2, y - 4, 7), (x + 5, y - 5, 6), (x + 12, y - 2, 2.4), seed=8, dry=1, split=0).draw(l)); o.update(Stroke((x, y + 2, 3.6), (x + 5, y + 4, 3), (x + 9, y + 8, 1.6), seed=2, dry=1, split=0).draw(l)); o.update(dab('....r\nrrrr.\n....r', x + 7, y + 3, l))
    if k == 'crane':
        for n, H in ((1, B), (0, A)):
            f = 1 if n else -1; E = m.elbow[n]; P = [((E[0] + m.shoulder[n][0]) / 2, (E[1] + m.shoulder[n][1]) / 2), E, ((E[0] + H[0]) / 2, (E[1] + H[1]) / 2), H]
            for j, (q, r) in enumerate(zip(P, QUILL)): u.update(from_((q[0], q[1] + 1), l, r.at(0, 0, 1 if n else .85, (8 - j * 17) * (1 if n else 1), f < 0)))
        h = m.head; o.update(Stroke((h[0] + 5, h[1] - 6, 4.6), (h[0] + 11, h[1] - 5, 3.4), (h[0] + 17, h[1] - 2, 2.2), (h[0] + 23, h[1] + 3, 1.2), seed=2, dry=1, split=0).draw(l)); u.update(Stroke((h[0] - 2, h[1] - 8, 3), (h[0] - 9, h[1] - 13, 3), (h[0] - 17, h[1] - 13, 2), seed=3, dry=.4, split=.4, red=True).draw(l))      # the beak's stroke, the crown
    if k == 'tiger': o.update(from_(B, l, *CLAW)); o.update(from_(A, l, *CLAW))
    if k == 'mantis': u.update(from_(B, l, HOOK.at(3, 0))); o.update(from_(A, l, HOOK.at(3, 1, .8))); h = m.crown; [u.update(Stroke((h[0] + 1, h[1] + 3, 1.6), (h[0] + x, h[1] - 7, 1.4), (h[0] + x + 9, h[1] - 9, 1.2), seed=2, dry=1, split=0).draw(l)) for x in (1, 7)]      # two hooks, two feelers
    return u, o
def wing(at, to, l=2, up=1):                        # the crane's wing, out of his shoulder: first the long edge, then the inner feathers, then the outer ones that turn toward the tip; the tip lies on to
    (x, y), (X, Y) = at, to; w, h = X - x, Y - y; W_ = abs(w) / 55; E = [(x, y, 6), (x + w * .16, y + h * .1 - 15 * up * W_, 8), (x + w * .36, y + h * .25 - 25 * up * W_, 7.4), (x + w * .66, y + h * .55 - 18 * up * W_, 6), (X, Y, 2)]; S_, _ = way(E); e = lambda t: S_[int(t * (len(S_) - 1))][:2]
    def q(t, a, n, b): (u, v), c, d = e(t), math.cos(math.radians(a)), math.sin(math.radians(a)); n, c = n * W_, c * (1 if w > 0 else -1); return K((u, v, 5), (u + c * n * .5, v + d * n * .5, b), (u + c * n * .8, v + d * n * .8, b * .62), (u + c * n, v + d * n, 1), seed=int(t * 40), run=0)
    F = [(.1, 128, 15), (.19, 120, 22), (.28, 111, 28), (.38, 101, 32), (.48, 91, 33), (.58, 80, 31), (.68, 68, 27), (.79, 55, 21)]; F = [q(t, a, n, 9.4) for t, a, n in F]
    return [[K(*E, seed=4)], F[:4], F[4:]]
def K(*pts, **k): return Stroke(*pts, **{**dict(seed=4, dry=1, split=0), **k})
