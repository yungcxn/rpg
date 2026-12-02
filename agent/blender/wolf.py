# the werewolf (kb/design.md "werewolf mode"): hunched, big shoulders under a purple mane,
# red fur shaded purple and wine, a brown snout, sand eyes that glow, the player's torn
# brown trousers, long arms with pale claws, digitigrade legs, a bushy tail. 32x32 on the
# player's feet. facing -y, units art px. export.py builds it, `px rasterize` puts it.

import os

# palettes by role (agent/tools/raster.zig materials): the sheet's current colors, and three
# muted ones where red, purple and pink stay accents (the user 2026-12-02); pick one with
# WOLF_PALETTE=<name> on the export (kb/3d-pixel.txt)
PALETTES = {
    "current": dict(fur="fur", ruff="mane", tip="mane", paw="mane", brown="snout"),
}
for v in ("umber", "slate", "ink"):
    PALETTES[v] = {r: f"wolf_{r}_{v}" for r in ("fur", "ruff", "tip", "paw", "brown")}
M = PALETTES[os.environ.get("WOLF_PALETTE", "current")]

CELL = (32, 32)
GROUND = (16.0, 31.0)
TILT = 0.25

BONES = [
    ("root", None, (0, 0, 0), (0, 0, 1)),
    # scales the whole wolf about its feet (the change grows it out of the player)
    ("grow", "root", (0, 0, 0), (0, 0, 1)),
    ("pivot", "grow", (0, 0, 11.0), (0, 0, 12.0)),
    ("hips", "pivot", (0, 0.4, 10.5), (0, 0.4, 12.0)),
    ("spine", "hips", (0, 0.4, 12.0), (0, -0.6, 18.5)),
    ("neck", "spine", (0, -0.6, 18.5), (0, -1.6, 21.5)),
    ("head", "neck", (0, -1.6, 21.5), (0, -2.4, 27.0)),
    ("jaw", "head", (0, -2.8, 22.6), (0, -7.4, 22.0)),
    ("tail", "hips", (0, 3.2, 10.8), (0, 6.0, 9.0)),
    ("tail_tip", "tail", (0, 6.0, 9.0), (0, 8.4, 9.6)),
]
for side, sx in (("L", 1), ("R", -1)):
    BONES += [
        (f"upperarm.{side}", "spine", (6.2 * sx, -0.4, 17.6), (7.4 * sx, -0.6, 13.2)),
        (f"forearm.{side}", f"upperarm.{side}", (7.4 * sx, -0.6, 13.2),
         (7.6 * sx, -1.4, 8.8)),
        (f"hand.{side}", f"forearm.{side}", (7.6 * sx, -1.4, 8.8), (7.6 * sx, -2.0, 6.8)),
        (f"thigh.{side}", "hips", (3.2 * sx, 0.4, 10.4), (3.6 * sx, -1.6, 6.6)),
        (f"shin.{side}", f"thigh.{side}", (3.6 * sx, -1.6, 6.6), (3.6 * sx, 1.0, 3.0)),
        (f"foot.{side}", f"shin.{side}", (3.6 * sx, 1.0, 3.0), (3.6 * sx, -1.6, 0.6)),
    ]

BODY = (0, 0.6, 14.0)
HEAD = (0, -1.2, 24.4)
PARTS = []


def part(name, bone, shape, size, at, mat, rot=(0, 0, 0), shade=None):
    PARTS.append((name, bone, shape, size, at, rot, mat, shade))


def mirror(p):
    return (-p[0], p[1], p[2])


def pair(name, bone, shape, size, at, mat, rot=(0, 0, 0), shade=None):
    sided = any(b[0] == f"{bone}.L" for b in BONES)
    left, right = (f"{bone}.L", f"{bone}.R") if sided else (bone, bone)
    flipped = None if shade is None else mirror(shade)
    part(f"{name}.L", left, shape, size, at, mat, rot, shade)
    part(f"{name}.R", right, shape, size, mirror(at), mat, (rot[0], -rot[1], -rot[2]), flipped)


# body: a deep chest under the mane, a narrow waist, the torn trousers
part("chest", "spine", "sphere", (5.8, 4.0, 4.6), (0, -0.2, 16.0), M["fur"], shade=BODY)
part("waist", "hips", "sphere", (4.2, 3.2, 2.8), (0, 0.4, 12.0), M["fur"], shade=BODY)
part("trousers", "hips", "sphere", (4.4, 3.4, 2.2), (0, 0.4, 10.2), M["brown"])
# the mane: a purple ruff over the shoulders and up the neck, spiky at the back
part("mane", "spine", "sphere", (6.6, 4.4, 3.0), (0, 1.0, 19.0), M["ruff"],
     shade=(0, 1.0, 17.0))
for i, (x, y, z, rx, ry) in enumerate([
    (-4.8, 1.6, 20.4, 20, -55), (-2.0, 3.0, 21.6, 50, -20), (2.0, 3.0, 21.6, 50, 20),
    (4.8, 1.6, 20.4, 20, 55), (0.0, 4.2, 19.6, 75, 0), (-6.4, 0.6, 18.2, 0, -80),
    (6.4, 0.6, 18.2, 0, 80),
]):
    part(f"mane_spike{i}", "spine", "cone", (1.3, 1.3, 1.8), (x, y, z), M["tip"], (rx, ry, 0),
         (0, 1.0, 17.0))
# head: a broad skull, the brown snout and jaw, a black nose, ears, glowing eyes, fangs
part("skull", "head", "sphere", (4.3, 3.8, 3.6), (0, -0.8, 24.6), M["fur"], shade=HEAD)
part("snout", "head", "sphere", (2.1, 3.6, 1.7), (0, -4.6, 23.6), M["brown"], shade=HEAD)
part("nose", "head", "sphere", (1.0, 0.7, 0.7), (0, -8.0, 24.2), "pupil")
part("jaw", "jaw", "sphere", (1.7, 3.0, 0.8), (0, -4.6, 22.1), M["brown"])
pair("fang", "jaw", "cone", (0.4, 0.4, 0.7), (0.9, -6.6, 22.9), "fang", (180, 0, 0))
pair("eye", "head", "sphere", (0.85, 0.4, 0.6), (2.1, -3.3, 25.5), "wolf_eye")
pair("brow", "head", "box", (1.3, 0.5, 0.4), (2.1, -3.2, 26.4), M["fur"], (0, -20, 0))
pair("ear", "head", "cone", (1.6, 1.0, 3.0), (3.0, 0.2, 28.6), M["fur"], (0, 16, 0), HEAD)
pair("ear_in", "head", "cone", (0.8, 0.5, 1.8), (3.0, -0.6, 28.2), M["tip"], (0, 16, 0))
part("cheek_ruff", "head", "sphere", (4.6, 2.2, 1.8), (0, -0.4, 22.4), M["ruff"], shade=HEAD)
# arms: long, furred, dark hands with pale claws
pair("upperarm", "upperarm", "sphere", (1.8, 1.8, 2.8), (6.8, -0.5, 15.4), M["fur"],
     shade=BODY)
pair("forearm", "forearm", "sphere", (1.5, 1.5, 2.5), (7.5, -1.0, 11.0), M["fur"], shade=BODY)
pair("hand", "hand", "sphere", (1.4, 1.3, 1.2), (7.6, -1.7, 7.8), M["paw"])
for i, dx in enumerate((-0.8, 0.0, 0.8)):
    pair(f"claw{i}", "hand", "cone", (0.35, 0.35, 0.9), (7.6 + dx, -2.4, 6.4), "claw",
         (200, 0, 0))
# legs: torn trousers on the thighs, furred shins and long feet with claws
pair("thigh", "thigh", "sphere", (2.0, 2.2, 2.4), (3.4, -0.6, 8.6), M["brown"], shade=BODY)
pair("tatter", "thigh", "cone", (1.4, 1.0, 1.0), (3.6, -1.0, 6.4), M["brown"], (180, 0, 0))
pair("shin", "shin", "sphere", (1.2, 1.2, 2.2), (3.6, -0.3, 4.8), M["fur"], shade=BODY)
pair("foot", "foot", "sphere", (1.3, 2.2, 0.8), (3.6, -0.6, 0.9), M["paw"])
pair("toe", "foot", "cone", (0.4, 0.4, 0.8), (3.6, -2.8, 0.7), "claw", (90, 0, 0))
# a bushy tail
part("tail", "tail", "sphere", (1.6, 2.4, 1.6), (0, 4.8, 9.8), M["fur"], (30, 0, 0), BODY)
part("tail_tip", "tail_tip", "sphere", (1.3, 1.8, 1.3), (0, 7.4, 9.6), M["tip"], (-10, 0, 0))

MOUTH_SHUT = []

REST = {b: (0, 0, 0) for b, *_ in BONES}
REST["root"] = ("loc", 0, 0, 0)
REST["grow"] = ("scale", 1.0)
REST["pivot"] = (8, 0, 0)
# the head hangs a little: from the front the snout shows as a brown wedge down the face
REST["head"] = (16, 0, 0)


def pose(**bones):
    p = dict(REST)
    for k, v in bones.items():
        p[k.replace("_L", ".L").replace("_R", ".R")] = v
    return p


IDLE, LOPE, CLAWS, POUNCE, HOWL, DASH = 0, 1000, 2000, 3000, 4000, 5000
HURT, MORPH, CLAWS_FRONT = 6000, 7000, 8000


def lope(t, lead):
    other = "R" if lead == "L" else "L"
    k = [
        dict(fwd=-30, back=26, bob=-0.6, arm=30, lean=12, tail=-10),
        dict(fwd=-6, back=6, bob=0.8, arm=8, lean=8, tail=10),
    ][t]
    return pose(
        root=("loc", 0, 0, k["bob"]),
        pivot=(k["lean"], 0, 0),
        neck=(-10, 0, 0),
        tail=(k["tail"], 0, 0),
        **{
            f"thigh_{lead}": (k["fwd"], 0, 0),
            f"shin_{lead}": (10, 0, 0),
            f"thigh_{other}": (k["back"], 0, 0),
            f"shin_{other}": (30, 0, 0),
            f"upperarm_{other}": (-k["arm"], 0, 0),
            f"upperarm_{lead}": (k["arm"], 0, 0),
            f"forearm_{other}": (-30, 0, 0),
            f"forearm_{lead}": (-14, 0, 0),
        },
    )


ACTIONS = {
    "idle": [
        (IDLE, pose(upperarm_L=(0, 0, -6), upperarm_R=(0, 0, 6), forearm_L=(-14, 0, 0),
                    forearm_R=(-14, 0, 0), tail=(-6, 0, 0))),
        (IDLE + 30, pose(root=("loc", 0, 0, -0.7), pivot=(11, 0, 0), neck=(4, 0, 0),
                         upperarm_L=(4, 0, -8), upperarm_R=(4, 0, 8), forearm_L=(-18, 0, 0),
                         forearm_R=(-18, 0, 0), tail=(6, 0, 0))),
        (IDLE + 60, pose(upperarm_L=(0, 0, -6), upperarm_R=(0, 0, 6), forearm_L=(-14, 0, 0),
                         forearm_R=(-14, 0, 0), tail=(-6, 0, 0))),
    ],
    "lope": [
        (LOPE, lope(0, "L")),
        (LOPE + 6, lope(1, "L")),
        (LOPE + 12, lope(0, "R")),
        (LOPE + 18, lope(1, "R")),
        (LOPE + 24, lope(0, "L")),
    ],
    # claws from the side: the right arm cocked far back, swung over and out in front of
    # the snout (the paw clear of the body), down through, recover
    "claws": [
        (CLAWS, pose(pivot=(-10, -20, 0), upperarm_R=(-215, 0, 0), forearm_R=(-20, 0, 0),
                     upperarm_L=(20, 0, -10), thigh_R=(10, 0, 0), thigh_L=(-14, 0, 0),
                     head=(-6, 10, 0))),
        (CLAWS + 6, pose(pivot=(18, 20, 0), upperarm_R=(-60, 0, -30), forearm_R=(-6, 0, 0),
                         upperarm_L=(30, 0, -10), thigh_R=(-24, 0, 0), thigh_L=(20, 0, 0),
                         head=(6, -14, 0), jaw=(16, 0, 0))),
        (CLAWS + 12, pose(pivot=(20, 34, 0), upperarm_R=(-30, 0, -50), forearm_R=(-24, 0, 0),
                          upperarm_L=(30, 0, -14), thigh_R=(-20, 0, 0), thigh_L=(18, 0, 0),
                          head=(8, -20, 0))),
        (CLAWS + 18, pose(pivot=(10, 8, 0), upperarm_R=(-10, 0, -10), forearm_R=(-20, 0, 0))),
    ],
    # claws from the front and back: the swing stays in the picture plane (a forward swing
    # foreshortens there): the right arm cocked high out to its side, swept down and out to
    # a long arm with the paw low beside the hip, the other arm tucked, through, recover
    "claws_front": [
        (CLAWS_FRONT, pose(pivot=(6, 16, -8), upperarm_R=(0, 0, 112), forearm_R=(0, 0, 36),
                           upperarm_L=(10, 0, -14), forearm_L=(-20, 0, 0), thigh_R=(-14, 0, 0),
                           thigh_L=(8, 0, 0), head=(10, 10, 0))),
        (CLAWS_FRONT + 6, pose(pivot=(14, -14, 10), upperarm_R=(-20, 0, 55),
                               upperarm_L=(-10, 0, -4), forearm_L=(-100, 0, 0),
                               thigh_R=(-24, 0, 0), thigh_L=(16, 0, 0), head=(18, -8, 0),
                               jaw=(16, 0, 0))),
        (CLAWS_FRONT + 12, pose(pivot=(16, -24, 8), upperarm_R=(-40, 0, -10),
                                forearm_R=(-20, 0, 0), upperarm_L=(-10, 0, -4),
                                forearm_L=(-90, 0, 0), thigh_R=(-20, 0, 0), thigh_L=(16, 0, 0),
                                head=(18, -12, 0))),
        (CLAWS_FRONT + 18, pose(pivot=(10, -6, 0), upperarm_R=(-10, 0, 10),
                                forearm_R=(-20, 0, 0))),
    ],
    # pounce: a deep crouch, the leap stretched long with both arms reaching wide (the paws
    # clear of the head from every side), the landing
    "pounce": [
        (POUNCE, pose(root=("loc", 0, 0, -2.4), pivot=(30, 0, 0), neck=(-24, 0, 0),
                      thigh_L=(-70, 0, 0), thigh_R=(-70, 0, 0), shin_L=(70, 0, 0),
                      shin_R=(70, 0, 0), upperarm_L=(-20, 0, -20), upperarm_R=(-20, 0, 20),
                      tail=(30, 0, 0))),
        (POUNCE + 10, pose(root=("loc", 0, 0, 2.2), pivot=(55, 0, 0), neck=(-40, 0, 0),
                           head=(-10, 0, 0), jaw=(24, 0, 0), thigh_L=(40, 0, 0),
                           thigh_R=(40, 0, 0), shin_L=(10, 0, 0), shin_R=(10, 0, 0),
                           upperarm_L=(-110, 0, 55), upperarm_R=(-110, 0, -55),
                           forearm_L=(-10, 0, 0), forearm_R=(-10, 0, 0), tail=(-30, 0, 0))),
        (POUNCE + 20, pose(root=("loc", 0, 0, -1.8), pivot=(34, 0, 0), neck=(-20, 0, 0),
                           thigh_L=(-50, 0, 0), thigh_R=(-30, 0, 0), shin_L=(60, 0, 0),
                           shin_R=(40, 0, 0), upperarm_L=(-60, 0, -30),
                           upperarm_R=(-60, 0, 30), tail=(20, 0, 0))),
    ],
    # howl: rearing back, then head thrown up with the jaw open
    "howl": [
        (HOWL, pose(root=("loc", 0, 0, -0.6), pivot=(-6, 0, 0), neck=(-10, 0, 0),
                    upperarm_L=(10, 0, -30), upperarm_R=(10, 0, 30), forearm_L=(-40, 0, 0),
                    forearm_R=(-40, 0, 0), tail=(-20, 0, 0))),
        (HOWL + 10, pose(root=("loc", 0, 0, 0.4), pivot=(-14, 0, 0), neck=(-40, 0, 0),
                         head=(-30, 0, 0), jaw=(34, 0, 0), upperarm_L=(20, 0, -50),
                         upperarm_R=(20, 0, 50), forearm_L=(-50, 0, 0), forearm_R=(-50, 0, 0),
                         tail=(-30, 0, 0))),
    ],
    # dash: flat and low, arms swept back
    "dash": [
        (DASH, pose(root=("loc", 0, 0, -1.6), pivot=(48, 0, 0), neck=(-36, 0, 0),
                    upperarm_L=(60, 0, -10), upperarm_R=(60, 0, 10), forearm_L=(20, 0, 0),
                    forearm_R=(20, 0, 0), thigh_L=(-50, 0, 0), thigh_R=(30, 0, 0),
                    shin_L=(60, 0, 0), shin_R=(20, 0, 0), tail=(-40, 0, 0))),
        (DASH + 10, pose(root=("loc", 0, 0, -1.4), pivot=(50, 0, 0), neck=(-38, 0, 0),
                         upperarm_L=(70, 0, -10), upperarm_R=(70, 0, 10), forearm_L=(24, 0, 0),
                         forearm_R=(24, 0, 0), thigh_L=(30, 0, 0), thigh_R=(-50, 0, 0),
                         shin_L=(20, 0, 0), shin_R=(60, 0, 0), tail=(-44, 0, 0))),
    ],
    # the change, after the player's two frames: grown in from small and hunched to the
    # full wolf standing
    "morph": [
        (MORPH, pose(grow=("scale", 0.75), root=("loc", 0, 0, -0.4), pivot=(34, 0, 0),
                     neck=(-20, 0, 0), upperarm_L=(-20, 0, -40), upperarm_R=(-20, 0, 40),
                     forearm_L=(-40, 0, 0), forearm_R=(-40, 0, 0), thigh_L=(-40, 0, 0),
                     thigh_R=(-40, 0, 0), shin_L=(50, 0, 0), shin_R=(50, 0, 0))),
        (MORPH + 10, pose(grow=("scale", 0.9), pivot=(20, 0, 0), neck=(-10, 0, 0),
                          upperarm_L=(-10, 0, -30), upperarm_R=(-10, 0, 30),
                          forearm_L=(-30, 0, 0), forearm_R=(-30, 0, 0), thigh_L=(-20, 0, 0),
                          thigh_R=(-20, 0, 0), shin_L=(24, 0, 0), shin_R=(24, 0, 0),
                          jaw=(20, 0, 0))),
        (MORPH + 20, pose(upperarm_L=(0, 0, -6), upperarm_R=(0, 0, 6), forearm_L=(-14, 0, 0),
                          forearm_R=(-14, 0, 0), tail=(-6, 0, 0))),
    ],
    "hurt": [
        (HURT, pose(root=("loc", 0, 0, -0.4), pivot=(-10, 0, 0), neck=(-16, 0, 0),
                    head=(-10, 0, 0), jaw=(10, 0, 0), upperarm_L=(-40, 0, -40),
                    upperarm_R=(-40, 0, 40), forearm_L=(-30, 0, 0), forearm_R=(-30, 0, 0))),
    ],
}



def claws_of(facing):
    if facing == "right":
        return "claws", facing, [CLAWS + 6 * i for i in range(4)]
    return "claws_front", facing, [CLAWS_FRONT + 6 * i for i in range(4)]


SHOTS = []
for f in ("down", "up", "right"):
    SHOTS += [
        (f"wolf_idle_{f}", "idle", f, [IDLE, IDLE + 30], []),
        (f"wolf_lope_{f}", "lope", f, [LOPE + 6 * i for i in range(4)], []),
        (f"wolf_claws_{f}", *claws_of(f), []),
        (f"wolf_pounce_{f}", "pounce", f, [POUNCE, POUNCE + 10, POUNCE + 20], []),
        (f"wolf_howl_{f}", "howl", f, [HOWL, HOWL + 10], []),
        (f"wolf_dash_{f}", "dash", f, [DASH, DASH + 10], []),
        (f"wolf_hurt_{f}", "hurt", f, [HURT], []),
    ]
SHOTS.append(("wolf_morph", "morph", "down", [MORPH, MORPH + 10, MORPH + 20], []))
# an empty frame: clears a cell before a smaller sprite goes into it
SHOTS.append(("wolf_blank", "idle", "down", [IDLE], [n for n, *_ in PARTS]))
# the paws (wrists) and shoulders per frame: `px rakespec` drives the claw rakes from them
MARKS = {"paw": "hand.R", "paw_l": "hand.L", "shoulder": "upperarm.R",
         "shoulder_l": "upperarm.L"}
