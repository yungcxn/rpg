# the banger (kb/enemy-concepts.txt 3.4): a propane bird scarer gone wild. a gas bottle body
# (rust, flaking orange paint bands) on four stubby iron legs, a long flared brass horn on a
# turntable on its back, a pilot lamp at the horn's breech (warm calm, snow for the last
# ticks of the hiss: roll only, dark while it vents). it hisses (steam at the mouth), bangs
# (a flash, the horn recoils), vents, then the turntable turns the horn a quarter clockwise.
# BANGER=a|b picks a look concept: a, the bottle lying on its legs like a squat pig, the horn
# along its back; b, the bottle standing upright, the horn on top like a cannon on a post.
# about 32x24, exported in a 64x32 cell (the sheet band, agent/workfiles/art/banger/sheet.txt).
# units are art px, z up, facing -y. export.py
# builds it, `px raster` puts it.

import math
import os

LOOK = os.environ.get("BANGER", "a")
S = 1.15

CELL = (64, 32)
GROUND = (32.0, 28.0)
TILT = 0.35


def add(*vs):
    return tuple(sum(v[i] for v in vs) for i in range(3))


def sc(v):
    return tuple(c * S for c in v)


if LOOK == "a":
    R = 4.2 * S
    BODY = sc((0, 1.0, 7.0))
    TOP = sc((0, 0.6, 11.4))
    HORN_Z = 12.8 * S
    LEGS = {k: sc(v) for k, v in {"fl": (3.0, -4.4), "fr": (-3.0, -4.4), "bl": (3.0, 6.4),
                                  "br": (-3.0, 6.4)}.items()}
else:
    R = 3.9 * S
    BODY = sc((0, 0.0, 8.0))
    TOP = sc((0, 0.0, 16.6))
    HORN_Z = 18.0 * S
    LEGS = {k: sc(v) for k, v in {"fl": (3.0, -3.0), "fr": (-3.0, -3.0), "bl": (3.0, 3.0),
                                  "br": (-3.0, 3.0)}.items()}
BREECH = (0, TOP[1] + 3.4 * S, HORN_Z)
NECK = (0, TOP[1] - 7.6 * S, HORN_Z)
MOUTH = (0, TOP[1] - 12.4 * S, HORN_Z)
LEG_TOP = 3.4 * S if LOOK == "a" else 4.0 * S

BONES = [
    ("root", None, (0, 0, 0), (0, 0, 1)),
    # lift: the brace sinks it, the bang jolts it; pivot rocks it (rx - tips it back)
    ("lift", "root", BODY, add(BODY, (0, 0, 1))),
    ("pivot", "lift", BODY, add(BODY, (0, 0, 1))),
    # the turntable: ry turns the horn about the vertical (+ counterclockwise from above)
    ("turret", "pivot", TOP, add(TOP, (0, 0, 1))),
    # the horn lies flat along -y: recoil slides it back (loc + y), horn rx + raises its mouth
    ("recoil", "turret", BREECH, add(BREECH, (0, -1.0, 0))),
    ("horn", "recoil", BREECH, add(BREECH, (0, -1.0, 0))),
]
for leg, (x, y) in LEGS.items():
    sx = 1 if x > 0 else -1
    BONES.append((f"leg.{leg}", "pivot", (x, y, LEG_TOP), (x + 0.6 * sx, y, 0.6)))

PARTS = []


def part(name, bone, shape, size, at, mat, rot=(0, 0, 0), shade=None):
    PARTS.append((name, bone, shape, size, at, rot, mat, shade))


# a cylinder, cone or sphere from a to b (a cone's point at b), radii across it
def segment(name, bone, shape, radius, a, b, mat, shade=None):
    d = [b[i] - a[i] for i in range(3)]
    n = math.sqrt(sum(v * v for v in d))
    rx = math.degrees(math.asin(-d[1] / n))
    ry = math.degrees(math.atan2(d[0], d[2]))
    mid = tuple((a[i] + b[i]) / 2 for i in range(3))
    part(name, bone, shape, (radius, radius, n / 2), mid, mat, (rx, ry, 0), shade)


bx, by, bz = BODY
if LOOK == "a":
    # the bottle on its side: a rust drum with domed ends, two orange bands, a valve at the
    # front end
    half = 6.0 * S
    segment("drum", "pivot", "cylinder", R, (0, by - half, bz), (0, by + half, bz), "bottle",
            BODY)
    for end, sy in (("front", -1), ("back", 1)):
        part(f"cap.{end}", "pivot", "sphere", (R, 2.6 * S, R), (0, by + sy * half, bz),
             "bottle", shade=BODY)
    for i, dy in enumerate((-3.0 * S, 3.4 * S)):
        segment(f"band{i}", "pivot", "cylinder", R + 0.2, (0, by + dy - 0.6, bz),
                (0, by + dy + 0.6, bz), "bottle_band", BODY)
    segment("valve", "pivot", "cylinder", 0.8, (0, by - half - 2.0 * S, bz + 1.0),
            (0, by - half - 3.0 * S, bz + 1.2), "iron")
else:
    # the bottle upright: a rust drum, a domed top, two orange bands, the valve collar
    half = 4.8 * S
    segment("drum", "pivot", "cylinder", R, (0, by, bz - half), (0, by, bz + half), "bottle",
            BODY)
    part("dome", "pivot", "sphere", (R, R, 2.8 * S), (0, by, bz + half), "bottle", shade=BODY)
    part("foot", "pivot", "sphere", (R, R, 1.2 * S), (0, by, bz - half), "bottle", shade=BODY)
    for i, dz in enumerate((-2.4 * S, 2.2 * S)):
        segment(f"band{i}", "pivot", "cylinder", R + 0.2, (0, by, bz + dz - 0.6),
                (0, by, bz + dz + 0.6), "bottle_band", BODY)
    segment("collar", "pivot", "cylinder", 1.8 * S, (0, by, TOP[2] - 1.6 * S), (0, by, TOP[2]),
            "iron")
# the turntable, the horn: a brass tube flaring to a bell with a dark mouth, an iron breech
# with the pilot lamp on it
segment("table", "turret", "cylinder", 2.6 * S, add(TOP, (0, 0, -0.3)), add(TOP, (0, 0, 0.6)),
        "iron")
segment("mount", "turret", "cylinder", 0.9 * S, TOP, (0, TOP[1], HORN_Z), "iron")
segment("tube", "horn", "cylinder", 1.0 * S, BREECH, NECK, "brass")
segment("bell", "horn", "cone", 3.8 * S, MOUTH, add(NECK, (0, 2.0 * S, 0)), "brass")
segment("mouth", "horn", "cylinder", 3.2 * S, add(MOUTH, (0, 0.05, 0)),
        add(MOUTH, (0, -0.15, 0)), "pupil")
segment("breech", "horn", "cylinder", 1.4 * S, add(BREECH, (0, 1.2 * S, 0)),
        add(BREECH, (0, -0.4 * S, 0)), "iron")
LAMP_AT = add(BREECH, (0, 0.4 * S, 1.6 * S))
# the snow lamp swells (the last ticks of the hiss)
for lamp, r in (("lamp", 0.9), ("lamp_snow", 1.5), ("lamp_off", 0.9)):
    part(lamp, "horn", "sphere", (r, r, r), LAMP_AT, lamp)
# the hiss: steam at the mouth, growing; the bang: a flash fan (about 90 degrees) round a hot
# core; the vent: steam off the breech
part("steam1", "horn", "sphere", (1.6, 1.6, 1.6), add(MOUTH, (0.6, -1.6, 0.8)), "puff")
part("steam2", "horn", "sphere", (2.2, 2.2, 2.2), add(MOUTH, (-0.8, -3.2, 1.8)), "puff")
part("steam3", "horn", "sphere", (2.8, 2.8, 2.8), add(MOUTH, (0.8, -5.0, 3.0)), "puff")
part("steam4", "horn", "sphere", (1.8, 1.8, 1.8), add(MOUTH, (-1.8, -1.8, -0.6)), "puff")
segment("flash", "horn", "cone", 4.8 * S, add(MOUTH, (0, -9.0 * S, -3.0)),
        add(MOUTH, (0, 0.6, 0)), "flash")
part("core", "horn", "sphere", (3.2, 3.2, 3.2), add(MOUTH, (0, -2.4, 0)), "flash_core")
part("vent1", "horn", "sphere", (1.8, 1.8, 1.8), add(LAMP_AT, (0.6, 1.0, 2.0)), "puff")
part("vent2", "horn", "sphere", (2.4, 2.4, 2.4), add(LAMP_AT, (-0.6, 1.8, 4.4)), "puff")
# four stubby iron legs with round feet
for leg, (x, y) in LEGS.items():
    sx = 1 if x > 0 else -1
    segment(f"leg.{leg}", f"leg.{leg}", "cylinder", 1.0 * S, (x, y, LEG_TOP),
            (x + 0.6 * sx, y, 0.6), "iron")
    part(f"foot.{leg}", f"leg.{leg}", "sphere", (1.2 * S, 1.4 * S, 0.6 * S),
         (x + 0.7 * sx, y, 0.5), "iron")

FX = ["steam1", "steam2", "steam3", "steam4", "flash", "core", "vent1", "vent2"]
LAMPS = ("lamp", "lamp_snow", "lamp_off")


def hide(lamp, *shown):
    return [x for x in LAMPS if x != lamp] + [f for f in FX if f not in shown]


REST = {b: (0, 0, 0) for b, *_ in BONES}
REST["root"] = ("loc", 0, 0, 0)
REST["lift"] = ("loc", 0, 0, 0)
REST["recoil"] = ("loc", 0, 0, 0)


def pose(**bones):
    p = dict(REST)
    for k, v in bones.items():
        p[k.replace("_f", ".f").replace("_b", ".b")] = v
    return p


# the death's crack: a dark split down the bottle's front, shown only while it dies
bx, by, bz = BODY
part("crack", "pivot", "box", (0.35, 0.4, 2.6 * S), (0.9, by - R - 0.1, bz + 0.6), "pupil",
     rot=(0, 18, 0))


# legs: rx + swings a leg back, ry splays it out (the brace); pivot: rx + leans it forward,
# rz rolls it sideways
def waddle(a, rock, bob):
    return pose(lift=("loc", 0, 0, bob), pivot=(0, rock, 0), leg_fl=(-a, 0, 0),
                leg_br=(-a, 0, 0), leg_fr=(a, 0, 0), leg_bl=(a, 0, 0), horn=(-2 * bob, 0, 0))


BRACED = dict(lift=("loc", 0, 0, -1.0), leg_fl=(-14, 22, 0), leg_fr=(-14, -22, 0),
              leg_bl=(14, 22, 0), leg_br=(14, -22, 0))
FACINGS = ("down", "up", "right")
# facing up the bell rises over the body: the horn dips there so every shot fits 32 px
DIP = {"down": 0, "up": -15, "right": 0}
FACE = {"down": 0, "up": 1000, "right": 2000}
WALK, HISS, BANG, SHOVE, HURT = 0, 100, 200, 300, 400
TURN_DR, TURN_RU, TOPPLE, DEATH = 3000, 3100, 3200, 3300


def dipped(f, keys):
    out = []
    for t, p in keys:
        rx, ry, rz = p["horn"]
        out.append((FACE[f] + t, {**p, "horn": (rx + DIP[f], ry, rz)}))
    return out


def moves(f):
    # facing up a forward lean hides the dipped bell behind the bottle: the vent and the kick
    # hold the horn up against it there
    up = f == "up"
    return {
        "walk": [(WALK + 8 * i, waddle(a, r, b)) for i, (a, r, b) in
                 enumerate(((22, 5, 0.0), (0, 0, 0.8), (-22, -5, 0.0), (0, 0, 0.8)))],
        # braced (also the idle), the pressure rising: the horn lifts, the bottle leans in
        "hiss": [
            (HISS, pose(**BRACED)),
            (HISS + 10, pose(**BRACED, pivot=(1.5, 0, 0), horn=(4, 0, 0))),
            (HISS + 20, pose(**BRACED, pivot=(3, 0, 0), horn=(7, 0, 0))),
        ],
        # the bang: the horn kicked back and up, the bottle rocked back; the vent: sunk,
        # the horn sagging, spent (also its sleep)
        "bang": [
            (BANG, pose(**BRACED, pivot=(-3, 0, 0), horn=(4, 0, 0), recoil=("loc", 0, 2.0, 0))),
            (BANG + 10, pose(lift=("loc", 0, 0, -1.6), pivot=(4, 0, 0),
                             horn=(4 if up else -9, 0, 0),
                             leg_fl=(-8, 12, 0), leg_fr=(-8, -12, 0), leg_bl=(8, 12, 0),
                             leg_br=(8, -12, 0))),
        ],
        # the cock: the bottle leans back off its kicking leg, the near front leg drawn back;
        # the kick: the leg and the bottle thrown toward the facing
        "shove": [
            (SHOVE, pose(**{**BRACED, "leg_fr": (40, -10, 0), "lift": ("loc", 0, 1.0, -0.6)},
                         pivot=(-9, 0, -6), horn=(-4, 0, 0))),
            (SHOVE + 10, pose(**{**BRACED, "leg_fr": (-70, -6, 0),
                                 "lift": ("loc", 0, -1.6, -1.0)}, pivot=(12, 0, 4),
                              horn=(12 if up else -4, 0, 0))),
        ],
        # knocked back: tipped away from the hit, the front feet off the ground
        "hurt": [
            (HURT, pose(lift=("loc", 0, 1.4, -0.6), pivot=(-12, 0, 9), horn=(-9, 0, 0),
                        leg_fl=(-24, 10, 0), leg_fr=(-24, -10, 0), leg_bl=(10, 14, 0),
                        leg_br=(10, -14, 0))),
        ],
    }


ACTIONS = {}
for f in FACINGS:
    for name, keys in moves(f).items():
        ACTIONS[f"{name}_{f}"] = dipped(f, keys)
# the turns: braced, the turntable a step from one facing toward the next (from above, + is
# counterclockwise: down to right, right to up); the bottle rocks against the torque, a
# front foot shuffles; toward up the horn dips like facing up
SHUFFLE = {1: dict(leg_fl=(-30, 22, 0), pivot=(0, 0, -4)), 2: {},
           3: dict(leg_fr=(-30, -22, 0), pivot=(0, 0, 4))}


def turn(i, dip):
    return pose(**{**BRACED, "lift": ("loc", 0, 0, -1.0 - 0.4 * (i == 2)), **SHUFFLE[i]},
                turret=(0, 22.5 * i, 0), horn=(dip * i / 4, 0, 0))


ACTIONS["turn_dr"] = [(TURN_DR + 10 * i, turn(i, 0)) for i in range(1, 4)]
ACTIONS["turn_ru"] = [(TURN_RU + 10 * i, turn(i, DIP["up"])) for i in range(1, 4)]
# toppled off its brace onto its side, the horn askew, the legs kicking (ry swings a lying
# leg up and down on screen)
SIDE = dict(lift=("loc", 0, 0, -4.4), pivot=(0, 0, 90), turret=(0, 60, 0), horn=(5, 0, 0))
ACTIONS["topple"] = [
    (TOPPLE, pose(**SIDE, leg_fl=(-10, 30, 0), leg_fr=(10, 0, 0), leg_bl=(10, -10, 0),
                  leg_br=(-10, -30, 0))),
    (TOPPLE + 10, pose(**SIDE, leg_fl=(10, -10, 0), leg_fr=(-10, -30, 0), leg_bl=(-10, 30, 0),
                       leg_br=(10, 0, 0))),
]
# death: cracked, hissing wildly, jolting side to side; then the burst wreck on its side
ACTIONS["death"] = [
    (DEATH, pose(**{**BRACED, "lift": ("loc", 0.4, 0, -0.4)}, pivot=(-3, 0, 7),
                 turret=(0, 14, 0), horn=(10, 0, 0))),
    (DEATH + 10, pose(**{**BRACED, "lift": ("loc", -0.4, 0, -1.2)}, pivot=(2, 0, -7),
                      turret=(0, -12, 0), horn=(4, 0, 0))),
    (DEATH + 20, pose(lift=("loc", 0, 0, -4.6), pivot=(0, 0, 90), turret=(0, 150, 0),
                      horn=(-20, 0, 0), leg_fl=(-10, 30, 0), leg_fr=(10, -30, 0),
                      leg_bl=(10, 30, 0), leg_br=(-10, -30, 0))),
]

# the sheet shots (agent/workfiles/art/banger/sheet.txt); the steam stays hidden (the game's dust), the
# bang's frame keeps its flash fan and core (the game's sparks alone read faint at 1x)
CRACK = ["crack"]
# the fan facing up runs off the cell's top: only the core there (the fan is narrowed and aimed
# down a little so facing right it fits the cell, tests/golden/clipped.txt)
BOOM = {"down": ("flash", "core"), "up": ("core",), "right": ("flash",)}
SHOTS = []
for f in FACINGS:
    t = FACE[f]
    SHOTS += [
        (f"banger_walk_{f}", f"walk_{f}", f, [t + WALK + 8 * i for i in range(4)],
         hide("lamp") + CRACK),
        # braced and the full pressure (the rising pose read the same as braced at 1x: the
        # game shivers the braced frame instead)
        (f"banger_hiss_{f}", f"hiss_{f}", f, [t + HISS, t + HISS + 20],
         [hide(x) + CRACK for x in ("lamp", "lamp_snow")]),
        (f"banger_bang_{f}", f"bang_{f}", f, [t + BANG, t + BANG + 10],
         [hide("lamp_snow", *BOOM[f]) + CRACK, hide("lamp_off") + CRACK]),
        (f"banger_shove_{f}", f"shove_{f}", f, [t + SHOVE, t + SHOVE + 10],
         hide("lamp") + CRACK),
        (f"banger_hurt_{f}", f"hurt_{f}", f, [t + HURT], hide("lamp") + CRACK),
    ]
SHOTS += [
    ("banger_turn_dr", "turn_dr", "down", [TURN_DR + 10 * i for i in range(1, 4)],
     hide("lamp") + CRACK),
    ("banger_turn_ru", "turn_ru", "right", [TURN_RU + 10 * i for i in range(1, 4)],
     hide("lamp") + CRACK),
    ("banger_topple", "topple", "down", [TOPPLE, TOPPLE + 10], hide("lamp_off") + CRACK),
    ("banger_death", "death", "down", [DEATH, DEATH + 10, DEATH + 20],
     [hide("lamp_snow"), hide("lamp_off"), hide("lamp_off")]),
]
MARKS = {"mouth": "horn"}
