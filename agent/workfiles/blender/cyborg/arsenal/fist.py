# the cyborg's weapons page, the punch's light: poses (base.py says how)

import importlib.util
import math
import os

_spec = importlib.util.spec_from_file_location(
    "base", os.path.join(os.path.dirname(os.path.abspath(__file__)), "base.py"))
B = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(B)
K, D, I = B.K, B.D, B.I

SET = K.SET


def at(lean, turn, arm, fore, front, back, sink, cape=(0, 0), off=(40, -50), shins=(0, 14), x=0):
    # arm: the upper arm's angle in the picture, 0 hangs down, -90 points ahead, -180 up
    return dict(SET, pivot=(lean, 0, 0), spine=(0, turn, 0), upperarm_R=(arm - lean, 0, 4),
                forearm_R=(fore, 0, 0), upperarm_L=(off[0], 0, 0), forearm_L=(off[1], 0, 0),
                thigh_L=(front, 0, 0), thigh_R=(back, 0, 0), shin_L=(shins[0], 0, 0),
                shin_R=(shins[1], 0, 0), cape=(cape[0], 0, 0), cape_low=(cape[1], 0, 0),
                root=("loc", x, 0, sink))


# tuck, rise, up; fall, drive; in, pull and again on the other foot and deeper; the breath, last,
# push (he drives on behind the foe), recoil, settle
RAM = [
    at(26, 22, 40, -96, 26, -26, -2.4, (0, 0), (-20, -70), (40, 30)),
    at(4, 30, -130, -60, 18, -22, -0.6, (20, 10), (-30, -70), (14, 16)),
    at(-10, 38, -170, -46, 16, -20, -0.4, (18, 10), (-64, -44), (12, 12)),
    at(8, 46, -205, -70, 52, -30, 0.4, (40, 20), (-20, -70), (54, 20)),
    at(44, 24, 40, -100, 62, -56, -1.2, (70, 34), (20, -60), (24, 14)),
    at(36, -34, -90, -2, 50, -54, -1.4, (44, 20), (62, -70), (12, 10)),
    at(18, 10, -58, -58, 30, -36, -1.4, (26, 8), (10, -84), (26, 16)),
    at(50, -48, -90, 0, -62, 58, -2.2, (64, 30), (90, -40), (12, 26)),
    at(30, 6, -58, -58, -44, 40, -2.4, (30, 12), (24, -90), (20, 40)),
    at(4, 40, 60, -110, 54, -40, -3.2, (-14, 0), (-70, -20), (66, 20)),
    at(44, -54, -92, 0, 72, -66, -1.8, (88, 46), (100, -16), (18, 4)),
    at(48, -54, -92, 0, -58, 60, -1.6, (96, 40), (104, -30), (10, 40)),
    at(-6, -14, -84, -12, 30, -20, -1.0, (-26, -10), (48, -40), (6, 26)),
    at(14, -4, -40, -50, 20, -26, -0.8, (16, 0)),
]


# he walks under the raised fist
def walk(i):
    phase = 2 * math.pi * i / 8
    stride, lift = 42 * math.sin(phase), math.cos(phase)
    return at(-3 + 4 * math.cos(2 * phase), 32 - 9 * math.sin(phase), -168 + 3 * lift, -48,
              6 + stride, 6 - stride, 0.5 - 1.7 * abs(math.sin(phase)),
              (44 + 12 * math.sin(2 * phase), 18), (-36 - stride, -54),
              (10 + 62 * max(0, lift), 10 + 62 * max(0, -lift)))


# load, in, pull, last, settle
def tap(big, lean, front, last_arm):
    return [at(12, 24, 62, -96, 12, -26, -1.0, (4, 0), (-60, -30), (0, 20)),
            dict(big[5], pivot=(lean, 0, 0), thigh_L=(front, 0, 0),
                 upperarm_R=(-90 - lean, 0, 4)),
            big[6],
            dict(big[5], upperarm_R=(last_arm - 30, 0, 4), pivot=(30, 0, 0), spine=(0, -44, 0),
                 forearm_R=(0, 0, 0)),
            big[13]]


POSES = {
    "pl_ram": RAM, "pl_ram_tap": tap(RAM, 24, 36, -90), "pl_walk": [walk(i) for i in range(8)],
}

globals().update(B.shots(POSES, bare=tuple(POSES)))
