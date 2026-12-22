# the arsenal's rockets: poses (base.py says how)

import importlib.util
import os

_spec = importlib.util.spec_from_file_location(
    "base", os.path.join(os.path.dirname(os.path.abspath(__file__)), "base.py"))
B = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(B)
K, D = B.K, B.D

# off the crab in one hop back: pushed off, high with the knees up, feet reaching, caught low
HOP = [
    D(pivot=(26, 0, 0), spine=(4, -20, 0), thigh_L=(46, 0, 0), shin_L=(-4, 0, 0),
      thigh_R=(-6, 0, 0), shin_R=(40, 0, 0), upperarm_R=(-60, 0, 0), forearm_R=(-20, 0, 0),
      upperarm_L=(50, 0, -10), forearm_L=(-30, 0, 0), cape=(20, 0, 0), root=("loc", 0, 0, -1.6)),
    D(pivot=(22, 0, 0), spine=(8, -24, 0), thigh_L=(-60, 0, 0), shin_L=(70, 0, 0),
      thigh_R=(-24, 0, 0), shin_R=(76, 0, 0), upperarm_R=(-86, 0, 0), forearm_R=(-10, 0, 0),
      upperarm_L=(-60, 0, -10), forearm_L=(-20, 0, 0), cape=(-30, 0, 0), cape_low=(-20, 0, 0),
      root=("loc", 0, 0, 4.0)),
    D(pivot=(10, 0, 0), spine=(4, -10, 0), thigh_L=(-44, 0, 0), shin_L=(24, 0, 0),
      thigh_R=(14, 0, 0), shin_R=(30, 0, 0), upperarm_R=(-110, 0, 10), forearm_R=(-20, 0, 0),
      upperarm_L=(-90, 0, -20), forearm_L=(-20, 0, 0), cape=(-24, 0, 0), cape_low=(-30, 0, 0),
      root=("loc", 0, 0, 2.4)),
    D(pivot=(34, 0, 0), spine=(6, 0, 0), thigh_L=(-64, 0, 0), shin_L=(70, 0, 0),
      thigh_R=(24, 0, 0), shin_R=(40, 0, 0), upperarm_R=(-20, 0, 16), forearm_R=(-30, 0, 0),
      upperarm_L=(-40, 0, 0), forearm_L=(-10, 0, 0), cape=(-20, 0, 0), root=("loc", 0, 0, -3.0)),
]

# the back held out like a launch rail: bowed low, hammered lower by each start, up, the throw
BOW = [
    D(pivot=(44, 0, 0), spine=(8, 0, 0), thigh_L=(-60, 0, 0), shin_L=(56, 0, 0),
      thigh_R=(4, 0, 0), shin_R=(30, 0, 0), upperarm_R=(-30, 0, 16), forearm_R=(-50, 0, 0),
      upperarm_L=(-50, 0, -10), forearm_L=(-30, 0, 0), cape=(-10, 0, 0),
      root=("loc", 0, 0, -2.2)),
    D(pivot=(60, 0, 0), spine=(14, 0, 0), thigh_L=(-78, 0, 0), shin_L=(74, 0, 0),
      thigh_R=(-4, 0, 0), shin_R=(46, 0, 0), upperarm_R=(-44, 0, 18), forearm_R=(-40, 0, 0),
      upperarm_L=(-66, 0, -10), forearm_L=(-20, 0, 0), cape=(26, 0, 0), cape_low=(20, 0, 0),
      root=("loc", 0, 0, -3.8)),
    D(pivot=(-6, 0, 0), spine=(-8, 26, 0), thigh_L=(-20, 0, 0), shin_L=(10, 0, 0),
      thigh_R=(22, 0, 0), shin_R=(8, 0, 0), upperarm_R=(-168, 0, 0), forearm_R=(-6, 0, 0),
      upperarm_L=(36, 0, -12), forearm_L=(-40, 0, 0), cape=(-10, 0, 0), root=("loc", 0, 0, 0)),
    dict(K.SET, pivot=(26, 0, 0), spine=(10, -34, 0), thigh_L=(36, 0, 0), thigh_R=(-42, 0, 0),
         shin_R=(12, 0, 0), upperarm_R=(-118, 0, 0), forearm_R=(-2, 0, 0),
         upperarm_L=(60, 0, -10), forearm_L=(-20, 0, 0), cape=(50, 0, 0), cape_low=(24, 0, 0),
         root=("loc", 0, 0, -1.0)),
    dict(K.SET, pivot=(20, 0, 0), spine=(8, -28, 0), thigh_L=(32, 0, 0), thigh_R=(-36, 0, 0),
         shin_R=(12, 0, 0), upperarm_R=(-110, 0, 0), forearm_R=(-4, 0, 0),
         upperarm_L=(48, 0, -10), forearm_L=(-30, 0, 0), cape=(30, 0, 0),
         root=("loc", 0, 0, -1.0)),
]

# the arm as a launch tube, the flesh hand under it: swung up, aimed, thrown up, thrown far back
TUBE = [
    D(pivot=(14, 0, 0), spine=(0, 20, 0), thigh_L=(-30, 0, 0), shin_L=(30, 0, 0),
      thigh_R=(22, 0, 0), shin_R=(16, 0, 0), upperarm_R=(20, 0, 10), forearm_R=(-80, 0, 0),
      upperarm_L=(-60, 0, 10), forearm_L=(-40, 0, 0), cape=(-6, 0, 0), root=("loc", 0, 0, -1.4)),
    D(pivot=(14, 0, 0), spine=(2, -16, 0), thigh_L=(-44, 0, 0), shin_L=(40, 0, 0),
      thigh_R=(30, 0, 0), shin_R=(10, 0, 0), upperarm_R=(-112, 0, 0), forearm_R=(-2, 0, 0),
      upperarm_L=(-80, 0, 20), forearm_L=(-16, 0, 0), cape=(8, 0, 0), root=("loc", 0, 0, -1.8)),
    D(pivot=(-6, 0, 0), spine=(-6, -6, 0), thigh_L=(-32, 0, 0), shin_L=(20, 0, 0),
      thigh_R=(26, 0, 0), shin_R=(26, 0, 0), upperarm_R=(-116, 0, 0), forearm_R=(-10, 0, 0),
      upperarm_L=(-100, 0, 20), forearm_L=(-24, 0, 0), cape=(34, 0, 0), cape_low=(20, 0, 0),
      root=("loc", 0, 0, -1.4)),
    D(pivot=(-22, 0, 0), spine=(-12, 14, 0), thigh_L=(-42, 0, 0), shin_L=(6, 0, 0),
      thigh_R=(30, 0, 0), shin_R=(44, 0, 0), upperarm_R=(-126, 0, 0), forearm_R=(-8, 0, 0),
      upperarm_L=(40, 0, -30), forearm_L=(-20, 0, 0), cape=(50, 0, 0), cape_low=(30, 0, 0),
      root=("loc", 0, 0, -1.6)),
    D(pivot=(8, 0, 0), spine=(0, -8, 0), thigh_L=(-14, 0, 0), shin_L=(10, 0, 0),
      thigh_R=(16, 0, 0), shin_R=(10, 0, 0), upperarm_R=(-40, 0, 8), forearm_R=(-60, 0, 0),
      upperarm_L=(10, 0, -10), forearm_L=(-40, 0, 0), cape=(10, 0, 0), root=("loc", 0, 0, -0.6)),
]

# the arm swung from below, flat over the ground, on one knee; then up and away
LOW = [
    D(pivot=(30, 0, 0), spine=(4, 36, 0), thigh_L=(-60, 0, 0), shin_L=(60, 0, 0),
      thigh_R=(30, 0, 0), shin_R=(30, 0, 0), upperarm_R=(66, 0, 10), forearm_R=(-10, 0, 0),
      upperarm_L=(-60, 0, 0), forearm_L=(-30, 0, 0), cape=(-6, 0, 0), root=("loc", 0, 0, -3.0)),
    D(pivot=(46, 0, 0), spine=(8, -36, 0), thigh_L=(-84, 0, 0), shin_L=(66, 0, 0),
      thigh_R=(36, 0, 0), shin_R=(16, 0, 0), upperarm_R=(-124, 0, 0), forearm_R=(-2, 0, 0),
      upperarm_L=(50, 0, -20), forearm_L=(-20, 0, 0), cape=(50, 0, 0), cape_low=(20, 0, 0),
      root=("loc", 0, 0, -4.4)),
    D(pivot=(30, 0, 0), spine=(4, -22, 0), thigh_L=(-76, 0, 0), shin_L=(76, 0, 0),
      thigh_R=(24, 0, 0), shin_R=(50, 0, 0), upperarm_R=(-124, 0, 0), forearm_R=(-14, 0, 0),
      upperarm_L=(44, 0, -20), forearm_L=(-30, 0, 0), cape=(24, 0, 0), root=("loc", 0, 0, -4.2)),
    D(pivot=(4, 0, 0), spine=(-4, 20, 0), thigh_L=(-16, 0, 0), shin_L=(10, 0, 0),
      thigh_R=(16, 0, 0), shin_R=(6, 0, 0), upperarm_R=(30, 0, 16), forearm_R=(-6, 0, 0),
      upperarm_L=(20, 0, -10), forearm_L=(-30, 0, 0), cape=(-16, 0, 0), root=("loc", 0, 0, -0.4)),
    D(pivot=(18, 0, 0), spine=(8, 0, 0), thigh_L=(-26, 0, 0), shin_L=(24, 0, 0),
      thigh_R=(20, 0, 0), shin_R=(20, 0, 0), upperarm_R=(24, 0, 10), forearm_R=(-30, 0, 0),
      upperarm_L=(10, 0, -10), forearm_L=(-40, 0, 0), cape=(-50, 0, 0), cape_low=(-36, 0, 0),
      root=("loc", 0, 0, -1.2)),
]


# the fist held high, the hips going round under it
def whirl(lean, twist, low, raised):
    return D(pivot=(lean, 0, 0), spine=(-6, twist, 0), thigh_L=(-26 - lean, 0, 0),
             shin_L=(24, 0, 0), thigh_R=(24 - lean / 2, 0, 0), shin_R=(20, 0, 0),
             upperarm_R=(raised - lean, 0, 0), forearm_R=(-8, 0, 0), upperarm_L=(30, 0, -26),
             forearm_L=(-30, 0, 0), cape=(lean * 2, 0, 0), cape_low=(lean, 0, 0),
             root=("loc", 0, 0, low))


SLING = [
    D(pivot=(28, 0, 0), spine=(4, 34, 0), thigh_L=(-44, 0, 0), shin_L=(46, 0, 0),
      thigh_R=(24, 0, 0), shin_R=(30, 0, 0), upperarm_R=(60, 0, 8), forearm_R=(-20, 0, 0),
      upperarm_L=(-50, 0, 0), forearm_L=(-40, 0, 0), cape=(-8, 0, 0), root=("loc", 0, 0, -2.4)),
    whirl(14, -20, -1.6, -130), whirl(2, -8, -0.4, -146), whirl(-14, 12, -0.8, -140),
    whirl(0, -6, -2.2, -120),
    D(pivot=(30, 0, 0), spine=(10, -36, 0), thigh_L=(-56, 0, 0), shin_L=(40, 0, 0),
      thigh_R=(34, 0, 0), shin_R=(8, 0, 0), upperarm_R=(-120, 0, 0), forearm_R=(-2, 0, 0),
      upperarm_L=(56, 0, -14), forearm_L=(-20, 0, 0), cape=(56, 0, 0), cape_low=(26, 0, 0),
      root=("loc", 0, 0, -1.8)),
]

POSES = {"rk_hop": HOP, "rk_bow": BOW, "rk_tube": TUBE, "rk_low": LOW, "rk_sling": SLING}

globals().update(B.shots(POSES, arm=("rk_tube", "rk_sling")))
