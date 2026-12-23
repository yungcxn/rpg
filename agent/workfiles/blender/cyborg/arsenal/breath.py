# the cyborg's weapons page, the punch's heavy: poses (base.py says how)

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


# in the order of Stance in cyborg_arsenal/breath/puncher.zig, which holds the arm of each
BLOW = [
    # wait, wait on the other foot, cock, dive
    at(20, 30, 70, -100, 34, -30, -2.2, (4, 0), (-70, -50), (40, 24)),
    at(18, 26, 70, -100, -18, 26, -2.0, (8, 4), (-60, -60), (14, 46)),
    at(34, 50, 96, -112, 48, -44, -3.4, (-10, 0), (-96, -30), (70, 28)),
    at(56, 14, 40, -80, 70, -60, -3.6, (72, 36), (40, -70), (44, 8)),
    # sink, bury, wrench
    at(44, -40, -70, -10, 66, -58, -3.4, (56, 26), (84, -50), (40, 6)),
    at(58, -58, -80, 0, -66, 66, -3.2, (80, 40), (104, -30), (10, 34)),
    at(-16, 30, 40, -100, 46, -14, -1.6, (-20, -10), (40, -70), (30, 40)),
    # reach, haul, haul deeper, full
    at(30, -36, -90, 0, 54, -48, -2.2, (36, 16), (-60, -20), (34, 10)),
    at(-18, -10, -80, -20, 62, -10, -2.8, (30, 26), (-70, -30), (16, 50)),
    at(-32, 14, -50, -70, 74, -2, -3.8, (50, 40), (-90, -20), (14, 66)),
    at(-8, 44, 70, -110, 40, -34, -1.8, (-10, 0), (-50, -80), (24, 24)),
    # press, lift
    at(46, -34, -80, 0, 44, -50, -3.0, (40, 20), (-50, -30), (40, 6)),
    at(10, 26, 30, -100, 34, -36, -0.4, (10, 4), (-30, -60), (16, 14)),
    # sky, sky on the other foot, ram, recoil, settle
    at(-12, 34, -172, -50, 34, -26, -1.0, (20, 10), (-60, -40), (18, 10)),
    at(-10, 30, -172, -50, -24, 32, -0.8, (26, 14), (-40, -50), (10, 26)),
    at(58, -54, -92, 0, 72, -66, -1.8, (88, 46), (100, -16), (18, 4)),
    at(-6, -14, -84, -12, 30, -20, -1.0, (-26, -10), (48, -40), (6, 26)),
    at(14, -4, -40, -50, 20, -26, -0.8, (16, 0)),
]

# the ram's walk under the fist in the sky
def walk(i):
    phase = 2 * math.pi * i / 8
    stride, lift = 42 * math.sin(phase), math.cos(phase)
    return at(-3 + 4 * math.cos(2 * phase), 32 - 9 * math.sin(phase), -168 + 3 * lift, -48,
              6 + stride, 6 - stride, 0.5 - 1.7 * abs(math.sin(phase)),
              (44 + 12 * math.sin(2 * phase), 18), (-36 - stride, -54),
              (10 + 62 * max(0, lift), 10 + 62 * max(0, -lift)))


POSES = {"br_blow": BLOW, "br_walk": [walk(i) for i in range(8)]}

globals().update(B.shots(POSES, bare=tuple(POSES)))
