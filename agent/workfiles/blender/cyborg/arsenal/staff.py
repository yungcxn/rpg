# the cyborg's weapons page, the staff's sets: poses (base.py says how)

import importlib.util
import os

_spec = importlib.util.spec_from_file_location(
    "base", os.path.join(os.path.dirname(os.path.abspath(__file__)), "base.py"))
B = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(B)
K, D, I = B.K, B.D, B.I


# lean, turn, arms (upper, fore), legs (thigh, shin), the body's lift, the cape
# long: the limbs drawn out of their joints as in a swing, hung from the hands
def P(lean, turn, arm_r, arm_l, leg_r, leg_l, up, cape=0, out_r=0, out_l=0, yaw=0, long=1):
    return D(pivot=(lean, 0, yaw), spine=(0, turn, 0),
             upperarm_R=(arm_r[0], 0, out_r),
             forearm_R=("stretch", 1 + (long - 1) * 0.5, arm_r[1], 0, 0),
             upperarm_L=(arm_l[0], 0, -out_l), forearm_L=(arm_l[1], 0, 0),
             thigh_R=("stretch", long, leg_r[0], 0, 0), shin_R=("stretch", long, leg_r[1], 0, 0),
             thigh_L=("stretch", long, leg_l[0], 0, 0), shin_L=("stretch", long, leg_l[1], 0, 0),
             cape=(cape, 0, 0), cape_low=(cape * 0.4, 0, 0), root=("loc", 0, 0, up))


POSES = {
    # the staff at the hip, breathing
    "sf_rest": [
        P(8, 14, (-24, -62), (20, -40), (18, 14), (-14, 6), -0.6, 6),
        P(10, 16, (-20, -64), (24, -44), (18, 18), (-14, 8), -1.1, 10),
    ],
    # drawn back, driven, over the front knee, the other end through, pulled home
    "sf_stab": [
        P(-4, 40, (44, -104), (-84, -6), (22, 32), (-40, 40), -2.0, -10),
        P(34, -36, (-126, -2), (60, -20), (50, 6), (-60, 40), -1.8, 50),
        P(44, -44, (-136, -2), (74, -10), (60, 4), (-70, 52), -2.8, 64),
        P(20, 40, (-60, -60), (-112, -4), (-50, 40), (48, 8), -1.8, 36),
        P(14, 10, (-50, -60), (10, -50), (20, 20), (-30, 30), -1.4, 24),
    ],
    # both fists up before him on the hub, a step and a lean to a frame
    "sf_whirl": [
        P(2, -14, (-158, -4), (-146, -12), (34, 14), (-44, 30), -2.0, 14),
        P(14, -4, (-164, -4), (-152, -10), (-10, 56), (4, 8), -0.4, 30),
        P(2, 10, (-158, -4), (-146, -12), (-44, 30), (34, 14), -2.0, 14),
        P(14, -4, (-164, -4), (-152, -10), (4, 8), (-10, 56), -0.4, 30),
    ],
    # plants it, hangs back on it, swings up, over it, raised in the fall, struck, rises
    "sf_vault": [
        P(26, -10, (-128, -16), (-116, -30), (40, 24), (-64, 76), -0.8, 34),
        P(-22, 0, (-96, -4), (-90, -8), (-50, 60), (-66, 40), -3.0, -26),
        P(-30, 0, (-150, -8), (-146, -10), (-76, 40), (-92, 60), 0, -10),
        P(30, 0, (-140, -30), (-136, -34), (-84, 104), (-72, 96), 0, 60),
        P(-12, 16, (-172, -26), (-164, -34), (-60, 84), (10, 40), 0, 46),
        P(46, -6, (-112, -8), (-104, -14), (34, 60), (-86, 88), -4.0, -24),
        P(24, -10, (-70, -34), (-50, -50), (26, 40), (-50, 56), -2.4, 10),
        P(-34, 0, (-104, -2), (-98, -4), (-70, 96), (-60, 84), -3.8, -36),
    ],
    # the leaps in a row: reaches down before him, swings up past the pole, kicked up over its
    # top, laid out in flight, wound up behind his head, struck down, held, up on the pole on the spot
    "sf_hop": [
        P(38, 24, (-92, -6), (-70, -20), (-64, 96), (-30, 104), 0, 66),
        P(-34, 0, (-122, -4), (-116, -8), (-96, 30), (-74, 52), 0, -24),
        P(92, 0, (-88, -4), (-84, -8), (44, 10), (6, 40), 8, 20),
        P(64, -18, (-76, -20), (40, -30), (30, 16), (-30, 66), 5, 70),
        P(-32, 20, (-196, -30), (-184, -40), (-50, 100), (30, 60), 0, 30),
        P(50, -10, (-112, -4), (-104, -8), (44, 66), (-80, 60), -2, -30),
        P(58, -4, (-104, -4), (-96, -8), (52, 70), (-84, 70), -2.8, 16),
        P(-8, 6, (-168, -8), (-160, -12), (-88, 108), (-20, 80), 0, -10),
    ],
}

globals().update(B.shots(POSES))
