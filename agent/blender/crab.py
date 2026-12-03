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
    # the whole crab about its middle, legs too (rz 180: on its back, ry: the shell spin)
    ("flip", "root", (0, 0, Z0), (0, 0, Z0 + 1)),
    # the shell sways and tips about its middle (stalks and claws ride on it, legs stay)
    ("lift", "flip", (0, 0, Z0), (0, 0, Z0 + 1)),
    ("pivot", "lift", (0, 0, Z0), (0, 0, Z0 + 1)),
    # the hubcap pops off at death: cap moves it, lid turns it
    ("cap", "pivot", (0, 0, Z0), (0, 0, Z0 + 1)),
    ("lid", "cap", (0, 0, Z0), (0, 0, Z0 + 1)),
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
            flat(f"thigh{i}.{side}", "flip", hip, add(knee, mul(hip, -1))),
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
part("dome", "lid", "sphere", (RX, RY, H), (0, 0, Z0), "skin", shade=SHELL)
part("lip", "lid", "cylinder", (RX + 0.4, RY + 0.4, 0.45), (0, 0, Z0 - 0.1), "rust")
part("belly", "pivot", "sphere", (RX * 0.72, RY * 0.72, 1.7), (0, 0.4, Z0 - 1.0), "joint")
part("plate", "lid", "sphere", (RX * 0.58, RY * 0.58, H * 0.4), (0, 0.3, Z0 + H * 0.68),
     "rust", shade=SHELL)
part("hub", "lid", "cylinder", (1.6, 1.6, 0.45), (0, 0.3, Z0 + H - 0.02), "joint")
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
REST["cap"] = ("loc", 0, 0, 0)
REST["eye.L"] = REST["eye.R"] = ("scale", 1.0)


def pose(*parts, **bones):
    p = dict(REST)
    for d in parts + (bones,):
        for k, v in d.items():
            p[k.replace("_L", ".L").replace("_R", ".R")] = v
    return p


# legs by row (front, middle, back): rx + lifts a leg, fwd + swings it forward, both sides
# alike; tri lifts one tripod (a: 1.L 2.R 3.L, b: the others) for steps
TRIPOD_A = ("1.L", "2.R", "3.L")


def legs(rx=(0, 0, 0), fwd=(0, 0, 0), a=(0, 0), b=(0, 0)):
    out = {}
    for i in range(3):
        for side, s in (("L", -1), ("R", 1)):
            leg = f"{i + 1}.{side}"
            lift, swing = a if leg in TRIPOD_A else b
            out[f"thigh{leg}"] = (rx[i] + lift, 0, s * (fwd[i] + swing))
    return out


def eyes(s):
    return dict(eye_L=("scale", s), eye_R=("scale", s))


def stalks(rx, rz=0, rx_r=None, rz_r=None):
    return {"stalk.L": (rx, 0, -rz), "stalk.R": (rx if rx_r is None else rx_r, 0,
                                                 rz if rz_r is None else rz_r)}




FACINGS = ("down", "up", "right")
# the attacks and hurts are keyed per facing (the down view has only 7 px under the feet
# for a lunge, the up view no head room over the claw): their ticks start at these bases
FACE = {"down": 0, "up": 2000, "right": 4000}
IDLE, JAB, WALK, CLAMP = 0, 100, 200, 400
SPIN, HIT, STUN, BACK, DEATH = 600, 700, 800, 900, 1000

# the tucked crab (the guard): the shell down on its rim, legs folded in under it, the
# stalks laid back flat on the dome, the claw swung across the front as a door
TUCK = dict(legs(rx=(-46, -50, -46), fwd=(-20, 0, 20)), lift=("loc", 0, 0.6, -3.0),
            pivot=(6, 0, 0), arm_R=(-8, 0, 70), hand_R=(-18, 0, 40), finger_R=(-4, 0, 0),
            hand_L=(-30, 0, 0), **stalks(-78, 6))


def walk(a, b, z, sway):
    lean = (0 if z < 0 else -6, 0, -sway)
    return pose(legs(a=a, b=b), lift=("loc", 0, 0, z), pivot=(0, 0, sway),
                hand_R=(6 if z < 0 else 0, 0, 0), stalk_L=lean, stalk_R=lean)


# the big claw per facing: (arm rx, arm rz, hand rx, hand rz) for down, up and right, the
# dactyl's opening. arm rx lifts the elbow, arm rz + swings it forward, hand rx + pitches
# the claw up, hand rz + turns it in across the front (- out to the side)
def claw(f, finger, down, up, right):
    a, b, c, d = {"down": down, "up": up, "right": right}[f]
    return {"arm.R": (a, 0, b), "hand.R": (c, 0, d), "finger.R": (finger, 0, 0)}


# the jab (wind up 18, snap 6, recover 24): the shell rears back on braced back legs, the
# claw cocked back up and out, the dactyl wide open, the eyes flare hot (a second frame
# shivers); the snap: the shell lunges, the claw thrust forward, shut, the front legs
# reach; the recover: tipped forward, spent, legs splayed, the claw back low and open.
# the down view lunges less (7 px under the feet), the up view raises less (no head room)
def jab(f):
    t, k = FACE[f] + JAB, 0.45 if f == "down" else 1.0
    return [
        (t, pose(legs(rx=(18, 6, -6), fwd=(-8, 0, -10)), lift=("loc", 0, 1.2, 1.0),
                 pivot=(-16, 0, 0), hand_L=(-20, 0, 0), **stalks(-40, 6), **eyes(1.5),
                 **claw(f, 62, (40, -20, 30, -25), (10, -30, 10, -35), (55, 0, -5, 0)))),
        (t + 5, pose(legs(rx=(22, 6, -8), fwd=(-10, 0, -12)), lift=("loc", 0.5, 1.5, 1.2),
                     pivot=(-19, 0, -4), hand_L=(-24, 0, 0), **stalks(-44, 10), **eyes(1.5),
                     **claw(f, 68, (44, -22, 32, -27), (12, -32, 12, -37), (60, 0, -2, 4)))),
        (t + 10, pose(legs(rx=(10, 0, 0), fwd=(24, 8, -18)), lift=("loc", 0, -2.6 * k, -0.8),
                      pivot=(5 if f == "down" else 10, 0, 0), **stalks(16), **eyes(1.3),
                      **claw(f, -4, (-4, 15, -14, -45), (-8, 5, -16, -55),
                             (-8, 25, -26, -18)))),
        (t + 20, pose(legs(rx=(-6, -4, 0), fwd=(14, -6, -14)), lift=("loc", 0, -1.0 * k, -0.9),
                      pivot=(6, 0, 0), hand_L=(-15, 0, 0), **stalks(35, 8),
                      **claw(f, 30, (-6, -30, -30, -10), (-6, -30, -36, -10),
                             (-6, -30, -36, -10)))),
    ]


# the double clamp (wind up 20, snap 4, gap 22, snap 6, recover 30): reared up tall, the
# claw standing straight up at its corner gaping wide; the snap comes down in front, shut,
# the shell pitched forward; the gap: half up again, gaping (the tell of the second snap);
# the recover: slumped onto the claw's side, the claw dropped beside it, legs splayed
def clamp(f):
    t, k = FACE[f] + CLAMP, 0.45 if f == "down" else 1.0
    return [
        (t, pose(legs(rx=(26, 10, -8), fwd=(-12, 0, -14)),
                 lift=("loc", 0, 1.6, 0.6 if f == "up" else 1.4), pivot=(-22, 0, 6),
                 hand_L=(30, 0, 0), **stalks(-30, 16), **eyes(1.5),
                 **claw(f, 85, (10, -5, 50, -25), (0, -20, 30, -40), (20, 20, 50, -30)))),
        (t + 10, pose(legs(rx=(4, 0, 6), fwd=(20, 10, -20)), lift=("loc", 0, -2.2 * k, -1.4),
                      pivot=(4 if f == "down" else 12, 0, -4), hand_L=(-10, 0, 0),
                      **stalks(24), **eyes(1.3),
                      **claw(f, -6, (-10, 20, -10, -45), (-10, 10, -20, -60),
                             (-16, 30, -30, 10)))),
        (t + 20, pose(legs(rx=(10, 4, 0), fwd=(8, 4, -10)), lift=("loc", 0, -0.6 * k, 0.2),
                      pivot=(-4, 0, 2), hand_L=(10, 0, 0), **stalks(-16, 10), **eyes(1.4),
                      **claw(f, 72, (30, 18, 16, -25), (0, 0, 0, -45), (30, 18, 16, -25)))),
        (t + 30, pose(legs(rx=(-8, -6, 4), fwd=(16, 0, -10)),
                      lift=("loc", -0.8, -1.4 * k, -1.8), pivot=(4, 0, 8), hand_L=(-20, 0, 0),
                      **stalks(40, -14),
                      **claw(f, 20, (-6, -30, -20, -20), (-10, -10, -24, -30),
                             (-6, -30, -4, 25)))),
    ]


# hit: knocked back, the shell tipped up on its back legs and rolled off the claw, the
# front legs kicked up, the claw flung up and back, the stalks whipped back. stunned
# (parried): dazed, sagging low and leaning, the claw dropped open beside it, the stalks
# drooping apart, the dark eyes out past the shell's rim; two frames sway it (a roll seen
# from the front and back; seen from the side it rocks back, rolled away from the eye, as
# the hubcap face rolled toward the eye shades like a pillow)
SWAY = {"down": ((2, 0, 6), (2, 0, -6)), "up": ((2, 0, 8), (2, 0, 2)),
        "right": ((-10, 0, -12), (-16, 0, -14))}
# per facing and frame: (left rx, left out, right rx, right out); seen from the side the
# stalks droop fore and aft, else out to the sides
DROOP = {"down": ((20, 65, 10, 40), (12, 60, 20, 45)), "up": ((20, 65, 10, 40), (12, 60, 20, 45)),
         "right": ((60, 10, -40, 10), (-40, 10, 60, 10))}


def droop(f, i):
    a, b, c, d = DROOP[f][i]
    return stalks(a, b, rx_r=c, rz_r=d)


def hurt(f):
    t, k = FACE[f], 0.45 if f == "down" else 1.0
    return [
        (t + HIT, pose(legs(rx=(30, 12, -10), fwd=(10, 0, -16)), lift=("loc", 0, 2.2, 0.6),
                       pivot=(-20, 0, -8), hand_L=(30, 0, 0), **stalks(-46, 20),
                       **claw(f, 44, (28, -30, 16, -30), (6, -30, 0, -40),
                              (0, -70, -10, 20)))),
        (t + STUN, pose(legs(rx=(0, -4, 0), fwd=(6, 0, -6)), lift=("loc", 0, -0.4 * k, -0.8),
                        pivot=SWAY[f][0], hand_L=(-30, 0, 0), **droop(f, 0),
                        **claw(f, 32, (-4, -20, -10, -30), (-14, -12, -26, -24),
                               (-8, 0, -12, 0)))),
        (t + STUN + 10, pose(legs(rx=(-4, 0, -4), fwd=(4, 0, -4)),
                             lift=("loc", 0, -0.4 * k, -0.6), pivot=SWAY[f][1],
                             hand_L=(-30, 0, 0), **droop(f, 1),
                             **claw(f, 24, (-4, -14, -10, -24), (-14, -6, -26, -18),
                                    (-6, 0, -8, 4)))),
    ]


ACTIONS = {
    # breathing: the shell settles a px on the legs, the claw lifts and opens, the stalks
    # lean back and apart, the small claw picks
    "idle": [
        (IDLE, pose()),
        (IDLE + 30, pose(lift=("loc", 0, 0, -1.0), stalk_L=(-6, 0, -12), stalk_R=(-6, 0, 12),
                         hand_R=(14, 0, 0), finger_R=(28, 0, 0), hand_L=(20, 0, 0))),
    ],
    # a tripod gait in place: one tripod lifts and reaches forward while the other pushes
    # back, the shell rocks over the planted side and drops a px on each contact
    "walk": [
        (WALK, walk((24, 18), (0, -14), 0.6, 3)),
        (WALK + 8, walk((0, 10), (0, -10), -0.6, 0)),
        (WALK + 16, walk((0, -14), (24, 18), 0.6, -3)),
        (WALK + 24, walk((0, -10), (0, 10), -0.6, 0)),
    ],
    # the shell spin: the tucked crab turned a quarter per frame (down, right, up, left);
    # frames 0, 1, 2 are also the guard facing down, right, up
    "spin": [(SPIN + 4 * i, pose(TUCK, flip=(0, 90 * i, 0))) for i in range(4)],
    # on its back: rolled over sideways, the dome on the ground, legs up in the air and
    # kicking (the tripods swap), the claw up, the stalks poking out forward under the rim
    "back": [
        (BACK, pose(legs(rx=(-40, -40, -40), fwd=(10, 0, -10), a=(-15, 0), b=(15, 0)),
                    root=("loc", 0, 0, -1.2), flip=(0, 0, 180), arm_R=(-30, 0, 10),
                    hand_R=(-105, 0, 0), finger_R=(30, 0, 0), **stalks(100, 10))),
        (BACK + 8, pose(legs(rx=(-40, -40, -40), fwd=(10, 0, -10), a=(15, 0), b=(-15, 0)),
                        root=("loc", 0, 0, -1.2), flip=(0, 0, 180), arm_R=(-24, 0, 16),
                        hand_R=(-95, 0, 0), finger_R=(10, 0, 0), **stalks(95, -6))),
    ],
    # death: the hubcap pops up off the jolted body, tumbles off over its small claw's side
    # and lands face up behind it; the bare navy body sinks, the legs curl in under it, the
    # big claw drops
    "death": [
        (DEATH, pose(legs(rx=(-6, -6, -6)), lift=("loc", 0, 0, -1.4), pivot=(6, 0, 0),
                     cap=("loc", 1.0, 0, 6.0), lid=(0, 0, -24), arm_R=(20, 0, -10),
                     hand_R=(10, 0, 0), finger_R=(50, 0, 0), **stalks(-30, 24))),
        (DEATH + 12, pose(legs(rx=(-24, -26, -24), fwd=(-8, 0, 8)), lift=("loc", 0, 0, -2.4),
                          pivot=(6, 0, -6), cap=("loc", 10.0, 5.0, 7.0), lid=(0, 0, -100),
                          arm_R=(-6, 0, -20), hand_R=(-6, 0, 0), finger_R=(30, 0, 0),
                          **stalks(30, 30))),
        (DEATH + 24, pose(legs(rx=(-40, -44, -40), fwd=(-14, 0, 14)), lift=("loc", 0, 0, -2.6),
                          pivot=(4, 0, -6), cap=("loc", 15.0, 7.0, 3.0), lid=(0, 0, 12),
                          arm_R=(-10, 0, -30), hand_R=(-10, 0, 10), finger_R=(24, 0, 0),
                          hand_L=(40, 0, 0), **stalks(36, 50, rx_r=30, rz_r=-40))),
    ],
}
for f in FACINGS:
    ACTIONS[f"jab_{f}"] = jab(f)
    ACTIONS[f"clamp_{f}"] = clamp(f)
    ACTIONS[f"hurt_{f}"] = hurt(f)

SHOTS = []
for f in FACINGS:
    t = FACE[f]
    SHOTS += [
        (f"crab_walk_{f}", "walk", f, [WALK + 8 * i for i in range(4)], LAMP_WARM),
        (f"crab_idle_{f}", "idle", f, [IDLE, IDLE + 30], LAMP_WARM),
        (f"crab_jab_{f}", f"jab_{f}", f, [t + JAB + i for i in (0, 5, 10, 20)],
         [LAMP_HOT, LAMP_HOT, LAMP_HOT, LAMP_WARM]),
        (f"crab_clamp_{f}", f"clamp_{f}", f, [t + CLAMP + 10 * i for i in range(4)],
         [LAMP_HOT, LAMP_HOT, LAMP_HOT, LAMP_WARM]),
        (f"crab_hurt_{f}", f"hurt_{f}", f, [t + HIT, t + STUN, t + STUN + 10],
         [LAMP_WARM, LAMP_DARK, LAMP_DARK]),
    ]
# facing free: the spin turns by itself, on its back and the death read the same from all
SHOTS += [
    ("crab_spin", "spin", "down", [SPIN + 4 * i for i in range(4)], LAMP_WARM),
    ("crab_back", "back", "down", [BACK, BACK + 8], LAMP_DARK),
    ("crab_death", "death", "down", [DEATH, DEATH + 12, DEATH + 24], LAMP_DARK),
]
# per frame: the big claw's tip and hinge (a snap spark, hit boxes), both eyes' lamps (the
# wind up light), the old eye key on the right stalk's foot
MARKS = {"tip": "tip.R", "hinge": "finger.R", "eye": "stalk.R", "lamp_l": "eye.L",
         "lamp_r": "eye.R"}
