# the wreck crab (kb/creatures.txt, creature A; direction c, kb/directions.txt): a navy
# crab grown into an old hubcap (orange, a rust lip and inner ring, a navy hub), six navy
# legs, two sand lamp eyes on stalks, one big fiddler claw on its right, navy with chrome
# pincers (the lopsided shape shows the facing; the game mirrors right for left). about
# 32x32, exported in a 64x32 cell (the claw reaches past; the root 7 px over the bottom: the
# front feet and the snap stand below it). CRAB=a|b|c picks a look concept. TILT 0.45,
# nearer the ground's 0.5 than the grazer's 0.3: a flat creature reads by its top. units are
# art px, z up, facing -y. export.py builds it, `px raster` puts it.

import math
import os

LOOKS = {
    # a: a round low hubcap, a big claw, upright stalks
    "a": dict(rx=9.5, ry=9.5, h=3.0, claw=1.8, stalk=6.5, eye_dx=2.4, splay=0.9),
    # b: a smaller domed hubcap, a huge claw (a true fiddler), tall stalks
    "b": dict(rx=8.4, ry=8.4, h=4.4, claw=2.3, stalk=9.5, eye_dx=1.9, splay=0.6),
    # c: a wide flat oval hubcap, a big claw, stalks splayed out at the corners
    "c": dict(rx=10.6, ry=8.0, h=2.6, claw=2.0, stalk=6.0, eye_dx=3.6, splay=3.4),
}
L = LOOKS[os.environ.get("CRAB", "a")]
RX, RY, H, K = L["rx"], L["ry"], L["h"], L["claw"]

CELL = (64, 32)
GROUND = (32.0, 25.0)
TILT = 0.45

# the shell's rim plane: the legs lift it this high
Z0 = 5.6
SHELL = (0, 0.6, Z0 - 1.0)


def add(*vs):
    return tuple(sum(v[i] for v in vs) for i in range(3))


def mul(v, s):
    return tuple(c * s for c in v)


def unit(v):
    n = math.sqrt(sum(c * c for c in v))
    return mul(v, 1 / n)


# the big claw held out past the shell's front corner (it breaks the outline from every
# side), pointing forward and up; the small one tucked
ARM_R = (-0.6 * RX, -0.5 * RY, Z0 - 0.6)
ELBOW_R = (-RX - 1.6, -0.62 * RY, Z0 + 0.4)
CLAW_R = unit((0.25, -0.72, 0.6))
PALM_R = add(ELBOW_R, mul(CLAW_R, 1.6 * K))
HINGE_R = add(PALM_R, mul(CLAW_R, 1.2 * K), (0, 0, 0.75 * K))
ARM_L = (0.45 * RX, -0.7 * RY, Z0 - 1.2)
ELBOW_L = (0.6 * RX + 0.8, -0.78 * RY, Z0 - 0.8)
CLAW_L = unit((-0.4, -0.9, 0.1))
PALM_L = add(ELBOW_L, mul(CLAW_L, 1.0))
EYE_Y = -0.86 * RY



# a bone from p along v's horizontal part: its local x lies flat across it, so rx + raises
# the tail (a claw or a finger opening up), rz turns it about the vertical
def flat(name, parent, p, v, n=2.0):
    h = unit((v[0], v[1], 0))
    return (name, parent, p, add(p, mul(h, n)))


TIP_R = add(PALM_R, mul(CLAW_R, 4.4 * K), (0, 0, -0.1 * K))
BONES = [
    ("root", None, (0, 0, 0), (0, 0, 1)),
    # the shell sways and tips about its middle (stalks and claws ride on it, legs stay)
    ("lift", "root", (0, 0, Z0), (0, 0, Z0 + 1)),
    ("pivot", "lift", (0, 0, Z0), (0, 0, Z0 + 1)),
]
# stalks point up: rx + leans an eye forward, rz + to the crab's right
for side, sx in (("L", 1), ("R", -1)):
    base = (L["eye_dx"] * sx, EYE_Y, Z0 - 0.4)
    top = add(base, (L["splay"] * sx, -0.4, L["stalk"]))
    BONES.append((f"stalk.{side}", "pivot", base, add(base, (0, 0, L["stalk"]))))
    BONES.append((f"eye.{side}", f"stalk.{side}", top, add(top, (0, 0, 1))))
BONES += [
    # the arm points out, so rx + lifts the elbow and the claw up off the shell
    flat("arm.R", "pivot", ARM_R, (-1, -0.1, 0)),
    flat("hand.R", "arm.R", ELBOW_R, CLAW_R),
    flat("finger.R", "hand.R", HINGE_R, CLAW_R),
    flat("tip.R", "hand.R", TIP_R, CLAW_R, 1.0),
    flat("arm.L", "pivot", ARM_L, add(ELBOW_L, mul(ARM_L, -1))),
    flat("hand.L", "arm.L", ELBOW_L, CLAW_L),
]
# legs 1..3 front to back on each side, fanned out: up to a knee over the rim, down to a
# point; planted on the root, so the shell bobs and tips over them
LEG_DEG = (-52, 0, 52)
LEGS = {}
for side, sx in (("L", 1), ("R", -1)):
    for i, deg in enumerate(LEG_DEG, 1):
        c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
        hip = (sx * c * RX * 0.7, s * RY * 0.7, Z0 - 0.7)
        knee = (sx * c * (RX + 2.6), s * (RY + 1.6), Z0 + 2.0)
        tip = (sx * c * (RX + 5.4), s * (RY + 6.0), 0.0)
        LEGS[f"{i}.{side}"] = (hip, knee, tip)
        BONES += [
            flat(f"thigh{i}.{side}", "root", hip, add(knee, mul(hip, -1))),
            (f"shin{i}.{side}", f"thigh{i}.{side}", knee, tip),
        ]

PARTS = []


def part(name, bone, shape, size, at, mat, rot=(0, 0, 0), shade=None):
    PARTS.append((name, bone, shape, size, at, rot, mat, shade))


# a cylinder, cone or sphere from a to b (a cone's point at b), radii across it
def segment(name, bone, shape, radius, a, b, mat, across=None):
    d = [b[i] - a[i] for i in range(3)]
    n = math.sqrt(sum(v * v for v in d))
    rx = math.degrees(math.asin(-d[1] / n))
    ry = math.degrees(math.atan2(d[0], d[2]))
    mid = tuple((a[i] + b[i]) / 2 for i in range(3))
    w, h = across or (radius, radius)
    part(name, bone, shape, (w, h, n / 2), mid, mat, (rx, ry, 0))


# the hubcap: an orange dome over a rust lip, a rust inner ring, the navy hub; under it
# the crab's navy body
part("dome", "pivot", "sphere", (RX, RY, H), (0, 0, Z0), "skin", shade=SHELL)
part("lip", "pivot", "cylinder", (RX + 0.4, RY + 0.4, 0.45), (0, 0, Z0 - 0.1), "rust")
part("belly", "pivot", "sphere", (RX * 0.72, RY * 0.72, 1.7), (0, 0.4, Z0 - 1.0), "joint")
part("plate", "pivot", "sphere", (RX * 0.58, RY * 0.58, H * 0.4), (0, 0.3, Z0 + H * 0.68),
     "rust", shade=SHELL)
part("hub", "pivot", "cylinder", (1.6, 1.6, 0.45), (0, 0.3, Z0 + H - 0.02), "joint")
# eyes: navy stalks, sand lamps (warm, hot before the jab, off when it is down)
for side, sx in (("L", 1), ("R", -1)):
    x, top = L["eye_dx"] * sx, Z0 - 0.4 + L["stalk"]
    segment(f"stalk.{side}", f"stalk.{side}", "cylinder", 0.36, (x, EYE_Y, Z0 - 0.4),
            (x + L["splay"] * sx, EYE_Y - 0.4, top), "joint")
    for lamp in ("lamp", "lamp_hot", "lamp_off"):
        part(f"{lamp}.{side}", f"eye.{side}", "sphere", (1.0, 0.9, 1.0),
             (x + (L["splay"] + 0.1) * sx, EYE_Y - 0.6, top + 0.5), lamp)
# the big claw: a navy arm and palm, a chrome lower finger and the dactyl that snaps
segment("arm.R", "arm.R", "cylinder", 0.8, ARM_R, ELBOW_R, "joint")
segment("palm.R", "hand.R", "sphere", 0, add(PALM_R, mul(CLAW_R, -1.7 * K)),
        add(PALM_R, mul(CLAW_R, 1.7 * K)), "joint", (1.1 * K, 1.5 * K))
JAW_R = add(PALM_R, mul(CLAW_R, 1.4 * K), (0, 0, -0.35 * K))
segment("jaw.R", "hand.R", "cone", 0.9 * K, JAW_R,
        add(JAW_R, mul(CLAW_R, 3.0 * K), (0, 0, 0.25 * K)), "metal")
segment("dactyl.R", "finger.R", "cone", 0.75 * K, HINGE_R,
        add(HINGE_R, mul(CLAW_R, 3.4 * K), (0, 0, -0.55 * K)), "metal")
# the small claw, tucked
segment("arm.L", "arm.L", "cylinder", 0.55, ARM_L, ELBOW_L, "joint")
part("palm.L", "hand.L", "sphere", (0.9, 0.9, 0.8), PALM_L, "joint")
segment("pinch.L", "hand.L", "cone", 0.6, PALM_L, add(PALM_L, mul(CLAW_L, 2.4)), "joint")
# six navy legs: a thigh up to the knee, a pointed shin down
for leg, (hip, knee, tip) in LEGS.items():
    segment(f"thigh{leg}", f"thigh{leg}", "cylinder", 0.55, hip, knee, "joint")
    segment(f"shin{leg}", f"shin{leg}", "cone", 0.65, knee, tip, "joint")

LAMP_WARM = ["lamp_hot.L", "lamp_hot.R", "lamp_off.L", "lamp_off.R"]
LAMP_HOT = ["lamp.L", "lamp.R", "lamp_off.L", "lamp_off.R"]
LAMP_DARK = ["lamp.L", "lamp.R", "lamp_hot.L", "lamp_hot.R"]

REST = {b: (0, 0, 0) for b, *_ in BONES}
REST["root"] = ("loc", 0, 0, 0)
REST["lift"] = ("loc", 0, 0, 0)
REST["eye.L"] = REST["eye.R"] = ("scale", 1.0)


def pose(**bones):
    p = dict(REST)
    for k, v in bones.items():
        p[k.replace("_L", ".L").replace("_R", ".R")] = v
    return p


IDLE, JAB = 0, 100

ACTIONS = {
    # breathing: the shell settles a px on the legs, the claw lifts and opens, the stalks
    # lean back and apart, the small claw picks
    "idle": [
        (IDLE, pose()),
        (IDLE + 30, pose(lift=("loc", 0, 0, -1.0), stalk_L=(-6, 0, -12), stalk_R=(-6, 0, 12),
                         hand_R=(14, 0, 0), finger_R=(28, 0, 0), hand_L=(20, 0, 0))),
    ],
    # the jab (wind up 18, snap 6, recover 24): the shell rears back, the claw up high with
    # the dactyl wide open, the eyes flare hot; the snap: the shell lunges, the claw slams
    # forward, shut; the recover: tipped forward, spent, the claw pulled back low and open,
    # the stalks droop
    "jab": [
        (JAB, pose(lift=("loc", 0, 1.2, 1.0), pivot=(-16, 0, 0), stalk_L=(-40, 0, 0),
                   stalk_R=(-40, 0, 0), eye_L=("scale", 1.5), eye_R=("scale", 1.5),
                   arm_R=(55, 0, 0), hand_R=(-5, 0, 0), finger_R=(60, 0, 0),
                   hand_L=(-20, 0, 0))),
        (JAB + 10, pose(lift=("loc", 0, -2.6, -0.8), pivot=(10, 0, 0), stalk_L=(16, 0, 0),
                        stalk_R=(16, 0, 0), eye_L=("scale", 1.3), eye_R=("scale", 1.3),
                        arm_R=(-10, 0, 0), hand_R=(-28, 0, 0), finger_R=(-4, 0, 0))),
        (JAB + 20, pose(lift=("loc", 0, -1.0, -0.9), pivot=(10, 0, 0), stalk_L=(35, 0, 8),
                        stalk_R=(35, 0, -8), arm_R=(-6, 0, -30), hand_R=(-36, 0, 0),
                        finger_R=(30, 0, 0), hand_L=(-15, 0, 0))),
    ],
}

SHOTS = []
for f in ("down", "up", "right"):
    SHOTS.append((f"crab_idle_{f}", "idle", f, [IDLE, IDLE + 30], LAMP_WARM))
SHOTS.append(("crab_jab_right", "jab", "right", [JAB, JAB + 10, JAB + 20],
              [LAMP_HOT, LAMP_HOT, LAMP_WARM]))
# the big claw's tip and hinge per frame (a snap spark, hit boxes later)
MARKS = {"tip": "tip.R", "hinge": "finger.R", "eye": "stalk.R"}
