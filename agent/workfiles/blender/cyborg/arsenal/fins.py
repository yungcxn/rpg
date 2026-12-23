# the rockets on his back, a passive of every weapon: the poses of the fight under them (base.py
# says how)

import importlib.util
import math
import os

_spec = importlib.util.spec_from_file_location(
    "base", os.path.join(os.path.dirname(os.path.abspath(__file__)), "base.py"))
B = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(B)
K, D, I = B.K, B.D, B.I

# off the crab in one low hop back: pushed off, knees up, feet reaching, caught low
HOP = [
    D(pivot=(26, 0, 0), spine=(4, -20, 0), thigh_L=(46, 0, 0), shin_L=(-4, 0, 0),
      thigh_R=(-6, 0, 0), shin_R=(40, 0, 0), upperarm_R=(-60, 0, 0), forearm_R=(-20, 0, 0),
      upperarm_L=(50, 0, -10), forearm_L=(-30, 0, 0), cape=(20, 0, 0), root=("loc", 0, 0, -1.6)),
    D(pivot=(22, 0, 0), spine=(8, -24, 0), thigh_L=(-60, 0, 0), shin_L=(70, 0, 0),
      thigh_R=(-24, 0, 0), shin_R=(76, 0, 0), upperarm_R=(-86, 0, 0), forearm_R=(-10, 0, 0),
      upperarm_L=(-60, 0, -10), forearm_L=(-20, 0, 0), cape=(-30, 0, 0), cape_low=(-20, 0, 0),
      root=("loc", 0, 0, 2.4)),
    D(pivot=(10, 0, 0), spine=(4, -10, 0), thigh_L=(-44, 0, 0), shin_L=(24, 0, 0),
      thigh_R=(14, 0, 0), shin_R=(30, 0, 0), upperarm_R=(-34, 0, 10), forearm_R=(-14, 0, 0),
      upperarm_L=(-90, 0, -20), forearm_L=(-20, 0, 0), cape=(-24, 0, 0), cape_low=(-30, 0, 0),
      root=("loc", 0, 0, 1.2)),
    D(pivot=(34, 0, 0), spine=(6, 0, 0), thigh_L=(-64, 0, 0), shin_L=(70, 0, 0),
      thigh_R=(24, 0, 0), shin_R=(40, 0, 0), upperarm_R=(-20, 0, 16), forearm_R=(-30, 0, 0),
      upperarm_L=(-40, 0, 0), forearm_L=(-10, 0, 0), cape=(-20, 0, 0), root=("loc", 0, 0, -3.0)),
]


# the row is full: bowed under it, the rack turned to the sky, blade low ahead; jolted by each start
def loaded(sunk):
    return D(pivot=(38 + 3 * sunk, 0, 0), spine=(8, -14, 0), thigh_L=(-58, 0, 0),
             shin_L=(62 + 4 * sunk, 0, 0), thigh_R=(22, 0, 0), shin_R=(40 + 4 * sunk, 0, 0),
             upperarm_R=(-112, 0, 16), forearm_R=(-10, 0, 0), upperarm_L=(-40, 0, -26),
             forearm_L=(-40, 0, 0), cape=(-14 + 5 * sunk, 0, 0), cape_low=(-10, 0, 0),
             root=("loc", 0, 0, -1.4 - 0.7 * sunk))


# on through his own barrage: long low steps, the blade trailing, the cape thrown back by the blasts
def stride(i):
    phase = 2 * math.pi * i / 6
    reach = math.sin(phase)
    lift_r, lift_l = max(0.0, math.cos(phase)), max(0.0, -math.cos(phase))
    return D(pivot=(17, 0, 0), spine=(2, 14 * reach, 0), thigh_R=(-46 * reach, 0, 0),
             shin_R=(12 + 52 * lift_r, 0, 0), thigh_L=(46 * reach, 0, 0),
             shin_L=(12 + 52 * lift_l, 0, 0), upperarm_R=(62 + 12 * reach, 0, 14),
             forearm_R=(-6, 0, 0), upperarm_L=(-34 * reach, 0, -14), forearm_L=(-46, 0, 0),
             cape=(46 + 12 * math.sin(2 * phase), 0, 0),
             cape_low=(26 - 14 * math.sin(2 * phase), 0, 0),
             root=("loc", 0, 0, -1.0 + 0.9 * abs(math.cos(phase))))


POSES = {"rk_hop": HOP, "rk_load": [loaded(0), loaded(1)],
         "rk_stride": [stride(i) for i in range(6)]}

globals().update(B.shots(POSES))
