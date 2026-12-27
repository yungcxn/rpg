# stairs_man.py: the man who climbs: his hands lie on his back, his legs are one dark line, his soles are what is seen of a kick
from scene import *
import man as kit
FEET_K = {1: '..nWW\n.bnWW\nbbnWW\nbbn.s\nbbnWs\nbbnWs\n..nWs', 2: '..yWW\n.ryWW\nrryWy\nrrwn.\nrrwWy\nrrwWy\n..wyy', 3: '..osu\n.uoss\nooouu\nooow.\nooosu\nooosu\n..ouu'}      # a kick: the leg comes from the left, the toes up; the sole is the right edge, ball and heel apart
FEET_F = {1: '.bb..\nbnnn.\nWWWWW', 2: '.rr..W\nrrryyW\nwwwyy.', 3: '.oo..\nooooo\nuuuuu'}                                       # flat on the ground
KICK, SKY = 20, 28; HANDS['back'] = HANDS['fist']           # a leg is longer in a kick, longest straight up beside him. the kit's own Man, asked for the joints only, must know the word
def wind(man, n, k):                                 # level 3: two torn strands round a shin, close, going round, blades of grass in them. -> what lies behind the leg, what lies before it
    K, F = man.kneeat[n], man.footat[n]; d = math.dist(K, F) or 1; u = ((F[0] - K[0]) / d, (F[1] - K[1]) / d); back, front = {}, {}; at = lambda o, q: (round(K[0] + u[0] * q - u[1] * o), round(K[1] + u[1] * q + u[0] * o))
    for i in range(2):
        h = k * .5 + i * math.pi; q0 = d * (man.WIND[0] + man.WIND[1] * i)
        for j in range(26):
            a = h - j * .17; r = 5.4 - j * .03; o, z = math.cos(a) * r, math.sin(a) * 2.2; c = 'W' if j < 11 else 'y' if j < 19 else 'b'; w = front if z > 0 else back; w[at(o, q0 + z)] = c
            if j < 15: w[at(o, q0 + z - 1)] = 'y' if j < 11 else 'b'
        o = math.cos(h + .4) * 7; back[at(o, q0)] = back[at(o * 1.15, q0 - 1)] = 'g'
    return back, front
class Walker(Man):
    """Pose.hands: 'back' = that hand lies on his back (its near, far are not asked), else as the kit. knee past 1 or -1: bent more, the thigh ahead of the foot"""
    SOLES, FAR, HIPS = FEET_K, None, ((1, -5), (-1, -5)); BONES, SHAFT = (4.6, 4, 3.8, 3), None; WIND = .12, .5      # set b: a longer foot, another reach, a shorter boot (stairs_stand.py)
    def __init__(s, level, p, gear=None, chains=None):
        was = kit.THIGH, kit.LEG; kit.THIGH = s.HIPS; kit.LEG = s.FAR or (SKY if p.feet and min(f[1] for f in p.feet) < -30 else KICK)
        try: super().__init__(level, p, gear, chains)
        finally: kit.THIGH, kit.LEG = was
    def limb(s, n):
        if s.p.hands[n] != 'back': return super().limb(n)
        w = -1 if s.p.view == 'left' else 1; k = s.p.lean; at = lambda x, y: s.tf((x * w - (y + 5) * k, y)); a, e, h = at(*SHOULDER[n * (w > 0)] if n == 0 or w > 0 else (3, -9)), at(-10, -7.5), at(-4.5, -4.5)
        if s.p.view in ('down', 'up'): m = 1 if n else -1; a, e, h = at(4 * m, -9), at(8.5 * m, -7), at(3.5 * m, -4.5)
        elif n: return {}
        q = {}; bone(q, e, h, 3, 3, ('oou', 'uuw')[n]); bone(q, a, e, 4, 3.6, ((s.gear.sleeve or ('ybbn', 'bnn'))[n])); s.elbow[n], s.handat[n] = e, h; return ink(q)
    def leg(s, n):
        g = s.gear; th = (g.thigh or ('ybbn', 'bnn'))[n]; sh = (g.shin or ('ybbn', 'bnn'))[n]; q = {}; up = s.p.roll or s.footat[n][1] < -2.5 or math.dist(s.hip[n], s.footat[n]) > 14; F = s.footat[n]; a = s.leg_ang[n]
        A = (F[0] - 1.5 * math.cos(math.radians(a)), F[1] - 1.5 * math.sin(math.radians(a))) if up else (F[0] - .5, F[1] - 2)
        w = s.BONES; bone(q, s.hip[n], s.kneeat[n], w[0], w[1], th); bone(q, s.kneeat[n], A, w[2], w[3], sh); out = ink(q); w = g.knee(s.kneeat[n], a, n, s); out.update(ink(w)) if w else None; b = {}
        K, F_ = s.kneeat[n], A; at = lambda k: (K[0] + (F_[0] - K[0]) * k, K[1] + (F_[1] - K[1]) * k); so, k0 = {1: (('WWy', 'yyb'), .62), 2: (('srrw', 'rww'), .3), 3: (('oou', 'uuw'), .45)}[s.level]; so = so[n]; q = {}; k0 = s.SHAFT[s.level] if s.SHAFT else k0
        bone(q, at(k0), F_, 3.4, 3, so); out.update({p: c for p, c in q.items() if p in out and out[p] != 'k'})      # white sock, red boot, bare shin
        flat = not s.p.roll and 40 < a < 120
        if up and not flat: stamp(s.SOLES[s.level], F, a, b)
        else: b = {(round(F[0]) + i, round(F[1]) - 2 + j): c for j, r in enumerate(FEET_F[s.level].split()) for i, c in enumerate(r, -2) if c != '.'}
        if n: b = {k: {'b': 'n', 'r': 'w', 'W': 'y', 'o': 'u', 'u': 'w', 'y': 'b'}.get(c, c) for k, c in b.items()}
        out.update(ink(b)); w = g.foot(F, a if up and not flat else 0, n, s); out.update(ink(w)) if w else None
        if s.level == 3 and hasattr(g, 't'): b, w = wind(s, n, g.t + n * 3); out = {**b, **out, **w}
        return out
    def sole(s, n): a = math.radians(s.leg_ang[n]); return s.footat[n][0] + 2.5 * math.cos(a), s.footat[n][1] + 2.5 * math.sin(a)      # where a kick touches
class Shoes(Gear): thigh = ('ybbn', 'bnn'); shin = ('ybbn', 'bnn'); t = 0      # t: the frame, for the wind
B = 'back'
def S_(**k): return Pose(**{**dict(hands=B, near=(-5, -5), far=(-5, -5)), **k})
S = dict(                                            # near foot, far foot. a kick: the thigh rises first, the foot over the hip (11 up), the sole seen
    stand=S_(sink=-6, feet=((9.5, -5), (-1, 0)), knee=(-1.4, 0)),              # on one leg, the other foot already on the next step
    other=S_(sink=-6, feet=((-1, 0), (9.5, -5)), knee=(0, -1.4)),              # the same on the other leg
    wind=S_(sink=-5, lean=-.12, feet=((9, -9), (-2, 0)), knee=(-1.5, .4)), wind2=S_(sink=-5, lean=-.12, feet=((-2, 0), (9, -9)), knee=(.4, -1.5)),      # the knee up first
    tread=S_(sink=-6, lean=-.25, feet=((18, -17), (-2, 0)), knee=(-1.6, 0)), tread2=S_(sink=-6, lean=-.25, feet=((-2, 0), (18, -17)), knee=(0, -1.6), front=(1, 0, 1, 0)),      # the sole to its chest
    low=S_(sink=-4, lean=-.1, feet=((18, -6), (-3, 0)), knee=(-1.2, .3)), scoop=S_(sink=-6, lean=-.4, feet=((16, -25), (-2, 0)), knee=(-1, 0)),      # the foot under a crab, and up with it
    high=S_(sink=-6, lean=-.45, feet=((15, -26), (-2, 0)), knee=(-1, 0)), side=S_(sink=-6, lean=-.35, view='down', feet=((18, -18), (-2, 0)), knee=(-1.3, 0), front=(0, 0, 1, 1)),
    turn=S_(sink=-6, lean=.1, view='up', feet=((-1, 0), (-5, -8)), knee=(0, 1), front=(0, 0, 1, 1)), back=S_(sink=-6, lean=-.2, view='left', feet=((-1, 0), (18, -17)), knee=(0, -1.5), front=(0, 1, 0, 1)),
    raise_=S_(sink=-6, lean=-.42, view='down', feet=((17, -35), (-1, 0)), knee=(0, 0), front=(0, 0, 1, 1)),      # the leg up beside him, the sole to the sky, his face to us and free
    drop=S_(sink=-6, lean=.02, feet=((1, 3), (-8, -8)), knee=(0, 1.2)),      # falling on that leg, straight; the other tucked behind
    land=S_(sink=-6, lean=.02, feet=((1, 0), (-7, -7)), knee=(0, 1.2)),        # in the pit: tall on one straight leg
    run=S_(sink=-6, lean=.02, feet=((1, 3), (-10, -4)), knee=(0, -1)),
    front=S_(sink=-6, view='down', feet=((6, -6), (-1, 0)), knee=(-1.2, 0), front=(0, 0, 1, 1)), away=S_(sink=-6, view='left', feet=((-1, 0), (-8, -7)), knee=(0, 1.2), front=(0, 1, 0, 1)),
    axe=S_(sink=-4, lean=.12, feet=((17, -2), (-2, 0)), knee=(0, 0)))
