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
# back a step at a time, his front and the arm stay on the foe: the stride run the other way
BACK = [dict(f, pivot=(f["pivot"][0] - 12, 0, 0)) for f in reversed(STRIDE)]
# the kick turned round: down in the blocks with the arm thrust out behind him, wound tighter;
# shot off shoulder first, flat over the grass; the next kick takes him; both heels planted
RAM = [
    pose(20, 34, 92, -4, -2.4, -10, off=(-60, -100), legs=(-60, 40)),
    pose(30, 38, 104, -2, -3.8, 10, off=(-70, -116), legs=(-84, 50), shin=(90, 20)),
    pose(58, 44, 76, -2, 1.2, 96, off=(-60, -120), legs=(-30, 70), shin=(50, 10)),
    pose(50, 60, 84, -2, 0.6, 100, off=(-74, -110), legs=(-76, 60), shin=(80, 14)),
    pose(-16, 20, 40, -10, -3.0, 40, off=(-100, -30), legs=(-80, 24), shin=(20, 60)),
    pose(6, 10, 10, -10, -1.8, 20, off=(-50, -40), legs=(-46, 34)),
]
# the fuse: the arm set low at their feet; blown back folded in the air, then on one knee with a
# hand in the grass while his heels plough; up, he looks along it
FUSE = [
    pose(34, 20, -62, -4, -3.0, -10, off=(50, -90), legs=(-62, 40)),
    pose(52, 26, -128, -2, 4.0, 96, off=(-126, -6), legs=(-94, -70), shin=(6, 14)),
    pose(40, 34, -84, -10, -3.4, 90, off=(-40, -4), legs=(-84, 46), shin=(6, 70)),
    pose(30, 30, -40, -10, -4.2, 40, off=(-36, -4), legs=(-88, 30), shin=(70, 90)),
    pose(18, 26, -34, -10, -4.2, 14, off=(-30, -40), legs=(-88, 24), shin=(84, 96)),
    pose(36, 34, -42, -10, -4.6, 26, off=(-44, -2), legs=(-94, 28), shin=(78, 94)),
    pose(8, 18, -30, -12, -3.8, 28, off=(-10, -60), legs=(-82, 26), shin=(80, 92)),
]
# the sky: the arm swung up from low, straight over him; hammered down into the earth by it; on
# one knee, his face after it
SKY = [
    pose(20, 10, -30, -10, -2.4, -8, off=(-40, -70), legs=(-44, 34)),
    pose(-12, 14, -172, -2, 0.8, -20, off=(30, -30), legs=(-24, 22)),
    pose(20, 14, -168, -6, -6.4, 100, off=(60, -20), legs=(-104, 60), shin=(110, 80)),
    pose(4, 14, -150, -20, -5.0, 40, off=(-20, -50), legs=(-90, 30), shin=(88, 100)),
    pose(8, 16, -56, -10, -3.8, 14, off=(-20, -60), legs=(-74, 28), shin=(70, 80)),
    pose(2, 0, -44, -10, -3.4, 24, off=(-112, -8), legs=(-70, 30), shin=(66, 82)),
    pose(30, -6, -40, -10, -4.4, 60, off=(-62, -2), legs=(-84, 36), shin=(74, 90)),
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
    "ht_aim": AIM, "ht_kick": KICK, "ht_stride": STRIDE, "ht_back": BACK,
    "ht_ram": RAM, "ht_fuse": FUSE, "ht_sky": SKY,
    "ht_drag": DRAG, "ht_dud": DUD, "ht_hop": HOP, "ht_snap": SNAP,
}

globals().update(B.shots(POSES))
