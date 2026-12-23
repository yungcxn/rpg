# the cyborg's weapons page, the loose wheel's sets: poses (base.py says how)

import importlib.util
import os

_spec = importlib.util.spec_from_file_location(
    "base", os.path.join(os.path.dirname(os.path.abspath(__file__)), "base.py"))
B = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(B)
K, D, I = B.K, B.D, B.I


# aim is the machine arm's angle in the world: 0 hangs, -95 is level ahead, -180 straight up; the
# legs do not lean with the pivot, a negative thigh is ahead
def P(lean, aim, bend=-4, turn=-10, front=(-30, 30), back=(26, 16), off=(40, -40), z=-0.8,
      cape=10, low=0, tip=0):
    return D(pivot=(lean, 0, 0), spine=(0, turn, 0), thigh_L=(front[0], 0, 0),
             shin_L=(front[1], 0, 0), thigh_R=(back[0], 0, 0), shin_R=(back[1], 0, 0),
             upperarm_R=(aim - lean, 0, 0), forearm_R=(bend, 0, 0), upperarm_L=(off[0], 0, -8),
             forearm_L=(off[1], 0, 0), cape=(cape, 0, 0), cape_low=(low, 0, 0),
             root=("loc", tip, 0, z))


def push(front, back, z=-2.2, lean=38):
    return P(lean, -62, -6, -6, front=front, back=back, off=(-62 - lean, -8), z=z, cape=46, low=18)


# drawing it after him: he leans away from it, the arm long, the feet go backwards
def draw_back(front, back, z=-1.2, lean=-30):
    return P(lean, -84, -4, -26, front=front, back=back, off=(-70, -8), z=z, cape=30, low=14)


# along the field, the wheel kept ahead: the legs part sideways, then a knee comes up
def sidle(left, right, apart, z, sway=0):
    pose = P(18, -72, -6, -8, front=left, back=right, off=(-70, -20), z=z, cape=26, low=10)
    pose["pivot"] = (18, 0, sway)
    pose["thigh_L"] = (left[0], 0, apart)
    pose["thigh_R"] = (right[0], 0, -apart)
    return pose


def walk(front, back, z=-0.8):
    return P(6, -90, -6, -16, front=front, back=back, off=(back[0], -30), z=z, cape=22, low=8)


LUNGE = dict(front=(-58, 52), back=(48, 6), z=-2.4, cape=54, low=20)

POSES = {
    # shown, wound, thrown, asleep twice, tugged, caught, pulled twice, over it, a half out on each
    # side, both drawn in
    "wh_yo": [
        P(8, -50, -30, 8, off=(-40, -50)),
        P(-8, 74, -30, 38, front=(-44, 40), back=(8, 14), off=(-80, -10), z=-1.2, cape=-10),
        P(38, -88, -2, -38, off=(56, -10), **LUNGE),
        P(-12, -94, -8, -8, front=(-50, 30), back=(16, 40), off=(-60, -30), z=-2.0, cape=-6),
        P(-22, -90, -4, 4, front=(-60, 24), back=(2, 54), off=(-84, -10), z=-3.0, cape=-14),
        P(-20, 48, -126, 42, front=(-50, 18), back=(18, 34), off=(-104, -6), z=-1.2, cape=-24),
        P(-8, -86, -40, 14, front=(-44, 26), back=(20, 40), off=(-70, -30), z=-2.0, cape=34),
        P(34, -84, -2, -24, front=(-74, 50), back=(52, 26), off=(60, -40), z=-1.6, cape=62, low=16),
        P(26, -80, -2, -14, front=(38, 40), back=(-62, 64), off=(20, -60), z=-0.6, cape=50, low=26),
        P(24, -40, -10, -10, front=(-84, 96), back=(-30, 90), off=(-130, -10), z=1.4, cape=60),
        P(-4, -94, -2, -40, front=(-60, 26), back=(58, 14), off=(92, -2), z=-2.2, cape=6),
        P(16, -30, -124, 34, front=(-72, 80), back=(44, 60), off=(-20, -128), z=-3.6, cape=-24),
    ],
    # pushing it: six steps bent over the axle, thrown back by a bite, crouched behind it, the
    # shove, the arm after it, the pull home, the wheel set down
    "wh_push": [
        push((-54, 44), (44, 8)),
        push((-34, 30), (28, 40), z=-1.6),
        push((-2, 16), (-14, 74), z=-1.0, lean=32),
        push((44, 8), (-54, 44)),
        push((28, 40), (-34, 30), z=-1.6),
        push((-14, 74), (-2, 16), z=-1.0, lean=32),
        P(4, -58, -44, -6, front=(-56, 34), back=(30, 28), off=(-50, -60), z=-2.4, cape=-20),
        P(48, -30, -40, -4, front=(-72, 84), back=(46, 50), off=(-64, -50), z=-4.2, cape=-10,
          low=-10),
        P(50, -78, -2, -34, front=(-62, 50), back=(56, 4), off=(-118, -4), z=-2.6, cape=72, low=26),
        P(14, -92, -4, -26, front=(-54, 44), back=(40, 10), off=(50, -30), z=-1.8, cape=40, low=16),
        P(-22, -150, -30, 26, front=(-58, 18), back=(4, 46), off=(-100, -10), z=-2.4, cape=-20),
        P(40, -34, -16, -12, off=(-60, -40), cape=6, front=(-64, 80), back=(36, 60), z=-3.6),
    ],
    "wh_back": [
        draw_back((-64, 14), (50, 34)),
        draw_back((-34, 8), (10, 84), z=0.2),
        draw_back((2, 10), (-46, 70), z=0.6, lean=-34),
        draw_back((50, 34), (-64, 14)),
        draw_back((10, 84), (-34, 8), z=0.2),
        draw_back((-46, 70), (2, 10), z=0.6, lean=-34),
    ],
    "wh_side": [
        sidle((-30, 38), (34, 10), 40, z=-1.8),
        sidle((-6, 12), (-20, 86), 10, z=0, sway=6),
        sidle((34, 10), (-30, 38), -40, z=-1.8),
        sidle((-20, 86), (-6, 12), -10, z=0, sway=-6),
    ],
    # free, the arm with the cable level before him
    "wh_walk": [
        walk((-36, 12), (32, 14)),
        walk((-20, 14), (16, 40), z=0),
        walk((2, 6), (-14, 56), z=0.3),
        walk((32, 14), (-36, 12)),
        walk((16, 40), (-20, 14), z=0),
        walk((-14, 56), (2, 6), z=0.3),
    ],
}

globals().update(B.shots(POSES))
