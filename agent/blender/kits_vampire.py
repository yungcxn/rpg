# kit mockups for the vampire (review 2026-12-04-forms-kits, kb/forms-plan.txt): short moves
# on vampire.py's rig (h with the red collar, the user's pick), one action per option, one shot
# per action with a key at every game frame (6 ticks apart). poses only: mist, wisps, the
# drain, the dummy and travel are 2d overlays composed by px page (agent/tools/px/page.zig). the
# shadow step ends facing left (behind the dummy, which faces the hero). mockups, not final.
# export: blender -b --factory-startup -P agent/blender/export.py -- agent/blender/kits_vampire.py
#         /tmp/kits_vampire.tri (vampire.py itself is loaded, never changed)

import importlib.util
import os

_spec = importlib.util.spec_from_file_location(
    "vampire", os.path.join(os.path.dirname(os.path.abspath(__file__)), "vampire.py"))
V = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(V)

CELL, GROUND, TILT, BONES, PARTS = V.CELL, V.GROUND, V.TILT, V.BONES, V.PARTS
MARKS = {"face": "face", "hand": "hand.R", "neck": "neck"}
pose = V.pose

STEP = 6
BASES = {"mist": 30000, "shadow": 31000, "latch": 32000, "heal": 33000, "reach": 34000,
         "reach2": 35000}
# the closed cloak (idle, hunched: the arms hidden under it) and the open one (arms out)
NOWINGS = V.HIDDEN + V.WINGS
WINGED = []


def D(**kw):
    return kw


STAND = D()
HUNCH = D(root=("loc", 0, 0, -0.8), spine=(14, 0, 0), neck=(-8, 0, 0),
          upperarm_L=(-30, 0, -10), upperarm_R=(-30, 0, 10), forearm_L=(-60, 0, 0),
          forearm_R=(-60, 0, 0), cape=(12, 0, 0))
FLARE = D(root=("loc", 0, 0, 2.2), spine=(-8, 0, 0), neck=(-6, 0, 0),
          upperarm_L=(0, 0, -95), upperarm_R=(0, 0, 95), forearm_L=(0, 0, -15),
          forearm_R=(0, 0, 15), cape=(-28, 0, 0), drape=("scale", 1.1),
          thigh_L=(-10, 0, -6), thigh_R=(-10, 0, 6), shin_L=(20, 0, 0), shin_R=(20, 0, 0))
SETTLE = D(root=("loc", 0, 0, 1.2), spine=(-4, 0, 0), upperarm_L=(0, 0, -70),
           upperarm_R=(0, 0, 70), forearm_L=(0, 0, -30), forearm_R=(0, 0, 30),
           cape=(-18, 0, 0), drape=("scale", 1.05))

# the lunge: a deep crouch with the talons drawn back, then one arm driven out
COIL = D(root=("loc", 0, 0, -1.2), pivot=(18, 0, 0), upperarm_R=(30, 0, 10),
         forearm_R=(-90, 0, 0), upperarm_L=(-30, 0, -20), thigh_L=(-40, 0, 0),
         shin_L=(40, 0, 0), thigh_R=(-10, 0, 0), shin_R=(30, 0, 0), cape=(-14, 0, 0),
         cape_low=(-8, 0, 0))
LUNGE = D(root=("loc", 0, 0, -1.4), pivot=(34, 0, 0), neck=(-18, 0, 0),
          upperarm_R=(-92, 0, 0), forearm_R=(-4, 0, 0), upperarm_L=(36, 0, -30),
          forearm_L=(-30, 0, 0), thigh_L=(-56, 0, 0), shin_L=(30, 0, 0), thigh_R=(30, 0, 0),
          shin_R=(20, 0, 0), cape=(-56, 0, 0), cape_low=(-28, 0, 0))
# holding: the arm up and forward with the robot, the other arm a counterweight
HOLD = D(root=("loc", 0, 0, -1.0), pivot=(22, 0, 0), neck=(-14, 0, 0),
         upperarm_R=(-100, 0, 0), forearm_R=(-26, 0, 0), upperarm_L=(30, 0, -22),
         forearm_L=(-40, 0, 0), thigh_L=(-36, 0, 0), shin_L=(24, 0, 0), thigh_R=(20, 0, 0),
         shin_R=(14, 0, 0), cape=(-30, 0, 0), cape_low=(-16, 0, 0))
HOLD2 = dict(HOLD, neck=(-18, 0, 0), pivot=(24, 0, 0), upperarm_R=(-104, 0, 0),
             cape=(-36, 0, 0), root=("loc", 0, 0, -1.2))
# the rend: wound up at the shoulder, then driven through
WIND = D(root=("loc", 0, 0, -1.0), pivot=(14, 0, 0), upperarm_R=(40, 0, 14),
         forearm_R=(-110, 0, 0), upperarm_L=(-40, 0, -16), forearm_L=(-30, 0, 0),
         thigh_L=(-26, 0, 0), thigh_R=(16, 0, 0), shin_R=(10, 0, 0), cape=(-12, 0, 0))
RAKE = D(root=("loc", 0, 0, -1.4), pivot=(30, 0, 0), neck=(-12, 0, 0),
         upperarm_R=(-96, 0, 0), forearm_R=(-6, 0, 0), upperarm_L=(40, 0, -30),
         forearm_L=(-30, 0, 0), thigh_L=(-52, 0, 0), shin_L=(30, 0, 0), thigh_R=(30, 0, 0),
         shin_R=(20, 0, 0), cape=(-50, 0, 0), cape_low=(-26, 0, 0))

# the drain with the hand (round 2): one arm reaching out, palm open (base); both arms out and
# the cloak flared (enhanced)
RISE = D(root=("loc", 0, 0, -0.4), pivot=(10, 0, 0), upperarm_R=(-50, 0, 6),
         forearm_R=(-40, 0, 0), upperarm_L=(-20, 0, -14), cape=(-8, 0, 0))
REACH = D(root=("loc", 0, 0, -0.8), pivot=(16, 0, 0), neck=(-10, 0, 0), upperarm_R=(-96, 0, 0),
          forearm_R=(-2, 0, 0), upperarm_L=(18, 0, -26), forearm_L=(-30, 0, 0),
          thigh_L=(-24, 0, 0), shin_L=(16, 0, 0), thigh_R=(14, 0, 0), shin_R=(10, 0, 0),
          cape=(-24, 0, 0), cape_low=(-12, 0, 0))
REACH_B = dict(REACH, upperarm_R=(-102, 0, 0), pivot=(20, 0, 0), cape=(-30, 0, 0))
REACH2 = D(root=("loc", 0, 0, -0.6), pivot=(16, 0, 0), neck=(-12, 0, 0),
           upperarm_R=(-96, 0, 4), forearm_R=(-2, 0, 0), upperarm_L=(-96, 0, -4),
           forearm_L=(-2, 0, 0), thigh_L=(-26, 0, 0), shin_L=(18, 0, 0), thigh_R=(16, 0, 0),
           shin_R=(10, 0, 0), cape=(-40, 0, 0), cape_low=(-20, 0, 0), drape=("scale", 1.08))
REACH2_B = dict(REACH2, pivot=(20, 0, 0), cape=(-48, 0, 0), neck=(-16, 0, 0))

LISTS = {
    "reach": ([STAND, RISE, REACH, REACH_B, REACH, REACH_B, REACH, RISE, SETTLE, STAND], "right",
              [NOWINGS] + [WINGED] * 8 + [NOWINGS]),
    "reach2": ([STAND, RISE, REACH2, REACH2_B, REACH2, REACH2_B, REACH2, RISE, SETTLE, STAND],
               "right", [NOWINGS] + [WINGED] * 8 + [NOWINGS]),
    "mist": ([STAND, HUNCH, FLARE, STAND, STAND, FLARE, SETTLE, STAND], "right",
             [NOWINGS, NOWINGS, WINGED, NOWINGS, NOWINGS, WINGED, WINGED, NOWINGS]),
    "latch": ([STAND, COIL, LUNGE, HOLD, HOLD2, HOLD, HOLD2, HOLD, dict(HOLD, neck=(-6, 0, 0)),
               STAND], "right",
              [NOWINGS] + [WINGED] * 8 + [NOWINGS]),
    "heal": ([STAND, WIND, RAKE, RAKE, dict(RAKE, upperarm_R=(-80, 0, 0), pivot=(20, 0, 0)),
              dict(HUNCH, spine=(6, 0, 0)), STAND, STAND], "right",
             [NOWINGS] + [WINGED] * 4 + [NOWINGS] * 3),
}
ACTIONS = dict(V.ACTIONS)
SHOTS = []
for name, (frames, facing, hid) in LISTS.items():
    base = BASES[name]
    ACTIONS[name] = [(base + STEP * i, pose(**f)) for i, f in enumerate(frames)]
    SHOTS.append((f"kit_{name}", name, facing, [base + STEP * i for i in range(len(frames))],
                  hid))
# the shadow step: the first frames facing right, the arrival facing left (two shots, one
# action: the pose keys are the mist step's)
SH = [STAND, HUNCH, STAND, STAND, FLARE, SETTLE, STAND, STAND]
base = BASES["shadow"]
ACTIONS["shadow"] = [(base + STEP * i, pose(**f)) for i, f in enumerate(SH)]
ticks = [base + STEP * i for i in range(len(SH))]
SHOTS.append(("kit_shadow_r", "shadow", "right", ticks,
              [NOWINGS, NOWINGS, NOWINGS, NOWINGS, WINGED, WINGED, NOWINGS, NOWINGS]))
SHOTS.append(("kit_shadow_l", "shadow", "left", ticks,
              [NOWINGS, NOWINGS, NOWINGS, NOWINGS, WINGED, WINGED, NOWINGS, NOWINGS]))
