# poses for the cyborg's idea page (agent/plans/form-cyborg.txt): the game's walk and dash, the
# picked weapon kits (kits.py) and the few new moves, facing right, one shot an action; `bare_`
# shots hide the machine arm, `arm_` shows it alone. marks: the shoulder plate, both hands.
# mockups, not final art. rendered by: zig build px -- kitframes cyborg_ideas

import importlib.util
import os

_here = os.path.dirname(os.path.abspath(__file__))


def load(name):
    spec = importlib.util.spec_from_file_location(name, os.path.join(_here, name + ".py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


G = load("game")
K = G.K
C = K.C
D = K.D

CELL, GROUND, TILT, PARTS, BONES = K.CELL, K.GROUND, K.TILT, K.PARTS, K.BONES
MARKS = dict(K.MARKS, paul="upperarm.R", hand_l="hand.L")
HEAD = K.HEAD
ARM = [p[0] for p in PARTS if p[1] in C.ARM_SIDE]
REST = [p[0] for p in PARTS if p[1] not in C.ARM_SIDE]

STEP = 10


# legs of the run under a body that drags the blade behind
def drag(i):
    legs = K.run(i)
    return dict(legs, pivot=(24, 0, 0), spine=(0, 26, 0), upperarm_R=(64, 0, 10),
                forearm_R=(-14, 0, 0), upperarm_L=(-50, 0, -6), forearm_L=(-60, 0, 0),
                cape=(44, 0, 0), cape_low=(20, 0, 0))


# the blade dragged up and over: low behind, through the front, high, held
RISE = [
    D(pivot=(30, 0, 0), spine=(4, 30, 0), thigh_L=(-36, 0, 0), shin_L=(46, 0, 0),
      thigh_R=(26, 0, 0), shin_R=(20, 0, 0), upperarm_R=(56, 0, 8), forearm_R=(-12, 0, 0),
      upperarm_L=(-40, 0, 0), forearm_L=(-50, 0, 0), cape=(20, 0, 0), root=("loc", 0, 0, -2.0)),
    D(pivot=(14, 0, 0), spine=(4, -20, 0), thigh_L=(-34, 0, 0), shin_L=(24, 0, 0),
      thigh_R=(30, 0, 0), shin_R=(6, 0, 0), upperarm_R=(-74, 0, 0), forearm_R=(-6, 0, 0),
      upperarm_L=(30, 0, -10), forearm_L=(-40, 0, 0), cape=(30, 0, 0), root=("loc", 0, 0, -0.8)),
    D(pivot=(-6, 0, 0), spine=(-8, -30, 0), thigh_L=(-28, 0, 0), shin_L=(6, 0, 0),
      thigh_R=(30, 0, 0), shin_R=(4, 0, 0), upperarm_R=(-150, 0, 0), forearm_R=(-4, 0, 0),
      upperarm_L=(50, 0, -14), forearm_L=(-30, 0, 0), cape=(-14, 0, 0), root=("loc", 0, 0, 0.6)),
    D(pivot=(-2, 0, 0), spine=(-4, -24, 0), thigh_L=(-22, 0, 0), shin_L=(6, 0, 0),
      thigh_R=(24, 0, 0), shin_R=(6, 0, 0), upperarm_R=(-164, 0, 0), forearm_R=(-14, 0, 0),
      upperarm_L=(40, 0, -10), forearm_L=(-36, 0, 0), cape=(6, 0, 0), root=("loc", 0, 0, 0.0)),
]

# the cannon turned behind him: aimed back, the blast throws him ahead, the flight, the skid
BACK = [
    D(pivot=(10, 0, 0), spine=(0, 4, 0), thigh_L=(-26, 0, 0), shin_L=(40, 0, 0),
      thigh_R=(22, 0, 0), shin_R=(24, 0, 0), upperarm_R=(82, 0, 10), forearm_R=(-2, 0, 0),
      upperarm_L=(-44, 0, 0), forearm_L=(-50, 0, 0), cape=(-10, 0, 0), root=("loc", 0, 0, -1.8)),
    dict(K.BURST, pivot=(44, 0, 0), upperarm_R=(50, 0, 10), forearm_R=(-2, 0, 0),
         spine=(4, 0, 0), upperarm_L=(-60, 0, 0), root=("loc", 0, 0, 1.6)),
    dict(K.BURST, pivot=(38, 0, 0), upperarm_R=(60, 0, 6), forearm_R=(-10, 0, 0),
         upperarm_L=(-70, 0, 0), root=("loc", 0, 0, 2.4)),
    dict(K.DASH[6]),
]

# the punch with its arm straight ahead: kits.py's PUNCH leans 54 degrees with the arm square to
# the chest, so its fist goes to the ground
def fist(i, arm):
    return dict(K.PUNCH[i], upperarm_R=(arm, 0, 0), forearm_R=(-2, 0, 0))


FIST = [K.PUNCH[0], K.PUNCH[1], K.PUNCH[3], fist(4, -142), fist(5, -146), fist(6, -142),
        dict(K.PUNCH[7], upperarm_R=(-96, 0, 0)), K.PUNCH[9]]

POSES = {
    "dash": K.DASH, "drag": [drag(i) for i in range(8)], "rise": RISE, "back": BACK,
    "fist": FIST, "cannon": K.CANNON, "brace": K.BRACE,
}
ACTIONS = dict(G.ACTIONS)
FRAMES = {}
for n, (name, frames) in enumerate(POSES.items()):
    base = 50000 + 1000 * n
    ACTIONS["idea_" + name] = [(base + STEP * i, K.pose(**f)) for i, f in enumerate(frames)]
    FRAMES[name] = ("idea_" + name, [base + STEP * i for i in range(len(frames))])
for arc in ("chop", "thrust"):
    ACTIONS["sab_" + arc] = K.ACTIONS["sab_" + arc]
    at = K.ACTIONS["sab_" + arc][0][0]
    FRAMES[arc] = ("sab_" + arc, [at + 10 * i for i in range(4)])
FRAMES["idle"] = ("idle_side", [C.IDLE_SIDE, C.IDLE_SIDE + 40])
FRAMES["walk"] = ("walk_side", [G.WALK_SIDE + 8 * i for i in range(6)])

SHOTS = [(name, action, "right", ticks, HEAD) for name, (action, ticks) in FRAMES.items()]
for name in ("idle", "walk", "dash", "chop", "thrust", "fist"):
    action, ticks = FRAMES[name]
    SHOTS.append(("bare_" + name, action, "right", ticks, list(HEAD) + ARM))
for name in ("fist", "idle"):
    action, ticks = FRAMES[name]
    SHOTS.append(("arm_" + name, action, "right", ticks, list(HEAD) + REST))
