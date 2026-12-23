# the cyborg's weapons page, the arm that fires a core and draws it back hotter: poses (base.py says how)

import importlib.util
import os

_spec = importlib.util.spec_from_file_location(
    "base", os.path.join(os.path.dirname(os.path.abspath(__file__)), "base.py"))
B = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(B)
K, D, I = B.K, B.D, B.I


def pose(lean, turn, arm, elbow, z, cape, off=(20, -60), out=0, twist=0, legs=(-20, 20), shin=None):
    front, back = shin or (max(0, -legs[0]), max(0, legs[1] - 10))
    return D(pivot=(lean, 0, 0), spine=(twist, turn, 0), upperarm_R=(arm, 0, out),
             forearm_R=(elbow, 0, 0), upperarm_L=(off[0], 0, 0), forearm_L=(off[1], 0, 0),
             thigh_L=(legs[0], 0, 0), shin_L=(front, 0, 0), thigh_R=(legs[1], 0, 0),
             shin_R=(back, 0, 0), cape=(cape, 0, 0), cape_low=(cape * 0.5, 0, 0),
             root=("loc", 0, 0, z))


# aimed low in a crouch over the front knee, then the shot is let go with the shoulder
AIM = [
    pose(20, 22, -98, -4, -2.0, -8, off=(40, -90), legs=(-44, 36)),
    pose(26, 34, -100, -2, -1.6, 20, off=(70, -40), legs=(-50, 44)),
]
# thrown off his heels by it: folded round the arm in the air, heels dug in, one hand down, up
KICK = [
    pose(38, 24, -122, -2, 2.6, 80, off=(-110, -10), legs=(-80, -50), shin=(10, 20)),
    pose(26, 30, -104, -10, -2.6, 90, off=(70, -20), legs=(-66, 20)),
    pose(34, 16, -96, -10, -3.6, 60, off=(-40, -10), legs=(-84, 40)),
    pose(10, 14, -84, -20, -1.4, 30, legs=(-34, 24)),
]
# a walk with the arm held out low before him: six steps, the shoulders swing against the hips
STRIDE = [
    pose(12, 20, -78, -8, -1.0, 30, off=(36, -40), legs=(-34, 32), shin=(4, 20)),
    pose(8, 16, -76, -8, 0.0, 36, off=(20, -40), legs=(-18, 14), shin=(8, 50)),
    pose(8, 10, -78, -8, 0.2, 30, off=(-6, -40), legs=(4, -14), shin=(0, 60)),
    pose(12, 6, -80, -8, -1.0, 26, off=(-30, -40), legs=(32, -34), shin=(20, 4)),
    pose(8, 10, -78, -8, 0.0, 34, off=(-10, -40), legs=(14, -18), shin=(50, 8)),
    pose(8, 16, -76, -8, 0.2, 34, off=(16, -40), legs=(-14, 4), shin=(60, 0)),
]
# the dead arm hangs and pulls him down to its side
DEAD = [
    pose(16, -14, -22, -6, -1.2, 16, off=(-30, -70), legs=(-30, 26), shin=(4, 20)),
    pose(12, -10, -18, -8, 0.0, 20, off=(-20, -80), legs=(-12, 10), shin=(8, 50)),
    pose(12, -6, -20, -8, 0.2, 16, off=(0, -80), legs=(8, -14), shin=(0, 60)),
    pose(18, -10, -26, -6, -1.4, 10, off=(10, -70), legs=(28, -30), shin=(20, 4)),
    pose(12, -12, -20, -8, 0.0, 18, off=(-6, -80), legs=(12, -14), shin=(50, 8)),
    pose(12, -14, -18, -8, 0.2, 18, off=(-20, -80), legs=(-14, 6), shin=(60, 0)),
]
# nothing in it: the cough that jerks him, the mouth shaken out over the ground, the new core
# jolts home and he looks at it
COUGH = [
    pose(30, 26, -104, -8, -1.4, 40, off=(60, -80), legs=(-30, 30)),
    pose(26, 8, -62, -16, -1.0, -16, off=(-90, -50), legs=(-24, 26)),
    pose(-10, 26, -106, -30, 0.0, 26, off=(-90, -70), legs=(-28, 14)),
]
# the pour: the full pot far behind and low, swung through under him, out over the front knee,
# held out while it runs, the last drops thrown off
POUR = [
    pose(16, -40, 52, -16, -1.8, -10, off=(-70, -50), legs=(-36, 30)),
    pose(32, -64, 76, -6, -3.0, 14, off=(-96, -20), legs=(-54, 36)),
    pose(34, 20, -40, -2, -3.4, 70, off=(50, -40), legs=(-66, 46)),
    pose(24, 42, -88, -2, -2.6, 90, off=(90, -20), legs=(-70, 56)),
    pose(-14, 30, -112, -10, -0.6, 60, off=(60, -50), legs=(-40, 34)),
]
# the bar: the arm drawn back along the hip, the whole body behind the lunge, the heels dug in
# while it still pushes
LANCE = [
    pose(4, -46, 30, -84, -2.2, -8, off=(-90, -10), legs=(-34, 40)),
    pose(-6, -58, 44, -96, -3.0, 10, off=(-104, -4), legs=(-50, 46)),
    pose(46, 48, -122, -2, -2.6, 90, off=(100, -10), legs=(-76, 62)),
    pose(28, 40, -106, -4, -3.0, 70, off=(80, -20), legs=(-80, 50)),
]
# the quench: the arm pulled in, thrown up over the head on his toes, rammed into the ground with
# the whole back, rocked by what comes out round it, pulled out again
QUENCH = [
    pose(10, -10, -60, -90, -1.6, -6, off=(-60, -90), legs=(-30, 30)),
    pose(-20, 10, -150, -20, 1.0, -30, off=(-110, -20), out=14, legs=(-20, 40)),
    pose(44, 26, -92, -2, -3.6, 90, off=(80, -10), legs=(-70, 56)),
    pose(30, 34, -78, -6, -3.0, 60, off=(100, -20), legs=(-76, 50)),
    pose(18, 10, -70, -20, -2.4, 30, off=(-40, -20), legs=(-60, 40)),
]

# the dead arm lies with its mouth in the grass before him: he hangs back from it on straight arms
# and pulls it after him, step by step backwards
DRAG = [
    pose(-4, 24, -44, -2, -0.8, -18, off=(-30, -30), legs=(-30, 26), shin=(4, 30)),
    pose(-8, 22, -42, -2, 0.2, -24, off=(-34, -30), legs=(-14, 8), shin=(50, 4)),
    pose(-10, 20, -40, -2, 0.4, -20, off=(-36, -30), legs=(12, -16), shin=(40, 8)),
    pose(-2, 26, -46, -2, -1.0, -10, off=(-28, -30), legs=(26, -32), shin=(26, 4)),
    pose(-8, 22, -42, -2, 0.2, -20, off=(-34, -30), legs=(8, -14), shin=(4, 50)),
    pose(-10, 20, -40, -2, 0.4, -24, off=(-36, -30), legs=(-16, 12), shin=(8, 40)),
]
# the press that does nothing: dug in under it, heaved half up with the other hand on it, a jerk as
# the lock falls on nothing, let down again
DUD = [
    pose(22, 24, -48, -4, -1.8, -14, off=(-60, -40), legs=(-44, 34)),
    pose(2, 26, -78, -4, -1.4, 26, off=(-74, -36), legs=(-46, 30)),
    pose(-8, 20, -84, -8, -0.4, 44, off=(-60, -60), legs=(-40, 20)),
    pose(14, 22, -46, -4, -1.2, -20, off=(-10, -50), legs=(-38, 30)),
]
# off his heels away from a blow, the arm flung after him; down again low, one hand in the grass
HOP = [
    pose(34, 30, -70, -2, 2.0, 60, off=(-100, -10), legs=(-70, -46), shin=(20, 30)),
    pose(18, 24, -50, -2, -2.2, 30, off=(-60, -6), legs=(-58, 40)),
    pose(8, 22, -46, -4, -1.2, 0, off=(-36, -40), legs=(-42, 32)),
]
# the new core drops home: the arm tears him upright, over his head, then down into the aim
SNAP = [
    pose(-22, 14, -132, -6, 0.8, 50, off=(40, -30), legs=(-36, 20)),
    pose(-6, 20, -112, -4, -1.0, 36, off=(50, -60), legs=(-40, 28)),
]

POSES = {
    "ht_aim": AIM, "ht_kick": KICK, "ht_stride": STRIDE, "ht_dead": DEAD,
    "ht_cough": COUGH, "ht_pour": POUR, "ht_lance": LANCE, "ht_quench": QUENCH,
    "ht_drag": DRAG, "ht_dud": DUD, "ht_hop": HOP, "ht_snap": SNAP,
}

globals().update(B.shots(POSES))
