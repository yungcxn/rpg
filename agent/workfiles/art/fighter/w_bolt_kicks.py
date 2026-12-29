# w_bolt_kicks.py: his kicks in Three Steps, each a black shape of its own: the standing leg straight and 13 px long, the hip over it, trunk and head
# leaning away from the foe, the kicking leg 16 to 18 px from the hip, its knee seen in the chamber, the sole flat on the foe. Hopper: Lad with legs that long.
import math
import mane
from blaze import P, Lad, Man
from man import joint as joint_, ink
LONG = 17.5
def legs(sink):                                      # mane.joint for a man who stands tall: the lower his hip, the more his own short legs
    k = max(0, min(1, (-sink - 1) / 5)); u = 5.5 + 3.2 * k
    def joint(a, b, U, L, bend):
        if U != 5.4: return joint_(a, b, U, L, bend)
        d = math.dist(a, b); z = max(5.5, d / 2 + .03) if b[1] > -4 or d > 12.5 else u; return joint_(a, b, z, z, bend)
    return joint
class Hopper(Lad):
    def man(s):
        p = s.live()
        if p.sink > -1: return super().man()
        old = mane.LEG, mane.joint, mane.ARM; mane.LEG, mane.joint, mane.ARM = LONG, legs(p.sink), 11
        try: return Man(s.look, p, s.gear, None, s.air, s.flare, s.step, s.c.t)
        finally: mane.LEG, mane.joint, mane.ARM = old
Q = P['front'].but(sink=-6.6, elbow=(-1, -1))
KICKS = dict(
    chamber=Q.but(lean=-.5, head=(-2, 1), near=(-13, -9), far=(6, -10), feet=((6, -10), (-1, 0)), knee=(-1, -1)),                       # the knee high before him, the shin folded under it
    front=Q.but(lean=-1.1, head=(-4, 2), near=(-18, -9), far=(-16, -3), feet=((17, -8), (-2, 0)), knee=(-1, -1)),                       # the sole pushed flat into a small one, a little downward
    side=Q.but(lean=-1.7, head=(-6, 5), near=(-19, -4), far=(-15, 0), feet=((16, -17), (-1, 0)), knee=(-1, -1)),                      # high, for the big one: he lies back in one line with the leg
    heel=Q.but(lean=1.6, head=(5, 5), near=(17, -4), far=(15, -1), feet=((-17, -10), (1, 0)), knee=(1, 1)),                             # turned: his back to the foe, he bows away from it, the leg straight out behind (dir is away from the foe)
    fly=Q.but(lean=-1.0, head=(-4, 2), near=(-17, -14), far=(-16, -6), feet=((17, -7), (1, -7)), knee=(-1, -1)),                        # in the air, the other leg folded under him
    go=P['guard'].but(sink=-1.5, lean=.7, head=(1, 0), near=(-9, -8), far=(-7, -11), feet=((-8, -3), (3, 0))),                          # tall, on one foot, tipped the way he goes: never a squat
    down=P['crouch'].but(sink=4, lean=1.3, head=(4, 5), near=(12, -1), far=(9, 0), feet=((-11, 0), (-6, 0))),                          # struck down: on hands and knees
    lift=P['stamp'].but(sink=-6, lean=-.15, near=(-8, -14), far=(7, -14), feet=((6, -10), (-2, 0)), knee=(-1, -1)),
    stamp=P['guard'].but(sink=-1, lean=.25, near=(-10, -12), far=(9, -13), feet=((6, 0), (-5, 0))),
    slide=P['low'].but(sink=1, lean=-.6, near=(-10, -5), far=(5, -13), feet=((2, 0), (15, 0))),
    land=P['guard'].but(sink=0, lean=.1, near=(-8, -9), far=(8, -11), feet=((-5, 0), (5, 0))),                                      # he is there: upright, whole, feet apart
    open=P['guard'].but(sink=-4, lean=-.1, near=(-11, -13), far=(11, -14), feet=((-5, 0), (5, 0))),                                 # upright, arms out: after the third step
)
