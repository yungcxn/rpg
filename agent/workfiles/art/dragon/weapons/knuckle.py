"""knuckle: the wyvern strikes with his arms (12-29): the wing's wrist he walks on is a fist. led(..) takes one arm off the ground: its wrist goes where a blow wants it, elbow between, the fingers stream behind it, half shut.
Clubbed, chapter sods (Two Clubs: Ground): bone has grown through both knuckles, he leans on them as he stands and walks. numbers of a Key: nk fk 0 .. 1 how far the near and the far arm are off the ground; ca cr, fa fr its wrist from the shoulder, degrees (0 ahead, 90 up) and px; fold 1 the skin is spread"""
import arena, him
from arena import *
from red import lay, mass, poly, mix
def pol(a, r): a = math.radians(a); return math.cos(a) * r, -math.sin(a) * r
SPAN = {1: .72, 2: .95, 3: 1.1}                     # a blow's px on his body
FINGERS = (23, 20, 16)
def led(a, deg, r, k, me, side, near, fold=0., trail=None):
    """arm a of the rig: its wrist to deg, r px from the shoulder; trail: where the first finger points, else behind the wrist"""
    if k <= .01: return
    z = SPAN[me.body]; o = 1 if side else a.s; sh = a.sh[0] * o, a.sh[1]; low = me.m['lift'] - 2; W = pol(deg, r * z); W = sh[0] + W[0], min(low, sh[1] + W[1]); d = math.degrees(math.atan2(-(W[1] - sh[1]), W[0] - sh[0])); d0 = (d + 180 if d > 60 or d < -100 else 150) if trail is None else trail
    T = [him.planted(W, (W[0] + q[0], W[1] + q[1]), low + 2) for i, l in enumerate(FINGERS) for q in [pol(d0 + lerp(-8 + 11 * i, -40 + 34 * i, fold), (l + 7 * fold) * z)]]; f = lambda p: (p[0] * o, p[1]); e = a.el; far_ = math.dist(sh, W)
    him.going.wrap(a, f(W), [f(t) for t in T], k, -1 if side else a.s); m = (sh[0] + W[0]) / 2, (sh[1] + W[1]) / 2; up = max(2., (26 * z - far_) * .5); E = m[0] - (2 if W[0] > sh[0] else -2), m[1] - up; a.el = mix(e, f(E), k); a.hand = k < .5; a.open = k * (.36 + .5 * fold); a.over = side and W[0] > sh[0] + 5; a.face = ('out' if near else 'in') if side else getattr(a, 'face', None)
KNOB = {1: (((1, 4.2, 4.6, 5.5, 2.2), (4, -.5, 8.5, -2.2, 2.8)), ((-5, 1), (-4, 6), (-1.4, 10), (.4, 8.6), (1.4, 11), (2.6, 9), (-1, 5.4), (-1, 2))),
        2: (((1, 5, 5.4, 6.6, 2.5), (5, .6, 11, -.6, 3.5), (2, -4, 5.4, -7, 2.3)), ((-7, 1), (-6, 7), (-3, 12), (-1.4, 10.4), (0, 14), (1.4, 11), (-2.6, 6), (-2, 2))),
        3: (((1.6, 5.6, 7, 8, 2.9), (5.4, 1, 13, .4, 4.2), (3, -4.4, 6.6, -9, 2.8)), ((-9, 1), (-8, 8), (-4.4, 14.4), (-2.4, 12.4), (-1, 16.6), (.8, 12.8), (-3.8, 7), (-3, 2)))}      # the bones: along and across at the root, the same at the end, how thick; the spur's outline: as in twister_arms.py
SIZE = {1: .8, 2: .92, 3: 1.04}                      # what he wears has the size of the body
def club(px, me, w, a, far=False, down=False):
    """a the way the forearm points, degrees (90 up). bones through the hide, no two alike, a spur ahead of them, snapped off; 3 charred at the root, blue fire in the cracks (black horn, as the old body had it, is one lump on him). down: he leans on it, it lies on its bones"""
    lv, z = me.level, SIZE[me.body] * (.86 if far else 1); d = pol(a, 1); n = (-d[1], d[0]); n = n if n[0] > 0 or abs(n[0]) < .1 and n[1] < 0 else (-n[0], -n[1]); at = lambda u, v: (w[0] + (d[0] * u + n[0] * v) * z, w[1] + (d[1] * u + n[1] * v) * z); knobs, spur = KNOB[lv]; g = {}; dot = lambda p, v: (lambda q: q in g and g.__setitem__(q, v))((math.floor(p[0] + .5), math.floor(p[1] + .5)))
    bone, lit = 'uww' if far else 'suw', 's'; E = [at(*q) for q in spur]; lay(g, poly(E, 'w' if far else 'u'))
    for p, q, v in zip(E[1:], E[2:5], (lit, lit, 'W')): [dot(mix(p, q, i / 9), 'u' if far else v) for i in range(10)]
    for u, v, u1, v1, r in knobs: lay(g, mass([(*at(u, v), r * z), (*at(lerp(u, u1, .55), lerp(v, v1, .35)), r * .74 * z), (*at(u1, v1), .7 * z)], bone, (.1, -.6)))
    lay(g, mass([(*at(-7, 0), 2.1 * z), (*at(-3, .4), 3. * z), (*at(0, 1.), 3.6 * z), (*at(2.4, 1.2), 2.6 * z)], 'CDD' if far else 'BCD', (-.1, -.75)))
    for i, (u, v, u1, v1, r) in enumerate(knobs):       # the hide is split where a bone comes through
        for k in range(7): dot(at(lerp(u - 1.6, u + .6, k / 6), lerp(v * .55, v * .95, k / 6)), 'k' if lv < 3 or soft(k + i * 5, me.c.t * .3, 7) < .35 else 'b' if far else 'W' if k > 4 else 'y')
    if lv == 3:                                     # a collar round the root of every bone: charred, and it burns in there, slowly brighter and darker
        for i, (u, v, u1, v1, r) in enumerate(knobs):
            h = .5 + .5 * math.sin(me.c.t * .16 + i * 2.1); ax, ay = (u1 - u), (v1 - v); l = math.hypot(ax, ay) or 1
            for q, tone in ((.46, 'k'), (.3, 'b' if far else 'W' if h > .75 else 'y'), (.2, 'n' if far else 'b')):
                for k in range(-5, 6): s_ = k * .5; abs(s_) < r * .8 and dot(at(lerp(u, u1, q) - ay / l * s_, lerp(v, v1, q) + ax / l * s_), tone)
    if down: b = max(y for _, y in g); s = max(0, b - 1); g = {(x, y - s): v for (x, y), v in g.items()}
    o = {(x + i, y + j): 'k' for x, y in g for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)) if (x + i, y + j) not in g}; px.update(o); px.update(g)
def forearm(a): return math.degrees(math.atan2(-(a.kn[1] - a.el[1]), a.kn[0] - a.el[0]))
STOOD = -62                                         # he leans on them: the bones ahead and down
class Clubbed(Dragon):
    def __init__(s, c, x, y, L, dir='right'):
        s.alive = 0.; s.closing = False; super().__init__(c, x, y, L, dir, rest=ORG); c.each.insert(0, lambda sc, t: setattr(s, 'alive', max(0., s.alive - .125) if s.closing else min(1., s.alive + .1)));      # twister_moves.film waits for it
        s.shapes.append(s._led); s.part('tail', s._far); s.part('wing', s._near); s.part('head', s._fore)
    def play(s, *ks):
        s.m = {**ORG, **s.m}
        for k in ks:                                # an arm on the ground goes to its blow at once from where it stands: only what is in the air takes the shorter way round
            for n, on in (('ca', 'nk'), ('fa', 'fk')) if not callable(k) else ():
                if s.m[on] < .05: s.m[n] = k.pose.get(n, 0); continue
                if k.pose.get(on, 0) < .05: k.pose[n] = s.m[n]
                d = k.pose.get(n, 0) - s.m[n]; s.m[n] += 360 * (d > 180) - 360 * (d < -180)
            yield from super().play(k)
    def go(s, *a, **k): s.m = {**ORG, **s.m}; yield from super().go(*a, **k)
    def _led(s, r, m, me):
        g = lambda n: s.m.get(n, ORG[n]); side = s.dir in ('right', 'left'); s.arms_ = {}
        for a, on, d, l, near in ((r.far, 'fk', 'fa', 'fr', False), (r.near, 'nk', 'ca', 'cr', True)):
            k = max(0., min(1., g(on))); led(a, g(d), g(l), k, s, side, near, g('fold')); s.arms_[near] = a, k
    def _one(s, px, q, near):
        a, k = s.arms_[near]; o = 1 if q.side else a.s; w = a.kn[0] * o, a.kn[1]; t = lerp(STOOD if q.side else -78, forearm(types_(el=(a.el[0] * o, a.el[1]), kn=w)), k); D = {}; club(D, s, (w[0] - (2 if q.side and k < .5 else 0), w[1] - 3 * (1 - k)), t, q.side and not near, k < .3); px.update({(x * o, y): v for (x, y), v in D.items()})
    def _far(s, px, q, p): q.side and s._one(px, q, False)
    def _near(s, px, q, p):
        if not q.side: s._one(px, q, False)
        s._one(px, q, True)
    def _fore(s, px, q, p):                         # a fist that is ahead of him or over his head lies before it; fore: the far one too
        if q.side: [s._one(px, q, n) for n in (False, True) if s.arms_[n][1] > .5 and (n and s.arms_[n][0].kn[0] > s.arms_[n][0].sh[0] - 8 or not n and s.m.get('fore', 0) > .5)]
from types import SimpleNamespace as types_
ORG = dict(ca=-40., cr=24., fa=-40., fr=24., nk=0., fk=0., fold=0., fore=0.)
def K(pose, n, go=0, how='out', side=0):
    on = {k: 1. for k, a in (('nk', 'ca'), ('fk', 'fa')) if a in pose and k not in pose}; return Key({**ORG, **on, **pose}, n, go, how, side)
