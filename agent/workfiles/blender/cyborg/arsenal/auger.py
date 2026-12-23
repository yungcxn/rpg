# the cyborg's weapons page, the drill's sets: poses (base.py says how)

import importlib.util
import os

_spec = importlib.util.spec_from_file_location(
    "base", os.path.join(os.path.dirname(os.path.abspath(__file__)), "base.py"))
B = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(B)
D = B.D


# arm is the machine arm's angle in the world: 0 hangs, -90 is level ahead, -180 straight up; the
# legs do not lean with the pivot, a negative thigh is ahead
def P(lean, arm, bend=-4, turn=-10, front=(-30, 30), back=(26, 16), off=(40, -40), z=-0.8,
      cape=10, low=0):
    return D(pivot=(lean, 0, 0), spine=(0, turn, 0), thigh_L=(front[0], 0, 0),
             shin_L=(front[1], 0, 0), thigh_R=(back[0], 0, 0), shin_R=(back[1], 0, 0),
             upperarm_R=(arm - lean, 0, 0), forearm_R=(bend, 0, 0), upperarm_L=(off[0], 0, -8),
             forearm_L=(off[1], 0, 0), cape=(cape, 0, 0), cape_low=(low, 0, 0),
             root=("loc", 0, 0, z))


LUNGE = P(40, -92, -2, -40, front=(-58, 52), back=(48, 6), off=(50, -30), z=-2.4, cape=54, low=20)
KNEE = P(32, -60, -16, -14, front=(-66, 88), back=(28, 84), off=(60, -30), z=-4.0, cape=-24)

POSES = {
    # drawn back at the hip, lunge, pulled out, lunge on the other foot, gathered low, flying flat
    # behind the bit, skidding, leaning on it (2 steps)
    "dr_thrust": [
        P(6, 52, -112, 40, front=(-38, 40), back=(26, 14), off=(-80, -20), z=-1.6, cape=-4),
        LUNGE,
        P(16, 36, -100, 24, front=(-30, 40), back=(30, 10), off=(-50, -40), z=-1.4, cape=24),
        P(34, -96, -2, 34, front=(46, 8), back=(-60, 54), off=(66, -20), z=-2.2, cape=60, low=16),
        P(38, 62, -122, 46, front=(-72, 104), back=(12, 92), off=(-70, -30), z=-4.4, cape=-14),
        P(86, -90, -2, -20, front=(80, 10), back=(104, 14), off=(70, -10), z=1.4, cape=88, low=10),
        P(-16, -88, -4, -20, front=(-76, 24), back=(16, 76), off=(70, -20), z=-3.4, cape=70, low=20),
        P(30, -88, -2, -26, front=(-44, 42), back=(34, 20), off=(-56, -40), z=-1.8, cape=50, low=16),
        P(32, -88, -2, -18, front=(28, 24), back=(-34, 44), off=(-60, -40), z=-1.5, cape=58, low=22),
    ],
    # cocked, shot out, thrown back by it, the long one, held against the hammering
    "dr_brace": [
        P(-6, 50, -118, 36, front=(-34, 24), back=(28, 10), off=(-96, -10), z=-0.8, cape=4),
        P(10, -90, 0, -30, front=(-44, 34), back=(38, 6), off=(-90, -30), z=-1.0, cape=30),
        P(-24, -84, -18, -8, front=(-60, 16), back=(4, 48), off=(40, -50), z=-1.6, cape=44, low=16),
        P(28, -92, 0, -46, front=(-66, 56), back=(56, 4), off=(76, -10), z=-3.0, cape=62, low=24),
    ],
    # wound behind him, lashed up, lashed down across, over the head, hauling
    "dr_lash": [
        P(16, 66, -24, 44, front=(-40, 46), back=(26, 18), off=(-70, -20), z=-2.0, cape=-6),
        P(2, -150, -8, -30, front=(-46, 24), back=(34, 6), off=(60, -20), z=-0.4, cape=30),
        P(30, -56, -4, -46, front=(-56, 54), back=(46, 6), off=(80, -10), z=-2.4, cape=44, low=14),
        P(-14, -196, -30, 34, front=(-30, 20), back=(24, 14), off=(-100, -10), z=0.2, cape=-10),
        P(-34, -50, -80, 52, front=(-78, 20), back=(4, 72), off=(-60, -70), z=-3.0, cape=30),
    ],
    # crouched, leaping, pulled in behind the bit, out of the earth, hanging, knee
    "dr_dive": [
        P(30, 30, -30, 20, front=(-50, 84), back=(-14, 74), off=(50, -30), z=-3.6, cape=6),
        P(20, -168, -6, 0, front=(-70, 90), back=(-20, 80), off=(40, -40), z=1.6, cape=-30),
        P(98, -50, -2, 0, front=(112, 14), back=(84, 26), off=(-60, -20), z=0.6, cape=70, low=20),
        P(-2, -178, -2, -8, front=(6, 14), back=(20, 24), off=(16, -8), z=1.0, cape=-10),
        P(14, -140, -10, 10, front=(-40, 70), back=(24, 50), off=(-90, -20), z=1.0, cape=-40,
          low=-20),
        KNEE,
    ],
}

globals().update(B.shots(POSES))
