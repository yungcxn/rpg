# the arsenal's cannon heavies: poses (base.py says how). spine below zero draws the machine
# shoulder back, above zero brings it to the front, so the arm shows past the chest

import importlib.util
import os

_spec = importlib.util.spec_from_file_location(
    "base", os.path.join(os.path.dirname(os.path.abspath(__file__)), "base.py"))
B = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(B)
K, D = B.K, B.D


def pose(lean, turn, arm, elbow, z, cape, off=(20, -60), out=0, twist=0, legs=(-20, 20)):
    return D(pivot=(lean, 0, 0), spine=(twist, turn, 0), upperarm_R=(arm, 0, out),
             forearm_R=(elbow, 0, 0), upperarm_L=(off[0], 0, 0), forearm_L=(off[1], 0, 0),
             thigh_L=(legs[0], 0, 0), shin_L=(max(0, -legs[0]), 0, 0),
             thigh_R=(legs[1], 0, 0), shin_R=(max(0, legs[1] - 10), 0, 0), cape=(cape, 0, 0),
             cape_low=(cape * 0.5, 0, 0), root=("loc", 0, 0, z))


# the ball set into the air: drawn in, pushed out, let go of
PUSH = [
    pose(4, -30, 40, -100, -1.2, 0),
    pose(20, 26, -96, -2, -0.8, 40),
    pose(2, 14, -78, -30, -0.2, 10),
]
# planted: the fist filling at the hip, coiled, straight out of the hips, held, drawn back
JAB = [
    pose(4, -36, 50, -96, -1.0, 0, off=(-60, -30)),
    pose(-8, -56, 64, -108, -1.6, -14, off=(-80, -10)),
    pose(22, 34, -84, -2, -1.2, 70, off=(60, -80)),
    pose(16, 28, -84, -4, -1.0, 30, off=(50, -90)),
    pose(6, 6, -50, -60, -0.5, 8),
]
# the backfist: the fist drawn across to the far shoulder, his back shown, whipped out and past
BACKFIST = [
    pose(2, -60, -60, -110, -1.0, -8, out=-40),
    pose(-10, -110, -70, -120, -1.7, -24, out=-50),
    pose(-2, 20, -96, -2, -1.0, 70, off=(60, -20)),
    pose(-12, 60, -100, -4, -0.8, 40, off=(50, -30), out=20),
]
# the great one: low, the fist far behind, a hook up out of the ground through the ball, held high
DEEP = [
    pose(16, -44, 56, -50, -1.6, -4, off=(-70, -20)),
    pose(34, -64, 80, -14, -2.6, 16, off=(-90, -4)),
    pose(0, 30, -110, -4, -0.6, 80, off=(60, -40)),
    pose(-14, 34, -150, -4, 0.6, 20, off=(70, -40)),
]
# thrown ahead by his own blast: aimed low behind, folded over the shove, the tuck, one knee and a
# hand on the ground, the look back, up
KNEE = [
    pose(26, -16, 80, -2, -2.0, -8, off=(-40, -50), legs=(-44, 22)),
    pose(66, 0, 72, -2, 3.0, 60, off=(-120, -20), out=10),
    pose(30, 10, 40, -40, 2.4, -40, off=(-80, -30), legs=(-60, 60)),
    pose(34, 26, -30, -6, -3.4, 90, off=(70, -20), legs=(-70, 70)),
    pose(6, -40, 40, -80, -3.0, -10, off=(-40, -60), legs=(-70, 70)),
    pose(12, 0, -20, -60, -1.2, 8),
]
# into the ground: the hop, the arm driven down, bent over it, the arm torn up
MOLE = [
    pose(2, 20, -160, -10, 3.4, -30, off=(50, -40), legs=(-40, 40)),
    pose(38, 24, -34, -2, -2.4, -50, off=(110, -10), twist=8, legs=(-50, 30)),
    pose(26, 20, -30, -20, -1.6, 20, off=(60, -60), legs=(-40, 30)),
    pose(-14, 30, -150, -8, 0.4, 40, off=(60, -50)),
]
# the clap of air: breath drawn, the shove, driven back on his heels twice
CLAP = [
    pose(-16, -60, 70, -60, -1.4, -40, off=(40, -70)),
    pose(30, 34, -80, -2, -1.4, 90, off=(-96, -2)),
    pose(-26, 24, -66, -6, -1.0, 80, off=(-20, -30)),
    pose(-12, 18, -70, -20, -1.6, 50, off=(10, -50)),
]
# the marble: held up to the eye, sent off with a push, the open hand held out, the fist closed on
# it and drawn in
FLICK = [
    pose(-4, 16, -60, -80, 0, 0),
    pose(10, 24, -88, -4, -0.4, 16),
    pose(4, 34, -100, -14, -0.6, 6, off=(-20, -90)),
    pose(-10, -20, -20, -116, -1.4, -20, off=(40, -40)),
]

POSES = {
    "cn_push": PUSH, "cn_jab": JAB, "cn_backfist": BACKFIST, "cn_deep": DEEP, "cn_knee": KNEE,
    "cn_mole": MOLE, "cn_clap": CLAP, "cn_flick": FLICK,
}

globals().update(B.shots(POSES))
