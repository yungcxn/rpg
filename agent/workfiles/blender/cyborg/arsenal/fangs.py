# the cyborg's weapons page, the fangs' sets: poses (base.py says how)

import __main__
import importlib.util
import math
import os

_spec = importlib.util.spec_from_file_location(
    "base", os.path.join(os.path.dirname(os.path.abspath(__file__)), "base.py"))
B = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(B)
K, D, I = B.K, B.D, B.I


def P_(lean, turn, arm_r, arm_l, leg_r, leg_l, up, cape=0, out_r=0, out_l=0):
    return D(pivot=(lean, 0, 0), spine=(0, turn, 0),
             upperarm_R=(arm_r[0], 0, out_r), forearm_R=(arm_r[1], 0, 0),
             upperarm_L=(arm_l[0], 0, -out_l), forearm_L=(arm_l[1], 0, 0),
             thigh_R=(leg_r[0], 0, 0), shin_R=(leg_r[1], 0, 0),
             thigh_L=(leg_l[0], 0, 0), shin_L=(leg_l[1], 0, 0),
             cape=(cape, 0, 0), cape_low=(cape * 0.4, 0, 0), root=("loc", 0, 0, up))


def runner(i, lean, arm_r, arm_l, cape):
    return dict(K.run(i), pivot=(lean, 0, 0), spine=(0, 0, 0),
                upperarm_R=(arm_r[0], 0, 6), forearm_R=(arm_r[1], 0, 0),
                upperarm_L=(arm_l[0], 0, -6), forearm_L=(arm_l[1], 0, 0),
                cape=(cape, 0, 0), cape_low=(cape * 0.4, 0, 0))


# ready, breath, skid, throw wound up, thrown, the closing flourish, landing
SET = [
    P_(18, 14, (-54, -40), (64, -16), (-40, 40), (30, 24), -1.6, 14),
    P_(22, 18, (-48, -46), (68, -14), (-46, 50), (32, 30), -2.2, 18),
    P_(-16, 20, (44, -30), (76, -16), (-60, 8), (8, 40), -1.0, -34),
    P_(-12, 44, (64, -80), (-76, -10), (-44, 30), (30, 20), -1.2, -14),
    P_(36, -38, (-128, -2), (66, -20), (-60, 40), (48, 2), -2.4, 54),
    P_(0, -16, (-36, -84), (-24, -100), (-18, 10), (16, 8), -0.4, 24),
    P_(30, 0, (-40, -20), (50, -30), (-84, 92), (14, 92), -1.8, -16),
]
# coiled, wide, low, tucked in the air, leaning out at full speed
TURN = [
    P_(16, 52, (-44, -92), (34, -70), (-34, 54), (26, 44), -1.4, -8),
    P_(2, 0, (0, -4), (0, -4), (-2, 4), (-40, 90), 0.4, 26, 82, 82),
    P_(12, 0, (0, -4), (0, -4), (-84, 92), (20, 84), -1.8, 34, 74, 74),
    P_(6, 0, (0, -4), (0, -4), (-46, 86), (-30, 80), 1.0, 40, 82, 82),
    P_(-12, 0, (0, -4), (0, -4), (-30, 24), (20, 10), 0.6, 54, 98, 98),
]
# jaws open, shut, pulled through the air, out behind, foot on the shell, torn out, second bite
BITE = [
    P_(-12, 16, (-224, -6), (34, -30), (-56, 40), (26, 16), -1.0, -24),
    P_(36, -14, (-124, -6), (-84, -8), (-66, 50), (48, 2), -2.8, 46),
    P_(74, -20, (-172, -2), (64, -10), (24, 14), (46, 30), 0.6, 70),
    P_(28, 34, (-60, -50), (96, -6), (-74, 78), (36, 50), -1.8, -20),
    P_(-32, 0, (-66, -6), (-58, -10), (-92, 34), (10, 36), -1.6, -20),
    P_(-26, 24, (74, -16), (-24, -8), (-54, 14), (16, 44), -1.4, 40, 14, 6),
    P_(40, 26, (-60, -20), (-136, -4), (-60, 60), (44, 6), -3.0, 30),
]
# gathered, coiled, deeper; a throw from the hip wound up, further back, let go
HUNT = [
    P_(14, 6, (14, -20), (4, -16), (-50, 56), (28, 40), -1.6, -6),
    P_(28, 0, (56, -6), (44, -8), (-66, 78), (34, 56), -2.4, -14),
    P_(36, 0, (66, -4), (54, -6), (-80, 96), (30, 74), -3.2, -22),
    P_(2, 30, (62, -12), (14, -12), (-46, 34), (30, 26), -1.2, -18),
    P_(-14, 48, (104, -8), (26, -12), (-66, 24), (22, 48), -1.8, -30),
    P_(40, -34, (-122, -2), (50, -10), (-64, 44), (50, 4), -2.6, 56),
]
# arms gathered, crossed, thrown open, the tug, round overhead twice, the fang set in the ground
CORD = [
    P_(20, 30, (66, -40), (50, -60), (-44, 46), (30, 40), -1.2, -10),
    P_(32, -16, (-112, -30), (-80, -50), (-60, 50), (46, 6), -2.4, 44),
    P_(4, -10, (-150, -2), (-26, -4), (-46, 26), (36, 6), -0.8, 30),
    P_(-26, 30, (24, -104), (36, -110), (-64, 20), (4, 50), -1.4, -30),
    P_(-6, 0, (-172, -4), (40, -40), (-22, 14), (20, 10), 0.4, 26),
    P_(14, 20, (-150, -30), (60, -30), (-46, 50), (30, 20), -1.4, 40),
    P_(46, 10, (-66, -6), (50, -40), (-82, 88), (18, 92), -1.8, 0),
    # on the way: from crossed to open, from open to gathered
    P_(20, -14, (-134, -18), (-56, -28), (-54, 40), (42, 6), -1.7, 38),
    P_(12, 10, (-60, -60), (10, -40), (-46, 36), (34, 24), -1.2, 8),
]
RUN = [runner(i, 32, (74, -10), (64, -20), 56) for i in range(8)]
AHEAD = [runner(i, 20, (-142, -4), (-52, -4), 56) for i in range(8)]
# pulled through the air: one arm reaches for the stuck fang, knee ahead, then both arms trail;
# the same with the machine arm reaching
FLY = [
    P_(40, -10, (72, -6), (-128, -10), (-62, 84), (52, 8), 2, 84),
    P_(56, 0, (60, -4), (44, -6), (10, 12), (40, 20), 2.4, 96),
    P_(40, 10, (-128, -10), (72, -6), (52, 8), (-62, 84), 2, 84),
    P_(56, 0, (44, -4), (60, -6), (40, 20), (10, 12), 2.4, 96),
]

def swinger(i):
    """a stride a round: frame 0 has the fang ahead of him, 2 toward us, 4 behind him, 6 far side;
    the hand goes round with it and he hangs back against the pull"""
    a = 45 * i
    ahead, near = math.cos(math.radians(a)), math.sin(math.radians(a))
    lean = 6 - 20 * ahead
    arm_l = dict(upperarm_L=(88 + a - lean, 0, -16), forearm_L=(-4, 0, 0))
    return dict(K.run(i), pivot=(lean, 0, 0), spine=(0, 22 * near, 0),
                upperarm_R=(-92 + a - lean, 0, 16), forearm_R=(-4, 0, 0), **arm_l,
                cape=(20 - 16 * ahead, 0, 14 * near), cape_low=(8 - 8 * ahead, 0, 0))


SWAY = [swinger(i) for i in range(8)]

POSES = {
    "fg_set": SET, "fg_turn": TURN, "fg_bite": BITE, "fg_cord": CORD, "fg_run": RUN,
    "fg_reach": AHEAD, "fg_fly": FLY, "fg_sway": SWAY, "fg_hunt": HUNT,
}

shots = B.shots(POSES)
# eight true views of a turn, an eighth further away from us each; `arm_` keeps the drawn head off,
# the strip's own code sets the one that looks the same way
turning = next(shot for shot in shots["SHOTS"] if shot[0] == "fg_turn")
for view in range(8):
    __main__.FACING_DEG[f"view{view}"] = 90 + 45 * view
    shots["SHOTS"].append((f"arm_fg_view{view}", turning[1], f"view{view}", *turning[3:]))
globals().update(shots)
