# kit mockups for the cyborg (review 2026-12-04-forms-kits, kb/forms-plan.txt): short moves
# facing right on cyborg.py's rig, one action per option, one shot per action with a key at
# every game frame (6 ticks apart). poses only: travel, flames, beams, bolts and the target
# dummy are 2d overlays composed by px page (agent/tools/px/page.zig). mockups, not final art.
# export: blender -b --factory-startup -P agent/blender/export.py -- agent/blender/kits_cyborg.py
#         /tmp/kits_cyborg.tri (cyborg.py itself is loaded, never changed)

import importlib.util
import math
import os

_spec = importlib.util.spec_from_file_location(
    "cyborg", os.path.join(os.path.dirname(os.path.abspath(__file__)), "cyborg.py"))
C = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(C)

CELL, GROUND, TILT, BONES, PARTS = C.CELL, C.GROUND, C.TILT, C.BONES, C.PARTS
MARKS = dict(C.MARKS)
HEAD = C.HEAD
pose = C.pose

STEP = 6
BASES = {"ram": 30000, "hover": 31000, "rail": 32000, "saber": 33000, "cannon": 34000,
         "punch": 35000, "dash": 36000, "hop": 37000, "grapple": 38000, "skate": 39000,
         "run": 40000, "brace": 41000}


def D(**kw):
    return kw


# every frame is a dict of bone rotations; root=("loc", x, y, z) lifts or sinks the body
GUARD = D(upperarm_L=(30, 0, -10), forearm_L=(-60, 0, 0), upperarm_R=(-30, 0, 14),
          forearm_R=(-70, 0, 0))
# the dash body: leaning far forward from the hips, the legs trailing, the machine arm
# leading, the cape thrown back
BURST = D(pivot=(52, 0, 0), spine=(4, 0, 0), thigh_L=(34, 0, 0), shin_L=(24, 0, 0),
          thigh_R=(46, 0, 0), shin_R=(34, 0, 0), upperarm_R=(-150, 0, 0),
          forearm_R=(-6, 0, 0), upperarm_L=(36, 0, -6), forearm_L=(-30, 0, 0),
          cape=(64, 0, 0), cape_low=(30, 0, 0), root=("loc", 0, 0, 2.0))

RAM = [
    # crouch, the arm cocked
    D(pivot=(18, 0, 0), thigh_L=(-34, 0, 0), shin_L=(54, 0, 0), thigh_R=(-30, 0, 0),
      shin_R=(50, 0, 0), upperarm_R=(40, 0, 10), forearm_R=(-100, 0, 0),
      upperarm_L=(34, 0, 0), forearm_L=(-40, 0, 0), cape=(10, 0, 0),
      root=("loc", 0, 0, -2.2)),
    dict(BURST, pivot=(40, 0, 0), root=("loc", 0, 0, 0.5)),
    BURST,
    dict(BURST, root=("loc", 0, 0, 2.6)),
    # coasting between the bursts, upright again
    D(pivot=(24, 0, 0), thigh_L=(10, 0, 0), shin_L=(20, 0, 0), thigh_R=(22, 0, 0),
      shin_R=(40, 0, 0), upperarm_R=(-110, 0, 0), forearm_R=(-12, 0, 0),
      upperarm_L=(20, 0, 0), forearm_L=(-30, 0, 0), cape=(40, 0, 0), cape_low=(16, 0, 0),
      root=("loc", 0, 0, 1.4)),
    # the second burst, steered up and away (the page lifts it 45 degrees)
    dict(BURST, pivot=(46, 0, 0), spine=(4, 0, 0), root=("loc", 0, 0, 1.5)),
    dict(BURST, pivot=(50, 0, 0), spine=(4, 8, 0), root=("loc", 0, 0, 2.0)),
    dict(BURST, pivot=(50, 0, 0), spine=(4, 8, 0), root=("loc", 0, 0, 2.0)),
    # the skid
    D(pivot=(16, 0, 0), thigh_L=(-36, 0, 0), shin_L=(30, 0, 0), thigh_R=(24, 0, 0),
      shin_R=(40, 0, 0), upperarm_R=(-50, 0, 0), forearm_R=(-30, 0, 0),
      upperarm_L=(46, 0, 0), forearm_L=(-20, 0, 0), cape=(30, 0, 0),
      root=("loc", 0, 0, -0.8)),
    dict(GUARD, root=("loc", 0, 0, -0.4)),
]


def hover(i):
    # the run's flight pose all the way: the trunk leaned, the boots lifted behind, the arms
    # swinging little (the stride is a glide), a small bob
    sw = (-1, 1)[i % 2]
    return D(pivot=(22, 0, 0), spine=(4, 0, 0), thigh_L=(20 + 10 * sw, 0, 0),
             shin_L=(80, 0, 0), thigh_R=(20 - 10 * sw, 0, 0), shin_R=(80, 0, 0),
             upperarm_R=(-40 - 14 * sw, 0, 0), forearm_R=(-70, 0, 0),
             upperarm_L=(30 + 14 * sw, 0, 0), forearm_L=(-90, 0, 0),
             cape=(48 + 6 * sw, 0, 0), cape_low=(26, 0, 0),
             root=("loc", 0, 0, 1.2 + 0.5 * sw))


HOVER = [hover(i) for i in range(8)]

STAND = D(pivot=(6, 0, 0), thigh_L=(-8, 0, 0), thigh_R=(8, 0, 0), upperarm_R=(-20, 0, 8),
          forearm_R=(-60, 0, 0), upperarm_L=(20, 0, 0), forearm_L=(-40, 0, 0))
RAIL = [
    dict(STAND),
    # the lens flares, the body coils
    D(pivot=(22, 0, 0), thigh_L=(-30, 0, 0), shin_L=(50, 0, 0), thigh_R=(-24, 0, 0),
      shin_R=(46, 0, 0), upperarm_R=(30, 0, 10), forearm_R=(-90, 0, 0),
      upperarm_L=(30, 0, 0), forearm_L=(-40, 0, 0), root=("loc", 0, 0, -2.0)),
    # stretched along the line, the instant before the blink
    dict(BURST, pivot=(78, 0, 0), thigh_L=(10, 0, 0), thigh_R=(20, 0, 0),
         root=("loc", 0, 0, 4.0), cape=(80, 0, 0)),
    # (gone) the pose that arrives
    dict(BURST, pivot=(70, 0, 0), root=("loc", 0, 0, 3.0)),
    D(pivot=(30, 0, 0), thigh_L=(-26, 0, 0), shin_L=(36, 0, 0), thigh_R=(20, 0, 0),
      shin_R=(30, 0, 0), upperarm_R=(-40, 0, 0), forearm_R=(-50, 0, 0),
      upperarm_L=(30, 0, 0), forearm_L=(-40, 0, 0), cape=(50, 0, 0),
      root=("loc", 0, 0, -1.0)),
    D(pivot=(14, 0, 0), thigh_L=(-14, 0, 0), thigh_R=(12, 0, 0), upperarm_R=(-30, 0, 8),
      forearm_R=(-60, 0, 0), upperarm_L=(20, 0, 0), forearm_L=(-40, 0, 0),
      cape=(20, 0, 0), root=("loc", 0, 0, -0.6)),
    dict(STAND),
    dict(STAND),
]

# the fighting stance: the machine arm forward at the waist, the near foot ahead
SET = D(pivot=(10, 0, 0), spine=(0, -10, 0), thigh_L=(14, 0, 0), thigh_R=(-24, 0, 0),
        shin_R=(20, 0, 0), upperarm_R=(-60, 0, 0), forearm_R=(-60, 0, 0),
        upperarm_L=(40, 0, 0), forearm_L=(-50, 0, 0), cape=(10, 0, 0),
        root=("loc", 0, 0, -0.6))
SABER = [
    dict(SET),
    # slash 1: raised over the shoulder, then cut down and through
    dict(SET, spine=(-4, 20, 0), upperarm_R=(-170, 0, 0), forearm_R=(10, 0, 0),
         pivot=(2, 0, 0), thigh_R=(-14, 0, 0), cape=(-10, 0, 0)),
    dict(SET, spine=(10, -28, 0), pivot=(24, 0, 0), upperarm_R=(-96, 0, 0),
         forearm_R=(-6, 0, 0), thigh_L=(30, 0, 0), thigh_R=(-30, 0, 0),
         shin_R=(30, 0, 0), cape=(40, 0, 0), root=("loc", 0, 0, -1.0)),
    dict(SET, spine=(10, -20, 0), pivot=(22, 0, 0), upperarm_R=(-60, 0, 0),
         forearm_R=(-10, 0, 0), thigh_L=(28, 0, 0), thigh_R=(-28, 0, 0), shin_R=(26, 0, 0),
         cape=(30, 0, 0), root=("loc", 0, 0, -1.0)),
    # slash 2: the back cut, from low at the hip up through
    dict(SET, spine=(10, 26, 0), pivot=(12, 0, 0), upperarm_R=(-20, 0, 0),
         forearm_R=(-10, 0, 0), thigh_L=(20, 0, 0), thigh_R=(-30, 0, 0), shin_R=(30, 0, 0),
         root=("loc", 0, 0, -1.0)),
    dict(SET, spine=(0, -30, 0), pivot=(26, 0, 0), upperarm_R=(-140, 0, 0),
         forearm_R=(-4, 0, 0), thigh_L=(34, 0, 0), thigh_R=(-36, 0, 0), shin_R=(36, 0, 0),
         cape=(46, 0, 0), root=("loc", 0, 0, -1.0)),
    # hit 3, the armored thrust: coil with the beam back, then the long drive
    dict(SET, spine=(0, 34, 0), pivot=(18, 0, 0), upperarm_R=(30, 0, 8),
         forearm_R=(-100, 0, 0), thigh_L=(-30, 0, 0), shin_L=(40, 0, 0), thigh_R=(24, 0, 0),
         cape=(-6, 0, 0), root=("loc", 0, 0, -2.0)),
    dict(SET, spine=(10, -34, 0), pivot=(40, 0, 0), upperarm_R=(-86, 0, 0),
         forearm_R=(-4, 0, 0), thigh_L=(46, 0, 0), thigh_R=(-52, 0, 0), shin_R=(10, 0, 0),
         cape=(60, 0, 0), cape_low=(26, 0, 0), root=("loc", 0, 0, -1.4)),
    dict(SET, spine=(10, -30, 0), pivot=(38, 0, 0), upperarm_R=(-88, 0, 0),
         forearm_R=(-4, 0, 0), thigh_L=(44, 0, 0), thigh_R=(-50, 0, 0), shin_R=(10, 0, 0),
         cape=(54, 0, 0), root=("loc", 0, 0, -1.4)),
    dict(SET, root=("loc", 0, 0, -0.6)),
]

AIM = D(pivot=(0, 0, 0), spine=(-2, -14, 0), thigh_L=(10, 0, 0), thigh_R=(-14, 0, 0),
        upperarm_R=(-90, 0, 0), forearm_R=(-2, 0, 0), upperarm_L=(26, 0, 0),
        forearm_L=(-40, 0, 0))
CANNON = [
    dict(STAND),
    # the arm swings up level, the feet set
    D(pivot=(8, 0, 0), spine=(0, -10, 0), thigh_L=(12, 0, 0), thigh_R=(-18, 0, 0),
      upperarm_R=(-60, 0, 0), forearm_R=(-30, 0, 0), upperarm_L=(30, 0, 0),
      forearm_L=(-40, 0, 0)),
    dict(AIM, root=("loc", 0, 0, -0.8)),
    # the shot: the arm kicks up, the body rocks back
    dict(AIM, pivot=(-8, 0, 0), upperarm_R=(-104, 0, 0), thigh_L=(14, 0, 0),
         thigh_R=(-18, 0, 0), cape=(-14, 0, 0), root=("loc", -0.8, 0, -0.4)),
    dict(AIM, pivot=(-6, 0, 0), upperarm_R=(-100, 0, 0), cape=(-8, 0, 0),
         root=("loc", -0.6, 0, -0.2)),
    dict(AIM, pivot=(-2, 0, 0), upperarm_R=(-94, 0, 0), cape=(4, 0, 0)),
    dict(AIM, upperarm_R=(-90, 0, 0)),
    dict(AIM, upperarm_R=(-80, 0, 0), forearm_R=(-14, 0, 0), spine=(0, -6, 0)),
]

# the punch: sunk deep, the arm drawn far back; then the whole body goes with the fist
PUNCH = [
    dict(SET, pivot=(14, 0, 0), spine=(0, 24, 0), upperarm_R=(50, 0, 6),
         forearm_R=(-96, 0, 0), thigh_L=(-14, 0, 0), thigh_R=(20, 0, 0),
         root=("loc", 0, 0, -1.4)),
    dict(SET, pivot=(20, 0, 0), spine=(2, 30, 0), upperarm_R=(56, 0, 6),
         forearm_R=(-100, 0, 0), thigh_L=(-26, 0, 0), shin_L=(32, 0, 0), thigh_R=(24, 0, 0),
         root=("loc", 0, 0, -2.0)),
    dict(SET, pivot=(24, 0, 0), spine=(2, 36, 0), upperarm_R=(60, 0, 8),
         forearm_R=(-104, 0, 0), thigh_L=(-34, 0, 0), shin_L=(40, 0, 0), thigh_R=(26, 0, 0),
         root=("loc", 0, 0, -2.4), cape=(-4, 0, 0)),
    dict(SET, pivot=(26, 0, 0), spine=(2, 38, 0), upperarm_R=(62, 0, 8),
         forearm_R=(-106, 0, 0), thigh_L=(-36, 0, 0), shin_L=(42, 0, 0), thigh_R=(28, 0, 0),
         root=("loc", 0, 0, -2.5), cape=(-6, 0, 0)),
    # release
    dict(SET, pivot=(40, 0, 0), spine=(14, -40, 0), upperarm_R=(-90, 0, 0),
         forearm_R=(-2, 0, 0), thigh_L=(50, 0, 0), thigh_R=(-56, 0, 0), shin_R=(14, 0, 0),
         cape=(66, 0, 0), cape_low=(30, 0, 0), root=("loc", 0, 0, -1.2)),
    dict(SET, pivot=(42, 0, 0), spine=(14, -44, 0), upperarm_R=(-92, 0, 0),
         forearm_R=(-2, 0, 0), thigh_L=(52, 0, 0), thigh_R=(-58, 0, 0), shin_R=(14, 0, 0),
         cape=(70, 0, 0), cape_low=(30, 0, 0), root=("loc", 0, 0, -1.2)),
    dict(SET, pivot=(38, 0, 0), spine=(14, -40, 0), upperarm_R=(-90, 0, 0),
         forearm_R=(-2, 0, 0), thigh_L=(46, 0, 0), thigh_R=(-52, 0, 0), shin_R=(14, 0, 0),
         cape=(60, 0, 0), root=("loc", 0, 0, -1.2)),
    dict(SET, pivot=(30, 0, 0), spine=(8, -20, 0), upperarm_R=(-70, 0, 0),
         forearm_R=(-20, 0, 0), thigh_L=(36, 0, 0), thigh_R=(-40, 0, 0), shin_R=(10, 0, 0),
         cape=(40, 0, 0), root=("loc", 0, 0, -1.0)),
    dict(SET, pivot=(16, 0, 0), spine=(4, -10, 0), upperarm_R=(-40, 0, 0),
         forearm_R=(-40, 0, 0), thigh_L=(20, 0, 0), thigh_R=(-24, 0, 0), cape=(20, 0, 0),
         root=("loc", 0, 0, -0.8)),
    dict(SET),
]

# round 2 (review 2026-12-04-cyborg-move-2): afterimage dash, jet hop, grapple line, booster skate
DASH = [
    # the draw: low, leaning back into it
    D(pivot=(24, 0, 0), thigh_L=(-30, 0, 0), shin_L=(52, 0, 0), thigh_R=(-24, 0, 0),
      shin_R=(46, 0, 0), upperarm_R=(30, 0, 10), forearm_R=(-90, 0, 0), upperarm_L=(30, 0, 0),
      forearm_L=(-50, 0, 0), cape=(8, 0, 0), root=("loc", 0, 0, -2.0)),
    # the push: stretched out low and flat, the machine arm back along the body
    D(pivot=(44, 0, 0), thigh_L=(52, 0, 0), shin_L=(30, 0, 0), thigh_R=(-30, 0, 0),
      shin_R=(60, 0, 0), upperarm_R=(40, 0, 6), forearm_R=(-30, 0, 0), upperarm_L=(60, 0, 0),
      forearm_L=(-20, 0, 0), cape=(70, 0, 0), cape_low=(34, 0, 0), root=("loc", 0, 0, -0.6)),
    # the dash proper: x's run in the air, one leg ahead, the arm swept back, hair and cape flat
    D(pivot=(40, 0, 0), thigh_L=(60, 0, 0), shin_L=(36, 0, 0), thigh_R=(-24, 0, 0),
      shin_R=(70, 0, 0), upperarm_R=(50, 0, 6), forearm_R=(-20, 0, 0), upperarm_L=(50, 0, 0),
      forearm_L=(-30, 0, 0), cape=(80, 0, 0), cape_low=(40, 0, 0), root=("loc", 0, 0, -0.4)),
    D(pivot=(42, 0, 0), thigh_L=(56, 0, 0), shin_L=(30, 0, 0), thigh_R=(-30, 0, 0),
      shin_R=(66, 0, 0), upperarm_R=(48, 0, 6), forearm_R=(-24, 0, 0), upperarm_L=(52, 0, 0),
      forearm_L=(-30, 0, 0), cape=(82, 0, 0), cape_low=(42, 0, 0), root=("loc", 0, 0, -0.4)),
    D(pivot=(40, 0, 0), thigh_L=(60, 0, 0), shin_L=(36, 0, 0), thigh_R=(-24, 0, 0),
      shin_R=(70, 0, 0), upperarm_R=(50, 0, 6), forearm_R=(-20, 0, 0), upperarm_L=(50, 0, 0),
      forearm_L=(-30, 0, 0), cape=(80, 0, 0), cape_low=(40, 0, 0), root=("loc", 0, 0, -0.4)),
    D(pivot=(42, 0, 0), thigh_L=(56, 0, 0), shin_L=(30, 0, 0), thigh_R=(-30, 0, 0),
      shin_R=(66, 0, 0), upperarm_R=(48, 0, 6), forearm_R=(-24, 0, 0), upperarm_L=(52, 0, 0),
      forearm_L=(-30, 0, 0), cape=(82, 0, 0), cape_low=(42, 0, 0), root=("loc", 0, 0, -0.4)),
    # the brake: heels dug in, the body thrown back upright, the cape catches up
    D(pivot=(10, 0, 0), thigh_L=(30, 0, 0), shin_L=(10, 0, 0), thigh_R=(-40, 0, 0),
      shin_R=(40, 0, 0), upperarm_R=(-40, 0, 0), forearm_R=(-50, 0, 0), upperarm_L=(40, 0, 0),
      forearm_L=(-40, 0, 0), cape=(-14, 0, 0), root=("loc", 0, 0, -1.0)),
    D(pivot=(14, 0, 0), thigh_L=(20, 0, 0), thigh_R=(-30, 0, 0), shin_R=(36, 0, 0),
      upperarm_R=(-50, 0, 0), forearm_R=(-50, 0, 0), upperarm_L=(36, 0, 0),
      forearm_L=(-40, 0, 0), cape=(20, 0, 0), root=("loc", 0, 0, -0.8)),
    dict(SET, root=("loc", 0, 0, -0.5)),
    dict(SET),
]

# the hop: crouch, boots fire, tucked over the top, legs reaching down, a soft landing
HOP = [
    D(pivot=(20, 0, 0), thigh_L=(-34, 0, 0), shin_L=(56, 0, 0), thigh_R=(-30, 0, 0),
      shin_R=(52, 0, 0), upperarm_R=(36, 0, 10), forearm_R=(-70, 0, 0), upperarm_L=(30, 0, 0),
      forearm_L=(-50, 0, 0), cape=(8, 0, 0), root=("loc", 0, 0, -2.4)),
    # the boots fire: the body stretches up, the arms trail
    D(pivot=(10, 0, 0), thigh_L=(6, 0, 0), shin_L=(10, 0, 0), thigh_R=(-6, 0, 0),
      shin_R=(14, 0, 0), upperarm_R=(-20, 0, 10), forearm_R=(-30, 0, 0), upperarm_L=(10, 0, -10),
      forearm_L=(-20, 0, 0), cape=(-16, 0, 0), cape_low=(-6, 0, 0), root=("loc", 0, 0, 1.4)),
    D(pivot=(18, 0, 0), thigh_L=(30, 0, 0), shin_L=(50, 0, 0), thigh_R=(40, 0, 0),
      shin_R=(60, 0, 0), upperarm_R=(-70, 0, 0), forearm_R=(-60, 0, 0), upperarm_L=(50, 0, 0),
      forearm_L=(-60, 0, 0), cape=(-20, 0, 0), root=("loc", 0, 0, 2.0)),
    # over the top: tucked, leaning into the landing
    D(pivot=(28, 0, 0), thigh_L=(60, 0, 0), shin_L=(70, 0, 0), thigh_R=(70, 0, 0),
      shin_R=(80, 0, 0), upperarm_R=(-90, 0, 0), forearm_R=(-40, 0, 0), upperarm_L=(60, 0, 0),
      forearm_L=(-70, 0, 0), cape=(30, 0, 0), root=("loc", 0, 0, 2.4)),
    D(pivot=(28, 0, 0), thigh_L=(60, 0, 0), shin_L=(70, 0, 0), thigh_R=(70, 0, 0),
      shin_R=(80, 0, 0), upperarm_R=(-90, 0, 0), forearm_R=(-40, 0, 0), upperarm_L=(60, 0, 0),
      forearm_L=(-70, 0, 0), cape=(40, 0, 0), root=("loc", 0, 0, 2.4)),
    D(pivot=(22, 0, 0), thigh_L=(40, 0, 0), shin_L=(40, 0, 0), thigh_R=(30, 0, 0),
      shin_R=(30, 0, 0), upperarm_R=(-70, 0, 0), forearm_R=(-50, 0, 0), upperarm_L=(40, 0, 0),
      forearm_L=(-50, 0, 0), cape=(50, 0, 0), root=("loc", 0, 0, 2.0)),
    # the landing thrusters flare: legs out, cape up
    D(pivot=(10, 0, 0), thigh_L=(20, 0, 0), shin_L=(10, 0, 0), thigh_R=(10, 0, 0),
      shin_R=(10, 0, 0), upperarm_R=(-30, 0, 10), forearm_R=(-40, 0, 0), upperarm_L=(30, 0, -10),
      forearm_L=(-30, 0, 0), cape=(60, 0, 0), cape_low=(30, 0, 0), root=("loc", 0, 0, 1.0)),
    D(pivot=(24, 0, 0), thigh_L=(-30, 0, 0), shin_L=(50, 0, 0), thigh_R=(-26, 0, 0),
      shin_R=(46, 0, 0), upperarm_R=(20, 0, 10), forearm_R=(-60, 0, 0), upperarm_L=(30, 0, 0),
      forearm_L=(-50, 0, 0), cape=(30, 0, 0), root=("loc", 0, 0, -2.0)),
    D(pivot=(12, 0, 0), thigh_L=(-14, 0, 0), thigh_R=(12, 0, 0), upperarm_R=(-30, 0, 8),
      forearm_R=(-60, 0, 0), upperarm_L=(20, 0, 0), forearm_L=(-40, 0, 0), cape=(14, 0, 0),
      root=("loc", 0, 0, -0.8)),
    dict(STAND),
]

# the grapple: aim up and forward, fire, hang from the line and be reeled in, release
GRAPPLE = [
    dict(STAND),
    D(pivot=(6, 0, 0), spine=(0, -10, 0), thigh_L=(8, 0, 0), thigh_R=(-14, 0, 0),
      upperarm_R=(-110, 0, 0), forearm_R=(-4, 0, 0), upperarm_L=(30, 0, 0),
      forearm_L=(-40, 0, 0)),
    D(pivot=(2, 0, 0), spine=(0, -14, 0), thigh_L=(10, 0, 0), thigh_R=(-16, 0, 0),
      upperarm_R=(-124, 0, 0), forearm_R=(-2, 0, 0), upperarm_L=(36, 0, 0),
      forearm_L=(-40, 0, 0), cape=(-8, 0, 0), root=("loc", -0.4, 0, -0.4)),
    # the line is out: the arm holds it, the feet leave the ground
    D(pivot=(14, 0, 0), spine=(0, -14, 0), thigh_L=(30, 0, 0), thigh_R=(-10, 0, 0),
      shin_R=(40, 0, 0), upperarm_R=(-124, 0, 0), forearm_R=(-2, 0, 0), upperarm_L=(50, 0, 0),
      forearm_L=(-50, 0, 0), cape=(30, 0, 0), root=("loc", 0, 0, 1.0)),
    # reeled along the line: the body hangs and swings forward, trailing legs
    D(pivot=(36, 0, 0), spine=(0, -10, 0), thigh_L=(50, 0, 0), shin_L=(20, 0, 0),
      thigh_R=(14, 0, 0), shin_R=(50, 0, 0), upperarm_R=(-130, 0, 0), forearm_R=(-2, 0, 0),
      upperarm_L=(60, 0, 0), forearm_L=(-30, 0, 0), cape=(70, 0, 0), cape_low=(34, 0, 0),
      root=("loc", 0, 0, 1.6)),
    D(pivot=(40, 0, 0), spine=(0, -10, 0), thigh_L=(54, 0, 0), shin_L=(24, 0, 0),
      thigh_R=(10, 0, 0), shin_R=(56, 0, 0), upperarm_R=(-130, 0, 0), forearm_R=(-2, 0, 0),
      upperarm_L=(64, 0, 0), forearm_L=(-30, 0, 0), cape=(76, 0, 0), cape_low=(38, 0, 0),
      root=("loc", 0, 0, 1.8)),
    D(pivot=(40, 0, 0), spine=(0, -10, 0), thigh_L=(50, 0, 0), shin_L=(20, 0, 0),
      thigh_R=(14, 0, 0), shin_R=(50, 0, 0), upperarm_R=(-130, 0, 0), forearm_R=(-2, 0, 0),
      upperarm_L=(60, 0, 0), forearm_L=(-30, 0, 0), cape=(76, 0, 0), cape_low=(38, 0, 0),
      root=("loc", 0, 0, 1.8)),
    # at the post: the line lets go, the body swings up and over, legs reaching down
    D(pivot=(10, 0, 0), thigh_L=(40, 0, 0), shin_L=(30, 0, 0), thigh_R=(20, 0, 0),
      shin_R=(30, 0, 0), upperarm_R=(-70, 0, 0), forearm_R=(-30, 0, 0), upperarm_L=(40, 0, 0),
      forearm_L=(-50, 0, 0), cape=(20, 0, 0), root=("loc", 0, 0, 1.0)),
    D(pivot=(24, 0, 0), thigh_L=(-26, 0, 0), shin_L=(46, 0, 0), thigh_R=(-22, 0, 0),
      shin_R=(40, 0, 0), upperarm_R=(20, 0, 10), forearm_R=(-60, 0, 0), upperarm_L=(30, 0, 0),
      forearm_L=(-50, 0, 0), cape=(30, 0, 0), root=("loc", 0, 0, -1.8)),
    dict(STAND),
]

# the skate: low and long, the knees bent, the arms out for the balance; lean 1 left bank,
# lean 2 right bank (the spine's y turn) while steering
def skate(i):
    sw = (-1, 1)[i % 2]
    lean = (0, -8, -14, -8, 0, 8, 14, 8, 0, 0)[i]
    return D(pivot=(34, 0, 0), spine=(0, lean, 0), thigh_L=(46 + 3 * sw, 0, 0),
             shin_L=(70, 0, 0), thigh_R=(34 - 3 * sw, 0, 0), shin_R=(56, 0, 0),
             upperarm_R=(-50, 0, 40), forearm_R=(-30, 0, 0), upperarm_L=(30, 0, -40),
             forearm_L=(-20, 0, 0), cape=(66, 0, 0), cape_low=(30, 0, 0),
             root=("loc", 0, 0, -1.6 + 0.2 * sw))


SKATE = [skate(i) for i in range(10)]

# round 3 (review 2026-12-04-cyborg-levels-2): charging on the move and a charge brace.
# the run: 8 keys a stride pair, the cannon arm held level ahead the whole time, the free
# arm pumping; keys 8 to 15 repeat the stride with the shot's recoil on keys 8 and 9.
def run(i, kick=0.0):
    phase = 2 * math.pi * (i % 8) / 8
    right = math.sin(phase)
    swing_r = max(0.0, math.cos(phase))
    swing_l = max(0.0, -math.cos(phase))
    return D(pivot=(16 - 10 * kick, 0, 0), spine=(0, -12, 0),
             thigh_R=(-36 * right, 0, 0), shin_R=(14 + 58 * swing_r, 0, 0),
             thigh_L=(36 * right, 0, 0), shin_L=(14 + 58 * swing_l, 0, 0),
             upperarm_R=(-90 - 16 * kick, 0, 0), forearm_R=(-2 + 6 * kick, 0, 0),
             upperarm_L=(30 * right, 0, 0), forearm_L=(-50, 0, 0),
             cape=(34 + 8 * math.sin(2 * phase) - 12 * kick, 0, 0), cape_low=(16, 0, 0),
             root=("loc", -0.5 * kick, 0, -1.0 + 0.7 * abs(math.cos(phase))))


RUN = [run(i) for i in range(8)] + [run(i, (1.0, 0.6) [i] if i < 2 else 0.0)
                                    for i in range(8)]

# the brace: feet wide, the cannon arm low and forward, the free hand on it; key 1 sinks
BRACE = [
    D(pivot=(10, 0, 0), spine=(0, -16, 0), thigh_L=(20, 0, 0), shin_L=(22, 0, 0),
      thigh_R=(-26, 0, 0), shin_R=(20, 0, 0), upperarm_R=(-50, 0, 0), forearm_R=(-24, 0, 0),
      upperarm_L=(-40, 0, -10), forearm_L=(-70, 0, 0), cape=(10, 0, 0),
      root=("loc", 0, 0, -1.2)),
    D(pivot=(12, 0, 0), spine=(0, -18, 0), thigh_L=(24, 0, 0), shin_L=(30, 0, 0),
      thigh_R=(-28, 0, 0), shin_R=(28, 0, 0), upperarm_R=(-52, 0, 0), forearm_R=(-26, 0, 0),
      upperarm_L=(-42, 0, -10), forearm_L=(-72, 0, 0), cape=(16, 0, 0),
      root=("loc", 0, 0, -1.7)),
]

LISTS = {"ram": RAM, "hover": HOVER, "rail": RAIL, "saber": SABER, "cannon": CANNON,
         "punch": PUNCH, "dash": DASH, "hop": HOP, "grapple": GRAPPLE,
         "skate": SKATE, "run": RUN, "brace": BRACE}
ACTIONS = dict(C.ACTIONS)
SHOTS = []
for name, frames in LISTS.items():
    base = BASES[name]
    ACTIONS[name] = [(base + STEP * i, pose(**f)) for i, f in enumerate(frames)]
    SHOTS.append((f"kit_{name}", name, "right", [base + STEP * i for i in range(len(frames))],
                  HEAD))
