# the cyborg (plans/forms.txt pick A, the user approved the draft 2026-12-03): the player
# changed by the pod signal: their own body and drawn head (agent/workfiles/art/cyborg/head_*.txt:
# the player's with a lens over the left eye), one oversized machine arm on the right (dawn
# metal: CYBORG_ARM), a little machine on the left (CYBORG_TOUCH), the red cape torn; a
# 32x48 cell on the player's feet.
# the rig and parts come from agent/workfiles/blender/player/rig.py (loaded, never changed); the arm
# replaces the right sleeve and hand. CYBORG=a|b|c picks a concept (the candidates of
# review 2026-12-03-cyborg). export.py builds it, `px raster` renders it.

import importlib.util
import os

_spec = importlib.util.spec_from_file_location(
    "player", os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "player", "rig.py"))
P = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(P)

# a: a big plated arm, a tattered hem; b: a huge arm, the cape torn off the arm side;
# c: a lean open frame arm with pistons, the cape shredded short
CONCEPTS = {
    "a": dict(arm=1.8, cape="tatters", pistons=False),
    "b": dict(arm=2.2, cape="torn_side", pistons=False),
    "c": dict(arm=1.5, cape="shreds", pistons=True),
}
C = CONCEPTS[os.environ.get("CYBORG", "a")]
K = C["arm"]
# the arm's plates and joints: round 1's orange metal, or a recolor of it, violet, venom or
# dawn, the user's pick (raster/material.zig "recolors": the same px, each ramp step in another hue;
# purple joints)
ARM = os.environ.get("CYBORG_ARM", "dawn")
PLATE, JOINT = ("plate", "boots") if ARM == "orange" else (f"plate_{ARM}", "joint_violet")

CELL = (32, 48)
GROUND = (16.0, 46.0)
TILT = P.TILT

# the right shoulder sits out past the player's so the big arm clears the body
SHOULDER = (-3.3 - 1.6 * K, 0, 8.6)
ELBOW = (SHOULDER[0] - 0.3, -0.2, 6.6 - 0.4 * K)
WRIST = (SHOULDER[0] - 0.4, -0.5, 4.6 - 0.6 * K)
BONES = []
for name, parent, head, tail in P.BONES:
    if name == "upperarm.R":
        head, tail = SHOULDER, ELBOW
    elif name == "forearm.R":
        head, tail = ELBOW, WRIST
    elif name == "hand.R":
        head, tail = WRIST, (WRIST[0], WRIST[1] - 0.2, WRIST[2] - 1.2)
    if name != "blade":
        BONES.append((name, parent, head, tail))

ARM_SIDE = {"upperarm.R", "forearm.R", "hand.R"}
PARTS = [p for p in P.PARTS if p[1] not in ARM_SIDE and p[0] not in ("cape_back", "cape_hem")]


def part(name, bone, shape, size, at, mat, rot=(0, 0, 0), shade=None):
    PARTS.append((name, bone, shape, size, at, rot, mat, shade))


def s(*v):
    return tuple(x * K for x in v)


def off(p, dx=0.0, dy=0.0, dz=0.0):
    return (p[0] + dx, p[1] + dy, p[2] + dz)


# the machine arm (the critics: soft spheres read as a sack or flesh): flat boxes in orange
# metal (raster/material.zig "plate": the top planes sand, a hard light edge; fronts orange, the
# far sides rust and wine), ink iron joints and bands between them, ink rivets; a big
# shoulder plate, a narrower forearm, a big gauntlet fist (the proportions of release
# armored arms)
PAUL = off(SHOULDER, -0.3 * K, 0, 0.6 * K)
DIAMOND = (0, 0, 45)
part("pauldron", "upperarm.R", "box", s(1.7, 1.5, 0.95), PAUL, PLATE, (0, -16, 0))
part("pauldron_rim", "upperarm.R", "box", s(1.78, 1.58, 0.22), off(PAUL, 0, 0, -0.95 * K),
     JOINT, (0, -16, 0))
part("rivet0", "upperarm.R", "sphere", (0.35, 0.3, 0.35), off(PAUL, -0.6 * K, -1.5 * K, 0),
     "pupil")
part("upper_arm", "upperarm.R", "cylinder", s(0.8, 0.8, 0.9), off(ELBOW, 0, 0.1, 0.9 * K),
     JOINT)
part("elbow", "forearm.R", "sphere", s(0.95, 0.95, 0.8), ELBOW, JOINT)
FORE = off(ELBOW, -0.1, -0.15, (WRIST[2] - ELBOW[2]) * 0.5)
if C["pistons"]:
    # an open frame: two orange pistons from the elbow to a wrist block, the joint between
    for i, dx in enumerate((-0.75 * K, 0.75 * K)):
        part(f"piston{i}", "forearm.R", "cylinder", s(0.4, 0.4, 1.0), off(FORE, dx, -0.2),
             PLATE)
    part("core", "forearm.R", "cylinder", s(0.35, 0.35, 0.9), off(FORE, 0, 0.3), JOINT)
    part("wrist_block", "forearm.R", "box", s(1.2, 1.0, 0.45), off(FORE, 0, -0.1, -0.8 * K),
         PLATE)
else:
    # turned a quarter about its length: every view shows a lit face and a dark face
    part("forearm", "forearm.R", "box", s(0.75, 0.75, 1.0), FORE, PLATE, DIAMOND)
    part("cuff", "forearm.R", "box", s(0.84, 0.84, 0.2), off(FORE, 0, 0, -0.85 * K), JOINT,
         DIAMOND)
    for i, dz in enumerate((0.45, -0.25)):
        part(f"rivet{i + 1}", "forearm.R", "sphere", (0.35, 0.3, 0.35),
             off(FORE, -0.3 * K, -0.82 * K, dz * K), "pupil")
FIST = off(WRIST, 0, -0.2, -0.8 * K)
part("fist", "hand.R", "box", s(1.0, 0.95, 1.0), FIST, PLATE, DIAMOND)
part("knuckles", "hand.R", "box", s(0.9, 0.3, 0.7), off(FIST, 0, -1.25 * K, 0), JOINT)
# the side without the arm, a little machine (the user on review 2026-12-03-cyborg3, the
# lens moved there too): CYBORG_TOUCH=a a plate cap on the shoulder, b and a bracer, c and
# a knee plate, none for the arm alone; a is the agent's pick (review 2026-12-03-cyborg-dawn)
TOUCH = os.environ.get("CYBORG_TOUCH", "a")
if TOUCH in ("a", "b", "c"):
    part("cap", "upperarm.L", "box", (1.3, 1.25, 0.6), (4.6, -0.1, 9.0), PLATE, (0, 16, 0))
if TOUCH in ("b", "c"):
    part("bracer", "forearm.L", "box", (1.1, 1.1, 0.75), (4.05, -0.2, 5.5), PLATE, DIAMOND)
if TOUCH == "c":
    part("knee", "shin.L", "box", (0.95, 0.5, 0.7), (1.5, -0.95, 1.8), PLATE)
# the torn cape: the a-line shell cut short, a ragged hem of strips under it with gaps
CAPE_BACK = {
    "tatters": ((6.6, 3.0, 2.8), (0, 0.4, 6.8)),
    "torn_side": ((4.8, 3.0, 3.0), (1.8, 0.5, 6.6)),
    "shreds": ((6.4, 3.0, 2.2), (0, 0.4, 7.4)),
}[C["cape"]]
part("cape_back", "cape", "halfcone", CAPE_BACK[0], CAPE_BACK[1], "cape", shade=P.CAPE)
TATTERS = {
    # x, y, z (the strip's top), length, half width
    "tatters": [(-5.0, 1.8, 4.6, 2.6, 1.1), (-2.2, 2.5, 4.4, 3.6, 1.2),
                (0.8, 2.7, 4.4, 1.8, 1.2), (3.4, 2.4, 4.4, 3.8, 1.2),
                (5.6, 1.4, 4.8, 3.8, 0.9)],
    "torn_side": [(0.6, 2.7, 4.2, 2.2, 1.1), (3.0, 2.4, 4.2, 3.8, 1.2),
                  (5.4, 1.6, 4.4, 3.6, 1.0)],
    "shreds": [(-4.4, 2.2, 5.6, 1.4, 1.0), (-1.6, 2.6, 5.4, 2.4, 1.1),
               (1.2, 2.6, 5.6, 1.2, 1.1), (3.8, 2.3, 5.4, 2.6, 1.0)],
}[C["cape"]]
for i, (x, y, z, ln, r) in enumerate(TATTERS):
    part(f"tatter{i}", "cape_low", "cone", (r, 0.5, ln / 2), (x, y, z - ln / 2), "cape",
         (180, 0, 0))

# the body by level (kb/design/forms.txt the violet furnace; pictures art/picks/cyborg-body-*):
# CYBORG_LEVEL=1 the one above; 2 a square shoulder with one exhaust, two slots glowing in the
# forearm, a coat for the cape. bones stay, so every pose of his fits every level
LEVEL = int(os.environ.get("CYBORG_LEVEL", "1"))
if LEVEL > 1:
    METAL, IRON = "plate_furnace", "furnace_iron"
    COAT = "coat_brown" if LEVEL == 2 else "coat_black"
    GONE = ("pauldron", "pauldron_rim", "rivet", "upper_arm", "elbow", "forearm", "cuff", "fist",
            "knuckles", "cap", "cape_back", "tatter", "mantle", "hood", "strap", "satchel")
    PARTS[:] = [p for p in PARTS if not (p[0].startswith(GONE) and not p[0].endswith(".L"))]
    # as wide from the side as on the picked picture
    DEPTH = 2.5 if os.environ.get("ARSENAL_FACINGS") else 3.3
    part("shoulder", "upperarm.R", "box", (2.9, DEPTH, 1.7), off(PAUL, 0, 0, 0.3), METAL)
    # the narrower shoulder stood off the body from the front in 12 frames: a joint between them
    part("socket", "spine", "sphere", (2.4, 1.5, 1.3), (-4.2, 0, 8.4), IRON)
    part("upper", "upperarm.R", "box", (2.0, 1.8, 1.2), off(ELBOW, 0, 0.1, 1.2), IRON)
    part("furnace", "forearm.R", "box", (2.5, 2.2, 1.7), FORE, METAL)
    # dark metal round the slots, or the two melt into one light; from the side the forearm lies
    # level, so there they stand across it
    part("grate", "forearm.R", "box", (1.7, 0.2, 1.15), off(FORE, 0, -2.2, 0.1), IRON)
    part("grate_side", "forearm.R", "box", (0.2, 1.3, 1.7), off(FORE, -2.5, 0, 0), IRON)
    for i, d in enumerate((-1.0, 1.0)):
        part(f"slot{i}", "forearm.R", "box", (0.32, 0.2, 0.9), off(FORE, d, -2.45, 0.1),
             "furnace_slot")
        part(f"slot_side{i}", "forearm.R", "box", (0.2, 0.95, 0.32), off(FORE, -2.6, 0, d * 1.15),
             "furnace_slot")
    part("gap_side", "forearm.R", "box", (0.2, 1.1, 0.42), off(FORE, -2.7, 0, 0), "pupil")
    part("band", "forearm.R", "box", (2.6, 2.3, 0.35), off(FORE, 0, 0, -1.7), IRON)
    part("fist", "hand.R", "box", (2.6, 2.2, 1.4), FIST, METAL)
    for i, dx in enumerate((-1.0, 0.9)):
        part(f"gap{i}", "hand.R", "box", (0.3, 0.3, 1.0), off(FIST, dx, -2.2, -0.3), IRON)
    # hung on the arm the pipes slid behind his head as soon as the arm was up or the trunk turned:
    # they stand on a bone that leans with him and never turns. in the change they come and go
    # with the arm (arsenal/change.py)
    PIPED, BRACKET = "upperarm.R", IRON
    BACK, BACK_TALL, LOW, WIDE, DEEP = 0, 0, 0, 0, 0
    if os.environ.get("CYBORG_PIPES") != "arm":
        # the bracket in iron read as an arm held up behind him
        PIPED, BRACKET = "pipes", COAT
        spine = next(b for b in BONES if b[0] == "spine")
        BONES.append((PIPED, spine[1], spine[2], spine[3]))
        # clear of the drawn head from the side, as in the picked picture
        BACK, BACK_TALL, LOW, WIDE, DEEP = (3.9, 0, 0.8, 0.2, 0.7) if LEVEL == 2 else \
            (6.4, 3.4, 0.5, 0.2, 0.7)
        if not os.environ.get("ARSENAL_FACINGS"):
            # he stands upright with no weapon up: as close to his head as on the picked picture
            BACK, BACK_TALL, LOW = (1.8, 0, 0.4) if LEVEL == 2 else (4.8, 2.6, -0.4)
    # at level 3 it stands between the tall one and his head
    PIPE = off(PAUL, -1.3, 3.4 + BACK, 2.4 - LOW) if LEVEL == 2 else \
        off(PAUL, 1.3, 3.6 + BACK, 0.8 - LOW)
    # a bracket each from the shoulder's back: a pipe on air came loose in 33 frames
    part("mount", PIPED, "box", (1.0, 1.7 + BACK / 2, 0.8 - LOW / 3),
         off(PIPE, 0, -1.5 - BACK / 2, (-0.3 if BACK else 0.1) - LOW), BRACKET)
    part("pipe", PIPED, "cylinder", (0.95, 0.95, 1.6 + DEEP), off(PIPE, 0, 0, 1.2 - DEEP), IRON)
    part("lip", PIPED, "cylinder", (1.6, 1.4, 0.6), off(PIPE, 0, 0, 2.8), IRON)
    part("mouth", PIPED, "cylinder", (0.9 + WIDE, 0.8 + WIDE, 0.2), off(PIPE, 0, -0.2, 3.4),
         "furnace_slot")
    if BACK:
        # a yoke from his back to the outer pipe: beside him they stood on air
        FAR = PIPE[0] if LEVEL == 2 else PAUL[0] - 1.9
        part("yoke", PIPED, "box", (-FAR / 2, 0.8, 0.6), (FAR / 2, 2.6, PAUL[2] - 0.6), BRACKET)
    part("edge", "upperarm.R", "box", (1.5, 0.3, 0.45), off(PAUL, -1.2, -2.4, 1.5), "furnace_edge")
    part("edge_side", "upperarm.R", "box", (0.3, 1.2, 0.45), off(PAUL, -2.8, 0.6, 1.5),
         "furnace_edge")
    part("cap", "upperarm.L", "box", (1.3, 1.25, 0.8), (4.4, -0.1, 8.8), METAL, (0, 16, 0))
    part("bracer", "forearm.L", "box", (1.0, 1.0, 1.1), (4.05, -0.2, 5.6), IRON)
    part("coat", "cape", "halfcone", (5.0, 2.8, 3.2), (0, 0.4, 6.4), COAT, shade=P.CAPE)
    part("lining", "cape_low", "halfcone", (5.2, 3.0, 0.5), (0, 0.5, 3.0), "cape", shade=P.CAPE)
    if LEVEL == 2:
        # the coat stands open: a dark shirt down his front, the buckle on it
        part("shirt", "spine", "box", (1.1, 0.4, 2.6), (0, -2.1, 6.0), "coat_black")
        part("buckle", "spine", "box", (0.8, 0.3, 0.35), (0, -2.6, 4.4), "furnace_buckle")
        part("collar", "spine", "sphere", (3.0, 2.2, 1.2), (0, 0.2, 9.6), "cape", shade=P.CAPE)
    else:
        # the fire in his chest, a second exhaust, taller
        PARTS[:] = [p[:6] + ("coat_black",) + p[7:] if p[0] in ("torso", "belt") else p
                    for p in PARTS]
        PARTS[:] = [p[:6] + (METAL,) + p[7:] if p[0].startswith("boot") else p for p in PARTS]
        part("breastplate", "spine", "box", (3.3, 0.6, 2.4), (0, -1.9, 6.9), IRON)
        # a bar one sample wide is one px of ink (px raster: a detail takes a px at 3 samples)
        part("fire", "spine", "box", (2.6, 0.2, 1.3), (0, -2.5, 7.0), "furnace_fire")
        for i, x in enumerate((-1.2, 1.2)):
            part(f"bar{i}", "spine", "box", (0.12, 0.2, 1.4), (x, -2.8, 7.0), "pupil")
        part("sill", "spine", "box", (3.2, 0.3, 0.4), (0, -2.6, 5.0), METAL)
        TALL = off(PAUL, -1.9, 3.0 + BACK_TALL, 2.6 - LOW)
        part("mount_tall", PIPED, "box", (1.0, 1.5 + BACK_TALL / 2, 0.8),
             off(TALL, 0, -1.3 - BACK_TALL / 2, -0.8 if BACK_TALL else -0.5), BRACKET)
        part("pipe_tall", PIPED, "cylinder", (0.95, 0.95, 2.4 + DEEP),
             off(TALL, 0, 0, 1.2 - DEEP), METAL)
        part("lip_tall", PIPED, "cylinder", (1.6, 1.4, 0.6), off(TALL, 0, 0, 3.6), METAL)
        part("mouth_tall", PIPED, "cylinder", (0.9 + WIDE, 0.8 + WIDE, 0.2),
             off(TALL, 0, -0.2, 4.2), "furnace_slot")
        part("gorget", "spine", "sphere", (3.2, 2.3, 1.2), (0, 0.2, 9.6), IRON)

NAMES = {b for b, *_ in BONES}


def pose(**bones):
    return {b: v for b, v in P.pose(**bones).items() if b in NAMES}


IDLE = 0
JAB = 1000
IDLE_SIDE = 2000
# the arm's weight: hung a little out from the body and forward (down, up); from the side a
# hanging arm reads as a belly, so there the fist rides at the waist like a guard
HANG = dict(upperarm_R=(-16, 0, 10), forearm_R=(-34, 0, 0), spine=(2, -4, -3))
SIDE = dict(upperarm_R=(-14, 0, 12), forearm_R=(-72, 0, 0), spine=(2, -4, -3))


# a breath: the body sinks, the arm settles a little; the spine holds (the drawn head stays)
def breathe(at, rest):
    arm, fore = rest["upperarm_R"], rest["forearm_R"]
    return [(at, pose(**rest)),
            (at + 40, pose(**dict(rest, root=("loc", 0, 0, -0.55), cape=(3, 0, 0),
                                  upperarm_R=(arm[0] + 1, 0, arm[2] - 1),
                                  forearm_R=(fore[0] - 3, 0, 0))))]


ACTIONS = {
    "idle": breathe(IDLE, HANG),
    "idle_side": breathe(IDLE_SIDE, SIDE),
    # the jab: the fist cocked at the shoulder, then driven straight out, the body behind it
    "jab": [
        (JAB, pose(root=("loc", -0.4, 0, -0.6), spine=(-2, -26, 0), head=(0, 14, 0),
                   upperarm_R=(40, 0, 14), forearm_R=(-110, 0, 0),
                   upperarm_L=(-40, 0, -16), forearm_L=(-30, 0, 0), thigh_L=(-18, 0, 0),
                   thigh_R=(18, 0, 0), shin_R=(10, 0, 0), cape=(-6, 10, 0))),
        (JAB + 10, pose(root=("loc", 0, 0, -1.0), spine=(16, 22, 0), head=(4, -12, 0),
                        upperarm_R=(-86, 0, -4), forearm_R=(-4, 0, 0),
                        upperarm_L=(30, 0, -20), forearm_L=(-40, 0, 0), thigh_R=(-44, 0, 0),
                        shin_R=(10, 0, 0), thigh_L=(32, 0, 0), shin_L=(24, 0, 0),
                        cape=(22, -10, 0), cape_low=(18, 0, 0))),
    ],
}

HEAD = P.HEAD
SHOTS = []
for f in ("down", "up"):
    SHOTS.append((f"cyborg_idle_{f}", "idle", f, [IDLE, IDLE + 40], HEAD))
SHOTS.append(("cyborg_idle_right", "idle_side", "right", [IDLE_SIDE, IDLE_SIDE + 40], HEAD))
SHOTS.append(("cyborg_jab_right", "jab", "right", [JAB, JAB + 10], HEAD))
MARKS = {"neck": ("head", "hair"), "fist": "hand.R"}
