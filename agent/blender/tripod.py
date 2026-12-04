# the survey tripod (sight stalker, kb/enemy-concepts.txt 895-1183): a theodolite gone feral
# on three long straight wooden legs. no joints: a leg lifts by telescoping its lower section
# into the upper one under the sand clamp band, as a survey tripod's legs slide; ink spiked
# shoes; a brass plumb bob on a bare 1 px ink string hangs from the leg plate to ~6 px over the
# ground (it swings in the walk, hangs still once planted: the count's tell). the head turns
# on its own (a theodolite on its base): legs and bob are facing free shots (the head hidden),
# the head is an overlay per facing (legs and bob hidden) at its planted height in the same
# cell, so the game lays it over any leg frame, shifted by the hub mark's move.
# TRIPOD=a|b picks a look: a, a wide brass box with the scope across its top on two
# standards (a classic theodolite); b, a taller narrow box, the scope through it under a sun
# hood. the lens is navy; its middle px (mark lens) is the game's lamp dot.
# units are art px, z up, facing -y. legs and the bob are placed by points (feet, hub): the
# poses solve each bone's turn and slide, so planted feet never drift.

import math
import os
import sys

import bpy
from mathutils import Euler, Matrix, Vector

sys.path.insert(0, os.path.dirname(__file__))
from shapes import PARTS, add, disc, mul, part, rod, sub, unit

LOOK = os.environ.get("TRIPOD", "a")

CELL = (48, 48)
GROUND = (24.0, 44.0)
TILT = 0.4

# the head's bottom middle (where the legs meet), the plate under it, the string's top
HZ = 27.0
PLATE = 1.4
STRING_TOP = (-1.5, 0.0, HZ - PLATE)
BOB_LEN = HZ - PLATE - 6.0
# feet in a three quarter stance: the front leg off the middle so the bob hangs clear
FEET = {"f": (6.0, -2.4, 0.0), "r": (16.5, 9.5, 0.0), "l": (-16.0, 8.5, 0.0)}
ATTACH_R = 2.0
BAND_AT = 0.5
SHOE = 2.8


def attach(k):
    fx, fy, _ = FEET[k]
    d = math.hypot(fx, fy)
    return (fx / d * ATTACH_R, fy / d * ATTACH_R, HZ - 0.8)


BONES = [
    ("root", None, (0, 0, 0), (0, 0, 1)),
    ("hub", "root", (0, 0, HZ), (0, 0, HZ + 1)),
    ("tilt", "hub", (0, 0, HZ), (0, 0, HZ + 1)),
    ("turret", "tilt", (0, 0, HZ), (0, 0, HZ + 1)),
    # seats carry a part's move, their child its turn (a key holds one of the two)
    ("bobseat", "root", STRING_TOP, add(STRING_TOP, (0, 0, 1))),
    ("bob", "bobseat", STRING_TOP, add(STRING_TOP, (0, 0, -BOB_LEN))),
]
for k, foot in FEET.items():
    a = attach(k)
    b = add(a, mul(sub(foot, a), BAND_AT))
    BONES.append((f"seat.{k}", "root", a, add(a, (0, 0, 1))))
    BONES.append((f"leg.{k}", f"seat.{k}", a, foot))
    BONES.append((f"shin.{k}", f"leg.{k}", b, foot))

# the head per look: (lens centre, parts builder)
if LOOK == "a":
    SZ = HZ + 10.0
    LENS = (0.5, -7.2, SZ)
else:
    SZ = HZ + 8.4
    LENS = (0.5, -7.6, SZ)
BONES.append(("lens", "turret", LENS, add(LENS, (0, -1, 0))))

# the leg plate (the tripod's own head, legs hinge on its rim) and the legs
disc_z = HZ - PLATE / 2
part("plate", "tilt", "cylinder", (3.0, 3.0, PLATE / 2), (0, 0, disc_z), "tripod_brass")
for k, foot in FEET.items():
    a = attach(k)
    d = unit(sub(foot, a))
    b = add(a, mul(sub(foot, a), BAND_AT))
    rod(f"leg.{k}", f"leg.{k}", a, add(b, mul(d, 0.6)), 0.75, "tripod_leg")
    rod(f"band.{k}", f"leg.{k}", add(b, mul(d, -0.6)), add(b, mul(d, 0.6)), 1.05,
        "tripod_band")
    rod(f"shin.{k}", f"shin.{k}", add(b, mul(d, -6.0)), add(foot, mul(d, -SHOE)), 0.7,
        "tripod_leg")
    rod(f"shoe.{k}", f"shin.{k}", add(foot, mul(d, -SHOE - 0.4)), foot, 1.15, "tripod_shoe",
        "cone")
# the plumb bob: a brass cone point down under a cap, on a bare ink string
bob_top = add(STRING_TOP, (0, 0, -BOB_LEN + 4.2))
rod("string", "bob", add(STRING_TOP, (0, 0, 0.3)), add(bob_top, (0, 0, -0.4)), 0.32,
    "tripod_string")
part("bob_cap", "bob", "sphere", (1.1, 1.1, 0.9), add(bob_top, (0, 0, -0.6)), "tripod_bob",
     shade=add(bob_top, (0, 0, -2.0)))
rod("bob", "bob", add(bob_top, (0, 0, -1.0)), add(STRING_TOP, (0, 0, -BOB_LEN)), 1.7,
    "tripod_bob", "cone")

# the head: a dark tribrach on the plate with three sand levelling screws (the turning base),
# then the look's box, scope, lens, vial
part("tribrach", "turret", "cylinder", (2.8, 2.8, 0.8), (0, 0, HZ + 0.8), "iron")
for i, turn in enumerate((-50, 50, 180)):
    r = math.radians(turn)
    part(f"screw{i}", "turret", "sphere", (0.55, 0.55, 0.55),
         (2.8 * math.sin(r), -2.8 * math.cos(r), HZ + 0.8), "tripod_band")
lx, ly, lz = LENS
if LOOK == "a":
    # a low wide box, two standards holding the scope on its axis, the scope through them
    # (the objective flared and out front, the eyepiece small behind)
    part("box", "turret", "box", (5.5, 4.0, 2.6), (0, 0, HZ + 4.2), "tripod_brass")
    for s in (-1, 1):
        part(f"standard{s}", "turret", "box", (0.9, 1.6, 2.0), (lx + s * 3.0, 0, lz - 1.4),
             "tripod_brass")
    rod("scope", "turret", (lx, ly + 1.0, lz), (lx, 3.6, lz), 1.3, "tripod_brass")
    rod("bezel", "turret", (lx, ly, lz), (lx, ly + 1.4, lz), 1.6, "tripod_brass")
    rod("eyepiece", "turret", (lx, 3.6, lz), (lx, 4.8, lz), 0.9, "iron")
    rod("vial", "turret", (-4.6, -2.0, HZ + 7.0), (-4.6, 1.6, HZ + 7.0), 0.6, "tripod_vial")
    part("bubble", "turret", "sphere", (0.4, 0.4, 0.4), (-4.7, -0.6, HZ + 7.4), "tripod_bubble")
else:
    part("box", "turret", "box", (4.0, 3.4, 4.6), (0, 0, HZ + 6.2), "tripod_brass")
    rod("scope", "turret", (lx, ly + 1.0, lz), (lx, 4.2, lz), 1.45, "tripod_brass")
    rod("bezel", "turret", (lx, ly, lz), (lx, ly + 1.2, lz), 1.8, "tripod_brass")
    rod("eyepiece", "turret", (lx, 4.2, lz), (lx, 5.4, lz), 1.0, "iron")
    part("hood", "turret", "box", (2.4, 2.6, 0.35), (lx, ly + 1.8, lz + 2.3), "tripod_brass")
    part("knob", "turret", "sphere", (0.8, 0.8, 0.8), (4.3, -0.6, HZ + 5.2), "tripod_brass")
    rod("vial", "turret", (-2.0, 0.6, HZ + 11.3), (1.6, 0.6, HZ + 11.3), 0.6, "tripod_vial")
    part("bubble", "turret", "sphere", (0.4, 0.4, 0.4), (0.4, 0.3, HZ + 11.7), "tripod_bubble")
part("lens_glass", "turret", "cylinder", (1.3, 1.3, 0.2), (lx, ly - 0.05, lz), "tripod_lens",
     rot=(90, 0, 0))
part("crack", "turret", "box", (0.25, 0.3, 1.6), (lx, ly - 0.3, lz), "tripod_crack",
     rot=(0, 35, 0))

LEGS = (["plate", "string", "bob_cap", "bob"] +
        [f"{p}.{k}" for k in FEET for p in ("leg", "band", "shin", "shoe")])
BOB = ["string", "bob_cap", "bob"]
HEAD = [p[0] for p in PARTS if p[1] == "turret"]
CRACK = ["crack"]

# pose solving: every bone's rest frame (roll 0, as export.py's edit bones get), then each
# leg and the bob aimed from their placed top to their placed end
REST = {name: (head, tail) for name, _p, head, tail in BONES}


def frame3(name):
    head, tail = REST[name]
    return bpy.types.Bone.MatrixFromAxisRoll(Vector(sub(tail, head)).normalized(), 0.0)


UP = frame3("tilt")


def deg(m):
    return tuple(math.degrees(a) for a in m.to_euler("XYZ"))


def turned(rest_dir, new_dir, name):
    r = Vector(rest_dir).normalized().rotation_difference(Vector(new_dir).normalized())
    m = frame3(name)
    return deg(m.inverted() @ r.to_matrix() @ m)


def pose(hub=(0, 0, 0), tilt=(0, 0, 0), turret=(0, 0, 0), feet=None, bob=(0, 0, -1)):
    feet = {**FEET, **(feet or {})}
    world = UP @ Euler([math.radians(a) for a in tilt], "XYZ").to_matrix() @ UP.inverted()
    pivot = Vector((0, 0, HZ)) + Vector(hub)

    def placed(p):
        return pivot + world @ (Vector(p) - Vector((0, 0, HZ)))

    p = {"root": (0, 0, 0), "hub": ("loc", *hub), "tilt": tilt, "turret": turret}
    for k, foot in feet.items():
        a0 = Vector(attach(k))
        a1 = placed(attach(k))
        rest = Vector(FEET[k]) - a0
        now = Vector(foot) - a1
        p[f"seat.{k}"] = ("loc", *(a1 - a0))
        p[f"leg.{k}"] = turned(rest, now, f"leg.{k}")
        p[f"shin.{k}"] = ("loc", *(rest.normalized() * (now.length - rest.length)))
        if rest.length - now.length > (1 - BAND_AT) * rest.length - SHOE - 0.8:
            print(f"tripod: leg {k} slid past its band ({now.length:.1f} of {rest.length:.1f})")
    p["bobseat"] = ("loc", *(placed(STRING_TOP) - Vector(STRING_TOP)))
    p["bob"] = turned((0, 0, -1), bob, "bob")
    return p


def out(k, by, up):
    fx, fy, _ = FEET[k]
    d = math.hypot(fx, fy)
    return (fx + fx / d * by, fy + fy / d * by, up)


# the rotary gait: one leg at a time telescopes up and swings out a little (facing free), the
# hub leans 1 px over the two planted legs, the bob lags against the lean
WALK = {
    "f": dict(hub=(0, 1.2, -1.0), bob=(0, 0.25, -1)),
    "r": dict(hub=(-1.3, 0.4, 0), bob=(0.16, 0, -1)),
    "l": dict(hub=(1.3, 0.6, 0), bob=(-0.16, 0, -1)),
}
# the kicks: lift (the leg drawn up, the hub loaded away from the facing), stab (the spiked
# shoe thrust out toward it, the hub thrown after it)
KICK = {
    "down": ("f", dict(feet={"f": (4.0, 0.5, 7.0)}, hub=(0, 1.6, 0.4), bob=(0, -0.3, -1)),
             dict(feet={"f": (7.5, -9.0, 2.6)}, hub=(0, -1.8, -1.0), bob=(0, 0.35, -1))),
    "up": ("r", dict(feet={"r": (10.0, 8.0, 7.0)}, hub=(0, -1.4, 0.4), bob=(0, 0.3, -1)),
           dict(feet={"r": (11.0, 24.0, 4.0)}, hub=(0, 2.0, -0.8), bob=(0, -0.35, -1))),
    "right": ("r", dict(feet={"r": (9.5, 9.0, 7.0)}, hub=(-1.6, 0, 0.4), bob=(0.3, 0, -1)),
              dict(feet={"r": (20.0, 8.0, 4.0)}, hub=(2.0, 0, -0.8), bob=(-0.35, 0, -1))),
    "left": ("l", dict(feet={"l": (-10.0, 6.0, 7.0)}, hub=(1.6, 0, 0.4), bob=(-0.3, 0, -1)),
             dict(feet={"l": (-20.0, 5.0, 4.0)}, hub=(-2.0, 0, -0.8), bob=(0.35, 0, -1))),
}
# the head per facing: idle, droop (cooling: tipped toward the facing, the lens dark), hurt
# (knocked back: tipped away and twisted)
FACE = {"down": 0.0, "up": 180.0, "right": 90.0}
HEADS = {"idle": (0, 0), "droop": (24, 0), "hurt": (-14, 0)}

PLANT, WALK_T, KICK_T, TOPPLE, DEATH, FOLD, HEAD_T = 0, 10, 100, 200, 300, 400, 1000
ACTIONS = {"plant": [(PLANT, pose())]}
ACTIONS["walk"] = [(WALK_T + 10 * i, pose(feet={k: out(k, 2.4, 5.0)}, **WALK[k]))
                   for i, k in enumerate(("f", "r", "l"))]
for i, (f, (k, lift, stab)) in enumerate(KICK.items()):
    t = KICK_T + 20 * i
    ACTIONS[f"kick_{f}"] = [(t, pose(**lift)), (t + 10, pose(**stab))]
# toppled onto its left side, the head on the ground, the legs telescoped short and kicking
SIDE = dict(hub=(-1.0, 0, -HZ + 6.0), tilt=(0, 0, 88))
ACTIONS["topple"] = [
    (TOPPLE, pose(**SIDE, feet={"f": (19.0, -3.0, 3.0), "r": (16.0, 9.0, 17.0),
                                "l": (21.0, 5.0, 10.0)}, bob=(0.3, 1, -0.25))),
    (TOPPLE + 10, pose(**SIDE, feet={"f": (20.0, -2.0, 9.0), "r": (18.0, 10.0, 13.0),
                                     "l": (15.0, 4.0, 16.0)}, bob=(0.5, 1, -0.2))),
]
# death: the clamps give, the legs splay and slide in (two frames), then the head drops
# between them, the cracked lens up
ACTIONS["death"] = [
    (DEATH, pose(hub=(0, 1.0, -4.0), tilt=(6, 0, 8), bob=(0.3, 0, -1),
                 feet={"f": (7.0, -2.4, 0.0), "r": (18.5, 11.0, 0.0), "l": (-18.0, 10.0, 0.0)})),
    (DEATH + 10, pose(hub=(0, 3.0, -10.0), tilt=(10, 0, -12), bob=(-0.9, 0.6, -1),
                      feet={"f": (11.0, -2.4, 0.0), "r": (19.0, 12.0, 0.0),
                            "l": (-19.0, 10.0, 0.0)})),
    (DEATH + 20, pose(hub=(0, 4.0, -HZ + 3.0), tilt=(-30, 0, 24), bob=(0.4, 1, -0.05),
                      feet={"f": (18.0, -2.4, 0.0), "r": (21.0, 15.0, 0.0),
                            "l": (-21.0, 13.0, 0.0)})),
]
# asleep: the legs closed into one pole and telescoped short, the head bowed, the bob
# stowed (hidden)
ACTIONS["fold"] = [(FOLD, pose(hub=(0, 0.0, -3.0), turret=(30, 0, 0),
                               feet={"f": (1.4, -0.8, 0.0), "r": (1.3, 1.2, 0.0),
                                     "l": (-1.4, 0.6, 0.0)}, bob=(0, -0.05, -1)))]
for j, f in enumerate(FACE):
    ACTIONS[f"head_{f}"] = [(HEAD_T + 100 * j + 10 * i, pose(turret=(rx, FACE[f] + ry, 0)))
                            for i, (rx, ry) in enumerate(HEADS.values())]

SHOTS = [
    ("tripod_plant", "plant", "down", [PLANT], HEAD),
    ("tripod_walk", "walk", "down", [WALK_T, WALK_T + 10, WALK_T + 20], HEAD),
]
for i, f in enumerate(KICK):
    SHOTS.append((f"tripod_kick_{f}", f"kick_{f}", "down",
                  [KICK_T + 20 * i, KICK_T + 20 * i + 10], HEAD))
SHOTS += [
    ("tripod_topple", "topple", "down", [TOPPLE, TOPPLE + 10], CRACK),
    ("tripod_death", "death", "down", [DEATH, DEATH + 10, DEATH + 20], []),
    ("tripod_fold", "fold", "down", [FOLD], CRACK + BOB),
]
for j, f in enumerate(FACE):
    SHOTS.append((f"tripod_head_{f}", f"head_{f}", "down",
                  [HEAD_T + 100 * j + 10 * i for i in range(3)], LEGS + CRACK))
MARKS = {"lens": "lens", "hub": "hub", "string": "bobseat"}
# review only (the judge's strips, never on the sheet): the whole tripod per facing, planted
# and walking, as the game stacks the head over the legs
REVIEW_T = 2000
for j, f in enumerate(FACE):
    t = REVIEW_T + 100 * j
    ACTIONS[f"review_{f}"] = ([(t, pose(turret=(0, FACE[f], 0)))] +
                              [(t + 10 * (i + 1), pose(feet={k: out(k, 2.4, 5.0)},
                                                       turret=(0, FACE[f], 0), **WALK[k]))
                               for i, k in enumerate(("f", "r", "l"))])
    SHOTS.append((f"review_{f}", f"review_{f}", "down", [t + 10 * i for i in range(4)], CRACK))


